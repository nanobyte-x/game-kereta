extends SceneTree
# Main dari ujung ke ujung: tekan tombol HUD seperti jari, lalu supir otomatis keliling 2 stasiun.
var m
var fails := 0
var t := 0.0
const DT := 1.0 / 60.0

func check(c: bool, what: String) -> void:
	print(("OK    " if c else "GAGAL ") + what)
	if not c:
		fails += 1

func tap(id: String) -> void:
	for b in m.hud.buttons:
		if b.id == id:
			m.hud._down(0, b.rect.position + b.rect.size * 0.5)
			m.hud._up(0)
			return
	check(false, "tombol ada: " + id)

func lever(id: String, slot: int) -> void:
	var r: Rect2 = m.hud.levers[id]
	var n: int = m.hud._lever_count(id)
	m.hud._down(1, Vector2(r.position.x + r.size.x * 0.5, r.position.y + 34 + (slot + 0.5) * (r.size.y - 38) / n))
	m.hud._up(1)

func tick(secs: float) -> void:
	for i in int(secs / DT):
		m._physics_process(DT)
		t += DT

func drive_to_next() -> Dictionary:
	var s = m.sim
	var sig_trip := false
	var elapsed := 0.0
	var vmax := 0.0
	while elapsed < 600.0:
		var st: Dictionary = m.track.stations[m.target]
		var d: float = m.track.delta(s.distance, st.s)
		if d < -100.0:
			d = m.track.ahead(s.distance, st.s)
		var lim: float = m.track.speed_limit(s.distance)
		var want: float = min(lim - 3.0, sqrt(max(0.0, 2.0 * 0.35 * (d - 1.0))) * 3.6)
		if d < 30.0:
			want = min(want, 3.0 + d * 0.5)
		if d < 0.8:
			want = 0.0
		var v: float = s.kmh()
		if want <= 0.0:
			s.set_throttle(0)
			s.set_train_brake(5)
		elif v > want + 4.0:
			s.set_throttle(0)
			s.set_train_brake(int(clamp((v - want) / 4.0, 1, 4)))
		elif v > want + 1.0:
			s.set_throttle(0)
		else:
			s.set_train_brake(0)
			if v < want - 2.0 and s.bp > 4.5:
				s.set_throttle(int(clamp((want - v) / 3.0 + 1, 1, 5)))
		if s.vigilance_t > 30.0:
			tap("vigil")
		tick(0.25)
		elapsed += 0.25
		vmax = max(vmax, s.kmh())
		if s.emergency:
			sig_trip = true
			break
		if d < 8.0 and s.speed == 0.0 and s.train_brake == 5:
			break
	var st2: Dictionary = m.track.stations[m.target]
	return {"err": m.track.delta(s.distance, st2.s), "time": elapsed, "vmax": vmax, "trip": sig_trip}

func board() -> void:
	tap("doors")
	tick(10.0)
	check(m.phase == "selesai" and m.world.signals[m.target].open, "penumpang naik, sinyal hijau (%s)" % m.track.stations[m.target].name)
	tap("doors")

func _init() -> void:
	m = load("res://Main.tscn").instance()
	root.add_child(m)

func _idle(_d: float) -> bool:
	var s = m.sim
	m.set_physics_process(false)
	tap("battery")            # sentuhan pertama menutup layar bantuan
	check(not m.hud.help and not s.battery, "layar bantuan tertutup")
	tap("battery")
	check(s.battery, "tombol AKI")
	tap("engine")
	tick(4.0)
	check(s.engine == 2, "tombol MESIN")
	# animasi pintu: 4 daun sisi peron (2 gerbong), lok tidak ikut
	check(m.train.doors.size() == 4, "4 daun pintu terpasang (%d)" % m.train.doors.size())
	m.train.update_doors(true, 5.0)
	var open_ok := true
	for dr in m.train.doors:
		open_ok = open_ok and abs(dr.node.rotation.y - dr.angle) < 0.01
	check(open_ok, "pintu berputar terbuka")
	m.train.update_doors(false, 0.5)
	check(m.train.door_t > 0.3 and m.train.door_t < 0.9, "menutup bertahap, bukan langsung")
	m.train.update_doors(false, 5.0)
	check(m.train.doors[0].node.rotation.y == 0.0, "pintu tertutup rapat")
	board()
	lever("reverser", 0)
	check(s.reverser == 1, "tuas reverser")
	tap("parking")
	check(not s.parking, "tombol PARKIR")
	lever("brake", 0)
	check(s.train_brake == 0, "tuas rem rangkaian")
	tick(6.0)
	lever("throttle", 6)
	check(s.throttle == 2, "tuas gas (%d)" % s.throttle)
	for leg in 3:
		var name_: String = m.track.stations[m.target if leg > 0 else 1].name
		if leg == 0:
			tick(15.0)
			check(m.target == 1 and m.phase == "menuju", "tujuan jadi Mekarsari")
		var score0: int = m.score
		var r := drive_to_next()
		check(not r.trip, "tidak kena rem darurat di perjalanan ke " + name_)
		check(abs(r.err) <= 8.0, "berhenti di %s, selisih %.1f m, %d detik, puncak %.0f km/j" % [name_, r.err, r.time, r.vmax])
		board()
		check(m.score > score0, "skor bertambah jadi %d" % m.score)
		lever("brake", 0)
		tick(6.0)
		lever("throttle", 5)
		tick(12.0)
	# klakson tahan/lepas
	for b in m.hud.buttons:
		if b.id == "horn":
			m.hud._down(3, b.rect.position + b.rect.size * 0.5)
			check(s.horn, "klakson bunyi selama ditahan")
			m.hud._up(3)
			check(not s.horn, "klakson berhenti saat dilepas")
	# sinyal merah
	var st: Dictionary = m.track.stations[m.target]
	s.distance = st.s - 30.0
	s.speed = 8.0
	m.world.set_signal(m.target, false)
	s.emergency = false
	m._prev_delta.clear()
	tick(8.0)
	check(s.emergency, "menerobos sinyal merah = rem darurat")
	print("GAGAL: %d" % fails)
	quit(1 if fails else 0)
	return true
