# Tribune — Concert Ticketing (Flutter)

Aplikasi pemesanan tiket konser dengan **peta stadion isometrik interaktif**.
Venue & konser fiktif (portfolio demo). Tanpa backend, tanpa paket tambahan — cukup Flutter SDK.

## Alur & pengalaman
0. **Splash** — cincin stadion menggambar dirinya, logo TRIBUNE muncul huruf demi huruf
1. **Discover** — poster generatif, kartu "membal" saat ditekan
2. **Detail konser** — latar aurora mengikuti warna artis (tema dinamis per konser)
3. **Satu kanvas venue (tanpa pindah halaman):**
   - **Overview** — stadion isometrik malam: sorot lampu panggung menyapu, lampu stadion berkedip, kerumunan berkilau, bintang parallax. Drag & pinch untuk menjelajah.
   - **Step 1 · Stand** — tap tribun → kamera terbang ke sisi lapangan menghadap tribun (outline "bernapas")
   - **Step 2 · Block** — nomor blok muncul, warna = sisa kursi
   - **Step 3 · Seat** — kamera memutar ke belakang blok & menukik; kursi tampil dalam **perspektif** dan muncul baris demi baris (wave)
     - **Tap** atau **geser jari** melintasi kursi untuk memilih sekaligus, dengan **kaca pembesar** + label kursi & harga
     - Kursi terpilih **terangkat & bercahaya**, titik cahaya **terbang ke tombol** yang memantul, total harga **bergulir** seperti odometer
     - **Tahan** kursi → kartu **preview pandangan** ke panggung
     - **Best available** → kursi terbaik dipilih otomatis satu per satu (juga bisa dari level tribun: kamera terbang ke blok terbaik)
     - **Mini-map** di pojok kanan atas menunjukkan posisi blok
4. **Step 4 · Pay** — hold 10 menit, metode bayar (simulasi), total bergulir
5. **E-ticket** — tiket **dicetak** keluar dari slot + **confetti**, lalu kartu **hologram 3D** yang bisa dimiringkan (seperti Apple Wallet)

Area **VIP Floor** & **Festival** (berdiri) langsung ke pilihan jumlah tiket.

## Menjalankan di Mac (iPhone Simulator)

### 1. Install (sekali saja)
```bash
# Xcode dari App Store, lalu:
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -runFirstLaunch
xcodebuild -downloadPlatform iOS      # simulator iOS

brew install --cask flutter            # atau ikuti flutter.dev/docs/get-started
flutter doctor                         # pastikan Flutter & Xcode ✓
```
Butuh Flutter **3.27 atau lebih baru** (`flutter --version`).

### 2. Siapkan proyek
```bash
cd tribune
flutter create --platforms=ios,macos,web --org com.devbuild --project-name tribune .
flutter pub get
```
`flutter create .` hanya menambahkan folder platform (`ios/`, `macos/`, `web/`) — file di `lib/` tidak ditimpa.

### 3. Jalankan
```bash
open -a Simulator          # buka iPhone Simulator
flutter run                # pilih iPhone jika ditanya
```
Alternatif cepat tanpa simulator: `flutter run -d chrome` atau `flutter run -d macos`.

Saat app berjalan: tekan `r` untuk hot reload, `R` untuk restart.

## Struktur
```
lib/
  main.dart                     entry + AppScope (state)
  data/
    models.dart                 PriceCategory, Concert, Stand, Block, Seat, Selection, Booking
    stadium.dart                venue: elips tribun, sektor, kategori harga, layout kursi
    concerts.dart               daftar konser fiktif
  state/app_state.dart          booking + ketersediaan kursi (deterministik)
  ui/theme.dart                 warna, tipografi, format Rupiah
  ui/concert_theme.dart         tema dinamis per konser + latar aurora
  ui/widgets/                   Glass, tombol, Pressable, RollingPrice, TiltCard, Confetti, poster, QR
  screens/
    home_screen.dart · event_screen.dart · checkout_screen.dart
    ticket_screen.dart · tickets_screen.dart · root_shell.dart
    splash_screen.dart
    seat_map/
      seat_map_screen.dart      satu kanvas: stage, gesture, panel, loupe, preview
      venue_scene.dart          state per-frame (kamera, waktu, animasi) → repaint 60 fps
      camera.dart               VenueCamera + preset overview/stand/block/floor
      stadium_layout.dart       proyeksi via kamera + path untuk gambar & hit-test
      stadium_painter.dart      stadion + lampu, kerumunan, bintang parallax
      seat_projection.dart      proyeksi perspektif kursi + hit-test
      seat_layer.dart           kursi, efek angkat/glow, titik terbang
      mini_map.dart · view_preview.dart
```

## Kustomisasi cepat
- Harga & warna kategori → `Stadium.categories` (`lib/data/stadium.dart`)
- Konser → `lib/data/concerts.dart`
- Sudut & zoom kamera tiap tahap → `VenueCamera.overview/forStand/forBlock` di `camera.dart`
- Kedalaman perspektif kursi → `_zBack`, `_rowDepth` di `seat_projection.dart`
- Bentuk stadion → `Stadium.inner/mid/outer`, `sectorCount`, `_sides`

## Catatan
- Kode ditulis tanpa bisa di-compile di lingkungan pembuatnya. Jika ada error saat `flutter run`, salin pesan errornya untuk diperbaiki.
- Pembayaran & QR hanya simulasi.
