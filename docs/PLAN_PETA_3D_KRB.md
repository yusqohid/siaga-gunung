# Rencana Fitur — Peta 3D Topografi Vulkanik + Zona KRB

**Versi rencana:** 1.0
**Acuan:** PRD SiagaGunung v1.4, MILESTONES M1–M5
**Milestone baru:** M6–M10 (lanjutan setelah M5)
**Status:** Rencana disetujui untuk dikerjakan
**Tanggal:** dibuat setelah verifikasi sumber data (lihat §2)

---

## 1. Ringkasan

Menambahkan dua kemampuan baru ke SiagaGunung:

1. **Peta 3D Topografi Vulkanik** — relief gunung api (DEM asli) yang bisa diputar,
   di-zoom, dan diberi *vertical exaggeration*, dirender murni dengan Flutter
   (`Canvas.drawVertices`) sehingga **jalan di Android dan Web tanpa plugin native**.
2. **Zona KRB (Kawasan Rawan Bencana) I/II/III** — poligon resmi yang ditampilkan
   di peta 2D (overlay) **dan** di peta 3D (drape di atas relief), lengkap dengan
   tahun terbit, sumber, dan deskripsi bahaya per zona.

**Keputusan arsitektur (final):** renderer heightmap Flutter murni — bukan
`maplibre_gl` (dukungan Web terbatas) dan bukan WebView MapLibre GL JS
(tidak native, perlu bridge JS). Alasan: kebutuhan inti PRD adalah Android **dan**
Web dengan satu basis kode, dan tidak ada dependensi baru yang berat.

---

## 2. Sumber Data (sudah diverifikasi, bukan asumsi)

### 2.1 Elevasi / DEM — AWS Terrain Tiles (Terrarium)

| Item | Nilai |
|---|---|
| URL | `https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png` |
| Format | PNG 256×256, elevasi = `(R*256 + G + B/256) - 32768` meter |
| Kunci API | tidak perlu |
| CORS | `Access-Control-Allow-Origin: *` (terverifikasi dengan header `Origin`) |
| Lisensi/atribusi | Mapzen/Amazon Public Datasets — wajib dicantumkan di UI |

**Hasil verifikasi:** tile `z=12/3304/2134` (kawasan Merapi) → HTTP 200,
`image/png`, 49.819 byte; setelah didekode: min 576 m, **max 2.918 m**, mean 1.141 m.
Nilai summit cocok dengan elevasi Merapi (~2.910 m) → decoding benar.

Resolusi: `156543 × cos(lat) / 2^z` m/px → z11 ≈ 76 m/px, z12 ≈ 38 m/px, z13 ≈ 19 m/px.

### 2.2 Zona KRB — BIG Satu Peta (ArcGIS REST, resmi)

| Item | Nilai |
|---|---|
| Service | `https://kspservices.big.go.id/satupeta/rest/services/PUBLIK/SUMBER_DAYA_ALAM_DAN_LINGKUNGAN/MapServer/11` |
| Layer | "Peta Kawasan Rawan Bencana Gunung Api (Area)", poligon, SR 4326 |
| Format | `f=geojson` / `f=json`, `outSR=4326` |
| Field | `namobj` (nama gunung), `indga` (**1=KRB I, 2=KRB II, 3=KRB III**), `thterbit` (tahun), `remark` (deskripsi bahaya), `lcode`, `koordx/koordy` |
| Cakupan | **109 gunung api** (terverifikasi lewat `returnDistinctValues`) |
| CORS | aktif |

**Contoh terverifikasi (MERAPI, 4 fitur, 106 KB):**
- KRB 3 (2010) — "sering terlanda aliran awan panas, aliran lava, guguran batu pijar, gas beracun…"
- KRB 2 (2010) — 2 sektor berbeda (awan panas/gas beracun vs lontaran batu pijar & hujan abu)
- KRB 1 (2010) — "berpotensi terlanda aliran lahar atau banjir…"

Catatan penting: satu gunung bisa punya **beberapa fitur untuk zona yang sama**
(sectoral, mis. Merapi). Model data harus `zones[zone] = [polygon, polygon]`,
bukan satu poligon per zona.

### 2.3 Sumber pendukung / atribusi
- Peta KRB resmi per gunung (PDF/gambar, ada tahun terbit) — untuk tautan "sumber asli":
  `https://magma.esdm.go.id/v1/gunung-api/peta-kawasan-rawan-bencana`
- BNPB: `https://gis.bnpb.go.id/server/rest/services/thematic/KRB_Gunungapi/MapServer`
  sebagai pembanding silang (bukan dipakai runtime).

### 2.4 Pemetaan nama MAGMA → nama layer KRB
Dari 71 nama di `lib/features/map/data/volcano_coordinates.dart`, mayoritas cocok
langsung (`uppercase`). Alias yang wajib dibuat eksplisit:

| Nama aplikasi | Nama di layer KRB |
|---|---|
| Bur Ni Telong | BURNI TELONG |
| Ili Lewotolok | LEWOTOLOK |
| Lewotobi Laki-laki | LEWOTOBI LAKI LAKI / LEWOTOBI LAKI LAKI DAN PEREMPUAN |
| Lewotobi Perempuan | LEWOTOBI PEREMPUAN / LEWOTOBI LAKI LAKI DAN PEREMPUAN |
| Sangeangapi | SANGEANG API |
| Sorikmarapi | SORIK MARAPI |
| Hobal | (tidak ada di layer → status `unavailable`) |

Gunung tanpa padanan (mis. Hobal) **tidak** boleh diberi poligon karangan;
UI menampilkan "Peta KRB resmi belum tersedia untuk gunung ini".

---

## 3. Ruang Lingkup

### 3.1 Termasuk
1. Snapshot KRB resmi yang dipin ke repo (offline-safe, deterministik) + endpoint baca.
2. Overlay poligon KRB di peta 2D yang sudah ada (`flutter_map` `PolygonLayer`).
3. Endpoint proxy/cache tile DEM di backend.
4. Mesin terrain 3D: sampling DEM → mesh → painter (relief berwarna + hillshade).
5. Layar 3D penuh: orbit, pitch, zoom, exaggeration, legenda, disclaimer, toggle layer.
6. KRB di-drape di atas relief 3D.
7. Entri navigasi dari layar Peta 2D dan dari Detail Gunung.
8. Penanganan error/offline/loading yang eksplisit, plus label kesegaran data.
9. Pembaruan PRD v1.5, MILESTONES, README, dan halaman Tentang (batasan).

### 3.2 Tidak termasuk (tetap di luar)
- Jalur evakuasi, rekomendasi tindakan buatan aplikasi, prediksi erupsi.
- Simulasi aliran lava/lahar/awan panas (hanya visualisasi topografi + zona statis).
- Data KRB real-time per-erupsi (KRB adalah peta umum, bukan peta krisis).
- Editor/menambah gunung dari UI, unduh offline penuh, AR/VR.
- Basemap satelit berbayar.

### 3.3 Amandemen PRD yang harus ditulis
PRD §5.2 saat ini menaruh "Peta bahaya" di luar MVP. Fitur ini **tidak** melanggar
semangat itu selama dibatasi pada: (a) peta KRB **terbitan resmi** yang disalin apa adanya
(tidak digambar ulang, tidak diinterpretasi), dan (b) label tahun terbit + sumber + disclaimer
bahwa KRB bersifat umum dan kondisi letusan dapat melampaui batas KRB.
Larangan "membuat rekomendasi bahaya sendiri" tetap berlaku.

---

## 4. Arsitektur Teknis

### 4.1 Alur data

```
BIG Satu Peta (ArcGIS)        AWS Terrain Tiles
        │  (sekali, manual)           │  (runtime)
        ▼                             ▼
backend/scripts/                backend/api/v1/terrain.py
build_krb_snapshot.py           (proxy + cache disk, TTL panjang)
        │                             │
        ▼                             ▼
backend/data/krb/*.geojson      GET /api/v1/terrain/tile/{z}/{x}/{y}.png
backend/data/krb/index.json           │
        │                             │
        ▼                             ▼
GET /api/v1/volcanoes/{id}/hazard-zones      Flutter: TerrainSampler
        │                                    (decode Terrarium → Float32List)
        ▼                                          │
KrbRepository ◄───────────────────────────────────┤
        │                                          ▼
        ▼                                  TerrainMeshBuilder
KrbOverlay2D (flutter_map PolygonLayer)            │
KrbDrape3D (CustomPainter)  ◄──────────────────────┘
```

### 4.2 Backend (FastAPI)

**Baru:**

| File | Isi |
|---|---|
| `backend/scripts/build_krb_snapshot.py` | Query BIG sekali, normalisasi, simplifikasi (Douglas–Peucker tol 0.0005° ≈ 55 m), alias-map ke slug aplikasi, tulis `data/krb/{slug}.geojson` + `index.json` |
| `backend/data/krb/index.json` | `{ "version", "built_at", "source": {...}, "volcanoes": { slug: { "name", "feature_count", "zones": ["I","II","III"], "year_max" } } }` |
| `backend/data/krb/{slug}.geojson` | FeatureCollection bersih, properti seragam (lihat §4.4) |
| `backend/models/hazard.py` | `KrbZone`, `KrbZoneCollection`, `KrbZoneResponse` (Pydantic) |
| `backend/services/hazard_service.py` | Baca snapshot (in-memory saat startup), cache, validasi koordinat dalam bbox Indonesia |
| `backend/api/v1/hazard.py` | `GET /volcanoes/{volcano_id}/hazard-zones` |
| `backend/api/v1/terrain.py` | `GET /terrain/tile/{z}/{x}/{y}` — proxy + validasi + cache disk |
| `backend/services/tile_cache.py` | LRU disk (`data/cache/terrain/`), validasi content-type, batas ukuran (mis. 256 MB) |
| `backend/tests/test_hazard_api.py`, `test_terrain_proxy.py` | Tes baru |

**Perubahan:** `backend/api/v1/router.py` (daftarkan router), `backend/config.py`
(`terrain_tile_source_url`, `terrain_cache_dir`, `terrain_cache_max_mb`,
`krb_snapshot_dir`, `krb_cache_ttl_hours=720`), `backend/requirements.txt` tidak berubah.

**Validasi & keamanan endpoint tile (wajib, bukan opsional):**
- `z` integer 8–14, `x/y` dalam rentang `0..2^z-1` (tolak 422 di luar itu).
- Upstream hanya dari satu host whitelist (anti-SSRF: URL dibangun dari template, bukan dari input bebas).
- Cek `Content-Type: image/png` dan ukuran maksimum (mis. 200 KB); tolak selain itu.
- `Cache-Control: public, max-age=31536000, immutable` (DEM statis) + `ETag`.
- Timeout 10 s, maksimum 2 retry (pakai pola yang sudah ada di scraper).
- Tidak meneruskan stack trace ke klien (pola yang sudah dipakai service gunung).

**Endpoint KRB (kontrak):**
```json
{
  "volcano_id": "merapi",
  "volcano_name": "Merapi",
  "available": true,
  "source": {
    "name": "Peta Kawasan Rawan Bencana Gunung Api (Area) — BIG Satu Peta",
    "url": "https://kspservices.big.go.id/satupeta/rest/services/.../MapServer/11",
    "official_map_url": "https://magma.esdm.go.id/v1/gunung-api/peta-kawasan-rawan-bencana",
    "snapshot_built_at": "2026-…",
    "note": "Peta umum, bukan peta krisis."
  },
  "zones": [
    {
      "zone": "KRB_III", "level": 3, "label": "KRB III",
      "year": 2010,
      "hazard": "Sering terlanda aliran awan panas, aliran lava, guguran batu pijar, gas beracun…",
      "polygons": [ { "type": "Polygon", "coordinates": [[[110.36,-7.56], …]] } ]
    }
  ],
  "fetched_at": "…", "is_stale": false
}
```
`available: false` (bukan 404) bila gunung tidak ada di snapshot → klien menampilkan
state "belum tersedia" tanpa error merah. 404 hanya untuk `volcano_id` tak dikenal.

### 4.3 Flutter

**Folder baru `lib/features/terrain3d/`:**

| File | Tanggung jawab |
|---|---|
| `data/dem_tile_source.dart` | Hitung tile x/y untuk bbox, ambil PNG via `Dio` (atau langsung ke backend proxy), LRU memori |
| `data/terrain_sampler.dart` | Dekode PNG → `ui.Image` → `toByteData(rawRgba)` → `Float32List` elevasi, jahit multi-tile, ambil bbox sesuai luas |
| `data/terrain_mesh_builder.dart` | `TerrainGrid` → posisi lokal ENU (meter), normal, warna ramp, index buffer terurut |
| `domain/terrain_models.dart` | `TerrainGrid`, `TerrainCamera`, `TerrainQuality`, `TerrainExtent` |
| `domain/hazard_models.dart` | `KrbZone`, `KrbPolygon`, `HazardZoneCollection` + parser GeoJSON |
| `data/hazard_repository.dart` | Get via `ApiClient`, cache + fallback ke asset bundled bila offline |
| `providers/terrain_providers.dart` | `terrainProvider((volcanoId, extent, quality))`, `krbProvider(volcanoId)`, `terrainCameraProvider` |
| `screens/volcano_3d_screen.dart` | Layar penuh: canvas, kontrol, legenda, sheet info zona, disclaimer |
| `widgets/terrain_3d_canvas.dart` | `GestureDetector` (orbit/pinch/pitch) + `RepaintBoundary` + `CustomPaint` |
| `widgets/terrain_painter.dart` | Proyeksi kamera, `drawVertices`, hillshade, drape KRB |
| `widgets/krb_layer_2d.dart` | `PolygonLayer` untuk peta 2D + legenda |
| `widgets/terrain_legend.dart`, `krb_zone_sheet.dart`, `terrain_error_view.dart` | UI pendukung |

**Dependensi baru: tidak ada.** PNG didekode dengan `dart:ui`
(`ImmutableBuffer` + `instantiateImageCodec` + `toByteData`), yang jalan di Android
maupun Web (CanvasKit/skwasm).

**Matematika render (keputusan konkret):**
- Grid sampel `N`: mobile `112`, desktop/web `176`, opsi kualitas Rendah/Sedang/Tinggi → `88/128/176`.
- Extent: 12 km / 30 km / 60 km (default **30 km**, cukup mencakup KRB I–III mayoritas gunung).
- Zoom sumber DEM dipilih otomatis: `z = max z such that extentKm*1000 / (156543*cos(lat)/2^z) <= 768 px`.
  Hasil: 12 km → z13 (3×3 tile), 30 km → z11 (2×2 tile), 60 km → z10 (2×2 tile).
- Proyeksi: ENU lokal relatif summit (x = Δlon·111320·cos(lat), y = Δlat·110540, z = elevasi·exaggeration).
- Kamera orbit: `yaw` 0–360°, `pitch` 15–80° (default 35°), `distance` dari extent, `fov` tetap.
  Transform: rotate-yaw → rotate-pitch → perspektif (`f = 1/tan(fov/2)`), `z` buffer diabaikan.
- **Urutan gambar (painter's algorithm):** depth per sel = jarak centroid ke mata kamera,
  lalu *counting sort* ke 32 band kedalaman dan emit segitiga dari jauh → dekat.
  Ini cukup akurat untuk heightfield (satu nilai z per kolom) dan murah (O(n) tanpa sort penuh).
- Warna: ramp elevasi (hijau tua → hijau-kuning → tan → coklat → abu salju) +
  Lambertian shading dari arah NW (`dot(normal, lightDir)`), digabung jadi
  `colors` per-vertex di `Vertices.raw` → satu panggilan `drawVertices` per frame.
- Exaggeration default **1.6** (slider 0.5–3.0); 1.0 = skala asli.
- Warna zona mengikuti peta resmi: KRB I kuning, KRB II merah muda, KRB III merah;
  versi dark-mode dinaikkan kontrasnya. Urutan gambar: KRB I (luar) → II → III (dalam).
- Drape KRB: tiap vertex poligon disampel ketinggiannya dari grid (bilinear) + offset 6 m,
  lalu diproyeksikan dan digambar sebagai `Path` (fill alpha 0.30 + stroke 1.5).

**Performa (target & guardrail):**
- Target ≥ 30 fps saat gestur, ≥ 50 fps saat idle, di Android mid-range dan Chrome desktop.
- Buffer `Float32List` dipakai ulang antar frame (hindari GC); `shouldRepaint` hanya
  berepaint bila kamera/kualitas/visibilitas layer berubah.
- Saat gestur berlangsung: turunkan `N` otomatis ke 88, kembali ke nilai penuh 150 ms
  setelah gestur selesai (progressive refinement).
- Jika frame time > 40 ms selama 2 s → turunkan satu tingkat kualitas + tampilkan
  toast sekali ("Kualitas 3D diturunkan agar tetap lancar").
- Auto-rotate **mati** secara default (hemat baterai, patuh *prefers-reduced-motion*).

### 4.4 Normalisasi properti GeoJSON snapshot

```json
{
  "type": "Feature",
  "properties": {
    "volcano_id": "merapi",
    "zone": "KRB_III",
    "level": 3,
    "year": 2010,
    "hazard": "Sering terlanda aliran awan panas, …",
    "source": "BIG Satu Peta / PVMBG",
    "source_url": "…",
    "data_status": "official_digitized"
  },
  "geometry": { "type": "Polygon", "coordinates": [...] }
}
```
`data_status` hanya boleh `official_digitized` pada rilis ini. Jika kelak ada poligon
perkiraan (radius), nilainya `approximated` dan UI **wajib** menampilkan label
"Estimasi — bukan peta resmi". Tidak ada poligon karangan pada rilis ini.

---

## 5. Milestone dan Task

### M6 — Data KRB resmi (fondasi) · est. 1,5 hari
- [ ] Tulis `build_krb_snapshot.py`: query BIG (`where=1=1`, `returnGeometry=true`, `outSR=4326`, paginasi `resultOffset`/`resultRecordCount`).
- [ ] Alias-map §2.4 → slug aplikasi; simpan yang tak terpetakan ke `index.json` sebagai `unmatched` untuk audit.
- [ ] Simplifikasi geometri ≤ 0,0005° dan bulatkan koordinat 6 desimal; validasi: ring tertutup, ≥ 3 titik, bbox di dalam Indonesia (95–142 BT, 11 LS–6 LU).
- [ ] Hasilkan `data/krb/*.geojson` + `index.json`; commit snapshot (pinned, seperti `scraper/Magma.py` dipin ke `d565a3c`).
- [ ] Model + service + endpoint `GET /api/v1/volcanoes/{id}/hazard-zones` (cache in-memory saat startup, TTL 720 jam, `is_stale`).
- [ ] Endpoint mengembalikan `available:false` untuk gunung tanpa KRB; 404 hanya untuk id tak dikenal.
- [ ] `KrbLayer2D` di `volcano_map_screen.dart`: toggle layer "Zona KRB", legenda 3 warna + tahun, tap poligon → sheet deskripsi bahaya + tautan peta resmi.
- [ ] Ganti makna lingkaran radius saat ini: tetap ada, tetapi diberi label tegas "Radius rekomendasi PVMBG saat ini" dan **tidak** digambar menimpa poligon KRB.

**Acceptance:** snapshot berisi ≥ 95% dari 71 gunung aplikasi (kecuali yang memang tak ada di layer); endpoint mengembalikan poligon Merapi/Semeru/Agung dengan tahun dan deskripsi benar; overlay 2D tampil di Android dan Web; tidak ada klaim resmi pada gunung yang `available:false`.

### M7 — Mesin terrain 3D · est. 3 hari
- [ ] `GET /api/v1/terrain/tile/{z}/{x}/{y}` + `tile_cache.py` + tes validasi (z/x/y di luar rentang, upstream non-PNG, upstream 404, hit cache, batas ukuran cache).
- [ ] `dem_tile_source.dart`: tile math (`latLngToTile`, bbox → daftar tile), fetching paralel maks 6, LRU memori.
- [ ] `terrain_sampler.dart`: decode Terrarium → `Float32List`, jahit multi-tile, resample bilinear ke grid `N`.
- [ ] `terrain_mesh_builder.dart`: posisi ENU + exaggeration, normal, ramp warna, index buffer terurut per kedalaman.
- [ ] `terrain_painter.dart`: kamera orbit + `drawVertices`, hillshade, skala bar (km) dan arah mata angin.
- [ ] Halaman dev sementara `/map/3d/:id` (tanpa UI final) untuk validasi visual.
- [ ] Baseline performa: catat frame time di Android mid-range (`N` 88/112/176) dan Chrome.

**Acceptance:** relief Merapi/Semeru/Agung terlihat benar (puncak di posisi yang benar, tidak terbalik, tidak ada lubang); orbit 360° tanpa artefak parah; ≥ 30 fps saat drag di perangkat uji; tile DEM tidak diambil ulang setelah sekali muat (terbukti dari log cache backend).

### M8 — Layar 3D + drape KRB · est. 3 hari
- [ ] `volcano_3d_screen.dart`: header gunung + level badge, kontrol (orbit hint, reset kamera, slider exaggeration, pemilih extent, pemilih kualitas).
- [ ] Gestur: satu jari orbit, pinch zoom, dua jari vertikal pitch, double-tap reset.
- [ ] Toggle layer: Relief / Zona KRB / Kontur (opsional) / Label puncak.
- [ ] Drape KRB via sampling bilinear + urutan zona I→II→III.
- [ ] Tap pada area KRB → `krb_zone_sheet.dart` (nama zona, tahun, deskripsi bahaya, sumber + tombol buka peta resmi MAGMA).
- [ ] Disclaimer tetap: "Peta KRB bersifat umum, bukan peringatan krisis. Ikuti arahan PVMBG/BNPB setempat."
- [ ] Loading state bertahap (unduh DEM → bangun mesh), error state dengan retry, state `available:false`.
- [ ] Atribusi "Elevasi: AWS Terrain Tiles (Mapzen) · KRB: BIG Satu Peta/PVMBG" selalu terlihat.

**Acceptance:** peta 3D + KRB jalan di Android dan Web; semua state (loading/error/kosong) tercakup; tidak ada teks terpotong pada layar 360 dp; disclaimer dan atribusi selalu tampil.

### M9 — Integrasi UI & aksesibilitas · est. 1,5 hari
- [ ] Tombol/segmented "2D · 3D" di layar Peta; tombol "Peta 3D & KRB" di kartu gunung terpilih dan di `volcano_detail_screen.dart`.
- [ ] Deep link `/map/3d/:volcanoId` (root navigator, full screen, tombol kembali).
- [ ] Default gunung: level tertinggi, jika tidak ada → gunung terdekat (pakai `location_service.dart`), jika gagal → Merapi.
- [ ] Aksesibilitas: `Semantics` untuk kontrol, kontras legenda di light & dark mode, dukungan `textScaler`, alternatif non-visual (angka elevasi & daftar zona tetap terbaca di sheet).
- [ ] Simpan preferensi pengguna (exaggeration, extent, kualitas, layer aktif) lewat `SharedPreferences` (pola `checklist_providers`).
- [ ] Perbarui `docs/PRD.md` (v1.5 + amandemen §5.2), `docs/MILESTONES.md` (M6–M10), `README.md`, dan halaman Tentang (batasan + sumber).

**Acceptance:** pengguna bisa masuk 3D dari dua tempat berbeda dan kembali tanpa kehilangan konteks; preferensi bertahan setelah aplikasi ditutup; halaman Tentang menyebut sumber, tahun, dan batasan.

### M10 — Pengujian & hardening · est. 1,5 hari
- [ ] Backend: tes hazard endpoint (valid, `available:false`, 404, GeoJSON valid, koordinat dalam bbox) dan tes tile proxy (termasuk anti-SSRF: host tetap meski input aneh).
- [ ] Flutter: unit test `terrain_sampler` (tile Terrarium sintetis → elevasi yang diharapkan), `terrain_mesh_builder` (jumlah vertex/index, index terurut benar), parser GeoJSON (MultiPolygon, ring tak tertutup, properti hilang).
- [ ] Widget test: `VolcanoMapScreen` dengan toggle KRB, `Volcano3DScreen` pada state loading/error/sukses (pakai fake provider).
- [ ] Golden/screenshot manual: 3 gunung × (light, dark) × (Android, Web).
- [ ] Benchmark: catat fps dan waktu muat awal; target muat awal ≤ 3 s di jaringan 4G.
- [ ] Cek regresi: seluruh tes lama (11 backend + 7 Flutter) tetap lulus; build release APK & Web sukses.

**Acceptance:** semua tes baru dan lama lulus; tidak ada penurunan performa layar 2D/list; dokumen diperbarui; release build berhasil.

---

## 6. Risiko dan Mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| Layanan BIG berubah/tidak tersedia | Data KRB tak bisa diperbarui | Snapshot dipin di repo (runtime tidak pernah memanggil BIG); skrip build dijalankan manual dan hasilnya di-review |
| Poligon KRB berat (ratusan titik) → 3D lambat | fps turun | Simplifikasi 0,0005° saat snapshot + batas titik per zona; drape memakai hasil simplifikasi |
| DEM AWS rate-limit / lambat | layar 3D lama terbuka | Proxy backend + cache disk + TTL immutable; pesan loading bertahap; fallback tampil 2D |
| Perangkat low-end tidak sanggup | UX buruk | Kualitas otomatis turun + opsi Rendah; mode 2D tetap jadi default navigasi |
| Artefak painter's algorithm (z-fighting) | visual salah | Urutan per-sel berbasis kedalaman, bukan urutan baris; exaggeration dibatasi; uji di pitch 15° (terburuk) |
| KRB disalahartikan sebagai peringatan krisis | risiko etis/keselamatan | Label tahun + "peta umum" + disclaimer persisten + tautan sumber resmi; tidak ada warna "aman/tidak aman" |
| Perbedaan penamaan gunung | zona tak ketemu | Tabel alias eksplisit §2.4 + laporan `unmatched` di `index.json` saat build |
| Beban pada sumber gratis (S3/BIG) | ketidakpatutan | Cache agresif, satu kali unduh per tile per perangkat, snapshot untuk KRB |

---

## 7. Batasan Etis yang Mengikat Implementasi

1. Aplikasi **menyalin** peta KRB terbitan resmi; tidak menggambar, memperhalus, atau
   menyimpulkan sendiri batas zona.
2. Tidak ada fitur "jalur aman", "titik evakuasi", atau "perkiraan dampak letusan".
3. Tahun terbit KRB **selalu** ditampilkan bersama zona; peta KRB 2010 tetap 2010.
4. KRB tidak berubah mengikuti level aktivitas. Radius rekomendasi PVMBG (yang berubah
   mengikuti level) ditampilkan terpisah dan diberi label berbeda.
5. Jika data tidak ada, aplikasi mengatakan tidak ada — tidak menampilkan estimasi
   sebagai pengganti yang terlihat resmi.

---

## 8. Urutan Kerja yang Disarankan

```
M6 (data KRB + 2D)  →  M7 (mesin 3D)  →  M8 (layar 3D + drape)  →  M9 (integrasi)  →  M10 (uji)
     1,5 hari            3 hari              3 hari                    1,5 hari         1,5 hari
```

M6 dikerjakan lebih dulu karena: (a) nilainya sudah terasa di peta 2D tanpa risiko
renderer, (b) memvalidasi pemetaan nama & struktur data yang dipakai ulang oleh 3D,
(c) menjadi *fallback* bila mesin 3D ternyata perlu dijadwalkan ulang.

Total estimasi: **± 10,5 hari kerja** untuk 1 developer, atau ± 1 minggu kalender
bila backend dan Flutter dikerjakan bergantian dengan buffer 20%.

---

## 9. Definisi Selesai (fitur)

- [ ] Peta 2D menampilkan poligon KRB resmi untuk ≥ 95% gunung yang punya data, dengan legenda, tahun, dan deskripsi bahaya.
- [ ] Peta 3D menampilkan relief asli + zona KRB, dapat diputar/zoom/di-exaggerate di Android **dan** Web.
- [ ] Semua keadaan (loading, error jaringan, DEM gagal, KRB tidak tersedia) punya tampilan jelas dan jalur retry.
- [ ] Tidak ada dependensi native baru; `flutter build apk --release` dan `flutter build web --release` sukses.
- [ ] Tes backend + Flutter lulus; PRD, MILESTONES, README, dan halaman Tentang diperbarui.
- [ ] Disclaimer, atribusi (AWS Terrain/Mapzen, BIG Satu Peta/PVMBG), dan tautan sumber resmi tampil di layar 3D dan sheet zona.
