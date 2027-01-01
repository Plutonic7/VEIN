# Checks the real window: typing, resizing, its own top row, closing and coming back, also with two panes.
#
# Keys are posted to Vein's own window only, so it does not need the keyboard. Uses a temporary
# VEIN_HOME, and stops only the window and the server that it started. The window still
# takes the keyboard when it opens. Run this through on-own-desktop.ps1 while someone is at the computer.
param(
    [string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'),
    [string]$App = (Join-Path $PSScriptRoot '..\vein-app.exe'),
    [string]$Shot = (Join-Path ([IO.Path]::GetTempPath()) 'vein-window.png')
)
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$App = (Resolve-Path $App).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-window-" + [Guid]::NewGuid().ToString('N'))
$before = $env:VEIN_HOME
$window = $null

Add-Type -AssemblyName System.Drawing
Add-Type -Namespace VeinSmoke -Name Win -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern short VkKeyScanW(char c);
[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr window, uint message, IntPtr w, IntPtr l);
[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int cx, int cy, uint flags);
[DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr window);
[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr window);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr window, int how);
[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr window, IntPtr dc, uint flags);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr window);
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
public struct Rect { public int Left, Top, Right, Bottom; }
'@
[void][VeinSmoke.Win]::SetProcessDPIAware()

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
    # Below every screen, so that a real mouse has no part in this and nobody is disturbed.
    [void][VeinSmoke.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 20000, 0, 0, 0x15)
    # Keys that come before the thread is shown are lost, and what is left of the line is an error. PowerShell can
    # draw its line in two after a resize when that is on the screen.
    Start-Sleep -Milliseconds 700
}

# Types a line. Each key is let go again, or the terminal takes the same one twice for a key that is held, and what
# reaches the shell can have a character too many or too few.
function Send-Line([string]$Text) {
    $h = $window.MainWindowHandle
    $up = [IntPtr]0xC0000001L
    foreach ($c in $Text.ToCharArray()) {
        [void][VeinSmoke.Win]::PostMessage($h, 0x102, [IntPtr][int]$c, [IntPtr]1)
        [void][VeinSmoke.Win]::PostMessage($h, 0x101, [IntPtr]([VeinSmoke.Win]::VkKeyScanW($c) -band 0xFF), $up)
        Start-Sleep -Milliseconds 5
    }
    [void][VeinSmoke.Win]::PostMessage($h, 0x100, [IntPtr]0x0D, [IntPtr]1)
    [void][VeinSmoke.Win]::PostMessage($h, 0x101, [IntPtr]0x0D, $up)
}

function Close-Window {
    [void][VeinSmoke.Win]::PostMessage($window.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $window.WaitForExit(5000)) { throw 'the window did not close within 5 seconds' }
    if ($window.ExitCode -ne 0) { throw "the window closed with code $($window.ExitCode)" }
}

function Read-Lines([string]$Pattern) { @(& $Vein read $id) | Where-Object { $_ -match $Pattern } }

# Types until the thread answers. A window that has just opened loses the keys that come before it
# shows the thread, so $Text must be harmless when its start is missing.
function Send-Until([string]$Text, [string]$Pattern, [string]$What) {
    for ($try = 0; $try -lt 5; $try++) {
        Send-Line $Text
        $until = (Get-Date).AddSeconds(2)
        while ((Get-Date) -lt $until) {
            if (Read-Lines $Pattern) { return }
            Start-Sleep -Milliseconds 100
        }
    }
    throw "gave up waiting for $What"
}

function Get-Width {
    $mark = 'w' + (Get-Random -Maximum 99999)
    Send-Line "'$mark=' + [Console]::WindowWidth"
    $line = Wait-Until { Read-Lines "^$mark=\d+$" } 'the width of the terminal'
    [int](@($line)[0] -split '=')[1]
}

# The width that a thread has, asked without the window.
function Get-ThreadWidth([string]$Of) {
    $mark = 'v' + (Get-Random -Maximum 99999)
    & $Vein send $Of "'$mark=' + [Console]::WindowWidth" | Out-Null
    $line = Wait-Until { @(& $Vein read $Of) | Where-Object { $_ -match "^$mark=\d+$" } } "the width of $Of"
    [int](@($line)[0] -split '=')[1]
}

# Presses the mouse at one point and lets go at another, both in pixels of the window's inside.
function Move-Mouse([int]$FromX, [int]$ToX, [int]$Y) {
    $h = $window.MainWindowHandle
    $from = [IntPtr](($Y -shl 16) -bor $FromX); $to = [IntPtr](($Y -shl 16) -bor $ToX)
    [void][VeinSmoke.Win]::PostMessage($h, 0x200, [IntPtr]0, $from); Start-Sleep -Milliseconds 100
    [void][VeinSmoke.Win]::PostMessage($h, 0x201, [IntPtr]1, $from); Start-Sleep -Milliseconds 100
    [void][VeinSmoke.Win]::PostMessage($h, 0x200, [IntPtr]1, $to); Start-Sleep -Milliseconds 100
    [void][VeinSmoke.Win]::PostMessage($h, 0x202, [IntPtr]0, $to); Start-Sleep -Milliseconds 600
}

# Presses twice on a place in the window, given in points.
function Press-Twice([int]$X, [int]$Y) {
    $h = $window.MainWindowHandle
    $k = 1.1 * [VeinSmoke.Win]::GetDpiForWindow($h) / 96
    $at = [IntPtr](([int]($Y * $k) -shl 16) -bor [int]($X * $k))
    [void][VeinSmoke.Win]::PostMessage($h, 0x200, [IntPtr]0, $at)
    foreach ($press in 1, 2) {
        [void][VeinSmoke.Win]::PostMessage($h, 0x201, [IntPtr]1, $at)
        [void][VeinSmoke.Win]::PostMessage($h, 0x202, [IntPtr]0, $at)
        Start-Sleep -Milliseconds 60
    }
}

# Presses one of the buttons that Windows has in the window: 8 minimize, 9 maximize or restore, 20 close.
function Press-Button([int]$Which) {
    foreach ($message in 0xA1, 0xA2) { [void][VeinSmoke.Win]::PostMessage($window.MainWindowHandle, $message, [IntPtr]$Which, [IntPtr]0) }
}

$code = 1
try {
    New-Item -ItemType Directory $root | Out-Null
    $env:VEIN_HOME = $root
    $id = & $Vein run powershell -NoLogo -NoProfile
    if ($LASTEXITCODE -ne 0) { throw 'the thread did not start' }
    Wait-Until { Read-Lines '^PS ' } 'the prompt' | Out-Null

    Open-Window
    Send-Until 'echo typed-here' '^typed-here$' 'the first typed line'
    Send-Line "'exactly ' + 'once'"
    Wait-Until { Read-Lines '^exactly once$' } 'the second typed line' | Out-Null
    if (@(Read-Lines '^exactly once$').Count -ne 1) { throw 'typed text arrived more than once' }

    $wide = Get-Width
    $h = $window.MainWindowHandle
    $r = New-Object VeinSmoke.Win+Rect
    [void][VeinSmoke.Win]::GetWindowRect($h, [ref]$r)
    [void][VeinSmoke.Win]::SetWindowPos($h, [IntPtr]0, 0, 0, $r.Right - $r.Left - 300, $r.Bottom - $r.Top, 0x16)
    Start-Sleep -Milliseconds 500
    $narrow = Get-Width
    if ($narrow -ge $wide) { throw "the terminal kept its width of $wide columns, now $narrow" }

    [void][VeinSmoke.Win]::GetWindowRect($h, [ref]$r)
    $picture = New-Object System.Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
    $g = [System.Drawing.Graphics]::FromImage($picture)
    $dc = $g.GetHdc(); [void][VeinSmoke.Win]::PrintWindow($h, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $picture.Save($Shot); $picture.Dispose()

    # The top row: Vein begins at the upper edge, and the row moves the window and has its buttons.
    $inside = New-Object VeinSmoke.Win+Rect
    [void][VeinSmoke.Win]::GetClientRect($h, [ref]$inside)
    if ($inside.Bottom -ne $r.Bottom - $r.Top) { throw "the window has a title bar of $($r.Bottom - $r.Top - $inside.Bottom) pixels" }
    Press-Twice 100 12; Wait-Until { [VeinSmoke.Win]::IsZoomed($h) } 'the window to fill the screen' | Out-Null
    Press-Button 9; Wait-Until { -not [VeinSmoke.Win]::IsZoomed($h) } 'the window to be restored' | Out-Null
    Press-Button 8; Wait-Until { [VeinSmoke.Win]::IsIconic($h) } 'the window to be minimized' | Out-Null
    [void][VeinSmoke.Win]::ShowWindow($h, 4); Wait-Until { -not [VeinSmoke.Win]::IsIconic($h) } 'the window to come back' | Out-Null
    if ((Get-Width) -ne $narrow) { throw 'the terminal did not get its old width back' }

    Press-Button 20
    if (-not $window.WaitForExit(5000)) { throw 'the close button did not close the window' }
    $left = @(& $Vein ls --json | ConvertFrom-Json)
    if ($left.Count -ne 1 -or $left[0].status -eq 'Exited') { throw 'the thread ended with the window' }

    Open-Window
    Send-Until 'echo back-again' '^back-again$' 'text typed into the reopened window'
    Close-Window

    # Two panes, as an earlier window would have left them.
    $second = & $Vein run powershell -NoLogo -NoProfile
    Wait-Until { @(& $Vein read $second) | Where-Object { $_ -match '^PS ' } } 'the second prompt' | Out-Null
    $server = Get-Content (Join-Path $root 'server.json') -Raw | ConvertFrom-Json
    $kept = Join-Path $root 'window.json'
    $old = Get-Content $kept -Raw
    if ($old -notmatch [regex]::Escape("$($server.pid)-$($server.port)")) { throw "the window did not keep which server it showed: $old" }
    $one = { param($name) @{ One = @{ id = $name } } }
    $layout = @{ Split = @{ down = $false; parts = @(@{ share = 0.5; what = (& $one $id) }, @{ share = 0.5; what = (& $one $second) }) } }
    $text = @{ server = "$($server.pid)-$($server.port)"; focus = $id; layout = $layout } | ConvertTo-Json -Depth 9 -Compress
    [IO.File]::WriteAllText($kept, $text)

    Open-Window
    Start-Sleep -Milliseconds 800
    $left = Get-ThreadWidth $id; $right = Get-ThreadWidth $second
    if ([Math]::Abs($left - $right) -gt 1 -or $left -ge $wide) { throw "two equal panes have $left and $right columns, and one alone had $wide" }

    $h = $window.MainWindowHandle
    [void][VeinSmoke.Win]::GetClientRect($h, [ref]$r)
    $scale = [VeinSmoke.Win]::GetDpiForWindow($h) / 96
    # The panes lie between the list, 240 points wide, and the strip at the right edge, 40 points wide.
    $border = [int](((240 - 40) * 1.1 * $scale + $r.Right) / 2)
    Move-Mouse $border ($border + [int](100 * $scale)) ([int](300 * $scale))
    $wider = Get-ThreadWidth $id; $less = Get-ThreadWidth $second
    if ($wider -le $left -or $less -ge $right) { throw "dragging the border changed $left and $right columns to $wider and $less" }
    Close-Window
    Open-Window
    Start-Sleep -Milliseconds 800
    if ((Get-ThreadWidth $id) -ne $wider -or (Get-ThreadWidth $second) -ne $less) { throw 'the panes did not come back as they were' }
    Send-Until 'echo still-first' '^still-first$' 'text typed into the pane that had the focus'

    $h = $window.MainWindowHandle
    [void][VeinSmoke.Win]::GetWindowRect($h, [ref]$r)
    $picture = New-Object System.Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
    $g = [System.Drawing.Graphics]::FromImage($picture)
    $dc = $g.GetHdc(); [void][VeinSmoke.Win]::PrintWindow($h, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $picture.Save($Shot); $picture.Dispose()
    Close-Window
    Write-Output "ok: the window typed, resized, filled the screen, closed and came back, also with two panes"
    $code = 0
} catch {
    Write-Output "FAILED: $_"
    if ($id) { Write-Output 'The thread shows:'; & $Vein read $id --lines 15 }
} finally {
    $ErrorActionPreference = 'Continue'
    if ($window -and -not $window.HasExited) { Stop-Process -Id $window.Id -Confirm:$false }
    if (Test-Path (Join-Path $root 'server.json')) { & $Vein server stop --force }
    $env:VEIN_HOME = $before
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
