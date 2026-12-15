# Kebutuhan Sistem dan Cara Menjalankan LatihIsyarat

Flutter mengelola antarmuka dan pipeline kamera di perangkat bergerak, **MediaPipe** mendeteksi 21 titik tangan, dan **Hybrid GLCM RBF SVM** melakukan klasifikasi huruf secara offline di dalam worker isolate. Fitur saran kata/spasi pasca-sesi memerlukan koneksi internet ke backend HTTPS.

---

## 1. Lingkungan Pengembangan

| Komponen | Konfigurasi & Sumber |
| --- | --- |
| **Flutter** | CI menetapkan `3.47.5 stable` pada [`.github/actions/setup-flutter-app/action.yml`](.github/actions/setup-flutter-app/action.yml) untuk [`.github/workflows/ci.yml`](.github/workflows/ci.yml). Gunakan versi ini agar lingkungan tim seragam dengan CI. |
| **Dart** | Batas SDK pada [`pubspec.yaml`](pubspec.yaml) adalah `^3.13.2`. Gunakan Dart bawaan dari Flutter SDK, bukan instalasi terpisah. |
| **Java / JDK** | Target kompilasi aplikasi adalah Java 17 (`JavaVersion.VERSION_17`, `JVM_17`). Gunakan JDK yang kompatibel dengan Gradle 9.3.1 dan AGP 9.1.0. |
| **Android SDK & NDK** | Mengikuti konfigurasi Flutter SDK (`flutter.compileSdkVersion`, `flutter.targetSdkVersion`, dan `flutter.ndkVersion`). |
| **Gradle** | Wrapper menetapkan `9.3.1` pada [`android/gradle/wrapper/gradle-wrapper.properties`](android/gradle/wrapper/gradle-wrapper.properties). |
| **Android Gradle Plugin** | Versi `9.1.0` pada [`android/settings.gradle.kts`](android/settings.gradle.kts). |
| **Kotlin** | Plugin `org.jetbrains.kotlin.android` versi `2.4.0` pada [`android/settings.gradle.kts`](android/settings.gradle.kts). |
| **Android Minimum** | `minSdk = 24` (Android 7.0 Nougat) pada [`android/app/build.gradle.kts`](android/app/build.gradle.kts). |
| **MediaPipe Native** | `com.google.mediapipe:tasks-vision:0.10.29` pada [`android/app/build.gradle.kts`](android/app/build.gradle.kts). |

---

## 2. Menyiapkan Lingkungan Komputer

Pasang Flutter SDK, Android SDK, dan JDK 17+, lalu verifikasi:

```bash
flutter --version
flutter doctor -v
flutter doctor --android-licenses
```

Jika Flutter menunjuk direktori JDK yang keliru, arahkan ke JDK yang terpasang:

```powershell
# Windows (sesuaikan path JDK Anda)
flutter config --jdk-dir="C:\path\ke\jdk-17"
```

```bash
# Linux / macOS
flutter config --jdk-dir="/path/ke/jdk-17"
```

---

## 3. Dependensi dan Aset Model

### 3.1 Mengambil Proyek & Dependensi

```bash
git clone https://github.com/rhmau1/PBL_SEMESTER5.git
cd PBL_SEMESTER5
flutter pub get
```

Gunakan `flutter pub get` (bukan `flutter pub upgrade`) saat menyamakan lingkungan agar resolusi [`pubspec.lock`](pubspec.lock) tetap konsisten.

| Package | Versi Deklarasi | Fungsi Utama |
| --- | --- | --- |
| `camera` | `^0.12.1` | Pengambilan foto, perekaman video, dan image stream YUV420. |
| `camera_android_camerax` | `0.7.4+7` | Backend CameraX Android beserta bridge geometri preview. |
| `camera_platform_interface` | `^2.13.1` | Antarmuka platform plugin kamera. |
| `hand_landmarker` | `^3.1.0` | Plugin MediaPipe Hand Landmarker (`LIVE_STREAM`) untuk video live. |
| `image` | `4.9.2` | Decode gambar, orientasi EXIF, grayscale, rotasi, crop, dan resize. |
| `image_picker` | `^1.2.3` | Memilih satu atau banyak foto dari galeri untuk mode Upload. |
| `path_provider` | `2.1.6` | Direktori penyimpanan lokal untuk foto dan rekaman video. |
| `sqflite` | `^2.4.2` | Database riwayat deteksi lokal SQLite (skema versi 4). |
| `path` | `1.9.1` | Utilitas penyusunan path berkas. |
| `flutter_riverpod` | `2.6.1` | Manajemen state riwayat dan progres gamifikasi. |
| `flutter_svg` | `^2.3.2` | Rendering aset vektor SVG untuk lencana dan maskot. |
| `shared_preferences` | `^2.5.6` | Penyimpanan status onboarding, preferensi bahasa, dan pilihan tema (terang/gelap). |
| `flutter_localizations` | Dari Flutter SDK | Lokalisasi UI bahasa Indonesia dan Inggris. |

### 3.2 Menyiapkan Aset Model SVM (`assets/models/svm_hog.bin.gz`)

Aplikasi dan sebagian test model memuat aset terkompresi gzip pada [`assets/models/svm_hog.bin.gz`](assets/models/svm_hog.bin.gz) yang disimpan menggunakan **Git LFS** (ukurannya melebihi batas 100 MB file Git biasa). Pastikan biner model asli (bukan teks pointer LFS) sudah terunduh sebelum membangun APK atau menjalankan seluruh suite test:

0. Jika meng-clone dari GitHub, pastikan `git-lfs` terpasang lalu jalankan `git lfs install && git lfs pull`.
1. Atau latih ulang mandiri: buka [`training/TRAINING_SVM_HYBRID_GLCM_1935_COLAB.ipynb`](training/TRAINING_SVM_HYBRID_GLCM_1935_COLAB.ipynb) di Google Colab.
2. Isi `EXTERNAL_TRAIN_DIR` dengan folder 63 foto kamera Fijri bila ingin menggunakan ketiga sumber data pada laporan V2. Konfigurasi bawaan notebook mengosongkan path ini. Jalankan seluruh sel training untuk mengekspor `svm_hog.bin.gz` dengan skema V2 **1.935 fitur**. Rincian dataset dan split tersedia di [laporan training V2](docs/HASIL_TRAINING_MODEL_HYBRID_GLCM_V2.md).
3. Salin hasil ekspor ke `assets/models/svm_hog.bin.gz` pada root repositori.

---

## 4. Menjalankan di Perangkat Android

Aktifkan **Developer Options** dan **USB Debugging** pada HP Android, sambungkan via USB, lalu jalankan:

```bash
flutter devices
flutter run -d ID_DEVICE
```

- Deteksi tangan (MediaPipe) dan klasifikasi huruf (RBF SVM) berjalan penuh secara offline di perangkat.
- Fitur koreksi kata/spasi pasca-Latihan Bebas otomatis memakai alamat HTTPS backend bawaan (lihat [Panduan Backend Autocorrect](backend/autocorrect/README.md)).

---

## 5. Pemeriksaan Kode dan Pengujian

### 5.1 Pemeriksaan Standar (CI)

```bash
flutter pub get
flutter analyze
flutter test
```

### 5.2 Suite Pengujian Terkait Pipeline Deteksi & UI

```bash
flutter test test/svm_hog_model_test.dart test/svm_hog_input_test.dart test/photo_prediction_regression_test.dart test/camera_modes_test.dart test/upload_screen_test.dart test/widget_test.dart
```

Ringkasan cakupan suite test yang tersedia di folder [`test/`](test/):
- **Pipeline ML & Input** mencakup `svm_hog_model_test.dart`, `svm_hog_input_test.dart`, `photo_prediction_regression_test.dart`, dan `stable_sign_test.dart`. Suite ini memeriksa fitur V1/V2, crop, grayscale, remap orientasi, pemetaan koordinat padding/center-crop, dan stabilisasi prediksi. Alur foto aktif mencoba deteksi langsung, padding 20%, center-crop 80%, kemudian center-crop 60%.
- **Kamera & Preview**: `camera_preview_size_test.dart`, `camera_preview_layout_test.dart`, `camera_native_preview_layout_test.dart`, `camera_modes_test.dart` (termasuk auto-scroll horizontal `LiveResultCard` dan kelengkapan huruf di sheet hasil).
- **UI, Tema, Riwayat & Backend**: `widget_test.dart` (termasuk dark/light mode & modal Kamus), `upload_screen_test.dart`, `session_autocorrect_display_test.dart`, `history_item_test.dart`, `history_page_test.dart`, `history_provider_test.dart`, `frontend_backend_boundary_test.dart`, `gamification_test.dart`, `guide_page_test.dart`, `onboarding_screen_test.dart`, `splash_screen_test.dart`, `snack_bar_width_test.dart`.

### 5.3 Integration Test Perangkat Fisik

Memerlukan perangkat Android fisik yang terhubung:

```bash
flutter test integration_test/ui_journey_physical_test.dart -d ID_DEVICE
```

---

## 6. Membuat APK

Build APK debug:

```bash
flutter build apk --debug
```

Output berada di `build/app/outputs/flutter-apk/app-debug.apk`.

Build APK release per arsitektur CPU:

```bash
flutter build apk --release --split-per-abi
```

Output ARM64 berada di `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`. Konfigurasi release pada Gradle saat ini masih memakai `signingConfig = signingConfigs.getByName("debug")`; siapkan keystore release tersendiri sebelum distribusi produksi.

---

## 7. Troubleshooting

| Gejala | Solusi |
| --- | --- |
| `No pubspec.yaml file found` | Pastikan terminal berada di root repositori yang berisi `pubspec.yaml`. |
| `Unable to load asset: assets/models/svm_hog.bin.gz` atau `Aset SVM tidak valid` | Jalankan `git lfs install && git lfs pull` agar berkas model asli terunduh (bukan pointer Git LFS), atau salin hasil ekspor Colab ke `assets/models/svm_hog.bin.gz` lalu jalankan `flutter pub get`. |
| Perangkat berstatus `unauthorized` | Buka kunci layar HP dan setujui dialog izin USB debugging. |
| Build Java/Gradle gagal | Periksa versi JDK aktif lewat `flutter doctor -v` dan sesuaikan dengan target Java 17 / Gradle 9.3.1. |
| Perubahan Kotlin/native belum berpengaruh | Hentikan aplikasi lalu bangun ulang (`flutter run`), karena perubahan kode Android native tidak masuk lewat hot reload. |
| MediaPipe gagal mendeteksi tangan pada Foto/Upload | Pastikan pencahayaan cukup, seluruh jari terlihat dalam frame, dan tidak ada lebih dari satu tangan; manfaatkan tombol **Ganti foto** pada mode Upload. |
| Saran koreksi kata tidak muncul | Periksa koneksi internet dan status `/healthz` backend; saran hanya dipanggil jika Latihan Bebas berakhir dengan minimal 2 huruf. |
