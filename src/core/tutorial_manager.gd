extends Node

## Non-intrusive, one-time contextual onboarding hint manager.
## Persists `seen_tutorial_hints` via SaveManager so each hint triggers at most once
## per playthrough, auto-fades after ~5.5s (or immediately when the player performs
## the hinted action), and never pauses gameplay or blocks combat.

signal hint_shown(hint_id: String, text: String, accent: Color)
signal hint_hidden(hint_id: String)
signal hints_reset

const HINT_DURATION: float = 5.5
const HINT_FADE_LEAD: float = 0.55

const HINT_IDS: Array[String] = [
	"hint_basics",
	"hint_combat_telegraph",
	"hint_hack_relay",
	"hint_safehouse_hub",
	"hint_metro_travel"
]

const HINT_ACCENTS: Dictionary = {
	"hint_basics": Color("#4ecdc4"),
	"hint_combat_telegraph": Color("#ffd86b"),
	"hint_hack_relay": Color("#5ce8ff"),
	"hint_safehouse_hub": Color("#e8a848"),
	"hint_metro_travel": Color("#74fff3")
}

const DISMISS_ACTIONS: Dictionary = {
	"hint_basics": ["open_pda", "interact", "move_and_interact"],
	"hint_combat_telegraph": ["parry", "dodge"],
	"hint_hack_relay": ["hack"],
	"hint_safehouse_hub": ["safehouse_open", "station_built"],
	"hint_metro_travel": ["metro_open", "metro_travel"]
}

var seen_tutorial_hints: Array[String] = []
var active_hint_id: String = ""
var active_hint_text: String = ""
var active_hint_accent: Color = Color("#4ecdc4")

var _active_timer: float = 0.0
var _pending_queue: Array[String] = []
var _spawn_timer: float = 0.0
var _gameplay_started_in_s04: bool = false
var _had_metro_keycard: bool = false


func _ready() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		if gs.has_signal("game_started") and not gs.is_connected("game_started", _on_game_started):
			gs.connect("game_started", _on_game_started)
		if gs.has_signal("district_changed") and not gs.is_connected("district_changed", _on_district_changed):
			gs.connect("district_changed", _on_district_changed)
		if gs.has_signal("station_built") and not gs.is_connected("station_built", _on_station_built):
			gs.connect("station_built", _on_station_built)
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_signal("quests_changed") and not qm.is_connected("quests_changed", _on_quests_changed):
		qm.connect("quests_changed", _on_quests_changed)
		_had_metro_keycard = bool(qm.get("has_metro_keycard"))


func _process(delta: float) -> void:
	var gs := get_node_or_null("/root/GameState")
	var ui_open := gs != null and bool(gs.call("is_ui_open"))

	# Arm hint_basics shortly after spawning into Sector 04 gameplay
	if not ui_open and not has_seen_hint("hint_basics") and active_hint_id.is_empty():
		var in_s04 := _is_in_sector_04_gameplay()
		if in_s04:
			if not _gameplay_started_in_s04:
				_gameplay_started_in_s04 = true
				_spawn_timer = 0.75
			elif _spawn_timer > 0.0:
				_spawn_timer = maxf(0.0, _spawn_timer - delta)
				if _spawn_timer <= 0.0:
					trigger_hint("hint_basics")

	if active_hint_id.is_empty():
		if not ui_open and not _pending_queue.is_empty():
			var next_id := str(_pending_queue.pop_front())
			if not has_seen_hint(next_id):
				_show_hint_now(next_id, true)
		return

	# Pause hint fade timer while a modal menu is covering gameplay so players don't miss hints
	if ui_open:
		return

	_active_timer = maxf(0.0, _active_timer - delta)
	if _active_timer <= 0.0:
		dismiss_active_hint()


func _is_in_sector_04_gameplay() -> bool:
	if get_tree() == null or get_tree().current_scene == null:
		return false
	var sp := get_tree().current_scene.scene_file_path
	return sp.ends_with("main.tscn")


func _on_game_started() -> void:
	_gameplay_started_in_s04 = true
	_spawn_timer = 0.70


func _on_district_changed(district_id: String) -> void:
	if district_id == "safehouse" and has_seen_hint("hint_basics") and not has_seen_hint("hint_safehouse_hub"):
		trigger_hint("hint_safehouse_hub")


func _on_station_built(_station_id: String) -> void:
	notify_action_performed("station_built")


func _on_quests_changed() -> void:
	var qm := get_node_or_null("/root/QuestManager")
	if qm == null:
		return
	var has_key := bool(qm.get("has_metro_keycard"))
	if has_key and not _had_metro_keycard:
		_had_metro_keycard = true
		trigger_hint("hint_metro_travel", true)
	elif not has_key:
		_had_metro_keycard = false


func has_seen_hint(hint_id: String) -> bool:
	return seen_tutorial_hints.has(hint_id)


func is_hint_visible() -> bool:
	return not active_hint_id.is_empty()


func get_active_hint_id() -> String:
	return active_hint_id


func get_active_hint_text() -> String:
	return active_hint_text


func get_active_hint_accent() -> Color:
	return active_hint_accent


func get_remaining_time() -> float:
	return _active_timer


func get_fade_alpha() -> float:
	if active_hint_id.is_empty():
		return 0.0
	if _active_timer < HINT_FADE_LEAD:
		return clampf(_active_timer / HINT_FADE_LEAD, 0.0, 1.0)
	return 1.0


func get_hint_text(hint_id: String) -> String:
	var move_l := ControlsGuidePanel.get_primary_key_label("move_left", "A")
	var move_r := ControlsGuidePanel.get_primary_key_label("move_right", "D")
	var interact_k := ControlsGuidePanel.get_primary_key_label("interact", "E")
	var hack_k := ControlsGuidePanel.get_primary_key_label("hack", "Q")
	var pda_k := ControlsGuidePanel.get_primary_key_label("toggle_pda", "TAB")
	var parry_k := ControlsGuidePanel.get_action_keys_label("parry", "RMB / K")
	var dodge_k := ControlsGuidePanel.get_action_keys_label("dodge", "SHIFT / L")

	match hint_id:
		"hint_basics":
			return "Move with %s/%s · Interact with [%s] · Open Field Guide & Quests with [%s]" % [move_l, move_r, interact_k, pda_k]
		"hint_combat_telegraph":
			return "GOLD bolts = PARRY [%s] · RED bolts = UNBLOCKABLE (Dive-Dodge [%s]!) · Close range melee lunges automatically" % [parry_k, dodge_k]
		"hint_hack_relay":
			return "Press [%s] to Hack Syndicate relays & stun security drones (uses RAM)" % hack_k
		"hint_safehouse_hub":
			return "Build Safehouse stations with Scrap & Power Cells to unlock permanent weapon & HP upgrades"
		"hint_metro_travel":
			return "Use any METRO Terminal [%s] to fast-travel across Sector 04 & travel to Act 2: District 07" % interact_k
		_:
			return ""


func trigger_hint(hint_id: String, force_show_over_current: bool = false) -> bool:
	if not HINT_IDS.has(hint_id):
		return false
	if seen_tutorial_hints.has(hint_id):
		return false

	if not active_hint_id.is_empty() and not force_show_over_current:
		if not _pending_queue.has(hint_id):
			_pending_queue.append(hint_id)
		return false

	return _show_hint_now(hint_id, true)


func _show_hint_now(hint_id: String, persist: bool) -> bool:
	if seen_tutorial_hints.has(hint_id):
		return false
	var text := get_hint_text(hint_id)
	if text.is_empty():
		return false

	if not active_hint_id.is_empty():
		var prev_id := active_hint_id
		active_hint_id = ""
		hint_hidden.emit(prev_id)

	seen_tutorial_hints.append(hint_id)
	_pending_queue.erase(hint_id)
	active_hint_id = hint_id
	active_hint_text = text
	active_hint_accent = HINT_ACCENTS.get(hint_id, Color("#4ecdc4"))
	_active_timer = HINT_DURATION

	if persist:
		_persist_to_save_manager()

	hint_shown.emit(active_hint_id, active_hint_text, active_hint_accent)
	return true


func notify_action_performed(action_tag: String) -> void:
	if active_hint_id.is_empty():
		return
	var dismiss_list: Array = DISMISS_ACTIONS.get(active_hint_id, [])
	if dismiss_list.has(action_tag):
		dismiss_active_hint()


func dismiss_active_hint() -> void:
	if active_hint_id.is_empty():
		return
	var old_id := active_hint_id
	active_hint_id = ""
	active_hint_text = ""
	_active_timer = 0.0
	hint_hidden.emit(old_id)


func reset_hints(persist: bool = true) -> void:
	seen_tutorial_hints.clear()
	_pending_queue.clear()
	_gameplay_started_in_s04 = false
	_spawn_timer = 0.75
	dismiss_active_hint()
	var qm := get_node_or_null("/root/QuestManager")
	_had_metro_keycard = qm != null and bool(qm.get("has_metro_keycard"))
	if persist:
		_persist_to_save_manager()
	hints_reset.emit()


func export_save_data() -> Array[String]:
	return seen_tutorial_hints.duplicate()


func import_save_data(raw: Variant) -> void:
	seen_tutorial_hints.clear()
	_pending_queue.clear()
	if raw is Array:
		for item in raw:
			var hid := str(item)
			if HINT_IDS.has(hid) and not seen_tutorial_hints.has(hid):
				seen_tutorial_hints.append(hid)
	if not active_hint_id.is_empty() and not seen_tutorial_hints.has(active_hint_id):
		dismiss_active_hint()


func _persist_to_save_manager() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("save_data"):
		sm.call("save_data")
