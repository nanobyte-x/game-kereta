# Rencana pengerjaan

Ringkasan per tahap dari dokumen desain (`Games.zip`, 27 Des 2026). Dokumen aslinya milik pengguna dan
tidak disimpan di repo ini; minta dilampirkan lagi saat mengerjakan tahap yang butuh rinciannya.
Tiap tahap menghasilkan APK yang bisa dites.

| Tahap | Isi | Status |
|---|---|---|
| 1 | Revisi tampilan: tembok putih bersih, cermin lebih kecil, gelas biru digeser, alat dinding, rel tidak belang, matahari/bulan | v0.5 |
| 2 | HUD & kabin baru, menu Pengaturan (Tampilan, Kontrol, Grafis, Audio, Bahasa, Tentang), audio, bahasa Indonesia/Inggris | v0.6 |
| 3 | Layar loading (tips, bar progres) dan Lobby | v0.7 |
| 4 | Koin, Toko (Beli & Upgrade), inventory, 50 nama stasiun | v0.8 |
| - | Permintaan 1 Jan 2027: lima gaya stasiun, indikator Health/Haus/Lapar/Stamina | v0.9 |
| 5 | Misi harian/mingguan, Pencapaian, Kelas | berikutnya |
| 6 | Pemandangan Lobby (taman, air terjun) dan pemolesan performa | |

## Yang perlu ditanyakan ke pengguna
- Layar loading diminta dibuat dengan HTML/CSS/JS; itu tidak bisa jalan di dalam game Godot, jadi dibuat ulang
  di Godot. Versi HTML terpisah bisa dibuat bila diminta.

## Keputusan tahap 4 (dipakai apa adanya sampai pengguna minta lain)
- Harga upgrade: 20, 25, 30, ... per perlengkapan (dijawab pengguna 29 Des).
- Senjata mulai di Lv 1; levelnya disimpan tetapi belum berefek (senjata belum ada di game).
- Tas: 10 slot, satu barang satu slot, +2 tiap upgrade (maks Lv 10 = 28).
- Koin checkpoint: 30, lalu tiap checkpoint berikutnya x (1 + acak 1%-10%), berlipat tanpa batas atas.

## Keputusan v0.9 (dipakai apa adanya sampai pengguna minta lain)
- Bar Haus dan Lapar penuh = kenyang; habis dalam ~22 dan ~30 menit, dua kali lebih cepat saat lari.
- Stamina ~14 detik lari; kosong berarti jalan dulu sampai pulih 25%. Lobby tidak memakai stamina.
- Health turun bila Haus/Lapar habis, pulih bila keduanya di atas 40. Habis = pingsan tanpa kehilangan koin.
- Gaya stasiun = nomor stasiun % 5. Nama merek di papan karangan (bukan merek asli).
