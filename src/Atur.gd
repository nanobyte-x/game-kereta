extends Reference
# Pengaturan pemain, disimpan di user://atur.cfg (terpisah dari simpanan permainan).

const BERKAS := "user://atur.cfg"
const AWAL := {
	"gfx": 1, "salju": true, "res_otomatis": true,
	"peka": 1.0, "getar": true,
	"vol_utama": 100, "vol_musik": 70, "vol_efek": 100, "vol_lingkungan": 100,
	"bahasa": "id",
	"tampil_fps": true, "tampil_nama": true, "tampil_notif": true, "kecerahan": 100,
	"panel_lok": false,
}

var d := AWAL.duplicate()

# lama = isi simpan.json versi 0.5 (gfx, peka, suara dulu disimpan di sana)
func muat(lama: Dictionary) -> void:
	var c := ConfigFile.new()
	if c.load(BERKAS) == OK:
		for k in AWAL:
			var v = c.get_value("atur", k, AWAL[k])
			if typeof(v) == typeof(AWAL[k]) or (typeof(AWAL[k]) == TYPE_REAL and typeof(v) == TYPE_INT):
				d[k] = v
	elif not lama.empty():
		d.gfx = int(lama.get("gfx", 1))
		d.peka = [0.6, 1.0, 1.6][int(clamp(lama.get("peka", 1), 0, 2))]
		if not lama.get("suara", true):
			d.vol_utama = 0
	d.gfx = int(clamp(d.gfx, 0, 2))
	if not d.bahasa in ["id", "en"]:
		d.bahasa = "id"

func simpan() -> void:
	var c := ConfigFile.new()
	for k in d:
		c.set_value("atur", k, d[k])
	c.save(BERKAS)
