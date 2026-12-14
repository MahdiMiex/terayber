class_name PauseMenuUI
extends CanvasLayer

## Tactical pause / quick-debug overlay toggled with ESC during active gameplay.
## Provides Resume, Controls / Field Guide overlay, Reset Tutorial Hints,
## God Mode (F4), Debug Overlay (F3), and Return to Main Menu.

signal debug_overlay_requested
signal main_menu_requested

var _menu_center: CenterContainer
var _guide_panel: PanelContainer
var _guide_content: ControlsGuidePanel
var _god_btn: Button
var _reset_hints_btn: Button


func _ready() -> void:
	layer = 28
	visible = false
	_build_ui()
	GameState.god_mode_changed.connect(_sync_god_button)
	_sync_god_button(GameState.god_mode)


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
	close_controls_guide()
	visible = true
	GameState.set_modal_open("pause_menu", true)


func close_pause() -> void:
	close_controls_guide()
	visible = false
	GameState.set_modal_open("pause_menu", false)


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

	_menu_center = CenterContainer.new()
	_menu_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_menu_center)

	var panel := PanelContainer.new()
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color(0.04, 0.058, 0.09, 0.96)
	pstyle.border_color = Color("#4ecdc4")
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(0)
	pstyle.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", pstyle)
	_menu_center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 9)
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

	var resume_btn := _make_button("RESUME  [ESC]", Color("#4ecdc4"))
	resume_btn.pressed.connect(close_pause)
	vbox.add_child(resume_btn)

	var guide_btn := _make_button("CONTROLS / GUIDE", Color("#e8a848"))
	guide_btn.name = "PauseControlsGuideButton"
	guide_btn.pressed.connect(open_controls_guide)
	vbox.add_child(guide_btn)

	_reset_hints_btn = _make_button("RESET TUTORIAL HINTS", Color("#79c9c3"))
	_reset_hints_btn.name = "PauseResetHintsButton"
	_reset_hints_btn.pressed.connect(reset_tutorial_hints)
	vbox.add_child(_reset_hints_btn)

	_god_btn = _make_button("GOD MODE: OFF  [F4]", Color("#ffd86b"))
	_god_btn.pressed.connect(func() -> void:
		GameState.toggle_god_mode()
	)
	vbox.add_child(_god_btn)

	var dbg_btn := _make_button("DEBUG OVERLAY  [F3]", Color("#a8d4e6"))
	dbg_btn.pressed.connect(func() -> void:
		close_pause()
		debug_overlay_requested.emit()
	)
	vbox.add_child(dbg_btn)

	var menu_btn := _make_button("MAIN MENU", Color("#d96b73"))
	menu_btn.pressed.connect(func() -> void:
		close_pause()
		main_menu_requested.emit()
	)
	vbox.add_child(menu_btn)

	# --- CONTROLS / FIELD GUIDE OVERLAY ---
	_guide_panel = PanelContainer.new()
	_guide_panel.name = "PauseControlsGuideOverlay"
	_guide_panel.visible = false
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
	back_btn.text = "BACK [ESC]"
	back_btn.focus_mode = Control.FOCUS_NONE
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
		_god_btn.text = "[ GOD MODE: ON  [F4] ]"
		_god_btn.add_theme_color_override("font_color", Color("#ffd86b"))
	else:
		_god_btn.text = "[ GOD MODE: OFF [F4] ]"
		_god_btn.add_theme_color_override("font_color", Color("#98aebb"))


func _make_button(label_text: String, accent: Color) -> Button:
	var btn := Button.new()
	btn.text = "[ %s ]" % label_text
	btn.custom_minimum_size = Vector2(280, 36)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 12)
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
