# Catatan API Mobile Esamani V2

Dokumen ini menjelaskan kontrak autentikasi API yang disediakan oleh aplikasi web Esamani V2 untuk aplikasi Android/Flutter. Spesifikasi formal tersedia pada [`Document/openapi.yaml`](openapi.yaml).

## Informasi umum

- Base path: `/api/v1`
- Format data: JSON
- Autentikasi: Bearer token Laravel Sanctum
- Transport production: HTTPS wajib
- Registrasi mandiri: tidak tersedia
- Login menggunakan `nip` dan `password`

Contoh base URL development:

```text
http://127.0.0.1:8000/api/v1
```

Contoh base URL production:

```text
https://domain-esamani.example/api/v1
```

Semua request JSON sebaiknya mengirim header berikut:

```http
Accept: application/json
Content-Type: application/json
```

Endpoint terautentikasi juga wajib mengirim:

```http
Authorization: Bearer {access_token}
```

## Alur autentikasi

1. Pengguna login menggunakan NIP dan password.
2. Jika pengguna masih memakai password awal, API mengembalikan token terbatas dengan `requires_password_change: true`.
3. Login dari installation ID baru membuat permintaan persetujuan perangkat berstatus `pending`.
4. Token terbatas dapat digunakan untuk mengganti password awal dan/atau memeriksa status perangkat.
5. Setelah password berhasil diganti, semua token dan sesi lama dicabut. Token pengganti tetap terbatas bila perangkat belum disetujui.
6. Setelah Admin menyetujui perangkat, pemeriksaan status mengaktifkan ability `mobile` pada token perangkat tersebut.
7. Token normal digunakan untuk endpoint mobile berikutnya dan wajib disertai header `X-Installation-ID`.
8. Logout mencabut token yang sedang digunakan.

Token terbatas mempunyai ability `password-change` dan/atau `device-status`, sedangkan token normal mempunyai ability `mobile`. Token Sanctum terikat pada record perangkat; installation identifier mentah tidak disimpan dalam database atau audit log.

## 1. Login

```http
POST /api/v1/auth/login
```

Endpoint ini tidak membutuhkan Bearer token.

### Request

| Field | Tipe | Wajib | Keterangan |
|---|---|---:|---|
| `nip` | string | Ya | Maksimal 32 karakter. Spasi di awal dan akhir akan dihapus. |
| `password` | string | Ya | Password pengguna. |
| `installation_id` | string | Ya | ID acak instalasi dari secure storage, 16–255 karakter. |
| `device_name` | string | Ya | Nama perangkat/instalasi, maksimal 100 karakter. |
| `platform` | string | Ya | Saat ini hanya menerima `android`. |

```json
{
  "nip": "1987654321",
  "password": "StrongPassword@2026",
  "installation_id": "4f02b4aa-8a9f-4a54-a83e-3ea9d2bb41ac",
  "device_name": "Samsung SM-A556E",
  "platform": "android"
}
```

Contoh cURL:

```bash
curl -X POST "http://127.0.0.1:8000/api/v1/auth/login" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -d '{"nip":"1987654321","password":"StrongPassword@2026","installation_id":"4f02b4aa-8a9f-4a54-a83e-3ea9d2bb41ac","device_name":"Samsung SM-A556E","platform":"android"}'
```

### Login normal berhasil

Status: `200 OK`

```json
{
  "message": "Login berhasil.",
  "data": {
    "token_type": "Bearer",
    "access_token": "1|plain-text-token",
    "expires_in": 604800,
    "requires_password_change": false,
    "device": {
      "status": "pending",
      "code": "A1B2C3D4",
      "mobile_access_granted": false
    },
    "user": {
      "id": 12,
      "nip": "1987654321",
      "name": "Nama Pegawai"
    }
  }
}
```

### Login dengan password awal berhasil

Status: `200 OK`

```json
{
  "message": "Login berhasil.",
  "data": {
    "token_type": "Bearer",
    "access_token": "2|limited-token",
    "expires_in": 604800,
    "requires_password_change": true,
    "user": {
      "id": 12,
      "nip": "1987654321",
      "name": "Nama Pegawai"
    }
  }
}
```

Aplikasi Flutter harus mengarahkan pengguna ke halaman pergantian password ketika `requires_password_change` bernilai `true`. Bila `device.status` masih `pending`, tampilkan halaman menunggu persetujuan dan periksa endpoint status secara berkala dengan interval yang wajar.

### Kredensial salah atau akun nonaktif

Status: `401 Unauthorized`

```json
{
  "message": "NIP atau password tidak valid.",
  "errors": null
}
```

Respons dibuat sama untuk kondisi berikut agar keberadaan NIP tidak dapat ditebak:

- NIP tidak terdaftar;
- password salah;
- akun tidak aktif.

Percobaan login dibatasi. Ketika batas terlampaui, API mengembalikan `429 Too Many Requests`. Aplikasi sebaiknya membaca header `Retry-After` sebelum mencoba kembali.

## 2. Mengganti password awal

```http
PUT /api/v1/auth/initial-password
```

Endpoint ini membutuhkan token terbatas dengan ability `password-change`.

### Request

| Field | Tipe | Wajib | Keterangan |
|---|---|---:|---|
| `password` | string | Ya | Minimal 12 karakter, mengandung huruf besar, huruf kecil, angka, dan simbol. |
| `password_confirmation` | string | Ya | Harus sama dengan `password`. |

Password baru harus berbeda dari password awal.

```json
{
  "password": "Replacement@Password2026",
  "password_confirmation": "Replacement@Password2026"
}
```

Contoh cURL:

```bash
curl -X PUT "http://127.0.0.1:8000/api/v1/auth/initial-password" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer 2|limited-token" \
  -H "X-Installation-ID: 4f02b4aa-8a9f-4a54-a83e-3ea9d2bb41ac" \
  -d '{"password":"Replacement@Password2026","password_confirmation":"Replacement@Password2026"}'
```

### Berhasil

Status: `200 OK`

```json
{
  "message": "Password berhasil diubah.",
  "data": {
    "token_type": "Bearer",
    "access_token": "3|new-normal-token",
    "expires_in": 604800,
    "requires_password_change": false,
    "user": {
      "id": 12,
      "nip": "1987654321",
      "name": "Nama Pegawai"
    }
  }
}
```

Token terbatas sebelumnya sudah tidak berlaku. Aplikasi harus mengganti token yang tersimpan dengan `access_token` baru dari respons ini.

Jika perangkat masih pending, token baru hanya mempunyai ability `device-status`, bukan `mobile`.

### Kemungkinan kegagalan

- `401 Unauthorized`: token tidak ada, tidak valid, kedaluwarsa, atau sudah dicabut.
- `403 Forbidden`: token tidak mempunyai ability `password-change`.
- `409 Conflict`: password awal sudah pernah diganti.
- `422 Unprocessable Content`: password lemah, konfirmasi tidak sama, atau password baru sama dengan password awal.

Contoh validasi gagal:

```json
{
  "message": "The password field must be at least 12 characters.",
  "errors": {
    "password": [
      "The password field must be at least 12 characters."
    ]
  }
}
```

## 3. Logout

```http
POST /api/v1/auth/logout
```

Endpoint ini membutuhkan Bearer token. Logout hanya mencabut token yang sedang dipakai; token lain tetap aktif kecuali terjadi pergantian atau reset password.

Contoh cURL:

```bash
curl -X POST "http://127.0.0.1:8000/api/v1/auth/logout" \
  -H "Accept: application/json" \
  -H "Authorization: Bearer 3|new-normal-token"
```

### Berhasil

Status: `200 OK`

```json
{
  "message": "Logout berhasil.",
  "data": null
}
```

Setelah respons berhasil, aplikasi harus menghapus token dari secure storage. Pemakaian kembali token tersebut akan ditolak.

## 4. Memeriksa status perangkat

```http
GET /api/v1/auth/device-status
```

Gunakan Bearer token pending dan header installation ID yang sama dengan saat login:

```http
Authorization: Bearer {access_token}
X-Installation-ID: 4f02b4aa-8a9f-4a54-a83e-3ea9d2bb41ac
```

```json
{
  "message": "Status perangkat berhasil diambil.",
  "data": {
    "status": "active",
    "device_code": "A1B2C3D4",
    "admin_note": "Perangkat dinas baru",
    "mobile_access_granted": true
  }
}
```

Nilai aktual status perangkat adalah `pending`, `active`, `rejected`, atau `revoked`. Ketika status menjadi `active` dan password awal sudah diganti, token yang sama ditingkatkan menjadi token `mobile`. Setelah itu endpoint status tidak perlu dipanggil lagi.

## 5. Memeriksa sesi mobile

```http
GET /api/v1/auth/me
```

Endpoint ini hanya dapat diakses token `mobile` dari perangkat aktif. Sertakan `Authorization` dan `X-Installation-ID`. Endpoint dapat digunakan aplikasi untuk memvalidasi sesi dan memperoleh identitas dasar pengguna.

## 6. Mengambil jadwal presensi

```http
GET /api/v1/attendance-schedules
```

Endpoint membutuhkan token `mobile` dari perangkat aktif serta header `X-Installation-ID`. Waktu pada respons berasal dari server, bukan jam perangkat.

```json
{
  "message": "Jadwal presensi berhasil diambil.",
  "data": {
    "server_time": "2026-07-31T08:00:00+08:00",
    "timezone": "Asia/Makassar",
    "schedules": [
      {
        "type": "datang",
        "label": "Datang",
        "opens_at": "06:00:00",
        "on_time_until": "08:00:00",
        "closes_at": "09:00:00",
        "is_active": true,
        "status": "available",
        "available": true,
        "punctuality": "on_time",
        "seconds_until_change": 3601
      }
    ]
  }
}
```

Arti status:

- `upcoming`: jendela belum dibuka;
- `available`: presensi dapat dilakukan;
- `closed`: jendela sudah ditutup;
- `disabled`: jenis presensi dinonaktifkan Admin.

Saat `status` bernilai `available`, `punctuality` berisi `on_time` atau `late`. Detik tepat pada `opens_at`, `on_time_until`, dan `closes_at` bersifat inklusif. `seconds_until_change` menunjukkan jumlah detik menuju perubahan status berikutnya dan dapat bernilai `null`.

## 7. Mengambil kalender kerja

```http
GET /api/v1/work-calendar?from=2026-07-01&to=2026-07-31
```

Endpoint membutuhkan token `mobile`, perangkat aktif, dan `X-Installation-ID`. Rentang wajib diisi dan maksimal 366 hari.

```json
{
  "message": "Kalender kerja berhasil diambil.",
  "data": {
    "from": "2026-07-01",
    "to": "2026-07-31",
    "timezone": "Asia/Makassar",
    "days": [
      {
        "date": "2026-07-31",
        "is_working_day": false,
        "day_type": "holiday",
        "reasons": ["holiday"],
        "holiday": {"id": 1, "name": "Hari Libur", "notes": null}
      }
    ]
  }
}
```

Sabtu dan Minggu otomatis menghasilkan alasan `weekend` tanpa entri database. Bila hari libur jatuh pada akhir pekan, `reasons` memuat `weekend` dan `holiday`, sementara `day_type` menggunakan `holiday` sebagai klasifikasi utama.

## 8. Memvalidasi jaringan kantor

Alur ini wajib dijalankan sebelum mengirim presensi:

1. Aplikasi meminta challenge melalui `POST /api/v1/network/challenges` dengan Bearer token dan `X-Installation-ID`.
2. API cloud mengembalikan `challenge_id`, `challenge_payload`, `local_endpoint`, dan `expires_at`.
3. Aplikasi mengirim `challenge_payload` tanpa modifikasi ke `local_endpoint`. Cloud memilih alamat IP privat verifier aktif berdasarkan satker akun pengguna; aplikasi harus terhubung ke Wi-Fi/LAN satker tersebut.
4. Aplikasi `esamani-verif` mengembalikan signature Ed25519 Base64.
5. Kirim `signature` ke `POST /api/v1/network/challenges/{challenge_id}/verify`.
6. Simpan `network_proof` hanya di memori dan langsung gunakan untuk request presensi. Proof berumur pendek dan hanya dapat dipakai satu kali.

Contoh penerbitan challenge:

```http
POST /api/v1/network/challenges
Authorization: Bearer {access_token}
X-Installation-ID: {installation_id}
```

```json
{
  "message": "Challenge jaringan berhasil diterbitkan.",
  "data": {
    "challenge_id": "0198f26c-4e33-73db-bfb2-d6bba2607993",
    "challenge_payload": "ZXNhbWFuaS1uZXR3b3JrLXYxfC4uLg==",
    "local_endpoint": "http://192.168.1.10:8080/api/challenges/respond",
    "expires_at": "2026-07-31T08:01:00+08:00"
  }
}
```

Request ke `esamani-verif`:

```json
{"challenge_payload":"ZXNhbWFuaS1uZXR3b3JrLXYxfC4uLg=="}
```

Verifikasi respons:

```http
POST /api/v1/network/challenges/{challenge_id}/verify
Authorization: Bearer {access_token}
X-Installation-ID: {installation_id}
```

```json
{"signature":"signature-ed25519-base64"}
```

Kode kegagalan jaringan meliputi `NETWORK_VERIFIER_UNAVAILABLE`, `NETWORK_VERIFIER_REVOKED`, `NETWORK_CHALLENGE_EXPIRED`, `NETWORK_CHALLENGE_REPLAYED`, `NETWORK_CHALLENGE_DEVICE_MISMATCH`, `NETWORK_SIGNATURE_INVALID`, `NETWORK_PROOF_INVALID`, `NETWORK_PROOF_EXPIRED`, dan `NETWORK_PROOF_REPLAYED`. Challenge dan proof dari verifier satker lain ditolak oleh cloud. Saat IP lokal tidak terjangkau atau timeout, aplikasi menampilkan pesan aman serta tombol **Coba Lagi**. Ping hanya boleh dipakai sebagai diagnostik dan tidak menghasilkan network proof.

## 9. Mengirim presensi

```http
POST /api/v1/attendances
Authorization: Bearer {access_token}
X-Installation-ID: {installation_id}
Idempotency-Key: {uuid-atau-key-unik-request}
Content-Type: application/json
```

Field JSON:

| Field | Wajib | Keterangan |
|---|---:|---|
| `type` | Ya | `datang`, `keluar_istirahat`, `kembali_istirahat`, atau `pulang`. |
| `network_proof` | Ya | Proof sekali pakai dari verifikasi jaringan. |
| `device_time` | Tidak | Waktu perangkat untuk diagnostik; waktu resmi tetap dari server. |

Contoh body JSON:

```json
{
  "type": "datang",
  "network_proof": "{proof-dari-endpoint-verifikasi}",
  "device_time": "2026-08-04T07:29:58+08:00"
}
```

Urutan wajib adalah `datang` → `keluar_istirahat` → `kembali_istirahat` → `pulang`. Request hanya diterima pada hari kerja dan jendela jadwal jenis tersebut.

Contoh respons baru (`201`):

```json
{
  "message": "Presensi berhasil disimpan.",
  "data": {
    "id": 120,
    "type": "datang",
    "work_date": "2026-08-04",
    "recorded_at": "2026-08-04T07:30:00+08:00",
    "punctuality": "on_time",
    "next_type": "keluar_istirahat",
    "replayed": false
  }
}
```

Saat koneksi terputus setelah request, ulangi request menggunakan `Idempotency-Key` dan payload yang sama. Server mengembalikan record sebelumnya dengan status `200` dan `replayed: true`. Jangan menggunakan key yang sama untuk payload berbeda. Field `photo` tidak diterima.

Kode kegagalan utama: `ATTENDANCE_NOT_WORKING_DAY`, `ATTENDANCE_TYPE_DISABLED`, `ATTENDANCE_OUTSIDE_WINDOW`, `ATTENDANCE_SEQUENCE_INVALID`, `ATTENDANCE_ALREADY_EXISTS`, `IDEMPOTENCY_CONFLICT`, `NETWORK_PROOF_INVALID`, `NETWORK_PROOF_EXPIRED`, dan `NETWORK_PROOF_REPLAYED`.

## 10. Akun, riwayat, password, dan PIN

Semua endpoint berikut membutuhkan Bearer token `mobile`, perangkat aktif, dan header `X-Installation-ID` yang sama dengan saat login.

| Method | Endpoint | Kegunaan |
|---|---|---|
| `GET` | `/api/v1/account/attendances` | Riwayat milik pengguna dengan `start_date`, `end_date`, `page`, dan `per_page` (maksimal 100). |
| `PUT` | `/api/v1/account/password` | Mengganti password setelah memverifikasi `current_password`. |
| `PUT` | `/api/v1/account/pin` | Membuat atau mengganti PIN enam digit. |
| `POST` | `/api/v1/auth/pin/unlock` | Memverifikasi PIN untuk membuka sesi aplikasi pada perangkat aktif. |

Riwayat hanya mengembalikan presensi pengguna token. Setiap item memuat `work_date`, `type`, `recorded_at` (waktu server), dan `status`.

Pembuatan PIN pertama membutuhkan `current_password`. Untuk mengganti PIN, kirim `current_pin` atau `current_password`, lalu `pin` dan `pin_confirmation`. Nilai PIN tidak pernah dikembalikan API. Secara default, lima kegagalan verifikasi mengunci PIN selama 15 menit; rate limit endpoint tetap berlaku terpisah.

Perubahan password mencabut token perangkat lain dan semua sesi web pengguna, tetapi mempertahankan token perangkat yang digunakan saat ini.

## Ringkasan status HTTP

| Status | Arti |
|---:|---|
| `200` | Request berhasil. |
| `401` | Kredensial atau token tidak valid. |
| `403` | Token tidak mempunyai ability yang diperlukan. |
| `409` | Kondisi akun bertentangan dengan operasi yang diminta. |
| `422` | Payload atau nilai field tidak valid. |
| `426` | Production diakses tanpa HTTPS. |
| `429` | Batas percobaan login terlampaui. |

## Masa berlaku dan penyimpanan token

Masa berlaku default token adalah 10.080 menit atau tujuh hari. Nilai respons `expires_in` dinyatakan dalam detik dan harus menjadi acuan aplikasi.

Token harus disimpan menggunakan secure storage Android. Token tidak boleh dicatat ke log, analytics, crash report, atau disimpan sebagai teks biasa. Aplikasi harus kembali ke halaman login ketika menerima `401` dari endpoint yang membutuhkan autentikasi.

## Konfigurasi backend

Konfigurasi berikut dapat ditambahkan ke `.env` backend:

```dotenv
ESAMANI_MOBILE_LOGIN_ATTEMPTS_PER_MINUTE=5
ESAMANI_MOBILE_TOKEN_EXPIRATION_MINUTES=10080
ESAMANI_PIN_MAX_ATTEMPTS=5
ESAMANI_PIN_LOCKOUT_MINUTES=15
ESAMANI_PIN_RATE_LIMIT_PER_MINUTE=10
```

Setelah mengubah konfigurasi pada environment yang menggunakan configuration cache, jalankan:

```bash
php artisan config:clear
```

## Catatan keamanan

- Seluruh endpoint production wajib diakses melalui HTTPS.
- API tidak menyediakan registrasi pengguna.
- Nilai password dan token tidak dimasukkan ke audit log.
- Audit log login gagal hanya menyimpan fingerprint NIP, bukan NIP mentah.
- Reset password oleh admin, pergantian password awal melalui web, dan pergantian password awal melalui API mencabut semua token API pengguna.
- Menyetujui perangkat baru mencabut perangkat aktif serta seluruh token perangkat lama.
- Setiap endpoint data mobile terlindungi harus memvalidasi ability `mobile`, status perangkat, dan header `X-Installation-ID` melalui middleware backend.
