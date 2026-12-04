class_name GameHUD
extends CanvasLayer

## Pixel-Art Terraria-clarity cyberpunk HUD with 16x16 pixel icons, HP/RAM/Sidearm bars,
## floating world-space damage & loot numbers, onboarding hint, and combat slow-mo prompt.

var _hud_root: Control
var _floating_layer: Control
var _hp_bar: ProgressBar
var _hp_label: Label
var _ram_box: HBoxContainer
var _ram_segments: Array[ColorRect] = []
var _sidearm_pips: Array[ColorRect] = []
var _sidearm_label: Label
var _objective_label: Label
var _toast_label: Label
var _toast_timer: float = 0.0
var _onboarding_panel: PanelContainer

var _scrap_lbl: Label
var _chips_lbl: Label
var _cells_lbl: Label
var _stims_lbl: Label

var _prompt_panel: PanelContainer
var _prompt_label: Label
var _callout_label: Label
var _callout_timer: float = 0.0
var _tutorial_panel: PanelContainer
var _tutorial_label: Label

var _floating_items: Array[Dictionary] = []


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


func bind_player(player: Player3D) -> void:
	if player == null:
		return
	if not player.nearby_prompts_changed.is_connected(_on_prompts_changed):
		player.nearby_prompts_changed.connect(_on_prompts_changed)
	if player.combat != null and not player.combat.combat_callout.is_connected(_on_combat_callout):
		player.combat.combat_callout.connect(_on_combat_callout)


func _on_modal_changed(_is_open: bool) -> void:
	_sync_visibility()


func _sync_visibility() -> void:
	if _hud_root != null:
		_hud_root.visible = not GameState.is_modal_open("main_menu")


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0 and _toast_label != null:
			_toast_label.visible = false

	if _callout_timer > 0.0:
		_callout_timer = maxf(0.0, _callout_timer - delta)
		if _callout_timer <= 0.0 and _callout_label != null:
			_callout_label.visible = false

	if _onboarding_panel != null:
		_onboarding_panel.visible = (
			not GameState.onboarding_street_reached
			and not GameState.is_ui_open()
			and GameState.active_tutorial_kind.is_empty()
		)

	_update_floating_texts(delta)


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

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_hud_root.add_child(margin)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(outer_vbox)

	# --- TOP BAR ---
	var top_hbox := HBoxContainer.new()
	top_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hbox.add_theme_constant_override("separation", 12)
	outer_vbox.add_child(top_hbox)

	# Top-Left: HP, RAM, Sidearm Pips with 16x16 pixel icons
	var vitals_panel := _create_pixel_card(Color("#32455c"))
	top_hbox.add_child(vitals_panel)

	var vitals_vbox := VBoxContainer.new()
	vitals_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals_vbox.add_theme_constant_override("separation", 5)
	vitals_panel.add_child(vitals_vbox)

	var hp_row := HBoxContainer.new()
	hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_theme_constant_override("separation", 6)
	vitals_vbox.add_child(hp_row)
	hp_row.add_child(_make_icon("hp"))

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(146, 12)
	_hp_bar.show_percentage = false
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_hp := StyleBoxFlat.new()
	bg_hp.bg_color = Color(0.10, 0.06, 0.08, 0.92)
	bg_hp.set_corner_radius_all(0)
	var fg_hp := StyleBoxFlat.new()
	fg_hp.bg_color = Color("#e04a5d")
	fg_hp.set_corner_radius_all(0)
	_hp_bar.add_theme_stylebox_override("background", bg_hp)
	_hp_bar.add_theme_stylebox_override("fill", fg_hp)
	hp_row.add_child(_hp_bar)

	_hp_label = Label.new()
	_hp_label.text = "100/100"
	_hp_label.add_theme_font_size_override("font_size", 12)
	_hp_label.add_theme_color_override("font_color", Color("#e5eef7"))
	hp_row.add_child(_hp_label)

	var ram_row := HBoxContainer.new()
	ram_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ram_row.add_theme_constant_override("separation", 6)
	vitals_vbox.add_child(ram_row)
	ram_row.add_child(_make_icon("ram"))

	_ram_box = HBoxContainer.new()
	_ram_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ram_box.add_theme_constant_override("separation", 4)
	ram_row.add_child(_ram_box)

	var side_row := HBoxContainer.new()
	side_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_row.add_theme_constant_override("separation", 6)
	vitals_vbox.add_child(side_row)
	side_row.add_child(_make_icon("gun"))

	var pip_box := HBoxContainer.new()
	pip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip_box.add_theme_constant_override("separation", 3)
	side_row.add_child(pip_box)
	for i in range(5):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(20, 8)
		pip.color = Color("#242c38")
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip_box.add_child(pip)
		_sidearm_pips.append(pip)

	_sidearm_label = Label.new()
	_sidearm_label.text = "0%"
	_sidearm_label.add_theme_font_size_override("font_size", 11)
	_sidearm_label.add_theme_color_override("font_color", Color("#9ab0c7"))
	side_row.add_child(_sidearm_label)

	# Top-Center: Objective Banner & Toast
	var center_vbox := VBoxContainer.new()
	center_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_vbox.add_theme_constant_override("separation", 6)
	top_hbox.add_child(center_vbox)

	var obj_panel := _create_pixel_card(Color("#4ecdc4"))
	center_vbox.add_child(obj_panel)

	_objective_label = Label.new()
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.add_theme_font_size_override("font_size", 13)
	_objective_label.add_theme_color_override("font_color", Color("#eaf4ff"))
	obj_panel.add_child(_objective_label)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.visible = false
	_toast_label.add_theme_font_size_override("font_size", 13)
	_toast_label.add_theme_color_override("font_color", Color("#e8a848"))
	center_vbox.add_child(_toast_label)

	# Top-Right: Resource Icons & Counts + PDA hint
	var inv_panel := _create_pixel_card(Color("#32455c"))
	top_hbox.add_child(inv_panel)

	var inv_vbox := VBoxContainer.new()
	inv_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inv_vbox.add_theme_constant_override("separation", 4)
	inv_panel.add_child(inv_vbox)

	var res_row := HBoxContainer.new()
	res_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_row.add_theme_constant_override("separation", 10)
	inv_vbox.add_child(res_row)

	_scrap_lbl = _add_res_counter(res_row, "scrap", "10", Color("#e8a848"))
	_chips_lbl = _add_res_counter(res_row, "data_chips", "0", Color("#4ecdc4"))
	_cells_lbl = _add_res_counter(res_row, "power_cells", "0", Color("#d4fffb"))
	_stims_lbl = _add_res_counter(res_row, "med_stims", "1", Color("#e04a5d"))

	var pda_hint := Label.new()
	pda_hint.text = "[TAB] WINGMAN PDA"
	pda_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pda_hint.add_theme_font_size_override("font_size", 11)
	pda_hint.add_theme_color_override("font_color", Color("#4ecdc4"))
	inv_vbox.add_child(pda_hint)

	# --- CENTER SPACER ---
	var mid_spacer := Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.add_child(mid_spacer)

	# --- BOTTOM CALLOUTS, SLOW-MO TUTORIAL, & CONTEXTUAL PROMPTS ---
	var prompt_center := CenterContainer.new()
	prompt_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.add_child(prompt_center)

	var prompt_vbox := VBoxContainer.new()
	prompt_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_vbox.add_theme_constant_override("separation", 6)
	prompt_center.add_child(prompt_vbox)

	_callout_label = Label.new()
	_callout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_label.visible = false
	_callout_label.add_theme_font_size_override("font_size", 15)
	prompt_vbox.add_child(_callout_label)

	_tutorial_panel = _create_pixel_card(Color("#ffe24a"))
	_tutorial_panel.visible = false
	prompt_vbox.add_child(_tutorial_panel)

	_tutorial_label = Label.new()
	_tutorial_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tutorial_label.add_theme_font_size_override("font_size", 15)
	_tutorial_label.add_theme_color_override("font_color", Color("#ffe24a"))
	_tutorial_panel.add_child(_tutorial_label)

	_prompt_panel = _create_pixel_card(Color("#4ecdc4"))
	_prompt_panel.visible = false
	prompt_vbox.add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 13)
	_prompt_label.add_theme_color_override("font_color", Color("#7af5e8"))
	_prompt_panel.add_child(_prompt_label)

	_onboarding_panel = _create_pixel_card(Color("#e8a848"))
	prompt_vbox.add_child(_onboarding_panel)

	var onb_lbl := Label.new()
	onb_lbl.text = "[A/D] MOVE   •   [W/S] DEPTH / STAIRS   •   [SPACE] JUMP"
	onb_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	onb_lbl.add_theme_font_size_override("font_size", 12)
	onb_lbl.add_theme_color_override("font_color", Color("#e8a848"))
	_onboarding_panel.add_child(onb_lbl)


func _make_icon(icon_key: String) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = PixelArtFactory.get_ui_icon(icon_key)
	tr.custom_minimum_size = Vector2(18, 18)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _add_res_counter(parent: HBoxContainer, icon_key: String, init_text: String, col: Color) -> Label:
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	parent.add_child(box)
	box.add_child(_make_icon(icon_key))

	var lbl := Label.new()
	lbl.text = init_text
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", col)
	box.add_child(lbl)
	return lbl


func _create_pixel_card(border_col: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.043, 0.063, 0.094, 0.88)
	style.border_color = border_col
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _refresh_all() -> void:
	_refresh_stats()
	_refresh_inventory()
	if _objective_label != null:
		_objective_label.text = GameState.get_objective_text()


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
				seg.custom_minimum_size = Vector2(26, 9)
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
			_sidearm_label.text = "READY [F]"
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


func _on_notification_pushed(text: String) -> void:
	if _toast_label != null:
		_toast_label.text = text
		_toast_label.visible = true
		_toast_timer = 3.0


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
