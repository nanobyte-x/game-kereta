extends Control
# HUD sentuh multi-jari, semua digambar dari kode. Tombol muncul sesuai keadaan.

signal pressed(id)
signal released(id)
signal look(rel)
signal zoom(factor)
signal world_touch(index, pos)
signal world_drag(index, rel)
signal world_release(index)

const Gaya := preload("res://src/Gaya.gd")
const PanelDagang := preload("res://src/PanelDagang.gd")
const RJ := 80.0                    # jari-jari joystick
const GAS_NOTCH := [0, 2, 3, 5, 6, 8]      # tombol GAS 0..5 -> notch simulasi

var sim
var atur
var gaya
var s := {                          # keadaan dari Main
	"duduk": false, "kabin": false, "auto": false, "pintu": "", "bisa_duduk": false, "bisa_tidur": false,
	"pegang": "", "nama": "", "tahan": 0.0, "sah": false, "simpan": false,
	"next": "-", "dist": 0.0, "limit": 0, "waktu": "PAGI", "fps": 0, "res": 0, "hint": "", "over": false,
	"penumpang": 1, "kursi": 5, "gerbong": 3, "koin": 0, "obat": false,
}
var menu := false                   # menu Pengaturan terbuka (ditangani Menu.gd)
var tas_buka := false               # panel Inventaris terbuka
var dagang                          # PanelDagang (diisi Main bersama profil)
var profil
var status                          # Health, Haus, Lapar, Stamina (Status.gd)
var help := false
var gelap := 0.0                    # layar gelap (tidur)
var msg := ""
var msg_bad := false
var msg_t := 0.0
var joy := Vector2.ZERO
var lari := false
var grabbed := {}                   # index jari -> true bila tuas 3D dipegang
var _touch := {}                    # index -> {id, pos, awal}
var levers := {}                    # id -> {rect, judul, baris: [{rect, nilai, label}]}

const HELP := [
	"Kiri bawah: geser untuk jalan (geser jauh = lari). Kanan: geser untuk melihat.",
	"Arahkan tanda + ke barang, TAHAN tombol tangan 1,5 detik untuk mengangkat.",
	"Saat memegang: putar, guling, TARUH. Makanan / minuman bisa langsung dipakai.",
	"Pintu samping: dekati lalu tekan BUKA PINTU untuk turun ke stasiun.",
	"Kabin: tekan OTOMATIS agar kereta jalan sendiri, atau DUDUK untuk mengemudi manual.",
	"STOP mematikan kereta (berhenti mulus 10 detik).",
	"Haus dan Lapar turun pelan, lari memakai Stamina. Makan, minum, atau pakai obat.",
	"PC: WASD jalan, tahan E angkat, Q taruh, R/L/U putar, F aksi, V kamera.",
]

func _ready() -> void:
	gaya = Gaya.new()
	dagang = PanelDagang.new()
	dagang.gaya = gaya
	dagang.profil = profil
	dagang.tab_tampil = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0
	get_viewport().connect("size_changed", self, "layout")
	layout()

func view_size() -> Vector2:
	return get_viewport_rect().size

func layout() -> void:
	var v := view_size()
	levers = {}
	var rem := []
	for i in 6:
		rem.append([i, "LEPAS" if i == 0 else str(i)])
	rem.append([6, "DARURAT"])
	_lever_baru("brake", "REM RANGKAIAN", Vector2(14, 262), 138, rem, 40)
	var lok := []
	for i in 5:
		lok.append([i, str(i)])
	_lever_baru("indep", "REM LOK", Vector2(188, 204), 132, lok, 36)
	_lever_baru("reverser", "REVERSER", Vector2(188, 424), 132, [[1, "MAJU"], [0, "NETRAL"], [-1, "MUNDUR"]], 40)
	var gas := []
	for i in GAS_NOTCH.size():
		gas.append([i, str(i)])
	_lever_baru("throttle", "GAS", Vector2(v.x - 14 - 120, 236), 120, gas, 42)
	update()

func _lever_baru(id: String, judul: String, pojok: Vector2, lebar: float, isi: Array, tinggi: float) -> void:
	var baris := []
	var y := pojok.y + 34
	for it in isi:
		if id == "brake" and it[0] == 6:
			y += 6
		baris.append({"rect": Rect2(pojok.x + 10, y, lebar - 20, tinggi - 6), "nilai": it[0], "label": it[1]})
		y += tinggi
	levers[id] = {"rect": Rect2(pojok, Vector2(lebar, y - pojok.y + 4)), "judul": judul, "baris": baris}

func show_message(t: String, bad := false) -> void:
	if not bad and atur != null and not atur.d.tampil_notif:
		return
	msg = t
	msg_bad = bad
	msg_t = 3.5
	update()

func _process(dt: float) -> void:
	if msg_t > 0.0:
		msg_t -= dt

# ---------------------------------------------------------------- daftar tombol
func _bulat(id: String, c: Vector2, r: float, label: String, warna := Gaya.NAVY_TOMBOL, tahan := false) -> Dictionary:
	return {"id": id, "c": c, "r": r, "rect": Rect2(c - Vector2(r, r), Vector2(r, r) * 2), "label": label, "warna": warna, "tahan": tahan, "bulat": true, "ikon": ""}

func _kotak(id: String, r: Rect2, label: String, ikon := "", warna := Gaya.NAVY_TOMBOL, tahan := false) -> Dictionary:
	return {"id": id, "c": r.position + r.size * 0.5, "r": 0.0, "rect": r, "label": label, "warna": warna, "tahan": tahan, "bulat": false, "ikon": ikon}

func susun() -> Array:
	var v := view_size()
	var t := []
	if menu:
		return t
	if tas_buka:
		return dagang.tombol(v, "barang")
	t.append(_kotak("menu", Rect2(v.x - 142, 14, 128, 50), "MENU", "menu", Gaya.NAVY))
	t.append(_kotak("kamera", Rect2(v.x - 286, 14, 136, 50), "KAMERA", "kamera", Gaya.NAVY))
	var merah := Color(0.82, 0.08, 0.07, 0.96)
	var oto := Color(0.08, 0.6, 0.32, 0.96) if s.auto else Color(0.05, 0.3, 0.68, 0.96)
	if s.duduk or s.kabin:
		t.append(_bulat("otomatis", Vector2(v.x - 184, 128), 49, "OTOMATIS", oto))
		t.append(_bulat("stop", Vector2(v.x - 68, 128), 49, "STOP", merah))
	if s.duduk:
		t.append(_kotak("berdiri", Rect2(32, 172, 100, 80), "BERDIRI", "berdiri", Gaya.NAVY))
		var lv: Dictionary = levers.brake
		t.append(_kotak("panel_lok", Rect2(lv.rect.end.x - 2, lv.rect.position.y + 116, 32, 76), "",
			"kiri" if atur.d.panel_lok else "kanan", Gaya.NAVY))
		var grid := [["battery", "AKI", "aki"], ["engine", "MESIN", "mesin"], ["doors", "PINTU", "pintu"],
			["parking", "PARKIR", "parkir"], ["emergency", "DARURAT", "darurat"],
			["headlight", "LAMPU", "lampu"], ["horn", "KLAKSON", "klakson"], ["sand", "PASIR", "pasir"],
			["vigil", "WASPADA", "waspada"], ["cablight", "KABIN", "kabin"]]
		var p := panel_bawah()
		for i in grid.size():
			var r := Rect2(p.position.x + 12 + (i % 5) * 120, p.position.y + 14 + (i / 5) * 54, 112, 46)
			t.append(_kotak(grid[i][0], r, grid[i][1], grid[i][2], _warna_kabin(grid[i][0]), grid[i][0] in ["horn", "sand"]))
		return t
	var dasar := Vector2(v.x - 118, v.y - 128)
	if s.pegang == "":
		t.append(_bulat("tangan", dasar, 66, "", Gaya.NAVY, true))
		t.append(_bulat("tas", dasar + Vector2(-150, 14), 46, "TAS"))
	else:
		t.append(_bulat("taruh", dasar, 66, "TARUH", Color(0.08, 0.55, 0.3, 0.96) if s.sah else Color(0.5, 0.16, 0.16, 0.92)))
		t.append(_bulat("kiri", dasar + Vector2(-150, -6), 46, "KIRI"))
		t.append(_bulat("kanan", dasar + Vector2(-112, -112), 46, "KANAN"))
		t.append(_bulat("atas", dasar + Vector2(-8, -150), 46, "ATAS"))
		t.append(_bulat("batal", dasar + Vector2(-262, 30), 38, "BATAL"))
		if s.simpan:
			t.append(_bulat("simpan", dasar + Vector2(-244, -74), 46, "SIMPAN", Color(0.5, 0.3, 0.08, 0.96)))
		if s.pegang == "makanan":
			t.append(_kotak("makan", Rect2(dasar + Vector2(-408, -130), Vector2(108, 104)), "MAKAN", "", Color(0.62, 0.38, 0.05, 0.96)))
		elif s.pegang == "minuman":
			t.append(_kotak("minum", Rect2(dasar + Vector2(-408, -130), Vector2(108, 104)), "MINUM", "", Color(0.05, 0.36, 0.66, 0.96)))
		elif s.obat:
			t.append(_kotak("pakai", Rect2(dasar + Vector2(-408, -130), Vector2(108, 104)), "PAKAI", "", Color(0.6, 0.12, 0.16, 0.96)))
	var y := v.y - 290.0 if s.pegang == "" else v.y - 450.0
	if s.pintu != "":
		t.append(_kotak("doors", Rect2(v.x - 232, y, 210, 58), "TUTUP PINTU" if s.pintu == "TUTUP" else "BUKA PINTU", "pintu",
			Color(0.6, 0.4, 0.05, 0.96)))
		y -= 68
	if s.bisa_duduk and s.pegang == "":
		t.append(_kotak("duduk", Rect2(v.x - 232, y, 210, 58), "DUDUK", "", Color(0.05, 0.3, 0.68, 0.96)))
		y -= 68
	if s.bisa_tidur and s.pegang == "":
		t.append(_kotak("tidur", Rect2(v.x - 232, y, 210, 58), "TIDUR", "", Color(0.28, 0.16, 0.55, 0.96)))
	return t

func panel_bawah() -> Rect2:
	var v := view_size()
	return Rect2(floor((v.x - 616) * 0.5), v.y - 14 - 126, 616, 126)

func _warna_kabin(id: String) -> Color:
	var on := Color(0.06, 0.38, 0.82, 0.96)
	var warn := Color(0.66, 0.43, 0.04, 0.96)
	var red := Color(0.84, 0.08, 0.07, 0.97)
	var off := Gaya.NAVY_TOMBOL
	match id:
		"battery": return on if sim.battery else off
		"engine": return on if sim.engine == 2 else (warn if sim.engine == 1 else off)
		"doors": return warn if sim.doors_open else off
		"parking": return red if sim.parking else off
		"emergency": return red if sim.emergency else Color(0.5, 0.07, 0.07, 0.95)
		"headlight": return on if sim.headlight > 0 else off
		"cablight": return on if sim.cab_light else off
		"horn": return warn if sim.horn else off
		"sand": return warn if sim.sand else off
		"vigil":
			if sim.vigilance_alarm:
				return red if fmod(OS.get_ticks_msec() / 1000.0, 0.5) < 0.25 else warn
	return off

# ---------------------------------------------------------------- sentuhan
func _lever_tampil(id: String) -> bool:
	return atur.d.panel_lok or not (id in ["indep", "reverser"])

func _lever_pilih(id: String, pos: Vector2) -> int:
	var best := 0
	var bd := 1e9
	var baris: Array = levers[id].baris
	for i in baris.size():
		var r: Rect2 = baris[i].rect
		var d: float = abs(pos.y - (r.position.y + r.size.y * 0.5))
		if d < bd:
			bd = d
			best = i
	return best

func _lever_pakai(id: String, i: int) -> void:
	var n: int = levers[id].baris[i].nilai
	match id:
		"brake": sim.set_train_brake(n)
		"indep": sim.set_indep_brake(n)
		"reverser": sim.set_reverser(n)
		"throttle":
			# reverser netral saat diam: pindahkan ke maju dulu, supaya satu sentuhan GAS cukup
			if n > 0 and sim.reverser == 0 and sim.throttle == 0 and abs(sim.speed) <= 0.3:
				sim.set_reverser(1)
			sim.set_throttle(GAS_NOTCH[n])

# tombol GAS yang paling dekat dengan notch sekarang
func _gas_sekarang() -> int:
	var best := 0
	for i in GAS_NOTCH.size():
		if abs(GAS_NOTCH[i] - sim.throttle) < abs(GAS_NOTCH[best] - sim.throttle):
			best = i
	return best

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			if not menu:
				_down(e.index, e.position)
		else:
			_up(e.index)
		update()
	elif e is InputEventScreenDrag and not menu:
		_drag(e.index, e.position, e.relative)

func _down(i: int, p: Vector2) -> void:
	if help:
		help = false
		_touch[i] = {"id": "none", "pos": p}
		return
	if tas_buka:
		for b in susun():
			if b.rect.grow(3).has_point(p):
				_touch[i] = {"id": b.id, "pos": p, "tahan": false}
				emit_signal("pressed", b.id)
				return
		_touch[i] = {"id": "none", "pos": p, "tahan": false}
		return
	for b in susun():
		var kena: bool = (p.distance_to(b.c) <= b.r + 8) if b.bulat else b.rect.grow(3).has_point(p)
		if kena:
			_touch[i] = {"id": b.id, "pos": p, "tahan": b.tahan}
			emit_signal("pressed", b.id)
			return
	if s.duduk:
		for id in levers:
			if _lever_tampil(id) and levers[id].rect.grow(4).has_point(p):
				var k := _lever_pilih(id, p)
				_touch[i] = {"id": "lever:" + id, "pos": p, "baris": k}
				_lever_pakai(id, k)
				return
		if panel_bawah().has_point(p):
			_touch[i] = {"id": "none", "pos": p}
			return
	elif p.x < view_size().x * 0.4 and p.y > view_size().y * 0.35 and not _ada("joy"):
		_touch[i] = {"id": "joy", "pos": p, "awal": p}
		return
	_touch[i] = {"id": "world", "pos": p}
	emit_signal("world_touch", i, p)

func _ada(id: String) -> bool:
	for k in _touch:
		if _touch[k].id == id:
			return true
	return false

func ditahan(id: String) -> bool:
	return _ada(id)

# semua sentuhan dilepas (dipakai saat mode berubah)
func lepas_semua() -> void:
	for i in _touch.keys():
		_up(i)

func _up(i: int) -> void:
	if not _touch.has(i):
		return
	var id: String = _touch[i].id
	_touch.erase(i)
	if id == "joy":
		joy = Vector2.ZERO
		lari = false
	elif id == "world":
		emit_signal("world_release", i)
		grabbed.erase(i)
	elif not id.begins_with("lever:"):
		emit_signal("released", id)

func _drag(i: int, p: Vector2, rel: Vector2) -> void:
	if not _touch.has(i):
		return
	var id: String = _touch[i].id
	var old: Vector2 = _touch[i].pos
	_touch[i].pos = p
	if id == "joy":
		var d: Vector2 = (p - _touch[i].awal) / RJ
		lari = d.length() > 1.6         # harus ditarik jelas keluar lingkaran
		joy = d.limit_length(1.0)
	elif id.begins_with("lever:"):
		var lv := id.substr(6)
		var k := _lever_pilih(lv, p)
		if k != _touch[i].baris:
			_touch[i].baris = k
			_lever_pakai(lv, k)
	elif id == "tangan":
		emit_signal("look", rel)            # tetap bisa membidik sambil menahan tombol tangan
	elif id == "world":
		if grabbed.has(i):
			emit_signal("world_drag", i, rel)
			return
		var others := []
		for k in _touch:
			if k != i and _touch[k].id == "world" and not grabbed.has(k):
				others.append(_touch[k].pos)
		if others.size() > 0:
			var a: float = old.distance_to(others[0])
			var b: float = p.distance_to(others[0])
			if a > 20 and b > 20:
				emit_signal("zoom", a / b)
		else:
			emit_signal("look", rel)
	update()

# ---------------------------------------------------------------- gambar
func _cincin(c: Vector2, r: float, w: float, col: Color, bagian := 1.0) -> void:
	draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * bagian, 48, col, w, true)

func _garis(a: Vector2, b: Vector2, w: float, col: Color) -> void:
	draw_line(a, b, col, w, true)
	draw_circle(a, w * 0.5, col)
	draw_circle(b, w * 0.5, col)

# ikon telapak tangan putih
func _tangan(c: Vector2, k := 1.0) -> void:
	var w := Color(1, 1, 1, 0.95)
	draw_circle(c + Vector2(0, 14) * k, 19.0 * k, w)
	draw_rect(Rect2(c + Vector2(-19, -4) * k, Vector2(38, 18) * k), w)
	var jari := [[-14.0, -22.0], [-4.5, -31.0], [5.0, -32.0], [14.5, -25.0]]
	for j in jari:
		_garis(c + Vector2(j[0], 4) * k, c + Vector2(j[0] * 1.08, j[1]) * k, 8.6 * k, w)
	_garis(c + Vector2(-15, 18) * k, c + Vector2(-30, -1) * k, 10.0 * k, w)

func _ikon_putar(c: Vector2, arah: float) -> void:
	var a0 := -PI * 0.5 + 0.5 * arah
	var a1 := a0 + arah * PI * 1.5
	draw_arc(c, 16, a0, a1, 24, Color.white, 4.0, true)
	var u := c + Vector2(cos(a1), sin(a1)) * 16
	var t := Vector2(-sin(a1), cos(a1)) * arah
	var n := Vector2(cos(a1), sin(a1))
	draw_colored_polygon(PoolVector2Array([u + t * 11, u - n * 8, u + n * 8]), Color.white)

func _gambar_tombol(b: Dictionary) -> void:
	var aktif := _ada(b.id)
	var col: Color = b.warna.lightened(0.2) if aktif else b.warna
	var tepi: Color = col.lightened(0.35)
	tepi.a = 0.95
	if b.bulat:
		gaya.bulat(self, b.c, b.r, col, tepi)
		match b.id:
			"tangan":
				_tangan(b.c)
				if s.tahan > 0.0:
					_cincin(b.c, b.r + 9, 8.0, Color(0.45, 0.9, 1.0), s.tahan)
			"kiri", "kanan":
				_ikon_putar(b.c + Vector2(0, -8), -1.0 if b.id == "kiri" else 1.0)
				gaya.tengah(self, Rect2(b.c + Vector2(-44, 14), Vector2(88, 20)), tr(b.label), 13)
			"atas":
				gaya.ikon(self, "segitiga", b.c + Vector2(0, -10), 34)
				gaya.tengah(self, Rect2(b.c + Vector2(-44, 12), Vector2(88, 20)), tr(b.label), 13)
			"tas", "simpan":
				draw_set_transform(b.c + Vector2(0, -9), 0, Vector2(0.62, 0.62))
				gaya.tas(self, Vector2.ZERO)
				draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
				gaya.tengah(self, Rect2(b.c + Vector2(-44, 15), Vector2(88, 20)), tr(b.label), 13)
			"otomatis", "stop":
				gaya.ikon(self, b.id, b.c + Vector2(0, -11), 34 if b.id == "otomatis" else 30)
				gaya.tengah(self, Rect2(b.c + Vector2(-b.r + 4, 9), Vector2(b.r * 2 - 8, 24)), tr(b.label), 15 if b.id == "otomatis" else 18)
			_:
				gaya.tengah(self, b.rect, tr(b.label), 17)
		return
	var r: Rect2 = b.rect
	match b.id:
		"panel_lok":
			gaya.kotak(self, r, col, Gaya.TEPI, 10)
			gaya.ikon(self, b.ikon, r.position + r.size * 0.5, 24)
		"berdiri":
			gaya.panel(self, r, 16)
			if aktif:
				gaya.kotak(self, r.grow(-4), Color(0.2, 0.4, 0.7, 0.6), Color(0, 0, 0, 0), 12)
			gaya.ikon(self, "berdiri", r.position + Vector2(r.size.x * 0.5, 30), 46)
			gaya.tengah(self, Rect2(r.position + Vector2(0, 52), Vector2(r.size.x, 24)), tr(b.label), 15)
		"menu", "kamera":
			gaya.kotak(self, r, col, Gaya.TEPI, 14, 2, 5)
			gaya.ikon(self, b.ikon, r.position + Vector2(28, r.size.y * 0.5), 28)
			gaya.tengah(self, Rect2(r.position + Vector2(46, 0), r.size - Vector2(52, 0)), tr(b.label), 16)
		"makan", "minum":
			gaya.kotak(self, r, col, tepi, 18, 3, 6)
			gaya.tengah(self, r, tr(b.label), 21)
		_:
			gaya.kotak(self, r, col, Color(0.42, 0.56, 0.8, 0.7), 10, 2)
			var label: String = b.label
			if b.id == "headlight" and sim.headlight > 0:
				label = ["", "LAMPU REDUP", "LAMPU JAUH"][sim.headlight]
			if b.ikon != "":
				var kiri := 34.0 if r.size.x < 160 else 48.0
				gaya.ikon(self, b.ikon, r.position + Vector2(kiri * 0.56, r.size.y * 0.5), 23 if r.size.x < 160 else 28)
				gaya.tengah(self, Rect2(r.position + Vector2(kiri - 3, 0), r.size - Vector2(kiri - 1, 0)), tr(label),
					14 if r.size.x < 160 else 18)
			else:
				gaya.tengah(self, r, tr(label), 20)

func _lever(id: String, sel: int, warna: Color) -> void:
	var lv: Dictionary = levers[id]
	var r: Rect2 = lv.rect
	gaya.panel(self, r)
	gaya.tengah(self, Rect2(r.position + Vector2(2, 6), Vector2(r.size.x - 4, 24)), tr(lv.judul), 15)
	for i in lv.baris.size():
		var b: Dictionary = lv.baris[i]
		var br: Rect2 = b.rect
		var pilih: bool = i == sel
		if id == "brake" and b.nilai == 6:
			gaya.kotak(self, br, Color(0.82, 0.08, 0.07, 0.97) if pilih else Color(0.12, 0.13, 0.19, 0.95),
				Color(1, 0.6, 0.55) if pilih else Color(0.6, 0.25, 0.28, 0.8), 9, 2, 7 if pilih else 0)
			gaya.ikon(self, "waspada", br.position + Vector2(17, br.size.y * 0.5), 21, Color.white if pilih else Color(1.0, 0.24, 0.2))
			gaya.tengah(self, Rect2(br.position + Vector2(27, 0), br.size - Vector2(29, 0)), tr("DARURAT"), 14)
			continue
		if pilih:
			gaya.kotak(self, br, warna, warna.lightened(0.45), 9, 2, 7)
		else:
			gaya.kotak(self, br, Gaya.NAVY_TOMBOL, Color(0.4, 0.52, 0.74, 0.55), 9, 2)
		var label: String = b.label
		var angka := label.is_valid_integer()
		gaya.tengah(self, br, label if angka else tr(label), 19 if angka else 15, Color.white if pilih else Color(0.82, 0.88, 0.96))

func _info_besar() -> void:
	gaya.panel(self, Rect2(14, 14, 420, 146), 20)
	draw_arc(Vector2(64, 62), 46, PI * 0.62, PI * 1.42, 24, Gaya.BIRU, 6.0, true)
	gaya.ikon(self, "speedo", Vector2(68, 58), 66)
	var angka := str(int(round(sim.kmh())))
	gaya.tengah(self, Rect2(104, 16, 92, 56), angka, 46, Color(1, 0.35, 0.25) if s.over else Color.white)
	gaya.tengah(self, Rect2(104, 66, 92, 22), tr("km/j"), 16)
	draw_line(Vector2(204, 26), Vector2(204, 92), Color(0.4, 0.55, 0.8, 0.45), 2.0)
	var judul := "%s   %d m" % [s.next, int(s.dist)]
	gaya.tengah(self, Rect2(212, 26, gaya.lebar(judul, 21) + 6 if gaya.lebar(judul, 21) < 210 else 214, 30), judul, 21)
	var fase: String = tr(s.waktu)
	gaya.teks(self, Vector2(216, 84), fase, 19, Gaya.KUNING)
	gaya.teks(self, Vector2(216 + gaya.lebar(fase, 19) + 10, 84), "(%s)" % (tr("batas %d") % s.limit), 14, Gaya.REDUP, false)
	draw_line(Vector2(24, 98), Vector2(424, 98), Color(0.4, 0.55, 0.8, 0.45), 2.0)
	var kol := [["PENUMPANG", "penumpang", "%d/%d" % [s.penumpang, s.kursi], Color.white],
		["SIL. REM", "rem", "%.1f" % sim.bc_loco, Color.white],
		["AMPERE", "petir", "%d" % int(sim.amps), Gaya.KUNING],
		["GERBONG", "gerbong", str(s.gerbong), Color.white]]
	for i in kol.size():
		var x = 22.0 + i * 102.0
		gaya.tengah(self, Rect2(x, 103, 100, 18), tr(kol[i][0]), 12, Gaya.REDUP)
		var w: float = gaya.lebar(kol[i][2], 18) + 28
		var x0: float = x + (100 - w) * 0.5
		gaya.ikon(self, kol[i][1], Vector2(x0 + 10, 138), 21, kol[i][3])
		gaya.teks(self, Vector2(x0 + 28, 145).floor(), kol[i][2], 18)

func _info_kecil() -> void:
	gaya.panel(self, Rect2(14, 14, 356, 74), 18)
	var judul := "%s   %d m" % [s.next, int(s.dist)]
	var ukuran := 20
	while ukuran > 12 and gaya.lebar(judul, ukuran) > 322:
		ukuran -= 1
	gaya.teks(self, Vector2(32, 46), judul, ukuran)
	var fase: String = tr(s.waktu)
	gaya.teks(self, Vector2(32, 73), fase, 17, Gaya.KUNING)
	gaya.teks(self, Vector2(32 + gaya.lebar(fase, 17) + 12, 73), "%d %s" % [int(round(sim.kmh())), tr("km/j")], 15, Gaya.REDUP, false)

# kotak status di bawah info (jalan) atau di kanan info (kabin)
func kotak_status(besar: bool) -> Rect2:
	return Rect2(442, 62, 236, 108) if besar else Rect2(14, 96, 236, 108)

const STATUS := [
	["health", "Health", Color(0.92, 0.22, 0.24)],
	["haus", "Haus", Color(0.25, 0.66, 1.0)],
	["lapar", "Lapar", Color(0.98, 0.6, 0.16)],
	["stamina", "Stamina", Color(0.35, 0.85, 0.4)],
]

func _status(r: Rect2) -> void:
	gaya.panel(self, r, 14)
	var kedip := fmod(OS.get_ticks_msec() / 1000.0, 1.0) < 0.5
	for i in STATUS.size():
		var id: String = STATUS[i][0]
		var nilai: float = status.get(id)
		var warna: Color = STATUS[i][2]
		var kurang: bool = nilai < status.KURANG or (id == "stamina" and status.lelah)
		if kurang and kedip:
			warna = warna.lightened(0.55)
		var y = r.position.y + 10 + i * 24
		_lambang(id, Vector2(r.position.x + 20, y + 8), warna)
		gaya.teks(self, Vector2(r.position.x + 34, y + 13), tr(STATUS[i][1]), 13, Color(1, 0.55, 0.45) if kurang else Color.white)
		var bar = Rect2(r.position.x + 102, y + 3, 92, 11)
		gaya.kotak(self, bar, Color(0.02, 0.04, 0.09, 0.95), Color(0.45, 0.6, 0.85, 0.45), 5, 1)
		if nilai > 0.5:
			var isi = Rect2(bar.position + Vector2(1, 1), Vector2(max(8.0, floor((bar.size.x - 2) * nilai / status.PENUH)), bar.size.y - 2))
			gaya.kotak(self, isi, warna, Color(0, 0, 0, 0), 4)
		gaya.tengah(self, Rect2(r.position.x + 196, y - 1, 36, 18), str(int(ceil(nilai))), 13, Gaya.REDUP)

# lambang kecil digambar langsung: hati, tetes air, apel, petir
func _lambang(id: String, c: Vector2, w: Color) -> void:
	match id:
		"health":
			draw_circle(c + Vector2(-3, -2), 3.8, w)
			draw_circle(c + Vector2(3, -2), 3.8, w)
			draw_colored_polygon(PoolVector2Array([c + Vector2(-6.6, -0.6), c + Vector2(6.6, -0.6), c + Vector2(0, 7)]), w)
		"haus":
			draw_circle(c + Vector2(0, 2), 4.8, w)
			draw_colored_polygon(PoolVector2Array([c + Vector2(0, -7.5), c + Vector2(4.4, 0), c + Vector2(-4.4, 0)]), w)
		"lapar":
			draw_circle(c + Vector2(-2.4, 1.5), 4.6, w)
			draw_circle(c + Vector2(2.4, 1.5), 4.6, w)
			draw_line(c + Vector2(0, -3), c + Vector2(2.5, -7), w, 2.0)
		"stamina":
			draw_colored_polygon(PoolVector2Array([c + Vector2(1.5, -8), c + Vector2(-5, 1.5), c + Vector2(0, 1.5)]), w)
			draw_colored_polygon(PoolVector2Array([c + Vector2(-1.5, 8), c + Vector2(5, -1.5), c + Vector2(0, -1.5)]), w)

func _joystick(v: Vector2) -> void:
	var pusat := Vector2(132, v.y - 132)
	for k in _touch:
		if _touch[k].id == "joy":
			pusat = _touch[k].awal
	draw_circle(pusat, RJ, Color(0.05, 0.1, 0.2, 0.42))
	_cincin(pusat, RJ, 3.0, Color(0.6, 0.76, 1.0, 0.55))
	for a in 4:
		var arah := Vector2.UP.rotated(a * PI * 0.5)
		var sisi := arah.rotated(PI * 0.5)
		var u := pusat + arah * (RJ - 8)
		draw_colored_polygon(PoolVector2Array([u, u - arah * 11 + sisi * 9, u - arah * 11 - sisi * 9]), Color(1, 1, 1, 0.6))
	draw_circle(pusat + joy * RJ * (1.6 if lari else 1.0), 34, Color(0.72, 0.82, 1.0, 0.55 if lari else 0.34))

func _draw() -> void:
	var v := view_size()
	var besar: bool = s.duduk or s.kabin
	if tas_buka and not menu:
		var ditekan := ""
		for k in _touch:
			ditekan = _touch[k].id
		dagang.gambar(self, v, "barang", ditekan, msg if msg_t > 0.0 else "", msg_bad)
		return
	if not help and not menu:
		# tanda bidik di tengah
		var c := (v * 0.5).floor()
		var p := Color(1, 1, 1, 0.3)
		draw_rect(Rect2(c + Vector2(-13, -1.5), Vector2(26, 3)), p)
		draw_rect(Rect2(c + Vector2(-1.5, -13), Vector2(3, 11.5)), p)
		draw_rect(Rect2(c + Vector2(-1.5, 1.5), Vector2(3, 11.5)), p)
		if s.tahan > 0.0:
			_cincin(c, 24, 4.0, Color(0.45, 0.9, 1.0, 0.85), s.tahan)
		if s.nama != "" and not s.duduk:
			var nama: String = tr(s.nama)
			var w: float = gaya.lebar(nama, 17) + 24
			var rn := Rect2(c + Vector2(-w * 0.5, 30).floor(), Vector2(w, 30))
			gaya.kotak(self, rn, Color(0.03, 0.07, 0.14, 0.62), Color(0, 0, 0, 0), 10)
			gaya.tengah(self, rn, nama, 17)
		if besar:
			_info_besar()
		else:
			_info_kecil()
		if status != null:
			_status(kotak_status(besar))
		gaya.chip_koin(self, Vector2(442 if besar else 378, 14), s.koin)
		if atur.d.tampil_fps:
			gaya.tengah(self, Rect2(v.x * 0.5 - 90, 8, 180, 20), "%d FPS  %dp" % [s.fps, s.res], 13, Color(0.75, 1.0, 0.75, 0.85), false)

		if s.duduk:
			_lever("brake", sim.train_brake, Color(0.05, 0.45, 0.95, 0.97))
			_lever("throttle", _gas_sekarang(), Color(0.05, 0.45, 0.95, 0.97))
			if atur.d.panel_lok:
				_lever("indep", sim.indep_brake, Color(0.66, 0.5, 0.04, 0.97))
				_lever("reverser", 1 - sim.reverser, Color(0.08, 0.55, 0.32, 0.97))
			var pb := panel_bawah()
			gaya.panel(self, pb, 18)
			if s.hint != "":
				var h: String = s.hint
				var w: float = min(pb.size.x - 30, gaya.lebar(h, 17) + 70)
				var tab := Rect2(floor(pb.position.x + (pb.size.x - w) * 0.5), pb.position.y - 34, w, 38)
				gaya.kotak(self, tab, Color(0.05, 0.13, 0.27, 0.97), Gaya.TEPI, 16, 2, 6)
				gaya.tengah(self, tab, h, 17, Color(0.82, 0.93, 1.0))
		else:
			_joystick(v)
			if s.hint != "":
				var h2: String = s.hint
				var w2: float = gaya.lebar(h2, 17) + 36
				var rh := Rect2(floor((v.x - w2) * 0.5), v.y - 56, w2, 38)
				gaya.kotak(self, rh, Color(0.05, 0.13, 0.27, 0.93), Gaya.TEPI, 16, 2, 5)
				gaya.tengah(self, rh, h2, 17, Color(0.82, 0.93, 1.0))
		for b in susun():
			_gambar_tombol(b)

	if msg_t > 0.0 and not menu:
		var w3: float = gaya.lebar(msg, 19) + 44
		var r2 := Rect2(floor((v.x - w3) * 0.5), 172 if besar else 100, w3, 44)
		gaya.kotak(self, r2, Color(0.62, 0.08, 0.07, 0.94) if msg_bad else Color(0.04, 0.33, 0.28, 0.94),
			Color(1, 1, 1, 0.45), 14, 2)
		gaya.tengah(self, r2, msg, 19)
	if gelap > 0.0:
		draw_rect(Rect2(Vector2.ZERO, v), Color(0, 0, 0, gelap))
		if gelap > 0.8:
			gaya.tengah(self, Rect2(0, v.y * 0.5 - 24, v.x, 48), "Zzz...", 32, Color(0.8, 0.85, 1.0, gelap))
	if help:
		draw_rect(Rect2(Vector2.ZERO, v), Color(0.01, 0.02, 0.05, 0.62))
		var rp := Rect2(floor(v.x * 0.5 - 450), floor(v.y * 0.5 - 250), 900, 500)
		gaya.panel(self, rp, 22)
		gaya.tengah(self, Rect2(rp.position + Vector2(0, 18), Vector2(rp.size.x, 52)), "LAST TRAIN  v0.9", 36, Gaya.KUNING)
		var y := rp.position.y + 88
		for t in HELP:
			gaya.tengah(self, Rect2(rp.position.x + 20, y, rp.size.x - 40, 34), tr(t), 18, Color.white, false)
			y += 42
		gaya.tengah(self, Rect2(rp.position.x, rp.end.y - 62, rp.size.x, 40), tr("Sentuh untuk mulai"), 22, Gaya.KUNING)
