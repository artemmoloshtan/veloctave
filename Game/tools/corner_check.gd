extends SceneTree
## Corner check: for every turn, the tightest radius of the racing line (and of the centre
## line) against the radius needed to take it flat out at top speed + slipstream.
## Run: godot --headless --path Game --script res://tools/corner_check.gd
func _init():
	var level: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/level01_dimension.json"))
	var t := Track.new()
	get_root().add_child(t)
	t.build(level["track"])
	t.compute_racing_line(t.half_width - 2.1)
	var h: Dictionary = level["handling"]
	var v := float(h["top_speed"]) + float(h.get("draft_bonus", 3.0))
	var need := v * v / (float(h["grip_accel"]) * 0.97)
	print("NEED_R %.1f" % need)
	var out := []
	for turn in t.turn_list:
		var s0: float = turn["s0"] - 60.0
		var s1: float = turn["s1"] + 60.0
		var kmax := 0.0
		var s := s0
		while s < s1:
			kmax = maxf(kmax, absf(t.line_curvature(s, Callable(t, "racing_x"), 20.0)))
			s += 5.0
		out.append({"name": turn["name"], "turn": snappedf(turn["turn_deg"], 1), "len": roundi(turn["s1"] - turn["s0"]), "rc": snappedf(turn["min_radius"], 1), "rline": snappedf(1.0 / maxf(kmax, 1e-5), 1), "ok": 1.0 / maxf(kmax, 1e-5) >= need})
	for o in out:
		print("TURN ", JSON.stringify(o))
	# Road against itself: closest approach between stretches more than 200 m apart.
	var best := INF
	var at := Vector2.ZERO
	var n := t.pts.size()
	for i in range(0, n, 4):
		for j in range(i + 4, n, 4):
			if absf(t.dist[j] - t.dist[i]) < 200.0:
				continue
			var d := t.pts[i].distance_to(t.pts[j])
			if d < best:
				best = d
				at = Vector2(t.dist[i], t.dist[j])
	print("SELF_MIN %.1f at s=%d and %d" % [best, at.x, at.y])
	print("FINISH %.1f" % t.finish_s)
	quit()
