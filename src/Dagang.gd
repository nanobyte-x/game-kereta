extends Reference
# Isi Toko: barang yang dibeli per satuan dan perlengkapan yang bisa di-upgrade.
# Harga dari dokumen desain (Location-1.md, "Isi Toko").

# [id benda, harga per 1x beli]
const BELI := [
	["perban", 5], ["senter", 5], ["sarden", 5], ["kotak_p3k", 10], ["botol_air", 5],
	["roti", 5], ["biskuit", 5], ["obat", 5], ["baterai", 5], ["kompas", 5],
]

# [id, nama, level maksimum]
const UPGRADE := [
	["pisau", "Pisau", 5], ["tongkat", "Tongkat", 10], ["kapak", "Kapak", 15], ["pistol", "Pistol", 20],
	["ak47", "AK-47", 25], ["sks", "SKS", 25], ["mg3", "MG-3", 25], ["m60", "M60", 25],
	["inventaris", "Inventaris", 10],
]

# urutan petak di assets/ui/barang.png (dibuat tools/ui/buat_ikon_barang.py)
const IKON := [
	"perban", "senter", "sarden", "kotak_p3k", "botol_air", "roti", "biskuit", "obat", "baterai", "kompas",
	"soda", "cokelat", "apel", "keripik", "kacang", "mi_cup", "cangkir", "buku", "lentera", "laptop",
	"radio", "lampu_meja", "tanaman",
	"pisau", "tongkat", "kapak", "pistol", "ak47", "sks", "mg3", "m60", "inventaris",
]

const HARGA_AWAL := 20              # upgrade pertama tiap perlengkapan
const HARGA_NAIK := 5               # lalu naik tiap kali: 20, 25, 30, ...
const SLOT_AWAL := 10               # isi tas di level 1
const SLOT_NAIK := 2                # tambahan tiap level

static func harga_beli(id: String) -> int:
	for b in BELI:
		if b[0] == id:
			return b[1]
	return -1

static func upgrade(id: String) -> Array:
	for u in UPGRADE:
		if u[0] == id:
			return u
	return []
