# Checks in the real window the board above the panes: the columns are there, a press on a card opens its agent below them, the keys
# lead to a card and back, the board gives way in a low window. Then the view of a lead: its helpers stand at the right, a press opens
# one there, the way back is one press, and the panes from before come back. Nobody ends or is started anew by any of that.
#
# The agents are made up: chats that ask, work or are done as they are told. Keys and presses are posted to Vein's own window only.
# Uses a temporary VEIN_HOME, keeps the window below every screen, and stops only the window and the server that it started. Run this
# through on-own-desktop.ps1 while someone is at the computer.
param(
    [string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'),
    [string]$App = (Join-Path $PSScriptRoot '..\vein-app.exe'),
    # Where the pictures go.
    [string]$Pics = (Join-Path ([IO.Path]::GetTempPath()) 'vein-board-pictures')
)
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$App = (Resolve-Path $App).Path
New-Item -ItemType Directory -Force $Pics | Out-Null
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-board-" + [Guid]::NewGuid().ToString('N'))
$home_ = Join-Path $root 'home'
$file = Join-Path $home_ 'window.json'
$before = $env:VEIN_HOME; $thread = $env:VEIN_THREAD
$window = $null

Add-Type -AssemblyName System.Drawing
Add-Type -Namespace VeinBoard -Name Win -MemberDefinition @'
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
[void][VeinBoard.Win]::SetProcessDPIAware()
$Ctrl = 0x11, 0xA2; $Shift = 0x10, 0xA0; $Alt = 0x12, 0xA4
$Enter = 0x0D; $Left = 0x25; $Up = 0x26; $Right = 0x27; $Down = 0x28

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
function Get-Scale { 1.1 * [VeinBoard.Win]::GetDpiForWindow($window.MainWindowHandle) / 96 }
function Get-Size {
    $r = New-Object VeinBoard.Win+Rect
    [void][VeinBoard.Win]::GetClientRect($window.MainWindowHandle, [ref]$r)
    $k = Get-Scale
    @(($r.Right / $k), ($r.Bottom / $k))
}

# Moves the pointer to a place in the window, given in points, and presses the left button there.
function Press([double]$X, [double]$Y) {
    $k = Get-Scale
    $at = [IntPtr](([int]($Y * $k) -shl 16) -bor [int]($X * $k))
    foreach ($m in @(0x200, 0), @(0x201, 1), @(0x202, 0)) { [void][VeinBoard.Win]::PostMessage($window.MainWindowHandle, $m[0], [IntPtr]$m[1], $at); Start-Sleep -Milliseconds 50 }
    Start-Sleep -Milliseconds 300
}
function Send-Key([int]$Key) {
    [void][VeinBoard.Win]::PostMessage($window.MainWindowHandle, 0x100, [IntPtr]$Key, [IntPtr]1)
    [void][VeinBoard.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]$Key, [IntPtr]0xC0000001L)
    Start-Sleep -Milliseconds 300
}
function Save-Picture([string]$Name) {
    Start-Sleep -Milliseconds 700
    $r = New-Object VeinBoard.Win+Rect
    [void][VeinBoard.Win]::GetWindowRect($window.MainWindowHandle, [ref]$r)
    $picture = New-Object System.Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
    $g = [System.Drawing.Graphics]::FromImage($picture)
    $dc = $g.GetHdc(); [void][VeinBoard.Win]::PrintWindow($window.MainWindowHandle, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $picture.Save((Join-Path $Pics "$Name.png")); $picture.Dispose()
}
# Gives the window this size in points.
function Set-Size([double]$W, [double]$H) {
    $k = Get-Scale
    [void][VeinBoard.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 20000, [int]($W * $k), [int]($H * $k), 0x14)
    Start-Sleep -Milliseconds 700
}
function Shortcut([int]$Key, [int[]]$With) { [VeinBoard.Win]::Shortcut($window.MainWindowHandle, $Key, $With); Start-Sleep -Milliseconds 500 }

# Chooses the first command that has these words.
function Send-Command([string]$Words) {
    Shortcut 0x50 ($Ctrl + $Shift)
    foreach ($c in $Words.ToCharArray()) { [void][VeinBoard.Win]::PostMessage($window.MainWindowHandle, 0x102, [IntPtr][int]$c, [IntPtr]1); Start-Sleep -Milliseconds 20 }
    Start-Sleep -Milliseconds 300
    Send-Key $Enter
}

function Get-Agents { @(& $Vein ls --json | ConvertFrom-Json) | ForEach-Object { $_ } }
# Who runs, and as which process, so that one that was started anew would show.
function Get-Running { (Get-Agents | Where-Object { $_.status -ne 'exited' } | ForEach-Object { "$($_.id):$($_.pid)" } | Sort-Object) -join ' ' }
function Get-Kept { Get-Content $file -Raw | ConvertFrom-Json }
# The agents in the tab that is shown.
function Get-Shown {
    $kept = Get-Kept
    $space = $kept.spaces | Where-Object { $_.folder -eq $kept.chosen }
    if (-not $space -or -not $space.tabs) { return '' }
    ([regex]::Matches(($space.tabs[$space.shown].layout | ConvertTo-Json -Depth 20 -Compress), '"(t\d+)"') | ForEach-Object { $_.Groups[1].Value }) -join ' '
}
function Wait-Shown([string]$Want, [string]$What) { try { Wait-Until { (Get-Shown) -eq $Want } $What | Out-Null } catch { throw "$_. The panes should be '$Want' and are '$(Get-Shown)'" } }

$chat = @'
$out = [Console]::OpenStandardOutput()
function Say($s) { $b = [Text.Encoding]::UTF8.GetBytes($s + "`n"); $out.Write($b, 0, $b.Length); $out.Flush() }
while ($null -ne ($line = [Console]::In.ReadLine())) {
  $m = $line | ConvertFrom-Json
  if ($m.type -eq 'control_request') { Add-Content "$PSScriptRoot\requests.txt" $m.request.subtype; Say (@{ type = 'control_response'; response = @{ subtype = 'success'; request_id = $m.request_id; response = @{} } } | ConvertTo-Json -Compress -Depth 5) }
  elseif ($line.Contains('ask first')) { Say '{"type":"control_request","request_id":"r1","request":{"subtype":"can_use_tool","tool_name":"Bash","input":{"command":"npm publish"},"tool_use_id":"u1"}}' }
  elseif ($line.Contains('finish')) { Start-Sleep -Milliseconds 2000; Say '{"type":"assistant","message":{"role":"assistant","content":[{"type":"text","text":"All 42 tests pass now."}]}}'; Say '{"type":"result","is_error":false,"result":"All 42 tests pass now."}' }
}
'@

$code = 1
try {
    foreach ($name in 'home', 'shop') { New-Item -ItemType Directory (Join-Path $root $name) | Out-Null }
    $env:VEIN_HOME = $home_; $env:VEIN_THREAD = ''
    Set-Content -Encoding ascii (Join-Path $root 'chat.ps1') $chat
    Set-Content -Encoding ascii (Join-Path $root 'claude.cmd') '@"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0chat.ps1"'
    $shop = Join-Path $root 'shop'
    $ids = @{}
    # The first one leads the others.
    foreach ($name in 'checkout', 'design', 'payment form', 'tests', 'docs', 'review') {
        $ids[$name] = & $Vein run --chat --name $name --cwd $shop (Join-Path $root 'claude.cmd')
        if ($LASTEXITCODE -ne 0) { throw "$name did not start" }
        $env:VEIN_THREAD = $ids['checkout']
    }
    $env:VEIN_THREAD = ''
    & $Vein send $ids['checkout'] 'Split the checkout into parts and give each to somebody' | Out-Null
    & $Vein send $ids['design'] 'Draw the new look of the checkout' | Out-Null
    & $Vein send $ids['payment form'] 'Publish the package, but ask first' | Out-Null
    & $Vein wait $ids['payment form'] --for blocked --timeout 30 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'the payment form did not ask' }

    $window = Start-Process -FilePath $App -PassThru
    Wait-Until { $window.Refresh(); if ($window.HasExited) { throw 'the window ended at once' }; $window.MainWindowHandle -ne 0 } 'the window' | Out-Null
    Set-Size 1320 820
    Wait-Until { Test-Path $file } 'the window to know the agents' | Out-Null
    Start-Sleep -Milliseconds 1500
    # It finishes while the window looks on, so that it is known to be done.
    & $Vein send $ids['tests'] 'finish the tests' | Out-Null
    & $Vein wait $ids['tests'] --for idle --timeout 30 | Out-Null
    $running = Get-Running

    # Board: Ctrl+Shift+B. Its columns begin 8 points right of the list, which is 240 wide, and the first card is 74 points below the
    # top row of 36.
    Shortcut 0x42 ($Ctrl + $Shift)
    Wait-Until { (Get-Kept).board } 'the board' | Out-Null
    $wide = ((Get-Size)[0] - 240 - 40 - 16 - 18) / 4
    function Get-Column([int]$N) { 248 + $N * ($wide + 6) + $wide / 2 }
    Press (Get-Column 1) 120
    Wait-Until { (Get-Shown) } 'an agent below the board' | Out-Null
    $first = Get-Shown
    if ($first -notin $ids['checkout'], $ids['design']) { throw "the card of somebody who works opened $first" }
    Save-Picture 'board'
    Press (Get-Column 0) 120
    Wait-Shown $ids['payment form'] 'the card of the agent that waits'
    Press (Get-Column 2) 120
    Wait-Shown $ids['tests'] 'the card of the agent that is done'

    # With the keys: up to the board, one column to the left, and Enter.
    Shortcut $Up ($Ctrl + $Alt)
    Send-Key $Left
    Save-Picture 'board-keys'
    Send-Key $Enter
    Wait-Until { (Get-Shown) -in $ids['checkout'], $ids['design'] } 'the agent that the keys led to' | Out-Null

    # Low, narrow, and with everything larger.
    Set-Size 1320 380
    Save-Picture 'board-low'
    Set-Size 800 820
    Save-Picture 'board-narrow'
    Set-Size 1320 820
    foreach ($n in 1..2) { Shortcut 0xBB $Ctrl }
    Save-Picture 'board-large'
    Shortcut 0x30 $Ctrl
    Shortcut 0x42 ($Ctrl + $Shift)
    Wait-Until { -not (Get-Kept).board } 'the board to close' | Out-Null

    # The lead with its helpers, from the list of commands.
    $was = Get-Shown
    Send-Command 'lead with its helpers'
    Save-Picture 'lead'
    # The first card of the column, which has two fifths of what is between the list and the tools, is below a head of 36 and a title of 26.
    $all = (Get-Size)[0] - 240 - 40
    $side = [Math]::Max([Math]::Floor(($all - 6) * 0.4), 320)
    $column = 240 + $all - $side / 2
    Press $column 130
    Save-Picture 'lead-helper'
    if ((Get-Shown) -ne $was) { throw "the tab from before had '$was', and now '$(Get-Shown)'" }
    Shortcut 0x57 ($Ctrl + $Shift)
    Shortcut $Right ($Ctrl + $Alt)
    Send-Key $Down
    Save-Picture 'lead-keys'
    Send-Key 0x1B
    foreach ($n in 1..2) { Shortcut 0xBB $Ctrl }
    Save-Picture 'lead-large'
    Shortcut 0x30 $Ctrl
    Set-Size 860 820
    Save-Picture 'lead-narrow'
    Set-Size 1320 820
    Save-Picture 'lead-closed'
    Wait-Shown $was 'the panes from before'
    if ((Get-Running) -ne $running) { throw "there ran $running, and now $(Get-Running)" }
    if (@(Get-Content (Join-Path $root 'requests.txt') -ErrorAction SilentlyContinue) -contains 'interrupt') { throw 'an agent was interrupted' }

    [void][VeinBoard.Win]::PostMessage($window.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $window.WaitForExit(5000)) { throw 'the window did not close within 5 seconds' }
    Write-Output "ok: the board opened agents by a press and by the keys, gave way in a low window, a lead had its helpers beside it, the panes from before came back, and nobody ended. Pictures: $Pics"
    $code = 0
} catch {
    Write-Output "FAILED: $_"
    if ($window -and -not $window.HasExited) { try { Save-Picture 'failed'; Write-Output "The window: $(Join-Path $Pics 'failed.png')" } catch { Write-Output "no picture: $_" } }
} finally {
    $ErrorActionPreference = 'Continue'
    if ($window -and -not $window.HasExited) { Stop-Process -Id $window.Id -Confirm:$false }
    if (Test-Path (Join-Path $home_ 'server.json')) { & $Vein server stop --force }
    $env:VEIN_HOME = $before; $env:VEIN_THREAD = $thread
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
