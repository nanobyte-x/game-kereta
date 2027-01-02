# Last Train — catatan serah terima

Game Android (Godot **3.5.2**, GLES2, GDScript). Survival di dunia beku; kereta 3 gerbong jadi rumah berjalan.
Pengguna berbicara bahasa Indonesia santai (gw/lu). HP uji: RAM 6 GB.

## Status (2 Jan 2027)
- Versi **0.9** di `main` (artifact `last-train-apk`), belum diuji pengguna di HP.
- 0.9 (permintaan 1 Jan): 5 gaya stasiun dari gambar desain pengguna (`Desain_stasiun.zip`, tidak disimpan di
  repo) dan indikator Health/Haus/Lapar/Stamina. Bar penuh = baik. Perban, P3K, dan obat sekarang bisa dipakai
  (tombol PAKAI). Health habis = pingsan: kereta berhenti, bangun di gerbong kamar, koin tidak berkurang.
  Angka laju ada di atas `Status.gd` (keputusan sendiri, belum dikonfirmasi pengguna).
- 0.8 (tahap 4): koin, Toko (Beli & Upgrade), Inventaris + tombol TAS di permainan, 50 nama stasiun,
  8 model barang baru. Keputusan yang diambil ada di akhir `ROADMAP.md`. Belum berefek: senjata, Senter,
  Baterai, Kompas (belum ada sistem senjata/gelap). Bentuk model roti masih seperti
  balok, perlu dirapikan (`perabot.py`, bake ulang ~25 menit).
- Tahap berikutnya (5): Misi, Pencapaian, Kelas.
- 0.7 (tahap 3): layar loading (dibuat di Godot, bukan HTML) dan Lobby. Toko/Kelas/Misi/Pencapaian/Inventaris
  baru tempat + panel "Segera hadir"; isinya tahap 4-5. Air terjun/taman tahap 6.
- Pengguna sudah menguji 0.6: lancar, belum ada bug.
- 0.6.1: jalan biasa dipelankan 2,2 -> 1,5 m/s (terasa seperti lari), lari baru aktif bila joystick ditarik 1,6x.
- 0.6 (tahap 2): HUD baru sesuai contoh desain, menu Pengaturan 6 tab, audio dari rekaman pengguna, bahasa
  Indonesia/Inggris, meteran kabin kV/BAR/A. Belum ada sistem penumpang (HUD menampilkan 1/5 apa adanya).
  Ping dan chat di Pengaturan sengaja nonaktif (belum ada mode online).
- 0.5 (tahap 1 dari `ROADMAP.md`): tembok gerbong/kabin putih bersih tanpa noda (`tekstur.py` `bersih.jpg`),
  daun pintu dalam bersih, cat luar bersih, cermin lebih sempit, termos biru di meja masinis digeser ke kiri,
  papan perkakas baru (`tools/model/perkakas.py`), rel tidak belang (bantalan jauh dilukis di tekstur),
  matahari & bulan di langit (`Langit.gd`), papan nama stasiun dibuat di Godot (hasil bake lama hitam karena
  dua papan saling menimpa).
- Target dari pengguna: **minimal 25-30+ FPS di Ringan, Sedang, dan Tinggi** di HP Android. 0.3 hanya 9-12 FPS;
  0.4 terukur 22-40 FPS di 400-467p (laporan dari HP pengguna).
- Ada di game: koin/Toko/Inventaris, 3 gerbong (kabin, genset, tempat tinggal), 2 stasiun (5 gaya bergantian) + minimarket, status pemain, karakter orang pertama/ketiga,
  cermin, angkat/putar/taruh barang, Otomatis, Stop 10 detik, Makan/Minum, durasi waktu, ikon.
- Belum ada: lihat `ROADMAP.md`; juga suhu, crafting, rarity loot, badai besar, musuh, tingkat
  kesulitan, pantulan di kaca jendela dan air.

## Performa (GLES2)
- Tiap instance MultiMesh / partikel = 1 draw call. Jangan pakai untuk benda kecil yang banyak; gabung jadi
  satu mesh (`World._gabung`, `_petak`) atau gerakkan di shader (`Salju.gd`).
- Jangan pakai ProceduralSky (membuat tekstur di CPU tiap warna berubah); pakai `Langit.gd`.
- 3D digambar di viewport sendiri (`Layar3D.gd`), HUD di resolusi asli. Sisi pendek 540/720/900, turun
  otomatis bila FPS < 30. Posisi 3D ke HUD lewat `layar3d.ke_hud()`.
- Sisa beban kalau masih kurang: tiap gerbong ±150 draw, barang digambar satu-satu. Gedung luar stasiun
  cuma 2 draw call (`Badan` + `Tanda`, satu atlas per gaya).
- Daerah tanpa salju (toko, atap peron, gerbong) ditulis manual di shader `Salju.gd`; ubah bila tata letak
  `tools/model/stasiun.py` (toko), `KANOPI` di `stasiun_gaya.py`, atau ukuran gerbong berubah.

## Aturan dari pengguna
- Geser layar tidak boleh terbalik. Crosshair "+" tepat di tengah, opacity 30%.
- Waktu: pagi 4:30, siang 5:35, sore 4:35, malam 5:00.
- Tombol muncul hanya saat relevan. Tangan putih ditahan 1,5 detik untuk mengangkat. Stop berhenti bertahap 10 detik.
- PC: R putar kanan, L putar kiri, U putar ke atas, Q taruh.
- Barang tidak boleh tembus atau menempel menimpa barang lain.
- Dokumen desain (`File.md`, `Info.md`), gambar referensi, karakter, dan ikon asli ada di `Lengkap.zip` milik
  pengguna, **tidak** disimpan di repo ini (repo publik). Minta dilampirkan lagi bila perlu.

## HUD, bahasa, suara
- Teks ditulis dalam bahasa Indonesia; terjemahan Inggris ditambahkan di `Bahasa.gd` dan dipanggil dengan `tr()`.
  `locale/fallback` harus tetap `"id"`.
- Pengaturan di `user://atur.cfg` (`Atur.gd`), terpisah dari `simpan.json`.
- Ikon HUD: `tools/ui/buat_ikon.py <Last-Train.png>`; urutan nama harus sama dengan `Gaya.IKON`.
- Audio: `tools/audio/olah.py <folder Audio dari Games.zip>`. Titik loop klakson ditulis di `Sfx.gd`.

## Susunan
- Koin, isi tas, dan level upgrade di `user://profil.json` (`Profil.gd`), terpisah dari `simpan.json` sehingga
  tidak ikut terhapus saat perjalanan diulang. Isi & harga Toko di `Dagang.gd`, panelnya `PanelDagang.gd`
  (dipakai Lobby dan permainan). Barang yang dikeluarkan dari tas baru berkurang saat ditaruh/dipakai.
- Hanya ada 2 posisi stasiun di dunia; `Main._pasang_nama()` mengganti nama (`Stasiun.gd`) dan gaya
  (`World.ganti_gaya`, gaya = nomor stasiun % 5) tiap checkpoint. `Main._isi_ulang` mengisi lagi rak toko.
- Bagian dalam minimarket (`tools/model/stasiun.py` -> `lt_toko*`) sama di semua stasiun; bagian luar dari
  `tools/model/stasiun_gaya.py` -> `assets/lt/st0..st4` + `tanda.jpg` (semua papan; nama merek karangan).
  Tabrakan per gaya di `st*.json`, yang sama di semua gaya di `World.TETAP`.
- Status pemain di `Status.gd` (disimpan di `simpan.json`, kunci `status`).
- Ikon barang: `tools/ui/buat_ikon_barang.py` (sesudah `perabot.py`; urutan = `Dagang.IKON`).
- Adegan utama `App.tscn` (`App.gd`): loading, Lobby (`Lobi.gd`, `LobiHud.gd`), permainan (`Main.tscn`).
  Lobby dibuat `tools/model/lobi.py` (3 atlas + `lobi.json` berisi kotak tabrakan dan bangku). Latar loading
  `assets/ui/muat.jpg` = render malam dari game sendiri lalu diolah dengan PIL.
- `src/` kode game; `test/test_sim.gd`, `test/test_game.gd`, `test/test_lobi.gd`, `test/test_dagang.gd`,
  `test/test_status.gd` tes; `.github/workflows/android.yml` build APK.
- `tools/model/*.py` pembuat model (Blender `bpy`, bake Cycles ke atlas). `CEPAT=1` untuk bake kasar.
  Urutan: `tekstur.py`, lalu `gerbong_dalam.py [tinggal genset kabin]`, `stasiun.py`, `stasiun_gaya.py [0 1 2 3 4]` (±4 menit per
  gaya di 2 core), `luar.py`, `perabot.py`,
  lalu `tools/atur_impor.py`.
- `tools/ringankan_karakter.py <glb asli>` memisahkan tekstur karakter. Jangan tanam tekstur di GLB (jadi 60 MB).
- Koordinat: Blender (x, y maju, z atas) ke Godot (x, z, -y). Lantai 1,25.
- Tata letak barang ada di `tools/model/gerbong_dalam.py` **dan** `assets/lt/tinggal.json`; ubah keduanya.

## Jebakan yang sudah ketemu
- Label3D billboard tampil terbalik di viewport `render_target_v_flip`; arahkan manual memakai basis kamera.
- `godot3-server` tidak mengirim `Input.parse_input_event` sendiri; panggil `Input.flush_buffered_events()` di tes.
- Impor: jangan `--editor --quit` (impor terpotong). Jalankan editor, hentikan setelah `tools/cek_impor.py` lolos.
  Sesudahnya `git checkout assets/tex/decal.png.import`.
- Tes pakai `godot3-server`. Lewat xvfb, delta terlalu besar dan tes gagal palsu.
- `godot3-server` tidak bisa export (malah menjalankan game). Export pakai `xvfb-run godot --export-pack`.
- `:=` sering gagal parse di 3.5; pakai `=`.
- Screenshot lewat xvfb bisa crash "Illegal instruction" (llvmpipe) di sebagian mesin; pakai
  `GALLIUM_OVERRIDE_CPU_CAPS=sse4.1`. Proses bisa tidak menutup sendiri: `OS.kill(OS.get_process_id())`.
- `load_interactive`: lepaskan loader (`l = null`) sebelum `load()` berkas yang sama, atau dikira melingkar.
- Kamera Lobby hanya berhenti di kotak `padat()` yang cukup tinggi; benda tinggi (patung) perlu kotak sendiri.
- Cermin: jangan `render_target_v_flip` bersama frustum offset (mesh terpotong); balik lewat UV.
- Proses latar (bake) mati bila sesi cloud berhenti; bake `perabot.py` ~25 menit di 2 core, tunggu sampai selesai.
- Artifact GitHub tidak bisa diunduh dari sesi cloud. Cek paket dengan `--export-pack` lalu `--main-pack`.
- `godot3-server` crash (SIGILL/SEGV) saat resource mesh dibebaskan; `World` menyimpan mesh tiap gaya.
- Dua objek bake di tempat yang sama (misalnya dua papan nama) saling menutupi dan tampil hitam.
- `lib.make_textures()` dilewati bila `tools/model/tex/decal.png` ada. `assets/tex/cat_*.jpg` = hasilnya
  diperkecil ke 512.
- Kunci debug APK disimpan di cache Actions (`debug-keystore-v1`). Kalau cache hilang, APK baru tidak bisa
  menimpa yang lama (harus uninstall dulu).
