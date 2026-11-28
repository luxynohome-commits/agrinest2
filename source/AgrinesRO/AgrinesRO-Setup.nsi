Unicode true
Name "AgrinesRO"
OutFile "${OUTFILE}"
InstallDir "$LOCALAPPDATA\AgrinesRO"
RequestExecutionLevel user
Page directory
Page instfiles
UninstPage uninstConfirm
UninstPage instfiles
Section
  SetOutPath "$INSTDIR"
  File /r "${STAGE}\*"
  CreateDirectory "$SMPROGRAMS\AgrinesRO"
  CreateShortcut "$SMPROGRAMS\AgrinesRO\AgrinesRO.lnk" "$INSTDIR\source\AgrinesRO\science-tools\AgrinesRO.exe"
  CreateShortcut "$DESKTOP\AgrinesRO.lnk" "$INSTDIR\source\AgrinesRO\science-tools\AgrinesRO.exe"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortcut "$SMPROGRAMS\AgrinesRO\Uninstall.lnk" "$INSTDIR\Uninstall.exe"
SectionEnd
Section "Uninstall"
  Delete "$DESKTOP\AgrinesRO.lnk"
  Delete "$SMPROGRAMS\AgrinesRO\AgrinesRO.lnk"
  Delete "$SMPROGRAMS\AgrinesRO\Uninstall.lnk"
  RMDir "$SMPROGRAMS\AgrinesRO"
  RMDir /r "$INSTDIR\source"
  RMDir /r "$INSTDIR\preserved-banks"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
SectionEnd
