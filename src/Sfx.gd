extends Node
# Suara dibuat dari kode (tanpa file audio).

const RATE := 22050
var players := {}
var _noise := RandomNumberGenerator.new()
var _clack := 0.0
var _clack2 := -1.0
var _beep := 0.0

func _ready() -> void:
	_noise.seed = 5
	players["engine"] = _player(_make("engine", 1.0), true)
	players["horn"] = _player(_make("horn", 0.5), true)
	players["hiss"] = _player(_make("hiss", 1.0), true)
	players["roll"] = _player(_make("roll", 1.0), true)
	players["comp"] = _player(_make("comp", 0.5), true)
	players["wind"] = _player(_make("wind", 3.0), true)
	for n in ["clack", "switch", "notch", "beep", "door", "starter", "air", "step", "eat", "drink", "pick", "place"]:
		players[n] = _player(_make(n, {"clack": 0.12, "switch": 0.05, "notch": 0.07, "beep": 0.18, "door": 0.9, "starter": 3.0, "air": 0.7,
			"step": 0.1, "eat": 0.8, "drink": 0.9, "pick": 0.12, "place": 0.15}[n]), false)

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
			"horn":
				v = 0.0
				for hz in [310.0, 370.0, 466.0]:
					v += sin(TAU * hz * t) * 0.2 + sin(TAU * hz * 2.0 * t) * 0.09 + sin(TAU * hz * 3.0 * t) * 0.04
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
			"step":
				lp += (w - lp) * 0.25
				v = lp * 1.4 * exp(-t * 45.0)
			"eat":
				lp += (w - lp) * 0.4
				v = (w - lp) * 0.9 * max(0.0, sin(TAU * 4.5 * t)) * (1.0 - t / secs)
			"drink":
				v = sin(TAU * (260.0 + 130.0 * fmod(t * 4.0, 1.0)) * t) * 0.3 * max(0.0, sin(TAU * 4.0 * t))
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
	_loop("horn", 1.0 if (sim.horn and sim.battery) else 0.0, -4.0)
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
