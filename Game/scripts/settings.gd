class_name GameSettings
extends RefCounted
## Player settings and records, saved in user:// between sessions.

const PATH := "user://settings.cfg"
const RECORDS := "user://records.cfg"

var values := {
	"music_volume": 0.8, "sfx_volume": 0.8, "ducking": true, "widen": true,
	"reduced_motion": false, "steady_lights": false, "show_hints": true,
	"show_minimap": true, "show_debug": false, "audio_offset_ms": 0, "fullscreen": false,
	"render_scale": 1.0, "shadows": true, "scenery_detail": true, "wisps": true, "reflections": true, "perf_overlay": false,
	"auto_accelerate": true, "motion_blur": true,
}
var records := ConfigFile.new()


func load_all() -> void:
	_migrate_user_dir()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		for k in values.keys():
			values[k] = cfg.get_value("settings", k, values[k])
	records.load(RECORDS)


func save() -> void:
	var cfg := ConfigFile.new()
	for k in values.keys():
		cfg.set_value("settings", k, values[k])
	cfg.save(PATH)


func get_v(key: String) -> Variant:
	return values.get(key)


func set_v(key: String, value: Variant) -> void:
	values[key] = value
	save()


func best_time(mode: String) -> float:
	return float(records.get_value(mode, "best_time", -1.0))


func best_splits(mode: String) -> Array:
	return records.get_value(mode, "splits", [])


## Returns true if this was a new record.
func submit(mode: String, time: float, splits: Array) -> bool:
	var best := best_time(mode)
	if best < 0.0 or time < best:
		records.set_value(mode, "best_time", time)
		records.set_value(mode, "splits", splits)
		records.save(RECORDS)
		return true
	return false


## Saves used to live in Godot's generic folder (Application Support/Godot/app_userdata/veloctave).
## The game now keeps them in its own folder (Application Support/veloctave); the first start
## after the change copies settings, records and the time-trial run across.
func _migrate_user_dir() -> void:
	if FileAccess.file_exists(PATH) or FileAccess.file_exists(RECORDS):
		return
	var old := OS.get_data_dir().path_join("Godot/app_userdata/veloctave")
	if not DirAccess.dir_exists_absolute(old) or ProjectSettings.globalize_path("user://").begins_with(old):
		return
	for f in ["settings.cfg", "records.cfg", "ghost_trial.bin"]:
		var src := old.path_join(f)
		if FileAccess.file_exists(src):
			DirAccess.copy_absolute(src, "user://" + f)
