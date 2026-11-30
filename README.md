# KyyWallet – Flutter Offline Finance App

KyyWallet adalah aplikasi pencatatan keuangan pribadi dengan desain premium navy–gold. Aplikasi ini tidak memerlukan login email, akun online, server, atau koneksi internet untuk fungsi utamanya.

## Fitur yang tersedia dalam source ini

- Dashboard total saldo seluruh wallet.
- Pencatatan pemasukan dan pengeluaran.
- Transfer antar-wallet dengan validasi saldo.
- Wallet Cash, E-Wallet, dan Bank.
- Riwayat transaksi, pencarian, dan filter jenis transaksi.
- Edit transaksi pemasukan/pengeluaran dan hapus transaksi.
- Laporan pemasukan, pengeluaran, arus kas bersih, dan kategori pengeluaran.
- Anggaran bulanan per kategori.
- Target tabungan dengan progress manual.
- Light Mode dan Dark Mode.
- Sembunyikan nominal saldo.
- Backup JSON dan Restore dari file lokal melalui pemilih dokumen Android.
- Export transaksi CSV melalui pemilih lokasi penyimpanan Android.
- Kategori bawaan dan kategori custom.
- Database SQLite lokal.

## Kebutuhan

- Flutter SDK stable (disarankan Flutter 3.50 atau lebih baru; Dart 3.12+).
- Dart SDK yang sesuai dengan Flutter.
- Android Studio atau Android SDK Command-line Tools.
- JDK 17 atau versi yang disertakan/direkomendasikan oleh Android Studio.
- Windows: PowerShell dan Git (opsional, berguna untuk instalasi Flutter).

> Source ini dibuat tanpa Flutter SDK di lingkungan pembuatannya, sehingga APK belum dikompilasi atau diuji pada emulator/perangkat. Jalankan analisis dan build di komputer yang memiliki Flutter SDK.

## Cara menyiapkan project di Windows

1. Ekstrak folder `KyyWallet_Flutter_Source.zip`.
2. Buka folder `kyywallet_project`.
3. Buka Command Prompt atau PowerShell pada folder tersebut.
4. Jalankan script:

   ```bat
   tool\setup_android.bat
   ```

   Script ini membuat folder platform Android menggunakan Flutter SDK lokal tanpa menimpa source `lib/`.

5. Ambil dependency:

   ```bash
   flutter pub get
   ```

6. Buat ikon launcher Android:

   ```bash
   dart run flutter_launcher_icons
   ```

7. Periksa kode:

   ```bash
   flutter analyze
   ```

8. Bangun APK release:

   ```bash
   flutter build apk --release
   ```

9. APK hasil build berada di:

   ```text
   build/app/outputs/flutter-apk/app-release.apk
   ```

## Cara menyiapkan project di macOS/Linux

Dari folder project, jalankan:

```bash
chmod +x tool/setup_android.sh
tool/setup_android.sh
flutter pub get
dart run flutter_launcher_icons
flutter analyze
flutter build apk --release
```

## Instalasi APK ke HP

Salin `app-release.apk` ke HP Android, buka file tersebut, lalu izinkan instalasi dari sumber yang digunakan bila Android memintanya.

## Struktur utama

```text
lib/
  main.dart
  app_controller.dart
  core/
    app_theme.dart
    formatters.dart
  data/
    database_service.dart
  screens/
    onboarding_screen.dart
    main_shell.dart
    home_screen.dart
    activity_screen.dart
    add_transaction_screen.dart
    wallets_screen.dart
    insights_screen.dart
    settings_screen.dart
  widgets/
    app_widgets.dart
assets/
  images/
    kyywallet_icon.png
    kyywallet_logo.png
```

## Catatan data dan privasi

- Database aplikasi berada di penyimpanan internal aplikasi Android melalui SQLite.
- Data tidak disinkronkan ke cloud dan tidak dikirim ke server oleh source aplikasi ini.
- Menghapus data aplikasi atau uninstall dapat menghilangkan database lokal. Gunakan Backup Data secara berkala.
- Backup JSON berisi informasi keuangan dalam bentuk yang dapat dibaca. Simpan file backup di tempat yang aman.
- Backup dan export menggunakan pemilih dokumen Android. Pengguna memilih lokasi penyimpanan sendiri; aplikasi tidak mengirim data ke server.
- Target tabungan pada versi ini adalah catatan alokasi virtual dan tidak mengubah saldo wallet.
- Transaksi berulang otomatis, notifikasi pengingat, PIN/biometrik, enkripsi database, dan ekspor PDF belum diimplementasikan pada versi source ini.

## Aturan transaksi

- Income menambah saldo wallet.
- Expense mengurangi saldo wallet.
- Transfer mengurangi wallet asal dan menambah wallet tujuan.
- Transfer tidak dihitung sebagai pemasukan atau pengeluaran pada laporan.
- Saldo wallet dihitung dari saldo awal dan seluruh transaksi, sehingga edit/hapus transaksi akan tercermin pada saldo.

## Build APK tanpa install Flutter (GitHub Actions)

Project ini sudah menyertakan workflow `.github/workflows/build-apk.yml` yang membangun APK di server GitHub.

1. Buat repository baru di GitHub (boleh private).
2. Upload **seluruh isi** folder project ini ke root repository (pastikan folder `.github` ikut ter-upload).
3. Buka tab **Actions** → pilih **Build KyyWallet APK** → klik **Run workflow** (atau tunggu otomatis berjalan setelah upload).
4. Setelah centang hijau (±8–15 menit), buka run tersebut → bagian **Artifacts** → unduh **KyyWallet-APK** (file ZIP berisi `KyyWallet.apk`).
5. Ekstrak ZIP, salin `KyyWallet.apk` ke HP Android, lalu install.

Catatan: APK ditandatangani dengan debug key bawaan Flutter. Cukup untuk instalasi pribadi, tetapi belum siap untuk Google Play Store (perlu keystore rilis sendiri).
