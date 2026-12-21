class_name SceneryManager
extends Node3D
## Scenery distance management.
## Every scenery instance is filed by layer, distance band, spatial cell and mesh/material.
## Each group becomes one MultiMeshInstance3D placed at its cell centre, with a Godot
## visibility range (and hysteresis margins) for its band. Distant bands use larger cells
## so far-away scenery costs few draw calls. Road and gameplay cues are not managed here.
##
## No pop-in: a whole cell used to switch detail level at once (judged from its centre), and
## cells of different sizes in neighbouring bands left gaps where a piece was in neither.
## Now each scenery instance is judged on its own distance, in the vertex shader (the
## `lod_range` uniform of scenery.gdshaderinc): outside its band it collapses to nothing.
## Near, mid and far detail cross-fade over 60 m with a dither (scenery_fade.gdshader). Near
## to mid used to swap at once, which popped: the near meshes carry roof gardens, trees,
## lanterns and canopies that the mid meshes leave out. Horizon is the same shape as far and
## needs no fade. The node ranges
## only cull whole cells that cannot hold a visible instance, padded by the cell's size.
##
## Bands follow the design doc's first environment test:
##   near     0-250 m      full placeholder detail, casts shadows
##   mid      250 m-1 km   simplified shapes
##   far      1-3 km       single silhouettes
##   horizon  beyond 3 km  same world-space silhouettes in large cells, no windows
##   detail   0-1.2 km     small trackside objects (lamps)
##   always   no limit     landmarks meant to be seen from anywhere

const BANDS := {
	"near":    {"begin": 0.0,    "end": 260.0,  "margin": 40.0,  "cell": 200.0,  "shadow": true},
	"mid":     {"begin": 230.0,  "end": 1050.0, "margin": 60.0,  "cell": 400.0,  "shadow": false},
	"far":     {"begin": 1000.0, "end": 3100.0, "margin": 120.0, "cell": 800.0,  "shadow": false},
	"horizon": {"begin": 3000.0, "end": 0.0,    "margin": 200.0, "cell": 1600.0, "shadow": false},
	"detail":  {"begin": 0.0,    "end": 1200.0, "margin": 100.0, "cell": 1200.0, "shadow": false},
	"always":  {"begin": 0.0,    "end": 0.0,    "margin": 0.0,   "cell": 4000.0, "shadow": false},
}

var _pending := {}         # key -> {layer, band, mesh, mat, xforms:Array, cell:Vector2i}
var groups: Array = []     # [{node, layer, band, count}]
var layers := {}           # layer -> Array[GeometryInstance3D]
var layer_visible := {}
var detail_high := true
var _band_scale := 1.0
const LOD_FADE := 60.0
var _band_meshes := {}     # "mesh id|band" -> Mesh carrying that band's materials
var _band_mats: Array = [] # [ShaderMaterial, band]
var _mesh_owner := {}      # mesh id -> first band that used it
var _fade_shader: Shader


static func cell_of(p: Vector3, size: float) -> Vector2i:
	return Vector2i(floori(p.x / size), floori(p.z / size))


func add(layer: String, band: String, mesh_key: String, mesh: Mesh, mat: Material, xf: Transform3D) -> void:
	var size: float = BANDS[band]["cell"]
	var c := cell_of(xf.origin, size)
	var key := "%s|%s|%s|%d|%d" % [layer, band, mesh_key, c.x, c.y]
	if not _pending.has(key):
		_pending[key] = {"layer": layer, "band": band, "mesh": mesh, "mat": mat, "xforms": [], "cell": c}
	_pending[key]["xforms"].append(xf)


## Build one MultiMeshInstance3D per pending group.
func finalize() -> void:
	for key in _pending.keys():
		var g: Dictionary = _pending[key]
		var xforms: Array = g["xforms"]
		var center := Vector3.ZERO
		for xf in xforms:
			center += (xf as Transform3D).origin
		center /= xforms.size()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var per_instance := _is_scenery(g["mesh"]) and g["mat"] == null
		mm.mesh = _band_mesh(g["mesh"], g["band"]) if per_instance else g["mesh"]
		mm.instance_count = xforms.size()
		for i in xforms.size():
			var xf: Transform3D = xforms[i]
			mm.set_instance_transform(i, Transform3D(xf.basis, xf.origin - center))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = g["mat"]
		mmi.position = center
		var band: Dictionary = BANDS[g["band"]]
		mmi.set_meta("band", g["band"])
		mmi.set_meta("per_instance", per_instance)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if band["shadow"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_apply_range(mmi, g["band"])
		add_child(mmi)
		groups.append({"node": mmi, "layer": g["layer"], "band": g["band"], "count": xforms.size(), "mesh": g["mesh"], "xforms": xforms})
		if not layers.has(g["layer"]):
			layers[g["layer"]] = []
			layer_visible[g["layer"]] = true
		layers[g["layer"]].append(mmi)
	_pending.clear()


## Register a single node (landmarks, signs) under a layer and band.
func manage(node: GeometryInstance3D, layer: String, band: String) -> void:
	node.set_meta("band", band)
	_apply_range(node, band)
	if not layers.has(layer):
		layers[layer] = []
		layer_visible[layer] = true
	layers[layer].append(node)
	groups.append({"node": node, "layer": layer, "band": band, "count": 1})


func _apply_range(gi: GeometryInstance3D, band_name: String) -> void:
	var band: Dictionary = BANDS[band_name]
	var sc := _band_scale
	gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	if bool(gi.get_meta("per_instance", false)):
		# Coarse cull only: the shader decides per instance. Pad by the cell size (the range
		# is measured to the group's bounds centre, not to each piece) and tower height.
		var r := float(band["cell"]) * 0.75 + 180.0
		var rng := _instance_range(band_name)
		gi.visibility_range_begin = maxf(0.0, rng.x - r) if rng.x > 0.0 else 0.0
		gi.visibility_range_end = (rng.y + rng.w + r) if rng.y > 0.0 else 0.0
		gi.visibility_range_begin_margin = 0.0
		gi.visibility_range_end_margin = 0.0
		return
	gi.visibility_range_begin = float(band["begin"]) * sc
	gi.visibility_range_end = float(band["end"]) * sc
	gi.visibility_range_begin_margin = float(band["margin"]) if float(band["begin"]) > 0.0 else 0.0
	gi.visibility_range_end_margin = float(band["margin"]) if float(band["end"]) > 0.0 else 0.0


## Per-instance range of a band: begin, end (0 = none), fade-in width, fade-out width.
## Neighbouring bands meet exactly, so every piece is always in one (or, while fading, two).
func _instance_range(band_name: String) -> Vector4:
	var sc := _band_scale
	var near_end := 260.0 * sc
	var mid_end := 1050.0 * sc
	var far_end := 3000.0 * sc
	match band_name:
		"near":
			return Vector4(0.0, near_end, 0.0, LOD_FADE)
		"mid":
			return Vector4(near_end if detail_high else 0.0, mid_end, LOD_FADE if detail_high else 0.0, LOD_FADE)
		"far":
			return Vector4(mid_end, far_end, LOD_FADE, 0.0)
		"horizon":
			return Vector4(far_end, 0.0, 0.0, 0.0)
	return Vector4(float(BANDS[band_name]["begin"]) * sc, float(BANDS[band_name]["end"]) * sc, 0.0, 0.0)


static func _is_scenery(mesh: Mesh) -> bool:
	if mesh == null or mesh.get_surface_count() == 0:
		return false
	for si in mesh.get_surface_count():
		var m := mesh.surface_get_material(si) as ShaderMaterial
		if m == null or m.shader == null or not String(m.shader.resource_path).begins_with("res://scripts/scenery"):
			return false
	return true


## The mesh to draw a band with: the original the first time a mesh is used, a copy with its
## own materials for any further band (so each band carries its own range). Mid and far use
## the dithered variant of the shader.
func _band_mesh(mesh: Mesh, band: String) -> Mesh:
	var id := mesh.get_instance_id()
	var key := "%d|%s" % [id, band]
	if _band_meshes.has(key):
		return _band_meshes[key]
	var out := mesh
	if _mesh_owner.has(id):
		out = mesh.duplicate()
		for si in out.get_surface_count():
			out.surface_set_material(si, (mesh.surface_get_material(si) as ShaderMaterial).duplicate())
	else:
		_mesh_owner[id] = band
	if _fade_shader == null:
		_fade_shader = load("res://scripts/scenery_fade.gdshader")
	for si in out.get_surface_count():
		var m := out.surface_get_material(si) as ShaderMaterial
		if band == "near" or band == "mid" or band == "far":
			m.shader = _fade_shader
		m.set_shader_parameter("lod_range", _instance_range(band))
		_band_mats.append([m, band])
	_band_meshes[key] = out
	return out


func set_layer_visible(layer: String, on: bool) -> void:
	layer_visible[layer] = on
	for n in layers.get(layer, []):
		(n as Node3D).visible = on and _detail_ok(n)


## Low detail: drop the near band entirely (mid shapes then stay visible up close).
func set_detail(high: bool) -> void:
	detail_high = high
	_refresh_band_mats()
	for g in groups:
		var n: GeometryInstance3D = g["node"]
		if g["band"] == "mid":
			if bool(n.get_meta("per_instance", false)):
				_apply_range(n, "mid")
			else:
				n.visibility_range_begin = float(BANDS["mid"]["begin"]) if high else 0.0
				n.visibility_range_begin_margin = float(BANDS["mid"]["margin"]) if high else 0.0
		n.visible = bool(layer_visible.get(g["layer"], true)) and _detail_ok(n)


func _refresh_band_mats() -> void:
	for pair in _band_mats:
		(pair[0] as ShaderMaterial).set_shader_parameter("lod_range", _instance_range(String(pair[1])))


func _detail_ok(n: Node) -> bool:
	return detail_high or String(n.get_meta("band", "")) != "near"


func stats() -> Dictionary:
	var out := {}
	for g in groups:
		var k := "%s/%s" % [g["layer"], g["band"]]
		if not out.has(k):
			out[k] = {"groups": 0, "instances": 0}
		out[k]["groups"] += 1
		out[k]["instances"] += int(g["count"])
	return out


# ------------------------------------------------------------------ spatial check

var _grid := {}
const GRID := 100.0

## Index the road centre line so placement can keep clear of it quickly.
func index_track(track: Track) -> void:
	_grid.clear()
	# Build plain Arrays first: a PackedVector3Array read out of a Dictionary is a copy,
	# so appending to it in place would be lost.
	var tmp := {}
	for i in range(0, track.pts.size(), 2):
		var p := track.pts[i]
		var c := Vector2i(floori(p.x / GRID), floori(p.z / GRID))
		if not tmp.has(c):
			tmp[c] = []
		(tmp[c] as Array).append(p)
	for c in tmp.keys():
		_grid[c] = PackedVector3Array(tmp[c])


## Horizontal clearance to the road, ignoring road far above or below (overpasses).
func clear_of_track(p: Vector3, radius: float, top_y: float = INF) -> bool:
	var c := Vector2i(floori(p.x / GRID), floori(p.z / GRID))
	var r := ceili(radius / GRID)
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			var arr = _grid.get(Vector2i(c.x + dx, c.y + dz))
			if arr == null:
				continue
			for q in (arr as PackedVector3Array):
				if Vector2(q.x - p.x, q.z - p.z).length() < radius and q.y < top_y + 30.0:
					return false
	return true


## Nearest road centre-line point to `p` (horizontal search within `limit` m), or `p` itself if none.
func nearest_road_point(p: Vector3, limit: float = 600.0) -> Vector3:
	var c := Vector2i(floori(p.x / GRID), floori(p.z / GRID))
	var r := ceili(limit / GRID)
	var best := limit
	var out := p
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			var arr = _grid.get(Vector2i(c.x + dx, c.y + dz))
			if arr == null:
				continue
			for q in (arr as PackedVector3Array):
				var d := Vector2(q.x - p.x, q.z - p.z).length()
				if d < best:
					best = d
					out = q
	return out


## Distance from a box to the road's centre line, in metres (capped at `limit`).
## `xf` maps the unit box (-0.5..0.5 on each axis) to the world, as BoxMesh(size 1) instances do.
## Subtract the road's half width to get the gap to the road edge.
func box_distance(xf: Transform3D, limit: float = 400.0) -> float:
	var o := xf.origin
	var axes := [xf.basis.x, xf.basis.y, xf.basis.z]
	var n: Array[Vector3] = []
	var half := PackedFloat32Array()
	var reach2 := 0.0
	for a in axes:
		var l := (a as Vector3).length()
		n.append((a as Vector3) / maxf(l, 0.0001))
		half.append(l * 0.5)
		reach2 += l * l * 0.25
	var reach := sqrt(reach2) + limit
	var c := Vector2i(floori(o.x / GRID), floori(o.z / GRID))
	var r := ceili(reach / GRID)
	var best := limit
	for dx in range(-r, r + 1):
		for dz in range(-r, r + 1):
			var arr = _grid.get(Vector2i(c.x + dx, c.y + dz))
			if arr == null:
				continue
			for q in (arr as PackedVector3Array):
				var d: Vector3 = q - o
				var e0 := maxf(absf(d.dot(n[0])) - half[0], 0.0)
				var e1 := maxf(absf(d.dot(n[1])) - half[1], 0.0)
				var e2 := maxf(absf(d.dot(n[2])) - half[2], 0.0)
				var dist := sqrt(e0 * e0 + e1 * e1 + e2 * e2)
				if dist < best:
					best = dist
	return best


## The box a mesh fills, as a transform of the unit box.
static func mesh_box(mesh: Mesh, xf: Transform3D) -> Transform3D:
	var bb := mesh.get_aabb()
	return xf * Transform3D(Basis.from_scale(bb.size.max(Vector3(0.01, 0.01, 0.01))), bb.get_center())


## Every managed piece closer to the road edge than `min_gap` metres.
## Lamps and signs stand beside or over the road on purpose and are left out.
func audit(half_width: float, min_gap: float, include_trackside := false) -> Array:
	var out: Array = []
	for g in groups:
		var layer: String = g["layer"]
		if layer in ["lamps", "signs"] and not include_trackside:
			continue
		var node: GeometryInstance3D = g["node"]
		var boxes: Array = []
		if g.has("xforms"):
			# World transforms kept from placement (headless runs cannot read multimesh data back).
			for xf in g["xforms"]:
				boxes.append(mesh_box(g["mesh"], xf))
		elif node is MeshInstance3D and (node as MeshInstance3D).mesh:
			boxes.append(mesh_box((node as MeshInstance3D).mesh, node.global_transform))
		for b in boxes:
			var gap := box_distance(b, min_gap + half_width + 5.0) - half_width
			if gap < min_gap:
				out.append({"layer": layer, "band": g["band"], "gap": snappedf(gap, 0.1), "at": (b as Transform3D).origin.round()})
	return out
