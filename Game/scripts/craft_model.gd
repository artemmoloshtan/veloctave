class_name CraftModel
extends RefCounted
## The C01 pod (model M04) for the player, and the same model drawn as a hologram for the
## opponents and the time-trial ghost. Nose points to -Z, engines at x = ±0.7, z = +2.8.

const PATH := "res://models/Active/C01_Dimension_M04_game.glb"
const NOZZLE_L := Vector3(-0.7, 0.007, 2.74)
const NOZZLE_R := Vector3(0.7, 0.007, 2.74)

static var _scene: PackedScene
static var _holo_shader: Shader


static func instance() -> Node3D:
	if _scene == null and ResourceLoader.exists(PATH):
		_scene = load(PATH)
	if _scene:
		return _scene.instantiate()
	return CraftPrimitives.make_pod(Color(0.12, 0.13, 0.15), Color(1.0, 0.45, 0.05))


## The pod as a hologram in `tint`. Every surface gets the hologram shader; the engine throats
## and amber lines get a brighter copy so the engines still read as the hottest part.
static func hologram(tint: Color) -> Node3D:
	if _holo_shader == null:
		_holo_shader = load("res://scripts/hologram.gdshader")
	var root := instance()
	var body := ShaderMaterial.new()
	body.shader = _holo_shader
	body.set_shader_parameter("tint", tint)
	body.set_shader_parameter("core", 0.0)
	var hot := body.duplicate() as ShaderMaterial
	hot.set_shader_parameter("core", 1.0)
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Cockpit and engine internals only add clutter inside a see-through shell.
		var nm := String(mi.name).to_lower()
		for skip in ["seat", "head", "bulkhead", "instrument", "stator", "inlet guide", "undertray", "brake well", "index bed"]:
			if nm.contains(skip):
				mi.visible = false
		if mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(si)
			var mname := String(m.resource_name).to_lower() if m else ""
			var glow := mname.contains("plasma") or mname.contains("filament") or mname.contains("saffron")
			mi.set_surface_override_material(si, hot if glow else body)
	root.set_meta("holo_mats", [body, hot])
	return root


static func set_hologram_param(root: Node3D, key: String, value: Variant) -> void:
	for m in root.get_meta("holo_mats", []):
		(m as ShaderMaterial).set_shader_parameter(key, value)
