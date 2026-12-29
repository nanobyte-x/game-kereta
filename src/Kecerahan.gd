extends CanvasLayer
# Lapisan kecerahan layar, di atas segalanya.

var _kotak: ColorRect

func _init() -> void:
	layer = 20
	_kotak = ColorRect.new()
	_kotak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kotak.anchor_right = 1.0
	_kotak.anchor_bottom = 1.0
	_kotak.visible = false
	add_child(_kotak)

# k = 50..130 (100 = asli)
func terapkan(k: int) -> void:
	_kotak.visible = k != 100
	if k < 100:
		_kotak.material = null
		_kotak.color = Color(0, 0, 0, (100 - k) / 100.0 * 0.9)
	elif k > 100:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_kotak.material = m
		_kotak.color = Color(1, 1, 1, (k - 100) / 100.0 * 0.4)
