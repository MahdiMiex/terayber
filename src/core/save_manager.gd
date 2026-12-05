extends Node

## Persistent save & user-settings manager (character customization + camera framing).
## Writes cleanly to user://sector_zero_save.json and reloads automatically on startup.

const SAVE_PATH: String = "user://sector_zero_save.json"
const DEFAULT_DATA: Dictionary = {
	"version": 3,
	"player_archetype": "vex",
	"jacket_preset": "cyber_yellow",
	"hair_preset": "neon_violet",
	"trim_preset": "synth_lavender",
	"glow_preset": "cyan",
	"companion_drone_enabled": false,
	"unlocked_palettes": [],
	"camera_zoom_preset": 1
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

	_data = DEFAULT_DATA.duplicate(true)
	for key in (parsed as Dictionary).keys():
		_data[key] = parsed[key]

	_apply_to_game_state()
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
	_data["player_archetype"] = GameState.player_archetype
	_data["jacket_preset"] = GameState.jacket_preset
	_data["hair_preset"] = GameState.hair_preset
	_data["trim_preset"] = GameState.trim_preset
	_data["glow_preset"] = GameState.glow_preset
	_data["companion_drone_enabled"] = GameState.companion_drone_enabled
	_data["unlocked_palettes"] = GameState.unlocked_palettes.duplicate()
	_data["camera_zoom_preset"] = GameState.camera_zoom_preset


func _apply_to_game_state() -> void:
	if GameState == null:
		return
	GameState.apply_saved_profile(_data)


func get_cached_data() -> Dictionary:
	return _data.duplicate(true)
