class_name WorldFx
extends Node3D
## Neutral placeholder world: sky, fog, ground, supports, beat lamps, distant
## markers, the charge strip and the big background change. Primitives only.

var track: Track
var env: Environment
var sky_mat: ProceduralSkyMaterial
var sky: Sky
var sky_cache := true
var _sky_key: Array = []
var sun: DirectionalLight3D
## Cool fill light from the side opposite the sun (no shadows): gives the pod and the towers'
## shaded sides some form. Stronger in the sunlit palettes, faint at night.
var fill: DirectionalLight3D
var ground_y := -80.0

var lamp_mats: Array[StandardMaterial3D] = []
var marker_mats: Array[StandardMaterial3D] = []
var reveal_mats: Array[StandardMaterial3D] = []
var tele_mats: Array[StandardMaterial3D] = []
var start_lamps: Array[MeshInstance3D] = []
var start_lit_mat: StandardMaterial3D
var start_dark_mat: StandardMaterial3D
const SHADOW_RANGE := 220.0
const START_LAMPS := 4           # per side
const START_LAMP_W := 0.72       # parallelogram width (gate metres)
const START_LAMP_H := 1.2
const START_LAMP_Z := 0.73        # the chevron strips' front plane on the R07 gate
const START_LAMP_SHEAR := 0.4    # how far the top edge leans towards the middle
const START_LAMP_PITCH := 0.95   # outer lamps end about 0.4 m short of the chevrons
const START_LAMP_GAP := 0.6      # between the two innermost lamps before their lean
var strip_amber: Array[StandardMaterial3D] = []
var strip_mat: ShaderMaterial
var strip_cfg: Dictionary = {}

var markers_start_beat := -1.0
var revealed := false
var reveal_amt := 0.0
var dim_on := false
var dim_amt := 0.0
var final_on := false
var final_amt := 0.0
var steady_lights := false

var palettes := {
	"base": {"top": Color(0.05, 0.06, 0.11), "hor": Color(0.24, 0.17, 0.30), "gh": Color(0.12, 0.10, 0.16),
		"gb": Color(0.03, 0.03, 0.05), "fog": Color(0.17, 0.14, 0.23), "sun": 0.7, "amb": 0.55, "sky": 1.0,
		"mega": 0.05, "mega_col": Color(1.0, 0.7, 0.35), "cloud": Color(0.40, 0.33, 0.50), "cloud_shadow": Color(0.15, 0.12, 0.22)},
	"dim": {"top": Color(0.02, 0.02, 0.045), "hor": Color(0.09, 0.06, 0.13), "gh": Color(0.05, 0.04, 0.07),
		"gb": Color(0.01, 0.01, 0.02), "fog": Color(0.06, 0.05, 0.09), "sun": 0.25, "amb": 0.3, "sky": 0.6,
		"mega": 0.05, "mega_col": Color(1.0, 0.7, 0.35), "cloud": Color(0.17, 0.14, 0.24), "cloud_shadow": Color(0.05, 0.045, 0.08)},
	"reveal": {"top": Color(0.10, 0.36, 0.66), "hor": Color(1.0, 0.63, 0.34), "gh": Color(0.55, 0.38, 0.30),
		"gb": Color(0.12, 0.10, 0.12), "fog": Color(0.62, 0.48, 0.42), "sun": 1.6, "amb": 1.0, "sky": 1.25,
		"mega": 4.0, "mega_col": Color(1.0, 0.7, 0.35), "cloud": Color(0.96, 0.90, 0.86), "cloud_shadow": Color(0.52, 0.56, 0.68)},
	"breakdown": {"top": Color(0.16, 0.10, 0.28), "hor": Color(1.0, 0.42, 0.32), "gh": Color(0.40, 0.22, 0.25),
		"gb": Color(0.08, 0.05, 0.08), "fog": Color(0.48, 0.28, 0.32), "sun": 0.9, "amb": 0.75, "sky": 1.05,
		"mega": 1.6, "mega_col": Color(1.0, 0.45, 0.3), "cloud": Color(1.0, 0.64, 0.52), "cloud_shadow": Color(0.42, 0.24, 0.33)},
	"dim2": {"top": Color(0.03, 0.02, 0.06), "hor": Color(0.14, 0.06, 0.12), "gh": Color(0.06, 0.03, 0.06),
		"gb": Color(0.01, 0.01, 0.02), "fog": Color(0.08, 0.04, 0.08), "sun": 0.2, "amb": 0.3, "sky": 0.6,
		"mega": 0.3, "mega_col": Color(1.0, 0.3, 0.8), "cloud": Color(0.20, 0.10, 0.18), "cloud_shadow": Color(0.06, 0.03, 0.07)},
	"reveal2": {"top": Color(0.02, 0.03, 0.12), "hor": Color(0.15, 0.85, 1.0), "gh": Color(0.10, 0.25, 0.40),
		"gb": Color(0.02, 0.03, 0.06), "fog": Color(0.10, 0.22, 0.38), "sun": 0.55, "amb": 0.9, "sky": 1.3,
		"mega": 6.0, "mega_col": Color(1.0, 0.3, 0.85), "cloud": Color(0.22, 0.48, 0.74), "cloud_shadow": Color(0.05, 0.08, 0.22)},
}
var pal_from: Dictionary = {}
var pal_to := "base"
var pal_t := 1.0
var pal_dur := 1.0
var cur_pal: Dictionary = {}
var revealed2 := false
var pad_mats: Array[ShaderMaterial] = []
var pad_flash: Array[float] = []
var scenery: SceneryManager
var noise_tex: NoiseTexture2D
var cloud_plane: MeshInstance3D        # opaque floor (or the whole sea when volumetric clouds are off)
var cloud_volume: MeshInstance3D       # volumetric layer drawn over the floor
var cloud_vol_mat: ShaderMaterial
var billow_tex: NoiseTexture2D
var volume_enabled := true
const CLOUD_BASE := -25.0              # floor of the cloud layer, relative to cloud_y
const CLOUD_THICK := 85.0              # tallest billows above the floor (top stays 20 m below the lowest road)
var cloud_y := 0.0
var camera_pos := Vector3.ZERO
var district_glow := 0.0
var _cloud_time := 0.0
var wisp_nodes: Array[Node3D] = []
var wisps_enabled := true
var cloud_pulse := 0.0
var placeholder_cfg := {}


func build(t: Track, level: Dictionary) -> void:
	track = t
	strip_cfg = level.get("charge_strip", {})
	ground_y = track.min_height - 80.0      # placement reference; the cloud sea sits here
	cloud_y = ground_y
	placeholder_cfg = level.get("environment_test", {})
	_init_globals()
	noise_tex = _make_noise()
	AssetLib.set_noise(noise_tex)
	scenery = SceneryManager.new()
	scenery.name = "Scenery"
	add_child(scenery)
	scenery.index_track(track)
	_build_environment()
	_build_clouds()
	_build_lamps()
	_build_gates()
	# Arrow signs removed at Artem's request (18 Dec): the R04 corner boards and the overhead
	# chevron boards before the jumps. _build_corner_boards() is kept for reference.
	_build_strip()
	_build_sector_lines(level.get("sector", {}))
	_occupied.clear()
	_setup_biomes()
	_build_markers(level.get("distant_markers", {}))
	_build_placeholder_environment()
	_build_scenery()
	_build_pads(level.get("boost_pads", []))
	_build_gap_markers()
	scenery.finalize()
	_build_flybys()
	reset()


func reset() -> void:
	markers_start_beat = -1.0
	revealed = false
	revealed2 = false
	district_glow = 0.0
	final_on = false
	final_amt = 0.0
	for m in marker_mats:
		m.emission_energy_multiplier = 0.0
	cur_pal = palettes["base"].duplicate()
	pal_from = cur_pal
	pal_to = "base"
	pal_t = 1.0
	_apply_palette()
	set_start_lights(0)


# ------------------------------------------------------------------ events

func on_cue(role: String, beat_index: float, beat_len: float = 0.5217) -> void:
	match role:
		"markers":
			markers_start_beat = beat_index
		"dim":
			_blend_to("dim", beat_len * 8.0)
		"reveal":
			revealed = true
			cloud_pulse = 1.0
			_blend_to("reveal", 0.25)
		"breakdown":
			_blend_to("breakdown", beat_len * 8.0)
		"dim2":
			_blend_to("dim2", beat_len * 8.0)
		"reveal2":
			revealed2 = true
			cloud_pulse = 1.0
			_blend_to("reveal2", 0.25)
		"final":
			final_on = true


## Tests only: holds the palette set by preview_palette (cues no longer change it).
var pal_lock := false


func _blend_to(name: String, duration: float) -> void:
	if pal_lock:
		return
	pal_from = cur_pal.duplicate()
	pal_to = name
	pal_t = 0.0
	pal_dur = maxf(duration, 0.01)


func preview_palette(name: String) -> void:
	cur_pal = palettes[name].duplicate()
	pal_from = cur_pal
	pal_to = name
	pal_t = 1.0
	_apply_palette()


func update(clock: MusicClock, dt: float) -> void:
	RenderingServer.global_shader_parameter_set("lod_eye", camera_pos)
	_update_biome_air(dt)
	var bf := clock.beat_f
	var ph := clock.phase() if bf >= 0.0 else 0.0
	var bi := floori(bf)
	# Beat lamps count in fours along the road.
	for g in 4:
		var e := 1.2
		if not steady_lights and bf >= 0.0:
			var hit := (posmod(bi, 4) == g)
			var flash := exp(-ph * 5.0) if hit else 0.0
			var accent := 2.0 if posmod(bi, 4) == 0 else 1.0
			e = 0.5 + flash * 6.0 * accent
		lamp_mats[g].emission_energy_multiplier = e
	# Distant markers switch on one per bar after the build cue and stay on.
	if markers_start_beat >= 0.0:
		var lit := clampi(floori((bf - markers_start_beat) / 4.0) + 1, 0, marker_mats.size())
		for i in marker_mats.size():
			var target := 6.0 if i < lit else 0.0
			marker_mats[i].emission_energy_multiplier = lerpf(marker_mats[i].emission_energy_multiplier, target, 1.0 - exp(-dt * 10.0))
	# Charge strip: two travelling pulses telegraph the beat, strip flashes on the beat.
	if strip_mat:
		var strip_pulse := 1.0 if steady_lights else (0.6 + 2.5 * exp(-ph * 5.0))
		strip_mat.set_shader_parameter("pulse", strip_pulse)
		for am in strip_amber:
			am.emission_energy_multiplier = 1.2 * strip_pulse
		var n := tele_mats.size()
		for j in n:
			var e2 := 0.4
			if not steady_lights and bf >= -2.0:
				e2 = 0.3
				for k: float in [0.0, 1.0]:
					var arrive := floorf(bf) + 1.0 + k        # beat at which this pulse reaches the strip
					var p := 1.0 - (arrive - bf) / 2.0           # 0..1 over two beats
					var lamp_pos := p * float(n - 1)
					e2 += 5.0 * exp(-pow(float(j) - lamp_pos, 2.0) * 0.8)
			tele_mats[j].emission_energy_multiplier = e2
	# Cloud sea: follow the camera in 500 m steps (the pattern is in world space, so it never swims).
	_cloud_time += dt
	RenderingServer.global_shader_parameter_set("cloud_time", _cloud_time)
	if cloud_plane:
		var floor_y := cloud_y + (CLOUD_BASE if volume_enabled else 0.0)
		cloud_plane.position = Vector3(snappedf(camera_pos.x, 500.0), floor_y, snappedf(camera_pos.z, 500.0))
	if cloud_volume and cloud_volume.visible:
		cloud_volume.position = Vector3(snappedf(camera_pos.x, 500.0), cloud_y + CLOUD_BASE + CLOUD_THICK, snappedf(camera_pos.z, 500.0))
		cloud_vol_mat.set_shader_parameter("sun_dir", sun.global_transform.basis.z)
		cloud_vol_mat.set_shader_parameter("glow", district_glow * 0.35 + cloud_pulse)
		cloud_pulse = move_toward(cloud_pulse, 0.0, dt * 1.5)
	district_glow = move_toward(district_glow, 1.0 if revealed2 else 0.0, dt / 0.25)
	RenderingServer.global_shader_parameter_set("district_glow", district_glow)
	# Tunnel lights thump on the beat.
	if track.tunnel_light_material:
		var tl := 1.0 if steady_lights or bf < 0.0 else 0.7 + 2.2 * exp(-ph * 6.0)
		track.tunnel_light_material.albedo_color = Color(1.0, 0.6, 0.2) * tl
	for i in pad_mats.size():
		pad_mats[i].set_shader_parameter("chase", -1.0 if steady_lights or bf < 0.0 else ph)
		pad_flash[i] = move_toward(pad_flash[i], 0.0, dt * 2.5)
		pad_mats[i].set_shader_parameter("flash", pad_flash[i])
	# Background palette.
	if pal_t < 1.0:
		pal_t = minf(1.0, pal_t + dt / pal_dur)
		cur_pal = _mix_palette(pal_from, palettes[pal_to], smoothstep(0.0, 1.0, pal_t))
	final_amt = move_toward(final_amt, 1.0 if final_on else 0.0, dt / (clock.beat_len * 4.0))
	_apply_palette()


func _apply_palette() -> void:
	if env == null or cur_pal.is_empty():
		return
	var p := cur_pal
	var far: Color = (p["cloud"] as Color).lerp(p["fog"], 0.55)
	# Touching the sky material makes Godot rebuild the sky's lighting maps, so only
	# do it when the colours actually changed (palette blends), not every frame.
	var key := [p["top"], p["hor"], far, p["sky"]]
	if not sky_cache or key != _sky_key:
		_sky_key = key
		sky_mat.sky_top_color = p["top"]
		sky_mat.sky_horizon_color = p["hor"]
		sky_mat.ground_horizon_color = far
		sky_mat.ground_bottom_color = far
		sky_mat.sky_energy_multiplier = p["sky"]
	RenderingServer.global_shader_parameter_set("cloud_color", _v3(p["cloud"]))
	RenderingServer.global_shader_parameter_set("sky_top", _v3(p["top"]) * float(p["sky"]))
	RenderingServer.global_shader_parameter_set("sky_hor", _v3(p["hor"]) * float(p["sky"]))
	RenderingServer.global_shader_parameter_set("sun_dir", sun.global_transform.basis.z if sun.is_inside_tree() else Vector3(0.3, 0.47, 0.83))
	RenderingServer.global_shader_parameter_set("sun_tint", _v3(sun.light_color))
	RenderingServer.global_shader_parameter_set("cloud_shadow", _v3(p["cloud_shadow"]))
	RenderingServer.global_shader_parameter_set("cloud_far", _v3(far))
	env.fog_light_color = p["fog"]
	env.ambient_light_energy = p["amb"]
	sun.light_energy = p["sun"]
	# Sunlit palettes (sunset, reveal): warm haze in the fog towards the sun and a stronger cool
	# fill. At night both fade out, so the dark sky never gets a pale smudge.
	var lit := smoothstep(0.75, 1.0, float(p["sun"]))
	env.fog_sun_scatter = 0.55 * lit
	if fill:
		fill.light_energy = 0.1 + 0.25 * lit
	if cloud_vol_mat:
		var sc: Color = sun.light_color * minf(float(p["sun"]), 1.6)
		cloud_vol_mat.set_shader_parameter("sun_col", Vector3(sc.r, sc.g, sc.b))
		var top: Color = p["top"]
		cloud_vol_mat.set_shader_parameter("sky_col", Vector3(top.r, top.g, top.b) * float(p["sky"]))
		cloud_plane.material_override.set_shader_parameter("floor_dim", 0.55 if volume_enabled else 1.0)
	for m in reveal_mats:
		m.emission_energy_multiplier = float(p["mega"])
		m.emission = p["mega_col"]
	if track.road_material:
		track.road_material.set_shader_parameter("final_mix", final_amt)
	if track.wall_strip_material:
		track.wall_strip_material.vertex_color_use_as_albedo = final_amt < 0.5
		track.wall_strip_material.albedo_color = Color(1.0, 1.0, 1.0) if final_amt < 0.5 else Color(1.0, 0.55, 0.12)


static func _v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


static func _mix_palette(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k in a.keys():
		if a[k] is Color:
			out[k] = (a[k] as Color).lerp(b[k], t)
		else:
			out[k] = lerpf(float(a[k]), float(b[k]), t)
	return out


# ------------------------------------------------------------------ builders

func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color * 0.4
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _flat(color: Color, rough: float = 0.7, metal: float = 0.1) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m


func _build_environment() -> void:
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sun_angle_max = 20.0
	sky = Sky.new()
	sky.sky_material = sky_mat
	# The tower glass mirrors the sky, so the radiance map needs enough detail for a sharp
	# reflection; rebuilding it over several frames avoids a spike when the palette blends.
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	# AgX rolls bright values off softly instead of clipping them to flat white (sun, glow,
	# lit cloud tops), so highlights keep some colour.
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.12
	env.tonemap_agx_white = 12.0
	env.tonemap_agx_contrast = 1.25
	env.glow_enabled = true
	env.glow_intensity = 0.75
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.fog_enabled = true
	env.fog_density = 0.00024
	env.fog_sky_affect = 0.35
	# Height fog: a little extra haze near the cloud tops, so distant pieces sink into mist
	# before they reach the clouds (aerial perspective, strongest far away and low down).
	env.fog_height = track.min_height - 20.0
	env.fog_height_density = 0.0012
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-28.0, 140.0, 0.0)
	sun.light_color = Color(1.0, 0.86, 0.72)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = SHADOW_RANGE
	# Soft shadow edges that widen away from the caster, and no seam between cascades.
	sun.light_angular_distance = 1.5
	sun.shadow_blur = 1.4
	sun.directional_shadow_blend_splits = true
	add_child(sun)
	fill = DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-35.0, 320.0, 0.0)
	fill.light_color = Color(0.5, 0.62, 1.0)
	fill.light_specular = 0.6
	fill.shadow_enabled = false
	# Not on the road and its deck (render layer 2, see CityProbe.NOT_IN_PROBE): from above it
	# tinted the upturned deck at the top of the loops blue-green.
	fill.light_cull_mask = 0xFFFFF & ~CityProbe.NOT_IN_PROBE
	add_child(fill)
	# A wider, softer glow and a touch more colour and contrast.
	env.glow_intensity = 0.9
	env.glow_strength = 1.1
	env.set_glow_level(2, 1.0)
	env.set_glow_level(4, 0.6)
	env.set_glow_level(5, 0.35)
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.06


func _track_center() -> Vector3:
	var a := AABB(track.pts[0], Vector3.ZERO)
	for i in range(0, track.pts.size(), 20):
		a = a.expand(track.pts[i])
	return a.get_center()


func _multimesh(mesh: Mesh, xforms: Array, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)
	return mmi


func _build_lamps() -> void:
	# R05 beat lights on both deck edges, one pair per beat at the reference pace. Only the
	# amber lens pulses (four groups count the bar); the cyan sides stay steady.
	var spacing := 43.04
	var beat := AssetLib.lods("R05_Beat", false)
	if beat.is_empty():
		return
	var meshes: Array[Mesh] = []
	for g in 4:
		var m := _emissive(Color(1.0, 0.58, 0.12), 1.0)
		lamp_mats.append(m)
		meshes.append(AssetLib.with_surface(beat[0], "beat", m))
	var k := 0
	var s := track.begin_s + 20.0
	while s < track.end_s - 20.0:
		var f := track.frame_at_s(s)
		if (f.flags & (Track.F_LOOP | Track.F_GAP | Track.F_TUNNEL)) != 0:
			k += 1
			s += spacing
			continue
		var b := Basis(f.right, f.up, -f.fwd) * Basis.from_scale(Vector3.ONE * 1.5)
		for side in [-1.0, 1.0]:
			# On the deck shoulder, just outside the field wall.
			var base: Vector3 = f.pos + f.right * ((track.half_width + 1.05) * side) + f.up * 0.01
			scenery.add("lamps", "detail", "beat%d" % (k % 4), meshes[k % 4], null, Transform3D(b, base))
		k += 1
		s += spacing

func _manage_tree(root: Node, layer: String, band: String) -> void:
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		scenery.manage(n as GeometryInstance3D, layer, band)


func _gate(s: float, asset: String, label: String) -> Node3D:
	# R07 start and R08 finish: collection origin on the line at deck height, travel along +Y
	# in Blender (forward here).
	var lod := AssetLib.lods(asset, false)
	var f := track.frame_at_s(s)
	var root := MeshInstance3D.new()
	root.name = label
	root.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if lod.is_empty():
		return root
	root.mesh = lod[0]
	root.transform = Transform3D(Basis(f.right, f.up, -f.fwd), f.pos)
	add_child(root)
	scenery.manage(root, "signs", "always")
	return root


func _build_gates() -> void:
	var start := _gate(0.0, "R07_Start", "StartGate")
	_gate(track.finish_s, "R08_Finish", "FinishGate")
	# The countdown on the start gate's hologram: two rows of parallelogram lamps that light from the
	# outside in and meet in the middle on the green light. The model's five lamps are hidden.
	if start.mesh:
		var m := start.mesh.duplicate() as Mesh
		start.mesh = m
		var hidden := StandardMaterial3D.new()
		hidden.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hidden.albedo_color = Color(0, 0, 0, 0)
		hidden.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for si in m.get_surface_count():
			var cur := m.surface_get_material(si)
			if cur and String(cur.resource_name).to_lower().begins_with("countdown"):
				m.surface_set_material(si, hidden)
		start_lit_mat = StandardMaterial3D.new()
		start_lit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		start_lit_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		start_lit_mat.render_priority = 1
		start_dark_mat = start_lit_mat.duplicate() as StandardMaterial3D
		start_dark_mat.albedo_color = Color(0.22, 0.12, 0.05)
		# Flat parallelograms where the model's five lamps were, leaning in towards the middle
		# from both sides: / / / /   \\ \\ \\ \\
		for side in [-1.0, 1.0]:
			var lamp := _parallelogram(START_LAMP_W, START_LAMP_H, -side * START_LAMP_SHEAR)
			for k in START_LAMPS:
				var b := MeshInstance3D.new()
				b.mesh = lamp
				b.material_override = start_dark_mat
				b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				b.set_meta("k", k)
				# k 0 is the innermost; flat, in the plane of the chevron strips' front face
				# (z 0.73 in the model, on the grid's side), which they don't overlap.
				b.position = Vector3(side * (START_LAMP_GAP * 0.5 + START_LAMP_W * 0.5 + k * START_LAMP_PITCH), 7.72, START_LAMP_Z)
				start.add_child(b)
				start_lamps.append(b)
		set_start_lights(0)


## A flat parallelogram in the XY plane, centred: its top edge is shifted by shear along x.
func _parallelogram(w: float, h: float, shear: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := [Vector3(-w * 0.5 - shear * 0.5, -h * 0.5, 0), Vector3(w * 0.5 - shear * 0.5, -h * 0.5, 0),
		Vector3(w * 0.5 + shear * 0.5, h * 0.5, 0), Vector3(-w * 0.5 + shear * 0.5, h * 0.5, 0)]
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(p[k])
	return st.commit()


## Start lights on the gate: pairs of amber parallelograms light up from the outside in, one pair on
## each countdown beep; the innermost pair lights on the green light, where the two rows meet.
## lit: pairs lit (0..START_LAMPS). pulse (0..1) brightens them on each beat. since_go >= 0 is
## the time since the green light: all lit with a white flash, then dark again.
func set_start_lights(lit: int, pulse := 0.0, since_go := -1.0) -> void:
	if start_lamps.is_empty():
		return
	var col := Color(1.0, 0.55, 0.1) * (1.0 + 0.45 * pulse)
	if since_go >= 0.0:
		lit = START_LAMPS if since_go < 0.7 else 0
		col = Color(1.0, 0.55, 0.1).lerp(Color(1.4, 1.25, 1.0), exp(-since_go * 6.0))
	start_lit_mat.albedo_color = Color(col.r, col.g, col.b)
	for b in start_lamps:
		var k: int = b.get_meta("k")
		b.material_override = start_lit_mat if k >= START_LAMPS - lit else start_dark_mat


## Shadows on or off (Settings > Graphics). Off does not switch the sun's shadows off: on the
## Mac's GPU that made some objects render black. It keeps them on but empty instead: no
## opacity and a 1 m range, so almost nothing is drawn into the shadow map.
func set_shadows(on: bool) -> void:
	sun.shadow_enabled = true
	sun.shadow_opacity = 1.0 if on else 0.0
	sun.directional_shadow_max_distance = SHADOW_RANGE if on else 1.0


func _build_corner_boards() -> void:
	# R04 corner markers on the outside of each tight turn, three in the run-up. The master
	# points left; it is mirrored for right turns.
	var lod := AssetLib.lods("R04_Marker", false)
	if lod.is_empty():
		return
	for t in track.turn_list:
		var r: float = t["min_radius"]
		if r > 230.0:
			continue
		var outside: float = -float(t["sign"])   # left turn -> markers on the right
		var dists := [140.0, 60.0] if r > 130.0 else [220.0, 140.0, 60.0]
		for d in dists:
			var s: float = float(t["s0"]) - d
			var f := track.frame_at_s(s)
			if (f.flags & (Track.F_LOOP | Track.F_GAP | Track.F_TUNNEL)) != 0 or f.up.y < 0.85:
				continue
			var spot: Vector3 = f.pos + f.right * ((track.half_width + 3.0) * outside) + f.up * 1.0
			if _other_road_near(spot, s, track.half_width + 6.0):
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = lod[0]
			var mirror := -1.0 if t["sign"] < 0 else 1.0     # right turn: arrows point right
			mi.transform = Transform3D(Basis(f.right, f.up, -f.fwd) * Basis.from_scale(Vector3(1.6 * mirror, 1.6, 1.6)), spot)
			add_child(mi)
			scenery.manage(mi, "signs", "detail")

func _other_road_near(p: Vector3, s_here: float, dist: float) -> bool:
	var i := 0
	while i < track.pts.size():
		var s_i := track.dist[i]
		if absf(s_i - s_here) > 80.0 and track.pts[i].distance_to(p) < dist:
			return true
		i += 2
	return false


func _build_strip() -> void:
	if strip_cfg.is_empty():
		return
	var s0 := float(strip_cfg["s"])
	var length := float(strip_cfg["length"])
	var x0 := float(strip_cfg["x0"])
	var x1 := float(strip_cfg["x1"])
	strip_mat = ShaderMaterial.new()
	strip_mat.shader = load("res://scripts/strip.gdshader")
	strip_mat.set_shader_parameter("width", x1 - x0)
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var nn := PackedVector3Array(); var idx := PackedInt32Array()
	var steps := int(length / 2.0)
	for i in steps + 1:
		var s := s0 + length * float(i) / steps
		var f := track.frame_at_s(s)
		v.append(f.pos + f.right * x0 + f.up * 0.04); uv.append(Vector2(0.0, s - s0)); nn.append(f.up)
		v.append(f.pos + f.right * x1 + f.up * 0.04); uv.append(Vector2(x1 - x0, s - s0)); nn.append(f.up)
	for i in steps:
		var o := i * 2
		idx.append_array([o, o + 2, o + 1, o + 1, o + 2, o + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nn
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# R06 energy strip: four linked 17.5 m bays (70 m). Only the first carries the timing bar
	# design-wise; its amber guidance lights pulse with the beat. Widened to the strip's
	# gameplay width. The flat shader strip is kept only as a fallback.
	var bay := AssetLib.lods("R06_Strip", false)
	if bay.is_empty():
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = strip_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	else:
		var amber := _emissive(Color(1.0, 0.6, 0.12), 2.0)
		strip_amber.append(amber)
		var bay_mesh := AssetLib.with_surface(bay[0], "guidance amber", amber)
		var xs := (x1 - x0) / 4.26
		var panels := int(round(length / 17.5))
		for k in panels:
			var sk := s0 + 17.5 * k
			var fk := track.frame_at_s(sk)
			var bm := MeshInstance3D.new()
			bm.mesh = bay_mesh
			bm.transform = Transform3D(Basis(fk.right, fk.up, -fk.fwd) * Basis.from_scale(Vector3(xs, 1.0, 1.0)),
				fk.pos + fk.right * ((x0 + x1) * 0.5) + fk.up * 0.03)
			bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(bm)
	# Telegraph lamps along the outside wall leading into the strip.
	var n := int(strip_cfg.get("telegraph_lamps", 12))
	var sp := float(strip_cfg.get("telegraph_spacing", 10.0))
	var lamp := SphereMesh.new()
	lamp.radius = 0.45
	lamp.height = 0.9
	var side := signf((x0 + x1) * 0.5)
	for j in n:
		var s := s0 - float(n - 1 - j) * sp
		var f := track.frame_at_s(s)
		var m := _emissive(Color(1.0, 0.62, 0.15), 0.4)
		tele_mats.append(m)
		var li := MeshInstance3D.new()
		li.mesh = lamp
		li.material_override = m
		li.position = f.pos + f.right * ((track.half_width + 0.3) * side) + f.up * 1.7
		li.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(li)


func _build_sector_lines(sector: Dictionary) -> void:
	if sector.is_empty():
		return
	var mat := _emissive(Color(0.9, 0.9, 0.95), 0.8)
	for key in ["in", "out"]:
		var f := track.frame_at_s(float(sector[key]))
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(track.width, 0.03, 0.5)
		mi.mesh = bm
		mi.material_override = mat
		mi.transform = Transform3D(Basis(f.right, f.up, -f.fwd), f.pos + f.up * 0.03)
		add_child(mi)


func _build_markers(cfg: Dictionary) -> void:
	# The eight distant towers that light up one per bar after the build cue: P10 split
	# towers, whose lanterns carry the marker light.
	if cfg.is_empty():
		return
	# Same tower look as the rest of the city (scenery shader: windows, glass, cloud fade).
	# They used to load the raw model materials, whose glass came out plain black.
	var lod := AssetLib.lods("P10_Tower", true, 80.0)
	if lod.is_empty():
		return
	var count := int(cfg.get("count", 8))
	var first := float(cfg.get("first_s", 1500.0))
	var spacing := float(cfg.get("spacing", 230.0))
	var off := float(cfg.get("offset", 320.0))
	for i in count:
		var s := first + i * spacing
		var f := track.frame_at_s(s)
		var side := 1.0 if i % 2 == 0 else -1.0
		var fr := Vector3(f.right.x, 0.0, f.right.z).normalized()
		var p := f.pos + fr * off * side
		if _near_track(p, 160.0):
			p = f.pos - fr * off * side
		if _near_track(p, 160.0):
			continue
		var m := _emissive(Color(1.0, 0.55, 0.15), 0.0)
		marker_mats.append(m)
		# Scale so the crown stands about 90 m above the road here, base in the clouds.
		var base_y := cloud_y - 40.0
		var k := clampf((f.pos.y + 90.0 - base_y) / 315.0, 0.5, 1.6)
		var yaw := atan2(fr.x, fr.z)
		var mi := MeshInstance3D.new()
		# Older P10 carries "lantern" surfaces, the VEL remodel its amber strips.
		mi.mesh = AssetLib.with_surface(AssetLib.with_surface(lod[1], "lantern", m), "vel_strip_amber", m)
		mi.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * k), Vector3(p.x, base_y, p.z))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_occupy(p, 60.0 * k)
		scenery.manage(mi, "markers", "always")


func _near_track(p: Vector3, dist: float) -> bool:
	for i in range(0, track.pts.size(), 10):
		var q := track.pts[i]
		if Vector2(q.x - p.x, q.z - p.z).length() < dist:
			return true
	return false


## Far scenery, kept to its own biome: the P05 skyline only beyond the Megacity ends of the
## course, distant P02 ridges only around the Alien Frontier, and the P09 planet in the
## Frontier sky (it fades in as you enter the Frontier).
func _build_scenery() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4815
	# Distant ridges: P02 fins at large scales, only where the nearest road is Frontier and
	# well away from the city.
	var fin := AssetLib.lods("P02_Fin", true, 60.0)
	var fc := _biome_centre(BIOME_FRONTIER)
	var placed := 0
	var tries := 0
	while fin.size() > 0 and placed < 46 and tries < 4000:
		tries += 1
		var ang := rng.randf() * TAU
		var p := fc + Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(600.0, 5200.0)
		var near := _nearest_biome(p)
		if int(near.x) != BIOME_FRONTIER or near.y < 1300.0 or _dist_to_biome(p, BIOME_CITY) < 2600.0:
			continue
		if not _free_spot(p, 260.0):
			continue
		var k := rng.randf_range(1.4, 3.2)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * k), Vector3(p.x, cloud_y - 60.0 * k, p.z))
		_occupy(p, 120.0 * k)
		if near.y < 3000.0:
			scenery.add("ridges", "far", "p02_far", fin[2], null, xf)
		scenery.add("ridges", "horizon", "p02_far", fin[2], null, xf)
		placed += 1
	# P05 distant skyline: districts 2.4-4.8 km out beyond the city ends of the course, facing
	# the road. Their window bands light up with the district glow at the second drop.
	var sky := AssetLib.lods("P05_Skyline")
	var cc := _biome_centre(BIOME_CITY)
	placed = 0
	tries = 0
	while sky.size() > 0 and placed < 10 and tries < 3000:
		tries += 1
		var ang := rng.randf() * TAU
		var p := cc + Vector3(cos(ang), 0.0, sin(ang)) * rng.randf_range(1500.0, 7000.0)
		var near := _nearest_biome(p)
		if int(near.x) != BIOME_CITY or near.y < 2400.0 or near.y > 4800.0 or _dist_to_biome(p, BIOME_FRONTIER) < 3200.0:
			continue
		if not _free_spot(p, 700.0):
			continue
		var q := _nearest_track_point(p)
		var to_c := q - p
		var yaw := atan2(to_c.x, to_c.z) + PI
		var k := rng.randf_range(0.9, 1.3)
		var xf := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * k), Vector3(p.x, cloud_y - 30.0, p.z))
		_occupy(p, 700.0)
		scenery.add("landmarks", "far", "p05_mid", sky[1], null, xf)
		scenery.add("landmarks", "horizon", "p05_far", sky[1], null, xf)
		placed += 1
	_build_planet()


## P09: the ringed planet from the approved sky artwork, a billboard far out in the Frontier
## sky. Drawn without fog; it fades with the biome blend, so it never hangs over the city.
func _build_planet() -> void:
	var tex: Texture2D = load("res://ui/p09.png") if ResourceLoader.exists("res://ui/p09.png") else null
	if tex == null:
		return
	var fc := _biome_centre(BIOME_FRONTIER)
	# Ahead of a driver going through the Frontier: along its average direction.
	var dir := Vector3.ZERO
	for i in range(0, _biome_pts.size() - 1):
		if _biome_kind[i] == BIOME_FRONTIER and _biome_kind[i + 1] == BIOME_FRONTIER:
			var d := _biome_pts[i + 1] - _biome_pts[i]
			dir += Vector3(d.x, 0.0, d.y)
	dir = dir.normalized() if dir.length() > 1.0 else Vector3.FORWARD
	planet_mat = StandardMaterial3D.new()
	planet_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	planet_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	planet_mat.albedo_texture = tex
	planet_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	planet_mat.disable_fog = true
	planet_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	planet_mat.render_priority = -100
	var q := QuadMesh.new()
	var w := 5200.0
	q.size = Vector2(w, w * float(tex.get_height()) / float(tex.get_width()))
	planet = MeshInstance3D.new()
	planet.mesh = q
	planet.material_override = planet_mat
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	planet.position = fc + dir.rotated(Vector3.UP, 0.35) * 10000.0 + Vector3.UP * (cloud_y + 4300.0)
	add_child(planet)


func _road_quad(s0: float, length: float, x0: float, x1: float, mat: Material, lift: float = 0.04) -> void:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var nn := PackedVector3Array(); var idx := PackedInt32Array()
	var steps := maxi(1, int(length / 2.0))
	for i in steps + 1:
		var ss := s0 + length * float(i) / steps
		var f := track.frame_at_s(ss)
		v.append(f.pos + f.right * x0 + f.up * lift); uv.append(Vector2(0.0, ss - s0)); nn.append(f.up)
		v.append(f.pos + f.right * x1 + f.up * lift); uv.append(Vector2(x1 - x0, ss - s0)); nn.append(f.up)
	for i in steps:
		var o := i * 2
		idx.append_array([o, o + 2, o + 1, o + 1, o + 2, o + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nn
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Boost pads as runway lights: four 4 m arrow plates (every 6 m) lead into the 8 m trigger
## plate at the pad's position, 32 m in all. The light chases along them on each beat; a hit
## flashes the pad (on_pad).
func _build_pads(list: Array) -> void:
	for p in list:
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/boost_pad.gdshader")
		m.set_shader_parameter("width", 5.0)
		m.set_shader_parameter("color", Color(0.3, 0.95, 1.0))
		pad_mats.append(m)
		pad_flash.append(0.0)
		_road_quad(float(p["s"]) - 28.0, 32.0, float(p["x"]) - 2.5, float(p["x"]) + 2.5, m, 0.05)


## The player hit pad i: all its plates flash.
func on_pad(i: int) -> void:
	if i >= 0 and i < pad_flash.size():
		pad_flash[i] = 1.0


func _build_gap_markers() -> void:
	var lip_mat := _emissive(Color(1.0, 0.35, 0.1), 3.0)
	var land_mat := _emissive(Color(0.3, 1.0, 0.5), 2.0)
	for g in track.features_of("gap"):
		for pair in [[float(g["s0"]) - 3.0, lip_mat], [float(g["s1"]) + 2.0, land_mat]]:
			var f := track.frame_at_s(pair[0])
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(track.width, 0.08, 1.2)
			bar.mesh = bm
			bar.material_override = pair[1]
			bar.transform = Transform3D(Basis(f.right, f.up, -f.fwd), f.pos + f.up * 0.05)
			add_child(bar)


# ------------------------------------------------------------------ clouds

func _init_globals() -> void:
	# The globals themselves are declared in project.godot ([shader_globals]).
	RenderingServer.global_shader_parameter_set("cloud_y", cloud_y)


## Volumetric cloud sea on/off. Off falls back to the flat noise plane plus a few wisps.
func set_volume(on: bool) -> void:
	volume_enabled = on
	if cloud_volume:
		cloud_volume.visible = on
	for w in wisp_nodes:
		w.visible = wisps_enabled and not on
	if cloud_plane:
		cloud_plane.material_override.set_shader_parameter("floor_dim", 0.55 if on else 1.0)


func _make_noise(size := 256, freq := 0.012, octaves := 4, nseed := 2026) -> NoiseTexture2D:
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.fractal_type = FastNoiseLite.FRACTAL_FBM
	fn.fractal_octaves = octaves
	fn.frequency = freq
	fn.seed = nseed
	var tex := NoiseTexture2D.new()
	tex.width = size
	tex.height = size
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.noise = fn
	return tex


func scenery_material(col: Color, rough: float, metal: float, windows: float = 0.0, fade_h: float = 70.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/scenery.gdshader")
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("roughness", rough)
	m.set_shader_parameter("metallic", metal)
	m.set_shader_parameter("window_bands", windows)
	m.set_shader_parameter("fade_height", fade_h)
	m.set_shader_parameter("noise_tex", noise_tex)
	return m


func _build_clouds() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/cloud.gdshader")
	m.set_shader_parameter("noise_tex", noise_tex)
	billow_tex = _make_noise(512, 0.02, 5, 77)
	cloud_vol_mat = ShaderMaterial.new()
	cloud_vol_mat.shader = load("res://scripts/cloud_volume.gdshader")
	cloud_vol_mat.set_shader_parameter("noise_a", noise_tex)
	cloud_vol_mat.set_shader_parameter("noise_b", billow_tex)
	cloud_vol_mat.set_shader_parameter("base_y", cloud_y + CLOUD_BASE)
	cloud_vol_mat.set_shader_parameter("thickness", CLOUD_THICK)
	cloud_volume = MeshInstance3D.new()
	cloud_volume.name = "CloudVolume"
	var vm := PlaneMesh.new()
	vm.size = Vector2(40000, 40000)
	cloud_volume.mesh = vm
	cloud_volume.material_override = cloud_vol_mat
	cloud_volume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud_volume.extra_cull_margin = 16000.0
	cloud_volume.position = Vector3(0.0, cloud_y + CLOUD_BASE + CLOUD_THICK, 0.0)
	add_child(cloud_volume)
	cloud_plane = MeshInstance3D.new()
	cloud_plane.name = "CloudSea"
	var pm := PlaneMesh.new()
	pm.size = Vector2(40000, 40000)
	cloud_plane.mesh = pm
	cloud_plane.material_override = m
	cloud_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud_plane.extra_cull_margin = 16000.0
	cloud_plane.position = Vector3(0.0, cloud_y, 0.0)
	add_child(cloud_plane)
	_build_wisps()


## A few translucent wisps where the road comes closest to the cloud sea, and under the big jump.
func _build_wisps() -> void:
	var wm := ShaderMaterial.new()
	wm.shader = load("res://scripts/wisp.gdshader")
	wm.set_shader_parameter("noise_tex", noise_tex)
	var spots: Array = []
	var i := 0
	while i < track.pts.size():
		var p := track.pts[i]
		if p.y - cloud_y < 105.0 and (track.flags[i] & Track.F_LOOP) == 0:
			var far_enough := true
			for q in spots:
				if (q as Vector3).distance_to(p) < 900.0:
					far_enough = false
			if far_enough and spots.size() < 5:
				spots.append(p)
		i += 25
	for g in track.features_of("gap"):
		if spots.size() < 7:
			spots.append(track.frame_at_s((float(g["s0"]) + float(g["s1"])) * 0.5).pos)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for p in spots:
		for k in 2:
			var q := QuadMesh.new()
			q.size = Vector2(rng.randf_range(420.0, 700.0), rng.randf_range(420.0, 700.0))
			q.orientation = PlaneMesh.FACE_Y
			var w := MeshInstance3D.new()
			w.mesh = q
			w.material_override = wm
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			w.position = Vector3((p as Vector3).x + rng.randf_range(-250.0, 250.0), cloud_y + rng.randf_range(12.0, 38.0), (p as Vector3).z + rng.randf_range(-250.0, 250.0))
			w.rotation.y = rng.randf() * TAU
			add_child(w)
			scenery.manage(w, "wisps", "far")
			w.visibility_range_begin = 0.0
			w.visibility_range_end = 2500.0
			wisp_nodes.append(w)




# ------------------------------------------------------------------ biomes

## The two biomes of Dimension_Review_01, kept strictly apart. Every scenery piece takes the
## biome of the nearest stretch of road, so a city tower never stands among the Frontier fins
## and a fin never rises between the towers, even where the course doubles back.
##   Atmospheric Megacity: a canyon of P03 smoked-glass towers right beside the deck on both
##     sides (P08 terraced blocks and P10 split towers among them), more towers behind, the P05 skyline at the horizon.
##   Alien Frontier: P02 basalt fins close to the deck with P07 violet moss on shaded ledges,
##     more fins behind, the P01 observatory ahead on a straight, the P06 arch to one side,
##     the P09 planet in the sky and a heavy lavender haze.
## Clearance from the road is measured on each piece's real bounds; pieces do not overlap.
const BIOME_CITY := 0
const BIOME_FRONTIER := 1
const BIOME_NONE := 2
var _occupied: Array = []     # [Vector2 centre, radius]
var _biome_pts := PackedVector2Array()
var _biome_y := PackedFloat32Array()
var _biome_kind := PackedByteArray()
var biome_mix := 0.0          # 0 city .. 1 frontier, around the camera, smoothed
var planet: MeshInstance3D
var planet_mat: StandardMaterial3D


func _setup_biomes() -> void:
	_biome_pts.clear()
	_biome_kind.clear()
	_biome_y.clear()
	var zones: Array = placeholder_cfg.get("zones", [])
	var s := -300.0
	while s < track.finish_s + 400.0:
		var f := track.frame_at_s(s)
		var kind := BIOME_NONE
		for z in zones:
			if s >= float(z["from"]) and s < float(z["to"]):
				kind = BIOME_CITY if String(z["kind"]) == "towers" else BIOME_FRONTIER
		_biome_pts.append(Vector2(f.pos.x, f.pos.z))
		_biome_y.append(f.pos.y)
		_biome_kind.append(kind)
		s += 25.0


## (biome of the nearest road, horizontal distance to it).
func _nearest_biome(p: Vector3) -> Vector2:
	var q := Vector2(p.x, p.z)
	var best := INF
	var kind := BIOME_NONE
	for i in _biome_pts.size():
		var d := q.distance_squared_to(_biome_pts[i])
		if d < best:
			best = d
			kind = _biome_kind[i]
	return Vector2(kind, sqrt(best))


func _nearest_track_point(p: Vector3) -> Vector3:
	var q := Vector2(p.x, p.z)
	var best := INF
	var bi := 0
	for i in _biome_pts.size():
		var d := q.distance_squared_to(_biome_pts[i])
		if d < best:
			best = d
			bi = i
	return Vector3(_biome_pts[bi].x, _biome_y[bi], _biome_pts[bi].y)


func _dist_to_biome(p: Vector3, kind: int) -> float:
	var q := Vector2(p.x, p.z)
	var best := INF
	for i in _biome_pts.size():
		if _biome_kind[i] == kind:
			best = minf(best, q.distance_squared_to(_biome_pts[i]))
	return sqrt(best)


func _biome_centre(kind: int) -> Vector3:
	var c := Vector2.ZERO
	var n := 0
	for i in _biome_pts.size():
		if _biome_kind[i] == kind:
			c += _biome_pts[i]
			n += 1
	c /= maxf(n, 1)
	return Vector3(c.x, 0.0, c.y)


func _dist_to_track(p: Vector3) -> float:
	return _nearest_biome(p).y


func _free_spot(p: Vector3, r: float) -> bool:
	var q := Vector2(p.x, p.z)
	for o in _occupied:
		if q.distance_to(o[0]) < r + float(o[1]):
			return false
	return true


func _occupy(p: Vector3, r: float) -> void:
	_occupied.append([Vector2(p.x, p.z), r])


## Adds an asset to the scenery bands: LOD0 near, LOD1 mid, LOD2 far and horizon.
## Towers keep LOD0 in the mid band too. The near-to-mid hand-over is a screen-space dither;
## where the two meshes differ (light strips, fins, window layout), every tower 230-290 m away
## showed a checkerboard that crawled as the camera moved: the flickering lines along the
## strips and through lit windows. With the same mesh on both sides the hand-over is invisible.
## The towers' LOD0 meshes are light (a few hundred to six thousand triangles).
func _add_asset(layer: String, key: String, lod: Array[Mesh], xf: Transform3D, near_band := true) -> void:
	if near_band:
		scenery.add(layer, "near", key + "0", lod[0], null, xf)
	if layer == "towers":
		scenery.add(layer, "mid", key + "0m", lod[0], null, xf)
	else:
		scenery.add(layer, "mid", key + "1", lod[1], null, xf)
	scenery.add(layer, "far", key + "2", lod[2], null, xf)
	scenery.add(layer, "horizon", key + "2", lod[2], null, xf)


## Clearance from the road surface (metres beyond the road edge) of a mesh placed at xf.
func _road_clearance(mesh: Mesh, xf: Transform3D, limit: float) -> float:
	return scenery.box_distance(SceneryManager.mesh_box(mesh, xf), limit + track.half_width + 1.0) - track.half_width


## Lavender haze in the Frontier, a lighter mist in the city; follows the camera's biome.
func _update_biome_air(dt: float) -> void:
	if _biome_pts.is_empty() or cur_pal.is_empty():
		return
	var nb := _nearest_biome(camera_pos)
	var want := biome_mix
	if int(nb.x) == BIOME_FRONTIER:
		want = 1.0
	elif int(nb.x) == BIOME_CITY:
		want = 0.0
	biome_mix = move_toward(biome_mix, want, dt / 2.5)
	var base: Color = cur_pal["fog"]
	var lum := base.r * 0.3 + base.g * 0.5 + base.b * 0.2
	var lav := Color(0.6, 0.56, 0.78) * clampf(lum / 0.32, 0.18, 1.25)
	env.fog_light_color = base.lerp(lav, biome_mix * 0.7)
	env.fog_density = lerpf(0.00028, 0.00072, biome_mix)
	env.fog_height_density = lerpf(0.0012, 0.0024, biome_mix)
	if planet_mat:
		planet_mat.albedo_color.a = smoothstep(0.2, 0.9, biome_mix) * clampf(float(cur_pal["sky"]), 0.35, 1.0)
		planet.visible = planet_mat.albedo_color.a > 0.01


func _build_placeholder_environment() -> void:
	var cfg := placeholder_cfg
	if cfg.is_empty():
		return
	AssetLib.set_noise(noise_tex)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg.get("seed", 17))
	var p03 := AssetLib.lods("P03_Tower", true, 80.0)
	var p10 := AssetLib.lods("P10_Tower", true, 80.0)
	var p08 := AssetLib.lods("P08_Terraces", true, 80.0)
	var p02 := AssetLib.lods("P02_Fin", true, 60.0)
	# Variety (P20-P24): swapped in for some existing pieces, never added on top, and chosen by
	# a hash of the position so the layout and its random sequence stay exactly as before.
	_variants = {
		"p20": AssetLib.lods("P20_SplitFin", true, 60.0),
		"p22": AssetLib.lods("P22_Riven", true, 60.0),
		"p23": AssetLib.lods("P23_Fan", true, 60.0),
		"p21": AssetLib.lods("P21_Setback", true, 80.0),
		"p24": AssetLib.lods("P24_Notch", true, 80.0),
	}
	var pads := AssetLib.lods("P07_VioletMoss", true, 60.0)
	if not pads.is_empty():
		_moss_mesh = pads[0]
		_moss_material = ShaderMaterial.new()
		_moss_material.shader = preload("res://scripts/violet_moss.gdshader")
		_moss_material.set_shader_parameter("noise_tex", noise_tex)
	_build_frontier_landmarks(rng)
	# Rows outward from the deck: [min gap from the road edge, max, step along the road, density, near band].
	var city_rows := [[9.0, 28.0, 46.0, 0.92, true], [70.0, 260.0, 80.0, 0.75, true], [260.0, 900.0, 130.0, 0.6, false], [900.0, 1700.0, 220.0, 0.5, false]]
	var fin_rows := [[14.0, 55.0, 60.0, 0.8, true], [80.0, 320.0, 95.0, 0.7, true], [320.0, 1100.0, 150.0, 0.55, false], [1100.0, 2000.0, 240.0, 0.45, false]]
	_build_city_grid(rng, p03, p10, p08)
	for zone in cfg.get("zones", []):
		var city := String(zone["kind"]) == "towers"
		if city:
			continue
		var rows: Array = city_rows if city else fin_rows
		for ri in rows.size():
			var row: Array = rows[ri]
			var s := float(zone["from"])
			while s < float(zone["to"]):
				var f := track.frame_at_s(s)
				var fr := Vector3(f.right.x, 0.0, f.right.z).normalized()
				var ff := Vector3(f.fwd.x, 0.0, f.fwd.z).normalized()
				for side in [-1.0, 1.0]:
					if rng.randf() > float(row[3]):
						continue
					if city:
						_place_tower(rng, f, fr, ff, side, row, ri, p03, p10, p08)
					else:
						_place_fin(rng, f, fr, ff, side, row, ri, p02)
				s += float(row[2]) * rng.randf_range(0.8, 1.2)


## The Megacity on one street grid: square lots CITY_PITCH apart with CITY_STREET-wide streets,
## every building square to the grid. Each city section of the course has a downtown at the
## middle of its stretch of road: you enter among the lowest towers and they climb towards the
## centre, where split towers join the glass towers. Terraced blocks fill some outer lots.
## Lots in the road's path stay empty.
##
## Heights (18 Dec): only the upper half of the earlier heights is used. The earlier layout's
## median was 81 m above the deck, so no building now stands less than HEIGHT_FLOOR above
## the road beside it. The earlier targets (-5 m to 360 m) are rescaled into HEIGHT_FLOOR to
## 360 m, keeping their order: lowest at the district edges, tallest downtown.
const HEIGHT_FLOOR := 85.0
const HEIGHT_OLD_LOW := -5.0
const HEIGHT_TOP := 360.0
const CITY_PITCH := 150.0
const CITY_STREET := 34.0
const CITY_REACH := 1700.0
var city_centres: Array[Vector3] = []


func _build_city_grid(rng: RandomNumberGenerator, p03: Array[Mesh], p10: Array[Mesh], p08: Array[Mesh]) -> void:
	if p03.is_empty():
		return
	var lot := CITY_PITCH - CITY_STREET
	for zone in placeholder_cfg.get("zones", []):
		if String(zone["kind"]) != "towers":
			continue
		# The district: its road, its centre and how far it reaches.
		var pts: Array[Vector3] = []
		var s := maxf(float(zone["from"]), -300.0)
		while s < minf(float(zone["to"]), track.finish_s + 300.0):
			pts.append(track.frame_at_s(s).pos)
			s += 40.0
		if pts.is_empty():
			continue
		var centre := Vector3.ZERO
		for q in pts:
			centre += q
		centre /= float(pts.size())
		centre.y = 0.0
		var radius := 0.0
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for q in pts:
			radius = maxf(radius, Vector2(q.x - centre.x, q.z - centre.z).length())
			lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.z))
			hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.z))
		radius += 300.0
		city_centres.append(centre)
		var gx0 := floori((lo.x - CITY_REACH) / CITY_PITCH)
		var gx1 := ceili((hi.x + CITY_REACH) / CITY_PITCH)
		var gz0 := floori((lo.y - CITY_REACH) / CITY_PITCH)
		var gz1 := ceili((hi.y + CITY_REACH) / CITY_PITCH)
		for gx in range(gx0, gx1):
			for gz in range(gz0, gz1):
				var c := Vector3((gx + 0.5) * CITY_PITCH, 0.0, (gz + 0.5) * CITY_PITCH)
				var nb := _nearest_biome(c)
				if int(nb.x) != BIOME_CITY or nb.y > CITY_REACH:
					continue
				if nb.y > 650.0 and rng.randf() > 0.55:
					continue
				if _dist_to_biome(c, BIOME_FRONTIER) < 300.0 + nb.y * 0.6:
					continue
				if not _free_spot(c, lot * 0.5):
					continue
				var deck_y := _nearest_track_point(c).y
				# 0 at the edge of the district, 1 downtown.
				var core := 1.0 - smoothstep(radius * 0.12, radius, Vector2(c.x - centre.x, c.z - centre.z).length())
				core = pow(core, 1.3)
				var above := lerpf(rng.randf_range(35.0, 90.0), rng.randf_range(220.0, 360.0), core)
				var lod := p03
				var key := "p03_"
				var pick := rng.randf()
				if core > 0.55 and pick > 0.6 and p10.size() > 0:
					lod = p10; key = "p10_"
				elif core < 0.3 and pick > 0.8 and p08.size() > 0:
					lod = p08; key = "p08_"
					above = rng.randf_range(-5.0, 30.0)
				else:
					# Some glass towers become the newer kit: twin-crowned P24 downtown, stepped
					# P21 setbacks in the mid-rise ring and the outskirts.
					var hv := _pos_hash(c, 3.1)
					if core > 0.55 and hv < 0.35 and _has_variant("p24"):
						lod = _variants["p24"]; key = "p24_"
					elif core <= 0.55 and hv < 0.33 and _has_variant("p21"):
						lod = _variants["p21"]; key = "p21_"
				above = HEIGHT_FLOOR + (above - HEIGHT_OLD_LOW) * (HEIGHT_TOP - HEIGHT_FLOOR) / (HEIGHT_TOP - HEIGHT_OLD_LOW)
				var box := lod[0].get_aabb()
				var base_y := cloud_y - 40.0
				var yaw := 0.0 if rng.randf() < 0.5 else PI * 0.5
				if rng.randf() < 0.5:
					yaw += PI
				var kxz := minf(lot / box.size.x, lot / box.size.z) * rng.randf_range(0.8, 1.0)
				var top := deck_y + above
				# Scale by the lowest of the detail levels so even the simplified shape reaches the height.
				var model_h := box.end.y
				for m in lod:
					model_h = minf(model_h, (m as Mesh).get_aabb().end.y)
				var ky := (top - base_y) / model_h
				if ky > 3.2:
					continue   # too stretched for this model
				var xf := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(kxz, ky, kxz)), Vector3(c.x, base_y, c.z))
				# A lot in the road's path stays empty: no building passes under the deck any more.
				if _road_clearance(lod[0], xf, 10.0) < 9.0:
					continue
				_occupy(c, lot * 0.5)
				_add_asset("towers", key, lod, xf, nb.y < 340.0)


func _place_tower(rng: RandomNumberGenerator, f: Track.Frame, fr: Vector3, ff: Vector3, side: float,
		row: Array, ri: int, p03: Array[Mesh], p10: Array[Mesh], p08: Array[Mesh]) -> void:
	var lod := p03
	var key := "p03_"
	var pick := rng.randf()
	if ri == 0 and pick > 0.82:
		lod = p08; key = "p08_"
	elif ri > 0 and pick > 0.78:
		lod = p10; key = "p10_"
	if lod.is_empty():
		return
	var box := lod[0].get_aabb()
	var base_y := cloud_y - 40.0
	# Footprint and height: the near row stands 25-150 m above the deck, rows behind rise higher.
	var kxz := rng.randf_range(0.42, 0.72) if ri == 0 else rng.randf_range(0.5, 0.95)
	var above := rng.randf_range(25.0, 150.0) if ri == 0 else rng.randf_range(60.0, 260.0) + ri * 30.0
	if key == "p08_":
		above = rng.randf_range(-10.0, 25.0)
	var ky := clampf((f.pos.y + above - base_y) / box.size.y, 0.35, 2.2)
	# Long facade parallel to the road: the model's X axis runs along the road.
	var yaw := atan2(ff.x, ff.z) - PI * 0.5 + (PI if side < 0.0 else 0.0) + rng.randf_range(-0.12, 0.12)
	if ri > 1:
		yaw += rng.randf_range(-0.6, 0.6)
	var basis := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(kxz, ky, kxz))
	var half_depth := box.size.z * 0.5 * kxz
	var gap := rng.randf_range(float(row[0]), float(row[1]))
	var off := track.half_width + gap + half_depth
	var p: Vector3 = f.pos + fr * off * side + ff * rng.randf_range(-12.0, 12.0)
	var radius := maxf(box.size.x, box.size.z) * 0.5 * kxz * (0.8 if ri == 0 else 1.0)
	var xf := Transform3D(basis, Vector3(p.x, base_y, p.z))
	if int(_nearest_biome(p).x) != BIOME_CITY or _dist_to_biome(p, BIOME_FRONTIER) < [300.0, 500.0, 1000.0, 1500.0][ri]:
		return
	if not _free_spot(p, radius):
		return
	if _road_clearance(lod[0], xf, float(row[0])) < float(row[0]) - 0.5:
		return
	_occupy(p, radius)
	_add_asset("towers", key, lod, xf, bool(row[4]))


func _place_fin(rng: RandomNumberGenerator, f: Track.Frame, fr: Vector3, ff: Vector3, side: float,
		row: Array, ri: int, p02: Array[Mesh]) -> void:
	if p02.is_empty():
		return
	var k: float = rng.randf_range(0.32, 0.6) if ri == 0 else [0.45, 0.7, 1.0, 1.3][rng.randi() % 4] * rng.randf_range(0.85, 1.15)
	# Fins lean their long face along the road near the deck, any way farther out.
	var yaw := atan2(ff.x, ff.z) - PI * 0.5 + rng.randf_range(-0.5, 0.5) if ri == 0 else rng.randf() * TAU
	# Variety beyond the moss-covered first row: split fins and fans in the second row,
	# riven spines (best alone) and fans farther out. Same spot, same turn, matched height.
	var lod := p02
	var key := "p02_"
	var hv := _pos_hash(f.pos + fr * side * 100.0 * float(ri + 1), 7.7)
	var size_k := 1.0
	if ri == 1 and hv < 0.3:
		key = "p20_" if hv < 0.15 else "p23_"
	elif ri >= 2 and hv < 0.42:
		key = "p22_" if hv < 0.16 else ("p23_" if hv < 0.3 else "p20_")
	if key != "p02_" and _has_variant(key.substr(0, 3)):
		lod = _variants[key.substr(0, 3)]
		size_k = {"p20_": 1.45, "p22_": 1.1, "p23_": 1.25}[key]
	else:
		key = "p02_"
	var basis := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * k * size_k)
	var box := lod[0].get_aabb()
	var gap := rng.randf_range(float(row[0]), float(row[1]))
	var off := track.half_width + gap + box.size.z * 0.5 * k * size_k
	var p: Vector3 = f.pos + fr * off * side + ff * rng.randf_range(-20.0, 20.0)
	var base_y := cloud_y - 70.0 * k
	var xf := Transform3D(basis, Vector3(p.x, base_y, p.z))
	var radius := box.size.x * 0.32 * k * size_k
	if key == "p22_":
		radius *= 1.6   # the riven spine reads best standing alone
	if int(_nearest_biome(p).x) != BIOME_FRONTIER or _dist_to_biome(p, BIOME_CITY) < [300.0, 500.0, 1000.0, 1500.0][ri]:
		return
	if not _free_spot(p, radius):
		return
	if _road_clearance(lod[0], xf, float(row[0])) < float(row[0]) - 0.5:
		return
	_occupy(p, radius)
	_add_asset("fins", key, lod, xf, bool(row[4]))
	# Use the exact same instance set and transforms as near P02. No new layout RNG.
	if bool(row[4]) and _moss_mesh != null and key == "p02_":
		scenery.add("fins", "near", "p07_violet", _moss_mesh, _moss_material, xf)
	# Near wall positions for the inspection camera.
	if ri == 0:
		moss_spots.append(xf * (box.position + box.size * Vector3(0.5, 0.57, 0.5)))


var moss_spots: Array[Vector3] = []
## Structures you pass close to, for the fly-by whooshes: [s, side (-1 left, 1 right),
## clearance from the road edge in m, size 0 small .. 2 large], sorted by s.
var flybys: Array = []
const FLYBY_REACH := 40.0


func _build_flybys() -> void:
	flybys.clear()
	var seen := {}
	for g in scenery.groups:
		if not (g["layer"] in ["towers", "fins", "landmarks"]) or not (g["band"] in ["near", "mid"]) or not g.has("xforms"):
			continue
		if g["mesh"] == _moss_mesh:
			continue
		for xf in g["xforms"]:
			var o: Vector3 = (xf as Transform3D).origin
			var id := "%d,%d" % [roundi(o.x), roundi(o.z)]
			if seen.has(id):
				continue
			var b := SceneryManager.mesh_box(g["mesh"], xf)
			var c := b.origin
			var near := _nearest_biome(c)
			if near.y > track.half_width + FLYBY_REACH + 400.0:
				continue
			var f := track.project(c, track.index_for_s(_nearest_s(c)))
			var across := 0.0
			var along := 0.0
			for ax in [b.basis.x, b.basis.y, b.basis.z]:
				across += absf((ax as Vector3).dot(f.right)) * 0.5
				along += absf((ax as Vector3).dot(f.fwd))
			var clear := absf(f.x) - across - track.half_width
			var top := c.y + absf(b.basis.y.y) * 0.5
			var bottom := c.y - absf(b.basis.y.y) * 0.5
			if clear > FLYBY_REACH or clear < -2.0 or bottom > f.pos.y + 2.0 or top < f.pos.y + 4.0:
				continue
			seen[id] = true
			var size := 0 if along < 45.0 else (1 if along < 100.0 else 2)
			flybys.append([f.s, signf(f.x), maxf(clear, 0.0), size])
	flybys.sort_custom(func(a, c): return float(a[0]) < float(c[0]))


func _nearest_s(p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	var best := INF
	var bi := 0
	for i in _biome_pts.size():
		var d := q.distance_squared_to(_biome_pts[i])
		if d < best:
			best = d
			bi = i
	return -300.0 + 25.0 * bi
var _variants := {}


func _has_variant(id: String) -> bool:
	return _variants.has(id) and not (_variants[id] as Array).is_empty()


## A stable 0..1 value for a place (used to pick variants without touching the layout RNG).
static func _pos_hash(p: Vector3, salt: float) -> float:
	var v := sin(p.x * 0.01271 + p.z * 0.03113 + salt * 12.9898) * 43758.5453
	return v - floorf(v)
var _moss_mesh: Mesh
var _moss_material: ShaderMaterial


## The P01 observatory ahead of a long Frontier straight, slightly off the line so it fills
## the view on the approach, and the P06 arch beside a later straight. Both turned to the road.
func _build_frontier_landmarks(_rng: RandomNumberGenerator) -> void:
	var fins_zone := {}
	for zone in placeholder_cfg.get("zones", []):
		if String(zone["kind"]) == "fins":
			fins_zone = zone
	if fins_zone.is_empty():
		return
	var z0 := float(fins_zone["from"])
	var z1 := float(fins_zone["to"])
	# [asset, search start (share of zone), how far ahead of the straight's end, side offset]
	for item in [["P01_Observatory", 0.05, 320.0, -150.0], ["P06_Arch", 0.55, 120.0, 230.0]]:
		var lod := AssetLib.lods(String(item[0]), true, 60.0)
		if lod.is_empty():
			continue
		var s := z0 + (z1 - z0) * float(item[1])
		var done := false
		while s < z1 - 600.0 and not done:
			# A straight of 400 m: little heading change.
			var fa := track.frame_at_s(s)
			var fb := track.frame_at_s(s + 400.0)
			var da := Vector3(fa.fwd.x, 0.0, fa.fwd.z).normalized()
			var db := Vector3(fb.fwd.x, 0.0, fb.fwd.z).normalized()
			if da.dot(db) > 0.985:
				var fr := Vector3(fb.right.x, 0.0, fb.right.z).normalized()
				for side in [1.0, -1.0]:
					var p: Vector3 = fb.pos + db * float(item[2]) + fr * float(item[3]) * side
					var to_road := Vector3(fb.pos.x - p.x, 0.0, fb.pos.z - p.z).normalized()
					var yaw := atan2(to_road.x, to_road.z)
					var base_y := cloud_y - 50.0
					var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, base_y, p.z))
					var box := lod[0].get_aabb()
					var radius := maxf(box.size.x, box.size.z) * 0.45
					if int(_nearest_biome(p).x) != BIOME_FRONTIER or not _free_spot(p, radius):
						continue
					if _road_clearance(lod[0], xf, 30.0) < 30.0:
						continue
					_occupy(p, radius)
					_add_asset("landmarks", String(item[0]).to_lower() + "_", lod, xf)
					done = true
					break
			s += 80.0


## Scale in the object's own axes (Basis.scaled() scales in parent space, which shears rotated boxes).
static func _ls(b: Basis, sc: Vector3) -> Basis:
	return b * Basis.from_scale(sc)
