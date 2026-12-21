# Laporan Audit dan Pengujian API Mobile Esamani V2

Tanggal audit: 21 Desember 2026  
Sumber audit: source code terbaru, route Laravel di Docker, controller, request validation, middleware, service token, dan feature test.

## Ringkasan hasil

Masalah `403 Invalid ability provided` paling mungkin terjadi karena aplikasi Flutter memakai token terbatas sebelum proses upgrade melalui `/auth/device-status` selesai, atau masih memakai token lama setelah token dicabut/dirotasi.

Terdapat satu inkonsistensi backend: response login dapat melaporkan `device.mobile_access_granted: true` ketika token sebenarnya belum memiliki ability `mobile` pada kondisi `must_change_pin`.

## Route API aktual

Semua route didefinisikan di `routes/api.php` dalam prefix `v1`. Prefix Laravel `/api` menghasilkan URL berikut:

| Method | Endpoint | Middleware | Ability |
|---|---|---|---|
| POST | `/api/v1/auth/login` | `api`, `throttle:mobile-login` | Publik |
| GET | `/api/v1/auth/device-status` | `auth:sanctum`, `ability:device-status,mobile`, `device.bound:bound` | `device-status` atau `mobile` |
| GET | `/api/v1/auth/me` | `auth:sanctum`, `abilities:mobile`, `device.active` | `mobile` |
| GET | `/api/v1/attendance-schedules` | `auth:sanctum`, `abilities:mobile`, `device.active` | `mobile` |
| GET | `/api/v1/work-calendar` | `auth:sanctum`, `abilities:mobile`, `device.active` | `mobile` |
| PUT | `/api/v1/auth/initial-password` | `auth:sanctum`, `abilities:password-change`, `device.bound:bound` | `password-change` |
| PUT | `/api/v1/account/pin` | `auth:sanctum`, `ability:mobile,pin-change`, `device.bound:bound` | `mobile` atau `pin-change` |
| PUT | `/api/v1/account/password` | `auth:sanctum`, `abilities:mobile`, `device.active` | `mobile` |

Token `mobile` boleh memanggil `/auth/device-status`. Token `device-status` tidak boleh memanggil `/auth/me`, jadwal presensi, atau kalender kerja.

## Matriks ability token

| Kondisi | Ability |
|---|---|
| Device pending, password awal belum diganti | `password-change`, `device-status` |
| Device pending, password sudah diganti | `device-status` |
| Device active, password awal belum diganti | `password-change` |
| Device active, password sudah diganti | `mobile` |
| Login dengan PIN saat `must_change_pin` | `pin-change`, `device-status` |
| Device active setelah PIN selesai | `mobile` |

Token dibuat di `DeviceAuthenticationService::issueToken()`. Ability dihitung oleh `abilities()` berdasarkan status device dan flag user.

## Proses upgrade token

Approval admin mengubah status device menjadi `active`, tetapi tidak langsung mengubah ability token yang sedang dipakai Flutter.

Upgrade token terjadi ketika Flutter memanggil:

```http
GET /api/v1/auth/device-status
```

Controller kemudian menyimpan ability baru pada personal access token. Setelah itu request berikutnya dapat memakai token tersebut sebagai token `mobile`.

Saat admin menyetujui device baru, device lama direvoke dan token device lama dihapus. Token lama kemudian tidak boleh dipakai lagi.

## Response JSON aktual

### Login pending

```json
{
  "message": "Login berhasil.",
  "data": {
    "token_type": "Bearer",
    "access_token": "1|token",
    "expires_in": 604800,
    "requires_password_change": true,
    "requires_pin_change": false,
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

### Device status sebelum approval

```json
{
  "message": "Status perangkat berhasil diambil.",
  "data": {
    "status": "pending",
    "device_code": "A1B2C3D4",
    "admin_note": null,
    "mobile_access_granted": false
  }
}
```

### Device status setelah approval

```json
{
  "message": "Status perangkat berhasil diambil.",
  "data": {
    "status": "active",
    "device_code": "A1B2C3D4",
    "admin_note": "Disetujui admin",
    "mobile_access_granted": true
  }
}
```

### `/auth/me`

```json
{
  "message": "Sesi aktif.",
  "data": {
    "user": {
      "id": 12,
      "nip": "1987654321",
      "name": "Nama Pegawai",
      "has_pin": true
    }
  }
}
```

### `/attendance-schedules`

```json
{
  "message": "Jadwal presensi berhasil diambil.",
  "data": {
    "server_time": "2026-12-21T08:00:00+08:00",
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
        "seconds_until_change": 3600
      }
    ]
  }
}
```

## Validasi login

Field login yang wajib:

- `nip`
- `installation_id`
- `device_name`
- `platform` dengan nilai saat ini hanya `android`
- salah satu dari `password` atau `pin`

`pin` harus 6 digit. `X-Installation-ID` bukan pengganti `installation_id` pada login; header tersebut digunakan pada endpoint terlindungi untuk memvalidasi binding device.

Contoh payload:

```json
{
  "nip": "1987654321",
  "password": "Valid@Password2026",
  "installation_id": "android-installation-123456",
  "device_name": "Samsung A55",
  "platform": "android"
}
```

## Endpoint password dan PIN

### Password awal

```http
PUT /api/v1/auth/initial-password
```

Ability: `password-change`

```json
{
  "password": "Replacement@Password2026",
  "password_confirmation": "Replacement@Password2026"
}
```

Endpoint ini mencabut token lama dan mengembalikan token baru. Flutter wajib menyimpan `data.access_token` yang baru.

### PIN aplikasi

```http
PUT /api/v1/account/pin
```

Ability: `mobile` atau `pin-change`.

```json
{
  "current_password": "Current@Password2026",
  "pin": "246810",
  "pin_confirmation": "246810"
}
```

Endpoint ini juga merotasi token. Token baru harus menggantikan token lama di secure storage.

### Password akun

```http
PUT /api/v1/account/password
```

Ability: `mobile`.

```json
{
  "current_password": "Current@Password2026",
  "password": "Replacement@Password2026",
  "password_confirmation": "Replacement@Password2026"
}
```

Response sukses:

```json
{
  "message": "Password berhasil diubah. Token perangkat lain telah dicabut.",
  "data": null
}
```

## Diagnosis `403 Invalid ability provided`

Penyebab yang paling mungkin:

1. Flutter memanggil jadwal atau kalender dengan token `device-status`.
2. Flutter belum memanggil `/auth/device-status` setelah approval admin.
3. Flutter masih memakai token lama setelah `/auth/initial-password`.
4. Flutter masih memakai token lama setelah `/account/pin`.
5. Device active tetapi token yang tersimpan dibuat sebelum approval dan belum di-upgrade.
6. Flutter mempercayai `device.mobile_access_granted` tanpa memverifikasi `/auth/me`.

Ada bug backend pada response login:

```php
'mobile_access_granted' => $device->isActive() && ! $requiresPasswordChange
```

Pemeriksaan tersebut tidak memeriksa ability token aktual. Pada kondisi `must_change_pin`, response dapat menyatakan mobile access tersedia, sementara token hanya memiliki `pin-change` dan `device-status`.

Perbaikannya:

```php
'mobile_access_granted' =>
    $device->isActive()
    && ! $requiresPasswordChange
    && $token->accessToken->can('mobile')
```

## Urutan request Flutter yang benar

```text
POST /auth/login
  -> simpan token response
  -> jika password awal wajib, PUT /auth/initial-password
  -> simpan token baru
  -> poll GET /auth/device-status
  -> jika pending, tetap di halaman menunggu approval
  -> jika active, panggil GET /auth/me
  -> jika /auth/me sukses, panggil jadwal dan kalender
```

Setiap response yang memiliki `data.access_token` wajib menggantikan token lama.

## cURL diagnostik

```bash
BASE="https://domain-esamani.example"
INSTALLATION_ID="android-installation-123456"

curl -X POST "$BASE/api/v1/auth/login" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -d '{"nip":"1987654321","password":"Valid@Password2026","installation_id":"android-installation-123456","device_name":"Samsung A55","platform":"android"}'

curl "$BASE/api/v1/auth/device-status" \
  -H "Accept: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -H "X-Installation-ID: $INSTALLATION_ID"

curl "$BASE/api/v1/auth/me" \
  -H "Accept: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -H "X-Installation-ID: $INSTALLATION_ID"

curl "$BASE/api/v1/attendance-schedules" \
  -H "Accept: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -H "X-Installation-ID: $INSTALLATION_ID"

curl "$BASE/api/v1/work-calendar?from=2026-12-01&to=2026-12-31" \
  -H "Accept: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -H "X-Installation-ID: $INSTALLATION_ID"

curl -X POST "$BASE/api/v1/auth/logout" \
  -H "Accept: application/json" \
  -H "Authorization: Bearer $TOKEN"
```

## Status pengujian Docker

- `docker compose ps`: service `app`, `mysql`, dan `node` berjalan; MySQL reported healthy.
- `docker compose exec -T app php artisan route:list --path=api/v1 --json`: berhasil dan menemukan 16 route API mobile.
- `docker compose exec -T app php artisan test --compact`: belum menghasilkan test pass yang valid. Test mencoba database `esamani_v2_testing` melalui `127.0.0.1:3306` dari dalam container dan gagal dengan `SQLSTATE[HY000] [2002] Connection refused`.
- Konfigurasi test perlu memakai hostname service Compose `mysql` dan database testing yang tersedia sebelum hasil feature test dapat dianggap valid.

## Kesimpulan

Kontrak route dan middleware backend secara umum sudah benar. Masalah operasional terjadi karena state token terbatas dan token mobile tidak dibedakan dengan jelas oleh flow Flutter. Backend perlu memperbaiki nilai `mobile_access_granted` agar mencerminkan ability aktual, sedangkan Flutter wajib melakukan polling device status dan selalu mengganti token setelah rotasi.

