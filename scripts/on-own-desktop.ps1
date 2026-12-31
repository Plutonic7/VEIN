# Runs one of the scripts that open Vein's window on a desktop of its own, which nobody sees: the window never comes in
# front of what the user does, and what they type never gets into the test. Prints what the script prints once it has
# ended, and ends with its exit code.
#
#   scripts\on-own-desktop.ps1 scripts\window-smoke.ps1 -Vein vein.exe -App vein-app.exe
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

// Runs a command line on the new desktop `name`, waits for it and gives its exit code.
public static int Run(string name, string line) {
    IntPtr desktop = CreateDesktopW(name, IntPtr.Zero, IntPtr.Zero, 0, 0x10000000, IntPtr.Zero);
    if (desktop == IntPtr.Zero) throw new System.ComponentModel.Win32Exception();
    try {
        var how = new Startup { Desktop = "winsta0\\" + name }; how.Size = Marshal.SizeOf(how);
        Started started; int code;
        // CREATE_NO_WINDOW
        if (!CreateProcessW(null, new System.Text.StringBuilder(line), IntPtr.Zero, IntPtr.Zero, false, 0x08000000, IntPtr.Zero, null, ref how, out started)) throw new System.ComponentModel.Win32Exception();
        WaitForSingleObject(started.Process, 0xFFFFFFFF);
        GetExitCodeProcess(started.Process, out code);
        CloseHandle(started.Thread); CloseHandle(started.Process);
        return code;
    } finally { CloseDesktop(desktop); }
}
'@
$out = [IO.Path]::GetTempFileName()
try {
    $words = @($Script) + $Rest | Where-Object { $_ } | ForEach-Object { "`"$_`"" }
    $code = [VeinDesktop.Win]::Run("vein-$PID", "cmd.exe /d /s /c `"powershell.exe -NoProfile -ExecutionPolicy Bypass -File $words > `"$out`" 2>&1`"")
    Get-Content $out
} finally { Remove-Item $out -ErrorAction SilentlyContinue }
exit $code
