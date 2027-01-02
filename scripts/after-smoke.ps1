# Checks in the real window what comes after the work of agents: two that change the same file get a sign, "To merge" says how the work
# of each stands, and the worktree of one whose work is merged is tidied up with its button, and only that one.
#
# The agents are made up and only wait. Keys and presses are posted to Vein's own window only, so it needs neither the keyboard nor the
# mouse. Uses a temporary VEIN_HOME and a repository of its own, keeps the window below every screen, and stops only the window and the
# server that it started. The window still takes the keyboard when it opens. Run this through on-own-desktop.ps1 while someone is at
# the computer.
param(
    [string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'),
    [string]$App = (Join-Path $PSScriptRoot '..\vein-app.exe'),
    [string]$Shot = (Join-Path ([IO.Path]::GetTempPath()) 'vein-after.png'),
    # A folder for a picture of every step.
    [string]$Pics = ''
)
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$App = (Resolve-Path $App).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-after-" + [Guid]::NewGuid().ToString('N'))
$home_ = Join-Path $root 'home'
$file = Join-Path $home_ 'window.json'
$path = $env:PATH; $before = $env:VEIN_HOME; $thread = $env:VEIN_THREAD
$window = $null

Add-Type -AssemblyName System.Drawing
Add-Type -Namespace VeinAfter -Name Win -MemberDefinition @'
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
[void][VeinAfter.Win]::SetProcessDPIAware()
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
function Get-Scale { 1.1 * [VeinAfter.Win]::GetDpiForWindow($window.MainWindowHandle) / 96 }
function Get-Size {
    $r = New-Object VeinAfter.Win+Rect
    [void][VeinAfter.Win]::GetClientRect($window.MainWindowHandle, [ref]$r)
    $k = Get-Scale
    @(($r.Right / $k), ($r.Bottom / $k))
}

# Moves the pointer to a place in the window, given in points, and presses the left button there.
function Press([double]$X, [double]$Y) {
    $k = Get-Scale
    $at = [IntPtr](([int]($Y * $k) -shl 16) -bor [int]($X * $k))
    foreach ($m in @(0x200, 0), @(0x201, 1), @(0x202, 0)) { [void][VeinAfter.Win]::PostMessage($window.MainWindowHandle, $m[0], [IntPtr]$m[1], $at); Start-Sleep -Milliseconds 50 }
    Start-Sleep -Milliseconds 300
}
function Send-Text([string]$Text) {
    foreach ($c in $Text.ToCharArray()) {
        [void][VeinAfter.Win]::PostMessage($window.MainWindowHandle, 0x102, [IntPtr][int]$c, [IntPtr]1)
        [void][VeinAfter.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]([VeinAfter.Win]::VkKeyScanW($c) -band 0xFF), [IntPtr]0xC0000001L)
        Start-Sleep -Milliseconds 10
    }
}
function Send-Key([int]$Key) {
    [void][VeinAfter.Win]::PostMessage($window.MainWindowHandle, 0x100, [IntPtr]$Key, [IntPtr]1)
    [void][VeinAfter.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]$Key, [IntPtr]0xC0000001L)
    Start-Sleep -Milliseconds 300
}
function Save-Picture {
    $r = New-Object VeinAfter.Win+Rect
    [void][VeinAfter.Win]::GetWindowRect($window.MainWindowHandle, [ref]$r)
    $picture = New-Object System.Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
    $g = [System.Drawing.Graphics]::FromImage($picture)
    $dc = $g.GetHdc(); [void][VeinAfter.Win]::PrintWindow($window.MainWindowHandle, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $picture.Save($Shot); $picture.Dispose()
}

function Save-Step([string]$Name) {
    if (-not $Pics) { return }
    Start-Sleep -Milliseconds 500
    $one = $Shot; $script:Shot = Join-Path $Pics "$Name.png"; Save-Picture; $script:Shot = $one
}
# Gives the window so many points.
function Set-Size([double]$W, [double]$H) {
    $k = Get-Scale; $all = New-Object VeinAfter.Win+Rect; $in = New-Object VeinAfter.Win+Rect
    [void][VeinAfter.Win]::GetWindowRect($window.MainWindowHandle, [ref]$all); [void][VeinAfter.Win]::GetClientRect($window.MainWindowHandle, [ref]$in)
    [void][VeinAfter.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 0, [int]($W * $k) + ($all.Right - $all.Left - $in.Right), [int]($H * $k) + ($all.Bottom - $all.Top - $in.Bottom), 0x16)
    Start-Sleep -Milliseconds 700
}
function Get-Agent([string]$Id) { @(& $Vein ls --json | ConvertFrom-Json) | ForEach-Object { $_ } | Where-Object { $_.id -eq $Id } }
function Commit([string]$Where, [string]$What) { git -C $Where add -A; git -C $Where commit -q -m $What; if ($LASTEXITCODE -ne 0) { throw "no commit in $Where" } }

$reader = @'
# Like the real one it takes a text of several lines as one paste, and only Enter sends it.
[Console]::Write([string][char]27 + '[?2004h')
Write-Host 'Ready.'
$text = ''
while ($true) {
  $c = [Console]::ReadKey($true).KeyChar
  if ($c -ne [char]13) { if ($c -ne [char]0) { $text += $c }; continue }
  Write-Host "read: $($text -replace "$([char]27)?\[20[01]~")"; $text = ''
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
    git -C $shop init -q -b main; git -C $shop config core.autocrlf false; git -C $shop config user.name smoke; git -C $shop config user.email smoke@example.invalid
    $lines = 1..12 | ForEach-Object { "export const price$_ = (n: number) => n * $_;" }
    [IO.File]::WriteAllText((Join-Path $shop 'src\cart.ts'), ($lines -join "`n") + "`n")
    [IO.File]::WriteAllText((Join-Path $shop 'README.md'), "# Shop`n")
    Commit $shop 'The shop'
    $ids = @{}; $trees = @{}
    foreach ($name in 'fix login', 'add tests', 'tidy readme', 'speed up') {
        $ids[$name] = & $Vein run --name $name --worktree ($name -replace ' ', '-') --cwd $shop $claude
        if ($LASTEXITCODE -ne 0) { throw 'an agent did not start' }
        $trees[$name] = (Get-Agent $ids[$name]).cwd
    }
    # One has changed a file and not committed it, one has a commit, the work of one is merged, and that of one would conflict.
    $lines[4] = 'export const price5 = (n: number) => round(n * 5);'
    [IO.File]::WriteAllText((Join-Path $trees['fix login'] 'src\cart.ts'), ($lines -join "`n") + "`n")
    [IO.File]::WriteAllText((Join-Path $trees['add tests'] 'src\cart.test.ts'), "test('price', () => {});`n"); Commit $trees['add tests'] 'Tests'
    [IO.File]::WriteAllText((Join-Path $trees['speed up'] 'src\cart.ts'), "export const all = [];`n"); Commit $trees['speed up'] 'Faster'
    [IO.File]::WriteAllText((Join-Path $trees['tidy readme'] 'about.md'), "A small shop.`n"); Commit $trees['tidy readme'] 'About'
    git -C $shop merge -q --no-edit vein/tidy-readme
    $lines[4] = 'export const price5 = (n: number) => n * 5;'; $lines[0] = 'export const price1 = (n: number) => n;'
    [IO.File]::WriteAllText((Join-Path $shop 'src\cart.ts'), ($lines -join "`n") + "`n"); Commit $shop 'Simpler'
    & $Vein kill $ids['tidy readme'] | Out-Null
    & $Vein wait $ids['tidy readme'] --for exited | Out-Null

    # A gh that writes down every call and answers from files. It is a program, because Vein starts it without a shell.
    $hub = Join-Path $root 'hub'; New-Item -ItemType Directory $hub | Out-Null
    Add-Type -OutputType ConsoleApplication -OutputAssembly (Join-Path $hub 'gh.exe') -TypeDefinition @"
using System; using System.IO;
class Gh { static int Main(string[] a) {
  string d = AppDomain.CurrentDomain.BaseDirectory;
  File.AppendAllText(d + "calls.txt", string.Join(" ", a) + "\n");
  string f = d + a[0] + "-" + a[1] + ".txt";
  if (!File.Exists(f)) { Console.Error.WriteLine("nothing here"); return 1; }
  using (Stream o = Console.OpenStandardOutput()) { byte[] b = File.ReadAllBytes(f); o.Write(b, 0, b.Length); }
  return 0; } }
"@
    $calls = Join-Path $hub 'calls.txt'
    git -C $shop remote add origin https://github.example.invalid/o/shop.git
    $last = git -C $trees['add tests'] rev-parse HEAD
    [IO.File]::WriteAllText((Join-Path $hub 'pr-list.txt'), '[{"number":39,"url":"https://github.example.invalid/o/shop/pull/39","headRefName":"vein/add-tests","headRefOid":"' + $last + '","isCrossRepository":false,"state":"OPEN","isDraft":false,"reviewDecision":"","statusCheckRollup":[{"__typename":"CheckRun","name":"build","status":"COMPLETED","conclusion":"FAILURE","detailsUrl":"https://github.example.invalid/o/shop/actions/runs/7/job/22"}]}]')
    [IO.File]::WriteAllText((Join-Path $hub 'run-view.txt'), "build`tRun tests`t2027-01-02T07:19:55.1234567Z cart.test.ts: expected 4, got 5`nbuild`tRun tests`t2027-01-02T07:19:56.1234567Z ##[error]Process completed with exit code 1.`n")
    $env:PATH = "$hub;$env:PATH"

    # A project is looked at once in 30 seconds, so all of them rest before that.
    Wait-Until { -not (@(& $Vein ls --json | ConvertFrom-Json) | ForEach-Object { $_ } | Where-Object { $_.status -notin 'idle', 'exited' }) } 'the agents to rest' | Out-Null
    $window = Start-Process -FilePath $App -PassThru
    Wait-Until { $window.Refresh(); if ($window.HasExited) { throw 'the window ended at once' }; $window.MainWindowHandle -ne 0 } 'the window' | Out-Null
    [void][VeinAfter.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 20000, 0, 0, 0x15)
    Wait-Until { Test-Path $file } 'the window to know the agents' | Out-Null
    Start-Sleep -Milliseconds 1500
    Set-Size 1500 900
    # Agents is the first sign of the strip, and "By turn" the second button in its head.
    Press 1480 55
    Start-Sleep -Milliseconds 800
    Save-Step '1-agents'
    Press 1150 54
    Start-Sleep -Milliseconds 4000
    Save-Step '2-to-merge'
    # Somebody writes a file while "Tidy up?" is open: then nothing is deleted.
    $gone = $trees['tidy readme']; $late = Join-Path $gone 'late.md'
    Press 1095 585; Start-Sleep -Milliseconds 500
    Save-Step '3-tidy'
    [IO.File]::WriteAllText($late, "new`n")
    Press 595 525; Start-Sleep -Milliseconds 2500
    Save-Step '4-not-tidied'
    if (-not (Test-Path $late) -or -not (Get-Agent $ids['tidy readme'])) { throw 'work that was not merged was tidied up' }
    Remove-Item $late
    # "Look again", and once more.
    Press 1416 359; Start-Sleep -Milliseconds 3000
    Press 1095 585; Start-Sleep -Milliseconds 500
    Press 595 525
    Wait-Until { -not (Test-Path $gone) -and -not (Get-Agent $ids['tidy readme']) } 'the merged worktree to go' | Out-Null
    Save-Step '5-tidied'
    if (-not (git -C $shop branch --list vein/tidy-readme)) { throw 'its branch is gone too' }
    foreach ($name in 'fix login', 'add tests', 'speed up') { if (-not (Get-Agent $ids[$name]) -or -not (Test-Path $trees[$name])) { throw "$name is gone too" } }

    # "Ask its agent..." is one row higher now. It shows the message, and only "Send" sends it.
    Press 1111 586; Start-Sleep -Milliseconds 500
    Save-Step '6-ask'
    if ((@(& $Vein read $ids['speed up']) -join "`n").Contains('read:')) { throw 'the agent was asked before "Send"' }
    Press 452 536
    Wait-Until { (@(& $Vein read $ids['speed up']) -join "`n").Contains('read: Merging your branch vein/speed-up into main would conflict in:') } 'the agent to be asked' | Out-Null

    # GitHub has not been asked anything until a person wants it. The changes of "add tests" ask for that.
    Press 100 246; Start-Sleep -Milliseconds 500
    Press 1480 169; Start-Sleep -Milliseconds 2000
    Save-Step '7-question'
    if (Test-Path $calls) { throw "GitHub was asked before that was turned on: $(Get-Content $calls)" }
    Press 1082 117
    Wait-Until { (Test-Path $calls) -and (Get-Content $calls | Where-Object { $_ -like 'pr list *' }) } 'GitHub to be asked' | Out-Null
    Start-Sleep -Milliseconds 800
    Save-Step '8-checks'
    # The log of what failed is shown first, and goes to the agent with "Send".
    Press 1260 117; Start-Sleep -Milliseconds 1500
    Save-Step '9-failed'
    if (-not (Get-Content $calls | Where-Object { $_ -eq 'run view --job 22 --log-failed' })) { throw 'the log was not read' }
    if ((@(& $Vein read $ids['add tests']) -join "`n").Contains('read:')) { throw 'the log went to the agent before "Send"' }
    Press 452 581
    Wait-Until { $said = @(& $Vein read $ids['add tests']) -join "`n"; $said.Contains('read: A check of your pull request #39 has failed') -and $said.Contains('cart.test.ts: expected 4, got 5') } 'the log to reach the agent' | Out-Null
    if (Get-Content $calls | Where-Object { $_ -notlike 'pr list *' -and $_ -notlike 'run view *' }) { throw "gh was asked for something else: $(Get-Content $calls)" }

    [void][VeinAfter.Win]::PostMessage($window.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $window.WaitForExit(5000)) { throw 'the window did not close within 5 seconds' }
    Write-Output 'ok: each worktree said how its work stands, an agent was asked about its conflict, and only the merged one was tidied up, only without new work, and GitHub was asked only after that was turned on'
    $code = 0
} catch {
    Write-Output "FAILED: $_"
    if ($window -and -not $window.HasExited) { Save-Picture; Write-Output "The window: $Shot" }
} finally {
    $ErrorActionPreference = 'Continue'
    if ($window -and -not $window.HasExited) { Stop-Process -Id $window.Id -Confirm:$false }
    if (Test-Path (Join-Path $home_ 'server.json')) { & $Vein server stop --force }
    $env:PATH = $path; $env:VEIN_HOME = $before; $env:VEIN_THREAD = $thread
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
