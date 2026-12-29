class_name WingmanPDAUI
extends CanvasLayer

## "Wingman" handheld pixel-art overlay toggled by Tab or HUD PDA button:
## 6 Tabs: QUESTS, INTEL / LORE, INVENTORY, UPGRADES, CUSTOMIZE, GUIDE + CRT scanlines.

enum PDATab {
	QUESTS = 0,
	INTEL_LORE = 1,
	INVENTORY = 2,
	UPGRADES = 3,
	CUSTOMIZE = 4,
	GUIDE = 5
}

var _current_tab: int = PDATab.QUESTS
var _tab_buttons: Array[Button] = []
var _content_vbox: VBoxContainer
var _dim: ColorRect
var _panel: PanelContainer
var _is_mobile_ui: bool = false


func _ready() -> void:
	layer = 24
	visible = false
	add_to_group("wingman_pda")
	_is_mobile_ui = _detect_mobile_platform()
	PixelArtFactory.ensure_initialized()
	_build_ui()
	if _is_mobile_ui:
		var mrp := get_node_or_null("/root/MobileRuntimeProfile")
		if mrp != null and mrp.has_signal("safe_area_changed") and not mrp.is_connected("safe_area_changed", _on_safe_area_changed):
			mrp.connect("safe_area_changed", _on_safe_area_changed)
	GameState.inventory_changed.connect(_refresh)
	GameState.stats_changed.connect(_refresh)
	GameState.customization_changed.connect(_refresh)
	GameState.quest_updated.connect(func(_s: int, _t: String) -> void: _refresh())
	GameState.vance_quest_updated.connect(func(_s: int) -> void: _refresh())
	GameState.lore_unlocked.connect(func(_id: String) -> void: _refresh())
	GameState.station_built.connect(func(_id: String) -> void: _refresh())
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_signal("quests_changed"):
		qm.connect("quests_changed", _refresh)


func _detect_mobile_platform() -> bool:
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	return mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform"))


func _on_safe_area_changed(_margins: Dictionary) -> void:
	_sync_customize_preview_layout()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_pda"):
		if visible:
			close_pda()
			get_viewport().set_input_as_handled()
		elif not GameState.is_ui_open():
			open_pda()
			get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("ui_cancel"):
		close_pda()
		get_viewport().set_input_as_handled()


func open_pda(initial_tab: int = -1) -> void:
	if initial_tab >= 0 and initial_tab <= PDATab.GUIDE:
		_current_tab = initial_tab
	visible = true
	GameState.set_modal_open("pda", true)
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null and tm.has_method("notify_action_performed"):
		tm.call("notify_action_performed", "open_pda")
	_sync_customize_preview_layout()
	_refresh()
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "ui_chime", -6.5, 0.04)


func close_pda() -> void:
	visible = false
	GameState.set_modal_open("pda_customize", false)
	GameState.set_modal_open("pda", false)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "ui_click", -7.5, 0.05)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0.02, 0.03, 0.05, 0.68)
	root.add_child(_dim)

	_panel = PanelContainer.new()
	if _is_mobile_ui:
		ShadowUITheme.apply_panel(_panel, 1, 18, false, ShadowUITheme.PAL_BORDER_PACK)
	else:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.043, 0.063, 0.094, 0.94)
		style.border_color = Color("#4ecdc4")
		style.set_border_width_all(2)
		style.set_corner_radius_all(0)
		style.set_content_margin_all(16)
		_panel.add_theme_stylebox_override("panel", style)
	root.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_panel.add_child(vbox)

	# Subtle CRT scanline overlay inside the Wingman PDA panel ONLY
	var scan := TextureRect.new()
	scan.texture = PixelArtFactory.get_scanline_texture()
	scan.stretch_mode = TextureRect.STRETCH_TILE
	scan.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scan.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(scan)

	var top := HBoxContainer.new()
	vbox.add_child(top)

	var title := Label.new()
	title.text = "WINGMAN OS // PERSONAL DATA ASSISTANT"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color("#4ecdc4"))
	top.add_child(title)

	var close_btn := Button.new()
	close_btn.name = "PDACloseButton"
	close_btn.text = "[X] CLOSE" if _is_mobile_ui else "CLOSE [TAB]"
	close_btn.focus_mode = Control.FOCUS_NONE
	if _is_mobile_ui:
		close_btn.custom_minimum_size = Vector2(124, 48)
		close_btn.add_theme_font_size_override("font_size", 14)
		ShadowUITheme.apply_button(close_btn, Color("#ffd86b"), ShadowUITheme.PAL_BORDER_BRIGHT, ShadowUITheme.PAL_BORDER_PACK, 12, 6)
	close_btn.pressed.connect(close_pda)
	top.add_child(close_btn)

	var tabs_hbox := HBoxContainer.new()
	tabs_hbox.add_theme_constant_override("separation", 6 if _is_mobile_ui else 5)
	vbox.add_child(tabs_hbox)

	_tab_buttons.clear()
	var tab_names := ["QUESTS", "INTEL / LORE", "INVENTORY", "UPGRADES", "CUSTOMIZE", "GUIDE"]
	for i in range(tab_names.size()):
		var tbtn := Button.new()
		tbtn.name = "PDATab_%d" % i
		tbtn.text = tab_names[i]
		tbtn.focus_mode = Control.FOCUS_NONE
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if _is_mobile_ui:
			tbtn.custom_minimum_size = Vector2(0, 48)
			tbtn.add_theme_font_size_override("font_size", 12)
		else:
			tbtn.add_theme_font_size_override("font_size", 10)
		tbtn.pressed.connect(_select_tab.bind(i))
		tabs_hbox.add_child(tbtn)
		_tab_buttons.append(tbtn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_content_vbox = VBoxContainer.new()
	_content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_vbox.add_theme_constant_override("separation", 9)
	scroll.add_child(_content_vbox)


func _select_tab(tab_idx: int) -> void:
	_current_tab = tab_idx
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "ui_click", -7.5, 0.05)
	_sync_customize_preview_layout()
	_refresh()


func _sync_customize_preview_layout() -> void:
	var is_custom := (_current_tab == PDATab.CUSTOMIZE) and visible
	GameState.set_modal_open("pda_customize", is_custom)
	if _dim != null:
		_dim.color = Color(0.02, 0.03, 0.05, 0.14 if is_custom else 0.68)
	if _panel != null:
		var vp := get_viewport()
		var narrow := vp != null and vp.get_visible_rect().size.x < 860.0
		if _is_mobile_ui:
			var mrp := get_node_or_null("/root/MobileRuntimeProfile")
			var m: Dictionary = mrp.call("get_safe_margins") if (mrp != null and mrp.has_method("get_safe_margins")) else {}
			var ml := maxf(float(m.get("left", 0.0)), 18.0) + 16.0
			var mr := maxf(float(m.get("right", 0.0)), 18.0) + 16.0
			var mt := maxf(float(m.get("top", 0.0)), 10.0) + 12.0
			var mb := maxf(float(m.get("bottom", 0.0)), 14.0) + 12.0
			if is_custom and not narrow:
				_panel.anchor_left = 0.44
				_panel.anchor_top = 0.0
				_panel.anchor_right = 1.0
				_panel.anchor_bottom = 1.0
				_panel.offset_left = 0.0
				_panel.offset_right = -mr
				_panel.offset_top = mt
				_panel.offset_bottom = -mb
			else:
				_panel.anchor_left = 0.0
				_panel.anchor_top = 0.0
				_panel.anchor_right = 1.0
				_panel.anchor_bottom = 1.0
				_panel.offset_left = ml
				_panel.offset_right = -mr
				_panel.offset_top = mt
				_panel.offset_bottom = -mb
		elif is_custom:
			_panel.anchor_left = 0.06 if narrow else 0.48
			_panel.anchor_top = 0.05
			_panel.anchor_right = 0.96 if narrow else 0.98
			_panel.anchor_bottom = 0.95
			_panel.offset_left = 0.0
			_panel.offset_right = 0.0
			_panel.offset_top = 0.0
			_panel.offset_bottom = 0.0
		else:
			_panel.anchor_left = 0.04 if narrow else 0.12
			_panel.anchor_top = 0.05 if narrow else 0.07
			_panel.anchor_right = 0.96 if narrow else 0.88
			_panel.anchor_bottom = 0.95 if narrow else 0.93
			_panel.offset_left = 0.0
			_panel.offset_right = 0.0
			_panel.offset_top = 0.0
			_panel.offset_bottom = 0.0


func _refresh() -> void:
	if _content_vbox == null:
		return

	for i in range(_tab_buttons.size()):
		if _is_mobile_ui:
			var active_tab := (i == _current_tab)
			_tab_buttons[i].modulate = Color.WHITE
			ShadowUITheme.apply_button(
				_tab_buttons[i],
				Color("#b8ecee") if active_tab else ShadowUITheme.PAL_TEXT_MUTED,
				ShadowUITheme.PAL_BORDER_PRESSED if active_tab else ShadowUITheme.PAL_BORDER_BRIGHT,
				ShadowUITheme.PAL_BORDER_PACK if active_tab else ShadowUITheme.PAL_BORDER_MID,
				8, 6, active_tab
			)
		else:
			_tab_buttons[i].modulate = Color("#4ecdc4") if i == _current_tab else Color("#9ab0c7")

	for c in _content_vbox.get_children():
		_content_vbox.remove_child(c)
		c.queue_free()

	var qm := get_node_or_null("/root/QuestManager")

	match _current_tab:
		PDATab.QUESTS:
			_add_section("CURRENT MISSION OBJECTIVE", GameState.get_objective_text(), Color("#e8a848"))

			if qm != null:
				var main_text := ""
				for qid in qm.MAIN_QUEST_ORDER:
					var spec: Dictionary = qm.QUEST_SPECS[qid]
					var st := str(qm.call("get_quest_status", qid))
					var tag := "[DONE]" if st == "completed" else ("[ACTIVE]" if st == "active" else "[LOCKED]")
					var desc_txt := str(qm.call("get_quest_step_text", qid)) if st != "locked" else str(spec["summary"])
					if st == "locked" and qid == "act1_03_mara_decode" and qm.has_method("is_mara_relocated") and bool(qm.call("is_mara_relocated")):
						desc_txt = "Bring the Encrypted Relay Core to Dr. Mara at your Rooftop Safehouse (X=-7) to decrypt the Syndicate archive."
					var line := "%s %s — %s" % [tag, str(spec["title"]), desc_txt]
					main_text += line + ("\n   Reward: %s\n" % str(spec["reward_text"]))
				_add_section("ACT 1 CAMPAIGN // PROTOCOL BLACKOUT", main_text.strip_edges(), Color("#d4e1ef"))

				var act2_text := ""
				for qid2 in qm.ACT2_QUEST_ORDER:
					var spec2: Dictionary = qm.QUEST_SPECS[qid2]
					var st2 := str(qm.call("get_quest_status", qid2))
					var tag2 := "[DONE]" if st2 == "completed" else ("[ACTIVE]" if st2 == "active" else "[LOCKED]")
					var desc2 := str(qm.call("get_quest_step_text", qid2)) if st2 != "locked" else str(spec2["summary"])
					act2_text += "%s %s — %s\n   Reward: %s\n" % [tag2, str(spec2["title"]), desc2, str(spec2["reward_text"])]
				_add_section("ACT 2 CAMPAIGN // PROTOCOL LAZARUS (PORT SECTOR 07)", act2_text.strip_edges(), Color("#ffcf87"))

				var act3_text := ""
				for qid3 in qm.ACT3_QUEST_ORDER:
					var spec3: Dictionary = qm.QUEST_SPECS[qid3]
					var st3 := str(qm.call("get_quest_status", qid3))
					var tag3 := "[DONE]" if st3 == "completed" else ("[ACTIVE]" if st3 == "active" else "[LOCKED]")
					var desc3 := str(qm.call("get_quest_step_text", qid3)) if st3 != "locked" else str(spec3["summary"])
					act3_text += "%s %s — %s\n   Reward: %s\n" % [tag3, str(spec3["title"]), desc3, str(spec3["reward_text"])]
				var act3_hdr := "ACT 3 CAMPAIGN // PROTOCOL ZERO [COMPLETE]" if bool(qm.get("act3_completed")) else "ACT 3 CAMPAIGN // PROTOCOL ZERO (SYNDICATE SPIRE)"
				_add_section(act3_hdr, act3_text.strip_edges(), Color("#7af5ff"))

				var side_text := ""
				for sid in qm.SIDE_QUEST_ORDER:
					var sspec: Dictionary = qm.QUEST_SPECS[sid]
					var sst := str(qm.call("get_quest_status", sid))
					var stag := "[DONE]" if sst == "completed" else ("[ACTIVE]" if sst == "active" else "[AVAILABLE]")
					side_text += "%s %s (%s)\n   %s\n   Reward: %s\n" % [
						stag, str(sspec["title"]), str(sspec["giver"]),
						str(qm.call("get_quest_step_text", sid)), str(sspec["reward_text"])
					]
				_add_section("OPTIONAL SIDE CONTRACTS", side_text.strip_edges(), Color("#9fd8e8"))
				if qm.has_method("get_western_rumor_entry"):
					var rumor: Dictionary = qm.call("get_western_rumor_entry")
					_add_section(str(rumor.get("title", "RUMOR: WESTERN PERIMETER GATE (<- LEFT) — OLD HARVEST ROAD")), str(rumor.get("body", "")), Color("#ffcf78"))

		PDATab.INTEL_LORE:
			var total_lore := GameState.LORE_DATABASE.size()
			if GameState.unlocked_lore.is_empty():
				_add_section("INTEL ARCHIVE (0 / %d)" % total_lore, "Speak with Fixer Kael, Dr. Mara, Sora, Old Vance, or scan world terminals to decrypt Syndicate intel.", Color("#9ab0c7"))
			else:
				_add_section("DECRYPTED INTEL (%d / %d)" % [GameState.unlocked_lore.size(), total_lore], "Syndicate Protocol Blackout, Project Lazarus dossiers, and Sector Zero field logs.", Color("#4ecdc4"))
				for lid in GameState.unlocked_lore:
					var entry: Dictionary = GameState.LORE_DATABASE.get(lid, {})
					_add_section(str(entry.get("title", lid)), str(entry.get("body", "")), Color("#d4e1ef"))

		PDATab.INVENTORY:
			var has_core := qm != null and bool(qm.get("has_relay_core"))
			var core_decoded := qm != null and bool(qm.get("relay_core_decoded"))
			var has_key := qm != null and bool(qm.get("has_metro_keycard"))
			var gen_schem := qm != null and bool(qm.get("generator_schematics_unlocked"))
			var has_bb := qm != null and bool(qm.get("has_convoy_blackbox"))
			var has_cipher := qm != null and bool(qm.get("has_spire_cipher"))
			var bio_done := qm != null and bool(qm.get("spire_biolab_overridden"))
			var vex_done := GameState.lazarus_prime_defeated or (qm != null and bool(qm.get("lazarus_prime_defeated")))
			var act3_done := qm != null and bool(qm.get("act3_completed"))
			var parts_ct := int(qm.call("get_salvage_count")) if qm != null else 0
			var relays_ct := int(qm.call("get_relay_disabled_count")) if qm != null else 0
			var eden_purged := int(qm.call("get_eden_trespasser_count")) if qm != null else 0
			var eden_plinths := int(qm.call("get_eden_plinth_count")) if qm != null else 0
			var eden_done := qm != null and bool(qm.call("is_quest_completed", "side_eden_01_lost_garden"))

			var inv_text := (
				"Scrap Metal: %d\nCredits: %d\nData Chips: %d\nFusion Power Cells: %d\nField Med-Stims: %d / %d\n\n"
				+ "MISSION HARDWARE:\n"
				+ " - Encrypted Relay Core: %s\n"
				+ " - Safehouse Generator Schematics: %s\n"
				+ " - Metro Override Keycard: %s\n"
				+ " - Convoy Blackbox Routing Keys (Act 2): %s\n"
				+ " - Spire Access Cipher (Act 2): %s\n"
				+ " - Bio-Lab Security Override (Act 3): %s\n"
				+ " - Director Orlov // Lazarus Prime (Act 3): %s\n"
				+ " - Protocol Zero Finale (Act 3): %s\n"
				+ " - Outskirts Salvage Parts (Vance): %d / 3\n"
				+ " - Surveillance Relays Jammed (Sora): %d / 2\n"
				+ " - Verdant Sanctuary (Eden): %s\n\n"
				+ "Vitals: %d / %d HP   |   RAM: %.1f / %d"
			) % [
				GameState.scrap, GameState.credits, GameState.data_chips, GameState.power_cells,
				GameState.med_stims, GameState.max_med_stims,
				"DECODED" if core_decoded else ("CARRYING" if has_core else "NOT EXTRACTED"),
				"UNLOCKED" if gen_schem else "LOCKED",
				"ACQUIRED" if has_key else "LOCKED IN T-MART",
				"EXTRACTED" if has_bb else "BERTH 03 CONVOY (X=+185)",
				"ACQUIRED" if has_cipher else "PIERHEAD ARENA (X=+344)",
				"OVERRIDDEN" if bio_done else "NEURAL OVERRIDE CONSOLE (X=+206)",
				"NEUTRALIZED" if vex_done else "CRIMSON REACTOR CORE (X=+352)",
				("EXECUTED [%s]" % str(GameState.campaign_ending_choice).to_upper()) if act3_done else "LAZARUS MAINFRAME (X=+372)",
				parts_ct, relays_ct,
				"ALTAR ATTUNED (+25 MAX HP)" if eden_done else ("Purged %d/3 | Plinths %d/2" % [mini(3, eden_purged), mini(2, eden_plinths)]),
				int(GameState.hp), int(GameState.max_hp), GameState.ram, GameState.max_ram
			]
			_add_section("CARGO, KEY ITEMS & VITALS", inv_text, Color("#e2edf7"))

			var stim_btn := Button.new()
			stim_btn.text = "INJECT MED-STIM (+45 HP)"
			stim_btn.focus_mode = Control.FOCUS_NONE
			if _is_mobile_ui:
				stim_btn.custom_minimum_size = Vector2(0, 48)
				stim_btn.add_theme_font_size_override("font_size", 14)
				ShadowUITheme.apply_button(stim_btn, Color("#8ac6c8"), ShadowUITheme.PAL_BORDER_BRIGHT, ShadowUITheme.PAL_BORDER_MID, 14, 8)
			stim_btn.disabled = GameState.med_stims <= 0 or GameState.hp >= GameState.max_hp
			stim_btn.pressed.connect(func() -> void: GameState.use_med_stim())
			_content_vbox.add_child(stim_btn)

		PDATab.UPGRADES:
			var upg := ""
			upg += "Workbench Sidearm Calibration: Tier %d / 3 (+%d DMG)\n" % [GameState.sidearm_upgrade_level, GameState.sidearm_upgrade_level * 12]
			upg += "Workbench Mono-Blade Impact: Tier %d / 3 (+%d DMG)\n" % [GameState.melee_upgrade_level, GameState.melee_upgrade_level * 6]
			upg += "Workbench RAM Bus Expansion: Tier %d / 2 (+%d Max RAM)\n" % [GameState.workbench_ram_level, GameState.workbench_ram_level]
			upg += "Mono-Blade & Sidearm Mk.II: %s\n" % ("ONLINE (+10 Melee / +15 Sidearm)" if GameState.weapon_mk2_unlocked else "LOCKED (Workbench)")
			upg += "Ripperdoc Bio-Weave Frame: Tier %d / 2 (+%d Max HP)\n" % [GameState.ripperdoc_hp_level, GameState.ripperdoc_hp_level * 25]
			upg += "Ripperdoc Stim Bandolier: Tier %d / 2 (Cap %d)\n" % [GameState.ripperdoc_stim_cap_level, GameState.max_med_stims]
			upg += "Sora High-Caliber Rifling: %s\n" % ("ONLINE (+5 Melee / +15 Sidearm)" if GameState.sora_weapon_upgraded else "LOCKED (Sora's Shop)")
			upg += "Overclock RAM Cells (Sora): %d / 2\n" % GameState.sora_ram_level
			upg += "Ripperdoc Neural Splice: %s\n" % ("ONLINE (+25 HP, +1 RAM)" if GameState.ripperdoc_upgrade_unlocked else "LOCKED (Ripperdoc Rig)")
			upg += "Subdermal Plating (Mara): %s\n" % ("ONLINE (+30 Max HP)" if GameState.mara_plating_installed else "LOCKED (Dr. Mara)")
			upg += "Kerenzikov Reflexes (Mara): %s\n" % ("ONLINE (-25% Dodge CD)" if GameState.mara_reflex_installed else "LOCKED (Dr. Mara)")
			upg += "Synaptic Parry Amp (Mara): %s\n" % ("ONLINE (+35% Parry Window)" if GameState.mara_parry_installed else "LOCKED (Dr. Mara)")
			upg += "Sanctuary Vitality Blessing (Eden): %s\n\n" % ("ONLINE (+25 Permanent Max HP)" if GameState.sanctuary_blessing_granted else "DORMANT (Verdant Sanctuary Altar)")
			upg += "SAFEHOUSE HUB STATUS:\n"
			for sid in ["power_generator", "workbench", "ripperdoc_rig", "defense_turret"]:
				var spec: Dictionary = GameState.STATION_SPECS[sid]
				var built: bool = GameState.stations.get(sid, false)
				upg += " - %s: %s\n" % [str(spec["name"]), "ONLINE" if built else "NOT BUILT"]
			_add_section("CYBERWARE & SAFEHOUSE", upg, Color("#d4e1ef"))

		PDATab.CUSTOMIZE:
			CustomizePanel.populate_into(_content_vbox)

		PDATab.GUIDE:
			var guide := ControlsGuidePanel.new()
			guide.name = "PDAControlsGuidePanel"
			_content_vbox.add_child(guide)


func _add_section(heading: String, body: String, body_col: Color) -> void:
	var card := PanelContainer.new()
	if _is_mobile_ui:
		ShadowUITheme.apply_panel(card, 2, 14, true, ShadowUITheme.PAL_BORDER_MID)
	else:
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.06, 0.09, 0.13, 0.88)
		s.border_color = Color("#283a4f")
		s.set_border_width_all(2)
		s.set_corner_radius_all(0)
		s.set_content_margin_all(12)
		card.add_theme_stylebox_override("panel", s)
	_content_vbox.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)

	var h := Label.new()
	h.text = heading
	h.add_theme_font_size_override("font_size", 14)
	h.add_theme_color_override("font_color", Color("#e8a848"))
	v.add_child(h)

	var b := Label.new()
	b.text = body
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", body_col)
	v.add_child(b)
