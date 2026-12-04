class_name Player3D
extends CharacterBody3D

## Grounded 2.5D Cyberpunk Protagonist with X/Y platforming, constrained Z-depth lane stepping,
## crate pushing/climbing, Arkham-style combat, RAM hacking, and shaded 32px/m Sprite3D.

signal nearby_prompts_changed(interact_prompt: String, hack_prompt: String)
signal player_respawned

const MOVE_SPEED: float = 6.2
const DEPTH_SPEED: float = 3.8
const DODGE_SPEED: float = 11.0
const GROUND_ACCEL: float = 48.0
const GROUND_DECEL: float = 52.0
const AIR_ACCEL: float = 30.0
const AIR_DECEL: float = 16.0

const JUMP_HEIGHT: float = 1.95
const GRAVITY_UP: float = 26.0
const GRAVITY_DOWN: float = 32.0
const MAX_FALL_SPEED: float = 18.0
const COYOTE_TIME: float = 0.10
const JUMP_BUFFER: float = 0.10

const Z_MIN: float = -1.65
const Z_MAX: float = 0.80
const INTERACT_RANGE: float = 2.4
const HACK_RANGE: float = 6.0

var health: HealthComponent
var combat: CombatComponent
var camera_rig: Node3D

var _facing_dir: int = 1
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _anim_timer: float = 0.0
var _spawn_pos: Vector3 = Vector3(-12.0, 4.05, -0.3)

var _sprite: Sprite3D
var _shoulder_light: OmniLight3D
var _nearest_interactable: Node3D
var _nearest_hackable: Node3D


func _ready() -> void:
	PixelArtFactory.ensure_initialized()
	collision_layer = 2       # Player
	collision_mask = 1 | 16   # Terrain + PropSolid
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.35

	_setup_collision()
	_setup_visuals()
	_setup_components()
	_spawn_pos = global_position


func _setup_collision() -> void:
	var col := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col == null:
		col = CollisionShape3D.new()
		col.name = "CollisionShape3D"
		add_child(col)
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = 1.74
	col.shape = cap
	col.position = Vector3(0.0, 0.87, 0.0)


func _setup_visuals() -> void:
	_sprite = get_node_or_null("Sprite3D") as Sprite3D
	if _sprite == null:
		_sprite = Sprite3D.new()
		_sprite.name = "Sprite3D"
		add_child(_sprite)

	_sprite.texture = PixelArtFactory.get_player_sheet()
	_sprite.hframes = 8
	_sprite.vframes = 1
	_sprite.frame = 0
	_sprite.pixel_size = 0.03125
	_sprite.shaded = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.centered = true
	_sprite.position = Vector3(0.0, 1.0, 0.0)

	_shoulder_light = get_node_or_null("ShoulderLight") as OmniLight3D
	if _shoulder_light == null:
		_shoulder_light = OmniLight3D.new()
		_shoulder_light.name = "ShoulderLight"
		add_child(_shoulder_light)
	_shoulder_light.position = Vector3(0.0, 1.35, 0.45)
	_shoulder_light.light_color = Color("#b8d4ea")
	_shoulder_light.light_energy = 0.65
	_shoulder_light.omni_range = 4.8
	_shoulder_light.omni_attenuation = 1.35
	_shoulder_light.shadow_enabled = false


func _setup_components() -> void:
	health = HealthComponent.new()
	health.name = "HealthComponent"
	health.sync_with_game_state = true
	add_child(health)
	health.set_flash_sprite(_sprite)
	health.died.connect(_on_player_died)

	combat = CombatComponent.new()
	combat.name = "CombatComponent"
	combat.player = self
	combat.health_component = health
	combat.camera_rig = camera_rig
	add_child(combat)


func set_camera_rig(rig: Node3D) -> void:
	camera_rig = rig
	if combat != null:
		combat.camera_rig = rig


func set_spawn_position(pos: Vector3) -> void:
	_spawn_pos = pos
	global_position = pos


func _unhandled_input(event: InputEvent) -> void:
	if GameState.is_ui_open():
		return

	if event.is_action_pressed("attack"):
		combat.try_attack(_facing_dir)
	elif event.is_action_pressed("parry"):
		combat.try_parry(_facing_dir)
	elif event.is_action_pressed("dodge"):
		var mx := int(signf(Input.get_axis("move_left", "move_right")))
		combat.try_dodge(mx if mx != 0 else _facing_dir)
	elif event.is_action_pressed("shoot"):
		combat.try_shoot(_facing_dir)
	elif event.is_action_pressed("interact"):
		if _nearest_interactable != null and is_instance_valid(_nearest_interactable):
			if _nearest_interactable.has_method("interact"):
				_nearest_interactable.call("interact", self)
	elif event.is_action_pressed("hack"):
		if _nearest_hackable != null and is_instance_valid(_nearest_hackable):
			if _nearest_hackable.has_method("try_hack"):
				_nearest_hackable.call("try_hack", self)


func _physics_process(delta: float) -> void:
	if GameState.is_ui_open():
		velocity.x = move_toward(velocity.x, 0.0, GROUND_DECEL * delta)
		velocity.z = move_toward(velocity.z, 0.0, GROUND_DECEL * delta)
		if not is_on_floor():
			velocity.y = maxf(velocity.y - GRAVITY_DOWN * delta, -MAX_FALL_SPEED)
		move_and_slide()
		_update_animation(delta)
		return

	if is_on_floor():
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = JUMP_BUFFER
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	var move_x := Input.get_axis("move_left", "move_right")
	var move_z := Input.get_axis("move_depth_in", "move_depth_out")

	if combat.is_dodging():
		velocity.x = float(combat.get_dodge_dir()) * DODGE_SPEED
		velocity.z = 0.0
		_facing_dir = combat.get_dodge_dir()
	else:
		if absf(move_x) > 0.05:
			_facing_dir = 1 if move_x > 0.0 else -1
			var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
			var speed := MOVE_SPEED
			# Slow slightly when actively pushing a heavy crate
			if Input.is_action_pressed("interact") and _is_near_push_crate():
				speed = 3.6
				_nearest_interactable.call("push_step", signf(move_x), delta)
			velocity.x = move_toward(velocity.x, move_x * speed, accel * delta)
		else:
			var decel := GROUND_DECEL if is_on_floor() else AIR_DECEL
			velocity.x = move_toward(velocity.x, 0.0, decel * delta)

		if absf(move_z) > 0.05:
			velocity.z = move_toward(velocity.z, move_z * DEPTH_SPEED, GROUND_ACCEL * delta)
		else:
			velocity.z = move_toward(velocity.z, 0.0, GROUND_DECEL * delta)

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and not combat.is_dodging():
		velocity.y = sqrt(2.0 * GRAVITY_UP * JUMP_HEIGHT)
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0

	if Input.is_action_just_released("jump") and velocity.y > 0.0:
		velocity.y *= 0.45

	if not is_on_floor():
		var g := GRAVITY_UP if velocity.y > 0.0 else GRAVITY_DOWN
		velocity.y = maxf(velocity.y - g * delta, -MAX_FALL_SPEED)

	move_and_slide()
	global_position.z = clampf(global_position.z, Z_MIN, Z_MAX)

	if not GameState.onboarding_street_reached and (global_position.x > 1.5 or global_position.y < 1.5):
		GameState.onboarding_street_reached = true

	_scan_nearby_prompts()
	_update_animation(delta)


func _is_near_push_crate() -> bool:
	if _nearest_interactable == null or not is_instance_valid(_nearest_interactable):
		return false
	return _nearest_interactable.has_method("push_step") and _nearest_interactable.get("prop_kind") == InteractableProp.PropKind.PUSH_CRATE


func _scan_nearby_prompts() -> void:
	var best_inter: Node3D = null
	var best_inter_dist := INF
	var inter_prompt := ""

	for node in get_tree().get_nodes_in_group("interactables"):
		var prop := node as Node3D
		if prop == null or not is_instance_valid(prop):
			continue
		var p_pos := prop.global_position
		if prop.has_method("get_interaction_world_pos"):
			p_pos = prop.call("get_interaction_world_pos")
		var d := Vector2(p_pos.x - global_position.x, p_pos.y - global_position.y).length()
		var dz := absf(p_pos.z - global_position.z)
		if d <= INTERACT_RANGE and dz <= 1.85 and d < best_inter_dist:
			var text := ""
			if prop.has_method("get_prompt_text"):
				text = str(prop.call("get_prompt_text"))
			if not text.is_empty():
				best_inter = prop
				best_inter_dist = d
				inter_prompt = text

	var best_hack: Node3D = null
	var best_hack_dist := INF
	var hack_prompt := ""

	for node in get_tree().get_nodes_in_group("hackables"):
		var hnode := node as Node3D
		if hnode == null or not is_instance_valid(hnode) or hnode == best_inter:
			continue
		var h_pos := hnode.global_position
		var d := Vector2(h_pos.x - global_position.x, h_pos.y - global_position.y).length()
		if d <= HACK_RANGE and d < best_hack_dist:
			var htext := ""
			if hnode.has_method("get_hack_prompt_text"):
				htext = str(hnode.call("get_hack_prompt_text"))
			if not htext.is_empty():
				best_hack = hnode
				best_hack_dist = d
				hack_prompt = htext

	_nearest_interactable = best_inter
	_nearest_hackable = best_hack
	nearby_prompts_changed.emit(inter_prompt, hack_prompt)


func _update_animation(delta: float) -> void:
	if _sprite == null:
		return

	_sprite.flip_h = _facing_dir < 0

	if combat != null:
		if combat.is_dodging():
			_sprite.frame = 6
			return
		if combat.is_shooting():
			_sprite.frame = 7
			return
		if combat.is_parrying():
			_sprite.frame = 5
			return
		if combat.is_attacking():
			_sprite.frame = 4
			return

	if not is_on_floor():
		_sprite.frame = 3
		return

	var horiz := Vector2(velocity.x, velocity.z).length()
	if horiz > 0.35:
		_anim_timer += delta * 8.5
		_sprite.frame = 1 if (int(_anim_timer) % 2 == 0) else 2
	else:
		_anim_timer = 0.0
		_sprite.frame = 0


func get_facing_dir() -> int:
	return _facing_dir


func _on_player_died() -> void:
	GameState.push_notification("SYSTEM CRITICAL — REBOOTING AT SAFEHOUSE")
	health.is_dead = false
	GameState.set_hp(GameState.max_hp)
	global_position = _spawn_pos
	velocity = Vector3.ZERO
	player_respawned.emit()
