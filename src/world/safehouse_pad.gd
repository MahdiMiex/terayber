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

	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.4, 0.10, 1.8)
	base.mesh = bm
	base.material_override = PixelArtFactory.get_metal_material()
	base.position = Vector3(0.0, 0.05, 0.0)
	add_child(base)

	_pad_mat = StandardMaterial3D.new()
	_pad_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pad_mat.albedo_color = Color("#35e4d4")
	_pad_mat.emission_enabled = true
	_pad_mat.emission = Color("#35e4d4")
	_pad_mat.emission_energy_multiplier = 0.85

	var trim := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(2.44, 0.05, 0.08)
	trim.mesh = tm
	trim.material_override = _pad_mat
	trim.position = Vector3(0.0, 0.11, 0.90)
	add_child(trim)

	_built_root = Node3D.new()
	_built_root.name = "BuiltStation"
	add_child(_built_root)


func get_interaction_world_pos() -> Vector3:
	return global_position


func get_prompt_text() -> String:
	var spec: Dictionary = GameState.STATION_SPECS.get(station_id, {})
	var sname := str(spec.get("name", station_id)).to_upper()
	if GameState.stations.get(station_id, false):
		return "[E] %s (OPEN HUB)" % sname
	return "[E] BUILD %s" % sname


func interact(_actor: Node3D) -> void:
	pad_interacted.emit(station_id)


func _on_station_built(built_id: String) -> void:
	if built_id == station_id:
		_spawn_station_model()


func _spawn_station_model() -> void:
	if _built_root == null or _built_root.get_child_count() > 0:
		return

	_pad_mat.albedo_color = Color("#ffae52")
	_pad_mat.emission = Color("#ffae52")

	match station_id:
		"power_generator":
			var body := _box(Vector3(1.5, 1.35, 1.1), Vector3(0.0, 0.75, -0.15), PixelArtFactory.get_metal_material())
			_built_root.add_child(body)

			var core_mat := StandardMaterial3D.new()
			core_mat.albedo_color = Color("#ffbe6b")
			core_mat.emission_enabled = true
			core_mat.emission = Color("#ffae52")
			core_mat.emission_energy_multiplier = 1.6
			var core := _box(Vector3(0.7, 0.45, 0.1), Vector3(0.0, 0.85, 0.42), core_mat)
			_built_root.add_child(core)

			# Warm rooftop string/work lights activated by generator
			for lx in [-2.0, 4.5, 10.5]:
				var lamp := OmniLight3D.new()
				lamp.light_color = Color("#ffae52")
				lamp.light_energy = 1.65
				lamp.omni_range = 9.0
				lamp.shadow_enabled = true
				lamp.shadow_bias = 0.08
				lamp.position = Vector3(lx, 2.8, 0.35)
				_built_root.add_child(lamp)

		"workbench":
			var table := _box(Vector3(1.9, 0.92, 1.0), Vector3(0.0, 0.52, -0.2), PixelArtFactory.get_crate_material())
			_built_root.add_child(table)
			var screen_mat := StandardMaterial3D.new()
			screen_mat.albedo_color = Color("#46e5ff")
			screen_mat.emission_enabled = true
			screen_mat.emission = Color("#46e5ff")
			screen_mat.emission_energy_multiplier = 1.2
			var monitor := _box(Vector3(0.75, 0.48, 0.08), Vector3(-0.35, 1.28, -0.35), screen_mat)
			_built_root.add_child(monitor)
			var light := OmniLight3D.new()
			light.light_color = Color("#74e8ff")
			light.light_energy = 0.95
			light.omni_range = 5.5
			light.position = Vector3(0.0, 1.65, 0.3)
			_built_root.add_child(light)

		"ripperdoc_rig":
			var chair := _box(Vector3(1.6, 0.72, 1.0), Vector3(-0.15, 0.42, -0.25), PixelArtFactory.get_brick_material())
			_built_root.add_child(chair)
			var rig_arm := _box(Vector3(0.25, 1.85, 0.25), Vector3(0.65, 1.0, -0.45), PixelArtFactory.get_metal_material())
			_built_root.add_child(rig_arm)
			var med_mat := StandardMaterial3D.new()
			med_mat.albedo_color = Color("#43f0b8")
			med_mat.emission_enabled = true
			med_mat.emission = Color("#43f0b8")
			med_mat.emission_energy_multiplier = 1.3
			_built_root.add_child(_box(Vector3(0.55, 0.22, 0.08), Vector3(0.45, 1.85, -0.30), med_mat))

			var light := OmniLight3D.new()
			light.light_color = Color("#58f0c8")
			light.light_energy = 1.1
			light.omni_range = 6.0
			light.position = Vector3(0.0, 1.9, 0.4)
			_built_root.add_child(light)

			if _spawned_npc_callback.is_valid():
				_spawned_npc_callback.call(global_position + Vector3(0.85, 0.0, 0.0))

		"defense_turret":
			var pedestal := _box(Vector3(0.75, 1.25, 0.75), Vector3(0.0, 0.68, -0.15), PixelArtFactory.get_metal_material())
			_built_root.add_child(pedestal)
			var head := _box(Vector3(0.95, 0.38, 0.42), Vector3(0.25, 1.45, -0.15), PixelArtFactory.get_crate_material())
			_built_root.add_child(head)
			var spot := SpotLight3D.new()
			spot.light_color = Color("#c8e7ff")
			spot.light_energy = 3.0
			spot.spot_range = 16.0
			spot.spot_angle = 35.0
			spot.shadow_enabled = true
			spot.position = Vector3(0.65, 1.45, 0.0)
			spot.rotation_degrees = Vector3(-18.0, -90.0, 0.0)
			_built_root.add_child(spot)


func _box(sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	return mi
