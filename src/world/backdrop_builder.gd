class_name BackdropBuilder
extends Node3D

## Procedurally populates non-destructible 3D cyberpunk megastructure backdrop
## (Z = -18.0 to -4.0) and subtle foreground framing silhouettes (Z = +3.0).

var _mat_tower_far: StandardMaterial3D
var _mat_tower_mid: StandardMaterial3D
var _mat_pipe: StandardMaterial3D
var _mat_foreground: StandardMaterial3D
var _mat_amber_trim: StandardMaterial3D
var _mat_cyan_trim: StandardMaterial3D


func _ready() -> void:
	build_backdrop()


func build_backdrop() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	_init_materials()
	_build_distant_megastructures()
	_build_mid_industrial_pipes()
	_build_foreground_framing()


func _init_materials() -> void:
	_mat_tower_far = StandardMaterial3D.new()
	_mat_tower_far.albedo_color = Color("#111720")
	_mat_tower_far.roughness = 0.92

	_mat_tower_mid = StandardMaterial3D.new()
	_mat_tower_mid.albedo_color = Color("#18202c")
	_mat_tower_mid.roughness = 0.88

	_mat_pipe = StandardMaterial3D.new()
	_mat_pipe.albedo_color = Color("#222b38")
	_mat_pipe.roughness = 0.82
	_mat_pipe.metallic = 0.25

	_mat_foreground = StandardMaterial3D.new()
	_mat_foreground.albedo_color = Color("#080c12")
	_mat_foreground.roughness = 0.95

	_mat_amber_trim = StandardMaterial3D.new()
	_mat_amber_trim.albedo_color = Color("#c87c32")
	_mat_amber_trim.emission_enabled = true
	_mat_amber_trim.emission = Color("#ffae52")
	_mat_amber_trim.emission_energy_multiplier = 0.75

	_mat_cyan_trim = StandardMaterial3D.new()
	_mat_cyan_trim.albedo_color = Color("#28788a")
	_mat_cyan_trim.emission_enabled = true
	_mat_cyan_trim.emission = Color("#3cc8e0")
	_mat_cyan_trim.emission_energy_multiplier = 0.65


func _build_distant_megastructures() -> void:
	var far_root := Node3D.new()
	far_root.name = "DistantTowers"
	add_child(far_root)

	# Far megablocks spanning Z = -18.0 to -10.0 across the 80-block slice and margins
	var tower_specs := [
		{"x": -8.0,  "y": 38.0, "z": -16.5, "w": 11.0, "h": 76.0, "d": 5.0, "far": true,  "amber": false},
		{"x": 6.0,   "y": 46.0, "z": -14.0, "w": 9.5,  "h": 88.0, "d": 4.5, "far": true,  "amber": true},
		{"x": 19.0,  "y": 40.0, "z": -17.5, "w": 14.0, "h": 84.0, "d": 6.0, "far": true,  "amber": false},
		{"x": 33.0,  "y": 48.0, "z": -12.5, "w": 8.5,  "h": 92.0, "d": 4.0, "far": false, "amber": true},
		{"x": 45.0,  "y": 35.0, "z": -15.5, "w": 12.0, "h": 74.0, "d": 5.0, "far": true,  "amber": false},
		{"x": 58.0,  "y": 45.0, "z": -11.0, "w": 9.0,  "h": 86.0, "d": 4.2, "far": false, "amber": false},
		{"x": 70.0,  "y": 42.0, "z": -16.0, "w": 13.0, "h": 82.0, "d": 5.5, "far": true,  "amber": true},
		{"x": 86.0,  "y": 44.0, "z": -13.5, "w": 11.0, "h": 85.0, "d": 4.5, "far": false, "amber": false},
		# Mid-background industrial buttresses (Z = -8.5 to -6.5)
		{"x": 11.0,  "y": 28.0, "z": -7.8,  "w": 4.8,  "h": 62.0, "d": 2.4, "far": false, "amber": false},
		{"x": 27.0,  "y": 30.0, "z": -8.5,  "w": 5.2,  "h": 66.0, "d": 2.6, "far": false, "amber": true},
		{"x": 51.0,  "y": 26.0, "z": -7.4,  "w": 5.6,  "h": 58.0, "d": 2.4, "far": false, "amber": false},
		{"x": 65.0,  "y": 32.0, "z": -8.8,  "w": 4.5,  "h": 70.0, "d": 2.4, "far": false, "amber": true}
	]

	for i in range(tower_specs.size()):
		var spec: Dictionary = tower_specs[i]
		var w: float = spec["w"]
		var h: float = spec["h"]
		var d: float = spec["d"]
		var mat := _mat_tower_far if spec["far"] else _mat_tower_mid

		var tower := _create_box(
			"Tower_%d" % i,
			Vector3(w, h, d),
			Vector3(spec["x"], spec["y"], spec["z"]),
			mat
		)
		far_root.add_child(tower)

		# Subtle horizontal beacon / window slit
		var trim_mat := _mat_amber_trim if spec["amber"] else _mat_cyan_trim
		var strip_y: float = float(spec["y"]) + h * 0.28
		var strip := _create_box(
			"Strip_%d" % i,
			Vector3(w * 0.52, 0.22, 0.12),
			Vector3(spec["x"], strip_y, float(spec["z"]) + d * 0.5 + 0.04),
			trim_mat
		)
		far_root.add_child(strip)

		var strip2 := _create_box(
			"StripLower_%d" % i,
			Vector3(w * 0.34, 0.16, 0.12),
			Vector3(float(spec["x"]) - w * 0.15, strip_y - 6.5, float(spec["z"]) + d * 0.5 + 0.04),
			trim_mat
		)
		far_root.add_child(strip2)


func _build_mid_industrial_pipes() -> void:
	var pipe_root := Node3D.new()
	pipe_root.name = "IndustrialPipes"
	add_child(pipe_root)

	# Horizontal conduit runs at Z = -4.2 to -5.8
	var h_runs := [
		{"y": 45.5, "z": -4.6, "r": 0.38, "len": 96.0},
		{"y": 44.3, "z": -4.8, "r": 0.22, "len": 96.0},
		{"y": 29.0, "z": -5.2, "r": 0.45, "len": 88.0},
		{"y": 15.0, "z": -4.5, "r": 0.42, "len": 88.0}
	]
	for i in range(h_runs.size()):
		var run: Dictionary = h_runs[i]
		var pipe := _create_cylinder(
			"HPipe_%d" % i,
			run["r"],
			run["len"],
			Vector3(40.0, run["y"], run["z"]),
			Vector3(0.0, 0.0, 90.0),
			_mat_pipe
		)
		pipe_root.add_child(pipe)

	# Vertical heavy riser pipes at Z = -4.2 to -5.5
	var v_xs := [4.0, 15.0, 29.0, 44.0, 56.0, 72.0]
	for i in range(v_xs.size()):
		var z_depth := -4.3 if (i % 2 == 0) else -5.4
		var riser := _create_cylinder(
			"VPipe_%d" % i,
			0.35,
			64.0,
			Vector3(v_xs[i], 32.0, z_depth),
			Vector3.ZERO,
			_mat_pipe
		)
		pipe_root.add_child(riser)

		# Subtle pipe junction collar
		var collar := _create_box(
			"Collar_%d" % i,
			Vector3(1.1, 0.45, 1.1),
			Vector3(v_xs[i], 39.0 + float(i % 3) * 3.0, z_depth),
			_mat_tower_mid
		)
		pipe_root.add_child(collar)


func _build_foreground_framing() -> void:
	var fg_root := Node3D.new()
	fg_root.name = "ForegroundSilhouettes"
	add_child(fg_root)

	# Thin dark steel framing girders at Z = +3.0 (never blocking shelter/shaft interaction)
	var pillar_xs := [6.5, 48.0, 74.5]
	for i in range(pillar_xs.size()):
		var pillar := _create_box(
			"FgPillar_%d" % i,
			Vector3(0.42, 72.0, 0.42),
			Vector3(pillar_xs[i], 32.0, 3.0),
			_mat_foreground
		)
		fg_root.add_child(pillar)

	# High overhead gantry beam at Z = +3.0 above normal gameplay sightline
	var top_beam := _create_box(
		"FgOverheadGirder",
		Vector3(96.0, 0.65, 0.50),
		Vector3(40.0, 51.5, 3.0),
		_mat_foreground
	)
	fg_root.add_child(top_beam)


func _create_box(node_name: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh_inst


func _create_cylinder(
	node_name: String,
	radius: float,
	height: float,
	pos: Vector3,
	rot_deg: Vector3,
	mat: Material
) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 10
	mesh_inst.mesh = cyl
	mesh_inst.material_override = mat
	mesh_inst.position = pos
	mesh_inst.rotation_degrees = rot_deg
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh_inst
