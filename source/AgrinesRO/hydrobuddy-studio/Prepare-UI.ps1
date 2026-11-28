$ErrorActionPreference='Stop'
$ui=Join-Path $PSScriptRoot 'assets/ui'
$font=Join-Path $ui 'fonts'
$tools=Join-Path $ui 'tools'
New-Item -ItemType Directory -Force $font,$tools | Out-Null
$root='https://raw.githubusercontent.com/rastikerdar/vazirmatn/v33.003'
foreach ($weight in @('Regular','Bold')) {
  $name="Vazirmatn-$weight.ttf"
  if (!(Test-Path (Join-Path $font $name))) { Invoke-WebRequest "$root/fonts/ttf/$name" -OutFile (Join-Path $font $name) }
}
if (!(Test-Path (Join-Path $font 'OFL.txt'))) { Invoke-WebRequest "$root/OFL.txt" -OutFile (Join-Path $font 'OFL.txt') }
$temp=Join-Path ([System.IO.Path]::GetTempPath()) 'agrinest-ui-build-tools'
New-Item -ItemType Directory -Force $temp | Out-Null
if (!(Test-Path (Join-Path $temp 'node_modules/@resvg/resvg-js'))) {
  & npm.cmd install --prefix $temp --no-audit --no-fund --save-exact '@resvg/resvg-js@2.6.2'
  if ($LASTEXITCODE -ne 0) {throw 'SVG renderer install failed'}
}
$env:AGRINEST_RESVG=Join-Path $temp 'node_modules/@resvg/resvg-js'
& node (Join-Path $PSScriptRoot 'render-ui.cjs')
if ($LASTEXITCODE -ne 0) {throw 'SVG rendering failed'}
& python -c 'import PIL'
if ($LASTEXITCODE -ne 0) { & python -m pip install 'Pillow==11.3.0'; if ($LASTEXITCODE -ne 0) {throw 'Pillow install failed'} }
& python (Join-Path $PSScriptRoot 'prepare-ui-photos.py')
if ($LASTEXITCODE -ne 0) {throw 'WebP conversion failed'}
if (!(Test-Path (Join-Path $tools 'dwebp.exe'))) {
  $archive=Join-Path $temp 'libwebp.zip'
  Invoke-WebRequest 'https://storage.googleapis.com/downloads.webmproject.org/releases/webp/libwebp-1.5.0-windows-x64.zip' -OutFile $archive
  Expand-Archive -LiteralPath $archive -DestinationPath (Join-Path $temp 'webp') -Force
  $decoder=Get-ChildItem (Join-Path $temp 'webp') -Filter dwebp.exe -Recurse | Select-Object -First 1
  if (!$decoder) {throw 'WebP decoder missing'}
  Copy-Item $decoder.FullName (Join-Path $tools 'dwebp.exe')
  Get-ChildItem (Join-Path $temp 'webp') -Recurse -File | Where-Object {$_.Name -in @('COPYING','PATENTS')} | ForEach-Object { Copy-Item $_.FullName (Join-Path $tools $_.Name) -Force }
}
Write-Host 'PASS: official SVG logo, vector icons, WebP images, Vazirmatn font assets prepared.'
