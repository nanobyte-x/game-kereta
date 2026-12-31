extends Control
# Tombol dan panel di Lobby, digambar dari kode (gaya sama dengan HUD permainan).

signal tekan(id)
signal look(rel)
signal zoom(factor)

const Gaya := preload("res://src/Gaya.gd")
const PanelDagang := preload("res://src/PanelDagang.gd")
const RJ := 80.0

# nama & keterangan tiap bangunan; Toko dan Inventaris punya panel sendiri (PanelDagang.gd),
# sisanya panel "segera hadir"
const ISI := {
	"inventaris": ["Inventaris", "Lihat barang dan perlengkapan yang kamu punya."],
	"toko": ["Toko", "Beli perbekalan dan upgrade perlengkapan dengan koin."],
	"kelas": ["Kelas", "Beli kelas dengan koin untuk mendapat keahlian."],
	"misi": ["Misi", "Misi harian dan mingguan, lengkap dengan yang sudah dan belum selesai."],
	"pencapaian": ["Pencapaian", "Lihat pencapaianmu dan pamerkan di atas kepala."],
}
const BAR := [["info_inventaris", "Inventaris", "tas"], ["info_toko", "Toko", "toko"], ["mulai_bar", "Mulai Main", "gerbong"],
	["info_kelas", "Kelas", "kelas"], ["info_misi", "Misi", "misi"], ["info_pencapaian", "Pencapaian", "pencapaian"]]

var lobi
var atur
var gaya
var menu := false                   # menu Pengaturan terbuka (ditangani Menu.gd)
var dialog := false                 # pilihan Mulai / Batal
var info := ""                      # panel yang terbuka: "toko", "inventaris", "kelas", ...
var tab := ""                       # tab panel Toko / Inventaris
var profil                          # koin & inventaris (Profil.gd)
var dagang                          # PanelDagang
var joy := Vector2.ZERO
var lari := false
var kursi := -1
var duduk := false
var gedung := ""
var fps := 0
var res := 0
var _touch := {}
var _pesan := ""
var _pesan_t := 0.0
var _buruk := false
var _logo: Texture
var _ikon := {}

func _ready() -> void:
	gaya = Gaya.new()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0
	_logo = load("res://assets/ui/logo.png")
	dagang = PanelDagang.new()
	dagang.gaya = gaya
	dagang.profil = profil

func buka_panel(id: String) -> void:
	info = id
	tab = {"toko": "beli", "inventaris": "barang"}.get(id, "")
	_pesan_t = 0.0

func berpanel() -> bool:
	return info == "toko" or info == "inventaris"

func pesan(t: String, buruk := false) -> void:
	if buruk or atur.d.tampil_notif:
		_pesan = t
		_buruk = buruk
		_pesan_t = 3.0
		update()

func _process(dt: float) -> void:
	if _pesan_t > 0.0:
		_pesan_t -= dt
		if _pesan_t <= 0.0:
			update()

func ikon_gedung(id: String) -> Texture:
	var k: String = id + "_" + atur.d.bahasa
	if not _ikon.has(k):
		_ikon[k] = load("res://assets/ui/gedung/%s.png" % k)
	return _ikon[k]

# ---------------------------------------------------------------- daftar tombol
func _tombol(id: String, r: Rect2, label: String, bulat := false) -> Dictionary:
	return {"id": id, "rect": r, "label": label, "bulat": bulat}

func rect_dialog() -> Rect2:
	var v := get_viewport_rect().size
	return Rect2(floor((v.x - 520) * 0.5), floor(v.y * 0.5 - 215), 520, 250)

func rect_info() -> Rect2:
	var v := get_viewport_rect().size
	return Rect2(floor((v.x - 700) * 0.5), floor((v.y - 440) * 0.5), 700, 440)

func _rect_bar(i: int) -> Rect2:
	var v := get_viewport_rect().size
	var x := floor((v.x - 744) * 0.5)
	for n in i:
		x += 184 if n == 2 else 112
	return Rect2(x, v.y - 134, 174, 120) if i == 2 else Rect2(x, v.y - 118, 102, 104)

func susun() -> Array:
	var v := get_viewport_rect().size
	var t := []
	if menu:
		return t
	if berpanel():
		return dagang.tombol(v, tab)
	if info != "":
		var r := rect_info()
		t.append(_tombol("tutup_info", Rect2(r.position.x + 250, r.end.y - 84, 200, 60), "TUTUP"))
		return t
	t.append(_tombol("menu", Rect2(v.x - 142, 14, 128, 50), "MENU"))
	t.append(_tombol("kamera", Rect2(v.x - 286, 14, 136, 50), "KAMERA"))
	for i in BAR.size():
		t.append(_tombol(BAR[i][0], _rect_bar(i), BAR[i][1]))
	t.append(_tombol("lompat", Rect2(v.x - 180, v.y - 190, 124, 124), "LOMPAT", true))
	if duduk:
		t.append(_tombol("berdiri", Rect2(v.x - 232, v.y - 270, 210, 62), "BERDIRI"))
	elif kursi >= 0:
		t.append(_tombol("duduk", Rect2(v.x - 232, v.y - 270, 210, 62), "DUDUK"))
	if dialog:
		var r := rect_dialog()
		t.append(_tombol("batal", Rect2(r.position.x + 34, r.end.y - 94, 200, 66), "BATAL"))
		t.append(_tombol("mulai", Rect2(r.end.x - 270, r.end.y - 94, 236, 66), "MULAI"))
	elif gedung != "":
		t.append(_tombol("info_" + gedung, Rect2(floor(v.x * 0.5 - 140), v.y - 210, 280, 58), "BUKA " + ISI[gedung][0].to_upper()))
	return t

# ---------------------------------------------------------------- sentuhan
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
	var v := get_viewport_rect().size
	# urutan terbalik: yang digambar paling atas (dialog) didahulukan
	var daftar := susun()
	daftar.invert()
	for b in daftar:
		if b.rect.grow(4).has_point(p):
			_touch[i] = {"id": b.id, "pos": p}
			emit_signal("tekan", b.id)
			return
	if info != "" or (dialog and rect_dialog().has_point(p)):
		_touch[i] = {"id": "none", "pos": p}
		return
	if p.x < v.x * 0.4 and p.y > v.y * 0.35 and not _ada("joy"):
		_touch[i] = {"id": "joy", "pos": p, "awal": p}
		return
	_touch[i] = {"id": "world", "pos": p}

func _ada(id: String) -> bool:
	for k in _touch:
		if _touch[k].id == id:
			return true
	return false

func lepas_semua() -> void:
	for i in _touch.keys():
		_up(i)

func _up(i: int) -> void:
	if not _touch.has(i):
		return
	if _touch[i].id == "joy":
		joy = Vector2.ZERO
		lari = false
	_touch.erase(i)

func _drag(i: int, p: Vector2, rel: Vector2) -> void:
	if not _touch.has(i):
		return
	var id: String = _touch[i].id
	var old: Vector2 = _touch[i].pos
	_touch[i].pos = p
	if id == "joy":
		var d: Vector2 = (p - _touch[i].awal) / RJ
		lari = d.length() > 1.6
		joy = d.limit_length(1.0)
	elif id == "world":
		var lain := []
		for k in _touch:
			if k != i and _touch[k].id == "world":
				lain.append(_touch[k].pos)
		if lain.size() > 0:
			var a: float = old.distance_to(lain[0])
			var b: float = p.distance_to(lain[0])
			if a > 20 and b > 20:
				emit_signal("zoom", a / b)
		else:
			emit_signal("look", rel)
	update()

# ---------------------------------------------------------------- gambar
func _joystick(v: Vector2) -> void:
	var pusat := Vector2(132, v.y - 132)
	for k in _touch:
		if _touch[k].id == "joy":
			pusat = _touch[k].awal
	draw_circle(pusat, RJ, Color(0.05, 0.1, 0.2, 0.4))
	draw_arc(pusat, RJ, 0, TAU, 48, Color(0.75, 0.86, 1.0, 0.7), 3.0, true)
	for a in 4:
		var arah := Vector2.UP.rotated(a * PI * 0.5)
		var sisi := arah.rotated(PI * 0.5)
		var u := pusat + arah * (RJ - 8)
		draw_colored_polygon(PoolVector2Array([u, u - arah * 11 + sisi * 9, u - arah * 11 - sisi * 9]), Color(1, 1, 1, 0.7))
	draw_circle(pusat + joy * RJ * (1.6 if lari else 1.0), 34, Color(0.8, 0.88, 1.0, 0.65 if lari else 0.45))

func _bar(b: Dictionary, i: int) -> void:
	var r: Rect2 = b.rect
	var aktif := _ada(b.id)
	var besar := i == 2
	if besar:
		gaya.kotak(self, r, Color(0.98, 0.66, 0.08) if not aktif else Color(1.0, 0.78, 0.25), Color(1.0, 0.9, 0.5), 24, 4, 14)
		gaya.ikon(self, "gerbong", r.position + Vector2(r.size.x * 0.5, 45), 62, Color(0.24, 0.12, 0.02))
		gaya.tengah(self, Rect2(r.position + Vector2(0, 80), Vector2(r.size.x, 32)), tr(b.label), 25, Color(0.2, 0.1, 0.01))
		return
	gaya.kotak(self, r, Color(0.09, 0.13, 0.32, 0.94) if not aktif else Color(0.18, 0.28, 0.6, 0.96), Color(0.42, 0.56, 0.95, 0.8), 20, 3, 6)
	var tengah := r.position + Vector2(r.size.x * 0.5, 41)
	if BAR[i][2] == "tas":
		gaya.tas(self, tengah)
	else:
		draw_texture_rect(ikon_gedung(BAR[i][2]), Rect2(tengah - Vector2(36, 36), Vector2(72, 72)), false)
	gaya.tengah(self, Rect2(r.position + Vector2(0, 76), Vector2(r.size.x, 24)), tr(b.label), 15)

func _gambar_tombol(b: Dictionary) -> void:
	var r: Rect2 = b.rect
	var aktif := _ada(b.id)
	var pusat := r.position + r.size * 0.5
	match b.id:
		"menu", "kamera":
			gaya.kotak(self, r, Gaya.NAVY if not aktif else Color(0.2, 0.34, 0.6, 0.95), Gaya.TEPI, 14, 2, 5)
			gaya.ikon(self, b.id, r.position + Vector2(28, r.size.y * 0.5), 28)
			gaya.tengah(self, Rect2(r.position + Vector2(46, 0), r.size - Vector2(52, 0)), tr(b.label), 16)
		"lompat":
			gaya.bulat(self, pusat, 62, Color(0.09, 0.2, 0.44, 0.9) if not aktif else Color(0.2, 0.42, 0.75, 0.95), Color(0.55, 0.75, 1.0, 0.95))
			gaya.ikon(self, "segitiga", pusat + Vector2(0, -16), 40)
			gaya.tengah(self, Rect2(pusat + Vector2(-56, 10), Vector2(112, 26)), tr(b.label), 16)
		"mulai":
			gaya.kotak(self, r, Color(0.98, 0.66, 0.08), Color(1.0, 0.92, 0.55), 18, 3, 10)
			gaya.tengah(self, r, tr(b.label), 27, Color(0.2, 0.1, 0.01))
		"batal":
			gaya.kotak(self, r, Color(0.16, 0.2, 0.36), Color(0.5, 0.6, 0.85), 18, 3)
			gaya.tengah(self, r, tr(b.label), 23)
		"tutup_info":
			gaya.kotak(self, r, Color(0.08, 0.45, 0.95), Color(0.55, 0.85, 1.0), 18, 3, 6)
			gaya.tengah(self, r, tr(b.label), 22)
		_:
			gaya.kotak(self, r, Color(0.05, 0.3, 0.68, 0.96), Color(0.55, 0.8, 1.0, 0.9), 16, 2, 6)
			var label: String = b.label
			if label.begins_with("BUKA "):
				label = tr("BUKA %s") % tr(ISI[gedung][0]).to_upper()
			else:
				label = tr(label)
			gaya.tengah(self, r, label, 21)

func _draw() -> void:
	var v := get_viewport_rect().size
	if menu:
		return
	if berpanel():
		var ditekan := ""
		for k in _touch:
			ditekan = _touch[k].id
		dagang.gambar(self, v, tab, ditekan, _pesan if _pesan_t > 0.0 else "", _buruk)
		return
	if info == "":
		draw_texture_rect(_logo, Rect2(16, 12, 214, 214.0 * _logo.get_height() / _logo.get_width()), false)
		if atur.d.tampil_fps:
			gaya.tengah(self, Rect2(v.x * 0.5 - 90, 8, 180, 20), "%d FPS  %dp" % [fps, res], 13, Color(0.9, 1.0, 0.9, 0.9), false)
		_joystick(v)
		gaya.chip_koin(self, Vector2(v.x - 286 - 24 - (gaya.lebar(str(profil.koin), 20) + 56), 19), profil.koin)
		if dialog:
			var r := rect_dialog()
			gaya.kotak(self, r, Color(0.045, 0.085, 0.2, 0.95), Color(0.45, 0.75, 1.0), 24, 3, 14)
			var ada: bool = lobi.ada_simpanan
			gaya.tengah(self, Rect2(r.position + Vector2(10, 24), Vector2(r.size.x - 20, 40)),
				tr("Lanjutkan perjalanan?" if ada else "Mulai perjalanan?"), 30, Gaya.KUNING)
			gaya.tengah(self, Rect2(r.position + Vector2(10, 82), Vector2(r.size.x - 20, 26)),
				tr("Kereta menunggu di tempat terakhir kamu berhenti." if ada else "Kereta sudah menunggu di stasiun."), 17, Color.white, false)
		var semua := susun()
		for i in semua.size():
			var b: Dictionary = semua[i]
			var k := -1
			for n in BAR.size():
				if BAR[n][0] == b.id and b.rect == _rect_bar(n):
					k = n
			if k >= 0:
				_bar(b, k)
			else:
				_gambar_tombol(b)
	else:
		draw_rect(Rect2(Vector2.ZERO, v), Color(0.0, 0.01, 0.04, 0.6))
		var r := rect_info()
		gaya.kotak(self, r, Color(0.045, 0.085, 0.2, 0.97), Color(0.45, 0.65, 1.0), 26, 4, 14)
		gaya.tengah(self, Rect2(r.position + Vector2(0, 20), Vector2(r.size.x, 40)), tr(ISI[info][0]), 34, Gaya.KUNING)
		var tengah := r.position + Vector2(r.size.x * 0.5, 160)
		draw_texture_rect(ikon_gedung(info), Rect2(tengah - Vector2(90, 90), Vector2(180, 180)), false)
		gaya.tengah(self, Rect2(r.position + Vector2(20, 262), Vector2(r.size.x - 40, 28)), tr(ISI[info][1]), 19, Color.white, false)
		gaya.tengah(self, Rect2(r.position + Vector2(20, 304), Vector2(r.size.x - 40, 28)), tr("Segera hadir di pembaruan berikutnya."), 18, Gaya.REDUP)
		for b in susun():
			_gambar_tombol(b)
	if _pesan_t > 0.0:
		var w: float = gaya.lebar(_pesan, 19) + 44
		var r := Rect2(floor((v.x - w) * 0.5), 80, w, 44)
		gaya.kotak(self, r, Color(0.04, 0.2, 0.42, 0.94), Color(1, 1, 1, 0.45), 14, 2)
		gaya.tengah(self, r, _pesan, 19)
