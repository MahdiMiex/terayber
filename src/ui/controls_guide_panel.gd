class_name ControlsGuidePanel
extends VBoxContainer

## Reusable retro-pixel Controls & Combat Field Guide mounted inside both
## PauseMenuUI ("CONTROLS / GUIDE") and WingmanPDAUI ("GUIDE" tab).
## Reads live bindings directly from Godot's InputMap so key labels stay accurate.

var resolved_bindings: Dictionary = {}


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	rebuild_content()


func refresh_bindings() -> void:
	rebuild_content()


static func format_input_event(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var kev := ev as InputEventKey
		var code: Key = kev.physical_keycode if kev.physical_keycode != KEY_NONE else kev.keycode
		if code == KEY_NONE:
			return ""
		var raw := OS.get_keycode_string(code)
		match raw:
			"Escape":
				return "ESC"
			"Shift":
				return "SHIFT"
			"Ctrl", "Control":
				return "CTRL"
			"Tab":
				return "TAB"
			"Space":
				return "SPACE"
			"Enter", "Kp Enter":
				return "ENTER"
			"Left":
				return "LEFT"
			"Right":
				return "RIGHT"
			"Up":
				return "UP"
			"Down":
				return "DOWN"
			_:
				return raw.to_upper()
	if ev is InputEventMouseButton:
		var mev := ev as InputEventMouseButton
		match mev.button_index:
			MOUSE_BUTTON_LEFT:
				return "LMB"
			MOUSE_BUTTON_RIGHT:
				return "RMB"
			MOUSE_BUTTON_MIDDLE:
				return "MMB"
			_:
				return "M%d" % int(mev.button_index)
	if ev is InputEventJoypadButton:
		return "BTN %d" % int((ev as InputEventJoypadButton).button_index)
	return ""


static func get_action_keys_list(action_name: String) -> Array[String]:
	var result: Array[String] = []
	if not InputMap.has_action(action_name):
		return result
	for ev in InputMap.action_get_events(action_name):
		var lbl := format_input_event(ev)
		if not lbl.is_empty() and not result.has(lbl):
			result.append(lbl)
	return result


static func get_action_keys_label(action_name: String, fallback: String = "UNBOUND") -> String:
	var keys := get_action_keys_list(action_name)
	if keys.is_empty():
		return fallback
	return " / ".join(keys)


static func get_primary_key_label(action_name: String, fallback: String = "?") -> String:
	var keys := get_action_keys_list(action_name)
	if keys.is_empty():
		return fallback
	return keys[0]


static func get_paired_keys_label(action_a: String, action_b: String, fallback: String = "A / D") -> String:
	var ka := get_action_keys_list(action_a)
	var kb := get_action_keys_list(action_b)
	if ka.is_empty() and kb.is_empty():
		return fallback
	var p1 := "%s / %s" % [ka[0] if not ka.is_empty() else "?", kb[0] if not kb.is_empty() else "?"]
	if ka.size() > 1 and kb.size() > 1:
		return "%s  (%s / %s)" % [p1, ka[1], kb[1]]
	return p1


func rebuild_content() -> void:
	PixelArtFactory.ensure_initialized()
	for c in get_children():
		remove_child(c)
		c.queue_free()

	var move_lr := get_paired_keys_label("move_left", "move_right", "A / D")
	var depth_ud := "%s / %s" % [get_primary_key_label("move_depth_in", "W"), get_primary_key_label("move_depth_out", "S")]
	var jump_k := get_action_keys_label("jump", "SPACE")
	var interact_k := get_action_keys_label("interact", "E")
	var hack_k := get_action_keys_label("hack", "Q")
	var pda_k := get_action_keys_label("toggle_pda", "TAB")
	var pause_k := get_primary_key_label("ui_cancel", "ESC")
	var cam_k := get_action_keys_label("toggle_camera_zoom", "V")

	var attack_k := get_action_keys_label("attack", "LMB / J")
	var parry_k := get_action_keys_label("parry", "RMB / K")
	var dodge_k := get_action_keys_label("dodge", "SHIFT / L")
	var shoot_k := get_action_keys_label("shoot", "F / MMB")
	var assist_k := get_action_keys_label("companion_assist", "C")
	var heal_k := get_action_keys_label("heal", "[%s] PDA > INV" % get_primary_key_label("toggle_pda", "TAB"))

	resolved_bindings = {
		"move_lr": move_lr,
		"jump_climb": "%s / %s" % [jump_k, depth_ud],
		"interact": interact_k,
		"hack": hack_k,
		"toggle_pda": pda_k,
		"pause": pause_k,
		"camera": cam_k,
		"attack": attack_k,
		"parry": parry_k,
		"dodge": dodge_k,
		"shoot": shoot_k,
		"companion_assist": assist_k,
		"heal": heal_k,
	}

	# --- SECTION 1: MOVEMENT & EXPLORATION ---
	var move_vbox := _add_section_card("MOVEMENT & EXPLORATION", Color("#4ecdc4"))
	_add_key_row(move_vbox, move_lr, "Move Left / Right along streets, rooftops & interiors", Color("#79e8df"))
	_add_key_row(move_vbox, "%s  |  %s" % [jump_k, depth_ud], "Jump gaps, shift depth lane & climb ladders / bunker hatches", Color("#79e8df"))
	_add_key_row(move_vbox, "F / RMB / AIR SPACE", "Grapple-Swing — Latch onto harbor crane hooks, pump with A/D & launch across booms", Color("#64f2ff"))
	_add_key_row(move_vbox, interact_k, "Interact — doors, NPCs, Safehouse crafting pads, Metro & dumpsters", Color("#ffd86b"))
	_add_key_row(move_vbox, hack_k, "Hack — override Syndicate relays, gates, searchlights & stun drones (RAM)", Color("#4ecdc4"))
	_add_key_row(move_vbox, pda_k, "Open Wingman PDA — Quests, Intel/Lore, Inventory, Upgrades & Guide", Color("#a8d4e6"))
	_add_key_row(move_vbox, "%s  |  %s" % [pause_k, cam_k], "Pause Menu / Guide  ·  Cycle Camera Framing [%s]" % cam_k, Color("#9ab0c7"))

	# --- SECTION 2: COMBAT & SURVIVAL (REPLACED-STYLE RHYTHM) ---
	var combat_vbox := _add_section_card("COMBAT & SURVIVAL // REPLACED-STYLE RHYTHM", Color("#e8a848"))
	_add_key_row(combat_vbox, attack_k, "Melee Attack — 3-hit combo with automatic magnetic lunge in close range (+20% Sidearm)", Color("#eaf3fc"))

	# Prominent GOLD 3-Bolt Counter-Parry callout
	_add_telegraph_callout(
		combat_vbox,
		PixelArtFactory.get_icon_yellow_bolt(),
		"COUNTER-PARRY  [%s]" % parry_k,
		"GOLD 3-Bolt Telegraph = Press Parry [%s] to stagger & counter! (+40%% Sidearm)" % parry_k,
		Color("#ffd86b"),
		Color(0.14, 0.11, 0.035, 0.92)
	)

	# Prominent RED 3-Bolt Action Dive-Dodge callout
	_add_telegraph_callout(
		combat_vbox,
		PixelArtFactory.get_icon_red_bolt(),
		"ACTION DIVE-DODGE  [%s]" % dodge_k,
		"RED 3-Bolt Telegraph = Unblockable! Dive-Dodge [%s] through with i-frames! (+35%% Sidearm)" % dodge_k,
		Color("#ff5266"),
		Color(0.16, 0.04, 0.055, 0.92)
	)

	_add_key_row(combat_vbox, shoot_k, "Sidearm Fire — Unleash charged sidearm shot / point-blank finisher at 100%", Color("#ffe066"))
	_add_key_row(combat_vbox, assist_k, "Companion Assist (Kairo) — Trigger Blitz Disruptor Dash to break enemy guard & stagger (10s CD)", Color("#ffbe48"))
	_add_key_row(combat_vbox, heal_k, "Med-Stim Heal — Inject Med-Stim (+45 HP) via PDA Inventory or Safehouse Medbay", Color("#ff7a88"))

	# Compact 1-line Safehouse Crafting note
	var craft_card := PanelContainer.new()
	craft_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cstyle := StyleBoxFlat.new()
	cstyle.bg_color = Color(0.05, 0.085, 0.115, 0.92)
	cstyle.border_color = Color("#3a6978")
	cstyle.set_border_width_all(1)
	cstyle.set_corner_radius_all(0)
	cstyle.content_margin_left = 10
	cstyle.content_margin_right = 10
	cstyle.content_margin_top = 6
	cstyle.content_margin_bottom = 6
	craft_card.add_theme_stylebox_override("panel", cstyle)
	combat_vbox.add_child(craft_card)

	var craft_lbl := Label.new()
	craft_lbl.text = "SAFEHOUSE CRAFTING: Spend Scrap, Data Chips & Power Cells at Rooftop Pads to unlock permanent Weapon, RAM & HP upgrades."
	craft_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	craft_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_lbl.add_theme_font_size_override("font_size", 10)
	craft_lbl.add_theme_color_override("font_color", Color("#b8dce8"))
	craft_card.add_child(craft_lbl)


func _is_mobile_ui() -> bool:
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	return mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform"))


func _add_section_card(title_text: String, accent: Color) -> VBoxContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _is_mobile_ui():
		ShadowUITheme.apply_panel(card, 2, 12, true, ShadowUITheme.PAL_BORDER_MID)
	else:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.048, 0.072, 0.11, 0.92)
		style.border_color = Color("#283b50")
		style.border_width_left = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		style.border_width_top = 2
		style.set_corner_radius_all(0)
		style.set_content_margin_all(10)
		card.add_theme_stylebox_override("panel", style)
	add_child(card)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var header := Label.new()
	header.text = title_text
	header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_theme_font_size_override("font_size", 12)
	header.add_theme_color_override("font_color", accent)
	vbox.add_child(header)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 1)
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.color = accent * Color(1.0, 1.0, 1.0, 0.45)
	vbox.add_child(rule)

	return vbox


func _add_key_row(parent: VBoxContainer, key_text: String, desc_text: String, badge_col: Color) -> void:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)

	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(174, 24)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _is_mobile_ui():
		badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		badge.add_theme_stylebox_override("panel", ShadowUITheme.get_compact_frame_style(ShadowUITheme.PAL_BG_BTN_NORMAL, ShadowUITheme.PAL_BORDER_MID, 8, 4, 1, 0))
	else:
		var bstyle := StyleBoxFlat.new()
		bstyle.bg_color = Color(0.07, 0.105, 0.155, 0.96)
		bstyle.border_color = badge_col * Color(0.75, 0.75, 0.75, 1.0)
		bstyle.set_border_width_all(1)
		bstyle.set_corner_radius_all(0)
		bstyle.content_margin_left = 6
		bstyle.content_margin_right = 6
		bstyle.content_margin_top = 3
		bstyle.content_margin_bottom = 3
		badge.add_theme_stylebox_override("panel", bstyle)
	row.add_child(badge)

	var klbl := Label.new()
	klbl.text = key_text
	klbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	klbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	klbl.add_theme_font_size_override("font_size", 10)
	klbl.add_theme_color_override("font_color", badge_col)
	badge.add_child(klbl)

	var dlbl := Label.new()
	dlbl.text = desc_text
	dlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlbl.add_theme_font_size_override("font_size", 11)
	dlbl.add_theme_color_override("font_color", Color("#d7e4f2"))
	row.add_child(dlbl)


func _add_telegraph_callout(
	parent: VBoxContainer,
	icon_tex: Texture2D,
	badge_title: String,
	body_text: String,
	accent: Color,
	bg_col: Color
) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = bg_col
	style.border_color = accent
	style.set_border_width_all(2)
	style.set_corner_radius_all(0)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)

	var hbox := HBoxContainer.new()
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_theme_constant_override("separation", 10)
	card.add_child(hbox)

	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(36, 36)
	icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var istyle := StyleBoxFlat.new()
	istyle.bg_color = Color(0.03, 0.04, 0.06, 0.92)
	istyle.border_color = accent
	istyle.set_border_width_all(1)
	istyle.set_corner_radius_all(0)
	istyle.set_content_margin_all(3)
	icon_frame.add_theme_stylebox_override("panel", istyle)
	hbox.add_child(icon_frame)

	if icon_tex != null:
		var tr := TextureRect.new()
		tr.texture = icon_tex
		tr.custom_minimum_size = Vector2(26, 26)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_frame.add_child(tr)

	var text_vbox := VBoxContainer.new()
	text_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vbox.add_theme_constant_override("separation", 2)
	hbox.add_child(text_vbox)

	var title_lbl := Label.new()
	title_lbl.text = badge_title
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 11)
	title_lbl.add_theme_color_override("font_color", accent)
	text_vbox.add_child(title_lbl)

	var body_lbl := Label.new()
	body_lbl.text = body_text
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_lbl.add_theme_font_size_override("font_size", 11)
	body_lbl.add_theme_color_override("font_color", Color("#f3f7fc"))
	text_vbox.add_child(body_lbl)
