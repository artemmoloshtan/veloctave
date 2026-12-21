class_name CityProbe
extends Node
## Reflections for the tower glass. Six 90-degree views of the city are rendered from a point
## a little ahead on the track, one face per frame, into a 3 x 2 atlas that the glass samples
## (with a parallax sphere, so nearby towers line up better). Works in every renderer: the
## Compatibility renderer has no ReflectionProbe and the Mobile renderer has no screen-space
## reflections. Re-baked every 600 m of track. Two atlases take turns: the reflections
## cross-fade from the previous bake to the new one over FADE_TIME, so they never jump.

const SIZE := 256
## Render layer for things the reflection views leave out (the road). The game camera sees
## every layer; the probe camera only layer 1.
const NOT_IN_PROBE := 2
## Each view is shrunk to this size and scaled back up before it goes into the atlas, which
## blurs the reflection (about four texels at 256): glass that reads as glass, not a mirror.
const BLUR_SIZE := 64
const RADIUS := 520.0
const SPACING := 600.0
const FADE_TIME := 1.5
## Camera forward and up per atlas cell. Must match probe_face() in scenery.gdshaderinc.
const FACES := [
	[Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(-1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(0, 0, 1)], [Vector3(0, -1, 0), Vector3(0, 0, -1)],
	[Vector3(0, 0, 1), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(0, 1, 0)],
]

var vp: SubViewport
var cam: Camera3D
var atlas: Image
var texs: Array[ImageTexture] = []
var centers := [Vector4.ZERO, Vector4.ZERO]
var cur := 0                 # which of the two textures is "current"
var mix_k := 1.0
var busy := false
var baked_s := -INF
var active := false


func _ready() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.msaa_3d = Viewport.MSAA_DISABLED
	cam = Camera3D.new()
	cam.fov = 90.0
	cam.near = 0.5
	cam.far = 5000.0
	cam.cull_mask = 1
	vp.add_child(cam)
	add_child(vp)
	atlas = Image.create(SIZE * 3, SIZE * 2, false, Image.FORMAT_RGBA8)
	atlas.fill(Color(0, 0, 0, 1))
	texs = [ImageTexture.create_from_image(atlas), ImageTexture.create_from_image(atlas)]
	_publish()


func _process(dt: float) -> void:
	if mix_k < 1.0:
		mix_k = minf(1.0, mix_k + dt / FADE_TIME)
		RenderingServer.global_shader_parameter_set("probe_mix", smoothstep(0.0, 1.0, mix_k))


func _publish() -> void:
	RenderingServer.global_shader_parameter_set("probe_atlas", texs[cur])
	RenderingServer.global_shader_parameter_set("probe_center", centers[cur])
	RenderingServer.global_shader_parameter_set("probe_atlas_prev", texs[1 - cur])
	RenderingServer.global_shader_parameter_set("probe_center_prev", centers[1 - cur])
	RenderingServer.global_shader_parameter_set("probe_mix", smoothstep(0.0, 1.0, mix_k))


## Call every frame: bakes again when the pod nears the edge of the current probe.
func follow(track: Track, s: float) -> void:
	if not active or busy:
		return
	if absf(s - baked_s) > SPACING * 0.5:
		var at_s := s + SPACING * 0.5
		var f := track.frame_at_s(clampf(at_s, track.begin_s, track.end_s))
		# A jump (restart, menu to race) has nothing worth fading from.
		bake(f.pos + Vector3(0.0, 30.0, 0.0), absf(s - baked_s) < SPACING * 2.0)
		baked_s = at_s


func set_active(on: bool) -> void:
	active = on
	if not on:
		baked_s = -INF
		# Reflections off (Settings > Graphics): no bakes, and the glass falls back to its
		# simple sky reflection.
		centers = [Vector4.ZERO, Vector4.ZERO]
		mix_k = 1.0
		_publish()


func bake(center: Vector3, fade := true) -> void:
	if busy:
		return
	busy = true
	for i in FACES.size():
		var fwd: Vector3 = FACES[i][0]
		var up: Vector3 = FACES[i][1]
		cam.global_transform = Transform3D(Basis.looking_at(fwd, up), center)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		# Two frames: on some GPU back ends (Metal) the view is read back a frame after it was
		# drawn, so a single wait could copy the previous face (or, on the first bake, black)
		# into this face's cell, and every tower facing that way reflected black.
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		var img := vp.get_texture().get_image()
		if img == null:
			continue
		img.convert(Image.FORMAT_RGBA8)
		_blur(img)
		# A view that came back black (nothing drawn yet) keeps what the cell held before; on
		# a fresh bake (nothing to keep), a flat sky-coloured cell beats a black one.
		if _mean_luma(img) < 0.004:
			if not fade:
				img.fill(_sky_guess())
			else:
				continue
		atlas.blit_rect(img, Rect2i(0, 0, SIZE, SIZE), Vector2i((i % 3) * SIZE, (i / 3) * SIZE))
	# Write into the older texture, then make it current and fade over to it.
	var nxt := 1 - cur
	texs[nxt].update(atlas)
	centers[nxt] = Vector4(center.x, center.y, center.z, RADIUS)
	cur = nxt
	if not fade or centers[1 - cur].w <= 0.0:
		centers[1 - cur] = centers[cur]
		texs[1 - cur].update(atlas)
		mix_k = 1.0
	else:
		mix_k = 0.0
	_publish()
	if OS.get_cmdline_user_args().has("--probedump"):
		atlas.save_png("/tmp/probe_atlas.png")
		print("PROBE baked at ", center)
	busy = false


## Halve step by step (each step averages 2 x 2 pixels, so nothing flickers), then scale back
## up with cubic filtering.
func _blur(img: Image) -> void:
	var n := SIZE
	while n > BLUR_SIZE:
		n >>= 1
		img.resize(n, n, Image.INTERPOLATE_BILINEAR)
	img.resize(SIZE, SIZE, Image.INTERPOLATE_CUBIC)


func _mean_luma(img: Image) -> float:
	var sum := 0.0
	for y in range(4, SIZE, 16):
		for x in range(4, SIZE, 16):
			sum += img.get_pixel(x, y).get_luminance()
	return sum / float((SIZE / 16) * (SIZE / 16))


func _sky_guess() -> Color:
	var c: Vector3 = RenderingServer.global_shader_parameter_get("sky_hor")
	return Color(c.x, c.y, c.z, 1.0)
