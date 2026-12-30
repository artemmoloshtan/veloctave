extends SceneTree
# Whole-city views from the road with the song playing, plus graphics time per frame.
var main: Node
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var out := OS.get_cmdline_user_args()[0].trim_prefix("--out=")
	await process_frame
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	Engine.max_fps = 60
	var w: WorldFx = main.world
	main.set_physics_process(false); main.set_process(false)
	for n in main.ui.find_children("*", "CanvasItem", true, false): n.visible = false
	main.menu_music.stop(); main.player.visible = false
	var cam := Camera3D.new(); cam.fov = 72.0; cam.far = 12000.0; root.add_child(cam); cam.current = true
	w.pal_lock = true
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var city := []
	var s := 0.0
	while s < main.track.finish_s:
		if int(w._nearest_biome(main.track.frame_at_s(s).pos).x) == 0: city.append(s)
		s += 50.0
	var views := [[0.05, "breakdown", 74.0, false], [0.3, "dim", 74.0, false], [0.55, "dim", 80.0, false], [0.9, "reveal2", 150.0, true]]
	for i in views.size():
		var v: Array = views[i]
		var f = main.track.frame_at_s(city[int(v[0] * city.size())])
		w.preview_palette(v[1]); w.revealed2 = v[3]
		cam.global_position = f.pos + Vector3.UP * 12.0
		var fw := Vector3(f.fwd.x, 0.05, f.fwd.z).normalized()
		cam.look_at(cam.global_position + fw, Vector3.UP)
		main.clock.preview(v[2]); main.clock.player.volume_db = main.clock.trim_db
		var sum := 0.0; var n := 0
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 2600:
			w.camera_pos = cam.global_position; w.update(main.clock, 0.016)
			main.city_probe.follow(main.track, city[int(v[0] * city.size())])
			await process_frame
			if Time.get_ticks_msec() - t0 > 1500: sum += RenderingServer.viewport_get_measured_render_time_gpu(rid); n += 1
		for k in 2:
			for q in 8: w.update(main.clock, 0.016); await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/city_%d_%d.png" % [out, i, k])
		print("VIEW ", i, " s ", city[int(v[0] * city.size())], " gpu ms ", snappedf(sum / n, 0.01), " frames ", n)
	quit()
