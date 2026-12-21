class_name BotDriver
extends RefCounted
## Test pilot for headless playtests. Drives the same inputs a player would.

var strategy := "inside"
var track: Track
var level: Dictionary
var stop_until := -1.0


func _init(t: Track, lvl: Dictionary, strat: String) -> void:
	track = t
	level = lvl
	strategy = strat
	bend = track.segment_ranges.get("main_left", bend)


var rival_s := 0.0
var rival_x := 0.0
var pass_side := 0.0
var eager := false
var bend := Vector2(3520, 3940)
var stop_seconds := 45.0
var stop_at_s := 1500.0   # --stopat=<m>: where the "stop" strategy halts
var brake_time := 0.0       # seconds the pilot had to brake (not boosting)
var lift_time := 0.0        # seconds it had to lift off
var brake_spots: Array[int] = []
var lift_spots: Array[int] = []


func _window(s: float, a: float, b: float) -> float:
	return smoothstep(a - 140.0, a, s) * (1.0 - smoothstep(b, b + 160.0, s))


func base_x(s: float) -> float:
	var strip: Dictionary = level.get("charge_strip", {})
	var sx := (float(strip.get("x0", 4)) + float(strip.get("x1", 10))) * 0.5
	var r := _generic(s)
	match strategy:
		"outside":
			return lerpf(r, sx, _window(s, bend.x - 40.0, bend.y - 60.0))
		"middle":
			return lerpf(r, 0.0, _window(s, bend.x - 40.0, bend.y))
		"racing", "stop", "noboost":
			return r
		_:
			return lerpf(r, -8.6, _window(s, bend.x - 80.0, bend.y + 20.0))


func target_x(s: float) -> float:
	if pass_side != 0.0:
		return clampf(rival_x + pass_side, -8.9, 8.9)
	return clampf(base_x(s), -8.9, 8.9)


func _generic(s: float) -> float:
	return track.racing_x(s)


func _line_curvature(s: float) -> float:
	return track.line_curvature(s, Callable(self, "base_x"), 20.0)


func drive(p: PlayerCraft, race_time: float) -> void:
	var s := p.s
	# Simple overtaking: if the rival is just ahead on our line, pick the roomier side.
	var gap := rival_s - s
	var committed := strategy in ["inside", "outside", "middle"] and s > bend.x - 320.0 and s < bend.y
	if committed:
		pass_side = 0.0
	elif pass_side == 0.0 and gap > 0.0 and gap < 45.0 and absf(rival_x - base_x(s + 30.0)) < 2.8:
		var want := base_x(s + 100.0)
		pass_side = -3.6 if want < rival_x else 3.6
		if rival_x + pass_side < -8.9 or rival_x + pass_side > 8.9:
			pass_side = -pass_side
	elif pass_side != 0.0 and (gap < -9.0 or gap > 80.0):
		pass_side = 0.0
	var v := maxf(p.speed, 1.0)
	# Special scenarios
	if strategy == "scrape" and s > bend.x - 450.0 and s < bend.x - 380.0:
		p.steer_in = -1.0   # swing hard into the left edge before the drop
		p.throttle_in = 1.0
		p.brake_in = 0.0
		return
	if strategy == "stop":
		if s > stop_at_s and stop_until < 0.0:
			stop_until = race_time + stop_seconds
		if stop_until > 0.0 and race_time < stop_until:
			p.throttle_in = 0.0
			p.brake_in = 1.0
			p.steer_in = 0.0
			return
	var hcfg: Dictionary = level["handling"]
	var grip := float(hcfg.get("grip_accel", 80.0))
	var up := p.frame.up
	if not p.grounded:
		p.throttle_in = 1.0
		p.brake_in = 0.0
		p.steer_in = clampf(-(p.heading.signed_angle_to(p.frame.fwd, up)) * 2.0, -1.0, 1.0)
		return
	var tangent := (p.frame.fwd - up * p.frame.fwd.dot(up)).normalized()
	var vdir := p.vel - up * p.vel.dot(up)
	var psi := tangent.signed_angle_to(vdir.normalized(), up)  # + = travelling left of the road direction
	var e_lat := p.x - target_x(s)
	var k_line := _line_curvature(s + v * 0.12)
	var psi_des := clampf(atan(2.4 * e_lat / v), -0.2, 0.2)
	var yaw_des := k_line * v + 5.0 * (psi_des - psi)
	var max_yaw := minf(float(hcfg.get("max_yaw_rate", 1.6)), grip / v)
	p.steer_in = clampf(-yaw_des / max_yaw, -1.0, 1.0)
	# Speed: plan for the slowest point ahead on the line. On the adapted course this should
	# never ask for a brake or a lift at full (unboosted) speed; the counters prove it.
	var brake := false
	var lift := false
	var dd := 10.0
	while dd < v * 2.5:
		var k := _line_curvature(s + dd)
		if absf(k) > 0.0001:
			var v_ok := sqrt(grip * 0.97 / absf(k))
			if v > v_ok:
				if (v * v - v_ok * v_ok) / (2.0 * dd) > 4.0:
					brake = true
				lift = true
		dd += 10.0
	p.throttle_in = 0.0 if lift else 1.0
	p.brake_in = 1.0 if brake else 0.0
	if p.boost_t <= 0.0 and p.pad_t <= 0.0:
		if brake:
			brake_time += 1.0 / 120.0
			brake_spots.append(int(s))
		elif lift:
			lift_time += 1.0 / 120.0
			lift_spots.append(int(s))
	# Boost policy
	if eager and p.charges >= 1.0 and p.boost_t <= 0.0 and absf(_line_curvature(s + 60.0)) < 0.0015 and s < 3300.0:
		p.try_boost()
	if strategy != "noboost" and p.charges >= 1.0 and p.boost_t <= 0.0:
		var exit_s: float = bend.y
		var final_s: float = track.segment_ranges.get("final_straight", Vector2(5120, 6200)).x
		if (s > exit_s - 30.0 and s < exit_s + 300.0) or s > final_s:
			p.try_boost()
