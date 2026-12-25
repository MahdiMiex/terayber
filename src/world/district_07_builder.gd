class_name District07Builder
extends Node3D

## Builds Act 2 standalone map — "PORT SECTOR 07: SUNRISE CONTAINER HARBOR" (~400m, X: -15 .. +385):
##  - Coastal Golden-Rose Sunrise atmosphere with balanced shadows, SSR wet-pier & ocean reflections
##  - Layer -1 (Z = +2.6..+4.1, strictly Y <= 1.02m): Timber/rubber pier fenders, cast-iron bollards,
##    coiled hawsers, orange-white life-rings, low caution chains & dockside conduit runs
##  - Layer 0 (Z = -2.8..+2.5, Y = 0.0): Wet morning-dew Concrete034 quay deck, yellow/white harbor
##    lane markings, recessed steel gantry crane rails, drainage grates & quay sea wall
##  - Layer 1 (X = -15..+385): Bustling 5-Berth Container Port with Flatbed Semi-Trucks, Forklifts,
##    Straddle Carrier, Customs Gate, Rourke's Dispatch, Multi-Tier PBR Container Canyon with purposeful
##    container-step climbing, Nyx's Tarp Smuggler Booth, Tugboat Repair Slipway, 6 Towering 6-7 Story
##    Open-Lattice Climbable Gantry Cranes (Y = +16.6m..+19.2m booms!), 7 Overhead Swing Anchors,
##    Power Substation Relays (#1 X=+192, #2 X=+288), Pierhead Radar Tower, Varken Boss Arena (X=+344),
##    and Coastal-Industrial SPIRE LIFT A3 Terminal (X=+372)!
##  - Layers 2-6 (Z = -6 .. -345): Built by District07HarborVista (Sculpted ArrayMesh Cargo Ships,
##    Pleasure Yachts, Sailboat, Tugboats, Grand Luxury Cruise Liner, Tanker, Bay Suspension Bridge,
##    Rocky Breakwater Lighthouse, 3D FBM Coastal Mountain Islands, Distant Skyline & Sunrise Clouds!)

signal npc_dialogue_requested(npc: Node3D)
signal metro_requested(station_id: String)
signal portal_requested(target_pos: Vector3, enter_interior: bool)

const ENEMY_ENFORCER_SCRIPT := preload("res://src/entities/enemies/enemy_enforcer.gd")
const ENEMY_BOSS_SCRIPT := preload("res://src/entities/enemies/enemy_boss.gd")
const ENEMY_DRONE_SCRIPT := preload("res://src/entities/enemies/enemy_drone.gd")
const NPC_CONTACT_SCRIPT := preload("res://src/entities/npcs/npc_contact.gd")
const BG_CITIZEN_SCRIPT := preload("res://src/entities/npcs/background_citizen.gd")
const LADDER_SCRIPT := preload("res://src/world/ladder_3d.gd")

const WORLD_MIN_X: float = -15.0
const WORLD_MAX_X: float = 385.0
const CONT_DECK_Y: float = 2.68
const SIDEWALK_Y: float = 0.14
const ANIM_CULL_DIST_X: float = 65.0

var _world_root: Node3D
var _props_root: Node3D
var _entities_root: Node3D
var _backdrop_root: Node3D

# Real ambientCG 1K PBR Materials
var _mat_pier_road: ShaderMaterial
var _mat_pier_apron: ShaderMaterial
var _mat_quay_wall: ShaderMaterial
var _mat_catwalk_grate: ShaderMaterial
var _mat_crane_yellow: ShaderMaterial
var _mat_crane_hazard: ShaderMaterial
var _mat_dark_steel: ShaderMaterial
var _mat_ship_hull_red: ShaderMaterial
var _mat_ship_hull_navy: ShaderMaterial
var _mat_ship_hull_white: ShaderMaterial
var _mat_ocean: ShaderMaterial
var _container_mats: Array[ShaderMaterial] = []

# Dynamic animation handles
var _fire_lights: Array[OmniLight3D] = []
var _flicker_lights: Array[OmniLight3D] = []
var _arc_lights: Array[OmniLight3D] = []
var _arc_mats: Array[StandardMaterial3D] = []
var _beacon_mats: Array[StandardMaterial3D] = []
var _amber_beacon_mats: Array[StandardMaterial3D] = []
var _buoy_mats: Array[StandardMaterial3D] = []
var _spinning_fans: Array[Node3D] = []
var _radars: Array[Node3D] = []
var _lighthouse_pivots: Array[Node3D] = []
var _arc_filaments: Array[MeshInstance3D] = []
var _electrical_faults: Array[Dictionary] = []
var _welder_bays: Array[Dictionary] = []
var _swinging_hooks: Array[Dictionary] = []
var _steam_valves: Array[Dictionary] = []
var _bobbing_ships: Array[Dictionary] = []
var _moving_vessels: Array[Dictionary] = []
var _bridge_traffic: Array[Dictionary] = []
var _drifting_clouds: Array[Dictionary] = []
var _buoys: Array[Dictionary] = []
var _seagulls: Array[Dictionary] = []
var _perched_seagulls: Array[Dictionary] = []
var _air_traffic: Array[Dictionary] = []
var _schedule_board_rows: Array[Dictionary] = []
var _cached_player: Node3D = null

var _slum_gate: InteractableProp = null
var _spire_lift_seal_mat: StandardMaterial3D = null
var _spire_lift_status_light: OmniLight3D = null
var _varken_boss: EnemyBoss = null
var _varken_lockout_notified: bool = false
var _fx_time: float = 0.0
var _crackle_audio_cooldown: float = 0.0
var _mobile_multimesh_stats: Dictionary = {}
var _menu_showcase_mode: bool = false


func build_district() -> Vector3:
	PixelArtFactory.ensure_initialized()
	_menu_showcase_mode = false

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_fire_lights.clear()
	_flicker_lights.clear()
	_arc_lights.clear()
	_arc_mats.clear()
	_beacon_mats.clear()
	_amber_beacon_mats.clear()
	_buoy_mats.clear()
	_spinning_fans.clear()
	_radars.clear()
	_lighthouse_pivots.clear()
	_arc_filaments.clear()
	_electrical_faults.clear()
	_welder_bays.clear()
	_swinging_hooks.clear()
	_steam_valves.clear()
	_bobbing_ships.clear()
	_moving_vessels.clear()
	_bridge_traffic.clear()
	_drifting_clouds.clear()
	_buoys.clear()
	_seagulls.clear()
	_perched_seagulls.clear()
	_air_traffic.clear()
	_schedule_board_rows.clear()
	_cached_player = null
	_slum_gate = null
	_spire_lift_seal_mat = null
	_spire_lift_status_light = null
	_varken_boss = null
	_varken_lockout_notified = false
	_crackle_audio_cooldown = 0.0

	_init_harbor_pbr_materials()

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

	_build_concrete_quay_and_bounds()
	_build_berth_01_arrival_and_customs()
	_build_berth_02_03_container_canyon_and_market()
	_build_berth_04_heavy_lift_and_substations()
	_build_berth_05_pierhead_arena_and_spire_lift()
	_build_towering_crane_skyline_and_swing_anchors()
	_populate_bustling_pier_corridor_vignettes()
	_build_harbor_lights_and_power_grid()
	_build_harbor_sunrise_atmosphere()
	_build_ocean_and_ships_vista()
	_register_zone_spawn_markers()
	_cache_schedule_board_rows()
	_mobile_multimesh_stats.clear()
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	if mrp != null and bool(mrp.get("is_mobile_active")):
		_mobile_multimesh_stats = _optimize_d07_mobile_multimesh()

	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_signal("quests_changed") and not qm.is_connected("quests_changed", _on_quests_changed):
		qm.connect("quests_changed", _on_quests_changed)

	return Vector3(-3.0, 0.05, -0.3)


func build_main_menu_backdrop() -> void:
	## Builds the live District 07 Sunrise Container Harbor in pure cinematic showcase mode:
	## NO enemies, NO interactive gameplay prompts/NPC markers, NO QuestManager hooks or SFX leaks.
	PixelArtFactory.ensure_initialized()
	_menu_showcase_mode = true

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_fire_lights.clear()
	_flicker_lights.clear()
	_arc_lights.clear()
	_arc_mats.clear()
	_beacon_mats.clear()
	_amber_beacon_mats.clear()
	_buoy_mats.clear()
	_spinning_fans.clear()
	_radars.clear()
	_lighthouse_pivots.clear()
	_arc_filaments.clear()
	_electrical_faults.clear()
	_welder_bays.clear()
	_swinging_hooks.clear()
	_steam_valves.clear()
	_bobbing_ships.clear()
	_moving_vessels.clear()
	_bridge_traffic.clear()
	_drifting_clouds.clear()
	_buoys.clear()
	_seagulls.clear()
	_perched_seagulls.clear()
	_air_traffic.clear()
	_schedule_board_rows.clear()
	_cached_player = null
	_slum_gate = null
	_spire_lift_seal_mat = null
	_spire_lift_status_light = null
	_varken_boss = null
	_varken_lockout_notified = false
	_crackle_audio_cooldown = 0.0

	_init_harbor_pbr_materials()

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

	_build_concrete_quay_and_bounds()
	_build_berth_01_arrival_and_customs()
	_build_berth_02_03_container_canyon_and_market()
	_build_berth_04_heavy_lift_and_substations()
	_build_berth_05_pierhead_arena_and_spire_lift()
	_build_towering_crane_skyline_and_swing_anchors()
	_populate_bustling_pier_corridor_vignettes()
	_build_harbor_lights_and_power_grid()
	_build_harbor_sunrise_atmosphere()
	_build_ocean_and_ships_vista()
	_cache_schedule_board_rows()
	_mobile_multimesh_stats.clear()


func _init_harbor_pbr_materials() -> void:
	# 1. pier_concrete (Concrete034_1K-JPG) — clean sunlit warm-neutral weathered concrete (grey-sandstone) so yellow props pop!
	_mat_pier_road = District07Dressing.make_harbor_pier_concrete_mat(Color("#bfc6cc"), 0.36, true, 0.40)
	_mat_pier_apron = District07Dressing.make_harbor_pier_concrete_mat(Color("#b4bbc2"), 0.30, true, 0.40)
	_mat_quay_wall = District07Dressing.make_harbor_pier_concrete_mat(Color("#9ea5ac"), 0.22, false, 0.32)

	# 2. catwalk_grate (DiamondPlate001_1K-JPG) — gleaming industrial metallic diamond-plate catwalks!
	_mat_catwalk_grate = District07Dressing.make_harbor_catwalk_mat(Color("#aebbc8"), 0.92)

	# 3. crane_painted_yellow (PaintedMetal001_1K-JPG) — realistic weathered golden-ochre crane steel (#c99422)!
	_mat_crane_yellow = District07Dressing.make_harbor_crane_metal_mat(Color("#c99422"), 0.0, 1.1)
	_mat_crane_hazard = District07Dressing.make_harbor_crane_metal_mat(Color("#c48e1e"), 0.94, 0.55)
	_mat_dark_steel = District07Dressing.make_harbor_crane_metal_mat(Color("#3a4450"), 0.0, 1.1)

	# 4. ship_hull_metal (PaintedMetal004_1K-JPG + enriched sunlit d07_ship_hull.gdshader)
	_mat_ship_hull_red = District07Dressing.make_harbor_ship_hull_mat(Color("#942828"), 0.28, 0.38, 0.0, 0.12)
	_mat_ship_hull_navy = District07Dressing.make_harbor_ship_hull_mat(Color("#1a2430"), 0.28, 0.38, 0.0, 0.12)
	_mat_ship_hull_white = District07Dressing.make_harbor_ship_hull_mat(Color("#e2e8f0"), 0.16, 0.34, 2.0, 0.14)

	# 5 & 6. container_corrugated (CorrugatedSteel009 + 008C) — richer sunlit maritime color saturation!
	_container_mats.clear()
	_container_mats.append(District07Dressing.make_harbor_container_mat(Color("#c42b2e"), false, true, 0.18)) # Vivid Maritime Crimson
	_container_mats.append(District07Dressing.make_harbor_container_mat(Color("#1e8692"), false, true, 0.20)) # Crisp Maritime Teal
	_container_mats.append(District07Dressing.make_harbor_container_mat(Color("#1f5ba0"), false, true, 0.18)) # Rich Cargo Cobalt
	_container_mats.append(District07Dressing.make_harbor_container_mat(Color("#dc9c1e"), false, true, 0.22)) # Sunlit Maritime Ochre
	_container_mats.append(District07Dressing.make_harbor_container_mat(Color("#ce5426"), true,  true, 0.26)) # Warm Terracotta Oxide
	_container_mats.append(District07Dressing.make_harbor_container_mat(Color("#22785c"), false, true, 0.20)) # Deep Maritime Emerald
	_container_mats.append(District07Dressing.make_harbor_container_mat(Color("#32567a"), false, true, 0.20)) # Harbor Navy Slate

	# Deep Reflective Coastal Ocean shader material
	_mat_ocean = District07Dressing.make_harbor_ocean_mat()


func _get_harbor_mat_dict() -> Dictionary:
	return {
		"pier_concrete": _mat_quay_wall,
		"catwalk_grate": _mat_catwalk_grate,
		"crane_yellow": _mat_crane_yellow,
		"crane_hazard": _mat_crane_hazard,
		"ship_hull_red": _mat_ship_hull_red,
		"ship_hull_navy": _mat_ship_hull_navy,
		"ship_hull_white": _mat_ship_hull_white,
		"containers": _container_mats,
		"ocean": _mat_ocean,
	}


func _get_anim_handles_dict() -> Dictionary:
	return {
		"beacon_mats": _beacon_mats,
		"buoy_mats": _buoy_mats,
		"radars": _radars,
		"lighthouse_pivots": _lighthouse_pivots,
		"swinging_hooks": _swinging_hooks,
		"bobbing_ships": _bobbing_ships,
		"moving_vessels": _moving_vessels,
		"bridge_traffic": _bridge_traffic,
		"drifting_clouds": _drifting_clouds,
		"buoys": _buoys,
		"seagulls": _seagulls,
		"air_traffic": _air_traffic,
	}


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
	if _menu_showcase_mode:
		return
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

	var cam_x := _get_active_camera_x()
	var has_cam := not is_nan(cam_x)

	for i in range(_fire_lights.size()):
		var fl := _fire_lights[i]
		if is_instance_valid(fl) and fl.visible:
			if has_cam and absf(fl.global_position.x - cam_x) > ANIM_CULL_DIST_X:
				continue
			var flick := 0.86 + 0.18 * sin(_fx_time * (10.2 + float(i) * 1.7)) + 0.10 * sin(_fx_time * 18.5 + float(i))
			fl.light_energy = 1.65 * flick

	for i in range(_flicker_lights.size()):
		var sl := _flicker_lights[i]
		if is_instance_valid(sl) and sl.visible:
			if has_cam and absf(sl.global_position.x - cam_x) > ANIM_CULL_DIST_X:
				continue
			var w := sin(_fx_time * (6.0 + float(i) * 2.4)) + 0.55 * sin(_fx_time * 17.8 + float(i) * 1.7)
			sl.light_energy = 1.75 if w > -0.72 else 0.55

	for i in range(_arc_lights.size()):
		var al := _arc_lights[i]
		if is_instance_valid(al) and al.visible:
			if has_cam and absf(al.global_position.x - cam_x) > ANIM_CULL_DIST_X:
				continue
			var pulse := 0.72 + 0.28 * sin(_fx_time * (9.5 + float(i) * 3.1)) + 0.22 * maxf(0.0, sin(_fx_time * 28.0 + float(i) * 2.1))
			al.light_energy = 1.85 * pulse

	for i in range(_arc_mats.size()):
		var am := _arc_mats[i]
		if am != null:
			am.emission_energy_multiplier = 0.90 + 0.36 * maxf(0.0, sin(_fx_time * 12.0 + float(i) * 1.7))

	for i in range(_beacon_mats.size()):
		var bm := _beacon_mats[i]
		if bm != null:
			var p := 0.18 + 0.82 * pow(maxf(0.0, sin(_fx_time * 2.8 + float(i) * 1.4)), 2.0)
			bm.emission_energy_multiplier = 0.65 + 2.85 * p

	for i in range(_amber_beacon_mats.size()):
		var abm := _amber_beacon_mats[i]
		if abm != null:
			var blink := 1.0 if sin(_fx_time * (4.6 + float(i % 3) * 0.6) + float(i) * 1.5) > -0.1 else 0.20
			abm.emission_energy_multiplier = 1.85 * blink

	for i in range(_buoy_mats.size()):
		var bmat := _buoy_mats[i]
		if bmat != null:
			var bp := 1.0 if sin(_fx_time * 2.4 + float(i) * 1.9) > 0.15 else 0.22
			bmat.emission_energy_multiplier = 2.6 * bp

	for i in range(_spinning_fans.size()):
		var fan := _spinning_fans[i]
		if is_instance_valid(fan):
			if has_cam and absf(fan.global_position.x - cam_x) > ANIM_CULL_DIST_X:
				continue
			fan.rotation.z -= delta * (4.4 + float(i % 3) * 1.35)

	for rad in _radars:
		if is_instance_valid(rad):
			if has_cam and absf(rad.global_position.x - cam_x) > ANIM_CULL_DIST_X:
				continue
			rad.rotation.y += delta * 1.55

	for lp in _lighthouse_pivots:
		if is_instance_valid(lp):
			lp.rotation.y += delta * 0.45

	# Living digital harbor arrival boards: cached once on build (zero per-frame group scans)
	for bri in range(_schedule_board_rows.size()):
		var br_entry: Dictionary = _schedule_board_rows[bri]
		if has_cam and absf(float(br_entry["world_x"]) - cam_x) > ANIM_CULL_DIST_X:
			continue
		var bmat := br_entry["mat"] as StandardMaterial3D
		if bmat != null:
			var scan := 0.86 + 0.26 * maxf(0.0, sin(_fx_time * 1.85 + float(bri) * 1.15))
			bmat.emission_energy_multiplier = scan

	for i in range(_arc_filaments.size()):
		var fil := _arc_filaments[i]
		if is_instance_valid(fil):
			if has_cam and absf(fil.global_position.x - cam_x) > ANIM_CULL_DIST_X:
				continue
			var trigger := sin(_fx_time * (19.0 + float(i) * 4.3)) + sin(_fx_time * 37.0 + float(i) * 2.1)
			fil.visible = trigger > 0.76

	var player_pos := _get_player_pos()
	var is_headless := (DisplayServer.get_name() == "headless")
	for fi in range(_electrical_faults.size()):
		var fault: Dictionary = _electrical_faults[fi]
		var fpos: Vector3 = fault["world_pos"]
		if has_cam and absf(fpos.x - cam_x) > ANIM_CULL_DIST_X:
			continue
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
		if is_instance_valid(sp) and not is_headless and sp.visible:
			sp.emitting = bursting
		var lt := fault["light"] as OmniLight3D
		if is_instance_valid(lt) and lt.visible:
			lt.light_energy = (3.2 + 1.2 * absf(jitter)) if bursting else 0.10
		var was_b := bool(fault.get("was_bursting", false))
		if not _menu_showcase_mode and bursting and not was_b and _crackle_audio_cooldown <= 0.0 and player_pos != Vector3.INF:
			if absf(player_pos.x - fpos.x) <= 13.5:
				var am := get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("play_sfx"):
					am.call("play_sfx", "hack_pulse", -17.5, 0.14)
				_crackle_audio_cooldown = 3.1
		fault["was_bursting"] = bursting

	for wi in range(_welder_bays.size()):
		var bay: Dictionary = _welder_bays[wi]
		var tip := bay["tip"] as MeshInstance3D
		if has_cam and is_instance_valid(tip) and absf(tip.global_position.x - cam_x) > ANIM_CULL_DIST_X:
			continue
		var ph: float = float(bay["phase"])
		var cyc := fposmod(_fx_time * 1.15 + ph, 2.4)
		var welding := (cyc < 0.85) or (cyc > 1.10 and cyc < 1.55)
		var strobe := 0.5 + 0.5 * sin(_fx_time * 52.0 + ph * 5.0)
		if is_instance_valid(tip):
			tip.visible = welding and strobe > 0.25
		var wsp := bay["sparks"] as GPUParticles3D
		if is_instance_valid(wsp) and not is_headless and wsp.visible:
			wsp.emitting = welding
		var wlt := bay["light"] as OmniLight3D
		if is_instance_valid(wlt) and wlt.visible:
			wlt.light_energy = (1.4 + 2.4 * strobe) if welding else 0.12

	for h_item in _swinging_hooks:
		var piv := h_item["pivot"] as Node3D
		if is_instance_valid(piv):
			var hx: float = float(h_item["world_x"]) if h_item.has("world_x") else piv.global_position.x
			if not h_item.has("world_x"):
				h_item["world_x"] = hx
			if has_cam and absf(hx - cam_x) > ANIM_CULL_DIST_X:
				continue
			piv.rotation_degrees.z = sin(_fx_time * float(h_item["speed"]) + float(h_item["phase"])) * float(h_item["amp_deg"])

	for sv in _steam_valves:
		var em := sv["emitter"] as GPUParticles3D
		if is_instance_valid(em) and not is_headless and em.visible:
			if has_cam and absf(em.global_position.x - cam_x) > ANIM_CULL_DIST_X:
				continue
			em.emitting = fposmod(_fx_time + float(sv["phase"]), 5.0) < 2.2

	for bs in _bobbing_ships:
		var n := bs["node"] as Node3D
		if is_instance_valid(n):
			var bx: float = float(bs["world_x"]) if bs.has("world_x") else n.global_position.x
			if not bs.has("world_x"):
				bs["world_x"] = bx
			if has_cam and absf(bx - cam_x) > ANIM_CULL_DIST_X:
				continue
			var ph := float(bs["phase"])
			var sp := float(bs["speed"])
			n.position.y = float(bs["base_y"]) + sin(_fx_time * sp + ph) * float(bs["amp_y"])
			n.rotation_degrees.x = sin(_fx_time * sp * 0.78 + ph * 1.3) * float(bs["roll_deg"])

	for mv in _moving_vessels:
		var vn := mv["node"] as Node3D
		if not is_instance_valid(vn):
			continue
		var spd := float(mv["speed"])
		vn.position.x += spd * delta
		if spd > 0.0 and vn.position.x > float(mv["max_x"]):
			vn.position.x = float(mv["min_x"])
		elif spd < 0.0 and vn.position.x < float(mv["min_x"]):
			vn.position.x = float(mv["max_x"])
		var bsp := float(mv["bob_speed"])
		var bph := float(mv["phase"])
		vn.position.y = float(mv["base_y"]) + sin(_fx_time * bsp + bph) * float(mv["amp_y"])
		vn.rotation_degrees.x = sin(_fx_time * bsp * 0.8 + bph) * float(mv["roll_deg"])

	for bt in _bridge_traffic:
		var tn := bt["node"] as Node3D
		if not is_instance_valid(tn):
			continue
		var sim_x: float
		if bt.has("sim_x"):
			sim_x = float(bt["sim_x"])
		else:
			sim_x = tn.position.x
			var parent_n := tn.get_parent() as Node3D
			if parent_n != null:
				bt["p_ox"] = parent_n.global_position.x + parent_n.global_basis.z.x * tn.position.z
				bt["p_xx"] = parent_n.global_basis.x.x
			else:
				bt["p_ox"] = 0.0
				bt["p_xx"] = 1.0
		var tspd := float(bt["speed"])
		sim_x += tspd * delta
		if tspd > 0.0 and sim_x > float(bt["max_x"]):
			sim_x = float(bt["min_x"])
		elif tspd < 0.0 and sim_x < float(bt["min_x"]):
			sim_x = float(bt["max_x"])
		bt["sim_x"] = sim_x
		var wx := float(bt["p_ox"]) + sim_x * float(bt["p_xx"])
		var is_near := (not has_cam) or absf(wx - cam_x) <= ANIM_CULL_DIST_X
		if is_near or bool(bt.get("was_near", true)):
			bt["was_near"] = is_near
			tn.position.x = sim_x
			if bt.has("camber_peak_y"):
				var c_half := float(bt["camber_half_span"])
				var ct := clampf(absf(sim_x) / maxf(c_half, 1.0), 0.0, 1.0)
				tn.position.y = lerpf(float(bt["camber_peak_y"]), float(bt["camber_end_y"]), ct * ct)

	for dc in _drifting_clouds:
		var cn := dc["node"] as Node3D
		if not is_instance_valid(cn):
			continue
		cn.position.x += float(dc["speed"]) * delta
		if cn.position.x > float(dc["max_x"]):
			cn.position.x = float(dc["min_x"])

	for b_item in _buoys:
		var bn := b_item["node"] as Node3D
		if is_instance_valid(bn):
			var bph := float(b_item["phase"])
			var bsp := float(b_item["speed"])
			bn.position.y = float(b_item["base_y"]) + sin(_fx_time * bsp + bph) * 0.18
			bn.rotation_degrees.z = sin(_fx_time * bsp * 0.9 + bph) * 5.8

	for sg in _seagulls:
		var gn := sg["node"] as Node3D
		if not is_instance_valid(gn):
			continue
		var mode := str(sg.get("mode", "circle"))
		if mode == "glide_v":
			var cur_x: float = float(sg["sim_x"]) if sg.has("sim_x") else gn.position.x
			var spx := float(sg["speed_x"])
			cur_x += spx * delta
			if cur_x > float(sg["max_x"]):
				cur_x = float(sg["min_x"])
			sg["sim_x"] = cur_x
			var is_near := (not has_cam) or absf(cur_x - cam_x) <= ANIM_CULL_DIST_X
			if not is_near:
				if bool(sg.get("was_near", false)):
					sg["was_near"] = false
					gn.position.x = cur_x
				continue
			sg["was_near"] = true
			var fl_freq := float(sg.get("flap_freq", 6.2))
			var fl_ph := float(sg.get("flap_phase", 0.0))
			var soar_env := smoothstep(-0.15, 0.35, sin(_fx_time * 0.72 + fl_ph))
			var flap_ang := sin(_fx_time * fl_freq + fl_ph) * 32.0 * (0.28 + 0.72 * soar_env) + 6.0 * (1.0 - soar_env)
			var wl := sg.get("wing_l") as Node3D
			var wr := sg.get("wing_r") as Node3D
			if is_instance_valid(wl):
				wl.rotation_degrees.x = flap_ang
			if is_instance_valid(wr):
				wr.rotation_degrees.x = -flap_ang
			var ph := float(sg["phase"])
			var ny := float(sg["base_y"]) + sin(_fx_time * 0.9 + ph) * 0.85
			var nz := float(sg["base_z"]) + cos(_fx_time * 0.55 + ph) * 0.90
			gn.position = Vector3(cur_x, ny, nz)
			gn.rotation_degrees = Vector3(sin(_fx_time * 0.9 + ph) * 5.0, 0.0, 0.0)
		else:
			var c: Vector3 = sg["center"]
			var rx := float(sg["rx"])
			if has_cam and absf(c.x - cam_x) > (ANIM_CULL_DIST_X + rx):
				continue
			var fl_freq := float(sg.get("flap_freq", 6.2))
			var fl_ph := float(sg.get("flap_phase", 0.0))
			# Natural flap-and-soar rhythm: bursts of rhythmic wing beats alternating with graceful gliding!
			var soar_env := smoothstep(-0.15, 0.35, sin(_fx_time * 0.72 + fl_ph))
			var flap_ang := sin(_fx_time * fl_freq + fl_ph) * 32.0 * (0.28 + 0.72 * soar_env) + 6.0 * (1.0 - soar_env)
			var wl := sg.get("wing_l") as Node3D
			var wr := sg.get("wing_r") as Node3D
			if is_instance_valid(wl):
				wl.rotation_degrees.x = flap_ang
			if is_instance_valid(wr):
				wr.rotation_degrees.x = -flap_ang
			var ang := _fx_time * float(sg["speed"]) + float(sg["phase"])
			var rz := float(sg["rz"])
			var nx := c.x + cos(ang) * rx
			var nz := c.z + sin(ang) * rz
			var ny := c.y + sin(ang * 2.0) * 0.95
			var vx := -sin(ang) * rx
			var vz := cos(ang) * rz
			gn.position = Vector3(nx, ny, nz)
			gn.rotation.y = atan2(-vz, vx)
			gn.rotation_degrees.x = clampf(cos(ang) * 18.0, -22.0, 22.0)

	for pg in _perched_seagulls:
		var bp := pg["body"] as Node3D
		if not is_instance_valid(bp):
			continue
		var px: float = float(pg["world_x"]) if pg.has("world_x") else bp.global_position.x
		if not pg.has("world_x"):
			pg["world_x"] = px
		if has_cam and absf(px - cam_x) > ANIM_CULL_DIST_X:
			continue
		var hp := pg["head"] as Node3D
		var ph := float(pg["phase"])
		bp.position.y = sin(_fx_time * 2.4 + ph) * 0.015
		if is_instance_valid(hp):
			hp.rotation_degrees.y = sin(_fx_time * 1.15 + ph * 1.7) * 34.0
			hp.rotation_degrees.x = sin(_fx_time * 2.3 + ph) * 6.0

	for at in _air_traffic:
		var an := at["node"] as Node3D
		if not is_instance_valid(an):
			continue
		var aspd := float(at["speed_x"])
		an.position.x += aspd * delta
		if aspd > 0.0 and an.position.x > float(at["max_x"]):
			an.position.x = float(at["min_x"])
		elif aspd < 0.0 and an.position.x < float(at["min_x"]):
			an.position.x = float(at["max_x"])
		an.position.y = float(at["base_y"]) + sin(_fx_time * 0.55 + float(at["phase"])) * float(at["bob_amp"])
		for r in (at["rotors"] as Array):
			if is_instance_valid(r):
				(r as Node3D).rotation.y += delta * 22.0
		for sr in (at["side_rotors"] as Array):
			if is_instance_valid(sr):
				(sr as Node3D).rotation.x += delta * 24.0

	if not _varken_lockout_notified and not GameState.varken_defeated and _varken_boss == null and player_pos != Vector3.INF and player_pos.x >= 320.0:
		var qm := get_node_or_null("/root/QuestManager")
		if qm != null and qm.has_method("are_d07_siphons_offline") and not bool(qm.call("are_d07_siphons_offline")):
			_varken_lockout_notified = true
			GameState.push_notification("HARBOR LOCKOUT ACTIVE — Sabotage both Crane Power Substations (X=+192 & X=+288) to draw out Varken!")


func _cache_schedule_board_rows() -> void:
	_schedule_board_rows.clear()
	var tree := get_tree()
	if tree == null:
		return
	for node in tree.get_nodes_in_group("d07_schedule_board_rows"):
		var brm := node as MeshInstance3D
		if is_instance_valid(brm) and brm.material_override is StandardMaterial3D:
			_schedule_board_rows.append({
				"node": brm,
				"mat": brm.material_override as StandardMaterial3D,
				"world_x": brm.global_position.x,
			})


func _get_active_camera_x() -> float:
	var vp := get_viewport()
	if vp != null:
		var cam := vp.get_camera_3d()
		if cam != null and is_instance_valid(cam):
			return cam.global_position.x
	var p := _get_player_pos()
	if p != Vector3.INF:
		return p.x
	return NAN


func _get_player_pos() -> Vector3:
	if _cached_player == null or not is_instance_valid(_cached_player) or not _cached_player.is_inside_tree():
		var tree := get_tree()
		if tree != null:
			_cached_player = tree.get_first_node_in_group("player") as Node3D
	if _cached_player != null and is_instance_valid(_cached_player):
		return _cached_player.global_position
	return Vector3.INF


# ==============================================================================
# LAYER 0: WET MORNING-DEW CONCRETE QUAY, RECESSED CRANE RAILS & 2.5D BOUNDS
# ==============================================================================

func _build_concrete_quay_and_bounds() -> void:
	# Broad Sunlit Concrete Container Quay Deck (Z = -2.05 .. +3.35, Y = 0.0) with bold front yellow-black hazard coping!
	_create_solid_block("D07CrackedConcreteRoad", Vector3(414.0, 0.8, 5.40), Vector3(187.0, -0.4, 0.65), _mat_pier_road)
	# Rear Quay Apron (top surface Y = SIDEWALK_Y = 0.14, Z = -1.95 .. -5.90) right to the harbor basin water!
	_create_visual_box("D07RearSidewalk", Vector3(416.0, 0.20, 4.05), Vector3(187.0, 0.04, -3.95), _mat_pier_apron)
	_create_visual_box("D07CurbLip", Vector3(416.0, 0.15, 0.24), Vector3(187.0, 0.075, -1.96), _mat_quay_wall)

	# Heavy Concrete Rear Quay Sea Wall dropping into harbor basin waves & shoreline surf (Z = -5.75)
	_create_visual_box("D07QuaySeaWall", Vector3(424.0, 4.2, 0.85), Vector3(187.0, -1.95, -5.75), _mat_quay_wall)
	_create_visual_box("D07QuayCopingBeam", Vector3(424.0, 0.26, 0.44), Vector3(187.0, 0.18, -5.92), _mat_crane_hazard)

	# VISIBLE DROP-OFF CONCRETE FRONT QUAY WALL (Z = +2.8..+3.52, Y = 0.0 down to -3.8) — iconic foreground craft!
	# Cantilevered concrete coping ledge casts a crisp undercut shadow onto the weathered vertical quay wall below!
	var front_coping := _create_visual_box("D07FrontQuayCoping", Vector3(424.0, 0.24, 0.42), Vector3(187.0, -0.12, 3.31), _mat_quay_wall, _backdrop_root)
	front_coping.add_to_group("d07_front_quay_wall")
	var front_wall := _create_visual_box("D07FrontQuayWall", Vector3(424.0, 3.65, 0.68), Vector3(187.0, -2.04, 3.06), _mat_quay_wall, _backdrop_root)
	front_wall.add_to_group("d07_front_quay_wall")
	_create_visual_box("D07FrontQuayShadowLip", Vector3(424.0, 0.12, 0.20), Vector3(187.0, -0.28, 3.40), District07Dressing.make_matte_mat(Color("#3a3c3a"), 0.92, 0.04), _backdrop_root)

	# Embedded Recessed Steel Gantry Crane Rails (Z = -2.35 & -5.55) + Drainage Grates (Z = +1.72)
	District07Dressing.spawn_recessed_crane_rails_and_drains(_world_root, -12.0, 380.0)

	# Continuous Port-Edge Authenticity every 11m: Cast-Iron T-Head/Horn Mooring Bollards,
	# Draped Hemp Hawsers, Steel Dock Cleats & Rubber Quay Fenders along the ocean sea wall!
	var cleat_iron := District07Dressing.make_matte_mat(Color("#222a32"), 0.56, 0.72)
	for bx in range(-10, 384, 11):
		var fx := float(bx)
		District07Dressing.spawn_mooring_bollard(_world_root, "QuayBollard_%d" % bx, Vector3(fx, SIDEWALK_Y, -5.36), (bx % 22 == 0))
		District07Dressing.spawn_quay_rubber_fender(_world_root, "QuayFender_%d" % bx, Vector3(fx + 4.5, 0.05, -6.14))
		# Heavy bolted steel dock cleat midway between bollards
		_create_visual_box("QuayCleatBase_%d" % bx, Vector3(0.42, 0.08, 0.18), Vector3(fx + 5.5, SIDEWALK_Y + 0.04, -5.56), cleat_iron)
		_create_cylinder("QuayCleatHorn_%d" % bx, 0.048, 0.56, Vector3(fx + 5.5, SIDEWALK_Y + 0.14, -5.56), Vector3(0.0, 0.0, 90.0), cleat_iron)

	# Expanded 3D depth corridor walls (invisible Z-planes on layer 32 so SpringArm3D ignores them!)
	var bounds := StaticBody3D.new()
	bounds.name = "D07DepthBounds"
	bounds.collision_layer = 32
	bounds.collision_mask = 0
	_world_root.add_child(bounds)
	_add_collider_box(bounds, Vector3(416.0, 44.0, 0.4), Vector3(187.0, 20.0, -2.12))
	_add_collider_box(bounds, Vector3(416.0, 44.0, 0.4), Vector3(187.0, 20.0, 3.25))

	var x_bounds := StaticBody3D.new()
	x_bounds.name = "D07EndBounds"
	x_bounds.collision_layer = 1
	x_bounds.collision_mask = 0
	_world_root.add_child(x_bounds)
	_add_collider_box(x_bounds, Vector3(1.0, 44.0, 10.0), Vector3(WORLD_MIN_X - 0.5, 20.0, 0.5))
	_add_collider_box(x_bounds, Vector3(1.0, 44.0, 10.0), Vector3(WORLD_MAX_X + 0.5, 20.0, 0.5))

	# West harbor concrete customs bulkhead (strictly Z <= +1.2)
	_create_visual_box("D07WestEndBulkhead", Vector3(1.4, 6.2, 5.4), Vector3(WORLD_MIN_X - 0.7, 3.1, -1.8), _mat_quay_wall)


# ==============================================================================
# HELPER: 6-7 STORY RUNNABLE CRANE SKY-BOOM WITH CAGED LADDERS & MID-REST DECKS
# ==============================================================================

func _build_high_crane_sky_boom(
	prefix: String,
	x_min: float,
	x_max: float,
	deck_y: float,
	_z_center_legacy: float,
	ladder_xs: Array,
	ladder_title: String,
	_hoist_x_legacy: float = INF
) -> void:
	## Builds a 1:1 walkable DiamondPlate001 sky-boom deck at 6-7 story height (Y = +16.6m..+19.2m)
	## with ZERO floor-piercing ladders and ZERO weird floating cyan hoist boxes!
	## - Main catwalk deck occupies Z = -1.36 .. +0.20 (centered Z = -0.58, depth = 1.56m)
	## - Exterior ladders mount strictly OUTSIDE the catwalk back edge: climb_z = -1.48,
	##   visual_z_offset = -0.26 -> steel ladder rails sit at Z = -1.74 (Z = -1.775..-1.705),
	##   cleanly behind every floor slab (top_landing ends at Z = -1.62 -> 8.5cm open clearance,
	##   main deck ends at Z = -1.36 -> 34.5cm open clearance!), braced straight back to crane leg Z = -2.35!
	## - Explicit open safety-gate cutout (1.30m wide) in the rear railing at every top landing
	## - Side-mounted maintenance rest balconies strictly OFFSET in X beside the ladder (NEVER across it!)
	var deck_z := -0.58
	var deck_depth := 1.56
	var deck_back_z := deck_z - deck_depth * 0.5 # -1.36
	var top_land_depth := 1.82
	var top_land_z := -0.71 # spans Z = -1.62 .. +0.20 (8.5cm clear in front of ladder rails at Z = -1.74!)
	var climb_z := -1.48
	var rail_vis_off := -0.26 # ladder rails world Z = -1.74!
	var mid_boom_x := (x_min + x_max) * 0.5

	var sorted_lads: Array[float] = []
	for lx_v in ladder_xs:
		sorted_lads.append(float(lx_v))
	sorted_lads.sort()

	var cur_x := x_min
	var seg_idx := 0
	for lx in sorted_lads:
		var gap_l := maxf(x_min, lx - 0.90)
		var gap_r := minf(x_max, lx + 0.90)
		if gap_l - cur_x > 0.25:
			var w := gap_l - cur_x
			var seg_body := _create_solid_block("%s_Deck_%d" % [prefix, seg_idx], Vector3(w, 0.24, deck_depth), Vector3(cur_x + w * 0.5, deck_y - 0.12, deck_z), _mat_catwalk_grate)
			seg_body.add_to_group("d07_crane_deck_slabs")
			seg_idx += 1

		var top_landing := _create_pass_through_slab("%s_TopLanding_%d" % [prefix, int(lx)], Vector3(gap_r - gap_l, 0.24, top_land_depth), Vector3((gap_l + gap_r) * 0.5, deck_y - 0.12, top_land_z), _mat_catwalk_grate)
		top_landing.add_to_group("d07_crane_deck_slabs")

		# Side-mounted intermediate inspection balconies at ~1/3 & ~2/3 tower height, strictly OFFSET in X
		# beside the ladder (NEVER crossing the ladder column X = lx +/- 0.45!) so Vex NEVER clips through floors!
		var rest_dir := 1.0 if lx < mid_boom_x else -1.0
		var rest_cx := lx + rest_dir * 1.48 # inner edge at lx +/- 0.63 (28cm clear of ladder rails!)
		var rest_y1 := roundf(deck_y * 0.34 * 2.0) * 0.5
		var rest_y2 := roundf(deck_y * 0.68 * 2.0) * 0.5
		for ry in [rest_y1, rest_y2]:
			var balc := _create_solid_block("%s_SideRest_%d_%d" % [prefix, int(lx), int(ry)], Vector3(1.70, 0.18, 1.06), Vector3(rest_cx, ry - 0.09, -0.85), _mat_catwalk_grate)
			balc.add_to_group("d07_crane_deck_slabs")
			var r_rail := _create_visual_box("%s_RestRail_%d_%d" % [prefix, int(lx), int(ry)], Vector3(1.70, 0.055, 0.055), Vector3(rest_cx, ry + 0.96, -1.35), _mat_crane_yellow)
			r_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var r_br := _create_visual_box("%s_RestBracket_%d_%d" % [prefix, int(lx), int(ry)], Vector3(0.24, 0.20, 1.45), Vector3(rest_cx, ry - 0.20, -1.62), _mat_crane_yellow)
			r_br.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Continuous exterior back-edge vertical ladder (Y = 0.0 -> deck_y) strictly OUTSIDE all deck slabs!
		var lad := _spawn_ladder(lx, 0.0, deck_y, climb_z, {
			"style": Ladder3D.LadderStyle.WALL_LADDER,
			"title": ladder_title,
			"visual_z_offset": rail_vis_off,
			"bracket_depth": 0.62,
			"accent_color": Color("#ffba3c"),
			"pass_through_body": top_landing
		})
		lad.add_to_group("d07_crane_ladders")
		lad.set_meta("rail_world_z", climb_z + rail_vis_off)
		lad.set_meta("deck_y", deck_y)

		# Industrial safety-cage hoops mounted cleanly BEHIND exterior ladder rails (Z = -2.18 .. -1.74)
		var cage_mat := District07Dressing.make_matte_mat(Color("#d99c22"), 0.52, 0.45)
		var rail_z := climb_z + rail_vis_off
		var hy := 2.4
		var hi := 0
		while hy < deck_y - 0.35:
			var hoop_back := _create_visual_box("%s_CageB_%d_%d" % [prefix, int(lx), hi], Vector3(0.84, 0.042, 0.042), Vector3(lx, hy, rail_z - 0.44), cage_mat)
			hoop_back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for sx: float in [-0.41, 0.41]:
				var hoop_s := _create_visual_box("%s_CageS_%d_%d_%d" % [prefix, int(lx), hi, int(sx * 100)], Vector3(0.042, 0.042, 0.44), Vector3(lx + sx, hy, rail_z - 0.22), cage_mat)
				hoop_s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hy += 1.40
			hi += 1

		# Top-of-ladder safety-gate step-off posts & curved grab-rail loops flanking the open cutout!
		for gx_off: float in [-0.65, 0.65]:
			var gp := _create_visual_box("%s_GatePost_%d_%d" % [prefix, int(lx), int(gx_off * 100)], Vector3(0.08, 1.12, 0.08), Vector3(lx + gx_off, deck_y + 0.56, deck_back_z + 0.03), _mat_crane_yellow)
			gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var grab := _create_visual_box("%s_GrabLoop_%d_%d" % [prefix, int(lx), int(gx_off * 100)], Vector3(0.055, 0.055, 0.42), Vector3(lx + gx_off * 0.46, deck_y + 1.06, rail_z + 0.20), _mat_crane_yellow)
			grab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		cur_x = gap_r

	if x_max - cur_x > 0.25:
		var w_end := x_max - cur_x
		var end_body := _create_solid_block("%s_Deck_%d" % [prefix, seg_idx], Vector3(w_end, 0.24, deck_depth), Vector3(cur_x + w_end * 0.5, deck_y - 0.12, deck_z), _mat_catwalk_grate)
		end_body.add_to_group("d07_crane_deck_slabs")

	# Low open-bar industrial safety railing along the rear edge WITH EXPLICIT OPEN GATE CUTOUTS at every ladder!
	var rail_z_edge := deck_back_z + 0.03
	var r_cur := x_min
	var r_seg := 0
	for lx in sorted_lads:
		var cut_l := maxf(x_min, lx - 0.65)
		var cut_r := minf(x_max, lx + 0.65)
		if cut_l - r_cur > 0.20:
			_add_boom_railing_span("%s_R%d" % [prefix, r_seg], r_cur, cut_l, deck_y, rail_z_edge)
			r_seg += 1
		r_cur = cut_r
	if x_max - r_cur > 0.20:
		_add_boom_railing_span("%s_R%d" % [prefix, r_seg], r_cur, x_max, deck_y, rail_z_edge)


func _add_boom_railing_span(tag: String, x0: float, x1: float, deck_y: float, rail_z: float) -> void:
	var span := x1 - x0
	var mid_x := (x0 + x1) * 0.5
	var top_rail := _create_visual_box("%s_RailTop" % tag, Vector3(span, 0.068, 0.068), Vector3(mid_x, deck_y + 0.98, rail_z), _mat_crane_yellow)
	top_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mid_rail := _create_visual_box("%s_RailMid" % tag, Vector3(span, 0.052, 0.052), Vector3(mid_x, deck_y + 0.52, rail_z), _mat_crane_yellow)
	mid_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var kick_plate := _create_visual_box("%s_KickPlate" % tag, Vector3(span, 0.15, 0.05), Vector3(mid_x, deck_y + 0.08, rail_z), _mat_crane_hazard)
	kick_plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var post_count := maxi(2, int(floor(span / 4.2)) + 1)
	for pi in range(post_count):
		var px := lerpf(x0 + 0.14, x1 - 0.14, float(pi) / float(maxi(1, post_count - 1)))
		var post := _create_visual_box("%s_Post_%d" % [tag, pi], Vector3(0.072, 1.02, 0.072), Vector3(px, deck_y + 0.51, rail_z), _mat_crane_yellow)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ==============================================================================
# BERTH 01: PORT ARRIVAL, CUSTOMS GATE, FLATBED SEMI-TRUCK & ROURKE (X = -15..65)
# ==============================================================================

func _build_berth_01_arrival_and_customs() -> void:
	# Clean Sunlit Maritime Steel & Glass Harbor Customs Office (compact X = -13..+5 so harbor bay opens immediately!)
	var customs_wall_mat := District07Dressing.make_harbor_container_mat(Color("#b6c8d8"), false, false, 0.05)
	_create_visual_box("CustomsFoundation", Vector3(18.4, 0.52, 1.30), Vector3(-4.0, 0.26, -4.25), _mat_quay_wall)
	_create_visual_box("CustomsBackWall", Vector3(18.0, 4.10, 1.00), Vector3(-4.0, 2.58, -4.25), customs_wall_mat)
	for pil_x in [-12.8, -6.6, -0.4, 4.8]:
		_create_visual_box("CustomsPilaster_%d" % int(pil_x * 10), Vector3(0.26, 4.55, 1.12), Vector3(pil_x, 2.28, -4.22), _mat_dark_steel)
	District07Dressing.spawn_recessed_shutter_bay(_world_root, "CustomsCargoDoor", Vector3(-9.6, 0.52, -3.74), 2.8, 2.75)
	for mwx in [-3.4, 2.2]:
		District07Dressing.spawn_recessed_window(
			_world_root,
			"CustomsPortWin_%d" % int(mwx),
			Vector3(mwx, 2.72, -3.74),
			2.6,
			1.24,
			"lit_cyan",
			Color("#82d8f0"),
			mwx * 1.3 + 2.1
		)
	District07Dressing.spawn_wall_ac_unit(_world_root, "CustomsAC_E", Vector3(4.2, 1.68, -3.74), _spinning_fans)
	District07Dressing.spawn_wall_junction_box(_world_root, "CustomsJBox_W", Vector3(-11.8, 1.80, -3.74), Color("#ffae52"))
	District07Dressing.spawn_drainpipe(_world_root, "CustomsDrain_W", -12.6, SIDEWALK_Y, 4.4, -3.74)
	District07Dressing.spawn_drainpipe(_world_root, "CustomsDrain_E", 4.7, SIDEWALK_Y, 4.4, -3.74)
	District07Dressing.spawn_caged_bulkhead_lamp(_world_root, "CustomsLamp_W", Vector3(-6.4, 3.55, -3.68), Color("#ffba62"), true)
	District07Dressing.spawn_caged_bulkhead_lamp(_world_root, "CustomsLamp_E", Vector3(-0.4, 3.55, -3.68), Color("#ffba62"), false)

	# Sunlit Maritime Customs Canopy (compact X = -13..+5, strictly Z <= +0.45, ZERO camera occlusion!)
	_create_visual_box("CustomsCanopyDeck", Vector3(20.0, 0.26, 4.4), Vector3(-4.0, 4.65, -1.95), District07Dressing.make_matte_mat(Color("#768da2"), 0.48, 0.46))
	_create_visual_box("CustomsCanopyFascia", Vector3(20.2, 0.36, 0.22), Vector3(-4.0, 4.52, 0.25), _mat_crane_hazard)
	for px in [-11.5, -5.8, -0.2, 4.4]:
		_create_visual_box("CustomsCol_%d" % int(px), Vector3(0.34, 4.6, 0.34), Vector3(px, 2.3, -3.35), _mat_dark_steel)
		_create_visual_box("CustomsColFoot_%d" % int(px), Vector3(0.64, 0.36, 0.64), Vector3(px, 0.18, -3.35), _mat_quay_wall)

	# Dawn Work Lights under customs canopy
	for li in range(3):
		var lx := -8.5 + float(li) * 6.5
		var lcol := Color("#ffc072") if li > 0 else Color("#6be8e0")
		var tube := _create_visual_box("CustomsTube_%d" % li, Vector3(1.9, 0.07, 0.15), Vector3(lx, 4.62, -0.85), _make_emissive_mat(lcol.lightened(0.15), lcol, 1.35))
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pl := OmniLight3D.new()
		pl.light_color = lcol
		pl.light_energy = 1.45
		pl.omni_range = 10.5
		pl.light_volumetric_fog_energy = 0.08
		pl.position = Vector3(lx, 4.30, -0.35)
		_world_root.add_child(pl)

	# Crisp Harbor Customs & Berth 01 Signage
	_spawn_weathered_sign("Sign_D07Harbor", "PORT SECTOR 07 // BERTH 01", Vector3(1.5, 4.02, -3.10), Vector2(6.6, 1.05), Color("#ffb84c"), Color("#0d1520"))
	_spawn_weathered_sign("Sign_MetroReturn", "METRO // SEC 04", Vector3(-6.2, 2.98, -3.10), Vector2(4.4, 0.82), Color("#58e8e0"), Color("#0d1720"))
	_spawn_weathered_sign("Sign_ForemanOffice", "HARBOR DISPATCH // ROURKE", Vector3(24.0, 4.05, -2.95), Vector2(5.8, 0.88), Color("#ffba4c"), Color("#101720"))

	# Customs Barrier Arm, Turnstiles, Cargo Manifest Board, Benches & Port Vending Machine
	District07Dressing.spawn_ticket_turnstiles(_world_root, Vector3(-8.4, SIDEWALK_Y, -2.85), 3)
	District07Dressing.spawn_departure_kiosk(_world_root, Vector3(5.2, SIDEWALK_Y, -3.05))
	District07Dressing.spawn_street_bench(_world_root, "PierBench_W", Vector3(-1.4, SIDEWALK_Y, -2.90))
	District07Dressing.spawn_vending_machine(_world_root, "PierVending_W", Vector3(-11.2, SIDEWALK_Y, -3.28), Color("#ffae52"), "PORT-CAF")
	District07Dressing.spawn_harbor_customs_gate(_world_root, "Berth01CustomsBarrier", Vector3(10.6, SIDEWALK_Y, -2.65))

	# Parked Detailed 3D Flatbed Container Semi-Truck #1 at X = 15.8, Z = -3.85!
	District07Dressing.spawn_flatbed_container_truck(_world_root, "Berth01FlatbedTruck", Vector3(15.8, SIDEWALK_Y, -3.90), 1.0, Color("#c83e2b"), _container_mats[1])

	# Port Crane Foreman Rourke's Converted Shipping Container Dispatch Office (X = 24.5, Z = -4.05)
	District07Dressing.spawn_shipping_container(_world_root, "RourkeOfficeContainer", Vector3(24.5, SIDEWALK_Y + 1.32, -4.05), Vector3(6.4, 2.64, 2.35), _container_mats[2], false)
	District07Dressing.spawn_recessed_window(_world_root, "RourkeOfficeWin", Vector3(24.2, 1.82, -2.85), 2.5, 1.05, "lit_amber", Color("#f2a648"), 3.1)
	District07Dressing.spawn_facade_awning(_world_root, "RourkeOfficeAwning", Vector3(24.5, 2.78, -2.85), 5.6, 0.85, Color("#203c5c"), Color("#e8aa22"), true)
	District07Dressing.spawn_wall_ac_unit(_world_root, "RourkeOfficeAC", Vector3(27.8, 2.02, -3.55), _spinning_fans)

	# Yellow Harbor Forklift #1 lifting stacked wooden cargo pallets (X = 32.2, Z = -3.35)
	District07Dressing.spawn_harbor_forklift(_world_root, "Berth01Forklift", Vector3(32.2, SIDEWALK_Y, -3.35), -14.0, true)

	# Berth 01 Stacked Real-PBR Shipping Containers under Crane #1 (X = 43..55, Z = -4.15)
	District07Dressing.spawn_shipping_container(_world_root, "Berth01Cont_A", Vector3(44.5, SIDEWALK_Y + 1.30, -4.15), Vector3(6.4, 2.60, 2.35), _container_mats[0], false)
	District07Dressing.spawn_shipping_container(_world_root, "Berth01Cont_B", Vector3(51.8, SIDEWALK_Y + 1.30, -4.22), Vector3(6.2, 2.60, 2.35), _container_mats[4], false)
	District07Dressing.spawn_shipping_container(_world_root, "Berth01Cont_Top", Vector3(47.8, SIDEWALK_Y + 3.90, -4.18), Vector3(6.2, 2.55, 2.30), _container_mats[5], false)

	# Dockside Pallets, Coiled Cables, Harbor Pickup Truck & Strapped Crates (dense 8-14m rhythm!)
	District07Dressing.spawn_harbor_pickup_truck(_world_root, "Berth01PickupTruck", Vector3(38.0, SIDEWALK_Y, -3.38), 1.0, Color("#3a5a6c"))
	District07Dressing.spawn_dock_cable_reel(_world_root, "Berth01CableReel", Vector3(58.2, SIDEWALK_Y, -2.95), 0.72, -16.0)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "Berth01Clutter_29", Vector3(29.0, SIDEWALK_Y, -2.80), 1)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "Berth01Clutter_60", Vector3(60.8, SIDEWALK_Y, -2.82), 0)
	_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(11.8, SIDEWALK_Y, -2.92), -8.0)
	_spawn_clutter_prop("Clutter_CoiledCable", Vector3(28.4, SIDEWALK_Y, -2.65), 16.0)

	# Return Metro Terminal at X = 0.0 (100% preserved!)
	var metro_term := _spawn_prop(InteractableProp.PropKind.METRO_TERMINAL, Vector3(0.0, 0.0, -0.92), {
		"station_id": "act2_district07"
	})
	if metro_term != null:
		metro_term.name = "D07ReturnMetroTerminal"
		metro_term.metro_requested.connect(func(sid: String) -> void: metro_requested.emit(sid))

	# Starter Lore Terminal & Supply Cache (preserved positions!)
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(9.5, 0.0, -1.25), {
		"title": "Harbor Berth 01 Log", "lore_id": "lore_d07_checkpoint"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(36.0, 0.0, -1.22), {
		"title": "Dockyard Supply Cache", "scrap": 20, "credits": 50, "stims": 1
	})

	# Named Story NPC: Port Crane Foreman Rourke at X = +24.0 (dialogue ID "rourke" 100% preserved!)
	_spawn_npc("rourke", "Chief Rourke", "Port Crane Foreman", Vector3(24.0, SIDEWALK_Y, -2.52), {
		"archetype": "d07_npc_mechanic",
		"flip_h": true
	})

	# Harbor Ambient NPCs (Dockworkers, Sailors, Customs Inspectors, Crane Techs)
	_spawn_npc("d07_platform_vendor", "Pier Tallyman", "Port Dockworker", Vector3(-4.6, SIDEWALK_Y, -2.52), {
		"ambient": true, "archetype": "d07_npc_dockworker", "patrol_radius": 0.0, "flip_h": false,
		"bubble_text": "Dawn shift's rolling in — Spire's still draining our crane substations dry!",
		"talk_line": "Foreman Rourke's at Berth 01 Dispatch (X=+24). Climb Crane 01's exterior caged ladder for the 6-story sunrise view!"
	})
	_spawn_npc("d07_cit_1", "Deckhand Mara", "Cargo Ship Sailor", Vector3(13.2, SIDEWALK_Y, -2.50), {
		"ambient": true, "archetype": "d07_npc_sailor", "patrol_radius": 2.2,
		"bubble_text": "MV Iron Horizon's moored right off Berth 01 — look at that sunrise over the bay!",
		"talk_line": "Harbor tugs and pilot launches weave past every morning while we haul container freight."
	})
	_spawn_npc("d07_cit_2", "Manifest Inspector", "Harbor Customs", Vector3(47.2, SIDEWALK_Y, -2.50), {
		"ambient": true, "archetype": "d07_npc_customs_broker", "patrol_radius": 2.4,
		"bubble_text": "Broker Nyx is running her dockside tarp booth in Container Canyon (X=+92).",
		"talk_line": "Climb the exterior caged steel ladder right up to Crane 01's 16-meter sky-boom!"
	})
	_spawn_bg_citizen(Vector3(31.2, SIDEWALK_Y, -2.60), 1, false, {"axis": "idle", "flip_h": true, "warm_lit": true, "archetype": "d07_npc_crane_tech"})
	_spawn_bg_citizen(Vector3(46.5, 16.6, -0.95), 2, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_crane_tech"})


# ==============================================================================
# BERTH 02-03: MULTI-TIER CONTAINER CANYON, NYX'S BOOTH & STRADDLE CARRIER (X = 65..185)
# ==============================================================================

func _build_berth_02_03_container_canyon_and_market() -> void:
	# ZERO City-1 scaffolding catwalks & ZERO floating staircases!
	# Instead: Organic 1-to-3 story PBR shipping container stacks with purposeful container-step
	# climbing routes & intentional ocean-vista windows revealing the sunrise bay & ships!
	var yard_containers := [
		# Berth 02 West Container Canyon (X = 65..76)
		{"x": 66.5,  "y": 1.32, "z": -4.25, "sz": Vector3(6.4, 2.64, 2.35), "ci": 0},
		{"x": 66.8,  "y": 3.96, "z": -4.35, "sz": Vector3(6.0, 2.60, 2.30), "ci": 5},
		{"x": 73.8,  "y": 1.32, "z": -4.20, "sz": Vector3(6.2, 2.64, 2.35), "ci": 1},
		# Open harbor basin window at X = 77..87 (Yellow Forklift #2 working on apron!)
		# Upper container stack behind Nyx's Smuggler Booth (X = 87..96)
		{"x": 86.2,  "y": 1.32, "z": -4.25, "sz": Vector3(6.2, 2.64, 2.35), "ci": 3},
		{"x": 86.5,  "y": 3.96, "z": -4.32, "sz": Vector3(5.8, 2.60, 2.30), "ci": 2},
		{"x": 92.2,  "y": 3.96, "z": -4.35, "sz": Vector3(6.2, 2.60, 2.30), "ci": 4},
		# WIDE-OPEN HERO HARBOR BASIN PROMENADE WINDOW at X = 97..116 (unobstructed view of angled Finger Pier 2,
		# 3/4 moored Container Ship, sparkling turquoise water, Red-and-White Lighthouse & Diagonal Arch Bridge!)
		# Single crisp dark-blue container framing the right edge at X = 117.5 (matching reference composition!),
		# stepping up into Berth 03 Towering 3-High Container Canyon at X = 125..144!
		{"x": 117.5, "y": 1.32, "z": -4.25, "sz": Vector3(6.2, 2.64, 2.35), "ci": 2},
		{"x": 125.0, "y": 1.32, "z": -4.20, "sz": Vector3(6.2, 2.64, 2.35), "ci": 6},
		{"x": 125.2, "y": 3.96, "z": -4.30, "sz": Vector3(5.8, 2.60, 2.30), "ci": 1},
		{"x": 132.5, "y": 1.32, "z": -4.25, "sz": Vector3(6.4, 2.64, 2.35), "ci": 3},
		{"x": 132.8, "y": 3.96, "z": -4.35, "sz": Vector3(6.0, 2.60, 2.30), "ci": 2},
		{"x": 141.5, "y": 1.32, "z": -4.22, "sz": Vector3(6.2, 2.64, 2.35), "ci": 4},
		{"x": 141.8, "y": 3.96, "z": -4.32, "sz": Vector3(5.8, 2.60, 2.30), "ci": 0},
		{"x": 141.9, "y": 6.56, "z": -4.38, "sz": Vector3(5.6, 2.55, 2.25), "ci": 1},
		# East container stack flanking Straddle Carrier & Semi-Truck #2
		{"x": 175.0, "y": 1.32, "z": -4.25, "sz": Vector3(6.4, 2.64, 2.35), "ci": 5},
		{"x": 175.3, "y": 3.96, "z": -4.35, "sz": Vector3(6.0, 2.60, 2.30), "ci": 3},
	]
	for yi in range(yard_containers.size()):
		var yc: Dictionary = yard_containers[yi]
		District07Dressing.spawn_shipping_container(
			_world_root,
			"YardContainer_%d" % yi,
			Vector3(float(yc["x"]), SIDEWALK_Y + float(yc["y"]), float(yc["z"])),
			yc["sz"] as Vector3,
			_container_mats[int(yc["ci"]) % _container_mats.size()],
			false
		)

	# Purposeful Walkable Container-Top Climbing Path (Y = CONT_DECK_Y = 2.68m, West X = 73..97.6 & East X = 115.6..141.2):
	# Leaves X = 97.6 .. 115.6 completely open to the turquoise harbor basin, 3/4 ship & sweeping diagonal Arch Bridge!
	_create_solid_block("ContStepW_1", Vector3(2.2, 1.30, 1.85), Vector3(70.2, 0.65, -1.25), PixelArtFactory.get_crate_material())
	_create_solid_block("ContStepE_1", Vector3(2.2, 1.30, 1.85), Vector3(143.8, 0.65, -1.25), PixelArtFactory.get_crate_material())
	# West Container Roof Bridge (X = 73.0 .. 97.6, supporting Lore Terminal X=78, Raider X=92, Loot Crate X=96!)
	var cont_deck_w := _create_solid_block("ContainerDeckW", Vector3(24.6, 0.28, 1.56), Vector3(85.3, CONT_DECK_Y - 0.14, -0.58), _mat_catwalk_grate)
	cont_deck_w.add_to_group("d07_crane_deck_slabs")
	# East Container Roof Bridge (X = 115.5 .. 141.2, supporting Security Relay X=118, Raider X=124, Loot Crate X=134!)
	var mid_cont_landing := _create_pass_through_slab("ContainerDeckLadderLanding", Vector3(2.2, 0.28, 1.82), Vector3(116.5, CONT_DECK_Y - 0.14, -0.71), _mat_catwalk_grate)
	mid_cont_landing.add_to_group("d07_crane_deck_slabs")
	var cont_deck_e := _create_solid_block("ContainerDeckE", Vector3(23.6, 0.28, 1.56), Vector3(129.4, CONT_DECK_Y - 0.14, -0.58), _mat_catwalk_grate)
	cont_deck_e.add_to_group("d07_crane_deck_slabs")
	# Heavy structural steel container-stack brackets tying container roof decks cleanly into rear container stacks!
	for sx in [74.0, 85.0, 96.5, 118.0, 129.0, 139.5]:
		_create_visual_box("ContBridgeSupport_%d" % int(sx), Vector3(0.30, CONT_DECK_Y - 0.16, 0.30), Vector3(sx, (CONT_DECK_Y - 0.16) * 0.5, -2.02), _mat_dark_steel)
	# Exterior back-edge container maintenance ladder at X = 116.5 up to Y = 2.68m (ZERO floor piercing!)
	var cont_lad := _spawn_ladder(116.5, 0.0, CONT_DECK_Y, -1.48, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "CONTAINER DECK",
		"visual_z_offset": -0.26,
		"bracket_depth": 0.45,
		"accent_color": Color("#ffba3c"),
		"pass_through_body": mid_cont_landing
	})
	cont_lad.add_to_group("d07_crane_ladders")
	cont_lad.set_meta("rail_world_z", -1.74)
	cont_lad.set_meta("deck_y", CONT_DECK_Y)

	# Hero Promenade Quay Craft along X = 98..115 (matching ref/Gemini_Generated_Image (1).jpeg — ZERO occlusion!):
	# Wooden crates & orange cones, grey steel railings, crisp red-and-white life-ring buoy, yellow-baseplate bollards & yellow forklift!
	District07Dressing.spawn_traffic_cones_and_barricade(_world_root, "HeroQuayCones_W", Vector3(99.2, SIDEWALK_Y, -2.28), false, 6.0)
	District07Dressing.spawn_wrapped_cargo_pallet_stack(_world_root, "HeroQuayCrates_W", Vector3(101.2, SIDEWALK_Y, -2.55), -5.0, Color("#b69262"))
	District07Dressing.spawn_quay_safety_railing(_world_root, "HeroQuayRail_L", Vector3(104.2, SIDEWALK_Y, -2.24), 3.0, false)
	District07Dressing.spawn_mooring_bollard(_world_root, "HeroQuayBollard_C", Vector3(106.5, SIDEWALK_Y, -2.30), false)
	District07Dressing.spawn_quay_safety_railing(_world_root, "HeroQuayRail_Buoy", Vector3(109.2, SIDEWALK_Y, -2.24), 3.0, true)
	District07Dressing.spawn_harbor_forklift(_world_root, "HeroQuayForklift", Vector3(112.4, SIDEWALK_Y, -2.58), 180.0, false)
	District07Dressing.spawn_traffic_cones_and_barricade(_world_root, "HeroQuayCones_E", Vector3(114.6, SIDEWALK_Y, -2.28), false, -8.0)

	# Yellow Harbor Forklift #2 at X = 80.5, Straddle Carrier at X = 152.0, Flatbed Semi-Truck #2 at X = 166.5!
	District07Dressing.spawn_harbor_forklift(_world_root, "Berth02Forklift", Vector3(80.5, SIDEWALK_Y, -3.35), 18.0, true)
	District07Dressing.spawn_straddle_carrier(_world_root, "Berth03StraddleCarrier", Vector3(152.0, SIDEWALK_Y, -4.10), _mat_crane_yellow, _container_mats[2])
	District07Dressing.spawn_flatbed_container_truck(_world_root, "Berth03FlatbedTruck", Vector3(166.5, SIDEWALK_Y, -3.95), -1.0, Color("#245a78"), _container_mats[0])

	# Broker Nyx's Tarp-Covered Dockside Smuggler Booth at X = +92.0 (100% preserved X!)
	District07Dressing.spawn_nyx_smuggler_booth(_world_root, "NyxSmugglerBooth", Vector3(92.0, SIDEWALK_Y, -3.05), _container_mats[2])
	_spawn_npc("nyx", "Broker Nyx", "Dockside Cargo Broker", Vector3(92.0, 0.0, -1.10), {
		"archetype": "broker_nyx",
		"flip_h": true
	})

	# Bright Sunlit Coastal Kiosks tucked cleanly beside container stacks (leaving Hero Vista X = 95..122 WIDE OPEN!)
	District07Dressing.spawn_slum_food_stall(_world_root, "DockStall_Ramen66", Vector3(66.5, SIDEWALK_Y, -3.02), Color("#2d88b8"), ["RAMEN_A", "RAMEN_B"], "PIER CAFE", true, true, false)
	_spawn_bg_citizen(Vector3(66.5, SIDEWALK_Y, -3.32), 2, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_ramen_chef"})
	District07Dressing.spawn_slum_food_stall(_world_root, "DockStall_Parts117", Vector3(128.5, SIDEWALK_Y, -3.02), Color("#e28628"), ["NOODLE_A", "NOODLE_B"], "SHIP CHANDLER", true, false, false)
	_spawn_bg_citizen(Vector3(128.5, SIDEWALK_Y, -3.32), 3, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_sailor"})

	District07Dressing.spawn_vending_machine(_world_root, "DockVend_72", Vector3(72.0, SIDEWALK_Y, -3.18), Color("#ffae52"), "HARBOR-FUEL")
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "DockClutter_85", Vector3(85.5, SIDEWALK_Y, -2.80), 0)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "DockClutter_126", Vector3(126.5, SIDEWALK_Y, -2.78), 2)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "DockClutter_146", Vector3(146.0, SIDEWALK_Y, -2.80), 1)

	# Harbor Container Canyon Signage
	_spawn_weathered_sign("Sign_ContainerYard", "BERTH 02 // CONTAINER YARD", Vector3(66.5, 5.42, -3.15), Vector2(5.4, 0.88), Color("#ffba48"), Color("#0d1520"))
	_spawn_weathered_sign("Sign_NyxBroker", "NYX // SMUGGLER BARGE", Vector3(92.0, 5.45, -3.15), Vector2(5.0, 0.90), Color("#ffbe54"), Color("#0d1520"))
	_spawn_weathered_sign("Sign_Berth03East", "BERTH 03 // STRADDLE LANE", Vector3(141.5, 5.42, -3.15), Vector2(5.4, 0.88), Color("#5ce4ec"), Color("#0d1520"))

	# Preserved Lore Terminals, Loot Crates & Laser Gate / Relay Puzzle!
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(84.0, 0.0, -1.25), {
		"title": "Harbor Grid Blackout Notice", "lore_id": "lore_d07_blackout_grid"
	})
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(78.0, CONT_DECK_Y, -0.98), {
		"title": "Container Deck Bypass Note", "lore_id": "lore_d07_slums"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(96.0, CONT_DECK_Y, -0.95), {
		"title": "Container Smuggler Crate", "scrap": 24, "credits": 65, "chips": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(134.0, CONT_DECK_Y, -0.95), {
		"title": "Yard Tech Stash", "scrap": 22, "credits": 55, "chips": 1, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(109.5, 0.0, -1.30), {
		"title": "Dockside Salvage Crate", "scrap": 18, "credits": 45
	})

	_slum_gate = _spawn_prop(InteractableProp.PropKind.HACKABLE_GATE, Vector3(132.0, 0.0, 0.0), {"ram_cost": 2})
	if _slum_gate != null:
		_slum_gate.name = "D07SlumLaserGantry"
	var catwalk_relay := _spawn_prop(InteractableProp.PropKind.JUNCTION_BOX, Vector3(118.0, CONT_DECK_Y, -0.98), {
		"ram_cost": 1, "action_label": "HACK YARD RELAY"
	})
	if catwalk_relay != null:
		catwalk_relay.name = "D07CatwalkSecurityRelay"
		catwalk_relay.junction_hacked.connect(_on_catwalk_relay_hacked)

	# Ambient Port Workers & Patrols
	_spawn_npc("d07_noodle_patron", "Pier Foreman", "Port Dockworker", Vector3(67.8, SIDEWALK_Y, -2.50), {
		"ambient": true, "archetype": "d07_npc_dockworker", "patrol_radius": 0.0,
		"bubble_text": "Security gate ahead at X=132 — relay's up on the container deck!",
		"talk_line": "Hop up the crates at X=70 or use the ladder at X=106 to cross the containers!"
	})
	_spawn_npc("d07_slum_res_1", "Crane Operator", "Gantry Tech", Vector3(88.2, SIDEWALK_Y, -2.50), {
		"ambient": true, "archetype": "d07_npc_crane_tech", "patrol_radius": 2.0,
		"bubble_text": "Look up! Those 7-story gantry booms tower right over the bay!",
		"talk_line": "Check the Blackout Notice at X=+84 — Spire's draining both crane substations."
	})
	_spawn_npc("d07_slum_res_2", "Cargo Broker", "Harbor Customs", Vector3(121.0, SIDEWALK_Y, -2.50), {
		"ambient": true, "archetype": "d07_npc_customs_broker", "patrol_radius": 2.2,
		"bubble_text": "Berth 04 east of the Straddle Carrier is crawling with syndicate raiders!",
		"talk_line": "An armored freight convoy overturned right outside Crane Substation #1."
	})
	_spawn_bg_citizen(Vector3(98.5, SIDEWALK_Y, -2.56), 2, false, {"axis": "x", "span": 2.4, "speed": 0.88, "phase": 0.7, "warm_lit": true, "archetype": "d07_npc_sailor"})
	_spawn_bg_citizen(Vector3(109.0, SIDEWALK_Y, -2.56), 0, false, {"axis": "x", "span": 2.6, "speed": 0.86, "phase": 3.1, "warm_lit": true, "archetype": "d07_npc_customs_broker"})
	_spawn_bg_citizen(Vector3(137.0, SIDEWALK_Y, -2.56), 3, false, {"axis": "x", "span": 1.9, "speed": 0.80, "phase": 2.4, "warm_lit": true, "archetype": "d07_npc_crane_tech"})

	_spawn_enforcer(Vector3(75.0, 0.0, -0.3), "d07_marauder", "DOCKYARD RAIDER")
	_spawn_enforcer(Vector3(92.0, CONT_DECK_Y, -1.05), "d07_marauder", "CONTAINER RAIDER")
	_spawn_enforcer(Vector3(114.0, 0.0, -0.3), "d07_marauder", "DOCKYARD RAIDER")
	_spawn_enforcer(Vector3(124.0, CONT_DECK_Y, -1.05), "d07_marauder", "CONTAINER RAIDER")
	_spawn_enforcer(Vector3(126.0, 0.0, -0.3), "d07_marauder", "DOCKYARD RAIDER")
	_spawn_drone(Vector3(145.0, 2.05, -0.3))


# ==============================================================================
# BERTH 04: HEAVY LIFT YARD, TUGBOAT REPAIR SLIPWAY & SUBSTATIONS (X = 185..285)
# ==============================================================================

func _build_berth_04_heavy_lift_and_substations() -> void:
	# Authentic Harbor Power Substation Switchgear Houses framing Relay #1 (X=192) & Relay #2 (X=288)
	for sx in [192.0, 288.0]:
		District07Dressing.spawn_harbor_substation_house(_world_root, "HarborSubstationHouse_%d" % int(sx), Vector3(sx, SIDEWALK_Y, -4.15), _mat_quay_wall, _mat_crane_yellow, _arc_mats)
		District07Dressing.spawn_capacitor_bank(_world_root, "SubCap_%d" % int(sx), Vector3(sx + 5.2, SIDEWALK_Y, -3.55), _arc_mats)
		District07Dressing.spawn_chainlink_fence_section(_world_root, "SubFence_%d" % int(sx), Vector3(sx + 5.2, SIDEWALK_Y, -2.85), 4.2, 2.30)

	# Docked Tugboat Repair Slipway with steel dry-dock blocks & live arc-welding sparks (X = 216.0)
	District07Dressing.spawn_tugboat_repair_slipway(_world_root, "Berth04TugboatSlipway", Vector3(216.0, SIDEWALK_Y, -4.25), _welder_bays)
	_spawn_bg_citizen(Vector3(214.0, SIDEWALK_Y, -2.55), 0, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_crane_tech"})

	# Compact, Clean Sunlit Maritime Harbor Dispatch Booth at X = 256.0 (light white-blue-grey steel with glass windows!)
	# Keeps X = 226..249 & X = 262..282 WIDE OPEN to the sparkling turquoise harbor, ships & skyline!
	District07Dressing.spawn_port_warehouse_shed(_world_root, "HeavyLiftCraneYardShed", Vector3(256.0, SIDEWALK_Y, -4.35), 7.4, 3.05, 2.10, Color("#c8d8e6"), _mat_quay_wall, _spinning_fans)
	_spawn_bg_citizen(Vector3(250.5, SIDEWALK_Y, -2.55), 1, false, {"axis": "x", "span": 2.2, "speed": 0.80, "phase": 1.4, "warm_lit": true, "archetype": "d07_npc_dockworker"})

	# Heavy Lift Container Stacks (opened wide around X = 228..248 for airy sunlit bay vista!), Harbor Pickup, Cable Reels & Forklift #3
	var berth4_conts := [
		{"x": 201.5, "y": 1.32, "z": -4.25, "sz": Vector3(6.2, 2.64, 2.35), "ci": 1},
		{"x": 223.0, "y": 1.32, "z": -4.30, "sz": Vector3(6.0, 2.60, 2.30), "ci": 0},
		{"x": 270.0, "y": 1.32, "z": -4.25, "sz": Vector3(6.6, 2.64, 2.35), "ci": 3},
		{"x": 270.4, "y": 3.96, "z": -4.35, "sz": Vector3(6.2, 2.60, 2.30), "ci": 1},
		{"x": 298.5, "y": 1.32, "z": -4.25, "sz": Vector3(6.4, 2.64, 2.35), "ci": 0},
		{"x": 298.8, "y": 3.96, "z": -4.35, "sz": Vector3(6.0, 2.60, 2.30), "ci": 6},
	]
	for bi in range(berth4_conts.size()):
		var bc: Dictionary = berth4_conts[bi]
		District07Dressing.spawn_shipping_container(
			_world_root,
			"Berth04Cont_%d" % bi,
			Vector3(float(bc["x"]), SIDEWALK_Y + float(bc["y"]), float(bc["z"])),
			bc["sz"] as Vector3,
			_container_mats[int(bc["ci"]) % _container_mats.size()],
			false
		)
	District07Dressing.spawn_harbor_forklift(_world_root, "Berth04Forklift", Vector3(244.0, SIDEWALK_Y, -3.15), -16.0, true)
	# Open airy promenade railings + red-and-white life buoys + wooden crates flanking X = 230..248!
	District07Dressing.spawn_quay_safety_railing(_world_root, "Berth04OpenRail_A", Vector3(231.5, SIDEWALK_Y, -2.24), 3.6, true)
	District07Dressing.spawn_quay_safety_railing(_world_root, "Berth04OpenRail_B", Vector3(237.5, SIDEWALK_Y, -2.24), 3.6, false)
	District07Dressing.spawn_quay_safety_railing(_world_root, "Berth04OpenRail_C", Vector3(247.5, SIDEWALK_Y, -2.24), 3.2, true)
	District07Dressing.spawn_wrapped_cargo_pallet_stack(_world_root, "Berth04CratesOpen", Vector3(234.5, SIDEWALK_Y, -2.62), 6.0, Color("#b69262"))
	District07Dressing.spawn_harbor_pickup_truck(_world_root, "Berth04PickupTruck", Vector3(208.5, SIDEWALK_Y, -3.32), -1.0, Color("#8a4428"))
	District07Dressing.spawn_dock_cable_reel(_world_root, "HeavyLiftCableReel_W", Vector3(175.5, SIDEWALK_Y, -2.95), 0.72, 18.0)
	District07Dressing.spawn_dock_cable_reel(_world_root, "HeavyLiftCableReel_E", Vector3(263.8, SIDEWALK_Y, -2.92), 0.76, -14.0)
	District07Dressing.spawn_dock_cable_reel(_world_root, "HeavyLiftCableReel_S2", Vector3(306.5, SIDEWALK_Y, -2.92), 0.68, 22.0)

	# Concrete Harbor Jersey Barriers, Hazard Beacons, Syndicate Supply Cases & Steam Pressure Valves
	var chevron_mat := District07Dressing.make_matte_mat(Color("#e09622"), 0.65, 0.16)
	for jx in [179.0, 200.5, 228.5, 249.0, 276.5, 304.5]:
		var jb := _create_visual_box("DockBarrier_%d" % int(jx * 10), Vector3(2.8, 0.88, 0.50), Vector3(jx, SIDEWALK_Y + 0.44, -2.55), _mat_quay_wall)
		jb.rotation_degrees.y = 5.0 if (int(jx) % 2 == 0) else -6.0
		jb.add_to_group("d07_decorative_props")
		if int(jx) % 2 == 0:
			var chev := _create_visual_box("BarrierStripe_%d" % int(jx * 10), Vector3(2.1, 0.14, 0.54), Vector3(0.0, 0.22, 0.0), chevron_mat, jb)
			chev.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for bi in range(6):
		var bx := 176.0 + float(bi) * 24.0
		District07Dressing.spawn_road_hazard_beacon(_world_root, "BerthHazardBeacon_%d" % bi, Vector3(bx, SIDEWALK_Y, -2.52), _amber_beacon_mats, (bi % 2 == 0))

	District07Dressing.spawn_syndicate_supply_cases(_world_root, "SyndicateCases_188", Vector3(188.0, SIDEWALK_Y, -2.85), 10.0)
	District07Dressing.spawn_syndicate_supply_cases(_world_root, "SyndicateCases_238", Vector3(238.5, SIDEWALK_Y, -2.88), -12.0)
	District07Dressing.spawn_syndicate_supply_cases(_world_root, "SyndicateCases_282", Vector3(282.0, SIDEWALK_Y, -2.85), 8.0)
	District07Dressing.spawn_steam_pressure_valve(_world_root, "HarborSteamValve_1", Vector3(249.5, SIDEWALK_Y, -2.62), _steam_valves, 0.2)
	District07Dressing.spawn_steam_pressure_valve(_world_root, "HarborSteamValve_2", Vector3(275.5, SIDEWALK_Y, -2.62), _steam_valves, 1.9)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "HeavyLiftClutter_1", Vector3(206.0, SIDEWALK_Y, -2.78), 1)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "HeavyLiftClutter_2", Vector3(260.0, SIDEWALK_Y, -2.78), 0)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "HeavyLiftClutter_3", Vector3(304.0, SIDEWALK_Y, -2.78), 2)

	# Overturned Syndicate Freight Convoy Truck (strictly Z <= -3.60)
	_spawn_overturned_convoy(Vector3(183.5, 0.0, -3.65), _mat_crane_hazard, _mat_dark_steel)

	# Berth 04 Signage
	_spawn_weathered_sign("Sign_Siphon1Tag", "POWER SUBSTATION #1", Vector3(192.0, 4.95, -3.20), Vector2(5.2, 0.88), Color("#ff565e"), Color("#160e12"))
	_spawn_weathered_sign("Sign_SlipwayTag", "BERTH 04 // TUG SLIPWAY", Vector3(216.0, 5.45, -3.25), Vector2(5.4, 0.88), Color("#ffba48"), Color("#0d1520"))
	# Clean sunlit coastal steel-grey crane yard sign position matching compact booth
	_spawn_weathered_sign("Sign_HeavyLift", "HEAVY LIFT DISPATCH", Vector3(256.0, 4.35, -2.65), Vector2(4.6, 0.78), Color("#ffb248"), Color("#0d1520"))
	_spawn_weathered_sign("Sign_Siphon2Tag", "POWER SUBSTATION #2", Vector3(288.0, 4.95, -3.20), Vector2(5.2, 0.88), Color("#ff565e"), Color("#160e12"))
	_spawn_weathered_sign("Sign_ArenaAhead", "BERTH 05 // PIERHEAD", Vector3(306.0, 4.45, -3.20), Vector2(5.0, 0.88), Color("#58e6f5"), Color("#0d1622"))

	# Preserved Story Terminals, Relays & Loot Crates!
	var blackbox := _spawn_prop(InteractableProp.PropKind.CONVOY_BLACKBOX, Vector3(185.0, 0.0, -1.18), {
		"title": "Convoy Lazarus-07 Blackbox"
	})
	if blackbox != null:
		blackbox.name = "D07ConvoyBlackboxTerminal"

	var siphon_1 := _spawn_prop(InteractableProp.PropKind.SIPHON_RELAY, Vector3(192.0, 0.0, -1.18), {
		"title": "Harbor Power Relay #1",
		"quest_item_id": "d07_siphon_1",
		"ram_cost": 0
	})
	if siphon_1 != null:
		siphon_1.name = "D07SiphonRelay1"
		siphon_1.siphon_relay_sabotaged.connect(func(_rid: String, _p: Vector3) -> void: _check_varken_deployment())

	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(171.0, 0.0, -1.25), {
		"title": "Convoy Escort Crate", "scrap": 24, "credits": 70, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(226.0, 0.0, -1.25), {
		"title": "Syndicate Freight Case", "scrap": 28, "credits": 85, "chips": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(262.0, 0.0, -1.25), {
		"title": "Heavy Lift Supply Cache", "scrap": 32, "credits": 95, "chips": 1, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(266.0, 0.0, -1.25), {
		"title": "Freight Manifest #409", "lore_id": "lore_d07_lazarus_convoys"
	})

	var siphon_2 := _spawn_prop(InteractableProp.PropKind.SIPHON_RELAY, Vector3(288.0, 0.0, -1.18), {
		"title": "Harbor Power Relay #2",
		"quest_item_id": "d07_siphon_2",
		"ram_cost": 0
	})
	if siphon_2 != null:
		siphon_2.name = "D07SiphonRelay2"
		siphon_2.siphon_relay_sabotaged.connect(func(_rid: String, _p: Vector3) -> void: _check_varken_deployment())

	# Berth 04 Raider & Drone Patrols
	_spawn_enforcer(Vector3(168.0, 0.0, -0.3), "d07_marauder", "BERTH 03 RAIDER")
	_spawn_drone(Vector3(181.0, 2.05, -0.3))
	_spawn_enforcer(Vector3(205.0, 0.0, -0.3), "d07_marauder", "BERTH 04 RAIDER")
	_spawn_drone(Vector3(220.0, 2.10, -0.3))
	_spawn_enforcer(Vector3(231.0, 0.0, -0.3), "d07_marauder", "BERTH 04 RAIDER")
	_spawn_enforcer(Vector3(259.0, 0.0, -0.3), "d07_marauder", "SHIPYARD RAIDER")
	_spawn_drone(Vector3(271.0, 2.05, -0.3))
	_spawn_enforcer(Vector3(279.0, 0.0, -0.3), "d07_marauder", "SHIPYARD RAIDER")
	_spawn_drone(Vector3(294.0, 2.10, -0.3))
	_spawn_enforcer(Vector3(301.0, 0.0, -0.3), "d07_marauder", "SHIPYARD RAIDER")


# ==============================================================================
# BERTH 05: PIERHEAD BOSS ARENA, RADAR TOWER & SPIRE LIFT A3 (X = 310..385)
# ==============================================================================

func _build_berth_05_pierhead_arena_and_spire_lift() -> void:
	var hv_cyan_mat := _make_emissive_mat(Color("#5ce8ff"), Color("#28c8f0"), 1.35)
	_arc_mats.append(hv_cyan_mat)

	# Tall Maritime Harbor Radar Control Tower overlooking Berth 05 Pierhead & Sunrise Bay!
	District07Dressing.spawn_harbor_radar_tower(_world_root, "PierheadRadarTower", Vector3(313.5, SIDEWALK_Y, -4.35), _radars, _beacon_mats)

	# Heavy Steel Maritime Sea-Barriers & Open Safety Rails framing Varken's Sun-Drenched Pierhead Arena
	# (ZERO generic green chain-link fence — wide open panoramic view of sunrise ocean, lighthouse & suspension bridge!)
	for bx in range(319, 366, 6):
		var fx := float(bx)
		_create_visual_box("PierheadBarrier_%d" % bx, Vector3(3.8, 0.92, 0.56), Vector3(fx, SIDEWALK_Y + 0.46, -2.55), _mat_quay_wall)
		_create_visual_box("PierheadHazard_%d" % bx, Vector3(3.6, 0.16, 0.60), Vector3(fx, SIDEWALK_Y + 0.78, -2.55), _mat_crane_hazard)
	var rail_top := _create_visual_box("ArenaSeaRailTop", Vector3(48.0, 0.08, 0.08), Vector3(342.0, SIDEWALK_Y + 1.25, -2.55), _mat_crane_yellow)
	rail_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for rpx in range(318, 368, 4):
		_create_cylinder("ArenaRailPost_%d" % rpx, 0.045, 1.28, Vector3(float(rpx), SIDEWALK_Y + 0.64, -2.55), Vector3.ZERO, _mat_dark_steel)

	# Flanking Stacked PBR Shipping Containers framing West & East Arena entrances
	District07Dressing.spawn_shipping_container(_world_root, "ArenaFlankW_1", Vector3(319.0, SIDEWALK_Y + 1.32, -4.40), Vector3(5.8, 2.64, 2.30), _container_mats[2], false)
	District07Dressing.spawn_shipping_container(_world_root, "ArenaFlankW_2", Vector3(319.2, SIDEWALK_Y + 3.96, -4.45), Vector3(5.4, 2.60, 2.25), _container_mats[0], false)
	District07Dressing.spawn_shipping_container(_world_root, "ArenaFlankE_1", Vector3(365.5, SIDEWALK_Y + 1.32, -4.40), Vector3(5.8, 2.64, 2.30), _container_mats[1], false)

	# 4 Varied, Grounded Dockside Industrial Stations along Berth 05 Pierhead (X = 325..360)
	# (REPLACES the 4 copy-pasted identical blue-and-yellow striped blocks completely!)
	# Station 0 (X = 325.0): Weathered Marine Diesel Generator Skid + Exhaust Stacks + Spill-Pallet Fuel Drums
	District07Dressing.spawn_marine_generator_skid(_world_root, "Berth05MarineGenerator", Vector3(325.0, SIDEWALK_Y, -4.10), _mat_quay_wall)
	# Station 1 (X = 336.5): Stacked Timber Pallets, Strapped Cargo Crates under Tarps, Giant Cable Reel & Chain-Link Fence
	District07Dressing.spawn_dockside_cargo_staging(_world_root, "Berth05CargoStaging", Vector3(336.5, SIDEWALK_Y, -4.05))
	# Station 2 (X = 348.0): Authentic Harbor Power Switchgear & Capacitor Rig with Crackling HV Arc Sparks for Varken's Arena
	District07Dressing.spawn_harbor_substation_house(_world_root, "Berth05SwitchgearStation", Vector3(348.0, SIDEWALK_Y, -4.15), _mat_quay_wall, _mat_crane_yellow, _arc_mats)
	var fil := _create_visual_box("HVArcFilament_Arena", Vector3(2.4, 0.055, 0.055), Vector3(348.0, 4.78, -4.15), hv_cyan_mat)
	fil.rotation_degrees.z = 3.2
	fil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc_filaments.append(fil)
	District07Dressing.create_hv_arc_sparks(_world_root, Vector3(348.0, 4.78, -4.10))
	var arc_l := OmniLight3D.new()
	arc_l.light_color = Color("#4ae8ff")
	arc_l.light_energy = 1.65
	arc_l.omni_range = 14.0
	arc_l.light_volumetric_fog_energy = 0.12
	arc_l.position = Vector3(348.0, 4.1, -1.4)
	_world_root.add_child(arc_l)
	_arc_lights.append(arc_l)
	# Station 3 (X = 359.5): Pierhead Customs Checkpoint Booth, Bollards, Spill-Pallet Fuel Drums & Lifebuoy Station
	District07Dressing.spawn_pierhead_customs_checkpoint(_world_root, "Berth05CustomsCheckpoint", Vector3(359.5, SIDEWALK_Y, -3.95), _mat_quay_wall)

	District07Dressing.spawn_substation_floor_conduits(_world_root, [325.0, 348.0], 342.0)

	_spawn_weathered_sign("Sign_HVWarn_1", "BERTH 05 // PIERHEAD", Vector3(321.0, 2.05, -2.48), Vector2(2.6, 0.60), Color("#ffd04a"), Color("#12161c"), 164)
	_spawn_weathered_sign("Sign_HVWarn_2", "FREIGHT BOSS ARENA", Vector3(341.0, 2.05, -2.48), Vector2(2.6, 0.60), Color("#ffd04a"), Color("#12161c"), 164)
	_spawn_weathered_sign("Sign_HVWarn_3", "SPIRE LIFT A3 EAST", Vector3(361.0, 2.05, -2.48), Vector2(2.6, 0.60), Color("#58e8f5"), Color("#0e1620"), 168)

	# Authentic Coastal-Industrial SPIRE LIFT A3 Dockside Elevator Tower (X = +372..+384)
	_build_illuminated_spire_lift_a3_terminal()

	var spire_lift := _spawn_prop(InteractableProp.PropKind.SPIRE_LIFT, Vector3(372.0, 0.0, -1.15), {
		"title": "SPIRE LIFT A3"
	})
	if spire_lift != null:
		spire_lift.name = "D07SpireLiftConsole"

	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(367.5, 0.0, -1.25), {
		"title": "Dockyard Terminal Vault", "scrap": 30, "credits": 100, "chips": 2, "stims": 1
	})

	_check_varken_deployment()


# ==============================================================================
# TOWERING 6-7 STORY CLIMBABLE GANTRY CRANE SKYLINE & 7 HIGH SWING ANCHORS
# ==============================================================================

func _build_towering_crane_skyline_and_swing_anchors() -> void:
	var mats := _get_harbor_mat_dict()
	var handles := _get_anim_handles_dict()

	# 1. CRANE 01 (Berth 01, X = 36..58, Boom Y = +16.6m, Apex Y = +24.8m — 6+ stories high!)
	District07Dressing.spawn_climbable_port_gantry_crane(_world_root, "PortGantryCrane_01", 47.0, 22.0, 16.6, 24.8, mats, handles, true)
	_build_high_crane_sky_boom("Crane01Boom", 36.0, 58.0, 16.6, -0.85, [39.0, 55.0], "CRANE 01 SKY-BOOM", 37.5)
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(47.0, 16.6, -0.88), {
		"title": "Crane 01 Sky-Boom Stash", "scrap": 24, "credits": 65, "stims": 1
	})

	# Swing Anchor #1 bridging Crane 01 East (X=58) -> Crane 02 West (X=74) (16m high-altitude sky gap!)
	District07Dressing.spawn_crane_swing_anchor(_props_root, "SwingAnchor_Berth01_02", Vector3(66.0, 22.2, -0.85), _mat_crane_yellow, _beacon_mats)

	# 2. CRANE 02 (Berth 02 Container Yard, X = 74..100, Boom Y = +17.6m, Apex Y = +26.2m!)
	District07Dressing.spawn_climbable_port_gantry_crane(_world_root, "PortGantryCrane_02", 87.0, 26.0, 17.6, 26.2, mats, handles, false)
	_build_high_crane_sky_boom("Crane02Boom", 74.0, 100.0, 17.6, -0.85, [77.0, 97.0], "CRANE 02 SKY-BOOM", 98.5)
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(87.0, 17.6, -0.88), {
		"title": "Crane 02 High-Boom Cache", "scrap": 28, "credits": 80, "chips": 1
	})

	# Swing Anchor #2 bridging Crane 02 East (X=100) -> Crane 03 West (X=118) via sleek overhead suspension cable!
	District07Dressing.spawn_crane_swing_anchor(_props_root, "SwingAnchor_Berth02_03", Vector3(109.0, 23.0, -0.85), _mat_crane_yellow, _beacon_mats, 18.6)

	# 3. CRANE 03 (Berth 03 Market/Straddle Yard, X = 118..142, Boom Y = +16.8m, Apex Y = +25.4m!)
	District07Dressing.spawn_climbable_port_gantry_crane(_world_root, "PortGantryCrane_03", 130.0, 24.0, 16.8, 25.4, mats, handles, false)
	_build_high_crane_sky_boom("Crane03Boom", 118.0, 142.0, 16.8, -0.85, [121.0, 139.0], "CRANE 03 SKY-BOOM")

	# Swing Anchor #3 bridging Crane 03 East (X=142) -> Crane 04 West (X=160) (18m sky gap, +1.6m climb!)
	District07Dressing.spawn_crane_swing_anchor(_props_root, "SwingAnchor_Berth03_04", Vector3(151.0, 23.6, -0.85), _mat_crane_yellow, _beacon_mats)

	# 4. CRANE 04 (Berth 04 Heavy Lift & Substation #1, X = 160..186, Boom Y = +18.4m, Apex Y = +27.2m — mid-air hoisted container!)
	District07Dressing.spawn_climbable_port_gantry_crane(_world_root, "PortGantryCrane_04", 173.0, 26.0, 18.4, 27.2, mats, handles, true)
	_build_high_crane_sky_boom("Crane04Boom", 160.0, 186.0, 18.4, -0.85, [163.0, 183.0], "CRANE 04 SKY-BOOM", 184.5)
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(173.0, 18.4, -0.88), {
		"title": "Crane 04 High-Boom Crate", "scrap": 30, "credits": 90, "stims": 1
	})

	# Swing Anchor #4 bridging Crane 04 East (X=186) -> Crane 05 West (X=204) (18m sky gap, +0.8m climb!)
	District07Dressing.spawn_crane_swing_anchor(_props_root, "SwingAnchor_Berth04_05", Vector3(195.0, 24.6, -0.85), _mat_crane_yellow, _beacon_mats)

	# 5. CRANE 05 (Berth 04-05 Mega Ship-to-Shore Crane, X = 204..230, Boom Y = +19.2m, Apex Y = +28.4m — 7 stories high!)
	District07Dressing.spawn_climbable_port_gantry_crane(_world_root, "PortGantryCrane_05", 217.0, 26.0, 19.2, 28.4, mats, handles, false)
	_build_high_crane_sky_boom("Crane05Boom", 204.0, 230.0, 19.2, -0.85, [207.0, 227.0], "CRANE 05 SKY-BOOM")

	# Swing Anchor #5 bridging Crane 05 East (X=230) -> Flagship Crane 06 West (X=248) (18m sky gap!)
	District07Dressing.spawn_crane_swing_anchor(_props_root, "SwingAnchor_Berth05_06", Vector3(239.0, 24.6, -0.85), _mat_crane_yellow, _beacon_mats)

	# 6. FLAGSHIP CRANE 06 (Berth 05 Double-Span Crane, X = 248..304, Boom Y = +18.2m, Apex Y = +27.6m!)
	# Split into West Boom (248..270) & East Boom (284..304) with thrilling central 14m sky-gap!
	District07Dressing.spawn_climbable_port_gantry_crane(_world_root, "PortGantryCrane_06", 276.0, 56.0, 18.2, 27.6, mats, handles, true)
	_build_high_crane_sky_boom("Crane06BoomW", 248.0, 270.0, 18.2, -0.85, [251.0], "CRANE 06 WEST SKY-BOOM", 249.5)
	_build_high_crane_sky_boom("Crane06BoomE", 284.0, 304.0, 18.2, -0.85, [301.0], "CRANE 06 EAST SKY-BOOM")

	# Swing Anchor #6 spanning Crane 06's central 14m aerial gap!
	District07Dressing.spawn_crane_swing_anchor(_props_root, "SwingAnchor_HeavyLift_Mid", Vector3(277.0, 23.6, -0.85), _mat_crane_yellow, _beacon_mats)
	# Swing Anchor #7 launching off Crane 06 East (X=304) overlooking the Pierhead Boss Arena!
	District07Dressing.spawn_crane_swing_anchor(_props_root, "SwingAnchor_ArenaEntry", Vector3(312.5, 22.8, -0.85), _mat_crane_yellow, _beacon_mats)

	# Lower Container-Yard Quick-Swing Anchors (Y = +11.0m..+11.5m) over Berth 02-03 for stylish container-deck & crane mid-deck swings!
	District07Dressing.spawn_crane_swing_anchor(_props_root, "SwingAnchor_Yard_Berth02", Vector3(83.5, 11.0, -0.85), _mat_crane_yellow, _beacon_mats)
	District07Dressing.spawn_crane_swing_anchor(_props_root, "SwingAnchor_Yard_Berth03", Vector3(126.5, 11.5, -0.85), _mat_crane_yellow, _beacon_mats)


# ==============================================================================
# BUSTLING LIVED-IN PIER CORRIDOR VIGNETTES (X = 0..+365, ZERO PATH BLOCKING!)
# ==============================================================================

func _populate_bustling_pier_corridor_vignettes() -> void:
	## Eliminates every empty stretch along the 370m harbor main path with grounded maritime storytelling
	## vignettes every 6m-10m (strictly Z <= -2.18 rear curb OR low Y <= 0.76m on Z = +1.78..+2.50 front edge):
	##  - Wrapped timber cargo pallets, blue/orange fish & maritime crates with coiled fishing nets
	##  - Striped orange-white traffic cones & folding hazard barricades
	##  - Wheeled yellow mechanic tool carts, welding gas cylinder cages, stacked rubber pier fenders
	##  - Glowing Port Vessel Departure/Arrival Boards, coffee/drink kiosks & halogen work-light tripods
	##  - Fluttering fabric windsocks & maritime warning flags on pier poles & crane booms
	##  - Perched animated 3D seagulls on bollards, container corners & crane railings
	##  - Rising drainage/exhaust steam wisps, sunlit sea-mist motes & 6 extra grounded ambient Harbor NPCs!
	var vig_root := Node3D.new()
	vig_root.name = "BustlingPierCorridorVignettes"
	vig_root.add_to_group("d07_pier_vignettes")
	_world_root.add_child(vig_root)

	# 1. Glowing Digital Port Vessel Departure/Arrival Boards at Berth 01, Berth 03 & Berth 05 Pierhead
	District07Dressing.spawn_port_vessel_schedule_board(vig_root, "VesselBoard_Berth01", Vector3(8.2, SIDEWALK_Y, -3.05), "PORT SECTOR 07 // BERTH 01-03")
	District07Dressing.spawn_port_vessel_schedule_board(vig_root, "VesselBoard_Berth03", Vector3(158.0, SIDEWALK_Y, -3.10), "PORT HARBOR // VESSEL TRAFFIC")
	District07Dressing.spawn_port_vessel_schedule_board(vig_root, "VesselBoard_Berth05", Vector3(329.5, SIDEWALK_Y, -3.10), "PIERHEAD 05 // ARRIVALS & LIFT")

	# 2. Additional Dockside Drink/Coffee Vending Kiosks along mid/east berths
	District07Dressing.spawn_vending_machine(vig_root, "DockCoffeeKiosk_55", Vector3(55.5, SIDEWALK_Y, -3.12), Color("#ffae4a"), "DOCK-BREW")
	District07Dressing.spawn_vending_machine(vig_root, "DockCoffeeKiosk_179", Vector3(179.0, SIDEWALK_Y, -3.15), Color("#58e2f0"), "SEA-VEND")
	District07Dressing.spawn_vending_machine(vig_root, "DockCoffeeKiosk_266", Vector3(265.2, SIDEWALK_Y, -3.12), Color("#ffba54"), "SHIFT-CAF")

	# 3. Continuous 6m-10m Rear Curb Maritime Vignettes (Z = -2.35 .. -3.25) across X = +4 .. +364
	var rear_vignettes := [
		{"x": 4.2,   "kind": "fish",      "yaw": 12.0},
		{"x": 13.8,  "kind": "cones",     "yaw": -8.0},
		{"x": 27.6,  "kind": "cart",      "yaw": 16.0},
		{"x": 35.0,  "kind": "pallet",    "yaw": -6.0, "col": Color("#2e5064")},
		{"x": 41.2,  "kind": "gas",       "yaw": 8.0},
		{"x": 49.4,  "kind": "tripod",    "yaw": -18.0},
		{"x": 57.0,  "kind": "fish",      "yaw": -14.0},
		{"x": 63.5,  "kind": "fenders",   "yaw": 6.0},
		{"x": 76.5,  "kind": "pallet",    "yaw": 11.0, "col": Color("#42583c")},
		{"x": 83.2,  "kind": "cones",     "yaw": 5.0},
		{"x": 96.5,  "kind": "fish",      "yaw": -10.0},
		{"x": 120.2, "kind": "cart",      "yaw": -15.0},
		{"x": 122.4, "kind": "gas",       "yaw": -6.0},
		{"x": 130.0, "kind": "pallet",    "yaw": 7.0,  "col": Color("#6a4628")},
		{"x": 138.2, "kind": "cones",     "yaw": -12.0},
		{"x": 148.5, "kind": "fish",      "yaw": 15.0},
		{"x": 161.5, "kind": "fenders",   "yaw": -8.0},
		{"x": 172.0, "kind": "pallet",    "yaw": 9.0,  "col": Color("#2e5064")},
		{"x": 182.2, "kind": "tripod",    "yaw": 12.0},
		{"x": 189.0, "kind": "cones",     "yaw": 6.0},
		{"x": 197.5, "kind": "cart",      "yaw": -10.0},
		{"x": 204.5, "kind": "gas",       "yaw": 14.0},
		{"x": 212.5, "kind": "pallet",    "yaw": -7.0, "col": Color("#445a40")},
		{"x": 222.5, "kind": "fish",      "yaw": 10.0},
		{"x": 230.5, "kind": "tripod",    "yaw": -16.0},
		{"x": 236.5, "kind": "fenders",   "yaw": 5.0},
		{"x": 247.5, "kind": "cart",      "yaw": 18.0},
		{"x": 258.2, "kind": "gas",       "yaw": -9.0},
		{"x": 268.2, "kind": "pallet",    "yaw": 12.0, "col": Color("#664428")},
		{"x": 274.5, "kind": "cones",     "yaw": -5.0},
		{"x": 284.5, "kind": "tripod",    "yaw": 16.0},
		{"x": 294.5, "kind": "fish",      "yaw": -12.0},
		{"x": 302.5, "kind": "cart",      "yaw": 11.0},
		{"x": 310.0, "kind": "pallet",    "yaw": -8.0, "col": Color("#2d4e62")},
		{"x": 322.2, "kind": "gas",       "yaw": 6.0},
		{"x": 333.0, "kind": "fish",      "yaw": 14.0},
		{"x": 343.5, "kind": "tripod",    "yaw": -12.0},
		{"x": 354.0, "kind": "pallet",    "yaw": 8.0,  "col": Color("#3c5644")},
		{"x": 363.2, "kind": "cones",     "yaw": -10.0},
	]
	for vi in range(rear_vignettes.size()):
		var rv: Dictionary = rear_vignettes[vi]
		var vx := float(rv["x"])
		var vyaw := float(rv["yaw"])
		var kind := str(rv["kind"])
		match kind:
			"pallet":
				District07Dressing.spawn_wrapped_cargo_pallet_stack(vig_root, "RearPallet_%d" % vi, Vector3(vx, SIDEWALK_Y, -2.78), vyaw, rv.get("col", Color("#345468")) as Color)
			"fish":
				District07Dressing.spawn_maritime_fish_crates_and_nets(vig_root, "RearFishCrates_%d" % vi, Vector3(vx, SIDEWALK_Y, -2.62), vyaw)
			"cones":
				District07Dressing.spawn_traffic_cones_and_barricade(vig_root, "RearBarricade_%d" % vi, Vector3(vx, SIDEWALK_Y, -2.26), true, vyaw)
			"cart":
				District07Dressing.spawn_wheeled_tool_cart(vig_root, "RearToolCart_%d" % vi, Vector3(vx, SIDEWALK_Y, -2.52), vyaw)
			"gas":
				District07Dressing.spawn_welding_gas_cylinder_cage(vig_root, "RearGasCage_%d" % vi, Vector3(vx, SIDEWALK_Y, -2.66), vyaw)
			"tripod":
				District07Dressing.spawn_halogen_work_light_tripod(vig_root, "RearWorkTripod_%d" % vi, Vector3(vx, SIDEWALK_Y, -2.42), vyaw, (vi % 2 == 0))
			"fenders":
				District07Dressing.spawn_stacked_pier_fenders(vig_root, "RearPierFenders_%d" % vi, Vector3(vx, SIDEWALK_Y, -2.72), vyaw)

	# Crisp grey steel quay safety railings with red-and-white life-ring buoys along wide open harbor stretches!
	for rx: float in [28.0, 34.0, 60.5, 79.0, 96.5, 160.0, 169.5, 226.0, 264.5, 280.0, 332.0, 341.0]:
		District07Dressing.spawn_quay_safety_railing(vig_root, "OpenQuayRail_%d" % int(rx), Vector3(rx, SIDEWALK_Y, -2.24), 3.4, (int(rx) % 2 == 0))

	# 4. Low-Profile Foreground Curb Edge Accents (strictly Y <= 0.70m, keeping Hero Shot 1 X=98..116 crisp & uncluttered!)
	var fg_idx := 0
	for fgx in range(8, 368, 22):
		if fgx >= 96 and fgx <= 118:
			fg_idx += 1
			continue
		var fx := float(fgx)
		match fg_idx % 3:
			0:
				District07Dressing.spawn_traffic_cones_and_barricade(vig_root, "FrontCones_%d" % fgx, Vector3(fx, 0.0, 1.98), (fg_idx % 6 == 0), 8.0)
			1:
				District07Dressing.spawn_stacked_pier_fenders(vig_root, "FrontFenders_%d" % fgx, Vector3(fx, 0.0, 2.08), -6.0)
			_:
				District07Dressing.spawn_maritime_fish_crates_and_nets(vig_root, "FrontFishCrates_%d" % fgx, Vector3(fx, 0.0, 2.04), 12.0)
		fg_idx += 1

	# 5. Fluttering Fabric Windsocks & Weathered Maritime Warning Flags on Pier Poles & High Crane Booms!
	var flag_specs := [
		{"pos": Vector3(11.5,  SIDEWALK_Y, -5.20), "sock": true,  "col": Color("#ef501e"), "h": 4.8, "ph": 0.2},
		{"pos": Vector3(59.0,  SIDEWALK_Y, -5.20), "sock": false, "col": Color("#e0981c"), "h": 4.6, "ph": 1.1},
		{"pos": Vector3(121.5, SIDEWALK_Y, -5.20), "sock": true,  "col": Color("#ef501e"), "h": 4.9, "ph": 2.3},
		{"pos": Vector3(174.0, SIDEWALK_Y, -5.20), "sock": false, "col": Color("#c83228"), "h": 4.7, "ph": 3.5},
		{"pos": Vector3(238.0, SIDEWALK_Y, -5.20), "sock": true,  "col": Color("#ef501e"), "h": 4.9, "ph": 4.4},
		{"pos": Vector3(316.0, SIDEWALK_Y, -5.20), "sock": true,  "col": Color("#ef501e"), "h": 5.0, "ph": 5.2},
		{"pos": Vector3(366.5, SIDEWALK_Y, -5.20), "sock": false, "col": Color("#2a84a8"), "h": 4.6, "ph": 6.1},
		# High crane boom apex windsocks/pennants fluttering dramatically in the high-altitude sunrise breeze!
		{"pos": Vector3(47.0,  16.6, -2.05), "sock": true,  "col": Color("#ef501e"), "h": 3.2, "ph": 0.8},
		{"pos": Vector3(87.0,  17.6, -2.05), "sock": false, "col": Color("#e6a220"), "h": 3.0, "ph": 2.0},
		{"pos": Vector3(173.0, 18.4, -2.05), "sock": true,  "col": Color("#ef501e"), "h": 3.2, "ph": 3.4},
		{"pos": Vector3(276.0, 18.2, -2.05), "sock": true,  "col": Color("#ef501e"), "h": 3.2, "ph": 4.8},
	]
	for fli in range(flag_specs.size()):
		var fs: Dictionary = flag_specs[fli]
		District07Dressing.spawn_fluttering_windsock_or_flag(
			vig_root,
			"HarborWindFlag_%d" % fli,
			fs["pos"] as Vector3,
			bool(fs["sock"]),
			fs["col"] as Color,
			float(fs["h"]),
			float(fs["ph"])
		)

	# 6. Eight Perched Animated 3D Seagulls on Dockside Bollards, Container Corners & Crane Railings!
	var perched_specs := [
		{"pos": Vector3(12.0,  SIDEWALK_Y + 0.68, -5.36), "yaw": 24.0},   # Bollard near Berth 01
		{"pos": Vector3(44.2,  SIDEWALK_Y + 2.64, -3.12), "yaw": -18.0},  # Berth 01 Container corner
		{"pos": Vector3(89.0,  SIDEWALK_Y + 0.68, -5.36), "yaw": 12.0},   # Bollard near Nyx's booth
		{"pos": Vector3(132.5, SIDEWALK_Y + 5.28, -3.28), "yaw": -32.0},  # Berth 03 Container roof corner
		{"pos": Vector3(177.0, SIDEWALK_Y + 0.68, -5.36), "yaw": 36.0},   # Bollard near Berth 04
		{"pos": Vector3(233.5, SIDEWALK_Y + 5.28, -3.28), "yaw": -14.0},  # Berth 04 Container corner
		{"pos": Vector3(52.5,  17.64, -1.78),             "yaw": 42.0},   # Crane 01 high boom railing
		{"pos": Vector3(169.5, 19.44, -1.78),             "yaw": -28.0},  # Crane 04 high boom railing
	]
	for pi in range(perched_specs.size()):
		var ps: Dictionary = perched_specs[pi]
		District07Dressing.spawn_perched_3d_seagull(
			vig_root,
			"PerchedSeagull_%d" % pi,
			ps["pos"] as Vector3,
			float(ps["yaw"]),
			_perched_seagulls,
			float(pi) * 1.15
		)

	# 7. Bustling Grounded Animated Harbor Crew (16 Dockworkers, Crane Signalmen, Tallymen & Sailors along the Pier!)
	# All strictly non-blocking on rear apron Z = -2.48..-2.62, pixel-crisp HD-2D style matching Vex & Kairo!
	_spawn_bg_citizen(Vector3(18.6,  SIDEWALK_Y, -2.54), 0, false, {"axis": "idle", "flip_h": true,  "warm_lit": true, "archetype": "d07_npc_dockworker"})
	_spawn_bg_citizen(Vector3(28.5,  SIDEWALK_Y, -2.52), 1, false, {"axis": "x", "span": 3.0, "speed": 0.92, "phase": 0.2, "warm_lit": true, "archetype": "d07_npc_dockworker"})
	_spawn_bg_citizen(Vector3(34.2,  SIDEWALK_Y, -2.56), 2, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_mechanic"})
	_spawn_bg_citizen(Vector3(56.2,  SIDEWALK_Y, -2.58), 1, false, {"axis": "x", "span": 2.4, "speed": 0.84, "phase": 0.5, "warm_lit": true, "archetype": "d07_npc_crane_tech"})
	_spawn_bg_citizen(Vector3(81.5,  SIDEWALK_Y, -2.54), 0, false, {"axis": "idle", "flip_h": true,  "warm_lit": true, "archetype": "d07_npc_dockworker"})
	_spawn_bg_citizen(Vector3(103.5, SIDEWALK_Y, -2.52), 3, false, {"axis": "x", "span": 3.2, "speed": 0.96, "phase": 1.1, "warm_lit": true, "archetype": "d07_npc_dockworker"})
	_spawn_bg_citizen(Vector3(111.5, SIDEWALK_Y, -2.56), 1, false, {"axis": "idle", "flip_h": true,  "warm_lit": true, "archetype": "d07_npc_crane_tech"})
	_spawn_bg_citizen(Vector3(156.5, SIDEWALK_Y, -2.56), 2, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_sailor"})
	_spawn_bg_citizen(Vector3(163.5, SIDEWALK_Y, -2.52), 0, false, {"axis": "x", "span": 2.8, "speed": 0.88, "phase": 1.7, "warm_lit": true, "archetype": "d07_npc_customs_broker"})
	_spawn_bg_citizen(Vector3(203.0, SIDEWALK_Y, -2.56), 3, false, {"axis": "x", "span": 2.6, "speed": 0.86, "phase": 2.1, "warm_lit": true, "archetype": "d07_npc_dockworker"})
	_spawn_bg_citizen(Vector3(232.0, SIDEWALK_Y, -2.52), 0, false, {"axis": "x", "span": 3.4, "speed": 0.94, "phase": 0.9, "warm_lit": true, "archetype": "d07_npc_dockworker"})
	_spawn_bg_citizen(Vector3(241.5, SIDEWALK_Y, -2.56), 1, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_crane_tech"})
	_spawn_bg_citizen(Vector3(242.8, SIDEWALK_Y, -2.56), 2, false, {"axis": "idle", "flip_h": true,  "warm_lit": true, "archetype": "d07_npc_sailor"})
	_spawn_bg_citizen(Vector3(266.8, SIDEWALK_Y, -2.56), 0, false, {"axis": "idle", "flip_h": true,  "warm_lit": true, "archetype": "d07_npc_crane_tech"})
	_spawn_bg_citizen(Vector3(282.5, SIDEWALK_Y, -2.52), 3, false, {"axis": "x", "span": 2.8, "speed": 0.84, "phase": 2.7, "warm_lit": true, "archetype": "d07_npc_dockworker"})
	_spawn_bg_citizen(Vector3(330.8, SIDEWALK_Y, -2.56), 2, false, {"axis": "x", "span": 2.6, "speed": 0.82, "phase": 3.4, "warm_lit": true, "archetype": "d07_npc_sailor"})
	_spawn_bg_citizen(Vector3(339.5, SIDEWALK_Y, -2.54), 1, false, {"axis": "idle", "flip_h": true,  "warm_lit": true, "archetype": "d07_npc_customs_broker"})

	# 8. Subtle Translucent Steam Wisps rising gently ONLY from recessed storm grates + Floating Sunlit Sea-Mist Motes!
	for gx in [24.0, 84.0, 174.0, 274.0, 358.0]:
		_spawn_steam_vent(Vector3(float(gx), 0.04, 1.70))
	# Floating sunlit morning sea-mist motes across the pier
	for mx in [32.0, 118.0, 210.0, 315.0]:
		District07Dressing.spawn_sunlit_sea_mist_motes(vig_root, "SunlitSeaMotes_%d" % int(mx), Vector3(float(mx), 2.4, -1.8), 78.0)


func _build_illuminated_spire_lift_a3_terminal() -> void:
	## Detailed Heavy-Steel Coastal Transit Tower for SPIRE LIFT A3 // MARITIME TERMINAL (X = 371..384):
	## Concrete platform base, dark-steel I-beam structural tower frame with diagonal X-bracing,
	## sloped corrugated-steel overhead weather canopy with steel rafters & warm caged bulkhead lamps,
	## recessed twin heavy steel elevator doors, glowing status panel, ZERO-TRUNCATION sign,
	## perimeter safety railings & cast-iron moored harbor bollards framing the pierhead!
	var lift_root := Node3D.new()
	lift_root.name = "SpireLiftA3TerminalStructure"
	lift_root.add_to_group("d07_spire_lift_structure")
	_world_root.add_child(lift_root)

	var steel_frame := _mat_dark_steel
	var titanium_trim := District07Dressing.make_harbor_crane_metal_mat(Color("#465462"), 0.0, 1.0)
	var corr_wall := District07Dressing.make_harbor_container_mat(Color("#2d3c4a"), false, false, 0.24)
	var corr_roof := District07Dressing.make_harbor_container_mat(Color("#36424d"), true, false, 0.34)
	var door_steel := District07Dressing.make_harbor_container_mat(Color("#3e4d5c"), false, false, 0.18)
	var amber_rail_mat := _make_emissive_mat(Color("#ffd47c"), Color("#ff9c38"), 1.65)
	var cyan_guide_mat := _make_emissive_mat(Color("#8cf6ff"), Color("#42dcf2"), 1.55)

	var glass_mat := StandardMaterial3D.new()
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.albedo_color = Color(0.18, 0.32, 0.42, 0.44)
	glass_mat.roughness = 0.08
	glass_mat.metallic = 0.62

	var qm := get_node_or_null("/root/QuestManager")
	var unlocked := GameState.varken_defeated or (qm != null and (bool(qm.get("act2_completed")) or bool(qm.call("is_quest_completed", "act2_03_lazarus_substation")) or bool(qm.get("has_spire_cipher"))))
	var seal_col := Color("#43f08c") if unlocked else Color("#ff4256")
	_spire_lift_seal_mat = _make_emissive_mat(seal_col.lightened(0.15), seal_col, 2.05)
	_beacon_mats.append(_spire_lift_seal_mat)

	var sx := 378.2
	var sz := -3.85

	# 1. Heavy Concrete034 Stepped Transit Platform Base & Safety Coping
	_create_visual_box("LiftConcreteBase", Vector3(11.8, 0.36, 4.2), Vector3(sx - 0.6, 0.18, -3.55), _mat_quay_wall, lift_root)
	_create_visual_box("LiftCopingEdge", Vector3(11.9, 0.14, 0.26), Vector3(sx - 0.6, 0.34, -1.52), _mat_crane_hazard, lift_root)

	# 2. Heavy Dark-Steel I-Beam Transit Tower Frame with Horizontal Girders & Diagonal X-Bracing (Y = 0..22m)
	for ox: float in [-3.1, 3.1]:
		for oz: float in [-1.55, 1.55]:
			_create_visual_box("ShaftIBeam_%d_%d" % [int(ox * 10), int(oz * 10)], Vector3(0.46, 22.0, 0.46), Vector3(sx + ox, 11.0, sz + oz), steel_frame, lift_root)
		var rail := _create_visual_box("ShaftGuideRail_%d" % int(ox * 10), Vector3(0.10, 20.4, 0.10), Vector3(sx + ox * 0.84, 10.6, sz + 1.44), amber_rail_mat if ox < 0.0 else cyan_guide_mat, lift_root)
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for bay_i in range(6):
		var y0 := 3.6 + float(bay_i) * 3.1
		var ym := y0 - 1.55
		_create_visual_box("ShaftGirderF_%d" % bay_i, Vector3(6.6, 0.28, 0.32), Vector3(sx, y0, sz + 1.55), titanium_trim, lift_root)
		_create_visual_box("ShaftGirderB_%d" % bay_i, Vector3(6.6, 0.28, 0.32), Vector3(sx, y0, sz - 1.55), titanium_trim, lift_root)
		for side_x: float in [-3.1, 3.1]:
			_create_visual_box("ShaftSideGirder_%d_%d" % [bay_i, int(side_x)], Vector3(0.28, 0.26, 3.2), Vector3(sx + side_x, y0, sz), titanium_trim, lift_root)
			if bay_i >= 1:
				var sx1 := _create_visual_box("ShaftSideXA_%d_%d" % [bay_i, int(side_x)], Vector3(0.12, 0.12, 4.1), Vector3(sx + side_x, ym, sz), steel_frame, lift_root)
				sx1.rotation_degrees.x = 44.0
				var sx2 := _create_visual_box("ShaftSideXB_%d_%d" % [bay_i, int(side_x)], Vector3(0.12, 0.12, 4.1), Vector3(sx + side_x, ym, sz), steel_frame, lift_root)
				sx2.rotation_degrees.x = -44.0
		# Rear solid corrugated steel shear wall + upper dark-tinted glass elevator shaft bays
		if bay_i >= 1:
			var front_g := _create_visual_box("ShaftGlassBay_%d" % bay_i, Vector3(5.6, 2.75, 0.06), Vector3(sx, ym, sz + 1.44), glass_mat, lift_root)
			front_g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Front corner gusset braces giving unmistakable heavy-steel architectural detail!
			var bx1 := _create_visual_box("ShaftFrontX1_%d" % bay_i, Vector3(6.4, 0.12, 0.10), Vector3(sx, ym, sz + 1.56), steel_frame, lift_root)
			bx1.rotation_degrees.z = 26.0
			var bx2 := _create_visual_box("ShaftFrontX2_%d" % bay_i, Vector3(6.4, 0.12, 0.10), Vector3(sx, ym, sz + 1.56), steel_frame, lift_root)
			bx2.rotation_degrees.z = -26.0
	_create_visual_box("ShaftRearCorrugated", Vector3(6.2, 22.0, 0.24), Vector3(sx, 11.0, sz - 1.48), corr_wall, lift_root)
	_create_visual_box("ShaftCrownHouse", Vector3(6.8, 1.45, 3.6), Vector3(sx, 22.6, sz), titanium_trim, lift_root)

	# 3. Ground-Level Heavy Industrial Recessed Elevator Vestibule & Twin Steel Blast Doors!
	_create_visual_box("VestibuleSurroundL", Vector3(1.55, 3.9, 0.55), Vector3(sx - 2.35, 2.30, sz + 1.45), corr_wall, lift_root)
	_create_visual_box("VestibuleSurroundR", Vector3(1.55, 3.9, 0.55), Vector3(sx + 2.35, 2.30, sz + 1.45), corr_wall, lift_root)
	_create_visual_box("VestibuleHeader", Vector3(6.3, 0.62, 0.62), Vector3(sx, 4.18, sz + 1.48), titanium_trim, lift_root)
	_create_visual_box("VestibuleHazardTrim", Vector3(5.6, 0.16, 0.66), Vector3(sx, 3.86, sz + 1.50), _mat_crane_hazard, lift_root)
	# Twin Recessed Steel Elevator Doors with central seam & glowing status strip
	_create_visual_box("LiftDoorLeft", Vector3(1.42, 3.42, 0.14), Vector3(sx - 0.74, 2.08, sz + 1.32), door_steel, lift_root)
	_create_visual_box("LiftDoorRight", Vector3(1.42, 3.42, 0.14), Vector3(sx + 0.74, 2.08, sz + 1.32), door_steel, lift_root)
	_create_visual_box("LiftDoorSeam", Vector3(0.06, 3.44, 0.18), Vector3(sx, 2.08, sz + 1.36), steel_frame, lift_root)
	var status_bar := _create_visual_box("LiftDoorStatusBar", Vector3(3.2, 0.16, 0.14), Vector3(sx, 3.92, sz + 1.72), _spire_lift_seal_mat, lift_root)
	status_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Wall-mounted glowing status & access console panel right beside the doors
	_create_visual_box("LiftStatusCabinet", Vector3(0.72, 1.25, 0.22), Vector3(sx - 2.25, 1.72, sz + 1.78), steel_frame, lift_root)
	var status_screen := _create_visual_box("LiftStatusPanel", Vector3(0.54, 0.52, 0.06), Vector3(sx - 2.25, 1.94, sz + 1.90), _spire_lift_seal_mat, lift_root)
	status_screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 4. Sloped Heavy-Steel Overhead Weather Canopy + Non-Truncated "SPIRE LIFT A3 // MARITIME TERMINAL" Sign!
	_create_visual_box("CanopySupportW", Vector3(0.42, 5.4, 0.42), Vector3(372.0, 2.85, -2.25), _mat_crane_yellow, lift_root)
	_create_visual_box("CanopySupportE", Vector3(0.42, 5.4, 0.42), Vector3(383.2, 2.85, -2.25), _mat_crane_yellow, lift_root)
	var canopy_roof := _create_visual_box("CanopyRoofDeck", Vector3(12.2, 0.24, 3.65), Vector3(377.6, 5.85, -2.75), corr_roof, lift_root)
	canopy_roof.rotation_degrees.x = 7.0
	_create_visual_box("CanopyFrontFascia", Vector3(12.3, 0.48, 0.24), Vector3(377.6, 5.58, -1.02), titanium_trim, lift_root)
	for rx_i in range(5):
		var rfx := lerpf(372.4, 382.8, float(rx_i) / 4.0)
		_create_visual_box("CanopyRafter_%d" % rx_i, Vector3(0.16, 0.24, 3.2), Vector3(rfx, 5.42, -2.65), steel_frame, lift_root)
	District07Dressing.spawn_caged_bulkhead_lamp(lift_root, "CanopyLampW", Vector3(374.6, 5.05, -1.85), Color("#ffbe62"), true)
	District07Dressing.spawn_caged_bulkhead_lamp(lift_root, "CanopyLampE", Vector3(380.8, 5.05, -1.85), Color("#ffbe62"), false)

	# Full Non-Truncated Sign: 34 chars * 6px + 28px margin = 236px width!
	_spawn_weathered_sign("Sign_SpireLiftA3", "SPIRE LIFT A3 // MARITIME TERMINAL", Vector3(377.6, 6.28, -0.92), Vector2(7.8, 1.08), Color("#ffbe5c"), Color("#0d1520"), 236)

	# 5. Pierhead Safety Railings, Moored Harbor Bollards & Steel Pier-End Bumper Framing X = 370..384
	District07Dressing.spawn_mooring_bollard(lift_root, "PierheadBollard_W", Vector3(370.2, SIDEWALK_Y, -4.95), true)
	District07Dressing.spawn_mooring_bollard(lift_root, "PierheadBollard_E", Vector3(383.8, SIDEWALK_Y, -4.95), true)
	District07Dressing.spawn_dock_cable_reel(lift_root, "PierheadCableReel", Vector3(370.4, SIDEWALK_Y, -2.95), 0.64, 24.0)
	for bz: float in [-1.85, -0.60, 0.65]:
		_create_visual_box("EastStanchion_%d" % int(bz * 100), Vector3(0.22, 1.32, 0.22), Vector3(384.2, 0.66, bz), _mat_crane_yellow, lift_root)
	_create_visual_box("EastRailTop", Vector3(0.10, 0.08, 2.7), Vector3(384.2, 1.24, -0.6), _mat_crane_yellow, lift_root)
	_create_visual_box("EastRailMid", Vector3(0.08, 0.06, 2.7), Vector3(384.2, 0.68, -0.6), _mat_crane_yellow, lift_root)
	_create_visual_box("EastCurbHazard", Vector3(0.32, 0.22, 2.8), Vector3(384.2, 0.11, -0.6), _mat_crane_hazard, lift_root)

	var lift_key := OmniLight3D.new()
	lift_key.name = "SpireLiftWarmKey"
	lift_key.light_color = Color("#ffc880")
	lift_key.light_energy = 2.2
	lift_key.omni_range = 14.0
	lift_key.light_volumetric_fog_energy = 0.12
	lift_key.position = Vector3(376.8, 4.4, -0.4)
	lift_root.add_child(lift_key)

	_spire_lift_status_light = OmniLight3D.new()
	_spire_lift_status_light.name = "SpireLiftStatusLight"
	_spire_lift_status_light.light_color = seal_col
	_spire_lift_status_light.light_energy = 2.0
	_spire_lift_status_light.omni_range = 10.0
	_spire_lift_status_light.light_volumetric_fog_energy = 0.12
	_spire_lift_status_light.position = Vector3(372.5, 2.8, -0.6)
	lift_root.add_child(_spire_lift_status_light)


# ==============================================================================
# DAWN WORK-LAMPS, HIGH-MAST FLOODLIGHT TOWERS & POWER SUBSTATION FAULTS
# ==============================================================================

func _build_harbor_lights_and_power_grid() -> void:
	# High-mast harbor sodium floodlight towers
	for tx in [20.0, 62.0, 120.0, 156.0, 200.0, 245.0, 308.0, 366.0]:
		District07Dressing.spawn_harbor_floodlight_tower(_world_root, "HarborFloodTower_%d" % int(tx), Vector3(tx, SIDEWALK_Y, -4.95), _mat_crane_hazard, _beacon_mats)

	var fault_specs := [
		{"name": "Fault_Substation1_A", "pos": Vector3(188.5, 4.15, -2.65), "var": "dangling_cable", "ph": 0.1},
		{"name": "Fault_Substation1_B", "pos": Vector3(196.0, 2.55, -2.65), "var": "blown_junction", "ph": 0.6},
		{"name": "Fault_Substation2_A", "pos": Vector3(284.5, 4.10, -2.62), "var": "dangling_cable", "ph": 0.3},
		{"name": "Fault_Substation2_B", "pos": Vector3(292.0, 2.55, -2.65), "var": "blown_junction", "ph": 1.1},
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

	# Warm amber dawn dock lights adding color contrast without washing out sunrise
	for lx in [14.0, 58.0, 108.0, 150.0, 192.0, 236.0, 286.0, 338.0]:
		var l := OmniLight3D.new()
		l.light_color = Color("#ffb45e")
		l.light_energy = 1.25
		l.omni_range = 11.5
		l.light_volumetric_fog_energy = 0.08
		l.position = Vector3(lx, 4.65, -1.05)
		_world_root.add_child(l)
		if int(lx) == 192 or int(lx) == 286:
			_flicker_lights.append(l)


# ==============================================================================
# SUNRISE SEA-MIST ATMOSPHERE & LAYER -1 LOW FOREGROUND HARBOR EDGE
# ==============================================================================

func _build_harbor_sunrise_atmosphere() -> void:
	for sx in [62.0, 156.0, 248.0, 354.0]:
		_spawn_steam_vent(Vector3(sx, SIDEWALK_Y, -2.48))

	# Clean airy coastal morning sea-spray mist wisps hovering softly along the quay water edge (Z = -6.8)
	var mist_col := Color("#cce8f8")
	District07Dressing.spawn_drifting_mist_band(_world_root, "HarborSeaMist_S1", Vector3(24.0, 1.4, -6.8), 58.0, mist_col)
	District07Dressing.spawn_drifting_mist_band(_world_root, "HarborSeaMist_S3", Vector3(198.0, 1.5, -6.8), 76.0, mist_col)
	District07Dressing.spawn_drifting_mist_band(_world_root, "HarborSeaMist_S5", Vector3(348.0, 1.6, -6.8), 64.0, mist_col)

	# Layer -1 Immediate Foreground Harbor Edge (Z = +2.6..+4.1, strictly Y <= 1.02m — ZERO camera occlusion!)
	District07Dressing.build_foreground_parallax_framing(_backdrop_root)


# ==============================================================================
# LAYERS 2-6: SUNRISE OCEAN, SCULPTED SHIPS, BRIDGE, LIGHTHOUSE, ISLANDS & CLOUDS
# ==============================================================================

func _build_ocean_and_ships_vista() -> void:
	District07HarborVista.build_ocean_and_maritime_vista(_backdrop_root, _get_harbor_mat_dict(), _get_anim_handles_dict())


# ==============================================================================
# HELPERS: PROPS, LADDERS, NPCS, ENEMIES, SIGNS, VEHICLES
# ==============================================================================

func _on_catwalk_relay_hacked() -> void:
	if _slum_gate != null and is_instance_valid(_slum_gate):
		_slum_gate.remote_disable()
	GameState.push_notification("YARD SECURITY RELAY OVERRIDDEN — PIER LASER GANTRY DISABLED!")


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

	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color("#16181c")
	wheel_mat.roughness = 0.88
	for wx in [-3.1, -0.8, 1.8, 4.6]:
		for wz in [-1.08, 1.08]:
			_create_cylinder("ConvoyWheel_%d_%d" % [int(wx * 10), int(wz * 10)], 0.56, 0.34, Vector3(wx, -0.85, wz), Vector3(90.0, 0.0, 0.0), wheel_mat, hull_pivot)

	var beacon_mat := _make_emissive_mat(Color("#ff5247"), Color("#ff382e"), 2.0)
	_beacon_mats.append(beacon_mat)
	var beacon := _create_visual_box("ConvoyHazardBeacon", Vector3(0.45, 0.24, 0.45), Vector3(4.2, 0.92, 0.0), beacon_mat, hull_pivot)
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var wreck_light := OmniLight3D.new()
	wreck_light.light_color = Color("#ff8642")
	wreck_light.light_energy = 1.65
	wreck_light.omni_range = 8.0
	wreck_light.light_volumetric_fog_energy = 0.14
	wreck_light.position = Vector3(2.5, 1.8, 1.1)
	convoy.add_child(wreck_light)
	_fire_lights.append(wreck_light)

	if DisplayServer.get_name() != "headless":
		var smoke := VfxFactory.create_steam_particles("fire_smoke")
		smoke.position = Vector3(2.2, 2.0, 0.15)
		convoy.add_child(smoke)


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
	var grate := _create_visual_box("SteamGrate_%d" % int(pos.x), Vector3(0.75, 0.06, 0.50), pos + Vector3(0.0, 0.03, 0.0), _mat_catwalk_grate)
	grate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grate.add_to_group("d07_decorative_props")
	var steam := District07Dressing.create_harbor_steam_wisp("grate_wisp")
	steam.position = pos + Vector3(0.0, 0.08, 0.0)
	_world_root.add_child(steam)


func _spawn_weathered_sign(node_name: String, label: String, pos: Vector3, size_m: Vector2, accent: Color, bg: Color = Color("#0d1520"), width_px: int = 0) -> Node3D:
	var sign_root := Node3D.new()
	sign_root.name = node_name
	sign_root.position = pos
	sign_root.add_to_group("d07_neon_signs")
	sign_root.set_meta("sign_size", size_m)
	sign_root.set_meta("sign_text", label)
	_world_root.add_child(sign_root)

	var cabinet := _create_visual_box("Cabinet", Vector3(size_m.x + 0.12, size_m.y + 0.12, 0.14), Vector3.ZERO, _mat_dark_steel, sign_root)
	cabinet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Guarantee ZERO text truncation on every sign (each glyph is 6px wide at 1x scale + 22px borders/margins)
	var min_fit_w := maxi(112, label.length() * 6 + 22)
	var resolved_w := maxi(width_px, min_fit_w)
	sign_root.set_meta("sign_width_px", resolved_w)
	var face := MeshInstance3D.new()
	face.name = "SignFace"
	var qm := QuadMesh.new()
	qm.size = size_m
	face.mesh = qm
	face.material_override = PixelArtFactory.create_weathered_sign_material(label, accent, bg, resolved_w, 28, 0.85)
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
	if _menu_showcase_mode:
		return null
	var prop := InteractableProp.new()
	_props_root.add_child(prop)
	prop.setup_prop(kind, pos, opts)
	return prop


func _spawn_npc(id: String, npc_name: String, role: String, pos: Vector3, opts: Dictionary = {}) -> NPCContact:
	if _menu_showcase_mode:
		return null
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


func _spawn_enforcer(pos: Vector3, archetype: String = "d07_marauder", title: String = "DOCKYARD RAIDER") -> EnemyEnforcer:
	if _menu_showcase_mode:
		return null
	var en := ENEMY_ENFORCER_SCRIPT.new() as EnemyEnforcer
	en.enemy_archetype = archetype
	en.enemy_title = title
	en.position = pos
	_entities_root.add_child(en)
	en.global_position = pos
	if pos.y >= CONT_DECK_Y - 0.5:
		var is_west_deck := pos.x < 106.0
		var deck_min_x := 74.5 if is_west_deck else 108.5
		var deck_max_x := 103.5 if is_west_deck else 139.5
		en.set_patrol_bounds(deck_min_x, deck_max_x, -1.10, -0.12)
		en.add_to_group("d07_catwalk_enemies")
	return en


func _spawn_drone(pos: Vector3) -> EnemyDrone:
	if _menu_showcase_mode:
		return null
	var dr := ENEMY_DRONE_SCRIPT.new() as EnemyDrone
	dr.enemy_archetype = "d07_industrial_drone"
	dr.enemy_title = "HARBOR WELDER DRONE"
	_entities_root.add_child(dr)
	dr.global_position = pos
	return dr


func _spawn_boss(pos: Vector3, variant_id: String, title: String) -> EnemyBoss:
	if _menu_showcase_mode:
		return null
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
	mat.roughness = 0.42
	return mat


func get_mobile_multimesh_stats() -> Dictionary:
	return _mobile_multimesh_stats.duplicate()


# ==============================================================================
# MOBILE-ONLY MULTIMESH INSTANCING (gl_compatibility CPU DRAW-CALL REDUCTION)
# ==============================================================================

const _D07_METRIC_SCALED_BOX_SHADERS: PackedStringArray = [
	"res://shaders/d07_harbor_crane_metal.gdshader",
	"res://shaders/d07_bridge_steel.gdshader",
	"res://shaders/weathered_wall.gdshader",
	"res://shaders/d07_harbor_concrete.gdshader",
	"res://shaders/d07_harbor_catwalk.gdshader",
]
const _D07_EXACT_MESH_SHADERS: PackedStringArray = [
	"res://shaders/d07_harbor_container.gdshader",
	"res://shaders/d07_ship_hull.gdshader",
]
const _D07_MMI_CHUNK_X: float = 96.0


func _optimize_d07_mobile_multimesh() -> Dictionary:
	## Converts repeated identical static geometry in District 07 into spatially chunked
	## MultiMeshInstance3D batches using the EXACT original Mesh & Material (ZERO shader edits,
	## ZERO vertex-color replacement, ZERO texture corruption).
	## Also batches static children of each bobbing CargoShip into ship-local MultiMeshInstance3D
	## nodes parented directly to that ship so bobbing animation remains 100% identical.
	var anim_roots := _collect_d07_animated_root_ids()
	var ship_roots: Dictionary = {}
	for bs in _bobbing_ships:
		if bs is Dictionary and bs.get("node") is Node3D:
			var sn := bs["node"] as Node3D
			ship_roots[sn.get_instance_id()] = sn

	var animated_mat_ids: Dictionary = {}
	for m in _arc_mats:
		if m != null:
			animated_mat_ids[m.get_instance_id()] = true
	for m in _beacon_mats:
		if m != null:
			animated_mat_ids[m.get_instance_id()] = true
	for m in _amber_beacon_mats:
		if m != null:
			animated_mat_ids[m.get_instance_id()] = true
	for m in _buoy_mats:
		if m != null:
			animated_mat_ids[m.get_instance_id()] = true
	if _spire_lift_seal_mat != null:
		animated_mat_ids[_spire_lift_seal_mat.get_instance_id()] = true

	var before_mi := 0
	var buckets: Dictionary = {} # key -> {mesh, mat, cast_shadow, layers, parent_node, items: Array}
	var unit_boxes: Dictionary = {}
	var unit_cyls: Dictionary = {}
	var unit_sphs: Dictionary = {}

	var builder_inv := global_transform.affine_inverse()
	var ship_inv_cache: Dictionary = {}
	for sid in ship_roots.keys():
		ship_inv_cache[sid] = (ship_roots[sid] as Node3D).global_transform.affine_inverse()

	var stack: Array = [[self, false, 0]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var is_anim: bool = item[1]
		var ship_id: int = item[2]
		var nid := n.get_instance_id()

		if ship_roots.has(nid):
			ship_id = nid
		elif anim_roots.has(nid) or n is InteractableProp:
			is_anim = true

		if n is MeshInstance3D:
			before_mi += 1
			var mi := n as MeshInstance3D
			if not is_anim and _is_d07_multimesh_candidate(mi):
				var entry := _classify_d07_multimesh_entry(
					mi,
					ship_id,
					ship_roots,
					builder_inv,
					ship_inv_cache,
					animated_mat_ids,
					unit_boxes,
					unit_cyls,
					unit_sphs
				)
				if not entry.is_empty():
					var bkey: String = str(entry["key"])
					if not buckets.has(bkey):
						buckets[bkey] = {
							"mesh": entry["mesh"],
							"mat": entry["mat"],
							"cast_shadow": mi.cast_shadow,
							"layers": mi.layers,
							"gi_mode": mi.gi_mode,
							"parent_node": entry["parent_node"],
							"items": [],
						}
					(buckets[bkey]["items"] as Array).append({
						"mi": mi,
						"xform": entry["xform"],
					})

		for child in n.get_children():
			stack.append([child, is_anim, ship_id])

	var mmi_root := Node3D.new()
	mmi_root.name = "D07MobileMultiMeshes"
	add_child(mmi_root)

	var mmi_created := 0
	var meshes_instanced := 0
	var to_cleanup: Array[MeshInstance3D] = []

	for bkey in buckets.keys():
		var b: Dictionary = buckets[bkey]
		var items: Array = b["items"]
		if items.size() < 2:
			continue

		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = b["mesh"] as Mesh
		mm.instance_count = items.size()
		for i in range(items.size()):
			var it: Dictionary = items[i]
			mm.set_instance_transform(i, it["xform"] as Transform3D)
			to_cleanup.append(it["mi"] as MeshInstance3D)

		var mmi := MultiMeshInstance3D.new()
		mmi.name = "D07MMI_%d" % mmi_created
		mmi.multimesh = mm
		mmi.material_override = b["mat"] as Material
		mmi.cast_shadow = int(b["cast_shadow"]) as GeometryInstance3D.ShadowCastingSetting
		mmi.layers = int(b["layers"])
		mmi.gi_mode = int(b["gi_mode"]) as GeometryInstance3D.GIMode

		var target_parent := b["parent_node"] as Node3D
		if target_parent == null:
			target_parent = mmi_root
		target_parent.add_child(mmi)

		mmi_created += 1
		meshes_instanced += items.size()

	# Clean up converted MeshInstance3D nodes safely (deepest children first so parents with
	# converted children can also be freed; any node still holding unbatched children keeps its node
	# with mesh = null so children remain visible and attached).
	to_cleanup.sort_custom(func(a: MeshInstance3D, b: MeshInstance3D) -> bool:
		return a.get_path().get_name_count() > b.get_path().get_name_count()
	)
	var freed_count := 0
	for mi in to_cleanup:
		if not is_instance_valid(mi):
			continue
		if mi.get_child_count() == 0 and mi.get_parent() != null:
			mi.get_parent().remove_child(mi)
			mi.queue_free()
			freed_count += 1
		else:
			mi.mesh = null

	var after_mi := before_mi - freed_count
	return {
		"before_mesh_instances": before_mi,
		"after_mesh_instances": after_mi,
		"multimesh_nodes": mmi_created,
		"meshes_instanced": meshes_instanced,
		"nodes_freed": freed_count,
	}


func _collect_d07_animated_root_ids() -> Dictionary:
	var ids: Dictionary = {}
	if _entities_root != null:
		ids[_entities_root.get_instance_id()] = true
	for n in _spinning_fans:
		if n != null:
			ids[n.get_instance_id()] = true
	for n in _radars:
		if n != null:
			ids[n.get_instance_id()] = true
	for n in _lighthouse_pivots:
		if n != null:
			ids[n.get_instance_id()] = true
	for n in _arc_filaments:
		if n != null:
			ids[n.get_instance_id()] = true
	for arr in [
		_electrical_faults,
		_welder_bays,
		_swinging_hooks,
		_steam_valves,
		_moving_vessels,
		_bridge_traffic,
		_drifting_clouds,
		_buoys,
		_seagulls,
		_perched_seagulls,
		_air_traffic,
		_schedule_board_rows,
	]:
		for d in arr:
			if d is Dictionary:
				for v in (d as Dictionary).values():
					if v is Node:
						ids[(v as Node).get_instance_id()] = true
	return ids


func _is_d07_multimesh_candidate(mi: MeshInstance3D) -> bool:
	if not mi.visible or mi.mesh == null or mi.material_override == null:
		return false
	if mi.is_in_group("d07_schedule_board_rows") or mi.is_in_group("d07_front_quay_wall"):
		return false
	if mi.global_transform.basis.determinant() <= 0.00001:
		return false
	return mi.mesh is BoxMesh or mi.mesh is CylinderMesh or mi.mesh is SphereMesh


func _classify_d07_multimesh_entry(
	mi: MeshInstance3D,
	ship_id: int,
	ship_roots: Dictionary,
	builder_inv: Transform3D,
	ship_inv_cache: Dictionary,
	animated_mat_ids: Dictionary,
	unit_boxes: Dictionary,
	unit_cyls: Dictionary,
	unit_sphs: Dictionary
) -> Dictionary:
	var mat := mi.material_override
	var m := mi.mesh
	var base_xform: Transform3D = (
		(ship_inv_cache[ship_id] as Transform3D) * mi.global_transform
		if ship_id != 0
		else builder_inv * mi.global_transform
	)
	var parent_node: Node3D = ship_roots[ship_id] as Node3D if ship_id != 0 else null
	var spatial_tag: String = (
		"ship:%d" % ship_id
		if ship_id != 0
		else "cx:%d" % int(floor(mi.global_position.x / _D07_MMI_CHUNK_X))
	)
	var common_suffix := "|%s|cs=%d|ly=%d|gi=%d" % [spatial_tag, mi.cast_shadow, mi.layers, mi.gi_mode]

	# Case 1: Untextured StandardMaterial3D (bolts, drain bars, rungs, railings, pilings, rocks, etc.)
	if mat is StandardMaterial3D:
		var sm := mat as StandardMaterial3D
		if _std_mat_has_any_texture(sm):
			return {}
		var is_anim_mat := animated_mat_ids.has(sm.get_instance_id())
		var mat_key := (
			"StdID:%d" % sm.get_instance_id()
			if is_anim_mat
			else "Std:%s|r=%.2f|m=%.2f|tr=%d|sm=%d|c=%d|e=%d:%s:%.2f" % [
				sm.albedo_color.to_html(true),
				sm.roughness,
				sm.metallic,
				sm.transparency,
				sm.shading_mode,
				sm.cull_mode,
				int(sm.emission_enabled),
				sm.emission.to_html(false) if sm.emission_enabled else "",
				sm.emission_energy_multiplier if sm.emission_enabled else 0.0,
			]
		)
		if m is BoxMesh:
			var bm := m as BoxMesh
			if bm.size.x > 40.0 or bm.subdivide_width > 0 or bm.subdivide_height > 0 or bm.subdivide_depth > 0:
				return {}
			var ub: BoxMesh = unit_boxes.get("unit", null)
			if ub == null:
				ub = BoxMesh.new()
				ub.size = Vector3.ONE
				unit_boxes["unit"] = ub
			var inst_xform := base_xform * Transform3D(Basis.from_scale(bm.size), Vector3.ZERO)
			return {
				"key": "UBox|" + mat_key + common_suffix,
				"mesh": ub,
				"mat": mat,
				"xform": inst_xform,
				"parent_node": parent_node,
			}
		if m is CylinderMesh:
			var cm := m as CylinderMesh
			if is_equal_approx(cm.top_radius, cm.bottom_radius) and cm.rings == 1 and cm.cap_top and cm.cap_bottom:
				var seg_key := cm.radial_segments
				var uc: CylinderMesh = unit_cyls.get(seg_key, null)
				if uc == null:
					uc = CylinderMesh.new()
					uc.top_radius = 1.0
					uc.bottom_radius = 1.0
					uc.height = 1.0
					uc.radial_segments = seg_key
					uc.rings = 1
					unit_cyls[seg_key] = uc
				var r := cm.top_radius
				var inst_xform := base_xform * Transform3D(Basis.from_scale(Vector3(r, cm.height, r)), Vector3.ZERO)
				return {
					"key": "UCyl(%d)|" % seg_key + mat_key + common_suffix,
					"mesh": uc,
					"mat": mat,
					"xform": inst_xform,
					"parent_node": parent_node,
				}
			var ec_key := "ECyl(%.3f,%.3f,%.3f,%d,%d)|" % [cm.top_radius, cm.bottom_radius, cm.height, cm.radial_segments, cm.rings]
			return {
				"key": ec_key + mat_key + common_suffix,
				"mesh": m,
				"mat": mat,
				"xform": base_xform,
				"parent_node": parent_node,
			}
		if m is SphereMesh:
			var spm := m as SphereMesh
			if is_equal_approx(spm.height, spm.radius * 2.0):
				var skey := "%d_%d" % [spm.radial_segments, spm.rings]
				var us: SphereMesh = unit_sphs.get(skey, null)
				if us == null:
					us = SphereMesh.new()
					us.radius = 1.0
					us.height = 2.0
					us.radial_segments = spm.radial_segments
					us.rings = spm.rings
					unit_sphs[skey] = us
				var rad := spm.radius
				var inst_xform := base_xform * Transform3D(Basis.from_scale(Vector3(rad, rad, rad)), Vector3.ZERO)
				return {
					"key": "USph(%s)|" % skey + mat_key + common_suffix,
					"mesh": us,
					"mat": mat,
					"xform": inst_xform,
					"parent_node": parent_node,
				}
		return {}

	# Case 2: Safe D07 ShaderMaterials (exact original ShaderMaterial preserved!)
	if mat is ShaderMaterial:
		var shm := mat as ShaderMaterial
		if shm.shader == null:
			return {}
		var spath := shm.shader.resource_path
		var smat_key := "Shd:%d" % shm.get_instance_id()

		# Shipping containers & ship hull parts: strictly EXACT mesh size (scale = 1,1,1) for 100% identical UVs/stencils!
		if _D07_EXACT_MESH_SHADERS.has(spath):
			if m is BoxMesh:
				var bm := m as BoxMesh
				if bm.size.x > 40.0:
					return {}
				var ekey := "EBox(%.3f,%.3f,%.3f)|" % [bm.size.x, bm.size.y, bm.size.z]
				return {
					"key": ekey + smat_key + common_suffix,
					"mesh": m,
					"mat": mat,
					"xform": base_xform,
					"parent_node": parent_node,
				}
			if m is CylinderMesh:
				var cm := m as CylinderMesh
				var eckey := "ECylEx(%.3f,%.3f,%.3f,%d)|" % [cm.top_radius, cm.bottom_radius, cm.height, cm.radial_segments]
				return {
					"key": eckey + smat_key + common_suffix,
					"mesh": m,
					"mat": mat,
					"xform": base_xform,
					"parent_node": parent_node,
				}
			return {}

		# Metric-scaled world/object-space PBR shaders (crane metal, bridge steel, concrete, catwalk, wall)
		if _D07_METRIC_SCALED_BOX_SHADERS.has(spath):
			if m is BoxMesh:
				var bm := m as BoxMesh
				if bm.size.x > 40.0 or bm.subdivide_width > 0 or bm.subdivide_height > 0 or bm.subdivide_depth > 0:
					return {}
				var ub: BoxMesh = unit_boxes.get("unit", null)
				if ub == null:
					ub = BoxMesh.new()
					ub.size = Vector3.ONE
					unit_boxes["unit"] = ub
				var inst_xform := base_xform * Transform3D(Basis.from_scale(bm.size), Vector3.ZERO)
				return {
					"key": "UBoxShd|" + smat_key + common_suffix,
					"mesh": ub,
					"mat": mat,
					"xform": inst_xform,
					"parent_node": parent_node,
				}
			if m is CylinderMesh:
				var cm := m as CylinderMesh
				var ec_key := "ECylShd(%.3f,%.3f,%.3f,%d)|" % [cm.top_radius, cm.bottom_radius, cm.height, cm.radial_segments]
				return {
					"key": ec_key + smat_key + common_suffix,
					"mesh": m,
					"mat": mat,
					"xform": base_xform,
					"parent_node": parent_node,
				}
	return {}


func _std_mat_has_any_texture(sm: StandardMaterial3D) -> bool:
	return (
		sm.albedo_texture != null
		or sm.normal_texture != null
		or sm.roughness_texture != null
		or sm.metallic_texture != null
		or sm.emission_texture != null
		or sm.ao_texture != null
		or sm.heightmap_texture != null
		or sm.detail_albedo != null
	)
