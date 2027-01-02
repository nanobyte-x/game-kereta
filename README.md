# Last Train

Game kereta bertahan hidup di dunia beku tahun 2080, untuk Android (Godot 3.5, GLES2).
Versi **0.9**: lima gaya stasiun, serta Health, Haus, Lapar, dan Stamina. Rencana berikutnya ada di [ROADMAP.md](ROADMAP.md).

## Ambil APK
1. Buka tab **Actions** di GitHub, pilih jalankan **Build APK** yang paling baru (centang hijau).
2. Di bagian **Artifacts**, unduh **last-train-apk** (berbentuk zip).
3. Ekstrak, buka `last-train.apk`, izinkan pemasangan dari sumber ini.

Ini APK uji coba (debug), bukan untuk Play Store.

## Lobby
Game terbuka di Lobby. Injak **kotak cahaya** di tengah (atau tekan **Mulai Main**), lalu pilih **MULAI**.
Di Lobby bisa jalan, lari, lompat, naik tangga, duduk di bangku, belanja di **Toko**, dan melihat
**Inventaris**. Kelas, Misi, dan Pencapaian baru berupa tempatnya; isinya menyusul. Dari permainan,
**MENU > Kembali ke Lobby**.

## Bertahan hidup
- Empat bar di kiri atas: **Health**, **Haus**, **Lapar**, **Stamina**. Penuh berarti aman.
- Haus habis dalam sekitar 22 menit, Lapar 30 menit; berlari membuatnya turun dua kali lebih cepat.
- Lari memakai Stamina (sekitar 14 detik), pulih saat jalan atau diam.
- Makan, minum, atau pakai obat untuk mengisinya. Tidur memulihkan Stamina dan sebagian Health.
- Lapar atau Haus kosong menggerus Health. Health habis: pingsan, bangun di gerbong kamar.

## Stasiun
Ada lima gaya bangunan yang bergantian tiap checkpoint. Rak minimarket terisi lagi di stasiun berikutnya.

## Koin dan Toko
- Berhenti di stasiun berikutnya memberi koin: 30, lalu naik 1% - 10% tiap checkpoint.
- Toko **Beli**: perbekalan 5 koin (Kotak P3K 10). Masuk ke tas.
- Toko **Upgrade**: senjata dan tas, mulai 20 koin lalu naik 5 tiap upgrade.
- Tas berisi 10 barang, +2 tiap upgrade.

## Cara main
| Aksi | HP | PC |
|---|---|---|
| Jalan / lari | joystick kiri bawah (geser jauh = lari) | WASD, Shift |
| Melihat | geser layar (geser kanan = melihat kanan) | tarik tetikus |
| Angkat barang | arahkan tanda **+**, tahan tombol tangan 1,5 detik | tahan E |
| Putar kanan / kiri / atas | tombol KANAN / KIRI / ATAS | R / L / U |
| Taruh | TARUH | Q |
| Makan / minum / obat | MAKAN / MINUM / PAKAI (saat memegangnya) | G |
| Buka tas / simpan barang | TAS / SIMPAN | B |
| Pintu, duduk, tidur | tombol yang muncul saat dekat | F |
| Kamera orang pertama / ketiga | KAMERA | V |
| Kereta jalan sendiri | OTOMATIS (di kabin) | C |
| Matikan kereta (berhenti dalam 10 detik) | STOP (di kabin) | X |

Mengemudi manual: duduk di kursi masinis, **AKI**, **MESIN**, tutup **PINTU**, lepas **PARKIR**,
**REM RANGKAIAN** ke LEPAS, lalu tekan **GAS** (reverser otomatis pindah ke MAJU). Rem lok dan reverser ada di
panel tambahan: tekan panah di samping panel rem.

Menu **MENU** membuka Pengaturan: tampilan, kontrol, grafis, audio, bahasa, dan info game.

Waktu: pagi 4:30, siang 5:35, sore 4:35, malam 5:00. Permainan tersimpan otomatis.

## Yang belum ada (tahap berikutnya)
Suhu, senjata, rarity loot, crafting, badai besar, musuh, tingkat kesulitan,
dan pantulan di air (pantulan baru ada di cermin gerbong kamar).

## Struktur
| Berkas | Isi |
|---|---|
| `src/App.gd` | Pintu masuk: pindah antara Lobby dan permainan |
| `src/Lobi.gd`, `src/LobiHud.gd`, `src/Muat.gd` | Lobby dan layar loading |
| `src/Karakter.gd` | Model karakter (dipakai Lobby dan permainan) |
| `src/Main.gd` | Waktu, Otomatis/Stop, checkpoint, simpan, menghubungkan semuanya |
| `src/Profil.gd`, `src/Dagang.gd`, `src/PanelDagang.gd` | Koin, tas, upgrade; isi dan panel Toko |
| `src/Stasiun.gd` | 50 nama stasiun dan hadiah koin |
| `src/Status.gd` | Health, Haus, Lapar, Stamina |
| `src/Pemain.gd` | Jalan, naik/turun kereta, kamera, karakter, cermin |
| `src/Pegang.gd`, `src/Barang.gd` | Angkat, putar, taruh, makan/minum, tabrakan barang |
| `src/Hud.gd`, `src/Menu.gd`, `src/Gaya.gd` | Kontrol sentuh, menu Pengaturan, gaya tampilan |
| `src/Atur.gd`, `src/Bahasa.gd` | Simpanan pengaturan dan terjemahan |
| `src/Sfx.gd` | Suara rekaman dan bunyi buatan kode |
| `src/Sim.gd` | Mesin, traksi, rem udara, kompresor, waspada |
| `src/Track.gd`, `src/World.gd` | Lintasan 2,2 km, salju, stasiun (lima gaya) |
| `src/Train.gd`, `src/Aset.gd` | Tiga gerbong dan pemuatan model |
| `tools/` | Skrip pembuat model (Blender), ikon, dan pengolah audio (tidak masuk APK) |

| `test/` | Tes otomatis |

Huruf Inter memakai lisensi OFL (`assets/font/Inter-LICENSE.txt`).
