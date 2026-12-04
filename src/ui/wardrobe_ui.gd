class_name WardrobeUI
extends CanvasLayer

## Rooftop Safehouse Wardrobe / Mirror Customization modal.
## Docks cleanly to the right side so the player sprite stays visible live in 3D.

var _content_vbox: VBoxContainer


func _ready() -> void:
	layer = 23
	visible = false
	_build_ui()
	GameState.customization_changed.connect(_refresh)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close_wardrobe()
		get_viewport().set_input_as_handled()


func open_wardrobe() -> void:
	_refresh()
	visible = true
	GameState.set_modal_open("wardrobe", true)


func close_wardrobe() -> void:
	visible = false
	GameState.set_modal_open("wardrobe", false)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	# Keep left side open for live 3D character preview; dock drawer to right
	var panel := PanelContainer.new()
	panel.anchor_left = 0.50
	panel.anchor_top = 0.05
	panel.anchor_right = 0.98
	panel.anchor_bottom = 0.95
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.039, 0.058, 0.088, 0.93)
	style.border_color = Color("#4ecdc4")
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", style)
	root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)

	var title := Label.new()
	title.text = "SAFEHOUSE WARDROBE // LIVE APPEARANCE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color("#4ecdc4"))
	top.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "DONE [ESC]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(close_wardrobe)
	top.add_child(close_btn)

	var hint := Label.new()
	hint.text = "Previewing live in 3D — choices save automatically."
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color("#9ab0c7"))
	vbox.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_content_vbox = VBoxContainer.new()
	_content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_content_vbox)


func _refresh() -> void:
	if _content_vbox != null:
		CustomizePanel.populate_into(_content_vbox)
