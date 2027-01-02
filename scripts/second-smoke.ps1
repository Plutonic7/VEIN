# Checks the window for one agent: it is opened from the main window and typed in, and then closed, ended the hard way, and taken back
# from the main window. Each time the main window has the agent again, which is the same program as before, and a message that was not
# sent comes along. The pictures in -Pics show both windows at each step.
#
# The agents are made up: one reads lines in a terminal, and one is a chat. Keys are posted to Vein's own windows only, so it needs
# neither the keyboard nor the mouse. Uses a temporary VEIN_HOME and stops only the windows and the server that it started. The windows
# still take the keyboard when they open. Run this through on-own-desktop.ps1 while someone is at the computer.
param(
    [string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'),
    [string]$App = (Join-Path $PSScriptRoot '..\vein-app.exe'),
    [string]$Pics = (Join-Path ([IO.Path]::GetTempPath()) 'vein-second')
)
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$App = (Resolve-Path $App).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-second-" + [Guid]::NewGuid().ToString('N'))
$home_ = Join-Path $root 'home'
$before = $env:VEIN_HOME; $thread = $env:VEIN_THREAD
$main = $null; $second = $null; $window = $null
New-Item -ItemType Directory -Force $Pics | Out-Null

Add-Type -AssemblyName System.Drawing
Add-Type -Namespace VeinSecond -Name Win -MemberDefinition @'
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
[void][VeinSecond.Win]::SetProcessDPIAware()
$Ctrl = 0x11, 0xA2; $Shift = 0x10, 0xA0
$Enter = 0x0D; $P = 0x50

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

# Keys go to $window, which is one of the two.
function Send-Text([string]$Text) {
    foreach ($c in $Text.ToCharArray()) {
        [void][VeinSecond.Win]::PostMessage($window.MainWindowHandle, 0x102, [IntPtr][int]$c, [IntPtr]1)
        [void][VeinSecond.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]([VeinSecond.Win]::VkKeyScanW($c) -band 0xFF), [IntPtr]0xC0000001L)
        Start-Sleep -Milliseconds 10
    }
}
function Send-Key([int]$Key) {
    [void][VeinSecond.Win]::PostMessage($window.MainWindowHandle, 0x100, [IntPtr]$Key, [IntPtr]1)
    [void][VeinSecond.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]$Key, [IntPtr]0xC0000001L)
    Start-Sleep -Milliseconds 300
}
function Save-Picture([string]$Name) {
    Start-Sleep -Milliseconds 700
    $r = New-Object VeinSecond.Win+Rect
    [void][VeinSecond.Win]::GetWindowRect($window.MainWindowHandle, [ref]$r)
    $picture = New-Object System.Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
    $g = [System.Drawing.Graphics]::FromImage($picture)
    $dc = $g.GetHdc(); [void][VeinSecond.Win]::PrintWindow($window.MainWindowHandle, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $picture.Save((Join-Path $Pics "$Name.png")); $picture.Dispose()
}
# Does what the field of Ctrl+Shift+P finds first for these letters.
function Find([string]$Text) {
    [VeinSecond.Win]::Shortcut($window.MainWindowHandle, $P, $Ctrl + $Shift)
    Send-Text $Text
    Start-Sleep -Milliseconds 700
    Send-Key $Enter
}

function Get-Agent([string]$Id) { @(& $Vein ls --json | ConvertFrom-Json) | ForEach-Object { $_ } | Where-Object { $_.id -eq $Id } }
# What an agent has read, one line for each text.
function Get-Lines([string]$Name) { $f = Join-Path $root "$Name.txt"; if (Test-Path $f) { @(Get-Content $f) } else { @() } }
function Wait-Lines([string]$Name, [string]$Want, [string]$What) {
    try { Wait-Until { (@(Get-Lines $Name) -join '; ') -eq $Want } $What | Out-Null } catch { throw "$_. It should be '$Want' and is '$(@(Get-Lines $Name) -join '; ')'" }
}
# Opens the agent that has the focus in the main window in its own, and gives the keys to that one.
function Open-Second([string]$Id) {
    $script:window = $main
    Find 'open in its own window'
    $own = Wait-Until { Get-CimInstance Win32_Process -Filter "ParentProcessId=$($main.Id)" | Where-Object { $_.CommandLine -match "--only $Id\b" } } "the window of $Id"
    $script:second = Get-Process -Id $own.ProcessId
    [void]$second.Handle
    Wait-Until { $second.Refresh(); if ($second.HasExited) { throw 'the second window ended at once' }; $second.MainWindowHandle -ne 0 } 'the second window' | Out-Null
    [void][VeinSecond.Win]::SetWindowPos($second.MainWindowHandle, [IntPtr]0, 0, 20000, 0, 0, 0x15)
    Wait-Until { (Get-Agent $Id).window -eq $second.Id } 'the server to know the second window' | Out-Null
    $script:window = $second
    Start-Sleep -Milliseconds 1000
}
# Each agent notes its process when it starts: there must be one note, and that process must still be there.
function Test-Same([string]$Id, [string]$When) {
    $notes = @(Get-Lines "started-$($names[$Id])")
    if ($notes.Count -ne 1) { throw "$Id was started $($notes.Count) times, $When" }
    if (-not (Get-Process -Id $notes[0] -ErrorAction SilentlyContinue)) { throw "$Id has ended, $When" }
}
# The main window has the agent again, and it is the one that it was.
function Wait-Back([string]$Id, [string]$How) {
    if (-not $second.WaitForExit(10000)) { throw "the second window was still there after it was $How" }
    Wait-Until { -not (Get-Agent $Id).window } "the server to know that the second window was $How" | Out-Null
    $script:window = $main
    Start-Sleep -Milliseconds 1500
    if ($main.HasExited) { throw "the main window ended when the second was $How" }
    Test-Same $Id "after the second window was $How"
}
# What only the main window writes.
function Get-Kept { foreach ($f in 'window.json', 'settings.json', 'seen.json', 'notes.json') { $p = Join-Path $home_ $f; if (Test-Path $p) { "$f $((Get-FileHash $p).Hash) $((Get-Item $p).LastWriteTimeUtc.Ticks)" } else { "$f none" } } }

$chat = @'
Add-Content "$PSScriptRoot\started-talker.txt" $PID
$out = [Console]::OpenStandardOutput()
function Say($s) { $b = [Text.Encoding]::UTF8.GetBytes($s + "`n"); $out.Write($b, 0, $b.Length); $out.Flush() }
while ($null -ne ($line = [Console]::In.ReadLine())) {
  $m = $line | ConvertFrom-Json
  if ($m.type -eq 'control_request') { Say (@{ type = 'control_response'; response = @{ subtype = 'success'; request_id = $m.request_id; response = @{} } } | ConvertTo-Json -Compress -Depth 5) }
  elseif ($m.type -eq 'user') {
    $text = if ($m.message.content -is [string]) { $m.message.content } else { ($m.message.content | Where-Object { $_.type -eq 'text' } | ForEach-Object { $_.text }) -join ' ' }
    Add-Content "$PSScriptRoot\said.txt" $text
    Say (@{ type = 'result'; is_error = $false; result = 'Done.' } | ConvertTo-Json -Compress)
  }
}
'@
$reader = @'
# Like the real one it takes a text of several lines as one paste, and only Enter sends it. So it reads keys: a line would lose the breaks.
Add-Content "$PSScriptRoot\started-reader.txt" $PID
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
    foreach ($name in 'home', 'shop', 'lines', 'talks') { New-Item -ItemType Directory (Join-Path $root $name) | Out-Null }
    $env:VEIN_HOME = $home_; $env:VEIN_THREAD = ''
    Set-Content -Encoding ascii (Join-Path $root 'chat.ps1') $chat
    Set-Content -Encoding ascii (Join-Path $root 'reader.ps1') $reader
    $run = '@"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\'
    Set-Content -Encoding ascii (Join-Path $root 'talks\claude.cmd') "${run}chat.ps1`""
    Set-Content -Encoding ascii (Join-Path $root 'lines\claude.cmd') "${run}reader.ps1`""
    $shop = Join-Path $root 'shop'
    $term = & $Vein run --name 'reader' --cwd $shop (Join-Path $root 'lines\claude.cmd')
    if ($LASTEXITCODE -ne 0) { throw 'the agent in the terminal did not start' }
    Wait-Until { @(& $Vein read $term) | Where-Object { $_ -match '^Ready\.' } } 'the agent in the terminal' | Out-Null
    $talk = & $Vein run --chat --name 'talker' --cwd $shop (Join-Path $root 'talks\claude.cmd')
    if ($LASTEXITCODE -ne 0) { throw 'the chat did not start' }
    $names = @{ $term = 'reader'; $talk = 'talker' }
    Wait-Until { (Get-Lines 'started-reader') -and (Get-Lines 'started-talker') } 'both agents to start' | Out-Null
    foreach ($id in $term, $talk) { Test-Same $id 'before any window' }

    $main = Start-Process -FilePath $App -PassThru
    [void]$main.Handle
    Wait-Until { $main.Refresh(); if ($main.HasExited) { throw 'the window ended at once' }; $main.MainWindowHandle -ne 0 } 'the window' | Out-Null
    [void][VeinSecond.Win]::SetWindowPos($main.MainWindowHandle, [IntPtr]0, 0, 20000, 0, 0, 0x15)
    Wait-Until { Test-Path (Join-Path $home_ 'window.json') } 'the window to know the agents' | Out-Null
    Start-Sleep -Milliseconds 1500
    $window = $main
    Find 'reader'
    Send-Text 'in the main window'; Send-Key $Enter
    $got = @('in the main window')
    Wait-Lines 'lines' ($got -join '; ') 'the text from the main window'

    # Typed in, and closed like any window.
    Open-Second $term
    $kept = @(Get-Kept)
    Send-Text 'in the second window'; Send-Key $Enter
    $got += 'in the second window'
    Wait-Lines 'lines' ($got -join '; ') 'the text from the second window'
    Save-Picture '1-second'
    [void][VeinSecond.Win]::SetWindowPos($second.MainWindowHandle, [IntPtr]0, 0, 0, 700, 500, 0x16)
    Start-Sleep -Milliseconds 1500
    Save-Picture '2-second-smaller'
    $window = $main
    Save-Picture '3-main-while-out'
    # What is typed there meanwhile must not get to the agent.
    Send-Text 'nobody'
    [void][VeinSecond.Win]::PostMessage($second.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    Wait-Back $term 'closed'
    if ((@(Get-Kept) -join '; ') -ne ($kept -join '; ')) { throw "the second window wrote a file of the main one: $($kept -join '; ') became $(@(Get-Kept) -join '; ')" }
    Save-Picture '4-main-after-closing'
    Send-Text 'after closing'; Send-Key $Enter
    $got += 'after closing'
    Wait-Lines 'lines' ($got -join '; ') 'the text from the main window after the second was closed'

    # Ended the hard way.
    Open-Second $term
    Stop-Process -Id $second.Id -Force -Confirm:$false
    Wait-Back $term 'ended the hard way'
    Save-Picture '5-main-after-the-hard-way'
    Send-Text 'after the hard way'; Send-Key $Enter
    $got += 'after the hard way'
    Wait-Lines 'lines' ($got -join '; ') 'the text from the main window after the second was ended'

    # Taken back with "Bring it back", which has the keyboard in the pane.
    Open-Second $term
    $window = $main
    Send-Key $Enter
    Wait-Back $term 'told to give the agent back'
    Send-Text 'after bringing back'; Send-Key $Enter
    $got += 'after bringing back'
    Wait-Lines 'lines' ($got -join '; ') 'the text from the main window after the agent was brought back'

    # A message that was not sent comes along.
    Find 'talker'
    Open-Second $talk
    Send-Text 'begun in the second window'
    Save-Picture '6-second-chat'
    [void][VeinSecond.Win]::PostMessage($second.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    Wait-Back $talk 'closed with a text in it'
    Start-Sleep -Milliseconds 2500
    Save-Picture '7-main-with-the-text'
    if (@(Get-Lines 'said').Count -ne 0) { throw 'the text was sent although nobody had pressed Enter' }
    Send-Key $Enter
    Wait-Lines 'said' 'begun in the second window' 'the message that was begun in the second window'

    # The main window closes first: the other one stays, and so does the agent.
    Open-Second $talk
    [void][VeinSecond.Win]::PostMessage($main.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $main.WaitForExit(5000)) { throw 'the main window did not close within 5 seconds' }
    Start-Sleep -Milliseconds 700
    if ($second.HasExited) { throw 'the second window closed with the main one' }
    Test-Same $talk 'after the main window closed'
    Send-Text 'alone'; Send-Key $Enter
    Wait-Lines 'said' 'begun in the second window; alone' 'the message from the second window alone'
    # And when the server stops, it says so and starts no other.
    & $Vein server stop --force | Out-Null
    Start-Sleep -Milliseconds 1500
    Save-Picture '8-second-without-server'
    if (Test-Path (Join-Path $home_ 'server.json')) { throw 'the second window started a server' }
    Send-Key $Enter
    if (-not $second.WaitForExit(5000)) { throw 'the second window did not close within 5 seconds' }
    Write-Output "ok: agents were in a window of their own, which was closed, ended the hard way and told to give them back, and the main window had the same program again each time; pictures in $Pics"
    $code = 0
} catch {
    Write-Output "FAILED: $_ (line $($_.InvocationInfo.ScriptLineNumber))"
    foreach ($w in @('main', $main), @('second', $second)) { if ($w[1] -and -not $w[1].HasExited) { $window = $w[1]; Save-Picture "failed-$($w[0])" } }
    Write-Output "Pictures: $Pics"
} finally {
    $ErrorActionPreference = 'Continue'
    foreach ($p in $second, $main) { if ($p -and -not $p.HasExited) { Stop-Process -Id $p.Id -Force -Confirm:$false } }
    if (Test-Path (Join-Path $home_ 'server.json')) { & $Vein server stop --force }
    $env:VEIN_HOME = $before; $env:VEIN_THREAD = $thread
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
