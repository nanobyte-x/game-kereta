extends Control
# HUD sentuh multi-jari, semua digambar dari kode. Tombol muncul sesuai keadaan.

signal pressed(id)
signal released(id)
signal look(rel)
signal zoom(factor)
signal world_touch(index, pos)
signal world_drag(index, rel)
signal world_release(index)

const RJ := 92.0                    # jari-jari joystick

var sim
var font_path := "res://assets/font/DejaVuSans-Bold.ttf"
var s := {                          # keadaan dari Main
	"duduk": false, "kabin": false, "auto": false, "pintu": "", "bisa_duduk": false, "bisa_tidur": false,
	"pegang": "", "nama": "", "bidik": false, "tahan": 0.0, "sah": false,
	"next": "-", "dist": 0.0, "limit": 0, "waktu": "PAGI", "fps": 0, "res": 0, "hint": "", "over": false,
}
var menu := false
var help := false
var menu_info := {"gfx": "SEDANG", "peka": "SEDANG", "suara": "NYALA"}
var gelap := 0.0                    # layar gelap (tidur)
var msg := ""
var msg_bad := false
var msg_t := 0.0
var joy := Vector2.ZERO
var lari := false
var grabbed := {}                   # index jari -> true bila tuas 3D dipegang
var _touch := {}                    # index -> {id, pos, awal}
var _fonts := {}
var levers := {}
var _tombol := []                   # tombol yang sedang tampil

const HELP := [
	"LAST TRAIN  v0.5",
	"Kiri bawah: geser untuk jalan (geser jauh = lari). Kanan: geser untuk melihat.",
	"Arahkan tanda + ke barang, TAHAN tombol tangan 1,5 detik untuk mengangkat.",
	"Saat memegang: putar, guling, TARUH. Makanan / minuman bisa langsung dipakai.",
	"Pintu samping: dekati lalu tekan BUKA PINTU untuk turun ke stasiun.",
	"Kabin: tekan OTOMATIS agar kereta jalan sendiri, atau DUDUK untuk mengemudi manual.",
	"STOP mematikan kereta (berhenti mulus 10 detik).",
	"PC: WASD jalan, tahan E angkat, Q taruh, R/L/U putar, F aksi, V kamera.",
	"",
	"Sentuh untuk mulai",
]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0
	get_viewport().connect("size_changed", self, "layout")
	layout()

func f(sz: int) -> DynamicFont:
	if not _fonts.has(sz):
		var d := DynamicFont.new()
		d.font_data = load(font_path)
		d.size = sz
		d.use_filter = true
		_fonts[sz] = d
	return _fonts[sz]

func view_size() -> Vector2:
	return get_viewport_rect().size

func layout() -> void:
	var v := view_size()
	var m := 16.0
	var lh := 390.0
	var y := v.y - m - lh
	levers = {
		"brake": Rect2(m, y, 122, lh),
		"indep": Rect2(m + 130, y + 90, 94, lh - 90),
		"throttle": Rect2(v.x - m - 110, y, 110, lh),
		"reverser": Rect2(v.x - m - 110 - 8 - 112, y + 150, 112, lh - 150),
	}
	update()

func show_message(t: String, bad := false) -> void:
	msg = t
	msg_bad = bad
	msg_t = 3.5
	update()

func _process(dt: float) -> void:
	if msg_t > 0.0:
		msg_t -= dt

# ---------------------------------------------------------------- daftar tombol
func _bulat(id: String, c: Vector2, r: float, label: String, warna := Color(0.04, 0.08, 0.12, 0.62), tahan := false) -> Dictionary:
	return {"id": id, "c": c, "r": r, "rect": Rect2(c - Vector2(r, r), Vector2(r, r) * 2), "label": label, "warna": warna, "tahan": tahan, "bulat": true}

func _kotak(id: String, r: Rect2, label: String, warna := Color(0.04, 0.08, 0.12, 0.66), tahan := false) -> Dictionary:
	return {"id": id, "c": r.position + r.size * 0.5, "r": 0.0, "rect": r, "label": label, "warna": warna, "tahan": tahan, "bulat": false}

func susun() -> Array:
	var v := view_size()
	var t := []
	if menu:
		var isi := [["lanjut", "LANJUT"], ["gfx", "GRAFIS: " + menu_info.gfx], ["peka", "SENSITIVITAS: " + menu_info.peka],
			["suara", "SUARA: " + menu_info.suara], ["waktu", "LEWATI WAKTU"], ["bantuan", "BANTUAN"],
			["ulang", "MULAI DARI AWAL"], ["keluar", "KELUAR"]]
		for i in isi.size():
			var col = i % 2
			var r := Rect2(v.x * 0.5 - 330 + col * 340, v.y * 0.5 - 170 + (i / 2) * 86, 320, 70)
			t.append(_kotak(isi[i][0], r, isi[i][1]))
		return t
	t.append(_kotak("menu", Rect2(v.x - 116, 16, 100, 50), "MENU"))
	t.append(_kotak("kamera", Rect2(v.x - 240, 16, 112, 50), "KAMERA"))
	var merah := Color(0.75, 0.07, 0.05, 0.92)
	var hijau := Color(0.08, 0.5, 0.25, 0.92)
	var oto: Color = hijau if s.auto else Color(0.05, 0.22, 0.36, 0.86)
	if s.duduk:
		t.append(_bulat("otomatis", Vector2(v.x - 206, 150), 54, "OTOMATIS", oto))
		t.append(_bulat("stop", Vector2(v.x - 78, 150), 54, "STOP", merah))
		t.append(_bulat("berdiri", Vector2(86, 262), 48, "BERDIRI"))
		var grid := [["battery", "AKI"], ["engine", "MESIN"], ["doors", "PINTU"], ["parking", "PARKIR"], ["emergency", "DARURAT"],
			["headlight", "LAMPU"], ["cablight", "L.KABIN"], ["horn", "KLAKSON"], ["sand", "PASIR"], ["vigil", "WASPADA"]]
		var w := 112.0
		var h := 54.0
		var x0 := (v.x - (5 * w + 4 * 8)) * 0.5
		for i in grid.size():
			var r := Rect2(x0 + (i % 5) * (w + 8), v.y - 16 - 2 * h - 8 + (i / 5) * (h + 8), w, h)
			t.append(_kotak(grid[i][0], r, grid[i][1], _warna_kabin(grid[i][0]), grid[i][0] in ["horn", "sand"]))
		return t
	if s.kabin:
		t.append(_bulat("otomatis", Vector2(v.x - 206, 150), 54, "OTOMATIS", oto))
		t.append(_bulat("stop", Vector2(v.x - 78, 150), 54, "STOP", merah))
	var dasar := Vector2(v.x - 118, v.y - 128)
	if s.pegang == "":
		t.append(_bulat("tangan", dasar, 68, "", Color(0.04, 0.08, 0.12, 0.6), true))
	else:
		t.append(_bulat("taruh", dasar, 68, "TARUH", hijau if s.sah else Color(0.45, 0.2, 0.2, 0.85)))
		t.append(_bulat("kiri", dasar + Vector2(-150, -6), 46, "KIRI"))
		t.append(_bulat("kanan", dasar + Vector2(-112, -112), 46, "KANAN"))
		t.append(_bulat("atas", dasar + Vector2(-8, -150), 46, "ATAS"))
		t.append(_bulat("batal", dasar + Vector2(-262, 30), 38, "BATAL"))
		if s.pegang == "makanan":
			t.append(_kotak("makan", Rect2(dasar + Vector2(-330, -130), Vector2(104, 104)), "MAKAN", Color(0.55, 0.35, 0.05, 0.9)))
		elif s.pegang == "minuman":
			t.append(_kotak("minum", Rect2(dasar + Vector2(-330, -130), Vector2(104, 104)), "MINUM", Color(0.05, 0.3, 0.55, 0.9)))
	var y := v.y - 290.0 if s.pegang == "" else v.y - 450.0
	if s.pintu != "":
		t.append(_kotak("doors", Rect2(v.x - 208, y, 180, 62), s.pintu + " PINTU", Color(0.55, 0.36, 0.05, 0.9)))
		y -= 74
	if s.bisa_duduk and s.pegang == "":
		t.append(_kotak("duduk", Rect2(v.x - 208, y, 180, 62), "DUDUK", Color(0.05, 0.22, 0.36, 0.9)))
		y -= 74
	if s.bisa_tidur and s.pegang == "":
		t.append(_kotak("tidur", Rect2(v.x - 208, y, 180, 62), "TIDUR", Color(0.2, 0.1, 0.35, 0.9)))
	return t

func _warna_kabin(id: String) -> Color:
	var on := Color(0.10, 0.45, 0.22, 0.85)
	var warn := Color(0.62, 0.40, 0.04, 0.9)
	var red := Color(0.70, 0.08, 0.05, 0.92)
	var off := Color(0.04, 0.08, 0.12, 0.66)
	match id:
		"battery": return on if sim.battery else off
		"engine": return on if sim.engine == 2 else (warn if sim.engine == 1 else off)
		"doors": return warn if sim.doors_open else off
		"parking": return red if sim.parking else off
		"emergency": return red if sim.emergency else Color(0.32, 0.05, 0.04, 0.8)
		"headlight": return on if sim.headlight > 0 else off
		"cablight": return on if sim.cab_light else off
		"horn": return warn if sim.horn else off
		"sand": return warn if sim.sand else off
		"vigil":
			if sim.vigilance_alarm:
				return red if fmod(OS.get_ticks_msec() / 1000.0, 0.5) < 0.25 else warn
	return off

# ---------------------------------------------------------------- sentuhan
func _lever_count(id: String) -> int:
	return {"brake": 7, "indep": 5, "throttle": 9, "reverser": 3}[id]

func _lever_slot(id: String, pos: Vector2) -> int:
	var r: Rect2 = levers[id]
	var n := _lever_count(id)
	var t := clamp((pos.y - r.position.y - 34) / (r.size.y - 38), 0.0, 0.999)
	return int(t * n)

func _apply_lever(id: String, pos: Vector2) -> void:
	var i := _lever_slot(id, pos)
	match id:
		"brake": sim.set_train_brake(i)
		"indep": sim.set_indep_brake(i)
		"throttle": sim.set_throttle(8 - i)
		"reverser": sim.set_reverser(1 - i)

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			_down(e.index, e.position)
		else:
			_up(e.index)
		update()
	elif e is InputEventScreenDrag:
		_drag(e.index, e.position, e.relative)

func _down(i: int, p: Vector2) -> void:
	if help:
		help = false
		_touch[i] = {"id": "none", "pos": p}
		return
	for b in susun():
		var kena: bool = (p.distance_to(b.c) <= b.r + 8) if b.bulat else b.rect.grow(4).has_point(p)
		if kena:
			_touch[i] = {"id": b.id, "pos": p, "tahan": b.tahan}
			emit_signal("pressed", b.id)
			return
	if menu:
		_touch[i] = {"id": "none", "pos": p}
		return
	if s.duduk:
		for id in levers:
			if levers[id].grow(6).has_point(p):
				_touch[i] = {"id": "lever:" + id, "pos": p}
				_apply_lever(id, p)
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
		lari = d.length() > 1.35
		joy = d.limit_length(1.0)
	elif id.begins_with("lever:"):
		var lv := id.substr(6)
		if _lever_slot(lv, p) != _lever_slot(lv, old):
			_apply_lever(lv, p)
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
func _panel(r: Rect2, col := Color(0.03, 0.06, 0.09, 0.62), border := Color(1, 1, 1, 0.16)) -> void:
	draw_rect(r, col)
	draw_rect(r, border, false, 2.0)

func _text(p: Vector2, t: String, sz: int, col := Color.white) -> void:
	draw_string(f(sz), p, t, col)

func _ctext(r: Rect2, t: String, sz: int, col := Color.white) -> void:
	var w := f(sz).get_string_size(t).x
	_text(Vector2(r.position.x + (r.size.x - w) * 0.5, r.position.y + r.size.y * 0.5 + sz * 0.36), t, sz, col)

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
	draw_arc(c, 17, a0, a1, 24, Color.white, 4.0, true)
	var u := c + Vector2(cos(a1), sin(a1)) * 17
	var t := Vector2(-sin(a1), cos(a1)) * arah
	var n := Vector2(cos(a1), sin(a1))
	draw_colored_polygon(PoolVector2Array([u + t * 11, u - n * 8, u + n * 8]), Color.white)

func _gambar_tombol(b: Dictionary) -> void:
	var aktif := _ada(b.id)
	var col: Color = b.warna.lightened(0.18) if aktif else b.warna
	if b.bulat:
		draw_circle(b.c, b.r, col)
		_cincin(b.c, b.r, 3.0, Color(1, 1, 1, 0.55))
	else:
		_panel(b.rect, col, Color(1, 1, 1, 0.3))
	match b.id:
		"tangan":
			_tangan(b.c)
			if s.tahan > 0.0:
				_cincin(b.c, b.r + 9, 8.0, Color(0.45, 0.9, 1.0), s.tahan)
		"kiri", "kanan":
			_ikon_putar(b.c + Vector2(0, -6), -1.0 if b.id == "kiri" else 1.0)
			_ctext(Rect2(b.c + Vector2(-46, 14), Vector2(92, 22)), b.label, 13)
		"atas":
			draw_colored_polygon(PoolVector2Array([b.c + Vector2(0, -22), b.c + Vector2(15, 0), b.c + Vector2(-15, 0)]), Color.white)
			_ctext(Rect2(b.c + Vector2(-46, 8), Vector2(92, 22)), b.label, 13)
		"stop":
			_ctext(b.rect, b.label, 24)
		"otomatis":
			_ctext(b.rect, b.label, 15)
		"headlight":
			_ctext(b.rect, ["LAMPU", "LAMPU REDUP", "LAMPU JAUH"][sim.headlight], 13 if sim.headlight > 0 else 16)
		_:
			var sz := 16
			if b.rect.size.x >= 300:
				sz = 22
			elif b.id in ["doors", "duduk", "tidur", "taruh", "makan", "minum"]:
				sz = 20
			_ctext(b.rect, b.label, sz)

func _lever(id: String, title: String, labels: Array, sel: int, accent: Color) -> void:
	var r: Rect2 = levers[id]
	_panel(r)
	_ctext(Rect2(r.position + Vector2(0, 4), Vector2(r.size.x, 26)), title, 15, Color(0.75, 0.86, 0.95))
	var n := labels.size()
	var h := (r.size.y - 38) / n
	for i in n:
		var sr := Rect2(r.position.x + 6, r.position.y + 34 + i * h + 2, r.size.x - 12, h - 4)
		if i == sel:
			draw_rect(sr, accent)
			draw_rect(sr, Color.white, false, 2.0)
		else:
			draw_rect(sr, Color(1, 1, 1, 0.07))
		_ctext(sr, labels[i], 17 if i == sel else 14, Color.white if i == sel else Color(1, 1, 1, 0.55))

func _draw() -> void:
	var v := view_size()
	var besar: bool = s.duduk or s.kabin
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
			var w := f(18).get_string_size(s.nama).x + 20
			_panel(Rect2(c + Vector2(-w * 0.5, 32), Vector2(w, 28)), Color(0, 0, 0, 0.4), Color(1, 1, 1, 0.0))
			_ctext(Rect2(c + Vector2(-w * 0.5, 32), Vector2(w, 28)), s.nama, 18)
	# panel info
	if besar:
		_panel(Rect2(16, 16, 350, 184))
		_text(Vector2(30, 84), str(int(round(sim.kmh()))), 66, Color(1, 0.35, 0.25) if s.over else Color.white)
		_text(Vector2(160, 84), "km/j", 20, Color(0.7, 0.8, 0.9))
		var c2 := Vector2(322, 56)
		draw_circle(c2, 31, Color(0.85, 0.08, 0.05))
		draw_circle(c2, 24, Color(0.97, 0.97, 0.93))
		_ctext(Rect2(c2 - Vector2(30, 14), Vector2(60, 28)), str(s.limit), 22, Color(0.05, 0.05, 0.05))
		_text(Vector2(30, 116), "%s  %d m" % [s.next, int(s.dist)], 19)
		_text(Vector2(30, 140), s.waktu, 17, Color(1, 0.85, 0.35))
		var rd := [["PIPA", "%.1f" % sim.bp], ["SIL.REM", "%.1f" % sim.bc_loco], ["MR", "%.1f" % sim.mr], ["AMPERE", "%d" % int(sim.amps)]]
		for i in rd.size():
			var x = 30 + i * 84
			_text(Vector2(x, 168), rd[i][0], 12, Color(0.6, 0.75, 0.88))
			_text(Vector2(x, 190), rd[i][1], 18)
	else:
		_panel(Rect2(16, 16, 330, 66))
		_text(Vector2(28, 44), "%s  %d m" % [s.next, int(s.dist)], 18)
		_text(Vector2(28, 70), "%s   %d km/j" % [s.waktu, int(round(sim.kmh()))], 16, Color(1, 0.85, 0.35))
	_text(Vector2(v.x - 120, 90), "%d FPS  %dp" % [s.fps, s.res], 14, Color(0.75, 1.0, 0.75, 0.8))

	if s.duduk and not menu:
		_lever("brake", "REM RANGKAIAN", ["LEPAS", "REM 1", "REM 2", "REM 3", "REM 4", "PENUH", "DARURAT"], sim.train_brake,
			Color(0.75, 0.1, 0.06, 0.95) if sim.train_brake == 6 else Color(0.75, 0.45, 0.05, 0.95))
		_lever("indep", "REM LOK", ["0", "1", "2", "3", "4"], sim.indep_brake, Color(0.72, 0.62, 0.05, 0.95))
		_lever("throttle", "GAS", ["8", "7", "6", "5", "4", "3", "2", "1", "0"], 8 - sim.throttle, Color(0.08, 0.48, 0.75, 0.95))
		_lever("reverser", "REVERSER", ["MAJU", "NETRAL", "MUNDUR"], 1 - sim.reverser, Color(0.12, 0.5, 0.25, 0.95))
	elif not s.duduk and not menu and not help:
		var pusat := Vector2(170, v.y - 170)
		for k in _touch:
			if _touch[k].id == "joy":
				pusat = _touch[k].awal
		draw_circle(pusat, RJ, Color(1, 1, 1, 0.08))
		_cincin(pusat, RJ, 3.0, Color(1, 1, 1, 0.3))
		draw_circle(pusat + joy * RJ * (1.45 if lari else 1.0), 38, Color(1, 1, 1, 0.34 if lari else 0.24))

	if menu:
		draw_rect(Rect2(Vector2.ZERO, v), Color(0, 0, 0, 0.72))
		_ctext(Rect2(0, v.y * 0.5 - 250, v.x, 50), "LAST TRAIN", 40, Color(1, 0.82, 0.3))
	if not help:
		for b in susun():
			_gambar_tombol(b)

	var atas: float = v.y - 16 - 116 if s.duduk else v.y - 40
	if s.hint != "" and not help and not menu:
		var w := f(18).get_string_size(s.hint).x + 28
		var r := Rect2((v.x - w) * 0.5, atas - 42, w, 34)
		_panel(r, Color(0.05, 0.2, 0.35, 0.8))
		_ctext(r, s.hint, 18, Color(0.9, 0.96, 1.0))
	if msg_t > 0.0:
		var w2 := f(21).get_string_size(msg).x + 36
		var r2 := Rect2((v.x - w2) * 0.5, 92, w2, 42)
		_panel(r2, Color(0.6, 0.08, 0.05, 0.88) if msg_bad else Color(0.04, 0.3, 0.2, 0.88))
		_ctext(r2, msg, 21)
	if gelap > 0.0:
		draw_rect(Rect2(Vector2.ZERO, v), Color(0, 0, 0, gelap))
		if gelap > 0.8:
			_ctext(Rect2(0, v.y * 0.5 - 20, v.x, 40), "Zzz...", 30, Color(0.8, 0.85, 1.0, gelap))
	if help:
		draw_rect(Rect2(Vector2.ZERO, v), Color(0.01, 0.02, 0.04, 0.8))
		var y := v.y * 0.5 - 230
		for i in HELP.size():
			var sz := 36 if i == 0 else 20
			_ctext(Rect2(0, y, v.x, 30), HELP[i], sz, Color(1, 0.82, 0.3) if (i == 0 or i == HELP.size() - 1) else Color.white)
			y += 62 if i == 0 else 42
