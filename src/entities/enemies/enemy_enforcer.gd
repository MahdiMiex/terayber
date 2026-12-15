class_name EnemyEnforcer
extends EnemyBase

## Multi-archetype ground enemy supporting 6 distinct CraftPix archetypes:
## bat_brawler, skater_dasher, pistol_gunner, heavy_trooper, cyber_rifler, blade_dasher.
## Each archetype has distinct HP, movement speed, range, attack behavior, and harmonized 3D visuals.

const ARCHETYPE_CONFIGS: Dictionary = {
	"bat_brawler": {
		"hp": 72.0,
		"speed": 3.1,
		"detect": 11.0,
		"range": 2.05,
		"scrap": 10,
		"dmg_yellow": 16.0,
		"dmg_red": 26.0,
		"windup_yellow": 0.45,
		"windup_red": 0.56,
		"recover": 0.75,
	},
	"skater_dasher": {
		"hp": 60.0,
		"speed": 4.55,
		"detect": 12.5,
		"range": 2.75,
		"scrap": 12,
		"dmg_yellow": 15.0,
		"dmg_red": 24.0,
		"windup_yellow": 0.38,
		"windup_red": 0.48,
		"dash_speed": 9.6,
		"recover": 0.68,
	},
	"pistol_gunner": {
		"hp": 64.0,
		"speed": 2.7,
		"detect": 13.5,
		"range": 8.4,
		"min_dist": 4.0,
		"scrap": 12,
		"dmg_yellow": 14.0,
		"dmg_red": 20.0,
		"windup_yellow": 0.50,
		"windup_red": 0.60,
		"ranged": true,
		"proj_tex": "city_bullet",
		"proj_speed": 10.6,
		"proj_tint": Color("#ffba5c"),
		"recover": 1.05,
	},
	"heavy_trooper": {
		"hp": 138.0,
		"speed": 2.15,
		"detect": 11.5,
		"range": 2.45,
		"scrap": 18,
		"dmg_yellow": 20.0,
		"dmg_red": 30.0,
		"windup_yellow": 0.54,
		"windup_red": 0.68,
		"kb_scale": 0.35,
		"shockwave": true,
		"shadow_rx": 0.62,
		"shadow_rz": 0.30,
		"recover": 0.92,
	},
	"cyber_rifler": {
		"hp": 88.0,
		"speed": 2.85,
		"detect": 14.0,
		"range": 9.0,
		"min_dist": 4.5,
		"scrap": 15,
		"dmg_yellow": 16.0,
		"dmg_red": 22.0,
		"windup_yellow": 0.48,
		"windup_red": 0.58,
		"ranged": true,
		"burst": 2,
		"proj_tex": "scifi_bolt",
		"proj_speed": 12.2,
		"proj_tint": Color("#5ce8ff"),
		"recover": 1.05,
	},
	"blade_dasher": {
		"hp": 80.0,
		"speed": 4.9,
		"detect": 13.2,
		"range": 3.1,
		"scrap": 14,
		"dmg_yellow": 18.0,
		"dmg_red": 26.0,
		"windup_yellow": 0.36,
		"windup_red": 0.48,
		"dash_speed": 11.0,
		"recover": 0.65,
	},
	"shrine_ronin": {
		"hp": 106.0,
		"speed": 4.35,
		"detect": 14.0,
		"range": 2.85,
		"scrap": 18,
		"dmg_yellow": 16.0,
		"dmg_red": 28.0,
		"windup_yellow": 0.44,
		"windup_red": 0.56,
		"dash_speed": 10.4,
		"melee_combo_hits": 2,
		"leap_heavy": true,
		"rush_speed": 6.4,
		"shockwave": true,
		"kb_scale": 0.65,
		"shadow_rx": 0.48,
		"shadow_rz": 0.24,
		"recover": 0.78,
		"title": "SHRINE RONIN",
		"telegraph_y": 2.38,
		"rim_color": Color("#ff6b81"),
	},
	"tengu_blademaster": {
		"hp": 118.0,
		"speed": 4.65,
		"detect": 14.5,
		"range": 2.95,
		"scrap": 22,
		"dmg_yellow": 17.0,
		"dmg_red": 30.0,
		"windup_yellow": 0.42,
		"windup_red": 0.58,
		"dash_speed": 11.4,
		"melee_combo_hits": 2,
		"leap_heavy": true,
		"rush_speed": 7.0,
		"shockwave": true,
		"kb_scale": 0.58,
		"shadow_rx": 0.50,
		"shadow_rz": 0.25,
		"recover": 0.80,
		"title": "TENGU BLADEMASTER",
		"telegraph_y": 2.45,
		"rim_color": Color("#ff7452"),
	},
	"d07_marauder": {
		"hp": 92.0,
		"speed": 3.65,
		"detect": 12.4,
		"range": 2.45,
		"scrap": 14,
		"dmg_yellow": 17.0,
		"dmg_red": 27.0,
		"windup_yellow": 0.44,
		"windup_red": 0.56,
		"dash_speed": 8.4,
		"shockwave": true,
		"kb_scale": 0.72,
		"shadow_rx": 0.46,
		"shadow_rz": 0.23,
		"recover": 0.74,
		"title": "HIGHWAY MARAUDER",
		"telegraph_y": 2.38,
		"rim_color": Color("#ffae52"),
	},
	"spire_specops": {
		"hp": 112.0,
		"speed": 4.25,
		"detect": 13.6,
		"range": 2.75,
		"scrap": 18,
		"dmg_yellow": 19.0,
		"dmg_red": 29.0,
		"windup_yellow": 0.40,
		"windup_red": 0.52,
		"dash_speed": 10.2,
		"shockwave": true,
		"kb_scale": 0.58,
		"shadow_rx": 0.45,
		"shadow_rz": 0.22,
		"recover": 0.70,
		"title": "AEGIS SPEC-OPS",
		"telegraph_y": 2.38,
		"rim_color": Color("#5ce8ff"),
	},
}

var _attack_counter: int = 0
var _cfg: Dictionary = {}
var _is_boss_unit: bool = false


func _ready() -> void:
	if not _is_boss_unit:
		_cfg = ARCHETYPE_CONFIGS.get(enemy_archetype, ARCHETYPE_CONFIGS["bat_brawler"])
		max_hp = float(_cfg.get("hp", 72.0))
		move_speed = float(_cfg.get("speed", 3.1))
		detect_range = float(_cfg.get("detect", 11.0))
		attack_range = float(_cfg.get("range", 2.05))
		scrap_drop = int(_cfg.get("scrap", 10))
		_knockback_scale = float(_cfg.get("kb_scale", 1.0))
		if enemy_title.is_empty():
			enemy_title = str(_cfg.get("title", enemy_archetype.to_upper().replace("_", " ")))

	super._ready()

	if not _is_boss_unit and _sprite != null:
		var default_rim := Color("#ffaa5c") if enemy_archetype == "heavy_trooper" else (Color("#ff6b81") if enemy_archetype == "shrine_ronin" else Color("#ffd8a6"))
		var rim_c: Color = _cfg.get("rim_color", default_rim)
		_configure_sprite_for_frames(
			PixelArtFactory.get_enemy_frames(enemy_archetype),
			PixelArtFactory.get_enemy_pixel_size(enemy_archetype),
			PixelArtFactory.get_enemy_sprite_height(enemy_archetype),
			float(_cfg.get("shadow_rx", 0.42)),
			float(_cfg.get("shadow_rz", 0.22)),
			rim_c
		)
		if _telegraph_sprite != null and _cfg.has("telegraph_y"):
			_telegraph_y = float(_cfg.get("telegraph_y", 2.25))
			_telegraph_sprite.position = Vector3(0.0, _telegraph_y, 0.14)
		if enemy_archetype == "heavy_trooper" and _sprite_mat != null:
			_sprite_mat.set_shader_parameter("modulate_tint", Color(1.06, 0.88, 0.74, 1.0))


func _update_ai(delta: float) -> void:
	if state == AIState.STUNNED:
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = 0.0
		_state_timer -= delta
		if _state_timer <= 0.0:
			_hide_telegraph()
			state = AIState.CHASE if _is_target_within_aggro_leash(3.2, MAX_AGGRO_DISTANCE) else AIState.PATROL
		return

	if state == AIState.RECOVER:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = 0.0
		_state_timer -= delta
		if _state_timer <= 0.0:
			state = AIState.CHASE if _is_target_within_aggro_leash(3.2, MAX_AGGRO_DISTANCE) else AIState.PATROL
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

	var has_player := _is_target_within_aggro_leash(3.2, MAX_AGGRO_DISTANCE)
	var dist_x := 999.0
	var dist_y := 999.0
	if has_player:
		dist_x = absf(_player_ref.global_position.x - global_position.x)
		dist_y = absf(_player_ref.global_position.y - global_position.y)

	if has_player and dist_x <= detect_range and dist_y <= 3.2:
		if state != AIState.CHASE:
			var tm := get_node_or_null("/root/TutorialManager")
			if tm != null and tm.has_method("trigger_hint"):
				tm.call("trigger_hint", "hint_combat_telegraph", true)
		state = AIState.CHASE
		var dir_x := 1 if (_player_ref.global_position.x >= global_position.x) else -1
		_facing_dir = dir_x
		var desired_z := clampf(_player_ref.global_position.z, patrol_min_z, patrol_max_z)
		var dz := desired_z - global_position.z
		var is_ranged := bool(_cfg.get("ranged", false))
		var min_dist := float(_cfg.get("min_dist", 0.0))

		if is_ranged and dist_x < min_dist * 0.72:
			# Kite backward to maintain firing line (never step outside clamped deck bounds)
			var spd := move_speed * (0.50 if (_slow_timer > 0.0 or health.is_stunned()) else 0.92)
			var kite_vx := float(-dir_x) * spd
			if use_patrol_bounds and ((kite_vx < 0.0 and global_position.x <= patrol_min_x + 0.12) or (kite_vx > 0.0 and global_position.x >= patrol_max_x - 0.12)):
				kite_vx = 0.0
			velocity.x = move_toward(velocity.x, kite_vx, 16.0 * delta)
			velocity.z = move_toward(velocity.z, clampf(dz, -1.0, 1.0) * 2.0, 12.0 * delta)
		elif dist_x <= attack_range and absf(dz) <= (1.65 if is_ranged else 1.30):
			_start_attack_telegraph()
		else:
			var rush_spd := float(_cfg.get("rush_speed", 0.0))
			var base_spd := rush_spd if (rush_spd > 0.1 and dist_x > attack_range + 1.1) else move_speed
			var spd := base_spd * (0.50 if (_slow_timer > 0.0 or health.is_stunned()) else 1.0)
			var chase_vx := float(dir_x) * spd
			if use_patrol_bounds and ((chase_vx < 0.0 and global_position.x <= patrol_min_x + 0.12) or (chase_vx > 0.0 and global_position.x >= patrol_max_x - 0.12)):
				chase_vx = 0.0
			velocity.x = move_toward(velocity.x, chase_vx, 22.0 * delta)
			velocity.z = move_toward(velocity.z, clampf(dz, -1.0, 1.0) * 2.4, 14.0 * delta)
	elif state == AIState.CHASE or absf(global_position.x - _spawn_x) > 4.0:
		_retreat_to_patrol_leash(delta)
	else:
		state = AIState.PATROL
		var eff_min_x := maxf(_spawn_x - 3.2, patrol_min_x) if use_patrol_bounds else (_spawn_x - 3.2)
		var eff_max_x := minf(_spawn_x + 3.2, patrol_max_x) if use_patrol_bounds else (_spawn_x + 3.2)
		var near_patrol_npc := _get_blocking_named_npc(global_position + Vector3(float(_patrol_dir) * 0.6, 0.0, 0.0), NPC_SAFE_CHASE_RADIUS + 0.3)
		if near_patrol_npc != null:
			_patrol_dir = 1 if global_position.x >= near_patrol_npc.global_position.x else -1
		elif global_position.x >= eff_max_x:
			_patrol_dir = -1
		elif global_position.x <= eff_min_x:
			_patrol_dir = 1
		_facing_dir = _patrol_dir
		velocity.x = move_toward(velocity.x, float(_patrol_dir) * (move_speed * 0.55), 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)


func _start_attack_telegraph() -> void:
	_attack_counter += 1
	var is_red := (_attack_counter % 3 == 0)
	_pending_unblockable = is_red
	_pending_damage = float(_cfg.get("dmg_red", 26.0)) if is_red else float(_cfg.get("dmg_yellow", 16.0))
	if is_red:
		state = AIState.TELEGRAPH_RED
		_state_timer = float(_cfg.get("windup_red", 0.55))
		_show_telegraph(PixelArtFactory.get_icon_red_bolt())
		GameState.start_combat_tutorial("dodge")
	else:
		state = AIState.TELEGRAPH_YELLOW
		_state_timer = float(_cfg.get("windup_yellow", 0.45))
		_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
		GameState.start_combat_tutorial("parry")


func _execute_strike() -> void:
	_hide_telegraph()
	_attack_is_heavy = _pending_unblockable
	_attack_anim_timer = 0.35
	if _should_yield_for_npc_safe_zone() != null or GameState.is_player_invulnerable():
		state = AIState.PATROL
		return

	var is_ranged := bool(_cfg.get("ranged", false))
	var dash_spd := float(_cfg.get("dash_speed", 0.0))
	if dash_spd > 0.1:
		velocity.x = float(_facing_dir) * dash_spd

	if is_ranged:
		var burst := int(_cfg.get("burst", 1))
		var p_tex := str(_cfg.get("proj_tex", "city_bullet"))
		var p_spd := float(_cfg.get("proj_speed", 10.6))
		var p_col: Color = _cfg.get("proj_tint", Color("#ffba5c"))
		var muzzle := global_position + Vector3(float(_facing_dir) * 0.55, 1.05, 0.0)
		_spawn_enemy_projectile(muzzle, Vector3(float(_facing_dir) * p_spd, 0.0, 0.0), _pending_damage, _pending_unblockable, p_tex, p_col)
		if burst > 1 and get_tree() != null:
			var shot_dir := _facing_dir
			var shot_dmg := _pending_damage * 0.75
			var shot_unblock := _pending_unblockable
			get_tree().create_timer(0.16).timeout.connect(func() -> void:
				if is_instance_valid(self) and is_alive() and not GameState.is_ui_open():
					_spawn_enemy_projectile(global_position + Vector3(float(shot_dir) * 0.55, 1.05, 0.0), Vector3(float(shot_dir) * p_spd, 0.0, 0.0), shot_dmg, shot_unblock, p_tex, p_col)
			)
	else:
		var is_leap_cleave := bool(_cfg.get("leap_heavy", false)) and _pending_unblockable
		var combo_hits := int(_cfg.get("melee_combo_hits", 1))
		if is_leap_cleave:
			if is_on_floor():
				velocity.y = 5.4
			_attack_anim_timer = 0.46
			_spawn_duelist_slash_arc(true, 1.35)
		elif combo_hits >= 2:
			_spawn_duelist_slash_arc(false, 1.05)

		if bool(_cfg.get("shockwave", false)) and _pending_unblockable:
			_spawn_heavy_slam_fx(global_position, 3.0 if is_leap_cleave else 2.8, Color("#ff4738"))

		var first_parried := _apply_melee_hit_check(_pending_damage, _pending_unblockable, attack_range + (0.95 if dash_spd > 0.1 else 0.55))
		if first_parried:
			return

		# Fast 2-hit katana follow-up slash on GOLD parryable strikes for Shrine Ronin & Tengu Blademaster!
		if combo_hits >= 2 and not _pending_unblockable and get_tree() != null:
			var f_dir := _facing_dir
			var f_dmg := _pending_damage * 0.72
			var f_reach := attack_range + 0.90
			var f_dash := dash_spd * 0.65
			get_tree().create_timer(0.24).timeout.connect(func() -> void:
				if not is_instance_valid(self) or not is_alive() or state == AIState.STUNNED or GameState.is_ui_open():
					return
				_facing_dir = f_dir
				velocity.x = float(f_dir) * f_dash
				_attack_anim_timer = 0.28
				_spawn_duelist_slash_arc(false, 1.12)
				_apply_melee_hit_check(f_dmg, false, f_reach)
			)

	state = AIState.RECOVER
	_state_timer = float(_cfg.get("recover", 0.75))


func _apply_melee_hit_check(dmg: float, unblockable: bool, hit_reach: float) -> bool:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return false
	var dx := absf(_player_ref.global_position.x - global_position.x)
	var dy := absf(_player_ref.global_position.y - global_position.y)
	var dz := absf(_player_ref.global_position.z - global_position.z)
	if dx <= hit_reach and dy <= 1.75 and dz <= 1.45:
		var combat_comp := _player_ref.get_node_or_null("CombatComponent") as CombatComponent
		if combat_comp != null:
			var outcome := combat_comp.receive_enemy_attack(self, dmg, unblockable)
			if outcome == "PARRIED":
				return true
	return false


func _spawn_duelist_slash_arc(is_crimson_heavy: bool, scale_mult: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var host := _get_vfx_host()
	if host == null:
		return
	var arc := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.2 * scale_mult, 1.65 * scale_mult)
	arc.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_texture = SlashArcVFX.get_crescent_texture()
	var col := Color("#ff3b38") if is_crimson_heavy else Color("#ffd466")
	mat.albedo_color = Color(col.r, col.g, col.b, 0.92)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.65 if is_crimson_heavy else 1.25
	arc.material_override = mat
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(arc)
	arc.global_position = global_position + Vector3(float(_facing_dir) * 0.95, 1.15, 0.16)
	arc.scale = Vector3(float(_facing_dir), 1.0, 1.0)
	arc.rotation_degrees.z = -18.0 * float(_facing_dir) if is_crimson_heavy else 12.0 * float(_facing_dir)
	if get_tree() != null:
		get_tree().create_timer(0.16, true, false, true).timeout.connect(func() -> void:
			if is_instance_valid(arc):
				arc.queue_free()
		)


func _update_sprite_visuals(delta: float) -> void:
	super._update_sprite_visuals(delta)
	if _sprite == null or state == AIState.DEAD:
		return

	var target_anim := "idle"
	if state == AIState.STUNNED:
		target_anim = "stunned"
	elif _hurt_timer > 0.0:
		target_anim = "hurt"
	elif state == AIState.TELEGRAPH_RED and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("attack_heavy"):
		target_anim = "attack_heavy"
	elif state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED or _attack_anim_timer > 0.0:
		target_anim = "attack"
	elif absf(velocity.x) > 0.3:
		target_anim = "walk"

	if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(target_anim):
		if _sprite.animation != target_anim:
			_sprite.play(target_anim)
	elif _sprite.animation != "idle":
		_sprite.play("idle")
