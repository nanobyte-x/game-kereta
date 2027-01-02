extends Node
# Alur aplikasi: layar loading -> Lobby -> (MULAI) layar loading -> permainan -> (Kembali) Lobby.

const Atur := preload("res://src/Atur.gd")
const Bahasa := preload("res://src/Bahasa.gd")
const Kecerahan := preload("res://src/Kecerahan.gd")
const Sfx := preload("res://src/Sfx.gd")
const Muat := preload("res://src/Muat.gd")
const Main := preload("res://src/Main.gd")
const Lobi := preload("res://src/Lobi.gd")

const LAMA_MIN := 2200              # milidetik: cukup untuk membaca satu tips

var atur
var sfx
var kecerahan
var muat
var adegan                          # Lobi atau Main yang sedang tampil
var sibuk := false
var _tahan := []                    # sumber daya yang dimuat lebih dulu

func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	get_tree().set_quit_on_go_back(false)
	atur = Atur.new()
	atur.muat(Main.baca_simpanan())
	Bahasa.pasang(atur.d.bahasa)
	kecerahan = Kecerahan.new()
	add_child(kecerahan)
	terapkan_kecerahan()
	muat = Muat.new()
	add_child(muat)
	buka_lobi()

func terapkan_kecerahan() -> void:
	kecerahan.terapkan(atur.d.kecerahan)

func buka_lobi() -> void:
	_buka("lobi")

func mulai_main() -> void:
	_buka("main")

# berkas besar yang dimuat lebih dulu supaya bilah kemajuan benar-benar bergerak
func _berkas(jenis: String) -> Array:
	var r := ["res://assets/karakter/character.glb"]
	if jenis == "lobi":
		for n in ["lobi_lantai", "lobi_gedung", "lobi"]:
			r += ["res://assets/lt/%s.glb" % n, "res://assets/lt/%s.jpg" % n]
		r.append("res://assets/lt/lobi_air.glb")
		for n in ["toko", "kelas", "misi", "pencapaian"]:
			r.append("res://assets/ui/gedung/%s_%s.png" % [n, atur.d.bahasa])
	else:
		for n in ["kabin", "genset", "tinggal", "toko", "benda"]:
			r += ["res://assets/lt/%s.glb" % n, "res://assets/lt/%s.jpg" % n]
		for n in ["lt_lok", "lt_genset", "lt_tinggal"]:
			r.append("res://assets/lt/%s.glb" % n)
		r.append("res://assets/lt/tanda.jpg")
	return r

func _bingkai() -> void:
	yield(get_tree(), "idle_frame")

func _buka(jenis: String) -> void:
	if sibuk:
		return
	sibuk = true
	var awal := OS.get_ticks_msec()
	muat.tampil()
	move_child(muat, get_child_count() - 1)     # menerima sentuhan lebih dulu daripada adegan
	yield(_bingkai(), "completed")
	yield(_bingkai(), "completed")
	if sfx == null:
		sfx = Sfx.new()                          # sekali saja: bunyi buatan kode dibuat di sini
		add_child(sfx)
		sfx.volume(atur.d.vol_utama, atur.d.vol_musik, atur.d.vol_efek, atur.d.vol_lingkungan)
	sfx.diam()
	if adegan != null:
		adegan.queue_free()
		adegan = null
		yield(_bingkai(), "completed")
	muat.maju(0.04)

	# 1) baca berkas
	var daftar := _berkas(jenis)
	var baru := []
	var porsi := 0.8 if jenis == "lobi" else 0.6
	var t := OS.get_ticks_msec()
	for i in daftar.size():
		var l := ResourceLoader.load_interactive(daftar[i])
		if l != null:
			while l.poll() == OK:
				pass
			baru.append(l.get_resource())
			l = null                                # lepaskan, atau load() berikutnya dikira melingkar
		muat.maju(0.04 + porsi * (i + 1) / daftar.size())
		if OS.get_ticks_msec() - t > 30:
			yield(_bingkai(), "completed")
			t = OS.get_ticks_msec()
	_tahan = baru

	# 2) bangun adegan
	if jenis == "lobi":
		adegan = Lobi.new()
		adegan.atur = atur
		adegan.sfx = sfx
		adegan.ada_simpanan = not Main.baca_simpanan().empty()
		add_child(adegan)
		adegan.connect("mulai", self, "mulai_main")
	else:
		adegan = Main.new()
		adegan.name = "Main"
		adegan.bertahap = true
		adegan.atur = atur
		adegan.sfx = sfx
		adegan.kecerahan = kecerahan
		add_child(adegan)
		adegan.connect("ke_lobi", self, "buka_lobi")
		for i in Main.LANGKAH.size():
			adegan.call(Main.LANGKAH[i])
			muat.maju(0.04 + porsi + (0.94 - porsi) * (i + 1) / Main.LANGKAH.size())
			yield(_bingkai(), "completed")
	move_child(muat, get_child_count() - 1)

	# 3) beberapa bingkai pemanasan: shader dikompilasi di balik layar loading
	for i in 3:
		yield(_bingkai(), "completed")
	muat.maju(1.0)
	while OS.get_ticks_msec() - awal < LAMA_MIN or not muat.penuh():
		yield(_bingkai(), "completed")
	muat.selesai()
	sibuk = false

func _notification(what: int) -> void:
	# saat ditutup, adegan bisa sudah dibebaskan lebih dulu daripada App
	if sibuk or what == NOTIFICATION_PREDELETE:
		return
	if is_instance_valid(adegan) and adegan is Lobi:
		if what == MainLoop.NOTIFICATION_WM_GO_BACK_REQUEST:
			adegan.kembali()
		elif what == MainLoop.NOTIFICATION_WM_QUIT_REQUEST:
			atur.simpan()
			get_tree().quit()
		elif what == MainLoop.NOTIFICATION_WM_FOCUS_OUT:
			adegan.hud.lepas_semua()
	elif adegan == null and what == MainLoop.NOTIFICATION_WM_QUIT_REQUEST:
		get_tree().quit()
