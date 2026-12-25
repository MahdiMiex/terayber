class_name CombatComponent
extends Node

## Arkham-inspired tactical combat component:
## 3-hit melee combo, Yellow-attack parry counter, Red-attack dodge i-frames,
## charged Sidearm / point-blank finisher, 0.04s hit-stop, and floating damage numbers.

signal action_triggered(action_name: String)
signal combat_callout(text: String, world_pos: Vector3, color: Color)

const COMBO_DAMAGES: Array[float] = [18.0, 22.0, 32.0]
const COMBO_RESET_TIME: float = 0.70
const ATTACK_COOLDOWN: float = 0.28
const MELEE_RANGE_X: float = 2.35
const MELEE_RANGE_Y: float = 1.65
const MELEE_RANGE_Z: float = 1.55
const MAGNETIC_LUNGE_RANGE: float = 4.50
const STEP_IN_LUNGE_RANGE: float = 2.60
const STEP_IN_LUNGE_DIST: float = 0.70
const LUNGE_STOP_DISTANCE: float = 1.18

const PARRY_WINDOW: float = 0.34
const PARRY_COOLDOWN: float = 0.42
const PARRY_COUNTER_RANGE: float = 4.50
const PARRY_COUNTER_DAMAGE: float = 28.0
const PARRY_STUN_DURATION: float = 2.30

const DODGE_DURATION: float = 0.36
const DODGE_IFRAMES: float = 0.28
const DODGE_COOLDOWN: float = 0.45

const HIT_STOP_NORMAL: float = 0.045
const HIT_STOP_HEAVY: float = 0.075

const SIDEARM_RANGE: float = 18.0
const SIDEARM_POINT_BLANK_RANGE: float = 2.65
const SIDEARM_DAMAGE: float = 55.0
const SIDEARM_FINISHER_DAMAGE: float = 90.0

var player: CharacterBody3D
var health_component: HealthComponent
var camera_rig: Node3D

var combo_step: int = 0
var _last_attack_step: int = 0
var _combo_reset_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _attack_anim_timer: float = 0.0
var _attack_anim_duration: float = 0.26

var _parry_active_timer: float = 0.0
var _parry_cooldown_timer: float = 0.0

var _dodge_timer: float = 0.0
var _dodge_iframes_timer: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _dodge_dir: int = 1
var _dodge_dir_3d: Vector3 = Vector3.RIGHT

var _lunge_timer: float = 0.0
var _lunge_target: Node3D = null
var _lunge_dir: int = 1
var _pending_melee_active: bool = false
var _pending_melee_step: int = 0
var _pending_melee_dmg: float = 0.0
var _pending_melee_kb_mult: float = 1.0
var _pending_parry_target: Node3D = null
var _last_cancel_kind: String = ""

var _shoot_anim_timer: float = 0.0
var _hit_stop_active: bool = false
var _hit_stop_token: int = 0
var _hit_stop_end_usec: int = 0
var _active_muzzle_vfx: Array[Dictionary] = []
var _last_wall_usec: int = 0

var _spark_mesh: QuadMesh
var _spark_mat: StandardMaterial3D


func _ready() -> void:
	_spark_mesh = QuadMesh.new()
	_spark_mesh.size = Vector2(0.06, 0.16)
	_spark_mat = VfxFactory.get_soft_spark_material()
	_last_wall_usec = Time.get_ticks_usec()


func _exit_tree() -> void:
	if _hit_stop_active:
		_end_hit_stop()
	for fx in _active_muzzle_vfx:
		var node := fx.get("node") as Node
		if node != null and is_instance_valid(node):
			node.queue_free()
	_active_muzzle_vfx.clear()


func _process(delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	var unscaled_dt := clampf(float(now_usec - _last_wall_usec) / 1000000.0, 0.0, 0.05) if _last_wall_usec > 0 else delta
	_last_wall_usec = now_usec

	if _hit_stop_active and now_usec >= _hit_stop_end_usec:
		_end_hit_stop()

	_update_muzzle_vfx(unscaled_dt)

	if _combo_reset_timer > 0.0:
		_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
		if _combo_reset_timer <= 0.0:
			combo_step = 0

	_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
	_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)
	_parry_active_timer = maxf(0.0, _parry_active_timer - delta)
	_parry_cooldown_timer = maxf(0.0, _parry_cooldown_timer - delta)
	_dodge_timer = maxf(0.0, _dodge_timer - delta)
	_dodge_iframes_timer = maxf(0.0, _dodge_iframes_timer - delta)
	_dodge_cooldown_timer = maxf(0.0, _dodge_cooldown_timer - delta)
	_shoot_anim_timer = maxf(0.0, _shoot_anim_timer - delta)


func is_dodging() -> bool:
	return _dodge_timer > 0.0


func is_dodge_invulnerable() -> bool:
	return _dodge_iframes_timer > 0.0


func get_dodge_progress() -> float:
	if _dodge_timer <= 0.0:
		return 1.0
	return clampf(1.0 - (_dodge_timer / DODGE_DURATION), 0.0, 1.0)


func is_lunging() -> bool:
	return _lunge_timer > 0.0


func is_parrying() -> bool:
	return _parry_active_timer > 0.0


func is_attacking() -> bool:
	return _attack_anim_timer > 0.0


func get_attack_progress() -> float:
	if _attack_anim_timer <= 0.0:
		return 1.0
	return clampf(1.0 - (_attack_anim_timer / maxf(0.05, _attack_anim_duration)), 0.0, 1.0)


func get_last_attack_step() -> int:
	return _last_attack_step


func is_shooting() -> bool:
	return _shoot_anim_timer > 0.0


func get_dodge_dir() -> int:
	return _dodge_dir


func get_dodge_dir_3d() -> Vector3:
	return _dodge_dir_3d


func _get_player_forward_3d(fallback_dir: int) -> Vector3:
	if player != null and player.has_method("get_facing_vector_3d"):
		var v: Vector3 = player.call("get_facing_vector_3d")
		v.y = 0.0
		if v.length_squared() > 0.001:
			return v.normalized()
	return Vector3(float(1 if fallback_dir >= 0 else -1), 0.0, 0.0)


func _find_magnetic_target(facing_dir: int, max_range: float, require_parry_window: bool) -> Node3D:
	if player == null or get_tree() == null:
		return null
	var fwd := _get_player_forward_3d(facing_dir)
	var best: Node3D = null
	var best_dist := INF
	for enemy_node in get_tree().get_nodes_in_group("enemies"):
		var enemy := enemy_node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_alive") and not bool(enemy.call("is_alive")):
			continue
		if require_parry_window:
			if not (enemy.has_method("is_in_parry_window") and bool(enemy.call("is_in_parry_window"))):
				continue

		var delta_pos := enemy.global_position - player.global_position
		if absf(delta_pos.y) > MELEE_RANGE_Y + 0.35:
			continue
		var horiz := Vector3(delta_pos.x, 0.0, delta_pos.z)
		var d_h := horiz.length()
		if d_h > max_range:
			continue
		if not require_parry_window and d_h > 0.65 and horiz.normalized().dot(fwd) < -0.15:
			continue
		if d_h < best_dist:
			best_dist = d_h
			best = enemy
	return best


func tick_lunge(delta: float) -> void:
	if _lunge_timer <= 0.0 or player == null:
		return
	_lunge_timer = maxf(0.0, _lunge_timer - delta)

	var target := _lunge_target
	if target == null or not is_instance_valid(target) or (target.has_method("is_alive") and not bool(target.call("is_alive"))):
		_finish_pending_lunge()
		return

	var to_t := target.global_position - player.global_position
	var horiz := Vector3(to_t.x, 0.0, to_t.z)
	var dist_h := horiz.length()
	var dir_3d := horiz.normalized() if dist_h > 0.01 else _get_player_forward_3d(_lunge_dir)
	var dir := 1 if dir_3d.x >= 0.0 else -1
	_lunge_dir = dir
	if player.has_method("face_direction_3d"):
		player.call("face_direction_3d", dir_3d, true)
	elif player.has_method("set_facing_dir"):
		player.call("set_facing_dir", dir)

	var gap := maxf(0.0, dist_h - LUNGE_STOP_DISTANCE)
	var spd := clampf(gap / maxf(delta, 0.014), 14.0, 36.0) if gap > 0.08 else 0.0
	player.velocity.x = dir_3d.x * spd
	player.velocity.z = dir_3d.z * spd

	var stop_thresh := 1.48 if _pending_parry_target != null else (MELEE_RANGE_X * 0.88)
	if dist_h <= stop_thresh or _lunge_timer <= 0.0:
		_finish_pending_lunge()


func _finish_pending_lunge() -> void:
	_lunge_timer = 0.0
	var target := _lunge_target
	_lunge_target = null
	if player != null:
		player.velocity.x = float(_lunge_dir) * 2.2
		player.velocity.z = 0.0
	if _pending_parry_target != null:
		var p_target := _pending_parry_target
		_pending_parry_target = null
		if p_target != null and is_instance_valid(p_target) and p_target.has_method("is_alive") and bool(p_target.call("is_alive")):
			_execute_parry_counter(p_target, _lunge_dir)
		return
	if _pending_melee_active:
		_pending_melee_active = false
		_resolve_melee_hits(_lunge_dir, _pending_melee_step, _pending_melee_dmg, _pending_melee_kb_mult, target)


func try_attack(facing_dir: int) -> bool:
	if _attack_cooldown_timer > 0.0 or _dodge_timer > 0.0 or player == null:
		return false

	_attack_cooldown_timer = ATTACK_COOLDOWN
	var current_step := combo_step
	_last_attack_step = current_step
	_attack_anim_duration = 0.30 if current_step == 2 else 0.26
	_attack_anim_timer = _attack_anim_duration
	_combo_reset_timer = COMBO_RESET_TIME

	var dmg := COMBO_DAMAGES[combo_step] + float(GameState.melee_upgrade_level) * 6.0
	if GameState.weapon_mk2_unlocked:
		dmg += 10.0
	if GameState.sora_weapon_upgraded:
		dmg += 5.0
	var kb_mult := 1.0 + float(GameState.melee_upgrade_level) * 0.18
	combo_step = (combo_step + 1) % COMBO_DAMAGES.size()
	_play_combat_sfx("melee_swing", -3.0, 0.07, 1.0 + float(current_step) * 0.05)

	var fwd_3d := _get_player_forward_3d(facing_dir)
	var target := _find_magnetic_target(facing_dir, MAGNETIC_LUNGE_RANGE, false)
	if target != null:
		var to_t := target.global_position - player.global_position
		var horiz := Vector3(to_t.x, 0.0, to_t.z)
		var gap_h := horiz.length()
		var dir_3d := horiz.normalized() if gap_h > 0.01 else fwd_3d
		var lunge_dir := 1 if dir_3d.x >= 0.0 else -1
		if player.has_method("face_direction_3d"):
			player.call("face_direction_3d", dir_3d, true)
		elif player.has_method("set_facing_dir"):
			player.call("set_facing_dir", lunge_dir)
		if gap_h > 1.45 and _has_safe_ground_ahead_3d(dir_3d, minf(gap_h - 0.85, 1.65)):
			_lunge_target = target
			_lunge_dir = lunge_dir
			_lunge_timer = clampf(gap_h / 36.0, 0.045, 0.11)
			_pending_melee_active = true
			_pending_melee_step = current_step
			_pending_melee_dmg = dmg
			_pending_melee_kb_mult = kb_mult
			_pending_parry_target = null
			player.velocity.x = dir_3d.x * 24.0
			player.velocity.z = dir_3d.z * 24.0
			action_triggered.emit("attack")
			return true
		facing_dir = lunge_dir
		fwd_3d = dir_3d
		if gap_h <= STEP_IN_LUNGE_RANGE and gap_h > 0.72 and _has_safe_ground_ahead_3d(dir_3d, STEP_IN_LUNGE_DIST):
			var step_d := minf(STEP_IN_LUNGE_DIST, maxf(0.0, gap_h - 0.82))
			var step_spd := clampf(step_d * 11.5, 4.4, 8.2)
			player.velocity.x = dir_3d.x * step_spd
			player.velocity.z = dir_3d.z * step_spd
		else:
			var push_spd := 3.8 if current_step < 2 else 5.4
			player.velocity.x = dir_3d.x * push_spd
			player.velocity.z = dir_3d.z * push_spd
	else:
		var push_spd := 3.8 if current_step < 2 else 5.4
		player.velocity.x = fwd_3d.x * push_spd
		player.velocity.z = fwd_3d.z * push_spd

	_resolve_melee_hits(facing_dir, current_step, dmg, kb_mult, target)
	action_triggered.emit("attack")
	return true


func _has_safe_ground_ahead_3d(dir_3d: Vector3, dist: float) -> bool:
	if player == null or player.get_world_3d() == null:
		return true
	if not player.is_on_floor():
		return true
	var space := player.get_world_3d().direct_space_state
	if space == null:
		return true
	var flat := Vector3(dir_3d.x, 0.0, dir_3d.z)
	if flat.length_squared() < 0.001:
		return true
	flat = flat.normalized()
	var probe_start := player.global_position + flat * dist + Vector3(0.0, 0.35, 0.0)
	var probe_end := probe_start + Vector3(0.0, -1.65, 0.0)
	var query := PhysicsRayQueryParameters3D.create(probe_start, probe_end, 1 | 16)
	var hit := space.intersect_ray(query)
	return not hit.is_empty()


func _has_safe_ground_ahead(dir: int, dist: float) -> bool:
	if player == null or player.get_world_3d() == null:
		return true
	if not player.is_on_floor():
		return true
	var space := player.get_world_3d().direct_space_state
	if space == null:
		return true
	var probe_start := player.global_position + Vector3(float(dir) * dist, 0.35, 0.0)
	var probe_end := probe_start + Vector3(0.0, -1.65, 0.0)
	var query := PhysicsRayQueryParameters3D.create(probe_start, probe_end, 1 | 16)
	var hit := space.intersect_ray(query)
	return not hit.is_empty()


func cancel_melee_for_defense(cancel_kind: String) -> bool:
	var was_melee := (_attack_anim_timer > 0.0 or _lunge_timer > 0.0 or _pending_melee_active or _attack_cooldown_timer > 0.0)
	_attack_anim_timer = 0.0
	_attack_cooldown_timer = 0.0
	_lunge_timer = 0.0
	_lunge_target = null
	_pending_melee_active = false
	_pending_parry_target = null
	if was_melee:
		_last_cancel_kind = cancel_kind
	return was_melee


func get_last_cancel_kind() -> String:
	return _last_cancel_kind


func _resolve_melee_hits(facing_dir: int, current_step: int, dmg: float, kb_mult: float, locked_target: Node3D = null) -> void:
	if player == null or get_tree() == null:
		return
	var fwd_3d := _get_player_forward_3d(facing_dir)
	var hit_any := false
	var heavy_hit := (current_step == 2)
	for enemy_node in get_tree().get_nodes_in_group("enemies"):
		var enemy := enemy_node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_alive") and not bool(enemy.call("is_alive")):
			continue

		var delta_pos := enemy.global_position - player.global_position
		if absf(delta_pos.y) > MELEE_RANGE_Y:
			continue
		var horiz := Vector3(delta_pos.x, 0.0, delta_pos.z)
		var dist_h := horiz.length()
		var reach := MELEE_RANGE_X + (0.45 if enemy == locked_target else 0.0)
		if dist_h > reach:
			continue
		if enemy != locked_target and dist_h > 0.55 and horiz.normalized().dot(fwd_3d) < -0.10:
			continue

		if enemy.has_method("receive_player_hit"):
			var kb_dir := horiz.normalized() if dist_h > 0.05 else fwd_3d
			var kb_mag := (4.8 if current_step == 2 else 2.8) * kb_mult
			enemy.call("receive_player_hit", dmg, player.global_position, Vector3(kb_dir.x * kb_mag, 1.5, kb_dir.z * kb_mag))
			hit_any = true
			GameState.add_sidearm_energy(20.0)
			var is_stunned := int(enemy.get("state")) == EnemyBase.AIState.STUNNED
			var is_crit: bool = current_step == 2 or is_stunned
			if is_stunned:
				heavy_hit = true
			var col := Color("#ffbe4f") if is_crit else Color.WHITE
			GameState.spawn_floating_text(enemy.global_position + Vector3(0, 1.85, 0), "-%d" % int(round(dmg)), col)
			var spark_tint := Color("#ffd25a") if is_crit else Color("#8cf4ff")
			_spawn_impact_sparks(enemy.global_position + Vector3(0.0, 1.05, 0.12), spark_tint, facing_dir, 14 if is_crit else 10)

	if hit_any:
		_play_combat_sfx("melee_hit_heavy" if heavy_hit else "melee_hit", -1.5 if heavy_hit else -2.5, 0.06)
		_trigger_hit_stop(HIT_STOP_HEAVY if heavy_hit else HIT_STOP_NORMAL, heavy_hit)
		_trigger_shake(0.24 if heavy_hit else 0.16, Vector2(float(facing_dir), 0.18))


func try_parry(facing_dir: int) -> bool:
	if _parry_cooldown_timer > 0.0 or _dodge_timer > 0.0 or player == null:
		return false

	# Replaced-style Parry-Cancel: immediately cancel light melee swing/lunge/recovery into Counter-Parry
	cancel_melee_for_defense("parry_cancel")

	if GameState.active_tutorial_kind == "parry":
		GameState.complete_combat_tutorial("parry")

	var parry_win := PARRY_WINDOW * (1.35 if GameState.mara_parry_installed else 1.0)
	_parry_active_timer = parry_win
	_parry_cooldown_timer = PARRY_COOLDOWN
	action_triggered.emit("parry")

	var enemy := _find_magnetic_target(facing_dir, PARRY_COUNTER_RANGE, true)
	if enemy != null:
		var dir_to := 1 if enemy.global_position.x >= player.global_position.x else -1
		if player.has_method("set_facing_dir"):
			player.call("set_facing_dir", dir_to)
		var gap_x := absf(enemy.global_position.x - player.global_position.x)
		if gap_x > 1.55:
			if enemy.has_method("hold_for_parry_lunge"):
				enemy.call("hold_for_parry_lunge", 0.14)
			_lunge_target = enemy
			_lunge_dir = dir_to
			_lunge_timer = clampf(gap_x / 42.0, 0.035, 0.085)
			_pending_melee_active = false
			_pending_parry_target = enemy
			player.velocity.x = float(dir_to) * 32.0
			return true
		_execute_parry_counter(enemy, dir_to)
		return true
	return true


func _execute_parry_counter(enemy: Node3D, facing_dir: int) -> void:
	_parry_active_timer = 0.0
	var counter_dmg := PARRY_COUNTER_DAMAGE + float(GameState.melee_upgrade_level) * 6.0 + (10.0 if GameState.weapon_mk2_unlocked else 0.0) + (5.0 if GameState.sora_weapon_upgraded else 0.0)
	var enemy_pos := enemy.global_position
	if enemy.has_method("apply_parry_counter"):
		enemy.call("apply_parry_counter", counter_dmg, PARRY_STUN_DURATION, player.global_position)
	GameState.add_sidearm_energy(40.0)
	_play_combat_sfx("parry_clang", 0.0, 0.04)
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("trigger_parry_impact"):
		cfx.call("trigger_parry_impact", enemy_pos, facing_dir, player.global_position)
	else:
		_trigger_hit_stop(HIT_STOP_HEAVY, true)
		_trigger_shake(0.38, Vector2(float(facing_dir), 0.25))
		_spawn_impact_sparks(enemy_pos + Vector3(0.0, 1.15, 0.15), Color("#ffd25a"), facing_dir, 18)
	GameState.spawn_floating_text(enemy_pos + Vector3(0, 2.0, 0), "COUNTER -%d" % int(round(counter_dmg)), Color("#ffe24a"))
	combat_callout.emit("PARRY COUNTER!", enemy_pos + Vector3(0, 2.3, 0), Color("#ffe24a"))


func try_dodge(move_dir: int, move_dir_3d: Vector3 = Vector3.ZERO) -> bool:
	if _dodge_cooldown_timer > 0.0 or player == null:
		return false
	if GameState.active_tutorial_kind == "dodge":
		GameState.complete_combat_tutorial("dodge")

	# Replaced-style Dodge-Cancel: immediately cancel melee swing/lunge/recovery into Dive-Dodge
	cancel_melee_for_defense("dodge_cancel")
	var flat := Vector3(move_dir_3d.x, 0.0, move_dir_3d.z)
	if flat.length_squared() > 0.01:
		_dodge_dir_3d = flat.normalized()
	else:
		_dodge_dir_3d = _get_player_forward_3d(move_dir)
	_dodge_dir = (1 if _dodge_dir_3d.x >= 0.0 else -1) if absf(_dodge_dir_3d.x) > 0.05 else (move_dir if move_dir != 0 else 1)
	_dodge_timer = DODGE_DURATION
	_dodge_iframes_timer = DODGE_IFRAMES
	_dodge_cooldown_timer = DODGE_COOLDOWN * (0.75 if GameState.mara_reflex_installed else 1.0)
	_parry_active_timer = 0.0
	_play_combat_sfx("dive_dodge", -3.0, 0.06)
	action_triggered.emit("dodge")
	return true


func try_shoot(facing_dir: int) -> bool:
	if player == null or GameState.sidearm_energy < 100.0:
		if GameState.sidearm_energy < 100.0:
			GameState.push_notification("SIDEARM CHARGING (%d%%)" % int(GameState.sidearm_energy))
		return false

	var best_enemy: Node3D = null
	var best_dist := INF

	var fwd_3d := _get_player_forward_3d(facing_dir)
	for enemy_node in get_tree().get_nodes_in_group("enemies"):
		var enemy := enemy_node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_alive") and not enemy.call("is_alive"):
			continue
		var delta_pos := enemy.global_position - player.global_position
		var horiz := Vector3(delta_pos.x, 0.0, delta_pos.z)
		var d_h := horiz.length()
		if d_h > SIDEARM_RANGE or absf(delta_pos.y) > 2.6:
			continue
		if d_h > 0.35 and horiz.normalized().dot(fwd_3d) < 0.35:
			continue
		if d_h < best_dist:
			best_dist = d_h
			best_enemy = enemy

	if not GameState.consume_sidearm_charge():
		return false

	_shoot_anim_timer = 0.24
	_play_combat_sfx("gun_fire", -1.2, 0.05)
	action_triggered.emit("shoot")

	var muzzle := player.global_position + fwd_3d * 0.58 + Vector3(0.0, 1.28, 0.0)
	var end_pos := muzzle + fwd_3d * SIDEARM_RANGE

	if best_enemy != null:
		end_pos = best_enemy.global_position + Vector3(0.0, 1.02, 0.08)
		var is_finisher := best_dist <= SIDEARM_POINT_BLANK_RANGE
		var dmg := (SIDEARM_FINISHER_DAMAGE if is_finisher else SIDEARM_DAMAGE) + float(GameState.sidearm_upgrade_level) * 12.0
		if GameState.weapon_mk2_unlocked:
			dmg += 15.0
		if GameState.sora_weapon_upgraded:
			dmg += 15.0
		if best_enemy.has_method("receive_player_hit"):
			best_enemy.call("receive_player_hit", dmg, player.global_position, Vector3(float(facing_dir) * 7.5, 2.1, 0.0))
		var glow_col := GameState.get_active_glow_color(false)
		_spawn_impact_sparks(end_pos, Color("#ffae52"), facing_dir, 16)
		_trigger_hit_stop(HIT_STOP_HEAVY if is_finisher else HIT_STOP_NORMAL, is_finisher)
		_trigger_shake(0.26 if is_finisher else 0.12, Vector2(-float(facing_dir), 0.15))
		GameState.spawn_floating_text(end_pos + Vector3(0, 0.9, 0), ("FINISHER -%d" if is_finisher else "-%d") % int(round(dmg)), Color("#ffcf7a"))
		if is_finisher:
			combat_callout.emit("POINT-BLANK FINISHER!", best_enemy.global_position + Vector3(0, 2.3, 0), glow_col)
		else:
			combat_callout.emit("CHARGED SHOT!", best_enemy.global_position + Vector3(0, 2.3, 0), Color("#ffcf7a"))
	else:
		_trigger_shake(0.12, Vector2(-float(facing_dir), 0.10))

	_spawn_muzzle_fx(muzzle, end_pos, facing_dir)
	return true


func receive_enemy_attack(attacker: Node3D, damage: float, is_unblockable: bool) -> String:
	if GameState.is_ui_open() or GameState.player_invulnerable:
		return "IGNORED"
	if _dodge_iframes_timer > 0.0:
		if is_unblockable:
			GameState.add_sidearm_energy(35.0)
			GameState.spawn_floating_text(player.global_position + Vector3(0, 2.0, 0), "DODGE +35%", Color("#4ecdc4"))
			combat_callout.emit("DODGE +35% CHARGE", player.global_position + Vector3(0, 2.2, 0), Color("#4ecdc4"))
			if attacker != null and is_instance_valid(attacker) and attacker.has_method("on_heavy_attack_dodged"):
				attacker.call("on_heavy_attack_dodged")
		else:
			combat_callout.emit("EVADED", player.global_position + Vector3(0, 2.2, 0), Color("#9fd8e8"))
		return "EVADED"
	if GameState.is_player_invulnerable():
		return "IGNORED"

	if not is_unblockable and _parry_active_timer > 0.0:
		var facing := 1 if (attacker.global_position.x >= player.global_position.x) else -1
		_execute_parry_counter(attacker, facing)
		return "PARRIED"

	if GameState.god_mode:
		if health_component != null:
			health_component.trigger_subtle_flash(0.24, 0.07)
		return "IGNORED"

	if health_component != null:
		if health_component.take_damage(damage, attacker):
			var hit_dir := 1.0 if (attacker == null or player.global_position.x >= attacker.global_position.x) else -1.0
			_trigger_shake(0.34, Vector2(hit_dir, 0.20))
			_spawn_impact_sparks(player.global_position + Vector3(0, 1.0, 0.1), Color("#ff4256"), int(hit_dir), 14)
			GameState.spawn_floating_text(player.global_position + Vector3(0, 1.9, 0), "-%d" % int(round(damage)), Color("#ff4d5e"))
			return "HIT"
	return "IGNORED"


func trigger_boss_stagger_feedback(world_pos: Vector3) -> void:
	_play_combat_sfx("enemy_stagger", -1.5, 0.05)
	_trigger_hit_stop(HIT_STOP_HEAVY, true)
	_trigger_shake(0.28, Vector2(0.0, -0.35))
	_spawn_impact_sparks(world_pos + Vector3(0.0, 1.1, 0.15), Color("#ffd25a"), 1, 16)


func _play_combat_sfx(sfx_id: String, volume_db: float = 0.0, pitch_jitter: float = 0.06, base_pitch: float = 1.0) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", sfx_id, volume_db, pitch_jitter, base_pitch)


func _trigger_hit_stop(duration: float, heavy: bool = false) -> void:
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("trigger_melee_hitstop"):
		cfx.call("trigger_melee_hitstop", heavy)
		return
	if get_tree() == null or duration <= 0.0:
		return
	var dur := clampf(duration, 0.015, 0.12)
	var now_usec := Time.get_ticks_usec()
	var target_end := now_usec + int(round(dur * 1000000.0))
	_hit_stop_end_usec = maxi(_hit_stop_end_usec, target_end)
	_hit_stop_token += 1
	var my_token := _hit_stop_token
	_hit_stop_active = true
	Engine.time_scale = 0.08
	get_tree().create_timer(dur, true, false, true).timeout.connect(func() -> void:
		if _hit_stop_token == my_token:
			_end_hit_stop()
	)


func _end_hit_stop() -> void:
	# Only restore 1.0 if a slow-mo combat tutorial isn't currently active
	_hit_stop_active = false
	_hit_stop_end_usec = 0
	if GameState.active_tutorial_kind.is_empty():
		Engine.time_scale = 1.0
	else:
		Engine.time_scale = 0.2


func _trigger_shake(strength: float, dir: Vector2 = Vector2.ZERO) -> void:
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("request_shake"):
		cfx.call("request_shake", strength, dir)
		return
	if camera_rig != null and camera_rig.has_method("add_shake"):
		camera_rig.call("add_shake", strength, dir)


func _get_vfx_host() -> Node:
	if get_tree() == null:
		return null
	if get_tree().current_scene != null:
		return get_tree().current_scene
	if player != null and player.get_parent() != null:
		return player.get_parent()
	return get_tree().root


func _spawn_impact_sparks(world_pos: Vector3, tint: Color, dir_x: int = 1, amount_ct: int = 12) -> void:
	var scene_root := _get_vfx_host()
	if scene_root == null:
		return
	var hit_vec := Vector3(float(dir_x), 0.32, 0.0)
	CombatImpactVFX.spawn_impact_sparks(scene_root, world_pos, hit_vec, tint, amount_ct, 1.0)


func _update_muzzle_vfx(unscaled_dt: float) -> void:
	if _active_muzzle_vfx.is_empty():
		return
	var i := _active_muzzle_vfx.size() - 1
	while i >= 0:
		var fx: Dictionary = _active_muzzle_vfx[i]
		var node := fx.get("node") as Node
		fx["age"] = float(fx["age"]) + unscaled_dt
		var age := float(fx["age"])
		var life := float(fx["life"])
		if node == null or not is_instance_valid(node) or age >= life:
			if node != null and is_instance_valid(node):
				node.queue_free()
			_active_muzzle_vfx.remove_at(i)
			i -= 1
			continue

		var t := clampf(age / life, 0.0, 1.0)
		var kind := str(fx.get("kind", ""))
		if kind == "light" and node is OmniLight3D:
			var l := node as OmniLight3D
			l.light_energy = lerpf(float(fx["start_energy"]), 0.0, t * t)
		elif kind == "burst" and node is MeshInstance3D:
			var b := node as MeshInstance3D
			b.scale = Vector3(1.0 + 0.45 * t, maxf(0.35, 1.0 - 0.60 * t), 1.0)
			var mat := b.material_override as StandardMaterial3D
			if mat != null:
				mat.albedo_color.a = 1.0 - t
		elif kind == "streak" and node is MeshInstance3D:
			var s := node as MeshInstance3D
			var fade_t := clampf((age - 0.03) / maxf(0.01, life - 0.03), 0.0, 1.0)
			s.scale.y = lerpf(1.0, 0.14, fade_t)
			var mat := s.material_override as StandardMaterial3D
			if mat != null:
				mat.albedo_color.a = float(fx["start_alpha"]) * (1.0 - fade_t)
		i -= 1


func _spawn_muzzle_fx(start_pos: Vector3, end_pos: Vector3, facing_dir: int = 1) -> void:
	var scene_root := _get_vfx_host()
	if DisplayServer.get_name() == "headless" or scene_root == null:
		return

	# Dynamic warm orange muzzle-flash OmniLight3D (~0.06s, range 5.5m) lighting hero, walls & puddles
	var flash := OmniLight3D.new()
	flash.light_color = Color("#ff9636")
	flash.light_energy = 5.4
	flash.light_volumetric_fog_energy = 0.70
	flash.omni_range = 5.5
	flash.omni_attenuation = 1.05
	flash.shadow_enabled = false
	scene_root.add_child(flash)
	flash.global_position = start_pos + Vector3(float(facing_dir) * 0.24, 0.04, 0.30)
	_active_muzzle_vfx.append({"node": flash, "kind": "light", "age": 0.0, "life": 0.070, "start_energy": 5.4})

	# Sharp muzzle star-burst flash at gun barrel
	var burst := MeshInstance3D.new()
	var b_quad := QuadMesh.new()
	b_quad.size = Vector2(0.52, 0.28)
	burst.mesh = b_quad
	var b_mat := StandardMaterial3D.new()
	b_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	b_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	b_mat.albedo_color = Color("#ffcf7a")
	b_mat.emission_enabled = true
	b_mat.emission = Color("#ff8c32")
	b_mat.emission_energy_multiplier = 3.6
	burst.material_override = b_mat
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene_root.add_child(burst)
	burst.global_position = start_pos + Vector3(float(facing_dir) * 0.16, 0.0, 0.04)
	_active_muzzle_vfx.append({"node": burst, "kind": "burst", "age": 0.0, "life": 0.070})

	# Full-lane Replaced-style glowing tracer streak (#ffcf7a core -> #ff6a2b outer trail)
	var dist := maxf(0.5, start_pos.distance_to(end_pos))
	var mid_pos := (start_pos + end_pos) * 0.5

	var trail := MeshInstance3D.new()
	var trail_box := BoxMesh.new()
	trail_box.size = Vector3(dist, 0.12, 0.032)
	trail.mesh = trail_box
	var trail_mat := StandardMaterial3D.new()
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	trail_mat.albedo_color = Color(1.0, 0.415, 0.169, 0.94)
	trail_mat.emission_enabled = true
	trail_mat.emission = Color("#ff6a2b")
	trail_mat.emission_energy_multiplier = 3.2
	trail.material_override = trail_mat
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene_root.add_child(trail)
	trail.global_position = mid_pos
	trail.look_at(end_pos, Vector3.UP)
	trail.rotate_object_local(Vector3.UP, PI * 0.5)
	_active_muzzle_vfx.append({"node": trail, "kind": "streak", "age": 0.0, "life": 0.135, "start_alpha": 0.94})

	var core := MeshInstance3D.new()
	var core_box := BoxMesh.new()
	core_box.size = Vector3(dist, 0.046, 0.024)
	core.mesh = core_box
	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.albedo_color = Color(1.0, 0.812, 0.478, 1.0)
	core_mat.emission_enabled = true
	core_mat.emission = Color("#ffcf7a")
	core_mat.emission_energy_multiplier = 4.8
	core.material_override = core_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene_root.add_child(core)
	core.global_position = mid_pos
	core.look_at(end_pos, Vector3.UP)
	core.rotate_object_local(Vector3.UP, PI * 0.5)
	_active_muzzle_vfx.append({"node": core, "kind": "streak", "age": 0.0, "life": 0.110, "start_alpha": 1.0})

	# Brass shell casing spark ejecting opposite facing direction
	var casing := GPUParticles3D.new()
	casing.one_shot = true
	casing.amount = 3
	casing.lifetime = 0.45
	casing.explosiveness = 1.0
	casing.emitting = true
	var cproc := ParticleProcessMaterial.new()
	cproc.direction = Vector3(-float(facing_dir) * 0.8, 1.0, 0.25)
	cproc.spread = 22.0
	cproc.initial_velocity_min = 2.2
	cproc.initial_velocity_max = 3.6
	cproc.gravity = Vector3(0.0, -12.0, 0.0)
	casing.process_material = cproc
	var cmesh := BoxMesh.new()
	cmesh.size = Vector3(0.05, 0.025, 0.025)
	cmesh.material = _spark_mat
	casing.draw_pass_1 = cmesh
	scene_root.add_child(casing)
	casing.global_position = start_pos

	get_tree().create_timer(0.65, true, false, true).timeout.connect(func() -> void:
		if is_instance_valid(casing):
			casing.queue_free()
	)
