class_name PauseMenuUI
extends CanvasLayer

## Tactical pause / quick-debug overlay toggled with ESC during active gameplay.
## Provides Resume, God Mode (F4), Debug Overlay (F3), and Return to Main Menu.

signal debug_overlay_requested
signal main_menu_requested

var _god_btn: Button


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
		close_pause()
		get_viewport().set_input_as_handled()
	elif not GameState.is_ui_open() and GameState.active_tutorial_kind.is_empty():
		open_pause()
		get_viewport().set_input_as_handled()


func open_pause() -> void:
	_sync_god_button(GameState.god_mode)
	visible = true
	GameState.set_modal_open("pause_menu", true)


func close_pause() -> void:
	visible = false
	GameState.set_modal_open("pause_menu", false)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.06, 0.62)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color(0.04, 0.058, 0.09, 0.96)
	pstyle.border_color = Color("#4ecdc4")
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(0)
	pstyle.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", pstyle)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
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
	btn.custom_minimum_size = Vector2(260, 38)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 13)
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
