extends Reference
# Panel Toko dan Inventaris, dipakai di Lobby (LobiHud.gd) dan di permainan (Hud.gd).
# mode: "beli" / "upgrade" (Toko), "barang" / "perlengkapan" (Inventaris).

const Dagang := preload("res://src/Dagang.gd")
const UKURAN := Vector2(1040, 660)
const TAB := {
	"beli": [["beli", "BELI"], ["upgrade", "UPGRADE"]],
	"upgrade": [["beli", "BELI"], ["upgrade", "UPGRADE"]],
	"barang": [["barang", "BARANG"], ["perlengkapan", "PERLENGKAPAN"]],
	"perlengkapan": [["barang", "BARANG"], ["perlengkapan", "PERLENGKAPAN"]],
}

var gaya
var profil
var benda_info := {}                # res://assets/lt/benda.json
var tab_tampil := true              # di permainan tas hanya berisi barang (tanpa tab)

func kotak_panel(v: Vector2) -> Rect2:
	return Rect2(floor((v.x - UKURAN.x) * 0.5), floor((v.y - UKURAN.y) * 0.5), UKURAN.x, UKURAN.y)

func _tombol(id: String, r: Rect2) -> Dictionary:
	return {"id": id, "rect": r, "c": r.position + r.size * 0.5, "r": 0.0, "bulat": false, "tahan": false,
		"label": "", "ikon": "", "warna": Color.white}

# kartu Toko & perlengkapan: 5 kolom
func _kartu(r: Rect2, i: int) -> Rect2:
	return Rect2(r.position + Vector2(21 + (i % 5) * 202, 88 + (i / 5) * 250), Vector2(190, 238))

# petak barang di tas: 6 kolom
func _petak(r: Rect2, i: int) -> Rect2:
	return Rect2(r.position + Vector2(21 + (i % 6) * 168, 88 + (i / 6) * 122), Vector2(158, 112))

# isi tas berurutan seperti daftar ikon, supaya letaknya tidak berpindah-pindah
func isi_tas() -> Array:
	var r := []
	for id in Dagang.IKON:
		if profil.jumlah(id) > 0 and benda_info.has(id):
			r.append(id)
	return r

func tombol(v: Vector2, mode: String) -> Array:
	var r := kotak_panel(v)
	var t := [_tombol("tutup_info", Rect2(r.end.x - 84, r.position.y + 18, 62, 52))]
	if tab_tampil:
		for i in TAB[mode].size():
			t.append(_tombol("tab_" + TAB[mode][i][0], Rect2(r.position.x + 240 + i * 196, r.position.y + 18, 184, 52)))
	match mode:
		"beli":
			for i in Dagang.BELI.size():
				t.append(_tombol("beli_" + Dagang.BELI[i][0], _kartu(r, i)))
		"upgrade":
			for i in Dagang.UPGRADE.size():
				t.append(_tombol("up_" + Dagang.UPGRADE[i][0], _kartu(r, i)))
		"barang":
			var isi := isi_tas()
			for i in isi.size():
				t.append(_tombol("tas_" + isi[i], _petak(r, i)))
	return t

func _harga(c: CanvasItem, r: Rect2, harga: int) -> void:
	var cukup: bool = profil.koin >= harga
	gaya.kotak(c, r, Color(0.05, 0.42, 0.24) if cukup else Color(0.16, 0.18, 0.24),
		Color(0.45, 0.95, 0.65, 0.9) if cukup else Color(0.4, 0.45, 0.55, 0.8), 12, 2)
	var teks := str(harga)
	var w: float = gaya.lebar(teks, 20) + 30
	var x := floor(r.position.x + (r.size.x - w) * 0.5)
	gaya.koin(c, Vector2(x + 11, r.position.y + r.size.y * 0.5), 11)
	gaya.teks(c, Vector2(x + 30, floor(r.position.y + r.size.y * 0.5 + 7)), teks, 20, Color.white if cukup else Color(0.62, 0.66, 0.74))

func gambar(c: CanvasItem, v: Vector2, mode: String, ditekan: String, pesan := "", buruk := false) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, v), Color(0.0, 0.01, 0.04, 0.6))
	var r := kotak_panel(v)
	gaya.kotak(c, r, Color(0.045, 0.085, 0.2, 0.97), Color(0.45, 0.65, 1.0), 26, 4, 14)
	var toko := mode in ["beli", "upgrade"]
	gaya.tengah(c, Rect2(r.position + Vector2(24, 18), Vector2(200, 52)), c.tr("Toko" if toko else "Inventaris"), 32, gaya.KUNING)
	if tab_tampil:
		for i in TAB[mode].size():
			var rt := Rect2(r.position.x + 240 + i * 196, r.position.y + 18, 184, 52)
			var aktif: bool = TAB[mode][i][0] == mode
			gaya.kotak(c, rt, Color(0.08, 0.45, 0.95) if aktif else Color(0.1, 0.14, 0.3),
				Color(0.6, 0.85, 1.0) if aktif else Color(0.36, 0.46, 0.7), 16, 3 if aktif else 2)
			gaya.tengah(c, rt, c.tr(TAB[mode][i][1]), 20, Color.white if aktif else Color(0.72, 0.8, 0.95))
	gaya.chip_koin(c, r.position + Vector2(660, 24), profil.koin)
	gaya.tengah(c, Rect2(r.position + Vector2(794, 24), Vector2(148, 40)),
		c.tr("Tas %d/%d") % [profil.terisi(), profil.kapasitas()], 19, Color(1.0, 0.55, 0.45) if profil.penuh() else Color.white)
	var tutup := Rect2(r.end.x - 84, r.position.y + 18, 62, 52)
	gaya.kotak(c, tutup, Color(0.72, 0.12, 0.1) if ditekan != "tutup_info" else Color(0.9, 0.25, 0.2), Color(1, 0.65, 0.6), 16, 2)
	gaya.ikon(c, "silang", tutup.position + tutup.size * 0.5, 30)

	match mode:
		"beli":
			for i in Dagang.BELI.size():
				_kartu_beli(c, _kartu(r, i), Dagang.BELI[i], ditekan)
		"upgrade", "perlengkapan":
			for i in Dagang.UPGRADE.size():
				_kartu_alat(c, _kartu(r, i), Dagang.UPGRADE[i], ditekan, mode == "upgrade")
		"barang":
			var isi := isi_tas()
			for i in isi.size():
				_petak_tas(c, _petak(r, i), isi[i], ditekan)
			if isi.empty():
				gaya.tengah(c, Rect2(r.position + Vector2(20, 280), Vector2(r.size.x - 40, 40)),
					c.tr("Tas masih kosong. Beli barang di Toko."), 22, Color(0.66, 0.76, 0.9))

	var kaki := Rect2(r.position + Vector2(24, 604), Vector2(r.size.x - 48, 36))
	if pesan != "":
		gaya.kotak(c, kaki, Color(0.62, 0.08, 0.07, 0.94) if buruk else Color(0.04, 0.33, 0.28, 0.94), Color(1, 1, 1, 0.45), 12, 2)
		gaya.tengah(c, kaki, pesan, 18)
	else:
		var catatan := {
			"beli": "Barang masuk ke Inventaris. Di dalam kereta, tekan TAS untuk memakainya.",
			"upgrade": "Level senjata tersimpan, efeknya aktif setelah senjata hadir di game.",
			"barang": "Ketuk barang untuk memegangnya." if not tab_tampil else "Barang bisa dipakai di dalam permainan.",
			"perlengkapan": "Upgrade perlengkapan di Toko.",
		}
		gaya.tengah(c, kaki, c.tr(catatan[mode]), 17, Color(0.66, 0.76, 0.9), false)

func _bingkai_kartu(c: CanvasItem, r: Rect2, tekan: bool) -> void:
	gaya.kotak(c, r, Color(0.18, 0.28, 0.55, 0.96) if tekan else Color(0.09, 0.14, 0.3, 0.96), Color(0.4, 0.54, 0.9, 0.85), 18, 2)

func _kartu_beli(c: CanvasItem, r: Rect2, b: Array, ditekan: String) -> void:
	_bingkai_kartu(c, r, ditekan == "beli_" + b[0])
	gaya.barang(c, b[0], r.position + Vector2(r.size.x * 0.5, 66), 112)
	gaya.tengah(c, Rect2(r.position + Vector2(6, 122), Vector2(r.size.x - 12, 30)), c.tr(benda_info[b[0]].nama), 18)
	gaya.tengah(c, Rect2(r.position + Vector2(6, 154), Vector2(r.size.x - 12, 22)),
		c.tr("Punya: %d") % profil.jumlah(b[0]), 15, Color(0.66, 0.76, 0.9), false)
	_harga(c, Rect2(r.position + Vector2(20, 184), Vector2(r.size.x - 40, 42)), b[1])

func _kartu_alat(c: CanvasItem, r: Rect2, u: Array, ditekan: String, jual: bool) -> void:
	var id: String = u[0]
	var lv: int = profil.level(id)
	_bingkai_kartu(c, r, jual and ditekan == "up_" + id)
	gaya.barang(c, id, r.position + Vector2(r.size.x * 0.5, 58), 100)
	gaya.tengah(c, Rect2(r.position + Vector2(6, 106), Vector2(r.size.x - 12, 30)), c.tr(u[1]), 19)
	var ket: String = "Lv %d / %d" % [lv, u[2]]
	if id == "inventaris":
		ket += "  (%d slot)" % profil.kapasitas()
	gaya.tengah(c, Rect2(r.position + Vector2(6, 138), Vector2(r.size.x - 12, 22)), ket, 16, Color(1.0, 0.82, 0.25))
	var bilah := Rect2(r.position + Vector2(20, 166), Vector2(r.size.x - 40, 8))
	c.draw_rect(bilah, Color(0.04, 0.07, 0.15))
	c.draw_rect(Rect2(bilah.position, Vector2(floor(bilah.size.x * lv / float(u[2])), bilah.size.y)), Color(0.24, 0.72, 1.0))
	if not jual:
		return
	var rb := Rect2(r.position + Vector2(20, 184), Vector2(r.size.x - 40, 42))
	if profil.maksimum(id):
		gaya.kotak(c, rb, Color(0.62, 0.44, 0.05), Color(1.0, 0.86, 0.4), 12, 2)
		gaya.tengah(c, rb, c.tr("MAKS"), 20)
	else:
		_harga(c, rb, profil.harga_upgrade(id))

func _petak_tas(c: CanvasItem, r: Rect2, id: String, ditekan: String) -> void:
	_bingkai_kartu(c, r, ditekan == "tas_" + id)
	gaya.barang(c, id, r.position + Vector2(r.size.x * 0.5, 45), 82)
	gaya.tengah(c, Rect2(r.position + Vector2(4, 84), Vector2(r.size.x - 8, 24)), c.tr(benda_info[id].nama), 15)
	var n = "x%d" % profil.jumlah(id)
	gaya.teks(c, Vector2(r.end.x - gaya.lebar(n, 18) - 12, r.position.y + 26), n, 18, Color(1.0, 0.82, 0.25))
