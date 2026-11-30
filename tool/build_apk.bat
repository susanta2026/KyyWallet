@echo off
setlocal
cd /d "%~dp0\.."
where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter SDK belum ditemukan.
  exit /b 1
)
if not exist android (
  echo Folder Android belum tersedia. Jalankan tool\setup_android.bat terlebih dahulu.
  exit /b 1
)
flutter pub get
if errorlevel 1 exit /b 1
dart run flutter_launcher_icons
if errorlevel 1 exit /b 1
flutter build apk --release
if errorlevel 1 exit /b 1
echo.
echo APK siap: build\app\outputs\flutter-apk\app-release.apk
endlocal
