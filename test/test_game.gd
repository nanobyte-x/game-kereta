extends SceneTree
# Tes alur permainan utuh tanpa tampilan:  godot3-server -s test/test_game.gd
# (butuh aset sudah diimpor)

var main
var langkah := 0
var t := 0.0
var gagal := 0

func _init() -> void:
	Directory.new().remove("user://simpan.json")
	Directory.new().remove("user://atur.cfg")
	Directory.new().remove("user://profil.json")
	Engine.time_scale = 8.0
	main = load("res://Main.tscn").instance()
	get_root().add_child(main)

func cek(ok: bool, apa: String) -> void:
	print(("OK    " if ok else "GAGAL ") + apa)
	if not ok:
		gagal += 1

func lanjut() -> void:
	langkah += 1
	t = 0.0

func selesai() -> void:
	print("GAGAL: %d" % gagal)
	Directory.new().remove("user://simpan.json")
	Directory.new().remove("user://atur.cfg")
	Directory.new().remove("user://profil.json")
	quit(1 if gagal else 0)

func cari(kind: String, ruang := "kereta"):
	for b in main.barang.daftar:
		if b.kind == kind and b.ruang == ruang:
			return b
	return null

func _idle(delta) -> bool:
	t += delta
	var p = main.pemain
	if t > 400.0:
		cek(false, "macet di langkah %d" % langkah)
		selesai()
	match langkah:
		0:
			if t > 0.5:
				main.hud.help = false
				cek(main.barang.daftar.size() > 40, "barang awal terpasang (%d)" % main.barang.daftar.size())
				p.pos = Vector3(0, 1.25, -0.3)
				main._on_pressed("otomatis")
				lanjut()
		1:
			if main.sim.speed > 3.0:
				cek(main.sim.engine == 2 and not main.sim.doors_open, "otomatis menjalankan kereta")
				lanjut()
		2:
			if not main.auto_on:
				var d: float = main.track.delta(main.sim.distance, main.track.stations[1].s)
				cek(abs(d) < 0.5 and main.sim.speed == 0.0, "otomatis berhenti tepat di Pinus (selisih %.2f m)" % d)
				cek(main.sim.doors_open, "pintu terbuka saat tiba")
				lanjut()
		3:
			if main.train.door_t > 0.9:
				p.pos = Vector3(0, 1.25, 1.45)
				p.yaw = PI / 2.0
				lanjut()
		4:
			p.gerak(Vector2(0, -1), false, delta)
			if not p.dalam or t > 20.0:
				cek(not p.dalam, "turun lewat pintu samping")
				lanjut()
		5:
			p.gerak(Vector2(0, -1), false, delta)
			if t > 1.2:
				cek(abs(p.pos.y - main.world.lantai(p.pos, main.sim.distance)) < 0.05 and p.pos.y > 1.6, "berdiri di peron (y=%.2f)" % p.pos.y)
				p.yaw += PI
				lanjut()
		6:
			p.gerak(Vector2(0, -1), false, delta)
			if p.dalam or t > 20.0:
				cek(p.dalam, "naik lagi ke kereta")
				lanjut()
		7:
			var it = cari("lentera")
			p.pos = Vector3(0.0, 1.25, 16.6)
			var arah: Vector3 = it.pos + Vector3(0, 0.15, 0) - (p.pos + Vector3(0, 1.55, 0))
			p.yaw = atan2(-arah.x, -arah.z)
			p.pitch = atan2(arah.y, Vector2(arah.x, arah.z).length())
			if t > 1.0:
				cek(main.pegang.nama() == "Lentera", "tanda + membidik lentera (%s)" % main.pegang.nama())
				main.hud._touch[99] = {"id": "tangan", "pos": Vector2()}
				lanjut()
		8:
			if main.pegang.pegang != null:
				cek(t > 1.3, "diangkat setelah ditahan %.1f detik" % t)
				main.hud._touch.erase(99)
				lanjut()
			elif t > 20.0:
				cek(false, "gagal mengangkat")
				selesai()
		9:
			p.pitch = -0.85
			p.yaw = 0.6
			if t > 1.0:
				main._on_pressed("kanan")
				main.pegang.update(0.016, false)
				cek(main.pegang.sah, "tempat taruh di lantai sah")
				main._on_pressed("taruh")
				cek(main.pegang.pegang == null and cari("lentera") != null, "lentera ditaruh")
				lanjut()
		10:
			# tidak boleh menembus perabot lain
			var lemari = cari("lemari")
			var peti = cari("peti")
			var env: Dictionary = main.pegang._env("kereta", p.pos)
			env.pemain = Vector3(0, 1.25, 13.0)
			cek(not main.barang.sah(peti, "kereta", lemari.pos, env), "tidak bisa menumpuk menembus lemari")
			cek(not main.barang.sah(peti, "kereta", Vector3(1.6, 1.25, 13.0), env), "tidak bisa menembus dinding")
			var ranjang = cari("ranjang")
			var apel = cari("apel")
			cek(main.barang.sah(apel, "kereta", Vector3(ranjang.pos.x, 1.25 + 0.59, ranjang.pos.z), env), "apel bisa ditaruh di atas kasur")
			var jumlah: int = main.barang.daftar.size()
			main.pegang._angkat(apel)
			main._on_pressed("makan")
			cek(main.pegang.pegang == null and main.barang.daftar.size() == jumlah - 1, "makanan bisa dimakan")
			p.pos = Vector3(0, 1.25, -0.3)
			main._on_pressed("otomatis")
			lanjut()
		11:
			if main.sim.speed > 10.0:
				main._on_pressed("stop")
				lanjut()
		12:
			if t > 4.0 and t < 8.0:
				pass
			if main.sim.speed == 0.0:
				cek(abs(t - 10.0) < 0.5, "STOP berhenti mulus dalam %.1f detik" % t)
				cek(main.sim.engine == 0, "mesin mati setelah STOP")
				main._on_pressed("duduk")
				cek(p.duduk, "duduk di kursi masinis")
				main._on_pressed("berdiri")
				p.pos = Vector3(-0.35, 1.25, 15.2)
				lanjut()
		13:
			if t > 0.3:
				cek(main._bisa_tidur(), "bisa tidur di dekat ranjang")
				main._on_pressed("tidur")
				lanjut()
		14:
			if main._tidur_t < 0.0:
				cek(main.fase == 0, "bangun di pagi hari")
				main.simpan()
				var f := File.new()
				f.open(main.SIMPAN, File.READ)
				var d = parse_json(f.get_as_text())
				f.close()
				cek(d.items.size() == main.barang.daftar.size(), "permainan tersimpan (%d barang)" % d.items.size())
				lanjut()
		15:
			_menu()
			lanjut()
		16:
			if t > 0.3:
				sentuh(Vector2(main.menu._rect_tutup().end.x + 4, main.menu._rect_tutup().position.y + 8))
				lanjut()
		17:
			if t > 0.5:
				cek(not main.hud.menu, "tombol X menutup menu (tidak terbuka lagi oleh tombol MENU di bawahnya)")
				p.pos = Vector3(0, 1.25, -0.3)
				main._on_pressed("duduk")
				main.sim.reverser = 0
				main.sim.throttle = 0
				main.sim.battery = true
				main.hud._lever_pakai("throttle", 1)
				cek(main.sim.reverser == 1 and main.sim.throttle == 2, "satu sentuhan GAS memindahkan reverser ke maju")
				main.sim.set_throttle(0)
				main._on_pressed("horn")
				lanjut()
		18:
			if t > 0.5:
				var h: AudioStreamPlayer = main.sfx.players.horn
				cek(h.playing and h.bus == "Redam", "klakson berbunyi, redup dari dalam kabin")
				main._on_released("horn")
				lanjut()
		19:
			if t > 4.0:
				cek(not main.sfx.players.horn.playing, "klakson berhenti setelah dilepas")
				main._on_pressed("berdiri")
				main.hud.joy = Vector2(0, -1)
				lanjut()
		20:
			if t > 0.4:
				cek(main.sfx.players.jalan_dalam.playing and not main.sfx.players.jalan_salju.playing, "suara langkah di dalam kereta")
				main.hud.joy = Vector2.ZERO
				main.sim.distance = main.track.stations[0].s
				lanjut()
		21:
			if t > 4.0:
				cek(not main.sfx.players.jalan_dalam.playing, "langkah diam saat berhenti berjalan")
				cek(main.sfx.players.musik.playing, "musik terdengar di stasiun")
				selesai()
	return false

func sentuh(pos: Vector2) -> void:
	for tekan in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.pressed = tekan
		e.position = pos
		Input.parse_input_event(e)
		Input.flush_buffered_events()      # server tanpa layar tidak melakukannya sendiri

func tengah(r: Rect2) -> Vector2:
	return r.position + r.size * 0.5

func _menu() -> void:
	main._on_pressed("menu")
	var m = main.menu
	cek(main.hud.menu, "menu Pengaturan terbuka")
	m.tekan(0, tengah(m._rect_tab(4)))
	m.tekan(0, tengah(m._rect_bahasa(1)))
	cek(main.atur.d.bahasa == "en" and tr("AKI") == "BATTERY", "ganti bahasa ke Inggris")
	m.tekan(0, tengah(m._rect_tab(0)))
	m.tekan(0, tengah(m._rect_baris(1)))
	cek(not main.atur.d.tampil_fps, "saklar FPS")
	m.tekan(0, tengah(m._rect_tab(3)))
	m.tekan(0, tengah(m._rect_geser(m._rect_baris(2))))
	m._geser.clear()
	main._on_ubah("selesai")
	var efek := AudioServer.get_bus_index("Efek")
	cek(main.atur.d.vol_efek == 50 and abs(AudioServer.get_bus_volume_db(efek) - linear2db(0.5)) < 0.1, "geser volume efek ke 50")
	var a = load("res://src/Atur.gd").new()
	a.muat({})
	cek(a.d.bahasa == "en" and not a.d.tampil_fps and a.d.vol_efek == 50, "pengaturan tersimpan")
	m.tekan(0, tengah(m._rect_tab(4)))
	m.tekan(0, tengah(m._rect_bahasa(0)))
	cek(tr("AKI") == "AKI", "kembali ke bahasa Indonesia")
