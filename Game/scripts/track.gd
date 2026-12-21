class_name Track
extends Node3D
## Centre line, frames and road geometry built from the level's segment list.
## Segment types: road (turn, climb, bank_extra, tunnel), loop (radius, lateral),
## twist (roll, a corkscrew), gap (a jump: no road surface).
## Everything physical is keyed by distance s along the centre line; s = 0 is the start line.

const STEP := 2.0
const ROAD_COLS := 8
const RAMP := 0.25
## Turns ease in and out over a longer share of their length than other changes (roll, loops),
## so the same angle in the same distance peaks tighter: corners are about 11 % sharper (20 Dec).
const TURN_RAMP := 1.0 / 3.0
const F_GAP := 1
const F_MAGNET := 2
const F_TUNNEL := 4
const F_LOOP := 8
const TUNNEL_HEIGHT := 8.0
## Deck shoulder outside each road edge (m): carries the field wall and the beat lights.
const SHOULDER := 1.6
const WALL_HEIGHT := 1.15

class Frame:
	var pos: Vector3
	var fwd: Vector3
	var right: Vector3
	var up: Vector3
	var s: float
	var i: int
	var x: float
	var h: float
	var flags: int

var width := 22.0
var half_width := 11.0
var pts := PackedVector3Array()
var fwds := PackedVector3Array()
var rights := PackedVector3Array()
var ups := PackedVector3Array()
var dist := PackedFloat32Array()
var curv := PackedFloat32Array()    # lateral curvature, + = turning left (1/m)
var vcurv := PackedFloat32Array()   # vertical curvature, + = crest (surface falls away)
var bank := PackedFloat32Array()
var flags := PackedInt32Array()
var finish_s := 0.0
var end_s := 0.0
## End of the segment holding the finish line (the run-out): the pods park just before it.
## The road goes on past it, so the end of the track is never in view.
var runout_end_s := 0.0
var begin_s := 0.0
var segment_ranges := {}   # name -> Vector2(s0, s1)
var features: Array = []   # [{type, name, s0, s1}]
var turn_list: Array = []
var min_height := 0.0
var layout_key := ""

var road_material: ShaderMaterial
var wall_strip_material: StandardMaterial3D
var tunnel_light_material: StandardMaterial3D


func build(cfg: Dictionary) -> void:
	width = float(cfg.get("width", 22.0))
	half_width = width * 0.5
	layout_key = str(cfg.hash())
	var runup := float(cfg.get("start_runup", 300.0))
	var bank_gain := float(cfg.get("bank_gain_deg_per_curvature", 3500.0))
	var max_bank := float(cfg.get("max_bank_deg", 35.0))
	var segs: Array = [{"name": "runup", "length": runup}]
	segs.append_array(cfg["segments"])

	var P := PackedVector3Array()
	var SF := PackedVector3Array()   # special frame fwd (loops)
	var SU := PackedVector3Array()   # special frame up (loops)
	var special := PackedByteArray()
	var bk := PackedFloat32Array()
	var fl := PackedInt32Array()
	var sh := PackedFloat32Array()
	var px := 0.0
	var pz := 0.0
	var h := 0.0
	var yaw := 0.0
	var s_h := -runup
	var roll_offset := 0.0
	var finish_h := INF
	var finish_seg := ""
	var last_slope := 0.0

	var push := func(p: Vector3, f_fwd: Vector3, f_up: Vector3, is_special: int, b: float, f: int, s_nom: float) -> void:
		P.append(p); SF.append(f_fwd); SU.append(f_up); special.append(is_special)
		bk.append(b); fl.append(f); sh.append(s_nom)

	push.call(Vector3(px, h, pz), Vector3.ZERO, Vector3.ZERO, 0, 0.0, 0, s_h)
	for seg in segs:
		var typ := String(seg.get("type", "road"))
		var nm := String(seg.get("name", "seg"))
		if seg.get("finish_line", false):
			finish_h = s_h
			finish_seg = nm
		if typ == "loop":
			var radius := float(seg.get("radius", 30.0))
			var lat := float(seg.get("lateral", 26.0))
			var n := 200
			var wsum := 0.0
			for j in n:
				wsum += _ease_w((j + 0.5) / n)
			var mean_w := wsum / n
			var length := TAU * radius / mean_w
			n = maxi(16, roundi(length / STEP))
			wsum = 0.0
			for j in n:
				wsum += _ease_w((j + 0.5) / n)
			var ds := length / n
			var fwd0 := Vector3(-sin(yaw), 0.0, -cos(yaw))
			var right0 := Vector3(cos(yaw), 0.0, -sin(yaw))
			var th := 0.0
			var p := Vector3(px, h, pz)
			var start_s := s_h
			for j in n:
				th += TAU * _ease_w((j + 0.5) / n) / wsum
				var u0 := float(j) / n
				var u1 := float(j + 1) / n
				var dirv := fwd0 * cos(th) + Vector3.UP * sin(th)
				p += dirv * ds + right0 * lat * (smoothstep(0.0, 1.0, u1) - smoothstep(0.0, 1.0, u0))
				var slope := lat * 6.0 * u1 * (1.0 - u1) / length
				var f_fwd := (dirv + right0 * slope).normalized()
				var f_up := (-fwd0 * sin(th) + Vector3.UP * cos(th))
				f_up = (f_up - f_fwd * f_up.dot(f_fwd)).normalized()
				s_h += ds
				push.call(p, f_fwd, f_up, 1, 0.0, F_LOOP | F_MAGNET, s_h)
			px = p.x; pz = p.z; h = p.y
			segment_ranges[nm] = Vector2(start_s, s_h)
			features.append({"type": "loop", "name": nm, "s0": start_s, "s1": s_h})
			continue

		var length := float(seg.get("length", 100.0))
		var turn := deg_to_rad(float(seg.get("turn", 0.0)))
		var climb := float(seg.get("climb", 0.0))
		var extra := float(seg.get("bank_extra", 0.0))
		var roll := float(seg.get("roll", 0.0)) if typ == "twist" else 0.0
		var f := 0
		var nosmooth := typ == "ramp" or typ == "gap"
		var h_start := h
		if typ == "gap":
			f |= F_GAP
		if typ == "twist":
			f |= F_MAGNET
		if seg.get("tunnel", false):
			f |= F_TUNNEL
		var n := maxi(1, roundi(length / STEP))
		var ds := length / n
		var wsum := 0.0
		var wtsum := 0.0
		for j in n:
			wsum += _ease_w((j + 0.5) / n)
			wtsum += _turn_w((j + 0.5) / n)
		var k_peak := 0.0
		if absf(turn) > 0.0001:
			k_peak = turn / (wtsum * ds)
			turn_list.append({"name": nm, "s0": s_h, "s1": s_h + length,
				"min_radius": 1.0 / absf(k_peak), "sign": signf(turn), "turn_deg": rad_to_deg(turn)})
		segment_ranges[nm] = Vector2(s_h, s_h + length)
		if (typ != "road" and typ != "ramp") or seg.get("tunnel", false):
			features.append({"type": "tunnel" if typ == "road" else typ, "name": nm, "s0": s_h, "s1": s_h + length})
		var acc := 0.0
		for j in n:
			var w := _ease_w((j + 0.5) / n)
			var wt := _turn_w((j + 0.5) / n)
			acc += w
			var k := k_peak * wt
			yaw += k * ds
			px += -sin(yaw) * ds
			pz += -cos(yaw) * ds
			var u := float(j + 1) / n
			if typ == "ramp":
				h = h_start + climb * u * u      # kicker: slope grows to 2*climb/length at the lip
			elif typ == "gap":
				# Virtual path over the gap: leaves the lip at its slope and meets the landing.
				h = h_start + last_slope * length * u + (climb - last_slope * length) * u * u
			else:
				h += climb / n
			s_h += ds
			var b := clampf(k * bank_gain, -max_bank, max_bank)
			if absf(k) > 0.00001:
				b += signf(k) * extra * wt
			b += roll_offset + roll * (acc / wsum)
			push.call(Vector3(px, h, pz), Vector3.ZERO, Vector3.ZERO, 2 if nosmooth else 0, b, f, s_h)
		roll_offset += roll
		if typ == "ramp":
			last_slope = 2.0 * climb / length
		elif typ == "gap":
			last_slope = (2.0 * climb - last_slope * length) / length
		else:
			last_slope = climb / length

	# Smooth heights and bank inside each ordinary run (never across a loop).
	var count := P.size()
	var heights := PackedFloat32Array()
	heights.resize(count)
	for i in count:
		heights[i] = P[i].y
	var a := 0
	while a < count:
		if special[a] != 0:
			a += 1
			continue
		var b := a
		while b + 1 < count and special[b + 1] == 0:
			b += 1
		_smooth_run(heights, a, b, 30, true)
		_smooth_run(heights, a, b, 30, true)
		_smooth_run(bk, a, b, 18)
		_smooth_run(bk, a, b, 18)
		a = b + 1

	pts.resize(count); dist.resize(count); bank = bk; flags = fl
	for i in count:
		pts[i] = Vector3(P[i].x, heights[i], P[i].z) if special[i] == 0 else P[i]
	# Ramps: also list them as features so the HUD and markers know about them.
	dist[0] = 0.0
	for i in range(1, count):
		dist[i] = dist[i - 1] + pts[i].distance_to(pts[i - 1])
	var start_idx := 0
	for i in count:
		if sh[i] <= 0.0:
			start_idx = i
	var shift := dist[start_idx] - sh[start_idx]
	var finish_idx := count - 1
	for i in count:
		dist[i] -= shift
		if sh[i] <= finish_h:
			finish_idx = i
	finish_s = dist[finish_idx]
	begin_s = dist[0]
	end_s = dist[count - 1]
	for t in turn_list:
		t["s0"] = _h_to_s(sh, t["s0"]); t["s1"] = _h_to_s(sh, t["s1"])
	for f in features:
		f["s0"] = _h_to_s(sh, f["s0"]); f["s1"] = _h_to_s(sh, f["s1"])
	for key in segment_ranges.keys():
		var r: Vector2 = segment_ranges[key]
		segment_ranges[key] = Vector2(_h_to_s(sh, r.x), _h_to_s(sh, r.y))
	runout_end_s = segment_ranges[finish_seg].y if segment_ranges.has(finish_seg) else end_s

	# Frames
	fwds.resize(count); rights.resize(count); ups.resize(count)
	min_height = INF
	for i in count:
		if special[i] == 1:
			fwds[i] = SF[i]
			ups[i] = SU[i]
			rights[i] = SF[i].cross(SU[i]).normalized()
		else:
			var fwd := (pts[mini(i + 1, count - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var r0 := fwd.cross(Vector3.UP).normalized()
			var u0 := r0.cross(fwd).normalized()
			var roll_r := -deg_to_rad(bank[i])
			fwds[i] = fwd
			rights[i] = r0.rotated(fwd, roll_r)
			ups[i] = u0.rotated(fwd, roll_r)
		min_height = minf(min_height, pts[i].y)
	# Curvatures from the frames.
	curv.resize(count); vcurv.resize(count)
	for i in count:
		var i0 := maxi(i - 2, 0)
		var i1 := mini(i + 2, count - 1)
		var dsx := maxf(dist[i1] - dist[i0], 0.01)
		var df := fwds[i1] - fwds[i0]
		curv[i] = df.dot(-rights[i]) / dsx
		vcurv[i] = -df.dot(ups[i]) / dsx
	_build_geometry()


static func _ease_w(u: float) -> float:
	return smoothstep(0.0, RAMP, u) * (1.0 - smoothstep(1.0 - RAMP, 1.0, u))


static func _turn_w(u: float) -> float:
	return smoothstep(0.0, TURN_RAMP, u) * (1.0 - smoothstep(1.0 - TURN_RAMP, 1.0, u))


static func _smooth_run(arr: PackedFloat32Array, a: int, b: int, radius: int, pin_ends := false) -> void:
	var src := arr.slice(a, b + 1)
	var n := src.size()
	# pin_ends: smooth only the wobble around the straight line between the run's two ends, so
	# the run still meets the ramp, gap or loop next to it at the same height (a plain box
	# filter pulled a climbing run's end down and left a step at the first kicker).
	var y0 := src[0]
	var y1 := src[n - 1]
	if pin_ends:
		for i in n:
			src[i] -= lerpf(y0, y1, float(i) / maxf(n - 1, 1))
	for i in n:
		var acc := 0.0
		for j in range(i - radius, i + radius + 1):
			if not pin_ends:
				acc += src[clampi(j, 0, n - 1)]
			elif j < 0:
				acc -= src[mini(-j, n - 1)]          # odd mirror: the wobble cancels at the end
			elif j > n - 1:
				acc -= src[maxi(2 * (n - 1) - j, 0)]
			else:
				acc += src[j]
		arr[a + i] = acc / (2 * radius + 1)
		if pin_ends:
			arr[a + i] += lerpf(y0, y1, float(i) / maxf(n - 1, 1))


func _h_to_s(sh: PackedFloat32Array, value: float) -> float:
	var i := clampi(sh.bsearch(value), 0, sh.size() - 1)
	return dist[i] + (value - sh[i])


# ---------------------------------------------------------------- queries

func index_for_s(s: float) -> int:
	return clampi(dist.bsearch(s) - 1, 0, dist.size() - 2)


func frame_at_s(s: float) -> Frame:
	var i := index_for_s(s)
	var d0 := dist[i]
	var d1 := dist[i + 1]
	var t := clampf((s - d0) / maxf(d1 - d0, 0.001), 0.0, 1.0)
	var f := Frame.new()
	f.i = i
	f.s = s
	f.pos = pts[i].lerp(pts[i + 1], t)
	if s < d0 or s > d1:
		f.pos = pts[i] + fwds[i] * (s - d0)
	f.fwd = fwds[i].lerp(fwds[i + 1], t).normalized()
	f.up = ups[i].lerp(ups[i + 1], t).normalized()
	f.right = f.fwd.cross(f.up).normalized()
	f.up = f.right.cross(f.fwd).normalized()
	f.flags = flags[i] if t < 0.5 else flags[i + 1]
	return f


func curvature_at(s: float) -> float:
	return curv[index_for_s(s)]


func vcurvature_at(s: float) -> float:
	return vcurv[index_for_s(s)]


func flags_at(s: float) -> int:
	return flags[index_for_s(s)]


func has_surface(s: float) -> bool:
	return s >= begin_s and s <= end_s and (flags_at(s) & F_GAP) == 0


func project(p: Vector3, hint: int) -> Frame:
	var n := pts.size()
	var best := clampi(hint, 0, n - 1)
	var best_d := pts[best].distance_squared_to(p)
	var lo := maxi(0, best - 40)
	var hi := mini(n - 1, best + 40)
	for _pass in 6:
		var moved := false
		for i in range(lo, hi + 1):
			var d := pts[i].distance_squared_to(p)
			if d < best_d:
				best_d = d
				best = i
		if best == lo and lo > 0:
			hi = lo; lo = maxi(0, lo - 80); moved = true
		elif best == hi and hi < n - 1:
			lo = hi; hi = mini(n - 1, hi + 80); moved = true
		if not moved:
			break
	var s := dist[best] + (p - pts[best]).dot(fwds[best])
	var f := frame_at_s(s)
	f.x = (p - f.pos).dot(f.right)
	f.h = (p - f.pos).dot(f.up)
	return f


func world_point(s: float, x: float, hh: float = 0.0) -> Vector3:
	var f := frame_at_s(s)
	return f.pos + f.right * x + f.up * hh


func features_of(typ: String) -> Array:
	return features.filter(func(f): return f["type"] == typ)


# ------------------------------------------------------------ racing line

var _rl_spacing := 20.0
var _rl_begin := 0.0
var _rl_x := PackedFloat32Array()

## Minimum-curvature line in track space: minimise (k - x'')^2 inside +-limit.
## Cached in user:// and optionally shipped in res://data/ so it is only solved once.
func compute_racing_line(limit: float, spacing: float = 20.0) -> void:
	_rl_spacing = spacing
	_rl_begin = begin_s
	var key := "%s_%d_%d" % [layout_key, roundi(limit * 100.0), roundi(spacing)]
	for path in ["res://data/racing_line_%s.bin" % key, "user://racing_line_%s.bin" % key]:
		if FileAccess.file_exists(path):
			var fa := FileAccess.open(path, FileAccess.READ)
			var data = fa.get_var()
			if data is PackedFloat32Array and (data as PackedFloat32Array).size() > 10:
				_rl_x = data
				return
	var m := int((end_s - begin_s) / spacing) + 1
	var k := PackedFloat32Array(); k.resize(m)
	var lim := PackedFloat32Array(); lim.resize(m)
	for i in m:
		var s0 := begin_s + i * spacing
		var acc := 0.0
		for d in [-0.4, -0.2, 0.0, 0.2, 0.4]:
			acc += curvature_at(s0 + d * spacing)
		k[i] = acc / 5.0
		var fl := flags_at(s0)
		lim[i] = 1.5 if (fl & (F_GAP | F_LOOP | F_MAGNET)) != 0 else limit
	# Coarse-to-fine Gauss-Seidel.
	var x := PackedFloat32Array(); x.resize(m)
	for level in [4, 2, 1]:
		var stride: int = level
		var ds2 := pow(spacing * stride, 2.0)
		var iters := 1500 if stride > 1 else 900
		for _it in iters:
			var i := 2 * stride
			while i < m - 2 * stride:
				var xn := (4.0 * (x[i - stride] + x[i + stride]) - x[i - 2 * stride] - x[i + 2 * stride]
					+ ds2 * (k[i - stride] - 2.0 * k[i] + k[i + stride])) / 6.0
				x[i] = clampf(lerpf(x[i], xn, 0.9), -lim[i], lim[i])
				i += stride
		if stride > 1:   # fill in the skipped points before the finer pass
			var i2 := 0
			while i2 + stride < m:
				for j in range(1, stride):
					x[i2 + j] = lerpf(x[i2], x[i2 + stride], float(j) / stride)
				i2 += stride
	_rl_x = x
	var fw := FileAccess.open("user://racing_line_%s.bin" % key, FileAccess.WRITE)
	if fw:
		fw.store_var(_rl_x)


func racing_line_key(limit: float, spacing: float = 20.0) -> String:
	return "%s_%d_%d" % [layout_key, roundi(limit * 100.0), roundi(spacing)]


func racing_x(s: float) -> float:
	if _rl_x.is_empty():
		return 0.0
	var f := (s - _rl_begin) / _rl_spacing
	var i := clampi(floori(f), 0, _rl_x.size() - 2)
	return lerpf(_rl_x[i], _rl_x[i + 1], clampf(f - i, 0.0, 1.0))


## Curvature of a lateral line x(s) in track space (+ = left): k - x''.
func line_curvature(s: float, xf: Callable, d: float = 20.0) -> float:
	var x0: float = xf.call(s - d)
	var x1: float = xf.call(s)
	var x2: float = xf.call(s + d)
	var k := curvature_at(s)
	return k / maxf(1.0 + k * x1, 0.2) - (x0 - 2.0 * x1 + x2) / (d * d)


# --------------------------------------------------------------- geometry

func _build_geometry() -> void:
	road_material = ShaderMaterial.new()
	road_material.shader = load("res://scripts/road.gdshader")
	road_material.set_shader_parameter("half_width", half_width)
	road_material.set_shader_parameter("finish_s", finish_s)

	var slab_mat := StandardMaterial3D.new()
	slab_mat.albedo_color = Color(0.06, 0.065, 0.08)
	# Matte: at the top of a loop the deck's underside faces the sky and is seen edge-on, and
	# a metallic finish mirrored the sky there as a bright teal-green band.
	slab_mat.roughness = 0.9
	slab_mat.metallic = 0.0
	slab_mat.metallic_specular = 0.2
	slab_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.10, 0.12, 0.16)
	wall_mat.metallic = 0.6
	wall_mat.roughness = 0.25
	wall_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	wall_strip_material = StandardMaterial3D.new()
	wall_strip_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wall_strip_material.vertex_color_use_as_albedo = true
	wall_strip_material.albedo_color = Color(0.25, 0.9, 1.0)
	wall_strip_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var tunnel_mat := StandardMaterial3D.new()
	tunnel_mat.disable_receive_shadows = true
	tunnel_mat.albedo_color = Color(0.05, 0.055, 0.07)
	tunnel_mat.roughness = 0.5
	tunnel_mat.metallic = 0.3
	tunnel_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	tunnel_light_material = StandardMaterial3D.new()
	tunnel_light_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tunnel_light_material.albedo_color = Color(1.0, 0.6, 0.2)
	tunnel_light_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var n := pts.size()
	var i := 0
	while i < n - 1:
		if (flags[i] & F_GAP) != 0:
			i += 1
			continue
		var stop := i
		while stop < n - 1 and stop - i < 120 and (flags[stop + 1] & F_GAP) == 0:
			stop += 1
		if stop == i:
			i += 1
			continue
		var mesh := ArrayMesh.new()
		_add_road_surface(mesh, i, stop, road_material)
		_add_slab(mesh, i, stop, slab_mat)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		add_child(mi)
		i = stop
	# Tunnels
	# Open edges everywhere else (R03-B): no raised wall, the reactive field (EdgeField) shows
	# the limit. Tunnels keep their walls, which carry the roof.
	for f in features_of("tunnel"):
		var ta := index_for_s(f["s0"])
		var tb := index_for_s(f["s1"])
		var wm := ArrayMesh.new()
		_add_walls(wm, ta, tb, wall_mat)
		_add_wall_strips(wm, ta, tb, wall_strip_material)
		var wmi := MeshInstance3D.new()
		wmi.mesh = wm
		add_child(wmi)
		_add_tunnel(ta, tb, tunnel_mat)


## True where the deck edge is open (no wall): everywhere but tunnels and gaps.
func is_open_edge(s_at: float) -> bool:
	var i := index_for_s(s_at)
	return (flags[i] & (F_TUNNEL | F_GAP)) == 0


func _edge_color(i: int) -> Color:
	return Color(1.0, 0.3, 0.9) if (flags[i] & F_MAGNET) != 0 else Color(0.3, 0.9, 1.0)


func _add_road_surface(mesh: ArrayMesh, a: int, b: int, mat: Material) -> void:
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array()
	var col := PackedColorArray(); var idx := PackedInt32Array()
	# ROAD_COLS strips across the width: where the road rolls (twists, bank changes) a quad
	# spanning the whole width is not flat, and its two triangles showed as a sawtooth crease.
	var cols := ROAD_COLS
	for i in range(a, b + 1):
		var c := pts[i]; var r := rights[i]; var u := ups[i]
		var ec := _edge_color(i)
		for q in cols + 1:
			var x := lerpf(-half_width, half_width, float(q) / cols)
			v.append(c + r * x); nn.append(u); uv.append(Vector2(x, dist[i])); col.append(ec)
	var row := cols + 1
	for k in (b - a):
		var o := k * row
		for q in cols:
			idx.append_array([o + q, o + row + q, o + q + 1, o + q + 1, o + row + q, o + row + q + 1])
	_commit(mesh, v, nn, uv, idx, mat, col)


func _add_slab(mesh: ArrayMesh, a: int, b: int, mat: Material) -> void:
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	var depth := 0.9
	# The slab runs SHOULDER m past each road edge. Outside the field wall it has a top, so the
	# beat lights stand on the deck instead of hanging over the drop.
	var lip := SHOULDER
	var wall_out := half_width + 0.5
	for i in range(a, b + 1):
		var c := pts[i]; var r := rights[i]; var u := ups[i]
		var hl := half_width + lip
		var tl := c - r * hl; var tr := c + r * hl
		var bl := tl - u * depth; var br := tr - u * depth
		var wl := c - r * wall_out; var wr := c + r * wall_out
		v.append_array([tl, bl, tr, br, bl, br, wl, tl, tr, wr])
		nn.append_array([-r, -r, r, r, -u, -u, u, u, u, u])
		for _q in 10:
			uv.append(Vector2.ZERO)
	for k in (b - a):
		var o := k * 10
		var p := o + 10
		idx.append_array([o, o + 1, p, p, o + 1, p + 1])
		idx.append_array([o + 2, p + 2, o + 3, o + 3, p + 2, p + 3])
		idx.append_array([o + 4, p + 4, o + 5, o + 5, p + 4, p + 5])
		# Shoulder tops (left: wall foot to outer edge, right: outer edge to wall foot).
		idx.append_array([o + 7, p + 7, o + 6, o + 6, p + 7, p + 6])
		idx.append_array([o + 8, p + 8, o + 9, o + 9, p + 8, p + 9])
	_commit(mesh, v, nn, uv, idx, mat)


func _add_walls(mesh: ArrayMesh, a: int, b: int, mat: Material) -> void:
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	var thick := 0.5
	for i in range(a, b + 1):
		var c := pts[i]; var r := rights[i]; var u := ups[i]
		for side in [-1.0, 1.0]:
			var inner_b: Vector3 = c + r * (half_width * side)
			var inner_t: Vector3 = inner_b + u * WALL_HEIGHT
			var outer_t: Vector3 = c + r * ((half_width + thick) * side) + u * WALL_HEIGHT
			var outer_b: Vector3 = outer_t - u * WALL_HEIGHT
			var n_in: Vector3 = -r * side
			v.append_array([inner_b, inner_t, inner_t, outer_t, outer_t, outer_b])
			nn.append_array([n_in, n_in, u, u, -n_in, -n_in])
			for _q in 6:
				uv.append(Vector2.ZERO)
	for k in (b - a):
		for sidx in 2:
			var o := k * 12 + sidx * 6
			var p := o + 12
			for pair in [[0, 1], [2, 3], [4, 5]]:
				idx.append_array([o + pair[0], o + pair[1], p + pair[0], p + pair[0], o + pair[1], p + pair[1]])
	_commit(mesh, v, nn, uv, idx, mat)


func _add_wall_strips(mesh: ArrayMesh, a: int, b: int, mat: Material) -> void:
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array()
	var col := PackedColorArray(); var idx := PackedInt32Array()
	var height := WALL_HEIGHT + 0.03
	var w := 0.16
	for i in range(a, b + 1):
		var c := pts[i]; var r := rights[i]; var u := ups[i]
		var ec := _edge_color(i)
		for side in [-1.0, 1.0]:
			var e: Vector3 = c + r * ((half_width + 0.05) * side) + u * height
			v.append_array([e - r * w, e + r * w])
			nn.append_array([u, u])
			uv.append_array([Vector2.ZERO, Vector2.ZERO])
			col.append_array([ec, ec])
	for k in (b - a):
		for sidx in 2:
			var o := k * 4 + sidx * 2
			var p := o + 4
			idx.append_array([o, p, o + 1, o + 1, p, p + 1])
	_commit(mesh, v, nn, uv, idx, mat, col)


func _add_tunnel(a: int, b: int, mat: Material) -> void:
	var mesh := ArrayMesh.new()
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array()
	# Cross-section: wall top left -> roof left -> roof right -> wall top right (an angular arch).
	var prof := [Vector2(-half_width - 0.5, WALL_HEIGHT), Vector2(-half_width - 0.5, TUNNEL_HEIGHT - 2.0),
		Vector2(-half_width + 3.0, TUNNEL_HEIGHT), Vector2(half_width - 3.0, TUNNEL_HEIGHT),
		Vector2(half_width + 0.5, TUNNEL_HEIGHT - 2.0), Vector2(half_width + 0.5, WALL_HEIGHT)]
	var np := prof.size()
	for i in range(a, b + 1):
		for q in np:
			var pp: Vector2 = prof[q]
			v.append(pts[i] + rights[i] * pp.x + ups[i] * pp.y)
			nn.append(-(rights[i] * pp.x + ups[i] * (pp.y - 3.0)).normalized())
			uv.append(Vector2.ZERO)
	for k in (b - a):
		for q in np - 1:
			var o := k * np + q
			var p := o + np
			idx.append_array([o, p, o + 1, o + 1, p, p + 1])
	_commit(mesh, v, nn, uv, idx, mat)
	# Roof light bars every 16 m.
	var lv := PackedVector3Array(); var ln := PackedVector3Array(); var luv := PackedVector2Array(); var lidx := PackedInt32Array()
	var s := dist[a] + 4.0
	var q2 := 0
	while s < dist[b] - 2.0:
		var f := frame_at_s(s)
		var c := f.pos + f.up * (TUNNEL_HEIGHT - 0.05)
		var hw := half_width - 3.5
		lv.append_array([c - f.right * hw - f.fwd * 0.6, c + f.right * hw - f.fwd * 0.6, c - f.right * hw + f.fwd * 0.6, c + f.right * hw + f.fwd * 0.6])
		for _z in 4:
			ln.append(-f.up); luv.append(Vector2.ZERO)
		var o := q2 * 4
		lidx.append_array([o, o + 2, o + 1, o + 1, o + 2, o + 3])
		q2 += 1
		s += 16.0
	if q2 > 0:
		_commit(mesh, lv, ln, luv, lidx, tunnel_light_material)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _commit(mesh: ArrayMesh, v: PackedVector3Array, nn: PackedVector3Array, uv: PackedVector2Array,
		idx: PackedInt32Array, mat: Material, col: PackedColorArray = PackedColorArray()) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nn
	arrays[Mesh.ARRAY_TEX_UV] = uv
	if col.size() == v.size():
		arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_INDEX] = idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
