class_name MobileControlsLayer
extends CanvasLayer

## Standalone, non-invasive SHADOW Series pixel-art multi-touch overlay for SECTOR ZERO
## mobile builds and desktop --simulate-mobile-profile testing (target: Galaxy A54 2340x1080).
##
## Features:
## - Bottom-left floating-in-zone SHADOW pixel-art Virtual Joystick with full 4-way / 8-way
##   2.5D depth movement (move_left/move_right + move_depth_in/move_depth_out everywhere,
##   covering open street/rooftop/safehouse depth navigation AND ladder climbing).
## - Right-side fixed combat cluster (JUMP, ATK, DASH, PARRY) + dedicated non-shifting
##   contextual slots (INTERACT [E] with 0.22s grace & dynamic short label, HACK [Q] with
##   0.22s grace, SWING/LAUNCH [F], FIRE [F] sidearm, BLITZ [C] companion, STIM heal) +
##   top-right compact pills (CAM, PDA, Pause), all themed with SHADOW Series border 4.png
##   chamfered pixel frames and crisp Nearest-filtered pixel icons.
## - Zero-regression desktop guarantee: completely hidden & disabled when
##   MobileRuntimeProfile.is_mobile_platform() is false.

const JOY_IDLE_ALPHA: float = 0.62
const JOY_ACTIVE_ALPHA: float = 0.94
const IDLE_ALPHA: float = 0.66
const PILL_IDLE_ALPHA: float = 0.78
const PRESSED_ALPHA: float = 0.96
const CONTEXT_TWEEN_SEC: float = 0.11
const SWING_GRACE_SEC: float = 0.22
const INTERACT_GRACE_SEC: float = 0.22
const HACK_GRACE_SEC: float = 0.22
const PROXIMITY_FALLBACK_INTERVAL: float = 0.12

const JOY_DEADZONE_X: float = 0.18
const JOY_DEADZONE_Y: float = 0.24
const JOY_BASE_PX: int = 54
const JOY_KNOB_PX: int = 22

# SHADOW Series palette (sampled directly from border 1..4.png #8ac6c8) + subtle icon semantics
const COL_SHADOW_BORDER := ShadowUITheme.PAL_BORDER_PACK
const COL_SHADOW_BRIGHT := ShadowUITheme.PAL_BORDER_BRIGHT
const COL_SHADOW_PRESSED := ShadowUITheme.PAL_BORDER_PRESSED
const COL_SHADOW_DIM := ShadowUITheme.PAL_BORDER_DIM
const COL_SHADOW_BG := Color(0.048, 0.070, 0.082, 0.86)
const COL_SHADOW_BG_PRESSED := Color(0.135, 0.205, 0.228, 0.96)
const COL_SHADOW_INNER := Color(0.125, 0.195, 0.215, 0.92)
const COL_TEXT_MAIN := ShadowUITheme.PAL_TEXT_MAIN

# Subtle crisp icon accents
const COL_ACCENT_TEAL := Color("#8ac6c8")
const COL_ACCENT_MINT := Color("#c6f6f6")
const COL_ACCENT_AMBER := Color("#e8b85a")
const COL_ACCENT_CORAL := Color("#e87b86")
const COL_ACCENT_GOLD := Color("#ffe066")
const COL_ACCENT_GREEN := Color("#66e6a8")

var _active_mobile: bool = false
var _simulated_mobile: bool = false

var _gameplay_root: Control
var _top_pills_root: Control
var _cutscene_fade_tween: Tween = null

# --- VIRTUAL JOYSTICK STATE ---
var _joy_zone: Control
var _joy_zone_rect: Rect2 = Rect2()
var _joy_origin_bounds: Rect2 = Rect2()
var _joy_rest_center: Vector2 = Vector2(130.0, 580.0)
var _joy_origin: Vector2 = Vector2(130.0, 580.0)
var _joy_max_radius: float = 52.0
var _joy_scale: float = 1.0
var _joy_vec: Vector2 = Vector2.ZERO          # Normalized [-1..1] tilt vector
var _joy_touch_idx: int = -1                  # Active finger ID (-1 = released)
var _joy_mouse_active: bool = false           # Mouse drag under --simulate-mobile-profile
var _joy_sim_forced: bool = false             # Programmatic E2E joystick tilt

var _joy_root: Node2D
var _joy_base_sprite: Sprite2D
var _joy_knob_sprite: Sprite2D
var _joy_tether_dots: Array[ColorRect] = []
var _joy_dir_indicators: Dictionary = {}      # "left"/"right"/"up"/"down" -> Sprite2D
var _joy_climb_badge: Label

var _joy_held_actions: Dictionary = {
	"move_left": false,
	"move_right": false,
	"move_depth_in": false,
	"move_depth_out": false,
}

# --- RIGHT-SIDE & TOP-RIGHT BUTTONS ---
# id -> Dictionary {container, button, stopper, label, base_size, action, contextual, visible_target, tween}
var _buttons: Dictionary = {}

# Player & contextual tracking
var _player_ref: Node3D = null
var _swing_grace_timer: float = 0.0
var _swing_latched_visual: bool = false
var _interact_grace_timer: float = 0.0
var _hack_grace_timer: float = 0.0
var _proximity_fallback_timer: float = 0.0
var _cached_fallback_inter_prompt: String = ""
var _cached_fallback_hack_prompt: String = ""

var _last_interact_prompt: String = ""
var _last_hack_prompt: String = ""
var _interact_label_text: String = "USE"
var _ladder_near_active: bool = false
var _climb_can_up: bool = true
var _climb_can_down: bool = true

# Track mouse/E2E simulated presses (ONLY used under --simulate-mobile-profile)
var _sim_pressed_ids: Dictionary = {}

# Cached crisp pixel-art textures
var _tex_cache: Dictionary = {}


func _ready() -> void:
	layer = 18
	process_mode = Node.PROCESS_MODE_ALWAYS

	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	_active_mobile = mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform"))
	_simulated_mobile = mrp != null and bool(mrp.get("is_simulated_mobile"))

	# Strict 100% desktop parity: completely invisible, zero CPU, zero input interception.
	if not _active_mobile:
		visible = false
		set_process(false)
		set_physics_process(false)
		set_process_input(false)
		set_process_unhandled_input(false)
		return

	_build_overlay()
	_connect_signals()
	_relayout()
	_sync_modal_visibility()


func _exit_tree() -> void:
	_release_all_actions()


func _connect_signals() -> void:
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	if mrp != null and mrp.has_signal("safe_area_changed") and not mrp.is_connected("safe_area_changed", _on_safe_area_changed):
		mrp.connect("safe_area_changed", _on_safe_area_changed)

	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_relayout):
		vp.size_changed.connect(_relayout)

	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_signal("ui_modal_state_changed") and not gs.is_connected("ui_modal_state_changed", _on_modal_state_changed):
		gs.connect("ui_modal_state_changed", _on_modal_state_changed)


func _on_safe_area_changed(_margins: Dictionary) -> void:
	_relayout()


func _on_modal_state_changed(_is_open: bool) -> void:
	_sync_modal_visibility()


func _sync_modal_visibility() -> void:
	if not _active_mobile:
		return
	var gs := get_node_or_null("/root/GameState")
	var modal_open := gs != null and gs.has_method("is_ui_open") and bool(gs.call("is_ui_open"))
	var show_gameplay := not modal_open
	if not show_gameplay:
		if _cutscene_fade_tween != null and is_instance_valid(_cutscene_fade_tween):
			_cutscene_fade_tween.kill()
			_cutscene_fade_tween = null
		_release_all_actions()
	if _gameplay_root != null:
		_gameplay_root.visible = show_gameplay
		if show_gameplay and (_cutscene_fade_tween == null or not is_instance_valid(_cutscene_fade_tween)):
			_gameplay_root.modulate.a = 1.0
	if _top_pills_root != null:
		_top_pills_root.visible = show_gameplay
		if show_gameplay and (_cutscene_fade_tween == null or not is_instance_valid(_cutscene_fade_tween)):
			_top_pills_root.modulate.a = 1.0
	visible = show_gameplay


func fade_in_from_cutscene(duration: float = 0.45) -> void:
	if not _active_mobile:
		return
	_sync_modal_visibility()
	if not visible:
		return
	if _cutscene_fade_tween != null and is_instance_valid(_cutscene_fade_tween):
		_cutscene_fade_tween.kill()
	var dur := maxf(0.05, duration)
	_cutscene_fade_tween = create_tween()
	_cutscene_fade_tween.set_parallel(true)
	if _gameplay_root != null:
		_gameplay_root.modulate.a = 0.0
		_cutscene_fade_tween.tween_property(_gameplay_root, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _top_pills_root != null:
		_top_pills_root.modulate.a = 0.0
		_cutscene_fade_tween.tween_property(_top_pills_root, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _input(event: InputEvent) -> void:
	if not _active_mobile or not visible:
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _joy_touch_idx == -1 and _is_point_in_joystick_zone(st.position):
				_begin_joystick_touch(st.index, st.position)
				get_viewport().set_input_as_handled()
		else:
			if st.index == _joy_touch_idx:
				_end_joystick_touch()
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _joy_touch_idx:
			_update_joystick_pointer(sd.position)
			get_viewport().set_input_as_handled()
	elif _simulated_mobile and _joy_mouse_active:
		if event is InputEventMouseMotion:
			_update_joystick_pointer((event as InputEventMouseMotion).position)
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
				_joy_mouse_active = false
				_end_joystick_touch()
				get_viewport().set_input_as_handled()


func _is_point_in_joystick_zone(pos: Vector2) -> bool:
	if not _joy_zone_rect.has_point(pos):
		return false
	for btn_id in _buttons.keys():
		if is_button_visible(btn_id):
			var r := get_button_rect(btn_id)
			if r.has_point(pos):
				return false
	return true


func _begin_joystick_touch(finger_idx: int, pos: Vector2) -> void:
	_joy_touch_idx = finger_idx
	_joy_sim_forced = false
	_joy_origin = Vector2(
		clampf(pos.x, _joy_origin_bounds.position.x, _joy_origin_bounds.end.x),
		clampf(pos.y, _joy_origin_bounds.position.y, _joy_origin_bounds.end.y)
	)
	_update_joystick_pointer(pos)


func _update_joystick_pointer(pos: Vector2) -> void:
	var delta_vec := pos - _joy_origin
	var max_r := maxf(18.0, _joy_max_radius)
	var dist := delta_vec.length()
	if dist > max_r:
		delta_vec = delta_vec * (max_r / dist)
	_joy_vec = delta_vec / max_r
	_apply_joystick_actions()
	_update_joystick_visuals(0.0, true)


func _end_joystick_touch() -> void:
	_joy_touch_idx = -1
	_joy_mouse_active = false
	_joy_sim_forced = false
	_joy_vec = Vector2.ZERO
	_release_joystick_actions()


func _apply_joystick_actions() -> void:
	# Full 2.5D 4-way / 8-way movement EVERYWHERE (open street, safehouse, rooftop,
	# pier, interiors, AND ladders — no ladder-only gate!).
	var active := (_joy_touch_idx != -1) or _joy_mouse_active or _joy_sim_forced
	var want_left := active and _joy_vec.x <= -JOY_DEADZONE_X
	var want_right := active and _joy_vec.x >= JOY_DEADZONE_X
	var want_up := active and _joy_vec.y <= -JOY_DEADZONE_Y
	var want_down := active and _joy_vec.y >= JOY_DEADZONE_Y

	_set_joystick_action_state("move_left", want_left)
	_set_joystick_action_state("move_right", want_right)
	_set_joystick_action_state("move_depth_in", want_up)
	_set_joystick_action_state("move_depth_out", want_down)


func _set_joystick_action_state(action_name: String, pressed: bool) -> void:
	if action_name.is_empty() or not InputMap.has_action(action_name):
		return
	var prev := bool(_joy_held_actions.get(action_name, false))
	if prev == pressed:
		if pressed and not Input.is_action_pressed(action_name):
			Input.action_press(action_name, 1.0)
		return
	_joy_held_actions[action_name] = pressed
	if pressed:
		Input.action_press(action_name, 1.0)
	else:
		Input.action_release(action_name)


func _release_joystick_actions() -> void:
	for act in ["move_left", "move_right", "move_depth_in", "move_depth_out"]:
		if bool(_joy_held_actions.get(act, false)) or Input.is_action_pressed(act):
			_joy_held_actions[act] = false
			if InputMap.has_action(act):
				Input.action_release(act)


func _process(delta: float) -> void:
	if not _active_mobile:
		return

	var gs := get_node_or_null("/root/GameState")
	var modal_open := gs != null and gs.has_method("is_ui_open") and bool(gs.call("is_ui_open"))
	if modal_open:
		if visible:
			_sync_modal_visibility()
		return
	elif not visible:
		_sync_modal_visibility()

	_ensure_player_bound()
	_update_contextual_states(delta)
	_apply_joystick_actions()
	_update_joystick_visuals(delta, false)
	_sync_pressed_visuals()


func _ensure_player_bound() -> void:
	if _player_ref != null and is_instance_valid(_player_ref):
		return
	_player_ref = null
	_last_interact_prompt = ""
	_last_hack_prompt = ""
	_cached_fallback_inter_prompt = ""
	_cached_fallback_hack_prompt = ""
	var tree := get_tree()
	if tree == null:
		return
	var p := tree.get_first_node_in_group("player") as Node3D
	if p != null and is_instance_valid(p):
		_player_ref = p
		if p.has_signal("nearby_prompts_changed") and not p.is_connected("nearby_prompts_changed", _on_player_prompts_changed):
			p.connect("nearby_prompts_changed", _on_player_prompts_changed)


func sync_world_prompts(inter_prompt: String, hack_prompt: String) -> void:
	_last_interact_prompt = inter_prompt
	_last_hack_prompt = hack_prompt


func _on_player_prompts_changed(inter_prompt: String, hack_prompt: String) -> void:
	_last_interact_prompt = inter_prompt
	_last_hack_prompt = hack_prompt


func _is_e_interact_prompt(prompt: String) -> bool:
	if prompt.is_empty():
		return false
	var up := prompt.to_upper()
	# Pure joystick climb prompts ("[W] CLIMB", "[W/S] CLIMB", "[S] CLIMB DOWN") are driven
	# directly by the 4-way joystick, whereas "[E / S] DESCEND" or "[E] ..." fire interact.
	if up.contains("[E"):
		return true
	if up.contains("[W") or up.contains("[S]"):
		return false
	return true


func _update_contextual_states(delta: float) -> void:
	if _player_ref == null or not is_instance_valid(_player_ref):
		_swing_grace_timer = 0.0
		_interact_grace_timer = 0.0
		_hack_grace_timer = 0.0
		_ladder_near_active = false
		_set_contextual_visible("swing", false)
		_set_contextual_visible("interact", false)
		_set_contextual_visible("hack", false)
		_set_contextual_visible("shoot", false)
		_set_contextual_visible("blitz", false)
		_set_contextual_visible("stim", false)
		return

	# 1. SWING contextual slot (with 0.22s grace window after leaving anchor range)
	var is_swinging := _player_ref.has_method("is_swinging") and bool(_player_ref.call("is_swinging"))
	var locked_anchor: Node3D = null
	if _player_ref.has_method("get_locked_swing_anchor"):
		locked_anchor = _player_ref.call("get_locked_swing_anchor") as Node3D
	var in_swing_ctx := is_swinging or (locked_anchor != null and is_instance_valid(locked_anchor))
	if in_swing_ctx:
		_swing_grace_timer = SWING_GRACE_SEC
	else:
		_swing_grace_timer = maxf(0.0, _swing_grace_timer - delta)

	var show_swing := _swing_grace_timer > 0.0
	_set_contextual_visible("swing", show_swing)
	if show_swing and _swing_latched_visual != is_swinging:
		_swing_latched_visual = is_swinging
		var swing_entry: Dictionary = _buttons.get("swing", {})
		var lbl := swing_entry.get("label") as Label
		if lbl != null:
			lbl.text = "LAUNCH" if is_swinging else "SWING"
			lbl.add_theme_color_override("font_color", COL_ACCENT_AMBER if is_swinging else COL_ACCENT_MINT)

	# 2. LADDER indicator badge (visual cue only — joystick vertical axis is ALWAYS active!)
	var climbing := _player_ref.has_method("is_climbing") and bool(_player_ref.call("is_climbing"))
	var active_ladder: Node3D = null
	if climbing and _player_ref.has_method("get_climbing_ladder"):
		active_ladder = _player_ref.call("get_climbing_ladder") as Node3D
	if active_ladder == null:
		var near_lad = _player_ref.get("_nearby_ladder")
		if near_lad is Node3D and is_instance_valid(near_lad):
			active_ladder = near_lad as Node3D

	_ladder_near_active = active_ladder != null and is_instance_valid(active_ladder)
	if _ladder_near_active:
		_climb_can_up = true
		_climb_can_down = true
		if active_ladder.has_method("can_climb_up"):
			_climb_can_up = bool(active_ladder.call("can_climb_up", _player_ref.global_position))
		if active_ladder.has_method("can_climb_down"):
			_climb_can_down = bool(active_ladder.call("can_climb_down", _player_ref.global_position))
	else:
		_climb_can_up = true
		_climb_can_down = true

	# 3. INTERACT [E] contextual slot — wired directly to authoritative prompt state + proximity fallback + 0.22s grace
	var nearest_inter = _player_ref.get("_nearest_interactable")
	var has_inter_node := nearest_inter is Node3D and is_instance_valid(nearest_inter)
	var nearest_hack = _player_ref.get("_nearest_hackable")
	var has_hack_node := nearest_hack is Node3D and is_instance_valid(nearest_hack)
	var on_shaft_top := false
	if not climbing and active_ladder != null and bool(active_ladder.get("is_shaft")):
		var top_y := float(active_ladder.get("top_y"))
		if _player_ref.global_position.y >= (top_y - 0.55) and _climb_can_down:
			on_shaft_top = true

	var raw_inter_prompt := ""
	if has_inter_node and nearest_inter.has_method("get_prompt_text"):
		raw_inter_prompt = str(nearest_inter.call("get_prompt_text"))
	elif on_shaft_top:
		raw_inter_prompt = _last_interact_prompt if not _last_interact_prompt.is_empty() else "[E] DESCEND HATCH"
	elif _is_e_interact_prompt(_last_interact_prompt):
		raw_inter_prompt = _last_interact_prompt

	var raw_hack_prompt := ""
	if has_hack_node and nearest_hack.has_method("get_hack_prompt_text"):
		raw_hack_prompt = str(nearest_hack.call("get_hack_prompt_text"))
	elif not _last_hack_prompt.is_empty():
		raw_hack_prompt = _last_hack_prompt

	# Throttled proximity fallback scan ONLY when authoritative prompts are empty (zero per-frame tree scan!)
	if raw_inter_prompt.is_empty() or raw_hack_prompt.is_empty():
		_proximity_fallback_timer -= delta
		if _proximity_fallback_timer <= 0.0:
			_proximity_fallback_timer = PROXIMITY_FALLBACK_INTERVAL
			if raw_inter_prompt.is_empty():
				_cached_fallback_inter_prompt = _scan_interactable_proximity_fallback(_player_ref.global_position)
			else:
				_cached_fallback_inter_prompt = ""
			if raw_hack_prompt.is_empty():
				_cached_fallback_hack_prompt = _scan_hackable_proximity_fallback(_player_ref.global_position)
			else:
				_cached_fallback_hack_prompt = ""
		if raw_inter_prompt.is_empty() and not _cached_fallback_inter_prompt.is_empty():
			raw_inter_prompt = _cached_fallback_inter_prompt
		if raw_hack_prompt.is_empty() and not _cached_fallback_hack_prompt.is_empty():
			raw_hack_prompt = _cached_fallback_hack_prompt
	else:
		_cached_fallback_inter_prompt = ""
		_cached_fallback_hack_prompt = ""

	var has_inter_now := has_inter_node or on_shaft_top or not raw_inter_prompt.is_empty()
	if has_inter_now:
		_interact_grace_timer = INTERACT_GRACE_SEC
		var short_lbl := _derive_interact_label(raw_inter_prompt)
		if short_lbl != _interact_label_text:
			_interact_label_text = short_lbl
			_update_interact_button_label(short_lbl)
	else:
		_interact_grace_timer = maxf(0.0, _interact_grace_timer - delta)

	_set_contextual_visible("interact", _interact_grace_timer > 0.0)

	# 4. DEDICATED NON-SHIFTING HACK [Q] contextual slot (never conflicts with INTERACT [E]!)
	var has_hack_now := has_hack_node or not raw_hack_prompt.is_empty()
	if has_hack_now:
		_hack_grace_timer = HACK_GRACE_SEC
	else:
		_hack_grace_timer = maxf(0.0, _hack_grace_timer - delta)
	_set_contextual_visible("hack", _hack_grace_timer > 0.0)

	# 5. CONTEXTUAL SIDEARM FIRE [F] (visible whenever sidearm is fully charged >= 100% and not swinging)
	var gs := get_node_or_null("/root/GameState")
	var sidearm_ready := gs != null and float(gs.get("sidearm_energy")) >= 100.0 and not show_swing
	_set_contextual_visible("shoot", sidearm_ready)

	# 6. CONTEXTUAL COMPANION BLITZ [C] (visible whenever Kairo is recruited and actively following)
	var blitz_ready := gs != null and bool(gs.get("companion_kairo_recruited")) and bool(gs.get("companion_kairo_following"))
	_set_contextual_visible("blitz", blitz_ready)

	# 7. CONTEXTUAL MED-STIM HEAL (visible whenever player has stims and is below full HP)
	var stim_ready := gs != null and int(gs.get("med_stims")) > 0 and float(gs.get("hp")) < (float(gs.get("max_hp")) - 0.5)
	_set_contextual_visible("stim", stim_ready)


func _scan_interactable_proximity_fallback(p_pos: Vector3) -> String:
	var tree := get_tree()
	if tree == null:
		return ""
	var best_d := 2.65
	var best_prompt := ""
	for node in tree.get_nodes_in_group("interactables"):
		var n3 := node as Node3D
		if n3 == null or not is_instance_valid(n3):
			continue
		var t_pos := n3.global_position
		if n3.has_method("get_interaction_world_pos"):
			t_pos = n3.call("get_interaction_world_pos")
		if absf(t_pos.y - p_pos.y) >= 3.0 or absf(t_pos.z - p_pos.z) > 2.2:
			continue
		var d := Vector2(t_pos.x - p_pos.x, t_pos.y - p_pos.y).length()
		if d < best_d and n3.has_method("get_prompt_text"):
			var pt := str(n3.call("get_prompt_text"))
			if not pt.is_empty():
				best_d = d
				best_prompt = pt
	return best_prompt


func _scan_hackable_proximity_fallback(p_pos: Vector3) -> String:
	var tree := get_tree()
	if tree == null:
		return ""
	var best_d := 6.0
	var best_prompt := ""
	for node in tree.get_nodes_in_group("hackables"):
		var n3 := node as Node3D
		if n3 == null or not is_instance_valid(n3):
			continue
		var t_pos := n3.global_position
		if absf(t_pos.y - p_pos.y) >= 3.0:
			continue
		var d := Vector2(t_pos.x - p_pos.x, t_pos.y - p_pos.y).length()
		if d < best_d and n3.has_method("get_hack_prompt_text"):
			var ht := str(n3.call("get_hack_prompt_text"))
			if not ht.is_empty():
				best_d = d
				best_prompt = ht
	return best_prompt


func _derive_interact_label(prompt: String) -> String:
	var up := prompt.to_upper()
	if up.contains("SPIRE LIFT") or up.contains("ELEVATOR") or up.contains("HOIST") or up.contains("LIFT"):
		return "LIFT"
	if up.contains("METRO") or up.contains("TRANSIT"):
		return "METRO"
	if up.contains("WARDROBE") or up.contains("MIRROR"):
		return "WARDROBE"
	if up.contains("CUSTOM") or up.contains("DESIGN"):
		return "CUSTOM"
	if up.contains("BUILD "):
		return "BUILD"
	if up.contains("RIPPERDOC") or up.contains("WORKBENCH") or up.contains("GENERATOR") or up.contains("TURRET") or up.contains("SAFEHOUSE"):
		return "HUB"
	if up.contains("TALK") or up.contains("SPEAK") or up.contains("ASK TO FOLLOW") or up.contains("TELL TO WAIT") or up.contains("ROURKE") or up.contains("NYX") or up.contains("LYRA") or up.contains("KAEL") or up.contains("MARA") or up.contains("VANCE") or up.contains("SORA") or up.contains("KAIRO") or up.contains("ELENA") or up.contains("HOLLIS"):
		return "TALK"
	if up.contains("SABOTAGE") or up.contains("SIPHON") or up.contains("RELAY"):
		return "RELAY"
	if up.contains("EXIT"):
		return "EXIT"
	if up.contains("ENTER") or up.contains("PORTAL") or up.contains("GATE") or up.contains("SKY-GATE"):
		return "ENTER"
	if up.contains("OPEN ") or up.contains("DOOR"):
		return "OPEN"
	if up.contains("DESCEND") or up.contains("HATCH"):
		return "DESCEND"
	if up.contains("PUSH"):
		return "PUSH"
	if up.contains("OVERRIDE") or up.contains("MAINFRAME") or up.contains("TERMINAL") or up.contains("CONSOLE") or up.contains("READ LOG"):
		return "TERMINAL"
	if up.contains("LOOT") or up.contains("SALVAGE") or up.contains("CRATE") or up.contains("RECOVER") or up.contains("EXTRACT") or up.contains("PICK") or up.contains("TAKE"):
		return "LOOT"
	if up.contains("ALTAR") or up.contains("PLINTH") or up.contains("ATTUNE") or up.contains("ACTIVATE") or up.contains("RESTORE"):
		return "ATTUNE"
	return "USE"


func _update_interact_button_label(label_text: String) -> void:
	var entry: Dictionary = _buttons.get("interact", {})
	if entry.is_empty():
		return
	var lbl := entry.get("label") as Label
	if lbl != null:
		lbl.text = label_text
		lbl.add_theme_color_override("font_color", COL_ACCENT_AMBER)


func _set_contextual_visible(btn_id: String, should_show: bool) -> void:
	var entry: Dictionary = _buttons.get(btn_id, {})
	if entry.is_empty():
		return
	var prev_target := bool(entry.get("visible_target", false))
	if prev_target == should_show:
		return
	entry["visible_target"] = should_show

	var container := entry.get("container") as Node2D
	var tsb := entry.get("button") as TouchScreenButton
	var stopper := entry.get("stopper") as Control
	var old_tw := entry.get("tween") as Tween
	if old_tw != null and is_instance_valid(old_tw):
		old_tw.kill()

	if should_show:
		if container != null:
			container.visible = true
		if tsb != null:
			tsb.visible = true
			tsb.set_process_input(true)
		if stopper != null:
			stopper.visible = true
			stopper.mouse_filter = Control.MOUSE_FILTER_STOP
		var tw := create_tween().set_parallel(true)
		tw.tween_property(container, "modulate:a", 1.0, CONTEXT_TWEEN_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(container, "scale", Vector2.ONE, CONTEXT_TWEEN_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		entry["tween"] = tw
	else:
		var act := str(entry.get("action", ""))
		if not act.is_empty() and (bool(_sim_pressed_ids.get(btn_id, false)) or (tsb != null and tsb.is_pressed())):
			_sim_pressed_ids.erase(btn_id)
			_emit_action_event(act, false)
		if tsb != null:
			tsb.set_process_input(false)
		if stopper != null:
			stopper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tw := create_tween().set_parallel(true)
		tw.tween_property(container, "modulate:a", 0.0, CONTEXT_TWEEN_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(container, "scale", Vector2(0.84, 0.84), CONTEXT_TWEEN_SEC).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(func() -> void:
			if not bool(entry.get("visible_target", false)):
				if container != null:
					container.visible = false
				if stopper != null:
					stopper.visible = false
		)
		entry["tween"] = tw


func _update_joystick_visuals(delta: float, snap_now: bool) -> void:
	if _joy_root == null:
		return
	var is_active := (_joy_touch_idx != -1) or _joy_mouse_active or _joy_sim_forced
	var k := 1.0 if snap_now else (1.0 - exp(-18.0 * delta))

	if not is_active:
		_joy_origin = _joy_origin.lerp(_joy_rest_center, k)

	_joy_root.position = _joy_origin
	var target_alpha := JOY_ACTIVE_ALPHA if is_active else JOY_IDLE_ALPHA
	_joy_root.modulate.a = target_alpha if snap_now else lerpf(_joy_root.modulate.a, target_alpha, k)

	var knob_offset := _joy_vec * _joy_max_radius
	if _joy_knob_sprite != null:
		_joy_knob_sprite.position = knob_offset if snap_now else _joy_knob_sprite.position.lerp(knob_offset, minf(1.0, k * 1.4))
		var knob_tex_key := "joy_knob_active" if is_active else "joy_knob_idle"
		if _tex_cache.has(knob_tex_key):
			_joy_knob_sprite.texture = _tex_cache[knob_tex_key] as Texture2D

	# Crisp pixel tether dots from center to thumbstick puck when tilted
	var offset_cur := _joy_knob_sprite.position if _joy_knob_sprite != null else knob_offset
	var show_tether := is_active and offset_cur.length() > 10.0
	for i in range(_joy_tether_dots.size()):
		var dot := _joy_tether_dots[i]
		dot.visible = show_tether
		if show_tether:
			var frac := float(i + 1) / float(_joy_tether_dots.size() + 1)
			dot.position = offset_cur * frac - dot.size * 0.5
			dot.color = COL_SHADOW_PRESSED if i == _joy_tether_dots.size() - 1 else COL_SHADOW_BORDER

	# All 4 cardinal chevrons ALWAYS visible (full 2.5D depth + horizontal movement everywhere!)
	var left_spr := _joy_dir_indicators.get("left") as Sprite2D
	var right_spr := _joy_dir_indicators.get("right") as Sprite2D
	var up_spr := _joy_dir_indicators.get("up") as Sprite2D
	var down_spr := _joy_dir_indicators.get("down") as Sprite2D

	var idle_pip := Color(0.54, 0.78, 0.79, 0.65)
	if left_spr != null:
		left_spr.visible = true
		var lit_l := bool(_joy_held_actions.get("move_left", false))
		left_spr.modulate = COL_SHADOW_PRESSED if lit_l else idle_pip
	if right_spr != null:
		right_spr.visible = true
		var lit_r := bool(_joy_held_actions.get("move_right", false))
		right_spr.modulate = COL_SHADOW_PRESSED if lit_r else idle_pip
	if up_spr != null:
		up_spr.visible = true
		var lit_u := bool(_joy_held_actions.get("move_depth_in", false))
		if _ladder_near_active:
			up_spr.modulate = COL_ACCENT_AMBER if lit_u else (COL_SHADOW_BRIGHT if _climb_can_up else Color(0.42, 0.55, 0.58, 0.40))
		else:
			up_spr.modulate = COL_SHADOW_PRESSED if lit_u else idle_pip
	if down_spr != null:
		down_spr.visible = true
		var lit_d := bool(_joy_held_actions.get("move_depth_out", false))
		if _ladder_near_active:
			down_spr.modulate = COL_ACCENT_AMBER if lit_d else (COL_SHADOW_BRIGHT if _climb_can_down else Color(0.42, 0.55, 0.58, 0.40))
		else:
			down_spr.modulate = COL_SHADOW_PRESSED if lit_d else idle_pip
	if _joy_climb_badge != null:
		_joy_climb_badge.visible = _ladder_near_active


func _sync_pressed_visuals() -> void:
	for btn_id in _buttons.keys():
		var entry: Dictionary = _buttons[btn_id]
		var container := entry.get("container") as Node2D
		if container == null or not container.visible:
			continue
		var tsb := entry.get("button") as TouchScreenButton
		var pressed := (tsb != null and tsb.is_pressed()) or bool(_sim_pressed_ids.get(btn_id, false))
		var is_top_pill: bool = (btn_id == "cam" or btn_id == "pda" or btn_id == "pause")
		var base_idle := PILL_IDLE_ALPHA if is_top_pill else IDLE_ALPHA
		var target_alpha := PRESSED_ALPHA if pressed else base_idle
		if btn_id == "swing" and _swing_latched_visual and not pressed:
			target_alpha = 0.86
		if tsb != null:
			tsb.modulate.a = target_alpha
		var lbl := entry.get("label") as Label
		if lbl != null:
			lbl.modulate.a = 1.0 if pressed else (0.94 if is_top_pill else 0.92)


func _release_all_actions() -> void:
	_end_joystick_touch()
	for btn_id in _buttons.keys():
		var entry: Dictionary = _buttons[btn_id]
		var act := str(entry.get("action", ""))
		var tsb := entry.get("button") as TouchScreenButton
		if not act.is_empty():
			if bool(_sim_pressed_ids.get(btn_id, false)) or (tsb != null and tsb.is_pressed()):
				_emit_action_event(act, false)
	_sim_pressed_ids.clear()


func _emit_action_event(action_name: String, pressed: bool) -> void:
	if action_name.is_empty() or not InputMap.has_action(action_name):
		return
	var ev := InputEventAction.new()
	ev.action = action_name
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


func _trigger_direct_button_action(btn_id: String) -> void:
	if btn_id == "stim":
		var gs := get_node_or_null("/root/GameState")
		if gs != null and gs.has_method("use_med_stim"):
			gs.call("use_med_stim")


func _build_overlay() -> void:
	_gameplay_root = Control.new()
	_gameplay_root.name = "GameplayTouchRoot"
	_gameplay_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gameplay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gameplay_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_gameplay_root)

	_top_pills_root = Control.new()
	_top_pills_root.name = "TopPillsRoot"
	_top_pills_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_top_pills_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_pills_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_top_pills_root)

	# --- BOTTOM-LEFT SHADOW PIXEL-ART VIRTUAL JOYSTICK ---
	_build_virtual_joystick()

	# --- FIXED BOTTOM-RIGHT COMBAT CLUSTER (SHADOW border 4.png chamfered pixel frames) ---
	_create_touch_button(
		_gameplay_root, "jump", "jump", Vector2(94, 94),
		false, COL_ACCENT_AMBER, "jump", "JUMP"
	)
	_create_touch_button(
		_gameplay_root, "attack", "attack", Vector2(84, 84),
		false, COL_ACCENT_CORAL, "attack", "ATK"
	)
	if InputMap.has_action("kick"):
		_create_touch_button(
			_gameplay_root, "kick", "kick", Vector2(72, 72),
			false, COL_ACCENT_AMBER, "kick", "KICK"
		)
	if InputMap.has_action("dodge"):
		_create_touch_button(
			_gameplay_root, "dodge", "dodge", Vector2(72, 72),
			false, COL_ACCENT_TEAL, "dodge", "DASH"
		)
	if InputMap.has_action("parry"):
		_create_touch_button(
			_gameplay_root, "parry", "parry", Vector2(72, 72),
			false, COL_ACCENT_GOLD, "parry", "PARRY"
		)

	# --- DEDICATED NON-SHIFTING CONTEXTUAL SLOTS ---
	if InputMap.has_action("grapple_swing"):
		_create_touch_button(
			_gameplay_root, "swing", "grapple_swing", Vector2(80, 80),
			true, COL_ACCENT_MINT, "swing", "SWING"
		)

	_create_touch_button(
		_gameplay_root, "interact", "interact", Vector2(116, 64),
		true, COL_ACCENT_AMBER, "interact", "USE"
	)

	if InputMap.has_action("hack"):
		_create_touch_button(
			_gameplay_root, "hack", "hack", Vector2(84, 64),
			true, COL_ACCENT_MINT, "hack", "HACK"
		)

	if InputMap.has_action("shoot"):
		_create_touch_button(
			_gameplay_root, "shoot", "shoot", Vector2(72, 64),
			true, COL_ACCENT_GOLD, "shoot", "FIRE"
		)

	if InputMap.has_action("companion_assist"):
		_create_touch_button(
			_gameplay_root, "blitz", "companion_assist", Vector2(72, 56),
			true, COL_ACCENT_AMBER, "blitz", "BLITZ"
		)

	_create_touch_button(
		_gameplay_root, "stim", "", Vector2(68, 52),
		true, COL_ACCENT_GREEN, "stim", "STIM"
	)

	# --- TOP-RIGHT COMPACT SHADOW PIXEL PILLS (CAM, PDA, PAUSE) ---
	_create_touch_button(
		_top_pills_root, "cam", "toggle_camera_zoom", Vector2(76, 48),
		false, COL_ACCENT_AMBER, "cam", "CAM"
	)
	_create_touch_button(
		_top_pills_root, "pda", "toggle_pda", Vector2(76, 48),
		false, COL_ACCENT_TEAL, "pda", "PDA"
	)
	_create_touch_button(
		_top_pills_root, "pause", "ui_cancel", Vector2(56, 48),
		false, COL_TEXT_MAIN, "pause", ""
	)


func _build_virtual_joystick() -> void:
	# Dedicated lower-left touch capture zone (prevents Android touch-to-LMB leaks)
	_joy_zone = Control.new()
	_joy_zone.name = "VirtualJoystickZone"
	_joy_zone.mouse_filter = Control.MOUSE_FILTER_STOP
	_joy_zone.focus_mode = Control.FOCUS_NONE
	_joy_zone.gui_input.connect(_on_joystick_zone_gui_input)
	_gameplay_root.add_child(_joy_zone)

	_joy_root = Node2D.new()
	_joy_root.name = "ShadowVirtualJoystick"
	_joy_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_joy_root.modulate.a = JOY_IDLE_ALPHA
	_gameplay_root.add_child(_joy_root)

	_tex_cache["joy_base"] = _build_joystick_base_texture()
	_tex_cache["joy_knob_idle"] = _build_joystick_knob_texture(false)
	_tex_cache["joy_knob_active"] = _build_joystick_knob_texture(true)

	_joy_base_sprite = Sprite2D.new()
	_joy_base_sprite.name = "JoystickBase"
	_joy_base_sprite.texture = _tex_cache["joy_base"] as Texture2D
	_joy_base_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_joy_root.add_child(_joy_base_sprite)

	# All 4 crisp pixel directional chevrons ALWAYS visible inside outer ring
	for dir_name in ["left", "right", "up", "down"]:
		var spr := Sprite2D.new()
		spr.name = "JoyDir_%s" % dir_name
		spr.texture = _build_pixel_chevron_texture(dir_name)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.visible = true
		_joy_root.add_child(spr)
		_joy_dir_indicators[dir_name] = spr

	# Subtle 3-dot pixel tether from origin to thumbstick puck
	_joy_tether_dots.clear()
	for i in range(3):
		var dot := ColorRect.new()
		dot.name = "JoyTether_%d" % i
		dot.size = Vector2(4, 4)
		dot.color = COL_SHADOW_BORDER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.visible = false
		_joy_root.add_child(dot)
		_joy_tether_dots.append(dot)

	_joy_knob_sprite = Sprite2D.new()
	_joy_knob_sprite.name = "JoystickKnob"
	_joy_knob_sprite.texture = _tex_cache["joy_knob_idle"] as Texture2D
	_joy_knob_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_joy_root.add_child(_joy_knob_sprite)

	_joy_climb_badge = Label.new()
	_joy_climb_badge.name = "JoystickClimbBadge"
	_joy_climb_badge.text = "CLIMB"
	_joy_climb_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_joy_climb_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_joy_climb_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_climb_badge.visible = false
	_joy_climb_badge.add_theme_font_size_override("font_size", 10)
	_joy_climb_badge.add_theme_color_override("font_color", COL_ACCENT_AMBER)
	_joy_climb_badge.add_theme_color_override("font_outline_color", Color(0.02, 0.035, 0.045, 0.96))
	_joy_climb_badge.add_theme_constant_override("outline_size", 3)
	_joy_root.add_child(_joy_climb_badge)


func _on_joystick_zone_gui_input(event: InputEvent) -> void:
	if not _active_mobile or not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			if _simulated_mobile:
				if mb.pressed:
					_joy_mouse_active = true
					_begin_joystick_touch(-2, mb.global_position)
				else:
					_joy_mouse_active = false
					_end_joystick_touch()
	elif event is InputEventMouseMotion and _simulated_mobile and _joy_mouse_active:
		_update_joystick_pointer((event as InputEventMouseMotion).global_position)
		get_viewport().set_input_as_handled()


func _create_touch_button(
	parent: Control,
	btn_id: String,
	action_name: String,
	base_size: Vector2,
	contextual: bool,
	accent: Color,
	icon_kind: String,
	caption: String
) -> void:
	var holder := Node2D.new()
	holder.name = "Slot_%s" % btn_id
	holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(holder)

	# Backing Control catches emulated LMB clicks on Android (preventing accidental LMB melee attack)
	# and also enables mouse-click testing when running with --simulate-mobile-profile.
	var stopper := Control.new()
	stopper.name = "HitStopper_%s" % btn_id
	stopper.mouse_filter = Control.MOUSE_FILTER_STOP
	stopper.focus_mode = Control.FOCUS_NONE
	stopper.gui_input.connect(_on_stopper_gui_input.bind(btn_id))
	parent.add_child(stopper)

	var tsb := TouchScreenButton.new()
	tsb.name = "Btn_%s" % btn_id
	tsb.action = action_name
	tsb.passby_press = false
	tsb.visibility_mode = TouchScreenButton.VISIBILITY_ALWAYS
	tsb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tsb.texture_normal = _get_or_build_shadow_button_texture(btn_id, base_size, accent, icon_kind, false)
	tsb.texture_pressed = _get_or_build_shadow_button_texture(btn_id, base_size, accent, icon_kind, true)
	tsb.modulate.a = IDLE_ALPHA
	if action_name.is_empty():
		tsb.pressed.connect(_trigger_direct_button_action.bind(btn_id))

	# Shape lives in native 1x pixel-grid local space (scaled by 2.0 * sc in _place_button)
	var rshape := RectangleShape2D.new()
	var px_w := float(maxi(24, int(round(base_size.x * 0.5))))
	var px_h := float(maxi(24, int(round(base_size.y * 0.5))))
	rshape.size = Vector2(px_w + 4.0, px_h + 4.0)
	tsb.shape = rshape
	tsb.shape_centered = true

	holder.add_child(tsb)

	var lbl: Label = null
	if not caption.is_empty():
		lbl = Label.new()
		lbl.name = "Caption_%s" % btn_id
		lbl.text = caption
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var font_sz := 11 if base_size.y >= 64.0 else 10
		if btn_id in ["cam", "pda", "interact", "hack"]:
			font_sz = 11
		lbl.add_theme_font_size_override("font_size", font_sz)
		lbl.add_theme_color_override("font_color", accent.lerp(COL_TEXT_MAIN, 0.40))
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.035, 0.045, 0.96))
		lbl.add_theme_constant_override("outline_size", 4)
		holder.add_child(lbl)

	if contextual:
		holder.visible = false
		holder.modulate.a = 0.0
		holder.scale = Vector2(0.84, 0.84)
		tsb.set_process_input(false)
		stopper.visible = false
		stopper.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_buttons[btn_id] = {
		"id": btn_id,
		"container": holder,
		"button": tsb,
		"stopper": stopper,
		"label": lbl,
		"base_size": base_size,
		"action": action_name,
		"contextual": contextual,
		"visible_target": not contextual,
		"tween": null,
	}


func _on_stopper_gui_input(event: InputEvent, btn_id: String) -> void:
	if not _active_mobile:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			if _simulated_mobile:
				set_virtual_button_pressed(btn_id, mb.pressed)


func _relayout() -> void:
	if not _active_mobile:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return

	var margins := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	if mrp != null and mrp.has_method("get_safe_margins"):
		margins = mrp.call("get_safe_margins")

	var short_side := minf(vp_size.x, vp_size.y)
	var sc := clampf(short_side / 720.0, 0.72, 1.24)
	_joy_scale = sc

	var pad_l := maxf(float(margins.get("left", 0.0)), 20.0) + 12.0 * sc
	var pad_r := maxf(float(margins.get("right", 0.0)), 20.0) + 12.0 * sc
	var pad_t := maxf(float(margins.get("top", 0.0)), 8.0) + 6.0 * sc
	var pad_b := maxf(float(margins.get("bottom", 0.0)), 16.0) + 10.0 * sc

	# --- BOTTOM-LEFT FLOATING VIRTUAL JOYSTICK ---
	var joy_pixel_scale := maxf(2.0, round(2.7 * sc))
	var joy_outer_d := float(JOY_BASE_PX) * joy_pixel_scale
	var joy_outer_r := joy_outer_d * 0.5
	_joy_max_radius = joy_outer_r * 0.66

	_joy_rest_center = Vector2(
		pad_l + joy_outer_r + 18.0 * sc,
		vp_size.y - pad_b - joy_outer_r - 6.0 * sc
	)

	# Dedicated lower-left touch zone: left 36% of width, bottom 58% of height (below top HUD)
	var zone_top := maxf(vp_size.y * 0.40, pad_t + 128.0 * sc)
	var zone_w := vp_size.x * 0.36
	_joy_zone_rect = Rect2(Vector2(0.0, zone_top), Vector2(zone_w, vp_size.y - zone_top))
	if _joy_zone != null:
		_joy_zone.position = _joy_zone_rect.position
		_joy_zone.size = _joy_zone_rect.size

	# Clamp floating joystick center safely inside margins so the ring never clips offscreen
	var b_left := pad_l + joy_outer_r * 0.92
	var b_right := maxf(b_left + 16.0, zone_w - joy_outer_r * 0.95)
	var b_top := zone_top + joy_outer_r * 0.92
	var b_bot := maxf(b_top + 16.0, vp_size.y - pad_b - joy_outer_r * 0.92)
	_joy_origin_bounds = Rect2(Vector2(b_left, b_top), Vector2(b_right - b_left, b_bot - b_top))

	if _joy_touch_idx == -1 and not _joy_mouse_active and not _joy_sim_forced:
		_joy_origin = _joy_rest_center

	if _joy_base_sprite != null:
		_joy_base_sprite.scale = Vector2(joy_pixel_scale, joy_pixel_scale)
	if _joy_knob_sprite != null:
		_joy_knob_sprite.scale = Vector2(joy_pixel_scale, joy_pixel_scale)

	var dir_off := joy_outer_r * 0.68
	for dir_name in _joy_dir_indicators.keys():
		var spr := _joy_dir_indicators[dir_name] as Sprite2D
		if spr == null:
			continue
		spr.scale = Vector2(joy_pixel_scale, joy_pixel_scale)
		match dir_name:
			"left":
				spr.position = Vector2(-dir_off, 0.0)
			"right":
				spr.position = Vector2(dir_off, 0.0)
			"up":
				spr.position = Vector2(0.0, -dir_off)
			"down":
				spr.position = Vector2(0.0, dir_off)

	if _joy_climb_badge != null:
		_joy_climb_badge.size = Vector2(76.0, 18.0)
		_joy_climb_badge.position = Vector2(-38.0, -joy_outer_r - 20.0)

	_update_joystick_visuals(0.0, true)

	# --- BOTTOM-RIGHT COMBAT CLUSTER + NON-OVERLAPPING CONTEXTUAL SLOTS ---
	var jump_d := 94.0 * sc
	var atk_d := 84.0 * sc
	var kick_d := 72.0 * sc
	var dodge_d := 72.0 * sc
	var parry_d := 72.0 * sc
	var swing_d := 80.0 * sc
	var inter_w := 116.0 * sc
	var inter_h := 64.0 * sc
	var hack_w := 84.0 * sc
	var hack_h := 64.0 * sc
	var shoot_h := 64.0 * sc
	var blitz_h := 56.0 * sc
	var stim_w := 68.0 * sc

	# 3-column ergonomic cluster (zero overlap in both landscape and portrait):
	# Col 1 (Right): JUMP -> SWING -> BLITZ
	# Col 2 (Mid):   ATK  -> KICK  -> FIRE
	# Col 3 (Left):  PARRY -> DASH -> INTERACT -> HACK (with STIM to the left of PARRY)
	var jump_center := Vector2(vp_size.x - pad_r - jump_d * 0.5 - 4.0 * sc, vp_size.y - pad_b - jump_d * 0.5)
	var atk_center := Vector2(jump_center.x - jump_d * 0.5 - 14.0 * sc - atk_d * 0.5, vp_size.y - pad_b - atk_d * 0.5 - 4.0 * sc)
	var parry_center := Vector2(atk_center.x - atk_d * 0.5 - 12.0 * sc - parry_d * 0.5, vp_size.y - pad_b - parry_d * 0.5 - 2.0 * sc)
	var kick_center := Vector2(atk_center.x, atk_center.y - atk_d * 0.5 - 12.0 * sc - kick_d * 0.5)
	var dodge_center := Vector2(parry_center.x, parry_center.y - parry_d * 0.5 - 12.0 * sc - dodge_d * 0.5)
	var swing_center := Vector2(jump_center.x, jump_center.y - jump_d * 0.5 - 14.0 * sc - swing_d * 0.5)
	var shoot_center := Vector2(kick_center.x, kick_center.y - kick_d * 0.5 - 12.0 * sc - shoot_h * 0.5)
	var blitz_center := Vector2(swing_center.x, swing_center.y - swing_d * 0.5 - 12.0 * sc - blitz_h * 0.5)
	var inter_center := Vector2(dodge_center.x + (dodge_d - inter_w) * 0.5, dodge_center.y - dodge_d * 0.5 - 12.0 * sc - inter_h * 0.5)
	var hack_center := Vector2(inter_center.x + (inter_w - hack_w) * 0.5, inter_center.y - inter_h * 0.5 - 12.0 * sc - hack_h * 0.5)
	var stim_center := Vector2(parry_center.x - parry_d * 0.5 - 12.0 * sc - stim_w * 0.5, parry_center.y + 4.0 * sc)

	_place_button("jump", jump_center, sc)
	_place_button("attack", atk_center, sc)
	if _buttons.has("kick"):
		_place_button("kick", kick_center, sc)
	if _buttons.has("dodge"):
		_place_button("dodge", dodge_center, sc)
	if _buttons.has("parry"):
		_place_button("parry", parry_center, sc)
	if _buttons.has("swing"):
		_place_button("swing", swing_center, sc)
	_place_button("interact", inter_center, sc)
	if _buttons.has("hack"):
		_place_button("hack", hack_center, sc)
	if _buttons.has("shoot"):
		_place_button("shoot", shoot_center, sc)
	if _buttons.has("blitz"):
		_place_button("blitz", blitz_center, sc)
	if _buttons.has("stim"):
		_place_button("stim", stim_center, sc)

	# --- TOP-RIGHT COMPACT SHADOW PILLS (Respecting Safe Area) ---
	var pill_h := maxf(48.0, 48.0 * sc)
	var pill_scale := pill_h / 48.0
	var pause_w := 56.0 * pill_scale
	var pda_w := 76.0 * pill_scale
	var cam_w := 76.0 * pill_scale
	var pill_gap := 8.0 * sc
	var pill_cy := pad_t + pill_h * 0.5

	var pause_cx := vp_size.x - pad_r - pause_w * 0.5
	var pda_cx := pause_cx - pause_w * 0.5 - pill_gap - pda_w * 0.5
	var cam_cx := pda_cx - pda_w * 0.5 - pill_gap - cam_w * 0.5

	_place_button("pause", Vector2(pause_cx, pill_cy), pill_scale)
	_place_button("pda", Vector2(pda_cx, pill_cy), pill_scale)
	_place_button("cam", Vector2(cam_cx, pill_cy), pill_scale)


func _place_button(btn_id: String, center_pos: Vector2, sc: float) -> void:
	var entry: Dictionary = _buttons.get(btn_id, {})
	if entry.is_empty():
		return
	var holder := entry.get("container") as Node2D
	var tsb := entry.get("button") as TouchScreenButton
	var stopper := entry.get("stopper") as Control
	var lbl := entry.get("label") as Label
	var base_size: Vector2 = entry.get("base_size", Vector2(80, 80))

	if holder != null:
		holder.position = center_pos
	if tsb != null:
		# Button textures are native 0.5x pixel-art grids scaled up 2x Nearest for crisp 16-bit edges
		var tex_scale := 2.0 * sc
		tsb.scale = Vector2(tex_scale, tex_scale)
		var tex_sz := Vector2(tsb.texture_normal.get_width(), tsb.texture_normal.get_height()) if tsb.texture_normal != null else base_size * 0.5
		tsb.position = -tex_sz * 0.5 * tex_scale
	if stopper != null:
		var scaled_sz := base_size * sc
		stopper.position = center_pos - scaled_sz * 0.5
		stopper.size = scaled_sz
	if lbl != null:
		var scaled_sz := base_size * sc
		if btn_id in ["cam", "pda"]:
			lbl.size = Vector2(scaled_sz.x * 0.62, 22.0 * sc)
			lbl.position = Vector2(-scaled_sz.x * 0.14, -11.0 * sc)
		elif btn_id in ["interact", "hack", "shoot", "blitz", "stim"]:
			lbl.size = Vector2(scaled_sz.x, 18.0 * sc)
			lbl.position = Vector2(-scaled_sz.x * 0.5, scaled_sz.y * 0.5 - 21.0 * sc)
		else:
			lbl.size = Vector2(scaled_sz.x, 20.0 * sc)
			lbl.position = Vector2(-scaled_sz.x * 0.5, scaled_sz.y * 0.26 - 10.0 * sc)


# ==============================================================================
# PUBLIC API FOR HUD COORDINATION & AUTOMATED E2E VERIFICATION
# ==============================================================================

func get_top_right_pills_reserved_width() -> float:
	if not _active_mobile:
		return 0.0
	var vp := get_viewport()
	if vp == null:
		return 236.0
	var short_side := minf(vp.get_visible_rect().size.x, vp.get_visible_rect().size.y)
	var sc := clampf(short_side / 720.0, 0.72, 1.24)
	var pill_scale := maxf(48.0, 48.0 * sc) / 48.0
	return (56.0 + 76.0 + 76.0) * pill_scale + 16.0 * sc + 18.0


func get_button_node(btn_id: String) -> TouchScreenButton:
	var entry: Dictionary = _buttons.get(btn_id, {})
	return entry.get("button") as TouchScreenButton


func get_button_rect(btn_id: String) -> Rect2:
	var entry: Dictionary = _buttons.get(btn_id, {})
	var stopper := entry.get("stopper") as Control
	if stopper == null:
		return Rect2()
	return Rect2(stopper.position, stopper.size)


func get_button_action(btn_id: String) -> String:
	var entry: Dictionary = _buttons.get(btn_id, {})
	return str(entry.get("action", ""))


func is_button_visible(btn_id: String) -> bool:
	if not visible:
		return false
	var entry: Dictionary = _buttons.get(btn_id, {})
	if entry.is_empty():
		return false
	if bool(entry.get("contextual", false)):
		return bool(entry.get("visible_target", false))
	var holder := entry.get("container") as Node2D
	return holder != null and holder.visible


func get_interact_label_text() -> String:
	return _interact_label_text


func set_virtual_button_pressed(btn_id: String, pressed: bool) -> bool:
	if not _active_mobile or not visible:
		return false
	var entry: Dictionary = _buttons.get(btn_id, {})
	if entry.is_empty():
		return false
	if bool(entry.get("contextual", false)) and pressed and not bool(entry.get("visible_target", false)):
		return false
	var act := str(entry.get("action", ""))
	if pressed:
		_sim_pressed_ids[btn_id] = true
	else:
		_sim_pressed_ids.erase(btn_id)
	if act.is_empty():
		if pressed:
			_trigger_direct_button_action(btn_id)
	else:
		_emit_action_event(act, pressed)
	_sync_pressed_visuals()
	return true


func get_joystick_zone_rect() -> Rect2:
	return _joy_zone_rect


func get_joystick_rest_center() -> Vector2:
	return _joy_rest_center


func get_joystick_origin() -> Vector2:
	return _joy_origin


func get_joystick_vector() -> Vector2:
	return _joy_vec


func is_joystick_active() -> bool:
	return (_joy_touch_idx != -1) or _joy_mouse_active or _joy_sim_forced


func is_ladder_climb_active() -> bool:
	return _ladder_near_active


func set_joystick_vector(vec: Vector2, active: bool = true) -> void:
	if not _active_mobile or not visible:
		return
	if not active:
		_end_joystick_touch()
		return
	_joy_sim_forced = true
	var clamped := vec
	if clamped.length() > 1.0:
		clamped = clamped.normalized()
	_joy_vec = clamped
	_apply_joystick_actions()
	_update_joystick_visuals(0.0, true)


func simulate_joystick_touch(start_pos: Vector2, drag_pos: Vector2, active: bool = true) -> bool:
	if not _active_mobile or not visible:
		return false
	if not active:
		_end_joystick_touch()
		return true
	if not _is_point_in_joystick_zone(start_pos):
		return false
	_begin_joystick_touch(99, start_pos)
	_update_joystick_pointer(drag_pos)
	return true


# ==============================================================================
# CRISP 16-BIT SHADOW SERIES PIXEL-ART SPRITE GENERATORS (ZERO ANTI-ALIAS BLUR)
# ==============================================================================

func _build_joystick_base_texture() -> ImageTexture:
	var s := JOY_BASE_PX
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(s - 1) * 0.5
	var r_outer := 25.0
	var r_diag := 35.0
	var r_inner := 17.5
	var r_inner_diag := 24.5

	for y in range(s):
		for x in range(s):
			var ax := absf(float(x) - c)
			var ay := absf(float(y) - c)
			var oct_out := maxf(maxf(ax, ay), (ax + ay) * (r_outer / r_diag))
			if oct_out > r_outer + 0.25:
				continue
			var oct_in := maxf(maxf(ax, ay), (ax + ay) * (r_inner / r_inner_diag))
			if oct_out >= r_outer - 1.35:
				img.set_pixel(x, y, COL_SHADOW_BORDER)
			elif oct_out >= r_outer - 2.45:
				img.set_pixel(x, y, COL_SHADOW_INNER)
			elif absf(oct_in - r_inner) <= 0.65:
				img.set_pixel(x, y, COL_SHADOW_DIM)
			else:
				img.set_pixel(x, y, COL_SHADOW_BG)

	# 4 crisp SHADOW tech corner notch ticks matching border 1/border 4 aesthetic
	var ticks: Array[Vector2i] = [
		Vector2i(13, 3), Vector2i(14, 3), Vector2i(s - 14, 3), Vector2i(s - 15, 3),
		Vector2i(13, s - 4), Vector2i(14, s - 4), Vector2i(s - 14, s - 4), Vector2i(s - 15, s - 4),
		Vector2i(3, 13), Vector2i(3, 14), Vector2i(s - 4, 13), Vector2i(s - 4, 14),
		Vector2i(3, s - 14), Vector2i(3, s - 15), Vector2i(s - 4, s - 14), Vector2i(s - 4, s - 15),
	]
	for t in ticks:
		if t.x >= 0 and t.x < s and t.y >= 0 and t.y < s:
			img.set_pixel(t.x, t.y, COL_SHADOW_BRIGHT)

	# Tiny 2x2 center anchor cross
	var ci := s / 2
	for o in [-2, -1, 1, 2]:
		img.set_pixel(ci + o, ci, COL_SHADOW_DIM)
		img.set_pixel(ci, ci + o, COL_SHADOW_DIM)

	return ImageTexture.create_from_image(img)


func _build_joystick_knob_texture(active: bool) -> ImageTexture:
	var s := JOY_KNOB_PX
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var bg := COL_SHADOW_BG_PRESSED if active else Color(0.085, 0.128, 0.148, 0.94)
	var border := COL_SHADOW_PRESSED if active else COL_SHADOW_BORDER
	var inner := Color(0.24, 0.37, 0.40, 0.95) if active else COL_SHADOW_INNER
	var cf := float(s - 1) * 0.5
	var r_out := 9.5
	var r_diag := 13.5

	for y in range(s):
		for x in range(s):
			var ax := absf(float(x) - cf)
			var ay := absf(float(y) - cf)
			var oct := maxf(maxf(ax, ay), (ax + ay) * (r_out / r_diag))
			if oct > r_out + 0.2:
				continue
			if oct >= r_out - 1.25:
				img.set_pixel(x, y, border)
			elif oct >= r_out - 2.35:
				img.set_pixel(x, y, inner)
			else:
				img.set_pixel(x, y, bg)

	# Crisp tactical 4-arm center pip
	var c := s / 2
	var pip_col := Color.WHITE if active else COL_SHADOW_BRIGHT
	img.set_pixel(c - 1, c - 1, pip_col)
	img.set_pixel(c, c - 1, pip_col)
	img.set_pixel(c - 1, c, pip_col)
	img.set_pixel(c, c, pip_col)
	img.set_pixel(c - 3, c - 1, border)
	img.set_pixel(c - 3, c, border)
	img.set_pixel(c + 2, c - 1, border)
	img.set_pixel(c + 2, c, border)
	img.set_pixel(c - 1, c - 3, border)
	img.set_pixel(c, c - 3, border)
	img.set_pixel(c - 1, c + 2, border)
	img.set_pixel(c, c + 2, border)

	return ImageTexture.create_from_image(img)


func _build_pixel_chevron_texture(dir_name: String) -> ImageTexture:
	var img := Image.create(7, 7, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var w := Color.WHITE
	match dir_name:
		"left":
			for pt in [Vector2i(4, 1), Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 4), Vector2i(4, 5), Vector2i(5, 1), Vector2i(4, 2), Vector2i(3, 3), Vector2i(4, 4), Vector2i(5, 5)]:
				img.set_pixel(pt.x, pt.y, w)
		"right":
			for pt in [Vector2i(2, 1), Vector2i(3, 2), Vector2i(4, 3), Vector2i(3, 4), Vector2i(2, 5), Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 3), Vector2i(2, 4), Vector2i(1, 5)]:
				img.set_pixel(pt.x, pt.y, w)
		"up":
			for pt in [Vector2i(1, 4), Vector2i(2, 3), Vector2i(3, 2), Vector2i(4, 3), Vector2i(5, 4), Vector2i(1, 5), Vector2i(2, 4), Vector2i(3, 3), Vector2i(4, 4), Vector2i(5, 5)]:
				img.set_pixel(pt.x, pt.y, w)
		"down":
			for pt in [Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 4), Vector2i(4, 3), Vector2i(5, 2), Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 3), Vector2i(4, 2), Vector2i(5, 1)]:
				img.set_pixel(pt.x, pt.y, w)
	return ImageTexture.create_from_image(img)


func _get_or_build_shadow_button_texture(
	btn_id: String,
	base_size: Vector2,
	accent: Color,
	icon_kind: String,
	pressed: bool
) -> ImageTexture:
	var key := "sh_%s_%s" % [btn_id, "p" if pressed else "n"]
	if _tex_cache.has(key):
		return _tex_cache[key] as ImageTexture

	var w := maxi(24, int(round(base_size.x * 0.5)))
	var h := maxi(24, int(round(base_size.y * 0.5)))
	var bg := COL_SHADOW_BG_PRESSED if pressed else COL_SHADOW_BG
	var border := COL_SHADOW_PRESSED if pressed else COL_SHADOW_BORDER
	var inner := COL_SHADOW_BORDER * Color(1, 1, 1, 0.55) if pressed else COL_SHADOW_INNER
	var glyph_col := Color.WHITE if pressed else accent.lerp(COL_TEXT_MAIN, 0.30)

	# Build real SHADOW border 4.png chamfered pixel frame!
	var img := ShadowUITheme.build_pixel_button_image(w, h, bg, border, inner)

	var cx := w / 2
	var cy := h / 2
	var y_shift := 1 if pressed else 0
	if icon_kind in ["cam", "pda"]:
		_draw_pixel_icon(img, icon_kind, int(round(float(w) * 0.24)), cy + y_shift, glyph_col)
	elif icon_kind == "pause":
		_draw_pixel_icon(img, icon_kind, cx, cy + y_shift, glyph_col)
	else:
		_draw_pixel_icon(img, icon_kind, cx, cy - maxi(4, int(round(float(h) * 0.16))) + y_shift, glyph_col)

	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


func _plot(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height():
		img.set_pixel(x, y, col)


func _plot_rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for dy in range(h):
		for dx in range(w):
			_plot(img, x + dx, y + dy, col)


func _plot_line_px(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color, thick: bool = false) -> void:
	var dx := absi(x1 - x0)
	var dy := absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var err := dx - dy
	var cx := x0
	var cy := y0
	while true:
		_plot(img, cx, cy, col)
		if thick:
			_plot(img, cx + 1, cy, col)
			_plot(img, cx, cy + 1, col)
		if cx == x1 and cy == y1:
			break
		var e2 := 2 * err
		if e2 > -dy:
			err -= dy
			cx += sx
		if e2 < dx:
			err += dx
			cy += sy


func _draw_pixel_icon(img: Image, kind: String, cx: int, cy: int, col: Color) -> void:
	var dim := col * Color(0.85, 0.85, 0.85, 0.78)
	match kind:
		"jump":
			_plot_line_px(img, cx - 5, cy + 1, cx, cy - 4, col, true)
			_plot_line_px(img, cx, cy - 4, cx + 5, cy + 1, col, true)
			_plot_line_px(img, cx - 4, cy + 5, cx, cy + 1, dim, false)
			_plot_line_px(img, cx, cy + 1, cx + 4, cy + 5, dim, false)
		"attack":
			_plot_line_px(img, cx - 5, cy + 5, cx + 5, cy - 5, col, true)
			_plot_line_px(img, cx - 4, cy + 1, cx - 1, cy + 4, COL_SHADOW_BRIGHT, true)
			_plot_rect(img, cx - 6, cy + 5, 2, 2, dim)
		"kick":
			# Crisp angled combat boot strike + motion arc
			_plot_line_px(img, cx - 5, cy + 3, cx + 2, cy - 2, col, true)
			_plot_rect(img, cx + 1, cy - 4, 4, 3, col)
			_plot_line_px(img, cx - 4, cy - 3, cx + 4, cy - 5, COL_SHADOW_BRIGHT, false)
			_plot_line_px(img, cx + 4, cy - 1, cx + 5, cy + 2, dim, false)
		"dodge":
			_plot_line_px(img, cx - 5, cy - 4, cx - 1, cy, dim, false)
			_plot_line_px(img, cx - 1, cy, cx - 5, cy + 4, dim, false)
			_plot_line_px(img, cx, cy - 4, cx + 4, cy, col, true)
			_plot_line_px(img, cx + 4, cy, cx, cy + 4, col, true)
		"parry":
			# Crisp pixel tactical shield emblem
			_plot_line_px(img, cx - 4, cy - 4, cx + 4, cy - 4, col, false)
			_plot_line_px(img, cx - 4, cy - 4, cx - 4, cy + 1, col, false)
			_plot_line_px(img, cx + 4, cy - 4, cx + 4, cy + 1, col, false)
			_plot_line_px(img, cx - 4, cy + 1, cx, cy + 5, col, true)
			_plot_line_px(img, cx + 4, cy + 1, cx, cy + 5, col, true)
			_plot_rect(img, cx - 1, cy - 2, 3, 3, COL_SHADOW_BRIGHT)
		"swing":
			_plot_line_px(img, cx - 4, cy + 5, cx + 2, cy - 2, col, true)
			var hc := COL_ACCENT_AMBER
			_plot(img, cx + 2, cy - 6, hc)
			_plot(img, cx + 1, cy - 5, hc)
			_plot(img, cx + 3, cy - 5, hc)
			_plot(img, cx, cy - 4, hc)
			_plot(img, cx + 4, cy - 4, hc)
			_plot(img, cx + 1, cy - 3, hc)
			_plot(img, cx + 3, cy - 3, hc)
			_plot(img, cx + 2, cy - 2, hc)
		"interact":
			_plot_line_px(img, cx, cy - 5, cx + 5, cy, col, false)
			_plot_line_px(img, cx + 5, cy, cx, cy + 5, col, false)
			_plot_line_px(img, cx, cy + 5, cx - 5, cy, col, false)
			_plot_line_px(img, cx - 5, cy, cx, cy - 5, col, false)
			_plot_rect(img, cx - 1, cy - 1, 3, 3, col)
		"hack":
			# Cybernetic neural terminal brackets + center pulse node
			_plot_line_px(img, cx - 5, cy - 4, cx - 2, cy - 4, col, false)
			_plot_line_px(img, cx - 5, cy - 4, cx - 5, cy + 4, col, false)
			_plot_line_px(img, cx - 5, cy + 4, cx - 2, cy + 4, col, false)
			_plot_line_px(img, cx + 2, cy - 4, cx + 5, cy - 4, col, false)
			_plot_line_px(img, cx + 5, cy - 4, cx + 5, cy + 4, col, false)
			_plot_line_px(img, cx + 2, cy + 4, cx + 5, cy + 4, col, false)
			_plot_rect(img, cx - 2, cy - 2, 5, 5, dim)
			_plot_rect(img, cx - 1, cy - 1, 3, 3, COL_ACCENT_MINT)
		"shoot":
			# Tactical sidearm reticle crosshair
			_plot_line_px(img, cx - 5, cy, cx + 5, cy, col, false)
			_plot_line_px(img, cx, cy - 5, cx, cy + 5, col, false)
			_plot_rect(img, cx - 2, cy - 2, 5, 5, dim)
			_plot(img, cx, cy, COL_ACCENT_GOLD)
		"blitz":
			# Lightning bolt emblem for Kairo Blitz assist
			_plot_line_px(img, cx + 1, cy - 5, cx - 3, cy, col, true)
			_plot_line_px(img, cx - 3, cy, cx + 2, cy, col, false)
			_plot_line_px(img, cx + 2, cy, cx - 2, cy + 5, col, true)
		"stim":
			# Crisp medical cross emblem
			_plot_rect(img, cx - 1, cy - 4, 3, 9, col)
			_plot_rect(img, cx - 4, cy - 1, 9, 3, col)
		"pause":
			_plot_rect(img, cx - 4, cy - 5, 3, 10, col)
			_plot_rect(img, cx + 2, cy - 5, 3, 10, col)
		"pda":
			_plot_line_px(img, cx - 3, cy - 4, cx + 3, cy - 4, col, false)
			_plot_line_px(img, cx + 3, cy - 4, cx + 3, cy + 4, col, false)
			_plot_line_px(img, cx + 3, cy + 4, cx - 3, cy + 4, col, false)
			_plot_line_px(img, cx - 3, cy + 4, cx - 3, cy - 4, col, false)
			_plot_rect(img, cx - 1, cy - 2, 3, 2, COL_SHADOW_BRIGHT)
			_plot(img, cx, cy + 2, col)
		"cam":
			_plot_line_px(img, cx - 4, cy - 3, cx + 4, cy - 3, col, false)
			_plot_line_px(img, cx + 4, cy - 3, cx + 4, cy + 3, col, false)
			_plot_line_px(img, cx + 4, cy + 3, cx - 4, cy + 3, col, false)
			_plot_line_px(img, cx - 4, cy + 3, cx - 4, cy - 3, col, false)
			_plot_rect(img, cx - 1, cy - 1, 3, 3, col)
