# Last Train — catatan serah terima

Game Android (Godot **3.5.2**, GLES2, GDScript). Survival di dunia beku; kereta 3 gerbong jadi rumah berjalan.
Pengguna berbicara bahasa Indonesia santai (gw/lu). HP uji: RAM 6 GB.

## Status (27 Des 2026)
- Versi **0.3** sudah di `main`, build APK sukses (artifact `last-train-apk`, APK ±41 MB).
- Ada di 0.3: 3 gerbong (kabin, genset, tempat tinggal), 2 stasiun + minimarket, karakter orang pertama/ketiga,
  cermin, angkat/putar/taruh barang, Otomatis, Stop 10 detik, Makan/Minum, durasi waktu, ikon.
- Belum ada: status lapar/haus/suhu, inventory, crafting, rarity loot, badai besar, musuh, tingkat kesulitan,
  pantulan di kaca jendela dan air.
- Belum diuji di HP: performa, rasa sentuhan, tembus/nyangkut.
- **Menunggu:** daftar revisi dan update dari pengguna (teks + screenshot). Belum ada isinya.

## Aturan dari pengguna
- Geser layar tidak boleh terbalik. Crosshair "+" tepat di tengah, opacity 30%.
- Waktu: pagi 4:30, siang 5:35, sore 4:35, malam 5:00.
- Tombol muncul hanya saat relevan. Tangan putih ditahan 1,5 detik untuk mengangkat. Stop berhenti bertahap 10 detik.
- PC: R putar kanan, L putar kiri, U putar ke atas, Q taruh.
- Barang tidak boleh tembus atau menempel menimpa barang lain.
- Dokumen desain (`File.md`, `Info.md`), gambar referensi, karakter, dan ikon asli ada di `Lengkap.zip` milik
  pengguna, **tidak** disimpan di repo ini (repo publik). Minta dilampirkan lagi bila perlu.

## Susunan
- `src/` kode game; `test/test_sim.gd`, `test/test_game.gd` tes; `.github/workflows/android.yml` build APK.
- `tools/model/*.py` pembuat model (Blender `bpy`, bake Cycles ke atlas). `CEPAT=1` untuk bake kasar.
  Urutan: `tekstur.py`, lalu `gerbong_dalam.py [tinggal genset kabin]`, `stasiun.py`, `luar.py`, `perabot.py`,
  lalu `tools/atur_impor.py`.
- `tools/ringankan_karakter.py <glb asli>` memisahkan tekstur karakter. Jangan tanam tekstur di GLB (jadi 60 MB).
- Koordinat: Blender (x, y maju, z atas) ke Godot (x, z, -y). Lantai 1,25.
- Tata letak barang ada di `tools/model/gerbong_dalam.py` **dan** `assets/lt/tinggal.json`; ubah keduanya.

## Jebakan yang sudah ketemu
- Impor: jangan `--editor --quit` (impor terpotong). Jalankan editor, hentikan setelah `tools/cek_impor.py` lolos.
  Sesudahnya `git checkout assets/tex/decal.png.import`.
- Tes pakai `godot3-server`. Lewat xvfb, delta terlalu besar dan tes gagal palsu.
- `:=` sering gagal parse di 3.5; pakai `=`.
- Cermin: jangan `render_target_v_flip` bersama frustum offset (mesh terpotong); balik lewat UV.
- Artifact GitHub tidak bisa diunduh dari sesi cloud. Cek paket dengan `--export-pack` lalu `--main-pack`.
- Kunci debug APK disimpan di cache Actions (`debug-keystore-v1`). Kalau cache hilang, APK baru tidak bisa
  menimpa yang lama (harus uninstall dulu).
