# Checks a chat's way over the command line, with a stand-in for Claude Code.
#
# Uses a server of its own in a temporary folder, and leaves nothing running.
param([string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'))
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-chat-" + [Guid]::NewGuid().ToString('N'))
$before = $env:VEIN_HOME
$env:VEIN_HOME = Join-Path $root 'home'

# Runs vein, checks its exit code and gives back all that it printed.
function Vein([int]$Code, [string]$Line) {
    $start = New-Object Diagnostics.ProcessStartInfo $Vein, $Line
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($start)
    $said = $p.StandardError.ReadToEndAsync()
    $text = ($p.StandardOutput.ReadToEnd() + $said.Result).Trim()
    $p.WaitForExit()
    if ($p.ExitCode -ne $Code) { throw "vein $Line ended with $($p.ExitCode) instead of ${Code}: $text" }
    $text
}
function Check([bool]$Ok, [string]$What) { if (-not $Ok) { throw $What } }

# Asks before its "command", and tells what it was answered. Never finishes when told to work.
$agent = @'
$PID | Set-Content "$PSScriptRoot\pid.txt"
$out = [Console]::OpenStandardOutput()
function Say($s) { $b = [Text.Encoding]::UTF8.GetBytes($s + "`n"); $out.Write($b, 0, $b.Length); $out.Flush() }
$asked = 0
while ($null -ne ($line = [Console]::In.ReadLine())) {
  $m = $line | ConvertFrom-Json
  if ($m.type -eq 'control_response') { Say (@{ type = 'result'; is_error = $false; result = "Answer: $($m.response.response.behavior)" } | ConvertTo-Json -Compress) }
  elseif ($m.request.subtype -eq 'interrupt') { Say '{"type":"result","is_error":true,"terminal_reason":"aborted_streaming"}' }
  elseif ($m.type -eq 'control_request') { Say (@{ type = 'control_response'; response = @{ subtype = 'success'; request_id = $m.request_id; response = @{} } } | ConvertTo-Json -Compress -Depth 5) }
  elseif ($line.Contains('delete')) { $asked++; Say "{`"type`":`"control_request`",`"request_id`":`"r$asked`",`"request`":{`"subtype`":`"can_use_tool`",`"tool_name`":`"Bash`",`"input`":{`"command`":`"del old.txt`"},`"tool_use_id`":`"u$asked`"}}" }
}
'@

$code = 1
try {
    New-Item -ItemType Directory $root | Out-Null
    Set-Content -Encoding ascii (Join-Path $root 'agent.ps1') $agent
    Set-Content -Encoding ascii (Join-Path $root 'claude.cmd') '@powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0agent.ps1"'

    $t = Vein 0 "run --chat --cwd `"$root`" `"$root\claude.cmd`""
    Vein 0 "send $t `"delete the old file`"" | Out-Null
    Check ((Vein 0 "wait $t --for blocked --timeout 30") -eq 'blocked') 'the question did not come'
    $seen = Vein 0 "read $t --lines 1"
    Check ($seen -match 'Question q1' -and $seen -match 'del old\.txt' -and $seen -match 'decline') "the question was not shown: $seen"
    Vein 1 "answer $t q0 allow" | Out-Null
    Vein 1 "answer $t q1 perhaps" | Out-Null
    Check ((Vein 1 "send $t more") -match 'vein answer') 'a message was taken while a question was open'
    Vein 0 "answer $t q1 decline" | Out-Null
    Vein 0 "wait $t --for idle --timeout 30" | Out-Null
    Vein 1 "answer $t q1 allow" | Out-Null
    Check ((Vein 0 "read $t") -match 'Answer: deny') 'the answer did not arrive'

    Vein 0 "send $t `"work for ever`"" | Out-Null
    Vein 0 "send $t `"then this`"" | Out-Null
    Vein 0 "interrupt $t" | Out-Null
    Vein 0 "wait $t --for idle --timeout 30" | Out-Null
    $seen = Vein 0 "read $t"
    Check ($seen -match 'Not sent: then this' -and $seen -match 'Stopped') "the interruption was not shown: $seen"
    Check ((Vein 1 "keys $t enter") -match 'is a chat') 'keys went to a chat'

    $agentId = [int](Get-Content (Join-Path $root 'pid.txt'))
    Vein 1 "rm $t" | Out-Null
    Vein 0 "kill $t" | Out-Null
    Vein 0 "wait $t --for exited --timeout 15" | Out-Null
    for ($i = 0; $i -lt 50 -and (Get-Process -Id $agentId -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Milliseconds 100 }
    Check (-not (Get-Process -Id $agentId -ErrorAction SilentlyContinue)) 'the agent is still running'
    Check ((Vein 0 "read $t") -match 'Answer: deny') 'the conversation is gone'
    Vein 0 "rm $t" | Out-Null
    Check ((Vein 1 'run --chat cmd.exe') -match 'only claude and codex') 'a shell ran as a chat'
    Write-Output 'ok: run --chat, send, answer, interrupt, kill and rm'
    $code = 0
} catch {
    Write-Output "FAILED: $_"
} finally {
    $ErrorActionPreference = 'Continue'
    if (Test-Path (Join-Path $env:VEIN_HOME 'server.json')) { try { Vein 0 'server stop --force' | Out-Null } catch { Write-Output "$_" } }
    $env:VEIN_HOME = $before
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
