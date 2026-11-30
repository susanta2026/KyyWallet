@echo off
setlocal
cd /d "%~dp0\.."
where flutter >nul 2>nul
if errorlevel 1 (
  echo Flutter SDK belum ditemukan. Install Flutter dan pastikan perintah flutter tersedia di PATH.
  exit /b 1
)
if exist android_scaffold_tmp rmdir /s /q android_scaffold_tmp
flutter create --platforms=android --org com.kyywallet --project-name kyywallet android_scaffold_tmp
if errorlevel 1 exit /b 1
if exist android rmdir /s /q android
xcopy android_scaffold_tmp\android android\ /E /I /Y >nul
rmdir /s /q android_scaffold_tmp
powershell -NoProfile -Command "(Get-Content 'android\app\src\main\AndroidManifest.xml' -Raw).Replace('kyywallet','KyyWallet') | Set-Content 'android\app\src\main\AndroidManifest.xml'"
echo Android scaffold berhasil dibuat.
echo Berikutnya jalankan: flutter pub get
endlocal
