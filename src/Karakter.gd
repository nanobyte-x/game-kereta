extends Spatial
# Model karakter pemain: tekstur, animasi, pose duduk, dan label nama.
# Dipakai di permainan (Pemain.gd) dan di Lobby (Lobi.gd).

const SKALA := 0.92

var model: Spatial
var label_nama: Label3D
var anim: AnimationPlayer
var _duduk_pose := false

# lapis = lapis render khusus karakter (supaya bisa disembunyikan dari mata sendiri)
func setup(aset, lapis: int) -> void:
	model = (load("res://assets/karakter/character.glb") as PackedScene).instance() as Spatial
	add_child(model)
	for n in aset.semua(model):
		if n is VisualInstance:
			n.layers = lapis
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
	label_nama.layers = lapis
	label_nama.visible = false
	add_child(label_nama)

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

# letakkan model; hadap = arah badan (model menghadap +Z)
func letak(t: Transform, p: Vector3, hadap: float) -> void:
	model.global_transform = t * Transform(Basis(Vector3.UP, hadap).scaled(Vector3(SKALA, SKALA, SKALA)), p)

# animasi sesuai kecepatan gerak (m/detik)
func gerak(laju: float) -> void:
	if not anim:
		return
	var nama := "idle"
	if laju > 3.0:
		nama = "run"
	elif laju > 0.1:
		nama = "walk"
	if anim.current_animation != nama:
		anim.play(nama)
	anim.playback_speed = clamp(laju / 1.7, 0.6, 1.4) if nama == "walk" else 1.0

# tekuk kaki & lengan untuk duduk di kursi (model tidak membawa animasi duduk)
const POSE_DUDUK := {"LeftUpperLeg": -86.0, "RightUpperLeg": -86.0, "LeftLowerLeg": 84.0, "RightLowerLeg": 84.0,
	"LeftUpperArm": -38.0, "RightUpperArm": -38.0, "LeftLowerArm": -48.0, "RightLowerArm": -48.0}

func pose_duduk(ya: bool) -> void:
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

# label nama menghadap layar; billboard bawaan tampil terbalik di viewport yang di-v_flip
func label(tampil: bool, kamera: Camera, tinggi: float) -> void:
	label_nama.visible = tampil and model.visible
	if label_nama.visible:
		label_nama.global_transform = Transform(kamera.global_transform.basis,
			model.global_transform.origin + Vector3(0, tinggi, 0))
