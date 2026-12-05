; Instalador do Ikari Tools (NSIS 3.x)
; Instala por usuario em %LOCALAPPDATA%\Programs\IkariTools.
; Gera atalhos, entrada em Aplicativos e recursos e desinstalador.
;
; Compile com tools\Build-Installer.ps1 (ele chama o makensis).

Unicode true

!include "MUI2.nsh"
!include "FileFunc.nsh"

!ifndef APP_ROOT
  !define APP_ROOT ".."
!endif
!ifndef OUT_FILE
  !define OUT_FILE "..\dist\IkariTools-Setup-1.1.0.exe"
!endif

!define APP_NAME "Ikari Tools"
!define APP_DIR "IkariTools"
!define APP_VERSION "1.1.0"
!define APP_PUBLISHER "Juan Munizy"
!define APP_EXE "IkariTools.exe"
!define REG_KEY "Software\IkariTools"
!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\IkariTools"

Name "${APP_NAME}"
OutFile "${OUT_FILE}"
InstallDir "$LOCALAPPDATA\Programs\${APP_DIR}"
InstallDirRegKey HKCU "${REG_KEY}" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
BrandingText "${APP_NAME} ${APP_VERSION}"
ShowInstDetails hide
ShowUninstDetails hide

Function .onInit
  SetShellVarContext current
FunctionEnd

Function un.onInit
  SetShellVarContext current
FunctionEnd

VIProductVersion "1.1.0.0"
VIAddVersionKey /LANG=0 "ProductName" "${APP_NAME}"
VIAddVersionKey /LANG=0 "ProductVersion" "${APP_VERSION}"
VIAddVersionKey /LANG=0 "FileVersion" "1.1.0.0"
VIAddVersionKey /LANG=0 "CompanyName" "${APP_PUBLISHER}"
VIAddVersionKey /LANG=0 "FileDescription" "Instalador do ${APP_NAME}"
VIAddVersionKey /LANG=0 "LegalCopyright" "MIT"

!define MUI_ICON "${APP_ROOT}\assets\ikaritools.ico"
!define MUI_UNICON "${APP_ROOT}\assets\ikaritools.ico"
!define MUI_ABORTWARNING
!define MUI_WELCOMEFINISHPAGE_BITMAP "${APP_ROOT}\installer\art\welcome.bmp"
!define MUI_UNWELCOMEFINISHPAGE_BITMAP "${APP_ROOT}\installer\art\welcome.bmp"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_BITMAP "${APP_ROOT}\installer\art\header.bmp"
!define MUI_HEADERIMAGE_RIGHT
!define MUI_WELCOMEPAGE_TITLE "Instalar o ${APP_NAME}"
!define MUI_WELCOMEPAGE_TEXT "${APP_NAME} e um aplicativo com interface grafica para Windows 10, com presets de otimizacao e backup automatico.$\r$\n$\r$\nO assistente instala o programa para o seu usuario e cria os atalhos. Nenhum ajuste no sistema e aplicado agora: voce escolhe isso dentro do programa."
!define MUI_FINISHPAGE_RUN "$INSTDIR\${APP_EXE}"
!define MUI_FINISHPAGE_RUN_TEXT "Abrir o ${APP_NAME} agora"
!define MUI_FINISHPAGE_LINK "Abrir a pasta de dados (backups e logs)"
!define MUI_FINISHPAGE_LINK_LOCATION "$LOCALAPPDATA\${APP_DIR}"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "${APP_ROOT}\LICENSE"
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "PortugueseBR"

Section "${APP_NAME}" SecApp
  SectionIn RO
  SetOutPath "$INSTDIR"
  File "${APP_ROOT}\dist\${APP_EXE}"
  File "${APP_ROOT}\LICENSE"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateDirectory "$LOCALAPPDATA\${APP_DIR}"

  CreateDirectory "$SMPROGRAMS\${APP_NAME}"
  CreateShortCut "$SMPROGRAMS\${APP_NAME}\${APP_NAME}.lnk" "$INSTDIR\${APP_EXE}" "" "$INSTDIR\${APP_EXE}" 0
  CreateShortCut "$SMPROGRAMS\${APP_NAME}\Desinstalar ${APP_NAME}.lnk" "$INSTDIR\Uninstall.exe" "" "$INSTDIR\Uninstall.exe" 0

  WriteRegStr HKCU "${REG_KEY}" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayName" "${APP_NAME}"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayVersion" "${APP_VERSION}"
  WriteRegStr HKCU "${UNINST_KEY}" "Publisher" "${APP_PUBLISHER}"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayIcon" "$INSTDIR\${APP_EXE}"
  WriteRegStr HKCU "${UNINST_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNINST_KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegStr HKCU "${UNINST_KEY}" "QuietUninstallString" '"$INSTDIR\Uninstall.exe" /S'
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoRepair" 1
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  WriteRegDWORD HKCU "${UNINST_KEY}" "EstimatedSize" "$0"
SectionEnd

Section "Atalho na Area de Trabalho" SecDesktop
  CreateShortCut "$DESKTOP\${APP_NAME}.lnk" "$INSTDIR\${APP_EXE}" "" "$INSTDIR\${APP_EXE}" 0
SectionEnd

Section "Uninstall"
  nsExec::Exec 'taskkill /IM "${APP_EXE}" /F'
  Pop $0

  Delete "$DESKTOP\${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\${APP_NAME}\${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\${APP_NAME}\Desinstalar ${APP_NAME}.lnk"
  RMDir "$SMPROGRAMS\${APP_NAME}"

  Delete "$INSTDIR\${APP_EXE}"
  Delete "$INSTDIR\LICENSE"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"

  DeleteRegKey HKCU "${UNINST_KEY}"
  DeleteRegKey HKCU "${REG_KEY}"

  IfSilent keepData
  MessageBox MB_YESNO|MB_ICONQUESTION "Remover tambem os backups, logs e configuracoes em:$\r$\n$LOCALAPPDATA\${APP_DIR} ?" IDNO keepData
  RMDir /r "$LOCALAPPDATA\${APP_DIR}"
  keepData:
SectionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${SecApp} "Aplicativo, atalhos do Menu Iniciar e entrada em Aplicativos e recursos."
  !insertmacro MUI_DESCRIPTION_TEXT ${SecDesktop} "Cria um atalho do ${APP_NAME} na Area de Trabalho."
!insertmacro MUI_FUNCTION_DESCRIPTION_END
