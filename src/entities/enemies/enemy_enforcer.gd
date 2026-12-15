class_name EnemyEnforcer
extends EnemyBase

## Multi-archetype close-quarters melee enemy AI (Phase 11B Replaced-style overhaul):
## All humanoid factions aggressively close into melee spacing (1.6m-2.8m), coordinate via
## CombatFXManager's Group Attack Token system (max 2 attackers, max 1 heavy/red, >= 0.55s stagger),
## weave/circle menacingly when off-token, and execute readable faction-specific Gold/Red melee movesets.

const ARCHETYPE_CONFIGS: Dictionary = {
	"syndicate_enforcer": {
		"hp": 84.0,
		"speed": 3.85,
		"rush_speed": 5.8,
		"detect": 12.5,
		"range": 2.45,
		"scrap": 12,
		"dmg_yellow": 15.0,
		"dmg_red": 25.0,
		"windup_yellow": 0.44,
		"windup_red": 0.56,
		"dash_speed": 9.2,
		"heavy_dash_speed": 11.4,
		"melee_combo_hits": 2,
		"shockwave": true,
		"arc_color_gold": Color("#4ee0ff"),
		"arc_color_red": Color("#ff4738"),
		"title": "SYNDICATE ENFORCER",
		"rim_color": Color("#5ce8ff"),
		"recover": 0.72,
	},
	"bat_brawler": {
		"hp": 74.0,
		"speed": 3.55,
		"rush_speed": 5.4,
		"detect": 11.8,
		"range": 2.30,
		"scrap": 10,
		"dmg_yellow": 15.0,
		"dmg_red": 25.0,
		"windup_yellow": 0.44,
		"windup_red": 0.56,
		"dash_speed": 8.4,
		"heavy_dash_speed": 10.6,
		"melee_combo_hits": 2,
		"shockwave": true,
		"arc_color_gold": Color("#4ee0ff"),
		"arc_color_red": Color("#ff4738"),
		"recover": 0.74,
	},
	"skater_dasher": {
		"hp": 64.0,
		"speed": 4.55,
		"rush_speed": 6.2,
		"detect": 12.8,
		"range": 2.65,
		"scrap": 12,
		"dmg_yellow": 14.0,
		"dmg_red": 24.0,
		"windup_yellow": 0.40,
		"windup_red": 0.50,
		"dash_speed": 9.8,
		"heavy_dash_speed": 11.4,
		"melee_combo_hits": 2,
		"arc_color_gold": Color("#4ee0ff"),
		"arc_color_red": Color("#ff4738"),
		"recover": 0.68,
	},
	"pistol_gunner": {
		"hp": 68.0,
		"speed": 3.65,
		"rush_speed": 5.5,
		"detect": 12.5,
		"range": 2.40,
		"scrap": 12,
		"dmg_yellow": 14.0,
		"dmg_red": 24.0,
		"windup_yellow": 0.44,
		"windup_red": 0.56,
		"dash_speed": 8.8,
		"heavy_dash_speed": 10.8,
		"melee_combo_hits": 2,
		"shockwave": true,
		"arc_color_gold": Color("#4ee0ff"),
		"arc_color_red": Color("#ff4738"),
		"title": "SHOCK-BATON ENFORCER",
		"recover": 0.74,
	},
	"heavy_trooper": {
		"hp": 138.0,
		"speed": 2.55,
		"rush_speed": 4.2,
		"detect": 11.8,
		"range": 2.55,
		"scrap": 18,
		"dmg_yellow": 19.0,
		"dmg_red": 30.0,
		"windup_yellow": 0.52,
		"windup_red": 0.66,
		"dash_speed": 7.4,
		"heavy_dash_speed": 9.6,
		"kb_scale": 0.35,
		"shockwave": true,
		"arc_color_gold": Color("#4ee0ff"),
		"arc_color_red": Color("#ff4738"),
		"shadow_rx": 0.62,
		"shadow_rz": 0.30,
		"recover": 0.88,
	},
	"cyber_rifler": {
		"hp": 88.0,
		"speed": 3.90,
		"rush_speed": 5.9,
		"detect": 13.0,
		"range": 2.55,
		"scrap": 15,
		"dmg_yellow": 16.0,
		"dmg_red": 26.0,
		"windup_yellow": 0.42,
		"windup_red": 0.54,
		"dash_speed": 9.4,
		"heavy_dash_speed": 11.2,
		"melee_combo_hits": 2,
		"shockwave": true,
		"arc_color_gold": Color("#5ce8ff"),
		"arc_color_red": Color("#ff4738"),
		"title": "SYNDICATE STRIKER",
		"recover": 0.72,
	},
	"blade_dasher": {
		"hp": 82.0,
		"speed": 4.9,
		"rush_speed": 6.6,
		"detect": 13.4,
		"range": 2.80,
		"scrap": 14,
		"dmg_yellow": 17.0,
		"dmg_red": 26.0,
		"windup_yellow": 0.38,
		"windup_red": 0.50,
		"dash_speed": 11.0,
		"heavy_dash_speed": 12.2,
		"melee_combo_hits": 2,
		"arc_color_gold": Color("#58f4ff"),
		"arc_color_red": Color("#ff3b6b"),
		"recover": 0.66,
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
		"arc_color_gold": Color("#ffd466"),
		"arc_color_red": Color("#ff3b38"),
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
		"arc_color_gold": Color("#ffd466"),
		"arc_color_red": Color("#ff3b38"),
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
		"speed": 3.85,
		"rush_speed": 5.9,
		"detect": 12.8,
		"range": 2.55,
		"scrap": 14,
		"dmg_yellow": 16.0,
		"dmg_red": 27.0,
		"windup_yellow": 0.44,
		"windup_red": 0.58,
		"dash_speed": 8.8,
		"heavy_dash_speed": 9.8,
		"melee_combo_hits": 2,
		"leap_heavy": true,
		"shockwave": true,
		"arc_color_gold": Color("#ffae38"),
		"arc_color_red": Color("#ff5a2a"),
		"kb_scale": 0.72,
		"shadow_rx": 0.46,
		"shadow_rz": 0.23,
		"recover": 0.76,
		"title": "HIGHWAY MARAUDER",
		"telegraph_y": 2.38,
		"rim_color": Color("#ffae52"),
	},
	"spire_specops": {
		"hp": 112.0,
		"speed": 4.35,
		"rush_speed": 6.4,
		"detect": 13.8,
		"range": 2.75,
		"scrap": 18,
		"dmg_yellow": 18.0,
		"dmg_red": 29.0,
		"windup_yellow": 0.40,
		"windup_red": 0.54,
		"dash_speed": 10.6,
		"heavy_dash_speed": 11.8,
		"melee_combo_hits": 2,
		"shockwave": true,
		"arc_color_gold": Color("#58f4ff"),
		"arc_color_red": Color("#ff3b6b"),
		"kb_scale": 0.58,
		"shadow_rx": 0.45,
		"shadow_rz": 0.22,
		"recover": 0.72,
		"title": "AEGIS SPEC-OPS",
		"telegraph_y": 2.38,
		"rim_color": Color("#5ce8ff"),
	},
}

var _attack_counter: int = 0
var _cfg: Dictionary = {}
var _is_boss_unit: bool = false
var _weave_phase: float = 0.0
var _weave_dir: float = 1.0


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
	_weave_phase = float(get_instance_id() % 31) * 0.45
	_weave_dir = 1.0 if (get_instance_id() % 2 == 0) else -1.0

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
		_weave_phase += delta * 2.8

		if dist_x <= attack_range and absf(dz) <= 1.35:
			var next_is_red := ((_attack_counter + 1) % 3 == 0)
			if _try_claim_melee_token(next_is_red):
				_start_attack_telegraph()
			else:
				# Off-token tactical weave/circle menacingly at 2.8m..4.2m melee perimeter
				var hold_dist := 3.35 + sin(_weave_phase) * 0.55
				var slot_x := _player_ref.global_position.x - float(dir_x) * hold_dist
				if use_patrol_bounds:
					slot_x = clampf(slot_x, patrol_min_x + 0.16, patrol_max_x - 0.16)
				var weave_vx := clampf((slot_x - global_position.x) * 3.4, -move_speed * 0.78, move_speed * 0.78)
				var weave_z := clampf(desired_z + cos(_weave_phase * 0.85) * 0.55 * _weave_dir, patrol_min_z, patrol_max_z)
				velocity.x = move_toward(velocity.x, weave_vx, 18.0 * delta)
				velocity.z = move_toward(velocity.z, clampf((weave_z - global_position.z) * 2.6, -2.0, 2.0), 12.0 * delta)
		elif dist_x <= 4.35 and not _can_claim_melee_slot_peek():
			# Wait/circle cleanly at 2.8m..4.2m perimeter while squadmates hold the active attack tokens
			var hold_dist := 3.45 + sin(_weave_phase) * 0.55
			var slot_x := _player_ref.global_position.x - float(dir_x) * hold_dist
			if use_patrol_bounds:
				slot_x = clampf(slot_x, patrol_min_x + 0.16, patrol_max_x - 0.16)
			var weave_vx := clampf((slot_x - global_position.x) * 3.2, -move_speed * 0.76, move_speed * 0.76)
			var weave_z := clampf(desired_z + cos(_weave_phase * 0.85) * 0.55 * _weave_dir, patrol_min_z, patrol_max_z)
			velocity.x = move_toward(velocity.x, weave_vx, 18.0 * delta)
			velocity.z = move_toward(velocity.z, clampf((weave_z - global_position.z) * 2.6, -2.0, 2.0), 12.0 * delta)
		else:
			var rush_spd := float(_cfg.get("rush_speed", move_speed * 1.45))
			var base_spd := rush_spd if (rush_spd > 0.1 and dist_x > attack_range + 0.9) else move_speed
			var spd := base_spd * (0.50 if (_slow_timer > 0.0 or health.is_stunned()) else 1.0)
			var chase_vx := float(dir_x) * spd
			if use_patrol_bounds and ((chase_vx < 0.0 and global_position.x <= patrol_min_x + 0.12) or (chase_vx > 0.0 and global_position.x >= patrol_max_x - 0.12)):
				chase_vx = 0.0
			velocity.x = move_toward(velocity.x, chase_vx, 24.0 * delta)
			velocity.z = move_toward(velocity.z, clampf(dz, -1.0, 1.0) * 2.6, 15.0 * delta)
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


func _try_claim_melee_token(is_heavy: bool) -> bool:
	if _is_boss_unit:
		return true
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("request_melee_attack_token"):
		return bool(cfx.call("request_melee_attack_token", self, is_heavy))
	return true


func _can_claim_melee_slot_peek() -> bool:
	if _is_boss_unit:
		return true
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("get_active_melee_token_count"):
		if cfx.has_method("has_melee_attack_token") and bool(cfx.call("has_melee_attack_token", self)):
			return true
		return int(cfx.call("get_active_melee_token_count")) < CombatFXManager.MAX_MELEE_ATTACK_TOKENS
	return true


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
	_attack_anim_timer = 0.36
	if _should_yield_for_npc_safe_zone() != null or GameState.is_player_invulnerable():
		_release_attack_token()
		state = AIState.PATROL
		return

	var dash_spd := float(_cfg.get("heavy_dash_speed", _cfg.get("dash_speed", 0.0))) if _pending_unblockable else float(_cfg.get("dash_speed", 0.0))
	if dash_spd > 0.1:
		velocity.x = float(_facing_dir) * dash_spd

	var is_leap_cleave := bool(_cfg.get("leap_heavy", false)) and _pending_unblockable
	var combo_hits := int(_cfg.get("melee_combo_hits", 1))
	var arc_gold: Color = _cfg.get("arc_color_gold", Color("#4ee0ff"))
	var arc_red: Color = _cfg.get("arc_color_red", Color("#ff4738"))

	if _pending_unblockable:
		if is_leap_cleave and is_on_floor():
			velocity.y = 5.2
		_attack_anim_timer = 0.46 if is_leap_cleave else 0.40
		_spawn_faction_slash_arc(arc_red, 1.36 if is_leap_cleave else 1.24, 2)
		if bool(_cfg.get("shockwave", false)):
			_spawn_heavy_slam_fx(global_position, 3.0 if is_leap_cleave else 2.6, arc_red)
	else:
		_spawn_faction_slash_arc(arc_gold, 1.08, 0)

	var first_parried := _apply_melee_hit_check(_pending_damage, _pending_unblockable, attack_range + (0.95 if dash_spd > 0.1 else 0.55))
	if first_parried:
		_release_attack_token()
		return

	# Fast 2-hit faction combo follow-up on GOLD parryable strikes (Shock-Baton, Scrap-Cleaver, Plasma-Glaive, Katana!)
	if combo_hits >= 2 and not _pending_unblockable and get_tree() != null:
		var f_dir := _facing_dir
		var f_dmg := _pending_damage * 0.72
		var f_reach := attack_range + 0.90
		var f_dash := dash_spd * 0.65
		get_tree().create_timer(0.24).timeout.connect(func() -> void:
			if not is_instance_valid(self) or not is_alive() or state == AIState.STUNNED or GameState.is_ui_open():
				if is_instance_valid(self):
					_release_attack_token()
				return
			_facing_dir = f_dir
			velocity.x = float(f_dir) * f_dash
			_attack_anim_timer = 0.28
			_spawn_faction_slash_arc(arc_gold, 1.14, 1)
			_apply_melee_hit_check(f_dmg, false, f_reach)
			_release_attack_token()
		)
	else:
		_release_attack_token()

	state = AIState.RECOVER
	_state_timer = float(_cfg.get("recover", 0.75))


func _apply_melee_hit_check(dmg: float, unblockable: bool, hit_reach: float) -> bool:
	var parried := false
	if _player_ref != null and is_instance_valid(_player_ref):
		var dx := absf(_player_ref.global_position.x - global_position.x)
		var dy := absf(_player_ref.global_position.y - global_position.y)
		var dz := absf(_player_ref.global_position.z - global_position.z)
		if dx <= hit_reach and dy <= 1.75 and dz <= 1.45:
			var combat_comp := _player_ref.get_node_or_null("CombatComponent") as CombatComponent
			if combat_comp != null:
				var outcome := combat_comp.receive_enemy_attack(self, dmg, unblockable)
				if outcome == "PARRIED":
					parried = true

	# Also allow enemies swinging right next to Kairo to deal modest splash pressure
	if not parried and get_tree() != null:
		for ally_node in get_tree().get_nodes_in_group("companions"):
			var ally := ally_node as Node3D
			if ally == null or not is_instance_valid(ally):
				continue
			if absf(ally.global_position.x - global_position.x) <= hit_reach * 0.85 and absf(ally.global_position.y - global_position.y) <= 1.75 and absf(ally.global_position.z - global_position.z) <= 1.45:
				if ally.has_method("take_companion_damage"):
					ally.call("take_companion_damage", dmg * 0.42, global_position)
	return parried


func _spawn_faction_slash_arc(arc_col: Color, scale_mult: float, step_idx: int = 0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var host := _get_vfx_host()
	if host == null:
		return
	var origin := global_position + Vector3(float(_facing_dir) * 0.52, 1.08, 0.14)
	SlashArcVFX.spawn_slash_arc(host, origin, _facing_dir, step_idx, false, arc_col, scale_mult)
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("spawn_impact_sparks"):
		cfx.call("spawn_impact_sparks", origin + Vector3(float(_facing_dir) * 0.55, 0.0, 0.04), Vector3(float(_facing_dir), 0.25, 0.0), arc_col, 7, 0.85)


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
