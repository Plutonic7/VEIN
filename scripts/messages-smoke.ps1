# Checks in the real window what is done with texts: the last answer of a chat goes to an agent in a terminal, onto its card, and only
# Enter sends it.
#
# The agents are made up: a chat that answers, and one that reads lines in a terminal. Keys are posted to Vein's own window only, so it
# needs neither the keyboard nor the mouse. Uses a temporary VEIN_HOME, keeps the window below every screen, and stops only the window
# and the server that it started. The window still takes the keyboard when it opens. Run this through on-own-desktop.ps1 while someone is
# at the computer.
param(
    [string]$Vein = (Join-Path $PSScriptRoot '..\vein.exe'),
    [string]$App = (Join-Path $PSScriptRoot '..\vein-app.exe'),
    [string]$Shot = (Join-Path ([IO.Path]::GetTempPath()) 'vein-messages.png')
)
$ErrorActionPreference = 'Stop'
$Vein = (Resolve-Path $Vein).Path
$App = (Resolve-Path $App).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ("vein-messages-" + [Guid]::NewGuid().ToString('N'))
$home_ = Join-Path $root 'home'
$file = Join-Path $home_ 'window.json'
$before = $env:VEIN_HOME; $thread = $env:VEIN_THREAD
$window = $null

Add-Type -AssemblyName System.Drawing
Add-Type -Namespace VeinMessages -Name Win -MemberDefinition @'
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
[void][VeinMessages.Win]::SetProcessDPIAware()
$Ctrl = 0x11, 0xA2; $Shift = 0x10, 0xA0
$Enter = 0x0D; $Escape = 0x1B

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

function Send-Text([string]$Text) {
    foreach ($c in $Text.ToCharArray()) {
        [void][VeinMessages.Win]::PostMessage($window.MainWindowHandle, 0x102, [IntPtr][int]$c, [IntPtr]1)
        [void][VeinMessages.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]([VeinMessages.Win]::VkKeyScanW($c) -band 0xFF), [IntPtr]0xC0000001L)
        Start-Sleep -Milliseconds 10
    }
}
function Send-Key([int]$Key) {
    [void][VeinMessages.Win]::PostMessage($window.MainWindowHandle, 0x100, [IntPtr]$Key, [IntPtr]1)
    [void][VeinMessages.Win]::PostMessage($window.MainWindowHandle, 0x101, [IntPtr]$Key, [IntPtr]0xC0000001L)
    Start-Sleep -Milliseconds 300
}
# Keeps a picture of the window, with $Name in its file name.
function Save-Picture([string]$Name = 'failed') {
    $r = New-Object VeinMessages.Win+Rect
    [void][VeinMessages.Win]::GetWindowRect($window.MainWindowHandle, [ref]$r)
    $picture = New-Object System.Drawing.Bitmap ($r.Right - $r.Left), ($r.Bottom - $r.Top)
    $g = [System.Drawing.Graphics]::FromImage($picture)
    $dc = $g.GetHdc(); [void][VeinMessages.Win]::PrintWindow($window.MainWindowHandle, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $picture.Save($Shot.Replace('.png', "-$Name.png")); $picture.Dispose()
}

# The lines that the agent in the terminal has read.
function Get-Lines([string]$Name) { $f = Join-Path $root "$Name.txt"; if (Test-Path $f) { @(Get-Content $f) } else { @() } }
function Wait-Lines([string]$Name, [string]$Want, [string]$What) {
    try { Wait-Until { (@(Get-Lines $Name) -join '; ') -eq $Want } $What | Out-Null } catch { throw "$_. It should be '$Want' and is '$(@(Get-Lines $Name) -join '; ')'" }
}

$chat = @'
$out = [Console]::OpenStandardOutput()
function Say($s) { $b = [Text.Encoding]::UTF8.GetBytes($s + "`n"); $out.Write($b, 0, $b.Length); $out.Flush() }
while ($null -ne ($line = [Console]::In.ReadLine())) {
  $m = $line | ConvertFrom-Json
  if ($m.type -eq 'control_request') { Say (@{ type = 'control_response'; response = @{ subtype = 'success'; request_id = $m.request_id; response = @{} } } | ConvertTo-Json -Compress -Depth 5) }
  elseif ($m.type -eq 'user') {
    Say (@{ type = 'assistant'; message = @{ content = @(@{ type = 'text'; text = "Use a lock.`n  Then retry." }) } } | ConvertTo-Json -Compress -Depth 6)
    Say (@{ type = 'result'; is_error = $false; result = 'Done.' } | ConvertTo-Json -Compress)
  }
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
    foreach ($name in 'home', 'shop', 'talker', 'reader') { New-Item -ItemType Directory (Join-Path $root $name) | Out-Null }
    $env:VEIN_HOME = $home_; $env:VEIN_THREAD = ''
    Set-Content -Encoding ascii (Join-Path $root 'chat.ps1') $chat
    Set-Content -Encoding ascii (Join-Path $root 'reader.ps1') $reader
    $run = '@"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0..\'
    Set-Content -Encoding ascii (Join-Path $root 'talker\claude.cmd') "${run}chat.ps1`""
    Set-Content -Encoding ascii (Join-Path $root 'reader\claude.cmd') "${run}reader.ps1`""
    $shop = Join-Path $root 'shop'
    $reads = & $Vein run --name 'reader' --cwd $shop (Join-Path $root 'reader\claude.cmd')
    if ($LASTEXITCODE -ne 0) { throw 'the agent in the terminal did not start' }
    Wait-Until { @(& $Vein read $reads) | Where-Object { $_ -match '^Ready\.' } } 'the agent in the terminal' | Out-Null
    $talks = & $Vein run --chat --name 'talker' --cwd $shop (Join-Path $root 'talker\claude.cmd')
    if ($LASTEXITCODE -ne 0) { throw 'the chat did not start' }
    & $Vein send $talks 'What now?' | Out-Null
    & $Vein wait $talks --for idle --timeout 30 | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'the chat did not answer' }

    $window = Start-Process -FilePath $App -PassThru
    Wait-Until { $window.Refresh(); if ($window.HasExited) { throw 'the window ended at once' }; $window.MainWindowHandle -ne 0 } 'the window' | Out-Null
    [void][VeinMessages.Win]::SetWindowPos($window.MainWindowHandle, [IntPtr]0, 0, 20000, 0, 0, 0x15)
    Wait-Until { Test-Path $file } 'the window to know the agents' | Out-Null
    Start-Sleep -Milliseconds 1500

    # The chat is opened by its name, and its last answer goes to the other agent.
    [VeinMessages.Win]::Shortcut($window.MainWindowHandle, 0x41, $Ctrl + $Shift)
    Send-Text 'talker'
    Start-Sleep -Milliseconds 700
    Send-Key $Enter
    Start-Sleep -Milliseconds 1200
    [VeinMessages.Win]::Shortcut($window.MainWindowHandle, 0x4D, $Ctrl + $Shift)
    Start-Sleep -Milliseconds 700
    Save-Picture 'asks'
    Send-Text 'read'
    Start-Sleep -Milliseconds 700
    Send-Key $Enter
    Start-Sleep -Milliseconds 700
    Send-Text 'What do you think?'
    Start-Sleep -Milliseconds 700
    Save-Picture 'card'
    if (@(Get-Lines 'lines').Count) { throw 'the text was sent before Enter was pressed' }
    Send-Key $Enter
    Wait-Lines 'lines' "From talker ($talks), ${shop}: / `````` / Use a lock. /   Then retry. / `````` / What do you think?" 'the answer on the card of the other agent'
    Send-Key $Escape

    [void][VeinMessages.Win]::PostMessage($window.MainWindowHandle, 0x10, [IntPtr]0, [IntPtr]0)
    if (-not $window.WaitForExit(5000)) { throw 'the window did not close within 5 seconds' }
    Write-Output 'ok: the last answer of a chat went onto the card of another agent, and was sent by Enter'
    $code = 0
} catch {
    Write-Output "FAILED: $_"
    if ($window -and -not $window.HasExited) { Save-Picture; Write-Output "The window: $($Shot.Replace('.png', '-failed.png'))" }
} finally {
    $ErrorActionPreference = 'Continue'
    if ($window -and -not $window.HasExited) { Stop-Process -Id $window.Id -Confirm:$false }
    if (Test-Path (Join-Path $home_ 'server.json')) { & $Vein server stop --force }
    $env:VEIN_HOME = $before; $env:VEIN_THREAD = $thread
    Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
}
exit $code
