class_name EnemyBoss
extends EnemyEnforcer

## Distinct Multi-Phase Boss Roster using Free Bosses & Sci-Fi Antagonists Sprite Sheet Packs:
## - "juggernaut" (Boss 1 — District 5 Overpass Plaza): ~2.5m hulking bruiser with heavy charge/slam + parryable cleave
## - "cyber_enforcer" (Boss 2 — T-Mart Mall Atrium): ~2.3m ranged laser-orb burst + radial floor shockwave warden
## - "exo_commander" (Act 2 Climax — District 07 Lazarus Substation): EXO-COMMANDER VARKEN with yellow parryable 3-bolt salvo, exo-cleave & red high-voltage shockwave slam
## - "lazarus_prime" (Act 3 Final Boss — Syndicate Spire Lazarus Core): DIRECTOR ORLOV // LAZARUS PRIME two-phase fight with plasma blade 3-bolt parryable lunges, red shockwave dash, Phase 2 reactor surge + 2 hackable shield drones + red overhead orbital beam/slam

signal phase2_triggered

const MAX_BOSS_HIT_FLASH: float = 0.42

@export var boss_variant: String = "juggernaut"
@export var boss_title: String = "SECTOR JUGGERNAUT"

const DRONE_SCRIPT := preload("res://src/entities/enemies/enemy_drone.gd")
const ENFORCER_SCRIPT := preload("res://src/entities/enemies/enemy_enforcer.gd")

var _reinforcement_called: bool = false
var _phase2_active: bool = false
var _arena_engaged: bool = false
var _pending_move_kind: String = "cleave"
var _shield_drones: Array[EnemyDrone] = []
var _shield_ring_mesh: MeshInstance3D = null
var _vex_shield_hack_disrupt_timer: float = 0.0
var _vex_shield_hackable: HackableComponent = null
var _orbital_warn_nodes: Array[Node3D] = []
var _orbital_target_xs: Array[float] = []
var _has_arena_containment: bool = false
var arena_trigger_min_x: float = -100000.0
var arena_trigger_max_x: float = 100000.0
var arena_clamp_min_x: float = -100000.0
var arena_clamp_max_x: float = 100000.0


func configure_arena_containment(trigger_min_x: float, clamp_min_x: float, clamp_max_x: float, trigger_max_x: float = 100000.0) -> void:
	_has_arena_containment = true
	arena_trigger_min_x = trigger_min_x
	arena_trigger_max_x = trigger_max_x
	arena_clamp_min_x = minf(clamp_min_x, clamp_max_x)
	arena_clamp_max_x = maxf(clamp_min_x, clamp_max_x)
	set_patrol_bounds(arena_clamp_min_x, arena_clamp_max_x, -1.65, 0.90)


func is_arena_engaged() -> bool:
	return _arena_engaged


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
	elif boss_variant == "lazarus_prime":
		if boss_title == "SECTOR JUGGERNAUT" or boss_title.is_empty():
			boss_title = "DIRECTOR ORLOV // LAZARUS PRIME"
		max_hp = 460.0
		move_speed = 3.85
		detect_range = 24.0
		attack_range = 10.6
		scrap_drop = 100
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
		var rim_col := Color("#5ce8ff") if boss_variant == "cyber_enforcer" else (Color("#ff4d6d") if boss_variant == "exo_commander" else (Color("#ff3558") if boss_variant == "lazarus_prime" else Color("#ff7654")))
		_configure_sprite_for_frames(sf, px_sz, fh, 0.78, 0.36, rim_col)
		if boss_variant == "exo_commander" and _sprite_mat != null:
			_sprite_mat.set_shader_parameter("modulate_tint", Color(1.04, 0.88, 0.90, 1.0))
		elif boss_variant == "lazarus_prime" and _sprite_mat != null:
			_sprite_mat.set_shader_parameter("modulate_tint", Color(1.08, 0.92, 0.98, 1.0))
			_build_lazarus_shield_ring()
			add_to_group("hackables")
			_vex_shield_hackable = HackableComponent.new()
			_vex_shield_hackable.name = "VexExoShieldHackable"
			_vex_shield_hackable.ram_cost = 1
			_vex_shield_hackable.action_label = "DISRUPT ORLOV EXO-SHIELD"
			_vex_shield_hackable.one_shot = false
			_vex_shield_hackable.reset_cooldown = 7.0
			add_child(_vex_shield_hackable)
			_vex_shield_hackable.hacked.connect(_on_vex_shield_hacked)
		if health != null:
			health.set_flash_sprite(_sprite)

	if _telegraph_sprite != null:
		_telegraph_y = 2.95
		_telegraph_sprite.pixel_size = 0.044
		_telegraph_sprite.position = Vector3(0.0, _telegraph_y, 0.14)

	if health != null:
		health.damaged.connect(_on_boss_damaged)

	# Guarantee Director Vex // Lazarus Prime is ALWAYS strictly contained inside the expanded Reactor Chamber
	if boss_variant == "lazarus_prime" and not _has_arena_containment:
		configure_arena_containment(316.0, 320.0, 376.0)


func _apply_gravity_and_move(delta: float) -> void:
	if _has_arena_containment:
		if global_position.x <= arena_clamp_min_x + 0.04 and velocity.x < 0.0:
			velocity.x = 0.0
		elif global_position.x >= arena_clamp_max_x - 0.04 and velocity.x > 0.0:
			velocity.x = 0.0
	super._apply_gravity_and_move(delta)
	if _has_arena_containment:
		var clamped_x := clampf(global_position.x, arena_clamp_min_x, arena_clamp_max_x)
		if clamped_x != global_position.x:
			global_position.x = clamped_x
			velocity.x = 0.0
			_patrol_dir = 1 if clamped_x <= arena_clamp_min_x + 0.05 else -1


func _can_enter_distance_sleep() -> bool:
	return super._can_enter_distance_sleep() and not _arena_engaged


func _update_ai(delta: float) -> void:
	if boss_variant == "lazarus_prime":
		_update_lazarus_shield_state(delta)

	var valid_player := _player_ref != null and is_instance_valid(_player_ref) and _is_same_world_layer(global_position, _player_ref.global_position)
	var player_inside_trigger := valid_player
	if _has_arena_containment:
		player_inside_trigger = valid_player and _player_ref.global_position.x >= arena_trigger_min_x and _player_ref.global_position.x <= arena_trigger_max_x

	if _has_arena_containment:
		if player_inside_trigger and not _arena_engaged:
			_arena_engaged = true
			GameState.boss_status_changed.emit(true, health.current_hp, health.max_hp, boss_title)
			_trigger_boss_entry_radio_comms()
		elif not player_inside_trigger and _arena_engaged:
			_arena_engaged = false
			GameState.boss_status_changed.emit(false, health.current_hp, health.max_hp, boss_title)
	elif valid_player:
		var dx_arena := absf(_player_ref.global_position.x - global_position.x)
		if dx_arena <= 22.0 and not _arena_engaged:
			_arena_engaged = true
			GameState.boss_status_changed.emit(true, health.current_hp, health.max_hp, boss_title)
			_trigger_boss_entry_radio_comms()
		elif dx_arena > 28.0 and _arena_engaged:
			_arena_engaged = false
			GameState.boss_status_changed.emit(false, health.current_hp, health.max_hp, boss_title)
	elif _arena_engaged:
		_arena_engaged = false
		GameState.boss_status_changed.emit(false, health.current_hp, health.max_hp, boss_title)

	# Strict Trigger Gate: when player has NOT entered the chamber, stay dormant/patrolling peacefully inside!
	if _has_arena_containment and not player_inside_trigger:
		if state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED:
			_hide_telegraph()
			_clear_orbital_telegraph()
		if state == AIState.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
			velocity.z = 0.0
			_state_timer -= delta
			if _state_timer <= 0.0:
				_hide_telegraph()
				state = AIState.PATROL
			return
		state = AIState.PATROL
		var p_min := maxf(_spawn_x - 3.5, arena_clamp_min_x + 1.0)
		var p_max := minf(_spawn_x + 3.5, arena_clamp_max_x - 1.0)
		if global_position.x > p_max:
			_patrol_dir = -1
		elif global_position.x < p_min:
			_patrol_dir = 1
		_facing_dir = _patrol_dir
		velocity.x = move_toward(velocity.x, float(_patrol_dir) * (move_speed * 0.42), 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
		return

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
		if _state_timer > _telegraph_duration * 0.55 and not _facing_locked and _player_ref != null and is_instance_valid(_player_ref):
			_facing_dir = 1 if _player_ref.global_position.x >= global_position.x else -1
		else:
			_facing_locked = true
		_state_timer -= delta
		if _state_timer <= 0.0:
			_execute_strike()
		return

	if valid_player:
		var dx := _player_ref.global_position.x - global_position.x
		var adx := absf(dx)
		var ady := absf(_player_ref.global_position.y - global_position.y)
		var dz := _player_ref.global_position.z - global_position.z
		var aggro_ok := (player_inside_trigger and ady <= MAX_AGGRO_DELTA_Y) if _has_arena_containment else (adx <= detect_range and ady <= MAX_AGGRO_DELTA_Y and global_position.distance_to(_player_ref.global_position) <= 28.0)
		if aggro_ok:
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
	_facing_locked = false
	if boss_variant == "lazarus_prime":
		if _phase2_active:
			var p2_cycle := _attack_counter % 4
			if p2_cycle == 1:
				_pending_move_kind = "vex_plasma_lance_combo"
				_pending_unblockable = false
				_pending_damage = 19.0
				state = AIState.TELEGRAPH_YELLOW
				_telegraph_duration = 0.44
				_state_timer = _telegraph_duration
				_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
				GameState.start_combat_tutorial("parry")
			elif p2_cycle == 2:
				_pending_move_kind = "vex_dual_laser_pylons"
				_pending_unblockable = true
				_pending_damage = 32.0
				state = AIState.TELEGRAPH_RED
				_telegraph_duration = 0.90
				_state_timer = _telegraph_duration
				var base_x := _player_ref.global_position.x if (_player_ref != null and is_instance_valid(_player_ref)) else (global_position.x + float(_facing_dir) * 3.5)
				var offset_sign := 1.0 if base_x < (arena_clamp_min_x + arena_clamp_max_x) * 0.5 else -1.0
				var tx1 := clampf(base_x, arena_clamp_min_x + 2.0, arena_clamp_max_x - 2.0) if _has_arena_containment else base_x
				var tx2 := clampf(base_x + offset_sign * 5.2, arena_clamp_min_x + 2.0, arena_clamp_max_x - 2.0) if _has_arena_containment else (base_x + 5.2)
				_orbital_target_xs = [tx1, tx2]
				_spawn_dual_laser_pylon_telegraphs(_orbital_target_xs)
				_show_telegraph(PixelArtFactory.get_icon_red_bolt())
				GameState.start_combat_tutorial("dodge")
			elif p2_cycle == 3:
				_pending_move_kind = "vex_3bolt_lunge"
				_pending_unblockable = false
				_pending_damage = 18.0
				state = AIState.TELEGRAPH_YELLOW
				_telegraph_duration = 0.46
				_state_timer = _telegraph_duration
				_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
				GameState.start_combat_tutorial("parry")
			else:
				_pending_move_kind = "vex_hover_leap_shockwave"
				_pending_unblockable = true
				_pending_damage = 30.0
				state = AIState.TELEGRAPH_RED
				_telegraph_duration = 0.62
				_state_timer = _telegraph_duration
				_show_telegraph(PixelArtFactory.get_icon_red_bolt())
				GameState.start_combat_tutorial("dodge")
		else:
			var p1_cycle := _attack_counter % 3
			if p1_cycle == 1:
				_pending_move_kind = "vex_plasma_lance_combo"
				_pending_unblockable = false
				_pending_damage = 18.0
				state = AIState.TELEGRAPH_YELLOW
				_telegraph_duration = 0.46
				_state_timer = _telegraph_duration
				_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
				GameState.start_combat_tutorial("parry")
			elif p1_cycle == 2:
				_pending_move_kind = "vex_hover_leap_shockwave"
				_pending_unblockable = true
				_pending_damage = 28.0
				state = AIState.TELEGRAPH_RED
				_telegraph_duration = 0.64
				_state_timer = _telegraph_duration
				_show_telegraph(PixelArtFactory.get_icon_red_bolt())
				GameState.start_combat_tutorial("dodge")
			else:
				_pending_move_kind = "vex_3bolt_lunge"
				_pending_unblockable = false
				_pending_damage = 17.0
				state = AIState.TELEGRAPH_YELLOW
				_telegraph_duration = 0.48
				_state_timer = _telegraph_duration
				_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
				GameState.start_combat_tutorial("parry")
		return

	if boss_variant == "exo_commander":
		var v_cycle := _attack_counter % 3
		if v_cycle == 1:
			_pending_move_kind = "varken_3bolt"
			_pending_unblockable = false
			_pending_damage = 17.0
			state = AIState.TELEGRAPH_YELLOW
			_telegraph_duration = 0.50
			_state_timer = _telegraph_duration
			_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
			GameState.start_combat_tutorial("parry")
		elif v_cycle == 2:
			_pending_move_kind = "varken_shockwave"
			_pending_unblockable = true
			_pending_damage = 32.0
			state = AIState.TELEGRAPH_RED
			_telegraph_duration = 0.66
			_state_timer = _telegraph_duration
			_show_telegraph(PixelArtFactory.get_icon_red_bolt())
			GameState.start_combat_tutorial("dodge")
		else:
			_pending_move_kind = "varken_dash_cleave"
			_pending_unblockable = false
			_pending_damage = 22.0
			state = AIState.TELEGRAPH_YELLOW
			_telegraph_duration = 0.46
			_state_timer = _telegraph_duration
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
			_telegraph_duration = 0.52
			_state_timer = _telegraph_duration
			_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
		elif cycle == 2:
			_pending_move_kind = "shockwave"
			_pending_unblockable = true
			_pending_damage = 28.0
			state = AIState.TELEGRAPH_RED
			_telegraph_duration = 0.68
			_state_timer = _telegraph_duration
			_show_telegraph(PixelArtFactory.get_icon_red_bolt())
			GameState.start_combat_tutorial("dodge")
		else:
			_pending_move_kind = "dash_cleave"
			_pending_unblockable = false
			_pending_damage = 20.0
			state = AIState.TELEGRAPH_YELLOW
			_telegraph_duration = 0.48
			_state_timer = _telegraph_duration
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
		_telegraph_duration = 0.64
		_state_timer = _telegraph_duration
		_show_telegraph(PixelArtFactory.get_icon_red_bolt())
		GameState.start_combat_tutorial("dodge")
	else:
		state = AIState.TELEGRAPH_YELLOW
		_telegraph_duration = 0.50
		_state_timer = _telegraph_duration
		_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
		GameState.start_combat_tutorial("parry")


func _execute_strike() -> void:
	_hide_telegraph()
	_facing_locked = true
	_attack_is_heavy = _pending_unblockable
	_attack_anim_timer = 0.45
	_strike_pose_timer = 0.28
	if GameState.is_player_invulnerable():
		_clear_orbital_telegraph()
		state = AIState.PATROL
		return

	if boss_variant == "lazarus_prime":
		if _pending_move_kind == "vex_plasma_lance_combo":
			var p_dir := _facing_dir
			velocity.x = float(p_dir) * (15.5 if _phase2_active else 13.8)
			_spawn_faction_slash_arc(Color("#4ef4ff"), 1.38, 0)
			var first_res := _try_melee_hit(4.4)
			if first_res == "PARRIED":
				return
			# Second rapid crimson-cyan plasma-lance thrust follow-up!
			if get_tree() != null:
				var f_dmg := _pending_damage * 0.80
				get_tree().create_timer(0.24).timeout.connect(func() -> void:
					if not is_instance_valid(self) or not is_alive() or state == AIState.STUNNED or GameState.is_ui_open():
						return
					_facing_dir = p_dir
					velocity.x = float(p_dir) * 12.2
					_attack_anim_timer = 0.30
					_spawn_faction_slash_arc(Color("#ff3558"), 1.46, 1)
					var prev_dmg := _pending_damage
					_pending_damage = f_dmg
					_try_melee_hit(4.4)
					_pending_damage = prev_dmg
				)
			state = AIState.RECOVER
			_state_timer = 0.72 if _phase2_active else 0.84
			return
		elif _pending_move_kind == "vex_3bolt_lunge":
			var p_dir := _facing_dir
			velocity.x = float(p_dir) * 10.5
			_spawn_faction_slash_arc(Color("#5cf4ff"), 1.28, 0)
			for bi in range(3):
				var delay := float(bi) * 0.11
				var b_vel := Vector3(float(p_dir) * (13.8 + float(bi) * 1.1), 0.0, 0.0)
				if bi == 0:
					_spawn_enemy_projectile(global_position + Vector3(float(p_dir) * 0.9, 1.48, 0.0), b_vel, _pending_damage, false, "scifi_bolt", Color("#5cf4ff"))
				elif get_tree() != null:
					get_tree().create_timer(delay).timeout.connect(func() -> void:
						if is_instance_valid(self) and is_alive() and not GameState.is_ui_open():
							_spawn_enemy_projectile(global_position + Vector3(float(p_dir) * 0.9, 1.48, 0.0), b_vel, _pending_damage, false, "scifi_bolt", Color("#ff4666"))
					)
			state = AIState.RECOVER
			_state_timer = 0.76 if _phase2_active else 0.86
			return
		elif _pending_move_kind == "vex_hover_leap_shockwave":
			# Exo-Thruster Hover-Leap Ground Plasma Shockwave (RED unblockable!)
			velocity.x = float(_facing_dir) * 13.5
			if is_on_floor():
				velocity.y = 6.8
			_spawn_faction_slash_arc(Color("#ff304c"), 1.55, 2)
			var slam_origin := global_position + Vector3(float(_facing_dir) * 1.8, 0.0, 0.0)
			_spawn_heavy_slam_fx(slam_origin, 5.2, Color("#ff304c"))
			_spawn_shockwave_ring(slam_origin, 5.2, Color("#4ef2ff"))
			var dash_res := _try_melee_hit(4.9)
			if dash_res == "EVADED" or dash_res == "MISS":
				if _player_ref != null and is_instance_valid(_player_ref) and _player_ref.global_position.distance_to(global_position) <= 9.5:
					trigger_stagger_window(1.55, "STAGGERED! 1.5s")
					return
			state = AIState.RECOVER
			_state_timer = 0.82
			return
		elif _pending_move_kind == "vex_dual_laser_pylons":
			_clear_orbital_telegraph()
			var any_hit := false
			var any_evaded := false
			for tx in _orbital_target_xs:
				var strike_pos := Vector3(tx, global_position.y, -0.25)
				_spawn_orbital_beam_impact(strike_pos)
				if _player_ref != null and is_instance_valid(_player_ref):
					var dx_orb := absf(_player_ref.global_position.x - tx)
					var dy_orb := absf(_player_ref.global_position.y - global_position.y)
					if dx_orb <= 2.10 and dy_orb <= 2.2:
						var combat_comp := _player_ref.get_node_or_null("CombatComponent") as CombatComponent
						if combat_comp != null:
							var res := combat_comp.receive_enemy_attack(self, _pending_damage, true)
							if res == "EVADED":
								any_evaded = true
							elif res == "HIT":
								any_hit = true
			if not any_hit and (any_evaded or (_player_ref != null and is_instance_valid(_player_ref) and _player_ref.global_position.distance_to(global_position) <= 13.0)):
				trigger_stagger_window(1.55, "PYLONS DODGED! STAGGER 1.5s")
				return
			state = AIState.RECOVER
			_state_timer = 0.88
			return
		else:
			velocity.x = float(_facing_dir) * 14.0
			_spawn_faction_slash_arc(Color("#4ef4ff"), 1.35, 0)
			_try_melee_hit(4.2)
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
		var rel_x := _player_ref.global_position.x - global_position.x
		var dx := absf(rel_x)
		var dy := absf(_player_ref.global_position.y - global_position.y)
		var dz := absf(_player_ref.global_position.z - global_position.z)
		var in_front_arc := (rel_x * float(_facing_dir)) >= -0.65
		if in_front_arc and dx <= reach_x and dy <= 1.85 and dz <= 1.55:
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
	# capped shader hit_flash_amount (<= 0.42) + 3-phase anticipation/strike tilt + circling stun stars!
	if _sprite != null:
		_sprite.flip_h = _facing_dir < 0
		_recoil_tilt = lerpf(_recoil_tilt, 0.0, 1.0 - exp(-15.0 * delta))
		var pose_tilt := 0.0
		var pose_ox := 0.0
		var pose_oy := 0.0
		if state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED:
			var prog := clampf(1.0 - (_state_timer / maxf(0.06, _telegraph_duration)), 0.0, 1.0)
			var ease_p := sin(prog * PI * 0.5)
			pose_tilt = (14.0 if state == AIState.TELEGRAPH_RED else 10.0) * float(_facing_dir) * ease_p
			pose_ox = -0.14 * float(_facing_dir) * ease_p
			pose_oy = -0.04 * ease_p
		elif _strike_pose_timer > 0.0:
			var st := clampf(_strike_pose_timer / 0.28, 0.0, 1.0)
			pose_tilt = (-15.0 if _attack_is_heavy else -11.0) * float(_facing_dir) * st
			pose_ox = 0.18 * float(_facing_dir) * st
		_sprite.rotation_degrees.z = lerpf(_sprite.rotation_degrees.z, pose_tilt + _recoil_tilt, 1.0 - exp(-20.0 * delta))
		_sprite.position = _sprite.position.lerp(Vector3(pose_ox, _sprite_base_y + pose_oy, 0.0), 1.0 - exp(-18.0 * delta))
		_sprite.scale = _sprite.scale.lerp(Vector3.ONE, 1.0 - exp(-14.0 * delta))
		if state != AIState.DEAD and _sprite.sprite_frames != null:
			if _hit_freeze_timer > 0.0:
				_sprite.pause()
			else:
				var target_anim := "idle"
				if state == AIState.TELEGRAPH_RED and _sprite.sprite_frames.has_animation("attack_heavy"):
					target_anim = "attack_heavy"
				elif state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED or _attack_anim_timer > 0.0:
					target_anim = "attack"
				elif state != AIState.STUNNED and absf(velocity.x) > 0.35:
					target_anim = "walk"
				if _sprite.sprite_frames.has_animation(target_anim) and (_sprite.animation != target_anim or not _sprite.is_playing()):
					_sprite.play(target_anim)
		if _sprite_mat != null:
			var cur_flash := maxf(_hit_flash_amount, health.current_hit_flash if health != null else 0.0)
			if cur_flash > MAX_BOSS_HIT_FLASH:
				_set_hit_flash_amount(MAX_BOSS_HIT_FLASH, MAX_BOSS_HIT_FLASH)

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
	_set_hit_flash_amount(minf(0.38, MAX_BOSS_HIT_FLASH), MAX_BOSS_HIT_FLASH)
	GameState.boss_status_changed.emit(is_alive(), health.current_hp, health.max_hp, boss_title)
	var threshold := 0.50 if (boss_variant == "exo_commander" or boss_variant == "lazarus_prime") else (0.55 if boss_variant == "cyber_enforcer" else 0.60)
	if not _reinforcement_called and is_alive() and health.current_hp <= health.max_hp * threshold:
		_reinforcement_called = true
		_call_reinforcements()


func _call_reinforcements() -> void:
	if get_parent() == null:
		return
	if boss_variant == "lazarus_prime":
		_enter_lazarus_phase2()
		return
	if boss_variant == "exo_commander":
		var v_drone := DRONE_SCRIPT.new()
		v_drone.name = "VarkenSubstationDrone"
		v_drone.enemy_archetype = "d07_industrial_drone"
		v_drone.enemy_title = "INDUSTRIAL WELDER DRONE"
		get_parent().add_child(v_drone)
		v_drone.global_position = Vector3(clampf(global_position.x - 4.8, 200.0, 248.0), 2.6, -0.25)
		var v_guard := ENFORCER_SCRIPT.new()
		v_guard.enemy_archetype = "d07_marauder"
		v_guard.enemy_title = "HIGHWAY MARAUDER"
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
	_clear_orbital_telegraph()
	_clear_active_projectiles()
	collision_layer = 0
	var cfx_boss := get_node_or_null("/root/CombatFXManager")
	if cfx_boss != null and cfx_boss.has_method("check_and_trigger_enemy_defeat_finisher"):
		cfx_boss.call("check_and_trigger_enemy_defeat_finisher", self, true, boss_title)
	var am_boss := get_node_or_null("/root/AudioManager")
	if am_boss != null and am_boss.has_method("play_sfx"):
		am_boss.call("play_sfx", "boss_defeat", 0.0, 0.02)
	if _contact_shadow != null:
		_contact_shadow.visible = false
	if _shield_ring_mesh != null and is_instance_valid(_shield_ring_mesh):
		_shield_ring_mesh.visible = false
	if boss_variant == "lazarus_prime":
		for sd in _shield_drones:
			if is_instance_valid(sd) and sd.is_alive():
				sd.health.take_damage(999.0, self)
		_shield_drones.clear()
		_drop_loot_pickups(45, 250, 2, 1, 2)
		GameState.mark_lazarus_prime_defeated(global_position)
		GameState.boss_status_changed.emit(false, 0.0, max_hp, boss_title)
	elif boss_variant == "exo_commander":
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


func is_phase2_active() -> bool:
	return _phase2_active


func get_active_shield_drone_count() -> int:
	var active_count := 0
	for sd in _shield_drones:
		if is_instance_valid(sd) and sd.is_alive() and not sd.health.is_stunned():
			active_count += 1
	return active_count


func _build_lazarus_shield_ring() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var ring := MeshInstance3D.new()
	ring.name = "LazarusShieldHalo"
	var torus := TorusMesh.new()
	torus.inner_radius = 1.05
	torus.outer_radius = 1.18
	torus.rings = 20
	torus.ring_segments = 8
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.28, 0.92, 1.0, 0.52)
	mat.emission_enabled = true
	mat.emission = Color("#48ecff")
	mat.emission_energy_multiplier = 1.35
	ring.material_override = mat
	ring.position = Vector3(0.0, 1.35, 0.0)
	ring.rotation_degrees = Vector3(72.0, 0.0, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = false
	add_child(ring)
	_shield_ring_mesh = ring


func get_hack_prompt_text() -> String:
	if boss_variant == "lazarus_prime" and is_alive() and _phase2_active and _vex_shield_hackable != null and is_exo_shield_active():
		return _vex_shield_hackable.get_prompt()
	return super.get_hack_prompt_text()


func try_hack(actor: Node3D) -> bool:
	if boss_variant == "lazarus_prime" and is_alive() and _phase2_active and _vex_shield_hackable != null and is_exo_shield_active():
		return _vex_shield_hackable.try_hack(actor)
	return super.try_hack(actor)


func _on_vex_shield_hacked(_by: Node3D) -> void:
	_vex_shield_hack_disrupt_timer = 6.5
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("spawn_impact_sparks"):
		cfx.call("spawn_impact_sparks", global_position + Vector3(0.0, 1.35, 0.14), Vector3(0.0, 0.45, 0.0), Color("#58f4ff"), 24, 1.35)
	trigger_stagger_window(1.8, "EXO-SHIELD HACKED!", true)
	GameState.push_notification("ORLOV HARD-LIGHT EXO-SHIELD DISRUPTED FOR 6.5s!")


func is_exo_shield_active() -> bool:
	if boss_variant != "lazarus_prime" or not _phase2_active:
		return false
	if _vex_shield_hack_disrupt_timer > 0.0:
		return false
	return get_active_shield_drone_count() > 0


func _update_lazarus_shield_state(delta: float) -> void:
	if _vex_shield_hack_disrupt_timer > 0.0:
		_vex_shield_hack_disrupt_timer = maxf(0.0, _vex_shield_hack_disrupt_timer - delta)
	var shield_up := is_exo_shield_active()
	if health != null:
		health.damage_multiplier = 0.42 if shield_up else 1.0
	if _shield_ring_mesh != null and is_instance_valid(_shield_ring_mesh):
		_shield_ring_mesh.visible = shield_up
		if _shield_ring_mesh.visible:
			_shield_ring_mesh.rotation.y += delta * 2.8


func _enter_lazarus_phase2() -> void:
	if _phase2_active:
		return
	_phase2_active = true
	move_speed = 4.25

	if health != null:
		health.trigger_subtle_flash(minf(0.40, MAX_BOSS_HIT_FLASH), 0.08)
	if _sprite_mat != null:
		_sprite_mat.set_shader_parameter("rim_color", Color("#ff2846"))
	_set_hit_flash_amount(minf(0.40, MAX_BOSS_HIT_FLASH), MAX_BOSS_HIT_FLASH)
	_spawn_heavy_slam_fx(global_position, 5.4, Color("#ff2846"))
	var am_p2 := get_node_or_null("/root/AudioManager")
	if am_p2 != null and am_p2.has_method("play_sfx"):
		am_p2.call("play_sfx", "enemy_stagger", -1.0, 0.03)

	# Summon 2 hackable Aegis Sentry Orb Shield Drones flanking Director Vex inside expanded Reactor Arena [324..372]
	_shield_drones.clear()
	var d_min_x := arena_clamp_min_x + 4.0 if _has_arena_containment else 324.0
	var d_max_x := arena_clamp_max_x - 4.0 if _has_arena_containment else 372.0
	for idx in range(2):
		var offset_x := -5.2 if idx == 0 else 5.2
		var sd := DRONE_SCRIPT.new() as EnemyDrone
		sd.name = "VexShieldDrone_%d" % (idx + 1)
		sd.enemy_archetype = "spire_sentry_drone"
		sd.enemy_title = "AEGIS SHIELD ORB"
		get_parent().add_child(sd)
		sd.global_position = Vector3(clampf(global_position.x + offset_x, d_min_x, d_max_x), 2.45, -0.25)
		if sd.has_method("set_patrol_bounds"):
			sd.call("set_patrol_bounds", d_min_x - 2.0, d_max_x + 2.0, -1.5, 0.8)
		if sd.hackable != null:
			sd.hackable.action_label = "HACK AEGIS SHIELD ORB"
		sd.add_to_group("vex_shield_drones")
		_shield_drones.append(sd)

	phase2_triggered.emit()
	GameState.spawn_floating_text(global_position + Vector3(0, 3.2, 0), "PHASE 2 // LAZARUS OVERDRIVE!", Color("#ff3b52"))
	GameState.push_notification("DIRECTOR ORLOV ENTERED LAZARUS OVERDRIVE — HACK [Q] SHIELD ORBS / EXO-SHIELD & DODGE LASER PYLONS!")
	GameState.push_radio_comms_once(
		"act3_orlov_phase2",
		"director_vex",
		"DIRECTOR ORLOV // LAZARUS PRIME",
		"Enough! Full reactor overdrive — shield orbs online, purge this chamber!",
		4.2
	)


func _trigger_boss_entry_radio_comms() -> void:
	if GameState.is_modal_open("main_menu"):
		return
	match boss_variant:
		"cyber_enforcer":
			GameState.push_radio_comms_once(
				"act1_tmart_boss_entry",
				"director_vex",
				"DIRECTOR ORLOV // PRIORITY FEED",
				"Containment breach in T-Mart Atrium. Chrome Warden — drop the runner before they touch that keycard.",
				4.4
			)
		"exo_commander":
			GameState.push_radio_comms_once(
				"act2_varken_arena_entry",
				"director_vex",
				"DIRECTOR ORLOV // PRIORITY FEED",
				"Varken — Spire Lift A3 does not open. Bury that runner in the harbor.",
				4.2
			)
		"lazarus_prime":
			GameState.push_radio_comms_once(
				"act3_orlov_arena_entry",
				"director_vex",
				"DIRECTOR ORLOV // LAZARUS PRIME",
				"You climbed a hundred floors to bleed on my reactor deck. Step into the core and let's end this.",
				4.4
			)


func _spawn_dual_laser_pylon_telegraphs(target_xs: Array[float]) -> void:
	_clear_orbital_telegraph()
	if DisplayServer.get_name() == "headless" or get_tree() == null or get_tree().current_scene == null:
		return
	for idx in range(target_xs.size()):
		var tx: float = target_xs[idx]
		var root := Node3D.new()
		root.name = "ReactorLaserPylonWarn_%d" % idx
		root.position = Vector3(tx, global_position.y, -0.25)
		get_tree().current_scene.add_child(root)

		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.0, 0.22, 0.30, 0.44)
		mat.emission_enabled = true
		mat.emission = Color("#ff2842")
		mat.emission_energy_multiplier = 1.55

		# Clear glowing floor warning strip spanning depth lane
		var strip_mi := MeshInstance3D.new()
		var sbox := BoxMesh.new()
		sbox.size = Vector3(2.4, 0.04, 3.6)
		strip_mi.mesh = sbox
		strip_mi.material_override = mat
		strip_mi.position = Vector3(0.0, 0.04, 0.0)
		strip_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(strip_mi)

		# Vertical targeting guide beam
		var col_mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.22
		cm.bottom_radius = 0.46
		cm.height = 11.5
		cm.radial_segments = 14
		col_mi.mesh = cm
		col_mi.material_override = mat
		col_mi.position = Vector3(0.0, 5.75, 0.0)
		col_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(col_mi)

		var ring_mi := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 1.65
		tm.outer_radius = 1.98
		tm.rings = 24
		tm.ring_segments = 6
		ring_mi.mesh = tm
		ring_mi.material_override = mat
		ring_mi.position = Vector3(0.0, 0.09, 0.0)
		ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ring_mi)

		_orbital_warn_nodes.append(root)


func _clear_orbital_telegraph() -> void:
	for wn in _orbital_warn_nodes:
		if wn != null and is_instance_valid(wn):
			wn.queue_free()
	_orbital_warn_nodes.clear()


func _spawn_orbital_beam_impact(strike_pos: Vector3) -> void:
	_spawn_heavy_slam_fx(strike_pos, 4.4, Color("#ff2842"))
	if DisplayServer.get_name() == "headless" or get_tree() == null or get_tree().current_scene == null:
		return
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.85
	cm.bottom_radius = 1.15
	cm.height = 12.5
	cm.radial_segments = 16
	beam.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.34, 0.40, 0.78)
	mat.emission_enabled = true
	mat.emission = Color("#ff2e48")
	mat.emission_energy_multiplier = 1.9
	beam.material_override = mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_tree().current_scene.add_child(beam)
	beam.global_position = strike_pos + Vector3(0.0, 6.25, 0.0)
	var tw := beam.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tw.finished.connect(beam.queue_free)
