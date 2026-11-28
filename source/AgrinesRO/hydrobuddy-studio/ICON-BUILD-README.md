# Agriness Nutrient Studio — complete source (Windows icon and bilingual preview)

This package contains the **complete project source**, not just a patch. It is based on the preceding Agriness bilingual source preview.

## Changes in this bundle
- Replaced the old beaker icon with a green/cyan agriculture-nutrition icon (`agriness_nutrient_studio.ico`).
- Replaced the prebuilt **Windows resource** (`agriness_nutrient_studio.res`) icon assets with the new ICO images so that the executable and taskbar icon can share the same artwork.
- Included the 512px `agriness_icon_master.png` artwork for future updates.
- Corrected NSIS desktop and Start Menu shortcuts to take their icon from the installed executable, not from a separate fragile ICO link.
- Replaced existing desktop/start-menu shortcuts during installation.
- Added `Repair-Shortcuts.ps1` to reconstruct stale shortcuts on an installed Windows machine.
- Kept the existing Pascal computation units and DBF databases unchanged in this icon update. The preceding bilingual changes are included as supplied by the last source preview.

## How to build
1. On Windows 11 (64-bit), install Lazarus with Free Pascal and NSIS.
2. Extract this ZIP completely, then open PowerShell **in the extracted project directory**.
3. Run: `powershell -NoProfile -ExecutionPolicy Bypass -File .\Build-Windows.ps1`
4. When successful, the directory will contain `agriness_nutrient_studio.exe` and `Agriness-Nutrient-Studio-Setup.exe`.
5. Install the new EXE using the installer; run `Repair-Shortcuts.ps1` if Windows still shows a stale shortcut icon.

## Verification status
- Source archive complete; ICO sizes 16, 24, 32, 48, 64, 128, 256 verified.
- Embedded RT_ICON/RT_GROUP_ICON resources updated and cross-checked byte-for-byte with the ICO.
- Installer shortcut locations were statically checked.
- No Lazarus/FPC/NSIS toolchain was available in the assistant's Debian runtime; **the new EXE and installer have not been compiled or run here**.
- A Windows SmartScreen/reputation warning is not fixed by a new icon; Authenticode signing and reputation are separate topics.
