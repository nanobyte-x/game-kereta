extends Reference
# Gaya tampilan bersama untuk HUD dan menu: huruf, panel bersudut bulat, dan ikon.

const Dagang := preload("res://src/Dagang.gd")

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
var atlas_barang: Texture
var _font := {}
var _kotak := {}

func _init() -> void:
	atlas = load("res://assets/ui/ikon.png")
	atlas_barang = load("res://assets/ui/barang.png")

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

# keping koin emas
func koin(c: CanvasItem, pusat: Vector2, r: float) -> void:
	c.draw_circle(pusat, r, Color(0.72, 0.46, 0.05))
	c.draw_circle(pusat, r * 0.84, Color(1.0, 0.8, 0.2))
	c.draw_arc(pusat, r * 0.55, 0, TAU, 24, Color(0.8, 0.55, 0.08), max(1.5, r * 0.14), true)

# jumlah koin dalam bingkai kecil; pojok = kiri atas
func chip_koin(c: CanvasItem, pojok: Vector2, jumlah: int, tinggi := 40.0) -> Rect2:
	var t := str(jumlah)
	var r := Rect2(pojok, Vector2(lebar(t, 20) + 56, tinggi))
	panel(c, r, int(tinggi * 0.45))
	koin(c, pojok + Vector2(23, tinggi * 0.5), 12)
	teks(c, pojok + Vector2(42, tinggi * 0.5 + 7).floor(), t, 20, KUNING)
	return r

# gambar barang / perlengkapan (petak 128 px, 8 per baris)
func barang(c: CanvasItem, id: String, pusat: Vector2, ukuran: float, warna := Color.white) -> void:
	var i := Dagang.IKON.find(id)
	if i < 0:
		return
	var src := Rect2((i % 8) * 128, (i / 8) * 128, 128, 128)
	c.draw_texture_rect_region(atlas_barang, Rect2(pusat - Vector2(ukuran, ukuran) * 0.5, Vector2(ukuran, ukuran)), src, warna)

# ransel (ikon Inventaris / TAS), digambar dalam ukuran 54 x 63
func tas(c: CanvasItem, pusat: Vector2) -> void:
	kotak(c, Rect2(pusat + Vector2(-13, -33), Vector2(26, 18)), Color(0, 0, 0, 0), Color(0.62, 0.36, 0.14), 9, 5)
	kotak(c, Rect2(pusat + Vector2(-27, -24), Vector2(54, 54)), Color(0.93, 0.56, 0.18), Color(0.62, 0.36, 0.14), 17, 3)
	kotak(c, Rect2(pusat + Vector2(-18, 3), Vector2(36, 21)), Color(0.2, 0.5, 0.85), Color(0.1, 0.28, 0.55), 7, 2)
	kotak(c, Rect2(pusat + Vector2(-4, -2), Vector2(8, 11)), Color(1.0, 0.85, 0.35), Color(0, 0, 0, 0), 3)
