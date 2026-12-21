# API Mobile Esamani V2 — Referensi Terbaru

Dokumen ini adalah referensi diagnostik untuk aplikasi mobile. Sumber rute: `routes/api.php`; kontrak detail: `Document/openapi.yaml`. Hasil route list Docker pada 21 Desember 2026 menemukan **16 endpoint** API mobile berikut.

## Konvensi umum

- Base URL: `https://<host>/api/v1` (development: `http://127.0.0.1:8000/api/v1`).
- Request/response: `application/json`.
- Endpoint terlindungi memakai `Authorization: Bearer {access_token}` dan, bila disebutkan, `X-Installation-ID` yang sama dengan saat login.
- Response umum berbentuk `{"message":"...","data":...}`. Validasi berbentuk `{"message":"...","errors":{"field":["..."]}}`.
- Jangan mencatat password, token, PIN, signature, atau network proof ke log.

## Daftar endpoint

| Method | Path | Auth/ability | Request utama | Response sukses |
|---|---|---|---|---|
| POST | `/auth/login` | Publik | `nip`, `password`, `device_name` | `200`, `data` token + user |
| PUT | `/auth/initial-password` | `password-change`, installation ID | `password`, `password_confirmation` | `200`, token baru + user |
| POST | `/auth/logout` | Bearer | - | `200`, `data: null` |
| GET | `/auth/device-status` | `device-status` atau `mobile`, bound device | installation ID | `200`, status device |
| GET | `/auth/me` | `mobile`, active device | installation ID | `200`, identitas user |
| GET | `/attendance-schedules` | `mobile`, active device | installation ID | `200`, server time + schedules |
| GET | `/work-calendar` | `mobile`, active device | `from`, `to` (maks. 366 hari) | `200`, days |
| POST | `/network/challenges` | `mobile`, active device | installation ID | `201`, challenge |
| POST | `/network/challenges/{challenge}/verify` | `mobile`, active device | `signature` + installation ID | `200`, network proof |
| POST | `/attendances` | `mobile`, active device | `type`, `network_proof`, `Idempotency-Key` | `201` baru / `200` replay |
| GET | `/account/attendances` | `mobile`, active device | tanggal, `page`, `per_page` | `200`, paginator |
| PUT | `/account/password` | `mobile`, active device | `current_password`, `password`, confirmation | `200` |
| PUT | `/account/pin` | `mobile` atau `pin-change`, bound device | `pin`, confirmation, credential lama | `200`, status PIN |
| POST | `/auth/pin/unlock` | `mobile`, active device | `pin` | `200`, unlocked |
| POST | `/network/verifiers/pair` | Publik verifier | `pairing_token`, `public_key` | `200`, verifier info |
| POST | `/network/verifiers/{verifier}/heartbeat` | Publik verifier | `timestamp`, `signature` | `200`, heartbeat diterima |

## Bentuk response JSON

### Login dan identitas

```json
{
  "message": "Login berhasil.",
  "data": {
    "token_type": "Bearer",
    "access_token": "{token}",
    "expires_in": 604800,
    "requires_password_change": false,
    "user": {"id": 12, "nip": "1987654321", "name": "Nama Pegawai"}
  }
}
```

`/auth/initial-password` mengembalikan bentuk `data` yang sama dengan token baru. `/auth/me` mengembalikan envelope yang sama; field user mengikuti identitas akun. Logout: `{"message":"Logout berhasil.","data":null}`.

### Device status

```json
{"message":"Status perangkat berhasil diambil.","data":{"status":"pending","device_code":"A1B2C3D4","admin_note":null,"mobile_access_granted":false}}
```

Status yang mungkin: `pending`, `active`, `rejected`, `revoked`.

### Jadwal dan kalender

```json
{"message":"Jadwal presensi berhasil diambil.","data":{"server_time":"2026-12-21T08:00:00+08:00","timezone":"Asia/Makassar","schedules":[{"type":"datang","label":"Datang","opens_at":"06:00:00","on_time_until":"08:00:00","closes_at":"09:00:00","is_active":true,"status":"available","available":true,"punctuality":"on_time","seconds_until_change":3600}]}}
```

```json
{"message":"Kalender kerja berhasil diambil.","data":{"from":"2026-12-01","to":"2026-12-31","timezone":"Asia/Makassar","days":[{"date":"2026-12-21","is_working_day":true,"day_type":"working_day","reasons":[],"holiday":null}]}}
```

### Network challenge, verify, dan verifier

Challenge: `data` berisi `challenge_id`, `challenge_payload`, `local_endpoint`, `expires_at`. Verify: `data` berisi `network_proof` dan metadata masa berlaku sesuai kontrak OpenAPI. Pairing berisi `verifier_id`, `satker:{id,name}`, `local_endpoint`, `heartbeat_endpoint`. Heartbeat mengembalikan envelope sukses tanpa secret.

```json
{"message":"Challenge jaringan berhasil diterbitkan.","data":{"challenge_id":"{uuid}","challenge_payload":"{base64}","local_endpoint":"http://192.168.1.10:8080/api/challenges/respond","expires_at":"2026-12-21T08:01:00+08:00"}}
```

### Presensi dan akun

```json
{"message":"Presensi berhasil disimpan.","data":{"id":120,"type":"datang","work_date":"2026-12-21","recorded_at":"2026-12-21T07:30:00+08:00","punctuality":"on_time","next_type":"keluar_istirahat","replayed":false}}
```

Retry dengan `Idempotency-Key` yang sama mengembalikan `200` dan `replayed:true`. Riwayat memakai bentuk paginator Laravel: `data.data[]`, `current_page`, `per_page`, `total`, `last_page`, dan link pagination; item minimal memuat `work_date`, `type`, `recorded_at`, `status`.

```json
{"message":"PIN berhasil disimpan.","data":{"has_pin":true}}
```

Unlock PIN: `{"message":"PIN benar.","data":{"unlocked":true}}`. Nilai PIN tidak pernah dikembalikan.

## Error JSON dan status

| HTTP | Bentuk/arti |
|---:|---|
| 401 | `{"message":"Unauthenticated."}` atau `code` spesifik seperti `DEVICE_REVOKED` |
| 403 | `message`, dapat memiliki `code` jaringan/presensi |
| 409 | Konflik state, idempotency, atau replay |
| 422 | Validasi: `message` + `errors` per field |
| 426 | HTTPS wajib pada environment production |
| 429 | Rate limit; hormati header `Retry-After` |
| 503 | Verifier/network/attendance tidak tersedia |

Kode domain jaringan/presensi yang perlu ditampilkan secara aman antara lain `NETWORK_VERIFIER_UNAVAILABLE`, `NETWORK_CHALLENGE_EXPIRED`, `NETWORK_CHALLENGE_REPLAYED`, `NETWORK_SIGNATURE_INVALID`, `NETWORK_PROOF_INVALID`, `NETWORK_PROOF_EXPIRED`, `NETWORK_PROOF_REPLAYED`, `ATTENDANCE_NOT_WORKING_DAY`, `ATTENDANCE_OUTSIDE_WINDOW`, `ATTENDANCE_SEQUENCE_INVALID`, `ATTENDANCE_ALREADY_EXISTS`, dan `IDEMPOTENCY_CONFLICT`.

## Hasil pengujian Docker

- `docker compose ps`: service `app`, `mysql`, dan `node` berjalan; MySQL healthy.
- `docker compose exec -T app php artisan route:list --path=api/v1 --json`: berhasil; 16 endpoint di atas terdaftar.
- `docker compose exec -T app php artisan test --compact`: belum lulus. Test boot, tetapi koneksi test mencoba `127.0.0.1:3306` dari dalam container dan gagal (`SQLSTATE[HY000] [2002] Connection refused`, database `esamani_v2_testing`). Konfigurasi test perlu memakai hostname service Compose (`mysql`) atau database testing yang tersedia di container sebelum hasil test dapat dianggap valid.

