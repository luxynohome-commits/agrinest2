# Repairs old Agriness desktop/Start Menu shortcut icons after a successful reinstall.
$ErrorActionPreference = 'Stop'
$program = Join-Path $env:LOCALAPPDATA 'Agriness-Nutrient-Studio\agriness_nutrient_studio.exe'
if (-not (Test-Path $program -PathType Leaf)) { throw "Install the new EXE first: $program" }
$shell = New-Object -ComObject WScript.Shell
$desktop = [Environment]::GetFolderPath('Desktop')
$start = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Agriness Nutrient Studio'
New-Item -ItemType Directory -Path $start -Force | Out-Null
foreach ($file in @((Join-Path $desktop 'Agriness Nutrient Studio.lnk'), (Join-Path $start 'Agriness Nutrient Studio.lnk'))) {
    $link = $shell.CreateShortcut($file)
    $link.TargetPath = $program
    $link.WorkingDirectory = Split-Path -Parent $program
    $link.IconLocation = "$program,0"
    $link.Description = 'Agriness Nutrient Studio'
    $link.Save()
    Write-Host "Updated shortcut: $file"
}
Write-Host 'If Explorer shows an old icon, refresh the desktop or sign out and back in.'
