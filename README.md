# LatihIsyarat

**LatihIsyarat** adalah aplikasi mobile Flutter untuk belajar dan mengenali **24 huruf ASL statis** (`A`–`Y` tanpa `J` dan `Z`). Deteksi lokasi tangan dijalankan di perangkat Android menggunakan **MediaPipe Hand Landmarker**, lalu klasifikasi huruf dilakukan secara offline memakai **Hybrid GLCM RBF SVM** pada **1.935 fitur (V2)** (dengan kompatibilitas penuh terhadap model **1.919 fitur (V1)** maupun model sebelumnya). Setelah sesi **Latihan Bebas** berakhir, aplikasi juga terhubung ke layanan backend HTTPS untuk memberi saran pemisahan kata dan koreksi ejaan otomatis.

---

## Tim Pengembang

| Nama | NIM | GitHub |
| --- | --- | --- |
| Fijriati Rahmatur Rizqi | 244107020069 | [rhmau1](https://github.com/rhmau1) |
| Mohammad Ariq Baihaqi | 244107020161 | [Ariqq16](https://github.com/Ariqq16) |
| Raymon Devtant | 2441020009 | [CresentCrysy](https://github.com/CresentCrysy) |
| Sahrul Ramadhani | 244107020058 | [SahrulRamadhani29](https://github.com/SahrulRamadhani29) |
| Silva Tria Alfares | 254107023001 | [silvatria](https://github.com/silvatria) |

---

## Fitur Utama

- **Mode Video (Latihan Bebas & Uji Target Huruf)**: Deteksi real-time pada stream kamera dengan stabilisasi `StableSign` (3 dari 4 hasil analisis terakhir sepakat). Pada Latihan Bebas, seluruh huruf yang terdeteksi tampil di panel live stream dengan **auto-scroll horizontal** tanpa pemotongan `...`.
- **Mode Foto & Upload Multi-Gambar**: Ambil foto kamera atau pilih satu/banyak gambar dari galeri. Gambar yang ragu atau gagal deteksi dapat diganti satu per satu tanpa mengulang seluruh batch.
- **Kamus Isyarat & Panduan Pose**: Panduan 26 huruf (`A`–`Z`) beserta instruksi pose tangan statis (`A`–`Y`) dan catatan huruf dinamis (`J` dan `Z`). Modal detail Kamus mengikuti tema aktif aplikasi.
- **Tampilan Terang & Gelap (Light / Dark Mode)**: Pengaturan tema (`ThemeMode.light` / `ThemeMode.dark`) tersimpan permanen melalui `SharedPreferences` dengan kontras teks dan latar yang disesuaikan di seluruh halaman.
- **Ringkasan Sesi & Saran Kata AI**: `SessionCompleteSheet` menampilkan **seluruh huruf hasil deteksi** (tanpa pembatasan jumlah huruf) serta saran koreksi kata/spasi dari backend HTTPS. Pemilihan saran hanya memperbarui tampilan ringkasan sementara riwayat asli tetap utuh.
- **Riwayat Lokal & Gamifikasi**: Penyimpanan riwayat deteksi di SQLite (`DatabaseHelper` skema versi 4) bersama media foto/video lokal, sistem XP, streak harian, dan 5 lencana (*Terus Belajar*, *Bagus*, *Luar Biasa*, *Sempurna*, *Mustahil*).
- **Lokalisasi Dwi-Bahasa & Onboarding**: Mendukung bahasa Indonesia dan Inggris serta alur onboarding 4 langkah saat pertama kali digunakan.

---

## Arsitektur Singkat Pengenalan Huruf

```text
Foto / Upload Galeri
  -> Single decode + orientasi EXIF + konversi buffer grayscale
  -> StillImageHandDetector (MediaPipe IMAGE, numHands=1, timeout 15 detik)
       maksimal 4 percobaan: langsung -> padding tepi median 20% -> center-crop 80% -> center-crop 60%
  -> Dua crop persegi 64x64 (skala 1,06 & 1,14) + masking envelope tangan
  -> Ekstraksi 1.935 fitur V2 (atau 1.919 V1) + mirror-aware RBF SVM di Worker Isolate
  -> Kesepakatan pasangan + margin skor >= 0,25 (Foto) / >= 0,50 (Upload)

Video Live Kamera
  -> Feed adaptif MediaPipe LIVE_STREAM (sensor landmark dipetakan 0/90/180/270)
  -> Pasangkan buffer Y-plane dengan landmark dari frame yang sama
  -> Crop ROI langsung dari Y-plane resolusi asli + remap orientasi + aspect ratio
  -> Crop 64x64 + ekstraksi fitur + mirror-aware RBF SVM (gap >= 0,25)
  -> Stabilisasi StableSign (3/4 konsensus) -> rangkaian huruf sesi
```

Pada jalur Hybrid aktif, klasifikasi video memiliki jeda minimal `120 ms` dan menunggu proses sebelumnya selesai. Kecepatan aktual mengikuti waktu deteksi dan inferensi perangkat. `StableSign` menerima minimal tiga label sama dalam jendela maksimal empat hasil analisis. Huruf berbeda yang stabil dapat dicatat berikutnya. Dua callback tanpa tangan mengosongkan jendela dan membuka pengunci agar huruf yang sama dapat dicatat lagi.

Margin `0,50` dan `0,25` merupakan selisih skor keputusan SVM. Aplikasi mengembalikan `confidence: null` untuk hasil model ini.

### Komponen Vektor Fitur Hybrid GLCM V2 (1.935 Dimensi)

| Blok Fitur | Dimensi | Ringkasan Perhitungan |
| --- | ---: | --- |
| **HOG** | 1.764 | Histogram gradien berakar pada crop 64×64 (sel 8×8, blok 2×2, 9 bin, `L2-Hys`). |
| **Uniform LBP** | 40 | Histogram tekstur 10-bin pola seragam pada kuadran 2×2. |
| **GLCM Haralick** | 24 | Co-occurrence simetris 16 level, jarak `d=2`, 4 arah (`0°, 45°, 90°, 135°`) × 6 statistik. |
| **Hu Moments** | 7 | Tujuh momen bentuk log bertanda dari mask biner Otsu. |
| **Geometri Kontur** | 4 | Aspect ratio, solidity, extent, dan circularity kontur tangan. |
| **Rich Landmarks V2** | 96 | 42 koordinat `(x, y)` ternormalisasi + 10 jarak + 28 fitur pose lama + **16 fitur baru** (5 sudut sendi DIP, 5 sudut hook total, 6 rasio jangkauan & selisih jari). |
| **Total** | **1.935** | Diterima oleh `SvmHogModel` (tetap mendukung aset **1.919**, **1.867**, **1.815**, **1.764**, dan **52**). |

Penjelasan alur lengkap, retry detektor, worker isolate, pembobotan fitur, hingga format biner `SHG1` terdokumentasi di [Arsitektur dan Alur Sistem Hybrid](docs/ARSITEKTUR_DAN_ALUR_SISTEM_HYBRID.md).

---

## Model & Notebook Training

- **Lokasi Aset Model Runtime**: [`assets/models/svm_hog.bin.gz`](assets/models/svm_hog.bin.gz) (format biner `SHG1` terkompresi gzip, 24 kelas huruf `A`–`Y` tanpa `J`/`Z`, dikelola via **Git LFS**).
- **Isolate Inferensi**: [`SvmHogClassifier`](lib/services/svm_hog_classifier.dart) memuat aset model sekali lalu memproses seluruh klasifikasi gambar/luma di worker `Isolate` terpisah agar UI tetap responsif.
- **Training Colab** menggunakan [`TRAINING_SVM_HYBRID_GLCM_1935_COLAB.ipynb`](training/TRAINING_SVM_HYBRID_GLCM_1935_COLAB.ipynb). Dataset diperiksa dengan MediaPipe, di-crop, kemudian `raw_records` dibagi 80% latih dan 20% validasi dengan seed `42`. Setelah split, notebook melakukan augmentasi, ekstraksi fitur, `StandardScaler`, pembobotan fitur, dan pencarian enam konfigurasi RBF SVM. Konfigurasi dipilih berdasarkan macro-F1 validasi, kemudian model final dilatih pada seluruh data dan diekspor ke `svm_hog.bin.gz`. [Notebook Google Colab](https://colab.research.google.com/drive/1r-yoSG9pPkpKG_xlxxpsNmlUA-xIY9KN?usp=sharing)
- **Hasil evaluasi Hybrid GLCM V2 yang dipakai aplikasi** memakai `C=25.0` dan `gamma=0.0006`. Confusion matrix 24×24 memuat **5.551 benar dan 155 salah dari 5.706 sampel**, dengan **accuracy/micro-F1 97,28%** dan **macro-F1 97,33%**. Evaluasi menggunakan split validasi 20% berupa 2.853 gambar yang lolos MediaPipe beserta versi cerminnya. Model final di aplikasi memiliki **18.696 support vector** setelah pelatihan pada seluruh data. [Laporan hasil dan confusion matrix](docs/HASIL_TRAINING_MODEL_HYBRID_GLCM_V2.md)
- Jika setelah `git clone` berkas `assets/models/svm_hog.bin.gz` masih berupa pointer Git LFS atau perlu diperbarui, jalankan `git lfs pull` (pastikan `git-lfs` terpasang) atau jalankan notebook Colab tersebut lalu salin berkas `svm_hog.bin.gz` hasil ekspor ke folder [`assets/models/`](assets/models/).

Lihat pemisahan sumber aset dan lisensi pada [Sumber Aset dan Atribusi](THIRD_PARTY_ASSETS.md).

### Dataset pada hasil training V2

| Sumber | Gambar tersedia untuk 24 kelas | Dipindai | Lolos MediaPipe dan dipakai |
| --- | ---: | ---: | ---: |
| ASL Alphabet | 72.000 | 14.137 | 12.000 |
| Sign Language MNIST, CSV train | 27.455 | 22.026 | 2.202 |
| Foto kamera Fijri | 63 | 63 | 63 |
| **Total** | **99.518** | **36.226** | **14.265** |

Target pengumpulan ASL Alphabet adalah 500 gambar lolos per huruf dan MNIST 120 gambar lolos per huruf. MNIST 28×28 diperbesar ke 256×256 untuk deteksi. Gambar yang gagal dideteksi dilewati. Split menghasilkan 11.412 gambar latih dan 2.853 gambar validasi sebelum augmentasi. Latih menjadi 68.472 sampel (6×), validasi menjadi 5.706 sampel (asli dan cermin), dan pelatihan final menggunakan 85.590 sampel (14.265 × 6). Rincian sumber, jumlah per kelas, dan bukti prediksi tersedia dalam laporan hasil.

---

## Koreksi Kata & Spasi (Backend Autocorrect)

Saat **Latihan Bebas** diakhiri dengan 2 sampai 120 huruf, [`LlmAutocorrectService`](lib/services/llm_autocorrect_service.dart) mendaftarkan token instalasi anonim dan mengirim rangkaian huruf ke backend melalui HTTPS. Backend memvalidasi kuota instalasi (SQLite) dan meminta saran ke GPT (`gpt-6.2-sol`), lalu menampilkan hingga 3 pilihan koreksi jika statusnya `corrected`. Konfigurasi server, rate limit, dan cara deploy VPS dijelaskan di [Panduan Backend Autocorrect](backend/autocorrect/README.md).

---

## Menjalankan & Menguji Aplikasi

Jalankan dari root repositori yang berisi `pubspec.yaml`:

```bash
git lfs install
git clone https://github.com/rhmau1/PBL_SEMESTER5.git
cd PBL_SEMESTER5
git lfs pull
flutter pub get
flutter devices
flutter run -d ID_DEVICE
```

Pemeriksaan kode, pengujian backend, dan build APK otomatis dijalankan lewat GitHub Actions ([workflow CI/CD](.github/workflows/ci.yml) dengan **Git LFS**, Flutter `3.47.5`, Node.js `24`, Java `17`, dan unggahan artefak APK; serta [workflow Release](.github/workflows/release.yml) pada tag `v*`):

```bash
flutter analyze
flutter test
npm --prefix backend/autocorrect test
```

Detail kebutuhan SDK, versi paket terkunci, setup JDK/Android, dan langkah build APK dapat dilihat di [Panduan Kebutuhan Sistem](REQUIREMENTS.md).

---

## Struktur Repositori

```text
android/           Native Android, Gradle 9.3.1, bridge CameraX, dan StillImageHandLandmarker
assets/            Model SVM (assets/models/svm_hog.bin.gz), gambar panduan (signs/), badges/, logo/
backend/           Layanan HTTPS autocorrect berbasis Node.js + SQLite kuota & Docker Compose
docs/              Dokumentasi arsitektur teknis, alur deteksi Hybrid, dan laporan hasil training model
integration_test/  Skenario UI end-to-end pada perangkat Android fisik
lib/
  models/          Model data prediksi, riwayat, panduan pose, dan gamifikasi
  pages/           Halaman utama (Beranda, Deteksi, Kamus, Riwayat, Progres, Lencana, Panduan)
  providers/       State Riverpod untuk riwayat dan progres gamifikasi
  screens/         Kamera live/foto, Upload galeri, splash, dan onboarding
  services/        Ekstraksi fitur, worker SVM, detektor still image, database SQLite, autocorrect
  widgets/         Komponen UI, tema, lokalisasi, preview kamera, dan sheet hasil sesi
test/              Unit test dan widget test (ekstraksi fitur, regresi foto, UI, tema, DB)
training/          Notebook Google Colab training Hybrid GLCM SVM dan eksperimen perbandingan
pubspec.yaml       Konfigurasi aset dan batas versi dependensi
pubspec.lock       Versi dependensi hasil resolusi
```
