class_name SafehousePad
extends Node3D

## Interactive build/upgrade pad on the Rooftop Safehouse (X = -22 to 0, Y = 4.0).
## Pressing E opens SafehouseUI; building spawns 3D station geometry, lights, or NPCs.

signal pad_interacted(station_id: String)

@export var station_id: String = "power_generator"

var _pad_mat: StandardMaterial3D
var _built_root: Node3D
var _spawned_npc_callback: Callable


func setup_pad(p_station_id: String, world_pos: Vector3, npc_spawn_cb: Callable = Callable()) -> void:
	station_id = p_station_id
	position = world_pos
	_spawned_npc_callback = npc_spawn_cb
	add_to_group("interactables")
	_build_pad_base()

	if not GameState.station_built.is_connected(_on_station_built):
		GameState.station_built.connect(_on_station_built)

	if GameState.stations.get(station_id, false):
		_spawn_station_model()


func _build_pad_base() -> void:
	PixelArtFactory.ensure_initialized()

	var base := _box(Vector3(2.35, 0.08, 1.75), Vector3(0.0, 0.04, 0.0), PixelArtFactory.get_metal_material())
	add_child(base)

	_pad_mat = StandardMaterial3D.new()
	_pad_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pad_mat.albedo_color = Color("#4ecdc4")
	_pad_mat.emission_enabled = true
	_pad_mat.emission = Color("#4ecdc4")
	_pad_mat.emission_energy_multiplier = 0.75

	add_child(_box(Vector3(2.38, 0.04, 0.06), Vector3(0.0, 0.09, 0.88), _pad_mat))
	add_child(_box(Vector3(2.38, 0.04, 0.06), Vector3(0.0, 0.09, -0.88), _pad_mat))

	_built_root = Node3D.new()
	_built_root.name = "BuiltStation"
	add_child(_built_root)


func get_interaction_world_pos() -> Vector3:
	return global_position


func get_prompt_text() -> String:
	var spec: Dictionary = GameState.STATION_SPECS.get(station_id, {})
	var sname := str(spec.get("name", station_id)).to_upper()
	if GameState.stations.get(station_id, false):
		return "[E] %s" % sname
	return "[E] BUILD %s" % sname


func interact(_actor: Node3D) -> void:
	pad_interacted.emit(station_id)


func _on_station_built(built_id: String) -> void:
	if built_id == station_id:
		_spawn_station_model()


func _spawn_station_model() -> void:
	if _built_root == null or _built_root.get_child_count() > 0:
		return

	_pad_mat.albedo_color = Color("#e8a848")
	_pad_mat.emission = Color("#e8a848")

	match station_id:
		"power_generator":
			_built_root.add_child(_box(Vector3(1.55, 1.25, 1.05), Vector3(0.0, 0.68, -0.15), PixelArtFactory.get_metal_material()))
			_built_root.add_child(_box(Vector3(0.32, 0.65, 0.32), Vector3(-0.48, 1.55, -0.25), PixelArtFactory.get_concrete_material()))
			_built_root.add_child(_box(Vector3(0.32, 0.55, 0.32), Vector3(0.45, 1.50, -0.25), PixelArtFactory.get_concrete_material()))

			var core_mat := StandardMaterial3D.new()
			core_mat.albedo_color = Color("#ffbe6b")
			core_mat.emission_enabled = true
			core_mat.emission = Color("#e8a848")
			core_mat.emission_energy_multiplier = 1.4
			_built_root.add_child(_box(Vector3(0.75, 0.42, 0.08), Vector3(0.0, 0.78, 0.40), core_mat))

			# Warm golden rooftop work lights activated when Generator comes online
			for lx in [-1.0, 5.5, 12.0]:
				var lamp := OmniLight3D.new()
				lamp.light_color = Color("#ffb25a")
				lamp.light_energy = 1.65
				lamp.omni_range = 9.5
				lamp.shadow_enabled = true
				lamp.shadow_bias = 0.08
				lamp.position = Vector3(lx, 2.85, 0.25)
				_built_root.add_child(lamp)

		"workbench":
			_built_root.add_child(_box(Vector3(1.95, 0.14, 1.0), Vector3(0.0, 0.88, -0.2), PixelArtFactory.get_crate_material()))
			_built_root.add_child(_box(Vector3(0.22, 0.84, 0.88), Vector3(-0.78, 0.42, -0.2), PixelArtFactory.get_metal_material()))
			_built_root.add_child(_box(Vector3(0.22, 0.84, 0.88), Vector3(0.78, 0.42, -0.2), PixelArtFactory.get_metal_material()))
			var screen_mat := StandardMaterial3D.new()
			screen_mat.albedo_color = Color("#4ecdc4")
			screen_mat.emission_enabled = true
			screen_mat.emission = Color("#4ecdc4")
			screen_mat.emission_energy_multiplier = 1.15
			_built_root.add_child(_box(Vector3(0.78, 0.46, 0.08), Vector3(-0.35, 1.26, -0.38), screen_mat))
			var light := OmniLight3D.new()
			light.light_color = Color("#74e8ff")
			light.light_energy = 1.05
			light.omni_range = 5.5
			light.position = Vector3(0.0, 1.65, 0.35)
			_built_root.add_child(light)

		"ripperdoc_rig":
			_built_root.add_child(_box(Vector3(1.55, 0.68, 0.95), Vector3(-0.15, 0.38, -0.22), PixelArtFactory.get_brick_material()))
			_built_root.add_child(_box(Vector3(0.24, 1.85, 0.24), Vector3(0.68, 0.98, -0.45), PixelArtFactory.get_metal_material()))
			var med_mat := StandardMaterial3D.new()
			med_mat.albedo_color = Color("#43f0b8")
			med_mat.emission_enabled = true
			med_mat.emission = Color("#43f0b8")
			med_mat.emission_energy_multiplier = 1.2
			_built_root.add_child(_box(Vector3(0.58, 0.26, 0.08), Vector3(0.45, 1.82, -0.28), med_mat))

			var light := OmniLight3D.new()
			light.light_color = Color("#58f0c8")
			light.light_energy = 1.15
			light.omni_range = 6.2
			light.position = Vector3(0.0, 1.9, 0.4)
			_built_root.add_child(light)

			if _spawned_npc_callback.is_valid():
				_spawned_npc_callback.call(global_position + Vector3(0.85, 0.0, 0.0))

		"defense_turret":
			_built_root.add_child(_box(Vector3(0.72, 1.20, 0.72), Vector3(0.0, 0.64, -0.15), PixelArtFactory.get_metal_material()))
			_built_root.add_child(_box(Vector3(0.92, 0.38, 0.44), Vector3(0.25, 1.42, -0.15), PixelArtFactory.get_crate_material()))
			var spot := SpotLight3D.new()
			spot.light_color = Color("#c8e7ff")
			spot.light_energy = 3.4
			spot.spot_range = 17.0
			spot.spot_angle = 36.0
			spot.shadow_enabled = true
			spot.position = Vector3(0.68, 1.42, 0.0)
			spot.rotation_degrees = Vector3(-16.0, -90.0, 0.0)
			_built_root.add_child(spot)


func _box(sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	return mi
