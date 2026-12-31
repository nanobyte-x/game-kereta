extends SceneTree
# Tes alur loading -> Lobby -> permainan -> Lobby tanpa tampilan:  godot3-server -s test/test_lobi.gd
# (butuh aset sudah diimpor)

const Lobi := preload("res://src/Lobi.gd")
const Main := preload("res://src/Main.gd")
const PETAK := 0.2

var app
var langkah := 0
var t := 0.0
var gagal := 0

func _init() -> void:
	Directory.new().remove("user://simpan.json")
	Directory.new().remove("user://atur.cfg")
	Directory.new().remove("user://profil.json")
	Engine.time_scale = 8.0
	app = load("res://App.tscn").instance()
	get_root().add_child(app)

func cek(ok: bool, apa: String) -> void:
	print(("OK    " if ok else "GAGAL ") + apa)
	if not ok:
		gagal += 1

func lanjut() -> void:
	langkah += 1
	t = 0.0

func selesai() -> void:
	print("GAGAL: %d" % gagal)
	Directory.new().remove("user://simpan.json")
	Directory.new().remove("user://atur.cfg")
	Directory.new().remove("user://profil.json")
	quit(1 if gagal else 0)

func siap_lobi() -> bool:
	return not app.sibuk and app.adegan is Lobi

func siap_main() -> bool:
	return not app.sibuk and app.adegan is Main and app.adegan.siap

func ada_tombol(l, id: String) -> bool:
	for b in l.hud.susun():
		if b.id == id:
			return true
	return false

# semua petak yang bisa dicapai dengan berjalan dari titik muncul: petak -> tinggi kaki
func jelajah(l) -> Dictionary:
	var awal := Vector2(round(l.AWAL.x / PETAK), round(l.AWAL.z / PETAK))
	var dikunjungi := {awal: 0.0}
	var antre := [awal]
	var i := 0
	while i < antre.size():
		var s: Vector2 = antre[i]
		i += 1
		var h: float = dikunjungi[s]
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var n: Vector2 = s + d
			var p: Vector2 = n * PETAK
			if dikunjungi.has(n) or abs(p.x) > 13.2 or p.y < -13.0 or p.y > 14.7:
				continue
			if l._dorong(p, h).distance_to(p) > 0.01:
				continue
			dikunjungi[n] = l.tanah(p, h)
			antre.append(n)
	return dikunjungi

# adakah petak terjangkau yang berjarak < r dari titik (mendatar) pada ketinggian y
func terjangkau(peta: Dictionary, titik: Vector2, y: float, r: float) -> bool:
	for n in peta:
		if (n * PETAK).distance_to(titik) < r and abs(peta[n] - y) < 0.3:
			return true
	return false

func _idle(delta) -> bool:
	t += delta
	if t > 600.0:
		cek(false, "macet di langkah %d" % langkah)
		selesai()
	var l = app.adegan
	match langkah:
		0:
			if siap_lobi() and not app.muat.visible:
				cek(true, "layar loading selesai, Lobby tampil")
				cek(l.pos.distance_to(l.AWAL) < 0.1 and l.tp, "muncul di titik awal, orang ketiga")
				cek(not l.ada_simpanan and not ada_tombol(l, "duduk"), "belum ada simpanan, tombol DUDUK tersembunyi")
				var peta := jelajah(l)
				for id in l.GEDUNG:
					var g: Dictionary = l.GEDUNG[id]
					cek(terjangkau(peta, Vector2(g.titik.x, g.titik.z), g.titik.y, g.r * 0.8), "gedung %s bisa didatangi" % g.nama)
				var sampai := 0
				for k in l.kursi:
					if terjangkau(peta, Vector2(k[0], k[2]), k[1] - 0.5, 1.4):
						sampai += 1
				cek(sampai == l.kursi.size(), "semua bangku terjangkau (%d/%d)" % [sampai, l.kursi.size()])
				cek(terjangkau(peta, Vector2(0, 14.0), 1.2, 2.0) or terjangkau(peta, Vector2(-6.7, 12.0), 1.2, 1.0), "teras belakang bisa dinaiki lewat tangga")
				Engine.time_scale = 1.0      # lompatan singkat: jangan dipercepat
				l.lompat()
				lanjut()
		1:
			if l.pos.y > 0.4:
				cek(true, "bisa melompat (%.2f m)" % l.pos.y)
				lanjut()
		2:
			if l.di_lantai:
				cek(abs(l.pos.y) < 0.01, "mendarat lagi")
				Engine.time_scale = 8.0
				l.hud.joy = Vector2(0, -1)
				lanjut()
		3:
			if l.hud.dialog or t > 40.0:
				l.hud.joy = Vector2.ZERO
				cek(l.hud.dialog and l.di_portal(), "menginjak kotak cahaya memunculkan pilihan (z=%.2f)" % l.pos.z)
				cek(ada_tombol(l, "mulai") and ada_tombol(l, "batal"), "tombol MULAI dan BATAL ada")
				l._on_tekan("batal")
				lanjut()
		4:
			if t > 1.0:
				cek(not l.hud.dialog, "BATAL menutup pilihan dan tidak muncul lagi selama masih di kotak")
				l.pos = Vector3(-8.0, 0, 0)
				lanjut()
		5:
			if t > 0.5:
				# bangku pertama di lantai bawah
				for i in l.kursi.size():
					var k: Array = l.kursi[i]
					if k[1] < 0.6:
						l.pos = Vector3(k[0], 0, k[2] - 0.6)
						break
				lanjut()
		6:
			if t > 0.5:
				cek(ada_tombol(l, "duduk"), "tombol DUDUK muncul dekat bangku")
				l._on_tekan("duduk")
				lanjut()
		7:
			if t > 0.5:
				cek(l.duduk >= 0 and ada_tombol(l, "berdiri"), "duduk di bangku")
				l._on_tekan("berdiri")
				lanjut()
		8:
			if t > 1.0:
				cek(l.duduk < 0 and l.di_lantai and l.pos.y < 0.1, "berdiri lagi")
				for id in l.GEDUNG:
					l.pos = l.GEDUNG[id].titik
					cek(l.gedung_dekat() == id, "dekat %s" % id)
				l.pos = l.GEDUNG.toko.titik
				lanjut()
		9:
			if t > 0.5:
				cek(ada_tombol(l, "info_toko"), "tombol BUKA TOKO muncul")
				l._on_tekan("info_toko")
				cek(l.hud.info == "toko" and ada_tombol(l, "tutup_info"), "panel Toko terbuka")
				l.kembali()
				cek(l.hud.info == "", "tombol kembali menutup panel")
				l.kembali()
				cek(l.hud.menu, "tombol kembali membuka menu")
				l.kembali()
				cek(not l.hud.menu, "menu tertutup lagi")
				l._on_tekan("kamera")
				cek(not l.tp, "kamera orang pertama")
				l._on_tekan("kamera")
				l.pos = Vector3(0, 0, 3.0)
				lanjut()
		10:
			if t > 0.5:
				l.pos = Vector3(0, 0, 0)
				lanjut()
		11:
			if l.hud.dialog or t > 10.0:
				cek(l.hud.dialog, "masuk kotak lagi: pilihan muncul lagi")
				l._on_tekan("mulai")
				cek(app.sibuk and app.muat.visible, "MULAI menampilkan layar loading")
				lanjut()
		12:
			if siap_main() and not app.muat.visible:
				cek(app.adegan.barang.daftar.size() > 40, "permainan dimulai (%d barang)" % app.adegan.barang.daftar.size())
				l.hud.help = false
				l.pemain.pos = Vector3(0, 1.25, -0.3)
				l._on_pressed("otomatis")
				lanjut()
		13:
			if l.sim.distance > 30.0 or t > 120.0:
				cek(l.sim.distance > 30.0, "kereta jalan (%.0f m)" % l.sim.distance)
				l._on_aksi("lobi")
				lanjut()
		14:
			if siap_lobi() and not app.muat.visible:
				cek(l.ada_simpanan, "kembali ke Lobby, simpanan tercatat")
				l.pos = Vector3(0, 0, 0)
				lanjut()
		15:
			if l.hud.dialog or t > 10.0:
				l._on_tekan("mulai")
				lanjut()
		16:
			if siap_main() and not app.muat.visible:
				cek(l.sim.distance > 30.0, "lanjut dari simpanan (%.0f m)" % l.sim.distance)
				l._on_aksi("ulang")
				lanjut()
		17:
			if siap_lobi() and not app.muat.visible:
				cek(not l.ada_simpanan, "mulai ulang: kembali ke Lobby tanpa simpanan")
				selesai()
	return false
