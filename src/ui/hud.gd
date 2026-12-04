class_name GameHUD
extends CanvasLayer

## Ultra-minimal cinematic HUD:
## - Responsive 4% top/bottom letterbox framing bars (hidden in menus/modals)
## - Compact bottom-left diegetic HP/RAM/Sidearm & resource cluster
## - Sleek top-right one-line objective toast fading to 0.45 alpha after 5s
## - F3 debug telemetry (hidden by default)
## - Floating pixel damage/loot numbers & combat slow-mo tutorial prompt

var _hud_root: Control
var _floating_layer: Control
var _letterbox_top: ColorRect
var _letterbox_bot: ColorRect

var _hp_bar: ProgressBar
var _hp_label: Label
var _ram_box: HBoxContainer
var _ram_segments: Array[ColorRect] = []
var _sidearm_pips: Array[ColorRect] = []
var _sidearm_label: Label

var _scrap_lbl: Label
var _chips_lbl: Label
var _cells_lbl: Label
var _stims_lbl: Label

var _objective_panel: PanelContainer
var _objective_label: Label
var _objective_fade_timer: float = 5.0
var _toast_label: Label
var _toast_timer: float = 0.0

var _district_banner_panel: PanelContainer
var _district_title_label: Label
var _district_sub_label: Label
var _district_banner_timer: float = 0.0

var _boss_panel: PanelContainer
var _boss_name_label: Label
var _boss_hp_bar: ProgressBar
var _boss_active: bool = false

var _debug_panel: PanelContainer
var _debug_label: Label
var _debug_visible: bool = false

var _prompt_panel: PanelContainer
var _prompt_label: Label
var _callout_label: Label
var _callout_timer: float = 0.0
var _tutorial_panel: PanelContainer
var _tutorial_label: Label
var _onboarding_panel: PanelContainer

var _player_ref: Player3D
var _floating_items: Array[Dictionary] = []
var _speech_bubbles: Dictionary = {}


func _ready() -> void:
	layer = 10
	PixelArtFactory.ensure_initialized()
	_build_ui()
	_connect_signals()
	_refresh_all()
	_sync_visibility()


func _connect_signals() -> void:
	if not GameState.stats_changed.is_connected(_refresh_stats):
		GameState.stats_changed.connect(_refresh_stats)
	if not GameState.inventory_changed.is_connected(_refresh_inventory):
		GameState.inventory_changed.connect(_refresh_inventory)
	if not GameState.quest_updated.is_connected(_on_quest_updated):
		GameState.quest_updated.connect(_on_quest_updated)
	if not GameState.notification_pushed.is_connected(_on_notification_pushed):
		GameState.notification_pushed.connect(_on_notification_pushed)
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


func bind_player(player: Player3D) -> void:
	_player_ref = player
	if player == null:
		return
	if not player.nearby_prompts_changed.is_connected(_on_prompts_changed):
		player.nearby_prompts_changed.connect(_on_prompts_changed)
	if player.combat != null and not player.combat.combat_callout.is_connected(_on_combat_callout):
		player.combat.combat_callout.connect(_on_combat_callout)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		toggle_debug_overlay()
		get_viewport().set_input_as_handled()


func toggle_debug_overlay() -> void:
	_debug_visible = not _debug_visible
	if _debug_panel != null:
		_debug_panel.visible = _debug_visible


func _on_modal_changed(_is_open: bool) -> void:
	_sync_visibility()


func _sync_visibility() -> void:
	if _hud_root != null:
		_hud_root.visible = not GameState.is_modal_open("main_menu")
	var show_bars := not GameState.is_ui_open()
	if _letterbox_top != null:
		_letterbox_top.visible = show_bars
	if _letterbox_bot != null:
		_letterbox_bot.visible = show_bars


func _process(delta: float) -> void:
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
		var in_plaza := (_player_ref != null and _player_ref.global_position.x >= 122.0)
		_boss_panel.visible = _boss_active and in_plaza and not GameState.is_ui_open()

	if _onboarding_panel != null:
		_onboarding_panel.visible = (
			not GameState.onboarding_street_reached
			and not GameState.is_ui_open()
			and GameState.active_tutorial_kind.is_empty()
		)

	if _debug_visible and _debug_label != null:
		var pos_str := "0.0, 0.0, 0.0"
		if _player_ref != null:
			pos_str = "%.1f, %.1f, %.1f" % [_player_ref.global_position.x, _player_ref.global_position.y, _player_ref.global_position.z]
		_debug_label.text = "FPS: %d  |  POS: %s  |  DIST: %s  |  TS: %.2f" % [
			Engine.get_frames_per_second(), pos_str, GameState.current_district_id.to_upper(), Engine.time_scale
		]

	_update_floating_texts(delta)
	_update_citizen_speech_bubbles()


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

	# --- TOP ROW: Optional F3 Debug (Left) | Sleek 1-Line Objective Toast (Right) ---
	var top_hbox := HBoxContainer.new()
	top_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.add_child(top_hbox)

	_debug_panel = _create_pixel_card(Color("#32455c"))
	_debug_panel.visible = false
	top_hbox.add_child(_debug_panel)
	_debug_label = Label.new()
	_debug_label.add_theme_font_size_override("font_size", 11)
	_debug_label.add_theme_color_override("font_color", Color("#7d94ad"))
	_debug_panel.add_child(_debug_label)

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

	var cam_tag := Label.new()
	cam_tag.text = "[V] CAM"
	cam_tag.add_theme_font_size_override("font_size", 11)
	cam_tag.add_theme_color_override("font_color", Color("#e8a848"))
	obj_hbox.add_child(cam_tag)

	var pda_tag := Label.new()
	pda_tag.text = "[TAB] PDA"
	pda_tag.add_theme_font_size_override("font_size", 11)
	pda_tag.add_theme_color_override("font_color", Color("#4ecdc4"))
	obj_hbox.add_child(pda_tag)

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

	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.custom_minimum_size = Vector2(336, 10)
	_boss_hp_bar.show_percentage = false
	_boss_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b_bg := StyleBoxFlat.new()
	b_bg.bg_color = Color(0.08, 0.04, 0.05, 0.92)
	b_bg.set_corner_radius_all(0)
	var b_fg := StyleBoxFlat.new()
	b_fg.bg_color = Color("#ff3b4e")
	b_fg.set_corner_radius_all(0)
	_boss_hp_bar.add_theme_stylebox_override("background", b_bg)
	_boss_hp_bar.add_theme_stylebox_override("fill", b_fg)
	boss_vbox.add_child(_boss_hp_bar)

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

	# Compact Bottom-Left Diegetic Vitals + Resources Cluster
	var vitals_panel := _create_pixel_card(Color("#2b3e52"), 0.84)
	bot_hbox.add_child(vitals_panel)

	var vitals_vbox := VBoxContainer.new()
	vitals_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals_vbox.add_theme_constant_override("separation", 4)
	vitals_panel.add_child(vitals_vbox)

	var hp_row := HBoxContainer.new()
	hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_theme_constant_override("separation", 6)
	vitals_vbox.add_child(hp_row)
	hp_row.add_child(_make_icon("hp"))

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(124, 10)
	_hp_bar.show_percentage = false
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_hp := StyleBoxFlat.new()
	bg_hp.bg_color = Color(0.08, 0.05, 0.07, 0.92)
	bg_hp.set_corner_radius_all(0)
	var fg_hp := StyleBoxFlat.new()
	fg_hp.bg_color = Color("#e04a5d")
	fg_hp.set_corner_radius_all(0)
	_hp_bar.add_theme_stylebox_override("background", bg_hp)
	_hp_bar.add_theme_stylebox_override("fill", fg_hp)
	hp_row.add_child(_hp_bar)

	_hp_label = Label.new()
	_hp_label.text = "100/100"
	_hp_label.add_theme_font_size_override("font_size", 11)
	_hp_label.add_theme_color_override("font_color", Color("#dbe6f2"))
	hp_row.add_child(_hp_label)

	var ram_side_row := HBoxContainer.new()
	ram_side_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ram_side_row.add_theme_constant_override("separation", 10)
	vitals_vbox.add_child(ram_side_row)

	var ram_row := HBoxContainer.new()
	ram_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ram_row.add_theme_constant_override("separation", 4)
	ram_side_row.add_child(ram_row)
	ram_row.add_child(_make_icon("ram"))
	_ram_box = HBoxContainer.new()
	_ram_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ram_box.add_theme_constant_override("separation", 3)
	ram_row.add_child(_ram_box)

	var side_row := HBoxContainer.new()
	side_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_row.add_theme_constant_override("separation", 4)
	ram_side_row.add_child(side_row)
	side_row.add_child(_make_icon("gun"))
	var pip_box := HBoxContainer.new()
	pip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip_box.add_theme_constant_override("separation", 2)
	side_row.add_child(pip_box)
	for i in range(5):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(12, 7)
		pip.color = Color("#242c38")
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip_box.add_child(pip)
		_sidearm_pips.append(pip)
	_sidearm_label = Label.new()
	_sidearm_label.text = "0%"
	_sidearm_label.add_theme_font_size_override("font_size", 10)
	_sidearm_label.add_theme_color_override("font_color", Color("#9ab0c7"))
	side_row.add_child(_sidearm_label)

	var res_row := HBoxContainer.new()
	res_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_row.add_theme_constant_override("separation", 8)
	vitals_vbox.add_child(res_row)
	_scrap_lbl = _add_res_counter(res_row, "scrap", "10", Color("#e8a848"))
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
	_boss_active = active
	if _boss_name_label != null and not boss_name.is_empty():
		_boss_name_label.text = boss_name
	if _boss_hp_bar != null:
		_boss_hp_bar.max_value = maxf(1.0, max_hp_val)
		_boss_hp_bar.value = clampf(hp_val, 0.0, max_hp_val)


func _update_citizen_speech_bubbles() -> void:
	if _floating_layer == null or _player_ref == null or DisplayServer.get_name() == "headless":
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or GameState.is_ui_open():
		for b in _speech_bubbles.values():
			if is_instance_valid(b):
				(b as Control).visible = false
		return

	var seen_ids := {}
	for node in get_tree().get_nodes_in_group("ambient_citizens"):
		var npc := node as NPCContact
		if npc == null or not is_instance_valid(npc):
			continue
		var txt := npc.get_ambient_bubble_text()
		if txt.is_empty():
			continue
		var key := npc.get_instance_id()
		seen_ids[key] = true

		var dist := Vector2(npc.global_position.x - _player_ref.global_position.x, npc.global_position.y - _player_ref.global_position.y).length()
		var bubble := _speech_bubbles.get(key, null) as PanelContainer
		if dist <= 6.5:
			if bubble == null or not is_instance_valid(bubble):
				bubble = _create_pixel_card(Color("#4ecdc4"), 0.88)
				var lbl := Label.new()
				lbl.name = "BubbleLabel"
				lbl.text = txt
				lbl.add_theme_font_size_override("font_size", 11)
				lbl.add_theme_color_override("font_color", Color("#e2ecf5"))
				bubble.add_child(lbl)
				_floating_layer.add_child(bubble)
				_speech_bubbles[key] = bubble
			var wpos := npc.global_position + Vector3(0.0, 2.55, 0.0)
			if not cam.is_position_behind(wpos):
				var spos := cam.unproject_position(wpos)
				bubble.position = spos - Vector2(bubble.size.x * 0.5, bubble.size.y + 4.0)
				bubble.visible = true
			else:
				bubble.visible = false
		elif bubble != null and is_instance_valid(bubble):
			bubble.visible = false

	for k in _speech_bubbles.keys():
		if not seen_ids.has(k):
			var stale := _speech_bubbles[k] as Control
			if is_instance_valid(stale):
				stale.queue_free()
			_speech_bubbles.erase(k)


func _refresh_all() -> void:
	_refresh_stats()
	_refresh_inventory()
	if _objective_label != null:
		_objective_label.text = GameState.get_objective_text()
		_objective_fade_timer = 5.0


func _refresh_stats() -> void:
	if _hp_bar != null:
		_hp_bar.max_value = GameState.max_hp
		_hp_bar.value = GameState.hp
	if _hp_label != null:
		_hp_label.text = "%d/%d" % [int(round(GameState.hp)), int(round(GameState.max_hp))]

	if _ram_box != null:
		if _ram_segments.size() != GameState.max_ram:
			for c in _ram_box.get_children():
				_ram_box.remove_child(c)
				c.queue_free()
			_ram_segments.clear()
			for _i in range(GameState.max_ram):
				var seg := ColorRect.new()
				seg.custom_minimum_size = Vector2(18, 7)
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
	if _chips_lbl != null:
		_chips_lbl.text = str(GameState.data_chips)
	if _cells_lbl != null:
		_cells_lbl.text = str(GameState.power_cells)
	if _stims_lbl != null:
		_stims_lbl.text = str(GameState.med_stims)


func _on_quest_updated(_stage: int, objective_text: String) -> void:
	if _objective_label != null:
		_objective_label.text = objective_text
		_objective_fade_timer = 5.0


func _on_notification_pushed(text: String) -> void:
	if _toast_label != null:
		_toast_label.text = text
		_toast_label.visible = true
		_toast_timer = 3.2
	_objective_fade_timer = maxf(_objective_fade_timer, 3.2)


func _on_prompts_changed(inter_prompt: String, hack_prompt: String) -> void:
	if _prompt_panel == null or _prompt_label == null:
		return
	var parts: Array[String] = []
	if not inter_prompt.is_empty():
		parts.append(inter_prompt)
	if not hack_prompt.is_empty():
		parts.append(hack_prompt)
	if parts.is_empty():
		_prompt_panel.visible = false
	else:
		_prompt_label.text = "   //   ".join(parts)
		_prompt_panel.visible = true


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
		_tutorial_label.text = "YELLOW ATTACK — PRESS [RMB / K] TO PARRY!"
		_tutorial_label.add_theme_color_override("font_color", Color("#ffe24a"))
	elif kind == "dodge":
		_tutorial_label.text = "UNBLOCKABLE RED ATTACK — PRESS [SHIFT / L] TO DODGE!"
		_tutorial_label.add_theme_color_override("font_color", Color("#ff4d5e"))
	_tutorial_panel.visible = true
