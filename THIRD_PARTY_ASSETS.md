# Sumber aset dan atribusi LatihIsyarat

Dokumen ini memisahkan sumber gambar panduan, model deteksi tangan, dan model klasifikasi huruf. Ketiganya mempunyai fungsi serta asal yang berbeda.

## 1. Gambar panduan alfabet

Folder [`assets/signs/`](assets/signs/) berisi 24 gambar PNG, huruf A sampai Y tanpa J dan Z. Aplikasi memakainya sebagai contoh pose pada Kamus dan panduan huruf.

Catatan atribusi proyek menyatakan gambar tersebut dipotong dari `amer_sign2.png` dalam [Sign Language MNIST oleh Datamunge](https://www.kaggle.com/datasets/datamunge/sign-language-mnist), dengan lisensi dataset CC0: Public Domain. Sumber gambar panduan ini tidak membuktikan bahwa model Hybrid aktif dilatih menggunakan dataset yang sama.

Huruf J dan Z memerlukan gerakan dan tidak menjadi kelas pada model statis aktif. Gambar panduan serta deskripsi huruf tidak menambah kelas model.

## 2. MediaPipe Hand Landmarker

Aplikasi menggunakan Google MediaPipe Hand Landmarker melalui plugin `hand_landmarker` untuk video dan MediaPipe Tasks Vision native untuk Foto/Upload. Native bridge merujuk aset `hand_landmarker.task` yang disediakan plugin.

- [Dokumentasi Hand Landmarker](https://developers.google.com/edge/mediapipe/solutions/vision/hand_landmarker).
- [Lisensi kode MediaPipe, Apache License 2.0](https://github.com/google-ai-edge/mediapipe/blob/master/LICENSE).

MediaPipe menyediakan landmark tangan. Pipeline klasifikasi aplikasi memakai 21 pasangan X/Y, lalu menghitung 42 koordinat ternormalisasi dan 10 jarak. Koordinat Z serta sudut tidak dimasukkan ke 52 fitur tersebut. MediaPipe menentukan lokasi dan geometri tangan, sedangkan SVM menentukan huruf.

## 3. Model Hybrid RBF SVM aktif

| Identitas | Nilai dari aset |
| --- | --- |
| Berkas | [`assets/models/svm_hog.bin.gz`](assets/models/svm_hog.bin.gz) |
| Ukuran terkompresi | 34.932.485 byte, sekitar 34,93 MB |
| Format biner | SHG1, dibungkus gzip |
| Jumlah fitur | 1.867, gabungan HOG, Uniform LBP, Hu Moments, geometri kontur, dan landmark X/Y |
| Jumlah kelas | 24 huruf statis |
| Support vectors | 5.501 |
| SHA-256 | `f8945f3efaf625f0c84c0936698668e33997465ec5b1d30a21074b0885c7ec8d` |

Kode training dan integrasi model dikembangkan dalam proyek LatihIsyarat. File runtime ini berupa parameter SVM biner, bukan file `.joblib` atau model CNN/TFLite.

### Sumber data yang terlihat pada notebook

Notebook [`TRAINING_SVM_HYBRID_1867_COLAB.ipynb`](training/TRAINING_SVM_HYBRID_1867_COLAB.ipynb) mengunduh [ASL Alphabet oleh grassknoted](https://www.kaggle.com/datasets/grassknoted/asl-alphabet), mengambil 24 kelas, dan secara default menambahkan horizontal mirror. Notebook juga menyediakan `EXTERNAL_TRAIN_DIR`, yang kosong pada konfigurasi tersimpan.

Notebook yang tercatat tidak menyimpan output training atau manifest yang menghubungkan ekspornya dengan hash model aktif. Karena itu asal dataset, nilai C pemenang, dan metrik training aset aktif belum ditetapkan sebagai fakta hanya dari notebook tersebut. Riwayat sumber data perlu dibedakan dari hasil yang benar-benar terbukti pada berkas model dan pengujian aplikasi.

Lisensi dataset mengikuti sumber dataset masing-masing. Atribusi Sign Language MNIST untuk gambar panduan tidak otomatis menjadi atribusi dataset training Hybrid. [Dokumentasi arsitektur](docs/ARSITEKTUR_DAN_ALUR_SISTEM_HYBRID.md) mencatat konfigurasi notebook dan batas bukti yang tersedia.

## 4. Lencana dan maskot

Aset yang dicatat proyek sebagai karya tim:

- `assets/badges/keep_learning.svg`
- `assets/badges/good.svg`
- `assets/badges/excellent.svg`
- `assets/badges/perfect.svg`
- `assets/badges/impossible.svg`
- `assets/logo/signy_maskot.svg`

Aset ini digunakan pada tampilan lencana, onboarding, dan identitas aplikasi.

## 5. Ikon dan tipografi

Ikon UI memakai Material Icons dari Flutter. Tema aplikasi menyatakan `fontFamily: 'Roboto'` dan tidak mendeklarasikan file font kustom pada `pubspec.yaml`.

- [Material Design Icons dari Google](https://github.com/google/material-design-icons), Apache License 2.0.
- [Lisensi Roboto pada repositori googlefonts/roboto-2](https://github.com/googlefonts/roboto-2/blob/main/LICENSE), Apache License 2.0.

Daftar ini mencatat atribusi aset yang dibahas di sini. Dependensi Flutter dan Android tetap mempunyai lisensi masing-masing pada distribusi paketnya.
