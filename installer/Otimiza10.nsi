; Instalador do Otimiza10 (NSIS 3.x)
; Instala por usuario em %LOCALAPPDATA%\Programs\Otimiza10.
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
  !define OUT_FILE "..\dist\Otimiza10-Setup-1.0.0.exe"
!endif

!define APP_NAME "Otimiza10"
!define APP_VERSION "1.0.0"
!define APP_PUBLISHER "Juan Munizy"
!define APP_EXE "Otimiza10.exe"
!define REG_KEY "Software\Otimiza10"
!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Otimiza10"

Name "${APP_NAME}"
OutFile "${OUT_FILE}"
InstallDir "$LOCALAPPDATA\Programs\${APP_NAME}"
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

VIProductVersion "1.0.0.0"
VIAddVersionKey /LANG=0 "ProductName" "${APP_NAME}"
VIAddVersionKey /LANG=0 "ProductVersion" "${APP_VERSION}"
VIAddVersionKey /LANG=0 "FileVersion" "1.0.0.0"
VIAddVersionKey /LANG=0 "CompanyName" "${APP_PUBLISHER}"
VIAddVersionKey /LANG=0 "FileDescription" "Instalador do Otimiza10"
VIAddVersionKey /LANG=0 "LegalCopyright" "MIT"

!define MUI_ICON "${APP_ROOT}\assets\otimiza10.ico"
!define MUI_UNICON "${APP_ROOT}\assets\otimiza10.ico"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "Instalar o Otimiza10"
!define MUI_WELCOMEPAGE_TEXT "O Otimiza10 e um aplicativo com interface grafica para Windows 10, com presets de otimizacao e backup automatico.$\r$\n$\r$\nO assistente instala o programa para o seu usuario e cria os atalhos. Nenhum ajuste no sistema e aplicado agora: voce escolhe isso dentro do programa."
!define MUI_FINISHPAGE_RUN "$INSTDIR\${APP_EXE}"
!define MUI_FINISHPAGE_RUN_TEXT "Abrir o Otimiza10 agora"
!define MUI_FINISHPAGE_LINK "Abrir a pasta de dados (backups e logs)"
!define MUI_FINISHPAGE_LINK_LOCATION "$LOCALAPPDATA\Otimiza10"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "${APP_ROOT}\LICENSE"
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "PortugueseBR"

Section "Otimiza10" SecApp
  SectionIn RO
  SetOutPath "$INSTDIR"
  File "${APP_ROOT}\dist\${APP_EXE}"
  File "${APP_ROOT}\LICENSE"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateDirectory "$LOCALAPPDATA\Otimiza10"

  CreateDirectory "$SMPROGRAMS\Otimiza10"
  CreateShortCut "$SMPROGRAMS\Otimiza10\Otimiza10.lnk" "$INSTDIR\${APP_EXE}" "" "$INSTDIR\${APP_EXE}" 0
  CreateShortCut "$SMPROGRAMS\Otimiza10\Desinstalar Otimiza10.lnk" "$INSTDIR\Uninstall.exe" "" "$INSTDIR\Uninstall.exe" 0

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
  CreateShortCut "$DESKTOP\Otimiza10.lnk" "$INSTDIR\${APP_EXE}" "" "$INSTDIR\${APP_EXE}" 0
SectionEnd

Section "Uninstall"
  nsExec::Exec 'taskkill /IM "${APP_EXE}" /F'
  Pop $0

  Delete "$DESKTOP\Otimiza10.lnk"
  Delete "$SMPROGRAMS\Otimiza10\Otimiza10.lnk"
  Delete "$SMPROGRAMS\Otimiza10\Desinstalar Otimiza10.lnk"
  RMDir "$SMPROGRAMS\Otimiza10"

  Delete "$INSTDIR\${APP_EXE}"
  Delete "$INSTDIR\LICENSE"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"

  DeleteRegKey HKCU "${UNINST_KEY}"
  DeleteRegKey HKCU "${REG_KEY}"

  IfSilent keepData
  MessageBox MB_YESNO|MB_ICONQUESTION "Remover tambem os backups, logs e configuracoes em:$\r$\n$LOCALAPPDATA\Otimiza10 ?" IDNO keepData
  RMDir /r "$LOCALAPPDATA\Otimiza10"
  keepData:
SectionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${SecApp} "Aplicativo, atalhos do Menu Iniciar e entrada em Aplicativos e recursos."
  !insertmacro MUI_DESCRIPTION_TEXT ${SecDesktop} "Cria um atalho do Otimiza10 na Area de Trabalho."
!insertmacro MUI_FUNCTION_DESCRIPTION_END
