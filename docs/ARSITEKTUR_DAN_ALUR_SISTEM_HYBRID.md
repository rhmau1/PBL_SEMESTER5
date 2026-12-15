# Arsitektur dan Alur Deteksi Hybrid GLCM SVM V2

Model aktif LatihIsyarat adalah **Hybrid GLCM RBF SVM V2**, dengan **1.935 fitur** dan **24 kelas ASL statis** (`A`–`Y` tanpa `J` dan `Z`). MediaPipe mendeteksi lokasi tangan dan landmark. Ekstraksi fitur serta klasifikasi huruf berjalan di perangkat Android. Backend HTTPS menerima rangkaian huruf untuk koreksi kata dan spasi setelah Latihan Bebas berakhir.

## 1. Alur utama

```mermaid
flowchart TD
    PHOTO[Foto kamera atau galeri] --> DECODE[Decode, orientasi EXIF, buffer grayscale]
    DECODE --> MP[MediaPipe IMAGE, maksimal 4 percobaan]
    MP --> ROI[Dua crop tangan 64x64 berdasarkan landmark]
    VIDEO[Frame kamera langsung] --> PAIR[Pasangkan Y-plane dan landmark MediaPipe LIVE_STREAM]
    PAIR --> ROI
    ROI --> MASK[Mask envelope dan normalisasi kontras]
    MASK --> FEATURES[Ekstraksi 1.935 fitur]
    FEATURES --> SVM[Standardisasi berbobot dan RBF SVM]
    SVM --> ACCEPT[Periksa kesepakatan pasangan dan margin skor]
    ACCEPT --> PHOTORESULT[Hasil foto atau status belum yakin]
    ACCEPT --> STABLE[Video memakai StableSign]
    STABLE --> LETTERS[Rangkaian huruf sesi]
    LETTERS --> CLOUD[Sesi selesai, REST API HTTPS autocorrect]
    CLOUD --> SUGGEST[Saran kata dan spasi]
```

## 2. Foto kamera dan upload galeri

1. `SignClassifier._classifyStillImage` memanggil `StillImageHandDetector.loadImageWithGray`. Gambar di-decode melalui `SvmHogInput.decode`, orientasi EXIF dibetulkan, lalu sisi terpanjang dibatasi ke 1.024 piksel. `imageToGrayBytes` membentuk buffer luminance 8-bit menggunakan `0.299R + 0.587G + 0.114B` untuk gambar berwarna. Gambar warna tetap tersedia untuk deteksi MediaPipe.
2. `StillImageHandDetector.detect` memperbesar gambar deteksi yang sisi terpanjangnya kurang dari 384 piksel. Deteksi dicoba berurutan hingga berhasil, maksimal empat percobaan, yaitu langsung, padding tepi median 20%, center-crop 80%, kemudian center-crop 60%. Koordinat dari padding/crop dipetakan kembali ke gambar asal.
3. Android `StillImageHandLandmarker.kt` menjalankan `HandLandmarker` pada CPU dalam `RunningMode.IMAGE`, dengan `numHands=1`, ambang detection dan presence `0.25`. Timeout setiap panggilan native di Dart adalah 15 detik. Aplikasi memeriksa bahwa hasil berisi 21 titik dengan koordinat finite. Pengaturan kapasitas satu tangan ini membatasi jumlah hasil detektor.
4. Jika seluruh percobaan kosong, aplikasi mengembalikan `HandImageException`. Jika landmark tersedia, buffer grayscale dan koordinat dikirim ke worker `SvmHogClassifier` menggunakan `TransferableTypedData`.
5. Upload menggunakan `classifyUploadFile` dengan `refineUpload: true`. Foto kamera menggunakan `classifyFile` dengan `refineUpload: false`. Keduanya memakai crop dan fitur V2 yang dijelaskan pada bagian berikut.

Sumber kode berada di `lib/services/sign_classifier.dart`, `lib/services/still_image_hand_detector.dart`, `lib/services/svm_hog_input.dart`, dan `android/app/src/main/kotlin/com/example/sign_language/StillImageHandLandmarker.kt`.

## 3. Video kamera langsung

1. `CameraScreen` menerima `CameraImage` YUV420/NV21. MediaPipe diberi frame saat `!_mpBusy && !_processingFrame`, minimal 70 ms sejak pengiriman terakhir, serta minimal 110 ms sejak klasifikasi terakhir ketika tangan terdeteksi atau 70 ms ketika belum terdeteksi.
2. `_PendingMpFrame` menyimpan salinan Y-plane beserta dimensi, row stride, pixel stride, rotasi sensor, dan identitas sesi/kamera. Buffer itu dipasangkan dengan callback landmark. Watchdog membuka status sibuk setelah 1.200 ms dan menandai callback lama untuk dilewati.
3. Callback memeriksa validitas 21 landmark, status kamera/sesi, dan jeda minimal 120 ms sejak klasifikasi terakhir. Klasifikasi menunggu proses sebelumnya selesai. Kecepatan hasil mengikuti waktu MediaPipe dan SVM pada perangkat.
4. `remapSensorLandmarks` menyesuaikan koordinat untuk rotasi 0°, 90°, 180°, atau 270°. Worker memakai `prepareHandCropsFromLumaNormalizedRoi` untuk mengambil ROI langsung dari Y-plane resolusi asli, menerapkan pemetaan rotasi, kemudian membuat crop 64×64. Rasio dimensi gambar tegak diteruskan untuk perhitungan geometri landmark.
5. Jika callback kosong atau landmark tidak valid, aplikasi memanggil `_stableSign.add(null, hasForeground: false)`. Dua callback tersebut berturut-turut mengosongkan jendela dan pengunci huruf yang sudah dikeluarkan.

Jalur fallback untuk model lama non-Hybrid mempunyai interval 250 ms. Model aktif V2 mengikuti jalur landmark dengan jeda klasifikasi minimal 120 ms. Sumber kode berada di `lib/screens/camera_screen.dart`, `lib/services/svm_hog_classifier.dart`, dan `lib/services/svm_hog_input.dart`.

## 4. Preprocessing dan ekstraksi fitur

### 4.1 Crop dan mask envelope

`SvmHogInput` menghitung bounding box dari minimum/maksimum koordinat 21 landmark. Dua crop persegi dibuat dengan skala **1,06** dan **1,14** terhadap sisi terbesar bounding box. Area di luar gambar diisi median grayscale berbasis histogram. Implementasi Dart memilih nilai urutan tengah atas saat jumlah piksel genap.

Model V2 memakai jalur `native64`. Crop langsung di-resize ke **64×64**, menggunakan `Interpolation.average` ketika ukuran crop minimal 64 dan `Interpolation.linear` ketika lebih kecil. `maskHandEnvelope64` membentuk envelope dari kapsul sepanjang ruas telapak dan jari, dengan radius 10,5 dan 8,5 piksel. Area di luar envelope diisi rata-rata intensitas area tersebut. Envelope mengikuti geometri landmark dan dapat mencakup sebagian latar.

Sebelum ekstraksi, `stretchUploadContrast` menerapkan contrast stretching persentil **5%–95%**. Transformasi dilewati bila rentang intensitas kurang dari 32 atau sudah mencakup 0–255. Normalisasi ini berjalan di `_buildHybridGlcmFeatures` pada input V2 foto maupun video.

### 4.2 Vektor 1.935 fitur

| Blok | Jumlah | Fungsi Dart | Perhitungan |
| --- | ---: | --- | --- |
| HOG | 1.764 | `hog` | Gradien pada citra 64×64, akar intensitas, sel 8×8, blok 2×2, 9 bin orientasi, `L2-Hys`. |
| Uniform LBP | 40 | `lbpGrid2x2` | Histogram 10 bin pola 8 tetangga pada empat kuadran. |
| GLCM | 24 | `glcmFeatures` | Matriks co-occurrence simetris, 16 level, jarak 2, empat arah. Tiap arah menghasilkan contrast, dissimilarity, homogeneity, ASM, energy, correlation. |
| Hu Moments | 7 | `huMoments` | Momen bentuk log bertanda dari mask foreground berdasarkan selisih intensitas terhadap latar dan ambang Otsu. |
| Geometri kontur | 4 | `contourGeometry` | Aspect ratio, solidity, extent, circularity dari mask foreground. |
| Rich Landmarks V2 | 96 | `extractRichLandmarkV2Features` | 42 koordinat ternormalisasi, 10 jarak, 28 fitur pose V1 dan 16 fitur V2. |
| **Total** | **1.935** | `extractHybridGlcmV2Features` | Vektor numerik input klasifier. |

Enam belas fitur tambahan V2 berisi lima cosinus tekukan DIP/IP, lima cosinus hook total, dan enam rasio jangkauan/selisih jari. Nama **GLCM V2** menandai skema gabungan ini. HOG tetap menyumbang 1.764 fitur. Mask foreground yang dipakai Hu/kontur berasal dari citra hasil preprocessing.

Sumber perhitungan berada di `lib/services/svm_hog_model.dart`. Kode tetap mendukung lebar model lama 1.919, 1.867, 1.815, 1.764, dan 52.

## 5. Standardisasi, SVM, dan penerimaan hasil

Worker isolate memuat `assets/models/svm_hog.bin.gz` sekali. Payload `SHG1` menyimpan mean, scale efektif, kelas, support vector, koefisien, intercept, dan gamma. Input dihitung sebagai `(fitur - mean) / scale_efektif`. Pembobotan fitur training sudah tergabung dalam scale efektif.

RBF SVM menghitung `exp(-gamma × jarak_kuadrat)` terhadap support vector dan menggabungkan 276 keputusan pasangan untuk 24 kelas. Skor kelas menggabungkan voting dan transformasi margin. `SignClassifier._adapt` mengembalikan `confidence: null`, `scores`, dan status `agreement` dari keputusan penerimaan.

### 5.1 Foto dan upload

Keduanya mengevaluasi empat varian, yaitu tight, wide, tight cermin, dan wide cermin. Koordinat landmark ikut dicerminkan. Skor dirata-ratakan. Kelas pemenang harus mendapat dukungan salah satu pasangan berikut.

- Tight dan wide asli.
- Tight dan wide cermin.
- Tight asli dan tight cermin.

Upload mensyaratkan selisih skor pemenang terhadap runner-up minimal **0,50**. Foto kamera memakai **0,25**. Pada V2, normalisasi kontras sudah dilakukan saat ekstraksi fitur, sehingga fungsi mengembalikan keputusan pertama pada jalur upload.

### 5.2 Video dan StableSign

Video memakai `adaptiveMirror: true`. Dua crop asli diperiksa dahulu. Jika label keduanya sama dan margin rata-rata minimal **0,25**, keputusan diterima lebih awal. Bila syarat itu belum terpenuhi, dua varian cermin ikut dihitung. Keputusan empat varian memakai aturan pasangan yang sama dan margin minimal **0,25**.

`StableSign` menyimpan maksimal empat hasil analisis dan mengeluarkan huruf ketika minimal tiga label sama. Tiga hasil awal `A, A, A` sudah memenuhi syarat. Huruf sama yang sedang ditahan dikeluarkan sekali. Huruf berbeda yang kemudian stabil dapat dikeluarkan berikutnya. Dua callback berturut-turut tanpa tangan menghapus jendela dan pengunci sehingga huruf sama dapat dikeluarkan kembali.

Sumber kode berada di `lib/services/svm_hog_model.dart`, `lib/services/svm_hog_classifier.dart`, dan `lib/services/stable_sign.dart`.

## 6. Dataset dan pelatihan model aktif

Notebook pembuatan model adalah `training/TRAINING_SVM_HYBRID_GLCM_1935_COLAB.ipynb`. Hasil training memakai tiga sumber yang lolos MediaPipe.

| Sumber | Tersedia | Dipindai | Dipakai |
| --- | ---: | ---: | ---: |
| ASL Alphabet, 24 kelas | 72.000 | 14.137 | 12.000 |
| Sign Language MNIST, CSV train | 27.455 | 22.026 | 2.202 |
| Foto kamera Fijri | 63 | 63 | 63 |
| **Total** | **99.518** | **36.226** | **14.265** |

1. Training memakai `_detect_hand_robust`, dengan deteksi langsung, padding replicate 25%, kemudian padding dengan CLAHE. Target ASL Alphabet 500 lolos per kelas dan MNIST 120 lolos per kelas. MNIST 28×28 diperbesar ke 256×256 untuk deteksi. Gambar gagal deteksi dilewati.
2. `crop_roi_native64` membuat crop margin **1,08**, resize langsung 64×64, dan mask envelope. Gambar, label, landmark, serta aspect ratio disimpan dalam `raw_records`. Pengaturan deteksi dan margin training berbeda dari retry dan dua crop aplikasi yang dijelaskan di atas.
3. `train_test_split(test_size=0.2, stratify=labels_raw, random_state=42)` membagi `raw_records` menjadi **11.412 latih** dan **2.853 validasi** sebelum augmentasi dan ekstraksi fitur. Split memakai stratifikasi per kelas pada level gambar.
4. Latih menggunakan gambar asli dan cermin, ditambah dua variasi kamera dengan sudut acak masing-masing dalam rentang ±12° dan ±24°. Setiap variasi diberi cermin. Pengubahan intensitas memakai alpha 0,75–1,22 dan beta −18–18, blur Gaussian 3×3 sigma 0,7, serta jitter landmark sigma 0,006. Hasil latih berjumlah **68.472** sampel. Validasi menggunakan gambar asli dan cermin, menghasilkan **5.706** sampel dari 2.853 gambar unik.
5. Fitur diekstraksi setelah split. `StandardScaler` di-fit pada fitur latih. Bobot bloknya HOG **0,25**, LBP **0,80**, GLCM **2,20**, Hu+kontur **0,70**, 42 koordinat **1,60**, dan 54 fitur geometri **5,50**.
6. Enam kandidat `SVC(kernel='rbf', class_weight='balanced')` memakai kombinasi `C ∈ {5, 10, 25}` dan `gamma ∈ {'scale', 0.0006}`. Pemilihan berdasarkan macro-F1 validasi menghasilkan **C=25** dan **gamma=0,0006**. SVC di-fit melalui solver optimisasi.
7. Konfigurasi terpilih di-fit pada seluruh **14.265 × 6 = 85.590** sampel. Scaler final juga di-fit pada seluruh fitur tersebut. Ekspor menggunakan `eff_scale = scaler.scale_ / feature_weights`, lalu menulis `svm_hog.bin.gz` untuk Flutter.

Untuk memakai ketiga sumber pada notebook, `EXTERNAL_TRAIN_DIR` harus menunjuk folder foto kamera Fijri. Nilai bawaan path tersebut kosong. Nama fungsi Python `extract_hybrid_glcm_1919` dipertahankan dari versi sebelumnya, sedangkan keluaran pipeline V2 berisi 1.935 fitur.

## 7. Hasil evaluasi Hybrid GLCM V2

Confusion matrix model Hybrid GLCM V2 yang dipakai aplikasi berukuran **24×24**, dengan **5.551 benar**, **155 salah**, **accuracy/micro-F1 97,28%**, dan **macro-F1 97,33%**. Hasil menggunakan split validasi 20% dari gambar lolos MediaPipe, berupa 2.853 gambar asli beserta versi cerminnya. Model final aplikasi kemudian di-fit pada seluruh data sesuai langkah 7 di atas.

Aset aktif memiliki header `SHG1`, **1.935 fitur**, **18.696 support vector**, **24 kelas**, gamma **0,0006**, dan ukuran gzip **105.672.784 byte**. SHA-256 aset adalah `79fc812fc34e18eba80020872bcd5108dfaee7cff56a9919ebc5ce9d1114a863`.

Rincian per kelas, jumlah dataset, dan seluruh sel matriks tersedia dalam [laporan training V2](HASIL_TRAINING_MODEL_HYBRID_GLCM_V2.md). [CSV confusion matrix](training/glcm_v2/validation_rerun/20261215T133837860073Z/confusion_matrix.csv) dan [prediksi per sampel](training/glcm_v2/validation_rerun/20261215T133837860073Z/predictions.csv) menjadi bukti hitungan.

## 8. Backend autocorrect dan penyimpanan

Pada Latihan Bebas, huruf stabil masuk ke rangkaian sesi. Setelah pengguna mengakhiri sesi, aplikasi menyimpan riwayat lokal melalui SQLite dan meminta saran koreksi bila jumlah huruf memenuhi syarat. `LlmAutocorrectService` memvalidasi rangkaian A–Z sepanjang 2–120 karakter, memeriksa cache, memperoleh token instalasi anonim lewat `POST /v1/installations`, lalu mengirim teks ke `POST /v1/autocorrect` melalui HTTPS.

Backend Node.js memeriksa input, token, dan kuota SQLite sebelum memanggil API completion menggunakan prompt di `backend/autocorrect/completion.mjs`. Konfigurasi repo menetapkan 3 permintaan/60 detik dan 30/3.600 detik per instalasi, serta default 250/hari UTC secara global. Respons `corrected` yang berisi saran membuat pilihan kata/spasi muncul di `SessionCompleteSheet`. Saran yang dipilih memperbarui teks tampilan ringkasan. Riwayat menyimpan rangkaian deteksi awal.

Sumber koneksi berada di `lib/services/llm_autocorrect_service.dart` dan `lib/screens/camera_screen.dart`. Konfigurasi, endpoint, dan penanganan kegagalan dijelaskan dalam [panduan backend](../backend/autocorrect/README.md).
