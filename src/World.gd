extends Spatial
# Dunia bersalju: rel, tanah, stasiun dengan minimarket, pohon, rumah, tiang.

const CHUNK := 24.0
const PINUS := [                       # tabrakan tambahan di luar toko: [x0, x1, z0, z1]
	[-5.82, -5.68, 21.9, 22.1], [-5.82, -5.68, 16.9, 17.1], [-5.82, -5.68, 12.3, 12.5],
	[-5.82, -5.68, 5.5, 5.7], [-5.82, -5.68, -0.1, 0.1], [-5.82, -5.68, -5.9, -5.7],
	[-5.62, -5.05, 18.2, 19.8], [-5.62, -5.05, 14.2, 15.8], [-5.62, -5.05, -2.0, -0.4], [-5.62, -5.05, -7.0, -5.4],
	[-5.84, -5.36, 3.56, 4.04], [-5.84, -5.36, 16.96, 17.44], [-4.68, -4.52, 26.9, 27.1], [-4.68, -4.52, -11.1, -10.9],
	[-6.0, -5.9, 2.1, 3.1], [-5.35, -5.25, -2.05, -1.95], [-5.35, -5.25, -5.05, -4.95],
	[-17.9, -15.7, 10.5, 14.5], [-18.3, -16.1, 5.0, 9.0], [-20.5, -16.5, -4.5, -2.5],
	[-19.6, -18.4, -12.6, -8.0], [-21.1, -20.9, -12.0, 20.0]]
var track
var mats
var aset
var chunks := []                  # {pos, node, sleepers, stones}
var stasiun := []                 # {node, s, pintu: [], buka, tembok: []}
var night_mats := []              # {mat, energy}
var draw_far := 260.0
var draw_sleeper := 120.0
var draw_stone := 30.0
var salju_mat: SpatialMaterial
var _salju := []                  # CPUParticles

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
	var sleeper_mesh := _mesh_of("res://assets/models/bantalan_unit.glb")
	var stone_meshes := []
	for i in 3:
		stone_meshes.append(_mesh_of("res://assets/models/batu_%d.glb" % i))
	var n := int(ceil(track.length / CHUNK))
	var step: float = track.length / n
	for i in n:
		_chunk(i * step, step, i, sleeper_mesh, stone_meshes)
	_ground()
	for i in track.stations.size():
		_station(i)
	_scenery()
	_snowfall()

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

func _chunk(s0: float, len_: float, idx: int, sleeper: Mesh, stones: Array) -> void:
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
	for st in [rust, shine, base]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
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
			var warna := Color(0.62, 0.65, 0.72) if k == 2 else Color.white
			quad(base, [a, b, c, d], [Vector2(us[k], v0), Vector2(us[k + 1], v0), Vector2(us[k + 1], v1), Vector2(us[k], v1)],
				Vector3.ZERO, warna)
	for pair in [[rust, mats.shared("rust")], [shine, mats.shared("shine")], [base, salju_mat]]:
		var mi := MeshInstance.new()
		mi.mesh = _commit(pair[0], pair[1])
		mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)

	# bantalan (MultiMesh)
	var first := ceil(s0 / 0.6)
	var count := int(ceil((s0 + len_) / 0.6) - first)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sleeper
	mm.instance_count = count
	for i in count:
		var t: Transform = track.xform((first + i) * 0.6)
		t.origin -= mid
		mm.set_instance_transform(i, t)
	var sl := MultiMeshInstance.new()
	sl.multimesh = mm
	sl.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	node.add_child(sl)

	# batu balas yang masih menyembul
	var st_root := Spatial.new()
	node.add_child(st_root)
	var per := int(len_ / 2.4)
	for v in 3:
		var sm := MultiMesh.new()
		sm.transform_format = MultiMesh.TRANSFORM_3D
		sm.mesh = stones[v]
		var list := []
		for i in per:
			if (i + idx) % 3 == v:
				list.append(s0 + (i + 0.5) * len_ / per)
		sm.instance_count = list.size()
		for i in list.size():
			var t: Transform = track.xform(list[i])
			t.origin -= mid
			sm.set_instance_transform(i, t)
		var si := MultiMeshInstance.new()
		si.multimesh = sm
		si.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		st_root.add_child(si)
	chunks.append({"pos": mid, "node": node, "sleepers": sl, "stones": st_root})

func update_visibility(p: Vector3) -> void:
	for c in chunks:
		var d: float = p.distance_to(c.pos)
		c.node.visible = d < draw_far
		c.sleepers.visible = d < draw_sleeper
		c.stones.visible = d < draw_stone
	for st in stasiun:
		st.node.visible = p.distance_to(st.node.translation) < draw_far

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
	root.name = "Stasiun_" + st.name
	root.transform = track.xform(st.s)          # -z = arah maju, peron di kiri (-x)
	add_child(root)
	var data: Dictionary = aset.json("stasiun")
	var luar: Spatial = aset.model("lt_stasiun")
	root.add_child(luar)
	var lampu: Dictionary = mats.apply(luar, ["lamp"])
	if lampu.has("lamp"):
		night_mats.append({"mat": lampu.lamp, "energy": 2.2})
	var dalam: Spatial = aset.dalam("toko")
	root.add_child(dalam)
	var pintu := []
	for n in aset.semua(dalam):
		if n.name.begins_with("Papan_"):
			n.visible = n.name == "Papan_" + st.name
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
	stasiun.append({"node": root, "s": st.s, "nama": st.name, "data": data, "pintu": pintu, "buka": 0.0})

# indeks stasiun yang dekat dengan jarak s, atau -1
func stasiun_dekat(s: float, batas := 70.0) -> int:
	for i in stasiun.size():
		if abs(track.delta(stasiun[i].s, s)) < batas:
			return i
	return -1

func tembok_stasiun(i: int) -> Array:
	var st: Dictionary = stasiun[i]
	var r: Array = st.data.tembok.duplicate()
	r += PINUS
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
func _pine_mesh(mat_daun: Material, mat_salju: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for bagian in [0, 1]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in 3:
			var y0 = 0.9 + t * 1.15
			var r = 1.7 - t * 0.42
			var h = 2.0 - t * 0.2
			var y_a = y0 if bagian == 0 else y0 + h * 0.62
			var r_a = r if bagian == 0 else r * 0.4
			for i in 9:
				var a0 = TAU * i / 9.0
				var a1 = TAU * (i + 1) / 9.0
				var p0 := Vector3(cos(a0) * r_a, y_a, sin(a0) * r_a)
				var p1 := Vector3(cos(a1) * r_a, y_a, sin(a1) * r_a)
				var top := Vector3(0, y0 + h + (0.03 if bagian else 0.0), 0)
				for v in [p0, p1, top]:
					st.add_vertex(v)
		st.generate_normals()
		st.commit(mesh)
		mesh.surface_set_material(bagian, mat_daun if bagian == 0 else mat_salju)
	return mesh

func _multi(mesh: Mesh, list: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, list[i])
	var mi := MultiMeshInstance.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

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

	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.14
	trunk.bottom_radius = 0.24
	trunk.height = 1.2
	trunk.radial_segments = 5
	trunk.rings = 0
	trunk.material = _flat(Color(0.2, 0.14, 0.1))
	var daun := _flat(Color(0.07, 0.17, 0.15))
	daun.params_cull_mode = SpatialMaterial.CULL_DISABLED
	var putih := _flat(Color(0.9, 0.93, 0.98), 0.8)
	putih.params_cull_mode = SpatialMaterial.CULL_DISABLED
	var pine := _pine_mesh(daun, putih)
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
			petak[key] = [[], []]
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(k, k, k))
		petak[key][0].append(Transform(basis, Vector3(p.x, 0.55 * k, p.y)))
		petak[key][1].append(Transform(basis, Vector3(p.x, 0, p.y)))
		jumlah += 1
	for key in petak:
		_multi(trunk, petak[key][0])
		_multi(pine, petak[key][1])

	# tiang listrik mengikuti rel (MultiMesh agar hemat)
	var tiang := _flat(Color(0.22, 0.16, 0.12))
	var kubus := CubeMesh.new()
	kubus.size = Vector3.ONE
	kubus.material = tiang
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
		_multi(kubus, balok[key])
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
		var mi := MeshInstance.new()
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _clear(pts: Array, p: Vector2, d: float) -> bool:
	for q in pts:
		if p.distance_squared_to(q) < d * d:
			return false
	return true

# ---------------------------------------------------------------- salju turun
func _snowfall() -> void:
	var m := SpatialMaterial.new()
	m.flags_unshaded = true
	m.flags_transparent = true
	m.albedo_color = Color(1, 1, 1, 0.85)
	m.params_billboard_mode = SpatialMaterial.BILLBOARD_PARTICLES
	var img := Image.new()
	img.create(16, 16, true, Image.FORMAT_RGBA8)
	img.lock()
	for y in 16:
		for x in 16:
			var d := Vector2(x - 7.5, y - 7.5).length() / 8.0
			img.set_pixel(x, y, Color(1, 1, 1, clamp((1.0 - d) * 1.6, 0.0, 1.0)))
	img.unlock()
	var tex := ImageTexture.new()
	tex.create_from_image(img, Texture.FLAG_FILTER)
	m.albedo_texture = tex
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	q.material = m
	for i in 2:
		var p := CPUParticles.new()
		p.mesh = q
		p.amount = 350
		p.lifetime = 4.5
		p.preprocess = 4.5
		p.local_coords = false
		p.emission_shape = CPUParticles.EMISSION_SHAPE_BOX
		p.direction = Vector3(0.2, -1, 0.1)
		p.spread = 12.0
		p.gravity = Vector3(0, -0.15, 0)
		p.initial_velocity = 1.5
		p.initial_velocity_random = 0.4
		p.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_salju.append(p)

# kamera: transform kamera; dalam: pemain di ruang tertutup; rangka: transform gerbong
func update_salju(kamera: Transform, dalam: bool, rangka: Transform, speed: float) -> void:
	var maju := -rangka.basis.z
	for i in 2:
		var p: CPUParticles = _salju[i]
		if dalam:
			var sisi := -1.0 if i == 0 else 1.0
			p.emission_box_extents = Vector3(5.5, 1.0, 16.0)
			p.global_transform = Transform(rangka.basis, rangka.origin + rangka.basis.x * sisi * 9.0 + Vector3(0, 5.5, 0) + maju * speed * 1.8)
		else:
			p.emission_box_extents = Vector3(12.0, 1.0, 12.0)
			var depan := -kamera.basis.z
			depan.y = 0
			p.global_transform = Transform(Basis(), kamera.origin + depan.normalized() * (4.0 if i == 0 else 16.0) + Vector3(0, 5.0, 0))

func set_night(n: float) -> void:
	for e in night_mats:
		e.mat.emission_energy = e.energy * n
