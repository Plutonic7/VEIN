# Checks in the real window what stands below the list about usage limits: a grey line for each agent program with numbers, an amber one
# that says when the limit begins anew, none once that time has passed, and none in a low window.
#
# The agents are made up, and so are the numbers: those of Claude Code are reported to the server as its status line does, and those of
# Codex stand in a file in a CODEX_HOME of its own. It needs neither the keyboard nor the mouse. Uses a temporary VEIN_HOME, keeps the window below every screen, and stops only the window and the server that it started.
# The window still takes the keyboard when it opens. Run this through on-own-desktop.ps1 while someone is at the computer.
param(
    [string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'),
    [string]$App = (Join-Path $PSScriptRoot '..\vein-app.exe'),
    [string]$Shot = (Join-Path ([IO.Path]::GetTempPath()) 'vein-limits.png'),
    # A folder for a picture of every step.
    [string]$Pics = ''
)
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$App = (Resolve-Path $App).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-limits-" + [Guid]::NewGuid().ToString('N'))
$home_ = Join-Path $root 'home'
$before = $env:VEIN_HOME; $thread = $env:VEIN_THREAD; $codexHome = $env:CODEX_HOME
$window = $null; $server = $null

Add-Type -AssemblyName System.Drawing
Add-Type -Namespace VeinLimits -Name Win -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr window, uint message, IntPtr w, IntPtr l);
[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int cx, int cy, uint flags);
[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr window, IntPtr dc, uint flags);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr window);
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
public struct Rect { public int Left, Top, Right, Bottom; }
'@
[void][VeinLimits.Win]::SetProcessDPIAware()

# Calls $Check until it answers with something, for at most 10 seconds.
function Wait-Until([scriptblock]$Check, [string]$What) {
    $until = (Get-Date).AddSeconds(10)
    while ((Get-Date) -lt $until) {
        $got = & $Check
        if ($got) { return $got }
        Start-Sleep -Milliseconds 100
    }
    throw "gave up waiting for $What"
}

# How many pixels a point has in the window.
function Get-Scale { 1.1 * [VeinLimits.Win]::GetDpiForWindow($window.MainWindowHandle) / 96 }
function Get-Inside { $r = New-Object VeinLimits.Win+Rect; [void][VeinLimits.Win]::GetClientRect($window.MainWindowHandle, [ref]$r); $r }
# Gives the window so many points.
function Set-Size([double]$W, [double]$H) {
    $k = Get-Scale; $all = New-Object VeinLimits.Win+Rect; $in = Get-Inside
    [void][VeinLimits.Win]::GetWindowRect($window.MainWindowHandle, [ref]$all)
    [void][VeinLimits.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 0, [int]($W * $k) + ($all.Right - $all.Left - $in.Right), [int]($H * $k) + ($all.Bottom - $all.Top - $in.Bottom), 0x16)
    Start-Sleep -Milliseconds 700
}
function Get-Picture {
    $r = New-Object VeinLimits.Win+Rect
    [void][VeinLimits.Win]::GetWindowRect($window.MainWindowHandle, [ref]$r)
    $picture = New-Object System.Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
    $g = [System.Drawing.Graphics]::FromImage($picture)
    $dc = $g.GetHdc(); [void][VeinLimits.Win]::PrintWindow($window.MainWindowHandle, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $picture
}
function Save-Step([string]$Name) {
    if (-not $Pics) { return }
    $p = Get-Picture; $p.Save((Join-Path $Pics "$Name.png")); $p.Dispose()
}
# How many pixels at the foot of the list, 90 points high, have a colour: that of the full part of a bar, grey or amber.
function Measure-Foot([int]$Rgb) {
    $p = Get-Picture; $k = Get-Scale; $n = 0
    try {
        for ($y = [Math]::Max(0, $p.Height - [int](90 * $k)); $y -lt $p.Height; $y++) { for ($x = 0; $x -lt [int](240 * $k); $x++) { if (($p.GetPixel($x, $y).ToArgb() -band 0xFFFFFF) -eq $Rgb) { $n++ } } }
    } finally { $p.Dispose() }
    $n
}
$Grey = 0xb5a8a8; $Amber = 0xffb84d

# One request to the server, in a connection of its own.
function Ask-Server([string]$Method, $Params) {
    $at = Get-Content -Raw (Join-Path $home_ 'server.json') | ConvertFrom-Json
    $tcp = New-Object Net.Sockets.TcpClient '127.0.0.1', $at.port
    try {
        $s = $tcp.GetStream(); $s.ReadTimeout = 5000
        $in = New-Object IO.StreamReader $s
        $n = 0
        foreach ($one in @('hello', @{ token = $at.token }), @($Method, $Params)) {
            $n++
            $b = [Text.Encoding]::UTF8.GetBytes((@{ jsonrpc = '2.0'; id = $n; method = $one[0]; params = $one[1] } | ConvertTo-Json -Compress -Depth 6) + "`n")
            $s.Write($b, 0, $b.Length)
            $said = $in.ReadLine() | ConvertFrom-Json
            if ($said.error) { throw "$($one[0]): $($said.error.message)" }
        }
        $said.result
    } finally { $tcp.Close() }
}
function Get-Seconds { [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() }
function Send-Limits([int]$Hours, [int]$Week, [long]$Resets) {
    Ask-Server 'limits.report' @{ thread = $claude; limits = @{ agent = 'claude'; hours = @{ used = $Hours; resets = $Resets }; week = @{ used = $Week; resets = (Get-Seconds) + 260000 } } } | Out-Null
}

$chat = @'
$out = [Console]::OpenStandardOutput()
function Say($s) { $b = [Text.Encoding]::UTF8.GetBytes($s + "`n"); $out.Write($b, 0, $b.Length); $out.Flush() }
while ($null -ne ($line = [Console]::In.ReadLine())) {
  $m = $line | ConvertFrom-Json
  if ($m.type -eq 'control_request') { Say (@{ type = 'control_response'; response = @{ subtype = 'success'; request_id = $m.request_id; response = @{} } } | ConvertTo-Json -Compress -Depth 5) }
  elseif ($line.Contains('run it')) { Say "{`"type`":`"control_request`",`"request_id`":`"r1`",`"request`":{`"subtype`":`"can_use_tool`",`"tool_name`":`"Bash`",`"input`":{`"command`":`"echo hi`"},`"tool_use_id`":`"u1`"}}" }
}
'@

$code = 1
try {
    foreach ($name in 'home', 'shop', 'agent', 'chat', 'codex\sessions\2027\01\02') { New-Item -ItemType Directory (Join-Path $root $name) | Out-Null }
    $env:VEIN_HOME = $home_; $env:VEIN_THREAD = ''; $env:CODEX_HOME = Join-Path $root 'codex'
    foreach ($name in 'claude', 'codex') { Set-Content -Encoding ascii (Join-Path $root "agent\$name.cmd") "@echo off`r`necho Ready.`r`nmore >nul" }
    Set-Content -Encoding ascii (Join-Path $root 'chat.ps1') $chat
    Set-Content -Encoding ascii (Join-Path $root 'chat\claude.cmd') '@"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\chat.ps1"'
    $line = @{ type = 'event_msg'; payload = @{ type = 'token_count'; rate_limits = @{ limit_id = 'codex'; primary = @{ used_percent = 12.0; window_minutes = 300; resets_at = (Get-Seconds) + 9000 }; secondary = @{ used_percent = 63.0; window_minutes = 10080; resets_at = (Get-Seconds) + 400000 } } } }
    Set-Content -Encoding ascii (Join-Path $root 'codex\sessions\2027\01\02\rollout-1.jsonl') ($line | ConvertTo-Json -Compress -Depth 6)
    $shop = Join-Path $root 'shop'
    # One that Vein starts itself would not get this CODEX_HOME, and would show the numbers of the person's own account.
    $server = Start-Process -FilePath $Vein -ArgumentList "serve --home `"$home_`"" -WindowStyle Hidden -PassThru
    Wait-Until { Test-Path (Join-Path $home_ 'server.json') } 'the server' | Out-Null
    if ((Get-Content -Raw (Join-Path $home_ 'server.json') | ConvertFrom-Json).pid -ne $server.Id) { throw 'that is another server' }
    $claude = & $Vein run --name 'one' --cwd $shop (Join-Path $root 'agent\claude.cmd')
    if ($LASTEXITCODE -ne 0) { throw 'the first agent did not start' }

    $window = Start-Process -FilePath $App -PassThru
    Wait-Until { $window.Refresh(); if ($window.HasExited) { throw 'the window ended at once' }; $window.MainWindowHandle -ne 0 } 'the window' | Out-Null
    [void][VeinLimits.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 20000, 0, 0, 0x15)
    Wait-Until { Test-Path (Join-Path $home_ 'window.json') } 'the window to know the agent' | Out-Null
    Set-Size 1000 760
    if ((Measure-Foot $Grey) -gt 0) { throw 'there is a line without numbers' }
    Save-Step '1-none'

    Send-Limits 42 18 ((Get-Seconds) + 4000)
    & $Vein run --name 'two' --cwd $shop (Join-Path $root 'agent\codex.cmd') | Out-Null
    Wait-Until { @(Ask-Server 'limits.show' @{} | ForEach-Object { $_ }).Count -eq 2 } 'the limits of both' | Out-Null
    if ((@(Ask-Server 'limits.show' @{} | ForEach-Object { $_ }) | Where-Object { $_.agent -eq 'codex' }).week.used -ne 63) { throw 'the numbers of Codex are not the made-up ones' }
    Start-Sleep -Milliseconds 700
    if ((Measure-Foot $Grey) -eq 0 -or (Measure-Foot $Amber) -gt 0) { throw 'the lines are not grey' }
    Save-Step '2-normal'

    Send-Limits 91 18 ((Get-Seconds) + 4000)
    Wait-Until { (Measure-Foot $Amber) -gt 0 } 'an amber line' | Out-Null
    Save-Step '3-amber'
    Set-Size 1000 440
    if ((Measure-Foot $Amber) -gt 0 -or (Measure-Foot $Grey) -gt 0) { throw 'a low window has the lines' }
    Save-Step '4-low'
    Set-Size 1000 760

    # Together with "Next", which stays at the edge. In a window with less room than for both, "Next" stays alone.
    $asks = & $Vein run --chat --name 'three' --cwd $shop (Join-Path $root 'chat\claude.cmd')
    if ($LASTEXITCODE -ne 0) { throw 'the chat did not start' }
    & $Vein send $asks 'run it' | Out-Null
    & $Vein wait $asks --for blocked --timeout 30 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'the chat did not ask' }
    Start-Sleep -Milliseconds 1200
    Save-Step '5-next'
    Set-Size 1000 600
    Save-Step '6-next-alone'
    Set-Size 1000 760
    & $Vein kill $asks | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'the chat did not end' }

    # A window that opens later asks for them, and a limit that begins anew goes by itself.
    [void][VeinLimits.Win]::PostMessage($window.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $window.WaitForExit(5000)) { throw 'the window did not close within 5 seconds' }
    Send-Limits 97 18 ((Get-Seconds) + 12)
    $window = Start-Process -FilePath $App -PassThru
    Wait-Until { $window.Refresh(); $window.MainWindowHandle -ne 0 } 'the second window' | Out-Null
    [void][VeinLimits.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 20000, 0, 0, 0x15)
    Set-Size 1000 760
    Wait-Until { (Measure-Foot $Amber) -gt 0 } 'the amber line in the second window' | Out-Null
    Start-Sleep -Seconds 4
    Wait-Until { (Measure-Foot $Amber) -eq 0 } 'the limit to begin anew' | Out-Null
    if ((Measure-Foot $Grey) -eq 0) { throw 'the other limits went too' }
    Save-Step '7-anew'

    [void][VeinLimits.Win]::PostMessage($window.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $window.WaitForExit(5000)) { throw 'the window did not close within 5 seconds' }
    Write-Output 'ok: the lines came with the numbers, one got amber at 91 percent, a low window had none, and a limit that began anew went by itself'
    $code = 0
} catch {
    Write-Output "FAILED: $_"
    if ($window -and -not $window.HasExited) { $p = Get-Picture; $p.Save($Shot); $p.Dispose(); Write-Output "The window: $Shot" }
} finally {
    $ErrorActionPreference = 'Continue'
    if ($window -and -not $window.HasExited) { Stop-Process -Id $window.Id -Confirm:$false }
    if (Test-Path (Join-Path $home_ 'server.json')) { & $Vein server stop --force }
    if ($server -and -not $server.HasExited -and -not $server.WaitForExit(5000)) { Stop-Process -Id $server.Id -Confirm:$false }
    $env:VEIN_HOME = $before; $env:VEIN_THREAD = $thread; $env:CODEX_HOME = $codexHome
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
