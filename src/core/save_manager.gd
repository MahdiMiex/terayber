extends Node

## Persistent save & user-settings manager (customization, camera framing, Act 1 quests,
## inventory/upgrades, Safehouse builds, and ZoneManager state).
## Writes cleanly to user://sector_zero_save.json and reloads automatically on startup.

const SAVE_PATH: String = "user://sector_zero_save.json"
const DEFAULT_DATA: Dictionary = {
	"version": 5,
	"palette_v4_migrated": true,
	"player_archetype": "vex",
	"jacket_preset": "weathered_olive",
	"hair_preset": "ash_slate",
	"trim_preset": "worn_leather",
	"glow_preset": "cyan",
	"companion_drone_enabled": false,
	"unlocked_palettes": [],
	"camera_zoom_preset": 1,
	"campaign_state": {},
	"quest_state": {},
	"zone_state": {},
	"seen_tutorial_hints": [],
	"current_zone_scene": "res://scenes/main.tscn",
	"last_zone_id": "safehouse"
}

var _data: Dictionary = DEFAULT_DATA.duplicate(true)
var _save_path_override: String = ""


func _ready() -> void:
	load_data()


func get_active_save_path() -> String:
	return _save_path_override if not _save_path_override.is_empty() else SAVE_PATH


func set_save_path_override(path: String) -> void:
	_save_path_override = path


func load_data() -> bool:
	var path := get_active_save_path()
	if not FileAccess.file_exists(path):
		_data = DEFAULT_DATA.duplicate(true)
		_apply_to_game_state()
		return false

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		return false

	var parsed_dict := parsed as Dictionary
	var prev_version := int(parsed_dict.get("version", 1))
	var already_migrated := bool(parsed_dict.get("palette_v4_migrated", false))
	_data = DEFAULT_DATA.duplicate(true)
	for key in parsed_dict.keys():
		_data[key] = parsed_dict[key]

	var migrated_now := false
	if not already_migrated:
		if str(_data.get("jacket_preset", "")) == "cyber_yellow":
			_data["jacket_preset"] = DEFAULT_DATA["jacket_preset"]
			if prev_version < 4 and str(_data.get("hair_preset", "")) == "neon_violet":
				_data["hair_preset"] = DEFAULT_DATA["hair_preset"]
				_data["trim_preset"] = DEFAULT_DATA["trim_preset"]
		_data["palette_v4_migrated"] = true
		_data["version"] = 5
		migrated_now = true

	_apply_to_game_state()
	if migrated_now:
		var out_file := FileAccess.open(path, FileAccess.WRITE)
		if out_file != null:
			out_file.store_string(JSON.stringify(_data, "\t"))
			out_file.close()
	return true


func save_data() -> bool:
	_sync_from_game_state()
	var path := get_active_save_path()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(_data, "\t"))
	file.close()
	return true


func save_customization() -> bool:
	return save_data()


func save_settings() -> bool:
	return save_data()


func _sync_from_game_state() -> void:
	if GameState == null:
		return
	_data["version"] = 5
	_data["player_archetype"] = GameState.player_archetype
	_data["jacket_preset"] = GameState.jacket_preset
	_data["hair_preset"] = GameState.hair_preset
	_data["trim_preset"] = GameState.trim_preset
	_data["glow_preset"] = GameState.glow_preset
	_data["companion_drone_enabled"] = GameState.companion_drone_enabled
	_data["unlocked_palettes"] = GameState.unlocked_palettes.duplicate()
	_data["camera_zoom_preset"] = GameState.camera_zoom_preset
	if GameState.has_method("export_campaign_state"):
		_data["campaign_state"] = GameState.call("export_campaign_state")
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("export_save_data"):
		_data["quest_state"] = qm.call("export_save_data")
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null and zm.has_method("export_save_data"):
		var zdata: Dictionary = zm.call("export_save_data")
		_data["zone_state"] = zdata
		_data["current_zone_scene"] = str(zdata.get("current_zone_scene", "res://scenes/main.tscn"))
		_data["last_zone_id"] = str(zdata.get("last_zone_id", "safehouse"))
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null and tm.has_method("export_save_data"):
		_data["seen_tutorial_hints"] = tm.call("export_save_data")


func reset_campaign_save() -> bool:
	if GameState != null:
		GameState.reset_state()
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null and tm.has_method("reset_hints"):
		tm.call("reset_hints", false)
	return save_data()


func _apply_to_game_state() -> void:
	if GameState == null:
		return
	GameState.apply_saved_profile(_data)
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null and tm.has_method("import_save_data"):
		tm.call("import_save_data", _data.get("seen_tutorial_hints", []))


func get_cached_data() -> Dictionary:
	return _data.duplicate(true)
