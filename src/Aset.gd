extends Reference
# Pemuat aset: model hasil bake (tanpa lampu, tekstur sudah berisi cahaya), JSON, dan bentuk bantu.

const LAPIS_PEMAIN := 1 << 10      # lapis render khusus karakter
const LAPIS_SALJU := 1 << 12       # salju: tidak ikut digambar di cermin

var _dalam := {}                    # nama tekstur -> material
var _kaca: SpatialMaterial
var _benda := {}                    # id -> Mesh
var benda_info := {}
var redup := Color.white            # pengali cahaya sesuai waktu

func _init() -> void:
	_kaca = SpatialMaterial.new()
	_kaca.flags_transparent = true
	_kaca.flags_unshaded = true
	_kaca.params_cull_mode = SpatialMaterial.CULL_DISABLED
	_kaca.albedo_color = Color(0.72, 0.86, 1.0, 0.09)
	benda_info = json("benda")
	var root: Node = (load("res://assets/lt/benda.glb") as PackedScene).instance()
	for n in semua(root):
		if n is MeshInstance:
			_benda[n.name] = n.mesh
	root.free()

func json(nama: String) -> Dictionary:
	var f := File.new()
	f.open("res://assets/lt/%s.json" % nama, File.READ)
	var r = parse_json(f.get_as_text())
	f.close()
	return r

func semua(n: Node) -> Array:
	var r := [n]
	for c in n.get_children():
		r += semua(c)
	return r

func model(nama: String) -> Spatial:
	return (load("res://assets/lt/%s.glb" % nama) as PackedScene).instance() as Spatial

func mat_bake(tekstur: String) -> SpatialMaterial:
	if not _dalam.has(tekstur):
		var m := SpatialMaterial.new()
		m.flags_unshaded = true
		m.albedo_texture = load("res://assets/lt/%s.jpg" % tekstur)
		m.albedo_color = redup
		_dalam[tekstur] = m
	return _dalam[tekstur]

# interior hasil bake: cahaya sudah ada di tekstur
func dalam(nama: String) -> Spatial:
	var root := model(nama)
	for n in semua(root):
		if n is MeshInstance:
			var src: Material = n.mesh.surface_get_material(0)
			var kaca: bool = src and src.resource_name.begins_with("glass")
			n.material_override = _kaca if kaca else mat_bake(nama)
			n.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	return root

func set_redup(c: Color) -> void:
	redup = c
	for m in _dalam.values():
		m.albedo_color = c

func benda(id: String) -> MeshInstance:
	var mi := MeshInstance.new()
	mi.mesh = _benda[id]
	mi.material_override = mat_bake("benda")
	mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	return mi

func kotak(ukuran: Vector3, mat: Material) -> MeshInstance:
	var mi := MeshInstance.new()
	var c := CubeMesh.new()
	c.size = ukuran
	mi.mesh = c
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	return mi
