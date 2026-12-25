extends Reference
# Material dipakai bersama; model GLB hanya membawa nama material + warna vertex.

var _cache := {}

func _tex(n: String) -> Texture:
	return load("res://assets/tex/" + n) as Texture

func _srgb(r: float, g: float, b: float) -> Color:
	return Color(pow(r, 0.4545), pow(g, 0.4545), pow(b, 0.4545))

func make(name: String) -> SpatialMaterial:
	var m := SpatialMaterial.new()
	m.resource_name = name
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.6
	m.metallic = 0.0
	var tex_map := {"paint": "cat", "steel": "baja", "rust": "karat", "shine": "baja_aus", "fabric": "kain",
		"floor": "lantai", "wood": "kayu", "end": "ujung_kayu", "stone": "batu", "ground": "dasar"}
	if tex_map.has(name):
		var t: String = tex_map[name]
		m.albedo_texture = _tex(t + "_color.jpg")
		if not name in ["stone", "shine", "end"]:
			m.normal_enabled = true
			m.normal_texture = _tex(t + "_normal.jpg")
	match name:
		"paint":
			m.roughness = 0.45
		"steel":
			m.roughness = 0.6
			m.metallic = 0.3
		"rust":
			m.roughness = 0.8
			m.metallic = 0.2
		"shine":
			m.roughness = 0.3
			m.metallic = 0.8
		"fabric", "wood", "end", "stone", "ground":
			m.roughness = 0.95
		"matte":
			m.roughness = 0.75
		"gloss":
			m.roughness = 0.3
		"rubber":
			m.albedo_color = _srgb(0.018, 0.018, 0.02)
			m.roughness = 0.85
		"chrome":
			m.albedo_color = _srgb(0.6, 0.61, 0.63)
			m.roughness = 0.28
			m.metallic = 0.85
		"tinted":
			m.albedo_color = _srgb(0.012, 0.022, 0.032)
			m.roughness = 0.08
			m.metallic = 0.4
		"glass":
			m.flags_transparent = true
			m.albedo_color = Color(0.55, 0.7, 0.75, 0.10)
			m.roughness = 0.05
			m.params_cull_mode = SpatialMaterial.CULL_DISABLED
			m.vertex_color_use_as_albedo = false
		"meter":
			m.albedo_texture = _tex("meter.jpg")
			m.roughness = 0.35
			m.emission_enabled = true
			m.emission_texture = _tex("meter.jpg")
			m.emission_energy = 0.12
		"screen":
			m.albedo_color = Color(0.02, 0.07, 0.1)
			m.vertex_color_use_as_albedo = false
		"decal":
			m.albedo_texture = _tex("decal.png")
			m.params_use_alpha_scissor = true
			m.params_alpha_scissor_threshold = 0.5
			m.flags_transparent = true
		"hazard":
			m.albedo_texture = _tex("bahaya.jpg")
		"lamp":
			m.albedo_color = _srgb(0.9, 0.82, 0.62)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.9, 0.7)
			m.emission_energy = 0.0
		"lamp_red":
			m.albedo_color = Color(0.6, 0.06, 0.05)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.1, 0.05)
			m.emission_energy = 0.0
		"led_g":
			m.albedo_color = Color(0.1, 0.55, 0.2)
		"led_a":
			m.albedo_color = Color(0.7, 0.45, 0.05)
	return m

# no_shadow: kendaraan & kabin tidak menerima bayangan matahari (peta bayangan terlalu kasar
# untuk permukaan dekat kamera dan muncul sebagai segitiga bergerigi)
func shared(name: String, no_shadow := false) -> SpatialMaterial:
	var key := name + ("~" if no_shadow else "")
	if not _cache.has(key):
		var m := make(name)
		m.flags_do_not_receive_shadows = no_shadow
		_cache[key] = m
	return _cache[key]

# Ganti material semua mesh di bawah node. owned: nama material yang dibuat khusus untuk node ini.
func apply(node: Node, owned := [], vehicle := false) -> Dictionary:
	var mine := {}
	for n in owned:
		mine[n] = make(n)
		mine[n].flags_do_not_receive_shadows = vehicle
	_apply(node, mine, vehicle)
	return mine

func _apply(node: Node, mine: Dictionary, vehicle: bool) -> void:
	if node is MeshInstance:
		var mesh: Mesh = node.mesh
		for i in mesh.get_surface_count():
			var src := mesh.surface_get_material(i)
			var n: String = src.resource_name if src else "matte"
			node.set_surface_material(i, mine[n] if mine.has(n) else shared(n, vehicle))
	for c in node.get_children():
		_apply(c, mine, vehicle)
