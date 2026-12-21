class_name EdgeField
extends Node3D
## R03-B reactive field on the open track edge (design doc, "R03-B · Reactive field"),
## made easier to see and bouncy.
## Always: a low cyan curtain (0.45 m) stands on both deck edges along the whole course, with
##   a bright root line, so the limit reads from far down the road. None over gaps.
## Approaching: the near side rises up to 1.4 m over the last 2.2 m of clearance, about 12 m
##   long, fading at both ends; it follows the hull.
## Impact: a cyan-white flash at the contact point and a bounce: the sheet kicks outward
##   (15 cm on a scrape, up to 60 cm on a hard hit) and jumps up, then springs back and forth
##   a few times while a ripple runs away along the edge in both directions; settled in about
##   0.9 s. The impact stays at its track position while the pod moves on. The pod itself is
##   pushed back off the field (PlayerCraft._collide_walls).
## Sliding keeps a restrained glow. A fresh flash needs the pod to pull away first.
## Steady lights soften the flash; reduced motion removes the oscillation and the ripple.

const COLS := 33           # columns per reactive ribbon
const HIT_COLS := 49
const ROWS := 4            # rows per column (bottom row fixed to the deck)
const PROX_LEN := 12.0
const HIT_LEN := 22.0
const MAX_H := 1.4
const IDLE_H := 0.45
const RISE_DIST := 2.2
const HIT_LIFE := 1.0
const WAVE_SPEED := 22.0   # m/s, ripple along the edge

var track: Track
var player: PlayerCraft
var steady_lights := false
var reduced_motion := false

var _mat: ShaderMaterial
var _curtain_mat: ShaderMaterial
var _prox: Array[MeshInstance3D] = []      # [left, right]
var _prox_h := [IDLE_H, IDLE_H]
var _scrape := [0.0, 0.0]
var _armed := [true, true]
var _hits: Array[Dictionary] = []          # pooled impact ribbons
var _hit_nodes: Array[MeshInstance3D] = []


func setup(t: Track, p: PlayerCraft) -> void:
	track = t
	player = p
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/edge_field.gdshader")
	_curtain_mat = ShaderMaterial.new()
	_curtain_mat.shader = _mat.shader
	_curtain_mat.set_shader_parameter("energy", 1.6)
	for i in 2:
		_prox.append(_new_node())
	for i in 3:
		_hit_nodes.append(_new_node())
		_hits.append({"active": false})
	player.edge_contact.connect(_on_contact)
	_build_curtain()


func _new_node() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	mi.mesh = ArrayMesh.new()
	add_child(mi)
	return mi


## The standing low curtain on both edges, in 200 m pieces so they cull.
func _build_curtain() -> void:
	var step := 4.0
	var piece := 200.0
	var s0 := -400.0
	var s_end := float(track.dist[track.dist.size() - 1])
	while s0 < s_end:
		for side: float in [-1.0, 1.0]:
			var v := PackedVector3Array()
			var col := PackedColorArray()
			var uv := PackedVector2Array()
			var uv2 := PackedVector2Array()
			var idx := PackedInt32Array()
			var cols := 0
			var s := s0
			var prev_open := false
			while s <= minf(s0 + piece, s_end) + 0.01:
				var f := track.frame_at_s(s)
				var open := track.is_open_edge(s)
				var base := f.pos + f.right * (side * (track.half_width + 0.02)) + f.up * 0.02
				var tint := track._edge_color(track.index_for_s(s))
				var a := 1.0 if open else 0.0
				for r in ROWS:
					var q := float(r) / float(ROWS - 1)
					v.append(base + f.up * (IDLE_H * q))
					col.append(Color(tint.r, tint.g, tint.b, a))
					uv.append(Vector2(s, q))
					uv2.append(Vector2(0.55, 0.0))
				if cols > 0 and (open or prev_open):
					for r in ROWS - 1:
						var o := (cols - 1) * ROWS + r
						idx.append_array([o, o + ROWS, o + 1, o + 1, o + ROWS, o + ROWS + 1])
				prev_open = open
				cols += 1
				s += step
			if idx.is_empty():
				continue
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = v
			arrays[Mesh.ARRAY_COLOR] = col
			arrays[Mesh.ARRAY_TEX_UV] = uv
			arrays[Mesh.ARRAY_TEX_UV2] = uv2
			arrays[Mesh.ARRAY_INDEX] = idx
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.material_override = _curtain_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 1400.0
			add_child(mi)
		s0 += piece


func reset() -> void:
	_prox_h = [IDLE_H, IDLE_H]
	_scrape = [0.0, 0.0]
	_armed = [true, true]
	for h in _hits:
		h["active"] = false
	for n in _prox + _hit_nodes:
		n.visible = false


func _on_contact(side: float, s_hit: float, vn: float) -> void:
	var k := 0 if side < 0.0 else 1
	if not track.is_open_edge(s_hit):
		return
	_scrape[k] = 1.0
	if not _armed[k] or vn < 0.4:
		return
	_armed[k] = false
	# Reuse the oldest impact ribbon.
	var slot := 0
	var oldest := -1.0
	for i in _hits.size():
		if not _hits[i]["active"]:
			slot = i
			break
		if float(_hits[i]["t"]) > oldest:
			oldest = float(_hits[i]["t"])
			slot = i
	var hard := clampf((vn - 1.0) / 14.0, 0.0, 1.0)
	_hits[slot] = {"active": true, "side": side, "s": s_hit, "t": 0.0,
		"bow": lerpf(0.15, 0.6, hard), "jump": lerpf(0.25, 0.7, hard), "flash": lerpf(0.6, 1.0, hard)}


## Bounce of the sheet at time t after the hit: a quick kick, then damped springing.
func _bounce(t: float) -> float:
	if t < 0.0:
		return 0.0
	var kick := smoothstep(0.0, 0.04, t)
	if reduced_motion:
		return kick * exp(-maxf(t - 0.04, 0.0) / 0.12)
	return kick * exp(-maxf(t - 0.04, 0.0) / 0.22) * cos(maxf(t - 0.04, 0.0) * TAU / 0.26)


func update(dt: float) -> void:
	if track == null or player == null or player.frame == null:
		return
	for k in 2:
		var side := -1.0 if k == 0 else 1.0
		var clear: float = player.edge_clear.x if k == 0 else player.edge_clear.y
		if clear > 0.35:
			_armed[k] = true
		var near := 1.0 - smoothstep(0.0, RISE_DIST, clear)
		var want: float = lerpf(IDLE_H, MAX_H, near)
		if not player.grounded:
			want = lerpf(IDLE_H, want, 0.6)
		_prox_h[k] = lerpf(_prox_h[k], want, 1.0 - exp(-dt * 14.0))
		_scrape[k] = maxf(0.0, _scrape[k] - dt * 3.5)
		var node := _prox[k]
		if _prox_h[k] < IDLE_H + 0.03 and _scrape[k] <= 0.0:
			node.visible = false
			continue
		node.visible = true
		var glow: float = 0.5 + 0.45 * near + 0.35 * float(_scrape[k])
		_build(node, side, player.s, PROX_LEN, COLS, _prox_h[k], glow, {})
	for i in _hits.size():
		var h: Dictionary = _hits[i]
		var node := _hit_nodes[i]
		if not h["active"]:
			node.visible = false
			continue
		h["t"] = float(h["t"]) + dt
		var t: float = h["t"]
		if t > HIT_LIFE:
			h["active"] = false
			node.visible = false
			continue
		var flash: float = float(h["flash"]) * exp(-t / (0.14 if not steady_lights else 0.35))
		if steady_lights:
			flash *= 0.45
		var k2 := 0 if float(h["side"]) < 0.0 else 1
		var height: float = maxf(float(_prox_h[k2]), lerpf(MAX_H, IDLE_H, smoothstep(0.3, HIT_LIFE, t)))
		node.visible = true
		_build(node, h["side"], h["s"], HIT_LEN, HIT_COLS, height, 0.4 * (1.0 - t / HIT_LIFE),
			{"s": h["s"], "t": t, "bow": h["bow"], "jump": h["jump"], "flash": flash})


## One ribbon: cols columns along the edge centred on s_mid, ROWS rows from the deck up.
## hit (if not empty) bounces the sheet around the hit's track position.
func _build(node: MeshInstance3D, side: float, s_mid: float, length: float, cols: int, height: float,
		glow: float, hit: Dictionary) -> void:
	var v := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var hw := track.half_width
	for j in cols:
		var u := float(j) / float(cols - 1)
		var s_at := s_mid + (u - 0.5) * length
		var f := track.frame_at_s(s_at)
		var open := 1.0 if track.is_open_edge(s_at) else 0.0
		var ends := smoothstep(0.0, 0.3, u) * smoothstep(1.0, 0.7, u)
		var a := ends * open
		var spot := 0.0
		var b := 0.0
		var up_kick := 0.0
		if not hit.is_empty():
			var dd := absf(s_at - float(hit["s"]))
			var t: float = hit["t"]
			# Ripple: the bounce reaches distance dd later and weaker.
			var delay := 0.0 if reduced_motion else dd / WAVE_SPEED
			var reach := exp(-dd * dd / 2.0) if reduced_motion else exp(-dd / 5.0)
			var bb := _bounce(t - delay) * reach
			b = float(hit["bow"]) * bb
			up_kick = float(hit["jump"]) * maxf(bb, 0.0)
			spot = float(hit["flash"]) * exp(-dd * dd / 1.2)
			a = maxf(a, open * clampf(absf(bb) * 1.5 + spot, 0.0, 1.0) * smoothstep(1.0, 0.85, absf(u - 0.5) * 2.0))
		var base := f.pos + f.right * (side * (hw + 0.02)) + f.up * 0.03
		var tint := track._edge_color(track.index_for_s(s_at))
		var hh := (height + up_kick) * open
		for r in ROWS:
			var q := float(r) / float(ROWS - 1)
			# Root fixed, bow grows with height.
			var p := base + f.up * (hh * q) + f.right * (side * b * q * q)
			v.append(p)
			col.append(Color(tint.r, tint.g, tint.b, a))
			uv.append(Vector2(s_at, q))
			uv2.append(Vector2(glow, spot))
	for j in cols - 1:
		for r in ROWS - 1:
			var o := j * ROWS + r
			idx.append_array([o, o + ROWS, o + 1, o + 1, o + ROWS, o + ROWS + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := node.mesh as ArrayMesh
	m.clear_surfaces()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.custom_aabb = AABB(v[0] - Vector3.ONE * 30.0, Vector3.ONE * 60.0)
