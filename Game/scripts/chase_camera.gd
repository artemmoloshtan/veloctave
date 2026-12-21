class_name ChaseCamera
extends Camera3D
## Low, close chase camera after Fast Fusion. It trails the direction of travel with a short lag,
## swings to the outside of a turn and rolls slightly into it, so the pod shows its flank.
## Speed reads through pull-back, speed lines and FOV widening; boost punches the FOV and
## jolts the camera back. Half the road roll on banks, all of it in loops and corkscrews.

var base_fov := 74.0
var widen_enabled := true
var reduced_motion := false
var _heading := Vector3.FORWARD
var _up := Vector3.UP
var _fov_extra := 0.0
var _shake := 0.0
var _boost_kick := 0.0
var _t := 0.0
var speed_lines: CPUParticles3D
var _lines_mat: StandardMaterial3D
var _film_t := 0.0
var blur_enabled := true
var _blur: ColorRect
var _blur_mat: ShaderMaterial
var _blur_amt := 0.0
var _focus_uv := Vector2(0.5, 0.45)
var _motion_weight := 0.0
var _boost_amount := 0.0
var _road_mat: ShaderMaterial
var embers: CPUParticles3D
var _ember_mat: StandardMaterial3D
var _swing := 0.0
var _roll := 0.0
var _punch := 0.0
var _lag := 0.0
var _was_boost := false


func setup_effects() -> void:
	# Air streaks: soft, thin, warm-white lines that rush past in a ring around the view, never
	# across the middle of the screen or the sky in front of the craft.
	speed_lines = CPUParticles3D.new()
	speed_lines.amount = 70
	speed_lines.lifetime = 0.3
	speed_lines.local_coords = true
	speed_lines.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	speed_lines.emission_ring_axis = Vector3(0, 0, 1)
	speed_lines.emission_ring_radius = 16.0
	speed_lines.emission_ring_inner_radius = 8.5
	speed_lines.emission_ring_height = 30.0
	speed_lines.position = Vector3(0.0, -1.0, -20.0)
	speed_lines.direction = Vector3(0, 0, 1)
	speed_lines.spread = 0.0
	speed_lines.gravity = Vector3.ZERO
	speed_lines.initial_velocity_min = 110.0
	speed_lines.initial_velocity_max = 150.0
	speed_lines.particle_flag_align_y = true
	speed_lines.scale_amount_min = 0.6
	speed_lines.scale_amount_max = 1.2
	speed_lines.mesh = _streak_mesh()
	_lines_mat = StandardMaterial3D.new()
	_lines_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lines_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_lines_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_lines_mat.vertex_color_use_as_albedo = true
	_lines_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_lines_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_lines_mat.disable_fog = true
	_lines_mat.albedo_color = Color(1.0, 0.95, 0.88, 0.0)
	speed_lines.material_override = _lines_mat
	speed_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	speed_lines.emitting = true
	add_child(speed_lines)
	# Motion blur: a screen-wide rect on a canvas layer just under the HUD.
	_blur_mat = ShaderMaterial.new()
	_blur_mat.shader = load("res://scripts/motion_blur.gdshader")
	var layer := CanvasLayer.new()
	layer.layer = -10
	layer.name = "MotionBlur"
	_blur = ColorRect.new()
	_blur.material = _blur_mat
	_blur.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blur.visible = false
	layer.add_child(_blur)
	add_child(layer)
	# Embers: small hot sparks hanging in the air ahead, left behind in world space so they
	# stream past the pod; the blur turns them into short streaks.
	embers = CPUParticles3D.new()
	embers.amount = 90
	embers.lifetime = 2.2
	embers.local_coords = false
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(26, 9, 60)
	embers.position = Vector3(0, 3.0, -110)
	embers.direction = Vector3(0, 1, 0)
	embers.spread = 60.0
	embers.gravity = Vector3(0, 0.6, 0)
	embers.initial_velocity_min = 0.5
	embers.initial_velocity_max = 2.5
	embers.scale_amount_min = 0.5
	embers.scale_amount_max = 1.3
	var em := QuadMesh.new()
	em.size = Vector2(0.05, 0.05)
	embers.mesh = em
	_ember_mat = StandardMaterial3D.new()
	_ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ember_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ember_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_ember_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_ember_mat.albedo_texture = _glow_dot()
	_ember_mat.albedo_color = Color(1.0, 0.4, 0.22, 0.0)
	_ember_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	embers.material_override = _ember_mat
	var cr := Gradient.new()
	cr.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	cr.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	embers.color_ramp = cr
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(embers)


## Two crossed strips, 6 m long and 4 cm wide, bright in the middle and fading at both ends.
static func _streak_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var L := 3.0
	var W := 0.02
	for axis in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		var ys := [-L, -L * 0.3, L * 0.3, L]
		var al := [0.0, 1.0, 1.0, 0.0]
		for k in 3:
			var a0 := Color(1, 1, 1, al[k])
			var a1 := Color(1, 1, 1, al[k + 1])
			var p0: Vector3 = axis * -W + Vector3(0, ys[k], 0)
			var p1: Vector3 = axis * W + Vector3(0, ys[k], 0)
			var p2: Vector3 = axis * W + Vector3(0, ys[k + 1], 0)
			var p3: Vector3 = axis * -W + Vector3(0, ys[k + 1], 0)
			for pc in [[p0, a0], [p1, a0], [p2, a1], [p0, a0], [p2, a1], [p3, a1]]:
				st.set_color(pc[1])
				st.add_vertex(pc[0])
	return st.commit()


func snap(craft: PlayerCraft) -> void:
	calm()
	_focus_uv = Vector2(0.5, 0.45)
	_heading = craft.heading
	_up = _road_up(craft.frame.up)
	_fov_extra = 0.0
	_shake = 0.0
	_swing = 0.0
	_roll = 0.0
	_punch = 0.0
	_lag = 0.0
	_boost_kick = 0.0
	_place(craft.pos, craft.speed)
	reset_physics_interpolation()


## Soft round dot for the embers.
static func _glow_dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 32
	t.height = 32
	return t


## Menus and the hangar: no blur, no embers.
func calm() -> void:
	_motion_weight = 0.0
	_boost_amount = 0.0
	if _road_mat:
		_road_mat.set_shader_parameter("travel_m", 0.0)
		_road_mat.set_shader_parameter("pod_light", Vector4.ZERO)
		_road_mat.set_shader_parameter("seam_amount", 0.0)
	_blur_amt = 0.0
	if _blur:
		_blur.visible = false
	if embers:
		embers.emitting = false


func shake(amount: float) -> void:
	if not reduced_motion:
		_shake = maxf(_shake, amount)


## On gentle banks, take half the road roll; when the road goes steep or upside down, follow it fully.
func _road_up(track_up: Vector3) -> Vector3:
	if track_up.dot(Vector3.UP) > 0.6:
		return Vector3.UP.lerp(track_up, 0.5).normalized()
	return track_up


func follow(craft: PlayerCraft, dt: float) -> void:
	_t += dt
	var rm := reduced_motion
	# Fast Fusion style: the camera trails the direction of travel with a little lag, so in a
	# turn the pod swings across the frame and shows its flank, then the view catches up.
	var dir := craft.heading
	var vflat := craft.vel - craft.frame.up * craft.vel.dot(craft.frame.up)
	if vflat.length() > 15.0:
		dir = craft.heading.slerp(vflat.normalized(), 0.6 if craft.heading.dot(vflat.normalized()) > 0.0 else 1.0)
	if not craft.grounded:
		dir = craft.heading
	_heading = _heading.slerp(dir.normalized(), 1.0 - exp(-dt * (6.5 if not rm else 4.5))).normalized()
	var want_up := _road_up(craft.frame.up)
	_up = _up.slerp(want_up, 1.0 - exp(-dt * 6.0)).normalized()
	# Swing out and roll into the turn. ang_vel > 0 turns left.
	var turn := clampf(craft.ang_vel / 1.2, -1.0, 1.0) * clampf(craft.speed / 60.0, 0.0, 1.0)
	_swing = lerpf(_swing, turn, 1.0 - exp(-dt * 3.0))
	_roll = lerpf(_roll, (0.0 if rm else turn * 0.11), 1.0 - exp(-dt * 4.0))
	# Speed: pull back, lower, widen. Boost: a hard FOV punch that eases off, a jolt back.
	var sp := clampf((craft.speed - 40.0) / 55.0, 0.0, 1.0)
	var widen := sp * 9.0 if widen_enabled and not rm else 0.0
	_fov_extra = lerpf(_fov_extra, widen, 1.0 - exp(-dt * 1.6))
	var boosting := (craft.boost_t > 0.0 or craft.pad_t > 0.0) and widen_enabled and not rm
	if boosting and not _was_boost:
		_punch = 1.0
		shake(0.5)
	_was_boost = boosting
	_punch = maxf(0.0, _punch - dt * 1.6)
	_boost_kick = lerpf(_boost_kick, (4.5 if boosting else 0.0) + _punch * 4.0, 1.0 - exp(-dt * (9.0 if boosting else 2.5)))
	_lag = lerpf(_lag, (0.5 if boosting else 0.0) + _punch * 0.6, 1.0 - exp(-dt * 5.0))
	_shake = maxf(0.0, _shake - dt * 2.5)
	if craft.speed > 88.0 and not rm:
		_shake = maxf(_shake, (craft.speed - 88.0) * 0.005)
	if craft.wall_contact and not rm:
		_shake = maxf(_shake, 0.35)
	_place(craft.pos, craft.speed)
	_update_motion(craft, dt)
	_update_lines(craft.speed, dt)
	if embers:
		embers.visible = not rm
	if embers and embers.emitting == rm:
		embers.emitting = not rm
	if speed_lines:
		speed_lines.visible = not rm


func _update_motion(craft: PlayerCraft, dt: float) -> void:
	_road_mat = craft.track.road_material
	var active := blur_enabled and not reduced_motion
	var thrust := craft.boost_t > 0.0 or craft.pad_t > 0.0
	_boost_amount = lerpf(_boost_amount, 1.0 if thrust else 0.0, 1.0-exp(-dt*12.0))
	if _road_mat:
		var yaw := atan2(craft.heading.dot(craft.frame.right), craft.heading.dot(craft.frame.fwd))
		var heat := (0.12 + 0.36 * craft.throttle_in + 0.52 * _boost_amount) if craft.grounded and craft.visible else 0.0
		heat *= 1.0 - smoothstep(1.0, 3.0, craft.h)
		_road_mat.set_shader_parameter("pod_light", Vector4(craft.x, craft.s, yaw, heat))
		_road_mat.set_shader_parameter("seam_amount", smoothstep(10.0, 34.0, absf(craft.forward_speed)))
		var shutter := clampf(absf(craft.forward_speed)/120.0, 0.0, 1.1)
		_road_mat.set_shader_parameter("travel_m", shutter if active else 0.0)
	if not active or not _blur_mat:
		_motion_weight = 0.0
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		_motion_weight = 0.0
		return
	var ahead := craft.track.frame_at_s(craft.s + clampf(craft.speed * 0.46, 26.0, 48.0))
	var valid := craft.grounded and not is_position_behind(ahead.pos) and ahead.fwd.dot(_heading) > 0.45
	if valid:
		var aim := unproject_position(ahead.pos) / vp
		valid = aim.is_finite() and Rect2(0.06,0.06,0.88,0.88).has_point(aim)
		if valid:
			_focus_uv = _focus_uv.lerp(aim.clamp(Vector2(0.26,0.23),Vector2(0.74,0.68)),1.0-exp(-dt*13.0))
	_motion_weight = lerpf(_motion_weight, 1.0 if valid else 0.0, 1.0-exp(-dt*18.0))
	var pod := unproject_position(craft.pos) / vp
	_blur_mat.set_shader_parameter("focus", _focus_uv)
	_blur_mat.set_shader_parameter("pod_uv", pod if pod.is_finite() else Vector2(0.5,0.64))


func _update_lines(spd: float, dt: float) -> void:
	if _blur_mat:
		var want := 0.0
		if blur_enabled and not reduced_motion:
			want = clampf((spd - 55.0) / 45.0, 0.0, 1.0) * 0.6 + _boost_amount * 0.4
		_blur_amt = lerpf(_blur_amt, want, 1.0 - exp(-dt / 0.13)) if want > 0.0 else 0.0
		_blur_mat.set_shader_parameter("strength", _blur_amt * _motion_weight)
		_blur.visible = _blur_amt * _motion_weight > 0.02
		_ember_mat.albedo_color.a = clampf(spd / 60.0, 0.25, 1.0) * 0.55
	if speed_lines:
		var a := clampf((spd - 70.0) / 40.0, 0.0, 1.0) * 0.22
		_lines_mat.albedo_color.a = a
		speed_lines.speed_scale = clampf(spd / 90.0, 0.3, 1.5)


func _place(target_pos: Vector3, spd: float) -> void:
	var sp := clampf((spd - 40.0) / 55.0, 0.0, 1.0)
	var dist := 6.4 + sp * 0.9 + _lag
	var height := 1.75 - sp * 0.15
	var right := _heading.cross(_up).normalized()
	var p := target_pos - _heading * dist + _up * height + right * (_swing * 0.8)
	if _shake > 0.0:
		p += Vector3(sin(_t * 61.0), sin(_t * 47.0 + 1.3), cos(_t * 53.0)) * _shake * 0.22
	var look := target_pos + _heading * 20.0 + _up * 0.95 - right * (_swing * 1.0)
	var fwd := look - p
	var up := _up.rotated(fwd.normalized(), _roll) if fwd.length() > 0.01 else _up
	if absf(fwd.normalized().dot(up)) > 0.98:
		up = _heading.cross(Vector3.RIGHT).normalized()
	global_transform = Transform3D(Basis.looking_at(fwd, up), p)
	fov = base_fov + _fov_extra + _boost_kick


## Title screen: slow cinematic shots of the rival, cycling between angles.
func film(rival: Node3D, dt: float) -> void:
	_film_t += dt
	_t += dt
	var b := rival.global_transform.basis
	var fwd := -b.z
	var up := b.y
	var shot := int(_film_t / 7.0) % 3
	var p: Vector3
	match shot:
		0:
			p = rival.global_position - fwd * 11.0 + up * 3.0 + b.x * sin(_film_t * 0.4) * 4.0
		1:
			p = rival.global_position + fwd * 14.0 + up * 1.5 + b.x * 5.0
		_:
			p = rival.global_position + b.x * 9.0 + up * 2.0 - fwd * 2.0
	global_position = global_position.lerp(p, 1.0 - exp(-dt * 3.0)) if _film_t > 0.1 else p
	var look := rival.global_position + fwd * 6.0
	var dirv := look - global_position
	if dirv.length() > 0.1:
		global_transform = Transform3D(Basis.looking_at(dirv, up.lerp(Vector3.UP, 0.5).normalized()), global_position)
	fov = 62.0
	_update_lines(0.0, dt)
