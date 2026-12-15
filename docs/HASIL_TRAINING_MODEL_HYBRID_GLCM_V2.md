# Laporan Hasil Training Model Hybrid GLCM RBF SVM V2 (1.935 Fitur)

Dokumen ini merangkum hasil pelatihan dan evaluasi model klasifikasi **24 huruf ASL statis** (`A`–`Y` tanpa `J` dan `Z`) menggunakan skema **Hybrid GLCM RBF SVM V2 (1.935 dimensi)**.

Model aktif aplikasi tersimpan di `assets/models/svm_hog.bin.gz`. Confusion matrix dalam laporan ini adalah **hasil evaluasi Hybrid GLCM V2 yang dipakai aplikasi**, pada split validasi 20% dari gambar yang lolos MediaPipe. Model final aplikasi di-fit pada seluruh data setelah pemilihan konfigurasi.

- **Notebook Google Colab**: [LatihIsyarat — Training Hybrid GLCM V2 (Colab)](https://colab.research.google.com/drive/1r-yoSG9pPkpKG_xlxxpsNmlUA-xIY9KN?usp=sharing)
- **Salinan Notebook di Repositori**: [`training/TRAINING_SVM_HYBRID_GLCM_1935_COLAB.ipynb`](../training/TRAINING_SVM_HYBRID_GLCM_1935_COLAB.ipynb)
- **Artefak Model Bundled**: [`assets/models/svm_hog.bin.gz`](../assets/models/svm_hog.bin.gz) (format `SHG1`, dikelola via Git LFS)
- **Arsitektur Pipeline Terkait**: [`docs/ARSITEKTUR_DAN_ALUR_SISTEM_HYBRID.md`](ARSITEKTUR_DAN_ALUR_SISTEM_HYBRID.md)
- **Confusion matrix lengkap (15 Desember 2026)**: [Matriks 24×24 dan laporan hasil](#62-confusion-matrix-lengkap-15-desember-2026).

---

## 1. Ringkasan Eksekutif

| Metrik / Atribut | Nilai Hasil Training |
| --- | --- |
| **Model & Kernel** | Support Vector Classifier (`SVC`, `kernel='rbf'`, `class_weight='balanced'`) |
| **Hyperparameter Terbaik** | `C = 25.0`, `gamma = 0.0006` |
| **Dimensi Fitur** | **1.935** (`1.764` HOG + `40` LBP + `24` GLCM + `7` Hu + `4` Kontur + `96` Rich Landmarks V2) |
| **Total Sampel Mentah Terdeteksi** | **14.265 gambar** (dari **36.226 gambar** yang dipindai di 3 sumber data) |
| **Ukuran Split Latih (80% + augmentasi 6×)** | **68.472 × 1.935** (dari `11.412` gambar mentah) |
| **Ukuran Split Validasi (20% + cermin 2×)** | **5.706 × 1.935** (dari `2.853` gambar mentah) |
| **Akurasi / Micro-F1 Validasi** | **97,28%** (`5.551 / 5.706` sampel) |
| **Macro F1-Score Validasi** | **97,33%** (`0.973`; Macro Precision `0.974`, Macro Recall `0.973`) |
| **Weighted Avg (Precision / Recall / F1)** | `0.973` / `0.973` / `0.973` |
| **Dataset Retrain Model Final (100% + augmentasi 6×)** | **85.590 × 1.935** (dari `14.265` gambar mentah) |
| **Total Support Vectors Model Final** | **18.696 SV** (terverifikasi pada header biner `SHG1`) |
| **Ukuran Berkas Ekspor (`svm_hog.bin.gz`)** | **105.672.784 bytes** (~100,78 MiB gzip; `146.443.872` bytes tak terkompresi) |

---

## 2. Pengumpulan Dataset & Tingkat Deteksi MediaPipe

Pelatihan menggabungkan **tiga sumber data** yang seluruhnya disaring terlebih dahulu oleh detektor **MediaPipe Hand Landmarker** (`num_hands=1`, `min_hand_detection_confidence=0.25`) dengan mekanisme 3 tahap (`_detect_hand_robust`: deteksi langsung → padding tepi `25%` → padding + CLAHE kontras):

| Sumber Data | Target / Cakupan | Terdeteksi | Dipindai | Total Pool | Tingkat Deteksi (dari Dipindai) |
| --- | --- | ---: | ---: | ---: | ---: |
| **ASL_Alphabet** | Target `500` gambar/huruf (`A`–`Y` tanpa `J`/`Z`) | **12.000** | 14.137 | 72.000 | **84,88%** |
| **Sign_MNIST_Upright** | Target `120` gambar/huruf (`sign_mnist_train.csv`, 28×28 → 256×256) | **2.202** | 22.026 | 27.455 | **10,00%** |
| **Camera_HP** | Seluruh foto kamera HP pribadi (`EXTERNAL_TRAIN_DIR`, 2–4 foto/huruf) | **63** | 63 | 63 | **100,00%** |
| **Total Gabungan** | **24 kelas huruf statis** | **14.265** | **36.226** | **99.518** | **39,38%** |

### 2.1 Rincian Deteksi Per Huruf

| Huruf | ASL Alphabet (Terdeteksi / Dipindai / 3.000) | Sign MNIST Upright (Terdeteksi / Dipindai / Pool) | Camera HP (Terdeteksi / Dipindai) | Total Sampel Mentah (`raw_records`) |
| :---: | :---: | :---: | :---: | ---: |
| **A** | 500 / 633 / 3.000 | 120 / 273 / 1.126 | 2 / 2 | **622** |
| **B** | 500 / 648 / 3.000 | 120 / 433 / 1.010 | 2 / 2 | **622** |
| **C** | 500 / 576 / 3.000 | 56 / 1.144 / 1.144 | 3 / 3 | **559** |
| **D** | 500 / 563 / 3.000 | 120 / 446 / 1.196 | 3 / 3 | **623** |
| **E** | 500 / 628 / 3.000 | 120 / 522 / 957 | 2 / 2 | **622** |
| **F** | 500 / 503 / 3.000 | 120 / 683 / 1.204 | 2 / 2 | **622** |
| **G** | 500 / 531 / 3.000 | 112 / 1.090 / 1.090 | 3 / 3 | **615** |
| **H** | 500 / 565 / 3.000 | 119 / 1.013 / 1.013 | 2 / 2 | **621** |
| **I** | 500 / 589 / 3.000 | 120 / 265 / 1.162 | 2 / 2 | **622** |
| **K** | 500 / 530 / 3.000 | 81 / 1.114 / 1.114 | 3 / 3 | **584** |
| **L** | 500 / 541 / 3.000 | 110 / 1.241 / 1.241 | 3 / 3 | **613** |
| **M** | 500 / 665 / 3.000 | 120 / 928 / 1.055 | 3 / 3 | **623** |
| **N** | 500 / 849 / 3.000 | 120 / 851 / 1.151 | 2 / 2 | **622** |
| **O** | 500 / 591 / 3.000 | 120 / 916 / 1.196 | 2 / 2 | **622** |
| **P** | 500 / 638 / 3.000 | 53 / 1.088 / 1.088 | 3 / 3 | **556** |
| **Q** | 500 / 622 / 3.000 | 57 / 1.279 / 1.279 | 3 / 3 | **560** |
| **R** | 500 / 541 / 3.000 | 71 / 1.294 / 1.294 | 3 / 3 | **574** |
| **S** | 500 / 532 / 3.000 | 115 / 1.199 / 1.199 | 3 / 3 | **618** |
| **T** | 500 / 592 / 3.000 | 53 / 1.186 / 1.186 | 4 / 4 | **557** |
| **U** | 500 / 553 / 3.000 | 5 / 1.161 / 1.161 | 2 / 2 | **507** |
| **V** | 500 / 536 / 3.000 | 61 / 1.082 / 1.082 | 2 / 2 | **563** |
| **W** | 500 / 554 / 3.000 | 16 / 1.225 / 1.225 | 2 / 2 | **518** |
| **X** | 500 / 597 / 3.000 | 93 / 1.164 / 1.164 | 4 / 4 | **597** |
| **Y** | 500 / 560 / 3.000 | 120 / 429 / 1.118 | 3 / 3 | **623** |
| **Total** | **12.000 / 14.137 / 72.000** | **2.202 / 22.026 / 27.455** | **63 / 63** | **14.265** |

### 2.2 Catatan Karakteristik Deteksi Dataset

- **ASL_Alphabet** mencapai kuota **500 gambar/huruf** pada seluruh 24 kelas. `N` membutuhkan pemindaian terbanyak, yaitu **849** gambar, disusul `M` **665** dan `B` **648**. `F` membutuhkan pemindaian paling sedikit, yaitu **503** gambar. Angka ini dihitung sampai kuota setiap kelas terpenuhi.
- **Sign_MNIST_Upright** berasal dari citra grayscale `28×28` yang diperbesar ke `256×256` untuk deteksi. Jumlah lolosnya **2.202 dari 22.026 gambar dipindai (10,00%)**. `U` hanya meloloskan **5/1.161**, `W` **16/1.225**, `P` **53/1.088**, `T` **53/1.186**, `C` **56/1.144**, dan `Q` **57/1.279**. Sepuluh huruf (`A, B, D, E, F, I, M, N, O, Y`) mencapai kuota penuh 120 gambar.
- **Camera_HP**: Seluruh **63 foto kamera HP pribadi (100%)** berhasil dideteksi pada seluruh 24 kelas (masing-masing 2–4 foto per huruf).

---

## 3. Alur Pembagian Data dan Augmentasi

Pemisahan data memakai `train_test_split`, rasio **80:20**, `stratify=labels_raw`, dan `random_state=42` pada level `raw_records` **sebelum** augmentasi cermin, augmentasi kamera, dan ekstraksi fitur. Semua turunan augmentasi suatu gambar mengikuti subset asalnya.

```mermaid
flowchart LR
    RAW["14.265 Citra Mentah Terdeteksi MediaPipe"] --> SPLIT["Stratified Split 80:20 (seed=42)"]

    SPLIT -->|"80% Latih (11.412 citra)"| AUGTR["Mirror 2x + 2 Rotasi Kamera (+-12 deg, +-24 deg) + Blur/Kontras/Jitter"]
    AUGTR --> XTR["X_tr: (68.472, 1.935) -> Fit StandardScaler + Grid Search RBF SVM"]

    SPLIT -->|"20% Validasi (2.853 citra)"| AUGVAL["Mirror 2x Saja (Tanpa Augmentasi Kamera)"]
    AUGVAL --> XVAL["X_val: (5.706, 1.935) -> Evaluasi Validasi (Best: 97,28%)"]

    XTR -->|"Kunci C=25.0, gamma=0.0006"| FULL["Retrain 100% Data (14.265 x 6 = 85.590 sampel)"]
    FULL --> EXPORT["Ekspor SHG1: svm_hog.bin.gz (18.696 SV, 105.672.784 bytes)"]
```

`StandardScaler` di-fit pada fitur latih. Setelah standardisasi, `block_weights_1935` mengalikan setiap blok fitur sebelum pelatihan RBF SVM.

- `HOG [0:1764]`: **`0.25`**
- `Uniform LBP 2×2 [1764:1804]`: **`0.80`**
- `GLCM [1804:1828]`: **`2.20`** (tekstur kulit/ruas jari)
- `Hu Moments + Geometri Kontur [1828:1839]`: **`0.70`**
- `42 Koordinat Landmark Ternormalisasi (nx, ny) [1839:1881]`: **`1.60`**
- `54 Fitur Geometri [1881:1935]`: **`5.50`** (jarak, sudut PIP/DIP, hook total, rasio jangkauan jari, dan basis telapak)

Setiap gambar latih menghasilkan enam sampel, yaitu asli, cermin, dua variasi kamera, serta cermin kedua variasi itu. Sudut variasi diambil acak dalam rentang ±12° dan ±24°. Intensitas diubah dengan alpha 0,75–1,22 dan beta −18–18, lalu Gaussian blur 3×3 sigma 0,7 dan jitter landmark sigma 0,006. Validasi menghasilkan dua sampel per gambar, yaitu asli dan cermin.

Notebook training memakai crop margin **1,08** dan fallback deteksi langsung → padding replicate 25% → padding dengan CLAHE. Aplikasi memakai dua margin **1,06/1,14**, serta fallback foto langsung → padding median 20% → center-crop 80% → center-crop 60%. Keduanya menghasilkan input crop 64×64 dan skema fitur V2.

Konfigurasi bawaan notebook mengosongkan `EXTERNAL_TRAIN_DIR`. Isi path folder 63 foto kamera Fijri untuk memakai ketiga sumber pada laporan ini. Nama fungsi `extract_hybrid_glcm_1919` dipertahankan dari versi lama, sedangkan output V2 berisi **1.935 fitur**.

---

## 4. Hasil Grid Search Hyperparameter RBF SVM

Pencarian enam konfigurasi dilakukan pada `X_tr` (`68.472` sampel) dan dievaluasi pada `X_val` (`5.706` sampel) untuk `C ∈ {5.0, 10.0, 25.0}` dan `gamma ∈ {'scale', 0.0006}`. Model dipilih berdasarkan **macro-F1 validasi**. Setiap kandidat memakai `SVC(kernel='rbf', class_weight='balanced')`.

| `C` | `gamma` | Validation Accuracy | Validation Macro F1 | Prediksi Benar / Total | Status |
| ---: | :---: | ---: | ---: | :---: | --- |
| `5.0` | `scale` | `97,16%` | `97,21%` | 5.544 / 5.706 | Kandidat |
| `5.0` | `0.0006` | `97,23%` | `97,27%` | 5.548 / 5.706 | Kandidat |
| `10.0` | `scale` | `97,20%` | `97,24%` | 5.546 / 5.706 | Kandidat |
| `10.0` | `0.0006` | `97,25%` | `97,29%` | 5.549 / 5.706 | Kandidat |
| `25.0` | `scale` | `97,23%` | `97,28%` | 5.548 / 5.706 | Kandidat |
| **`25.0`** | **`0.0006`** | **`97,28%`** | **`97,33%`** | **5.551 / 5.706** | **Model Terbaik (Terpilih)** |

**Temuan utama grid search:**
1. Nilai eksplisit **`gamma = 0.0006`** secara konsisten mengungguli `gamma = 'scale'` pada seluruh nilai `C` (`5.0`, `10.0`, dan `25.0`).
2. Peningkatan nilai **`C`** dari `5.0` → `10.0` → `25.0` memberi kenaikan akurasi dan macro-F1 pada konfigurasi yang diuji. Nilai terpilih mencapai **`97,28%`** akurasi dan **`97,33%`** macro-F1 (`155` kesalahan dari `5.706` sampel validasi).

---

## 5. Laporan Evaluasi Per-Huruf (`C=25.0, gamma=0.0006`)

Berikut metrik klasifikasi pada himpunan validasi (`5.706` sampel), dilengkapi jumlah **Support Vectors (`n_support_`)** per kelas pada model final `assets/models/svm_hog.bin.gz`.

| Huruf | Precision | Recall | F1-Score | Support (Val) | Support Vectors (Model Final) | Catatan Performa |
| :---: | ---: | ---: | ---: | ---: | ---: | --- |
| **A** | 0.976 | 0.984 | 0.980 | 248 | 925 | Tinggi |
| **B** | 0.992 | 0.984 | 0.988 | 248 | 278 | Tinggi (SV paling sedikit) |
| **C** | 0.974 | 0.991 | 0.982 | 224 | 641 | Tinggi |
| **D** | 0.950 | 0.984 | 0.967 | 250 | 1.149 | Baik |
| **E** | 0.976 | 0.984 | 0.980 | 248 | 728 | Tinggi |
| **F** | **1.000** | 0.992 | **0.996** | 248 | 395 | Sangat tinggi (`precision = 1.000`) |
| **G** | 0.968 | 0.976 | 0.972 | 246 | 804 | Baik |
| **H** | 0.964 | 0.976 | 0.970 | 248 | 855 | Baik |
| **I** | 0.992 | 0.976 | 0.984 | 248 | 679 | Tinggi |
| **K** | 0.975 | 0.983 | 0.979 | 234 | 471 | Baik |
| **L** | 0.992 | 0.967 | 0.979 | 246 | 464 | Baik |
| **M** | 0.902 | 0.952 | 0.926 | 250 | **1.756** | Terendah kedua (tumpang tindih dengan `N`) |
| **N** | 0.934 | 0.911 | **0.922** | 248 | **1.688** | Terendah (tumpang tindih dengan `M`) |
| **O** | 0.945 | 0.968 | 0.957 | 250 | 1.154 | Baik |
| **P** | 0.986 | 0.982 | 0.984 | 222 | 681 | Tinggi |
| **Q** | 0.991 | 0.951 | 0.970 | 224 | 824 | Baik |
| **R** | 0.982 | 0.974 | 0.978 | 230 | 837 | Baik |
| **S** | 0.960 | 0.960 | 0.960 | 248 | 944 | Baik |
| **T** | 0.982 | 0.982 | 0.982 | 222 | 634 | Tinggi |
| **U** | **1.000** | **1.000** | **1.000** | 202 | 514 | **Sempurna (`1.000` di semua metrik)** |
| **V** | 0.991 | 0.956 | 0.973 | 226 | 590 | Baik |
| **W** | 0.971 | 0.981 | 0.976 | 208 | 305 | Baik |
| **X** | 0.966 | 0.950 | 0.958 | 238 | 752 | Baik |
| **Y** | **1.000** | 0.992 | **0.996** | 250 | 628 | Sangat tinggi (`precision = 1.000`) |
| **Accuracy / Ringkasan** | — | — | **0.973** | **5.706** | **18.696** | **`97,28%` exact accuracy** |
| **Macro Avg** | **0.974** | **0.973** | **0.973** | **5.706** | rata-rata 779,0 | **`97,33%` exact macro F1** |
| **Weighted Avg** | **0.973** | **0.973** | **0.973** | **5.706** | — | — |

### 5.1 Pengelompokan Performa Kelas

- **Sempurna (`F1 = 1,000`)**: **`U`** (`202/202` tepat). *(Catatan: `U` memiliki sampel validasi paling sedikit di antara seluruh kelas karena hanya `5` sampel `Sign_MNIST_Upright` yang terdeteksi di luar `500` `ASL_Alphabet` + `2` `Camera_HP`.)*
- **Sangat Tinggi (`F1 >= 0,990`)**: **`F`** (`0,996`), **`Y`** (`0,996`) — keduanya mencatat **precision `1,000`**.
- **Tinggi (`0,980 <= F1 < 0,990`)**: **`B`** (`0,988`), **`I`** (`0,984`), **`P`** (`0,984`), **`C`** (`0,982`), **`T`** (`0,982`), **`A`** (`0,980`), **`E`** (`0,980`).
- **Baik (`0,950 <= F1 < 0,980`)**: **`K`** (`0,979`), **`L`** (`0,979`), **`R`** (`0,978`), **`W`** (`0,976`), **`V`** (`0,973`), **`G`** (`0,972`), **`H`** (`0,970`), **`Q`** (`0,970`), **`D`** (`0,967`), **`S`** (`0,960`), **`X`** (`0,958`), **`O`** (`0,957`).
- **Perlu Perhatian (`F1 < 0,950`)**: **`M`** (`F1 = 0,926`, precision `0,902`) dan **`N`** (`F1 = 0,922`, recall `0,911`).

---

## 6. Analisis Confusion Pasangan Huruf Kritis

Tabel berikut merinci 10 pasangan aktual–prediksi yang dicetak pada laporan run. Hitungan berasal dari matriks validasi:

| Pasangan (`Aktual -> Prediksi`) | Jumlah Salah / Total Kelas Aktual | Persentase Salah | Interpretasi |
| :---: | :---: | ---: | --- |
| **`N -> M`** | **16 / 248** | **6,45%** | Jumlah kesalahan terbesar untuk satu pasangan pada matriks ini. |
| **`M -> N`** | **8 / 250** | **3,20%** | Bersama `N -> M`, pasangan dua arah berjumlah **24 kasus**. |
| **`X -> H`** | **3 / 238** | **1,26%** | Tiga sampel aktual X diprediksi H. |
| **`H -> X`** | **2 / 248** | **0,81%** | Dua kasus dari 248 sampel aktual H. |
| **`D -> X`** | **0 / 250** | **0,00%** | Nol kasus pada evaluasi ini. |
| **`X -> D`** | **0 / 238** | **0,00%** | Nol kasus pada evaluasi ini. |
| **`X -> S`** | **0 / 238** | **0,00%** | Nol kasus pada evaluasi ini. |
| **`G -> X`** | **0 / 246** | **0,00%** | Nol kasus pada evaluasi ini. |
| **`M -> S`** | **0 / 250** | **0,00%** | Nol kasus pada evaluasi ini. |
| **`N -> T`** | **0 / 248** | **0,00%** | Nol kasus pada evaluasi ini. |

> [!NOTE]
> Model final menyimpan **1.756 support vector kelas M** dan **1.688 kelas N**, berjumlah **3.444 dari 18.696 support vector (18,42%)**. Rata-rata jumlah support vector per kelas adalah 779.

### 6.1 Rekonsiliasi 155 kesalahan validasi

**5.551 benar dari 5.706 sampel menghasilkan akurasi 97,28% dan 155 kesalahan.** Sepuluh pasangan yang ditampilkan pada bagian 6 mencakup **29** kesalahan. Seluruh **155 kesalahan** tercatat lengkap pada confusion matrix bagian 6.2 dan tersebar dalam **62 pasangan aktual–prediksi** dengan jumlah positif.

**Micro-F1 = 97,28%** karena setiap sampel memiliki tepat satu label aktual dan satu label prediksi. **Macro-F1 = 97,33%** karena F1 dihitung per kelas lalu dirata-ratakan dengan bobot yang sama untuk 24 huruf.

Per kelas, `Aktual` adalah jumlah baris matriks, `Total diprediksi` adalah jumlah kolom, `Benar` adalah diagonal, dan `Salah` adalah jumlah baris dikurangi diagonal. Kolom terakhir menghitung kesalahan di luar sepuluh pasangan pilihan pada bagian 6. Sebagai contoh, `N` memiliki 248 sampel aktual, 226 benar, dan 22 salah. Sebanyak 16 diprediksi M dan enam sisanya tercatat pada pasangan lain di matriks lengkap.

| Huruf | Aktual | Total diprediksi sebagai huruf ini | Benar | Salah pada huruf aktual ini | Salah di luar 10 pasangan pilihan |
| --- | ---: | ---: | ---: | ---: | ---: |
| A | 248 | 250 | 244 | 4 | 4 |
| B | 248 | 246 | 244 | 4 | 4 |
| C | 224 | 228 | 222 | 2 | 2 |
| D | 250 | 259 | 246 | 4 | 4 |
| E | 248 | 250 | 244 | 4 | 4 |
| F | 248 | 246 | 246 | 2 | 2 |
| G | 246 | 248 | 240 | 6 | 6 |
| H | 248 | 251 | 242 | 6 | 4 |
| I | 248 | 244 | 242 | 6 | 6 |
| K | 234 | 236 | 230 | 4 | 4 |
| L | 246 | 240 | 238 | 8 | 8 |
| M | 250 | 264 | 238 | 12 | 4 |
| N | 248 | 242 | 226 | 22 | 6 |
| O | 250 | 256 | 242 | 8 | 8 |
| P | 222 | 221 | 218 | 4 | 4 |
| Q | 224 | 215 | 213 | 11 | 11 |
| R | 230 | 228 | 224 | 6 | 6 |
| S | 248 | 248 | 238 | 10 | 10 |
| T | 222 | 222 | 218 | 4 | 4 |
| U | 202 | 202 | 202 | 0 | 0 |
| V | 226 | 218 | 216 | 10 | 10 |
| W | 208 | 210 | 204 | 4 | 4 |
| X | 238 | 234 | 226 | 12 | 9 |
| Y | 250 | 248 | 248 | 2 | 2 |
| **Total** | **5.706** | **5.706** | **5.551** | **155** | **126** |

Seluruh 576 sel matriks lengkap memiliki hitungan pasti. Angka `0` menunjukkan nol kasus pada pasangan tersebut. Untuk menghasilkan file matriks melalui Colab, gunakan [notebook confusion matrix](../training/VALIDASI_ULANG_GLCM_V2_CONFUSION_MATRIX.ipynb) dan pilih **Run all**. Notebook mengambil ASL Alphabet dan Sign Language MNIST melalui KaggleHub serta 63 foto Fijri melalui link Drive publik. Versi notebook saat ini menyimpan `confusion_matrix.csv` dan `confusion_matrix.png` ke subfolder `validation_rerun/<timestamp>`. Arsip hasil pada bagian berikut juga memiliki prediksi per sampel dan metrik.

### 6.2 Confusion matrix lengkap (15 Desember 2026)

Run **`20261215T133837860073Z`** menggunakan pipeline Hybrid GLCM V2 (1.935 fitur), `SVC(kernel='rbf', C=25.0, gamma=0.0006, class_weight='balanced')`, dan seed `42`. Arsip asli hasil Colab disalin tanpa perubahan ke `docs/training/glcm_v2/validation_rerun/20261215T133837860073Z/`.

| Hasil evaluasi Hybrid GLCM V2 | Nilai |
| --- | ---: |
| Ukuran confusion matrix | 24 × 24 (576 sel) |
| Gambar unik validasi | 2.853 |
| Sampel validasi (asli + cermin) | 5.706 |
| Benar (jumlah diagonal) | 5.551 |
| Salah (jumlah di luar diagonal) | 155 |
| Accuracy / Micro-F1 | 97,283561% |
| Macro-F1 | 97,325611% |

Seluruh **576 sel** pada CSV hitungan cocok dengan perhitungan ulang dari `predictions.csv`. Jumlah baris dan kolom sesuai frekuensi label aktual dan prediksi. Semua **155 kesalahan** terdistribusi dalam **62 pasangan aktual–prediksi** yang bernilai bukan nol. CSV persentase juga cocok dengan hitungan per baris setelah pembulatan dua desimal.

Sumber data run ini tercatat di `environment.json`: **12.000** sampel ASL Alphabet (`grassknoted/asl-alphabet`), **2.202** Sign Language MNIST (`datamunge/sign-language-mnist`, CSV train), dan **63** foto kamera Fijri. Total **14.265** gambar mentah dibagi 80:20 sebelum augmentasi: **11.412 × 6 = 68.472** sampel latih dan **2.853 × 2 = 5.706** sampel validasi. Split dilakukan per gambar dengan stratifikasi kelas, bukan per orang/sumber dataset. Versi asli dan cermin pada validasi bukan dua gambar independen.

| Berkas bukti | Isi / kegunaan |
| --- | --- |
| [confusion_matrix.png](training/glcm_v2/validation_rerun/20261215T133837860073Z/confusion_matrix.png) | Gambar matriks 24×24 dengan jumlah prediksi, siap dipakai pada slide. |
| [confusion_matrix.csv](training/glcm_v2/validation_rerun/20261215T133837860073Z/confusion_matrix.csv) | Seluruh 576 hitungan aktual–prediksi. |
| [confusion_matrix_row_percent.png](training/glcm_v2/validation_rerun/20261215T133837860073Z/confusion_matrix_row_percent.png) | Gambar matriks persentase per kelas aktual. |
| [confusion_matrix_row_percent.csv](training/glcm_v2/validation_rerun/20261215T133837860073Z/confusion_matrix_row_percent.csv) | Persentase per baris, dibulatkan dua desimal. |
| [predictions.csv](training/glcm_v2/validation_rerun/20261215T133837860073Z/predictions.csv) | Label aktual, prediksi, indeks gambar mentah, dan varian asli/cermin untuk setiap sampel. |
| [metrics.json](training/glcm_v2/validation_rerun/20261215T133837860073Z/metrics.json) | Metrik agregat dan precision, recall, F1, support per kelas. |
| [environment.json](training/glcm_v2/validation_rerun/20261215T133837860073Z/environment.json) | Seed, hyperparameter, dimensi split, sumber dataset, jumlah deteksi, dan versi pustaka. |
| [report.md](training/glcm_v2/validation_rerun/20261215T133837860073Z/report.md) | Laporan run, metrik per huruf, dan seluruh pasangan salah klasifikasi. |

![Confusion matrix lengkap Hybrid GLCM V2](training/glcm_v2/validation_rerun/20261215T133837860073Z/confusion_matrix.png)

Baris menunjukkan **huruf aktual**, kolom menunjukkan **huruf prediksi**. Angka `0` berarti tidak ada sampel pada pasangan tersebut; tidak ada sel dengan jumlah yang belum diketahui. Kesalahan terbesar: **N → M (16)**, **M → N (8)**, dan **V → W (6)**.

Matriks ini merupakan **hasil evaluasi Hybrid GLCM V2 yang dipakai aplikasi** pada split validasi **20%**. Model untuk evaluasi di-fit pada **80%** data dengan `C=25` dan `gamma=0.0006`. Konfigurasi terpilih kemudian digunakan untuk melatih bobot final aplikasi pada seluruh data. Judul visualnya **“Confusion Matrix Hybrid GLCM V2”**.

---

## 7. Spesifikasi Artefak Ekspor & Batasan Evaluasi

### 7.1 Verifikasi Biner Model Produksi

Hasil ekspor dari Google Colab (`/content/drive/MyDrive/LatihIsyarat_SVM_Hybrid_GLCM_V2_1935/svm_hog.bin.gz`) telah dibundel ke [`assets/models/svm_hog.bin.gz`](../assets/models/svm_hog.bin.gz) dengan parameter terverifikasi sebagai berikut:

| Parameter Biner (`SHG1`) | Nilai Terverifikasi |
| --- | --- |
| **Magic Header** | `SHG1` |
| **Feature Width** | `1935` |
| **Support Vectors (`n_sv`)** | `18696` |
| **Jumlah Kelas (`n_cls`)** | `24` (`[0..8, 10..24]` → `A`–`Y` tanpa `J`/`Z`) |
| **Gamma (`_gamma`)** | `0.0006` |
| **Ukuran Terkompresi (`.bin.gz`)** | `105.672.784` bytes (`~100,78 MiB`) |
| **Ukuran Payload Tak Terkompresi** | `146.443.872` bytes (`~139,66 MiB`) |
| **SHA-256 aset aktif** | `79fc812fc34e18eba80020872bcd5108dfaee7cff56a9919ebc5ce9d1114a863` |

### 7.2 Cakupan hasil dan keputusan aplikasi

1. Accuracy **97,28%** dan macro-F1 **97,33%** diukur pada **2.853 gambar validasi × 2 varian = 5.706 sampel**. Dataset yang digunakan telah lolos MediaPipe. Split dilakukan per gambar dengan stratifikasi kelas. Pemilihan kandidat menggunakan hasil validasi tersebut.
2. Data mentah berisi **12.000 ASL Alphabet**, **2.202 MNIST**, dan **63 foto kamera**. ASL Alphabet menyumbang **84,1%** data mentah. Gambar asli dan cermin merupakan dua varian dari gambar yang sama.
3. Model final di aplikasi dilatih pada seluruh **85.590 sampel** setelah augmentasi. Aplikasi menjalankan keputusan tambahan, yaitu kesepakatan pasangan dan margin **0,50 untuk Upload**, **0,25 untuk Foto Kamera dan Video**, lalu `StableSign` pada video. Video dapat menerima dua crop asli lebih awal lewat `adaptiveMirror`; jika syarat belum terpenuhi, dua crop cermin ikut dihitung.
4. `StableSign` memerlukan minimal tiga label sama pada jendela maksimal empat hasil analisis. Label berbeda yang stabil dapat dikeluarkan berikutnya. Dua callback tanpa tangan mengosongkan jendela dan pengunci huruf. Margin SVM adalah selisih skor keputusan, sedangkan `confidence` pada hasil aplikasi bernilai `null`.
