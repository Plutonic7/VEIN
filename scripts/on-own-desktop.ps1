# Runs one of the scripts that open Vein's window on a desktop of its own, which nobody sees: the window never comes in
# front of what the user does, and what they type never gets into the test. Passes on each line that the script prints as
# it comes, also through a pipe or into a variable, and ends with its exit code.
#
# When the script has ended, takes longer than -Minutes, or this one is stopped, everything that it started ends too.
#
#   scripts\on-own-desktop.ps1 scripts\window-smoke.ps1 -Vein vein.exe -App vein-app.exe
# With -OwnClipboard it is in a window station of its own too, which has another clipboard than the one of the user.
param([Parameter(Mandatory, Position = 0)][string]$Script, [int]$Minutes = 10, [switch]$OwnClipboard, [Parameter(ValueFromRemainingArguments)][string[]]$Rest)
$ErrorActionPreference = 'Stop'
$Script = (Resolve-Path $Script).ProviderPath
Add-Type -Namespace VeinDesktop -Name Win -MemberDefinition @'
[StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] public struct Startup {
    public int Size; public string Reserved, Desktop, Title; public int X, Y, XSize, YSize, XChars, YChars, Fill, Flags;
    public short Show, Reserved2; public IntPtr Reserved3, Input, Output, Error;
}
[StructLayout(LayoutKind.Sequential)] public struct Started { public IntPtr Process, Thread; public int ProcessId, ThreadId; }
[StructLayout(LayoutKind.Sequential)] public struct Limits {
    public long ProcessTime, JobTime; public uint Flags; public UIntPtr Least, Most; public uint Processes; public UIntPtr Affinity; public uint Priority, Scheduling;
    public ulong Io1, Io2, Io3, Io4, Io5, Io6; public UIntPtr ProcessMemory, JobMemory, PeakProcess, PeakJob;
}
[DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateDesktopW(string name, IntPtr device, IntPtr mode, uint flags, uint access, IntPtr security);
[DllImport("user32.dll")] static extern bool CloseDesktop(IntPtr desktop);
[DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateWindowStationW(string name, uint flags, uint access, IntPtr security);
[DllImport("user32.dll", SetLastError = true)] static extern bool SetProcessWindowStation(IntPtr station);
[DllImport("user32.dll")] static extern IntPtr GetProcessWindowStation();
[DllImport("user32.dll")] static extern bool CloseWindowStation(IntPtr station);
[DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool GetUserObjectInformationW(IntPtr what, int which, System.Text.StringBuilder into, int size, out int needed);

// The name of a window station.
static string NameOf(IntPtr station) {
    var name = new System.Text.StringBuilder(256); int needed;
    if (!GetUserObjectInformationW(station, 2, name, 512, out needed)) throw new System.ComponentModel.Win32Exception();
    return name.ToString();
}
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool CreateProcessW(string app, System.Text.StringBuilder line, IntPtr a, IntPtr b, bool inherit, uint flags, IntPtr env, string dir, ref Startup how, out Started started);
[DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr CreateJobObjectW(IntPtr security, string name);
[DllImport("kernel32.dll", SetLastError = true)] static extern bool SetInformationJobObject(IntPtr job, int kind, ref Limits limits, int size);
[DllImport("kernel32.dll", SetLastError = true)] static extern bool AssignProcessToJobObject(IntPtr job, IntPtr process);
[DllImport("kernel32.dll")] static extern bool TerminateProcess(IntPtr process, uint code);
[DllImport("kernel32.dll")] static extern uint ResumeThread(IntPtr thread);
[DllImport("kernel32.dll")] static extern uint WaitForSingleObject(IntPtr handle, uint ms);
[DllImport("kernel32.dll")] static extern bool GetExitCodeProcess(IntPtr process, out int code);
[DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr handle);

// The exit code of the last one that has run.
public static int Code;

// Runs a command line in folder `dir` on the new desktop `name`, for at most so many minutes, and gives the lines that it
// prints.
public static System.Collections.Generic.IEnumerable<string> Run(string name, string line, string dir, int minutes, bool apart) {
    IntPtr desktop = IntPtr.Zero, job = IntPtr.Zero, station = IntPtr.Zero, before = GetProcessWindowStation();
    System.Threading.Thread waits = null;
    bool ended = false; int code = 1;
    Code = 1;
    var pipe = new System.IO.Pipes.AnonymousPipeServerStream(System.IO.Pipes.PipeDirection.In, System.IO.HandleInheritability.Inheritable);
    try {
        if (apart) {
            station = CreateWindowStationW(null, 0, 0x10000000, IntPtr.Zero);
            if (station == IntPtr.Zero || !SetProcessWindowStation(station)) throw new System.ComponentModel.Win32Exception();
        }
        string where = NameOf(GetProcessWindowStation());
        desktop = CreateDesktopW(name, IntPtr.Zero, IntPtr.Zero, 0, 0x10000000, IntPtr.Zero);
        if (desktop == IntPtr.Zero) throw new System.ComponentModel.Win32Exception();
        // JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE. Windows closes the job also when this process is stopped.
        var limits = new Limits { Flags = 0x2000 };
        job = CreateJobObjectW(IntPtr.Zero, null);
        if (job == IntPtr.Zero || !SetInformationJobObject(job, 9, ref limits, Marshal.SizeOf(limits))) throw new System.ComponentModel.Win32Exception();
        IntPtr output = pipe.ClientSafePipeHandle.DangerousGetHandle();
        // STARTF_USESTDHANDLES
        var how = new Startup { Desktop = where + "\\" + name, Flags = 0x100, Output = output, Error = output }; how.Size = Marshal.SizeOf(how);
        Started started;
        // CREATE_NO_WINDOW and CREATE_SUSPENDED, so that nothing is started before it is in the job
        if (!CreateProcessW(null, new System.Text.StringBuilder(line), IntPtr.Zero, IntPtr.Zero, true, 0x08000004, IntPtr.Zero, dir, ref how, out started)) throw new System.ComponentModel.Win32Exception();
        pipe.DisposeLocalCopyOfClientHandle();
        if (!AssignProcessToJobObject(job, started.Process)) { var e = new System.ComponentModel.Win32Exception(); TerminateProcess(started.Process, 1); throw e; }
        waits = new System.Threading.Thread(() => {
            ended = WaitForSingleObject(started.Process, (uint)minutes * 60000) == 0;
            GetExitCodeProcess(started.Process, out code);
            CloseHandle(started.Thread); CloseHandle(started.Process);
            // What still runs holds the pipe open.
            Close(ref job);
        });
        waits.Start();
        ResumeThread(started.Thread);
        // A new console writes in the code page that Windows has for them.
        var reader = new System.IO.StreamReader(pipe, System.Text.Encoding.GetEncoding(System.Globalization.CultureInfo.CurrentCulture.TextInfo.OEMCodePage)); string row;
        while ((row = reader.ReadLine()) != null) yield return row;
        waits.Join();
        if (!ended) yield return "FAILED: stopped after " + minutes + " minutes"; else Code = code;
    } finally {
        // Also when nobody wants the next line.
        Close(ref job);
        if (waits != null) waits.Join();
        if (desktop != IntPtr.Zero) CloseDesktop(desktop);
        if (station != IntPtr.Zero) { SetProcessWindowStation(before); CloseWindowStation(station); }
        pipe.Dispose();
    }
}
static void Close(ref IntPtr handle) { IntPtr old = System.Threading.Interlocked.Exchange(ref handle, IntPtr.Zero); if (old != IntPtr.Zero) CloseHandle(old); }
'@
$words = @($Script) + $Rest | Where-Object { $_ } | ForEach-Object { "`"$_`"" }
[VeinDesktop.Win]::Run("vein-$PID", "powershell.exe -NoProfile -ExecutionPolicy Bypass -File $words", $PWD.ProviderPath, $Minutes, $OwnClipboard)
exit [VeinDesktop.Win]::Code
