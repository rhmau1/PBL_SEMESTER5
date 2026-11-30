# Uji ulang Upload LatihIsyarat di Vivo

Pengujian tanggal 30 November 2026 menggunakan Vivo 1918 dan APK debug dengan tombol Ganti foto. Semua 97 foto lama dimasukkan lewat Deteksi → Upload → Banyak gambar, dalam dua batch. Hasil di bawah adalah prediksi pertama setiap foto.

Nomor kartu dibaca dari layar aplikasi dan dipasangkan dengan nama file dari cache pemilih gambar berdasarkan urutan waktu penyalinan. Target dan hasil pembanding diambil dari catatan uji Vivo sebelumnya pada batch yang sama. Akurasi dihitung dari prediksi benar yang diterima dibagi seluruh foto, termasuk hasil ragu dan tangan yang tidak terdeteksi.

| Set foto | Versi | Benar | Salah | Belum yakin | Tangan tidak terdeteksi | Gagal lain | Akurasi |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Foto pribadi | Sebelumnya | 36 | 27 | 10 | 0 | 0 | 49,32% |
| Foto pribadi | Uji ulang | 41 | 25 | 7 | 0 | 0 | 56,16% |
| Foto Drive | Sebelumnya | 11 | 5 | 1 | 7 | 0 | 45,83% |
| Foto Drive | Uji ulang | 11 | 5 | 1 | 7 | 0 | 45,83% |

## Foto pribadi

Lima foto berubah menjadi benar: IMG_6013.JPG, IMG_6014.JPG, IMG_6016.JPG, IMG_6023.JPG, dan IMG_6044.JPG. Seluruh 36 foto yang sebelumnya benar tetap benar. Empat hasil yang sebelumnya ragu berubah menjadi prediksi salah.

| Nomor di aplikasi | File | Target | Hasil sebelumnya | Hasil uji ulang | Status uji ulang |
| ---: | --- | --- | --- | --- | --- |
| 1 | IMG_5991.JPG | A | Belum yakin (M) | Belum yakin (S) | Belum yakin |
| 2 | IMG_5992.JPG | A | S | S | Salah |
| 3 | IMG_5993.JPG | A | S | S | Salah |
| 4 | IMG_5994.JPG | B | B | B | Benar |
| 5 | IMG_5995.JPG | B | B | B | Benar |
| 6 | IMG_5996.JPG | B | B | B | Benar |
| 7 | IMG_5997.JPG | B | B | B | Benar |
| 8 | IMG_5998.JPG | C | C | C | Benar |
| 9 | IMG_5999.JPG | C | C | C | Benar |
| 10 | IMG_6001.JPG | C | C | C | Benar |
| 11 | IMG_6002.JPG | D | L | Belum yakin (X) | Belum yakin |
| 12 | IMG_6003.JPG | D | X | X | Salah |
| 13 | IMG_6004.JPG | D | L | L | Salah |
| 14 | IMG_6005.JPG | E | E | E | Benar |
| 15 | IMG_6006.JPG | E | E | E | Benar |
| 16 | IMG_6007.JPG | E | E | E | Benar |
| 17 | IMG_6008.JPG | F | F | F | Benar |
| 18 | IMG_6009.JPG | F | F | F | Benar |
| 19 | IMG_6010.JPG | F | F | F | Benar |
| 20 | IMG_6011.JPG | G | P | P | Salah |
| 21 | IMG_6012.JPG | G | G | G | Benar |
| 22 | IMG_6013.JPG | G | P | G | Benar |
| 23 | IMG_6014.JPG | H | P | H | Benar |
| 24 | IMG_6015.JPG | H | P | P | Salah |
| 25 | IMG_6016.JPG | H | Belum yakin (P) | H | Benar |
| 26 | IMG_6017.JPG | I | I | I | Benar |
| 27 | IMG_6018.JPG | I | I | I | Benar |
| 28 | IMG_6019.JPG | I | I | I | Benar |
| 29 | IMG_6020.JPG | K | K | K | Benar |
| 30 | IMG_6021.JPG | K | L | Belum yakin (L) | Belum yakin |
| 31 | IMG_6022.JPG | K | K | K | Benar |
| 32 | IMG_6023.JPG | L | Belum yakin (T) | L | Benar |
| 33 | IMG_6024.JPG | L | L | L | Benar |
| 34 | IMG_6025.JPG | L | L | L | Benar |
| 35 | IMG_6026.JPG | M | M | M | Benar |
| 36 | IMG_6027.JPG | M | M | M | Benar |
| 37 | IMG_6028.JPG | M | A | A | Salah |
| 38 | IMG_6029.JPG | N | Belum yakin (M) | A | Salah |
| 39 | IMG_6030.JPG | N | A | A | Salah |
| 40 | IMG_6031.JPG | N | M | Belum yakin (M) | Belum yakin |
| 41 | IMG_6032.JPG | O | C | C | Salah |
| 42 | IMG_6033.JPG | O | C | C | Salah |
| 43 | IMG_6034.JPG | O | C | C | Salah |
| 44 | IMG_6035.JPG | P | P | P | Benar |
| 45 | IMG_6036.JPG | P | H | H | Salah |
| 46 | IMG_6037.JPG | P | P | P | Benar |
| 47 | IMG_6038.JPG | Q | N | N | Salah |
| 48 | IMG_6039.JPG | Q | N | N | Salah |
| 49 | IMG_6040.JPG | Q | N | N | Salah |
| 50 | IMG_6041.JPG | R | U | U | Salah |
| 51 | IMG_6042.JPG | R | R | R | Benar |
| 52 | IMG_6043.JPG | R | R | R | Benar |
| 53 | IMG_6044.JPG | S | Belum yakin (S) | S | Benar |
| 54 | IMG_6045.JPG | S | Belum yakin (S) | Belum yakin (S) | Belum yakin |
| 55 | IMG_6046.JPG | S | S | S | Benar |
| 56 | IMG_6047.JPG | T | Belum yakin (Q) | P | Salah |
| 57 | IMG_6048.JPG | T | Q | Q | Salah |
| 58 | IMG_6049.JPG | T | G | G | Salah |
| 59 | IMG_6050.JPG | U | U | U | Benar |
| 60 | IMG_6051.JPG | U | K | K | Salah |
| 61 | IMG_6052.JPG | U | Belum yakin (M) | Belum yakin (U) | Belum yakin |
| 62 | IMG_6053.JPG | V | V | V | Benar |
| 63 | IMG_6054.JPG | V | V | V | Benar |
| 64 | IMG_6055.JPG | V | U | Belum yakin (U) | Belum yakin |
| 65 | IMG_6056.JPG | W | W | W | Benar |
| 66 | IMG_6057.JPG | W | W | W | Benar |
| 67 | IMG_6058.JPG | W | Belum yakin (E) | B | Salah |
| 68 | IMG_6059.JPG | X | D | D | Salah |
| 69 | IMG_6060.JPG | X | Belum yakin (H) | D | Salah |
| 70 | IMG_6061.JPG | X | X | X | Benar |
| 71 | IMG_6062.JPG | Y | L | L | Salah |
| 72 | IMG_6063.JPG | Y | Y | Y | Benar |
| 73 | IMG_6064.JPG | Y | Y | Y | Benar |

## Foto Drive

Berubah menjadi benar 0 foto. Hasil yang sebelumnya benar lalu salah atau ditahan 0 foto.

| Nomor di aplikasi | File | Target | Hasil sebelumnya | Hasil uji ulang | Status uji ulang |
| ---: | --- | --- | --- | --- | --- |
| 1 | a.jpg | A | A | A | Benar |
| 2 | b.jpg | B | B | B | Benar |
| 3 | c.jpg | C | B | B | Salah |
| 4 | d.jpg | D | Tangan tidak terdeteksi oleh MediaPipe | Gagal memproses: Tangan tidak terdeteksi. Gunakan foto dengan seluruh jari terlihat. | Tangan tidak terdeteksi |
| 5 | e.jpg | E | E | E | Benar |
| 6 | f.jpg | F | F | F | Benar |
| 7 | g.jpg | G | Tangan tidak terdeteksi oleh MediaPipe | Gagal memproses: Tangan tidak terdeteksi. Gunakan foto dengan seluruh jari terlihat. | Tangan tidak terdeteksi |
| 8 | h1.jpg | H | H | H | Benar |
| 9 | i1.jpg | I | I | I | Benar |
| 10 | k1.jpg | K | Tangan tidak terdeteksi oleh MediaPipe | Gagal memproses: Tangan tidak terdeteksi. Gunakan foto dengan seluruh jari terlihat. | Tangan tidak terdeteksi |
| 11 | l1.jpg | L | L | L | Benar |
| 12 | m1.jpg | M | E | E | Salah |
| 13 | n1.jpg | N | Tangan tidak terdeteksi oleh MediaPipe | Gagal memproses: Tangan tidak terdeteksi. Gunakan foto dengan seluruh jari terlihat. | Tangan tidak terdeteksi |
| 14 | o1.jpg | O | E | E | Salah |
| 15 | p1.jpg | P | N | N | Salah |
| 16 | q1.jpg | Q | Tangan tidak terdeteksi oleh MediaPipe | Gagal memproses: Tangan tidak terdeteksi. Gunakan foto dengan seluruh jari terlihat. | Tangan tidak terdeteksi |
| 17 | r1.jpg | R | R | R | Benar |
| 18 | s1.jpg | S | Belum yakin (S) | Belum yakin (S) | Belum yakin |
| 19 | t1.jpg | T | Tangan tidak terdeteksi oleh MediaPipe | Gagal memproses: Tangan tidak terdeteksi. Gunakan foto dengan seluruh jari terlihat. | Tangan tidak terdeteksi |
| 20 | u1.jpg | U | R | R | Salah |
| 21 | v1.jpg | V | V | V | Benar |
| 22 | w1.jpg | W | W | W | Benar |
| 23 | x1.jpg | X | Tangan tidak terdeteksi oleh MediaPipe | Gagal memproses: Tangan tidak terdeteksi. Gunakan foto dengan seluruh jari terlihat. | Tangan tidak terdeteksi |
| 24 | y1.jpg | Y | Y | Y | Benar |

## Sumber bukti dan batas hasil

Model yang dipakai adalah Hybrid RBF SVM dengan 1.867 fitur dan 24 kelas. Ukuran aset `assets/models/svm_hog.bin.gz` adalah 34.932.485 byte. SHA-256 model:

```text
f8945f3efaf625f0c84c0936698668e33997465ec5b1d30a21074b0885c7ec8d
```

Catatan sumber lokal pengujian berada di `build/vivo_hybrid_photo_20261130/`:

- `retest-pribadi-cards.json` dan `retest-drive-cards.json`: hasil yang dibaca dari kartu UI.
- `retest-pribadi-order.txt` dan `retest-drive-order.txt`: urutan file berdasarkan waktu penyalinan cache pemilih gambar.
- `retest-pribadi-ui/` dan `retest-drive-ui/`: dump XML layar untuk memeriksa nomor kartu serta hasilnya.
- `hasil-uji.md`: catatan pembanding Vivo sebelumnya.

Folder `build/` tidak ikut Git. Tabel per foto dalam dokumen ini mempertahankan hasil dari bukti lokal tersebut. Foto pribadi tidak disertakan dalam dokumen.

Dua set ini pernah dipakai untuk evaluasi dan perbaikan sebelumnya. Nilainya menggambarkan hasil pada foto yang sama, bukan estimasi akurasi pada kumpulan foto baru yang independen. Target foto pribadi mengikuti pemetaan audit sebelumnya. Tiga foto IMG_6047.JPG sampai IMG_6049.JPG tetap dihitung sebagai T untuk menjaga perbandingan, walaupun kesesuaian posenya dengan panduan perlu diperiksa terpisah.

Angka 41/73 di sini berasal dari UI Vivo. Replay komputer dengan landmark tetap pernah memberi 42/73. Keduanya memakai jalur pengujian berbeda dan tidak dipertukarkan. Tujuh kegagalan pada set Drive terjadi di deteksi tangan, sebelum klasifikasi SVM.

Perubahan terakhir pada panduan posisi tangan dan tombol Ganti foto tidak mengubah isi foto lama. Manfaat panduan perlu diuji menggunakan foto baru yang diambil mengikuti instruksi. Hasil ini juga tidak membuktikan seluruh fitur aplikasi atau versi APK setelah merge berikutnya sudah diuji.

[Penjelasan alur preprocessing dan keputusan model](ARSITEKTUR_DAN_ALUR_SISTEM_HYBRID.md).
