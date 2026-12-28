extends Reference
# Simulasi lokomotif real-time. Tanpa node, supaya bisa dites headless.

signal message(text, bad)
signal event(name)

const G := 9.81
const BRAKE_NAMES := ["LEPAS", "REM 1", "REM 2", "REM 3", "REM 4", "PENUH", "DARURAT"]
const BRAKE_BP := [5.0, 4.6, 4.3, 4.05, 3.8, 3.5, 0.0]

var loco_mass := 90000.0
var train_mass := 170000.0

# kontrol
var battery := false
var engine := 0            # 0 mati, 1 starter, 2 hidup
var throttle := 0          # 0..8
var reverser := 0          # -1 mundur, 0 netral, 1 maju
var train_brake := 5       # indeks BRAKE_NAMES
var indep_brake := 0       # 0..4
var parking := true
var emergency := false
var sand := false
var horn := false
var headlight := 0         # 0 mati, 1 redup, 2 jauh
var cab_light := false
var doors_open := false
var auto := false          # mode Otomatis (dikendalikan Main)
var auto_target := 0.0     # m/s
var stopping := false      # tombol Stop: berhenti bertahap lalu mesin mati
var stop_rate := 0.0
var no_vigilance := false
var hold := false          # pemain di luar: kereta ditahan

# keadaan fisik
var speed := 0.0           # m/s, positif = maju
var distance := 0.0        # m sepanjang lintasan
var odometer := 0.0
var accel := 0.0
var rpm := 0.0
var bp := 3.5              # pipa rem (bar)
var mr := 8.2              # reservoir utama (bar)
var bc_train := 3.75
var bc_loco := 3.5
var amps := 0.0
var tractive := 0.0
var slip := false
var compressor := false
var vigilance_t := 0.0
var vigilance_alarm := false
var start_t := 0.0
var power_cut := ""
var sand_left := 100.0

# diisi oleh dunia tiap langkah
var grade := 0.0           # sin sudut, positif = menanjak ke arah maju
var curve_radius := 0.0    # 0 = lurus

func say(t: String, bad := false) -> void:
	emit_signal("message", t, bad)

func activity() -> void:
	vigilance_t = 0.0
	vigilance_alarm = false

# ---------------------------------------------------------------- perintah
func toggle_battery() -> void:
	activity()
	if battery:
		if engine != 0 or abs(speed) > 0.1:
			say(tr("Matikan mesin dan hentikan kereta dulu"), true)
			return
		battery = false
		headlight = 0
		cab_light = false
	else:
		battery = true
	emit_signal("event", "switch")

func toggle_engine() -> void:
	activity()
	if engine != 0:
		if abs(speed) > 0.1:
			say(tr("Mesin tidak bisa dimatikan saat kereta berjalan"), true)
			return
		engine = 0
		throttle = 0
		say(tr("Mesin dimatikan"))
		return
	if not battery:
		say(tr("Nyalakan AKI dulu"), true)
	elif reverser != 0 or throttle != 0:
		say(tr("Posisikan reverser NETRAL dan gas 0"), true)
	else:
		engine = 1
		start_t = 0.0
		say(tr("Menghidupkan mesin..."))
		emit_signal("event", "starter")

# sentuhan manual membatalkan Otomatis
func _manual() -> void:
	if auto:
		auto = false
		say(tr("Otomatis dimatikan: kendali manual"))

func set_throttle(n: int) -> void:
	activity()
	if stopping:
		return
	_manual()
	n = int(clamp(n, 0, 8))
	if n == throttle:
		return
	if n > 0 and emergency:
		say(tr("Rem darurat aktif: reset dulu"), true)
		return
	throttle = n
	emit_signal("event", "notch")

func set_reverser(d: int) -> void:
	activity()
	_manual()
	d = int(clamp(d, -1, 1))
	if d == reverser:
		return
	if throttle != 0:
		say(tr("Turunkan gas ke 0 dulu"), true)
	elif abs(speed) > 0.3:
		say(tr("Reverser hanya bisa dipindah saat berhenti"), true)
	else:
		reverser = d
		emit_signal("event", "switch")

func set_train_brake(i: int) -> void:
	activity()
	_manual()
	i = int(clamp(i, 0, 6))
	if i == train_brake:
		return
	train_brake = i
	emit_signal("event", "air_apply" if i > 0 else "air_release")
	if i == 6:
		apply_emergency("Handel rem di posisi DARURAT")

func set_indep_brake(i: int) -> void:
	activity()
	_manual()
	i = int(clamp(i, 0, 4))
	if i != indep_brake:
		indep_brake = i
		emit_signal("event", "air_apply")

func toggle_parking() -> void:
	activity()
	_manual()
	if not parking and abs(speed) > 0.3:
		say(tr("Rem parkir hanya saat berhenti"), true)
		return
	parking = not parking
	emit_signal("event", "switch")

func apply_emergency(reason: String) -> void:
	if emergency:
		return
	emergency = true
	throttle = 0
	train_brake = 6
	say(tr("REM DARURAT! %s") % tr(reason), true)
	emit_signal("event", "emergency")

func toggle_emergency() -> void:
	activity()
	_manual()
	if not emergency:
		apply_emergency("Tombol darurat ditekan")
	elif abs(speed) > 0.1:
		say(tr("Tunggu kereta berhenti untuk reset darurat"), true)
	else:
		emergency = false
		train_brake = 5
		say(tr("Darurat direset. Lepas rem untuk mengisi pipa rem."))

func toggle_doors() -> void:
	activity()
	if abs(speed) > 0.1:
		say(tr("Pintu hanya bisa dibuka saat berhenti"), true)
		return
	doors_open = not doors_open
	emit_signal("event", "door")

func cycle_headlight() -> void:
	activity()
	if not battery:
		say(tr("Nyalakan AKI dulu"), true)
		return
	headlight = (headlight + 1) % 3
	emit_signal("event", "switch")

func toggle_cab_light() -> void:
	activity()
	if not battery:
		say(tr("Nyalakan AKI dulu"), true)
		return
	cab_light = not cab_light
	emit_signal("event", "switch")

func acknowledge() -> void:
	activity()
	emit_signal("event", "switch")

# tombol Stop: berhenti mulus dalam 10 detik sesuai kecepatan, lalu mesin mati
func start_stop() -> void:
	activity()
	auto = false
	throttle = 0
	if abs(speed) < 0.05:
		_shutdown()
		return
	if stopping:
		return
	stopping = true
	stop_rate = abs(speed) / 10.0
	train_brake = 3
	emit_signal("event", "air_apply")
	say(tr("Mematikan kereta: berhenti dalam 10 detik"))

func _shutdown() -> void:
	stopping = false
	speed = 0.0
	engine = 0
	throttle = 0
	train_brake = 5
	parking = true
	say(tr("Kereta dimatikan"))

# ---------------------------------------------------------------- fisika
func step(dt: float) -> void:
	_engine(dt)
	_air(dt)
	if hold:
		speed = 0.0
		accel = 0.0
		stopping = false
	elif stopping:
		_glide(0.0, stop_rate, dt)
		if speed == 0.0:
			_shutdown()
	elif auto:
		var up := auto_target > speed
		if up and auto_target - speed > 0.15:
			throttle = int(clamp(2.0 + (auto_target - speed), 2, 7))
			train_brake = 0
		elif auto_target < speed - 0.15:
			throttle = 0
			train_brake = 2
		else:
			throttle = 1 if auto_target > 0.5 else 0
			train_brake = 0
		_glide(auto_target, 0.45 if up else 0.8, dt)
	else:
		_vigilance(dt)
		_motion(dt)

func _glide(target: float, rate: float, dt: float) -> void:
	var before := speed
	speed = move_toward(speed, target, rate * dt)
	accel = (speed - before) / max(dt, 0.0001)
	distance += speed * dt
	odometer += abs(speed) * dt
	amps = move_toward(amps, throttle * 140.0, 900.0 * dt)
	slip = false
	power_cut = "" if engine == 2 else "mesin mati"

func _engine(dt: float) -> void:
	var target := 0.0
	if engine == 1:
		start_t += dt
		target = 180.0
		if start_t > 3.0:
			engine = 2
			say(tr("Mesin hidup"))
	elif engine == 2:
		target = 330.0 + throttle * 90.0
	rpm = move_toward(rpm, target, (220.0 if target > rpm else 160.0) * dt)

func _air(dt: float) -> void:
	# kompresor
	if engine == 2:
		if mr < 7.5:
			compressor = true
		elif mr >= 9.0:
			compressor = false
	else:
		compressor = false
	if compressor:
		mr = min(9.0, mr + (0.055 + rpm * 0.00006) * dt)
	mr = max(0.0, mr - 0.0015 * dt)          # kebocoran kecil

	var target: float = BRAKE_BP[train_brake]
	if emergency:
		target = 0.0
	if target < bp:
		bp = max(target, bp - (4.0 if target <= 0.0 else 0.7) * dt)
	elif mr > target + 0.3:
		var add := min(target - bp, 0.4 * dt)
		bp += add
		mr -= add * 0.22                      # mengisi pipa rem memakai udara
	var bct := clamp((5.0 - bp) * 2.5, 0.0, 3.8)
	bc_train = move_toward(bc_train, bct, (1.8 if bct > bc_train else 1.0) * dt)
	var bcl := max(bc_train, indep_brake * 3.5 / 4.0)
	bc_loco = move_toward(bc_loco, bcl, 2.2 * dt)

func _vigilance(dt: float) -> void:
	if abs(speed) < 1.0 or emergency or no_vigilance:
		vigilance_t = 0.0
		vigilance_alarm = false
		return
	vigilance_t += dt
	if vigilance_t > 45.0 and not vigilance_alarm:
		vigilance_alarm = true
		say(tr("Tekan WASPADA!"), true)
	if vigilance_t > 55.0:
		apply_emergency("Masinis tidak merespons")

func _motion(dt: float) -> void:
	# traksi
	power_cut = ""
	if engine != 2:
		power_cut = "mesin mati"
	elif reverser == 0:
		power_cut = "reverser netral"
	elif doors_open:
		power_cut = "pintu terbuka"
	elif emergency:
		power_cut = "rem darurat"
	elif bp < 4.4:
		power_cut = "rem rangkaian aktif"
	var demand := 0.0
	if power_cut == "" and throttle > 0:
		var frac := throttle / 8.0
		demand = min(260000.0 * frac, 1500000.0 * pow(frac, 1.6) / max(abs(speed), 1.0) + 8000.0 * frac)
	var mu := 0.34 if (sand and sand_left > 0.0) else 0.24
	var grip := mu * loco_mass * G
	slip = demand > grip and abs(speed) < 9.0
	tractive = grip * 0.72 if slip else demand
	if sand and sand_left > 0.0:
		sand_left = max(0.0, sand_left - 3.0 * dt)
	elif not sand and abs(speed) < 0.1:
		sand_left = min(100.0, sand_left + 1.0 * dt)
	amps = move_toward(amps, (demand / 260000.0) * 1300.0 * (1.0 if not slip else 0.8), 900.0 * dt)

	var drive := tractive * reverser - train_mass * G * grade
	var resist := 2200.0 + 70.0 * abs(speed) + 5.5 * speed * speed
	if curve_radius > 1.0:
		resist += train_mass * G * 0.65 / curve_radius
	var brake := (bc_loco / 3.5) * 0.12 * loco_mass * G \
		+ (bc_train / 3.8) * (0.115 if emergency else 0.095) * train_mass * G
	if parking:
		brake += 45000.0
	var opposing := resist + brake

	var before := speed
	if abs(speed) < 0.02:
		if abs(drive) <= opposing:
			speed = 0.0
		else:
			speed += sign(drive) * (abs(drive) - opposing) / train_mass * dt
	else:
		var v := speed + (drive - sign(speed) * opposing) / train_mass * dt
		if sign(v) != sign(speed) and abs(drive) <= opposing:
			v = 0.0
		speed = v
	accel = (speed - before) / max(dt, 0.0001)
	distance += speed * dt
	odometer += abs(speed) * dt

func kmh() -> float:
	return abs(speed) * 3.6
