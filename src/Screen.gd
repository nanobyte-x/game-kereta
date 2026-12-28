extends Control
# Isi layar monitor di konsol (data hidup dari simulasi).

var sim
var font_path := ""
var info := {"next": "-", "dist": 0.0, "limit": 0}
var _f := {}

func f(sz: int) -> DynamicFont:
	if not _f.has(sz):
		var d := DynamicFont.new()
		d.font_data = load(font_path)
		d.size = sz
		_f[sz] = d
	return _f[sz]

func _text(p: Vector2, t: String, sz: int, col := Color(0.8, 0.94, 1.0)) -> void:
	draw_string(f(sz), p, t, col)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 320, 240), Color(0.02, 0.08, 0.12))
	draw_rect(Rect2(0, 0, 320, 26), Color(0.06, 0.24, 0.36))
	_text(Vector2(8, 19), "LAST TRAIN LT-01", 16)
	if not sim.battery:
		_text(Vector2(84, 130), tr("AKI MATI"), 30, Color(0.4, 0.5, 0.55))
		return
	_text(Vector2(214, 19), tr("BATAS %d") % info.limit, 16, Color(1, 0.8, 0.2))
	var over: bool = sim.kmh() > info.limit + 2
	_text(Vector2(12, 108), "%d" % int(round(sim.kmh())), 76, Color(1, 0.35, 0.25) if over else Color(0.95, 0.99, 1.0))
	_text(Vector2(16, 130), tr("km/j"), 18, Color(0.55, 0.75, 0.85))
	var rows := [["GAS", sim.throttle / 8.0, "%d" % sim.throttle], [tr("PIPA"), sim.bp / 5.0, "%.1f" % sim.bp],
		["MR", sim.mr / 10.0, "%.1f" % sim.mr], [tr("PASIR"), sim.sand_left / 100.0, "%d%%" % int(sim.sand_left)]]
	for i in rows.size():
		var y = 40 + i * 25
		_text(Vector2(160, y + 12), rows[i][0], 13)
		draw_rect(Rect2(208, y + 2, 70, 11), Color(0.12, 0.22, 0.28))
		draw_rect(Rect2(208, y + 2, 70 * clamp(rows[i][1], 0.0, 1.0), 11), Color(0.2, 0.8, 0.95))
		_text(Vector2(283, y + 12), rows[i][2], 13)
	draw_rect(Rect2(8, 146, 304, 1), Color(0.2, 0.4, 0.5))
	_text(Vector2(10, 172), tr("BERIKUT: %s") % info.next, 18)
	_text(Vector2(10, 198), tr("Jarak %d m") % int(info.dist), 18)
	var msg: String = tr("SIAP JALAN") if sim.power_cut == "" else tr("TRAKSI PUTUS: %s") % tr(sim.power_cut).to_upper()
	_text(Vector2(10, 228), msg, 14, Color(0.3, 0.95, 0.55) if sim.power_cut == "" else Color(1, 0.7, 0.2))
