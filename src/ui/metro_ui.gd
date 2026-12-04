class_name MetroUI
extends CanvasLayer

## Metro Fast-Travel & Bounty Wave Terminal modal.
## Lets the player travel between unlocked districts and deploy replayable bounty waves.

var _stops_vbox: VBoxContainer
var _status_label: Label


func _ready() -> void:
	layer = 25
	visible = false
	_build_ui()
	GameState.district_unlocked.connect(func(_id: String) -> void: _refresh())


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close_metro()
		get_viewport().set_input_as_handled()


func open_metro(_station_id: String = "") -> void:
	_refresh()
	visible = true
	GameState.set_modal_open("metro", true)


func close_metro() -> void:
	visible = false
	GameState.set_modal_open("metro", false)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.05, 0.66)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 430)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.043, 0.063, 0.094, 0.94)
	style.border_color = Color("#4ecdc4")
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)

	var title := Label.new()
	title.text = "SECTOR ZERO // METRO FAST-TRAVEL & BOUNTY DISPATCH"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color("#4ecdc4"))
	top.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "CLOSE [ESC]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(close_metro)
	top.add_child(close_btn)

	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.add_theme_color_override("font_color", Color("#e8a848"))
	vbox.add_child(_status_label)

	_stops_vbox = VBoxContainer.new()
	_stops_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stops_vbox.add_theme_constant_override("separation", 8)
	vbox.add_child(_stops_vbox)


func _refresh() -> void:
	if _stops_vbox == null:
		return

	var cur_spec: Dictionary = GameState.DISTRICTS.get(GameState.current_district_id, {})
	if _status_label != null:
		_status_label.text = "CURRENT LOCATION: %s   |   BOUNTY WAVES CLEARED: %d" % [
			str(cur_spec.get("short", "Unknown")).to_upper(), GameState.bounty_wave_count
		]

	for c in _stops_vbox.get_children():
		_stops_vbox.remove_child(c)
		c.queue_free()

	for did in GameState.METRO_STOPS:
		var spec: Dictionary = GameState.DISTRICTS[did]
		var unlocked := GameState.unlocked_districts.has(did)
		var is_here := (did == GameState.current_district_id)

		var row := _make_row(unlocked and not is_here)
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
		n.add_theme_color_override("font_color", Color("#eaf4ff") if unlocked else Color("#6a798c"))
		info.add_child(n)

		var d := Label.new()
		d.text = str(spec["subtitle"])
		d.add_theme_font_size_override("font_size", 11)
		d.add_theme_color_override("font_color", Color("#9ab0c7"))
		info.add_child(d)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(138, 34)
		btn.focus_mode = Control.FOCUS_NONE
		if is_here:
			btn.text = "HERE"
			btn.disabled = true
		elif unlocked:
			btn.text = "FAST TRAVEL"
			btn.pressed.connect(func() -> void:
				close_metro()
				GameState.request_fast_travel(did)
			)
		else:
			btn.text = "LOCKED"
			btn.disabled = true
		hbox.add_child(btn)

	# Bounty Wave trigger row
	var wave_row := _make_row(true)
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
	wd.text = "Deploys fresh SpireCorp Enforcers & Drones in Cargo Yard & Boss Plaza for Scrap/Chips."
	wd.add_theme_font_size_override("font_size", 11)
	wd.add_theme_color_override("font_color", Color("#9ab0c7"))
	wi.add_child(wd)

	var wbtn := Button.new()
	wbtn.custom_minimum_size = Vector2(138, 34)
	wbtn.focus_mode = Control.FOCUS_NONE
	wbtn.text = "DEPLOY WAVE"
	wbtn.pressed.connect(func() -> void:
		close_metro()
		GameState.request_bounty_wave()
	)
	wh.add_child(wbtn)


func _make_row(active: bool) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.06, 0.09, 0.13, 0.90)
	s.border_color = Color("#34506b") if active else Color("#24303d")
	s.set_border_width_all(2)
	s.set_corner_radius_all(0)
	s.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", s)
	return p
