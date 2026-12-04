class_name SafehouseUI
extends CanvasLayer

## Rooftop Safehouse construction & workbench crafting modal.
## Allows building the 4 rooftop stations and crafting Weapon Mk.II / Med-Stims.

var _res_label: Label
var _stations_vbox: VBoxContainer
var _craft_vbox: VBoxContainer
var _focused_station_id: String = ""


func _ready() -> void:
	layer = 22
	visible = false
	_build_ui()
	GameState.inventory_changed.connect(_refresh)
	GameState.station_built.connect(func(_id: String) -> void: _refresh())
	GameState.upgrade_unlocked.connect(func(_id: String) -> void: _refresh())


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close_hub()
		get_viewport().set_input_as_handled()


func open_hub(focused_station: String = "") -> void:
	_focused_station_id = focused_station
	_refresh()
	visible = true
	GameState.set_modal_open("safehouse", true)


func close_hub() -> void:
	visible = false
	GameState.set_modal_open("safehouse", false)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.05, 0.65)
	root.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 480)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.043, 0.063, 0.094, 0.94)
	style.border_color = Color("#e8a848")
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var header_hbox := HBoxContainer.new()
	vbox.add_child(header_hbox)

	var title := Label.new()
	title.text = "ROOFTOP SAFEHOUSE // CONSTRUCTION & CRAFTING HUB"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color("#ffae52"))
	header_hbox.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "CLOSE [ESC]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(close_hub)
	header_hbox.add_child(close_btn)

	_res_label = Label.new()
	_res_label.add_theme_font_size_override("font_size", 13)
	_res_label.add_theme_color_override("font_color", Color("#35e4d4"))
	vbox.add_child(_res_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 10)
	scroll.add_child(inner)

	var st_title := Label.new()
	st_title.text = "SAFEHOUSE STATIONS"
	st_title.add_theme_font_size_override("font_size", 13)
	st_title.add_theme_color_override("font_color", Color("#8ab0d1"))
	inner.add_child(st_title)

	_stations_vbox = VBoxContainer.new()
	_stations_vbox.add_theme_constant_override("separation", 8)
	inner.add_child(_stations_vbox)

	var cr_title := Label.new()
	cr_title.text = "WORKBENCH FABRICATION"
	cr_title.add_theme_font_size_override("font_size", 13)
	cr_title.add_theme_color_override("font_color", Color("#8ab0d1"))
	inner.add_child(cr_title)

	_craft_vbox = VBoxContainer.new()
	_craft_vbox.add_theme_constant_override("separation", 8)
	inner.add_child(_craft_vbox)


func _refresh() -> void:
	if _res_label == null:
		return
	_res_label.text = "RESOURCES:   SCRAP: %d   |   DATA CHIPS: %d   |   POWER CELLS: %d   |   MED-STIMS: %d" % [
		GameState.scrap, GameState.data_chips, GameState.power_cells, GameState.med_stims
	]

	for c in _stations_vbox.get_children():
		_stations_vbox.remove_child(c)
		c.queue_free()
	for c in _craft_vbox.get_children():
		_craft_vbox.remove_child(c)
		c.queue_free()

	for sid in ["power_generator", "workbench", "ripperdoc_rig", "defense_turret"]:
		var spec: Dictionary = GameState.STATION_SPECS[sid]
		var is_built: bool = GameState.stations.get(sid, false)
		var can_build: bool = GameState.can_build_station(sid)

		var row := _make_row_panel(sid == _focused_station_id)
		_stations_vbox.add_child(row)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		row.add_child(hbox)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(info)

		var name_lbl := Label.new()
		name_lbl.text = str(spec["name"])
		name_lbl.add_theme_font_size_override("font_size", 14)
		name_lbl.add_theme_color_override("font_color", Color("#ffae52") if is_built else Color("#e4eef7"))
		info.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(spec["desc"])
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 12)
		desc_lbl.add_theme_color_override("font_color", Color("#9ab0c7"))
		info.add_child(desc_lbl)

		var cost_lbl := Label.new()
		cost_lbl.text = "Cost: %d Scrap%s%s" % [
			int(spec["scrap"]),
			(", %d Chips" % int(spec["data_chips"])) if int(spec["data_chips"]) > 0 else "",
			(", %d Power Cell" % int(spec["power_cells"])) if int(spec["power_cells"]) > 0 else ""
		]
		cost_lbl.add_theme_font_size_override("font_size", 11)
		cost_lbl.add_theme_color_override("font_color", Color("#6dd8ce"))
		info.add_child(cost_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(120, 38)
		btn.focus_mode = Control.FOCUS_NONE
		if is_built:
			btn.text = "ONLINE"
			btn.disabled = true
		else:
			btn.text = "BUILD"
			btn.disabled = not can_build
			btn.pressed.connect(func() -> void: GameState.build_station(sid))
		hbox.add_child(btn)

	# Workbench crafting items
	var wb_built: bool = GameState.stations.get("workbench", false)
	_add_craft_row(
		"Mono-Blade & Sidearm Mk.II",
		"+10 Melee Combo DMG, +15 Charged Sidearm DMG. Requires Tactical Workbench.",
		"Cost: 12 Scrap, 1 Data Chip",
		"OWNED" if GameState.weapon_mk2_unlocked else ("CRAFT" if wb_built else "NEED BENCH"),
		GameState.can_craft_weapon_mk2(),
		func() -> void: GameState.craft_weapon_mk2()
	)
	_add_craft_row(
		"Field Med-Stim",
		"Restores +45 HP immediately when used. Requires Tactical Workbench.",
		"Cost: 6 Scrap",
		"CRAFT (+1)" if wb_built else "NEED BENCH",
		GameState.can_craft_med_stim(),
		func() -> void: GameState.craft_med_stim()
	)
	_add_craft_row(
		"Use Med-Stim",
		"Inject stored Med-Stim to heal +45 HP (%d/%d)." % [int(GameState.hp), int(GameState.max_hp)],
		"Available: %d" % GameState.med_stims,
		"INJECT (+45 HP)",
		GameState.med_stims > 0 and GameState.hp < GameState.max_hp,
		func() -> void: GameState.use_med_stim()
	)


func _add_craft_row(title: String, desc: String, cost: String, btn_text: String, enabled: bool, cb: Callable) -> void:
	var row := _make_row_panel(false)
	_craft_vbox.add_child(row)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	row.add_child(hbox)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(info)

	var n := Label.new()
	n.text = title
	n.add_theme_font_size_override("font_size", 14)
	info.add_child(n)

	var d := Label.new()
	d.text = desc
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 12)
	d.add_theme_color_override("font_color", Color("#9ab0c7"))
	info.add_child(d)

	var c := Label.new()
	c.text = cost
	c.add_theme_font_size_override("font_size", 11)
	c.add_theme_color_override("font_color", Color("#6dd8ce"))
	info.add_child(c)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(130, 36)
	btn.focus_mode = Control.FOCUS_NONE
	btn.text = btn_text
	btn.disabled = not enabled
	btn.pressed.connect(cb)
	hbox.add_child(btn)


func _make_row_panel(highlighted: bool) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.08, 0.12, 0.17, 0.9) if highlighted else Color(0.06, 0.085, 0.12, 0.85)
	s.border_color = Color("#4ecdc4") if highlighted else Color("#28394d")
	s.set_border_width_all(2)
	s.set_corner_radius_all(0)
	s.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", s)
	return p
