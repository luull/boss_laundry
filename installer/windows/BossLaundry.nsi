; =====================================================================
; Installer Windows untuk BOSS Laundry (NSIS 3).
; Jangan di-compile langsung; jalankan installer/windows/build.sh yang
; menyiapkan folder APP_DIR (JAR, Java runtime Windows, ikon, konfigurasi).
;
; Install per-user ke %LOCALAPPDATA%\Programs\BossLaundry sehingga:
;   - tidak butuh hak Administrator,
;   - folder kerja aplikasi bisa ditulis (struk/ dibuat di sini),
;   - db.properties / .env di folder instalasi terbaca oleh aplikasi.
; =====================================================================
Unicode true
!include "MUI2.nsh"

!ifndef APP_DIR
  !error "APP_DIR belum di-set. Jalankan installer/windows/build.sh."
!endif
!ifndef OUT_FILE
  !error "OUT_FILE belum di-set. Jalankan installer/windows/build.sh."
!endif
!ifndef APP_VERSION
  !define APP_VERSION "1.0"
!endif
!ifndef APP_VERSION_NUM
  !define APP_VERSION_NUM "1.0.0.0"
!endif

!define APP_NAME   "Boss Laundry"
!define APP_ID     "BossLaundry"
!define PUBLISHER  "Boss Laundry"
!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APP_ID}"
!define JAVAW      "$INSTDIR\runtime\bin\javaw.exe"
!define JAVA_ARGS  '-jar "$INSTDIR\BossLaundry.jar"'

Name "${APP_NAME}"
OutFile "${OUT_FILE}"
InstallDir "$LOCALAPPDATA\Programs\${APP_ID}"
InstallDirRegKey HKCU "Software\${APP_ID}" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
ManifestDPIAware true
BrandingText "${APP_NAME} ${APP_VERSION}"

VIProductVersion "${APP_VERSION_NUM}"
VIAddVersionKey /LANG=0 "ProductName"     "${APP_NAME}"
VIAddVersionKey /LANG=0 "FileDescription" "${APP_NAME} Setup"
VIAddVersionKey /LANG=0 "FileVersion"     "${APP_VERSION}"
VIAddVersionKey /LANG=0 "ProductVersion"  "${APP_VERSION}"
VIAddVersionKey /LANG=0 "CompanyName"     "${PUBLISHER}"
VIAddVersionKey /LANG=0 "LegalCopyright"  "${PUBLISHER}"

!define MUI_ICON   "${APP_DIR}\BossLaundry.ico"
!define MUI_UNICON "${APP_DIR}\BossLaundry.ico"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_TEXT "Jalankan ${APP_NAME}"
!define MUI_FINISHPAGE_RUN_FUNCTION JalankanAplikasi

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "Indonesian"

Function JalankanAplikasi
  ; Folder kerja = folder instalasi, supaya db.properties terbaca.
  SetOutPath "$INSTDIR"
  Exec '"${JAVAW}" ${JAVA_ARGS}'
FunctionEnd

Section "Install"
  SetOutPath "$INSTDIR"

  ; Ganti runtime lama secara utuh saat upgrade.
  RMDir /r "$INSTDIR\runtime"

  File "${APP_DIR}\BossLaundry.jar"
  File "${APP_DIR}\BossLaundry.ico"
  !if /FileExists "${APP_DIR}\db.properties"
    File "${APP_DIR}\db.properties"
  !endif
  !if /FileExists "${APP_DIR}\.env"
    File "${APP_DIR}\.env"
  !endif
  File "${APP_DIR}\db.properties.example"

  SetOutPath "$INSTDIR\runtime"
  File /r "${APP_DIR}\runtime\*"

  ; Shortcut memakai folder kerja dari SetOutPath terakhir.
  SetOutPath "$INSTDIR"
  CreateShortcut "$SMPROGRAMS\${APP_NAME}.lnk" "${JAVAW}" '${JAVA_ARGS}' "$INSTDIR\BossLaundry.ico" 0
  CreateShortcut "$DESKTOP\${APP_NAME}.lnk"    "${JAVAW}" '${JAVA_ARGS}' "$INSTDIR\BossLaundry.ico" 0

  WriteUninstaller "$INSTDIR\Uninstall.exe"

  WriteRegStr HKCU "Software\${APP_ID}" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayName"          "${APP_NAME}"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayVersion"       "${APP_VERSION}"
  WriteRegStr HKCU "${UNINST_KEY}" "Publisher"            "${PUBLISHER}"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayIcon"          "$INSTDIR\BossLaundry.ico"
  WriteRegStr HKCU "${UNINST_KEY}" "InstallLocation"      "$INSTDIR"
  WriteRegStr HKCU "${UNINST_KEY}" "UninstallString"      '"$INSTDIR\Uninstall.exe"'
  WriteRegStr HKCU "${UNINST_KEY}" "QuietUninstallString" '"$INSTDIR\Uninstall.exe" /S'
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoRepair" 1
  !ifdef APP_SIZE_KB
    WriteRegDWORD HKCU "${UNINST_KEY}" "EstimatedSize" ${APP_SIZE_KB}
  !endif
SectionEnd

Section "Uninstall"
  Delete "$SMPROGRAMS\${APP_NAME}.lnk"
  Delete "$DESKTOP\${APP_NAME}.lnk"

  RMDir /r "$INSTDIR\runtime"
  Delete "$INSTDIR\BossLaundry.jar"
  Delete "$INSTDIR\BossLaundry.ico"
  Delete "$INSTDIR\db.properties"
  Delete "$INSTDIR\.env"
  Delete "$INSTDIR\db.properties.example"
  Delete "$INSTDIR\Uninstall.exe"
  ; Folder struk\ (hasil cetak) sengaja tidak dihapus. RMDir tanpa /r
  ; hanya menghapus folder instalasi bila sudah kosong.
  RMDir "$INSTDIR"

  DeleteRegKey HKCU "${UNINST_KEY}"
  DeleteRegKey HKCU "Software\${APP_ID}"
SectionEnd
