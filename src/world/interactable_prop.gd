class_name InteractableProp
extends Node3D

## Unified interactive world prop supporting:
## - PUSH_CRATE (slide along X, climbable top surface)
## - LOOT_CRATE (grants scrap, chips, or power cells)
## - LORE_TERMINAL (unlocks lore log entries)
## - HACKABLE_GATE (solid gate unlocked via Q hack)
## - SEARCHLIGHT (sweeping security light disabled via Q hack)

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
var _gate_mesh: MeshInstance3D
var _led_mat: StandardMaterial3D
var _spotlight: SpotLight3D
var _searchlight_pivot: Node3D
var _sweep_time: float = 0.0
var _gate_opening: bool = false
var _gate_open_progress: float = 0.0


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
			box_shape.size = Vector3(1.25, 1.15, 1.15)
			col.shape = box_shape
			col.position = Vector3(0.0, 0.575, 0.0)
			_crate_body.add_child(col)

			var mesh_inst := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(1.25, 1.15, 1.15)
			mesh_inst.mesh = bm
			mesh_inst.material_override = PixelArtFactory.get_crate_material()
			mesh_inst.position = Vector3(0.0, 0.575, 0.0)
			_crate_body.add_child(mesh_inst)

			# Subtle top grab strip so player sees it's climbable & pushable
			_led_mat.albedo_color = Color("#ffae52")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ffae52")
			var rail := MeshInstance3D.new()
			var rm := BoxMesh.new()
			rm.size = Vector3(1.10, 0.06, 0.08)
			rail.mesh = rm
			rail.material_override = _led_mat
			rail.position = Vector3(0.0, 0.92, 0.58)
			_crate_body.add_child(rail)

		PropKind.LOOT_CRATE:
			var crate_mesh := MeshInstance3D.new()
			var cbm := BoxMesh.new()
			cbm.size = Vector3(0.95, 0.65, 0.75)
			crate_mesh.mesh = cbm
			crate_mesh.material_override = PixelArtFactory.get_crate_material()
			crate_mesh.position = Vector3(0.0, 0.325, 0.0)
			add_child(crate_mesh)

			var led_col := Color("#46e5ff") if cell_reward > 0 else Color("#ffae52")
			_led_mat.albedo_color = led_col
			_led_mat.emission_enabled = true
			_led_mat.emission = led_col
			_led_mat.emission_energy_multiplier = 1.4
			var strip := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(0.65, 0.08, 0.06)
			strip.mesh = sm
			strip.material_override = _led_mat
			strip.position = Vector3(0.0, 0.50, 0.39)
			add_child(strip)

			if cell_reward > 0:
				var glow := OmniLight3D.new()
				glow.light_color = Color("#46e5ff")
				glow.light_energy = 1.2
				glow.omni_range = 4.2
				glow.position = Vector3(0.0, 0.8, 0.4)
				add_child(glow)

		PropKind.LORE_TERMINAL:
			var stand := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(0.75, 1.45, 0.45)
			stand.mesh = sb
			stand.material_override = PixelArtFactory.get_metal_material()
			stand.position = Vector3(0.0, 0.725, 0.0)
			add_child(stand)

			_led_mat.albedo_color = Color("#46e5ff")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#46e5ff")
			_led_mat.emission_energy_multiplier = 1.2
			var screen := MeshInstance3D.new()
			var scr_box := BoxMesh.new()
			scr_box.size = Vector3(0.56, 0.38, 0.05)
			screen.mesh = scr_box
			screen.material_override = _led_mat
			screen.position = Vector3(0.0, 1.12, 0.24)
			add_child(screen)

		PropKind.HACKABLE_GATE:
			add_to_group("hackables")
			hackable = HackableComponent.new()
			hackable.ram_cost = int(opts.get("ram_cost", 2))
			hackable.action_label = "HACK SECURITY GATE"
			hackable.one_shot = true
			add_child(hackable)
			hackable.hacked.connect(_on_gate_hacked)

			_gate_body = StaticBody3D.new()
			_gate_body.collision_layer = 1
			_gate_body.collision_mask = 0
			add_child(_gate_body)

			var gcol := CollisionShape3D.new()
			var gshape := BoxShape3D.new()
			gshape.size = Vector3(0.75, 3.0, 3.4)
			gcol.shape = gshape
			gcol.position = Vector3(0.0, 1.5, -0.4)
			_gate_body.add_child(gcol)

			_gate_mesh = MeshInstance3D.new()
			var gmesh := BoxMesh.new()
			gmesh.size = Vector3(0.65, 3.0, 3.2)
			_gate_mesh.mesh = gmesh
			_gate_mesh.material_override = PixelArtFactory.get_metal_material()
			_gate_mesh.position = Vector3(0.0, 1.5, -0.4)
			_gate_body.add_child(_gate_mesh)

			_led_mat.albedo_color = Color("#ff3b4e")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ff3b4e")
			_led_mat.emission_energy_multiplier = 1.5
			var led := MeshInstance3D.new()
			var lbox := BoxMesh.new()
			lbox.size = Vector3(0.72, 0.22, 0.22)
			led.mesh = lbox
			led.material_override = _led_mat
			led.position = Vector3(0.0, 2.55, 1.05)
			_gate_body.add_child(led)

		PropKind.SEARCHLIGHT:
			add_to_group("hackables")
			hackable = HackableComponent.new()
			hackable.ram_cost = int(opts.get("ram_cost", 1))
			hackable.action_label = "DISABLE SEARCHLIGHT"
			hackable.one_shot = false
			hackable.reset_cooldown = 8.0
			add_child(hackable)
			hackable.hacked.connect(_on_searchlight_hacked)
			hackable.hack_reset.connect(_on_searchlight_reset)

			var mount := MeshInstance3D.new()
			var mb := BoxMesh.new()
			mb.size = Vector3(0.45, 0.45, 0.45)
			mount.mesh = mb
			mount.material_override = PixelArtFactory.get_metal_material()
			add_child(mount)

			_searchlight_pivot = Node3D.new()
			add_child(_searchlight_pivot)

			_spotlight = SpotLight3D.new()
			_spotlight.light_color = Color("#ffd596")
			_spotlight.light_energy = 2.6
			_spotlight.spot_range = 10.5
			_spotlight.spot_angle = 28.0
			_spotlight.rotation_degrees = Vector3(-72.0, 0.0, 0.0)
			_spotlight.shadow_enabled = true
			_searchlight_pivot.add_child(_spotlight)


func _physics_process(delta: float) -> void:
	if prop_kind == PropKind.PUSH_CRATE and _crate_body != null:
		if not _crate_body.is_on_floor():
			_crate_body.velocity.y -= 24.0 * delta
		else:
			_crate_body.velocity.y = 0.0
		_crate_body.velocity.x = move_toward(_crate_body.velocity.x, 0.0, 18.0 * delta)
		_crate_body.move_and_slide()
		_crate_body.global_position.x = clampf(_crate_body.global_position.x, min_push_x, max_push_x)

	elif prop_kind == PropKind.HACKABLE_GATE and _gate_opening and _gate_open_progress < 1.0:
		_gate_open_progress = minf(1.0, _gate_open_progress + delta * 1.6)
		if _gate_body != null:
			_gate_body.position.y = lerpf(0.0, 3.25, _gate_open_progress)

	elif prop_kind == PropKind.SEARCHLIGHT and _searchlight_pivot != null and (hackable == null or not hackable.is_hacked):
		_sweep_time += delta
		_searchlight_pivot.rotation_degrees.z = sin(_sweep_time * 1.2) * 28.0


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
			return "[E + A/D] SLIDE CRATE"
		PropKind.LOOT_CRATE:
			if is_consumed:
				return ""
			return "[E] OPEN %s" % prop_title.to_upper()
		PropKind.LORE_TERMINAL:
			return "[E] READ %s" % prop_title.to_upper()
		PropKind.HACKABLE_GATE:
			return "[Q] HACK GATE (%d RAM)" % hackable.ram_cost if (hackable != null and hackable.can_hack()) else ""
		PropKind.SEARCHLIGHT:
			return "[Q] DISABLE LIGHT (%d RAM)" % hackable.ram_cost if (hackable != null and hackable.can_hack()) else ""
	return ""


func get_hack_prompt_text() -> String:
	if hackable != null and hackable.can_hack():
		return hackable.get_prompt()
	return ""


func interact(actor: Node3D) -> void:
	match prop_kind:
		PropKind.PUSH_CRATE:
			# Nudge slightly in actor facing direction if tapped standalone
			var dir := 1.0
			if actor.has_method("get_facing_dir"):
				dir = float(actor.call("get_facing_dir"))
			push_step(dir, 0.016)

		PropKind.LOOT_CRATE:
			if is_consumed:
				return
			is_consumed = true
			GameState.add_loot(scrap_reward, chip_reward, cell_reward, 0)
			if _led_mat != null:
				_led_mat.albedo_color = Color("#343c47")
				_led_mat.emission_enabled = false
			var parts: Array[String] = []
			if scrap_reward > 0:
				parts.append("+%d SCRAP" % scrap_reward)
			if chip_reward > 0:
				parts.append("+%d DATA CHIP" % chip_reward)
			if cell_reward > 0:
				parts.append("+%d POWER CELL" % cell_reward)
			GameState.push_notification("LOOTED: " + ", ".join(parts))

		PropKind.LORE_TERMINAL:
			if not lore_id.is_empty():
				var newly_unlocked := GameState.unlock_lore(lore_id)
				if not newly_unlocked:
					var entry: Dictionary = GameState.LORE_DATABASE.get(lore_id, {})
					GameState.push_notification("LOG READ (TAB PDA): %s" % str(entry.get("title", "DATA LOG")))

		PropKind.HACKABLE_GATE, PropKind.SEARCHLIGHT:
			if hackable != null and hackable.can_hack():
				GameState.push_notification("PRESS [Q] TO HACK (%d RAM)" % hackable.ram_cost)


func try_hack(actor: Node3D) -> bool:
	if hackable == null:
		return false
	return hackable.try_hack(actor)


func _on_gate_hacked(_by: Node3D) -> void:
	_gate_opening = true
	if _gate_body != null:
		_gate_body.collision_layer = 0
	if _led_mat != null:
		_led_mat.albedo_color = Color("#46e5ff")
		_led_mat.emission = Color("#46e5ff")
	GameState.push_notification("SECURITY GATE OVERRIDDEN — PATH OPEN")


func _on_searchlight_hacked(_by: Node3D) -> void:
	if _spotlight != null:
		_spotlight.visible = false
	GameState.push_notification("SEARCHLIGHT DISABLED (8s)")


func _on_searchlight_reset() -> void:
	if _spotlight != null:
		_spotlight.visible = true
