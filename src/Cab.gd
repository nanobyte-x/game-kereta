extends Spatial
# Ruang masinis hidup: tuas bergerak, jarum meter, lampu indikator, layar monitor.

var sim
var mats
var model: Spatial
var levers := {}           # nama -> node
var needles := []          # {node, key, max, value}
var lamps := {}            # nama -> material
var cab_light: OmniLight
var fill: OmniLight
var meter_mat: SpatialMaterial
var night := 0.0
var screen_vp: Viewport
var screen: Control
var _blink := 0.0

# titik Blender (x, depan, atas) -> Godot (x, atas, -depan)
static func b2g(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, z, -y)

# panel instrumen miring: x, t (0..1 sepanjang kemiringan), h (tegak lurus)
const PA := Vector2(0.68, 0.84)    # (depan, atas)
const PB := Vector2(0.86, 1.035)

static func panel(x: float, t: float, h := 0.0) -> Vector3:
	var v := (PB - PA).normalized()
	var n := Vector2(-v.y, v.x)
	var p := PA + (PB - PA) * t + n * h
	return b2g(x, p.x, p.y)

static func panel_up() -> Vector3:
	var v := (PB - PA).normalized()
	return b2g(0, v.x, v.y)

static func panel_normal() -> Vector3:
	var v := (PB - PA).normalized()
	return b2g(0, -v.y, v.x)

func build(s, m, font_path: String) -> void:
	sim = s
	mats = m
	model = (load("res://assets/models/ruang_masinis.glb") as PackedScene).instance()
	add_child(model)
	var own: Dictionary = mats.apply(model, ["lamp", "screen", "glass", "meter"], true)
	meter_mat = own.meter
	lamps["ceiling"] = own.lamp
	for n in _all(model):
		if n is GeometryInstance:
			n.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
		if n.name in ["Tuas_Throttle", "Tuas_Reverser", "Tuas_Rem_Utama", "Tuas_Rem_Lok"]:
			levers[n.name] = n

	# jarum meter
	for g in [[0.44, 0.52, 0.082, "speed", 140.0], [0.25, 0.52, 0.062, "bp", 10.0], [0.64, 0.52, 0.062, "mr", 12.0],
			[0.10, 0.45, 0.048, "amps", 1500.0], [-0.72, 0.50, 0.062, "bc", 10.0], [-0.56, 0.50, 0.062, "bcl", 12.0],
			[-0.40, 0.45, 0.048, "rpm", 1500.0]]:
		_needle(panel(g[0], g[1], 0.02), g[2], g[3], g[4])

	# lampu indikator (14)
	var names := ["aki", "mesin", "kompresor", "pasir", "selip", "lebih", "waspada", "darurat", "pintu", "parkir", "lampu", "maju", "mundur", "siap"]
	var cols := {"aki": Color(0.1, 1, 0.25), "mesin": Color(0.1, 1, 0.25), "kompresor": Color(1, 0.65, 0.05),
		"pasir": Color(1, 0.65, 0.05), "selip": Color(1, 0.1, 0.05), "lebih": Color(1, 0.1, 0.05),
		"waspada": Color(1, 0.1, 0.05), "darurat": Color(1, 0.1, 0.05), "pintu": Color(1, 0.65, 0.05),
		"parkir": Color(1, 0.1, 0.05), "lampu": Color(0.3, 0.6, 1.0), "maju": Color(0.1, 1, 0.25),
		"mundur": Color(1, 0.65, 0.05), "siap": Color(0.1, 1, 0.25)}
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.011
	cyl.bottom_radius = 0.013
	cyl.height = 0.014
	cyl.radial_segments = 10
	cyl.rings = 0
	var nrm := panel_normal().normalized()
	var up := panel_up().normalized()
	for i in names.size():
		var mi := MeshInstance.new()
		mi.mesh = cyl
		var mt := SpatialMaterial.new()
		mt.albedo_color = cols[names[i]].darkened(0.75)
		mt.emission_enabled = true
		mt.emission = cols[names[i]]
		mt.emission_energy = 0.0
		mt.roughness = 0.3
		mi.material_override = mt
		mi.transform = Transform(Basis(Vector3.RIGHT, nrm, Vector3.RIGHT.cross(nrm)), panel(0.14 + i * 0.043, 0.9, 0.01))
		model.add_child(mi)
		lamps[names[i]] = mt

	cab_light = OmniLight.new()
	cab_light.translation = b2g(0, -0.2, 1.7)
	cab_light.omni_range = 3.2
	cab_light.light_color = Color(1.0, 0.9, 0.74)
	cab_light.light_cull_mask = 1
	add_child(cab_light)
	fill = OmniLight.new()                 # sedikit isian supaya konsol terbaca siang hari
	fill.name = "Isian"
	fill.translation = b2g(0, -0.3, 1.55)
	fill.omni_range = 2.6
	fill.light_energy = 0.28
	fill.light_specular = 0.0
	fill.light_cull_mask = 1
	add_child(fill)

	# layar monitor
	screen_vp = Viewport.new()
	screen_vp.size = Vector2(320, 240)
	screen_vp.usage = Viewport.USAGE_2D
	screen_vp.render_target_v_flip = true
	screen_vp.render_target_update_mode = Viewport.UPDATE_ONCE
	screen = Control.new()
	screen.set_script(load("res://src/Screen.gd"))
	screen.rect_size = screen_vp.size
	screen.sim = sim
	screen.font_path = font_path
	screen_vp.add_child(screen)
	add_child(screen_vp)
	var sm: SpatialMaterial = own.screen
	sm.albedo_color = Color.white
	sm.flags_unshaded = true
	sm.albedo_texture = screen_vp.get_texture()

func _all(n: Node) -> Array:
	var r := [n]
	for c in n.get_children():
		r += _all(c)
	return r

func _needle(center: Vector3, radius: float, key: String, vmax: float) -> void:
	var piv := Spatial.new()
	var n := panel_normal().normalized()
	var u := panel_up().normalized()
	piv.transform = Transform(Basis(Vector3.RIGHT, u, n), center)
	model.add_child(piv)
	var mt := SpatialMaterial.new()
	mt.albedo_color = Color(0.85, 0.06, 0.03)
	mt.flags_unshaded = true
	var mi := MeshInstance.new()
	var cm := CubeMesh.new()
	cm.size = Vector3(radius * 0.98, radius * 0.075, 0.003)
	mi.mesh = cm
	mi.material_override = mt
	mi.translation = Vector3(radius * 0.34, 0, 0)
	var arm := Spatial.new()
	arm.add_child(mi)
	piv.add_child(arm)
	var hub := MeshInstance.new()
	var hm := CubeMesh.new()
	hm.size = Vector3(radius * 0.18, radius * 0.18, 0.006)
	hub.mesh = hm
	var black := SpatialMaterial.new()
	black.albedo_color = Color(0.03, 0.03, 0.03)
	hub.material_override = black
	piv.add_child(hub)
	needles.append({"node": arm, "key": key, "max": vmax, "value": 0.0})

func reading(key: String) -> float:
	match key:
		"speed": return sim.kmh()
		"bp": return sim.bp
		"mr": return sim.mr
		"amps": return sim.amps
		"bc": return sim.bc_train
		"bcl": return sim.bc_loco
		"rpm": return sim.rpm
	return 0.0

# posisi gagang tuas di ruang dunia (untuk sentuhan)
func knob(name: String) -> Vector3:
	var n: Spatial = levers[name]
	var local := Vector3(0, 0.17, 0.02) if name in ["Tuas_Throttle", "Tuas_Reverser"] else Vector3(0.05, 0.035, 0.15)
	return n.global_transform.xform(local)

func update_cab(dt: float, over: bool, ready: bool) -> void:
	_blink += dt
	var k := min(1.0, dt * 9.0)
	var on: bool = sim.battery
	for nd in needles:
		var target: float = reading(nd.key) if (on or nd.key in ["bp", "mr", "bc", "bcl"]) else 0.0
		nd.value = lerp(nd.value, target, min(1.0, dt * 7.0))
		var ang := deg2rad(135.0 + clamp(nd.value / nd.max, 0.0, 1.0) * 270.0)
		nd.node.rotation.z = -ang

	# tuas: sudut Blender a -> rotasi X
	var th: Spatial = levers["Tuas_Throttle"]
	var a: float = -0.45 + sim.throttle / 8.0 * 0.9
	th.rotation.x = lerp(th.rotation.x, -(a + 0.25), k)
	var rv: Spatial = levers["Tuas_Reverser"]
	rv.rotation.x = lerp(rv.rotation.x, -sim.reverser * 0.42, k)
	var tb: Spatial = levers["Tuas_Rem_Utama"]
	tb.rotation.y = lerp(tb.rotation.y, 0.55 - sim.train_brake * 0.22, k)
	var ib: Spatial = levers["Tuas_Rem_Lok"]
	ib.rotation.y = lerp(ib.rotation.y, 0.45 - sim.indep_brake * 0.24, k)

	var fast := fmod(_blink, 0.5) < 0.25
	var state := {"aki": on, "mesin": sim.engine == 2 or (sim.engine == 1 and fast), "kompresor": sim.compressor,
		"pasir": sim.sand, "selip": sim.slip and fast, "lebih": over and fast, "waspada": sim.vigilance_alarm and fast,
		"darurat": sim.emergency, "pintu": sim.doors_open, "parkir": sim.parking, "lampu": sim.headlight > 0,
		"maju": sim.reverser > 0, "mundur": sim.reverser < 0, "siap": ready}
	for nm in state:
		lamps[nm].emission_energy = 2.2 if (state[nm] and on) else 0.0
	cab_light.light_energy = 0.9 if sim.cab_light else 0.0
	cab_light.visible = sim.cab_light
	lamps.ceiling.emission_energy = 2.0 if sim.cab_light else 0.0
	# malam: meter berlampu belakang dan isian redup kebiruan supaya konsol terbaca
	meter_mat.emission_energy = 0.12 + (0.55 * night if on else 0.0)
	fill.light_energy = lerp(0.28, 0.5, night)
	fill.light_color = Color(1, 1, 1).linear_interpolate(Color(0.55, 0.68, 1.0), night)

func refresh_screen() -> void:
	screen.update()
	screen_vp.render_target_update_mode = Viewport.UPDATE_ONCE
