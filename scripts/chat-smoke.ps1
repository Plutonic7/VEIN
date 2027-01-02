# Checks a chat's way over the command line, with stand-ins for Claude Code and for OpenCode, which
# speaks the Agent Client Protocol.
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

# The same over the Agent Client Protocol. It tells which option it was given, and ends a turn that was
# cancelled only once its question has been answered.
$acp = @'
$out = [Console]::OpenStandardOutput()
function Say($o) { $b = [Text.Encoding]::UTF8.GetBytes((ConvertTo-Json $o -Compress -Depth 9) + "`n"); $out.Write($b, 0, $b.Length); $out.Flush() }
function Tell($text) { Say @{ jsonrpc = '2.0'; method = 'session/update'; params = @{ sessionId = 's1'; update = @{ sessionUpdate = 'agent_message_chunk'; content = @{ type = 'text'; text = $text } } } } }
function Over($why) { Say @{ jsonrpc = '2.0'; id = $script:turn; result = @{ stopReason = $why } } }
$asked = 0
while ($null -ne ($line = [Console]::In.ReadLine())) {
  $m = $line | ConvertFrom-Json
  if ($m.method -eq 'initialize') { Say @{ jsonrpc = '2.0'; id = $m.id; result = @{ protocolVersion = 1; authMethods = @() } } }
  elseif ($m.method -eq 'session/new') { Say @{ jsonrpc = '2.0'; id = $m.id; result = @{ sessionId = 's1' } } }
  elseif ($m.method -eq 'session/cancel') { Over 'cancelled' }
  elseif ($m.method -eq 'session/prompt') {
    $turn = $m.id
    Add-Content -Encoding utf8 "$PSScriptRoot\heard.txt" $m.params.prompt[0].text
    $asked++
    $call = @{ toolCallId = "c$asked"; title = 'del old.txt'; kind = 'execute'; status = 'pending'; rawInput = @{ command = 'del old.txt' } }
    Say @{ jsonrpc = '2.0'; method = 'session/update'; params = @{ sessionId = 's1'; update = $call + @{ sessionUpdate = 'tool_call' } } }
    $options = @(@{ optionId = 'always'; kind = 'allow_always'; name = 'Always allow' }, @{ optionId = 'once'; kind = 'allow_once'; name = 'Allow once' }, @{ optionId = 'reject'; kind = 'reject_once'; name = 'Reject' })
    Say @{ jsonrpc = '2.0'; id = "p$asked"; method = 'session/request_permission'; params = @{ sessionId = 's1'; toolCall = @{ toolCallId = "c$asked" }; options = $options } }
  }
  elseif ($m.id -eq "p$asked") {
    Tell "Outcome $asked`: $($m.result.outcome.outcome) $($m.result.outcome.optionId)"
    if ($m.result.outcome.outcome -eq 'selected') { Over 'end_turn' }
  }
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

    # The same with one command for each step, which prints nothing but what is new.
    $seen = Vein 4 "ask $t `"delete the old file`" --timeout 30"
    Check ($seen -match '^Question q2' -and $seen -match 'del old\.txt' -and $seen -match "vein answer $t") "ask did not show the question: $seen"
    Check ((Vein 4 "ask $t more") -match 'was not sent') 'ask did not say that the message was not sent'
    Vein 0 "answer $t q2 allow" | Out-Null
    Check ((Vein 0 "ask $t --timeout 30") -eq 'Answer: allow') 'ask did not print just the answer'
    Vein 0 "send $t `"work for ever`"" | Out-Null
    Check ((Vein 124 "ask $t --timeout 1") -match 'still working') 'ask did not give up'
    Check ((Vein 124 "ask $t more --timeout 1") -match 'Do not send it again') 'ask did not say that its message waits'
    Vein 0 "interrupt $t" | Out-Null

    Vein 0 "send $t `"work for ever`"" | Out-Null
    Check ((Vein 0 "send $t `"then this`"") -match 'it is the next one') 'send did not say that the message waits'
    Check ((Vein 0 'ls') -match "$t .*1 message waits") 'the list does not say that a message waits'
    Vein 0 "interrupt $t" | Out-Null
    Vein 0 "wait $t --for idle --timeout 30" | Out-Null
    $seen = Vein 0 "read $t"
    # What the same sender had waiting is dropped with it.
    Check ($seen -match 'Stopped' -and $seen -notmatch 'then this' -and $seen -notmatch 'waits') "the interruption was not shown: $seen"
    Check ((Vein 0 "send $t `"and now this`"") -eq '') 'send said something of a message that went out at once'
    for ($i = 0; $i -lt 100 -and ($seen = Vein 0 "read $t") -notmatch '> and now this'; $i++) { Start-Sleep -Milliseconds 100 }
    Check ($seen -match '> and now this') "the next message did not go out: $seen"
    Vein 0 "interrupt $t" | Out-Null
    Vein 0 "wait $t --for idle --timeout 30" | Out-Null
    Check ((Vein 1 "keys $t enter") -match 'is a chat') 'keys went to a chat'

    $agentId = [int](Get-Content (Join-Path $root 'pid.txt'))
    Vein 1 "rm $t" | Out-Null
    Vein 0 "kill $t" | Out-Null
    Vein 0 "wait $t --for exited --timeout 15" | Out-Null
    for ($i = 0; $i -lt 50 -and (Get-Process -Id $agentId -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Milliseconds 100 }
    Check (-not (Get-Process -Id $agentId -ErrorAction SilentlyContinue)) 'the agent is still running'
    Check ((Vein 0 "read $t") -match 'Answer: deny') 'the conversation is gone'
    Vein 0 "rm $t" | Out-Null
    Check ((Vein 1 'run --chat cmd.exe') -match 'only claude, codex, agy') 'a shell ran as a chat'

    Set-Content -Encoding ascii (Join-Path $root 'acp.ps1') $acp
    Set-Content -Encoding ascii (Join-Path $root 'opencode.cmd') '@powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0acp.ps1"'
    $t = Vein 0 "run --chat --cwd `"$root`" `"$root\opencode.cmd`""
    $n = 0
    foreach ($answer in 'decline', 'allow', 'interrupt') {
        $n++
        Vein 0 "send $t `"delete the old file`"" | Out-Null
        Check ((Vein 0 "wait $t --for blocked --timeout 30") -eq 'blocked') "question $n did not come"
        $seen = Vein 0 "read $t --lines 1"
        Check ($seen -match "Question q$n" -and $seen -match 'command: del old\.txt' -and $seen -notmatch 'Always') "question $n was not shown: $seen"
        if ($answer -eq 'interrupt') { Vein 0 "interrupt $t" | Out-Null } else { Vein 0 "answer $t q$n $answer" | Out-Null }
        Vein 0 "wait $t --for idle --timeout 30" | Out-Null
    }
    $seen = Vein 0 "read $t"
    Check ($seen -match 'Outcome 1: selected reject' -and $seen -match 'Outcome 2: selected once' -and $seen -match 'Outcome 3: cancelled' -and $seen -match 'Stopped') "the answers did not arrive: $seen"
    Vein 0 "kill $t" | Out-Null
    Vein 0 "wait $t --for exited --timeout 15" | Out-Null

    # The same chat with one agent and then the other. The first one is there until the second is ready.
    Set-Content -Encoding ascii (Join-Path $root 'codex.cmd') "@echo Log in first 1>&2`r`n@exit /b 1"
    $t = Vein 0 "run --chat --cwd `"$root`" `"$root\claude.cmd`""
    Check ((Vein 4 "ask $t `"delete the old file`" --timeout 30") -match '^Question q1') 'the first agent did not ask'
    Check ((Vein 1 "switch $t `"$root\opencode.cmd`"") -match 'vein answer') 'an agent was switched while it asked'
    Vein 0 "answer $t q1 decline" | Out-Null
    Vein 0 "wait $t --for idle --timeout 30" | Out-Null
    $agentId = [int](Get-Content (Join-Path $root 'pid.txt'))
    Check ((Vein 1 "switch $t `"$root\codex.cmd`"") -match 'Could not switch to Codex: [\s\S]*Log in first') 'a failed switch did not say why'
    Check ([bool](Get-Process -Id $agentId -ErrorAction SilentlyContinue)) 'the agent is gone although the new one did not start'
    Remove-Item (Join-Path $root 'heard.txt')
    Check ((Vein 2 "switch $t codex --fast") -match 'only --force') 'a wrong flag was taken'
    Check ((Vein 0 "switch $t `"$root\opencode.cmd`"") -eq "$t goes on with opencode") 'the switch was not reported'
    for ($i = 0; $i -lt 50 -and (Get-Process -Id $agentId -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Milliseconds 100 }
    Check (-not (Get-Process -Id $agentId -ErrorAction SilentlyContinue)) 'the old agent is still running'
    Check (-not (Test-Path (Join-Path $root 'heard.txt'))) 'switching alone sent something'
    Check ((Vein 4 "ask $t `"and now`" --timeout 30") -match '^Question q2') 'the new agent did not ask, or with an id that was used'
    $heard = Get-Content -Raw -Encoding UTF8 (Join-Path $root 'heard.txt')
    Check ($heard -match '"person":"delete the old file"' -and $heard -match 'Answer: deny' -and $heard.TrimEnd().EndsWith('and now')) "the history did not arrive: $heard"
    Vein 1 "answer $t q1 allow" | Out-Null
    Vein 0 "answer $t q2 decline" | Out-Null
    Vein 0 "wait $t --for idle --timeout 30" | Out-Null
    $seen = Vein 0 "read $t"
    Check ($seen -match 'Switched from Claude Code to OpenCode' -and $seen -match 'Claude Code:' -and $seen -match 'OpenCode:') "the conversation does not say who is who: $seen"
    Vein 0 "kill $t" | Out-Null
    Vein 0 "wait $t --for exited --timeout 15" | Out-Null
    Write-Output 'ok: run --chat, send, ask, answer, interrupt, switch, kill and rm, with both kinds of agent'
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
