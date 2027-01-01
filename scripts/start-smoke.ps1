# Checks in the real window that an agent starts from a preset with its first task, in a worktree of its own: the file that the
# project names is there, the agent has its variables, its question comes before the task, and the task arrives once.
#
# The agent is made up. It asks whether the folder is trusted and writes down everything that it gets. Keys are posted to Vein's own
# window only, so it needs neither the keyboard nor the mouse. Uses a temporary VEIN_HOME, keeps the window below every screen, and
# stops only the window and the server that it started. The window still takes the keyboard when it opens. Run this through
# on-own-desktop.ps1 while someone is at the computer.
param(
    [string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'),
    [string]$App = (Join-Path $PSScriptRoot '..\vein-app.exe'),
    [string]$Shot = (Join-Path ([IO.Path]::GetTempPath()) 'vein-start.png')
)
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$App = (Resolve-Path $App).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-start-" + [Guid]::NewGuid().ToString('N'))
$home_ = Join-Path $root 'home'
$file = Join-Path $home_ 'window.json'
$before = $env:VEIN_HOME; $thread = $env:VEIN_THREAD
$window = $null

Add-Type -AssemblyName System.Drawing
Add-Type -Namespace VeinStart -Name Win -MemberDefinition @'
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern short VkKeyScanW(char c);
[DllImport("user32.dll")] public static extern bool PostMessage(IntPtr window, uint message, IntPtr w, IntPtr l);
[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int cx, int cy, uint flags);
[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr window, IntPtr dc, uint flags);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect rect);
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
[void][VeinStart.Win]::SetProcessDPIAware()
$Ctrl = 0x11, 0xA2; $Shift = 0x10, 0xA0
$Enter = 0x0D; $Tab = 0x09

# Calls $Check until it answers with something, for at most 20 seconds.
function Wait-Until([scriptblock]$Check, [string]$What) {
    $until = (Get-Date).AddSeconds(20)
    while ((Get-Date) -lt $until) {
        $got = & $Check
        if ($got) { return $got }
        Start-Sleep -Milliseconds 100
    }
    throw "gave up waiting for $What"
}

function Send-Text([string]$Text) {
    foreach ($c in $Text.ToCharArray()) {
        [void][VeinStart.Win]::PostMessage($window.MainWindowHandle, 0x102, [IntPtr][int]$c, [IntPtr]1)
        [void][VeinStart.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]([VeinStart.Win]::VkKeyScanW($c) -band 0xFF), [IntPtr]0xC0000001L)
        Start-Sleep -Milliseconds 10
    }
}
function Send-Key([int]$Key) {
    [void][VeinStart.Win]::PostMessage($window.MainWindowHandle, 0x100, [IntPtr]$Key, [IntPtr]1)
    [void][VeinStart.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]$Key, [IntPtr]0xC0000001L)
    Start-Sleep -Milliseconds 300
}
function Save-Picture {
    $r = New-Object VeinStart.Win+Rect
    [void][VeinStart.Win]::GetWindowRect($window.MainWindowHandle, [ref]$r)
    $picture = New-Object System.Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
    $g = [System.Drawing.Graphics]::FromImage($picture)
    $dc = $g.GetHdc(); [void][VeinStart.Win]::PrintWindow($window.MainWindowHandle, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $picture.Save($Shot); $picture.Dispose()
}

function Get-Agent([string]$Id) { @(& $Vein ls --json | ConvertFrom-Json) | ForEach-Object { $_ } | Where-Object { $_.id -eq $Id } }
# What the agent has written down, in one line.
function Get-Got { $f = Join-Path $root 'got.txt'; if (Test-Path $f) { @(Get-Content $f) -join '; ' } else { '' } }
function Test-Got([string]$Want, [string]$When) { if ((Get-Got) -ne $Want) { throw "$When the agent should have '$Want' and has '$(Get-Got)'" } }
function Wait-Got([string]$Want, [string]$What) {
    try { Wait-Until { (Get-Got) -eq $Want } $What | Out-Null } catch { throw "$_. The agent should have '$Want' and has '$(Get-Got)'" }
}

$agent = @'
$e = [char]27; $got = "$PSScriptRoot\got.txt"
[Console]::OutputEncoding = [Text.Encoding]::UTF8
function Rest([string]$Said) { $line = [string]::new([char]0x2500, 60); [Console]::Write("$e[2J$e[H$Said`r`n`r`n$line`r`n$([char]0x276F) `r`n$line`r`n  ? for shortcuts$e[4;3H") }
# Vein puts its own hooks before the arguments of the preset.
Add-Content $got "started with $($args[-2..-1]), $env:MODE, $env:SOURCE and $(Get-Content .env)"
[Console]::Write("$e[2J$e[H Do you trust the files in this folder?`r`n`r`n $([char]0x276F) 1. Yes, proceed`r`n   2. No, exit`r`n`r`n Enter to confirm $([char]0xB7) Esc to cancel")
while (($k = [Console]::ReadKey($true)).Key -ne 'Enter') { Add-Content $got "typed $($k.KeyChar) at the question" }
Add-Content $got 'trusted'
Rest 'Welcome.'
$text = ''
while ($true) {
    $k = [Console]::ReadKey($true)
    if ($k.Key -eq 'Enter') { Add-Content $got "told $text"; Rest "> $text`r`n`r`nDone."; $text = '' } elseif ($k.KeyChar) { $text += $k.KeyChar; [Console]::Write($k.KeyChar) }
}
'@

$task = 'Look at the last commit'
$code = 1
try {
    foreach ($name in 'home', 'shop', 'tool') { New-Item -ItemType Directory (Join-Path $root $name) | Out-Null }
    $env:VEIN_HOME = $home_; $env:VEIN_THREAD = ''; $env:START_SMOKE = 'made-up-value'
    $shop = Join-Path $root 'shop'
    Set-Content -Encoding ascii (Join-Path $shop 'cart.txt') 'one'
    Set-Content -Encoding ascii (Join-Path $shop '.gitignore') '/.env'
    Set-Content -Encoding ascii (Join-Path $shop '.worktreeinclude') '/.env'
    Set-Content -Encoding ascii (Join-Path $shop '.env') 'SHOP=made-up'
    & git -C $shop init -q -b main; & git -C $shop add .; & git -C $shop -c user.name=test -c user.email=test@example.invalid commit -q -m one
    if ($LASTEXITCODE -ne 0) { throw 'there is no repository' }
    Set-Content -Encoding ascii (Join-Path $root 'agent.ps1') $agent
    $program = Join-Path $root 'tool\claude.cmd'
    Set-Content -Encoding ascii $program '@"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\agent.ps1" %*'
    $preset = @{ name = 'Reviewer'; program = $program; args = @('--model', 'made-up'); own_tree = $true; vars = @(@{ name = 'MODE'; value = 'strict' }, @{ name = 'SOURCE'; value = '%START_SMOKE%' }) }
    [IO.File]::WriteAllText((Join-Path $home_ 'presets.json'), (@{ presets = @($preset) } | ConvertTo-Json -Depth 6))
    # So that there is a space with the folder.
    $other = & $Vein run --name 'other' --cwd $shop cmd.exe
    if ($LASTEXITCODE -ne 0) { throw 'the server did not start' }

    $window = Start-Process -FilePath $App -PassThru
    Wait-Until { $window.Refresh(); if ($window.HasExited) { throw 'the window ended at once' }; $window.MainWindowHandle -ne 0 } 'the window' | Out-Null
    [void][VeinStart.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 20000, 1400, 900, 0x14)
    Wait-Until { Test-Path $file } 'the window to know the agents' | Out-Null
    Start-Sleep -Milliseconds 1500

    # The form opens with the preset and the folder of the space, and its first field has the keyboard.
    [VeinStart.Win]::Shortcut($window.MainWindowHandle, 0x50, $Ctrl + $Shift)
    Send-Text 'start reviewer'
    Start-Sleep -Milliseconds 700
    Send-Key $Enter
    Start-Sleep -Milliseconds 700
    # The button beside it, the box for the worktree, the name, and what it is to do.
    foreach ($n in 1..4) { Send-Key $Tab }
    Send-Text $task
    Start-Sleep -Milliseconds 500
    Save-Picture
    [VeinStart.Win]::Shortcut($window.MainWindowHandle, $Enter, $Ctrl)

    $mine = Wait-Until { @(& $Vein ls --json | ConvertFrom-Json) | ForEach-Object { $_ } | Where-Object { $_.id -ne $other } } 'the agent'
    $id = $mine.id
    & $Vein wait $id --for blocked --timeout 30 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'the agent did not ask about the folder' }
    $started = 'started with --model made-up, strict, made-up-value and SHOP=made-up'
    Wait-Got $started 'the start of the agent'
    # The task would come after a second without anything new.
    Start-Sleep -Milliseconds 3000
    Test-Got $started 'While it asks,'
    $mine = Get-Agent $id
    if ($mine.task_waits.stage -ne 'Waits' -or $mine.task_waits.text -ne $task) { throw "the task does not wait: $($mine.task_waits | ConvertTo-Json -Compress)" }
    if (-not $mine.cwd.StartsWith((Join-Path $home_ 'worktrees'))) { throw "it is not in a worktree of its own but in $($mine.cwd)" }
    if ((& $Vein ls --json | Out-String) -match 'made-up-value') { throw 'the value of a variable can be read from outside' }
    Save-Picture

    # The pane of the new agent has the keyboard: Enter is the answer to its question.
    Send-Key $Enter
    $all = "$started; trusted; told $task"
    Wait-Got $all 'the task'
    Wait-Until { -not (Get-Agent $id).task_waits } 'the server to know that the task has arrived' | Out-Null
    # Nothing sends it again.
    Start-Sleep -Milliseconds 4000
    Test-Got $all 'In the end'
    Save-Picture

    [void][VeinStart.Win]::PostMessage($window.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $window.WaitForExit(5000)) { throw 'the window did not close within 5 seconds' }
    Write-Output 'ok: an agent started from a preset in its own worktree with .env and its variables, asked first, and got its task once after the answer'
    $code = 0
} catch {
    Write-Output "FAILED: $_"
    if ($window -and -not $window.HasExited) { Save-Picture; Write-Output "The window: $Shot" }
} finally {
    $ErrorActionPreference = 'Continue'
    if ($window -and -not $window.HasExited) { Stop-Process -Id $window.Id -Confirm:$false }
    if (Test-Path (Join-Path $home_ 'server.json')) { & $Vein server stop --force }
    $env:VEIN_HOME = $before; $env:VEIN_THREAD = $thread; $env:START_SMOKE = $null
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
