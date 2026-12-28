extends Spatial
# Pemain: jalan di dalam kereta & di luar, naik/turun lewat pintu samping,
# kamera orang pertama / ketiga, karakter beranimasi, dan cermin.

const F := 1.25
const RADIUS := 0.25
const MATA := 1.55
const Barang := preload("res://src/Barang.gd")

var train
var world
var barang
var sim
var aset
var track

var dalam := true                  # true: pos = koordinat rangkaian; false: koordinat dunia
var duduk := false
var pos := Vector3(0.0, F, 15.6)
var yaw := 0.0                     # arah pandang; di kereta relatif terhadap gerbong
var pitch := -0.18
var tp := false
var orbit_yaw := 2.45
var orbit_pitch := 0.2
var orbit_dist := 24.0
var fov := 70.0
var cam: Camera
var model: Spatial
var label_nama: Label3D
var _nama_ya := true
var anim: AnimationPlayer
var _hadap := 0.0
var _langkah := 0.0
var _gerak := 0.0                  # kecepatan jalan saat ini
var _duduk_pose := false
var cermin_vp: Viewport
var cermin_cam: Camera
var cermin_quad: MeshInstance
var cermin_aktif := true
var peringatan_t := 0.0

signal pesan(teks)
signal langkah()

func setup(t, w, b, s, a, tr) -> void:
	train = t
	world = w
	barang = b
	sim = s
	aset = a
	track = tr
	cam = Camera.new()
	cam.near = 0.05
	cam.far = 900.0
	add_child(cam)
	cam.current = true
	_model()
	_cermin()

func _model() -> void:
	model = (load("res://assets/karakter/character.glb") as PackedScene).instance() as Spatial
	add_child(model)
	for n in aset.semua(model):
		if n is VisualInstance:
			n.layers = aset.LAPIS_PEMAIN
		if n is GeometryInstance:
			n.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		if n is MeshInstance:
			_tekstur(n.mesh)
		if n is AnimationPlayer:
			anim = n
	if anim:
		for nm in ["idle", "walk", "run"]:
			if anim.has_animation(nm):
				anim.get_animation(nm).loop = true
		anim.playback_default_blend_time = 0.2
		anim.play("idle")
	var d := DynamicFont.new()
	d.font_data = load("res://assets/font/Inter-Bold.otf")
	d.size = 48
	d.outline_size = 5
	d.outline_color = Color(0.0, 0.05, 0.12, 0.9)
	d.use_filter = true
	label_nama = Label3D.new()
	label_nama.font = d
	label_nama.pixel_size = 0.0027
	label_nama.layers = aset.LAPIS_PEMAIN
	label_nama.visible = false
	add_child(label_nama)

# nama di atas karakter (hanya terlihat di kamera orang ketiga)
func nama_tampil(ya: bool, teks: String) -> void:
	_nama_ya = ya
	label_nama.text = teks

# kecepatan jalan sekarang, untuk suara langkah
func laju() -> float:
	return 0.0 if duduk else _gerak

# tekstur karakter disimpan terpisah dari model (lihat tools/ringankan_karakter.py)
func _tekstur(mesh: Mesh) -> void:
	for i in mesh.get_surface_count():
		var mat = mesh.surface_get_material(i)
		if not (mat is SpatialMaterial):
			continue
		var bagian: String = mat.resource_name.trim_prefix("M_")
		var alamat := "res://assets/karakter/" + bagian
		mat.albedo_texture = load(alamat + "_Color.jpg")
		mat.normal_enabled = true
		mat.normal_texture = load(alamat + "_Normal.jpg")

# ---------------------------------------------------------------- rangka acuan
func mobil() -> int:
	return train.car_of(pos.z)

# transform dari koordinat pemain ke dunia
func rangka() -> Transform:
	if not dalam:
		return Transform()
	var i := mobil()
	return train.vehicles[i].node.global_transform * Transform(Basis(), Vector3(0, 0, -train.CARS[i].z))

func dunia() -> Vector3:
	return rangka().xform(pos)

func maju() -> Vector3:
	return Vector3(-sin(yaw), 0, -cos(yaw))

func pintu_terbuka() -> bool:
	return train.door_t > 0.75

# ---------------------------------------------------------------- jalan
func gerak(joy: Vector2, lari: bool, dt: float) -> void:
	peringatan_t = max(0.0, peringatan_t - dt)
	if duduk:
		_gerak = 0.0
		return
	var kuat: float = min(1.0, joy.length())
	var arah := Vector3.ZERO
	if kuat > 0.08:
		var f := maju()
		var r := Vector3(-f.z, 0, f.x)
		arah = (r * joy.x - f * joy.y).normalized()
	var v := (4.3 if lari else 1.5) * kuat
	_gerak = v if arah != Vector3.ZERO else 0.0
	var d := arah * v * dt
	if dalam:
		_jalan_dalam(d)
	else:
		_jalan_luar(d, dt)
	_langkah += d.length()
	if _langkah > (1.0 if lari else 0.72):
		_langkah = 0.0
		emit_signal("langkah")

func _dorong(p: Vector2, b: Dictionary) -> Vector2:
	var q: Vector2 = Barang.putar(p - b.c, -b.yaw)
	var h: Vector2 = b.h
	if abs(q.x) < h.x and abs(q.y) < h.y:             # pusat di dalam kotak
		var px := h.x - abs(q.x)
		var py := h.y - abs(q.y)
		if px < py:
			q.x = (h.x + RADIUS) * (1.0 if q.x >= 0 else -1.0)
		else:
			q.y = (h.y + RADIUS) * (1.0 if q.y >= 0 else -1.0)
	else:
		var c := Vector2(clamp(q.x, -h.x, h.x), clamp(q.y, -h.y, h.y))
		var s := q - c
		var j := s.length()
		if j >= RADIUS or j < 0.0001:
			return p
		q = c + s / j * RADIUS
	return b.c + Barang.putar(q, b.yaw)

# kotak barang yang menghalangi jalan
func _halangan(ruang: String, lantai: float) -> Array:
	var r := []
	for it in barang.daftar:
		if it.ruang != ruang or aset.benda_info[it.kind].jenis == "alas":
			continue
		var b: Dictionary = barang.kotak(it)
		if b.y1 > lantai + 0.2 and b.y0 < lantai + 1.3:
			r.append(b)
	return r

func _jalan_dalam(d: Vector3) -> void:
	var kotak := []
	for w in train.tembok():
		kotak.append(Barang.kotak_tembok(w))
	var pintu: Array = train.pintu_luar_z()
	if not pintu_terbuka():
		for pz in pintu:
			kotak.append(Barang.kotak_tembok([-1.7, -1.5, pz[0], pz[1]]))
	kotak += _halangan("kereta", F)
	var p := Vector2(pos.x, pos.z)
	for langkah_ke in 2:
		p += Vector2(d.x, d.z) * 0.5
		for ulang in 2:
			for b in kotak:
				p = _dorong(p, b)
	pos = Vector3(p.x, F, p.y)
	if pos.x < -1.56 and pintu_terbuka():             # turun
		for pz in pintu:
			if pos.z > pz[0] and pos.z < pz[1]:
				_turun()
				return
	pos.x = clamp(pos.x, -1.6, 1.3)

func _turun() -> void:
	if abs(sim.speed) > 0.1:
		return
	var i := mobil()
	var t := rangka()
	var keluar = t.xform(Vector3(-1.98, F, pos.z))
	yaw += train.heading(i)
	orbit_yaw = yaw
	pos = keluar
	dalam = false

func _naik(i: int, lokal: Vector3) -> void:
	dalam = true
	pos = Vector3(-1.2, F, lokal.z + train.CARS[i].z)
	yaw -= train.heading(i)

func _jalan_luar(d: Vector3, dt: float) -> void:
	# naik lewat pintu samping
	if pintu_terbuka():
		for i in 2:
			var t: Transform = train.vehicles[i].node.global_transform
			var lokal = t.affine_inverse().xform(pos + d)
			var pz: Dictionary = train.info[i].pintu_luar
			if lokal.z > pz.z0 + 0.1 and lokal.z < pz.z1 - 0.1 and lokal.x > -1.92 and lokal.x < -1.0 \
					and t.basis.inverse().xform(d).x > 0.001 and abs(pos.y - t.origin.y - F) < 2.3:
				_naik(i, lokal)
				return
	var s: float = sim.distance
	var st: int = world.stasiun_dekat(s, 90.0)
	var kotak_st := []
	var t_st := Transform()
	var yaw_st := 0.0
	if st >= 0:
		t_st = world.stasiun[st].node.global_transform
		var f := -t_st.basis.z
		yaw_st = atan2(-f.x, -f.z)
		for w in world.tembok_stasiun(st):
			kotak_st.append(Barang.kotak_tembok(w))
		kotak_st += _halangan("s%d" % st, F)
		kotak_st += _halangan("s%d" % st, -0.55)
	var kotak_dunia := _halangan("dunia", pos.y)
	var awal := pos
	for sumbu in [Vector3(d.x, 0, 0), Vector3(0, 0, d.z)]:
		var baru: Vector3 = pos + sumbu
		# badan kereta
		for i in train.CARS.size():
			var t: Transform = train.vehicles[i].node.global_transform
			var lokal = t.affine_inverse().xform(baru)
			var bukaan := false
			if i < 2 and pintu_terbuka():
				var pz: Dictionary = train.info[i].pintu_luar
				bukaan = lokal.x < 0.0 and lokal.z > pz.z0 + 0.05 and lokal.z < pz.z1 - 0.05
			if not bukaan:
				var q := _dorong(Vector2(lokal.x, lokal.z), Barang.kotak_tembok([-1.66, 1.66, -train.CARS[i].ujung - 0.06, train.CARS[i].ujung + 0.06]))
				if q != Vector2(lokal.x, lokal.z):
					var w = t.xform(Vector3(q.x, lokal.y, q.y))
					baru.x = w.x
					baru.z = w.z
		if st >= 0:
			var lokal: Vector3 = t_st.affine_inverse().xform(baru)
			var q := Vector2(lokal.x, lokal.z)
			for b in kotak_st:
				q = _dorong(q, b)
			if q != Vector2(lokal.x, lokal.z):
				var w: Vector3 = t_st.xform(Vector3(q.x, lokal.y, q.y))
				baru.x = w.x
				baru.z = w.z
		var q2 := Vector2(baru.x, baru.z)
		for b in kotak_dunia:
			q2 = _dorong(q2, b)
		baru.x = q2.x
		baru.z = q2.y
		# tidak bisa memanjat tepi tinggi, juga tidak jatuh dari tepi peron
		var lantai_baru: float = world.lantai(baru, s)
		if lantai_baru - pos.y < 0.45 and lantai_baru - world.lantai(pos, s) > -0.6:
			pos = baru
	# jangan menjauh dari kereta (badai)
	var pusat: Vector3 = train.vehicles[1].node.global_transform.origin
	if Vector2(pos.x - pusat.x, pos.z - pusat.z).length() > 45.0:
		pos = awal
		if peringatan_t <= 0.0:
			peringatan_t = 4.0
			emit_signal("pesan", tr("Badai terlalu dingin. Jangan jauh-jauh dari kereta"))
	var lt: float = world.lantai(pos, s)
	pos.y = move_toward(pos.y, lt, (5.0 if lt < pos.y else 3.0) * dt)

# ---------------------------------------------------------------- pandang
func pandang(rel: Vector2, peka: float) -> void:
	if duduk and tp:
		orbit_yaw -= rel.x * 0.006 * peka
		orbit_pitch = clamp(orbit_pitch + rel.y * 0.004 * peka, -0.02, 1.2)
		return
	yaw -= rel.x * 0.0045 * peka              # geser kanan = pandangan ke kanan
	pitch = clamp(pitch - rel.y * 0.0045 * peka, -1.25, 1.1)
	if duduk:
		yaw = clamp(yaw, -2.3, 2.3)
	else:
		yaw = wrapf(yaw, -PI, PI)

func zoom(k: float) -> void:
	if duduk and tp:
		orbit_dist = clamp(orbit_dist * k, 9.0, 70.0)
	else:
		fov = clamp(fov * k, 40.0, 82.0)

func update_kamera(dt: float) -> void:
	var t := rangka()
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	cam.fov = fov
	var tampak := true
	if duduk:
		var mata: Array = train.info[0].mata
		if tp:
			var loco: Transform = train.vehicles[0].node.global_transform
			var fokus: Vector3 = train.vehicles[1].node.global_transform.xform(Vector3(0, 2.2, -1.0))
			var f := -loco.basis.z
			var a := atan2(-f.x, -f.z) + orbit_yaw
			var off := Vector3(sin(a) * cos(orbit_pitch), sin(orbit_pitch), cos(a) * cos(orbit_pitch)) * orbit_dist
			var p: Vector3 = fokus + off
			p.y = max(p.y, track.height(sim.distance) + 1.2)
			cam.look_at_from_position(p, fokus, Vector3.UP)
		else:
			var basis: Basis = t.basis * b
			cam.global_transform = Transform(basis, t.xform(Vector3(mata[0], mata[1], mata[2])))
	elif tp:
		var kepala := pos + Vector3(0, 1.5, 0)
		var belakang := b.z
		var kanan := b.x
		var jauh := 1.9 if dalam else 3.6
		var p := kepala
		var i := 0
		while i * 0.1 < jauh:
			i += 1
			var q: Vector3 = kepala + belakang * (i * 0.1) + kanan * min(i * 0.04, 0.28)
			if _kamera_kena(q):
				break
			p = q
		cam.global_transform = Transform(t.basis * b, t.xform(p))
		tampak = p.distance_to(kepala) > 0.45
	else:
		var goyang := sin(_langkah * 8.7) * 0.012 if _gerak > 0.1 else 0.0
		cam.global_transform = Transform(t.basis * b, t.xform(pos + Vector3(0, MATA + goyang, 0)))
	cam.cull_mask = 0xFFFFF if tp else (0xFFFFF & ~aset.LAPIS_PEMAIN)
	_update_model(t, tampak, dt)
	label_nama.visible = _nama_ya and tp and model.visible
	if label_nama.visible:
		# menghadap layar; billboard bawaan tampil terbalik di viewport yang di-v_flip
		label_nama.global_transform = Transform(cam.global_transform.basis,
			model.global_transform.origin + Vector3(0, 1.55 if duduk else 1.9, 0))

func _kamera_kena(q: Vector3) -> bool:
	if dalam:
		if abs(q.x) > 1.4 or q.y > F + 2.3 or q.y < F + 0.25:
			return true
		for w in train.tembok():
			if q.x > w[0] - 0.08 and q.x < w[1] + 0.08 and q.z > w[2] - 0.08 and q.z < w[3] + 0.08:
				return true
		return false
	if q.y < world.lantai(q, sim.distance) + 0.2:
		return true
	for i in train.CARS.size():
		var l: Vector3 = train.vehicles[i].node.global_transform.affine_inverse().xform(q)
		if abs(l.x) < 1.75 and abs(l.z) < train.CARS[i].ujung + 0.1 and l.y < 4.3:
			return true
	return false

# tekuk kaki & lengan untuk duduk di kursi (model tidak membawa animasi duduk)
const POSE_DUDUK := {"LeftUpperLeg": -86.0, "RightUpperLeg": -86.0, "LeftLowerLeg": 84.0, "RightLowerLeg": 84.0,
	"LeftUpperArm": -38.0, "RightUpperArm": -38.0, "LeftLowerArm": -48.0, "RightLowerArm": -48.0}

func _pose_duduk(ya: bool) -> void:
	if _duduk_pose == ya:
		return
	_duduk_pose = ya
	var rangka_tulang: Skeleton = model.get_node("Armature/Skeleton")
	if anim:
		anim.stop(true)
	for i in rangka_tulang.get_bone_count():
		rangka_tulang.set_bone_pose(i, Transform())
		var nama: String = rangka_tulang.get_bone_name(i)
		var sudut: float = POSE_DUDUK.get(nama, 0.0) if ya else 0.0
		rangka_tulang.set_bone_custom_pose(i, Transform(Basis(Vector3.RIGHT, deg2rad(sudut)), Vector3.ZERO))
	var tas: Spatial = rangka_tulang.get_node("Backpack")      # menembus sandaran kursi
	tas.visible = not ya
	if not ya and anim:
		anim.play("idle")

func _update_model(t: Transform, tampak: bool, dt: float) -> void:
	_pose_duduk(duduk)
	if duduk:
		model.visible = tp
		var k: Array = train.info[0].kursi
		var alas := Vector3(k[0], k[1] + 0.02, k[2] + 0.04)
		model.global_transform = train.vehicles[0].node.global_transform \
			* Transform(Basis(Vector3.UP, PI).scaled(Vector3(0.92, 0.92, 0.92)), alas)
		_hadap = PI
		return
	model.visible = tampak
	var target := yaw + PI                     # model menghadap +Z
	_hadap = lerp_angle(_hadap, target, min(1.0, dt * 12.0))
	var p := pos
	if not tp:
		p -= maju() * 0.12                     # badan sedikit di belakang kamera
	model.global_transform = t * Transform(Basis(Vector3.UP, _hadap).scaled(Vector3(0.92, 0.92, 0.92)), p)
	if anim:
		var nama := "idle"
		if _gerak > 3.0:
			nama = "run"
		elif _gerak > 0.1:
			nama = "walk"
		if anim.current_animation != nama:
			anim.play(nama)
		anim.playback_speed = clamp(_gerak / 1.7, 0.6, 1.4) if nama == "walk" else 1.0

# ---------------------------------------------------------------- cermin
func _cermin() -> void:
	var c: Dictionary = train.info[2].cermin
	cermin_vp = Viewport.new()
	cermin_resolusi(564)
	cermin_vp.render_target_update_mode = Viewport.UPDATE_DISABLED
	add_child(cermin_vp)
	cermin_cam = Camera.new()
	cermin_vp.add_child(cermin_cam)
	cermin_cam.current = true
	cermin_cam.cull_mask = 0xFFFFF & ~((1 << 11) | aset.LAPIS_SALJU)
	var m := SpatialMaterial.new()
	m.flags_unshaded = true
	m.albedo_texture = cermin_vp.get_texture()
	m.albedo_color = Color(0.86, 0.9, 0.92)
	# dibalik lewat UV, bukan render_target_v_flip: v_flip membuat pemotongan frustum salah
	m.uv1_scale = Vector3(-1, -1, 1)
	m.uv1_offset = Vector3(1, 1, 0)
	var q := QuadMesh.new()
	q.size = Vector2(c.w, c.h)
	cermin_quad = MeshInstance.new()
	cermin_quad.mesh = q
	cermin_quad.material_override = m
	cermin_quad.layers = 1 << 11
	cermin_quad.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	cermin_quad.translation = Vector3(c.x, c.y, c.z + 0.004)
	train.vehicles[2].node.add_child(cermin_quad)

# tinggi viewport cermin; lebarnya mengikuti bentuk kaca supaya tidak gepeng
func cermin_resolusi(tinggi: int) -> void:
	var c: Dictionary = train.info[2].cermin
	cermin_vp.size = Vector2(round(tinggi * c.w / c.h), tinggi)

# hanya digambar bila cermin masuk layar
func _cermin_terlihat() -> bool:
	var q: QuadMesh = cermin_quad.mesh
	var t := cermin_quad.global_transform
	var sudut := []
	for x in [-0.5, 0.5]:
		for y in [-0.5, 0.5]:
			sudut.append(t.xform(Vector3(x * q.size.x, y * q.size.y, 0)))
	for p in cam.get_frustum():
		var luar := 0
		for v in sudut:
			if p.is_point_over(v):
				luar += 1
		if luar == 4:
			return false
	return true

func update_cermin() -> void:
	var nyala := cermin_aktif and dalam and mobil() == 2
	if nyala:
		var c: Dictionary = train.info[2].cermin
		var t: Transform = train.vehicles[2].node.global_transform
		var lokal = t.affine_inverse().xform(cam.global_transform.origin)
		var dekat: float = lokal.z - c.z
		if dekat < 0.08 or not _cermin_terlihat():
			nyala = false
		else:
			var cermin_pos := Vector3(lokal.x, lokal.y, c.z - dekat)
			cermin_cam.global_transform = t * Transform(Basis(Vector3.UP, PI), cermin_pos)
			cermin_cam.set_frustum(c.h, Vector2(lokal.x - c.x, c.y - lokal.y), dekat, 14.0)          # cukup sepanjang gerbong: hemat gambar
	cermin_vp.render_target_update_mode = Viewport.UPDATE_ALWAYS if nyala else Viewport.UPDATE_DISABLED
