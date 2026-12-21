class_name RivalCraft
extends Node3D
## An opponent. Follows the computed racing line at a pace set by its skill
## (grip, top speed, acceleration, braking, line precision).
## No catch-up, no teleport: it can be beaten and it can beat you.
## Ghost opponents pass through the player and each other and are drawn see-through.

var track: Track
var rc: Dictionary = {}
var line: Array = []      # optional authored [s, x] keys (legacy)
var speeds: Array = []    # optional authored [s, v] keys (legacy)
var _ps := PackedFloat32Array()   # precomputed profile: s
var _px := PackedFloat32Array()   # lateral line
var _pv := PackedFloat32Array()   # target speed
const PROFILE_STEP := 10.0
var s := 0.0
var x := 0.0
var v := 0.0
var x_vel := 0.0
var drafting := false
var finished := false
var hover := 1.0
var avoid_x := 0.0
var _roll := 0.0
var visual: Node3D
var trails: CraftTrails
var engine_fx: EngineFx
var rname := "Rival"
var color := Color(0.35, 0.6, 1.0)
var ghost := false
var finish_time := -1.0
var park_s := 0.0
var park_x := 0.0
var park_a := 4.0
var tag: Label3D
var _wobble_phase := 0.0
var _fade := 1.0


func setup(t: Track, rival_cfg: Dictionary, hover_height: float) -> void:
	track = t
	rc = rival_cfg
	line = rival_cfg.get("line", [])
	speeds = rival_cfg.get("speed", [])
	hover = hover_height
	rname = String(rival_cfg.get("name", "Rival"))
	ghost = bool(rival_cfg.get("ghost", false))
	var c: Array = rival_cfg.get("color", [0.35, 0.6, 1.0])
	color = Color(float(c[0]), float(c[1]), float(c[2]))
	var b: Array = rival_cfg.get("body", [color.r * 0.25, color.g * 0.25, color.b * 0.25])
	_wobble_phase = float(rival_cfg.get("wobble_phase", 0.0))
	_build_profile()
	if ghost:
		# Same pod as the player, projected as a hologram in the opponent's colour.
		visual = CraftModel.hologram(color)
		CraftModel.set_hologram_param(visual, "phase", _wobble_phase * 3.0 + float(rname.length()))
	else:
		visual = CraftModel.instance()
	add_child(visual)
	engine_fx = EngineFx.new()
	add_child(engine_fx)
	var hot := color.lerp(Color.WHITE, 0.55)
	engine_fx.setup(hot, color, color, false, 0.85)
	engine_fx.base_len = 0.8
	engine_fx.boost_len = 1.2
	trails = CraftTrails.new()
	add_child(trails)
	trails.setup(self, {"hot": hot, "mid": color, "cool": color * 0.6, "holo": 1.0 if ghost else 0.0,
		"energy": 1.0, "life": 0.35, "boost_life": 0.45, "width": 0.2, "spread": 1.0})
	# Name tag above the craft, readable at any distance but faded out up close.
	tag = Label3D.new()
	tag.text = rname.to_upper()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.fixed_size = true
	tag.pixel_size = 0.0011
	tag.font_size = 26
	tag.outline_size = 6
	tag.modulate = Color(color.r, color.g, color.b, 0.9)
	tag.outline_modulate = Color(0, 0, 0, 0.7)
	tag.position = Vector3(0, 2.6, 0)
	tag.visibility_range_begin = 18.0
	tag.visibility_range_begin_margin = 8.0
	tag.visibility_range_end = 900.0
	tag.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	tag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tag)


static func interp(keys: Array, at: float) -> float:
	if keys.is_empty():
		return 0.0
	if at <= float(keys[0][0]):
		return float(keys[0][1])
	for i in range(1, keys.size()):
		var k0: Array = keys[i - 1]
		var k1: Array = keys[i]
		if at <= float(k1[0]):
			var t := (at - float(k0[0])) / maxf(float(k1[0]) - float(k0[0]), 0.001)
			return lerpf(float(k0[1]), float(k1[1]), smoothstep(0.0, 1.0, t))
	return float(keys[keys.size() - 1][1])


func _override_x(s0: float, base: float) -> float:
	var x0 := base
	for o in rc.get("line_overrides", []):
		var a := float(o["from"])
		var b := float(o["to"])
		var wgt := smoothstep(a - 120.0, a, s0) * (1.0 - smoothstep(b, b + 120.0, s0))
		x0 = lerpf(x0, float(o["x"]), wgt)
	return x0


## Line = computed racing line + overrides. Speed = what a fixed grip allows on that
## line, with braking planned ahead. No dependence on the player at all.
func _build_profile() -> void:
	if not line.is_empty():
		return   # legacy authored data
	var grip := float(rc.get("grip", 50.0))
	var cruise := float(rc.get("cruise_speed", 91.0))
	var dec := float(rc.get("decel", 14.0))
	var n := int((track.end_s - track.begin_s) / PROFILE_STEP)
	_ps.resize(n); _px.resize(n); _pv.resize(n)
	for i in n:
		var s0 := track.begin_s + i * PROFILE_STEP
		_ps[i] = s0
		_px[i] = _override_x(s0, track.racing_x(s0))
	var lx := func(at: float) -> float: return _profile(_px, at)
	for i in n:
		var k := absf(track.line_curvature(_ps[i], lx, 20.0))
		var v := cruise
		if k > 0.00001:
			v = minf(v, sqrt(grip / k))
		for cap in rc.get("speed_caps", []):
			if _ps[i] >= float(cap["from"]) and _ps[i] <= float(cap["to"]):
				v = minf(v, float(cap["v"]))
		_pv[i] = v
	for i in range(n - 2, -1, -1):   # brake in time for what's ahead
		_pv[i] = minf(_pv[i], sqrt(_pv[i + 1] * _pv[i + 1] + 2.0 * dec * PROFILE_STEP))


func _profile(arr: PackedFloat32Array, at: float) -> float:
	var f := (at - track.begin_s) / PROFILE_STEP
	var i := clampi(floori(f), 0, arr.size() - 2)
	return lerpf(arr[i], arr[i + 1], clampf(f - i, 0.0, 1.0))


func line_x(at: float) -> float:
	if not line.is_empty():
		return interp(line, at)
	return _profile(_px, at)


func profile_speed(at: float) -> float:
	if not speeds.is_empty():
		return interp(speeds, at)
	return _profile(_pv, at)


func reset_to(start_s: float, start_speed: float, start_x := NAN) -> void:
	s = start_s
	v = start_speed
	x = start_x if not is_nan(start_x) else line_x(s) + _wobble(s)
	x_vel = 0.0
	avoid_x = 0.0
	finished = false
	finish_time = -1.0
	drafting = false
	trails.clear()
	_place(0.0)
	reset_physics_interpolation()


func target_speed() -> float:
	return profile_speed(maxf(s, 0.0)) + (float(rc.get("draft_bonus", 3.0)) if drafting else 0.0)


func step(dt: float, player_s: float, player_x: float, player_v: float, half_len: float) -> void:
	var tv := target_speed()
	if finished:
		# Slow at a steady rate into the parking slot on the run-out, then stop.
		var d := park_s - s
		tv = sqrt(2.0 * park_a * maxf(d, 0.0)) if d > 0.3 else 0.0
	# Racecraft: don't drive through the player. Directly behind them: ease off and pick a side.
	# Alongside: give room instead of leaning on them. Ghosts just drive their own race.
	var ds := player_s - s
	var dx := player_x - x
	if ghost:
		avoid_x = 0.0
	elif ds > half_len * 2.0 - 1.0 and ds < half_len * 2.0 + 6.0 and absf(dx) < 2.4:
		var room_left := (x + track.half_width)
		var room_right := (track.half_width - x)
		avoid_x = -3.2 if room_left > room_right else 3.2
		tv = minf(tv, player_v + 0.5)
	elif absf(ds) < half_len * 2.0 + 1.0 and absf(dx) < 3.6:
		avoid_x = move_toward(avoid_x, -signf(dx) * 3.0, dt * 6.0)
		if absf(dx) < 2.3 and absf(x) > track.half_width - 1.6 and signf(x) == -signf(dx):
			tv = minf(tv, profile_speed(s) - 6.0)   # squeezed against the wall: drop back and go round
	else:
		avoid_x = move_toward(avoid_x, 0.0, dt * 1.5)
	var acc := float(rc.get("accel", 4.5))
	var dec := float(rc.get("decel", 10.0))
	# Launch from the grid: the same thrust curve as the player's pod (34 m/s² off the line,
	# easing towards top speed), scaled a little by the opponent's skill.
	if s < 300.0:
		acc = maxf(acc, minf(34.0, 0.5 * (tv - v)) * float(rc.get("launch", 1.0)))
	if v < tv:
		v = minf(tv, v + acc * dt)
	else:
		v = maxf(tv, v - dec * dt)
	var tx := clampf(line_x(s) + avoid_x + _wobble(s), -8.8, 8.8)
	if finished:
		tx = park_x
	var lat_max := float(rc.get("lateral_speed", 5.0))
	var want := clampf((tx - x) * 2.5, -lat_max, lat_max)
	x_vel = move_toward(x_vel, want, dt * 12.0)
	x += x_vel * dt
	var lim := track.half_width - 1.1
	if absf(x) > lim:
		x = signf(x) * lim
		if signf(x_vel) == signf(x):
			x_vel = 0.0
	s += v * dt
	_place(dt)


## After the finish: stop at run-out position s_at, lateral x_at (a slot in the parking grid).
func park(s_at: float, x_at: float) -> void:
	park_s = s_at
	park_x = x_at
	park_a = clampf(v * v / (2.0 * maxf(s_at - s, 50.0)), 1.5, 14.0)


## Ghosts fade out when they overlap the player, so they never hide your own craft.
func set_fade(f: float) -> void:
	if not ghost or absf(f - _fade) < 0.02:
		return
	_fade = f
	CraftModel.set_hologram_param(visual, "fade", f)
	visual.visible = f > 0.03
	engine_fx.visible = f > 0.03
	trails.visible = f > 0.03


## Line precision: a slow wander off the ideal line (metres), largest for less skilled pilots,
## plus a lane preference on straights so a pack doesn't stack on one line.
func _wobble(at: float) -> float:
	var amp := float(rc.get("line_error", 0.0))
	var lane := float(rc.get("lane", 0.0))
	var straight := 1.0 - clampf(absf(track.curvature_at(at)) * 400.0, 0.0, 1.0)
	return amp * sin(at * 0.011 + _wobble_phase) * (0.6 + 0.4 * sin(at * 0.0047 + _wobble_phase * 1.7)) + lane * straight


func _air_offset() -> float:
	if (track.flags_at(s) & Track.F_GAP) == 0:
		return 0.0
	for g in track.features_of("gap"):
		if s >= float(g["s0"]) and s <= float(g["s1"]):
			var u := (s - float(g["s0"])) / maxf(float(g["s1"]) - float(g["s0"]), 1.0)
			return 4.0 * 3.5 * u * (1.0 - u)
	return 0.0


func _place(dt: float) -> void:
	var f := track.frame_at_s(s)
	var pos := f.pos + f.right * x + f.up * (hover + _air_offset())
	var fwd := (f.fwd * maxf(v, 25.0) + f.right * x_vel).normalized()
	var k := track.curvature_at(s)
	var lean := clampf(k * v * v * 0.006 + x_vel * 0.02, -0.5, 0.5)
	_roll = lerpf(_roll, -lean, 1.0 - exp(-dt * 6.0)) if dt > 0.0 else -lean
	var up := f.up.rotated(fwd, _roll)
	var right := fwd.cross(up).normalized()
	up = right.cross(fwd).normalized()
	global_transform = Transform3D(Basis(right, up, -fwd), pos)
	if dt > 0.0:
		trails.sample(dt, 0.85 * _fade, 0.0)
		engine_fx.update(dt, 1.0, false, _fade)
