class_name DialogueUI
extends CanvasLayer

## Upgraded Cyberpunk RPG Dialogue Overlay:
## - Pixel-art speaker portrait + Name + Faction/Title Tag
## - Smooth silent typewriter text reveal (click / Space / Enter to skip)
## - Zero voice/speech audio (procedural voice-blip synth disabled)
## - 2-4 clickable AND keyboard-selectable (1/2/3/4 or Up/Down + Enter) branching choices

const CHARS_PER_SEC: float = 58.0
const VOICE_BLIPS_ENABLED: bool = false

var _panel: PanelContainer
var _margin: MarginContainer
var _portrait: TextureRect
var _speaker_label: Label
var _faction_label: Label
var _body_label: Label
var _options_box: VBoxContainer
var _hint_label: Label
var _mobile_skip_btn: Button
var _mobile_close_btn: Button
var _is_mobile_ui: bool = false
var _current_npc: NPCContact
var _comms_id: String = ""
var _comms_ending_cb: Callable = Callable()

var _full_text: String = ""
var _reveal_progress: float = 0.0
var _is_revealing: bool = false
var _last_blip_char: int = -1
var _selected_idx: int = 0
var _option_buttons: Array[Button] = []
var _option_actions: Array[String] = []
var _option_disabled: Array[bool] = []
var _voice_pitch: float = 1.0
var _quick_accept_e: bool = false
var _cancel_action: String = ""

var _blip_player: AudioStreamPlayer
var _blip_playback: AudioStreamGeneratorPlayback
var _blip_phase: float = 0.0


func _ready() -> void:
	layer = 20
	visible = false
	_is_mobile_ui = _detect_mobile_platform()
	_setup_voice_synth()
	_build_ui()
	if _is_mobile_ui:
		_apply_mobile_safe_margins()
		var mrp := get_node_or_null("/root/MobileRuntimeProfile")
		if mrp != null and mrp.has_signal("safe_area_changed") and not mrp.is_connected("safe_area_changed", _on_safe_area_changed):
			mrp.connect("safe_area_changed", _on_safe_area_changed)


func _detect_mobile_platform() -> bool:
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	return mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform"))


func _on_safe_area_changed(_margins: Dictionary) -> void:
	_apply_mobile_safe_margins()


func _apply_mobile_safe_margins() -> void:
	if not _is_mobile_ui or _margin == null:
		return
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	var m: Dictionary = mrp.call("get_safe_margins") if (mrp != null and mrp.has_method("get_safe_margins")) else {}
	_margin.add_theme_constant_override("margin_left", int(round(maxf(float(m.get("left", 0.0)), 18.0) + 18.0)))
	_margin.add_theme_constant_override("margin_right", int(round(maxf(float(m.get("right", 0.0)), 18.0) + 18.0)))
	_margin.add_theme_constant_override("margin_bottom", int(round(maxf(float(m.get("bottom", 0.0)), 14.0) + 10.0)))


func _setup_voice_synth() -> void:
	if not VOICE_BLIPS_ENABLED or DisplayServer.get_name() == "headless":
		return
	_blip_player = AudioStreamPlayer.new()
	_blip_player.bus = "SFX"
	_blip_player.volume_db = -17.0
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.08
	_blip_player.stream = gen
	add_child(_blip_player)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return

	if event.is_action_pressed("ui_cancel"):
		if not _cancel_action.is_empty():
			_on_option_selected(_cancel_action)
		else:
			close_dialogue()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _is_revealing:
			_finish_typewriter()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		if _is_revealing:
			_finish_typewriter()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			if _is_revealing:
				_finish_typewriter()
			else:
				_activate_selected_option()
			get_viewport().set_input_as_handled()
			return
		elif kev.keycode == KEY_UP or kev.keycode == KEY_W:
			_move_selection(-1)
			get_viewport().set_input_as_handled()
			return
		elif kev.keycode == KEY_DOWN or kev.keycode == KEY_S:
			_move_selection(1)
			get_viewport().set_input_as_handled()
			return
		elif kev.keycode == KEY_E and _quick_accept_e and not _option_actions.is_empty():
			if _is_revealing:
				_finish_typewriter()
			elif not _option_disabled[0]:
				_on_option_selected(_option_actions[0])
			get_viewport().set_input_as_handled()
			return
		elif kev.keycode >= KEY_1 and kev.keycode <= KEY_5:
			var idx := int(kev.keycode - KEY_1)
			if idx >= 0 and idx < _option_buttons.size():
				if _is_revealing:
					_finish_typewriter()
				elif not _option_disabled[idx]:
					_on_option_selected(_option_actions[idx])
			get_viewport().set_input_as_handled()
			return


func _process(delta: float) -> void:
	if not visible or not _is_revealing:
		return

	_reveal_progress += CHARS_PER_SEC * delta
	var shown := mini(_full_text.length(), int(floor(_reveal_progress)))
	if _body_label != null:
		_body_label.visible_characters = shown

	if shown > _last_blip_char and shown > 0:
		if VOICE_BLIPS_ENABLED:
			var ch := _full_text.substr(shown - 1, 1)
			if (shown % 3 == 1) and ch != " " and ch != "\n":
				_play_voice_blip()
		_last_blip_char = shown

	if shown >= _full_text.length():
		_finish_typewriter()


func open_dialogue(npc: NPCContact) -> void:
	if npc == null:
		return
	_comms_id = ""
	_comms_ending_cb = Callable()
	_current_npc = npc
	var payload := npc.get_dialogue_payload()
	_populate(payload)
	visible = true
	GameState.set_modal_open("dialogue", true)


func open_comms_dialogue(comms_id: String, on_ending_chosen: Callable = Callable()) -> void:
	if comms_id.is_empty():
		return
	_current_npc = null
	_comms_id = comms_id
	_comms_ending_cb = on_ending_chosen
	var payload := DialogueDatabase.get_node_payload(comms_id, "root")
	_populate(payload)
	visible = true
	GameState.set_modal_open("dialogue", true)


func select_option_by_action(action: String) -> bool:
	if not visible:
		return false
	for i in range(_option_actions.size()):
		if _option_actions[i] == action and not _option_disabled[i]:
			_on_option_selected(action)
			return true
	return false


func close_dialogue() -> void:
	visible = false
	_is_revealing = false
	_current_npc = null
	_comms_id = ""
	_comms_ending_cb = Callable()
	_quick_accept_e = false
	_cancel_action = ""
	if _blip_player != null and _blip_player.playing:
		_blip_player.stop()
	GameState.set_modal_open("dialogue", false)


func _populate(payload: Dictionary) -> void:
	var speaker_id := str(payload.get("speaker_id", "kael"))
	if _portrait != null:
		_portrait.texture = PixelArtFactory.get_portrait_texture(speaker_id)
	if _speaker_label != null:
		_speaker_label.text = str(payload.get("speaker_name", "UNKNOWN"))
	if _faction_label != null:
		_faction_label.text = "[ %s ]" % str(payload.get("faction_tag", "SECTOR ZERO"))

	_voice_pitch = float(payload.get("voice_pitch", 1.0))
	_quick_accept_e = bool(payload.get("quick_accept_e", false))
	_cancel_action = str(payload.get("cancel_action", ""))
	var instant_reveal := bool(payload.get("instant_reveal", false))
	_full_text = str(payload.get("text", ""))
	_reveal_progress = float(_full_text.length()) if instant_reveal else 0.0
	_last_blip_char = -1
	_is_revealing = (not instant_reveal) and (not _full_text.is_empty())

	if _body_label != null:
		_body_label.text = _full_text
		_body_label.visible_characters = -1 if instant_reveal else (0 if _is_revealing else -1)

	for child in _options_box.get_children():
		_options_box.remove_child(child)
		child.queue_free()
	_option_buttons.clear()
	_option_actions.clear()
	_option_disabled.clear()

	var options: Array = payload.get("options", [])
	for i in range(options.size()):
		var opt_dict := options[i] as Dictionary
		var label_str := str(opt_dict.get("label", "Continue"))
		var action := str(opt_dict.get("action", "close"))
		var is_disabled := bool(opt_dict.get("disabled", false))

		var btn := Button.new()
		btn.text = "[%d] %s" % [i + 1, label_str]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.disabled = is_disabled
		if _is_mobile_ui:
			btn.custom_minimum_size = Vector2(0, 48)
			btn.add_theme_font_size_override("font_size", 14)
		else:
			btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(_on_option_selected.bind(action))
		_options_box.add_child(btn)
		_option_buttons.append(btn)
		_option_actions.append(action)
		_option_disabled.append(is_disabled)

	_selected_idx = 0
	for i in range(_option_disabled.size()):
		if not _option_disabled[i]:
			_selected_idx = i
			break
	_refresh_choice_highlights()
	_options_box.visible = not _is_revealing
	if _mobile_skip_btn != null:
		_mobile_skip_btn.visible = _is_mobile_ui and _is_revealing
	if _hint_label != null:
		if _is_mobile_ui:
			_hint_label.text = "TAP ANYWHERE OR [CONTINUE] TO SKIP" if _is_revealing else "TAP A CHOICE TO CONTINUE"
		else:
			_hint_label.text = "[SPACE / CLICK] SKIP TEXT" if _is_revealing else "[1-%d / ARROWS + ENTER] SELECT CHOICE  •  [ESC] CLOSE" % maxi(1, _option_buttons.size())


func _finish_typewriter() -> void:
	_is_revealing = false
	if _body_label != null:
		_body_label.visible_characters = -1
	if _options_box != null:
		_options_box.visible = true
	if _mobile_skip_btn != null:
		_mobile_skip_btn.visible = false
	if _hint_label != null:
		if _is_mobile_ui:
			_hint_label.text = "TAP A CHOICE TO CONTINUE"
		else:
			_hint_label.text = "[1-%d / ARROWS + ENTER] SELECT CHOICE  •  [ESC] CLOSE" % maxi(1, _option_buttons.size())


func _move_selection(dir: int) -> void:
	if _option_buttons.is_empty():
		return
	var count := _option_buttons.size()
	for step in range(1, count + 1):
		var cand := posmod(_selected_idx + dir * step, count)
		if not _option_disabled[cand]:
			_selected_idx = cand
			break
	_refresh_choice_highlights()


func _activate_selected_option() -> void:
	if _selected_idx >= 0 and _selected_idx < _option_actions.size() and not _option_disabled[_selected_idx]:
		_on_option_selected(_option_actions[_selected_idx])


func _refresh_choice_highlights() -> void:
	for i in range(_option_buttons.size()):
		var btn := _option_buttons[i]
		var sel := (i == _selected_idx) and not _option_disabled[i]
		if _is_mobile_ui:
			ShadowUITheme.apply_button(
				btn,
				Color("#b8ecee") if sel else ShadowUITheme.PAL_TEXT_MAIN,
				ShadowUITheme.PAL_BORDER_PRESSED if sel else ShadowUITheme.PAL_BORDER_BRIGHT,
				ShadowUITheme.PAL_BORDER_PACK if sel else ShadowUITheme.PAL_BORDER_MID,
				12, 7, sel
			)
		else:
			var n := StyleBoxFlat.new()
			n.bg_color = Color(0.10, 0.16, 0.23, 0.94) if sel else Color(0.055, 0.082, 0.122, 0.90)
			n.border_color = Color("#4ecdc4") if sel else Color("#28394d")
			n.set_border_width_all(2)
			n.set_corner_radius_all(0)
			n.set_content_margin_all(6)
			btn.add_theme_stylebox_override("normal", n)

			var h := n.duplicate() as StyleBoxFlat
			h.bg_color = Color(0.13, 0.21, 0.30, 0.98)
			h.border_color = Color("#ffae52")
			btn.add_theme_stylebox_override("hover", h)
			btn.add_theme_stylebox_override("pressed", h)

			var col := Color("#7af5e8") if sel else Color("#dbe8f5")
			btn.add_theme_color_override("font_color", col)
			btn.add_theme_color_override("font_disabled_color", Color("#5e6d80"))


func _on_option_selected(action: String) -> void:
	if _current_npc != null:
		var res := _current_npc.execute_dialogue_action(action)
		if bool(res.get("close", true)):
			close_dialogue()
		elif res.has("follow_up"):
			_populate(res["follow_up"] as Dictionary)
		return
	if not _comms_id.is_empty():
		var cb := _comms_ending_cb
		var res2 := DialogueDatabase.execute_action(_comms_id, action)
		if bool(res2.get("close", true)):
			close_dialogue()
			if res2.has("ending_choice") and cb.is_valid():
				cb.call(str(res2["ending_choice"]))
		elif res2.has("follow_up"):
			_populate(res2["follow_up"] as Dictionary)
		return
	close_dialogue()


func _play_voice_blip() -> void:
	if not VOICE_BLIPS_ENABLED or _blip_player == null or DisplayServer.get_name() == "headless":
		return
	if not _blip_player.playing:
		_blip_player.play()
		_blip_playback = _blip_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if _blip_playback == null:
		return
	var frames := mini(_blip_playback.get_frames_available(), 340)
	if frames <= 0:
		return
	var freq := 275.0 * _voice_pitch + randf_range(-18.0, 22.0)
	var inc := freq / 22050.0
	for i in range(frames):
		_blip_phase = fmod(_blip_phase + inc, 1.0)
		var norm_t := float(i) / float(frames)
		var env := sin(PI * norm_t) * (1.0 - 0.35 * norm_t)
		var ph := _blip_phase * TAU
		var sample := (sin(ph) * 0.72 + sin(ph * 2.0) * 0.22 + sin(ph * 3.0) * 0.06) * 0.16 * env
		_blip_playback.push_frame(Vector2(sample, sample))


func _on_dialogue_backdrop_input(event: InputEvent) -> void:
	if not visible or not _is_revealing:
		return
	if (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
		_finish_typewriter()
		get_viewport().set_input_as_handled()


func _on_mobile_close_pressed() -> void:
	if not _cancel_action.is_empty():
		_on_option_selected(_cancel_action)
	else:
		close_dialogue()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	if _is_mobile_ui:
		root.gui_input.connect(_on_dialogue_backdrop_input)
	add_child(root)

	var margin := MarginContainer.new()
	_margin = margin
	margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	margin.offset_top = -348
	margin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	margin.add_theme_constant_override("margin_left", 52)
	margin.add_theme_constant_override("margin_right", 52)
	margin.add_theme_constant_override("margin_bottom", 20)
	root.add_child(margin)

	_panel = PanelContainer.new()
	if _is_mobile_ui:
		ShadowUITheme.apply_panel(_panel, 1, 18, false, ShadowUITheme.PAL_BORDER_PACK)
	else:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.039, 0.055, 0.086, 0.94)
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
	if _is_mobile_ui:
		portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ShadowUITheme.apply_compact_panel(portrait_frame, 8, ShadowUITheme.PAL_BORDER_PACK, ShadowUITheme.PAL_BG_DARK, 2)
	else:
		var pf_style := StyleBoxFlat.new()
		pf_style.bg_color = Color(0.075, 0.105, 0.145, 1.0)
		pf_style.border_color = Color("#e8a848")
		pf_style.set_border_width_all(2)
		pf_style.set_corner_radius_all(0)
		pf_style.set_content_margin_all(6)
		portrait_frame.add_theme_stylebox_override("panel", pf_style)
	hbox.add_child(portrait_frame)

	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(96, 96)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait_frame.add_child(_portrait)

	var text_vbox := VBoxContainer.new()
	text_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vbox.add_theme_constant_override("separation", 6)
	hbox.add_child(text_vbox)

	var speaker_row := HBoxContainer.new()
	speaker_row.add_theme_constant_override("separation", 10)
	text_vbox.add_child(speaker_row)

	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 15)
	_speaker_label.add_theme_color_override("font_color", Color("#ffae52"))
	speaker_row.add_child(_speaker_label)

	_faction_label = Label.new()
	if _is_mobile_ui:
		_faction_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_faction_label.add_theme_font_size_override("font_size", 11)
	_faction_label.add_theme_color_override("font_color", Color("#4ecdc4"))
	speaker_row.add_child(_faction_label)

	if _is_mobile_ui:
		_mobile_close_btn = Button.new()
		_mobile_close_btn.name = "DialogueCloseButton"
		_mobile_close_btn.text = "[X] CLOSE"
		_mobile_close_btn.custom_minimum_size = Vector2(114, 48)
		_mobile_close_btn.focus_mode = Control.FOCUS_NONE
		_mobile_close_btn.add_theme_font_size_override("font_size", 13)
		ShadowUITheme.apply_button(_mobile_close_btn, Color("#ffd86b"), ShadowUITheme.PAL_BORDER_BRIGHT, ShadowUITheme.PAL_BORDER_PACK, 12, 6)
		_mobile_close_btn.pressed.connect(_on_mobile_close_pressed)
		speaker_row.add_child(_mobile_close_btn)

	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.custom_minimum_size = Vector2(0, 66)
	_body_label.add_theme_font_size_override("font_size", 14)
	_body_label.add_theme_color_override("font_color", Color("#e2ecf5"))
	text_vbox.add_child(_body_label)

	if _is_mobile_ui:
		_mobile_skip_btn = Button.new()
		_mobile_skip_btn.name = "DialogueContinueButton"
		_mobile_skip_btn.text = "CONTINUE  >>"
		_mobile_skip_btn.custom_minimum_size = Vector2(200, 48)
		_mobile_skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		_mobile_skip_btn.focus_mode = Control.FOCUS_NONE
		_mobile_skip_btn.visible = false
		_mobile_skip_btn.add_theme_font_size_override("font_size", 14)
		ShadowUITheme.apply_button(_mobile_skip_btn, Color("#b8ecee"), ShadowUITheme.PAL_BORDER_BRIGHT, ShadowUITheme.PAL_BORDER_PACK, 14, 8)
		_mobile_skip_btn.pressed.connect(_finish_typewriter)
		text_vbox.add_child(_mobile_skip_btn)

	_options_box = VBoxContainer.new()
	_options_box.add_theme_constant_override("separation", 6 if _is_mobile_ui else 4)
	text_vbox.add_child(_options_box)

	_hint_label = Label.new()
	_hint_label.add_theme_font_size_override("font_size", 10)
	_hint_label.add_theme_color_override("font_color", Color("#7b91ab"))
	text_vbox.add_child(_hint_label)
