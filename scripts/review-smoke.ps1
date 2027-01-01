# Checks in the real window the review beside an agent: Changes stands beside the agent, a file is ticked and the tick goes when the
# agent changes that file again, and two notes on lines are written, shown as one message, sent, and read by the agent.
#
# The agent is made up: it changes its file when it is told to, and prints every line that it reads. Keys and presses are posted to
# Vein's own window only, so it needs neither the keyboard nor the mouse. Uses a temporary VEIN_HOME and a repository of its own,
# keeps the window below every screen, and stops only the window and the server that it started. The window still takes the keyboard
# when it opens. Run this through on-own-desktop.ps1 while someone is at the computer.
param(
    [string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'),
    [string]$App = (Join-Path $PSScriptRoot '..\vein-app.exe'),
    [string]$Shot = (Join-Path ([IO.Path]::GetTempPath()) 'vein-review.png'),
    # A folder for a picture of every step.
    [string]$Pics = ''
)
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$App = (Resolve-Path $App).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-review-" + [Guid]::NewGuid().ToString('N'))
$home_ = Join-Path $root 'home'
$file = Join-Path $home_ 'window.json'
$before = $env:VEIN_HOME; $thread = $env:VEIN_THREAD
$window = $null

Add-Type -AssemblyName System.Drawing
Add-Type -Namespace VeinReview -Name Win -MemberDefinition @'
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
[void][VeinReview.Win]::SetProcessDPIAware()
$Ctrl = 0x11, 0xA2
$Enter = 0x0D; $Down = 0x28; $C = 0x43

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
function Get-Scale { 1.1 * [VeinReview.Win]::GetDpiForWindow($window.MainWindowHandle) / 96 }
function Get-Size {
    $r = New-Object VeinReview.Win+Rect
    [void][VeinReview.Win]::GetClientRect($window.MainWindowHandle, [ref]$r)
    $k = Get-Scale
    @(($r.Right / $k), ($r.Bottom / $k))
}

# Moves the pointer to a place in the window, given in points, and presses the left button there.
function Press([double]$X, [double]$Y) {
    $k = Get-Scale
    $at = [IntPtr](([int]($Y * $k) -shl 16) -bor [int]($X * $k))
    foreach ($m in @(0x200, 0), @(0x201, 1), @(0x202, 0)) { [void][VeinReview.Win]::PostMessage($window.MainWindowHandle, $m[0], [IntPtr]$m[1], $at); Start-Sleep -Milliseconds 50 }
    Start-Sleep -Milliseconds 300
}
function Send-Text([string]$Text) {
    foreach ($c in $Text.ToCharArray()) {
        [void][VeinReview.Win]::PostMessage($window.MainWindowHandle, 0x102, [IntPtr][int]$c, [IntPtr]1)
        [void][VeinReview.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]([VeinReview.Win]::VkKeyScanW($c) -band 0xFF), [IntPtr]0xC0000001L)
        Start-Sleep -Milliseconds 10
    }
}
function Send-Key([int]$Key) {
    [void][VeinReview.Win]::PostMessage($window.MainWindowHandle, 0x100, [IntPtr]$Key, [IntPtr]1)
    [void][VeinReview.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]$Key, [IntPtr]0xC0000001L)
    Start-Sleep -Milliseconds 300
}
function Save-Picture {
    $r = New-Object VeinReview.Win+Rect
    [void][VeinReview.Win]::GetWindowRect($window.MainWindowHandle, [ref]$r)
    $picture = New-Object System.Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
    $g = [System.Drawing.Graphics]::FromImage($picture)
    $dc = $g.GetHdc(); [void][VeinReview.Win]::PrintWindow($window.MainWindowHandle, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $picture.Save($Shot); $picture.Dispose()
}

function Save-Step([string]$Name) {
    if (-not $Pics) { return }
    Start-Sleep -Milliseconds 500
    $one = $Shot; $script:Shot = Join-Path $Pics "$Name.png"; Save-Picture; $script:Shot = $one
}
# Gives the window so many points.
function Set-Size([double]$W, [double]$H) {
    $k = Get-Scale; $all = New-Object VeinReview.Win+Rect; $in = New-Object VeinReview.Win+Rect
    [void][VeinReview.Win]::GetWindowRect($window.MainWindowHandle, [ref]$all); [void][VeinReview.Win]::GetClientRect($window.MainWindowHandle, [ref]$in)
    [void][VeinReview.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 0, [int]($W * $k) + ($all.Right - $all.Left - $in.Right), [int]($H * $k) + ($all.Bottom - $all.Top - $in.Bottom), 0x16)
    Start-Sleep -Milliseconds 700
}
function Get-Kept([string]$Name) { $f = Join-Path $home_ $Name; if (Test-Path $f) { [IO.File]::ReadAllText($f) } else { '' } }
# The one tick that is kept, as the fingerprints of the file and of its change, or nothing.
function Get-Tick { $all = [regex]::Matches((Get-Kept 'seen.json'), '"file":\d+,"shown":\d+'); if ($all.Count -eq 1) { $all[0].Value } else { '' } }
# The lines that the agent has read, apart from what it was told to do.
function Get-Told { $f = Join-Path $root 'lines.txt'; if (Test-Path $f) { @(Get-Content $f) -join "`n" } else { '' } }

# How many columns the agent had, each time that it was asked.
function Get-Widths { $f = Join-Path $root 'widths.txt'; if (Test-Path $f) { @(Get-Content $f) } else { @() } }

$reader = @'
# Like the real one it takes a text of several lines as one paste, and only Enter sends it. So it reads keys: a line would lose the breaks.
$file = Join-Path (Get-Location) 'src\cart.ts'
[Console]::Write([string][char]27 + '[?2004h')
Write-Host 'Ready.'
$text = ''
while ($true) {
  $c = [Console]::ReadKey($true).KeyChar
  if ($c -ne [char]13) { if ($c -ne [char]0) { $text += $c }; continue }
  $line = $text -replace "$([char]27)?\[20[01]~"; $text = ''
  if ($line -match '^change (\d+)$') {
    $n = [int]$Matches[1]
    $all = [IO.File]::ReadAllText($file).Split("`n"); $all[$n - 1] = "export const price$n = (n: number) => round(n * $n);"
    [IO.File]::WriteAllText($file, $all -join "`n"); Write-Host "changed line $n"
  } elseif ($line -eq 'width') { Add-Content "$PSScriptRoot\widths.txt" ([Console]::WindowWidth) }
  else { Add-Content "$PSScriptRoot\lines.txt" $line; Write-Host "read: $line" }
}
'@

$code = 1
try {
    foreach ($name in 'home', 'shop\src', 'agent') { New-Item -ItemType Directory (Join-Path $root $name) | Out-Null }
    $env:VEIN_HOME = $home_; $env:VEIN_THREAD = ''
    Set-Content -Encoding ascii (Join-Path $root 'reader.ps1') $reader
    $claude = Join-Path $root 'agent\claude.cmd'
    Set-Content -Encoding ascii $claude '@"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\reader.ps1"'
    $shop = Join-Path $root 'shop'
    [IO.File]::WriteAllText((Join-Path $shop 'src\cart.ts'), ((1..12 | ForEach-Object { "export const price$_ = (n: number) => n * $_;" }) -join "`n") + "`n")
    git -C $shop init -q -b main; git -C $shop config core.autocrlf false
    git -C $shop add -A; git -C $shop -c user.name=smoke -c user.email=smoke@example.invalid commit -q -m 'The shop'
    $agent = & $Vein run --name 'cart' --cwd $shop $claude
    if ($LASTEXITCODE -ne 0) { throw 'the agent did not start' }
    Wait-Until { @(& $Vein read $agent) | Where-Object { $_ -match '^Ready\.' } } 'the agent' | Out-Null

    $window = Start-Process -FilePath $App -PassThru
    Wait-Until { $window.Refresh(); if ($window.HasExited) { throw 'the window ended at once' }; $window.MainWindowHandle -ne 0 } 'the window' | Out-Null
    [void][VeinReview.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 20000, 0, 0, 0x15)
    Wait-Until { Test-Path $file } 'the window to know the agent' | Out-Null
    Start-Sleep -Milliseconds 1500
    Set-Size 1500 900
    Save-Step '0-start'
    Send-Text 'width'; Send-Key $Enter
    $wide = Wait-Until { Get-Widths } 'the agent to say how wide it is'

    # Changes is the fourth sign of the strip. A press there leaves the keyboard with the agent, which changes its file when it is told.
    Press 1480 169
    Wait-Until { (Get-Content $file -Raw | ConvertFrom-Json).tool -eq 'changes' } 'Changes to open' | Out-Null
    Start-Sleep -Milliseconds 800
    Send-Text 'width'; Send-Key $Enter
    $both = Wait-Until { $all = @(Get-Widths); if ($all.Count -eq 2) { $all[1] } } 'the agent to hear what is typed beside Changes'
    if ([int]$both -ge [int]$wide) { throw "the agent did not make room for Changes: it was $wide columns wide and is $both" }
    Send-Text 'change 5'; Send-Key $Enter
    Wait-Until { [IO.File]::ReadAllText((Join-Path $shop 'src\cart.ts')).Contains('round(n * 5)') } 'the first change' | Out-Null
    # "Look again" in the head of the view, and then the box of the only file, which is 25 points into the view.
    Press 1380 54; Start-Sleep -Milliseconds 1500
    Press 1065 130
    $first = Wait-Until { Get-Tick } 'the tick'
    Save-Step '1-ticked'

    # After the next change the same press ticks again. If the tick had stayed, that would take it away.
    & $Vein send $agent 'change 6' | Out-Null
    Wait-Until { [IO.File]::ReadAllText((Join-Path $shop 'src\cart.ts')).Contains('round(n * 6)') } 'the second change' | Out-Null
    Press 1380 54; Start-Sleep -Milliseconds 1500
    Save-Step '2-changed-since'
    if ((Get-Tick) -ne $first) { throw 'the tick in the file changed by itself' }
    Press 1065 130
    try { Wait-Until { $now = Get-Tick; $now -and $now -ne $first } 'another tick' | Out-Null } catch { throw "the tick did not go when the file changed: it was $first and is '$(Get-Tick)'" }

    # A note of two lines with a press on the number of the old line 5, and one with the keys on the line below it.
    Press 1060 258
    Send-Text 'Why round here?'; Send-Key $Enter; Send-Text 'Say it in the file.'
    Save-Step '3-note'
    [VeinReview.Win]::Shortcut($window.MainWindowHandle, $Enter, $Ctrl); Start-Sleep -Milliseconds 300
    Send-Key $Down; Send-Key $C
    Send-Text 'And here?'
    [VeinReview.Win]::Shortcut($window.MainWindowHandle, $Enter, $Ctrl)
    Wait-Until { $kept = Get-Kept 'notes.json'; $kept.Contains('Say it in the file.') -and $kept.Contains('And here?') } 'both notes to be kept' | Out-Null
    if (Get-Told) { throw "the agent got something before it was sent: $(Get-Told)" }

    # "Send 2 notes to cart" shows the message first, and Enter there sends nothing. Only "Send" does.
    Press 1370 831; Start-Sleep -Milliseconds 500
    Send-Key $Enter
    Save-Step '4-message'
    if (Get-Told) { throw "Enter sent the message: $(Get-Told)" }
    Press 452 616
    $want = @('Notes on your changes. What stands between fences is quoted from the files.', '',
        'src/cart.ts, line 5 of the old version:', '```', '-export const price5 = (n: number) => n * 5;', '```', 'Why round here?', 'Say it in the file.', '',
        'src/cart.ts, line 6 of the old version:', '```', '-export const price6 = (n: number) => n * 6;', '```', 'And here?') -join "`n"
    try { Wait-Until { (Get-Told) -eq $want } 'the notes' | Out-Null } catch { throw "the agent should have read:`n$want`nand has read:`n$(Get-Told)" }
    $screen = @(& $Vein read $agent) -join "`n"
    foreach ($line in 'read: Notes on your changes.', 'Say it in the file.', 'And here?') { if (-not $screen.Contains($line)) { throw "'$line' is not in what the agent shows:`n$screen" } }
    Wait-Until { -not (Get-Kept 'notes.json').Contains('price') } 'the sent notes to leave the disk' | Out-Null
    Start-Sleep -Milliseconds 1500
    Save-Step '5-sent'
    if ((Get-Told) -ne $want) { throw "something was sent twice:`n$(Get-Told)" }

    [void][VeinReview.Win]::PostMessage($window.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $window.WaitForExit(5000)) { throw 'the window did not close within 5 seconds' }
    Write-Output 'ok: Changes stood beside the agent, a tick went when the file changed again, and two notes went as one message, once, as it was shown'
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
