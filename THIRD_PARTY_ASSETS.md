# Sumber Aset dan Atribusi LatihIsyarat

Dokumen ini memisahkan asal dan lisensi gambar panduan, model deteksi titik tangan, model klasifikasi huruf, aset vektor UI, serta ikon/tipografi dalam aplikasi.

---

## 1. Gambar Panduan Alfabet

- **Lokasi**: [`assets/signs/`](assets/signs/) (`a.png` sampai `y.png`, tanpa `j.png` dan `z.png`).
- **Penggunaan**: Contoh visual pose tangan pada halaman Kamus dan panduan pose huruf.
- **Atribusi**: Gambar dipotong dari `amer_sign2.png` pada dataset [Sign Language MNIST oleh Datamunge](https://www.kaggle.com/datasets/datamunge/sign-language-mnist) berlisensi **CC0: Public Domain**.
- **Catatan**: Huruf **J** dan **Z** membutuhkan gerakan dinamis sehingga tidak menjadi kelas pada model statis dan hanya disertai instruksi deskriptif di Kamus. Sumber gambar panduan terpisah dari sumber dataset training SVM.

---

## 2. MediaPipe Hand Landmarker

Aplikasi memanfaatkan **Google MediaPipe Hand Landmarker** melalui dua jalur resmi:
1. **Stream Video Live**: Plugin Flutter [`hand_landmarker`](https://pub.dev/packages/hand_landmarker) (`^3.1.0`, mode `LIVE_STREAM`).
2. **Foto & Upload Galeri**: Dependensi Android native `com.google.mediapipe:tasks-vision:0.10.29` melalui [`StillImageHandLandmarker.kt`](android/app/src/main/kotlin/com/example/sign_language/StillImageHandLandmarker.kt) (`RunningMode.IMAGE`), menggunakan aset model `hand_landmarker.task` bawaan plugin.

Referensi dan lisensi:
- [Dokumentasi MediaPipe Hand Landmarker](https://developers.google.com/edge/mediapipe/solutions/vision/hand_landmarker)
- [Lisensi MediaPipe (Apache License 2.0)](https://github.com/google-ai-edge/mediapipe/blob/master/LICENSE)

Dari 21 titik `(x, y)` MediaPipe, aplikasi menghitung hingga **96 fitur geometris** pada skema V2 (atau 80 fitur pada V1 / 52 fitur pada model lama), termasuk normalisasi pusat pergelangan tangan, rasio kelurusan jari, sudut tekukan PIP/DIP/hook, topologi ibu jari terhadap buku jari, dan jangkauan jari relatif panjang telapak.

---

## 3. Model Klasifikasi Hybrid GLCM RBF SVM

| Atribut | Spesifikasi |
| --- | --- |
| **Lokasi aset runtime** | [`assets/models/svm_hog.bin.gz`](assets/models/svm_hog.bin.gz) |
| **Format biner** | Header `SHG1` dibungkus gzip (`StandardScaler` + parameter RBF SVC) |
| **Dimensi aset aktif** | **1.935 (Hybrid GLCM V2)** |
| **Dimensi lain yang didukung kode** | 1.919 (Hybrid GLCM V1), 1.867 (Hybrid), 1.815 (Multimodal), 1.764 (HOG), 52 (Landmark) |
| **Jumlah kelas** | 24 huruf statis (`A`–`Y` tanpa `J` dan `Z`) |
| **Sumber notebook training** | [`training/TRAINING_SVM_HYBRID_GLCM_1935_COLAB.ipynb`](training/TRAINING_SVM_HYBRID_GLCM_1935_COLAB.ipynb) |

### Sumber Dataset Training pada Notebook

Hasil training V2 menggunakan **12.000 gambar ASL Alphabet**, **2.202 gambar Sign Language MNIST dari CSV train**, dan **63 foto kamera Fijri**. Ketiganya lolos deteksi MediaPipe sebelum menjadi data training. Sumber publiknya adalah [ASL Alphabet (grassknoted)](https://www.kaggle.com/datasets/grassknoted/asl-alphabet) dan [Sign Language MNIST (Datamunge)](https://www.kaggle.com/datasets/datamunge/sign-language-mnist).

Notebook mengambil ASL Alphabet melalui `kagglehub` dengan fallback `debashishsau/aslamerican-sign-language-aplhabet-dataset` atau ZIP lokal. Foto kamera dibaca dari `EXTERNAL_TRAIN_DIR`, yang perlu diisi untuk memakai sumber tersebut. Arsip sumber kamera tersedia di [folder Drive Fijri](https://drive.google.com/drive/folders/1vmExj5M-DXXhLHRwkiEyGjRqCwhDi-UE). Dataset mengikuti lisensi dan izin masing-masing sumber. Jumlah pemindaian, kuota, dan pembagian data dijelaskan dalam [laporan training V2](docs/HASIL_TRAINING_MODEL_HYBRID_GLCM_V2.md).

---

## 4. Lencana dan Maskot (Karya Tim)

Aset vektor SVG yang dibuat oleh tim LatihIsyarat untuk fitur gamifikasi, onboarding, dan branding:
- [`assets/badges/keep_learning.svg`](assets/badges/keep_learning.svg)
- [`assets/badges/good.svg`](assets/badges/good.svg)
- [`assets/badges/excellent.svg`](assets/badges/excellent.svg)
- [`assets/badges/perfect.svg`](assets/badges/perfect.svg)
- [`assets/badges/impossible.svg`](assets/badges/impossible.svg)
- [`assets/logo/signy_maskot.svg`](assets/logo/signy_maskot.svg)

---

## 5. Ikon dan Tipografi

- **Ikon UI**: Material Icons bawaan Flutter ([Material Design Icons](https://github.com/google/material-design-icons), Apache License 2.0).
- **Tipografi**: `Roboto` bawaan tema Flutter ([Google Fonts Roboto](https://github.com/googlefonts/roboto-2/blob/main/LICENSE), Apache License 2.0) tanpa file font kustom di `pubspec.yaml`.
