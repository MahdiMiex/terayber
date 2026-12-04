class_name EnemyEnforcer
extends EnemyBase

## Melee faction brawler using AnimatedSprite3D with Yellow parryable strikes
## and periodic Red unblockable heavy swings.

var _attack_counter: int = 0


func _ready() -> void:
	max_hp = 72.0
	move_speed = 3.1
	detect_range = 11.0
	attack_range = 2.0
	scrap_drop = 10
	super._ready()

	if _sprite != null:
		_sprite.sprite_frames = PixelArtFactory.get_enforcer_frames()
		_sprite.play("idle")

	var rim := OmniLight3D.new()
	rim.name = "VisorRimLight"
	rim.position = Vector3(0.0, 1.35, 0.55)
	rim.light_color = Color("#ff6b7a")
	rim.light_energy = 0.65
	rim.omni_range = 3.2
	rim.shadow_enabled = false
	add_child(rim)


func _update_ai(delta: float) -> void:
	if state == AIState.STUNNED:
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = 0.0
		_state_timer -= delta
		if _state_timer <= 0.0:
			_hide_telegraph()
			state = AIState.CHASE
		return

	if state == AIState.RECOVER:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = 0.0
		_state_timer -= delta
		if _state_timer <= 0.0:
			state = AIState.CHASE
		return

	var safe_npc := _should_yield_for_npc_safe_zone()
	if safe_npc != null:
		_retreat_to_patrol_leash(delta, safe_npc)
		return

	if state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED:
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = 0.0
		_state_timer -= delta
		if _state_timer <= 0.0:
			_execute_strike()
		return

	var has_player := _player_ref != null and is_instance_valid(_player_ref) and _is_same_world_layer(global_position, _player_ref.global_position)
	var dist_x := 999.0
	var dist_y := 999.0
	if has_player:
		dist_x = absf(_player_ref.global_position.x - global_position.x)
		dist_y = absf(_player_ref.global_position.y - global_position.y)

	if has_player and dist_x <= detect_range and dist_y <= 3.0:
		state = AIState.CHASE
		var dir_x := 1 if (_player_ref.global_position.x >= global_position.x) else -1
		_facing_dir = dir_x
		var dz := _player_ref.global_position.z - global_position.z

		if dist_x <= attack_range and absf(dz) <= 1.25:
			_start_attack_telegraph()
		else:
			var spd := move_speed * (0.50 if (_slow_timer > 0.0 or health.is_stunned()) else 1.0)
			velocity.x = move_toward(velocity.x, float(dir_x) * spd, 18.0 * delta)
			velocity.z = move_toward(velocity.z, clampf(dz, -1.0, 1.0) * 2.0, 12.0 * delta)
	else:
		state = AIState.PATROL
		var near_patrol_npc := _get_blocking_named_npc(global_position + Vector3(float(_patrol_dir) * 0.6, 0.0, 0.0), NPC_SAFE_CHASE_RADIUS + 0.3)
		if near_patrol_npc != null:
			_patrol_dir = 1 if global_position.x >= near_patrol_npc.global_position.x else -1
		elif global_position.x > _spawn_x + 3.0:
			_patrol_dir = -1
		elif global_position.x < _spawn_x - 3.0:
			_patrol_dir = 1
		_facing_dir = _patrol_dir
		velocity.x = move_toward(velocity.x, float(_patrol_dir) * (move_speed * 0.55), 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)


func _start_attack_telegraph() -> void:
	_attack_counter += 1
	var is_red := (_attack_counter % 3 == 0)
	_pending_unblockable = is_red
	_pending_damage = 26.0 if is_red else 16.0
	if is_red:
		state = AIState.TELEGRAPH_RED
		_state_timer = 0.55
		_show_telegraph(PixelArtFactory.get_icon_red_bolt())
		GameState.start_combat_tutorial("dodge")
	else:
		state = AIState.TELEGRAPH_YELLOW
		_state_timer = 0.45
		_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
		GameState.start_combat_tutorial("parry")


func _execute_strike() -> void:
	_hide_telegraph()
	if _should_yield_for_npc_safe_zone() != null or GameState.is_player_invulnerable():
		state = AIState.PATROL
		return
	if _player_ref != null and is_instance_valid(_player_ref):
		var dx := absf(_player_ref.global_position.x - global_position.x)
		var dy := absf(_player_ref.global_position.y - global_position.y)
		var dz := absf(_player_ref.global_position.z - global_position.z)
		if dx <= attack_range + 0.55 and dy <= 1.6 and dz <= 1.4:
			var combat_comp := _player_ref.get_node_or_null("CombatComponent") as CombatComponent
			if combat_comp != null:
				var outcome := combat_comp.receive_enemy_attack(self, _pending_damage, _pending_unblockable)
				if outcome == "PARRIED":
					return

	state = AIState.RECOVER
	_state_timer = 0.75


func _update_sprite_visuals(delta: float) -> void:
	super._update_sprite_visuals(delta)
	if _sprite == null:
		return

	var target_anim := "idle"
	if state == AIState.STUNNED:
		target_anim = "stunned"
	elif _hurt_timer > 0.0:
		target_anim = "hurt"
	elif state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED:
		target_anim = "attack"
	elif absf(velocity.x) > 0.3:
		target_anim = "walk"

	if _sprite.animation != target_anim:
		_sprite.play(target_anim)
