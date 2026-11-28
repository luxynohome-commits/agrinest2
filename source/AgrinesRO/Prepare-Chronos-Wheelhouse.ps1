# Build/download a compatible Windows x64 wheelhouse on the target Python.
# This is an explicit online dependency preparation step, not model inference.
param(
    [Parameter(Mandatory=$true)][string]$ChronosArchive,
    [Parameter(Mandatory=$true)][string]$Destination
)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$ChronosArchive=(Resolve-Path -LiteralPath $ChronosArchive).Path
if ((Get-FileHash -LiteralPath $ChronosArchive -Algorithm SHA256).Hash.ToLowerInvariant() -ne '4805e2a1509fb9239ac0965a585448fbdd1c7e52a184eecacfde417dbd153502') {
    throw 'Chronos source archive hash mismatch'
}
& py -3.11 -c 'import sys,struct; assert sys.platform=="win32" and struct.calcsize("P")==8 and sys.version_info[:2]==(3,11)'
if ($LASTEXITCODE -ne 0) { throw 'Windows x64 Python 3.11 required' }
if (Test-Path -LiteralPath $Destination) { throw 'Choose an unused dependency output directory to avoid stale wheels' }
New-Item -ItemType Directory -Path $Destination | Out-Null
$Destination=(Resolve-Path -LiteralPath $Destination).Path
# Obtain runtime dependencies and the upstream build backend for offline source installation.
& py -3.11 -m pip wheel --wheel-dir $Destination $ChronosArchive hatchling
if ($LASTEXITCODE -ne 0) { throw 'Dependency resolution or wheel build failed; directory is incomplete' }
# Test the wheelhouse offline in an isolated scratch environment.
$test=Join-Path ([System.IO.Path]::GetTempPath()) ('AgrinesRO-wheelcheck-'+[guid]::NewGuid().ToString('N'))
try {
    & py -3.11 -m venv $test
    if ($LASTEXITCODE -ne 0) { throw 'Cannot create validation environment' }
    $python=Join-Path $test 'Scripts\python.exe'
    & $python -m pip install --no-index --find-links $Destination $ChronosArchive
    if ($LASTEXITCODE -ne 0) { throw 'Offline wheelhouse validation failed' }
    & $python -m pip check
    if ($LASTEXITCODE -ne 0) { throw 'Dependency conflict' }
    & $python -c 'from chronos import Chronos2Pipeline; import torch; print(torch.__version__)'
    if ($LASTEXITCODE -ne 0) { throw 'Chronos import failed' }
    & $python -m pip freeze | Set-Content -LiteralPath (Join-Path $Destination 'installed-dependencies.txt') -Encoding UTF8
    if ($LASTEXITCODE -ne 0) { throw 'Cannot record dependency versions' }
    Get-ChildItem -LiteralPath $Destination -Filter '*.whl' | Sort-Object Name | ForEach-Object {
        ((Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()+'  '+$_.Name)
    } | Set-Content -LiteralPath (Join-Path $Destination 'SHA256SUMS.txt') -Encoding ASCII
    Write-Host 'Offline dependencies validated; model weights and real inference are tested separately by Setup-Climate-Engines.ps1'
} finally {
    Remove-Item -LiteralPath $test -Recurse -Force -ErrorAction SilentlyContinue
}
