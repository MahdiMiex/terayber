class_name DialogueDatabase
extends RefCounted

## Central branching dialogue, shop, cyberware, and side-quest database
## for Fixer Kael, Vendor Sora, Dr. Mara, Old Vance, and Ambient Citizens.


static func get_node_payload(npc_id: String, node_id: String = "root", opts: Dictionary = {}) -> Dictionary:
	match npc_id:
		"kael":
			return _get_kael_node(node_id)
		"sora":
			return _get_sora_node(node_id)
		"mara", "vex":
			return _get_mara_node(node_id)
		"vance":
			return _get_vance_node(node_id)
		_:
			return _get_citizen_node(opts)


static func execute_action(npc_id: String, action: String, opts: Dictionary = {}) -> Dictionary:
	match action:
		"close":
			return {"close": true}

		# --- FIXER KAEL ACTIONS ---
		"accept_quest":
			GameState.advance_quest(GameState.QuestStage.RECOVER_POWER_CELL)
			GameState.unlock_lore("lore_kael_brief")
			return {"close": true}
		"complete_kael_quest":
			GameState.add_loot(15, 1, 0, 1)
			GameState.advance_quest(GameState.QuestStage.COMPLETED)
			GameState.push_notification("BLACKOUT PROTOCOL COMPLETE (+15 SCRAP, +1 CHIP, +1 STIM)")
			return {"close": false, "follow_up": _get_kael_node("root")}

		# --- SORA SHOP ACTIONS ---
		"buy_stim":
			if GameState.scrap >= 8:
				GameState.scrap -= 8
				GameState.med_stims += 1
				GameState.inventory_changed.emit()
				GameState.push_notification("PURCHASED MED-STIM (+1)")
			return {"close": false, "follow_up": _get_sora_node("shop_gear")}
		"buy_ram":
			if GameState.sora_ram_level < 2 and GameState.scrap >= 18 and GameState.data_chips >= 1:
				GameState.scrap -= 18
				GameState.data_chips -= 1
				GameState.sora_ram_level += 1
				GameState.max_ram += 1
				GameState.ram = float(GameState.max_ram)
				GameState.inventory_changed.emit()
				GameState.stats_changed.emit()
				GameState.upgrade_unlocked.emit("sora_ram")
				GameState.push_notification("INSTALLED OVERCLOCK CELL (+1 MAX RAM)")
			return {"close": false, "follow_up": _get_sora_node("shop_gear")}
		"buy_rifling":
			if not GameState.sora_weapon_upgraded and GameState.scrap >= 20 and GameState.data_chips >= 1:
				GameState.scrap -= 20
				GameState.data_chips -= 1
				GameState.sora_weapon_upgraded = true
				GameState.inventory_changed.emit()
				GameState.upgrade_unlocked.emit("sora_rifling")
				GameState.push_notification("INSTALLED HIGH-CALIBER RIFLING (+15 GUN / +5 MELEE)")
			return {"close": false, "follow_up": _get_sora_node("shop_gear")}
		"buy_pal_jacket_gold":
			_buy_palette("jacket", "hologram_gold", 12, "Hologram Gold Jacket")
			return {"close": false, "follow_up": _get_sora_node("shop_palettes")}
		"buy_pal_jacket_cobalt":
			_buy_palette("jacket", "cobalt_synth", 12, "Cobalt Synth Jacket")
			return {"close": false, "follow_up": _get_sora_node("shop_palettes")}
		"buy_pal_hair_pink":
			_buy_palette("hair", "plasma_pink", 10, "Plasma Pink Hair")
			return {"close": false, "follow_up": _get_sora_node("shop_palettes")}
		"buy_pal_hair_emerald":
			_buy_palette("hair", "acid_emerald", 10, "Acid Emerald Hair")
			return {"close": false, "follow_up": _get_sora_node("shop_palettes")}

		# --- DR. MARA CYBERWARE ACTIONS ---
		"heal_mara":
			if GameState.hp < GameState.max_hp:
				GameState.set_hp(GameState.hp + 30.0)
				GameState.push_notification("DR. MARA PATCHED VITALS (+30 HP)")
			else:
				GameState.push_notification("VITALS ALREADY AT FULL")
			return {"close": false, "follow_up": _get_mara_node("root")}
		"buy_mara_plating":
			if not GameState.mara_plating_installed and GameState.scrap >= 16 and GameState.data_chips >= 1:
				GameState.scrap -= 16
				GameState.data_chips -= 1
				GameState.mara_plating_installed = true
				GameState.max_hp += 30.0
				GameState.set_hp(GameState.hp + 30.0)
				GameState.inventory_changed.emit()
				GameState.upgrade_unlocked.emit("mara_plating")
				GameState.push_notification("CYBERWARE INSTALLED: SUBDERMAL PLATING (+30 MAX HP)")
			return {"close": false, "follow_up": _get_mara_node("cyberware")}
		"buy_mara_reflex":
			if not GameState.mara_reflex_installed and GameState.scrap >= 18 and GameState.data_chips >= 1:
				GameState.scrap -= 18
				GameState.data_chips -= 1
				GameState.mara_reflex_installed = true
				GameState.inventory_changed.emit()
				GameState.upgrade_unlocked.emit("mara_reflex")
				GameState.push_notification("CYBERWARE INSTALLED: KERENZIKOV REFLEXES (-25% DODGE CD)")
			return {"close": false, "follow_up": _get_mara_node("cyberware")}
		"buy_mara_parry":
			if not GameState.mara_parry_installed and GameState.scrap >= 16 and GameState.data_chips >= 1:
				GameState.scrap -= 16
				GameState.data_chips -= 1
				GameState.mara_parry_installed = true
				GameState.inventory_changed.emit()
				GameState.upgrade_unlocked.emit("mara_parry")
				GameState.push_notification("CYBERWARE INSTALLED: SYNAPTIC PARRY AMP (+35% WINDOW)")
			return {"close": false, "follow_up": _get_mara_node("cyberware")}

		# --- OLD VANCE ACTIONS ---
		"accept_vance_quest":
			if GameState.vance_core_recovered:
				GameState.advance_vance_quest(GameState.VanceQuestStage.RETURN_CORE)
			else:
				GameState.advance_vance_quest(GameState.VanceQuestStage.SEARCH_CORE)
			GameState.unlock_lore("lore_yard")
			return {"close": true}
		"complete_vance_quest":
			if GameState.vance_core_recovered and GameState.vance_quest_stage < GameState.VanceQuestStage.COMPLETED:
				GameState.add_loot(25, 2, 0, 1)
				GameState.advance_vance_quest(GameState.VanceQuestStage.COMPLETED)
				GameState.push_notification("VANCE QUEST COMPLETE (+25 SCRAP, +2 CHIPS, +1 STIM)")
			return {"close": false, "follow_up": _get_vance_node("root")}
		"vance_exchange_cell":
			if GameState.scrap >= 25:
				GameState.scrap -= 25
				GameState.add_loot(0, 0, 1, 0)
				GameState.push_notification("EXCHANGED 25 SCRAP FOR 1 POWER CELL")
			return {"close": false, "follow_up": _get_vance_node("root")}

		_:
			if action.begins_with("goto:"):
				var next_id := action.substr(5)
				if next_id == "rumors" and npc_id == "sora":
					GameState.unlock_lore("lore_market")
				return {"close": false, "follow_up": get_node_payload(npc_id, next_id, opts)}
	return {"close": true}


static func _buy_palette(cat: String, pid: String, cost: int, label_name: String) -> void:
	if GameState.is_palette_unlocked(cat, pid):
		return
	if GameState.scrap < cost:
		GameState.push_notification("NEED %d SCRAP FOR %s" % [cost, label_name.to_upper()])
		return
	GameState.scrap -= cost
	GameState.unlock_palette(cat, pid)
	if cat == "jacket":
		GameState.set_jacket_preset(pid)
	elif cat == "hair":
		GameState.set_hair_preset(pid)
	GameState.inventory_changed.emit()
	GameState.push_notification("UNLOCKED & EQUIPPED: %s" % label_name.to_upper())


static func _get_kael_node(node_id: String) -> Dictionary:
	var header := {
		"speaker_id": "kael",
		"speaker_name": "FIXER KAEL",
		"faction_tag": "SECTOR ZERO UNDERGROUND // CONTRACT BROKER",
		"voice_pitch": 0.88
	}

	if node_id == "lore_intel":
		return _merge(header, {
			"text": "SpireCorp sealed the Alley Gate at X=38.5 with red-band laser gantries and patrolling enforcers. Override the gate terminal with [Q] using 2 RAM, or shove the heavy dumpster under the balcony and drop over the maintenance catwalk.",
			"options": [
				{"label": "I'll breach the gate and grab the Power Cell.", "action": "accept_quest"},
				{"label": "Tell me about Sector Zero and SpireCorp.", "action": "goto:sector_lore"},
				{"label": "Hold on, let me prepare.", "action": "close"}
			]
		})
	elif node_id == "sector_lore":
		return _merge(header, {
			"text": "SpireCorp cut power to the outer blocks to starve out independent runners. Beyond Neon Rain Alley lies the Night Market Strip, the Cargo Yard underpass, and the Transit Overpass — where the Sector Warden locks down Metro Line 04.",
			"options": [
				{"label": "Got it. Start Blackout Protocol.", "action": "accept_quest"},
				{"label": "Back.", "action": "goto:root"}
			]
		})
	elif node_id == "combat_tips":
		return _merge(header, {
			"text": "Watch their telegraphs in the rain. Yellow flash? Hit [RMB / K] right before impact to Parry and stagger them. Red bolt? Unblockable — hit [Shift / L] to Dodge through and charge your Sidearm ([F]).",
			"options": [
				{"label": "Clear. Heading east.", "action": "close"}
			]
		})
	elif node_id == "contacts":
		return _merge(header, {
			"text": "East in Night Market Strip (X=48..128), talk to Sora — she sells RAM overclock cells, barrel rifling, and rare synth palettes. Look for Dr. Mara's clinic too; build the Ripperdoc Rig on your rooftop and she'll relocate straight to you.",
			"options": [
				{"label": "Good intel, Kael.", "action": "close"}
			]
		})

	match GameState.quest_stage:
		GameState.QuestStage.TALK_TO_KAEL:
			return _merge(header, {
				"text": "Rain's thick enough to mask our signals, kid, but your Rooftop Safehouse is still running on fumes. There's a Mk.IV Power Cell locked just past the Alley Security Gate (X=46) — and bigger SpireCorp stashes further east.",
				"options": [
					{"label": "I'll get the Power Cell and light up the rooftop.", "action": "accept_quest"},
					{"label": "What's waiting past the Security Gate?", "action": "goto:lore_intel"},
					{"label": "Tell me about Sector Zero.", "action": "goto:sector_lore"}
				]
			})
		GameState.QuestStage.RECOVER_POWER_CELL:
			return _merge(header, {
				"text": "Security Gate sits at the end of this alley (X=38.5). Burn 2 RAM with [Q] to crack it, or climb the dumpster onto the balcony catwalks. Grab that Power Cell and haul it back up to the roof.",
				"options": [
					{"label": "Any combat tips for SpireCorp units?", "action": "goto:combat_tips"},
					{"label": "On my way.", "action": "close"}
				]
			})
		GameState.QuestStage.ACTIVATE_GENERATOR:
			return _merge(header, {
				"text": "You got the Power Cell! Climb back up the stairs to your Rooftop Safehouse (X=-20.5) and wire it into the Power Generator pad. You can customize your gear at the Wardrobe while you're up there.",
				"options": [
					{"label": "Heading up to the rooftop now.", "action": "close"}
				]
			})
		GameState.QuestStage.REPORT_TO_KAEL:
			return _merge(header, {
				"text": "Saw your rooftop work-lamps kick on through the downpour. Sector Zero finally has an active staging hub again. Take this Scrap, Data Chip, and Med-Stim from my reserve.",
				"options": [
					{"label": "Take reward (+15 Scrap, +1 Data Chip, +1 Med-Stim)", "action": "complete_kael_quest"},
					{"label": "Who else operates further east?", "action": "goto:contacts"}
				]
			})
		_:
			var built_count := 0
			for k in GameState.stations.keys():
				if bool(GameState.stations[k]):
					built_count += 1
			var status_line := "Your Rooftop Hub has %d/4 stations online." % built_count
			if GameState.boss_defeated:
				status_line += " Word spread fast that you dropped the Sector Warden at the Overpass. Use any Metro Transit terminal to intercept fresh bounty waves."
			else:
				status_line += " If you're pushing all the way to the Transit Overpass (X=142), gear up at Sora's stall and Dr. Mara's clinic first — the Sector Warden doesn't fight alone."
			return _merge(header, {
				"text": status_line,
				"options": [
					{"label": "Tell me about contacts in Night Market & Cargo Yard.", "action": "goto:contacts"},
					{"label": "Keep watch, Kael.", "action": "close"}
				]
			})


static func _get_sora_node(node_id: String) -> Dictionary:
	var header := {
		"speaker_id": "sora",
		"speaker_name": "SORA // NIGHT MARKET",
		"faction_tag": "NIGHT MARKET VENDOR // SYNTH & HARDWARE",
		"voice_pitch": 1.18
	}

	match node_id:
		"rumors":
			return _merge(header, {
				"text": "Word from the noodle counter: SpireCorp doubled patrols in the Cargo Yard underpass east of here. Old Vance knows the catwalks, and Dr. Mara's still looking for a proper Rooftop Rig if you've got the Scrap.",
				"options": [
					{"label": "Show me what you're selling.", "action": "goto:shop_gear"},
					{"label": "Back.", "action": "goto:root"}
				]
			})
		"shop_gear":
			var ram_lbl := "[MAXED] Overclock RAM Cell (2/2)" if GameState.sora_ram_level >= 2 else "[BUY] Overclock RAM Cell (+1 Max RAM) — 18 Scrap, 1 Chip"
			var gun_lbl := "[OWNED] High-Caliber Sidearm Rifling" if GameState.sora_weapon_upgraded else "[BUY] High-Caliber Rifling (+15 Gun / +5 Melee) — 20 Scrap, 1 Chip"
			return _merge(header, {
				"text": "CREDIT CHECK — Scrap: %d  |  Data Chips: %d  |  Med-Stims: %d. Pick hardware or check my custom synth palettes." % [GameState.scrap, GameState.data_chips, GameState.med_stims],
				"options": [
					{"label": "[BUY] Field Med-Stim (+45 HP heal) — 8 Scrap", "action": "buy_stim", "disabled": GameState.scrap < 8},
					{"label": ram_lbl, "action": "buy_ram", "disabled": GameState.sora_ram_level >= 2 or GameState.scrap < 18 or GameState.data_chips < 1},
					{"label": gun_lbl, "action": "buy_rifling", "disabled": GameState.sora_weapon_upgraded or GameState.scrap < 20 or GameState.data_chips < 1},
					{"label": "Exclusive Jacket & Hair Palettes ->", "action": "goto:shop_palettes"},
					{"label": "Back", "action": "goto:root"}
				]
			})
		"shop_palettes":
			var jg := GameState.is_palette_unlocked("jacket", "hologram_gold")
			var jc := GameState.is_palette_unlocked("jacket", "cobalt_synth")
			var hp := GameState.is_palette_unlocked("hair", "plasma_pink")
			var he := GameState.is_palette_unlocked("hair", "acid_emerald")
			return _merge(header, {
				"text": "CUSTOM DYE CHIPS — Scrap: %d. Bought palettes unlock permanently across your Wardrobe and PDA." % GameState.scrap,
				"options": [
					{"label": "[OWNED] Jacket: Hologram Gold" if jg else "[BUY] Jacket: Hologram Gold — 12 Scrap", "action": "buy_pal_jacket_gold", "disabled": jg or GameState.scrap < 12},
					{"label": "[OWNED] Jacket: Cobalt Synth" if jc else "[BUY] Jacket: Cobalt Synth — 12 Scrap", "action": "buy_pal_jacket_cobalt", "disabled": jc or GameState.scrap < 12},
					{"label": "[OWNED] Hair: Plasma Pink" if hp else "[BUY] Hair: Plasma Pink — 10 Scrap", "action": "buy_pal_hair_pink", "disabled": hp or GameState.scrap < 10},
					{"label": "[OWNED] Hair: Acid Emerald" if he else "[BUY] Hair: Acid Emerald — 10 Scrap", "action": "buy_pal_hair_emerald", "disabled": he or GameState.scrap < 10},
					{"label": "Back to Gear", "action": "goto:shop_gear"}
				]
			})
		_:
			return _merge(header, {
				"text": "Warm broth and cold steel, runner. Night Market Strip stays lit even when SpireCorp chokes the grid. Need Med-Stims, weapon rifling, RAM cells, or exclusive street palettes?",
				"options": [
					{"label": "[SHOP] Browse Stock & Palettes", "action": "goto:shop_gear"},
					{"label": "Any rumors from the Market Strip?", "action": "goto:rumors"},
					{"label": "See you around, Sora.", "action": "close"}
				]
			})


static func _get_mara_node(node_id: String) -> Dictionary:
	var relocated: bool = bool(GameState.stations.get("ripperdoc_rig", false))
	var header := {
		"speaker_id": "mara",
		"speaker_name": "DR. MARA // RIPPERDOC",
		"faction_tag": "ROOFTOP SAFEHOUSE CLINIC" if relocated else "NIGHT MARKET BACK-ALLEY CLINIC",
		"voice_pitch": 1.04
	}

	match node_id:
		"cyberware":
			var p_done := GameState.mara_plating_installed
			var r_done := GameState.mara_reflex_installed
			var y_done := GameState.mara_parry_installed
			return _merge(header, {
				"text": "SURGICAL BAY — Scrap: %d  |  Data Chips: %d. Each implant splices cleanly into your neural spine." % [GameState.scrap, GameState.data_chips],
				"options": [
					{"label": "[INSTALLED] Subdermal Plating" if p_done else "[INSTALL] Subdermal Plating (+30 Max HP) — 16 Scrap, 1 Chip", "action": "buy_mara_plating", "disabled": p_done or GameState.scrap < 16 or GameState.data_chips < 1},
					{"label": "[INSTALLED] Kerenzikov Reflexes" if r_done else "[INSTALL] Kerenzikov Reflexes (-25% Dodge Cooldown) — 18 Scrap, 1 Chip", "action": "buy_mara_reflex", "disabled": r_done or GameState.scrap < 18 or GameState.data_chips < 1},
					{"label": "[INSTALLED] Synaptic Parry Amp" if y_done else "[INSTALL] Synaptic Parry Amp (+35% Parry Window) — 16 Scrap, 1 Chip", "action": "buy_mara_parry", "disabled": y_done or GameState.scrap < 16 or GameState.data_chips < 1},
					{"label": "Back", "action": "goto:root"}
				]
			})
		"lore":
			return _merge(header, {
				"text": "Used to calibrate SpireCorp riot squads before I walked out. Their heavy Wardens run overclocked kinetic plating — you won't win a slugfest standing still. Tune your parry reflexes and dodge their red shockwaves.",
				"options": [
					{"label": "Show me your cyberware implants.", "action": "goto:cyberware"},
					{"label": "Back.", "action": "goto:root"}
				]
			})
		_:
			var intro := ""
			if relocated:
				intro = "Your Rooftop Ripperdoc Rig runs cleaner than half the SpireCorp labs downtown. Neural splice (+25 HP, +1 RAM) is holding steady. Ready for heavier combat chrome?"
			else:
				intro = "Keep your head low — Market Clinic is cramped, but my surgical tools still hum. Build the Ripperdoc Rig up on your Rooftop Safehouse and I'll move upstairs permanently."
			return _merge(header, {
				"text": intro,
				"options": [
					{"label": "[CYBERWARE] Browse Combat Implants", "action": "goto:cyberware"},
					{"label": "Patch my vitals (+30 HP)", "action": "heal_mara"},
					{"label": "Ask about SpireCorp combat chrome", "action": "goto:lore"},
					{"label": "Thanks, Doc.", "action": "close"}
				]
			})


static func _get_vance_node(node_id: String) -> Dictionary:
	var header := {
		"speaker_id": "vance",
		"speaker_name": "OLD VANCE // SCAVENGER",
		"faction_tag": "INDUSTRIAL UNDERPASS // SALVAGE CREW",
		"voice_pitch": 0.78
	}

	if node_id == "boss_tips":
		return _merge(header, {
			"text": "Past the Cargo Yard sits the Transit Overpass & Boss Plaza (X=165..195). The Sector Warden packs thick obsidian armor and calls hover-drones mid-fight. Hack drones with [Q], parry his yellow slams, and save charged Sidearm blasts for when he's stunned.",
			"options": [
				{"label": "Good to know. Back.", "action": "goto:root"}
			]
		})

	match GameState.vance_quest_stage:
		GameState.VanceQuestStage.NOT_STARTED:
			var already_has := GameState.vance_core_recovered
			return _merge(header, {
				"text": "Careful under this overpass, runner. Enforcers locked down the Cargo Yard with laser gantries, and a Lost Power Core fell near the eastern container stack (X=158). Haul it back to me and I'll pay heavy Scrap — or take the upper catwalks if you don't want to hack the gate.",
				"options": [
					{"label": "Hand over the Lost Power Core right now!" if already_has else "I'll recover the Lost Power Core from the Cargo Yard.", "action": "complete_vance_quest" if already_has else "accept_vance_quest"},
					{"label": "What's ahead past the Cargo Yard?", "action": "goto:boss_tips"},
					{"label": "Stay out of sight, Vance.", "action": "close"}
				]
			})
		GameState.VanceQuestStage.SEARCH_CORE:
			return _merge(header, {
				"text": "That Lost Power Core is tucked by the eastern shipping containers around X=158. Climb the cargo stack at X=135.7 to take the high steel catwalk above the laser gantry, or burn RAM with [Q].",
				"options": [
					{"label": "Tell me about the Boss at the Overpass.", "action": "goto:boss_tips"},
					{"label": "Heading deeper into the yard.", "action": "close"}
				]
			})
		GameState.VanceQuestStage.RETURN_CORE:
			return _merge(header, {
				"text": "Ha! Still humming with fusion charge! Hand over that Lost Power Core and take your salvage cut — plus I can refine spare Scrap into standard Power Cells whenever you need 'em.",
				"options": [
					{"label": "Turn in Power Core (+25 Scrap, +2 Chips, +1 Stim)", "action": "complete_vance_quest"},
					{"label": "Any advice for the Sector Warden ahead?", "action": "goto:boss_tips"}
				]
			})
		_:
			return _merge(header, {
				"text": "Core's stabilized. If you ever run short on Fusion Power Cells for your Safehouse, I'll trade 1 Cell for 25 Scrap. Metro terminal right behind me links back to the Market and Safehouse too.",
				"options": [
					{"label": "[EXCHANGE] Trade 25 Scrap -> 1 Power Cell", "action": "vance_exchange_cell", "disabled": GameState.scrap < 25},
					{"label": "Review Boss Plaza tactics", "action": "goto:boss_tips"},
					{"label": "Catch you later, Vance.", "action": "close"}
				]
			})


static func _get_citizen_node(opts: Dictionary) -> Dictionary:
	var cname := str(opts.get("npc_name", "Street Citizen"))
	var speaker_id := str(opts.get("speaker_id", "citizen"))
	var lines: Array[String] = [
		str(opts.get("talk_line", "Rain never stops in Sector Zero. Keep your visor dry and watch the alleys.")),
	]
	return {
		"speaker_id": speaker_id,
		"speaker_name": cname.to_upper(),
		"faction_tag": "SECTOR ZERO RESIDENT",
		"voice_pitch": 1.0,
		"text": lines[0],
		"options": [
			{"label": "Stay safe out here.", "action": "close"}
		]
	}


static func _merge(base: Dictionary, extra: Dictionary) -> Dictionary:
	var d := base.duplicate(true)
	for k in extra.keys():
		d[k] = extra[k]
	return d
