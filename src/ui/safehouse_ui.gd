class_name SafehouseUI
extends CanvasLayer

## Rooftop Safehouse Construction & Crafting Hub modal.
## Wires all 4 stations plus functional Workbench (+Sidearm DMG, +Melee Impact,
## +Max RAM, Weapon Mk.II, Med-Stims) and Ripperdoc Rig (+Max HP, +Stim Capacity, Clean Heal).

var _res_label: Label
var _stations_vbox: VBoxContainer
var _craft_vbox: VBoxContainer
var _focused_station_id: String = ""
var _panel: PanelContainer
var _is_mobile_ui: bool = false


func _ready() -> void:
	layer = 22
	visible = false
	_is_mobile_ui = _detect_mobile_platform()
	_build_ui()
	if _is_mobile_ui:
		_apply_mobile_safe_margins()
		var mrp := get_node_or_null("/root/MobileRuntimeProfile")
		if mrp != null and mrp.has_signal("safe_area_changed") and not mrp.is_connected("safe_area_changed", _on_safe_area_changed):
			mrp.connect("safe_area_changed", _on_safe_area_changed)
	GameState.inventory_changed.connect(_refresh)
	GameState.stats_changed.connect(_refresh)
	GameState.station_built.connect(func(_id: String) -> void: _refresh())
	GameState.upgrade_unlocked.connect(func(_id: String) -> void: _refresh())
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_signal("quests_changed"):
		qm.connect("quests_changed", _refresh)


func _detect_mobile_platform() -> bool:
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	return mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform"))


func _on_safe_area_changed(_margins: Dictionary) -> void:
	_apply_mobile_safe_margins()


func _apply_mobile_safe_margins() -> void:
	if not _is_mobile_ui or _panel == null:
		return
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	var m: Dictionary = mrp.call("get_safe_margins") if (mrp != null and mrp.has_method("get_safe_margins")) else {}
	_panel.anchor_left = 0.0
	_panel.anchor_top = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = maxf(float(m.get("left", 0.0)), 18.0) + 16.0
	_panel.offset_right = -(maxf(float(m.get("right", 0.0)), 18.0) + 16.0)
	_panel.offset_top = maxf(float(m.get("top", 0.0)), 10.0) + 12.0
	_panel.offset_bottom = -(maxf(float(m.get("bottom", 0.0)), 14.0) + 12.0)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close_hub()
		get_viewport().set_input_as_handled()


func open_hub(focused_station: String = "") -> void:
	_focused_station_id = focused_station
	_refresh()
	visible = true
	GameState.set_modal_open("safehouse", true)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "ui_chime", -6.5, 0.04)
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null:
		if str(tm.call("get_active_hint_id")) == "hint_safehouse_hub":
			tm.call("notify_action_performed", "safehouse_open")
		elif tm.has_method("has_seen_hint") and not bool(tm.call("has_seen_hint", "hint_safehouse_hub")):
			tm.call("trigger_hint", "hint_safehouse_hub", true)


func close_hub() -> void:
	visible = false
	GameState.set_modal_open("safehouse", false)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "ui_click", -7.5, 0.05)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.05, 0.65)
	root.add_child(backdrop)

	var panel := PanelContainer.new()
	_panel = panel
	panel.anchor_left = 0.14
	panel.anchor_top = 0.08
	panel.anchor_right = 0.86
	panel.anchor_bottom = 0.92
	if _is_mobile_ui:
		ShadowUITheme.apply_panel(panel, 1, 18, false, ShadowUITheme.PAL_BORDER_PACK)
	else:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.043, 0.063, 0.094, 0.95)
		style.border_color = Color("#e8a848")
		style.set_border_width_all(2)
		style.set_corner_radius_all(0)
		style.set_content_margin_all(18)
		panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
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
	close_btn.name = "SafehouseCloseButton"
	close_btn.text = "[X] CLOSE" if _is_mobile_ui else "CLOSE [ESC]"
	close_btn.focus_mode = Control.FOCUS_NONE
	if _is_mobile_ui:
		close_btn.custom_minimum_size = Vector2(124, 48)
		close_btn.add_theme_font_size_override("font_size", 14)
		ShadowUITheme.apply_button(close_btn, Color("#ffd86b"), ShadowUITheme.PAL_BORDER_BRIGHT, ShadowUITheme.PAL_BORDER_PACK, 12, 6)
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
	cr_title.text = "WORKBENCH & RIPPERDOC UPGRADES"
	cr_title.add_theme_font_size_override("font_size", 13)
	cr_title.add_theme_color_override("font_color", Color("#8ab0d1"))
	inner.add_child(cr_title)

	_craft_vbox = VBoxContainer.new()
	_craft_vbox.add_theme_constant_override("separation", 8)
	inner.add_child(_craft_vbox)


func _refresh() -> void:
	if _res_label == null:
		return
	_res_label.text = "SCRAP: %d   |   CREDITS: %d   |   CHIPS: %d   |   CELLS: %d   |   STIMS: %d/%d" % [
		GameState.scrap, GameState.credits, GameState.data_chips, GameState.power_cells,
		GameState.med_stims, GameState.max_med_stims
	]

	for c in _stations_vbox.get_children():
		_stations_vbox.remove_child(c)
		c.queue_free()
	for c in _craft_vbox.get_children():
		_craft_vbox.remove_child(c)
		c.queue_free()

	var qm := get_node_or_null("/root/QuestManager")
	var gen_schematics := true
	if qm != null and qm.has_method("are_generator_schematics_unlocked"):
		gen_schematics = bool(qm.call("are_generator_schematics_unlocked"))
	var has_ripper_disc := qm != null and bool(qm.get("ripperdoc_discount_unlocked"))

	for sid in ["power_generator", "workbench", "ripperdoc_rig", "defense_turret"]:
		var spec: Dictionary = GameState.STATION_SPECS[sid]
		var cost: Dictionary = GameState.get_station_cost(sid)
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
		var title_suffix := ""
		if sid == "ripperdoc_rig" and has_ripper_disc and not is_built:
			title_suffix = " [SORA 50% DISCOUNT]"
		name_lbl.text = str(spec["name"]) + title_suffix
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
			int(cost["scrap"]),
			(", %d Chips" % int(cost["data_chips"])) if int(cost["data_chips"]) > 0 else "",
			(", %d Power Cell" % int(cost["power_cells"])) if int(cost["power_cells"]) > 0 else ""
		]
		cost_lbl.add_theme_font_size_override("font_size", 11)
		cost_lbl.add_theme_color_override("font_color", Color("#6dd8ce"))
		info.add_child(cost_lbl)

		if sid == "power_generator" and not is_built and not gen_schematics:
			var hint_lbl := Label.new()
			hint_lbl.text = "Complete 'Back-Alley Diagnostics' (Dr. Mara) to unlock schematics."
			hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint_lbl.add_theme_font_size_override("font_size", 11)
			hint_lbl.add_theme_color_override("font_color", Color("#ffae52"))
			info.add_child(hint_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(164, 48) if _is_mobile_ui else Vector2(150, 38)
		btn.focus_mode = Control.FOCUS_NONE
		if _is_mobile_ui:
			ShadowUITheme.apply_button(btn, Color("#b8ecee") if can_build else ShadowUITheme.PAL_TEXT_MUTED, ShadowUITheme.PAL_BORDER_BRIGHT, ShadowUITheme.PAL_BORDER_PACK if can_build else ShadowUITheme.PAL_BORDER_MID, 10, 6)
		if is_built:
			btn.text = "ONLINE"
			btn.disabled = true
		elif sid == "power_generator" and not gen_schematics:
			btn.text = "NEED SCHEMATICS"
			btn.disabled = true
		elif sid == "workbench" and not GameState.is_safehouse_powered():
			btn.text = "NEED POWER"
			btn.disabled = true
		else:
			btn.text = "BUILD"
			btn.disabled = not can_build
			btn.pressed.connect(func() -> void: GameState.build_station(sid))
		hbox.add_child(btn)

	# --- TACTICAL WORKBENCH UPGRADES ---
	var powered := GameState.is_safehouse_powered()
	var wb_built := bool(GameState.stations.get("workbench", false))
	var wb_ready := powered and wb_built

	var side_cost := GameState.get_sidearm_upgrade_cost()
	_add_craft_row(
		"Sidearm Calibration (%d/3)" % GameState.sidearm_upgrade_level,
		"+12 Charged Sidearm & Finisher DMG per tier.",
		"MAXED" if GameState.sidearm_upgrade_level >= 3 else ("Cost: %d Scrap, %d Chips" % [int(side_cost["scrap"]), int(side_cost["chips"])]),
		"MAXED" if GameState.sidearm_upgrade_level >= 3 else ("UPGRADE" if wb_ready else ("NEED POWER" if not powered else "NEED BENCH")),
		GameState.can_upgrade_sidearm(),
		func() -> void: GameState.upgrade_sidearm()
	)

	var mel_cost := GameState.get_melee_upgrade_cost()
	_add_craft_row(
		"Mono-Blade Impact (%d/3)" % GameState.melee_upgrade_level,
		"+6 Melee & Parry Counter DMG +18% Knockback per tier.",
		"MAXED" if GameState.melee_upgrade_level >= 3 else ("Cost: %d Scrap, %d Chips" % [int(mel_cost["scrap"]), int(mel_cost["chips"])]),
		"MAXED" if GameState.melee_upgrade_level >= 3 else ("UPGRADE" if wb_ready else ("NEED POWER" if not powered else "NEED BENCH")),
		GameState.can_upgrade_melee(),
		func() -> void: GameState.upgrade_melee()
	)

	var ram_cost := GameState.get_workbench_ram_cost()
	_add_craft_row(
		"RAM Bus Expansion (%d/2)" % GameState.workbench_ram_level,
		"+1 Max RAM Capacity & full RAM recharge per tier.",
		"MAXED" if GameState.workbench_ram_level >= 2 else ("Cost: %d Scrap, %d Chips" % [int(ram_cost["scrap"]), int(ram_cost["chips"])]),
		"MAXED" if GameState.workbench_ram_level >= 2 else ("UPGRADE" if wb_ready else ("NEED POWER" if not powered else "NEED BENCH")),
		GameState.can_upgrade_workbench_ram(),
		func() -> void: GameState.upgrade_workbench_ram()
	)

	_add_craft_row(
		"Mono-Blade & Sidearm Mk.II",
		"+10 Melee Combo DMG, +15 Charged Sidearm DMG. Requires Powered Workbench.",
		"Cost: 12 Scrap, 1 Data Chip",
		"OWNED" if GameState.weapon_mk2_unlocked else ("CRAFT" if wb_ready else ("NEED POWER" if not powered else "NEED BENCH")),
		GameState.can_craft_weapon_mk2(),
		func() -> void: GameState.craft_weapon_mk2()
	)

	_add_craft_row(
		"Field Med-Stim",
		"Craft +1 Med-Stim (Carry %d/%d)." % [GameState.med_stims, GameState.max_med_stims],
		"Cost: 6 Scrap",
		"CRAFT (+1)" if wb_ready else ("NEED POWER" if not powered else "NEED BENCH"),
		GameState.can_craft_med_stim(),
		func() -> void: GameState.craft_med_stim()
	)

	# --- RIPPERDOC RIG MEDBAY ---
	var rig_built := bool(GameState.stations.get("ripperdoc_rig", false))
	_add_craft_row(
		"Ripperdoc Medbay Heal",
		"Cleanly restores vitals to full (%d/%d HP) at Safehouse." % [int(GameState.hp), int(GameState.max_hp)],
		"Free with Ripperdoc Rig" if rig_built else "Requires Ripperdoc Rig",
		"HEAL FULL" if rig_built else "NEED RIG",
		rig_built and GameState.hp < GameState.max_hp,
		func() -> void: GameState.safehouse_heal_vitals()
	)

	var hp_cost := GameState.get_ripperdoc_hp_cost()
	_add_craft_row(
		"Bio-Weave Frame (%d/2)" % GameState.ripperdoc_hp_level,
		"+25 Max HP & full surgical restore per tier.",
		"MAXED" if GameState.ripperdoc_hp_level >= 2 else ("Cost: %d Scrap, %d Chips" % [int(hp_cost["scrap"]), int(hp_cost["chips"])]),
		"MAXED" if GameState.ripperdoc_hp_level >= 2 else ("INSTALL" if rig_built else "NEED RIG"),
		GameState.can_upgrade_ripperdoc_hp(),
		func() -> void: GameState.upgrade_ripperdoc_hp()
	)

	var cap_cost := GameState.get_stim_cap_cost()
	_add_craft_row(
		"Med-Stim Bandolier (%d/2)" % GameState.ripperdoc_stim_cap_level,
		"+1 Med-Stim Carry Capacity & +1 free Med-Stim.",
		"MAXED" if GameState.ripperdoc_stim_cap_level >= 2 else ("Cost: %d Scrap, %d Chip" % [int(cap_cost["scrap"]), int(cap_cost["chips"])]),
		"MAXED" if GameState.ripperdoc_stim_cap_level >= 2 else ("INSTALL" if rig_built else "NEED RIG"),
		GameState.can_upgrade_stim_capacity(),
		func() -> void: GameState.upgrade_stim_capacity()
	)

	_add_craft_row(
		"Inject Field Med-Stim",
		"Consume 1 Med-Stim to restore +45 HP (%d/%d)." % [int(GameState.hp), int(GameState.max_hp)],
		"Available: %d/%d" % [GameState.med_stims, GameState.max_med_stims],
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
	btn.custom_minimum_size = Vector2(160, 48) if _is_mobile_ui else Vector2(142, 36)
	btn.focus_mode = Control.FOCUS_NONE
	btn.text = btn_text
	btn.disabled = not enabled
	if _is_mobile_ui:
		ShadowUITheme.apply_button(btn, Color("#b8ecee") if enabled else ShadowUITheme.PAL_TEXT_MUTED, ShadowUITheme.PAL_BORDER_BRIGHT, ShadowUITheme.PAL_BORDER_PACK if enabled else ShadowUITheme.PAL_BORDER_MID, 10, 6)
	btn.pressed.connect(cb)
	hbox.add_child(btn)


func _make_row_panel(highlighted: bool) -> PanelContainer:
	var p := PanelContainer.new()
	if _is_mobile_ui:
		ShadowUITheme.apply_panel(p, 2, 12, not highlighted, ShadowUITheme.PAL_BORDER_PACK if highlighted else ShadowUITheme.PAL_BORDER_MID)
	else:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.08, 0.12, 0.17, 0.9) if highlighted else Color(0.06, 0.085, 0.12, 0.85)
		s.border_color = Color("#4ecdc4") if highlighted else Color("#28394d")
		s.set_border_width_all(2)
		s.set_corner_radius_all(0)
		s.set_content_margin_all(10)
		p.add_theme_stylebox_override("panel", s)
	return p
