# Install both actual Chronos models from the already downloaded official release.
param([string]$Archive)
$ErrorActionPreference = 'Stop'
$science = Join-Path $PSScriptRoot 'science-tools'
if (!$Archive) {
    $name = 'Agrinestro-Climate-Sources.zip'
    $candidates = @(
        (Join-Path $PSScriptRoot $name),
        (Join-Path $science $name),
        (Join-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) $name),
        (Join-Path $HOME "Downloads/$name")
    ) | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -Unique
    if (!$candidates) { throw 'Local release ZIP not found. Pass -Archive with its exact path.' }
    $Archive = @($candidates)[0]
}
$Archive = (Resolve-Path -LiteralPath $Archive).Path
if ((Get-Item -LiteralPath $Archive).Length -ne 687167833 -or
    (Get-FileHash -LiteralPath $Archive -Algorithm SHA256).Hash.ToLowerInvariant() -ne '4cd5b11795ed47dbafcd7725868d83feaa1a2b6d23d7014591dd2d6fa343f497') {
    throw 'Release ZIP integrity check failed; no installation attempted.'
}
& py -3.11 -c 'import sys; assert sys.version_info[:2] == (3,11)'
if ($LASTEXITCODE -ne 0) { throw 'Install Python 3.11 first.' }
$centralEnv = Join-Path $science '.venv'
& py -3.11 -m venv $centralEnv
if ($LASTEXITCODE -ne 0) { throw 'Central Python environment setup failed.' }
$python = Join-Path $centralEnv 'Scripts/python.exe'
& $python -m pip install -r (Join-Path $science 'requirements-api.in')
if ($LASTEXITCODE -ne 0) { throw 'Central API dependency installation failed.' }
$stage = Join-Path ([System.IO.Path]::GetTempPath()) ('agrinesro-climate-' + [guid]::NewGuid().ToString())
try {
    # The verified extractor installs the two model directories, creates the
    # isolated Chronos venv, and exercises real forecasts and holdout via API.
    & $python (Join-Path $science 'climate_release_acceptance.py') $Archive $stage chronos
    if ($LASTEXITCODE -ne 0) { throw 'Chronos installation or numerical API acceptance failed.' }
    Write-Host 'Both Chronos models passed real forecast and holdout API tests.'
} finally {
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
}
