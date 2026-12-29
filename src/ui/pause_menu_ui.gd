class_name PauseMenuUI
extends CanvasLayer

## Tactical pause / quick-debug overlay toggled with ESC during active gameplay.
## Provides Resume, Controls / Field Guide overlay, Reset Tutorial Hints,
## God Mode (F4), Debug Overlay (F3), and Return to Main Menu.

signal debug_overlay_requested
signal main_menu_requested
signal skip_prologue_requested

var _menu_center: CenterContainer
var _safe_margin: MarginContainer
var _guide_panel: PanelContainer
var _guide_content: ControlsGuidePanel
var _god_btn: Button
var _reset_hints_btn: Button
var _skip_prologue_btn: Button
var _audio_sliders: Dictionary = {}
var _audio_pct_labels: Dictionary = {}
var _mute_btn: Button
var _shake_btn: Button
var _syncing_audio_ui: bool = false
var _is_mobile_ui: bool = false


func _ready() -> void:
	layer = 28
	visible = false
	_is_mobile_ui = _detect_mobile_platform()
	_build_ui()
	if _is_mobile_ui:
		_apply_mobile_safe_margins()
		var mrp := get_node_or_null("/root/MobileRuntimeProfile")
		if mrp != null and mrp.has_signal("safe_area_changed") and not mrp.is_connected("safe_area_changed", _on_safe_area_changed):
			mrp.connect("safe_area_changed", _on_safe_area_changed)
	GameState.god_mode_changed.connect(_sync_god_button)
	_sync_god_button(GameState.god_mode)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_signal("audio_settings_changed"):
		am.connect("audio_settings_changed", _sync_audio_controls)
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_signal("screen_shake_setting_changed"):
		cfx.connect("screen_shake_setting_changed", _sync_screen_shake_button)
	_sync_audio_controls()
	_sync_screen_shake_button()


func _detect_mobile_platform() -> bool:
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	return mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform"))


func _on_safe_area_changed(_margins: Dictionary) -> void:
	_apply_mobile_safe_margins()
	_apply_responsive_guide_anchors()


func _apply_mobile_safe_margins() -> void:
	if not _is_mobile_ui or _safe_margin == null:
		return
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	var m: Dictionary = mrp.call("get_safe_margins") if (mrp != null and mrp.has_method("get_safe_margins")) else {}
	_safe_margin.add_theme_constant_override("margin_left", int(round(maxf(float(m.get("left", 0.0)), 18.0) + 10.0)))
	_safe_margin.add_theme_constant_override("margin_right", int(round(maxf(float(m.get("right", 0.0)), 18.0) + 10.0)))
	_safe_margin.add_theme_constant_override("margin_top", int(round(maxf(float(m.get("top", 0.0)), 10.0) + 8.0)))
	_safe_margin.add_theme_constant_override("margin_bottom", int(round(maxf(float(m.get("bottom", 0.0)), 12.0) + 8.0)))


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if visible:
		if is_controls_guide_open():
			close_controls_guide()
		else:
			close_pause()
		get_viewport().set_input_as_handled()
	elif not GameState.is_ui_open() and GameState.active_tutorial_kind.is_empty():
		open_pause()
		get_viewport().set_input_as_handled()


func open_pause() -> void:
	_sync_god_button(GameState.god_mode)
	_sync_reset_hints_button(false)
	_sync_audio_controls()
	_sync_screen_shake_button()
	close_controls_guide()
	visible = true
	GameState.set_modal_open("pause_menu", true)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "ui_chime", -6.5, 0.04)


func close_pause() -> void:
	close_controls_guide()
	visible = false
	GameState.set_modal_open("pause_menu", false)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "ui_click", -7.5, 0.04)


func get_audio_slider(bus_name: String) -> HSlider:
	return _audio_sliders.get(bus_name, null) as HSlider


func get_audio_mute_button() -> Button:
	return _mute_btn


func get_screen_shake_button() -> Button:
	return _shake_btn


func open_controls_guide() -> void:
	if _guide_content != null:
		_guide_content.refresh_bindings()
	_apply_responsive_guide_anchors()
	if _menu_center != null:
		_menu_center.visible = false
	if _guide_panel != null:
		_guide_panel.visible = true


func close_controls_guide() -> void:
	if _guide_panel != null:
		_guide_panel.visible = false
	if _menu_center != null:
		_menu_center.visible = true


func is_controls_guide_open() -> bool:
	return _guide_panel != null and _guide_panel.visible


func get_controls_guide_panel() -> ControlsGuidePanel:
	return _guide_content


func set_prologue_mode(enabled: bool) -> void:
	if _skip_prologue_btn != null:
		_skip_prologue_btn.visible = enabled


func get_skip_prologue_button() -> Button:
	return _skip_prologue_btn


func reset_tutorial_hints() -> void:
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null and tm.has_method("reset_hints"):
		tm.call("reset_hints", true)
	GameState.tutorial_parry_done = false
	GameState.tutorial_dodge_done = false
	GameState.onboarding_street_reached = false
	_sync_reset_hints_button(true)
	GameState.push_notification("TUTORIAL HINTS RESET — CONTEXTUAL GUIDES RE-ARMED")


func _apply_responsive_guide_anchors() -> void:
	if _guide_panel == null:
		return
	var vp := get_viewport()
	var narrow := vp != null and vp.get_visible_rect().size.x < 860.0
	_guide_panel.anchor_left = 0.04 if narrow else 0.12
	_guide_panel.anchor_right = 0.96 if narrow else 0.88
	_guide_panel.anchor_top = 0.05 if narrow else 0.07
	_guide_panel.anchor_bottom = 0.95 if narrow else 0.93
	if _is_mobile_ui:
		var mrp := get_node_or_null("/root/MobileRuntimeProfile")
		var m: Dictionary = mrp.call("get_safe_margins") if (mrp != null and mrp.has_method("get_safe_margins")) else {}
		_guide_panel.anchor_left = 0.0
		_guide_panel.anchor_right = 1.0
		_guide_panel.anchor_top = 0.0
		_guide_panel.anchor_bottom = 1.0
		_guide_panel.offset_left = maxf(float(m.get("left", 0.0)), 18.0) + 18.0
		_guide_panel.offset_right = -(maxf(float(m.get("right", 0.0)), 18.0) + 18.0)
		_guide_panel.offset_top = maxf(float(m.get("top", 0.0)), 10.0) + 14.0
		_guide_panel.offset_bottom = -(maxf(float(m.get("bottom", 0.0)), 12.0) + 14.0)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.06, 0.66)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(backdrop)

	_safe_margin = MarginContainer.new()
	_safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_safe_margin)

	_menu_center = CenterContainer.new()
	_menu_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe_margin.add_child(_menu_center)

	var panel := PanelContainer.new()
	if _is_mobile_ui:
		ShadowUITheme.apply_panel(panel, 1, 18, false, ShadowUITheme.PAL_BORDER_PACK)
	else:
		var pstyle := StyleBoxFlat.new()
		pstyle.bg_color = Color(0.04, 0.058, 0.09, 0.96)
		pstyle.border_color = Color("#4ecdc4")
		pstyle.set_border_width_all(2)
		pstyle.set_corner_radius_all(0)
		pstyle.set_content_margin_all(20)
		panel.add_theme_stylebox_override("panel", pstyle)
	_menu_center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8 if _is_mobile_ui else 9)
	panel.add_child(vbox)

	var header := Label.new()
	header.text = "SECTOR ZERO // PAUSED"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 18)
	header.add_theme_color_override("font_color", Color("#eef5fb"))
	vbox.add_child(header)

	var sub := Label.new()
	sub.text = "TACTICAL SYSTEM INTERRUPT"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 10)
	sub.add_theme_color_override("font_color", Color("#79a7bd"))
	vbox.add_child(sub)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	var body_hbox := HBoxContainer.new()
	body_hbox.add_theme_constant_override("separation", 18)
	vbox.add_child(body_hbox)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 9)
	body_hbox.add_child(left_col)

	var resume_btn := _make_button("RESUME" if _is_mobile_ui else "RESUME  [ESC]", Color("#4ecdc4"))
	resume_btn.pressed.connect(close_pause)
	left_col.add_child(resume_btn)

	_skip_prologue_btn = _make_button("SKIP PROLOGUE", Color("#ffbe5c"))
	_skip_prologue_btn.name = "PauseSkipPrologueButton"
	_skip_prologue_btn.visible = false
	_skip_prologue_btn.pressed.connect(func() -> void:
		_play_ui_click()
		close_pause()
		skip_prologue_requested.emit()
	)
	left_col.add_child(_skip_prologue_btn)

	var guide_btn := _make_button("CONTROLS / GUIDE", Color("#e8a848"))
	guide_btn.name = "PauseControlsGuideButton"
	guide_btn.pressed.connect(func() -> void:
		_play_ui_click()
		open_controls_guide()
	)
	left_col.add_child(guide_btn)

	_reset_hints_btn = _make_button("RESET TUTORIAL HINTS", Color("#79c9c3"))
	_reset_hints_btn.name = "PauseResetHintsButton"
	_reset_hints_btn.pressed.connect(func() -> void:
		_play_ui_click()
		reset_tutorial_hints()
	)
	left_col.add_child(_reset_hints_btn)

	_god_btn = _make_button("GOD MODE: OFF" if _is_mobile_ui else "GOD MODE: OFF  [F4]", Color("#ffd86b"))
	_god_btn.pressed.connect(func() -> void:
		_play_ui_click()
		GameState.toggle_god_mode()
	)
	left_col.add_child(_god_btn)

	var dbg_btn := _make_button("DEBUG OVERLAY" if _is_mobile_ui else "DEBUG OVERLAY  [F3]", Color("#a8d4e6"))
	dbg_btn.pressed.connect(func() -> void:
		_play_ui_click()
		close_pause()
		debug_overlay_requested.emit()
	)
	left_col.add_child(dbg_btn)

	var menu_btn := _make_button("MAIN MENU", Color("#d96b73"))
	menu_btn.pressed.connect(func() -> void:
		_play_ui_click()
		close_pause()
		main_menu_requested.emit()
	)
	left_col.add_child(menu_btn)

	# --- AUDIO SETTINGS SECTION ---
	var audio_panel := PanelContainer.new()
	audio_panel.name = "AudioSettingsPanel"
	audio_panel.custom_minimum_size = Vector2(276, 0)
	if _is_mobile_ui:
		ShadowUITheme.apply_panel(audio_panel, 2, 16, true, ShadowUITheme.PAL_BORDER_MID)
	else:
		var astyle := StyleBoxFlat.new()
		astyle.bg_color = Color(0.032, 0.048, 0.076, 0.95)
		astyle.border_color = Color("#2f5568")
		astyle.set_border_width_all(1)
		astyle.set_corner_radius_all(0)
		astyle.set_content_margin_all(14)
		audio_panel.add_theme_stylebox_override("panel", astyle)
	body_hbox.add_child(audio_panel)

	var avbox := VBoxContainer.new()
	avbox.add_theme_constant_override("separation", 9)
	audio_panel.add_child(avbox)

	var a_hdr := Label.new()
	a_hdr.text = "AUDIO SETTINGS"
	a_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	a_hdr.add_theme_font_size_override("font_size", 13)
	a_hdr.add_theme_color_override("font_color", Color("#4ecdc4"))
	avbox.add_child(a_hdr)

	var a_sub := Label.new()
	a_sub.text = "DYNAMIC MIX // BUS LEVELS"
	a_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	a_sub.add_theme_font_size_override("font_size", 9)
	a_sub.add_theme_color_override("font_color", Color("#79a7bd"))
	avbox.add_child(a_sub)

	avbox.add_child(HSeparator.new())

	for spec in [
		{"bus": "Master", "label": "MASTER", "accent": Color("#eef5fb")},
		{"bus": "Music", "label": "MUSIC", "accent": Color("#4ecdc4")},
		{"bus": "Ambience", "label": "AMBIENCE", "accent": Color("#8ab0d1")},
		{"bus": "SFX", "label": "SFX", "accent": Color("#ffd86b")},
	]:
		_add_audio_slider_row(avbox, str(spec["bus"]), str(spec["label"]), spec["accent"] as Color)

	_mute_btn = _make_button("AUDIO: ACTIVE (MUTE)", Color("#4ecdc4"))
	_mute_btn.name = "AudioMuteButton"
	_mute_btn.custom_minimum_size = Vector2(260, 48) if _is_mobile_ui else Vector2(246, 34)
	_mute_btn.pressed.connect(func() -> void:
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("toggle_mute"):
			am.call("toggle_mute", true)
		_sync_audio_controls()
		_play_ui_click()
	)
	avbox.add_child(_mute_btn)

	avbox.add_child(HSeparator.new())

	_shake_btn = _make_button("SCREEN SHAKE: ON", Color("#4ecdc4"))
	_shake_btn.name = "ScreenShakeToggleButton"
	_shake_btn.custom_minimum_size = Vector2(260, 48) if _is_mobile_ui else Vector2(246, 34)
	_shake_btn.pressed.connect(func() -> void:
		var cfx := get_node_or_null("/root/CombatFXManager")
		if cfx != null and cfx.has_method("toggle_screen_shake"):
			cfx.call("toggle_screen_shake", true)
		_sync_screen_shake_button()
		_play_ui_click()
	)
	avbox.add_child(_shake_btn)

	# --- CONTROLS / FIELD GUIDE OVERLAY ---
	_guide_panel = PanelContainer.new()
	_guide_panel.name = "PauseControlsGuideOverlay"
	_guide_panel.visible = false
	if _is_mobile_ui:
		ShadowUITheme.apply_panel(_guide_panel, 1, 18, false, ShadowUITheme.PAL_BORDER_PACK)
	else:
		var gstyle := StyleBoxFlat.new()
		gstyle.bg_color = Color(0.036, 0.054, 0.086, 0.96)
		gstyle.border_color = Color("#e8a848")
		gstyle.set_border_width_all(2)
		gstyle.set_corner_radius_all(0)
		gstyle.set_content_margin_all(16)
		_guide_panel.add_theme_stylebox_override("panel", gstyle)
	root.add_child(_guide_panel)
	_apply_responsive_guide_anchors()

	var gvbox := VBoxContainer.new()
	gvbox.add_theme_constant_override("separation", 10)
	_guide_panel.add_child(gvbox)

	var gtop := HBoxContainer.new()
	gtop.add_theme_constant_override("separation", 10)
	gvbox.add_child(gtop)

	var gtitle := Label.new()
	gtitle.text = "SECTOR ZERO // CONTROLS & COMBAT FIELD GUIDE"
	gtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gtitle.add_theme_font_size_override("font_size", 14)
	gtitle.add_theme_color_override("font_color", Color("#ffd86b"))
	gtop.add_child(gtitle)

	var back_btn := Button.new()
	back_btn.name = "PauseGuideBackButton"
	back_btn.text = "[X] BACK" if _is_mobile_ui else "BACK [ESC]"
	back_btn.focus_mode = Control.FOCUS_NONE
	if _is_mobile_ui:
		back_btn.custom_minimum_size = Vector2(124, 48)
		back_btn.add_theme_font_size_override("font_size", 14)
		ShadowUITheme.apply_button(back_btn, Color("#8ac6c8"), ShadowUITheme.PAL_BORDER_BRIGHT, ShadowUITheme.PAL_BORDER_MID, 12, 6)
	else:
		back_btn.add_theme_font_size_override("font_size", 11)
		back_btn.add_theme_color_override("font_color", Color("#4ecdc4"))
	back_btn.pressed.connect(close_controls_guide)
	gtop.add_child(back_btn)

	var gscroll := ScrollContainer.new()
	gscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	gvbox.add_child(gscroll)

	_guide_content = ControlsGuidePanel.new()
	_guide_content.name = "PauseControlsGuidePanel"
	gscroll.add_child(_guide_content)


func _sync_reset_hints_button(was_reset: bool) -> void:
	if _reset_hints_btn == null:
		return
	if was_reset:
		_reset_hints_btn.text = "[ TUTORIAL HINTS RESET! ]"
		_reset_hints_btn.add_theme_color_override("font_color", Color("#4ecdc4"))
	else:
		_reset_hints_btn.text = "[ RESET TUTORIAL HINTS ]"
		_reset_hints_btn.add_theme_color_override("font_color", Color("#79c9c3"))


func _sync_god_button(enabled: bool) -> void:
	if _god_btn == null:
		return
	if enabled:
		_god_btn.text = "[ GOD MODE: ON ]" if _is_mobile_ui else "[ GOD MODE: ON  [F4] ]"
		_god_btn.add_theme_color_override("font_color", Color("#ffd86b"))
	else:
		_god_btn.text = "[ GOD MODE: OFF ]" if _is_mobile_ui else "[ GOD MODE: OFF [F4] ]"
		_god_btn.add_theme_color_override("font_color", Color("#98aebb"))


func _make_button(label_text: String, accent: Color) -> Button:
	var btn := Button.new()
	btn.text = "[ %s ]" % label_text
	btn.custom_minimum_size = Vector2(290, 48) if _is_mobile_ui else Vector2(280, 36)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 14 if _is_mobile_ui else 12)
	if _is_mobile_ui:
		ShadowUITheme.apply_button(btn, accent, ShadowUITheme.PAL_BORDER_BRIGHT, ShadowUITheme.PAL_BORDER_MID, 12, 7)
	else:
		btn.add_theme_color_override("font_color", accent)

		var normal := StyleBoxFlat.new()
		normal.bg_color = Color(0.065, 0.095, 0.14, 0.94)
		normal.border_color = Color("#31465c")
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(0)

		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color(0.11, 0.17, 0.25, 0.98)
		hover.border_color = accent

		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", hover)
	return btn


func _add_audio_slider_row(parent: VBoxContainer, bus_name: String, display_label: String, accent: Color) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	parent.add_child(row)

	var top := HBoxContainer.new()
	row.add_child(top)

	var lbl := Label.new()
	lbl.text = display_label
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", accent)
	top.add_child(lbl)

	var pct := Label.new()
	pct.text = "85%"
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.add_theme_font_size_override("font_size", 11)
	pct.add_theme_color_override("font_color", Color("#9ec4d6"))
	top.add_child(pct)
	_audio_pct_labels[bus_name] = pct

	var slider := HSlider.new()
	slider.name = "Audio%sSlider" % bus_name
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = 0.85
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size = Vector2(260, 32) if _is_mobile_ui else Vector2(246, 18)

	var bg_box := StyleBoxFlat.new()
	bg_box.bg_color = ShadowUITheme.PAL_BG_DARK if _is_mobile_ui else Color(0.08, 0.12, 0.18, 0.95)
	bg_box.border_color = ShadowUITheme.PAL_BORDER_DIM if _is_mobile_ui else Color("#2a4256")
	bg_box.set_border_width_all(1)
	bg_box.content_margin_top = 4
	bg_box.content_margin_bottom = 4

	var fill_box := StyleBoxFlat.new()
	fill_box.bg_color = accent
	fill_box.content_margin_top = 4
	fill_box.content_margin_bottom = 4

	slider.add_theme_stylebox_override("slider", bg_box)
	slider.add_theme_stylebox_override("grabber_area", fill_box)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_box)

	slider.value_changed.connect(func(val: float) -> void:
		if _syncing_audio_ui:
			return
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("set_bus_volume"):
			am.call("set_bus_volume", bus_name, val, true)
		_update_pct_label(bus_name, val)
	)
	row.add_child(slider)
	_audio_sliders[bus_name] = slider


func _update_pct_label(bus_name: String, val: float) -> void:
	var lbl := _audio_pct_labels.get(bus_name, null) as Label
	if lbl != null:
		lbl.text = "%d%%" % int(round(clampf(val, 0.0, 1.0) * 100.0))


func _sync_audio_controls() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am == null:
		return
	_syncing_audio_ui = true
	for bus_name in ["Master", "Music", "Ambience", "SFX"]:
		var val := float(am.call("get_bus_volume", bus_name)) if am.has_method("get_bus_volume") else 0.85
		var slider := _audio_sliders.get(bus_name, null) as HSlider
		if slider != null:
			slider.value = val
		_update_pct_label(bus_name, val)
	var muted := bool(am.call("is_muted")) if am.has_method("is_muted") else false
	if _mute_btn != null:
		if muted:
			_mute_btn.text = "[ AUDIO: MUTED (UNMUTE) ]"
			_mute_btn.add_theme_color_override("font_color", Color("#ff6b78"))
		else:
			_mute_btn.text = "[ MUTE AUDIO: OFF ]"
			_mute_btn.add_theme_color_override("font_color", Color("#4ecdc4"))
	_syncing_audio_ui = false


func _sync_screen_shake_button(_enabled_arg: bool = true) -> void:
	if _shake_btn == null:
		return
	var cfx := get_node_or_null("/root/CombatFXManager")
	var enabled := bool(cfx.call("is_screen_shake_enabled")) if (cfx != null and cfx.has_method("is_screen_shake_enabled")) else true
	if enabled:
		_shake_btn.text = "[ SCREEN SHAKE: ON ]"
		_shake_btn.add_theme_color_override("font_color", Color("#4ecdc4"))
	else:
		_shake_btn.text = "[ SCREEN SHAKE: OFF ]"
		_shake_btn.add_theme_color_override("font_color", Color("#ff8a96"))


func _play_ui_click() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "ui_click", -7.5, 0.05)
