class_name District07Builder
extends Node3D

## Builds Act 2 standalone map — "PORT SECTOR 07: INDUSTRIAL CONTAINER HARBOR" (~400m, X: -15 .. +385):
##  1. Sub-Zone 1 (X: -15..+60): Berth 01 Metro Pier Terminal, Crane Foreman Rourke (X=+24),
##     Climbable Gantry Crane #1 (Y=+5.4m) & Moored Cargo Vessel MV IRON HORIZON
##  2. Sub-Zone 2 (X: +60..+155): Container Yard & Dockside Market, Broker Nyx (X=+92),
##     Diamond-Plate Container Catwalk (Y=+3.5m), High Crane Boom #2 (Y=+6.8m) & Cruise Liner Vista
##  3. Sub-Zone 3 (X: +155..+245): Berth 03-04 Freight Corridor, Ambush Cargo Convoy,
##     Crane Power Substation #1 (X=+192), Climbable Gantry Cranes #3 (Y=+6.2m) & #4 (Y=+7.4m)
##  4. Sub-Zone 4 (X: +245..+315): Berth 05 Heavy Lift Shipyard, Towering Gantry Crane #5 (Y=+8.4m),
##     Lore Terminal (X=+266) & Crane Power Substation #2 (X=+288)
##  5. Sub-Zone 5 (X: +315..+385): Dockyard Freight Arena (X=+322..+364, EXO-COMMANDER VARKEN)
##     & Illuminated Glass-Framed SPIRE LIFT A3 Dockside Terminal (X=+372)
##  + Layers 2-3 (Z = -6 .. -195): Vast 3D Stormy Dusk Ocean, 3 Detailed Commercial Cargo Ships,
##    2 Illuminated Luxury Cruise Liners, Rotating Breakwater Lighthouse, Buoys & Seagulls!

signal npc_dialogue_requested(npc: Node3D)
signal metro_requested(station_id: String)

const ENEMY_ENFORCER_SCRIPT := preload("res://src/entities/enemies/enemy_enforcer.gd")
const ENEMY_BOSS_SCRIPT := preload("res://src/entities/enemies/enemy_boss.gd")
const ENEMY_DRONE_SCRIPT := preload("res://src/entities/enemies/enemy_drone.gd")
const NPC_CONTACT_SCRIPT := preload("res://src/entities/npcs/npc_contact.gd")
const BG_CITIZEN_SCRIPT := preload("res://src/entities/npcs/background_citizen.gd")
const LADDER_SCRIPT := preload("res://src/world/ladder_3d.gd")

const WORLD_MIN_X: float = -15.0
const WORLD_MAX_X: float = 385.0
const CATWALK_Y: float = 3.5
const SIDEWALK_Y: float = 0.14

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
var _buoys: Array[Dictionary] = []
var _seagulls: Array[Dictionary] = []

var _slum_gate: InteractableProp = null
var _spire_lift_seal_mat: StandardMaterial3D = null
var _spire_lift_status_light: OmniLight3D = null
var _varken_boss: EnemyBoss = null
var _varken_lockout_notified: bool = false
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
	_buoys.clear()
	_seagulls.clear()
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
	_build_subzone_1_berth01_pier()
	_build_subzone_2_container_yard_market()
	_build_subzone_3_freight_corridor()
	_build_subzone_4_heavy_lift_yard()
	_build_subzone_5_dockyard_arena_and_spire_lift()
	_build_harbor_floodlights_and_power_grid()
	_build_harbor_atmosphere()
	_build_ocean_and_ships_vista()
	_register_zone_spawn_markers()

	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_signal("quests_changed") and not qm.is_connected("quests_changed", _on_quests_changed):
		qm.connect("quests_changed", _on_quests_changed)

	return Vector3(-3.0, 0.05, -0.3)


func _init_harbor_pbr_materials() -> void:
	# 1. pier_concrete (Concrete034_1K-JPG)
	_mat_pier_road = District07Dressing.make_harbor_pier_concrete_mat(Color("#5a6672"), 0.70, true, 0.28)
	_mat_pier_apron = District07Dressing.make_harbor_pier_concrete_mat(Color("#4f5b66"), 0.60, true, 0.30)
	_mat_quay_wall = District07Dressing.make_harbor_pier_concrete_mat(Color("#4c5864"), 0.25, false, 0.24)

	# 2. catwalk_grate (DiamondPlate001_1K-JPG)
	_mat_catwalk_grate = District07Dressing.make_harbor_catwalk_mat(Color("#c6d4e0"), 0.85)

	# 3. crane_painted_yellow (PaintedMetal001_1K-JPG)
	_mat_crane_yellow = District07Dressing.make_harbor_crane_metal_mat(Color("#e3a622"), 0.0, 1.1)
	_mat_crane_hazard = District07Dressing.make_harbor_crane_metal_mat(Color("#dfa01c"), 0.92, 0.55)
	_mat_dark_steel = District07Dressing.make_harbor_crane_metal_mat(Color("#3a4652"), 0.0, 1.1)

	# 4. ship_hull_metal (PaintedMetal004_1K-JPG)
	_mat_ship_hull_red = District07Dressing.make_harbor_ship_hull_mat(Color("#8c2a2c"), 0.44, 0.22)
	_mat_ship_hull_navy = District07Dressing.make_harbor_ship_hull_mat(Color("#26405c"), 0.40, 0.20)
	_mat_ship_hull_white = District07Dressing.make_harbor_ship_hull_mat(Color("#d8e1ea"), 0.16, 0.26)

	# 5 & 6. container_corrugated (CorrugatedSteel009) & container_rust (CorrugatedSteel008C)
	_container_mats.clear()
	_container_mats.append(District07Dressing.make_harbor_container_mat(Color("#8c2428"), false, true, 0.24)) # Deep Maritime Crimson
	_container_mats.append(District07Dressing.make_harbor_container_mat(Color("#1f5c63"), false, true, 0.26)) # Oxidized Teal
	_container_mats.append(District07Dressing.make_harbor_container_mat(Color("#203c5c"), false, true, 0.22)) # Weathered Navy
	_container_mats.append(District07Dressing.make_harbor_container_mat(Color("#a84a22"), true,  true, 0.36)) # Cargo Rust-Orange (CorrugatedSteel008C)
	_container_mats.append(District07Dressing.make_harbor_container_mat(Color("#4c5966"), false, true, 0.28)) # Slate Harbor Gray
	_container_mats.append(District07Dressing.make_harbor_container_mat(Color("#9e6f20"), true,  true, 0.32)) # Industrial Ochre (CorrugatedSteel008C)

	# Ocean shader material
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
		"buoys": _buoys,
		"seagulls": _seagulls,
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
			var flick := 0.85 + 0.20 * sin(_fx_time * (10.2 + float(i) * 1.7)) + 0.12 * sin(_fx_time * 18.5 + float(i))
			fl.light_energy = 2.2 * flick

	for i in range(_flicker_lights.size()):
		var sl := _flicker_lights[i]
		if is_instance_valid(sl):
			var w := sin(_fx_time * (6.0 + float(i) * 2.4)) + 0.55 * sin(_fx_time * 17.8 + float(i) * 1.7)
			sl.light_energy = 2.5 if w > -0.72 else 0.72

	for i in range(_arc_lights.size()):
		var al := _arc_lights[i]
		if is_instance_valid(al):
			var pulse := 0.72 + 0.28 * sin(_fx_time * (9.5 + float(i) * 3.1)) + 0.22 * maxf(0.0, sin(_fx_time * 28.0 + float(i) * 2.1))
			al.light_energy = 2.35 * pulse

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
			bmat.emission_energy_multiplier = 2.9 * bp

	for i in range(_spinning_fans.size()):
		var fan := _spinning_fans[i]
		if is_instance_valid(fan):
			fan.rotation.z -= delta * (4.4 + float(i % 3) * 1.35)

	for rad in _radars:
		if is_instance_valid(rad):
			rad.rotation.y += delta * 1.55

	for lp in _lighthouse_pivots:
		if is_instance_valid(lp):
			lp.rotation.y += delta * 0.42

	for i in range(_arc_filaments.size()):
		var fil := _arc_filaments[i]
		if is_instance_valid(fil):
			var trigger := sin(_fx_time * (19.0 + float(i) * 4.3)) + sin(_fx_time * 37.0 + float(i) * 2.1)
			fil.visible = trigger > 0.76

	# Short-Circuiting Electrical Fault Nodes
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
			lt.light_energy = (4.2 + 1.6 * absf(jitter)) if bursting else 0.14
		var was_b := bool(fault.get("was_bursting", false))
		if bursting and not was_b and _crackle_audio_cooldown <= 0.0 and player_pos != Vector3.INF:
			var fpos: Vector3 = fault["world_pos"]
			if absf(player_pos.x - fpos.x) <= 13.5:
				var am := get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("play_sfx"):
					am.call("play_sfx", "hack_pulse", -17.5, 0.14)
				_crackle_audio_cooldown = 3.1
		fault["was_bursting"] = bursting

	# Active Dockside Arc-Welding Repair Bays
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

	# Swinging Suspended Crane Spreaders
	for h_item in _swinging_hooks:
		var piv := h_item["pivot"] as Node3D
		if is_instance_valid(piv):
			piv.rotation_degrees.z = sin(_fx_time * float(h_item["speed"]) + float(h_item["phase"])) * float(h_item["amp_deg"])

	# Intermittent Steam Pressure Valves
	for sv in _steam_valves:
		var em := sv["emitter"] as GPUParticles3D
		if is_instance_valid(em) and not is_headless:
			em.emitting = fposmod(_fx_time + float(sv["phase"]), 5.0) < 2.2

	# Gentle Ocean Swell Bobbing on Moored Ships & Berthed Cruise Liner
	for bs in _bobbing_ships:
		var n := bs["node"] as Node3D
		if is_instance_valid(n):
			var ph := float(bs["phase"])
			var sp := float(bs["speed"])
			n.position.y = float(bs["base_y"]) + sin(_fx_time * sp + ph) * float(bs["amp_y"])
			n.rotation_degrees.x = sin(_fx_time * sp * 0.78 + ph * 1.3) * float(bs["roll_deg"])

	# Slowly Gliding Mid-Channel Freighter & Distant Luxury Cruise Liner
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

	# Bobbing Maritime Channel Buoys
	for b_item in _buoys:
		var bn := b_item["node"] as Node3D
		if is_instance_valid(bn):
			var bph := float(b_item["phase"])
			var bsp := float(b_item["speed"])
			bn.position.y = float(b_item["base_y"]) + sin(_fx_time * bsp + bph) * 0.20
			bn.rotation_degrees.z = sin(_fx_time * bsp * 0.9 + bph) * 6.5

	# Wheeling Pixel-Art Harbor Seagulls
	for sg in _seagulls:
		var gn := sg["node"] as AnimatedSprite3D
		if is_instance_valid(gn):
			var c: Vector3 = sg["center"]
			var ang := _fx_time * float(sg["speed"]) + float(sg["phase"])
			var nx := c.x + cos(ang) * float(sg["rx"])
			var nz := c.z + sin(ang) * float(sg["rz"])
			var ny := c.y + sin(ang * 2.0) * 0.65
			gn.flip_h = (-sin(ang) < 0.0)
			gn.position = Vector3(nx, ny, nz)

	# Remind player if they walk into Boss Arena before cutting both Crane Power Substations
	if not _varken_lockout_notified and not GameState.varken_defeated and _varken_boss == null and player_pos != Vector3.INF and player_pos.x >= 320.0:
		var qm := get_node_or_null("/root/QuestManager")
		if qm != null and qm.has_method("are_d07_siphons_offline") and not bool(qm.call("are_d07_siphons_offline")):
			_varken_lockout_notified = true
			GameState.push_notification("HARBOR LOCKOUT ACTIVE — Sabotage both Crane Power Substations (X=+192 & X=+288) to draw out Varken!")


func _get_player_pos() -> Vector3:
	var tree := get_tree()
	if tree != null:
		var pl := tree.get_first_node_in_group("player") as Node3D
		if pl != null and is_instance_valid(pl):
			return pl.global_position
	return Vector3.INF


# ==============================================================================
# CORE WET CONCRETE QUAY PIER, SEA WALL & 2.5D DEPTH BOUNDS (X = -15 .. +385)
# ==============================================================================

func _build_concrete_quay_and_bounds() -> void:
	# Main walkable wet-concrete container pier (Concrete034 PBR with specular sea-spray puddles!)
	_create_solid_block("D07CrackedConcreteRoad", Vector3(414.0, 0.8, 7.6), Vector3(187.0, -0.4, 0.4), _mat_pier_road)
	# Rear Quay Apron (top surface Y = SIDEWALK_Y = 0.14, Z = -1.95 .. -6.20) right to the ocean drop-off!
	_create_visual_box("D07RearSidewalk", Vector3(416.0, 0.20, 4.30), Vector3(187.0, 0.04, -4.08), _mat_pier_apron)
	_create_visual_box("D07CurbLip", Vector3(416.0, 0.15, 0.24), Vector3(187.0, 0.075, -1.96), _mat_quay_wall)

	# Heavy Concrete Quay Sea Wall dropping down into the ocean waves & surf foam (Z = -6.0 .. -6.35, Y = +0.14 .. -3.8)
	_create_visual_box("D07QuaySeaWall", Vector3(424.0, 4.1, 0.85), Vector3(187.0, -1.92, -5.92), _mat_quay_wall)
	_create_visual_box("D07QuayCopingBeam", Vector3(424.0, 0.28, 0.42), Vector3(187.0, 0.18, -6.12), _mat_crane_hazard)
	# Front wet concrete pier apron below player lane (no overhead occlusion!)
	_create_visual_box("D07FrontApron", Vector3(424.0, 0.8, 7.2), Vector3(187.0, -0.42, 7.4), _mat_pier_apron, _backdrop_root)
	_create_visual_box("D07FrontSeaBeam", Vector3(424.0, 1.4, 0.55), Vector3(187.0, -0.82, 4.25), _mat_dark_steel, _backdrop_root)

	# Cast-Iron Marine Mooring Bollards, Coiled Hawser Ropes & Quay Rubber Ship Fenders along the full 400m sea wall!
	for bx in range(-8, 384, 18):
		var fx := float(bx)
		District07Dressing.spawn_mooring_bollard(_world_root, "QuayBollard_%d" % bx, Vector3(fx, SIDEWALK_Y, -5.58), (bx % 36 == 0))
		District07Dressing.spawn_quay_rubber_fender(_world_root, "QuayFender_%d" % bx, Vector3(fx + 5.0, 0.05, -6.32))

	# Expanded 2.5D depth corridor walls (Y = -1 .. +23 so climbing onto high Y=+8.4m crane booms stays smoothly bounded!)
	var bounds := StaticBody3D.new()
	bounds.name = "D07DepthBounds"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	_world_root.add_child(bounds)
	_add_collider_box(bounds, Vector3(416.0, 24.0, 0.4), Vector3(187.0, 11.0, -2.02))
	_add_collider_box(bounds, Vector3(416.0, 24.0, 0.4), Vector3(187.0, 11.0, 1.25))
	_add_collider_box(bounds, Vector3(1.0, 24.0, 8.0), Vector3(WORLD_MIN_X - 0.5, 11.0, -0.3))
	_add_collider_box(bounds, Vector3(1.0, 24.0, 8.0), Vector3(WORLD_MAX_X + 0.5, 11.0, -0.3))

	# West concrete port bulkhead (strictly Z <= +1.2 so ZERO camera occlusion!)
	_create_visual_box("D07WestEndBulkhead", Vector3(1.4, 7.6, 5.6), Vector3(WORLD_MIN_X - 0.7, 3.8, -1.8), _mat_quay_wall)


# ==============================================================================
# HELPER: ELEVATED CLIMBABLE CRANE BOOM CATWALK WITH PASS-THROUGH LADDER DECKS
# ==============================================================================

func _build_elevated_boom_catwalk(
	prefix: String,
	x_min: float,
	x_max: float,
	deck_y: float,
	z_center: float,
	ladder_xs: Array,
	ladder_bottom_y: float,
	ladder_title: String
) -> void:
	## Builds a 1:1 walkable DiamondPlate001 crane boom catwalk deck at deck_y with solid
	## StaticBody3D floor collision, yellow safety guardrails on the ocean-facing rear edge,
	## and pass-through landing slabs at every ladder_x so Player3D climbs up & down seamlessly!
	var sorted_lads: Array[float] = []
	for lx_v in ladder_xs:
		sorted_lads.append(float(lx_v))
	sorted_lads.sort()

	var cur_x := x_min
	var seg_idx := 0
	for lx in sorted_lads:
		var gap_l := maxf(x_min, lx - 1.0)
		var gap_r := minf(x_max, lx + 1.0)
		if gap_l - cur_x > 0.25:
			var w := gap_l - cur_x
			_create_solid_block("%s_Deck_%d" % [prefix, seg_idx], Vector3(w, 0.24, 2.20), Vector3(cur_x + w * 0.5, deck_y - 0.12, z_center), _mat_catwalk_grate)
			seg_idx += 1
		var landing := _create_pass_through_slab("%s_Landing_%d" % [prefix, int(lx)], Vector3(gap_r - gap_l, 0.24, 2.20), Vector3((gap_l + gap_r) * 0.5, deck_y - 0.12, z_center), _mat_catwalk_grate)
		_spawn_ladder(lx, ladder_bottom_y, deck_y, z_center, {
			"style": Ladder3D.LadderStyle.WALL_LADDER,
			"title": ladder_title,
			"bracket_depth": 0.45,
			"accent_color": Color("#ffb43c"),
			"pass_through_body": landing
		})
		cur_x = gap_r
	if x_max - cur_x > 0.25:
		var w_end := x_max - cur_x
		_create_solid_block("%s_Deck_%d" % [prefix, seg_idx], Vector3(w_end, 0.24, 2.20), Vector3(cur_x + w_end * 0.5, deck_y - 0.12, z_center), _mat_catwalk_grate)

	# Yellow steel industrial safety railing along the ocean-facing rear edge (Z = z_center - 1.06)
	var span := x_max - x_min
	var mid_x := (x_min + x_max) * 0.5
	var rail_z := z_center - 1.06
	var top_rail := _create_visual_box("%s_RailTop" % prefix, Vector3(span, 0.08, 0.08), Vector3(mid_x, deck_y + 1.05, rail_z), _mat_crane_yellow)
	top_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mid_rail := _create_visual_box("%s_RailMid" % prefix, Vector3(span, 0.06, 0.06), Vector3(mid_x, deck_y + 0.56, rail_z), _mat_crane_yellow)
	mid_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var kick_plate := _create_visual_box("%s_KickPlate" % prefix, Vector3(span, 0.16, 0.05), Vector3(mid_x, deck_y + 0.08, rail_z), _mat_crane_hazard)
	kick_plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var post_count := maxi(3, int(floor(span / 4.0)) + 1)
	for pi in range(post_count):
		var px := lerpf(x_min + 0.2, x_max - 0.2, float(pi) / float(maxi(1, post_count - 1)))
		var post := _create_visual_box("%s_Post_%d" % [prefix, pi], Vector3(0.08, 1.08, 0.08), Vector3(px, deck_y + 0.54, rail_z), _mat_crane_yellow)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Warm low amber boom walkway guide strip lighting so the elevated catwalk pops dramatically at dusk!
	var light_count := maxi(2, int(floor(span / 11.0)))
	for li in range(light_count):
		var lx := lerpf(x_min + 3.5, x_max - 3.5, float(li) / float(maxi(1, light_count - 1)))
		var bl := OmniLight3D.new()
		bl.light_color = Color("#ffb658")
		bl.light_energy = 1.65
		bl.omni_range = 9.5
		bl.light_volumetric_fog_energy = 0.12
		bl.shadow_enabled = false
		bl.position = Vector3(lx, deck_y + 1.45, z_center - 0.45)
		_world_root.add_child(bl)


# ==============================================================================
# SUB-ZONE 1: BERTH 01 METRO PIER, FOREMAN ROURKE & CLIMBABLE CRANE #1 (X = -15 .. +60)
# ==============================================================================

func _build_subzone_1_berth01_pier() -> void:
	# Port Authority Metro Pier Shelter (compact rear wall X = -14..+14 so X > +14 opens straight onto ocean & Cargo Ship #1!)
	_create_visual_box("MetroBackWallMain", Vector3(26.0, 5.4, 1.0), Vector3(-1.0, 2.7, -4.35), _mat_quay_wall)
	for mwx in [-8.6, -1.0, 6.6]:
		District07Dressing.spawn_recessed_window(
			_world_root,
			"MetroPortWin_%d" % int(mwx),
			Vector3(mwx, 3.25, -3.84),
			2.4,
			1.20,
			"lit_amber" if mwx >= 0.0 else "lit_cyan",
			Color("#f0a24c") if mwx >= 0.0 else Color("#5ac6d6"),
			mwx * 1.3 + 2.1
		)
	District07Dressing.spawn_wall_junction_box(_world_root, "MetroJBox_W", Vector3(-12.4, 1.85, -3.84), Color("#ffae52"))
	District07Dressing.spawn_drainpipe(_world_root, "MetroDrain_W", -13.4, SIDEWALK_Y, 5.1, -3.84)

	# Sleek Industrial Steel Pier Canopy (strictly Z <= +0.55, ZERO camera occlusion!)
	_create_visual_box("MetroCanopyDeck", Vector3(28.0, 0.32, 4.9), Vector3(-1.0, 5.35, -2.05), _mat_dark_steel)
	_create_visual_box("MetroCanopyFascia", Vector3(28.2, 0.42, 0.24), Vector3(-1.0, 5.20, 0.45), _mat_crane_hazard)
	for px in [-12.0, -4.5, 3.0, 10.5]:
		_create_visual_box("MetroCol_%d" % int(px), Vector3(0.40, 5.3, 0.40), Vector3(px, 2.65, -3.45), _mat_dark_steel)
		_create_visual_box("MetroColFoot_%d" % int(px), Vector3(0.72, 0.42, 0.72), Vector3(px, 0.21, -3.45), _mat_quay_wall)

	# Warm Sodium & Maritime Cyan Overhead Platform Lights
	for li in range(4):
		var lx := -10.0 + float(li) * 7.0
		var lcol := Color("#ffb25a") if li > 0 else Color("#58e6e0")
		var tube := _create_visual_box("MetroTube_%d" % li, Vector3(2.1, 0.08, 0.16), Vector3(lx, 5.05, -0.85), _make_emissive_mat(lcol.lightened(0.2), lcol, 1.65))
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pl := OmniLight3D.new()
		pl.light_color = lcol
		pl.light_energy = 2.2
		pl.omni_range = 11.5
		pl.light_volumetric_fog_energy = 0.20
		pl.position = Vector3(lx, 4.72, -0.35)
		_world_root.add_child(pl)

	# Crisp Port Sector 07 Maritime Signage
	_spawn_weathered_sign("Sign_D07Harbor", "PORT SECTOR 07 // BERTH 01", Vector3(2.5, 4.32, -3.20), Vector2(6.8, 1.10), Color("#ffb24c"), Color("#0d1520"))
	_spawn_weathered_sign("Sign_MetroReturn", "METRO -> SEC 04", Vector3(-5.2, 3.12, -3.20), Vector2(4.6, 0.85), Color("#58e8e0"), Color("#0d1720"))
	_spawn_weathered_sign("Sign_ForemanOffice", "CRANE FOREMAN // BERTH 01", Vector3(23.2, 4.18, -3.05), Vector2(5.6, 0.88), Color("#ffba4c"), Color("#101720"))

	# Dockside Turnstiles, Schedule Board, Benches & Vending Machines
	District07Dressing.spawn_ticket_turnstiles(_world_root, Vector3(-8.4, SIDEWALK_Y, -2.88), 3)
	District07Dressing.spawn_departure_kiosk(_world_root, Vector3(5.4, SIDEWALK_Y, -3.12))
	District07Dressing.spawn_street_bench(_world_root, "PierBench_W", Vector3(-1.4, SIDEWALK_Y, -2.96))
	District07Dressing.spawn_vending_machine(_world_root, "PierVending_W", Vector3(-11.4, SIDEWALK_Y, -3.32), Color("#ffae52"), "PORT-CAF")

	# Port Crane Foreman Rourke's Converted Shipping Container Dispatch Office (X = 22.0, Z = -3.85!)
	District07Dressing.spawn_shipping_container(_world_root, "RourkeOfficeContainer", Vector3(22.0, SIDEWALK_Y + 1.32, -3.95), Vector3(6.2, 2.64, 2.35), _container_mats[2], false)
	District07Dressing.spawn_recessed_window(_world_root, "RourkeOfficeWin", Vector3(21.6, 1.85, -2.76), 2.5, 1.05, "lit_amber", Color("#f2a648"), 3.1)
	District07Dressing.spawn_facade_awning(_world_root, "RourkeOfficeAwning", Vector3(22.0, 2.78, -2.76), 5.4, 0.82, Color("#203c5c"), Color("#e0a422"), true)
	District07Dressing.spawn_wall_ac_unit(_world_root, "RourkeOfficeAC", Vector3(25.3, 2.05, -3.55), _spinning_fans)
	var rourke_light := OmniLight3D.new()
	rourke_light.light_color = Color("#ffad54")
	rourke_light.light_energy = 2.35
	rourke_light.omni_range = 9.5
	rourke_light.light_volumetric_fog_energy = 0.18
	rourke_light.position = Vector3(24.0, 2.85, -1.15)
	_world_root.add_child(rourke_light)

	# Open Pier Guard Fencing along ocean view windows (keeps ocean & Cargo Ship #1 100% visible!)
	_spawn_chain_link_fence(Vector3(16.0, SIDEWALK_Y, -5.05), 8.0, 1.20)
	_spawn_chain_link_fence(Vector3(31.0, SIDEWALK_Y, -5.05), 10.0, 1.20)

	# === MONUMENTAL CLIMBABLE PORT GANTRY CRANE #1 (X = 34 .. 56, Boom Y = +5.4m, Apex Y = +14.8m) ===
	var mats := _get_harbor_mat_dict()
	var handles := _get_anim_handles_dict()
	District07Dressing.spawn_climbable_port_gantry_crane(_world_root, "PortGantryCrane_01", 45.0, 22.0, 5.4, 14.8, mats, handles)
	_build_elevated_boom_catwalk("Crane01Boom", 34.0, 56.0, 5.4, -0.85, [36.0, 54.0], 0.0, "CRANE 01 BOOM")

	# Stacked Real-PBR Shipping Containers under & beside Crane #1 (strictly Z <= -3.75 so pier lane stays wide open!)
	District07Dressing.spawn_shipping_container(_world_root, "Berth01Cont_A", Vector3(41.5, SIDEWALK_Y + 1.30, -4.15), Vector3(6.4, 2.60, 2.35), _container_mats[0], false)
	District07Dressing.spawn_shipping_container(_world_root, "Berth01Cont_B", Vector3(49.0, SIDEWALK_Y + 1.30, -4.25), Vector3(6.2, 2.60, 2.35), _container_mats[1], false)
	District07Dressing.spawn_shipping_container(_world_root, "Berth01Cont_Top", Vector3(44.5, SIDEWALK_Y + 3.90, -4.20), Vector3(6.0, 2.55, 2.30), _container_mats[3], false)

	# Bonus Elevated Loot Crate atop Crane #1 Boom!
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(46.0, 5.4, -1.20), {
		"title": "Crane 01 Rigging Stash", "scrap": 22, "credits": 60, "stims": 1
	})

	# Phase-2 Swing Anchor #1 bridging Crane #1 East (X=56) -> Crane #2 West (X=72)!
	District07Dressing.spawn_crane_swing_anchor(_props_root, "SwingAnchor_Berth01_02", Vector3(64.0, 10.2, -0.85), _mat_crane_yellow, _beacon_mats)

	# Dockside Pallets, Coiled Cables & Warm Harbor Braziers
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "Berth01Clutter_30", Vector3(30.5, SIDEWALK_Y, -2.85), 1)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "Berth01Clutter_57", Vector3(57.2, SIDEWALK_Y, -2.85), 0)
	_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(14.8, SIDEWALK_Y, -2.95), -8.0)
	_spawn_clutter_prop("Clutter_CoiledCable", Vector3(28.4, SIDEWALK_Y, -2.68), 16.0)
	_spawn_burning_drum(Vector3(18.6, SIDEWALK_Y, -2.65))
	_spawn_burning_drum(Vector3(58.4, SIDEWALK_Y, -2.65))

	# Return Metro Terminal at X = 0.0 (100% preserved!)
	var metro_term := _spawn_prop(InteractableProp.PropKind.METRO_TERMINAL, Vector3(0.0, 0.0, -0.92), {
		"station_id": "act2_district07"
	})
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
	_spawn_npc("rourke", "Chief Rourke", "Port Crane Foreman", Vector3(24.0, SIDEWALK_Y, -2.55), {
		"archetype": "d07_npc_mechanic",
		"flip_h": true
	})

	# Harbor-Themed Ambient Pixel-Art NPCs (Dockworkers, Sailors, Customs Brokers, Crane Techs!)
	_spawn_npc("d07_platform_vendor", "Pier Tallyman", "Port Dockworker", Vector3(-4.6, SIDEWALK_Y, -2.54), {
		"ambient": true, "archetype": "d07_npc_dockworker", "patrol_radius": 0.0, "flip_h": false,
		"bubble_text": "Spire's draining our crane substations dry — Berth 01's barely holding!",
		"talk_line": "Foreman Rourke's at the Berth 01 dispatch container (X=+24). Climb Crane 01 if you want the high view!"
	})
	_spawn_npc("d07_cit_1", "Deckhand Mara", "Cargo Ship Sailor", Vector3(13.2, SIDEWALK_Y, -2.52), {
		"ambient": true, "archetype": "d07_npc_sailor", "patrol_radius": 2.2,
		"bubble_text": "MV Iron Horizon's locked at Berth 01 until crane power comes back!",
		"talk_line": "Look out over the channel — the luxury liners stay lit while our docks go dark."
	})
	_spawn_npc("d07_cit_2", "Manifest Inspector", "Harbor Customs", Vector3(47.2, SIDEWALK_Y, -2.52), {
		"ambient": true, "archetype": "d07_npc_customs_broker", "patrol_radius": 2.4,
		"bubble_text": "Broker Nyx set up shop in the Container Yard east of here (X=+92).",
		"talk_line": "Take the steel ladder up Crane 01 — you can walk the entire upper gantry boom!"
	})
	_spawn_bg_citizen(Vector3(31.2, SIDEWALK_Y, -2.62), 1, false, {"axis": "idle", "flip_h": true, "warm_lit": true, "archetype": "d07_npc_crane_tech"})
	_spawn_bg_citizen(Vector3(44.5, 5.4, -1.55), 2, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_crane_tech"})


# ==============================================================================
# SUB-ZONE 2: CONTAINER YARD, DOCKSIDE MARKET, BROKER NYX & CRANE #2 (X = +60 .. +155)
# ==============================================================================

func _build_subzone_2_container_yard_market() -> void:
	# Multi-Story Real-PBR Shipping Container Clusters with Intentional Ocean-Vista Gaps between stacks!
	var yard_containers := [
		# West stack (X = 64..77, 1 to 2 high)
		{"x": 66.5,  "y": 1.32, "z": -4.45, "sz": Vector3(6.4, 2.64, 2.35), "ci": 0},
		{"x": 66.8,  "y": 3.96, "z": -4.55, "sz": Vector3(6.0, 2.60, 2.30), "ci": 4},
		{"x": 74.2,  "y": 1.32, "z": -4.35, "sz": Vector3(6.2, 2.64, 2.35), "ci": 1},
		# Mid-west open ocean window (X = 78..88) revealing Luxury Cruise Liner #1!
		# Broker Nyx converted container office + stacked freight behind (X = 92)
		{"x": 92.0,  "y": 1.32, "z": -4.35, "sz": Vector3(6.6, 2.64, 2.40), "ci": 2},
		{"x": 92.2,  "y": 3.96, "z": -4.50, "sz": Vector3(6.2, 2.60, 2.32), "ci": 5},
		{"x": 100.5, "y": 1.32, "z": -4.40, "sz": Vector3(6.4, 2.64, 2.35), "ci": 3},
		# Mid-east open ocean window (X = 104..114) revealing ocean + cruise ship lights!
		# East container canyon (X = 117..146, 2 to 3 high!)
		{"x": 117.5, "y": 1.32, "z": -4.45, "sz": Vector3(6.5, 2.64, 2.35), "ci": 0},
		{"x": 117.8, "y": 3.96, "z": -4.55, "sz": Vector3(6.1, 2.60, 2.30), "ci": 1},
		{"x": 118.0, "y": 6.56, "z": -4.60, "sz": Vector3(5.8, 2.55, 2.25), "ci": 2},
		{"x": 131.0, "y": 1.32, "z": -4.40, "sz": Vector3(6.4, 2.64, 2.35), "ci": 4},
		{"x": 131.2, "y": 3.96, "z": -4.50, "sz": Vector3(6.0, 2.60, 2.30), "ci": 3},
		{"x": 143.5, "y": 1.32, "z": -4.45, "sz": Vector3(6.2, 2.64, 2.35), "ci": 5},
		{"x": 143.8, "y": 3.96, "z": -4.55, "sz": Vector3(5.8, 2.60, 2.30), "ci": 0},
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

	# Active Dockside Arc-Welding Repair Bays (hull & container fabrication)
	_welder_bays.append(District07Dressing.spawn_arc_welder_bay(_world_root, "ArcWelderBay_W", Vector3(79.5, SIDEWALK_Y, -3.18), 0.3))
	_welder_bays.append(District07Dressing.spawn_arc_welder_bay(_world_root, "ArcWelderBay_E", Vector3(124.5, SIDEWALK_Y, -3.18), 1.7))
	_spawn_bg_citizen(Vector3(78.0, SIDEWALK_Y, -2.62), 0, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_crane_tech"})
	_spawn_bg_citizen(Vector3(123.0, SIDEWALK_Y, -2.62), 2, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_dockworker"})

	# Broker Nyx's Dockside Smuggler/Broker Container Office at X = +92.0
	District07Dressing.spawn_recessed_window(_world_root, "NyxOfficeWin", Vector3(92.0, 1.75, -3.12), 2.8, 1.02, "lit_amber", Color("#f5a648"), 5.2)
	District07Dressing.spawn_facade_awning(_world_root, "NyxOfficeAwning", Vector3(92.0, 2.82, -3.12), 5.2, 0.85, Color("#8c3e1c"), Color("#18202a"), false)
	var nyx_l := OmniLight3D.new()
	nyx_l.light_color = Color("#ffae4c")
	nyx_l.light_energy = 2.35
	nyx_l.omni_range = 9.0
	nyx_l.light_volumetric_fog_energy = 0.16
	nyx_l.position = Vector3(92.0, 2.65, -0.55)
	_world_root.add_child(nyx_l)

	_spawn_npc("nyx", "Broker Nyx", "Dockside Cargo Broker", Vector3(92.0, 0.0, -1.10), {
		"archetype": "broker_nyx",
		"flip_h": true
	})

	# Dockside Noodle & Marine Supply Stalls tucked cleanly behind curb (Z <= -2.95)
	District07Dressing.spawn_slum_food_stall(_world_root, "DockStall_Ramen66", Vector3(66.5, SIDEWALK_Y, -3.02), Color("#e88c38"), ["RAMEN_A", "RAMEN_B"], "PIER RAMEN", true, true, false)
	_spawn_bg_citizen(Vector3(66.5, SIDEWALK_Y, -3.32), 2, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_ramen_chef"})
	District07Dressing.spawn_slum_food_stall(_world_root, "DockStall_Parts117", Vector3(117.5, SIDEWALK_Y, -3.02), Color("#d96a38"), ["NOODLE_A", "NOODLE_B"], "SHIP CHANDLER", true, false, false)
	_spawn_bg_citizen(Vector3(117.5, SIDEWALK_Y, -3.32), 3, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_sailor"})

	District07Dressing.spawn_vending_machine(_world_root, "DockVend_71", Vector3(71.5, SIDEWALK_Y, -3.22), Color("#ffae52"), "HARBOR-FUEL")
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "DockClutter_62", Vector3(62.0, SIDEWALK_Y, -2.78), 0)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "DockClutter_97", Vector3(97.5, SIDEWALK_Y, -2.82), 1)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "DockClutter_136", Vector3(136.0, SIDEWALK_Y, -2.78), 2)

	# Harbor Container Yard Signage (positioned cleanly on containers!)
	var yard_signs := [
		{"name": "Sign_ContainerYard", "text": "CONTAINER YARD // B2", "pos": Vector3(66.5, 5.45, -3.30), "sz": Vector2(5.2, 0.88), "col": Color("#ffa842")},
		{"name": "Sign_NyxBroker",     "text": "NYX // DOCK BROKER",   "pos": Vector3(92.0, 5.50, -3.28), "sz": Vector2(4.8, 0.90), "col": Color("#ffbe54")},
		{"name": "Sign_Berth03East",   "text": "BERTH 03 FREIGHT ->",  "pos": Vector3(143.5, 5.45, -3.30), "sz": Vector2(5.0, 0.86), "col": Color("#5ce4ec")},
	]
	for ys in yard_signs:
		var npos: Vector3 = ys["pos"]
		var ncol: Color = ys["col"]
		_spawn_weathered_sign(str(ys["name"]), str(ys["text"]), npos, ys["sz"] as Vector2, ncol, Color("#0d1520"))
		var nl := OmniLight3D.new()
		nl.light_color = ncol
		nl.light_energy = 1.55
		nl.omni_range = 8.4
		nl.light_volumetric_fog_energy = 0.14
		nl.position = npos + Vector3(0.0, -0.45, 1.35)
		_world_root.add_child(nl)

	# === LOWER WALKABLE DIAMOND-PLATE CONTAINER CATWALK (Y = 3.5m, X = 72..142, 100% preserved!) ===
	_create_solid_block("MarketCatwalkDeckW", Vector3(34.0, 0.24, 2.25), Vector3(89.0, CATWALK_Y - 0.12, -0.85), _mat_catwalk_grate)
	var catwalk_landing := _create_pass_through_slab("MarketCatwalkLadderLanding", Vector3(2.0, 0.24, 2.25), Vector3(107.0, CATWALK_Y - 0.12, -0.85), _mat_catwalk_grate)
	_create_solid_block("MarketCatwalkDeckE", Vector3(34.0, 0.24, 2.25), Vector3(125.0, CATWALK_Y - 0.12, -0.85), _mat_catwalk_grate)

	for cx in [73.0, 83.0, 93.0, 103.0, 111.0, 121.0, 131.0, 141.0]:
		_create_visual_box("CatwalkCol_%d" % int(cx), Vector3(0.26, CATWALK_Y - 0.12, 0.26), Vector3(cx, (CATWALK_Y - 0.12) * 0.5, -1.85), _mat_crane_yellow)
		_create_visual_box("CatwalkFoot_%d" % int(cx), Vector3(0.46, 0.18, 0.46), Vector3(cx, 0.09, -1.85), _mat_quay_wall)
	_spawn_chain_link_fence(Vector3(107.0, CATWALK_Y, -1.94), 70.0, 0.96)

	for ulx in [78.0, 90.0, 102.0, 114.0, 126.0, 138.0]:
		var ul := OmniLight3D.new()
		ul.light_color = Color("#ffaa48")
		ul.light_energy = 1.70
		ul.omni_range = 9.2
		ul.light_volumetric_fog_energy = 0.10
		ul.position = Vector3(ulx, CATWALK_Y - 0.42, -0.95)
		_world_root.add_child(ul)

	_build_walkable_catwalk_stairs("WestCatwalkRamp", 65.0, 72.0, 0.0, CATWALK_Y, -0.85)
	_build_walkable_catwalk_stairs("EastCatwalkRamp", 149.0, 142.0, 0.0, CATWALK_Y, -0.85)
	_spawn_ladder(107.0, 0.0, CATWALK_Y, -0.85, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "CONTAINER YARD CATWALK",
		"bracket_depth": 0.45,
		"pass_through_body": catwalk_landing
	})

	# === MONUMENTAL CLIMBABLE PORT GANTRY CRANE #2 HIGH BOOM (X = 82 .. 128, Boom Y = +6.8m, Apex Y = +16.6m) ===
	var mats := _get_harbor_mat_dict()
	var handles := _get_anim_handles_dict()
	District07Dressing.spawn_climbable_port_gantry_crane(_world_root, "PortGantryCrane_02", 105.0, 44.0, 6.8, 16.6, mats, handles)
	_build_elevated_boom_catwalk("Crane02Boom", 82.0, 128.0, 6.8, -0.85, [85.0, 125.0], CATWALK_Y, "CRANE 02 UPPER BOOM")

	# Phase-2 Swing Anchor #2 bridging Crane #2 East (X=142) -> Crane #3 West (X=160)!
	District07Dressing.spawn_crane_swing_anchor(_props_root, "SwingAnchor_Berth02_03", Vector3(151.0, 11.2, -0.85), _mat_crane_yellow, _beacon_mats)

	# Sub-Zone 2 Lore Terminals, Loot Crates & Laser Gate/Relay Puzzle (100% preserved positions!)
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(84.0, 0.0, -1.25), {
		"title": "Harbor Grid Blackout Notice", "lore_id": "lore_d07_blackout_grid"
	})
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(78.0, CATWALK_Y, -1.35), {
		"title": "Crane Catwalk Bypass Note", "lore_id": "lore_d07_slums"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(96.0, CATWALK_Y, -1.25), {
		"title": "Container Smuggler Crate", "scrap": 24, "credits": 65, "chips": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(134.0, CATWALK_Y, -1.25), {
		"title": "Yard Tech Stash", "scrap": 22, "credits": 55, "chips": 1, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(109.5, 0.0, -1.30), {
		"title": "Dockside Salvage Crate", "scrap": 18, "credits": 45
	})
	# Bonus High Crane Boom #2 Lookout Stash!
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(105.0, 6.8, -1.20), {
		"title": "High Boom Smuggler Cache", "scrap": 26, "credits": 75, "chips": 1
	})

	_slum_gate = _spawn_prop(InteractableProp.PropKind.HACKABLE_GATE, Vector3(132.0, 0.0, 0.0), {"ram_cost": 2})
	_slum_gate.name = "D07SlumLaserGantry"
	var catwalk_relay := _spawn_prop(InteractableProp.PropKind.JUNCTION_BOX, Vector3(118.0, CATWALK_Y, -1.35), {
		"ram_cost": 1, "action_label": "HACK YARD RELAY"
	})
	catwalk_relay.name = "D07CatwalkSecurityRelay"
	catwalk_relay.junction_hacked.connect(_on_catwalk_relay_hacked)

	_spawn_burning_drum(Vector3(70.5, SIDEWALK_Y, -2.62))
	_spawn_burning_drum(Vector3(113.5, SIDEWALK_Y, -2.62))

	# Harbor Dockworkers, Sailors, Customs Brokers & Crane Techs across Container Yard!
	_spawn_npc("d07_noodle_patron", "Pier Foreman", "Port Dockworker", Vector3(67.8, SIDEWALK_Y, -2.50), {
		"ambient": true, "archetype": "d07_npc_dockworker", "patrol_radius": 0.0,
		"bubble_text": "Security gate ahead at X=132 — relay's up on the diamond-plate catwalk!",
		"talk_line": "Take the steel stairs at X=65 onto the catwalk, or climb higher onto Crane 02's boom!"
	})
	_spawn_npc("d07_slum_res_1", "Crane Operator", "Gantry Tech", Vector3(88.2, SIDEWALK_Y, -2.52), {
		"ambient": true, "archetype": "d07_npc_crane_tech", "patrol_radius": 2.0,
		"bubble_text": "Spire surges keep tripping our high-voltage crane winches!",
		"talk_line": "Check the Blackout Notice at X=+84 to see how much juice the Spire's siphoning."
	})
	_spawn_npc("d07_slum_res_2", "Cargo Broker", "Harbor Customs", Vector3(119.5, SIDEWALK_Y, -2.52), {
		"ambient": true, "archetype": "d07_npc_customs_broker", "patrol_radius": 2.2,
		"bubble_text": "Berth 03 east of X=155 is crawling with syndicate raiders!",
		"talk_line": "An armored freight convoy overturned right outside Crane Substation #1."
	})
	_spawn_bg_citizen(Vector3(98.5, SIDEWALK_Y, -2.56), 2, false, {"axis": "x", "span": 2.4, "speed": 0.88, "phase": 0.7, "warm_lit": true, "archetype": "d07_npc_sailor"})
	_spawn_bg_citizen(Vector3(82.0, SIDEWALK_Y, -2.56), 1, false, {"axis": "x", "span": 2.2, "speed": 0.82, "phase": 1.9, "warm_lit": true, "archetype": "d07_npc_dockworker"})
	_spawn_bg_citizen(Vector3(109.0, SIDEWALK_Y, -2.56), 0, false, {"axis": "x", "span": 2.6, "speed": 0.86, "phase": 3.1, "warm_lit": true, "archetype": "d07_npc_customs_broker"})
	_spawn_bg_citizen(Vector3(137.0, SIDEWALK_Y, -2.56), 3, false, {"axis": "x", "span": 1.9, "speed": 0.80, "phase": 2.4, "warm_lit": true, "archetype": "d07_npc_crane_tech"})

	# Sub-Zone 2 Dockyard Enforcer Patrols & Industrial Welder Drone (catwalk enemies strictly clamped!)
	_spawn_enforcer(Vector3(75.0, 0.0, -0.3), "d07_marauder", "DOCKYARD RAIDER")
	_spawn_enforcer(Vector3(92.0, CATWALK_Y, -0.75), "d07_marauder", "CATWALK RAIDER")
	_spawn_enforcer(Vector3(114.0, 0.0, -0.3), "d07_marauder", "DOCKYARD RAIDER")
	_spawn_enforcer(Vector3(124.0, CATWALK_Y, -0.75), "d07_marauder", "CATWALK RAIDER")
	_spawn_enforcer(Vector3(126.0, 0.0, -0.3), "d07_marauder", "DOCKYARD RAIDER")
	_spawn_drone(Vector3(145.0, 2.05, -0.3))


# ==============================================================================
# SUB-ZONE 3: BERTH 03-04 FREIGHT CORRIDOR & CRANES #3 + #4 (X = +155 .. +245)
# ==============================================================================

func _build_subzone_3_freight_corridor() -> void:
	var mats := _get_harbor_mat_dict()
	var handles := _get_anim_handles_dict()

	# === MONUMENTAL CLIMBABLE PORT GANTRY CRANE #3 (X = 160 .. 198, Boom Y = +6.2m, Apex Y = +16.2m) ===
	District07Dressing.spawn_climbable_port_gantry_crane(_world_root, "PortGantryCrane_03", 179.0, 38.0, 6.2, 16.2, mats, handles)
	_build_elevated_boom_catwalk("Crane03Boom", 160.0, 198.0, 6.2, -0.85, [163.0, 195.0], 0.0, "CRANE 03 BOOM")

	# Phase-2 Swing Anchor #3 bridging Crane #3 East (X=198) -> Crane #4 West (X=212) (14m gap!)
	District07Dressing.spawn_crane_swing_anchor(_props_root, "SwingAnchor_Berth03_04", Vector3(205.0, 11.8, -0.85), _mat_crane_yellow, _beacon_mats)

	# === MONUMENTAL CLIMBABLE PORT GANTRY CRANE #4 (X = 212 .. 244, Boom Y = +7.4m, Apex Y = +17.8m) ===
	District07Dressing.spawn_climbable_port_gantry_crane(_world_root, "PortGantryCrane_04", 228.0, 32.0, 7.4, 17.8, mats, handles)
	_build_elevated_boom_catwalk("Crane04Boom", 212.0, 244.0, 7.4, -0.85, [215.0, 241.0], 0.0, "CRANE 04 BOOM")

	# Phase-2 Swing Anchor #4 bridging Crane #4 East (X=244) -> Crane #5 West (X=256) (12m gap!)
	District07Dressing.spawn_crane_swing_anchor(_props_root, "SwingAnchor_Berth04_05", Vector3(250.0, 12.6, -0.85), _mat_crane_yellow, _beacon_mats)

	# Spaced Real-PBR Cargo Containers framing Berth 03 & Berth 04 (keeping big open sightlines to MV TITAN FREIGHT & Luxury Cruise Liners!)
	var berth34_conts := [
		{"x": 169.5, "y": 1.32, "z": -4.40, "sz": Vector3(6.4, 2.64, 2.35), "ci": 3},
		{"x": 169.8, "y": 3.96, "z": -4.50, "sz": Vector3(6.0, 2.60, 2.30), "ci": 2},
		{"x": 203.0, "y": 1.32, "z": -4.45, "sz": Vector3(6.2, 2.64, 2.35), "ci": 1},
		{"x": 224.0, "y": 1.32, "z": -4.45, "sz": Vector3(6.4, 2.64, 2.35), "ci": 0},
		{"x": 236.5, "y": 1.32, "z": -4.40, "sz": Vector3(6.2, 2.64, 2.35), "ci": 4},
		{"x": 236.8, "y": 3.96, "z": -4.50, "sz": Vector3(5.8, 2.60, 2.30), "ci": 5},
	]
	for bi in range(berth34_conts.size()):
		var bc: Dictionary = berth34_conts[bi]
		District07Dressing.spawn_shipping_container(
			_world_root,
			"Berth34Cont_%d" % bi,
			Vector3(float(bc["x"]), SIDEWALK_Y + float(bc["y"]), float(bc["z"])),
			bc["sz"] as Vector3,
			_container_mats[int(bc["ci"]) % _container_mats.size()],
			false
		)

	# Concrete Dock Jersey Barriers, Flashing Amber Maritime Warning Beacons & Syndicate Freight Crates
	var chevron_mat := District07Dressing.make_matte_mat(Color("#d48a24"), 0.72, 0.16)
	for jx in [158.0, 174.5, 198.5, 209.5, 219.5, 232.0]:
		var jb := _create_visual_box("DockBarrier_%d" % int(jx * 10), Vector3(2.8, 0.88, 0.50), Vector3(jx, SIDEWALK_Y + 0.44, -2.55), _mat_quay_wall)
		jb.rotation_degrees.y = 6.0 if (int(jx) % 2 == 0) else -8.0
		jb.add_to_group("d07_decorative_props")
		if int(jx) % 2 == 0:
			var chev := _create_visual_box("BarrierStripe_%d" % int(jx * 10), Vector3(2.1, 0.14, 0.54), Vector3(0.0, 0.22, 0.0), chevron_mat, jb)
			chev.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for bi in range(6):
		var bx := 160.0 + float(bi) * 15.0
		District07Dressing.spawn_road_hazard_beacon(_world_root, "BerthHazardBeacon_%d" % bi, Vector3(bx, SIDEWALK_Y, -2.48 if bi % 2 == 0 else -2.68), _amber_beacon_mats, (bi % 2 == 0))

	District07Dressing.spawn_syndicate_supply_cases(_world_root, "SyndicateCases_176", Vector3(176.2, SIDEWALK_Y, -2.88), 11.0)
	District07Dressing.spawn_syndicate_supply_cases(_world_root, "SyndicateCases_198", Vector3(198.2, SIDEWALK_Y, -2.92), -14.0)
	District07Dressing.spawn_syndicate_supply_cases(_world_root, "SyndicateCases_218", Vector3(218.5, SIDEWALK_Y, -2.85), 6.0)
	_spawn_burning_drum(Vector3(165.0, SIDEWALK_Y, -2.68), true)
	_spawn_burning_drum(Vector3(216.0, SIDEWALK_Y, -2.68), true)

	# Overturned Syndicate Freight Convoy Truck (strictly Z <= -3.55)
	_spawn_overturned_convoy(Vector3(183.5, 0.0, -3.65), _mat_crane_hazard, _mat_dark_steel)
	_spawn_wrecked_car(Vector3(210.5, SIDEWALK_Y, -3.65), Color("#263442"), 14.0, false)

	# Maritime Berth Signage
	_spawn_weathered_sign("Sign_Berth03Warn", "BERTH 03 // CRANE POWER", Vector3(169.5, 4.65, -3.28), Vector2(5.4, 0.90), Color("#ffb24c"), Color("#0d1520"))
	_spawn_weathered_sign("Sign_Siphon1Tag", "SUBSTATION RELAY #1", Vector3(192.0, 4.45, -3.35), Vector2(4.8, 0.88), Color("#ff565e"), Color("#160e12"))

	# Bonus Convoy Blackbox Terminal (X = +185.0)
	var blackbox := _spawn_prop(InteractableProp.PropKind.CONVOY_BLACKBOX, Vector3(185.0, 0.0, -1.18), {
		"title": "Convoy Lazarus-07 Blackbox"
	})
	blackbox.name = "D07ConvoyBlackboxTerminal"

	# === STORY OBJECTIVE: CRANE POWER SUBSTATION RELAY #1 (X = +192.0, 100% preserved!) ===
	var siphon_1 := _spawn_prop(InteractableProp.PropKind.SIPHON_RELAY, Vector3(192.0, 0.0, -1.18), {
		"title": "Harbor Power Relay #1",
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
		"title": "Syndicate Freight Case", "scrap": 28, "credits": 85, "chips": 1
	})
	# Bonus Loot Crate high atop Crane #4 Boom overlooking the Ocean & Ships!
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(228.0, 7.4, -1.20), {
		"title": "Crane 04 High-Boom Crate", "scrap": 30, "credits": 90, "stims": 1
	})

	_spawn_enforcer(Vector3(168.0, 0.0, -0.3), "d07_marauder", "BERTH 03 RAIDER")
	_spawn_drone(Vector3(181.0, 2.05, -0.3))
	_spawn_enforcer(Vector3(205.0, 0.0, -0.3), "d07_marauder", "BERTH 04 RAIDER")
	_spawn_drone(Vector3(220.0, 2.10, -0.3))
	_spawn_enforcer(Vector3(231.0, 0.0, -0.3), "d07_marauder", "BERTH 04 RAIDER")


# ==============================================================================
# SUB-ZONE 4: BERTH 05 HEAVY LIFT YARD & FLAGSHIP CRANE #5 (X = +245 .. +315)
# ==============================================================================

func _build_subzone_4_heavy_lift_yard() -> void:
	var mats := _get_harbor_mat_dict()
	var handles := _get_anim_handles_dict()

	# === FLAGSHIP TOWERING CLIMBABLE PORT GANTRY CRANE #5 (X = 256 .. 308, Boom Y = +8.4m, Apex Y = +19.2m) ===
	# Split into West Boom (256..275) & East Boom (289..308) with a thrilling 14m aerial gap bridged by Swing Anchor #5!
	District07Dressing.spawn_climbable_port_gantry_crane(_world_root, "PortGantryCrane_05", 282.0, 52.0, 8.4, 19.2, mats, handles)
	_build_elevated_boom_catwalk("Crane05BoomW", 256.0, 275.0, 8.4, -0.85, [260.0], 0.0, "CRANE 05 WEST BOOM")
	_build_elevated_boom_catwalk("Crane05BoomE", 289.0, 308.0, 8.4, -0.85, [304.0], 0.0, "CRANE 05 EAST BOOM")

	# Phase-2 Swing Anchor #5 suspended right across Crane #5's central 14m aerial gap!
	District07Dressing.spawn_crane_swing_anchor(_props_root, "SwingAnchor_HeavyLift_Mid", Vector3(282.0, 13.4, -0.85), _mat_crane_yellow, _beacon_mats)
	# Phase-2 Swing Anchor #6 launching from Crane #5 East (X=308) straight into Varken's Freight Boss Arena!
	District07Dressing.spawn_crane_swing_anchor(_props_root, "SwingAnchor_ArenaEntry", Vector3(316.0, 12.8, -0.85), _mat_crane_yellow, _beacon_mats)

	# Heavy Lift Container Yard Stacks (real CorrugatedSteel009 & CorrugatedSteel008C PBR!)
	var yard5_conts := [
		{"x": 252.0, "y": 1.32, "z": -4.40, "sz": Vector3(6.4, 2.64, 2.35), "ci": 0},
		{"x": 252.4, "y": 3.96, "z": -4.50, "sz": Vector3(6.0, 2.60, 2.30), "ci": 5},
		{"x": 270.0, "y": 1.32, "z": -4.45, "sz": Vector3(6.6, 2.64, 2.35), "ci": 1},
		{"x": 270.4, "y": 3.96, "z": -4.55, "sz": Vector3(6.2, 2.60, 2.30), "ci": 3},
		{"x": 295.0, "y": 1.32, "z": -4.40, "sz": Vector3(6.6, 2.64, 2.35), "ci": 2},
		{"x": 295.4, "y": 3.96, "z": -4.50, "sz": Vector3(6.0, 2.60, 2.30), "ci": 4},
		{"x": 307.5, "y": 1.32, "z": -4.45, "sz": Vector3(6.2, 2.64, 2.35), "ci": 0},
	]
	for ci in range(yard5_conts.size()):
		var cs: Dictionary = yard5_conts[ci]
		District07Dressing.spawn_shipping_container(
			_world_root,
			"HeavyLiftCont_%d" % ci,
			Vector3(float(cs["x"]), SIDEWALK_Y + float(cs["y"]), float(cs["z"])),
			cs["sz"] as Vector3,
			_container_mats[int(cs["ci"]) % _container_mats.size()],
			false
		)

	# Harbor Steam Pressure Valves, Hanging Chains & Dock Clutter
	District07Dressing.spawn_steam_pressure_valve(_world_root, "HarborSteamValve_1", Vector3(249.0, SIDEWALK_Y, -2.62), _steam_valves, 0.2)
	District07Dressing.spawn_steam_pressure_valve(_world_root, "HarborSteamValve_2", Vector3(275.5, SIDEWALK_Y, -2.62), _steam_valves, 1.9)
	District07Dressing.spawn_steam_pressure_valve(_world_root, "HarborSteamValve_3", Vector3(301.5, SIDEWALK_Y, -2.62), _steam_valves, 3.4)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "HeavyLiftClutter_1", Vector3(256.5, SIDEWALK_Y, -2.78), 1)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "HeavyLiftClutter_2", Vector3(281.0, SIDEWALK_Y, -2.78), 0)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "HeavyLiftClutter_3", Vector3(305.5, SIDEWALK_Y, -2.78), 2)
	_spawn_burning_drum(Vector3(259.5, SIDEWALK_Y, -2.62), true)
	_spawn_burning_drum(Vector3(284.5, SIDEWALK_Y, -2.62), true)

	# Heavy Lift Yard Signage
	_spawn_weathered_sign("Sign_HeavyLift", "BERTH 05 // HEAVY LIFT", Vector3(252.0, 5.45, -3.28), Vector2(5.4, 0.90), Color("#ffb248"), Color("#0d1520"))
	_spawn_weathered_sign("Sign_Siphon2Tag", "SUBSTATION RELAY #2", Vector3(288.0, 4.45, -3.28), Vector2(4.8, 0.88), Color("#ff565e"), Color("#160e12"))
	_spawn_weathered_sign("Sign_ArenaAhead", "FREIGHT TERMINAL ->", Vector3(307.5, 4.45, -3.28), Vector2(5.0, 0.88), Color("#58e6f5"), Color("#0d1622"))

	# Hidden Dockyard Cache & Manifest Lore Terminal (X = +262 & +266, 100% preserved!)
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(262.0, 0.0, -1.25), {
		"title": "Heavy Lift Supply Cache", "scrap": 32, "credits": 95, "chips": 1, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(266.0, 0.0, -1.25), {
		"title": "Freight Manifest #409", "lore_id": "lore_d07_lazarus_convoys"
	})

	# === STORY OBJECTIVE: CRANE POWER SUBSTATION RELAY #2 (X = +288.0, 100% preserved!) ===
	var siphon_2 := _spawn_prop(InteractableProp.PropKind.SIPHON_RELAY, Vector3(288.0, 0.0, -1.18), {
		"title": "Harbor Power Relay #2",
		"quest_item_id": "d07_siphon_2",
		"ram_cost": 0
	})
	siphon_2.name = "D07SiphonRelay2"
	siphon_2.siphon_relay_sabotaged.connect(func(_rid: String, _p: Vector3) -> void: _check_varken_deployment())

	# Heavy Lift Ambush Wave
	_spawn_enforcer(Vector3(259.0, 0.0, -0.3), "d07_marauder", "SHIPYARD RAIDER")
	_spawn_drone(Vector3(271.0, 2.05, -0.3))
	_spawn_enforcer(Vector3(279.0, 0.0, -0.3), "d07_marauder", "SHIPYARD RAIDER")
	_spawn_drone(Vector3(294.0, 2.10, -0.3))
	_spawn_enforcer(Vector3(301.0, 0.0, -0.3), "d07_marauder", "SHIPYARD RAIDER")


# ==============================================================================
# SUB-ZONE 5: DOCKYARD FREIGHT BOSS ARENA & SPIRE LIFT A3 TERMINAL (X = +315 .. +385)
# ==============================================================================

func _build_subzone_5_dockyard_arena_and_spire_lift() -> void:
	var hv_cyan_mat := _make_emissive_mat(Color("#5ce8ff"), Color("#28c8f0"), 1.35)
	_arc_mats.append(hv_cyan_mat)

	# Open Maritime Chain-Link Security Fence behind Boss Arena (NO solid wall — ocean, Lighthouse & Spire Pylons shine right through!)
	_spawn_chain_link_fence(Vector3(342.0, SIDEWALK_Y, -2.65), 52.0, 2.55)
	var top_rail := _create_visual_box("SubFenceTopRail", Vector3(52.0, 0.07, 0.07), Vector3(342.0, SIDEWALK_Y + 2.58, -2.65), _mat_crane_yellow)
	top_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for fpx in range(318, 368, 6):
		_create_cylinder("SubFencePost_%d" % fpx, 0.048, 2.60, Vector3(float(fpx), SIDEWALK_Y + 1.30, -2.65), Vector3.ZERO, _mat_dark_steel)

	# Flanking Stacked Shipping Containers framing the West & East corners of the Boss Arena (Z = -4.55)
	District07Dressing.spawn_shipping_container(_world_root, "ArenaFlankW_1", Vector3(319.0, SIDEWALK_Y + 1.32, -4.55), Vector3(5.8, 2.64, 2.30), _container_mats[2], false)
	District07Dressing.spawn_shipping_container(_world_root, "ArenaFlankW_2", Vector3(319.2, SIDEWALK_Y + 3.96, -4.60), Vector3(5.4, 2.60, 2.25), _container_mats[0], false)
	District07Dressing.spawn_shipping_container(_world_root, "ArenaFlankE_1", Vector3(365.5, SIDEWALK_Y + 1.32, -4.55), Vector3(5.8, 2.64, 2.30), _container_mats[1], false)

	# 4 Towering 440KV Harbor Power Transformers with Arcing Cyan Filaments along Varken's Dockyard Arena (X = 324..360)
	var transformer_xs := [324.0, 336.0, 348.0, 360.0]
	for ti in range(transformer_xs.size()):
		var tx: float = float(transformer_xs[ti])
		_create_visual_box("TransformerPlinth_%d" % ti, Vector3(5.6, 0.48, 2.3), Vector3(tx, 0.24, -4.15), _mat_quay_wall)
		_create_visual_box("TransformerCore_%d" % ti, Vector3(4.6, 3.4, 1.9), Vector3(tx, 2.15, -4.25), _mat_dark_steel)
		for fi in range(-2, 3):
			_create_visual_box("TransFin_%d_%d" % [ti, fi], Vector3(0.16, 2.8, 2.2), Vector3(tx + float(fi) * 0.86, 2.15, -4.20), _mat_crane_yellow)
		for cx_off in [-1.4, 0.0, 1.4]:
			_create_cylinder("Insulator_%d_%d" % [ti, int(cx_off * 10)], 0.20, 1.1, Vector3(tx + cx_off, 4.45, -4.20), Vector3.ZERO, _mat_dark_steel)
			var coil := _create_cylinder("HVCoil_%d_%d" % [ti, int(cx_off * 10)], 0.15, 0.62, Vector3(tx + cx_off, 5.20, -4.20), Vector3.ZERO, hv_cyan_mat)
			coil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fil := _create_visual_box("HVArcFilament_%d" % ti, Vector3(2.8, 0.06, 0.06), Vector3(tx, 5.32, -4.20), hv_cyan_mat)
		fil.rotation_degrees.z = 3.5 if (ti % 2 == 0) else -3.5
		fil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_arc_filaments.append(fil)
		District07Dressing.create_hv_arc_sparks(_world_root, Vector3(tx, 5.32, -4.15))

		var arc_l := OmniLight3D.new()
		arc_l.light_color = Color("#4ae8ff")
		arc_l.light_energy = 2.45
		arc_l.omni_range = 14.0
		arc_l.light_volumetric_fog_energy = 0.25
		arc_l.position = Vector3(tx, 4.4, -1.4)
		_world_root.add_child(arc_l)
		_arc_lights.append(arc_l)

	for cbi in range(3):
		var cbx := 330.0 + float(cbi) * 12.0
		District07Dressing.spawn_capacitor_bank(_world_root, "SubstationCapBank_%d" % cbi, Vector3(cbx, SIDEWALK_Y, -3.45), _arc_mats)

	District07Dressing.spawn_substation_floor_conduits(_world_root, transformer_xs, 342.0)

	for cy in [4.75, 5.38]:
		var bus := _create_visual_box("HVConduitBus_%d" % int(cy * 10), Vector3(46.0, 0.085, 0.085), Vector3(342.0, cy, -3.75), hv_cyan_mat)
		bus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Dramatic Stormy Dusk Arena Floodlights (warm sodium center + electric cyan flanks)
	for ax in [328.0, 344.0, 358.0]:
		var arena_spot := SpotLight3D.new()
		arena_spot.light_color = Color("#ffbd74") if int(ax) == 344 else Color("#7cd8ff")
		arena_spot.light_energy = 7.8
		arena_spot.light_volumetric_fog_energy = 0.42
		arena_spot.spot_range = 22.0
		arena_spot.spot_angle = 50.0
		arena_spot.position = Vector3(ax, 10.6, 0.45)
		arena_spot.rotation_degrees = Vector3(-84.0, 0.0, 0.0)
		_world_root.add_child(arena_spot)

	_spawn_weathered_sign("Sign_HVWarn_1", "DANGER // 440KV DOCK", Vector3(320.5, 2.05, -2.58), Vector2(2.2, 0.62), Color("#ffd04a"), Color("#12161c"), 128)
	_spawn_weathered_sign("Sign_HVWarn_2", "FREIGHT BOSS ARENA", Vector3(341.0, 2.05, -2.58), Vector2(2.2, 0.60), Color("#ffd04a"), Color("#12161c"), 128)
	_spawn_weathered_sign("Sign_HVWarn_3", "SPIRE ACCESS ONLY", Vector3(361.5, 2.05, -2.58), Vector2(2.1, 0.62), Color("#ff685c"), Color("#160e12"), 128)
	_spawn_weathered_sign("Sign_DockyardArena", "PORT 07 // FREIGHT ARENA", Vector3(338.0, 5.10, -3.15), Vector2(6.0, 1.00), Color("#4ee8ff"), Color("#0d1520"), 152)

	# Sleek Illuminated Glass-Framed SPIRE LIFT A3 Dockside Executive Terminal (X = +372..+384)
	_build_illuminated_spire_lift_a3_terminal()

	# Interactive Spire Lift Console at X = +372.0 (100% preserved!)
	var spire_lift := _spawn_prop(InteractableProp.PropKind.SPIRE_LIFT, Vector3(372.0, 0.0, -1.15), {
		"title": "SPIRE LIFT A3"
	})
	spire_lift.name = "D07SpireLiftConsole"

	# Post-Boss Substation Vault Crate at X = +367.5
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(367.5, 0.0, -1.25), {
		"title": "Dockyard Terminal Vault", "scrap": 30, "credits": 100, "chips": 2, "stims": 1
	})

	_check_varken_deployment()


func _build_illuminated_spire_lift_a3_terminal() -> void:
	var lift_root := Node3D.new()
	lift_root.name = "SpireLiftA3TerminalStructure"
	lift_root.add_to_group("d07_spire_lift_structure")
	_world_root.add_child(lift_root)

	var titanium_trim := District07Dressing.make_matte_mat(Color("#44505c"), 0.34, 0.80)
	var amber_rail_mat := _make_emissive_mat(Color("#ffd47c"), Color("#ff9c38"), 2.35)
	var cyan_guide_mat := _make_emissive_mat(Color("#8cf6ff"), Color("#42dcf2"), 2.05)

	var glass_mat := StandardMaterial3D.new()
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.albedo_color = Color(0.50, 0.76, 0.90, 0.24)
	glass_mat.roughness = 0.08
	glass_mat.metallic = 0.35
	glass_mat.emission_enabled = true
	glass_mat.emission = Color("#366d80")
	glass_mat.emission_energy_multiplier = 0.45

	var qm := get_node_or_null("/root/QuestManager")
	var unlocked := GameState.varken_defeated or (qm != null and (bool(qm.get("act2_completed")) or bool(qm.call("is_quest_completed", "act2_03_lazarus_substation")) or bool(qm.get("has_spire_cipher"))))
	var seal_col := Color("#43f08c") if unlocked else Color("#ff4256")
	_spire_lift_seal_mat = _make_emissive_mat(seal_col.lightened(0.15), seal_col, 2.15)
	_beacon_mats.append(_spire_lift_seal_mat)

	# 1. Illuminated Overhead Spire Dockside Transit Arch Gantry framing X = +372.0
	_create_visual_box("SpireArchPillarBack", Vector3(0.68, 7.2, 0.68), Vector3(372.0, 3.6, -2.55), _mat_crane_yellow, lift_root)
	_create_visual_box("SpireArchPillarEast", Vector3(0.68, 7.2, 0.68), Vector3(382.5, 3.6, -2.55), _mat_crane_yellow, lift_root)
	_create_visual_box("SpireArchHeader", Vector3(11.8, 0.82, 1.65), Vector3(377.2, 7.15, -2.15), titanium_trim, lift_root)
	_create_visual_box("SpireArchSealBar", Vector3(10.6, 0.16, 0.14), Vector3(377.2, 6.62, -1.32), _spire_lift_seal_mat, lift_root)
	_spawn_weathered_sign("Sign_SpireLiftA3", "SPIRE LIFT A3 // DOCK TERMINAL", Vector3(377.2, 4.95, -1.85), Vector2(6.5, 1.05), Color("#ffbe5c"), Color("#0d1520"), 172)

	# 2. Towering Glass-Framed Elevator Shaft & Illuminated Cab (X = 378.5, Z = -3.6)
	var sx := 378.5
	var sz := -3.6
	_create_visual_box("LiftDeckPad", Vector3(8.5, 0.24, 3.0), Vector3(sx, 0.12, -3.55), titanium_trim, lift_root)
	for ox in [-2.8, 2.8]:
		for oz in [-1.5, 1.5]:
			_create_visual_box("ShaftCol_%d_%d" % [int(ox * 10), int(oz * 10)], Vector3(0.36, 20.0, 0.36), Vector3(sx + ox, 10.0, sz + oz), _mat_dark_steel, lift_root)
		var rail := _create_visual_box("ShaftLightRail_%d" % int(ox * 10), Vector3(0.10, 19.2, 0.10), Vector3(sx + ox * 0.88, 9.8, sz + 1.42), amber_rail_mat if ox < 0.0 else cyan_guide_mat, lift_root)
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ry in [3.4, 6.8, 10.2, 13.6, 17.0]:
		_create_visual_box("ShaftRingF_%d" % int(ry), Vector3(5.8, 0.20, 0.20), Vector3(sx, ry, sz + 1.50), titanium_trim, lift_root)
		_create_visual_box("ShaftRingB_%d" % int(ry), Vector3(5.8, 0.20, 0.20), Vector3(sx, ry, sz - 1.50), titanium_trim, lift_root)
	var front_glass := _create_visual_box("ShaftGlassFront", Vector3(5.2, 18.8, 0.06), Vector3(sx, 9.6, sz + 1.46), glass_mat, lift_root)
	front_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box("LiftCabFloor", Vector3(4.6, 0.26, 2.4), Vector3(sx, 0.35, sz), titanium_trim, lift_root)
	_create_visual_box("LiftCabRoof", Vector3(4.6, 0.28, 2.4), Vector3(sx, 3.65, sz), titanium_trim, lift_root)
	_create_visual_box("LiftCabBack", Vector3(4.5, 3.2, 0.16), Vector3(sx, 2.0, sz - 1.15), _mat_dark_steel, lift_root)
	var cab_glow := _create_visual_box("LiftCabInteriorLight", Vector3(3.8, 0.16, 1.4), Vector3(sx, 3.46, sz), amber_rail_mat, lift_root)
	cab_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cab_trim := _create_visual_box("LiftCabStatusStrip", Vector3(4.2, 0.12, 0.08), Vector3(sx, 2.15, sz - 1.04), _spire_lift_seal_mat, lift_root)
	cab_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 3. Low-Profile Illuminated Pier-End Glass Barrier at X = 384.4
	for bz in [-1.8, 0.6]:
		_create_visual_box("EastStanchion_%d" % int(bz * 10), Vector3(0.28, 3.6, 0.28), Vector3(384.4, 1.8, bz), _mat_crane_yellow, lift_root)
	_create_visual_box("EastGlassGuard", Vector3(0.08, 2.8, 2.6), Vector3(384.4, 1.5, -0.6), glass_mat, lift_root)
	_create_visual_box("EastBarrierLight", Vector3(0.14, 0.12, 2.6), Vector3(384.4, 3.4, -0.6), amber_rail_mat, lift_root)

	var lift_key := OmniLight3D.new()
	lift_key.name = "SpireLiftWarmKey"
	lift_key.light_color = Color("#ffc274")
	lift_key.light_energy = 3.5
	lift_key.omni_range = 15.5
	lift_key.light_volumetric_fog_energy = 0.28
	lift_key.position = Vector3(376.5, 4.2, -0.4)
	lift_root.add_child(lift_key)

	_spire_lift_status_light = OmniLight3D.new()
	_spire_lift_status_light.name = "SpireLiftStatusLight"
	_spire_lift_status_light.light_color = seal_col
	_spire_lift_status_light.light_energy = 2.6
	_spire_lift_status_light.omni_range = 11.0
	_spire_lift_status_light.light_volumetric_fog_energy = 0.22
	_spire_lift_status_light.position = Vector3(372.5, 2.8, -0.6)
	lift_root.add_child(_spire_lift_status_light)


# ==============================================================================
# HARBOR HIGH-MAST FLOODLIGHT TOWERS, POWER SUBSTATION FAULTS & QUAY LAMPS
# ==============================================================================

func _build_harbor_floodlights_and_power_grid() -> void:
	# Towering Harbor Sodium Floodlight Masts along the quay apron (Z = -4.95, clear of ocean vistas!)
	for tx in [16.0, 62.0, 148.0, 204.0, 250.0, 314.0, 366.0]:
		District07Dressing.spawn_harbor_floodlight_tower(_world_root, "HarborFloodTower_%d" % int(tx), Vector3(tx, SIDEWALK_Y, -4.95), _mat_crane_hazard, _beacon_mats)

	# Subtle Electrical Spark Faults near Crane Substations (strictly Z <= -2.55)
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

	# Practical Dockside Sodium Lamps casting crisp pools onto wet Concrete034 puddles
	for lx in [12.0, 33.0, 59.0, 152.0, 186.0, 210.0, 246.0, 282.0, 314.0]:
		var l := OmniLight3D.new()
		l.light_color = Color("#ffaa4a")
		l.light_energy = 2.05
		l.omni_range = 12.5
		l.light_volumetric_fog_energy = 0.16
		l.position = Vector3(lx, 4.85, -1.05)
		_world_root.add_child(l)
		if int(lx) == 186 or int(lx) == 282:
			_flicker_lights.append(l)


# ==============================================================================
# MARITIME DUSK SEA-MIST ATMOSPHERE & STEAM VENTS (ZERO RAIN, ZERO Z>+1.6 OCCLUSION!)
# ==============================================================================

func _build_harbor_atmosphere() -> void:
	# Dockside thermal grate vents along curb (strictly Z = -2.48)
	for sx in [10.0, 56.0, 96.0, 146.0, 196.0, 248.0, 298.0, 354.0]:
		_spawn_steam_vent(Vector3(sx, SIDEWALK_Y, -2.48))

	# Cool Stormy Petrol-Blue Sea-Mist Drift Bands hovering softly above the quay sea wall (strictly background Z = -6.8!)
	var mist_col := Color("#4e7894")
	District07Dressing.spawn_drifting_mist_band(_world_root, "HarborSeaMist_S1", Vector3(24.0, 1.4, -6.8), 64.0, mist_col)
	District07Dressing.spawn_drifting_mist_band(_world_root, "HarborSeaMist_S2", Vector3(108.0, 1.5, -6.8), 86.0, mist_col)
	District07Dressing.spawn_drifting_mist_band(_world_root, "HarborSeaMist_S3", Vector3(198.0, 1.5, -6.8), 84.0, mist_col)
	District07Dressing.spawn_drifting_mist_band(_world_root, "HarborSeaMist_S4", Vector3(280.0, 1.6, -6.8), 72.0, mist_col)
	District07Dressing.spawn_drifting_mist_band(_world_root, "HarborSeaMist_S5", Vector3(348.0, 1.6, -6.8), 68.0, mist_col)

	# Keep Z > +1.6 100% unobstructed (Zero camera occlusion!)
	District07Dressing.build_foreground_parallax_framing(_backdrop_root)


# ==============================================================================
# LAYERS 2 & 3: VAST 3D OCEAN, CARGO CONTAINER SHIPS & ILLUMINATED CRUISE LINERS
# ==============================================================================

func _build_ocean_and_ships_vista() -> void:
	District07HarborVista.build_ocean_and_maritime_vista(_backdrop_root, _get_harbor_mat_dict(), _get_anim_handles_dict())


# ==============================================================================
# HELPERS: STAIRS, LADDERS, PROPS, NPCS, ENEMIES, SIGNS, VEHICLES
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
	var hull_fill := OmniLight3D.new()
	hull_fill.light_color = Color("#ff9c4c")
	hull_fill.light_energy = 2.35
	hull_fill.omni_range = 11.5
	hull_fill.light_volumetric_fog_energy = 0.16
	hull_fill.position = Vector3(-0.5, 3.2, 2.1)
	convoy.add_child(hull_fill)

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
	wreck_light.light_color = Color("#ff7638")
	wreck_light.light_energy = 2.1
	wreck_light.omni_range = 8.5
	wreck_light.light_volumetric_fog_energy = 0.22
	wreck_light.position = Vector3(2.5, 1.8, 1.1)
	convoy.add_child(wreck_light)
	_fire_lights.append(wreck_light)

	if DisplayServer.get_name() != "headless":
		var smoke := VfxFactory.create_steam_particles("fire_smoke")
		smoke.position = Vector3(2.2, 2.0, 0.15)
		convoy.add_child(smoke)


func _build_walkable_catwalk_stairs(prefix: String, x_start: float, x_end: float, y_bottom: float, y_top: float, z_center: float) -> void:
	var span := absf(x_end - x_start)
	var height := y_top - y_bottom
	var step_count := 14
	var dx := (x_end - x_start) / float(step_count)
	var dy := height / float(step_count)
	var step_w := absf(dx) + 0.08

	for si in range(step_count):
		var sx := x_start + dx * (float(si) + 0.5)
		var sy := y_bottom + dy * float(si + 1)
		_create_visual_box("%s_Step_%d" % [prefix, si], Vector3(step_w, 0.12, 2.05), Vector3(sx, sy - 0.06, z_center), _mat_catwalk_grate)

	var mid_x := (x_start + x_end) * 0.5
	var mid_y := (y_bottom + y_top) * 0.5
	var slope_len := sqrt(span * span + height * height)
	var slope_angle := atan2(height, span) * (1.0 if x_end > x_start else -1.0)
	for sz_off in [-0.98, 0.98]:
		var stringer := _create_visual_box("%s_Stringer_%d" % [prefix, int(sz_off * 100)], Vector3(slope_len, 0.22, 0.12), Vector3(mid_x, mid_y - 0.14, z_center + sz_off), _mat_crane_yellow)
		stringer.rotation.z = slope_angle
		var rail := _create_visual_box("%s_Rail_%d" % [prefix, int(sz_off * 100)], Vector3(slope_len, 0.08, 0.08), Vector3(mid_x, mid_y + 0.88, z_center + sz_off), _mat_crane_yellow)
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
	fl.light_color = Color("#ff8a3c")
	fl.light_energy = 2.15
	fl.omni_range = 7.2
	fl.light_volumetric_fog_energy = 0.14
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
	var grate := _create_visual_box("SteamGrate_%d" % int(pos.x), Vector3(0.75, 0.06, 0.50), pos + Vector3(0.0, 0.03, 0.0), _mat_catwalk_grate)
	grate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grate.add_to_group("d07_decorative_props")
	var steam := VfxFactory.create_steam_particles("sewer_grate")
	steam.position = pos + Vector3(0.0, 0.14, 0.0)
	_world_root.add_child(steam)


func _spawn_chain_link_fence(pos: Vector3, width: float, height: float) -> void:
	var fence := _create_visual_box("ChainFence", Vector3(width, height, 0.03), pos + Vector3(0, height * 0.5, 0), PixelArtFactory.get_fence_material())
	fence.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_cylinder("FencePostL", 0.045, height, pos + Vector3(-width * 0.5, height * 0.5, 0), Vector3.ZERO, _mat_dark_steel)
	_create_cylinder("FencePostR", 0.045, height, pos + Vector3(width * 0.5, height * 0.5, 0), Vector3.ZERO, _mat_dark_steel)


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

	var resolved_w := width_px if width_px > 0 else maxi(112, label.length() * 6 + 18)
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


func _spawn_enforcer(pos: Vector3, archetype: String = "d07_marauder", title: String = "DOCKYARD RAIDER") -> EnemyEnforcer:
	var en := ENEMY_ENFORCER_SCRIPT.new() as EnemyEnforcer
	en.enemy_archetype = archetype
	en.enemy_title = title
	en.position = pos
	_entities_root.add_child(en)
	en.global_position = pos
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
	dr.enemy_title = "HARBOR WELDER DRONE"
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
	mat.roughness = 0.42
	return mat
