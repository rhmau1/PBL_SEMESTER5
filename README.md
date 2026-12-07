# LatihIsyarat

LatihIsyarat adalah aplikasi Flutter untuk belajar dan mengenali 24 huruf ASL statis, A sampai Y tanpa J dan Z. MediaPipe mencari tangan, lalu Hybrid RBF SVM mengklasifikasikan huruf dari 1.867 fitur. Deteksi ini berjalan di perangkat Android. Backend autocorrect meminta saran kata dan spasi dari GPT setelah Latihan Bebas diakhiri.

Dokumentasi ini mengikuti kode yang diperiksa pada 30 November 2026.

## Tim pengembang

| Nama | NIM | GitHub |
| --- | --- | --- |
| Fijriati Rahmatur Rizqi | 244107020069 | [rhmau1](https://github.com/rhmau1) |
| Mohammad Ariq Baihaqi | 244107020161 | [Ariqq16](https://github.com/Ariqq16) |
| Raymon Devtant | 2441020009 | [CresentCrysy](https://github.com/CresentCrysy) |
| Sahrul Ramadhani | 244107020058 | [SahrulRamadhani29](https://github.com/SahrulRamadhani29) |
| Silva Tria Alfares | 254107023001 | [silvatria](https://github.com/silvatria) |

## Fitur aplikasi

- Video untuk latihan bebas dan pengujian target huruf, dengan stabilisasi hasil melalui `StableSign`.
- Foto kamera dan Upload satu atau banyak gambar dari galeri. Pada Upload, foto yang ragu atau gagal diproses bisa diganti satu per satu.
- Kamus dan petunjuk pose huruf. Model klasifikasi aktif mencakup 24 huruf statis. J dan Z membutuhkan gerakan dan belum menjadi kelas model ini.
- Riwayat deteksi lokal memakai SQLite, termasuk media foto atau video yang disimpan oleh alur aplikasi.
- Progres belajar, XP, streak, dan lima lencana: Terus Belajar, Bagus, Luar Biasa, Sempurna, dan Mustahil.
- Onboarding empat langkah, pilihan bahasa Indonesia/Inggris, dan tampilan tema terang yang ditetapkan melalui `ThemeMode.light`.
- Koreksi kata dan spasi setelah latihan bebas. Pengguna masuk dengan Google saat meminta koreksi. Riwayat menyimpan rangkaian deteksi asli.

## Alur pengenalan huruf

```text
Foto kamera atau galeri
    -> decode dan koreksi orientasi EXIF
    -> MediaPipe menemukan 21 landmark tangan pada gambar berwarna
    -> dua crop persegi berdasarkan landmark
    -> grayscale, resize 28x28 lalu 64x64
    -> HOG + LBP + Hu Moments + geometri kontur + fitur landmark
    -> penyesuaian fitur dari mean/scale model
    -> RBF SVM, pemeriksaan hasil crop
    -> huruf diterima atau hasil belum yakin
```

Video memakai Y-plane dari frame kamera dan landmark terbaru. Pengajuan inferensi berjarak minimal 250 ms dan menunggu inferensi sebelumnya selesai. `StableSign` memancarkan huruf ketika minimal tiga dari empat hasil analisis terakhir sepakat.

| Fitur | Jumlah angka | Isi |
| --- | ---: | --- |
| HOG | 1.764 | Orientasi gradien pada gambar 64x64, sel 8x8, blok 2x2, 9 bin, L2-Hys. |
| Uniform LBP | 40 | Histogram tekstur 10 bin pada empat wilayah gambar. |
| Hu Moments | 7 | Momen bentuk dari mask biner. |
| Geometri kontur | 4 | Aspect ratio, solidity, extent, circularity. |
| Landmark | 52 | 42 koordinat X/Y ternormalisasi dan 10 jarak antartitik. |
| Total | 1.867 | Vektor masukan klasifikasi Hybrid. |

HOG dan LBP dihitung dari grayscale. Mask Otsu digunakan untuk Hu Moments dan geometri kontur. Lighting flattening, morfologi, dan connected components tersedia pada helper segmentasi, tetapi bukan rangkaian wajib Foto/Upload yang berhasil menggunakan landmark.

Foto kamera memeriksa kesepakatan label dua crop. Upload juga memeriksa margin skor minimal 0,5 dan mencoba contrast stretching bila crop awal berbeda. Margin skor SVM ini berbeda dari batas confidence umum 50%. Hasil Hybrid saat ini memakai `agreement` dan tidak menyediakan probabilitas confidence.

Implementasi lengkap, termasuk ROI, resize, normalisasi landmark, keputusan hasil, dan riwayat, dijelaskan dalam [arsitektur dan alur sistem](docs/ARSITEKTUR_DAN_ALUR_SISTEM_HYBRID.md).

## Model dan training

Model runtime adalah [`assets/models/svm_hog.bin.gz`](assets/models/svm_hog.bin.gz). Aset berformat SHG1/gzip ini berukuran 34.932.485 byte, menyimpan 5.501 support vectors, dan mendukung 24 kelas. [`SvmHogClassifier`](lib/services/svm_hog_classifier.dart) menjalankan inferensi pada Dart isolate untuk memisahkan pekerjaan model dari isolate UI.

[`Notebook Hybrid`](training/TRAINING_SVM_HYBRID_1867_COLAB.ipynb) memakai ASL Alphabet, seed 42, horizontal mirror, StandardScaler, dan pencarian dua kandidat RBF SVM dengan C=10 serta C=50. Kandidat dipilih dari macro-F1 validation, kemudian dilatih ulang pada semua fitur yang terkumpul. Fitur landmark diberi bobot 4 kali setelah scaling.

Notebook yang tercatat tidak menyimpan output training atau manifest yang mengikat ekspornya dengan aset runtime. Nilai C pemenang dan metrik training model aktif belum dibuktikan oleh berkas tersebut. Model biner juga tidak menyimpan C. Sumber gambar Kamus dan sumber training harus dibedakan, lihat [atribusi aset](THIRD_PARTY_ASSETS.md).

## Saran kata dan spasi

Saat Latihan Bebas diakhiri dengan minimal dua huruf, Flutter mengirim rangkaian huruf ke backend melalui HTTPS. Backend membatasi kuota memakai token instalasi anonim dan meminta saran dari GPT-6.2 Sol dengan prompt dari `main`. Aplikasi menampilkan saran jika GPT mengembalikan koreksi. Pengguna bisa mengetuk saran untuk menerapkannya.

API key GPT disimpan di VPS. Cara build dan batas kuota ada di [panduan backend](backend/autocorrect/README.md).

## Hasil uji foto di Vivo

Uji melalui Upload pada Vivo 1918, tanggal 30 November 2026:

| Set | Total foto | Benar | Salah | Belum yakin | Tangan tidak terdeteksi | Benar dari seluruh foto |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Foto pribadi | 73 | 41 | 25 | 7 | 0 | 56,16% |
| Foto Drive | 24 | 11 | 5 | 1 | 7 | 45,83% |

Kedua set pernah digunakan untuk evaluasi dan perbaikan. Nilai ini mengukur hasil pada foto yang sama, bukan akurasi pada test baru yang independen. [Laporan hasil per foto](docs/HASIL_UJI_VIVO_20261130.md) memuat pembanding, sumber bukti, dan batas hasilnya.

## Menjalankan aplikasi

Jalankan perintah dari root repo yang berisi `pubspec.yaml`:

```bash
git clone https://github.com/rhmau1/PBL_SEMESTER5.git
cd PBL_SEMESTER5
flutter pub get
flutter devices
flutter run -d ID_DEVICE
```

Ganti `ID_DEVICE` dengan ID perangkat Android. Untuk mengaktifkan koreksi, sertakan alamat HTTPS backend.

```bash
flutter run -d ID_DEVICE --dart-define=AUTOCORRECT_BASE_URL=https://HOST_BACKEND
```

CI menetapkan Flutter 3.47.5. Konfigurasi proyek menggunakan Gradle 9.3.1, deklarasi AGP 9.1.0, target kompilasi Java/Kotlin 17, dan Android minimum API 24. SDK/NDK mengikuti versi Flutter yang digunakan. Versi package yang terpasang dicatat pada `pubspec.lock`.

[Panduan kebutuhan sistem](REQUIREMENTS.md) menjelaskan setup JDK, versi dependensi, dan cara build APK.

## Pengujian dan cakupan PBL

| Bidang | Implementasi dalam proyek |
| --- | --- |
| Pemrograman bergerak | Flutter, Riverpod, SQLite, plugin kamera, bridge preview CameraX, dan gamifikasi. |
| Pembelajaran mesin | Hybrid RBF SVM, StandardScaler, notebook perbandingan metode, serta inferensi Dart. |
| Pengolahan citra dan visi komputer | Orientasi gambar, grayscale, ROI MediaPipe, crop, resize, dan ekstraksi fitur. |
| Penjaminan mutu perangkat lunak | Unit/widget test, pengujian native Espresso, integration test, dan GitHub Actions. |

CI menjalankan `flutter pub get`, `flutter analyze`, dan `flutter test`. [Integration test perangkat fisik](integration_test/ui_journey_physical_test.dart) berisi enam `testWidgets` yang mencakup onboarding, navigasi deteksi, kamus, riwayat, progres, dan mode latihan. Keberadaan suite ini tidak menyatakan semua pemeriksaan sedang lulus atau seluruh jalur inferensi sudah diuji pada perangkat.

## Struktur repo

```text
android/           Native Android, Gradle, bridge CameraX, dan MediaPipe IMAGE
assets/            Model SVM, gambar panduan, lencana, dan maskot
backend/           Layanan koreksi teks dan kuota per instalasi
docs/              Arsitektur teknis dan laporan uji Vivo
integration_test/  Skenario UI pada perangkat fisik
lib/models/        Model data hasil, riwayat, dan gamifikasi
lib/pages/         Halaman utama aplikasi
lib/providers/     State riwayat dan progres
lib/screens/       Deteksi, Upload, splash, dan onboarding
lib/services/      Inferensi, deteksi tangan, database, dan koreksi teks
lib/widgets/       Komponen UI dan lokalisasi
test/              Unit test dan widget test
training/          Notebook training/perbandingan model anggota tim
pubspec.yaml       Batas dependensi dan deklarasi aset
pubspec.lock       Versi dependensi hasil resolusi
```
