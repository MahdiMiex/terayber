class_name HealthComponent
extends Node

## Manages HP, damage absorption, hit-flash feedback, stun/stagger timers, and death signaling.

signal damaged(amount: float, source: Node3D)
signal healed(amount: float)
signal stun_changed(is_stunned: bool)
signal died

@export var max_hp: float = 100.0
@export var sync_with_game_state: bool = false

var current_hp: float = 100.0
var is_dead: bool = false
var invulnerable_timer: float = 0.0
var stun_timer: float = 0.0
var flash_target: SpriteBase3D

var _flash_timer: float = 0.0
var _base_modulate: Color = Color.WHITE


func _ready() -> void:
	if sync_with_game_state:
		max_hp = GameState.max_hp
		current_hp = GameState.hp
		if not GameState.stats_changed.is_connected(_on_game_state_stats_changed):
			GameState.stats_changed.connect(_on_game_state_stats_changed)
	else:
		current_hp = max_hp


func _process(delta: float) -> void:
	if invulnerable_timer > 0.0:
		invulnerable_timer = maxf(0.0, invulnerable_timer - delta)

	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - delta)
		if stun_timer <= 0.0:
			stun_changed.emit(false)

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _flash_timer <= 0.0 and flash_target != null and is_instance_valid(flash_target):
			flash_target.modulate = _base_modulate
			if flash_target.material_override is ShaderMaterial:
				(flash_target.material_override as ShaderMaterial).set_shader_parameter("hit_flash_amount", 0.0)


func set_flash_sprite(sprite: SpriteBase3D) -> void:
	flash_target = sprite
	if flash_target != null:
		_base_modulate = flash_target.modulate


func trigger_subtle_flash(flash_strength: float = 0.25, duration: float = 0.07) -> void:
	if flash_target == null or not is_instance_valid(flash_target):
		return
	if flash_target.material_override is ShaderMaterial:
		(flash_target.material_override as ShaderMaterial).set_shader_parameter("hit_flash_amount", flash_strength)
	_flash_timer = maxf(_flash_timer, duration)


func take_damage(amount: float, source: Node3D = null) -> bool:
	if is_dead or invulnerable_timer > 0.0 or amount <= 0.0:
		return false
	if sync_with_game_state and (GameState.is_player_invulnerable() or GameState.god_mode):
		return false

	current_hp = maxf(0.0, current_hp - amount)
	if sync_with_game_state:
		GameState.set_hp(current_hp)

	if flash_target != null and is_instance_valid(flash_target):
		flash_target.modulate = Color(2.4, 0.65, 0.65, 1.0)
		if flash_target.material_override is ShaderMaterial:
			(flash_target.material_override as ShaderMaterial).set_shader_parameter("hit_flash_amount", 0.85)
		_flash_timer = 0.11

	damaged.emit(amount, source)

	if current_hp <= 0.0 and not is_dead:
		is_dead = true
		died.emit()
	return true


func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	current_hp = minf(max_hp, current_hp + amount)
	if sync_with_game_state:
		GameState.set_hp(current_hp)
	healed.emit(amount)


func apply_stun(duration: float) -> void:
	if is_dead or duration <= 0.0:
		return
	var was_stunned := stun_timer > 0.0
	stun_timer = maxf(stun_timer, duration)
	if not was_stunned:
		stun_changed.emit(true)


func set_invulnerable(duration: float) -> void:
	invulnerable_timer = maxf(invulnerable_timer, duration)


func is_stunned() -> bool:
	return stun_timer > 0.0


func _on_game_state_stats_changed() -> void:
	max_hp = GameState.max_hp
	current_hp = clampf(GameState.hp, 0.0, max_hp)
