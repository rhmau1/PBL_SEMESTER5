# Backend Koreksi Kata LatihIsyarat

Layanan Node.js ringan untuk memisahkan spasi dan mengoreksi rangkaian huruf hasil **Latihan Bebas** secara otomatis melalui HTTPS.

---

## 1. Alur Kerja dengan Aplikasi Flutter

Saat **Latihan Bebas** selesai dengan **2 sampai 120 huruf** (`[A-Z]{2,120}`), `LlmAutocorrectService` mengirim rangkaian huruf tersebut secara otomatis:
- Jika model mengembalikan status `corrected` beserta saran, aplikasi menampilkan hingga **3 pilihan** di `SessionCompleteSheet`.
- Jika statusnya `already_valid` atau `no_match`, teks hasil deteksi asli tetap dipertahankan.
- Rangkaian asli sudah tersimpan di SQLite sebelum saran ditampilkan, sehingga memilih saran tidak menulis ulang riwayat.

---

## 2. Endpoint API dan Batas Kuota

| Endpoint | Fungsi | Ketentuan & Batas |
| --- | --- | --- |
| `GET /healthz` | Pemeriksaan kesehatan server | Mengembalikan `{ status: "ok", quotaMode: "installation" }`. |
| `POST /v1/installations` | Registrasi token instalasi anonim | Body harus `{}`. Mengembalikan `201` dengan `token` acak. Traefik membatasi 20/jam (burst 10) per IP. |
| `POST /v1/autocorrect` | Koreksi teks rangkaian huruf | Header `Authorization: Bearer <token>`, body `{"text":"SAYALAPAR"}` (maks 1.024 byte, `2..120` huruf kapital). Maks **3** request/60 detik dan **30** request/60 menit per token. |

- **Jatah Harian Global**: Default **`250`** panggilan per hari UTC (reset pukul `07.00 WIB`), dikelola oleh SQLite lokal (`quota.sqlite`). Jika tercapai, server merespons `429` dengan header `Retry-After`.
- **Concurrency & Proteksi**: Maksimal `6` request aktif bersamaan (`503` jika penuh), dengan batas ingress Traefik `10` req/s (burst `20`). Token instalasi terpisah dari identitas perangkat.

---

## 3. Deploy (Docker Compose) & Build Android

Konfigurasi [`compose.yaml`](compose.yaml) terintegrasi dengan jaringan eksternal Traefik `coolify` dan TLS `letsencrypt`:

1. Siapkan environment variable `AUTOCORRECT_HOST` dan file secret `LLM_SECRET_FILE` (dapat dibaca UID `1000` dalam container).
2. Variabel opsional: `LLM_MODEL` (default `gpt-6.2-sol`), `DAILY_LIMIT` (default `250`), `LLM_COMPLETION_URL`.
3. Jalankan container (limit resource `256 MiB` RAM, `0.25 vCPU`, read-only rootfs):

```bash
docker compose up --build -d --wait
```

APK Flutter memakai alamat HTTPS VPS bawaan tanpa konfigurasi tambahan:

```bash
flutter build apk --debug
```

Gunakan `--dart-define=AUTOCORRECT_BASE_URL=https://HOST_BACKEND` hanya bila ingin menguji server backend lain saat pengembangan.
