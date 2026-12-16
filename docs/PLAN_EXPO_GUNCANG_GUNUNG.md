# Konsep & Rencana — "GUNCANG GUNUNG!"

**Fitur utama pameran (Expo Mode)** · Milestone **M16**
**Versi:** 1.0 · Acuan: PRD v1.5, MILESTONES M1–M10, PLAN_GAMIFIKASI v1.0
**Status:** Selesai dikerjakan (M16) — lihat §12 Catatan Implementasi & `RUNBOOK_PAMERAN.md`
**Platform pameran:** Web build di monitor booth (16:9, mouse + keyboard)
**Menggantikan sementara:** M11–M15 PLAN_GAMIFIKASI ditunda; papan juara & layar hasil dari
rencana itu diserap ke sini.

---

## 1. Pitch

> **GUNCANG GUNUNG!** — Satu-satunya tempat di dunia di mana kamu boleh mengguncang
> gunung api. Gerakkan mouse sekuat tenaga, seismograf raksasa mencatat getaranmu,
> gunung 3D asli Indonesia bergetar dan statusnya naik Level I → II → III → IV.
> Di setiap kenaikan level, kamu harus mengambil keputusan penyelamatan yang benar —
> persis seperti yang diputuskan PVMBG dari data, bukan dari satu goncangan.

**Satu sesi = 60–90 detik.** Pengunjung menggoncang mouse seperti orang kesurupan di
depan monitor besar, gunung 3D bergetar, seismograf menggila, layar berkedip merah saat
Level IV, lalu semuanya berhenti dan layar berkata: *"Di dunia nyata, status gunung
ditentukan dari pengamatan data seismik & visual, bukan dari satu goncangan."*
Skornya masuk papan rekor booth.

---

## 2. Kenapa ide ini (dan bukan yang lain)

Kriteria pameran: **menghentikan orang yang lewat dalam 3 detik, menimbulkan kerumunan,
bisa dimainkan 1 menit, diingat & difoto, dan tetap punya isi edukasi.**

| Konsep | Daya tarik kerumunan | Keunikan | Edukasi | Risiko 1 hari |
|---|---|---|---|---|
| **A. Guncang Gunung** (3D + seismograf + keputusan) | **Sangat tinggi** — aksi fisik, lucu, penonton ikut menyemangati | **Sangat tinggi** — tak ada booth lain yang "mengguncang gunung 3D" | Tinggi — 4 level + tindakan + KRB dari materi resmi | Sedang, bisa dipangkas |
| B. Jodoh Gunung (swipe matchmaking) | Tinggi — photogenic, viral | Tinggi — nyeleneh | Rendah–sedang, cenderung permukaan | Rendah |
| C. Gacha Tas Siaga (mesin kapsul) | Sedang–tinggi | Sedang | Tinggi — checklist | Rendah |
| D. Gunung Misteri (tebak 3D) | Sedang — butuh tahu geografi | Sedang | Sedang | Rendah |

**Dipilih: A — Guncang Gunung**, karena satu-satunya konsep yang memakai tiga aset paling
kuat proyek ini sekaligus: **renderer 3D buatan sendiri**, **data 69 gunung api nyata**,
dan **materi edukasi resmi PVMBG/BNPB** — dengan interaksi fisik yang bikin orang berhenti
dan menonton. B dan C tetap bisa jadi fitur pendamping setelah pameran.

---

## 3. Prinsip & Batas Nada

1. **Simulasi, bukan ramalan.** UI menyatakan jelas: ini simulasi; status asli dari MAGMA/PVMBG.
2. **Tidak bercanda soal korban.** Lucunya ada pada aksinya (menggoncang mouse), bukan
   pada bencana. Tidak ada animasi "letusan meriah" dengan korban/kerusakan.
3. **Belajar sambil kalah.** Jawaban salah tetap menampilkan jawaban benar + alasan singkat
   (bahasa diambil/diselaraskan dengan `EducationData` yang sudah ada).
4. **Sekali lihat langsung paham.** Instruksi 1 baris, tombol/target besar, font besar,
   kontras tinggi, terbaca dari 1,5 m.
5. **Tidak boleh gagal karena internet.** Semua yang tampil di panggung memakai bundel aset
   lokal; data live hanya memperkaya ticker.
6. **Antrean lancar.** Reset otomatis antar pengunjung; tidak ada login; nama cukup 3 inisial.

---

## 4. Alur Layar (state machine)

```
ATTRACT (idle, loop)
  │ klik / gerak mouse
  ▼
PILIH GUNUNG (5 kartu gunung panggung, tampil status ASLI hari ini)
  │
  ▼
GONCANG!  ──▶  KEPUTUSAN (muncul saat naik ke Level II, III, IV)
  ▲                 │ jawab (benar/salah + alasan 2 dtk)
  └─────────────────┘ lanjut goncang sampai Level IV
  │
  ▼
HASIL (poin, waktu, gelar, inisial arcade 3 huruf, ringkasan jawaban)
  │ idle 30 dtk / "Papan Rekor"
  ▼
PAPAN REKOR lokal (top 8)  ──idle 20 dtk──▶  ATTRACT (sesi direset)
```

### 4.1 ATTRACT
- Relief 3D gunung berputar pelan + drape KRB; judul besar **GUNCANG GUNUNG!**;
  instruksi "Gerakkan mouse kiri-kanan sekuatnya — klik untuk mulai".
- Ticker status nyata: "Hari ini: Level III — Semeru · Level II — …" (dari snapshot/live).
- Social proof: "23 orang sudah mencoba hari ini" · "Rekor: 1.450 — RIN · 11,8 dtk".

### 4.2 PILIH GUNUNG
5 kartu: **Merapi, Semeru, Anak Krakatau, Rinjani, Sinabung** — nama, provinsi, elevasi,
dan **status asli hari ini** (badge level dari palette aplikasi). Klik = mulai.

### 4.3 GONCANG! (inti)
- **Input**: gerakan pointer horizontal (mouse/trackpad) di seluruh area layar; total
  jarak tempuh mengisi **meter aktivitas seismik 0–100%**. Ada **peluruhan 11%/detik**
  bila berhenti — harus terus menggoncang. Fallback: tombol panah kiri-kanan / spasi
  berulang, dan sentuhan (drag bolak-balik).
- **Efek per tingkat meter** (`levelThresholds`: 25% / 60% / 100%):
  - Gunung membesar (displacement puncak dari `TerrainGeometry.modelZ`) dan warnanya
    menghangat; jumlah partikel abu naik.
  - Kamera bergetar (jitter yaw/pitch/zoom makin besar) — murah, tanpa rebuild mesh.
  - **Seismograf** di sepanjang bawah layar menggambar getaran nyata dari gerakan
    pemain; amplitudo & frekuensi naik seiring level.
  - Badge Level I (hijau) → II (kuning) → III (oranye) → IV (merah) di kanan atas.
- **Keputusan di tiap kenaikan level** (II, III, IV): overlay "KEPUTUSAN PETUGAS",
  1 pertanyaan pilihan ganda, jendela jawab 10 detik. Meter & waktu goncang dibekukan
  selama menjawab (pembaca lambat tidak dihukum). Benar = +300; salah = 0, tetap lanjut
  setelah menampilkan jawaban benar + 1 baris alasan bersumber PVMBG/BNPB.
- **Level IV**: layar bergetar hebat, badge merah AWAS, awan abu naik, lalu overlay
  penutup: *"Ini simulasi. Di dunia nyata, status ditetapkan PVMBG dari pengamatan
  seismik dan visual — bukan dari satu goncangan."* → lanjut ke HASIL.

### 4.4 HASIL
- Poin besar, waktu goncang, gelar, inisial arcade 3 huruf (bisa diketik dari keyboard
  atau dipilih dengan mouse), ringkasan 3 keputusan (✓/✗ + alasan).
- Tombol: **Main lagi** (pilih gunung lain) dan **Papan Rekor**; hitungan mundur 30 dtk
  terlihat → otomatis ke PAPAN REKOR.

### 4.5 PAPAN REKOR
- Top 8 lokal perangkat: inisial, skor, waktu, gunung, kapan ("2 menit lalu").
- Kembali ke ATTRACT setelah 20 dtk.

---

## 5. Aturan Skor (parameter awal, semua di satu berkas + tes)

```
benar            : 0–3  (jawaban keputusan yang benar)
poinKeputusan    : 300 × benar                        (maks 900)
bonusKecepatan   : 600 × (1 − clamp(detikGoncang / 35, 0, 1))   (maks 600)
SKOR             : poinKeputusan + bonusKecepatan     (maks 1500)
```

| Gelar | Skor |
|---|---|
| Master Siaga | ≥ 1300 |
| Ahli Siaga | 1000–1299 |
| Penjaga Siaga | 600–999 |
| Relawan Siaga | < 600 |

- `detikGoncang` hanya menghitung waktu saat pemain digoncang (bukan waktu menjawab).
- Papan rekor diurutkan: skor ↓, lalu `detikGoncang` ↑.
- Konstanta permainan (ambang level, laju isi per piksel, peluruhan, jendela jawab)
  dikumpulkan di `exhibit_config.dart` agar bisa disetel saat uji coba kering.

### Bank keputusan (disusun dari `EducationData`)
Satu pertanyaan per level, ambil dari materi yang sudah ada (tanpa klaim baru):

| Naik ke | Fokus pertanyaan | Sumber materi |
|---|---|---|
| Level II — Waspada | Makna & batas aman: boleh mendaki? | `ed-01`, `ed-04` |
| Level III — Siaga | Yang harus disiapkan/dilarang saat Siaga | `ed-01`, `ed-03`, `ed-04` |
| Level IV — Awas | Tindakan pertama & barang wajib | `ed-01`, `ed-03`, `ed-07` |

Teks jawaban & alasan menyalin kalimat resmi dari `EducationData` bila memungkinkan,
dan tiap overlay mencantumkan baris sumber kecil: "Sumber: PVMBG / BNPB".

---

## 6. Ketahanan Pameran (wajib)

### 6.1 Bundel offline (tanpa jaringan)
Dibuat **sekarang, saat internet tersedia**, lewat skrip `tool/build_exhibit_assets.py`:

| Aset | Isi | Perkiraan ukuran |
|---|---|---|
| `assets/exhibit/volcanoes.json` | Snapshot daftar 69 gunung + level + waktu lapor | ±40 KB |
| `assets/exhibit/terrain/<id>.bin` + `.json` | Grid elevasi 5 gunung panggung (30 km, kualitas rendah 88×88 Float32 + metadata) | ±32 KB × 5 |
| `assets/exhibit/krb/<id>.json` | Poligon KRB 5 gunung (dari `backend/data/krb/`) | ±100–700 KB total |
| `assets/exhibit/questions.json` | 3 keputusan + alasan + sumber | ±5 KB |

Layar panggung **selalu** membaca bundel ini (cepat, deterministik, tanpa loading);
ticker di ATTRACT mencoba data live dan jatuh mulus ke snapshot.

### 6.2 Performa
- Render 3D panggung memakai grid 88 (kualitas rendah) + `stride: 2` saat intens
  goncangan (pola yang sudah dipakai `terrain_3d_canvas.dart`); target ≥ 45 fps di
  laptop booth.
- Partikel abu & seismograf digambar dengan satu `CustomPainter` per jenis; tanpa paket
  dependensi baru (tanpa `confetti`, tanpa audio plugin di inti).

### 6.3 Kiosk & operator
- Build flag: `--dart-define=EXPO=true --dart-define=KIOSK=true` → lokasi awal `/expo/attract`,
  tanpa bottom nav, kursor autohide saat idle.
- **Menu operator**: tahan logo di pojok kiri-atas 3 detik → PIN (default `2468`) →
  Reset papan rekor · Reset statistik pengunjung · Tutup.
- Statistik lokal: jumlah pengunjung sesi hari ini, jumlah per gunung, rekor terbaik.
- **Suara (opsional, stretch):** gemuruh rendah saat goncang & sirine Level IV. Bila
  waktu habis, dilewati (default mute); operator bisa menyalakan.

### 6.4 Tone & keselamatan data
- Tidak ada perubahan pada data/endpoint backend. Snapshot adalah salinan statis.
- Disclaimer di HASIL dan layar Tentang: simulasi edukasi, bukan sistem peringatan dini.

---

## 7. Struktur Teknis

```
lib/features/expo/
  data/
    exhibit_assets.dart        # loader bundel aset (rootBundle + cache memori)
    exhibit_config.dart        # semua konstanta permainan
    exhibit_models.dart        # StageVolcano, DecisionQuestion, ScoreResult, LeaderEntry
    decision_bank.dart         # 3 keputusan dari materi EducationData
  domain/
    shake_engine.dart          # akumulasi gerakan → meter aktivitas (fungsi murni)
    expo_scoring.dart          # skor, gelar, urutan papan rekor (fungsi murni)
  providers/
    expo_providers.dart        # aset, sesi permainan, papan rekor, statistik, operator
    expo_idle_provider.dart    # attract ↔ sesi (timer idle, reset otomatis)
  screens/
    expo_attract_screen.dart
    expo_volcano_pick_screen.dart
    expo_shake_screen.dart     # inti: 3D + seismograf + keputusan + hasil
    expo_leaderboard_screen.dart
  widgets/
    seismograph_painter.dart
    ash_painter.dart
    level_badge_overlay.dart
    decision_overlay.dart
    expo_result_card.dart
    initials_picker.dart
    operator_sheet.dart
    shake_terrain.dart         # bungkus TerrainGeometry: displacement puncak + warna
```

**Rute** (di luar shell, seperti `/map/3d/:id`): `/expo/attract`, `/expo/pilih`,
`/expo/goncang/:id`, `/expo/papan`.
**Kunci storage**: `siaga_gunung_expo_leaderboard`, `siaga_gunung_expo_stats`,
`siaga_gunung_expo_operator`, `siaga_gunung_expo_audio`.
**Integrasi tanpa merusak**: kartu "GUNCANG GUNUNG!" di Beranda (aditif) + item sidebar
desktop; fitur lama (daftar, peta, 3D, edukasi, checklist) tidak diubah.

**Tidak ada paket baru di `pubspec.yaml`.** Semua animasi/partikel/seismograf ditulis
dengan `CustomPainter` + `AnimationController`.

---

## 8. Rencana Kerja 1 Hari (urutan ketat + daftar potong)

**Blok 1 — Aset & fondasi (pagi)**
Skrip bundel aset (5 gunung: DEM + KRB + snapshot daftar) → verifikasi ukuran & isi →
loader aset → model + `shake_engine` + `expo_scoring` + tes unit → rute & flag EXPO.

**Blok 2 — Inti permainan (siang)**
Layar GONCANG: pasang `Terrain3DCanvas`/painter dengan geometri ber-displacement,
input pointer + keyboard/touch, meter aktivitas, seismograf, partikel abu, kamera
bergetar, ambang level, overlay keputusan, transisi Level IV → HASIL.

**Blok 3 — Keliling sesi (sore)**
ATTRACT + ticker, pilih gunung, HASIL + inisial arcade + ringkasan jawaban, papan
rekor lokal, statistik, timer idle & reset otomatis, menu operator + PIN.

**Blok 4 — Uji coba kering & build (malam)**
Tes widget alur penuh (attract → pilih → goncang → 3 keputusan → hasil → papan),
main 10 sesi berturut-turut (cek reset & memori), uji 1366×768 & 1920×1080, uji mode
offline (matikan jaringan), build `flutter build web --release --dart-define=EXPO=true`,
tulis `docs/RUNBOOK_PAMERAN.md`, perbarui README/MILESTONES.

**Daftar potong bila waktu mepet (urutan dipotong dari bawah):**
1. Suara (sudah opsional) →
2. Inisial arcade (ganti "Pengunjung #N") →
3. Displacement/warna puncak (cukup kamera bergetar + seismograf) →
4. Animasi partikel abu (cukup overlay warna) →
5. Pilih gunung (kunci 1 gunung: Merapi) — **jangan potong** offline, keputusan, papan rekor.

---

## 9. Acceptance Criteria (Definition of Done Expo)

- [x] Mode `EXPO=true` membuka `/expo/attract` layar penuh tanpa bottom nav.
- [x] Alur lengkap satu sesi (attract → pilih → goncang → 3 keputusan → hasil →
      papan rekor → attract) berjalan mulus, ±30–90 detik, tanpa menyentuh keyboard
      (mouse saja; keyboard hanya fallback opsional).
- [x] Layar berfungsi penuh **tanpa jaringan**: gunung, terrain 3D, KRB, soal, papan rekor.
- [x] Peluruhan meter membuat pemain harus menggoncang terus; keyboard (spasi/panah)
      berfungsi sebagai fallback (teruji widget test); sentuh memakai jalur pointer yang
      sama namun belum diuji di perangkat sentuh asli.
- [x] Skor & gelar sesuai rumus, maks 1500, teruji unit; papan rekor top 8 lokal terurut benar.
- [x] Reset otomatis bekerja: idle di hasil 30 dtk → papan rekor → 20 dtk → attract bersih.
- [x] Menu operator (PIN) bisa reset papan rekor & statistik.
- [x] Terbaca & tanpa overflow di 1366×768 dan 1920×1080 (diverifikasi di Chrome untuk
      attract/pilih/goncang/hasil/papan). Sesi baru selalu mulai bersih dari 0% (widget
      test); simulasi 10 sesi penuh di browser belum dijalankan literal — papan rekor
      diuji dengan 12 entri berurutan dan reset operator terverifikasi.
- [x] Tes Flutter lama (65) tetap lulus + ≥12 tes baru untuk `shake_engine`, `expo_scoring`,
      bank keputusan, dan alur layar.
- [x] `flutter build web --release` dengan flag EXPO berhasil; runbook pameran tersedia.

---

## 10. Risiko & Mitigasi

| Risiko | Mitigasi |
|---|---|
| Pointer mentok di tepi layar | Seluruh layar = area goncang; jarak tempuh diakumulasi; fallback spasi/panah & sentuh |
| Booth PC lambat / fps drop | Grid 88, `stride: 2` saat intens, partikel digambar murah; target 45 fps |
| Wifi venue mati | Bundel offline wajib; aset panggung tidak pernah dari jaringan |
| Nada dianggap meremehkan bencana | Disclaimer simulasi, tanpa korban/kerusakan, jawaban dari materi resmi, nada tenang |
| Waktu pengerjaan mepet | Daftar potong §8; kerjakan offline + keputusan + papan rekor lebih dulu |
| Pengunjung bingung harus apa | Instruksi 1 baris + animasi "contoh gerakan mouse" di layar pilih pertama kali |
| Layar tertidur/kiosk keluar | Runbook: mode kiosk browser, fullscreen, pengaturan sleep |

---

## 11. Runbook Singkat Hari-H (detail menyusul di `docs/RUNBOOK_PAMERAN.md`)

1. Buka Chrome mode kiosk ke URL build (`--kiosk --app=<url>`), pastikan fullscreen.
2. Matikan sleep layar; colok mouse & keyboard cadangan.
3. Aplikasi terbuka di ATTRACT. Uji 1 sesi penuh. Tekan tombol "Reset" di menu operator.
4. Bila jaringan mati: aplikasi tetap jalan (bundel lokal); ticker menampilkan snapshot.
5. Ganti PIN operator bila perlu; catat statistik pengunjung di akhir pameran.

---

## 12. Catatan Implementasi (M16 selesai)

- **Aset offline** (`assets/exhibit/`, 272 KB): snapshot 69 gunung, 5 grid terrain
  88×88 (30 km), poligon KRB 5 gunung, manifest. Bangun ulang:
  `python3 tool/build_exhibit_assets.py`.
- **Kode**: `lib/features/expo/` (data, domain, providers, screens, widgets); rute
  `/expo/*` di luar shell; flag `EXPO`/`KIOSK` di `ExhibitConfig`.
- **Rencana vs hasil**: seluruh blok §8 dikerjakan. Yang dipotong hanya **suara**
  (memang opsional). Inisial arcade, displacement puncak + warna panas, partikel abu,
  dan pilih gunung semuanya masuk.
- **Tes**: 39 tes Flutter baru (engine, skor, bank keputusan, aset, alur widget,
  persistensi papan rekor); total **109 tes Flutter** lulus; `flutter analyze` bersih.
- **Revisi responsif (setelah uji pengguna)**: semua layar expo kini responsif untuk
  ponsel (diuji 390×844 di Chrome dan widget test), termasuk attract, pilih gunung,
  goncang + keputusan, hasil + inisial, dan papan rekor. Navigasi kembali ke Beranda:
  tombol "Beranda" di attract (build non-kiosk), ikon home di layar pilih, dan menu
  operator "Buka Beranda aplikasi" (juga di build kiosk).
- **Verifikasi browser (Chrome headless 1366×768)**: attract → pilih Merapi → goncang
  (Level II & III; benar dan timeout) → Level IV → hasil skor 600 (2/3 benar) → inisial
  → papan rekor. Navigasi & permainan berjalan **tanpa satu pun request jaringan**
  setelah halaman terbuka; tangkapan layar ada di `shots/expo_*.png`.
- **Build**: `flutter build web --release --dart-define=EXPO=true --dart-define=KIOSK=true`
  berhasil (`build/web/`).
