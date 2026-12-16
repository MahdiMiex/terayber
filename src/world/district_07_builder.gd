class_name District07Builder
extends Node3D

## Builds Act 2 standalone map — "DISTRICT 07: THE BLACKOUT CORRIDOR" (~400m, X: -15 .. +385):
## 1. Sub-Zone 1 (X: -15..+60): Smog-Bathed Metro Viaduct, Return Metro Terminal (X=0.0) & Mechanic Chief Rourke (X=+24.0)
## 2. Sub-Zone 2 (X: +60..+155): Rust-Market Arcade, Arc-Welder Bays, Broker Nyx (X=+92.0) & Walkable Iron Catwalk Tier (Y=3.5)
## 3. Sub-Zone 3 (X: +155..+245): Collapsed Highway, Short-Circuiting Power Corridor, Wrecked Convoy & Lazarus Siphon Relay #1 (X=+192.0)
## 4. Sub-Zone 4 (X: +245..+315): Underpass Foundry & Siphon Yard, Blast Furnaces, Overhead Cranes, Lore Terminal (X=+266.0) & Siphon Relay #2 (X=+288.0)
## 5. Sub-Zone 5 (X: +315..+385): Lazarus Substation Arena (X=+322..+364, EXO-COMMANDER VARKEN) & Illuminated Glass-Framed SPIRE LIFT A3 (X=+372.0)

signal npc_dialogue_requested(npc: Node3D)
signal metro_requested(station_id: String)

const ENEMY_ENFORCER_SCRIPT := preload("res://src/entities/enemies/enemy_enforcer.gd")
const ENEMY_BOSS_SCRIPT := preload("res://src/entities/enemies/enemy_boss.gd")
const ENEMY_DRONE_SCRIPT := preload("res://src/entities/enemies/enemy_drone.gd")
const NPC_CONTACT_SCRIPT := preload("res://src/entities/npcs/npc_contact.gd")
const BG_CITIZEN_SCRIPT := preload("res://src/entities/npcs/background_citizen.gd")
const LADDER_SCRIPT := preload("res://src/world/ladder_3d.gd")
const SKYLINE_BACKDROP_SCRIPT := preload("res://src/world/skyline_backdrop_builder.gd")

const WORLD_MIN_X: float = -15.0
const WORLD_MAX_X: float = 385.0
const CATWALK_Y: float = 3.5
const SIDEWALK_Y: float = 0.14

var _world_root: Node3D
var _props_root: Node3D
var _entities_root: Node3D
var _backdrop_root: Node3D

var _mat_road_concrete: ShaderMaterial
var _mat_sidewalk_concrete: ShaderMaterial
var _mat_pier_concrete: ShaderMaterial
var _mat_industrial_grate: ShaderMaterial
var _mat_rust_steel: ShaderMaterial
var _mat_rust_hazard: ShaderMaterial
var _mat_rust_corr_a: ShaderMaterial
var _mat_rust_corr_b: ShaderMaterial
var _mat_rust_corr_c: ShaderMaterial

var _fire_lights: Array[OmniLight3D] = []
var _flicker_lights: Array[OmniLight3D] = []
var _arc_lights: Array[OmniLight3D] = []
var _arc_mats: Array[StandardMaterial3D] = []
var _beacon_mats: Array[StandardMaterial3D] = []
var _amber_beacon_mats: Array[StandardMaterial3D] = []
var _flare_mats: Array[StandardMaterial3D] = []
var _spinning_fans: Array[Node3D] = []
var _arc_filaments: Array[MeshInstance3D] = []
var _hover_traffic: Array[Dictionary] = []
var _electrical_faults: Array[Dictionary] = []
var _welder_bays: Array[Dictionary] = []
var _swinging_hooks: Array[Dictionary] = []
var _steam_valves: Array[Dictionary] = []
var _slum_gate: InteractableProp = null
var _spire_lift_seal_mat: StandardMaterial3D = null
var _spire_lift_status_light: OmniLight3D = null
var _varken_boss: EnemyBoss = null
var _varken_lockout_notified: bool = false
var _skyline_backdrop: SkylineBackdropBuilder = null
var _fx_time: float = 0.0
var _crackle_audio_cooldown: float = 0.0


func build_district() -> Vector3:
	PixelArtFactory.ensure_initialized()

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_fire_lights.clear()
	_flicker_lights.clear()
	_arc_lights.clear()
	_arc_mats.clear()
	_beacon_mats.clear()
	_amber_beacon_mats.clear()
	_flare_mats.clear()
	_spinning_fans.clear()
	_arc_filaments.clear()
	_hover_traffic.clear()
	_electrical_faults.clear()
	_welder_bays.clear()
	_swinging_hooks.clear()
	_steam_valves.clear()
	_slum_gate = null
	_spire_lift_seal_mat = null
	_spire_lift_status_light = null
	_varken_boss = null
	_varken_lockout_notified = false
	_crackle_audio_cooldown = 0.0

	if _skyline_backdrop == null:
		_skyline_backdrop = SKYLINE_BACKDROP_SCRIPT.new()
	_skyline_backdrop.clear()

	_init_industrial_materials()

	_world_root = Node3D.new()
	_world_root.name = "Architecture"
	add_child(_world_root)

	_props_root = Node3D.new()
	_props_root.name = "Props"
	add_child(_props_root)

	_entities_root = Node3D.new()
	_entities_root.name = "Entities"
	add_child(_entities_root)

	_backdrop_root = Node3D.new()
	_backdrop_root.name = "ParallaxBackdrop"
	add_child(_backdrop_root)

	_build_road_and_bounds()
	_build_subzone_1_metro_viaduct()
	_build_subzone_2_rust_market()
	_build_subzone_3_power_corridor()
	_build_subzone_4_underpass_foundry()
	_build_subzone_5_lazarus_substation()
	_build_power_grid_and_streetlamps()
	_build_atmosphere_and_foreground_framing()
	_build_parallax_skyline()
	_register_zone_spawn_markers()

	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_signal("quests_changed") and not qm.is_connected("quests_changed", _on_quests_changed):
		qm.connect("quests_changed", _on_quests_changed)

	return Vector3(-3.0, 0.05, -0.3)


func _init_industrial_materials() -> void:
	_mat_road_concrete = District07Dressing.make_cracked_concrete_mat(Color("#7c726a"), Color("#524a44"), Color("#8c5e3e"), true, 0.82, false)
	_mat_sidewalk_concrete = District07Dressing.make_cracked_concrete_mat(Color("#726a63"), Color("#4b4540"), Color("#82593c"), false, 0.64, false)
	_mat_pier_concrete = District07Dressing.make_concrete_pillar_mat(Color("#746e6b"), Color("#4a4544"), Color("#7c573e"))
	_mat_industrial_grate = District07Dressing.make_industrial_grate_mat(Color("#e8f0f6"), 0.68)
	_mat_rust_steel = District07Dressing.make_rust_steel_mat(Color("#545c66"), Color("#854020"), 0.40, 0.35, 0.0)
	_mat_rust_hazard = District07Dressing.make_rust_steel_mat(Color("#4e5660"), Color("#823e1f"), 0.40, 0.35, 0.68, 1.05)
	_mat_rust_corr_a = District07Dressing.make_rust_steel_mat(Color("#5c5652"), Color("#8f4622"), 0.48, 0.92, 0.0)
	_mat_rust_corr_b = District07Dressing.make_rust_steel_mat(Color("#475860"), Color("#7d4022"), 0.38, 0.92, 0.0)
	_mat_rust_corr_c = District07Dressing.make_rust_steel_mat(Color("#665a48"), Color("#914a22"), 0.44, 0.90, 0.30, 0.95)


func _register_zone_spawn_markers() -> void:
	var zm := get_node_or_null("/root/ZoneManager")
	if zm == null:
		return
	if zm.has_method("clear_spawn_markers"):
		zm.call("clear_spawn_markers")
	var spawn_root := Node3D.new()
	spawn_root.name = "ZoneSpawns"
	_world_root.add_child(spawn_root)

	var markers := {
		"act2_district07": Vector3(-3.0, 0.05, -0.3),
		"d07_platform": Vector3(-3.0, 0.05, -0.3),
		"d07_slums": Vector3(68.0, 0.05, -0.3),
		"d07_highway": Vector3(162.0, 0.05, -0.3),
		"d07_foundry": Vector3(252.0, 0.05, -0.3),
		"d07_substation": Vector3(320.0, 0.05, -0.3)
	}
	for zid in markers.keys():
		var m := Marker3D.new()
		m.name = "spawn_act2_entry" if zid == "act2_district07" else ("spawn_" + str(zid))
		m.position = markers[zid] as Vector3
		m.set_meta("zone_id", zid)
		m.add_to_group("zone_spawn_markers")
		spawn_root.add_child(m)
		if zm.has_method("register_spawn_marker"):
			zm.call("register_spawn_marker", zid, m.position)


func _on_quests_changed() -> void:
	_refresh_spire_lift_visuals()
	_check_varken_deployment()


func _refresh_spire_lift_visuals() -> void:
	var qm := get_node_or_null("/root/QuestManager")
	var unlocked := GameState.varken_defeated or (qm != null and (bool(qm.get("act2_completed")) or bool(qm.call("is_quest_completed", "act2_03_lazarus_substation")) or bool(qm.get("has_spire_cipher"))))
	var col := Color("#43f08c") if unlocked else Color("#ff4256")
	if _spire_lift_seal_mat != null:
		_spire_lift_seal_mat.albedo_color = col.lightened(0.15)
		_spire_lift_seal_mat.emission = col
	if _spire_lift_status_light != null and is_instance_valid(_spire_lift_status_light):
		_spire_lift_status_light.light_color = col


func _check_varken_deployment() -> void:
	if GameState.varken_defeated or (_varken_boss != null and is_instance_valid(_varken_boss)):
		return
	var qm := get_node_or_null("/root/QuestManager")
	var siphons_down := qm != null and qm.has_method("are_d07_siphons_offline") and bool(qm.call("are_d07_siphons_offline"))
	if siphons_down:
		_spawn_varken_in_arena()


func _spawn_varken_in_arena() -> void:
	if GameState.varken_defeated or (_varken_boss != null and is_instance_valid(_varken_boss)):
		return
	_varken_boss = _spawn_boss(Vector3(344.0, 0.0, -0.25), "exo_commander", "EXO-COMMANDER VARKEN")
	_varken_boss.configure_arena_containment(318.0, 321.0, 365.0, 378.0)


func _process(delta: float) -> void:
	_fx_time += delta
	_crackle_audio_cooldown = maxf(0.0, _crackle_audio_cooldown - delta)

	for i in range(_fire_lights.size()):
		var fl := _fire_lights[i]
		if is_instance_valid(fl):
			var flick := 0.84 + 0.22 * sin(_fx_time * (10.5 + float(i) * 1.9)) + 0.14 * sin(_fx_time * 19.3 + float(i))
			fl.light_energy = 2.4 * flick

	for i in range(_flicker_lights.size()):
		var sl := _flicker_lights[i]
		if is_instance_valid(sl):
			var w := sin(_fx_time * (6.2 + float(i) * 2.5)) + 0.55 * sin(_fx_time * 18.4 + float(i) * 1.7)
			sl.light_energy = 2.55 if w > -0.70 else 0.72

	for i in range(_arc_lights.size()):
		var al := _arc_lights[i]
		if is_instance_valid(al):
			var pulse := 0.72 + 0.28 * sin(_fx_time * (9.5 + float(i) * 3.3)) + 0.22 * maxf(0.0, sin(_fx_time * 29.0 + float(i) * 2.1))
			al.light_energy = 2.25 * pulse

	for i in range(_arc_mats.size()):
		var am := _arc_mats[i]
		if am != null:
			am.emission_energy_multiplier = 0.88 + 0.34 * maxf(0.0, sin(_fx_time * 12.0 + float(i) * 1.7))

	for i in range(_beacon_mats.size()):
		var bm := _beacon_mats[i]
		if bm != null:
			var p := 0.25 + 0.75 * maxf(0.0, sin(_fx_time * 3.2 + float(i) * 1.3))
			bm.emission_energy_multiplier = 0.5 + 1.45 * p

	for i in range(_amber_beacon_mats.size()):
		var abm := _amber_beacon_mats[i]
		if abm != null:
			var blink := 1.0 if sin(_fx_time * (4.8 + float(i % 3) * 0.6) + float(i) * 1.7) > -0.1 else 0.18
			abm.emission_energy_multiplier = 1.65 * blink

	for i in range(_flare_mats.size()):
		var fm := _flare_mats[i]
		if fm != null:
			fm.emission_energy_multiplier = 2.2 + 0.9 * sin(_fx_time * 7.8 + float(i) * 1.9) + 0.45 * sin(_fx_time * 17.5)

	for i in range(_spinning_fans.size()):
		var fan := _spinning_fans[i]
		if is_instance_valid(fan):
			fan.rotation.z -= delta * (4.4 + float(i % 3) * 1.35)

	for i in range(_arc_filaments.size()):
		var fil := _arc_filaments[i]
		if is_instance_valid(fil):
			var trigger := sin(_fx_time * (19.0 + float(i) * 4.3)) + sin(_fx_time * 37.0 + float(i) * 2.1)
			fil.visible = trigger > 0.76

	# Short-Circuiting Electrical Fault Nodes (intermittent arc bursts + cascading sparks + flickering light + throttled crackle)
	var player_pos := _get_player_pos()
	var is_headless := (DisplayServer.get_name() == "headless")
	for fi in range(_electrical_faults.size()):
		var fault: Dictionary = _electrical_faults[fi]
		var phase: float = float(fault["phase"])
		var cycle := fposmod(_fx_time * 0.92 + phase, 2.5)
		var bursting := (cycle < 0.64) or (cycle > 0.80 and cycle < 1.14)
		var jitter := sin(_fx_time * 43.0 + phase * 7.0)
		var arc_piv := fault["arc_pivot"] as Node3D
		if is_instance_valid(arc_piv):
			arc_piv.visible = bursting and (jitter > -0.45)
			if arc_piv.visible:
				arc_piv.rotation_degrees.z = jitter * 22.0
		var sp := fault["sparks"] as GPUParticles3D
		if is_instance_valid(sp) and not is_headless:
			sp.emitting = bursting
		var lt := fault["light"] as OmniLight3D
		if is_instance_valid(lt):
			lt.light_energy = (4.6 + 1.8 * absf(jitter)) if bursting else 0.12
		var was_b := bool(fault.get("was_bursting", false))
		if bursting and not was_b and _crackle_audio_cooldown <= 0.0 and player_pos != Vector3.INF:
			var fpos: Vector3 = fault["world_pos"]
			if absf(player_pos.x - fpos.x) <= 13.5:
				var am := get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("play_sfx"):
					am.call("play_sfx", "hack_pulse", -17.5, 0.14)
				_crackle_audio_cooldown = 3.1
		fault["was_bursting"] = bursting

	# Active Arc-Welding Repair Bays (Sub-Zone 2)
	for wi in range(_welder_bays.size()):
		var bay: Dictionary = _welder_bays[wi]
		var ph: float = float(bay["phase"])
		var cyc := fposmod(_fx_time * 1.15 + ph, 2.4)
		var welding := (cyc < 0.85) or (cyc > 1.10 and cyc < 1.55)
		var strobe := 0.5 + 0.5 * sin(_fx_time * 52.0 + ph * 5.0)
		var tip := bay["tip"] as MeshInstance3D
		if is_instance_valid(tip):
			tip.visible = welding and strobe > 0.25
		var wsp := bay["sparks"] as GPUParticles3D
		if is_instance_valid(wsp) and not is_headless:
			wsp.emitting = welding
		var wlt := bay["light"] as OmniLight3D
		if is_instance_valid(wlt):
			wlt.light_energy = (1.6 + 2.8 * strobe) if welding else 0.15

	# Swinging Suspended Cargo Crane Hooks (Foundry & Layer 2)
	for h_item in _swinging_hooks:
		var piv := h_item["pivot"] as Node3D
		if is_instance_valid(piv):
			var amp: float = float(h_item["amp_deg"])
			var spd: float = float(h_item["speed"])
			var ph: float = float(h_item["phase"])
			piv.rotation_degrees.z = sin(_fx_time * spd + ph) * amp

	# Intermittent Steam Pressure Valves
	for sv in _steam_valves:
		var em := sv["emitter"] as GPUParticles3D
		if is_instance_valid(em) and not is_headless:
			var sph: float = float(sv["phase"])
			em.emitting = fposmod(_fx_time + sph, 5.0) < 2.2

	# Distant Parallel Highway Headlights & Traffic
	for item in _hover_traffic:
		var node := item["node"] as Node3D
		if not is_instance_valid(node):
			continue
		var spd: float = float(item["speed"])
		var min_x: float = float(item["min_x"])
		var max_x: float = float(item["max_x"])
		node.position.x += spd * delta
		if spd > 0.0 and node.position.x > max_x:
			node.position.x = min_x
		elif spd < 0.0 and node.position.x < min_x:
			node.position.x = max_x

	# Remind player if they walk into Substation Arena before cutting both Siphon Relays
	if not _varken_lockout_notified and not GameState.varken_defeated and _varken_boss == null and player_pos != Vector3.INF and player_pos.x >= 320.0:
		var qm := get_node_or_null("/root/QuestManager")
		if qm != null and qm.has_method("are_d07_siphons_offline") and not bool(qm.call("are_d07_siphons_offline")):
			_varken_lockout_notified = true
			GameState.push_notification("LAZARUS LOCKOUT ACTIVE — Sabotage both Siphon Relays (X=+192 & X=+288) to draw out Varken!")

	if _skyline_backdrop != null:
		_skyline_backdrop.update_fx(delta, _get_active_camera_x())


func _get_player_pos() -> Vector3:
	var tree := get_tree()
	if tree != null:
		var pl := tree.get_first_node_in_group("player") as Node3D
		if pl != null and is_instance_valid(pl):
			return pl.global_position
	return Vector3.INF


func _get_active_camera_x() -> float:
	var vp := get_viewport()
	if vp != null:
		var cam := vp.get_camera_3d()
		if cam != null:
			return cam.global_position.x
	var p := _get_player_pos()
	return p.x if p != Vector3.INF else NAN


# ==============================================================================
# CORE ROADWAY, DUSTY CRACKED CONCRETE & BOUNDS (X = -15 .. +385, 400m!)
# ==============================================================================

func _build_road_and_bounds() -> void:
	var bg_concrete := District07Dressing.make_cracked_concrete_mat(Color("#3a3029"), Color("#231c18"), Color("#5c3d29"), false, 0.45)

	# Main playable sun-baked dusty cracked highway concrete (X = -20..+394, length 414m, centered at X=187)
	_create_solid_block("D07CrackedConcreteRoad", Vector3(414.0, 0.8, 7.6), Vector3(187.0, -0.4, 0.4), _mat_road_concrete)
	# Rear sidewalk curb & viaduct apron (top surface Y = SIDEWALK_Y = 0.14, Z = -1.95 .. -6.35)
	_create_visual_box("D07RearSidewalk", Vector3(416.0, 0.16, 4.4), Vector3(187.0, 0.06, -4.15), _mat_sidewalk_concrete)
	_create_visual_box("D07CurbLip", Vector3(416.0, 0.14, 0.26), Vector3(187.0, 0.07, -1.96), _mat_pier_concrete)
	# Wide dusty industrial viaduct aprons so camera never exposes empty void
	_create_visual_box("D07BgRoadApron", Vector3(500.0, 0.5, 28.0), Vector3(190.0, -0.32, -18.5), bg_concrete, _backdrop_root)
	_create_visual_box("D07FrontApron", Vector3(424.0, 0.5, 8.0), Vector3(187.0, -0.32, 7.8), bg_concrete, _backdrop_root)
	# Heavy riveted steel viaduct edge beam along front drop-off
	_create_visual_box("D07OverpassSideBeam", Vector3(416.0, 1.45, 0.58), Vector3(187.0, -0.82, 4.25), _mat_rust_steel, _backdrop_root)

	# Depth corridor walls & west/east invisible colliders
	var bounds := StaticBody3D.new()
	bounds.name = "D07DepthBounds"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	_world_root.add_child(bounds)
	_add_collider_box(bounds, Vector3(416.0, 14.0, 0.4), Vector3(187.0, 6.0, -2.02))
	_add_collider_box(bounds, Vector3(416.0, 14.0, 0.4), Vector3(187.0, 6.0, 1.25))
	_add_collider_box(bounds, Vector3(1.0, 14.0, 8.0), Vector3(WORLD_MIN_X - 0.5, 6.0, -0.3))
	_add_collider_box(bounds, Vector3(1.0, 14.0, 8.0), Vector3(WORLD_MAX_X + 0.5, 6.0, -0.3))

	# West physical viaduct tunnel portal wall (strictly Z <= +1.4 so ZERO camera-exclusion breach!)
	_create_visual_box("D07WestEndBulkhead", Vector3(1.4, 8.5, 6.0), Vector3(WORLD_MIN_X - 0.7, 4.25, -1.6), _mat_pier_concrete)


# ==============================================================================
# SUB-ZONE 1: SMOG-BATHED METRO VIADUCT & SCRAP-GUILD CHECKPOINT (X = -15 .. +60)
# ==============================================================================

func _build_subzone_1_metro_viaduct() -> void:
	# Rear weathered metro concourse wall & security parapet
	_create_visual_box("MetroBackWallMain", Vector3(38.0, 6.2, 1.2), Vector3(4.0, 3.1, -4.45), _mat_pier_concrete)
	_create_visual_box("MetroBackParapet", Vector3(36.0, 1.25, 0.45), Vector3(41.5, 0.65, -3.72), _mat_pier_concrete)
	_spawn_chain_link_fence(Vector3(41.5, 1.25, -3.72), 35.4, 1.50)

	# Recessed architectural concourse windows & service junction boxes
	for mwx in [-8.8, -1.2, 7.2, 15.6]:
		District07Dressing.spawn_recessed_window(
			_world_root,
			"MetroConcourseWin_%d" % int(mwx),
			Vector3(mwx, 3.65, -3.84),
			2.4,
			1.25,
			"lit_amber" if mwx >= 0.0 else "lit_cyan",
			Color("#e89a4a") if mwx >= 0.0 else Color("#5caeb8"),
			mwx * 1.3 + 2.1
		)
	District07Dressing.spawn_wall_junction_box(_world_root, "MetroJBox_W", Vector3(-12.6, 1.85, -3.84), Color("#ffae52"))
	District07Dressing.spawn_wall_junction_box(_world_root, "MetroJBox_E", Vector3(19.8, 1.85, -3.84), Color("#ff8a3d"))
	District07Dressing.spawn_drainpipe(_world_root, "MetroDrain_W", -13.8, SIDEWALK_Y, 5.4, -3.84)
	District07Dressing.spawn_drainpipe(_world_root, "MetroDrain_E", 22.4, SIDEWALK_Y, 5.4, -3.84)

	# Rusted Riveted Steel Metro Canopy (X = -14 .. +22, Y = 5.5)
	_create_visual_box("MetroCanopyDeck", Vector3(36.5, 0.36, 6.4), Vector3(4.0, 5.50, -1.85), _mat_rust_steel)
	_create_visual_box("MetroCanopyFascia", Vector3(36.8, 0.46, 0.26), Vector3(4.0, 5.36, 1.42), _mat_rust_hazard)
	for px in [-12.5, -5.0, 2.5, 10.0, 17.5]:
		_create_visual_box("MetroCol_%d" % int(px), Vector3(0.46, 5.5, 0.46), Vector3(px, 2.75, -3.40), _mat_rust_steel)
		_create_visual_box("MetroColFoot_%d" % int(px), Vector3(0.76, 0.46, 0.76), Vector3(px, 0.23, -3.40), _mat_pier_concrete)
		_create_visual_box("MetroRib_%d" % int(px), Vector3(0.28, 0.38, 6.2), Vector3(px, 5.22, -1.85), _mat_rust_steel)

	# Warm Sodium-Amber Platform Overhead Tubes
	for li in range(5):
		var lx := -10.0 + float(li) * 7.2
		var lcol := Color("#ffb25e") if li > 0 else Color("#5ce0d8")
		var tube_mat := _make_emissive_mat(lcol.lightened(0.2), lcol, 1.25)
		var tube := _create_visual_box("MetroTube_%d" % li, Vector3(2.2, 0.08, 0.16), Vector3(lx, 5.16, -0.9), tube_mat)
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pl := OmniLight3D.new()
		pl.light_color = lcol
		pl.light_energy = 1.95
		pl.omni_range = 10.5
		pl.light_volumetric_fog_energy = 0.16
		pl.position = Vector3(lx, 4.78, -0.35)
		_world_root.add_child(pl)

	# Industrial Copper/Amber Arrival Signage
	_spawn_weathered_sign("Sign_D07Viaduct", "D07 // BLACKOUT CORRIDOR", Vector3(3.8, 4.42, -3.10), Vector2(6.8, 1.15), Color("#ff9c42"), Color("#16100d"))
	_spawn_weathered_sign("Sign_MetroReturn", "METRO -> SEC 04", Vector3(-4.2, 3.18, -3.10), Vector2(4.8, 0.88), Color("#54d8d0"), Color("#121212"))
	_spawn_weathered_sign("Sign_ScrapGuild", "SCRAP-GUILD CHECKPOINT", Vector3(24.0, 4.22, -2.90), Vector2(5.6, 0.92), Color("#ffb254"), Color("#17100c"))

	# Rusted Ticket Turnstiles, Schedule Kiosk, Benches, Vending Machines & Cargo Crane (Z <= -2.45)
	District07Dressing.spawn_ticket_turnstiles(_world_root, Vector3(-8.4, SIDEWALK_Y, -2.88), 3)
	District07Dressing.spawn_departure_kiosk(_world_root, Vector3(5.4, SIDEWALK_Y, -3.12))
	District07Dressing.spawn_street_bench(_world_root, "PlatformBench_W", Vector3(-1.4, SIDEWALK_Y, -2.96))
	District07Dressing.spawn_street_bench(_world_root, "PlatformBench_M", Vector3(13.2, SIDEWALK_Y, -3.02))
	District07Dressing.spawn_vending_machine(_world_root, "PlatformVending_W", Vector3(-11.4, SIDEWALK_Y, -3.32), Color("#ffae52"), "SYNTH-CAF")
	District07Dressing.spawn_vending_machine(_world_root, "PlatformVending_E", Vector3(17.4, SIDEWALK_Y, -3.32), Color("#e87c42"), "GRID-BREW")

	# Scrap-Guild Mechanic Chief Rourke's Checkpoint Booth (recessed cleanly behind Rourke at X=24.0, Z=-2.55!)
	_create_visual_box("RourkeBoothBody", Vector3(5.2, 3.2, 1.7), Vector3(22.0, 1.60, -3.72), _mat_rust_corr_a)
	_create_visual_box("RourkeBoothRoof", Vector3(5.8, 0.24, 2.4), Vector3(22.0, 3.28, -3.36), _mat_rust_steel)
	District07Dressing.spawn_recessed_window(_world_root, "RourkeBoothWin", Vector3(21.4, 1.98, -2.86), 2.5, 1.02, "lit_amber", Color("#e89a48"), 3.1)
	District07Dressing.spawn_facade_awning(_world_root, "RourkeBoothAwning", Vector3(22.0, 3.05, -2.86), 5.2, 0.85, Color("#6b3822"), Color("#1a1412"), true)
	District07Dressing.spawn_wall_ac_unit(_world_root, "RourkeBoothAC", Vector3(25.2, 2.20, -3.78), _spinning_fans)
	var rourke_light := OmniLight3D.new()
	rourke_light.light_color = Color("#ffad54")
	rourke_light.light_energy = 2.15
	rourke_light.omni_range = 8.8
	rourke_light.light_volumetric_fog_energy = 0.14
	rourke_light.position = Vector3(24.0, 2.75, -1.25)
	_world_root.add_child(rourke_light)

	# Sub-Zone 1 Overhead Cargo Crane & Shipping Container Staging Yard (crane legs at X=33.4 & 52.6, 100% clear of containers!)
	District07Dressing.spawn_overhead_gantry_crane(_world_root, "ViaductCargoCrane_1", Vector3(43.0, 8.2, -4.2), 20.0, _swinging_hooks)
	_create_visual_box("CheckpointContainerA", Vector3(6.4, 2.6, 2.3), Vector3(38.0, SIDEWALK_Y + 1.3, -3.85), _mat_rust_corr_c)
	_create_visual_box("CheckpointContainerB", Vector3(5.8, 2.6, 2.3), Vector3(47.0, SIDEWALK_Y + 1.3, -3.95), _mat_rust_corr_b)
	_create_visual_box("CheckpointContainerTop", Vector3(5.6, 2.5, 2.2), Vector3(41.5, SIDEWALK_Y + 3.85, -4.05), _mat_rust_corr_a)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "ViaductClutter_31", Vector3(31.5, SIDEWALK_Y, -2.85), 1)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "ViaductClutter_52", Vector3(52.5, SIDEWALK_Y, -2.85), 0)
	_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(15.2, SIDEWALK_Y, -2.95), -8.0)
	_spawn_clutter_prop("Clutter_CoiledCable", Vector3(28.4, SIDEWALK_Y, -2.68), 16.0)
	_spawn_burning_drum(Vector3(19.6, SIDEWALK_Y, -2.62))
	_spawn_burning_drum(Vector3(33.8, SIDEWALK_Y, -2.62))
	_spawn_burning_drum(Vector3(55.4, SIDEWALK_Y, -2.62))

	# Elevated Return Metro Terminal at X = 0.0 (seamless two-way travel back to Sector 04!)
	var metro_term := _spawn_prop(InteractableProp.PropKind.METRO_TERMINAL, Vector3(0.0, 0.0, -0.92), {
		"station_id": "act2_district07"
	})
	metro_term.name = "D07ReturnMetroTerminal"
	metro_term.metro_requested.connect(func(sid: String) -> void: metro_requested.emit(sid))

	# Lore Terminal & Starter Supply Cache
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(9.5, 0.0, -1.25), {
		"title": "Viaduct Grid Log", "lore_id": "lore_d07_checkpoint"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(36.0, 0.0, -1.22), {
		"title": "Scrap-Guild Supply Cache", "scrap": 20, "credits": 50, "stims": 1
	})

	# Named Story NPC: Mechanic Chief Rourke at X = +24.0, Z = -2.55 (d07_npc_mechanic sprite!)
	_spawn_npc("rourke", "Chief Rourke", "Scrap-Guild Mechanic", Vector3(24.0, SIDEWALK_Y, -2.55), {
		"archetype": "d07_npc_mechanic",
		"flip_h": true
	})

	# Ambient Viaduct Workers & Commuters (strictly Z <= -2.48)
	_spawn_npc("d07_platform_vendor", "Viaduct Vendor", "Scrap-Guild Cook", Vector3(-4.6, SIDEWALK_Y, -2.54), {
		"ambient": true, "archetype": "d07_npc_ramen_chef", "patrol_radius": 0.0, "flip_h": false,
		"bubble_text": "Spire's siphoning our grid dry again — eat while the burners still hold!",
		"talk_line": "Chief Rourke's down at X=+24 trying to keep the transformers from blowing."
	})
	_spawn_npc("d07_cit_1", "Grid Tech", "D07 Worker", Vector3(11.4, SIDEWALK_Y, -2.52), {
		"ambient": true, "archetype": "d07_npc_commuter_mask", "patrol_radius": 2.0,
		"bubble_text": "Third brownout this shift... damn Lazarus Siphon!",
		"talk_line": "Every time the Spire fires up Bio-Lab, our overhead lines arc like lightning."
	})
	_spawn_npc("d07_cit_2", "Scrap Hauler", "D07 Resident", Vector3(45.5, SIDEWALK_Y, -2.52), {
		"ambient": true, "archetype": "d07_npc_scavenger", "patrol_radius": 2.2,
		"bubble_text": "Broker Nyx moved east into Rust-Market Arcade (X=+92).",
		"talk_line": "Watch your step past the market — the highway power corridor's full of live snapped wires."
	})
	_spawn_bg_citizen(Vector3(29.8, SIDEWALK_Y, -2.62), 1, false, {"axis": "idle", "flip_h": true, "warm_lit": true, "archetype": "d07_npc_mechanic"})


# ==============================================================================
# SUB-ZONE 2: RUST-MARKET ARCADE & ARC-WELDER ALLEY (X = +60 .. +155)
# ==============================================================================

func _build_subzone_2_rust_market() -> void:
	var grating_mat := _mat_industrial_grate
	var brick_mat := PixelArtFactory.get_brick_material()

	# Dense Multi-Story Rusted Corrugated Scrap-Market Shacks (Z = -5.15..-5.70, front face <= -3.35)
	var shack_specs := [
		{"x": 66.5,  "w": 11.8, "h": 8.8, "z": -5.35, "mat": _mat_rust_corr_a, "palette": "amber"},
		{"x": 79.0,  "w": 11.5, "h": 7.6, "z": -5.20, "mat": _mat_rust_corr_b, "palette": "mixed"},
		{"x": 79.5,  "w": 8.0,  "h": 4.2, "z": -5.65, "y_off": 7.6, "mat": _mat_rust_corr_c, "palette": "amber"},
		{"x": 92.0,  "w": 12.6, "h": 9.8, "z": -5.45, "mat": _mat_pier_concrete, "palette": "amber"},
		{"x": 105.0, "w": 11.6, "h": 8.2, "z": -5.25, "mat": _mat_rust_corr_c, "palette": "mixed"},
		{"x": 104.5, "w": 7.8,  "h": 4.0, "z": -5.68, "y_off": 8.2, "mat": _mat_rust_corr_a, "palette": "amber"},
		{"x": 118.0, "w": 12.4, "h": 9.4, "z": -5.40, "mat": _mat_pier_concrete, "palette": "amber"},
		{"x": 131.5, "w": 12.2, "h": 8.4, "z": -5.25, "mat": _mat_rust_corr_a, "palette": "cyan"},
		{"x": 132.0, "w": 8.4,  "h": 4.1, "z": -5.70, "y_off": 8.4, "mat": _mat_rust_corr_b, "palette": "amber"},
		{"x": 144.5, "w": 11.6, "h": 8.8, "z": -5.30, "mat": _mat_rust_corr_c, "palette": "amber"},
	]

	var market_signs := [
		{"name": "Sign_RustMarket",  "text": "RUST-MARKET D07", "pos": Vector3(66.5, 5.78, -3.50), "sz": Vector2(4.8, 0.88), "col": Color("#ff9c42")},
		{"name": "Sign_ArcWeldBay",  "text": "ARC-WELDER BAY",  "pos": Vector3(79.0, 5.65, -3.35), "sz": Vector2(4.6, 0.88), "col": Color("#6ae4f0")},
		{"name": "Sign_NyxShelter",  "text": "NYX // BROKER",   "pos": Vector3(92.0, 5.82, -3.60), "sz": Vector2(4.6, 0.90), "col": Color("#ffb652")},
		{"name": "Sign_ScrapParts",  "text": "SCRAP & COILS",   "pos": Vector3(118.0, 5.75, -3.55), "sz": Vector2(4.5, 0.88), "col": Color("#e87b3c")},
		{"name": "Sign_PowerGate",   "text": "CORRIDOR ->",     "pos": Vector3(144.5, 5.68, -3.45), "sz": Vector2(4.2, 0.86), "col": Color("#ff9e44")},
	]

	for si in range(shack_specs.size()):
		var s: Dictionary = shack_specs[si]
		var sx: float = float(s["x"])
		var sw: float = float(s["w"])
		var sh: float = float(s["h"])
		var sz: float = float(s["z"])
		var y0: float = float(s.get("y_off", 0.0))
		var front_z: float = sz + 1.70
		var palette: String = str(s.get("palette", "amber"))

		_create_visual_box("MarketShack_%d" % si, Vector3(sw, sh, 3.4), Vector3(sx, y0 + sh * 0.5, sz), s["mat"] as Material)
		_create_visual_box("MarketRoofLip_%d" % si, Vector3(sw + 0.35, 0.22, 3.65), Vector3(sx, y0 + sh + 0.11, sz + 0.05), _mat_rust_steel)
		if y0 > 0.1 or sh >= 9.0:
			_create_cylinder("MarketRoofTank_%d" % si, 0.65, 1.35, Vector3(sx + sw * 0.24, y0 + sh + 0.85, sz - 0.15), Vector3.ZERO, _mat_rust_steel)
			_create_visual_box("MarketRoofVent_%d" % si, Vector3(0.80, 0.58, 0.72), Vector3(sx - sw * 0.22, y0 + sh + 0.40, sz + 0.10), _mat_rust_steel)

		if y0 < 0.1:
			District07Dressing.spawn_drainpipe(_world_root, "MarketDrain_%d" % si, sx - sw * 0.46, SIDEWALK_Y, y0 + sh - 0.15, front_z)
			District07Dressing.spawn_wall_junction_box(_world_root, "MarketJBox_%d" % si, Vector3(sx + sw * 0.43, 1.85, front_z), Color("#ff9e42"))
			if si == 0 or si == 4 or si == 6 or si == 9:
				District07Dressing.spawn_recessed_shutter_bay(_world_root, "MarketShutter_%d" % si, Vector3(sx - sw * 0.24, SIDEWALK_Y, front_z), 2.35, 2.35)
				District07Dressing.spawn_facade_awning(_world_root, "MarketAwning_%d" % si, Vector3(sx - sw * 0.24, 2.62, front_z), 2.95, 0.64, Color("#6b3b24"), Color("#1a1412"), true)

		var win_ys: Array[float] = []
		if y0 > 0.1:
			win_ys = [y0 + 2.05]
		else:
			win_ys = [4.35, 6.95]
			if sh >= 9.0:
				win_ys.append(8.35)
		for r in range(win_ys.size()):
			var wy: float = win_ys[r]
			if wy + 0.85 > y0 + sh:
				continue
			for ci in range(3):
				var wx: float = sx + (float(ci) - 1.0) * sw * 0.34
				var overlaps := false
				for ns_chk in market_signs:
					var sp: Vector3 = ns_chk["pos"]
					var ssz: Vector2 = ns_chk["sz"]
					if absf(wx - sp.x) < (ssz.x * 0.5 + 0.92) and absf(wy - sp.y) < (ssz.y * 0.5 + 0.95):
						overlaps = true
						break
				if overlaps:
					continue
				if wy < 6.0 and (absf(wx - 84.5) < 1.85 or absf(wx - 122.0) < 1.85):
					continue
				var mode := _pick_slum_window_mode(si, r, ci, palette)
				var wtint := Color("#eb9d48") if mode == "lit_amber" else Color("#58a8b6")
				District07Dressing.spawn_recessed_window(_world_root, "MarketWin_%d_%d_%d" % [si, r, ci], Vector3(wx, wy, front_z), 1.22, 1.32, mode, wtint, float(si) * 3.1 + float(r) * 2.3 + float(ci) * 4.7)

	# Spinning AC Exhaust Units on Facades
	for ai in range(7):
		var acx := 63.0 + float(ai) * 14.2
		District07Dressing.spawn_wall_ac_unit(_world_root, "MarketWallAC_%d" % ai, Vector3(acx, 5.15, -3.58), _spinning_fans)

	# === ACTIVE ARC-WELDING REPAIR BAYS (SUB-ZONE 2 SIGNATURE GRIT!) ===
	_welder_bays.append(District07Dressing.spawn_arc_welder_bay(_world_root, "ArcWelderBay_W", Vector3(77.5, SIDEWALK_Y, -3.15), 0.3))
	_welder_bays.append(District07Dressing.spawn_arc_welder_bay(_world_root, "ArcWelderBay_E", Vector3(127.5, SIDEWALK_Y, -3.15), 1.7))
	_spawn_bg_citizen(Vector3(76.2, SIDEWALK_Y, -2.62), 0, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_mechanic"})
	_spawn_bg_citizen(Vector3(126.2, SIDEWALK_Y, -2.62), 2, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_mechanic"})

	# === BROKER NYX'S NEON-AMBER BACK-ALLEY SHELTER AT X = +92.0 ===
	_create_visual_box("NyxShelterBody", Vector3(4.8, 3.15, 1.65), Vector3(92.0, 1.58, -3.35), _mat_rust_corr_c)
	_create_visual_box("NyxShelterRoof", Vector3(5.4, 0.22, 2.45), Vector3(92.0, 3.22, -2.90), _mat_rust_steel)
	District07Dressing.spawn_recessed_window(_world_root, "NyxShelterWin", Vector3(92.0, 1.82, -2.52), 2.8, 1.05, "lit_amber", Color("#f5a648"), 5.2)
	District07Dressing.spawn_facade_awning(_world_root, "NyxShelterAwning", Vector3(92.0, 2.95, -2.52), 4.9, 0.84, Color("#8a4b20"), Color("#181311"), false)
	var nyx_l := OmniLight3D.new()
	nyx_l.light_color = Color("#ffae4c")
	nyx_l.light_energy = 2.15
	nyx_l.omni_range = 8.4
	nyx_l.light_volumetric_fog_energy = 0.14
	nyx_l.position = Vector3(92.0, 2.65, -0.55)
	_world_root.add_child(nyx_l)

	_spawn_npc("nyx", "Broker Nyx", "D07 Signal Broker", Vector3(92.0, 0.0, -1.10), {
		"archetype": "broker_nyx",
		"flip_h": true
	})

	# === RAMEN & SCRAP-PARTS STALLS, HANGING CHAINS & CURB CLUTTER (Z <= -2.45) ===
	District07Dressing.spawn_slum_food_stall(_world_root, "MarketStall_Ramen66", Vector3(66.5, SIDEWALK_Y, -3.02), Color("#e88438"), ["RAMEN_A", "RAMEN_B"], "SLAG RAMEN", true, true, false)
	_spawn_bg_citizen(Vector3(66.5, SIDEWALK_Y, -3.32), 2, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_ramen_chef"})

	_spawn_slum_kiosk_glb(Vector3(104.5, SIDEWALK_Y, -3.22), Color("#ff9e44"), true)
	_spawn_bg_citizen(Vector3(104.5, SIDEWALK_Y, -3.14), 1, false, {"axis": "idle", "flip_h": true, "warm_lit": true, "archetype": "d07_npc_mechanic"})

	District07Dressing.spawn_slum_food_stall(_world_root, "MarketStall_Parts117", Vector3(117.5, SIDEWALK_Y, -3.02), Color("#d96a38"), ["NOODLE_A", "NOODLE_B"], "COIL & SCRAP", true, false, false)
	_spawn_bg_citizen(Vector3(117.5, SIDEWALK_Y, -3.32), 3, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_scavenger"})

	District07Dressing.spawn_slum_food_stall(_world_root, "MarketStall_Wok140", Vector3(140.5, SIDEWALK_Y, -3.02), Color("#e88c3e"), ["RAMEN_A", "NOODLE_B"], "WOK BAR", true, true, false)

	District07Dressing.spawn_vending_machine(_world_root, "MarketVend_71", Vector3(71.5, SIDEWALK_Y, -3.22), Color("#ffae52"), "SCRAP-FUEL")
	District07Dressing.spawn_vending_machine(_world_root, "MarketVend_111", Vector3(111.0, SIDEWALK_Y, -3.22), Color("#e87a48"), "STIM-VEND")
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "MarketClutter_62", Vector3(62.0, SIDEWALK_Y, -2.78), 0)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "MarketClutter_97", Vector3(97.5, SIDEWALK_Y, -2.82), 1)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "MarketClutter_135", Vector3(135.5, SIDEWALK_Y, -2.78), 2)

	# Hanging Industrial Chains under catwalk & alcoves (Z <= -2.45)
	for chx in [74.0, 88.0, 102.0, 121.0, 136.0]:
		District07Dressing.spawn_hanging_chains(_world_root, "MarketChains_%d" % int(chx), Vector3(chx, 5.85, -2.62), 2.1, 3)

	for ns in market_signs:
		var npos: Vector3 = ns["pos"]
		var ncol: Color = ns["col"]
		_spawn_weathered_sign(str(ns["name"]), str(ns["text"]), npos, ns["sz"] as Vector2, ncol, Color("#140f0d"))
		var nl := OmniLight3D.new()
		nl.light_color = ncol
		nl.light_energy = 1.40
		nl.omni_range = 7.6
		nl.light_volumetric_fog_energy = 0.12
		nl.position = npos + Vector3(0.0, -0.45, 1.35)
		_world_root.add_child(nl)

	# Overhead Bundled Power Cables & Warm Copper-Amber Lantern Strings
	District07Dressing.spawn_bundled_power_cables(_world_root, Vector3(62.0, 6.95, -3.15), Vector3(92.0, 6.80, -3.10), 0.48, 3)
	District07Dressing.spawn_bundled_power_cables(_world_root, Vector3(92.0, 7.05, -3.10), Vector3(124.0, 6.90, -3.10), 0.52, 3)
	District07Dressing.spawn_bundled_power_cables(_world_root, Vector3(124.0, 6.95, -3.10), Vector3(152.0, 6.80, -3.15), 0.50, 3)
	District07Dressing.spawn_lantern_string(_world_root, "D07LanternString_W", Vector3(62.5, 6.62, -2.65), Vector3(76.5, 6.55, -2.60), 6, 0.36)
	District07Dressing.spawn_lantern_string(_world_root, "D07LanternString_M", Vector3(96.5, 6.72, -2.65), Vector3(114.5, 6.75, -2.65), 7, 0.40)
	District07Dressing.spawn_lantern_string(_world_root, "D07LanternString_E", Vector3(123.5, 6.68, -2.65), Vector3(141.0, 6.62, -2.65), 7, 0.38)
	District07Dressing.spawn_lantern_string(_world_root, "D07ArcadeLanterns_W", Vector3(84.5, 3.12, -2.68), Vector3(101.0, 3.12, -2.68), 6, 0.22)

	# === PLAYABLE ELEVATED IRON CATWALK TIER (Y = 3.5, X = 72.0 .. 142.0) ===
	_create_solid_block("MarketCatwalkDeckW", Vector3(34.0, 0.24, 2.25), Vector3(89.0, CATWALK_Y - 0.12, -0.85), grating_mat)
	var catwalk_landing := _create_pass_through_slab("MarketCatwalkLadderLanding", Vector3(2.0, 0.24, 2.25), Vector3(107.0, CATWALK_Y - 0.12, -0.85), grating_mat)
	_create_solid_block("MarketCatwalkDeckE", Vector3(34.0, 0.24, 2.25), Vector3(125.0, CATWALK_Y - 0.12, -0.85), grating_mat)

	for cx in [73.0, 83.0, 93.0, 103.0, 111.0, 121.0, 131.0, 141.0]:
		_create_visual_box("CatwalkCol_%d" % int(cx), Vector3(0.24, CATWALK_Y - 0.12, 0.24), Vector3(cx, (CATWALK_Y - 0.12) * 0.5, -1.85), _mat_rust_steel)
		_create_visual_box("CatwalkFoot_%d" % int(cx), Vector3(0.42, 0.18, 0.42), Vector3(cx, 0.09, -1.85), _mat_pier_concrete)
	_spawn_chain_link_fence(Vector3(107.0, CATWALK_Y, -1.94), 70.0, 0.96)

	for u_stall in [
		{"x": 84.5, "name": "CatwalkStall_Ramen", "col": Color("#e88c3e"), "glyphs": ["RAMEN_A", "RAMEN_B"], "lbl": "SKY RAMEN", "steam": true, "arch": "d07_npc_ramen_chef"},
		{"x": 122.0, "name": "CatwalkStall_Parts", "col": Color("#ff9c44"), "glyphs": ["NOODLE_A", "RAMEN_B"], "lbl": "FORGE PARTS", "steam": false, "arch": "d07_npc_mechanic"},
	]:
		var ux: float = float(u_stall["x"])
		_create_visual_box(str(u_stall["name"]) + "_Ledge", Vector3(3.6, 0.18, 1.35), Vector3(ux, CATWALK_Y - 0.09, -2.98), grating_mat)
		District07Dressing.spawn_slum_food_stall(_world_root, str(u_stall["name"]), Vector3(ux, CATWALK_Y, -2.95), u_stall["col"] as Color, u_stall["glyphs"] as Array, str(u_stall["lbl"]), false, bool(u_stall["steam"]), true)
		_spawn_bg_citizen(Vector3(ux, CATWALK_Y, -3.26), int(ux) % 4, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": str(u_stall["arch"])})

	for ulx in [78.0, 90.0, 102.0, 114.0, 126.0, 138.0]:
		var ul := OmniLight3D.new()
		ul.light_color = Color("#ff9e48")
		ul.light_energy = 1.55
		ul.omni_range = 8.8
		ul.light_volumetric_fog_energy = 0.08
		ul.position = Vector3(ulx, CATWALK_Y - 0.42, -0.95)
		_world_root.add_child(ul)

	# Walkable Iron Stairs & Mid-Span Ladder up to Catwalk Tier (Y = 0 -> 3.5)
	_build_walkable_catwalk_stairs("WestCatwalkRamp", 65.0, 72.0, 0.0, CATWALK_Y, -0.85)
	_build_walkable_catwalk_stairs("EastCatwalkRamp", 149.0, 142.0, 0.0, CATWALK_Y, -0.85)
	_spawn_ladder(107.0, 0.0, CATWALK_Y, -0.85, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "RUST-MARKET CATWALK",
		"bracket_depth": 0.45,
		"pass_through_body": catwalk_landing
	})

	# Sub-Zone 2 Lore Terminals (Market Notice #1 for Blackout Grid + Catwalk Note), Loot Crates & Gate/Relay Puzzle
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(84.0, 0.0, -1.25), {
		"title": "Rust-Market Blackout Notice", "lore_id": "lore_d07_blackout_grid"
	})
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(78.0, CATWALK_Y, -1.35), {
		"title": "Catwalk Bypass Note", "lore_id": "lore_d07_slums"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(96.0, CATWALK_Y, -1.25), {
		"title": "Catwalk Smuggler Crate", "scrap": 24, "credits": 65, "chips": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(134.0, CATWALK_Y, -1.25), {
		"title": "Arcade Tech Stash", "scrap": 22, "credits": 55, "chips": 1, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(109.5, 0.0, -1.30), {
		"title": "Alley Salvage Crate", "scrap": 18, "credits": 45
	})

	_slum_gate = _spawn_prop(InteractableProp.PropKind.HACKABLE_GATE, Vector3(132.0, 0.0, 0.0), {"ram_cost": 2})
	_slum_gate.name = "D07SlumLaserGantry"
	var catwalk_relay := _spawn_prop(InteractableProp.PropKind.JUNCTION_BOX, Vector3(118.0, CATWALK_Y, -1.35), {
		"ram_cost": 1, "action_label": "HACK ARCADE RELAY"
	})
	catwalk_relay.name = "D07CatwalkSecurityRelay"
	catwalk_relay.junction_hacked.connect(_on_catwalk_relay_hacked)

	_spawn_burning_drum(Vector3(70.5, SIDEWALK_Y, -2.58))
	_spawn_burning_drum(Vector3(113.5, SIDEWALK_Y, -2.58))

	# Bustling Rust-Market Artisans & Patrons (strictly Z <= -2.48)
	_spawn_npc("d07_noodle_patron", "Market Patron", "D07 Resident", Vector3(67.8, SIDEWALK_Y, -2.50), {
		"ambient": true, "archetype": "d07_npc_commuter_mask", "patrol_radius": 0.0,
		"bubble_text": "Laser gate ahead at X=132 — relay's up on the iron catwalk!",
		"talk_line": "Take the welded stairs at X=65 onto the catwalk if you want the high ground."
	})
	_spawn_npc("d07_slum_res_1", "Scrap Artisan", "D07 Artisan", Vector3(88.2, SIDEWALK_Y, -2.52), {
		"ambient": true, "archetype": "d07_npc_mechanic", "patrol_radius": 2.0,
		"bubble_text": "Arc-welders barely stay lit between the Spire surges!",
		"talk_line": "Read the Market Notice at X=+84 if you want to see how much juice the Spire's stealing."
	})
	_spawn_npc("d07_slum_res_2", "Salvage Runner", "D07 Resident", Vector3(119.5, SIDEWALK_Y, -2.52), {
		"ambient": true, "archetype": "d07_npc_scavenger", "patrol_radius": 2.2,
		"bubble_text": "Careful east of X=155 — high-voltage lines snapped across the highway!",
		"talk_line": "Marauders camp out by the wrecked Lazarus convoy past the market."
	})
	_spawn_bg_citizen(Vector3(98.5, SIDEWALK_Y, -2.56), 2, false, {"axis": "x", "span": 2.4, "speed": 0.88, "phase": 0.7, "warm_lit": true, "archetype": "d07_npc_scavenger"})
	_spawn_bg_citizen(Vector3(82.0, SIDEWALK_Y, -2.56), 1, false, {"axis": "x", "span": 2.2, "speed": 0.82, "phase": 1.9, "warm_lit": true, "archetype": "d07_npc_commuter_mask"})
	_spawn_bg_citizen(Vector3(109.0, SIDEWALK_Y, -2.56), 0, false, {"axis": "x", "span": 2.6, "speed": 0.86, "phase": 3.1, "warm_lit": true, "archetype": "d07_npc_mechanic"})
	_spawn_bg_citizen(Vector3(137.0, SIDEWALK_Y, -2.56), 3, false, {"axis": "x", "span": 1.9, "speed": 0.80, "phase": 2.4, "warm_lit": true, "archetype": "d07_npc_commuter_mask"})

	# Sub-Zone 2 Marauder Patrols (catwalk enemies strictly clamped inside deck bounds!) & Industrial Drone
	_spawn_enforcer(Vector3(75.0, 0.0, -0.3), "d07_marauder", "RUST-MARKET MARAUDER")
	_spawn_enforcer(Vector3(92.0, CATWALK_Y, -0.75), "d07_marauder", "CATWALK MARAUDER")
	_spawn_enforcer(Vector3(114.0, 0.0, -0.3), "d07_marauder", "RUST-MARKET MARAUDER")
	_spawn_enforcer(Vector3(124.0, CATWALK_Y, -0.75), "d07_marauder", "CATWALK MARAUDER")
	_spawn_enforcer(Vector3(126.0, 0.0, -0.3), "d07_marauder", "RUST-MARKET MARAUDER")
	_spawn_drone(Vector3(145.0, 2.05, -0.3))


# ==============================================================================
# SUB-ZONE 3: COLLAPSED HIGHWAY & SHORT-CIRCUITING POWER CORRIDOR (X = +155 .. +245)
# ==============================================================================

func _build_subzone_3_power_corridor() -> void:
	var rubble_mat := District07Dressing.make_matte_mat(Color("#382f29"), 0.92, 0.08)

	# Massive Ribbed Brutalist Concrete Viaduct Pillars casting dramatic diagonal sunset shadows (strictly L1: Z = -3.45..-7.45)
	for px in [160.0, 178.0, 196.0, 214.0, 232.0]:
		_create_visual_box("HighwayPierF_%d" % int(px), Vector3(2.4, 17.5, 2.0), Vector3(px, 8.75, -4.45), _mat_pier_concrete)
		_create_visual_box("HighwayPierCapF_%d" % int(px), Vector3(3.8, 0.95, 2.4), Vector3(px, 8.5, -4.45), _mat_pier_concrete)
		_create_visual_box("HighwayPierB_%d" % int(px), Vector3(2.4, 19.0, 1.5), Vector3(px + 3.0, 9.50, -6.70), _mat_pier_concrete, _backdrop_root)

	# Intact & Collapsed/Tilted Concrete Highway Deck Spans (Y = 7.6..8.9, strictly inside L1: Z = -3.1..-7.3)
	_create_visual_box("HighwayDeckWest", Vector3(28.0, 1.05, 4.2), Vector3(168.0, 8.90, -5.2), _mat_pier_concrete)
	var broken_a := _create_visual_box("HighwayDeckCollapseA", Vector3(22.0, 0.95, 4.0), Vector3(192.0, 7.65, -5.1), _mat_pier_concrete)
	broken_a.rotation_degrees = Vector3(4.0, 0.0, -11.0)
	var broken_b := _create_visual_box("HighwayDeckCollapseB", Vector3(20.0, 0.95, 4.0), Vector3(215.0, 8.15, -5.2), _mat_pier_concrete)
	broken_b.rotation_degrees = Vector3(-3.0, 0.0, 8.2)
	_create_visual_box("HighwayDeckEast", Vector3(22.0, 1.05, 4.2), Vector3(234.0, 8.90, -5.2), _mat_pier_concrete)

	# Exposed bent rusted steel I-beams & cracked concrete jersey barriers (Z <= -2.45)
	for rx in [184.0, 197.0, 208.0, 221.0]:
		var rebar := _create_visual_box("HighwayRebar_%d" % int(rx), Vector3(3.6, 0.16, 0.16), Vector3(rx, 6.45, -3.28), _mat_rust_steel)
		rebar.rotation_degrees = Vector3(0.0, 12.0, -28.0)

	var chevron_mat := District07Dressing.make_matte_mat(Color("#c47c28"), 0.78, 0.12)
	for jx in [158.0, 163.5, 169.0, 174.5, 198.5, 205.0, 212.0, 219.5, 227.5, 236.0]:
		var jb := _create_visual_box("JerseyBarrier_%d" % int(jx * 10), Vector3(2.8, 0.88, 0.50), Vector3(jx, SIDEWALK_Y + 0.44, -2.55), _mat_pier_concrete)
		jb.rotation_degrees.y = 7.0 if (int(jx) % 2 == 0) else -9.0
		jb.add_to_group("d07_decorative_props")
		if int(jx) % 3 == 0:
			var chev := _create_visual_box("JerseyStripe_%d" % int(jx * 10), Vector3(2.1, 0.14, 0.54), Vector3(0.0, 0.22, 0.0), chevron_mat, jb)
			chev.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rub := _create_visual_box("HighwayRubble_%d" % int(jx * 10), Vector3(0.75, 0.30, 0.55), Vector3(jx + 1.45, SIDEWALK_Y + 0.14, -2.68), rubble_mat)
		rub.rotation_degrees = Vector3(8.0, float(int(jx) % 5) * 14.0, -6.0)
		rub.add_to_group("d07_decorative_props")

	# Flashing Amber Road-Hazard Beacons & Scattered Syndicate Convoy Ordnance
	for bi in range(7):
		var bx := 159.5 + float(bi) * 13.0
		District07Dressing.spawn_road_hazard_beacon(_world_root, "HighwayHazardBeacon_%d" % bi, Vector3(bx, SIDEWALK_Y, -2.48 if bi % 2 == 0 else -2.68), _amber_beacon_mats, (bi % 2 == 0))

	District07Dressing.spawn_syndicate_supply_cases(_world_root, "SyndicateCases_176", Vector3(176.2, SIDEWALK_Y, -2.88), 11.0)
	District07Dressing.spawn_syndicate_supply_cases(_world_root, "SyndicateCases_198", Vector3(198.2, SIDEWALK_Y, -2.92), -14.0)
	District07Dressing.spawn_syndicate_supply_cases(_world_root, "SyndicateCases_218", Vector3(218.5, SIDEWALK_Y, -2.85), 6.0)
	_spawn_burning_drum(Vector3(165.0, SIDEWALK_Y, -2.68), true)
	_spawn_burning_drum(Vector3(195.5, SIDEWALK_Y, -2.68), true)
	_spawn_burning_drum(Vector3(216.0, SIDEWALK_Y, -2.68), true)
	_spawn_burning_drum(Vector3(235.5, SIDEWALK_Y, -2.68), true)

	# Flickering Sodium Floodlights along Power Corridor
	for fi in range(5):
		var fx := 162.0 + float(fi) * 19.0
		_create_visual_box("HighwayFloodPole_%d" % fi, Vector3(0.24, 6.8, 0.24), Vector3(fx, 3.4, -2.85), _mat_rust_steel)
		_create_visual_box("HighwayFloodHead_%d" % fi, Vector3(1.15, 0.28, 0.55), Vector3(fx, 6.82, -2.55), _mat_rust_steel)
		var lens_mat := _make_emissive_mat(Color("#ffd188"), Color("#ff9434"), 1.55)
		var lens := _create_visual_box("HighwayFloodLens_%d" % fi, Vector3(0.95, 0.10, 0.36), Vector3(fx, 6.66, -2.50), lens_mat)
		lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fl := OmniLight3D.new()
		fl.light_color = Color("#ff983c")
		fl.light_energy = 2.45
		fl.omni_range = 14.5
		fl.light_volumetric_fog_energy = 0.22
		fl.position = Vector3(fx, 6.1, -0.95)
		_world_root.add_child(fl)
		if fi == 1 or fi == 3:
			_flicker_lights.append(fl)

	# Abandoned Vehicle Wrecks & Overturned Smoking Syndicate Armored Convoy (strictly Z <= -3.55)
	_spawn_wrecked_car(Vector3(164.0, SIDEWALK_Y, -3.85), Color("#5c3424"), -18.0, true)
	_spawn_wrecked_car(Vector3(210.5, SIDEWALK_Y, -3.65), Color("#2c3238"), 14.0, false)
	_spawn_wrecked_car(Vector3(232.0, SIDEWALK_Y, -3.78), Color("#463528"), 16.0, true)
	_spawn_overturned_convoy(Vector3(183.5, 0.0, -3.65), _mat_rust_hazard, _mat_rust_steel)

	# Highway Signage & Tilted Overhead Gantry
	_spawn_weathered_sign("Sign_HighwayWarn", "POWER CORRIDOR // 440KV", Vector3(163.5, 5.15, -3.35), Vector2(5.4, 0.92), Color("#ff9e4a"), Color("#16100d"))
	District07Dressing.spawn_tilted_highway_gantry_sign(_world_root, Vector3(174.0, 5.05, -3.45))
	_spawn_weathered_sign("Sign_Siphon1Tag", "SIPHON RELAY #1", Vector3(192.0, 4.65, -3.35), Vector2(4.6, 0.90), Color("#ff525c"), Color("#160e10"))

	# Bonus Convoy Blackbox Terminal (X = +185.0)
	var blackbox := _spawn_prop(InteractableProp.PropKind.CONVOY_BLACKBOX, Vector3(185.0, 0.0, -1.18), {
		"title": "Convoy Lazarus-07 Blackbox"
	})
	blackbox.name = "D07ConvoyBlackboxTerminal"

	# === STORY OBJECTIVE: LAZARUS SIPHON RELAY #1 (X = +192.0, [E] or [Q] sabotage!) ===
	var siphon_1 := _spawn_prop(InteractableProp.PropKind.SIPHON_RELAY, Vector3(192.0, 0.0, -1.18), {
		"title": "Siphon Relay #1",
		"quest_item_id": "d07_siphon_1",
		"ram_cost": 0
	})
	siphon_1.name = "D07SiphonRelay1"
	siphon_1.siphon_relay_sabotaged.connect(func(_rid: String, _p: Vector3) -> void: _check_varken_deployment())

	# Corridor Loot Crates & Enemy Patrols
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(171.0, 0.0, -1.25), {
		"title": "Convoy Escort Crate", "scrap": 24, "credits": 70, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(226.0, 0.0, -1.25), {
		"title": "Syndicate Ordnance Case", "scrap": 28, "credits": 85, "chips": 1
	})

	_spawn_enforcer(Vector3(168.0, 0.0, -0.3), "d07_marauder", "HIGHWAY MARAUDER")
	_spawn_drone(Vector3(181.0, 2.05, -0.3))
	_spawn_enforcer(Vector3(205.0, 0.0, -0.3), "d07_marauder", "HIGHWAY MARAUDER")
	_spawn_drone(Vector3(220.0, 2.10, -0.3))
	_spawn_enforcer(Vector3(231.0, 0.0, -0.3), "d07_marauder", "HIGHWAY MARAUDER")


# ==============================================================================
# SUB-ZONE 4: UNDERPASS FOUNDRY & SIPHON YARD (X = +245 .. +315)
# ==============================================================================

func _build_subzone_4_underpass_foundry() -> void:
	# Towering Midground Glowing Orange Blast-Furnace Vents (Z = -6.1, depth 2.4 -> -4.9..-7.3 strictly inside L1!)
	District07Dressing.spawn_blast_furnace_vent(_world_root, "FoundryBlastFurnace_1", Vector3(258.0, 0.0, -6.1), _fire_lights)
	District07Dressing.spawn_blast_furnace_vent(_world_root, "FoundryBlastFurnace_2", Vector3(282.0, 0.0, -6.1), _fire_lights)
	District07Dressing.spawn_blast_furnace_vent(_world_root, "FoundryBlastFurnace_3", Vector3(304.0, 0.0, -6.1), _fire_lights)

	# Overhead Foundry Gantry Cranes with Slowly Swinging Suspended Hooks (legs strictly in open gaps between containers!)
	District07Dressing.spawn_overhead_gantry_crane(_world_root, "FoundryGantryCrane_W", Vector3(269.5, 8.4, -3.8), 21.6, _swinging_hooks)
	District07Dressing.spawn_overhead_gantry_crane(_world_root, "FoundryGantryCrane_E", Vector3(292.5, 8.4, -3.8), 19.0, _swinging_hooks)

	# Stacked Corrugated Shipping Containers forming an Industrial Foundry Canyon (strictly Z <= -2.65)
	var container_specs := [
		{"x": 252.0, "y": 1.35, "z": -3.85, "w": 6.4, "h": 2.7, "mat": _mat_rust_corr_a},
		{"x": 252.5, "y": 4.05, "z": -4.05, "w": 5.8, "h": 2.6, "mat": _mat_rust_corr_c},
		{"x": 265.0, "y": 1.35, "z": -4.00, "w": 6.8, "h": 2.7, "mat": _mat_rust_corr_b},
		{"x": 274.5, "y": 1.35, "z": -3.75, "w": 6.2, "h": 2.7, "mat": _mat_rust_corr_c},
		{"x": 275.0, "y": 4.05, "z": -3.95, "w": 5.6, "h": 2.6, "mat": _mat_rust_corr_a},
		{"x": 295.0, "y": 1.35, "z": -3.85, "w": 6.6, "h": 2.7, "mat": _mat_rust_corr_b},
		{"x": 295.5, "y": 4.05, "z": -4.05, "w": 6.0, "h": 2.6, "mat": _mat_rust_corr_c},
		{"x": 307.5, "y": 1.35, "z": -3.95, "w": 6.2, "h": 2.7, "mat": _mat_rust_corr_a},
	]
	for ci in range(container_specs.size()):
		var cs: Dictionary = container_specs[ci]
		_create_visual_box("FoundryContainer_%d" % ci, Vector3(float(cs["w"]), float(cs["h"]), 2.35), Vector3(float(cs["x"]), SIDEWALK_Y + float(cs["y"]), float(cs["z"])), cs["mat"] as Material)

	# Intermittent Steam Pressure Valves, Hanging Chains & Industrial Clutter (Z <= -2.55)
	District07Dressing.spawn_steam_pressure_valve(_world_root, "FoundrySteamValve_1", Vector3(249.0, SIDEWALK_Y, -2.62), _steam_valves, 0.2)
	District07Dressing.spawn_steam_pressure_valve(_world_root, "FoundrySteamValve_2", Vector3(270.5, SIDEWALK_Y, -2.62), _steam_valves, 1.9)
	District07Dressing.spawn_steam_pressure_valve(_world_root, "FoundrySteamValve_3", Vector3(301.5, SIDEWALK_Y, -2.62), _steam_valves, 3.4)
	District07Dressing.spawn_hanging_chains(_world_root, "FoundryChains_1", Vector3(262.0, 6.2, -2.65), 2.4, 3)
	District07Dressing.spawn_hanging_chains(_world_root, "FoundryChains_2", Vector3(286.0, 6.2, -2.65), 2.4, 3)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "FoundryClutter_1", Vector3(256.5, SIDEWALK_Y, -2.78), 1)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "FoundryClutter_2", Vector3(281.0, SIDEWALK_Y, -2.78), 0)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "FoundryClutter_3", Vector3(305.5, SIDEWALK_Y, -2.78), 2)
	_spawn_burning_drum(Vector3(259.5, SIDEWALK_Y, -2.62), true)
	_spawn_burning_drum(Vector3(284.5, SIDEWALK_Y, -2.62), true)

	# Foundry Signage & Warm Smelter Lighting
	_spawn_weathered_sign("Sign_FoundryZone", "UNDERPASS FOUNDRY // 04", Vector3(256.0, 4.95, -3.10), Vector2(5.4, 0.92), Color("#ff8a38"), Color("#170f0c"))
	_spawn_weathered_sign("Sign_Siphon2Tag", "SIPHON RELAY #2", Vector3(288.0, 4.65, -3.20), Vector2(4.6, 0.90), Color("#ff525c"), Color("#160e10"))
	_spawn_weathered_sign("Sign_SubstationAhead", "LAZARUS SUBSTATION ->", Vector3(310.0, 4.85, -3.10), Vector2(5.2, 0.90), Color("#54d8e8"), Color("#121216"))

	for flx in [254.0, 272.0, 290.0, 308.0]:
		var fl := OmniLight3D.new()
		fl.light_color = Color("#ff8434")
		fl.light_energy = 2.35
		fl.omni_range = 14.0
		fl.light_volumetric_fog_energy = 0.24
		fl.position = Vector3(flx, 5.4, -1.0)
		_world_root.add_child(fl)

	# Hidden Scrap-Guild Cache & Smelter Manifest Lore Terminal (X = +262 & +266!)
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(262.0, 0.0, -1.25), {
		"title": "Scrap-Guild Foundry Cache", "scrap": 32, "credits": 95, "chips": 1, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(266.0, 0.0, -1.25), {
		"title": "Smelter Manifest #409", "lore_id": "lore_d07_lazarus_convoys"
	})

	# === STORY OBJECTIVE: LAZARUS SIPHON RELAY #2 (X = +288.0, [E] or [Q] sabotage!) ===
	var siphon_2 := _spawn_prop(InteractableProp.PropKind.SIPHON_RELAY, Vector3(288.0, 0.0, -1.18), {
		"title": "Siphon Relay #2",
		"quest_item_id": "d07_siphon_2",
		"ram_cost": 0
	})
	siphon_2.name = "D07SiphonRelay2"
	siphon_2.siphon_relay_sabotaged.connect(func(_rid: String, _p: Vector3) -> void: _check_varken_deployment())

	# Foundry Ambush Wave (Marauders + Industrial Drones)
	_spawn_enforcer(Vector3(259.0, 0.0, -0.3), "d07_marauder", "FOUNDRY MARAUDER")
	_spawn_drone(Vector3(271.0, 2.05, -0.3))
	_spawn_enforcer(Vector3(279.0, 0.0, -0.3), "d07_marauder", "FOUNDRY MARAUDER")
	_spawn_drone(Vector3(294.0, 2.10, -0.3))
	_spawn_enforcer(Vector3(301.0, 0.0, -0.3), "d07_marauder", "FOUNDRY MARAUDER")


# ==============================================================================
# SUB-ZONE 5: LAZARUS SUBSTATION ARENA & ILLUMINATED SPIRE LIFT A3 (X = +315 .. +385)
# ==============================================================================

func _build_subzone_5_lazarus_substation() -> void:
	var dark_steel := District07Dressing.make_rust_steel_mat(Color("#424852"), Color("#823d1e"), 0.44, 0.35, 0.32, 1.1)
	var hv_cyan_mat := _make_emissive_mat(Color("#5ce6f5"), Color("#28c8ea"), 1.05)
	_arc_mats.append(hv_cyan_mat)

	# Substation Rear Wall & Chain-Link Security Fence (X = 315..368, strictly Z <= -2.65)
	_create_visual_box("SubstationBackWall", Vector3(56.0, 9.2, 1.2), Vector3(342.0, 4.6, -5.8), _mat_pier_concrete)
	_spawn_chain_link_fence(Vector3(342.0, SIDEWALK_Y, -2.65), 52.0, 2.8)
	var top_rail := _create_visual_box("SubFenceTopRail", Vector3(52.0, 0.07, 0.07), Vector3(342.0, SIDEWALK_Y + 2.82, -2.65), _mat_rust_steel)
	top_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for fpx in range(318, 368, 6):
		_create_cylinder("SubFencePost_%d" % fpx, 0.048, 2.85, Vector3(float(fpx), SIDEWALK_Y + 1.42, -2.65), Vector3.ZERO, _mat_rust_steel)
		var arm := _create_visual_box("SubFenceArm_%d" % fpx, Vector3(0.05, 0.46, 0.05), Vector3(float(fpx), SIDEWALK_Y + 3.00, -2.52), _mat_rust_steel)
		arm.rotation_degrees.x = 34.0
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Entrance Steel Gantry Arch at X = 316.5 (positioned cleanly at Z = -2.15 so front leg stays <= +1.51, ZERO camera occlusion!)
	var gantry := PixelArtFactory.load_model_instance("gantry_arch_gears")
	if gantry != null:
		gantry.name = "SubstationEntryGantry"
		gantry.position = Vector3(316.5, 0.0, -2.15)
		_world_root.add_child(gantry)

	# 4 Towering 440KV Transformers with Arcing Cyan Filaments along Varken Arena (X = 324..360)
	var transformer_xs := [324.0, 336.0, 348.0, 360.0]
	for ti in range(transformer_xs.size()):
		var tx: float = float(transformer_xs[ti])
		_create_visual_box("TransformerPlinth_%d" % ti, Vector3(6.2, 0.50, 2.6), Vector3(tx, 0.25, -4.05), _mat_pier_concrete)
		_create_visual_box("TransformerCore_%d" % ti, Vector3(5.2, 3.6, 2.1), Vector3(tx, 2.30, -4.15), dark_steel)
		for fi in range(-2, 3):
			_create_visual_box("TransFin_%d_%d" % [ti, fi], Vector3(0.18, 3.0, 2.45), Vector3(tx + float(fi) * 0.95, 2.3, -4.10), _mat_rust_steel)
		for cx_off in [-1.5, 0.0, 1.5]:
			_create_cylinder("Insulator_%d_%d" % [ti, int(cx_off * 10)], 0.22, 1.15, Vector3(tx + cx_off, 4.65, -4.10), Vector3.ZERO, _mat_rust_steel)
			var coil := _create_cylinder("HVCoil_%d_%d" % [ti, int(cx_off * 10)], 0.16, 0.65, Vector3(tx + cx_off, 5.45, -4.10), Vector3.ZERO, hv_cyan_mat)
			coil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fil := _create_visual_box("HVArcFilament_%d" % ti, Vector3(2.95, 0.06, 0.06), Vector3(tx, 5.56, -4.10), hv_cyan_mat)
		fil.rotation_degrees.z = 3.5 if (ti % 2 == 0) else -3.5
		fil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_arc_filaments.append(fil)
		District07Dressing.create_hv_arc_sparks(_world_root, Vector3(tx, 5.55, -4.05))
		var core_bar := _create_visual_box("TransCoreBar_%d" % ti, Vector3(0.18, 2.2, 0.08), Vector3(tx, 2.35, -3.06), hv_cyan_mat)
		core_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var arc_l := OmniLight3D.new()
		arc_l.light_color = Color("#48e6ff")
		arc_l.light_energy = 2.35
		arc_l.omni_range = 13.5
		arc_l.light_volumetric_fog_energy = 0.22
		arc_l.position = Vector3(tx, 4.4, -1.4)
		_world_root.add_child(arc_l)
		_arc_lights.append(arc_l)

	for cbi in range(4):
		var cbx := 318.5 + float(cbi) * 11.8
		District07Dressing.spawn_capacitor_bank(_world_root, "SubstationCapBank_%d" % cbi, Vector3(cbx, SIDEWALK_Y, -3.45), _arc_mats)

	District07Dressing.spawn_substation_floor_conduits(_world_root, transformer_xs, 342.0)

	for cy in [4.85, 5.55]:
		var bus := _create_visual_box("HVConduitBus_%d" % int(cy * 10), Vector3(48.0, 0.085, 0.085), Vector3(342.0, cy, -3.65), hv_cyan_mat)
		bus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Warm-Copper & Electric-Cyan Arena Floodlights illuminating Varken & unobstructed arena (X = 322..364)
	for ax in [328.0, 344.0, 358.0]:
		var arena_spot := SpotLight3D.new()
		arena_spot.light_color = Color("#ffbd78") if int(ax) == 344 else Color("#8cd8ff")
		arena_spot.light_energy = 10.5
		arena_spot.light_volumetric_fog_energy = 0.45
		arena_spot.spot_range = 20.0
		arena_spot.spot_angle = 48.0
		arena_spot.position = Vector3(ax, 10.2, 0.65)
		arena_spot.rotation_degrees = Vector3(-84.0, 0.0, 0.0)
		_world_root.add_child(arena_spot)

	_spawn_weathered_sign("Sign_HVWarn_1", "DANGER // 440KV", Vector3(320.5, 2.05, -2.58), Vector2(1.95, 0.62), Color("#ffd04a"), Color("#16120c"), 128)
	_spawn_weathered_sign("Sign_HVWarn_2", "HIGH VOLTAGE", Vector3(341.0, 2.05, -2.58), Vector2(1.85, 0.60), Color("#ffd04a"), Color("#16120c"), 112)
	_spawn_weathered_sign("Sign_HVWarn_3", "SPIRE ACCESS ONLY", Vector3(361.5, 2.05, -2.58), Vector2(2.05, 0.62), Color("#ff685c"), Color("#160d10"), 128)
	_spawn_weathered_sign("Sign_LazarusSub", "LAZARUS // 440KV ARENA", Vector3(336.0, 5.10, -3.15), Vector2(5.8, 1.05), Color("#48e6ff"), Color("#0d1218"), 144)

	# ==========================================================================
	# SLEEK ILLUMINATED INDUSTRIAL SPIRE TRANSIT BULKHEAD & GLASS-FRAMED
	# ELEVATOR SHAFT AT X = +372.0..+383.0 (ZERO UGLY BLACK BLOCK!)
	# ==========================================================================
	_build_illuminated_spire_lift_a3_terminal()

	# Interactive Spire Lift Console at X = +372.0
	var spire_lift := _spawn_prop(InteractableProp.PropKind.SPIRE_LIFT, Vector3(372.0, 0.0, -1.15), {
		"title": "SPIRE LIFT A3"
	})
	spire_lift.name = "D07SpireLiftConsole"

	# Post-Boss Substation Vault Crate at X = +367.5
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(367.5, 0.0, -1.25), {
		"title": "Lazarus Substation Vault", "scrap": 30, "credits": 100, "chips": 2, "stims": 1
	})

	# Deploy EXO-COMMANDER VARKEN if relays already offline (or backwards-compatible save); otherwise deploys when Relay #2 is cut!
	_check_varken_deployment()


func _build_illuminated_spire_lift_a3_terminal() -> void:
	var lift_root := Node3D.new()
	lift_root.name = "SpireLiftA3TerminalStructure"
	lift_root.add_to_group("d07_spire_lift_structure")
	_world_root.add_child(lift_root)

	var brushed_copper := District07Dressing.make_rust_steel_mat(Color("#47362b"), Color("#9e5226"), 0.28, 0.0, 0.0)
	var titanium_trim := District07Dressing.make_matte_mat(Color("#4c4643"), 0.36, 0.78)
	var amber_rail_mat := _make_emissive_mat(Color("#ffcf78"), Color("#ff9836"), 2.1)
	var cyan_guide_mat := _make_emissive_mat(Color("#88f6ff"), Color("#42d8f0"), 1.85)

	var glass_mat := StandardMaterial3D.new()
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.albedo_color = Color(0.55, 0.78, 0.88, 0.24)
	glass_mat.roughness = 0.08
	glass_mat.metallic = 0.35
	glass_mat.emission_enabled = true
	glass_mat.emission = Color("#3a6e7c")
	glass_mat.emission_energy_multiplier = 0.45

	var qm := get_node_or_null("/root/QuestManager")
	var unlocked := GameState.varken_defeated or (qm != null and (bool(qm.get("act2_completed")) or bool(qm.call("is_quest_completed", "act2_03_lazarus_substation")) or bool(qm.get("has_spire_cipher"))))
	var seal_col := Color("#43f08c") if unlocked else Color("#ff4256")
	_spire_lift_seal_mat = _make_emissive_mat(seal_col.lightened(0.15), seal_col, 1.95)
	_beacon_mats.append(_spire_lift_seal_mat)

	# 1. Illuminated Overhead Spire Transit Arch Gantry framing X = +372.0
	_create_visual_box("SpireArchPillarBack", Vector3(0.68, 7.2, 0.68), Vector3(372.0, 3.6, -2.55), brushed_copper, lift_root)
	_create_visual_box("SpireArchPillarEast", Vector3(0.68, 7.2, 0.68), Vector3(382.5, 3.6, -2.55), brushed_copper, lift_root)
	_create_visual_box("SpireArchHeader", Vector3(11.8, 0.82, 1.65), Vector3(377.2, 7.15, -2.15), titanium_trim, lift_root)
	_create_visual_box("SpireArchSealBar", Vector3(10.6, 0.16, 0.14), Vector3(377.2, 6.62, -1.32), _spire_lift_seal_mat, lift_root)
	_spawn_weathered_sign("Sign_SpireLiftA3", "SPIRE LIFT A3 // EXECUTIVE", Vector3(377.2, 4.95, -1.85), Vector2(6.2, 1.05), Color("#ffba5c"), Color("#18120e"), 160)

	# 2. Towering Glass-Framed Elevator Shaft & Illuminated Cab (X = 378.5, Z = -3.6, recessed strictly behind rear curb!)
	var sx := 378.5
	var sz := -3.6
	_create_visual_box("LiftDeckPad", Vector3(8.5, 0.24, 3.0), Vector3(sx, 0.12, -3.55), titanium_trim, lift_root)
	# 4 corner brushed-steel structural shaft columns rising high into the smog
	for ox in [-2.8, 2.8]:
		for oz in [-1.5, 1.5]:
			_create_visual_box("ShaftCol_%d_%d" % [int(ox * 10), int(oz * 10)], Vector3(0.36, 20.0, 0.36), Vector3(sx + ox, 10.0, sz + oz), brushed_copper, lift_root)
		# Vertical illuminated amber/cyan elevator guide rails inside shaft
		var rail := _create_visual_box("ShaftLightRail_%d" % int(ox * 10), Vector3(0.10, 19.2, 0.10), Vector3(sx + ox * 0.88, 9.8, sz + 1.42), amber_rail_mat if ox < 0.0 else cyan_guide_mat, lift_root)
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Horizontal structural cross-braces every 3.5m up the glass shaft
	for ry in [3.4, 6.8, 10.2, 13.6, 17.0]:
		_create_visual_box("ShaftRingF_%d" % int(ry), Vector3(5.8, 0.20, 0.20), Vector3(sx, ry, sz + 1.50), titanium_trim, lift_root)
		_create_visual_box("ShaftRingB_%d" % int(ry), Vector3(5.8, 0.20, 0.20), Vector3(sx, ry, sz - 1.50), titanium_trim, lift_root)
	# Translucent glass shaft front glazing & glowing elevator cab docked at platform level
	var front_glass := _create_visual_box("ShaftGlassFront", Vector3(5.2, 18.8, 0.06), Vector3(sx, 9.6, sz + 1.46), glass_mat, lift_root)
	front_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Docked Illuminated Spire Elevator Cab (visible cleanly through the glass!)
	_create_visual_box("LiftCabFloor", Vector3(4.6, 0.26, 2.4), Vector3(sx, 0.35, sz), titanium_trim, lift_root)
	_create_visual_box("LiftCabRoof", Vector3(4.6, 0.28, 2.4), Vector3(sx, 3.65, sz), titanium_trim, lift_root)
	_create_visual_box("LiftCabBack", Vector3(4.5, 3.2, 0.16), Vector3(sx, 2.0, sz - 1.15), brushed_copper, lift_root)
	var cab_glow := _create_visual_box("LiftCabInteriorLight", Vector3(3.8, 0.16, 1.4), Vector3(sx, 3.46, sz), amber_rail_mat, lift_root)
	cab_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cab_trim := _create_visual_box("LiftCabStatusStrip", Vector3(4.2, 0.12, 0.08), Vector3(sx, 2.15, sz - 1.04), _spire_lift_seal_mat, lift_root)
	cab_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 3. Sleek Low-Profile Illuminated Transit Barrier at X = 384.2 (open glass & glowing copper stanchions — NEVER a giant black wall!)
	for bz in [-1.8, 0.6]:
		_create_visual_box("EastStanchion_%d" % int(bz * 10), Vector3(0.28, 3.6, 0.28), Vector3(384.4, 1.8, bz), brushed_copper, lift_root)
	_create_visual_box("EastGlassGuard", Vector3(0.08, 2.8, 2.6), Vector3(384.4, 1.5, -0.6), glass_mat, lift_root)
	_create_visual_box("EastBarrierLight", Vector3(0.14, 0.12, 2.6), Vector3(384.4, 3.4, -0.6), amber_rail_mat, lift_root)

	# Architectural illumination bathing SPIRE LIFT A3 & glass shaft in crisp golden-amber + status glow
	var lift_key := OmniLight3D.new()
	lift_key.name = "SpireLiftWarmKey"
	lift_key.light_color = Color("#ffbe72")
	lift_key.light_energy = 3.2
	lift_key.omni_range = 14.5
	lift_key.light_volumetric_fog_energy = 0.25
	lift_key.position = Vector3(376.5, 4.2, -0.4)
	lift_root.add_child(lift_key)

	_spire_lift_status_light = OmniLight3D.new()
	_spire_lift_status_light.name = "SpireLiftStatusLight"
	_spire_lift_status_light.light_color = seal_col
	_spire_lift_status_light.light_energy = 2.4
	_spire_lift_status_light.omni_range = 10.5
	_spire_lift_status_light.light_volumetric_fog_energy = 0.20
	_spire_lift_status_light.position = Vector3(372.5, 2.8, -0.6)
	lift_root.add_child(_spire_lift_status_light)

	# Massive Syndicate Spire Base Support Buttresses rising cleanly inside Layer 3 (Z = -35..-42.5, ZERO overlap with L2 highway or Metro!)
	for b_idx in range(2):
		var bx := 392.0 + float(b_idx) * 14.0
		var bz := -35.0 - float(b_idx) * 7.5
		_create_visual_box("SpireBaseButtress_%d" % b_idx, Vector3(6.2, 52.0, 5.5), Vector3(bx, 24.0, bz), brushed_copper, _backdrop_root)
		var b_strip := _create_visual_box("SpireButtressStrip_%d" % b_idx, Vector3(0.55, 46.0, 0.25), Vector3(bx - 3.15, 24.0, bz + 2.8), amber_rail_mat, _backdrop_root)
		b_strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ==============================================================================
# OVERHEAD POWER CABLES, SHORT-CIRCUIT FAULT NODES & STREETLAMPS
# ==============================================================================

func _build_power_grid_and_streetlamps() -> void:
	# Rusted Steel Utility Poles along the entire 400m viaduct (strictly Z = -2.72, clear of Relay signage!)
	var pole_xs := [34.0, 56.0, 158.0, 176.0, 197.5, 214.0, 231.0, 248.0, 267.0, 283.5, 306.0]
	for pi in range(pole_xs.size()):
		var px: float = float(pole_xs[pi])
		District07Dressing.spawn_utility_pole(_world_root, "D07UtilityPole_%d" % int(px), Vector3(px, SIDEWALK_Y, -2.72), 6.2)
		if pi > 0:
			var prev_x: float = float(pole_xs[pi - 1])
			if px - prev_x <= 26.0:
				District07Dressing.spawn_bundled_power_cables(
					_world_root,
					Vector3(prev_x, 5.85, -2.72),
					Vector3(px, 5.85, -2.72),
					0.58,
					3
				)

	# === 8 HIGH-DETAIL SHORT-CIRCUITING ELECTRICAL FAULT NODES (STRICTLY Z <= -2.45 OR Y >= 3.8!) ===
	var fault_specs := [
		{"name": "Fault_Viaduct_1",  "pos": Vector3(48.0,  4.45, -2.65), "var": "dangling_cable", "ph": 0.1},
		{"name": "Fault_Market_2",   "pos": Vector3(102.0, 5.15, -2.85), "var": "pole_insulator", "ph": 0.9},
		{"name": "Fault_Market_3",   "pos": Vector3(148.0, 2.45, -2.68), "var": "blown_junction", "ph": 1.6},
		{"name": "Fault_Corridor_4", "pos": Vector3(168.0, 4.35, -2.58), "var": "dangling_cable", "ph": 0.4},
		{"name": "Fault_Corridor_5", "pos": Vector3(188.5, 4.35, -2.55), "var": "dangling_cable", "ph": 0.0},
		{"name": "Fault_Corridor_6", "pos": Vector3(196.0, 2.55, -2.65), "var": "blown_junction", "ph": 0.15},
		{"name": "Fault_Corridor_7", "pos": Vector3(214.0, 4.55, -2.60), "var": "pole_insulator", "ph": 0.8},
		{"name": "Fault_Foundry_8",  "pos": Vector3(284.5, 4.30, -2.58), "var": "dangling_cable", "ph": 0.05},
	]
	for fs in fault_specs:
		var handle := District07Dressing.spawn_short_circuit_fault_node(
			_world_root,
			str(fs["name"]),
			fs["pos"] as Vector3,
			str(fs["var"]),
			float(fs["ph"])
		)
		_electrical_faults.append(handle)

	# Warm Sodium-Amber Streetlamps spaced cleanly across the 400m viaduct (strictly Z = -2.48)
	for lx in [12.0, 36.0, 58.0, 152.0, 186.0, 238.0, 264.0, 314.0, 366.0]:
		var lamp := PixelArtFactory.load_model_instance("streetlamp_double")
		if lamp != null:
			lamp.name = "D07StreetLamp_%d" % int(lx)
			lamp.position = Vector3(lx, SIDEWALK_Y, -2.48)
			lamp.add_to_group("d07_decorative_props")
			_world_root.add_child(lamp)
		var l := OmniLight3D.new()
		l.light_color = Color("#ff9e44") if lx < 318.0 else Color("#74dcff")
		l.light_energy = 1.65
		l.omni_range = 11.2
		l.light_volumetric_fog_energy = 0.14
		l.position = Vector3(lx, 5.15, -0.8)
		_world_root.add_child(l)


# ==============================================================================
# INDUSTRIAL ASH, EMBERS, SULFUR STEAM PLUMES, SMOG SHAFTS & FOREGROUND PARALLAX
# (ZERO SECTOR 04 RAIN!)
# ==============================================================================

func _build_atmosphere_and_foreground_framing() -> void:
	# Rising Street-Grate Sulfur/Steam Plumes along curb (strictly Z = -2.48)
	for sx in [10.0, 32.0, 64.0, 96.0, 130.0, 172.0, 206.0, 240.0, 276.0, 312.0, 354.0]:
		_spawn_steam_vent(Vector3(sx, SIDEWALK_Y, -2.48))

	# Drifting Industrial Ash & Glowing Embers across all 5 Sub-Zones (strictly Z <= -1.35, NEVER crossing camera lens!)
	District07Dressing.spawn_industrial_ash_field(_world_root, "D07AshField_S1", Vector3(22.0, 3.0, -2.4), 64.0)
	District07Dressing.spawn_industrial_ash_field(_world_root, "D07AshField_S2", Vector3(106.0, 3.2, -2.4), 86.0)
	District07Dressing.spawn_industrial_ash_field(_world_root, "D07AshField_S3", Vector3(198.0, 3.1, -2.4), 84.0)
	District07Dressing.spawn_industrial_ash_field(_world_root, "D07AshField_S4", Vector3(280.0, 3.2, -2.4), 72.0)
	District07Dressing.spawn_industrial_ash_field(_world_root, "D07AshField_S5", Vector3(348.0, 3.1, -2.4), 68.0)

	# Hazy Burnt-Copper Industrial Smog Wisps & Soft Diagonal Sunset Smog Shafts (strictly background Z <= -3.8)
	District07Dressing.spawn_drifting_mist_band(_world_root, "D07Smog_S1", Vector3(20.0, 2.0, -3.8), 56.0, Color("#c46c36"))
	District07Dressing.spawn_drifting_mist_band(_world_root, "D07Smog_S2", Vector3(105.0, 2.1, -3.8), 76.0, Color("#d4783c"))
	District07Dressing.spawn_drifting_mist_band(_world_root, "D07Smog_S3", Vector3(198.0, 2.3, -3.8), 76.0, Color("#c96b32"))
	District07Dressing.spawn_drifting_mist_band(_world_root, "D07Smog_S4", Vector3(280.0, 2.3, -3.8), 66.0, Color("#e06828"))
	District07Dressing.spawn_drifting_mist_band(_world_root, "D07Smog_S5", Vector3(346.0, 2.2, -3.8), 62.0, Color("#b86b3a"))

	for shx in [28.0, 94.0, 174.0, 232.0, 286.0, 352.0]:
		District07Dressing.spawn_warm_smog_shaft(_backdrop_root, "D07SmogShaft_%d" % int(shx), Vector3(shx, 6.2, -7.8), 5.2, 13.0)

	# Sparse Foreground Rusted-Steel Parallax Framing across full 400m (Z = +4.95..+5.22, ZERO collision)
	District07Dressing.build_foreground_parallax_framing(_backdrop_root)


# ==============================================================================
# 5-LAYER INDUSTRIAL MEGACITY BACKDROP (Z = -10 .. -130) + ELEVATED VIADUCT TRAIN
# ==============================================================================

func _build_parallax_skyline() -> void:
	if _skyline_backdrop == null:
		_skyline_backdrop = SKYLINE_BACKDROP_SCRIPT.new()

	# Keep the continuous 4-car articulated Cyber-Metro Train gliding cleanly in the L2/L3 buffer (Z = -26.0, spans -24.54..-27.46)!
	_skyline_backdrop.build_elevated_metro_viaduct(_backdrop_root, {
		"x_min": -135.0,
		"x_max": 475.0,
		"start_x": -115.0,
		"end_x": 455.0,
		"y_level": 12.2,
		"z_pos": -26.0,
		"add_west_portal": false,
		"trains": [
			{
				"x0": -115.0,
				"dir": 1.0,
				"spd": 28.0,
				"z_off": 0.48,
				"cooldown_min": 10.0,
				"cooldown_max": 12.5,
				"initial_cooldown": 0.0,
			},
		],
	})

	# Dedicated Blade Runner 2049 Copper-Smog Layers 2, 3, 4 & 5 (Z = -10 down to Z = -130!)
	District07Dressing.build_industrial_skyline_5_layers(_backdrop_root, _hover_traffic, _swinging_hooks, _flare_mats)


# ==============================================================================
# HELPERS: STAIRS, LADDERS, PROPS, NPCS, ENEMIES, SIGNS
# ==============================================================================

func _pick_slum_window_mode(si: int, row: int, col: int, palette: String) -> String:
	var h := (si * 7 + row * 13 + col * 5) % 10
	if h == 0 or h == 1:
		return "unlit"
	if h == 2:
		return "shuttered"
	if h == 3:
		return "boarded"
	if palette == "cyan":
		return "lit_cyan" if (h % 3 != 0) else "lit_amber"
	if palette == "mixed":
		return "lit_amber" if (h % 2 == 0) else "lit_cyan"
	return "lit_amber" if (h % 5 != 0) else "lit_cyan"


func _spawn_slum_kiosk_glb(pos: Vector3, light_col: Color, with_steam: bool) -> void:
	var kiosk := PixelArtFactory.load_model_instance("shop_kiosk_detailed")
	if kiosk != null:
		kiosk.name = "MarketKiosk_%d" % int(pos.x)
		kiosk.position = pos
		kiosk.add_to_group("d07_decorative_props")
		kiosk.add_to_group("d07_market_stalls")
		_world_root.add_child(kiosk)
	if with_steam:
		var steam := VfxFactory.create_steam_particles("noodle_steam")
		steam.position = pos + Vector3(-0.65, 1.05, 0.45)
		_world_root.add_child(steam)
	var kl := OmniLight3D.new()
	kl.light_color = light_col
	kl.light_energy = 1.75
	kl.omni_range = 7.8
	kl.light_volumetric_fog_energy = 0.14
	kl.position = Vector3(pos.x, 2.35, -0.85)
	_world_root.add_child(kl)


func _on_catwalk_relay_hacked() -> void:
	if _slum_gate != null and is_instance_valid(_slum_gate):
		_slum_gate.remote_disable()
	GameState.push_notification("ARCADE SECURITY RELAY OVERRIDDEN — STREET LASER GANTRY DISABLED!")


func _spawn_overturned_convoy(pos: Vector3, armor_mat: Material, metal_mat: Material) -> void:
	var convoy := Node3D.new()
	convoy.name = "OverturnedSyndicateConvoy"
	convoy.position = pos
	convoy.add_to_group("d07_vehicles")
	convoy.add_to_group("d07_decorative_props")
	_world_root.add_child(convoy)

	var hull_pivot := Node3D.new()
	hull_pivot.position = Vector3(0.0, 1.15, 0.0)
	hull_pivot.rotation_degrees = Vector3(22.0, -7.0, -9.0)
	convoy.add_child(hull_pivot)

	_create_visual_box("ConvoyChassis", Vector3(8.6, 2.2, 2.1), Vector3.ZERO, armor_mat, hull_pivot)
	_create_visual_box("ConvoyCab", Vector3(2.4, 1.7, 1.95), Vector3(4.9, -0.15, 0.0), metal_mat, hull_pivot)
	_create_visual_box("ConvoyRoofTurret", Vector3(1.6, 0.45, 1.2), Vector3(-1.2, 1.25, 0.0), metal_mat, hull_pivot)
	var hull_fill := OmniLight3D.new()
	hull_fill.light_color = Color("#ff9c4c")
	hull_fill.light_energy = 2.35
	hull_fill.omni_range = 11.5
	hull_fill.light_volumetric_fog_energy = 0.16
	hull_fill.position = Vector3(-0.5, 3.2, 2.1)
	convoy.add_child(hull_fill)

	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color("#161312")
	wheel_mat.roughness = 0.88
	for wx in [-3.1, -0.8, 1.8, 4.6]:
		for wz in [-1.08, 1.08]:
			_create_cylinder("ConvoyWheel_%d_%d" % [int(wx * 10), int(wz * 10)], 0.56, 0.34, Vector3(wx, -0.85, wz), Vector3(90.0, 0.0, 0.0), wheel_mat, hull_pivot)

	var beacon_mat := _make_emissive_mat(Color("#ff5247"), Color("#ff382e"), 1.65)
	_beacon_mats.append(beacon_mat)
	var beacon := _create_visual_box("ConvoyHazardBeacon", Vector3(0.45, 0.24, 0.45), Vector3(4.2, 0.92, 0.0), beacon_mat, hull_pivot)
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var wreck_light := OmniLight3D.new()
	wreck_light.light_color = Color("#ff7638")
	wreck_light.light_energy = 2.0
	wreck_light.omni_range = 8.5
	wreck_light.light_volumetric_fog_energy = 0.22
	wreck_light.position = Vector3(2.5, 1.8, 1.1)
	convoy.add_child(wreck_light)
	_fire_lights.append(wreck_light)

	if DisplayServer.get_name() != "headless":
		var smoke := GPUParticles3D.new()
		smoke.name = "ConvoyWreckSmoke"
		smoke.amount = 28
		smoke.lifetime = 2.6
		smoke.preprocess = 1.4
		var proc := ParticleProcessMaterial.new()
		proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		proc.emission_box_extents = Vector3(1.8, 0.2, 0.5)
		proc.direction = Vector3(-0.22, 1.0, 0.0)
		proc.spread = 18.0
		proc.initial_velocity_min = 1.2
		proc.initial_velocity_max = 2.2
		proc.gravity = Vector3(0.0, 0.35, 0.0)
		proc.scale_min = 1.1
		proc.scale_max = 2.8
		smoke.process_material = proc
		smoke.draw_pass_1 = VfxFactory.create_foot_dust_quad()
		smoke.material_override = VfxFactory.get_soft_smoke_material(Color(0.28, 0.22, 0.19, 0.44))
		smoke.position = Vector3(2.2, 2.0, 0.15)
		convoy.add_child(smoke)


func _build_walkable_catwalk_stairs(prefix: String, x_start: float, x_end: float, y_bottom: float, y_top: float, z_center: float) -> void:
	var grating_mat := _mat_industrial_grate
	var span := absf(x_end - x_start)
	var height := y_top - y_bottom
	var step_count := 14
	var dx := (x_end - x_start) / float(step_count)
	var dy := height / float(step_count)
	var step_w := absf(dx) + 0.08

	for si in range(step_count):
		var sx := x_start + dx * (float(si) + 0.5)
		var sy := y_bottom + dy * float(si + 1)
		_create_visual_box("%s_Step_%d" % [prefix, si], Vector3(step_w, 0.12, 2.05), Vector3(sx, sy - 0.06, z_center), grating_mat)

	var mid_x := (x_start + x_end) * 0.5
	var mid_y := (y_bottom + y_top) * 0.5
	var slope_len := sqrt(span * span + height * height)
	var slope_angle := atan2(height, span) * (1.0 if x_end > x_start else -1.0)
	for sz_off in [-0.98, 0.98]:
		var stringer := _create_visual_box("%s_Stringer_%d" % [prefix, int(sz_off * 100)], Vector3(slope_len, 0.22, 0.12), Vector3(mid_x, mid_y - 0.14, z_center + sz_off), _mat_rust_steel)
		stringer.rotation.z = slope_angle
		var rail := _create_visual_box("%s_Rail_%d" % [prefix, int(sz_off * 100)], Vector3(slope_len, 0.08, 0.08), Vector3(mid_x, mid_y + 0.88, z_center + sz_off), _mat_rust_steel)
		rail.rotation.z = slope_angle

	var ramp_body := StaticBody3D.new()
	ramp_body.name = prefix + "_RampCollider"
	ramp_body.collision_layer = 1
	ramp_body.collision_mask = 0
	ramp_body.position = Vector3(mid_x, mid_y - 0.14, z_center)
	ramp_body.rotation.z = slope_angle
	_world_root.add_child(ramp_body)
	var rcol := CollisionShape3D.new()
	var rshape := BoxShape3D.new()
	rshape.size = Vector3(slope_len + 0.15, 0.24, 2.15)
	rcol.shape = rshape
	ramp_body.add_child(rcol)


func _spawn_wrecked_car(pos: Vector3, paint_col: Color, yaw_deg: float = 0.0, with_smoke: bool = false) -> void:
	var car := Node3D.new()
	car.name = "D07WreckedVehicle_%d" % int(pos.x)
	car.position = pos
	car.rotation_degrees.y = yaw_deg
	car.add_to_group("d07_vehicles")
	car.add_to_group("d07_decorative_props")
	_world_root.add_child(car)

	var model := PixelArtFactory.load_model_instance("retro_car_80s")
	if model != null:
		_tint_car_paint(model, paint_col)
		car.add_child(model)
	var tail := OmniLight3D.new()
	tail.light_color = Color("#ff3a2c")
	tail.light_energy = 1.05
	tail.omni_range = 4.2
	tail.light_volumetric_fog_energy = 0.0
	tail.position = Vector3(-1.85, 0.65, 0.35)
	car.add_child(tail)
	_flicker_lights.append(tail)

	if with_smoke:
		var smoke := VfxFactory.create_steam_particles("fire_smoke")
		smoke.position = Vector3(1.15, 0.95, 0.0)
		car.add_child(smoke)


func _tint_car_paint(node: Node, paint_col: Color) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.mesh.surface_get_material(s)
				if mat is StandardMaterial3D and mat.resource_name == "Mat_Car_Paint":
					var dup := mat.duplicate() as StandardMaterial3D
					dup.albedo_color = paint_col
					mi.set_surface_override_material(s, dup)
	for child in node.get_children():
		_tint_car_paint(child, paint_col)


func _spawn_burning_drum(pos: Vector3, extra_smoke: bool = false) -> void:
	var drum := PixelArtFactory.load_model_instance("oil_drum_fire")
	if drum != null:
		drum.name = "D07BurningDrum_%d" % int(pos.x)
		drum.position = pos
		drum.add_to_group("d07_decorative_props")
		_world_root.add_child(drum)
	var fl := OmniLight3D.new()
	fl.light_color = Color("#ff8438")
	fl.light_energy = 2.1
	fl.omni_range = 6.8
	fl.light_volumetric_fog_energy = 0.12
	fl.position = pos + Vector3(0.0, 1.15, 0.35)
	_world_root.add_child(fl)
	_fire_lights.append(fl)
	if extra_smoke:
		var smoke := VfxFactory.create_steam_particles("fire_smoke")
		smoke.position = pos + Vector3(0.0, 1.05, 0.0)
		_world_root.add_child(smoke)
		var sparks := VfxFactory.create_fire_embers_particles()
		sparks.position = pos + Vector3(0.0, 0.95, 0.0)
		_world_root.add_child(sparks)


func _spawn_clutter_prop(part_name: String, pos: Vector3, rot_y_deg: float = 0.0) -> Node3D:
	var part := PixelArtFactory.load_model_part("street_clutter_kit", part_name)
	if part != null:
		part.position = pos
		part.rotation_degrees.y = rot_y_deg
		part.add_to_group("d07_decorative_props")
		_world_root.add_child(part)
		return part
	return null


func _spawn_steam_vent(pos: Vector3) -> void:
	var grate := _create_visual_box("SteamGrate_%d" % int(pos.x), Vector3(0.75, 0.06, 0.50), pos + Vector3(0.0, 0.03, 0.0), _mat_industrial_grate)
	grate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grate.add_to_group("d07_decorative_props")
	var steam := VfxFactory.create_steam_particles("sewer_grate")
	steam.position = pos + Vector3(0.0, 0.14, 0.0)
	_world_root.add_child(steam)


func _spawn_chain_link_fence(pos: Vector3, width: float, height: float) -> void:
	var fence := _create_visual_box("ChainFence", Vector3(width, height, 0.03), pos + Vector3(0, height * 0.5, 0), PixelArtFactory.get_fence_material())
	fence.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_cylinder("FencePostL", 0.045, height, pos + Vector3(-width * 0.5, height * 0.5, 0), Vector3.ZERO, _mat_rust_steel)
	_create_cylinder("FencePostR", 0.045, height, pos + Vector3(width * 0.5, height * 0.5, 0), Vector3.ZERO, _mat_rust_steel)


func _spawn_weathered_sign(node_name: String, label: String, pos: Vector3, size_m: Vector2, accent: Color, bg: Color = Color("#16100d"), width_px: int = 0) -> Node3D:
	var sign_root := Node3D.new()
	sign_root.name = node_name
	sign_root.position = pos
	sign_root.add_to_group("d07_neon_signs")
	sign_root.set_meta("sign_size", size_m)
	sign_root.set_meta("sign_text", label)
	_world_root.add_child(sign_root)

	var cabinet := _create_visual_box("Cabinet", Vector3(size_m.x + 0.12, size_m.y + 0.12, 0.14), Vector3.ZERO, _mat_rust_steel, sign_root)
	cabinet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var resolved_w := width_px if width_px > 0 else maxi(112, label.length() * 6 + 18)
	var face := MeshInstance3D.new()
	face.name = "SignFace"
	var qm := QuadMesh.new()
	qm.size = size_m
	face.mesh = qm
	face.material_override = PixelArtFactory.create_weathered_sign_material(label, accent, bg, resolved_w, 28, 0.78)
	face.position = Vector3(0.0, 0.0, 0.075)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign_root.add_child(face)
	return sign_root


func _spawn_ladder(world_x: float, bottom_y: float, top_y: float, climb_z: float, opts: Dictionary = {}) -> Ladder3D:
	var lad := LADDER_SCRIPT.new() as Ladder3D
	_props_root.add_child(lad)
	lad.setup_ladder(world_x, bottom_y, top_y, climb_z, opts)
	return lad


func _spawn_prop(kind: InteractableProp.PropKind, pos: Vector3, opts: Dictionary = {}) -> InteractableProp:
	var prop := InteractableProp.new()
	_props_root.add_child(prop)
	prop.setup_prop(kind, pos, opts)
	return prop


func _spawn_npc(id: String, npc_name: String, role: String, pos: Vector3, opts: Dictionary = {}) -> NPCContact:
	var npc := NPC_CONTACT_SCRIPT.new() as NPCContact
	_entities_root.add_child(npc)
	npc.setup_npc(id, npc_name, role, pos, opts)
	if bool(opts.get("ambient", false)):
		npc.add_to_group("d07_ambient_npcs")
	npc.dialogue_requested.connect(func(n: Node3D) -> void: npc_dialogue_requested.emit(n))
	return npc


func _spawn_bg_citizen(pos: Vector3, variant_idx: int, with_umbrella: bool, opts: Dictionary = {}) -> BackgroundCitizen:
	var cit := BG_CITIZEN_SCRIPT.new() as BackgroundCitizen
	cit.name = "D07BgCitizen_%d_%d" % [int(pos.x), variant_idx]
	_entities_root.add_child(cit)
	cit.setup_bg_citizen(pos, variant_idx, with_umbrella, opts)
	cit.add_to_group("d07_ambient_npcs")
	return cit


func _spawn_enforcer(pos: Vector3, archetype: String = "d07_marauder", title: String = "HIGHWAY MARAUDER") -> EnemyEnforcer:
	var en := ENEMY_ENFORCER_SCRIPT.new() as EnemyEnforcer
	en.enemy_archetype = archetype
	en.enemy_title = title
	en.position = pos
	_entities_root.add_child(en)
	en.global_position = pos
	# Strictly clamp every enemy spawned on the Y=3.5 elevated iron catwalk inside walkable deck bounds
	# (West deck: 72..106, Ladder gap: 106..108, East deck: 108..142)
	if pos.y >= CATWALK_Y - 0.5:
		var is_west_deck := pos.x < 107.0
		var deck_min_x := 73.5 if is_west_deck else 109.5
		var deck_max_x := 104.5 if is_west_deck else 140.5
		en.set_patrol_bounds(deck_min_x, deck_max_x, -1.55, -0.05)
		en.add_to_group("d07_catwalk_enemies")
	return en


func _spawn_drone(pos: Vector3) -> EnemyDrone:
	var dr := ENEMY_DRONE_SCRIPT.new() as EnemyDrone
	dr.enemy_archetype = "d07_industrial_drone"
	dr.enemy_title = "INDUSTRIAL WELDER DRONE"
	_entities_root.add_child(dr)
	dr.global_position = pos
	return dr


func _spawn_boss(pos: Vector3, variant_id: String, title: String) -> EnemyBoss:
	var boss := ENEMY_BOSS_SCRIPT.new() as EnemyBoss
	boss.name = "ExoCommanderVarken"
	boss.boss_variant = variant_id
	boss.boss_title = title
	_entities_root.add_child(boss)
	boss.global_position = pos
	return boss


func _create_solid_block(block_name: String, sz: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = block_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	_world_root.add_child(body)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	col.shape = shape
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	return body


func _create_pass_through_slab(slab_name: String, sz: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var body := _create_solid_block(slab_name, sz, pos, mat)
	body.add_to_group("pass_through_slabs")
	return body


func _create_visual_box(box_name: String, sz: Vector3, pos: Vector3, mat: Material, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = box_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	(parent if parent != null else _world_root).add_child(mi)
	return mi


func _create_cylinder(cyl_name: String, radius: float, height: float, pos: Vector3, rot_deg: Vector3, mat: Material, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = cyl_name
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	(parent if parent != null else _world_root).add_child(mi)
	return mi


func _add_collider_box(body: StaticBody3D, sz: Vector3, pos: Vector3) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	col.shape = shape
	col.position = pos
	body.add_child(col)


func _make_emissive_mat(albedo: Color, emit_col: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.emission_enabled = true
	mat.emission = emit_col
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.45
	return mat
