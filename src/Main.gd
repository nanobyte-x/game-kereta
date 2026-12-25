extends Spatial
# Perakit game: dunia, rangkaian, kabin, kamera, misi stasiun.

const CAB_POS := Vector3(0, 1.45, -6.25)
const EYE := Vector3(0.55, 1.35, 0.15)
const CAMS := ["KABIN", "LUAR", "SAMPING", "PINTU"]
const TIMES := ["SIANG", "SENJA", "MALAM"]
const GFX := ["RINGAN", "SEDANG", "TINGGI"]

var sim
var track
var mats
var world
var train
var cab
var sfx
var hud
var cam: Camera
var env: Environment
var sky: ProceduralSky
var sun: DirectionalLight

var cam_mode := 0
var yaw := 0.0
var pitch := -0.27
var orbit_yaw := 2.45
var orbit_pitch := 0.22
var orbit_dist := 26.0
var time_idx := 0
var gfx_idx := 1

var target := 0            # indeks stasiun tujuan
var phase := "menuju"      # menuju, naik, selesai
var board_t := 0.0
var score := 0
var overspeed_t := 0.0
var _screen_t := 0.0
var _vis_t := 0.0
var _hud_t := 0.0
var _grab := {}            # jari -> {lever, acc}
var _prev_delta := {}

func _ready() -> void:
	sim = load("res://src/Sim.gd").new()
	track = load("res://src/Track.gd").new()
	mats = load("res://src/Materials.gd").new()

	_environment()
	world = load("res://src/World.gd").new()
	add_child(world)
	world.build(track, mats)

	train = load("res://src/Train.gd").new()
	add_child(train)
	train.build(track, mats)

	cab = load("res://src/Cab.gd").new()
	cab.translation = CAB_POS
	train.loco.add_child(cab)
	cab.build(sim, mats, "res://assets/font/DejaVuSans-Bold.ttf")

	cam = Camera.new()
	add_child(cam)
	cam.current = true

	sfx = load("res://src/Sfx.gd").new()
	add_child(sfx)

	var layer := CanvasLayer.new()
	add_child(layer)
	hud = load("res://src/Hud.gd").new()
	hud.sim = sim
	layer.add_child(hud)

	sim.connect("message", self, "_on_message")
	sim.connect("event", self, "_on_event")
	hud.connect("pressed", self, "_on_pressed")
	hud.connect("released", self, "_on_released")
	hud.connect("look", self, "_on_look")
	hud.connect("zoom", self, "_on_zoom")
	hud.connect("world_touch", self, "_on_world_touch")
	hud.connect("world_drag", self, "_on_world_drag")
	hud.connect("world_release", self, "_on_world_release")

	sim.distance = track.stations[0].s
	train.update_train(sim.distance, 0.0, 0.0)
	_apply_time()
	_apply_gfx()
	_apply_cam()
	_update_camera()
	world.update_visibility(cam.global_transform.origin)

func _environment() -> void:
	env = Environment.new()
	sky = ProceduralSky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.background_sky = sky
	env.fog_enabled = true
	env.fog_depth_enabled = true
	env.fog_depth_begin = 90.0
	env.fog_depth_end = 430.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight.new()
	sun.directional_shadow_mode = DirectionalLight.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 55.0
	sun.shadow_bias = 0.15
	add_child(sun)

func night() -> float:
	return [0.0, 0.4, 1.0][time_idx]

func _apply_time() -> void:
	var top: Color = [Color(0.16, 0.36, 0.68), Color(0.18, 0.2, 0.38), Color(0.016, 0.028, 0.075)][time_idx]
	var hor: Color = [Color(0.66, 0.76, 0.86), Color(0.95, 0.55, 0.3), Color(0.09, 0.125, 0.21)][time_idx]
	sky.sky_top_color = top
	sky.sky_horizon_color = hor
	sky.ground_horizon_color = hor
	sky.ground_bottom_color = hor.darkened(0.6)
	sky.sun_energy = [1.0, 0.8, 0.0][time_idx]
	sky.sun_latitude = [48.0, 8.0, 40.0][time_idx]
	sky.sun_longitude = -40.0
	env.fog_color = hor
	env.ambient_light_energy = [0.85, 0.6, 0.7][time_idx]
	env.ambient_light_color = [Color(0.7, 0.75, 0.82), Color(0.75, 0.6, 0.55), Color(0.3, 0.38, 0.6)][time_idx]
	env.ambient_light_sky_contribution = [1.0, 0.85, 0.15][time_idx]
	sun.rotation_degrees = Vector3([-48.0, -13.0, -55.0][time_idx], -40, 0)
	sun.light_color = [Color(1.0, 0.96, 0.9), Color(1.0, 0.62, 0.34), Color(0.5, 0.62, 0.95)][time_idx]
	sun.light_energy = [1.05, 0.85, 0.42][time_idx]
	hud.info.time = TIMES[time_idx]
	if world:
		world.set_night(night())

func _apply_gfx() -> void:
	world.draw_far = [250.0, 380.0, 520.0][gfx_idx]
	world.draw_sleeper = [90.0, 160.0, 260.0][gfx_idx]
	world.draw_stone = [22.0, 40.0, 70.0][gfx_idx]
	env.fog_depth_end = world.draw_far + 20.0
	env.fog_depth_begin = env.fog_depth_end * 0.25
	cam.far = 900.0
	sun.shadow_enabled = gfx_idx == 2
	hud.info.gfx = GFX[gfx_idx]
	world.update_visibility(cam.global_transform.origin)

func _apply_cam() -> void:
	train.set_cab_view(cam_mode == 0)
	cab.visible = cam_mode == 0
	cab.get_node("Isian").visible = cam_mode == 0
	cam.fov = 72.0 if cam_mode == 0 else 60.0
	cam.near = 0.05 if cam_mode == 0 else 0.3
	hud.info.cam = CAMS[cam_mode]

func _update_camera() -> void:
	var loco: Transform = train.loco.global_transform
	if cam_mode == 0:
		var b := loco.basis * Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
		cam.global_transform = Transform(b, loco.xform(CAB_POS + EYE))
	elif cam_mode == 3:
		# di peron, menghadap pintu depan gerbong pertama
		var coach: Transform = train.vehicles[1].node.global_transform
		cam.look_at_from_position(coach.xform(Vector3(-4.1, 2.5, -6.4)), coach.xform(Vector3(-1.2, 1.9, -9.1)), Vector3.UP)
	else:
		var focus = loco.xform(Vector3(0, 2.2, 6.0 if cam_mode == 1 else 14.0))
		var fwd := -loco.basis.z
		var base := atan2(-fwd.x, -fwd.z)
		var a := base + (orbit_yaw if cam_mode == 1 else PI / 2.0)
		var p := orbit_pitch if cam_mode == 1 else 0.06
		var d := orbit_dist if cam_mode == 1 else 34.0
		var off := Vector3(sin(a) * cos(p), sin(p), cos(a) * cos(p)) * d
		var pos = focus + off
		pos.y = max(pos.y, track.height(sim.distance) + 1.2)
		cam.look_at_from_position(pos, focus, Vector3.UP)

# ---------------------------------------------------------------- input
func _on_message(t: String, bad: bool) -> void:
	hud.show_message(t, bad)

func _on_event(n: String) -> void:
	match n:
		"switch": sfx.play("switch", -6)
		"notch": sfx.play("notch", -8)
		"door": sfx.play("door", -6)
		"starter": sfx.play("starter", -5)
		"air_apply", "air_release", "emergency": sfx.play("air", -8)

func _on_pressed(id: String) -> void:
	match id:
		"battery": sim.toggle_battery()
		"engine": sim.toggle_engine()
		"doors":
			var was: bool = sim.doors_open
			sim.toggle_doors()
			if sim.doors_open != was and cam_mode == 0:
				hud.show_message("Pintu " + ("dibuka" if sim.doors_open else "ditutup") + ". Lihat: KAMERA > PINTU")
		"parking": sim.toggle_parking()
		"emergency": sim.toggle_emergency()
		"headlight": sim.cycle_headlight()
		"cablight": sim.toggle_cab_light()
		"horn":
			sim.horn = true
			sim.activity()
		"sand":
			sim.sand = true
			sim.activity()
		"vigil": sim.acknowledge()
		"camera":
			cam_mode = (cam_mode + 1) % CAMS.size()
			_apply_cam()
			hud.show_message("Kamera: " + CAMS[cam_mode])
		"time":
			time_idx = (time_idx + 1) % 3
			_apply_time()
			hud.show_message("Waktu: " + TIMES[time_idx])
		"gfx":
			gfx_idx = (gfx_idx + 1) % 3
			_apply_gfx()
			hud.show_message("Grafis: " + GFX[gfx_idx])
		"help": hud.help = true

func _on_released(id: String) -> void:
	if id == "horn":
		sim.horn = false
	elif id == "sand":
		sim.sand = false

func _on_look(rel: Vector2) -> void:
	if cam_mode == 0:
		yaw = clamp(yaw + rel.x * 0.004, -2.2, 2.2)
		pitch = clamp(pitch + rel.y * 0.004, -0.9, 0.5)
	elif cam_mode == 1:
		orbit_yaw -= rel.x * 0.006
		orbit_pitch = clamp(orbit_pitch + rel.y * 0.004, -0.02, 1.2)

func _on_zoom(k: float) -> void:
	if cam_mode == 0:
		cam.fov = clamp(cam.fov * k, 40.0, 80.0)
	else:
		orbit_dist = clamp(orbit_dist * k, 9.0, 80.0)

# tuas 3D di kabin: pegang lalu geser
func _on_world_touch(i: int, p: Vector2) -> void:
	if cam_mode != 0:
		return
	var best := ""
	var bd := 80.0
	for n in cab.levers:
		var w: Vector3 = cab.knob(n)
		if cam.is_position_behind(w):
			continue
		var d := cam.unproject_position(w).distance_to(p)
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
	hud.update()

func _on_world_release(i: int) -> void:
	_grab.erase(i)

# ---------------------------------------------------------------- loop
func _physics_process(dt: float) -> void:
	if hud.help:
		return
	var s: float = sim.distance
	sim.grade = (track.grade(s) * 90.0 + track.grade(s - 18.4) * 40.0 + track.grade(s - 39.3) * 40.0) / 170.0
	sim.curve_radius = track.radius(s)
	sim.step(dt)
	_mission(dt)
	_overspeed(dt)

func _overspeed(dt: float) -> void:
	var lim: int = track.speed_limit(sim.distance)
	if sim.kmh() > lim + 15:
		overspeed_t += dt
		if overspeed_t > 4.0 and not sim.emergency:
			score = int(max(0, score - 50))
			sim.apply_emergency("Kecepatan jauh di atas batas")
	else:
		overspeed_t = 0.0

func _mission(dt: float) -> void:
	var st: Dictionary = track.stations[target]
	var d: float = track.delta(sim.distance, st.s)      # positif = stasiun di depan
	# sinyal merah dilanggar
	for i in world.signals.size():
		var g: Dictionary = world.signals[i]
		var ds: float = track.delta(sim.distance, g.s) - 7.5     # dari ujung depan lok
		if _prev_delta.has(i) and _prev_delta[i] > 0.0 and ds <= 0.0 and sim.speed > 0.0 and not g.open and abs(ds) < 5.0:
			score = int(max(0, score - 100))
			sim.apply_emergency("Melanggar sinyal merah")
		if g.open and ds < -90.0 and ds > -400.0:
			world.set_signal(i, false)
		_prev_delta[i] = ds
	match phase:
		"menuju":
			if abs(d) <= 8.0 and abs(sim.speed) < 0.05 and sim.doors_open:
				phase = "naik"
				board_t = 8.0
				var pts := int(max(10, 100 - abs(d) * 11.0))
				if sim.odometer > 50.0:
					score += pts
					sim.say("Berhenti di %s: selisih %.1f m, +%d" % [st.name, abs(d), pts])
				else:
					sim.say("Penumpang naik di " + st.name)
			elif d < -40.0 and d > -200.0:
				score = int(max(0, score - 30))
				sim.say("Stasiun %s terlewat!" % st.name, true)
				target = (target + 1) % track.stations.size()
		"naik":
			if sim.doors_open:
				board_t -= dt
				if board_t <= 0.0:
					phase = "selesai"
					world.set_signal(target, true)
					sim.say("Sinyal hijau. Tutup pintu lalu berangkat")
			else:
				board_t = max(board_t, 2.0)
		"selesai":
			if not sim.doors_open and d < -15.0:
				target = (target + 1) % track.stations.size()
				phase = "menuju"
				sim.say("Tujuan berikutnya: " + track.stations[target].name)

func _hint() -> String:
	var st: Dictionary = track.stations[target]
	var d: float = track.delta(sim.distance, st.s)
	if sim.emergency:
		return "Darurat: tunggu berhenti lalu tekan DARURAT untuk reset"
	if not sim.battery:
		return "Tekan AKI"
	if sim.engine == 0:
		return "Tekan MESIN (reverser NETRAL, gas 0)"
	if sim.engine == 1:
		return "Menunggu mesin hidup..."
	if phase == "menuju" and abs(d) <= 8.0 and abs(sim.speed) < 0.05:
		return "Posisi pas! Tekan PINTU"
	if phase == "naik":
		return "Penumpang naik... %d" % int(ceil(board_t)) if sim.doors_open else "Buka PINTU lagi"
	if sim.doors_open:
		return "Tutup PINTU"
	if sim.reverser == 0 and abs(sim.speed) < 0.3:
		return "Pindahkan REVERSER ke MAJU"
	if sim.parking:
		return "Lepas rem PARKIR"
	if sim.bp < 4.4 and abs(sim.speed) < 0.3:
		return "Geser REM RANGKAIAN ke LEPAS, tunggu pipa 5.0"
	if sim.indep_brake > 0 and abs(sim.speed) < 0.3:
		return "Kembalikan REM LOK ke 0"
	if abs(sim.speed) < 0.3 and sim.throttle == 0:
		if d < -8.0 and phase == "menuju":
			return "Kelewatan: REVERSER MUNDUR, maju pelan"
		return "Naikkan GAS"
	if phase == "menuju" and d > 0.0 and d < 260.0:
		return "Stasiun %s di depan, mulai mengerem" % st.name
	return ""

func _process(dt: float) -> void:
	train.update_train(sim.distance, sim.speed if not hud.help else 0.0, dt)
	var over: bool = sim.kmh() > track.speed_limit(sim.distance) + 5
	train.update_doors(sim.doors_open, dt)
	train.set_lights(sim.headlight, sim.cab_light, sim.reverser, night())
	cab.night = night()
	cab.update_cab(dt, over, sim.power_cut == "" and sim.battery)
	_update_camera()
	sfx.update_sfx(sim, dt, cam_mode == 0, over)

	_vis_t -= dt
	if _vis_t <= 0.0:
		_vis_t = 0.25
		world.update_visibility(cam.global_transform.origin)
	_hud_t -= dt
	if _hud_t <= 0.0:
		_hud_t = 0.08
		var st: Dictionary = track.stations[target]
		var d: float = track.delta(sim.distance, st.s)
		if d < -60.0:
			d = track.ahead(sim.distance, st.s)
		hud.info.next = st.name
		hud.info.dist = d
		hud.info.limit = track.speed_limit(sim.distance)
		hud.info.score = score
		hud.info.fps = Engine.get_frames_per_second()
		hud.info.hint = _hint()
		hud.info.over = over
		hud.update()
	_screen_t -= dt
	if _screen_t <= 0.0 and cam_mode == 0:
		_screen_t = 0.15
		cab.screen.info = {"next": track.stations[target].name, "dist": hud.info.dist, "limit": track.speed_limit(sim.distance)}
		cab.refresh_screen()

func _notification(what: int) -> void:
	if what == MainLoop.NOTIFICATION_WM_GO_BACK_REQUEST and hud:
		if hud.help:
			get_tree().quit()
		else:
			hud.help = true
			hud.update()
