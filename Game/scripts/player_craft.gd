class_name PlayerCraft
extends Node3D
## Player pod physics, tuned after Fast Fusion: steer, accelerate (on by default), brake,
## boost. Steering commands a yaw rate up to a high arcade grip, the tail slides a little,
## the hull banks hard into turns. A hover spring holds the pod above the road, magnetic
## strips hold it in loops and corkscrews, it flies ballistically off ramps and over gaps,
## slopes add or take speed, and the edge fields push back with rigid-body impulses at the
## contact point, so a bad hit can spin it round. No jump button and no airbrakes.

signal hard_hit(speed_into_wall: float)
signal scraped(speed_into_wall: float)
signal charge_gained(amount: float, reason: String)
signal boosted
signal jumped
signal landed(impact: float, hard: bool)
signal wrecked(reason: String)
signal took_off
signal edge_contact(side: float, s_hit: float, normal_speed: float)

const MODEL_PATH := CraftModel.PATH

var track: Track
var hc: Dictionary = {}

# --- simulation state
var pos := Vector3.ZERO
var vel := Vector3.ZERO
var heading := Vector3.FORWARD
var ang_vel := 0.0            # yaw rate about the road normal, + = turning left
var frame: Track.Frame
var idx := 0
var s := 0.0
var x := 0.0
var h := 1.0                  # height above the road surface
var h_dot := 0.0
var grounded := true
var air_time := 0.0
var speed := 0.0
var forward_speed := 0.0

var steer_in := 0.0
var throttle_in := 0.0
var brake_in := 0.0
var brake_l_in := 0.0      # legacy, unused
var brake_r_in := 0.0      # legacy, unused
var airbrake_in := 0.0
var drift := 0.0

var charges := 0.0
var grid_rev := 0.0   # 0..1 on the grid in the countdown: the engines wind up and glow brighter
var clean_time := 0.0
var _clean_awarded := 0
var boost_t := 0.0
var pad_t := 0.0
var jump_cd := 0.0
var hit_cooldown := 0.0
var hit_armed := true
var wall_contact := false
var contact_side := 0.0
var edge_clear := Vector2(9.0, 9.0)   # hull clearance to the left / right edge, m
var hull := 100.0
var _hull_idle := 0.0
var stun := 0.0
var autopilot := false
var autopilot_speed := 82.5
var autopilot_x := 0.0
var autopilot_gain := 1.5     # how firmly the autopilot holds autopilot_speed
var autopilot_lat := 0.05     # how firmly it steers towards autopilot_x
var drafting := false
var dim_t := 0.0
var beat_len := 0.5217
var last_safe_s := 0.0
var wreck_pending := false
var _dt := 0.0083
var max_air_height := 0.0

# --- visuals
var model: Node3D
var visual_root: Node3D
var airbrake_nodes: Array[Node3D] = []
var brake_wells: Array[Node3D] = []
var glow_mats: Array = []
var _pitch := 0.0
var _pitch_v := 0.0
var _roll := 0.0
var _roll_v := 0.0
var _bob_t := 0.0
var trails: CraftTrails
var trail_amount := 0.0
var engine_fx: EngineFx

var yaw_rate: float:
	get:
		return ang_vel


func _f(key: String, def: float) -> float:
	return float(hc.get(key, def))


func setup(t: Track, handling: Dictionary) -> void:
	track = t
	hc = handling
	visual_root = Node3D.new()
	visual_root.name = "Visual"
	add_child(visual_root)
	model = CraftModel.instance()
	visual_root.add_child(model)
	_collect_model_parts(model)
	engine_fx = EngineFx.new()
	engine_fx.name = "EngineFx"
	visual_root.add_child(engine_fx)
	engine_fx.setup(Color(1.0, 0.93, 0.8), Color(1.0, 0.42, 0.09), Color(1.0, 0.6, 0.28), true)
	trails = CraftTrails.new()
	trails.name = "Trails"
	add_child(trails)
	trails.setup(self)


func _collect_model_parts(root: Node) -> void:
	# The airbrake undersides and the wells they open over are shiny dark metal in the model;
	# opened, they showed the city's reflection as a speckled texture. They are cavities in
	# the flaps' shadow, so they get a matte near-black instead.
	var cavity := StandardMaterial3D.new()
	cavity.albedo_color = Color(0.012, 0.012, 0.014)
	cavity.roughness = 1.0
	cavity.metallic = 0.0
	cavity.metallic_specular = 0.05
	for n in root.find_children("*", "Node3D", true, false):
		if String(n.name).begins_with("Airbrake"):
			airbrake_nodes.append(n as Node3D)
			# The closed flap, the well under it and the nacelle top all sit within about a
			# centimetre of each other in the model, so they fought for the same pixels: ragged
			# black patches on the nacelles. The flap rests 4 mm higher and the well sits 7 mm
			# deeper (under the nacelle skin), and the well is only drawn while the flap is open.
			(n as Node3D).position.y += 0.004
		if String(n.name).to_lower().begins_with("brake well"):
			brake_wells.append(n as Node3D)
			(n as Node3D).position.y -= 0.007
			(n as Node3D).visible = false
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			var nm := String(mi.name).to_lower()
			for si in mi.mesh.get_surface_count():
				var sm := mi.mesh.surface_get_material(si)
				var smn := String(sm.resource_name).to_lower() if sm else ""
				if nm.begins_with("brake well") or (nm.begins_with("airbrake") and smn.contains("carbon")):
					mi.set_surface_override_material(si, cavity)
			for si in mi.mesh.get_surface_count():
				var m := mi.get_active_material(si)
				if m is BaseMaterial3D:
					var bm := m as BaseMaterial3D
					var mname := String(bm.resource_name).to_lower()
					if bm.emission_enabled and (mname.contains("amber") or mname.contains("filament") or mname.contains("glow")):
						var dup := bm.duplicate() as BaseMaterial3D
						mi.set_surface_override_material(si, dup)
						glow_mats.append([dup, dup.emission_energy_multiplier])


func reset_to(start_s: float, start_x: float, start_speed: float) -> void:
	_place_on_track(start_s, start_x, start_speed)
	charges = _f("start_charges", 2.0)   # both boosts ready on the grid
	grid_rev = 0.0
	clean_time = 0.0
	_clean_awarded = 0
	trails.clear()
	_update_visual(0.0)
	reset_physics_interpolation()


func respawn(at_s: float) -> void:
	_place_on_track(at_s, 0.0, _f("respawn_speed", 55.0))
	clean_time = 0.0
	_clean_awarded = 0
	trails.clear()
	_update_visual(0.0)
	reset_physics_interpolation()


func _place_on_track(at_s: float, at_x: float, start_speed: float) -> void:
	frame = track.frame_at_s(at_s)
	idx = frame.i
	s = at_s
	x = at_x
	h = _f("hover", 1.0)
	h_dot = 0.0
	pos = frame.pos + frame.right * x + frame.up * h
	heading = frame.fwd
	vel = heading * start_speed
	speed = start_speed
	forward_speed = start_speed
	ang_vel = 0.0
	grounded = true
	air_time = 0.0
	steer_in = 0.0; throttle_in = 0.0; airbrake_in = 0.0; brake_in = 0.0; brake_l_in = 0.0; brake_r_in = 0.0; drift = 0.0
	boost_t = 0.0
	pad_t = 0.0
	jump_cd = 0.0
	hit_cooldown = 0.0
	hit_armed = true
	wall_contact = false
	hull = 100.0
	_hull_idle = 0.0
	stun = 0.0
	drafting = false
	dim_t = 0.0
	wreck_pending = false
	last_safe_s = at_s
	_pitch = 0.0; _pitch_v = 0.0; _roll = 0.0; _roll_v = 0.0


# ------------------------------------------------------------------ actions

func try_boost() -> bool:
	if charges >= 1.0 and boost_t <= 0.0 and not autopilot:
		charges -= 1.0
		boost_t = _f("boost_beats", 2.0) * beat_len
		vel += heading * _f("boost_kick", 6.0)
		boosted.emit()
		return true
	return false


## Not bound to any input any more (no jump button); kept for old test scripts.
func try_jump() -> bool:
	if grounded and jump_cd <= 0.0 and not autopilot:
		jump_cd = _f("jump_cooldown", 1.4)
		vel += frame.up * _f("jump_speed", 9.5)
		_go_airborne()
		jumped.emit()
		return true
	return false


func hit_pad() -> void:
	pad_t = _f("pad_time", 0.9)
	vel += heading * _f("pad_kick", 6.0)


func add_charge(amount: float, reason: String) -> void:
	var before := charges
	charges = minf(_f("max_charges", 2.0), charges + amount)
	if charges > before:
		charge_gained.emit(charges - before, reason)


func damage(amount: float) -> void:
	hull = maxf(0.0, hull - amount)
	_hull_idle = 0.0
	if hull <= 0.0 and not wreck_pending:
		wreck_pending = true
		wrecked.emit("hull")


## Impact classification shared by walls, landings and other craft.
func impact(v_into: float, from_wall: bool = true) -> bool:
	if v_into > _f("wreck_speed", 48.0) and from_wall:
		if not wreck_pending:
			wreck_pending = true
			wrecked.emit("wall")
		return true
	if v_into > _f("hard_hit_speed", 12.0):
		if hit_armed:
			vel *= 1.0 - _f("hit_speed_trim", 0.12)
			clean_time = 0.0
			_clean_awarded = 0
			hit_armed = false
			hit_cooldown = _f("hit_cooldown", 1.0)
			dim_t = beat_len
			stun = 0.35
			damage(8.0 + (v_into - 12.0) * 1.2)
			hard_hit.emit(v_into)
		return true
	if from_wall:
		damage(_f("scrape_damage", 3.0) * _dt)
		scraped.emit(v_into)
	return false


## Apply an impulse at an offset from the centre (used for craft-to-craft contact).
func apply_impulse(r: Vector3, j: Vector3) -> void:
	vel += j
	var up := frame.up
	ang_vel += r.cross(j).dot(up) / _inertia()


func _inertia() -> float:
	var l := _f("half_length", 2.8) * 2.0
	var w := _f("half_width", 1.05) * 2.0
	return (l * l + w * w) / 12.0


# ------------------------------------------------------------------ step

func step(dt: float) -> void:
	_dt = dt
	jump_cd = maxf(0.0, jump_cd - dt)
	stun = maxf(0.0, stun - dt)
	boost_t = maxf(0.0, boost_t - dt)
	pad_t = maxf(0.0, pad_t - dt)
	dim_t = maxf(0.0, dim_t - dt)
	hit_cooldown = maxf(0.0, hit_cooldown - dt)
	if grounded:
		_step_ground(dt)
	else:
		_step_air(dt)
	speed = vel.length()
	forward_speed = vel.dot(heading)
	# Clean driving earns charges.
	if not autopilot and forward_speed > _f("clean_speed", 70.0):
		clean_time += dt
		var per := _f("clean_seconds", 4.0)
		while clean_time >= (_clean_awarded + 1) * per:
			_clean_awarded += 1
			add_charge(1.0, "clean")
	# Hull slowly repairs.
	_hull_idle += dt
	if _hull_idle > _f("hull_regen_delay", 2.0):
		hull = minf(100.0, hull + _f("hull_regen", 4.0) * dt)
	_update_visual(dt)


func _inputs() -> Array:
	var steer := steer_in
	var throttle := throttle_in
	var brk := brake_in
	if autopilot:
		var err := autopilot_x - x
		var ang := heading.signed_angle_to(frame.fwd, frame.up)
		# Extra lane-holding (parking) only comes in as the pod slows, so it never weaves at speed.
		var lat := lerpf(0.05, autopilot_lat, 1.0 - clampf(vel.length() / 40.0, 0.0, 1.0))
		steer = clampf(-ang * 3.0 + err * lat, -1.0, 1.0)
		throttle = 0.0
		brk = 0.0
	drift = 0.0
	airbrake_in = brk
	return [steer, throttle, brk]


func _step_ground(dt: float) -> void:
	var inp := _inputs()
	var steer: float = inp[0]
	var throttle: float = inp[1]
	var both: float = inp[2]
	var up := frame.up
	var g_vec := Vector3(0.0, -_f("gravity", 14.7), 0.0)
	var hd := heading - up * heading.dot(up)
	if hd.length() > 0.001:
		heading = hd.normalized()
	var hr := heading.cross(up).normalized()
	var v_plane := vel - up * vel.dot(up)
	var vh := v_plane.dot(heading)
	var vl := v_plane.dot(hr)

	# --- longitudinal
	var vmax := _f("top_speed", 92.0)
	if drafting:
		vmax += _f("draft_bonus", 3.0)
	if boost_t > 0.0:
		vmax += _f("boost_add", 12.0)
	if pad_t > 0.0:
		vmax += _f("pad_add", 10.0)
	var a := 0.0
	var sgn := signf(vh) if absf(vh) > 0.5 else 0.0
	if autopilot:
		a = (autopilot_speed - vh) * autopilot_gain
	else:
		if throttle > 0.01:
			if vh < vmax:
				a += minf(_f("max_thrust", 30.0), throttle * _f("accel_gain", 0.45) * (vmax - vh))
				if boost_t > 0.0 or pad_t > 0.0:
					a += 18.0 * throttle
		else:
			a -= _f("coast_drag", 2.5) * sgn
		if vh > vmax:
			a -= _f("overspeed_decay", 14.0)
		a -= both * _f("brake_decel", 40.0) * sgn
		a += g_vec.dot(heading) * _f("slope_gravity", 0.6)
	vh += a * dt
	if both > 0.5 and absf(vh) < 1.0 and throttle < 0.01:
		vh = 0.0
	vh = maxf(vh, -_f("max_reverse", 25.0))

	# --- yaw: steering commands a yaw rate through a limited torque, so impacts can spin you.
	# The rate is capped by lateral grip (arcade high) and, at low speed, by max_yaw_rate.
	# Braking adds a little grip, so a lift-and-brake tightens the line.
	var s_eff := clampf(steer, -1.0, 1.0)
	var alat := _f("grip_accel", 80.0) + both * _f("brake_grip_bonus", 20.0)
	var max_yaw := minf(_f("max_yaw_rate", 1.6), alat / maxf(absf(vh), 20.0))
	var target_yaw := -s_eff * max_yaw
	var torque := _f("steer_torque", 14.0) * (0.25 if stun > 0.0 else 1.0)
	var want := (target_yaw - ang_vel) / _f("steer_response", 0.035)
	ang_vel += clampf(want, -torque, torque) * dt
	var old_heading := heading
	var old_hr := hr
	heading = heading.rotated(up, ang_vel * dt).normalized()
	hr = heading.cross(up).normalized()

	# --- grip: velocity follows the nose with a short lag, so the tail slides a little
	var v_world := old_heading * vh + old_hr * vl
	var vh2 := v_world.dot(heading)
	var vl2 := v_world.dot(hr)
	var g := maxf(2.5, _f("lateral_grip", 7.0))
	if stun > 0.0:
		g *= 0.4
	var vl3 := vl2 * exp(-g * dt)
	var recovered := _f("drift_recovery", 0.85) * (vl2 * vl2 - vl3 * vl3)
	vh2 = signf(vh2) * sqrt(maxf(0.0, vh2 * vh2 + recovered))
	v_plane = heading * vh2 + hr * vl3

	# --- hover spring (buoyancy) along the road normal
	var hover := _f("hover", 1.0)
	var magnet := (frame.flags & Track.F_MAGNET) != 0
	var a_n := _f("hover_spring", 70.0) * (hover - h) - _f("hover_damping", 9.0) * h_dot
	if magnet:
		a_n -= _f("magnet_pull", 25.0)
	else:
		a_n += g_vec.dot(up)
	var lift := vh2 * vh2 * track.vcurvature_at(s)   # crest: the road falls away under you
	if lift > 0.0 and not magnet:
		a_n += lift
		if lift + g_vec.dot(up) > 25.0:
			h_dot += (lift + g_vec.dot(up)) * dt
			vel = v_plane + up * h_dot
			_go_airborne()
			return
	h_dot += a_n * dt
	h += h_dot * dt
	var min_h := _f("min_hover", 0.35)
	if h < min_h:
		if h_dot < -6.0:
			landed.emit(-h_dot, false)
		h = min_h
		h_dot = maxf(h_dot, 0.0)

	# --- move and re-project
	pos += v_plane * dt
	frame = track.project(pos, idx)
	idx = frame.i
	s = frame.s
	x = frame.x
	v_plane = _collide_walls(v_plane, frame)
	if not track.has_surface(s):
		vel = v_plane + frame.up * h_dot
		pos = frame.pos + frame.right * x + frame.up * h
		_go_airborne()
		return
	var nu := frame.up
	var vp := v_plane - nu * v_plane.dot(nu)
	if vp.length() > 0.001:
		vp = vp.normalized() * v_plane.length()
	vel = vp + nu * h_dot
	pos = frame.pos + frame.right * x + nu * h
	if absf(x) < track.half_width - 2.5 and heading.dot(frame.fwd) > 0.6 and (frame.flags & (Track.F_MAGNET | Track.F_GAP)) == 0:
		last_safe_s = s


func _go_airborne() -> void:
	grounded = false
	air_time = 0.0
	max_air_height = 0.0
	took_off.emit()


func _step_air(dt: float) -> void:
	var inp := _inputs()
	var steer: float = inp[0]
	var throttle: float = inp[1]
	var g_vec := Vector3(0.0, -_f("gravity", 14.7), 0.0)
	vel += g_vec * dt
	vel -= vel * _f("air_drag", 0.0015) * vel.length() * dt
	var up_ref := frame.up
	var hflat := (heading - up_ref * heading.dot(up_ref)).normalized()
	vel += hflat * throttle * 3.0 * dt
	var target_yaw := -steer * _f("air_steer", 0.5)
	ang_vel = lerpf(ang_vel, target_yaw, 1.0 - exp(-dt * 4.0))
	heading = heading.rotated(up_ref, ang_vel * dt).normalized()
	pos += vel * dt
	air_time += dt
	frame = track.project(pos, idx)
	idx = frame.i
	s = frame.s
	x = frame.x
	h = frame.h
	max_air_height = maxf(max_air_height, h)
	var surface := track.has_surface(s)
	# Walls stand as tall energy fences wherever there is road.
	if surface and h < Track.TUNNEL_HEIGHT + 4.0:
		var vp := vel - frame.up * vel.dot(frame.up)
		var vn_up := vel.dot(frame.up)
		vp = _collide_walls(vp, frame)
		vel = vp + frame.up * vn_up
		pos = frame.pos + frame.right * x + frame.up * h
	# Tunnel roof
	if (frame.flags & Track.F_TUNNEL) != 0 and h > Track.TUNNEL_HEIGHT - 1.2:
		var vn := vel.dot(frame.up)
		if vn > 0.0:
			vel -= frame.up * vn * 1.3
		h = Track.TUNNEL_HEIGHT - 1.2
		pos = frame.pos + frame.right * x + frame.up * h
	# Landing
	var hover := _f("hover", 1.0)
	if surface and h <= hover and h > -1.5 and absf(x) <= track.half_width:
		var vn := vel.dot(frame.up)
		var hit := maxf(0.0, -vn)
		grounded = true
		h = maxf(h, _f("min_hover", 0.35))
		h_dot = clampf(vn * 0.35, -8.0, 0.0)
		vel -= frame.up * vn
		pos = frame.pos + frame.right * x + frame.up * h
		if hit > _f("wreck_speed", 48.0):
			wreck_pending = true
			wrecked.emit("landing")
		elif hit > _f("land_hard", 12.0):
			vel *= 0.92
			damage(6.0 + (hit - _f("land_hard", 12.0)) * 2.0)
			dim_t = beat_len
			landed.emit(hit, true)
		else:
			landed.emit(hit, false)
		return
	# Fell short into the gap face, or off the course.
	if (surface and h <= -1.5) or h < -30.0 or air_time > 7.0:
		if not wreck_pending:
			wreck_pending = true
			wrecked.emit("fell")


## Rigid-body contact with the side barriers: the deepest footprint corner on each side
## receives an impulse along the wall normal plus Coulomb friction, both of which spin the craft.
## The field is springy: a minimum push-off (edge_push) bounce you back.
func _collide_walls(v_plane: Vector3, f: Track.Frame) -> Vector3:
	var lim := track.half_width
	var up := f.up
	var hl := _f("half_length", 2.8)
	var hw := _f("half_width", 1.05)
	var hr := heading.cross(up).normalized()
	var inv_i := 1.0 / _inertia()
	var e := _f("restitution", 0.25)
	var mu := _f("wall_friction", 0.35)
	wall_contact = false
	for side in [-1.0, 1.0]:
		var deepest := -INF
		var best_r := Vector3.ZERO
		for c in [Vector2(hl, hw), Vector2(hl, -hw), Vector2(-hl, hw), Vector2(-hl, -hw)]:
			var r: Vector3 = heading * c.x + hr * c.y
			var pen: float = (x + r.dot(f.right)) * side - lim
			if pen > deepest:
				deepest = pen
				best_r = r
		# Smallest clearance on this side, before correction (drives the R03-B edge field).
		if side < 0.0:
			edge_clear.x = -deepest
		else:
			edge_clear.y = -deepest
		if deepest <= 0.0:
			continue
		var n: Vector3 = -f.right * side
		x -= side * deepest
		wall_contact = true
		contact_side = side
		var vc := v_plane + (up * ang_vel).cross(best_r)
		var vn := vc.dot(n)
		if vn >= 0.0:
			continue
		var rn := best_r.cross(n).dot(up)
		var j := -(1.0 + e) * vn / (1.0 + rn * rn * inv_i)
		v_plane += n * j
		ang_vel += rn * j * inv_i
		# The field bounces you back: at least edge_push m/s away from the edge after a real
		# touch (not while just resting against it). A straight push through the centre of mass,
		# so it adds no spin.
		# Only on glancing contacts, and not while recovering from a hard hit.
		if vn < -0.6 and vn > -_f("hard_hit_speed", 12.0) and hit_armed:
			v_plane += n * maxf(0.0, minf(_f("edge_push", 3.0), -vn * 1.2) - v_plane.dot(n))
		var vt_vec := vc - n * vn
		var vt := vt_vec.length()
		if vt > 0.01:
			var t := vt_vec / vt
			var rt := best_r.cross(t).dot(up)
			var jt := maxf(-vt / (1.0 + rt * rt * inv_i), -mu * j)
			v_plane += t * jt
			ang_vel += rt * jt * inv_i
		impact(-vn, true)
		edge_contact.emit(side, s + best_r.dot(f.fwd), -vn)
	if not hit_armed and hit_cooldown <= 0.0 and not wall_contact:
		hit_armed = true
	return v_plane


func lateral_accel() -> float:
	return ang_vel * speed


func is_wrong_way() -> bool:
	return heading.dot(frame.fwd) < -0.3 and speed > 3.0


# ------------------------------------------------------------------ visuals

func _update_visual(dt: float) -> void:
	var up := frame.up if frame else Vector3.UP
	var fwd := heading
	# Buoyancy: pitch and roll ride on underdamped springs.
	var target_pitch := 0.0
	if grounded:
		target_pitch = clampf(-h_dot * 0.05 + airbrake_in * 0.05 - throttle_in * 0.02, -0.25, 0.25)
	else:
		var vdir := vel.normalized()
		target_pitch = clampf(asin(clampf(vdir.dot(up), -1.0, 1.0)) * 0.8, -0.6, 0.6)
	var lean := clampf(ang_vel * maxf(speed, 1.0) * 0.0085, -0.6, 0.6) if grounded else -ang_vel * 0.3
	if dt > 0.0:
		_pitch_v += (60.0 * (target_pitch - _pitch) - 7.0 * _pitch_v) * dt
		_pitch += _pitch_v * dt
		_roll_v += (55.0 * (-lean - _roll) - 6.5 * _roll_v) * dt
		_roll += _roll_v * dt
	else:
		_pitch = target_pitch
		_roll = -lean
	var right := fwd.cross(up).normalized()
	var vis_fwd := fwd.rotated(right, _pitch)
	var vis_up := up.rotated(right, _pitch).rotated(vis_fwd, _roll)
	right = vis_fwd.cross(vis_up).normalized()
	vis_up = right.cross(vis_fwd).normalized()
	global_transform = Transform3D(Basis(right, vis_up, -vis_fwd), pos)
	_bob_t += dt
	visual_root.position = Vector3(0.0, sin(_bob_t * 2.3) * 0.03, 0.0)
	for n in airbrake_nodes:
		# Both flaps open when braking, and fold back down once the pod has stopped.
		var amount := brake_in * smoothstep(1.5, 6.0, absf(speed))
		if autopilot:
			amount = 0.0
		n.rotation.x = lerpf(n.rotation.x, -deg_to_rad(26.0) * amount, 1.0 - exp(-dt * 16.0)) if dt > 0.0 else 0.0
	var flaps_open := not airbrake_nodes.is_empty() and absf(airbrake_nodes[0].rotation.x) > deg_to_rad(2.0)
	for w in brake_wells:
		w.visible = flaps_open
	var glow := 1.0 + 1.3 * grid_rev * grid_rev
	if boost_t > 0.0 or pad_t > 0.0:
		glow = 2.4
	if dim_t > 0.0:
		glow *= lerpf(1.0, 0.25, dim_t / maxf(beat_len, 0.01))
	glow *= lerpf(0.5, 1.0, hull / 100.0)
	for gm in glow_mats:
		(gm[0] as BaseMaterial3D).emission_energy_multiplier = float(gm[1]) * glow
	# Engines: flame length and trail strength follow the throttle; boost lengthens both.
	var boosting := boost_t > 0.0 or pad_t > 0.0
	var thr := 0.0 if autopilot and autopilot_speed <= 0.0 else clampf(maxf(throttle_in, 1.0 if autopilot else 0.0), 0.0, 1.0)
	thr = maxf(thr, grid_rev)
	trail_amount = clampf(0.3 + 0.7 * thr, 0.0, 1.0) * clampf(absf(speed) / 35.0, 0.0, 1.0) * lerpf(0.5, 1.0, hull / 100.0)
	if engine_fx and dt > 0.0:
		engine_fx.update(dt, thr, boosting, lerpf(0.55, 1.0, hull / 100.0))
	if trails and dt > 0.0:
		trails.sample(dt, trail_amount, 1.0 if boosting else 0.0, frame.pos, frame.up)
