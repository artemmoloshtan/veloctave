extends Node3D
## Game controller: title screen, race and time trial, rolling start, respawns,
## pads, checkpoints, records, ghost, audio mix and the HUD feed.
## Headless playtests:  godot --headless --fixed-fps 120 --path . -- --autotest=racing

const LEVEL_PATH := "res://data/level01_dimension.json"
enum State { MENU, COUNTDOWN, RACING, FINISHED }

var level: Dictionary
var hc: Dictionary
var track: Track
var world: WorldFx
var clock: MusicClock
var player: PlayerCraft
var rivals: Array[RivalCraft] = []   # the opponents (ghosts unless opponents.collide is true)
var duel: RivalCraft                  # the reference opponent for the main-bend sector stats
var opponents_collide := false
var ghost: GhostCraft
var cam: ChaseCamera
var ui: GameUI
var sfx: Sfx
var sparks: CPUParticles3D
var burst: CPUParticles3D
var edge_field: EdgeField
var vfx: CraftVfx
var settings := GameSettings.new()
var perf: PerfMonitor
var city_probe: CityProbe
var section_starts: Array = []     # [[s0, name], ...] sorted, for HUD/perf context

# benchmark
var bench := ""
var bench_end_s := INF
var bench_teleported := false
var bench_target := Vector2i(1920, 1080)
var bench_sized := false
var bench_t := 0.0

var state := State.MENU
var mode := "race"            # "race" or "trial"
var paused := false
var countdown := 3.0
var race_time := 0.0
var player_time := -1.0
var rival_time := -1.0        # the duel opponent's time (kept for test reports)
var finish_order: Array[String] = []
var park_s := 0.0        # where the player's pod stops after the finish
var park_a := 4.0        # its steady deceleration there (m/s²)
var prev_best := -1.0
var last_record := false
var respawn_t := -1.0
var respawn_reason := ""
var using_pad := false
var _applied_fullscreen: Variant = null   # fullscreen setting last applied to the window
var steer_smooth := 0.0
var ref_speed := 82.5
var role_for_event := {}
var attract_s := 0.0

var checkpoints: Array = []
var cp_next := 0
var cp_times: Array = []
var pads: Array = []
var sector_in_t := -1.0
var sector_x_sum := 0.0
var sector_gap_in := 0.0
var last_sector := {}
var best_sector := {}
var prev_s := -INF
var _was_on_wall := false
var _was_air := false

# telemetry
var reveal_info := {}
var cue_log: Array = []
var hard_hits := 0
var scrapes := 0
var bump_frames := 0
var wrecks: Array = []
var landings := 0
var hard_landings := 0
var max_air := 0.0
var last_cue := ""
var min_speed := INF
var speed_sum := 0.0
var speed_n := 0

# autotest
var autotest := ""
var bot: BotDriver
var restart_done := false
var restart_checks := {}
var test_args := {}
var shot_times: Array = []
var shot_idx := 0
var shooting := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	level = _load_level()
	_read_cmdline()
	hc = level["handling"]
	ref_speed = float(level.get("reference_speed", 82.5))
	settings.load_all()
	_setup_input()
	if not autotest:
		# Mac basics: a sensible smallest window, and the Fullscreen setting follows the
		# window when it is put in or out of full screen with the green button or the View menu.
		DisplayServer.window_set_min_size(Vector2i(1024, 576))
		get_window().size_changed.connect(_on_window_resized)
	for k in level.get("cue_roles", {}).keys():
		role_for_event[String(level["cue_roles"][k])] = String(k)

	track = Track.new()
	track.name = "Track"
	add_child(track)
	track.build(level["track"])
	_resolve_positions()

	world = WorldFx.new()
	world.name = "World"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	world.build(track, level)

	var viz := AudioViz.new()
	viz.name = "AudioViz"
	add_child(viz)
	clock = MusicClock.new()
	clock.name = "MusicClock"
	add_child(clock)
	clock.setup(level["music"], level.get("cues", []))
	clock.cue.connect(_on_cue)

	sfx = Sfx.new()
	sfx.name = "Sfx"
	add_child(sfx)

	player = PlayerCraft.new()
	player.name = "Player"
	add_child(player)
	player.setup(track, hc)
	player.beat_len = clock.beat_len
	player.hard_hit.connect(_on_hard_hit)
	player.scraped.connect(_on_scrape)
	player.charge_gained.connect(_on_charge)
	player.boosted.connect(func():
		sfx.play("boost")
		vfx.on_boost())
	player.edge_contact.connect(func(side: float, _s_hit: float, vn: float):
		sfx.play_side("field_zap", side, clampf(linear_to_db(clampf(vn / 8.0, 0.25, 1.4)), -12.0, 3.0)))
	player.landed.connect(_on_landed)
	player.wrecked.connect(_on_wrecked)
	_make_particles()
	vfx = CraftVfx.new()
	vfx.name = "CraftVfx"
	add_child(vfx)
	vfx.setup(player)
	edge_field = EdgeField.new()
	edge_field.name = "EdgeField"
	add_child(edge_field)
	edge_field.setup(track, player)

	track.compute_racing_line(track.half_width - float(hc.get("half_width", 1.05)) - 2.0)
	_make_opponents()

	ghost = GhostCraft.new()
	ghost.name = "Ghost"
	add_child(ghost)
	ghost.setup()

	cam = ChaseCamera.new()
	cam.name = "ChaseCamera"
	cam.near = 0.2
	cam.far = 12000.0
	add_child(cam)
	cam.current = true
	cam.setup_effects()
	# Opponent engines are 3D sounds; Doppler needs the listening camera's motion.
	cam.doppler_tracking = Camera3D.DOPPLER_TRACKING_PHYSICS_STEP
	sfx.set_flybys(world.flybys)

	ui = GameUI.new()
	ui.name = "UI"
	add_child(ui)
	ui.setup(track, level, settings)
	ui.action.connect(_on_ui_action)
	ui.ui_sound.connect(func(k: String): sfx.play(k))
	ui.setting_changed.connect(_on_setting_changed)

	perf = PerfMonitor.new()
	perf.name = "Perf"
	add_child(perf)
	city_probe = CityProbe.new()
	city_probe.name = "CityProbe"
	add_child(city_probe)
	city_probe.set_active(bool(settings.get_v("reflections")))
	# The road and its edge glow stay out of the reflection views (CityProbe renders layer 1
	# only). The probe hangs just above the track, so the road filled much of its downward and
	# side views, and far towers whose glass looks down reflected that dark asphalt as black.
	for root in [track, edge_field]:
		for n in (root as Node).find_children("*", "VisualInstance3D", true, false):
			(n as VisualInstance3D).layers = CityProbe.NOT_IN_PROBE
	for k in track.segment_ranges.keys():
		section_starts.append([float((track.segment_ranges[k] as Vector2).x), String(k)])
	section_starts.sort_custom(func(a, b): return a[0] < b[0])

	_apply_settings()
	_parse_args()
	_parse_bench()
	if test_args.has("mutemusic"):
		# Tests: listen to the effects alone.
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)
	if test_args.has("uitest"):
		_ui_test()
		return
	if test_args.has("envcheck"):
		_env_check.call_deferred()
		return
	if test_args.has("uishots"):
		RenderingServer.render_loop_enabled = false
		_ui_shots.call_deferred()
		return
	if autotest != "":
		start_race("trial" if test_args.has("trial") else "race")
	else:
		enter_menu()


func _load_level() -> Dictionary:
	var f := FileAccess.open(LEVEL_PATH, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	return data if typeof(data) == TYPE_DICTIONARY else {}


## Turn {"segment": name, "at": 0..1} references into distances.
func _resolve(v: Variant) -> Variant:
	if v is Dictionary:
		var d: Dictionary = v
		if d.has("segment"):
			var r: Vector2 = track.segment_ranges.get(String(d["segment"]), Vector2.ZERO)
			return r.x + float(d.get("at", 0.0)) * (r.y - r.x)
		var out := {}
		for k in d.keys():
			out[k] = _resolve(d[k])
		return out
	if v is Array:
		var arr := []
		for e in v:
			arr.append(_resolve(e))
		return arr
	return v


func _resolve_positions() -> void:
	for key in ["sector", "checkpoints", "boost_pads", "rival", "opponents"]:
		if level.has(key):
			level[key] = _resolve(level[key])
	checkpoints = level.get("checkpoints", [])
	for p in level.get("boost_pads", []):
		pads.append({"s": float(p["s"]), "x": float(p["x"]), "len": 8.0, "w": 5.0, "used": false})


func _read_cmdline() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.substr(2).split("=", true, 1)
			test_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if test_args.has("set"):
		for pair in String(test_args["set"]).split(",", false):
			var kv2 := pair.split("=")
			var path := kv2[0].split(".")
			var d: Dictionary = level
			for i in path.size() - 1:
				d = d[path[i]]
			d[path[path.size() - 1]] = float(kv2[1])


func _parse_args() -> void:
	if not test_args.has("autotest"):
		return
	autotest = test_args["autotest"]
	clock.virtual_time = true
	var strat := autotest
	if strat == "restart":
		strat = "racing"
	bot = BotDriver.new(track, level, strat)
	bot.eager = test_args.has("eager")
	bot.stop_seconds = float(test_args.get("stop", "45"))
	bot.stop_at_s = float(test_args.get("stopat", "1500"))
	if test_args.has("realclock"):
		clock.virtual_time = false
	if test_args.has("shots"):
		for t in String(test_args["shots"]).split(",", false):
			shot_times.append(float(t))
		RenderingServer.render_loop_enabled = false
	settings.values["show_debug"] = test_args.has("debughud")
	if test_args.has("muted"):
		clock.set_muted(true)


func _make_particles() -> void:
	sparks = _particles(60, 0.35, Color(1.0, 0.75, 0.35), 0.06, 0.12)
	sparks.direction = Vector3(0, 0.6, 1)
	sparks.spread = 35.0
	sparks.initial_velocity_min = 8.0
	sparks.initial_velocity_max = 22.0
	player.add_child(sparks)
	burst = _particles(140, 1.0, Color(1.0, 0.55, 0.2), 0.25, 0.7)
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.direction = Vector3(0, 1, 0)
	burst.spread = 180.0
	burst.initial_velocity_min = 6.0
	burst.initial_velocity_max = 30.0
	add_child(burst)


func _particles(amount: int, life: float, col: Color, smin: float, smax: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.process_mode = Node.PROCESS_MODE_PAUSABLE
	p.emitting = false
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.gravity = Vector3(0, -12, 0)
	p.scale_amount_min = smin
	p.scale_amount_max = smax
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.material = m
	p.mesh = q
	return p


# ------------------------------------------------------------------ input

func _setup_input() -> void:
	_action("steer_left", [KEY_A, KEY_LEFT], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_action("steer_right", [KEY_D, KEY_RIGHT], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_action("throttle", [KEY_W, KEY_UP], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	_action("brake", [KEY_S, KEY_DOWN], [JOY_BUTTON_B], [[JOY_AXIS_TRIGGER_LEFT, 1.0]])
	_action("boost", [KEY_SPACE], [JOY_BUTTON_A], [])
	_action("restart", [KEY_R], [JOY_BUTTON_BACK], [])
	_action("pause", [KEY_ESCAPE], [JOY_BUTTON_START], [])
	_action("toggle_debug", [KEY_I], [], [])
	_action("toggle_hud", [KEY_H], [], [])
	_action("toggle_mute", [KEY_M], [], [])
	_action("toggle_fullscreen", [KEY_F], [], [])
	_action("toggle_perf", [KEY_P], [], [])
	_action("offset_down", [KEY_BRACKETLEFT], [], [])
	_action("offset_up", [KEY_BRACKETRIGHT], [], [])


func _action(name: String, keys: Array, buttons: Array, axes: Array) -> void:
	if InputMap.has_action(name):
		InputMap.erase_action(name)
	InputMap.add_action(name, 0.15)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(name, e)
	for b in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = b
		InputMap.action_add_event(name, jb)
	for ax in axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = ax[0]
		jm.axis_value = ax[1]
		InputMap.action_add_event(name, jm)


func _input(event: InputEvent) -> void:
	# M (music) and P (performance overlay) work everywhere: menus, pause, settings, countdown,
	# race and results. Handled here, before any screen sees the key.
	if event is InputEventKey and event.pressed and not event.echo:
		if event.is_action_pressed("toggle_mute"):
			clock.set_muted(not clock.muted)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("toggle_perf"):
			_on_setting_changed("perf_overlay", not bool(settings.get_v("perf_overlay")))
			get_viewport().set_input_as_handled()
			return
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.3):
		using_pad = true
	elif event is InputEventKey:
		using_pad = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		_on_setting_changed("fullscreen", not bool(settings.get_v("fullscreen")))
		return
	if state == State.MENU:
		return
	var skip_key: bool = (event is InputEventKey and event.pressed and not event.echo and (event.physical_keycode == KEY_ENTER or event.physical_keycode == KEY_KP_ENTER)) \
		or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y)
	if state == State.COUNTDOWN and not paused and skip_key:
		_skip_countdown()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") and state != State.FINISHED:
		if ui.is_submenu_open():
			return
		_set_paused(not paused)
	elif event.is_action_pressed("restart") and not paused:
		start_race(mode)
	elif event.is_action_pressed("toggle_hud") and not paused:
		ui.hud_hidden = not ui.hud_hidden
		ui.hud.queue_redraw()
	elif event.is_action_pressed("toggle_debug"):
		_on_setting_changed("show_debug", not bool(settings.get_v("show_debug")))
	elif event.is_action_pressed("offset_down"):
		_on_setting_changed("audio_offset_ms", int(settings.get_v("audio_offset_ms")) - 10)
		ui.toast("Audio offset %+d ms" % int(settings.get_v("audio_offset_ms")))
	elif event.is_action_pressed("offset_up"):
		_on_setting_changed("audio_offset_ms", int(settings.get_v("audio_offset_ms")) + 10)
		ui.toast("Audio offset %+d ms" % int(settings.get_v("audio_offset_ms")))


func _set_paused(p: bool) -> void:
	paused = p
	get_tree().paused = p
	clock.set_paused(p)
	sfx.set_engine_paused(p)
	if p:
		ui.show_pause()
	else:
		ui.hide_panels()
	_update_cursor()
	_update_power()


## The pointer is hidden while racing and shows again in every menu and on pause.
func _update_cursor() -> void:
	if autotest:
		return
	var racing := (state == State.COUNTDOWN or state == State.RACING) and not paused
	var want := Input.MOUSE_MODE_HIDDEN if racing else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != want:
		Input.mouse_mode = want


func _notification(what: int) -> void:
	# Switching to another app (Cmd+Tab, a notification, the Dock) pauses a race in progress.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not autotest and not paused \
			and (state == State.COUNTDOWN or state == State.RACING) and is_node_ready():
		_set_paused(true)
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = what == NOTIFICATION_APPLICATION_FOCUS_IN
		_update_power()


var _focused := true


## Spare the computer when nobody is playing: in the background the game draws 10 frames a
## second (the menus and the paused scene barely move), on the pause screen 30, and racing as
## many as the display and settings allow. Headless tests and benchmarks are left alone.
func _update_power() -> void:
	if autotest != "" or bench != "":
		return
	if not _focused:
		Engine.max_fps = 10
	elif paused:
		Engine.max_fps = 30
	else:
		Engine.max_fps = 0


func _on_window_resized() -> void:
	var m := DisplayServer.window_get_mode()
	var is_full := m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if _applied_fullscreen != null and is_full != bool(_applied_fullscreen):
		_applied_fullscreen = is_full
		settings.set_v("fullscreen", is_full)


func _read_player_input(dt: float) -> void:
	var raw := Input.get_axis("steer_left", "steer_right")
	if using_pad:
		steer_smooth = signf(raw) * pow(absf(raw), 1.25)
	else:
		var rate := 12.0 if absf(raw) > absf(steer_smooth) and signf(raw) == signf(steer_smooth) else 16.0
		steer_smooth = move_toward(steer_smooth, raw, rate * dt)
	player.steer_in = steer_smooth
	# Accelerate is on by default (Settings > Controls > Auto accelerate); braking overrides it.
	var brk := Input.get_action_strength("brake")
	player.brake_in = brk
	if bool(settings.get_v("auto_accelerate")):
		player.throttle_in = 0.0 if brk > 0.3 else 1.0
	else:
		player.throttle_in = Input.get_action_strength("throttle")
	if Input.is_action_just_pressed("boost"):
		player.try_boost()


# ------------------------------------------------------------------ settings

func _apply_settings() -> void:
	var v := settings.values
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(maxf(float(v["music_volume"]), 0.0001)))
	# Effects sit a little under the music (see Sfx.MIX_TRIM_DB), so the limiters rarely work.
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sfx"), linear_to_db(maxf(float(v["sfx_volume"]), 0.0001)) + Sfx.MIX_TRIM_DB)
	clock.ducking_enabled = bool(v["ducking"])
	clock.calibration = float(v["audio_offset_ms"]) / 1000.0
	cam.widen_enabled = bool(v["widen"])
	cam.reduced_motion = bool(v["reduced_motion"])
	vfx.reduced_motion = cam.reduced_motion
	cam.blur_enabled = bool(v.get("motion_blur", true))
	world.steady_lights = bool(v["steady_lights"])
	edge_field.steady_lights = bool(v["steady_lights"])
	edge_field.reduced_motion = bool(v["reduced_motion"])
	world.set_shadows(bool(v["shadows"]))
	world.scenery.set_detail(bool(v["scenery_detail"]))
	world.wisps_enabled = true
	world.set_volume(bool(v["wisps"]))
	if city_probe and city_probe.active != bool(v["reflections"]):
		city_probe.set_active(bool(v["reflections"]))
	if bench == "":
		get_viewport().scaling_3d_scale = clampf(float(v["render_scale"]), 0.5, 1.0)
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	if perf:
		perf.set_overlay(bool(v["perf_overlay"]))
	ui.apply_settings(v)
	# The window mode is only touched when the fullscreen setting itself changes (or at start).
	# It used to be re-applied on every setting change, so with the window maximised or put in
	# fullscreen from the title bar, pressing P or moving the resolution slider shrank it back.
	if not autotest and bool(v["fullscreen"]) != _applied_fullscreen:
		_applied_fullscreen = bool(v["fullscreen"])
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if _applied_fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		var now := DisplayServer.window_get_mode()
		var is_full := now == DisplayServer.WINDOW_MODE_FULLSCREEN or now == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		if is_full != _applied_fullscreen:
			DisplayServer.window_set_mode(want)


func _on_setting_changed(key: String, value: Variant) -> void:
	settings.set_v(key, value)
	_apply_settings()


func _on_ui_action(name: String) -> void:
	match name:
		"race":
			start_race("race")
		"trial":
			start_race("trial")
		"resume":
			_set_paused(false)
		"restart":
			start_race(mode)
		"menu":
			enter_menu()
		"quit":
			get_tree().quit()


# ------------------------------------------------------------------ flow

func enter_menu() -> void:
	if paused:
		_set_paused(false)
	state = State.MENU
	ghost.visible = false
	attract_s = 0.0
	for r in rivals:
		r.visible = false
	world.reset()
	world.preview_palette("breakdown")
	clock.reset()
	clock.set_muted(clock.muted)
	sfx.set_engine(false)
	_setup_menu_stage()
	ui.show_menu(settings.best_time("race"), settings.best_time("trial"))


# ------------------------------------------------------------------ menu stage
# The menu and hangar sit in the live world: the pod hovers on a straight with the sunset
# ahead, engines idling, while its own loop plays. The hangar moves the camera in close and
# lets you turn the pod (or a rival's hologram) around.

var menu_music: AudioStreamPlayer
## The menu scene: on the start straight, 30 m behind the line, with the start gate's hologram
## ahead on the right.
const MENU_S := -30.0
var menu_t := 0.0
var hangar_k := 0.0
var menu_holo: Node3D
var menu_holo_idx := -1


func _setup_menu_stage() -> void:
	if menu_music == null:
		menu_music = AudioStreamPlayer.new()
		menu_music.bus = "Music"
		var st := load("res://audio/menu_loop.ogg") as AudioStreamOggVorbis
		if st:
			st.loop = true
			menu_music.stream = st
		menu_music.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(menu_music)
	if menu_music.stream and not menu_music.playing and autotest == "":
		menu_music.play()
	player.visible = true
	player.reset_to(MENU_S, 0.0, 0.0)
	player.autopilot = true
	player.autopilot_speed = 0.0
	player.trails.clear()
	player.model.visible = true
	player.engine_fx.visible = true
	menu_t = 0.0
	hangar_k = 0.0
	if menu_holo:
		menu_holo.visible = false


func _stop_menu_stage() -> void:
	if menu_music:
		menu_music.stop()
	player.visual_root.rotation = Vector3.ZERO
	player.model.visible = true
	player.engine_fx.visible = true
	if menu_holo:
		menu_holo.visible = false
	cam.fov = cam.base_fov


func _menu_stage(dt: float) -> void:
	cam.calm()
	if player.frame == null:
		return
	menu_t += dt
	var in_hangar := ui.screen.visible and ui.screen.current == "hangar"
	hangar_k = move_toward(hangar_k, 1.0 if in_hangar else 0.0, dt * 1.6)
	var k := smoothstep(0.0, 1.0, hangar_k)
	# The pod: hovering and idling; in the hangar it turns with the player's input.
	var spin := ui.hangar_spin if in_hangar else lerp_angle(player.visual_root.rotation.y, 0.0, 1.0 - exp(-dt * 2.0))
	player.visual_root.rotation = Vector3(0.0, spin, 0.0)
	player.visual_root.position = Vector3(0.0, sin(menu_t * 1.7) * 0.06, 0.0)
	player.engine_fx.update(dt, 0.12, false)
	# Rival tab: the chosen opponent's hologram takes the pod's place.
	var show_rival := in_hangar and ui.screen._hangar_tab == 1
	if show_rival and menu_holo_idx != ui.hangar_rival:
		if menu_holo:
			menu_holo.queue_free()
		var lst: Array = level.get("opponents", {}).get("list", [])
		var c: Array = lst[ui.hangar_rival].get("color", [1, 1, 1]) if ui.hangar_rival < lst.size() else [1, 1, 1]
		menu_holo = CraftModel.hologram(Color(float(c[0]), float(c[1]), float(c[2])))
		add_child(menu_holo)
		menu_holo_idx = ui.hangar_rival
	if menu_holo:
		menu_holo.visible = show_rival
		if show_rival:
			menu_holo.global_transform = player.visual_root.global_transform
	player.model.visible = not show_rival
	player.engine_fx.visible = not show_rival
	# Camera: menu shot from behind and to the right of the pod, looking past it into the
	# sunset, with the pod in the right half of the screen; the hangar moves in close.
	var f := player.frame
	var fwd := f.fwd
	var up := f.up
	var right := f.right
	var sway := sin(menu_t * 0.21) * 0.22
	var a := lerpf(2.45 + sway, 2.2 + sin(menu_t * 0.15) * 0.08, k)
	# The hangar camera is fitted to the window: it stands far enough back that the pod's
	# turning circle (the farthest point of the model from its pivot, whichever way it is
	# turned) fits in the right part of the screen, centred at 30 % of the half-width right
	# of the middle, at any window shape.
	var fov := lerpf(52.0, 44.0, k)
	var vs := get_viewport().get_visible_rect().size
	var aspect := vs.x / maxf(vs.y, 1.0)
	var t := tan(deg_to_rad(fov) * 0.5)
	var r := _pod_radius() * 1.3    # margin for perspective (the near side looks bigger) and the exhaust glow
	var hw := r / (0.85 - 0.3)    # half the view's width at the pod
	var dist := lerpf(8.5, hw / (t * aspect), k)
	var height := lerpf(1.25, 1.05, k)
	var p := player.pos
	var cam_pos := p + (fwd * cos(a) + right * sin(a)) * dist + up * height
	var look := p + up * lerpf(0.9, 0.35, k)
	var basis := Basis.looking_at(look - cam_pos, up)
	look -= basis.x * lerpf(2.6, 0.3 * hw, k)
	cam.global_transform = Transform3D(Basis.looking_at(look - cam_pos, up), cam_pos)
	cam.fov = fov


var _pod_r := -1.0


## The farthest any part of the pod's model reaches from its turning axis, measured once
## from its meshes.
func _pod_radius() -> float:
	if _pod_r > 0.0:
		return _pod_r
	var inv := player.visual_root.global_transform.affine_inverse()
	var r := 1.0
	var stack: Array[Node] = [player.model]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var bb := mi.get_aabb()
		var xf := inv * mi.global_transform
		for c in 8:
			var q := xf * bb.get_endpoint(c)
			r = maxf(r, Vector2(q.x, q.z).length())
	_pod_r = r
	return r


func start_race(new_mode: String) -> void:
	if paused:
		_set_paused(false)
	_stop_menu_stage()
	mode = new_mode
	state = State.COUNTDOWN
	# Six beats: 3, 2 and 1 fall on every second beat and GO lands on a bar line.
	countdown = countdown_len()
	ui.countdown_total = countdown
	race_time = 0.0
	player_time = -1.0
	rival_time = -1.0
	finish_order.clear()
	respawn_t = -1.0
	clock.reset()
	clock.set_muted(clock.muted)
	world.reset()
	# Standing start: everyone waits on the grid behind the start gate (s = 0) and launches
	# on the green light. Two-wide rows 12 m apart; you start on the back row.
	var grid: Array = level.get("grid", [[-6.0, -3.0], [-6.0, 3.0], [-18.0, -3.0], [-18.0, 3.0]])
	var you: Array = grid[mini(rivals.size(), grid.size() - 1)] if mode == "race" else [-6.0, 0.0]
	player.visible = true
	player.reset_to(float(you[0]), float(you[1]), 0.0)
	player.autopilot = true
	player.autopilot_speed = 0.0
	player.autopilot_x = float(you[1])
	player.autopilot_gain = 1.5
	player.autopilot_lat = 0.05
	var order := rivals.duplicate()
	order.sort_custom(func(a, b): return float(a.rc.get("start_gap", 0.0)) > float(b.rc.get("start_gap", 0.0)))
	for i in order.size():
		var r: RivalCraft = order[i]
		var g: Array = grid[mini(i, grid.size() - 1)]
		r.visible = mode == "race"
		r.reset_to(float(g[0]), 0.0, float(g[1]))
		if mode == "trial":
			r.s = -10000.0
	ghost.start_recording()
	ghost.visible = false
	cam.snap(player)
	edge_field.reset()
	prev_s = -INF
	sector_in_t = -1.0
	last_sector = {}
	cp_next = 0
	cp_times.clear()
	for p in pads:
		p["used"] = false
	reveal_info = {}
	cue_log.clear()
	wrecks.clear()
	hard_hits = 0
	hit_log = []
	scrapes = 0
	bump_frames = 0
	landings = 0
	hard_landings = 0
	max_air = 0.0
	last_cue = ""
	min_speed = INF
	speed_sum = 0.0
	speed_n = 0
	steer_smooth = 0.0
	sparks.emitting = false
	vfx.clear()
	sfx.set_engine(true)
	ui.show_hud(mode)
	ui.show_countdown(countdown, rivals.size() + 1 if mode == "race" else 1)
	if not autotest:
		sfx.play("beep")
	# The music builds under the countdown: the song's opening from beat 2, quiet and filtered.
	clock.preroll(clock.beat_time(2.0))
	if bot:
		bot.stop_until = -1.0


## Enter during the countdown: straight to the green light.
func _skip_countdown() -> void:
	countdown = 0.0
	_go()


func _go() -> void:
	world.set_start_lights(0, 0.0, 0.0)
	state = State.RACING
	race_time = 0.0
	player.autopilot = false
	sfx.rev = 1.0
	player.grid_rev = 0.0
	ui.countdown = -1.0   # hides the countdown panel (there is no GO pop-up)
	clock.start()
	sfx.play("launch")


## The countdown lasts six beats of the song (3.13 s at 115 BPM).
func countdown_len() -> float:
	return 6.0 * clock.beat_len


func _physics_process(dt: float) -> void:
	_update_cursor()
	if paused:
		return
	if state == State.MENU:
		_menu_stage(dt)
		world.camera_pos = cam.global_position
		world.update(clock, dt)
		if city_probe.active:
			city_probe.follow(track, player.s)
		if test_args.has("menushot"):
			attract_s += dt
			if attract_s > float(test_args["menushot"]) and not shooting:
				shooting = true
				shot_times = [0.0]
				_take_shot()
		return
	if state == State.COUNTDOWN:
		var step := countdown_len() / 3.0
		var before := ceili(countdown / step)
		countdown -= dt
		var after := ceili(countdown / step)
		ui.show_countdown(maxf(countdown, 0.0), rivals.size() + 1 if mode == "race" else 1)
		var total := countdown_len()
		var k := clampf(1.0 - countdown / total, 0.0, 1.0)
		var beat_ph := fmod((total - countdown) / clock.beat_len, 1.0)
		# One more pair of start lights on each beep (every two beats); the last pair is the green light.
		world.set_start_lights(clampi(floori((total - countdown) / (2.0 * clock.beat_len)) + 1, 1, WorldFx.START_LAMPS - 1), exp(-beat_ph * 5.0))
		if after != before and after > 0:
			if not autotest:
				sfx.play("beep")
		clock.set_preroll_level(k)
		# On the grid: the pods hover in place while the engines wind up (W revs them harder).
		player.throttle_in = 1.0 if (not bot and Input.is_action_pressed("throttle")) else 0.0
		player.step(dt)
		# The engines wind up over the countdown: rising pitch with the acceleration strain, and the
		# nozzles glow brighter towards green.
		var wind := smoothstep(0.0, 1.0, k)
		sfx.rev = maxf(player.throttle_in, wind)
		player.grid_rev = maxf(player.throttle_in * 0.6, wind)
		if countdown <= 0.0:
			_go()
	else:
		race_time += dt
		if race_time < 0.8:
			world.set_start_lights(0, 0.0, race_time)
		# Off the line the engines hold their wound-up note while the pod catches up with it.
		if race_time < 2.5:
			sfx.rev = maxf(0.0, 1.0 - race_time / 1.6)
		clock.update(dt)
		if respawn_t >= 0.0:
			_update_respawn(dt)
		elif state == State.RACING:
			if autotest == "walltest" or autotest == "headon":
				_wall_test()
			elif bot:
				var near := _nearest_rival_ahead(60.0) if opponents_collide else null
				bot.rival_s = near.s if near else -1e9
				bot.rival_x = near.x if near else 0.0
				bot.drive(player, race_time)
			else:
				_read_player_input(dt)
		else:
			player.steer_in = 0.0
		_update_draft()
		if respawn_t < 0.0:
			player.step(dt)
		if mode == "race":
			for r in rivals:
				r.step(dt, player.s, player.x, player.speed, float(hc.get("half_length", 2.8)))
				if respawn_t < 0.0 and opponents_collide:
					_resolve_craft_contact(r)
				# Ghosts fade as they overlap you (fully gone inside ~4 m, solid again by ~14 m).
				r.set_fade(clampf((r.global_position.distance_to(player.pos) - 4.0) / 10.0, 0.0, 1.0))
		if respawn_t < 0.0:
			_check_pads()
			_check_sector()
			_check_checkpoints()
			_check_finish(dt)
			_track_air()
		if mode == "trial":
			ghost.playback(race_time)
			if state == State.RACING:
				ghost.record(race_time, player.global_transform, player.s)
		if state == State.RACING and respawn_t < 0.0:
			min_speed = minf(min_speed, player.speed)
			speed_sum += player.speed
			speed_n += 1
		prev_s = player.s
	cam.follow(player, dt)
	edge_field.update(dt)
	world.camera_pos = cam.global_position
	world.update(clock, dt)
	if city_probe.active and RenderingServer.render_loop_enabled:
		city_probe.follow(track, player.s)
	perf.context = {"t": race_time, "s": player.s, "section": section_at(player.s), "speed": player.speed}
	if bench != "":
		_bench_tick(dt)
	_update_sparks()
	vfx.update(dt, cam.global_position)
	sfx.update_engine(player.speed, player.throttle_in, player.boost_t > 0.0 or player.pad_t > 0.0, not player.grounded, dt,
		player.brake_in if state == State.RACING else 0.0, player.edge_clear.x, player.edge_clear.y)
	sfx.set_space(world.biome_mix)
	if state == State.RACING:
		sfx.update_flybys(player.s, player.x, player.speed)
	for r in rivals:
		sfx.update_rival(r, r.v, r._fade if r.visible and r.is_visible_in_tree() else 0.0, dt)
	_check_passes()
	_update_hud(dt)
	if not shot_times.is_empty() and not shooting and shot_idx < shot_times.size():
		var due: float = shot_times[shot_idx]
		if race_time >= due - 0.9 and state != State.COUNTDOWN and test_args.has("palseq"):
			# --palseq=base,reveal,...: sky palette (time of day) per shot, held still.
			var ps := String(test_args["palseq"]).split(",")
			var pn := ps[mini(shot_idx, ps.size() - 1)]
			world.pal_lock = true
			if world.pal_to != pn or world.pal_t < 1.0:
				world.preview_palette(pn)
		if race_time >= due - 0.5 and state != State.COUNTDOWN:
			_shot_cam(String(test_args.get("shotcam", "")).split(",")[mini(shot_idx, String(test_args.get("shotcam", "")).split(",").size() - 1)])
		if race_time >= due - float(test_args.get("shotwarm", "0.4")) and state != State.COUNTDOWN:
			RenderingServer.render_loop_enabled = true
		if race_time >= due and state != State.COUNTDOWN:
			shooting = true
			_take_shot()
	if test_args.has("boom") and state == State.RACING and respawn_t < 0.0 and absf(race_time - float(test_args["boom"])) < dt * 0.5:
		_on_wrecked("test")   # debug: --boom=<t> blows the craft up at race time t (for checking the explosion)
	if autotest != "":
		if test_args.has("trace") and state != State.COUNTDOWN and Engine.get_physics_frames() % int(test_args.get("tracen", "30")) == 0 and player.s > float(test_args.get("traces0", "-1e9")) and player.s < float(test_args.get("traces1", "1e9")):
			print("TRACE t=%.2f s=%.0f x=%+.2f h=%.2f v=%.1f st=%+.2f th=%.1f dr=%+.2f w=%+.2f air=%s hull=%.0f gap=%+.1f rx=%+.2f rv=%.1f tx=%+.2f wall=%s hd=%.2f slip=%.1f" % [race_time, player.s, player.x, player.h, player.speed, player.steer_in, player.throttle_in, player.drift, player.ang_vel, not player.grounded, player.hull, duel.s - player.s, duel.x, duel.v, bot.target_x(player.s) if bot else 0.0, player.wall_contact, player.heading.dot(player.frame.fwd), rad_to_deg(player.heading.signed_angle_to(player.vel, player.frame.up)) if player.speed > 5.0 else 0.0])
		_autotest_tick()


func _attract(dt: float) -> void:
	# Title screen: the opponents lap the course while the camera films the leader.
	var lead: RivalCraft = rivals[0]
	for r in rivals:
		r.step(dt, -10000.0, 0.0, 0.0, 2.8)
		if r.s > lead.s:
			lead = r
	if lead.s > track.finish_s:
		for i in rivals.size():
			rivals[i].reset_to(i * 45.0, 80.0)
	cam.film(lead, dt)
	clock.update(dt)


func _make_opponents() -> void:
	var base: Dictionary = level.get("rival", {})
	var opp: Dictionary = level.get("opponents", {})
	opponents_collide = bool(opp.get("collide", false))
	var list: Array = opp.get("list", [{}])
	for i in list.size():
		var cfg := base.duplicate(true)
		cfg.merge(list[i], true)
		cfg["ghost"] = not opponents_collide
		var r := RivalCraft.new()
		r.name = "Opponent_" + String(cfg.get("name", str(i)))
		add_child(r)
		r.setup(track, cfg, float(hc.get("hover", 1.0)))
		rivals.append(r)
		sfx.add_rival(r)
		if bool(cfg.get("duel", false)) or duel == null:
			duel = r


func _nearest_rival_ahead(within: float) -> RivalCraft:
	var best: RivalCraft = null
	for r in rivals:
		var gap := r.s - player.s
		if gap > 0.0 and gap < within and (best == null or gap < best.s - player.s):
			best = r
	return best


func _track_air() -> void:
	if not player.grounded:
		max_air = maxf(max_air, player.max_air_height)
	if _was_air and player.grounded:
		landings += 1
	_was_air = not player.grounded


func _update_draft() -> void:
	if mode != "race":
		player.drafting = false
		return
	var half_len := float(hc.get("half_length", 2.8))
	var rng := float(hc.get("draft_range", 60.0))
	var w := float(hc.get("draft_width", 2.5))
	player.drafting = false
	for r in rivals:
		var gap := r.s - player.s
		var dx := absf(r.x - player.x)
		if gap > half_len * 2.0 and gap < rng and dx < w and state == State.RACING:
			player.drafting = true
		r.drafting = -gap > half_len * 2.0 and -gap < rng and dx < w


## Craft-to-craft contact (only when opponents are solid): two circles per craft,
## impulses with spin for the player, speed and lateral shove for the opponent.
func _resolve_craft_contact(rival: RivalCraft) -> void:
	if not player.grounded or absf(player.s - rival.s) > 12.0:
		return
	var up := player.frame.up
	var r_fwd := (rival.global_transform.basis * Vector3.FORWARD).normalized()
	var rf := track.frame_at_s(rival.s)
	var rpos := rf.pos + rf.right * rival.x + rf.up * player.h
	var rad := 1.1
	var touched := false
	for a in [-1.7, 1.7]:
		for b in [-1.7, 1.7]:
			var ro: Vector3 = player.heading * a
			var pa: Vector3 = player.pos + ro
			var pb: Vector3 = rpos + r_fwd * b
			var d: Vector3 = pa - pb
			d -= up * d.dot(up)
			var l := d.length()
			if l >= rad * 2.0 or l < 0.001:
				continue
			var n := d / l
			# Side by side, contact pushes sideways: rubbing panels shouldn't act like a brake.
			if absf(player.s - rival.s) < 4.5:
				var lat := n.dot(rf.right)
				if absf(lat) > 0.2:
					n = rf.right * signf(lat)
			var pen := rad * 2.0 - l
			var lim := track.half_width - 1.15
			var share := 0.5
			var rival_push := -(n * pen * share).dot(rf.right)
			if absf(rival.x + rival_push) > lim:
				share = 1.0   # rival is against the wall: the player takes the whole separation
				rival_push = 0.0
			player.pos += n * pen * share
			player.x += (n * pen * share).dot(rf.right)
			rival.x += rival_push
			var vr := rf.fwd * rival.v + rf.right * rival.x_vel
			var vp := player.vel + (up * player.ang_vel).cross(ro)
			var vn := (vp - vr).dot(n)
			if vn >= 0.0:
				continue
			var rn := ro.cross(n).dot(up)
			var inv_i := 1.0 / ((pow(5.6, 2) + pow(2.1, 2)) / 12.0)
			var j := -(1.0 + 0.3) * vn / (1.0 + rn * rn * inv_i + 1.0)
			player.apply_impulse(ro, n * j)
			rival.v -= (n * j).dot(rf.fwd)
			rival.x_vel -= (n * j).dot(rf.right)
			player.impact(-vn, false)
			touched = true
	if touched:
		bump_frames += 1
		sfx.play("scrape")


func _check_pads() -> void:
	for pi in pads.size():
		var p: Dictionary = pads[pi]
		if p["used"]:
			if player.s > float(p["s"]) + 60.0 or player.s < float(p["s"]) - 60.0:
				p["used"] = false
			continue
		if not player.grounded:
			continue
		if absf(player.s - float(p["s"])) < float(p["len"]) * 0.5 and absf(player.x - float(p["x"])) < float(p["w"]) * 0.5 + 0.6:
			p["used"] = true
			player.hit_pad()
			sfx.play("pad")
			vfx.on_boost()
			world.on_pad(pi)


func _check_sector() -> void:
	var sec: Dictionary = level.get("sector", {})
	if sec.is_empty():
		return
	var s_in := float(sec["in"])
	var s_out := float(sec["out"])
	if prev_s < s_in and player.s >= s_in:
		sector_in_t = race_time
		sector_x_sum = 0.0
		sector_gap_in = duel.s - player.s
	if sector_in_t >= 0.0 and player.s < s_out and player.s > prev_s:
		sector_x_sum += player.x * (player.s - prev_s)
	if sector_in_t >= 0.0 and prev_s < s_out and player.s >= s_out:
		var t := race_time - sector_in_t
		var avg := sector_x_sum / (s_out - s_in)
		var label := "middle"
		if avg < -3.0:
			label = "inside"
		elif avg > 1.5:
			label = "outside"
		last_sector = {"time": t, "line": label, "avg_x": avg, "gap_in": sector_gap_in, "gap_out": duel.s - player.s}
		if not best_sector.has(label) or t < float(best_sector[label]):
			best_sector[label] = t
		sector_in_t = -1.0


func _check_checkpoints() -> void:
	if cp_next >= checkpoints.size():
		return
	if player.s >= float(checkpoints[cp_next]) and prev_s < float(checkpoints[cp_next]) + 1.0:
		cp_times.append(race_time)
		var best: Array = settings.best_splits(mode)
		var delta := NAN
		if best.size() > cp_next:
			delta = race_time - float(best[cp_next])
		ui.checkpoint(cp_next + 1, delta)
		cp_next += 1


func _check_finish(dt: float) -> void:
	var half_len := float(hc.get("half_length", 2.8))
	var fs := track.finish_s
	# After the line every craft slows at a steady rate and stops in its parking slot on the
	# run-out: two abreast in rows 12 m apart in finishing order, like the start grid.
	if state == State.FINISHED and player.autopilot:
		var d := park_s - player.s
		player.autopilot_speed = sqrt(2.0 * park_a * maxf(d, 0.0)) if d > 0.3 else 0.0
	if player_time < 0.0 and player.s + half_len >= fs and state == State.RACING:
		var over := player.s + half_len - fs
		player_time = race_time - clampf(over / maxf(player.speed, 1.0), 0.0, dt)
		var slot := park_slot(finish_order.size())
		finish_order.append("You")
		state = State.FINISHED
		player.autopilot = true
		player.autopilot_gain = 4.0
		player.autopilot_lat = 0.2
		park_s = slot.x
		park_a = clampf(player.speed * player.speed / (2.0 * maxf(park_s - player.s, 50.0)), 1.5, 14.0)
		player.autopilot_speed = player.speed
		player.autopilot_x = slot.y
		clock.start_fade()
		var record := false
		prev_best = settings.best_time(mode)
		if autotest == "":
			record = settings.submit(mode, player_time, cp_times)
			if record and mode == "trial":
				ghost.save_recording()
		last_record = record
		_show_results(record)
	if mode != "race":
		return
	for r in rivals:
		if r.finish_time >= 0.0 or r.s + half_len < fs:
			continue
		var over2 := r.s + half_len - fs
		r.finish_time = race_time - clampf(over2 / maxf(r.v, 1.0), 0.0, dt)
		r.finished = true
		var rslot := park_slot(finish_order.size())
		r.park(rslot.x, rslot.y)
		finish_order.append(r.rname)
		if r == duel:
			rival_time = r.finish_time
		if state == State.FINISHED:
			_show_results(last_record)


## Parking slot k (0 = first to finish): Vector2(s, x) on the run-out, rows of two 12 m apart,
## front row 150 m before the end of the run-out (the road itself carries on past it).
func park_slot(k: int) -> Vector2:
	var front: float = track.runout_end_s - 150.0
	return Vector2(front - 12.0 * floorf(k / 2.0), -3.0 if k % 2 == 0 else 3.0)


func _show_results(record: bool) -> void:
	var data := {
		"mode": mode, "won": finish_order.size() > 0 and finish_order[0] == "You",
		"time": player_time, "rival_time": rival_time, "best": settings.best_time(mode), "prev_best": prev_best,
		"field": _standings(),
		"record": record, "splits": cp_times, "best_splits": settings.best_splits(mode),
		"sector": last_sector, "wrecks": wrecks.size(), "max_air": max_air,
	}
	ui.show_results(data)


func _player_position() -> int:
	if mode != "race":
		return 1
	if player_time >= 0.0:
		return finish_order.find("You") + 1
	var pos := 1
	for r in rivals:
		if r.finish_time >= 0.0 or r.s > player.s:
			pos += 1
	return pos


## Time gap in seconds: to the racer just ahead (+), or, when leading, to the one behind (−).
func _gap_seconds() -> float:
	var ahead := INF
	var behind := INF
	for r in rivals:
		if r.finish_time >= 0.0:
			continue
		var g := r.s - player.s
		if g > 0.0:
			ahead = minf(ahead, g)
		else:
			behind = minf(behind, -g)
	var v := maxf(player.speed, 20.0)
	if ahead < INF:
		return ahead / v
	if behind < INF:
		return -behind / v
	return NAN


## Everyone in finishing order: finishers by time, then the rest by distance.
func _standings() -> Array:
	var out: Array = [{"name": "You", "time": player_time, "s": player.s, "color": GameUI.AMBER, "you": true}]
	for r in rivals:
		out.append({"name": r.rname, "time": r.finish_time, "s": r.s, "color": r.color, "you": false})
	out.sort_custom(func(a, b):
		var ta := float(a["time"]); var tb := float(b["time"])
		if ta >= 0.0 and tb >= 0.0: return ta < tb
		if ta >= 0.0 or tb >= 0.0: return ta >= 0.0
		return float(a["s"]) > float(b["s"]))
	return out


# ------------------------------------------------------------------ respawn

func _on_wrecked(reason: String) -> void:
	if respawn_t >= 0.0:
		return
	respawn_t = 0.0
	respawn_reason = reason
	wrecks.append({"reason": reason, "s": roundi(player.s), "t": snappedf(race_time, 0.01)})
	vfx.explode(player.pos, player.vel)
	player.visible = false
	sfx.play("crash")
	cam.shake(1.5)
	clock.trigger_duck()
	ui.toast("WRECKED" if reason != "fell" else "OFF THE TRACK", Color(1.0, 0.4, 0.35), 1.4)


func _update_respawn(dt: float) -> void:
	respawn_t += dt
	ui.set_fade(clampf((respawn_t - 0.6) / 0.4, 0.0, 1.0) if respawn_t < 1.2 else clampf(1.0 - (respawn_t - 1.2) / 0.4, 0.0, 1.0))
	if respawn_t >= 1.2 and not player.visible:
		player.respawn(_respawn_point())
		player.visible = true
		cam.snap(player)
		edge_field.reset()
	if respawn_t >= 1.6:
		respawn_t = -1.0
		ui.set_fade(0.0)


func _respawn_point() -> float:
	var at := player.last_safe_s - 15.0
	# Never drop the player just before a jump with too little speed to clear it.
	for g in track.features_of("gap"):
		if at > float(g["s0"]) - 260.0 and at < float(g["s1"]):
			at = float(g["s1"]) + 40.0
	for f in track.features:
		if (f["type"] == "loop" or f["type"] == "twist") and at > float(f["s0"]) - 20.0 and at < float(f["s1"]):
			at = float(f["s1"]) + 30.0
	return clampf(at, 0.0, track.finish_s - 50.0)


# ------------------------------------------------------------------ feedback

func _on_cue(event: String, b: int) -> void:
	if state == State.MENU:
		return
	last_cue = "%s @ beat %d" % [event, b]
	cue_log.append({"event": event, "beat": b, "song_t": snappedf(clock.time, 0.001), "race_t": snappedf(race_time, 0.001),
		"player_s": roundi(player.s), "rival_s": roundi(duel.s)})
	var role: String = role_for_event.get(event, "")
	if role != "":
		world.on_cue(role, float(b), clock.beat_len)
	if role == "reveal" or role == "reveal2":
		reveal_info[role] = {"beat_f": snappedf(clock.beat_f, 0.001), "race_t": snappedf(race_time, 0.001), "player_s": roundi(player.s)}


var hit_log: Array = []
var _rel_s := {}


## An opponent going past close by (either way) gets a whoosh on its side.
func _check_passes() -> void:
	if state != State.RACING or mode != "race":
		_rel_s.clear()
		return
	for r in rivals:
		var ds: float = r.s - player.s
		var prev: float = _rel_s.get(r, ds)
		_rel_s[r] = ds
		if signf(prev) != signf(ds) and absf(r.x - player.x) < 7.0 and absf(player.speed - r.v) > 1.5:
			sfx.play_side("pass", r.x - player.x)

func _on_hard_hit(v_into: float) -> void:
	hard_hits += 1
	hit_log.append([roundi(player.s), roundi(v_into)])
	clock.trigger_duck()
	cam.shake(1.0)
	sfx.play("hit")
	vfx.on_hit(v_into)
	if autotest == "":
		ui.toast("HARD HIT  −12%", Color(1.0, 0.45, 0.4), 1.0)


func _on_scrape(_v: float) -> void:
	if not _was_on_wall:
		scrapes += 1
		if test_args.has("trace"):
			print("SCRAPE s=%.0f x=%+.2f v=%.1f into=%.1f air=%s" % [player.s, player.x, player.speed, _v, not player.grounded])
	sfx.play_side("scrape", player.contact_side if player.contact_side != 0.0 else 1.0)


func _on_landed(impact: float, hard: bool) -> void:
	vfx.on_landing(impact, hard)
	if hard:
		hard_landings += 1
		cam.shake(0.8)
		sfx.play("land_hard")
		clock.trigger_duck()
	elif impact > 3.0:
		cam.shake(0.25)
		sfx.play("land")


func _on_charge(_amount: float, reason: String) -> void:
	if reason == "clean":
		sfx.play("charge")
		ui.flash_energy()
		vfx.on_pickup(CraftVfx.CYAN)
	elif reason != "":
		vfx.on_pickup(CraftVfx.AMBER)


func _update_sparks() -> void:
	_was_on_wall = player.wall_contact
	sparks.emitting = false   # wall sparks now come from CraftVfx


func _update_hud(dt: float) -> void:
	var d := {
		"position": _player_position(), "field": rivals.size() + 1 if mode == "race" else 1,
		"time": player_time if player_time >= 0.0 else (race_time if state != State.COUNTDOWN else 0.0),
		"speed": player.forward_speed, "charges": player.charges, "boost": player.boost_t > 0.0 or player.pad_t > 0.0,
		"drafting": player.drafting, "hull": player.hull, "air": not player.grounded, "jump_ready": player.jump_cd <= 0.0 and player.grounded,
		"wrong_way": player.is_wrong_way() and state == State.RACING and respawn_t < 0.0,
		"player_s": player.s, "ghost_s": ghost.current_s if mode == "trial" else -INF,
		"rivals": rivals.map(func(r): return {"s": r.s, "pos": r.global_position, "color": r.color}) if mode == "race" else [],
		"player_pos": player.pos, "ghost_pos": ghost.global_position,
		"best": settings.best_time(mode), "mode": mode,
		"gap": _gap_seconds() if mode == "race" and player_time < 0.0 else NAN,
		"ghost_gap": (ghost.current_s - player.s) / maxf(player.speed, 20.0) if mode == "trial" and ghost.current_s > -1e9 and state == State.RACING else NAN,
		"beat_phase": clock.phase() if clock.beat_f >= 0.0 else 0.0, "pad": using_pad, "finished": player_time >= 0.0,
	}
	ui.update_hud(d, dt)
	if bool(settings.get_v("show_debug")):
		var ref_s := maxf(0.0, clock.time - clock.first_downbeat) * ref_speed
		var lines: Array[String] = []
		lines.append("song   %7.2f s   bar.beat %s   phase %.2f" % [clock.time, clock.bar_beat_text(), clock.phase()])
		lines.append("dist   %7.0f m   ref %6.0f m   Δ %+5.0f m" % [player.s, ref_s, player.s - ref_s])
		lines.append("speed  %5.1f m/s  lat %+5.1f m  hover %.2f m  a_lat %5.1f" % [player.speed, player.x, player.h, absf(player.lateral_accel())])
		lines.append("drift  %+.2f  spin %+.2f rad/s  air %s  hull %.0f" % [player.drift, player.ang_vel, not player.grounded, player.hull])
		lines.append("clean  %4.1f s   charges %.3f   boost %.2f s" % [player.clean_time, player.charges, player.boost_t])
		if mode == "race":
			for r in rivals:
				lines.append("%-6s gap %+6.1f m   %5.1f m/s   x %+4.1f" % [r.rname.substr(0, 6).to_lower(), r.s - player.s, r.v, r.x])
		lines.append("cue    %s" % last_cue)
		if not last_sector.is_empty():
			lines.append("bend   last %.2f s (%s)" % [last_sector["time"], last_sector["line"]])
		for k in best_sector.keys():
			lines.append("       best %-16s %.2f s" % [k, best_sector[k]])
		lines.append("hits   hard %d  scrapes %d  wrecks %d  fps %d" % [hard_hits, scrapes, wrecks.size(), Engine.get_frames_per_second()])
		ui.set_debug("\n".join(lines))


# ------------------------------------------------------------------ headless playtests

## Debug camera for effect screenshots (--shotcam=rival|side|rear|chase,... one per shot;
## add "+boost" to force a boost, e.g. rear+boost).
func _shot_cam(mode: String) -> void:
	if mode.contains("+boost"):
		player.boost_t = maxf(player.boost_t, 0.3)
		mode = mode.replace("+boost", "")
	var f := player.frame
	var hd := player.heading
	if (mode.begins_with("moss") or mode.begins_with("shrub")) and not world.moss_spots.is_empty():
		# Look at the basalt outcrop nearest the pod, from the road side.
		var best: Vector3 = world.moss_spots[0]
		for p in world.moss_spots:
			if p.distance_to(player.pos) < best.distance_to(player.pos):
				best = p
		var from := best.lerp(player.pos, 0.5) + Vector3.UP * 6.0
		from = best + (from - best).normalized() * 28.0
		cam.global_transform = Transform3D(Basis.looking_at(best - from, Vector3.UP), from)
		cam.fov = 50.0
		return
	match mode:
		"rival":
			var best: RivalCraft = null
			for r in rivals:
				if best == null or absf(r.s - player.s) < absf(best.s - player.s):
					best = r
			if best:
				var b := best.global_transform.basis
				cam.global_position = best.global_position + b.z * 7.5 + b.y * 2.2 - b.x * 2.0
				cam.look_at(best.global_position + b.z * 1.0, b.y)
		"side":
			cam.global_position = player.pos + f.right * 4.5 + f.up * 1.2 - hd * 3.5
			cam.look_at(player.pos + hd * 1.5, f.up)
		"glassR", "glassL":
			# Across the city at the towers beside the road, for the glass prototypes.
			var side := 1.0 if mode == "glassR" else -1.0
			cam.global_position = player.pos + f.up * 4.0
			cam.look_at(player.pos + hd * 110.0 + f.right * side * 80.0 + Vector3.UP * 38.0, Vector3.UP)
			cam.fov = 62.0
		"glassup":
			cam.global_position = player.pos + f.up * 3.0
			cam.look_at(player.pos + hd * 140.0 + Vector3.UP * 85.0, Vector3.UP)
			cam.fov = 66.0
		"rear":
			cam.global_position = player.pos - hd * 9.0 + f.up * 1.6
			cam.look_at(player.pos - hd * 1.0 + f.up * 0.6, f.up)
		"edge":
			# Close on the next beat light on the right deck shoulder, from just outside the deck.
			var tr := player.track
			var ls := tr.begin_s + 20.0 + ceilf((player.s + 30.0 - tr.begin_s - 20.0) / 43.04) * 43.04
			var lf := tr.frame_at_s(ls)
			var lamp := lf.pos + lf.right * (tr.half_width + 1.05)
			cam.global_position = lamp + lf.right * 4.5 + lf.up * 0.6 + lf.fwd * 5.0
			cam.look_at(lamp + lf.up * 0.2, lf.up)
			cam.fov = 55.0


func _take_shot() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var dir: String = test_args.get("shotdir", "user://")
	img.save_png("%s/shot_%02d_t%05.1f.png" % [dir, shot_idx, race_time])
	print("SHOT %d at %.2f s, s=%.0f" % [shot_idx, race_time, player.s])
	shot_idx += 1
	shooting = false
	RenderingServer.render_loop_enabled = false
	if shot_idx >= shot_times.size():
		get_tree().quit()


## Groups track positions into [from, to] spans (for the bot's brake and lift report).
func _spans(pts: Array) -> Array:
	var out: Array = []
	for p in pts:
		if out.is_empty() or int(p) - int(out[out.size() - 1][1]) > 40:
			out.append([int(p), int(p)])
		else:
			out[out.size() - 1][1] = int(p)
	return out


## -- --uishots=<dir> (with --autotest=racing): screenshots of every screen and the HUD.
func _ui_shots() -> void:
	var dir: String = test_args["uishots"]
	clock.virtual_time = true
	var shoot := func(name: String) -> void:
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/ui_%s.png" % [dir, name])
		print("UISHOT " + name)
		RenderingServer.render_loop_enabled = false
	enter_menu()
	await get_tree().create_timer(0.8).timeout
	await shoot.call("01_menu")
	ui.open("briefing")
	await shoot.call("02_briefing")
	ui.screen._brief_tab = 1
	await shoot.call("03_briefing_trial")
	ui.screen._brief_tab = 0
	ui.open("hangar")
	await get_tree().create_timer(1.5).timeout
	ui.hangar_spin = 0.9
	await get_tree().create_timer(0.1).timeout
	await shoot.call("04_hangar")
	ui.screen._hangar_tab = 1
	ui.hangar_rival = 2
	ui.hangar_spin = -0.6
	await get_tree().create_timer(0.3).timeout
	await shoot.call("05_hangar_rivals")
	ui.open("settings", "menu")
	for t in 4:
		ui.screen._settings_tab = t
		ui.screen._build_items()
		# Focus the last row: the longest list shows whether anything runs into the footer.
		ui.screen.focus = ui.screen.items.size() - 2
		await shoot.call("08_settings_%d" % t)
	ui.open("controls", "menu")
	await shoot.call("09_controls")
	ui.open("guide", "briefing")
	await shoot.call("09_guide")
	ui.open("credits")
	await shoot.call("10_credits")
	ui.open("licences")
	await shoot.call("10_licences")
	start_race("race")
	await get_tree().create_timer(1.6, true, false, true).timeout
	await shoot.call("11_countdown")
	var hud_times := String(test_args.get("hudat", "92")).split(",", false)
	for i in hud_times.size():
		while race_time < float(hud_times[i]):
			await get_tree().physics_frame
		if i % 2 == 1:
			player.boost_t = maxf(player.boost_t, 0.6)
		# The last HUD shot shows the performance overlay too.
		perf.set_overlay(i == hud_times.size() - 1)
		await shoot.call("12_hud_%d" % i)
	perf.set_overlay(false)
	while race_time < float(hud_times[hud_times.size() - 1]) + 4.0:
		await get_tree().physics_frame
	_set_paused(true)
	await shoot.call("13_pause")
	_set_paused(false)
	while player_time < 0.0:
		await get_tree().physics_frame
	await get_tree().create_timer(1.5, true, false, true).timeout
	await shoot.call("14_results")
	get_tree().quit()


func _ui_test() -> void:
	clock.virtual_time = true
	enter_menu()
	var steps := [["race", 4.0], ["pause", 0.5], ["settings", 0.3], ["back", 0.3], ["controls", 0.3], ["back", 0.3],
		["resume", 1.0], ["restart", 4.5], ["pause", 0.3], ["menu", 1.0], ["trial", 4.5], ["menu", 0.5],
		["key_enter", 0.3], ["key_down", 0.1], ["key_enter", 0.3], ["key_esc", 0.3], ["key_enter", 0.3], ["key_enter", 0.5], ["key_enter", 0.5],
		["key_esc", 0.3], ["key_down", 0.1], ["key_enter", 0.3], ["key_menu_esc", 0.5]]
	for st in steps:
		var a: String = st[0]
		match a:
			"pause":
				_set_paused(true)
			"settings", "controls":
				ui.action.emit(a)
			"back":
				ui._back()
			"key_enter", "key_down", "key_esc", "key_menu_esc":
				var k := {"key_enter": KEY_ENTER, "key_down": KEY_DOWN, "key_esc": KEY_ESCAPE, "key_menu_esc": KEY_ESCAPE}[a] as Key
				var ev := InputEventKey.new()
				ev.keycode = k
				ev.physical_keycode = k
				ev.pressed = true
				Input.parse_input_event(ev)
				var up := ev.duplicate()
				up.pressed = false
				Input.parse_input_event(up)
			_:
				_on_ui_action(a)
		await get_tree().create_timer(st[1], true, false, true).timeout
		print("UITEST %s -> state=%d paused=%s panels=%s hud=%s race_t=%.2f s=%.0f" % [a, state, paused,
			str(ui.panels.keys().filter(func(k): return (ui.panels[k] as Control).visible)), ui.hud.visible, race_time, player.s])
	get_tree().quit()


var _wt_log: Array = []

func _wall_test() -> void:
	# Drive backwards into the left barrier at 40 m/s, 30 degrees off the wall, no input.
	var f := track.frame_at_s(600.0)
	if race_time < 1.0:
		return
	if _wt_log.is_empty():
		var back := -f.fwd
		var into := back.rotated(f.up, deg_to_rad(-30.0 if test_args["autotest"] == "walltest" else -85.0))
		player.pos = f.pos + f.up * 1.0
		player.x = 0.0
		player.heading = into
		player.vel = into * 40.0
		player.ang_vel = 0.0
		_wt_log.append({"t": 0.0})
	player.steer_in = 0.0; player.throttle_in = 0.0; player.brake_l_in = 0.0; player.brake_r_in = 0.0
	if Engine.get_physics_frames() % 12 == 0:
		_wt_log.append({"t": snappedf(race_time, 0.01), "facing_fwd": snappedf(player.heading.dot(player.frame.fwd), 0.02),
			"spin": snappedf(player.ang_vel, 0.01), "speed": snappedf(player.speed, 0.1), "x": snappedf(player.x, 0.01), "hull": roundi(player.hull)})
	if race_time > 3.6:
		print("WALLTEST " + JSON.stringify(_wt_log))
		get_tree().quit()


func section_at(at_s: float) -> String:
	var name := ""
	for e in section_starts:
		if float(e[0]) <= at_s:
			name = e[1]
		else:
			break
	return name


# ------------------------------------------------------------------ benchmark

## -- --benchmark=full|trial [--bench-out=/abs/dir] [--bench-label=name] [--res=1920x1080]
##    [--layers=-clouds,-volume,-wisps,-towers,-fins,-ridges,-lamps,-markers,-landmarks,-signs,-scenery,
##              -shadows,-trails,-glow,-speedlines,-vfx,-fog,-msaa,-hud,-skycache,-tonemap]
##    [--vsync] [--fullscreen]
func _parse_bench() -> void:
	if not test_args.has("benchmark"):
		return
	bench = String(test_args["benchmark"])
	autotest = "bench"
	bot = BotDriver.new(track, level, "racing")
	clock.virtual_time = false
	settings.values["perf_overlay"] = true
	perf.set_overlay(true)
	if test_args.has("res"):
		var parts := String(test_args["res"]).split("x")
		bench_target = Vector2i(int(parts[0]), int(parts[1]))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if test_args.has("vsync") else DisplayServer.VSYNC_DISABLED)
	if test_args.has("fullscreen"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(bench_target)
	get_viewport().scaling_3d_scale = 1.0
	# Benchmarks always start from the default graphics settings, whatever the player saved.
	for k in ["shadows", "scenery_detail", "wisps", "reflections"]:
		settings.values[k] = true
	city_probe.set_active(true)
	world.set_shadows(true)
	world.scenery.set_detail(true)
	world.wisps_enabled = true
	world.set_volume(true)
	for raw in String(test_args.get("layers", "")).split(",", false):
		var off := raw.begins_with("-")
		var name := raw.trim_prefix("-").trim_prefix("+")
		_set_layer(name, not off)
	start_race("race")


func _set_layer(name: String, on: bool) -> void:
	match name:
		"clouds":
			world.cloud_plane.visible = on
			world.cloud_volume.visible = on and world.volume_enabled
		"volume":
			world.set_volume(on)
		"wisps":
			for w in world.wisp_nodes:
				w.visible = on
		"shadows":
			world.set_shadows(on)
		"trails":
			player.trails.visible = on
			for r in rivals:
				r.trails.visible = on
		"glow":
			world.env.glow_enabled = on
		"speedlines":
			cam.speed_lines.visible = on
		"vfx":
			vfx.enabled = on
			vfx.visible = on
			player.engine_fx.visible = on
			for r in rivals:
				r.engine_fx.visible = on
		"fog":
			world.env.fog_enabled = on
		"msaa":
			get_viewport().msaa_3d = Viewport.MSAA_2X if on else Viewport.MSAA_DISABLED
		"hud":
			ui.visible = on
		"skycache":
			# Off = old behaviour: sky material rewritten every frame, full-size lighting map.
			world.sky_cache = on
			world.sky.radiance_size = Sky.RADIANCE_SIZE_64 if on else Sky.RADIANCE_SIZE_256
			world.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL if on else Sky.PROCESS_MODE_AUTOMATIC
		"tonemap":
			world.env.tonemap_mode = Environment.TONE_MAPPER_AGX if on else Environment.TONE_MAPPER_LINEAR
		"scenery":
			for l in world.scenery.layers.keys():
				world.scenery.set_layer_visible(l, on)
		_:
			world.scenery.set_layer_visible(name, on)


func _bench_tick(dt: float) -> void:
	bench_t += dt
	# Make the 3D render exactly the target resolution, whatever the window turned out to be.
	if not bench_sized and bench_t > 0.3:
		bench_sized = true
		var vs := get_viewport().get_visible_rect().size
		if vs.y > bench_target.y + 1:
			get_viewport().scaling_3d_scale = float(bench_target.y) / vs.y
	if state == State.RACING and not perf.recording:
		if bench == "trial" and not bench_teleported:
			bench_teleported = true
			var trial: Dictionary = level.get("benchmark_trial", {})
			var s0 := float(_resolve(trial.get("from", {"segment": "chicane_f1", "at": 0.0})))
			bench_end_s = float(_resolve(trial.get("to", {"segment": "right_g", "at": 1.0})))
			player.respawn(s0 - 150.0)
			player.vel = player.heading * 86.0
			for i in rivals.size():
				rivals[i].reset_to(s0 - 110.0 + i * 25.0, 86.0)
			world.preview_palette("reveal")
			cam.snap(player)
			edge_field.reset()
		perf.warmup = 2.0
		perf.start_recording({"benchmark": bench, "layers": test_args.get("layers", ""), "target": [bench_target.x, bench_target.y]})
	var done := false
	if perf.recording:
		if bench == "trial" and player.s >= bench_end_s:
			done = true
		if bench == "full" and player_time >= 0.0:
			done = true
		if race_time > 400.0:
			done = true
	if done:
		var out: String = test_args.get("bench-out", "user://benchmarks")
		var label: String = test_args.get("bench-label", "%s_%s" % [bench, RenderingServer.get_current_rendering_method()])
		var summary := perf.stop_recording(out, label)
		summary["scenery"] = world.scenery.stats()
		summary["race"] = {"player_time": player_time, "rival_time": rival_time, "wrecks": wrecks.size(),
			"opponents": rivals.map(func(r): return [r.rname, snappedf(r.finish_time, 0.01)])}
		print("BENCH " + JSON.stringify(summary))
		get_tree().quit()


func _autotest_tick() -> void:
	if not shot_times.is_empty() or bench != "" or test_args.has("uishots"):
		return
	if autotest == "walltest" or autotest == "headon":
		return
	if autotest == "restart" and not restart_done and race_time > 50.4 and state != State.COUNTDOWN:
		restart_done = true
		var before := {"revealed": world.revealed, "fired": clock.fired.size()}
		start_race(mode)
		restart_checks = {"before": before, "after_reset": {"revealed": world.revealed, "fired": clock.fired.size(),
			"charges": player.charges, "duck": clock.duck, "playing": clock.playing, "player_s": roundi(player.s),
			"rival_s": roundi(duel.s), "race_time": race_time, "hull": player.hull}}
		return
	var all_in := rivals.all(func(r): return r.finish_time >= 0.0)
	var done := player_time >= 0.0 and (all_in or race_time > player_time + 40.0 or mode == "trial")
	# --parkcheck: after the last finisher, wait for everyone to stop and report the parking grid.
	if done and test_args.has("parkcheck"):
		var last := player_time
		for r in rivals:
			last = maxf(last, r.finish_time)
		done = race_time > last + 22.0
	if done or race_time > 400.0:
		var report := {
			"strategy": autotest, "mode": mode,
			"player_time": snappedf(player_time, 0.001), "rival_time": snappedf(rival_time, 0.001), "order": finish_order,
			"opponents": rivals.map(func(r): return [r.rname, snappedf(r.finish_time, 0.001)]),
			"finish_s": roundi(track.finish_s),
			"bot_brake_s": snappedf(bot.brake_time, 0.01) if bot else 0.0, "bot_lift_s": snappedf(bot.lift_time, 0.01) if bot else 0.0,
			"brake_at": _spans(bot.brake_spots) if bot else [], "lift_at": _spans(bot.lift_spots) if bot else [],
			"sector": last_sector, "hard_hits": hard_hits, "scrapes": scrapes, "bump_frames": bump_frames,
			"wrecks": wrecks, "landings": landings, "hard_landings": hard_landings, "max_air": snappedf(max_air, 0.1),
			"reveal": reveal_info, "cues": cue_log, "checkpoints": cp_times.map(func(t): return snappedf(t, 0.01)),
			"min_speed": snappedf(min_speed, 0.1), "avg_speed": snappedf(speed_sum / maxf(speed_n, 1), 0.1),
			"restart": restart_checks, "hit_log": hit_log,
		}
		if test_args.has("parkcheck"):
			var parked := [["You", roundi(player.s), snappedf(player.x, 0.1), snappedf(player.vel.length(), 0.1)]]
			for r in rivals:
				parked.append([r.rname, roundi(r.s), snappedf(r.x, 0.1), snappedf(r.v, 0.1)])
			report["parked"] = parked
		print("REPORT " + JSON.stringify(report))
		get_tree().quit()


## -- --envcheck[=gap]: list every scenery piece within `gap` m (default 25) of the road edge.
func _env_check() -> void:
	var gap := float(test_args.get("envcheck", "25")) if String(test_args.get("envcheck", "")).is_valid_float() else 25.0
	if test_args.has("envnear"):
		# Debug: every scenery box within 500 m of the road point at s = envnear.
		var f := track.frame_at_s(float(test_args["envnear"]))
		var near: Array = []
		for g in world.scenery.groups:
			if g["layer"] in ["lamps", "signs"]:
				continue
			var bx: Array = []
			if g.has("xforms"):
				for xf in g["xforms"]:
					bx.append(SceneryManager.mesh_box(g["mesh"], xf))
			elif g["node"] is MeshInstance3D:
				bx.append(SceneryManager.mesh_box((g["node"] as MeshInstance3D).mesh, (g["node"] as Node3D).global_transform))
			for bb in bx:
				var b: Transform3D = bb
				if true:
					var d := Vector2(b.origin.x - f.pos.x, b.origin.z - f.pos.z).length()
					if d < 500.0 and g["band"] != "horizon" and g["band"] != "far":
						near.append({"layer": g["layer"], "band": g["band"], "d": roundi(d), "size": b.basis.get_scale().round(), "y": roundi(b.origin.y - f.pos.y), "side": signf((b.origin - f.pos).dot(f.right))})
		near.sort_custom(func(a, c): return a["d"] < c["d"])
		print("ENVNEAR " + JSON.stringify(near.slice(0, 40)))
		get_tree().quit()
		return
	var hits: Array = world.scenery.audit(track.half_width, gap, test_args.has("trackside"))
	var by_layer := {}
	for h in hits:
		by_layer[h["layer"]] = int(by_layer.get(h["layer"], 0)) + 1
	hits.sort_custom(func(a, b): return float(a["gap"]) < float(b["gap"]))
	var total := 0
	for g in world.scenery.groups:
		if not (g["layer"] in ["lamps", "signs"]):
			total += int(g["count"])
	# City heights: every building top at least HEIGHT_FLOOR above the road beside it.
	var low := 0
	var tops := []
	var seen := {}
	for g in world.scenery.groups:
		if g["layer"] != "towers" or not g.has("xforms"):
			continue
		for xf in g["xforms"]:
			var o: Vector3 = (xf as Transform3D).origin
			var id := "%d,%d" % [roundi(o.x), roundi(o.z)]
			# The lowest of a piece's detail levels counts (simplified shapes can be a little lower).
			var top: float = o.y + (g["mesh"] as Mesh).get_aabb().end.y * (xf as Transform3D).basis.y.length()
			seen[id] = minf(float(seen.get(id, INF)), top - world._nearest_track_point(o).y)
	for above in seen.values():
		tops.append(above)
		if above < world.HEIGHT_FLOOR - 0.5:
			low += 1
	tops.sort()
	var heights := {"buildings": tops.size(), "below_floor": low, "min": snappedf(tops[0], 0.1) if tops.size() else 0.0,
			"median": snappedf(tops[tops.size() / 2], 0.1) if tops.size() else 0.0, "max": snappedf(tops[-1], 0.1) if tops.size() else 0.0}
	print("ENVCHECK " + JSON.stringify({"heights": heights, "moss_fins_near": world.moss_spots.size(), "shrubs": 0, "min_gap": gap, "checked": total, "too_close": hits.size(), "by_layer": by_layer, "worst": hits.slice(0, 25)}))
	get_tree().quit()
