class_name GameHUD
extends CanvasLayer

## Ultra-minimal cinematic HUD:
## - Responsive 4% top/bottom letterbox framing bars (hidden in menus/modals)
## - Compact bottom-left diegetic HP/RAM/Sidearm & resource cluster
## - Sleek top-right one-line objective toast fading to 0.45 alpha after 5s
## - F3 debug telemetry (hidden by default)
## - Floating pixel damage/loot numbers & combat slow-mo tutorial prompt

var _hud_root: Control
var _hud_margin: MarginContainer
var _floating_layer: Control
var _letterbox_top: ColorRect
var _letterbox_bot: ColorRect
var _cam_tag: Label
var _pda_btn: Button
var _mobile_pills_spacer: Control
var _vitals_panel: PanelContainer
var _top_left_stack: VBoxContainer
var _is_mobile_hud: bool = false
var _cutscene_chrome_ducked: bool = false
var _cutscene_chrome_tween: Tween = null

var _hp_segments: Array[ColorRect] = []
var _hp_label: Label
var _god_badge: Label
var _ram_box: HBoxContainer
var _ram_segments: Array[ColorRect] = []
var _sidearm_pips: Array[ColorRect] = []
var _sidearm_label: Label

var _scrap_lbl: Label
var _credits_lbl: Label
var _chips_lbl: Label
var _cells_lbl: Label
var _stims_lbl: Label

var _objective_panel: PanelContainer
var _objective_label: Label
var _act3_badge_label: Label
var _west_fringe_tag: Label
var _objective_fade_timer: float = 5.0
var _toast_label: Label
var _toast_timer: float = 0.0

enum RadioCommsPhase { IDLE, ENTER, HOLD, EXIT, GAP }
const RADIO_ENTER_SEC: float = 0.22
const RADIO_EXIT_SEC: float = 0.24
const RADIO_GAP_SEC: float = 0.12

var _radio_banner_panel: PanelContainer
var _radio_banner_style: StyleBoxFlat
var _radio_accent_bar: ColorRect
var _radio_portrait_frame: PanelContainer
var _radio_portrait_style: StyleBoxFlat
var _radio_portrait: TextureRect
var _radio_speaker_label: Label
var _radio_tag_label: Label
var _radio_body_label: Label
var _radio_queue: Array[Dictionary] = []
var _radio_active_item: Dictionary = {}
var _radio_phase: int = RadioCommsPhase.IDLE
var _radio_timer: float = 0.0
var _radio_hold_sec: float = 4.2
var _radio_base_pos: Vector2 = Vector2.ZERO

var _district_banner_panel: PanelContainer
var _district_title_label: Label
var _district_sub_label: Label
var _district_banner_timer: float = 0.0

var _boss_panel: PanelContainer
var _boss_name_label: Label
var _boss_hp_segments: Array[ColorRect] = []
var _boss_hp_val: float = 0.0
var _boss_hp_max: float = 100.0
var _boss_active: bool = false
var _boss_bar_reveal_alpha: float = 1.0

enum BossIntroPhase { IDLE, SLIDE_IN, HOLD, RETRACT }

const BOSS_INTRO_BAR_HEIGHT_RATIO: float = 0.09
const BOSS_INTRO_SLIDE_IN_SEC: float = 0.28
const BOSS_INTRO_HOLD_SEC: float = 1.55
const BOSS_INTRO_RETRACT_SEC: float = 0.35

var _boss_intro_overlay: Control
var _boss_intro_bar_top: ColorRect
var _boss_intro_bar_bot: ColorRect
var _boss_intro_card_anchor: Control
var _boss_intro_card: PanelContainer
var _boss_intro_card_style: StyleBoxFlat
var _boss_intro_rule: ColorRect
var _boss_intro_tag_label: Label
var _boss_intro_title_label: Label
var _boss_intro_subtitle_label: Label
var _boss_intro_phase: int = BossIntroPhase.IDLE
var _boss_intro_timer: float = 0.0
var _boss_intro_bar_ratio: float = 0.0
var _boss_intro_active_id: String = ""
var _shown_boss_intros: Dictionary = {}
var _last_hud_wall_usec: int = 0

var _debug_panel: PanelContainer
var _debug_label: Label
var _debug_god_btn: Button
var _debug_visible: bool = false

var _prompt_panel: PanelContainer
var _prompt_label: Label
var _active_interact_prompt: String = ""
var _active_hack_prompt: String = ""
var _last_prompt_tap_msec: int = 0
var _callout_label: Label
var _callout_timer: float = 0.0
var _tutorial_panel: PanelContainer
var _tutorial_label: Label
var _onboarding_panel: PanelContainer

var _context_hint_anchor: Control
var _context_hint_panel: PanelContainer
var _context_hint_tag: Label
var _context_hint_label: Label
var _context_hint_style: StyleBoxFlat
var _context_hint_alpha: float = 0.0

var _waypoint_panel: PanelContainer
var _waypoint_style: StyleBoxFlat
var _wp_left_icon: TextureRect
var _wp_right_icon: TextureRect
var _wp_down_icon: TextureRect
var _wp_label: Label
var _waypoint_alpha: float = 0.0
var _waypoint_pulse: float = 0.0
var _wp_last_text: String = ""
var _wp_last_side: String = ""
var _wp_last_down_hint: bool = false
var _wp_cached_size: Vector2 = Vector2.ZERO
var _wp_last_border_col: Color = Color(-1.0, -1.0, -1.0, -1.0)
var _wp_last_pos: Vector2 = Vector2(-9999.0, -9999.0)
var _last_waypoint_state: Dictionary = {}
var _cached_waypoint_data: Dictionary = {}
var _waypoint_scan_timer: float = 0.0
var _speech_scan_timer: float = 0.0
var _cached_bark_npc: NPCContact = null
var _cached_bark_text: String = ""
var _cached_kairo_node: Node3D = null
var _kairo_lookup_timer: float = 0.0

const HUD_SCAN_INTERVAL_SEC: float = 0.09

var _player_ref: Player3D
var _floating_items: Array[Dictionary] = []
var _ambient_tooltip: PanelContainer
var _ambient_tooltip_lbl: Label
var _companion_bark_tooltip: PanelContainer
var _companion_bark_lbl: Label

# Sleek World-Space Grapple Lock-On Reticle (Port Sector 07 Crane Swing Hooks)
var _grapple_reticle_root: Control
var _grapple_brackets: Control
var _grapple_hint_panel: PanelContainer
var _grapple_hint_label: Label
var _grapple_pulse_time: float = 0.0
var _grapple_reticle_latched: bool = false

var _companion_chip_panel: PanelContainer
var _companion_portrait: TextureRect
var _companion_name_lbl: Label
var _companion_hp_segments: Array[ColorRect] = []
var _companion_assist_lbl: Label
var _companion_hp_val: float = 85.0
var _companion_hp_max: float = 85.0
var _companion_downed: bool = false
var _companion_downed_timer: float = 0.0
var _companion_assist_cd: float = 0.0
var _companion_assist_max_cd: float = 10.0


func _ready() -> void:
	layer = 10
	_last_hud_wall_usec = Time.get_ticks_usec()
	_is_mobile_hud = _detect_mobile_platform()
	PixelArtFactory.ensure_initialized()
	_build_ui()
	_connect_signals()
	if _is_mobile_hud:
		_apply_mobile_hud_layout()
	_refresh_all()
	_sync_visibility()


func _detect_mobile_platform() -> bool:
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	return mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform"))


func _get_mobile_safe_margins() -> Dictionary:
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	if mrp != null and mrp.has_method("get_safe_margins"):
		return mrp.call("get_safe_margins")
	return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}


func _exit_tree() -> void:
	cancel_boss_intro()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		cancel_boss_intro()


func _connect_signals() -> void:
	if not GameState.stats_changed.is_connected(_refresh_stats):
		GameState.stats_changed.connect(_refresh_stats)
	if not GameState.inventory_changed.is_connected(_refresh_inventory):
		GameState.inventory_changed.connect(_refresh_inventory)
	if not GameState.quest_updated.is_connected(_on_quest_updated):
		GameState.quest_updated.connect(_on_quest_updated)
	if not GameState.notification_pushed.is_connected(_on_notification_pushed):
		GameState.notification_pushed.connect(_on_notification_pushed)
	if not GameState.radio_comms_pushed.is_connected(_on_radio_comms_pushed):
		GameState.radio_comms_pushed.connect(_on_radio_comms_pushed)
	if not GameState.ui_modal_state_changed.is_connected(_on_modal_changed):
		GameState.ui_modal_state_changed.connect(_on_modal_changed)
	if not GameState.floating_text_requested.is_connected(_spawn_floating_text):
		GameState.floating_text_requested.connect(_spawn_floating_text)
	if not GameState.combat_tutorial_changed.is_connected(_on_combat_tutorial_changed):
		GameState.combat_tutorial_changed.connect(_on_combat_tutorial_changed)
	if not GameState.district_changed.is_connected(_on_district_changed):
		GameState.district_changed.connect(_on_district_changed)
	if not GameState.boss_status_changed.is_connected(_on_boss_status_changed):
		GameState.boss_status_changed.connect(_on_boss_status_changed)
	if not GameState.god_mode_changed.is_connected(_on_god_mode_changed):
		GameState.god_mode_changed.connect(_on_god_mode_changed)
	if not GameState.companion_recruited_changed.is_connected(_on_companion_recruited_changed):
		GameState.companion_recruited_changed.connect(_on_companion_recruited_changed)
	if not GameState.companion_follow_changed.is_connected(_on_companion_recruited_changed):
		GameState.companion_follow_changed.connect(_on_companion_recruited_changed)
	if not GameState.companion_status_changed.is_connected(_on_companion_status_changed):
		GameState.companion_status_changed.connect(_on_companion_status_changed)
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_signal("quests_changed") and not qm.is_connected("quests_changed", _on_quests_changed):
		qm.connect("quests_changed", _on_quests_changed)
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null:
		if tm.has_signal("hint_shown") and not tm.is_connected("hint_shown", _on_context_hint_shown):
			tm.connect("hint_shown", _on_context_hint_shown)
		if tm.has_signal("hint_hidden") and not tm.is_connected("hint_hidden", _on_context_hint_hidden):
			tm.connect("hint_hidden", _on_context_hint_hidden)
		if tm.has_signal("hints_reset") and not tm.is_connected("hints_reset", _on_context_hints_reset):
			tm.connect("hints_reset", _on_context_hints_reset)
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null and zm.has_signal("zone_travel_started") and not zm.is_connected("zone_travel_started", _on_zone_travel_started):
		zm.connect("zone_travel_started", _on_zone_travel_started)
	if _is_mobile_hud:
		var mrp := get_node_or_null("/root/MobileRuntimeProfile")
		if mrp != null and mrp.has_signal("safe_area_changed") and not mrp.is_connected("safe_area_changed", _on_mobile_safe_area_changed):
			mrp.connect("safe_area_changed", _on_mobile_safe_area_changed)
		var vp := get_viewport()
		if vp != null and not vp.size_changed.is_connected(_apply_mobile_hud_layout):
			vp.size_changed.connect(_apply_mobile_hud_layout)


func _on_mobile_safe_area_changed(_margins: Dictionary) -> void:
	_apply_mobile_hud_layout()


func _apply_mobile_hud_layout() -> void:
	if not _is_mobile_hud:
		return
	var margins := _get_mobile_safe_margins()
	var pad_l := int(round(maxf(float(margins.get("left", 0.0)), 18.0) + 8.0))
	var pad_r := int(round(maxf(float(margins.get("right", 0.0)), 18.0) + 8.0))
	var pad_t := int(round(maxf(float(margins.get("top", 0.0)), 8.0) + 6.0))
	var pad_b := int(round(maxf(float(margins.get("bottom", 0.0)), 14.0) + 8.0))

	if _letterbox_top != null:
		_letterbox_top.visible = false
	if _letterbox_bot != null:
		_letterbox_bot.visible = false

	if _hud_margin != null:
		_hud_margin.anchor_left = 0.0
		_hud_margin.anchor_top = 0.0
		_hud_margin.anchor_right = 1.0
		_hud_margin.anchor_bottom = 1.0
		_hud_margin.add_theme_constant_override("margin_left", pad_l)
		_hud_margin.add_theme_constant_override("margin_right", pad_r)
		_hud_margin.add_theme_constant_override("margin_top", pad_t)
		_hud_margin.add_theme_constant_override("margin_bottom", pad_b)

	# Avoid duplicate CAM/PDA pills on mobile: MobileControls owns the 48px-tall top-right pills
	if _cam_tag != null:
		_cam_tag.visible = false
	if _pda_btn != null:
		_pda_btn.visible = false

	# Reserve horizontal space on the right of the top bar so objective banner never touches CAM/PDA/Pause pills
	if _mobile_pills_spacer != null:
		var reserved_w := 232.0
		var mc := get_node_or_null("/root/MobileControls")
		if mc != null and mc.has_method("get_top_right_pills_reserved_width"):
			reserved_w = float(mc.call("get_top_right_pills_reserved_width"))
		_mobile_pills_spacer.visible = true
		_mobile_pills_spacer.custom_minimum_size = Vector2(reserved_w, 1.0)

	# Keep objective text compact enough to never collide with top-left vitals on narrow viewports
	if _objective_label != null:
		var vp := get_viewport()
		var vp_w := vp.get_visible_rect().size.x if vp != null else 1560.0
		var max_obj_w := clampf(vp_w - 640.0, 220.0, 560.0)
		_objective_label.custom_minimum_size = Vector2(0.0, 0.0)
		_objective_label.clip_text = true
		if _objective_panel != null:
			_objective_panel.custom_minimum_size = Vector2(0.0, 0.0)
		if vp_w < 1180.0:
			_objective_label.custom_minimum_size = Vector2(max_obj_w, 0.0)
			_objective_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		else:
			_objective_label.clip_text = false
			_objective_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING


func bind_player(player: Player3D) -> void:
	_player_ref = player
	if player == null:
		return
	if not player.nearby_prompts_changed.is_connected(_on_prompts_changed):
		player.nearby_prompts_changed.connect(_on_prompts_changed)
	if player.combat != null and not player.combat.combat_callout.is_connected(_on_combat_callout):
		player.combat.combat_callout.connect(_on_combat_callout)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_god_mode") and not event.is_echo():
		GameState.toggle_god_mode()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		toggle_debug_overlay()
		get_viewport().set_input_as_handled()


func toggle_debug_overlay() -> void:
	_debug_visible = not _debug_visible
	if _debug_panel != null:
		_debug_panel.visible = _debug_visible


func _on_modal_changed(is_open: bool) -> void:
	if is_open:
		cancel_boss_intro()
	_sync_visibility()


func _on_zone_travel_started(_zone_id: String) -> void:
	cancel_boss_intro()
	clear_radio_comms()


func _sync_visibility() -> void:
	if _hud_root != null:
		_hud_root.visible = not GameState.is_modal_open("main_menu")
	var show_bars := (not _is_mobile_hud) and (not GameState.is_ui_open()) and (not _cutscene_chrome_ducked)
	if _letterbox_top != null:
		_letterbox_top.visible = show_bars
	if _letterbox_bot != null:
		_letterbox_bot.visible = show_bars
	if _floating_layer != null:
		_floating_layer.visible = not _cutscene_chrome_ducked


func set_cutscene_chrome_ducked(ducked: bool, fade_sec: float = 0.40) -> void:
	_cutscene_chrome_ducked = ducked
	if _cutscene_chrome_tween != null and is_instance_valid(_cutscene_chrome_tween):
		_cutscene_chrome_tween.kill()
		_cutscene_chrome_tween = null
	_sync_visibility()
	if _hud_margin == null:
		return
	var target_a := 0.0 if ducked else 1.0
	if fade_sec <= 0.01:
		_hud_margin.modulate.a = target_a
		_hud_margin.visible = not ducked
	else:
		_hud_margin.visible = true
		_cutscene_chrome_tween = create_tween()
		_cutscene_chrome_tween.tween_property(_hud_margin, "modulate:a", target_a, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if ducked:
			_cutscene_chrome_tween.finished.connect(func() -> void:
				if _cutscene_chrome_ducked and _hud_margin != null:
					_hud_margin.visible = false
			)


func is_cutscene_chrome_ducked() -> bool:
	return _cutscene_chrome_ducked


func _process(delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	var real_dt := clampf(float(now_usec - _last_hud_wall_usec) / 1000000.0, 0.0, 0.05) if _last_hud_wall_usec > 0 else clampf(delta, 0.0, 0.05)
	_last_hud_wall_usec = now_usec

	_update_boss_intro(real_dt)
	_update_radio_comms(real_dt)

	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0 and _toast_label != null:
			_toast_label.visible = false

	if _callout_timer > 0.0:
		_callout_timer = maxf(0.0, _callout_timer - delta)
		if _callout_timer <= 0.0 and _callout_label != null:
			_callout_label.visible = false

	if _objective_panel != null:
		if _objective_fade_timer > 0.0:
			_objective_fade_timer = maxf(0.0, _objective_fade_timer - delta)
			_objective_panel.modulate.a = lerpf(_objective_panel.modulate.a, 1.0, 1.0 - exp(-10.0 * delta))
		else:
			_objective_panel.modulate.a = lerpf(_objective_panel.modulate.a, 0.88, 1.0 - exp(-3.0 * delta))

	if _district_banner_panel != null:
		if _district_banner_timer > 0.0 and not GameState.is_ui_open():
			_district_banner_timer = maxf(0.0, _district_banner_timer - delta)
			_district_banner_panel.visible = true
			var target_a := 1.0 if _district_banner_timer > 0.6 else clampf(_district_banner_timer / 0.6, 0.0, 1.0)
			_district_banner_panel.modulate.a = lerpf(_district_banner_panel.modulate.a, target_a, 1.0 - exp(-10.0 * delta))
		else:
			_district_banner_panel.visible = false

	if _boss_panel != null:
		var in_boss_zone: bool = (_player_ref == null or _player_ref.global_position.x >= 158.0 or _player_ref.global_position.y <= -28.0)
		var intro_hiding_bar := (_boss_intro_phase == BossIntroPhase.SLIDE_IN or _boss_intro_phase == BossIntroPhase.HOLD)
		if _boss_active and in_boss_zone and not GameState.is_ui_open() and not intro_hiding_bar:
			_boss_bar_reveal_alpha = minf(1.0, _boss_bar_reveal_alpha + real_dt / maxf(0.12, BOSS_INTRO_RETRACT_SEC))
			_boss_panel.visible = _boss_bar_reveal_alpha > 0.01
			_boss_panel.modulate.a = _boss_bar_reveal_alpha
		else:
			if intro_hiding_bar:
				_boss_bar_reveal_alpha = 0.0
			_boss_panel.visible = false

	if _onboarding_panel != null:
		var has_tm := get_node_or_null("/root/TutorialManager") != null
		_onboarding_panel.visible = (
			not has_tm
			and not GameState.onboarding_street_reached
			and not GameState.is_ui_open()
			and GameState.active_tutorial_kind.is_empty()
		)

	_update_context_hint(delta)
	_update_objective_waypoint(delta)
	if _west_fringe_tag != null:
		var in_main := not (_is_in_district_07() or _is_in_syndicate_spire() or _is_in_eden_sanctuary())
		_west_fringe_tag.visible = (
			in_main
			and _player_ref != null
			and not GameState.in_interior
			and _player_ref.global_position.y > -2.0
			and _player_ref.global_position.x < -24.0
		)

	if _debug_visible and _debug_label != null:
		var pos_str := "0.0, 0.0, 0.0"
		if _player_ref != null:
			pos_str = "%.1f, %.1f, %.1f" % [_player_ref.global_position.x, _player_ref.global_position.y, _player_ref.global_position.z]
		_debug_label.text = "FPS: %d  |  POS: %s  |  DIST: %s  |  TS: %.2f  |  [F4] GOD: %s" % [
			Engine.get_frames_per_second(), pos_str, GameState.current_district_id.to_upper(), Engine.time_scale, "ON" if GameState.god_mode else "OFF"
		]

	_update_floating_texts(delta)
	_update_grapple_reticle(delta)
	_update_citizen_speech_bubbles(delta)
	_update_companion_bark_bubble(delta)


func _update_floating_texts(delta: float) -> void:
	if _floating_items.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	var i := _floating_items.size() - 1
	while i >= 0:
		var item: Dictionary = _floating_items[i]
		var lbl := item["label"] as Label
		item["age"] = float(item["age"]) + delta
		var age: float = float(item["age"])
		var life: float = float(item["life"])
		if age >= life or not is_instance_valid(lbl):
			if is_instance_valid(lbl):
				lbl.queue_free()
			_floating_items.remove_at(i)
		else:
			var t := age / life
			var wpos: Vector3 = item["world_pos"]
			wpos.y += t * 0.95
			if cam != null and not cam.is_position_behind(wpos):
				var spos := cam.unproject_position(wpos)
				lbl.position = spos - Vector2(lbl.size.x * 0.5, lbl.size.y * 0.5)
				lbl.modulate.a = 1.0 - pow(t, 2.0)
				lbl.visible = true
			else:
				lbl.visible = false
		i -= 1


func _spawn_floating_text(world_pos: Vector3, text: String, col: Color) -> void:
	if _floating_layer == null or DisplayServer.get_name() == "headless":
		return
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color("#05080d"))
	lbl.add_theme_constant_override("outline_size", 4)
	_floating_layer.add_child(lbl)
	_floating_items.append({"label": lbl, "world_pos": world_pos, "age": 0.0, "life": 0.95})


func _build_ui() -> void:
	_hud_root = Control.new()
	_hud_root.name = "HUDRoot"
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	_floating_layer = Control.new()
	_floating_layer.name = "FloatingTextLayer"
	_floating_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_floating_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_floating_layer)
	_build_grapple_reticle()

	# Sleek 4% top & bottom letterbox framing bars
	_letterbox_top = ColorRect.new()
	_letterbox_top.anchor_left = 0.0
	_letterbox_top.anchor_top = 0.0
	_letterbox_top.anchor_right = 1.0
	_letterbox_top.anchor_bottom = 0.04
	_letterbox_top.color = Color(0.015, 0.02, 0.03, 0.95)
	_letterbox_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_letterbox_top)

	_letterbox_bot = ColorRect.new()
	_letterbox_bot.anchor_left = 0.0
	_letterbox_bot.anchor_top = 0.96
	_letterbox_bot.anchor_right = 1.0
	_letterbox_bot.anchor_bottom = 1.0
	_letterbox_bot.color = Color(0.015, 0.02, 0.03, 0.95)
	_letterbox_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_letterbox_bot)

	# Safe area inside letterbox bars
	var margin := MarginContainer.new()
	_hud_margin = margin
	margin.anchor_left = 0.0
	margin.anchor_top = 0.04
	margin.anchor_right = 1.0
	margin.anchor_bottom = 0.96
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_hud_root.add_child(margin)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(outer_vbox)

	# --- TOP ROW: Optional F3 Debug + Kairo Companion Chip (Left) | Sleek 1-Line Objective Toast (Right) ---
	var top_hbox := HBoxContainer.new()
	top_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.add_child(top_hbox)

	var top_left_stack := VBoxContainer.new()
	_top_left_stack = top_left_stack
	top_left_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_left_stack.add_theme_constant_override("separation", 5)
	top_hbox.add_child(top_left_stack)

	_debug_panel = _create_pixel_card(Color("#32455c"))
	_debug_panel.visible = false
	top_left_stack.add_child(_debug_panel)
	var dbg_hbox := HBoxContainer.new()
	dbg_hbox.add_theme_constant_override("separation", 8)
	_debug_panel.add_child(dbg_hbox)
	_debug_label = Label.new()
	_debug_label.add_theme_font_size_override("font_size", 10)
	_debug_label.add_theme_color_override("font_color", Color("#7d94ad"))
	dbg_hbox.add_child(_debug_label)
	_debug_god_btn = Button.new()
	_debug_god_btn.text = "[GOD: OFF]"
	_debug_god_btn.focus_mode = Control.FOCUS_NONE
	_debug_god_btn.add_theme_font_size_override("font_size", 10)
	_debug_god_btn.pressed.connect(func() -> void:
		GameState.toggle_god_mode()
	)
	dbg_hbox.add_child(_debug_god_btn)

	# Compact Top-Left Companion Chip (KAIRO — visible only when recruited AND actively following)
	_companion_chip_panel = PanelContainer.new()
	_companion_chip_panel.name = "CompanionKairoChip"
	_companion_chip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_companion_chip_panel.visible = GameState.companion_kairo_recruited and GameState.companion_kairo_following
	var cc_style := StyleBoxFlat.new()
	cc_style.bg_color = Color(0.032, 0.048, 0.078, 0.84)
	cc_style.border_color = Color("#b87c32")
	cc_style.set_border_width_all(2)
	cc_style.set_corner_radius_all(0)
	cc_style.content_margin_left = 6
	cc_style.content_margin_right = 8
	cc_style.content_margin_top = 4
	cc_style.content_margin_bottom = 4
	_companion_chip_panel.add_theme_stylebox_override("panel", cc_style)
	top_left_stack.add_child(_companion_chip_panel)

	var cc_hbox := HBoxContainer.new()
	cc_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc_hbox.add_theme_constant_override("separation", 7)
	_companion_chip_panel.add_child(cc_hbox)

	var port_frame := PanelContainer.new()
	port_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pf_style := StyleBoxFlat.new()
	pf_style.bg_color = Color(0.05, 0.075, 0.115, 0.96)
	pf_style.border_color = Color("#e8a848")
	pf_style.set_border_width_all(1)
	pf_style.set_corner_radius_all(0)
	pf_style.set_content_margin_all(1)
	port_frame.add_theme_stylebox_override("panel", pf_style)
	cc_hbox.add_child(port_frame)

	_companion_portrait = TextureRect.new()
	_companion_portrait.texture = PixelArtFactory.get_portrait_texture("kairo")
	_companion_portrait.custom_minimum_size = Vector2(28, 28)
	_companion_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_companion_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_companion_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_companion_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	port_frame.add_child(_companion_portrait)

	var cc_vbox := VBoxContainer.new()
	cc_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc_vbox.add_theme_constant_override("separation", 3)
	cc_hbox.add_child(cc_vbox)

	var cc_title_row := HBoxContainer.new()
	cc_title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc_title_row.add_theme_constant_override("separation", 8)
	cc_vbox.add_child(cc_title_row)

	_companion_name_lbl = Label.new()
	_companion_name_lbl.text = "KAIRO"
	_companion_name_lbl.add_theme_font_size_override("font_size", 10)
	_companion_name_lbl.add_theme_color_override("font_color", Color("#ffcf7a"))
	cc_title_row.add_child(_companion_name_lbl)

	_companion_assist_lbl = Label.new()
	_companion_assist_lbl.text = "BLITZ [C]"
	_companion_assist_lbl.add_theme_font_size_override("font_size", 9)
	_companion_assist_lbl.add_theme_color_override("font_color", Color("#ffe26a"))
	cc_title_row.add_child(_companion_assist_lbl)

	var cc_hp_bezel := PanelContainer.new()
	cc_hp_bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chb_style := StyleBoxFlat.new()
	chb_style.bg_color = Color(0.03, 0.04, 0.06, 0.96)
	chb_style.border_color = Color("#3a4e63")
	chb_style.set_border_width_all(1)
	chb_style.set_corner_radius_all(0)
	chb_style.set_content_margin_all(2)
	cc_hp_bezel.add_theme_stylebox_override("panel", chb_style)
	cc_vbox.add_child(cc_hp_bezel)

	var cc_hp_box := HBoxContainer.new()
	cc_hp_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc_hp_box.add_theme_constant_override("separation", 2)
	cc_hp_bezel.add_child(cc_hp_box)
	_companion_hp_segments.clear()
	for _ci in range(8):
		var cpip := ColorRect.new()
		cpip.custom_minimum_size = Vector2(10, 6)
		cpip.color = Color("#ffae38")
		cpip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cc_hp_box.add_child(cpip)
		_companion_hp_segments.append(cpip)

	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hbox.add_child(top_spacer)

	var right_stack := VBoxContainer.new()
	right_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_stack.add_theme_constant_override("separation", 4)
	top_hbox.add_child(right_stack)

	_objective_panel = _create_objective_pill_card()
	right_stack.add_child(_objective_panel)

	var obj_hbox := HBoxContainer.new()
	obj_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obj_hbox.add_theme_constant_override("separation", 10)
	_objective_panel.add_child(obj_hbox)

	_objective_label = Label.new()
	_objective_label.add_theme_font_size_override("font_size", 12)
	_objective_label.add_theme_color_override("font_color", Color("#eaf3fc"))
	obj_hbox.add_child(_objective_label)

	_act3_badge_label = Label.new()
	_act3_badge_label.text = "[ACT 3 COMPLETE]"
	_act3_badge_label.visible = false
	_act3_badge_label.add_theme_font_size_override("font_size", 11)
	_act3_badge_label.add_theme_color_override("font_color", Color("#64f4ff"))
	obj_hbox.add_child(_act3_badge_label)

	_west_fringe_tag = Label.new()
	_west_fringe_tag.name = "WestFringeSignifier"
	_west_fringe_tag.text = "[<- WEST FRINGE // LAST HARVEST]"
	_west_fringe_tag.visible = false
	_west_fringe_tag.add_theme_font_size_override("font_size", 11)
	_west_fringe_tag.add_theme_color_override("font_color", Color("#ffbe5c"))
	obj_hbox.add_child(_west_fringe_tag)

	var cam_tag := Label.new()
	_cam_tag = cam_tag
	cam_tag.text = "[V] CAM"
	cam_tag.add_theme_font_size_override("font_size", 11)
	cam_tag.add_theme_color_override("font_color", Color("#e8a848"))
	obj_hbox.add_child(cam_tag)

	var pda_btn := Button.new()
	_pda_btn = pda_btn
	pda_btn.name = "HUDPdaButton"
	pda_btn.text = "[TAB] PDA"
	pda_btn.focus_mode = Control.FOCUS_NONE
	pda_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	pda_btn.add_theme_font_size_override("font_size", 11)
	if _is_mobile_hud:
		ShadowUITheme.apply_button(pda_btn, Color("#4ecdc4"), ShadowUITheme.PAL_BORDER_BRIGHT, ShadowUITheme.PAL_BORDER_MID, 8, 4)
	else:
		pda_btn.add_theme_color_override("font_color", Color("#4ecdc4"))
		var pbtn_n := StyleBoxFlat.new()
		pbtn_n.bg_color = Color(0.06, 0.10, 0.15, 0.90)
		pbtn_n.border_color = Color("#2e5866")
		pbtn_n.set_border_width_all(1)
		pbtn_n.set_content_margin_all(3)
		pda_btn.add_theme_stylebox_override("normal", pbtn_n)
		var pbtn_h := pbtn_n.duplicate() as StyleBoxFlat
		pbtn_h.border_color = Color("#4ecdc4")
		pda_btn.add_theme_stylebox_override("hover", pbtn_h)
		pda_btn.add_theme_stylebox_override("pressed", pbtn_h)
	pda_btn.pressed.connect(_open_pda_from_hud)
	obj_hbox.add_child(pda_btn)

	_mobile_pills_spacer = Control.new()
	_mobile_pills_spacer.name = "MobileTopPillsSpacer"
	_mobile_pills_spacer.visible = false
	_mobile_pills_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hbox.add_child(_mobile_pills_spacer)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_toast_label.visible = false
	_toast_label.add_theme_font_size_override("font_size", 12)
	_toast_label.add_theme_color_override("font_color", Color("#e8a848"))
	_toast_label.add_theme_color_override("font_outline_color", Color("#05080d"))
	_toast_label.add_theme_constant_override("outline_size", 3)
	right_stack.add_child(_toast_label)

	# --- UPPER CENTER: District Crossing Banner & Boss Health Bar ---
	var upper_center := CenterContainer.new()
	upper_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.add_child(upper_center)

	var banner_stack := VBoxContainer.new()
	banner_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_stack.add_theme_constant_override("separation", 6)
	upper_center.add_child(banner_stack)

	_district_banner_panel = _create_pixel_card(Color("#4ecdc4"), 0.86)
	_district_banner_panel.visible = false
	banner_stack.add_child(_district_banner_panel)

	var db_vbox := VBoxContainer.new()
	db_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	db_vbox.add_theme_constant_override("separation", 2)
	_district_banner_panel.add_child(db_vbox)

	_district_title_label = Label.new()
	_district_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_district_title_label.add_theme_font_size_override("font_size", 15)
	_district_title_label.add_theme_color_override("font_color", Color("#eaf4ff"))
	db_vbox.add_child(_district_title_label)

	_district_sub_label = Label.new()
	_district_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_district_sub_label.add_theme_font_size_override("font_size", 11)
	_district_sub_label.add_theme_color_override("font_color", Color("#4ecdc4"))
	db_vbox.add_child(_district_sub_label)

	_boss_panel = _create_pixel_card(Color("#ff3b4e"), 0.88)
	_boss_panel.custom_minimum_size = Vector2(360, 0)
	_boss_panel.visible = false
	banner_stack.add_child(_boss_panel)

	var boss_vbox := VBoxContainer.new()
	boss_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_vbox.add_theme_constant_override("separation", 4)
	_boss_panel.add_child(boss_vbox)

	_boss_name_label = Label.new()
	_boss_name_label.text = "SPIRECORP SECTOR WARDEN"
	_boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name_label.add_theme_font_size_override("font_size", 12)
	_boss_name_label.add_theme_color_override("font_color", Color("#ff8a96"))
	boss_vbox.add_child(_boss_name_label)

	var boss_bezel := PanelContainer.new()
	boss_bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bb_style := StyleBoxFlat.new()
	bb_style.bg_color = Color(0.05, 0.025, 0.035, 0.94)
	bb_style.border_color = Color("#7a2835")
	bb_style.set_border_width_all(1)
	bb_style.set_corner_radius_all(0)
	bb_style.set_content_margin_all(2)
	boss_bezel.add_theme_stylebox_override("panel", bb_style)
	boss_vbox.add_child(boss_bezel)

	var boss_seg_box := HBoxContainer.new()
	boss_seg_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_seg_box.add_theme_constant_override("separation", 2)
	boss_bezel.add_child(boss_seg_box)
	for _bi in range(24):
		var bpip := ColorRect.new()
		bpip.custom_minimum_size = Vector2(12, 8)
		bpip.color = Color("#ff3b4e")
		bpip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		boss_seg_box.add_child(bpip)
		_boss_hp_segments.append(bpip)

	# --- CENTER SPACER ---
	var mid_spacer := Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.add_child(mid_spacer)

	# --- BOTTOM ROW: Compact Diegetic Cluster (Left) + World Prompts / Slow-Mo Tutorial (Center) ---
	var bot_hbox := HBoxContainer.new()
	bot_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_hbox.alignment = BoxContainer.ALIGNMENT_END
	outer_vbox.add_child(bot_hbox)

	# Replaced-Style Tight Tactical Vitals Cluster (Desktop: Bottom-Left | Mobile: Top-Left clear of touch pad)
	# On mobile, outer frame uses crisp SHADOW Series 9-slice border while preserving 100% of vibrant HP/RAM/Weapon/Resource colors inside.
	var vitals_panel := PanelContainer.new()
	_vitals_panel = vitals_panel
	vitals_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _is_mobile_hud:
		ShadowUITheme.apply_compact_panel(vitals_panel, 9, ShadowUITheme.PAL_BORDER_PACK, Color(0.028, 0.042, 0.068, 0.88), 2)
		if _top_left_stack != null:
			# Reserve clean 20px top-left safe-area slot for MobileFPSOverlay pill (mobile ONLY)
			var fps_spacer := Control.new()
			fps_spacer.name = "MobileFPSSpacer"
			fps_spacer.custom_minimum_size = Vector2(72.0, 20.0)
			fps_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_top_left_stack.add_child(fps_spacer)
			_top_left_stack.move_child(fps_spacer, 0)
			_top_left_stack.add_child(vitals_panel)
			_top_left_stack.move_child(vitals_panel, 1)
		else:
			bot_hbox.add_child(vitals_panel)
	else:
		var vp_style := StyleBoxFlat.new()
		vp_style.bg_color = Color(0.028, 0.042, 0.068, 0.88)
		vp_style.border_color = Color("#293b4f")
		vp_style.set_border_width_all(2)
		vp_style.set_corner_radius_all(0)
		vp_style.set_content_margin_all(7)
		vitals_panel.add_theme_stylebox_override("panel", vp_style)
		bot_hbox.add_child(vitals_panel)

	var vitals_split := HBoxContainer.new()
	vitals_split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals_split.add_theme_constant_override("separation", 8)
	vitals_panel.add_child(vitals_split)

	# Left: Crisp Pixel Sidearm Silhouette Frame + Charge Pips
	var gun_frame := PanelContainer.new()
	gun_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gf_style := StyleBoxFlat.new()
	gf_style.bg_color = Color(0.045, 0.065, 0.10, 0.94)
	gf_style.border_color = Color("#344a61")
	gf_style.set_border_width_all(1)
	gf_style.set_corner_radius_all(0)
	gf_style.set_content_margin_all(4)
	gun_frame.add_theme_stylebox_override("panel", gf_style)
	vitals_split.add_child(gun_frame)

	var gun_vbox := VBoxContainer.new()
	gun_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gun_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	gun_vbox.add_theme_constant_override("separation", 3)
	gun_frame.add_child(gun_vbox)

	var sidearm_tex := TextureRect.new()
	sidearm_tex.texture = PixelArtFactory.get_ui_icon("hud_sidearm")
	sidearm_tex.custom_minimum_size = Vector2(38, 22)
	sidearm_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sidearm_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sidearm_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gun_vbox.add_child(sidearm_tex)

	var pip_box := HBoxContainer.new()
	pip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip_box.alignment = BoxContainer.ALIGNMENT_CENTER
	pip_box.add_theme_constant_override("separation", 2)
	gun_vbox.add_child(pip_box)
	for _si in range(5):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(6, 4)
		pip.color = Color("#1e2630")
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip_box.add_child(pip)
		_sidearm_pips.append(pip)

	_sidearm_label = Label.new()
	_sidearm_label.text = "0%"
	_sidearm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sidearm_label.add_theme_font_size_override("font_size", 9)
	_sidearm_label.add_theme_color_override("font_color", Color("#9ab0c7"))
	gun_vbox.add_child(_sidearm_label)

	# Right: Segmented HP Blocks, Segmented Cyan RAM Cells, Discreet [GOD MODE] Tag & Resources
	var vitals_vbox := VBoxContainer.new()
	vitals_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals_vbox.add_theme_constant_override("separation", 5)
	vitals_split.add_child(vitals_vbox)

	var hp_row := HBoxContainer.new()
	hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_theme_constant_override("separation", 6)
	vitals_vbox.add_child(hp_row)
	hp_row.add_child(_make_icon("hp"))

	var hp_bezel := PanelContainer.new()
	hp_bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hb_style := StyleBoxFlat.new()
	hb_style.bg_color = Color(0.035, 0.045, 0.065, 0.96)
	hb_style.border_color = Color("#3a4e63")
	hb_style.set_border_width_all(1)
	hb_style.set_corner_radius_all(0)
	hb_style.set_content_margin_all(2)
	hp_bezel.add_theme_stylebox_override("panel", hb_style)
	hp_row.add_child(hp_bezel)

	var hp_seg_box := HBoxContainer.new()
	hp_seg_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_seg_box.add_theme_constant_override("separation", 2)
	hp_bezel.add_child(hp_seg_box)
	for _hi in range(12):
		var hpip := ColorRect.new()
		hpip.custom_minimum_size = Vector2(9, 9)
		hpip.color = Color("#e04a5d")
		hpip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hp_seg_box.add_child(hpip)
		_hp_segments.append(hpip)

	_hp_label = Label.new()
	_hp_label.text = "100/100"
	_hp_label.add_theme_font_size_override("font_size", 10)
	_hp_label.add_theme_color_override("font_color", Color("#dbe6f2"))
	hp_row.add_child(_hp_label)

	_god_badge = Label.new()
	_god_badge.text = "[GOD MODE]"
	_god_badge.visible = GameState.god_mode
	_god_badge.add_theme_font_size_override("font_size", 10)
	_god_badge.add_theme_color_override("font_color", Color("#ffd86b"))
	hp_row.add_child(_god_badge)

	var ram_row := HBoxContainer.new()
	ram_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ram_row.add_theme_constant_override("separation", 5)
	vitals_vbox.add_child(ram_row)
	ram_row.add_child(_make_icon("ram"))

	var ram_bezel := PanelContainer.new()
	ram_bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rb_style := StyleBoxFlat.new()
	rb_style.bg_color = Color(0.035, 0.05, 0.072, 0.96)
	rb_style.border_color = Color("#28555c")
	rb_style.set_border_width_all(1)
	rb_style.set_corner_radius_all(0)
	rb_style.set_content_margin_all(2)
	ram_bezel.add_theme_stylebox_override("panel", rb_style)
	ram_row.add_child(ram_bezel)

	_ram_box = HBoxContainer.new()
	_ram_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ram_box.add_theme_constant_override("separation", 2)
	ram_bezel.add_child(_ram_box)

	var res_row := HBoxContainer.new()
	res_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_row.add_theme_constant_override("separation", 8)
	vitals_vbox.add_child(res_row)
	_scrap_lbl = _add_res_counter(res_row, "scrap", "10", Color("#e8a848"))
	_credits_lbl = _add_res_counter(res_row, "credits", "0", Color("#ffd86b"))
	_chips_lbl = _add_res_counter(res_row, "data_chips", "0", Color("#4ecdc4"))
	_cells_lbl = _add_res_counter(res_row, "power_cells", "0", Color("#d4fffb"))
	_stims_lbl = _add_res_counter(res_row, "med_stims", "1", Color("#e04a5d"))

	# Center Prompts & Slow-Mo Tutorials
	var bot_center := CenterContainer.new()
	bot_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_hbox.add_child(bot_center)

	var prompt_vbox := VBoxContainer.new()
	prompt_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_vbox.add_theme_constant_override("separation", 5)
	bot_center.add_child(prompt_vbox)

	_callout_label = Label.new()
	_callout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_label.visible = false
	_callout_label.add_theme_font_size_override("font_size", 14)
	prompt_vbox.add_child(_callout_label)

	_tutorial_panel = _create_pixel_card(Color("#ffe24a"), 0.92)
	_tutorial_panel.visible = false
	prompt_vbox.add_child(_tutorial_panel)

	_tutorial_label = Label.new()
	_tutorial_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tutorial_label.add_theme_font_size_override("font_size", 14)
	_tutorial_panel.add_child(_tutorial_label)

	_prompt_panel = _create_pixel_card(Color("#4ecdc4"), 0.88)
	_prompt_panel.visible = false
	if _is_mobile_hud:
		_prompt_panel.gui_input.connect(_on_mobile_prompt_panel_gui_input)
	prompt_vbox.add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 12)
	_prompt_label.add_theme_color_override("font_color", Color("#7af5e8"))
	_prompt_panel.add_child(_prompt_label)

	_onboarding_panel = _create_pixel_card(Color("#e8a848"), 0.85)
	prompt_vbox.add_child(_onboarding_panel)

	var onb_lbl := Label.new()
	onb_lbl.text = "[A/D] MOVE  •  [W/S] DEPTH / STAIRS  •  [SPACE] JUMP"
	onb_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	onb_lbl.add_theme_font_size_override("font_size", 11)
	onb_lbl.add_theme_color_override("font_color", Color("#e8a848"))
	_onboarding_panel.add_child(onb_lbl)

	_build_context_hint_ui()
	_build_waypoint_ui()
	_build_radio_comms_ui()
	_build_boss_intro_ui()


func _make_icon(icon_key: String) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = PixelArtFactory.get_ui_icon(icon_key)
	tr.custom_minimum_size = Vector2(16, 16)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _add_res_counter(parent: HBoxContainer, icon_key: String, init_text: String, col: Color) -> Label:
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 3)
	parent.add_child(box)
	box.add_child(_make_icon(icon_key))

	var lbl := Label.new()
	lbl.text = init_text
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", col)
	box.add_child(lbl)
	return lbl


func _create_objective_pill_card() -> PanelContainer:
	# Sleek #090e17 @ 80% alpha pixel-bordered pill ensuring readability over bright neon signs
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0353, 0.0549, 0.0902, 0.80)
	style.border_color = Color("#3a5a75")
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _create_pixel_card(border_col: Color, alpha: float = 0.86) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0353, 0.0549, 0.0902, alpha)
	style.border_color = border_col
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _on_district_changed(district_id: String) -> void:
	var spec: Dictionary = GameState.DISTRICTS.get(district_id, {})
	if spec.is_empty():
		return
	if _district_title_label != null:
		_district_title_label.text = str(spec.get("title", district_id.to_upper()))
	if _district_sub_label != null:
		_district_sub_label.text = str(spec.get("subtitle", ""))
	_district_banner_timer = 2.8


func _on_boss_status_changed(active: bool, hp_val: float, max_hp_val: float, boss_name: String) -> void:
	var was_active := _boss_active
	_boss_active = active
	_boss_hp_val = clampf(hp_val, 0.0, maxf(1.0, max_hp_val))
	_boss_hp_max = maxf(1.0, max_hp_val)
	if _boss_name_label != null and not boss_name.is_empty():
		_boss_name_label.text = boss_name
	var ratio := clampf(_boss_hp_val / _boss_hp_max, 0.0, 1.0)
	var lit_count := int(ceil(ratio * float(_boss_hp_segments.size())))
	if _boss_hp_val <= 0.0:
		lit_count = 0
	for bi in range(_boss_hp_segments.size()):
		_boss_hp_segments[bi].color = Color("#ff3b4e") if (bi < lit_count) else Color("#1c1015")

	if active and _boss_hp_val > 0.0 and not boss_name.is_empty():
		var spec := _resolve_boss_intro_spec(boss_name)
		var bid := str(spec.get("id", ""))
		if not bid.is_empty() and not _shown_boss_intros.has(bid):
			_shown_boss_intros[bid] = true
			if not GameState.is_ui_open() and (get_tree() == null or not get_tree().paused):
				_start_boss_intro(spec)
			else:
				_boss_bar_reveal_alpha = 1.0
		elif not was_active:
			_boss_bar_reveal_alpha = 1.0
	elif not active and _boss_intro_phase != BossIntroPhase.IDLE:
		cancel_boss_intro()


# ==============================================================================
# PART 4: CINEMATIC BOSS INTRO LETTERBOXING & RETRO-PIXEL TITLE CARD
# ==============================================================================

func _resolve_boss_intro_spec(boss_name: String) -> Dictionary:
	var up := boss_name.to_upper()
	if up.contains("DIRECTOR ORLOV") or up.contains("DIRECTOR VEX") or up.contains("LAZARUS PRIME"):
		return {
			"id": "lazarus_prime",
			"title": "DIRECTOR ORLOV // LAZARUS PRIME",
			"subtitle": "SYNDICATE BIO-LAB ARCHITECT",
			"accent": Color("#ff3558"),
		}
	if up.contains("VARKEN") or up.contains("EXO-COMMANDER"):
		return {
			"id": "exo_commander",
			"title": "EXO-COMMANDER VARKEN",
			"subtitle": "PORT SECTOR 07 HARBOR WARDEN",
			"accent": Color("#ff4d6d"),
		}
	if up.contains("CHROME WARDEN") or up.contains("CYBER_ENFORCER") or up.contains("T-MART"):
		return {
			"id": "cyber_enforcer",
			"title": "CHROME WARDEN",
			"subtitle": "SECTOR 04 ENFORCEMENT CAPTAIN",
			"accent": Color("#5ce8ff"),
		}
	if up.contains("JUGGERNAUT"):
		return {
			"id": "juggernaut",
			"title": "SECTOR JUGGERNAUT",
			"subtitle": "HEAVY RIOT EXO-UNIT",
			"accent": Color("#ff7654"),
		}
	return {
		"id": up.strip_edges().to_lower().replace(" ", "_"),
		"title": up.strip_edges(),
		"subtitle": "HIGH-THREAT SECTOR TARGET",
		"accent": Color("#ff3b4e"),
	}


func _build_boss_intro_ui() -> void:
	_boss_intro_overlay = Control.new()
	_boss_intro_overlay.name = "BossIntroCinematicOverlay"
	_boss_intro_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_intro_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_intro_overlay.z_index = 25
	_hud_root.add_child(_boss_intro_overlay)

	# 2.39:1 matte-black top & bottom letterbox bars (retract fully to 0 height when idle)
	_boss_intro_bar_top = ColorRect.new()
	_boss_intro_bar_top.name = "BossIntroLetterboxTop"
	_boss_intro_bar_top.anchor_left = 0.0
	_boss_intro_bar_top.anchor_right = 1.0
	_boss_intro_bar_top.anchor_top = 0.0
	_boss_intro_bar_top.anchor_bottom = 0.0
	_boss_intro_bar_top.color = Color(0.008, 0.010, 0.016, 0.98)
	_boss_intro_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_intro_bar_top.visible = false
	_boss_intro_overlay.add_child(_boss_intro_bar_top)

	_boss_intro_bar_bot = ColorRect.new()
	_boss_intro_bar_bot.name = "BossIntroLetterboxBot"
	_boss_intro_bar_bot.anchor_left = 0.0
	_boss_intro_bar_bot.anchor_right = 1.0
	_boss_intro_bar_bot.anchor_top = 1.0
	_boss_intro_bar_bot.anchor_bottom = 1.0
	_boss_intro_bar_bot.color = Color(0.008, 0.010, 0.016, 0.98)
	_boss_intro_bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_intro_bar_bot.visible = false
	_boss_intro_overlay.add_child(_boss_intro_bar_bot)

	# Stylized lower-third retro-pixel Boss Title Card anchored cleanly above bottom bar
	_boss_intro_card_anchor = Control.new()
	_boss_intro_card_anchor.name = "BossIntroTitleAnchor"
	_boss_intro_card_anchor.anchor_left = 0.22
	_boss_intro_card_anchor.anchor_right = 0.78
	_boss_intro_card_anchor.anchor_top = 0.720
	_boss_intro_card_anchor.anchor_bottom = 0.888
	_boss_intro_card_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_intro_overlay.add_child(_boss_intro_card_anchor)

	var card_center := CenterContainer.new()
	card_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_intro_card_anchor.add_child(card_center)

	_boss_intro_card = PanelContainer.new()
	_boss_intro_card.name = "BossIntroTitleCard"
	_boss_intro_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_intro_card.visible = false
	_boss_intro_card.custom_minimum_size = Vector2(460, 0)
	_boss_intro_card_style = StyleBoxFlat.new()
	_boss_intro_card_style.bg_color = Color(0.024, 0.032, 0.052, 0.88)
	_boss_intro_card_style.border_color = Color("#ff3558")
	_boss_intro_card_style.border_width_left = 3
	_boss_intro_card_style.border_width_right = 3
	_boss_intro_card_style.border_width_top = 1
	_boss_intro_card_style.border_width_bottom = 1
	_boss_intro_card_style.set_corner_radius_all(0)
	_boss_intro_card_style.content_margin_left = 20
	_boss_intro_card_style.content_margin_right = 20
	_boss_intro_card_style.content_margin_top = 9
	_boss_intro_card_style.content_margin_bottom = 9
	_boss_intro_card.add_theme_stylebox_override("panel", _boss_intro_card_style)
	card_center.add_child(_boss_intro_card)

	var cvbox := VBoxContainer.new()
	cvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cvbox.add_theme_constant_override("separation", 4)
	_boss_intro_card.add_child(cvbox)

	_boss_intro_tag_label = Label.new()
	_boss_intro_tag_label.text = "// HOSTILE BOSS SIGNATURE DETECTED"
	_boss_intro_tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_intro_tag_label.add_theme_font_size_override("font_size", 9)
	_boss_intro_tag_label.add_theme_color_override("font_color", Color("#ff8a96"))
	cvbox.add_child(_boss_intro_tag_label)

	_boss_intro_title_label = Label.new()
	_boss_intro_title_label.text = "DIRECTOR ORLOV // LAZARUS PRIME"
	_boss_intro_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_intro_title_label.add_theme_font_size_override("font_size", 20)
	_boss_intro_title_label.add_theme_color_override("font_color", Color("#f2f7ff"))
	_boss_intro_title_label.add_theme_color_override("font_outline_color", Color("#05080f"))
	_boss_intro_title_label.add_theme_constant_override("outline_size", 4)
	cvbox.add_child(_boss_intro_title_label)

	_boss_intro_rule = ColorRect.new()
	_boss_intro_rule.name = "BossIntroAccentRule"
	_boss_intro_rule.custom_minimum_size = Vector2(360, 2)
	_boss_intro_rule.color = Color("#ff3558")
	_boss_intro_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cvbox.add_child(_boss_intro_rule)

	_boss_intro_subtitle_label = Label.new()
	_boss_intro_subtitle_label.text = "SYNDICATE BIO-LAB ARCHITECT"
	_boss_intro_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_intro_subtitle_label.add_theme_font_size_override("font_size", 11)
	_boss_intro_subtitle_label.add_theme_color_override("font_color", Color("#ffd86b"))
	cvbox.add_child(_boss_intro_subtitle_label)


func _start_boss_intro(spec: Dictionary) -> void:
	var accent: Color = spec.get("accent", Color("#ff3558"))
	_boss_intro_active_id = str(spec.get("id", ""))
	if _boss_intro_title_label != null:
		_boss_intro_title_label.text = str(spec.get("title", "BOSS"))
	if _boss_intro_subtitle_label != null:
		_boss_intro_subtitle_label.text = str(spec.get("subtitle", ""))
		_boss_intro_subtitle_label.add_theme_color_override("font_color", accent.lerp(Color("#ffe599"), 0.35))
	if _boss_intro_tag_label != null:
		_boss_intro_tag_label.add_theme_color_override("font_color", accent.lerp(Color.WHITE, 0.25))
	if _boss_intro_card_style != null:
		_boss_intro_card_style.border_color = accent
	if _boss_intro_rule != null:
		_boss_intro_rule.color = accent

	_boss_intro_phase = BossIntroPhase.SLIDE_IN
	_boss_intro_timer = 0.0
	_boss_intro_bar_ratio = 0.0
	_boss_bar_reveal_alpha = 0.0
	_apply_boss_intro_visuals(0.0, 0.0)


func cancel_boss_intro() -> void:
	_boss_intro_phase = BossIntroPhase.IDLE
	_boss_intro_timer = 0.0
	_boss_intro_bar_ratio = 0.0
	_boss_bar_reveal_alpha = 1.0
	_apply_boss_intro_visuals(0.0, 0.0)


func _update_boss_intro(real_dt: float) -> void:
	if _boss_intro_phase == BossIntroPhase.IDLE:
		return
	if GameState.is_ui_open() or (get_tree() != null and get_tree().paused):
		cancel_boss_intro()
		return

	_boss_intro_timer += real_dt
	match _boss_intro_phase:
		BossIntroPhase.SLIDE_IN:
			var t := clampf(_boss_intro_timer / BOSS_INTRO_SLIDE_IN_SEC, 0.0, 1.0)
			var ease_out := 1.0 - pow(1.0 - t, 3.0)
			_boss_intro_bar_ratio = BOSS_INTRO_BAR_HEIGHT_RATIO * ease_out
			var card_alpha := clampf((t - 0.28) / 0.72, 0.0, 1.0)
			_apply_boss_intro_visuals(_boss_intro_bar_ratio, card_alpha)
			if _boss_intro_timer >= BOSS_INTRO_SLIDE_IN_SEC:
				_boss_intro_phase = BossIntroPhase.HOLD
				_boss_intro_timer = 0.0
		BossIntroPhase.HOLD:
			_boss_intro_bar_ratio = BOSS_INTRO_BAR_HEIGHT_RATIO
			_apply_boss_intro_visuals(_boss_intro_bar_ratio, 1.0)
			if _boss_intro_timer >= BOSS_INTRO_HOLD_SEC:
				_boss_intro_phase = BossIntroPhase.RETRACT
				_boss_intro_timer = 0.0
		BossIntroPhase.RETRACT:
			var t := clampf(_boss_intro_timer / BOSS_INTRO_RETRACT_SEC, 0.0, 1.0)
			var smooth_t := t * t * (3.0 - 2.0 * t)
			_boss_intro_bar_ratio = BOSS_INTRO_BAR_HEIGHT_RATIO * (1.0 - smooth_t)
			var card_alpha := clampf(1.0 - (t / 0.65), 0.0, 1.0)
			_apply_boss_intro_visuals(_boss_intro_bar_ratio, card_alpha)
			if _boss_intro_timer >= BOSS_INTRO_RETRACT_SEC:
				_boss_intro_phase = BossIntroPhase.IDLE
				_boss_intro_timer = 0.0
				_boss_intro_bar_ratio = 0.0
				_apply_boss_intro_visuals(0.0, 0.0)


func _apply_boss_intro_visuals(bar_ratio: float, card_alpha: float) -> void:
	var clamped_bar := clampf(bar_ratio, 0.0, BOSS_INTRO_BAR_HEIGHT_RATIO)
	var show_bars := clamped_bar > 0.0005
	if _boss_intro_bar_top != null:
		_boss_intro_bar_top.anchor_top = 0.0
		_boss_intro_bar_top.anchor_bottom = clamped_bar if show_bars else 0.0
		_boss_intro_bar_top.visible = show_bars
	if _boss_intro_bar_bot != null:
		_boss_intro_bar_bot.anchor_top = (1.0 - clamped_bar) if show_bars else 1.0
		_boss_intro_bar_bot.anchor_bottom = 1.0
		_boss_intro_bar_bot.visible = show_bars
	if _boss_intro_card != null:
		var clamped_a := clampf(card_alpha, 0.0, 1.0)
		_boss_intro_card.visible = clamped_a > 0.01
		_boss_intro_card.modulate.a = clamped_a
	# Smoothly duck outer HUD chrome while 9% cinematic bars are expanded so bars NEVER clip HUD cards
	var hud_duck := clampf(1.0 - clampf((clamped_bar - 0.02) / 0.055, 0.0, 1.0), 0.0, 1.0)
	if _hud_margin != null:
		_hud_margin.modulate.a = hud_duck
	if _waypoint_panel != null:
		_waypoint_panel.modulate.a = _waypoint_alpha * hud_duck


func is_boss_intro_active() -> bool:
	return _boss_intro_phase != BossIntroPhase.IDLE


func get_boss_intro_phase_name() -> String:
	match _boss_intro_phase:
		BossIntroPhase.SLIDE_IN:
			return "SLIDE_IN"
		BossIntroPhase.HOLD:
			return "HOLD"
		BossIntroPhase.RETRACT:
			return "RETRACT"
		_:
			return "IDLE"


func get_boss_intro_bar_height_ratio() -> float:
	return _boss_intro_bar_ratio


func get_boss_intro_title_text() -> String:
	return _boss_intro_title_label.text if _boss_intro_title_label != null else ""


func get_boss_intro_subtitle_text() -> String:
	return _boss_intro_subtitle_label.text if _boss_intro_subtitle_label != null else ""


func has_boss_intro_triggered(boss_id: String) -> bool:
	return _shown_boss_intros.has(boss_id)


func reset_boss_intro_history() -> void:
	_shown_boss_intros.clear()
	cancel_boss_intro()


func _update_citizen_speech_bubbles(delta: float = 0.0) -> void:
	if _floating_layer == null or _player_ref == null or DisplayServer.get_name() == "headless":
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or GameState.is_ui_open() or (_companion_bark_tooltip != null and _companion_bark_tooltip.visible):
		if _ambient_tooltip != null:
			_ambient_tooltip.visible = false
		return

	# Throttle group tree scan to ~11 Hz while smoothly tracking screen projection every frame
	_speech_scan_timer -= delta
	if _speech_scan_timer <= 0.0 or _cached_bark_npc == null or not is_instance_valid(_cached_bark_npc):
		_speech_scan_timer = HUD_SCAN_INTERVAL_SEC
		var best_npc: NPCContact = null
		var best_txt := ""
		var best_dist := 4.801
		var bark_nodes: Array = []
		bark_nodes.append_array(get_tree().get_nodes_in_group("ambient_citizens"))
		bark_nodes.append_array(get_tree().get_nodes_in_group("named_npcs"))
		for node in bark_nodes:
			var npc := node as NPCContact
			if npc == null or not is_instance_valid(npc):
				continue
			var txt := npc.get_ambient_bubble_text().strip_edges()
			if txt.is_empty():
				continue
			if absf(npc.global_position.y - _player_ref.global_position.y) > 2.4:
				continue
			var dist := Vector2(npc.global_position.x - _player_ref.global_position.x, npc.global_position.z - _player_ref.global_position.z).length()
			if dist <= 4.8 and dist < best_dist:
				var wpos_chk := npc.global_position + Vector3(0.0, 2.22, 0.0)
				if not cam.is_position_behind(wpos_chk):
					best_dist = dist
					best_npc = npc
					best_txt = txt
		_cached_bark_npc = best_npc
		_cached_bark_text = best_txt

	if _cached_bark_npc == null or not is_instance_valid(_cached_bark_npc) or _cached_bark_text.is_empty():
		if _ambient_tooltip != null:
			_ambient_tooltip.visible = false
		return

	var wpos := _cached_bark_npc.global_position + Vector3(0.0, 2.22, 0.0)
	if cam.is_position_behind(wpos):
		if _ambient_tooltip != null:
			_ambient_tooltip.visible = false
		return

	if _ambient_tooltip == null or not is_instance_valid(_ambient_tooltip):
		_ambient_tooltip = PanelContainer.new()
		_ambient_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tip_style := StyleBoxFlat.new()
		tip_style.bg_color = Color(0.025, 0.036, 0.058, 0.78)
		tip_style.border_color = Color("#2e455c")
		tip_style.set_border_width_all(1)
		tip_style.set_corner_radius_all(0)
		tip_style.content_margin_left = 6
		tip_style.content_margin_right = 6
		tip_style.content_margin_top = 3
		tip_style.content_margin_bottom = 3
		_ambient_tooltip.add_theme_stylebox_override("panel", tip_style)
		_ambient_tooltip_lbl = Label.new()
		_ambient_tooltip_lbl.add_theme_font_size_override("font_size", 9)
		_ambient_tooltip_lbl.add_theme_color_override("font_color", Color("#cfe0ee"))
		_ambient_tooltip.add_child(_ambient_tooltip_lbl)
		_floating_layer.add_child(_ambient_tooltip)

	_ambient_tooltip_lbl.text = _cached_bark_text
	var spos := cam.unproject_position(wpos)
	_ambient_tooltip.position = spos - Vector2(_ambient_tooltip.size.x * 0.5, _ambient_tooltip.size.y + 4.0)
	_ambient_tooltip.visible = true


func _update_companion_bark_bubble(delta: float = 0.0) -> void:
	if _floating_layer == null or DisplayServer.get_name() == "headless":
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or GameState.is_ui_open() or not GameState.companion_kairo_recruited:
		if _companion_bark_tooltip != null:
			_companion_bark_tooltip.visible = false
		return
	_kairo_lookup_timer -= delta
	if _cached_kairo_node == null or not is_instance_valid(_cached_kairo_node) or _kairo_lookup_timer <= 0.0:
		_kairo_lookup_timer = 0.50
		_cached_kairo_node = get_tree().get_first_node_in_group("companion_kairo") as Node3D
	var kairo := _cached_kairo_node
	if kairo == null or not is_instance_valid(kairo) or not kairo.has_method("get_active_bark_text"):
		if _companion_bark_tooltip != null:
			_companion_bark_tooltip.visible = false
		return
	var txt := str(kairo.call("get_active_bark_text")).strip_edges()
	var wpos := kairo.global_position + Vector3(0.0, 2.38, 0.0)
	if txt.is_empty() or cam.is_position_behind(wpos):
		if _companion_bark_tooltip != null:
			_companion_bark_tooltip.visible = false
		return
	if _companion_bark_tooltip == null or not is_instance_valid(_companion_bark_tooltip):
		_companion_bark_tooltip = PanelContainer.new()
		_companion_bark_tooltip.name = "CompanionBarkTooltip"
		_companion_bark_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var b_style := StyleBoxFlat.new()
		b_style.bg_color = Color(0.032, 0.044, 0.068, 0.84)
		b_style.border_color = Color("#c48636")
		b_style.set_border_width_all(1)
		b_style.set_corner_radius_all(0)
		b_style.content_margin_left = 7
		b_style.content_margin_right = 7
		b_style.content_margin_top = 3
		b_style.content_margin_bottom = 3
		_companion_bark_tooltip.add_theme_stylebox_override("panel", b_style)
		_companion_bark_lbl = Label.new()
		_companion_bark_lbl.add_theme_font_size_override("font_size", 10)
		_companion_bark_lbl.add_theme_color_override("font_color", Color("#ffe3ad"))
		_companion_bark_tooltip.add_child(_companion_bark_lbl)
		_floating_layer.add_child(_companion_bark_tooltip)

	_companion_bark_lbl.text = "KAIRO: \"%s\"" % txt
	var spos := cam.unproject_position(wpos)
	_companion_bark_tooltip.position = spos - Vector2(_companion_bark_tooltip.size.x * 0.5, _companion_bark_tooltip.size.y + 4.0)
	_companion_bark_tooltip.visible = true


func _on_companion_recruited_changed(companion_id: String, _recruited: bool) -> void:
	if companion_id != "kairo":
		return
	_refresh_companion_chip()


func _on_companion_status_changed(c_hp: float, c_max_hp: float, downed: bool, downed_timer: float, assist_cd: float, assist_max_cd: float) -> void:
	_companion_hp_val = c_hp
	_companion_hp_max = maxf(1.0, c_max_hp)
	_companion_downed = downed
	_companion_downed_timer = downed_timer
	_companion_assist_cd = assist_cd
	_companion_assist_max_cd = maxf(1.0, assist_max_cd)
	_refresh_companion_chip()


func _refresh_companion_chip() -> void:
	if _companion_chip_panel == null:
		return
	_companion_chip_panel.visible = GameState.companion_kairo_recruited and GameState.companion_kairo_following
	if not _companion_chip_panel.visible:
		return

	var hp_ratio := clampf(_companion_hp_val / maxf(1.0, _companion_hp_max), 0.0, 1.0)
	var lit := 0 if _companion_downed or _companion_hp_val <= 0.0 else int(ceil(hp_ratio * float(_companion_hp_segments.size())))
	var bar_col := Color("#ffae38") if hp_ratio > 0.45 else Color("#ff5c6c")
	for i in range(_companion_hp_segments.size()):
		_companion_hp_segments[i].color = bar_col if (i < lit) else Color("#18202c")

	if _companion_assist_lbl != null:
		var assist_key := ControlsGuidePanel.get_primary_key_label("companion_assist", "C")
		if _companion_downed:
			_companion_assist_lbl.text = "REBOOT %.1fs" % maxf(0.0, _companion_downed_timer)
			_companion_assist_lbl.add_theme_color_override("font_color", Color("#ff6878"))
		elif _companion_assist_cd > 0.05:
			_companion_assist_lbl.text = "CD %.1fs" % _companion_assist_cd
			_companion_assist_lbl.add_theme_color_override("font_color", Color("#9ab0c7"))
		else:
			_companion_assist_lbl.text = "BLITZ [%s]" % assist_key
			_companion_assist_lbl.add_theme_color_override("font_color", Color("#ffe26a"))


func is_companion_chip_visible() -> bool:
	return _companion_chip_panel != null and _companion_chip_panel.visible


func get_companion_assist_label_text() -> String:
	return _companion_assist_lbl.text if _companion_assist_lbl != null else ""


func _on_god_mode_changed(enabled: bool) -> void:
	if _god_badge != null:
		_god_badge.visible = enabled
	if _debug_god_btn != null:
		_debug_god_btn.text = "[GOD: ON]" if enabled else "[GOD: OFF]"
	_refresh_stats()


func _refresh_all() -> void:
	_refresh_stats()
	_refresh_inventory()
	_refresh_companion_chip()
	_on_god_mode_changed(GameState.god_mode)
	_sync_act3_badge()
	if _objective_label != null:
		_objective_label.text = GameState.get_objective_text()
		_objective_fade_timer = 5.0


func _sync_act3_badge() -> void:
	if _act3_badge_label == null:
		return
	var qm := get_node_or_null("/root/QuestManager")
	_act3_badge_label.visible = qm != null and bool(qm.get("act3_completed"))


func _refresh_stats() -> void:
	var hp_ratio := clampf(GameState.hp / maxf(1.0, GameState.max_hp), 0.0, 1.0)
	var lit_hp := int(ceil(hp_ratio * float(_hp_segments.size())))
	if GameState.hp <= 0.0:
		lit_hp = 0
	var hp_col := Color("#ffd86b") if GameState.god_mode else (Color("#e04a5d") if hp_ratio > 0.5 else (Color("#e8a848") if hp_ratio > 0.25 else Color("#ff5c6c")))
	for hi in range(_hp_segments.size()):
		_hp_segments[hi].color = hp_col if (hi < lit_hp) else Color("#18202c")
	if _hp_label != null:
		_hp_label.text = "%d/%d" % [int(round(GameState.hp)), int(round(GameState.max_hp))]
	if _god_badge != null:
		_god_badge.visible = GameState.god_mode

	if _ram_box != null:
		if _ram_segments.size() != GameState.max_ram:
			for c in _ram_box.get_children():
				_ram_box.remove_child(c)
				c.queue_free()
			_ram_segments.clear()
			for _i in range(GameState.max_ram):
				var seg := ColorRect.new()
				seg.custom_minimum_size = Vector2(16, 7)
				seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_ram_box.add_child(seg)
				_ram_segments.append(seg)

		var full_ram := int(floor(GameState.ram))
		for i in range(_ram_segments.size()):
			if i < full_ram:
				_ram_segments[i].color = Color("#4ecdc4")
			elif i == full_ram:
				_ram_segments[i].color = Color("#1b4d52")
			else:
				_ram_segments[i].color = Color("#1d242e")

	var filled_pips := int(floor(GameState.sidearm_energy / 20.0))
	for i in range(_sidearm_pips.size()):
		if GameState.sidearm_energy >= 100.0:
			_sidearm_pips[i].color = Color("#ffe066")
		elif i < filled_pips:
			_sidearm_pips[i].color = Color("#e8a848")
		else:
			_sidearm_pips[i].color = Color("#1e2630")

	if _sidearm_label != null:
		if GameState.sidearm_energy >= 100.0:
			_sidearm_label.text = "RDY[F]"
			_sidearm_label.add_theme_color_override("font_color", Color("#ffe066"))
		else:
			_sidearm_label.text = "%d%%" % int(GameState.sidearm_energy)
			_sidearm_label.add_theme_color_override("font_color", Color("#9ab0c7"))


func _refresh_inventory() -> void:
	if _scrap_lbl != null:
		_scrap_lbl.text = str(GameState.scrap)
	if _credits_lbl != null:
		_credits_lbl.text = str(GameState.credits)
	if _chips_lbl != null:
		_chips_lbl.text = str(GameState.data_chips)
	if _cells_lbl != null:
		_cells_lbl.text = str(GameState.power_cells)
	if _stims_lbl != null:
		_stims_lbl.text = str(GameState.med_stims)


func _on_quests_changed() -> void:
	_waypoint_scan_timer = 0.0
	_on_quest_updated(GameState.quest_stage, GameState.get_objective_text())


func _open_pda_from_hud() -> void:
	if get_tree() == null:
		return
	var pda := get_tree().get_first_node_in_group("wingman_pda")
	if pda != null and not GameState.is_ui_open() and pda.has_method("open_pda"):
		pda.call("open_pda", 0)


func _on_quest_updated(_stage: int, objective_text: String) -> void:
	_waypoint_scan_timer = 0.0
	_sync_act3_badge()
	if _objective_label != null:
		_objective_label.text = objective_text
		_objective_fade_timer = 5.0


func _on_notification_pushed(text: String) -> void:
	if _toast_label != null:
		_toast_label.text = text
		_toast_label.visible = true
		_toast_timer = 3.2
	_objective_fade_timer = maxf(_objective_fade_timer, 3.2)


# ==============================================================================
# SILENT NON-BLOCKING PORTRAIT RADIO COMMS BANNER (FIFO QUEUED, ZERO AUDIO)
# ==============================================================================

func _build_radio_comms_ui() -> void:
	_radio_banner_panel = PanelContainer.new()
	_radio_banner_panel.name = "RadioCommsBanner"
	_radio_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radio_banner_panel.visible = false
	_radio_banner_panel.z_index = 18

	_radio_banner_style = StyleBoxFlat.new()
	_radio_banner_style.bg_color = Color(0.030, 0.046, 0.078, 0.92)
	_radio_banner_style.border_color = Color("#4ecdc4")
	_radio_banner_style.set_border_width_all(2)
	_radio_banner_style.set_corner_radius_all(0)
	_radio_banner_style.content_margin_left = 8
	_radio_banner_style.content_margin_right = 10
	_radio_banner_style.content_margin_top = 7
	_radio_banner_style.content_margin_bottom = 7
	_radio_banner_panel.add_theme_stylebox_override("panel", _radio_banner_style)
	_hud_root.add_child(_radio_banner_panel)

	var scan := TextureRect.new()
	scan.name = "RadioScanlines"
	scan.texture = PixelArtFactory.get_scanline_texture()
	scan.stretch_mode = TextureRect.STRETCH_TILE
	scan.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scan.modulate = Color(1.0, 1.0, 1.0, 0.24)
	scan.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radio_banner_panel.add_child(scan)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 9)
	_radio_banner_panel.add_child(hbox)

	_radio_accent_bar = ColorRect.new()
	_radio_accent_bar.name = "RadioAccentBar"
	_radio_accent_bar.custom_minimum_size = Vector2(3, 0)
	_radio_accent_bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_radio_accent_bar.color = Color("#4ecdc4")
	_radio_accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_radio_accent_bar)

	_radio_portrait_frame = PanelContainer.new()
	_radio_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_radio_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radio_portrait_style = StyleBoxFlat.new()
	_radio_portrait_style.bg_color = Color(0.055, 0.082, 0.125, 0.98)
	_radio_portrait_style.border_color = Color("#4ecdc4")
	_radio_portrait_style.set_border_width_all(1)
	_radio_portrait_style.set_corner_radius_all(0)
	_radio_portrait_style.set_content_margin_all(2)
	_radio_portrait_frame.add_theme_stylebox_override("panel", _radio_portrait_style)
	hbox.add_child(_radio_portrait_frame)

	_radio_portrait = TextureRect.new()
	_radio_portrait.name = "RadioPortrait"
	_radio_portrait.custom_minimum_size = Vector2(48, 48)
	_radio_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_radio_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_radio_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_radio_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radio_portrait_frame.add_child(_radio_portrait)

	var text_vbox := VBoxContainer.new()
	text_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_vbox.add_theme_constant_override("separation", 3)
	hbox.add_child(text_vbox)

	var hdr_row := HBoxContainer.new()
	hdr_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr_row.add_theme_constant_override("separation", 8)
	text_vbox.add_child(hdr_row)

	_radio_speaker_label = Label.new()
	_radio_speaker_label.name = "RadioSpeakerLabel"
	_radio_speaker_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_radio_speaker_label.clip_text = true
	_radio_speaker_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_radio_speaker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radio_speaker_label.add_theme_font_size_override("font_size", 11)
	_radio_speaker_label.add_theme_color_override("font_color", Color("#ffae52"))
	hdr_row.add_child(_radio_speaker_label)

	_radio_tag_label = Label.new()
	_radio_tag_label.name = "RadioTagLabel"
	_radio_tag_label.text = "[COMMS]"
	_radio_tag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radio_tag_label.add_theme_font_size_override("font_size", 9)
	_radio_tag_label.add_theme_color_override("font_color", Color("#4ecdc4"))
	hdr_row.add_child(_radio_tag_label)

	_radio_body_label = Label.new()
	_radio_body_label.name = "RadioBodyLabel"
	_radio_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_radio_body_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radio_body_label.add_theme_font_size_override("font_size", 12)
	_radio_body_label.add_theme_color_override("font_color", Color("#e8f2fc"))
	text_vbox.add_child(_radio_body_label)


func _on_radio_comms_pushed(speaker_id: String, speaker_label: String, text: String, duration: float) -> void:
	if text.strip_edges().is_empty():
		return
	var entry := {
		"speaker_id": speaker_id,
		"speaker_label": speaker_label,
		"text": text.strip_edges(),
		"duration": clampf(duration, 2.0, 8.0)
	}
	_radio_queue.append(entry)
	if _radio_phase == RadioCommsPhase.IDLE:
		_start_next_radio_comms()


func clear_radio_comms() -> void:
	_radio_queue.clear()
	_radio_active_item.clear()
	_radio_phase = RadioCommsPhase.IDLE
	_radio_timer = 0.0
	if _radio_banner_panel != null:
		_radio_banner_panel.visible = false
		_radio_banner_panel.modulate.a = 0.0


func _resolve_radio_comms_palette(speaker_id: String, speaker_label: String) -> Dictionary:
	var sid := speaker_id.to_lower()
	var up := speaker_label.to_upper()
	if sid == "director_vex" or sid == "lazarus_prime" or up.contains("ORLOV"):
		return {
			"accent": Color("#ff465c"),
			"speaker": Color("#ff8a98"),
			"tag": "[HOSTILE FEED]"
		}
	if sid == "kairo" or sid == "rourke" or sid == "sora":
		return {
			"accent": Color("#ffae52"),
			"speaker": Color("#ffd27d"),
			"tag": "[LIVE COMMS]"
		}
	return {
		"accent": Color("#4ecdc4"),
		"speaker": Color("#7cf4ea"),
		"tag": "[LIVE COMMS]"
	}


func _start_next_radio_comms() -> void:
	if _radio_queue.is_empty():
		_radio_active_item.clear()
		_radio_phase = RadioCommsPhase.IDLE
		_radio_timer = 0.0
		if _radio_banner_panel != null:
			_radio_banner_panel.visible = false
		return

	_radio_active_item = _radio_queue.pop_front() as Dictionary
	var sid := str(_radio_active_item.get("speaker_id", "kael"))
	var slabel := str(_radio_active_item.get("speaker_label", sid.to_upper()))
	var body := str(_radio_active_item.get("text", ""))
	_radio_hold_sec = clampf(float(_radio_active_item.get("duration", 4.2)), 2.0, 8.0)

	var pal := _resolve_radio_comms_palette(sid, slabel)
	var acc: Color = pal["accent"]
	var spk_col: Color = pal["speaker"]
	var tag_txt: String = str(pal["tag"])

	if _radio_portrait != null:
		_radio_portrait.texture = PixelArtFactory.get_portrait_texture(sid)
	if _radio_speaker_label != null:
		_radio_speaker_label.text = slabel
		_radio_speaker_label.add_theme_color_override("font_color", spk_col)
	if _radio_tag_label != null:
		_radio_tag_label.text = tag_txt
		_radio_tag_label.add_theme_color_override("font_color", acc)
	if _radio_body_label != null:
		_radio_body_label.text = body
	if _radio_banner_style != null:
		_radio_banner_style.border_color = acc
	if _radio_portrait_style != null:
		_radio_portrait_style.border_color = acc
	if _radio_accent_bar != null:
		_radio_accent_bar.color = acc

	_radio_phase = RadioCommsPhase.ENTER
	_radio_timer = 0.0
	_layout_radio_comms_banner()
	if _radio_banner_panel != null:
		_radio_banner_panel.modulate.a = 0.0
		_radio_banner_panel.position = _radio_base_pos + Vector2(-22.0, 0.0)
		_radio_banner_panel.visible = not GameState.is_ui_open()


func _layout_radio_comms_banner() -> void:
	if _radio_banner_panel == null:
		return
	var vp := get_viewport()
	var vp_size := vp.get_visible_rect().size if vp != null else Vector2(1280.0, 720.0)
	var portrait_mode := (vp_size.x < 760.0) or (_is_mobile_hud and vp_size.y > vp_size.x * 1.15)

	var margins := _get_mobile_safe_margins() if _is_mobile_hud else {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	var pad_l := maxf(float(margins.get("left", 0.0)), 18.0) + 8.0 if _is_mobile_hud else 18.0
	var pad_r := maxf(float(margins.get("right", 0.0)), 18.0) + 8.0 if _is_mobile_hud else 18.0
	var pad_t := maxf(float(margins.get("top", 0.0)), 8.0) + 6.0 if _is_mobile_hud else (vp_size.y * 0.04 + 12.0)

	var banner_w := 424.0
	if portrait_mode:
		banner_w = clampf(vp_size.x - pad_l - pad_r, 280.0, 620.0)
		if _radio_portrait != null:
			_radio_portrait.custom_minimum_size = Vector2(48, 48) if vp_size.x >= 900.0 else Vector2(40, 40)
		if _radio_body_label != null:
			_radio_body_label.add_theme_font_size_override("font_size", 13 if vp_size.x >= 900.0 else 11)
	elif _is_mobile_hud:
		banner_w = clampf(vp_size.x * 0.34, 360.0, 438.0)
		if _radio_portrait != null:
			_radio_portrait.custom_minimum_size = Vector2(44, 44)
		if _radio_body_label != null:
			_radio_body_label.add_theme_font_size_override("font_size", 11)
	else:
		banner_w = clampf(vp_size.x * 0.34, 380.0, 438.0)
		if _radio_portrait != null:
			_radio_portrait.custom_minimum_size = Vector2(48, 48)
		if _radio_body_label != null:
			_radio_body_label.add_theme_font_size_override("font_size", 12)

	_radio_banner_panel.custom_minimum_size = Vector2(banner_w, 0.0)
	_radio_banner_panel.size = Vector2(banner_w, maxf(_radio_banner_panel.get_combined_minimum_size().y, 64.0))
	var est_h := maxf(_radio_banner_panel.size.y, 68.0)

	var top_y := pad_t
	if _is_mobile_hud:
		if _vitals_panel != null and _vitals_panel.visible:
			top_y = maxf(top_y, _vitals_panel.get_global_rect().end.y + 8.0)
		if _companion_chip_panel != null and _companion_chip_panel.visible:
			top_y = maxf(top_y, _companion_chip_panel.get_global_rect().end.y + 8.0)
		if portrait_mode:
			if _objective_panel != null and _objective_panel.visible:
				top_y = maxf(top_y, _objective_panel.get_global_rect().end.y + 8.0)
			if _boss_panel != null and _boss_panel.visible:
				top_y = maxf(top_y, _boss_panel.get_global_rect().end.y + 8.0)
			if _district_banner_panel != null and _district_banner_panel.visible:
				top_y = maxf(top_y, _district_banner_panel.get_global_rect().end.y + 8.0)
			if get_tree() != null:
				var skip_btn := get_tree().get_first_node_in_group("prologue_skip_button") as Control
				if skip_btn != null and is_instance_valid(skip_btn) and skip_btn.visible:
					top_y = maxf(top_y, skip_btn.get_global_rect().end.y + 8.0)
		# Keep strictly clear of MobileControls lower-left VirtualJoystickZone (starts at Y >= 40% height)
		var joy_top := maxf(vp_size.y * 0.40, pad_t + 128.0)
		top_y = minf(top_y, maxf(pad_t + 56.0, joy_top - est_h - 8.0))
	else:
		if _debug_panel != null and _debug_panel.visible:
			top_y = maxf(top_y, _debug_panel.get_global_rect().end.y + 8.0)
		if _companion_chip_panel != null and _companion_chip_panel.visible:
			top_y = maxf(top_y, _companion_chip_panel.get_global_rect().end.y + 8.0)
		if _boss_intro_bar_ratio > 0.01:
			top_y = maxf(top_y, vp_size.y * _boss_intro_bar_ratio + 10.0)

	var bx := (vp_size.x - banner_w) * 0.5 if portrait_mode else pad_l
	_radio_base_pos = Vector2(bx, top_y)


func _update_radio_comms(real_dt: float) -> void:
	if _radio_banner_panel == null:
		return
	if _radio_phase == RadioCommsPhase.IDLE:
		if not _radio_queue.is_empty() and not GameState.is_ui_open():
			_start_next_radio_comms()
		else:
			_radio_banner_panel.visible = false
		return

	if GameState.is_ui_open() or (get_tree() != null and get_tree().paused):
		_radio_banner_panel.visible = false
		return

	_layout_radio_comms_banner()
	_radio_timer += real_dt

	match _radio_phase:
		RadioCommsPhase.ENTER:
			var t := clampf(_radio_timer / RADIO_ENTER_SEC, 0.0, 1.0)
			var ease_out := 1.0 - pow(1.0 - t, 3.0)
			_radio_banner_panel.visible = true
			_radio_banner_panel.modulate.a = ease_out
			_radio_banner_panel.position = _radio_base_pos + Vector2(lerpf(-22.0, 0.0, ease_out), 0.0)
			if _radio_timer >= RADIO_ENTER_SEC:
				_radio_phase = RadioCommsPhase.HOLD
				_radio_timer = 0.0
		RadioCommsPhase.HOLD:
			_radio_banner_panel.visible = true
			_radio_banner_panel.modulate.a = 1.0
			_radio_banner_panel.position = _radio_base_pos
			if _radio_timer >= _radio_hold_sec:
				_radio_phase = RadioCommsPhase.EXIT
				_radio_timer = 0.0
		RadioCommsPhase.EXIT:
			var t := clampf(_radio_timer / RADIO_EXIT_SEC, 0.0, 1.0)
			var ease_in := t * t
			_radio_banner_panel.visible = true
			_radio_banner_panel.modulate.a = 1.0 - ease_in
			_radio_banner_panel.position = _radio_base_pos + Vector2(lerpf(0.0, -16.0, ease_in), 0.0)
			if _radio_timer >= RADIO_EXIT_SEC:
				_radio_banner_panel.visible = false
				_radio_banner_panel.modulate.a = 0.0
				_radio_phase = RadioCommsPhase.GAP
				_radio_timer = 0.0
		RadioCommsPhase.GAP:
			_radio_banner_panel.visible = false
			if _radio_timer >= RADIO_GAP_SEC:
				_start_next_radio_comms()


func get_radio_comms_state() -> Dictionary:
	var rect := _radio_banner_panel.get_global_rect() if (_radio_banner_panel != null and is_instance_valid(_radio_banner_panel)) else Rect2()
	return {
		"visible": _radio_banner_panel != null and _radio_banner_panel.visible,
		"phase": _radio_phase,
		"speaker_id": str(_radio_active_item.get("speaker_id", "")),
		"speaker_label": str(_radio_active_item.get("speaker_label", "")),
		"text": str(_radio_active_item.get("text", "")),
		"queue_size": _radio_queue.size(),
		"has_portrait": _radio_portrait != null and _radio_portrait.texture != null,
		"rect": rect
	}


func _on_prompts_changed(inter_prompt: String, hack_prompt: String) -> void:
	_active_interact_prompt = inter_prompt
	_active_hack_prompt = hack_prompt
	if _is_mobile_hud:
		var mc := get_node_or_null("/root/MobileControls")
		if mc != null and mc.has_method("sync_world_prompts"):
			mc.call("sync_world_prompts", inter_prompt, hack_prompt)
	if _prompt_panel == null or _prompt_label == null:
		return
	var parts: Array[String] = []
	if not inter_prompt.is_empty():
		parts.append(inter_prompt)
	if not hack_prompt.is_empty():
		parts.append(hack_prompt)
	if parts.is_empty():
		_prompt_panel.visible = false
		if _is_mobile_hud:
			_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		_prompt_label.text = "   //   ".join(parts)
		_prompt_panel.visible = true
		if _is_mobile_hud:
			var tappable := _resolve_prompt_tap_action() != ""
			_prompt_panel.mouse_filter = Control.MOUSE_FILTER_STOP if tappable else Control.MOUSE_FILTER_IGNORE


func _resolve_prompt_tap_action() -> String:
	if not _active_interact_prompt.is_empty():
		var up := _active_interact_prompt.to_upper()
		if up.contains("[E") or (not up.contains("[W") and not up.contains("[S]")):
			return "interact"
	if not _active_hack_prompt.is_empty():
		return "hack"
	return ""


func _on_mobile_prompt_panel_gui_input(event: InputEvent) -> void:
	if not _is_mobile_hud or GameState.is_ui_open():
		return
	var triggered := false
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			triggered = true
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			triggered = true
	if not triggered:
		return
	var act := _resolve_prompt_tap_action()
	if act.is_empty() or not InputMap.has_action(act):
		return
	get_viewport().set_input_as_handled()
	trigger_mobile_prompt_tap()


func trigger_mobile_prompt_tap() -> String:
	if not _is_mobile_hud or GameState.is_ui_open():
		return ""
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_prompt_tap_msec < 160:
		return ""
	var act := _resolve_prompt_tap_action()
	if act.is_empty() or not InputMap.has_action(act):
		return ""
	_last_prompt_tap_msec = now_ms
	var ev_down := InputEventAction.new()
	ev_down.action = act
	ev_down.pressed = true
	ev_down.strength = 1.0
	Input.parse_input_event(ev_down)
	call_deferred("_release_tapped_prompt_action", act)
	if _prompt_panel != null:
		_prompt_panel.modulate = Color(1.25, 1.25, 1.25, 1.0)
		var tw := create_tween()
		tw.tween_property(_prompt_panel, "modulate", Color.WHITE, 0.14)
	return act


func _release_tapped_prompt_action(act: String) -> void:
	if not InputMap.has_action(act):
		return
	var ev_up := InputEventAction.new()
	ev_up.action = act
	ev_up.pressed = false
	ev_up.strength = 0.0
	Input.parse_input_event(ev_up)


func _on_combat_callout(text: String, _world_pos: Vector3, col: Color) -> void:
	if _callout_label == null:
		return
	_callout_label.text = text
	_callout_label.add_theme_color_override("font_color", col)
	_callout_label.visible = true
	_callout_timer = 1.35


func _on_combat_tutorial_changed(kind: String, active: bool) -> void:
	if _tutorial_panel == null or _tutorial_label == null:
		return
	if not active:
		_tutorial_panel.visible = false
		return

	if kind == "parry":
		var pk := ControlsGuidePanel.get_action_keys_label("parry", "RMB / K")
		_tutorial_label.text = "YELLOW ATTACK — PRESS [%s] TO PARRY!" % pk
		_tutorial_label.add_theme_color_override("font_color", Color("#ffe24a"))
	elif kind == "dodge":
		var dk := ControlsGuidePanel.get_action_keys_label("dodge", "SHIFT / L")
		_tutorial_label.text = "UNBLOCKABLE RED ATTACK — PRESS [%s] TO DODGE!" % dk
		_tutorial_label.add_theme_color_override("font_color", Color("#ff4d5e"))
	_tutorial_panel.visible = true


# ==============================================================================
# PART 2: NON-INTRUSIVE BOTTOM-CENTER CONTEXTUAL ONBOARDING HINT BANNER
# ==============================================================================

func _build_context_hint_ui() -> void:
	_context_hint_anchor = Control.new()
	_context_hint_anchor.name = "ContextualHintAnchor"
	_context_hint_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_context_hint_anchor.anchor_left = 0.25
	_context_hint_anchor.anchor_right = 0.75
	_context_hint_anchor.anchor_top = 0.78
	_context_hint_anchor.anchor_bottom = 0.942
	_hud_root.add_child(_context_hint_anchor)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_END
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_context_hint_anchor.add_child(vbox)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(center)

	_context_hint_panel = PanelContainer.new()
	_context_hint_panel.name = "ContextualHintBanner"
	_context_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_context_hint_panel.visible = false
	_context_hint_style = StyleBoxFlat.new()
	_context_hint_style.bg_color = Color(0.031, 0.048, 0.080, 0.90)
	_context_hint_style.border_color = Color("#4ecdc4")
	_context_hint_style.set_border_width_all(2)
	_context_hint_style.set_corner_radius_all(0)
	_context_hint_style.content_margin_left = 10
	_context_hint_style.content_margin_right = 12
	_context_hint_style.content_margin_top = 6
	_context_hint_style.content_margin_bottom = 6
	_context_hint_panel.add_theme_stylebox_override("panel", _context_hint_style)
	center.add_child(_context_hint_panel)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 8)
	_context_hint_panel.add_child(hbox)

	_context_hint_tag = Label.new()
	_context_hint_tag.text = "[TIP]"
	_context_hint_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_context_hint_tag.add_theme_font_size_override("font_size", 10)
	_context_hint_tag.add_theme_color_override("font_color", Color("#4ecdc4"))
	hbox.add_child(_context_hint_tag)

	_context_hint_label = Label.new()
	_context_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_context_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_context_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_context_hint_label.custom_minimum_size = Vector2(220, 0)
	_context_hint_label.add_theme_font_size_override("font_size", 11)
	_context_hint_label.add_theme_color_override("font_color", Color("#edf5fc"))
	hbox.add_child(_context_hint_label)


func _on_context_hint_shown(_hint_id: String, text: String, accent: Color) -> void:
	if _context_hint_label != null:
		_context_hint_label.text = text
	if _context_hint_style != null:
		_context_hint_style.border_color = accent
	if _context_hint_tag != null:
		_context_hint_tag.add_theme_color_override("font_color", accent)


func _on_context_hint_hidden(_hint_id: String) -> void:
	pass


func _on_context_hints_reset() -> void:
	_context_hint_alpha = 0.0
	if _context_hint_panel != null:
		_context_hint_panel.visible = false


func _update_context_hint(delta: float) -> void:
	if _context_hint_panel == null or _context_hint_anchor == null:
		return
	var tm := get_node_or_null("/root/TutorialManager")
	var vp := get_viewport()
	var vp_size := vp.get_visible_rect().size if vp != null else Vector2(1280.0, 720.0)
	var narrow := vp_size.x < 980.0

	if narrow:
		_context_hint_anchor.anchor_left = 0.05
		_context_hint_anchor.anchor_right = 0.95
		_context_hint_anchor.anchor_top = 0.64
		_context_hint_anchor.anchor_bottom = 0.81
		_context_hint_anchor.offset_bottom = 0.0
	else:
		_context_hint_anchor.anchor_left = 0.255
		_context_hint_anchor.anchor_right = 0.745
		_context_hint_anchor.anchor_top = 0.74
		_context_hint_anchor.anchor_bottom = 0.945
		var lift := 0.0
		if (_prompt_panel != null and _prompt_panel.visible) or (_tutorial_panel != null and _tutorial_panel.visible):
			lift = -38.0
		_context_hint_anchor.offset_bottom = lift

	if _context_hint_label != null:
		var max_w := clampf(vp_size.x * (0.76 if narrow else 0.45), 220.0, 560.0)
		_context_hint_label.custom_minimum_size = Vector2(minf(max_w, 540.0), 0.0)

	var active := (
		tm != null
		and bool(tm.call("is_hint_visible"))
		and not GameState.is_ui_open()
		and GameState.active_tutorial_kind.is_empty()
	)
	if active:
		var live_txt := str(tm.call("get_active_hint_text"))
		if _context_hint_label != null and _context_hint_label.text != live_txt:
			_context_hint_label.text = live_txt
			var acc: Color = tm.call("get_active_hint_accent")
			if _context_hint_style != null:
				_context_hint_style.border_color = acc
			if _context_hint_tag != null:
				_context_hint_tag.add_theme_color_override("font_color", acc)
		var target_a := float(tm.call("get_fade_alpha"))
		_context_hint_alpha = lerpf(_context_hint_alpha, target_a, 1.0 - exp(-12.0 * delta))
		_context_hint_panel.modulate.a = _context_hint_alpha
		_context_hint_panel.visible = _context_hint_alpha > 0.02
	else:
		if GameState.is_ui_open():
			_context_hint_alpha = 0.0
			_context_hint_panel.visible = false
		else:
			_context_hint_alpha = lerpf(_context_hint_alpha, 0.0, 1.0 - exp(-10.0 * delta))
			_context_hint_panel.modulate.a = _context_hint_alpha
			_context_hint_panel.visible = _context_hint_alpha > 0.02


# ==============================================================================
# PART 3: OFF-SCREEN OBJECTIVE WAYPOINT INDICATOR
# ==============================================================================

func _build_waypoint_ui() -> void:
	_waypoint_panel = PanelContainer.new()
	_waypoint_panel.name = "OffscreenWaypointPill"
	_waypoint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_waypoint_panel.visible = false
	_waypoint_style = StyleBoxFlat.new()
	_waypoint_style.bg_color = Color(0.034, 0.050, 0.084, 0.90)
	_waypoint_style.border_color = Color("#ffd86b")
	_waypoint_style.set_border_width_all(2)
	_waypoint_style.set_corner_radius_all(0)
	_waypoint_style.content_margin_left = 8
	_waypoint_style.content_margin_right = 8
	_waypoint_style.content_margin_top = 5
	_waypoint_style.content_margin_bottom = 5
	_waypoint_panel.add_theme_stylebox_override("panel", _waypoint_style)
	_hud_root.add_child(_waypoint_panel)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 6)
	_waypoint_panel.add_child(hbox)

	_wp_left_icon = TextureRect.new()
	_wp_left_icon.texture = _create_pixel_arrow_texture("left", Color("#ffd86b"))
	_wp_left_icon.custom_minimum_size = Vector2(9, 11)
	_wp_left_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_wp_left_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_wp_left_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_wp_left_icon)

	_wp_down_icon = TextureRect.new()
	_wp_down_icon.texture = _create_pixel_arrow_texture("down", Color("#4ecdc4"))
	_wp_down_icon.custom_minimum_size = Vector2(9, 8)
	_wp_down_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_wp_down_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_wp_down_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wp_down_icon.visible = false
	hbox.add_child(_wp_down_icon)

	_wp_label = Label.new()
	_wp_label.text = "KAEL · 24m"
	_wp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wp_label.add_theme_font_size_override("font_size", 11)
	_wp_label.add_theme_color_override("font_color", Color("#ffe27a"))
	_wp_label.add_theme_color_override("font_outline_color", Color("#05080d"))
	_wp_label.add_theme_constant_override("outline_size", 3)
	hbox.add_child(_wp_label)

	_wp_right_icon = TextureRect.new()
	_wp_right_icon.texture = _create_pixel_arrow_texture("right", Color("#ffd86b"))
	_wp_right_icon.custom_minimum_size = Vector2(9, 11)
	_wp_right_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_wp_right_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_wp_right_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_wp_right_icon)


func _create_pixel_arrow_texture(dir: String, col: Color) -> ImageTexture:
	var outline := Color("#080c14")
	if dir == "down":
		var img := Image.create(9, 7, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for y in range(7):
			var half_w := 4 - y
			if half_w < 0:
				continue
			for x in range(4 - half_w, 5 + half_w):
				var is_edge := (y == 0 or x == 4 - half_w or x == 4 + half_w or y == 5)
				img.set_pixel(x, y, outline if is_edge and y != 0 else col)
		return ImageTexture.create_from_image(img)

	var img_h := Image.create(8, 11, false, Image.FORMAT_RGBA8)
	img_h.fill(Color(0, 0, 0, 0))
	for x in range(6):
		var half_h := x
		var px := (x + 1) if dir == "left" else (6 - x)
		for y in range(5 - half_h, 6 + half_h):
			if y >= 0 and y < 11:
				var border := (x == 0 or x == 5 or y == 5 - half_h or y == 5 + half_h)
				img_h.set_pixel(px, y, outline if border and x == 5 else col)
	return ImageTexture.create_from_image(img_h)


func is_waypoint_visible() -> bool:
	return _waypoint_panel != null and _waypoint_panel.visible


func get_waypoint_state() -> Dictionary:
	return _last_waypoint_state.duplicate(true)


func _update_objective_waypoint(delta: float) -> void:
	if _waypoint_panel == null:
		return
	_waypoint_pulse += delta

	if _player_ref == null or not is_instance_valid(_player_ref) or GameState.is_ui_open() or not GameState.prologue_objective_override.is_empty() or _cutscene_chrome_ducked:
		_waypoint_alpha = 0.0
		_waypoint_panel.visible = false
		_last_waypoint_state = {"visible": false, "reason": "ui_open_or_prologue"}
		return

	_waypoint_scan_timer -= delta
	if _waypoint_scan_timer <= 0.0 or _cached_waypoint_data.is_empty():
		_waypoint_scan_timer = HUD_SCAN_INTERVAL_SEC
		_cached_waypoint_data = resolve_active_waypoint()
	var wp := _cached_waypoint_data
	if not bool(wp.get("valid", false)):
		_waypoint_alpha = lerpf(_waypoint_alpha, 0.0, 1.0 - exp(-10.0 * delta))
		var duck_invalid := clampf(1.0 - clampf((_boss_intro_bar_ratio - 0.02) / 0.055, 0.0, 1.0), 0.0, 1.0)
		_waypoint_panel.modulate.a = _waypoint_alpha * duck_invalid
		_waypoint_panel.visible = (_waypoint_alpha * duck_invalid) > 0.02
		_last_waypoint_state = {"visible": _waypoint_panel.visible, "valid": false}
		return

	var target_pos: Vector3 = wp["world_pos"]
	var label_txt: String = str(wp["label"])
	var down_hint: bool = bool(wp.get("down_hint", false))
	var dist_m: int = maxi(1, int(round(float(wp.get("distance", 0.0)))))

	var vp := get_viewport()
	var vp_size := vp.get_visible_rect().size if vp != null else Vector2(1280.0, 720.0)
	var cam := vp.get_camera_3d() if vp != null else null

	var same_floor := absf(target_pos.y - _player_ref.global_position.y) <= 4.5
	var on_screen := false
	var side := "right" if target_pos.x >= _player_ref.global_position.x else "left"

	if cam != null:
		var check_pos := target_pos + Vector3(0.0, 1.35, 0.0)
		if not cam.is_position_behind(check_pos):
			var spos := cam.unproject_position(check_pos)
			var margin_x := clampf(vp_size.x * 0.055, 36.0, 72.0)
			if same_floor and spos.x >= margin_x and spos.x <= (vp_size.x - margin_x) and spos.y >= 24.0 and spos.y <= (vp_size.y - 24.0):
				on_screen = true
			elif spos.x < vp_size.x * 0.5:
				side = "left"
			else:
				side = "right"
	elif same_floor and absf(target_pos.x - _player_ref.global_position.x) < 7.5:
		on_screen = true

	var target_alpha := 0.0 if on_screen else 1.0
	var fade_rate := 18.0 if on_screen else 12.0
	_waypoint_alpha = lerpf(_waypoint_alpha, target_alpha, 1.0 - exp(-fade_rate * delta))
	if on_screen and _waypoint_alpha < 0.04:
		_waypoint_alpha = 0.0

	var hud_duck := clampf(1.0 - clampf((_boss_intro_bar_ratio - 0.02) / 0.055, 0.0, 1.0), 0.0, 1.0)
	var final_alpha := _waypoint_alpha * hud_duck
	var want_visible := final_alpha > 0.02

	var new_text := "%s · %dm" % [label_txt, dist_m]
	var layout_dirty := (new_text != _wp_last_text) or (side != _wp_last_side) or (down_hint != _wp_last_down_hint) or (_wp_cached_size == Vector2.ZERO)
	if layout_dirty:
		_wp_left_icon.visible = (side == "left")
		_wp_right_icon.visible = (side == "right")
		_wp_down_icon.visible = down_hint
		_wp_label.text = new_text
		_waypoint_panel.reset_size()
		_wp_cached_size = _waypoint_panel.get_combined_minimum_size()
		_wp_last_text = new_text
		_wp_last_side = side
		_wp_last_down_hint = down_hint

	if want_visible:
		var pulse_t := 0.5 + 0.5 * sin(_waypoint_pulse * 4.4)
		var border_col := Color("#ffd86b").lerp(Color("#fff3b8"), pulse_t * 0.55)
		if bool(wp.get("is_metro", false)):
			border_col = Color("#ffd86b").lerp(Color("#74fff3"), pulse_t * 0.45)
		if (
			absf(border_col.r - _wp_last_border_col.r) > 0.012
			or absf(border_col.g - _wp_last_border_col.g) > 0.012
			or absf(border_col.b - _wp_last_border_col.b) > 0.012
		):
			_waypoint_style.border_color = border_col
			_wp_last_border_col = border_col

	var psize := _wp_cached_size
	var edge_y := clampf(vp_size.y * 0.24, 96.0, 210.0)
	var safe_l := 14.0
	var safe_r := 14.0
	if _is_mobile_hud:
		var m := _get_mobile_safe_margins()
		safe_l = maxf(float(m.get("left", 0.0)), 18.0) + 8.0
		safe_r = maxf(float(m.get("right", 0.0)), 18.0) + 8.0
		edge_y = clampf(vp_size.y * 0.28, 128.0, 220.0)
	var edge_x := safe_l if side == "left" else maxf(safe_l, vp_size.x - psize.x - safe_r)
	var next_pos := Vector2(edge_x, edge_y)
	if not next_pos.is_equal_approx(_wp_last_pos):
		_waypoint_panel.position = next_pos
		_wp_last_pos = next_pos
	_waypoint_panel.modulate.a = final_alpha
	if _waypoint_panel.visible != want_visible:
		_waypoint_panel.visible = want_visible

	_last_waypoint_state = {
		"valid": true,
		"visible": _waypoint_panel.visible,
		"on_screen": on_screen,
		"side": side,
		"label": label_txt,
		"text": _wp_label.text,
		"down_hint": down_hint,
		"is_metro": bool(wp.get("is_metro", false)),
		"quest_id": str(wp.get("quest_id", "")),
		"distance": dist_m,
		"world_pos": target_pos
	}


func resolve_active_waypoint() -> Dictionary:
	var qm := get_node_or_null("/root/QuestManager")
	if qm == null or _player_ref == null or not is_instance_valid(_player_ref):
		return {"valid": false}

	var player_pos := _player_ref.global_position
	var in_d07 := _is_in_district_07()
	var in_spire := _is_in_syndicate_spire()
	var in_eden := _is_in_eden_sanctuary()
	var qid := ""
	if in_eden and bool(qm.call("is_quest_active", "side_eden_01_lost_garden")):
		qid = "side_eden_01_lost_garden"
	else:
		qid = str(qm.call("get_active_main_quest_id"))
	if qid.is_empty():
		if bool(qm.call("is_quest_active", "side_eden_01_lost_garden")):
			qid = "side_eden_01_lost_garden"
		elif bool(qm.call("is_quest_active", "side_vance_salvage")):
			qid = "side_vance_salvage"
		elif bool(qm.call("is_quest_active", "side_sora_relays")):
			qid = "side_sora_relays"
	if qid.is_empty():
		return {"valid": false}

	var is_act2_quest: bool = qid.begins_with("act2_")
	var is_act3_quest: bool = qid.begins_with("act3_")
	var is_eden_quest: bool = (qid == "side_eden_01_lost_garden")
	var raw_pos := Vector3.ZERO
	var raw_label := ""
	var target_layer := "surface"
	var is_metro := false

	# Cross-scene redirection when inside Verdant Sanctuary on a non-Eden quest
	if in_eden and not is_eden_quest:
		var exit_arch := _find_prop(InteractableProp.PropKind.SANCTUARY_PORTAL)
		raw_pos = exit_arch.global_position if exit_arch != null else Vector3(-6.0, 0.0, -0.55)
		raw_label = "[ARCHWAY] OUTSKIRTS"
		return _finalize_waypoint(qid, raw_pos, raw_label, player_pos, "surface", true, true)

	# Cross-scene redirection to Verdant Sanctuary when outside Eden on side_eden_01_lost_garden
	if is_eden_quest and not in_eden:
		if in_d07 or in_spire:
			var m_ret := _find_nearest_metro_terminal(player_pos)
			raw_pos = m_ret.global_position if m_ret != null else Vector3(-6.0, 0.0, -0.88)
			raw_label = "[METRO] OUTSKIRTS"
			return _finalize_waypoint(qid, raw_pos, raw_label, player_pos, "surface", true, true)
		var entry_arch := _find_prop(InteractableProp.PropKind.SANCTUARY_PORTAL)
		raw_pos = entry_arch.global_position if entry_arch != null else Vector3(-154.0, 0.0, -0.55)
		raw_label = "CLOUDHAVEN SKY-GATE"
		return _finalize_waypoint(qid, raw_pos, raw_label, player_pos, "surface", false, false)

	# Cross-scene redirection via Metro Terminals & District 07 Spire Lift
	if is_act3_quest and not in_spire:
		if in_d07:
			var lift := _find_prop(InteractableProp.PropKind.SPIRE_LIFT)
			var metro_d07 := _find_nearest_metro_terminal(player_pos)
			if lift != null and (metro_d07 == null or player_pos.distance_to(lift.global_position) <= player_pos.distance_to(metro_d07.global_position) + 35.0):
				raw_pos = lift.global_position
				raw_label = "SPIRE LIFT [ACT 3]"
				is_metro = true
			else:
				raw_pos = metro_d07.global_position if metro_d07 != null else Vector3(-6.0, 0.0, -0.88)
				raw_label = "[METRO] SYNDICATE SPIRE"
				is_metro = true
		else:
			var metro_s04 := _find_nearest_metro_terminal(player_pos)
			raw_pos = metro_s04.global_position if metro_s04 != null else Vector3(145.6, 0.0, -0.82)
			raw_label = "[METRO] SYNDICATE SPIRE"
			is_metro = true
		return _finalize_waypoint(qid, raw_pos, raw_label, player_pos, "surface", in_d07 or in_spire, is_metro)

	if is_act2_quest and not in_d07:
		var metro := _find_nearest_metro_terminal(player_pos)
		raw_pos = metro.global_position if metro != null else (Vector3(-8.5, 0.0, -0.88) if in_spire else Vector3(145.6, 0.0, -0.82))
		raw_label = "[METRO] TURN IN" if (qid == "act2_03_lazarus_substation" and bool(qm.get("has_spire_cipher"))) else "[METRO] DISTRICT 07"
		target_layer = "surface"
		is_metro = true
		return _finalize_waypoint(qid, raw_pos, raw_label, player_pos, target_layer, in_d07 or in_spire, is_metro)

	if not is_act2_quest and not is_act3_quest and (in_d07 or in_spire):
		var ret_metro := _find_nearest_metro_terminal(player_pos)
		raw_pos = ret_metro.global_position if ret_metro != null else Vector3(-6.0, 0.0, -0.88)
		raw_label = "[METRO] SECTOR 04"
		target_layer = "surface"
		is_metro = true
		return _finalize_waypoint(qid, raw_pos, raw_label, player_pos, target_layer, true, is_metro)

	match qid:
		"act1_01_reconnect":
			var kael := _find_named_npc("kael")
			raw_pos = kael.global_position if kael != null else Vector3(12.5, 0.0, -0.85)
			raw_label = "KAEL"
			target_layer = "surface"

		"act1_02_bunker_core":
			var relay := _find_prop(InteractableProp.PropKind.RELAY_CORE_TERMINAL)
			raw_pos = relay.global_position if relay != null else Vector3(61.5, -5.5, -0.92)
			raw_label = "RELAY CORE"
			target_layer = "bunker"

		"act1_03_mara_decode":
			if bool(qm.call("is_mara_relocated")):
				var roof_mara := _find_named_npc("mara", true, false)
				raw_pos = roof_mara.global_position if roof_mara != null else Vector3(-6.95, 4.0, -0.45)
				raw_label = "DR. MARA (SAFEHOUSE)"
				target_layer = "surface"
			else:
				var clinic_mara := _find_named_npc("mara", false, true)
				raw_pos = clinic_mara.global_position if clinic_mara != null else Vector3(61.8, -22.0, -1.05)
				raw_label = "DR. MARA"
				target_layer = "clinic"

		"act1_04_safehouse_power":
			var gen_pad := _find_safehouse_pad("power_generator")
			raw_pos = gen_pad.global_position if gen_pad != null else Vector3(-20.5, 4.0, -0.45)
			raw_label = "SAFEHOUSE GENERATOR"
			target_layer = "surface"

		"act1_05_tmart_breach":
			if not bool(qm.get("has_metro_keycard")):
				var tmart_boss := _find_boss("cyber_enforcer")
				raw_pos = tmart_boss.global_position if tmart_boss != null else Vector3(157.8, -36.0, -0.25)
				raw_label = "CHROME WARDEN"
				target_layer = "tmart"
			else:
				var mterm := _find_nearest_metro_terminal(player_pos, "cargo_tmart")
				raw_pos = mterm.global_position if mterm != null else Vector3(145.6, 0.0, -0.82)
				raw_label = "METRO TERMINAL"
				target_layer = "surface"
				is_metro = true

		"act2_01_slum_signal":
			var rourke := _find_named_npc("rourke")
			var nyx := _find_named_npc("nyx")
			var r_pos := rourke.global_position if rourke != null else Vector3(24.0, 0.0, -2.55)
			var n_pos := nyx.global_position if nyx != null else Vector3(92.0, 0.0, -1.10)
			if player_pos.distance_to(r_pos) <= player_pos.distance_to(n_pos):
				raw_pos = r_pos
				raw_label = "CHIEF ROURKE"
			else:
				raw_pos = n_pos
				raw_label = "BROKER NYX"
			target_layer = "surface"

		"act2_02_convoy_blackbox":
			var best_siphon: Node3D = null
			var best_sd := INF
			var sabotaged: Array = qm.get("d07_siphon_relays_sabotaged") if qm.get("d07_siphon_relays_sabotaged") is Array else []
			for node in get_tree().get_nodes_in_group("d07_siphon_relays"):
				if node is InteractableProp and is_instance_valid(node):
					var sp := node as InteractableProp
					if not sp.is_consumed and not sabotaged.has(sp.quest_item_id):
						var d := player_pos.distance_to(sp.global_position)
						if d < best_sd:
							best_sd = d
							best_siphon = sp
			if best_siphon != null:
				raw_pos = best_siphon.global_position
				raw_label = (best_siphon as InteractableProp).prop_title.to_upper()
			elif not sabotaged.has("d07_siphon_1"):
				raw_pos = Vector3(192.0, 0.0, -1.15)
				raw_label = "SIPHON RELAY #1"
			else:
				raw_pos = Vector3(288.0, 0.0, -1.15)
				raw_label = "SIPHON RELAY #2"
			target_layer = "surface"

		"act2_03_lazarus_substation":
			if not (GameState.varken_defeated or bool(qm.get("has_spire_cipher"))):
				var varken := _find_boss("exo_commander")
				raw_pos = varken.global_position if varken != null else Vector3(344.0, 0.0, -0.25)
				raw_label = "EXO-COMMANDER VARKEN"
				target_layer = "surface"
			else:
				var lift_a3 := _find_prop(InteractableProp.PropKind.SPIRE_LIFT)
				raw_pos = lift_a3.global_position if lift_a3 != null else Vector3(372.0, 0.0, -1.15)
				raw_label = "SPIRE LIFT A3"
				is_metro = true
				target_layer = "surface"

		"act3_01_spire_breach":
			var bio := _find_prop(InteractableProp.PropKind.BIOLAB_OVERRIDE)
			raw_pos = bio.global_position if bio != null else Vector3(206.0, 0.0, -1.15)
			raw_label = "NEURAL OVERRIDE"
			target_layer = "surface"

		"act3_02_reactor_descent":
			var vex_boss := _find_boss("lazarus_prime")
			raw_pos = vex_boss.global_position if vex_boss != null else Vector3(352.0, 0.0, -0.25)
			raw_label = "DIRECTOR ORLOV"
			target_layer = "surface"

		"act3_03_protocol_zero":
			var mf := _find_prop(InteractableProp.PropKind.LAZARUS_MAINFRAME)
			raw_pos = mf.global_position if mf != null else Vector3(372.0, 0.0, -1.10)
			raw_label = "LAZARUS CORE"
			target_layer = "surface"

		"side_vance_salvage":
			if int(qm.call("get_salvage_count")) >= 3:
				var vance := _find_named_npc("vance")
				raw_pos = vance.global_position if vance != null else Vector3(-47.5, 0.0, -1.15)
				raw_label = "OLD VANCE"
			else:
				var sp := _find_nearest_uncollected_salvage(player_pos)
				raw_pos = sp.global_position if sp != null else Vector3(-35.8, 0.0, -0.85)
				raw_label = "SALVAGE PART"
			target_layer = "surface"

		"side_sora_relays":
			if int(qm.call("get_relay_disabled_count")) >= 2:
				var sora := _find_named_npc("sora")
				raw_pos = sora.global_position if sora != null else Vector3(64.2, 0.0, -1.15)
				raw_label = "SORA"
			else:
				var sr := _find_nearest_active_surveillance_relay(player_pos)
				raw_pos = sr.global_position if sr != null else Vector3(72.0, 0.0, -1.2)
				raw_label = "SYNDICATE RELAY"
			target_layer = "surface"

		"side_eden_01_lost_garden":
			if not bool(qm.get("eden_lyra_spoken")):
				var lyra := _find_named_npc("lyra")
				raw_pos = lyra.global_position if lyra != null else Vector3(64.0, 0.0, -1.15)
				raw_label = "ARCHIVIST LYRA"
			elif bool(qm.call("can_attune_eden_altar")):
				var altar := _find_prop(InteractableProp.PropKind.EDEN_RESONANCE_ALTAR)
				raw_pos = altar.global_position if altar != null else Vector3(344.0, 6.5, -1.35)
				raw_label = "RESONANCE ALTAR"
			else:
				var need_purge := int(qm.call("get_eden_trespasser_count")) < 3
				var best_plinth := _find_nearest_unactivated_eden_plinth(player_pos)
				var best_intruder := _find_nearest_eden_intruder(player_pos) if need_purge else null
				if best_intruder != null and (best_plinth == null or player_pos.distance_to(best_intruder.global_position) <= player_pos.distance_to(best_plinth.global_position)):
					raw_pos = best_intruder.global_position
					raw_label = "SHRINE DUELIST"
				elif best_plinth != null:
					raw_pos = best_plinth.global_position
					raw_label = "MEMORY PLINTH"
				else:
					raw_pos = Vector3(232.0, 4.5, -1.45)
					raw_label = "UPPER DOJO"
			target_layer = "surface"

		_:
			return {"valid": false}

	return _finalize_waypoint(qid, raw_pos, raw_label, player_pos, target_layer, in_d07 or in_spire or in_eden, is_metro)


func _finalize_waypoint(
	qid: String,
	raw_pos: Vector3,
	raw_label: String,
	player_pos: Vector3,
	target_layer: String,
	in_d07: bool,
	is_metro: bool
) -> Dictionary:
	var final_pos := raw_pos
	var final_label := raw_label
	var down_hint := false

	if not in_d07:
		var p_layer := _get_layer_for_y(player_pos.y)
		if p_layer != target_layer:
			if p_layer == "clinic" or p_layer == "tmart":
				var exit_p := _find_interior_exit_portal(p_layer)
				if exit_p != null:
					final_pos = exit_p.global_position
				else:
					final_pos = Vector3(55.1, -22.0, -1.45) if p_layer == "clinic" else Vector3(125.2, -36.0, -1.45)
				final_label = "EXIT CLINIC" if p_layer == "clinic" else "EXIT T-MART"
				down_hint = false
			elif p_layer == "bunker":
				var shaft_up := _find_nearest_bunker_shaft(raw_pos.x)
				var sx := shaft_up.global_position.x if shaft_up != null else 22.0
				final_pos = Vector3(sx, player_pos.y, -0.95)
				final_label = "BUNKER EXIT"
				down_hint = false
			elif p_layer == "surface":
				if target_layer == "bunker":
					var shaft_dn := _find_nearest_bunker_shaft(player_pos.x)
					var sx2 := shaft_dn.global_position.x if shaft_dn != null else 22.0
					final_pos = Vector3(sx2, 0.0, -0.95)
					final_label = "BUNKER HATCH"
					down_hint = true
				elif target_layer == "clinic":
					var cportal := _find_prop(InteractableProp.PropKind.DOOR_PORTAL, "clinic")
					final_pos = cportal.global_position if cportal != null else Vector3(60.0, 0.0, -1.72)
					final_label = "MARA'S CLINIC"
					down_hint = true
				elif target_layer == "tmart":
					var tportal := _find_prop(InteractableProp.PropKind.DOOR_PORTAL, "tmart")
					final_pos = tportal.global_position if tportal != null else Vector3(144.2, 0.0, -1.65)
					final_label = "T-MART MALL"
					down_hint = true

	var dist := Vector2(final_pos.x - player_pos.x, final_pos.y - player_pos.y).length()
	return {
		"valid": true,
		"quest_id": qid,
		"world_pos": final_pos,
		"label": final_label,
		"down_hint": down_hint,
		"is_metro": is_metro,
		"distance": dist
	}


func _is_in_district_07() -> bool:
	if get_tree() != null and get_tree().current_scene != null:
		var sp := get_tree().current_scene.scene_file_path
		if sp.ends_with("district_07.tscn"):
			return true
		if not sp.is_empty():
			return false
	var zm := get_node_or_null("/root/ZoneManager")
	return zm != null and str(zm.get("current_zone_scene")).ends_with("district_07.tscn")


func _is_in_syndicate_spire() -> bool:
	if get_tree() != null and get_tree().current_scene != null:
		var sp := get_tree().current_scene.scene_file_path
		if sp.ends_with("syndicate_spire.tscn"):
			return true
		if not sp.is_empty():
			return false
	var zm := get_node_or_null("/root/ZoneManager")
	return zm != null and str(zm.get("current_zone_scene")).ends_with("syndicate_spire.tscn")


func _is_in_eden_sanctuary() -> bool:
	if get_tree() != null and get_tree().current_scene != null:
		var sp := get_tree().current_scene.scene_file_path
		if sp.ends_with("eden_sanctuary.tscn"):
			return true
		if not sp.is_empty():
			return false
	var zm := get_node_or_null("/root/ZoneManager")
	return zm != null and str(zm.get("current_zone_scene")).ends_with("eden_sanctuary.tscn")


func _find_nearest_unactivated_eden_plinth(from_pos: Vector3) -> InteractableProp:
	if get_tree() == null:
		return null
	var best: InteractableProp = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("interactables"):
		var p := node as InteractableProp
		if p == null or not is_instance_valid(p) or p.prop_kind != InteractableProp.PropKind.EDEN_MEMORY_PLINTH:
			continue
		if p.is_consumed:
			continue
		var d := Vector2(p.global_position.x - from_pos.x, p.global_position.y - from_pos.y).length()
		if d < best_d:
			best_d = d
			best = p
	return best


func _find_nearest_eden_intruder(from_pos: Vector3) -> Node3D:
	if get_tree() == null:
		return null
	var best: Node3D = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("eden_trespassers"):
		var e := node as EnemyBase
		if e == null or not is_instance_valid(e) or not e.is_alive():
			continue
		var d := Vector2(e.global_position.x - from_pos.x, e.global_position.y - from_pos.y).length()
		if d < best_d:
			best_d = d
			best = e
	return best


func _get_layer_for_y(y_val: float) -> String:
	if y_val <= -28.0:
		return "tmart"
	if y_val <= -15.0:
		return "clinic"
	if y_val < -1.5:
		return "bunker"
	return "surface"


func _find_named_npc(target_id: String, prefer_surface: bool = false, prefer_clinic: bool = false) -> Node3D:
	if get_tree() == null:
		return null
	for node in get_tree().get_nodes_in_group("named_npcs"):
		var npc := node as NPCContact
		if npc == null or not is_instance_valid(npc):
			continue
		if npc.npc_id != target_id:
			continue
		if prefer_surface:
			if npc.global_position.y >= -1.5:
				return npc
			continue
		if prefer_clinic:
			if npc.global_position.y <= -15.0 and npc.global_position.y > -28.0:
				return npc
			continue
		return npc
	return null


func _find_prop(kind: InteractableProp.PropKind, extra_id: String = "") -> InteractableProp:
	if get_tree() == null:
		return null
	for group_name in ["interactables", "hackables"]:
		for node in get_tree().get_nodes_in_group(group_name):
			var p := node as InteractableProp
			if p == null or not is_instance_valid(p):
				continue
			if p.prop_kind != kind:
				continue
			if not extra_id.is_empty() and p.quest_item_id != extra_id:
				continue
			return p
	return null


func _find_nearest_metro_terminal(from_pos: Vector3, preferred_station_id: String = "") -> InteractableProp:
	if get_tree() == null:
		return null
	var best: InteractableProp = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("interactables"):
		var p := node as InteractableProp
		if p == null or not is_instance_valid(p):
			continue
		if p.prop_kind != InteractableProp.PropKind.METRO_TERMINAL:
			continue
		if not preferred_station_id.is_empty() and p.metro_station_id == preferred_station_id:
			return p
		var d := Vector2(p.global_position.x - from_pos.x, p.global_position.y - from_pos.y).length()
		if d < best_d:
			best_d = d
			best = p
	return best


func _find_safehouse_pad(station_id: String) -> SafehousePad:
	if get_tree() == null:
		return null
	for node in get_tree().get_nodes_in_group("interactables"):
		var pad := node as SafehousePad
		if pad != null and is_instance_valid(pad) and pad.station_id == station_id:
			return pad
	return null


func _find_boss(variant: String) -> EnemyBoss:
	if get_tree() == null:
		return null
	for node in get_tree().get_nodes_in_group("enemies"):
		var b := node as EnemyBoss
		if b != null and is_instance_valid(b) and b.is_alive() and b.boss_variant == variant:
			return b
	return null


func _find_nearest_bunker_shaft(ref_x: float) -> Ladder3D:
	if get_tree() == null:
		return null
	var best: Ladder3D = null
	var best_dx := INF
	for node in get_tree().get_nodes_in_group("ladders"):
		var lad := node as Ladder3D
		if lad == null or not is_instance_valid(lad) or not lad.is_shaft:
			continue
		var dx := absf(lad.global_position.x - ref_x)
		if dx < best_dx:
			best_dx = dx
			best = lad
	return best


func _find_interior_exit_portal(player_layer: String) -> InteractableProp:
	if get_tree() == null:
		return null
	for node in get_tree().get_nodes_in_group("interactables"):
		var p := node as InteractableProp
		if p == null or not is_instance_valid(p):
			continue
		if p.prop_kind != InteractableProp.PropKind.DOOR_PORTAL or p.portal_enter_interior:
			continue
		if _get_layer_for_y(p.global_position.y) == player_layer:
			return p
	return null


func _find_nearest_uncollected_salvage(from_pos: Vector3) -> InteractableProp:
	if get_tree() == null:
		return null
	var best: InteractableProp = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("salvage_parts"):
		var p := node as InteractableProp
		if p == null or not is_instance_valid(p) or p.is_consumed or not p.visible:
			continue
		var d := absf(p.global_position.x - from_pos.x)
		if d < best_d:
			best_d = d
			best = p
	return best


func _find_nearest_active_surveillance_relay(from_pos: Vector3) -> InteractableProp:
	if get_tree() == null:
		return null
	var qm := get_node_or_null("/root/QuestManager")
	var best: InteractableProp = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("hackables"):
		var p := node as InteractableProp
		if p == null or not is_instance_valid(p):
			continue
		if p.prop_kind != InteractableProp.PropKind.SURVEILLANCE_RELAY:
			continue
		if qm != null and (qm.get("surveillance_relays_disabled") as Array).has(p.quest_item_id):
			continue
		var d := absf(p.global_position.x - from_pos.x)
		if d < best_d:
			best_d = d
			best = p
	return best


# ==============================================================================
# DIEGETIC WORLD-SPACE CRANE GRAPPLE LOCK-ON RETICLE (PORT SECTOR 07)
# ==============================================================================

func _build_grapple_reticle() -> void:
	_grapple_reticle_root = Control.new()
	_grapple_reticle_root.name = "GrappleLockReticle"
	_grapple_reticle_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grapple_reticle_root.visible = false
	_floating_layer.add_child(_grapple_reticle_root)

	_grapple_brackets = Control.new()
	_grapple_brackets.name = "ReticleBrackets"
	_grapple_brackets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grapple_brackets.size = Vector2(72.0, 72.0)
	_grapple_brackets.position = Vector2(-36.0, -36.0)
	_grapple_brackets.draw.connect(_draw_grapple_brackets)
	_grapple_reticle_root.add_child(_grapple_brackets)

	_grapple_hint_panel = PanelContainer.new()
	_grapple_hint_panel.name = "GrappleHintPill"
	_grapple_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.032, 0.056, 0.088, 0.86)
	style.border_color = Color("#5eeeff")
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	_grapple_hint_panel.add_theme_stylebox_override("panel", style)
	_grapple_reticle_root.add_child(_grapple_hint_panel)

	_grapple_hint_label = Label.new()
	_grapple_hint_label.text = "[F / RMB / HOLD SPACE] SWING"
	_grapple_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_grapple_hint_label.add_theme_font_size_override("font_size", 10)
	_grapple_hint_label.add_theme_color_override("font_color", Color("#ffe48a"))
	_grapple_hint_label.add_theme_color_override("font_outline_color", Color("#050a10"))
	_grapple_hint_label.add_theme_constant_override("outline_size", 3)
	_grapple_hint_panel.add_child(_grapple_hint_label)


func _draw_grapple_brackets() -> void:
	if _grapple_brackets == null:
		return
	var c := _grapple_brackets.size * 0.5
	var pulse := 0.5 + 0.5 * sin(_grapple_pulse_time * 5.2)
	var half_r := (16.0 if _grapple_reticle_latched else lerpf(21.0, 26.0, pulse))
	var arm := 9.0 if _grapple_reticle_latched else 10.5
	var cyan_col := Color(0.36, 0.94, 1.0, 0.95)
	var gold_col := Color(1.0, 0.82, 0.34, 0.95)
	var primary := gold_col.lerp(cyan_col, 0.35) if _grapple_reticle_latched else cyan_col.lerp(gold_col, pulse * 0.38)
	var shadow := Color(0.02, 0.05, 0.08, 0.72)

	# 4 crisp tactical corner brackets
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var corner := c + Vector2(sx * half_r, sy * half_r)
			var p_h := corner + Vector2(-sx * arm, 0.0)
			var p_v := corner + Vector2(0.0, -sy * arm)
			_grapple_brackets.draw_line(corner, p_h, shadow, 4.0)
			_grapple_brackets.draw_line(corner, p_v, shadow, 4.0)
			_grapple_brackets.draw_line(corner, p_h, primary, 2.2)
			_grapple_brackets.draw_line(corner, p_v, primary, 2.2)

	# Subtle inner diamond reticle centered directly on pulley hook
	var d := 5.5 if _grapple_reticle_latched else lerpf(6.5, 8.0, pulse)
	var pts := PackedVector2Array([
		c + Vector2(0.0, -d),
		c + Vector2(d, 0.0),
		c + Vector2(0.0, d),
		c + Vector2(-d, 0.0),
		c + Vector2(0.0, -d),
	])
	_grapple_brackets.draw_polyline(pts, gold_col if not _grapple_reticle_latched else cyan_col, 1.6, true)


func _update_grapple_reticle(delta: float) -> void:
	if _grapple_reticle_root == null:
		return
	if GameState.is_ui_open() or _player_ref == null or not is_instance_valid(_player_ref):
		_grapple_reticle_root.visible = false
		return

	var anchor: Node3D = null
	var latched := false
	if _player_ref.has_method("get_active_swing_anchor"):
		anchor = _player_ref.call("get_active_swing_anchor") as Node3D
		if anchor != null and is_instance_valid(anchor):
			latched = true
	if anchor == null and _player_ref.has_method("get_locked_swing_anchor"):
		anchor = _player_ref.call("get_locked_swing_anchor") as Node3D

	if anchor == null or not is_instance_valid(anchor):
		_grapple_reticle_root.visible = false
		return

	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(anchor.global_position):
		_grapple_reticle_root.visible = false
		return

	_grapple_pulse_time += delta
	_grapple_reticle_latched = latched
	var spos := cam.unproject_position(anchor.global_position)
	_grapple_reticle_root.position = spos
	_grapple_reticle_root.visible = true

	if _grapple_hint_label != null and _grapple_hint_panel != null:
		if latched:
			_grapple_hint_label.text = "L/R PUMP  ·  TAP [LAUNCH]" if _is_mobile_hud else "[A/D] PUMP  ·  [RELEASE / SPACE] LAUNCH"
			_grapple_hint_panel.modulate.a = 0.72
		else:
			_grapple_hint_label.text = "TAP [SWING] TO GRAPPLE" if _is_mobile_hud else "[F / RMB / HOLD SPACE] SWING"
			_grapple_hint_panel.modulate.a = 0.96
		var pill_sz := _grapple_hint_panel.get_combined_minimum_size()
		_grapple_hint_panel.size = pill_sz
		_grapple_hint_panel.position = Vector2(-pill_sz.x * 0.5, 29.0)

	if _grapple_brackets != null:
		_grapple_brackets.queue_redraw()


func is_grapple_reticle_visible() -> bool:
	return _grapple_reticle_root != null and _grapple_reticle_root.visible
