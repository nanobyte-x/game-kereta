extends SceneTree
# Tes logika lokomotif tanpa tampilan:  godot3-server -s test/test_sim.gd

var fails := 0
var Sim = load("res://src/Sim.gd")
var Track = load("res://src/Track.gd")

func check(cond: bool, what: String) -> void:
	print(("OK    " if cond else "GAGAL ") + what)
	if not cond:
		fails += 1

func run(sim, secs: float, ack := true) -> void:
	var dt := 1.0 / 60.0
	for i in int(secs * 60):
		if ack and i % 600 == 0:
			sim.acknowledge()
		sim.step(dt)

func ready_sim() -> Object:
	var s = Sim.new()
	s.toggle_battery()
	s.toggle_engine()
	run(s, 4.0)
	s.set_reverser(1)
	s.toggle_parking()
	s.set_train_brake(0)
	run(s, 8.0)
	return s

func _init() -> void:
	var s = Sim.new()
	s.toggle_engine()
	check(s.engine == 0, "mesin tidak hidup tanpa aki")
	s.toggle_battery()
	s.set_reverser(1)
	s.toggle_engine()
	check(s.engine == 0, "starter ditolak jika reverser tidak netral")
	s.set_reverser(0)
	s.toggle_engine()
	run(s, 1.0)
	check(s.engine == 1, "starter berputar dulu")
	run(s, 3.0)
	check(s.engine == 2 and s.rpm > 250, "mesin hidup, rpm %d" % s.rpm)

	s = ready_sim()
	check(abs(s.bp - 5.0) < 0.05, "pipa rem terisi 5.0 (%.2f)" % s.bp)
	check(s.bc_loco < 0.05, "silinder rem lepas")
	s.set_throttle(3)
	run(s, 20.0)
	check(s.kmh() > 25 and s.distance > 50, "kereta jalan %.1f km/j" % s.kmh())
	s.set_reverser(-1)
	check(s.reverser == 1, "reverser terkunci saat gas > 0")
	s.set_throttle(0)
	s.set_reverser(-1)
	check(s.reverser == 1, "reverser terkunci saat jalan")
	s.toggle_doors()
	check(not s.doors_open, "pintu terkunci saat jalan")
	var v0: float = s.kmh()
	var d0: float = s.distance
	s.set_train_brake(5)
	run(s, 60.0)
	check(s.speed == 0.0, "rem penuh menghentikan dari %.0f km/j dalam %.0f m" % [v0, s.distance - d0])

	s = ready_sim()
	s.set_throttle(8)
	run(s, 0.5)
	check(s.slip, "gas 8 dari diam = roda selip")
	s.sand = true
	run(s, 0.1)
	check(not s.slip, "pasir menghilangkan selip")
	s.sand = false
	run(s, 90.0)
	check(s.kmh() > 70 and s.kmh() < 140, "kecepatan puncak wajar %.0f km/j" % s.kmh())
	run(s, 130.0, false)
	check(s.emergency and s.speed == 0.0, "waspada tidak direspons = rem darurat sampai berhenti")
	s.set_throttle(2)
	check(s.throttle == 0, "gas ditolak saat darurat")
	s.toggle_emergency()
	check(not s.emergency, "darurat bisa direset setelah berhenti")

	s = ready_sim()
	s.toggle_doors()
	s.set_throttle(4)
	run(s, 5.0)
	check(s.speed == 0.0, "tidak jalan dengan pintu terbuka")
	s.toggle_doors()
	s.set_reverser(0)
	s.set_throttle(0)
	s.set_reverser(-1)
	s.set_throttle(3)
	run(s, 10.0)
	check(s.speed < -1.0, "mundur bisa")

	s = ready_sim()
	s.grade = 0.028
	s.set_train_brake(5)
	run(s, 20.0)
	check(s.speed == 0.0, "rem menahan di tanjakan")
	s.set_train_brake(0)
	run(s, 15.0)
	check(s.speed < -0.5, "tanpa rem & gas, mundur di tanjakan")

	s = ready_sim()
	var mr0: float = s.mr
	for i in 8:
		s.set_train_brake(5)
		run(s, 4.0)
		s.set_train_brake(0)
		run(s, 6.0)
	run(s, 60.0)
	check(s.mr > 7.4 and s.mr <= 9.01, "kompresor menjaga MR (%.2f, awal %.2f)" % [s.mr, mr0])

	var t = Track.new()
	check(t.pos(0).distance_to(t.pos(t.length - 0.001)) < 0.05, "lintasan tertutup (%.0f m)" % t.length)
	var worst := 0.0
	var x := 0.0
	while x < t.length:
		worst = max(worst, abs(t.pos(x + 1.0).distance_to(t.pos(x)) - 1.0))
		x += 1.0
	check(worst < 0.02, "lintasan mulus (selisih %.4f)" % worst)
	for st in t.stations:
		check(t.radius(st.s) == 0.0 and abs(t.grade(st.s)) < 0.002 and t.radius(st.s - 55) == 0.0, "stasiun %s di lurus datar (s=%.0f)" % [st.name, st.s])

	print("GAGAL: %d" % fails)
	quit(1 if fails else 0)
