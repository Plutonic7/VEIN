# Checks in the real window that the settings change what is in it and never the window itself.
#
# Uses a temporary VEIN_HOME, and stops only the window and the server that it started. Ctrl is held down in that
# window's own keyboard state only, so nothing reaches another window.
# The window still takes the keyboard when it opens. Run this through on-own-desktop.ps1 while someone is at the computer.
param(
    [string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'),
    [string]$App = (Join-Path $PSScriptRoot '..\vein-app.exe')
)
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$App = (Resolve-Path $App).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-settings-" + [Guid]::NewGuid().ToString('N'))
$file = Join-Path $root 'settings.json'
$before = $env:VEIN_HOME
$window = $null

Add-Type -Namespace VeinSettings -Name Win -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr window, uint message, IntPtr w, IntPtr l);
[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int cx, int cy, uint flags);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr window, int how);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr window, IntPtr process);
[DllImport("user32.dll")] public static extern bool AttachThreadInput(uint from, uint to, bool on);
[DllImport("user32.dll")] public static extern bool SetKeyboardState(byte[] keys);
[DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr window, out Rect rect);
[DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr window);
public struct Rect { public int Left, Top, Right, Bottom; }
public static string Place(IntPtr window) { Rect r; GetWindowRect(window, out r); return r.Left + "," + r.Top + "," + r.Right + "," + r.Bottom; }
// All in one go, so that the script cannot be on another thread in the middle.
public static void Ctrl(IntPtr window, int key, int times) {
    uint me = GetCurrentThreadId(), it = GetWindowThreadProcessId(window, IntPtr.Zero);
    if (!AttachThreadInput(me, it, true)) throw new System.Exception("the window's keyboard could not be reached");
    byte[] keys = new byte[256];
    keys[0x11] = 0x80; keys[0xA2] = 0x80;
    try {
        SetKeyboardState(keys);
        for (int i = 0; i < times; i++) { PostMessage(window, 0x100, (IntPtr)key, (IntPtr)1); System.Threading.Thread.Sleep(80); }
        System.Threading.Thread.Sleep(150);
    } finally { SetKeyboardState(new byte[256]); AttachThreadInput(me, it, false); }
}
'@
[void][VeinSettings.Win]::SetProcessDPIAware()

# Calls $Check until it answers with something, for at most 10 seconds.
function Wait-Until([scriptblock]$Check, [string]$What) {
    $until = (Get-Date).AddSeconds(10)
    while ((Get-Date) -lt $until) {
        $got = & $Check
        if ($got) { return $got }
        Start-Sleep -Milliseconds 50
    }
    throw "gave up waiting for $What"
}

function Open-Window([string]$Settings) {
    if ($Settings) { [IO.File]::WriteAllText($file, $Settings) }
    $script:window = Start-Process -FilePath $App -PassThru
    Wait-Until { $window.Refresh(); if ($window.HasExited) { throw 'the window ended at once' }; $window.MainWindowHandle -ne 0 } 'the window' | Out-Null
    Start-Sleep -Milliseconds 700
}

function Close-Window {
    [void][VeinSettings.Win]::PostMessage($window.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $window.WaitForExit(5000)) { throw 'the window did not close within 5 seconds' }
    if ($window.ExitCode -ne 0) { throw "the window closed with code $($window.ExitCode)" }
}

# How many columns the thread's terminal has.
function Get-Columns {
    $mark = 'c' + (Get-Random -Maximum 99999)
    & $Vein send $id "'$mark=' + [Console]::WindowWidth" | Out-Null
    $line = Wait-Until { @(& $Vein read $id) | Where-Object { $_ -match "^$mark=\d+$" } } 'the columns'
    [int](@($line)[0] -split '=')[1]
}

function Get-Place { [VeinSettings.Win]::Place($window.MainWindowHandle) }
function Get-Size { [int]$((Get-Content $file -Raw | ConvertFrom-Json).size) }

# Presses Ctrl and a key, and says how that changed the columns. The window has to stay where it is.
function Test-Key([int]$Key, [int]$Times, [int]$Want, [string]$When) {
    $place = Get-Place
    [VeinSettings.Win]::Ctrl($window.MainWindowHandle, $Key, $Times)
    Wait-Until { (Test-Path $file) -and (Get-Size) -eq $Want } "size $Want in the file, $When" | Out-Null
    Start-Sleep -Milliseconds 300
    $now = Get-Place
    if ($now -ne $place) { throw "$When, the window went from $place to $now" }
    Get-Columns
}

$Plus = 0xBB; $Minus = 0xBD; $Zero = 0x30
$code = 1
try {
    New-Item -ItemType Directory $root | Out-Null
    $env:VEIN_HOME = $root
    $id = & $Vein run powershell -NoLogo -NoProfile
    if ($LASTEXITCODE -ne 0) { throw 'the thread did not start' }

    Open-Window
    if (Test-Path $file) { throw 'a window in which nothing was set wrote its settings' }
    $wide = Get-Columns
    $h = $window.MainWindowHandle
    $r = New-Object VeinSettings.Win+Rect
    [void][VeinSettings.Win]::GetWindowRect($h, [ref]$r)
    $usual = "$($r.Right - $r.Left) x $($r.Bottom - $r.Top)"

    $few = Test-Key $Plus 4 140 'in a window as it opens'
    if ($few -ge $wide) { throw "larger text left $few of $wide columns" }
    if ((Test-Key $Zero 1 100 'back to the usual size') -ne $wide) { throw 'Ctrl and 0 did not bring the columns back' }
    $many = Test-Key $Minus 3 70 'at the smallest size of text'
    if ($many -le $wide) { throw "smaller text left $many of $wide columns" }

    [void][VeinSettings.Win]::ShowWindow($h, 3); Start-Sleep -Milliseconds 400
    $few = Test-Key $Plus 7 140 'in a maximized window'
    [void][VeinSettings.Win]::ShowWindow($h, 9); Start-Sleep -Milliseconds 400
    [void][VeinSettings.Win]::GetWindowRect($h, [ref]$r)
    if ("$($r.Right - $r.Left) x $($r.Bottom - $r.Top)" -ne $usual) { throw "a window of $usual came back from full size with $($r.Right - $r.Left) x $($r.Bottom - $r.Top)" }

    # As small as it goes, where larger contents would need a larger window.
    [void](Test-Key $Zero 1 100 'before it gets small')
    [void][VeinSettings.Win]::SetWindowPos($h, [IntPtr]0, 0, 0, 100, 100, 0x16); Start-Sleep -Milliseconds 400
    [void](Test-Key $Plus 4 140 'in the smallest window')
    [void](Test-Key $Zero 1 100 'in the smallest window again')
    Close-Window

    Open-Window '{"size":140}'
    [void][VeinSettings.Win]::GetWindowRect($window.MainWindowHandle, [ref]$r)
    if ("$($r.Right - $r.Left) x $($r.Bottom - $r.Top)" -ne $usual) { throw "a window that opens at 140 is not $usual" }
    if ((Get-Columns) -ge $wide) { throw 'the size was not there after opening again' }
    Close-Window

    Open-Window '{"text":150}'
    $large = Get-Columns
    if ($large -ge $wide * 0.75) { throw "terminal text of 150 left $large of $wide columns" }
    Close-Window

    # A font that is not there any more. Vein's own stands in, and the choice is kept.
    Open-Window '{"font":"No Such Font"}'
    if ((Get-Columns) -ne $wide) { throw 'a font that is missing was not replaced by the usual one' }
    [void](Test-Key $Plus 1 110 'with a font that is missing')
    if ((Get-Content $file -Raw | ConvertFrom-Json).font -ne 'No Such Font') { throw 'the choice of a font was lost' }
    Close-Window
    Open-Window '{"font":"Courier New"}'
    if ((Get-Columns) -le 20) { throw 'Courier New does not work' }
    Close-Window

    # The box: its sign, and four presses on + at the same point, which stays under the pointer. Pixels at 96 dpi, as
    # places() in app/draw_settings.blood has them.
    Remove-Item $file
    Open-Window
    $h = $window.MainWindowHandle
    $place = Get-Place
    [void][VeinSettings.Win]::GetClientRect($h, [ref]$r)
    $dpi = [VeinSettings.Win]::GetDpiForWindow($h) / 96.0
    $left = [Math]::Floor(($r.Right / $dpi - 584) / 2); $top = [Math]::Floor(($r.Bottom / $dpi - 545) / 2)
    function Press([int]$X, [int]$Y) {
        $at = [IntPtr](([int]($Y * $dpi) -shl 16) -bor [int]($X * $dpi))
        [void][VeinSettings.Win]::PostMessage($h, 0x201, [IntPtr]1, $at); Start-Sleep -Milliseconds 60
        [void][VeinSettings.Win]::PostMessage($h, 0x202, [IntPtr]0, $at); Start-Sleep -Milliseconds 250
    }
    Press 239 19
    foreach ($i in 1..4) { Press ($left + 539) ($top + 204) }
    Wait-Until { (Test-Path $file) -and (Get-Size) -eq 140 } 'four presses on + in the box' | Out-Null
    if ((Get-Place) -ne $place) { throw "the box moved the window from $place to $(Get-Place)" }
    if ((Get-Columns) -ge $wide) { throw 'the terminal has as many columns as before' }
    # A file that cannot be written, because this script holds it. The size changes all the same.
    $held = [IO.File]::Open($file, 'Open', 'Read', 'Read')
    $few = Get-Columns
    Press ($left + 327) ($top + 204)
    Wait-Until { (Get-Columns) -gt $few } 'a smaller size that cannot be saved' | Out-Null
    $held.Close()
    if ((Get-Size) -ne 140) { throw 'a file that cannot be written was written' }
    Close-Window
    Write-Output "ok: $wide columns, $many at 70, and the window stayed $usual"
    $code = 0
} catch {
    Write-Output "FAILED: $_"
} finally {
    $ErrorActionPreference = 'Continue'
    if ($window -and -not $window.HasExited) { Stop-Process -Id $window.Id -Confirm:$false }
    if (Test-Path (Join-Path $root 'server.json')) { & $Vein server stop --force }
    $env:VEIN_HOME = $before
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
