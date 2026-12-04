. (Join-Path $PSScriptRoot 'Bench.ps1')
$h = Get-Client
$local = Join-Path $PSScriptRoot 'local'
if ($h.ToInt64() -ne (Import-Clixml (Join-Path $local 'original.xml')).Handle -or (Get-Process CodexWindowFit -ErrorAction SilentlyContinue)) { throw 'Test setup changed.' }
$binary = (Resolve-Path (Join-Path $PSScriptRoot '../dist/CodexWindowFit.exe')).Path
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class MoveLoop {
    [DllImport("user32")] public static extern bool PostMessage(IntPtr h,uint message,IntPtr w,IntPtr l);
}
'@
$tray=$null
try {
    [void][DisplayLab]::SetForegroundWindow($h)
    [void][MoveLoop]::PostMessage($h,0x112,[IntPtr]0xf010,[IntPtr]::Zero)
    Start-Sleep -Milliseconds 350
    $busyBefore = [WindowFit.Windows]::Busy($h)
    $rectBefore=(Get-Geometry $h).Rect
    $tray=Start-Process -WindowStyle Hidden -FilePath $binary -PassThru
    Start-Sleep -Milliseconds 2800
    $during=(Get-Geometry $h).Rect
    $busyDuring=[WindowFit.Windows]::Busy($h)
    [void][MoveLoop]::PostMessage($h,0x100,[IntPtr]27,[IntPtr]::Zero)
    [void][MoveLoop]::PostMessage($h,0x1f,[IntPtr]::Zero,[IntPtr]::Zero)
    Start-Sleep -Milliseconds 3600
    $fit=Get-Geometry $h
    $tray.Refresh()
    $startCpu=$tray.TotalProcessorTime.TotalMilliseconds
    $startWS=$tray.WorkingSet64
    $startFg=[DisplayLab]::GetForegroundWindow()
    $last = $fit.Rect
    $samples=0; $changes=0; $focusChanges=0
    $rect=New-Object WindowFit.Rect
    $watch=[Diagnostics.Stopwatch]::StartNew()
    while ($watch.ElapsedMilliseconds -lt 45000) {
        if (![WindowFit.Windows]::GetWindowRect($h,[ref]$rect)) { throw 'Lost target.' }
        if ($rect.ToString() -ne $last) { $changes++; $last=$rect.ToString() }
        if ([DisplayLab]::GetForegroundWindow() -ne $startFg) { $focusChanges++ }
        $samples++
        Start-Sleep -Milliseconds 33
    }
    $tray.Refresh()
    [pscustomobject]@{
        MoveLoopAtStart=$busyBefore; MoveLoopDuringPoll=$busyDuring; Before=$rectBefore; DuringMove=$during
        AfterMove=$fit.Rect; Work=$fit.Work; Seconds=$watch.Elapsed.TotalSeconds; Samples=$samples; GeometryChanges=$changes
        SamplesWithOtherFocus=$focusChanges; CpuMilliseconds=($tray.TotalProcessorTime.TotalMilliseconds-$startCpu)
        WorkingSetStartBytes=$startWS; WorkingSetEndBytes=$tray.WorkingSet64; PrivateBytes=$tray.PrivateMemorySize64
    } | ConvertTo-Json | Tee-Object -FilePath (Join-Path $local 'stability.json')
} finally {
    if ([WindowFit.Windows]::Busy($h)) { [void][MoveLoop]::PostMessage($h,0x1f,[IntPtr]::Zero,[IntPtr]::Zero) }
    if ($tray -and !$tray.HasExited) { $tray.Kill(); $tray.WaitForExit() }
    & (Join-Path $PSScriptRoot 'Restore.ps1')
}

