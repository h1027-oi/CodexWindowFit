. (Join-Path $PSScriptRoot 'Bench.ps1')
$local = Join-Path $PSScriptRoot 'local'
$existing = @(Get-Process | Where-Object { $_.ProcessName -eq 'ChatGPT Classic' -or $_.Path -like '*\OpenAI.ChatGPT-Desktop_*\*' })
if ($existing.Count) { throw 'The standalone ChatGPT app is already in use.' }
$control = Get-Client
if ($control.ToInt64() -ne (Import-Clixml (Join-Path $local 'original.xml')).Handle) {throw 'Original window has changed.'}
$program = (Resolve-Path (Join-Path $PSScriptRoot '../dist/CodexWindowFit.exe')).Path
$tray=$null
$p=$null
try {
    $newId=[DisplayLab]::Launch('OpenAI.ChatGPT-Desktop_2p2nqsd0c76g0!ChatGPT','')
    $p=Get-Process -Id $newId
    if ($p.Path -notlike '*\OpenAI.ChatGPT-Desktop_*\*') { $p=$null; throw 'Unexpected package.' }
    for($i=0;$i -lt 40;$i++){
        Start-Sleep -Milliseconds 300
        $p.Refresh()
        if ($p.MainWindowHandle -ne 0) {break}
    }
    $h=$p.MainWindowHandle
    if ($h -eq 0) {throw 'Standalone app did not create a window.'}
    Start-Sleep -Seconds 2
    $p.Refresh(); $h=$p.MainWindowHandle
    $original=[DisplayLab]::Placement($h)
    [uint32]$id=0
    $g=Get-Geometry $h
    $label = $p.MainWindowTitle
    if ($label -notin @('ChatGPT','Codex','ChatGPT Classic','ChatGPT Desktop','ChatGPT - OpenAI','OpenAI ChatGPT','')) { $label = '[other title]' }
    Write-Output "Standalone main window label: [$label]."
    $line="class=$([WindowFit.Windows]::ClassName($h)) captionOK=$([WindowFit.Windows]::MainCaption($h)) style=$([WindowFit.Windows]::Style($h,-16).ToString('X8')) ext=$([WindowFit.Windows]::Style($h,-20).ToString('X8')) target=$($g.Target)"
    $line | Tee-Object -FilePath (Join-Path $local 'classic.txt')
    if (!$g.Target) {throw 'Standalone window not recognized.'}
    [void][WindowFit.Windows]::SetWindowPos($h,[IntPtr]::Zero,287,1080,1280,880,0x4014)
    Start-Sleep -Milliseconds 600
    (Get-Geometry $h | ConvertTo-Json -Compress) | Tee-Object -Append -FilePath (Join-Path $local 'classic.txt')
    if (Get-Process CodexWindowFit -ErrorAction SilentlyContinue) {throw 'Existing tray detected.'}
    $tray=Start-Process -WindowStyle Hidden -FilePath $program -PassThru
    Start-Sleep -Milliseconds 3000
    (Get-Geometry $h | ConvertTo-Json -Compress) | Tee-Object -Append -FilePath (Join-Path $local 'classic.txt')
} finally {
    if ($tray -and !$tray.HasExited) { $tray.Kill(); $tray.WaitForExit() }
    if ($p -and !$p.HasExited) {
        if ($original) {[void][DisplayLab]::SetWindowPlacement($h,$original)}
        [void]$p.CloseMainWindow()
        if (!$p.WaitForExit(3500)) {$p.Kill();$p.WaitForExit()}
    }
    & (Join-Path $PSScriptRoot 'Restore.ps1')
}

