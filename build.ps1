$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    $compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
    [void](New-Item -ItemType Directory -Force -Path dist)
    & $compiler /nologo /target:winexe /platform:anycpu /optimize+ /warnaserror+ /win32manifest:src\app.manifest /win32icon:src\Fit.ico /out:dist\CodexWindowFit.exe /reference:System.Windows.Forms.dll /reference:System.Drawing.dll src\Tray.cs src\Windows.cs
    if ($LASTEXITCODE) { throw "C# compiler exited with $LASTEXITCODE." }
} finally { Pop-Location }

