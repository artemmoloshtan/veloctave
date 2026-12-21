class_name AssetLib
extends RefCounted
## Game copies of the Batch 01, track signal, gate and environment models
## (exported from the Blender masters by export_assets.py into models/Active/).
## Each GLB holds one joined mesh per level of detail: LOD0 (near), LOD1 (mid), LOD2 (far).
## Scenery pieces get the scenery shader (bases fade into the cloud sea, lit parts follow the
## district glow); track pieces keep their own materials.
## VEL towers (P03, P10, P21, P24, remodelled in Blender with VEL_ materials) carry a facade mask
## next to the GLB, <asset>_GlassMask.png: their glass uses it for frames and rooms instead of
## the world-space window grid.

const DIR := "res://models/Active/"

static var _cache := {}
static var _noise: Texture2D


static func set_noise(t: Texture2D) -> void:
	_noise = t


## The LOD meshes of an asset. scenery = true converts materials to the scenery shader.
static func lods(asset: String, scenery := true, fade_h := 70.0) -> Array[Mesh]:
	var key := "%s|%s|%d" % [asset, scenery, int(fade_h)]
	if _cache.has(key):
		return _cache[key]
	var out: Array[Mesh] = []
	var path := DIR + asset + ".glb"
	if not ResourceLoader.exists(path):
		push_warning("missing asset " + path)
		_cache[key] = out
		return out
	var root: Node = (load(path) as PackedScene).instantiate()
	var box := AABB()
	for i in 3:
		var mi := root.find_child("LOD%d" % i, true, false) as MeshInstance3D
		if mi == null or mi.mesh == null:
			break
		var m: Mesh = mi.mesh.duplicate()
		if i == 0:
			box = m.get_aabb()   # the visualiser spans LOD0's box on every level
		for si in m.get_surface_count():
			var src := m.surface_get_material(si) as BaseMaterial3D
			var mat: Material = _convert(src, scenery, fade_h, asset) if scenery else _fix(src)
			if mat is ShaderMaterial:
				(mat as ShaderMaterial).set_shader_parameter("viz_min", box.position)
				(mat as ShaderMaterial).set_shader_parameter("viz_size", box.size)
			m.surface_set_material(si, mat)
		if i == 0 and asset == "P03_Tower" and m is ArrayMesh:
			_close_garden(m as ArrayMesh)
		out.append(m)
	root.free()
	# Fewer than three LODs: repeat the coarsest.
	while out.size() > 0 and out.size() < 3:
		out.append(out[out.size() - 1])
	_cache[key] = out
	return out


## P03's sky garden sits in a notch cut into one corner of the tower, and the model has no
## walls on the notch's two inner sides: looking into the garden, you saw straight through
## the building to the sky. Two facade walls (same glass, windows mapped like the rest of the
## facade) close it: x = -2.0 facing +x and z = -9.0 facing +z, over the garden's storey.
static func _close_garden(m: ArrayMesh) -> void:
	var glass: Material
	for si in m.get_surface_count():
		var mat := m.surface_get_material(si)
		if mat and String(mat.resource_name).to_lower() == "vel_glass":
			glass = mat
	if glass == null:
		return
	var y0 := 79.0
	var y1 := 101.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [corner a, corner b along the wall, normal]
	var walls := [[Vector3(-2.0, 0, 22.2), Vector3(-2.0, 0, -9.6), Vector3(1, 0, 0)],
		[Vector3(-2.6, 0, -9.0), Vector3(45.8, 0, -9.0), Vector3(0, 0, 1)]]
	for w in walls:
		var a: Vector3 = w[0]
		var b: Vector3 = w[1]
		var n: Vector3 = w[2]
		var length := a.distance_to(b)
		# Facade UVs: about 60.8 m per tile across and 56.7 m per tile up, as on the model.
		var quad := [[a, 0.0, y0], [b, length, y0], [b, length, y1], [a, 0.0, y1]]
		for k in [0, 2, 1, 0, 3, 2]:
			var c: Array = quad[k]
			st.set_normal(n)
			st.set_uv(Vector2(float(c[1]) / 60.8, 0.9876 - float(c[2]) / 56.7))
			st.add_vertex(Vector3((c[0] as Vector3).x, float(c[2]), (c[0] as Vector3).z))
	st.generate_tangents()
	st.set_material(glass)
	st.commit(m)


## Highest local point of a mesh.
static func top_point(m: Mesh) -> Vector3:
	var best := Vector3(0, -INF, 0)
	for si in m.get_surface_count():
		var arr := m.surface_get_arrays(si)
		for v: Vector3 in arr[Mesh.ARRAY_VERTEX]:
			if v.y > best.y:
				best = v
	return best


static func _name(src: BaseMaterial3D) -> String:
	return String(src.resource_name).to_lower() if src else ""


## Material values that did not survive the glTF export (procedural glass and stone),
## replaced with the colours from the review renders.
static func _overrides(n: String) -> Dictionary:
	if n == "vel_glass":
		return {"albedo": Color(0.045, 0.058, 0.09), "rough": 0.25, "metal": 0.2, "emit": Color.BLACK, "windows": 1.0, "spec": 0.4, "style": 1, "mask": true}
	if n == "vel_strip_amber":
		# The feathered amber profile texture is not imported; its peak colour stands in for it.
		return {"albedo": Color(0.15, 0.045, 0.009), "rough": 0.33, "metal": 0.16, "emit": Color(1.0, 0.67, 0.31), "energy": 1.6, "lit": true}
	if n.contains("smoked mirror") or n.contains("shadow return") or n.contains("curtain wall"):
		return {"albedo": Color(0.045, 0.058, 0.09), "rough": 0.25, "metal": 0.2, "emit": Color.BLACK, "windows": 1.0, "spec": 0.4, "style": 1}
	if n.contains("p02") and (n.contains("violet basalt") or n.contains("ridge")):
		return {"albedo": Color(0.43, 0.38, 0.53), "rough": 0.8, "metal": 0.0, "emit": Color.BLACK, "style": 2}
	if n.contains("stratum"):
		return {"style": 2}
	if n.contains("solar glass"):
		return {"albedo": Color(0.24, 0.29, 0.39), "rough": 0.3, "metal": 0.45, "emit": Color.BLACK, "spec": 0.3}
	return {}


static func _convert(src: BaseMaterial3D, _sc: bool, fade_h: float, asset := "") -> ShaderMaterial:
	var n := _name(src)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/scenery.gdshader")
	var col := src.albedo_color if src else Color(0.3, 0.3, 0.35)
	var rough := src.roughness if src else 0.7
	var metal := src.metallic if src else 0.1
	var emit := Color.BLACK
	var energy := 0.0
	if src and src.emission_enabled:
		emit = src.emission
		energy = src.emission_energy_multiplier
	var o := _overrides(n)
	if o.has("albedo"):
		col = o["albedo"]; rough = o["rough"]; metal = o["metal"]; emit = o["emit"]; energy = float(o.get("energy", 0.0))
	m.set_shader_parameter("style", int(o.get("style", 0)))
	if o.get("mask", false):
		var mask_path := DIR + asset + "_GlassMask.png"
		if ResourceLoader.exists(mask_path):
			m.set_shader_parameter("glass_mask", load(mask_path))
			m.set_shader_parameter("has_mask", true)
	m.set_shader_parameter("albedo", Color(col.r, col.g, col.b))
	m.set_shader_parameter("roughness", rough)
	m.set_shader_parameter("metallic", metal)
	m.set_shader_parameter("window_bands", float(o.get("windows", 0.0)))
	m.set_shader_parameter("specular", float(o.get("spec", 0.5)))
	m.set_shader_parameter("fade_height", fade_h)
	m.set_shader_parameter("noise_tex", _noise)
	m.set_shader_parameter("emission_color", Color(emit.r, emit.g, emit.b))
	m.set_shader_parameter("emission_energy", energy)
	var lit: bool = o.get("lit", false) or n.contains("lantern") or n.contains("window") or n.contains("warm edge") or n.contains("garden light") or n.contains("thin gold")
	m.set_shader_parameter("emission_district", 2.0 if lit else 0.0)
	m.set_shader_parameter("violet_moss", n.contains("p02") and o.get("style", 0) == 2)
	m.resource_name = src.resource_name if src else "scenery"
	return m


static func _fix(src: BaseMaterial3D) -> Material:
	if src == null:
		return null
	var n := _name(src)
	if n.contains("holo veil"):
		var veil := ShaderMaterial.new()
		veil.shader = preload("res://scripts/gate_projection.gdshader")
		veil.set_shader_parameter("finish", n.ends_with("1"))
		veil.resource_name = src.resource_name
		return veil
	var m := src.duplicate() as StandardMaterial3D
	if n.contains("holo legend") or n.contains("holo rim"):
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.94, 0.78) if n.ends_with("1") else Color(0.65, 0.98, 1.0)
		if n.contains("holo rim"):
			m.albedo_color = Color(1.0, 0.53, 0.07) if n.ends_with("1") else Color(0.08, 0.84, 1.0)
	var o := _overrides(n)
	if o.has("albedo"):
		m.albedo_color = o["albedo"]
		m.albedo_texture = null
		m.roughness = o["rough"]
		m.metallic = o["metal"]
		m.emission_enabled = false
		m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	if n.contains("smoked face"):
		m.albedo_color = Color(0.05, 0.06, 0.09)
	if n.contains("guidance amber") or n.contains("countdown") or n.contains("beat"):
		m.emission_enabled = true
		m.emission = Color(1.0, 0.6, 0.12)
		m.emission_energy_multiplier = 3.0
	if n.contains("white pilot"):
		m.emission_enabled = true
		m.emission = Color(0.95, 0.97, 1.0)
		m.emission_energy_multiplier = 2.5
	if n.contains("edge pilot"):
		m.emission_energy_multiplier = 3.0
	return m


## Replace the material of every surface whose name contains `part` (e.g. the beat lens).
static func with_surface(mesh: Mesh, part: String, mat: Material) -> Mesh:
	var m: Mesh = mesh.duplicate()
	for si in m.get_surface_count():
		var cur := m.surface_get_material(si)
		if cur and String(cur.resource_name).to_lower().contains(part):
			m.surface_set_material(si, mat)
	return m


## Surface materials whose name contains `part` (to drive them at run time).
static func surface_mats(mesh: Mesh, part: String) -> Array[Material]:
	var out: Array[Material] = []
	for si in mesh.get_surface_count():
		var cur := mesh.surface_get_material(si)
		if cur and String(cur.resource_name).to_lower().contains(part):
			out.append(cur)
	return out
