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
var damage_multiplier: float = 1.0
var invulnerable_timer: float = 0.0
var stun_timer: float = 0.0
var flash_target: SpriteBase3D
var flash_rig_target: Node3D

var _flash_timer: float = 0.0
var _base_modulate: Color = Color.WHITE
var current_hit_flash: float = 0.0


func _ready() -> void:
	if sync_with_game_state:
		max_hp = GameState.max_hp
		current_hp = GameState.hp
		if not GameState.stats_changed.is_connected(_on_game_state_stats_changed):
			GameState.stats_changed.connect(_on_game_state_stats_changed)
	else:
		current_hp = max_hp
	_sync_process_state()


func _sync_process_state() -> void:
	set_process(invulnerable_timer > 0.0 or stun_timer > 0.0 or _flash_timer > 0.0)


func _process(delta: float) -> void:
	if invulnerable_timer > 0.0:
		invulnerable_timer = maxf(0.0, invulnerable_timer - delta)

	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - delta)
		if stun_timer <= 0.0:
			stun_changed.emit(false)

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _flash_timer <= 0.0:
			current_hit_flash = 0.0
			if flash_target != null and is_instance_valid(flash_target):
				flash_target.modulate = _base_modulate
				if flash_target.material_override is ShaderMaterial:
					(flash_target.material_override as ShaderMaterial).set_shader_parameter("hit_flash_amount", 0.0)
			if flash_rig_target != null and is_instance_valid(flash_rig_target) and flash_rig_target.has_method("set_hit_flash"):
				flash_rig_target.call("set_hit_flash", 0.0)

	if invulnerable_timer <= 0.0 and stun_timer <= 0.0 and _flash_timer <= 0.0:
		set_process(false)


func set_flash_sprite(sprite: SpriteBase3D) -> void:
	flash_target = sprite
	if flash_target != null:
		_base_modulate = flash_target.modulate


func set_flash_rig(rig: Node3D) -> void:
	flash_rig_target = rig


func trigger_subtle_flash(flash_strength: float = 0.25, duration: float = 0.07) -> void:
	var has_sprite := flash_target != null and is_instance_valid(flash_target)
	var has_rig := flash_rig_target != null and is_instance_valid(flash_rig_target) and flash_rig_target.has_method("set_hit_flash")
	if not has_sprite and not has_rig:
		return
	var clamped_strength := clampf(flash_strength, 0.0, 0.42)
	current_hit_flash = clamped_strength
	if has_sprite:
		if flash_target.material_override is ShaderMaterial:
			(flash_target.material_override as ShaderMaterial).set_shader_parameter("hit_flash_amount", clamped_strength)
		else:
			flash_target.modulate = Color(1.12, 0.78, 0.78, 1.0)
	if has_rig:
		flash_rig_target.call("set_hit_flash", clamped_strength)
	_flash_timer = maxf(_flash_timer, clampf(duration, 0.01, 0.08))
	set_process(true)


func take_damage(amount: float, source: Node3D = null) -> bool:
	if is_dead or invulnerable_timer > 0.0 or amount <= 0.0:
		return false
	if sync_with_game_state and (GameState.is_player_invulnerable() or GameState.god_mode):
		return false

	var final_amount := maxf(1.0, amount * clampf(damage_multiplier, 0.1, 4.0))
	current_hp = maxf(0.0, current_hp - final_amount)
	if sync_with_game_state:
		GameState.set_hp(current_hp)

	if flash_target != null and is_instance_valid(flash_target):
		current_hit_flash = 0.38
		if flash_target.material_override is ShaderMaterial:
			(flash_target.material_override as ShaderMaterial).set_shader_parameter("hit_flash_amount", 0.38)
		else:
			flash_target.modulate = Color(1.15, 0.72, 0.72, 1.0)
		_flash_timer = 0.08
		set_process(true)
	if flash_rig_target != null and is_instance_valid(flash_rig_target) and flash_rig_target.has_method("set_hit_flash"):
		current_hit_flash = 0.38
		flash_rig_target.call("set_hit_flash", 0.38)
		_flash_timer = 0.08
		set_process(true)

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
	set_process(true)
	if not was_stunned:
		stun_changed.emit(true)


func set_invulnerable(duration: float) -> void:
	invulnerable_timer = maxf(invulnerable_timer, duration)
	if invulnerable_timer > 0.0:
		set_process(true)


func is_stunned() -> bool:
	return stun_timer > 0.0


func _on_game_state_stats_changed() -> void:
	max_hp = GameState.max_hp
	current_hp = clampf(GameState.hp, 0.0, max_hp)
