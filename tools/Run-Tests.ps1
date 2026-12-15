<#
.SYNOPSIS
Run MABR's no-hardware verifications in a MATLAB on a desktop that is never shown.

.DESCRIPTION
Starts MATLAB (bin\matlab.exe -wait, -batch) with its own preferences folder, runs
tests\run_all_verifications or the named verify_* scripts, writes a log, and exits with MATLAB's code:
0 every verification passed, 1 one failed, 3 a dialog waits for a person, 124 killed at the timeout.

MATLAB runs on a Win32 desktop made for the run (CreateDesktop; its children inherit it), so the windows
the verifications open never come over yours and never take the focus. -Visible runs it on your desktop,
to watch. Nobody can answer a dialog on the hidden desktop: a native dialog (class #32770) that a MATLAB
process of the run shows for -DialogSec seconds stops the run with an ACTION NEEDED block and exit 3.

.PARAMETER Tests
Names of verify_* scripts (default: the whole suite, which takes a long time).
.PARAMETER Visible
Use your desktop.
.PARAMETER TimeoutMin
Minutes after which MATLAB is killed (exit 124). Default 60.
.PARAMETER DialogSec
Seconds a native dialog may wait before the run is stopped. Default 30.
.PARAMETER PrefDir
MATLAB_PREFDIR of the run (default %LOCALAPPDATA%\MABR\test_prefdir): never your own preferences.
.PARAMETER MatlabRoot
MATLAB folder (default: the newest under C:\Program Files\MATLAB).

.EXAMPLE
tools\Run-Tests.ps1 verify_lab_database verify_offline_app
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)] [string[]] $Tests = @(),
    [switch] $Visible,
    [int] $TimeoutMin = 60,
    [int] $DialogSec = 30,
    [string] $PrefDir = '',
    [string] $MatlabRoot = ''
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
if (-not $MatlabRoot) {
    $MatlabRoot = (Get-ChildItem 'C:\Program Files\MATLAB' -Directory | Sort-Object Name -Descending | Select-Object -First 1).FullName
}
$exe = Join-Path $MatlabRoot 'bin\matlab.exe'
if (-not $PrefDir) { $PrefDir = Join-Path $env:LOCALAPPDATA 'MABR\test_prefdir' }
New-Item -ItemType Directory -Force $PrefDir | Out-Null
New-Item -ItemType Directory -Force (Join-Path $env:LOCALAPPDATA 'MABR') | Out-Null
$log = Join-Path $env:LOCALAPPDATA ('MABR\test_' + (Get-Date -Format 'yyMMddTHHmmss') + '.log')
$env:MATLAB_PREFDIR = $PrefDir

$repoM = $repo -replace "'", "''"
if ($Tests.Count -eq 0) {
    $body = "R = run_all_verifications(); exit(~all([R.Passed]));"
} else {
    $calls = ($Tests | ForEach-Object { "$_();" }) -join ' '
    $body = "try, $calls catch me, disp(getReport(me,'basic')); exit(1); end; exit(0);"
}
# The tests find MABR on the path MABR.m builds; the same folders, without opening the app:
$setup = Join-Path $PrefDir 'mabr_test_setup.m'
@"
rootDir = '$repoM';
p = cellstr(split(string(genpath(rootDir)),pathsep));
nonCode = ~cellfun(@isempty,regexp(p,'[\\/](\.git\w*|\.error_logs|\.runtime_data|docs|plans|documentation|templates|CarasLabDB-client)([\\/]|$)','once'));
subTests = contains(p,[filesep 'external' filesep]) & ~cellfun(@isempty,regexp(p,'[\\/]tests([\\/]|`$)','once'));
addpath(strjoin(p(~cellfun(@isempty,p) & ~nonCode & ~subTests),pathsep));
cd(fullfile(rootDir,'tests'));
"@ | Set-Content -Encoding UTF8 $setup
$cmd = "run('$($setup -replace "'", "''")'); $body"

$source = @'
using System;
using System.Runtime.InteropServices;
using System.Text;
// A process started on a desktop that is never shown; its children inherit it.
public class MabrTestDesktop {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct STARTUPINFO { public int cb; public string lpReserved, lpDesktop, lpTitle;
        public int dwX, dwY, dwXSize, dwYSize, dwXCountChars, dwYCountChars, dwFillAttribute, dwFlags;
        public short wShowWindow, cbReserved2; public IntPtr lpReserved2, hStdInput, hStdOutput, hStdError; }
    [StructLayout(LayoutKind.Sequential)]
    struct PROCESS_INFORMATION { public IntPtr hProcess, hThread; public int dwProcessId, dwThreadId; }
    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern IntPtr CreateDesktop(string name, IntPtr device, IntPtr devmode, int flags, uint access, IntPtr sa);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern bool CreateProcess(string app, StringBuilder cmd, IntPtr pa, IntPtr ta, bool inherit, uint flags,
        IntPtr env, string dir, ref STARTUPINFO si, out PROCESS_INFORMATION pi);
    [DllImport("kernel32.dll")] static extern uint WaitForSingleObject(IntPtr h, uint ms);
    [DllImport("kernel32.dll")] static extern bool GetExitCodeProcess(IntPtr h, out uint code);
    delegate bool EnumProc(IntPtr hwnd, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumDesktopWindows(IntPtr desk, EnumProc fn, IntPtr l);
    [DllImport("user32.dll")] static extern IntPtr GetThreadDesktop(uint id);
    [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    static IntPtr desktop = IntPtr.Zero;
    IntPtr handle;
    public int Id;
    public static MabrTestDesktop Start(string name, string commandLine) {
        if (desktop == IntPtr.Zero) {
            desktop = CreateDesktop(name, IntPtr.Zero, IntPtr.Zero, 0, 0x10000000, IntPtr.Zero);
            if (desktop == IntPtr.Zero) throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
        }
        var si = new STARTUPINFO(); si.cb = Marshal.SizeOf(typeof(STARTUPINFO));
        si.lpDesktop = @"WinSta0\" + name; si.dwFlags = 1; si.wShowWindow = 0;
        PROCESS_INFORMATION pi;
        if (!CreateProcess(null, new StringBuilder(commandLine), IntPtr.Zero, IntPtr.Zero, false, 0x10, IntPtr.Zero, null, ref si, out pi))
            throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
        var p = new MabrTestDesktop(); p.handle = pi.hProcess; p.Id = pi.dwProcessId; return p;
    }
    public bool HasExited { get { return WaitForSingleObject(handle, 0) == 0; } }
    public int ExitCode { get { uint c; GetExitCodeProcess(handle, out c); return unchecked((int)c); } }
    // titles of the visible native dialogs (#32770) of processes PIDS on the hidden desktop or on the user's
    public static string[] Dialogs(int[] pids, bool hidden) {
        var found = new System.Collections.Generic.List<string>();
        IntPtr desk = hidden ? desktop : GetThreadDesktop(GetCurrentThreadId());
        var want = new System.Collections.Generic.HashSet<int>(pids);
        if (desk != IntPtr.Zero) EnumDesktopWindows(desk, (h, l) => {
            uint pid; GetWindowThreadProcessId(h, out pid);
            if (!want.Contains((int)pid) || !IsWindowVisible(h)) return true;
            var cls = new StringBuilder(64); GetClassName(h, cls, 64);
            if (cls.ToString() != "#32770") return true;
            var t = new StringBuilder(256); GetWindowText(h, t, 256); found.Add(t.ToString()); return true; }, IntPtr.Zero);
        return found.ToArray();
    }
}
'@
if (-not ('MabrTestDesktop' -as [type])) { Add-Type -TypeDefinition $source -Language CSharp }

function Get-ProcessTree($rootId) {
    $all = @(Get-CimInstance Win32_Process -Property ProcessId, ParentProcessId -ErrorAction SilentlyContinue)
    $ids = @([int]$rootId); $i = 0
    while ($i -lt $ids.Count) {
        foreach ($p in $all) { if ($p.ParentProcessId -eq $ids[$i] -and $ids -notcontains [int]$p.ProcessId) { $ids += [int]$p.ProcessId } }
        $i++
    }
    return [int[]]$ids
}

$argList = @('-wait', '-nosplash', '-nodesktop', '-logfile', "`"$log`"", '-batch', "`"$cmd`"")
Write-Host "MATLAB: $exe`nlog: $log`nprefs: $PrefDir"
if ($Visible) { $proc = Start-Process -FilePath $exe -ArgumentList $argList -PassThru -WindowStyle Hidden }
else { $proc = [MabrTestDesktop]::Start('mabr_tests', "`"$exe`" " + ($argList -join ' ')) }
$id = $proc.Id
$start = Get-Date; $offset = 0; $seen = @{}; $code = $null
while ($null -eq $code) {
    Start-Sleep -Seconds 2
    if (Test-Path $log) {
        $fs = [IO.File]::Open($log, 'Open', 'Read', 'ReadWrite')
        try {
            if ($fs.Length -gt $offset) {
                [void]$fs.Seek($offset, 'Begin'); $buf = New-Object byte[] ($fs.Length - $offset)
                $offset += $fs.Read($buf, 0, $buf.Length); Write-Host -NoNewline ([Text.Encoding]::UTF8.GetString($buf))
            }
        } finally { $fs.Dispose() }
    }
    if ($proc.HasExited) { $code = $proc.ExitCode; break }
    foreach ($t in [MabrTestDesktop]::Dialogs((Get-ProcessTree $id), -not $Visible)) {
        if (-not $seen.ContainsKey($t)) { $seen[$t] = Get-Date }
        if (((Get-Date) - $seen[$t]).TotalSeconds -ge $DialogSec) {
            Write-Host "`n!! ACTION NEEDED: a verification waits for an answer to the dialog `"$t`". Nobody can answer it on the hidden desktop; fix the test (it must answer its own dialogs) or run it with -Visible." -ForegroundColor Yellow
            Get-ProcessTree $id | ForEach-Object { Stop-Process -Id $_ -Force -ErrorAction SilentlyContinue }
            $code = 3; break
        }
    }
    if ($null -eq $code -and ((Get-Date) - $start).TotalMinutes -gt $TimeoutMin) {
        Write-Host "`nTimed out after $TimeoutMin minutes: stopping the MATLAB this run started." -ForegroundColor Yellow
        Get-ProcessTree $id | ForEach-Object { Stop-Process -Id $_ -Force -ErrorAction SilentlyContinue }
        $code = 124
    }
}
Write-Host "`nExit code $code"
exit $code
