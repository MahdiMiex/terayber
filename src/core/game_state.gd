extends Node

## Autoload singleton storing persistent inventory, player stats, quest progression,
## collected lore entries, safehouse station states, floating text events,
## modal UI state, and one-time slow-mo combat onboarding tutorials.

signal inventory_changed
signal stats_changed
signal quest_updated(stage: int, objective_text: String)
signal lore_unlocked(lore_id: String)
signal station_built(station_id: String)
signal upgrade_unlocked(upgrade_id: String)
signal notification_pushed(text: String)
signal ui_modal_state_changed(is_open: bool)
signal floating_text_requested(world_pos: Vector3, text: String, color: Color)
signal combat_tutorial_changed(kind: String, active: bool)
signal game_started

enum QuestStage {
	TALK_TO_KAEL = 0,
	RECOVER_POWER_CELL = 1,
	ACTIVATE_GENERATOR = 2,
	REPORT_TO_KAEL = 3,
	COMPLETED = 4
}

const STATION_SPECS: Dictionary = {
	"power_generator": {
		"name": "Power Generator",
		"desc": "Restores rooftop power grid, ignites warm work lights, and powers hub rigs.",
		"scrap": 10,
		"data_chips": 0,
		"power_cells": 1
	},
	"workbench": {
		"name": "Tactical Workbench",
		"desc": "Unlocks crafting Weapon Upgrade Mk.II (+DMG) and field Med-Stims.",
		"scrap": 15,
		"data_chips": 0,
		"power_cells": 0
	},
	"ripperdoc_rig": {
		"name": "Ripperdoc Rig",
		"desc": "Recruits Dr. Vex to the rooftop and installs +25 Max HP & +1 RAM segment.",
		"scrap": 20,
		"data_chips": 2,
		"power_cells": 0
	},
	"defense_turret": {
		"name": "Floodlight Turret",
		"desc": "Illuminates the rooftop perimeter approach with a high-beam sentry lamp.",
		"scrap": 15,
		"data_chips": 1,
		"power_cells": 0
	}
}

const LORE_DATABASE: Dictionary = {
	"lore_kael_brief": {
		"title": "FIXER BRIEF // BLACKOUT PROTOCOL",
		"body": "Sector Zero's rooftop substation died after SpireCorp rerouted transit power. Fixer Kael spotted a pristine military Power Cell locked in the Abandoned Transit Yard beyond the East Security Gate."
	},
	"lore_lockdown": {
		"title": "TRANSIT LOCKDOWN BULLETIN // 04:12",
		"body": "AUTHORITY NOTICE: Rain-sector curfew is active. Unauthorized cyberware signatures detected near Alley Block 4. Gate relays require a Level-2 Wingman override (Q) — maintenance catwalks remain unsealed above the dumpster bay."
	},
	"lore_yard": {
		"title": "DEPOT MANIFEST #884 // CELL DIVERSION",
		"body": "INTERNAL LOG: One Mk.IV Fusion Power Cell diverted from Rooftop Relay 09 to Depot Bay C. Patrol drones are configured with red-band thermal sweeps; dodge through sweeps and parry melee enforcers."
	}
}

var scrap: int = 10
var data_chips: int = 0
var power_cells: int = 0
var med_stims: int = 1

var max_hp: float = 100.0
var hp: float = 100.0
var max_ram: int = 3
var ram: float = 3.0
var ram_regen_rate: float = 0.45
var sidearm_energy: float = 0.0

var weapon_mk2_unlocked: bool = false
var ripperdoc_upgrade_unlocked: bool = false
var quest_stage: int = QuestStage.TALK_TO_KAEL

var tutorial_parry_done: bool = false
var tutorial_dodge_done: bool = false
var onboarding_street_reached: bool = false
var active_tutorial_kind: String = ""
var _tutorial_token: int = 0

var unlocked_lore: Array[String] = []
var stations: Dictionary = {
	"power_generator": false,
	"workbench": false,
	"ripperdoc_rig": false,
	"defense_turret": false
}

var _open_modals: Array[String] = []


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	if ram < float(max_ram):
		var old_segs := int(floor(ram))
		ram = minf(float(max_ram), ram + ram_regen_rate * delta)
		if int(floor(ram)) != old_segs or ram >= float(max_ram):
			stats_changed.emit()


func reset_state() -> void:
	Engine.time_scale = 1.0
	scrap = 10
	data_chips = 0
	power_cells = 0
	med_stims = 1
	max_hp = 100.0
	hp = 100.0
	max_ram = 3
	ram = 3.0
	sidearm_energy = 0.0
	weapon_mk2_unlocked = false
	ripperdoc_upgrade_unlocked = false
	quest_stage = QuestStage.TALK_TO_KAEL
	tutorial_parry_done = false
	tutorial_dodge_done = false
	onboarding_street_reached = false
	active_tutorial_kind = ""
	_tutorial_token += 1
	unlocked_lore.clear()
	stations = {
		"power_generator": false,
		"workbench": false,
		"ripperdoc_rig": false,
		"defense_turret": false
	}
	_open_modals.clear()
	inventory_changed.emit()
	stats_changed.emit()
	quest_updated.emit(quest_stage, get_objective_text())
	combat_tutorial_changed.emit("", false)


func set_modal_open(modal_id: String, is_open: bool) -> void:
	var was_open := is_ui_open()
	if is_open:
		if not active_tutorial_kind.is_empty():
			complete_combat_tutorial(active_tutorial_kind)
		if not _open_modals.has(modal_id):
			_open_modals.append(modal_id)
	else:
		_open_modals.erase(modal_id)
	var now_open := is_ui_open()
	if was_open != now_open:
		if now_open:
			Engine.time_scale = 1.0
		ui_modal_state_changed.emit(now_open)


func is_ui_open() -> bool:
	return not _open_modals.is_empty()


func is_modal_open(modal_id: String) -> bool:
	return _open_modals.has(modal_id)


func start_game_from_menu() -> void:
	set_modal_open("main_menu", false)
	game_started.emit()


func start_combat_tutorial(kind: String) -> void:
	if is_ui_open() or not active_tutorial_kind.is_empty():
		return
	if kind == "parry" and tutorial_parry_done:
		return
	if kind == "dodge" and tutorial_dodge_done:
		return

	active_tutorial_kind = kind
	_tutorial_token += 1
	var my_token := _tutorial_token
	Engine.time_scale = 0.2
	combat_tutorial_changed.emit(kind, true)

	if get_tree() != null:
		get_tree().create_timer(1.8, true, false, true).timeout.connect(func() -> void:
			if _tutorial_token == my_token and active_tutorial_kind == kind:
				complete_combat_tutorial(kind)
		)


func complete_combat_tutorial(kind: String) -> void:
	if kind == "parry":
		tutorial_parry_done = true
	elif kind == "dodge":
		tutorial_dodge_done = true

	if active_tutorial_kind == kind or not active_tutorial_kind.is_empty():
		active_tutorial_kind = ""
		_tutorial_token += 1
		Engine.time_scale = 1.0
		combat_tutorial_changed.emit(kind, false)


func spawn_floating_text(world_pos: Vector3, text: String, color: Color = Color.WHITE) -> void:
	floating_text_requested.emit(world_pos, text, color)


func add_loot(p_scrap: int, p_chips: int = 0, p_cells: int = 0, p_stims: int = 0, world_pos: Vector3 = Vector3.INF) -> void:
	scrap += p_scrap
	data_chips += p_chips
	power_cells += p_cells
	med_stims += p_stims
	inventory_changed.emit()

	if world_pos != Vector3.INF:
		var offset_y := 0.0
		if p_scrap > 0:
			spawn_floating_text(world_pos + Vector3(0, 1.2 + offset_y, 0), "+%d SCRAP" % p_scrap, Color("#e8a848"))
			offset_y += 0.35
		if p_chips > 0:
			spawn_floating_text(world_pos + Vector3(0, 1.2 + offset_y, 0), "+%d DATA CHIP" % p_chips, Color("#4ecdc4"))
			offset_y += 0.35
		if p_cells > 0:
			spawn_floating_text(world_pos + Vector3(0, 1.2 + offset_y, 0), "+%d POWER CELL" % p_cells, Color("#d4fffb"))

	if p_cells > 0 and quest_stage == QuestStage.RECOVER_POWER_CELL:
		advance_quest(QuestStage.ACTIVATE_GENERATOR)
		push_notification("POWER CELL ACQUIRED — Return to Rooftop Safehouse!")


func spend_ram(cost: int) -> bool:
	if ram < float(cost):
		push_notification("INSUFFICIENT RAM (%d REQUIRED)" % cost)
		return false
	ram = maxf(0.0, ram - float(cost))
	stats_changed.emit()
	return true


func add_sidearm_energy(amount: float) -> void:
	var prev := sidearm_energy
	sidearm_energy = clampf(sidearm_energy + amount, 0.0, 100.0)
	if not is_equal_approx(prev, sidearm_energy):
		stats_changed.emit()


func consume_sidearm_charge() -> bool:
	if sidearm_energy < 100.0:
		return false
	sidearm_energy = 0.0
	stats_changed.emit()
	return true


func set_hp(new_hp: float) -> void:
	hp = clampf(new_hp, 0.0, max_hp)
	stats_changed.emit()


func use_med_stim() -> bool:
	if med_stims <= 0:
		push_notification("NO MED-STIMS AVAILABLE")
		return false
	if hp >= max_hp:
		push_notification("VITALS ALREADY AT FULL")
		return false
	med_stims -= 1
	set_hp(hp + 45.0)
	inventory_changed.emit()
	push_notification("MED-STIM INJECTED (+45 HP)")
	return true


func can_build_station(station_id: String) -> bool:
	if stations.get(station_id, true):
		return false
	if not STATION_SPECS.has(station_id):
		return false
	var spec: Dictionary = STATION_SPECS[station_id]
	return (
		scrap >= int(spec["scrap"])
		and data_chips >= int(spec["data_chips"])
		and power_cells >= int(spec["power_cells"])
	)


func build_station(station_id: String) -> bool:
	if not can_build_station(station_id):
		return false
	var spec: Dictionary = STATION_SPECS[station_id]
	scrap -= int(spec["scrap"])
	data_chips -= int(spec["data_chips"])
	power_cells -= int(spec["power_cells"])
	stations[station_id] = true

	if station_id == "ripperdoc_rig" and not ripperdoc_upgrade_unlocked:
		ripperdoc_upgrade_unlocked = true
		max_hp += 25.0
		hp = minf(max_hp, hp + 25.0)
		max_ram += 1
		ram = float(max_ram)
		upgrade_unlocked.emit("ripperdoc_cyberware")
		stats_changed.emit()

	if station_id == "power_generator" and quest_stage <= QuestStage.ACTIVATE_GENERATOR:
		advance_quest(QuestStage.REPORT_TO_KAEL)

	inventory_changed.emit()
	station_built.emit(station_id)
	push_notification("BUILT: %s" % str(spec["name"]).to_upper())
	return true


func can_craft_weapon_mk2() -> bool:
	return stations.get("workbench", false) and not weapon_mk2_unlocked and scrap >= 12 and data_chips >= 1


func craft_weapon_mk2() -> bool:
	if not can_craft_weapon_mk2():
		return false
	scrap -= 12
	data_chips -= 1
	weapon_mk2_unlocked = true
	inventory_changed.emit()
	upgrade_unlocked.emit("weapon_mk2")
	push_notification("CRAFTED: MONO-BLADE & SIDEARM MK.II (+DMG)")
	return true


func can_craft_med_stim() -> bool:
	return stations.get("workbench", false) and scrap >= 6


func craft_med_stim() -> bool:
	if not can_craft_med_stim():
		return false
	scrap -= 6
	med_stims += 1
	inventory_changed.emit()
	push_notification("CRAFTED: MED-STIM (+1)")
	return true


func advance_quest(new_stage: int) -> void:
	if new_stage <= quest_stage:
		return
	quest_stage = new_stage
	quest_updated.emit(quest_stage, get_objective_text())


func unlock_lore(lore_id: String) -> bool:
	if not LORE_DATABASE.has(lore_id):
		return false
	if unlocked_lore.has(lore_id):
		return false
	unlocked_lore.append(lore_id)
	lore_unlocked.emit(lore_id)
	var entry: Dictionary = LORE_DATABASE[lore_id]
	push_notification("LORE LOGGED: %s" % str(entry["title"]))
	return true


func push_notification(text: String) -> void:
	notification_pushed.emit(text)


func get_objective_text() -> String:
	match quest_stage:
		QuestStage.TALK_TO_KAEL:
			return "OBJECTIVE: Speak with Fixer Kael in the Rainy Alley (X=6)"
		QuestStage.RECOVER_POWER_CELL:
			return "OBJECTIVE: Cross the Security Gate & recover the Power Cell in Transit Yard"
		QuestStage.ACTIVATE_GENERATOR:
			return "OBJECTIVE: Return to Rooftop Safehouse (X=-18) & build Power Generator"
		QuestStage.REPORT_TO_KAEL:
			return "OBJECTIVE: Safehouse Online! Report back to Kael (or expand hub stations)"
		QuestStage.COMPLETED:
			return "BLACKOUT PROTOCOL COMPLETE — Upgrade Safehouse & explore Sector Zero"
	return "EXPLORE SECTOR ZERO"
