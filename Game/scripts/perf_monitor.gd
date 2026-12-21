class_name PerfMonitor
extends CanvasLayer
## Performance monitoring.
## Overlay (P): frame time, rolling median and 95th percentile, GPU and CPU render time,
## draw calls, primitives, objects and video memory.
## Recorder: every frame of a run into a CSV, plus a JSON summary with medians,
## percentiles, slow-frame counts, spikes, per-section breakdown and hardware details.

var label: Label
var overlay := false
var _vp_rid: RID
var _ring := PackedFloat32Array()
var _ring_gpu := PackedFloat32Array()
var _ring_i := 0
const RING := 300

var recording := false
var rec_meta := {}
var _rows := PackedStringArray()
var _ft := PackedFloat32Array()
var _gpu := PackedFloat32Array()
var _cpu := PackedFloat32Array()
var _draws := PackedInt32Array()
var _prims := PackedInt32Array()
var _game := PackedFloat32Array()   # CPU game time: process + physics, ms
var _sections := {}         # name -> {ft: PackedFloat32Array, draws: max, prims: max}
var context := {"t": 0.0, "s": 0.0, "section": "", "speed": 0.0}
var warmup := 2.0
var _rec_time := 0.0
var _hitches: Array = []
# CPU time spent in game code (every _process and _physics_process callback) per frame.
# Godot's own Performance time monitors are one-second averages, so this is measured directly:
# this node runs first in each pass and the end marker child runs last.
var _proc_start := 0
var _phys_start := 0
var _phys_acc := 0
var _last_game := 0.0


class EndMarker:
	extends Node
	var pm
	func _ready() -> void:
		process_priority = 1 << 30
		process_physics_priority = 1 << 30
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _process(_d: float) -> void:
		pm._last_game = float(Time.get_ticks_usec() - pm._proc_start + pm._phys_acc) / 1000.0
		pm._phys_acc = 0
	func _physics_process(_d: float) -> void:
		pm._phys_acc += Time.get_ticks_usec() - pm._phys_start


func _physics_process(_d: float) -> void:
	_phys_start = Time.get_ticks_usec()


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -(1 << 30)
	process_physics_priority = -(1 << 30)
	var em := EndMarker.new()
	em.pm = self
	get_tree().root.add_child.call_deferred(em)
	_vp_rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp_rid, true)
	label = Label.new()
	label.add_theme_font_size_override("font_size", 16)
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Menlo", "SF Mono", "DejaVu Sans Mono", "Consolas", "monospace"])
	label.add_theme_font_override("font", mono)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 5)
	# Upper left, under the race position, clear of the route map and hull at the lower left.
	label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	label.size = Vector2(560, 220)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.visible = false
	add_child(label)
	_ring.resize(RING)
	_ring_gpu.resize(RING)


func set_overlay(on: bool) -> void:
	overlay = on
	label.visible = on


func _process(delta: float) -> void:
	_proc_start = Time.get_ticks_usec()
	var ms := delta * 1000.0
	var gpu := RenderingServer.viewport_get_measured_render_time_gpu(_vp_rid)
	var cpu := RenderingServer.viewport_get_measured_render_time_cpu(_vp_rid) + RenderingServer.get_frame_setup_time_cpu()
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var prims := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	_ring[_ring_i % RING] = ms
	_ring_gpu[_ring_i % RING] = gpu
	_ring_i += 1
	if recording:
		_record(ms, gpu, cpu, _last_game, draws, prims, delta)
	if overlay:
		var n := mini(_ring_i, RING)
		var arr := _ring.slice(0, n)
		var garr := _ring_gpu.slice(0, n)
		var objs := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		var vram := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
		var sz := get_viewport().get_visible_rect().size
		var sc := get_viewport().scaling_3d_scale
		var k := sz.y / 900.0          # the HUD's own scale (mockup 1600 x 900)
		label.position = Vector2(60.0, 228.0) * k
		label.add_theme_font_size_override("font_size", maxi(10, roundi(14.0 * k)))
		label.text = "%3d fps   frame %5.2f ms   med %5.2f  p95 %5.2f\n" % [Engine.get_frames_per_second(), ms, _pct(arr, 0.5), _pct(arr, 0.95)] + \
			"GPU %5.2f ms (p95 %5.2f)   CPU render %5.2f  game %5.2f ms\n" % [gpu, _pct(garr, 0.95), cpu, _last_game] + \
			"draws %d   primitives %s   objects %d\n" % [draws, _k(prims), objs] + \
			"VRAM %.0f MB   3D %dx%d   %s\n" % [vram, roundi(sz.x * sc), roundi(sz.y * sc), RenderingServer.get_current_rendering_method()] + \
			"%s   %.0f m   %s" % [context.get("section", ""), float(context.get("s", 0.0)), "REC" if recording else ""]


static func _k(n: int) -> String:
	return "%.1fk" % (n / 1000.0) if n < 1000000 else "%.2fM" % (n / 1000000.0)


static func _pct(arr: PackedFloat32Array, q: float) -> float:
	if arr.is_empty():
		return 0.0
	var a := arr.duplicate()
	a.sort()
	return a[clampi(roundi(q * (a.size() - 1)), 0, a.size() - 1)]


# ------------------------------------------------------------------ recording

func start_recording(meta: Dictionary) -> void:
	recording = true
	rec_meta = meta
	_rows = PackedStringArray(["t,s,section,speed,frame_ms,gpu_ms,cpu_ms,game_ms,draws,primitives"])
	_ft.clear(); _gpu.clear(); _cpu.clear(); _draws.clear(); _prims.clear(); _game.clear()
	_sections.clear()
	_hitches.clear()
	_rec_time = 0.0


func _record(ms: float, gpu: float, cpu: float, game: float, draws: int, prims: int, delta: float) -> void:
	_rec_time += delta
	var sec := String(context.get("section", ""))
	_rows.append("%.3f,%.1f,%s,%.1f,%.3f,%.3f,%.3f,%.3f,%d,%d" % [float(context.get("t", 0.0)), float(context.get("s", 0.0)), sec, float(context.get("speed", 0.0)), ms, gpu, cpu, game, draws, prims])
	if _rec_time < warmup:
		if ms > 50.0:
			_hitches.append({"t": snappedf(_rec_time, 0.01), "ms": snappedf(ms, 0.1), "section": sec, "warmup": true})
		return
	_ft.append(ms); _gpu.append(gpu); _cpu.append(cpu); _game.append(game); _draws.append(draws); _prims.append(prims)
	if ms > 33.4:
		_hitches.append({"t": snappedf(_rec_time, 0.01), "ms": snappedf(ms, 0.1), "section": sec, "s": roundi(float(context.get("s", 0.0)))})
	if not _sections.has(sec):
		_sections[sec] = {"ft": [], "gpu": [], "game": [], "draws": 0, "prims": 0}
	var d: Dictionary = _sections[sec]
	(d["ft"] as Array).append(ms)
	(d["gpu"] as Array).append(gpu)
	(d["game"] as Array).append(game)
	d["draws"] = maxi(int(d["draws"]), draws)
	d["prims"] = maxi(int(d["prims"]), prims)


func stop_recording(out_dir: String, label_name: String) -> Dictionary:
	recording = false
	var summary := {
		"label": label_name,
		"meta": rec_meta,
		"hardware": hardware(),
		"frames": _ft.size(),
		"seconds": snappedf(_rec_time, 0.01),
		"frame_ms": _stats(_ft),
		"gpu_ms": _stats(_gpu),
		"cpu_render_ms": _stats(_cpu),
		"cpu_game_ms": _stats(_game),
		"refresh_hz": DisplayServer.screen_get_refresh_rate(),
		"draw_calls": {"median": _ipct(_draws, 0.5), "p95": _ipct(_draws, 0.95), "max": _imax(_draws)},
		"primitives": {"median": _ipct(_prims, 0.5), "p95": _ipct(_prims, 0.95), "max": _imax(_prims)},
		"frames_over_16_7ms_pct": _over(_ft, 16.7),
		"frames_over_33_4ms_pct": _over(_ft, 33.4),
		"missed_frames_pct": _over(_ft, 1500.0 / maxf(DisplayServer.screen_get_refresh_rate(), 1.0)),
		"gpu_over_16_7ms_pct": _over(_gpu, 16.7),
		"gpu_over_14ms_pct": _over(_gpu, 14.0),
		"hitches": _hitches.slice(0, 40),
		"sections": _section_table(),
	}
	DirAccess.make_dir_recursive_absolute(out_dir)
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var base := "%s/%s_%s" % [out_dir, stamp, label_name]
	var fj := FileAccess.open(base + ".json", FileAccess.WRITE)
	if fj:
		fj.store_string(JSON.stringify(summary, "  "))
	var fc := FileAccess.open(base + ".csv", FileAccess.WRITE)
	if fc:
		fc.store_string("\n".join(_rows))
	summary["files"] = [base + ".json", base + ".csv"]
	return summary


func _section_table() -> Array:
	var out: Array = []
	for k in _sections.keys():
		var d: Dictionary = _sections[k]
		var ft := PackedFloat32Array(d["ft"])
		var g := PackedFloat32Array(d["gpu"])
		out.append({"section": k, "frames": ft.size(), "median_ms": snappedf(_pct(ft, 0.5), 0.01),
			"p95_ms": snappedf(_pct(ft, 0.95), 0.01), "gpu_median_ms": snappedf(_pct(g, 0.5), 0.01),
			"gpu_p95_ms": snappedf(_pct(g, 0.95), 0.01), "game_p95_ms": snappedf(_pct(PackedFloat32Array(d["game"]), 0.95), 0.01),
			"max_draws": d["draws"], "max_primitives": d["prims"]})
	out.sort_custom(func(a, b): return float(a["gpu_p95_ms"]) > float(b["gpu_p95_ms"]))
	return out


static func _stats(arr: PackedFloat32Array) -> Dictionary:
	if arr.is_empty():
		return {}
	var sum := 0.0
	for v in arr:
		sum += v
	return {"mean": snappedf(sum / arr.size(), 0.01), "median": snappedf(_pct(arr, 0.5), 0.01),
		"p95": snappedf(_pct(arr, 0.95), 0.01), "p99": snappedf(_pct(arr, 0.99), 0.01), "max": snappedf(_pct(arr, 1.0), 0.01)}


static func _ipct(arr: PackedInt32Array, q: float) -> int:
	if arr.is_empty():
		return 0
	var a := arr.duplicate()
	a.sort()
	return a[clampi(roundi(q * (a.size() - 1)), 0, a.size() - 1)]


static func _imax(arr: PackedInt32Array) -> int:
	var m := 0
	for v in arr:
		m = maxi(m, v)
	return m


static func _over(arr: PackedFloat32Array, limit: float) -> float:
	if arr.is_empty():
		return 0.0
	var c := 0
	for v in arr:
		if v > limit:
			c += 1
	return snappedf(100.0 * c / arr.size(), 0.01)


func hardware() -> Dictionary:
	var vp := get_viewport()
	var sz := vp.get_visible_rect().size
	return {
		"os": OS.get_name() + " " + OS.get_version(),
		"model": OS.get_model_name(),
		"cpu": OS.get_processor_name(),
		"cpu_threads": OS.get_processor_count(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"gpu_vendor": RenderingServer.get_video_adapter_vendor(),
		"graphics_api": RenderingServer.get_video_adapter_api_version(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"godot": Engine.get_version_info()["string"],
		"debug_build": OS.is_debug_build(),
		"window_px": [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		"viewport_px": [roundi(sz.x), roundi(sz.y)],
		"scale_3d": vp.scaling_3d_scale,
		"render_3d_px": [roundi(sz.x * vp.scaling_3d_scale), roundi(sz.y * vp.scaling_3d_scale)],
		"screen_scale": DisplayServer.screen_get_scale(),
		"vsync": DisplayServer.window_get_vsync_mode(),
		"msaa_3d": vp.msaa_3d,
	}
