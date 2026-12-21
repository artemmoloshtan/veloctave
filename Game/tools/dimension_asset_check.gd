extends SceneTree
# Run with Godot --headless --path Game --script res://tools/dimension_asset_check.gd
var issues: Array[String] = []

func verify(ok: bool, label: String) -> void:
	if not ok:
		issues.append(label)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var world: WorldFx = main.world
	var track: Track = main.track
	for name in ["StartGate","FinishGate"]:
		var gate := world.get_node_or_null(name) as MeshInstance3D
		verify(is_instance_valid(gate) and gate.mesh != null, name)
		if not gate or not gate.mesh:
			continue
		var m := gate.mesh
		var finish: bool = name == "FinishGate"
		verify(gate.global_position.distance_to(track.frame_at_s(track.finish_s if finish else 0.0).pos) < 0.01,"line origin")
		var veils := 0
		var symbols := 0
		var center_tiles := 0
		var lights := 0
		for si in m.get_surface_count():
			var mat := m.surface_get_material(si)
			var n := mat.resource_name.to_lower()
			var points: PackedVector3Array = m.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			if mat is ShaderMaterial:
				veils += 1
				verify(mat.get_shader_parameter("finish") == finish, "field colour " + name)
			if n.contains("holo legend"):
				symbols += 1
				for point in points:
					if absf(point.x)<4.0 and point.y>6.48 and point.y<8.98:
						center_tiles += 1
			if mat is StandardMaterial3D and mat in world.start_lamps:
				lights += 1
			for p in points:
				if absf(p.x) < track.half_width-0.01 and p.y > 0.0 and p.y < 6.0:
					issues.append(name+" obstructed")
					break
		print("GATE ",name," veil ",veils," symbols ",symbols," lamps ",lights)
		verify(veils == 1 and symbols == 1 and lights == (0 if finish else 5), "surfaces "+name)
		# The start centre contains only the countdown. The finish has four rows of squares.
		verify((center_tiles > 0 if finish else center_tiles == 0), "gate centre "+name+" "+str(center_tiles))
	for count in [0,1,2,3,4,5,0]:
		world.set_start_lamps(count)
		for i in world.start_lamps.size():
			verify((world.start_lamps[i].emission_energy_multiplier > 0.0) == (i<count), "countdown")
	verify(world.moss_spots.size()>0, "near basalt")
	var fins := AssetLib.lods("P02_Fin", true, 60.0)
	verify(fins.size()==3,"fin detail")
	for mesh in fins:
		var covered := false
		for si in mesh.get_surface_count():
			var material := mesh.surface_get_material(si) as ShaderMaterial
			print("MAT ",material.resource_name," ",material.get_shader_parameter("style"))
			if material.get_shader_parameter("violet_moss"):
				covered = true
		verify(covered, "moss surface")
	var near_fins := 0
	var pads := 0
	for group in world.scenery.groups:
		if group["layer"] != "fins" or group["band"] != "near":
			continue
		var node := group["node"] as MultiMeshInstance3D
		if node.multimesh.mesh == fins[0]:
			near_fins += node.multimesh.instance_count
		elif node.multimesh.mesh == world._moss_mesh:
			pads += node.multimesh.instance_count
			verify(node.material_override == world._moss_material, "moss shader")
	verify(pads > 0 and pads == near_fins, "moss bindings")
	if world._moss_mesh:
		var data := world._moss_mesh.surface_get_arrays(0)
		var anchors: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		var depth: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
		var normal: PackedColorArray = data[Mesh.ARRAY_COLOR]
		var positions: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		verify(positions.size() == anchors.size() and depth.size() == anchors.size() and normal.size() == anchors.size(), "moss attributes")
		var bad := 0
		var roots := {}
		var rock := fins[0].get_faces()
		for i in anchors.size():
			var base := Vector3(anchors[i].x, anchors[i].y, depth[i].x)
			var n := Vector3(normal[i].r,normal[i].g,normal[i].b)*2.0-Vector3.ONE
			# Check the actual contact against imported P02 triangles. The GLB UVs
			# carry root positions independent of the width of the tuft.
			if not roots.has(base):
				var attached := false
				for f in range(0,rock.size(),3):
					var hit = Geometry3D.segment_intersects_triangle(base+n*0.15, base-n*0.15, rock[f], rock[f+1], rock[f+2])
					if hit != null:
						attached = true
						break
				roots[base] = attached
			if not roots[base] or absf(n.length()-1.0)>0.025 or depth[i].y<0.95 or depth[i].y>18.42:
				bad += 1
		print("MOSS ", roots.size(), " roots, ",pads," instances, ",anchors.size()," vertices, bad attributes ",bad)
		verify(bad == 0 and roots.size() > 0, "moss encoded anchors")
		world.scenery.set_detail(false)
		for group in world.scenery.groups:
			if group.get("mesh") == world._moss_mesh:
				verify(not group["node"].visible, "low detail")
		world.scenery.set_detail(true)
	for id in ["P07_Shrub", "P11_Bridge","P15_Cascade","P25_Orbit"]:
		verify(not ResourceLoader.exists(AssetLib.DIR+id+".glb"), "inactive or review model loaded "+id)
	# P20-P24 passed placement review on 18 Dec and are placed as swaps for existing pieces.
	for id in ["P20_SplitFin","P21_Setback","P22_Riven","P23_Fan","P24_Notch"]:
		verify(ResourceLoader.exists(AssetLib.DIR+id+".glb"), "placed model missing "+id)
	print("CHECKED ",issues)
	quit(0 if issues.is_empty() else 1)
