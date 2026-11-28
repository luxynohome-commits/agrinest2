$ErrorActionPreference = 'Stop'
$scienceDir = Join-Path $PSScriptRoot 'science-tools'
$scienceEnv = Join-Path $scienceDir '.venv'
if (Get-Command py -ErrorAction SilentlyContinue) {
    & py -3 -m venv $scienceEnv
} else {
    & python -m venv $scienceEnv
}
if ($LASTEXITCODE -ne 0) { throw 'Python virtual environment creation failed.' }
$sciencePython = Join-Path $scienceEnv 'Scripts\python.exe'
& $sciencePython -m pip install -r (Join-Path $scienceDir 'requirements-api.in')
if ($LASTEXITCODE -ne 0) { throw 'Climate dependencies installation failed.' }
& $sciencePython (Join-Path $scienceDir 'test_climate_independent.py')
if ($LASTEXITCODE -ne 0) { throw 'Climate regression failed.' }
Write-Host 'Independent climate runtime is ready.'
