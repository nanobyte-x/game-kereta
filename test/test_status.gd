extends SceneTree
# Tes kondisi pemain (Health, Haus, Lapar, Stamina) dan lima gaya stasiun:
#   godot3-server -s test/test_status.gd

const Status := preload("res://src/Status.gd")
const Stasiun := preload("res://src/Stasiun.gd")

var main
var langkah := 0
var t := 0.0
var gagal := 0
var _awal := {}

func _init() -> void:
	for n in ["simpan.json", "atur.cfg", "profil.json"]:
		Directory.new().remove("user://" + n)
	_uji_status()
	Engine.time_scale = 4.0
	main = load("res://Main.tscn").instance()
	get_root().add_child(main)

func cek(ok: bool, apa: String) -> void:
	print(("OK    " if ok else "GAGAL ") + apa)
	if not ok:
		gagal += 1

func lanjut() -> void:
	langkah += 1
	t = 0.0

func selesai() -> void:
	print("GAGAL: %d" % gagal)
	for n in ["simpan.json", "atur.cfg", "profil.json"]:
		Directory.new().remove("user://" + n)
	quit(1 if gagal else 0)

func _uji_status() -> void:
	var s = Status.new()
	cek(s.health == 100.0 and s.haus == 100.0 and s.lapar == 100.0 and s.stamina == 100.0, "mulai penuh")
	for i in 60:
		s.update(1.0, false)
	cek(s.haus < 96.0 and s.haus > 90.0 and s.lapar < 97.0 and s.lapar > s.haus, "haus dan lapar turun pelan (haus lebih cepat)")
	var n := 0
	while s.bisa_lari() and n < 100:
		s.update(1.0, true)
		n += 1
	cek(n >= 12 and n <= 18 and s.stamina == 0.0 and s.lelah, "stamina habis setelah %d detik lari" % n)
	s.update(1.5, false)
	s.update(1.0, false)
	cek(not s.bisa_lari(), "belum boleh lari lagi sebelum pulih cukup")
	for i in 5:
		s.update(1.0, false)
	cek(s.bisa_lari(), "boleh lari lagi setelah pulih")
	s.haus = 0.0
	s.lapar = 0.0
	var h: float = s.health
	s.update(60.0, false)
	cek(s.health < h - 20.0, "health turun bila haus dan lapar habis")
	s.pakai("botol_air")
	s.pakai("roti")
	cek(s.haus == 40.0 and s.lapar == 25.0, "minum dan makan memulihkan")
	h = s.health
	s.pakai("kotak_p3k")
	cek(s.health == min(100.0, h + 70.0), "kotak P3K memulihkan health")
	s.haus = 80.0
	s.lapar = 80.0
	s.health = 50.0
	s.update(90.0, false)
	cek(s.health > 58.0, "health pulih sendiri bila cukup makan dan minum")
	var s2 = Status.new()
	s2.dari_data(s.ke_data())
	cek(abs(s2.health - s.health) < 0.2 and abs(s2.haus - s.haus) < 0.2, "data status bisa disimpan dan dimuat")
	s2.dari_data("rusak")
	cek(s2.health > 0.0, "data rusak diabaikan")

# kotak tabrakan (x0,x1,z0,z1) bersinggungan?
func _kena(a: Array, b: Array) -> bool:
	return a[0] < b[1] and a[1] > b[0] and a[2] < b[3] and a[3] > b[2]

func _idle(delta) -> bool:
	t += delta
	if main == null or not main.siap:
		return false
	var p = main.pemain
	var st = main.status
	if t > 60.0:
		cek(false, "macet di langkah %d" % langkah)
		selesai()
	match langkah:
		0:
			main.hud.help = false
			# kelima gaya: bisa dimuat, jalur peron dan depan pintu toko tetap kosong
			var jalur := [-4.9, -1.76, -8.0, 24.0]
			var depan_pintu := [-6.15, -4.9, 8.3, 9.8]
			for g in 5:
				main.world.ganti_gaya(0, g)
				var kotak: Array = main.world.tembok_stasiun(0)
				var halang := 0
				for k in kotak:
					if _kena(k, jalur) or _kena(k, depan_pintu):
						halang += 1
				cek(main.world.stasiun[0].luar.badan.mesh != null and main.world.stasiun[0].tembok_gaya.size() > 10 and halang == 0,
					"gaya %d terpasang, peron dan pintu toko tidak terhalang" % g)
			main._pasang_nama()
			cek(main.world.stasiun[0].gaya == 0 and main.world.stasiun[1].gaya == 1, "stasiun pertama dan kedua beda gaya")
			# rak minimarket diisi ulang
			var jumlah: int = main.barang.daftar.size()
			var hapus = null
			for it in main.barang.daftar:
				if it.ruang == "s1" and main.aset.benda_info[it.kind].jenis == "makanan":
					hapus = it
					break
			main.barang.hapus(hapus)
			main._isi_ulang(1)
			cek(main.barang.daftar.size() == jumlah, "rak yang kosong diisi lagi")
			main._isi_ulang(1)
			cek(main.barang.daftar.size() == jumlah, "tidak menumpuk barang dua kali")
			p.pos = Vector3(0, 1.25, 16.0)
			p.yaw = 0.0
			main.hud.joy = Vector2(0, -1)
			main.hud.lari = true
			lanjut()
		1:
			if t > 1.0:
				cek(st.stamina < 99.0 and p.laju() > 3.0, "lari memakai stamina (%.0f)" % st.stamina)
				st.stamina = 0.5
				lanjut()
		2:
			if t > 0.6:
				cek(st.lelah and p.laju() <= 1.6, "stamina habis: hanya bisa jalan")
				main.hud.joy = Vector2.ZERO
				main.hud.lari = false
				# perban dari tas
				main.profil.tas = {"perban": 1, "botol_air": 1}
				st.health = 40.0
				st.haus = 30.0
				p.pos = Vector3(0, 1.25, 16.0)
				main._on_pressed("tas")
				main._on_pressed("tas_perban")
				main._isi_hud(false, false)
				var ada := false
				for b in main.hud.susun():
					ada = ada or b.id == "pakai"
				cek(ada, "tombol PAKAI muncul saat memegang perban")
				main._on_pressed("pakai")
				cek(main.pegang.pegang == null and abs(st.health - 65.0) < 1.0 and main.profil.jumlah("perban") == 0,
					"perban dipakai: health %.0f" % st.health)
				main._on_pressed("tas")
				main._on_pressed("tas_botol_air")
				main._on_pressed("minum")
				cek(abs(st.haus - 70.0) < 1.0 and main.profil.jumlah("botol_air") == 0, "minum dari tas: haus %.0f" % st.haus)
				# health penuh: perban tidak terbuang
				main.profil.tas = {"perban": 1}
				st.health = 100.0
				main._on_pressed("tas")
				main._on_pressed("tas_perban")
				main._on_pressed("pakai")
				cek(main.pegang.pegang != null and main.profil.jumlah("perban") == 1, "health penuh: perban tidak terpakai")
				main._on_pressed("batal")
				st.health = 77.0
				main.simpan()
				var d: Dictionary = main.baca_simpanan()
				cek(d.has("status") and abs(d.status[0] - 77.0) < 0.5, "status ikut tersimpan")
				# pingsan
				st.health = 0.0
				st.haus = 0.0
				lanjut()
		3:
			if t > 0.3 and _awal.empty():
				_awal = {"gelap": main.hud.gelap}
				cek(main._tidur_t >= 0.0 and st.health >= 39.0 and p.dalam, "health habis: pingsan, bangun di gerbong")
			if t > 5.0:
				cek(main._tidur_t < 0.0 and main.hud.gelap == 0.0 and st.haus >= 34.0, "sadar lagi")
				selesai()
	return false
