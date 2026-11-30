# Kebutuhan sistem dan cara menjalankan LatihIsyarat

Panduan ini mengikuti konfigurasi repo yang diperiksa pada 30 November 2026. Flutter menangani aplikasi mobile, MediaPipe mendeteksi tangan, dan Hybrid RBF SVM melakukan klasifikasi di perangkat. Saran kata Gemini memerlukan internet dan API key tambahan.

## 1. Lingkungan pengembangan

| Komponen | Konfigurasi dan sumbernya |
| --- | --- |
| Flutter | CI menetapkan `3.47.5 stable` dalam `.github/workflows/ci.yml`. Gunakan versi ini untuk menyamakan lingkungan tim dengan CI. |
| Dart | Batas SDK pada `pubspec.yaml` adalah `^3.13.2`. Gunakan Dart yang disertakan Flutter, bukan instalasi terpisah. |
| Java | Target kompilasi Java/Kotlin adalah 17. JDK 17 menjadi acuan setup proyek. JVM yang menjalankan Gradle perlu kompatibel dengan Gradle dan AGP, dan berbeda konsep dari target bytecode. |
| Android SDK | `compileSdk` dan `targetSdk` mengikuti Flutter SDK melalui `flutter.compileSdkVersion` dan `flutter.targetSdkVersion`. Flutter 3.47.2 yang dipakai pada build lokal uji menggunakan API 36. Periksa nilai bawaan bila versi Flutter diganti. |
| Android Build Tools | Tidak ditetapkan langsung melalui `buildToolsVersion` dalam aplikasi. Ikuti kebutuhan toolchain Android yang digunakan. |
| Android NDK | Mengikuti `flutter.ndkVersion`. Flutter 3.47.2 pada build lokal uji menggunakan `28.2.13676358`. |
| Gradle | Wrapper menetapkan `9.3.1`, lihat `android/gradle/wrapper/gradle-wrapper.properties`. |
| Android Gradle Plugin | Deklarasi plugin menetapkan `9.1.0`, lihat `android/settings.gradle.kts`. |
| Kotlin | Deklarasi plugin pada settings menetapkan `2.4.0`. Target kompilasi aplikasi memakai `JVM_17`. |
| Android minimum | `minSdk=24` pada `android/app/build.gradle.kts`. |

Berkas konfigurasi yang dirujuk: [pubspec.yaml](pubspec.yaml), [Gradle aplikasi](android/app/build.gradle.kts), [settings Android](android/settings.gradle.kts), dan [workflow CI](.github/workflows/ci.yml).

## 2. Menyiapkan komputer

Pasang Flutter, Android SDK, dan JDK, lalu periksa:

```bash
flutter --version
flutter doctor -v
flutter doctor --android-licenses
```

Jika Flutter menggunakan direktori Java yang keliru, arahkan ke lokasi JDK yang terpasang. Contoh Windows berikut memakai path pengganti, sehingga harus disesuaikan:

```powershell
flutter config --jdk-dir="C:\path\ke\jdk-17"
```

Contoh Linux atau macOS:

```bash
flutter config --jdk-dir="/path/ke/jdk-17"
```

Periksa kembali `Java binary at` pada `flutter doctor -v`. Nilai `sourceCompatibility=17` tidak dengan sendirinya membuktikan JVM versi lain menjadi penyebab error. Cocokkan pesan error dengan versi Gradle, AGP, dan Java yang benar-benar digunakan.

## 3. Mengambil proyek dan memasang dependensi

```bash
git clone https://github.com/rhmau1/PBL_SEMESTER5.git
cd PBL_SEMESTER5
flutter pub get
```

Jalankan perintah Flutter dari folder yang berisi `pubspec.yaml`. Simpan `pubspec.lock` dalam Git. `pubspec.yaml` menyatakan batas versi yang diizinkan, sedangkan `pubspec.lock` menyimpan versi yang dipilih. Jangan mengganti dependensi lewat `flutter pub upgrade` ketika hanya ingin menyamakan lingkungan.

Versi langsung pada lockfile yang diperiksa:

| Package | Versi di `pubspec.lock` | Fungsi |
| --- | --- | --- |
| `camera` | `0.12.1` | Foto, rekaman, dan stream frame kamera. |
| `camera_android_camerax` | `0.7.4+7` | Backend CameraX Android yang dipakai bridge preview. |
| `camera_platform_interface` | `2.14.0` | Antarmuka plugin kamera. |
| `hand_landmarker` | `3.1.0` | Plugin landmark tangan MediaPipe pada stream kamera. |
| `image` | `4.9.2` | Decode, orientasi EXIF, crop, grayscale, dan resize gambar. |
| `image_picker` | `1.2.4` | Memilih satu atau beberapa gambar dari galeri. |
| `path_provider` | `2.1.6` | Menentukan direktori penyimpanan aplikasi. |
| `sqflite` | `2.4.4+1` | Riwayat lokal SQLite. |
| `path` | `1.9.1` | Menyusun path berkas. |
| `flutter_riverpod` | `2.6.1` | State riwayat dan progres gamifikasi. |
| `flutter_svg` | `2.3.2` | Aset SVG seperti lencana dan maskot. |
| `shared_preferences` | `2.5.6` | Status onboarding dan pilihan bahasa aplikasi. |
| `flutter_localizations` | Dari Flutter SDK | Lokalisasi komponen Flutter untuk bahasa Indonesia dan Inggris. |

MediaPipe untuk Foto/Upload juga memakai dependensi native `com.google.mediapipe:tasks-vision:0.10.29` pada Gradle aplikasi. Versi package Dart saja tidak mencakup seluruh dependensi Android.

## 4. Menjalankan di Android

Aktifkan Developer Options dan USB debugging, sambungkan kabel data, lalu izinkan komputer pada dialog di HP.

```bash
flutter devices
flutter run -d ID_DEVICE
```

Ganti `ID_DEVICE` dengan ID dari daftar perangkat. Deteksi SVM dan MediaPipe berjalan tanpa API Gemini. Untuk mengaktifkan saran kata pada hasil latihan bebas, sertakan key ketika membangun atau menjalankan aplikasi:

```bash
flutter run -d ID_DEVICE --dart-define=GEMINI_API_KEY=ISI_KEY_ANDA
```

`GEMINI_API_KEY` dibaca melalui `String.fromEnvironment`, sehingga harus diberikan saat build. Mengisi key setelah APK terpasang tidak mengubah nilai yang sudah dikompilasi. Kode mengonfigurasi `gemini-3.5-flash-lite` sebagai nama model. Jika key kosong atau layanan gagal, aplikasi tetap menampilkan hasil deteksi asli tanpa saran.

## 5. Pemeriksaan dan pengujian

Perintah yang dijalankan CI:

```bash
flutter pub get
flutter analyze
flutter test
```

Untuk memeriksa regresi Upload, threshold, geometri landmark, dan navigasi yang terkait dengan perbaikan foto:

```bash
flutter test test/upload_screen_test.dart test/frontend_backend_boundary_test.dart test/photo_prediction_regression_test.dart test/widget_test.dart
```

Pengujian integrasi membutuhkan perangkat Android dan memakai entrypoint terpisah:

```bash
flutter test integration_test/ui_journey_physical_test.dart -d ID_DEVICE
```

Jangan menyimpulkan semua pengujian lulus hanya karena sebuah APK berhasil dibangun. Periksa hasil `flutter analyze` dan setiap suite test secara terpisah. [Laporan Vivo](docs/HASIL_UJI_VIVO_20261130.md) mengukur prediksi foto lewat Upload, bukan kelulusan seluruh unit test.

## 6. Membuat APK

APK debug untuk deteksi lokal:

```bash
flutter build apk --debug
```

Output: `build/app/outputs/flutter-apk/app-debug.apk`.

APK debug dengan saran Gemini:

```bash
flutter build apk --debug --dart-define=GEMINI_API_KEY=ISI_KEY_ANDA
```

APK release per arsitektur CPU:

```bash
flutter build apk --release --split-per-abi --dart-define=GEMINI_API_KEY=ISI_KEY_ANDA
```

Hilangkan `--dart-define` jika saran Gemini tidak diperlukan. Output arm64 berada di `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`. Konfigurasi release proyek saat ini masih memakai signing debug pada Gradle aplikasi. Signing untuk distribusi perlu disiapkan tersendiri.

## 7. Masalah yang sering ditemui

| Gejala | Pemeriksaan |
| --- | --- |
| `No pubspec.yaml file found` | Pindah ke root repo yang berisi `pubspec.yaml`. |
| Perangkat `unauthorized` | Buka kunci HP dan izinkan debugging USB untuk komputer ini. |
| Paket atau import belum terbaca | Jalankan `flutter pub get`, lalu muat ulang analysis server editor. |
| Build Java/Gradle gagal | Baca error kompilasi dan periksa Java yang dipakai melalui `flutter doctor -v`. |
| Perubahan bridge kamera belum terlihat | Hentikan aplikasi lalu build dan jalankan ulang karena kode native tidak diperbarui lewat hot reload. |
| Tangan tidak terdeteksi saat Upload | Coba foto dengan seluruh jari terlihat, beri jarak tangan dari wajah/badan, lalu gunakan Ganti foto. Pesan ini berasal dari tahap MediaPipe, sebelum prediksi SVM. |
| Saran Gemini tidak muncul | Periksa key saat build, koneksi internet, dan respons layanan. Saran hanya diminta pada hasil latihan bebas dengan minimal dua huruf. |
