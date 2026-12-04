class_name WingmanPDAUI
extends CanvasLayer

## "Wingman" handheld overlay toggled by Tab:
## 4 Tabs: OBJECTIVES, LORE LOGS, INVENTORY, UPGRADES.

enum PDATab {
	OBJECTIVES = 0,
	LORE_LOGS = 1,
	INVENTORY = 2,
	UPGRADES = 3
}

var _current_tab: int = PDATab.OBJECTIVES
var _tab_buttons: Array[Button] = []
var _content_vbox: VBoxContainer


func _ready() -> void:
	layer = 24
	visible = false
	_build_ui()
	GameState.inventory_changed.connect(_refresh)
	GameState.stats_changed.connect(_refresh)
	GameState.quest_updated.connect(func(_s: int, _t: String) -> void: _refresh())
	GameState.lore_unlocked.connect(func(_id: String) -> void: _refresh())
	GameState.station_built.connect(func(_id: String) -> void: _refresh())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_pda"):
		if visible:
			close_pda()
			get_viewport().set_input_as_handled()
		elif not GameState.is_ui_open():
			open_pda()
			get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		close_pda()
		get_viewport().set_input_as_handled()


func open_pda() -> void:
	_refresh()
	visible = true
	GameState.set_modal_open("pda", true)


func close_pda() -> void:
	visible = false
	GameState.set_modal_open("pda", false)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.05, 0.72)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 440)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.068, 0.10, 0.96)
	style.border_color = Color("#35e4d4")
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)

	var title := Label.new()
	title.text = "WINGMAN OS // PERSONAL DATA ASSISTANT"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color("#35e4d4"))
	top.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "CLOSE [TAB]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(close_pda)
	top.add_child(close_btn)

	var tabs_hbox := HBoxContainer.new()
	tabs_hbox.add_theme_constant_override("separation", 8)
	vbox.add_child(tabs_hbox)

	_tab_buttons.clear()
	var tab_names := ["OBJECTIVES", "LORE LOGS", "INVENTORY", "UPGRADES"]
	for i in range(tab_names.size()):
		var tbtn := Button.new()
		tbtn.text = tab_names[i]
		tbtn.focus_mode = Control.FOCUS_NONE
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.pressed.connect(_select_tab.bind(i))
		tabs_hbox.add_child(tbtn)
		_tab_buttons.append(tbtn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_content_vbox = VBoxContainer.new()
	_content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(_content_vbox)


func _select_tab(tab_idx: int) -> void:
	_current_tab = tab_idx
	_refresh()


func _refresh() -> void:
	if _content_vbox == null:
		return

	for i in range(_tab_buttons.size()):
		_tab_buttons[i].modulate = Color("#46e5ff") if i == _current_tab else Color("#9ab0c7")

	for c in _content_vbox.get_children():
		_content_vbox.remove_child(c)
		c.queue_free()

	match _current_tab:
		PDATab.OBJECTIVES:
			_add_section("ACTIVE CONTRACT: BLACKOUT PROTOCOL", GameState.get_objective_text(), Color("#ffae52"))
			var steps_text := ""
			steps_text += ("[%s] 1. Meet Fixer Kael under the Rainy Alley awning (X=6)\n" % ("X" if GameState.quest_stage >= 1 else " "))
			steps_text += ("[%s] 2. Cross Security Gate (Q hack or crate-climb bypass) & retrieve Power Cell in Transit Yard\n" % ("X" if GameState.quest_stage >= 2 else " "))
			steps_text += ("[%s] 3. Build the Power Generator on the Rooftop Safehouse\n" % ("X" if GameState.quest_stage >= 3 else " "))
			steps_text += ("[%s] 4. Report back to Kael & expand your Safehouse stations" % ("X" if GameState.quest_stage >= 4 else " "))
			_add_section("MISSION LOG", steps_text, Color("#d4e1ef"))

		PDATab.LORE_LOGS:
			if GameState.unlocked_lore.is_empty():
				_add_section("NO LORE COLLECTED", "Speak with Fixer Kael or scan glowing Lore Terminals in the Alley and Transit Yard.", Color("#9ab0c7"))
			else:
				for lid in GameState.unlocked_lore:
					var entry: Dictionary = GameState.LORE_DATABASE.get(lid, {})
					_add_section(str(entry.get("title", lid)), str(entry.get("body", "")), Color("#d4e1ef"))

		PDATab.INVENTORY:
			var inv_text := "Scrap Metal: %d\nData Chips: %d\nFusion Power Cells: %d\nField Med-Stims: %d\n\nCurrent Vitals: %d / %d HP   |   RAM: %.1f / %d" % [
				GameState.scrap, GameState.data_chips, GameState.power_cells, GameState.med_stims,
				int(GameState.hp), int(GameState.max_hp), GameState.ram, GameState.max_ram
			]
			_add_section("CARGO & VITALS", inv_text, Color("#e2edf7"))

			var stim_btn := Button.new()
			stim_btn.text = "INJECT MED-STIM (+45 HP)"
			stim_btn.focus_mode = Control.FOCUS_NONE
			stim_btn.disabled = GameState.med_stims <= 0 or GameState.hp >= GameState.max_hp
			stim_btn.pressed.connect(func() -> void: GameState.use_med_stim())
			_content_vbox.add_child(stim_btn)

		PDATab.UPGRADES:
			var upg := ""
			upg += "Mono-Blade & Sidearm Mk.II: %s\n" % ("ONLINE (+10 Melee / +15 Sidearm)" if GameState.weapon_mk2_unlocked else "LOCKED (Craft at Workbench)")
			upg += "Ripperdoc Neural Splice: %s\n\n" % ("ONLINE (+25 Max HP, +1 RAM)" if GameState.ripperdoc_upgrade_unlocked else "LOCKED (Build Ripperdoc Rig)")
			upg += "SAFEHOUSE HUB STATUS:\n"
			for sid in ["power_generator", "workbench", "ripperdoc_rig", "defense_turret"]:
				var spec: Dictionary = GameState.STATION_SPECS[sid]
				var built: bool = GameState.stations.get(sid, false)
				upg += " - %s: %s\n" % [str(spec["name"]), "ONLINE" if built else "NOT BUILT"]
			_add_section("CYBERWARE & SAFEHOUSE", upg, Color("#d4e1ef"))


func _add_section(heading: String, body: String, body_col: Color) -> void:
	var card := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.06, 0.09, 0.13, 0.88)
	s.border_color = Color("#243344")
	s.set_border_width_all(1)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", s)
	_content_vbox.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	var h := Label.new()
	h.text = heading
	h.add_theme_font_size_override("font_size", 14)
	h.add_theme_color_override("font_color", Color("#ffae52"))
	v.add_child(h)

	var b := Label.new()
	b.text = body
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", body_col)
	v.add_child(b)
