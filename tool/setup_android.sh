#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter SDK belum ditemukan. Install Flutter dan pastikan perintah flutter tersedia di PATH." >&2
  exit 1
fi
rm -rf android_scaffold_tmp
flutter create --platforms=android --org com.kyywallet --project-name kyywallet android_scaffold_tmp
rm -rf android
cp -R android_scaffold_tmp/android ./android
rm -rf android_scaffold_tmp
sed -i.bak 's/android:label="kyywallet"/android:label="KyyWallet"/' android/app/src/main/AndroidManifest.xml
rm -f android/app/src/main/AndroidManifest.xml.bak
echo "Android scaffold berhasil dibuat. Berikutnya jalankan: flutter pub get"
