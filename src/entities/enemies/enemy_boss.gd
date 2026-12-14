class_name EnemyBoss
extends EnemyEnforcer

## Distinct Multi-Phase Boss Roster using Free Bosses & Sci-Fi Antagonists Sprite Sheet Packs:
## - "juggernaut" (Boss 1 — District 5 Overpass Plaza): ~2.5m hulking bruiser with heavy charge/slam + parryable cleave
## - "cyber_enforcer" (Boss 2 — T-Mart Mall Atrium): ~2.3m ranged laser-orb burst + radial floor shockwave warden
## - "exo_commander" (Act 2 Climax — District 07 Lazarus Substation): EXO-COMMANDER VARKEN with yellow parryable 3-bolt salvo, exo-cleave & red high-voltage shockwave slam

const MAX_BOSS_HIT_FLASH: float = 0.42

@export var boss_variant: String = "juggernaut"
@export var boss_title: String = "SECTOR JUGGERNAUT"

const DRONE_SCRIPT := preload("res://src/entities/enemies/enemy_drone.gd")
const ENFORCER_SCRIPT := preload("res://src/entities/enemies/enemy_enforcer.gd")

var _reinforcement_called: bool = false
var _arena_engaged: bool = false
var _pending_move_kind: String = "cleave"


func _ready() -> void:
	_is_boss_unit = true
	_knockback_scale = 0.25
	if boss_variant == "cyber_enforcer":
		if boss_title == "SECTOR JUGGERNAUT":
			boss_title = "CHROME WARDEN // T-MART"
		max_hp = 290.0
		move_speed = 3.25
		detect_range = 19.0
		attack_range = 9.2
		scrap_drop = 55
	elif boss_variant == "exo_commander":
		if boss_title == "SECTOR JUGGERNAUT" or boss_title.is_empty():
			boss_title = "EXO-COMMANDER VARKEN"
		max_hp = 360.0
		move_speed = 3.45
		detect_range = 22.0
		attack_range = 10.2
		scrap_drop = 70
	else:
		boss_variant = "juggernaut"
		if boss_title.is_empty():
			boss_title = "SECTOR JUGGERNAUT"
		max_hp = 260.0
		move_speed = 2.75
		detect_range = 17.5
		attack_range = 2.65
		scrap_drop = 45

	super._ready()

	if _sprite != null:
		var sf := PixelArtFactory.get_boss_frames(boss_variant)
		var px_sz := PixelArtFactory.get_boss_pixel_size(boss_variant)
		var fh := PixelArtFactory.get_boss_sprite_height(boss_variant)
		var rim_col := Color("#5ce8ff") if boss_variant == "cyber_enforcer" else (Color("#ff4d6d") if boss_variant == "exo_commander" else Color("#ff7654"))
		_configure_sprite_for_frames(sf, px_sz, fh, 0.78, 0.36, rim_col)
		if boss_variant == "exo_commander" and _sprite_mat != null:
			_sprite_mat.set_shader_parameter("modulate_tint", Color(1.04, 0.88, 0.90, 1.0))
		if health != null:
			health.set_flash_sprite(_sprite)

	if _telegraph_sprite != null:
		_telegraph_y = 2.95
		_telegraph_sprite.pixel_size = 0.044
		_telegraph_sprite.position = Vector3(0.0, _telegraph_y, 0.14)

	if health != null:
		health.damaged.connect(_on_boss_damaged)


func _update_ai(delta: float) -> void:
	if _player_ref != null and is_instance_valid(_player_ref) and _is_same_world_layer(global_position, _player_ref.global_position):
		var dx_arena := absf(_player_ref.global_position.x - global_position.x)
		if dx_arena <= 22.0 and not _arena_engaged:
			_arena_engaged = true
			GameState.boss_status_changed.emit(true, health.current_hp, health.max_hp, boss_title)
		elif dx_arena > 28.0 and _arena_engaged:
			_arena_engaged = false
			GameState.boss_status_changed.emit(false, health.current_hp, health.max_hp, boss_title)
	elif _arena_engaged:
		_arena_engaged = false
		GameState.boss_status_changed.emit(false, health.current_hp, health.max_hp, boss_title)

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

	if state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED:
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = 0.0
		_state_timer -= delta
		if _state_timer <= 0.0:
			_execute_strike()
		return

	var has_player := _player_ref != null and is_instance_valid(_player_ref) and _is_same_world_layer(global_position, _player_ref.global_position)
	if has_player:
		var dx := _player_ref.global_position.x - global_position.x
		var adx := absf(dx)
		var ady := absf(_player_ref.global_position.y - global_position.y)
		var dz := _player_ref.global_position.z - global_position.z
		if adx <= detect_range and ady <= MAX_AGGRO_DELTA_Y and global_position.distance_to(_player_ref.global_position) <= 28.0:
			if state != AIState.CHASE:
				var tm := get_node_or_null("/root/TutorialManager")
				if tm != null and tm.has_method("trigger_hint"):
					tm.call("trigger_hint", "hint_combat_telegraph", true)
			state = AIState.CHASE
			_facing_dir = 1 if dx >= 0.0 else -1
			var trigger_range := attack_range
			if boss_variant == "juggernaut" and (_attack_counter % 2 == 1):
				trigger_range = 6.2 # Bull charge reach
			if adx <= trigger_range and absf(dz) <= 1.65:
				_start_attack_telegraph()
			else:
				var spd := move_speed * (0.52 if (_slow_timer > 0.0 or health.is_stunned()) else 1.0)
				velocity.x = move_toward(velocity.x, float(_facing_dir) * spd, 14.0 * delta)
				velocity.z = move_toward(velocity.z, clampf(dz, -1.0, 1.0) * 1.8, 10.0 * delta)
			return

	state = AIState.PATROL
	if global_position.x > _spawn_x + 3.5:
		_patrol_dir = -1
	elif global_position.x < _spawn_x - 3.5:
		_patrol_dir = 1
	_facing_dir = _patrol_dir
	velocity.x = move_toward(velocity.x, float(_patrol_dir) * (move_speed * 0.45), 10.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)


func _start_attack_telegraph() -> void:
	_attack_counter += 1
	if boss_variant == "exo_commander":
		var v_cycle := _attack_counter % 3
		if v_cycle == 1:
			_pending_move_kind = "varken_3bolt"
			_pending_unblockable = false
			_pending_damage = 17.0
			state = AIState.TELEGRAPH_YELLOW
			_state_timer = 0.50
			_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
			GameState.start_combat_tutorial("parry")
		elif v_cycle == 2:
			_pending_move_kind = "varken_shockwave"
			_pending_unblockable = true
			_pending_damage = 32.0
			state = AIState.TELEGRAPH_RED
			_state_timer = 0.66
			_show_telegraph(PixelArtFactory.get_icon_red_bolt())
			GameState.start_combat_tutorial("dodge")
		else:
			_pending_move_kind = "varken_dash_cleave"
			_pending_unblockable = false
			_pending_damage = 22.0
			state = AIState.TELEGRAPH_YELLOW
			_state_timer = 0.46
			_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
			GameState.start_combat_tutorial("parry")
		return

	if boss_variant == "cyber_enforcer":
		var cycle := _attack_counter % 3
		if cycle == 1:
			_pending_move_kind = "laser_burst"
			_pending_unblockable = false
			_pending_damage = 16.0
			state = AIState.TELEGRAPH_YELLOW
			_state_timer = 0.52
			_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
		elif cycle == 2:
			_pending_move_kind = "shockwave"
			_pending_unblockable = true
			_pending_damage = 28.0
			state = AIState.TELEGRAPH_RED
			_state_timer = 0.68
			_show_telegraph(PixelArtFactory.get_icon_red_bolt())
			GameState.start_combat_tutorial("dodge")
		else:
			_pending_move_kind = "dash_cleave"
			_pending_unblockable = false
			_pending_damage = 20.0
			state = AIState.TELEGRAPH_YELLOW
			_state_timer = 0.48
			_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
			GameState.start_combat_tutorial("parry")
		return

	# Boss 1 (Heavy Juggernaut): alternates Yellow parryable cleave & Red unblockable charge/slam
	var is_red := (_attack_counter % 2 == 0)
	_pending_move_kind = "charge_slam" if is_red else "cleave"
	_pending_unblockable = is_red
	_pending_damage = 32.0 if is_red else 22.0
	if is_red:
		state = AIState.TELEGRAPH_RED
		_state_timer = 0.64
		_show_telegraph(PixelArtFactory.get_icon_red_bolt())
		GameState.start_combat_tutorial("dodge")
	else:
		state = AIState.TELEGRAPH_YELLOW
		_state_timer = 0.50
		_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
		GameState.start_combat_tutorial("parry")


func _execute_strike() -> void:
	_hide_telegraph()
	_attack_is_heavy = _pending_unblockable
	_attack_anim_timer = 0.45
	if GameState.is_player_invulnerable():
		state = AIState.PATROL
		return

	if boss_variant == "exo_commander":
		if _pending_move_kind == "varken_3bolt":
			var p_dir := _facing_dir
			for bi in range(3):
				var delay := float(bi) * 0.13
				var b_vel := Vector3(float(p_dir) * (12.4 + float(bi) * 0.9), 0.0, 0.0)
				if bi == 0:
					_spawn_enemy_projectile(global_position + Vector3(float(p_dir) * 0.85, 1.45, 0.0), b_vel, _pending_damage, false, "scifi_bolt", Color("#5ce8ff"))
				elif get_tree() != null:
					get_tree().create_timer(delay).timeout.connect(func() -> void:
						if is_instance_valid(self) and is_alive() and not GameState.is_ui_open():
							_spawn_enemy_projectile(global_position + Vector3(float(p_dir) * 0.85, 1.45, 0.0), b_vel, _pending_damage, false, "scifi_bolt", Color("#5ce8ff"))
					)
			state = AIState.RECOVER
			_state_timer = 0.88
			return
		elif _pending_move_kind == "varken_shockwave":
			_spawn_heavy_slam_fx(global_position, 4.9, Color("#4ef0ff"))
			var v_slam_outcome := "MISS"
			if _player_ref != null and is_instance_valid(_player_ref):
				var d_xz := Vector2(_player_ref.global_position.x - global_position.x, _player_ref.global_position.z - global_position.z).length()
				var dy := absf(_player_ref.global_position.y - global_position.y)
				if d_xz <= 4.7 and dy <= 1.35:
					var combat_comp := _player_ref.get_node_or_null("CombatComponent") as CombatComponent
					if combat_comp != null:
						v_slam_outcome = combat_comp.receive_enemy_attack(self, _pending_damage, true)
			if v_slam_outcome == "EVADED" or v_slam_outcome == "MISS":
				if _player_ref != null and is_instance_valid(_player_ref) and _player_ref.global_position.distance_to(global_position) <= 8.5:
					trigger_stagger_window(1.55, "STAGGERED! 1.5s")
					return
			state = AIState.RECOVER
			_state_timer = 0.88
			return
		else:
			velocity.x = float(_facing_dir) * 13.0
			_try_melee_hit(3.8)
			return

	if boss_variant == "cyber_enforcer":
		if _pending_move_kind == "laser_burst":
			var p_dir := _facing_dir
			for bi in range(3):
				var delay := float(bi) * 0.14
				var b_vel := Vector3(float(p_dir) * (11.5 + float(bi) * 0.8), 0.0, 0.0)
				if bi == 0:
					_spawn_enemy_projectile(global_position + Vector3(float(p_dir) * 0.8, 1.35, 0.0), b_vel, _pending_damage, false, "boss_orb", Color("#4ee8ff"))
				elif get_tree() != null:
					get_tree().create_timer(delay).timeout.connect(func() -> void:
						if is_instance_valid(self) and is_alive() and not GameState.is_ui_open():
							_spawn_enemy_projectile(global_position + Vector3(float(p_dir) * 0.8, 1.35, 0.0), b_vel, _pending_damage, false, "boss_orb", Color("#4ee8ff"))
					)
			state = AIState.RECOVER
			_state_timer = 0.95
			return
		elif _pending_move_kind == "shockwave":
			_spawn_heavy_slam_fx(global_position, 4.4, Color("#ff4764"))
			var slam_outcome := "MISS"
			if _player_ref != null and is_instance_valid(_player_ref):
				var d_xz := Vector2(_player_ref.global_position.x - global_position.x, _player_ref.global_position.z - global_position.z).length()
				var dy := absf(_player_ref.global_position.y - global_position.y)
				if d_xz <= 4.3 and dy <= 1.25:
					var combat_comp := _player_ref.get_node_or_null("CombatComponent") as CombatComponent
					if combat_comp != null:
						slam_outcome = combat_comp.receive_enemy_attack(self, _pending_damage, true)
			if slam_outcome == "EVADED" or slam_outcome == "MISS":
				if _player_ref != null and is_instance_valid(_player_ref) and _player_ref.global_position.distance_to(global_position) <= 8.0:
					trigger_stagger_window(1.55, "STAGGERED! 1.5s")
					return
			state = AIState.RECOVER
			_state_timer = 0.90
			return
		else:
			velocity.x = float(_facing_dir) * 12.0
			_try_melee_hit(3.5)
			return

	# Boss 1 (Heavy Juggernaut): bull charge + shockwave slam vs cleave
	if _pending_move_kind == "charge_slam":
		velocity.x = float(_facing_dir) * 12.5
		_spawn_heavy_slam_fx(global_position + Vector3(float(_facing_dir) * 1.4, 0.0, 0.0), 3.6, Color("#ff6842"))
		var hit_res := _try_melee_hit(4.4)
		if hit_res == "EVADED" or hit_res == "MISS":
			if _player_ref != null and is_instance_valid(_player_ref) and _player_ref.global_position.distance_to(global_position) <= 8.5:
				trigger_stagger_window(1.55, "STAGGERED! 1.5s")
	else:
		_try_melee_hit(attack_range + 0.65)


func on_heavy_attack_dodged() -> void:
	if not is_alive():
		return
	trigger_stagger_window(1.55, "STAGGERED! 1.5s")
	if _player_ref != null and is_instance_valid(_player_ref):
		var combat_comp := _player_ref.get_node_or_null("CombatComponent") as CombatComponent
		if combat_comp != null:
			combat_comp.trigger_boss_stagger_feedback(global_position)


func _try_melee_hit(reach_x: float) -> String:
	var outcome := "MISS"
	if _player_ref != null and is_instance_valid(_player_ref):
		var dx := absf(_player_ref.global_position.x - global_position.x)
		var dy := absf(_player_ref.global_position.y - global_position.y)
		var dz := absf(_player_ref.global_position.z - global_position.z)
		if dx <= reach_x and dy <= 1.85 and dz <= 1.55:
			var combat_comp := _player_ref.get_node_or_null("CombatComponent") as CombatComponent
			if combat_comp != null:
				outcome = combat_comp.receive_enemy_attack(self, _pending_damage, _pending_unblockable)
				if outcome == "PARRIED" or outcome == "EVADED":
					return outcome
	state = AIState.RECOVER
	_state_timer = 0.80
	return outcome


func _update_sprite_visuals(delta: float) -> void:
	# Boss sheets (CraftPix Bosses 1/2/3 & SciFi Antagonists) store solid cream/red silhouette
	# blobs inside Hurt.png Frame 1 — bypass "hurt"/"stunned" sheet swaps and rely cleanly on
	# capped shader hit_flash_amount (<= 0.42) + recoil tilt + circling stun stars!
	if _sprite != null:
		_sprite.flip_h = _facing_dir < 0
		_recoil_tilt = lerpf(_recoil_tilt, 0.0, 1.0 - exp(-16.0 * delta))
		_sprite.rotation_degrees.z = _recoil_tilt
		_sprite.scale = _sprite.scale.lerp(Vector3.ONE, 1.0 - exp(-14.0 * delta))
		if state != AIState.DEAD and _sprite.sprite_frames != null:
			var target_anim := "idle"
			if state == AIState.TELEGRAPH_RED and _sprite.sprite_frames.has_animation("attack_heavy"):
				target_anim = "attack_heavy"
			elif state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED or _attack_anim_timer > 0.0:
				target_anim = "attack"
			elif state != AIState.STUNNED and absf(velocity.x) > 0.35:
				target_anim = "walk"
			if _sprite.sprite_frames.has_animation(target_anim) and _sprite.animation != target_anim:
				_sprite.play(target_anim)
		if _sprite_mat != null:
			var cur_flash: Variant = _sprite_mat.get_shader_parameter("hit_flash_amount")
			if cur_flash is float and float(cur_flash) > MAX_BOSS_HIT_FLASH:
				_sprite_mat.set_shader_parameter("hit_flash_amount", MAX_BOSS_HIT_FLASH)

	if _telegraph_sprite != null and _telegraph_sprite.visible:
		if state == AIState.STUNNED:
			_stun_spin += delta * 7.5
			_telegraph_sprite.scale = Vector3.ONE
			_telegraph_sprite.modulate = Color.WHITE
			_telegraph_sprite.position.x = sin(_stun_spin) * 0.22
			_telegraph_sprite.position.y = _telegraph_y + cos(_stun_spin * 2.0) * 0.06
		elif state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED:
			_telegraph_pulse += delta * 18.0
			var pulse := 1.08 + sin(_telegraph_pulse) * 0.20
			_telegraph_sprite.scale = Vector3(pulse, pulse, 1.0)
			_telegraph_sprite.position.x = 0.0
			_telegraph_sprite.position.y = _telegraph_y + sin(_telegraph_pulse * 0.5) * 0.06
			_telegraph_sprite.modulate = Color(1.32, 1.24, 0.92, 1.0) if state == AIState.TELEGRAPH_YELLOW else Color(1.42, 0.88, 0.90, 1.0)


func _on_boss_damaged(_amt: float, _src: Node3D) -> void:
	if health == null:
		return
	if _sprite_mat != null:
		_sprite_mat.set_shader_parameter("hit_flash_amount", minf(0.38, MAX_BOSS_HIT_FLASH))
	GameState.boss_status_changed.emit(is_alive(), health.current_hp, health.max_hp, boss_title)
	var threshold := 0.50 if boss_variant == "exo_commander" else (0.55 if boss_variant == "cyber_enforcer" else 0.60)
	if not _reinforcement_called and is_alive() and health.current_hp <= health.max_hp * threshold:
		_reinforcement_called = true
		_call_reinforcements()


func _call_reinforcements() -> void:
	if get_parent() == null:
		return
	if boss_variant == "exo_commander":
		var v_drone := DRONE_SCRIPT.new()
		v_drone.name = "VarkenSubstationDrone"
		get_parent().add_child(v_drone)
		v_drone.global_position = Vector3(clampf(global_position.x - 4.8, 200.0, 248.0), 2.6, -0.25)
		var v_guard := ENFORCER_SCRIPT.new()
		v_guard.enemy_archetype = "blade_dasher"
		get_parent().add_child(v_guard)
		v_guard.global_position = Vector3(clampf(global_position.x + 5.2, 200.0, 248.0), global_position.y, -0.3)
		GameState.spawn_floating_text(global_position + Vector3(0, 3.0, 0), "LAZARUS ESCORT DEPLOYED!", Color("#5ce8ff"))
		GameState.push_notification("EXO-COMMANDER VARKEN DEPLOYED SUBSTATION ESCORTS!")
		return
	if boss_variant == "cyber_enforcer":
		for r_spec in [
			{"arch": "cyber_rifler", "x": clampf(global_position.x - 5.5, 130.0, 160.0)},
			{"arch": "blade_dasher", "x": clampf(global_position.x + 4.5, 130.0, 160.0)},
		]:
			var guard := ENFORCER_SCRIPT.new()
			guard.enemy_archetype = str(r_spec["arch"])
			get_parent().add_child(guard)
			guard.global_position = Vector3(float(r_spec["x"]), global_position.y, -0.3)
		GameState.spawn_floating_text(global_position + Vector3(0, 2.8, 0), "SECURITY WAVE!", Color("#5ce8ff"))
		GameState.push_notification("CHROME WARDEN CALLED T-MART ENFORCERS!")
		return

	var drone := DRONE_SCRIPT.new()
	drone.name = "BossSupportDrone"
	get_parent().add_child(drone)
	drone.global_position = Vector3(clampf(global_position.x + 3.2, 168.0, 214.0), 2.55, -0.25)
	GameState.spawn_floating_text(global_position + Vector3(0, 2.8, 0), "DRONE REINFORCEMENT!", Color("#ff4d5e"))
	GameState.push_notification("SECTOR JUGGERNAUT DEPLOYED SUPPORT DRONE!")


func _on_died() -> void:
	state = AIState.DEAD
	_hide_telegraph()
	_clear_active_projectiles()
	collision_layer = 0
	if _contact_shadow != null:
		_contact_shadow.visible = false
	if boss_variant == "exo_commander":
		_drop_loot_pickups(scrap_drop, 220, 3, 1, 2)
		if get_parent() != null:
			LootPickup.spawn_drop(get_parent(), global_position, LootPickup.PickupKind.SPIRE_CIPHER, 1, "spire_access_cipher", global_position.y)
		GameState.mark_varken_defeated()
		GameState.boss_status_changed.emit(false, 0.0, max_hp, boss_title)
		GameState.push_notification("EXO-COMMANDER VARKEN DEFEATED! CLAIMED SPIRE ACCESS CIPHER!")
	elif boss_variant == "cyber_enforcer":
		_drop_loot_pickups(scrap_drop, 180, 4, 1, 2)
		if get_parent() != null:
			LootPickup.spawn_drop(get_parent(), global_position, LootPickup.PickupKind.METRO_KEYCARD, 1, "metro_override_keycard", global_position.y)
		GameState.mark_boss2_defeated()
		GameState.boss_status_changed.emit(false, 0.0, max_hp, boss_title)
		GameState.push_notification("SYNDICATE BOSS DEFEATED! CLAIMED METRO OVERRIDE KEYCARD!")
	else:
		_drop_loot_pickups(scrap_drop, 150, 3, 1, 1)
		GameState.mark_boss_defeated()
		GameState.boss_status_changed.emit(false, 0.0, max_hp, boss_title)
		GameState.push_notification("SECTOR JUGGERNAUT DEFEATED! (+45 SCRAP, +150 CREDITS, +3 CHIPS, +1 POWER CELL)")
	_fade_out_on_death(0.32)
