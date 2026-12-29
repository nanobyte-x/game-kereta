extends Node
# Suara: rekaman dari assets/audio (klakson, langkah, makan, minum, klik, musik stasiun)
# ditambah bunyi buatan kode (mesin, rel, angin, tuas). Jalur: Musik, Efek, Lingkungan,
# dan Redam (klakson terdengar dari dalam gerbong).

const RATE := 22050
const AUDIO := "res://assets/audio/"
const KAKI := ["jalan_dalam", "jalan_salju", "lari_dalam", "lari_salju"]
const LINGKUNGAN := ["engine", "hiss", "roll", "comp", "wind", "clack", "beep", "door", "starter", "air"]
var players := {}
var _kaki := {}
var _musik := 0.0
var _klakson_t := 0.0             # lama klakson berbunyi
var _klakson_lepas := 0.0         # lama sejak tombol dilepas
var _noise := RandomNumberGenerator.new()
var _clack := 0.0
var _clack2 := -1.0
var _beep := 0.0

func _ready() -> void:
	_noise.seed = 5
	_jalur()
	players["engine"] = _player(_make("engine", 1.0), true)
	players["hiss"] = _player(_make("hiss", 1.0), true)
	players["roll"] = _player(_make("roll", 1.0), true)
	players["comp"] = _player(_make("comp", 0.5), true)
	players["wind"] = _player(_make("wind", 3.0), true)
	for n in ["clack", "switch", "notch", "beep", "door", "starter", "air", "pick", "place"]:
		players[n] = _player(_make(n, {"clack": 0.12, "switch": 0.05, "notch": 0.07, "beep": 0.18, "door": 0.9, "starter": 3.0, "air": 0.7,
			"pick": 0.12, "place": 0.15}[n]), false)
	for n in players:
		players[n].bus = "Lingkungan" if n in LINGKUNGAN else "Efek"

	# rekaman
	var klakson: AudioStreamSample = load(AUDIO + "klakson.wav")
	klakson.loop_mode = AudioStreamSample.LOOP_FORWARD      # bunyi ditahan selama tombol ditekan
	klakson.loop_begin = int(1.4 * 22050)
	klakson.loop_end = int(5.1 * 22050) - 1
	_berkas("horn", klakson, "Efek")
	_berkas("klik", load(AUDIO + "klik.wav"), "Efek")
	_berkas("eat", load(AUDIO + "makan.wav"), "Efek")
	_berkas("drink", load(AUDIO + "minum.wav"), "Efek")
	for n in KAKI:
		var k: AudioStreamOGGVorbis = load(AUDIO + n + ".ogg")
		k.loop = true
		_berkas(n, k, "Efek")
		_kaki[n] = 0.0
	var musik: AudioStreamOGGVorbis = load(AUDIO + "musik_stasiun.ogg")
	musik.loop = true
	_berkas("musik", musik, "Musik")

func _berkas(n: String, s: AudioStream, jalur: String) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = jalur
	add_child(p)
	players[n] = p

func _jalur() -> void:
	for n in ["Musik", "Efek", "Lingkungan", "Redam"]:
		if AudioServer.get_bus_index(n) >= 0:      # masih ada sejak adegan sebelumnya
			continue
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, n)
		AudioServer.set_bus_send(i, "Efek" if n == "Redam" else "Master")
		if n == "Redam":
			var lp := AudioEffectLowPassFilter.new()
			lp.cutoff_hz = 850.0
			AudioServer.add_bus_effect(i, lp)

# volume 0..100 untuk tiap jalur
func volume(utama: int, musik: int, efek: int, lingkungan: int) -> void:
	var nilai := {"Master": utama, "Musik": musik, "Efek": efek, "Lingkungan": lingkungan}
	for n in nilai:
		var i := AudioServer.get_bus_index(n)
		AudioServer.set_bus_mute(i, nilai[n] <= 0)
		AudioServer.set_bus_volume_db(i, linear2db(max(nilai[n], 1) / 100.0))

# klakson: redup dari dalam gerbong, keras dari depan lokomotif
func klakson(nyala: bool, di_dalam: bool, di_depan: bool, dt: float) -> void:
	var p: AudioStreamPlayer = players["horn"]
	p.bus = "Redam" if di_dalam else "Efek"
	var db := -3.0 if di_dalam else (1.0 if di_depan else -5.0)
	if nyala:
		if not p.playing or _klakson_lepas > 0.0:
			p.play()
			_klakson_t = 0.0
		_klakson_lepas = 0.0
		_klakson_t += dt
		p.volume_db = db
		return
	if not p.playing:
		return
	_klakson_t += dt
	if _klakson_t < 0.8:            # sentuhan singkat tetap terdengar
		p.volume_db = db
		return
	_klakson_lepas += dt
	p.volume_db = db - _klakson_lepas * 90.0
	if _klakson_lepas > 0.35:
		p.stop()
		_klakson_lepas = 0.0

# langkah kaki mengikuti kecepatan jalan dan tempat berpijak
func langkah(kecepatan: float, di_dalam: bool, dt: float) -> void:
	var lari := kecepatan > 3.0
	var pilih := ""
	if kecepatan > 0.3:
		pilih = ("lari" if lari else "jalan") + ("_dalam" if di_dalam else "_salju")
	for n in KAKI:
		var p: AudioStreamPlayer = players[n]
		_kaki[n] = move_toward(_kaki[n], 1.0 if n == pilih else 0.0, dt * 8.0)
		if _kaki[n] <= 0.01:
			if p.playing:
				p.stop()
			continue
		p.volume_db = -5.0 + linear2db(_kaki[n])
		if n == pilih:
			p.pitch_scale = clamp(kecepatan / (4.3 if lari else 1.65), 0.85, 1.1)
		if not p.playing:
			p.play()

# musik stasiun: makin dekat stasiun makin jelas
func musik(jarak: float, di_dalam: bool, dt: float) -> void:
	var p: AudioStreamPlayer = players["musik"]
	_musik = move_toward(_musik, clamp((120.0 - jarak) / 85.0, 0.0, 1.0), dt * 0.4)
	if _musik <= 0.01:
		if p.playing:
			p.stop()
		return
	p.volume_db = (-10.0 if di_dalam else -5.0) + linear2db(_musik)
	if not p.playing:
		p.play()

func _player(s: AudioStreamSample, loop: bool) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	if loop:
		s.loop_mode = AudioStreamSample.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = s.data.size() / 2
	p.stream = s
	p.volume_db = -80.0
	add_child(p)
	return p

func _make(kind: String, secs: float) -> AudioStreamSample:
	var n := int(RATE * secs)
	var data := PoolByteArray()
	data.resize(n * 2)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var w := _noise.randf_range(-1.0, 1.0)
		var v := 0.0
		match kind:
			"engine":
				lp += (w - lp) * 0.08
				var beat := 0.65 + 0.35 * sin(TAU * 12.0 * t)
				v = (sin(TAU * 36.0 * t) * 0.45 + sin(TAU * 72.0 * t + 0.6) * 0.25 + sin(TAU * 108.0 * t) * 0.14 + lp * 0.9) * beat * 0.6
			"hiss":
				lp += (w - lp) * 0.5
				v = (w - lp) * 0.5
			"roll":
				lp += (w - lp) * 0.035
				v = lp * 2.2
			"comp":
				v = sin(TAU * 58.0 * t) * 0.25 * (0.5 + 0.5 * sin(TAU * 8.0 * t)) + w * 0.04
			"clack":
				lp += (w - lp) * 0.2
				v = (lp * 1.6 + sin(TAU * 95.0 * t) * 0.6) * exp(-t * 38.0)
			"switch":
				v = w * exp(-t * 220.0) * 0.6
			"notch":
				v = (w * 0.5 + sin(TAU * 520.0 * t) * 0.4) * exp(-t * 90.0)
			"beep":
				v = sin(TAU * 1250.0 * t) * 0.45
			"door":
				lp += (w - lp) * 0.3
				v = lp * 0.5 * sin(PI * t / secs) + sin(TAU * 700.0 * t) * 0.2 * (1.0 if t < 0.15 else 0.0)
			"starter":
				lp += (w - lp) * 0.15
				v = (sin(TAU * (70.0 + t * 18.0) * t) * 0.3 + lp) * (0.55 + 0.45 * sin(TAU * 7.0 * t)) * 0.7
			"wind":
				lp += (w - lp) * (0.02 + 0.012 * sin(TAU * t / secs))
				v = lp * 3.0 * (0.75 + 0.25 * sin(TAU * 2.0 * t / secs))
			"pick":
				v = sin(TAU * (400.0 + 2500.0 * t) * t) * 0.35 * sin(PI * t / secs)
			"place":
				lp += (w - lp) * 0.1
				v = (lp * 2.0 + sin(TAU * 130.0 * t) * 0.5) * exp(-t * 30.0)
			"air":
				lp += (w - lp) * 0.45
				v = (w - lp) * exp(-t * 4.5) * 0.8
		var s := int(clamp(v, -1.0, 1.0) * 32000)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	var smp := AudioStreamSample.new()
	smp.format = AudioStreamSample.FORMAT_16_BITS
	smp.mix_rate = RATE
	smp.data = data
	return smp

# hentikan semua bunyi (saat pindah adegan)
func diam() -> void:
	for n in players:
		players[n].stop()
	for n in _kaki:
		_kaki[n] = 0.0
	_musik = 0.0
	_klakson_lepas = 0.0

func play(n: String, db := -6.0) -> void:
	players[n].volume_db = db
	players[n].play()

func _loop(n: String, amount: float, max_db: float, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = players[n]
	if amount <= 0.001:
		if p.playing:
			p.stop()
		return
	p.volume_db = max_db + linear2db(clamp(amount, 0.001, 1.0))
	p.pitch_scale = clamp(pitch, 0.3, 3.0)
	if not p.playing:
		p.play()

func wind(amount: float) -> void:
	_loop("wind", amount, -14.0)

func update_sfx(sim, dt: float, inside: bool, over: bool) -> void:
	_loop("engine", (0.4 + sim.rpm / 1800.0) if sim.rpm > 20 else 0.0, -8.0 if inside else -3.0, 0.45 + sim.rpm / 520.0)
	var air := clamp(abs(sim.bp - (0.0 if sim.emergency else sim.BRAKE_BP[sim.train_brake])) * 1.3, 0.0, 1.0)
	_loop("hiss", air if air > 0.03 else 0.0, -12.0)
	var v: float = abs(sim.speed)
	_loop("roll", v / 18.0 if v > 0.4 else 0.0, -10.0, 0.7 + v / 30.0)
	_loop("comp", 1.0 if sim.compressor else 0.0, -18.0)
	# bunyi sambungan rel: dua gandar beruntun
	_clack += v * dt
	if _clack > 12.0:
		_clack = fmod(_clack, 12.0)
		play("clack", -6.0)
		_clack2 = 2.2 / max(v, 1.0)
	if _clack2 >= 0.0:
		_clack2 -= dt
		if _clack2 < 0.0:
			play("clack", -10.0)
	_beep -= dt
	if (sim.vigilance_alarm or over) and _beep <= 0.0:
		play("beep", -8.0 if inside else -18.0)
		_beep = 0.35 if sim.vigilance_alarm else 1.0
