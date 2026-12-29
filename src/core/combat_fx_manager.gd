extends Node

## Bulletproof Time-Scale & Combat Juice Controller Autoload (Phase 10).
##
## Manages hitstop, finisher slow-motion, camera trauma shake signals, dynamic zoom
## punch-in, pixel-harmonized 3D combat VFX spawning, and persisted user settings
## (Screen Shake ON/OFF) with 100% leak-free, un-stickable wall-clock time-scale safety.

signal trauma_shake_requested(trauma: float, kick_dir: Vector2)
signal camera_zoom_punch_requested(fov_delta: float, z_delta: float, hold_sec: float, return_sec: float)
signal screen_shake_setting_changed(enabled: bool)
signal combat_fx_event(event_kind: String, metadata: Dictionary)

const SETTINGS_CFG_PATH: String = "user://sector_zero_settings.cfg"
const HEADLESS_SETTINGS_CFG_PATH: String = "user://sector_zero_settings_headless_test.cfg"

# Tuned Replaced-style combat timing constants (all in real wall-clock seconds)
const MELEE_HITSTOP_SCALE: float = 0.08
const MELEE_HITSTOP_HOLD_SEC: float = 0.038
const MELEE_HEAVY_HOLD_SEC: float = 0.052
const MELEE_HEAVY_EASE_SEC: float = 0.030

const PARRY_HITSTOP_SCALE: float = 0.05
const PARRY_HITSTOP_HOLD_SEC: float = 0.075
const PARRY_HITSTOP_EASE_SEC: float = 0.160

const ENCOUNTER_FINISHER_SCALE: float = 0.30
const ENCOUNTER_FINISHER_HOLD_SEC: float = 0.320
const ENCOUNTER_FINISHER_EASE_SEC: float = 0.220
const ENCOUNTER_FINISHER_RADIUS_M: float = 18.0

const BOSS_FINISHER_SCALE: float = 0.22
const BOSS_FINISHER_HOLD_SEC: float = 0.650
const BOSS_FINISHER_EASE_SEC: float = 0.360

# Standardized Trauma Shake Scales
const TRAUMA_LIGHT_MELEE: float = 0.16
const TRAUMA_HEAVY_MELEE: float = 0.24
const TRAUMA_SIDEARM_SHOT: float = 0.12
const TRAUMA_SIDEARM_FINISHER: float = 0.26
const TRAUMA_PLAYER_HURT: float = 0.34
const TRAUMA_PERFECT_PARRY: float = 0.38
const TRAUMA_BOSS_SLAM: float = 0.46
const TRAUMA_BOSS_FINISHER: float = 0.55

const PRIORITY_MELEE: int = 1
const PRIORITY_PARRY: int = 2
const PRIORITY_ENCOUNTER_FINISHER: int = 3
const PRIORITY_BOSS_FINISHER: int = 4

var _settings_path_override: String = ""
var _screen_shake_enabled: bool = true

# Real-time wall-clock time-scale state machine
var _ts_active: bool = false
var _ts_priority: int = 0
var _ts_target_scale: float = 1.0
var _ts_hold_sec: float = 0.0
var _ts_ease_sec: float = 0.0
var _ts_elapsed_sec: float = 0.0
var _ts_active_kind: String = ""
var _last_wall_usec: int = 0
var _last_scene_id: int = 0

# Real-time ghost fade tracker (keeps dive-dodge afterimages leak-free even during slow-mo)
var _fade_ghosts: Array[Dictionary] = []

# Phase 11B: Cinematic Group Attack Token Coordinator
# Limits simultaneous melee threats (max 2 active attackers, max 1 heavy/RED attacker, >= 0.55s swing stagger)
const MAX_MELEE_ATTACK_TOKENS: int = 2
const MAX_HEAVY_ATTACK_TOKENS: int = 1
const MELEE_TOKEN_STAGGER_SEC: float = 0.55
const MELEE_TOKEN_MAX_HOLD_SEC: float = 2.60

var _melee_attack_tokens: Dictionary = {} # instance_id -> {"node": Node, "heavy": bool, "granted_usec": int}
var _last_melee_token_usec: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_wall_usec = Time.get_ticks_usec()
	_resolve_settings_path_override()
	load_settings()
	_connect_safety_signals()
	Engine.time_scale = 1.0
	if get_tree() != null and get_tree().current_scene != null:
		_last_scene_id = get_tree().current_scene.get_instance_id()


func _exit_tree() -> void:
	reset_time_scale_immediately()
	_clear_fade_ghosts()


func _resolve_settings_path_override() -> void:
	if not _settings_path_override.is_empty():
		return
	var env_path := OS.get_environment("SECTOR_ZERO_SETTINGS_CFG_PATH").strip_edges()
	if not env_path.is_empty():
		_settings_path_override = env_path
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--settings-path="):
			var p := arg.substr("--settings-path=".length()).strip_edges()
			if not p.is_empty():
				_settings_path_override = p
				return
		elif arg == "--isolated-save":
			_settings_path_override = HEADLESS_SETTINGS_CFG_PATH
			return
	if DisplayServer.get_name() == "headless" and OS.get_environment("SECTOR_ZERO_ALLOW_LIVE_SETTINGS") != "1":
		_settings_path_override = HEADLESS_SETTINGS_CFG_PATH


func get_active_settings_path() -> String:
	return _settings_path_override if not _settings_path_override.is_empty() else SETTINGS_CFG_PATH


func set_settings_path_override(path: String) -> void:
	_settings_path_override = path


func is_screen_shake_enabled() -> bool:
	return _screen_shake_enabled


func set_screen_shake_enabled(enabled: bool, persist: bool = true) -> void:
	if _screen_shake_enabled == enabled:
		if persist:
			save_settings()
		return
	_screen_shake_enabled = enabled
	if persist:
		save_settings()
	screen_shake_setting_changed.emit(_screen_shake_enabled)


func toggle_screen_shake(persist: bool = true) -> bool:
	set_screen_shake_enabled(not _screen_shake_enabled, persist)
	return _screen_shake_enabled


func save_settings() -> bool:
	var cfg := ConfigFile.new()
	var path := get_active_settings_path()
	cfg.load(path)
	cfg.set_value("combat", "screen_shake_enabled", _screen_shake_enabled)
	return cfg.save(path) == OK


func load_settings() -> bool:
	var cfg := ConfigFile.new()
	var err := cfg.load(get_active_settings_path())
	if err == OK:
		_screen_shake_enabled = bool(cfg.get_value("combat", "screen_shake_enabled", true))
	else:
		_screen_shake_enabled = true
	screen_shake_setting_changed.emit(_screen_shake_enabled)
	return err == OK


func _connect_safety_signals() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_signal("ui_modal_state_changed"):
		if not gs.is_connected("ui_modal_state_changed", _on_ui_modal_state_changed):
			gs.connect("ui_modal_state_changed", _on_ui_modal_state_changed)
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null:
		if zm.has_signal("zone_travel_started") and not zm.is_connected("zone_travel_started", _on_zone_travel_event):
			zm.connect("zone_travel_started", _on_zone_travel_event)
		if zm.has_signal("zone_travel_completed") and not zm.is_connected("zone_travel_completed", _on_zone_travel_event):
			zm.connect("zone_travel_completed", _on_zone_travel_event)


func _on_ui_modal_state_changed(is_open: bool) -> void:
	if is_open:
		reset_time_scale_immediately()


func _on_zone_travel_event(_zone_id: String) -> void:
	reset_time_scale_immediately()


func on_player_died_or_respawned() -> void:
	reset_time_scale_immediately()


func reset_time_scale_immediately() -> void:
	_ts_active = false
	_ts_priority = 0
	_ts_target_scale = 1.0
	_ts_hold_sec = 0.0
	_ts_ease_sec = 0.0
	_ts_elapsed_sec = 0.0
	_ts_active_kind = ""
	Engine.time_scale = 1.0


func is_time_scale_fx_active() -> bool:
	return _ts_active


func get_active_fx_kind() -> String:
	return _ts_active_kind


func _should_force_normal_time_scale() -> bool:
	if get_tree() == null:
		return true
	if get_tree().paused:
		return true
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("is_ui_open") and bool(gs.call("is_ui_open")):
		return true
	return false


func _is_combat_tutorial_slowmo_active() -> bool:
	var gs := get_node_or_null("/root/GameState")
	if gs == null:
		return false
	return not str(gs.get("active_tutorial_kind")).is_empty()


func _process(_delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	var real_dt := clampf(float(now_usec - _last_wall_usec) / 1000000.0, 0.0, 0.10)
	_last_wall_usec = now_usec

	# Detect scene changes immediately so Engine.time_scale can NEVER leak across scenes
	var cur_scene_id := 0
	if get_tree() != null and get_tree().current_scene != null:
		cur_scene_id = get_tree().current_scene.get_instance_id()
	if cur_scene_id != _last_scene_id:
		_last_scene_id = cur_scene_id
		reset_time_scale_immediately()
		_clear_fade_ghosts()
		reset_melee_attack_tokens()

	# Pause / Dialogue / Ending / Modal UI ALWAYS forces immediate Engine.time_scale = 1.0
	if _should_force_normal_time_scale():
		if _ts_active or not is_equal_approx(Engine.time_scale, 1.0):
			reset_time_scale_immediately()
		_tick_fade_ghosts(real_dt)
		return

	if _ts_active:
		_ts_elapsed_sec += real_dt
		var total_dur := _ts_hold_sec + _ts_ease_sec
		if _ts_elapsed_sec >= total_dur:
			_ts_active = false
			_ts_priority = 0
			_ts_active_kind = ""
			Engine.time_scale = 0.2 if _is_combat_tutorial_slowmo_active() else 1.0
		elif _ts_elapsed_sec <= _ts_hold_sec:
			Engine.time_scale = _ts_target_scale
		else:
			var ease_t := clampf((_ts_elapsed_sec - _ts_hold_sec) / maxf(0.001, _ts_ease_sec), 0.0, 1.0)
			var smooth_t := ease_t * ease_t * (3.0 - 2.0 * ease_t)
			var target_end := 0.2 if _is_combat_tutorial_slowmo_active() else 1.0
			Engine.time_scale = lerpf(_ts_target_scale, target_end, smooth_t)

	_tick_fade_ghosts(real_dt)


func _start_time_scale_effect(
	kind: String,
	priority: int,
	target_scale: float,
	hold_sec: float,
	ease_sec: float
) -> bool:
	if _should_force_normal_time_scale():
		reset_time_scale_immediately()
		return false
	if _ts_active and priority < _ts_priority:
		return false
	_ts_active = true
	_ts_priority = priority
	_ts_active_kind = kind
	_ts_target_scale = clampf(target_scale, 0.04, 1.0)
	_ts_hold_sec = maxf(0.01, hold_sec)
	_ts_ease_sec = maxf(0.0, ease_sec)
	_ts_elapsed_sec = 0.0
	_last_wall_usec = Time.get_ticks_usec()
	Engine.time_scale = _ts_target_scale
	combat_fx_event.emit(kind, {
		"time_scale": _ts_target_scale,
		"hold_sec": _ts_hold_sec,
		"ease_sec": _ts_ease_sec
	})
	return true


# ==============================================================================
# PUBLIC COMBAT JUICE TRIGGERS
# ==============================================================================

func request_shake(trauma: float, kick_dir: Vector2 = Vector2.ZERO) -> void:
	if not _screen_shake_enabled:
		return
	trauma_shake_requested.emit(clampf(trauma, 0.0, 1.0), kick_dir)


func request_zoom_punch(fov_delta: float, z_delta: float = -0.6, hold_sec: float = 0.14, return_sec: float = 0.42) -> void:
	camera_zoom_punch_requested.emit(
		clampf(fov_delta, -6.0, 0.0),
		clampf(z_delta, -1.0, 0.0),
		maxf(0.02, hold_sec),
		clampf(return_sec, 0.20, 0.75)
	)


func trigger_melee_hitstop(heavy: bool = false) -> void:
	if heavy:
		_start_time_scale_effect("melee_hitstop_heavy", PRIORITY_MELEE, 0.07, MELEE_HEAVY_HOLD_SEC, MELEE_HEAVY_EASE_SEC)
	else:
		_start_time_scale_effect("melee_hitstop", PRIORITY_MELEE, MELEE_HITSTOP_SCALE, MELEE_HITSTOP_HOLD_SEC, 0.0)


func trigger_parry_impact(world_pos: Vector3, facing_dir: int = 1, player_pos: Vector3 = Vector3.ZERO) -> void:
	_start_time_scale_effect("parry_hitstop", PRIORITY_PARRY, PARRY_HITSTOP_SCALE, PARRY_HITSTOP_HOLD_SEC, PARRY_HITSTOP_EASE_SEC)
	request_shake(TRAUMA_PERFECT_PARRY, Vector2(float(facing_dir), 0.22))
	request_zoom_punch(-4.2, -0.65, 0.14, 0.40)

	var host := _get_vfx_host()
	if host != null:
		CombatImpactVFX.spawn_shockwave_ring(host, world_pos + Vector3(0.0, 1.12, 0.0), "parry_gold", 2.15, 0.22)
		CombatImpactVFX.spawn_impact_sparks(host, world_pos + Vector3(0.0, 1.12, 0.08), Vector3(float(facing_dir), 0.30, 0.0), CombatImpactVFX.PARRY_GOLD_COLOR, 18, 1.12)
		var arc_origin := (player_pos if player_pos != Vector3.ZERO else world_pos - Vector3(float(facing_dir) * 0.65, 0.0, 0.0)) + Vector3(0.0, 1.08, 0.06)
		SlashArcVFX.spawn_slash_arc(host, arc_origin, facing_dir, 2, true)


func trigger_encounter_finisher(world_pos: Vector3, facing_dir: int = 1) -> void:
	_start_time_scale_effect("encounter_finisher", PRIORITY_ENCOUNTER_FINISHER, ENCOUNTER_FINISHER_SCALE, ENCOUNTER_FINISHER_HOLD_SEC, ENCOUNTER_FINISHER_EASE_SEC)
	request_shake(0.28, Vector2(float(facing_dir), 0.16))
	request_zoom_punch(-3.8, -0.55, 0.26, 0.42)

	var host := _get_vfx_host()
	if host != null:
		CombatImpactVFX.spawn_impact_sparks(host, world_pos + Vector3(0.0, 1.05, 0.10), Vector3(float(facing_dir), 0.45, 0.0), CombatImpactVFX.CYAN_SPARK_COLOR, 18, 1.18)


func trigger_boss_finisher(world_pos: Vector3, boss_name: String = "") -> void:
	_start_time_scale_effect("boss_finisher", PRIORITY_BOSS_FINISHER, BOSS_FINISHER_SCALE, BOSS_FINISHER_HOLD_SEC, BOSS_FINISHER_EASE_SEC)
	request_shake(TRAUMA_BOSS_FINISHER, Vector2(0.0, -0.35))
	request_zoom_punch(-5.8, -0.92, 0.50, 0.62)

	var host := _get_vfx_host()
	if host != null:
		CombatImpactVFX.spawn_shockwave_ring(host, world_pos + Vector3(0.0, 1.25, 0.0), "finisher_burst", 3.25, 0.30)
		CombatImpactVFX.spawn_impact_sparks(host, world_pos + Vector3(0.0, 1.25, 0.12), Vector3(0.0, 0.75, 0.0), CombatImpactVFX.PARRY_GOLD_COLOR, 26, 1.32)
	combat_fx_event.emit("boss_finisher_detail", {"boss_name": boss_name})


func check_and_trigger_enemy_defeat_finisher(defeated_enemy: Node3D, is_boss: bool = false, boss_name: String = "") -> bool:
	if defeated_enemy == null or not is_instance_valid(defeated_enemy):
		return false
	if _should_force_normal_time_scale():
		return false
	if is_boss:
		trigger_boss_finisher(defeated_enemy.global_position, boss_name)
		return true

	# Don't override an active boss finisher (e.g. shield drones auto-dying when Director Vex dies)
	if _ts_active and _ts_priority >= PRIORITY_BOSS_FINISHER:
		return false

	if has_other_aggroed_enemies_within(defeated_enemy.global_position, ENCOUNTER_FINISHER_RADIUS_M, defeated_enemy):
		return false

	var facing_dir := 1
	if get_tree() != null:
		var p := get_tree().get_first_node_in_group("player") as Node3D
		if p != null and is_instance_valid(p):
			facing_dir = 1 if defeated_enemy.global_position.x >= p.global_position.x else -1
	trigger_encounter_finisher(defeated_enemy.global_position, facing_dir)
	return true


func has_other_aggroed_enemies_within(origin: Vector3, radius: float = ENCOUNTER_FINISHER_RADIUS_M, exclude: Node3D = null) -> bool:
	if get_tree() == null:
		return false
	for node in get_tree().get_nodes_in_group("enemies"):
		var en := node as Node3D
		if en == null or not is_instance_valid(en) or en == exclude:
			continue
		if en.has_method("is_alive") and not bool(en.call("is_alive")):
			continue
		if absf(en.global_position.y - origin.y) > 4.8:
			continue
		if en.global_position.distance_to(origin) > radius:
			continue
		var st: Variant = en.get("state")
		if st is int and int(st) != EnemyBase.AIState.PATROL and int(st) != EnemyBase.AIState.DEAD:
			return true
	return false


func spawn_melee_slash_arc(
	world_pos: Vector3,
	facing_dir: int,
	combo_step: int,
	parry_riposte: bool = false,
	custom_tint: Color = Color(0.0, 0.0, 0.0, 0.0),
	custom_scale: float = 0.0,
	style: String = "slash"
) -> SlashArcVFX:
	var host := _get_vfx_host()
	if host == null:
		return null
	return SlashArcVFX.spawn_slash_arc(host, world_pos, facing_dir, combo_step, parry_riposte, custom_tint, custom_scale, style)


func spawn_impact_sparks(world_pos: Vector3, hit_dir: Vector3, tint: Color, count: int = 12, speed_scale: float = 1.0) -> CombatImpactVFX:
	var host := _get_vfx_host()
	if host == null:
		return null
	return CombatImpactVFX.spawn_impact_sparks(host, world_pos, hit_dir, tint, count, speed_scale)


func spawn_shockwave_ring(world_pos: Vector3, style: String = "parry_gold", max_radius: float = 2.15, duration: float = 0.22) -> CombatImpactVFX:
	var host := _get_vfx_host()
	if host == null:
		return null
	return CombatImpactVFX.spawn_shockwave_ring(host, world_pos, style, max_radius, duration)


var _ghost_shader: Shader = null
var _amber_ghost_shader: Shader = null


func create_cyan_afterimage_material(tex: Texture2D, start_alpha: float = 0.42) -> ShaderMaterial:
	if _ghost_shader == null:
		_ghost_shader = Shader.new()
		_ghost_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D sprite_tex : source_color, filter_nearest;
uniform float ghost_alpha = 0.42;
void fragment() {
	vec4 tex = texture(sprite_tex, UV);
	if (tex.a < 0.1) discard;
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(vec3(0.14, 0.72, 0.94), vec3(0.76, 0.98, 1.0), clamp(lum * 1.15 + 0.12, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = tex.a * ghost_alpha;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = _ghost_shader
	mat.set_shader_parameter("sprite_tex", tex)
	mat.set_shader_parameter("ghost_alpha", clampf(start_alpha, 0.0, 1.0))
	return mat


func create_amber_afterimage_material(tex: Texture2D, start_alpha: float = 0.46) -> ShaderMaterial:
	if _amber_ghost_shader == null:
		_amber_ghost_shader = Shader.new()
		_amber_ghost_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D sprite_tex : source_color, filter_nearest;
uniform float ghost_alpha = 0.46;
void fragment() {
	vec4 tex = texture(sprite_tex, UV);
	if (tex.a < 0.1) discard;
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(vec3(0.90, 0.54, 0.12), vec3(1.0, 0.90, 0.56), clamp(lum * 1.15 + 0.12, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = tex.a * ghost_alpha;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = _amber_ghost_shader
	mat.set_shader_parameter("sprite_tex", tex)
	mat.set_shader_parameter("ghost_alpha", clampf(start_alpha, 0.0, 1.0))
	return mat


# ==============================================================================
# PHASE 11B: GROUP MELEE ATTACK TOKEN COORDINATOR
# ==============================================================================

func _prune_melee_attack_tokens() -> void:
	if _melee_attack_tokens.is_empty():
		return
	var now_usec := Time.get_ticks_usec()
	var max_age_usec := int(MELEE_TOKEN_MAX_HOLD_SEC * 1000000.0)
	var stale: Array = []
	for eid in _melee_attack_tokens.keys():
		var entry: Dictionary = _melee_attack_tokens[eid]
		var en := entry.get("node") as Node
		var age_usec := now_usec - int(entry.get("granted_usec", 0))
		if en == null or not is_instance_valid(en) or age_usec > max_age_usec:
			stale.append(eid)
			continue
		if en.has_method("is_alive") and not bool(en.call("is_alive")):
			stale.append(eid)
			continue
		var st: Variant = en.get("state")
		if st is int and (int(st) == EnemyBase.AIState.STUNNED or int(st) == EnemyBase.AIState.DEAD or int(st) == EnemyBase.AIState.PATROL):
			stale.append(eid)
	for eid in stale:
		_melee_attack_tokens.erase(eid)


func request_melee_attack_token(enemy: Node, is_heavy: bool = false) -> bool:
	if enemy == null or not is_instance_valid(enemy):
		return false
	_prune_melee_attack_tokens()
	var eid := enemy.get_instance_id()
	if _melee_attack_tokens.has(eid):
		_melee_attack_tokens[eid]["heavy"] = is_heavy
		_melee_attack_tokens[eid]["granted_usec"] = Time.get_ticks_usec()
		return true

	var now_usec := Time.get_ticks_usec()
	if _melee_attack_tokens.size() >= MAX_MELEE_ATTACK_TOKENS:
		return false
	if is_heavy and get_active_heavy_token_count() >= MAX_HEAVY_ATTACK_TOKENS:
		return false
	if _last_melee_token_usec > 0 and not _melee_attack_tokens.is_empty():
		var since_last := float(now_usec - _last_melee_token_usec) / 1000000.0
		if since_last < MELEE_TOKEN_STAGGER_SEC:
			return false

	_melee_attack_tokens[eid] = {
		"node": enemy,
		"heavy": is_heavy,
		"granted_usec": now_usec
	}
	_last_melee_token_usec = now_usec
	return true


func release_melee_attack_token(enemy: Node) -> void:
	if enemy == null:
		return
	_melee_attack_tokens.erase(enemy.get_instance_id())


func has_melee_attack_token(enemy: Node) -> bool:
	if enemy == null:
		return false
	_prune_melee_attack_tokens()
	return _melee_attack_tokens.has(enemy.get_instance_id())


func get_active_melee_token_count() -> int:
	_prune_melee_attack_tokens()
	return _melee_attack_tokens.size()


func get_active_heavy_token_count() -> int:
	_prune_melee_attack_tokens()
	var ct := 0
	for entry in _melee_attack_tokens.values():
		if bool((entry as Dictionary).get("heavy", false)):
			ct += 1
	return ct


func reset_melee_attack_tokens() -> void:
	_melee_attack_tokens.clear()
	_last_melee_token_usec = 0


func register_fade_ghost(ghost: Sprite3D, start_alpha: float = 0.42, duration: float = 0.22) -> void:
	if ghost == null or not is_instance_valid(ghost):
		return
	_fade_ghosts.append({
		"node": ghost,
		"mat": ghost.material_override as ShaderMaterial,
		"age": 0.0,
		"life": maxf(0.05, duration),
		"start_alpha": clampf(start_alpha, 0.0, 1.0),
	})


func _tick_fade_ghosts(real_dt: float) -> void:
	if _fade_ghosts.is_empty():
		return
	var i := _fade_ghosts.size() - 1
	while i >= 0:
		var item: Dictionary = _fade_ghosts[i]
		var ghost := item.get("node") as Sprite3D
		var mat := item.get("mat") as ShaderMaterial
		var age := float(item.get("age", 0.0)) + real_dt
		var life := float(item.get("life", 0.22))
		item["age"] = age
		if ghost == null or not is_instance_valid(ghost) or age >= life:
			if ghost != null and is_instance_valid(ghost):
				ghost.queue_free()
			_fade_ghosts.remove_at(i)
		else:
			var t := clampf(age / life, 0.0, 1.0)
			var cur_a := float(item.get("start_alpha", 0.42)) * (1.0 - t)
			ghost.modulate.a = cur_a
			if mat != null:
				mat.set_shader_parameter("ghost_alpha", cur_a)
		i -= 1


func _clear_fade_ghosts() -> void:
	for item in _fade_ghosts:
		var ghost := item.get("node") as Sprite3D
		if ghost != null and is_instance_valid(ghost):
			ghost.queue_free()
	_fade_ghosts.clear()


func _get_vfx_host() -> Node:
	if get_tree() == null:
		return null
	if get_tree().current_scene != null:
		return get_tree().current_scene
	return get_tree().root
