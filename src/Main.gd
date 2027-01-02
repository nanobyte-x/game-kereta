extends Spatial
# Last Train: perakit dunia, kereta, pemain, barang, waktu, mode Otomatis, simpan.
# Di bawah App.gd dunia dibangun bertahap (LANGKAH) supaya layar loading bisa bergerak.

signal ke_lobi()

const Atur := preload("res://src/Atur.gd")
const Bahasa := preload("res://src/Bahasa.gd")
const Kecerahan := preload("res://src/Kecerahan.gd")
const Profil := preload("res://src/Profil.gd")
const Stasiun := preload("res://src/Stasiun.gd")
const Status := preload("res://src/Status.gd")
const LANGKAH := ["_muat_dasar", "_muat_dunia", "_muat_kereta", "_muat_barang", "_muat_pemain", "_muat_hud"]

const F := 1.25
const SIMPAN := "user://simpan.json"
const FASE := [
	{"nama": "PAGI", "lama": 270.0, "atas": Color(0.36, 0.47, 0.68), "ufuk": Color(0.86, 0.78, 0.76),
		"amb": Color(0.74, 0.74, 0.82), "amb_e": 0.62, "matahari": Color(1.0, 0.86, 0.74), "matahari_e": 0.6,
		"sudut": -22.0, "redup": Color(1.0, 0.97, 0.95), "malam": 0.15},
	{"nama": "SIANG", "lama": 335.0, "atas": Color(0.42, 0.56, 0.74), "ufuk": Color(0.78, 0.83, 0.9),
		"amb": Color(0.76, 0.8, 0.88), "amb_e": 0.7, "matahari": Color(1.0, 0.96, 0.9), "matahari_e": 0.65,
		"sudut": -48.0, "redup": Color(1.08, 1.08, 1.08), "malam": 0.0},
	{"nama": "SORE", "lama": 275.0, "atas": Color(0.24, 0.27, 0.46), "ufuk": Color(0.93, 0.6, 0.42),
		"amb": Color(0.72, 0.6, 0.62), "amb_e": 0.55, "matahari": Color(1.0, 0.6, 0.34), "matahari_e": 0.65,
		"sudut": -12.0, "redup": Color(1.0, 0.9, 0.82), "malam": 0.5},
	{"nama": "MALAM", "lama": 300.0, "atas": Color(0.012, 0.022, 0.06), "ufuk": Color(0.07, 0.1, 0.18),
		"amb": Color(0.32, 0.4, 0.62), "amb_e": 0.5, "matahari": Color(0.5, 0.62, 0.95), "matahari_e": 0.28,
		"sudut": -55.0, "redup": Color(0.8, 0.8, 0.9), "malam": 1.0},
]
var sim
var track
var mats
var aset
var world
var train
var barang
var pemain
var pegang
var sfx
var hud
var env: Environment
var langit
var salju
var layar3d
var sun: DirectionalLight
var menu
var atur
var kecerahan
var bertahap := false               # true: langkah muat dipanggil satu per satu oleh App
var siap := false
var _tersimpan := {}

var fase := 0
var fase_t := 0.0
var auto_on := false
var auto_siap := false
var auto_tujuan := 0
var night := 0.0
var profil                          # koin & inventaris (Profil.gd)
var status                          # Health, Haus, Lapar, Stamina (Status.gd)
var _lelah_lalu := false
var ke := 0                         # checkpoint terakhir (indeks nama stasiun)
var upah := 0.0                     # koin checkpoint terakhir
var _sudah_jalan := false           # sudah bergerak sejak checkpoint terakhir

var _grab := {}
var _hud_t := 0.0
var _screen_t := 0.0
var _vis_t := 0.0
var _langit_t := 0.0
var _simpan_t := 20.0
var _tidur_t := -1.0
var _pingsan_tidur := false         # layar gelap karena pingsan, bukan tidur
var _stopping_lalu := false

func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	get_tree().set_quit_on_go_back(false)
	set_process(false)
	set_physics_process(false)
	if not bertahap:
		for f in LANGKAH:
			call(f)

func _muat_dasar() -> void:
	if atur == null:
		atur = Atur.new()
		atur.muat(baca_simpanan())
		Bahasa.pasang(atur.d.bahasa)
	sim = load("res://src/Sim.gd").new()
	track = load("res://src/Track.gd").new()
	mats = load("res://src/Materials.gd").new()
	aset = load("res://src/Aset.gd").new()

	layar3d = load("res://src/Layar3D.gd").new()
	add_child(layar3d)
	_environment()

func _muat_dunia() -> void:
	world = load("res://src/World.gd").new()
	layar3d.vp.add_child(world)
	world.build(track, mats, aset)


func _muat_kereta() -> void:
	train = load("res://src/Train.gd").new()
	layar3d.vp.add_child(train)
	train.build(track, mats, aset, sim, "res://assets/font/DejaVuSans-Bold.ttf")


func _muat_barang() -> void:
	var st_isi := []                   # barang toko ikut disembunyikan bila jauh
	for st in world.stasiun:
		st_isi.append(st.isi)
	barang = load("res://src/Barang.gd").new()
	barang.setup(aset, train, st_isi)
	var dunia_node := Spatial.new()
	layar3d.vp.add_child(dunia_node)
	barang.dunia_node = dunia_node

	randomize()
	profil = Profil.new()
	profil.muat()
	status = Status.new()
	sim.distance = track.stations[0].s
	_tersimpan = _muat()
	_pasang_nama()
	train.update_train(sim.distance, 0.0, 0.0)
	_isi_barang(_tersimpan)

func _muat_pemain() -> void:
	pemain = load("res://src/Pemain.gd").new()
	layar3d.vp.add_child(pemain)
	pemain.setup(train, world, barang, sim, aset, track)

	pegang = load("res://src/Pegang.gd").new()
	pegang.setup(barang, pemain, train, world, aset, sim)
	pegang.status = status


func _muat_hud() -> void:
	if sfx == null:
		sfx = load("res://src/Sfx.gd").new()
		add_child(sfx)

	var layer := CanvasLayer.new()
	add_child(layer)
	hud = load("res://src/Hud.gd").new()
	hud.sim = sim
	hud.atur = atur
	hud.profil = profil
	hud.status = status
	layer.add_child(hud)
	hud.dagang.benda_info = aset.benda_info
	hud.help = _tersimpan.empty()
	menu = load("res://src/Menu.gd").new()
	menu.hud = hud
	menu.atur = atur
	menu.gaya = hud.gaya
	layer.add_child(menu)
	menu.connect("ubah", self, "_on_ubah")
	menu.connect("aksi", self, "_on_aksi")
	menu.connect("tutup", self, "_tutup_menu")
	if kecerahan == null:
		kecerahan = Kecerahan.new()
		add_child(kecerahan)

	sim.connect("message", self, "_on_message")
	sim.connect("event", self, "_on_event")
	pegang.connect("pesan", self, "_on_message")
	pegang.connect("bunyi", self, "_on_bunyi")
	pemain.connect("pesan", self, "_on_message", [true])
	for n in ["pressed", "released", "look", "zoom", "world_touch", "world_drag", "world_release"]:
		hud.connect(n, self, "_on_" + n)

	_terapkan_gfx()
	_terapkan_suara()
	_terapkan_tampilan()
	_langit()
	pemain.update_kamera(0.0)
	world.update_visibility(pemain.cam.global_transform.origin)
	siap = true
	set_process(true)
	set_physics_process(true)

func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_sky_contribution = 0.0
	env.fog_enabled = true
	env.fog_depth_enabled = true
	env.fog_depth_begin = 30.0
	env.fog_depth_end = 260.0
	var we := WorldEnvironment.new()
	we.environment = env
	layar3d.vp.add_child(we)
	sun = DirectionalLight.new()
	sun.directional_shadow_mode = DirectionalLight.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 32.0
	sun.shadow_bias = 0.15
	layar3d.vp.add_child(sun)
	langit = load("res://src/Langit.gd").new()
	layar3d.vp.add_child(langit)
	salju = load("res://src/Salju.gd").new()
	salju.layers = aset.LAPIS_SALJU
	layar3d.vp.add_child(salju)

# ---------------------------------------------------------------- waktu
func _nilai_fase(kunci: String):
	var a: Dictionary = FASE[fase]
	var b: Dictionary = FASE[(fase + 1) % 4]
	var k: float = clamp((fase_t - (a.lama - 25.0)) / 25.0, 0.0, 1.0)
	var x = a[kunci]
	if x is Color:
		return x.linear_interpolate(b[kunci], k)
	return lerp(x, b[kunci], k)

func _langit() -> void:
	var ufuk: Color = _nilai_fase("ufuk")
	var atas: Color = _nilai_fase("atas")
	langit.warna(atas, ufuk)
	env.background_color = ufuk
	env.fog_color = ufuk
	env.ambient_light_color = _nilai_fase("amb")
	env.ambient_light_energy = _nilai_fase("amb_e")
	sun.rotation_degrees = Vector3(_nilai_fase("sudut"), -40, 0)
	sun.light_color = _nilai_fase("matahari")
	sun.light_energy = _nilai_fase("matahari_e")
	night = _nilai_fase("malam")
	langit.surya(sun.transform.basis.z, sun.light_color, clamp((night - 0.5) * 2.0, 0.0, 1.0))
	var redup: Color = _nilai_fase("redup")
	aset.set_redup(redup)
	var terang := 1.22 if sim.cab_light else 1.0
	aset.mat_bake("kabin").albedo_color = Color(redup.r * terang, redup.g * terang, redup.b * terang)
	world.set_night(night)

func _waktu(dt: float) -> void:
	fase_t += dt
	if fase_t >= FASE[fase].lama:
		fase = (fase + 1) % 4
		fase_t = 0.0
		hud.show_message(tr("Sekarang %s") % tr(FASE[fase].nama.to_lower()))
	_langit_t -= dt
	if _langit_t <= 0.0:
		_langit_t = 0.5
		_langit()

func _terapkan_gfx() -> void:
	var i: int = atur.d.gfx
	world.draw_far = [170.0, 260.0, 380.0][i]
	world.draw_sleeper_dekat = [14.0, 20.0, 28.0][i]
	world.draw_stone = [16.0, 30.0, 55.0][i]
	env.fog_depth_end = world.draw_far + 10.0
	sun.shadow_enabled = i == 2
	salju.atur_jumlah([500, 900, 1400][i])
	salju.visible = atur.d.salju
	layar3d.otomatis = atur.d.res_otomatis
	layar3d.atur(i)
	pemain.cermin_resolusi([384, 564, 718][i])
	world.update_visibility(pemain.cam.global_transform.origin)

func _terapkan_suara() -> void:
	sfx.volume(atur.d.vol_utama, atur.d.vol_musik, atur.d.vol_efek, atur.d.vol_lingkungan)

# kecerahan layar dan nama pemain
func _terapkan_tampilan() -> void:
	kecerahan.terapkan(atur.d.kecerahan)
	pemain.nama_tampil(atur.d.tampil_nama, tr("Penyintas"))

# ---------------------------------------------------------------- menu Pengaturan
func _buka_menu() -> void:
	hud.lepas_semua()
	_grab.clear()
	hud.menu = true
	hud.update()

func _tutup_menu() -> void:
	_klik()
	hud.menu = false
	atur.simpan()
	hud.update()

func _on_ubah(kunci: String) -> void:
	match kunci:
		"gfx", "salju", "res_otomatis": _terapkan_gfx()
		"vol_utama", "vol_musik", "vol_efek", "vol_lingkungan": _terapkan_suara()
		"kecerahan", "tampil_nama": _terapkan_tampilan()
		"bahasa":
			Bahasa.pasang(atur.d.bahasa)
			_terapkan_tampilan()
			train.refresh_screen()
			hud.msg_t = 0.0
	if not (kunci in ["peka", "kecerahan", "vol_utama", "vol_musik", "vol_efek", "vol_lingkungan"]):
		atur.simpan()                    # geseran disimpan saat jari diangkat
		if kunci != "selesai":
			_klik()
	hud.update()

func _on_aksi(id: String) -> void:
	_klik()
	match id:
		"bantuan":
			_tutup_menu()
			hud.help = true
		"waktu":
			_tutup_menu()
			fase = (fase + 1) % 4
			fase_t = 0.0
			_langit()
			hud.show_message(tr("Waktu: %s") % tr(FASE[fase].nama.to_lower()))
		"lobi":
			_tutup_menu()
			simpan()
			emit_signal("ke_lobi")
		"ulang":
			var d := Directory.new()
			d.remove(SIMPAN)
			hud.menu = false
			if bertahap:                    # kembali ke Lobby tanpa menyimpan lagi
				siap = false
				set_process(false)
				set_physics_process(false)
				emit_signal("ke_lobi")
			else:
				get_tree().reload_current_scene()
		"keluar":
			atur.simpan()
			simpan()
			get_tree().quit()

func _klik() -> void:
	sfx.play("klik", -8)
	if atur.d.getar and OS.has_feature("mobile"):
		Input.vibrate_handheld(12)

# ---------------------------------------------------------------- simpan
static func baca_simpanan() -> Dictionary:
	var f := File.new()
	if not f.file_exists(SIMPAN) or f.open(SIMPAN, File.READ) != OK:
		return {}
	var d = parse_json(f.get_as_text())
	f.close()
	if typeof(d) != TYPE_DICTIONARY or d.get("v", 0) != 3 or typeof(d.get("items")) != TYPE_ARRAY:
		return {}
	return d

func _muat() -> Dictionary:
	var d := baca_simpanan()
	if d.empty():
		return d
	sim.distance = float(d.get("jarak", sim.distance))
	fase = int(d.get("fase", 0)) % 4
	fase_t = float(d.get("fase_t", 0.0))
	ke = int(max(0, d.get("ke", 0)))
	upah = float(d.get("upah", 0.0))
	status.dari_data(d.get("status"))
	return d

func simpan() -> void:
	var items := []
	var semua: Array = barang.daftar.duplicate()
	if pegang.pegang != null and not pegang.dari_tas:  # yang dipegang disimpan di tempat asalnya
		var it: Dictionary = pegang.pegang.duplicate()
		for k in pegang.asal:
			it[k] = pegang.asal[k]
		semua.append(it)
	for it in semua:
		items.append([it.kind, it.ruang, stepify(it.pos.x, 0.001), stepify(it.pos.y, 0.001), stepify(it.pos.z, 0.001),
			stepify(it.yaw, 0.001), it.pitch])
	var f := File.new()
	if f.open(SIMPAN, File.WRITE) == OK:
		f.store_string(to_json({"v": 3, "jarak": sim.distance, "fase": fase, "fase_t": fase_t,
			"ke": ke, "upah": upah, "status": status.ke_data(), "items": items}))
		f.close()

func _isi_barang(tersimpan: Dictionary) -> void:
	if not tersimpan.empty():
		for r in tersimpan.items:
			if aset.benda_info.has(r[0]):
				barang.buat(r[0], r[1], Vector3(r[2], r[3], r[4]), r[5], int(r[6]))
		return
	for b in train.info[2].barang:
		barang.buat(b[0], "kereta", Vector3(b[1], b[2], b[3] + train.CARS[2].z), deg2rad(b[4]))
	for i in world.stasiun.size():
		for b in world.stasiun[i].data.barang:
			barang.buat(b[0], "s%d" % i, Vector3(b[1], b[2], b[3]), deg2rad(b[4]))

# ---------------------------------------------------------------- checkpoint & koin
# stasiun ke-n ada di bangunan n % 2; bangunan satunya sudah memakai nama berikutnya.
# Gaya bangunan ikut nomor stasiunnya, jadi stasiun berurutan selalu berbeda.
func _pasang_nama() -> void:
	for i in world.stasiun.size():
		var n := ke if i == ke % 2 else ke + 1
		world.ganti_nama(i, Stasiun.nama(n))
		world.ganti_gaya(i, n % world.GAYA_STASIUN)

# kereta berhenti di stasiun berikutnya? hasil: koin yang didapat (0 bila belum)
func _cek_tiba() -> int:
	if not _sudah_jalan or abs(sim.speed) > 0.05:
		return 0
	var i := (ke + 1) % 2
	if abs(track.delta(sim.distance, track.stations[i].s)) > 35.0:
		return 0
	_sudah_jalan = false
	ke += 1
	upah = Stasiun.hadiah(upah)
	var dapat := int(round(upah))
	profil.koin += dapat
	profil.simpan()
	_pasang_nama()                   # bangunan yang baru ditinggalkan (jauh) dapat nama berikutnya
	_isi_ulang((ke + 1) % 2)         # ... dan rak minimarketnya diisi lagi
	simpan()
	return dapat

# makanan & minuman di rak yang sudah habis diisi lagi; tidak menimpa barang lain
func _isi_ulang(i: int) -> void:
	var ruang := "s%d" % i
	for b in world.stasiun[i].data.barang:
		if not aset.benda_info[b[0]].jenis in ["makanan", "minuman"]:
			continue
		var p := Vector3(b[1], b[2], b[3])
		var kosong := true
		for it in barang.daftar:
			if it.ruang == ruang and it.pos.distance_to(p) < 0.16:
				kosong = false
				break
		if kosong:
			barang.buat(b[0], ruang, p, deg2rad(b[4]))

# ---------------------------------------------------------------- Otomatis & Stop
func _stasiun_berikut() -> int:
	var best := 0
	var bd := 1e9
	for i in track.stations.size():
		var d: float = track.ahead(sim.distance - 4.0, track.stations[i].s)
		if d < bd:
			bd = d
			best = i
	return best

func tombol_otomatis() -> void:
	if auto_on:
		auto_on = false
		sim.auto = false
		sim.throttle = 0
		sim.train_brake = 3
		hud.show_message(tr("Otomatis dimatikan"))
		return
	if not pemain.dalam:
		return
	auto_on = true
	auto_siap = false
	auto_tujuan = _stasiun_berikut()
	if track.ahead(sim.distance, track.stations[auto_tujuan].s) < 8.0 or track.delta(sim.distance, track.stations[auto_tujuan].s) <= 0.3:
		auto_tujuan = (auto_tujuan + 1) % track.stations.size()
	hud.show_message(tr("Otomatis: menuju stasiun %s") % track.stations[auto_tujuan].name)

func tombol_stop() -> void:
	auto_on = false
	sim.start_stop()

func _auto(dt: float) -> void:
	if not auto_on:
		return
	if auto_siap and not sim.auto:          # kendali manual mengambil alih
		auto_on = false
		return
	if not auto_siap:
		sim.emergency = false
		sim.stopping = false
		sim.battery = true
		if sim.engine == 0:
			sim.throttle = 0
			sim.reverser = 0
			sim.toggle_engine()
			return
		if sim.engine == 1:
			return
		sim.reverser = 1
		sim.parking = false
		sim.train_brake = 0
		if sim.doors_open:
			sim.doors_open = false
			_on_event("door")
		if train.door_t > 0.05:
			return
		if night > 0.3 and sim.headlight == 0:
			sim.headlight = 2
		sim.auto = true
		auto_siap = true
	var tujuan: Dictionary = track.stations[auto_tujuan]
	var d: float = track.delta(sim.distance, tujuan.s)
	if d < -2.0:
		d = track.ahead(sim.distance, tujuan.s)
	if d <= 0.2 and abs(sim.speed) < 0.8:
		auto_on = false
		sim.auto = false
		sim.speed = 0.0
		sim.accel = 0.0
		sim.throttle = 0
		sim.train_brake = 5
		sim.parking = true
		sim.doors_open = true
		_on_event("door")
		var nama: String = tujuan.name
		var dapat := _cek_tiba()
		if dapat > 0:
			hud.show_message(tr("Tiba di %s (+%d koin). Tekan OTOMATIS untuk lanjut") % [nama, dapat])
		else:
			hud.show_message(tr("Tiba di stasiun %s. Tekan OTOMATIS untuk lanjut") % nama)
		return
	var v := sqrt(1.1 * max(d, 0.0)) + 0.1
	for jarak in [0.0, 40.0, 80.0, 130.0, 190.0]:      # turunkan kecepatan sebelum zona pelan
		var lim: float = track.speed_limit(sim.distance + jarak) / 3.6
		v = min(v, sqrt(lim * lim + 1.1 * jarak))
	sim.auto_target = v

# ---------------------------------------------------------------- sinyal
func _on_message(t: String, bad := false) -> void:
	hud.show_message(t, bad)

func _on_event(n: String) -> void:
	match n:
		"switch": sfx.play("switch", -6)
		"notch": sfx.play("notch", -8)
		"door": sfx.play("door", -6)
		"starter": sfx.play("starter", -5)
		"air_apply", "air_release", "emergency": sfx.play("air", -8)

func _on_bunyi(n: String) -> void:
	sfx.play(n, -6)

func _on_pressed(id: String) -> void:
	if not (id in ["horn", "sand", "tangan"]):
		_klik()
	match id:
		"menu": _buka_menu()
		"panel_lok":
			atur.d.panel_lok = not atur.d.panel_lok
			atur.simpan()
		"kamera": _kamera()
		"otomatis": tombol_otomatis()
		"stop": tombol_stop()
		"duduk": _duduk(true)
		"berdiri": _duduk(false)
		"tidur": _tidur()
		"taruh": _taruh()
		"kiri": pegang.putar(-1)
		"kanan": pegang.putar(1)
		"atas": pegang.guling()
		"batal": pegang.batal()
		"makan", "minum", "pakai": _konsumsi()
		"tas": _buka_tas()
		"simpan": _ke_tas()
		"tutup_info": _tutup_tas()
		"battery": sim.toggle_battery()
		"engine": sim.toggle_engine()
		"doors": sim.toggle_doors()
		"parking": sim.toggle_parking()
		"emergency": sim.toggle_emergency()
		"headlight": sim.cycle_headlight()
		"cablight":
			sim.toggle_cab_light()
			_langit()
		"horn":
			sim.horn = true
			sim.activity()
		"sand":
			sim.sand = true
			sim.activity()
		"vigil": sim.acknowledge()
		_:
			if id.begins_with("tas_"):
				_tutup_tas()
				pegang.ambil_dari_tas(id.substr(4))

func _on_released(id: String) -> void:
	if id == "horn":
		sim.horn = false
	elif id == "sand":
		sim.sand = false

func _on_look(rel: Vector2) -> void:
	pemain.pandang(rel, atur.d.peka)

func _on_zoom(k: float) -> void:
	pemain.zoom(k)

# tuas 3D di kabin: pegang lalu geser
func _on_world_touch(i: int, p: Vector2) -> void:
	if not pemain.duduk or pemain.tp:
		return
	var best := ""
	var bd := 80.0
	for n in train.tuas:
		var w: Vector3 = train.knob(n)
		if pemain.cam.is_position_behind(w):
			continue
		var d: float = layar3d.ke_hud(pemain.cam.unproject_position(w)).distance_to(p)
		if d < bd:
			bd = d
			best = n
	if best != "":
		_grab[i] = {"lever": best, "acc": 0.0}
		hud.grabbed[i] = true

func _on_world_drag(i: int, rel: Vector2) -> void:
	if not _grab.has(i):
		return
	var g: Dictionary = _grab[i]
	var handle: bool = g.lever in ["Tuas_Rem_Utama", "Tuas_Rem_Lok"]
	g.acc += (rel.y + rel.x) if handle else -rel.y
	while abs(g.acc) >= 34.0:
		var d := int(sign(g.acc))
		g.acc -= 34.0 * d
		match g.lever:
			"Tuas_Throttle": sim.set_throttle(sim.throttle + d)
			"Tuas_Reverser": sim.set_reverser(sim.reverser + d)
			"Tuas_Rem_Utama": sim.set_train_brake(sim.train_brake + d)
			"Tuas_Rem_Lok": sim.set_indep_brake(sim.indep_brake + d)

func _on_world_release(i: int) -> void:
	_grab.erase(i)

# ---------------------------------------------------------------- inventaris
func _buka_tas() -> void:
	hud.lepas_semua()
	_grab.clear()
	hud.msg_t = 0.0
	hud.tas_buka = true
	hud.update()

func _tutup_tas() -> void:
	hud.tas_buka = false
	hud.update()

# barang di tangan disimpan ke tas
func _ke_tas() -> void:
	if not pegang.bisa_disimpan():
		return
	if pegang.dari_tas:                      # belum dipindah dari tas
		pegang.lepas_ke_tas()
		return
	if not profil.taruh(pegang.pegang.kind):
		hud.show_message(tr("Inventaris penuh"), true)
		return
	hud.show_message(tr("%s masuk tas") % tr(pegang.nama()))
	pegang.lepas_ke_tas()
	sfx.play("pick", -6)
	profil.simpan()
	simpan()

func _taruh() -> void:
	var dari: bool = pegang.dari_tas
	var kind: String = "" if pegang.pegang == null else pegang.pegang.kind
	if pegang.taruh() and dari:
		profil.keluarkan(kind)
		profil.simpan()
		simpan()

func _konsumsi() -> void:
	var dari: bool = pegang.dari_tas
	var kind: String = "" if pegang.pegang == null else pegang.pegang.kind
	if not pegang.konsumsi():
		return
	if dari:
		profil.keluarkan(kind)
		profil.simpan()
	simpan()

# ---------------------------------------------------------------- pingsan
# health habis: kereta dihentikan, bangun lagi di samping ranjang
func _pingsan() -> void:
	status.bangun()
	if pegang.pegang != null:
		pegang.batal()
	auto_on = false
	sim.auto = false
	if abs(sim.speed) > 0.05:
		sim.start_stop()
	sim.speed = 0.0
	sim.accel = 0.0
	sim.throttle = 0
	sim.parking = true
	pemain.duduk = false
	pemain.tp = false
	pemain.dalam = true
	pemain.pos = Vector3(0, F, train.CARS[2].z)
	pemain.yaw = 0.0
	pemain.pitch = -0.2
	hud.lepas_semua()
	_grab.clear()
	_tidur_t = 1.4                      # layar gelap lalu terang lagi
	_pingsan_tidur = true
	simpan()

# ---------------------------------------------------------------- aksi
func _kamera() -> void:
	pemain.tp = not pemain.tp
	if pemain.duduk:
		hud.show_message(tr("Kamera: luar kereta" if pemain.tp else "Kamera: mata masinis"))
	else:
		hud.show_message(tr("Kamera: orang ketiga" if pemain.tp else "Kamera: orang pertama"))

func _duduk(ya: bool) -> void:
	if ya:
		if not _bisa_duduk():
			return
		var k: Array = train.info[0].kursi
		pemain.duduk = true
		pemain.pos = Vector3(k[0], k[1], k[2])
		pemain.yaw = 0.0
		pemain.pitch = -0.3
	else:
		if not pemain.duduk:
			return
		pemain.duduk = false
		pemain.tp = false
		pemain.pos = Vector3(0, F, -0.3)
		pemain.yaw = 0.0
		pemain.pitch = -0.2
	hud.lepas_semua()
	_grab.clear()

func _bisa_duduk() -> bool:
	return pemain.dalam and not pemain.duduk and pemain.pos.z < 2.0 and Vector2(pemain.pos.x, pemain.pos.z + 1.0).length() < 1.25

func _bisa_tidur() -> bool:
	if not pemain.dalam or pemain.duduk or pemain.mobil() != 2 or _tidur_t >= 0.0:
		return false
	for it in barang.daftar:
		if it.ruang == "kereta" and it.kind == "ranjang" and it.pitch == 0:
			if barang.di_dalam(barang.kotak(it), Vector2(pemain.pos.x, pemain.pos.z), 0.55):
				return true
	return false

func _tidur() -> void:
	if _bisa_tidur():
		_tidur_t = 0.0
		hud.lepas_semua()

func _label_pintu() -> String:
	var dekat := false
	if pemain.dalam:
		for pz in train.pintu_luar_z():
			if pemain.pos.x < -0.55 and pemain.pos.z > pz[0] - 0.55 and pemain.pos.z < pz[1] + 0.55:
				dekat = true
	else:
		for i in 2:
			var d: Dictionary = train.info[i].pintu_luar
			var p: Vector3 = train.vehicles[i].node.global_transform.xform(Vector3(-1.63, F, (d.z0 + d.z1) * 0.5))
			if Vector2(p.x - pemain.pos.x, p.z - pemain.pos.z).length() < 2.3:
				dekat = true
	if not dekat or pemain.duduk or abs(sim.speed) > 0.1:
		return ""
	return "TUTUP" if sim.doors_open else "BUKA"

# ---------------------------------------------------------------- tombol keyboard (PC)
func _unhandled_key_input(e: InputEventKey) -> void:
	if not siap or not e.pressed or e.echo:
		return
	if hud.help:
		hud.help = false
		return
	match e.scancode:
		KEY_ESCAPE:
			if hud.tas_buka:
				_tutup_tas()
			elif hud.menu:
				_tutup_menu()
			else:
				_buka_menu()
		KEY_Q: _taruh()
		KEY_B:
			if hud.tas_buka:
				_tutup_tas()
			elif pegang.pegang == null and not pemain.duduk:
				_buka_tas()
		KEY_R: pegang.putar(1)
		KEY_L: pegang.putar(-1)
		KEY_U: pegang.guling()
		KEY_V: _kamera()
		KEY_C:
			if pemain.duduk or (pemain.dalam and pemain.mobil() == 0):
				tombol_otomatis()
		KEY_X:
			if pemain.duduk or (pemain.dalam and pemain.mobil() == 0):
				tombol_stop()
		KEY_G:
			_konsumsi()
		KEY_F:
			if pemain.duduk:
				_duduk(false)
			elif _bisa_duduk():
				_duduk(true)
			elif _label_pintu() != "":
				sim.toggle_doors()
			else:
				_tidur()

func _joy_keyboard() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): v.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): v.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): v.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): v.x += 1
	return v.limit_length(1.0)

# ---------------------------------------------------------------- loop
func _jeda() -> bool:
	return hud.help or hud.menu or hud.tas_buka

func _physics_process(dt: float) -> void:
	if _jeda():
		return
	var s: float = sim.distance
	sim.grade = (track.grade(s) * 90.0 + track.grade(s - 6.6) * 45.0 + track.grade(s - 14.75) * 45.0) / 180.0
	sim.curve_radius = track.radius(s)
	sim.hold = not pemain.dalam
	sim.no_vigilance = not pemain.duduk
	if pemain.dalam:
		_auto(dt)
	sim.step(dt)
	if abs(sim.speed) > 1.0:
		_sudah_jalan = true
	if not auto_on:                      # berhenti dengan kemudi manual
		var dapat := _cek_tiba()
		if dapat > 0:
			hud.show_message(tr("Tiba di %s (+%d koin)") % [Stasiun.nama(ke), dapat])
	if _stopping_lalu and not sim.stopping:
		sfx.play("air", -6)
	_stopping_lalu = sim.stopping

	var joy: Vector2 = hud.joy
	var lari: bool = hud.lari
	var k := _joy_keyboard()
	if k != Vector2.ZERO:
		joy = k
		lari = Input.is_key_pressed(KEY_SHIFT)
	if _tidur_t >= 0.0:
		joy = Vector2.ZERO
	lari = lari and status.bisa_lari()
	pemain.gerak(joy, lari, dt)
	status.update(dt, lari and pemain.laju() > 0.1)
	if status.lelah and not _lelah_lalu:
		hud.show_message(tr("Kehabisan stamina, jalan dulu"), true)
	_lelah_lalu = status.lelah
	if status.health <= 0.0:
		_pingsan()

func _process(dt: float) -> void:
	var diam := _jeda()
	train.update_train(sim.distance, 0.0 if diam else sim.speed, dt)
	var pz = pemain.pos.z if pemain.dalam else null
	train.update_pintu(sim.doors_open, pz, dt)
	train.set_lights(sim.headlight, night, pemain.dalam)
	pemain.update_kamera(dt)
	pemain.update_cermin()
	sun.light_cull_mask = (0xFFFFF & ~aset.LAPIS_PEMAIN) if pemain.dalam else 0xFFFFF
	world.update_pintu_toko(null if pemain.dalam else pemain.pos, dt)

	if not diam:
		_waktu(dt)
		pegang.update(dt, hud.ditahan("tangan") or Input.is_key_pressed(KEY_E))
		if _tidur_t >= 0.0:
			_proses_tidur(dt)
		_simpan_t -= dt
		if _simpan_t <= 0.0:
			_simpan_t = 20.0
			simpan()

	var di_toko := false
	var st: int = world.stasiun_dekat(sim.distance, 90.0)
	if not pemain.dalam and st >= 0:
		var l: Vector3 = world.stasiun[st].node.global_transform.affine_inverse().xform(pemain.pos)
		di_toko = l.x < -6.25 and l.x > -13.5 and l.z > 4.5 and l.z < 13.4
	_perbarui_langit(dt)
	if not diam:
		layar3d.pantau(dt, Engine.get_frames_per_second())

	var over: bool = sim.kmh() > track.speed_limit(sim.distance) + 8
	var di_kabin: bool = pemain.dalam and pemain.mobil() == 0
	train.update_cab(sim, dt, over)
	_suara(dt, over and di_kabin, di_toko, diam)

	_vis_t -= dt
	if _vis_t <= 0.0:
		_vis_t = 0.25
		world.update_visibility(pemain.cam.global_transform.origin)
	_screen_t -= dt
	if _screen_t <= 0.0 and di_kabin:
		_screen_t = 0.15
		var n: Dictionary = track.stations[auto_tujuan if auto_on else _stasiun_berikut()]
		train.layar.info = {"next": n.name, "dist": max(0.0, track.ahead(sim.distance - 4.0, n.s) - 4.0), "limit": track.speed_limit(sim.distance)}
		train.refresh_screen()
	_hud_t -= dt
	if _hud_t <= 0.0:
		_hud_t = 0.05
		_isi_hud(di_kabin, over)

func _suara(dt: float, lewat: bool, di_toko: bool, diam: bool) -> void:
	sfx.update_sfx(sim, dt, pemain.dalam, lewat)
	sfx.wind(0.12 if di_toko else (0.3 if pemain.dalam else 0.9))
	var mata: Vector3 = pemain.cam.global_transform.origin
	var di_dalam: bool = pemain.dalam and not (pemain.duduk and pemain.tp)
	var lok: Vector3 = train.vehicles[0].node.global_transform.affine_inverse().xform(mata)
	sfx.klakson(sim.horn and sim.battery, di_dalam, lok.z < -2.5, dt)
	sfx.langkah(0.0 if (diam or _tidur_t >= 0.0) else pemain.laju(), pemain.dalam, dt)
	var jarak := 1e9
	for st in world.stasiun:
		jarak = min(jarak, st.node.global_transform.xform(Vector3(-5.0, 1.5, 8.0)).distance_to(mata))
	sfx.musik(jarak, di_dalam, dt)

# salju & kubah langit mengikuti kamera
func _perbarui_langit(dt: float) -> void:
	var mata: Vector3 = pemain.cam.global_transform.origin
	langit.translation = mata
	var st_dekat: Transform = world.stasiun[0].node.global_transform
	for st in world.stasiun:
		if st.node.global_transform.origin.distance_squared_to(mata) < st_dekat.origin.distance_squared_to(mata):
			st_dekat = st.node.global_transform
	var gerbong := []
	for v in train.vehicles:
		gerbong.append(v.node.global_transform)
	if salju.visible:
		salju.perbarui(dt, mata, st_dekat, gerbong)

func _isi_hud(di_kabin: bool, over: bool) -> void:
	var n: Dictionary = track.stations[auto_tujuan if auto_on else _stasiun_berikut()]
	var s: Dictionary = hud.s
	s.duduk = pemain.duduk
	s.kabin = di_kabin
	s.auto = auto_on
	s.pintu = _label_pintu()
	s.bisa_duduk = _bisa_duduk()
	s.bisa_tidur = _bisa_tidur()
	s.pegang = pegang.jenis()
	s.simpan = pegang.bisa_disimpan()
	s.nama = pegang.nama()
	s.tahan = pegang.tahan / pegang.LAMA_ANGKAT
	s.sah = pegang.sah
	s.next = n.name
	s.dist = max(0.0, track.ahead(sim.distance - 4.0, n.s) - 4.0)
	s.limit = track.speed_limit(sim.distance)
	s.waktu = FASE[fase].nama
	s.fps = Engine.get_frames_per_second()
	s.res = int(min(layar3d.vp.size.x, layar3d.vp.size.y))   # ketajaman 3D saat ini
	s.over = over
	s.gerbong = train.vehicles.size()
	s.koin = profil.koin
	s.obat = pegang.obat()
	menu.info = {"res": s.res, "fps": s.fps}
	s.hint = _petunjuk(di_kabin)
	hud.update()

func _petunjuk(di_kabin: bool) -> String:
	if sim.stopping:
		return tr("Mematikan kereta... %d km/j") % int(sim.kmh())
	if sim.emergency:
		return tr("Rem darurat: tunggu berhenti lalu tekan DARURAT")
	if auto_on:
		return tr("Mode otomatis") if di_kabin else ""
	if pemain.duduk:
		if not sim.battery: return tr("Tekan AKI, atau OTOMATIS")
		if sim.engine == 0: return tr("Tekan MESIN (reverser NETRAL, gas 0)")
		if sim.engine == 1: return tr("Menunggu mesin hidup...")
		if abs(sim.speed) < 0.3:
			if sim.doors_open: return tr("Tutup PINTU")
			if sim.parking: return tr("Lepas rem PARKIR")
			if sim.bp < 4.4: return tr("Geser REM RANGKAIAN ke LEPAS, tunggu pipa 5.0")
			if sim.throttle == 0 or sim.reverser == 0: return tr("Tekan GAS untuk jalan")
		return ""
	if di_kabin and abs(sim.speed) < 0.1:
		return tr("OTOMATIS untuk jalan, atau DUDUK di kursi masinis")
	return ""

func _proses_tidur(dt: float) -> void:
	_tidur_t += dt
	if _tidur_t < 1.4:
		hud.gelap = _tidur_t / 1.4
	elif _tidur_t < 3.0:
		if not _pingsan_tidur and (fase != 0 or fase_t > 1.0):
			fase = 0
			fase_t = 0.0
			_langit()
			status.tidur()
		hud.gelap = 1.0
	elif _tidur_t < 4.4:
		hud.gelap = 1.0 - (_tidur_t - 3.0) / 1.4
	else:
		_tidur_t = -1.0
		hud.gelap = 0.0
		if _pingsan_tidur:
			_pingsan_tidur = false
			hud.show_message(tr("Lu pingsan. Makan dan minum dulu"), true)
		else:
			hud.show_message(tr("Selamat pagi"))
	hud.update()

func _notification(what: int) -> void:
	if not siap:
		return
	if what == MainLoop.NOTIFICATION_WM_GO_BACK_REQUEST:
		if hud.help:
			hud.help = false
		elif hud.tas_buka:
			_tutup_tas()
		elif hud.menu:
			_tutup_menu()
		else:
			_buka_menu()
			simpan()
		hud.update()
	elif what == MainLoop.NOTIFICATION_WM_QUIT_REQUEST:
		simpan()
		get_tree().quit()
	elif what == MainLoop.NOTIFICATION_WM_FOCUS_OUT:
		hud.lepas_semua()
		simpan()
