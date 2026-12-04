param([int]$Owner, [string]$Marker)
$ErrorActionPreference = 'Stop'
$end = (Get-Date).AddMinutes(4)
while ((Test-Path -LiteralPath $Marker) -and (Get-Process -Id $Owner -ErrorAction SilentlyContinue) -and (Get-Date) -lt $end) {
    Start-Sleep -Seconds 2
}
if (Test-Path -LiteralPath $Marker) {
    & (Join-Path $PSScriptRoot 'Restore.ps1')
}

