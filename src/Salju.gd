extends MeshInstance
# Salju turun: satu mesh berisi ratusan keping (1 draw call), digerakkan di vertex shader.
# Keping yang jatuh di dalam gerbong, toko, atau di bawah atap peron tidak digambar.

const KOTAK := Vector3(24.0, 11.0, 24.0)     # ruang salju di sekitar kamera
const ANGIN := Vector3(0.3, -1.5, 0.15)      # m/detik

const KODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled;

uniform vec3 pusat;
uniform vec3 geser;
uniform vec3 kotak;
uniform mat4 inv_stasiun;
uniform mat4 inv_lok;
uniform mat4 inv_genset;
uniform mat4 inv_tinggal;

bool di_gerbong(vec3 p, mat4 inv, float ujung) {
	vec3 l = (inv * vec4(p, 1.0)).xyz;
	return abs(l.x) < 1.75 && l.y > 0.4 && l.y < 4.1 && abs(l.z) < ujung;
}

bool di_bangunan(vec3 s) {
	if (s.y > 5.2) return false;
	if (s.x > -14.0 && s.x < -5.55 && s.z > 4.1 && s.z < 14.0) return true;
	return s.x > -6.3 && s.x < -3.0 && s.y < 4.3 && ((s.z > 13.5 && s.z < 23.3) || (s.z > -7.1 && s.z < 4.3));
}

void vertex() {
	vec3 p = VERTEX * kotak + geser * UV2.x;
	p = pusat + mod(p - pusat + kotak * 0.5, kotak) - kotak * 0.5;
	bool tutup = di_bangunan((inv_stasiun * vec4(p, 1.0)).xyz) || di_gerbong(p, inv_lok, 3.0)
		|| di_gerbong(p, inv_genset, 3.7) || di_gerbong(p, inv_tinggal, 4.6);
	float besar = tutup ? 0.0 : 0.06;
	VERTEX = p + (CAMERA_MATRIX[0].xyz * (UV.x - 0.5) + CAMERA_MATRIX[1].xyz * (UV.y - 0.5)) * besar;
}

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	ALBEDO = vec3(1.0);
	ALPHA = clamp((1.0 - d) * 1.6, 0.0, 1.0) * 0.85;
}
"""

var _mat: ShaderMaterial
var _geser := Vector3.ZERO
var jumlah := 0

func _init() -> void:
	var s := Shader.new()
	s.code = KODE
	_mat = ShaderMaterial.new()
	_mat.shader = s
	_mat.set_shader_param("kotak", KOTAK)
	cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF
	atur_jumlah(900)

func atur_jumlah(n: int) -> void:
	if n == jumlah:
		return
	jumlah = n
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var v := PoolVector3Array()
	var uv := PoolVector2Array()
	var uv2 := PoolVector2Array()
	var idx := PoolIntArray()
	var sudut := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for i in n:
		var benih := Vector3(rng.randf(), rng.randf(), rng.randf())
		var laju: float = [0.75, 1.0, 1.25][i % 3]
		for k in 4:
			v.append(benih)
			uv.append(sudut[k])
			uv2.append(Vector2(laju, 0))
		for k in [0, 1, 2, 0, 2, 3]:
			idx.append(i * 4 + k)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], 0)
	m.surface_set_material(0, _mat)
	m.custom_aabb = AABB(Vector3(-4000, -100, -4000), Vector3(8000, 300, 8000))
	mesh = m

# stasiun: transform dunia stasiun terdekat; gerbong: 3 transform dunia
func perbarui(dt: float, kamera: Vector3, stasiun: Transform, gerbong: Array) -> void:
	_geser += ANGIN * dt
	# digulung pada kelipatan 4 kotak supaya tidak melompat untuk semua laju
	_geser = Vector3(fposmod(_geser.x, KOTAK.x * 4.0), fposmod(_geser.y, KOTAK.y * 4.0), fposmod(_geser.z, KOTAK.z * 4.0))
	_mat.set_shader_param("geser", _geser)
	_mat.set_shader_param("pusat", kamera + Vector3(0, 2.0, 0))
	_mat.set_shader_param("inv_stasiun", stasiun.affine_inverse())
	_mat.set_shader_param("inv_lok", gerbong[0].affine_inverse())
	_mat.set_shader_param("inv_genset", gerbong[1].affine_inverse())
	_mat.set_shader_param("inv_tinggal", gerbong[2].affine_inverse())
