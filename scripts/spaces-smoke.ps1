# Checks the spaces in the real window: which agents share one, dropdowns, going from one to another and coming back.
#
# Uses a temporary VEIN_HOME with folders of its own, keeps the window below every screen, and stops only
# the window and the server that it started.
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
[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr window, uint message, IntPtr w, IntPtr l);
[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int cx, int cy, uint flags);
[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr window, IntPtr dc, uint flags);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr window);
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
public struct Rect { public int Left, Top, Right, Bottom; }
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

# What the window has kept, once $Right says that it is right.
function Wait-Kept([scriptblock]$Right, [string]$What) {
    Wait-Until {
        $file = Join-Path $home_ 'window.json'
        if (Test-Path $file) { $kept = Get-Content $file -Raw | ConvertFrom-Json; if (& $Right $kept) { $kept } }
    } $What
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
    $list = Start-Shell 'sort notes' (Join-Path $root 'notes')
    foreach ($agent in 'a1', 'a2', 'a3') { Send-Hook $login 'SubagentStart' $agent }
    Send-Hook $login 'SubagentStop' 'a3'
    Wait-Until { @(& $Vein read $theme) | Where-Object { $_ -match '^PS ' } } 'the prompt' | Out-Null
    & $Vein send $theme '$Host.UI.RawUI.WindowTitle = ''Action Required''' | Out-Null
    Wait-Until { @(& $Vein ls --json | ConvertFrom-Json) | ForEach-Object { $_ } | Where-Object { $_.id -eq $theme -and $_.status -eq 'Blocked' } } 'the agent that waits' | Out-Null

    Open-Window
    $kept = Wait-Kept { param($k) @($k.homes).Count -eq 5 -and $k.chosen } 'the spaces'
    if (@($kept.spaces).Count -ne 3) { throw "there are $(@($kept.spaces).Count) spaces: $($kept | ConvertTo-Json -Depth 9 -Compress)" }
    foreach ($id in $login, $tests, $search) { if ((Get-Home $kept $id) -ne 'shop') { throw "$id is in $(Get-Home $kept $id)" } }
    if ((Get-Home $kept $list) -ne 'notes' -or (Split-Path $kept.chosen -Leaf) -ne 'blog') { throw "the window shows $($kept.chosen), and $list is in $(Get-Home $kept $list)" }

    # The first space, and the first arrow in it.
    Press 60 80
    $kept = Wait-Kept { param($k) (Split-Path $k.chosen -Leaf) -eq 'shop' } 'the other space'
    Press 20 230
    $kept = Wait-Kept { param($k) @($k.unfolded) -contains $login } 'the open dropdown'
    Start-Sleep -Milliseconds 700
    Save-Picture
    Close-Window

    Open-Window
    Start-Sleep -Milliseconds 700
    $again = Get-Content (Join-Path $home_ 'window.json') -Raw | ConvertFrom-Json
    if ($again.chosen -ne $kept.chosen -or @($again.unfolded).Count -ne 1) { throw "the window came back with $($again.chosen)" }
    Close-Window
    if (@(& $Vein ls --json | ConvertFrom-Json | ForEach-Object { $_ }).Count -ne 5) { throw 'a thread ended with the window' }
    Write-Output "ok: agents share the space of their repository, and spaces and dropdowns came back"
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
