# Sample what the monitor actually displays during one maximize-to-normal transition.
. (Join-Path $PSScriptRoot 'Bench.ps1')
Add-Type -AssemblyName System.Drawing
$h=Get-Client
$local=Join-Path $PSScriptRoot 'local'
if ($h.ToInt64() -ne (Import-Clixml (Join-Path $local 'original.xml')).Handle -or (Get-Process CodexWindowFit -ErrorAction SilentlyContinue)) { throw 'Test setup changed.' }
$program=(Resolve-Path (Join-Path $PSScriptRoot '../dist/CodexWindowFit.exe')).Path
$screen=[Windows.Forms.Screen]::FromHandle($h).Bounds
$bmp=[Drawing.Bitmap]::new($screen.Width,190)
$g=[Drawing.Graphics]::FromImage($bmp)
# Keep a contact sheet of bottom strips including composer controls and shell taskbar.
$sheet=[Drawing.Bitmap]::new(4*320,12*48)
$sheetG=[Drawing.Graphics]::FromImage($sheet)
$map=New-Object Collections.Generic.List[string]
$tray=$null
try {
    [void][WindowFit.Windows]::ShowWindowAsync($h,3)
    Start-Sleep -Milliseconds 650
    $watch=[Diagnostics.Stopwatch]::StartNew()
    for ($i=0;$i -lt 48;$i++) {
        if ($i -eq 5) { $tray=Start-Process -WindowStyle Hidden -FilePath $program -PassThru }
        $g.CopyFromScreen($screen.Left,$screen.Bottom-190,0,0,$bmp.Size)
        $sheetG.DrawImage($bmp,[int](320*($i%4)),[int](48*[Math]::Floor($i/4)),320,48)
        $map.Add("$i $($watch.ElapsedMilliseconds) $((Get-Geometry $h).Rect)")
        Start-Sleep -Milliseconds 65
    }
    $sheet.Save((Join-Path $local 'transition.png'),[Drawing.Imaging.ImageFormat]::Png)
    $map | Set-Content (Join-Path $local 'transition.txt')
    $another=Start-Process -WindowStyle Hidden -FilePath $program -PassThru
    if (!$another.WaitForExit(2000) -or $tray.HasExited) { throw 'Single-instance check failed.' }
    'Second launch exited while first instance stayed active.'
} finally {
    $g.Dispose(); $bmp.Dispose(); $sheetG.Dispose(); $sheet.Dispose()
    if ($tray -and !$tray.HasExited) { $tray.Kill(); $tray.WaitForExit() }
    & (Join-Path $PSScriptRoot 'Restore.ps1')
}

