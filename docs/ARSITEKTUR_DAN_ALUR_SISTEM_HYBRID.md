# Arsitektur dan alur deteksi Hybrid SVM

Dokumen ini menjelaskan implementasi LatihIsyarat yang diperiksa pada 30 November 2026. Aplikasi mengenali 24 huruf ASL statis, A sampai Y tanpa J dan Z, dengan Hybrid RBF SVM. Deteksi tangan memakai MediaPipe. Klasifikasi berjalan di perangkat, sedangkan saran kata Gemini memerlukan koneksi internet dan API key.

## 1. Alur foto, upload, dan video

```mermaid
flowchart TD
    FILE["Foto kamera atau upload galeri"] --> ORIENT["Decode dan koreksi orientasi EXIF"]
    ORIENT --> MPIMAGE["MediaPipe IMAGE: cari tepat satu tangan pada gambar berwarna"]
    MPIMAGE -->|"Tidak ada atau lebih dari satu tangan"| ERROR["Tampilkan alasan dan minta foto lain"]
    MPIMAGE -->|"21 landmark X/Y"| ROI["Tentukan kotak tangan dari landmark"]
    ORIENT --> GRAY["Hitung grayscale dari gambar berorientasi benar"]
    ROI --> CROP["Dua crop persegi: padding 1,05 dan 1,12"]
    GRAY --> CROP
    CROP --> RESIZE["Resize 28x28 dengan average, lalu 64x64 dengan linear"]
    RESIZE --> HOG["HOG: 1.764 angka"]
    RESIZE --> LBP["Uniform LBP: 40 angka"]
    RESIZE --> MASK["Mask berdasarkan selisih latar dan Otsu"]
    MASK --> HU["Hu Moments: 7 angka"]
    MASK --> GEO["Geometri kontur: 4 angka"]
    MPIMAGE --> LAND["Koordinat X/Y ternormalisasi dan jarak: 52 angka"]
    HOG --> VECTOR["Gabungkan 1.867 fitur per crop"]
    LBP --> VECTOR
    HU --> VECTOR
    GEO --> VECTOR
    LAND --> VECTOR
    VECTOR --> SCALE["Sesuaikan fitur memakai mean dan scale tersimpan"]
    SCALE --> SVM["RBF SVM: voting pasangan kelas dan skor"]
    SVM --> DECISION["Periksa hasil kedua crop sesuai mode"]
    DECISION --> RESULT["Huruf diterima atau hasil belum yakin"]
    RESULT --> HISTORY["Simpan hasil diterima ke riwayat"]
    VIDEO["Video: frame Y-plane dan landmark terbaru"] --> LIVECROP["Sampling luma, rotasi, dan crop dari landmark"]
    LIVECROP --> RESIZE
    VIDEO --> LAND
    SVM --> STABLE["Video: StableSign, minimal 3 dari 4 hasil analisis"]
    STABLE --> SEQUENCE["Rangkaian huruf latihan bebas"]
    SEQUENCE --> RAWSTORE["Simpan rangkaian asli saat sesi diakhiri"]
    SEQUENCE -->|"Minimal dua huruf"| LLM["Minta saran kata dan spasi ke Gemini"]
    LLM --> SUGGEST["Tampilkan saran untuk dipilih pengguna"]
```

Diagram menunjukkan jalur utama ketika MediaPipe berhasil membaca tangan. Video juga mempunyai jalur `classifyLuma` ketika landmark tidak tersedia atau sudah lebih dari 600 ms. Jalur ini memakai persiapan gambar berbasis segmentasi dan berbeda dari jalur Hybrid dengan landmark.

### Foto dan upload sebelum masuk model

1. [`SvmHogInput.decode`](../lib/services/svm_hog_input.dart) memakai `decodeImage` dan `bakeOrientation` dari package `image` untuk membaca berkas serta menerapkan orientasi EXIF.
2. [`StillImageHandDetector`](../lib/services/still_image_hand_detector.dart) menyiapkan gambar dengan sisi terpanjang maksimal 1.024 piksel, kemudian mengirim JPEG berwarna ke native Android melalui `MethodChannel`. Gambar untuk menentukan landmark ini terpisah dari gambar sumber yang dibaca backend untuk crop.
3. [`StillImageHandLandmarker.kt`](../android/app/src/main/kotlin/com/example/sign_language/StillImageHandLandmarker.kt) menjalankan MediaPipe dalam `RunningMode.IMAGE` pada CPU. Detektor mencari maksimal dua tangan dengan ambang detection dan presence masing-masing 0,35. Aplikasi menerima gambar yang menghasilkan tepat satu tangan dengan 21 landmark.
4. Backend membaca gambar sumber, membetulkan orientasinya, lalu menggunakan nilai minimum dan maksimum X/Y landmark sebagai ROI (*region of interest*). Grayscale dihitung dengan `0.299R + 0.587G + 0.114B`.
5. `prepareHandCropFromNormalizedRoi` membuat dua crop persegi dengan skala 1,05 dan 1,12 terhadap sisi kotak landmark terpanjang. Area yang melewati batas foto diisi nilai grayscale rata-rata gambar. Crop yang lebih lebar tetap berpusat pada kotak yang sama.
6. Setiap crop diperkecil menjadi 28x28 dengan `Interpolation.average`, lalu diperbesar menjadi 64x64 dengan `Interpolation.linear`. Pembesaran ini menyesuaikan ukuran input ekstraksi fitur dan tidak menambah detail asli.

Lighting flattening, connected components, serta operasi morfologi ada pada helper segmentasi `prepareHandCrops`. Ketiganya bukan langkah wajib pada jalur Foto/Upload yang berhasil memakai landmark. Jalur Foto/Upload juga tidak otomatis beralih ke segmentasi saat MediaPipe gagal. Pesan kegagalannya ditampilkan kepada pengguna.

### Video sebelum masuk model

Kamera mengirim frame dan bidang luminansi Y. Pemberian frame ke MediaPipe dibatasi interval minimal 80 ms. Pengajuan inferensi SVM berjarak minimal 250 ms dan hanya berjalan ketika inferensi sebelumnya selesai. Karena itu, jumlah frame yang dianalisis mengikuti durasi sesi dan kecepatan perangkat.

`fromLuma` membaca Y-plane dengan memperhatikan stride dan pixel stride, melakukan sampling berdasarkan ukuran frame, lalu memutar gambar sesuai orientasi sensor. Jalur dengan landmark membuat dua crop yang kemudian mengikuti resize dan ekstraksi fitur yang sama. Koreksi rasio aspek fitur landmark pada berkas foto dikirim melalui `imageAspectRatio`, sedangkan pemanggilan Hybrid video saat ini memakai nilai default 1,0.

## 2. Ekstraksi fitur sebelum klasifikasi SVM

Ekstraksi fitur dikerjakan oleh kode Dart pada [`SvmHogModel`](../lib/services/svm_hog_model.dart). SVM menerima vektor angka hasil ekstraksi, bukan gambar mentah.

| Fitur | Dimensi | Perhitungan dan tujuannya |
| --- | ---: | --- |
| HOG | 1.764 | `hog`: gambar 64x64, transformasi akar intensitas, 9 bin orientasi, sel 8x8, blok 2x2, dan L2-Hys. Merangkum arah serta kekuatan tepi tangan. |
| Uniform LBP | 40 | `lbpGrid2x2`: bandingkan piksel dengan delapan tetangganya. Bentuk histogram 10 bin pada masing-masing dari empat wilayah gambar. Merangkum tekstur lokal. |
| Hu Moments | 7 | `huMoments`: hitung tujuh momen bentuk dari mask biner, lalu transformasi log bertanda. |
| Geometri kontur | 4 | `contourGeometry`: aspect ratio, solidity, extent, dan circularity. Area serta perimeter dipakai dalam perhitungan, bukan disimpan sebagai dua fitur terpisah. |
| Geometri landmark | 52 | `extractLandmarkFeatures`: 42 koordinat X/Y dari 21 titik ditambah 10 jarak antartitik. Koordinat Z dan sudut tidak masuk vektor ini. |
| Total | 1.867 | `extractHybridFeatures` menggabungkan seluruh fitur dalam urutan di atas. |

HOG dan LBP menerima piksel grayscale. Hu Moments dan geometri kontur menerima mask hasil `_foregroundMask64`, yang mengukur perbedaan terhadap median piksel tepi lalu menerapkan ambang Otsu dengan batas minimum 10. Mask ini tidak menggantikan input HOG/LBP.

Landmark dinyatakan relatif terhadap pergelangan tangan, lalu dibagi jarak terjauh dari pergelangan ke landmark lain. Sepuluh jarak dihitung dari titik yang sudah dinormalisasi. Pada jalur berkas, selisih X juga dikalikan rasio lebar/tinggi gambar agar sumbu X dan Y memakai satuan yang sebanding.

## 3. Pemodelan dan inferensi

Aset aktif adalah [`svm_hog.bin.gz`](../assets/models/svm_hog.bin.gz), berukuran 34.932.485 byte atau sekitar 34,93 MB. Header biner menyimpan format `SHG1`, 1.867 fitur, 24 kelas, 5.501 support vectors, dan gamma numerik `0.0003824091775167988`.

[`SvmHogClassifier`](../lib/services/svm_hog_classifier.dart) memuat aset, mengirim data model melalui `TransferableTypedData`, dan menjalankan inferensi pada worker `Isolate.spawn`. Permintaan berkas memakai path dan koordinat landmark. Pemindahan model ke worker mengurangi pekerjaan inferensi pada isolate UI, tetapi bukan jaminan angka FPS tertentu.

Di dalam `predict`, setiap fitur disesuaikan menggunakan `(fitur - mean) / scale` dari aset. Selanjutnya kernel RBF menghitung kemiripan terhadap support vectors. Untuk 24 kelas, model membandingkan 276 pasangan kelas. Voting dan margin pasangan menghasilkan label serta skor kelas. Skor ini bukan probabilitas atau persentase akurasi.

### Konfigurasi notebook training yang tersimpan

[`TRAINING_SVM_HYBRID_1867_COLAB.ipynb`](../training/TRAINING_SVM_HYBRID_1867_COLAB.ipynb) mengunduh ASL Alphabet, memilih maksimal 250 foto per kelas sebelum penyaringan deteksi tangan, dan memakai `SEED=42`. Konfigurasi default menambahkan horizontal mirror. Fitur dibagi dengan `train_test_split` berstratifikasi, 80% untuk training dan 20% untuk validation.

Notebook melatih dua kandidat RBF SVM, `C=10` dan `C=50`, dengan `gamma='scale'`. Kandidat dipilih berdasarkan macro-F1 validation. Setelah itu model final dilatih pada seluruh fitur yang terkumpul. Setelah StandardScaler, 52 fitur landmark diberi bobot 4 kali. Saat ekspor, pembobotan tersebut dimasukkan ke nilai `scale` dalam aset.

Notebook yang tercatat di repo tidak menyimpan output training. Nilai C pemenang, nilai validation, dan hubungan pasti ekspor notebook dengan aset aktif belum dibuktikan oleh laporan atau manifest yang mengikat keduanya. Format SHG1 juga tidak menyimpan nilai C. Karena itu dokumen ini tidak menetapkan C aktif sebagai 100 atau mengklaim skor training tertentu.

Augmentasi mirror dilakukan sebelum pembagian data. Foto asli dan variannya tidak dikelompokkan saat split, sehingga konfigurasi tersebut belum menjamin pemisahan berdasarkan foto asal. Notebook ini juga tidak menyediakan test akhir yang terpisah dari validation. Hasil uji foto di aplikasi dicatat terpisah pada laporan pengujian.

## 4. Keputusan hasil dan stabilisasi

| Mode | Syarat keputusan |
| --- | --- |
| Foto kamera | Label kedua crop harus sama. Jalur ini tidak memakai percobaan kontras tambahan khusus Upload. |
| Upload | Jika kedua label sama, rata-rata skor dua crop harus memberi selisih minimal 0,5 antara label tersebut dan pesaing terkuat. Jika label awal berbeda, aplikasi mencoba contrast stretching pada kedua crop lalu memeriksa kesepakatan dan margin kembali. |
| Video | Prediksi yang diterima dari backend masuk ke `StableSign`. Minimal tiga dari empat hasil analisis terakhir harus memberi label sama agar label dipancarkan. |

`stretchUploadContrast` memakai persentil intensitas 5% dan 95%. Rentang dipetakan ke 0 sampai 255, sementara nilai di luar rentang dipotong. Penyesuaian dilewati bila rentang intensitas kurang dari 32 atau sudah mencakup 0 sampai 255.

Margin 0,5 poin skor SVM berbeda dari confidence 50%. [`SignPrediction`](../lib/models/sign_prediction.dart) mempunyai batas umum confidence 0,50 ketika `agreement` tidak tersedia. Adapter Hybrid memberikan `confidence=null` dan keputusan `agreement` dari backend, sehingga keputusan Hybrid mengikuti aturan crop dan margin tadi.

[`StableSign`](../lib/services/stable_sign.dart) tidak mengeluarkan label yang sama berulang kali selama pose ditahan. Dua hasil berturut-turut dengan `hasForeground=false` dan label kosong akan mereset status. Yang dihitung adalah hasil analisis, bukan seluruh frame mentah kamera.

Pada Upload, pengguna dapat mengganti satu foto yang ragu atau gagal diproses melalui tombol Ganti foto. Aplikasi mempertahankan hasil foto lain serta posisi foto yang diganti dalam batch.

## 5. Saran kata dan spasi melalui Gemini

[`LlmAutocorrectService`](../lib/services/llm_autocorrect_service.dart) dipanggil setelah sesi latihan bebas selesai dan rangkaian hasil memiliki minimal dua huruf. Mode target huruf, Foto, dan Upload tidak melalui layanan ini.

Kode mengonfigurasi nama model `gemini-3.5-flash-lite`. Pemanggilan memerlukan internet serta `GEMINI_API_KEY` pada saat build. Nama yang tercantum adalah konfigurasi kode, bukan bukti keberhasilan permintaan API. Bila key kosong, koneksi gagal, timeout, atau respons tidak sesuai, layanan mengembalikan `noMatch` dan hasil deteksi asli tetap tersedia.

Input diubah menjadi huruf kapital, diperiksa dengan regex `^[A-Z]+$`, dan dicari dalam cache memori. System prompt meminta pemisahan kata dan koreksi terbatas berdasarkan confusion map. Respons dapat memuat maksimal tiga saran. Aturan confusion map dan kata baku diberikan melalui prompt, tanpa pemeriksaan lokal yang membuktikan setiap saran mengikuti aturan tersebut.

`connectionTimeout`, `postUrl`, `request.close`, dan pembacaan respons masing-masing menggunakan durasi empat detik. Implementasi ini bukan satu deadline total empat detik.

[`SessionCompleteSheet`](../lib/widgets/session_complete_sheet.dart) menampilkan saran sebagai pilihan. Pengguna mengetuk saran untuk mengubah pilihan teks pada sheet. Rangkaian asli sudah disimpan sebelum sheet ditampilkan, dan pemilihan saran tidak menulis ulang riwayat.

## 6. Riwayat lokal dan hasil pengujian

[`DatabaseHelper`](../lib/services/database_helper.dart) menyimpan tabel `history` pada SQLite versi skema 4. Video latihan bebas menyimpan rangkaian asli yang tidak kosong saat sesi diakhiri. Foto kamera dan Upload menyimpan prediksi yang diterima. Hasil ragu tidak disimpan sebagai keberhasilan Upload.

| Field | Nilai yang dipakai alur aplikasi |
| --- | --- |
| `gesture` | Huruf atau rangkaian huruf asli hasil deteksi. |
| `confidence` | `null` pada adapter Hybrid saat ini. |
| `accuracy` | Teks persentase bila confidence tersedia. Jika kosong, memakai karakter placeholder yang ditentukan `HistoryItem`. Field ini bukan akurasi test dataset atau status konsensus. |
| `date`, `time` | Waktu lokal pembuatan hasil. |
| `source` | `video`, `photo`, atau `upload`. |
| `model_id` | `svm_hog`, dari pilihan `SignModel.svmHog`. Konstanta backend `svm_multimodal_contour_v3` tidak dikirim sebagai ID riwayat oleh alur ini. |
| `image_path`, `video_path` | Lokasi media lokal yang tersimpan. |

[Hasil uji ulang 97 foto di Vivo](HASIL_UJI_VIVO_20261130.md) memuat hasil per foto, perbandingan dengan uji sebelumnya, dan batas interpretasinya.
