extends Node
# Lobby: tempat pemain muncul pertama kali. Alun-alun tertutup bangunan; permainan baru
# dimulai setelah menginjak kotak cahaya lalu memilih MULAI.

signal mulai()

const Aset := preload("res://src/Aset.gd")
const Karakter := preload("res://src/Karakter.gd")
const Layar3D := preload("res://src/Layar3D.gd")
const Langit := preload("res://src/Langit.gd")
const Gaya := preload("res://src/Gaya.gd")
const Bahasa := preload("res://src/Bahasa.gd")
const LobiHud := preload("res://src/LobiHud.gd")
const Menu := preload("res://src/Menu.gd")
const Profil := preload("res://src/Profil.gd")
const Dagang := preload("res://src/Dagang.gd")

const R := 0.28                      # jari-jari badan
const NAIK := 0.42                   # anak tangga setinggi ini bisa langsung dilangkahi
const LOMPAT := 4.2                  # m/detik
const GRAVITASI := 12.0
const MATA := 1.55
const AWAL := Vector3(0, 0, 5.8)     # titik muncul, menghadap stasiun (-z); kamera di depan teras
const PORTAL := 1.5                  # setengah sisi kotak cahaya (di titik asal)

# gedung: posisi ikon, arah hadap ikon (derajat), titik sentuh, radius
const GEDUNG := {
	"toko": {"nama": "Toko", "ikon": Vector3(-11.15, 4.45, -4.2), "hadap": 90.0, "titik": Vector3(-9.9, 0, -4.2), "r": 1.8},
	"kelas": {"nama": "Kelas", "ikon": Vector3(11.2, 5.0, -5.2), "hadap": -90.0, "titik": Vector3(10.7, 0.6, -5.2), "r": 1.9},
	"misi": {"nama": "Misi", "ikon": Vector3(11.45, 4.35, 4.2), "hadap": -90.0, "titik": Vector3(10.4, 0, 4.2), "r": 1.9},
	"pencapaian": {"nama": "Pencapaian", "ikon": Vector3(-11.0, 5.0, 4.2), "hadap": 90.0, "titik": Vector3(-10.4, 0.36, 4.2), "r": 1.9},
}

var atur
var sfx
var ada_simpanan := false

var aset
var layar3d
var cam: Camera
var karakter
var langit
var hud
var profil                           # koin & inventaris (Profil.gd)
var menu
var kotak := []                      # [x0, x1, z0, z1, puncak]
var kursi := []                      # [x, tinggi dudukan, z, yaw]
var pos := AWAL
var vy := 0.0
var di_lantai := true
var yaw := 0.0
var pitch := -0.1
var tp := true
var jarak_kamera := 4.4
var duduk := -1                      # indeks kursi yang dipakai
var _hadap := PI
var _gerak := 0.0
var _langkah := 0.0
var _t := 0.0
var _hud_t := 0.0
var _di_portal := false
var _batal := false                  # "Batal" ditekan: tunggu keluar dari kotak dulu
var _dipilih := false
var _label := {}                     # id gedung -> {label, ikon}
var _label_mulai: Label3D
var _sub_mulai: Label3D
var _mat_portal: ShaderMaterial
var _sinar := []
var _nyala := 0.0

func _ready() -> void:
	aset = Aset.new()
	profil = Profil.new()
	profil.muat()
	var d: Dictionary = aset.json("lobi")
	kotak = d.kotak
	kursi = d.duduk
	layar3d = Layar3D.new()
	add_child(layar3d)
	_dunia()
	_portal()
	_penanda()
	karakter = Karakter.new()
	layar3d.vp.add_child(karakter)
	karakter.setup(aset, aset.LAPIS_PEMAIN)

	var layer := CanvasLayer.new()
	add_child(layer)
	hud = LobiHud.new()
	hud.lobi = self
	hud.atur = atur
	hud.profil = profil
	layer.add_child(hud)
	hud.dagang.benda_info = aset.benda_info
	menu = Menu.new()
	menu.hud = hud
	menu.atur = atur
	menu.gaya = hud.gaya
	menu.di_lobi = true
	layer.add_child(menu)
	menu.connect("ubah", self, "_on_ubah")
	menu.connect("aksi", self, "_on_aksi")
	menu.connect("tutup", self, "tutup_menu")
	hud.connect("tekan", self, "_on_tekan")
	hud.connect("look", self, "_on_look")
	hud.connect("zoom", self, "_on_zoom")
	terapkan()
	_kamera()

# ---------------------------------------------------------------- dunia
func _bake(nama: String) -> void:
	var root: Spatial = aset.model(nama)
	for n in aset.semua(root):
		if n is MeshInstance:
			n.material_override = aset.mat_bake(nama)
			n.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	layar3d.vp.add_child(root)

func _dunia() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.72, 0.8, 0.95)
	env.ambient_light_color = Color(0.82, 0.84, 0.96)     # hanya menerangi karakter
	env.ambient_light_energy = 0.75
	env.ambient_light_sky_contribution = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	layar3d.vp.add_child(we)
	var sun := DirectionalLight.new()
	sun.rotation_degrees = Vector3(-42, -22, 0)
	sun.light_color = Color(1.0, 0.9, 0.76)
	sun.light_energy = 0.75
	layar3d.vp.add_child(sun)
	langit = Langit.new()
	layar3d.vp.add_child(langit)
	langit.warna(Color(0.2, 0.42, 0.84), Color(0.72, 0.82, 0.98))
	langit.surya(Vector3(-0.45, 0.62, 0.65), Color(1.0, 0.9, 0.7), 0.0)
	for n in ["lobi_lantai", "lobi_gedung", "lobi"]:
		_bake(n)
	_air()
	_pegunungan()
	_awan()
	cam = Camera.new()
	cam.near = 0.1
	cam.far = 500.0
	layar3d.vp.add_child(cam)
	cam.current = true

func _shader(kode: String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = kode
	var m := ShaderMaterial.new()
	m.shader = s
	return m

# air kolam patung: riak sederhana yang bergerak
func _air() -> void:
	var root: Spatial = aset.model("lobi_air")
	var m := _shader("""shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 w;
void vertex() { w = VERTEX; }
void fragment() {
	float a = sin(w.x * 5.0 + TIME * 1.7) * sin(w.z * 4.3 - TIME * 1.3);
	float b = sin((w.x + w.z) * 9.0 - TIME * 2.6);
	vec3 c = mix(vec3(0.1, 0.36, 0.62), vec3(0.3, 0.68, 0.9), 0.5 + 0.5 * a);
	ALBEDO = c + vec3(0.25) * smoothstep(0.85, 1.0, b * a + 0.35);
}""")
	for n in aset.semua(root):
		if n is MeshInstance:
			n.material_override = m
			n.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	layar3d.vp.add_child(root)

func _tanpa_cahaya(st: SurfaceTool, mat: SpatialMaterial) -> void:
	var mi := MeshInstance.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	layar3d.vp.add_child(mi)

func _mat_warna(transparan := false) -> SpatialMaterial:
	var m := SpatialMaterial.new()
	m.flags_unshaded = true
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.params_cull_mode = SpatialMaterial.CULL_DISABLED
	m.flags_transparent = transparan
	return m

# dua lapis pegunungan di kejauhan, mengelilingi lobby
func _pegunungan() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lapis := [[150.0, 34.0, Color(0.55, 0.64, 0.86), Color(0.68, 0.76, 0.95), 56],
		[105.0, 19.0, Color(0.33, 0.42, 0.62), Color(0.6, 0.7, 0.9), 64]]
	for l in lapis:
		var r: float = l[0]
		var n: int = l[4]
		var tinggi := []
		for i in n:
			var puncak = 1.0 if i % 2 == 0 else 0.45
			tinggi.append(l[1] * puncak * rng.randf_range(0.6, 1.25))
		for i in n:
			var j = (i + 1) % n
			var a0 = TAU * i / n
			var a1 = TAU * (i + 1) / n
			var p0 := Vector3(sin(a0) * r, -4.0, cos(a0) * r)
			var p1 := Vector3(sin(a1) * r, -4.0, cos(a1) * r)
			var q0 := p0 + Vector3(0, tinggi[i] + 4.0, 0)
			var q1 := p1 + Vector3(0, tinggi[j] + 4.0, 0)
			var terang: Color = l[2].lightened(0.1 if i % 2 == 0 else 0.0)
			var salju0: Color = Color(0.9, 0.93, 1.0) if tinggi[i] > l[1] * 0.85 else terang
			var salju1: Color = Color(0.9, 0.93, 1.0) if tinggi[j] > l[1] * 0.85 else terang
			for v in [[p0, l[3]], [p1, l[3]], [q1, salju1], [p0, l[3]], [q1, salju1], [q0, salju0]]:
				st.add_color(v[1])
				st.add_vertex(v[0])
	_tanpa_cahaya(st, _mat_warna())

# awan: gumpalan lembut bertepi transparan
func _awan() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var a = TAU * i / 9.0 + rng.randf_range(-0.2, 0.2)
		var pusat := Vector3(sin(a), 0, cos(a)) * 130.0 + Vector3(0, rng.randf_range(42.0, 70.0), 0)
		var kanan := Vector3(cos(a), 0, -sin(a))
		for k in 5:
			var c = pusat + kanan * (k - 2) * rng.randf_range(4.5, 6.5) + Vector3(0, rng.randf_range(-1.0, 2.5) * (2.0 - abs(k - 2)), 0)
			var rx := rng.randf_range(6.0, 9.0)
			var ry := rng.randf_range(3.0, 4.5)
			for s in 12:
				var b0 = TAU * s / 12.0
				var b1 = TAU * (s + 1) / 12.0
				st.add_color(Color(1, 1, 1, 0.62))
				st.add_vertex(c)
				st.add_color(Color(1, 1, 1, 0.0))
				st.add_vertex(c + kanan * cos(b0) * rx + Vector3(0, sin(b0) * ry, 0))
				st.add_color(Color(1, 1, 1, 0.0))
				st.add_vertex(c + kanan * cos(b1) * rx + Vector3(0, sin(b1) * ry, 0))
	_tanpa_cahaya(st, _mat_warna(true))

# kotak cahaya di tanah: diinjak untuk memulai
func _portal() -> void:
	_mat_portal = _shader("""shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
uniform float nyala = 0.0;
void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float m = max(p.x, p.y);
	float tepi = smoothstep(0.8, 0.88, m) * (1.0 - smoothstep(0.94, 1.0, m));
	float garis = smoothstep(0.9, 1.0, sin((m - TIME * 0.22) * 26.0)) * step(m, 0.8);
	float isi = (0.16 + 0.1 * sin(TIME * 2.2)) * (1.0 - smoothstep(0.85, 1.0, m));
	float a = tepi * 1.1 + garis * 0.28 + isi;
	ALBEDO = mix(vec3(0.16, 0.52, 1.0), vec3(0.55, 0.85, 1.0), nyala) * a * (1.0 + nyala * 0.75);
}""")
	var q := QuadMesh.new()
	q.size = Vector2(PORTAL, PORTAL) * 2.0
	var mi := MeshInstance.new()
	mi.mesh = q
	mi.material_override = _mat_portal
	mi.rotation_degrees.x = -90
	mi.translation = Vector3(0, 0.02, 0)
	mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	layar3d.vp.add_child(mi)
	# tirai cahaya tipis di keempat sisi
	var tirai := _shader("""shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
uniform float nyala = 0.0;
void fragment() {
	float t = UV.y;
	float jalur = 0.75 + 0.25 * sin(UV.x * 40.0 + sin(TIME * 1.3 + UV.x * 7.0) * 3.0);
	ALBEDO = vec3(0.2, 0.55, 1.0) * t * t * jalur * (0.3 + nyala * 0.35);
}""")
	for i in 4:
		var t := QuadMesh.new()
		t.size = Vector2(PORTAL * 2.0, 1.25)
		var s := MeshInstance.new()
		s.mesh = t
		s.material_override = tirai
		s.rotation.y = i * PI * 0.5
		s.translation = Vector3(sin(i * PI * 0.5), 0, cos(i * PI * 0.5)) * PORTAL + Vector3(0, 0.63, 0)
		s.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		layar3d.vp.add_child(s)
	_sinar = [_mat_portal, tirai]

func _huruf(ukuran: int, tepi: int) -> DynamicFont:
	var d := DynamicFont.new()
	d.font_data = load("res://assets/font/Inter-Bold.otf")
	d.size = ukuran
	d.outline_size = tepi
	d.outline_color = Color(0, 0, 0)
	d.use_filter = true
	return d

func _label3d(huruf: DynamicFont, ukuran: float, posisi: Vector3) -> Label3D:
	var l := Label3D.new()
	l.font = huruf
	l.pixel_size = ukuran
	l.translation = posisi
	layar3d.vp.add_child(l)
	return l

# tulisan "Toko", "Misi", dst. (putih bertepi hitam) beserta ikonnya, dan papan nama stasiun
func _penanda() -> void:
	var huruf := _huruf(64, 6)
	for id in GEDUNG:
		var g: Dictionary = GEDUNG[id]
		var ikon := Sprite3D.new()
		ikon.translation = g.ikon
		ikon.rotation_degrees.y = g.hadap
		ikon.pixel_size = 2.1 / 512.0
		ikon.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		layar3d.vp.add_child(ikon)
		var l := _label3d(huruf, 0.0085, g.ikon + Vector3(0, 1.45, 0))
		_label[id] = {"label": l, "ikon": ikon}
	_label_mulai = _label3d(_huruf(72, 7), 0.0075, Vector3(0, 3.0, 0))
	_sub_mulai = _label3d(_huruf(40, 5), 0.006, Vector3(0, 2.45, 0))
	var logo := Sprite3D.new()
	logo.texture = load("res://assets/ui/logo.png")
	logo.pixel_size = 5.1 / 640.0
	logo.translation = Vector3(0, 9.05, -12.66)
	layar3d.vp.add_child(logo)

# teks & ikon mengikuti bahasa
func terapkan() -> void:
	for id in GEDUNG:
		_label[id].label.text = tr(GEDUNG[id].nama)
		_label[id].ikon.texture = load("res://assets/ui/gedung/%s_%s.png" % [id, atur.d.bahasa])
	_label_mulai.text = tr("MULAI MAIN")
	_sub_mulai.text = tr("Injak kotak cahaya")
	karakter.label_nama.text = tr("Penyintas")
	layar3d.otomatis = atur.d.res_otomatis
	layar3d.atur(atur.d.gfx)
	sfx.volume(atur.d.vol_utama, atur.d.vol_musik, atur.d.vol_efek, atur.d.vol_lingkungan)

# ---------------------------------------------------------------- tabrakan
# permukaan tertinggi di bawah titik p yang bisa dipijak dari ketinggian kaki
func tanah(p: Vector2, kaki: float) -> float:
	var t := 0.0
	for k in kotak:
		if k[4] <= kaki + NAIK and k[4] > t and p.x > k[0] - 0.06 and p.x < k[1] + 0.06 and p.y > k[2] - 0.06 and p.y < k[3] + 0.06:
			t = k[4]
	return t

func _dorong(p: Vector2, kaki: float) -> Vector2:
	for k in kotak:
		if k[4] <= kaki + NAIK:
			continue
		var c := Vector2(clamp(p.x, k[0], k[1]), clamp(p.y, k[2], k[3]))
		var s := p - c
		var j := s.length()
		if j >= R:
			continue
		if j > 0.0001:
			p = c + s / j * R
		else:                                   # titik di dalam kotak: keluar lewat sisi terdekat
			var d := [p.x - k[0], k[1] - p.x, p.y - k[2], k[3] - p.y]
			var i := 0
			for n in 4:
				if d[n] < d[i]:
					i = n
			if i == 0: p.x = k[0] - R
			elif i == 1: p.x = k[1] + R
			elif i == 2: p.y = k[2] - R
			else: p.y = k[3] + R
	return p

# ---------------------------------------------------------------- gerak
func maju() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))

func gerak(joy: Vector2, lari: bool, dt: float) -> void:
	_gerak = 0.0
	if duduk >= 0:
		return
	var kuat: float = min(1.0, joy.length())
	var arah := Vector3.ZERO
	if kuat > 0.08:
		var f := maju()
		var r := Vector3(-f.z, 0, f.x)
		arah = (r * joy.x - f * joy.y).normalized()
		_gerak = (4.3 if lari else 1.5) * kuat
	var d := arah * _gerak * dt
	var p := Vector2(pos.x, pos.z)
	for langkah_ke in 2:
		p += Vector2(d.x, d.z) * 0.5
		for ulang in 2:
			p = _dorong(p, pos.y)
	p.x = clamp(p.x, -13.2, 13.2)
	p.y = clamp(p.y, -13.0, 14.7)
	pos.x = p.x
	pos.z = p.y
	# jatuh, lompat, dan naik anak tangga
	var lt := tanah(p, pos.y)
	if di_lantai and lt >= pos.y - 0.45:
		pos.y = move_toward(pos.y, lt, 4.0 * dt)
		vy = 0.0
	else:
		vy -= GRAVITASI * dt
		pos.y += vy * dt
		di_lantai = false
		if pos.y <= lt and vy <= 0.0:
			pos.y = lt
			vy = 0.0
			di_lantai = true
	if arah != Vector3.ZERO:
		_hadap = lerp_angle(_hadap, atan2(arah.x, arah.z), min(1.0, dt * 12.0))
	if di_lantai and _gerak > 0.0:
		_langkah += d.length()

func lompat() -> void:
	if duduk >= 0:
		return
	if di_lantai:
		vy = LOMPAT
		di_lantai = false

# kursi terdekat yang bisa diduduki, -1 bila tidak ada
func kursi_dekat() -> int:
	if duduk >= 0 or not di_lantai:
		return -1
	var best := -1
	var bd := 1.5
	for i in kursi.size():
		var k: Array = kursi[i]
		if abs(k[1] - 0.5 - pos.y) > 0.6:
			continue
		var d := Vector2(k[0] - pos.x, k[2] - pos.z).length()
		if d < bd:
			bd = d
			best = i
	return best

func duduki(i: int) -> void:
	if i < 0:
		return
	duduk = i
	var k: Array = kursi[i]
	pos = Vector3(k[0], k[1] - 0.5, k[2])
	_hadap = k[3] + PI
	if not tp:
		yaw = k[3]
		pitch = -0.1

func berdiri() -> void:
	if duduk < 0:
		return
	var k: Array = kursi[duduk]
	var depan := Vector2(-sin(k[3]), -cos(k[3]))
	var p := Vector2(k[0], k[2]) + depan * 0.75
	pos = Vector3(p.x, pos.y, p.y)
	duduk = -1
	di_lantai = true
	vy = 0.0

# id gedung yang sedang didatangi, "" bila tidak ada
func gedung_dekat() -> String:
	for id in GEDUNG:
		var g: Dictionary = GEDUNG[id]
		var t: Vector3 = g.titik
		if Vector2(pos.x - t.x, pos.z - t.z).length() < g.r and abs(pos.y - t.y) < 0.9:
			return id
	return ""

func di_portal() -> bool:
	return abs(pos.x) < PORTAL and abs(pos.z) < PORTAL and pos.y < 0.9

# ---------------------------------------------------------------- kamera
func _kena(q: Vector3) -> bool:
	if q.y < 0.15 or abs(q.x) > 13.3 or q.z > 14.8 or q.z < -13.2:
		return true
	for k in kotak:
		if q.y < k[4] and q.x > k[0] - 0.1 and q.x < k[1] + 0.1 and q.z > k[2] - 0.1 and q.z < k[3] + 0.1:
			return true
	return false

func _kamera() -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var tinggi := 1.0 if duduk >= 0 else 0.0
	var model: Spatial = karakter.model
	karakter.pose_duduk(duduk >= 0)
	var tampak := tp
	if tp:
		var kepala := pos + Vector3(0, 1.55 - tinggi * 0.35, 0)
		var p := kepala
		var i := 0
		while i * 0.15 < jarak_kamera:
			i += 1
			var q: Vector3 = kepala + b.z * (i * 0.15)
			if i > 3 and _kena(q):
				break
			p = q
		cam.global_transform = Transform(b, p)
		tampak = p.distance_to(kepala) > 0.6
		cam.fov = 66.0
		cam.cull_mask = 0xFFFFF
	else:
		var goyang := sin(_t * 9.0) * 0.012 if _gerak > 0.1 and di_lantai else 0.0
		cam.global_transform = Transform(b, pos + Vector3(0, MATA - tinggi * 0.45 + goyang, 0))
		cam.fov = 70.0
		cam.cull_mask = 0xFFFFF & ~aset.LAPIS_PEMAIN
	model.visible = tampak
	if duduk >= 0:
		var k: Array = kursi[duduk]
		karakter.letak(Transform(), Vector3(k[0], k[1] - 0.5 + 0.02, k[2]), _hadap)
	else:
		karakter.letak(Transform(), pos, _hadap)
		karakter.gerak(_gerak if di_lantai else 0.0)
	karakter.label(atur.d.tampil_nama and tp, cam, 1.55 if duduk >= 0 else 1.9)

# tulisan selalu menghadap kamera (hanya berputar mendatar)
func _hadapkan_label() -> void:
	var c := cam.global_transform.origin
	var semua := [_label_mulai, _sub_mulai]
	for id in GEDUNG:
		semua.append(_label[id].label)
	for l in semua:
		var a := atan2(c.x - l.global_transform.origin.x, c.z - l.global_transform.origin.z)
		l.rotation.y = a

# ---------------------------------------------------------------- tombol & menu
func _klik() -> void:
	sfx.play("klik", -8)
	if atur.d.getar and OS.has_feature("mobile"):
		Input.vibrate_handheld(12)

func _on_tekan(id: String) -> void:
	_klik()
	match id:
		"menu": buka_menu()
		"kamera":
			tp = not tp
			hud.pesan(tr("Kamera: orang ketiga" if tp else "Kamera: orang pertama"))
		"lompat": lompat()
		"duduk": duduki(kursi_dekat())
		"berdiri": berdiri()
		"mulai":
			_mulai()
		"batal":
			_batal = true
			hud.dialog = false
		"mulai_bar":
			hud.dialog = true
		"tutup_info":
			hud.info = ""
		_:
			if id.begins_with("info_"):
				hud.lepas_semua()
				hud.buka_panel(id.substr(5))
			elif id.begins_with("tab_"):
				hud.tab = id.substr(4)
				hud.pesan("")
			elif id.begins_with("beli_"):
				_beli(id.substr(5))
			elif id.begins_with("up_"):
				_upgrade(id.substr(3))

# ---------------------------------------------------------------- Toko
func _beli(id: String) -> void:
	match profil.beli(id):
		"":
			sfx.play("pick", -6)
			hud.pesan(tr("%s dibeli (-%d koin)") % [tr(aset.benda_info[id].nama), Dagang.harga_beli(id)])
		"koin": hud.pesan(tr("Koin tidak cukup"), true)
		"penuh": hud.pesan(tr("Inventaris penuh"), true)

func _upgrade(id: String) -> void:
	var nama: String = tr(Dagang.upgrade(id)[1])
	match profil.upgrade(id):
		"":
			sfx.play("place", -6)
			hud.pesan(tr("%s naik ke Lv %d") % [nama, profil.level(id)])
		"koin": hud.pesan(tr("Koin tidak cukup"), true)
		"maks": hud.pesan(tr("%s sudah level maksimum") % nama, true)

func _mulai() -> void:
	if _dipilih:
		return
	_dipilih = true
	hud.dialog = false
	emit_signal("mulai")

func _on_look(rel: Vector2) -> void:
	yaw = wrapf(yaw - rel.x * 0.0045 * atur.d.peka, -PI, PI)
	pitch = clamp(pitch - rel.y * 0.0045 * atur.d.peka, -1.0, 0.9)

func _on_zoom(k: float) -> void:
	jarak_kamera = clamp(jarak_kamera * k, 2.2, 8.0)

func buka_menu() -> void:
	hud.lepas_semua()
	hud.menu = true

func tutup_menu() -> void:
	_klik()
	hud.menu = false
	atur.simpan()

func _on_ubah(kunci: String) -> void:
	if kunci == "bahasa":
		Bahasa.pasang(atur.d.bahasa)
	if kunci in ["gfx", "res_otomatis", "bahasa", "vol_utama", "vol_musik", "vol_efek", "vol_lingkungan"]:
		terapkan()
	get_parent().terapkan_kecerahan()
	if not (kunci in ["peka", "kecerahan", "vol_utama", "vol_musik", "vol_efek", "vol_lingkungan"]):
		atur.simpan()
		_klik()

func _on_aksi(id: String) -> void:
	_klik()
	match id:
		"ulang":
			Directory.new().remove("user://simpan.json")
			ada_simpanan = false
			tutup_menu()
			hud.pesan(tr("Simpanan dihapus. Perjalanan akan dimulai dari awal"))
		"keluar":
			atur.simpan()
			get_tree().quit()

# tombol kembali Android
func kembali() -> void:
	if hud.menu:
		tutup_menu()
	elif hud.info != "":
		hud.info = ""
	elif hud.dialog:
		_on_tekan("batal")
	else:
		buka_menu()

func _unhandled_key_input(e: InputEventKey) -> void:
	if not e.pressed or e.echo:
		return
	match e.scancode:
		KEY_ESCAPE: kembali()
		KEY_SPACE: lompat()
		KEY_V: _on_tekan("kamera")
		KEY_F:
			if duduk >= 0:
				berdiri()
			elif kursi_dekat() >= 0:
				duduki(kursi_dekat())
			elif gedung_dekat() != "":
				hud.buka_panel(gedung_dekat())
		KEY_ENTER:
			if hud.dialog:
				_mulai()

func _joy_keyboard() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): v.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): v.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): v.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): v.x += 1
	return v.limit_length(1.0)

# ---------------------------------------------------------------- loop
func _physics_process(dt: float) -> void:
	if hud.menu or hud.info != "" or _dipilih:
		_gerak = 0.0
		return
	var joy: Vector2 = hud.joy
	var lari: bool = hud.lari
	var k := _joy_keyboard()
	if k != Vector2.ZERO:
		joy = k
		lari = Input.is_key_pressed(KEY_SHIFT)
	gerak(joy, lari, dt)

func _process(dt: float) -> void:
	_t += dt
	_kamera()
	langit.translation = cam.global_transform.origin
	_hadapkan_label()
	_label_mulai.visible = not hud.dialog and hud.info == ""    # jangan tembus di balik kotak pilihan
	_sub_mulai.visible = _label_mulai.visible

	# kotak cahaya: injak untuk memunculkan pilihan Mulai / Batal
	var di := di_portal()
	if di and not _di_portal and not _batal and not _dipilih:
		hud.dialog = true
		hud.lepas_semua()
		_klik()
	if not di:
		_batal = false
		if _di_portal:
			hud.dialog = false
	_di_portal = di
	_nyala = move_toward(_nyala, 1.0 if di else 0.0, dt * 3.0)
	for m in _sinar:
		m.set_shader_param("nyala", _nyala)

	sfx.musik(1000.0 if _dipilih else 0.0, false, dt)
	sfx.langkah(_gerak if di_lantai and not hud.menu else 0.0, true, dt)
	layar3d.pantau(dt, Engine.get_frames_per_second())

	_hud_t -= dt
	if _hud_t <= 0.0:
		_hud_t = 0.05
		hud.kursi = kursi_dekat()
		hud.duduk = duduk >= 0
		hud.gedung = gedung_dekat()
		hud.fps = Engine.get_frames_per_second()
		hud.res = int(min(layar3d.vp.size.x, layar3d.vp.size.y))
		menu.info = {"res": hud.res, "fps": hud.fps}
		hud.update()
