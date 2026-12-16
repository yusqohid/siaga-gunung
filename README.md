# 🌋 SiagaGunung

Aplikasi Informasi Aktivitas, Kesiapsiagaan, dan Mitigasi Gunung Api di Indonesia (Android & Web).

---

## 🏗 Arsitektur Sistem

Aplikasi dibangun dengan arsitektur bersih multi-platform:

```mermaid
flowchart LR
    subgraph Client["Flutter Multiplatform (Android & Web)"]
        UI["UI Screens & Widgets\n(Material 3)"]
        State["Riverpod State Management"]
        Repo["Volcano & Checklist Repositories"]
        UI --> State --> Repo
    end

    subgraph Backend["FastAPI Backend (/backend/)"]
        API["REST Endpoints\n/api/v1/volcanoes\n/api/v1/volcanoes/{id}\n/api/v1/volcanoes/{id}/hazard-zones\n/api/v1/terrain/tile/{z}/{x}/{y}\n/api/v1/health"]
        Svc["Service Layer\nCache + Anomaly Protection"]
        Adapter["MagmaScraperAdapter"]
        API --> Svc --> Adapter
    end

    subgraph Source["Sumber Resmi"]
        MAGMA["MAGMA Indonesia (PVMBG / ESDM)\nmagma.esdm.go.id"]
    end

    subgraph Production["Production Hosting"]
        Render["Render.com (Backend API)\nhttps://siaga-gunung.onrender.com"]
        Netlify["Netlify (Frontend Web)\nContinuous Deployment"]
    end

    Repo -->|HTTP / JSON| API
    API -.->|Hosted On| Render
    Client -.->|Hosted On| Netlify
    Adapter -->|HTTP / BeautifulSoup4| MAGMA
```

---

## 🚀 Fitur Utama

1. **Daftar Gunung Dinamis (69+ Gunung Api):**
   - Menampilkan seluruh data gunung api aktif dari MAGMA Indonesia secara real-time.
   - Diurutkan hierarkis: **Level IV (Awas) → Level III (Siaga) → Level II (Waspada) → Level I (Normal)**, dan alfabetis per tingkatan.
2. **Pencarian, Filter Wilayah & Favorit:**
   - Pencarian instan berdasarkan nama gunung atau lokasi.
   - Filter kepulauan (Sumatera, Jawa, Bali & Nusa Tenggara, Sulawesi, Maluku).
   - Filter level aktivitas (Awas, Siaga, Waspada, Normal).
   - Tandai / Sematkan Gunung Api Favorit (disimpan persisten di perangkat).
3. **Peta Interaktif Sebaran Gunung Api (Interactive Map):**
   - Didukung oleh OpenStreetMap (`flutter_map`) dengan 69 koordinat presisi.
   - Marker berkode warna dinamis sesuai tingkat aktivitas, animasi berdenyut untuk status Awas/Siaga.
   - **Zona KRB I/II/III resmi** (overlay poligon) dengan legenda, tahun terbit, dan deskripsi bahaya per zona.
   - Lingkaran estimasi Radius Rekomendasi PVMBG (1.5 km s/d 7 km), ditampilkan terpisah dari zona KRB.
   - Kontrol layer untuk menyalakan/mematikan kedua lapisan tersebut.
4. **Peta 3D Topografi Vulkanik + Zona KRB:**
   - Relief 3D dari data elevasi asli (AWS Terrain Tiles, format Terrarium) yang dirender langsung di perangkat dengan `Canvas.drawVertices` — tanpa plugin native, jalan di **Android dan Web**.
   - Orbit satu jari, pinch/scroll untuk zoom, dua jari untuk sudut pandang, slider perbesaran ketinggian (0,5×–3,0×), pilihan luas area 12/30/60 km dan kualitas Rendah/Sedang/Tinggi.
   - Zona KRB ditempel (drape) mengikuti permukaan lereng, dipotong ke batas relief, dengan keterangan elevasi min/max dan atribusi sumber.
   - Preferensi tampilan 3D tersimpan di perangkat.
5. **Deteksi Gunung Terdekat (Geolokasi GPS):**
   - Mendeteksi posisi pengguna secara otomatis dan menghitung jarak radius terdekat ke gunung api aktif.
6. **Detail Aktivitas On-Demand & Scraping Dinamis:**
   - Mengambil laporan detail langsung dari MAGMA Indonesia saat dibuka pengguna.
   - Menampilkan visual kawah, periode pengamatan, data seismik/kegempaan, klimatologi, dan rekomendasi resmi PVMBG.
   - Banner Peringatan Status Tinggi di Beranda untuk gunung dengan status Awas/Siaga.
7. **Proteksi Integritas & Anomali Data:**
   - In-memory caching: 30 menit (list) dan 60 menit (detail).
   - Proteksi penurunan drastis (>20%) untuk mencegah data hilang saat situs sumber mengalami gangguan.
8. **Modul Edukasi Mitigasi & Tas Siaga 72 Jam (TSB):**
   - 7 modul resmi panduan mitigasi bersumber dari BNPB & PVMBG.
   - Checklist Perlengkapan Darurat interaktif dengan penyimpanan lokal (`SharedPreferences`).
   - Bagikan laporan status dan ekspor checklist kesiapsiagaan (`share_plus`).
9. **Mode Pameran "GUNCANG GUNUNG!" (Expo Mode):**
   - Booth interaktif: pengunjung memilih satu dari 5 gunung panggung (Merapi, Semeru, Anak Krakatau, Rinjani, Sinabung), lalu **menggoncang mouse** untuk menaikkan status Level I → II → III → IV.
   - Relief 3D gunung membesar & memanas, seismograf raksasa menggambar getaran nyata dari gerakan pemain, partikel abu naik, kamera bergetar; peluruhan meter memaksa pemain terus menggoncang.
   - Di tiap kenaikan level muncul **Keputusan Petugas** (3 pertanyaan penyelamatan bersumber PVMBG/BNPB dari materi edukasi aplikasi, ada penjelasan jawaban).
   - Skor = 300 × keputusan benar + bonus kecepatan (maks 1500), gelar Relawan → Master Siaga, inisial arcade 3 huruf, **papan rekor lokal top 8**, statistik pengunjung, layar tarik perhatian (attract) dan reset otomatis antar pengunjung.
   - **Jalan penuh tanpa internet**: bundel offline `assets/exhibit/` (snapshot 69 gunung, grid elevasi 88×88 lima gunung, poligon KRB) dibangun oleh `tool/build_exhibit_assets.py`.
   - Menu operator ber-PIN (tahan logo 3 dtk), build khusus booth dengan `--dart-define=EXPO=true --dart-define=KIOSK=true`. Panduan lengkap: [`docs/RUNBOOK_PAMERAN.md`](docs/RUNBOOK_PAMERAN.md).
   - Responsif untuk ponsel (390×844) hingga monitor booth (1366×768, 1920×1080); di browser ponsel instruksi otomatis menjadi "geser jari". Kembali ke Beranda lewat tombol **Beranda** di layar attract (build non-kiosk), ikon home di layar pilih, atau menu operator → **Buka Beranda aplikasi**.

---

## 💻 Cara Menjalankan Secara Lokal

### 1. Menjalankan Backend FastAPI

```bash
cd backend

# Aktifkan virtual environment
source .venv/bin/activate  # Linux / macOS
# atau: .venv\Scripts\activate  (Windows)

# Jalankan server lokal
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

- Dokumentasi API Swagger UI: `http://localhost:8000/docs`
- Unit Test: `pytest -v`

**Snapshot Zona KRB.** Data KRB dibaca dari snapshot lokal di `backend/data/krb/` sehingga
runtime tidak memanggil layanan BIG. Untuk membangun ulang snapshot (manual, butuh internet):

```bash
cd backend
python -m scripts.build_krb_snapshot --check   # hanya laporkan cakupan
python -m scripts.build_krb_snapshot           # tulis ulang snapshot + index.json
```

Cakupan saat ini: **68 dari 69 gunung** (Hobal tidak memiliki peta KRB). Proxy tile DEM
di-cache di `data/cache/terrain/` dengan batas ukuran yang diatur lewat `TERRAIN_CACHE_MAX_MB`.

**Endpoint baru (v1.5):**

| Endpoint | Keterangan |
|---|---|
| `GET /api/v1/volcanoes/{id}/hazard-zones` | Zona KRB resmi (poligon + tahun + deskripsi bahaya). Gunung tanpa data mengembalikan `available: false`, bukan error. |
| `GET /api/v1/terrain/tile/{z}/{x}/{y}` | Proxy + cache tile DEM. Validasi rentang zoom, koordinat tile, dan content-type PNG. |

### 2. Menjalankan Frontend Flutter

```bash
# Pastikan dependencies terpasang
flutter pub get

# Jalankan Web (server mandiri, kompatibel dengan browser apa pun)
flutter run -d web-server --web-port 8080
# Buka http://localhost:8080 di browser (Chrome / Firefox / Edge)

# Jalankan di Android Emulator / Device
flutter run -d android
```

---

### 3. Mode Booth Pameran

```bash
# Build khusus booth: langsung membuka layar tarik perhatian, tanpa nav aplikasi
flutter build web --release --dart-define=EXPO=true --dart-define=KIOSK=true

# Sajikan lokal (offline-safe) lalu buka dalam mode kiosk
cd build/web && python3 -m http.server 8080
google-chrome --kiosk --app=http://localhost:8080
```

Tanpa flag `EXPO=true`, fitur pameran tetap tersedia lewat kartu **GUNCANG GUNUNG!** di Beranda
atau menu **Guncang!** di sidebar desktop. Untuk membangun ulang bundel aset offline:

```bash
python3 tool/build_exhibit_assets.py
```

---

## 📦 Build & Deployment

### Backend (Production URL)

Backend production saat ini di-hosting di Render:

- Base URL: `https://siaga-gunung.onrender.com`
- Swagger UI: `https://siaga-gunung.onrender.com/docs`

### Build Web Statis (Netlify / Vercel / GitHub Pages)

Aplikasi web secara otomatis terhubung ke backend Render saat di-build dalam mode release:

```bash
flutter build web --release
```

Hasil build berada di direktori `build/web/`. Proyek ini sudah dilengkapi dengan:

- [`netlify.toml`](file:///home/light/Dev/flutter/siaga_gunung/netlify.toml) untuk auto-build dan SPA routing di Netlify.
- `_redirects` untuk mengatasi rute SPA 404.

### Build APK Android

```bash
flutter build apk --release
```

_(Opsional menentukan URL custom: `--dart-define=API_URL=https://alamat-api-anda.com`)_

### Menjalankan via Docker Compose

```bash
docker-compose up -d --build
```

- Web: `http://localhost:8080`
- Backend API: `http://localhost:8000`

---

## 📌 Informasi Sumber & Lisensi Scraper

- **Sumber Data Resmi:** [MAGMA Indonesia (PVMBG - Badan Geologi Kementerian ESDM)](https://magma.esdm.go.id/)
- **Scraper Reference:** [Gabrielbjb/Magma-Indonesia-API](https://github.com/Gabrielbjb/Magma-Indonesia-API) (Pinned Commit: `d565a3c`)
- **Lisensi:** Open Source untuk edukasi mitigasi kebencanaan masyarakat.
