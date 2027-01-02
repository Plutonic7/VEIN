# Drags in the real window with the messages that a mouse sends: a tab to the end of the row, a pane by its head below another one, an
# agent from the list beside a pane and then onto another space. Nothing moves before the button comes up, Escape leaves all as it is,
# and a click stays a click. The keys move a pane as well. At the end each agent is in one place and still the same process.
#
# Uses a temporary VEIN_HOME with folders of its own, keeps the window below every screen, and stops only the window and the server that
# it started. With -Pics it puts pictures into that folder. Run it through on-own-desktop.ps1 while someone is at the computer.
param(
    [string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'),
    [string]$App = (Join-Path $PSScriptRoot '..\vein-app.exe'),
    [string]$Pics = ''
)
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$App = (Resolve-Path $App).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-drag-" + [Guid]::NewGuid().ToString('N'))
$home_ = Join-Path $root 'home'
$file = Join-Path $home_ 'window.json'
$before = $env:VEIN_HOME; $thread = $env:VEIN_THREAD
$window = $null

Add-Type -AssemblyName System.Drawing
Add-Type -Namespace VeinDrag -Name Win -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern short VkKeyScanW(char c);
[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr window, uint message, IntPtr w, IntPtr l);
[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int cx, int cy, uint flags);
[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr window, IntPtr dc, uint flags);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr window);
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
public struct Rect { public int Left, Top, Right, Bottom; }
'@
[void][VeinDrag.Win]::SetProcessDPIAware()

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

# How many pixels a point has in the window, and the size of that in points.
function Get-Scale { 1.1 * [VeinDrag.Win]::GetDpiForWindow($window.MainWindowHandle) / 96 }
function Get-Size {
    $r = New-Object VeinDrag.Win+Rect
    [void][VeinDrag.Win]::GetClientRect($window.MainWindowHandle, [ref]$r)
    @(($r.Right / (Get-Scale)), ($r.Bottom / (Get-Scale)))
}

# What the mouse does at a place in the window, given in points: it moves there, or its left button goes down or up.
function Mouse([string]$What, [double[]]$At) {
    $k = Get-Scale
    $message, $held = switch ($What) { 'move' { 0x200, 0 } 'pull' { 0x200, 1 } 'down' { 0x201, 1 } 'up' { 0x202, 0 } }
    [void][VeinDrag.Win]::PostMessage($window.MainWindowHandle, $message, [IntPtr]$held, [IntPtr](([int]($At[1] * $k) -shl 16) -bor [int]($At[0] * $k)))
    Start-Sleep -Milliseconds 80
}
function Click([double[]]$At) { Mouse 'move' $At; Mouse 'down' $At; Mouse 'up' $At; Start-Sleep -Milliseconds 700 }

# "Move this pane" is the last entry of the menu of the free part of the row, and Up goes there at once.
function Open-Places {
    $k = Get-Scale
    $at = [IntPtr](([int](15 * $k) -shl 16) -bor [int](1100 * $k))
    foreach ($message in @(0x200, 0), @(0x204, 2), @(0x205, 0)) { [void][VeinDrag.Win]::PostMessage($window.MainWindowHandle, $message[0], [IntPtr]$message[1], $at); Start-Sleep -Milliseconds 80 }
    Start-Sleep -Milliseconds 300
    Send-Key $Up; Start-Sleep -Milliseconds 200; Send-Key $Enter; Start-Sleep -Milliseconds 400
}

# Takes what is at $From to $To in some steps, and does not let go.
function Hold([double[]]$From, [double[]]$To) {
    Mouse 'move' $From; Mouse 'down' $From
    foreach ($i in 1..6) { Mouse 'pull' @(($From[0] + ($To[0] - $From[0]) * $i / 6), ($From[1] + ($To[1] - $From[1]) * $i / 6)) }
    Start-Sleep -Milliseconds 300
}

# Each key is let go again, or the terminal takes the same one twice for a key that is held.
function Send-Text([string]$Text) {
    foreach ($c in $Text.ToCharArray()) {
        [void][VeinDrag.Win]::PostMessage($window.MainWindowHandle, 0x102, [IntPtr][int]$c, [IntPtr]1)
        [void][VeinDrag.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]([VeinDrag.Win]::VkKeyScanW($c) -band 0xFF), [IntPtr]0xC0000001L)
        Start-Sleep -Milliseconds 10
    }
}
function Send-Key([int]$Key) {
    [void][VeinDrag.Win]::PostMessage($window.MainWindowHandle, 0x100, [IntPtr]$Key, [IntPtr]1)
    [void][VeinDrag.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]$Key, [IntPtr]0xC0000001L)
    Start-Sleep -Milliseconds 300
}
$Enter = 0x0D; $Escape = 0x1B; $Up = 0x26; $Right = 0x27; $Down = 0x28

function Save-Picture([string]$Name) {
    if (-not $Pics) { return }
    $r = New-Object VeinDrag.Win+Rect
    [void][VeinDrag.Win]::GetWindowRect($window.MainWindowHandle, [ref]$r)
    $picture = New-Object System.Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
    $g = [System.Drawing.Graphics]::FromImage($picture)
    $dc = $g.GetHdc(); [void][VeinDrag.Win]::PrintWindow($window.MainWindowHandle, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $picture.Save((Join-Path $Pics "drag-$Name.png")); $picture.Dispose()
}

# The space with this folder, as the window keeps it.
function Get-Space([string]$Name) { $kept = Get-Content $file -Raw | ConvertFrom-Json; @($kept.spaces | Where-Object { (Split-Path $_.folder -Leaf) -eq $Name })[0] }
# How panes stand: "a | b" are beside each other and "a / b" below each other.
function Get-Order($Of) {
    if (-not $Of) { return 'nobody' }
    if ($Of.One) { return $Of.One.id }
    '(' + (@($Of.Split.parts | ForEach-Object { Get-Order $_.what }) -join $(if ($Of.Split.down) { ' / ' } else { ' | ' })) + ')'
}
# All tabs of a space, with a star at the one that is shown.
function Get-Tabs([string]$Name) {
    $s = Get-Space $Name
    $i = -1
    @($s.tabs | ForEach-Object { $i++; (Get-Order $_.layout) + $(if ($i -eq $s.shown) { '*' }) }) -join ', '
}
function Wait-Tabs([string]$Name, [string]$Want, [string]$What) {
    try { Wait-Until { (Get-Tabs $Name) -eq $Want } $What | Out-Null } catch { throw "$_. The tabs of $Name should be '$Want' and are '$(Get-Tabs $Name)'" }
}
# Nothing changes in a second.
function Test-Same([string]$Want, [string]$What) { Start-Sleep -Seconds 1; if ((Get-Tabs 'shop') -ne $Want) { throw "$What`: the tabs are '$(Get-Tabs 'shop')'" } }

function Open-Window {
    $script:window = Start-Process -FilePath $App -PassThru
    Wait-Until { $window.Refresh(); if ($window.HasExited) { throw 'the window ended at once' }; $window.MainWindowHandle -ne 0 } 'the window' | Out-Null
    [void][VeinDrag.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 20000, 1700, 1000, 0x14)
    Start-Sleep -Milliseconds 1500
}
function Close-Window {
    [void][VeinDrag.Win]::PostMessage($window.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $window.WaitForExit(5000)) { throw 'the window did not close within 5 seconds' }
    if ($window.ExitCode -ne 0) { throw "the window closed with code $($window.ExitCode)" }
}

# Starts a shell with a short prompt that says which process it is, and waits for that.
function Start-Shell([string]$Name, [string]$Folder) {
    $id = & $Vein run --name $Name --cwd (Join-Path $root $Folder) powershell -NoLogo -NoProfile -NoExit -Command "function prompt { 'PS' + `$PID + '> ' }"
    if ($LASTEXITCODE -ne 0) { throw "$Name did not start" }
    Wait-Until { @(& $Vein read $id) | Where-Object { $_ -match '^PS\d+>' } } "the prompt of $Name" | Out-Null
    $id
}
function Get-Process-Of([string]$Id) { (@(& $Vein read $Id) | Where-Object { $_ -match '^PS\d+>' } | Select-Object -Last 1) -replace '^PS(\d+)>.*$', '$1' }

$code = 1
try {
    foreach ($name in 'home', 'shop', 'web') { New-Item -ItemType Directory (Join-Path $root $name) | Out-Null }
    $env:VEIN_HOME = $home_; $env:VEIN_THREAD = ''
    $a = Start-Shell 'fix login' 'shop'
    $b = Start-Shell 'add search' 'shop'
    $c = Start-Shell 'write docs' 'shop'
    $w = Start-Shell 'web page' 'web'
    $all = @($a, $b, $c, $w)
    $were = @($all | ForEach-Object { Get-Process-Of $_ })

    # As a person could have left it: two tabs, the first one with two panes.
    Open-Window
    Wait-Until { (Test-Path $file) -and (Get-Space 'shop') -and (Get-Space 'web') } 'the spaces' | Out-Null
    Close-Window
    $kept = Get-Content $file -Raw | ConvertFrom-Json
    $kept.chosen = (Get-Space 'shop').folder
    foreach ($s in $kept.spaces) {
        $s.shown = 0
        $both = @{ Split = @{ down = $false; parts = @(@{ share = 0.5; what = @{ One = @{ id = $a } } }, @{ share = 0.5; what = @{ One = @{ id = $b } } }) } }
        $s.tabs = if ((Split-Path $s.folder -Leaf) -eq 'shop') { @(@{ name = ''; named = $false; layout = $both; focus = $a; alone = '' }, @{ name = ''; named = $false; layout = @{ One = @{ id = $c } }; focus = $c; alone = '' }) } else { @() }
    }
    [IO.File]::WriteAllText($file, ($kept | ConvertTo-Json -Depth 30 -Compress))
    Open-Window
    $h = $window.MainWindowHandle
    $wide, $high = Get-Size
    # The list: the rows of the spaces are 32 points apart, and below them are those of the agents, after the one of their folder.
    $spaces = @{}; $i = 0
    foreach ($s in (Get-Content $file -Raw | ConvertFrom-Json).spaces) { $spaces[(Split-Path $s.folder -Leaf)] = @(100, (81 + 32 * $i)); $i++ }
    function Get-Row([int]$At) { @(120, (66 + 64 + 9 + 30 + 15 + 32 * $At)) }
    $first = @(300, 18); $free = @(900, 18)
    $was = "($a | $b)*, $c"
    Wait-Tabs 'shop' $was 'the two tabs'
    Save-Picture '0-before'

    # A tab: only the line shows before the button comes up, and Escape leaves it where it is.
    Hold $first $free
    Save-Picture '1-tab'
    Test-Same $was 'a tab has moved before it was let go'
    Send-Key $Escape
    Mouse 'up' $free
    Test-Same $was 'a tab has moved after Escape'
    Hold $first $free; Mouse 'up' $free
    Wait-Tabs 'shop' "$c, ($a | $b)*" 'the tab at the end'
    # A click on the other one shows it, and the hand can shake a little.
    Mouse 'move' $first; Mouse 'down' $first; Mouse 'pull' @(303, 19); Mouse 'up' @(303, 19)
    Wait-Tabs 'shop' "$c*, ($a | $b)" 'the tab that was clicked'
    Start-Sleep -Milliseconds 700
    Hold $first $free; Mouse 'up' $free
    Wait-Tabs 'shop' "($a | $b), $c*" 'the shown tab at the end'
    Start-Sleep -Milliseconds 700
    Click $first
    Wait-Tabs 'shop' $was 'the tab with two panes'

    # A pane by its head, below the other one.
    $half = ($wide - 240) / 2
    $head = @(340, 54); $below = @((240 + $half * 1.5), ($high - 40))
    Hold $head $below
    Save-Picture '2-pane'
    Test-Same $was 'a pane has moved before it was let go'
    Mouse 'up' $below
    Wait-Tabs 'shop' "($b / $a)*, $c" 'the pane below the other one'
    Save-Picture '3-pane-after'

    # The same with the keys: Escape leaves it, Enter takes the place, and the arrows lead to another one.
    Open-Places
    Save-Picture '3-keys'
    Send-Key $Escape
    Test-Same "($b / $a)*, $c" 'a pane has moved after Escape'
    Open-Places; Send-Key $Right; Send-Key $Enter
    Wait-Tabs 'shop' "($b | $a)*, $c" 'the pane that the keys moved to the right'
    Open-Places; Send-Key $Down; Send-Key $Enter
    Wait-Tabs 'shop' "($b / $a)*, $c" 'the pane that the keys moved below'

    # The third agent, from the list to the left edge of the upper pane. It leaves its own tab.
    $left = @(260, ($high / 4))
    Hold (Get-Row 2) $left
    Save-Picture '4-agent'
    Mouse 'up' $left
    Wait-Tabs 'shop' "(($c | $b) / $a)*" 'the agent beside the upper pane'
    # It is typed into now.
    Send-Text "'here ' + 'now'"; Send-Key $Enter
    Wait-Until { @(& $Vein read $c) -match '^here now$' } 'what is typed in the agent that was dragged' | Out-Null

    # The first one onto the other space.
    Hold (Get-Row 0) $spaces['web']
    Save-Picture '5-space'
    Mouse 'up' $spaces['web']
    Wait-Tabs 'shop' "($c | $b)*" 'the space that it left'
    Wait-Until { (Get-Tabs 'web') -match "$a" } 'the agent in the other space' | Out-Null
    Save-Picture '6-after'

    $now = @($all | ForEach-Object { Get-Process-Of $_ })
    if (($now -join ' ') -ne ($were -join ' ')) { throw "the processes were $were and are $now" }
    Close-Window
    Write-Output 'ok: a tab, a pane and two agents were dragged to where the light was, the keys did the same, nothing moved before that or after Escape, a click stayed a click, and every agent is the same process'
    $code = 0
} catch {
    Write-Output "FAILED: $_"
    if ($window -and -not $window.HasExited) { Save-Picture 'failed' }
} finally {
    $ErrorActionPreference = 'Continue'
    if ($window -and -not $window.HasExited) { Stop-Process -Id $window.Id -Confirm:$false }
    if (Test-Path (Join-Path $home_ 'server.json')) { & $Vein server stop --force }
    $env:VEIN_HOME = $before; $env:VEIN_THREAD = $thread
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
