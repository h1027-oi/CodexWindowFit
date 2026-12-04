. (Join-Path $PSScriptRoot 'Bench.ps1')
$local = Join-Path $PSScriptRoot 'local'
if (Test-Path (Join-Path $local 'matrix-running')) { throw 'Display test already in progress.' }
[void](New-Item -ItemType Directory -Force -Path $local)
$h = Get-Client
[pscustomobject]@{
    Displays = [DisplayLab]::Snapshot()
    Placement = [DisplayLab]::Placement($h)
    Handle = $h.ToInt64()
    Foreground = [DisplayLab]::GetForegroundWindow().ToInt64()
} | Export-Clixml -LiteralPath (Join-Path $local 'original.xml')
Get-Geometry $h

