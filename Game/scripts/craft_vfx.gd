class_name CraftVfx
extends Node3D
## Particle effects around the player's craft, built from Godot's own particle system and
## textures generated at start-up (no imported art):
##   (engine flames and trails live in EngineFx and CraftTrails)
##   boost        the engines' ignition kick (EngineFx.kick); no ring
##   sparks       velocity-stretched sparks and a flicker of light while scraping a wall
##   impact       a bigger spark burst and flash on a hard hit
##   landing      a short burst of belly sparks scraping along the road: the wall scrape, scaled down
##   charge       the engines throb softly when energy is gained (EngineFx.pulse)
##   explosion    flash, fireball, smoke, debris, sparks and a shockwave when wrecked
## Layering several simple emitters with short lifetimes, colour ramps and scale curves is what
## makes them read as one effect.

const AMBER := Color(1.0, 0.62, 0.2)
const CYAN := Color(0.35, 0.95, 1.0)

var player: PlayerCraft
var enabled := true
var reduced_motion := false
var sparks: GPUParticles3D
var spark_light: OmniLight3D
var impact: GPUParticles3D
var landing: GPUParticles3D
var _land_t := -1.0
var _land_dur := 0.0
var boom: Node3D
var _boom_parts: Array[GPUParticles3D] = []
var _boom_light: OmniLight3D
var _boom_flash: MeshInstance3D
var _boom_t := -1.0
var _boom_ring: MeshInstance3D
var _boom_ring_mat: ShaderMaterial
var _dot_tex: Texture2D
var _puff_tex: Texture2D
var _streak_tex: Texture2D
var smoke_tint := Color(0.75, 0.72, 0.78)


func setup(p: PlayerCraft) -> void:
	player = p
	top_level = true
	_dot_tex = _make_dot()
	_puff_tex = _make_puff()
	_streak_tex = _make_streak()
	_build_sparks()
	_build_landing()
	_build_explosion()


# ------------------------------------------------------------------ textures

static func _make_dot() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.55))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t


## Soft, lumpy smoke puff: noise shaped by a radial falloff, baked once.
static func _make_puff() -> Texture2D:
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.06
	fn.fractal_octaves = 4
	fn.seed = 11
	var n := 64
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5).length() / (n * 0.5)
			var nz := fn.get_noise_2d(x, y) * 0.5 + 0.5
			var a := clampf((1.0 - d) * 1.6 - (1.0 - nz) * 0.9, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			var shade := lerpf(0.75, 1.0, nz)
			img.set_pixel(x, y, Color(shade, shade, shade, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _make_streak() -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.7, Color(1, 1, 1, 1))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0.5, 0.0)
	t.fill_to = Vector2(0.5, 1.0)
	t.width = 8
	t.height = 64
	return t


static func _ramp(points: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(points.map(func(p): return float(p[0])))
	g.colors = PackedColorArray(points.map(func(p): return p[1]))
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


static func _curve(points: Array) -> CurveTexture:
	var c := Curve.new()
	for p in points:
		c.add_point(Vector2(p[0], p[1]))
	var t := CurveTexture.new()
	t.curve = c
	return t


func _glow_mat(tex: Texture2D, additive := true, billboard := BaseMaterial3D.BILLBOARD_PARTICLES) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = billboard
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Sparks and streaks: stretched along the direction each particle travels.
func _streak_mat(gain: float = 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/streak.gdshader")
	m.set_shader_parameter("tex", _streak_tex)
	m.set_shader_parameter("boost", gain)
	return m


func _emitter(amount: int, life: float, mesh_size: Vector2, mat: Material, local := false) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = local
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
	var q := QuadMesh.new()
	q.size = mesh_size
	q.material = mat
	p.draw_pass_1 = q
	p.process_mode = Node.PROCESS_MODE_PAUSABLE
	return p


# ------------------------------------------------------------------ build

func _build_sparks() -> void:
	var pm := ParticleProcessMaterial.new()
	# Sparks live in the craft's frame (the emitter rides along with it), so they stream
	# back along the wall from the contact point the way a chasing camera sees them.
	pm.direction = Vector3(0, 0.3, -1)
	pm.spread = 22.0
	pm.initial_velocity_min = 22.0
	pm.initial_velocity_max = 60.0
	pm.gravity = Vector3(0, -14, 0)
	pm.damping_min = 10.0
	pm.damping_max = 30.0
	pm.particle_flag_align_y = true
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	pm.scale_curve = _curve([[0.0, 1.0], [0.6, 0.7], [1.0, 0.0]])
	pm.color_ramp = _ramp([[0.0, Color(1, 1, 0.95, 1)], [0.25, Color(1.0, 0.8, 0.35, 1)], [0.7, Color(1.0, 0.4, 0.08, 0.8)], [1.0, Color(0.6, 0.1, 0.02, 0)]])
	var mat := _streak_mat(2.2)
	sparks = _emitter(150, 0.35, Vector2(0.06, 1.6), mat, true)
	sparks.process_material = pm
	sparks.amount_ratio = 1.0
	add_child(sparks)
	spark_light = OmniLight3D.new()
	spark_light.light_color = Color(1.0, 0.65, 0.3)
	spark_light.omni_range = 7.0
	spark_light.light_energy = 0.0
	spark_light.shadow_enabled = false
	add_child(spark_light)
	impact = _emitter(70, 0.55, Vector2(0.09, 1.5), mat)
	var ipm: ParticleProcessMaterial = pm.duplicate()
	ipm.spread = 75.0
	ipm.direction = Vector3(0, 0.5, 1)
	ipm.damping_min = 4.0
	ipm.damping_max = 10.0
	ipm.initial_velocity_min = 14.0
	ipm.initial_velocity_max = 38.0
	impact.process_material = ipm
	impact.one_shot = true
	impact.explosiveness = 0.95
	add_child(impact)


func _build_landing() -> void:
	# The wall scrape in miniature: smaller, slower sparks streaming back from under the belly
	# for a moment, as if the hull kissed the road. Same streak look as the wall sparks.
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.0, 0.02, 0.2)
	pm.direction = Vector3(0, 0.06, -1)
	pm.spread = 9.0
	pm.flatness = 0.7
	pm.initial_velocity_min = 7.0
	pm.initial_velocity_max = 18.0
	pm.gravity = Vector3(0, -9, 0)
	pm.damping_min = 10.0
	pm.damping_max = 22.0
	pm.particle_flag_align_y = true
	pm.scale_min = 0.45
	pm.scale_max = 1.0
	pm.scale_curve = _curve([[0.0, 1.0], [0.6, 0.7], [1.0, 0.0]])
	pm.color_ramp = _ramp([[0.0, Color(1, 1, 0.95, 1)], [0.25, Color(1.0, 0.8, 0.35, 1)], [0.7, Color(1.0, 0.4, 0.08, 0.8)], [1.0, Color(0.6, 0.1, 0.02, 0)]])
	landing = _emitter(110, 0.28, Vector2(0.045, 0.9), _streak_mat(2.0), true)
	landing.process_material = pm
	add_child(landing)


func _build_explosion() -> void:
	boom = Node3D.new()
	add_child(boom)
	# Fireball: additive puffs that swell and cool from white to deep orange.
	var fire_pm := ParticleProcessMaterial.new()
	fire_pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	fire_pm.emission_sphere_radius = 1.5
	fire_pm.direction = Vector3(0, 1, 0)
	fire_pm.spread = 180.0
	fire_pm.initial_velocity_min = 3.0
	fire_pm.initial_velocity_max = 14.0
	fire_pm.damping_min = 6.0
	fire_pm.damping_max = 10.0
	fire_pm.gravity = Vector3(0, 2.5, 0)
	fire_pm.angle_min = -180.0
	fire_pm.angle_max = 180.0
	fire_pm.scale_min = 2.5
	fire_pm.scale_max = 4.5
	fire_pm.scale_curve = _curve([[0.0, 0.3], [0.25, 1.0], [1.0, 1.3]])
	fire_pm.color_ramp = _ramp([[0.0, Color(1, 1, 0.9, 1)], [0.2, Color(1.0, 0.7, 0.25, 0.95)], [0.6, Color(0.9, 0.25, 0.05, 0.6)], [1.0, Color(0.2, 0.05, 0.02, 0)]])
	var fire := _emitter(36, 0.8, Vector2(1, 1), _glow_mat(_puff_tex))
	fire.process_material = fire_pm
	# Smoke: dark puffs that rise and spread after the fire.
	var smoke_pm: ParticleProcessMaterial = fire_pm.duplicate()
	smoke_pm.initial_velocity_min = 2.0
	smoke_pm.initial_velocity_max = 8.0
	smoke_pm.gravity = Vector3(0, 3.5, 0)
	smoke_pm.scale_min = 3.5
	smoke_pm.scale_max = 6.0
	smoke_pm.scale_curve = _curve([[0.0, 0.2], [0.3, 0.8], [1.0, 1.6]])
	smoke_pm.color_ramp = _ramp([[0.0, Color(0.1, 0.09, 0.1, 0)], [0.15, Color(0.12, 0.1, 0.12, 0.85)], [1.0, Color(0.3, 0.28, 0.3, 0)]])
	var smoke_mat := _glow_mat(_puff_tex, false)
	var smoke := _emitter(28, 2.4, Vector2(1, 1), smoke_mat)
	smoke.process_material = smoke_pm
	# Debris: small dark chunks thrown out under gravity.
	var deb_pm := ParticleProcessMaterial.new()
	deb_pm.direction = Vector3(0, 1, 0)
	deb_pm.spread = 80.0
	deb_pm.initial_velocity_min = 10.0
	deb_pm.initial_velocity_max = 26.0
	deb_pm.gravity = Vector3(0, -20, 0)
	deb_pm.angular_velocity_min = -720.0
	deb_pm.angular_velocity_max = 720.0
	deb_pm.scale_min = 0.25
	deb_pm.scale_max = 0.7
	var deb := GPUParticles3D.new()
	deb.amount = 18
	deb.lifetime = 1.8
	deb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deb.visibility_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
	var bm := BoxMesh.new()
	bm.size = Vector3(0.6, 0.15, 0.9)
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.12, 0.12, 0.14)
	dm.metallic = 0.7
	dm.roughness = 0.4
	dm.emission_enabled = true
	dm.emission = Color(1.0, 0.4, 0.1)
	dm.emission_energy_multiplier = 0.6
	bm.material = dm
	deb.draw_pass_1 = bm
	deb.process_material = deb_pm
	# Sparks.
	var sp := impact.duplicate() as GPUParticles3D
	for e: GPUParticles3D in [fire, smoke, deb, sp]:
		e.one_shot = true
		e.explosiveness = 0.9
		e.emitting = false
		boom.add_child(e)
		_boom_parts.append(e)
	smoke.explosiveness = 0.6
	_boom_light = OmniLight3D.new()
	_boom_light.light_color = Color(1.0, 0.6, 0.3)
	_boom_light.omni_range = 40.0
	_boom_light.light_energy = 0.0
	boom.add_child(_boom_light)
	# Flash: a big soft billboard glow that pops and fades in a sixth of a second.
	_boom_flash = MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(2, 2)
	var fm := _glow_mat(_dot_tex)
	fm.vertex_color_use_as_albedo = false
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.albedo_color = Color(1, 0.85, 0.6, 1)
	fq.material = fm
	_boom_flash.mesh = fq
	_boom_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boom_flash.visible = false
	boom.add_child(_boom_flash)
	_boom_ring_mat = ShaderMaterial.new()
	_boom_ring_mat.shader = preload("res://scripts/vfx_ring.gdshader")
	_boom_ring_mat.set_shader_parameter("color", Color(1.0, 0.7, 0.4))
	_boom_ring = MeshInstance3D.new()
	var rq := QuadMesh.new()
	rq.size = Vector2(2, 2)
	rq.orientation = PlaneMesh.FACE_Y
	_boom_ring.mesh = rq
	_boom_ring.material_override = _boom_ring_mat
	_boom_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_boom_ring.visible = false
	boom.add_child(_boom_ring)


# ------------------------------------------------------------------ triggers

func on_boost() -> void:
	if not enabled:
		return
	player.engine_fx.kick()


func on_landing(impact_speed: float, hard: bool) -> void:
	if not enabled or impact_speed < 3.0:
		return
	# Harder landings scrape longer and denser.
	var k := 1.0 if hard else clampf(impact_speed / 12.0, 0.3, 1.0)
	landing.amount_ratio = lerpf(0.35, 1.0, k)
	_land_dur = lerpf(0.1, 0.32, k)
	_land_t = 0.0
	spark_light.light_energy = maxf(spark_light.light_energy, 2.0 + 3.0 * k)


func on_hit(v_into: float) -> void:
	if not enabled:
		return
	impact.global_position = player.pos + player.frame.right * (1.1 * player.contact_side)
	impact.global_basis = Basis.looking_at(-player.frame.right * player.contact_side + player.frame.up * 0.4, player.frame.up)
	impact.amount_ratio = clampf(v_into / 20.0, 0.4, 1.0)
	impact.restart()
	impact.emitting = true
	spark_light.light_energy = 6.0


func on_pickup(_col: Color) -> void:
	if not enabled:
		return
	player.engine_fx.pulse()


func explode(at: Vector3, vel: Vector3) -> void:
	boom.global_position = at
	for e in _boom_parts:
		(e.process_material as ParticleProcessMaterial).inherit_velocity_ratio = 0.0
		e.restart()
		e.emitting = true
	_boom_t = 0.0
	_boom_flash.visible = true
	_boom_ring.visible = true


func clear() -> void:
	for e: GPUParticles3D in [sparks, impact, landing]:
		e.emitting = false
	_land_t = -1.0
	for e in _boom_parts:
		e.emitting = false
	_boom_t = -1.0
	_boom_flash.visible = false
	_boom_ring.visible = false
	spark_light.light_energy = 0.0


# ------------------------------------------------------------------ per frame

func update(dt: float, cam_pos: Vector3) -> void:
	var p := player
	var show := enabled and p.visible
	# Landing scrape: belly sparks ride along under the craft for a moment.
	var landing_now := false
	if _land_t >= 0.0:
		_land_t += dt
		landing_now = show and _land_t < _land_dur
		if _land_t >= _land_dur:
			_land_t = -1.0
	landing.emitting = landing_now
	var lf := p.frame
	landing.global_position = p.pos - lf.up * 0.62 + p.heading * 0.2
	landing.global_basis = Basis.looking_at(-p.heading, lf.up)
	if landing_now:
		spark_light.global_position = landing.global_position
		spark_light.light_energy = maxf(spark_light.light_energy, 1.0 + randf() * 1.5)
	# Wall sparks follow the contact point.
	var scraping := show and p.wall_contact
	sparks.emitting = scraping
	var f := p.frame
	var side := p.contact_side if p.contact_side != 0.0 else 1.0
	sparks.global_position = p.pos + f.right * (1.05 * side) + p.heading * 0.6 - f.up * 0.25
	sparks.global_basis = Basis.looking_at(-p.heading + f.up * 0.3 - f.right * side * 0.4, f.up)
	if scraping:
		spark_light.global_position = sparks.global_position
		spark_light.light_energy = maxf(spark_light.light_energy, 1.5 + randf() * 2.0)
	spark_light.light_energy = move_toward(spark_light.light_energy, 0.0, dt * 30.0)
	if spark_light.light_energy <= 0.0 and impact.emitting == false:
		spark_light.light_energy = 0.0
	# Explosion timeline: flash 0-0.12 s, light fades over 0.8 s, ring over 0.6 s.
	if _boom_t >= 0.0:
		_boom_t += dt
		var fk := clampf(_boom_t / 0.18, 0.0, 1.0)
		_boom_flash.visible = fk < 1.0
		_boom_flash.scale = Vector3.ONE * lerpf(3.0, 9.0, sqrt(fk))
		((_boom_flash.mesh as QuadMesh).material as StandardMaterial3D).albedo_color.a = (1.0 - fk) * (1.0 - fk)
		_boom_light.light_energy = 16.0 * exp(-_boom_t * 4.5)
		var rk := clampf(_boom_t / 0.6, 0.0, 1.0)
		_boom_ring.visible = rk < 1.0
		_boom_ring.scale = Vector3.ONE * lerpf(2.0, 26.0, rk)
		_boom_ring_mat.set_shader_parameter("progress", rk)
		if _boom_t > 3.0:
			_boom_t = -1.0
			_boom_light.light_energy = 0.0
