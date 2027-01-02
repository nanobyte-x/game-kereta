extends Spatial
# Dunia bersalju: rel, tanah, stasiun dengan minimarket, pohon, rumah, tiang.

# Di GLES2 tiap instance MultiMesh / partikel = 1 draw call, jadi semua benda
# berulang digabung menjadi beberapa mesh statis per petak.
const CHUNK := 48.0
const TETAP := [                       # tabrakan yang sama di semua gaya: tiang papan nama, papan info
	[-6.0, -5.9, 2.1, 3.1], [-5.35, -5.25, -2.05, -1.95], [-5.35, -5.25, -5.05, -4.95]]
const GAYA_STASIUN := 5               # lima gaya bangunan (tools/model/stasiun_gaya.py)
var track
var mats
var aset
var chunks := []                  # {pos, node, dekat: [{node, pos}], stones}
var petak_jauh := []              # {node, pos, r}: pohon, rumah, tiang
var stasiun := []                 # {node, s, pintu: [], buka, tembok: []}
var night_mats := []              # {mat, energy}
var draw_far := 260.0
var draw_sleeper_dekat := 20.0
var draw_stone := 30.0
var salju_mat: SpatialMaterial
var _font_papan: DynamicFont
var _mat_tanda: SpatialMaterial       # papan & lampu menyala, dipakai semua stasiun
var _malam := 0.0
var _mesh_gaya := {}                  # gaya -> {badan, tanda}

func build(t, m, a) -> void:
	track = t
	mats = m
	aset = a
	salju_mat = _flat(Color(0.86, 0.89, 0.95), 0.85)
	var nm: Texture = load("res://assets/tex/dasar_normal.jpg")
	salju_mat.normal_enabled = true
	salju_mat.normal_texture = nm
	salju_mat.normal_scale = 0.6
	salju_mat.vertex_color_use_as_albedo = true
	var asli := _mesh_of("res://assets/models/bantalan_unit.glb")
	var bantalan := _bantalan_dekat(asli)
	var mat_balas := _mat_balas()
	var mat_batu: Material = mats.shared("stone")
	var batu := []
	for i in 3:
		batu.append(_batu_mesh(i))
	var n := int(ceil(track.length / CHUNK))
	var step: float = track.length / n
	for i in n:
		_chunk(i * step, step, i, bantalan, batu, mat_batu, mat_balas)
	_ground()
	for i in track.stations.size():
		_station(i)
	_scenery()

func _mesh_of(path: String) -> Mesh:
	var root: Node = (load(path) as PackedScene).instance()
	mats.apply(root)
	var mi: MeshInstance = _find_mesh(root)
	var mesh: Mesh = mi.mesh.duplicate()
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, mi.get_surface_material(i))
	root.free()
	return mesh

func _find_mesh(n: Node) -> Node:
	if n is MeshInstance:
		return n
	for c in n.get_children():
		var r := _find_mesh(c)
		if r:
			return r
	return null

# bantalan versi ringan: balok kayu asli + pelat & baut sederhana (bukan 280 titik per batang)
func _bantalan_dekat(asli: Mesh) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var karat: Material
	for i in asli.get_surface_count():
		var m: Material = asli.surface_get_material(i)
		if m.resource_name == "rust":
			karat = m
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, asli.surface_get_arrays(i))
		mesh.surface_set_material(mesh.get_surface_count() - 1, m)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [-0.5685, 0.5685]:
		_peti(st, Vector3(x - 0.16, -0.176, -0.085), Vector3(x + 0.16, -0.158, 0.085))
		for bx in [-0.11, 0.11]:
			_peti(st, Vector3(x + bx - 0.022, -0.158, -0.035), Vector3(x + bx + 0.022, -0.126, 0.035))
	st.generate_tangents()
	st.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, karat)
	return mesh

# Jalur balas dengan bantalan yang dilukis di tekstur. Balok bantalan 3D yang jauh
# tipis-tipis sehingga rel tampak belang; tekstur ber-mipmap melebur halus.
func _mat_balas() -> SpatialMaterial:
	var img := Image.new()
	img.create(64, 64, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var salju := Color(0.53, 0.58, 0.68)
	var kayu := Color(0.33, 0.27, 0.23)
	img.lock()
	for y in 64:
		var v = (y + 0.5) / 64.0
		var jarak = min(v, 1.0 - v) * 0.6            # meter dari tengah bantalan
		for x in 64:
			var u = (x + 0.5) / 64.0
			var isi = clamp((0.12 - jarak) / 0.025, 0.0, 1.0)
			if u < 0.09 or u > 0.91:
				isi = 0.0
			var n = rng.randf_range(-0.025, 0.025)
			var w = salju.linear_interpolate(kayu, isi)
			img.set_pixel(x, y, Color(w.r + n, w.g + n, w.b + n))
	img.unlock()
	var tex := ImageTexture.new()
	tex.create_from_image(img, Texture.FLAG_MIPMAPS | Texture.FLAG_REPEAT | Texture.FLAG_FILTER | Texture.FLAG_ANISOTROPIC_FILTER)
	var m := _flat(Color.white, 0.9)
	m.albedo_texture = tex
	return m

# kotak tanpa sisi bawah
func _peti(st: SurfaceTool, a: Vector3, b: Vector3, col := Color.white, bawah := false) -> void:
	var p := [Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z),
		Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z)]
	var sisi := [[7, 6, 5, 4], [3, 2, 6, 7], [1, 0, 4, 5], [2, 1, 5, 6], [0, 3, 7, 4]]
	if bawah:
		sisi.append([0, 1, 2, 3])
	for f in sisi:
		var q := [p[f[0]], p[f[1]], p[f[2]], p[f[3]]]
		quad(st, q, [Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.3), Vector2(0, 0.3)], (q[1] - q[0]).cross(q[2] - q[0]).normalized(), col)

# gerombol kerikil sepanjang 2,4 m: 14 batu x 8 segitiga
func _batu_mesh(benih: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31 + benih
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 14:
		var sisi := 1.0 if rng.randf() < 0.5 else -1.0
		var x := rng.randf_range(0.0, 1.0)
		var y := -0.235
		if i % 3 == 0:                                   # bahu balas
			x = rng.randf_range(1.25, 1.65)
			y = lerp(-0.235, -0.46, (x - 1.25) / 0.4)
		elif i % 3 == 1:
			x = rng.randf_range(0.75, 1.2)
		else:
			x = rng.randf_range(0.0, 0.42)
		var c := Vector3(x * sisi, y, rng.randf_range(-1.15, 1.15))
		var r := rng.randf_range(0.035, 0.085)
		var putar := Basis(Vector3.UP, rng.randf() * TAU)
		var ujung := [putar.x * r, putar.z * r * rng.randf_range(0.7, 1.3), -putar.x * r * rng.randf_range(0.7, 1.3), -putar.z * r]
		var atas := c + Vector3(0, r * rng.randf_range(0.5, 1.0), 0)
		var warna := Color(0.87, 0.86, 0.84).darkened(rng.randf_range(0.0, 0.25))
		for k in 4:
			var tri := [c + ujung[k], c + ujung[(k + 1) % 4], atas]
			var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
			if n.y < 0.0:
				n = -n
				tri = [tri[1], tri[0], tri[2]]
			for v in tri:
				st.add_color(warna)
				st.add_uv(Vector2(v.x, v.z) * 2.0)
				st.add_normal(n)
				st.add_vertex(v)
	st.generate_tangents()
	return st.commit()

# satu mesh berisi salinan `sumber` di tiap transform (surface & material dipertahankan)
func _gabung(sumber: Mesh, daftar: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for i in sumber.get_surface_count():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in daftar:
			st.append_from(sumber, i, t)
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, sumber.surface_get_material(i))
	return mesh

func _pasang(parent: Node, mesh: Mesh) -> MeshInstance:
	var mi := MeshInstance.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

# ---------------------------------------------------------------- geometri
# a,b,c,d berlawanan jarum jam dilihat dari depan
static func quad(st: SurfaceTool, p: Array, uv: Array, nrm := Vector3.ZERO, col := Color.white) -> void:
	var n := nrm
	if n == Vector3.ZERO:
		n = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	for i in [0, 2, 1, 0, 3, 2]:
		st.add_color(col)
		st.add_uv(uv[i])
		st.add_normal(n)
		st.add_vertex(p[i])

func _commit(st: SurfaceTool, mat: Material) -> ArrayMesh:
	st.generate_tangents()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh

func _chunk(s0: float, len_: float, idx: int, bantalan: Mesh, batu: Array, mat_batu: Material, mat_balas: Material) -> void:
	var seg := 2.0
	var n := int(ceil(len_ / seg))
	var mid: Vector3 = track.pos(s0 + len_ / 2.0)
	var node := Spatial.new()
	node.translation = mid
	add_child(node)

	# profil rel: (samping, atas) relatif kepala rel
	var prof := [Vector2(-0.07, -0.159), Vector2(-0.07, -0.145), Vector2(-0.011, -0.125), Vector2(-0.011, -0.045),
		Vector2(-0.035, -0.030), Vector2(-0.033, -0.006), Vector2(-0.018, 0.0), Vector2(0.018, 0.0),
		Vector2(0.033, -0.006), Vector2(0.035, -0.030), Vector2(0.011, -0.045), Vector2(0.011, -0.125),
		Vector2(0.07, -0.145), Vector2(0.07, -0.159)]
	var rust := SurfaceTool.new()
	var shine := SurfaceTool.new()
	var base := SurfaceTool.new()
	var balas := SurfaceTool.new()
	for st in [rust, shine, base, balas]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var v_awal = floor(s0 / 0.6)
	for i in n:
		var sa = s0 + len_ * i / n
		var sb = s0 + len_ * (i + 1) / n
		var ta: Transform = track.xform(sa)
		var tb: Transform = track.xform(sb)
		for side in [-0.5685, 0.5685]:
			for k in prof.size() - 1:
				var p0: Vector2 = prof[k]
				var p1: Vector2 = prof[k + 1]
				var top := p0.y >= -0.0065 and p1.y >= -0.0065
				var a: Vector3 = ta.xform(Vector3(side + p0.x, p0.y, 0)) - mid
				var b: Vector3 = tb.xform(Vector3(side + p0.x, p0.y, 0)) - mid
				var c: Vector3 = tb.xform(Vector3(side + p1.x, p1.y, 0)) - mid
				var d: Vector3 = ta.xform(Vector3(side + p1.x, p1.y, 0)) - mid
				var u0 = sa / 1.2
				var u1 = sb / 1.2
				quad(shine if top else rust, [a, d, c, b],
					[Vector2(u0, k * 0.1), Vector2(u0, k * 0.1 + 0.1), Vector2(u1, k * 0.1 + 0.1), Vector2(u1, k * 0.1)])
		# balas tertutup salju, lalu lereng salju sampai tanah
		var xs := []
		for s in [sa, sb]:
			var t: Transform = track.xform(s)
			var r := Vector3(t.basis.x.x, 0, t.basis.x.z).normalized()
			var hh: float = track.height(s)
			var top_y := hh + 0.29
			var c := Vector3(t.origin.x, 0, t.origin.z) - mid
			var lebar := 2.1 + hh * 2.4
			var kaki := hh - 0.04
			xs.append([c - r * (lebar + max(hh, 0.0) * 2.0) + Vector3(0, -0.05, 0), c - r * 1.75 + Vector3(0, kaki, 0),
				c - r * 1.25 + Vector3(0, top_y, 0), c + r * 1.25 + Vector3(0, top_y, 0),
				c + r * 1.75 + Vector3(0, kaki, 0), c + r * (lebar + max(hh, 0.0) * 2.0) + Vector3(0, -0.05, 0)])
		var us := [-2.0, -0.6, 0.0, 2.08, 2.68, 4.08]
		for k in 5:
			var a: Vector3 = xs[0][k]
			var b: Vector3 = xs[0][k + 1]
			var c: Vector3 = xs[1][k + 1]
			var d: Vector3 = xs[1][k]
			var v0 = sa / 1.2
			var v1 = sb / 1.2
			if k == 2:                                # jalur rel: satu bantalan tiap 0,6 m
				var w0 = sa / 0.6 - v_awal
				var w1 = sb / 0.6 - v_awal
				quad(balas, [a, b, c, d], [Vector2(0, w0), Vector2(1, w0), Vector2(1, w1), Vector2(0, w1)])
			else:
				quad(base, [a, b, c, d], [Vector2(us[k], v0), Vector2(us[k + 1], v0), Vector2(us[k + 1], v1), Vector2(us[k], v1)])
	for pair in [[rust, mats.shared("rust")], [shine, mats.shared("shine")], [base, salju_mat], [balas, mat_balas]]:
		var mi := MeshInstance.new()
		mi.mesh = _commit(pair[0], pair[1])
		mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)

	# bantalan 3D hanya di dekat kamera, dipotong per 16 m
	var first := ceil(s0 / 0.6)
	var count := int(ceil((s0 + len_) / 0.6) - first)
	var potong := [[], [], []]
	for i in count:
		var s: float = (first + i) * 0.6
		var t: Transform = track.xform(s)
		t.origin -= mid
		potong[int(clamp((s - s0) / len_ * 3.0, 0, 2))].append(t)
	var dekat := []
	for j in 3:
		if not potong[j].empty():
			var tengah: Vector3 = track.pos(s0 + len_ * (j + 0.5) / 3.0)
			dekat.append({"node": _pasang(node, _gabung(bantalan, potong[j])), "pos": tengah})

	# batu balas yang masih menyembul
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var per := int(len_ / 2.4)
	for i in per:
		var t: Transform = track.xform(s0 + (i + 0.5) * len_ / per)
		t.origin -= mid
		st.append_from(batu[(i + idx) % 3], 0, t)
	var mesh := st.commit()
	mesh.surface_set_material(0, mat_batu)
	var kerikil := _pasang(node, mesh)
	chunks.append({"pos": mid, "node": node, "dekat": dekat, "stones": kerikil})

func update_visibility(p: Vector3) -> void:
	var setengah := CHUNK * 0.5
	for c in chunks:
		var d: float = p.distance_to(c.pos)
		c.node.visible = d < draw_far + setengah
		for b in c.dekat:
			b.node.visible = p.distance_to(b.pos) < draw_sleeper_dekat + 8.0
		c.stones.visible = d < draw_stone + setengah
	var datar := Vector2(p.x, p.z)
	for c in petak_jauh:
		c.node.visible = datar.distance_to(c.pos) - c.r < draw_far
	for st in stasiun:
		st.node.visible = p.distance_to(st.node.translation) < draw_far
		st.isi.visible = p.distance_to(st.node.transform.xform(Vector3(-9.8, 2.5, 9.0))) < 38.0

# ---------------------------------------------------------------- tanah
func _flat(color: Color, rough := 0.95, metal := 0.0) -> SpatialMaterial:
	var m := SpatialMaterial.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m

func _ground() -> void:
	var noise := OpenSimplexNoise.new()
	noise.seed = 4
	noise.period = 40.0
	noise.octaves = 4
	var img := noise.get_seamless_image(256)
	img.convert(Image.FORMAT_RGB8)
	img.lock()
	for y in 256:
		for x in 256:
			var v: float = img.get_pixel(x, y).r
			img.set_pixel(x, y, Color(0.74, 0.79, 0.88).linear_interpolate(Color(0.94, 0.95, 0.98), clamp((v - 0.35) * 2.4, 0.0, 1.0)))
	img.unlock()
	img.generate_mipmaps()
	var tex := ImageTexture.new()
	tex.create_from_image(img)
	var m := _flat(Color(0.9, 0.93, 0.98), 0.85)
	m.albedo_texture = tex
	m.uv1_scale = Vector3(60, 60, 1)
	var plane := MeshInstance.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2400, 2400)
	pm.subdivide_width = 7
	pm.subdivide_depth = 7
	plane.mesh = pm
	plane.material_override = m
	plane.layers = 2
	plane.translation = track.pos(track.length * 0.37) * Vector3(1, 0, 1) + Vector3(0, -0.06, 0)
	add_child(plane)

# ---------------------------------------------------------------- stasiun
func _station(i: int) -> void:
	var st: Dictionary = track.stations[i]
	var root := Spatial.new()
	root.name = "Stasiun_%d" % i
	root.transform = track.xform(st.s)          # -z = arah maju, peron di kiri (-x)
	add_child(root)
	var data: Dictionary = aset.json("stasiun")
	var isi := Spatial.new()                    # interior toko + barangnya: hanya digambar bila dekat
	root.add_child(isi)
	var dalam: Spatial = aset.dalam("toko")
	isi.add_child(dalam)
	var pintu := []
	for n in aset.semua(dalam):
		if n.name.begins_with("Papan_"):
			n.visible = false                   # diganti papan buatan _papan_nama
		elif n.name == "Pintu_Toko_A":
			pintu.append({"node": n, "geser": Vector3(0, 0, 0.63), "awal": n.translation})
		elif n.name == "Pintu_Toko_B":
			pintu.append({"node": n, "geser": Vector3(0, 0, -0.63), "awal": n.translation})
	for z in [-2.0, 14.0]:                      # penerang karakter di peron
		var o := OmniLight.new()
		o.translation = Vector3(-4.0, 3.7, z)
		o.omni_range = 9.0
		o.light_color = Color(1.0, 0.85, 0.62)
		o.light_energy = 0.6
		o.light_cull_mask = aset.LAPIS_PEMAIN
		root.add_child(o)
	var toko := OmniLight.new()
	toko.translation = Vector3(-9.8, 3.6, 9.0)
	toko.omni_range = 7.0
	toko.light_color = Color(1.0, 0.88, 0.7)
	toko.light_energy = 0.8
	toko.light_cull_mask = aset.LAPIS_PEMAIN
	root.add_child(toko)
	var papan := _papan_nama(root, st.name)
	stasiun.append({"node": root, "isi": isi, "s": st.s, "nama": st.name, "papan": papan, "data": data, "pintu": pintu, "buka": 0.0,
		"gaya": -1, "luar": {"badan": _mesh_diam(null), "tanda": _mesh_diam(null)}, "badan": null, "tembok_gaya": []})
	root.add_child(stasiun[i].luar.badan)
	root.add_child(stasiun[i].luar.tanda)
	ganti_gaya(i, i % GAYA_STASIUN)
	stasiun[i].luar.tanda.material_override = _mat_tanda

# Bangunan luar stasiun ke-i diganti gaya lain. Tekstur bake dimuat saat dipakai,
# jadi hanya dua (dua stasiun) yang ada di memori; mesh-nya kecil dan disimpan
# (server tanpa tampilan juga crash bila mesh dilepas).
func ganti_gaya(i: int, g: int) -> void:
	var st: Dictionary = stasiun[i]
	if st.gaya == g:
		return
	st.gaya = g
	if _mat_tanda == null:
		_mat_tanda = SpatialMaterial.new()
		_mat_tanda.flags_unshaded = true
		_mat_tanda.albedo_texture = load("res://assets/lt/tanda.jpg")
	if not _mesh_gaya.has(g):
		var isi := {}
		var asal: Spatial = aset.model("st%d" % g)
		for n in aset.semua(asal):
			if n is MeshInstance:
				isi["tanda" if n.name == "Tanda" else "badan"] = n.mesh
		asal.free()
		_mesh_gaya[g] = isi
	var badan := SpatialMaterial.new()
	badan.flags_unshaded = true
	badan.albedo_texture = load("res://assets/lt/st%d.jpg" % g)
	st.luar.badan.mesh = _mesh_gaya[g].badan
	st.luar.badan.material_override = badan
	st.luar.tanda.mesh = _mesh_gaya[g].tanda
	st.badan = badan
	st.tembok_gaya = aset.json("st%d" % g).tembok
	_warnai(badan)

# bangunan hasil bake tidak kena cahaya dalam game, jadi diredupkan sendiri saat sore / malam
func _warnai(m: SpatialMaterial) -> void:
	var c: Color = aset.redup
	m.albedo_color = Color.white.linear_interpolate(Color(0.56, 0.62, 0.84), _malam) * c

# Papan nama stasiun di peron. Teksnya dibuat saat jalan (bisa nama apa saja);
# papan hasil bake dulu saling menimpa sehingga tampil hitam polos.
func _papan_nama(root: Spatial, nama: String) -> Array:
	if _font_papan == null:
		_font_papan = DynamicFont.new()
		_font_papan.font_data = load("res://assets/font/DejaVuSans-Bold.ttf")
		_font_papan.size = 96
		_font_papan.use_filter = true
		_font_papan.use_mipmaps = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rangka := Color(0.16, 0.17, 0.19)
	_peti(st, Vector3(-5.34, 3.14, -5.25), Vector3(-5.26, 3.86, -1.75), rangka, true)
	_peti(st, Vector3(-5.35, 3.2, -5.19), Vector3(-5.25, 3.8, -1.81), Color(0.07, 0.33, 0.29), true)
	_peti(st, Vector3(-5.353, 3.25, -5.1), Vector3(-5.247, 3.27, -1.9), Color(0.9, 0.93, 0.9), true)
	for z in [-5.0, -2.0]:
		_peti(st, Vector3(-5.345, 1.25, z - 0.045), Vector3(-5.255, 3.14, z + 0.045), rangka)
	st.generate_tangents()
	var m := _flat(Color.white, 0.8)
	m.vertex_color_use_as_albedo = true
	var mesh := st.commit()
	mesh.surface_set_material(0, m)
	root.add_child(_mesh_diam(mesh))
	var label := []
	for sisi in [1, -1]:
		var l := Label3D.new()
		l.font = _font_papan
		l.double_sided = false
		l.line_spacing = -8.0
		l.translation = Vector3(-5.3 + 0.064 * sisi, 3.53, -3.5)
		l.rotation_degrees = Vector3(0, 90 * sisi, 0)
		root.add_child(l)
		_tulis_papan(l, nama)
		label.append(l)
	return label

# nama ditulis dua baris: nama tempat besar, jenis stasiunnya di bawah
func _tulis_papan(l: Label3D, nama: String) -> void:
	var kata := nama.to_upper().split(" ")
	var teks: String = kata[0]
	if kata.size() > 1:
		kata.remove(0)
		teks += "\n" + kata.join(" ")
	l.text = teks
	var lebar := 1.0
	for baris in teks.split("\n"):
		lebar = max(lebar, _font_papan.get_string_size(baris).x)
	l.pixel_size = min(0.0026, 3.1 / lebar)

# ganti nama stasiun ke-i (papan, HUD, dan pesan ikut)
func ganti_nama(i: int, nama: String) -> void:
	var st: Dictionary = stasiun[i]
	st.nama = nama
	track.stations[i].name = nama
	for l in st.papan:
		_tulis_papan(l, nama)

func _mesh_diam(mesh: Mesh) -> MeshInstance:
	var mi := MeshInstance.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	return mi

# indeks stasiun yang dekat dengan jarak s, atau -1
func stasiun_dekat(s: float, batas := 70.0) -> int:
	for i in stasiun.size():
		if abs(track.delta(stasiun[i].s, s)) < batas:
			return i
	return -1

func tembok_stasiun(i: int) -> Array:
	var st: Dictionary = stasiun[i]
	var r: Array = st.data.tembok.duplicate()
	r += TETAP
	r += st.tembok_gaya
	if st.buka < 0.65:
		var p: Dictionary = st.data.pintu
		r.append([-6.35, -6.2, p.z0, p.z1])
	return r

func update_pintu_toko(pemain_dunia, dt: float) -> void:
	for st in stasiun:
		var dekat := false
		if pemain_dunia != null:
			var p: Vector3 = st.node.global_transform.affine_inverse().xform(pemain_dunia)
			dekat = Vector2(p.x + 6.26, p.z - 9.05).length() < 1.8
		var sebelum: float = st.buka
		st.buka = move_toward(st.buka, 1.0 if dekat else 0.0, dt / 0.5)
		if st.buka != sebelum:
			var k: float = st.buka * st.buka * (3.0 - 2.0 * st.buka)
			for d in st.pintu:
				d.node.translation = d.awal + d.geser * k

# tinggi lantai (lokal stasiun, relatif kepala rel)
static func lantai_stasiun(p: Vector3) -> float:
	if p.x >= -6.2 and p.x <= -1.6 and p.z >= -8.0 and p.z <= 24.0:
		return 1.25
	if p.x >= -14.2 and p.x < -6.2 and p.z >= 3.9 and p.z <= 14.1:
		return 1.25
	if p.x >= -6.2 and p.x <= -2.16:
		if p.z > 24.0 and p.z < 29.0:
			return lerp(1.25, -0.55, (p.z - 24.0) / 5.0)
		if p.z < -8.0 and p.z > -13.0:
			return lerp(1.25, -0.55, (-8.0 - p.z) / 5.0)
	return -0.55

# tinggi permukaan di titik dunia; s = posisi kereta (patokan bagian lintasan)
func lantai(p: Vector3, s: float) -> float:
	var i := stasiun_dekat(s, 90.0)
	if i >= 0:
		var t: Transform = stasiun[i].node.global_transform
		var lokal = t.affine_inverse().xform(p)
		if lokal.x > -22.0 and lokal.x < 8.0 and lokal.z > -30.0 and lokal.z < 40.0:
			return t.origin.y + lantai_stasiun(lokal)
	var best := 1e9
	var bs := s
	var k := s - 70.0
	while k <= s + 70.0:
		var q: Vector3 = track.pos(k)
		var d := Vector2(q.x - p.x, q.z - p.z).length_squared()
		if d < best:
			best = d
			bs = k
		k += 3.0
	var h: float = track.height(bs)
	var jauh := sqrt(best)
	if h <= 0.01:
		return -0.04
	if jauh < 1.75:
		return h - 0.04
	var lebar := 2.1 + h * 4.4
	return lerp(h - 0.04, -0.05, clamp((jauh - 1.75) / (lebar - 1.75), 0.0, 1.0))

# ---------------------------------------------------------------- lingkungan
# satu pohon pinus: batang, 3 tingkat daun, pucuk bersalju (warna di vertex)
func _pine_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var batang := Color(0.2, 0.14, 0.1)
	for i in 5:
		var a0 = TAU * i / 5.0
		var a1 = TAU * (i + 1) / 5.0
		var p := [Vector3(cos(a0) * 0.24, -0.05, sin(a0) * 0.24), Vector3(cos(a1) * 0.24, -0.05, sin(a1) * 0.24),
			Vector3(cos(a1) * 0.14, 1.15, sin(a1) * 0.14), Vector3(cos(a0) * 0.14, 1.15, sin(a0) * 0.14)]
		for k in [0, 1, 2, 0, 2, 3]:
			var v: Vector3 = p[k]
			st.add_color(batang)
			st.add_normal(Vector3(v.x, 0.02, v.z).normalized())
			st.add_vertex(v)
	for bagian in [0, 1]:
		var warna := Color(0.07, 0.17, 0.15) if bagian == 0 else Color(0.9, 0.93, 0.98)
		for t in 3:
			var y0 = 0.9 + t * 1.15
			var r = 1.7 - t * 0.42
			var h = 2.0 - t * 0.2
			var y_a = y0 if bagian == 0 else y0 + h * 0.62
			var r_a = r if bagian == 0 else r * 0.4
			var top := Vector3(0, y0 + h + (0.03 if bagian else 0.0), 0)
			for i in 7:
				var a0 = TAU * i / 7.0
				var a1 = TAU * (i + 1) / 7.0
				var p0 := Vector3(cos(a0) * r_a, y_a, sin(a0) * r_a)
				var p1 := Vector3(cos(a1) * r_a, y_a, sin(a1) * r_a)
				var n := (top - p0).cross(p1 - p0).normalized()
				if n.y < 0.0:
					n = -n
				for v in [p0, p1, top]:
					st.add_color(warna)
					st.add_normal(n)
					st.add_vertex(v)
	return st.commit()

# gabungkan `daftar` salinan sumber jadi satu mesh dengan sumbu di tengah petak
func _petak(sumber: Mesh, daftar: Array, mat: Material) -> void:
	var tengah := Vector3.ZERO
	for t in daftar:
		tengah += t.origin
	tengah /= daftar.size()
	tengah.y = 0.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := 0.0
	for t in daftar:
		var l := Transform(t.basis, t.origin - tengah)
		r = max(r, Vector2(l.origin.x, l.origin.z).length())
		st.append_from(sumber, 0, l)
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	var mi := _pasang(self, mesh)
	mi.translation = tengah
	petak_jauh.append({"node": mi, "pos": Vector2(tengah.x, tengah.z), "r": r + 3.0})

func box(parent: Node, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance:
	var mi := MeshInstance.new()
	var b := CubeMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.translation = pos
	mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# titik lintasan dan stasiun untuk menjauhkan pohon/rumah
	var pts := []
	var s := 0.0
	while s < track.length:
		var p: Vector3 = track.pos(s)
		pts.append(Vector2(p.x, p.z))
		s += 6.0
	var st_pts := []
	for st in stasiun:
		var p: Vector3 = st.node.global_transform.xform(Vector3(-9, 0, 6))
		st_pts.append(Vector2(p.x, p.z))

	var pohon := _pine_mesh()
	var mat_pohon := _flat(Color.white)
	mat_pohon.vertex_color_use_as_albedo = true
	mat_pohon.params_cull_mode = SpatialMaterial.CULL_DISABLED
	var putih := _flat(Color(0.9, 0.93, 0.98), 0.8)
	putih.params_cull_mode = SpatialMaterial.CULL_DISABLED
	# dikelompokkan per petak agar yang tak terlihat tidak digambar
	var petak := {}
	var jumlah := 0
	var coba := 0
	while jumlah < 1100 and coba < 6000:
		coba += 1
		var q: Vector3 = track.pos(rng.randf_range(0, track.length))
		var sisi := 1.0 if rng.randf() < 0.5 else -1.0
		var p := Vector2(q.x + rng.randf_range(12, 75) * sisi * (1.0 if rng.randf() < 0.5 else 0.3), q.z + rng.randf_range(-60, 60))
		if not _clear(pts, p, 11.0) or not _clear(st_pts, p, 30.0):
			continue
		var k := rng.randf_range(0.7, 1.55)
		var key := Vector2(floor(p.x / 90.0), floor(p.y / 90.0))
		if not petak.has(key):
			petak[key] = []
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(k, k, k))
		petak[key].append(Transform(basis, Vector3(p.x, 0, p.y)))
		jumlah += 1
	for key in petak:
		_petak(pohon, petak[key], mat_pohon)

	# tiang listrik mengikuti rel
	var tiang := _flat(Color(0.22, 0.16, 0.12))
	var kubus := CubeMesh.new()
	kubus.size = Vector3.ONE
	var balok := {}
	s = 0.0
	while s < track.length:
		var t: Transform = track.xform(s)
		var p: Vector3 = t.origin + t.basis.x * 6.5
		if _clear(st_pts, Vector2(p.x, p.z), 30.0) and _clear(pts, Vector2(p.x, p.z), 5.0):
			var h := Transform(t.basis, Vector3(p.x, 0, p.z))
			var tinggi: float = 6.0 + track.height(s)
			var key := Vector2(floor(p.x / 120.0), floor(p.z / 120.0))
			if not balok.has(key):
				balok[key] = []
			balok[key].append(h * Transform(Basis().scaled(Vector3(0.18, tinggi, 0.18)), Vector3(0, tinggi / 2.0, 0)))
			balok[key].append(h * Transform(Basis().scaled(Vector3(1.5, 0.12, 0.12)), Vector3(0, tinggi - 0.3, 0)))
		s += 36.0
	for key in balok:
		_petak(kubus, balok[key], tiang)
	_rumah(rng, pts, st_pts, putih)

# rumah-rumah kosong tertimbun salju: seluruhnya digabung jadi beberapa mesh
func _rumah(rng: RandomNumberGenerator, pts: Array, st_pts: Array, putih: Material) -> void:
	var walls := [_flat(Color(0.56, 0.46, 0.36)), _flat(Color(0.34, 0.45, 0.52)), _flat(Color(0.6, 0.58, 0.54))]
	var kayu := _flat(Color(0.18, 0.13, 0.1))
	var jendela := _flat(Color(0.05, 0.08, 0.12), 0.2)
	var nyala := _flat(Color(0.3, 0.22, 0.12), 0.4)
	nyala.emission_enabled = true
	nyala.emission = Color(1.0, 0.68, 0.3)
	nyala.emission_energy = 0.0
	night_mats.append({"mat": nyala, "energy": 1.4})
	var kubus := CubeMesh.new()
	kubus.size = Vector3.ONE
	var atap := PrismMesh.new()
	atap.size = Vector3.ONE
	var petak := {}                      # petak -> material -> SurfaceTool
	var placed := 0
	var guard := 0
	while placed < 34 and guard < 600:
		guard += 1
		var p: Vector3 = track.pos(rng.randf_range(0, track.length))
		var q := Vector2(p.x + rng.randf_range(-48, 48), p.z + rng.randf_range(-48, 48))
		if not _clear(pts, q, 17.0) or not _clear(st_pts, q, 34.0):
			continue
		var h := Transform(Basis(Vector3.UP, rng.randi_range(0, 3) * PI / 2.0), Vector3(q.x, 0, q.y))
		var key := Vector2(floor(q.x / 160.0), floor(q.y / 160.0))
		if not petak.has(key):
			petak[key] = {}
		var bagian := [
			[kubus, walls[placed % 3], Vector3(5, 3, 6), Vector3(0, 1.5, 0)],
			[atap, putih, Vector3(5.8, 1.8, 6.6), Vector3(0, 3.9, 0)],
			[kubus, kayu, Vector3(1.0, 2.0, 0.06), Vector3(-1.0, 1.0, 3.02)],
			[kubus, nyala if placed % 7 == 0 else jendela, Vector3(1.4, 1.0, 0.06), Vector3(1.2, 1.7, 3.02)],
			[kubus, jendela, Vector3(0.06, 1.0, 1.4), Vector3(2.52, 1.7, -0.8)],
			[kubus, putih, Vector3(5.6, 0.5, 6.6), Vector3(0, 0.1, 0)],
		]
		for b in bagian:
			if not petak[key].has(b[1]):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				petak[key][b[1]] = st
			petak[key][b[1]].append_from(b[0], 0, h * Transform(Basis().scaled(b[2]), b[3]))
		placed += 1
	for key in petak:
		var mesh := ArrayMesh.new()
		for m in petak[key]:
			petak[key][m].commit(mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, m)
		_pasang(self, mesh)
		var batas := mesh.get_aabb()
		var c := batas.position + batas.size * 0.5
		petak_jauh.append({"node": get_child(get_child_count() - 1), "pos": Vector2(c.x, c.z),
			"r": Vector2(batas.size.x, batas.size.z).length() * 0.5})

func _clear(pts: Array, p: Vector2, d: float) -> bool:
	for q in pts:
		if p.distance_squared_to(q) < d * d:
			return false
	return true

func set_night(n: float) -> void:
	_malam = n
	for st in stasiun:
		if st.badan != null:
			_warnai(st.badan)
	for e in night_mats:
		e.mat.emission_energy = e.energy * n
