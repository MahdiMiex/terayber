class_name DialogueUI
extends CanvasLayer

## Narrative dialogue overlay with pixel-art speaker portrait, speaker title,
## and clickable response choices driving quest progression.

var _panel: PanelContainer
var _portrait: TextureRect
var _speaker_label: Label
var _body_label: Label
var _options_box: VBoxContainer
var _current_npc: NPCContact


func _ready() -> void:
	layer = 20
	visible = false
	_build_ui()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close_dialogue()
		get_viewport().set_input_as_handled()


func open_dialogue(npc: NPCContact) -> void:
	if npc == null:
		return
	_current_npc = npc
	var payload := npc.get_dialogue_payload()
	_populate(payload)
	visible = true
	GameState.set_modal_open("dialogue", true)


func close_dialogue() -> void:
	visible = false
	_current_npc = null
	GameState.set_modal_open("dialogue", false)


func _populate(payload: Dictionary) -> void:
	var speaker_id := str(payload.get("speaker_id", "kael"))
	if _portrait != null:
		_portrait.texture = PixelArtFactory.get_portrait_texture(speaker_id)
	if _speaker_label != null:
		_speaker_label.text = str(payload.get("speaker_name", "UNKNOWN"))
	if _body_label != null:
		_body_label.text = str(payload.get("text", ""))

	for child in _options_box.get_children():
		_options_box.remove_child(child)
		child.queue_free()

	var options: Array = payload.get("options", [])
	for opt in options:
		var opt_dict := opt as Dictionary
		var btn := Button.new()
		btn.text = "> " + str(opt_dict.get("label", "Continue"))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 13)
		var action := str(opt_dict.get("action", "close"))
		btn.pressed.connect(_on_option_selected.bind(action))
		_options_box.add_child(btn)


func _on_option_selected(action: String) -> void:
	if _current_npc == null:
		close_dialogue()
		return
	var res := _current_npc.execute_dialogue_action(action)
	if bool(res.get("close", true)):
		close_dialogue()
	elif res.has("follow_up"):
		_populate(res["follow_up"] as Dictionary)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	margin.offset_top = -260
	margin.add_theme_constant_override("margin_left", 60)
	margin.add_theme_constant_override("margin_right", 60)
	margin.add_theme_constant_override("margin_bottom", 24)
	root.add_child(margin)

	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.043, 0.063, 0.094, 0.92)
	style.border_color = Color("#4ecdc4")
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", style)
	margin.add_child(_panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 18)
	_panel.add_child(hbox)

	var portrait_frame := PanelContainer.new()
	var pf_style := StyleBoxFlat.new()
	pf_style.bg_color = Color(0.08, 0.11, 0.15, 1.0)
	pf_style.border_color = Color("#e8a848")
	pf_style.set_border_width_all(2)
	pf_style.set_corner_radius_all(0)
	pf_style.set_content_margin_all(6)
	portrait_frame.add_theme_stylebox_override("panel", pf_style)
	hbox.add_child(portrait_frame)

	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(96, 96)
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait_frame.add_child(_portrait)

	var text_vbox := VBoxContainer.new()
	text_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vbox.add_theme_constant_override("separation", 8)
	hbox.add_child(text_vbox)

	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 15)
	_speaker_label.add_theme_color_override("font_color", Color("#ffae52"))
	text_vbox.add_child(_speaker_label)

	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.add_theme_font_size_override("font_size", 14)
	_body_label.add_theme_color_override("font_color", Color("#e2ecf5"))
	text_vbox.add_child(_body_label)

	_options_box = VBoxContainer.new()
	_options_box.add_theme_constant_override("separation", 4)
	text_vbox.add_child(_options_box)
