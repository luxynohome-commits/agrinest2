# Install actual climate backends into the canonical AgrinesRO installation.
# Accept the individual owner ZIPs; the aggregate extracted-source archive is not a nested ZIP bundle.
param(
    [string]$Archive,
    [string]$GreenLightArchive,
    [string]$ChronosArchive,
    [string]$ChronosWeights,
    [string]$Wheelhouse,
    [switch]$IncludeChronos,
    [switch]$SkipGreenLight,
    [switch]$IncludeChronosLegacy,
    [switch]$IncludeGreenLightPlus,
    [string]$GreenLightPlusArchive,
    [string]$GreenLightPlusWeather
)
$ErrorActionPreference = 'Stop'
$scienceDir = Join-Path $PSScriptRoot 'science-tools'
if (!(Get-Command py -ErrorAction SilentlyContinue)) { throw 'Python launcher with Python 3.11 is required.' }
& py -3.11 -c 'import sys; assert sys.version_info[:2] == (3, 11)'
if ($LASTEXITCODE -ne 0) { throw 'Python 3.11 is required.' }
if ($Archive -and ($GreenLightArchive -or $ChronosArchive)) {
    throw 'Choose individual source archives OR the legacy nested archive, not both.'
}
if ($SkipGreenLight -and (!$IncludeChronos -or $GreenLightArchive)) { throw 'SkipGreenLight requires IncludeChronos and no GreenLightArchive.' }
if (!$SkipGreenLight -and !$Archive -and !$GreenLightArchive) { throw 'Provide GreenLight-Gym2.zip using -GreenLightArchive.' }
if ($IncludeChronos) {
    if (!$Archive -and !$ChronosArchive) { throw 'Provide chronos-forecasting.zip using -ChronosArchive.' }
    if (!$ChronosWeights) { throw 'Provide Chronos-2-Official-Weights.zip using -ChronosWeights.' }
    if (!$Wheelhouse) { $Wheelhouse = Join-Path $scienceDir 'wheelhouse' }
    if (!(Test-Path -LiteralPath $Wheelhouse -PathType Container)) {
        throw 'Chronos requires a compatible Python 3.11 Windows x64 wheelhouse with all dependencies.'
    }
    $ChronosWeights = (Resolve-Path -LiteralPath $ChronosWeights).Path
    $Wheelhouse = (Resolve-Path -LiteralPath $Wheelhouse).Path
} elseif ($ChronosArchive -or $ChronosWeights -or $Wheelhouse) {
    throw 'Use -IncludeChronos to install the Chronos backend.'
}
if ($IncludeChronosLegacy -and !$IncludeChronos) { throw 'IncludeChronosLegacy requires IncludeChronos.' }
if ($IncludeGreenLightPlus) {
    # Validate these inputs in the independent GreenLightPlus stage, not before other engines.
}
$failures = [System.Collections.Generic.List[string]]::new()
$stage = Join-Path ([System.IO.Path]::GetTempPath()) ([System.Guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $stage | Out-Null
try {
    if ($Archive) {
        $archivePath = (Resolve-Path -LiteralPath $Archive).Path
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [System.IO.Compression.ZipFile]::OpenRead($archivePath)
        try {
            $names = @()
            if (!$SkipGreenLight) { $names += 'GreenLight-Gym2.zip' }
            if ($IncludeChronos) { $names += 'chronos-forecasting.zip' }
            foreach ($name in $names) {
                $matches = @($zip.Entries | Where-Object { $_.FullName -eq $name })
                if ($matches.Count -ne 1) {
                    throw "Missing nested archive $name. For the owner library use the individual archive parameters."
                }
                [System.IO.Compression.ZipFileExtensions]::ExtractToFile($matches[0], (Join-Path $stage $name))
            }
        } finally { $zip.Dispose() }
        if (!$SkipGreenLight) { $GreenLightArchive = Join-Path $stage 'GreenLight-Gym2.zip' }
        if ($IncludeChronos) { $ChronosArchive = Join-Path $stage 'chronos-forecasting.zip' }
    }
    if (!$SkipGreenLight) { $GreenLightArchive = (Resolve-Path -LiteralPath $GreenLightArchive).Path }
    if ($IncludeChronos) { $ChronosArchive = (Resolve-Path -LiteralPath $ChronosArchive).Path }
    if (!$SkipGreenLight) {
        try {
        & py -3.11 (Join-Path $scienceDir 'greenlight_runner.py') --install $GreenLightArchive
        if ($LASTEXITCODE -ne 0) { throw 'GreenLight install or numerical smoke test failed.' }
        Write-Host 'GreenLight numerical smoke test passed (research tomato model).'
        } catch { $failures.Add('GreenLight-Gym2: '+$_.Exception.Message) }
    }
    if ($IncludeChronos) {
        try {
        & py -3.11 (Join-Path $scienceDir 'chronos_runner.py') --install $ChronosArchive --weights $ChronosWeights --wheelhouse $Wheelhouse
        if ($LASTEXITCODE -ne 0) { throw 'Chronos source, model weights or dependencies failed validation.' }
        # Synthetic software regression only, not measured greenhouse data or field validation.
        $smoke = Join-Path $stage 'chronos-smoke.json'
        $history = @(0..23 | ForEach-Object {
            @{ timestamp = ([DateTimeOffset]'2024-01-01T00:00:00Z').AddHours($_).ToString('o'); value = 22.0 + ($_ % 6) * 0.5 }
        })
        @{ history = $history; series = 'temperature'; unit = 'degC'; prediction_length = 2 } |
            ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $smoke -Encoding UTF8
        $python = Join-Path $scienceDir '.chronos-venv\Scripts\python.exe'
        $output = & $python (Join-Path $scienceDir 'chronos_runner.py') --forecast $smoke
        if ($LASTEXITCODE -ne 0) { throw 'Chronos real model inference failed.' }
        $report = ($output -join [Environment]::NewLine) | ConvertFrom-Json
        if ($report.backend -ne 'Chronos-2' -or @($report.predictions).Count -ne 2 -or $report.field_use_approved -ne $false) {
            throw 'Unexpected Chronos regression output.'
        }
        Write-Host 'Chronos-2 verified weights and numerical inference passed on synthetic software regression; no field validation.'
        $corePython = Join-Path $scienceDir '.venv\Scripts\python.exe'
        if (Test-Path -LiteralPath $corePython -PathType Leaf) {
            & $corePython (Join-Path $scienceDir 'climate_forecast_regression.py')
            if ($LASTEXITCODE -ne 0) { throw 'Integrated sensor forecast regression failed.' }
        } else {
            throw 'Central science environment missing. Run Setup-Science.ps1; integrated sensor test is mandatory.'
        }
        } catch { $failures.Add('Chronos-2: '+$_.Exception.Message) }
        if ($IncludeChronosLegacy) {
            try {
                $python = Join-Path $scienceDir '.chronos-venv\Scripts\python.exe'
                & $python (Join-Path $scienceDir 'chronos_runner.py') --download-legacy
                if ($LASTEXITCODE -ne 0) { throw 'Official T5 weights unavailable or failed integrity check.' }
                $corePython = Join-Path $scienceDir '.venv\Scripts\python.exe'
                if (!(Test-Path -LiteralPath $corePython -PathType Leaf)) { throw 'Central science environment missing.' }
                & $corePython (Join-Path $scienceDir 'climate_forecast_regression.py') --backend Chronos-T5
                if ($LASTEXITCODE -ne 0) { throw 'Chronos T5 actual integrated inference failed.' }
                Write-Host 'Chronos T5 integrated numerical regression passed; no field approval.'
            } catch { $failures.Add('Chronos-T5: '+$_.Exception.Message) }
        }
    }
    if ($IncludeGreenLightPlus) {
        try {
            if (!$GreenLightPlusArchive -or !$GreenLightPlusWeather) { throw 'Provide official GreenLightPlus-2.5-py3-none-any.whl and an existing EPW weather file.' }
            $GreenLightPlusArchive = (Resolve-Path -LiteralPath $GreenLightPlusArchive).Path
            $GreenLightPlusWeather = (Resolve-Path -LiteralPath $GreenLightPlusWeather).Path
            & py -3.10 -c 'import sys; assert sys.version_info[:2] == (3, 10)'
            if ($LASTEXITCODE -ne 0) { throw 'Python 3.10 is required for GreenLightPlus OpenStudio.' }
            & py -3.10 (Join-Path $scienceDir 'greenlightplus_runner.py') --install $GreenLightPlusArchive
            if ($LASTEXITCODE -ne 0) { throw 'GreenLightPlus installation failed.' }
            $request = Get-Content -Raw -LiteralPath (Join-Path $scienceDir 'examples/greenlightplus-research-example.json') | ConvertFrom-Json
            $request.epw_path = $GreenLightPlusWeather
            $sample = Join-Path $stage 'greenlightplus-smoke.json'
            $request | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $sample -Encoding UTF8
            $python = Join-Path $scienceDir '.greenlightplus-venv\Scripts\python.exe'
            $raw = & $python (Join-Path $scienceDir 'greenlightplus_runner.py') --simulate $sample
            if ($LASTEXITCODE -ne 0) { throw 'GreenLightPlus actual simulation failed.' }
            $report = ($raw -join [Environment]::NewLine) | ConvertFrom-Json
            if ($report.backend -ne 'GreenLightPlus 2.5' -or $report.days -ne 1 -or $report.field_use_approved -ne $false) { throw 'Unexpected GreenLightPlus output.' }
            Write-Host 'GreenLightPlus numerical simulation passed; research tomato model, no field approval.'
        } catch { $failures.Add('GreenLightPlus: '+$_.Exception.Message) }
    }
    if ($failures.Count -gt 0) { throw ($failures -join [Environment]::NewLine) }
} finally {
    Remove-Item -LiteralPath $stage -Recurse -Force
}
