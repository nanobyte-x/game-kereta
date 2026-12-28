extends Node
# Dunia 3D digambar di viewport dengan resolusi sendiri lalu diperbesar ke layar.
# HUD tetap di resolusi asli. Bila FPS turun, resolusi 3D ikut turun otomatis.

const SISI := [540.0, 720.0, 900.0]     # sisi pendek (piksel): RINGAN, SEDANG, TINGGI
const SKALA_MIN := 0.65
const SISI_MIN := 400.0

var vp: Viewport
var gambar: TextureRect
var sisi := 720.0
var skala := 1.0
var otomatis := true       # turunkan resolusi bila FPS rendah
var _batas := 1.0           # tidak naik lagi melewati ini setelah pernah tersendat
var _t := -3.0              # jeda awal: pemuatan jangan dihitung
var _lancar := 0
var _baru_naik := false

func _init() -> void:
	vp = Viewport.new()
	vp.size = Vector2(1280, 720)
	vp.usage = Viewport.USAGE_3D
	vp.render_target_v_flip = true
	vp.render_target_update_mode = Viewport.UPDATE_ALWAYS
	vp.gui_disable_input = true
	vp.shadow_atlas_size = 0
	add_child(vp)
	var lapis := CanvasLayer.new()
	lapis.layer = -1
	add_child(lapis)
	gambar = TextureRect.new()
	gambar.expand = true
	gambar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lapis.add_child(gambar)

func _ready() -> void:
	var tex := vp.get_texture()
	tex.flags = Texture.FLAG_FILTER
	gambar.texture = tex
	get_viewport().connect("size_changed", self, "ukur")
	ukur()

func atur(tingkat: int) -> void:
	sisi = SISI[tingkat]
	skala = 1.0
	_batas = 1.0
	_t = -2.0
	_lancar = 0
	ukur()

func ukur() -> void:
	var layar := OS.window_size
	var pendek: float = min(layar.x, layar.y)
	if pendek >= 1.0:
		var k: float = min(pendek, max(SISI_MIN, sisi * skala)) / pendek
		var baru := (layar * k).floor()
		if baru != vp.size:
			vp.size = baru
	if is_inside_tree():
		gambar.rect_size = get_viewport().get_visible_rect().size

# posisi di viewport 3D -> koordinat HUD
func ke_hud(p: Vector2) -> Vector2:
	return p * gambar.rect_size / vp.size

func pantau(dt: float, fps: float) -> void:
	if not otomatis:
		return
	_t += dt
	if _t < 2.0:
		return
	_t = 0.0
	if fps < 30.0 and skala > SKALA_MIN + 0.01:
		if _baru_naik:
			_batas = skala - 0.1
		skala = max(SKALA_MIN, skala - 0.1)
		_lancar = 0
		_baru_naik = false
		ukur()
	elif fps > 52.0 and skala < _batas - 0.01:
		_lancar += 1
		if _lancar >= 3:
			_lancar = 0
			skala = min(_batas, skala + 0.1)
			_baru_naik = true
			ukur()
	else:
		_lancar = 0
