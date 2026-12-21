class_name CraftPrimitives
extends RefCounted
## Primitive stand-in craft (used for the opponents, which have no approved design yet).
## Size matches the C01 envelope: 5.6 m long, 2.1 m wide. Nose points to -Z.

static func make_pod(body: Color, glow: Color, ghost := false) -> Node3D:
	var root := Node3D.new()
	root.name = "PrimitivePod"
	var body_mat: Material
	var dark: Material
	if ghost:
		# See-through shell with a coloured edge glow, so ghosts read as "not solid".
		var gs := preload("res://scripts/ghost_pod.gdshader")
		var bm := ShaderMaterial.new()
		bm.shader = gs
		bm.set_shader_parameter("tint", glow)
		bm.set_shader_parameter("body", body)
		bm.set_shader_parameter("alpha", 0.38)
		body_mat = bm
		var dm := ShaderMaterial.new()
		dm.shader = gs
		dm.set_shader_parameter("tint", glow)
		dm.set_shader_parameter("body", Color(0.02, 0.02, 0.03))
		dm.set_shader_parameter("alpha", 0.5)
		dark = dm
	else:
		var bm := StandardMaterial3D.new()
		bm.albedo_color = body
		bm.metallic = 0.6
		bm.roughness = 0.3
		body_mat = bm
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(0.02, 0.02, 0.03)
		dm.roughness = 0.5
		dark = dm
	var glow_mat := StandardMaterial3D.new()
	glow_mat.resource_name = "glow"
	glow_mat.albedo_color = glow
	glow_mat.emission_enabled = true
	glow_mat.emission = glow
	glow_mat.emission_energy_multiplier = 3.0

	var hull := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(1.3, 5.2, 0.5)
	hull.mesh = prism
	hull.material_override = body_mat
	hull.rotation = Vector3(-PI * 0.5, 0.0, 0.0)  # point the prism tip forward (-Z)
	hull.position = Vector3(0.0, 0.0, -0.2)
	root.add_child(hull)

	var canopy := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.28
	cap.height = 1.8
	canopy.mesh = cap
	canopy.material_override = dark
	canopy.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	canopy.position = Vector3(0.0, 0.25, 0.2)
	root.add_child(canopy)

	for side in [-1.0, 1.0]:
		var eng := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.35
		cyl.bottom_radius = 0.35
		cyl.height = 1.7
		eng.mesh = cyl
		eng.material_override = body_mat
		eng.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		eng.position = Vector3(0.7 * side, 0.0, 1.9)
		root.add_child(eng)
		var ring := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.22
		tor.outer_radius = 0.34
		ring.mesh = tor
		ring.material_override = glow_mat
		ring.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		ring.position = Vector3(0.7 * side, 0.0, 2.76)
		root.add_child(ring)
		var core := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.22
		disc.bottom_radius = 0.22
		disc.height = 0.05
		core.mesh = disc
		core.material_override = dark
		core.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		core.position = Vector3(0.7 * side, 0.0, 2.77)
		root.add_child(core)
	if ghost:
		for c in root.get_children():
			(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root
