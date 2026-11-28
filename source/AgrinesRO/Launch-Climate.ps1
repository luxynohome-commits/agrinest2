$ErrorActionPreference = 'Stop'
$python = Join-Path $PSScriptRoot 'science-tools\.venv\Scripts\python.exe'
if (!(Test-Path $python)) { throw 'Run Setup-Science.ps1 first.' }
& $python (Join-Path $PSScriptRoot 'science-tools\climate_desktop.py')
exit $LASTEXITCODE
