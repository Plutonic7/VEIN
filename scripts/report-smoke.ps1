# Checks `vein report` from the outside: what the server tells a window about agents of other tools, and
# that `vein hook` prints nothing.
#
# Uses a server of its own in a temporary folder, and leaves nothing running.
param([string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'))
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-report-" + [Guid]::NewGuid().ToString('N'))
$before = $env:VEIN_HOME, $env:VEIN_THREAD
$env:VEIN_HOME = Join-Path $root 'home'
$env:VEIN_THREAD = ''

# Runs vein with $In as its stdin, checks its exit code and gives back all that it printed.
function Vein([int]$Code, [string]$Line, [string]$In = '') {
    $start = New-Object Diagnostics.ProcessStartInfo $Vein, $Line
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardInput = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $p = [Diagnostics.Process]::Start($start)
    $said = $p.StandardError.ReadToEndAsync()
    $bytes = [Text.Encoding]::UTF8.GetBytes($In)
    $p.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
    $p.StandardInput.Close()
    $text = ($p.StandardOutput.ReadToEnd() + $said.Result).Trim()
    $p.WaitForExit()
    if ($p.ExitCode -ne $Code) { throw "vein $Line ended with $($p.ExitCode) instead of ${Code}: $text" }
    $text
}
function Check([bool]$Ok, [string]$What) { if (-not $Ok) { throw $What } }

# What a window that opens now is told.
function Agents {
    $at = Get-Content -Raw (Join-Path $env:VEIN_HOME 'server.json') | ConvertFrom-Json
    $tcp = New-Object Net.Sockets.TcpClient '127.0.0.1', $at.port
    try {
        $stream = $tcp.GetStream()
        $reader = New-Object IO.StreamReader $stream, ([Text.Encoding]::UTF8)
        foreach ($line in "{`"jsonrpc`":`"2.0`",`"id`":1,`"method`":`"hello`",`"params`":{`"token`":`"$($at.token)`"}}", '{"jsonrpc":"2.0","id":2,"method":"agents.watch","params":{}}') {
            $b = [Text.Encoding]::UTF8.GetBytes("$line`n")
            $stream.Write($b, 0, $b.Length)
            $answer = $reader.ReadLine() | ConvertFrom-Json
        }
        $answer.result
    } finally { $tcp.Close() }
}

$code = 1
try {
    New-Item -ItemType Directory $root | Out-Null
    $clock = [Diagnostics.Stopwatch]::StartNew()
    Check ((Vein 1 'report w1') -match 'not running') 'it did not say that there is no server'
    Check ((Vein 1 'report --lines' '{"key":"w1"}') -match 'not running') 'it did not say that there is no server for lines'
    Check ($clock.ElapsedMilliseconds -lt 5000) "without a server it took $($clock.ElapsedMilliseconds) ms"
    Check (-not (Test-Path (Join-Path $env:VEIN_HOME 'server.json'))) 'a report started a server'
    Check ((Vein 2 'report w1 --status busy') -match 'working, blocked, idle, exited') 'a wrong status was taken'

    $t = Vein 0 "run --cwd `"$root`" cmd /q /k echo ready"
    $env:VEIN_THREAD = $t
    Vein 0 'report w1 --name Worker --agent codex --status working --task "Fix the login"' | Out-Null
    Vein 0 'report w2 --parent w1 --status idle --task "Look around" --result "Found it"' | Out-Null
    Vein 0 'report w1 --to w2 "Go on"' | Out-Null
    Vein 0 'report w2 --task "Look again"' | Out-Null
    $env:VEIN_THREAD = ''
    Start-Sleep -Milliseconds 300
    $all = Agents
    $w1 = $all.guests | Where-Object id -eq 'x:w1'
    $w2 = $all.guests | Where-Object id -eq 'x:w2'
    Check ($w1.parent -eq $t -and $w1.name -eq 'Worker' -and $w1.agent -eq 'codex' -and $w1.status -eq 'Working') "w1 is wrong: $w1"
    Check ($w2.parent -eq 'x:w1' -and $w2.name -eq 'w2') "a later report moved w2: $w2"
    Check (($all.about | Where-Object id -eq 'x:w1').task -eq 'Fix the login') 'the task did not arrive'
    $about = $all.about | Where-Object id -eq 'x:w2'
    Check ($about.task -eq 'Look again' -and -not $about.result) "the result of the old task stayed: $about"
    Check ($all.messages.Count -eq 1 -and $all.messages[0].from -eq 'x:w1' -and $all.messages[0].to -eq 'x:w2' -and $all.messages[0].text -eq 'Go on') 'the message did not arrive'
    Check ((Vein 1 'report "a b"') -match 'key') 'a wrong key was taken'

    # Two of these are bad, and what is in them is not repeated.
    $e = [char]0xe9
    $said = Vein 1 'report --lines' "{`"key`":`"l1`",`"status`":`"Working`",`"task`":`"Caf$e`"}`r`n`n{`"key`":`"SECRET`"`n{`"key`":`"SECRET two`"}`n{`"key`":`"l2`",`"parent`":`"l1`"}"
    Check ($said -match 'line 3:' -and $said -match 'line 4:' -and $said -notmatch 'line [125]:' -and $said -notmatch 'SECRET') "the bad lines were not named: $said"
    Vein 0 'report w1 --gone' | Out-Null
    Start-Sleep -Milliseconds 300
    $all = Agents
    Check (($all.guests.id -join ' ') -eq 'x:w2 x:l1 x:l2') "the guests are $($all.guests.id)"
    Check (-not ($all.guests | Where-Object id -eq 'x:w2').parent -and $all.messages.Count -eq 0) 'something of w1 is left'
    Check (($all.about | Where-Object id -eq 'x:l1').task -eq "Caf$e") 'a letter was changed on the way'

    # Reports arrive while stdin is still open.
    $start = New-Object Diagnostics.ProcessStartInfo $Vein, 'report --lines'
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardInput = $true
    $p = [Diagnostics.Process]::Start($start)
    $p.StandardInput.WriteLine('{"key":"live"}')
    $p.StandardInput.Flush()
    for ($i = 0; $i -lt 50 -and (Agents).guests.id -notcontains 'x:live'; $i++) { Start-Sleep -Milliseconds 100 }
    $there = (Agents).guests.id -contains 'x:live'
    $p.StandardInput.Close()
    Check ($p.WaitForExit(5000) -and $p.ExitCode -eq 0) 'it did not end with stdin'
    Check $there 'a report waited for the end of stdin'

    # What a hook prints could reach the model.
    $env:VEIN_THREAD = $t
    Check ((Vein 0 'hook' '{"hook_event_name":"UserPromptSubmit","prompt":"Tidy up"}') -eq '') 'the hook printed something'
    $env:VEIN_THREAD = 't99'
    Check ((Vein 0 'hook' '{"hook_event_name":"UserPromptSubmit","prompt":"Tidy up"}') -eq '') 'the hook printed what the server refused'
    $env:VEIN_THREAD = ''
    Start-Sleep -Milliseconds 300
    Check (((Agents).about | Where-Object id -eq $t).task -eq 'Tidy up') 'the prompt did not arrive'
    Vein 0 'server stop --force' | Out-Null
    $env:VEIN_THREAD = $t
    Check ((Vein 0 'hook' '{"hook_event_name":"UserPromptSubmit","prompt":"Tidy up"}') -eq '') 'the hook printed something without a server'
    Write-Output 'ok: report, its messages, --gone and --lines, and a silent hook'
    $code = 0
} catch {
    Write-Output "FAILED: $_"
} finally {
    $ErrorActionPreference = 'Continue'
    if (Test-Path (Join-Path $env:VEIN_HOME 'server.json')) { try { Vein 0 'server stop --force' | Out-Null } catch { Write-Output "$_" } }
    $env:VEIN_HOME, $env:VEIN_THREAD = $before
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
