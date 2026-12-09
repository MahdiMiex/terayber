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
const MELEE_RANGE_Y: float = 1.60
const MELEE_RANGE_Z: float = 1.45

const PARRY_WINDOW: float = 0.34
const PARRY_COOLDOWN: float = 0.42
const PARRY_COUNTER_RANGE: float = 2.85
const PARRY_COUNTER_DAMAGE: float = 28.0
const PARRY_STUN_DURATION: float = 2.30

const DODGE_DURATION: float = 0.34
const DODGE_IFRAMES: float = 0.32
const DODGE_COOLDOWN: float = 0.45

const SIDEARM_RANGE: float = 14.0
const SIDEARM_POINT_BLANK_RANGE: float = 2.65
const SIDEARM_DAMAGE: float = 55.0
const SIDEARM_FINISHER_DAMAGE: float = 90.0

var player: CharacterBody3D
var health_component: HealthComponent
var camera_rig: Node3D

var combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _attack_anim_timer: float = 0.0

var _parry_active_timer: float = 0.0
var _parry_cooldown_timer: float = 0.0

var _dodge_timer: float = 0.0
var _dodge_iframes_timer: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _dodge_dir: int = 1

var _shoot_anim_timer: float = 0.0
var _hit_stop_active: bool = false

var _spark_mesh: BoxMesh
var _spark_mat: StandardMaterial3D


func _ready() -> void:
	_spark_mesh = BoxMesh.new()
	_spark_mesh.size = Vector3(0.08, 0.08, 0.08)

	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.albedo_color = Color("#ffcf6b")
	_spark_mat.emission_enabled = true
	_spark_mat.emission = Color("#ffae52")
	_spark_mat.emission_energy_multiplier = 1.8


func _process(delta: float) -> void:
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


func is_parrying() -> bool:
	return _parry_active_timer > 0.0


func is_attacking() -> bool:
	return _attack_anim_timer > 0.0


func is_shooting() -> bool:
	return _shoot_anim_timer > 0.0


func get_dodge_dir() -> int:
	return _dodge_dir


func try_attack(facing_dir: int) -> bool:
	if _attack_cooldown_timer > 0.0 or _dodge_timer > 0.0 or player == null:
		return false

	_attack_cooldown_timer = ATTACK_COOLDOWN
	_attack_anim_timer = 0.25
	_combo_reset_timer = COMBO_RESET_TIME

	var dmg := COMBO_DAMAGES[combo_step] + float(GameState.melee_upgrade_level) * 6.0
	if GameState.weapon_mk2_unlocked:
		dmg += 10.0
	if GameState.sora_weapon_upgraded:
		dmg += 5.0
	var kb_mult := 1.0 + float(GameState.melee_upgrade_level) * 0.18
	var current_step := combo_step
	combo_step = (combo_step + 1) % COMBO_DAMAGES.size()

	player.velocity.x = float(facing_dir) * (4.2 if current_step < 2 else 5.8)

	var hit_any := false
	for enemy_node in get_tree().get_nodes_in_group("enemies"):
		var enemy := enemy_node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_alive") and not enemy.call("is_alive"):
			continue

		var delta_pos := enemy.global_position - player.global_position
		if (delta_pos.x * float(facing_dir)) < -0.45:
			continue
		if absf(delta_pos.x) > MELEE_RANGE_X or absf(delta_pos.y) > MELEE_RANGE_Y or absf(delta_pos.z) > MELEE_RANGE_Z:
			continue

		if enemy.has_method("receive_player_hit"):
			enemy.call("receive_player_hit", dmg, player.global_position, Vector3(float(facing_dir) * (4.5 if current_step == 2 else 2.6) * kb_mult, 1.5, 0.0))
			hit_any = true
			GameState.add_sidearm_energy(20.0)
			var is_crit: bool = current_step == 2 or (int(enemy.get("state")) == EnemyBase.AIState.STUNNED)
			var col := Color("#e8a848") if is_crit else Color.WHITE
			GameState.spawn_floating_text(enemy.global_position + Vector3(0, 1.85, 0), "-%d" % int(round(dmg)), col)
			_spawn_impact_sparks(enemy.global_position + Vector3(0.0, 1.0, 0.1), Color("#ffae52"))

	if hit_any:
		_trigger_hit_stop(0.045 if current_step == 2 else 0.025)
		_trigger_shake(0.11 if current_step < 2 else 0.20)

	action_triggered.emit("attack")
	return true


func try_parry(facing_dir: int) -> bool:
	if _parry_cooldown_timer > 0.0 or _dodge_timer > 0.0 or player == null:
		return false

	if GameState.active_tutorial_kind == "parry":
		GameState.complete_combat_tutorial("parry")

	var parry_win := PARRY_WINDOW * (1.35 if GameState.mara_parry_installed else 1.0)
	_parry_active_timer = parry_win
	_parry_cooldown_timer = PARRY_COOLDOWN
	action_triggered.emit("parry")

	for enemy_node in get_tree().get_nodes_in_group("enemies"):
		var enemy := enemy_node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_in_parry_window") and enemy.call("is_in_parry_window"):
			var dist_xy := Vector2(enemy.global_position.x - player.global_position.x, enemy.global_position.y - player.global_position.y).length()
			var dist_z := absf(enemy.global_position.z - player.global_position.z)
			if dist_xy <= PARRY_COUNTER_RANGE and dist_z <= 1.5:
				_execute_parry_counter(enemy, facing_dir)
				return true
	return true


func _execute_parry_counter(enemy: Node3D, _facing_dir: int) -> void:
	_parry_active_timer = 0.0
	var counter_dmg := PARRY_COUNTER_DAMAGE + float(GameState.melee_upgrade_level) * 6.0 + (10.0 if GameState.weapon_mk2_unlocked else 0.0) + (5.0 if GameState.sora_weapon_upgraded else 0.0)
	if enemy.has_method("apply_parry_counter"):
		enemy.call("apply_parry_counter", counter_dmg, PARRY_STUN_DURATION, player.global_position)
	GameState.add_sidearm_energy(40.0)
	_trigger_hit_stop(0.045)
	_trigger_shake(0.22)
	_spawn_impact_sparks(enemy.global_position + Vector3(0.0, 1.1, 0.15), Color("#ffe24a"))
	GameState.spawn_floating_text(enemy.global_position + Vector3(0, 2.0, 0), "COUNTER -%d" % int(round(counter_dmg)), Color("#e8a848"))
	combat_callout.emit("PARRY COUNTER!", enemy.global_position + Vector3(0, 2.3, 0), Color("#ffe24a"))


func try_dodge(move_dir: int) -> bool:
	if _dodge_cooldown_timer > 0.0 or player == null:
		return false
	if GameState.active_tutorial_kind == "dodge":
		GameState.complete_combat_tutorial("dodge")

	_dodge_dir = move_dir if move_dir != 0 else 1
	_dodge_timer = DODGE_DURATION
	_dodge_iframes_timer = DODGE_IFRAMES
	_dodge_cooldown_timer = DODGE_COOLDOWN * (0.75 if GameState.mara_reflex_installed else 1.0)
	_parry_active_timer = 0.0
	action_triggered.emit("dodge")
	return true


func try_shoot(facing_dir: int) -> bool:
	if player == null or GameState.sidearm_energy < 100.0:
		if GameState.sidearm_energy < 100.0:
			GameState.push_notification("SIDEARM CHARGING (%d%%)" % int(GameState.sidearm_energy))
		return false

	var best_enemy: Node3D = null
	var best_dist := INF

	for enemy_node in get_tree().get_nodes_in_group("enemies"):
		var enemy := enemy_node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_alive") and not enemy.call("is_alive"):
			continue
		var dx := enemy.global_position.x - player.global_position.x
		var dy := absf(enemy.global_position.y - player.global_position.y)
		var dz := absf(enemy.global_position.z - player.global_position.z)
		if (dx * float(facing_dir)) < -0.35:
			continue
		if absf(dx) <= SIDEARM_RANGE and dy <= 2.4 and dz <= 1.7:
			var d := absf(dx)
			if d < best_dist:
				best_dist = d
				best_enemy = enemy

	if not GameState.consume_sidearm_charge():
		return false

	_shoot_anim_timer = 0.24
	action_triggered.emit("shoot")

	var muzzle := player.global_position + Vector3(float(facing_dir) * 0.55, 1.25, 0.08)
	var end_pos := muzzle + Vector3(float(facing_dir) * SIDEARM_RANGE, 0.0, 0.0)

	if best_enemy != null:
		end_pos = best_enemy.global_position + Vector3(0.0, 1.0, 0.05)
		var is_finisher := best_dist <= SIDEARM_POINT_BLANK_RANGE
		var dmg := (SIDEARM_FINISHER_DAMAGE if is_finisher else SIDEARM_DAMAGE) + float(GameState.sidearm_upgrade_level) * 12.0
		if GameState.weapon_mk2_unlocked:
			dmg += 15.0
		if GameState.sora_weapon_upgraded:
			dmg += 15.0
		if best_enemy.has_method("receive_player_hit"):
			best_enemy.call("receive_player_hit", dmg, player.global_position, Vector3(float(facing_dir) * 7.0, 2.0, 0.0))
		var glow_col := GameState.get_active_glow_color(false)
		_spawn_impact_sparks(end_pos, glow_col)
		_trigger_hit_stop(0.045)
		_trigger_shake(0.24)
		GameState.spawn_floating_text(end_pos + Vector3(0, 0.9, 0), ("FINISHER -%d" if is_finisher else "-%d") % int(round(dmg)), glow_col)
		if is_finisher:
			combat_callout.emit("POINT-BLANK FINISHER!", best_enemy.global_position + Vector3(0, 2.3, 0), glow_col)
		else:
			combat_callout.emit("CHARGED SHOT!", best_enemy.global_position + Vector3(0, 2.3, 0), Color("#e8a848"))
	else:
		_trigger_shake(0.12)

	_spawn_muzzle_fx(muzzle, end_pos, facing_dir)
	return true


func receive_enemy_attack(attacker: Node3D, damage: float, is_unblockable: bool) -> String:
	if GameState.is_player_invulnerable():
		return "IGNORED"
	if _dodge_iframes_timer > 0.0:
		if is_unblockable:
			GameState.add_sidearm_energy(35.0)
			GameState.spawn_floating_text(player.global_position + Vector3(0, 2.0, 0), "DODGE +35%", Color("#4ecdc4"))
			combat_callout.emit("DODGE +35% CHARGE", player.global_position + Vector3(0, 2.2, 0), Color("#4ecdc4"))
		else:
			combat_callout.emit("EVADED", player.global_position + Vector3(0, 2.2, 0), Color("#9fd8e8"))
		return "EVADED"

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
			_trigger_shake(0.20)
			_spawn_impact_sparks(player.global_position + Vector3(0, 1.0, 0.1), Color("#ff4256"))
			GameState.spawn_floating_text(player.global_position + Vector3(0, 1.9, 0), "-%d" % int(round(damage)), Color("#ff4d5e"))
			return "HIT"
	return "IGNORED"


func _trigger_hit_stop(duration: float) -> void:
	if _hit_stop_active or get_tree() == null:
		return
	_hit_stop_active = true
	Engine.time_scale = 0.08
	get_tree().create_timer(duration, true, false, true).timeout.connect(_end_hit_stop)


func _end_hit_stop() -> void:
	# Only restore 1.0 if a slow-mo combat tutorial isn't currently active
	if GameState.active_tutorial_kind.is_empty():
		Engine.time_scale = 1.0
	else:
		Engine.time_scale = 0.2
	_hit_stop_active = false


func _trigger_shake(strength: float) -> void:
	if camera_rig != null and camera_rig.has_method("add_shake"):
		camera_rig.call("add_shake", strength)


func _spawn_impact_sparks(world_pos: Vector3, tint: Color) -> void:
	if DisplayServer.get_name() == "headless" or get_tree() == null or get_tree().current_scene == null:
		return

	var particles := GPUParticles3D.new()
	particles.one_shot = true
	particles.amount = 12
	particles.lifetime = 0.30
	particles.explosiveness = 0.96
	particles.emitting = true
	particles.draw_pass_1 = _spark_mesh

	var mat := _spark_mat.duplicate() as StandardMaterial3D
	mat.albedo_color = tint
	mat.emission = tint
	particles.material_override = mat

	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(0.0, 0.5, 0.2)
	proc.spread = 180.0
	proc.initial_velocity_min = 2.5
	proc.initial_velocity_max = 5.5
	proc.gravity = Vector3(0.0, -10.0, 0.0)
	particles.process_material = proc

	get_tree().current_scene.add_child(particles)
	particles.global_position = world_pos
	get_tree().create_timer(0.5, true, false, true).timeout.connect(particles.queue_free)


func _spawn_muzzle_fx(start_pos: Vector3, end_pos: Vector3, facing_dir: int = 1) -> void:
	if DisplayServer.get_name() == "headless" or get_tree() == null or get_tree().current_scene == null:
		return

	var scene_root := get_tree().current_scene
	var glow_col := GameState.get_active_glow_color(false)
	var glow_bright := GameState.get_active_glow_color(true)
	var flash := OmniLight3D.new()
	flash.light_color = glow_bright
	flash.light_energy = 3.0
	flash.light_volumetric_fog_energy = 0.0
	flash.omni_range = 6.0
	scene_root.add_child(flash)
	flash.global_position = start_pos

	var tracer := MeshInstance3D.new()
	var dist := maxf(0.1, start_pos.distance_to(end_pos))
	var box := BoxMesh.new()
	box.size = Vector3(dist, 0.06, 0.06)
	tracer.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = glow_bright
	mat.emission_enabled = true
	mat.emission = glow_col
	mat.emission_energy_multiplier = 2.2
	tracer.material_override = mat
	scene_root.add_child(tracer)
	tracer.global_position = (start_pos + end_pos) * 0.5
	tracer.look_at(end_pos, Vector3.UP)
	tracer.rotate_object_local(Vector3.UP, PI * 0.5)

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

	get_tree().create_timer(0.08, true, false, true).timeout.connect(func() -> void:
		if is_instance_valid(flash):
			flash.queue_free()
		if is_instance_valid(tracer):
			tracer.queue_free()
	)
	get_tree().create_timer(0.65, true, false, true).timeout.connect(func() -> void:
		if is_instance_valid(casing):
			casing.queue_free()
	)
