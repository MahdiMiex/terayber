class_name EnemyBase
extends CharacterBody3D

## Base 2.5D enemy AI using AnimatedSprite3D + SpriteFrames, Yellow/Red telegraph icons,
## circling parry stun stars, and post-parry movement slow penalty.

enum AIState {
	PATROL,
	CHASE,
	TELEGRAPH_YELLOW,
	TELEGRAPH_RED,
	RECOVER,
	STUNNED,
	DEAD
}

@export var max_hp: float = 65.0
@export var move_speed: float = 3.1
@export var detect_range: float = 10.5
@export var attack_range: float = 1.95
@export var scrap_drop: int = 8

const NPC_SAFE_CHASE_RADIUS: float = 5.5
const NPC_SAFE_SPAWN_RADIUS: float = 6.0

var health: HealthComponent
var state: int = AIState.PATROL
var _facing_dir: int = -1
var _spawn_x: float = 0.0
var _patrol_dir: int = 1
var _state_timer: float = 0.0
var _hurt_timer: float = 0.0
var _slow_timer: float = 0.0
var _pending_damage: float = 16.0
var _pending_unblockable: bool = false
var _stun_spin: float = 0.0

var _sprite: AnimatedSprite3D
var _telegraph_sprite: Sprite3D
var _player_ref: Node3D


func _ready() -> void:
	PixelArtFactory.ensure_initialized()
	collision_layer = 4 # Enemy
	collision_mask = 1  # Terrain
	add_to_group("enemies")
	_spawn_x = global_position.x

	_setup_collision()
	_setup_visuals()
	_setup_health()
	if not GameState.ui_modal_state_changed.is_connected(_on_ui_modal_state_changed):
		GameState.ui_modal_state_changed.connect(_on_ui_modal_state_changed)


func _setup_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.72
	col.shape = cap
	col.position = Vector3(0.0, 0.86, 0.0)
	add_child(col)


func _setup_visuals() -> void:
	_sprite = AnimatedSprite3D.new()
	_sprite.name = "AnimatedSprite3D"
	_sprite.pixel_size = PixelArtFactory.HUMAN_PIXEL_SIZE
	_sprite.shaded = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.centered = true
	_sprite.position = Vector3(0.0, 67.0 * PixelArtFactory.HUMAN_PIXEL_SIZE * 0.5, 0.0)
	add_child(_sprite)

	_telegraph_sprite = Sprite3D.new()
	_telegraph_sprite.name = "TelegraphIcon"
	_telegraph_sprite.pixel_size = 0.03125
	_telegraph_sprite.shaded = false
	_telegraph_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_telegraph_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_telegraph_sprite.position = Vector3(0.0, 2.25, 0.12)
	_telegraph_sprite.visible = false
	add_child(_telegraph_sprite)


func _setup_health() -> void:
	health = HealthComponent.new()
	health.name = "HealthComponent"
	health.max_hp = max_hp
	add_child(health)
	health.set_flash_sprite(_sprite)
	health.stun_changed.connect(_on_stun_changed)
	health.died.connect(_on_died)


func is_alive() -> bool:
	return state != AIState.DEAD and not health.is_dead


func is_in_parry_window() -> bool:
	return state == AIState.TELEGRAPH_YELLOW


func receive_player_hit(damage: float, _from_pos: Vector3, knockback: Vector3) -> void:
	if not is_alive():
		return
	var mult := 1.45 if state == AIState.STUNNED else 1.0
	health.take_damage(damage * mult)
	_hurt_timer = 0.18
	velocity.x = knockback.x
	velocity.y = maxf(velocity.y, knockback.y)


func apply_parry_counter(damage: float, stun_duration: float, _from_pos: Vector3) -> void:
	if not is_alive():
		return
	health.take_damage(damage)
	if not is_alive():
		return
	state = AIState.STUNNED
	_state_timer = stun_duration
	_slow_timer = 1.8 # 50% speed penalty after recovering from parry stagger
	health.apply_stun(stun_duration)
	_show_telegraph(PixelArtFactory.get_icon_stun_stars())


func _physics_process(delta: float) -> void:
	if state == AIState.DEAD or GameState.is_ui_open():
		return

	if _hurt_timer > 0.0:
		_hurt_timer = maxf(0.0, _hurt_timer - delta)
	if _slow_timer > 0.0:
		_slow_timer = maxf(0.0, _slow_timer - delta)

	if _player_ref == null or not is_instance_valid(_player_ref):
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_player_ref = players[0] as Node3D

	_update_ai(delta)
	_apply_gravity_and_move(delta)
	_update_sprite_visuals(delta)


func _update_ai(_delta: float) -> void:
	pass


func _apply_gravity_and_move(delta: float) -> void:
	if not is_on_floor():
		velocity.y = maxf(velocity.y - 26.0 * delta, -16.0)
	move_and_slide()
	global_position.z = clampf(global_position.z, -1.65, 0.90)


func _update_sprite_visuals(delta: float) -> void:
	if _sprite != null:
		_sprite.flip_h = _facing_dir < 0

	if state == AIState.STUNNED and _telegraph_sprite != null and _telegraph_sprite.visible:
		_stun_spin += delta * 7.5
		_telegraph_sprite.position.x = sin(_stun_spin) * 0.20
		_telegraph_sprite.position.y = 2.25 + cos(_stun_spin * 2.0) * 0.05


func _show_telegraph(tex: ImageTexture) -> void:
	if _telegraph_sprite == null:
		return
	_telegraph_sprite.texture = tex
	_telegraph_sprite.position = Vector3(0.0, 2.25, 0.12)
	_telegraph_sprite.visible = true


func _hide_telegraph() -> void:
	if _telegraph_sprite != null:
		_telegraph_sprite.visible = false


func _on_stun_changed(is_stunned: bool) -> void:
	if not is_stunned and state == AIState.STUNNED and is_alive():
		_hide_telegraph()
		state = AIState.CHASE


func _on_ui_modal_state_changed(is_open: bool) -> void:
	if is_open and (state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED):
		_hide_telegraph()
		state = AIState.PATROL
		velocity = Vector3.ZERO


func _is_same_world_layer(a: Vector3, b: Vector3) -> bool:
	var a_ug := a.y < -1.5 and a.y > -15.0
	var b_ug := b.y < -1.5 and b.y > -15.0
	if a_ug != b_ug:
		return false
	var a_int := a.y <= -15.0
	var b_int := b.y <= -15.0
	return a_int == b_int


func _get_blocking_named_npc(check_pos: Vector3, radius: float = NPC_SAFE_CHASE_RADIUS) -> Node3D:
	if get_tree() == null:
		return null
	for node in get_tree().get_nodes_in_group("named_npcs"):
		var npc := node as Node3D
		if npc == null or not is_instance_valid(npc):
			continue
		if absf(check_pos.y - npc.global_position.y) > 4.2:
			continue
		var d_3d := check_pos.distance_to(npc.global_position)
		var d_xz := Vector2(check_pos.x - npc.global_position.x, check_pos.z - npc.global_position.z).length()
		if d_3d <= radius or d_xz <= radius:
			return npc
	return null


func _should_yield_for_npc_safe_zone() -> Node3D:
	var near_self := _get_blocking_named_npc(global_position, NPC_SAFE_CHASE_RADIUS)
	if near_self != null:
		return near_self
	if _player_ref != null and is_instance_valid(_player_ref):
		var near_player := _get_blocking_named_npc(_player_ref.global_position, NPC_SAFE_CHASE_RADIUS)
		if near_player != null:
			return near_player
	return null


func _retreat_to_patrol_leash(delta: float, avoid_npc: Node3D = null) -> void:
	_hide_telegraph()
	state = AIState.PATROL
	var target_x := _spawn_x
	if avoid_npc != null and is_instance_valid(avoid_npc) and absf(_spawn_x - avoid_npc.global_position.x) <= NPC_SAFE_CHASE_RADIUS + 0.8:
		var away_dir := 1.0 if global_position.x >= avoid_npc.global_position.x else -1.0
		target_x = avoid_npc.global_position.x + away_dir * (NPC_SAFE_SPAWN_RADIUS + 1.0)
	var dx := target_x - global_position.x
	if absf(dx) > 0.35:
		_facing_dir = 1 if dx > 0.0 else -1
		velocity.x = move_toward(velocity.x, float(_facing_dir) * (move_speed * 0.85), 14.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)


func _on_died() -> void:
	state = AIState.DEAD
	_hide_telegraph()
	collision_layer = 0
	GameState.add_loot(scrap_drop, 0, 0, 0, global_position)
	if _sprite != null:
		var tw := create_tween()
		tw.tween_property(_sprite, "modulate:a", 0.0, 0.35)
		tw.finished.connect(queue_free)
	else:
		queue_free()
