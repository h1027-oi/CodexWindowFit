# Record process ownership of every foreground sample during a real background repair.
. (Join-Path $PSScriptRoot 'Bench.ps1')
$local=Join-Path $PSScriptRoot 'local'
$h=Get-Client
if ($h.ToInt64() -ne (Import-Clixml (Join-Path $local 'original.xml')).Handle -or (Get-Process CodexWindowFit -ErrorAction SilentlyContinue)) { throw 'Test setup changed.' }
$form=New-Object Windows.Forms.Form
$form.Text='Window Fit focus test'
$form.StartPosition='Manual'
$form.SetBounds(80,100,320,140)
$tray=$null
try {
    [void][WindowFit.Windows]::ShowWindowAsync($h,3)
    Start-Sleep -Milliseconds 500
    $form.Show()
    $form.Activate()
    [void][DisplayLab]::SetForegroundWindow($form.Handle)
    [Windows.Forms.Application]::DoEvents()
    Start-Sleep -Milliseconds 300
    $baseline=[DisplayLab]::GetForegroundWindow()
    if ($baseline -eq $h -or $baseline -eq [IntPtr]::Zero) {throw 'No other foreground window for this check.'}
    [uint32]$initialPid=0
    [void][WindowFit.Windows]::GetWindowThreadProcessId($baseline,[ref]$initialPid)
    $before = Get-Geometry $h
    $tray=Start-Process -WindowStyle Hidden -FilePath (Resolve-Path (Join-Path $PSScriptRoot '../dist/CodexWindowFit.exe')).Path -PassThru
    $count=0; $ours=0; $fixture=0; $others=@{}
    $watch=[Diagnostics.Stopwatch]::StartNew()
    while($watch.ElapsedMilliseconds -lt 15000) {
        [Windows.Forms.Application]::DoEvents()
        $fg=[DisplayLab]::GetForegroundWindow()
        [uint32]$ownerId=0
        [void][WindowFit.Windows]::GetWindowThreadProcessId($fg,[ref]$ownerId)
        $count++
        if ($ownerId -eq $tray.Id) { $ours++ }
        elseif ($fg -eq $baseline) { $fixture++ }
        else { $others[[string]$ownerId]++ }
        Start-Sleep -Milliseconds 30
    }
    $after=Get-Geometry $h
    [pscustomobject]@{Samples=$count;TrayForeground=$ours;OriginalForegroundSamples=$fixture;OriginalOwner=(Get-Process -Id $initialPid).ProcessName;OtherOwners=$others;Before=$before;After=$after} |
        ConvertTo-Json -Depth 4 | Tee-Object -FilePath (Join-Path $local 'focus.json')
    if ($tray.HasExited -or $ours -or $before.Rect -eq $before.Work -or !$before.Maximized -or $after.Rect -ne $after.Work -or $after.Maximized) { throw 'Background repair check failed.' }
} finally {
    if ($tray -and !$tray.HasExited) { $tray.Kill(); $tray.WaitForExit() }
    $form.Dispose()
    & (Join-Path $PSScriptRoot 'Restore.ps1')
}

