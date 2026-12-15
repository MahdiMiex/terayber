class_name DialogueDatabase
extends RefCounted

## Dynamic context-aware dialogue, Act 1 story progression, shops, cyberware,
## and side-quest database for Fixer Kael, Dr. Mara, Sora, Old Vance, and Ambient Citizens.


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
		"nyx":
			return _get_nyx_node(node_id)
		"lyra":
			return _get_lyra_node(node_id)
		"kairo":
			return _get_kairo_node(node_id)
		"lazarus_mainframe":
			return _get_lazarus_mainframe_node(node_id)
		_:
			return _get_citizen_node(opts)


static func execute_action(npc_id: String, action: String, opts: Dictionary = {}) -> Dictionary:
	var qm := _qm()
	match action:
		"close":
			return {"close": true}

		# --- FIXER KAEL (ACT 1 QUEST 1) ---
		"complete_act1_01":
			if qm != null and qm.has_method("complete_kael_reconnect"):
				qm.call("complete_kael_reconnect")
			return {"close": false, "follow_up": _get_kael_node("act1_01_briefed")}

		# --- DR. MARA (ACT 1 QUEST 3 + CYBERWARE) ---
		"mara_complete_decode":
			if qm != null and qm.has_method("complete_mara_decode"):
				qm.call("complete_mara_decode")
			return {"close": false, "follow_up": _get_mara_node("decode_done")}
		"heal_mara":
			if GameState.hp < GameState.max_hp:
				GameState.set_hp(GameState.hp + 35.0)
				GameState.push_notification("DR. MARA PATCHED VITALS (+35 HP)")
			else:
				GameState.push_notification("VITALS ALREADY AT FULL")
			return {"close": false, "follow_up": _get_mara_node("root")}
		"buy_mara_plating":
			var p_scrap := _mara_scrap_cost(16)
			if not GameState.mara_plating_installed and GameState.scrap >= p_scrap and GameState.data_chips >= 1:
				GameState.scrap -= p_scrap
				GameState.data_chips -= 1
				GameState.mara_plating_installed = true
				GameState.max_hp += 30.0
				GameState.set_hp(GameState.hp + 30.0)
				GameState.inventory_changed.emit()
				GameState.upgrade_unlocked.emit("mara_plating")
				GameState.push_notification("CYBERWARE INSTALLED: SUBDERMAL PLATING (+30 MAX HP)")
			return {"close": false, "follow_up": _get_mara_node("cyberware")}
		"buy_mara_reflex":
			var r_scrap := _mara_scrap_cost(18)
			if not GameState.mara_reflex_installed and GameState.scrap >= r_scrap and GameState.data_chips >= 1:
				GameState.scrap -= r_scrap
				GameState.data_chips -= 1
				GameState.mara_reflex_installed = true
				GameState.inventory_changed.emit()
				GameState.upgrade_unlocked.emit("mara_reflex")
				GameState.push_notification("CYBERWARE INSTALLED: KERENZIKOV REFLEXES (-25% DODGE CD)")
			return {"close": false, "follow_up": _get_mara_node("cyberware")}
		"buy_mara_parry":
			var y_scrap := _mara_scrap_cost(16)
			if not GameState.mara_parry_installed and GameState.scrap >= y_scrap and GameState.data_chips >= 1:
				GameState.scrap -= y_scrap
				GameState.data_chips -= 1
				GameState.mara_parry_installed = true
				GameState.inventory_changed.emit()
				GameState.upgrade_unlocked.emit("mara_parry")
				GameState.push_notification("CYBERWARE INSTALLED: SYNAPTIC PARRY AMP (+35% WINDOW)")
			return {"close": false, "follow_up": _get_mara_node("cyberware")}

		# --- SORA SHOP & SIDE QUEST ---
		"accept_sora_relays":
			if qm != null and qm.has_method("start_sora_quest"):
				qm.call("start_sora_quest")
			return {"close": false, "follow_up": _get_sora_node("relay_brief")}
		"complete_sora_relays":
			if qm != null and qm.has_method("complete_sora_quest"):
				qm.call("complete_sora_quest")
			return {"close": false, "follow_up": _get_sora_node("relay_complete")}
		"buy_stim":
			if GameState.scrap >= 8 and GameState.med_stims < GameState.max_med_stims:
				GameState.scrap -= 8
				GameState.med_stims += 1
				GameState.inventory_changed.emit()
				GameState.push_notification("PURCHASED MED-STIM (+1)")
			return {"close": false, "follow_up": _get_sora_node("shop_gear")}
		"buy_stim_credits":
			if GameState.credits >= 60 and GameState.med_stims < GameState.max_med_stims:
				GameState.credits -= 60
				GameState.med_stims += 1
				GameState.inventory_changed.emit()
				GameState.push_notification("PURCHASED MED-STIM (+1 FOR 60 CREDITS)")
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

		# --- OLD VANCE (OUTSKIRTS SIDE QUEST) ---
		"accept_vance_quest":
			if qm != null and qm.has_method("start_vance_quest"):
				qm.call("start_vance_quest")
			return {"close": true}
		"complete_vance_quest":
			if qm != null and qm.has_method("complete_vance_quest"):
				qm.call("complete_vance_quest")
			return {"close": false, "follow_up": _get_vance_node("quest_done")}
		"vance_exchange_cell":
			if GameState.scrap >= 25:
				GameState.scrap -= 25
				GameState.add_loot(0, 0, 1, 0)
				GameState.push_notification("EXCHANGED 25 SCRAP FOR 1 POWER CELL")
			return {"close": false, "follow_up": _get_vance_node("root")}

		# --- BROKER NYX (ACT 2 PROTOCOL LAZARUS) ---
		"complete_act2_01":
			if qm != null and qm.has_method("complete_nyx_slum_signal"):
				qm.call("complete_nyx_slum_signal")
			return {"close": false, "follow_up": _get_nyx_node("convoy_brief")}
		"complete_act2_03":
			if qm != null and qm.has_method("complete_act2_lazarus"):
				qm.call("complete_act2_lazarus")
			return {"close": false, "follow_up": _get_nyx_node("act2_done")}
		"nyx_buy_stim":
			if GameState.credits >= 65 and GameState.med_stims < GameState.max_med_stims:
				GameState.credits -= 65
				GameState.med_stims += 1
				GameState.inventory_changed.emit()
				GameState.push_notification("BROKER NYX SUPPLIED FIELD MED-STIM (+1)")
			return {"close": false, "follow_up": _get_nyx_node("root")}

		# --- ARCHIVIST LYRA (VERDANT SANCTUARY // ECHOES OF EDEN) ---
		"lyra_complete_intro":
			if qm != null and qm.has_method("complete_lyra_intro"):
				qm.call("complete_lyra_intro")
			return {"close": false, "follow_up": _get_lyra_node("vault_lore")}

		# --- RECRUITABLE COMBAT COMPANION: KAIRO ---
		"recruit_kairo":
			GameState.recruit_companion_kairo()
			return {"close": true}

		# --- ACT 3 CLIMAX: PROTOCOL ZERO ENDING CHOICE ---
		"ending_broadcast":
			return {"close": true, "ending_choice": "broadcast"}
		"ending_purge":
			return {"close": true, "ending_choice": "purge"}

		_:
			if action.begins_with("goto:"):
				var next_id := action.substr(5)
				if next_id == "rumors" and npc_id == "sora":
					GameState.unlock_lore("lore_market")
				return {"close": false, "follow_up": get_node_payload(npc_id, next_id, opts)}
	return {"close": true}


static func _qm() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null("QuestManager")


static func _mara_scrap_cost(base_scrap: int) -> int:
	var qm := _qm()
	if qm != null and bool(qm.get("ripperdoc_discount_unlocked")):
		return maxi(8, int(round(float(base_scrap) * 0.65)))
	return base_scrap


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
	var qm := _qm()
	var active_main := str(qm.call("get_active_main_quest_id")) if qm != null else "act1_01_reconnect"
	var act1_done := bool(qm.get("act1_completed")) if qm != null else false

	match node_id:
		"act1_01_pitch":
			return _merge(header, {
				"text": "Syndicate troops clamped Sector Zero under Protocol Blackout — zero power on the grid, Metro bulkheads locked tight. My scanner caught a crashed Syndicate relay deep in the Underground Bunker (X=22 Sewer Hatch, Y=-6.0). Pull its Encrypted Relay Core.",
				"options": [
					{"label": "I'll descend into the Bunker and extract the Relay Core.", "action": "complete_act1_01"},
					{"label": "Any tactical advice before I drop in?", "action": "goto:combat_tips"}
				]
			})
		"act1_01_briefed":
			return _merge(header, {
				"text": "Good — take these +25 Scrap and +100 Credits up front. Drop down the Sewer Hatch just east at X=22 into the Underground Bunker, clear or bypass the Syndicate guards, and jack the glowing Encrypted Relay Core terminal.",
				"options": [
					{"label": "Who can decode the Relay Core once I get it?", "action": "goto:contacts"},
					{"label": "On my way down now.", "action": "close"}
				]
			})
		"combat_tips":
			return _merge(header, {
				"text": "Watch Syndicate telegraphs in the dark. Yellow flash? Hit [RMB / K] right before impact to Parry and stagger them. Red bolt? Unblockable — hit [Shift / L] to Dodge through and charge your Sidearm ([F]).",
				"options": [
					{"label": "Back.", "action": "goto:root"}
				]
			})
		"contacts":
			return _merge(header, {
				"text": "East in Night Market Strip (X=60), Dr. Mara runs a back-alley clinic — her diagnostic rig can crack Syndicate ciphers. Sora's stall sits right nearby at X=64.2, and Old Vance scavenges by the Outskirts camper west of your roof (X=-47.5).",
				"options": [
					{"label": "Got it, Kael.", "action": "close"}
				]
			})

	if active_main == "act1_01_reconnect":
		return _merge(header, {
			"text": "Rain's thick enough to mask our comms, runner — barely. Syndicate locked down Sector Zero under 'Protocol Blackout.' You're the only operative left off their grid.",
			"options": [
				{"label": "What's happening in Sector Zero?", "action": "goto:act1_01_pitch"},
				{"label": "Give me the Bunker contract now (+25 Scrap, +100 Credits).", "action": "complete_act1_01"},
				{"label": "Combat & hacking tips?", "action": "goto:combat_tips"}
			]
		})
	elif active_main == "act1_02_bunker_core":
		return _merge(header, {
			"text": "The crashed Syndicate relay is down in the Underground Industrial Bunker — drop through the Sewer Hatch just east at X=22 (Y=-6.0). Watch the heavy patrol down there and pull the Encrypted Relay Core.",
			"options": [
				{"label": "Combat & Parry refresher.", "action": "goto:combat_tips"},
				{"label": "Who else operates in Sector Zero?", "action": "goto:contacts"},
				{"label": "Heading underground.", "action": "close"}
			]
		})
	elif active_main == "act1_03_mara_decode":
		var mara_on_roof := bool(GameState.stations.get("ripperdoc_rig", false))
		var mara_dest := "straight back up to Dr. Mara at your Rooftop Safehouse (X=-7)" if mara_on_roof else "straight to Dr. Mara inside her Clinic (X=60)"
		return _merge(header, {
			"text": "You actually pulled the Relay Core intact! Take it %s — she's the only doc left who can crack Syndicate encryption." % mara_dest,
			"options": [
				{"label": "Heading to Dr. Mara now." if mara_on_roof else "Heading to Dr. Mara's Clinic.", "action": "close"}
			]
		})
	elif active_main == "act1_04_safehouse_power":
		return _merge(header, {
			"text": "Mara sent over the Power Generator schematics on the encrypted channel. Climb back up to your Rooftop Safehouse (X=-20.5), fire up the Generator, and bring your Tactical Workbench online before hitting T-Mart.",
			"options": [
				{"label": "Heading back up to the Safehouse.", "action": "close"}
			]
		})
	elif active_main == "act1_05_tmart_breach":
		var has_key := bool(qm.call("has_metro_keycard_item")) if qm != null else false
		if has_key:
			return _merge(header, {
				"text": "You took out the T-Mart Warden and grabbed the Metro Override Keycard! Slam it into the METRO Station Terminal right outside T-Mart (X ≈ +145) to break the quarantine grid.",
				"options": [
					{"label": "Unlocking the Metro now.", "action": "close"}
				]
			})
		return _merge(header, {
			"text": "T-Mart Mall (X=144.2 in Cargo Yard) is crawling with Syndicate enforcers and a heavy Warden holding the Metro Override Keycard. Upgrade at your Safehouse Workbench and Sora's stall before breaching.",
			"options": [
				{"label": "Any advice on Sector Zero contacts?", "action": "goto:contacts"},
				{"label": "Time to breach T-Mart.", "action": "close"}
			]
		})
	else:
		var status := "Protocol Blackout is history — you cracked T-Mart and brought the Sector Transit System back online." if act1_done else "Sector Zero's grid is humming again."
		if GameState.boss_defeated:
			status += " Even the Plaza Sector Juggernaut fell to you. District 07 transit rails are prepping for the next push."
		else:
			status += " Keep your blades sharp — the Sector Juggernaut still prowls Metro Plaza (X=182), and Metro terminals can call fresh bounty waves."
		return _merge(header, {
			"text": status,
			"options": [
				{"label": "Review Sector Zero contacts.", "action": "goto:contacts"},
				{"label": "Stay sharp, Kael.", "action": "close"}
			]
		})


static func _get_mara_node(node_id: String) -> Dictionary:
	var relocated: bool = bool(GameState.stations.get("ripperdoc_rig", false))
	var qm := _qm()
	var active_main := str(qm.call("get_active_main_quest_id")) if qm != null else ""
	var has_core := bool(qm.get("has_relay_core")) if qm != null else false
	var core_decoded := bool(qm.get("relay_core_decoded")) if qm != null else false
	var act1_done := bool(qm.get("act1_completed")) if qm != null else false

	var header := {
		"speaker_id": "mara",
		"speaker_name": "DR. MARA // RIPPERDOC",
		"faction_tag": "ROOFTOP SAFEHOUSE CLINIC" if relocated else "NIGHT MARKET BACK-ALLEY CLINIC",
		"voice_pitch": 1.04
	}

	match node_id:
		"decode_step1":
			return _merge(header, {
				"text": "[1/3] Easy — slot that Bunker Relay Core into my diagnostic cradle. Handshake's dirty... bypassing two Syndicate ICE layers... there. File header reads: 'PROJECT LAZARUS // SECTOR ZERO BIO-CONTAINMENT.'",
				"options": [
					{"label": "Continue decryption ->", "action": "goto:decode_step2"}
				]
			})
		"decode_step2":
			return _merge(header, {
				"text": "[2/3] Damn. Protocol Blackout wasn't meant to stop riots — Syndicate sealed the Metro to isolate Sector Zero as a live bio-neural test farm. Only one physical Metro Override Keycard remains in the district, locked inside T-Mart Mall (X=144.2) with a Syndicate Warden.",
				"options": [
					{"label": "How do I prep for T-Mart? ->", "action": "mara_complete_decode"}
				]
			})
		"decode_done":
			var gen_guide := "Your Power Generator pad is right here on the Rooftop Safehouse (X=-20.5) — fire it up with that Power Cell and power your Tactical Workbench before you storm T-Mart." if relocated else "Head back to your Rooftop Safehouse (X=-20.5), fire up the Generator with that Power Cell, and power your Tactical Workbench before you storm T-Mart."
			return _merge(header, {
				"text": "[3/3] I've uploaded clean Safehouse Power Generator schematics to your Wingman PDA. " + gen_guide,
				"options": [
					{"label": "Browse combat cyberware while I'm here.", "action": "goto:cyberware"},
					{"label": "Got it, Doc. Firing up the Generator.", "action": "close"}
				]
			})
		"cyberware":
			var p_done := GameState.mara_plating_installed
			var r_done := GameState.mara_reflex_installed
			var y_done := GameState.mara_parry_installed
			var p_cost := _mara_scrap_cost(16)
			var r_cost := _mara_scrap_cost(18)
			var y_cost := _mara_scrap_cost(16)
			var disc_tag := " [SORA DISCOUNT ACTIVE]" if (qm != null and bool(qm.get("ripperdoc_discount_unlocked"))) else ""
			return _merge(header, {
				"text": "SURGICAL BAY%s — Scrap: %d  |  Data Chips: %d. Each implant splices cleanly into your neural spine." % [disc_tag, GameState.scrap, GameState.data_chips],
				"options": [
					{"label": "[INSTALLED] Subdermal Plating" if p_done else "[INSTALL] Subdermal Plating (+30 Max HP) — %d Scrap, 1 Chip" % p_cost, "action": "buy_mara_plating", "disabled": p_done or GameState.scrap < p_cost or GameState.data_chips < 1},
					{"label": "[INSTALLED] Kerenzikov Reflexes" if r_done else "[INSTALL] Kerenzikov Reflexes (-25% Dodge Cooldown) — %d Scrap, 1 Chip" % r_cost, "action": "buy_mara_reflex", "disabled": r_done or GameState.scrap < r_cost or GameState.data_chips < 1},
					{"label": "[INSTALLED] Synaptic Parry Amp" if y_done else "[INSTALL] Synaptic Parry Amp (+35% Parry Window) — %d Scrap, 1 Chip" % y_cost, "action": "buy_mara_parry", "disabled": y_done or GameState.scrap < y_cost or GameState.data_chips < 1},
					{"label": "Back", "action": "goto:root"}
				]
			})
		"lore":
			return _merge(header, {
				"text": "Project Lazarus runs Syndicate Wardens on overclocked kinetic frames — standing toe-to-toe gets you flattened. Parry yellow swings, dodge red shockwaves, and unload your charged Sidearm.",
				"options": [
					{"label": "Show me your cyberware implants.", "action": "goto:cyberware"},
					{"label": "Back.", "action": "goto:root"}
				]
			})

	if (active_main == "act1_03_mara_decode" or has_core) and has_core and not core_decoded:
		return _merge(header, {
			"text": "Wait — that hum in your pack isn't junk scrap. Is that an intact Syndicate Bunker Relay Core? Put it on the diagnostic tray right now.",
			"options": [
				{"label": "[HAND OVER RELAY CORE] Decode Syndicate Project Lazarus files", "action": "goto:decode_step1"},
				{"label": "Patch my vitals first (+35 HP)", "action": "heal_mara"},
				{"label": "Give me a moment.", "action": "close"}
			]
		})
	elif active_main == "act1_04_safehouse_power":
		var pwr_msg := "You have my Power Generator schematics and a live Power Cell. Fire up the Generator right over at X=-20.5 on this rooftop so your Workbench comes online." if relocated else "You have my Power Generator schematics and a live Power Cell. Get back up to your Rooftop Safehouse (X=-20.5) and ignite the grid so your Workbench comes online."
		return _merge(header, {
			"text": pwr_msg,
			"options": [
				{"label": "[CYBERWARE] Browse Combat Implants", "action": "goto:cyberware"},
				{"label": "Patch my vitals (+35 HP)", "action": "heal_mara"},
				{"label": "On it.", "action": "close"}
			]
		})
	elif active_main == "act1_05_tmart_breach":
		var msg := "Project Lazarus intel points straight into T-Mart Mall (X=144.2). That Syndicate Boss won't hand over the Metro Override Keycard easily — check your vitals and chrome first."
		if relocated:
			msg = "Your Rooftop Ripperdoc Rig runs cleaner than half the SpireCorp labs downtown. Keep sharp inside T-Mart Mall — watch the Warden's shockwave ring."
		return _merge(header, {
			"text": msg,
			"options": [
				{"label": "[CYBERWARE] Browse Combat Implants", "action": "goto:cyberware"},
				{"label": "Patch my vitals (+35 HP)", "action": "heal_mara"},
				{"label": "Tactical advice on Project Lazarus Wardens", "action": "goto:lore"},
				{"label": "Thanks, Doc.", "action": "close"}
			]
		})
	elif act1_done:
		var done_msg := "You broke the quarantine and linked the Metro grid. Project Lazarus is exposed — when District 07 opens up, my surgical tools travel with you."
		if relocated:
			done_msg = "Having a full Ripperdoc Rig right on your Rooftop Safehouse changes everything. Quarantine is broken and your vitals look battle-ready for District 07."
		return _merge(header, {
			"text": done_msg,
			"options": [
				{"label": "[CYBERWARE] Browse Combat Implants", "action": "goto:cyberware"},
				{"label": "Patch my vitals (+35 HP)", "action": "heal_mara"},
				{"label": "See you around, Doc.", "action": "close"}
			]
		})
	else:
		var intro := "Keep your head low — Market Clinic is cramped, but my diagnostic cradle and surgical tools still hum. Build a Ripperdoc Rig on your Rooftop Safehouse and I'll relocate upstairs."
		if relocated:
			intro = "Your Rooftop Ripperdoc Rig runs cleaner than SpireCorp downtown. Ready for combat chrome?"
		return _merge(header, {
			"text": intro,
			"options": [
				{"label": "[CYBERWARE] Browse Combat Implants", "action": "goto:cyberware"},
				{"label": "Patch my vitals (+35 HP)", "action": "heal_mara"},
				{"label": "Ask about Syndicate combat chrome", "action": "goto:lore"},
				{"label": "Thanks, Doc.", "action": "close"}
			]
		})


static func _get_sora_node(node_id: String) -> Dictionary:
	var header := {
		"speaker_id": "sora",
		"speaker_name": "SORA // NIGHT MARKET",
		"faction_tag": "NIGHT MARKET VENDOR // SYNTH & HARDWARE",
		"voice_pitch": 1.18
	}
	var qm := _qm()
	var relay_status := str(qm.call("get_quest_status", "side_sora_relays")) if qm != null else "available"
	var relay_count := int(qm.call("get_relay_disabled_count")) if qm != null else 0
	var act1_done := bool(qm.get("act1_completed")) if qm != null else false

	match node_id:
		"relay_brief":
			return _merge(header, {
				"text": "Syndicate mounted 2 Surveillance Relays tracking everyone on the strip — one near the Night Market Arcade (X=95) and another in Cargo Bay (X=140). Burn 1 RAM with [Q] to fry both relays and I'll pay 3 Data Chips, 75 Credits, and get you a Ripperdoc Rig discount.",
				"options": [
					{"label": "Browse your hardware stock first.", "action": "goto:shop_gear"},
					{"label": "I'll shut those relays down.", "action": "close"}
				]
			})
		"relay_complete":
			return _merge(header, {
				"text": "Both Syndicate Surveillance Relays just went dark on my scanner! Here's +3 Data Chips and +75 Credits — plus I called in a favor cutting your Safehouse Ripperdoc Rig assembly down to 10 Scrap (0 Chips) and discounting Dr. Mara's implants!",
				"options": [
					{"label": "[SHOP] Browse Stock & Palettes", "action": "goto:shop_gear"},
					{"label": "Pleasure doing business, Sora.", "action": "close"}
				]
			})
		"rumors":
			return _merge(header, {
				"text": "Word from the noodle counter: Syndicate patrols doubled near Cargo Bay and T-Mart Mall. Old Vance is out west by the Outskirts camper hauling salvage if you want extra Scrap and Credits.",
				"options": [
					{"label": "Show me what you're selling.", "action": "goto:shop_gear"},
					{"label": "Back.", "action": "goto:root"}
				]
			})
		"shop_gear":
			var ram_lbl := "[MAXED] Overclock RAM Cell (2/2)" if GameState.sora_ram_level >= 2 else "[BUY] Overclock RAM Cell (+1 Max RAM) — 18 Scrap, 1 Chip"
			var gun_lbl := "[OWNED] High-Caliber Sidearm Rifling" if GameState.sora_weapon_upgraded else "[BUY] High-Caliber Rifling (+15 Gun / +5 Melee) — 20 Scrap, 1 Chip"
			var stim_full := GameState.med_stims >= GameState.max_med_stims
			return _merge(header, {
				"text": "STOCK CHECK — Scrap: %d  |  Credits: %d  |  Chips: %d  |  Stims: %d/%d." % [GameState.scrap, GameState.credits, GameState.data_chips, GameState.med_stims, GameState.max_med_stims],
				"options": [
					{"label": "[STIMS FULL]" if stim_full else "[BUY] Field Med-Stim (+45 HP) — 8 Scrap", "action": "buy_stim", "disabled": stim_full or GameState.scrap < 8},
					{"label": "[STIMS FULL]" if stim_full else "[BUY] Field Med-Stim (+45 HP) — 60 Credits", "action": "buy_stim_credits", "disabled": stim_full or GameState.credits < 60},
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

	var options: Array = [
		{"label": "[SHOP] Browse Stock & Palettes", "action": "goto:shop_gear"}
	]
	var greeting := "Warm broth and cold steel, runner. Night Market Strip stays lit even when Syndicate chokes the grid."
	if relay_status == "completed":
		greeting = "With those Syndicate Surveillance Relays blind, my back-alley supply lines are wide open."
		if act1_done:
			greeting += " Heard the Metro is rolling again — check back anytime for stims and synth dyes."
	elif relay_count >= 2:
		greeting = "You jammed both Syndicate Surveillance Relays? My scanner went quiet — ready for your payout?"
		options.insert(0, {"label": "[TURN IN] Signal Jammer (2/2 Relays) (+3 Chips, +75 Credits, Ripperdoc Discount)", "action": "complete_sora_relays"})
	elif relay_status == "active":
		greeting = "Syndicate Surveillance Relays jammed: %d/2. Look near the Night Market Arcade (X=95) and Cargo Bay (X=140) and fry them with [Q]." % relay_count
	else:
		greeting = "Syndicate mounted 2 Surveillance Relays watching Market & Cargo Bay. Interested in jamming them for Data Chips and a Ripperdoc Rig deal?"
		options.insert(0, {"label": "[SIDE QUEST] Signal Jammer: Disable 2x Surveillance Relays", "action": "accept_sora_relays"})

	options.append({"label": "Any rumors from the Market Strip?", "action": "goto:rumors"})
	options.append({"label": "See you around, Sora.", "action": "close"})
	return _merge(header, {
		"text": greeting,
		"options": options
	})


static func _get_vance_node(node_id: String) -> Dictionary:
	var header := {
		"speaker_id": "vance",
		"speaker_name": "OLD VANCE // SCAVENGER",
		"faction_tag": "OUTSKIRTS HIGHWAY // SALVAGE RIG",
		"voice_pitch": 0.78
	}
	var qm := _qm()
	var v_status := str(qm.call("get_quest_status", "side_vance_salvage")) if qm != null else "available"
	var parts := int(qm.call("get_salvage_count")) if qm != null else 0
	var metro_on := bool(qm.call("is_metro_unlocked")) if qm != null else false

	if node_id == "quest_done":
		return _merge(header, {
			"text": "That's all 3 Salvage Parts! Take +35 Scrap, +150 Credits, and my spare Sunset Drifter jacket dye chip — tailored for the Dust-Bowl sun. Check your Safehouse Wardrobe or Wingman PDA to wear it!",
			"options": [
				{"label": "Thanks, Vance.", "action": "close"}
			]
		})
	elif node_id == "hints":
		return _merge(header, {
			"text": "Look for glowing orange turbine housings scattered out here: one near the eastern highway gantry (X=-36), one behind my camper trailer (X=-53), and one further west past the billboard (X=-64). Watch out for Syndicate outriders on the asphalt.",
			"options": [
				{"label": "Got it. Back.", "action": "goto:root"}
			]
		})

	if v_status == "completed":
		var txt := "Rig's purring nicely thanks to those salvage housings. Need spare Fusion Power Cells for your Safehouse? I can refine 25 Scrap into 1 Power Cell."
		if metro_on:
			txt += " Outskirts Metro shelter down at X=-70 is live again too — beats hoofing it through the rain."
		return _merge(header, {
			"text": txt,
			"options": [
				{"label": "[EXCHANGE] Trade 25 Scrap -> 1 Power Cell", "action": "vance_exchange_cell", "disabled": GameState.scrap < 25},
				{"label": "Take it easy, Vance.", "action": "close"}
			]
		})
	elif parts >= 3:
		return _merge(header, {
			"text": "Well look at that — you hauled back all 3 Salvage Parts in one piece! Hand 'em over and collect your cut plus a unique Sunset Drifter jacket tint.",
			"options": [
				{"label": "[TURN IN] Deliver 3x Salvage Parts (+35 Scrap, +150 Credits, Sunset Drifter Jacket)", "action": "complete_vance_quest"},
				{"label": "Hang on a second.", "action": "close"}
			]
		})
	elif v_status == "active":
		return _merge(header, {
			"text": "You've got %d/3 Salvage Parts so far. Check near the highway gantry (X=-36), behind my camper (X=-53), and by the west billboard (X=-64)." % parts,
			"options": [
				{"label": "Remind me where to check.", "action": "goto:hints"},
				{"label": "Still hunting.", "action": "close"}
			]
		})
	else:
		return _merge(header, {
			"text": "Good to see a friendly face past the smog wall. Syndicate raiders drove me off my salvage run — 3x Salvage Parts are still scattered between this camper and the highway overpass. Haul 'em back and I'll pay Scrap, Credits, and my Sunset Drifter jacket tint.",
			"options": [
				{"label": "[SIDE QUEST] I'll recover the 3x Salvage Parts.", "action": "accept_vance_quest"},
				{"label": "Where exactly did they drop?", "action": "goto:hints"},
				{"label": "Maybe later, Vance.", "action": "close"}
			]
		})


static func _get_nyx_node(node_id: String) -> Dictionary:
	var header := {
		"speaker_id": "nyx",
		"speaker_name": "BROKER NYX // D07 INFORMANT",
		"faction_tag": "DISTRICT 07 OVERPASS // SIGNAL BROKER",
		"voice_pitch": 0.96
	}
	var qm := _qm()
	var q1_active := qm != null and bool(qm.call("is_quest_active", "act2_01_slum_signal"))
	var q2_active := qm != null and bool(qm.call("is_quest_active", "act2_02_convoy_blackbox"))
	var q3_active := qm != null and bool(qm.call("is_quest_active", "act2_03_lazarus_substation"))
	var has_cipher := qm != null and bool(qm.get("has_spire_cipher"))
	var act2_done := qm != null and bool(qm.get("act2_completed"))
	var stim_full := GameState.med_stims >= GameState.max_med_stims

	match node_id:
		"convoy_brief":
			return _merge(header, {
				"text": "Here's +35 Scrap and +150 Credits to keep your blade tuned. Push east through the Stacked Neon Slums — you can climb the Y=3.5 steel catwalk tier to hack their Security Relay from above. Past the slums sits the Collapsed Highway and the wrecked armored convoy at X=+162. Pull its Blackbox.",
				"options": [
					{"label": "What's waiting past the convoy?", "action": "goto:varken_intel"},
					{"label": "Moving out into the Neon Slums.", "action": "close"}
				]
			})
		"varken_intel":
			return _merge(header, {
				"text": "Beyond the collapsed viaduct is the Lazarus Substation (X=+215). Syndicate's EXO-COMMANDER VARKEN locked himself inside with the Spire Access Cipher. Parry his yellow 3-bolt plasma salvos, dodge his red high-voltage shockwaves, and unload your charged sidearm when he staggers.",
				"options": [
					{"label": "Back.", "action": "goto:root"}
				]
			})
		"act2_done":
			return _merge(header, {
				"text": "You actually dropped Exo-Commander Varken and pulled the Spire Access Cipher! Here's your full payout: +75 Scrap, +400 Credits, +3 Data Chips, and an Overpass Crimson jacket tint. [ACT 3] SYNDICATE SPIRE & BIO-LAB is now unlocked — board via any Metro Terminal or the Spire Lift east at X=+248!",
				"options": [
					{"label": "Heading up to the Syndicate Spire now.", "action": "close"}
				]
			})

	if q3_active and has_cipher and not act2_done:
		return _merge(header, {
			"text": "That crimson signal in your rig — you brought down Exo-Commander Varken and claimed the Spire Access Cipher! Sync it to my relay and collect your Act 2 payout.",
			"options": [
				{"label": "[TURN IN] Upload Spire Access Cipher (+75 Scrap, +400 Credits, +3 Chips, Overpass Crimson)", "action": "complete_act2_03"},
				{"label": "Hold on a second.", "action": "close"}
			]
		})
	elif q1_active or (not q2_active and not q3_active and not act2_done):
		return _merge(header, {
			"text": "Welcome above the smog, runner — District 07 hasn't seen a Sector 04 train in months. A Syndicate Lazarus armored convoy slammed into the eastern Collapsed Highway at X=+162. Pull its Blackbox before Varken's sweepers torch the wreck.",
			"options": [
				{"label": "[ACCEPT] I'll track down the Crashed Convoy Blackbox (+35 Scrap, +150 Credits).", "action": "complete_act2_01"},
				{"label": "What kind of resistance is ahead?", "action": "goto:varken_intel"},
				{"label": "Just getting my bearings.", "action": "close"}
			]
		})
	elif q2_active:
		return _merge(header, {
			"text": "The wrecked armored carrier is east on the Collapsed Highway (X=+162). Use the Neon Slums elevated catwalk (Y=3.5) to flank patrols and hack the street barrier relay, then jack the glowing Convoy Blackbox.",
			"options": [
				{"label": "[STIMS FULL]" if stim_full else "[SUPPLY] Buy Field Med-Stim (+45 HP) — 65 Credits", "action": "nyx_buy_stim", "disabled": stim_full or GameState.credits < 65},
				{"label": "Intel on Exo-Commander Varken?", "action": "goto:varken_intel"},
				{"label": "Heading east now.", "action": "close"}
			]
		})
	elif q3_active:
		return _merge(header, {
			"text": "Those Convoy Blackbox routing keys confirmed it — EXO-COMMANDER VARKEN is holding the Spire Access Cipher inside the Lazarus Substation at X=+215. Bring him down and bring me that cipher.",
			"options": [
				{"label": "[STIMS FULL]" if stim_full else "[SUPPLY] Buy Field Med-Stim (+45 HP) — 65 Credits", "action": "nyx_buy_stim", "disabled": stim_full or GameState.credits < 65},
				{"label": "Tactical briefing on Varken.", "action": "goto:varken_intel"},
				{"label": "Time to break the blackout.", "action": "close"}
			]
		})
	else:
		return _merge(header, {
			"text": "District 07's overpass is ours and the Spire Access Cipher is active! Take the Metro Terminal behind me at X=-6 or ride the east Spire Lift at X=+248 straight into the Syndicate Spire & Bio-Lab.",
			"options": [
				{"label": "[STIMS FULL]" if stim_full else "[SUPPLY] Buy Field Med-Stim (+45 HP) — 65 Credits", "action": "nyx_buy_stim", "disabled": stim_full or GameState.credits < 65},
				{"label": "Stay sharp, Nyx.", "action": "close"}
			]
		})


static func _get_lyra_node(node_id: String) -> Dictionary:
	var qm := _qm()
	var lyra_spoken := qm != null and bool(qm.get("eden_lyra_spoken"))
	var eden_done := qm != null and bool(qm.call("is_quest_completed", "side_eden_01_lost_garden"))
	var pond_done := qm != null and bool(qm.call("is_eden_pond_cleared"))
	var purged := int(qm.call("get_eden_trespasser_count")) if qm != null else 0
	var plinths := int(qm.call("get_eden_plinth_count")) if qm != null else 0
	var header := {
		"speaker_id": "lyra",
		"speaker_name": "ARCHIVIST LYRA",
		"faction_tag": "BIOSPHERE VAULT EDEN-01 // KEEPER",
		"voice_pitch": 1.08
	}

	if node_id == "vault_lore":
		return _merge(header, {
			"text": "Before SpireCorp drowned Sector Zero in acid smog, pre-Syndicate ecologists sealed Cloudhaven Sky-Citadel behind a resonant veil. Now corrupted Shrine Ronin and a Tengu Blademaster have seized Spirit Pond and the Upper Celestial Dojo! Awaken Memory Plinth #1 by Spirit Pond (X=+122), climb the Grand Vermilion Stairway (X=+168..+196) to the Upper Dojo (X=+232) for Plinth #2, defeat 3 guardians, and ascend to the Summit Sky-Tree Resonance Altar (X=+344).",
			"options": [
				{"label": "I'll clear Spirit Pond and restore the Sanctuary.", "action": "close"}
			]
		})

	if eden_done:
		return _merge(header, {
			"text": "Look how bright the Sky-Tree canopy burns now, traveler. With the Syndicate scouts gone and the Resonance Altar singing again, the Verdant Sanctuary will endure for another century. Return to the Altar whenever you need your vitals and neural RAM restored.",
			"options": [
				{"label": "Tell me again how this hidden valley survived.", "action": "goto:vault_lore"},
				{"label": "Thank you, Lyra. I'll protect this place.", "action": "close"}
			]
		})

	if not lyra_spoken:
		return _merge(header, {
			"text": "Peace to you, traveler — few souls from beyond Highway 09 ever find the stone archway through the dust. I am Lyra, keeper of Biosphere Vault Eden-01. Our living sanctuary survived the Syndicate's blackout untouched... until rogue recon units slipped past the veil and corrupted Spirit Pond east of this grove.",
			"options": [
				{"label": "[ECHOES OF EDEN] Tell me about the Vault and how to restore it.", "action": "lyra_complete_intro"},
				{"label": "I'll look around first.", "action": "close"}
			]
		})

	if pond_done:
		return _merge(header, {
			"text": "The Spirit Pond and Upper Celestial Dojo are calm again, and the Old World archive is awake! Climb the final ceremonial steps to the Summit beneath the 7-Tier Celestial Pagoda and touch the Resonance Altar at X=+344 to receive Cloudhaven's blessing.",
			"options": [
				{"label": "Heading to the Resonance Altar now.", "action": "close"}
			]
		})

	return _merge(header, {
		"text": "Spirit Pond (X=+122) and the Upper Celestial Dojo above the Grand Stairway (X=+232..+282) lie east of the bathhouse. Defeat the corrupted shrine guardians (%d/3) and activate both Old World Memory Plinths (%d/2) so the Summit Resonance Altar can awaken." % [mini(3, purged), mini(2, plinths)],
		"options": [
			{"label": "Tell me about Biosphere Vault Eden-01.", "action": "goto:vault_lore"},
			{"label": "I'm on it, Lyra.", "action": "close"}
		]
	})


static func _get_kairo_node(node_id: String) -> Dictionary:
	var assist_key := ControlsGuidePanel.get_primary_key_label("companion_assist", "C")
	var header := {
		"speaker_id": "kairo",
		"speaker_name": "KAIRO // ROGUE RONIN",
		"faction_tag": "EX-SYNDICATE COURIER // COMBAT ALLY",
		"voice_pitch": 0.92
	}
	if GameState.companion_kairo_recruited:
		return _merge(header, {
			"text": "Right behind you, runner. Signal [%s] anytime you want a Blitz Disruptor Dash through their guard." % assist_key,
			"options": [
				{"label": "Let's move.", "action": "close"}
			]
		})
	match node_id:
		"line2":
			return _merge(header, {
				"text": "[2/3] Syndicate enforcers stopped fighting one-on-one when Project Lazarus went hot — they swarm with shock-batons and heavy breakers. You hold the front line; I'll flank the stragglers and shatter their guard with my plasma tanto.",
				"options": [
					{"label": "Sounds like we're chasing the same trail. ->", "action": "goto:line3"}
				]
			})
		"line3":
			return _merge(header, {
				"text": "[3/3] Say the word and I've got your six from Sector 04 all the way to District 07, the Spire, or wherever else this trail climbs. Tap [%s] in a fight and I'll blitz straight through their guard." % assist_key,
				"options": [
					{"label": "[RECRUIT KAIRO] Watch my back — you're with me.", "action": "recruit_kairo"},
					{"label": "Hold tight here for now.", "action": "close"}
				]
			})
		_:
			return _merge(header, {
				"text": "[1/3] Rain's got eyes tonight, runner. Name's Kairo — ran encrypted packets for SpireCorp until I cracked one manifest too many and saw what they're harvesting out of Sector Zero.",
				"options": [
					{"label": "You're hunting Syndicate leads too? ->", "action": "goto:line2"},
					{"label": "[RECRUIT KAIRO] Skip the pitch — watch my six.", "action": "recruit_kairo"},
					{"label": "Stay in the shadows.", "action": "close"}
				]
			})


static func _get_lazarus_mainframe_node(node_id: String) -> Dictionary:
	match node_id:
		"step2":
			return {
				"speaker_id": "nyx",
				"speaker_name": "BROKER NYX // OVERPASS COMMS",
				"faction_tag": "ENCRYPTED SPIRE UPLINK [2/3]",
				"voice_pitch": 0.96,
				"text": "[2/3] Wait, runner — Mara's right that broadcasting exposes SpireCorp, but it also puts every corporate hunter on our backs. There's a cleaner cut: trigger Protocol Zero's hard-purge right now, incinerate Project Lazarus and every Syndicate ledger, and vanish off-grid.",
				"options": [
					{"label": "[PROCEED TO MAINFRAME] Execute Protocol Zero ->", "action": "goto:step3"}
				]
			}
		"step3":
			return {
				"speaker_id": "mara",
				"speaker_name": "LAZARUS MAINFRAME // PROTOCOL ZERO",
				"faction_tag": "EXECUTIVE CORE OVERRIDE [3/3]",
				"voice_pitch": 1.0,
				"text": "[3/3] PROTOCOL ZERO ARMED. Director Vex's neural locks are broken and Sector Zero's fate rests on your command:",
				"options": [
					{"label": "[BROADCAST THE TRUTH] Expose Syndicate globally & liberate Sector 04", "action": "ending_broadcast"},
					{"label": "[PURGE THE GRID] Hard-wipe Project Lazarus & vanish off-grid", "action": "ending_purge"}
				]
			}
		_:
			return {
				"speaker_id": "mara",
				"speaker_name": "DR. MARA // ENCRYPTED COMMS",
				"faction_tag": "ROOFTOP SAFEHOUSE LINK [1/3]",
				"voice_pitch": 1.04,
				"text": "[1/3] You brought down Director Vex! I'm reading live telemetry from the Lazarus Mainframe — every neural harvest file from Sector Zero is unencrypted right in front of you. Route that archive to the city relays and SpireCorp collapses tonight.",
				"options": [
					{"label": "[CONTINUE COMMS] Hear Broker Nyx's channel ->", "action": "goto:step2"}
				]
			}


static func _get_citizen_node(opts: Dictionary) -> Dictionary:
	var cname := str(opts.get("npc_name", "Street Citizen"))
	var speaker_id := str(opts.get("speaker_id", "citizen"))
	var line := str(opts.get("talk_line", "Rain never stops in Sector Zero. Keep your visor dry and watch the alleys."))
	var qm := _qm()
	if qm != null and bool(qm.get("act1_completed")):
		line = "Heard the Metro trains are rolling again! Someone finally broke the Syndicate quarantine at T-Mart."
	return {
		"speaker_id": speaker_id,
		"speaker_name": cname.to_upper(),
		"faction_tag": "SECTOR ZERO RESIDENT",
		"voice_pitch": 1.0,
		"text": line,
		"options": [
			{"label": "Stay safe out here.", "action": "close"}
		]
	}


static func _merge(base: Dictionary, extra: Dictionary) -> Dictionary:
	var d := base.duplicate(true)
	for k in extra.keys():
		d[k] = extra[k]
	return d
