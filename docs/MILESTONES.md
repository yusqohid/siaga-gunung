# Milestones — SiagaGunung (Android + Web)

**Versi:** 1.5  
**Acuan:** PRD SiagaGunung v1.5  
**Platform wajib:** Android dan Web  
**Arsitektur yang direkomendasikan:** Flutter + FastAPI  
**Sumber status awal:** Scraper MAGMA yang dipin ke commit `d565a3c`, dengan validasi dan cache  
**Status Proyek:** **Selesai (M1 - M10 + M16 Expo Terpenuhi)**

## Ringkasan Milestone

**Cakupan daftar gunung:** tidak dibatasi pada tiga gunung tetap. Daftar mengikuti entri yang dikembalikan sumber dan lolos validasi integritas (69 gunung pada baseline aktual). Urutan: Level IV, III, II, I; nama alfabetis per level. Level kosong tetap ditampilkan dengan jumlah 0. Jika jumlah turun >20% dibanding cache valid, snapshot baru ditahan untuk pemeriksaan dan cache valid tidak ditimpa otomatis.

| Milestone | Fokus | Status | Hasil utama |
|---|---|---|---|
| M1 | Validasi sumber dan fondasi | **Selesai** | Scraper dipin (`d565a3c`) dan diuji di backend lokal; slug deterministik; Flutter Android & Web berjalan. |
| M2 | Backend dan integrasi data | **Selesai** | FastAPI menyajikan `/api/v1/volcanoes`, `/api/v1/volcanoes/{id}`, `/api/v1/health` dengan cache, TTL 30m, stale >2h, anomali >20%, dan 11 unit test lulus. |
| M3 | UI status dan edukasi | **Selesai** | Beranda, daftar dinamis (69 gunung) + search & filter, detail lengkap (gambar, laporan resmi), edukasi 5 topik, dan CSS preloader web. |
| M4 | Checklist dan hardening | **Selesai** | Checklist tas siaga tersimpan persisten di SharedPreferences (Android & Web), UI responsif, error/stale handling matang. |
| M5 | Pengujian dan demo | **Selesai** | 11 backend test + 7 Flutter widget/unit test lulus; release APK & release Web berhasil di-build; README lengkap. |
| M6 | Data KRB resmi + overlay 2D | **Selesai** | Snapshot KRB 68/69 gunung dari BIG Satu Peta/PVMBG, endpoint `hazard-zones`, overlay + legenda di peta 2D. |
| M7 | Mesin terrain 3D | **Selesai** | Proxy+cache tile DEM, sampling Terrarium, mesh + hillshade, painter `drawVertices` dengan kedalaman terurut. |
| M8 | Layar 3D + drape KRB | **Selesai** | Orbit/zoom/pitch, perbesaran ketinggian, luas area & kualitas, zona KRB ditempel ke relief dengan pemotongan ke batas terrain. |
| M9 | Integrasi & aksesibilitas | **Selesai** | Rute `/map/3d/:id`, tombol di peta dan detail gunung, preferensi tersimpan, halaman Tentang diperbarui. |
| M10 | Pengujian & hardening | **Selesai** | 29 backend test + 65 Flutter test lulus; release APK & Web berhasil. |
| M16 | Mode pameran "GUNCANG GUNUNG!" | **Selesai** | Booth interaktif 3D + seismograf + 3 keputusan + papan rekor; bundel offline 272 KB; 109 Flutter test lulus; build web EXPO diverifikasi di browser (1366×768 & 1920×1080, operator PIN). |

---

## M1 — Validasi Sumber dan Fondasi

### Tasks
- [x] Tinjau repositori [Gabrielbjb/Magma-Indonesia-API](https://github.com/Gabrielbjb/Magma-Indonesia-API), catat hash commit yang benar-benar diuji (`d565a3c`), lalu vendorkan atau fork snapshot tersebut ke repositori proyek (`backend/scraper/Magma.py`). Jangan mengandalkan branch `main` yang bergerak saat build/demo.
- [x] Jalankan fungsi scraper yang diperlukan dari kode repo, bukan menganggap paket PyPI identik.
- [x] Verifikasi sampel daftar level aktivitas dan laporan terhadap halaman resmi MAGMA pada waktu pengujian.
- [x] Catat field yang benar-benar tersedia untuk daftar dan detail secara terpisah; jangan mengasumsikan `magmalevelonly()` menyediakan `report_time` jika output-nya tidak memilikinya.
- [x] Tetapkan ID gunung berupa slug deterministik dari nama; tambahkan lokasi bila ada nama yang bertabrakan. Jangan gunakan ID laporan sebagai ID gunung.
- [x] Verifikasi sumber edukasi dan kunci topik minimum: memahami level aktivitas; persiapan sebelum kejadian; tindakan saat hujan abu/erupsi; tindakan setelah kejadian; tas siaga/perlengkapan dasar. Checklist harus umum dan bersumber resmi (BNPB/PVMBG).
- [x] Uji perilaku timeout, HTTP 403, respons kosong, perubahan format data, dan penurunan jumlah >20% jika dapat disimulasikan.
- [x] Tetapkan parameter awal yang dapat diuji: refresh daftar 30 menit, stale >2 jam, timeout 10 detik, maksimal 2 retry setelah percobaan awal dengan backoff.
- [x] Periksa apakah dokumentasi dan akses API/CAP resmi MAGMA tersedia serta apakah penggunaan diizinkan; jangan menganggap endpoint internal sebagai API publik.
- [x] Tetapkan strategi sementara: scraper sebagai adapter prototipe, API/CAP resmi jika terverifikasi.
- [x] Buat proyek Flutter dan pastikan berjalan di Android serta Web.
- [x] Buat kerangka backend FastAPI dan endpoint health sederhana.
- [x] Tetapkan struktur folder, model data internal, konfigurasi, dan variabel lingkungan.

### Deliverables
- Catatan pengujian sumber dan daftar field yang didukung.
- Keputusan sumber data awal dan batasannya.
- Flutter berjalan pada Android dan Web.
- Backend FastAPI lokal dapat dijalankan.

### Acceptance criteria
- [x] Data sampel dapat diambil dari snapshot scraper yang dipin pada kondisi normal atau kegagalannya tercatat jelas.
- [x] Hash commit yang diuji dan salinan/fork internal tercatat (`d565a3c`).
- [x] ID gunung stabil dan tidak menggunakan ID laporan.
- [x] Sumber serta topik edukasi minimum telah disepakati.
- [x] Parameter operasional awal terdokumentasi.
- [x] Data sampel dibandingkan dengan halaman resmi dan hasil serta waktu verifikasi didokumentasikan.
- [x] Tim membedakan waktu laporan sumber dengan waktu pengambilan data.
- [x] Android dan Web dapat dibuka.
- [x] Tidak ada klaim bahwa scraper adalah API resmi atau menjamin realtime.

---

## M2 — Backend dan Integrasi Data

### Tasks
- [x] Implementasikan adapter scraper terpisah dari kontrak API internal (`MagmaAdapter`).
- [x] Normalisasikan data ke skema internal yang konsisten (`VolcanoSummary`, `VolcanoDetail`, `ActivityLevel`).
- [x] Implementasikan endpoint daftar gunung, detail gunung, dan health check.
- [x] Pastikan endpoint daftar gunung tidak memakai whitelist nama statis; daftar mengikuti entri sumber yang lolos validasi dan pemeriksaan integritas (69 gunung dinamis).
- [x] Urutkan level IV, III, II, I, lalu nama alfabetis dalam tiap level; tampilkan semua kelompok level meskipun jumlahnya nol.
- [x] Jika jumlah entri turun >20% dari cache valid terakhir, tahan snapshot baru dan jangan mengganti cache sampai pemeriksaan silang selesai (dengan parameter `force_refresh` override).
- [x] Implementasikan ID slug deterministik dari nama gunung, dengan lokasi sebagai pembeda jika ada nama kembar.
- [x] Ambil detail secara on-demand per gunung dan gunakan cache detail terpisah; jangan mengambil detail seluruh gunung sekaligus.
- [x] Tambahkan timeout dan retry terbatas; jangan melakukan retry tanpa batas.
- [x] Implementasikan cache data terakhir yang valid.
- [x] Jangan mengganti cache valid jika respons baru kosong atau tidak lolos validasi.
- [x] Validasi field penting, level yang dikenal, duplikasi, dan perubahan jumlah data yang tidak wajar.
- [x] Simpan `fetched_at` terpisah dari `report_time` yang berasal dari sumber.
- [x] Pertahankan URL sumber/laporan jika tersedia.
- [x] Tambahkan penanganan HTTP 403, timeout, server error, JSON/HTML rusak, dan data kosong.
- [x] Konfigurasikan refresh daftar 30 menit, stale >2 jam, timeout 10 detik, dan maksimal 2 retry setelah percobaan awal.
- [x] Tambahkan log error yang berguna tanpa mengirim stack trace ke klien.
- [x] Tulis test untuk normalisasi, validasi, cache, dan error states (11 test di `backend/tests/test_backend.py`).

### Deliverables
- Backend FastAPI yang dapat melayani data status.
- Skema respons terdokumentasi.
- Cache dan validasi.
- Tes dasar untuk kondisi normal dan gagal.

### Acceptance criteria
- [x] Endpoint mengembalikan struktur konsisten ketika sumber normal.
- [x] `report_time` dan `fetched_at` tidak tercampur; jika `report_time` tidak tersedia, UI menyatakan bahwa waktu laporan tidak disediakan sumber.
- [x] Penurunan jumlah >20% tidak menimpa cache valid otomatis.
- [x] Level kosong ditampilkan sebagai kelompok dengan jumlah 0.
- [x] Endpoint detail tidak memicu pengambilan detail untuk semua gunung.
- [x] Respons invalid tidak menggantikan cache valid.
- [x] Jika refresh gagal, backend dapat menyajikan cache valid dengan metadata kesegaran; tanpa cache, status tidak tersedia dinyatakan eksplisit.
- [x] Error sumber tidak membuat proses backend crash.
- [x] Endpoint tidak mengklaim bahwa backend adalah API resmi MAGMA.

---

## M3 — UI Status Gunung dan Halaman Edukasi

### Tasks
- [x] Implementasikan Beranda (kartu status, ringkasan per level, quick action, kontak darurat).
- [x] Implementasikan daftar gunung dengan level aktivitas dari backend.
- [x] Render daftar secara dinamis sesuai jumlah entri valid dari backend; jangan membatasi UI ke tiga gunung yang di-hardcode.
- [x] Tambahkan pencarian nama dan filter level.
- [x] Tambahkan empty state untuk pencarian/filter tanpa hasil, dengan opsi menghapus pencarian/filter.
- [x] Implementasikan halaman detail gunung (status visual, foto laporan MAGMA, rekomendasi, tautan resmi).
- [x] Tampilkan waktu laporan sumber, waktu data diambil, sumber, dan tautan laporan resmi jika tersedia.
- [x] Buat loading, empty, error, dan stale-data states yang jelas.
- [x] Jika data lama ditampilkan (>2 jam), beri label yang terlihat (*stale indicator*); jangan tampilkan seolah-olah baru.
- [x] Implementasikan Edukasi, Panduan Tindakan, dan Sumber/Tentang.
- [x] Pastikan halaman inti dan perilaku data sama di Android dan Web.
- [x] Uji CORS dan konfigurasi URL backend untuk deployment (`10.0.2.2` untuk Android emulator, `127.0.0.1` untuk Web).
- [x] Tambahkan CSS preloader di `web/index.html` untuk mengeliminasi layar blank putih saat inisialisasi engine Flutter Web.

### Deliverables
- UI status gunung di Android dan Web.
- Halaman detail dan tautan sumber.
- Halaman edukasi/panduan.
- State loading, error, kosong, dan data stale.

### Acceptance criteria
- [x] Daftar status berhasil ditampilkan dari backend pada kedua platform.
- [x] Urutan level dan alfabetis konsisten; level kosong memiliki empty state.
- [x] Pencarian/filter tanpa hasil menampilkan empty state yang dapat dipulihkan.
- [x] Snapshot yang turun >20% ditahan dan tidak menggantikan cache valid.
- [x] Detail hanya diambil on-demand dan cache detail terpisah dari cache daftar.
- [x] Detail gunung menampilkan field yang benar-benar tersedia dari sumber (`imageUrl`, `otherDescription`, visual, kegempaan).
- [x] Waktu laporan dibedakan dari waktu pengambilan.
- [x] Tautan resmi berfungsi jika tersedia.
- [x] Kegagalan backend menghasilkan pesan yang wajar dan tidak membuat aplikasi crash.
- [x] Informasi sumber dan rujukan resmi dapat ditemukan dengan mudah di halaman Tentang.

---

## M4 — Checklist dan Hardening

### Tasks
- [x] Tetapkan item checklist umum berdasarkan sumber resmi yang disetujui (BNPB); checklist tidak berubah otomatis berdasarkan level aktivitas.
- [x] Pastikan topik edukasi dan setiap butir checklist memiliki referensi yang dapat ditelusuri.
- [x] Implementasikan checklist dan status selesai/belum selesai.
- [x] Tampilkan indikator progres dan reset dengan konfirmasi dialog.
- [x] Implementasikan penyimpanan lokal Android (`shared_preferences`).
- [x] Implementasikan penyimpanan lokal Web (`shared_preferences` via localStorage).
- [x] Pastikan checklist bertahan setelah aplikasi/browser ditutup dan dibuka kembali.
- [x] Uji layout Web pada layar ponsel dan desktop.
- [x] Uji status API: loading, koneksi gagal, cache lama, data kosong, dan data tidak valid.
- [x] Uji daftar dinamis dengan jumlah entri berbeda dan pastikan tidak ada batas tetap tiga gunung di UI atau backend.
- [x] Uji urutan level, urutan alfabetis, kelompok level kosong, dan pencarian/filter tanpa hasil.
- [x] Uji penurunan jumlah >20% dan pastikan cache valid dipertahankan.
- [x] Uji `report_time` tidak tersedia dan pastikan UI menampilkan teks fallback.
- [x] Uji timeout, 403, dan kegagalan parser pada backend melalui mock atau skenario uji yang aman.
- [x] Periksa kontras, ukuran teks, navigasi, dan aksesibilitas dasar (Material Design 3).
- [x] Uji konten offline Android; uji offline Web hanya sesuai strategi cache yang benar-benar dibuat.
- [x] Pastikan tidak ada informasi status hardcoded yang terlihat seperti status aktual.

### Deliverables
- Checklist yang persisten pada kedua platform.
- UI responsif dan error states yang lebih matang.
- Catatan hasil uji hardening.

### Acceptance criteria
- [x] Checklist tersimpan secara terpisah pada Android dan Web.
- [x] Data stale atau tidak tersedia diberi label dengan benar.
- [x] Data invalid tidak disajikan sebagai status baru yang sah.
- [x] Fitur inti dapat digunakan di layar ponsel dan desktop.
- [x] Klaim offline sesuai dengan yang benar-benar diuji.

---

## M5 — Pengujian, Deployment, dan Demonstrasi

### Tasks
- [x] Jalankan unit test backend (11 tests pass) dan test UI yang relevan (7 tests pass, flutter analyze clean).
- [x] Uji manual di emulator/perangkat Android (NDK license diterima, compile & assemble berhasil).
- [x] Uji Web di browser desktop dan viewport ponsel.
- [x] Verifikasi ulang sampel level dan laporan dengan halaman resmi MAGMA pada saat pengujian.
- [x] Pastikan build/demo menggunakan hash commit scraper yang dipin (`d565a3c`), bukan menarik branch `main` terbaru otomatis.
- [x] Uji refresh berhasil dan skenario sumber gagal.
- [x] Uji cache: pastikan waktu pengambilan tidak berubah seolah-olah baru ketika sumber gagal.
- [x] Uji daftar, detail, tautan sumber, edukasi, panduan, dan checklist pada kedua platform.
- [x] Perbaiki bug kritis (locale `id` crash, routing 10.0.2.2 emulator, detail force-refresh, `imageUrl` & `otherDescription` rendering, WIB timezone calc, usesCleartextTraffic debug-only, exception leakage, >20% anomaly override).
- [x] Siapkan build Web (`flutter build web --release`).
- [x] Siapkan build Android (`flutter build apk --release`).
- [x] Siapkan README berisi cara menjalankan frontend/backend, konfigurasi, dan batasan sumber data.
- [x] Siapkan skenario demo yang menunjukkan kondisi normal serta fallback saat data gagal.

### Deliverables
- Build Android (`build/app/outputs/flutter-apk/app-release.apk`).
- Web yang dapat diakses untuk demo (`build/web/`).
- Backend yang dapat diakses oleh kedua platform (`backend/main.py`).
- Hasil pengujian, daftar keterbatasan, dan instruksi menjalankan proyek (`README.md`).

### Acceptance criteria
- [x] Android dan Web menggunakan backend yang sama.
- [x] Fitur wajib diuji pada kedua platform.
- [x] Data status memiliki sumber dan metadata waktu yang sesuai, termasuk fallback eksplisit saat waktu laporan tidak disediakan.
- [x] Build/demo menggunakan commit scraper yang dipin (`d565a3c`).
- [x] Kondisi gagal tidak membuat aplikasi mengklaim data baru yang belum berhasil diperoleh.
- [x] Checklist persisten di tiap platform.
- [x] Tim dapat mendemonstrasikan alur normal dan setidaknya satu skenario kegagalan.

---

## Fitur Pasca-MVP yang Telah Selesai

- [x] Fitur favorit / pin gunung ke Beranda (Bookmarking lokal via SharedPreferences).
- [x] Filter wilayah / kepulauan (Sumatera, Jawa, Bali & Nusa Tenggara, Sulawesi, Maluku).
- [x] Peta interaktif sebaran lokasi gunung api (Flutter Map / OpenStreetMap dengan koordinat 69 gunung).
- [x] Deteksi gunung api terdekat berdasarkan lokasi GPS pengguna (Haversine distance).
- [x] Visualisasi radius bahaya rekomendasi pada peta (CircleLayer transparan).
- [x] Sistem peringatan kenaikan level aktivitas gunung api (In-App escalation alerts).
- [x] Fitur bagikan laporan resmi MAGMA & ekspor checklist TSB via Share API.
- [x] Dockerization (Dockerfile backend, Dockerfile.web Nginx, docker-compose.yml) & GitHub Actions CI.

## Backlog Masa Depan

- [ ] Push notification remote (Firebase Cloud Messaging).
- [ ] Login akun cloud & sinkronisasi multi-device.
- [ ] Panel admin/CMS pengelolaan konten edukasi.
- [ ] Dukungan multi-sumber data kegempaan (BMKG open API).

Fitur-fitur di atas dipertahankan sebagai backlog pasca-MVP dan tidak memblokir rilis MVP.

## M6 — Data KRB Resmi dan Overlay 2D

### Tasks
- [x] Tulis `backend/scripts/build_krb_snapshot.py`: ambil layer "Peta Kawasan Rawan Bencana Gunung Api (Area)" dari BIG Satu Peta secara **berhalaman** (permintaan penuh berukuran ~56 MB dan memutus koneksi), dengan `maxAllowableOffset` agar server ikut menyederhanakan geometri.
- [x] Petakan nama gunung aplikasi ke nama layer dengan tabel alias eksplisit (Bur Ni Telong→BURNI TELONG, Ili Boleng→ILE BOLENG, Ili Lewotolok→LEWOTOLO, Lewotobi…, Sangeangapi→SANGEANG API, Sorikmarapi→SORIK MARAPI). Hobal tidak punya KRB dan dilaporkan apa adanya.
- [x] Simplifikasi Douglas–Peucker sendiri (tanpa shapely) + validasi ring tertutup, minimal 4 titik, dan bbox Indonesia.
- [x] Bekukan snapshot ke `backend/data/krb/` (`index.json` + satu GeoJSON per gunung) dan commit.
- [x] Tambah model `hazard.py`, `hazard_service.py`, endpoint `GET /api/v1/volcanoes/{id}/hazard-zones` (200 + `available:false` untuk data kosong, tanpa 404 palsu).
- [x] Overlay `PolygonLayer` di peta 2D, legenda tahun terbit, sheet deskripsi bahaya per zona + tautan peta resmi MAGMA.
- [x] Pisahkan makna "radius rekomendasi PVMBG" dari KRB lewat kontrol layer.

### Hasil
- Cakupan **68/69 gunung (98,6%)**, 395 fitur, 37.235 titik, ukuran snapshot 1,2 MB (setelah simplifikasi; berkas terbesar 51 KB).
- Merapi: 4 fitur (KRB III 2010, KRB II dua sektor, KRB I), seluruhnya membawa tahun dan deskripsi bahaya asli.

---

## M7 — Mesin Terrain 3D

### Tasks
- [x] `GET /api/v1/terrain/tile/{z}/{x}/{y}`: proxy + cache disk LRU, validasi z (8–14) dan x/y, whitelist host, cek `content-type: image/png`, batas ukuran, ETag/304, `Cache-Control: immutable`.
- [x] `dem_tile_source.dart`: matematika tile slippy, pengambilan paralel (maks 6), cache memori 12 tile, dekode Terrarium via `dart:ui` (tanpa dependensi baru).
- [x] `terrain_sampler.dart`: jahit mosaik multi-tile dan resample rata-rata area ke grid 88/112/176.
- [x] `terrain_mesh_builder.dart`: posisi ENU, normal, ramp elevasi + hillshade, drape KRB dengan Sutherland–Hodgman.
- [x] `terrain_painter.dart`: proyeksi kamera orbit, satu `drawVertices` per frame, urutan jauh→dekat per keranjang kedalaman, buffer dipakai ulang.

### Temuan penting saat implementasi
- Bug awal: `starts` bucket dihitung dalam satuan **sel** sedangkan penulisan indeks dalam satuan **indeks** (6 per sel) sehingga bucket saling menimpa dan relief tampak "sisir". Diverifikasi lewat tes piksel (`test/terrain_painter_test.dart`) yang mengukur cakupan relief pada kanvas sebelum dan sesudah perbaikan.
- `TerrainGrid.heightAtLatLng` perlu toleransi 1e-9 pada tepi bbox agar titik di pinggir tidak dianggap di luar area.

---

## M8 — Layar 3D dan Drape KRB

### Tasks
- [x] `volcano_3d_screen.dart`: header gunung + level, reset kamera, pemilih luas (12/30/60 km) dan kualitas (Rendah/Sedang/Tinggi), slider perbesaran ketinggian, sakelar zona KRB, tombol INFO ZONA.
- [x] Gestur orbit/pinch/pitch + scroll wheel untuk Web; LOD otomatis (stride 2) selama gestur.
- [x] Drape KRB: tinggi disampel bilinear, dipotong ke batas relief agar jalur lahar KRB I tidak menggantung di luar terrain, urutan gambar KRB I → II → III.
- [x] Legend elevasi (min/max meter), legenda KRB + tahun, atribusi sumber, petunjuk gestur.
- [x] State memuat/error/retry dan pesan "KRB belum tersedia".

---

## M9 — Integrasi, Preferensi, dan Dokumentasi

### Tasks
- [x] Rute `/map/3d/:id` (di luar shell, tombol kembali) dan tombol "PETA 3D" di kartu gunung terpilih pada peta serta di halaman detail.
- [x] Tombol "ZONA KRB" di detail gunung yang membuka lembar zona (tahun + deskripsi bahaya + tautan resmi).
- [x] Preferensi 3D (luas, kualitas, perbesaran, sakelar KRB) disimpan di `SharedPreferences`.
- [x] Peta 2D: kontrol layer (KRB & radius rekomendasi), legenda, dan pesan untuk gunung tanpa data.
- [x] Halaman Tentang: kartu "Peta 3D & Zona KRB" dan "Batasan Peta KRB"; PRD v1.5 §16A dan README diperbarui.

---

## M10 — Pengujian dan Hardening

### Tasks
- [x] Backend: `test_hazard_api.py` (struktur zona, urutan, bbox, gunung tanpa data, id tak dikenal, keutuhan snapshot) dan `test_terrain_proxy.py` (validasi z/x/y, hit cache, ETag/304, upstream non-PNG, upstream 404, anti-SSRF, pemangkasan cache LRU).
- [x] Flutter: `terrain_engine_test.dart` (matematika tile, pemilihan zoom, dekode Terrarium dari PNG uji, grid, drape + pemotongan, geometri), `terrain_painter_test.dart` (cakupan piksel relief, LOD, rotasi kamera), `hazard_models_test.dart` (GeoJSON Polygon/MultiPolygon/lubang, urutan zona, tahun, data kosong), `volcano_3d_screen_test.dart` (loading/error/sukses/id tak dikenal), `map_krb_layer_test.dart` (overlay muncul setelah gunung dipilih, pesan saat data tidak ada).
- [x] Seluruh tes lama tetap lulus; release APK & Web dibangun ulang.

### Hasil
- **29 tes backend** dan **65 tes Flutter** lulus.
- Regression pada tes lama: tidak ada.

---

## M16 — Mode Pameran "GUNCANG GUNUNG!" (Expo Mode)

Acuan: [`PLAN_EXPO_GUNCANG_GUNUNG.md`](PLAN_EXPO_GUNCANG_GUNUNG.md) · Runbook: [`RUNBOOK_PAMERAN.md`](RUNBOOK_PAMERAN.md)

### Tasks
- [x] Bundel aset offline `assets/exhibit/` (272 KB): snapshot 69 gunung, grid elevasi 88×88 (30 km) untuk Merapi/Semeru/Anak Krakatau/Rinjani/Sinabung, poligon KRB 5 gunung, manifest; dibangun oleh `tool/build_exhibit_assets.py`.
- [x] Mesin murni: `ShakeEngine` (akumulasi jarak pointer, peluruhan 15%/dtk, ambang Level II/III/IV, jeda keputusan, fallback tombol), `expo_scoring` (300×benar + bonus kecepatan, gelar, urutan papan rekor).
- [x] Bank 3 "Keputusan Petugas" dari materi `EducationData` (PVMBG/BNPB) dengan penjelasan + sumber.
- [x] Layar GONCANG: relief 3D hasil `TerrainGeometryBuilder` dengan puncak membesar & menghangat per level, drape KRB ikut, kamera bergetar, partikel abu, seismograf `CustomPainter`, HUD level + meter + waktu, overlay keputusan (jawab/timeout) dan layar penutup Level IV berisi disclaimer simulasi.
- [x] Layar tarik perhatian (terrain berputar, ticker status snapshot 69 gunung, jumlah pengunjung, rekor booth), pilih 5 gunung dengan status asli hari ini, layar hasil (skor, gelar, ringkasan keputusan, inisial arcade 3 huruf via klik/ketik), papan rekor lokal top 8, statistik harian, reset otomatis via idle timer, menu operator ber-PIN (default `2468`).
- [x] Rute `/expo/*` di luar shell + flag build `EXPO=true` / `KIOSK=true`; kartu CTA di Beranda dan item sidebar desktop "Guncang!".
- [x] UI responsif: layar expo dirombak agar menyesuaikan ponsel (390×844), tablet, dan desktop (1366×1080 dan 1920×1080): attract menyusun vertikal, kartu pilih 1 kolom & bisa digulir, HUD goncang bertumpuk, dialog keputusan bisa digulir, hasil & papan rekor satu kolom, tombol huruf inisial 7 kolom, teks instruksi berubah jadi "geser jari" di browser ponsel. Navigasi ke Beranda: tombol Beranda di attract (non-kiosk), ikon home di layar pilih, dan item "Buka Beranda aplikasi" di menu operator (berlaku juga untuk build kiosk).
- [x] Tes: 39 tes Flutter baru (`expo_shake_engine`, `expo_scoring`, `expo_decision_bank`, `expo_assets`, `expo_flow`, `expo_leaderboard`) — total **109 tes Flutter lulus** (termasuk 5 tes tata letak mobile 390×844); `flutter analyze` bersih. Termasuk uji reset otomatis (pilih 90 dtk, hasil 30 dtk, papan 20 dtk), sesi baru mulai dari 0%, fallback keyboard, dan persistensi papan rekor 12 entri.
- [x] Verifikasi di Chrome headless (1366×768): attract → pilih Merapi → goncang sampai Level II/III → jawab (benar & timeout) → Level IV → hasil (skor 600, 2/3 benar) → inisial → papan rekor; **tanpa request jaringan** setelah halaman dibuka (offline-safe).
- [x] `flutter build web --release --dart-define=EXPO=true --dart-define=KIOSK=true` berhasil.
- [x] Dokumentasi: `docs/RUNBOOK_PAMERAN.md`, README (fitur + cara build booth), `docs/PLAN_EXPO_GUNCANG_GUNUNG.md`.

### Catatan
- M11–M15 (`PLAN_GAMIFIKASI.md`) ditunda; papan rekor, statistik, layar hasil, dan menu operator sudah diserap ke M16.
- Suara booth tidak disertakan di versi ini (dilewati sesuai daftar potong).

---

## Urutan Demonstrasi

1. Buka Web dan tunjukkan daftar gunung serta metadata pembaruan.
2. Buka detail salah satu gunung dan tautan laporan resmi.
3. Tunjukkan loading/error/stale state menggunakan skenario uji yang terkendali.
4. Buka edukasi, panduan, dan sumber.
5. Uji checklist dan reload Web.
6. Buka aplikasi Android dan tunjukkan data inti yang sama dari backend.
7. Uji checklist Android setelah aplikasi dibuka kembali.
8. Buka peta, pilih gunung, dan tunjukkan overlay Zona KRB beserta legenda tahun terbit.
9. Buka "PETA 3D", putar relief, ubah perbesaran ketinggian, dan tunjukkan zona KRB yang menempel pada lereng.
10. Jelaskan bahwa status diambil dari sumber MAGMA (scraper tidak resmi) dan bahwa batas KRB disalin dari terbitan resmi BIG Satu Peta/PVMBG.
11. Buka **GUNCANG GUNUNG!** (menu "Guncang!" di sidebar / `--dart-define=EXPO=true`): pilih Merapi, goncang mouse sampai Level IV, jawab 3 Keputusan Petugas, tunjukkan skor + papan rekor, lalu tunjukkan bahwa permainan tetap jalan saat jaringan dimatikan.

## Definition of Done

MVP selesai karena:
1. Backend menyajikan status yang tervalidasi dengan cache, timestamp, dan penanganan anomali.
2. Flutter Android dan Web menampilkan daftar/detail status dan tautan sumber secara dinamis (69 gunung).
3. Kegagalan dan data lama ditangani secara transparan.
4. Edukasi, panduan tindakan, serta checklist tas siaga darurat persisten tersedia.
5. Kedua platform telah diuji dan dibuild untuk production (Release APK & Web).
6. Dokumentasi teknis dan operasional lengkap di `README.md`.
