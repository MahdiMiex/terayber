extends Node

## Multi-Zone Expansion Architecture & Sector Transit Manager.
## Decouples zone metadata, spawn markers, persistent state handoffs via SaveManager,
## smooth screen fade + synthesized Metro train audio cues, and cross-scene Act 2/3 hooks
## without bloating scenes/main.tscn.

signal zone_travel_started(zone_id: String)
signal zone_travel_completed(zone_id: String)

const ZONE_ORDER: Array[String] = [
	"outskirts",
	"safehouse",
	"alley",
	"market",
	"cargo",
	"plaza",
	"tmart",
	"act2_district07",
	"act3_syndicate_spire"
]

const METRO_MAP_STOPS: Array[String] = [
	"outskirts",
	"safehouse",
	"market",
	"cargo",
	"plaza",
	"act2_district07",
	"act3_syndicate_spire"
]

const ZONES: Dictionary = {
	"outskirts": {
		"id": "outskirts",
		"act": 1,
		"implemented": true,
		"metro_stop": true,
		"scene_path": "res://scenes/main.tscn",
		"spawn_marker": "spawn_outskirts",
		"default_spawn": Vector3(-70.0, 0.05, -0.3),
		"short": "Last Harvest Fringe",
		"title": "DISTRICT 00 // THE LAST HARVEST FRINGE",
		"subtitle": "Old Harvest Road, Golden Wheat Homestead & West Metro",
		"map_x": 0.08,
		"map_y": 0.56
	},
	"safehouse": {
		"id": "safehouse",
		"act": 1,
		"implemented": true,
		"metro_stop": true,
		"scene_path": "res://scenes/main.tscn",
		"spawn_marker": "spawn_safehouse",
		"default_spawn": Vector3(0.4, 4.05, -0.3),
		"short": "Rooftop Safehouse",
		"title": "DISTRICT 01 // ROOFTOP SAFEHOUSE",
		"subtitle": "Construction Hub, Tactical Workbench & Wardrobe",
		"map_x": 0.23,
		"map_y": 0.42
	},
	"alley": {
		"id": "alley",
		"act": 1,
		"implemented": true,
		"metro_stop": false,
		"scene_path": "res://scenes/main.tscn",
		"spawn_marker": "spawn_alley",
		"default_spawn": Vector3(11.0, 0.05, -0.3),
		"short": "Neon Rain Alley",
		"title": "DISTRICT 02 // NEON RAIN ALLEY",
		"subtitle": "Fixer Kael's Turf & Underground Bunker Hatch",
		"map_x": 0.32,
		"map_y": 0.56
	},
	"market": {
		"id": "market",
		"act": 1,
		"implemented": true,
		"metro_stop": true,
		"scene_path": "res://scenes/main.tscn",
		"spawn_marker": "spawn_market",
		"default_spawn": Vector3(78.2, 0.05, 0.1),
		"short": "Sector 04 Night Market",
		"title": "DISTRICT 03 // SECTOR 04 NIGHT MARKET",
		"subtitle": "Sora's Hardware, Dr. Mara's Clinic & Sub-Metro",
		"map_x": 0.43,
		"map_y": 0.56
	},
	"cargo": {
		"id": "cargo",
		"act": 1,
		"implemented": true,
		"metro_stop": true,
		"scene_path": "res://scenes/main.tscn",
		"spawn_marker": "spawn_cargo",
		"default_spawn": Vector3(144.8, 0.05, 0.1),
		"short": "Cargo Yard // T-Mart",
		"title": "DISTRICT 04 // CARGO YARD & T-MART STATION",
		"subtitle": "Underpass Containers, T-Mart Mall & Transit Hub",
		"map_x": 0.58,
		"map_y": 0.56
	},
	"plaza": {
		"id": "plaza",
		"act": 1,
		"implemented": true,
		"metro_stop": true,
		"scene_path": "res://scenes/main.tscn",
		"spawn_marker": "spawn_plaza",
		"default_spawn": Vector3(188.5, 0.05, 0.1),
		"short": "Metro Plaza",
		"title": "DISTRICT 05 // METRO PLAZA",
		"subtitle": "Metro Line 04 Concourse & Overpass Perimeter",
		"map_x": 0.72,
		"map_y": 0.56
	},
	"tmart": {
		"id": "tmart",
		"act": 1,
		"implemented": true,
		"metro_stop": false,
		"scene_path": "res://scenes/main.tscn",
		"spawn_marker": "spawn_tmart",
		"default_spawn": Vector3(131.0, -35.95, -0.3),
		"short": "T-Mart Mall",
		"title": "INTERIOR // ABANDONED T-MART MALL",
		"subtitle": "Collapsed Multi-Story Retail Atrium",
		"map_x": 0.58,
		"map_y": 0.78
	},
	"act2_district07": {
		"id": "act2_district07",
		"act": 2,
		"implemented": true,
		"metro_stop": true,
		"scene_path": "res://scenes/district_07.tscn",
		"spawn_marker": "spawn_act2_entry",
		"default_spawn": Vector3(-3.0, 0.05, -0.3),
		"short": "District 07 [ACT 2]",
		"title": "[ACT 2] DISTRICT 07: THE BLACKOUT CORRIDOR",
		"subtitle": "Metro Viaduct, Rust-Market, Power Corridor, Underpass Foundry & Lazarus Substation",
		"map_x": 0.85,
		"map_y": 0.40
	},
	"act3_syndicate_spire": {
		"id": "act3_syndicate_spire",
		"act": 3,
		"implemented": true,
		"metro_stop": true,
		"scene_path": "res://scenes/syndicate_spire.tscn",
		"spawn_marker": "spawn_act3_entry",
		"default_spawn": Vector3(1.8, 0.05, -0.3),
		"short": "Syndicate Spire [ACT 3]",
		"title": "[ACT 3] SYNDICATE SPIRE & BIO-LAB",
		"subtitle": "Sky-Lift Atrium, Lazarus Bio-Lab, Neural Server Spire, Gallery & Reactor Core",
		"map_x": 0.94,
		"map_y": 0.24
	},
	"eden_sanctuary": {
		"id": "eden_sanctuary",
		"act": 1,
		"implemented": true,
		"metro_stop": false,
		"scene_path": "res://scenes/eden_sanctuary.tscn",
		"spawn_marker": "spawn_eden_entry",
		"default_spawn": Vector3(-3.2, 0.05, -0.3),
		"short": "Cloudhaven Sanctuary",
		"title": "CLOUDHAVEN SANCTUARY // SKY-CITY ABOVE THE CLOUDS",
		"subtitle": "Torii Sky-Gate, Cloud-Market, Spirit Pond & Sakura Sky-Tree",
		"fade_color": Color(0.98, 0.94, 0.80, 0.0),
		"arrival_banner": "ENTERED: CLOUDHAVEN SANCTUARY",
		"sanctuary_chime": true,
		"map_x": 0.02,
		"map_y": 0.48
	},
	"outskirts_sanctuary_gate": {
		"id": "outskirts_sanctuary_gate",
		"act": 1,
		"implemented": true,
		"metro_stop": false,
		"scene_path": "res://scenes/main.tscn",
		"spawn_marker": "spawn_outskirts_sanctuary_gate",
		"default_spawn": Vector3(-150.0, 0.05, -0.3),
		"short": "Last Harvest Fringe",
		"title": "DISTRICT 00 // THE LAST HARVEST FRINGE",
		"subtitle": "Cypress Ridge & Ancient Sky-Gate Threshold",
		"fade_color": Color(0.98, 0.92, 0.76, 0.0),
		"arrival_banner": "RETURNED: WESTERN OUTSKIRTS // SKY-GATE RIDGE",
		"sanctuary_chime": true,
		"map_x": 0.06,
		"map_y": 0.56
	}
}

var current_zone_id: String = "safehouse"
var last_zone_id: String = "safehouse"
var current_zone_scene: String = "res://scenes/main.tscn"
var pending_spawn_zone_id: String = ""
var _spawn_markers: Dictionary = {}
var _transitioning: bool = false
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _train_player: AudioStreamPlayer
var _train_stream: AudioStreamWAV
var _sanctuary_stream: AudioStreamWAV
var _active_fade_rgb: Color = Color(0.012, 0.018, 0.032, 0.0)
var _fade_tween: Tween = null
var _threaded_scene_path: String = ""
var _threaded_fade_done: bool = false
var _pending_fade_in: bool = false
var _fade_watchdog_timer: float = 0.0

const FADE_WATCHDOG_MAX_SEC: float = 4.5


func _ready() -> void:
	set_process(false)
	_ensure_fade_overlay()


func _process(delta: float) -> void:
	if not _threaded_scene_path.is_empty():
		_fade_watchdog_timer += delta
		var status := ResourceLoader.load_threaded_get_status(_threaded_scene_path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			if _threaded_fade_done:
				_commit_threaded_scene()
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE or _fade_watchdog_timer >= FADE_WATCHDOG_MAX_SEC:
			var fallback_path := _threaded_scene_path
			_threaded_scene_path = ""
			_threaded_fade_done = false
			_fade_watchdog_timer = 0.0
			_finish_external_scene_switch(fallback_path, null)
		return

	var fade_stuck := (_fade_rect != null and is_instance_valid(_fade_rect) and _fade_rect.color.a > 0.01)
	if _transitioning or _pending_fade_in or fade_stuck:
		_fade_watchdog_timer += delta
		var tween_running := _fade_tween != null and is_instance_valid(_fade_tween) and _fade_tween.is_running()
		if not pending_spawn_zone_id.is_empty() and _fade_watchdog_timer >= 1.25:
			complete_pending_scene_spawn()
		elif _pending_fade_in and not tween_running and _fade_watchdog_timer >= 0.65:
			complete_scene_fade_in(0.28)
		elif (not tween_running and _fade_watchdog_timer >= 0.45) or _fade_watchdog_timer >= 2.6:
			_transitioning = false
			_pending_fade_in = false
			var gs := get_node_or_null("/root/GameState")
			if gs != null:
				gs.portal_transitioning = false
			if _fade_rect != null and is_instance_valid(_fade_rect):
				_fade_rect.color.a = 0.0
			_fade_watchdog_timer = 0.0
			set_process(false)
	else:
		_fade_watchdog_timer = 0.0
		set_process(false)


func _kill_fade_tween() -> void:
	if _fade_tween != null and is_instance_valid(_fade_tween):
		_fade_tween.kill()
	_fade_tween = null


func _commit_threaded_scene() -> void:
	var scene_path := _threaded_scene_path
	if scene_path.is_empty():
		return
	var packed := ResourceLoader.load_threaded_get(scene_path) as PackedScene
	_threaded_scene_path = ""
	_threaded_fade_done = false
	_fade_watchdog_timer = 0.0
	_finish_external_scene_switch(scene_path, packed)


func _finish_external_scene_switch(scene_path: String, packed: PackedScene) -> void:
	_transitioning = false
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.portal_transitioning = false
	_fade_watchdog_timer = 0.0
	set_process(true)
	var tree := get_tree()
	if tree == null:
		return
	if packed != null:
		tree.change_scene_to_packed(packed)
	else:
		tree.change_scene_to_file(scene_path)


func reset_zones() -> void:
	current_zone_id = "safehouse"
	last_zone_id = "safehouse"
	current_zone_scene = "res://scenes/main.tscn"
	pending_spawn_zone_id = ""
	_transitioning = false
	_threaded_scene_path = ""
	_threaded_fade_done = false
	_pending_fade_in = false
	_fade_watchdog_timer = 0.0
	_kill_fade_tween()
	set_process(false)
	if _fade_rect != null:
		_fade_rect.color.a = 0.0


func export_save_data() -> Dictionary:
	return {
		"current_zone_id": current_zone_id,
		"last_zone_id": last_zone_id,
		"current_zone_scene": current_zone_scene
	}


func import_save_data(data: Dictionary) -> void:
	if data.is_empty():
		return
	var zid := str(data.get("current_zone_id", "safehouse"))
	if ZONES.has(zid):
		current_zone_id = zid
	var lzid := str(data.get("last_zone_id", current_zone_id))
	if ZONES.has(lzid):
		last_zone_id = lzid
	var sc := str(data.get("current_zone_scene", str(ZONES.get(current_zone_id, {}).get("scene_path", "res://scenes/main.tscn"))))
	if not sc.is_empty():
		current_zone_scene = sc


func register_spawn_marker(zone_id: String, world_pos: Vector3) -> void:
	_spawn_markers[zone_id] = world_pos


func clear_spawn_markers() -> void:
	_spawn_markers.clear()


func get_zone_metadata(zone_id: String) -> Dictionary:
	return (ZONES.get(zone_id, {}) as Dictionary).duplicate(true)


func get_spawn_position(zone_id: String) -> Vector3:
	if _spawn_markers.has(zone_id):
		return _spawn_markers[zone_id] as Vector3
	if get_tree() != null:
		var marker_name := str(ZONES.get(zone_id, {}).get("spawn_marker", ""))
		if not marker_name.is_empty():
			for m in get_tree().get_nodes_in_group("zone_spawn_markers"):
				var m3d := m as Node3D
				if m3d != null and (m3d.name == marker_name or str(m3d.get_meta("zone_id", "")) == zone_id):
					return m3d.global_position
	var spec: Dictionary = ZONES.get(zone_id, {})
	return spec.get("default_spawn", Vector3(0.4, 4.05, -0.3))


func can_travel_to_zone(zone_id: String) -> bool:
	var spec: Dictionary = ZONES.get(zone_id, {})
	if spec.is_empty():
		return false
	if not bool(spec.get("implemented", false)):
		return false
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("is_metro_unlocked") and not bool(qm.call("is_metro_unlocked")):
		return false
	if zone_id == "act2_district07":
		if qm != null and qm.has_method("is_quest_completed"):
			return bool(qm.call("is_quest_completed", "act1_05_tmart_breach")) or bool(qm.call("is_metro_unlocked"))
		return true
	if zone_id == "act3_syndicate_spire":
		if qm != null:
			var act2_done := bool(qm.get("act2_completed")) or (qm.has_method("is_quest_completed") and bool(qm.call("is_quest_completed", "act2_03_lazarus_substation")))
			return act2_done or bool(qm.get("has_spire_cipher"))
		return false
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		return gs.unlocked_districts.has(zone_id)
	return true


func travel_to_zone(zone_id: String, force_instant: bool = false) -> bool:
	if _transitioning:
		return false
	var spec: Dictionary = ZONES.get(zone_id, {})
	if spec.is_empty():
		return false
	if not bool(spec.get("implemented", false)):
		var gs_lock := get_node_or_null("/root/GameState")
		if gs_lock != null:
			gs_lock.push_notification("%s" % str(spec.get("title", zone_id)))
		return false

	var gs := get_node_or_null("/root/GameState")
	var sm := get_node_or_null("/root/SaveManager")
	var target_scene := str(spec.get("scene_path", "res://scenes/main.tscn"))
	var current_scene_path := ""
	if get_tree() != null and get_tree().current_scene != null:
		current_scene_path = get_tree().current_scene.scene_file_path

	last_zone_id = current_zone_id
	current_zone_id = zone_id
	current_zone_scene = target_scene
	if sm != null and sm.has_method("save_data"):
		sm.call("save_data")

	zone_travel_started.emit(zone_id)
	var fade_col: Color = spec.get("fade_color", Color(0.012, 0.018, 0.032, 0.0))
	_active_fade_rgb = Color(fade_col.r, fade_col.g, fade_col.b, 0.0)
	_ensure_fade_overlay()
	if _fade_rect != null:
		_fade_rect.color = Color(_active_fade_rgb.r, _active_fade_rgb.g, _active_fade_rgb.b, _fade_rect.color.a)
	if not force_instant and not bool(spec.get("sanctuary_chime", false)):
		_play_train_cue()

	if target_scene != current_scene_path and ResourceLoader.exists(target_scene):
		pending_spawn_zone_id = zone_id
		_transition_to_external_scene(target_scene, force_instant)
		return true

	# Same-scene zone transition
	var target_pos := get_spawn_position(zone_id)
	if force_instant or DisplayServer.get_name() == "headless" or get_tree() == null:
		_apply_local_teleport(zone_id, target_pos, gs)
		zone_travel_completed.emit(zone_id)
		return true

	_transitioning = true
	if gs != null:
		gs.portal_transitioning = true
	_ensure_fade_overlay()
	_kill_fade_tween()
	_fade_watchdog_timer = 0.0
	set_process(true)

	var tw := create_tween()
	_fade_tween = tw
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.16)
	tw.tween_callback(func() -> void:
		_apply_local_teleport(zone_id, target_pos, gs)
	)
	tw.tween_interval(0.10)
	tw.tween_property(_fade_rect, "color:a", 0.0, 0.20)
	tw.finished.connect(func() -> void:
		_transitioning = false
		if gs != null:
			gs.portal_transitioning = false
		if _fade_rect != null and is_instance_valid(_fade_rect):
			_fade_rect.color.a = 0.0
		_fade_watchdog_timer = 0.0
		zone_travel_completed.emit(zone_id)
	)
	return true


func complete_pending_scene_spawn() -> void:
	if pending_spawn_zone_id.is_empty():
		return
	var zid := pending_spawn_zone_id
	pending_spawn_zone_id = ""
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.portal_transitioning = false
		if gs.has_method("set_modal_open"):
			gs.call("set_modal_open", "main_menu", false)
			gs.call("set_modal_open", "metro", false)
	var target_pos := get_spawn_position(zid)
	_apply_local_teleport(zid, target_pos, gs)
	_transitioning = false
	_kill_fade_tween()
	_fade_watchdog_timer = 0.0
	if _fade_rect != null and is_instance_valid(_fade_rect):
		if DisplayServer.get_name() == "headless":
			_fade_rect.color.a = 0.0
			set_process(false)
		else:
			set_process(true)
			var tw := create_tween()
			_fade_tween = tw
			tw.tween_property(_fade_rect, "color:a", 0.0, 0.20)
			tw.finished.connect(func() -> void:
				if _fade_rect != null and is_instance_valid(_fade_rect):
					_fade_rect.color.a = 0.0
				_fade_watchdog_timer = 0.0
			)
	zone_travel_completed.emit(zid)


func _transition_to_external_scene(scene_path: String, force_instant: bool = false) -> void:
	_transitioning = true
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.portal_transitioning = true
	_ensure_fade_overlay()
	_kill_fade_tween()
	if force_instant or DisplayServer.get_name() == "headless":
		_transitioning = false
		_threaded_scene_path = ""
		_threaded_fade_done = false
		_fade_watchdog_timer = 0.0
		set_process(false)
		if gs != null:
			gs.portal_transitioning = false
		if _fade_rect != null:
			_fade_rect.color.a = 0.0
		get_tree().change_scene_to_file(scene_path)
		return

	# Begin background threaded scene loading immediately during fade-out to prevent mobile hitches/freezes
	var req_err := ResourceLoader.load_threaded_request(scene_path, "PackedScene")
	_threaded_scene_path = scene_path if req_err == OK else ""
	_threaded_fade_done = false
	_fade_watchdog_timer = 0.0
	set_process(true)

	var tw := create_tween()
	_fade_tween = tw
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.18)
	tw.tween_callback(func() -> void:
		_threaded_fade_done = true
		if _threaded_scene_path.is_empty():
			_finish_external_scene_switch(scene_path, null)
		elif ResourceLoader.load_threaded_get_status(_threaded_scene_path) == ResourceLoader.THREAD_LOAD_LOADED:
			_commit_threaded_scene()
	)


func _apply_local_teleport(zone_id: String, target_pos: Vector3, gs: Node) -> void:
	current_zone_id = zone_id
	if gs != null:
		gs.set_interior_active(zone_id == "tmart", "tmart" if zone_id == "tmart" else "")
	if get_tree() != null:
		var player := get_tree().get_first_node_in_group("player")
		if player != null and player.has_method("teleport_to"):
			player.call("teleport_to", target_pos)
		var scene := get_tree().current_scene
		if scene != null:
			var mood := scene.get_node_or_null("BiomeMoodController")
			if mood != null and mood.has_method("snap_to_pos"):
				mood.call("snap_to_pos", target_pos)
	var spec: Dictionary = ZONES.get(zone_id, {})
	if gs != null:
		var custom_banner := str(spec.get("arrival_banner", ""))
		if not custom_banner.is_empty():
			gs.push_notification(custom_banner)
		else:
			gs.push_notification("METRO ARRIVAL: %s" % str(spec.get("short", zone_id)).to_upper())
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("save_data"):
		sm.call("save_data")


func transition_to_scene(scene_path: String, fade_out_sec: float = 0.25) -> void:
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		return
	var tree := get_tree()
	if tree == null:
		return
	tree.paused = false
	_transitioning = true
	_pending_fade_in = true
	_threaded_scene_path = ""
	_threaded_fade_done = false
	_fade_watchdog_timer = 0.0
	_active_fade_rgb = Color(0.012, 0.018, 0.032, 0.0)
	_ensure_fade_overlay()
	_kill_fade_tween()
	if _fade_rect != null:
		_fade_rect.color = Color(_active_fade_rgb.r, _active_fade_rgb.g, _active_fade_rgb.b, _fade_rect.color.a)

	if DisplayServer.get_name() == "headless" or fade_out_sec <= 0.0:
		_transitioning = false
		_pending_fade_in = false
		set_process(false)
		if _fade_rect != null:
			_fade_rect.color.a = 0.0
		tree.change_scene_to_file(scene_path)
		return

	set_process(true)
	var tw := create_tween()
	_fade_tween = tw
	tw.tween_property(_fade_rect, "color:a", 1.0, fade_out_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		_transitioning = false
		_fade_watchdog_timer = 0.0
		var t := get_tree()
		if t != null:
			t.change_scene_to_file(scene_path)
	)


func complete_scene_fade_in(fade_in_sec: float = 0.35) -> void:
	_pending_fade_in = false
	_transitioning = false
	_fade_watchdog_timer = 0.0
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.portal_transitioning = false
	if _fade_rect == null or not is_instance_valid(_fade_rect):
		set_process(false)
		return
	if DisplayServer.get_name() == "headless" or fade_in_sec <= 0.0 or _fade_rect.color.a <= 0.01:
		_kill_fade_tween()
		_fade_rect.color.a = 0.0
		set_process(false)
		return
	_kill_fade_tween()
	set_process(true)
	var tw := create_tween()
	_fade_tween = tw
	tw.tween_property(_fade_rect, "color:a", 0.0, fade_in_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.finished.connect(func() -> void:
		if _fade_rect != null and is_instance_valid(_fade_rect):
			_fade_rect.color.a = 0.0
		_fade_watchdog_timer = 0.0
		set_process(false)
	)


func return_to_main_menu(fade_out_sec: float = 0.24) -> void:
	pending_spawn_zone_id = ""
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("prepare_return_to_main_menu"):
		gs.call("prepare_return_to_main_menu")
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("on_return_to_main_menu"):
		am.call("on_return_to_main_menu")
	transition_to_scene("res://scenes/main_menu.tscn", fade_out_sec)


func _ensure_fade_overlay() -> void:
	if _fade_layer != null and is_instance_valid(_fade_layer):
		return
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "ZoneTransitionFadeLayer"
	_fade_layer.layer = 45
	add_child(_fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.color = Color(0.012, 0.018, 0.032, 0.0)
	_fade_layer.add_child(_fade_rect)


func _play_sanctuary_cue() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx") and bool(am.call("play_sfx", "eden_chime", -2.0, 0.02)):
		return
	if _train_player == null or not is_instance_valid(_train_player):
		_train_player = AudioStreamPlayer.new()
		_train_player.bus = "SFX"
		_train_player.volume_db = -12.0
		add_child(_train_player)
	if _sanctuary_stream == null:
		_sanctuary_stream = _synthesize_sanctuary_chime()
	_train_player.stream = _sanctuary_stream
	_train_player.play()


func _synthesize_sanctuary_chime() -> AudioStreamWAV:
	var mix_rate := 16000
	var duration := 0.72
	var samples := int(float(mix_rate) * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var freqs := [523.25, 659.25, 783.99, 1046.50]
	for i in range(samples):
		var t := float(i) / float(mix_rate)
		var v := 0.0
		for ni in range(freqs.size()):
			var onset := float(ni) * 0.07
			if t >= onset:
				var dt := t - onset
				var env := exp(-dt * 4.8) * minf(1.0, dt * 45.0)
				v += (sin(TAU * freqs[ni] * dt) * 0.65 + sin(TAU * freqs[ni] * 2.0 * dt) * 0.18) * env * 0.22
		v = clampf(v, -0.92, 0.92)
		var s16 := int(round(v * 32767.0))
		data[i * 2] = s16 & 0xff
		data[i * 2 + 1] = (s16 >> 8) & 0xff
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	return wav


func _play_train_cue() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx") and bool(am.call("play_sfx", "metro_chime", -2.0, 0.02)):
		return
	if _train_player == null or not is_instance_valid(_train_player):
		_train_player = AudioStreamPlayer.new()
		_train_player.bus = "SFX"
		_train_player.volume_db = -12.0
		add_child(_train_player)
	if _train_stream == null:
		_train_stream = _synthesize_metro_cue()
	_train_player.stream = _train_stream
	_train_player.play()


func _synthesize_metro_cue() -> AudioStreamWAV:
	var mix_rate := 16000
	var duration := 0.55
	var samples := int(float(mix_rate) * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var lp := 0.0
	var seed_val: int = 98173
	for i in range(samples):
		var t := float(i) / float(mix_rate)
		seed_val = (seed_val * 1103515245 + 12345) & 0x7fffffff
		var noise := (float(seed_val % 2000) / 1000.0) - 1.0
		lp = lp * 0.88 + noise * 0.12
		var rumble := sin(TAU * 62.0 * t) * 0.35 * exp(-t * 2.8)
		var chime := 0.0
		if t >= 0.06 and t < 0.24:
			var dt := t - 0.06
			chime = sin(TAU * 587.33 * dt) * exp(-dt * 10.0) * 0.24
		elif t >= 0.22:
			var dt2 := t - 0.22
			chime = sin(TAU * 880.0 * dt2) * exp(-dt2 * 8.5) * 0.26
		var v := clampf((lp * 0.35 + rumble + chime) * 0.72, -0.95, 0.95)
		var s16 := int(round(v * 32767.0))
		data[i * 2] = s16 & 0xff
		data[i * 2 + 1] = (s16 >> 8) & 0xff
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	return wav
