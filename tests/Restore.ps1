param([string]$State = (Join-Path $PSScriptRoot 'local/original.xml'))
. (Join-Path $PSScriptRoot 'Bench.ps1')
$saved = Import-Clixml -LiteralPath $State
foreach ($d in $saved.Displays) {
    $current = [DisplayLab]::Snapshot() | Where-Object Device -eq $d.Device
    if (!$current) { Write-Warning "Disconnected: $($d.Device)"; continue }
    $old = [byte[]]$d.OriginalMode
    if ([DisplayLab]::Read($current.OriginalMode,172) -ne [DisplayLab]::Read($old,172) -or
        [DisplayLab]::Read($current.OriginalMode,176) -ne [DisplayLab]::Read($old,176)) {
        [DisplayLab]::ApplyMode($d.Device,$old)
        Start-Sleep -Milliseconds 750
    }
    if ($d.CanScale -and $current.Scale -ne $d.Scale) { [DisplayLab]::SetScale($current.Source,$d.Scale) }
}
Start-Sleep -Milliseconds 800
$h = [IntPtr]::new([long]$saved.Handle)
if ((Get-Client) -eq $h) {
    [void][DisplayLab]::SetWindowPlacement($h,[byte[]]$saved.Placement)
    if ($saved.Foreground -eq $saved.Handle) { [void][DisplayLab]::SetForegroundWindow($h) }
    Get-Geometry $h
}

