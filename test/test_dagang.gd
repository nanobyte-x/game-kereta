extends SceneTree
# Tes koin, Toko, Inventaris, dan nama stasiun:  godot3-server -s test/test_dagang.gd
# (butuh aset sudah diimpor)

const Profil := preload("res://src/Profil.gd")
const Stasiun := preload("res://src/Stasiun.gd")
const Dagang := preload("res://src/Dagang.gd")

var main
var lobi
var langkah := 0
var t := 0.0
var gagal := 0

func _init() -> void:
	_bersih()
	_uji_profil()
	Directory.new().remove(Profil.BERKAS)
	main = load("res://Main.tscn").instance()
	get_root().add_child(main)

func _bersih() -> void:
	for f in ["user://simpan.json", "user://atur.cfg", Profil.BERKAS]:
		Directory.new().remove(f)

func cek(ok: bool, apa: String) -> void:
	print(("OK    " if ok else "GAGAL ") + apa)
	if not ok:
		gagal += 1

func selesai() -> void:
	print("GAGAL: %d" % gagal)
	_bersih()
	quit(1 if gagal else 0)

func _uji_profil() -> void:
	var p = Profil.new()
	p.muat()
	cek(p.koin == 0 and p.terisi() == 0 and p.kapasitas() == 10, "profil baru: 0 koin, tas 0/10")
	cek(p.beli("roti") == "koin", "tidak bisa beli tanpa koin")
	p.koin = 200
	cek(p.beli("roti") == "" and p.koin == 195 and p.jumlah("roti") == 1, "beli roti 5 koin")
	cek(p.beli("kotak_p3k") == "" and p.koin == 185, "beli kotak P3K 10 koin")
	for i in 8:
		p.beli("perban")
	cek(p.terisi() == 10 and p.beli("perban") == "penuh" and p.koin == 145, "tas penuh di 10, koin tidak terpotong")
	var harga := []
	for i in 4:
		harga.append(p.harga_upgrade("pisau"))
		p.upgrade("pisau")
	cek(harga == [20, 25, 30, 35] and p.level("pisau") == 5, "harga upgrade naik: %s" % str(harga))
	cek(p.upgrade("pisau") == "maks" and p.koin == 35, "pisau mentok di level 5")
	cek(p.upgrade("inventaris") == "" and p.kapasitas() == 12 and p.koin == 15, "upgrade tas jadi 12 slot")
	cek(p.upgrade("kapak") == "koin" and p.level("kapak") == 1, "upgrade ditolak bila koin kurang")
	var q = Profil.new()
	q.muat()
	cek(q.koin == 15 and q.level("pisau") == 5 and q.jumlah("perban") == 8 and q.kapasitas() == 12, "profil tersimpan")
	cek(Stasiun.NAMA.size() == 50 and Stasiun.nama(50) == Stasiun.nama(0), "50 nama stasiun, lalu berulang")
	var naik := true
	var h := Stasiun.hadiah(0.0)
	cek(h == 30.0, "hadiah pertama 30 koin")
	for i in 200:
		var b := Stasiun.hadiah(30.0)
		naik = naik and b >= 30.3 - 0.001 and b <= 33.0 + 0.001
	cek(naik, "hadiah berikutnya naik 1% - 10%")

func _papan(i: int) -> String:
	return main.world.stasiun[i].papan[0].text.replace("\n", " ")

# kereta "tiba": berpindah ke titik henti bangunan i lalu diam
func _tiba(i: int) -> int:
	main.sim.distance = main.track.stations[i].s
	main.sim.speed = 0.0
	main._sudah_jalan = true
	return main._cek_tiba()

func _uji_stasiun() -> void:
	cek(_papan(0) == "ASHFORD CENTRAL STATION" and _papan(1) == "WESTBRIDGE RAILWAY STATION", "nama awal di papan")
	cek(main._cek_tiba() == 0 and main.profil.koin == 0, "stasiun awal tidak memberi koin")
	var a := _tiba(1)
	cek(a == 30 and main.profil.koin == 30 and main.ke == 1, "checkpoint pertama +30 koin")
	cek(main.track.stations[0].name == "Northvale Terminal" and _papan(0) == "NORTHVALE TERMINAL", "bangunan di belakang ganti nama")
	cek(main._cek_tiba() == 0, "tidak dibayar dua kali")
	cek(_tiba(1) == 0, "stasiun yang sama tidak dibayar lagi")
	var b := _tiba(0)
	cek(b >= 30 and b <= 33 and main.ke == 2 and main.profil.koin == 30 + b, "checkpoint kedua +%d koin" % b)
	cek(_papan(1) == "BLACKRIDGE JUNCTION", "nama berikutnya %s" % _papan(1))
	var d: Dictionary = main.baca_simpanan()
	cek(int(d.get("ke", 0)) == 2 and float(d.get("upah", 0)) >= 30.0, "checkpoint tersimpan")

func _uji_tas() -> void:
	var p = main.pemain
	main.profil.tas = {"roti": 2, "senter": 1}
	main.sim.distance = main.track.stations[0].s
	p.pos = Vector3(0.0, 1.25, 16.0)
	p.yaw = 0.0
	p.pitch = -0.85
	p.update_kamera(0.0)
	var jumlah: int = main.barang.daftar.size()
	main._on_pressed("tas")
	cek(main.hud.tas_buka and main._jeda(), "tombol TAS membuka inventaris")
	var ids := []
	for b in main.hud.susun():
		ids.append(b.id)
	cek(ids == ["tutup_info", "tas_senter", "tas_roti"] or ids == ["tutup_info", "tas_roti", "tas_senter"], "isi tas di layar %s" % str(ids))
	main._on_pressed("tas_roti")
	cek(not main.hud.tas_buka and main.pegang.pegang != null and main.pegang.jenis() == "makanan", "roti dipegang")
	main.simpan()
	cek(main.baca_simpanan().items.size() == jumlah and main.profil.jumlah("roti") == 2, "yang masih dipegang tetap milik tas")
	main._on_pressed("batal")
	cek(main.pegang.pegang == null and main.profil.jumlah("roti") == 2, "BATAL mengembalikan ke tas")
	main._on_pressed("tas")
	main._on_pressed("tas_roti")
	main._on_pressed("makan")
	cek(main.pegang.pegang == null and main.profil.jumlah("roti") == 1 and main.barang.daftar.size() == jumlah, "makan roti dari tas")
	main._on_pressed("tas")
	main._on_pressed("tas_senter")
	main.pegang.update(0.016, false)
	cek(main.pegang.sah, "senter bisa ditaruh di lantai")
	main._on_pressed("taruh")
	cek(main.pegang.pegang == null and main.profil.jumlah("senter") == 0 and main.barang.daftar.size() == jumlah + 1, "senter pindah dari tas ke lantai")
	var senter: Dictionary = main.barang.daftar.back()
	main.pegang._angkat(senter)
	main._on_pressed("simpan")
	cek(main.pegang.pegang == null and main.profil.jumlah("senter") == 1 and main.barang.daftar.size() == jumlah, "SIMPAN memasukkan barang ke tas")
	cek(main.baca_simpanan().items.size() == jumlah, "letak barang ikut tersimpan")
	main.profil.tas = {"roti": 12}
	main.profil.tingkat = {}
	main.pegang._angkat(main.barang.daftar.back())
	main._on_pressed("simpan")
	cek(main.pegang.pegang != null, "tas penuh: barang tetap di tangan")
	main._on_pressed("batal")
	var perabot = null
	for b in main.barang.daftar:
		if b.kind == "lemari":
			perabot = b
	main.pegang._angkat(perabot)
	cek(not main.pegang.bisa_disimpan(), "perabot tidak bisa masuk tas")
	main._on_pressed("batal")

func _uji_toko() -> void:
	var f := File.new()
	f.open(Profil.BERKAS, File.WRITE)
	f.store_string(to_json({"koin": 40}))
	f.close()
	lobi = load("res://src/Lobi.gd").new()
	var atur = load("res://src/Atur.gd").new()
	atur.muat({})
	lobi.atur = atur
	lobi.sfx = load("res://src/Sfx.gd").new()
	get_root().add_child(lobi.sfx)
	get_root().add_child(lobi)
	lobi._on_tekan("info_toko")
	var ids := []
	for b in lobi.hud.susun():
		ids.append(b.id)
	cek("beli_perban" in ids and "beli_kompas" in ids and "tab_upgrade" in ids, "panel Toko terbuka")
	lobi._on_tekan("beli_biskuit")
	cek(lobi.profil.koin == 35 and lobi.profil.jumlah("biskuit") == 1, "beli biskuit lewat Toko")
	lobi._on_tekan("tab_upgrade")
	lobi._on_tekan("up_tongkat")
	cek(lobi.profil.koin == 15 and lobi.profil.level("tongkat") == 2, "upgrade tongkat lewat Toko")
	lobi._on_tekan("up_tongkat")
	cek(lobi.profil.koin == 15 and lobi.profil.level("tongkat") == 2, "koin kurang: level tetap")
	lobi.kembali()
	cek(lobi.hud.info == "", "tombol kembali menutup Toko")
	lobi._on_tekan("info_inventaris")
	ids = []
	for b in lobi.hud.susun():
		ids.append(b.id)
	cek("tas_biskuit" in ids and "tab_perlengkapan" in ids, "panel Inventaris di Lobby")

func _idle(delta) -> bool:
	t += delta
	match langkah:
		0:
			if t > 0.3:
				main.hud.help = false
				_uji_stasiun()
				_uji_tas()
				main.queue_free()
				langkah = 1
				t = 0.0
		1:
			if t > 0.2:
				_uji_toko()
				selesai()
	return false
