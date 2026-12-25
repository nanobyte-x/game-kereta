extends Control
# HUD sentuh multi-jari, semua digambar dari kode.

signal pressed(id)
signal released(id)
signal look(rel)
signal zoom(factor)
signal world_touch(index, pos)
signal world_drag(index, rel)
signal world_release(index)

var sim
var font_path := "res://assets/font/DejaVuSans-Bold.ttf"
var info := {"next": "-", "dist": 0.0, "limit": 0, "score": 0, "fps": 0, "hint": "", "over": false, "cam": "KABIN", "time": "SIANG", "gfx": "SEDANG"}
var msg := ""
var msg_bad := false
var msg_t := 0.0
var help := true
var grabbed := {}          # index jari -> true bila tuas 3D dipegang
var _touch := {}           # index -> {id, pos}
var _fonts := {}
var buttons := []          # {id, rect, label, hold}
var levers := {}           # id -> rect

const HELP := [
	"CARA MENJALANKAN LOKOMOTIF",
	"1. AKI, lalu MESIN (tunggu starter sampai hidup)",
	"2. PINTU untuk naikkan penumpang, tunggu selesai, tutup lagi",
	"3. REVERSER ke MAJU",
	"4. Lepas PARKIR, geser REM RANGKAIAN ke LEPAS (tunggu pipa 5.0 bar)",
	"5. Naikkan GAS pelan-pelan (langsung 8 = roda selip)",
	"6. Berhenti tepat di rambu STOP stasiun berikutnya",
	"Tekan WASPADA bila alarm berbunyi. Patuhi batas kecepatan.",
	"Geser layar: lihat sekeliling. Tuas di kabin juga bisa digeser.",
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
	var s := view_size()
	var m := 16.0
	buttons.clear()
	var grid := [["battery", "AKI"], ["engine", "MESIN"], ["doors", "PINTU"], ["parking", "PARKIR"], ["emergency", "DARURAT"],
		["headlight", "LAMPU"], ["cablight", "L.KABIN"], ["horn", "KLAKSON"], ["sand", "PASIR"], ["vigil", "WASPADA"]]
	var w := 116.0
	var h := 56.0
	var x0 := (s.x - (5 * w + 4 * 8)) * 0.5
	for i in grid.size():
		var r := Rect2(x0 + (i % 5) * (w + 8), s.y - m - 2 * h - 8 + (i / 5) * (h + 8), w, h)
		buttons.append({"id": grid[i][0], "rect": r, "label": grid[i][1], "hold": grid[i][0] in ["horn", "sand"]})
	var top := [["camera", "KAMERA"], ["time", "WAKTU"], ["gfx", "GRAFIS"], ["help", "BANTUAN"]]
	for i in top.size():
		buttons.append({"id": top[i][0], "rect": Rect2(s.x - m - (4 - i) * 116.0, m, 108, 48), "label": top[i][1], "hold": false})
	var lh := 390.0
	var y := s.y - m - lh
	levers = {
		"brake": Rect2(m, y, 122, lh),
		"indep": Rect2(m + 130, y + 90, 94, lh - 90),
		"throttle": Rect2(s.x - m - 110, y, 110, lh),
		"reverser": Rect2(s.x - m - 110 - 8 - 112, y + 150, 112, lh - 150),
	}
	update()

func show_message(t: String, bad := false) -> void:
	msg = t
	msg_bad = bad
	msg_t = 4.0
	update()

func _process(dt: float) -> void:
	if msg_t > 0.0:
		msg_t -= dt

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
	for b in buttons:
		if b.rect.has_point(p):
			_touch[i] = {"id": b.id, "pos": p}
			emit_signal("pressed", b.id)
			return
	for id in levers:
		if levers[id].grow(6).has_point(p):
			_touch[i] = {"id": "lever:" + id, "pos": p}
			_apply_lever(id, p)
			return
	_touch[i] = {"id": "world", "pos": p}
	emit_signal("world_touch", i, p)

func _up(i: int) -> void:
	if not _touch.has(i):
		return
	var id: String = _touch[i].id
	_touch.erase(i)
	if id == "world":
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
	if id.begins_with("lever:"):
		var lv := id.substr(6)
		if _lever_slot(lv, p) != _lever_slot(lv, old):
			_apply_lever(lv, p)
			update()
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

# ---------------------------------------------------------------- gambar
func _panel(r: Rect2, col := Color(0.03, 0.06, 0.09, 0.66), border := Color(1, 1, 1, 0.16)) -> void:
	draw_rect(r, col)
	draw_rect(r, border, false, 2.0)

func _text(p: Vector2, t: String, sz: int, col := Color.white) -> void:
	draw_string(f(sz), p, t, col)

func _ctext(r: Rect2, t: String, sz: int, col := Color.white) -> void:
	var w := f(sz).get_string_size(t).x
	_text(Vector2(r.position.x + (r.size.x - w) * 0.5, r.position.y + r.size.y * 0.5 + sz * 0.36), t, sz, col)

func _active(id: String) -> Color:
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
	return off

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
	var s := view_size()
	# panel info
	_panel(Rect2(16, 16, 350, 184))
	var over: bool = info.over
	_text(Vector2(30, 84), str(int(round(sim.kmh()))), 68, Color(1, 0.35, 0.25) if over else Color.white)
	_text(Vector2(160, 84), "km/j", 20, Color(0.7, 0.8, 0.9))
	var c := Vector2(322, 56)
	draw_circle(c, 31, Color(0.85, 0.08, 0.05))
	draw_circle(c, 24, Color(0.97, 0.97, 0.93))
	_ctext(Rect2(c - Vector2(30, 14), Vector2(60, 28)), str(info.limit), 22, Color(0.05, 0.05, 0.05))
	_text(Vector2(30, 116), "%s  %d m" % [info.next, int(info.dist)], 19)
	_text(Vector2(30, 140), "Skor %d" % info.score, 17, Color(1, 0.85, 0.35))
	var rd := [["PIPA", "%.1f" % sim.bp], ["SIL.REM", "%.1f" % sim.bc_loco], ["MR", "%.1f" % sim.mr], ["AMPERE", "%d" % int(sim.amps)]]
	for i in rd.size():
		var x = 30 + i * 84
		_text(Vector2(x, 168), rd[i][0], 12, Color(0.6, 0.75, 0.88))
		_text(Vector2(x, 190), rd[i][1], 18)
	_text(Vector2(s.x - 100, 86), "%d FPS" % info.fps, 15, Color(0.75, 1.0, 0.75))

	# indikator
	var lamps := []
	if sim.slip: lamps.append(["RODA SELIP", Color(0.75, 0.1, 0.05)])
	if over: lamps.append(["KECEPATAN LEBIH", Color(0.75, 0.1, 0.05)])
	if sim.compressor: lamps.append(["KOMPRESOR", Color(0.6, 0.4, 0.05)])
	for i in lamps.size():
		var r := Rect2(16 + i * 178, 208, 170, 30)
		draw_rect(r, lamps[i][1])
		_ctext(r, lamps[i][0], 14)

	for b in buttons:
		_panel(b.rect, _active(b.id))
		var label: String = b.label
		var sz := 17
		if b.id == "headlight":
			label = ["LAMPU", "LAMPU REDUP", "LAMPU JAUH"][sim.headlight]
			sz = 14 if sim.headlight > 0 else 17
		elif b.id == "camera":
			sz = 15
		elif b.id in ["time", "gfx", "help"]:
			sz = 15
		_ctext(b.rect, label, sz)

	_lever("brake", "REM RANGKAIAN", ["LEPAS", "REM 1", "REM 2", "REM 3", "REM 4", "PENUH", "DARURAT"], sim.train_brake,
		Color(0.75, 0.1, 0.06, 0.95) if sim.train_brake == 6 else Color(0.75, 0.45, 0.05, 0.95))
	_lever("indep", "REM LOK", ["0", "1", "2", "3", "4"], sim.indep_brake, Color(0.72, 0.62, 0.05, 0.95))
	_lever("throttle", "GAS", ["8", "7", "6", "5", "4", "3", "2", "1", "0"], 8 - sim.throttle, Color(0.08, 0.48, 0.75, 0.95))
	_lever("reverser", "REVERSER", ["MAJU", "NETRAL", "MUNDUR"], 1 - sim.reverser, Color(0.12, 0.5, 0.25, 0.95))

	var grid_top: float = s.y - 16 - 120
	if info.hint != "" and not help:
		var w := f(18).get_string_size(info.hint).x + 28
		var r := Rect2((s.x - w) * 0.5, grid_top - 42, w, 34)
		_panel(r, Color(0.05, 0.2, 0.35, 0.82))
		_ctext(r, info.hint, 18, Color(0.9, 0.96, 1.0))
	if msg_t > 0.0:
		var w2 := f(22).get_string_size(msg).x + 36
		var r2 := Rect2((s.x - w2) * 0.5, 100, w2, 44)
		_panel(r2, Color(0.6, 0.08, 0.05, 0.9) if msg_bad else Color(0.04, 0.3, 0.18, 0.9))
		_ctext(r2, msg, 22)
	if help:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.72))
		var y := s.y * 0.5 - 220
		for i in HELP.size():
			var sz := 30 if i == 0 else 21
			_ctext(Rect2(0, y, s.x, 30), HELP[i], sz, Color(1, 0.82, 0.3) if (i == 0 or i == HELP.size() - 1) else Color.white)
			y += 52 if i == 0 else 40
