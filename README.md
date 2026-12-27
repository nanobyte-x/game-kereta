# Last Train

Game kereta bertahan hidup di dunia beku tahun 2080, untuk Android (Godot 3.5, GLES2).
Versi **0.5**: kereta tiga gerbong yang bisa dijelajahi, dunia bersalju, dan dasar interaksi. Rencana berikutnya ada di [ROADMAP.md](ROADMAP.md).

## Ambil APK
1. Buka tab **Actions** di GitHub, pilih jalankan **Build APK** yang paling baru (centang hijau).
2. Di bagian **Artifacts**, unduh **last-train-apk** (berbentuk zip).
3. Ekstrak, buka `last-train.apk`, izinkan pemasangan dari sumber ini.

Ini APK uji coba (debug), bukan untuk Play Store.

## Cara main
| Aksi | HP | PC |
|---|---|---|
| Jalan / lari | joystick kiri bawah (geser jauh = lari) | WASD, Shift |
| Melihat | geser layar (geser kanan = melihat kanan) | tarik tetikus |
| Angkat barang | arahkan tanda **+**, tahan tombol tangan 1,5 detik | tahan E |
| Putar kanan / kiri / atas | tombol KANAN / KIRI / ATAS | R / L / U |
| Taruh | TARUH | Q |
| Makan / minum | MAKAN / MINUM (saat memegangnya) | G |
| Pintu, duduk, tidur | tombol yang muncul saat dekat | F |
| Kamera orang pertama / ketiga | KAMERA | V |
| Kereta jalan sendiri | OTOMATIS (di kabin) | C |
| Matikan kereta (berhenti dalam 10 detik) | STOP (di kabin) | X |

Mengemudi manual: duduk di kursi masinis, **AKI**, **MESIN**, tutup **PINTU**, **REVERSER** ke MAJU,
lepas **PARKIR**, geser **REM RANGKAIAN** ke LEPAS, lalu naikkan **GAS**.

Waktu: pagi 4:30, siang 5:35, sore 4:35, malam 5:00. Permainan tersimpan otomatis.

## Yang belum ada (tahap berikutnya)
Lapar/haus/suhu, inventaris, rarity loot, crafting, badai besar, musuh, tingkat kesulitan,
dan pantulan di air (pantulan baru ada di cermin gerbong kamar).

## Struktur
| Berkas | Isi |
|---|---|
| `src/Main.gd` | Waktu, Otomatis/Stop, simpan, menghubungkan semuanya |
| `src/Pemain.gd` | Jalan, naik/turun kereta, kamera, karakter, cermin |
| `src/Pegang.gd`, `src/Barang.gd` | Angkat, putar, taruh, makan/minum, tabrakan barang |
| `src/Hud.gd` | Kontrol sentuh |
| `src/Sim.gd` | Mesin, traksi, rem udara, kompresor, waspada |
| `src/Track.gd`, `src/World.gd` | Lintasan 2,2 km, salju, stasiun Cemara & Pinus |
| `src/Train.gd`, `src/Aset.gd` | Tiga gerbong dan pemuatan model |
| `tools/` | Skrip Blender pembuat model dan pencahayaan (tidak masuk APK) |
| `test/` | Tes otomatis |
