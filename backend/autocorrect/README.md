# Backend koreksi LatihIsyarat

Saat Latihan Bebas berakhir dengan 2 sampai 120 huruf, Flutter meminta saran secara otomatis. Backend memakai system prompt dan format jawaban dari `main` pada commit `505cdc0`. Jika model mengembalikan status `corrected` dengan saran, aplikasi menampilkan hingga tiga pilihan. Status `already_valid` dan `no_match` membiarkan teks hasil deteksi tetap tampil.

## API dan kuota

- `GET /healthz` memeriksa kesiapan server dan mengembalikan `quotaMode: installation`.
- `POST /v1/installations` menerima JSON `{}` dan menerbitkan token acak. Flutter menyimpan token ini untuk permintaan berikutnya. Traefik membatasi laju penerbitan token per IP dengan burst awal 10 dan pengisian 20 token per jam.
- `POST /v1/autocorrect` menerima JSON `{"text":"SAYAMAKAN"}` dan header `Authorization: Bearer <token instalasi>`. Server memeriksa hash token dan menyimpan kuota di SQLite. Tiap instalasi mendapat maksimal 3 panggilan dalam 60 detik terakhir dan 30 dalam 60 menit terakhir. Jatah bersama default 250 panggilan per hari UTC, dengan reset pukul 07.00 WIB. Saat kuota tercapai, server mengembalikan `429` dan `Retry-After`.

Token instalasi terpisah dari identitas perangkat. Menghapus data aplikasi dapat memicu penerbitan token baru. GPT menerima teks dan instruksi koreksi.

## Deploy dan build Android

Compose memakai jaringan Traefik `coolify` dan resolver TLS `letsencrypt`. Siapkan `AUTOCORRECT_HOST` dan `LLM_SECRET_FILE` di VPS, lalu jalankan `docker compose up --build -d --wait`. File secret perlu bisa dibaca oleh UID 1000 di container. Batas container 256 MiB dan 0,25 vCPU. Default model `gpt-6.2-sol` dan jatah harian bisa diatur melalui `LLM_MODEL` dan `DAILY_LIMIT`.

APK memakai alamat HTTPS VPS bawaan. API key GPT disimpan di VPS.

```powershell
flutter build apk --debug
```

Gunakan `--dart-define=AUTOCORRECT_BASE_URL=https://HOST_BACKEND` hanya jika perlu menguji backend lain.
