extends Spatial
# Membangun rel, balas, tanah, stasiun, sinyal, pohon. Dipotong per 24 m agar ringan.

const CHUNK := 24.0
var track
var mats
var chunks := []                # {pos, rail, sleepers, stones}
var signals := []               # {s, red, green}
var draw_far := 420.0
var draw_sleeper := 170.0
var draw_stone := 42.0
var night_mats := []             # {mat, color, energy}: menyala saat malam
var night_nodes := []            # hanya terlihat saat malam
var _pool_mat: SpatialMaterial

func build(t, m) -> void:
	track = t
	mats = m
	var sleeper_mesh := _mesh_of("res://assets/models/bantalan_unit.glb")
	var stone_meshes := []
	for i in 3:
		stone_meshes.append(_mesh_of("res://assets/models/batu_%d.glb" % i))
	var n := int(ceil(track.length / CHUNK))
	var step: float = track.length / n
	for i in n:
		_chunk(i * step, step, i, sleeper_mesh, stone_meshes)
	_ground()
	for st in track.stations:
		_station(st)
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

func _commit(st: SurfaceTool, mat: Material, tangents := true) -> ArrayMesh:
	if tangents:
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
		# balas
		var xs := []
		for s in [sa, sb]:
			var t: Transform = track.xform(s)
			var r := Vector3(t.basis.x.x, 0, t.basis.x.z).normalized()
			var hh: float = track.height(s)
			var top_y := hh + 0.29
			var toe := 1.25 + (top_y + 0.02) / 0.527
			var c := Vector3(t.origin.x, 0, t.origin.z) - mid
			xs.append([c - r * toe + Vector3(0, -0.02, 0), c - r * 1.25 + Vector3(0, top_y, 0),
				c + r * 1.25 + Vector3(0, top_y, 0), c + r * toe + Vector3(0, -0.02, 0), toe])
		var us := [-1.0, 0.0, 2.08, 3.08]
		for k in 3:
			var a: Vector3 = xs[0][k]
			var b: Vector3 = xs[0][k + 1]
			var c: Vector3 = xs[1][k + 1]
			var d: Vector3 = xs[1][k]
			var v0 = sa / 1.2
			var v1 = sb / 1.2
			quad(base, [a, b, c, d], [Vector2(us[k], v0), Vector2(us[k + 1], v0), Vector2(us[k + 1], v1), Vector2(us[k], v1)],
				Vector3.ZERO, Color(0.95, 0.95, 0.95))
	var rail_nodes := []
	for pair in [[rust, "rust"], [shine, "shine"], [base, "ground"]]:
		var mi := MeshInstance.new()
		mi.mesh = _commit(pair[0], mats.shared(pair[1]))
		mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
		rail_nodes.append(mi)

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

	# batu balas
	var st_root := Spatial.new()
	node.add_child(st_root)
	var per := int(len_ / 1.2)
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

# ---------------------------------------------------------------- lampu malam
func _glow(color: Color, base: Color, energy: float) -> SpatialMaterial:
	var m := _flat(base, 0.4)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy = 0.0
	night_mats.append({"mat": m, "energy": energy})
	return m

# genangan cahaya di lantai (jauh lebih ringan daripada lampu asli)
func _pool(parent: Node, pos: Vector3, size: Vector2) -> void:
	if not _pool_mat:
		var img := Image.new()
		img.create(64, 64, true, Image.FORMAT_RGBA8)
		img.lock()
		for y in 64:
			for x in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
				img.set_pixel(x, y, Color(1, 1, 1, pow(clamp(1.0 - d, 0.0, 1.0), 1.6)))
		img.unlock()
		var tex := ImageTexture.new()
		tex.create_from_image(img)
		_pool_mat = SpatialMaterial.new()
		_pool_mat.flags_unshaded = true
		_pool_mat.flags_transparent = true
		_pool_mat.params_blend_mode = SpatialMaterial.BLEND_MODE_ADD
		_pool_mat.albedo_texture = tex
		_pool_mat.albedo_color = Color(1.0, 0.78, 0.45, 0.32)
	var mi := MeshInstance.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = _pool_mat
	mi.translation = pos
	mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	parent.add_child(mi)
	night_nodes.append(mi)

func set_night(n: float) -> void:
	for e in night_mats:
		e.mat.emission_energy = e.energy * n
	for node in night_nodes:
		node.visible = n > 0.2

# ---------------------------------------------------------------- lingkungan
func _flat(color: Color, rough := 0.95, metal := 0.0) -> SpatialMaterial:
	var m := SpatialMaterial.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m

func box(parent: Node, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance:
	var mi := MeshInstance.new()
	var b := CubeMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.translation = pos
	parent.add_child(mi)
	return mi

func _ground() -> void:
	var noise := OpenSimplexNoise.new()
	noise.seed = 4
	noise.period = 18.0
	noise.octaves = 4
	var img := noise.get_seamless_image(256)
	img.convert(Image.FORMAT_RGB8)
	img.lock()
	for y in 256:
		for x in 256:
			var v: float = img.get_pixel(x, y).r
			img.set_pixel(x, y, Color(0.22, 0.30, 0.12).linear_interpolate(Color(0.45, 0.42, 0.22), clamp((v - 0.35) * 2.2, 0.0, 1.0)))
	img.unlock()
	img.generate_mipmaps()
	var tex := ImageTexture.new()
	tex.create_from_image(img)
	var m := _flat(Color.white)
	m.albedo_texture = tex
	m.uv1_scale = Vector3(120, 120, 1)
	var plane := MeshInstance.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2400, 2400)
	pm.subdivide_width = 7
	pm.subdivide_depth = 7
	plane.mesh = pm
	plane.material_override = m
	plane.layers = 2            # lampu kecil (kabin, stasiun, gerbong) tidak perlu menggambar ulang tanah
	plane.translation = track.pos(track.length * 0.37) * Vector3(1, 0, 1) + Vector3(0, -0.03, 0)
	add_child(plane)

func _label(parent: Node, text: String, pos: Vector3, yaw: float, size: Vector2, bg: Color, fg: Color) -> void:
	var vp := Viewport.new()
	vp.size = Vector2(512, 512.0 * size.y / size.x)
	vp.usage = Viewport.USAGE_2D
	vp.render_target_v_flip = true
	vp.render_target_update_mode = Viewport.UPDATE_ONCE
	var cr := ColorRect.new()
	cr.color = bg
	cr.rect_size = vp.size
	vp.add_child(cr)
	var lb := Label.new()
	var f := DynamicFont.new()
	f.font_data = load("res://assets/font/DejaVuSans-Bold.ttf")
	f.size = int(vp.size.y * 0.55)
	while f.get_string_size(text).x > vp.size.x * 0.92 and f.size > 10:
		f.size -= 4
	lb.add_font_override("font", f)
	lb.add_color_override("font_color", fg)
	lb.text = text
	lb.align = Label.ALIGN_CENTER
	lb.valign = Label.VALIGN_CENTER
	lb.rect_size = vp.size
	vp.add_child(lb)
	parent.add_child(vp)
	var q := MeshInstance.new()
	var qm := QuadMesh.new()
	qm.size = size
	q.mesh = qm
	var m := SpatialMaterial.new()
	m.flags_unshaded = true
	m.albedo_texture = vp.get_texture()
	q.material_override = m
	q.translation = pos
	q.rotation.y = yaw
	parent.add_child(q)

func _station(st: Dictionary) -> void:
	var root := Spatial.new()
	root.name = "Stasiun_" + st.name
	var t: Transform = track.xform(st.s)
	t.origin.y = track.height(st.s)
	root.transform = t              # -z = arah maju, peron di kiri (-x)
	add_child(root)
	var concrete := _flat(Color(0.55, 0.53, 0.5))
	var yellow := _flat(Color(0.95, 0.75, 0.1), 0.6)
	var steel := _flat(Color(0.2, 0.24, 0.3), 0.5, 0.4)
	var roof := _flat(Color(0.55, 0.16, 0.1), 0.7)
	var wall := _flat(Color(0.85, 0.8, 0.68))
	var glass := _glow(Color(1.0, 0.76, 0.42), Color(0.08, 0.12, 0.16), 1.1)
	var bulb := _glow(Color(1.0, 0.86, 0.6), Color(0.75, 0.72, 0.65), 2.2)
	# peron sepanjang rangkaian: dari depan lok (+8) sampai gerbong terakhir (-52)
	var zc := 22.0
	box(root, Vector3(4.0, 1.0, 66.0), Vector3(-3.75, 0.5, zc), concrete)
	box(root, Vector3(0.25, 0.02, 66.0), Vector3(-1.95, 1.01, zc), yellow)
	for i in 9:
		var z = zc - 28.0 + i * 7.0
		box(root, Vector3(0.18, 3.0, 0.18), Vector3(-4.3, 2.5, z), steel)
		box(root, Vector3(0.9, 0.45, 2.0), Vector3(-5.2, 1.25, z + 2.5), _flat(Color(0.35, 0.22, 0.12)))
	for i in 9:
		var z = zc - 28.0 + i * 7.0
		box(root, Vector3(0.5, 0.08, 0.9), Vector3(-3.9, 3.98, z), bulb)
		_pool(root, Vector3(-3.6, 1.03, z), Vector2(4.6, 6.5))
	for z in [2.0, 26.0]:                # lampu nyata sedikit saja, hanya malam
		var lamp := OmniLight.new()
		lamp.translation = Vector3(-3.0, 3.5, z)
		lamp.omni_range = 13.0
		lamp.light_cull_mask = 1
		lamp.light_color = Color(1.0, 0.82, 0.55)
		lamp.light_energy = 1.3
		lamp.visible = false
		root.add_child(lamp)
		night_nodes.append(lamp)
	var rf := box(root, Vector3(4.6, 0.14, 62.0), Vector3(-4.0, 4.1, zc), roof)
	rf.rotation.z = -0.08
	var ceil_ := box(root, Vector3(4.5, 0.03, 61.8), Vector3(-4.0, 4.015, zc), _flat(Color(0.62, 0.6, 0.55)))
	ceil_.rotation.z = -0.08
	box(root, Vector3(5.0, 4.2, 16.0), Vector3(-8.5, 2.1, zc), wall)
	box(root, Vector3(5.8, 0.3, 17.0), Vector3(-8.5, 4.35, zc), roof)
	for i in 5:
		box(root, Vector3(0.06, 1.3, 1.7), Vector3(-5.97, 2.2, zc - 6.0 + i * 3.0), glass)
	_label(root, "STASIUN " + st.name.to_upper(), Vector3(-5.9, 3.55, zc), PI / 2.0, Vector2(9.0, 0.8), Color(0.05, 0.12, 0.3), Color.white)
	for z in [-6.0, 48.0]:
		_label(root, st.name.to_upper(), Vector3(-3.3, 3.0, z), 0.0, Vector2(2.6, 0.6), Color(0.05, 0.12, 0.3), Color.white)
	# tanda berhenti: tepat di samping kabin depan saat posisi pas
	box(root, Vector3(0.09, 2.2, 0.09), Vector3(2.2, 1.1, -7.6), steel)
	_label(root, "STOP", Vector3(2.2, 2.5, -7.55), 0.0, Vector2(0.9, 0.55), Color(0.85, 0.08, 0.05), Color.white)
	# sinyal berangkat
	var ss: float = st.s + 16.0
	var ts: Transform = track.xform(ss)
	ts.origin.y = track.height(ss)
	var sig := Spatial.new()
	sig.transform = ts
	add_child(sig)
	box(sig, Vector3(0.14, 4.6, 0.14), Vector3(2.4, 2.3, 0), steel)
	box(sig, Vector3(0.5, 1.1, 0.3), Vector3(2.4, 4.7, 0), _flat(Color(0.03, 0.03, 0.03)))
	var lamps := []
	for i in 2:
		var col := Color(1, 0.08, 0.03) if i == 0 else Color(0.1, 1.0, 0.3)
		var mi := MeshInstance.new()
		var sp := SphereMesh.new()
		sp.radius = 0.16
		sp.height = 0.32
		sp.radial_segments = 12
		sp.rings = 6
		mi.mesh = sp
		var m := _flat(col.darkened(0.8), 0.3)
		m.emission_enabled = true
		m.emission = col
		m.emission_energy = 0.0
		mi.material_override = m
		mi.translation = Vector3(2.4, 4.98 - i * 0.55, 0.15)
		sig.add_child(mi)
		lamps.append(m)
	signals.append({"s": ss, "red": lamps[0], "green": lamps[1], "open": false, "name": st.name})
	set_signal(signals.size() - 1, false)

func set_signal(i: int, open: bool) -> void:
	var g: Dictionary = signals[i]
	g.open = open
	g.red.emission_energy = 0.0 if open else 2.5
	g.green.emission_energy = 2.5 if open else 0.0

func _scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	# rambu batas kecepatan di awal tiap zona
	var prev: int = track.speed_limit(0.0)
	var s := 0.0
	var steel := _flat(Color(0.3, 0.3, 0.32), 0.5, 0.3)
	while s < track.length:
		var lim: int = track.speed_limit(s)
		if lim != prev:
			var t: Transform = track.xform(s)
			t.origin.y = track.height(s)
			var p := Spatial.new()
			p.transform = t
			add_child(p)
			box(p, Vector3(0.08, 2.4, 0.08), Vector3(2.6, 1.2, 0), steel)
			_label(p, str(lim), Vector3(2.6, 2.7, 0.05), 0.0, Vector2(0.75, 0.75), Color(0.97, 0.97, 0.93), Color(0.8, 0.05, 0.02))
			prev = lim
		s += 4.0

	# titik lintasan untuk menjauhkan pohon/rumah dari rel
	var pts := []
	s = 0.0
	while s < track.length:
		var p: Vector3 = track.pos(s)
		pts.append(Vector2(p.x, p.z))
		s += 6.0

	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.16
	trunk.bottom_radius = 0.24
	trunk.height = 2.2
	trunk.radial_segments = 5
	trunk.rings = 0
	trunk.material = _flat(Color(0.25, 0.17, 0.1))
	var crown := SphereMesh.new()
	crown.radius = 1.7
	crown.height = 3.4
	crown.radial_segments = 8
	crown.rings = 4
	crown.material = _flat(Color(0.13, 0.27, 0.09))
	var centre: Vector3 = track.pos(track.length * 0.37)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var spots := []
			var tries := 0
			while spots.size() < 90 and tries < 600:
				tries += 1
				var p := Vector2(centre.x + sx * rng.randf_range(0, 460), centre.z + sz * rng.randf_range(0, 460))
				if _clear(pts, p, 13.0):
					spots.append([p, rng.randf_range(0.7, 1.5)])
			for part in [[trunk, 1.1], [crown, 3.2]]:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = part[0]
				mm.instance_count = spots.size()
				for i in spots.size():
					var k: float = spots[i][1]
					mm.set_instance_transform(i, Transform(Basis().scaled(Vector3(k, k, k)),
						Vector3(spots[i][0].x, part[1] * k, spots[i][0].y)))
				var mi := MultiMeshInstance.new()
				mi.multimesh = mm
				mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
				add_child(mi)

	var walls := [_flat(Color(0.82, 0.74, 0.6)), _flat(Color(0.6, 0.72, 0.75)), _flat(Color(0.85, 0.85, 0.8))]
	var roofs := [_flat(Color(0.5, 0.18, 0.1)), _flat(Color(0.3, 0.3, 0.33))]
	var window := _glow(Color(1.0, 0.72, 0.36), Color(0.16, 0.18, 0.22), 1.3)
	var placed := 0
	var guard := 0
	while placed < 26 and guard < 400:
		guard += 1
		var p: Vector3 = track.pos(rng.randf_range(0, track.length))
		var q := Vector2(p.x + rng.randf_range(-45, 45), p.z + rng.randf_range(-45, 45))
		if not _clear(pts, q, 17.0):
			continue
		var h := Spatial.new()
		h.translation = Vector3(q.x, 0, q.y)
		h.rotation.y = rng.randi_range(0, 3) * PI / 2.0
		add_child(h)
		box(h, Vector3(5, 3, 6), Vector3(0, 1.5, 0), walls[placed % 3])
		var r := MeshInstance.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(5.8, 1.8, 6.6)
		r.mesh = pm
		r.material_override = roofs[placed % 2]
		r.translation = Vector3(0, 3.9, 0)
		h.add_child(r)
		box(h, Vector3(1.0, 2.0, 0.06), Vector3(-1.0, 1.0, 3.02), roofs[1])
		box(h, Vector3(1.4, 1.0, 0.06), Vector3(1.2, 1.7, 3.02), window)
		box(h, Vector3(0.06, 1.0, 1.4), Vector3(2.52, 1.7, -0.8), window)
		placed += 1

func _clear(pts: Array, p: Vector2, d: float) -> bool:
	for q in pts:
		if p.distance_squared_to(q) < d * d:
			return false
	return true
