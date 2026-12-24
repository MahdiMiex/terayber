class_name EndingOverlayUI
extends CanvasLayer

## Retro-Pixel Campaign Complete & Epilogue Overlay for SECTOR ZERO (Act 3 Finale).
## Displays the chosen Protocol Zero outcome ("broadcast" vs "purge"), full campaign stats,
## prestige "lazarus_ghost" Wardrobe tint unlock callout, scrolling retro credits footer,
## and two clean actions: CONTINUE FREE ROAM (returns safely to Sector 04 Safehouse) or MAIN MENU.

signal continue_free_roam_requested
signal main_menu_requested

var _badge_label: Label
var _title_label: Label
var _epilogue_label: Label
var _stats_label: Label
var _unlock_label: Label
var _credits_clip: Control
var _credits_label: Label
var _credits_scroll_x: float = 0.0
var _active_choice: String = "broadcast"
var _is_mobile_ui: bool = false

const CREDITS_LINE: String = "SECTOR ZERO  //  A CYBERPUNK 2.5D ACTION-RPG   •   ACT 1: PROTOCOL BLACKOUT   •   ACT 2: PROTOCOL LAZARUS   •   ACT 3: PROTOCOL ZERO   •   SYNDICATE SPIRE & BIO-LAB   •   THANK YOU FOR PLAYING SECTOR ZERO!   •   "


func _ready() -> void:
	layer = 35
	visible = false
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	_is_mobile_ui = mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform"))
	_build_ui()


func _process(delta: float) -> void:
	if not visible or _credits_label == null or _credits_clip == null:
		return
	var clip_w := maxf(200.0, _credits_clip.size.x)
	var text_w := maxf(480.0, _credits_label.size.x)
	_credits_scroll_x -= 64.0 * delta
	if _credits_scroll_x < -text_w:
		_credits_scroll_x = clip_w
	_credits_label.position.x = _credits_scroll_x


func open_ending(choice: String = "broadcast") -> void:
	_active_choice = "purge" if choice.to_lower() == "purge" else "broadcast"
	_refresh_content()
	visible = true
	GameState.set_modal_open("ending_overlay", true)
	if _credits_clip != null:
		_credits_scroll_x = maxf(320.0, _credits_clip.size.x * 0.45)


func close_ending() -> void:
	visible = false
	GameState.set_modal_open("ending_overlay", false)


func get_active_choice() -> String:
	return _active_choice


func _refresh_content() -> void:
	var stats := GameState.get_campaign_stats()
	var is_broadcast := (_active_choice == "broadcast")
	if _badge_label != null:
		_badge_label.text = "[ ACT 3 COMPLETE  //  PROTOCOL ZERO EXECUTED ]"
	if _title_label != null:
		_title_label.text = "ENDING A // BROADCAST THE TRUTH" if is_broadcast else "ENDING B // PURGE THE GRID"
		_title_label.add_theme_color_override("font_color", Color("#64f4ff") if is_broadcast else Color("#ffae52"))
	if _epilogue_label != null:
		if is_broadcast:
			_epilogue_label.text = (
				"You routed the Lazarus Mainframe archive through every orbital relay above Sector Zero. "
				+ "Within minutes, Project Lazarus's neural harvest logs flooded public feeds from Outskirts Highway "
				+ "to District 07. Syndicate command collapsed under citywide uprising, Dr. Mara's clinics opened under "
				+ "daylight for the first time in years, and Sector 04 finally breathes free."
			)
		else:
			_epilogue_label.text = (
				"You triggered a cascading hard-wipe across the Lazarus Mainframe Core, incinerating every neural blueprint, "
				+ "biometric registry, and Syndicate tracking ledger in one surgical surge. Without its control spine, "
				+ "SpireCorp's grip shattered overnight — leaving Broker Nyx and the underground to rebuild while you "
				+ "vanish off-grid as a ghost in the neon rain."
			)
	if _stats_label != null:
		_stats_label.text = (
			"QUESTS COMPLETED: %d / %d     |     CREDITS: %d     |     SCRAP: %d\n"
			+ "UPGRADES INSTALLED: %d     |     SAFEHOUSE STATIONS: %d / %d     |     INTEL ARCHIVES: %d / %d"
		) % [
			int(stats.get("quests_completed", 0)),
			int(stats.get("quests_total", 13)),
			int(stats.get("credits", GameState.credits)),
			int(stats.get("scrap", GameState.scrap)),
			int(stats.get("upgrades_built", 0)),
			int(stats.get("stations_built", 0)),
			int(stats.get("stations_total", 4)),
			int(stats.get("lore_collected", 0)),
			int(stats.get("lore_total", 20))
		]
	if _unlock_label != null:
		_unlock_label.text = "PRESTIGE UNLOCK: 'LAZARUS GHOST' (WHITE-CYAN SCI-FI) JACKET TINT ADDED TO WARDROBE / PDA"


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.018, 0.026, 0.042, 0.88)
	root.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "EndingPanel"
	panel.custom_minimum_size = Vector2(780, 490)
	if _is_mobile_ui:
		ShadowUITheme.apply_panel(panel, 1, 24, false, ShadowUITheme.PAL_BORDER_PACK)
	else:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.036, 0.052, 0.082, 0.96)
		style.border_color = Color("#58eef8")
		style.set_border_width_all(2)
		style.set_corner_radius_all(0)
		style.set_content_margin_all(24)
		panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	_badge_label = Label.new()
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_label.add_theme_font_size_override("font_size", 12)
	_badge_label.add_theme_color_override("font_color", Color("#ffd86b"))
	vbox.add_child(_badge_label)

	var header := Label.new()
	header.text = "SECTOR ZERO // CAMPAIGN COMPLETE"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 28)
	header.add_theme_color_override("font_color", Color("#eef7ff"))
	vbox.add_child(header)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 17)
	vbox.add_child(_title_label)

	var div1 := ColorRect.new()
	div1.custom_minimum_size = Vector2(0, 2)
	div1.color = Color("#28465c")
	vbox.add_child(div1)

	var epi_card := _make_subcard(Color("#2b4b60"))
	vbox.add_child(epi_card)
	_epilogue_label = Label.new()
	_epilogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_epilogue_label.add_theme_font_size_override("font_size", 14)
	_epilogue_label.add_theme_color_override("font_color", Color("#dceaf5"))
	epi_card.add_child(_epilogue_label)

	var stats_card := _make_subcard(Color("#3a4e63"))
	vbox.add_child(stats_card)
	_stats_label = Label.new()
	_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_label.add_theme_font_size_override("font_size", 12)
	_stats_label.add_theme_color_override("font_color", Color("#b8d4e8"))
	stats_card.add_child(_stats_label)

	var unlock_card := _make_subcard(Color("#48dce8"))
	vbox.add_child(unlock_card)
	_unlock_label = Label.new()
	_unlock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_unlock_label.add_theme_font_size_override("font_size", 12)
	_unlock_label.add_theme_color_override("font_color", Color("#80faff"))
	unlock_card.add_child(_unlock_label)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 18)
	vbox.add_child(btn_row)

	var roam_btn := _make_action_button("CONTINUE FREE ROAM", Color("#4ecdc4"))
	roam_btn.name = "ContinueFreeRoamButton"
	roam_btn.pressed.connect(func() -> void:
		close_ending()
		continue_free_roam_requested.emit()
	)
	btn_row.add_child(roam_btn)

	var menu_btn := _make_action_button("MAIN MENU", Color("#e8a848"))
	menu_btn.name = "EndingMainMenuButton"
	menu_btn.pressed.connect(func() -> void:
		close_ending()
		main_menu_requested.emit()
	)
	btn_row.add_child(menu_btn)

	# Sleek scrolling retro credits footer strip
	var credits_frame := _make_subcard(Color("#203445"))
	credits_frame.custom_minimum_size = Vector2(0, 34)
	vbox.add_child(credits_frame)

	_credits_clip = Control.new()
	_credits_clip.clip_contents = true
	_credits_clip.custom_minimum_size = Vector2(0, 20)
	_credits_clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credits_frame.add_child(_credits_clip)

	_credits_label = Label.new()
	_credits_label.text = CREDITS_LINE + CREDITS_LINE
	_credits_label.add_theme_font_size_override("font_size", 11)
	_credits_label.add_theme_color_override("font_color", Color("#7cb4cc"))
	_credits_clip.add_child(_credits_label)


func _make_subcard(border_col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	if _is_mobile_ui:
		ShadowUITheme.apply_compact_panel(p, 10, ShadowUITheme.PAL_BORDER_MID, ShadowUITheme.PAL_BG_DARK, 2)
	else:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.055, 0.080, 0.118, 0.90)
		s.border_color = border_col
		s.set_border_width_all(1)
		s.set_corner_radius_all(0)
		s.set_content_margin_all(10)
		p.add_theme_stylebox_override("panel", s)
	return p


func _make_action_button(label_text: String, accent: Color) -> Button:
	var btn := Button.new()
	btn.text = "[ %s ]" % label_text
	btn.custom_minimum_size = Vector2(270, 50) if _is_mobile_ui else Vector2(260, 42)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 14)
	if _is_mobile_ui:
		ShadowUITheme.apply_button(btn, accent, ShadowUITheme.PAL_BORDER_BRIGHT, ShadowUITheme.PAL_BORDER_PACK, 14, 8)
	else:
		btn.add_theme_color_override("font_color", accent)
		var n := StyleBoxFlat.new()
		n.bg_color = Color(0.07, 0.105, 0.155, 0.95)
		n.border_color = accent.darkened(0.25)
		n.set_border_width_all(2)
		n.set_corner_radius_all(0)
		btn.add_theme_stylebox_override("normal", n)
		var h := n.duplicate() as StyleBoxFlat
		h.bg_color = Color(0.11, 0.17, 0.24, 0.98)
		h.border_color = accent
		btn.add_theme_stylebox_override("hover", h)
		btn.add_theme_stylebox_override("pressed", h)
	return btn
