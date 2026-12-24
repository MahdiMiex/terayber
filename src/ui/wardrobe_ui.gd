class_name WardrobeUI
extends CanvasLayer

## Rooftop Safehouse Wardrobe / Mirror Customization modal.
## Docks cleanly to the right side so the player sprite stays visible live in 3D.

var _content_vbox: VBoxContainer
var _panel: PanelContainer
var _is_mobile_ui: bool = false


func _ready() -> void:
	layer = 23
	visible = false
	_is_mobile_ui = _detect_mobile_platform()
	_build_ui()
	if _is_mobile_ui:
		_apply_mobile_safe_margins()
		var mrp := get_node_or_null("/root/MobileRuntimeProfile")
		if mrp != null and mrp.has_signal("safe_area_changed") and not mrp.is_connected("safe_area_changed", _on_safe_area_changed):
			mrp.connect("safe_area_changed", _on_safe_area_changed)
	GameState.customization_changed.connect(_refresh)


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
	_panel.anchor_left = 0.44
	_panel.anchor_top = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 0.0
	_panel.offset_right = -(maxf(float(m.get("right", 0.0)), 18.0) + 14.0)
	_panel.offset_top = maxf(float(m.get("top", 0.0)), 10.0) + 12.0
	_panel.offset_bottom = -(maxf(float(m.get("bottom", 0.0)), 14.0) + 12.0)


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
	_panel = panel
	panel.anchor_left = 0.50
	panel.anchor_top = 0.05
	panel.anchor_right = 0.98
	panel.anchor_bottom = 0.95
	if _is_mobile_ui:
		ShadowUITheme.apply_panel(panel, 3, 18, false, ShadowUITheme.PAL_BORDER_PACK)
	else:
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
	close_btn.name = "WardrobeCloseButton"
	close_btn.text = "[X] DONE" if _is_mobile_ui else "DONE [ESC]"
	close_btn.focus_mode = Control.FOCUS_NONE
	if _is_mobile_ui:
		close_btn.custom_minimum_size = Vector2(124, 48)
		close_btn.add_theme_font_size_override("font_size", 14)
		ShadowUITheme.apply_button(close_btn, Color("#ffd86b"), ShadowUITheme.PAL_BORDER_BRIGHT, ShadowUITheme.PAL_BORDER_PACK, 12, 6)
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
