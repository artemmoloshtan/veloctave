class_name EngineFx
extends Node3D
## The hot end of the engines: a short jet and a soft halo at each nozzle, plus (player only)
## a warm light that falls on the road behind. The jet is kept short on purpose: it is rigid
## along the hull, while the trail follows the path, so a long jet would split from the
## trail in a hard turn and read as a second exhaust. Length and heat on boost come from
## the trail instead. Child of the craft's visual, so it banks and
## pitches with the hull.

var flames: Array[MeshInstance3D] = []
var flame_mats: Array[ShaderMaterial] = []
var glows: Array[MeshInstance3D] = []
var light: OmniLight3D
var base_len := 0.9
var boost_len := 1.5
var _thr := 0.0
var _boost := 0.0
var _kick := -1.0        # time since a boost fired (the ignition kick), < 0 when idle
var _pulse := -1.0       # time since a charge was gained (two soft throbs), < 0 when idle

static var _glow_tex: GradientTexture2D


static func glow_tex() -> GradientTexture2D:
	if _glow_tex == null:
		var g := Gradient.new()
		# A halo ring, not a disc: the dark centre of the nozzle stays visible.
		g.offsets = PackedFloat32Array([0.0, 0.22, 0.34, 0.5, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
		_glow_tex = GradientTexture2D.new()
		_glow_tex.gradient = g
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(1.0, 0.5)
		_glow_tex.width = 128
		_glow_tex.height = 128
	return _glow_tex


## hot/mid: flame colours. with_light: a warm OmniLight behind the engines.
func setup(hot: Color, mid: Color, glow_col: Color, with_light: bool, scale_k := 1.0) -> void:
	var shader: Shader = load("res://scripts/engine_flame.gdshader")
	var i := 0
	for off in [CraftModel.NOZZLE_L, CraftModel.NOZZLE_R]:
		var q := QuadMesh.new()
		q.size = Vector2(2, 1)
		q.custom_aabb = AABB(Vector3(-2, -2, -1), Vector3(4, 4, 10))
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("hot", hot)
		m.set_shader_parameter("mid", mid)
		m.set_shader_parameter("seed", float(i) * 3.7)
		m.set_shader_parameter("radius", 0.3 * scale_k)
		m.set_shader_parameter("noise_tex", CraftTrails.noise_tex())
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = off + Vector3(0, 0, 0.04)
		add_child(mi)
		flames.append(mi)
		flame_mats.append(m)
		# The plume seen from behind: a stack of soft discs (see engine_plume.gdshader).
		var pm := ShaderMaterial.new()
		pm.shader = load("res://scripts/engine_plume.gdshader")
		pm.set_shader_parameter("hot", hot)
		pm.set_shader_parameter("mid", mid)
		pm.set_shader_parameter("seed", float(i) * 3.7)
		pm.set_shader_parameter("radius", 0.3 * scale_k)
		pm.set_shader_parameter("noise_tex", CraftTrails.noise_tex())
		var pmi := MeshInstance3D.new()
		pmi.mesh = _plume_mesh(7)
		pmi.material_override = pm
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pmi.position = mi.position
		add_child(pmi)
		flame_mats.append(pm)
		var gq := QuadMesh.new()
		gq.size = Vector2(1.15, 1.15) * scale_k
		var am := StandardMaterial3D.new()
		am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		am.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		am.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		am.albedo_texture = glow_tex()
		am.albedo_color = glow_col
		am.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		am.cull_mode = BaseMaterial3D.CULL_DISABLED
		am.disable_receive_shadows = true
		# The halo is a flat camera-facing card up to 2 m across: leaning hard, the lower
		# engine's card cuts into the road, which showed as a straight line under the nozzle.
		# Fading it out near anything behind it removes that edge.
		am.proximity_fade_enabled = true
		am.proximity_fade_distance = 0.9
		var s := MeshInstance3D.new()
		s.mesh = gq
		s.material_override = am
		s.position = off + Vector3(0, 0, 0.12)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(s)
		glows.append(s)
		i += 1
	if with_light:
		light = OmniLight3D.new()
		light.light_color = Color(1.0, 0.55, 0.22)
		light.omni_range = 7.0
		light.omni_attenuation = 1.6
		light.shadow_enabled = false
		light.position = Vector3(0, 0.1, 3.6)
		add_child(light)


## n quads stacked at the origin; UV2.x carries each one's place along the plume.
static func _plume_mesh(n: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for k in n:
		var t := float(k) / float(n - 1)
		for c in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			v.append(Vector3(c.x, c.y, 0.0))
			uv.append(c + Vector2(0.5, 0.5))
			uv2.append(Vector2(t, 0.0))
		var o := k * 4
		idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = AABB(Vector3(-2, -2, -1), Vector3(4, 4, 10))
	return m


## Boost ignition: the flame overshoots, the halos flare and the light flashes, then all of it
## settles into the steady boost glow (replaces the old shockwave ring).
func kick() -> void:
	_kick = 0.0


## A charge gained: the engines throb softly twice (replaces the old sparkle bubbles).
func pulse() -> void:
	_pulse = 0.0


func update(dt: float, throttle: float, boosting: bool, dim := 1.0) -> void:
	_thr = lerpf(_thr, throttle, 1.0 - exp(-dt * 10.0))
	_boost = move_toward(_boost, 1.0 if boosting else 0.0, dt * (6.0 if boosting else 2.5))
	var kick_k := 0.0
	if _kick >= 0.0:
		_kick += dt
		# Fast rise (40 ms), then an exponential settle over about 0.4 s.
		kick_k = clampf(_kick / 0.04, 0.0, 1.0) * exp(-maxf(_kick - 0.04, 0.0) / 0.16)
		if _kick > 0.9:
			_kick = -1.0
	var pulse_k := 0.0
	if _pulse >= 0.0:
		_pulse += dt
		# Two soft throbs, 0.22 s apart, the second a little weaker.
		pulse_k = exp(-pow((_pulse - 0.09) / 0.06, 2.0)) + 0.7 * exp(-pow((_pulse - 0.31) / 0.07, 2.0))
		if _pulse > 0.6:
			_pulse = -1.0
	var t := Time.get_ticks_msec() * 0.001
	for k in flame_mats.size():
		var m := flame_mats[k]
		var flick := 1.0 + 0.06 * sin(t * 53.0 + k * 2.1) + 0.04 * sin(t * 31.0 + k)
		var ln := lerpf(lerpf(0.45, base_len, _thr), boost_len, _boost)
		ln *= 1.0 + 0.7 * kick_k + 0.18 * pulse_k
		m.set_shader_parameter("len", ln * flick)
		m.set_shader_parameter("throttle", clampf((_thr + 0.5 * kick_k + 0.35 * pulse_k) * dim, 0.0, 1.5))
		m.set_shader_parameter("boost", clampf(_boost + kick_k, 0.0, 1.0))
	for s in glows:
		var am := s.material_override as StandardMaterial3D
		am.albedo_color.a = clampf((0.12 + 0.2 * _thr + 0.5 * _boost + 0.5 * kick_k + 0.3 * pulse_k) * dim, 0.0, 1.0)
		s.scale = Vector3.ONE * (1.0 + 0.35 * _boost + 0.55 * kick_k + 0.22 * pulse_k)
	if light:
		light.light_energy = (0.6 + 1.4 * _thr + 2.0 * _boost + 4.0 * kick_k + 1.2 * pulse_k) * dim
