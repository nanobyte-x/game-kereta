extends MeshInstance
# Langit gradasi: kubah kecil mengikuti kamera, didorong ke bidang jauh.
# Menggantikan ProceduralSky yang membuat ulang tekstur langit di CPU setiap
# warna berubah (tiap 0,5 detik) sehingga game tersendat.

const KODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled;

uniform vec4 atas : hint_color;
uniform vec4 ufuk : hint_color;
varying vec3 arah;

void vertex() {
	arah = VERTEX;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z = POSITION.w * 0.99999;
}

void fragment() {
	float t = clamp(normalize(arah).y, 0.0, 1.0);
	ALBEDO = mix(ufuk.rgb, atas.rgb, pow(t, 0.6));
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
