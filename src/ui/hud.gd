class_name GameHUD
extends CanvasLayer

## Minimal diegetic-style cyberpunk HUD showing HP bar, RAM segments, Sidearm charge pips,
## active objective banner, resources, combat callouts, and contextual [E]/[Q] prompts.

var _hp_bar: ProgressBar
var _hp_label: Label
var _ram_box: HBoxContainer
var _ram_segments: Array[ColorRect] = []
var _sidearm_pips: Array[ColorRect] = []
var _sidearm_label: Label
var _objective_label: Label
var _toast_label: Label
var _toast_timer: float = 0.0
var _inventory_label: Label
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _callout_label: Label
var _callout_timer: float = 0.0


func _ready() -> void:
	layer = 10
	_build_ui()
	_connect_signals()
	_refresh_all()


func _connect_signals() -> void:
	if not GameState.stats_changed.is_connected(_refresh_stats):
		GameState.stats_changed.connect(_refresh_stats)
	if not GameState.inventory_changed.is_connected(_refresh_inventory):
		GameState.inventory_changed.connect(_refresh_inventory)
	if not GameState.quest_updated.is_connected(_on_quest_updated):
		GameState.quest_updated.connect(_on_quest_updated)
	if not GameState.notification_pushed.is_connected(_on_notification_pushed):
		GameState.notification_pushed.connect(_on_notification_pushed)


func bind_player(player: Player3D) -> void:
	if player == null:
		return
	if not player.nearby_prompts_changed.is_connected(_on_prompts_changed):
		player.nearby_prompts_changed.connect(_on_prompts_changed)
	if player.combat != null and not player.combat.combat_callout.is_connected(_on_combat_callout):
		player.combat.combat_callout.connect(_on_combat_callout)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0 and _toast_label != null:
			_toast_label.visible = false

	if _callout_timer > 0.0:
		_callout_timer = maxf(0.0, _callout_timer - delta)
		if _callout_timer <= 0.0 and _callout_label != null:
			_callout_label.visible = false


func _build_ui() -> void:
	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	root.add_child(margin)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(outer_vbox)

	# --- TOP BAR ---
	var top_hbox := HBoxContainer.new()
	top_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hbox.add_theme_constant_override("separation", 14)
	outer_vbox.add_child(top_hbox)

	# Top-Left: HP, RAM, Sidearm Pips
	var vitals_panel := _create_card()
	top_hbox.add_child(vitals_panel)

	var vitals_vbox := VBoxContainer.new()
	vitals_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals_vbox.add_theme_constant_override("separation", 6)
	vitals_panel.add_child(vitals_vbox)

	var hp_row := HBoxContainer.new()
	hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_theme_constant_override("separation", 8)
	vitals_vbox.add_child(hp_row)

	var hp_tag := Label.new()
	hp_tag.text = "HP"
	hp_tag.add_theme_font_size_override("font_size", 12)
	hp_tag.add_theme_color_override("font_color", Color("#e86675"))
	hp_row.add_child(hp_tag)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(150, 12)
	_hp_bar.show_percentage = false
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_hp := StyleBoxFlat.new()
	bg_hp.bg_color = Color(0.12, 0.08, 0.10, 0.9)
	bg_hp.set_corner_radius_all(2)
	var fg_hp := StyleBoxFlat.new()
	fg_hp.bg_color = Color("#e04a5d")
	fg_hp.set_corner_radius_all(2)
	_hp_bar.add_theme_stylebox_override("background", bg_hp)
	_hp_bar.add_theme_stylebox_override("fill", fg_hp)
	hp_row.add_child(_hp_bar)

	_hp_label = Label.new()
	_hp_label.text = "100/100"
	_hp_label.add_theme_font_size_override("font_size", 12)
	_hp_label.add_theme_color_override("font_color", Color("#dde6f0"))
	hp_row.add_child(_hp_label)

	var ram_row := HBoxContainer.new()
	ram_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ram_row.add_theme_constant_override("separation", 8)
	vitals_vbox.add_child(ram_row)

	var ram_tag := Label.new()
	ram_tag.text = "RAM"
	ram_tag.add_theme_font_size_override("font_size", 12)
	ram_tag.add_theme_color_override("font_color", Color("#35e4d4"))
	ram_row.add_child(ram_tag)

	_ram_box = HBoxContainer.new()
	_ram_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ram_box.add_theme_constant_override("separation", 4)
	ram_row.add_child(_ram_box)

	var side_row := HBoxContainer.new()
	side_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_row.add_theme_constant_override("separation", 6)
	vitals_vbox.add_child(side_row)

	var side_tag := Label.new()
	side_tag.text = "GUN"
	side_tag.add_theme_font_size_override("font_size", 12)
	side_tag.add_theme_color_override("font_color", Color("#ffae52"))
	side_row.add_child(side_tag)

	var pip_box := HBoxContainer.new()
	pip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip_box.add_theme_constant_override("separation", 4)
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

	# Top-Center: Objective Banner & Notification Toast
	var center_vbox := VBoxContainer.new()
	center_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_vbox.add_theme_constant_override("separation", 6)
	top_hbox.add_child(center_vbox)

	var obj_panel := _create_card()
	center_vbox.add_child(obj_panel)

	_objective_label = Label.new()
	_objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.add_theme_font_size_override("font_size", 13)
	_objective_label.add_theme_color_override("font_color", Color("#e5eef7"))
	obj_panel.add_child(_objective_label)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.visible = false
	_toast_label.add_theme_font_size_override("font_size", 13)
	_toast_label.add_theme_color_override("font_color", Color("#ffcf6b"))
	center_vbox.add_child(_toast_label)

	# Top-Right: Resource Inventory & PDA Hint
	var inv_panel := _create_card()
	top_hbox.add_child(inv_panel)

	var inv_vbox := VBoxContainer.new()
	inv_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inv_vbox.add_theme_constant_override("separation", 3)
	inv_panel.add_child(inv_vbox)

	_inventory_label = Label.new()
	_inventory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_inventory_label.add_theme_font_size_override("font_size", 12)
	_inventory_label.add_theme_color_override("font_color", Color("#c8d7e6"))
	inv_vbox.add_child(_inventory_label)

	var pda_hint := Label.new()
	pda_hint.text = "[TAB] WINGMAN PDA"
	pda_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pda_hint.add_theme_font_size_override("font_size", 11)
	pda_hint.add_theme_color_override("font_color", Color("#35e4d4"))
	inv_vbox.add_child(pda_hint)

	# --- CENTER SPACER ---
	var mid_spacer := Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.add_child(mid_spacer)

	# --- CALLOUT + CONTEXTUAL WORLD PROMPT ---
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

	_prompt_panel = _create_card()
	_prompt_panel.visible = false
	prompt_vbox.add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 13)
	_prompt_label.add_theme_color_override("font_color", Color("#7af5e8"))
	_prompt_panel.add_child(_prompt_label)

	# --- BOTTOM CONTROLS BAR ---
	var controls_lbl := Label.new()
	controls_lbl.text = "A/D: Move  |  W/S: Depth  |  Space: Jump  |  LMB/J: Attack  |  RMB/K: Parry (Yellow)  |  Shift/L: Dodge (Red)  |  F: Sidearm  |  E: Interact  |  Q: Hack"
	controls_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls_lbl.add_theme_font_size_override("font_size", 11)
	controls_lbl.add_theme_color_override("font_color", Color("#7c8ea3"))
	outer_vbox.add_child(controls_lbl)


func _create_card() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.065, 0.095, 0.85)
	style.border_color = Color(0.16, 0.23, 0.32, 0.92)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(9)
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
				seg.custom_minimum_size = Vector2(28, 9)
				seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_ram_box.add_child(seg)
				_ram_segments.append(seg)

		var full_ram := int(floor(GameState.ram))
		for i in range(_ram_segments.size()):
			if i < full_ram:
				_ram_segments[i].color = Color("#35e4d4")
			elif i == full_ram:
				_ram_segments[i].color = Color("#194b52")
			else:
				_ram_segments[i].color = Color("#1d242e")

	var filled_pips := int(floor(GameState.sidearm_energy / 20.0))
	for i in range(_sidearm_pips.size()):
		if GameState.sidearm_energy >= 100.0:
			_sidearm_pips[i].color = Color("#ffe066")
		elif i < filled_pips:
			_sidearm_pips[i].color = Color("#ffae52")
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
	if _inventory_label != null:
		_inventory_label.text = "SCRAP: %d   |   CHIPS: %d   |   CELLS: %d   |   STIMS: %d" % [
			GameState.scrap,
			GameState.data_chips,
			GameState.power_cells,
			GameState.med_stims
		]


func _on_quest_updated(_stage: int, objective_text: String) -> void:
	if _objective_label != null:
		_objective_label.text = objective_text


func _on_notification_pushed(text: String) -> void:
	if _toast_label != null:
		_toast_label.text = text
		_toast_label.visible = true
		_toast_timer = 3.2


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
	_callout_timer = 1.4
