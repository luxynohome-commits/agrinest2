Unicode true
!include "MUI2.nsh"
!include "x64.nsh"

Name "Agrinest Nutrient Studio"
OutFile "Agrinest-Nutrient-Studio-Setup.exe"
InstallDir "$LOCALAPPDATA\Agriness-Nutrient-Studio"
InstallDirRegKey HKCU "Software\Agriness-Nutrient-Studio" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma

!define MUI_ABORTWARNING
!define MUI_ICON "agriness_nutrient_studio.ico"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Farsi"

Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_ICONSTOP "این نسخه به ویندوز ۶۴ بیتی نیاز دارد."
    Abort
  ${EndIf}
FunctionEnd

Section "Agrinest Nutrient Studio"
  SetShellVarContext current
  SetOutPath "$INSTDIR"
  ; Stage the new EXE first. Never silently skip a locked program.
  ; Existing user DBF files are protected by SetOverwrite off below.
  ClearErrors
  File /oname=agriness_nutrient_studio.new.exe "agriness_nutrient_studio.exe"
  IfErrors ans_stage_failed
  IfFileExists "$INSTDIR\agriness_nutrient_studio.exe" 0 ans_commit_new
  ClearErrors
  Delete "$INSTDIR\agriness_nutrient_studio.exe"
  IfErrors ans_program_locked
  Goto ans_commit_new
ans_program_locked:
  Delete "$INSTDIR\agriness_nutrient_studio.new.exe"
  MessageBox MB_OK|MB_ICONSTOP "The previous Agriness application is still running or protected. Close the old app, check antivirus quarantine, then start the installer again. No update was installed."
  Abort
ans_commit_new:
  ClearErrors
  Rename "$INSTDIR\agriness_nutrient_studio.new.exe" "$INSTDIR\agriness_nutrient_studio.exe"
  IfErrors ans_stage_failed
  Goto ans_stage_complete
ans_stage_failed:
  MessageBox MB_OK|MB_ICONSTOP "Agriness application executable could not be installed. Setup will stop instead of reporting a false success."
  Abort
ans_stage_complete:
  File /oname=Agriness-Nutrient.ico "agriness_nutrient_studio.ico"
  ; Legal notices are a separate document; not loaded by the EXE.
  SetOutPath "$INSTDIR\Legal"
  File "AGRINEST-LEGAL-FILE.txt"
  SetOutPath "$INSTDIR"
  ; Remove legacy duplicated notices only after placing the new legal file.
  Delete "$INSTDIR\COPYING-GPL-2.txt"
  Delete "$INSTDIR\THIRD-PARTY-NOTICES.txt"
  File "lcl-fa.po"
  SetOutPath "$INSTDIR\assets"
  File "assets\agrinest-logo-official.png"
  File "assets\hydroponic_background.jpg"
  SetOutPath "$INSTDIR\assets\ui"
  File /r "assets\ui\*.*"
  SetOutPath "$INSTDIR\assets"
  ; Nine owner-reviewed Persian help illustrations. Copies into EXE help path.
  SetOutPath "$INSTDIR\assets\guide\fa"
  File "assets\guide\fa\H*.webp"
  SetOutPath "$INSTDIR"
  SetOutPath "$INSTDIR\locales"
  File "locales\en_captions.txt"
  File "locales\materials_fa.txt"
  SetOutPath "$INSTDIR"

  SetOverwrite off
  File "formulations_win.dbf"
  File "substances_win.dbf"
  File "substances_used_win.dbf"
  File "waterquality_win.dbf"
  File "tissue_analysis_win.dbf"
  SetOverwrite on

  ; Remove old shortcut entries pointing to obsolete ICO resources.
  Delete "$DESKTOP\Agriness Nutrient Studio.lnk"
  Delete "$SMPROGRAMS\Agriness Nutrient Studio\Agriness Nutrient Studio.lnk"
  Delete "$DESKTOP\Agrinest Nutrient Studio.lnk"
  Delete "$SMPROGRAMS\Agrinest Nutrient Studio\Agrinest Nutrient Studio.lnk"
  CreateDirectory "$SMPROGRAMS\Agrinest Nutrient Studio"
  CreateShortCut "$SMPROGRAMS\Agrinest Nutrient Studio\Agrinest Nutrient Studio.lnk" "$INSTDIR\agriness_nutrient_studio.exe" "" "$INSTDIR\agriness_nutrient_studio.exe" 0
  CreateShortCut "$SMPROGRAMS\Agrinest Nutrient Studio\Uninstall.lnk" "$INSTDIR\Uninstall.exe"
  CreateShortCut "$DESKTOP\Agrinest Nutrient Studio.lnk" "$INSTDIR\agriness_nutrient_studio.exe" "" "$INSTDIR\agriness_nutrient_studio.exe" 0
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  WriteRegStr HKCU "Software\Agriness-Nutrient-Studio" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Agriness-Nutrient-Studio" "DisplayName" "Agrinest Nutrient Studio"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Agriness-Nutrient-Studio" "UninstallString" '$\"$INSTDIR\Uninstall.exe$\"'
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Agriness-Nutrient-Studio" "NoModify" 1
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Agriness-Nutrient-Studio" "NoRepair" 1
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  Delete "$DESKTOP\Agrinest Nutrient Studio.lnk"
  Delete "$SMPROGRAMS\Agrinest Nutrient Studio\Agrinest Nutrient Studio.lnk"
  Delete "$SMPROGRAMS\Agrinest Nutrient Studio\Uninstall.lnk"
  RMDir "$SMPROGRAMS\Agrinest Nutrient Studio"
  Delete "$INSTDIR\agriness_nutrient_studio.exe"
  Delete "$INSTDIR\Agriness-Nutrient.ico"
  Delete "$INSTDIR\Legal\AGRINEST-LEGAL-FILE.txt"
  RMDir "$INSTDIR\Legal"
  ; Remove legal files left by earlier installer versions.
  Delete "$INSTDIR\COPYING-GPL-2.txt"
  Delete "$INSTDIR\THIRD-PARTY-NOTICES.txt"
  Delete "$INSTDIR\assets\agrinest-logo-official.png"
  Delete "$INSTDIR\assets\hydroponic_background.jpg"
  RMDir /r "$INSTDIR\assets\ui"
  Delete "$INSTDIR\assets\guide\fa\H1.jpg"
  Delete "$INSTDIR\assets\guide\fa\H2.jpg"
  Delete "$INSTDIR\assets\guide\fa\H3.jpg"
  Delete "$INSTDIR\assets\guide\fa\H4.jpg"
  Delete "$INSTDIR\assets\guide\fa\H5.jpg"
  Delete "$INSTDIR\assets\guide\fa\H6.jpg"
  Delete "$INSTDIR\assets\guide\fa\H7.jpg"
  Delete "$INSTDIR\assets\guide\fa\H8.jpg"
  Delete "$INSTDIR\assets\guide\fa\H9.jpg"
  Delete "$INSTDIR\assets\guide\fa\H*.webp"
  RMDir "$INSTDIR\assets\guide\fa"
  RMDir "$INSTDIR\assets\guide"
  RMDir "$INSTDIR\assets"
  Delete "$INSTDIR\lcl-fa.po"
  Delete "$INSTDIR\locales\en_captions.txt"
  Delete "$INSTDIR\locales\materials_fa.txt"
  RMDir "$INSTDIR\locales"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "Software\Agriness-Nutrient-Studio"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\Agriness-Nutrient-Studio"
SectionEnd
