# Laporan Hasil Training Model Hybrid GLCM RBF SVM V2 (1.935 Fitur)

Dokumen ini merangkum hasil pelatihan dan evaluasi model klasifikasi **24 huruf ASL statis** (`A`–`Y` tanpa `J` dan `Z`) menggunakan skema **Hybrid GLCM RBF SVM V2 (1.935 dimensi)**.

- **Notebook Google Colab**: [LatihIsyarat — Training Hybrid GLCM V2 (Colab)](https://colab.research.google.com/drive/1r-yoSG9pPkpKG_xlxxpsNmlUA-xIY9KN?usp=sharing)
- **Salinan Notebook di Repositori**: [`training/TRAINING_SVM_HYBRID_GLCM_1935_COLAB.ipynb`](../training/TRAINING_SVM_HYBRID_GLCM_1935_COLAB.ipynb)
- **Artefak Model Bundled**: [`assets/models/svm_hog.bin.gz`](../assets/models/svm_hog.bin.gz) (format `SHG1`, dikelola via Git LFS)
- **Arsitektur Pipeline Terkait**: [`docs/ARSITEKTUR_DAN_ALUR_SISTEM_HYBRID.md`](ARSITEKTUR_DAN_ALUR_SISTEM_HYBRID.md)
- **Bukti validasi ulang lengkap (15 Desember 2026)**: [Confusion matrix 24×24 dan hasil run](#62-bukti-validasi-ulang-lengkap-15-desember-2026).

---

## 1. Ringkasan Eksekutif

| Metrik / Atribut | Nilai Hasil Training |
| --- | --- |
| **Model & Kernel** | Support Vector Classifier (`SVC`, `kernel='rbf'`, `class_weight='balanced'`) |
| **Hyperparameter Terbaik** | `C = 25.0`, `gamma = 0.0006` |
| **Dimensi Fitur** | **1.935** (`1.764` HOG + `40` LBP + `24` GLCM + `7` Hu + `4` Kontur + `96` Rich Landmarks V2) |
| **Total Sampel Mentah Terdeteksi** | **14.265 gambar** (dari **36.226 gambar** yang dipindai di 3 sumber data) |
| **Ukuran Split Latih (80% + augmentasi 6×)** | **68.472 × 1.935** (dari `11.412` gambar mentah) |
| **Ukuran Split Validasi (*strict unseen*, 20% + cermin 2×)** | **5.706 × 1.935** (dari `2.853` gambar mentah) |
| **Akurasi Validasi (*Strict Unseen*)** | **97,28%** (`0.973` — tepat `5.551 / 5.706` sampel) |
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

- **ASL_Alphabet**: Seluruh 24 kelas berhasil mencapai kuota seimbang **500 gambar/huruf**. Kelas dengan tingkat kegagalan deteksi tertinggi pada pemindaian awal adalah **`N`** (membutuhkan `849` pemindaian untuk 500 sampel) dan **`M`** (`665` pemindaian) karena jari terlipat rapat menutupi telapak, sedangkan yang paling mudah terdeteksi adalah **`F`** (`503` pemindaian) dan **`K`** (`530` pemindaian).
- **Sign_MNIST_Upright**: Karena berasal dari citra grayscale beresolusi `28×28` yang di-upscale ke `256×256` dengan kontras terpotong, deteksi MediaPipe jauh lebih selektif (`10,00%` keseluruhan). Kelas seperti **`U` (`5/1.161`)**, **`W` (`16/1.225`)**, **`P` (`53/1.088`)**, **`T` (`53/1.186`)**, **`C` (`56/1.144`)**, dan **`Q` (`57/1.279`)** memindai habis seluruh pool kelasnya tanpa mencapai target 120. Sebaliknya, 10 huruf (`A, B, D, E, F, I, M, N, O, Y`) berhasil mencapai kuota penuh 120 gambar untuk memperkuat pose tegak gaya kamus.
- **Camera_HP**: Seluruh **63 foto kamera HP pribadi (100%)** berhasil dideteksi pada seluruh 24 kelas (masing-masing 2–4 foto per huruf).

---

## 3. Alur Pembagian Data (*Leakage-Free*) & Augmentasi

Untuk mencegah *data leakage* akibat kemiripan sampel hasil augmentasi, pemisahan data (`train_test_split`, rasio **80:20**, `stratify=labels_raw`, `random_state=42`) dilakukan pada level `raw_records` **sebelum** augmentasi cermin maupun augmentasi kamera diterapkan:

```mermaid
flowchart LR
    RAW["14.265 Citra Mentah Terdeteksi MediaPipe"] --> SPLIT["Stratified Split 80:20 (seed=42)"]

    SPLIT -->|"80% Latih (11.412 citra)"| AUGTR["Mirror 2x + 2 Rotasi Kamera (+-12 deg, +-24 deg) + Blur/Kontras/Jitter"]
    AUGTR --> XTR["X_tr: (68.472, 1.935) -> Fit StandardScaler + Grid Search RBF SVM"]

    SPLIT -->|"20% Validasi Unseen (2.853 citra)"| AUGVAL["Mirror 2x Saja (Tanpa Augmentasi Kamera)"]
    AUGVAL --> XVAL["X_val: (5.706, 1.935) -> Evaluasi Strict Unseen (Best: 97,28%)"]

    XTR -->|"Kunci C=25.0, gamma=0.0006"| FULL["Retrain 100% Data (14.265 x 6 = 85.590 sampel)"]
    FULL --> EXPORT["Ekspor SHG1: svm_hog.bin.gz (18.696 SV, 105.672.784 bytes)"]
```

Pembobotan fitur (`block_weights_1935`) yang diterapkan setelah `StandardScaler` sebelum melatih RBF SVM:
- `HOG [0:1764]`: **`0.25`** (ditekan agar noise latar belakang tidak mengalahkan bentuk jari)
- `Uniform LBP 2×2 [1764:1804]`: **`0.80`**
- `GLCM [1804:1828]`: **`2.20`** (tekstur kulit/ruas jari)
- `Hu Moments + Geometri Kontur [1828:1839]`: **`0.70`**
- `42 Koordinat Landmark Mentah (nx, ny) [1839:1881]`: **`1.60`** (dibatasi agar kemiringan tangan tidak menimpa bentuk jari)
- `54 Fitur Geometris Invarian Rotasi & Cermin [1881:1935]`: **`5.50`** (sudut PIP, DIP, hook total, rasio jangkauan jari, dan basis telapak)

---

## 4. Hasil Grid Search Hyperparameter RBF SVM

Pencarian hyperparameter dilakukan pada `X_tr` (`68.472` sampel) dan dievaluasi pada `X_val` (*strict unseen*, `5.706` sampel) untuk `C ∈ {5.0, 10.0, 25.0}` dan `gamma ∈ {'scale', 0.0006}` dengan seleksi model terbaik berdasarkan **Validation Macro F1**:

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
2. Peningkatan regularisasi **`C`** dari `5.0` → `10.0` → `25.0` memberi kenaikan stabil pada akurasi dan macro F1 hingga puncak **`97,28%`** akurasi dan **`97,33%`** macro F1 (`155` kesalahan dari `5.706` sampel validasi).

---

## 5. Laporan Evaluasi Per-Huruf (`C=25.0, gamma=0.0006`)

Berikut metrik klasifikasi pada himpunan validasi *strict unseen* (`5.706` sampel), dilengkapi jumlah **Support Vectors (`n_support_`)** per kelas pada model final `assets/models/svm_hog.bin.gz`:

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

Notebook secara khusus memantau 10 pasangan huruf yang secara visual dan geometris paling rawan tertukar pada pose statis ASL:

| Pasangan (`Aktual -> Prediksi`) | Jumlah Salah / Total Kelas Aktual | Persentase Salah | Interpretasi |
| :---: | :---: | ---: | --- |
| **`N -> M`** | **16 / 248** | **6,45%** | Sumber kesalahan tunggal terbesar; posisi ibu jari terselip di antara 2 vs 3 jari sering mirip pada proyeksi 2D. |
| **`M -> N`** | **8 / 250** | **3,20%** | Kesalahan dua arah `M <-> N` berjumlah **24 kasus** (sekitar `15,5%` dari total ~155 kesalahan validasi). |
| **`X -> H`** | **3 / 238** | **1,26%** | Rendah; penekanan fitur sudut DIP/hook V2 berhasil mencegah telunjuk kait `X` tertarik ke `H` saat miring. |
| **`H -> X`** | **2 / 248** | **0,81%** | Sangat rendah (`2` kasus dari `248` sampel). |
| **`D -> X`** | **0 / 250** | **0,00%** | Terpisah sempurna. |
| **`X -> D`** | **0 / 238** | **0,00%** | Terpisah sempurna. |
| **`X -> S`** | **0 / 238** | **0,00%** | Terpisah sempurna. |
| **`G -> X`** | **0 / 246** | **0,00%** | Terpisah sempurna. |
| **`M -> S`** | **0 / 250** | **0,00%** | Kepalan `M` tidak lagi tertukar `S`. |
| **`N -> T`** | **0 / 248** | **0,00%** | Kepalan `N` tidak lagi tertukar `T`. |

> [!NOTE]
> Tingginya kompleksitas batas keputusan pada pasangan **`M` dan `N`** juga terlihat langsung pada model final yang diekspor: **`M` (1.756 SV)** dan **`N` (1.688 SV)** menyumbang **3.444 dari 18.696 Support Vectors (18,42%)**, jauh di atas rata-rata kelas lain (`~779` SV/kelas).

### 6.1 Rekonsiliasi 155 kesalahan validasi

**5.551 benar dari 5.706 sampel menghasilkan akurasi 97,28% dan 155 kesalahan.** Sepuluh pasangan yang dicetak Colab mencakup empat pasangan dengan kesalahan, yaitu `N → M` (16), `M → N` (8), `X → H` (3), dan `H → X` (2). Keempatnya menjelaskan **29** kesalahan. Untuk **126** sisanya, laporan tersimpan mengetahui kelas aktualnya tetapi tidak mencatat distribusi huruf prediksinya.

**Micro-F1 = 97,28%** karena setiap sampel memiliki tepat satu label aktual dan satu label prediksi. **Macro-F1 = 97,33%** karena F1 dihitung per kelas lalu dirata-ratakan dengan bobot yang sama untuk 24 huruf.

Per kelas, `Benar` didapat dengan mencari satu bilangan bulat yang menghasilkan recall tercatat ketika dibagi total aktual. `Total diprediksi` diperoleh dengan cara yang sama dari precision dan jumlah benar. Sebagai contoh, `N` memiliki 248 sampel aktual, 226 benar, dan 22 salah. Dari 22 kesalahan itu, 16 diprediksi `M` dan 6 sisanya tersebar di kelas yang belum tercatat.

| Huruf | Aktual | Total diprediksi sebagai huruf ini | Benar | Salah pada huruf aktual ini | Salah tanpa rincian pasangan |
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

Pada matriks historis, angka `0` berarti jumlah untuk pasangan itu diketahui nol. Tanda `–` berarti pasangan tersebut belum bisa dipastikan dari arsip. Matriks historis lengkap memerlukan `cm` atau `y_val` dan `best_pred` dari run awal. Model Flutter telah dilatih ulang memakai data validasi untuk model produksi.

Matriks lengkap dari validasi ulang sudah tersedia pada bagian 6.2. Untuk menjalankan ulang, buka [notebook validasi ulang](../training/VALIDASI_ULANG_GLCM_V2_CONFUSION_MATRIX.ipynb) di Colab dan pilih **Run all**. Notebook mengunduh ASL Alphabet dan Sign Language MNIST melalui KaggleHub serta 63 foto Fijri melalui link Drive publik. Versi notebook terbaru menyimpan hanya `confusion_matrix.csv` dan `confusion_matrix.png` ke subfolder `validation_rerun/<timestamp>`; arsip run di bawah berasal dari versi sebelumnya yang juga menyimpan bukti prediksi dan metrik.

### 6.2 Bukti validasi ulang lengkap (15 Desember 2026)

Run **`20261215T133837860073Z`** menggunakan pipeline Hybrid GLCM V2 (1.935 fitur), `SVC(kernel='rbf', C=25.0, gamma=0.0006, class_weight='balanced')`, dan seed `42`. Arsip asli hasil Colab disalin tanpa perubahan ke `docs/training/glcm_v2/validation_rerun/20261215T133837860073Z/`.

| Hasil yang dihitung ulang dari file prediksi | Nilai |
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

![Confusion matrix lengkap validasi ulang Hybrid GLCM V2](training/glcm_v2/validation_rerun/20261215T133837860073Z/confusion_matrix.png)

Baris menunjukkan **huruf aktual**, kolom menunjukkan **huruf prediksi**. Angka `0` berarti tidak ada sampel pada pasangan tersebut; tidak ada sel dengan jumlah yang belum diketahui. Kesalahan terbesar: **N → M (16)**, **M → N (8)**, dan **V → W (6)**.

**Batas interpretasi:** ini bukti validasi ulang pipeline dengan parameter training yang sama. Meskipun metrik agregatnya sama dengan laporan historis, data ini tidak membuktikan setiap sel identik dengan run lama. Run ini melatih model validasi pada split 80%; bobot model produksi dilatih ulang menggunakan seluruh data. Oleh karena itu, beri judul visual **“Confusion Matrix Validasi Ulang Hybrid GLCM V2”**, bukan pengujian independen bobot produksi atau official test Kaggle.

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

### 7.2 Catatan Interpretasi & Pengembangan Lanjutan

1. **Cakupan Validasi (*Strict Unseen*)**: Akurasi **97,28%** dan Macro F1 **97,33%** diukur pada split validasi `20%` (`2.853` citra unik × 2 orientasi cermin = `5.706` sampel) yang dipisahkan sebelum augmentasi. Karena proporsi terbesar berasal dari `ASL_Alphabet` (`12.000 / 14.265` sampel mentah, `84,1%`), performa pada kondisi pencahayaan dan latar belakang ekstrem di dunia nyata tetap bergantung pada penambahan sampel kamera lapangan.
2. **Porsi Sampel `Camera_HP` Masih Kecil**: Baru terdapat **63 foto kamera HP pribadi** (2–4 foto/huruf). Menambah variasi foto kamera depan/belakang dengan latar rumah pada folder `EXTERNAL_TRAIN_DIR` — terutama untuk pose **`M`** dan **`N`** — menjadi langkah paling efektif untuk menekan error `M <-> N` lebih jauh.
3. **Pengaman Tambahan Saat Inferensi Aplikasi**: Di aplikasi Flutter (`SvmHogModel` & `StableSign`), skor prediksi mentah SVM masih disaring menggunakan **mirror-aware averaging (4 varian crop & cermin)**, ambang selisih skor (*margin*) **`>= 0,50`** pada mode Upload, **`>= 0,25`** pada Video Live, serta konsensus **3 dari 4** frame pada `StableSign`.
