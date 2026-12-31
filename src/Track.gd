extends Reference
# Lintasan tertutup: 2 lurus panjang + 2 lurus pendek + 4 belokan 90 derajat. y = kepala rel.

const A := 480.0                 # lurus panjang
const B := 200.0                 # lurus pendek
const R := 130.0                 # radius belok
const ARC := R * PI / 2.0
const RAIL_H := 0.526
const HILL_H := 3.2

var length := 2.0 * A + 2.0 * B + 4.0 * ARC
var _seg := []                   # [s0, panjang, radius (0 lurus), posisi awal, heading awal]

# stasiun: s = titik berhenti (tengah lokomotif)
var stations := [
	{"name": "Ashford Central Station", "s": 190.0},
	{"name": "Westbridge Railway Station", "s": 0.0},
]
var hill_start := 0.0
var hill_end := 0.0

func _init() -> void:
	var pos := Vector2(0, 0)     # (x, z)
	var h := 0.0                 # 0 = menghadap -Z, positif = belok kanan
	var s := 0.0
	for part in [[A, 0.0], [ARC, R], [B, 0.0], [ARC, R], [A, 0.0], [ARC, R], [B, 0.0], [ARC, R]]:
		_seg.append([s, part[0], part[1], pos, h])
		if part[1] == 0.0:
			pos += _fwd(h) * part[0]
		else:
			var right := _right(h)
			var c: Vector2 = pos + right * part[1]
			var a: float = part[0] / part[1]
			h += a
			pos = c - _right(h) * part[1]
		s += part[0]
	stations[1].s = _seg[4][0] + 290.0
	hill_start = _seg[1][0] + 60.0
	hill_end = _seg[4][0] + 60.0

static func _fwd(h: float) -> Vector2:
	return Vector2(sin(h), -cos(h))

static func _right(h: float) -> Vector2:
	return Vector2(cos(h), sin(h))

func wrap_s(s: float) -> float:
	return fposmod(s, length)

func segment(s: float) -> Array:
	s = wrap_s(s)
	for i in range(_seg.size() - 1, -1, -1):
		if s >= _seg[i][0]:
			return _seg[i]
	return _seg[0]

func height(s: float) -> float:
	s = wrap_s(s)
	if s <= hill_start or s >= hill_end:
		return 0.0
	var t := (s - hill_start) / (hill_end - hill_start)
	return HILL_H * 0.5 * (1.0 - cos(TAU * t))

func grade(s: float) -> float:
	return (height(s + 1.0) - height(s - 1.0)) / 2.0

func radius(s: float) -> float:
	return segment(s)[2]

# posisi kepala rel + arah datar
func pos(s: float) -> Vector3:
	var g := segment(s)
	var d: float = wrap_s(s) - g[0]
	var p: Vector2
	if g[2] == 0.0:
		p = g[3] + _fwd(g[4]) * d
	else:
		var h: float = g[4] + d / g[2]
		p = g[3] + _right(g[4]) * g[2] - _right(h) * g[2]
	return Vector3(p.x, RAIL_H + height(s), p.y)

# basis: -z = maju, x = kanan, y = atas
func xform(s: float) -> Transform:
	var f := (pos(s + 0.5) - pos(s - 0.5)).normalized()
	var r := f.cross(Vector3.UP).normalized()
	var u := r.cross(f).normalized()
	return Transform(Basis(r, u, -f), pos(s))

func speed_limit(s: float) -> int:
	s = wrap_s(s)
	for st in stations:
		var d := ahead(s, st.s)
		if d < 90.0 or d > length - 60.0:
			return 35
	if radius(s) > 0.0 or radius(s + 40.0) > 0.0:
		return 50
	return 80

# jarak maju dari a ke b
func ahead(a: float, b: float) -> float:
	return fposmod(b - a, length)

# jarak bertanda dari a ke b (-L/2..L/2)
func delta(a: float, b: float) -> float:
	var d := ahead(a, b)
	return d if d < length / 2.0 else d - length
