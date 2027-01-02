# Checks in the real window that agents come back after a restart: the server is ended the hard way, and the two agents that ran are
# asleep with their numbers and tabs. A press on "Wake" goes on with the conversation of one, and "Wake all" with the other.
#
# The agents are made up: each tells its conversation as Claude Code does, and prints with what it was started. Presses are posted
# to Vein's own window only, so it needs neither the keyboard nor the mouse. Uses a temporary VEIN_HOME, keeps the window below every
# screen, and stops only the window and the servers that it started. The window still takes the keyboard when it opens. Run this through
# on-own-desktop.ps1 while someone is at the computer.
param(
    [string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'),
    [string]$App = (Join-Path $PSScriptRoot '..\vein-app.exe'),
    [string]$Shot = (Join-Path ([IO.Path]::GetTempPath()) 'vein-restart.png')
)
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$App = (Resolve-Path $App).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-restart-" + [Guid]::NewGuid().ToString('N'))
$home_ = Join-Path $root 'home'
$file = Join-Path $home_ 'window.json'
$before = $env:VEIN_HOME; $thread = $env:VEIN_THREAD
$window = $null
$taken = 0

Add-Type -AssemblyName System.Drawing
Add-Type -Namespace VeinRestart -Name Win -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern short VkKeyScanW(char c);
[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr window, uint message, IntPtr w, IntPtr l);
[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int cx, int cy, uint flags);
[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr window, IntPtr dc, uint flags);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr window);
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr window, IntPtr process);
[DllImport("user32.dll")] public static extern bool AttachThreadInput(uint from, uint to, bool on);
[DllImport("user32.dll")] public static extern bool SetKeyboardState(byte[] keys);
[DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
public struct Rect { public int Left, Top, Right, Bottom; }
static void With(IntPtr window, System.Action what) {
    uint me = GetCurrentThreadId(), it = GetWindowThreadProcessId(window, IntPtr.Zero);
    if (!AttachThreadInput(me, it, true)) throw new System.Exception("the window's keyboard could not be reached");
    try { what(); } finally { AttachThreadInput(me, it, false); }
}
// A key with others held down, all in one go, so that the script cannot be on another thread in the middle.
public static void Shortcut(IntPtr window, int key, int[] with) {
    With(window, () => {
        byte[] keys = new byte[256];
        foreach (int k in with) keys[k] = 0x80;
        try { SetKeyboardState(keys); PostMessage(window, 0x100, (IntPtr)key, (IntPtr)1); System.Threading.Thread.Sleep(200); }
        finally { SetKeyboardState(new byte[256]); }
    });
}
'@
[void][VeinRestart.Win]::SetProcessDPIAware()
$Ctrl = 0x11, 0xA2; $Shift = 0x10, 0xA0; $Alt = 0x12, 0xA4
$Enter = 0x0D; $Escape = 0x1B; $Space = 0x20; $Right = 0x27; $Down = 0x28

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

# How many pixels a point has in the window, and how large that is in points.
function Get-Scale { 1.1 * [VeinRestart.Win]::GetDpiForWindow($window.MainWindowHandle) / 96 }
function Get-Size {
    $r = New-Object VeinRestart.Win+Rect
    [void][VeinRestart.Win]::GetClientRect($window.MainWindowHandle, [ref]$r)
    $k = Get-Scale
    @(($r.Right / $k), ($r.Bottom / $k))
}

# Moves the pointer to a place in the window, given in points, and presses the left button there.
function Press([double]$X, [double]$Y) {
    $k = Get-Scale
    $at = [IntPtr](([int]($Y * $k) -shl 16) -bor [int]($X * $k))
    foreach ($m in @(0x200, 0), @(0x201, 1), @(0x202, 0)) { [void][VeinRestart.Win]::PostMessage($window.MainWindowHandle, $m[0], [IntPtr]$m[1], $at); Start-Sleep -Milliseconds 50 }
    Start-Sleep -Milliseconds 300
}
function Send-Text([string]$Text) {
    foreach ($c in $Text.ToCharArray()) {
        [void][VeinRestart.Win]::PostMessage($window.MainWindowHandle, 0x102, [IntPtr][int]$c, [IntPtr]1)
        [void][VeinRestart.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]([VeinRestart.Win]::VkKeyScanW($c) -band 0xFF), [IntPtr]0xC0000001L)
        Start-Sleep -Milliseconds 10
    }
}
function Send-Key([int]$Key) {
    [void][VeinRestart.Win]::PostMessage($window.MainWindowHandle, 0x100, [IntPtr]$Key, [IntPtr]1)
    [void][VeinRestart.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]$Key, [IntPtr]0xC0000001L)
    Start-Sleep -Milliseconds 300
}
function Save-Picture {
    $r = New-Object VeinRestart.Win+Rect
    [void][VeinRestart.Win]::GetWindowRect($window.MainWindowHandle, [ref]$r)
    $picture = New-Object System.Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
    $g = [System.Drawing.Graphics]::FromImage($picture)
    $dc = $g.GetHdc(); [void][VeinRestart.Win]::PrintWindow($window.MainWindowHandle, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $script:taken++
    $picture.Save(($Shot -replace '\.png$', "-$script:taken.png")); $picture.Dispose()
}

function Get-Agent([string]$Id) { @(& $Vein ls --json | ConvertFrom-Json) | ForEach-Object { $_ } | Where-Object { $_.id -eq $Id } }
# Like the real one it says with a hook what it calls its conversation, which is the one that it is given or a new one.
$agent = @'
$all = $args -join ' '
$id = if ($all -match '--resume (\S+)') { $Matches[1] } else { "talk-$env:VEIN_THREAD" }
Add-Content "$PSScriptRoot\started.txt" "$env:VEIN_THREAD $all"
"{`"hook_event_name`":`"UserPromptSubmit`",`"session_id`":`"$id`",`"prompt`":`"Hi`"}" | & 'VEIN_EXE' hook
Write-Host "Ready, $id"
while ($true) { Start-Sleep 1 }
'@
function Get-Started { $f = Join-Path $root 'started.txt'; if (Test-Path $f) { @(Get-Content $f) } else { @() } }
function Open-Window {
    $script:window = Start-Process -FilePath $App -PassThru
    Wait-Until { $window.Refresh(); if ($window.HasExited) { throw 'the window ended at once' }; $window.MainWindowHandle -ne 0 } 'the window' | Out-Null
    [void][VeinRestart.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 20000, 0, 0, 0x15)
    Start-Sleep -Milliseconds 2000
}
function Close-Window {
    [void][VeinRestart.Win]::PostMessage($window.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $window.WaitForExit(5000)) { throw 'the window did not close within 5 seconds' }
}
function Test-Asleep([string]$Id) { (Get-Agent $Id).asleep -eq $true }

$code = 1
try {
    foreach ($name in 'home', 'shop') { New-Item -ItemType Directory (Join-Path $root $name) | Out-Null }
    $env:VEIN_HOME = $home_; $env:VEIN_THREAD = ''
    Set-Content -Encoding ascii (Join-Path $root 'agent.ps1') $agent.Replace('VEIN_EXE', $Vein)
    Set-Content -Encoding ascii (Join-Path $root 'claude.cmd') '@"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0agent.ps1" %*'
    $ids = foreach ($name in 'first', 'second') {
        & $Vein run --name $name --cwd (Join-Path $root 'shop') (Join-Path $root 'claude.cmd') --model opus
        if ($LASTEXITCODE -ne 0) { throw "$name did not start" }
    }
    Wait-Until { $f = Join-Path $home_ 'agents.json'; (Test-Path $f) -and (@((Get-Content $f -Raw | ConvertFrom-Json).agents).Count -eq 2) } 'both agents to be written down' | Out-Null
    Open-Window
    # The first in the list, so that it has a tab.
    Press 100 100
    Start-Sleep -Milliseconds 800
    Close-Window

    Stop-Process -Id (Get-Content (Join-Path $home_ 'server.json') -Raw | ConvertFrom-Json).pid -Force
    Start-Sleep -Milliseconds 1000
    Open-Window
    Save-Picture
    foreach ($id in $ids) { if (-not (Test-Asleep $id)) { throw "$id is not asleep after the restart" } }
    if (@(Get-Started).Count -ne 2) { throw 'an agent started without a press' }

    # "Wake" is in the middle of the pane, and that for the others at the lower right of the list.
    $size = Get-Size
    Press (240 + ($size[0] - 280) / 2 - 35) (40 + ($size[1] - 40) / 2 + 45)
    Wait-Until { @(Get-Started).Count -eq 3 } 'the first agent to be woken' | Out-Null
    $one = @(Get-Started)[2].Split(' ')[0]
    if (@($ids) -notcontains $one) { throw "$one was not there before" }
    $last = @(Get-Started)[2]
    if ($last -notmatch "--model opus" -or $last -notmatch "--resume talk-$one$") { throw "it was started with '$last'" }
    Wait-Until { @(& $Vein read $one) | Where-Object { $_ -match "^Ready, talk-$one" } } 'the agent that was woken' | Out-Null
    Start-Sleep -Milliseconds 1000
    Save-Picture
    $other = @($ids) | Where-Object { $_ -ne $one }
    if (-not (Test-Asleep $other)) { throw 'the other one was woken too' }

    # With one left the button is only "Wake", which is 50 points wide. Until the first one is up it says "Waking" and takes no press.
    foreach ($i in 1..8) {
        Press 232 ($size[1] - 18)
        foreach ($j in 1..10) { if (Test-Asleep $other) { Start-Sleep -Milliseconds 100 } }
        if (-not (Test-Asleep $other)) { break }
    }
    if (Test-Asleep $other) { throw 'the other agent was not woken' }
    Wait-Until { @(Get-Started)[3] -match "^$other .*--resume talk-$other$" } 'the conversation of the other agent' | Out-Null
    Start-Sleep -Milliseconds 800
    Save-Picture
    if (@(Get-Started).Count -ne 4) { throw 'an agent was started twice' }
    Close-Window
    Write-Output 'ok: after the server was ended the hard way two agents were asleep with their numbers, and each went on with its conversation once it was woken'
    $code = 0
} catch {
    Write-Output "FAILED: $_"
    if ($window -and -not $window.HasExited) { Save-Picture; Write-Output "The window: $Shot, with the number $taken" }
} finally {
    $ErrorActionPreference = 'Continue'
    if ($window -and -not $window.HasExited) { Stop-Process -Id $window.Id -Confirm:$false }
    if (Test-Path (Join-Path $home_ 'server.json')) { & $Vein server stop --force }
    $env:VEIN_HOME = $before; $env:VEIN_THREAD = $thread
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
