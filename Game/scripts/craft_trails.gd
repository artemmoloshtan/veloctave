class_name CraftTrails
extends MeshInstance3D
## Long engine trails: one ribbon per nozzle, turned to face the camera, built fresh each
## frame from the positions the nozzles passed through. The ribbon starts at the nozzle's
## drawn (interpolated) position, so it never detaches from the craft.

const MAX_POINTS := 160

static var _noise: NoiseTexture2D

var source: Node3D
var offsets: Array[Vector3] = [CraftModel.NOZZLE_L, CraftModel.NOZZLE_R]
var life := 0.14          # seconds a point stays: at 90 m/s that is a 13 m trail
var boost_life := 0.24
var width := 0.4         # half-width at the nozzle, metres
var spread := 2.6         # how much wider the trail gets by its tail
var amount := 1.0
var boost := 0.0

var _pts: Array = []      # per nozzle: Array of [pos, time, odo]
var _time := 0.0
var _odo := 0.0
var _last_head := Vector3.ZERO
var _imesh: ImmediateMesh
var _mat: ShaderMaterial


static func noise_tex() -> NoiseTexture2D:
	if _noise == null:
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.frequency = 0.035
		fn.fractal_octaves = 3
		fn.seed = 5
		_noise = NoiseTexture2D.new()
		_noise.noise = fn
		_noise.width = 128
		_noise.height = 128
		_noise.seamless = true
		_noise.generate_mipmaps = true
	return _noise


## style: "hot", "mid", "cool" colours, "energy", "holo", "life", "boost_life", "width", "spread".
func setup(src: Node3D, style: Dictionary = {}) -> void:
	source = src
	top_level = true
	_imesh = ImmediateMesh.new()
	mesh = _imesh
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/engine_trail.gdshader")
	_mat.set_shader_parameter("noise_tex", noise_tex())
	for k in ["hot", "mid", "cool", "energy", "holo"]:
		if style.has(k):
			_mat.set_shader_parameter(k, style[k])
	life = float(style.get("life", life))
	boost_life = float(style.get("boost_life", boost_life))
	width = float(style.get("width", width))
	spread = float(style.get("spread", spread))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4000.0
	_pts = [[], []]


func clear() -> void:
	_pts = [[], []]
	if _imesh:
		_imesh.clear_surfaces()


## Call once per physics tick. ground_pos / ground_up: the road plane under the craft (a zero
## ground_up skips it). Each point keeps its plane so the camera-facing ribbon can be kept
## above the road: leaning hard, its lower half used to dip under the deck and be cut off in a
## straight line.
func sample(dt: float, strength: float, boosting: float, ground_pos := Vector3.ZERO, ground_up := Vector3.ZERO) -> void:
	_time += dt
	amount = strength
	boost = move_toward(boost, boosting, dt * 4.0)
	var xf := source.global_transform
	var head: Vector3 = xf * offsets[0]
	if _pts[0].size() > 0:
		_odo += head.distance_to(_last_head)
	_last_head = head
	var keep := lerpf(life, boost_life, boost)
	for i in offsets.size():
		var arr: Array = _pts[i]
		arr.push_front([xf * offsets[i], _time, _odo, ground_pos, ground_up])
		while arr.size() > MAX_POINTS or (arr.size() > 2 and _time - float(arr[arr.size() - 1][1]) > keep):
			arr.pop_back()


func _process(_dt: float) -> void:
	if _imesh == null or not is_visible_in_tree():
		return
	_imesh.clear_surfaces()
	var cam := get_viewport().get_camera_3d()
	if cam == null or _pts[0].size() < 2 or amount <= 0.01:
		return
	var cam_pos := cam.global_position
	var now := _time + Engine.get_physics_interpolation_fraction() * (1.0 / Engine.physics_ticks_per_second)
	var xf := source.get_global_transform_interpolated() if source.is_inside_tree() else source.global_transform
	var keep := lerpf(life, boost_life, boost)
	for i in offsets.size():
		var arr: Array = _pts[i]
		var n := arr.size()
		_imesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _mat)
		var head: Vector3 = xf * offsets[i]
		var prev := head
		var from_head := 0.0
		for j in range(-1, n):
			var p: Vector3 = head if j < 0 else arr[j][0]
			var t: float = now if j < 0 else float(arr[j][1])
			var odo: float = _odo if j < 0 else float(arr[j][2])
			var u := clampf((now - t) / keep, 0.0, 1.0)
			var nxt: Vector3 = arr[j + 1][0] if j + 1 < n else p + (p - prev)
			var tangent := (nxt - prev)
			if tangent.length_squared() < 1e-6:
				tangent = xf.basis.z
			var side := tangent.cross(p - cam_pos).normalized()
			var w := width * (1.0 + u * spread)
			# Keep both edges a little above the road under this point.
			var gi := 0 if j < 0 else j
			if n > 0:
				var gup: Vector3 = arr[gi][4]
				if gup != Vector3.ZERO:
					var gpos: Vector3 = arr[gi][3]
					var low := minf((p - side * w - gpos).dot(gup), (p + side * w - gpos).dot(gup))
					if low < 0.12:
						p += gup * (0.12 - low)
			# A flat ribbon seen along its own length collapses into a bright line (the piece
			# right behind the nozzles, seen from the chase camera): fade it out there.
			var along := absf(tangent.normalized().dot((p - cam_pos).normalized()))
			from_head += p.distance_to(prev)
			# The first couple of metres sit inside the exhaust plume; starting the ribbon there
			# only shows its edge as a stray sliver beside the nozzles.
			var start := smoothstep(0.8, 2.6, from_head)
			var col := Color(u, amount * start * (1.0 - smoothstep(0.82, 0.97, along)), boost, 1.0)
			_imesh.surface_set_color(col)
			_imesh.surface_set_uv(Vector2(odo, 0.0))
			_imesh.surface_add_vertex(p - side * w)
			_imesh.surface_set_color(col)
			_imesh.surface_set_uv(Vector2(odo, 1.0))
			_imesh.surface_add_vertex(p + side * w)
			prev = p
			if u >= 1.0:
				break
		_imesh.surface_end()
