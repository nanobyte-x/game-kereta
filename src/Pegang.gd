extends Reference
# Membidik, mengangkat (tahan tombol tangan 1,5 detik), memutar, menaruh, makan & minum.

const LAMA_ANGKAT := 1.5
const JANGKAUAN := 2.6
const F := 1.25
const Barang := preload("res://src/Barang.gd")
const Status := preload("res://src/Status.gd")

var barang
var pemain
var train
var world
var aset
var sim
var status               # diisi Main (kondisi pemain)

var pegang = null            # barang yang sedang dipegang
var asal := {}               # posisi sebelum diangkat (untuk batal)
var dari_tas := false          # barang di tangan berasal dari tas
var bidikan = null           # barang di tengah tanda +
var tahan := 0.0             # 0..LAMA_ANGKAT
var sah := false
var putaran := 0.0
var _ghost := []
var _lepas_dulu := false

signal pesan(teks, buruk)
signal bunyi(nama)

func setup(b, p, t, w, a, s) -> void:
	barang = b
	pemain = p
	train = t
	world = w
	aset = a
	sim = s
	for c in [Color(0.35, 1.0, 0.5, 0.55), Color(1.0, 0.25, 0.2, 0.55)]:
		var m := SpatialMaterial.new()
		m.flags_unshaded = true
		m.flags_transparent = true
		m.albedo_color = c
		_ghost.append(m)

# ruang yang berlaku untuk pemain sekarang: [[nama, transform ke dunia]]
func ruang_aktif() -> Array:
	if pemain.dalam:
		return [["kereta", pemain.rangka()]]
	var r := [["dunia", Transform()]]
	var st: int = world.stasiun_dekat(sim.distance, 90.0)
	if st >= 0:
		r.push_front(["s%d" % st, world.stasiun[st].node.global_transform])
	return r

func _sinar(t: Transform) -> Array:
	var inv := t.affine_inverse()
	var c: Transform = pemain.cam.global_transform
	var o = inv.xform(c.origin)
	var d: Vector3 = inv.basis.xform(-c.basis.z).normalized()
	var badan: Vector3 = inv.xform(pemain.dunia())
	return [o, d, badan]

# ruang kereta: titik pemain sudah dalam koordinat rangkaian
func cari_bidikan() -> void:
	bidikan = null
	if pegang != null or pemain.duduk:
		return
	var best := 1e9
	for r in ruang_aktif():
		var s := _sinar(r[1])
		var hasil: Array = barang.bidik(r[0], s[0], s[1])
		if hasil[0] == null:
			continue
		var kena: Vector3 = s[0] + s[1] * hasil[1]
		var kepala: Vector3 = s[2] + Vector3(0, 1.4, 0)
		if kena.distance_to(kepala) > JANGKAUAN or hasil[1] >= best:
			continue
		if _terhalang(r[0], s[0], s[1], hasil[1]):
			continue
		best = hasil[1]
		bidikan = hasil[0]

# ada dinding di antara mata dan barang?
func _terhalang(ruang: String, o: Vector3, d: Vector3, jarak: float) -> bool:
	for w in _tembok(ruang):
		var b := Barang.kotak_tembok(w)
		b.y0 = -1.0
		b.y1 = 4.0
		if w[1] - w[0] > 0.3 and w[3] - w[2] > 0.3:     # perabot bawaan boleh dilewati pandang
			continue
		var r: Array = Barang.tembak(o, d, b)
		if r[0] >= 0.0 and r[0] < jarak - 0.05:
			return true
	return false

func _tembok(ruang: String) -> Array:
	if ruang == "kereta":
		return train.tembok()
	if ruang.begins_with("s"):
		return world.tembok_stasiun(int(ruang.substr(1)))
	return []

func _larangan(ruang: String) -> Array:
	var r := []
	if ruang == "kereta":
		for d in train.pintu_geser:
			r.append([-0.55, 0.55, d.z - 0.42, d.z + 0.42])
		for pz in train.pintu_luar_z():
			r.append([-1.5, -0.8, pz[0], pz[1]])
		r.append([-0.4, 0.4, -1.32, -0.6])           # kursi masinis
		for g in [[2.5, 3.45], [9.75, 10.65]]:
			r.append([-0.55, 0.55, g[0], g[1]])
	elif ruang.begins_with("s"):
		r.append([-7.3, -6.0, 8.3, 9.8])             # depan pintu toko
	return r

func _env(ruang: String, badan: Vector3) -> Dictionary:
	var lantai := F
	var rak := []
	if ruang.begins_with("s"):
		lantai = world.lantai_stasiun(badan)
		rak = world.stasiun[int(ruang.substr(1))].data.rak
	elif ruang == "dunia":
		lantai = world.lantai(badan, sim.distance)
	return {"lantai": lantai, "tembok": _tembok(ruang), "rak": rak, "larangan": _larangan(ruang), "pemain": badan}

# ---------------------------------------------------------------- loop
func update(dt: float, tombol_tangan: bool) -> void:
	if _lepas_dulu and not tombol_tangan:
		_lepas_dulu = false
	if pegang == null:
		cari_bidikan()
		if tombol_tangan and bidikan != null and not _lepas_dulu:
			if barang.ditumpangi(bidikan):
				emit_signal("pesan", tr("Ada barang di atasnya, angkat itu dulu"), true)
				_lepas_dulu = true
				tahan = 0.0
				return
			tahan += dt
			if tahan >= LAMA_ANGKAT:
				_angkat(bidikan)
		else:
			tahan = max(0.0, tahan - dt * 4.0)
		return
	tahan = 0.0
	_bayangan()

func _angkat(it: Dictionary) -> void:
	_lepas_dulu = true
	tahan = 0.0
	asal = {"ruang": it.ruang, "pos": it.pos, "yaw": it.yaw, "pitch": it.pitch}
	pegang = it
	dari_tas = false
	bidikan = null
	barang.daftar.erase(it)
	var t := _xform_ruang(it.ruang)
	var f: Vector3 = t.basis.inverse().xform(-pemain.cam.global_transform.basis.z)
	putaran = wrapf(it.yaw - atan2(-f.x, -f.z), -PI, PI)
	emit_signal("bunyi", "pick")
	_bayangan()

# keluarkan barang dari tas ke tangan; baru benar-benar berpindah saat ditaruh / dipakai
func ambil_dari_tas(kind: String) -> void:
	if pegang != null or pemain.duduk:
		return
	var r: Array = ruang_aktif()[0]
	pegang = {"kind": kind, "ruang": r[0], "pos": Vector3(), "yaw": 0.0, "pitch": 0, "node": aset.benda(kind)}
	dari_tas = true
	asal = {}
	bidikan = null
	putaran = 0.0
	tahan = 0.0
	emit_signal("bunyi", "pick")
	_bayangan()

# barang di tangan dilepas tanpa ditaruh di dunia (masuk tas)
func lepas_ke_tas() -> void:
	if pegang == null:
		return
	if pegang.node.get_parent() != null:
		pegang.node.queue_free()
	else:
		pegang.node.free()
	pegang = null
	dari_tas = false

# boleh dimasukkan tas: bukan perabot atau alas
func bisa_disimpan() -> bool:
	return pegang != null and not jenis() in ["perabot", "alas"]

func _xform_ruang(ruang: String) -> Transform:
	if ruang == "kereta":
		return pemain.rangka() if pemain.dalam else train.vehicles[0].node.global_transform
	if ruang.begins_with("s"):
		return world.stasiun[int(ruang.substr(1))].node.global_transform
	return Transform()

# pratinjau tempat taruh
func _bayangan() -> void:
	var ruangan := ruang_aktif()
	var r: Array = ruangan[0]
	if ruangan.size() > 1:                           # di luar stasiun -> koordinat dunia
		var l: Vector3 = r[1].affine_inverse().xform(pemain.dunia())
		if not (l.x > -22.0 and l.x < 6.0 and l.z > -28.0 and l.z < 38.0):
			r = ruangan[1]
	var s := _sinar(r[1])
	var f: Vector3 = s[1]
	pegang.ruang = r[0]
	pegang.yaw = wrapf(atan2(-f.x, -f.z) + putaran, -PI, PI)
	pegang.pos = s[2]
	var env := _env(r[0], s[2])
	var hasil: Dictionary = barang.cari_tempat(pegang, r[0], s[0], s[1], env)
	pegang.pos = hasil.pos
	sah = hasil.sah
	barang.pasang(pegang)
	pegang.node.material_override = _ghost[0 if sah else 1]

func taruh() -> bool:
	if pegang == null:
		return false
	if not sah:
		emit_signal("pesan", tr("Tidak muat di situ"), true)
		return false
	pegang.node.material_override = aset.mat_bake("benda")
	barang.daftar.append(pegang)
	pegang = null
	dari_tas = false
	emit_signal("bunyi", "place")
	return true

func putar(arah: int) -> void:              # +1 = putar kanan
	if pegang != null:
		putaran = wrapf(putaran - arah * PI / 12.0, -PI, PI)

func guling() -> void:
	if pegang != null:
		pegang.pitch = (pegang.pitch + 1) % 4

func jenis() -> String:
	return "" if pegang == null else aset.benda_info[pegang.kind].jenis

func nama() -> String:
	if pegang != null:
		return aset.benda_info[pegang.kind].nama
	if bidikan != null:
		return aset.benda_info[bidikan.kind].nama
	return ""

# obat-obatan yang bisa dipakai (tombol PAKAI)
func obat() -> bool:
	return pegang != null and pegang.kind in Status.OBAT

func konsumsi() -> bool:
	var j := jenis()
	if not (j in ["makanan", "minuman"] or obat()):
		return false
	if obat() and status != null and pegang.kind != "obat" and status.health >= Status.PENUH - 0.5:
		emit_signal("pesan", tr("Health masih penuh"), true)
		return false
	var kata := "Makan %s" if j == "makanan" else ("Minum %s" if j == "minuman" else "Memakai %s")
	emit_signal("pesan", tr(kata) % tr(nama()).to_lower(), false)
	emit_signal("bunyi", "eat" if j == "makanan" else ("drink" if j == "minuman" else "pick"))
	if status != null:
		status.pakai(pegang.kind)
	pegang.node.queue_free()
	pegang = null
	dari_tas = false
	return true

# kembalikan barang yang dipegang ke tempat semula
func batal() -> void:
	if pegang == null:
		return
	if dari_tas:                       # kembali ke tas
		lepas_ke_tas()
		return
	for k in asal:
		pegang[k] = asal[k]
	pegang.node.material_override = aset.mat_bake("benda")
	barang.daftar.append(pegang)
	barang.pasang(pegang)
	pegang = null
