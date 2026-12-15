# Validasi ulang Hybrid GLCM RBF SVM V2

**5,551 / 5,706 benar** | **155 salah** | Accuracy **97.28%** | Micro F1 **97.28%** | Macro F1 **97.33%**

Matriks ini dihitung langsung dari pasangan label aktual–prediksi pada run ini; bukan rekonstruksi run historis.
Matriks hitungan adalah jumlah aktual per pasangan kelas; matriks persen dinormalisasi per baris (kelas aktual). Persentase membulat dapat berjumlah 99,99% atau 100,01%.

| Huruf | Precision | Recall | F1 | Support |
| --- | ---: | ---: | ---: | ---: |
| A | 97.60% | 98.39% | 97.99% | 248 |
| B | 99.19% | 98.39% | 98.79% | 248 |
| C | 97.37% | 99.11% | 98.23% | 224 |
| D | 94.98% | 98.40% | 96.66% | 250 |
| E | 97.60% | 98.39% | 97.99% | 248 |
| F | 100.00% | 99.19% | 99.60% | 248 |
| G | 96.77% | 97.56% | 97.17% | 246 |
| H | 96.41% | 97.58% | 96.99% | 248 |
| I | 99.18% | 97.58% | 98.37% | 248 |
| K | 97.46% | 98.29% | 97.87% | 234 |
| L | 99.17% | 96.75% | 97.94% | 246 |
| M | 90.15% | 95.20% | 92.61% | 250 |
| N | 93.39% | 91.13% | 92.24% | 248 |
| O | 94.53% | 96.80% | 95.65% | 250 |
| P | 98.64% | 98.20% | 98.42% | 222 |
| Q | 99.07% | 95.09% | 97.04% | 224 |
| R | 98.25% | 97.39% | 97.82% | 230 |
| S | 95.97% | 95.97% | 95.97% | 248 |
| T | 98.20% | 98.20% | 98.20% | 222 |
| U | 100.00% | 100.00% | 100.00% | 202 |
| V | 99.08% | 95.58% | 97.30% | 226 |
| W | 97.14% | 98.08% | 97.61% | 208 |
| X | 96.58% | 94.96% | 95.76% | 238 |
| Y | 100.00% | 99.20% | 99.60% | 250 |

## Pasangan salah klasifikasi

| Aktual | Prediksi | Jumlah |
| --- | --- | ---: |
| N | M | 16 |
| M | N | 8 |
| V | W | 6 |
| Q | O | 4 |
| O | D | 4 |
| M | E | 4 |
| G | H | 4 |
| X | H | 3 |
| Y | A | 2 |
| X | O | 2 |
| X | N | 2 |
| X | I | 2 |
| X | G | 2 |
| W | K | 2 |
| W | B | 2 |
| V | X | 2 |
| V | M | 2 |
| T | L | 2 |
| T | G | 2 |
| S | V | 2 |
| S | Q | 2 |
| S | O | 2 |
| S | M | 2 |
| S | A | 2 |
| R | X | 2 |
| R | S | 2 |
| R | H | 2 |
| Q | T | 2 |
| Q | P | 2 |
| Q | K | 2 |
| P | O | 2 |
| P | G | 2 |
| O | N | 2 |
| O | M | 2 |
| N | E | 2 |
| N | D | 2 |
| N | C | 2 |
| L | S | 2 |
| L | O | 2 |
| L | N | 2 |
| L | C | 2 |
| K | R | 2 |
| K | D | 2 |
| I | X | 2 |
| I | S | 2 |
| I | D | 2 |
| H | X | 2 |
| H | G | 2 |
| H | C | 2 |
| G | T | 2 |
| F | D | 2 |
| E | S | 2 |
| E | A | 2 |
| D | R | 2 |
| D | O | 2 |
| C | N | 2 |
| B | S | 2 |
| B | M | 2 |
| A | M | 2 |
| A | K | 2 |
| X | P | 1 |
| Q | D | 1 |

![Confusion matrix hitungan validasi ulang](confusion_matrix.png)

![Confusion matrix persen per kelas aktual](confusion_matrix_row_percent.png)
