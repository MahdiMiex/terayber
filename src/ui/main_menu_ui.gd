class_name MainMenuUI
extends CanvasLayer

## Live-backdrop startup Main Menu floating over the rainy 2.5D Rooftop & Megacity skyline.

var _menu_card: PanelContainer
var _controls_card: PanelContainer
var _arch_buttons: Dictionary = {}
var _safe_margin: MarginContainer
var _is_mobile_ui: bool = false


func _ready() -> void:
	layer = 30
	_is_mobile_ui = _detect_mobile_platform()
	_build_ui()
	if _is_mobile_ui:
		_apply_mobile_safe_margins()
		var mrp := get_node_or_null("/root/MobileRuntimeProfile")
		if mrp != null and mrp.has_signal("safe_area_changed") and not mrp.is_connected("safe_area_changed", _on_safe_area_changed):
			mrp.connect("safe_area_changed", _on_safe_area_changed)
	if not GameState.game_started.is_connected(_on_game_started):
		GameState.game_started.connect(_on_game_started)
	if not GameState.customization_changed.is_connected(_refresh_archetype_buttons):
		GameState.customization_changed.connect(_refresh_archetype_buttons)
	_refresh_archetype_buttons()
	var zm := get_node_or_null("/root/ZoneManager")
	if GameState.has_meta("auto_start_new_game"):
		GameState.remove_meta("auto_start_new_game")
		start_game()
	elif zm != null and not str(zm.get("pending_spawn_zone_id")).is_empty():
		visible = false
		GameState.set_modal_open("main_menu", false)
	else:
		open_menu()


func _detect_mobile_platform() -> bool:
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	return mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform"))


func _on_safe_area_changed(_margins: Dictionary) -> void:
	_apply_mobile_safe_margins()


func _apply_mobile_safe_margins() -> void:
	if not _is_mobile_ui or _safe_margin == null:
		return
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	var m: Dictionary = mrp.call("get_safe_margins") if (mrp != null and mrp.has_method("get_safe_margins")) else {}
	_safe_margin.add_theme_constant_override("margin_left", int(round(maxf(float(m.get("left", 0.0)), 18.0) + 10.0)))
	_safe_margin.add_theme_constant_override("margin_right", int(round(maxf(float(m.get("right", 0.0)), 18.0) + 10.0)))
	_safe_margin.add_theme_constant_override("margin_top", int(round(maxf(float(m.get("top", 0.0)), 10.0) + 8.0)))
	_safe_margin.add_theme_constant_override("margin_bottom", int(round(maxf(float(m.get("bottom", 0.0)), 12.0) + 8.0)))


func _on_game_started() -> void:
	visible = false


func open_menu() -> void:
	visible = true
	if _menu_card != null:
		_menu_card.visible = true
	if _controls_card != null:
		_controls_card.visible = false
	GameState.set_modal_open("main_menu", true)


func start_game() -> void:
	visible = false
	GameState.start_game_from_menu()


func start_new_game() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("reset_campaign_save"):
		sm.call("reset_campaign_save")
	else:
		GameState.reset_state()
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null:
		zm.set("pending_spawn_zone_id", "")
	GameState.set_modal_open("main_menu", false)
	GameState.set_meta("auto_start_new_game", true)
	visible = false
	if get_tree() != null:
		var target := "res://scenes/prologue_lab.tscn" if (GameState == null or not GameState.opening_sequence_seen) else "res://scenes/main.tscn"
		get_tree().change_scene_to_file(target)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	# Subtle top/left vignette keeping the rainy skyline & rooftop clearly visible
	var tint := ColorRect.new()
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.color = Color(0.03, 0.05, 0.09, 0.34)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tint)

	_safe_margin = MarginContainer.new()
	_safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_safe_margin)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe_margin.add_child(center)

	# --- MAIN MENU CARD ---
	_menu_card = _make_pixel_panel(Color("#4ecdc4"))
	_menu_card.custom_minimum_size = Vector2(460, 440) if _is_mobile_ui else Vector2(440, 405)
	center.add_child(_menu_card)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10 if _is_mobile_ui else 12)
	_menu_card.add_child(vbox)

	var qm_menu := get_node_or_null("/root/QuestManager")
	var act3_done_menu := qm_menu != null and bool(qm_menu.get("act3_completed"))
	var tag_lbl := Label.new()
	tag_lbl.text = "// CYBERPUNK 2.5D ACTION-RPG  •  [ACT 3 COMPLETE]" if act3_done_menu else "// CYBERPUNK 2.5D ACTION-RPG"
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.add_theme_font_size_override("font_size", 11)
	tag_lbl.add_theme_color_override("font_color", Color("#e8a848"))
	vbox.add_child(tag_lbl)

	var title_lbl := Label.new()
	title_lbl.text = "SECTOR ZERO"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 36)
	title_lbl.add_theme_color_override("font_color", Color("#eaf4ff"))
	vbox.add_child(title_lbl)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(280, 2)
	div.color = ShadowUITheme.PAL_BORDER_DIM if _is_mobile_ui else Color("#2e455c")
	vbox.add_child(div)

	var arch_lbl := Label.new()
	arch_lbl.text = "SELECT OPERATIVE"
	arch_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arch_lbl.add_theme_font_size_override("font_size", 11)
	arch_lbl.add_theme_color_override("font_color", Color("#9ab0c7"))
	vbox.add_child(arch_lbl)

	var arch_row := HBoxContainer.new()
	arch_row.alignment = BoxContainer.ALIGNMENT_CENTER
	arch_row.add_theme_constant_override("separation", 8)
	vbox.add_child(arch_row)

	_arch_buttons.clear()
	for arch_id in GameState.ARCHETYPE_ORDER:
		var spec: Dictionary = GameState.ARCHETYPES[arch_id]
		var abtn := _make_menu_button("%s" % str(spec["name"]), spec["accent"] as Color)
		abtn.name = "MenuOperative_%s" % arch_id.to_upper()
		abtn.custom_minimum_size = Vector2(170, 48) if _is_mobile_ui else Vector2(145, 34)
		abtn.add_theme_font_size_override("font_size", 14 if _is_mobile_ui else 13)
		abtn.pressed.connect(func() -> void: GameState.set_player_archetype(arch_id))
		arch_row.add_child(abtn)
		_arch_buttons[arch_id] = abtn

	var sm_check := get_node_or_null("/root/SaveManager")
	var has_save := sm_check != null and sm_check.has_method("has_campaign_progress") and bool(sm_check.call("has_campaign_progress"))
	var play_btn := _make_menu_button("CONTINUE" if has_save else "PLAY", Color("#4ecdc4"))
	play_btn.name = "MenuPlayButton"
	play_btn.pressed.connect(start_game)
	vbox.add_child(play_btn)

	var new_game_btn := _make_menu_button("NEW GAME", Color("#ff8f5c"))
	new_game_btn.name = "MenuNewGameButton"
	new_game_btn.pressed.connect(start_new_game)
	vbox.add_child(new_game_btn)

	var ctrl_btn := _make_menu_button("CONTROLS", Color("#e8a848"))
	ctrl_btn.pressed.connect(_show_controls)
	vbox.add_child(ctrl_btn)

	var quit_btn := _make_menu_button("QUIT", Color("#9ab0c7"))
	quit_btn.pressed.connect(func() -> void: get_tree().quit())
	vbox.add_child(quit_btn)

	# --- CONTROLS OVERLAY CARD ---
	_controls_card = _make_pixel_panel(Color("#e8a848"))
	_controls_card.custom_minimum_size = Vector2(540, 360)
	_controls_card.visible = false
	center.add_child(_controls_card)

	var cvbox := VBoxContainer.new()
	cvbox.add_theme_constant_override("separation", 10)
	_controls_card.add_child(cvbox)

	var ctitle := Label.new()
	ctitle.text = "CONTROLS // FIELD MANUAL"
	ctitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctitle.add_theme_font_size_override("font_size", 18)
	ctitle.add_theme_color_override("font_color", Color("#e8a848"))
	cvbox.add_child(ctitle)

	var cbody := Label.new()
	cbody.text = (
		"A / D (Left / Right) : Move horizontally\n"
		+ "W / S (Up / Down)   : Step depth in/out & use stairs\n"
		+ "Space               : Jump (climb crates & catwalks)\n"
		+ "Left Click / J      : 3-Hit Melee Combo (+20% Gun)\n"
		+ "Right Click / K     : Parry Yellow Attacks (+40% Gun)\n"
		+ "Shift / L           : Dodge Red Attacks (+35% Gun)\n"
		+ "F / Middle Click    : Charged Sidearm / Finisher\n"
		+ "E                   : Talk, Loot, Wardrobe, Metro, Push (E+A/D)\n"
		+ "Q                   : Hack Gate / Searchlight / Drone (RAM)\n"
		+ "V                   : Cycle Camera Zoom (Close / Default / Wide)\n"
		+ "Tab                 : Wingman PDA (Quests, Lore, Customize)"
	)
	cbody.add_theme_font_size_override("font_size", 13)
	cbody.add_theme_color_override("font_color", Color("#dbe8f5"))
	cvbox.add_child(cbody)

	var back_btn := _make_menu_button("BACK", Color("#4ecdc4"))
	back_btn.pressed.connect(_hide_controls)
	cvbox.add_child(back_btn)


func _show_controls() -> void:
	_menu_card.visible = false
	_controls_card.visible = true


func _hide_controls() -> void:
	_controls_card.visible = false
	_menu_card.visible = true


func _refresh_archetype_buttons() -> void:
	for arch_id in _arch_buttons.keys():
		var btn := _arch_buttons[arch_id] as Button
		if btn == null:
			continue
		var spec: Dictionary = GameState.ARCHETYPES[arch_id]
		var active: bool = (arch_id == GameState.player_archetype)
		var accent := spec["accent"] as Color
		if _is_mobile_ui:
			ShadowUITheme.apply_button(
				btn,
				Color("#ffffff") if active else accent.lerp(ShadowUITheme.PAL_TEXT_MAIN, 0.25),
				ShadowUITheme.PAL_BORDER_PRESSED if active else ShadowUITheme.PAL_BORDER_BRIGHT,
				ShadowUITheme.PAL_BORDER_PACK if active else ShadowUITheme.PAL_BORDER_MID,
				10, 6, active
			)
			btn.text = "[ %s: ON ]" % str(spec["name"]) if active else str(spec["name"])
		else:
			var st := StyleBoxFlat.new()
			st.bg_color = Color(0.11, 0.16, 0.24, 0.96) if active else Color(0.06, 0.09, 0.14, 0.86)
			st.border_color = Color("#ffffff") if active else Color("#314359")
			st.set_border_width_all(3 if active else 2)
			st.set_corner_radius_all(0)
			btn.add_theme_stylebox_override("normal", st)
			btn.text = "[ %s: ON ]" % str(spec["name"]) if active else str(spec["name"])
			btn.add_theme_color_override("font_color", Color("#ffffff") if active else accent.darkened(0.15))


func _make_pixel_panel(border_col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	if _is_mobile_ui:
		ShadowUITheme.apply_panel(p, 1, 24, false, ShadowUITheme.PAL_BORDER_PACK)
	else:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.043, 0.063, 0.094, 0.88)
		s.border_color = border_col
		s.set_border_width_all(2)
		s.set_corner_radius_all(0)
		s.set_content_margin_all(22)
		p.add_theme_stylebox_override("panel", s)
	return p


func _make_menu_button(label_text: String, accent: Color) -> Button:
	var btn := Button.new()
	btn.text = "[ %s ]" % label_text
	btn.custom_minimum_size = Vector2(280, 48) if _is_mobile_ui else Vector2(240, 40)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 16 if _is_mobile_ui else 15)
	if _is_mobile_ui:
		ShadowUITheme.apply_button(
			btn,
			accent,
			ShadowUITheme.PAL_BORDER_BRIGHT,
			ShadowUITheme.PAL_BORDER_MID,
			14, 8, false
		)
	else:
		btn.add_theme_color_override("font_color", accent)

		var n_style := StyleBoxFlat.new()
		n_style.bg_color = Color(0.07, 0.10, 0.15, 0.92)
		n_style.border_color = Color("#314359")
		n_style.set_border_width_all(2)
		n_style.set_corner_radius_all(0)
		btn.add_theme_stylebox_override("normal", n_style)

		var h_style := n_style.duplicate() as StyleBoxFlat
		h_style.bg_color = Color(0.11, 0.16, 0.23, 0.96)
		h_style.border_color = accent
		btn.add_theme_stylebox_override("hover", h_style)
		btn.add_theme_stylebox_override("pressed", h_style)
	return btn
