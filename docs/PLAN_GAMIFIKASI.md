# Rencana Fitur — Gamifikasi Pameran SiagaGunung

**Versi rencana:** 1.0
**Acuan:** PRD SiagaGunung v1.5, MILESTONES M1–M10, PLAN_PETA_3D_KRB v1.0
**Milestone baru:** M11–M15 (lanjutan setelah M10)
**Status:** Rencana disetujui untuk dikerjakan
**Platform sasaran:** Web build di monitor booth pameran (16:9), Android tetap jalan
**Perangkat pameran:** monitor/PC yang sudah disediakan di masing-masing booth

---

## 1. Ringkasan

Menambahkan lapisan gamifikasi ke SiagaGunung supaya saat pameran pengunjung
tertarik berhenti, mencoba, belajar, lalu pergi dengan kesan yang diingat dan
pesan kesiapsiagaan yang melekat.

Gamifikasi dibangun **di atas materi yang sudah ada**, bukan konten baru yang
terpisah dari aplikasi:

| Aset yang sudah ada | Dipakai untuk |
|---|---|
| 7 modul edukasi + **21 soal kuis** (`EducationData`) | Bank soal "Kuis Kilat" |
| **13 item** checklist Tas Siaga 72 Jam (`ChecklistData`) | Game "Tas Siaga 72 Jam" |
| 69 gunung + level aktivitas (MAGMA) | Ticker status di layar tarik perhatian & soal level |
| Peta 2D + **Zona KRB resmi** (68/69 gunung) | Tantangan "Baca Peta KRB" |
| Peta 3D topografi | Lencana penjelajah (opsional, non-timed) |

**Keputusan arsitektur (final):** gamifikasi dijalankan **lokal di perangkat
booth** — tidak ada akun, tidak ada login, tidak butuh backend baru. Semua state
(XP sesi, lencana, papan juara lokal, statistik pameran) disimpan di
`SharedPreferences` dengan namespace `siaga_gunung_game_*`. Alasan: jaringan
venue pameran tidak bisa diandalkan, dan setiap booth berdiri sendiri.

---

## 2. Prinsip Desain

1. **Sesi pendek.** Satu pengunjung = 1,5–3 menit. Pengunjung berikutnya harus
   bisa langsung main tanpa menunggu pengunjung sebelumnya menutup aplikasi.
2. **Tanpa login, tanpa keyboard wajib.** Nama panggilan opsional (pilih dari
   keyboard layar, maks 12 karakter); default "Pengunjung".
3. **Game harus jalan saat internet mati.** Soal, checklist, dan peta memakai
   data lokal/snapshot. Status MAGMA live hanya pelengkap di layar tarik
   perhatian; jika gagal, tampil data cache dengan penanda data lama seperti
   perilaku aplikasi saat ini.
4. **Edukasi tidak dikorbankan.** Setiap jawaban salah di kuis tetap
   menampilkan penjelasan + sumber resmi (BNPB/PVMBG) — sama seperti kuis modul
   yang sudah ada. Salah tidak sekadar "kehilangan poin".
5. **Menghormati materi kebencanaan.** Tidak ada skor untuk "bencana", tidak ada
   animasi letusan yang meriah, tidak ada kata seperti "ledakan" sebagai
   hadiah. Bahasa tetap tenang dan instruktif, sesuai PRD §3.2 (bukan sistem
   peringatan dini, tidak menafsirkan data ilmiah).
6. **Terbaca dari 1,5 meter.** Tipografi besar, kontras tinggi (palet
   `AppPalette` yang sudah ada), tombol minimal 56 px, target 1366×768 dan
   1920×1080 lanskap.
7. **Bisa dioperasikan siapa pun.** Operator bisa reset papan juara dan memulai
   ulang tanpa membuka pengaturan browser (disediakan menu operator dengan PIN).
8. **Tidak ada dark pattern.** Tanpa countdown yang bikin panik, tanpa paksaan
   "bagikan ke media sosial", tanpa hadiah uang di dalam aplikasi.

---

## 3. Alur Pengunjung di Booth

```
[Layar Tarik Perhatian / Attract]  (idle, tanpa input)
        │  pengunjung menyentuh layar / menggerakkan mouse
        ▼
[Pilih Misi]  isi nama panggilan (opsional) → pilih 1 mode / "Tantangan Kilat"
        ▼
[Game 45–90 detik]  skor, combo, timer, penjelasan jawaban
        ▼
[Hasil]  skor total, gelar, lencana baru, peringkat di papan juara
        ▼  idle 30 detik (ada hitungan mundur terlihat)  atau tekan "Selesai"
[Papan Juara top 10] ±15 detik → kembali ke Layar Tarik Perhatian
        ▼
   sesi direset; pengunjung berikutnya mulai bersih
```

**Aturan waktu (parameter awal, bisa diubah di konstanta):**

| Keadaan | Batas idle | Aksi otomatis |
|---|---|---|
| Layar tarik perhatian | — | Animasi loop, ticker status MAGMA |
| Pilih misi | 90 detik | Kembali ke tarik perhatian |
| Di dalam game | sesuai mode | Game selesai sendiri saat waktu habis |
| Layar hasil | 30 detik | Buka papan juara, lalu reset ke tarik perhatian |

---

## 4. Mode Permainan

### 4.1 Kuis Kilat "Siaga Cepat" — 8 soal, 10 detik/soal (±90 detik)

- Bank soal: 21 soal yang sudah ada di `EducationData` + **15 soal baru**
  bertema level aktivitas, KRB, abu vulkanik, dan 3D (total 36; 8 dipilih acak
  per sesi, distribusi topik seimbang, urutan diacak).
- Combo: benar berturut-turut mengalikan poin (×1 → ×2 → ×3, maks ×3).
- Waktu habis = salah, tetapi penjelasan tetap tampil 2 detik.
- Skor maksimum 1000 per sesi.

### 4.2 "Tas Siaga 72 Jam" — 60 detik

- 13 item benar dari `ChecklistData` + 10 pengecoh wajar (mis. "TV LED",
  "Kue ulang tahun", "Drone").
- Item muncul satu per satu di tengah layar (tempat sampah/logam, dokumen,
  masker N95, dll.); pemain memilih **Bawa** atau **Tinggalkan**.
- Benar +60; salah −30 (skor tidak bisa negatif). Semua item benar + bonus
  kecepatan (sisa waktu × 2). Skor maksimum 1000.
- Setelah selesai, tampil 3 item paling sering salah beserta alasannya
  (deskripsi dari `ChecklistData`).

### 4.3 "Baca Peta KRB" — 4 soal skenario, 15 detik/soal

- Soal berbentuk: peta 2D gunung dengan poligon KRB yang sudah ada + satu
  pertanyaan, mis.
  - "Status gunung naik ke Level III. Titik mana yang paling aman?"
  - "Ke arah mana pengungsian menjauh dari aliran lahar?"
  - "Gunung mana yang berstatus Awas hari ini?" (diambil dari data live/cache)
- Memakai `VolcanoMapScreen`/`krb_layer_2d.dart` yang sudah ada dalam mode
  ringkas tanpa kontrol peta. Data poligon dari endpoint hazard-zones; **jika
  offline, pakai snapshot JSON lokal** yang dibundel di `assets/`.
- Benar +150, cepat +50; salah tetap menampilkan zona yang benar disorot.
  Skor maksimum 1000 (dinormalisasi dari 800).

### 4.4 "Jelajah 3D" (opsional, non-timed, tidak masuk papan juara)

- Pengunjung memutar relief 3D salah satu gunung dan menekan titik puncak
  (toleransi 300 m dari elevasi maksimum). Memberi lencana "Penjelajah 3D".
- Ringan, untuk pengunjung yang lebih suka eksplorasi daripada kuis.

---

## 5. Skor, Gelar, dan Lencana

### 5.1 Gelar pengunjung (berdasarkan skor terbaik sesi)

| Gelar | Skor terbaik sesi |
|---|---|
| Relawan Siaga | 0–299 |
| Penjaga Siaga | 300–699 |
| Ahli Siaga | 700–1499 |
| Master Siaga | ≥1500 |

Skor sesi = penjumlahan **skor terbaik tiap mode** yang dimainkan (maks 3000),
jadi pengunjung boleh mencoba beberapa mode tanpa kehilangan hasil terbaiknya.

### 5.2 Lencana (8 buah, satu sesi bisa mendapat beberapa)

| Lencana | Syarat |
|---|---|
| Kenal 4 Level | Benar semua soal bertema level aktivitas |
| Combo 5× | 5 jawaban benar berturut-turut |
| Tas Siaga Lengkap | Tidak salah satu pun di mode Tas Siaga |
| Detektif KRB | Semua soal Baca Peta KRB benar |
| Skor Sempurna | Skor 1000 di salah satu mode |
| Jelajah 3D | Menemukan titik puncak di mode 3D |
| Rajin Belajar | Menyelesaikan ≥1 modul edukasi (dari progres yang sudah ada) |
| Juara Booth | Peringkat #1 di papan juara lokal perangkat itu |

Lencana disimpan per sesi (ditampilkan di layar hasil dan bisa ditempel di
"kartu hasil" untuk difoto pengunjung). Lencana yang berasal dari aplikasi
utama (mis. "Rajin Belajar") dibaca dari `educationProgressProvider`, bukan
disimpan ulang.

### 5.3 Papan Juara lokal

- Top 10 skor sesi di perangkat booth: nama, skor, gelar, jumlah lencana,
  waktu (relatif: "2 menit lalu").
- Jika nama sama dimainkan lagi, entri lama diperbarui bila skornya lebih
  tinggi.
- Filter nama kasar sederhana (daftar kata terlarang singkat, case-insensitive)
  untuk nama panggilan; jika kena, ganti otomatis jadi "Pengunjung".
- **Papan ini milik booth masing-masing** (tidak lintas booth). Lihat §10
  untuk opsi pengembangan.

---

## 6. Arsitektur Teknis

### 6.1 Struktur folder baru

```
lib/features/gamification/
  data/
    game_models.dart           # GameMode, GameQuestion, ScoreRules,
                               # Badge, LeaderboardEntry, GameSession
    quiz_bank.dart             # adapter 21 soal EducationData + 15 soal baru
    bag_rush_items.dart        # 13 item benar + 10 pengecoh
    map_challenges.dart        # 4 skenario + snapshot KRB lokal (assets)
    badges_data.dart           # definisi 8 lencana + aturan unlock
  domain/
    scoring_engine.dart        # fungsi murni: hitung skor, combo, bonus waktu
    badge_rules.dart           # evaluasi lencana dari GameSession
  providers/
    game_session_provider.dart # StateNotifier<GameSession?> + reset
    leaderboard_provider.dart  # load/save top 10 SharedPreferences
    kiosk_idle_provider.dart   # status tarik-perhatian & timer idle
  screens/
    attract_screen.dart        # layar tarik perhatian (idle)
    play_hub_screen.dart       # pilih nama & mode
    quiz_challenge_screen.dart
    bag_rush_screen.dart
    map_challenge_screen.dart
    result_screen.dart
    leaderboard_screen.dart
  widgets/
    kiosk_frame.dart           # bingkai layar penuh 16:9, tanpa scroll
    big_action_button.dart
    combo_counter.dart
    timer_bar.dart
    score_ticker.dart
    xp_progress_bar.dart
    badge_chip.dart
    badge_unlock_overlay.dart
    operator_sheet.dart        # menu operator (reset papan, reset sesi)
```

### 6.2 Rute (di luar shell bawah nav, seperti `/map/3d/:id`)

| Rute | Layar |
|---|---|
| `/play` | Pilih misi (hub) |
| `/play/attract` | Layar tarik perhatian (idle) |
| `/play/quiz` | Kuis Kilat |
| `/play/tas` | Tas Siaga 72 Jam |
| `/play/peta` | Baca Peta KRB |
| `/play/3d/:id` | Jelajah 3D (opsional) |
| `/play/hasil` | Hasil & lencana |
| `/play/papan` | Papan juara |

Mode booth dinyalakan lewat build flag `--dart-define=KIOSK=true`: lokasi awal
menjadi `/play/attract`, tanpa bottom nav, kursor disembunyikan setelah idle.
Build biasa tetap menaruh "Misi Siaga" sebagai kartu di Beranda dan item di
sidebar desktop.

### 6.3 Kunci penyimpanan (`SharedPreferences`)

| Kunci | Isi |
|---|---|
| `siaga_gunung_game_leaderboard` | JSON list top 10 |
| `siaga_gunung_game_operator` | hash PIN operator (default `2468`) |
| `siaga_gunung_game_stats` | hitungan main per mode (untuk laporan pameran) |
| `siaga_gunung_game_audio` | on/off suara (default off) |

Sesi pengunjung **tidak** disimpan permanen — hanya di memori Riverpod. Ini
membuat reset antar pengunjung otomatis dan tahan terhadap tab yang di-refresh.

### 6.4 Menu operator

Tahan logo "SiagaGunung" di pojok kiri atas layar tarik perhatian selama 3 detik
→ dialog PIN 4 digit → menu: **Reset papan juara**, **Reset statistik**,
**Ulangi layar tarik perhatian**, **Sakelar suara**. Tidak ada akses lewat
keyboard shortcut browser.

### 6.5 Integrasi dengan fitur yang sudah ada (tanpa merusak)

- `educationProgressProvider` dan `checklistProvider` tidak diubah kontraknya;
  gamifikasi hanya membaca state-nya.
- Beranda mendapat satu kartu CTA "Misi Siaga — main 2 menit" di atas daftar
  status (tidak menggeser banner status tinggi yang sudah ada).
- Shell: tambah item "Misi" di sidebar desktop (≥900 px); di mobile cukup CTA
  kartu Beranda agar bottom nav tetap 5 item.
- Aset baru: `assets/krb_snapshot.json` (subset poligon KRB untuk 4 skenario
  peta, dibangkitkan dari `backend/data/krb/`) + sound effect singkat opsional
  (`assets/audio/`). Tidak ada paket dependensi baru — animasi, confetti, dan
  timer dibuat dengan `AnimationController`/`CustomPainter` bawaan Flutter agar
  build web tetap ringan dan bebas plugin native.

---

## 7. Milestone

### M11 — Fondasi Gamifikasi & Mode Booth

**Tasks**
- Buat model data (`GameSession`, `GameMode`, `LeaderboardEntry`, `Badge`) dan
  `scoring_engine.dart` fungsi murni (skor, combo, bonus waktu, normalisasi).
- `game_session_provider`, `leaderboard_provider`, `kiosk_idle_provider`.
- Layar tarik perhatian + ticker status MAGMA (pakai `volcanoListProvider`;
  saat gagal/offline tampilkan cache + penanda data lama).
- `kiosk_frame.dart` (tata letak 16:9 tanpa scroll), `big_action_button`,
  `timer_bar`, `operator_sheet` dengan PIN.
- Rute `/play*` dan flag `KIOSK=true`, `--dart-define` build web.
- Tes unit: scoring engine (combo, batas waktu, normalisasi), leaderboard
  (simpan/muat, nama sama, top 10), idle timer (reset otomatis).

**Acceptance criteria**
- [ ] Aplikasi bisa dijalankan mode booth: mulai dari layar tarik perhatian.
- [ ] Idle di layar pilih misi 90 detik kembali ke tarik perhatian tanpa bocor
      state sesi sebelumnya.
- [ ] Menu operator bisa reset papan juara dan statistik via PIN.
- [ ] Tidak ada dependensi paket baru di `pubspec.yaml`.

### M12 — Kuis Kilat "Siaga Cepat"

**Tasks**
- Adapter bank soal dari `EducationData` + 15 soal baru (dengan penjelasan dan
  sumber), pemilih acak seimbang 8 soal/sesi, opsi diacak.
- Layar kuis: timer per soal, combo ×3, umpan balik benar/salah, penjelasan
  2 detik, transisi tanpa jeda panjang.
- Skor maksimum 1000 dan penyimpanan skor terbaik ke sesi.

**Acceptance criteria**
- [ ] Satu sesi kuis selesai di antara 70–100 detik.
- [ ] Salah menjawab selalu menampilkan penjelasan + sumber sebelum lanjut.
- [ ] Skor tidak pernah melebihi 1000; combo berhenti di ×3.
- [ ] Widget test: alur 8 soal → layar hasil menampilkan skor benar.

### M13 — Tas Siaga 72 Jam & Baca Peta KRB

**Tasks**
- Mode Tas Siaga: daftar item + pengecoh, tombol Bawa/Tinggalkan besar, penalti
  salah, bonus kecepatan, ringkasan 3 item salah tersering.
- Mode Baca Peta KRB: 4 skenario berbasis peta 2D + poligon KRB; snapshot
  `assets/krb_snapshot.json` untuk jalan offline; penanda zona benar saat salah.
- Tes unit: aturan penalti tidak membuat skor negatif; bonus waktu; pemilihan
  soal peta dari snapshot.

**Acceptance criteria**
- [ ] Kedua mode berjalan penuh dengan data lokal saat backend dimatikan.
- [ ] Item benar diambil dari `ChecklistData` sehingga tidak ada duplikasi data.
- [ ] Skor kedua mode maksimum 1000 dan masuk ke skor sesi.

### M14 — Lencana, Papan Juara, dan Hasil

**Tasks**
- `badge_rules.dart` + `badges_data.dart` (8 lencana), `badge_unlock_overlay`
  dengan animasi ringan (tanpa paket baru).
- Layar hasil: skor total, gelar, lencana baru, peringkat, tombol "Main lagi"
  dan "Selesai" + hitungan mundur 30 detik yang terlihat.
- Papan juara top 10 + input nama panggilan (keyboard layar, filter kata kasar,
  default "Pengunjung").
- Kartu Beranda "Misi Siaga", item sidebar desktop, statistik hitungan main.
- Lencana "Rajin Belajar" membaca `educationProgressProvider`.

**Acceptance criteria**
- [ ] Setiap kunci lencana punya tes unit yang membuktikan syaratnya.
- [ ] Menyelesaikan layar hasil menuliskan entri ke papan juara hanya sekali.
- [ ] Kartu Beranda membuka `/play` dan tidak mengganggu banner status tinggi.
- [ ] Semua tes lama (65 Flutter) tetap lulus.

### M15 — Hardening Pameran & Runbook

**Tasks**
- Uji responsif 1366×768, 1920×1080, dan 1024×768 (netbook booth); cek teks
  terbaca, tombol ≥56 px, tidak ada overflow/scroll tak sengaja.
- Uji "hari-H" tanpa internet: mode booth jalan penuh, ticker menampilkan data
  lama dengan penanda; jalankan 20 sesi berturut-turut tanpa kebocoran memori
  atau state tertinggal.
- Suara opsional (default mati, bisa dinyalakan operator), tanpa autoplay.
- Runbook operator singkat di `docs/RUNBOOK_PAMERAN.md`: cara build web
  (`flutter build web --release --dart-define=KIOSK=true`), mode kiosk browser
  fullscreen, cegah sleep, ganti PIN, reset papan juara, skenario darurat
  (wifi mati, tab tertutup, laptop restart).
- Perbarui README (bagian fitur + cara build booth) dan MILESTONES.
- Build release Web + APK; catat jumlah tes akhir.

**Acceptance criteria**
- [ ] Skenario hari-H tanpa internet lulus (daftar cek di runbook).
- [ ] 20 sesi simulasi berturut-turut: papan juara benar, tidak ada sesi
      sebelumnya terbawa, memori stabil.
- [ ] Runbook bisa diikuti orang lain tanpa bertanya (uji dengan satu orang
      yang belum pernah memegang aplikasinya).
- [ ] Tidak ada teks yang terpotong di 1366×768 dan 1920×1080.

---

## 8. Rencana Pengujian

| Jenis | Cakupan |
|---|---|
| Unit (`test/gamification_scoring_test.dart`) | Rumus skor tiap mode, combo, bonus waktu, penalti, normalisasi ke 1000, batas atas |
| Unit (`test/gamification_leaderboard_test.dart`) | Simpan/muat, top 10, nama sama memperbarui skor lebih tinggi, reset operator |
| Unit (`test/gamification_badges_test.dart`) | Tiap dari 8 lencana + kasus tidak memenuhi syarat |
| Unit (`test/gamification_quiz_bank_test.dart`) | Jumlah soal, indeks jawaban valid, tidak ada soal duplikat, distribusi topik |
| Widget (`test/quiz_challenge_screen_test.dart`) | Alur penuh 8 soal → hasil, penjelasan tampil saat salah |
| Widget (`test/bag_rush_screen_test.dart`) | Pilih Bawa/Tinggalkan, skor berubah sesuai aturan |
| Widget (`test/attract_idle_test.dart`) | Timer idle mengembalikan ke layar tarik perhatian (pakai `FakeAsync`) |

Target: **+25 tes baru**, total Flutter test dari 65 menjadi ≥90, semua lulus.
Pengujian backend tidak berubah (tidak ada endpoint baru).

---

## 9. Risiko & Mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| Wifi venue mati | Ticker & peta KRB gagal | Semua game dari data lokal/snapshot; ticker pakai cache + penanda data lama |
| Pengunjung meninggalkan layar di tengah game | Pengunjung berikutnya bingung | Timer idle + reset otomatis di semua titik; tombol "Selesai" selalu ada |
| Antrean panjang, sesi terlalu lama | Booth macet | Sesi dibatasi 90–150 detik; hasil auto-lanjut ke papan juara setelah 30 detik |
| Nama panggilan tidak pantas di papan juara | Tampilan booth tidak sopan | Filter kata terlarang + operator bisa reset |
| Karakter "terlalu ramai" untuk materi kebencanaan | Kritik dari dosen/pengunjung | Prinsip §2.5: tenang, instruktif, sumber resmi tetap tampil |
| Layar tertidur / browser keluar fullscreen | Booth terlihat mati | Runbook: mode kiosk, pengaturan sleep, tombol F11 tercatat |
| Mode booth ikut mengubah aplikasi utama | Regresi fitur | Rute `/play*` terpisah dari shell, CTA Beranda aditif, tes lama dijaga lulus |

---

## 10. Di Luar Cakupan (v1 rencana ini)

- Leaderboard lintas booth lewat backend (bisa jadi v2: satu endpoint
  `POST/GET /api/v1/leaderboard` + kode booth; ditunda karena bergantung
  jaringan venue dan menambah risiko hari-H).
- Akun pengunjung, login, atau sinkronisasi progres ke HP masing-masing.
- Hadiah fisik/uang yang dikelola aplikasi (hadiah diatur manual panitia).
- AR, multiplayer real-time, atau menampilkan data resmi baru.

## 11. Keputusan yang Masih Terbuka (dengan usulan default)

| Pertanyaan | Default usulan |
|---|---|
| Nama panggilan diisi atau anonim? | Opsional, default "Pengunjung" (input keyboard layar) |
| Perlu QR ke versi HP di layar papan juara? | Ya, gambar QR statis ke URL Netlify (tanpa biaya) |
| Suara dinyalakan? | Default mati; operator bisa nyalakan |
| PIN operator | `2468`, bisa diubah di menu operator |

---

## Definition of Done (Fitur Gamifikasi)

1. Mode booth berjalan di Web build dengan `--dart-define=KIOSK=true`, penuh
   tanpa internet.
2. Tiga mode permainan (Kuis Kilat, Tas Siaga 72 Jam, Baca Peta KRB) selesai
   dalam 1,5–3 menit per sesi dengan skor maksimum 1000 per mode.
3. Lencana, gelar, papan juara lokal top 10, dan reset otomatis antar
   pengunjung bekerja dan teruji.
4. Menu operator (reset papan/statistik, PIN) bekerja.
5. Semua tes lama lulus; ≥25 tes gamifikasi baru lulus; build release Web dan
   APK berhasil.
6. Runbook pameran tersedia dan sudah diuji orang lain.
