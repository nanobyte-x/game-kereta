extends Spatial
# Rangkaian Last Train: lokomotif kabin, gerbong genset, gerbong tempat tinggal.
# "Ruang kereta" = koordinat lurus sepanjang rangkaian (z ke belakang, pusat lok = 0).

const F := 1.25                      # tinggi lantai
const CARS := [
	{"nama": "kabin", "luar": "lt_lok", "z": 0.0, "dalam": 2.5, "ujung": 2.64, "bogie": [2.1, -1.75]},
	{"nama": "genset", "luar": "lt_genset", "z": 6.6, "dalam": 3.15, "ujung": 3.29, "bogie": [2.25, -2.25]},
	{"nama": "tinggal", "luar": "lt_tinggal", "z": 14.75, "dalam": 4.1, "ujung": 4.24, "bogie": [2.85, -2.85]},
]
const BATAS := [2.97, 10.2]          # batas ruang antar gerbong

var track
var mats
var aset
var vehicles := []                   # {node, offset, half, radius, bogies}
var info := []                       # data JSON tiap gerbong
var pintu_geser := []                # {node, z (ruang kereta), buka 0..1}
var pintu_samping := []              # {node, awal}
var luar_mats := []
var tuas := {}                       # nama -> node
var jarum := []
var lampu_ind := {}
var layar_vp: Viewport
var layar: Control
var head_spot: SpotLight
var glare: MeshInstance
var glare_mat: SpatialMaterial
var door_t := 0.0
var _roll := 0.0
var _blink := 0.0

func build(t, m, a, sim, font_path: String) -> void:
	track = t
	mats = m
	aset = a
	for i in CARS.size():
		var c: Dictionary = CARS[i]
		var root := Spatial.new()
		root.name = "Gerbong_" + c.nama
		add_child(root)
		var luar: Spatial = aset.model(c.luar)
		root.add_child(luar)
		luar_mats.append(mats.apply(luar, ["lamp", "lamp_red"], true))
		var dalam: Spatial = aset.dalam(c.nama)
		root.add_child(dalam)
		var data: Dictionary = aset.json(c.nama)
		info.append(data)
		var v := {"node": root, "offset": -c.z, "half": c.ujung, "radius": 0.42, "bogies": []}
		for n in aset.semua(luar):
			if n.name.begins_with("Bogie_") and n.name.find("Gandar") < 0:
				var b := {"node": n, "off": c.bogie[0] if n.name.begins_with("Bogie_Depan") else c.bogie[1], "axles": []}
				for ch in n.get_children():
					if ch.name.find("Gandar") >= 0:
						b.axles.append(ch)
				v.bogies.append(b)
		vehicles.append(v)
		for n in aset.semua(dalam):
			if n.name in ["Pintu_Depan", "Pintu_Belakang"]:
				var bidang: float = data.pintu_depan[1] if n.name == "Pintu_Depan" else data.pintu_belakang[1]
				pintu_geser.append({"node": n, "z": c.z + bidang, "buka": 0.0, "awal": n.translation})
				_kaca_ikut_pintu(dalam, n, bidang)
			elif n.name == "Pintu_Luar":
				pintu_samping.append({"node": n})
			elif n.name.begins_with("Tuas_"):
				tuas[n.name] = n
		var l := OmniLight.new()          # hanya menerangi karakter (interior sudah di-bake)
		l.translation = Vector3(0, F + 2.0, 0)
		l.omni_range = c.dalam + 1.6
		l.light_color = Color(1.0, 0.86, 0.66)
		l.light_energy = 0.75
		l.light_specular = 0.2
		l.light_cull_mask = aset.LAPIS_PEMAIN
		root.add_child(l)
	_kabin(sim, font_path)
	_lampu_depan()
	_sambungan()

# ---------------------------------------------------------------- sambungan & kaca pintu
func _relatif(n: Spatial, akar: Node) -> Transform:
	var t := n.transform
	var p := n.get_parent()
	while p != akar:
		t = p.transform * t
		p = p.get_parent()
	return t

# Kaca jendela pintu geser tergabung dalam mesh kaca ruangan, jadi dulu tertinggal
# melayang saat pintu bergeser. Pindahkan segitiganya menjadi anak pintu.
func _kaca_ikut_pintu(dalam: Spatial, pintu: Spatial, bidang: float) -> void:
	for n in aset.semua(dalam):
		if not (n is MeshInstance) or n.material_override != aset._kaca:
			continue
		var t: Transform = _relatif(n, dalam)
		var a: Array = n.mesh.surface_get_arrays(0)
		var v: PoolVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx = a[Mesh.ARRAY_INDEX]
		var total: int = idx.size() if idx else v.size()
		var tetap := PoolVector3Array()
		var pindah := PoolVector3Array()
		var ke_pintu: Transform = _relatif(pintu, dalam).affine_inverse() * t
		for i in range(0, total, 3):
			var tri := []
			var di_pintu := true
			for k in 3:
				var q: Vector3 = v[idx[i + k] if idx else i + k]
				tri.append(q)
				var w: Vector3 = t.xform(q)
				if abs(w.x) > 0.25 or abs(w.z - bidang) > 0.03 or w.y < F + 1.15 or w.y > F + 1.8:
					di_pintu = false
			for q in tri:
				if di_pintu:
					pindah.append(ke_pintu.xform(q))
				else:
					tetap.append(q)
		if pindah.size() == 0:
			continue
		n.mesh = _mesh_polos(tetap)
		var kaca := MeshInstance.new()
		kaca.mesh = _mesh_polos(pindah)
		kaca.material_override = aset._kaca
		kaca.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		pintu.add_child(kaca)

func _mesh_polos(v: PoolVector3Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.size() > 0:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

# Lorong karet tertutup antar gerbong. Tanpa ini rongga di antara dinding dalam
# dan badan luar terbuka, sehingga terlihat tembus ke langit di samping pintu.
func _sambungan() -> void:
	var mat := SpatialMaterial.new()
	mat.flags_unshaded = true
	mat.vertex_color_use_as_albedo = true
	mat.params_cull_mode = SpatialMaterial.CULL_DISABLED
	for g in [[0, 1, 2.5, 3.45], [1, 2, 9.75, 10.65]]:
		var tengah: float = (g[2] + g[3]) * 0.5
		_lorong(g[0], g[2] - CARS[g[0]].z, 1.0, tengah - g[2] + 0.06, mat)
		_lorong(g[1], g[3] - CARS[g[1]].z, -1.0, g[3] - tengah + 0.06, mat)

# z0: bidang dinding dalam (lokal gerbong), arah: ke luar gerbong
func _lorong(i: int, z0: float, arah: float, panjang: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := 0.478
	var atas := F + 2.028
	var bawah := F - 0.006
	var gelap := Color(0.055, 0.055, 0.062)
	var lipat := Color(0.095, 0.095, 0.105)
	# lipatan karet: dinding kiri-kanan & langit-langit berselang-seling
	var d := 0.0
	var n := 0
	while d < panjang:
		var e: float = min(panjang, d + 0.07)
		var w := lipat if n % 2 == 0 else gelap
		for sx in [-1.0, 1.0]:
			# sisi +x diberi celah untuk daun pintu geser
			var mulai: float = max(d, 0.12) if sx > 0 else d
			if mulai < e:
				_bidang(st, [Vector3(sx * x, bawah, z0 + arah * mulai), Vector3(sx * x, bawah, z0 + arah * e),
					Vector3(sx * x, atas, z0 + arah * e), Vector3(sx * x, atas, z0 + arah * mulai)], w)
		_bidang(st, [Vector3(-x, atas, z0 + arah * d), Vector3(x, atas, z0 + arah * d), Vector3(x, atas, z0 + arah * e), Vector3(-x, atas, z0 + arah * e)], w)
		d = e
		n += 1
	_bidang(st, [Vector3(-x, bawah, z0), Vector3(x, bawah, z0), Vector3(x, bawah, z0 + arah * panjang), Vector3(-x, bawah, z0 + arah * panjang)], gelap)
	# penutup rongga di balik dinding dalam
	var zz := z0 + arah * 0.135
	for sx in [-1.0, 1.0]:
		_bidang(st, [Vector3(sx * x, bawah, zz), Vector3(sx * 1.5, bawah, zz), Vector3(sx * 1.5, F + 2.1, zz), Vector3(sx * x, F + 2.1, zz)], gelap)
	var mi := MeshInstance.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	vehicles[i].node.add_child(mi)

func _bidang(st: SurfaceTool, p: Array, warna: Color) -> void:
	for k in [0, 1, 2, 0, 2, 3]:
		st.add_color(warna)
		st.add_vertex(p[k])

# ---------------------------------------------------------------- kabin
func _kabin(sim, font_path: String) -> void:
	var data: Dictionary = info[0]
	var kab: Spatial = vehicles[0].node
	for j in data.jarum:
		var piv := Spatial.new()
		piv.translation = _v(j.pos)
		kab.add_child(piv)
		var arm := Spatial.new()
		piv.add_child(arm)
		var mi: MeshInstance = aset.kotak(Vector3(0.095, 0.008, 0.002), _polos(Color(0.95, 0.18, 0.08)))
		mi.translation = Vector3(0.032, 0, 0.001)
		arm.add_child(mi)
		piv.add_child(aset.kotak(Vector3(0.022, 0.022, 0.006), _polos(Color(0.75, 0.75, 0.75))))
		jarum.append({"node": arm, "kunci": j.kunci, "maks": j.maks, "nilai": 0.0})
		_label_jarum(kab, piv.translation, {"kv": "kV", "bp": "BAR", "amps": "A"}.get(j.kunci, ""), font_path)
		if j.kunci == "amps":             # daerah merah di ujung skala
			for i in 4:
				var tanda := Spatial.new()
				tanda.rotation.z = -deg2rad(135.0 + (0.83 + i * 0.055) * 270.0) + PI * 2.0
				var garis: MeshInstance = aset.kotak(Vector3(0.026, 0.012, 0.001), _polos(Color(0.9, 0.12, 0.08)))
				garis.translation = Vector3(0.082, 0, 0.001)
				tanda.add_child(garis)
				piv.add_child(tanda)
	var warna := {"mesin": Color(0.2, 1, 0.35), "pintu": Color(1, 0.7, 0.1), "parkir": Color(1, 0.2, 0.1),
		"darurat": Color(1, 0.2, 0.1), "selip": Color(1, 0.7, 0.1)}
	for d in data.lampu:
		var mt := _polos(warna[d.nama].darkened(0.8))
		var mi: MeshInstance = aset.kotak(Vector3(0.028, 0.028, 0.008), mt)
		mi.translation = _v(d.pos)
		kab.add_child(mi)
		lampu_ind[d.nama] = {"mat": mt, "warna": warna[d.nama]}
	layar_vp = Viewport.new()
	layar_vp.size = Vector2(320, 240)
	layar_vp.usage = Viewport.USAGE_2D
	layar_vp.render_target_v_flip = true
	layar_vp.render_target_update_mode = Viewport.UPDATE_ONCE
	layar = Control.new()
	layar.set_script(load("res://src/Screen.gd"))
	layar.rect_size = layar_vp.size
	layar.sim = sim
	layar.font_path = font_path
	layar_vp.add_child(layar)
	add_child(layar_vp)
	var q := MeshInstance.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(data.layar.w, data.layar.h)
	q.mesh = qm
	var sm := _polos(Color.white)
	sm.albedo_texture = layar_vp.get_texture()
	q.material_override = sm
	q.translation = _v(data.layar.pos)
	kab.add_child(q)

func _polos(c: Color) -> SpatialMaterial:
	var m := SpatialMaterial.new()
	m.flags_unshaded = true
	m.albedo_color = c
	return m

func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

# posisi gagang tuas di dunia, untuk sentuhan
func knob(name: String) -> Vector3:
	var lokal: Vector3 = {"Tuas_Throttle": Vector3(0, 0.24, 0), "Tuas_Reverser": Vector3(0, 0.16, 0),
		"Tuas_Rem_Utama": Vector3(0, 0.24, 0), "Tuas_Rem_Lok": Vector3(0, 0.1, 0.05)}[name]
	return tuas[name].global_transform.xform(lokal)

func _label_jarum(induk: Spatial, pusat: Vector3, teks: String, font_path: String) -> void:
	var d := DynamicFont.new()
	d.font_data = load(font_path)
	d.size = 36
	d.use_filter = true
	d.use_mipmaps = true
	var l := Label3D.new()
	l.font = d
	l.text = teks
	l.pixel_size = 0.0008
	l.modulate = Color(0.88, 0.9, 0.92)
	l.translation = pusat + Vector3(0, -0.056, 0.002)
	induk.add_child(l)

func update_cab(sim, dt: float, over: bool) -> void:
	_blink += dt
	var k: float = min(1.0, dt * 9.0)
	for j in jarum:
		var target := 0.0
		match j.kunci:
			"kv": target = sim.rpm / 600.0 if sim.engine == 2 else 0.0
			"bp": target = sim.bp
			"amps": target = sim.amps
		j.nilai = lerp(j.nilai, target, min(1.0, dt * 7.0))
		j.node.rotation.z = -deg2rad(135.0 + clamp(j.nilai / j.maks, 0.0, 1.0) * 270.0) + PI * 2.0
	var th: Spatial = tuas["Tuas_Throttle"]
	th.rotation.x = lerp(th.rotation.x, 0.45 - sim.throttle / 8.0 * 0.9, k)
	var rv: Spatial = tuas["Tuas_Reverser"]
	rv.rotation.x = lerp(rv.rotation.x, -sim.reverser * 0.45, k)
	var tb: Spatial = tuas["Tuas_Rem_Utama"]
	tb.rotation.x = lerp(tb.rotation.x, -0.4 + sim.train_brake * 0.14, k)
	var ib: Spatial = tuas["Tuas_Rem_Lok"]
	ib.rotation.z = lerp(ib.rotation.z, sim.indep_brake * 0.55, k)
	var cepat := fmod(_blink, 0.5) < 0.25
	var keadaan := {"mesin": sim.engine == 2 or (sim.engine == 1 and cepat), "pintu": sim.doors_open,
		"parkir": sim.parking, "darurat": sim.emergency, "selip": (sim.slip or over or sim.vigilance_alarm) and cepat}
	for n in lampu_ind:
		var d: Dictionary = lampu_ind[n]
		d.mat.albedo_color = d.warna if (keadaan[n] and sim.battery) else d.warna.darkened(0.8)

func refresh_screen() -> void:
	layar.update()
	layar_vp.render_target_update_mode = Viewport.UPDATE_ONCE

# ---------------------------------------------------------------- lampu depan
func _lampu_depan() -> void:
	var loco: Spatial = vehicles[0].node
	head_spot = SpotLight.new()
	head_spot.translation = Vector3(0, 3.45, -3.6)
	head_spot.rotation_degrees = Vector3(-7, 0, 0)
	head_spot.spot_range = 120.0
	head_spot.spot_attenuation = 0.6
	head_spot.spot_angle_attenuation = 1.6
	head_spot.spot_angle = 30.0
	head_spot.light_color = Color(1.0, 0.93, 0.78)
	head_spot.light_energy = 0.0
	loco.add_child(head_spot)
	var img := Image.new()
	img.create(64, 64, true, Image.FORMAT_RGBA8)
	img.lock()
	for y in 64:
		for x in 64:
			var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
			img.set_pixel(x, y, Color(1, 1, 1, pow(clamp(1.0 - d, 0.0, 1.0), 2.2)))
	img.unlock()
	var tex := ImageTexture.new()
	tex.create_from_image(img, Texture.FLAG_FILTER)
	glare_mat = _polos(Color(1.0, 0.9, 0.65, 0.0))
	glare_mat.flags_transparent = true
	glare_mat.params_blend_mode = SpatialMaterial.BLEND_MODE_ADD
	glare_mat.params_billboard_mode = SpatialMaterial.BILLBOARD_ENABLED
	glare_mat.albedo_texture = tex
	var qm := QuadMesh.new()
	qm.size = Vector2(1.5, 1.5)
	glare = MeshInstance.new()
	glare.mesh = qm
	glare.material_override = glare_mat
	glare.translation = Vector3(0, 3.46, -2.86)
	glare.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	loco.add_child(glare)

func set_lights(head: int, night: float, pemain_dalam: bool) -> void:
	for i in luar_mats.size():
		var lm: Dictionary = luar_mats[i]
		if lm.has("lamp"):
			lm.lamp.emission_energy = [0.0, 1.2, 3.0][head] if i == 0 else 0.3 + night
		if lm.has("lamp_red"):
			lm.lamp_red.emission_energy = 1.2 if (head > 0 or i == 2) else 0.2
	head_spot.light_energy = [0.0, 2.2, 4.5][head] * (0.2 + night)
	head_spot.visible = head > 0
	glare_mat.albedo_color.a = [0.0, 0.45, 0.85][head] * (0.25 + 0.75 * night)
	glare.visible = head > 0 and not pemain_dalam

# ---------------------------------------------------------------- pintu
func update_pintu(samping_buka: bool, pemain_z, dt: float) -> void:
	# pintu geser antar gerbong membuka sendiri bila pemain mendekat
	for p in pintu_geser:
		var dekat: bool = pemain_z != null and abs(pemain_z - p.z) < 1.25
		p.buka = move_toward(p.buka, 1.0 if dekat else 0.0, dt / 0.45)
		var k: float = p.buka * p.buka * (3.0 - 2.0 * p.buka)
		p.node.translation = p.awal + Vector3(0.96 * k, 0, 0)
	door_t = move_toward(door_t, 1.0 if samping_buka else 0.0, dt / 1.3)
	var kk := door_t * door_t * (3.0 - 2.0 * door_t)
	for d in pintu_samping:
		d.node.rotation.y = kk * PI * 0.55      # membuka ke arah luar

# ---------------------------------------------------------------- gerak
func update_train(s: float, speed: float, dt: float) -> void:
	_roll += speed * dt
	for v in vehicles:
		var sc: float = s + v.offset
		var pf: Vector3 = track.pos(sc + v.half)
		var pr: Vector3 = track.pos(sc - v.half)
		var f := (pf - pr).normalized()
		var r := f.cross(Vector3.UP).normalized()
		var u := r.cross(f).normalized()
		var body := Transform(Basis(r, u, -f), (pf + pr) * 0.5)
		v.node.transform = body
		for b in v.bogies:
			var t: Transform = track.xform(sc + b.off)
			var local := body.basis.inverse() * (-t.basis.z)
			b.node.rotation.y = atan2(-local.x, -local.z)
			for a in b.axles:
				a.rotation.x = -fposmod(_roll / v.radius, TAU)

# ---------------------------------------------------------------- ruang kereta
func car_of(z: float) -> int:
	if z < BATAS[0]:
		return 0
	return 1 if z < BATAS[1] else 2

# titik ruang kereta -> dunia
func to_world(p: Vector3) -> Vector3:
	var i := car_of(p.z)
	return vehicles[i].node.global_transform.xform(Vector3(p.x, p.y, p.z - CARS[i].z))

func heading(i: int) -> float:
	var f: Vector3 = -vehicles[i].node.global_transform.basis.z
	return atan2(-f.x, -f.z)

# kotak tabrakan dalam ruang kereta: [x0, x1, z0, z1]
func tembok() -> Array:
	var r := []
	for i in CARS.size():
		var cz: float = CARS[i].z
		for b in info[i].tembok:
			r.append([b[0], b[1], b[2] + cz, b[3] + cz])
	for g in [[2.5, 3.45], [9.75, 10.65]]:       # sambungan antar gerbong
		r.append([-2.0, -0.5, g[0] + 0.1, g[1] - 0.1])
		r.append([0.5, 2.0, g[0] + 0.1, g[1] - 0.1])
	return r

# rentang z pintu samping (ruang kereta)
func pintu_luar_z() -> Array:
	var r := []
	for i in 2:
		var d: Dictionary = info[i].pintu_luar
		r.append([d.z0 + CARS[i].z, d.z1 + CARS[i].z])
	return r
