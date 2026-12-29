extends Node

## Act 1 Main Storyline ("Protocol Blackout") & Optional Side Quest Engine.
## Persists cleanly via SaveManager and drives HUD objectives, NPC markers,
## dialogue progression, and Wingman PDA QUESTS & INTEL/LORE views.

signal quests_changed
signal quest_started(quest_id: String, title: String)
signal quest_step_updated(quest_id: String, objective_text: String)
signal quest_completed(quest_id: String, title: String)

const MAIN_QUEST_ORDER: Array[String] = [
	"act1_01_reconnect",
	"act1_02_bunker_core",
	"act1_03_mara_decode",
	"act1_04_safehouse_power",
	"act1_05_tmart_breach"
]

const ACT2_QUEST_ORDER: Array[String] = [
	"act2_01_slum_signal",
	"act2_02_convoy_blackbox",
	"act2_03_lazarus_substation"
]

const ACT3_QUEST_ORDER: Array[String] = [
	"act3_01_spire_breach",
	"act3_02_reactor_descent",
	"act3_03_protocol_zero"
]

const SIDE_QUEST_ORDER: Array[String] = [
	"side_vance_salvage",
	"side_sora_relays",
	"side_eden_01_lost_garden"
]

const QUEST_SPECS: Dictionary = {
	"act1_01_reconnect": {
		"title": "DEAD SIGNAL",
		"act": "ACT 1 // PROTOCOL BLACKOUT",
		"giver": "Fixer Kael",
		"summary": "Meet Fixer Kael in Neon Rain Alley (X=+12.5) to investigate the Syndicate blackout locking down Sector Zero.",
		"reward_text": "+25 Scrap, +100 Credits",
		"steps": [
			"Speak with Fixer Kael in Neon Rain Alley (X ≈ +12)"
		]
	},
	"act1_02_bunker_core": {
		"title": "INTO THE DARK",
		"act": "ACT 1 // PROTOCOL BLACKOUT",
		"giver": "Fixer Kael",
		"summary": "Descend into the Underground Industrial Bunker (X=22, Y=-6.0), fight or bypass Syndicate guards, and extract the Encrypted Relay Core.",
		"reward_text": "Relay Core, +1 Power Cell, +30 Scrap",
		"steps": [
			"Descend into Underground Bunker (X=22) & extract Encrypted Relay Core"
		]
	},
	"act1_03_mara_decode": {
		"title": "BACK-ALLEY DIAGNOSTICS",
		"act": "ACT 1 // PROTOCOL BLACKOUT",
		"giver": "Dr. Mara",
		"summary": "Bring the Encrypted Relay Core to Dr. Mara inside her Night Market Clinic (X=60) to decrypt the Syndicate archive.",
		"reward_text": "Generator Schematics, Project Lazarus Intel",
		"steps": [
			"Bring Relay Core to Dr. Mara in Night Market Clinic (X=60)"
		]
	},
	"act1_04_safehouse_power": {
		"title": "LIGHT THE SAFEHOUSE",
		"act": "ACT 1 // PROTOCOL BLACKOUT",
		"giver": "Dr. Mara",
		"summary": "Return to the Rooftop Safehouse Hub (X=-20.5) and build the Power Generator to restore lights and power Tactical Workbench upgrades.",
		"reward_text": "Safehouse Grid Online, Workbench Upgrades, +50 Credits",
		"steps": [
			"Return to Rooftop Safehouse (X=-20.5) & build Power Generator"
		]
	},
	"act1_05_tmart_breach": {
		"title": "BREAK QUARANTINE",
		"act": "ACT 1 // PROTOCOL BLACKOUT",
		"giver": "Dr. Mara",
		"summary": "Enter T-Mart Mall (X=144.2), defeat the Syndicate Boss guarding the atrium for the Metro Override Keycard, and unlock the METRO Station Terminal.",
		"reward_text": "Sector Transit System Unlocked, +40 Scrap, +250 Credits, +2 Data Chips",
		"steps": [
			"Enter T-Mart Mall (X=144.2) & defeat Syndicate Boss for Metro Keycard",
			"Bring Metro Override Keycard to METRO Station Terminal (X ≈ +145)"
		]
	},
	"act2_01_slum_signal": {
		"title": "THE HARBOR BLACKOUT",
		"act": "ACT 2 // PORT SECTOR 07",
		"giver": "Chief Rourke & Broker Nyx",
		"summary": "Arrive in Port Sector 07 Container Harbor and speak with Port Foreman Rourke (X=+24) or Broker Nyx (X=+92) to uncover why the Syndicate's Lazarus Siphon is draining the harbor grid.",
		"reward_text": "+35 Scrap, +150 Credits",
		"steps": [
			"Speak with Chief Rourke (X ≈ +24) or Broker Nyx (X ≈ +92) in Port Sector 07"
		]
	},
	"act2_02_convoy_blackbox": {
		"title": "SEVER THE SIPHON",
		"act": "ACT 2 // PORT SECTOR 07",
		"giver": "Chief Rourke & Broker Nyx",
		"summary": "Fight through Berth 03 Freight Corridor & the Heavy Lift Yard and sabotage both armored Lazarus Siphon Relays (X=+192 & X=+288) using [E] or [Q] to break the high-voltage lockout on SPIRE LIFT A3.",
		"reward_text": "+45 Scrap, +2 Data Chips, +1 Power Cell",
		"steps": [
			"Sabotage Lazarus Siphon Relays at Berth 03 (X=+192) & Heavy Lift Yard (X=+288) (%d/2)"
		]
	},
	"act2_03_lazarus_substation": {
		"title": "BLACKOUT BREAKER",
		"act": "ACT 2 // PORT SECTOR 07",
		"giver": "Harbor Resistance",
		"summary": "With both Siphon Relays offline, defeat EXO-COMMANDER VARKEN at the Berth 05 Pierhead Arena (X=+344) to break the Spire lockout, claim the Copper Forge tint, and board SPIRE LIFT A3 (X=+372).",
		"reward_text": "+60 Scrap, +250 Credits, +2 Data Chips, Copper Forge & Overpass Crimson Tints",
		"steps": [
			"Defeat EXO-COMMANDER VARKEN at Berth 05 Pierhead Arena (X ≈ +344)",
			"Board SPIRE LIFT A3 (X ≈ +372) to Syndicate Spire or report to Nyx / Rourke"
		]
	},
	"act3_01_spire_breach": {
		"title": "ABOVE THE CLOUDS",
		"act": "ACT 3 // PROTOCOL ZERO",
		"giver": "Dr. Mara & Dr. Elena Vance",
		"summary": "Ascend into Syndicate Spire, pass the Panoramic Sky-Lift Atrium & Lazarus Bio-Lab (speak with Dr. Elena Vance at X=+104), and hack the Neural Override Console (X=+206) inside the Neural Server Spire to drop Blast Gate #2.",
		"reward_text": "+60 Scrap, +300 Credits, +2 Data Chips, Project Lazarus Archive",
		"steps": [
			"Enter Syndicate Spire, meet Dr. Elena Vance (X=+104) & hack Neural Override (X=+206)"
		]
	},
	"act3_02_reactor_descent": {
		"title": "THE LAZARUS CORE",
		"act": "ACT 3 // PROTOCOL ZERO",
		"giver": "Dr. Elena Vance & Broker Nyx",
		"summary": "Fight through the Director's Observation Gallery, breach the Reactor Blast Vault (X=+308), and defeat DIRECTOR ORLOV // LAZARUS PRIME inside the Crimson Reactor Core (X=+352).",
		"reward_text": "+100 Scrap, +600 Credits, +4 Data Chips",
		"steps": [
			"Breach Reactor Blast Vault (X=+308) & defeat DIRECTOR ORLOV // LAZARUS PRIME (X=+352)"
		]
	},
	"act3_03_protocol_zero": {
		"title": "SECTOR ZERO",
		"act": "ACT 3 // PROTOCOL ZERO",
		"giver": "Dr. Mara & Broker Nyx",
		"summary": "Activate the Lazarus Mainframe Core (X=+372.0) to execute Protocol Zero and dismantle Syndicate control over Sector Zero.",
		"reward_text": "Lazarus Ghost Wardrobe Tint, Campaign Finale & Free Roam",
		"steps": [
			"Activate Lazarus Mainframe Core (X ≈ +372) to execute Protocol Zero"
		]
	},
	"side_vance_salvage": {
		"title": "HIGHWAY SALVAGE",
		"act": "SIDE CONTRACT // OUTSKIRTS",
		"giver": "Old Vance",
		"summary": "Recover 3x Salvage Parts scattered near the Outskirts camper trailer and highway overpass for Old Vance.",
		"reward_text": "+35 Scrap, +150 Credits, Sunset Drifter Jacket Tint",
		"steps": [
			"Recover Salvage Parts near Outskirts camper & overpass (%d/3)",
			"Return 3x Salvage Parts to Old Vance at Outskirts Camper (X=-53.2)"
		]
	},
	"side_sora_relays": {
		"title": "SIGNAL JAMMER",
		"act": "SIDE CONTRACT // NIGHT MARKET",
		"giver": "Sora",
		"summary": "Hack/disable 2x Syndicate Surveillance Relays in Night Market and Cargo Bay using [Q] to blind Syndicate tracking.",
		"reward_text": "+3 Data Chips, +75 Credits, Ripperdoc Rig Discount/Unlock",
		"steps": [
			"Hack/disable Syndicate Surveillance Relays in Market & Cargo Bay (%d/2)",
			"Report back to Sora in Night Market (X=64.2)"
		]
	},
	"side_eden_01_lost_garden": {
		"title": "ECHOES OF EDEN",
		"act": "SIDE ARC // CLOUDHAVEN SKY-CITADEL",
		"giver": "Archivist Lyra",
		"summary": "Travel west down Old Harvest Road through the Golden Wheat Farmland to the Cloudhaven Sky-Gate (X=-154), speak with Archivist Lyra, purge the Shrine intrusion at Spirit Pond, activate both Old World Memory Plinths, and attune at the Sky-Tree Resonance Altar.",
		"reward_text": "+25 Permanent Max HP Blessing, +50 Scrap, +250 Credits, +2 Data Chips, Eden Auric Jacket Tint",
		"steps": [
			"Speak with Archivist Lyra in Cloud-Market Plaza (X ≈ +64)",
			"Purge Shrine Guardians (%d/3) & activate Memory Plinths (%d/2) at Spirit Pond & Upper Dojo",
			"Climb to the Summit & attune at the Sky-Tree Resonance Altar (X ≈ +344)"
		]
	}
}

var quest_statuses: Dictionary = {}
var quest_steps: Dictionary = {}

# Narrative & key-item progression flags
var has_relay_core: bool = false
var relay_core_decoded: bool = false
var generator_schematics_unlocked: bool = false
var has_metro_keycard: bool = false
var metro_unlocked: bool = false
var act1_completed: bool = false

# Act 2 ("The Blackout Corridor / Protocol Lazarus") narrative & key-item progression flags
var d07_rourke_spoken: bool = false
var d07_siphon_relays_sabotaged: Array[String] = []
var d07_varken_reward_granted: bool = false
var has_convoy_blackbox: bool = false
var has_spire_cipher: bool = false
var act2_completed: bool = false

# Act 3 ("Protocol Zero") narrative & climax progression flags
var spire_elena_spoken: bool = false
var spire_biolab_overridden: bool = false
var lazarus_prime_defeated: bool = false
var act3_completed: bool = false
var ending_choice: String = ""

# Side-quest tracking
var salvage_parts_collected: Array[String] = []
var surveillance_relays_disabled: Array[String] = []
var ripperdoc_discount_unlocked: bool = false

# Verdant Sanctuary ("Echoes of Eden") side-arc tracking
var eden_lyra_spoken: bool = false
var eden_trespassers_purged: Array[String] = []
var eden_plinths_activated: Array[String] = []
var eden_altar_attuned: bool = false


func _ready() -> void:
	reset_quests(false)


func get_western_rumor_entry() -> Dictionary:
	return {
		"title": "RUMOR: WESTERN PERIMETER GATE (<- LEFT) — OLD HARVEST ROAD",
		"body": "Drifters at the Western Perimeter Arch (X=-18, west of Safehouse) say the acid rain stops past the smog wall — opening into 140m of sunlit golden wheat farmland, Homesteader Tessa's barn, and an ancient Sky-Gate to Cloudhaven at the end of the valley."
	}


func reset_quests(emit_signals: bool = true) -> void:
	quest_statuses = {
		"act1_01_reconnect": "active",
		"act1_02_bunker_core": "locked",
		"act1_03_mara_decode": "locked",
		"act1_04_safehouse_power": "locked",
		"act1_05_tmart_breach": "locked",
		"act2_01_slum_signal": "locked",
		"act2_02_convoy_blackbox": "locked",
		"act2_03_lazarus_substation": "locked",
		"act3_01_spire_breach": "locked",
		"act3_02_reactor_descent": "locked",
		"act3_03_protocol_zero": "locked",
		"side_vance_salvage": "available",
		"side_sora_relays": "available",
		"side_eden_01_lost_garden": "available"
	}
	quest_steps = {
		"act1_01_reconnect": 0,
		"act1_02_bunker_core": 0,
		"act1_03_mara_decode": 0,
		"act1_04_safehouse_power": 0,
		"act1_05_tmart_breach": 0,
		"act2_01_slum_signal": 0,
		"act2_02_convoy_blackbox": 0,
		"act2_03_lazarus_substation": 0,
		"act3_01_spire_breach": 0,
		"act3_02_reactor_descent": 0,
		"act3_03_protocol_zero": 0,
		"side_vance_salvage": 0,
		"side_sora_relays": 0,
		"side_eden_01_lost_garden": 0
	}
	has_relay_core = false
	relay_core_decoded = false
	generator_schematics_unlocked = false
	has_metro_keycard = false
	metro_unlocked = false
	act1_completed = false
	d07_rourke_spoken = false
	d07_siphon_relays_sabotaged.clear()
	d07_varken_reward_granted = false
	has_convoy_blackbox = false
	has_spire_cipher = false
	act2_completed = false
	spire_elena_spoken = false
	spire_biolab_overridden = false
	lazarus_prime_defeated = false
	act3_completed = false
	ending_choice = ""
	salvage_parts_collected.clear()
	surveillance_relays_disabled.clear()
	ripperdoc_discount_unlocked = false
	eden_lyra_spoken = false
	eden_trespassers_purged.clear()
	eden_plinths_activated.clear()
	eden_altar_attuned = false
	if emit_signals:
		_notify_all("act1_01_reconnect")


func export_save_data() -> Dictionary:
	return {
		"quest_statuses": quest_statuses.duplicate(true),
		"quest_steps": quest_steps.duplicate(true),
		"has_relay_core": has_relay_core,
		"relay_core_decoded": relay_core_decoded,
		"generator_schematics_unlocked": generator_schematics_unlocked,
		"has_metro_keycard": has_metro_keycard,
		"metro_unlocked": metro_unlocked,
		"act1_completed": act1_completed,
		"d07_rourke_spoken": d07_rourke_spoken,
		"d07_siphon_relays_sabotaged": d07_siphon_relays_sabotaged.duplicate(),
		"d07_varken_reward_granted": d07_varken_reward_granted,
		"has_convoy_blackbox": has_convoy_blackbox,
		"has_spire_cipher": has_spire_cipher,
		"act2_completed": act2_completed,
		"spire_elena_spoken": spire_elena_spoken,
		"spire_biolab_overridden": spire_biolab_overridden,
		"lazarus_prime_defeated": lazarus_prime_defeated,
		"act3_completed": act3_completed,
		"ending_choice": ending_choice,
		"salvage_parts_collected": salvage_parts_collected.duplicate(),
		"surveillance_relays_disabled": surveillance_relays_disabled.duplicate(),
		"ripperdoc_discount_unlocked": ripperdoc_discount_unlocked,
		"eden_lyra_spoken": eden_lyra_spoken,
		"eden_trespassers_purged": eden_trespassers_purged.duplicate(),
		"eden_plinths_activated": eden_plinths_activated.duplicate(),
		"eden_altar_attuned": eden_altar_attuned
	}


func import_save_data(data: Dictionary) -> void:
	reset_quests(false)
	if data.is_empty():
		_notify_all(get_active_main_quest_id())
		return

	var saved_statuses: Variant = data.get("quest_statuses", {})
	if saved_statuses is Dictionary:
		for qid in (saved_statuses as Dictionary).keys():
			if quest_statuses.has(qid):
				quest_statuses[qid] = str(saved_statuses[qid])

	var saved_steps: Variant = data.get("quest_steps", {})
	if saved_steps is Dictionary:
		for qid in (saved_steps as Dictionary).keys():
			if quest_steps.has(qid):
				quest_steps[qid] = int(saved_steps[qid])

	has_relay_core = bool(data.get("has_relay_core", false))
	relay_core_decoded = bool(data.get("relay_core_decoded", false))
	generator_schematics_unlocked = bool(data.get("generator_schematics_unlocked", false))
	has_metro_keycard = bool(data.get("has_metro_keycard", false))
	metro_unlocked = bool(data.get("metro_unlocked", false))
	act1_completed = bool(data.get("act1_completed", false))
	d07_rourke_spoken = bool(data.get("d07_rourke_spoken", false))
	d07_varken_reward_granted = bool(data.get("d07_varken_reward_granted", false))
	d07_siphon_relays_sabotaged.clear()
	var d07_sr_raw: Variant = data.get("d07_siphon_relays_sabotaged", [])
	if d07_sr_raw is Array:
		for rid_d07 in d07_sr_raw:
			d07_siphon_relays_sabotaged.append(str(rid_d07))
	has_convoy_blackbox = bool(data.get("has_convoy_blackbox", false))
	has_spire_cipher = bool(data.get("has_spire_cipher", false))
	act2_completed = bool(data.get("act2_completed", false))
	# Backwards save compatibility: existing saves past Act 2 Q2 or with Varken defeated stay unlocked!
	if (has_convoy_blackbox or act2_completed or is_quest_completed("act2_02_convoy_blackbox") or has_spire_cipher):
		for rid_def in ["d07_siphon_1", "d07_siphon_2"]:
			if not d07_siphon_relays_sabotaged.has(rid_def):
				d07_siphon_relays_sabotaged.append(rid_def)
	spire_elena_spoken = bool(data.get("spire_elena_spoken", false))
	spire_biolab_overridden = bool(data.get("spire_biolab_overridden", false))
	lazarus_prime_defeated = bool(data.get("lazarus_prime_defeated", false))
	act3_completed = bool(data.get("act3_completed", false))
	ending_choice = str(data.get("ending_choice", ""))
	ripperdoc_discount_unlocked = bool(data.get("ripperdoc_discount_unlocked", false))

	# Backward-compatibility migration: if Act 1 is already complete in an older save, auto-activate Act 2 Quest 1!
	if (act1_completed or is_quest_completed("act1_05_tmart_breach")) and get_quest_status("act2_01_slum_signal") == "locked" and not act2_completed:
		quest_statuses["act2_01_slum_signal"] = "active"
		quest_steps["act2_01_slum_signal"] = 0
		var gs_mig := _gs()
		if gs_mig != null and not gs_mig.unlocked_districts.has("act2_district07"):
			gs_mig.unlocked_districts.append("act2_district07")

	# Backward-compatibility migration: if Act 2 is already complete in an older save, auto-activate Act 3 Quest 1!
	if (act2_completed or is_quest_completed("act2_03_lazarus_substation")) and get_quest_status("act3_01_spire_breach") == "locked" and not act3_completed:
		quest_statuses["act3_01_spire_breach"] = "active"
		quest_steps["act3_01_spire_breach"] = 0
		var gs_mig3 := _gs()
		if gs_mig3 != null and not gs_mig3.unlocked_districts.has("act3_syndicate_spire"):
			gs_mig3.unlocked_districts.append("act3_syndicate_spire")

	salvage_parts_collected.clear()
	var sp_raw: Variant = data.get("salvage_parts_collected", [])
	if sp_raw is Array:
		for pid in sp_raw:
			salvage_parts_collected.append(str(pid))

	surveillance_relays_disabled.clear()
	var sr_raw: Variant = data.get("surveillance_relays_disabled", [])
	if sr_raw is Array:
		for rid in sr_raw:
			surveillance_relays_disabled.append(str(rid))

	eden_lyra_spoken = bool(data.get("eden_lyra_spoken", false))
	eden_altar_attuned = bool(data.get("eden_altar_attuned", false))
	eden_trespassers_purged.clear()
	var et_raw: Variant = data.get("eden_trespassers_purged", [])
	if et_raw is Array:
		for eid in et_raw:
			eden_trespassers_purged.append(str(eid))
	eden_plinths_activated.clear()
	var ep_raw: Variant = data.get("eden_plinths_activated", [])
	if ep_raw is Array:
		for pid2 in ep_raw:
			eden_plinths_activated.append(str(pid2))

	_sync_legacy_game_state_stage()
	_notify_all(get_active_main_quest_id())


func get_quest_status(quest_id: String) -> String:
	return str(quest_statuses.get(quest_id, "locked"))


func is_quest_active(quest_id: String) -> bool:
	return get_quest_status(quest_id) == "active"


func is_quest_completed(quest_id: String) -> bool:
	return get_quest_status(quest_id) == "completed"


func get_quest_step(quest_id: String) -> int:
	return int(quest_steps.get(quest_id, 0))


func get_active_main_quest_id() -> String:
	for qid in MAIN_QUEST_ORDER:
		if get_quest_status(qid) == "active":
			return qid
	for qid2 in ACT2_QUEST_ORDER:
		if get_quest_status(qid2) == "active":
			return qid2
	for qid3 in ACT3_QUEST_ORDER:
		if get_quest_status(qid3) == "active":
			return qid3
	return ""


func is_metro_unlocked() -> bool:
	return metro_unlocked


func has_metro_keycard_item() -> bool:
	return has_metro_keycard


func are_generator_schematics_unlocked() -> bool:
	return generator_schematics_unlocked


func get_salvage_count() -> int:
	return salvage_parts_collected.size()


func get_relay_disabled_count() -> int:
	return surveillance_relays_disabled.size()


func get_d07_siphon_count() -> int:
	return d07_siphon_relays_sabotaged.size()


func are_d07_siphons_offline() -> bool:
	var gs := _gs()
	if act2_completed or has_spire_cipher or (gs != null and gs.varken_defeated):
		return true
	return d07_siphon_relays_sabotaged.size() >= 2


func get_eden_trespasser_count() -> int:
	return eden_trespassers_purged.size()


func get_eden_plinth_count() -> int:
	return eden_plinths_activated.size()


func is_eden_pond_cleared() -> bool:
	return eden_trespassers_purged.size() >= 3 and eden_plinths_activated.size() >= 2


func can_attune_eden_altar() -> bool:
	return eden_lyra_spoken and is_eden_pond_cleared()


func is_mara_relocated() -> bool:
	var gs := _gs()
	return gs != null and bool(gs.stations.get("ripperdoc_rig", false))


func get_quest_step_text(quest_id: String) -> String:
	var spec: Dictionary = QUEST_SPECS.get(quest_id, {})
	var steps: Array = spec.get("steps", [])
	if steps.is_empty():
		return ""
	var idx := clampi(get_quest_step(quest_id), 0, steps.size() - 1)
	var raw := str(steps[idx])
	if quest_id == "act1_03_mara_decode" and idx == 0 and is_mara_relocated():
		return "Bring Relay Core to Dr. Mara at Rooftop Safehouse (X=-7)"
	if quest_id == "act2_02_convoy_blackbox" and idx == 0:
		return raw % mini(2, d07_siphon_relays_sabotaged.size())
	if quest_id == "side_vance_salvage" and idx == 0:
		return raw % mini(3, salvage_parts_collected.size())
	if quest_id == "side_sora_relays" and idx == 0:
		return raw % mini(2, surveillance_relays_disabled.size())
	if quest_id == "side_eden_01_lost_garden" and idx == 1:
		return raw % [mini(3, eden_trespassers_purged.size()), mini(2, eden_plinths_activated.size())]
	return raw


func _is_player_in_eden_sanctuary() -> bool:
	if get_tree() != null and get_tree().current_scene != null:
		var sp := get_tree().current_scene.scene_file_path
		if sp.ends_with("eden_sanctuary.tscn"):
			return true
		if not sp.is_empty():
			return false
	var zm := get_node_or_null("/root/ZoneManager")
	return zm != null and str(zm.get("current_zone_scene")).ends_with("eden_sanctuary.tscn")


func get_hud_objective_text() -> String:
	if _is_player_in_eden_sanctuary() and is_quest_active("side_eden_01_lost_garden"):
		return "[ECHOES OF EDEN] %s" % get_quest_step_text("side_eden_01_lost_garden")

	var active_main := get_active_main_quest_id()
	if not active_main.is_empty():
		var spec: Dictionary = QUEST_SPECS.get(active_main, {})
		return "[%s] %s" % [str(spec.get("title", "OBJECTIVE")), get_quest_step_text(active_main)]

	if is_quest_active("side_eden_01_lost_garden"):
		return "[ECHOES OF EDEN] %s" % get_quest_step_text("side_eden_01_lost_garden")
	if is_quest_active("side_vance_salvage"):
		return "[HIGHWAY SALVAGE] %s" % get_quest_step_text("side_vance_salvage")
	if is_quest_active("side_sora_relays"):
		return "[SIGNAL JAMMER] %s" % get_quest_step_text("side_sora_relays")

	if act3_completed:
		return "ACT 3 COMPLETE // PROTOCOL ZERO EXECUTED — FREE ROAM"
	if act2_completed:
		return "[ABOVE THE CLOUDS] Travel to Syndicate Spire & Bio-Lab via Metro or D07 Spire Lift"
	var gs := _gs()
	if gs != null and not gs.boss_defeated:
		return "ACT 1 COMPLETE // Travel to District 07 via Metro or defeat Sector Juggernaut"
	return "ACT 1 COMPLETE — Travel to District 07 via Metro Transit"


func get_npc_marker(npc_id: String) -> String:
	match npc_id:
		"kael":
			if is_quest_active("act1_01_reconnect"):
				return "available"
		"mara", "vex":
			if is_quest_active("act1_03_mara_decode") and has_relay_core:
				return "turnin"
		"nyx", "rourke":
			if is_quest_active("act2_01_slum_signal"):
				return "available"
			if is_quest_active("act2_03_lazarus_substation") and has_spire_cipher and not act2_completed:
				return "turnin"
		"vance":
			if is_quest_completed("side_vance_salvage"):
				return ""
			if salvage_parts_collected.size() >= 3:
				return "turnin"
			if get_quest_status("side_vance_salvage") == "available":
				return "available"
		"sora":
			if is_quest_completed("side_sora_relays"):
				return ""
			if surveillance_relays_disabled.size() >= 2:
				return "turnin"
			if get_quest_status("side_sora_relays") == "available":
				return "available"
		"lyra":
			if is_quest_completed("side_eden_01_lost_garden"):
				return ""
			if not eden_lyra_spoken:
				return "available"
		"elena":
			if spire_elena_spoken or spire_biolab_overridden or act3_completed:
				return ""
			return "available"
	return ""


func is_prop_quest_target(prop_kind: int, extra_id: String = "") -> bool:
	match prop_kind:
		InteractableProp.PropKind.RELAY_CORE_TERMINAL:
			return is_quest_active("act1_02_bunker_core") and not has_relay_core
		InteractableProp.PropKind.SALVAGE_PART:
			return not is_quest_completed("side_vance_salvage") and not salvage_parts_collected.has(extra_id)
		InteractableProp.PropKind.SURVEILLANCE_RELAY:
			return not is_quest_completed("side_sora_relays") and not surveillance_relays_disabled.has(extra_id)
		InteractableProp.PropKind.METRO_TERMINAL:
			return (is_quest_active("act1_05_tmart_breach") and has_metro_keycard and not metro_unlocked) or (is_quest_active("act2_03_lazarus_substation") and has_spire_cipher and not act2_completed)
		InteractableProp.PropKind.CONVOY_BLACKBOX:
			return is_quest_active("act2_02_convoy_blackbox") and not has_convoy_blackbox
		InteractableProp.PropKind.SIPHON_RELAY:
			return is_quest_active("act2_02_convoy_blackbox") and not d07_siphon_relays_sabotaged.has(extra_id)
		InteractableProp.PropKind.SPIRE_LIFT:
			return is_quest_active("act3_01_spire_breach") or (is_quest_active("act2_03_lazarus_substation") and has_spire_cipher)
		InteractableProp.PropKind.BIOLAB_OVERRIDE:
			return is_quest_active("act3_01_spire_breach") and not spire_biolab_overridden
		InteractableProp.PropKind.LAZARUS_MAINFRAME:
			return is_quest_active("act3_03_protocol_zero") and not act3_completed
		InteractableProp.PropKind.EDEN_MEMORY_PLINTH:
			return is_quest_active("side_eden_01_lost_garden") and eden_lyra_spoken and not eden_plinths_activated.has(extra_id)
		InteractableProp.PropKind.EDEN_RESONANCE_ALTAR:
			return is_quest_active("side_eden_01_lost_garden") and can_attune_eden_altar() and not eden_altar_attuned
		InteractableProp.PropKind.DOOR_PORTAL:
			if extra_id == "clinic":
				return is_quest_active("act1_03_mara_decode") and has_relay_core and not is_mara_relocated()
			if extra_id == "tmart":
				return is_quest_active("act1_05_tmart_breach") and not has_metro_keycard
	return false


func is_station_quest_target(station_id: String) -> bool:
	if station_id == "power_generator":
		return is_quest_active("act1_04_safehouse_power")
	return false


# --- ACT 1 MAIN CAMPAIGN ACTIONS ---

func complete_kael_reconnect() -> bool:
	if not is_quest_active("act1_01_reconnect"):
		return false

	_complete_quest("act1_01_reconnect")
	var gs := _gs()
	if gs != null:
		gs.add_loot(25, 0, 0, 0, Vector3.INF, 100)
		gs.unlock_lore("lore_kael_brief")
		gs.push_notification("QUEST COMPLETE: DEAD SIGNAL (+25 SCRAP, +100 CREDITS)")

	_start_quest("act1_02_bunker_core", 0)
	_sync_legacy_game_state_stage()
	_persist()
	return true


func extract_bunker_relay_core(world_pos: Vector3 = Vector3.INF) -> bool:
	if has_relay_core or is_quest_completed("act1_02_bunker_core"):
		return false
	# Ensure linear progression if triggered directly in testing
	if is_quest_active("act1_01_reconnect"):
		complete_kael_reconnect()

	has_relay_core = true
	_complete_quest("act1_02_bunker_core")

	var gs := _gs()
	if gs != null:
		gs.add_loot(30, 0, 1, 0, world_pos, 0)
		gs.unlock_lore("lore_bunker_relay")
		gs.push_notification("RELAY CORE EXTRACTED (+1 POWER CELL, +30 SCRAP)")
		if gs.has_method("mark_radio_beat_seen") and bool(gs.call("mark_radio_beat_seen", "act1_bunker_core_extracted", false)):
			gs.call("push_radio_comms", "kael", "FIXER KAEL // ENCRYPTED LINE", "Syndicate trace just spiked off the bunker bus — they know the core is out. Get topside.", 4.2)
			gs.call("push_radio_comms", "director_vex", "DIRECTOR ORLOV // OVERRIDE FEED", "Cute trick pulling my relay, runner. Seal Sector 04 — I want that core back in pieces.", 4.5)

	_start_quest("act1_03_mara_decode", 0)
	_sync_legacy_game_state_stage()
	_persist()
	return true


func complete_mara_decode() -> bool:
	if not is_quest_active("act1_03_mara_decode") and not (has_relay_core and not relay_core_decoded):
		return false

	relay_core_decoded = true
	generator_schematics_unlocked = true
	_complete_quest("act1_03_mara_decode")

	var gs := _gs()
	if gs != null:
		gs.unlock_lore("lore_project_lazarus")
		gs.push_notification("PROJECT LAZARUS DECODED — SAFEHOUSE GENERATOR SCHEMATICS UNLOCKED!")

	_start_quest("act1_04_safehouse_power", 0)
	_sync_legacy_game_state_stage()
	_persist()
	return true


func on_station_built(station_id: String) -> void:
	if station_id == "power_generator" and is_quest_active("act1_04_safehouse_power"):
		_complete_quest("act1_04_safehouse_power")
		var gs := _gs()
		if gs != null:
			gs.add_loot(0, 0, 0, 0, Vector3.INF, 50)
			gs.push_notification("SAFEHOUSE POWER ONLINE — WORKBENCH UPGRADES UNLOCKED! (+50 CREDITS)")
		_start_quest("act1_05_tmart_breach", 0)
		_sync_legacy_game_state_stage()
	elif station_id == "ripperdoc_rig":
		# Dr. Mara relocates to the Rooftop Safehouse; refresh HUD/PDA objective text & clinic/NPC markers.
		_notify_all(get_active_main_quest_id())
	_persist()


func on_tmart_boss_defeated() -> void:
	if has_metro_keycard:
		return
	has_metro_keycard = true
	if is_quest_active("act1_05_tmart_breach"):
		quest_steps["act1_05_tmart_breach"] = 1
		var step_txt := get_quest_step_text("act1_05_tmart_breach")
		quest_step_updated.emit("act1_05_tmart_breach", step_txt)
	var gs := _gs()
	if gs != null:
		gs.push_notification("METRO OVERRIDE KEYCARD ACQUIRED — Return to METRO Terminal (X ≈ +145)!")
	_sync_legacy_game_state_stage()
	quests_changed.emit()
	_persist()


func collect_metro_keycard(world_pos: Vector3 = Vector3.INF) -> void:
	var was_missing := not has_metro_keycard
	on_tmart_boss_defeated()
	var gs := _gs()
	if was_missing and gs != null and world_pos != Vector3.INF:
		gs.spawn_floating_text(world_pos + Vector3(0, 1.5, 0), "+METRO OVERRIDE KEYCARD", Color("#74fff3"))


func ensure_tmart_keycard_collected_if_boss_dead() -> void:
	var gs := _gs()
	if gs != null and gs.boss2_defeated and not has_metro_keycard:
		on_tmart_boss_defeated()


func unlock_metro_with_keycard() -> bool:
	if metro_unlocked:
		return true
	if not has_metro_keycard:
		return false

	metro_unlocked = true
	act1_completed = true

	# Ensure earlier Act 1 steps mark cleanly if a test jumped ahead after obtaining keycard
	if not is_quest_completed("act1_05_tmart_breach"):
		_complete_quest("act1_05_tmart_breach")

	var gs := _gs()
	if gs != null:
		for stop_id in ["outskirts", "safehouse", "alley", "market", "cargo", "plaza", "act2_district07"]:
			if not gs.unlocked_districts.has(stop_id):
				gs.unlocked_districts.append(stop_id)
				gs.district_unlocked.emit(stop_id)
		gs.add_loot(40, 2, 0, 0, Vector3.INF, 250)
		gs.unlock_lore("lore_act1_complete")
		gs.push_notification("ACT 1 COMPLETE: SECTOR TRANSIT & PORT SECTOR 07 UNLOCKED! (+40 SCRAP, +250 CREDITS, +2 CHIPS)")
		if gs.has_method("mark_radio_beat_seen") and bool(gs.call("mark_radio_beat_seen", "act1_metro_unlocked", false)):
			gs.call("push_radio_comms", "mara", "DR. MARA // SAFEHOUSE LINK", "Metro grid's green — Port Sector 07 is open. Trace their power draw through the harbor to the Spire.", 4.4)
			gs.call("push_radio_comms", "sora", "SORA // NIGHT MARKET WIRE", "Lockdowns are sweeping Sector 04, runner. My Night Market gear bench stays open whenever you need firepower.", 4.2)

	# Automatically activate Act 2 Mission 1 ("ABOVE THE SMOG")
	if not act2_completed and get_quest_status("act2_01_slum_signal") == "locked":
		_start_quest("act2_01_slum_signal", 0)

	_sync_legacy_game_state_stage()
	quests_changed.emit()
	_persist()
	return true


# --- ACT 2 MAIN CAMPAIGN ACTIONS ("THE BLACKOUT CORRIDOR / PROTOCOL LAZARUS") ---

func complete_rourke_briefing() -> bool:
	d07_rourke_spoken = true
	return complete_nyx_slum_signal()


func complete_nyx_slum_signal() -> bool:
	if is_quest_completed("act2_01_slum_signal"):
		return false
	if get_quest_status("act2_01_slum_signal") == "locked":
		quest_statuses["act2_01_slum_signal"] = "active"
	_complete_quest("act2_01_slum_signal")
	var gs := _gs()
	if gs != null:
		gs.add_loot(35, 0, 0, 0, Vector3.INF, 150)
		gs.unlock_lore("lore_d07_nyx_signal")
		gs.push_notification("QUEST COMPLETE: THE BLACKOUT CORRIDOR (+35 SCRAP, +150 CREDITS)")
	_start_quest("act2_02_convoy_blackbox", 0)
	_persist()
	return true


func sabotage_d07_siphon_relay(relay_id: String, world_pos: Vector3 = Vector3.INF) -> bool:
	var rid := relay_id if not relay_id.is_empty() else ("d07_siphon_%d" % (d07_siphon_relays_sabotaged.size() + 1))
	if d07_siphon_relays_sabotaged.has(rid):
		return false
	if not is_quest_completed("act2_01_slum_signal"):
		complete_nyx_slum_signal()
	d07_siphon_relays_sabotaged.append(rid)
	var cnt := d07_siphon_relays_sabotaged.size()
	var gs := _gs()
	if cnt < 2:
		if gs != null:
			gs.add_loot(20, 1, 0, 0, world_pos, 0)
			gs.push_notification("LAZARUS SIPHON RELAY #%d OFFLINE (%d/2) — Disable remaining Heavy Lift Yard Siphon!" % [cnt, cnt])
			if cnt == 1 and gs.has_method("mark_radio_beat_seen") and bool(gs.call("mark_radio_beat_seen", "act2_siphon1_sabotaged", false)):
				gs.call("push_radio_comms", "director_vex", "DIRECTOR ORLOV // PORT OVERRIDE", "You just dropped Substation One. Keep cutting lines in my harbor and I'll bury you under heavy armor.", 4.5)
		var step_txt := get_quest_step_text("act2_02_convoy_blackbox")
		quest_step_updated.emit("act2_02_convoy_blackbox", step_txt)
		quests_changed.emit()
		_persist()
		return true

	# Both relays offline -> complete act2_02 and trigger Varken deployment in Pierhead Arena!
	has_convoy_blackbox = true
	if not is_quest_completed("act2_02_convoy_blackbox"):
		_complete_quest("act2_02_convoy_blackbox")
	if gs != null:
		gs.add_loot(45, 2, 1, 0, world_pos, 0)
		gs.unlock_lore("lore_d07_convoy_blackbox")
		gs.push_notification("BOTH SIPHON RELAYS OFFLINE (2/2)! EXO-COMMANDER VARKEN DEPLOYING AT PIERHEAD ARENA (X=+344)!")
	if get_quest_status("act2_03_lazarus_substation") == "locked":
		_start_quest("act2_03_lazarus_substation", 0)
	quests_changed.emit()
	_persist()
	return true


func extract_convoy_blackbox(world_pos: Vector3 = Vector3.INF) -> bool:
	if has_convoy_blackbox:
		return false
	if not is_quest_completed("act2_01_slum_signal"):
		complete_nyx_slum_signal()
	has_convoy_blackbox = true
	var gs := _gs()
	if gs != null:
		gs.add_loot(25, 1, 0, 0, world_pos, 80)
		gs.unlock_lore("lore_d07_convoy_blackbox")
		gs.push_notification("CONVOY BLACKBOX DECODED (+25 SCRAP, +80 CREDITS, +1 DATA CHIP)")
	quests_changed.emit()
	_persist()
	return true


func on_varken_defeated() -> void:
	if not has_spire_cipher:
		has_spire_cipher = true
	if get_quest_status("act2_03_lazarus_substation") == "locked":
		if not is_quest_completed("act2_01_slum_signal"):
			complete_nyx_slum_signal()
		for rid_def in ["d07_siphon_1", "d07_siphon_2"]:
			if not d07_siphon_relays_sabotaged.has(rid_def):
				d07_siphon_relays_sabotaged.append(rid_def)
		if not is_quest_completed("act2_02_convoy_blackbox"):
			_complete_quest("act2_02_convoy_blackbox")
		_start_quest("act2_03_lazarus_substation", 0)
	if is_quest_active("act2_03_lazarus_substation"):
		quest_steps["act2_03_lazarus_substation"] = 1
		var step_txt := get_quest_step_text("act2_03_lazarus_substation")
		quest_step_updated.emit("act2_03_lazarus_substation", step_txt)
	var gs := _gs()
	if gs != null:
		if not gs.unlocked_districts.has("act3_syndicate_spire"):
			gs.unlocked_districts.append("act3_syndicate_spire")
			gs.district_unlocked.emit("act3_syndicate_spire")
		if not d07_varken_reward_granted:
			d07_varken_reward_granted = true
			gs.add_loot(60, 2, 0, 0, Vector3.INF, 250)
			gs.unlock_palette("jacket", "copper_forge")
			gs.unlock_lore("lore_act3_spire_dossier")
		gs.push_notification("VARKEN DEFEATED! SPIRE LIFT A3 (X=+372) UNLOCKED! (+60 SCRAP, +250 CREDITS, +2 CHIPS, COPPER FORGE TINT)")
		if gs.has_method("mark_radio_beat_seen") and bool(gs.call("mark_radio_beat_seen", "act2_varken_defeated", false)):
			gs.call("push_radio_comms", "rourke", "CHIEF ROURKE // HARBOR COMMS", "Varken's down and the crane grid just snapped back! Spire Lift A3 is green — give 'em hell.", 4.2)
			gs.call("push_radio_comms", "mara", "DR. MARA // SAFEHOUSE LINK", "Lockout's shattered and the Spire lift is yours. Ascend, cut Project Lazarus at the root, and finish it.", 4.4)
	quests_changed.emit()
	_persist()


func collect_spire_cipher(world_pos: Vector3 = Vector3.INF) -> void:
	var was_missing := not has_spire_cipher
	on_varken_defeated()
	var gs := _gs()
	if was_missing and gs != null and world_pos != Vector3.INF:
		gs.spawn_floating_text(world_pos + Vector3(0, 1.5, 0), "+SPIRE ACCESS CIPHER", Color("#ff4d6d"))


func try_complete_act2_via_metro() -> bool:
	if is_quest_active("act2_03_lazarus_substation") and has_spire_cipher and not act2_completed:
		return complete_act2_lazarus()
	return false


func complete_act2_lazarus() -> bool:
	if act2_completed or not has_spire_cipher:
		return false
	act2_completed = true
	_complete_quest("act2_03_lazarus_substation")
	var gs := _gs()
	if gs != null:
		if not gs.unlocked_districts.has("act3_syndicate_spire"):
			gs.unlocked_districts.append("act3_syndicate_spire")
			gs.district_unlocked.emit("act3_syndicate_spire")
		if not d07_varken_reward_granted:
			d07_varken_reward_granted = true
			gs.add_loot(60, 2, 0, 0, Vector3.INF, 250)
		else:
			gs.add_loot(15, 1, 0, 0, Vector3.INF, 150)
		gs.unlock_palette("jacket", "copper_forge")
		gs.unlock_palette("jacket", "overpass_crimson")
		gs.unlock_lore("lore_act3_spire_dossier")
		gs.push_notification("ACT 2 COMPLETE: [ACT 3] SYNDICATE SPIRE UNLOCKED! (COPPER FORGE & OVERPASS CRIMSON TINTS)")
	if not act3_completed and get_quest_status("act3_01_spire_breach") == "locked":
		_start_quest("act3_01_spire_breach", 0)
	_notify_all("act2_03_lazarus_substation")
	_persist()
	return true


# --- ACT 3 MAIN CAMPAIGN ACTIONS ("PROTOCOL ZERO") ---

func mark_spire_elena_spoken() -> void:
	if spire_elena_spoken:
		return
	spire_elena_spoken = true
	var gs := _gs()
	if gs != null:
		gs.unlock_lore("lore_spire_lazarus_truth")
		gs.push_notification("DR. ELENA VANCE INTEL LOGGED — HACK NEURAL OVERRIDE CONSOLE (X=+206)!")
	quests_changed.emit()
	_persist()


func complete_spire_biolab_override(world_pos: Vector3 = Vector3.INF) -> bool:
	if spire_biolab_overridden or is_quest_completed("act3_01_spire_breach"):
		return false
	if get_quest_status("act3_01_spire_breach") == "locked":
		quest_statuses["act3_01_spire_breach"] = "active"
	spire_biolab_overridden = true
	_complete_quest("act3_01_spire_breach")
	var gs := _gs()
	if gs != null:
		gs.add_loot(60, 2, 0, 0, world_pos, 300)
		gs.unlock_lore("lore_spire_lazarus_truth")
		gs.push_notification("BIO-LAB OVERRIDE COMPLETE — BLAST GATE #2 OPEN! (+60 SCRAP, +300 CREDITS, +2 CHIPS)")
	_start_quest("act3_02_reactor_descent", 0)
	_persist()
	return true


func on_lazarus_prime_defeated(world_pos: Vector3 = Vector3.INF) -> void:
	if lazarus_prime_defeated:
		return
	lazarus_prime_defeated = true
	if not is_quest_completed("act3_01_spire_breach"):
		complete_spire_biolab_override()
	if get_quest_status("act3_02_reactor_descent") == "locked":
		quest_statuses["act3_02_reactor_descent"] = "active"
	_complete_quest("act3_02_reactor_descent")
	var gs := _gs()
	if gs != null:
		gs.add_loot(100, 4, 0, 0, world_pos, 600)
		gs.push_notification("DIRECTOR ORLOV DEFEATED! (+100 SCRAP, +600 CREDITS, +4 CHIPS) — ACCESS LAZARUS CORE!")
	if not act3_completed:
		_start_quest("act3_03_protocol_zero", 0)
	_persist()


func complete_protocol_zero(choice: String = "broadcast") -> bool:
	var norm_choice := "purge" if choice.to_lower() == "purge" else "broadcast"
	ending_choice = norm_choice
	if not is_quest_completed("act3_01_spire_breach"):
		complete_spire_biolab_override()
	if not is_quest_completed("act3_02_reactor_descent"):
		on_lazarus_prime_defeated()
	act3_completed = true
	_complete_quest("act3_03_protocol_zero")
	var gs := _gs()
	if gs != null:
		gs.campaign_ending_choice = norm_choice
		gs.lazarus_prime_defeated = true
		gs.unlock_palette("jacket", "lazarus_ghost")
		gs.unlock_lore("lore_protocol_zero_ending")
		var label := "TRUTH BROADCAST" if norm_choice == "broadcast" else "GRID PURGE"
		gs.push_notification("ACT 3 COMPLETE: PROTOCOL ZERO [%s] — LAZARUS GHOST TINT UNLOCKED!" % label)
	_notify_all("act3_03_protocol_zero")
	_persist()
	return true


# --- OPTIONAL SIDE QUESTS ---

func start_vance_quest() -> void:
	if get_quest_status("side_vance_salvage") == "available":
		quest_statuses["side_vance_salvage"] = "active"
		quest_steps["side_vance_salvage"] = 1 if salvage_parts_collected.size() >= 3 else 0
		quest_started.emit("side_vance_salvage", str(QUEST_SPECS["side_vance_salvage"]["title"]))
		_notify_all("side_vance_salvage")
		_persist()


func collect_salvage_part(part_id: String, world_pos: Vector3 = Vector3.INF) -> bool:
	if salvage_parts_collected.has(part_id):
		return false
	salvage_parts_collected.append(part_id)

	if get_quest_status("side_vance_salvage") == "available":
		quest_statuses["side_vance_salvage"] = "active"

	var count := salvage_parts_collected.size()
	if count >= 3 and is_quest_active("side_vance_salvage"):
		quest_steps["side_vance_salvage"] = 1
	else:
		quest_steps["side_vance_salvage"] = 0

	var gs := _gs()
	if gs != null:
		if world_pos != Vector3.INF:
			gs.spawn_floating_text(world_pos + Vector3(0, 1.35, 0), "SALVAGE PART (%d/3)" % mini(3, count), Color("#ff9f47"))
		if count >= 3:
			gs.push_notification("HIGHWAY SALVAGE (3/3) — Return to Old Vance by the Outskirts Camper!")
		else:
			gs.push_notification("SALVAGE PART RECOVERED (%d/3)" % count)

	_notify_all("side_vance_salvage")
	_persist()
	return true


func complete_vance_quest() -> bool:
	if is_quest_completed("side_vance_salvage") or salvage_parts_collected.size() < 3:
		return false

	_complete_quest("side_vance_salvage")
	var gs := _gs()
	if gs != null:
		gs.add_loot(35, 0, 0, 1, Vector3.INF, 150)
		gs.unlock_palette("jacket", "sunset_drifter")
		gs.unlock_lore("lore_vance_salvage")
		gs.vance_core_recovered = true
		gs.vance_quest_stage = gs.VanceQuestStage.COMPLETED
		gs.vance_quest_updated.emit(gs.vance_quest_stage)
		gs.push_notification("VANCE QUEST COMPLETE (+35 SCRAP, +150 CREDITS, SUNSET DRIFTER JACKET)")
	_notify_all("side_vance_salvage")
	_persist()
	return true


func start_sora_quest() -> void:
	if get_quest_status("side_sora_relays") == "available":
		quest_statuses["side_sora_relays"] = "active"
		quest_steps["side_sora_relays"] = 1 if surveillance_relays_disabled.size() >= 2 else 0
		quest_started.emit("side_sora_relays", str(QUEST_SPECS["side_sora_relays"]["title"]))
		_notify_all("side_sora_relays")
		_persist()


func disable_surveillance_relay(relay_id: String, world_pos: Vector3 = Vector3.INF) -> bool:
	if surveillance_relays_disabled.has(relay_id):
		return false
	surveillance_relays_disabled.append(relay_id)

	if get_quest_status("side_sora_relays") == "available":
		quest_statuses["side_sora_relays"] = "active"

	var count := surveillance_relays_disabled.size()
	if count >= 2 and is_quest_active("side_sora_relays"):
		quest_steps["side_sora_relays"] = 1
	else:
		quest_steps["side_sora_relays"] = 0

	var gs := _gs()
	if gs != null:
		if world_pos != Vector3.INF:
			gs.spawn_floating_text(world_pos + Vector3(0, 1.55, 0), "RELAY JAMMED (%d/2)" % mini(2, count), Color("#4ecdc4"))
		if count >= 2:
			gs.push_notification("SIGNAL JAMMER (2/2) — Report back to Sora in Night Market!")
		else:
			gs.push_notification("SURVEILLANCE RELAY DISABLED (%d/2)" % count)

	_notify_all("side_sora_relays")
	_persist()
	return true


func complete_sora_quest() -> bool:
	if is_quest_completed("side_sora_relays") or surveillance_relays_disabled.size() < 2:
		return false

	ripperdoc_discount_unlocked = true
	_complete_quest("side_sora_relays")
	var gs := _gs()
	if gs != null:
		gs.add_loot(0, 3, 0, 0, Vector3.INF, 75)
		gs.unlock_lore("lore_sora_relays")
		gs.push_notification("SIGNAL JAMMER COMPLETE (+3 DATA CHIPS, +75 CREDITS, RIPPERDOC RIG DISCOUNT)")
	_notify_all("side_sora_relays")
	_persist()
	return true


# --- VERDANT SANCTUARY SIDE ARC ("ECHOES OF EDEN") ---

func start_eden_quest() -> void:
	if is_quest_completed("side_eden_01_lost_garden"):
		return
	if get_quest_status("side_eden_01_lost_garden") == "available":
		quest_statuses["side_eden_01_lost_garden"] = "active"
		_recompute_eden_step()
		quest_started.emit("side_eden_01_lost_garden", str(QUEST_SPECS["side_eden_01_lost_garden"]["title"]))
		var gs := _gs()
		if gs != null:
			gs.push_notification("SIDE QUEST STARTED: ECHOES OF EDEN — Seek Archivist Lyra (X ≈ +64)")
		_notify_all("side_eden_01_lost_garden")
		_persist()


func complete_lyra_intro() -> bool:
	if is_quest_completed("side_eden_01_lost_garden"):
		return false
	if get_quest_status("side_eden_01_lost_garden") != "active":
		quest_statuses["side_eden_01_lost_garden"] = "active"
	var was_new := not eden_lyra_spoken
	eden_lyra_spoken = true
	_recompute_eden_step()
	var gs := _gs()
	if was_new and gs != null:
		if can_attune_eden_altar():
			gs.push_notification("ECHOES OF EDEN — Climb to the Summit Sky-Tree Resonance Altar (X ≈ +344)!")
		else:
			gs.push_notification("ECHOES OF EDEN — Purge Shrine Guardians & activate 2 Memory Plinths at Spirit Pond & Upper Dojo!")
	_notify_all("side_eden_01_lost_garden")
	_persist()
	return was_new


func register_eden_trespasser_purged(enemy_id: String, world_pos: Vector3 = Vector3.INF) -> bool:
	if enemy_id.is_empty() or eden_trespassers_purged.has(enemy_id):
		return false
	eden_trespassers_purged.append(enemy_id)
	if get_quest_status("side_eden_01_lost_garden") == "available":
		quest_statuses["side_eden_01_lost_garden"] = "active"
	_recompute_eden_step()
	var cnt := mini(3, eden_trespassers_purged.size())
	var gs := _gs()
	if gs != null:
		if world_pos != Vector3.INF:
			gs.spawn_floating_text(world_pos + Vector3(0, 1.5, 0), "GROVE PURGED (%d/3)" % cnt, Color("#7ef2b8"))
		if can_attune_eden_altar():
			gs.push_notification("CITADEL RESTORED — Climb to the Summit Sky-Tree Resonance Altar (X ≈ +344)!")
		elif cnt >= 3:
			gs.push_notification("ALL SYNDICATE TRESPASSERS PURGED (3/3) — Activate both Old World Memory Plinths!")
		else:
			gs.push_notification("SYNDICATE TRESPASSER PURGED (%d/3)" % cnt)
	_notify_all("side_eden_01_lost_garden")
	_persist()
	return true


func activate_eden_plinth(plinth_id: String, world_pos: Vector3 = Vector3.INF) -> bool:
	if plinth_id.is_empty() or eden_plinths_activated.has(plinth_id):
		return false
	eden_plinths_activated.append(plinth_id)
	if get_quest_status("side_eden_01_lost_garden") == "available":
		quest_statuses["side_eden_01_lost_garden"] = "active"
	_recompute_eden_step()
	var cnt := mini(2, eden_plinths_activated.size())
	var gs := _gs()
	if gs != null:
		if world_pos != Vector3.INF:
			gs.spawn_floating_text(world_pos + Vector3(0, 1.65, 0), "MEMORY PLINTH (%d/2)" % cnt, Color("#6ef7e6"))
		if cnt >= 2:
			gs.unlock_lore("lore_eden_old_world")
			if can_attune_eden_altar():
				gs.push_notification("OLD WORLD ARCHIVE UNLOCKED — Attune at the Summit Sky-Tree Resonance Altar (X ≈ +344)!")
			elif eden_trespassers_purged.size() < 3:
				gs.push_notification("MEMORY PLINTHS SYNCED (2/2) — Purge remaining Syndicate trespassers (%d/3)!" % eden_trespassers_purged.size())
			else:
				gs.push_notification("MEMORY PLINTHS SYNCED (2/2) — Speak with Archivist Lyra (X ≈ +64)!")
		else:
			gs.push_notification("OLD WORLD MEMORY PLINTH ACTIVATED (%d/2)" % cnt)
	_notify_all("side_eden_01_lost_garden")
	_persist()
	return true


func attune_eden_altar(world_pos: Vector3 = Vector3.INF) -> bool:
	var gs := _gs()
	if is_quest_completed("side_eden_01_lost_garden") or eden_altar_attuned:
		if gs != null:
			gs.restore_sanctuary_vitals()
			if world_pos != Vector3.INF:
				gs.spawn_floating_text(world_pos + Vector3(0, 1.75, 0), "HP & RAM RESTORED", Color("#ffe78a"))
			gs.push_notification("SKY-TREE RESONANCE ALTAR: VITALS & RAM RESTORED TO FULL")
		return true

	if not can_attune_eden_altar():
		if gs != null:
			if not eden_lyra_spoken:
				gs.push_notification("RESONANCE ALTAR DORMANT — Speak with Archivist Lyra (X ≈ +64) first!")
			else:
				gs.push_notification("RESONANCE ALTAR DORMANT — Purge trespassers (%d/3) & activate Plinths (%d/2) at Spirit Pond!" % [
					mini(3, eden_trespassers_purged.size()),
					mini(2, eden_plinths_activated.size())
				])
		return false

	eden_altar_attuned = true
	_complete_quest("side_eden_01_lost_garden")
	if gs != null:
		gs.grant_sanctuary_blessing()
		gs.add_loot(50, 2, 0, 0, world_pos, 250)
		gs.unlock_palette("jacket", "eden_auric")
		gs.unlock_lore("lore_eden_old_world")
		if world_pos != Vector3.INF:
			gs.spawn_floating_text(world_pos + Vector3(0, 2.0, 0), "+25 MAX HP // SANCTUARY BLESSING!", Color("#fff0a6"))
		gs.push_notification("ECHOES OF EDEN COMPLETE! (+25 MAX HP, +50 SCRAP, +250 CREDITS, +2 CHIPS, EDEN AURIC TINT)")
	_notify_all("side_eden_01_lost_garden")
	_persist()
	return true


func _recompute_eden_step() -> void:
	if is_quest_completed("side_eden_01_lost_garden"):
		quest_steps["side_eden_01_lost_garden"] = 2
		return
	if not eden_lyra_spoken:
		quest_steps["side_eden_01_lost_garden"] = 0
	elif is_eden_pond_cleared():
		quest_steps["side_eden_01_lost_garden"] = 2
	else:
		quest_steps["side_eden_01_lost_garden"] = 1


# --- INTERNAL HELPERS ---

func _start_quest(quest_id: String, step_idx: int = 0) -> void:
	if get_quest_status(quest_id) == "completed":
		return
	quest_statuses[quest_id] = "active"
	quest_steps[quest_id] = step_idx
	var title := str(QUEST_SPECS.get(quest_id, {}).get("title", quest_id))
	quest_started.emit(quest_id, title)
	_notify_all(quest_id)


func _complete_quest(quest_id: String) -> void:
	quest_statuses[quest_id] = "completed"
	var steps: Array = QUEST_SPECS.get(quest_id, {}).get("steps", [])
	quest_steps[quest_id] = maxi(0, steps.size() - 1)
	var title := str(QUEST_SPECS.get(quest_id, {}).get("title", quest_id))
	quest_completed.emit(quest_id, title)
	_notify_all(quest_id)


func _notify_all(changed_qid: String) -> void:
	var hud_obj := get_hud_objective_text()
	if not changed_qid.is_empty():
		quest_step_updated.emit(changed_qid, hud_obj)
	quests_changed.emit()
	var gs := _gs()
	if gs != null:
		gs.quest_updated.emit(gs.quest_stage, hud_obj)


func _sync_legacy_game_state_stage() -> void:
	var gs := _gs()
	if gs == null:
		return
	if act1_completed or is_quest_completed("act1_05_tmart_breach"):
		gs.quest_stage = gs.QuestStage.COMPLETED
	elif is_quest_active("act1_05_tmart_breach") or is_quest_completed("act1_04_safehouse_power"):
		gs.quest_stage = gs.QuestStage.REPORT_TO_KAEL
	elif is_quest_active("act1_04_safehouse_power"):
		gs.quest_stage = gs.QuestStage.ACTIVATE_GENERATOR
	elif is_quest_active("act1_02_bunker_core") or is_quest_active("act1_03_mara_decode"):
		gs.quest_stage = gs.QuestStage.RECOVER_POWER_CELL
	else:
		gs.quest_stage = gs.QuestStage.TALK_TO_KAEL


func _gs() -> Node:
	return get_node_or_null("/root/GameState")


func _persist() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("save_data"):
		sm.call("save_data")
