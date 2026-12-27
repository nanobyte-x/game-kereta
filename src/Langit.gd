extends MeshInstance
# Langit gradasi: kubah kecil mengikuti kamera, didorong ke bidang jauh.
# Menggantikan ProceduralSky yang membuat ulang tekstur langit di CPU setiap
# warna berubah (tiap 0,5 detik) sehingga game tersendat.

const KODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled;

uniform vec4 atas : hint_color;
uniform vec4 ufuk : hint_color;
uniform vec4 warna_surya : hint_color;
uniform vec3 arah_surya = vec3(0.0, 1.0, 0.0);
uniform float pendar = 1.0;
varying vec3 arah;

void vertex() {
	arah = VERTEX;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z = POSITION.w * 0.99999;
}

void fragment() {
	vec3 d = normalize(arah);
	vec3 c = mix(ufuk.rgb, atas.rgb, pow(clamp(d.y, 0.0, 1.0), 0.6));
	// matahari / bulan: jarak sudut (stabil di presisi rendah HP)
	float r = length(d - arah_surya);
	float dekat = max(1.0 - r / 0.22, 0.0);
	float luas = max(1.0 - r / 1.1, 0.0);
	c += warna_surya.rgb * (dekat * dekat * dekat * 0.45 + luas * luas * 0.14) * pendar;
	ALBEDO = mix(c, warna_surya.rgb, 1.0 - smoothstep(0.032, 0.040, r));
}
"""

var _mat: ShaderMaterial

func _init() -> void:
	var s := Shader.new()
	s.code = KODE
	_mat = ShaderMaterial.new()
	_mat.shader = s
	var bola := SphereMesh.new()
	bola.radius = 10.0
	bola.height = 20.0
	bola.radial_segments = 16
	bola.rings = 8
	mesh = bola
	material_override = _mat
	cast_shadow = GeometryInstance.SHADOW_CASTING_SETTING_OFF

func warna(atas: Color, ufuk: Color) -> void:
	_mat.set_shader_param("atas", atas)
	_mat.set_shader_param("ufuk", ufuk)

# piringan matahari (siang) atau bulan (malam) searah lampu matahari
func surya(arah_ke: Vector3, warna_cahaya: Color, malam: float) -> void:
	var terang := warna_cahaya.linear_interpolate(Color(1.0, 0.98, 0.9), 0.45)
	_mat.set_shader_param("arah_surya", arah_ke.normalized())
	_mat.set_shader_param("warna_surya", terang.linear_interpolate(Color(0.82, 0.86, 0.94), malam))
	_mat.set_shader_param("pendar", lerp(1.0, 0.22, malam))
