# Real, independent Codex process with a fresh Chromium profile. Never close the original client.
param([switch]$HighDpi)
. (Join-Path $PSScriptRoot 'Bench.ps1')
$local = Join-Path $PSScriptRoot 'local'
$saved = Import-Clixml (Join-Path $local 'original.xml')
$control = Get-Process -Name ChatGPT | Where-Object { $_.MainWindowHandle.ToInt64() -eq $saved.Handle }
if (!$control) {throw 'Missing control process.'}
$profile = Join-Path ([IO.Path]::GetTempPath()) ('CodexWindowFit-bench-'+[guid]::NewGuid().ToString('N'))
$program = (Resolve-Path (Join-Path $PSScriptRoot '../dist/CodexWindowFit.exe')).Path
if (Get-Process CodexWindowFit -ErrorAction SilentlyContinue) { throw 'Exit the existing tray instance before testing.' }
$tray = Start-Process -WindowStyle Hidden -FilePath $program -PassThru
function Note($msg) { $msg | Tee-Object -Append -FilePath (Join-Path $local 'restart.txt') }
$privateClient = $null
try {
    $x=287; $y=1080; $width=1280; $height=752
    if ($HighDpi) {
        $d=[DisplayLab]::Snapshot() | Where-Object Device -like '*\DISPLAY1'
        if (!$d.CanScale -or $d.MaxScale -lt $d.MinScale+3) { throw '175% unavailable.' }
        [DisplayLab]::SetScale($d.Source,($d.MinScale+3))
        Start-Sleep -Milliseconds 1200
        $work=([Windows.Forms.Screen]::AllScreens | Where-Object DeviceName -eq $d.Device).WorkingArea
        $x=$work.Left; $y=$work.Top; $width=$work.Width; $height=$work.Height
    }
    for($i=1;$i -le 2;$i++) {
        $launched = [DisplayLab]::Launch('OpenAI.Codex_2p2nqsd0c76g0!App',"--user-data-dir=`"$profile`" --no-first-run")
        if ($launched -eq $control.Id) { throw 'Activation reused the control process. Restart skipped.' }
        $privateClient = Get-Process -Id $launched
        $deadline = (Get-Date).AddSeconds(20)
        do {
            Start-Sleep -Milliseconds 300
            $privateClient.Refresh()
        } while (!$privateClient.HasExited -and $privateClient.MainWindowHandle -eq 0 -and (Get-Date) -lt $deadline)
        if ($privateClient.HasExited -or $privateClient.MainWindowHandle -eq 0) { throw 'A separate targetable Codex instance was not established.' }
        $h=$privateClient.MainWindowHandle
        if ($h.ToInt64() -eq $saved.Handle -or $privateClient.Id -eq $control.Id) { throw 'Control window detected. Aborting test.' }
        [uint32]$id = 0
        for($wait=0; $wait -lt 20 -and ![WindowFit.Windows]::Target($h,[ref]$id); $wait++) {
            Start-Sleep -Milliseconds 350
            $privateClient.Refresh()
            $h=$privateClient.MainWindowHandle
        }
        Note "launch $i pid=$($privateClient.Id) hwnd=$h class=$([WindowFit.Windows]::ClassName($h)) captionOK=$([WindowFit.Windows]::MainCaption($h)) style=$([WindowFit.Windows]::Style($h,-16).ToString('X8')) ext=$([WindowFit.Windows]::Style($h,-20).ToString('X8')) eligible=$([WindowFit.Windows]::Target($h,[ref]$id))"
        if (!$id -or $id -ne $privateClient.Id -or ![WindowFit.Windows]::Target($h,[ref]$id)) { throw 'Independent window does not match supported package identity or main-window shape.' }
        Note ('startup '+(Get-Geometry $h | ConvertTo-Json -Compress))
        [void][WindowFit.Windows]::SetWindowPos($h,[IntPtr]::Zero,$x,$y,$width,$height,0x4014)
        Start-Sleep -Milliseconds 250
        Note (Get-Geometry $h | ConvertTo-Json -Compress)
        Start-Sleep -Milliseconds 3300
        $g = Get-Geometry $h
        Note ($g | ConvertTo-Json -Compress)
        if ($g.Rect -ne $g.Work) { throw 'Independent window did not fit.' }
        if ($HighDpi) {
            if ($g.DPI -ne 168) { throw 'Did not reach 175%.' }
            [void][WindowFit.Windows]::ShowWindowAsync($h,6)
            Start-Sleep -Milliseconds 2000
            if (![WindowFit.Windows]::IsIconic($h)) { throw 'Unexpected unminimize.' }
            [void][WindowFit.Windows]::ShowWindowAsync($h,9)
            Start-Sleep -Milliseconds 3000
            $g=Get-Geometry $h
            Note ('after unminimize '+($g | ConvertTo-Json -Compress))
            if ($g.Rect -ne $g.Work -or $g.DPI -ne 168) { throw 'High-DPI restore did not fit.' }
        }
        [void]$privateClient.CloseMainWindow()
        if (!$privateClient.WaitForExit(4500)) {
            Note 'Closed independent window; exiting its tray-resident test process.'
            $privateClient.Kill()
            $privateClient.WaitForExit()
        }
        $privateClient=$null
    }
} finally {
    if ($privateClient -and !$privateClient.HasExited -and $privateClient.Id -ne $control.Id) {
        # Only terminate the process returned by our isolated-profile launch.
        $privateClient.Kill()
        $privateClient.WaitForExit()
    }
    if (!$tray.HasExited) { $tray.Kill(); $tray.WaitForExit() }
    & (Join-Path $PSScriptRoot 'Restore.ps1')
}

