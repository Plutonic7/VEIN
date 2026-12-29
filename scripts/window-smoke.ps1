# Checks the real window: typing, resizing, closing and coming back.
#
# Keys are posted to Vein's own window only, so it does not need the keyboard. Uses a temporary
# VEIN_HOME, and stops only the window and the server that it started.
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
[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr window, uint message, IntPtr w, IntPtr l);
[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int cx, int cy, uint flags);
[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr window, IntPtr dc, uint flags);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect rect);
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
}

function Send-Line([string]$Text) {
    $h = $window.MainWindowHandle
    foreach ($c in $Text.ToCharArray()) { [void][VeinSmoke.Win]::PostMessage($h, 0x102, [IntPtr][int]$c, [IntPtr]1); Start-Sleep -Milliseconds 5 }
    [void][VeinSmoke.Win]::PostMessage($h, 0x100, [IntPtr]0x0D, [IntPtr]1)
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

    Close-Window
    $left = @(& $Vein ls --json | ConvertFrom-Json)
    if ($left.Count -ne 1 -or $left[0].status -eq 'Exited') { throw 'the thread ended with the window' }

    Open-Window
    Send-Until 'echo back-again' '^back-again$' 'text typed into the reopened window'
    Close-Window
    Write-Output "ok: the window typed, resized, closed and came back"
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
