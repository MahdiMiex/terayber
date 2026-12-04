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
