extends SceneTree
# Films real placed buildings, one at a time, with the song playing (silent audio driver).
#   godot --audio-driver Dummy --path Game --script res://tools/window_check.gd -- --out=<dir> --types=P03_Tower,P10_Tower [--from=74] [--glow]
# For every type and distance: FRAMES pictures in a row, cut to the building, side by side in one PNG.
const FRAMES := 6
const GAP := 0.13
const DIST := {"near": 170.0, "mid": 600.0, "far": 1700.0, "horizon": 3300.0}
var args := {}
var main: Node
var w: WorldFx
var cam: Camera3D

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	run.call_deferred()

func tick() -> void:
	w.camera_pos = cam.global_position
	w.update(main.clock, 0.016)

func levels() -> String:
	var t := ""
	for v in main.get_node("AudioViz")._lvl: t += "%d " % int(v * 100.0)
	return t

func run() -> void:
	await process_frame
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	Engine.max_fps = 60
	w = main.world
	main.set_physics_process(false)
	main.set_process(false)
	main.ui.visible = false
	for n in main.ui.find_children("*", "CanvasItem", true, false): n.visible = false
	main.menu_music.stop()
	main.player.visible = false; main.track.visible = false; main.edge_field.visible = false
	cam = Camera3D.new(); cam.fov = 60.0; cam.near = 1.0; cam.far = 12000.0
	root.add_child(cam); cam.current = true
	w.pal_lock = true
	w.preview_palette("dim")
	w.revealed2 = args.has("glow")
	var from := float(args.get("from", "74"))
	main.clock.preview(from)
	main.clock.player.volume_db = main.clock.trim_db
	for type in String(args["types"]).split(","):
		for band in String(args.get("bands", "near,mid,far,horizon")).split(","):
			await film(type, band, from)
	quit()

func pick(type: String, band: String) -> Dictionary:
	# An instance that shares its group with others where there is one, else a single one.
	var asset := AssetLib.lods(type, true, 70.0 if type == "P05_Skyline" else 80.0) if type != "MARKER" else ([] as Array[Mesh])
	var best := {}
	for g in w.scenery.groups:
		if not g.has("xforms") or g["band"] != band or not g["mesh"] in asset: continue
		if best.is_empty() or (int(g["count"]) > 1 and int(best["g"]["count"]) == 1):
			best = {"g": g, "i": 0}
	if best.is_empty() and type == "MARKER":
		for g in w.scenery.groups:
			if g["layer"] == "markers": return {"g": g, "i": -1}
	return best

func film(type: String, band: String, from: float) -> void:
	var sel := pick(type, band)
	if sel.is_empty():
		print("CASE ", type, " ", band, " none placed"); return
	var g: Dictionary = sel["g"]
	var node: GeometryInstance3D = g["node"]
	var xf: Transform3D = g["xforms"][sel["i"]] if sel["i"] >= 0 else node.global_transform
	var mesh: Mesh = g["mesh"] if sel["i"] >= 0 else (node as MeshInstance3D).mesh
	# Alone in view: other groups hidden, the group's other towers shrunk away (its centre stays).
	for o in w.scenery.groups: o["node"].visible = o["node"] == node
	var keep := []
	if sel["i"] >= 0:
		var mm := (node as MultiMeshInstance3D).multimesh
		for i in mm.instance_count:
			keep.append(mm.get_instance_transform(i))
			if i != sel["i"]: mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), mm.get_instance_transform(i).origin))
	var box := xf * mesh.get_aabb()
	var top := box.end.y
	var bottom := maxf(box.position.y, w.cloud_y + 10.0)
	var mid := Vector3(box.get_center().x, (top + bottom) * 0.5, box.get_center().z)
	var ang := deg_to_rad(28.0)
	var dirv := (xf.basis.z.normalized() * cos(ang) + xf.basis.x.normalized() * sin(ang)).normalized()
	if band == "near" and type != "MARKER":
		mid.y = bottom + (top - bottom) * 0.3
		cam.global_position = xf.origin + dirv * 150.0; cam.global_position.y = bottom + 60.0
	else:
		cam.global_position = mid + dirv * (float(DIST[band]) + box.size.z * 0.5) + Vector3.UP * 25.0
	cam.look_at(mid, Vector3.UP)
	main.clock.player.play(from)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1300:
		tick(); await process_frame
	var a := Vector2(INF, INF); var b := -a
	for k in 8:
		var c := box.get_endpoint(k)
		c.y = clampf(c.y, bottom - 5.0, top)
		if cam.is_position_behind(c): continue
		var p := cam.unproject_position(c); a = a.min(p); b = b.max(p)
	var row: Image
	var cr: Rect2i
	for f in FRAMES:
		var due := t0 + 1300 + int(f * GAP * 1000.0)
		while Time.get_ticks_msec() < due:
			tick(); await process_frame
		tick()
		await RenderingServer.frame_post_draw
		var lv := levels()
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		if row == null:
			var sc := Vector2(img.get_size()) / root.get_visible_rect().size
			cr = Rect2i(Vector2i(a * sc) - Vector2i(4, 4), Vector2i((b - a) * sc) + Vector2i(8, 8)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			row = Image.create(cr.size.x * FRAMES, cr.size.y, false, Image.FORMAT_RGB8)
		row.blit_rect(img, cr, Vector2i(cr.size.x * f, 0))
		print("  ", type, " ", band, " f", f, " song ", snappedf(main.clock.player.get_playback_position(), 0.01), " levels ", lv)
	row.save_png("%s/%s_%s.png" % [args["out"], type, band])
	print("CASE ", type, " ", band, " group of ", g["count"], " frame ", cr.size, " scale ", xf.basis.get_scale())
	if sel["i"] >= 0:
		for i in keep.size(): (node as MultiMeshInstance3D).multimesh.set_instance_transform(i, keep[i])

