extends Spatial
# Rangkaian: lokomotif + 2 gerbong. Bogie mengikuti rel, roda berputar.

var track
var mats
var vehicles := []        # {node, offset, half, bogies: [{node, off, rest, axles, radius}]}
var loco: Spatial
var loco_mats: Dictionary
var coach_mats := []
var head_spot: SpotLight
var coach_lights := []
var _roll := 0.0

func build(t, m) -> void:
	track = t
	mats = m
	loco = _add("res://assets/models/lokomotif.glb", 0.0, 4.6, 0.457)
	loco_mats = mats.apply(loco, ["lamp", "lamp_red"])
	for off in [-18.4, -39.3]:
		var c := _add("res://assets/models/gerbong_penumpang.glb", off, 6.9, 0.387)
		coach_mats.append(mats.apply(c, ["lamp", "lamp_red", "tinted"]))
		var l := OmniLight.new()
		l.translation = Vector3(0, 2.9, 0)
		l.omni_range = 9.0
		l.light_energy = 0.0
		l.light_color = Color(1.0, 0.92, 0.78)
		c.add_child(l)
		coach_lights.append(l)
	head_spot = SpotLight.new()
	head_spot.translation = Vector3(0, 3.2, -7.6)
	head_spot.rotation_degrees = Vector3(-4, 0, 0)
	head_spot.spot_range = 90.0
	head_spot.spot_angle = 18.0
	head_spot.light_color = Color(1.0, 0.93, 0.78)
	head_spot.light_energy = 0.0
	loco.add_child(head_spot)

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
	head_spot.light_energy = [0.0, 1.2, 3.5][head] * (0.25 + night)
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
	# dari kabin: bogie tak terlihat, sembunyikan untuk hemat
	for i in vehicles.size():
		var v: Dictionary = vehicles[i]
		for b in v.bogies:
			b.node.visible = not inside
		if i > 0:
			v.node.visible = not inside
