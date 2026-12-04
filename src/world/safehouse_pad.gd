class_name SafehousePad
extends Node3D

## Interactive build/upgrade pad on the Rooftop Safehouse (X = -22 to 0, Y = 4.0).
## Pressing E opens SafehouseUI; building spawns Warped City pixel-art rigs,
## Blender-modeled crates, warm rooftop work lights, and Dr. Vex.

signal pad_interacted(station_id: String)

@export var station_id: String = "power_generator"

var _pad_mat: StandardMaterial3D
var _unbuilt_root: Node3D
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

	var metal_mat := PixelArtFactory.get_metal_material()
	var crate_mat := PixelArtFactory.get_crate_material()
	var grate_mat := PixelArtFactory.get_deck_grating_material()

	# Grounded steel & grating foundation plate with corner tie-down brackets
	add_child(_box(Vector3(2.44, 0.05, 1.84), Vector3(0.0, 0.025, 0.0), metal_mat))
	add_child(_box(Vector3(2.20, 0.04, 1.56), Vector3(0.0, 0.045, 0.0), grate_mat))
	for cx in [-1.14, 1.14]:
		for cz in [-0.84, 0.84]:
			add_child(_box(Vector3(0.14, 0.08, 0.14), Vector3(cx, 0.04, cz), crate_mat))

	# Heavy floor conduit running back to shelter wall
	add_child(_box(Vector3(0.18, 0.04, 0.65), Vector3(0.0, 0.02, -1.05), metal_mat))

	# Small corner terminal post with restrained status LED (no giant glowing floor bars)
	add_child(_box(Vector3(0.12, 0.62, 0.12), Vector3(-1.08, 0.31, 0.76), metal_mat))
	_pad_mat = StandardMaterial3D.new()
	_pad_mat.albedo_color = Color("#4ecdc4")
	_pad_mat.emission_enabled = true
	_pad_mat.emission = Color("#4ecdc4")
	_pad_mat.emission_energy_multiplier = 0.85
	_pad_mat.roughness = 0.4
	add_child(_box(Vector3(0.10, 0.07, 0.05), Vector3(-1.08, 0.56, 0.83), _pad_mat))

	_unbuilt_root = Node3D.new()
	_unbuilt_root.name = "OfflineStationRig"
	add_child(_unbuilt_root)
	_build_offline_station_props()

	_built_root = Node3D.new()
	_built_root.name = "BuiltStation"
	add_child(_built_root)


func _build_offline_station_props() -> void:
	var metal_mat := PixelArtFactory.get_metal_material()
	var crate_mat := PixelArtFactory.get_crate_material()
	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color("#182029")
	dark_mat.roughness = 0.72
	dark_mat.metallic = 0.35

	match station_id:
		"power_generator":
			# Offline generator skid, engine block, exhaust stack & coiled power cables
			_unbuilt_root.add_child(_box(Vector3(1.50, 0.12, 0.86), Vector3(0.0, 0.11, -0.22), metal_mat))
			_unbuilt_root.add_child(_box(Vector3(1.22, 0.64, 0.68), Vector3(-0.10, 0.49, -0.22), crate_mat))
			_unbuilt_root.add_child(_box(Vector3(0.16, 0.55, 0.16), Vector3(0.36, 0.96, -0.35), dark_mat))
			_unbuilt_root.add_child(_box(Vector3(0.32, 0.44, 0.32), Vector3(0.75, 0.28, -0.20), dark_mat))
		"workbench":
			# Heavy steel workbench with pegboard, vise & dark unpowered terminal
			_unbuilt_root.add_child(_box(Vector3(1.75, 0.08, 0.76), Vector3(0.0, 0.82, -0.24), crate_mat))
			for lx in [-0.78, 0.78]:
				_unbuilt_root.add_child(_box(Vector3(0.10, 0.78, 0.68), Vector3(lx, 0.41, -0.24), metal_mat))
			_unbuilt_root.add_child(_box(Vector3(1.68, 0.72, 0.06), Vector3(0.0, 1.18, -0.58), metal_mat))
			_unbuilt_root.add_child(_box(Vector3(0.42, 0.36, 0.30), Vector3(-0.35, 1.04, -0.26), dark_mat))
		"ripperdoc_rig":
			# Folded steel cyber-medical table, storage cabinet & dark monitor arm
			_unbuilt_root.add_child(_box(Vector3(1.45, 0.56, 0.72), Vector3(-0.10, 0.33, -0.24), metal_mat))
			_unbuilt_root.add_child(_box(Vector3(1.52, 0.12, 0.76), Vector3(-0.10, 0.66, -0.24), dark_mat))
			_unbuilt_root.add_child(_box(Vector3(0.12, 1.15, 0.12), Vector3(0.55, 0.62, -0.45), metal_mat))
			_unbuilt_root.add_child(_box(Vector3(0.45, 0.10, 0.24), Vector3(0.35, 1.22, -0.35), crate_mat))
		"defense_turret":
			# Heavy turret tripod base & armored sandbagged parapet crate
			_unbuilt_root.add_child(_box(Vector3(0.95, 0.44, 0.64), Vector3(0.0, 0.27, -0.18), crate_mat))
			_unbuilt_root.add_child(_box(Vector3(0.48, 0.36, 0.48), Vector3(0.05, 0.67, -0.18), metal_mat))
			_unbuilt_root.add_child(_box(Vector3(0.18, 0.28, 0.18), Vector3(0.05, 0.96, -0.18), dark_mat))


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

	if _unbuilt_root != null:
		_unbuilt_root.visible = false

	_pad_mat.albedo_color = Color("#e8a848")
	_pad_mat.emission = Color("#e8a848")

	match station_id:
		"power_generator":
			var tex := PixelArtFactory.load_warped_texture("ENVIRONMENT/props/control-box-3.png")
			if tex != null:
				_built_root.add_child(_make_prop_sprite(tex, 0.038, Vector3(0.0, 0.57, -0.15)))
			var crate := PixelArtFactory.load_model_instance("loot_crate")
			if crate != null:
				crate.position = Vector3(-0.75, 0.0, -0.25)
				crate.scale = Vector3(0.75, 0.85, 0.75)
				_built_root.add_child(crate)

			var core_mat := StandardMaterial3D.new()
			core_mat.albedo_color = Color("#ffbe6b")
			core_mat.emission_enabled = true
			core_mat.emission = Color("#e8a848")
			core_mat.emission_energy_multiplier = 1.4
			var cyl := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.18
			cm.bottom_radius = 0.22
			cm.height = 0.95
			cm.radial_segments = 12
			cyl.mesh = cm
			cyl.material_override = core_mat
			cyl.position = Vector3(0.85, 0.50, -0.22)
			_built_root.add_child(cyl)

			for lx in [-1.0, 5.5, 12.0]:
				var lamp := OmniLight3D.new()
				lamp.light_color = Color("#ffb25a")
				lamp.light_energy = 1.65
				lamp.light_volumetric_fog_energy = 1.2
				lamp.omni_range = 9.5
				lamp.shadow_enabled = true
				lamp.shadow_bias = 0.08
				lamp.position = Vector3(lx, 2.85, 0.25)
				_built_root.add_child(lamp)

		"workbench":
			var crate := PixelArtFactory.load_model_instance("loot_crate")
			if crate != null:
				crate.position = Vector3(-0.45, 0.0, -0.22)
				_built_root.add_child(crate)
			var box_tex := PixelArtFactory.load_warped_texture("ENVIRONMENT/props/control-box-1.png")
			if box_tex != null:
				_built_root.add_child(_make_prop_sprite(box_tex, 0.036, Vector3(0.55, 0.54, -0.22)))
			var mon_frames := PixelArtFactory.get_prop_frames("monitor_face")
			if mon_frames != null:
				var mon := AnimatedSprite3D.new()
				mon.sprite_frames = mon_frames
				mon.play("idle")
				mon.pixel_size = 0.035
				mon.shaded = false
				mon.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				mon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				mon.position = Vector3(-0.35, 1.05, -0.20)
				_built_root.add_child(mon)

			var light := OmniLight3D.new()
			light.light_color = Color("#74e8ff")
			light.light_energy = 1.15
			light.light_volumetric_fog_energy = 0.0
			light.omni_range = 5.5
			light.position = Vector3(0.0, 1.65, 0.35)
			_built_root.add_child(light)

		"ripperdoc_rig":
			var rig_tex := PixelArtFactory.load_warped_texture("ENVIRONMENT/props/control-box-3.png")
			if rig_tex != null:
				_built_root.add_child(_make_prop_sprite(rig_tex, 0.036, Vector3(-0.25, 0.54, -0.25)))
			var mon_frames := PixelArtFactory.get_prop_frames("monitor_face")
			if mon_frames != null:
				var mon := AnimatedSprite3D.new()
				mon.sprite_frames = mon_frames
				mon.play("idle")
				mon.pixel_size = 0.034
				mon.shaded = false
				mon.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				mon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				mon.modulate = Color("#43f0b8")
				mon.position = Vector3(0.35, 1.38, -0.20)
				_built_root.add_child(mon)

			var light := OmniLight3D.new()
			light.light_color = Color("#58f0c8")
			light.light_energy = 1.2
			light.light_volumetric_fog_energy = 0.0
			light.omni_range = 6.2
			light.position = Vector3(0.0, 1.9, 0.4)
			_built_root.add_child(light)

			if _spawned_npc_callback.is_valid():
				_spawned_npc_callback.call(global_position + Vector3(0.85, 0.0, 0.0))

		"defense_turret":
			var crate := PixelArtFactory.load_model_instance("loot_crate")
			if crate != null:
				crate.position = Vector3(0.0, 0.0, -0.15)
				crate.scale = Vector3(0.75, 1.0, 0.75)
				_built_root.add_child(crate)

			var turret_frames := PixelArtFactory.get_prop_frames("turret")
			if turret_frames != null:
				var tur := AnimatedSprite3D.new()
				tur.sprite_frames = turret_frames
				tur.play("idle")
				tur.pixel_size = 0.044
				tur.shaded = true
				tur.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
				tur.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				tur.position = Vector3(0.15, 1.15, -0.10)
				_built_root.add_child(tur)

			var spot := SpotLight3D.new()
			spot.light_color = Color("#c8e7ff")
			spot.light_energy = 3.8
			spot.light_volumetric_fog_energy = 1.6
			spot.spot_range = 17.0
			spot.spot_angle = 36.0
			spot.shadow_enabled = true
			spot.position = Vector3(0.68, 1.42, 0.0)
			spot.rotation_degrees = Vector3(-16.0, -90.0, 0.0)
			_built_root.add_child(spot)


func _make_prop_sprite(tex: Texture2D, px_sz: float, pos: Vector3) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = px_sz
	sp.shaded = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.position = pos
	return sp


func _box(sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	return mi
