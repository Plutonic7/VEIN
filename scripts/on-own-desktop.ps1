# Runs one of the scripts that open Vein's window on a desktop of its own, which nobody sees: the window never comes in
# front of what the user does, and what they type never gets into the test. Prints what the script prints once it has
# ended, and ends with its exit code.
#
#   scripts\on-own-desktop.ps1 scripts\spaces-smoke.ps1 -Vein vein.exe -App vein-app.exe
#
# spaces-smoke and settings-smoke pass like this. window-smoke does not yet: its double press on the top row ends Vein with
# a trap in `hold_window`, because Windows tells no position of the pointer here and Vein cannot take one of 0,0.
param([Parameter(Mandatory)][string]$Script, [Parameter(ValueFromRemainingArguments)][string[]]$Rest)
$ErrorActionPreference = 'Stop'
$Script = (Resolve-Path $Script).Path
Add-Type -Namespace VeinDesktop -Name Win -MemberDefinition @'
[StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] public struct Startup {
    public int Size; public string Reserved, Desktop, Title; public int X, Y, XSize, YSize, XChars, YChars, Fill, Flags;
    public short Show, Reserved2; public IntPtr Reserved3, Input, Output, Error;
}
[StructLayout(LayoutKind.Sequential)] public struct Started { public IntPtr Process, Thread; public int ProcessId, ThreadId; }
[DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateDesktopW(string name, IntPtr device, IntPtr mode, uint flags, uint access, IntPtr security);
[DllImport("user32.dll")] static extern bool CloseDesktop(IntPtr desktop);
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool CreateProcessW(string app, System.Text.StringBuilder line, IntPtr a, IntPtr b, bool inherit, uint flags, IntPtr env, string dir, ref Startup how, out Started started);
[DllImport("kernel32.dll")] static extern uint WaitForSingleObject(IntPtr handle, uint ms);
[DllImport("kernel32.dll")] static extern bool GetExitCodeProcess(IntPtr process, out int code);
[DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr handle);
[DllImport("user32.dll", SetLastError = true)] static extern bool SetThreadDesktop(IntPtr desktop);
[DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateWindowExW(uint more, string kind, string title, uint style, int x, int y, int w, int h, IntPtr parent, IntPtr menu, IntPtr module, IntPtr data);
[DllImport("user32.dll")] static extern bool DestroyWindow(IntPtr window);
[StructLayout(LayoutKind.Sequential)] public struct Message { public IntPtr Window; public uint Kind; public IntPtr W, L; public uint Time; public int X, Y; }
[DllImport("user32.dll")] static extern bool PeekMessageW(out Message m, IntPtr window, uint from, uint to, uint remove);
[DllImport("user32.dll")] static extern IntPtr DispatchMessageW(ref Message m);

// Runs a command line on the new desktop `name`, waits for it and gives its exit code.
public static int Run(string name, string line) {
    int code = -1; Exception failed = null;
    // A thread that already has a window cannot go to another desktop.
    var thread = new System.Threading.Thread(() => { try { code = RunHere(name, line); } catch (Exception e) { failed = e; } });
    thread.Start(); thread.Join();
    if (failed != null) throw failed;
    return code;
}

static int RunHere(string name, string line) {
    IntPtr desktop = CreateDesktopW(name, IntPtr.Zero, IntPtr.Zero, 0, 0x10000000, IntPtr.Zero);
    if (desktop == IntPtr.Zero) throw new System.ComponentModel.Win32Exception();
    IntPtr cover = IntPtr.Zero;
    try {
        // Windows tells no position of the pointer on a desktop that is not in use. Vein then takes it to be at 0,0, and
        // ends with a trap in `window_corner` if its window lies there, as a maximized one does. So a window of one pixel
        // covers that place.
        if (!SetThreadDesktop(desktop)) throw new System.ComponentModel.Win32Exception();
        // WS_EX_TOPMOST and WS_EX_NOACTIVATE; WS_POPUP and WS_VISIBLE
        cover = CreateWindowExW(0x08000008, "BUTTON", "", 0x90000000, 0, 0, 1, 1, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero);
        if (cover == IntPtr.Zero) throw new System.ComponentModel.Win32Exception();
        var how = new Startup { Desktop = "winsta0\\" + name }; how.Size = Marshal.SizeOf(how);
        Started started; int code;
        // CREATE_NO_WINDOW
        if (!CreateProcessW(null, new System.Text.StringBuilder(line), IntPtr.Zero, IntPtr.Zero, false, 0x08000000, IntPtr.Zero, null, ref how, out started)) throw new System.ComponentModel.Win32Exception();
        Message m;
        while (WaitForSingleObject(started.Process, 20) != 0) while (PeekMessageW(out m, IntPtr.Zero, 0, 0, 1)) DispatchMessageW(ref m);
        GetExitCodeProcess(started.Process, out code);
        CloseHandle(started.Thread); CloseHandle(started.Process);
        return code;
    } finally { if (cover != IntPtr.Zero) DestroyWindow(cover); CloseDesktop(desktop); }
}
'@
$out = [IO.Path]::GetTempFileName()
try {
    $words = @($Script) + $Rest | Where-Object { $_ } | ForEach-Object { "`"$_`"" }
    $code = [VeinDesktop.Win]::Run("vein-$PID", "cmd.exe /d /s /c `"powershell.exe -NoProfile -ExecutionPolicy Bypass -File $words > `"$out`" 2>&1`"")
    Get-Content $out
} finally { Remove-Item $out -ErrorAction SilentlyContinue }
exit $code
