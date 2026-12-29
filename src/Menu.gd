extends Control
# Jendela Pengaturan (digambar dari kode). Terbuka selama hud.menu = true.

signal ubah(kunci)
signal aksi(id)
signal tutup()

const Bahasa := preload("res://src/Bahasa.gd")
const VERSI := "0.7"
const W := 1040.0
const H := 640.0
const TAB := [["tampilan", "Tampilan", "monitor"], ["kontrol", "Kontrol", "gamepad"], ["grafis", "Grafis", "grafik"],
	["audio", "Audio", "speaker"], ["bahasa", "Bahasa", "globe"], ["tentang", "Tentang", "info"]]

var hud
var atur
var di_lobi := false
var gaya
var info := {"res": 0, "fps": 0}
var tab := "tampilan"
var yakin := false                  # "Mulai dari awal" sudah ditekan sekali
var _logo: Texture
var _geser := {}                    # index jari -> baris slider yang sedang digeser
var _t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0
	visible = false
	_logo = load("res://assets/ui/logo.png")

func _process(dt: float) -> void:
	if visible != hud.menu:
		visible = hud.menu
		yakin = false
		_geser.clear()
		update()
	_t -= dt
	if visible and _t <= 0.0:
		_t = 0.5
		update()

# ---------------------------------------------------------------- tata letak
func jendela() -> Rect2:
	var v := get_viewport_rect().size
	return Rect2(floor((v.x - W) * 0.5), floor((v.y - H) * 0.5), W, H)

func isi() -> Rect2:
	var j := jendela()
	return Rect2(j.position + Vector2(262, 100), Vector2(W - 282, H - 118))

func _rect_tab(i: int) -> Rect2:
	var j := jendela()
	return Rect2(j.position + Vector2(20, 104 + i * 86), Vector2(228, 76))

func _rect_tutup() -> Rect2:
	var j := jendela()
	return Rect2(j.end.x - 92, j.position.y + 10, 70, 66)

func _saklar(kunci: String, ikon: String, judul: String, ket: String, mati := false) -> Dictionary:
	return {"jenis": "saklar", "kunci": kunci, "ikon": ikon, "judul": judul, "ket": ket, "mati": mati}

func _geseran(kunci: String, ikon: String, judul: String, ket: String, a: float, b: float) -> Dictionary:
	return {"jenis": "geser", "kunci": kunci, "ikon": ikon, "judul": judul, "ket": ket, "min": a, "maks": b}

func _baris() -> Array:
	match tab:
		"tampilan":
			return [
				_saklar("", "sinyal", "Tampilkan Ping", "Tersedia saat sudah ada mode online.", true),
				_saklar("tampil_fps", "fps", "Tampilkan FPS", "Menampilkan FPS di layar."),
				_saklar("tampil_nama", "orang", "Tampilkan nama pemain", "Menampilkan nama di atas karakter (kamera orang ketiga)."),
				_saklar("tampil_notif", "lonceng", "Tampilkan notifikasi", "Pesan info di layar (peringatan tetap muncul)."),
				_saklar("", "chat", "Tampilkan chat", "Tersedia saat sudah ada mode online.", true),
				_geseran("kecerahan", "matahari", "Kecerahan layar", "Mengatur tingkat kecerahan layar.", 50, 130),
			]
		"kontrol":
			return [
				_geseran("peka", "gamepad", "Sensitivitas kamera", "Kecepatan geser untuk melihat.", 0.4, 2.0),
				_saklar("getar", "getar", "Getar", "Getar singkat saat tombol ditekan."),
				{"jenis": "teks", "ikon": "tanya", "judul": "Keyboard (PC)",
					"ket": "WASD jalan · Shift lari · E angkat · Q taruh · R/L/U putar", "ket2": "F aksi · V kamera · C otomatis · X stop · Esc menu"},
			]
		"grafis":
			return [
				{"jenis": "pilih", "kunci": "gfx", "ikon": "grafik", "judul": "Kualitas grafis", "ket": "Ringan paling lancar.",
					"pilihan": [["Ringan", 0], ["Sedang", 1], ["Tinggi", 2]]},
				_saklar("salju", "matahari", "Salju turun", "Matikan bila game terasa berat."),
				_saklar("res_otomatis", "monitor", "Resolusi otomatis", "Gambar 3D sedikit diturunkan bila FPS di bawah 30."),
				{"jenis": "teks", "ikon": "fps", "judul": "", "ket": "", "ket2": ""},
			]
		"audio":
			return [
				_geseran("vol_utama", "speaker", "Volume utama", "Semua suara game.", 0, 100),
				_geseran("vol_musik", "speaker", "Musik", "Musik di stasiun.", 0, 100),
				_geseran("vol_efek", "klakson", "Efek suara", "Klakson, langkah, tombol, makan, minum.", 0, 100),
				_geseran("vol_lingkungan", "mesin", "Lingkungan", "Angin, mesin, dan bunyi rel.", 0, 100),
			]
	return []

func _rect_baris(i: int) -> Rect2:
	var r := isi()
	return Rect2(r.position.x + 14, r.position.y + 66 + i * 74, r.size.x - 28, 68)

func _rect_saklar(r: Rect2) -> Rect2:
	return Rect2(r.end.x - 110, r.position.y + 12, 94, 44)

func _rect_geser(r: Rect2) -> Rect2:
	return Rect2(r.end.x - 332, r.position.y + 25, 220, 18)

func _rect_pilih(r: Rect2, i: int) -> Rect2:
	return Rect2(r.end.x - 352 + i * 114, r.position.y + 11, 108, 46)

func _rect_bahasa(i: int) -> Rect2:
	var r := isi()
	return Rect2(r.position.x + 40 + i * 350, r.position.y + 180, 328, 130)

func _tombol_tentang() -> Array:
	var r := isi()
	var t := []
	var daftar := [["ulang", "Yakin? Tekan lagi" if yakin else "Mulai dari awal", "otomatis"], ["keluar", "Keluar game", "silang"]]
	if not di_lobi:
		daftar = [["bantuan", "Cara main", "tanya"], ["waktu", "Lewati waktu", "jam"], ["lobi", "Kembali ke Lobby", "kiri"]] + daftar
	for i in daftar.size():
		t.append({"id": daftar[i][0], "label": daftar[i][1], "ikon": daftar[i][2],
			"rect": Rect2(r.position.x + 70 + (i % 2) * 320, r.position.y + 306 + (i / 2) * 72, 300, 62)})
	return t

# ---------------------------------------------------------------- sentuhan
func _input(e: InputEvent) -> void:
	if not hud.menu:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			tekan(e.index, e.position)
		elif _geser.has(e.index):
			_geser.erase(e.index)
			emit_signal("ubah", "selesai")
		get_tree().set_input_as_handled()
	elif e is InputEventScreenDrag:
		if _geser.has(e.index):
			_atur_geser(_geser[e.index], e.position.x)
		get_tree().set_input_as_handled()

func tekan(index: int, p: Vector2) -> void:
	update()
	if _rect_tutup().grow(8).has_point(p):
		emit_signal("tutup")
		return
	for i in TAB.size():
		if _rect_tab(i).grow(4).has_point(p):
			tab = TAB[i][0]
			yakin = false
			emit_signal("aksi", "klik")
			return
	if tab == "bahasa":
		for i in 2:
			if _rect_bahasa(i).has_point(p):
				atur.d.bahasa = ["id", "en"][i]
				emit_signal("ubah", "bahasa")
		return
	if tab == "tentang":
		for b in _tombol_tentang():
			if b.rect.has_point(p):
				if b.id == "ulang" and not yakin:
					yakin = true
					emit_signal("aksi", "klik")
				else:
					emit_signal("aksi", b.id)
				return
		yakin = false
		return
	var baris := _baris()
	for i in baris.size():
		var b: Dictionary = baris[i]
		var r := _rect_baris(i)
		match b.jenis:
			"saklar":
				if not b.mati and r.has_point(p):
					atur.d[b.kunci] = not atur.d[b.kunci]
					emit_signal("ubah", b.kunci)
					return
			"geser":
				if _rect_geser(r).grow_individual(24, 25, 24, 25).has_point(p):
					var g := {"kunci": b.kunci, "min": b.min, "maks": b.maks, "rect": _rect_geser(r)}
					_geser[index] = g
					_atur_geser(g, p.x)
					return
			"pilih":
				for k in b.pilihan.size():
					if _rect_pilih(r, k).grow(3).has_point(p):
						atur.d[b.kunci] = b.pilihan[k][1]
						emit_signal("ubah", b.kunci)
						return

func _atur_geser(g: Dictionary, x: float) -> void:
	var k: float = clamp((x - g.rect.position.x) / g.rect.size.x, 0.0, 1.0)
	var v: float = lerp(g.min, g.maks, k)
	if g.kunci == "peka":
		atur.d.peka = stepify(v, 0.05)
	else:
		atur.d[g.kunci] = int(round(v / 5.0) * 5)
	emit_signal("ubah", g.kunci)
	update()

# ---------------------------------------------------------------- gambar
func _draw() -> void:
	var v := get_viewport_rect().size
	var j := jendela()
	draw_rect(Rect2(Vector2.ZERO, v), Color(0.0, 0.01, 0.04, 0.6))
	gaya.kotak(self, j.grow(4), Color(0.05, 0.13, 0.36, 0.98), Color(0.2, 0.45, 0.95), 26, 4, 12)
	# kepala jendela
	var k := Rect2(j.position + Vector2(8, 8), Vector2(W - 16, 76))
	gaya.kotak(self, k, Color(0.07, 0.25, 0.72), Color(0.25, 0.55, 1.0), 20, 3)
	for i in 3:
		var x = j.position.x + 660 + i * 44
		draw_colored_polygon(PoolVector2Array([Vector2(x + 30, k.position.y + 4), Vector2(x + 52, k.position.y + 4),
			Vector2(x + 22, k.end.y - 4), Vector2(x, k.end.y - 4)]), Color(0.25, 0.55, 1.0, 0.35 - i * 0.08))
	var g := j.position + Vector2(66, 44)
	gaya.bulat(self, g, 52, Color(0.07, 0.25, 0.72), Color(0.25, 0.55, 1.0))
	gaya.ikon(self, "gear", g, 70, Color(0.88, 0.93, 1.0))
	gaya.teks(self, j.position + Vector2(134, 61), tr("Pengaturan"), 40)
	var x_r := _rect_tutup()
	gaya.kotak(self, x_r, Color(0.9, 0.09, 0.2), Color(1.0, 0.5, 0.55), 18, 3, 5)
	gaya.ikon(self, "silang", x_r.position + x_r.size * 0.5, 40)

	for i in TAB.size():
		var r := _rect_tab(i)
		var pilih: bool = tab == TAB[i][0]
		if pilih:
			gaya.kotak(self, r, Color(0.08, 0.52, 1.0), Color(0.45, 0.85, 1.0), 18, 4, 10)
		else:
			gaya.kotak(self, r, Color(0.08, 0.16, 0.38), Color(0.2, 0.32, 0.65), 18, 2)
		gaya.ikon(self, TAB[i][2], r.position + Vector2(44, r.size.y * 0.5), 40)
		gaya.teks(self, r.position + Vector2(82, r.size.y * 0.5 + 8), tr(TAB[i][1]), 22)

	var c := isi()
	gaya.kotak(self, c, Color(0.035, 0.085, 0.24), Color(0.18, 0.34, 0.75), 18, 2)
	var judul := ""
	var ikon := ""
	for t in TAB:
		if t[0] == tab:
			judul = tr(t[1])
			ikon = t[2]
	var pil := Rect2(c.position + Vector2(12, 10), Vector2(gaya.lebar(judul, 23) + 90, 46))
	draw_line(Vector2(pil.end.x - 8, pil.end.y - 1), Vector2(c.end.x - 12, pil.end.y - 1), Color(0.18, 0.45, 0.95), 2.0)
	gaya.kotak(self, pil, Color(0.07, 0.32, 0.84), Color(0, 0, 0, 0), 23)
	gaya.ikon(self, ikon, pil.position + Vector2(34, 23), 30)
	gaya.teks(self, pil.position + Vector2(62, 31), judul, 23)

	if tab == "bahasa":
		_gambar_bahasa()
	elif tab == "tentang":
		_gambar_tentang()
	else:
		var baris := _baris()
		for i in baris.size():
			_gambar_baris(baris[i], _rect_baris(i))

func _gambar_baris(b: Dictionary, r: Rect2) -> void:
	gaya.kotak(self, r, Color(0.075, 0.15, 0.36, 0.95), Color(0.16, 0.27, 0.58), 14, 1)
	var redup: bool = b.get("mati", false)
	var putih := Color(1, 1, 1, 0.45 if redup else 1.0)
	gaya.ikon(self, b.ikon, r.position + Vector2(40, 34), 36, putih)
	var judul: String = tr(b.judul)
	var ket: String = tr(b.ket)
	var lebar_teks := r.size.x - 92.0
	if b.jenis == "saklar":
		lebar_teks -= 116
	elif b.jenis in ["geser", "pilih"]:
		lebar_teks -= 362
	if b.jenis == "teks" and b.judul == "":
		# baris keterangan resolusi saat ini (tab Grafis)
		gaya.teks(self, r.position + Vector2(78, 41), tr("Saat ini: %dp, %d FPS") % [info.res, info.fps], 19)
		return
	if b.has("ket2"):
		gaya.teks(self, r.position + Vector2(78, 22), judul, 19, putih)
		_teks_muat(r.position + Vector2(78, 42), ket, 14, lebar_teks, _abu(redup))
		_teks_muat(r.position + Vector2(78, 60), tr(b.ket2), 14, lebar_teks, _abu(redup))
		return
	_teks_muat(r.position + Vector2(78, 30), judul, 20, lebar_teks, putih, true)
	_teks_muat(r.position + Vector2(78, 53), ket, 15, lebar_teks, _abu(redup))
	match b.jenis:
		"saklar":
			var s := _rect_saklar(r)
			var on: bool = not redup and atur.d[b.kunci]
			gaya.kotak(self, s, Color(0.07, 0.55, 1.0) if on else Color(0.2, 0.25, 0.42, 0.95), Color(0, 0, 0, 0), 22)
			var k := Vector2(s.end.x - 22 if on else s.position.x + 22, s.position.y + 22)
			draw_circle(k, 18, Color(1, 1, 1, 0.5 if redup else 1.0))
		"geser":
			var s := _rect_geser(r)
			var v: float = atur.d[b.kunci]
			var k: float = clamp((v - b.min) / (b.maks - b.min), 0.0, 1.0)
			gaya.kotak(self, s, Color(0.14, 0.2, 0.42), Color(0, 0, 0, 0), 9)
			gaya.kotak(self, Rect2(s.position, Vector2(max(18.0, s.size.x * k), s.size.y)), Color(0.07, 0.55, 1.0), Color(0, 0, 0, 0), 9)
			draw_circle(s.position + Vector2(s.size.x * k, 9), 17, Color.white)
			var n := Rect2(r.end.x - 88, r.position.y + 16, 72, 36)
			gaya.kotak(self, n, Color(0.03, 0.07, 0.2), Color(0, 0, 0, 0), 12)
			gaya.tengah(self, n, "%d%%" % int(round(v * 100 if b.kunci == "peka" else v)), 17)
		"pilih":
			for i in b.pilihan.size():
				var s := _rect_pilih(r, i)
				var on: bool = atur.d[b.kunci] == b.pilihan[i][1]
				gaya.kotak(self, s, Color(0.07, 0.55, 1.0) if on else Color(0.14, 0.2, 0.42),
					Color(0.5, 0.85, 1.0) if on else Color(0.25, 0.36, 0.66), 13, 2, 6 if on else 0)
				gaya.tengah(self, s, tr(b.pilihan[i][0]), 18)

# warna keterangan (abu kebiruan)
func _abu(mati: bool) -> Color:
	return Color(0.62, 0.72, 0.95, 0.5 if mati else 1.0)

# teks yang dikecilkan bila lebih panjang dari tempatnya
func _teks_muat(p: Vector2, t: String, ukuran: int, lebar: float, warna: Color, tebal := false) -> void:
	while ukuran > 10 and gaya.lebar(t, ukuran, tebal) > lebar:
		ukuran -= 1
	gaya.teks(self, p, t, ukuran, warna, tebal)

func _gambar_bahasa() -> void:
	var c := isi()
	gaya.tengah(self, Rect2(c.position + Vector2(0, 82), Vector2(c.size.x, 30)), tr("Bahasa game"), 24)
	gaya.tengah(self, Rect2(c.position + Vector2(0, 118), Vector2(c.size.x, 24)),
		tr("Semua teks, tombol, dan nama barang ikut berubah."), 16, _abu(false), false)
	for i in 2:
		var kode: String = ["id", "en"][i]
		var r := _rect_bahasa(i)
		var on: bool = atur.d.bahasa == kode
		gaya.kotak(self, r, Color(0.08, 0.45, 0.95) if on else Color(0.08, 0.16, 0.38),
			Color(0.45, 0.85, 1.0) if on else Color(0.2, 0.32, 0.65), 22, 4 if on else 2, 10 if on else 0)
		gaya.ikon(self, "globe", r.position + Vector2(58, 65), 52)
		gaya.teks(self, r.position + Vector2(104, 76), Bahasa.NAMA[kode], 30)
		if on:
			gaya.ikon(self, "centang", r.position + Vector2(r.size.x - 34, 65), 32, Color(0.75, 1.0, 0.8))

func _gambar_tentang() -> void:
	var c := isi()
	var w := 360.0
	var h := w * _logo.get_height() / _logo.get_width()
	draw_texture_rect(_logo, Rect2(c.position + Vector2((c.size.x - w) * 0.5, 74), Vector2(w, h)), false)
	gaya.tengah(self, Rect2(c.position + Vector2(0, 236), Vector2(c.size.x, 28)), tr("Versi %s") % VERSI, 21, Color(1.0, 0.82, 0.25))
	gaya.tengah(self, Rect2(c.position + Vector2(0, 266), Vector2(c.size.x, 24)),
		tr("Survival di dunia beku. Kereta adalah rumahmu."), 16, _abu(false), false)
	for b in _tombol_tentang():
		var merah: bool = b.id == "keluar" or (b.id == "ulang" and yakin)
		gaya.kotak(self, b.rect, Color(0.68, 0.09, 0.14) if merah else Color(0.08, 0.3, 0.75),
			Color(1.0, 0.5, 0.55) if merah else Color(0.35, 0.65, 1.0), 16, 2)
		gaya.ikon(self, b.ikon, b.rect.position + Vector2(38, 31), 30)
		gaya.tengah(self, Rect2(b.rect.position + Vector2(56, 0), b.rect.size - Vector2(66, 0)), tr(b.label), 20)
