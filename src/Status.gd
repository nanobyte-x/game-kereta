extends Reference
# Kondisi pemain: Health, Haus, Lapar, Stamina (0..100, penuh = bagus).
# Haus dan Lapar turun pelan-pelan; stamina dipakai untuk lari; health turun
# bila haus/lapar habis dan pulih sendiri bila keduanya cukup.

const PENUH := 100.0
const LAPAR_HABIS := 1800.0         # detik dari penuh sampai kosong
const HAUS_HABIS := 1320.0
const STAMINA_LARI := 7.0           # per detik saat lari
const STAMINA_PULIH := 9.0          # per detik saat tidak lari
const STAMINA_JEDA := 1.0           # detik sebelum mulai pulih
const STAMINA_BANGKIT := 25.0       # setelah habis, baru bisa lari lagi di sini
const HEALTH_LAPAR := 600.0         # detik health habis karena lapar
const HEALTH_HAUS := 420.0          # ... karena haus
const HEALTH_PULIH := 900.0         # detik health penuh bila haus & lapar cukup
const KURANG := 20.0                # di bawah ini bar berkedip

# pengaruh tiap barang yang bisa dimakan / diminum / dipakai
const EFEK := {
	"sarden": {"lapar": 35},
	"roti": {"lapar": 25},
	"biskuit": {"lapar": 18},
	"mi_cup": {"lapar": 40, "haus": 5},
	"apel": {"lapar": 15, "haus": 8},
	"cokelat": {"lapar": 12, "stamina": 30},
	"keripik": {"lapar": 15, "haus": -5},
	"kacang": {"lapar": 18},
	"botol_air": {"haus": 40},
	"soda": {"haus": 25, "stamina": 20},
	"perban": {"health": 25},
	"kotak_p3k": {"health": 70},
	"obat": {"health": 15, "stamina": 30},
}
# barang jenis "alat" yang bisa dipakai lewat tombol PAKAI
const OBAT := ["perban", "kotak_p3k", "obat"]

var health := PENUH
var haus := PENUH
var lapar := PENUH
var stamina := PENUH
var lelah := false                  # stamina habis, tunggu pulih
var _jeda := 0.0

func bisa_lari() -> bool:
	return not lelah and stamina > 0.0

func update(dt: float, lari: bool) -> void:
	var boros := 2.0 if lari else 1.0
	lapar = max(0.0, lapar - PENUH / LAPAR_HABIS * boros * dt)
	haus = max(0.0, haus - PENUH / HAUS_HABIS * boros * dt)
	if lari:
		_jeda = STAMINA_JEDA
		stamina = max(0.0, stamina - STAMINA_LARI * dt)
		if stamina <= 0.0:
			lelah = true
	else:
		_jeda = max(0.0, _jeda - dt)
		if _jeda <= 0.0:
			var k := 0.5 if lapar < KURANG or haus < KURANG else 1.0
			stamina = min(PENUH, stamina + STAMINA_PULIH * k * dt)
		if stamina >= STAMINA_BANGKIT:
			lelah = false
	var turun := 0.0
	if lapar <= 0.0:
		turun += PENUH / HEALTH_LAPAR
	if haus <= 0.0:
		turun += PENUH / HEALTH_HAUS
	if turun > 0.0:
		health = max(0.0, health - turun * dt)
	elif lapar > 40.0 and haus > 40.0:
		health = min(PENUH, health + PENUH / HEALTH_PULIH * dt)

func pakai(kind: String) -> void:
	var e: Dictionary = EFEK.get(kind, {})
	health = clamp(health + e.get("health", 0), 0.0, PENUH)
	haus = clamp(haus + e.get("haus", 0), 0.0, PENUH)
	lapar = clamp(lapar + e.get("lapar", 0), 0.0, PENUH)
	stamina = clamp(stamina + e.get("stamina", 0), 0.0, PENUH)
	if stamina >= STAMINA_BANGKIT:
		lelah = false

func tidur() -> void:
	stamina = PENUH
	lelah = false
	health = min(PENUH, health + 30.0)
	lapar = max(0.0, lapar - 10.0)
	haus = max(0.0, haus - 15.0)

# bangun lagi setelah pingsan
func bangun() -> void:
	health = 40.0
	haus = max(haus, 35.0)
	lapar = max(lapar, 35.0)
	stamina = PENUH
	lelah = false

func ke_data() -> Array:
	return [stepify(health, 0.1), stepify(haus, 0.1), stepify(lapar, 0.1), stepify(stamina, 0.1)]

func dari_data(d) -> void:
	if typeof(d) != TYPE_ARRAY or d.size() != 4:
		return
	health = clamp(float(d[0]), 1.0, PENUH)
	haus = clamp(float(d[1]), 0.0, PENUH)
	lapar = clamp(float(d[2]), 0.0, PENUH)
	stamina = clamp(float(d[3]), 0.0, PENUH)
