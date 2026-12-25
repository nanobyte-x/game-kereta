extends Spatial
# Rangkaian: lokomotif + 2 gerbong. Bogie mengikuti rel, roda berputar.

var track
var mats
var vehicles := []        # {node, offset, half, bogies: [{node, off, rest, axles, radius}]}
var loco: Spatial
var loco_mats: Dictionary
var coach_mats := []
var head_spot: SpotLight
var glare: MeshInstance
var glare_mat: SpatialMaterial
var coach_lights := []
var doors := []            # {node, angle}
var door_t := 0.0         # 0 tertutup .. 1 terbuka
var inside_view := false
var _roll := 0.0

func build(t, m) -> void:
	track = t
	mats = m
	loco = _add("res://assets/models/lokomotif.glb", 0.0, 4.6, 0.457)
	loco_mats = mats.apply(loco, ["lamp", "lamp_red"], true)
	for off in [-18.4, -39.3]:
		var c := _add("res://assets/models/gerbong_penumpang.glb", off, 6.9, 0.387)
		coach_mats.append(mats.apply(c, ["lamp", "lamp_red", "tinted"], true))
		var l := OmniLight.new()
		l.translation = Vector3(0, 2.9, 0)
		l.omni_range = 9.0
		l.light_energy = 0.0
		l.light_color = Color(1.0, 0.92, 0.78)
		l.light_cull_mask = 1
		c.add_child(l)
		coach_lights.append(l)
		for n in _all(c):
			# peron selalu di kiri: hanya pintu L yang membuka
			if n.name.begins_with("Pintu_L"):
				var end := 1.0 if n.name.ends_with("D") else -1.0
				doors.append({"node": n, "angle": end * PI * 0.5})
	head_spot = SpotLight.new()
	head_spot.translation = Vector3(0, 3.0, -8.35)   # di depan hidung lok, tidak bocor ke kabin
	head_spot.rotation_degrees = Vector3(-5, 0, 0)
	head_spot.spot_range = 140.0
	head_spot.spot_attenuation = 0.6
	head_spot.spot_angle_attenuation = 1.6
	head_spot.spot_angle = 30.0
	head_spot.light_color = Color(1.0, 0.93, 0.78)
	head_spot.light_energy = 0.0
	loco.add_child(head_spot)
	_glare()

# silau lampu depan (terlihat dari luar)
func _glare() -> void:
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
	glare_mat = SpatialMaterial.new()
	glare_mat.flags_unshaded = true
	glare_mat.flags_transparent = true
	glare_mat.params_blend_mode = SpatialMaterial.BLEND_MODE_ADD
	glare_mat.params_billboard_mode = SpatialMaterial.BILLBOARD_ENABLED
	glare_mat.albedo_texture = tex
	glare_mat.albedo_color = Color(1.0, 0.9, 0.65, 0.0)
	var qm := QuadMesh.new()
	qm.size = Vector2(1.5, 1.5)
	glare = MeshInstance.new()
	glare.mesh = qm
	glare.material_override = glare_mat
	glare.translation = Vector3(0, 3.2, -8.15)
	glare.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	loco.add_child(glare)

func update_doors(open: bool, dt: float) -> void:
	door_t = move_toward(door_t, 1.0 if open else 0.0, dt / 1.3)
	var k := door_t * door_t * (3.0 - 2.0 * door_t)
	for d in doors:
		d.node.rotation.y = d.angle * k

func _add(path: String, offset: float, half: float, radius: float) -> Spatial:
	var root: Spatial = (load(path) as PackedScene).instance()
	add_child(root)
	var v := {"node": root, "offset": offset, "half": half, "radius": radius, "bogies": []}
	for n in _all(root):
		var nm: String = n.name
		if nm.begins_with("Bogie_") and nm.find("Gandar") < 0:
			var b := {"node": n, "off": half if nm.begins_with("Bogie_Depan") else -half, "axles": []}
			for c in n.get_children():
				if c.name.find("Gandar") >= 0:
					b.axles.append(c)
			v.bogies.append(b)
	vehicles.append(v)
	return root

func _all(n: Node) -> Array:
	var r := [n]
	for c in n.get_children():
		r += _all(c)
	return r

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

func set_lights(head: int, cab_on: bool, running_dir: int, night: float) -> void:
	loco_mats.lamp.emission_energy = [0.0, 1.2, 3.0][head]
	loco_mats.lamp_red.emission_energy = 1.5 if (head > 0 and running_dir < 0) else (0.3 if head > 0 else 0.0)
	head_spot.light_energy = [0.0, 2.2, 4.5][head] * (0.2 + night)
	glare_mat.albedo_color.a = [0.0, 0.45, 0.85][head] * (0.25 + 0.75 * night)
	glare.visible = head > 0 and not inside_view
	head_spot.visible = head > 0
	for cm in coach_mats:
		cm.lamp.emission_energy = 0.25 + night * 1.2
		cm.lamp_red.emission_energy = 1.0
		cm.tinted.emission_enabled = night > 0.2
		cm.tinted.emission = Color(1.0, 0.78, 0.45)
		cm.tinted.emission_energy = night * 0.55
	for l in coach_lights:
		l.light_energy = night * 1.1
		l.visible = night > 0.2

func set_cab_view(inside: bool) -> void:
	inside_view = inside
	# dari kabin: bogie tak terlihat, sembunyikan untuk hemat
	for i in vehicles.size():
		var v: Dictionary = vehicles[i]
		for b in v.bogies:
			b.node.visible = not inside
		if i > 0:
			v.node.visible = not inside
