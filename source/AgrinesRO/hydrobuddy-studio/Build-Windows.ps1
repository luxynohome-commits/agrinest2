param(
    [string]$Lazarus = '',
    [string]$Makensis = ''
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Find-Tool([string]$Given, [string[]]$Candidates, [string]$CommandName) {
    if ($Given) {
        if (Test-Path -LiteralPath $Given -PathType Leaf) {
            return (Resolve-Path -LiteralPath $Given).Path
        }
        throw "Specified tool not found: $Given"
    }
    foreach ($path in $Candidates) {
        if ($path -and (Test-Path -LiteralPath $path -PathType Leaf)) { return $path }
    }
    $c = Get-Command $CommandName -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    throw "Required program '$CommandName' not found. Install Lazarus/FPC and NSIS, or pass the full -Lazarus / -Makensis paths."
}

$lazCandidates = @(
 'C:\lazarus\lazbuild.exe',
 'C:\Program Files\Lazarus\lazbuild.exe',
 'C:\Program Files (x86)\Lazarus\lazbuild.exe'
)
$nsisCandidates = @(
 "${env:ProgramFiles(x86)}\NSIS\makensis.exe",
 "$env:ProgramFiles\NSIS\makensis.exe",
 'C:\Program Files (x86)\NSIS\makensis.exe'
)
$Lazarus = Find-Tool $Lazarus $lazCandidates 'lazbuild.exe'
$Makensis = Find-Tool $Makensis $nsisCandidates 'makensis.exe'
Write-Host "Lazarus: $Lazarus"
Write-Host "NSIS: $Makensis"

Push-Location -LiteralPath $PSScriptRoot
try {
    $exe = Join-Path $PSScriptRoot 'agriness_nutrient_studio.exe'
    $installer = Join-Path $PSScriptRoot 'Agrinest-Nutrient-Studio-Setup.exe'
    if (!(Test-Path 'agriness_nutrient_studio.ico')) { throw 'ICO missing' }
    if (!(Test-Path 'agriness_nutrient_studio.res')) { throw 'Windows icon resource missing' }
    if (Test-Path $installer) { Remove-Item -LiteralPath $installer -Force }
    if (Test-Path $exe) { Remove-Item -LiteralPath $exe -Force }
    & (Join-Path $PSScriptRoot 'Prepare-UI.ps1')
    & $Lazarus '--build-all' '--os=win64' '--cpu=x86_64' '--ws=win32' 'agriness_nutrient_studio.lpi'
    if ($LASTEXITCODE -ne 0) { throw "Lazarus failed: $LASTEXITCODE" }
    if (!(Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'New EXE not generated' }
    if ((Get-Item -LiteralPath $exe).Length -lt 100000) { throw 'EXE unexpectedly small' }
    try {
        Add-Type -AssemblyName System.Drawing -ErrorAction Stop
        $loadedIcon = [System.Drawing.Icon]::ExtractAssociatedIcon($exe)
        if ($null -eq $loadedIcon) { throw 'Executable icon cannot be extracted' }
        $loadedIcon.Dispose()
        Write-Host 'Embedded EXE icon: loadable' -ForegroundColor Green
    } catch {
        throw "Icon extraction failed: $($_.Exception.Message)"
    }
    & $Makensis '/WX' 'Agriness-Nutrient-Studio.nsi'
    if ($LASTEXITCODE -ne 0) { throw "NSIS failed: $LASTEXITCODE" }
    if (!(Test-Path -LiteralPath $installer -PathType Leaf)) { throw 'New installer not generated' }
    if ((Get-Item -LiteralPath $installer).Length -lt 100000) { throw 'Installer unexpectedly small' }
    Write-Host 'New complete installer generated:' -ForegroundColor Green
    Write-Host $installer
    Get-FileHash -Algorithm SHA256 -LiteralPath $exe, $installer | Format-Table -AutoSize
} finally {
    Pop-Location
}
