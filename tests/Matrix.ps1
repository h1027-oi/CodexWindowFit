param([int[]]$Rows = @(0,1,2,3,4,5,6))
. (Join-Path $PSScriptRoot 'Bench.ps1')
Add-Type -AssemblyName System.Drawing
$local = Join-Path $PSScriptRoot 'local'
$state = Join-Path $local 'original.xml'
if (!(Test-Path -LiteralPath $state)) { throw 'Save original display settings first.' }
$saved = Import-Clixml -LiteralPath $state
$h = Get-Client
if ($h.ToInt64() -ne $saved.Handle) { throw 'The original client window has changed.' }
$program = (Resolve-Path (Join-Path $PSScriptRoot '../dist/CodexWindowFit.exe')).Path
if (Get-Process CodexWindowFit -ErrorAction SilentlyContinue) { throw 'Exit the existing tray instance before testing.' }
$script:tray = $null
function Start-Fit {
    $script:tray = Start-Process -WindowStyle Hidden -FilePath $program -PassThru
    Start-Sleep -Milliseconds 3800
    if ($script:tray.HasExited) { throw 'Tray exited unexpectedly.' }
}
function Stop-Fit {
    if ($script:tray -and !$script:tray.HasExited) { $script:tray.Kill(); $script:tray.WaitForExit() }
    $script:tray = $null
}
function Record($stage) {
    $g = Get-Geometry $h
    $row = [ordered]@{Case=$tag;Stage=$stage;Time=(Get-Date).ToString('o')}
    foreach($p in $g.PSObject.Properties){$row[$p.Name]=$p.Value}
    [pscustomobject]$row | Export-Csv -NoTypeInformation -Append -LiteralPath (Join-Path $local 'matrix.csv')
    "$tag $stage $($g.DPI) $($g.Rect) max=$($g.Maximized) fg=$($g.Foreground)"
}
function Capture($stage) {
    $s = [Windows.Forms.Screen]::FromHandle($h).Bounds
    $height = [Math]::Min($s.Height, [int]([WindowFit.Windows]::GetDpiForWindow($h)*2.6))
    $bmp = New-Object Drawing.Bitmap $s.Width,$height
    $g = [Drawing.Graphics]::FromImage($bmp)
    try {
        $g.CopyFromScreen($s.Left,$s.Bottom-$height,0,0,$bmp.Size)
        $bmp.Save((Join-Path $local "$tag-$stage.png"),[Drawing.Imaging.ImageFormat]::Png)
    } finally { $g.Dispose(); $bmp.Dispose() }
}
# The first two rows exercise the accessibility report on a negative-origin monitor.
$cases = @(@('DISPLAY1',1920,1080,150),@('DISPLAY1',1920,1080,175),@('DISPLAY1',1920,1080,100),@('DISPLAY1',1920,1080,125),@('DISPLAY3',1280,768,100),@('DISPLAY3',1280,800,100),@('DISPLAY3',1280,960,100))
$marker = Join-Path $local 'matrix-running'
[IO.File]::WriteAllText($marker,'Display test active')
$guard = Join-Path $PSScriptRoot 'Guard.ps1'
Start-Process -WindowStyle Hidden -FilePath (Get-Process -Id $PID).Path -ArgumentList "-NoProfile -File `"$guard`" -Owner $PID -Marker `"$marker`""
try {
    foreach ($index in $Rows) {
        $device,$width,$height,$percent = $cases[$index]
        $tag = "$($width)x$($height)-$percent"
        $d = [DisplayLab]::Snapshot() | Where-Object Device -like "*\$device"
        if (!$d) { throw "Test monitor $device unavailable." }
        if ([DisplayLab]::Read($d.OriginalMode,172) -ne $width -or [DisplayLab]::Read($d.OriginalMode,176) -ne $height) {
            [DisplayLab]::Resolution($d.Device,$width,$height)
        }
        $relative = [int](($percent-100)/25) + $d.MinScale
        if ($relative -ne $d.Scale) {
            if (!$d.CanScale -or $relative -lt $d.MinScale -or $relative -gt $d.MaxScale) { throw 'Scale unavailable.' }
            [DisplayLab]::SetScale($d.Source,$relative)
        }
        Start-Sleep -Milliseconds 1400
        $screen = [Windows.Forms.Screen]::AllScreens | Where-Object DeviceName -eq $d.Device
        $work = $screen.WorkingArea
        if ([WindowFit.Windows]::IsZoomed($h)) { [void][WindowFit.Windows]::ShowWindowAsync($h,4); Start-Sleep -Milliseconds 450 }
        [void][DisplayLab]::SetForegroundWindow($h)
        # First move across DPI boundaries, then measure a normal resize at the new DPI.
        [void][WindowFit.Windows]::SetWindowPos($h,[IntPtr]::Zero,$work.Left,$work.Top,$work.Width,$work.Height,0x4014)
        Start-Sleep -Milliseconds 700
        Record 'normal-before'
        if ([WindowFit.Windows]::GetDpiForWindow($h) -ne (96*$percent/100)) { throw 'Window did not take requested DPI.' }
        [void][WindowFit.Windows]::SetWindowPos($h,[IntPtr]::Zero,$work.Left,$work.Top,$work.Width,$work.Height,0x4014)
        Start-Sleep -Milliseconds 700
        Record 'ordinary-resize'
        Start-Fit
        Record 'normal-tray'
        Stop-Fit
        [void][WindowFit.Windows]::ShowWindowAsync($h,3)
        Start-Sleep -Milliseconds 900
        Record 'max-before'
        Capture 'before'
        Start-Fit
        Record 'max-tray'
        Capture 'after'
        if ($index -in 0,1) {
            # Points inside controls identified in the physical-screen bottom strips.
            $points = if ($index -eq 0) { @(50,40,650,165,1480,72) } else { @(59,48,650,170,1570,83) }
            $routing = [ordered]@{}
            for ($j=0; $j -lt 3; $j++) {
                $name = @('Profile','Composer','Model')[$j]
                $routing[$name] = [DisplayLab]::WindowAt($work.Left+$points[2*$j],$work.Bottom-$points[2*$j+1]) -eq $h
            }
            $routing['TaskbarClass'] = [WindowFit.Windows]::ClassName([DisplayLab]::WindowAt($work.Left+25,$screen.Bounds.Bottom-10))
            "$tag $($routing | ConvertTo-Json -Compress)" | Tee-Object -Append -FilePath (Join-Path $local 'hit-tests.txt')
        }
        Stop-Fit
    }
} finally {
    Stop-Fit
    & (Join-Path $PSScriptRoot 'Restore.ps1') -State $state
    Remove-Item -LiteralPath $marker
}

