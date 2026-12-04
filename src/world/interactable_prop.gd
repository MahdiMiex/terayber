class_name InteractableProp
extends Node3D

## Unified interactive world prop supporting:
## - PUSH_CRATE (slide along X, climbable top surface)
## - LOOT_CRATE (grants scrap, chips, or power cells with floating popups)
## - LORE_TERMINAL (unlocks lore log entries)
## - HACKABLE_GATE (3D industrial laser-barrier gantry hacked strictly via Q)
## - SEARCHLIGHT (3D articulated sweeping searchlight hacked strictly via Q)

enum PropKind {
	PUSH_CRATE = 0,
	LOOT_CRATE = 1,
	LORE_TERMINAL = 2,
	HACKABLE_GATE = 3,
	SEARCHLIGHT = 4
}

@export var prop_kind: PropKind = PropKind.LOOT_CRATE
@export var prop_title: String = "Cargo Crate"
@export var scrap_reward: int = 12
@export var chip_reward: int = 0
@export var cell_reward: int = 0
@export var lore_id: String = ""
@export var min_push_x: float = 12.0
@export var max_push_x: float = 21.6

var is_consumed: bool = false
var hackable: HackableComponent

var _crate_body: CharacterBody3D
var _gate_body: StaticBody3D
var _laser_beams: Array[MeshInstance3D] = []
var _led_mat: StandardMaterial3D
var _laser_mat: StandardMaterial3D
var _gate_light: OmniLight3D
var _spotlight: SpotLight3D
var _searchlight_pivot: Node3D
var _light_cone: MeshInstance3D
var _sweep_time: float = 0.0


func setup_prop(kind: PropKind, world_pos: Vector3, opts: Dictionary = {}) -> void:
	prop_kind = kind
	position = world_pos
	prop_title = str(opts.get("title", prop_title))
	scrap_reward = int(opts.get("scrap", scrap_reward))
	chip_reward = int(opts.get("chips", chip_reward))
	cell_reward = int(opts.get("cells", cell_reward))
	lore_id = str(opts.get("lore_id", lore_id))
	min_push_x = float(opts.get("min_x", min_push_x))
	max_push_x = float(opts.get("max_x", max_push_x))

	# Strictly register hack-only devices in "hackables" and E-interact props in "interactables"
	# so the Security Gate never emits duplicate [Q] prompts.
	if prop_kind == PropKind.HACKABLE_GATE or prop_kind == PropKind.SEARCHLIGHT:
		add_to_group("hackables")
	else:
		add_to_group("interactables")

	_build_prop_visuals(opts)


func _build_prop_visuals(opts: Dictionary) -> void:
	PixelArtFactory.ensure_initialized()

	_led_mat = StandardMaterial3D.new()
	_led_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	match prop_kind:
		PropKind.PUSH_CRATE:
			_crate_body = CharacterBody3D.new()
			_crate_body.name = "PushCrateBody"
			_crate_body.collision_layer = 16 # PropSolid
			_crate_body.collision_mask = 1   # Terrain
			_crate_body.axis_lock_linear_z = true
			add_child(_crate_body)

			var col := CollisionShape3D.new()
			var box_shape := BoxShape3D.new()
			box_shape.size = Vector3(1.28, 1.15, 1.15)
			col.shape = box_shape
			col.position = Vector3(0.0, 0.575, 0.0)
			_crate_body.add_child(col)

			var mesh_inst := _box(Vector3(1.28, 1.15, 1.15), Vector3(0.0, 0.575, 0.0), PixelArtFactory.get_crate_material(), _crate_body)
			mesh_inst.name = "CrateMesh"
			# Corner skid rails + grab handle
			_box(Vector3(1.32, 0.12, 1.19), Vector3(0.0, 0.06, 0.0), PixelArtFactory.get_metal_material(), _crate_body)
			_box(Vector3(1.32, 0.08, 1.19), Vector3(0.0, 1.11, 0.0), PixelArtFactory.get_metal_material(), _crate_body)

			_led_mat.albedo_color = Color("#e8a848")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#e8a848")
			_box(Vector3(0.75, 0.06, 0.07), Vector3(0.0, 0.85, 0.59), _led_mat, _crate_body)

		PropKind.LOOT_CRATE:
			_box(Vector3(0.95, 0.56, 0.72), Vector3(0.0, 0.28, 0.0), PixelArtFactory.get_crate_material(), self)
			_box(Vector3(1.00, 0.14, 0.76), Vector3(0.0, 0.60, 0.0), PixelArtFactory.get_metal_material(), self)

			var led_col := Color("#4ecdc4") if cell_reward > 0 else Color("#e8a848")
			_led_mat.albedo_color = led_col
			_led_mat.emission_enabled = true
			_led_mat.emission = led_col
			_led_mat.emission_energy_multiplier = 1.25
			_box(Vector3(0.56, 0.06, 0.05), Vector3(0.0, 0.44, 0.37), _led_mat, self)

			if cell_reward > 0:
				var glow := OmniLight3D.new()
				glow.light_color = Color("#4ecdc4")
				glow.light_energy = 1.15
				glow.omni_range = 4.2
				glow.position = Vector3(0.0, 0.85, 0.35)
				add_child(glow)

		PropKind.LORE_TERMINAL:
			_box(Vector3(0.56, 0.10, 0.44), Vector3(0.0, 0.05, 0.0), PixelArtFactory.get_metal_material(), self)
			_box(Vector3(0.32, 0.96, 0.24), Vector3(0.0, 0.52, -0.05), PixelArtFactory.get_metal_material(), self)
			var head := _box(Vector3(0.74, 0.54, 0.32), Vector3(0.0, 1.18, 0.02), PixelArtFactory.get_concrete_material(), self)
			head.rotation_degrees.x = -12.0

			_led_mat.albedo_color = Color("#4ecdc4")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#4ecdc4")
			_led_mat.emission_energy_multiplier = 1.15
			var screen := _box(Vector3(0.58, 0.36, 0.04), Vector3(0.0, 1.19, 0.18), _led_mat, self)
			screen.rotation_degrees.x = -12.0

			var term_glow := OmniLight3D.new()
			term_glow.light_color = Color("#4ecdc4")
			term_glow.light_energy = 0.75
			term_glow.omni_range = 3.2
			term_glow.position = Vector3(0.0, 1.2, 0.45)
			add_child(term_glow)

		PropKind.HACKABLE_GATE:
			hackable = HackableComponent.new()
			hackable.ram_cost = int(opts.get("ram_cost", 2))
			hackable.action_label = "HACK GATE"
			hackable.one_shot = true
			add_child(hackable)
			hackable.hacked.connect(_on_gate_hacked)

			# Industrial Gantry Frame (non-blocking top & side pillars; laser barrier blocks passage)
			_box(Vector3(0.36, 3.35, 0.36), Vector3(0.0, 1.675, -1.58), PixelArtFactory.get_metal_material(), self)
			_box(Vector3(0.36, 3.35, 0.36), Vector3(0.0, 1.675, 0.85), PixelArtFactory.get_metal_material(), self)
			_box(Vector3(0.46, 0.36, 2.90), Vector3(0.0, 3.32, -0.36), PixelArtFactory.get_metal_material(), self)
			_box(Vector3(0.42, 0.08, 2.70), Vector3(0.0, 0.04, -0.36), PixelArtFactory.get_crate_material(), self)

			# Mounted Control Terminal Box on front pillar
			_box(Vector3(0.34, 0.56, 0.28), Vector3(-0.22, 1.25, 0.72), PixelArtFactory.get_concrete_material(), self)
			_led_mat.albedo_color = Color("#ff3b4e")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ff3b4e")
			_led_mat.emission_energy_multiplier = 1.4
			_box(Vector3(0.06, 0.20, 0.16), Vector3(-0.39, 1.32, 0.72), _led_mat, self)

			# Collision Barrier Body (disabled cleanly when hacked)
			_gate_body = StaticBody3D.new()
			_gate_body.collision_layer = 1
			_gate_body.collision_mask = 0
			add_child(_gate_body)
			var gcol := CollisionShape3D.new()
			var gshape := BoxShape3D.new()
			gshape.size = Vector3(0.35, 3.0, 3.0)
			gcol.shape = gshape
			gcol.position = Vector3(0.0, 1.5, -0.38)
			_gate_body.add_child(gcol)

			# 4 Horizontal Glowing Red Laser Beams
			_laser_mat = StandardMaterial3D.new()
			_laser_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_laser_mat.albedo_color = Color("#ff3548")
			_laser_mat.emission_enabled = true
			_laser_mat.emission = Color("#ff283c")
			_laser_mat.emission_energy_multiplier = 1.6
			_laser_beams.clear()
			for ly in [0.55, 1.15, 1.75, 2.35]:
				var beam := MeshInstance3D.new()
				var cyl := CylinderMesh.new()
				cyl.top_radius = 0.026
				cyl.bottom_radius = 0.026
				cyl.height = 2.26
				cyl.radial_segments = 8
				beam.mesh = cyl
				beam.material_override = _laser_mat
				beam.position = Vector3(0.0, ly, -0.36)
				beam.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(beam)
				_laser_beams.append(beam)

			_gate_light = OmniLight3D.new()
			_gate_light.light_color = Color("#ff4256")
			_gate_light.light_energy = 1.1
			_gate_light.omni_range = 4.5
			_gate_light.position = Vector3(-0.4, 1.6, 0.2)
			add_child(_gate_light)

		PropKind.SEARCHLIGHT:
			hackable = HackableComponent.new()
			hackable.ram_cost = int(opts.get("ram_cost", 1))
			hackable.action_label = "DISABLE LIGHT"
			hackable.one_shot = false
			hackable.reset_cooldown = 8.0
			add_child(hackable)
			hackable.hacked.connect(_on_searchlight_hacked)
			hackable.hack_reset.connect(_on_searchlight_reset)

			# Wall mount bracket + articulated housing
			_box(Vector3(0.28, 0.28, 0.45), Vector3(0.0, 0.16, -0.15), PixelArtFactory.get_metal_material(), self)
			_searchlight_pivot = Node3D.new()
			add_child(_searchlight_pivot)

			_box(Vector3(0.36, 0.30, 0.40), Vector3(0.0, 0.0, 0.05), PixelArtFactory.get_crate_material(), _searchlight_pivot)
			_led_mat.albedo_color = Color("#ffcf87")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ffb25a")
			_led_mat.emission_energy_multiplier = 1.4
			_box(Vector3(0.24, 0.06, 0.24), Vector3(0.0, -0.16, 0.08), _led_mat, _searchlight_pivot)

			_spotlight = SpotLight3D.new()
			_spotlight.light_color = Color("#ffd596")
			_spotlight.light_energy = 2.8
			_spotlight.spot_range = 10.5
			_spotlight.spot_angle = 30.0
			_spotlight.rotation_degrees = Vector3(-76.0, 0.0, 0.0)
			_spotlight.shadow_enabled = true
			_searchlight_pivot.add_child(_spotlight)

			# Subtle volumetric cone
			var cone := CylinderMesh.new()
			cone.top_radius = 0.12
			cone.bottom_radius = 1.65
			cone.height = 4.2
			cone.radial_segments = 14
			var cone_mat := StandardMaterial3D.new()
			cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			cone_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			cone_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			cone_mat.albedo_color = Color(1.0, 0.80, 0.48, 0.055)

			_light_cone = MeshInstance3D.new()
			_light_cone.mesh = cone
			_light_cone.material_override = cone_mat
			_light_cone.position = Vector3(0.0, -2.15, 0.35)
			_light_cone.rotation_degrees = Vector3(12.0, 0.0, 0.0)
			_light_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_searchlight_pivot.add_child(_light_cone)


func _physics_process(delta: float) -> void:
	if prop_kind == PropKind.PUSH_CRATE and _crate_body != null:
		if not _crate_body.is_on_floor():
			_crate_body.velocity.y -= 24.0 * delta
		else:
			_crate_body.velocity.y = 0.0
		_crate_body.velocity.x = move_toward(_crate_body.velocity.x, 0.0, 18.0 * delta)
		_crate_body.move_and_slide()
		_crate_body.global_position.x = clampf(_crate_body.global_position.x, min_push_x, max_push_x)

	elif prop_kind == PropKind.SEARCHLIGHT and _searchlight_pivot != null and (hackable == null or not hackable.is_hacked):
		_sweep_time += delta
		_searchlight_pivot.rotation_degrees.z = sin(_sweep_time * 1.2) * 26.0


func push_step(dir_x: float, _delta: float) -> void:
	if prop_kind != PropKind.PUSH_CRATE or _crate_body == null:
		return
	var next_x := _crate_body.global_position.x + dir_x * 0.05
	if next_x < min_push_x or next_x > max_push_x:
		_crate_body.velocity.x = 0.0
		return
	_crate_body.velocity.x = dir_x * 3.6


func get_interaction_world_pos() -> Vector3:
	if prop_kind == PropKind.PUSH_CRATE and _crate_body != null:
		return _crate_body.global_position
	return global_position


func get_prompt_text() -> String:
	match prop_kind:
		PropKind.PUSH_CRATE:
			return "[E + A/D] PUSH"
		PropKind.LOOT_CRATE:
			if is_consumed:
				return ""
			return "[E] OPEN %s" % prop_title.to_upper()
		PropKind.LORE_TERMINAL:
			return "[E] READ LOG"
		PropKind.HACKABLE_GATE, PropKind.SEARCHLIGHT:
			return "" # Handled exclusively by get_hack_prompt_text()
	return ""


func get_hack_prompt_text() -> String:
	if hackable != null and hackable.can_hack():
		return hackable.get_prompt()
	return ""


func interact(actor: Node3D) -> void:
	match prop_kind:
		PropKind.PUSH_CRATE:
			var dir := 1.0
			if actor.has_method("get_facing_dir"):
				dir = float(actor.call("get_facing_dir"))
			push_step(dir, 0.016)

		PropKind.LOOT_CRATE:
			if is_consumed:
				return
			is_consumed = true
			GameState.add_loot(scrap_reward, chip_reward, cell_reward, 0, global_position)
			if _led_mat != null:
				_led_mat.albedo_color = Color("#343c47")
				_led_mat.emission_enabled = false

		PropKind.LORE_TERMINAL:
			if not lore_id.is_empty():
				var newly_unlocked := GameState.unlock_lore(lore_id)
				if not newly_unlocked:
					var entry: Dictionary = GameState.LORE_DATABASE.get(lore_id, {})
					GameState.push_notification("LOG READ (TAB PDA): %s" % str(entry.get("title", "DATA LOG")))


func try_hack(actor: Node3D) -> bool:
	if hackable == null:
		return false
	return hackable.try_hack(actor)


func _on_gate_hacked(_by: Node3D) -> void:
	if _gate_body != null:
		_gate_body.collision_layer = 0
	for beam in _laser_beams:
		if is_instance_valid(beam):
			beam.visible = false
	if _led_mat != null:
		_led_mat.albedo_color = Color("#4ecdc4")
		_led_mat.emission = Color("#4ecdc4")
	if _gate_light != null:
		_gate_light.light_color = Color("#4ecdc4")
		_gate_light.light_energy = 0.85
	GameState.spawn_floating_text(global_position + Vector3(0, 1.8, 0), "GATE HACKED", Color("#4ecdc4"))
	GameState.push_notification("SECURITY GATE OVERRIDDEN — PATH OPEN")


func _on_searchlight_hacked(_by: Node3D) -> void:
	if _spotlight != null:
		_spotlight.visible = false
	if _light_cone != null:
		_light_cone.visible = false
	if _led_mat != null:
		_led_mat.emission_enabled = false
	GameState.spawn_floating_text(global_position + Vector3(0, -0.5, 0), "LIGHT DISABLED", Color("#4ecdc4"))
	GameState.push_notification("SEARCHLIGHT DISABLED (8s)")


func _on_searchlight_reset() -> void:
	if _spotlight != null:
		_spotlight.visible = true
	if _light_cone != null:
		_light_cone.visible = true
	if _led_mat != null:
		_led_mat.emission_enabled = true


func _box(sz: Vector3, pos: Vector3, mat: Material, parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
