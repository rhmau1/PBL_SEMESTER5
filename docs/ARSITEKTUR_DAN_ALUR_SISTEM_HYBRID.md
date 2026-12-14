# Arsitektur dan Alur Deteksi Hybrid GLCM SVM

LatihIsyarat mengenali **24 huruf ASL statis** (`A`–`Y` tanpa `J` dan `Z`) secara *on-device* dengan menggabungkan **MediaPipe Hand Landmarker** dan **Hybrid GLCM RBF SVM** (**1.935 fitur V2** atau **1.919 fitur V1**). Setelah sesi Latihan Bebas berakhir, aplikasi memanggil backend HTTPS opsional untuk koreksi kata dan pemisahan spasi berbasis LLM.

---

## 1. Gambaran Alur End-to-End

```mermaid
flowchart TD
    FILE["Foto Kamera atau Upload Galeri"] --> DECODE["Single Decode + EXIF Orientation + Buffer Grayscale"]
    DECODE --> MPDETECT["StillImageHandDetector: MediaPipe IMAGE (numHands=1, timeout 15d)"]
    MPDETECT -->|"Gagal langsung"| RETRY2["Retry 2: Padding Tepi Median 20%"]
    RETRY2 -->|"Gagal"| RETRY3["Retry 3: Center Crop 60%"]
    MPDETECT -->|"21 Landmark (x,y)"| STILLGRAY["TransferableTypedData Grayscale ke Worker Isolate"]
    RETRY2 -->|"Unmap Landmark"| STILLGRAY
    RETRY3 -->|"Unmap Landmark"| STILLGRAY
    RETRY3 -->|"Kosong"| ERR["Tampilkan Pesan HandImageException"]

    VIDEO["Video Live: Frame YUV420"] --> MPFEED["Feed Adaptif MediaPipe LIVE_STREAM (90ms idle / 180ms aktif)"]
    MPFEED --> PAIR["Pairing 1:1 Frame Luma + Landmark + Remap Orientasi (0/90/180/270)"]
    PAIR --> LUMA["Box-Averaged Luma Sampling + Rotasi Sensor"]

    STILLGRAY --> ROI["Crop ROI Native 64x64 (skala 1,06 & 1,14) + Median Fill"]
    LUMA --> ROI
    ROI --> ENV["Masking Envelope Tangan 64x64 + Normalisasi Kontras 5%-95%"]
    ENV --> FEAT["Ekstraksi 1.935 Fitur V2 (HOG + LBP + GLCM + Hu + Kontur + 96 Landmark)"]
    FEAT --> SVM["Worker Isolate: Mirror-Aware RBF SVM (4 varian crop & cermin)"]

    SVM --> DECISION["Keputusan Mode (Foto / Upload Margin >= 0,5 / Live Gap >= 0,25)"]
    DECISION -->|"Video"| STABLE["StableSign (konsensus 3 dari 4 hasil analisis)"]
    DECISION -->|"Foto / Upload"| SAVE["Simpan Riwayat SQLite v4"]
    STABLE --> SEQ["Rangkaian Huruf Sesi (Auto-Scroll Live + Lengkap di Result Sheet)"]
    SEQ -->|"Selesai sesi (>= 2 huruf)"| SAVE
    SEQ -->|"Selesai sesi (2..120 huruf)"| BACKEND["Backend HTTPS Autocorrect + Token Instalasi"]
    BACKEND --> SUGGEST["Tampilkan hingga 3 Saran Kata & Spasi"]
```

---

## 2. Pipeline Foto dan Upload Galeri

Alur Foto kamera dan Upload galeri ditangani oleh [`SignClassifier._classifyStillImage`](../lib/services/sign_classifier.dart), [`StillImageHandDetector`](../lib/services/still_image_hand_detector.dart), dan [`StillImageHandLandmarker.kt`](../android/app/src/main/kotlin/com/example/sign_language/StillImageHandLandmarker.kt):

1. **Single Decode & Grayscale Sekali Jalan**: `loadImageWithGray` mendekode gambar sekali (mengoreksi orientasi EXIF via `SvmHogInput.decode`, membatasi sisi terpanjang ke `1.024` piksel) sekaligus membentuk buffer luminance 8-bit (`imageToGrayBytes`) untuk dikirim lewat `TransferableTypedData` tanpa decode ulang di isolate SVM.
2. **Deteksi MediaPipe IMAGE dengan 3 Tahap Retry**:
   - Native Android menjalankan `HandLandmarker` (`RunningMode.IMAGE`, CPU, `numHands = 1`, threshold `0.25`, error handling `catch Throwable`) dengan timeout Dart **15 detik**.
   - Jika deteksi langsung kosong, `StillImageHandDetector.detect` mencoba **Pass 2 (padding tepi median 20%)** untuk tangan yang menyentuh tepi frame dan mengembalikan koordinat ke skala gambar asli lewat `mapPaddedLandmarkToOriginal`.
   - Jika masih kosong, dicoba **Pass 3 (center-crop 60%)** untuk tangan kecil pada foto berlatar luas dan dipetakan kembali lewat `mapCenterCropLandmarkToOriginal`.
   - Jika tetap gagal, dilempar `HandImageException` dengan pesan spesifik tanpa meneruskan prediksi palsu.
3. **Klasifikasi di Worker Isolate**: `classifyGrayWithLandmarks` mengirimkan buffer grayscale, dimensi asli, dan 21 landmark ke [`SvmHogClassifier`](../lib/services/svm_hog_classifier.dart) dengan timeout 30 detik (`killOnTimeout: false`).

---

## 3. Pipeline Video Live Kamera

Alur Video real-time dijalankan oleh [`CameraScreen`](../lib/screens/camera_screen.dart):

1. **Throttling Adaptif & Anti-Drop**: Frame dari `CameraController` (`ResolutionPreset.medium`, `yuv420`) hanya diteruskan ke `plugin.processFrame` ketika `!_mpBusy && !_processingFrame` dengan jeda minimal `80 ms` dan `90 ms` saat mencari tangan (`180 ms` saat tangan sudah terlacak). Pendekatan ini mencegah penumpukan salinan Y-plane dan konversi YUV→ARGB yang terbuang sia-sia.
2. **Pairing Frame & Landmark 1:1**: Setiap kali Y-plane dikirim ke MediaPipe, salinan buffer, stride, dan orientasi sensor disimpan dalam `_PendingMpFrame` dengan watchdog reset **300 ms** dan `onError` reset pada `landmarkStream`.
3. **Remapping Orientasi Sensor**: `remapSensorLandmarks(raw, sensorOrientation)` memetakan koordinat sensor mentah dari plugin `hand_landmarker` (`0°`, `90°`, `180°`, `270°`) ke orientasi tegak yang persis sama dengan hasil rotasi `SvmHogInput.fromLuma`.
4. **Sampling Luma & Aspect Ratio**: `SvmHogInput.fromLuma` menggunakan *box-averaged downsampling* bila `sample > 1`, lalu `SvmHogClassifier` meneruskan `imageAspectRatio = image.width / image.height` ke `SvmHogModel` agar jarak geometris pada kamera portrait tetap proporsional.
5. **Penanganan Tangan Kosong**: Saat `hands.isEmpty`, fallback `classifyLuma` untuk model hybrid dilewati sepenuhnya dan `_stableSign.add(null, hasForeground: false)` langsung mereset status deteksi.

---

## 4. Preprocessing Crop 64×64 & Ekstraksi Fitur (1.935 Dimensi V2)

### 4.1 Cropping ROI & Masking Envelope ([`SvmHogInput`](../lib/services/svm_hog_input.dart))

1. Bounding box dihitung dari `min/max` 21 titik `(x, y)` landmark tangan pada buffer grayscale.
2. Dibuat **2 crop persegi** (`tightFraming: true`) pada skala **`1.06`** (*tight*) dan **`1.14`** (*wide*) terhadap sisi kotak terbesar (minimal 2 piksel). Piksel di luar batas gambar diisi nilai **median grayscale** dari histogram 256-bin agar identik dengan `np.median(gray)` di notebook training.
3. Crop diubah langsung menjadi **64×64** menggunakan `Interpolation.average` (jika `size >= 64`) atau `Interpolation.linear` (jika `size < 64`), menghindari bottleneck downsampling 28×28 yang dulu mengaburkan detail jari pada **M, N, S, T, X, D**.
4. `maskHandEnvelope64` membentangkan kapsul di sepanjang tulang telapak (`radius 10.5`) dan ruas jari (`radius 8.5`), lalu mengisi area latar di luar envelope tangan dengan rata-rata intensitas latar untuk menekan noise baju/ruangan.

### 4.2 Vektor Fitur Hybrid GLCM V2 (`SvmHogModel`)

Sebelum fitur citra dihitung, `stretchUploadContrast` menerapkan normalisasi kontras persentil **5%–95%** (dilewati bila rentang intensitas `< 32` atau sudah `0..255`).

| Urutan Blok | Dimensi | Fungsi Dart | Deskripsi |
| --- | ---: | --- | --- |
| **1. HOG** | 1.764 | `hog` | 64×64 akar intensitas, sel 8×8, blok 2×2, 9 bin orientasi, normalisasi `L2-Hys`. |
| **2. Uniform LBP** | 40 | `lbpGrid2x2` | 8-tetangga pola seragam (10 bin) di 4 kuadran (2×2) citra. |
| **3. GLCM** | 24 | `glcmFeatures` | Matriks co-occurrence simetris ternormalisasi (16 level, `d=2`, 4 arah) menghasilkan *Contrast, Dissimilarity, Homogeneity, ASM, Energy, Correlation*. |
| **4. Hu Moments** | 7 | `huMoments` | 7 momen bentuk log bertanda dari mask foreground Otsu (`_foregroundMask64`). |
| **5. Geometri Kontur** | 4 | `contourGeometry` | *Aspect ratio, solidity, extent, circularity*. |
| **6. Rich Landmarks V2** | 96 | `extractRichLandmarkV2Features` | **52** fitur dasar (42 koordinat ternormalisasi `(x,y)` + 10 jarak) + **28** fitur V1 (kelurusan jari, sudut PIP, jarak ke titik 9, jarak ibu jari ke knuckle `[5,6,9,10,13,17]`, basis telapak, proyeksi aksial) + **16** fitur V2 (5 sudut tekukan **DIP**, 5 sudut **hook total** `MCP->PIP` vs `PIP->TIP`, 6 rasio jangkauan jari & selisih telunjuk–tengah terhadap panjang telapak `dist(0,9)`). |
| **Total V2** | **1.935** | `extractHybridGlcmV2Features` | Format aktif terbaru yang dibaca otomatis dari header `SHG1`. |

`SvmHogModel` juga tetap mempertahankan dukungan backward-compatible untuk lebar vektor **1.919** (V1), **1.867**, **1.815**, **1.764**, dan **52**.

---

## 5. Worker Isolate, Voting, & Stabilisasi

1. **Worker Isolate Permanen**: [`SvmHogClassifier`](../lib/services/svm_hog_classifier.dart) mem-parsing aset `svm_hog.bin.gz` (`SHG1`) sekali di `Isolate.spawn`, memantau `onExit`/`onError` untuk membersihkan state worker jika crash, memakai `killOnTimeout: false` pada timeout prediksi (30 detik foto / 4 detik live), dan mencatat error beserta stack trace.
2. **Mirror-Aware Scoring**: `predictCropsWithLandmarks(..., mirrorAware: true)` mengevaluasi 4 variasi (**tight**, **wide**, **tight horizontal flip**, **wide horizontal flip**) beserta landmark cermin `flipLandmarksX`, lalu mengambil rata-rata skor 24 kelas sehingga konsisten untuk **tangan kanan maupun tangan kiri** di kamera depan dan belakang.
3. **Aturan Penerimaan Keputusan**:
   - **Video Live**: `pairAgreed` (pasangan crop atau orientasi cermin sepakat) **dan** selisih skor pemenang terhadap peringkat ke-2 $\ge$ **`0,25`** (`minimumLiveScoreGap`). Hasil lolos masuk ke [`StableSign`](../lib/services/stable_sign.dart) yang memancarkan huruf setelah **3 dari 4** hasil analisis terakhir sepakat (dan mereset setelah 2 frame berturut-turut tanpa tangan).
   - **Upload Galeri (`refineUpload: true`)**: Memerlukan kesepakatan pasangan dan selisih skor $\ge$ **`0,50`** (`minimumUploadScoreGap`). Model `usesNative64Crop` (**1.919** / **1.935**) sudah menjalankan `stretchUploadContrast` di dalam `_buildHybridGlcmFeatures` sehingga retry kontras tambahan yang redundan dilewati; sedangkan model `< 1.919` otomatis mencoba ulang dengan `stretchUploadContrast` pada kedua crop. Bila masih ragu, pengguna bisa menekan tombol **Ganti foto** untuk satu foto terkait.
   - **Foto Kamera**: Menggunakan `mirrorAware: true` pada `classifyFile` dan menerima hasil jika pasangan sepakat serta memenuhi gap skor.

---

## 6. Notebook Training & Tuning Colab

[`TRAINING_SVM_HYBRID_GLCM_1935_COLAB.ipynb`](../training/TRAINING_SVM_HYBRID_GLCM_1935_COLAB.ipynb) disinkronkan 1:1 dengan implementasi Dart di atas:

1. **Split Bebas *Data Leakage***: `train_test_split(..., test_size=0.2, stratify=labels_raw, random_state=42)` dilakukan pada `raw_records` **sebelum** augmentasi cermin dan augmentasi kamera. `StandardScaler` di-fit hanya pada `X_tr`.
2. **Augmentasi Kamera & Sudut Tangan**: Selain mirror kiri/kanan (`INCLUDE_MIRROR_AUGMENTATION = True`), setiap gambar latih mendapat 2 variasi augmentasi kamera (`±12°` dan `±24°` rotasi pergelangan + skala kecerahan/kontras + `GaussianBlur` 3×3 + jitter landmark).
3. **Pembobotan Fitur (`block_weights_1935`)**:
   - `HOG [0:1764]`: `0.25` | `LBP [1764:1804]`: `0.80` | `GLCM [1804:1828]`: `2.20` | `Hu+Kontur [1828:1839]`: `0.70`
   - **42 koordinat mentah `(nx, ny)` `[1839:1881]`**: **`1.60`** (dibatasi agar miring tangan tidak menimpa bentuk jari, mencegah `X` tertarik ke `H`)
   - **54 fitur geometris invarian rotasi & cermin `[1881:1935]`**: **`5.50`**
4. **Ekspor `SHG1`**: Bobot fitur disisipkan langsung ke `eff_scale = scaler.scale_ / feature_weights` sebelum ditulis ke gzip biner `svm_hog.bin.gz` (`width=1935`), sehingga inferensi Dart cukup menjalankan `(fitur - mean) / eff_scale`.
5. **Hasil Evaluasi Training Model Aktif**: Model terbaik (`C=25.0`, `gamma=0.0006`) mencapai **akurasi validasi 97,28%** dan **macro F1 97,33%** pada `5.706` sampel *strict unseen* (`18.696` Support Vectors). Rincian deteksi dataset, grid search, metrik per huruf, dan analisis confusion tersedia di [Laporan Hasil Training Model Hybrid GLCM V2](HASIL_TRAINING_MODEL_HYBRID_GLCM_V2.md).

---

## 7. Backend Autocorrect, Riwayat Lokal, & Tampilan UI

- **Live Stream & Ringkasan Sesi**: Pada Latihan Bebas, [`LiveResultCard`](../lib/widgets/camera_overlay_widgets.dart) menampilkan seluruh huruf berurutan dengan scroll horizontal otomatis. Setelah sesi berakhir, [`SessionCompleteSheet`](../lib/widgets/session_complete_sheet.dart) merangkum semua huruf yang terdeteksi (tanpa batas 5 huruf), progres alfabet, XP, dan lencana.
- **Autocorrect HTTPS**: [`LlmAutocorrectService`](../lib/services/llm_autocorrect_service.dart) mendaftarkan token instalasi ke `/v1/installations` lalu mengirim `2..120` huruf ke `/v1/autocorrect`. Saran kata/spasi hanya memperbarui teks pilihan di sheet dan **tidak mengubah** rangkaian asli di SQLite.
- **Database SQLite (`DatabaseHelper` v4)**: Menyimpan tabel `history` (`gesture`, `confidence`, `date`, `time`, `source`, `model_id`, `image_path`, `video_path`).
- **Tema Aplikasi**: Mendukung penuh **Light Mode** dan **Dark Mode** melalui `SharedPreferences` dengan kontras warna komponen yang disesuaikan di seluruh halaman termasuk modal Kamus.
