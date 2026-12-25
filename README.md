# Masinis Nusantara

Simulator lokomotif untuk Android (Godot 3.5, GLES2).

## Ambil APK
1. Buka tab **Actions** di GitHub, pilih jalankan **Build APK** yang paling baru (centang hijau).
2. Di bagian **Artifacts**, unduh **masinis-apk** (berbentuk zip).
3. Ekstrak, buka `masinis.apk`, izinkan pemasangan dari sumber ini.

Ini APK uji coba (debug), bukan untuk Play Store.

## Cara main
1. **AKI**, lalu **MESIN** (tunggu starter).
2. **PINTU** untuk menaikkan penumpang, tunggu sinyal hijau, tutup lagi.
3. **REVERSER** ke MAJU, lepas **PARKIR**, geser **REM RANGKAIAN** ke LEPAS (tunggu pipa 5.0 bar).
4. Naikkan **GAS** bertahap. Gas 8 dari diam membuat roda selip (tahan **PASIR**).
5. Berhenti di rambu **STOP** stasiun berikutnya, maksimal meleset 8 m.

Bila alarm berbunyi tekan **WASPADA**. Menerobos sinyal merah atau jauh melebihi batas kecepatan memicu rem darurat.

Tombol lain: **KAMERA** (kabin, luar, samping, pintu), **WAKTU** (siang, senja, malam), **GRAFIS** (ringan, sedang, tinggi).

## Struktur
| Berkas | Isi |
|---|---|
| `src/Sim.gd` | Mesin, traksi, rem udara, kompresor, waspada |
| `src/Track.gd`, `src/World.gd` | Lintasan 2,2 km, stasiun, sinyal |
| `src/Train.gd`, `src/Cab.gd` | Rangkaian dan kabin interaktif |
| `src/Hud.gd`, `src/Main.gd` | Kontrol sentuh, kamera, misi |
| `test/` | Tes otomatis (`godot --path . -s test/test_sim.gd`) |
