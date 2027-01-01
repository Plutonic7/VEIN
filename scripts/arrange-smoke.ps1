# Checks in the real window how panes are arranged with the keys, and how a file that an agent names is opened: each press of E
# shows the next outline, letting go takes it, and "Undo" brings the panes back. A window that loses the front arranges nothing, and
# an E that is still down when Ctrl comes up is not typed. A click with Ctrl on the name of a file gives it to the editor and to
# nobody else. That editor is a small program of this script, which only writes down its arguments.
#
# What is copied is not checked here: every desktop of a person has the same clipboard, and this must not change it.
#
# Uses a temporary VEIN_HOME with folders of its own, keeps the window below every screen, and stops only
# the window and the server that it started. Ctrl and Shift are held down in that window's own keyboard state only.
# The window still takes the keyboard when it opens. Run this through on-own-desktop.ps1 while someone is at the computer.
param(
    [string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'),
    [string]$App = (Join-Path $PSScriptRoot '..\vein-app.exe'),
    [string]$Shot = (Join-Path ([IO.Path]::GetTempPath()) 'vein-arrange.png')
)
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$App = (Resolve-Path $App).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-arrange-" + [Guid]::NewGuid().ToString('N'))
$home_ = Join-Path $root 'home'
$file = Join-Path $home_ 'window.json'
$wrote = Join-Path $root 'editor.txt'
$before = $env:VEIN_HOME; $thread = $env:VEIN_THREAD
$window = $null

Add-Type -AssemblyName System.Drawing
Add-Type -Namespace VeinArrange -Name Win -MemberDefinition @'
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
[DllImport("ntdll.dll")] public static extern int NtSuspendProcess(IntPtr process);
[DllImport("ntdll.dll")] public static extern int NtResumeProcess(IntPtr process);
public struct Rect { public int Left, Top, Right, Bottom; }
// Ctrl, and Shift if `shift`, go down and stay there until Free.
public static void Hold(IntPtr window, bool shift) {
    if (!AttachThreadInput(GetCurrentThreadId(), GetWindowThreadProcessId(window, IntPtr.Zero), true)) throw new System.Exception("the window's keyboard could not be reached");
    Only(window, true, shift);
    PostMessage(window, 0x100, (IntPtr)(shift ? 0x10 : 0x11), (IntPtr)1); System.Threading.Thread.Sleep(200);
}
// Of the two, only these are still held.
public static void Only(IntPtr window, bool ctrl, bool shift) {
    byte[] keys = new byte[256];
    if (ctrl) { keys[0x11] = 0x80; keys[0xA2] = 0x80; }
    if (shift) { keys[0x10] = 0x80; keys[0xA0] = 0x80; }
    SetKeyboardState(keys);
}
// The window hears that this key has come up, or is down, also once more.
public static void Up(IntPtr window, int key) { PostMessage(window, 0x101, (IntPtr)key, (IntPtr)0xC0000001L); }
public static void Down(IntPtr window, int key, bool again) { PostMessage(window, 0x100, (IntPtr)key, (IntPtr)(again ? 0x40120001L : 0x120001L)); System.Threading.Thread.Sleep(60); }
public static void Tap(IntPtr window, int key) { Down(window, key, false); Up(window, key); System.Threading.Thread.Sleep(300); }
public static void LetGo(IntPtr window) { Only(window, false, false); Up(window, 0x10); Up(window, 0x11); }
public static void Free(IntPtr window) {
    LetGo(window); System.Threading.Thread.Sleep(300);
    AttachThreadInput(GetCurrentThreadId(), GetWindowThreadProcessId(window, IntPtr.Zero), false);
}
// Both keys come up and the window loses the front, in this order and so close together that it reads all of it at once.
public static void LoseFront(IntPtr window, IntPtr process) {
    NtSuspendProcess(process);
    try { LetGo(window); PostMessage(window, 0x8, IntPtr.Zero, IntPtr.Zero); } finally { NtResumeProcess(process); }
    System.Threading.Thread.Sleep(300);
}
'@
[void][VeinArrange.Win]::SetProcessDPIAware()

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
function Get-Scale { 1.1 * [VeinArrange.Win]::GetDpiForWindow($window.MainWindowHandle) / 96 }

# Presses the left button at a place in the window, given in points. Windows says on a desktop that nobody sees after each move that
# the pointer has left, so a button that comes up is what brings it there.
function Press([double]$X, [double]$Y, [int]$Held = 0) {
    $k = Get-Scale
    $at = [IntPtr](([int]($Y * $k) -shl 16) -bor [int]($X * $k))
    [void][VeinArrange.Win]::PostMessage($window.MainWindowHandle, 0x202, [IntPtr]$Held, $at); Start-Sleep -Milliseconds 500
    [void][VeinArrange.Win]::PostMessage($window.MainWindowHandle, 0x201, [IntPtr](1 -bor $Held), $at); Start-Sleep -Milliseconds 60
    [void][VeinArrange.Win]::PostMessage($window.MainWindowHandle, 0x202, [IntPtr]$Held, $at); Start-Sleep -Milliseconds 700
}

# Each key is let go again, or the terminal takes the same one twice for a key that is held.
function Send-Text([string]$Text) {
    foreach ($c in $Text.ToCharArray()) {
        [void][VeinArrange.Win]::PostMessage($window.MainWindowHandle, 0x102, [IntPtr][int]$c, [IntPtr]1)
        [void][VeinArrange.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]([VeinArrange.Win]::VkKeyScanW($c) -band 0xFF), [IntPtr]0xC0000001L)
        Start-Sleep -Milliseconds 10
    }
}
function Send-Key([int]$Key) {
    [void][VeinArrange.Win]::PostMessage($window.MainWindowHandle, 0x100, [IntPtr]$Key, [IntPtr]1)
    [void][VeinArrange.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]$Key, [IntPtr]0xC0000001L)
    Start-Sleep -Milliseconds 300
}
$Enter = 0x0D; $Escape = 0x1B

function Save-Picture {
    $r = New-Object VeinArrange.Win+Rect
    [void][VeinArrange.Win]::GetWindowRect($window.MainWindowHandle, [ref]$r)
    $picture = New-Object System.Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
    $g = [System.Drawing.Graphics]::FromImage($picture)
    $dc = $g.GetHdc(); [void][VeinArrange.Win]::PrintWindow($window.MainWindowHandle, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $picture.Save($Shot); $picture.Dispose()
}

# The tab that is shown, as the window keeps it.
function Get-Tab {
    $kept = Get-Content $file -Raw | ConvertFrom-Json
    $space = @($kept.spaces | Where-Object { $_.folder -eq $kept.chosen })[0]
    $space.tabs[$space.shown]
}
# How its panes stand: "a | b" are beside each other and "a / b" below each other, with the share of each.
function Get-Order($Of = (Get-Tab).layout) {
    if ($Of.One) { return $Of.One.id }
    $all = @($Of.Split.parts | ForEach-Object { "$(Get-Order $_.what) $([math]::Round($_.share, 2).ToString([Globalization.CultureInfo]::InvariantCulture))" })
    '(' + ($all -join $(if ($Of.Split.down) { ' / ' } else { ' | ' })) + ')'
}
function Wait-Order([string]$Want, [string]$What) {
    try { Wait-Until { (Get-Order) -eq $Want } $What | Out-Null } catch { throw "$_. The panes should be '$Want' and are '$(Get-Order)'" }
}
# Nothing changes in a second.
function Test-Same([string]$Want, [string]$What) {
    Start-Sleep -Seconds 1
    if ((Get-Order) -ne $Want) { throw "$What`: the panes are '$(Get-Order)'" }
}

function Open-Window {
    $script:window = Start-Process -FilePath $App -PassThru
    Wait-Until { $window.Refresh(); if ($window.HasExited) { throw 'the window ended at once' }; $window.MainWindowHandle -ne 0 } 'the window' | Out-Null
    [void][VeinArrange.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 20000, 1700, 1000, 0x14)
    Start-Sleep -Milliseconds 1500
}
function Close-Window {
    [void][VeinArrange.Win]::PostMessage($window.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $window.WaitForExit(5000)) { throw 'the window did not close within 5 seconds' }
    if ($window.ExitCode -ne 0) { throw "the window closed with code $($window.ExitCode)" }
}

# Starts a shell with a short prompt, which fits into a narrow pane, and waits for that.
function Start-Shell([string]$Name) {
    $id = & $Vein run --name $Name --cwd (Join-Path $root 'shop') powershell -NoLogo -NoProfile -NoExit -Command "function prompt { 'PS> ' }"
    if ($LASTEXITCODE -ne 0) { throw "$Name did not start" }
    Wait-Until { @(& $Vein read $id) | Where-Object { $_ -match '^PS>' } } "the prompt of $Name" | Out-Null
    $id
}
# What stands behind the last prompt of a shell.
function Get-Typed([string]$Id) { (@(& $Vein read $Id) | Where-Object { $_ -match '^PS>' } | Select-Object -Last 1) -replace '^PS>\s*', '' }

# What the editor got since the last time.
function Get-Editor { if (Test-Path $wrote) { $got = [IO.File]::ReadAllText($wrote); Remove-Item $wrote; $got } else { 'nothing' } }

$code = 1
try {
    foreach ($name in 'home', 'shop', 'shop\app') { New-Item -ItemType Directory (Join-Path $root $name) | Out-Null }
    Add-Type -OutputAssembly (Join-Path $root 'editor.exe') -OutputType WindowsApplication -TypeDefinition "public class P { public static void Main(string[] a) { System.IO.File.WriteAllText(@`"$wrote`", a.Length + `": `" + string.Join(`" | `", a)); } }"
    [IO.File]::WriteAllText((Join-Path $home_ 'settings.json'), (@{ editor = 'Other'; other = "`"$root\editor.exe`" --at {line},{column} {file}" } | ConvertTo-Json -Compress))
    Set-Content (Join-Path $root 'shop\app\a & b.txt') 'x'
    Set-Content (Join-Path $root 'shop\go.lnk') 'x'
    # The names are everywhere in its pane, so that a press does not have to be exact: one in the upper half and one in the lower one.
    Set-Content (Join-Path $root 'says.ps1') "Clear-Host; foreach (`$i in 1..12) { Write-Host (('`"app/a & b.txt`":42:7 ' * 9).Substring(0, 44)) }; foreach (`$i in 1..12) { Write-Host ('go.lnk ' * 6) }; Start-Sleep 600"
    $env:VEIN_HOME = $home_; $env:VEIN_THREAD = ''
    $one = Start-Shell 'fix login'
    $two = Start-Shell 'add search'
    $says = & $Vein run --name 'says names' --cwd (Join-Path $root 'shop') powershell -NoLogo -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'says.ps1')
    Wait-Until { @(& $Vein read $says) -match 'go\.lnk' } 'the names' | Out-Null

    # All three in one tab, as a person could have left them, with the keyboard in the first one.
    Open-Window
    Wait-Until { (Test-Path $file) -and (Get-Tab) } 'the first tab' | Out-Null
    Close-Window
    $kept = Get-Content $file -Raw | ConvertFrom-Json
    $space = @($kept.spaces | Where-Object { $_.folder -eq $kept.chosen })[0]
    $tab = $space.tabs[0]
    $left = @{ Split = @{ down = $true; parts = @(@{ share = 0.6; what = @{ One = @{ id = $one } } }, @{ share = 0.4; what = @{ One = @{ id = $two } } }) } }
    $tab.layout = @{ Split = @{ down = $false; parts = @(@{ share = 0.45; what = $left }, @{ share = 0.55; what = @{ One = @{ id = $says } } }) } }
    $tab.focus = $one
    $space.tabs = @($tab); $space.shown = 0
    [IO.File]::WriteAllText($file, ($kept | ConvertTo-Json -Depth 30 -Compress))
    Open-Window
    $h = $window.MainWindowHandle; $E = 0x45
    $was = "(($one 0.6 / $two 0.4) 0.45 | $says 0.55)"
    Wait-Order $was 'the three panes'

    # Each press shows the next outline and changes nothing. Letting go takes it, and the keys bring the old one back.
    $row = "$one 0.33 | $says 0.33 | $two 0.33"
    foreach ($presses in 1, 2, 3) {
        [VeinArrange.Win]::Hold($h, $true)
        foreach ($i in 1..$presses) { [VeinArrange.Win]::Tap($h, $E) }
        Test-Same $was 'an outline has arranged the panes'
        if ($presses -eq 1) { Save-Picture }
        [VeinArrange.Win]::Free($h)
        Wait-Until { (Get-Order) -ne $was } "arrangement $presses" | Out-Null
        $now = Get-Order
        if ($presses -eq 1 -and $now -ne "($row)") { throw "the first arrangement is '$now'" }
        if ($seen -contains $now) { throw "'$now' came twice" }
        $seen += @($now)
        [VeinArrange.Win]::Hold($h, $true); [VeinArrange.Win]::Tap($h, 0x55); [VeinArrange.Win]::Free($h)
        Wait-Order $was 'the old arrangement'
    }

    # The keys come up because another window comes in front: that is not the person who lets go.
    foreach ($i in 1..3) {
        [VeinArrange.Win]::Hold($h, $true); [VeinArrange.Win]::Tap($h, $E)
        [VeinArrange.Win]::LoseFront($h, $window.Handle)
        [VeinArrange.Win]::Free($h)
        Test-Same $was 'a window that lost the front has arranged them'
        [void][VeinArrange.Win]::PostMessage($h, 0x7, [IntPtr]0, [IntPtr]0); Start-Sleep -Milliseconds 300
    }

    # Ctrl or Shift comes up before E, which goes on repeating. The arrangement is taken, and nothing is typed.
    foreach ($key in 0x11, 0x10) {
        [VeinArrange.Win]::Hold($h, $true); [VeinArrange.Win]::Down($h, $E, $false); [VeinArrange.Win]::Down($h, $E, $true)
        [VeinArrange.Win]::Only($h, ($key -ne 0x11), ($key -ne 0x10)); [VeinArrange.Win]::Up($h, $key)
        foreach ($i in 1..4) { [VeinArrange.Win]::Down($h, $E, $true) }
        [VeinArrange.Win]::Free($h)
        foreach ($i in 1..4) { [VeinArrange.Win]::Down($h, $E, $true) }
        [VeinArrange.Win]::Up($h, $E)
        Wait-Until { (Get-Order) -ne $was } 'the arrangement when one key comes up' | Out-Null
        Start-Sleep -Milliseconds 700
        foreach ($id in $one, $two) { if (Get-Typed $id) { throw "the E that was held typed '$(Get-Typed $id)'" } }
        [VeinArrange.Win]::Hold($h, $true); [VeinArrange.Win]::Tap($h, 0x55); [VeinArrange.Win]::Free($h)
        Wait-Order $was 'the old arrangement'
    }
    # Pressed anew it is typed, so that the check above can see it.
    Send-Text 'e'
    Wait-Until { (Get-Typed $one) -eq 'e' } 'an E that is pressed anew' | Out-Null
    Send-Key $Escape

    # The pane at the right, with the names. Without Ctrl a press only gives it the keyboard.
    $k = Get-Scale; $r = New-Object VeinArrange.Win+Rect
    [void][VeinArrange.Win]::GetClientRect($h, [ref]$r)
    $x = 240 + ($r.Right / $k - 240) * 0.45 + 80
    Press $x 110
    Wait-Until { (Get-Tab).focus -eq $says } 'the keyboard in the other pane' | Out-Null
    if ((Get-Editor) -ne 'nothing') { throw 'a press without Ctrl has opened a file' }
    Press 320 300
    Wait-Until { (Get-Tab).focus -eq $one } 'the keyboard in the first pane' | Out-Null
    # With Ctrl the editor gets it, with its place, and nobody else hears of the press.
    [VeinArrange.Win]::Hold($h, $false)
    Press $x 110 8
    Save-Picture
    Wait-Until { Test-Path $wrote } 'the editor' | Out-Null
    $got = Get-Editor
    # A shortcut goes to no editor.
    Press $x 330 8
    [VeinArrange.Win]::Free($h)
    if ((Get-Editor) -ne 'nothing') { throw 'the editor got a shortcut' }
    if ($got -ne "3: --at | 42,7 | $root\shop\app\a & b.txt") { throw "the editor got $got" }
    Send-Text "'typed ' + 'here'"; Send-Key $Enter
    Wait-Until { @(& $Vein read $one) -match '^typed here$' } 'what is typed after that, in the first pane' | Out-Null
    if ((Get-Tab).focus -ne $one) { throw 'a press that opens a file has moved the keyboard' }

    Close-Window
    Write-Output 'ok: the panes were arranged with the keys and brought back, not when the window lost the front; a held E typed nothing; and a named file went to the editor and nowhere else'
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
