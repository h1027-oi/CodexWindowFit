$ErrorActionPreference = 'Stop'
if (!('WindowFit.Windows' -as [type])) { Add-Type -Path (Join-Path $PSScriptRoot '../src/Windows.cs') }
if (!('DisplayLab' -as [type])) { Add-Type -Path (Join-Path $PSScriptRoot 'DisplayLab.cs') }
Add-Type -AssemblyName System.Windows.Forms
[void][WindowFit.Windows]::SetThreadDpiAwarenessContext([IntPtr](-4))
function Get-Client {
    $found = @(Get-Process -Name ChatGPT,Codex -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 })
    if ($found.Count -ne 1) { throw "Expected one Codex window. Found $($found.Count)." }
    $found[0].MainWindowHandle
}
function Get-Geometry([IntPtr]$h) {
    $m = [WindowFit.Windows]::MonitorFromWindow($h,2)
    $r = New-Object WindowFit.Rect
    $mi = New-Object WindowFit.Windows+MonitorInfo
    if (![WindowFit.Windows]::Monitor($m,[ref]$mi) -or ![WindowFit.Windows]::GetWindowRect($h,[ref]$r)) { throw 'Window unavailable.' }
    [uint32]$id = 0
    [pscustomobject]@{ Monitor=[System.Windows.Forms.Screen]::FromHandle($h).DeviceName; Work=$mi.Work.ToString(); Rect=$r.ToString(); DPI=[WindowFit.Windows]::GetDpiForWindow($h); Maximized=[WindowFit.Windows]::IsZoomed($h); Minimized=[WindowFit.Windows]::IsIconic($h); Target=[WindowFit.Windows]::Target($h,[ref]$id); Foreground=[DisplayLab]::GetForegroundWindow().ToInt64() }
}

