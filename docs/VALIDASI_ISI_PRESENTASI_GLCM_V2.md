# Pemeriksaan isi presentasi Hybrid GLCM V2

Tanggal: 15 Desember 2026. Presentasi: `presentasi_latihisyarat_ios.pptx`, 11 slide. Pemeriksaan mencakup teks slide, catatan pembicara, tabel dataset, seluruh sel matriks, kode training dan inferensi aplikasi. Model tidak dilatih ulang atau diubah dalam pemeriksaan ini.

## Model yang menjadi acuan

- Notebook pembuatan model: `training/TRAINING_SVM_HYBRID_GLCM_1935_COLAB.ipynb`.
- Aset aplikasi: `assets/models/svm_hog.bin.gz`.
- SHA-256 aset: `79fc812fc34e18eba80020872bcd5108dfaee7cff56a9919ebc5ce9d1114a863`.
- Header dibaca langsung: `SHG1`, 1.935 fitur, 18.696 support vector, 24 kelas, gamma `0.0006`.
- Label: `ABCDEFGHIKLMNOPQRSTUVWXY`.
- Fungsi utama ekstraksi, crop, bobot, augmentasi dan deteksi pada notebook matriks cocok secara struktur kode dengan notebook training. Nama fungsi Python `extract_hybrid_glcm_1919` masih nama lama; keluarannya menggabungkan 1.935 fitur pada versi ini.

## Hasil pemeriksaan per slide

| Slide | Isi yang diperiksa | Bukti kode / data | Hasil dan perbaikan |
| --- | --- | --- | --- |
| 1 | Identitas aplikasi dan Hybrid GLCM RBF SVM V2 | `lib/services/sign_classifier.dart`, header aset | Sesuai. Catatan menjelaskan cakupan 24 pose ASL statis, bukan penerjemahan bahasa isyarat lengkap. Nama anggota dipertahankan dari materi tim. |
| 2 | Foto/kamera, 21 landmark, crop 64×64, 1.935 fitur dan prediksi lokal | `sign_classifier.dart`, `svm_hog_classifier.dart`, `svm_hog_model.dart` | Sesuai. J dan Z di luar kelas model statis. |
| 3 | Dataset, seleksi MediaPipe dan split | Notebook training: konfigurasi, `collect_folder`, `collect_sign_mnist`, `train_test_split`, `build_split_features`; `environment.json` | Tabel diperjelas: jumlah sumber tersedia dibanding jumlah dipakai. MNIST 27.455 tersedia, 22.026 dipindai, 2.202 lolos dan dipakai. Maksimum 120 lolos per huruf. Ditambahkan urutan deteksi sebelum training. |
| 4 | Orientasi, ROI, grayscale, dua crop, masking dan kontras | `still_image_hand_detector.dart:34`, `:118`, `:235`; `svm_hog_input.dart:291`, `:391`; `svm_hog_model.dart:435` | Sesuai untuk aplikasi V2. Catatan membedakan crop training margin 1,08 dari dua crop aplikasi 1,06 dan 1,14. Fallback deteksi training dan aplikasi juga dibedakan. Masking bukan segmentasi tangan sempurna. |
| 5 | Nama, fungsi dan jumlah fitur | `svm_hog_model.dart:98`, `:420`, `:901`, `:1011` dan fungsi LBP/GLCM/Hu/kontur/landmark | Jumlah benar: 1.764+40+24+7+4+96=1.935. Deskripsi Hu dan kontur diperjelas sebagai bentuk mask foreground karena tidak menjamin siluet tangan yang sempurna. HOG tetap digunakan. |
| 6 | Standardisasi, pembobotan, RBF dan voting | Notebook: `block_weights_1935`, `export_flutter_bin_gz`; `svm_hog_model.dart:812` | Ditambahkan pembobotan fitur dalam penjelasan. Catatan memuat C=25, gamma=0,0006, 276 pasangan kelas dan scale efektif. Skor keputusan bukan probabilitas. |
| 7 | Empat varian upload dan penerimaan hasil | `sign_classifier.dart:61`; `svm_hog_model.dart:173`, `:287`, `:106` | Empat varian dan rata-rata skor sesuai. Catatan menjabarkan pasangan pendukung yang sah. Ditambahkan bahwa margin 0,50 bukan confidence 50%. V2 tidak memakai retry kontras tambahan model lama. |
| 8 | Video, voting temporal dan rangkaian huruf | `camera_screen.dart:630`, `:702`, `:727`; `stable_sign.dart:3` | Diperjelas bahwa frekuensi mengikuti waktu proses. Jalur Hybrid memiliki jeda inferensi minimal 120 ms, bukan tetap 4/s. Minimal 3 label sama dalam jendela maksimal 4 hasil. Label berbeda yang stabil dapat tercatat tanpa melepas tangan. Dua callback tanpa tangan membuka pengunci huruf sama. |
| 9 | Koreksi otomatis, token anonim, REST dan kuota | `camera_screen.dart:1024`; `llm_autocorrect_service.dart:43`; `server.mjs`, `quota.mjs:33`, `completion.mjs:1`, `compose.yaml` | Sesuai konfigurasi repo: 3/60 detik dan 30/3.600 detik per token instalasi, default 250/hari UTC global. Ditandai sebagai contoh keluaran koreksi, bukan hasil yang dijamin. Catatan menjelaskan cache dan kegagalan API. |
| 10 | Semua 576 sel, label, metrik dan populasi evaluasi | `docs/training/glcm_v2/validation_rerun/20261215T133837860073Z/` | Seluruh sel cocok dengan `predictions.csv`. 5.551 benar, 155 salah, accuracy/micro-F1 97,283561%, macro-F1 97,325611%. Subtitle memperjelas 2.853 gambar × 2 varian dan seleksi MediaPipe. Matriks tetap di slide 10. |
| 11 | Penutup dan urutan demo | `upload_screen.dart`, `camera_screen.dart`, `session_complete_sheet.dart` | Sesuai. Saran koreksi muncul jika respons menyediakan saran, tidak dijanjikan untuk semua input. |

## Perhitungan yang diperiksa ulang

| Ukuran | Nilai |
| --- | ---: |
| ASL Alphabet: dipindai / dipakai | 14.137 / 12.000 |
| Sign MNIST: dipindai / dipakai | 22.026 / 2.202 |
| Foto HP: dipindai / dipakai | 63 / 63 |
| Gabungan gambar dipakai | 14.265 |
| Latih 80% sebelum augmentasi | 11.412 |
| Latih setelah augmentasi 6× | 68.472 |
| Validasi 20% gambar unik | 2.853 |
| Validasi asli dan cermin | 5.706 |
| Jumlah diagonal matriks | 5.551 |
| Jumlah di luar diagonal | 155 |
| Pasangan salah dengan hitungan positif | 62 |
| Accuracy dan micro-F1 | 5.551 / 5.706 = 97,283561% |
| Macro-F1 | 97,325611% |

## Cakupan hasil

Matriks adalah **hasil evaluasi Hybrid GLCM V2 yang dipakai aplikasi**, pada split validasi **20%** dari gambar lolos MediaPipe. Setiap gambar validasi menyumbang varian asli dan cermin. Kandidat dipilih memakai macro-F1 validasi. Konfigurasi terpilih kemudian di-fit pada seluruh gabungan data untuk menghasilkan bobot final aplikasi. Accuracy **97,28%** memiliki cakupan 5.706 sampel validasi tersebut.

Pemeriksaan cloud menggunakan kode dan konfigurasi dalam repo. Pemeriksaan ini tidak mengakses VPS untuk membuktikan konfigurasi deployment yang sedang berjalan. Tampilan PPT diperiksa melalui render lokal, bukan eksekusi PowerPoint. Sumber teknis dan penjelasan rinci sudah dimasukkan ke catatan pembicara tiap slide.
