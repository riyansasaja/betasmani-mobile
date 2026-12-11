# PRD — Aplikasi Mobile Esamani (Presensi + Validasi Jaringan Kantor)

| | |
|---|---|
| **Produk** | Aplikasi Android Esamani (Flutter) untuk pegawai di jaringan kantor satker |
| **Status** | Draft untuk review — v0.1 |
| **Tanggal** | 2026-10-26 |
| **Repositori** | Repo aplikasi mobile (baru). Dokumen ini berada di `esamani-verif/Document/PRD-Esamani-Mobile.md` dan dapat disalin ke repo mobile. |
| **Produk terkait** | Esamani V2 Cloud (API), Esamani Verif (verifier LAN) |

---

## 1. Executive Summary

### Problem Statement

Presensi pegawai Esamani harus terbukti dilakukan **di dalam jaringan kantor satker**, bukan di mana saja. Hari ini bukti itu dibuat dari cloud yang menerbitkan challenge dan memverifikasi signature Ed25519 dari verifier LAN. Aplikasi mobile yang ada belum ada, sehingga alur ini belum pernah dipakai di lapangan, dan risiko utama saat rollout adalah **presensi tercatat tanpa bukti jaringan yang sah** atau sebaliknya **pegawai sah tidak bisa presensi karena salah mendiagnosis jaringan**.

### Proposed Solution

Bangun aplikasi Android baru (Flutter) yang: memvalidasi konektivitas ke verifier LAN satker melalui alur challenge → signature → `network_proof` yang sekali pakai, lalu mengirim presensi (jenis presensi + `network_proof`) ke Esamani V2 Cloud. **Validasi keberadaan di kantor cukup dibuktikan dengan koneksi ke verifier satker, sehingga aplikasi tidak mengambil foto sama sekali.** Aplikasi memblokir presensi dengan pesan yang dapat ditindaklanjuti ketika verifier tidak terjangkau - alur MVP yang jelas, bukan pesan error mentah.

### Success Criteria

| # | KPI | Target |
|---|---|---|
| 1 | Keberhasilan validasi jaringan di dalam LAN kantor | **100%** challenge terverifikasi pada pilot (target: ≥ 20 satker × ≥ 10 percobaan) |
| 2 | P95 alur presensi penuh (klik → tersimpan di server) di Wi-Fi kantor | **≤ 4 detik**, termasuk pembuktian jaringan tiga langkah |
| 3 | Presensi lintas satker | **100%** ditolak cloud; **0** presensi tercatat dari perangkat di Wi-Fi satker lain |
| 4 | Presensi tanpa `network_proof` valid | **0** tercatat (dijamin kontrak cloud, diverifikasi pada test integrasi) |
| 5 | Kegagalan yang tampil ke pengguna | **100%** menampilkan pesan yang dapat ditindaklanjuti; **0** menampilkan kode error mentah ke layar |
| 6 | Stabilitas | Crash-free sessions **≥ 99,5%** selama periode pilot 5 hari kerja |
| 7 | Waktu siap | Dari masuk aplikasi ke layar "siap presensi" **≤ 3 detik** pada perangkat kelas bawah yang dipakai |

---

## 2. User Experience & Functionality

### User Personas

| Persona | Kebutuhan | Konteks |
|---|---|---|
| **Pegawai lapangan** (PNS/PPP di satker) | Presensi cepat dengan satu ketukan, tanpa langkah teknis, pesan jelas saat gagal | Berdiri di ruang kerja, Wi-Fi kantor, satu tangan memegang ponsel |
| **Pegawai baru / device baru** | Login pertama tanpa hambatan | Terpaksa ganti password awal, device harus aktif |
| **Administrator satker** | Memastikan device tercatat dan dapat dipakai | Hanya perlu melihat daftar device; **di luar cakupan MVP ini** |
| **Tim TI** | Mendiagnosis masalah jaringan dari laporan pengguna | Membaca kode error dari log aplikasi (bukan dari layar pengguna) |

### User Stories

**US-01 — Validasi jaringan kantor**
> Sebagai pegawai, saya ingin aplikasi memastikan saya berada di jaringan kantor satker sebelum mengirim presensi, sehingga presensi saya tercatat sah dan tidak ditolak cloud.

**Acceptance criteria**
- Aplikasi meminta challenge ke cloud `POST /api/v1/network/challenges` dengan `Authorization: Bearer` dan header `X-Installation-ID`; respons `201` memberi `challenge_id`, `challenge_payload`, `local_endpoint`, `expires_at`.
- `challenge_payload` dikirim **tanpa modifikasi byte** ke `local_endpoint` (`POST /api/challenges/respond`, body JSON persis `{"challenge_payload":"<base64>"}`).
- Signature dari verifier (`data.signature`) dikirim ke `POST /api/v1/network/challenges/{challenge_id}/verify`; respons `200` memberi `network_proof` (tepat **43 karakter**) dan `expires_at`.
- `network_proof` **hanya disimpan di memori**, tidak pernah ditulis ke disk, log, analytics, atau clipboard.
- Kesalahan pada tiap langkah dipetakan ke pesan spesifik (lihat tabel di §4.4).
- Total waktu validasi (3 langkah) **≤ 4 detik** pada Wi-Fi kantor normal.

**US-02 — Mengirim presensi**
> Sebagai pegawai, saya ingin mengirim presensi dengan bukti jaringan dalam satu alur, sehingga presensi saya tercatat dan saya mendapat konfirmasi bahwa saya tepat waktu.

**Acceptance criteria**
- Presensi dikirim `POST /api/v1/attendances` sebagai `multipart/form-data` dengan field `type`, `network_proof` (43 karakter), `device_time` opsional; header `Idempotency-Key` wajib (≤ 64 karakter, pola `^[A-Za-z0-9._:-]+$`).
- **Tidak ada pengambilan foto.** Validasi keberadaan di kantor dibuktikan dengan `network_proof` hasil koneksi ke verifier satker, sehingga aplikasi tidak meminta izin kamera dan tidak mengirim berkas gambar. Field `photo` bersifat opsional pada kontrak (versi 1.2.0) dan tidak dikirim.
- `type` hanya salah satu dari `datang`, `keluar_istirahat`, `kembali_istirahat`, `pulang`; urutan wajib `datang` → `keluar_istirahat` → `kembali_istirahat` → `pulang`.
- Respons `201` menampilkan konfirmasi berisi waktu server (`recorded_at`) dan ketepatan (`punctuality`: `on_time`/`late`) — **waktu server yang ditampilkan, bukan jam perangkat**.
- Respons `200` dengan `replayed: true` ditampilkan sebagai "presensi sudah tercatat sebelumnya" (bukan error).
- Retry memakai `Idempotency-Key` yang sama; key yang sama tidak boleh dipakai untuk payload berbeda.

**US-03 — Perilaku saat di luar jaringan kantor**
> Sebagai pegawai, saya ingin diberi tahu dengan jelas bahwa presensi tidak bisa dikirim karena saya di luar kantor, agar saya tidak menunggu terlalu lama.

**Acceptance criteria**
- Presensi **diblokir** (tidak ada request presensi yang dikirim) bila validasi jaringan gagal.
- Pesan menyebutkan penyebab spesifik: "verifier kantor tidak terjangkau", "Anda berada di Wi-Fi satker lain", atau "koneksi internet bermasalah" — bukan "gagal".
- Aplikasi tetap dapat menyimpan draft lokal (jenis presensi) **di memori saja** agar dapat diulang setelah kembali ke kantor tanpa memilih ulang.
- Tidak ada tombol bypass di build production.

**US-04 — Autentikasi dan sesi perangkat**
> Sebagai pegawai, saya ingin login sekali dan tetap terhubung, sehingga tidak perlu mengetik kredensial setiap presensi.

**Acceptance criteria**
- Login `POST /api/v1/auth/login` dengan `nip`, `password`, `installation_id` (16–255 karakter, acak, dari secure storage), `device_name`, `platform: "android"`.
- Token akses disimpan di **secure storage** (Android Keystore), bukan di shared preferences; `installation_id` dibuat sekali per instalasi dan tidak berubah saat logout.
- Semua request memakai header `X-Installation-ID` yang sama dengan saat login.
- Token kedaluwarsa (`401`) → satu kali percobaan refresh; bila gagal, kembali ke layar login dengan pesan.
- Sesi lokal untuk presensi: aplikasi menyimpan `installation_id` dan token saja, **tidak** menyimpan NIP/password.

**US-05 — Status dan diagnose**
> Sebagai pegawai, saya ingin melihat apakah aplikasi siap dipakai sebelum menekan tombol presensi.

**Acceptance criteria**
- Layar utama menampilkan status "terhubung ke jaringan kantor" / "belum dapat dipastikan" beserta timestamp pemeriksaan terakhir.
- Status di-refresh otomatis saat kembali aktif dari background dan saat pindah jaringan (connectivity listener).
- Tombol "periksa lagi" melakukan validasi ulang.

### Non-Goals (MVP ini)

- **Pengambilan foto.** Validasi keberadaan di kantor cukup dibuktikan dengan koneksi ke verifier satker (`network_proof`). Aplikasi tidak meminta izin kamera dan tidak mengirim berkas gambar. Field `photo` pada kontrak cloud menjadi opsional (versi 1.2.0) dan tidak dikirim; cloud tetap menerimanya bila klien lama mengirimkannya.
- **Antrean presensi offline.** Kontrak cloud mewajibkan `network_proof` pada setiap presensi; antrean lokal akan memerlukan perubahan kontrak dan tidak dikerjakan di MVP.
- **Pengelolaan akun, riwayat presensi, PIN, dan ganti password** dari dalam aplikasi layar ini. Endpoint-nya ada di API, tetapi layanannya berada di luar cakupan MVP ini (hanya autentikasi minimum untuk memanggil API).
- **Riwayat presensi** di dalam aplikasi.
- **iOS.** Hanya Android.
- **Notifikasi push, sinkronisasi cloud, dan dashboard.**
- **Mode bypass untuk QA di luar kantor** pada build production. Bypass hanya boleh ada pada flavor `dev` dengan penandaan visual jelas.
- **Manajemen perangkat dan pairing** (milik aplikasi web/admin).

---

## 3. AI System Requirements

**Tidak berlaku.** Aplikasi ini tidak memuat model AI, layanan inferensi, atau komponen yang belajar dari data. Semua keputusan runtime bersifat deterministik dan dipolicy oleh kontrak API.

Sebagai gantinya, kualitas diukur secara deterministik:

| Aspek | Cara Ukur |
|---|---|
| Kebenaran alur challenge | Contract test terhadap mock cloud (`tools/mock-cloud/verify-challenge-flow.php`) + integration test dengan mock; fixture payload harus byte-identik |
| Ketahanan error | Setiap kode error kontrak punya test yang memverifikasi pesan yang tampil dan aksi pengguna |
| Performa | P95 alur presensi diukur pada perangkat target, bukan di emulator |
| Keamanan | Token dan `network_proof` tidak boleh muncul di log, crash report, screenshot, atau backup perangkat |

---

## 4. Technical Specifications

### 4.1 Architecture Overview

```
┌──────────────┐      ┌────────────────────┐      ┌──────────────────┐
│ APLIKASI  │ (1) issue │ ESAMANI V2 CLOUD │      │ VERIFIER LAN  │
│ ANDROID   │──challenge─▶│          │      │ (satker)    │
│ (Flutter)  │      │ challenges    │      │         │
│       │◀─payload───┘          │      │         │
│       │                │      │         │
│       │ (2) sign ┌───────────────────┼───────────▶│ /api/challenges │
│       │────────────▶│ LAN (cleartext  │      │ /respond     │
│       │       │ ke IP privat)   │      │ Ed25519    │
│       │ (3) verify │          │      └──────────────────┘
│       │──signature──▶│ verify      │
│       │◀─proof──────┘          │
│       │                │
│       │ (4) presensi + proof        │
│       │───────────────▶ attendances  │
└──────────────┘◀──201/200────┘
```

**Empat langkah, dua pihak.** Aplikasi tidak pernah memverifikasi signature sendiri — itu wewenang cloud. Aplikasi tidak pernah membuat signature — itu wewenang verifier.

**Pola state di sisi aplikasi**

| State | Keterangan |
|---|---|
| `unauthenticated` | Belum ada token; layar login |
| `ready` | Token ada, status jaringan belum diketahui atau terakhir "ok" |
| `checking` | Validasi jaringan sedang berjalan (satu permintaan pada satu waktu) |
| `verified` | `network_proof` ada di memori dan belum kedaluwarsa |
| `blocked` | Validasi gagal; alasan tersimpan untuk ditampilkan |

Aturan: satu validasi jaringan pada satu waktu (tombol validasi non-reentrant). `network_proof` dihapus dari memori saat: dipakai (sukses kirim), kedaluwarsa, atau 5 menit berlalu.

### 4.2 Integration Points

#### 4.2.1 Cloud — Esamani V2 Cloud

Base URL konfigurabel per environment. Seluruh request memakai header `Authorization: Bearer <token>` dan `X-Installation-ID`.

| Endpoint | Method | Dipakai untuk | Sukses | Gagal yang harus ditangani |
|---|---|---|---|---|
| `/api/v1/auth/login` | POST | Login + aktivasi device | `200` | `401` kredensial salah/nonaktif, `422` validasi, `429` rate limit |
| `/api/v1/network/challenges` | POST | Minta challenge | `201` | `401`, `403` perangkat tidak aktif, `429`, `503` verifier belum terdaftar |
| `/api/v1/network/challenges/{challenge_id}/verify` | POST | Tukar signature → proof | `200` | `401`, `403` challenge milik perangkat lain, `409` challenge sudah dipakai, `410` challenge kedaluwarsa/tidak dikenal, `422` signature tidak cocok, `429` |
| `/api/v1/attendances` | POST | Kirim presensi | `201` / `200` (replay) | `401`, `403`, `409` urutan/duplikat, `422`, `429`, `503` |

#### 4.2.2 Verifier — Esamani Verif (LAN)

| Aspek | Nilai |
|---|---|
| Alamat | `local_endpoint` dari cloud (HTTP, IP privat satker, port 8080) |
| Method/Path | `POST /api/challenges/respond` |
| Body | `{"challenge_payload":"<base64 challenge, tanpa modifikasi>"}` — **tepat satu field** |
| Sukses | `200` → `data.signature` (Ed25519, 64 byte, Base64), `data.signed_at`, `data.key_fingerprint` |
| Content-Type | `application/json` (wajib) |
| Batas | Body ≤ 16.384 byte; payload ≤ 4.096 karakter |

Kode error verifier yang harus dipetakan ke pesan pengguna:

| Kode | HTTP | Arti | Pesan pengguna (prinsip) |
|---|---|---|---|
| `NETWORK_NOT_ALLOWED` | 403 | IP perangkat di luar subnet yang diizinkan | "Perangkat Anda tidak diizinkan masuk dari jaringan ini. Hubungi TI satker." |
| `UNSUPPORTED_MEDIA_TYPE` | 415 | Content-Type salah | Internal — bug aplikasi, tampilkan "Gagal teknis, coba lagi." |
| `PAYLOAD_TOO_LARGE` | 413 | Body terlalu besar | Internal |
| `INVALID_CHALLENGE` / `INVALID_JSON` | 422 / 400 | Payload rusak | "Bukti jaringan tidak valid, silakan periksa lagi." |
| `RATE_LIMITED` | 429 | Terlalu banyak permintaan | "Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi." |
| `VERIFIER_NOT_PAIRED` / `SIGNING_UNAVAILABLE` | 503 | Verifier belum terpasang atau key bermasalah | "Verifier satker sedang tidak siap. Hubungi TI satker." |
| Timeout / connection refused / host unreachable | — | Verifier mati atau di luar jaringan | "Tidak dapat menghubungi verifier kantor. Pastikan Anda berada di Wi-Fi satker." |

#### 4.2.3 Mock untuk pengembangan

`tools/mock-cloud` (repo `esamani-verif`) mengimplementasikan seluruh endpoint yang dipakai MVP ini
dan dapat dipakai sebagai backend uji **selama pengembangan**:

```bash
php -S 127.0.0.1:8090 tools/mock-cloud/router.php

# Uji alur challenge
php tools/mock-cloud/verify-challenge-flow.php

# Uji alur mobile penuh: login, device status, challenge, presensi, idempotency
php tools/mock-cloud/verify-mobile-flow.php
```

Kredensial demo: `nip` `1987654321`, `password` `StrongPassword@2026` (sama dengan contoh pada
`Document/API-Mobile-Esamani-V2-reference.md`).

| Endpoint mock | Dipakai untuk tahap |
|---|---|
| `POST /api/v1/auth/login` | M0 — autentikasi dan aktivasi perangkat |
| `GET /api/v1/auth/device-status` | M0 — status persetujuan perangkat |
| `POST /api/v1/network/challenges` | M1 — penerbitan challenge |
| `POST /api/v1/network/challenges/{challenge}/verify` | M1 — penukaran signature menjadi proof |
| `POST /api/v1/attendances` | M2 — presensi (jenis + network proof, tanpa foto) |
| `POST /__mock/devices/{installation_id}/status` | Menguji keadaan perangkat menunggu persetujuan |
| `POST /__mock/attendance-rules` | Menguji hari kerja, jendela jadwal, dan jenis yang dinonaktifkan |
| `POST /__mock/verifiers/{verifier}/local-endpoint` | Menyimulasikan IP privat verifier satker |

Semua kode error mock mengikuti enum kontrak cloud, dan keselarasannya dijaga otomatis oleh test
`MockCloudContractParityTest`. Mock **bukan staging dan bukan bukti UAT**; ia hanya mock lokal
yang tidak memverifikasi kredensial. Setelah cloud masuk hosting, mock yang sama dapat diarahkan
ke staging lewat env `ESAMANI_CLOUD_BASE_URL` dan dipakai sebagai smoke test rilis.

### 4.3 Security & Privacy

| Area | Ketentuan |
|---|---|
| Transport ke cloud | HTTPS tanpa pengecualian; sertifikat tidak dinonaktifkan, termasuk saat debug |
| Transport ke verifier | HTTP cleartext **hanya** ke IP privat yang diberikan cloud. Diterapkan lewat `android:networkSecurityConfig` dengan domain spesifik; **bukan** `cleartextTrafficPermitted="true"` global |
| Token akses | Android Keystore (`flutter_secure_storage`), tidak pernah di log, screenshot, atau backup |
| `network_proof` | Hanya di memori; tidak ditulis ke disk/log; dihapus setelah dipakai atau kedaluwarsa |
| Kredensial | NIP dan password tidak disimpan; password dihapus dari memory segera setelah request |
| Logging | Token, `network_proof`, `challenge_payload`, dan signature **tidak boleh** masuk log aplikasi maupun crash report |
| Screenshot | Dinonaktifkan pada layar yang memuat data sensitif (fallback opsional bila tim TI meminta) |
| Root/jailbreak | Tidak ada Persyaratan tambahan, tetapi aplikasi harus tetap gagal aman (tidak menyimpan secret tambahan) |
| Data yang dikumpulkan | Tidak ada analitik pihak ketiga pada MVP; hanya log teknis lokal yang tidak memuat PII |
| Izin aplikasi | **Hanya Internet.** Tidak ada izin kamera karena foto tidak diambil; Lokasi **tidak** diminta pada MVP |

### 4.4 Penanganan Kesalahan dan Pesan Pengguna

Setiap kegagalan dipetakan ke satu dari lima aksi pengguna, dengan detail teknis disimpan untuk log lokal saja:

| Kategori | Contoh pemicu | Tampilan | Aksi yang Offered |
|---|---|---|---|
| **Di luar kantor** | Connection refused ke `local_endpoint`, `NETWORK_NOT_ALLOWED` | "Anda belum berada di jaringan kantor satker." | Tombol "Coba lagi" + penjelasan cara masuk ke Wi-Fi kantor |
| **Verifikasi belum siap** | `503` dari cloud (`verifier belum terdaftar`), `503` dari verifier | "Verifier satker belum siap dipakai." | "Hubungi TI satker" (kontak dari konfigurasi environment) |
| **Bukti kedaluwarsa** | `410` challenge, `NETWORK_PROOF_EXPIRED` | "Bukti jaringan kedaluwarsa. Periksa lagi." | Validasi ulang otomatis, lalu "Coba lagi" |
| **Sesi berakhir** | `401` dari cloud | Kembali ke layar login | Login ulang |
| **Gangguan umum** | `429`, `503`, timeout ke cloud | "Gagal mengirim presensi. Coba lagi sebentar." | Retry manual dengan tombol; retry otomatis maksimum 2 kali untuk `429`/`503` dengan backoff 2 s lalu 5 s |

**Aturan:** tidak ada kode error mentah, stack trace, URL, atau IP yang tampil ke pengguna.

### 4.5 Performance & Constraints

| Item | Nilai |
|---|---|
| Platform | Flutter 3.x, Dart SDK terbaru yang stabil; `minSdk` Android 10 (API 29), `targetSdk` versi terbaru |
| Ukuran APK | ≤ 20 MB (release, universal) |
| Waktu cold start | ≤ 3 detik hingga layar "siap presensi" |
| Waktu validasi jaringan | ≤ 4 detik pada Wi-Fi kantor normal |
| Waktu unggah presensi | ≤ 4 detik p95 pada Wi-Fi 10 Mbps (tanpa unggahan berkas) |
| Timeout | Cloud 15 s (connect 5 s), verifier 5 s (connect 3 s) |
| Retry | Maksimum 2 kali, hanya untuk `429`/`503`/timeout; exponential backoff 2 s lalu 5 s |
| Offline | Tidak ada antrean; permintaan gagal dengan pesan jelas |
| Baterai | Koneksi jaringan dimatikan otomatis setelah 60 detik idle |

### 4.6 State & Storage

| Data | Tempat | Masa hidup |
|---|---|---|
| Token akses | Secure storage (Keystore) | Sampai logout atau `401` |
| `installation_id` | Secure storage | Permanen per instalasi |
| Draft presensi (jenis presensi) | Memori saja | Sampai terkirim atau keluar dari aplikasi |
| `network_proof` | Memori saja | ≤ 120 detik |
| Riwayat validasi | Memori | Sesi aplikasi |
| Preferensi UI (tipe presensi terakhir) | Shared preferences | Permanen (tanpa PII) |

---

## 5. Risks & Roadmap

### 5.1 Phased Rollout

| Fase | Cakupan | Syarat keluar fase |
|---|---|---|
| **M0 — Fondasi** | Proyek Flutter, secure storage, HTTP client, login, `installation_id`, error mapping | Login berhasil di mock cloud; token aman di Keystore |
| **M1 — Validasi jaringan** | 3 langkah challenge → signature → proof, state machine, timeout/retry, cleartext hanya untuk IP privat | 100% validasi sukses terhadap mock; test kontrak byte-identical |
| **M2 — Presensi** | Kirim presensi (jenis + `network_proof`), multipart, `Idempotency-Key`, retry, layar konfirmasi | Presensi tercatat di mock; retry idempoten terverifikasi |
| **M3 — Uji lapangan** | Uji pada 1–2 perangkat nyata di 1 satker, pada Wi-Fi nyata | Alur lengkap lolos; pesan error terverifikasi |
| **M4 — Pilot** | ≥ 20 satker, monitoring 5 hari kerja, UAT petugas TI | KPI §1 terpenuhi; 0 defect critical/high |
| **v1.1** | Riwayat presensi, perbaikan berbasis umpan balik lapangan | — |
| **v2.0** | Antrean offline (jika kontrak cloud berubah), iOS, notifikasi | — |

### 5.2 Technical Risks

| Risiko | Dampak | Mitigasi |
|---|---|---|
| **Cloud belum mengimplementasikan penerbitan challenge dan verifikasi proof** | Alur inti tidak bisa diuji end-to-end | Kontrak cloud reference sudah ada dan terstruktur; mock cloud sudah mengimplementasikan kedua endpoint. Minta tim cloud menyelesaikan implementasi cloud sebelum M3 |
| **Cloud belum tahu IP privat verifier per satker** | `local_endpoint` kosong atau salah sehingga presensi selalu gagal | Fitur admin "set IP lokal verifier aktif per satker" harus ada sebelum pilot; sementara ini mock sudah meniru endpoint tersebut |
| **Wi-Fi satker memblokir HTTP cleartext** | Percobaan ke verifier gagal meskipun berada di kantor | Deteksi error koneksi dan bedakan dari "di luar kantor"; konfirmasikan Allowlist HTTP di jaringan dengan TI; opsi lanjutan: HTTPS lokal dengan sertifikat internal (di luar MVP) |
| **Perangkat lambat / RAM kecil** | Validasi jaringan terasa lambat | Batas waktu (timeout) per langkah, bukan ukuran berkas; satu permintaan pada satu waktu |
| **Jam perangkat meleset** | Terlihat berbeda dari waktu server | Selalu tampilkan `recorded_at` dari server; `device_time` hanya diagnostik |
| **Perubahan kontrak cloud diam-diam** | Alur rusak saat rollout | Aplikasi membaca `local_endpoint` dan `challenge_payload` dari respons (tidak hardcode); CI mobile menjalankan contract test terhadap `openapi-esamani-cloud-reference.yaml` |
| **Verifier mati setelah pairing** | Presensi terblokir untuk seluruh satker | Status `503` dipetakan ke pesan "verifier belum siap"; TI diberi alarm lewat monitoring issue #13 |

### 5.3 Asumsi & Ketergantungan

1. Kontrak cloud (`Document/openapi-esamani-cloud-reference.yaml`) dan kontrak verifier (`Document/openapi-esamani-verif.yaml`) **dibekukan** untuk versi mobile ini; perubahan = versi baru.
2. `challenge_payload` harus diteruskan **byte-identik**; normalisasi (uppercase, newline) membuat signature tidak cocok.
3. `network_proof` valid 120 detik dan **sekali pakai**; presensi yang gagal terkirim setelah proof dipakai harus meminta proof baru.
4. `installation_id` dibuat sekali per instalasi dan tidak boleh berubah — server mem-bind perangkat ke installation id tersebut.
5. `Idempotency-Key` dibuat per percobaan kirim dan **dipertahankan** saat retry.
6. Nomor `nip` dipakai sebagai identitas login (bukan email).
7. Jenis presensi wajib sesuai jadwal server; tidak ada berkas foto yang dikirim.

### 5.4 Open Questions

| # | Pertanyaan | Pemilik | Batas |
|---|---|---|---|
| 1 | Apakah cloud memerlukan `challenge_id` dari client, atau cukup `X-Installation-ID`? | Tim cloud | Sebelum M1 |
| 2 | Berapa lama `network_proof` berlaku resmi (mock memakai 120 detik)? | Tim cloud | Sebelum M2 |
| 3 | Apakah perlu layar administer perangkat di luar MVP ini? | Produk | Sebelum M4 |
| 4 | Perlukah retry otomatis saat `429` atau cukup tombol manual? (batasan background Android) | Produk/TI | Sebelum M3 |
| 5 | Siapa yang menyediakan sertifikat internal bila HTTPS lokal diperlukan? | TI satker | Sebelum M4 |
| 6 | Kapan aplikasi boleh dirilis ke Play Store (internal testing atau publik)? | Manajemen | Sebelum M4 |

---

## Lampiran A — Ringkasan Kontrak

**Permintaan ke verifier (langkah 2)**

```http
POST /api/challenges/respond
Content-Type: application/json

{"challenge_payload":"ZXNhbWFuaS1uZXR3b3JrLXYxfC4uLg=="}
```

```json
{
 "message": "Challenge jaringan berhasil ditandatangani.",
 "data": {
  "signature": "<base64 Ed25519 64 byte>",
  "signed_at": "2026-07-31T08:01:00+08:00",
  "key_fingerprint": "<sha256 base64>"
 }
}
```

**Permintaan presensi (langkah 4)**

```http
POST /api/v1/attendances
Authorization: Bearer {access_token}
X-Installation-ID: {installation_id}
Idempotency-Key: {uuid}
Content-Type: multipart/form-data; boundary=...

type=datang
network_proof=<43 karakter>
device_time=2026-07-31T08:01:00+08:00
```

Tidak ada field `photo`: validasi keberadaan dibuktikan oleh `network_proof`.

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

**Kode error presensi yang harus dipetakan**

`ATTENDANCE_NOT_WORKING_DAY`, `ATTENDANCE_TYPE_DISABLED`, `ATTENDANCE_OUTSIDE_WINDOW`, `ATTENDANCE_SEQUENCE_INVALID`, `ATTENDANCE_ALREADY_EXISTS`, `IDEMPOTENCY_CONFLICT`, `NETWORK_PROOF_INVALID`, `NETWORK_PROOF_EXPIRED`, `NETWORK_PROOF_REPLAYED`, `STORAGE_UNAVAILABLE`.

## Lampiran B — Checklist Pelepasan Release

- [ ] `flutter analyze` tanpa warning; `flutter test` hijau.
- [ ] Contract test terhadap `openapi-esamani-cloud-reference.yaml` dan `openapi-esamani-verif.yaml` hijau di CI.
- [ ] 100% kode error kontrak punya pemetaan pesan + test.
- [ ] Tidak ada token/`network_proof`/`challenge_payload`/signature di log, crash report, atau screenshot.
- [ ] Cleartext hanya untuk `local_endpoint` dari cloud (verifikasi `networkSecurityConfig`).
- [ ] `network_proof` terbukti hilang dari memori setelah dipakai/kedaluwarsa (test).
- [ ] Retry `Idempotency-Key` menghasilkan `replayed: true`, bukan presensi ganda.
- [ ] Pesan "di luar kantor" terverifikasi pada perangkat nyata di luar LAN.
- [ ] P95 alur presensi ≤ 4 detik pada perangkat target.
- [ ] Aplikasi **tidak meminta izin kamera** dan tidak mengirim berkas foto apa pun.
- [ ] Cloud menerima presensi tanpa `photo` (versi kontrak 1.2.0) dan tetap menerima klien lama yang mengirim foto.
