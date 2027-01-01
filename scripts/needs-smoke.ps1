# Checks in the real window who needs you: a question is answered in "Next" and the next one takes its place, the agents are
# arranged by turn, and Space looks at one and sends it a text of two lines without opening it.
#
# The agents are made up. Two are chats that ask whether they may run a command, and one reads lines in a terminal. Keys and
# presses are posted to Vein's own window only, so it needs neither the keyboard nor the mouse. Uses a temporary VEIN_HOME, keeps
# the window below every screen, and stops only the window and the server that it started. The window still takes the keyboard when
# it opens. Run this through on-own-desktop.ps1 while someone is at the computer.
param(
    [string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'),
    [string]$App = (Join-Path $PSScriptRoot '..\vein-app.exe'),
    [string]$Shot = (Join-Path ([IO.Path]::GetTempPath()) 'vein-needs.png'),
    # How often the agent is found by its name and gets a line.
    [int]$Rounds = 3
)
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$App = (Resolve-Path $App).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-needs-" + [Guid]::NewGuid().ToString('N'))
$home_ = Join-Path $root 'home'
$file = Join-Path $home_ 'window.json'
$before = $env:VEIN_HOME; $thread = $env:VEIN_THREAD
$window = $null

Add-Type -AssemblyName System.Drawing
Add-Type -Namespace VeinNeeds -Name Win -MemberDefinition @'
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
[void][VeinNeeds.Win]::SetProcessDPIAware()
$Ctrl = 0x11, 0xA2; $Shift = 0x10, 0xA0; $Alt = 0x12, 0xA4
$Enter = 0x0D; $Escape = 0x1B; $Space = 0x20; $Right = 0x27; $Down = 0x28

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
function Get-Scale { 1.1 * [VeinNeeds.Win]::GetDpiForWindow($window.MainWindowHandle) / 96 }
function Get-Size {
    $r = New-Object VeinNeeds.Win+Rect
    [void][VeinNeeds.Win]::GetClientRect($window.MainWindowHandle, [ref]$r)
    $k = Get-Scale
    @(($r.Right / $k), ($r.Bottom / $k))
}

# Moves the pointer to a place in the window, given in points, and presses the left button there.
function Press([double]$X, [double]$Y) {
    $k = Get-Scale
    $at = [IntPtr](([int]($Y * $k) -shl 16) -bor [int]($X * $k))
    foreach ($m in @(0x200, 0), @(0x201, 1), @(0x202, 0)) { [void][VeinNeeds.Win]::PostMessage($window.MainWindowHandle, $m[0], [IntPtr]$m[1], $at); Start-Sleep -Milliseconds 50 }
    Start-Sleep -Milliseconds 300
}
function Send-Text([string]$Text) {
    foreach ($c in $Text.ToCharArray()) {
        [void][VeinNeeds.Win]::PostMessage($window.MainWindowHandle, 0x102, [IntPtr][int]$c, [IntPtr]1)
        [void][VeinNeeds.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]([VeinNeeds.Win]::VkKeyScanW($c) -band 0xFF), [IntPtr]0xC0000001L)
        Start-Sleep -Milliseconds 10
    }
}
function Send-Key([int]$Key) {
    [void][VeinNeeds.Win]::PostMessage($window.MainWindowHandle, 0x100, [IntPtr]$Key, [IntPtr]1)
    [void][VeinNeeds.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]$Key, [IntPtr]0xC0000001L)
    Start-Sleep -Milliseconds 300
}
function Save-Picture {
    $r = New-Object VeinNeeds.Win+Rect
    [void][VeinNeeds.Win]::GetWindowRect($window.MainWindowHandle, [ref]$r)
    $picture = New-Object System.Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
    $g = [System.Drawing.Graphics]::FromImage($picture)
    $dc = $g.GetHdc(); [void][VeinNeeds.Win]::PrintWindow($window.MainWindowHandle, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $picture.Save($Shot); $picture.Dispose()
}

function Get-Agent([string]$Id) { @(& $Vein ls --json | ConvertFrom-Json) | ForEach-Object { $_ } | Where-Object { $_.id -eq $Id } }
# What the agents in the chats were told, such as "one allow", and the lines that the one in the terminal has read.
function Get-Lines([string]$Name) { $f = Join-Path $root "$Name.txt"; if (Test-Path $f) { @(Get-Content $f) } else { @() } }
function Wait-Lines([string]$Name, [string]$Want, [string]$What) {
    try { Wait-Until { (@(Get-Lines $Name) -join '; ') -eq $Want } $What | Out-Null } catch { throw "$_. It should be '$Want' and is '$(@(Get-Lines $Name) -join '; ')'" }
}

$chat = @'
param([string]$Name)
$out = [Console]::OpenStandardOutput()
function Say($s) { $b = [Text.Encoding]::UTF8.GetBytes($s + "`n"); $out.Write($b, 0, $b.Length); $out.Flush() }
while ($null -ne ($line = [Console]::In.ReadLine())) {
  $m = $line | ConvertFrom-Json
  if ($m.type -eq 'control_response') { Add-Content "$PSScriptRoot\answers.txt" "$Name $($m.response.response.behavior)"; Say (@{ type = 'result'; is_error = $false; result = 'Done.' } | ConvertTo-Json -Compress) }
  elseif ($m.type -eq 'control_request') { Say (@{ type = 'control_response'; response = @{ subtype = 'success'; request_id = $m.request_id; response = @{} } } | ConvertTo-Json -Compress -Depth 5) }
  elseif ($line.Contains('run it')) { Say "{`"type`":`"control_request`",`"request_id`":`"r1`",`"request`":{`"subtype`":`"can_use_tool`",`"tool_name`":`"Bash`",`"input`":{`"command`":`"echo $Name`"},`"tool_use_id`":`"u1`"}}" }
}
'@
$reader = @'
# Like the real one it takes a text of several lines as one paste, and only Enter sends it. So it reads keys: a line would lose the breaks.
[Console]::Write([string][char]27 + '[?2004h')
Write-Host 'Ready.'
$text = ''
while ($true) {
  $c = [Console]::ReadKey($true).KeyChar
  if ($c -eq [char]13) {
    $text = $text -replace "$([char]27)?\[20[01]~" -replace "`n", ' / '
    Add-Content "$PSScriptRoot\lines.txt" $text; Write-Host "read: $text"; $text = ''
  } elseif ($c -ne [char]0) { $text += $c }
}
'@

$code = 1
try {
    foreach ($name in 'home', 'shop', 'one', 'two', 'three') { New-Item -ItemType Directory (Join-Path $root $name) | Out-Null }
    $env:VEIN_HOME = $home_; $env:VEIN_THREAD = ''
    Set-Content -Encoding ascii (Join-Path $root 'chat.ps1') $chat
    Set-Content -Encoding ascii (Join-Path $root 'reader.ps1') $reader
    $run = '@"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\'
    foreach ($name in 'one', 'two') { Set-Content -Encoding ascii (Join-Path $root "$name\claude.cmd") "${run}chat.ps1`" $name" }
    Set-Content -Encoding ascii (Join-Path $root 'three\claude.cmd') "${run}reader.ps1`""
    $shop = Join-Path $root 'shop'
    $three = & $Vein run --name 'three' --cwd $shop (Join-Path $root 'three\claude.cmd')
    if ($LASTEXITCODE -ne 0) { throw 'the agent in the terminal did not start' }
    Wait-Until { @(& $Vein read $three) | Where-Object { $_ -match '^Ready\.' } } 'the agent in the terminal' | Out-Null
    $ids = @{}
    foreach ($name in 'one', 'two') {
        $ids[$name] = & $Vein run --chat --name $name --cwd $shop (Join-Path $root "$name\claude.cmd")
        if ($LASTEXITCODE -ne 0) { throw "$name did not start" }
        & $Vein send $ids[$name] 'run it' | Out-Null
        & $Vein wait $ids[$name] --for blocked --timeout 30 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "$name did not ask" }
        # So that it is certain which of them has waited longer.
        Start-Sleep -Milliseconds 1500
    }
    $wide = (Get-Agent $three).cols

    $window = Start-Process -FilePath $App -PassThru
    Wait-Until { $window.Refresh(); if ($window.HasExited) { throw 'the window ended at once' }; $window.MainWindowHandle -ne 0 } 'the window' | Out-Null
    [void][VeinNeeds.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 20000, 0, 0, 0x15)
    Wait-Until { Test-Path $file } 'the window to know the agents' | Out-Null
    Start-Sleep -Milliseconds 1500
    Save-Picture

    # "Next" is at the lower left: "Allow once" first and "Decline" beside it, 24 points above the edge. The one that has waited
    # longer is there, and then the other.
    $low = (Get-Size)[1] - 24
    Press 60 $low
    Wait-Lines 'answers' 'one allow' 'the answer to the first question'
    Start-Sleep -Milliseconds 1200
    Save-Picture
    Press 172 $low
    Wait-Lines 'answers' 'one allow; two deny' 'the answer to the second question, in the place of the first'

    # The agents by whose turn it is.
    [VeinNeeds.Win]::Shortcut($window.MainWindowHandle, 0x47, $Ctrl + $Shift)
    Start-Sleep -Milliseconds 700
    if ((Get-Content $file -Raw | ConvertFrom-Json).by_turn) { throw 'the agents were by turn before that' }
    # "By turn" is 135 points to the right of where the view begins, which is 420 points wide and beside a strip of 40.
    Press ((Get-Size)[0] - 460 + 135) 54
    Wait-Until { (Get-Content $file -Raw | ConvertFrom-Json).by_turn } 'the agents by turn' | Out-Null

    # Down to the last row: that is the agent in the terminal, because it is the only one that is idle.
    [VeinNeeds.Win]::Shortcut($window.MainWindowHandle, $Right, $Ctrl + $Alt)
    Start-Sleep -Milliseconds 400
    foreach ($n in 1..3) { Send-Key $Down }
    # The first letters come before there has been a frame with the card: they are for its field all the same.
    [void][VeinNeeds.Win]::PostMessage($window.MainWindowHandle, 0x100, [IntPtr]$Space, [IntPtr]1)
    [void][VeinNeeds.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]$Space, [IntPtr]0xC0000001L)
    Send-Text 'from the row'
    [VeinNeeds.Win]::Shortcut($window.MainWindowHandle, $Enter, $Shift)
    Send-Text 'and more'
    Start-Sleep -Milliseconds 700
    Save-Picture
    $got = @('from the row / and more')
    Send-Key $Enter
    Wait-Lines 'lines' ($got -join '; ') 'the text from the card of the row'
    Send-Key $Escape

    # The same by its name, several times. The letters come as soon as the shortcut is over.
    foreach ($n in 1..$Rounds) {
        [VeinNeeds.Win]::Shortcut($window.MainWindowHandle, 0x50, $Ctrl + $Shift)
        Send-Text 'peek three'
        Start-Sleep -Milliseconds 700
        Send-Key $Enter
        Send-Text "round $n"
        Send-Key $Enter
        $got += "round $n"
        Wait-Lines 'lines' ($got -join '; ') "the line of round $n"
        Send-Key $Escape
    }

    # Nobody was opened for that, and the terminal has its size.
    $tabs = @((Get-Content $file -Raw | ConvertFrom-Json).spaces | ForEach-Object { $_.tabs } | Where-Object { $_ })
    if (($tabs | ConvertTo-Json -Depth 20 -Compress) -match "`"$three`"") { throw 'the agent was opened' }
    # A long line says how wide it is: as long as no pane shows the agent, that is what `vein run` gives it.
    & $Vein send $three ('x' * 300) | Out-Null
    $widest = Wait-Until { @(& $Vein read $three) | Where-Object { $_ -match '^read: x' } | ForEach-Object { $_.Length } } 'the long line in the terminal'
    if ($widest -ne 120) { throw "the terminal of the agent had 120 columns and has $widest" }

    [void][VeinNeeds.Win]::PostMessage($window.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $window.WaitForExit(5000)) { throw 'the window did not close within 5 seconds' }
    Write-Output 'ok: two questions were answered in "Next" one after the other, and an agent was looked at by turn and by its name and got what was written'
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
