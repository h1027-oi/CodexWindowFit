# Run in an interactive STA PowerShell on this recorded three-monitor layout.
. (Join-Path $PSScriptRoot 'Bench.ps1')
$local = Join-Path $PSScriptRoot 'local'
$dest = Join-Path $local 'behavior.txt'
$h = Get-Client
if ((Get-Process CodexWindowFit -ErrorAction SilentlyContinue) -or $h.ToInt64() -ne (Import-Clixml (Join-Path $local 'original.xml')).Handle) { throw 'Test setup changed.' }
$binary = (Resolve-Path (Join-Path $PSScriptRoot '../dist/CodexWindowFit.exe')).Path
$asm = [Reflection.Assembly]::LoadFrom($binary)
$type = $asm.GetType('WindowFit.Tray',$true)
$flags = [Reflection.BindingFlags]'Instance,NonPublic'
function Wait-UI([int]$ms) {
    $until = [Diagnostics.Stopwatch]::StartNew()
    do { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 25 } while ($until.ElapsedMilliseconds -lt $ms)
}
function Note([string]$line) { $line | Tee-Object -Append -FilePath $dest }
function Check($label,$ok) {
    Note "$label = $ok"
    if (!$ok) { throw "Failed check: $label" }
}
function Geo($label) {
    $g = Get-Geometry $h
    Note "$label $($g.Monitor) $($g.Rect) work=$($g.Work) dpi=$($g.DPI) max=$($g.Maximized) min=$($g.Minimized) fg=$($g.Foreground)"
}
function Shape($x,$y,$w,$height) {
    [void][WindowFit.Windows]::SetWindowPos($h,[IntPtr]::Zero,$x,$y,$w,$height,0x4014)
    Wait-UI 350
}
function Fits { $g=Get-Geometry $h; $g.Rect -eq $g.Work }
$tray = [Activator]::CreateInstance($type,$true)
$menu = $type.GetField('menu',$flags).GetValue($tray)
$focus = New-Object Windows.Forms.Form
$focus.Text = 'Codex'
$focus.StartPosition = 'Manual'
$focus.SetBounds(70,90,330,180)
try {
    $focus.Show()
    $focus.Activate()
    [void][DisplayLab]::SetForegroundWindow($focus.Handle)
    [uint32]$id = 0
    Check 'unrelated window with matching caption excluded' (![WindowFit.Windows]::Target($focus.Handle,[ref]$id))
    $menu.Items[1].PerformClick()
    Shape 287 1080 1280 752
    Wait-UI 2100
    Geo 'paused'
    Check 'pause holds oversized window' (!(Fits))
    $menu.Items[2].PerformClick()
    Wait-UI 1700
    Check 'Fix now acts while paused' (Fits)
    Shape 287 1080 1280 752
    Wait-UI 1700
    Check 'one-shot remains paused' (!(Fits))
    # Make the client maximized first, then explicitly transfer focus to the fixture.
    [void][WindowFit.Windows]::ShowWindowAsync($h,3)
    Wait-UI 500
    $focus.Activate()
    [void][DisplayLab]::SetForegroundWindow($focus.Handle)
    Wait-UI 400
    Check 'other window has focus before repair' ([DisplayLab]::GetForegroundWindow() -eq $focus.Handle)
    $menu.Items[0].PerformClick()
    Wait-UI 1900
    Geo 'background max repaired'
    Check 'background repair fits' (Fits)
    Check 'background repair preserves foreground' ([DisplayLab]::GetForegroundWindow() -eq $focus.Handle)
    [void][DisplayLab]::SetForegroundWindow($h)
    Wait-UI 3000
    Geo 'after refocus'
    Check 'focus returned to Codex' ([DisplayLab]::GetForegroundWindow() -eq $h)
    Check 'fit after refocus' (Fits)
    [void][WindowFit.Windows]::ShowWindowAsync($h,6)
    Wait-UI 2700
    Geo 'minimized'
    Check 'left minimized through polling' ([WindowFit.Windows]::IsIconic($h))
    [void][WindowFit.Windows]::ShowWindowAsync($h,9)
    Wait-UI 3400
    Geo 'after restore'
    Check 'fit after minimize and restore' (Fits)
    Shape -1860 -200 950 820
    Wait-UI 3700
    $small=(Get-Geometry $h).Rect
    Geo 'small on negative-origin display'
    Wait-UI 2600
    Check 'normal small window stable' ($small -eq (Get-Geometry $h).Rect -and !(Fits))
    Shape 0 0 1920 1200
    Wait-UI 3200
    Geo 'crossed to 125 percent primary'
    Check 'refit on different DPI monitor' ((Fits) -and [WindowFit.Windows]::GetDpiForWindow($h) -eq 120)
    # Explicitly reassert the client's native minimum until the circuit breaker trips.
    $menu.Items[1].PerformClick()
    Shape 287 1080 1280 752
    $menu.Items[0].PerformClick()
    $last = $false
    $repairs = 0
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while ($clock.ElapsedMilliseconds -lt 22000) {
        Wait-UI 100
        if (Fits) {
            $repairs++
            Note "fit observed at $($clock.ElapsedMilliseconds) ms"
            Shape 287 1080 1280 752
        }
    }
    Check 'three repairs then stop' ($repairs -eq 3 -and $type.GetField('stopped',$flags).GetValue($tray))
    $menu.Items[0].PerformClick()
    Wait-UI 1700
    Check 'enable resumes after stop' (Fits)
    $menu.Items[4].PerformClick()
    Check 'exit disposes tray menu' $menu.IsDisposed
} finally {
    $focus.Dispose()
    if (!$menu.IsDisposed) { $tray.ExitThread() }
    & (Join-Path $PSScriptRoot 'Restore.ps1')
}

