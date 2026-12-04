class_name GameHUD
extends CanvasLayer

## Responsive Phase 1 HUD displaying hotbar slots 1-6, active Z-layer badge,
## camera mode badge, mining progress, player coordinates, and FPS.

var player: Player3D
var camera_rig: CameraRig3D
var build_component: BuildComponent

var _layer_badge: Label
var _camera_badge: Label
var _target_label: Label
var _mining_bar: ProgressBar
var _coords_label: Label
var _fps_label: Label
var _slot_panels: Array[PanelContainer] = []
var _slot_buttons: Array[Button] = []

var _selected_slot: int = 0
var _active_layer: int = ChunkData.LAYER_FRONT
var _camera_mode: int = CameraRig3D.CameraMode.EXPLORE_25D


func _ready() -> void:
	layer = 10
	BlockDatabase.ensure_initialized()
	_build_ui()


func bind_systems(p_player: Player3D, p_camera_rig: CameraRig3D, p_build: BuildComponent) -> void:
	player = p_player
	camera_rig = p_camera_rig
	build_component = p_build

	if camera_rig != null:
		_camera_mode = camera_rig.current_mode
		if not camera_rig.camera_mode_changed.is_connected(_on_camera_mode_changed):
			camera_rig.camera_mode_changed.connect(_on_camera_mode_changed)

	if build_component != null:
		_active_layer = build_component.get_active_layer()
		_selected_slot = build_component.selected_slot
		if not build_component.active_layer_changed.is_connected(_on_active_layer_changed):
			build_component.active_layer_changed.connect(_on_active_layer_changed)
		if not build_component.hotbar_slot_changed.is_connected(_on_hotbar_slot_changed):
			build_component.hotbar_slot_changed.connect(_on_hotbar_slot_changed)
		if not build_component.cursor_updated.is_connected(_on_cursor_updated):
			build_component.cursor_updated.connect(_on_cursor_updated)
		if not build_component.mining_progress_changed.is_connected(_on_mining_progress_changed):
			build_component.mining_progress_changed.connect(_on_mining_progress_changed)

	_refresh_badges()
	_refresh_hotbar_selection()


func _process(_delta: float) -> void:
	if _fps_label != null:
		_fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

	if _coords_label != null and player != null:
		var gx := floori(player.global_position.x + 0.5)
		var gy := floori(player.global_position.y + 0.5)
		_coords_label.text = "POS: %.1f, %.1f  |  CELL: (%d, %d)" % [
			player.global_position.x,
			player.global_position.y,
			gx,
			gy
		]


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

	# --- TOP BAR (Left: Layer & Camera Badges | Right: Coords & FPS) ---
	var top_bar := HBoxContainer.new()
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.add_child(top_bar)

	var left_panel := _create_card_panel()
	top_bar.add_child(left_panel)

	var left_vbox := VBoxContainer.new()
	left_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_vbox.add_theme_constant_override("separation", 4)
	left_panel.add_child(left_vbox)

	var title_lbl := Label.new()
	title_lbl.text = "SECTOR ZERO  //  PHASE 1"
	title_lbl.add_theme_font_size_override("font_size", 12)
	title_lbl.add_theme_color_override("font_color", Color("#7b8fa6"))
	left_vbox.add_child(title_lbl)

	var badges_hbox := HBoxContainer.new()
	badges_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badges_hbox.add_theme_constant_override("separation", 12)
	left_vbox.add_child(badges_hbox)

	_layer_badge = Label.new()
	_layer_badge.add_theme_font_size_override("font_size", 14)
	badges_hbox.add_child(_layer_badge)

	_camera_badge = Label.new()
	_camera_badge.add_theme_font_size_override("font_size", 14)
	badges_hbox.add_child(_camera_badge)

	_target_label = Label.new()
	_target_label.text = "TARGET: --"
	_target_label.add_theme_font_size_override("font_size", 12)
	_target_label.add_theme_color_override("font_color", Color("#9ab0c7"))
	left_vbox.add_child(_target_label)

	_mining_bar = ProgressBar.new()
	_mining_bar.custom_minimum_size = Vector2(240, 6)
	_mining_bar.max_value = 1.0
	_mining_bar.value = 0.0
	_mining_bar.show_percentage = false
	_mining_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.08, 0.11, 0.16, 0.9)
	bar_bg.set_corner_radius_all(2)
	var bar_fg := StyleBoxFlat.new()
	bar_fg.bg_color = Color("#ffae52")
	bar_fg.set_corner_radius_all(2)
	_mining_bar.add_theme_stylebox_override("background", bar_bg)
	_mining_bar.add_theme_stylebox_override("fill", bar_fg)
	left_vbox.add_child(_mining_bar)

	var spacer_top := Control.new()
	spacer_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(spacer_top)

	var right_panel := _create_card_panel()
	top_bar.add_child(right_panel)

	var right_vbox := VBoxContainer.new()
	right_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_vbox.add_theme_constant_override("separation", 3)
	right_panel.add_child(right_vbox)

	_coords_label = Label.new()
	_coords_label.text = "POS: 0.0, 0.0  |  CELL: (0, 0)"
	_coords_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_coords_label.add_theme_font_size_override("font_size", 13)
	_coords_label.add_theme_color_override("font_color", Color("#c6d6e6"))
	right_vbox.add_child(_coords_label)

	_fps_label = Label.new()
	_fps_label.text = "FPS: 60"
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps_label.add_theme_font_size_override("font_size", 12)
	_fps_label.add_theme_color_override("font_color", Color("#56d6c6"))
	right_vbox.add_child(_fps_label)

	# --- CENTER SPACER ---
	var mid_spacer := Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.add_child(mid_spacer)

	# --- BOTTOM HOTBAR + CONTROLS HINT ---
	var bottom_center := CenterContainer.new()
	bottom_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_vbox.add_child(bottom_center)

	var bottom_vbox := VBoxContainer.new()
	bottom_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_vbox.add_theme_constant_override("separation", 6)
	bottom_center.add_child(bottom_vbox)

	var hotbar_hbox := HBoxContainer.new()
	hotbar_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hotbar_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hotbar_hbox.add_theme_constant_override("separation", 8)
	bottom_vbox.add_child(hotbar_hbox)

	_slot_panels.clear()
	_slot_buttons.clear()

	var slot_defs := [
		{"key": "1", "label": "Cutter",   "id": -1},
		{"key": "2", "label": "Concrete", "id": BlockDatabase.CONCRETE},
		{"key": "3", "label": "Steel",    "id": BlockDatabase.STEEL_PANEL},
		{"key": "4", "label": "BackWall", "id": BlockDatabase.BACK_WALL_PANEL},
		{"key": "5", "label": "Catwalk",  "id": BlockDatabase.CATWALK_PLATFORM},
		{"key": "6", "label": "Lamp",     "id": BlockDatabase.WORK_LAMP}
	]

	var cutter_icon := _create_cutter_icon()

	for i in range(slot_defs.size()):
		var sdef: Dictionary = slot_defs[i]
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(76, 76)
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hotbar_hbox.add_child(panel)
		_slot_panels.append(panel)

		var slot_vbox := VBoxContainer.new()
		slot_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		slot_vbox.add_theme_constant_override("separation", 2)
		panel.add_child(slot_vbox)

		var key_lbl := Label.new()
		key_lbl.text = "[%s]" % sdef["key"]
		key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key_lbl.add_theme_font_size_override("font_size", 10)
		key_lbl.add_theme_color_override("font_color", Color("#7c91a8"))
		slot_vbox.add_child(key_lbl)

		var icon_rect := TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(32, 32)
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bid: int = int(sdef["id"])
		icon_rect.texture = cutter_icon if bid == -1 else BlockDatabase.get_tile_texture(bid)
		slot_vbox.add_child(icon_rect)

		var name_lbl := Label.new()
		name_lbl.text = str(sdef["label"])
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.add_theme_color_override("font_color", Color("#d3dfec"))
		slot_vbox.add_child(name_lbl)

		var btn := Button.new()
		btn.flat = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_filter = Control.MOUSE_FILTER_STOP
		btn.pressed.connect(_on_slot_button_pressed.bind(i))
		panel.add_child(btn)
		_slot_buttons.append(btn)

	var hint_lbl := Label.new()
	hint_lbl.text = "A/D: Move  |  W/Space: Jump  |  S: Drop Catwalk  |  LMB: Mine  |  RMB: Place  |  Tab: Z-Layer  |  B: Camera"
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", Color("#76889d"))
	bottom_vbox.add_child(hint_lbl)

	_refresh_badges()
	_refresh_hotbar_selection()


func _create_card_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.078, 0.114, 0.84)
	style.border_color = Color(0.18, 0.25, 0.34, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _refresh_badges() -> void:
	if _layer_badge != null:
		if _active_layer == ChunkData.LAYER_FRONT:
			_layer_badge.text = "[TAB] LAYER: Z=0 FRONT"
			_layer_badge.add_theme_color_override("font_color", Color("#35e4d4"))
		else:
			_layer_badge.text = "[TAB] LAYER: Z=-1 BACK WALL"
			_layer_badge.add_theme_color_override("font_color", Color("#ffae52"))

	if _camera_badge != null:
		if _camera_mode == CameraRig3D.CameraMode.EXPLORE_25D:
			_camera_badge.text = "[B] CAM: EXPLORE 2.5D"
			_camera_badge.add_theme_color_override("font_color", Color("#84b9e8"))
		else:
			_camera_badge.text = "[B] CAM: BUILD GRID"
			_camera_badge.add_theme_color_override("font_color", Color("#c8e38c"))


func _refresh_hotbar_selection() -> void:
	for i in range(_slot_panels.size()):
		var panel := _slot_panels[i]
		var style := StyleBoxFlat.new()
		var is_selected := (i == _selected_slot)
		style.bg_color = Color(0.08, 0.13, 0.18, 0.92) if is_selected else Color(0.05, 0.07, 0.10, 0.80)
		style.border_color = Color("#35e4d4") if is_selected else Color("#233040")
		style.set_border_width_all(2 if is_selected else 1)
		style.set_corner_radius_all(5)
		style.set_content_margin_all(6)
		panel.add_theme_stylebox_override("panel", style)


func _on_slot_button_pressed(slot_index: int) -> void:
	if build_component != null:
		build_component.select_slot(slot_index)


func _on_active_layer_changed(layer_val: int) -> void:
	_active_layer = layer_val
	_refresh_badges()


func _on_camera_mode_changed(mode: int) -> void:
	_camera_mode = mode
	_refresh_badges()


func _on_hotbar_slot_changed(slot_index: int) -> void:
	_selected_slot = slot_index
	_refresh_hotbar_selection()


func _on_cursor_updated(grid_pos: Vector2i, layer_val: int, is_valid: bool, block_id: int) -> void:
	if _target_label == null:
		return
	var block_name := BlockDatabase.get_block(block_id).display_name
	var status := "OK" if is_valid else "BLOCKED"
	_target_label.text = "TARGET (%d, %d) Z=%d: %s [%s]" % [grid_pos.x, grid_pos.y, layer_val, block_name, status]


func _on_mining_progress_changed(progress: float) -> void:
	if _mining_bar != null:
		_mining_bar.value = progress


func _create_cutter_icon() -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var body := Color("#364252")
	var dark := Color("#1c232d")
	var beam := Color("#35e4d4")
	var core := Color("#c6fff9")
	var grip := Color("#8a5429")

	for y in range(32):
		for x in range(32):
			# Diagonal plasma cutter chassis
			var d := x + y
			var diff := x - y
			if x >= 6 and x <= 14 and y >= 18 and y <= 26:
				img.set_pixel(x, y, grip if (x + y) % 2 == 0 else dark)
			elif d >= 24 and d <= 36 and abs(diff) <= 5 and x >= 10 and x <= 21:
				img.set_pixel(x, y, body if abs(diff) <= 3 else dark)
			elif x >= 20 and x <= 27 and y >= 5 and y <= 12:
				if x >= 22 and y <= 10:
					img.set_pixel(x, y, core)
				else:
					img.set_pixel(x, y, beam)

	return ImageTexture.create_from_image(img)
