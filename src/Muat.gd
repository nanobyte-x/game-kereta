extends CanvasLayer
# Layar loading: stasiun malam berkabut, lokomotif hologram yang "dirakit", tips,
# dan bilah kemajuan emas.

const Gaya := preload("res://src/Gaya.gd")
const EMAS := Color(1.0, 0.76, 0.24)
const LAMA_TIPS := 4.5

const TIPS := [
	"Tekan OTOMATIS di kabin, kereta jalan sendiri sampai stasiun berikutnya.",
	"STOP mematikan kereta dan berhenti mulus dalam 10 detik.",
	"Tahan tombol tangan 1,5 detik untuk mengangkat barang.",
	"Arahkan tanda + tepat ke barang sebelum mengangkatnya.",
	"Saat memegang barang, putar dengan KIRI, KANAN, atau ATAS sebelum ditaruh.",
	"Barang tidak bisa saling menembus. Tombol TARUH hijau berarti tempatnya pas.",
	"Makanan dan minuman bisa langsung dipakai selagi dipegang.",
	"Dekati ranjang di gerbong tempat tinggal untuk tidur sampai pagi.",
	"Pintu samping hanya bisa dibuka saat kereta berhenti.",
	"Turun di stasiun dan cari perbekalan di minimarket.",
	"Jangan terlalu jauh dari kereta. Badai di luar terlalu dingin.",
	"Tekan KAMERA untuk berganti orang pertama dan orang ketiga.",
	"Cubit layar dengan dua jari untuk memperbesar atau memperkecil pandangan.",
	"Geser joystick jauh keluar lingkaran untuk berlari.",
	"Di kursi masinis, satu sentuhan GAS sudah cukup untuk mulai jalan.",
	"Saat kereta diam, tunggu pipa rem mencapai 5.0 bar sebelum berangkat.",
	"REM DARURAT menghentikan kereta secepatnya. Tunggu berhenti sebelum melepasnya.",
	"Alarm masinis berbunyi? Tekan WASPADA, atau kereta akan mengerem sendiri.",
	"Roda selip saat menanjak? Tahan PASIR supaya roda mencengkeram rel.",
	"Nyalakan LAMPU JAUH saat malam supaya rel terlihat jelas.",
	"Perhatikan batas kecepatan. Tikungan dan stasiun dilewati pelan-pelan.",
	"Klakson terdengar paling keras dari depan lokomotif.",
	"Jarum di meja masinis bergerak mengikuti mesin dan rem.",
	"Cermin di gerbong tempat tinggal memantulkan karaktermu.",
	"Sehari di dunia ini: pagi, siang, sore, lalu malam.",
	"Saat gelap, nyalakan lampu KABIN dari panel masinis.",
	"Permainan tersimpan otomatis, termasuk letak barang-barangmu.",
	"Terasa berat? Pilih kualitas Ringan di Pengaturan.",
	"Resolusi otomatis menjaga gerakan tetap mulus saat FPS turun.",
	"Bahasa game bisa diganti di Pengaturan, tab Bahasa.",
	"Di Lobby, injak kotak cahaya untuk memulai perjalanan.",
	"Tombol LOMPAT bisa dipakai untuk naik ke bangku dan pot bunga.",
	"Dekati bangku di Lobby lalu tekan DUDUK untuk bersantai.",
	"Naik tangga di belakang Lobby untuk melihat patung lokomotif emas.",
]

var gaya
var _kanvas: Control
var _latar: TextureRect
var _holo: TextureRect
var _vp: Viewport
var _putar: Spatial
var _mat: ShaderMaterial
var _logo: Texture
var _nilai := 0.0                   # kemajuan sebenarnya
var _tampil := 0.0                  # yang digambar (mengejar dengan mulus)
var _t := 0.0
var _tips := 0
var _tips_t := 0.0
var _pudar := 1.0
var _tutup := false

func _init() -> void:
	layer = 10

func _ready() -> void:
	gaya = Gaya.new()
	_logo = load("res://assets/ui/logo.png")
	_latar = TextureRect.new()
	_latar.texture = load("res://assets/ui/muat.jpg")
	_latar.expand = true
	_latar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_latar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_latar)
	_hologram()
	_kanvas = Control.new()
	_kanvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kanvas.connect("draw", self, "_gambar")
	add_child(_kanvas)
	_tips = randi() % TIPS.size()
	visible = false
	set_process(false)

# lokomotif biru tembus pandang di viewport sendiri, ditambahkan ke latar (blend add)
func _hologram() -> void:
	_vp = Viewport.new()
	_vp.size = Vector2(720, 420)
	_vp.own_world = true
	_vp.usage = Viewport.USAGE_3D
	_vp.render_target_v_flip = true
	_vp.render_target_update_mode = Viewport.UPDATE_DISABLED
	_vp.gui_disable_input = true
	_vp.shadow_atlas_size = 0
	add_child(_vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)

	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform float batas = 0.0;
uniform float y0 = 0.0;
uniform float y1 = 4.0;
varying vec3 w;
varying vec3 nw;
void vertex() {
	w = (WORLD_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nw = normalize((WORLD_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float h = (w.y - y0) / (y1 - y0);
	float rangka = 1.0 - smoothstep(0.0, 0.6, abs(dot(NORMAL, VIEW)));
	float terang = max(dot(nw, vec3(0.35, 0.75, 0.56)), 0.0);
	float garis = step(0.86, fract(w.y * 6.0 - TIME * 0.7));
	if (h > batas) {
		ALBEDO = vec3(0.05, 0.2, 0.55) * (0.1 + terang * 0.16 + rangka * 0.3);
	} else {
		float potong = smoothstep(batas - 0.07, batas, h);
		ALBEDO = vec3(0.1, 0.45, 1.0) * (0.12 + terang * 0.36 + rangka * 0.3 + garis * 0.14) + vec3(0.45, 0.85, 1.0) * potong * 0.55;
	}
}"""
	_mat = ShaderMaterial.new()
	_mat.shader = s
	_putar = Spatial.new()
	_vp.add_child(_putar)
	var model: Spatial = (load("res://assets/lt/lt_lok.glb") as PackedScene).instance()
	var kotak := AABB()
	var ada := false
	var antre := [[model, Transform()]]
	while not antre.empty():
		var x: Array = antre.pop_back()
		var n: Node = x[0]
		var tr_: Transform = x[1]
		if n is Spatial:
			tr_ = tr_ * n.transform
		if n is MeshInstance:
			n.material_override = _mat
			n.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
			var a: AABB = tr_.xform(n.get_aabb())
			kotak = a if not ada else kotak.merge(a)
			ada = true
		for c in n.get_children():
			antre.append([c, tr_])
	var pusat := kotak.position + kotak.size * 0.5
	model.translation -= pusat
	_putar.add_child(model)
	var panjang: float = max(kotak.size.z, kotak.size.x)
	_mat.set_shader_param("y0", -kotak.size.y * 0.5)
	_mat.set_shader_param("y1", kotak.size.y * 0.5)
	_lantai_holo(panjang * 0.55, -kotak.size.y * 0.5 - 0.15)
	var cam := Camera.new()
	cam.fov = 34.0
	_vp.add_child(cam)
	cam.current = true
	var jauh: float = panjang * 1.62             # cukup jauh supaya alas cahaya tidak terpotong
	cam.look_at_from_position(Vector3(0, jauh * 0.3, jauh), Vector3(0, -kotak.size.y * 0.16, 0), Vector3.UP)

	_holo = TextureRect.new()
	_holo.expand = true
	_holo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := _vp.get_texture()
	tex.flags = Texture.FLAG_FILTER
	_holo.texture = tex
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_holo.material = m
	add_child(_holo)

# alas bercahaya: cincin-cincin dan jari-jari
func _lantai_holo(r: float, y: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)
	var n := 64
	for k in [1.0, 0.93, 0.68, 0.4]:
		for i in n:
			for s in [i, i + 1]:
				st.add_color(Color(0.25, 0.65, 1.0) * (1.0 if k > 0.9 else 0.55))
				st.add_vertex(Vector3(cos(TAU * s / n) * r * k, y, sin(TAU * s / n) * r * k))
	for i in 24:
		for k in [0.68, 0.93]:
			st.add_color(Color(0.2, 0.5, 0.9))
			st.add_vertex(Vector3(cos(TAU * i / 24) * r * k, y, sin(TAU * i / 24) * r * k))
	var m := SpatialMaterial.new()
	m.flags_unshaded = true
	m.vertex_color_use_as_albedo = true
	var mi := MeshInstance.new()
	mi.mesh = st.commit()
	mi.material_override = m
	_putar.add_child(mi)

# ---------------------------------------------------------------- kendali
func tampil() -> void:
	_nilai = 0.0
	_tampil = 0.0
	_pudar = 1.0
	_tutup = false
	_t = 0.0
	_tips = (_tips + 1) % TIPS.size()
	_tips_t = 0.0
	visible = true
	_vp.render_target_update_mode = Viewport.UPDATE_ALWAYS
	set_process(true)
	_susun()
	_warnai()

func maju(v: float) -> void:
	_nilai = max(_nilai, clamp(v, 0.0, 1.0))

func penuh() -> bool:
	return _tampil > 0.999

func selesai() -> void:
	_tutup = true

func _warnai() -> void:
	var c := Color(1, 1, 1, _pudar)
	_latar.modulate = c
	_holo.modulate = c
	_kanvas.modulate = c

func _susun() -> void:
	var v := _kanvas.get_viewport_rect().size
	_latar.rect_size = v
	_kanvas.rect_size = v
	var w := 760.0
	_holo.rect_size = Vector2(w, w * 420.0 / 720.0)
	_holo.rect_position = Vector2((v.x - w) * 0.5, v.y - 195.0 - _holo.rect_size.y)      # tepat di atas roda gigi

# semua sentuhan ditahan selama loading
func _input(e: InputEvent) -> void:
	if visible and (e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventKey):
		get_tree().set_input_as_handled()

func _process(dt: float) -> void:
	_t += dt
	_tampil = move_toward(_tampil, _nilai, dt * 0.8)
	_tips_t += dt
	if _tips_t > LAMA_TIPS:
		_tips_t = 0.0
		_tips = (_tips + 1) % TIPS.size()
	_putar.rotation.y = PI + 0.72 + sin(_t * 0.45) * 0.45       # moncong lokomotif menghadap kamera
	_mat.set_shader_param("batas", _tampil * 1.02)
	if _tutup:
		_pudar = max(0.0, _pudar - dt * 3.0)
		_warnai()
		if _pudar <= 0.0:
			visible = false
			_tutup = false
			_vp.render_target_update_mode = Viewport.UPDATE_DISABLED
			set_process(false)
			return
	_susun()
	_kanvas.update()

# ---------------------------------------------------------------- gambar
func _baris(t: String, ukuran: int, lebar: float) -> Array:
	var r := []
	var kini := ""
	for kata in t.split(" "):
		var coba: String = kata if kini == "" else kini + " " + kata
		if kini != "" and gaya.lebar(coba, ukuran, false) > lebar:
			r.append(kini)
			kini = kata
		else:
			kini = coba
	r.append(kini)
	return r

func _gigi(c: Vector2, r: float, sudut: float) -> void:
	var p := PoolVector2Array()
	var n := 8
	for i in n:
		for s in [[0.0, 0.78], [0.14, 1.0], [0.42, 1.0], [0.56, 0.78]]:
			var a: float = sudut + TAU * (i + s[0]) / n
			p.append(c + Vector2(cos(a), sin(a)) * r * s[1])
	_kanvas.draw_colored_polygon(p, Color(0.62, 0.86, 1.0))
	_kanvas.draw_circle(c, r * 0.34, Color(0.03, 0.08, 0.18))

func _gambar() -> void:
	var c := _kanvas
	var v := c.get_viewport_rect().size
	# gelapkan bagian bawah supaya tulisan terbaca
	var y0 := v.y - 260.0
	c.draw_polygon(PoolVector2Array([Vector2(0, y0), Vector2(v.x, y0), v, Vector2(0, v.y)]),
		PoolColorArray([Color(0.01, 0.02, 0.06, 0.0), Color(0.01, 0.02, 0.06, 0.0), Color(0.01, 0.02, 0.06, 0.94), Color(0.01, 0.02, 0.06, 0.94)]))
	c.draw_texture_rect(_logo, Rect2(34, 26, 330, 330.0 * _logo.get_height() / _logo.get_width()), false)

	# panel tips
	var lebar := 368.0
	var teks: Array = _baris(tr(TIPS[_tips]), 17, lebar - 44)
	var rp := Rect2(v.x - lebar - 30, 30, lebar, 78 + teks.size() * 27)
	gaya.kotak(c, rp, Color(0.03, 0.07, 0.16, 0.86), Color(0.36, 0.66, 1.0, 0.8), 18, 2, 8)
	var tanda := rp.position + Vector2(38, 36)
	c.draw_circle(tanda, 17, EMAS)
	gaya.tengah(c, Rect2(tanda - Vector2(17, 17), Vector2(34, 34)), "!", 25, Color(0.12, 0.07, 0.0))
	gaya.teks(c, rp.position + Vector2(66, 45), tr("Tips"), 25, EMAS)
	var alfa: float = clamp(min(_tips_t, LAMA_TIPS - _tips_t) * 3.0, 0.0, 1.0)
	for i in teks.size():
		gaya.teks(c, rp.position + Vector2(22, 88 + i * 27), teks[i], 17, Color(0.93, 0.96, 1.0, alfa), false)

	# roda gigi + keterangan
	var tengah := v.x * 0.5
	var judul: String = tr("Membuat Asset...")
	var wj: float = gaya.lebar(judul, 30)
	var x0 := tengah - (wj + 66) * 0.5
	_gigi(Vector2(x0 + 24, v.y - 178), 24, _t * 2.2)
	_gigi(Vector2(x0 + 49, v.y - 199), 12, -_t * 4.4 + 0.2)
	gaya.teks(c, Vector2(x0 + 66, v.y - 176), judul, 30)
	gaya.tengah(c, Rect2(tengah - 250, v.y - 160, 500, 26), tr("Mohon tunggu sebentar"), 17, Color(0.76, 0.85, 1.0), false)

	# bilah kemajuan emas
	var lb: float = min(700.0, v.x - 380)
	var rb := Rect2(floor(tengah - lb * 0.5 - 30), v.y - 116, lb, 24)
	gaya.kotak(c, rb.grow(3), Color(0.03, 0.06, 0.13, 0.95), Color(0.72, 0.55, 0.2), 15, 2)
	if _tampil > 0.005:
		var isi := Rect2(rb.position, Vector2(max(22.0, rb.size.x * _tampil), rb.size.y))
		gaya.kotak(c, isi, Color(0.95, 0.66, 0.1), Color(1.0, 0.86, 0.45), 12, 2, 10)
		c.draw_rect(Rect2(isi.position + Vector2(9, 4), Vector2(isi.size.x - 18, 6)), Color(1.0, 0.95, 0.7, 0.6))
		var kilau := fmod(_t * 260.0, isi.size.x + 80.0) - 40.0
		if kilau > 10 and kilau < isi.size.x - 36:
			c.draw_polygon(PoolVector2Array([isi.position + Vector2(kilau + 10, 2), isi.position + Vector2(kilau + 26, 2),
				isi.position + Vector2(kilau + 16, 22), isi.position + Vector2(kilau, 22)]), PoolColorArray([Color(1, 1, 0.92, 0.55)]))
	gaya.teks(c, Vector2(rb.end.x + 20, v.y - 96), "%d%%" % int(round(_tampil * 100.0)), 26, EMAS)

	# siluet kereta kecil, kalimat, dan garis-garis miring
	for i in 3:
		var x = 36.0 + i * 46
		gaya.kotak(c, Rect2(x, v.y - 54, 42, 20), Color(0.9, 0.93, 1.0), Color(0, 0, 0, 0), 5 if i < 2 else 9)
		for k in 3:
			c.draw_rect(Rect2(x + 6 + k * 11, v.y - 50, 7, 7), Color(0.04, 0.08, 0.18))
		for k in [9.0, 33.0]:
			c.draw_circle(Vector2(x + k, v.y - 31), 5, Color(0.9, 0.93, 1.0))
	c.draw_line(Vector2(30, v.y - 24), Vector2(184, v.y - 24), Color(0.9, 0.93, 1.0, 0.7), 2.0)
	gaya.tengah(c, Rect2(200, v.y - 56, v.x - 400, 30), tr("Nyalakan mesin, terjang badai, dan teruskan perjalanan..."), 18, Color(0.82, 0.88, 1.0), false)
	for i in 5:
		var x2 = v.x - 160 + i * 30
		c.draw_colored_polygon(PoolVector2Array([Vector2(x2 + 16, v.y - 52), Vector2(x2 + 32, v.y - 52),
			Vector2(x2 + 8, v.y - 26), Vector2(x2 - 8, v.y - 26)]), Color(1.0, 0.76, 0.24, 1.0 - i * 0.17))
