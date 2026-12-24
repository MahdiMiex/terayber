class_name CustomizePanel
extends RefCounted

## Reusable pixel-styled customization builder shared between Rooftop Wardrobe
## and Wingman PDA's CUSTOMIZE tab (zero duplicated swatch/toggle logic).


static func _is_mobile_platform() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return false
	var mrp := tree.root.get_node_or_null("MobileRuntimeProfile")
	return mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform"))


static func populate_into(container: VBoxContainer) -> void:
	if container == null:
		return
	for c in container.get_children():
		container.remove_child(c)
		c.queue_free()

	_add_archetype_section(container)

	_add_category_section(
		container,
		"COAT / JACKET PALETTE",
		"jacket",
		GameState.JACKET_ORDER,
		GameState.JACKET_PRESETS,
		GameState.jacket_preset,
		func(pid: String) -> void: GameState.set_jacket_preset(pid)
	)
	_add_category_section(
		container,
		"HAT / HAIR PALETTE",
		"hair",
		GameState.HAIR_ORDER,
		GameState.HAIR_PRESETS,
		GameState.hair_preset,
		func(pid: String) -> void: GameState.set_hair_preset(pid)
	)
	_add_category_section(
		container,
		"BANDANA / BOOTS TRIM",
		"trim",
		GameState.TRIM_ORDER,
		GameState.TRIM_PRESETS,
		GameState.trim_preset,
		func(pid: String) -> void: GameState.set_trim_preset(pid)
	)
	_add_glow_section(container)
	_add_companion_drone_section(container)


static func _add_archetype_section(container: VBoxContainer) -> void:
	var card := _make_card()
	container.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var lbl := Label.new()
	lbl.text = "PLAYABLE OPERATIVE // ARCHETYPE"
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color("#4ecdc4"))
	vbox.add_child(lbl)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	vbox.add_child(hbox)

	for arch_id in GameState.ARCHETYPE_ORDER:
		var spec: Dictionary = GameState.ARCHETYPES[arch_id]
		var is_active := (arch_id == GameState.player_archetype)
		var btn := Button.new()
		btn.name = "SelectOperative_%s" % arch_id.to_upper()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 48 if _is_mobile_platform() else 38)
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = "%s (%s)" % [str(spec["name"]), str(spec["subtitle"])]
		btn.add_theme_font_size_override("font_size", 12)
		_style_swatch_button(btn, spec["accent"] as Color, is_active, true)
		btn.pressed.connect(func() -> void: GameState.set_player_archetype(arch_id))
		hbox.add_child(btn)


static func _add_category_section(
	container: VBoxContainer,
	title: String,
	category: String,
	order: Array[String],
	presets: Dictionary,
	active_id: String,
	on_select: Callable
) -> void:
	var card := _make_card()
	container.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color("#e8a848"))
	vbox.add_child(lbl)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(grid)

	for pid in order:
		var spec: Dictionary = presets[pid]
		var unlocked := GameState.is_palette_unlocked(category, pid)
		var is_active := (pid == active_id)

		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 48 if _is_mobile_platform() else 32)
		btn.focus_mode = Control.FOCUS_NONE
		btn.disabled = not unlocked
		var unlock_tag := str(spec.get("unlock_tag", "SORA SHOP"))
		btn.text = str(spec["name"]) if unlocked else ("%s [%s]" % [str(spec["name"]), unlock_tag])
		btn.add_theme_font_size_override("font_size", 11)
		_style_swatch_button(btn, spec["primary"] as Color, is_active, unlocked)
		if unlocked:
			btn.pressed.connect(func() -> void: on_select.call(pid))
		grid.add_child(btn)


static func _add_glow_section(container: VBoxContainer) -> void:
	var card := _make_card()
	container.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var lbl := Label.new()
	lbl.text = "SIDEARM TRACER & HACK GLOW"
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color("#4ecdc4"))
	vbox.add_child(lbl)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	vbox.add_child(hbox)

	for pid in GameState.GLOW_ORDER:
		var spec: Dictionary = GameState.GLOW_PRESETS[pid]
		var is_active := (pid == GameState.glow_preset)
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 48 if _is_mobile_platform() else 32)
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = str(spec["name"])
		btn.add_theme_font_size_override("font_size", 11)
		_style_swatch_button(btn, spec["color"] as Color, is_active, true)
		btn.pressed.connect(func() -> void: GameState.set_glow_preset(pid))
		hbox.add_child(btn)


static func _add_companion_drone_section(container: VBoxContainer) -> void:
	var card := _make_card()
	container.add_child(card)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	card.add_child(hbox)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(info)

	var title := Label.new()
	title.text = "COMPANION MINI-DRONE"
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color("#e8a848"))
	info.add_child(title)

	var desc := Label.new()
	desc.text = "Deploys a tiny hovering pixel scout behind your shoulder matching your glow color."
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 11)
	desc.add_theme_color_override("font_color", Color("#9ab0c7"))
	info.add_child(desc)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(138, 48) if _is_mobile_platform() else Vector2(118, 36)
	btn.focus_mode = Control.FOCUS_NONE
	var enabled := GameState.companion_drone_enabled
	btn.text = "ACTIVE: ON" if enabled else "ACTIVE: OFF"
	_style_swatch_button(btn, Color("#4ecdc4") if enabled else Color("#5c6d82"), enabled, true)
	btn.pressed.connect(func() -> void: GameState.set_companion_drone_enabled(not GameState.companion_drone_enabled))
	hbox.add_child(btn)


static func _make_card() -> PanelContainer:
	var p := PanelContainer.new()
	if _is_mobile_platform():
		ShadowUITheme.apply_panel(p, 2, 12, true, ShadowUITheme.PAL_BORDER_MID)
	else:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.055, 0.082, 0.122, 0.90)
		s.border_color = Color("#283a4f")
		s.set_border_width_all(2)
		s.set_corner_radius_all(0)
		s.set_content_margin_all(9)
		p.add_theme_stylebox_override("panel", s)
	return p


static func _style_swatch_button(btn: Button, swatch: Color, active: bool, unlocked: bool) -> void:
	if _is_mobile_platform():
		var text_col := Color("#ffffff") if active else (ShadowUITheme.PAL_TEXT_MAIN if unlocked else ShadowUITheme.PAL_TEXT_DIM)
		ShadowUITheme.apply_button(
			btn,
			text_col,
			ShadowUITheme.PAL_BORDER_PRESSED if active else ShadowUITheme.PAL_BORDER_BRIGHT,
			ShadowUITheme.PAL_BORDER_PACK if active else ShadowUITheme.PAL_BORDER_MID,
			22, 6, active
		)
		var chip := ColorRect.new()
		chip.name = "SwatchChip"
		chip.color = swatch if unlocked else swatch.darkened(0.55)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.anchor_left = 0.0
		chip.anchor_right = 0.0
		chip.anchor_top = 0.22
		chip.anchor_bottom = 0.78
		chip.offset_left = 8.0
		chip.offset_right = 16.0
		btn.add_child(chip)
		return
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.09, 0.13, 0.19, 0.95) if active else Color(0.06, 0.09, 0.13, 0.90)
	n.border_color = Color("#ffffff") if active else (swatch.darkened(0.15) if unlocked else Color("#2a323d"))
	n.set_border_width_all(2 if not active else 3)
	n.border_width_left = 12
	n.set_corner_radius_all(0)
	n.set_content_margin_all(5)
	btn.add_theme_stylebox_override("normal", n)

	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.13, 0.18, 0.26, 0.98)
	h.border_color = swatch
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", h)

	var text_col := Color("#ffffff") if active else (Color("#dbe8f5") if unlocked else Color("#66768a"))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color("#66768a"))
