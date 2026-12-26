extends Reference
# Barang yang bisa diangkat: perabot, benda, makanan, minuman.
# Posisi disimpan di "ruang": "kereta" (koordinat rangkaian) atau "s0"/"s1" (lokal stasiun).
# pos = titik alas tengah, yaw = putar datar, pitch = guling 0..3 x 90 derajat.

# bentuk bertingkat [x0, x1, z0, z1, tinggi] agar barang bisa ditaruh di kasur / dudukan
const BENTUK := {
	"ranjang": [[-0.455, 0.455, -0.95, 0.95, 0.59], [-0.49, 0.49, -1.02, -0.92, 1.0], [-0.49, 0.49, 0.94, 1.02, 0.62]],
	"sofa": [[-0.14, 0.38, -0.78, 0.78, 0.43], [-0.38, -0.14, -0.78, 0.78, 0.86], [-0.38, 0.38, -0.87, -0.77, 0.6], [-0.38, 0.38, 0.77, 0.87, 0.6]],
	"kursi": [[-0.19, 0.25, -0.23, 0.23, 0.53], [-0.327, -0.19, -0.22, 0.22, 1.087]],
}

var aset
var daftar := []          # {kind, ruang, pos, yaw, pitch, node}
var induk := {}           # ruang -> fungsi penempatan (diisi Main): node gerbong / stasiun
var train
var stasiun_node := []
var dunia_node: Spatial

func setup(a, t, st_nodes: Array) -> void:
	aset = a
	train = t
	stasiun_node = st_nodes

func buat(kind: String, ruang: String, pos: Vector3, yaw := 0.0, pitch := 0) -> Dictionary:
	var it := {"kind": kind, "ruang": ruang, "pos": pos, "yaw": yaw, "pitch": pitch, "node": aset.benda(kind)}
	daftar.append(it)
	pasang(it)
	return it

func info(it: Dictionary) -> Dictionary:
	return aset.benda_info[it.kind]

func hapus(it: Dictionary) -> void:
	daftar.erase(it)
	it.node.queue_free()

# pasang node ke induk sesuai ruang
func pasang(it: Dictionary) -> void:
	var n: MeshInstance = it.node
	var parent: Node
	var geser := Vector3.ZERO
	if it.ruang == "kereta":
		var i: int = train.car_of(it.pos.z)
		parent = train.vehicles[i].node
		geser = Vector3(0, 0, -train.CARS[i].z)
	elif it.ruang == "dunia":
		parent = dunia_node
	else:
		parent = stasiun_node[int(it.ruang.substr(1))]
	if n.get_parent() != parent:
		if n.get_parent():
			n.get_parent().remove_child(n)
		parent.add_child(n)
	n.transform = xform(it, it.pos + geser)

func batas(kind: String, pitch: int) -> Array:       # [min, max] setelah diguling
	var d: Dictionary = aset.benda_info[kind]
	var lo := Vector3(d.min[0], d.min[1], d.min[2])
	var hi := Vector3(d.max[0], d.max[1], d.max[2])
	if pitch % 4 == 0:
		return [lo, hi]
	var b := Basis(Vector3.RIGHT, pitch * PI / 2.0)
	var mn := Vector3(1e9, 1e9, 1e9)
	var mx := -mn
	for x in [lo.x, hi.x]:
		for y in [lo.y, hi.y]:
			for z in [lo.z, hi.z]:
				var p := b.xform(Vector3(x, y, z))
				mn = Vector3(min(mn.x, p.x), min(mn.y, p.y), min(mn.z, p.z))
				mx = Vector3(max(mx.x, p.x), max(mx.y, p.y), max(mx.z, p.z))
	return [mn, mx]

func xform(it: Dictionary, pos: Vector3) -> Transform:
	var bb := batas(it.kind, it.pitch)
	var basis := Basis(Vector3.UP, it.yaw) * Basis(Vector3.RIGHT, it.pitch * PI / 2.0)
	return Transform(basis, pos + Vector3(0, -bb[0].y, 0))

# kotak berorientasi: {c: Vector2(x,z), h: Vector2, yaw, y0, y1}
func kotak(it: Dictionary, pos = null) -> Dictionary:
	var p: Vector3 = it.pos if pos == null else pos
	var bb := batas(it.kind, it.pitch)
	var mid: Vector3 = (bb[0] + bb[1]) * 0.5
	var c := Vector2(p.x, p.z) + putar(Vector2(mid.x, mid.z), it.yaw)
	return {"c": c, "h": Vector2(bb[1].x - bb[0].x, bb[1].z - bb[0].z) * 0.5, "yaw": it.yaw,
		"y0": p.y, "y1": p.y + bb[1].y - bb[0].y}

# rotasi (x,z) mengikuti Basis(UP, yaw)
static func putar(v: Vector2, yaw: float) -> Vector2:
	var c := cos(yaw)
	var s := sin(yaw)
	return Vector2(v.x * c + v.y * s, -v.x * s + v.y * c)

static func di_dalam(b: Dictionary, p: Vector2, lebih := 0.0) -> bool:
	var q := putar(p - b.c, -b.yaw)
	return abs(q.x) <= b.h.x + lebih and abs(q.y) <= b.h.y + lebih

static func tumpang(a: Dictionary, b: Dictionary, celah := 0.0) -> bool:      # SAT 2D
	var sumbu := [putar(Vector2(1, 0), a.yaw), putar(Vector2(0, 1), a.yaw), putar(Vector2(1, 0), b.yaw), putar(Vector2(0, 1), b.yaw)]
	var d: Vector2 = b.c - a.c
	for n in sumbu:
		var ra: float = abs(n.dot(putar(Vector2(a.h.x, 0), a.yaw))) + abs(n.dot(putar(Vector2(0, a.h.y), a.yaw)))
		var rb: float = abs(n.dot(putar(Vector2(b.h.x, 0), b.yaw))) + abs(n.dot(putar(Vector2(0, b.h.y), b.yaw)))
		if abs(n.dot(d)) >= ra + rb - celah:
			return false
	return true

static func kotak_tembok(t: Array) -> Dictionary:      # [x0,x1,z0,z1]
	return {"c": Vector2((t[0] + t[1]) * 0.5, (t[2] + t[3]) * 0.5), "h": Vector2((t[1] - t[0]) * 0.5, (t[3] - t[2]) * 0.5), "yaw": 0.0}

# kotak-kotak padat sebuah barang (untuk bidik, tumpuan, dan tumpang tindih)
func bagian(it: Dictionary) -> Array:
	if it.pitch % 4 != 0 or not BENTUK.has(it.kind):
		return [kotak(it)]
	var r := []
	for b in BENTUK[it.kind]:
		var c := Vector2(it.pos.x, it.pos.z) + putar(Vector2((b[0] + b[1]) * 0.5, (b[2] + b[3]) * 0.5), it.yaw)
		r.append({"c": c, "h": Vector2(b[1] - b[0], b[3] - b[2]) * 0.5, "yaw": it.yaw, "y0": it.pos.y, "y1": it.pos.y + b[4]})
	return r

# jarak tembak sinar ke kotak 3D; -1 bila meleset. normal ikut dikembalikan
static func tembak(o: Vector3, d: Vector3, b: Dictionary) -> Array:
	var p := putar(Vector2(o.x, o.z) - b.c, -b.yaw)
	var q := putar(Vector2(d.x, d.z), -b.yaw)
	var org := [p.x, o.y - (b.y0 + b.y1) * 0.5, p.y]
	var arah := [q.x, d.y, q.y]
	var h := [b.h.x, (b.y1 - b.y0) * 0.5, b.h.y]
	var t0 := -1e9
	var t1 := 1e9
	var sumbu := 0
	for i in 3:
		if abs(arah[i]) < 1e-6:
			if abs(org[i]) > h[i]:
				return [-1.0, Vector3.ZERO]
			continue
		var a: float = (-h[i] - org[i]) / arah[i]
		var c: float = (h[i] - org[i]) / arah[i]
		if min(a, c) > t0:
			t0 = min(a, c)
			sumbu = i
		t1 = min(t1, max(a, c))
	if t0 > t1 or t1 < 0.0 or t0 < 0.0:
		return [-1.0, Vector3.ZERO]
	var n := Vector3.ZERO
	var tanda: float = -sign(arah[sumbu])
	if sumbu == 1:
		n = Vector3(0, tanda, 0)
	else:
		var v := putar(Vector2(tanda, 0) if sumbu == 0 else Vector2(0, tanda), b.yaw)
		n = Vector3(v.x, 0, v.y)
	return [t0, n]

# barang pertama yang kena sinar di satu ruang
func bidik(ruang: String, o: Vector3, d: Vector3, kecuali = null) -> Array:
	var best = null
	var bt := 1e9
	var alas = null
	var at := 1e9
	for it in daftar:
		if it.ruang != ruang or is_same_item(it, kecuali):
			continue
		for b in bagian(it):
			var g: Dictionary = b.duplicate()
			g.h = b.h + Vector2(0.03, 0.03)               # benda kecil lebih mudah dibidik
			g.y1 = max(b.y1, b.y0 + 0.08) + 0.02
			var r := tembak(o, d, g)
			if r[0] < 0.0:
				continue
			if aset.benda_info[it.kind].jenis == "alas":
				if r[0] < at:
					at = r[0]
					alas = it
			elif r[0] < bt:
				bt = r[0]
				best = it
	if best == null and alas != null:
		return [alas, at]
	return [best, bt]

func is_same_item(a, b) -> bool:
	return b != null and a.node == b.node

# ada barang di atasnya?
func ditumpangi(it: Dictionary) -> bool:
	if aset.benda_info[it.kind].jenis == "alas":
		return false
	var b := kotak(it)
	for o in daftar:
		if o.ruang != it.ruang or o.node == it.node or aset.benda_info[o.kind].jenis == "alas":
			continue
		var c := kotak(o)
		if c.y0 > b.y0 + 0.02 and c.y0 < b.y1 + 0.04 and tumpang(b, c, 0.02):
			return true
	return false

# Cari tempat taruh dari sinar bidikan.
# env: {lantai, tembok: [], rak: [], larangan: [], pemain: Vector3}
# hasil: {pos, sah}
func cari_tempat(it: Dictionary, ruang: String, o: Vector3, d: Vector3, env: Dictionary) -> Dictionary:
	var t := 1e9
	var normal := Vector3.UP
	if d.y < -0.02:
		t = (env.lantai - o.y) / d.y
	for other in daftar:
		if other.ruang != ruang or other.node == it.node or aset.benda_info[other.kind].jenis == "alas":
			continue
		for b in bagian(other):
			var r := tembak(o, d, b)
			if r[0] >= 0.0 and r[0] < t:
				t = r[0]
				normal = r[1]
	for w in env.tembok:
		var b := kotak_tembok(w)
		b.y0 = env.lantai
		b.y1 = env.lantai + 2.6
		var r := tembak(o, d, b)
		if r[0] >= 0.0 and r[0] < t:
			t = r[0]
			normal = r[1]
	for s in env.rak:                                   # [x0,x1,z0,z1,y]
		if d.y < -0.02:
			var k: float = (s[4] - o.y) / d.y
			if k > 0.0 and k < t:
				var p := o + d * k
				if p.x >= s[0] and p.x <= s[1] and p.z >= s[2] and p.z <= s[3]:
					t = k
					normal = Vector3.UP
	var p: Vector3 = o + d * min(t, 6.0)
	var flat := Vector2(p.x - env.pemain.x, p.z - env.pemain.z)
	if t > 6.0 or flat.length() > 2.4:
		flat = flat.limit_length(1.8) if flat.length() > 0.01 else Vector2(0, -1)
		p.x = env.pemain.x + flat.x
		p.z = env.pemain.z + flat.y
		normal = Vector3.UP
	var kb := kotak(it, Vector3(p.x, 0, p.z))
	if abs(normal.y) < 0.5:                              # kena sisi: mundur sejauh setengah barang
		var n2 := Vector2(normal.x, normal.z).normalized()
		var r: float = abs(n2.dot(putar(Vector2(kb.h.x, 0), kb.yaw))) + abs(n2.dot(putar(Vector2(0, kb.h.y), kb.yaw)))
		p.x += n2.x * (r + 0.01)
		p.z += n2.y * (r + 0.01)
	# tumpuan tertinggi di bawah titik itu
	var y: float = env.lantai
	var titik := Vector2(p.x, p.z)
	for s in env.rak:
		if titik.x >= s[0] and titik.x <= s[1] and titik.y >= s[2] and titik.y <= s[3] and s[4] <= p.y + 0.14 and s[4] > y:
			y = s[4]
	for other in daftar:
		if other.ruang != ruang or other.node == it.node or aset.benda_info[other.kind].jenis == "alas":
			continue
		for b in bagian(other):
			if di_dalam(b, titik) and b.y1 <= p.y + 0.14 and b.y1 > y and b.y1 < env.lantai + 1.9:
				y = b.y1
	# geser keluar dari dinding
	var pos := Vector3(p.x, y, p.z)
	for ulang in 3:
		var k := kotak(it, pos)
		var ex: float = abs(putar(Vector2(k.h.x, 0), k.yaw).x) + abs(putar(Vector2(0, k.h.y), k.yaw).x)
		var ez: float = abs(putar(Vector2(k.h.x, 0), k.yaw).y) + abs(putar(Vector2(0, k.h.y), k.yaw).y)
		for w in env.tembok:
			var x0: float = w[0] - ex
			var x1: float = w[1] + ex
			var z0: float = w[2] - ez
			var z1: float = w[3] + ez
			var c: Vector2 = k.c
			if c.x > x0 + 0.001 and c.x < x1 - 0.001 and c.y > z0 + 0.001 and c.y < z1 - 0.001:
				var opsi := [[c.x - x0, Vector2(x0 - c.x, 0)], [x1 - c.x, Vector2(x1 - c.x, 0)], [c.y - z0, Vector2(0, z0 - c.y)], [z1 - c.y, Vector2(0, z1 - c.y)]]
				var m: Array = opsi[0]
				for q in opsi:
					if q[0] < m[0]:
						m = q
				pos.x += m[1].x
				pos.z += m[1].y
				k = kotak(it, pos)
	return {"pos": pos, "sah": sah(it, ruang, pos, env)}

func bagian_di(it: Dictionary, pos: Vector3) -> Array:
	var c: Dictionary = it.duplicate()
	c.pos = pos
	return bagian(c)

func sah(it: Dictionary, ruang: String, pos: Vector3, env: Dictionary) -> bool:
	var k := kotak(it, pos)
	var alas_diri: bool = aset.benda_info[it.kind].jenis == "alas"
	if Vector2(pos.x - env.pemain.x, pos.z - env.pemain.z).length() > 3.2:
		return false
	for w in env.tembok:
		if tumpang(k, kotak_tembok(w), 0.012):
			return false
	if not alas_diri:
		for w in env.larangan:
			if tumpang(k, kotak_tembok(w), 0.01):
				return false
	for other in daftar:
		if other.ruang != ruang or other.node == it.node:
			continue
		var alas_lain: bool = aset.benda_info[other.kind].jenis == "alas"
		if alas_diri != alas_lain:
			continue
		for a in bagian_di(it, pos):
			for b in bagian(other):
				if a.y0 < b.y1 - 0.012 and b.y0 < a.y1 - 0.012 and tumpang(a, b, 0.008):
					return false
	# tidak boleh menimpa pemain
	if not alas_diri and k.y0 < env.pemain.y + 1.6 and k.y1 > env.pemain.y + 0.05:
		if di_dalam(k, Vector2(env.pemain.x, env.pemain.z), 0.2):
			return false
	return true
