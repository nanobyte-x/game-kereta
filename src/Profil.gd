extends Reference
# Milik pemain yang tetap ada walau perjalanan diulang: koin, isi inventaris, level upgrade.
# Disimpan di user://profil.json (simpan.json hanya untuk perjalanan yang sedang jalan).

const Dagang := preload("res://src/Dagang.gd")
const BERKAS := "user://profil.json"

var koin := 0
var tas := {}                       # id benda -> jumlah
var tingkat := {}                   # id upgrade -> level (1 = belum pernah di-upgrade)

func muat() -> void:
	koin = 0
	tas = {}
	tingkat = {}
	var f := File.new()
	if not f.file_exists(BERKAS) or f.open(BERKAS, File.READ) != OK:
		return
	var d = parse_json(f.get_as_text())
	f.close()
	if typeof(d) != TYPE_DICTIONARY:
		return
	koin = int(max(0, d.get("koin", 0)))
	var t = d.get("tas", {})
	if typeof(t) == TYPE_DICTIONARY:
		for k in t:
			if int(t[k]) > 0:
				tas[k] = int(t[k])
	var u = d.get("tingkat", {})
	if typeof(u) == TYPE_DICTIONARY:
		for k in u:
			var a: Array = Dagang.upgrade(k)
			if not a.empty():
				tingkat[k] = int(clamp(int(u[k]), 1, a[2]))

func simpan() -> void:
	var f := File.new()
	if f.open(BERKAS, File.WRITE) == OK:
		f.store_string(to_json({"v": 1, "koin": koin, "tas": tas, "tingkat": tingkat}))
		f.close()

# ---------------------------------------------------------------- inventaris
func level(id: String) -> int:
	return int(tingkat.get(id, 1))

func kapasitas() -> int:
	return Dagang.SLOT_AWAL + Dagang.SLOT_NAIK * (level("inventaris") - 1)

func terisi() -> int:
	var n := 0
	for k in tas:
		n += tas[k]
	return n

func jumlah(id: String) -> int:
	return int(tas.get(id, 0))

func penuh() -> bool:
	return terisi() >= kapasitas()

func taruh(id: String) -> bool:
	if penuh():
		return false
	tas[id] = jumlah(id) + 1
	return true

func keluarkan(id: String) -> bool:
	if jumlah(id) <= 0:
		return false
	tas[id] -= 1
	if tas[id] <= 0:
		tas.erase(id)
	return true

# ---------------------------------------------------------------- Toko
# hasil: "" bila berhasil, selain itu alasannya ("koin", "penuh", "maks")
func beli(id: String) -> String:
	var h: int = Dagang.harga_beli(id)
	if h < 0:
		return "maks"
	if penuh():
		return "penuh"
	if koin < h:
		return "koin"
	koin -= h
	taruh(id)
	simpan()
	return ""

func maksimum(id: String) -> bool:
	return level(id) >= Dagang.upgrade(id)[2]

func harga_upgrade(id: String) -> int:
	return Dagang.HARGA_AWAL + Dagang.HARGA_NAIK * (level(id) - 1)

func upgrade(id: String) -> String:
	if Dagang.upgrade(id).empty() or maksimum(id):
		return "maks"
	var h := harga_upgrade(id)
	if koin < h:
		return "koin"
	koin -= h
	tingkat[id] = level(id) + 1
	simpan()
	return ""
