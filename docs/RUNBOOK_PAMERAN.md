# Runbook Pameran — "GUNCANG GUNUNG!"

Panduan singkat mengoperasikan mode pameran SiagaGunung di monitor booth.

---

## 1. Build sekali (sebelum berangkat)

```bash
flutter pub get
flutter test                      # pastikan semua tes lulus
flutter build web --release --dart-define=EXPO=true --dart-define=KIOSK=true
```

Hasil ada di `build/web/`. Salin folder itu ke laptop booth, atau host di
Netlify/static host mana pun (SPA routing sudah ada di `netlify.toml`).

**Mode build:**
- `EXPO=true` → aplikasi langsung membuka `/expo/attract` (layar tarik perhatian).
- `KIOSK=true` → tidak ada tombol keluar ke aplikasi utama.
- Tanpa flag → aplikasi utama biasa; masuk lewat kartu **GUNCANG GUNUNG!** di
  Beranda atau menu **Guncang!** di sidebar desktop.

## 2. Menjalankan di laptop booth (offline aman)

Cara paling aman: layani folder build dengan server statis lokal.

```bash
cd build/web
python3 -m http.server 8080
```

Lalu buka Chrome dalam mode kiosk (fullscreen, tanpa address bar):

```bash
google-chrome --kiosk --app=http://localhost:8080
```

Alternatif tanpa server: `python3 -m http.server` tetap butuh terminal; kalau
ingin sekali klik, buat shortcut/script `.bat`/`.sh` berisi dua perintah di atas.

**Catatan penting:** semua aset pameran (5 gunung 3D, zona KRB, snapshot 69
gunung, soal keputusan) sudah dibundel di aplikasi (`assets/exhibit/`,
±272 KB). Layar panggung **tidak butuh internet**. Ticker status memakai snapshot
lokal. Jadi cabut wifi pun booth tetap jalan.

## 3. Daftar cek 5 menit sebelum pengunjung datang

- [ ] Layar penuh (fullscreen), tidak ada taskbar/notifikasi.
- [ ] Matikan sleep layar & screensaver: *Settings → Power → Screen blank: Never*.
- [ ] Mouse terpasang & berfungsi (trackpad juga bisa). Keyboard opsional.
- [ ] Volume speaker nyaman (belum ada audio di versi ini — aman).
- [ ] Buka aplikasi: muncul layar **GUNCANG GUNUNG!** dengan gunung 3D berputar.
- [ ] Coba 1 sesi penuh: klik → pilih Merapi → goncang mouse → jawab 3 keputusan
      → skor → inisial → papan rekor → tunggu 20 dtk kembali ke layar awal.
- [ ] Tahan logo "SiagaGunung · Operator" di kiri atas 3 detik → masukkan PIN
      `2468` → **Reset papan rekor** + **Reset statistik** agar mulai bersih.

## 4. Selama pameran

- **Layar tarik perhatian** berjalan sendiri (gunung 3D berputar, status 69
  gunung, jumlah pengunjung, rekor booth).
- Pengunjung cukup **klik di mana saja** untuk mulai.
- Satu sesi ±30–90 detik. Semua layar reset otomatis:
  - pilih gunung idle 90 dtk → kembali ke layar tarik perhatian;
  - layar hasil idle 30 dtk → otomatis simpan skor & buka papan rekor;
  - papan rekor 20 dtk → kembali ke layar tarik perhatian.
- Tidak perlu mendampingi tiap pengunjung; instruksi "GERAKKAN MOUSE
  KIRI-KANAN SEKUATNYA" muncul besar di layar.

## 5. Menu operator

Tahan tulisan **"SiagaGunung · Operator: tahan 3 dtk"** di pojok kiri atas
selama 3 detik → masukkan PIN (default `2468`):

| Menu | Fungsi |
|---|---|
| Reset papan rekor | Kosongkan top 8 (mis. awal hari / setelah hadiah) |
| Reset statistik pengunjung | Nol-kan hitungan pengunjung hari ini |

Statistik tersimpan lokal di browser (kunci `siaga_gunung_expo_stats`,
`siaga_gunung_expo_leaderboard`) dan otomatis mulai dari nol saat ganti hari.

## 6. Jika ada masalah

| Gejala | Tindakan |
|---|---|
| Layar putih / tidak muncul | Pastikan server lokal jalan (`python3 -m http.server 8080`), lalu refresh `Ctrl+Shift+R` |
| 3D tidak muncul | Refresh halaman; aset lokal ada di `build/web/assets/assets/exhibit/` |
| Mouse tidak menggerakkan meter | Klik dulu di layar, atau tekan tombol ← → / spasi berulang sebagai cadangan |
| Layar terasa berat | Pastikan tidak ada banyak tab lain; jangan jalankan mode debug |
| Papan rekor berisi nama tidak pantas | Menu operator → Reset papan rekor |
| Lupa PIN operator | Hapus data situs di browser (localStorage) → PIN kembali `2468` |

## 7. Membangun ulang aset offline (opsional, butuh internet)

```bash
python3 tool/build_exhibit_assets.py
```

Mengambil ulang: snapshot 69 gunung (API publik), grid elevasi 88×88 (30 km)
untuk Merapi, Semeru, Anak Krakatau, Rinjani, Sinabung dari AWS Terrain Tiles,
dan poligon KRB dari `backend/data/krb/`. Hasil ditulis ke `assets/exhibit/`.

## 8. Cara main (untuk penjaga booth)

1. **Pilih gunung** dari 5 gunung panggung (status asli hari ini tampil di kartu).
2. **Goncang**: gerakkan mouse kiri-kanan sekuatnya. Meter aktivitas seismik naik,
   gunung membesar & memanas, seismograf menggila. Berhenti = meter meluruh.
3. Di **Level II, III, IV** muncul **Keputusan Petugas** (10 dtk): pilih tindakan
   penyelamatan yang benar. Benar +300 poin; salah tetap dijelaskan.
4. Setelah Level IV: skor = 300 × jawaban benar + bonus kecepatan (maks 600).
   Kalau goncangan terasa terlalu cepat/lambat di laptop booth, setel
   `pxPerPercent` (kecil = lebih mudah) atau `decayPerSecond` di
   `lib/features/expo/data/exhibit_config.dart` lalu build ulang.
   Gelar: Relawan (≤599), Penjaga (600–999), Ahli (1000–1299), Master (≥1300).
5. Tulis **3 inisial** (klik huruf atau ketik dari keyboard) → **Simpan & Lihat
   Papan Rekor**.

## 9. Pesan yang harus disampaikan (jangan lupa!)

Saat pengunjung bertanya: **ini simulasi edukasi**, bukan sistem peringatan dini.
Di dunia nyata, status gunung ditetapkan PVMBG dari pengamatan data seismik dan
visual — bukan dari satu goncangan. Sumber materi: PVMBG / BNPB; peta KRB: BIG
Satu Peta; elevasi: AWS Terrain Tiles.

## 10. Navigasi: kembali ke Beranda aplikasi

| Build | Cara masuk | Cara kembali ke Beranda |
|---|---|---|
| Aplikasi biasa (`flutter build web --release`, mis. Netlify) | Aplikasi mulai di Beranda; tekan kartu **GUNCANG GUNUNG!** atau menu **Guncang!** di sidebar desktop | Di layar attract tekan tombol **Beranda** (kanan atas); di layar pilih gunung ada ikon 🏠; atau menu operator → **Buka Beranda aplikasi** |
| Booth (`--dart-define=EXPO=true`, tanpa `KIOSK`) | Langsung ke layar attract | Tombol **Beranda** di kanan atas layar attract |
| Booth kiosk (`EXPO=true KIOSK=true`) | Langsung ke layar attract | Tombol Beranda disembunyikan agar pengunjung tidak keluar. Operator: tahan tombol **Operator** kiri atas 3 dtk → PIN `2468` → **Buka Beranda aplikasi**. Alternatif: buka URL root (`/`) |

Rute URL memakai hash (`/#/expo/attract`, `/#/expo/pilih`, `/#/expo/goncang/merapi`,
`/#/expo/papan`), jadi refresh browser tetap membuka halaman yang sama. Halaman utama
aplikasi ada di `/`.

## 11. Mobile / layar kecil

Layar pameran responsif untuk ponsel (diuji di 390×844) dan desktop (1366×768,
1920×1080):
- Layar attract menyusun ulang judul, langkah, tombol, dan ticker secara vertikal.
- Kartu pilih gunung menjadi satu kolom dan bisa digulir; layar hasil & papan rekor
  juga bisa digulir; tombol huruf inisial otomatis 7 kolom di layar sempit.
- Di browser ponsel, instruksi berubah menjadi **"GESER JARI KIRI-KANAN"** dan kartu
  bertuliskan **"TAP UNTUK GONCANG"**; menggeser jari atau mengetuk berulang sama-sama
  mengisi meter aktivitas seismik. Keyboard fisik tetap berfungsi sebagai fallback.
