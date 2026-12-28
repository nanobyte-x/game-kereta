extends Reference
# Gaya tampilan bersama untuk HUD dan menu: huruf, panel bersudut bulat, dan ikon.

const BIRU := Color(0.24, 0.62, 1.0)
const NAVY := Color(0.045, 0.085, 0.16, 0.88)
const NAVY_TOMBOL := Color(0.085, 0.14, 0.24, 0.94)
const TEPI := Color(0.36, 0.62, 0.95, 0.75)
const REDUP := Color(0.66, 0.76, 0.9)
const KUNING := Color(1.0, 0.82, 0.25)

# urutan harus sama dengan NAMA di tools/ui/buat_ikon.py (+ "berdiri" di akhir)
const IKON := [
	"aki", "mesin", "pintu", "parkir", "darurat", "lampu", "klakson", "pasir",
	"waspada", "kabin", "kamera", "menu", "otomatis", "stop", "penumpang", "rem",
	"petir", "gerbong", "monitor", "gamepad", "grafik", "speaker", "globe", "info",
	"fps", "orang", "lonceng", "matahari", "sinyal", "chat", "gear", "silang",
	"kiri", "kanan", "segitiga", "speedo", "centang", "getar", "jam", "tanya",
	"berdiri",
]

var atlas: Texture
var _font := {}
var _kotak := {}

func _init() -> void:
	atlas = load("res://assets/ui/ikon.png")

func huruf(ukuran: int, tebal := true) -> DynamicFont:
	var k := ukuran * 2 + int(tebal)
	if not _font.has(k):
		var d := DynamicFont.new()
		d.font_data = load("res://assets/font/Inter-Bold.otf" if tebal else "res://assets/font/Inter-SemiBold.otf")
		d.size = ukuran
		d.use_filter = true
		_font[k] = d
	return _font[k]

func lebar(t: String, ukuran: int, tebal := true) -> float:
	return huruf(ukuran, tebal).get_string_size(t).x

# teks dengan titik kiri pada garis dasar
func teks(c: CanvasItem, p: Vector2, t: String, ukuran: int, warna := Color.white, tebal := true) -> void:
	c.draw_string(huruf(ukuran, tebal), p, t, warna)

# teks di tengah kotak; dikecilkan bila tidak muat
func tengah(c: CanvasItem, r: Rect2, t: String, ukuran: int, warna := Color.white, tebal := true) -> void:
	while ukuran > 9 and lebar(t, ukuran, tebal) > r.size.x - 6:
		ukuran -= 1
	var w := lebar(t, ukuran, tebal)
	teks(c, Vector2(r.position.x + (r.size.x - w) * 0.5, r.position.y + r.size.y * 0.5 + ukuran * 0.36).floor(), t, ukuran, warna, tebal)

func ikon(c: CanvasItem, nama: String, pusat: Vector2, ukuran: float, warna := Color.white) -> void:
	var i := IKON.find(nama)
	if i < 0:
		return
	var src := Rect2((i % 8) * 96, (i / 8) * 96, 96, 96)
	c.draw_texture_rect_region(atlas, Rect2(pusat - Vector2(ukuran, ukuran) * 0.5, Vector2(ukuran, ukuran)), src, warna)

func kotak(c: CanvasItem, r: Rect2, isi: Color, tepi := Color(0, 0, 0, 0), radius := 12, tebal := 2, pendar := 0) -> void:
	var k := "%s%s%d,%d,%d" % [isi.to_html(), tepi.to_html(), radius, tebal, pendar]
	if not _kotak.has(k):
		var s := StyleBoxFlat.new()
		s.bg_color = isi
		s.border_color = tepi
		s.set_border_width_all(tebal if tepi.a > 0.0 else 0)
		s.set_corner_radius_all(radius)
		s.corner_detail = 6
		s.anti_aliasing = true
		if pendar > 0:
			s.shadow_color = Color(tepi.r, tepi.g, tepi.b, 0.35)
			s.shadow_size = pendar
		_kotak[k] = s
	_kotak[k].draw(c.get_canvas_item(), r)

func panel(c: CanvasItem, r: Rect2, radius := 16) -> void:
	kotak(c, r, NAVY, TEPI, radius, 2, 6)

func bulat(c: CanvasItem, pusat: Vector2, r: float, isi: Color, tepi: Color) -> void:
	kotak(c, Rect2(pusat - Vector2(r, r), Vector2(r, r) * 2.0), isi, tepi, int(r), 3, 7)
