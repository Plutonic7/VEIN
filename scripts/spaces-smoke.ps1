# Checks the spaces, folders and tabs in the real window: which agents share a space, the folder of one in a git worktree,
# dropdowns, the tabs in the top row, going from one space to another and coming back.
#
# Uses a temporary VEIN_HOME with folders of its own, keeps the window below every screen, and stops only
# the window and the server that it started. Ctrl, Alt and Shift are held down in that window's own keyboard state only.
# The window still takes the keyboard when it opens. Run this through on-own-desktop.ps1 while someone is at the computer.
param(
    [string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'),
    [string]$App = (Join-Path $PSScriptRoot '..\vein-app.exe'),
    [string]$Shot = (Join-Path ([IO.Path]::GetTempPath()) 'vein-spaces.png')
)
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$App = (Resolve-Path $App).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-spaces-" + [Guid]::NewGuid().ToString('N'))
$home_ = Join-Path $root 'home'
$before = $env:VEIN_HOME; $thread = $env:VEIN_THREAD
$window = $null

Add-Type -AssemblyName System.Drawing
Add-Type -Namespace VeinSpaces -Name Win -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern short VkKeyScanW(char c);
[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr window, uint message, IntPtr w, IntPtr l);
[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int cx, int cy, uint flags);
[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr window, IntPtr dc, uint flags);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr window);
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr window, IntPtr process);
[DllImport("user32.dll")] public static extern bool AttachThreadInput(uint from, uint to, bool on);
[DllImport("user32.dll")] public static extern bool SetKeyboardState(byte[] keys);
[DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
public struct Rect { public int Left, Top, Right, Bottom; }
// All in one go, so that the script cannot be on another thread in the middle.
public static void Shortcut(IntPtr window, int key, bool alt) {
    uint me = GetCurrentThreadId(), it = GetWindowThreadProcessId(window, IntPtr.Zero);
    if (!AttachThreadInput(me, it, true)) throw new System.Exception("the window's keyboard could not be reached");
    byte[] keys = new byte[256];
    keys[0x11] = 0x80; keys[0xA2] = 0x80;
    if (alt) { keys[0x12] = 0x80; keys[0xA4] = 0x80; } else { keys[0x10] = 0x80; keys[0xA0] = 0x80; }
    try { SetKeyboardState(keys); PostMessage(window, 0x100, (IntPtr)key, (IntPtr)(alt ? 0x1000001 : 1)); System.Threading.Thread.Sleep(200); }
    finally { SetKeyboardState(new byte[256]); AttachThreadInput(me, it, false); }
}
// The same with Ctrl alone.
public static void Control(IntPtr window, int key) {
    uint me = GetCurrentThreadId(), it = GetWindowThreadProcessId(window, IntPtr.Zero);
    if (!AttachThreadInput(me, it, true)) throw new System.Exception("the window's keyboard could not be reached");
    byte[] keys = new byte[256];
    keys[0x11] = 0x80; keys[0xA2] = 0x80;
    try { SetKeyboardState(keys); PostMessage(window, 0x100, (IntPtr)key, (IntPtr)1); System.Threading.Thread.Sleep(200); }
    finally { SetKeyboardState(new byte[256]); AttachThreadInput(me, it, false); }
}
'@
[void][VeinSpaces.Win]::SetProcessDPIAware()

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

function Open-Window {
    $script:window = Start-Process -FilePath $App -PassThru
    Wait-Until { $window.Refresh(); if ($window.HasExited) { throw 'the window ended at once' }; $window.MainWindowHandle -ne 0 } 'the window' | Out-Null
    [void][VeinSpaces.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 20000, 0, 0, 0x15)
}

function Close-Window {
    [void][VeinSpaces.Win]::PostMessage($window.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $window.WaitForExit(5000)) { throw 'the window did not close within 5 seconds' }
    if ($window.ExitCode -ne 0) { throw "the window closed with code $($window.ExitCode)" }
}

# Presses on a place in the window, given in points.
function Press([int]$X, [int]$Y) {
    $h = $window.MainWindowHandle
    $k = 1.1 * [VeinSpaces.Win]::GetDpiForWindow($h) / 96
    $at = [IntPtr](([int]($Y * $k) -shl 16) -bor [int]($X * $k))
    [void][VeinSpaces.Win]::PostMessage($h, 0x200, [IntPtr]0, $at); Start-Sleep -Milliseconds 50
    [void][VeinSpaces.Win]::PostMessage($h, 0x201, [IntPtr]1, $at); Start-Sleep -Milliseconds 50
    [void][VeinSpaces.Win]::PostMessage($h, 0x202, [IntPtr]0, $at); Start-Sleep -Milliseconds 200
}

function Save-Picture {
    $r = New-Object VeinSpaces.Win+Rect
    [void][VeinSpaces.Win]::GetWindowRect($window.MainWindowHandle, [ref]$r)
    $picture = New-Object System.Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
    $g = [System.Drawing.Graphics]::FromImage($picture)
    $dc = $g.GetHdc(); [void][VeinSpaces.Win]::PrintWindow($window.MainWindowHandle, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $picture.Save($Shot); $picture.Dispose()
}

# Types a line. Each key is let go again, or the terminal takes the same one twice for a key that is held, and what
# reaches the shell can have a character too many or too few.
function Send-Line([string]$Text) {
    $h = $window.MainWindowHandle
    $up = [IntPtr]0xC0000001L
    foreach ($c in $Text.ToCharArray()) {
        [void][VeinSpaces.Win]::PostMessage($h, 0x102, [IntPtr][int]$c, [IntPtr]1)
        [void][VeinSpaces.Win]::PostMessage($h, 0x101, [IntPtr]([VeinSpaces.Win]::VkKeyScanW($c) -band 0xFF), $up)
        Start-Sleep -Milliseconds 5
    }
    [void][VeinSpaces.Win]::PostMessage($h, 0x100, [IntPtr]0x0D, [IntPtr]1)
    [void][VeinSpaces.Win]::PostMessage($h, 0x101, [IntPtr]0x0D, $up)
}

function Read-Lines([string]$Of, [string]$Pattern) { @(& $Vein read $Of) | Where-Object { $_ -match $Pattern } }

# Types until agent $Of answers. Keys that come before the window shows it are lost, so $Text must be harmless
# when its start is missing.
function Send-Until([string]$Of, [string]$Text, [string]$Pattern) {
    for ($try = 0; $try -lt 5; $try++) {
        Send-Line $Text
        $until = (Get-Date).AddSeconds(2)
        while ((Get-Date) -lt $until) { if (Read-Lines $Of $Pattern) { return }; Start-Sleep -Milliseconds 100 }
    }
    throw "gave up waiting for $Of"
}

# What the window has kept, once $Right says that it is right.
function Wait-Kept([scriptblock]$Right, [string]$What) {
    Wait-Until {
        $file = Join-Path $home_ 'window.json'
        if (Test-Path $file) { $kept = Get-Content $file -Raw | ConvertFrom-Json; if (& $Right $kept) { $kept } }
    } $What
}

# How many columns a thread has, asked in its own terminal.
function Get-ThreadWidth([string]$Of) {
    $mark = [Guid]::NewGuid().ToString('N').Substring(0, 8)
    & $Vein send $Of "'$mark ' + [Console]::WindowWidth" | Out-Null
    [int]((Wait-Until { Read-Lines $Of "^$mark \d+$" } "the width of $Of") -split ' ')[1]
}

# Moves the pointer to a place in the window, given in points, and presses the middle button there.
function Press-Middle([int]$X, [int]$Y) {
    $h = $window.MainWindowHandle
    $k = 1.1 * [VeinSpaces.Win]::GetDpiForWindow($h) / 96
    $at = [IntPtr](([int]($Y * $k) -shl 16) -bor [int]($X * $k))
    foreach ($message in @(0x200, 0), @(0x207, 0x10), @(0x208, 0)) { [void][VeinSpaces.Win]::PostMessage($h, $message[0], [IntPtr]$message[1], $at); Start-Sleep -Milliseconds 50 }
    Start-Sleep -Milliseconds 200
}

# The tabs of a space, such as "t1 | t2+t3 (1) t2": who is in them, which one is shown, and who has the focus in it.
function Get-Tabs($Kept, [string]$Name = 'shop') {
    $space = @($Kept.spaces | Where-Object { (Split-Path $_.folder -Leaf) -eq $Name })[0]
    $all = foreach ($tab in $space.tabs) { ([regex]::Matches(($tab.layout | ConvertTo-Json -Depth 20 -Compress), '"id":"([^"]+)"') | ForEach-Object { $_.Groups[1].Value } | Sort-Object) -join '+' }
    "$($all -join ' | ') ($($space.shown)) $(@($space.tabs)[$space.shown].focus)"
}

function Get-Home($Kept, [string]$Id) { Split-Path (@($Kept.homes | Where-Object { $_.thread -eq $Id })[0].folder) -Leaf }

# Starts a shell in a folder, as if agent $By had done it.
function Start-Shell([string]$Name, [string]$Folder, [string]$By = '') {
    $env:VEIN_THREAD = $By
    $id = & $Vein run --name $Name --cwd $Folder powershell -NoLogo -NoProfile
    $env:VEIN_THREAD = $thread
    if ($LASTEXITCODE -ne 0) { throw "$Name did not start" }
    $id
}

# Tells Vein about a subagent, the way Claude Code does.
function Send-Hook([string]$Id, [string]$Event_, [string]$Agent) {
    $env:VEIN_THREAD = $Id
    @{ hook_event_name = $Event_; agent_id = $Agent; agent_type = 'Explore' } | ConvertTo-Json -Compress | & $Vein hook
    $env:VEIN_THREAD = $thread
}

$code = 1
try {
    foreach ($name in 'home', 'shop', 'blog', 'notes') { New-Item -ItemType Directory (Join-Path $root $name) | Out-Null }
    $env:VEIN_HOME = $home_
    foreach ($name in 'shop', 'blog') {
        $at = Join-Path $root $name
        git -C $at init -q
        git -C $at -c user.name=smoke -c user.email=smoke@example.invalid commit -q --allow-empty -m first
    }
    # A worktree that Vein has not made.
    $ErrorActionPreference = 'Continue'
    git -C (Join-Path $root 'shop') worktree add -q (Join-Path $root 'trees\search') 2>$null
    $ErrorActionPreference = 'Stop'

    $login = Start-Shell 'fix login' (Join-Path $root 'shop')
    $tests = Start-Shell 'login tests' (Join-Path $root 'shop') $login
    $search = Start-Shell 'add search' (Join-Path $root 'trees\search')
    $theme = Start-Shell 'new theme' (Join-Path $root 'blog')
    $post = Start-Shell 'first post' (Join-Path $root 'blog')
    $list = Start-Shell 'sort notes' (Join-Path $root 'notes')
    foreach ($agent in 'a1', 'a2', 'a3') { Send-Hook $login 'SubagentStart' $agent }
    Send-Hook $login 'SubagentStop' 'a3'
    Wait-Until { @(& $Vein read $theme) | Where-Object { $_ -match '^PS ' } } 'the prompt' | Out-Null
    & $Vein send $theme '$Host.UI.RawUI.WindowTitle = ''Action Required''' | Out-Null
    Wait-Until { @(& $Vein ls --json | ConvertFrom-Json) | ForEach-Object { $_ } | Where-Object { $_.id -eq $theme -and $_.status -eq 'Blocked' } } 'the agent that waits' | Out-Null

    Open-Window
    $kept = Wait-Kept { param($k) @($k.homes).Count -eq 6 -and $k.chosen } 'the spaces'
    if (@($kept.spaces).Count -ne 3) { throw "there are $(@($kept.spaces).Count) spaces: $($kept | ConvertTo-Json -Depth 9 -Compress)" }
    foreach ($id in $login, $tests, $search) { if ((Get-Home $kept $id) -ne 'shop') { throw "$id is in $(Get-Home $kept $id)" } }
    if ((Get-Home $kept $list) -ne 'notes' -or (Split-Path $kept.chosen -Leaf) -ne 'blog') { throw "the window shows $($kept.chosen), and $list is in $(Get-Home $kept $list)" }

    # The first space, and the first arrow in it.
    Press 60 80
    $kept = Wait-Kept { param($k) (Split-Path $k.chosen -Leaf) -eq 'shop' } 'the other space'
    # The main folder has one agent, with the other one in its dropdown, and below it is the worktree with its own.
    $folders = (Join-Path $root 'shop').ToLower(), (Join-Path $root 'trees\search').ToLower()
    Press 100 215
    Wait-Kept { param($k) (@($k.shut) -join ',') -eq $folders[0] } 'the closed main folder' | Out-Null
    Press 100 247
    Wait-Kept { param($k) (@($k.shut) -join ',') -eq ($folders -join ',') } 'the closed worktree' | Out-Null
    Press 100 247
    Press 100 215
    Wait-Kept { param($k) @($k.shut).Count -eq 0 } 'both folders open again' | Out-Null
    Press 35 247
    $kept = Wait-Kept { param($k) @($k.unfolded) -contains $login } 'the open dropdown'
    Start-Sleep -Milliseconds 700
    Save-Picture

    # What is typed goes to the agent that is shown, once, also after going to another space and back.
    Send-Until $search 'echo begin' '^begin$'
    Press 60 145
    Wait-Kept { param($k) (Split-Path $k.chosen -Leaf) -eq 'notes' } 'the third space' | Out-Null
    Send-Until $list 'echo begin' '^begin$'
    Send-Line "'in ' + 'notes'"
    Wait-Until { Read-Lines $list '^in notes$' } 'the line in the third space' | Out-Null
    Press 60 80
    Wait-Kept { param($k) (Split-Path $k.chosen -Leaf) -eq 'shop' } 'the first space again' | Out-Null
    Start-Sleep -Milliseconds 700
    Send-Line "'in ' + 'shop'"
    Wait-Until { Read-Lines $search '^in shop$' } 'the line in the first space' | Out-Null
    foreach ($id in $login, $tests, $search, $theme, $post, $list) {
        $want = if ($id -eq $search) { 'in shop' } elseif ($id -eq $list) { 'in notes' } else { '' }
        $got = @(Read-Lines $id '^in (shop|notes)$')
        if (($got -join ',') -ne $want) { throw "$id got '$($got -join ',')' and not '$want'" }
    }
    # The keys: Page Down twice, and Page Up around the start of the list.
    $h = $window.MainWindowHandle
    foreach ($step in @(0x22, 'blog'), @(0x22, 'notes'), @(0x21, 'blog'), @(0x21, 'shop'), @(0x21, 'notes'), @(0x22, 'shop')) {
        [VeinSpaces.Win]::Shortcut($h, $step[0], $true)
        Wait-Kept { param($k) (Split-Path $k.chosen -Leaf) -eq $step[1] } "the space $($step[1]) by its key" | Out-Null
    }

    # A press in the list opens each in a tab of its own, with the whole width.
    Press 100 247
    Wait-Kept { param($k) (Get-Tabs $k) -eq "$search | $login (1) $login" } 'a tab for the first agent' | Out-Null
    Press 100 279
    Wait-Kept { param($k) (Get-Tabs $k) -eq "$search | $login | $tests (2) $tests" } 'a tab for the second agent' | Out-Null
    Start-Sleep -Milliseconds 500
    $wide = Get-ThreadWidth $tests
    # Its tab closed with the middle button, the first one runs on and goes into the empty pane beside the second one.
    Press-Middle 430 18
    Wait-Kept { param($k) (Get-Tabs $k) -eq "$search | $tests (1) $tests" } 'the tab to close' | Out-Null
    if ((Get-ThreadWidth $login) -ne $wide) { throw "one agent alone has $wide columns, and another had $(Get-ThreadWidth $login)" }
    [VeinSpaces.Win]::Shortcut($h, 0x44, $false)
    Start-Sleep -Milliseconds 500
    Press 100 247
    $both = (@($login, $tests) | Sort-Object) -join '+'
    Wait-Kept { param($k) (Get-Tabs $k) -eq "$search | $both (1) $login" } 'the tab that they share' | Out-Null
    Start-Sleep -Milliseconds 500
    $half = Get-ThreadWidth $tests
    if ([Math]::Abs((Get-ThreadWidth $login) - $half) -gt 1 -or $half -gt $wide / 2) { throw "beside each other they have $half and $(Get-ThreadWidth $login) of $wide columns" }
    # The focus goes to the pane at the left. The next space gets two tabs, and its first one is shown.
    [VeinSpaces.Win]::Shortcut($h, 0x25, $true)
    $mine = "$search | $both (1) $tests"
    Wait-Kept { param($k) (Get-Tabs $k) -eq $mine } 'the focus in the pane at the left' | Out-Null
    [VeinSpaces.Win]::Shortcut($h, 0x22, $true)
    Wait-Kept { param($k) (Split-Path $k.chosen -Leaf) -eq 'blog' } 'the space with two more agents' | Out-Null
    # All of its agents are in the main folder, so no folder is above them.
    Press 100 247
    Wait-Kept { param($k) (Get-Tabs $k 'blog') -eq "$theme | $post (1) $post" } 'its second tab' | Out-Null
    [VeinSpaces.Win]::Control($h, 0x09)
    $other = "$theme | $post (0) $theme"
    Wait-Kept { param($k) (Get-Tabs $k 'blog') -eq $other } 'its first tab, by the key' | Out-Null
    # There and back, both spaces are as they were, and what is typed goes to who had the focus.
    $kept = $null
    foreach ($step in @(0x21, 'shop'), @(0x22, 'blog'), @(0x21, 'shop')) {
        [VeinSpaces.Win]::Shortcut($h, $step[0], $true)
        $kept = Wait-Kept { param($k) (Split-Path $k.chosen -Leaf) -eq $step[1] } "the space $($step[1]) again"
        if ((Get-Tabs $kept) -ne $mine -or (Get-Tabs $kept 'blog') -ne $other) { throw "in $($step[1]) the tabs are $(Get-Tabs $kept) and $(Get-Tabs $kept 'blog')" }
    }
    Start-Sleep -Milliseconds 700
    Send-Line "'back ' + 'again'"
    Wait-Until { Read-Lines $tests '^back again$' } 'the line in the pane that had the focus' | Out-Null
    if ((Get-ThreadWidth $tests) -ne $half -or @(Read-Lines $login '^back again$').Count) { throw 'the panes are not as they were' }
    # The worktree, below the open dropdown with its subagents.
    Press 100 401
    Wait-Kept { param($k) (@($k.shut) -join ',') -eq $folders[1] } 'the closed worktree below the dropdown' | Out-Null
    Save-Picture
    Close-Window

    Open-Window
    # What is typed goes to who had the focus, and both panes have their widths.
    Send-Until $tests 'echo opened' '^opened$'
    if (@(Read-Lines $login '^opened$').Count) { throw 'the line went to both panes' }
    if ((Get-ThreadWidth $tests) -ne $half) { throw "the pane came back with $(Get-ThreadWidth $tests) columns and not $half" }
    # A double press on the first tab, and a name for it. Only now has the window written the file again.
    Press 300 18
    Press 300 18
    Start-Sleep -Milliseconds 300
    Send-Line 'Search'
    $again = Wait-Kept { param($k) @($k.spaces | ForEach-Object { $_.tabs } | Where-Object { $_.name -eq 'Search' -and $_.named }).Count -eq 1 } 'the name of the tab'
    if ((Get-Tabs $again) -ne "$search | $both (0) $search" -or (Get-Tabs $again 'blog') -ne $other) { throw "the tabs came back as $(Get-Tabs $again) and $(Get-Tabs $again 'blog')" }
    $named = @(@($again.spaces | Where-Object { (Split-Path $_.folder -Leaf) -eq 'shop' })[0].tabs)[0]
    if ($named.name -ne 'Search' -or -not $named.named) { throw "the tab of $search is called $($named.name)" }
    if ($again.chosen -ne $kept.chosen -or @($again.unfolded).Count -ne 1 -or (@($again.shut) -join ',') -ne $folders[1]) { throw "the window came back with $($again.chosen), $($again.unfolded) and $($again.shut)" }
    Close-Window
    if (@(& $Vein ls --json | ConvertFrom-Json | ForEach-Object { $_ } | Where-Object { $_.status -ne 'Exited' }).Count -ne 6) { throw 'a thread ended with the window' }
    Write-Output "ok: agents share the space of their repository, stand below their folder, get what is typed there, have tabs or share one, and all came back"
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
