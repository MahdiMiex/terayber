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
		"rim_color": Color("#ffe2a6"),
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
		"rim_color": Color("#ffad7a"),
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
		"phase_blink": true,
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
	"spire_aegis_shieldbearer": {
		"hp": 136.0,
		"speed": 3.55,
		"rush_speed": 5.0,
		"detect": 13.8,
		"range": 2.75,
		"scrap": 22,
		"dmg_yellow": 18.0,
		"dmg_red": 30.0,
		"windup_yellow": 0.46,
		"windup_red": 0.60,
		"dash_speed": 8.6,
		"heavy_dash_speed": 10.4,
		"melee_combo_hits": 2,
		"has_hardlight_shield": true,
		"shockwave": true,
		"arc_color_gold": Color("#48f4ff"),
		"arc_color_red": Color("#ff3558"),
		"kb_scale": 0.40,
		"shadow_rx": 0.52,
		"shadow_rz": 0.25,
		"recover": 0.82,
		"title": "AEGIS SHIELDBEARER",
		"telegraph_y": 2.45,
		"rim_color": Color("#5cf4ff"),
	},
}

var _attack_counter: int = 0
var _cfg: Dictionary = {}
var _is_boss_unit: bool = false
var _weave_phase: float = 0.0
var _weave_dir: float = 1.0

# Natural combat footwork, spacing & reactive frontal guard state
var _spacing_hold_dist: float = 3.35
var _spacing_z_bias: float = 0.0
var _spacing_rethink_timer: float = 0.0
var _post_combo_pause_timer: float = 0.0
var _guard_cooldown: float = 0.0
var _frontal_light_streak: int = 0
var _frontal_light_window: float = 0.0
var _guard_turn_delay: float = 0.0
var _guard_callout_cd: float = 0.0

# Phase 11D Sci-Fi Combat Systems (Spire Spec-Ops Phase-Blink + Aegis Shieldbearer Hard-Light Shield)
var _phase_blink_cd: float = 0.0
var _phase_blink_charging: bool = false
var _phase_blink_timer: float = 0.0
var _phase_blink_target_x: float = 0.0
var _hardlight_shield_active: bool = false
var _hardlight_shield_regen_timer: float = 0.0
var _hardlight_shield_node: Node3D = null
var _hardlight_shield_hint_cd: float = 0.0
var _shield_hackable: HackableComponent = null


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
		if bool(_cfg.get("has_hardlight_shield", false)):
			_init_hardlight_shield()


func _init_hardlight_shield() -> void:
	_hardlight_shield_active = true
	_hardlight_shield_regen_timer = 0.0
	add_to_group("hackables")
	_shield_hackable = HackableComponent.new()
	_shield_hackable.name = "HardLightShieldHackable"
	_shield_hackable.ram_cost = 1
	_shield_hackable.action_label = "SHATTER HARD-LIGHT SHIELD"
	_shield_hackable.one_shot = false
	_shield_hackable.reset_cooldown = 3.5
	add_child(_shield_hackable)
	_shield_hackable.hacked.connect(_on_hardlight_shield_hacked)
	_build_hardlight_shield_visual()


func _build_hardlight_shield_visual() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var root := Node3D.new()
	root.name = "HexHardLightShield"
	root.position = Vector3(0.68, 1.08, 0.08)
	add_child(root)

	# Translucent Cyan Hexagonal Energy Barrier Shader
	var hex_sh := Shader.new()
	hex_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
uniform vec4 base_col : source_color = vec4(0.18, 0.88, 1.0, 0.34);
uniform vec4 edge_col : source_color = vec4(0.74, 0.99, 1.0, 0.95);
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	// Hexagonal clip boundary
	vec2 ap = abs(p);
	float hex_d = max(ap.x * 0.866025 + ap.y * 0.5, ap.y);
	if (hex_d > 0.96) {
		discard;
	}
	float rim = smoothstep(0.76, 0.95, hex_d);
	// Internal hexagonal lattice shimmer
	vec2 g = fract(UV * vec2(5.0, 6.0)) - 0.5;
	float cell = 1.0 - smoothstep(0.36, 0.46, max(abs(g.x) * 0.866 + abs(g.y) * 0.5, abs(g.y)));
	float scan = 0.5 + 0.5 * sin(UV.y * 28.0 - TIME * 5.2);
	vec3 col = mix(base_col.rgb, edge_col.rgb, clamp(rim * 0.9 + (1.0 - cell) * 0.32 + scan * 0.14, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = clamp(base_col.a + rim * 0.56 + (1.0 - cell) * 0.24 + scan * 0.08, 0.16, 0.92);
}
"""
	var smat := ShaderMaterial.new()
	smat.shader = hex_sh

	var plane := MeshInstance3D.new()
	plane.name = "HexShieldBarrier"
	var qm := QuadMesh.new()
	qm.size = Vector2(0.88, 1.56)
	plane.mesh = qm
	plane.material_override = smat
	plane.rotation_degrees.y = 74.0
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(plane)

	# Glowing outer hex rim emitter bar
	var rim_mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.06, 1.32, 0.10)
	rim_mi.mesh = bm
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color("#7cf8ff")
	rmat.emission_enabled = true
	rmat.emission = Color("#3cf0ff")
	rmat.emission_energy_multiplier = 1.65
	rim_mi.material_override = rmat
	rim_mi.position = Vector3(-0.08, 0.0, 0.0)
	rim_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rim_mi)

	_hardlight_shield_node = root


func has_active_hardlight_shield() -> bool:
	return _hardlight_shield_active


func get_hack_prompt_text() -> String:
	if not is_alive() or _shield_hackable == null or not _hardlight_shield_active:
		return ""
	return _shield_hackable.get_prompt()


func try_hack(actor: Node3D) -> bool:
	if not is_alive() or _shield_hackable == null or not _hardlight_shield_active:
		return false
	return _shield_hackable.try_hack(actor)


func _on_hardlight_shield_hacked(_by: Node3D) -> void:
	shatter_hardlight_shield("HACK SHATTER!")


func shatter_hardlight_shield(callout: String = "SHIELD SHATTERED!") -> bool:
	if not _hardlight_shield_active:
		return false
	if _is_sleeping:
		_wake_from_distance_sleep()
	_hardlight_shield_active = false
	_hardlight_shield_regen_timer = 8.5
	if _hardlight_shield_node != null and is_instance_valid(_hardlight_shield_node):
		_hardlight_shield_node.visible = false
	var cfx := get_node_or_null("/root/CombatFXManager")
	var burst_pos := global_position + Vector3(float(_facing_dir) * 0.65, 1.08, 0.14)
	if cfx != null:
		if cfx.has_method("spawn_impact_sparks"):
			cfx.call("spawn_impact_sparks", burst_pos, Vector3(float(_facing_dir), 0.35, 0.0), Color("#6cf8ff"), 24, 1.35)
		if cfx.has_method("request_shake"):
			cfx.call("request_shake", 0.22, Vector2(float(_facing_dir), 0.15))
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "hack_pulse", -1.5, 0.05)
	trigger_stagger_window(2.2, callout, true)
	GameState.push_notification("HARD-LIGHT SHIELD SHATTERED — AEGIS SHIELDBEARER VULNERABLE!")
	return true


func receive_player_hit(damage: float, from_pos: Vector3, knockback: Vector3, hit_info: Dictionary = {}) -> String:
	if not is_alive():
		return "IGNORED"
	if _is_sleeping:
		_wake_from_distance_sleep()
	var attacker_in_front := ((from_pos.x - global_position.x) * float(_facing_dir)) >= -0.22
	if _hardlight_shield_active and not _is_boss_unit:
		if attacker_in_front:
			# Frontal attacks glance off the Hard-Light Energy Shield!
			health.take_damage(damage * 0.22)
			var cfx := get_node_or_null("/root/CombatFXManager")
			if cfx != null and cfx.has_method("spawn_impact_sparks"):
				cfx.call("spawn_impact_sparks", global_position + Vector3(float(_facing_dir) * 0.62, 1.08, 0.14), Vector3(-float(_facing_dir), 0.25, 0.0), Color("#58f4ff"), 10, 0.9)
			var am_sh := get_node_or_null("/root/AudioManager")
			if am_sh != null and am_sh.has_method("play_sfx"):
				am_sh.call("play_sfx", "guard_block", -4.8, 0.06, 1.14)
			if _hardlight_shield_hint_cd <= 0.0:
				_hardlight_shield_hint_cd = 1.6
				GameState.spawn_floating_text(global_position + Vector3(0.0, 2.35, 0.0), "SHIELDED! [Q] HACK / [C] KAIRO / PARRY", Color("#6cf8ff"))
			velocity.x = knockback.x * 0.18
			return "SHIELDED"

	var is_guard_break := bool(hit_info.get("guard_break", false))
	var reaction_kind := str(hit_info.get("kind", "light"))

	# Reactive frontal guard handling on standard melee humanoids
	if state == AIState.GUARD and not _is_boss_unit:
		if attacker_in_front and not is_guard_break:
			# Blocked! Reduce frontal light damage to 25%, metallic sparks, lower-pitch clang, pushback
			health.take_damage(damage * 0.25)
			_recoil_tilt = 14.0 * float(_facing_dir)
			_hit_freeze_timer = maxf(_hit_freeze_timer, 0.025)
			velocity.x = -float(_facing_dir) * clampf(absf(knockback.x) * 0.55 + 1.4, 1.8, 3.6) * _knockback_scale
			var cfx_g := get_node_or_null("/root/CombatFXManager")
			if cfx_g != null and cfx_g.has_method("spawn_impact_sparks"):
				cfx_g.call("spawn_impact_sparks", global_position + Vector3(float(_facing_dir) * 0.48, 1.12, 0.14), Vector3(-float(_facing_dir), 0.30, 0.0), Color("#d8e6f2"), 11, 0.95)
			var am_g := get_node_or_null("/root/AudioManager")
			if am_g != null and am_g.has_method("play_sfx"):
				am_g.call("play_sfx", "guard_block", -4.2, 0.06, 1.0)
			if _guard_callout_cd <= 0.0:
				_guard_callout_cd = 0.65
				GameState.spawn_floating_text(global_position + Vector3(0.0, 2.15, 0.0), "GUARDED", Color("#c6dce8"))
			return "GUARDED"
		else:
			# Guard shattered by Low Sweep, Heavy Finisher, Lunge, High Kick, Sidearm, Blitz, or Flank!
			state = AIState.CHASE
			_guard_cooldown = maxf(_guard_cooldown, 3.2)
			var brk_label := "FLANK BREAK!" if not attacker_in_front else "GUARD BROKEN!"
			var am_brk := get_node_or_null("/root/AudioManager")
			if am_brk != null and am_brk.has_method("play_sfx"):
				am_brk.call("play_sfx", "guard_break", -1.8, 0.06, 1.0)
			super.receive_player_hit(damage, from_pos, knockback, hit_info)
			if is_alive():
				var cfx_b := get_node_or_null("/root/CombatFXManager")
				if cfx_b != null and cfx_b.has_method("spawn_impact_sparks"):
					cfx_b.call("spawn_impact_sparks", global_position + Vector3(float(_facing_dir) * 0.42, 1.12, 0.14), Vector3(-float(_facing_dir), 0.45, 0.0), Color("#ffd25a"), 18, 1.2)
				trigger_stagger_window(1.05, brk_label, false)
			return "GUARD_BROKEN"

	var result := super.receive_player_hit(damage, from_pos, knockback, hit_info)

	# Raise brief reactive frontal guard if player spams light neutral attacks from the front
	if not _is_boss_unit and not _hardlight_shield_active and is_alive() and state != AIState.STUNNED and state != AIState.TELEGRAPH_RED:
		if attacker_in_front and not is_guard_break and (reaction_kind == "light" or reaction_kind == "kairo"):
			_frontal_light_streak += 1
			_frontal_light_window = 1.45
			if _guard_cooldown <= 0.0 and _frontal_light_streak >= 2:
				_enter_frontal_guard(from_pos)
		else:
			_frontal_light_streak = 0
	return result


func _enter_frontal_guard(threat_pos: Vector3 = Vector3.INF) -> void:
	_release_attack_token()
	_hide_telegraph()
	_facing_locked = false
	state = AIState.GUARD
	_state_timer = randf_range(0.68, 1.00)
	_guard_cooldown = randf_range(2.6, 3.8)
	_guard_turn_delay = 0.34
	_frontal_light_streak = 0
	if threat_pos != Vector3.INF:
		_facing_dir = 1 if threat_pos.x >= global_position.x else -1
	elif _player_ref != null and is_instance_valid(_player_ref):
		_facing_dir = 1 if _player_ref.global_position.x >= global_position.x else -1
	velocity.x *= 0.35
	velocity.z = 0.0
	if _guard_callout_cd <= 0.0:
		_guard_callout_cd = 0.85
		GameState.spawn_floating_text(global_position + Vector3(0.0, 2.22, 0.0), "GUARD", Color("#a8d4e8"))


func apply_parry_counter(damage: float, stun_duration: float, from_pos: Vector3) -> void:
	if _hardlight_shield_active and not _is_boss_unit:
		shatter_hardlight_shield("PARRY SHATTER!")
	super.apply_parry_counter(damage, stun_duration, from_pos)


func _on_died() -> void:
	_hardlight_shield_active = false
	if _hardlight_shield_node != null and is_instance_valid(_hardlight_shield_node):
		_hardlight_shield_node.visible = false
	super._on_died()


func _spawn_phase_blink_ghost(at_pos: Vector3) -> void:
	if DisplayServer.get_name() == "headless" or _sprite == null or _sprite.sprite_frames == null:
		return
	var host := _get_vfx_host()
	if host == null:
		return
	var anim := _sprite.animation
	if not _sprite.sprite_frames.has_animation(anim):
		anim = "idle"
	var fcnt := _sprite.sprite_frames.get_frame_count(anim)
	if fcnt <= 0:
		return
	var tex := _sprite.sprite_frames.get_frame_texture(anim, clampi(_sprite.frame, 0, fcnt - 1))
	if tex == null:
		return
	var ghost := Sprite3D.new()
	ghost.name = "SpecOpsPhaseBlinkGhost"
	ghost.add_to_group("combat_vfx")
	ghost.texture = tex
	ghost.pixel_size = _sprite.pixel_size
	ghost.flip_h = _sprite.flip_h
	ghost.shaded = false
	ghost.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ghost.modulate = Color(0.32, 0.96, 1.0, 0.62)
	host.add_child(ghost)
	ghost.global_position = at_pos + Vector3(0.0, _sprite.position.y, -0.04)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.28)
	tw.finished.connect(ghost.queue_free)


func _can_enter_distance_sleep() -> bool:
	return super._can_enter_distance_sleep() and not _phase_blink_charging


func _update_ai(delta: float) -> void:
	if _phase_blink_cd > 0.0:
		_phase_blink_cd = maxf(0.0, _phase_blink_cd - delta)
	if _hardlight_shield_hint_cd > 0.0:
		_hardlight_shield_hint_cd = maxf(0.0, _hardlight_shield_hint_cd - delta)
	if _guard_cooldown > 0.0:
		_guard_cooldown = maxf(0.0, _guard_cooldown - delta)
	if _guard_callout_cd > 0.0:
		_guard_callout_cd = maxf(0.0, _guard_callout_cd - delta)
	if _frontal_light_window > 0.0:
		_frontal_light_window = maxf(0.0, _frontal_light_window - delta)
		if _frontal_light_window <= 0.0:
			_frontal_light_streak = 0
	if _post_combo_pause_timer > 0.0:
		_post_combo_pause_timer = maxf(0.0, _post_combo_pause_timer - delta)
	if _spacing_rethink_timer > 0.0:
		_spacing_rethink_timer = maxf(0.0, _spacing_rethink_timer - delta)
	if bool(_cfg.get("has_hardlight_shield", false)) and not _hardlight_shield_active and state != AIState.STUNNED:
		_hardlight_shield_regen_timer -= delta
		if _hardlight_shield_regen_timer <= 0.0:
			_hardlight_shield_active = true
			if _hardlight_shield_node != null and is_instance_valid(_hardlight_shield_node):
				_hardlight_shield_node.visible = true
			GameState.spawn_floating_text(global_position + Vector3(0.0, 2.30, 0.0), "HARD-LIGHT SHIELD ONLINE", Color("#6cf8ff"))

	if _phase_blink_charging:
		velocity.x = 0.0
		velocity.z = 0.0
		_phase_blink_timer -= delta
		_set_hit_flash_amount(0.34 if int(_phase_blink_timer * 40.0) % 2 == 0 else 0.08)
		if _phase_blink_timer <= 0.0:
			_phase_blink_charging = false
			_set_hit_flash_amount(0.0)
			_spawn_phase_blink_ghost(global_position)
			var dest_x := _phase_blink_target_x
			if use_patrol_bounds:
				dest_x = clampf(dest_x, patrol_min_x + 0.25, patrol_max_x - 0.25)
			global_position.x = dest_x
			var cfx_b := get_node_or_null("/root/CombatFXManager")
			if cfx_b != null and cfx_b.has_method("spawn_impact_sparks"):
				cfx_b.call("spawn_impact_sparks", global_position + Vector3(0.0, 1.05, 0.10), Vector3(float(_facing_dir), 0.25, 0.0), Color("#58f4ff"), 12, 0.95)
			if _player_ref != null and is_instance_valid(_player_ref):
				_facing_dir = 1 if _player_ref.global_position.x >= global_position.x else -1
			if _try_claim_melee_token((_attack_counter + 1) % 3 == 0):
				_start_attack_telegraph()
		return

	if state == AIState.STUNNED:
		if _knockback_slide_timer <= 0.0:
			velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = 0.0
		_state_timer -= delta
		if _state_timer <= 0.0:
			_is_tripped = false
			_hide_telegraph()
			state = AIState.CHASE if _is_target_within_aggro_leash(3.2, MAX_AGGRO_DISTANCE) else AIState.PATROL
		return

	if state == AIState.GUARD:
		if _knockback_slide_timer <= 0.0:
			velocity.x = move_toward(velocity.x, 0.0, 15.0 * delta)
		velocity.z = 0.0
		_state_timer -= delta
		# Slow turn delay if player rolls behind guard -> rewards flanking!
		if _player_ref != null and is_instance_valid(_player_ref):
			var want_dir := 1 if _player_ref.global_position.x >= global_position.x else -1
			if want_dir != _facing_dir:
				_guard_turn_delay -= delta
				if _guard_turn_delay <= 0.0:
					_facing_dir = want_dir
					_guard_turn_delay = 0.34
		if _state_timer <= 0.0:
			state = AIState.CHASE if _is_target_within_aggro_leash(3.2, MAX_AGGRO_DISTANCE) else AIState.PATROL
		return

	if state == AIState.RECOVER:
		if _knockback_slide_timer <= 0.0:
			velocity.x = move_toward(velocity.x, 0.0, 13.0 * delta)
		velocity.z = 0.0
		_state_timer -= delta
		if _state_timer <= 0.0:
			_facing_locked = false
			state = AIState.CHASE if _is_target_within_aggro_leash(3.2, MAX_AGGRO_DISTANCE) else AIState.PATROL
		return

	var safe_npc := _should_yield_for_npc_safe_zone()
	if safe_npc != null:
		_facing_locked = false
		_retreat_to_patrol_leash(delta, safe_npc)
		return

	if state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED:
		if _knockback_slide_timer <= 0.0:
			velocity.x = move_toward(velocity.x, 0.0, 16.0 * delta)
		velocity.z = 0.0
		# Allow gentle facing tracking only during first 45% of windup, then COMMIT facing direction!
		if _state_timer > _telegraph_duration * 0.55 and not _facing_locked and _player_ref != null and is_instance_valid(_player_ref):
			_facing_dir = 1 if _player_ref.global_position.x >= global_position.x else -1
		else:
			_facing_locked = true
		_state_timer -= delta
		if _state_timer <= 0.0:
			_execute_strike()
		return

	# Let knockback slide play out smoothly before AI resumes footwork
	if _knockback_slide_timer > 0.0:
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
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
		if not _facing_locked:
			_facing_dir = dir_x
		var desired_z := clampf(_player_ref.global_position.z, patrol_min_z, patrol_max_z)
		var dz := desired_z - global_position.z

		# Deliberate combat spacing rethink timer (replaces robotic sinusoidal jitter)
		if _spacing_rethink_timer <= 0.0:
			_spacing_rethink_timer = randf_range(0.75, 1.45)
			_spacing_hold_dist = randf_range(2.90, 3.95)
			_spacing_z_bias = randf_range(-0.48, 0.48) * _weave_dir

		# Brief natural breathing pause after finishing a combo before re-engaging
		if _post_combo_pause_timer > 0.0:
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 11.0 * delta)
			return

		if dist_x <= attack_range and absf(dz) <= 1.35:
			var next_is_red := ((_attack_counter + 1) % 3 == 0)
			if _try_claim_melee_token(next_is_red):
				_start_attack_telegraph()
			else:
				# Deliberate mid-range footwork: step smoothly to spacing slot, then hold ready stance
				var slot_x := _player_ref.global_position.x - float(dir_x) * _spacing_hold_dist
				if use_patrol_bounds:
					slot_x = clampf(slot_x, patrol_min_x + 0.16, patrol_max_x - 0.16)
				var gap_slot := slot_x - global_position.x
				var footwork_vx := 0.0
				if absf(gap_slot) > 0.28:
					footwork_vx = clampf(gap_slot * 2.4, -move_speed * 0.72, move_speed * 0.72)
				var slot_z := clampf(desired_z + _spacing_z_bias, patrol_min_z, patrol_max_z)
				var gap_z := slot_z - global_position.z
				var footwork_vz := clampf(gap_z * 2.0, -1.65, 1.65) if absf(gap_z) > 0.22 else 0.0
				velocity.x = move_toward(velocity.x, footwork_vx, 12.5 * delta)
				velocity.z = move_toward(velocity.z, footwork_vz, 10.0 * delta)
		elif dist_x <= 4.35 and not _can_claim_melee_slot_peek():
			# Wait with grounded footwork at perimeter while squadmates hold the active attack tokens
			var slot_x := _player_ref.global_position.x - float(dir_x) * _spacing_hold_dist
			if use_patrol_bounds:
				slot_x = clampf(slot_x, patrol_min_x + 0.16, patrol_max_x - 0.16)
			var gap_slot := slot_x - global_position.x
			var footwork_vx := 0.0
			if absf(gap_slot) > 0.28:
				footwork_vx = clampf(gap_slot * 2.3, -move_speed * 0.70, move_speed * 0.70)
			var slot_z := clampf(desired_z + _spacing_z_bias, patrol_min_z, patrol_max_z)
			var gap_z := slot_z - global_position.z
			var footwork_vz := clampf(gap_z * 2.0, -1.65, 1.65) if absf(gap_z) > 0.22 else 0.0
			velocity.x = move_toward(velocity.x, footwork_vx, 12.5 * delta)
			velocity.z = move_toward(velocity.z, footwork_vz, 10.0 * delta)
		else:
			# Spire Spec-Ops Cyber-Blade Assassin: Phase-Blink Strike into ~2.0m melee spacing!
			if bool(_cfg.get("phase_blink", false)) and _phase_blink_cd <= 0.0 and dist_x >= 3.8 and dist_x <= 9.5 and absf(dz) <= 1.55 and _can_claim_melee_slot_peek():
				var desired_blink_x := _player_ref.global_position.x - float(dir_x) * 2.05
				if not use_patrol_bounds or (desired_blink_x >= patrol_min_x + 0.35 and desired_blink_x <= patrol_max_x - 0.35):
					_phase_blink_charging = true
					_phase_blink_timer = 0.18
					_phase_blink_cd = 3.4
					_phase_blink_target_x = desired_blink_x
					GameState.spawn_floating_text(global_position + Vector3(0.0, 2.25, 0.0), "PHASE-BLINK!", Color("#58f4ff"))
					return
			var rush_spd := float(_cfg.get("rush_speed", move_speed * 1.45))
			var base_spd := rush_spd if (rush_spd > 0.1 and dist_x > attack_range + 1.05) else move_speed
			# Smooth approach deceleration when stepping into striking range
			if dist_x < attack_range + 0.85:
				base_spd *= lerpf(0.68, 1.0, clampf((dist_x - attack_range * 0.75) / 1.0, 0.0, 1.0))
			var spd := base_spd * (0.50 if (_slow_timer > 0.0 or health.is_stunned()) else 1.0)
			var chase_vx := float(dir_x) * spd
			if use_patrol_bounds and ((chase_vx < 0.0 and global_position.x <= patrol_min_x + 0.12) or (chase_vx > 0.0 and global_position.x >= patrol_max_x - 0.12)):
				chase_vx = 0.0
			velocity.x = move_toward(velocity.x, chase_vx, 14.5 * delta)
			velocity.z = move_toward(velocity.z, clampf(dz, -1.0, 1.0) * 2.35, 11.5 * delta)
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
	_facing_locked = false
	var is_red := (_attack_counter % 3 == 0)
	_pending_unblockable = is_red
	_pending_damage = float(_cfg.get("dmg_red", 26.0)) if is_red else float(_cfg.get("dmg_yellow", 16.0))
	if is_red:
		state = AIState.TELEGRAPH_RED
		_telegraph_duration = float(_cfg.get("windup_red", 0.55))
		_state_timer = _telegraph_duration
		_show_telegraph(PixelArtFactory.get_icon_red_bolt())
		GameState.start_combat_tutorial("dodge")
	else:
		state = AIState.TELEGRAPH_YELLOW
		_telegraph_duration = float(_cfg.get("windup_yellow", 0.45))
		_state_timer = _telegraph_duration
		_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
		GameState.start_combat_tutorial("parry")


func _execute_strike() -> void:
	_hide_telegraph()
	_facing_locked = true
	_attack_is_heavy = _pending_unblockable
	_attack_anim_timer = 0.36
	_strike_pose_timer = 0.24
	if _should_yield_for_npc_safe_zone() != null or GameState.is_player_invulnerable():
		_release_attack_token()
		_facing_locked = false
		state = AIState.PATROL
		return

	var dash_spd := float(_cfg.get("heavy_dash_speed", _cfg.get("dash_speed", 0.0))) if _pending_unblockable else float(_cfg.get("dash_speed", 0.0))
	if dash_spd > 0.1:
		velocity.x = float(_facing_dir) * dash_spd
		if is_on_floor():
			_spawn_enemy_dust_puff(global_position, 4)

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
		_facing_locked = false
		return

	# Fast 2-hit faction combo follow-up on GOLD parryable strikes — strictly keeps committed facing direction!
	if combo_hits >= 2 and not _pending_unblockable and get_tree() != null:
		var f_dir := _facing_dir
		var f_dmg := _pending_damage * 0.72
		var f_reach := attack_range + 0.90
		var f_dash := dash_spd * 0.65
		get_tree().create_timer(0.24).timeout.connect(func() -> void:
			if not is_instance_valid(self) or not is_alive() or state == AIState.STUNNED or state == AIState.GUARD or GameState.is_ui_open():
				if is_instance_valid(self):
					_release_attack_token()
				return
			_facing_dir = f_dir
			_facing_locked = true
			_strike_pose_timer = 0.22
			velocity.x = float(f_dir) * f_dash
			_attack_anim_timer = 0.28
			_spawn_faction_slash_arc(arc_gold, 1.14, 1)
			_apply_melee_hit_check(f_dmg, false, f_reach)
			_release_attack_token()
		)
		_post_combo_pause_timer = randf_range(0.32, 0.52)
	else:
		_release_attack_token()
		_post_combo_pause_timer = randf_range(0.25, 0.42)

	state = AIState.RECOVER
	_state_timer = float(_cfg.get("recover", 0.75))


func _apply_melee_hit_check(dmg: float, unblockable: bool, hit_reach: float) -> bool:
	var parried := false
	if _player_ref != null and is_instance_valid(_player_ref):
		var rel_x := _player_ref.global_position.x - global_position.x
		var dx := absf(rel_x)
		var dy := absf(_player_ref.global_position.y - global_position.y)
		var dz := absf(_player_ref.global_position.z - global_position.z)
		# Respect committed facing direction so rolling behind a swinging enemy cleanly avoids the hit!
		var in_front_arc := (rel_x * float(_facing_dir)) >= -0.45
		if in_front_arc and dx <= hit_reach and dy <= 1.75 and dz <= 1.45:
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
	if _hardlight_shield_node != null and is_instance_valid(_hardlight_shield_node):
		_hardlight_shield_node.visible = _hardlight_shield_active and is_alive() and state != AIState.STUNNED
		if _hardlight_shield_node.visible:
			_hardlight_shield_node.position.x = float(_facing_dir) * 0.68
			_hardlight_shield_node.scale.x = float(_facing_dir)
	if _sprite == null or state == AIState.DEAD:
		return
	if _hit_freeze_timer > 0.0:
		return

	var target_anim := "idle"
	if state == AIState.STUNNED:
		target_anim = "stunned"
	elif state == AIState.GUARD:
		if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("guard"):
			target_anim = "guard"
		elif _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("parry"):
			target_anim = "parry"
		else:
			target_anim = "idle"
	elif _hurt_timer > 0.0:
		target_anim = "hurt"
	elif state == AIState.TELEGRAPH_RED and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("attack_heavy"):
		target_anim = "attack_heavy"
	elif state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED or _attack_anim_timer > 0.0:
		target_anim = "attack"
	elif absf(velocity.x) > 0.3:
		target_anim = "walk"

	if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(target_anim):
		if _sprite.animation != target_anim or not _sprite.is_playing():
			_sprite.play(target_anim)
	elif _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("idle") and _sprite.animation != "idle":
		_sprite.play("idle")
