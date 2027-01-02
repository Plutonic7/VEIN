# Checks in the real window how a person gets around: finding an agent of another space by a few letters, the menu of a right
# click, another name for an agent, closing tabs and bringing them back, and stopping an agent with and without "Undo".
#
# Uses a temporary VEIN_HOME with folders of its own, keeps the window below every screen, and stops only
# the window and the server that it started. Ctrl and Shift are held down in that window's own keyboard state only.
# The window still takes the keyboard when it opens. Run this through on-own-desktop.ps1 while someone is at the computer.
param(
    [string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'),
    [string]$App = (Join-Path $PSScriptRoot '..\vein-app.exe'),
    [string]$Shot = (Join-Path ([IO.Path]::GetTempPath()) 'vein-find.png')
)
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$App = (Resolve-Path $App).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-find-" + [Guid]::NewGuid().ToString('N'))
$home_ = Join-Path $root 'home'
$file = Join-Path $home_ 'window.json'
$before = $env:VEIN_HOME; $thread = $env:VEIN_THREAD
$window = $null

Add-Type -AssemblyName System.Drawing
Add-Type -Namespace VeinFind -Name Win -MemberDefinition @'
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
// Ctrl, Shift and a key, all in one go, so that the script cannot be on another thread in the middle.
public static void Shortcut(IntPtr window, char key) {
    uint me = GetCurrentThreadId(), it = GetWindowThreadProcessId(window, IntPtr.Zero);
    if (!AttachThreadInput(me, it, true)) throw new System.Exception("the window's keyboard could not be reached");
    byte[] keys = new byte[256];
    keys[0x11] = 0x80; keys[0xA2] = 0x80; keys[0x10] = 0x80; keys[0xA0] = 0x80;
    try { SetKeyboardState(keys); PostMessage(window, 0x100, (IntPtr)(int)key, (IntPtr)1); System.Threading.Thread.Sleep(200); }
    finally { SetKeyboardState(new byte[256]); AttachThreadInput(me, it, false); }
}
'@
[void][VeinFind.Win]::SetProcessDPIAware()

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
function Get-Scale { 1.1 * [VeinFind.Win]::GetDpiForWindow($window.MainWindowHandle) / 96 }

# Moves the pointer to a place in the window, given in points, and presses a button there: the left one, or with -Right the other.
function Press([double]$X, [double]$Y, [switch]$Right) {
    $k = Get-Scale
    $at = [IntPtr](([int]($Y * $k) -shl 16) -bor [int]($X * $k))
    $messages = if ($Right) { @(0x200, 0), @(0x204, 2), @(0x205, 0) } else { @(0x200, 0), @(0x201, 1), @(0x202, 0) }
    foreach ($m in $messages) { [void][VeinFind.Win]::PostMessage($window.MainWindowHandle, $m[0], [IntPtr]$m[1], $at); Start-Sleep -Milliseconds 50 }
    Start-Sleep -Milliseconds 300
}

# Each key is let go again, or the terminal takes the same one twice for a key that is held.
function Send-Text([string]$Text) {
    foreach ($c in $Text.ToCharArray()) {
        [void][VeinFind.Win]::PostMessage($window.MainWindowHandle, 0x102, [IntPtr][int]$c, [IntPtr]1)
        [void][VeinFind.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]([VeinFind.Win]::VkKeyScanW($c) -band 0xFF), [IntPtr]0xC0000001L)
        Start-Sleep -Milliseconds 10
    }
}
function Send-Key([int]$Key) {
    [void][VeinFind.Win]::PostMessage($window.MainWindowHandle, 0x100, [IntPtr]$Key, [IntPtr]1)
    [void][VeinFind.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]$Key, [IntPtr]0xC0000001L)
    Start-Sleep -Milliseconds 300
}
$Enter = 0x0D; $Escape = 0x1B

function Save-Picture {
    $r = New-Object VeinFind.Win+Rect
    [void][VeinFind.Win]::GetWindowRect($window.MainWindowHandle, [ref]$r)
    $picture = New-Object System.Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
    $g = [System.Drawing.Graphics]::FromImage($picture)
    $dc = $g.GetHdc(); [void][VeinFind.Win]::PrintWindow($window.MainWindowHandle, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $picture.Save($Shot); $picture.Dispose()
}

# Opens the field with Ctrl, Shift and $Key, types $Text, and takes the first thing found. Enter counts only once the field has
# been there for a moment.
function Find([char]$Key, [string]$Text) {
    [VeinFind.Win]::Shortcut($window.MainWindowHandle, $Key)
    Send-Text $Text
    Start-Sleep -Milliseconds 700
    Send-Key $Enter
}

# The space that is shown and its tabs, such as "shop: t1 | t2 | t3, t2 shown".
function Get-Shown {
    if (-not (Test-Path $file)) { return '' }
    $kept = Get-Content $file -Raw | ConvertFrom-Json
    $space = @($kept.spaces | Where-Object { $_.folder -eq $kept.chosen })[0]
    if (-not $space) { return '' }
    $tabs = @($space.tabs | ForEach-Object { ([regex]::Matches(($_.layout | ConvertTo-Json -Depth 20 -Compress), '"id":"([^"]+)"') | ForEach-Object { $_.Groups[1].Value }) -join '+' })
    "$(Split-Path $space.folder -Leaf): $($tabs -join ' | '), $($tabs[$space.shown]) shown"
}
function Wait-Shown([string]$Want, [string]$What) {
    try { Wait-Until { (Get-Shown) -eq $Want } $What | Out-Null } catch { throw "$_. It should be '$Want' and is '$(Get-Shown)'" }
}

function Get-Agent([string]$Id) { @(& $Vein ls --json | ConvertFrom-Json) | ForEach-Object { $_ } | Where-Object { $_.id -eq $Id } }

# Starts a shell in a folder and waits for its prompt.
function Start-Shell([string]$Name, [string]$Folder) {
    $id = & $Vein run --name $Name --cwd (Join-Path $root $Folder) powershell -NoLogo -NoProfile
    if ($LASTEXITCODE -ne 0) { throw "$Name did not start" }
    Wait-Until { @(& $Vein read $id) | Where-Object { $_ -match '^PS ' } } "the prompt of $Name" | Out-Null
    $id
}

# Stops the agent that is shown, and says yes to the question: 163 points to the left of the middle and 43 below it.
function Stop-Shown {
    Find 'P' 'stop thread'
    $k = Get-Scale; $r = New-Object VeinFind.Win+Rect
    [void][VeinFind.Win]::GetClientRect($window.MainWindowHandle, [ref]$r)
    Press ($r.Right / $k / 2 - 163) ($r.Bottom / $k / 2 + 43)
}

$code = 1
try {
    foreach ($name in 'home', 'shop', 'blog') { New-Item -ItemType Directory (Join-Path $root $name) | Out-Null }
    $env:VEIN_HOME = $home_; $env:VEIN_THREAD = ''
    $login = Start-Shell 'fix login' 'shop'
    $tests = Start-Shell 'login tests' 'shop'
    $search = Start-Shell 'add search' 'shop'
    $theme = Start-Shell 'new theme' 'blog'

    $window = Start-Process -FilePath $App -PassThru
    Wait-Until { $window.Refresh(); if ($window.HasExited) { throw 'the window ended at once' }; $window.MainWindowHandle -ne 0 } 'the window' | Out-Null
    [void][VeinFind.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 20000, 0, 0, 0x15)
    Wait-Until { Get-Shown } 'the spaces' | Out-Null
    Start-Sleep -Milliseconds 700

    # An agent of another space, by first letters, and back. What is typed then goes to it.
    Press 60 82
    Wait-Until { (Get-Shown) -like 'shop: *' } 'the first space' | Out-Null
    Find 'A' 'nt'
    Wait-Shown "blog: $theme, $theme shown" 'the agent of the other space'
    Start-Sleep -Milliseconds 500
    Send-Text "'found ' + 'it'"; Send-Key $Enter
    Wait-Until { @(& $Vein read $theme) | Where-Object { $_ -match '^found it$' } } 'the line in the agent that was found' | Out-Null
    foreach ($name in 'fix login', 'login tests', 'add search') { Find 'A' $name; Start-Sleep -Milliseconds 300 }
    Press 60 82
    # The space began with one of them, so the tabs stand in the order in which they were opened.
    Wait-Until { (Get-Shown) -like "shop: *, $search shown" } 'the three agents of the first space' | Out-Null
    $all = (Get-Shown) -replace '^shop: |, \S+ shown$', ''
    if (@($all -split ' \| ').Count -ne 3) { throw "the first space has the tabs $all" }

    # A right click opens a menu and chooses nothing. "Rename" is 214 points below the press, and Escape leaves the name.
    Press 100 182 -Right
    Start-Sleep -Milliseconds 500
    Save-Picture
    if ((Get-Shown) -ne "shop: $all, $search shown") { throw "a right click showed '$(Get-Shown)'" }
    Send-Key $Escape
    Press 100 182 -Right; Press 150 396
    Send-Text 'not this'; Send-Key $Escape
    Press 100 182 -Right; Press 150 396
    Send-Text 'sign in'; Send-Key $Enter
    Wait-Until { (Get-Agent $login).name -ne 'fix login' } 'the new name' | Out-Null
    $names = @($login, $tests, $search, $theme | ForEach-Object { (Get-Agent $_).name }) -join ', '
    if ($names -ne 'sign in, login tests, add search, new theme') { throw "the agents are called $names" }
    Find 'A' 'sign in'
    Wait-Shown "shop: $all, $login shown" 'the agent by its new name'

    # Its tab is closed and comes back to its place.
    $rest = @($all -split ' \| ' | Where-Object { $_ -ne $login }) -join ' | '
    [VeinFind.Win]::Shortcut($window.MainWindowHandle, 'W')
    Wait-Until { (Get-Shown) -like "shop: $rest, *" } 'the closed tab' | Out-Null
    [VeinFind.Win]::Shortcut($window.MainWindowHandle, 'U')
    Wait-Shown "shop: $all, $login shown" 'the tab that comes back'
    # The others, which come back together and leave the one that is shown.
    Find 'P' 'close the other tabs'
    Wait-Shown "shop: $login, $login shown" 'one tab alone'
    [VeinFind.Win]::Shortcut($window.MainWindowHandle, 'U')
    Wait-Shown "shop: $all, $login shown" 'all the other tabs, with one press'
    if (@(& $Vein ls --json | ConvertFrom-Json | ForEach-Object { $_ } | Where-Object { $_.status -eq 'Exited' }).Count) { throw 'closing a tab ended an agent' }

    # Stopped, and kept with "Undo": in the line at the bottom, in the middle of the panes, which begin at 240 points.
    Stop-Shown
    Start-Sleep -Milliseconds 500
    Save-Picture
    $k = Get-Scale; $r = New-Object VeinFind.Win+Rect
    [void][VeinFind.Win]::GetClientRect($window.MainWindowHandle, [ref]$r)
    Press (240 + ($r.Right / $k - 240) / 2 + 141) ($r.Bottom / $k - 43)
    Start-Sleep -Seconds 8
    if ((Get-Agent $login).status -eq 'Exited') { throw 'the agent was stopped in spite of "Undo"' }
    # Stopped without it: it goes on at first, and only it ends.
    Stop-Shown
    Start-Sleep -Seconds 2
    if ((Get-Agent $login).status -eq 'Exited') { throw 'the agent was stopped at once' }
    Wait-Until { (Get-Agent $login).status -eq 'Exited' } 'the end of the agent' | Out-Null
    foreach ($id in $tests, $search, $theme) { if ((Get-Agent $id).status -eq 'Exited') { throw "$id ended too" } }

    [void][VeinFind.Win]::PostMessage($window.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $window.WaitForExit(5000)) { throw 'the window did not close within 5 seconds' }
    if ($window.ExitCode -ne 0) { throw "the window closed with code $($window.ExitCode)" }
    Write-Output 'ok: an agent was found by letters, got a name from its menu, its tab and the others came back, and it was stopped only without "Undo"'
    $code = 0
} catch {
    Write-Output "FAILED: $_"
    if ($window -and -not $window.HasExited) { Save-Picture; Write-Output "The window: $Shot" }
} finally {
    $ErrorActionPreference = 'Continue'
    if ($window -and -not $window.HasExited) { Stop-Process -Id $window.Id -Confirm:$false }
    if (Test-Path (Join-Path $home_ 'server.json')) { & $Vein server stop --force }
    $env:VEIN_HOME = $before; $env:VEIN_THREAD = $thread
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
