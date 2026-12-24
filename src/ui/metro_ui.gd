class_name MetroUI
extends CanvasLayer

## Sleek Retro-Pixel Sector Transit Map & Bounty Wave Dispatch UI.
## Displays Act 1 Metro fast-travel stations (Outskirts Highway, Rooftop Safehouse,
## Sector 04 Night Market, Cargo Yard // T-Mart, Metro Plaza) plus locked Act 2 & Act 3
## expansion destinations backed by ZoneManager & QuestManager.

var _stops_vbox: VBoxContainer
var _status_label: Label
var _map_canvas: Control
var _panel: PanelContainer
var _is_mobile_ui: bool = false


func _ready() -> void:
	layer = 25
	visible = false
	_is_mobile_ui = _detect_mobile_platform()
	_build_ui()
	if _is_mobile_ui:
		_apply_mobile_safe_margins()
		var mrp := get_node_or_null("/root/MobileRuntimeProfile")
		if mrp != null and mrp.has_signal("safe_area_changed") and not mrp.is_connected("safe_area_changed", _on_safe_area_changed):
			mrp.connect("safe_area_changed", _on_safe_area_changed)
	GameState.district_unlocked.connect(func(_id: String) -> void: _refresh())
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
		close_metro()
		get_viewport().set_input_as_handled()


func open_metro(_station_id: String = "") -> void:
	_refresh()
	visible = true
	GameState.set_modal_open("metro", true)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "ui_chime", -6.5, 0.04)
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null and tm.has_method("notify_action_performed"):
		tm.call("notify_action_performed", "metro_open")


func close_metro() -> void:
	visible = false
	GameState.set_modal_open("metro", false)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "ui_click", -7.5, 0.05)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.05, 0.68)
	root.add_child(dim)

	var panel := PanelContainer.new()
	_panel = panel
	panel.anchor_left = 0.12
	panel.anchor_top = 0.07
	panel.anchor_right = 0.88
	panel.anchor_bottom = 0.93
	if _is_mobile_ui:
		ShadowUITheme.apply_panel(panel, 1, 18, false, ShadowUITheme.PAL_BORDER_PACK)
	else:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.043, 0.063, 0.094, 0.95)
		style.border_color = Color("#4ecdc4")
		style.set_border_width_all(2)
		style.set_corner_radius_all(0)
		style.set_content_margin_all(18)
		panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)

	var title := Label.new()
	title.text = "SECTOR TRANSIT SYSTEM // METRO LINE 04 ROUTE MAP"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color("#4ecdc4"))
	top.add_child(title)

	var close_btn := Button.new()
	close_btn.name = "MetroCloseButton"
	close_btn.text = "[X] CLOSE" if _is_mobile_ui else "CLOSE [ESC]"
	close_btn.focus_mode = Control.FOCUS_NONE
	if _is_mobile_ui:
		close_btn.custom_minimum_size = Vector2(124, 48)
		close_btn.add_theme_font_size_override("font_size", 14)
		ShadowUITheme.apply_button(close_btn, Color("#ffd86b"), ShadowUITheme.PAL_BORDER_BRIGHT, ShadowUITheme.PAL_BORDER_PACK, 12, 6)
	close_btn.pressed.connect(close_metro)
	top.add_child(close_btn)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", Color("#e8a848"))
	vbox.add_child(_status_label)

	# Retro-pixel schematic transit map header strip
	var map_frame := PanelContainer.new()
	map_frame.custom_minimum_size = Vector2(0, 108)
	if _is_mobile_ui:
		ShadowUITheme.apply_panel(map_frame, 2, 10, true, ShadowUITheme.PAL_BORDER_MID)
	else:
		var mstyle := StyleBoxFlat.new()
		mstyle.bg_color = Color(0.025, 0.038, 0.060, 0.96)
		mstyle.border_color = Color("#244052")
		mstyle.set_border_width_all(2)
		mstyle.set_corner_radius_all(0)
		mstyle.set_content_margin_all(8)
		map_frame.add_theme_stylebox_override("panel", mstyle)
	vbox.add_child(map_frame)

	_map_canvas = Control.new()
	_map_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_canvas.draw.connect(_draw_transit_map)
	map_frame.add_child(_map_canvas)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_stops_vbox = VBoxContainer.new()
	_stops_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stops_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_stops_vbox)


func _draw_transit_map() -> void:
	if _map_canvas == null:
		return
	var zm := get_node_or_null("/root/ZoneManager")
	if zm == null:
		return
	var sz := _map_canvas.size
	if sz.x < 40.0 or sz.y < 30.0:
		return

	var stop_ids: Array = zm.METRO_MAP_STOPS
	var pts: Array[Vector2] = []
	for sid in stop_ids:
		var zspec: Dictionary = zm.ZONES.get(sid, {})
		var mx := float(zspec.get("map_x", 0.5))
		var my := float(zspec.get("map_y", 0.5))
		pts.append(Vector2(mx * sz.x, my * sz.y))

	for i in range(pts.size() - 1):
		var next_id := str(stop_ids[i + 1])
		var next_spec: Dictionary = zm.ZONES.get(next_id, {})
		var active_line := bool(next_spec.get("implemented", false)) and (zm.has_method("can_travel_to_zone") and bool(zm.call("can_travel_to_zone", next_id)))
		var line_col := Color("#4ecdc4") if active_line else Color("#5e472b")
		_map_canvas.draw_line(pts[i], pts[i + 1], line_col, 3.0 if active_line else 2.0)

	var font := ThemeDB.fallback_font
	for i in range(stop_ids.size()):
		var sid := str(stop_ids[i])
		var zspec: Dictionary = zm.ZONES.get(sid, {})
		var p := pts[i]
		p.y = clampf(p.y, 22.0, sz.y - 22.0)
		var impl := bool(zspec.get("implemented", false))
		var can_go := impl and (not zm.has_method("can_travel_to_zone") or bool(zm.call("can_travel_to_zone", sid)))
		var is_here := (
			(sid == GameState.current_district_id)
			or (sid == "act2_district07" and GameState.current_district_id.begins_with("d07_"))
			or (sid == "act3_syndicate_spire" and GameState.current_district_id.begins_with("spire_"))
		)
		var dot_col := Color("#ffe066") if is_here else (Color("#4ecdc4") if can_go else Color("#6e7885"))
		_map_canvas.draw_rect(Rect2(p - Vector2(6, 6), Vector2(12, 12)), Color("#081018"))
		_map_canvas.draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), dot_col)
		if font != null:
			var label := str(zspec.get("short", sid)).to_upper()
			var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			var lx := clampf(p.x - lw * 0.5, 8.0, maxf(8.0, sz.x - lw - 8.0))
			var y_off := -12.0 if (i % 2 == 0) else 19.0
			if p.y + y_off < 14.0:
				y_off = 19.0
			elif p.y + y_off > sz.y - 4.0:
				y_off = -12.0
			_map_canvas.draw_string(font, Vector2(lx, p.y + y_off), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, dot_col)


func _refresh() -> void:
	if _stops_vbox == null:
		return

	var zm := get_node_or_null("/root/ZoneManager")
	var qm := get_node_or_null("/root/QuestManager")
	var metro_on := qm != null and bool(qm.call("is_metro_unlocked"))
	var act3_done := qm != null and bool(qm.get("act3_completed"))
	var cur_spec: Dictionary = GameState.DISTRICTS.get(GameState.current_district_id, {})
	if _status_label != null:
		var badge := "   |   [ACT 3 COMPLETE]" if act3_done else ""
		_status_label.text = "LOCATION: %s   |   TRANSIT GRID: %s   |   BOUNTY WAVES: %d%s" % [
			str(cur_spec.get("short", "Unknown")).to_upper(),
			"ONLINE" if metro_on else "LOCKED",
			GameState.bounty_wave_count,
			badge
		]

	if _map_canvas != null:
		_map_canvas.queue_redraw()

	for c in _stops_vbox.get_children():
		_stops_vbox.remove_child(c)
		c.queue_free()

	var stop_list: Array = zm.METRO_MAP_STOPS if zm != null else GameState.METRO_STOPS
	for raw_did in stop_list:
		var did := str(raw_did)
		var spec: Dictionary = zm.ZONES.get(did, GameState.DISTRICTS.get(did, {})) if zm != null else GameState.DISTRICTS.get(did, {})
		if spec.is_empty():
			continue
		var is_impl := bool(spec.get("implemented", true))
		var act1_done := qm != null and (bool(qm.call("is_quest_completed", "act1_05_tmart_breach")) or bool(qm.get("act1_completed")))
		var act2_done := GameState.varken_defeated or (qm != null and (bool(qm.call("is_quest_completed", "act2_03_lazarus_substation")) or bool(qm.get("act2_completed")) or bool(qm.get("has_spire_cipher"))))
		var unlocked := false
		if did == "act3_syndicate_spire":
			unlocked = is_impl and act2_done
		elif did == "act2_district07":
			unlocked = is_impl and (metro_on or act1_done)
		else:
			unlocked = is_impl and metro_on and (GameState.unlocked_districts.has(did) or act1_done)
		var is_here: bool = (
			(did == GameState.current_district_id)
			or (did == "act2_district07" and GameState.current_district_id.begins_with("d07_"))
			or (did == "act3_syndicate_spire" and GameState.current_district_id.begins_with("spire_"))
		)

		var row := _make_row(unlocked and not is_here, not is_impl)
		_stops_vbox.add_child(row)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		row.add_child(hbox)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(info)

		var n := Label.new()
		n.text = str(spec["title"])
		n.add_theme_font_size_override("font_size", 13)
		var title_col := Color("#eaf4ff") if unlocked else (Color("#e8a848") if not is_impl else Color("#6a798c"))
		n.add_theme_color_override("font_color", title_col)
		info.add_child(n)

		var d := Label.new()
		d.text = str(spec["subtitle"])
		d.add_theme_font_size_override("font_size", 11)
		d.add_theme_color_override("font_color", Color("#9ab0c7"))
		info.add_child(d)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(164, 48) if _is_mobile_ui else Vector2(150, 34)
		btn.focus_mode = Control.FOCUS_NONE
		if _is_mobile_ui:
			ShadowUITheme.apply_button(btn, Color("#b8ecee") if unlocked else ShadowUITheme.PAL_TEXT_MUTED, ShadowUITheme.PAL_BORDER_BRIGHT, ShadowUITheme.PAL_BORDER_PACK if unlocked else ShadowUITheme.PAL_BORDER_DIM, 10, 6)
		if not is_impl:
			btn.text = str(spec.get("lock_tag", "NEXT UPDATE"))
			btn.disabled = true
		elif is_here:
			btn.text = "CURRENT STOP"
			btn.disabled = true
		elif unlocked:
			btn.text = "FAST TRAVEL"
			btn.pressed.connect(func() -> void:
				close_metro()
				if zm != null and zm.has_method("travel_to_zone"):
					zm.call("travel_to_zone", did)
				else:
					GameState.request_fast_travel(did)
			)
		else:
			btn.text = "LOCKED"
			btn.disabled = true
		hbox.add_child(btn)

	# Bounty Wave trigger row
	var wave_row := _make_row(true, false)
	_stops_vbox.add_child(wave_row)
	var wh := HBoxContainer.new()
	wh.add_theme_constant_override("separation", 12)
	wave_row.add_child(wh)

	var wi := VBoxContainer.new()
	wi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wh.add_child(wi)
	var wn := Label.new()
	wn.text = "BOUNTY DISPATCH // TRIGGER NEW PATROL WAVE"
	wn.add_theme_font_size_override("font_size", 13)
	wn.add_theme_color_override("font_color", Color("#ffae52"))
	wi.add_child(wn)
	var wd := Label.new()
	wd.text = "Deploys fresh Syndicate Enforcers & Drones in Cargo Yard & Metro Plaza for Scrap, Credits & Chips."
	wd.add_theme_font_size_override("font_size", 11)
	wd.add_theme_color_override("font_color", Color("#9ab0c7"))
	wi.add_child(wd)

	var wbtn := Button.new()
	wbtn.custom_minimum_size = Vector2(164, 48) if _is_mobile_ui else Vector2(150, 34)
	wbtn.focus_mode = Control.FOCUS_NONE
	wbtn.text = "DEPLOY WAVE"
	if _is_mobile_ui:
		ShadowUITheme.apply_button(wbtn, Color("#ffae52"), ShadowUITheme.PAL_BORDER_BRIGHT, ShadowUITheme.PAL_BORDER_PACK, 10, 6)
	wbtn.pressed.connect(func() -> void:
		close_metro()
		GameState.request_bounty_wave()
	)
	wh.add_child(wbtn)


func _make_row(active: bool, upcoming_act: bool) -> PanelContainer:
	var p := PanelContainer.new()
	if _is_mobile_ui:
		var border_col := ShadowUITheme.PAL_BORDER_PACK if active else (ShadowUITheme.PAL_BORDER_DIM if not upcoming_act else Color("#8a7352"))
		ShadowUITheme.apply_panel(p, 2, 12, true, border_col)
	else:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.06, 0.08, 0.11, 0.90) if not upcoming_act else Color(0.075, 0.06, 0.045, 0.85)
		s.border_color = Color("#34506b") if active else (Color("#694c2c") if upcoming_act else Color("#24303d"))
		s.set_border_width_all(2)
		s.set_corner_radius_all(0)
		s.set_content_margin_all(10)
		p.add_theme_stylebox_override("panel", s)
	return p
