class_name DistrictBuilder
extends Node3D

## Builds the expansive 5-District 2.5D city (X: -28 .. +195):
## 1. Rooftop Safehouse (-28..+8) with Upgrade Pads, Wardrobe/Mirror & Metro Lift
## 2. Neon Rain Alley (+8..+48) with Fixer Kael, storefronts, pushable dumpster, Security Gate
## 3. Expanded Tokyo/Beijing Night Market Strip (+48..+128) with 7 warm storefronts, Sora, Dr. Mara & Catwalks
## 4. Industrial Underpass & Cargo Yard (+128..+165) with Bridge Piers, Containers, Vance & Upper Catwalk
## 5. Transit Overpass & Boss Plaza (+165..+195) with Metro Line 04 Entrance, Boss & Metro Fast-Travel

signal safehouse_pad_requested(station_id: String)
signal npc_dialogue_requested(npc: Node3D)
signal wardrobe_requested
signal metro_requested(station_id: String)
signal portal_requested(target_pos: Vector3, enter_interior: bool)

const ENEMY_ENFORCER_SCRIPT := preload("res://src/entities/enemies/enemy_enforcer.gd")
const ENEMY_BOSS_SCRIPT := preload("res://src/entities/enemies/enemy_boss.gd")
const ENEMY_DRONE_SCRIPT := preload("res://src/entities/enemies/enemy_drone.gd")
const NPC_CONTACT_SCRIPT := preload("res://src/entities/npcs/npc_contact.gd")
const BG_CITIZEN_SCRIPT := preload("res://src/entities/npcs/background_citizen.gd")
const LADDER_SCRIPT := preload("res://src/world/ladder_3d.gd")
const SKYLINE_BACKDROP_SCRIPT := preload("res://src/world/skyline_backdrop_builder.gd")

const SKY_SPAN_MIN: float = -36.0
const SKY_SPAN_MAX: float = 296.0
const WORLD_MIN_X: float = -165.0
const WORLD_MAX_X: float = 220.0
const UNDERGROUND_Y: float = -5.5
const CLINIC_INTERIOR_Y: float = -22.0
const CLINIC_STREET_X: float = 60.0
const TMART_INTERIOR_Y: float = -36.0
const TMART_STREET_X: float = 144.2
const ANIM_CULL_DIST_X: float = 65.0

var _world_root: Node3D
var _props_root: Node3D
var _entities_root: Node3D
var _backdrop_root: Node3D

var _rooftop_pilot_lights: Array[OmniLight3D] = []
var _rooftop_bulb_mats: Array[StandardMaterial3D] = []
var _rooftop_monitor_mats: Array[StandardMaterial3D] = []
var _rooftop_monitor_lights: Array[OmniLight3D] = []
var _metro_lock_bars: Array[StandardMaterial3D] = []
var _fire_lights: Array[OmniLight3D] = []
var _emergency_lights: Array[OmniLight3D] = []
var _beacon_mats: Array[StandardMaterial3D] = []
var _hover_traffic: Array[Dictionary] = []
var _underpass_traffic: Array[Dictionary] = []
var _bg_traffic: Array[Dictionary] = []
var _rooftop_fans: Array[Node3D] = []
var _windmill_rotors: Array[Dictionary] = []
var _perimeter_beacons: Array[Node3D] = []
var _outskirts_pollen_emitters: Array[GPUParticles3D] = []
var _field_bird_flocks: Array[Dictionary] = []
var _scarecrow_sleeves: Array[Node3D] = []
var _interactive_wheat_mats: Array[ShaderMaterial] = []
var _wheat_last_player_pos: Vector3 = Vector3(9999.0, 0.0, 9999.0)
var _wheat_last_comp_pos: Vector3 = Vector3(9999.0, 0.0, 9999.0)
var _wheat_player_vel_smooth: Vector2 = Vector2.ZERO
var _wheat_comp_vel_smooth: Vector2 = Vector2.ZERO
var _wheat_wake_boost: float = 0.0
var _wheat_interact_active: bool = false
var _wheat_sent_player_pos: Vector3 = Vector3(9999.0, 0.0, 9999.0)
var _wheat_sent_player_vel: Vector2 = Vector2.ZERO
var _wheat_sent_player_spd: float = -1.0
var _wheat_sent_wake_boost: float = -1.0
var _wheat_sent_comp_pos: Vector3 = Vector3(9999.0, 0.0, 9999.0)
var _wheat_sent_comp_vel: Vector2 = Vector2.ZERO
var _wheat_sent_comp_spd: float = -1.0
var _cached_player: Node3D = null
var _cached_kairo: Node3D = null
var _bunker_drip_emitters: Array[GPUParticles3D] = []
var _tmart_crt_mats: Array[StandardMaterial3D] = []
var _fx_time: float = 0.0

var _market_mara_node: NPCContact
var _rooftop_mara_node: NPCContact
var _kairo_recruit_npc: NPCContact
var _shaft_hatch_bodies: Dictionary = {}
var _cargo_gate: InteractableProp
var _cargo_searchlight: InteractableProp
var _elevated_clearances: Array[AABB] = []
var _streetlamp_records: Array[Dictionary] = []
var _foreground_buildings: Array[Dictionary] = []
var _metro_rumble_stream: AudioStreamWAV = null
var _skyline_backdrop: SkylineBackdropBuilder = null
var _menu_showcase_mode: bool = false
var _menu_showcase_zone: String = ""


func build_district() -> Vector3:
	PixelArtFactory.ensure_initialized()
	_menu_showcase_mode = false
	_menu_showcase_zone = ""

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_rooftop_pilot_lights.clear()
	_rooftop_bulb_mats.clear()
	_rooftop_monitor_mats.clear()
	_rooftop_monitor_lights.clear()
	_metro_lock_bars.clear()
	_fire_lights.clear()
	_emergency_lights.clear()
	_beacon_mats.clear()
	_hover_traffic.clear()
	_underpass_traffic.clear()
	_bg_traffic.clear()
	_rooftop_fans.clear()
	_windmill_rotors.clear()
	_perimeter_beacons.clear()
	_outskirts_pollen_emitters.clear()
	_field_bird_flocks.clear()
	_scarecrow_sleeves.clear()
	_interactive_wheat_mats = PixelArtFactory.get_all_interactive_wheat_materials()
	_wheat_last_player_pos = Vector3(9999.0, 0.0, 9999.0)
	_wheat_last_comp_pos = Vector3(9999.0, 0.0, 9999.0)
	_wheat_player_vel_smooth = Vector2.ZERO
	_wheat_comp_vel_smooth = Vector2.ZERO
	_wheat_wake_boost = 0.0
	_wheat_interact_active = false
	_wheat_sent_player_pos = Vector3(9999.0, 0.0, 9999.0)
	_wheat_sent_player_vel = Vector2.ZERO
	_wheat_sent_player_spd = -1.0
	_wheat_sent_wake_boost = -1.0
	_wheat_sent_comp_pos = Vector3(9999.0, 0.0, 9999.0)
	_wheat_sent_comp_vel = Vector2.ZERO
	_wheat_sent_comp_spd = -1.0
	_cached_player = null
	_cached_kairo = null
	_bunker_drip_emitters.clear()
	_tmart_crt_mats.clear()
	_market_mara_node = null
	_rooftop_mara_node = null
	_shaft_hatch_bodies.clear()
	_cargo_gate = null
	_cargo_searchlight = null
	_elevated_clearances.clear()
	_streetlamp_records.clear()
	_foreground_buildings.clear()
	if _skyline_backdrop == null:
		_skyline_backdrop = SKYLINE_BACKDROP_SCRIPT.new()
	_skyline_backdrop.clear()

	_world_root = Node3D.new()
	_world_root.name = "Architecture"
	add_child(_world_root)

	_props_root = Node3D.new()
	_props_root.name = "PropsAndPads"
	add_child(_props_root)

	_entities_root = Node3D.new()
	_entities_root.name = "Entities"
	add_child(_entities_root)

	_backdrop_root = Node3D.new()
	_backdrop_root.name = "ParallaxBackdrop"
	add_child(_backdrop_root)

	_build_depth_corridor_and_road()
	_build_biome_1_outskirts()
	_build_district_1_rooftop()
	_build_district_2_neon_alley()
	_build_district_3_night_market()
	_build_district_4_cargo_yard()
	_build_district_5_boss_plaza()
	_build_underground_sewers()
	_build_clinic_interior()
	_build_biome_4_tmart_interior()
	_build_midground_city_layer()
	_build_background_promenade_life()
	_build_parallax_megacity()
	_build_foreground_curb_silhouettes()

	if not GameState.station_built.is_connected(_on_station_built):
		GameState.station_built.connect(_on_station_built)
	if not GameState.bounty_wave_requested.is_connected(_spawn_bounty_wave):
		GameState.bounty_wave_requested.connect(_spawn_bounty_wave)
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_signal("quests_changed") and not qm.is_connected("quests_changed", _sync_metro_lock_bars):
		qm.connect("quests_changed", _sync_metro_lock_bars)

	_register_zone_spawn_markers()
	if GameState.stations.get("power_generator", false):
		_on_station_built("power_generator")
	_sync_metro_lock_bars()

	return Vector3(-12.0, 4.05, -0.3)


func build_main_menu_backdrop(zone_mode: String = "d01_streets") -> void:
	## Builds a live District 01 / Sewer / Outskirts environment in pure cinematic showcase mode:
	## NO enemies, NO interactive gameplay prompts/HUD/NPC markers, NO QuestManager/GameState hooks.
	## zone_mode: "d01_streets" | "d01_sewer" | "outskirts"
	PixelArtFactory.ensure_initialized()
	_menu_showcase_mode = true
	_menu_showcase_zone = zone_mode

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_rooftop_pilot_lights.clear()
	_rooftop_bulb_mats.clear()
	_rooftop_monitor_mats.clear()
	_rooftop_monitor_lights.clear()
	_metro_lock_bars.clear()
	_fire_lights.clear()
	_emergency_lights.clear()
	_beacon_mats.clear()
	_hover_traffic.clear()
	_underpass_traffic.clear()
	_bg_traffic.clear()
	_rooftop_fans.clear()
	_windmill_rotors.clear()
	_perimeter_beacons.clear()
	_outskirts_pollen_emitters.clear()
	_field_bird_flocks.clear()
	_scarecrow_sleeves.clear()
	_interactive_wheat_mats = PixelArtFactory.get_all_interactive_wheat_materials() if zone_mode == "outskirts" else ([] as Array[ShaderMaterial])
	_wheat_last_player_pos = Vector3(9999.0, 0.0, 9999.0)
	_wheat_last_comp_pos = Vector3(9999.0, 0.0, 9999.0)
	_wheat_player_vel_smooth = Vector2.ZERO
	_wheat_comp_vel_smooth = Vector2.ZERO
	_wheat_wake_boost = 0.0
	_wheat_interact_active = false
	_wheat_sent_player_pos = Vector3(9999.0, 0.0, 9999.0)
	_wheat_sent_player_vel = Vector2.ZERO
	_wheat_sent_player_spd = -1.0
	_wheat_sent_wake_boost = -1.0
	_wheat_sent_comp_pos = Vector3(9999.0, 0.0, 9999.0)
	_wheat_sent_comp_vel = Vector2.ZERO
	_wheat_sent_comp_spd = -1.0
	_cached_player = null
	_cached_kairo = null
	_bunker_drip_emitters.clear()
	_tmart_crt_mats.clear()
	_market_mara_node = null
	_rooftop_mara_node = null
	_kairo_recruit_npc = null
	_shaft_hatch_bodies.clear()
	_cargo_gate = null
	_cargo_searchlight = null
	_elevated_clearances.clear()
	_streetlamp_records.clear()
	_foreground_buildings.clear()
	if _skyline_backdrop == null:
		_skyline_backdrop = SKYLINE_BACKDROP_SCRIPT.new()
	_skyline_backdrop.clear()

	_world_root = Node3D.new()
	_world_root.name = "Architecture"
	add_child(_world_root)

	_props_root = Node3D.new()
	_props_root.name = "PropsAndPads"
	add_child(_props_root)

	_entities_root = Node3D.new()
	_entities_root.name = "Entities"
	add_child(_entities_root)

	_backdrop_root = Node3D.new()
	_backdrop_root.name = "ParallaxBackdrop"
	add_child(_backdrop_root)

	if zone_mode == "d01_sewer":
		_build_underground_sewers()
		# Enclose foreground ceiling & right-side concrete tunnel wall so menu cameras sit inside a full 3D tunnel
		var bunker_conc := PixelArtFactory.get_bunker_concrete_material()
		var fg_ceil := _create_visual_box("MenuSewerCeilExt", Vector3(150.0, 0.42, 3.0), Vector3(92.0, -1.22, 2.85), bunker_conc)
		fg_ceil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fg_wall := _create_visual_box("MenuSewerFrontWall", Vector3(150.0, 5.4, 0.8), Vector3(92.0, -3.0, 2.95), bunker_conc)
		fg_wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for ax in range(20, 166, 6):
			var fcol := _create_visual_box("MenuSewerFrontCol_%d" % ax, Vector3(0.55, 4.3, 0.45), Vector3(float(ax), -3.35, 2.45), bunker_conc)
			fcol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return

	if zone_mode == "outskirts":
		var out_mat := PixelArtFactory.get_outskirts_ground_material()
		_create_visual_box("OutskirtsGroundFront", Vector3(230.0, 1.0, 9.2), Vector3(-67.0, -0.5, 4.35), out_mat)
		_create_visual_box("OutskirtsGroundBack", Vector3(230.0, 1.0, 2.95), Vector3(-67.0, -0.5, -1.725), out_mat)
		var out_north := _create_visual_box("OutskirtsTerrainNorth", Vector3(270.0, 0.5, 66.0), Vector3(-95.0, -0.29, -36.1), out_mat, _backdrop_root)
		out_north.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var out_south := _create_visual_box("OutskirtsTerrainSouth", Vector3(260.0, 0.5, 14.0), Vector3(-95.0, -0.25, 13.2), out_mat, _backdrop_root)
		out_south.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_build_biome_1_outskirts()
		_build_parallax_megacity()
		return

	# Default: "d01_streets" — full District 01 wet-asphalt streets, Neon Alley, Night Market, Cargo Yard & Metro Plaza
	_create_visual_box("StreetAsphaltFrontW", Vector3(72.5, 1.0, 3.85), Vector3(8.25, -0.5, 1.675), PixelArtFactory.get_asphalt_material())
	_create_visual_box("StreetAsphaltFrontE", Vector3(180.5, 1.0, 3.85), Vector3(141.75, -0.5, 1.675), PixelArtFactory.get_asphalt_material())

	# Seamless foreground wet-asphalt extension toward camera (+Z = 3.60 .. 13.60) across full District 01 span
	var fg_road_ext := _create_visual_box("MenuWetAsphaltForegroundExt", Vector3(264.0, 1.0, 10.0), Vector3(102.0, -0.502, 8.60), PixelArtFactory.get_bg_asphalt_material())
	fg_road_ext.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var back_spans := [
		[-28.0, 44.5],
		[51.5, 232.0],
	]
	for idx in range(back_spans.size()):
		var x0 := float(back_spans[idx][0])
		var x1 := float(back_spans[idx][1])
		_create_visual_box("StreetAsphaltBack_%d" % idx, Vector3(x1 - x0, 1.0, 2.95), Vector3((x0 + x1) * 0.5, -0.5, -1.725), PixelArtFactory.get_asphalt_material())

	for idx in range(2):
		var sx0 := -28.0 if idx == 0 else 51.5
		var sx1 := 44.5 if idx == 0 else 232.0
		var sw := sx1 - sx0
		var scx := (sx0 + sx1) * 0.5
		_create_visual_box("BackSidewalk_%d" % idx, Vector3(sw, 0.12, 1.1), Vector3(scx, 0.06, -2.65), PixelArtFactory.get_concrete_material())

	_spawn_underpass_bridge_and_sunken_road()
	_build_district_1_rooftop()
	_build_district_2_neon_alley()
	_build_district_3_night_market()
	_build_district_4_cargo_yard()
	_build_district_5_boss_plaza()
	_build_midground_city_layer()
	_build_background_promenade_life()
	_build_parallax_megacity()


func _register_zone_spawn_markers() -> void:
	var zm := get_node_or_null("/root/ZoneManager")
	if zm == null:
		return
	if zm.has_method("clear_spawn_markers"):
		zm.call("clear_spawn_markers")
	var markers := {
		"outskirts": Vector3(-70.0, 0.05, -0.3),
		"outskirts_sanctuary_gate": Vector3(-150.0, 0.05, -0.3),
		"safehouse": Vector3(0.4, 4.05, -0.3),
		"alley": Vector3(11.0, 0.05, -0.3),
		"market": Vector3(78.2, 0.05, 0.1),
		"cargo": Vector3(144.8, 0.05, 0.1),
		"plaza": Vector3(188.5, 0.05, 0.1),
		"tmart": Vector3(131.0, -35.95, -0.3)
	}
	var spawn_root := Node3D.new()
	spawn_root.name = "ZoneSpawns"
	_world_root.add_child(spawn_root)
	for zid in markers.keys():
		var m := Marker3D.new()
		m.name = "spawn_" + str(zid)
		m.position = markers[zid] as Vector3
		m.set_meta("zone_id", zid)
		m.add_to_group("zone_spawn_markers")
		spawn_root.add_child(m)
		if zm.has_method("register_spawn_marker"):
			zm.call("register_spawn_marker", zid, m.position)
	if not str(zm.get("pending_spawn_zone_id")).is_empty() and zm.has_method("complete_pending_scene_spawn"):
		zm.call_deferred("complete_pending_scene_spawn")


func _sync_metro_lock_bars() -> void:
	var qm := get_node_or_null("/root/QuestManager")
	var unlocked := qm != null and bool(qm.call("is_metro_unlocked"))
	var col := Color("#4ecdc4") if unlocked else Color("#e04553")
	for mat in _metro_lock_bars:
		mat.albedo_color = col
		mat.emission = col
		mat.emission_energy_multiplier = 1.45 if unlocked else 1.15


func _process(delta: float) -> void:
	_fx_time += delta

	var cam_x := _get_active_camera_x()
	var has_cam := not is_nan(cam_x)

	for i in range(_fire_lights.size()):
		var fl := _fire_lights[i]
		if is_instance_valid(fl) and fl.visible:
			if has_cam and absf(fl.global_position.x - cam_x) > ANIM_CULL_DIST_X:
				continue
			var flicker := 0.8 + 0.25 * sin(_fx_time * (11.5 + float(i) * 2.3)) + 0.15 * sin(_fx_time * 23.0 + float(i))
			fl.light_energy = 2.1 * flicker

	for i in range(_emergency_lights.size()):
		var light := _emergency_lights[i]
		if is_instance_valid(light) and light.visible:
			if has_cam and absf(light.global_position.x - cam_x) > ANIM_CULL_DIST_X:
				continue
			var wave := sin(_fx_time * (7.0 + float(i) * 3.1)) + 0.5 * sin(_fx_time * 19.3 + float(i))
			light.light_energy = 1.25 if wave > -0.8 else 0.40

	for i in range(_beacon_mats.size()):
		var bmat := _beacon_mats[i]
		var pulse := 0.25 + 0.75 * maxf(0.0, sin(_fx_time * 2.6 + float(i) * 1.4))
		bmat.emission_energy_multiplier = 0.4 + 1.4 * pulse

	for item in _hover_traffic:
		var sp := item["node"] as Node3D
		if not is_instance_valid(sp):
			continue
		var sim_x: float = float(item["sim_x"]) if item.has("sim_x") else sp.position.x
		var spd: float = float(item["speed"])
		sim_x += spd * delta
		if spd > 0.0 and sim_x > SKY_SPAN_MAX:
			sim_x = SKY_SPAN_MIN
		elif spd < 0.0 and sim_x < SKY_SPAN_MIN:
			sim_x = SKY_SPAN_MAX
		item["sim_x"] = sim_x
		var is_near := (not has_cam) or absf(sim_x - cam_x) <= ANIM_CULL_DIST_X
		if is_near or bool(item.get("was_near", true)):
			item["was_near"] = is_near
			sp.position.x = sim_x

	for car_item in _underpass_traffic:
		var cnode := car_item["node"] as Node3D
		if not is_instance_valid(cnode):
			continue
		var sim_x: float = float(car_item["sim_x"]) if car_item.has("sim_x") else cnode.position.x
		var cspd: float = float(car_item["speed"])
		var loop_min: float = float(car_item["loop_min"])
		var loop_max: float = float(car_item["loop_max"])
		sim_x += cspd * delta
		if cspd > 0.0 and sim_x > loop_max:
			sim_x = loop_min
		elif cspd < 0.0 and sim_x < loop_min:
			sim_x = loop_max
		car_item["sim_x"] = sim_x
		var is_near := (not has_cam) or absf(sim_x - cam_x) <= ANIM_CULL_DIST_X
		if is_near or bool(car_item.get("was_near", true)):
			car_item["was_near"] = is_near
			var vis_min: float = float(car_item["vis_min"])
			var vis_max: float = float(car_item["vis_max"])
			cnode.position.x = sim_x
			var want_vis := (sim_x >= vis_min and sim_x <= vis_max)
			if cnode.visible != want_vis:
				cnode.visible = want_vis

	for bg_item in _bg_traffic:
		var bnode := bg_item["node"] as Node3D
		if not is_instance_valid(bnode):
			continue
		var sim_x: float = float(bg_item["sim_x"]) if bg_item.has("sim_x") else bnode.position.x
		var bspd: float = float(bg_item["speed"])
		var bmin: float = float(bg_item["loop_min"])
		var bmax: float = float(bg_item["loop_max"])
		sim_x += bspd * delta
		if bspd > 0.0 and sim_x > bmax:
			sim_x = bmin
		elif bspd < 0.0 and sim_x < bmin:
			sim_x = bmax
		bg_item["sim_x"] = sim_x
		var is_near := (not has_cam) or absf(sim_x - cam_x) <= ANIM_CULL_DIST_X
		if is_near or bool(bg_item.get("was_near", true)):
			bg_item["was_near"] = is_near
			bnode.position.x = sim_x

	if _skyline_backdrop != null:
		_skyline_backdrop.update_fx(delta, cam_x)

	for fan in _rooftop_fans:
		if is_instance_valid(fan):
			if has_cam and absf(fan.global_position.x - cam_x) > ANIM_CULL_DIST_X:
				continue
			fan.rotation_degrees.y = fmod(fan.rotation_degrees.y + delta * 115.0, 360.0)

	for wm in _windmill_rotors:
		var rnode := wm.get("node", null) as Node3D
		if rnode != null and is_instance_valid(rnode):
			if has_cam and absf(rnode.global_position.x - cam_x) > ANIM_CULL_DIST_X:
				continue
			rnode.rotation_degrees.z = fmod(rnode.rotation_degrees.z + delta * float(wm.get("speed", 24.0)), 360.0)

	for pb in _perimeter_beacons:
		if is_instance_valid(pb):
			if has_cam and absf(pb.global_position.x - cam_x) > ANIM_CULL_DIST_X:
				continue
			pb.rotation_degrees.y = fmod(pb.rotation_degrees.y + delta * 92.0, 360.0)

	for si in range(_scarecrow_sleeves.size()):
		var sl := _scarecrow_sleeves[si]
		if is_instance_valid(sl):
			if has_cam and absf(sl.global_position.x - cam_x) > ANIM_CULL_DIST_X:
				continue
			sl.rotation_degrees.z = sin(_fx_time * 3.4 + float(si) * 1.3) * 14.0
			sl.rotation_degrees.x = cos(_fx_time * 2.6 + float(si) * 0.9) * 8.0

	# Pause ALL bunker drip/rain particle emitters cleanly whenever player is inside the Underground Bunker (Y < -2.5)
	if _cached_player == null or not is_instance_valid(_cached_player) or not _cached_player.is_inside_tree():
		_cached_player = get_tree().get_first_node_in_group("player") as Node3D if get_tree() != null else null
	var pl_node := _cached_player
	var in_bunker_depth := (_menu_showcase_mode and _menu_showcase_zone == "d01_sewer") or (pl_node != null and pl_node.global_position.y < -2.5)
	var in_outskirts_sun := (_menu_showcase_mode and _menu_showcase_zone == "outskirts") or (pl_node != null and pl_node.global_position.x < -28.0 and pl_node.global_position.y > -2.0 and not GameState.in_interior)

	# Real-time interactive golden wheat & wildflower parting around Player & Kairo
	_update_interactive_wheat_uniforms(delta, pl_node, in_outskirts_sun)
	# Living countryside wildlife: startled field-bird flocks bursting across the sunset sky
	_update_field_bird_flocks(delta, pl_node, cam_x)
	for pollen in _outskirts_pollen_emitters:
		if not is_instance_valid(pollen):
			continue
		var allow_p := (DisplayServer.get_name() != "headless") and in_outskirts_sun
		if pollen.emitting != allow_p or pollen.visible != allow_p:
			pollen.emitting = allow_p
			pollen.visible = allow_p
			pollen.process_mode = Node.PROCESS_MODE_INHERIT if allow_p else Node.PROCESS_MODE_DISABLED
	for drip in _bunker_drip_emitters:
		if not is_instance_valid(drip):
			continue
		var allow_emit := (DisplayServer.get_name() != "headless") and not in_bunker_depth
		if drip.emitting != allow_emit or drip.visible != allow_emit:
			drip.emitting = allow_emit
			drip.visible = allow_emit
			drip.process_mode = Node.PROCESS_MODE_INHERIT if allow_emit else Node.PROCESS_MODE_DISABLED

	# Subtle dim flicker on T-Mart recessed CRT monitor banks
	for ci in range(_tmart_crt_mats.size()):
		var cmat := _tmart_crt_mats[ci]
		if cmat != null:
			var f_wave := 0.72 + 0.28 * sin(_fx_time * (5.2 + float(ci) * 1.9) + float(ci) * 1.3)
			cmat.emission_energy_multiplier = 0.24 * f_wave


func _on_station_built(station_id: String) -> void:
	if station_id == "power_generator":
		for l in _rooftop_pilot_lights:
			if is_instance_valid(l):
				l.light_color = Color("#ffb057")
				l.light_energy = 1.65
		for bmat in _rooftop_bulb_mats:
			bmat.albedo_color = Color("#ffd596")
			bmat.emission = Color("#ffb057")
			bmat.emission_energy_multiplier = 1.5
		for mmat in _rooftop_monitor_mats:
			mmat.albedo_color = Color("#6beee3")
			mmat.emission = Color("#4ecdc4")
			mmat.emission_energy_multiplier = 1.85
		for ml in _rooftop_monitor_lights:
			if is_instance_valid(ml):
				ml.light_color = Color("#58f0e0")
				ml.light_energy = 1.45


func _build_depth_corridor_and_road() -> void:
	# World X end-bulkheads stay on Terrain layer 1; invisible Z corridor planes sit on layer 32
	# so Third-Person SpringArm3D (mask 1|16) collides only with real 3D walls/terrain!
	var bounds := StaticBody3D.new()
	bounds.name = "DepthBounds"
	bounds.collision_layer = 32
	bounds.collision_mask = 0
	_world_root.add_child(bounds)
	_add_collider_box(bounds, Vector3(388.0, 26.0, 0.4), Vector3(27.5, 5.0, -2.18))
	_add_collider_box(bounds, Vector3(388.0, 26.0, 0.4), Vector3(27.5, 5.0, 3.65))

	var x_bounds := StaticBody3D.new()
	x_bounds.name = "WorldEndBounds"
	x_bounds.collision_layer = 1
	x_bounds.collision_mask = 0
	_world_root.add_child(x_bounds)
	_add_collider_box(x_bounds, Vector3(1.2, 26.0, 10.0), Vector3(-165.6, 5.0, 0.6))
	_add_collider_box(x_bounds, Vector3(1.2, 26.0, 10.0), Vector3(220.6, 5.0, 0.6))

	# Biome 1 Golden-Hour Outskirts ground using real Ground037 PBR maps (X: -182 .. -28)
	var out_mat := PixelArtFactory.get_outskirts_ground_material()
	_create_solid_block("OutskirtsGroundFront", Vector3(154.0, 1.0, 9.2), Vector3(-105.0, -0.5, 4.35), out_mat)
	_create_solid_block("OutskirtsGroundBack", Vector3(154.0, 1.0, 2.95), Vector3(-105.0, -0.5, -1.725), out_mat)
	var out_north := _create_visual_box("OutskirtsTerrainNorth", Vector3(204.0, 0.5, 66.0), Vector3(-128.0, -0.29, -36.1), out_mat, _backdrop_root)
	out_north.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var out_south := _create_visual_box("OutskirtsTerrainSouth", Vector3(198.0, 0.5, 10.0), Vector3(-126.0, -0.25, 11.2), out_mat, _backdrop_root)
	out_south.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Front wet asphalt lane (Asphalt019 PBR) split cleanly around X=44.5..51.5 Sunken Underpass Bridge
	_create_solid_block("StreetAsphaltFrontW", Vector3(72.5, 1.0, 3.85), Vector3(8.25, -0.5, 1.675), PixelArtFactory.get_asphalt_material())
	_create_solid_block("StreetAsphaltFrontE", Vector3(180.5, 1.0, 3.85), Vector3(141.75, -0.5, 1.675), PixelArtFactory.get_asphalt_material())

	# Back wet asphalt lane leaves clean shaft openings at X=22, 68, 152 and bridge chasm X=44.5..51.5
	var back_spans := [
		[-28.0, 20.8],
		[23.2, 44.5],
		[51.5, 66.8],
		[69.2, 150.8],
		[153.2, 232.0],
	]
	for idx in range(back_spans.size()):
		var x0 := float(back_spans[idx][0])
		var x1 := float(back_spans[idx][1])
		_create_solid_block("StreetAsphaltBack_%d" % idx, Vector3(x1 - x0, 1.0, 2.95), Vector3((x0 + x1) * 0.5, -0.5, -1.725), PixelArtFactory.get_asphalt_material())

	for sx in [22.0, 68.0, 152.0]:
		var hatch_body := StaticBody3D.new()
		hatch_body.name = "ShaftHatchCover_%d" % int(sx)
		hatch_body.collision_layer = 1
		hatch_body.collision_mask = 0
		hatch_body.position = Vector3(sx, -0.10, -1.225)
		_world_root.add_child(hatch_body)
		_add_collider_box(hatch_body, Vector3(2.4, 0.20, 1.95), Vector3.ZERO)
		_shaft_hatch_bodies[int(sx)] = hatch_body

		# Concrete shaft sleeve walls flanking the underground entry opening
		_create_visual_box("ShaftSleeveL_%d" % int(sx), Vector3(0.24, 1.5, 1.95), Vector3(sx - 1.18, -0.90, -1.15), PixelArtFactory.get_bunker_concrete_material())
		_create_visual_box("ShaftSleeveR_%d" % int(sx), Vector3(0.24, 1.5, 1.95), Vector3(sx + 1.18, -0.90, -1.15), PixelArtFactory.get_bunker_concrete_material())
		_create_visual_box("ShaftSleeveB_%d" % int(sx), Vector3(2.4, 1.5, 0.24), Vector3(sx, -0.90, -2.05), PixelArtFactory.get_bunker_concrete_material())

	# Back concrete sidewalk ledge behind playable bounds (Z < -2.10) — no front curb bar blocking bottom frame
	for idx in range(2):
		var sx0 := -28.0 if idx == 0 else 51.5
		var sx1 := 44.5 if idx == 0 else 232.0
		var sw := sx1 - sx0
		var scx := (sx0 + sx1) * 0.5
		_create_visual_box("BackSidewalk_%d" % idx, Vector3(sw, 0.12, 1.1), Vector3(scx, 0.06, -2.65), PixelArtFactory.get_concrete_material())

	# Playable grated steel overpass bridge (X=44.5..51.5) spanning sunken lower road (Y=-4, Z=-4..-14)
	_spawn_underpass_bridge_and_sunken_road()


func _build_district_1_rooftop() -> void:
	# Main Blender truss deck placed at X=+3.0 -> covers X = -18.0 .. +3.0, stairs +3.0 .. +7.8
	_register_elevated_zone(Vector3(-12.5, 4.0, -0.4), Vector3(32.0, 1.8, 4.2))
	_register_elevated_zone(Vector3(5.4, 2.2, -0.4), Vector3(5.2, 4.2, 3.6))
	var deck_col_body := StaticBody3D.new()
	deck_col_body.name = "RooftopDeckCol"
	deck_col_body.collision_layer = 1
	deck_col_body.collision_mask = 0
	deck_col_body.position = Vector3(-12.5, 3.76, -0.4)
	_world_root.add_child(deck_col_body)
	_add_collider_box(deck_col_body, Vector3(31.2, 0.48, 3.4), Vector3.ZERO)

	# Western annex extension (-28.1 .. -18.0) matching Blender deck elevation, trusses & thick rusted pipes
	_create_visual_box("RoofWestDeckPlate", Vector3(10.1, 0.26, 3.4), Vector3(-23.05, 3.87, -0.4), PixelArtFactory.get_deck_grating_material())
	_create_visual_box("RoofWestGirder", Vector3(10.1, 0.36, 0.24), Vector3(-23.05, 3.72, 1.22), PixelArtFactory.get_metal_material())
	_create_visual_box("RoofWestBackGirder", Vector3(10.1, 0.36, 0.24), Vector3(-23.05, 3.72, -2.02), PixelArtFactory.get_metal_material())
	var west_cols := [-27.2, -22.6, -18.2]
	for wx in west_cols:
		_create_visual_box("RoofWestFootingF_%d" % int(wx), Vector3(0.56, 0.28, 0.56), Vector3(wx, 0.14, 1.08), PixelArtFactory.get_concrete_material())
		_create_visual_box("RoofWestFootingB_%d" % int(wx), Vector3(0.56, 0.28, 0.56), Vector3(wx, 0.14, -1.88), PixelArtFactory.get_concrete_material())
		_create_visual_box("RoofWestColF_%d" % int(wx), Vector3(0.30, 3.65, 0.30), Vector3(wx, 1.82, 1.08), PixelArtFactory.get_metal_material())
		_create_visual_box("RoofWestColB_%d" % int(wx), Vector3(0.30, 3.65, 0.30), Vector3(wx, 1.82, -1.88), PixelArtFactory.get_metal_material())
		_create_visual_box("RoofWestCapF_%d" % int(wx), Vector3(0.44, 0.16, 0.44), Vector3(wx, 3.58, 1.08), PixelArtFactory.get_metal_material())
		_create_visual_box("RoofWestCapB_%d" % int(wx), Vector3(0.44, 0.16, 0.44), Vector3(wx, 3.58, -1.88), PixelArtFactory.get_metal_material())
	for bi in range(west_cols.size() - 1):
		_spawn_brace_beam(Vector3(west_cols[bi], 0.35, -1.88), Vector3(west_cols[bi + 1], 3.45, -1.88), 0.11, PixelArtFactory.get_metal_material())
		_spawn_brace_beam(Vector3(west_cols[bi], 3.45, -1.88), Vector3(west_cols[bi + 1], 0.35, -1.88), 0.11, PixelArtFactory.get_metal_material())

	var rust_pipe_mat := StandardMaterial3D.new()
	rust_pipe_mat.albedo_color = Color("#4a2f26")
	rust_pipe_mat.roughness = 0.72
	rust_pipe_mat.metallic = 0.45
	_create_cylinder("RoofWestPipeU", 0.16, 10.2, Vector3(-23.0, 3.28, -2.22), Vector3(0.0, 0.0, 90.0), rust_pipe_mat)
	_create_cylinder("RoofWestPipeL", 0.18, 10.2, Vector3(-23.0, 2.92, -2.26), Vector3(0.0, 0.0, 90.0), PixelArtFactory.get_metal_material())
	for cx_p in [-26.0, -21.5]:
		_create_cylinder("RoofWestClampU_%d" % int(cx_p), 0.20, 0.14, Vector3(cx_p, 3.28, -2.22), Vector3(0.0, 0.0, 90.0), PixelArtFactory.get_crate_material())
		_create_cylinder("RoofWestClampL_%d" % int(cx_p), 0.22, 0.14, Vector3(cx_p, 2.92, -2.26), Vector3(0.0, 0.0, 90.0), PixelArtFactory.get_crate_material())

	# Full-Width Industrial Western Steel Staircase (Z = -2.00 .. -0.64, width 1.36m) from Rooftop (X=-28.0, Y=4.0)
	# down to Outskirts (X=-33.68, Y=0.0):
	# - Visual treads, stringers, handrails & StaticBody3D collision ramp match 1:1 across the FULL stair width!
	# - Front safety handrail & upper-landing guardrail physically prevent slipping off the outer edge while descending.
	# - Main street lane (Z = -0.62 .. +1.05, width 1.67m) remains 100% unobstructed at Y=0 for seamless west walking!
	_register_elevated_zone(Vector3(-30.8, 2.2, -1.32), Vector3(6.2, 4.2, 1.5))
	var west_ramp_body := StaticBody3D.new()
	west_ramp_body.name = "RooftopWestStairRamp"
	west_ramp_body.collision_layer = 1
	west_ramp_body.collision_mask = 0
	_world_root.add_child(west_ramp_body)

	# 1. Seamless top landing bridge lip overlapping rooftop deck (X=-27.75..-28.04, Y=4.0) -> ZERO top-step seam snag
	_add_collider_box(west_ramp_body, Vector3(0.32, 0.36, 1.38), Vector3(-27.90, 3.82, -1.33))

	# 2. Sloped structural steel stair ramp slab (Z = -2.02 .. -0.64, matching visible treads 1:1)
	var west_slab := ConvexPolygonShape3D.new()
	west_slab.points = PackedVector3Array([
		Vector3(-27.98, 4.00, -2.02), Vector3(-27.98, 4.00, -0.64),
		Vector3(-33.68, -0.02, -2.02), Vector3(-33.68, -0.02, -0.64),
		Vector3(-27.98, 3.60, -2.02), Vector3(-27.98, 3.60, -0.64),
		Vector3(-33.68, -0.42, -2.02), Vector3(-33.68, -0.42, -0.64)
	])
	var west_ramp_col := CollisionShape3D.new()
	west_ramp_col.name = "WestStairSlopeCol"
	west_ramp_col.shape = west_slab
	west_ramp_body.add_child(west_ramp_col)

	# 3. Sloped physical front safety railing & kick-lip strictly ABOVE stair treads (Z = -0.70 .. -0.64)
	#    Prevents slipping sideways off the front edge while keeping Y=0 street lane (Z >= -0.60) 100% clear!
	var west_front_rail_shape := ConvexPolygonShape3D.new()
	west_front_rail_shape.points = PackedVector3Array([
		Vector3(-27.96, 4.00, -0.70), Vector3(-27.96, 4.00, -0.64),
		Vector3(-27.96, 5.25, -0.70), Vector3(-27.96, 5.25, -0.64),
		Vector3(-33.24, 0.28, -0.70), Vector3(-33.24, 0.28, -0.64),
		Vector3(-33.24, 1.53, -0.70), Vector3(-33.24, 1.53, -0.64)
	])
	var west_front_rail_col := CollisionShape3D.new()
	west_front_rail_col.name = "WestStairFrontSafetyRailCol"
	west_front_rail_col.shape = west_front_rail_shape
	west_ramp_body.add_child(west_front_rail_col)

	# 4. Upper rooftop west-edge safety guardrail closing non-stair front drop-off (X=-28.06, Z=-0.68..+1.26, Y=4.0..5.25)
	_add_collider_box(west_ramp_body, Vector3(0.16, 1.25, 1.94), Vector3(-28.06, 4.625, 0.29))

	# Visual treads, stringers, safety kickplate & industrial amber-accented handrails matching collision 1:1
	var west_stair_mat := PixelArtFactory.get_metal_material()
	var west_rail_accent := StandardMaterial3D.new()
	west_rail_accent.albedo_color = Color("#c98a36")
	west_rail_accent.roughness = 0.52
	west_rail_accent.metallic = 0.42
	var stair_slope_deg := rad_to_deg(atan2(4.02, 5.70))
	var stair_len := Vector2(5.70, 4.02).length()
	var stair_mid_x := (-27.98 + -33.68) * 0.5
	var stair_mid_y := (4.00 + -0.02) * 0.5

	for si in range(12):
		var t_step := (float(si) + 0.5) / 12.0
		var st_x := lerpf(-28.02, -33.62, t_step)
		var st_y := lerpf(3.96, 0.04, t_step)
		_create_visual_box("RoofWestStep_%d" % si, Vector3(0.54, 0.14, 1.36), Vector3(st_x, st_y - 0.06, -1.32), PixelArtFactory.get_deck_grating_material())
	# Solid back & front stair stringers
	_create_visual_box("RoofWestStringerB", Vector3(stair_len + 0.15, 0.26, 0.10), Vector3(stair_mid_x, stair_mid_y - 0.10, -1.98), west_stair_mat).rotation_degrees.z = stair_slope_deg
	_create_visual_box("RoofWestStringerF", Vector3(stair_len + 0.15, 0.26, 0.10), Vector3(stair_mid_x, stair_mid_y - 0.10, -0.66), west_stair_mat).rotation_degrees.z = stair_slope_deg
	# Sloped front safety kick-lip, mid rail & top amber handrail (mounted cleanly on front stringer)
	_create_visual_box("RoofWestKickLipF", Vector3(stair_len - 0.25, 0.14, 0.06), Vector3(stair_mid_x + 0.12, stair_mid_y + 0.16, -0.66), west_rail_accent).rotation_degrees.z = stair_slope_deg
	_create_visual_box("RoofWestMidRailF", Vector3(stair_len - 0.25, 0.055, 0.055), Vector3(stair_mid_x + 0.12, stair_mid_y + 0.56, -0.66), west_stair_mat).rotation_degrees.z = stair_slope_deg
	_create_visual_box("RoofWestTopRailF", Vector3(stair_len - 0.18, 0.07, 0.07), Vector3(stair_mid_x + 0.12, stair_mid_y + 0.98, -0.66), west_rail_accent).rotation_degrees.z = stair_slope_deg
	# Matching back handrail
	_create_visual_box("RoofWestTopRailB", Vector3(stair_len - 0.18, 0.065, 0.065), Vector3(stair_mid_x + 0.12, stair_mid_y + 0.98, -1.98), west_stair_mat).rotation_degrees.z = stair_slope_deg
	for pi_s in range(5):
		var tp := float(pi_s) / 4.0
		var px_s := lerpf(-28.04, -33.24, tp)
		var py_s := lerpf(4.00, 0.28, tp)
		_create_visual_box("RoofWestStanchionF_%d" % pi_s, Vector3(0.065, 1.00, 0.065), Vector3(px_s, py_s + 0.48, -0.66), west_stair_mat)
		_create_visual_box("RoofWestStanchionB_%d" % pi_s, Vector3(0.065, 1.00, 0.065), Vector3(px_s, py_s + 0.48, -1.98), west_stair_mat)
	# Upper rooftop west-edge safety railing visual posts & bars (Z = -0.66 .. +1.22, Y = 4.0 .. 5.04)
	for gz in [-0.66, 0.28, 1.20]:
		_create_visual_box("RoofWestEdgePost_%d" % int((gz + 2.0) * 10), Vector3(0.08, 1.06, 0.08), Vector3(-28.04, 4.53, gz), west_stair_mat)
	_create_visual_box("RoofWestEdgeTopRail", Vector3(0.075, 0.075, 1.92), Vector3(-28.04, 5.02, 0.27), west_rail_accent)
	_create_visual_box("RoofWestEdgeMidRail", Vector3(0.06, 0.06, 1.92), Vector3(-28.04, 4.54, 0.27), west_stair_mat)
	_create_visual_box("RoofWestEdgeToePlate", Vector3(0.06, 0.16, 1.92), Vector3(-28.04, 4.08, 0.27), west_rail_accent)
	# Hazard stripe nosing on top stair threshold + warm overhead stair bulkhead lamp illuminating treads & safety rail
	_create_visual_box("RoofWestTopThresholdStrip", Vector3(0.16, 0.02, 1.32), Vector3(-28.02, 4.012, -1.32), west_rail_accent)
	_create_visual_box("RoofWestLandingPost", Vector3(0.18, 4.0, 0.18), Vector3(-28.1, 2.0, -1.98), west_stair_mat)
	var stair_lamp := OmniLight3D.new()
	stair_lamp.name = "RoofWestStairLamp"
	stair_lamp.position = Vector3(-29.2, 5.15, -0.75)
	stair_lamp.light_color = Color("#ffbe6e")
	stair_lamp.light_energy = 1.35
	stair_lamp.omni_range = 7.2
	stair_lamp.light_volumetric_fog_energy = 0.0
	stair_lamp.shadow_enabled = false
	_world_root.add_child(stair_lamp)

	# Stair ramp from X = +3.0 (Y=4.0) down to X = +7.8 (Y=0.0)
	var ramp_body := StaticBody3D.new()
	ramp_body.name = "RooftopStairRamp"
	ramp_body.collision_layer = 1
	ramp_body.collision_mask = 0
	_world_root.add_child(ramp_body)
	var wedge := ConvexPolygonShape3D.new()
	wedge.points = PackedVector3Array([
		Vector3(3.0, 4.0, -1.9), Vector3(3.0, 4.0, 1.0),
		Vector3(7.8, 0.0, -1.9), Vector3(7.8, 0.0, 1.0),
		Vector3(3.0, 0.0, -1.9), Vector3(3.0, 0.0, 1.0)
	])
	var ramp_col := CollisionShape3D.new()
	ramp_col.shape = wedge
	ramp_body.add_child(ramp_col)

	var deck_model := PixelArtFactory.load_model_instance("rooftop_deck_truss")
	if deck_model != null:
		deck_model.name = "RooftopDeckTrussGLB"
		deck_model.position = Vector3(3.0, 0.0, -0.4)
		_world_root.add_child(deck_model)

	# Continuous back chain-link fence overlooking skyline (-28 .. +3)
	var roof_fence := _create_visual_box("RooftopChainFence", Vector3(30.8, 1.10, 0.03), Vector3(-12.5, 4.58, -2.03), PixelArtFactory.get_fence_material())
	roof_fence.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Ground-level thick 3D masonry buildings below rooftop broken by recessed alley passage (-16..-10)
	_build_facade_with_bays("UnderRoofBackW", -28.0, -16.0, 3.66, -2.45, PixelArtFactory.get_brick_material(), PixelArtFactory.get_concrete_material(), [
		{"kind": "shutter", "x": -25.4, "w": 2.20, "h": 2.35},
		{"kind": "window", "x": -21.2, "w": 2.50, "y0": 0.90, "y1": 2.32, "tint": Color("#ffbe6b"), "props": "shop"},
	], [], {"depth": 5.8, "skip_rooftop_props": true})
	_build_facade_with_bays("UnderRoofBackE", -10.0, 2.0, 3.66, -2.45, PixelArtFactory.get_concrete_material(), PixelArtFactory.get_metal_material(), [
		{"kind": "window", "x": -6.8, "w": 2.40, "y0": 0.90, "y1": 2.32, "tint": Color("#ff9b4a"), "props": "office"},
		{"kind": "door", "x": -2.2, "w": 1.45, "h": 2.30, "tint": Color("#e09848")},
	], [], {"depth": 5.8, "skip_rooftop_props": true})
	_spawn_receding_alley_gap("UnderRoofAlleyGap", -16.0, -10.0, -2.45, -17.0, false)
	_spawn_cyber_car(Vector3(-13.2, 0.10, -3.75), Color("#1b222e"))
	_spawn_burning_drum(Vector3(-5.5, 0.0, -1.95))
	_spawn_parked_scooter("Scooter_UnderRoof", Vector3(-11.4, 0.0, -2.05), Color("#2f5866"), 1.0)

	# Half-Open Industrial Rooftop Shelter Booth (-26.6 .. -12.6), Satellite Dish, Desk & Crates
	_spawn_rooftop_shelter_booth()
	_spawn_rooftop_monitor_desk(Vector3(-22.9, 4.0, -1.56))
	_spawn_clutter_prop("Clutter_ACUnit", Vector3(-17.4, 4.0, -1.58), 0.0)
	_spawn_clutter_prop("Clutter_FuseBox", Vector3(-5.6, 4.0, -1.68), 0.0)
	_spawn_pack_sprite("RoofAntennaSprite", "ENVIRONMENT/props/antenna.png", Vector3(-26.8, 6.64, -1.62), 0.055, true)

	# Stacked rooftop supply crates & industrial lockers along back edge between stations
	for cx_s in [-17.5, -11.4, -5.2]:
		var crate_stack := PixelArtFactory.load_model_instance("loot_crate")
		if crate_stack != null:
			crate_stack.position = Vector3(cx_s, 4.0, -1.58)
			crate_stack.scale = Vector3(0.72, 0.72, 0.72)
			_world_root.add_child(crate_stack)
	_create_visual_box("RoofSupplyLocker", Vector3(0.95, 1.45, 0.48), Vector3(-11.4, 4.725, -1.68), PixelArtFactory.get_metal_material())

	var beacon_mat := _make_emissive_mat(Color("#e04553"), Color("#e04553"), 1.05)
	_beacon_mats.append(beacon_mat)
	var beacon := _create_visual_box("AntennaBeacon", Vector3(0.14, 0.14, 0.14), Vector3(-26.8, 9.25, -1.62), beacon_mat)
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Warm draped string lights under shelter eaves (Z=+0.45) & eastward along back rail (Z=-1.55) anchored to steel post
	_create_cylinder("RoofStringEndPost", 0.055, 2.48, Vector3(1.8, 5.24, -1.55), Vector3.ZERO, PixelArtFactory.get_metal_material())
	_spawn_catenary_cable(Vector3(-26.4, 6.80, 0.44), Vector3(-12.7, 6.80, 0.44), 0.24)
	_spawn_catenary_cable(Vector3(-12.7, 6.45, -1.55), Vector3(1.8, 6.45, -1.55), 0.34)
	var bulb_positions := [
		Vector3(-25.2, 6.66, 0.44),
		Vector3(-21.8, 6.57, 0.44),
		Vector3(-18.4, 6.56, 0.44),
		Vector3(-14.6, 6.65, 0.44),
		Vector3(-9.5, 6.18, -1.55),
		Vector3(-4.2, 6.10, -1.55),
		Vector3(0.4, 6.26, -1.55),
	]
	for bpos in bulb_positions:
		_create_cylinder("RoofBulbCap", 0.04, 0.08, bpos + Vector3(0.0, 0.06, 0.0), Vector3.ZERO, PixelArtFactory.get_metal_material())
		var bmat := _make_emissive_mat(Color("#ffd699"), Color("#ffaa4c"), 0.95)
		_rooftop_bulb_mats.append(bmat)
		_create_visual_box("RoofStringBulb", Vector3(0.10, 0.12, 0.10), bpos, bmat)
		var l := OmniLight3D.new()
		l.position = Vector3(bpos.x, bpos.y - 0.35, -0.35)
		l.light_color = Color("#ffaa4c")
		l.light_energy = 1.45 if bpos.x < -12.0 else 1.05
		l.light_volumetric_fog_energy = 0.25
		l.omni_range = 8.2
		_world_root.add_child(l)
		_rooftop_pilot_lights.append(l)

	var shelter_fill := OmniLight3D.new()
	shelter_fill.position = Vector3(-19.5, 5.9, -0.75)
	shelter_fill.light_color = Color("#ffb35c")
	shelter_fill.light_energy = 1.35
	shelter_fill.omni_range = 9.0
	shelter_fill.light_volumetric_fog_energy = 0.0
	_world_root.add_child(shelter_fill)
	_rooftop_pilot_lights.append(shelter_fill)

	# Rooftop [E] WARDROBE / MIRROR locker
	if not _menu_showcase_mode:
		var wardrobe := _spawn_prop(InteractableProp.PropKind.WARDROBE_LOCKER, Vector3(-25.2, 4.0, -1.25), {"title": "Wardrobe"})
		if wardrobe != null:
			wardrobe.wardrobe_requested.connect(func() -> void: wardrobe_requested.emit())

		# 4 Safehouse Build/Upgrade Pads
		var pad_coords := [
			{"id": "power_generator", "x": -20.5},
			{"id": "workbench",       "x": -14.5},
			{"id": "ripperdoc_rig",   "x": -8.5},
			{"id": "defense_turret",  "x": -2.5}
		]
		for p in pad_coords:
			var pad := SafehousePad.new()
			pad.name = "SafehousePad_" + str(p["id"])
			_props_root.add_child(pad)
			var cb := Callable(self, "_relocate_mara_to_rooftop") if str(p["id"]) == "ripperdoc_rig" else Callable()
			pad.setup_pad(str(p["id"]), Vector3(float(p["x"]), 4.0, -0.45), cb)
			pad.pad_interacted.connect(func(sid: String) -> void: safehouse_pad_requested.emit(sid))

	# Rooftop Metro Fast-Travel Lift Terminal
	_spawn_metro_terminal("safehouse", Vector3(1.1, 4.0, -1.35))
	_spawn_weathered_sign("Sign_SafehouseMetro", "SAFEHOUSE TRANSIT", Vector3(1.1, 6.56, -1.48), Vector2(1.90, 0.34), Color("#4ecdc4"), Color("#0a151c"))

	# Clean wall-mounted industrial gooseneck cage lamp anchored flush on ShopBayA brick corner high above stair landing
	_spawn_gooseneck_cage_lamp("SafehouseStairGooseneckLamp", Vector3(9.68, 5.85, -2.38), -1.0, Color("#ffb057"))


func _spawn_sway_grass_tuft(prefix: String, pos: Vector3, width: float, height: float, dark_fg: bool, variant_idx: int = 0, tilt_deg: float = 0.0, flip_x: bool = false, parent: Node = null) -> void:
	var host := parent if parent != null else _backdrop_root
	var mat := PixelArtFactory.get_outskirts_grass_material(variant_idx, dark_fg)
	var qm := QuadMesh.new()
	qm.size = Vector2(width, height)
	var mi := MeshInstance3D.new()
	mi.name = prefix
	mi.mesh = qm
	mi.material_override = mat
	mi.position = pos + Vector3(0.0, height * 0.46, 0.0)
	mi.rotation_degrees = Vector3(0.0, float(((variant_idx * 17) % 25) - 12), tilt_deg)
	if flip_x:
		mi.scale.x = -1.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)


func _make_outskirts_pine_materials(tint: Color) -> Array[StandardMaterial3D]:
	var out: Array[StandardMaterial3D] = []
	for i in range(4):
		var mat := StandardMaterial3D.new()
		var tex := PixelArtFactory.get_outskirts_pine_texture(i)
		if tex != null:
			mat.albedo_texture = tex
		mat.albedo_color = tint
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.45
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.roughness = 0.94
		mat.metallic = 0.0
		mat.backlight_enabled = true
		mat.backlight = tint.lightened(0.22) * 0.52
		out.append(mat)
	return out


func _spawn_pine_tree_3d(prefix: String, pos: Vector3, tree_h: float, mat_pool: Array[StandardMaterial3D], variant_idx: int, tilt_deg: float, flip_x: bool, parent: Node) -> void:
	if mat_pool.is_empty():
		return
	var qm := QuadMesh.new()
	qm.size = Vector2(tree_h * 0.67, tree_h)
	var card := MeshInstance3D.new()
	card.name = prefix
	card.mesh = qm
	card.material_override = mat_pool[posmod(variant_idx, mat_pool.size())]
	card.position = pos + Vector3(0.0, tree_h * 0.50, 0.0)
	card.rotation_degrees = Vector3(0.0, float(((variant_idx * 11) % 16) - 8), tilt_deg)
	if flip_x:
		card.scale.x = -1.0
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(card)


func _make_outskirts_cypress_materials(tint: Color) -> Array[Material]:
	var out: Array[Material] = []
	for i in range(2):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/outskirts_wheat_sway.gdshader")
		var tex := PixelArtFactory.get_outskirts_cypress_canopy_texture(i)
		if tex != null:
			mat.set_shader_parameter("wheat_tex", tex)
		mat.set_shader_parameter("preserve_tex_color", 0.0)
		mat.set_shader_parameter("base_color", tint.darkened(0.22))
		mat.set_shader_parameter("mid_color", tint)
		mat.set_shader_parameter("tip_color", tint.lightened(0.32))
		mat.set_shader_parameter("backlight_color", Color("#ffd478"))
		mat.set_shader_parameter("wind_speed", 1.55)
		mat.set_shader_parameter("sway_amount", 0.08)
		mat.set_shader_parameter("backlight_strength", 0.36)
		mat.set_shader_parameter("alpha_cut", 0.42)
		mat.set_shader_parameter("interact_strength", 0.0)
		out.append(mat)
	return out


func _make_outskirts_sakura_materials(tint: Color) -> Array[Material]:
	var out: Array[Material] = []
	for i in range(2):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/outskirts_wheat_sway.gdshader")
		var tex := PixelArtFactory.get_outskirts_sakura_canopy_texture(i)
		if tex != null:
			mat.set_shader_parameter("wheat_tex", tex)
		mat.set_shader_parameter("preserve_tex_color", 0.96)
		mat.set_shader_parameter("base_color", tint)
		mat.set_shader_parameter("mid_color", tint)
		mat.set_shader_parameter("tip_color", tint)
		mat.set_shader_parameter("backlight_color", Color("#ffdc96"))
		mat.set_shader_parameter("wind_speed", 1.75)
		mat.set_shader_parameter("sway_amount", 0.09)
		mat.set_shader_parameter("backlight_strength", 0.40)
		mat.set_shader_parameter("alpha_cut", 0.38)
		mat.set_shader_parameter("interact_strength", 0.0)
		out.append(mat)
	return out


func _spawn_sculpted_cypress_tree(t_name: String, pos: Vector3, tree_h: float, mat_pool: Array[Material], variant_idx: int, parent: Node) -> void:
	## Sculpted dark gnarled trunk + multi-layered crossed painterly cypress needle cluster cards (ZERO spheres!)
	if mat_pool.is_empty():
		return
	var root := Node3D.new()
	root.name = t_name
	root.position = pos
	parent.add_child(root)

	var bark_mat := StandardMaterial3D.new()
	bark_mat.albedo_color = Color("#362519")
	bark_mat.roughness = 0.94

	var lean_x := -0.22 if (variant_idx % 2 == 0) else 0.24
	var trunk_h := tree_h * 0.48
	var mid_p := Vector3(lean_x * 0.5, trunk_h * 0.55, 0.0)
	var top_p := Vector3(lean_x, trunk_h, 0.0)
	var seg1 := _spawn_brace_beam(Vector3.ZERO, mid_p, maxf(0.16, tree_h * 0.026), bark_mat, root)
	seg1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var seg2 := _spawn_brace_beam(mid_p, top_p, maxf(0.12, tree_h * 0.020), bark_mat, root)
	seg2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 3 crossed painterly alpha-cutout cypress foliage cards with gentle wind sway
	var canopy_h := tree_h * 0.86
	var canopy_w := canopy_h * 0.48
	var angles := [-18.0, 24.0, 62.0]
	for ci in range(angles.size()):
		var qm := QuadMesh.new()
		qm.size = Vector2(canopy_w * (1.0 - float(ci) * 0.06), canopy_h * (1.0 - float(ci) * 0.04))
		var card := MeshInstance3D.new()
		card.name = "%s_Card_%d" % [t_name, ci]
		card.mesh = qm
		card.material_override = mat_pool[posmod(variant_idx + ci, mat_pool.size())]
		card.position = Vector3(lean_x * 0.7, tree_h * 0.56 - float(ci) * 0.14, float(ci - 1) * 0.10)
		card.rotation_degrees = Vector3(0.0, float(angles[ci]), float((variant_idx % 3) - 1) * 2.0)
		if (variant_idx + ci) % 2 == 1:
			card.scale.x = -1.0
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(card)


func _spawn_sculpted_sakura_tree(t_name: String, pos: Vector3, tree_h: float, mat_pool: Array[Material], variant_idx: int, parent: Node) -> void:
	## Sculpted dark gnarled trunk + forked boughs + multi-layered crossed painterly blossom cluster cards (ZERO spheres!)
	if mat_pool.is_empty():
		return
	var root := Node3D.new()
	root.name = t_name
	root.position = pos
	parent.add_child(root)

	var bark_mat := StandardMaterial3D.new()
	bark_mat.albedo_color = Color("#3b261d")
	bark_mat.roughness = 0.92

	var dir_s := -1.0 if (variant_idx % 2 == 0) else 1.0
	var p_root := Vector3(0.0, 0.0, 0.0)
	var p_mid := Vector3(dir_s * 0.28, tree_h * 0.32, 0.06)
	var p_fork := Vector3(dir_s * 0.12, tree_h * 0.58, -0.04)
	var b_left := Vector3(-tree_h * 0.34, tree_h * 0.78, 0.14)
	var b_right := Vector3(tree_h * 0.36, tree_h * 0.80, -0.10)
	var b_crown := Vector3(dir_s * 0.08, tree_h * 0.88, 0.04)

	for pair in [
		[p_root, p_mid, 0.24],
		[p_mid, p_fork, 0.19],
		[p_fork, b_left, 0.13],
		[p_fork, b_right, 0.13],
		[p_fork, b_crown, 0.11],
	]:
		var seg := _spawn_brace_beam(pair[0] as Vector3, pair[1] as Vector3, float(pair[2]), bark_mat, root)
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 4 layered crossed alpha-cutout blossom spray cards crowning the boughs
	var card_specs := [
		{"pos": b_left + Vector3(-0.18, 0.22, 0.10), "sz": Vector2(tree_h * 0.78, tree_h * 0.56), "ry": -18.0},
		{"pos": b_right + Vector3(0.20, 0.24, -0.08), "sz": Vector2(tree_h * 0.80, tree_h * 0.58), "ry": 22.0},
		{"pos": b_crown + Vector3(0.0, 0.28, 0.16), "sz": Vector2(tree_h * 0.92, tree_h * 0.64), "ry": 4.0},
		{"pos": b_crown + Vector3(0.0, 0.16, -0.18), "sz": Vector2(tree_h * 0.86, tree_h * 0.60), "ry": 54.0},
	]
	for ci in range(card_specs.size()):
		var cs: Dictionary = card_specs[ci]
		var qm := QuadMesh.new()
		qm.size = cs["sz"] as Vector2
		var card := MeshInstance3D.new()
		card.name = "%s_BlossomCard_%d" % [t_name, ci]
		card.mesh = qm
		card.material_override = mat_pool[posmod(variant_idx + ci, mat_pool.size())]
		card.position = cs["pos"] as Vector3
		card.rotation_degrees = Vector3(0.0, float(cs["ry"]), 0.0)
		if (variant_idx + ci) % 2 == 1:
			card.scale.x = -1.0
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(card)


const FARM_CHUNK_SPAN_X: float = 32.0


func _spawn_wheat_multimesh_batch(
	batch_name: String,
	quad_size: Vector2,
	mat: Material,
	transforms: Array[Transform3D],
	parent: Node
) -> MultiMeshInstance3D:
	if transforms.is_empty():
		return null
	var qm := QuadMesh.new()
	qm.size = quad_size

	# Split wide farm foliage batches into ~32m X-chunks with tight AABBs so frustum culling
	# and MobileRuntimeProfile's off-screen culler skip off-screen farm chunks completely.
	var chunk_buckets: Dictionary = {}
	for xf in transforms:
		var cid: int = int(floor(xf.origin.x / FARM_CHUNK_SPAN_X))
		if not chunk_buckets.has(cid):
			chunk_buckets[cid] = []
		(chunk_buckets[cid] as Array).append(xf)

	var chunk_keys := chunk_buckets.keys()
	chunk_keys.sort()
	var pad_x := maxf(quad_size.x, quad_size.y) * 1.25
	var first_mmi: MultiMeshInstance3D = null
	var multi_chunk := chunk_keys.size() > 1

	for cid_var in chunk_keys:
		var cid: int = int(cid_var)
		var bucket: Array = chunk_buckets[cid]
		if bucket.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = qm
		mm.instance_count = bucket.size()
		var min_x := INF
		var max_x := -INF
		for i in range(bucket.size()):
			var t: Transform3D = bucket[i] as Transform3D
			mm.set_instance_transform(i, t)
			min_x = minf(min_x, t.origin.x)
			max_x = maxf(max_x, t.origin.x)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = ("%s_Chunk_%d" % [batch_name, cid]) if multi_chunk else batch_name
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.add_to_group("farm_foliage_chunks")
		mmi.set_meta("chunk_min_x", min_x - pad_x)
		mmi.set_meta("chunk_max_x", max_x + pad_x)
		parent.add_child(mmi)
		if first_mmi == null:
			first_mmi = mmi
	return first_mmi


func _build_western_perimeter_signposting() -> void:
	## Fix Pass A Part 1: Strict Safehouse & West Stairway Clearance Zone!
	## ZERO poles, gate posts, trusses, windmills, or billboards inside the Safehouse footprint
	## (X = -28.0 .. +7.8) or within 3.5m of the west stair foot (X = -33.6 => clear to X = -37.1).
	var sign_root := Node3D.new()
	sign_root.name = "WesternPerimeterCheckpoint"
	_world_root.add_child(sign_root)

	var steel_mat := PixelArtFactory.get_metal_material()
	var amber_glow := _make_emissive_mat(Color("#ffcf70"), Color("#ff9c2b"), 1.85)
	var beacon_lens := _make_emissive_mat(Color("#ffe299"), Color("#ff9421"), 2.4)

	# 1. Ground Stencil Arrow cleanly visible at the foot of the West Stair Ramp (X = -34.2 .. -36.5) pointing west!
	var stencil_mat := StandardMaterial3D.new()
	stencil_mat.albedo_color = Color("#e8aa3e")
	stencil_mat.roughness = 0.76
	stencil_mat.metallic = 0.04
	var shaft := _create_visual_box("WestStencilShaft", Vector3(1.95, 0.014, 0.24), Vector3(-34.6, 0.012, -0.35), stencil_mat, sign_root)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var head_u := _create_visual_box("WestStencilHeadU", Vector3(0.84, 0.014, 0.22), Vector3(-35.58, 0.012, -0.62), stencil_mat, sign_root)
	head_u.rotation_degrees.y = -38.0
	head_u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var head_d := _create_visual_box("WestStencilHeadD", Vector3(0.84, 0.014, 0.22), Vector3(-35.58, 0.012, -0.08), stencil_mat, sign_root)
	head_d.rotation_degrees.y = 38.0
	head_d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var stencil_lbl := Label3D.new()
	stencil_lbl.name = "WestStencilLabel"
	stencil_lbl.text = "<- WEST FRINGE"
	stencil_lbl.font_size = 42
	stencil_lbl.pixel_size = 0.0082
	stencil_lbl.modulate = Color(0.96, 0.74, 0.32, 0.92)
	stencil_lbl.outline_size = 4
	stencil_lbl.outline_modulate = Color(0.05, 0.05, 0.06, 0.80)
	stencil_lbl.shaded = false
	stencil_lbl.position = Vector3(-34.7, 0.025, 0.34)
	stencil_lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	sign_root.add_child(stencil_lbl)

	# 2. Unified Western Perimeter Gate Arch ("<- WEST FRINGE // OLD HARVEST RD") placed cleanly at X = -38.6
	#    (nearest truss edge is X = -37.8, >4.2m clear of the foot of the west stair ramp at X = -33.6!)
	#    Signs sit cleanly at X = -37.25, Z = -1.96 (3.65m clear of west stair foot) so gantry pillars never obscure text!
	var gate_x := -38.6
	_spawn_gantry_arch_gears("OutskirtsBorderGantry", Vector3(gate_x, 0.0, 0.0), Color("#ff9f47"))
	_spawn_weathered_sign(
		"Sign_WestFringeGate",
		"<- WEST FRINGE",
		Vector3(gate_x + 1.40, 5.50, -1.92),
		Vector2(3.45, 0.56),
		Color("#ffc45c"),
		Color("#17110b")
	)
	_spawn_weathered_sign(
		"Sign_OutskirtsGate",
		"OLD HARVEST RD",
		Vector3(gate_x + 1.40, 4.86, -1.92),
		Vector2(3.05, 0.42),
		Color("#ff9d42"),
		Color("#140e09")
	)

	# Slowly Rotating Amber Warning Beacon atop the gantry east pier (X = -38.0, Y = 6.95)
	var beacon_base := _create_cylinder("WestGateBeaconBase", 0.14, 0.16, Vector3(gate_x + 0.35, 6.88, -1.96), Vector3.ZERO, steel_mat, sign_root)
	beacon_base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var beacon_pivot := Node3D.new()
	beacon_pivot.name = "WestGateAmberBeaconPivot"
	beacon_pivot.position = Vector3(gate_x + 0.35, 7.04, -1.96)
	sign_root.add_child(beacon_pivot)
	var b_core := _create_cylinder("BeaconCore", 0.11, 0.22, Vector3.ZERO, Vector3.ZERO, beacon_lens, beacon_pivot)
	b_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b_arm := _create_visual_box("BeaconReflector", Vector3(0.32, 0.12, 0.08), Vector3(0.0, 0.02, 0.0), amber_glow, beacon_pivot)
	b_arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_perimeter_beacons.append(beacon_pivot)

	var gate_light := OmniLight3D.new()
	gate_light.name = "WestGateAmberLight"
	gate_light.light_color = Color("#ffaa42")
	gate_light.light_energy = 1.85
	gate_light.omni_range = 8.2
	gate_light.light_volumetric_fog_energy = 0.0
	gate_light.shadow_enabled = false
	gate_light.position = Vector3(gate_x, 3.6, -0.85)
	sign_root.add_child(gate_light)

	# 3. Glowing Brazier & Perimeter Gate Scout Hollis cleanly clear of the West Stair Ramp (X = -36.5)
	var brazier_pos := Vector3(-35.55, 0.0, -1.82)
	_spawn_burning_drum(brazier_pos)
	var brazier_light := OmniLight3D.new()
	brazier_light.name = "WestGateBrazierLight"
	brazier_light.light_color = Color("#ff983c")
	brazier_light.light_energy = 1.95
	brazier_light.omni_range = 6.8
	brazier_light.light_volumetric_fog_energy = 0.0
	brazier_light.position = brazier_pos + Vector3(0.0, 1.15, 0.35)
	sign_root.add_child(brazier_light)
	_fire_lights.append(brazier_light)

	_spawn_npc("outskirts_scout", "Scout Hollis", "Perimeter Watchman", Vector3(-36.55, 0.0, -1.42), {
		"flip_h": false,
		"archetype": "outskirts_scout",
		"rim_color": Color("#ffae52"),
		"bubble_text": "Past the gate, the rain stops... head west if you want to see real sun."
	})


func trigger_wheat_wake_boost(boost: float = 1.2) -> void:
	_wheat_wake_boost = clampf(maxf(_wheat_wake_boost, boost), 0.0, 2.0)


func get_outskirts_ground_y(wx: float, wz: float) -> float:
	## Exact analytical terrain/hill height for Western Outskirts (X = -196 .. -32, Z = +10 .. -85).
	## Smoothly blends down to Y = 0.0 at Z = -2.5 so ZERO gap or floating foliage exists between road & hills!
	if wz >= -2.5:
		return 0.0
	var z_clamped := clampf(wz, -64.0, -2.5)
	var edge_blend := clampf((-z_clamped - 2.5) / 3.8, 0.0, 1.0)
	edge_blend = edge_blend * edge_blend * (3.0 - 2.0 * edge_blend)

	var depth_t := clampf((-z_clamped - 2.5) / 48.0, 0.0, 1.0)
	var base_rise := pow(depth_t, 1.28) * 5.4
	var oct1 := sin(wx * 0.052 + z_clamped * 0.044) * 1.45
	var oct2 := cos(wx * 0.115 - z_clamped * 0.088 + 1.1) * 0.68
	var oct3 := sin(wx * 0.21 + z_clamped * 0.17 + 0.5) * 0.24
	var undul := (oct1 + oct2 + oct3) * clampf((-z_clamped - 3.5) / 14.0, 0.0, 1.0)
	var h := maxf(0.0, (base_rise + undul) * edge_blend)

	# Smoothly flatten pad around Vance's Camper (X=-61..-52, Z=-2.5..-6.2)
	var camp_dx := (wx + 56.8) / 6.2
	var camp_dz := (z_clamped + 4.0) / 3.0
	var camp_mask := clampf(1.0 - exp(-(camp_dx * camp_dx + camp_dz * camp_dz)), 0.0, 1.0)
	h *= lerpf(0.04, 1.0, camp_mask)

	# Gently carve low hollow around Mara's Homestead Barn & Silo (X=-99..-83, Z=-2.5..-12)
	var barn_dx := (wx + 91.5) / 12.5
	var barn_dz := (z_clamped + 7.2) / 5.5
	var barn_mask := clampf(1.0 - exp(-(barn_dx * barn_dx + barn_dz * barn_dz)), 0.0, 1.0)
	h *= lerpf(0.10, 1.0, barn_mask)

	# Gently flatten pad around Exile Caravan (X=-108..-102, Z=-2.5..-6.5)
	var car_dx := (wx + 105.0) / 5.2
	var car_dz := (z_clamped + 4.3) / 2.8
	var car_mask := clampf(1.0 - exp(-(car_dx * car_dx + car_dz * car_dz)), 0.0, 1.0)
	h *= lerpf(0.06, 1.0, car_mask)

	# Gently carve shallow valley dip along curving Golden Creek
	var creek_cx := _get_golden_creek_center_x(z_clamped)
	var creek_d := absf(wx - creek_cx)
	if creek_d < 7.8:
		var ct := clampf((creek_d - 2.1) / 5.7, 0.0, 1.0)
		h *= ct * ct * (3.0 - 2.0 * ct)

	# Smoothly level threshold pad right around the Cloud-Gate Torii (X=-160..-149, Z=-2.5..-6.2)
	var gate_dx := (wx + 154.6) / 6.5
	var gate_dz := (z_clamped + 3.2) / 3.4
	var gate_mask := clampf(1.0 - exp(-(gate_dx * gate_dx + gate_dz * gate_dz)), 0.0, 1.0)
	h *= lerpf(0.04, 1.0, gate_mask)
	return h


func _get_golden_creek_center_x(wz: float) -> float:
	return -114.5 + (wz + 2.0) * 0.24 + sin(wz * 0.16) * 0.85


func _outskirts_hill_height(wx: float, wz: float) -> float:
	return get_outskirts_ground_y(wx, wz)


func _make_grounded_card_transform(
	wx: float,
	wz: float,
	quad_size: Vector2,
	sc_w: float,
	sc_h: float,
	ry_deg: float,
	rz_deg: float,
	flip_x: bool,
	embed: float = 0.12
) -> Transform3D:
	var ground_y := get_outskirts_ground_y(wx, wz)
	var b := Basis.from_euler(Vector3(0.0, deg_to_rad(ry_deg), deg_to_rad(rz_deg)))
	b = b.scaled(Vector3(sc_w * (-1.0 if flip_x else 1.0), sc_h, 1.0))
	var center_y := ground_y - embed + (0.5 * quad_size.y * sc_h)
	return Transform3D(b, Vector3(wx, center_y, wz))


func _spawn_weathered_chainlink_fence(f_name: String, x_start: float, x_end: float, z_pos: float, parent: Node) -> void:
	## Weathered rusted chain-link fence segments with leaning galvanized posts,
	## sagging top rails, alpha-cutout diamond wire mesh & climbing golden weeds.
	var fence_root := Node3D.new()
	fence_root.name = f_name
	parent.add_child(fence_root)

	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color("#574c42")
	post_mat.roughness = 0.80
	post_mat.metallic = 0.42
	var wire_mat := PixelArtFactory.get_outskirts_chainlink_material()

	var x0 := minf(x_start, x_end)
	var x1 := maxf(x_start, x_end)
	var step := 2.4
	var x := x0
	var idx := 0
	var prev_top := Vector3.ZERO
	var has_prev := false
	while x <= x1 + 0.05:
		var px := minf(x, x1)
		var gy := get_outskirts_ground_y(px, z_pos)
		var post_h := 1.48 + float(idx % 3) * 0.05
		var lean_deg := float(((idx * 7) % 7) - 3) * 1.6
		var post := _create_cylinder(
			"%s_Post_%d" % [f_name, idx],
			0.038,
			post_h,
			Vector3(px, gy - 0.12 + post_h * 0.5, z_pos),
			Vector3(0.0, 0.0, lean_deg),
			post_mat,
			fence_root
		)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var top_pt := Vector3(px - sin(deg_to_rad(lean_deg)) * (post_h * 0.45), gy - 0.12 + post_h - 0.04, z_pos)
		if has_prev:
			var seg_w := px - prev_top.x
			var mid_x := (px + prev_top.x) * 0.5
			var mid_gy := get_outskirts_ground_y(mid_x, z_pos)
			var panel_h := 1.42
			var qm := QuadMesh.new()
			qm.size = Vector2(maxf(0.4, seg_w + 0.04), panel_h)
			var panel := MeshInstance3D.new()
			panel.name = "%s_Wire_%d" % [f_name, idx]
			panel.mesh = qm
			panel.material_override = wire_mat
			panel.position = Vector3(mid_x, mid_gy - 0.12 + panel_h * 0.5, z_pos)
			panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fence_root.add_child(panel)
			var rail := _spawn_brace_beam(prev_top, top_pt, 0.028, post_mat, fence_root)
			rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		prev_top = top_pt
		has_prev = true
		if px >= x1 - 0.01:
			break
		x += step
		idx += 1


func _build_outskirts_rolling_hills(parent: Node) -> void:
	## Sculpted multi-octave FBM undulating golden hills mesh (X=-196..-32, Z=-2.5..-64)
	## Smoothly meets the flat road at Z=-2.5 (Y=0.0) with TRUE upward (+Y) CW front-face winding!
	var nx := 96
	var nz := 32
	var x_min := -196.0
	var x_max := -32.0
	var z_near := -2.5
	var z_far := -64.0

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var verts: Array[Array] = []
	for iz in range(nz + 1):
		var row: Array[Vector3] = []
		var tz := float(iz) / float(nz)
		var wz := lerpf(z_near, z_far, tz)
		for ix in range(nx + 1):
			var tx := float(ix) / float(nx)
			var wx := lerpf(x_min, x_max, tx)
			var wy := get_outskirts_ground_y(wx, wz)
			row.append(Vector3(wx, wy, wz))
		verts.append(row)

	for iz in range(nz):
		for ix in range(nx):
			var p00: Vector3 = verts[iz][ix] as Vector3
			var p10: Vector3 = verts[iz][ix + 1] as Vector3
			var p01: Vector3 = verts[iz + 1][ix] as Vector3
			var p11: Vector3 = verts[iz + 1][ix + 1] as Vector3
			# Godot CW front-face winding looking down from +Y -> TRUE upward (+Y) normals!
			for tri_p in [p00, p01, p11, p00, p11, p10]:
				var vp: Vector3 = tri_p as Vector3
				var h_norm := clampf(vp.y / 5.4, 0.0, 1.0)
				var u := (vp.x - x_min) / (x_max - x_min)
				var v := (vp.z - z_near) / (z_far - z_near)
				var crest_col := Color("#4c3c1e").lerp(Color("#ba8532"), h_norm)
				st.set_color(crest_col)
				st.set_uv(Vector2(u, v))
				st.add_vertex(vp)

	st.generate_normals()
	var hill_mesh := st.commit()

	var hill_shader := Shader.new()
	hill_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley;

varying vec3 v_wp;

float hhash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float hnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hhash(i), hhash(i + vec2(1.0, 0.0)), u.x),
		mix(hhash(i + vec2(0.0, 1.0)), hhash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float ca = sin(v_wp.x * 0.048 - TIME * 0.18 + v_wp.z * 0.032);
	float cb = cos(v_wp.x * 0.027 - TIME * 0.11 - v_wp.z * 0.044);
	float cloud = smoothstep(-0.25, 0.72, ca * 0.62 + cb * 0.38);
	float meadow_var = hnoise(v_wp.xz * 0.18);
	float grain = 0.88 + 0.24 * hnoise(v_wp.xz * 1.45);
	vec3 olive_patch = vec3(0.42, 0.44, 0.20);
	vec3 base_meadow = mix(COLOR.rgb, olive_patch, smoothstep(0.55, 0.88, meadow_var) * 0.42);
	vec3 shadow_tint = vec3(0.46, 0.40, 0.50);
	vec3 lit_tint = vec3(1.16, 1.04, 0.86);
	ALBEDO = base_meadow * mix(shadow_tint, lit_tint, cloud) * grain;
	ROUGHNESS = 0.93;
	METALLIC = 0.0;
}
"""
	var hill_mat := ShaderMaterial.new()
	hill_mat.shader = hill_shader

	var hill_inst := MeshInstance3D.new()
	hill_inst.name = "OutskirtsSculptedRollingHills"
	hill_inst.mesh = hill_mesh
	hill_inst.material_override = hill_mat
	hill_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(hill_inst)


func _spawn_outskirts_sunbeams(parent: Node) -> void:
	## Soft slanted golden sunset volumetric sunbeam shafts angling across the 5 countryside vistas!
	var beam_shader := Shader.new()
	beam_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 beam_color : source_color = vec4(1.0, 0.78, 0.38, 1.0);
uniform float intensity : hint_range(0.0, 0.35) = 0.085;

void fragment() {
	float edge_x = sin(clamp(UV.x, 0.0, 1.0) * 3.14159265);
	edge_x = pow(edge_x, 2.2);
	float fade_y = smoothstep(0.0, 0.24, UV.y) * (1.0 - smoothstep(0.45, 1.0, UV.y));
	float shimmer = 0.86 + 0.14 * sin(TIME * 0.65 + UV.x * 6.0);
	float a = edge_x * fade_y * intensity * shimmer;
	ALBEDO = beam_color.rgb;
	ALPHA = a;
}
"""
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = beam_shader
	beam_mat.set_shader_parameter("beam_color", Color("#ffc86e"))
	beam_mat.set_shader_parameter("intensity", 0.135)

	var beam_specs := [
		{"pos": Vector3(-52.0, 7.6, -12.5), "sz": Vector2(6.5, 19.0), "rz": -32.0},
		{"pos": Vector3(-74.5, 8.2, -11.0), "sz": Vector2(7.8, 20.5), "rz": -31.0},
		{"pos": Vector3(-92.0, 8.5, -14.5), "sz": Vector2(8.5, 22.0), "rz": -33.0},
		{"pos": Vector3(-115.0, 7.8, -11.5), "sz": Vector2(7.2, 20.0), "rz": -31.0},
		{"pos": Vector3(-142.0, 8.8, -13.5), "sz": Vector2(9.2, 22.5), "rz": -32.0},
	]
	for bi in range(beam_specs.size()):
		var bs: Dictionary = beam_specs[bi]
		var qm := QuadMesh.new()
		qm.size = bs["sz"] as Vector2
		var mi := MeshInstance3D.new()
		mi.name = "OutskirtsSunbeam_%d" % bi
		mi.mesh = qm
		mi.material_override = beam_mat
		mi.position = bs["pos"] as Vector3
		mi.rotation_degrees = Vector3(0.0, 8.0, float(bs["rz"]))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)


func _spawn_rusted_combine_harvester(pos: Vector3, parent: Node) -> void:
	## Vista 2 Hero Landmark: Rusted Half-Buried Pre-Collapse Combine Harvester tilted in the golden wheat!
	var hv := Node3D.new()
	hv.name = "RustedCombineHarvester"
	hv.position = pos
	hv.rotation_degrees = Vector3(3.5, 18.0, -7.5)
	parent.add_child(hv)

	var rust_red := StandardMaterial3D.new()
	rust_red.albedo_color = Color("#7a3022")
	rust_red.roughness = 0.84
	rust_red.metallic = 0.34
	var rust_ochre := StandardMaterial3D.new()
	rust_ochre.albedo_color = Color("#8f5b28")
	rust_ochre.roughness = 0.82
	rust_ochre.metallic = 0.28
	var steel_dk := StandardMaterial3D.new()
	steel_dk.albedo_color = Color("#342e2a")
	steel_dk.roughness = 0.72
	steel_dk.metallic = 0.52
	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color("#1d1a18")
	tire_mat.roughness = 0.94

	# Massive sunken hull & grain hopper bin
	_create_visual_box("HarvesterHull", Vector3(5.6, 1.75, 2.35), Vector3(0.0, 1.25, 0.0), rust_red, hv)
	_create_visual_box("HarvesterHopper", Vector3(3.2, 1.35, 2.15), Vector3(-0.75, 2.72, 0.0), rust_ochre, hv)
	_create_visual_box("HarvesterHopperRim", Vector3(3.45, 0.16, 2.30), Vector3(-0.75, 3.42, 0.0), steel_dk, hv)
	# Elevated weathered glass cab frame overlooking the cutter header
	_create_visual_box("HarvesterCabRoof", Vector3(1.85, 0.14, 1.78), Vector3(1.72, 3.38, 0.0), rust_ochre, hv)
	for cx in [0.92, 2.52]:
		for cz in [-0.78, 0.78]:
			_create_visual_box("HarvesterCabPost_%d_%d" % [int(cx * 10), int(cz * 10)], Vector3(0.10, 1.35, 0.10), Vector3(cx, 2.70, cz), steel_dk, hv)
	# Angled unloading auger pipe & rusty vertical exhaust stack
	var auger := _create_cylinder("HarvesterAuger", 0.16, 3.8, Vector3(-2.6, 3.45, -0.45), Vector3(0.0, 0.0, 56.0), rust_ochre, hv)
	auger.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_create_cylinder("HarvesterExhaust", 0.08, 1.65, Vector3(-1.85, 3.85, 0.65), Vector3(0.0, 0.0, -8.0), steel_dk, hv)
	# Front wide cutter header & slatted harvester reel sunken into tall wheat
	_create_visual_box("HarvesterHeaderTrough", Vector3(1.15, 0.78, 3.65), Vector3(3.45, 0.58, 0.0), steel_dk, hv)
	_create_cylinder("HarvesterReelAxle", 0.10, 3.55, Vector3(3.75, 1.12, 0.0), Vector3(90.0, 0.0, 0.0), rust_ochre, hv)
	for ri in range(6):
		var ang := float(ri) * TAU / 6.0
		var rx := 3.75 + cos(ang) * 0.44
		var ry := 1.12 + sin(ang) * 0.44
		_create_visual_box("HarvesterReelBar_%d" % ri, Vector3(0.06, 0.06, 3.45), Vector3(rx, ry, 0.0), rust_red, hv)
	# Half-buried giant drive wheels
	for sz in [-1.25, 1.25]:
		_create_cylinder("HarvesterFrontTire_%d" % int(sz * 10), 0.92, 0.42, Vector3(1.55, 0.72, sz), Vector3(90.0, 0.0, 0.0), tire_mat, hv)
		_create_cylinder("HarvesterFrontHub_%d" % int(sz * 10), 0.46, 0.46, Vector3(1.55, 0.72, sz), Vector3(90.0, 0.0, 0.0), rust_ochre, hv)
		_create_cylinder("HarvesterRearTire_%d" % int(sz * 10), 0.56, 0.30, Vector3(-2.15, 0.48, sz * 0.90), Vector3(90.0, 0.0, 0.0), tire_mat, hv)


func _spawn_field_pennant_line(p_name: String, p0: Vector3, p1: Vector3, count: int, parent: Node) -> void:
	## Fluttering red-and-gold countryside field pennants strung between weathered timber stakes!
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color("#4a3322")
	wood_mat.roughness = 0.92
	_create_cylinder(p_name + "_StakeA", 0.06, 2.35, p0 + Vector3(0.0, 1.15, 0.0), Vector3(0.0, 0.0, -5.0), wood_mat, parent)
	_create_cylinder(p_name + "_StakeB", 0.06, 2.35, p1 + Vector3(0.0, 1.15, 0.0), Vector3(0.0, 0.0, 6.0), wood_mat, parent)
	var top_a := p0 + Vector3(0.0, 2.15, 0.0)
	var top_b := p1 + Vector3(0.0, 2.15, 0.0)
	_spawn_catenary_cable(top_a, top_b, 0.28, parent)

	var white_img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	white_img.fill(Color.WHITE)
	var white_tex := ImageTexture.create_from_image(white_img)
	var cols := [Color("#c9382c"), Color("#eab038"), Color("#b83328"), Color("#f2c852")]
	for i in range(count):
		var t := float(i + 1) / float(count + 1)
		var pos := top_a.lerp(top_b, t)
		var sag := 4.0 * t * (1.0 - t) * 0.28
		pos.y -= sag + 0.22
		var fcol: Color = cols[i % cols.size()] as Color
		var pmat := ShaderMaterial.new()
		pmat.shader = preload("res://shaders/outskirts_wheat_sway.gdshader")
		pmat.set_shader_parameter("wheat_tex", white_tex)
		pmat.set_shader_parameter("base_color", fcol.darkened(0.24))
		pmat.set_shader_parameter("mid_color", fcol)
		pmat.set_shader_parameter("tip_color", fcol.lightened(0.18))
		pmat.set_shader_parameter("sway_amount", 0.14)
		pmat.set_shader_parameter("wind_speed", 2.8)
		pmat.set_shader_parameter("backlight_strength", 0.28)
		pmat.set_shader_parameter("interact_strength", 0.0)
		var qm := QuadMesh.new()
		qm.size = Vector2(0.32, 0.42)
		var fl := MeshInstance3D.new()
		fl.name = "%s_Flag_%d" % [p_name, i]
		fl.mesh = qm
		fl.material_override = pmat
		fl.position = pos
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(fl)


func _spawn_golden_creek_and_footbridge(center_pos: Vector3, world_parent: Node, backdrop_parent: Node) -> void:
	## Vista 4 Hero Landmark: Shimmering Golden-Hour Winding Creek & Walkable Rustic Timber Footbridge (X = -114.5)
	var wood_dk := StandardMaterial3D.new()
	wood_dk.albedo_color = Color("#453020")
	wood_dk.roughness = 0.90
	var wood_pl := StandardMaterial3D.new()
	wood_pl.albedo_color = Color("#63462d")
	wood_pl.roughness = 0.86
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color("#4b463e")
	stone_mat.roughness = 0.86
	var moss_stone_mat := StandardMaterial3D.new()
	moss_stone_mat.albedo_color = Color("#3f4e34")
	moss_stone_mat.roughness = 0.90

	# Rich Fresnel golden-hour sunset-reflecting stream shader (liquid amber/rose sky reflection, current ripples, sun sparkle)
	var water_shader := Shader.new()
	water_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

varying vec3 v_wp;

float whash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float wnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(whash(i), whash(i + vec2(1.0, 0.0)), u.x),
		mix(whash(i + vec2(0.0, 1.0)), whash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Organic wavy shoreline edge mask so stream banks blend softly into reeds & soil
	float shore_wobble = (wnoise(vec2(UV.y * 12.0, 2.5)) - 0.5) * 0.14;
	float ux = clamp(UV.x + shore_wobble, 0.0, 1.0);
	float edge = smoothstep(0.02, 0.22, ux) * (1.0 - smoothstep(0.78, 0.98, ux));
	float bank_foam = (smoothstep(0.04, 0.16, ux) * (1.0 - smoothstep(0.16, 0.28, ux)))
		+ (smoothstep(0.72, 0.84, ux) * (1.0 - smoothstep(0.84, 0.96, ux)));

	// Layered downstream flowing water ripples
	float flow_a = wnoise(vec2(v_wp.x * 2.4 + sin(v_wp.z * 0.6) * 0.6, v_wp.z * 1.45 - TIME * 1.35));
	float flow_b = wnoise(vec2(v_wp.x * 4.6 - TIME * 0.35, v_wp.z * 2.9 - TIME * 2.15));
	float rip = flow_a * 0.58 + flow_b * 0.42;

	// Grazing-angle Fresnel sunset sky mirror reflection (deep dark twilight-teal water -> rich rippling sunset gold streaks!)
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 1.8);
	vec3 deep_water = vec3(0.05, 0.08, 0.12);
	vec3 mid_water = vec3(0.16, 0.18, 0.22);
	vec3 sky_amber = vec3(0.82, 0.44, 0.16);
	vec3 sky_gold = vec3(1.00, 0.72, 0.28);
	vec3 sky_glint = vec3(1.00, 0.94, 0.70);

	// Crisp flowing horizontal wave ripples catching the low western sunset sun!
	float wave_band = sin(v_wp.z * 7.8 - TIME * 2.4 + flow_a * 4.5) * 0.5 + 0.5;
	float wave_fine = sin(v_wp.z * 16.5 - TIME * 3.8 + flow_b * 5.2 + v_wp.x * 2.1) * 0.5 + 0.5;
	float ripple_crest = smoothstep(0.62, 0.94, wave_band * 0.62 + wave_fine * 0.38);
	float sun_path = exp(-pow((ux - 0.50) / 0.26, 2.0));
	float sparkle = smoothstep(0.76, 0.97, wave_fine * flow_a * 1.45) * sun_path;

	vec3 base_col = mix(deep_water, mid_water, clamp(rip * 0.65 + fresnel * 0.35, 0.0, 1.0));
	vec3 sky_ref = mix(sky_amber, sky_gold, clamp(ripple_crest * 0.75 + sun_path * 0.35, 0.0, 1.0));
	vec3 col = mix(base_col, sky_ref, clamp(0.18 + ripple_crest * 0.58 + fresnel * 0.22, 0.0, 0.88));
	col = mix(col, sky_glint, sparkle * 0.85);
	col = mix(col, vec3(0.62, 0.52, 0.36), bank_foam * 0.26 * (0.4 + 0.6 * flow_b));

	ALBEDO = col;
	EMISSION = mix(sky_amber, sky_glint, sparkle) * (ripple_crest * 0.24 + sparkle * 0.55) * edge;
	ROUGHNESS = mix(0.22, 0.05, clamp(ripple_crest + sparkle, 0.0, 1.0));
	METALLIC = 0.22;
	SPECULAR = 0.88;
	ALPHA = edge * 0.93;
}
"""
	var water_mat := ShaderMaterial.new()
	water_mat.shader = water_shader

	# Build a smooth, organically curving ribbons mesh for the Golden Creek following the valley floor!
	var build_creek_ribbon := func(mesh_name: String, z_start: float, z_end: float, half_w_start: float, half_w_end: float, segs: int) -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows: Array[Array] = []
		for i in range(segs + 1):
			var t := float(i) / float(segs)
			var wz := lerpf(z_start, z_end, t)
			var cx := _get_golden_creek_center_x(wz)
			var hw := lerpf(half_w_start, half_w_end, t) * (1.0 + 0.14 * sin(wz * 0.45))
			var wy_l := get_outskirts_ground_y(cx - hw, wz) + 0.032
			var wy_r := get_outskirts_ground_y(cx + hw, wz) + 0.032
			var wy := minf(wy_l, wy_r)
			rows.append([Vector3(cx - hw, wy, wz), Vector3(cx + hw, wy, wz), t])
		for i in range(segs):
			var r0: Array = rows[i]
			var r1: Array = rows[i + 1]
			var l0: Vector3 = r0[0] as Vector3
			var rr0: Vector3 = r0[1] as Vector3
			var l1: Vector3 = r1[0] as Vector3
			var rr1: Vector3 = r1[1] as Vector3
			var v0 := float(r0[2])
			var v1 := float(r1[2])
			# CW winding looking down from +Y (l0->l1->rr1, l0->rr1->rr0 when z decreases)
			var tris := (
				[[l0, Vector2(0.0, v0)], [l1, Vector2(0.0, v1)], [rr1, Vector2(1.0, v1)], [l0, Vector2(0.0, v0)], [rr1, Vector2(1.0, v1)], [rr0, Vector2(1.0, v0)]]
				if z_end < z_start
				else [[l0, Vector2(0.0, v0)], [rr1, Vector2(1.0, v1)], [l1, Vector2(0.0, v1)], [l0, Vector2(0.0, v0)], [rr0, Vector2(1.0, v0)], [rr1, Vector2(1.0, v1)]]
			)
			for pt in tris:
				st.set_uv(pt[1] as Vector2)
				st.add_vertex(pt[0] as Vector3)
		st.generate_normals()
		var inst := MeshInstance3D.new()
		inst.name = mesh_name
		inst.mesh = st.commit()
		inst.material_override = water_mat
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		backdrop_parent.add_child(inst)

	# Continuous curving creek behind and under the bridge (Z = +1.4 .. -42.0) and foreground south channel (Z = +1.4 .. +10.5)
	build_creek_ribbon.call("GoldenCreekNorth", 1.35, -44.0, 1.85, 2.55, 28)
	build_creek_ribbon.call("GoldenCreekSouth", 1.35, 10.5, 1.85, 2.25, 10)

	# Mossy creek-bank stones & boulders grounded organically along both curving banks
	var bank_zs := [-2.8, -4.8, -7.4, -10.4, -14.2, 2.3, 4.1, 6.2]
	for bzi in range(bank_zs.size()):
		var bz := float(bank_zs[bzi])
		var bcx := _get_golden_creek_center_x(bz)
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var rx := bcx + side * (2.15 + float((bzi * 3) % 3) * 0.28)
			var rgy := get_outskirts_ground_y(rx, bz)
			var rh := 0.22 + float((bzi + int(side > 0.0)) % 3) * 0.08
			var cm := CylinderMesh.new()
			cm.top_radius = 0.22 + float(bzi % 2) * 0.08
			cm.bottom_radius = 0.42 + float(bzi % 2) * 0.12
			cm.height = rh
			cm.radial_segments = 7
			var rk := MeshInstance3D.new()
			rk.name = "CreekBankRock_%d_%d" % [bzi, int(side > 0.0)]
			rk.mesh = cm
			rk.material_override = moss_stone_mat if ((bzi + int(side > 0.0)) % 2 == 0) else stone_mat
			rk.position = Vector3(rx, rgy - 0.06 + rh * 0.5, bz)
			rk.scale = Vector3(1.25, 0.82, 0.92)
			rk.rotation_degrees = Vector3(float((bzi % 3) - 1) * 5.0, float(bzi * 37 + int(side * 22)), float((bzi % 2) * 6 - 3))
			rk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world_parent.add_child(rk)

	# Lush swaying tall golden creek reeds & riverside shrubs lining both banks!
	var reed_buckets: Array = [[], []]
	var shrub_xf: Array[Transform3D] = []
	for rzi in range(18):
		var rz := -2.5 - float(rzi) * 1.45
		var rcx := _get_golden_creek_center_x(rz)
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var bx := rcx + side * (1.85 + float(rzi % 3) * 0.22)
			var sc_h := 1.05 + float(rzi % 3) * 0.18
			var sc_w := 0.95 + float((rzi + 1) % 3) * 0.18
			var xf := _make_grounded_card_transform(bx, rz, Vector2(1.06, 1.24), sc_w, sc_h, side * 22.0, side * 6.0, side < 0.0, 0.12)
			(reed_buckets[rzi % 2] as Array).append(xf)
			if rzi % 3 == 0 and rz > -20.0:
				var sxf := _make_grounded_card_transform(bx + side * 0.75, rz - 0.3, Vector2(1.55, 1.05), 1.0 + float(rzi % 2) * 0.25, 0.92 + float(rzi % 2) * 0.22, side * 18.0, 0.0, side < 0.0, 0.12)
				shrub_xf.append(sxf)
	for ri in range(2):
		var typed_reeds: Array[Transform3D] = []
		for t in reed_buckets[ri]:
			typed_reeds.append(t as Transform3D)
		_spawn_wheat_multimesh_batch("CreekBankReeds_%d" % ri, Vector2(1.06, 1.24), PixelArtFactory.get_outskirts_wheat_material(ri, "mid"), typed_reeds, backdrop_parent)
	if not shrub_xf.is_empty():
		_spawn_wheat_multimesh_batch("CreekBankShrubs", Vector2(1.55, 1.05), PixelArtFactory.get_outskirts_shrub_material(0), shrub_xf, backdrop_parent)

	# Flush Walkable Weathered Timber Footbridge Deck (X = -117.2 .. -111.8, Y = 0.025, ZERO trip-lip!)
	var br := Node3D.new()
	br.name = "GoldenCreekFootbridge"
	br.position = center_pos
	world_parent.add_child(br)
	for pli in range(11):
		var px := -2.5 + float(pli) * 0.50
		var pl := _create_visual_box("BridgePlank_%d" % pli, Vector3(0.44, 0.04, 3.55), Vector3(px, 0.028, -0.40), wood_pl if (pli % 2 == 0) else wood_dk, br)
		pl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Side stringer curbs (outside player Z bounds) & rustic timber north railing posts
	_create_visual_box("BridgeCurbN", Vector3(5.6, 0.14, 0.18), Vector3(0.0, 0.09, -2.14), wood_dk, br)
	_create_visual_box("BridgeCurbS", Vector3(5.6, 0.12, 0.16), Vector3(0.0, 0.08, 1.38), wood_dk, br)
	for bx in [-2.6, -0.88, 0.88, 2.6]:
		_create_visual_box("BridgePostN_%d" % int((bx + 3.0) * 10), Vector3(0.14, 1.02, 0.14), Vector3(bx, 0.51, -2.18), wood_dk, br)
	_create_visual_box("BridgeHandrailN", Vector3(5.45, 0.10, 0.10), Vector3(0.0, 0.96, -2.18), wood_pl, br)
	_create_visual_box("BridgeMidrailN", Vector3(5.45, 0.07, 0.07), Vector3(0.0, 0.54, -2.18), wood_dk, br)


func _spawn_vintage_tractor(pos: Vector3, parent: Node) -> void:
	## Sculpted rusted pre-collapse farm tractor for Sub-Zone A (X = -48.5)
	var tr := Node3D.new()
	tr.name = "AbandonedFarmTractor"
	tr.position = pos
	tr.rotation_degrees = Vector3(0.0, 14.0, 0.0)
	parent.add_child(tr)

	var body_rust := StandardMaterial3D.new()
	body_rust.albedo_color = Color("#6b4928")
	body_rust.roughness = 0.80
	body_rust.metallic = 0.32
	var hood_green := StandardMaterial3D.new()
	hood_green.albedo_color = Color("#4a5738")
	hood_green.roughness = 0.76
	hood_green.metallic = 0.24
	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color("#1e1b18")
	tire_mat.roughness = 0.92
	var hub_mat := StandardMaterial3D.new()
	hub_mat.albedo_color = Color("#8f6834")
	hub_mat.roughness = 0.65
	hub_mat.metallic = 0.40

	# Chassis & rusted engine hood
	_create_visual_box("TractorChassis", Vector3(3.1, 0.42, 1.25), Vector3(0.0, 0.78, 0.0), body_rust, tr)
	_create_visual_box("TractorHood", Vector3(1.85, 0.84, 0.96), Vector3(0.68, 1.36, 0.0), hood_green, tr)
	_create_visual_box("TractorGrille", Vector3(0.14, 0.78, 0.86), Vector3(1.62, 1.34, 0.0), body_rust, tr)
	# Vertical exhaust stack & open rusted cab frame
	_create_cylinder("TractorExhaust", 0.06, 1.35, Vector3(0.95, 2.30, 0.36), Vector3(0.0, 0.0, -6.0), body_rust, tr)
	_create_visual_box("TractorSeat", Vector3(0.58, 0.44, 0.64), Vector3(-0.75, 1.32, 0.0), body_rust, tr)
	_create_visual_box("TractorCabRoof", Vector3(1.38, 0.10, 1.32), Vector3(-0.72, 2.52, 0.0), hood_green, tr)
	for cx in [-1.32, -0.14]:
		for cz in [-0.58, 0.58]:
			_create_visual_box("TractorCabPost_%d_%d" % [int(cx * 10), int(cz * 10)], Vector3(0.08, 1.50, 0.08), Vector3(cx, 1.75, cz), body_rust, tr)
	# Huge rear treaded tractor wheels & smaller front wheels
	for side_z in [-0.74, 0.74]:
		_create_cylinder("RearTire_%d" % int(side_z * 10), 0.76, 0.34, Vector3(-0.92, 0.76, side_z), Vector3(90.0, 0.0, 0.0), tire_mat, tr)
		_create_cylinder("RearHub_%d" % int(side_z * 10), 0.38, 0.38, Vector3(-0.92, 0.76, side_z), Vector3(90.0, 0.0, 0.0), hub_mat, tr)
		_create_cylinder("FrontTire_%d" % int(side_z * 10), 0.44, 0.24, Vector3(1.22, 0.44, side_z * 0.86), Vector3(90.0, 0.0, 0.0), tire_mat, tr)
		_create_cylinder("FrontHub_%d" % int(side_z * 10), 0.22, 0.28, Vector3(1.22, 0.44, side_z * 0.86), Vector3(90.0, 0.0, 0.0), hub_mat, tr)


func _spawn_hay_bale(bale_name: String, pos: Vector3, is_round: bool, rot_y: float, parent: Node) -> void:
	var hay_mat := StandardMaterial3D.new()
	hay_mat.albedo_color = Color("#b88635")
	hay_mat.roughness = 0.95
	hay_mat.metallic = 0.0
	if is_round:
		var b := _create_cylinder(bale_name, 0.64, 1.18, pos + Vector3(0.0, 0.64, 0.0), Vector3(90.0, rot_y, 0.0), hay_mat, parent)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	else:
		var b2 := _create_visual_box(bale_name, Vector3(1.28, 0.62, 0.78), pos + Vector3(0.0, 0.31, 0.0), hay_mat, parent)
		b2.rotation_degrees.y = rot_y


func _spawn_wooden_windmill(wm_name: String, pos: Vector3, height: float, rotor_speed: float, parent: Node) -> void:
	## Iconic tall wooden lattice Wind-Pump Windmill with rotating multi-blade fan wheel
	var wm := Node3D.new()
	wm.name = wm_name
	wm.position = pos
	parent.add_child(wm)

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color("#4a3322")
	wood_mat.roughness = 0.90
	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color("#5e5449")
	iron_mat.roughness = 0.72
	iron_mat.metallic = 0.46
	var blade_mat := StandardMaterial3D.new()
	blade_mat.albedo_color = Color("#8f6838")
	blade_mat.roughness = 0.80
	blade_mat.metallic = 0.18

	var base_half := height * 0.14
	var top_half := height * 0.045
	# 4 battered corner timber legs in LOCAL space (NEVER global look_at_from_position!)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var p0 := Vector3(sx * base_half, 0.0, sz * base_half)
			var p1 := Vector3(sx * top_half, height, sz * top_half)
			var leg := _spawn_brace_beam(p0, p1, 0.18, wood_mat, wm)
			leg.name = "Leg_%d_%d" % [int(sx), int(sz)]

	# Horizontal ladder/collar rungs every 22% height
	for ti in range(1, 5):
		var t := float(ti) / 5.0
		var y := height * t
		var hw := lerpf(base_half, top_half, t) * 2.05
		_create_visual_box("TierF_%d" % ti, Vector3(hw, 0.11, 0.11), Vector3(0.0, y, hw * 0.5), wood_mat, wm)
		_create_visual_box("TierB_%d" % ti, Vector3(hw, 0.11, 0.11), Vector3(0.0, y, -hw * 0.5), wood_mat, wm)
		_create_visual_box("TierL_%d" % ti, Vector3(0.11, 0.11, hw), Vector3(-hw * 0.5, y, 0.0), wood_mat, wm)
		_create_visual_box("TierR_%d" % ti, Vector3(0.11, 0.11, hw), Vector3(hw * 0.5, y, 0.0), wood_mat, wm)

	# Central pump pipe, crown platform & directional tail vane
	_create_cylinder("PumpRod", 0.07, height, Vector3(0.0, height * 0.5, 0.0), Vector3.ZERO, iron_mat, wm)
	_create_visual_box("CrownDeck", Vector3(top_half * 3.4, 0.18, top_half * 3.4), Vector3(0.0, height, 0.0), wood_mat, wm)
	_create_visual_box("Nacelle", Vector3(0.46, 0.42, 1.05), Vector3(0.0, height + 0.42, 0.0), iron_mat, wm)
	_create_visual_box("TailBoom", Vector3(0.10, 0.10, 2.25), Vector3(0.0, height + 0.45, -1.25), iron_mat, wm)
	_create_visual_box("TailVane", Vector3(0.08, 1.05, 1.35), Vector3(0.0, height + 0.52, -2.35), blade_mat, wm)

	# Rotating 10-blade fan wheel on front (+Z face so clearly readable in 2.5D side camera!)
	var rotor := Node3D.new()
	rotor.name = wm_name + "_Rotor"
	rotor.position = Vector3(0.0, height + 0.44, 0.68)
	wm.add_child(rotor)
	var wheel_r := height * 0.255
	_create_cylinder("RotorHub", 0.24, 0.26, Vector3.ZERO, Vector3(90.0, 0.0, 0.0), iron_mat, rotor)
	var blade_count := 10
	for bi in range(blade_count):
		var ang := float(bi) * TAU / float(blade_count)
		var bholder := Node3D.new()
		bholder.rotation.z = ang
		rotor.add_child(bholder)
		_create_visual_box("Spoke_%d" % bi, Vector3(0.06, wheel_r, 0.06), Vector3(0.0, wheel_r * 0.5, 0.0), iron_mat, bholder)
		var blade := _create_visual_box("Blade_%d" % bi, Vector3(0.42, wheel_r * 0.68, 0.04), Vector3(0.0, wheel_r * 0.66, 0.03), blade_mat, bholder)
		blade.rotation_degrees.y = 18.0
	_windmill_rotors.append({"node": rotor, "speed": rotor_speed})


func _spawn_homestead_barn_and_silo(parent: Node) -> void:
	## Sub-Zone B Hero Landmark: Weathered Timber & Corrugated Homestead Barn, Porch, Grain Silo & Laundry Line
	var barn := Node3D.new()
	barn.name = "OutskirtsHomesteadBarn"
	barn.position = Vector3(-89.2, 0.0, -6.2)
	parent.add_child(barn)

	var barn_red := StandardMaterial3D.new()
	barn_red.albedo_color = Color("#6e2e22")
	barn_red.roughness = 0.88
	var trim_wood := StandardMaterial3D.new()
	trim_wood.albedo_color = Color("#3b281c")
	trim_wood.roughness = 0.90
	var tin_roof := StandardMaterial3D.new()
	tin_roof.albedo_color = Color("#574c41")
	tin_roof.roughness = 0.68
	tin_roof.metallic = 0.44
	var warm_win := _make_emissive_mat(Color("#ffcb78"), Color("#ff9838"), 1.35)
	var lantern_glow := _make_emissive_mat(Color("#ffe59c"), Color("#ffb545"), 2.0)

	# Main barn body & gable peak
	_create_visual_box("BarnMainWall", Vector3(9.4, 4.8, 5.4), Vector3(0.0, 2.4, 0.0), barn_red, barn)
	_create_visual_box("BarnUpperGable", Vector3(6.2, 1.8, 5.2), Vector3(0.0, 5.65, 0.0), barn_red, barn)
	# Pitched corrugated tin roof slopes
	var roof_l := _create_visual_box("BarnRoofL", Vector3(5.9, 0.22, 6.2), Vector3(-2.55, 5.85, 0.0), tin_roof, barn)
	roof_l.rotation_degrees.z = 26.0
	var roof_r := _create_visual_box("BarnRoofR", Vector3(5.9, 0.22, 6.2), Vector3(2.55, 5.85, 0.0), tin_roof, barn)
	roof_r.rotation_degrees.z = -26.0
	_create_visual_box("BarnRidgeBeam", Vector3(0.32, 0.26, 6.35), Vector3(0.0, 7.08, 0.0), trim_wood, barn)

	# Barn timber corner posts, X-braced double doors & loft hay-hatch
	for bx in [-4.65, -1.65, 1.65, 4.65]:
		_create_visual_box("BarnPost_%d" % int(bx * 10), Vector3(0.24, 4.9, 0.24), Vector3(bx, 2.45, 2.72), trim_wood, barn)
	_create_visual_box("BarnDoorFrame", Vector3(3.15, 3.15, 0.14), Vector3(0.0, 1.62, 2.72), trim_wood, barn)
	_create_visual_box("BarnDoorInner", Vector3(2.85, 2.90, 0.10), Vector3(0.0, 1.56, 2.75), barn_red, barn)
	var x_a := _create_visual_box("BarnDoorBraceA", Vector3(3.4, 0.14, 0.12), Vector3(0.0, 1.56, 2.80), trim_wood, barn)
	x_a.rotation_degrees.z = 42.0
	var x_b := _create_visual_box("BarnDoorBraceB", Vector3(3.4, 0.14, 0.12), Vector3(0.0, 1.56, 2.80), trim_wood, barn)
	x_b.rotation_degrees.z = -42.0
	# Loft hay opening + pulley beam
	_create_visual_box("BarnLoftFrame", Vector3(1.75, 1.35, 0.18), Vector3(0.0, 4.95, 2.66), trim_wood, barn)
	_create_visual_box("BarnLoftGlow", Vector3(1.45, 1.05, 0.12), Vector3(0.0, 4.95, 2.70), warm_win, barn)
	_create_visual_box("BarnPulleyBeam", Vector3(0.20, 0.20, 1.45), Vector3(0.0, 6.35, 3.15), trim_wood, barn)
	# Warm glowing side windows
	for wx in [-3.15, 3.15]:
		_create_visual_box("BarnWinFrame_%d" % int(wx * 10), Vector3(1.22, 1.12, 0.16), Vector3(wx, 2.35, 2.72), trim_wood, barn)
		_create_visual_box("BarnWinPane_%d" % int(wx * 10), Vector3(0.98, 0.88, 0.10), Vector3(wx, 2.35, 2.76), warm_win, barn)

	# Front Wooden Homestead Porch (Z local +2.7 .. +4.1 => world Z -3.5 .. -2.1)
	_create_visual_box("PorchDeck", Vector3(9.6, 0.22, 1.55), Vector3(0.0, 0.16, 3.45), trim_wood, barn)
	var porch_roof := _create_visual_box("PorchAwning", Vector3(9.8, 0.14, 1.85), Vector3(0.0, 3.32, 3.55), tin_roof, barn)
	porch_roof.rotation_degrees.x = 12.0
	for px in [-4.55, -1.65, 1.65, 4.55]:
		_create_visual_box("PorchPost_%d" % int(px * 10), Vector3(0.16, 3.05, 0.16), Vector3(px, 1.68, 4.15), trim_wood, barn)
	_create_visual_box("PorchRailL", Vector3(2.85, 0.10, 0.10), Vector3(-3.10, 1.05, 4.15), trim_wood, barn)
	_create_visual_box("PorchRailR", Vector3(2.85, 0.10, 0.10), Vector3(3.10, 1.05, 4.15), trim_wood, barn)

	# Hanging Brass Porch Lantern (warm welcoming beacon for Homesteader Mara!)
	_create_visual_box("PorchLantern", Vector3(0.24, 0.34, 0.24), Vector3(1.45, 2.78, 4.05), lantern_glow, barn)
	var porch_light := OmniLight3D.new()
	porch_light.name = "HomesteadPorchLight"
	porch_light.light_color = Color("#ffbd5e")
	porch_light.light_energy = 2.15
	porch_light.omni_range = 8.8
	porch_light.light_volumetric_fog_energy = 0.0
	porch_light.position = Vector3(1.45, 2.55, 4.25)
	barn.add_child(porch_light)

	_spawn_weathered_sign("Sign_Homestead", "LAST HARVEST BARN", Vector3(-89.2, 3.75, -2.02), Vector2(3.6, 0.48), Color("#ffd27d"), Color("#21140d"))

	# Rusted Cylindrical Grain Silo (X = -98.5, Z = -7.2)
	var silo_mat := StandardMaterial3D.new()
	silo_mat.albedo_color = Color("#6e5b4b")
	silo_mat.roughness = 0.72
	silo_mat.metallic = 0.48
	var silo_band := StandardMaterial3D.new()
	silo_band.albedo_color = Color("#4a382c")
	silo_band.roughness = 0.78
	silo_band.metallic = 0.55
	var silo_pos := Vector3(-98.5, 0.0, -7.2)
	_create_cylinder("GrainSiloBody", 2.15, 9.6, silo_pos + Vector3(0.0, 4.8, 0.0), Vector3.ZERO, silo_mat, parent)
	var silo_cap := CylinderMesh.new()
	silo_cap.top_radius = 0.15
	silo_cap.bottom_radius = 2.35
	silo_cap.height = 2.1
	silo_cap.radial_segments = 14
	var cap_inst := MeshInstance3D.new()
	cap_inst.name = "GrainSiloRoof"
	cap_inst.mesh = silo_cap
	cap_inst.material_override = tin_roof
	cap_inst.position = silo_pos + Vector3(0.0, 10.65, 0.0)
	parent.add_child(cap_inst)
	for sy in [2.2, 4.6, 7.0, 9.2]:
		_create_cylinder("SiloBand_%d" % int(sy * 10), 2.22, 0.14, silo_pos + Vector3(0.0, sy, 0.0), Vector3.ZERO, silo_band, parent)

	# Fluttering Laundry Line strung between Barn west corner (-93.8) and wooden post (-101.2)
	_create_cylinder("LaundryPost", 0.09, 3.2, Vector3(-101.2, 1.6, -3.55), Vector3.ZERO, trim_wood, parent)
	_spawn_catenary_cable(Vector3(-93.8, 3.05, -3.55), Vector3(-101.2, 3.05, -3.55), 0.34, parent)
	var cloth_cols := [Color("#d9c29c"), Color("#9e4234"), Color("#4b6c7a"), Color("#c99442"), Color("#cfc8b8")]
	for ci in range(cloth_cols.size()):
		var t := float(ci + 1) / float(cloth_cols.size() + 1)
		var cx := lerpf(-93.8, -101.2, t)
		var sag := 4.0 * t * (1.0 - t) * 0.34
		var cy := 3.05 - sag - 0.38
		var cmat := ShaderMaterial.new()
		cmat.shader = preload("res://shaders/outskirts_wheat_sway.gdshader")
		var white_img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		white_img.fill(Color.WHITE)
		cmat.set_shader_parameter("wheat_tex", ImageTexture.create_from_image(white_img))
		cmat.set_shader_parameter("base_color", (cloth_cols[ci] as Color).darkened(0.18))
		cmat.set_shader_parameter("mid_color", cloth_cols[ci] as Color)
		cmat.set_shader_parameter("tip_color", (cloth_cols[ci] as Color).lightened(0.10))
		cmat.set_shader_parameter("sway_amount", 0.10)
		cmat.set_shader_parameter("wind_speed", 2.4)
		cmat.set_shader_parameter("backlight_strength", 0.14)
		var cloth := MeshInstance3D.new()
		cloth.name = "LaundryCloth_%d" % ci
		var qm := QuadMesh.new()
		qm.size = Vector2(0.62 + float(ci % 2) * 0.18, 0.72)
		cloth.mesh = qm
		cloth.material_override = cmat
		cloth.position = Vector3(cx, cy, -3.55)
		cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(cloth)


func _spawn_exile_caravan(pos: Vector3, parent: Node) -> void:
	## Parked Exile Caravan at Sub-Zone B (X = -105.0, Z = -4.2)
	var car := Node3D.new()
	car.name = "OutskirtsExileCaravan"
	car.position = pos
	car.rotation_degrees.y = -6.0
	parent.add_child(car)

	var teal_lower := StandardMaterial3D.new()
	teal_lower.albedo_color = Color("#3d615c")
	teal_lower.roughness = 0.72
	teal_lower.metallic = 0.22
	var cream_upper := StandardMaterial3D.new()
	cream_upper.albedo_color = Color("#c4b293")
	cream_upper.roughness = 0.70
	var metal_mat := PixelArtFactory.get_metal_material()
	var win_mat := _make_emissive_mat(Color("#ffcf80"), Color("#ff9e3b"), 1.15)

	_create_visual_box("ExileLower", Vector3(5.2, 1.08, 2.15), Vector3(0.0, 0.94, 0.0), teal_lower, car)
	_create_visual_box("ExileUpper", Vector3(5.05, 1.02, 2.08), Vector3(0.0, 1.96, 0.0), cream_upper, car)
	_create_visual_box("ExileRoof", Vector3(4.8, 0.16, 1.90), Vector3(0.0, 2.52, 0.0), metal_mat, car)
	_create_visual_box("ExileWin1", Vector3(1.15, 0.54, 0.08), Vector3(-1.1, 1.84, 1.06), win_mat, car)
	_create_visual_box("ExileWin2", Vector3(0.92, 0.54, 0.08), Vector3(1.15, 1.84, 1.06), win_mat, car)
	for wx in [-1.35, 1.35]:
		_create_cylinder("ExileWheel_%d" % int(wx * 10), 0.35, 0.24, Vector3(wx, 0.35, 0.96), Vector3(90.0, 0.0, 0.0), metal_mat, car)
	_spawn_striped_awning("ExileAwning", 3.2, pos + Vector3(0.1, 2.18, 1.46), Color("#8f472a"), Color("#d6c29a"), 1.05)


func _spawn_distant_barn(b_name: String, pos: Vector3, scale_f: float, parent: Node) -> void:
	var barn_col := StandardMaterial3D.new()
	barn_col.albedo_color = Color("#633122")
	barn_col.roughness = 0.92
	var roof_col := StandardMaterial3D.new()
	roof_col.albedo_color = Color("#47392e")
	roof_col.roughness = 0.88
	var b := Node3D.new()
	b.name = b_name
	b.position = pos
	b.scale = Vector3.ONE * scale_f
	parent.add_child(b)
	var body := _create_visual_box("DBody", Vector3(7.6, 4.2, 4.4), Vector3(0.0, 2.1, 0.0), barn_col, b)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rl := _create_visual_box("DRoofL", Vector3(4.8, 0.22, 4.8), Vector3(-2.0, 4.9, 0.0), roof_col, b)
	rl.rotation_degrees.z = 26.0
	rl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rr := _create_visual_box("DRoofR", Vector3(4.8, 0.22, 4.8), Vector3(2.0, 4.9, 0.0), roof_col, b)
	rr.rotation_degrees.z = -26.0
	rr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var silo := _create_cylinder("DSilo", 1.45, 7.6, Vector3(5.2, 3.8, -0.5), Vector3.ZERO, roof_col, b)
	silo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _spawn_farmland_scarecrow(pos: Vector3, parent: Node) -> void:
	## Rustic fluttering wooden scarecrow standing watch over the golden wheat fields
	var sc := Node3D.new()
	sc.name = "FarmlandScarecrow"
	sc.position = pos
	sc.rotation_degrees = Vector3(0.0, 12.0, -4.5)
	parent.add_child(sc)

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color("#4a3322")
	wood_mat.roughness = 0.92
	var burlap_mat := StandardMaterial3D.new()
	burlap_mat.albedo_color = Color("#b8955c")
	burlap_mat.roughness = 0.94
	var coat_mat := StandardMaterial3D.new()
	coat_mat.albedo_color = Color("#7a3426")
	coat_mat.roughness = 0.90
	var hat_mat := StandardMaterial3D.new()
	hat_mat.albedo_color = Color("#c79a42")
	hat_mat.roughness = 0.92
	var hat_band := StandardMaterial3D.new()
	hat_band.albedo_color = Color("#4d2219")
	hat_band.roughness = 0.88
	var straw_mat := StandardMaterial3D.new()
	straw_mat.albedo_color = Color("#e3be54")
	straw_mat.roughness = 0.92

	# Vertical stake & crossbar arms
	_create_cylinder("ScarePost", 0.065, 2.55, Vector3(0.0, 1.25, 0.0), Vector3.ZERO, wood_mat, sc)
	_create_cylinder("ScareCrossbar", 0.052, 2.05, Vector3(0.0, 1.82, 0.0), Vector3(0.0, 0.0, 90.0), wood_mat, sc)
	# Stuffed tattered farm coat torso
	_create_visual_box("ScareTorso", Vector3(0.54, 0.82, 0.28), Vector3(0.0, 1.56, 0.0), coat_mat, sc)
	_create_visual_box("ScareApron", Vector3(0.46, 0.36, 0.30), Vector3(0.0, 1.12, 0.0), burlap_mat, sc)
	# Fluttering cloth sleeves hanging from crossbar ends (animated in _process!)
	for side_x in [-0.72, 0.72]:
		var sleeve_piv := Node3D.new()
		sleeve_piv.name = "ScareSleevePivot_%d" % int(side_x * 10)
		sleeve_piv.position = Vector3(side_x, 1.78, 0.0)
		sc.add_child(sleeve_piv)
		_create_visual_box("SleeveCloth", Vector3(0.48, 0.34, 0.16), Vector3(0.0, -0.16, 0.0), coat_mat, sleeve_piv)
		_create_visual_box("StrawCuff", Vector3(0.24, 0.10, 0.14), Vector3(signf(side_x) * 0.28, -0.02, 0.0), straw_mat, sleeve_piv)
		_scarecrow_sleeves.append(sleeve_piv)
	# Stuffed burlap head (octagonal cylinder, zero SphereMesh) + woven wide-brimmed straw hat
	_create_cylinder("ScareHead", 0.19, 0.34, Vector3(0.0, 2.18, 0.0), Vector3(0.0, 0.0, 6.0), burlap_mat, sc)
	_create_cylinder("ScareHatBrim", 0.48, 0.05, Vector3(0.02, 2.38, 0.0), Vector3(4.0, 0.0, -8.0), hat_mat, sc)
	_create_cylinder("ScareHatCrown", 0.22, 0.24, Vector3(0.02, 2.50, 0.0), Vector3(4.0, 0.0, -8.0), hat_mat, sc)
	_create_cylinder("ScareHatBand", 0.23, 0.06, Vector3(0.02, 2.42, 0.0), Vector3(4.0, 0.0, -8.0), hat_band, sc)


func _spawn_wooden_farm_cart(pos: Vector3, parent: Node) -> void:
	## Weathered rustic wooden farm cart piled with golden hay & harvest crates
	var cart := Node3D.new()
	cart.name = "WeatheredWoodenFarmCart"
	cart.position = pos
	cart.rotation_degrees = Vector3(0.0, -14.0, 0.0)
	parent.add_child(cart)

	var wood_dk := StandardMaterial3D.new()
	wood_dk.albedo_color = Color("#4a3322")
	wood_dk.roughness = 0.92
	var wood_mid := StandardMaterial3D.new()
	wood_mid.albedo_color = Color("#6e4d32")
	wood_mid.roughness = 0.88
	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color("#3b3530")
	iron_mat.roughness = 0.72
	iron_mat.metallic = 0.45

	# Slatted wooden cart bed & side rails
	_create_visual_box("CartBed", Vector3(2.35, 0.12, 1.28), Vector3(0.0, 0.64, 0.0), wood_mid, cart)
	for sz in [-0.62, 0.62]:
		_create_visual_box("CartSideRailB_%d" % int(sz * 10), Vector3(2.35, 0.14, 0.08), Vector3(0.0, 0.92, sz), wood_dk, cart)
		_create_visual_box("CartSideRailT_%d" % int(sz * 10), Vector3(2.35, 0.12, 0.08), Vector3(0.0, 1.24, sz), wood_mid, cart)
		for px in [-1.10, -0.35, 0.35, 1.10]:
			_create_visual_box("CartStake_%d_%d" % [int(sz * 10), int(px * 10)], Vector3(0.08, 0.68, 0.08), Vector3(px, 0.98, sz), wood_dk, cart)
	_create_visual_box("CartBackBoard", Vector3(0.10, 0.62, 1.24), Vector3(-1.14, 0.95, 0.0), wood_dk, cart)
	# Resting twin pulling shafts angled down toward dirt road
	for sz in [-0.36, 0.36]:
		var sh := _create_visual_box("CartShaft_%d" % int(sz * 10), Vector3(1.55, 0.08, 0.08), Vector3(1.80, 0.40, sz), wood_dk, cart)
		sh.rotation_degrees.z = -18.0
	# Spoked wooden wagon wheels
	for sz in [-0.72, 0.72]:
		var w_hub := _create_cylinder("CartWheelHub_%d" % int(sz * 10), 0.14, 0.16, Vector3(-0.15, 0.56, sz), Vector3(90.0, 0.0, 0.0), iron_mat, cart)
		w_hub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var w_rim := _create_cylinder("CartWheelRim_%d" % int(sz * 10), 0.56, 0.10, Vector3(-0.15, 0.56, sz), Vector3(90.0, 0.0, 0.0), wood_dk, cart)
		w_rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Golden hay bales stacked cleanly inside the cart bed
	_spawn_hay_bale("CartHay1", Vector3(-0.35, 0.70, 0.0), false, 6.0, cart)
	_spawn_hay_bale("CartHay2", Vector3(0.55, 0.70, 0.08), false, -8.0, cart)
	_spawn_hay_bale("CartHay3", Vector3(0.05, 1.28, -0.04), false, 14.0, cart)


func _spawn_wooden_waystation_shelter(pos: Vector3, parent: Node) -> void:
	## Weathered wooden rural Transit Waystation Shelter at X = -70.0 (blends naturally into golden farmland!)
	var sh := Node3D.new()
	sh.name = "OutskirtsWoodenWaystation"
	sh.position = pos
	parent.add_child(sh)

	var timber_dk := StandardMaterial3D.new()
	timber_dk.albedo_color = Color("#463122")
	timber_dk.roughness = 0.92
	var timber_mid := StandardMaterial3D.new()
	timber_mid.albedo_color = Color("#6b4b31")
	timber_mid.roughness = 0.88
	var shingle_mat := StandardMaterial3D.new()
	shingle_mat.albedo_color = Color("#544335")
	shingle_mat.roughness = 0.86
	var lantern_mat := _make_emissive_mat(Color("#ffebb0"), Color("#ffba4d"), 1.85)

	# Raised wooden plank deck
	_create_visual_box("WayDeck", Vector3(4.3, 0.14, 2.05), Vector3(0.0, 0.07, -1.78), timber_dk, sh)
	# 4 sturdy timber posts
	for px in [-1.92, 1.92]:
		_create_visual_box("WayPostF_%d" % int(px * 10), Vector3(0.15, 2.55, 0.15), Vector3(px, 1.34, -0.95), timber_dk, sh)
		_create_visual_box("WayPostB_%d" % int(px * 10), Vector3(0.15, 2.82, 0.15), Vector3(px, 1.48, -2.55), timber_dk, sh)
	# Slatted wooden windbreak back wall & side wainscot
	for sy in [0.45, 0.92, 1.38, 1.85, 2.32]:
		_create_visual_box("WaySlat_%d" % int(sy * 10), Vector3(3.85, 0.34, 0.08), Vector3(0.0, sy, -2.55), timber_mid, sh)
	# Sloped rustic wooden shingle roof with eaves overhang
	var roof := _create_visual_box("WayRoof", Vector3(4.65, 0.14, 2.45), Vector3(0.0, 2.84, -1.75), shingle_mat, sh)
	roof.rotation_degrees.x = 11.0
	_create_visual_box("WayFascia", Vector3(4.65, 0.16, 0.08), Vector3(0.0, 2.60, -0.60), timber_dk, sh)
	# Rustic wooden waiting bench on the right half (leaving left/center clear for Metro terminal)
	_create_visual_box("WayBenchSeat", Vector3(1.38, 0.09, 0.44), Vector3(1.12, 0.56, -2.18), timber_mid, sh)
	for lx in [0.58, 1.66]:
		_create_visual_box("WayBenchLeg_%d" % int(lx * 10), Vector3(0.10, 0.48, 0.38), Vector3(lx, 0.30, -2.18), timber_dk, sh)
	# Hanging warm brass waystation lantern
	_create_visual_box("WayLantern", Vector3(0.18, 0.28, 0.18), Vector3(-1.42, 2.28, -1.15), lantern_mat, sh)
	var wl := OmniLight3D.new()
	wl.name = "WaystationLanternLight"
	wl.light_color = Color("#ffbf5e")
	wl.light_energy = 1.65
	wl.omni_range = 7.2
	wl.light_volumetric_fog_energy = 0.0
	wl.shadow_enabled = false
	wl.position = Vector3(-1.42, 2.08, -0.85)
	sh.add_child(wl)

	_spawn_weathered_sign("Sign_OutMetro", "HARVEST WAYSTATION", pos + Vector3(0.0, 3.04, -0.58), Vector2(3.15, 0.42), Color("#ffd27d"), Color("#24170e"))


func _spawn_field_bird_flock(flock_name: String, trigger_x: float, perch_spots: Array, fly_dir_x: float, parent: Node) -> void:
	## Startled countryside field-bird flock (silhouetted golden-hour sparrows/crows) that
	## burst upward and flap across the sunset sky when the player runs within 10m!
	var btex := PixelArtFactory.get_outskirts_bird_texture()
	if btex == null:
		return
	var flock_root := Node3D.new()
	flock_root.name = flock_name
	parent.add_child(flock_root)

	var birds: Array[Dictionary] = []
	for i in range(perch_spots.size()):
		var ppos: Vector3 = perch_spots[i] as Vector3
		var sp := Sprite3D.new()
		sp.name = "%s_Bird_%d" % [flock_name, i]
		sp.texture = btex
		sp.region_enabled = true
		sp.region_rect = Rect2(0, 0, 24, 24)
		sp.pixel_size = 0.022 + float(i % 3) * 0.0025
		sp.shaded = false
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.flip_h = (fly_dir_x < 0.0)
		sp.position = ppos
		flock_root.add_child(sp)
		birds.append({
			"sprite": sp,
			"perch_pos": ppos,
			"dir_x": fly_dir_x,
			"speed_x": (4.8 + float(i % 4) * 1.15) * fly_dir_x,
			"speed_y": 2.45 + float((i * 3) % 4) * 0.52,
			"speed_z": -1.35 - float(i % 3) * 0.48,
			"delay": float(i) * 0.065,
			"flap_phase": float(i) * 1.35,
			"sway_amp": 0.45 + float(i % 3) * 0.18,
		})

	_field_bird_flocks.append({
		"name": flock_name,
		"trigger_x": trigger_x,
		"state": "perched",
		"flight_time": 0.0,
		"birds": birds,
	})


func get_field_bird_flocks() -> Array[Dictionary]:
	return _field_bird_flocks


func _update_interactive_wheat_uniforms(delta: float, pl_node: Node3D, in_outskirts_sun: bool) -> void:
	if _interactive_wheat_mats.is_empty():
		return
	if in_outskirts_sun and pl_node != null:
		var p_pos := pl_node.global_position
		var raw_p_vel := Vector2.ZERO
		if pl_node is CharacterBody3D:
			var pv := (pl_node as CharacterBody3D).velocity
			raw_p_vel = Vector2(pv.x, pv.z)
		elif _wheat_last_player_pos.x < 5000.0:
			var dp := (p_pos - _wheat_last_player_pos) / maxf(delta, 0.001)
			raw_p_vel = Vector2(dp.x, dp.z)
		_wheat_player_vel_smooth = _wheat_player_vel_smooth.lerp(raw_p_vel, 1.0 - exp(-12.0 * delta))
		if _wheat_player_vel_smooth.length_squared() < 0.0001 and raw_p_vel == Vector2.ZERO:
			_wheat_player_vel_smooth = Vector2.ZERO
		var p_spd := clampf(_wheat_player_vel_smooth.length(), 0.0, 14.0)
		if p_spd > 7.8:
			_wheat_wake_boost = minf(1.5, _wheat_wake_boost + delta * 6.0)
		else:
			_wheat_wake_boost = maxf(0.0, _wheat_wake_boost - delta * 2.8)
		_wheat_last_player_pos = p_pos

		var c_pos := Vector3(9999.0, 0.0, 9999.0)
		var raw_c_vel := Vector2.ZERO
		if _cached_kairo == null or not is_instance_valid(_cached_kairo) or not _cached_kairo.is_inside_tree():
			_cached_kairo = get_tree().get_first_node_in_group("companion_kairo") as Node3D if get_tree() != null else null
		var kairo := _cached_kairo
		if kairo != null and is_instance_valid(kairo):
			c_pos = kairo.global_position
			if kairo is CharacterBody3D:
				var cv := (kairo as CharacterBody3D).velocity
				raw_c_vel = Vector2(cv.x, cv.z)
			elif _wheat_last_comp_pos.x < 5000.0:
				var dc := (c_pos - _wheat_last_comp_pos) / maxf(delta, 0.001)
				raw_c_vel = Vector2(dc.x, dc.z)
			_wheat_last_comp_pos = c_pos
		_wheat_comp_vel_smooth = _wheat_comp_vel_smooth.lerp(raw_c_vel, 1.0 - exp(-10.0 * delta))
		if _wheat_comp_vel_smooth.length_squared() < 0.0001 and raw_c_vel == Vector2.ZERO:
			_wheat_comp_vel_smooth = Vector2.ZERO
		var c_spd := clampf(_wheat_comp_vel_smooth.length(), 0.0, 14.0)

		var dirty_p_pos := (not _wheat_interact_active) or p_pos.distance_squared_to(_wheat_sent_player_pos) > 0.000025
		var dirty_p_vel := (not _wheat_interact_active) or _wheat_player_vel_smooth.distance_squared_to(_wheat_sent_player_vel) > 0.0001
		var dirty_p_spd := (not _wheat_interact_active) or absf(p_spd - _wheat_sent_player_spd) > 0.005
		var dirty_wake := (not _wheat_interact_active) or absf(_wheat_wake_boost - _wheat_sent_wake_boost) > 0.005
		var dirty_c_pos := (not _wheat_interact_active) or c_pos.distance_squared_to(_wheat_sent_comp_pos) > 0.000025
		var dirty_c_vel := (not _wheat_interact_active) or _wheat_comp_vel_smooth.distance_squared_to(_wheat_sent_comp_vel) > 0.0001
		var dirty_c_spd := (not _wheat_interact_active) or absf(c_spd - _wheat_sent_comp_spd) > 0.005

		if dirty_p_pos or dirty_p_vel or dirty_p_spd or dirty_wake or dirty_c_pos or dirty_c_vel or dirty_c_spd:
			for sm in _interactive_wheat_mats:
				if sm != null:
					if dirty_p_pos:
						sm.set_shader_parameter("player_world_pos", p_pos)
					if dirty_p_vel:
						sm.set_shader_parameter("player_vel_xz", _wheat_player_vel_smooth)
					if dirty_p_spd:
						sm.set_shader_parameter("player_speed", p_spd)
					if dirty_wake:
						sm.set_shader_parameter("player_wake_boost", _wheat_wake_boost)
					if dirty_c_pos:
						sm.set_shader_parameter("companion_world_pos", c_pos)
					if dirty_c_vel:
						sm.set_shader_parameter("companion_vel_xz", _wheat_comp_vel_smooth)
					if dirty_c_spd:
						sm.set_shader_parameter("companion_speed", c_spd)
			if dirty_p_pos:
				_wheat_sent_player_pos = p_pos
			if dirty_p_vel:
				_wheat_sent_player_vel = _wheat_player_vel_smooth
			if dirty_p_spd:
				_wheat_sent_player_spd = p_spd
			if dirty_wake:
				_wheat_sent_wake_boost = _wheat_wake_boost
			if dirty_c_pos:
				_wheat_sent_comp_pos = c_pos
			if dirty_c_vel:
				_wheat_sent_comp_vel = _wheat_comp_vel_smooth
			if dirty_c_spd:
				_wheat_sent_comp_spd = c_spd
		_wheat_interact_active = true
	elif _wheat_interact_active:
		var far := Vector3(9999.0, 0.0, 9999.0)
		for sm in _interactive_wheat_mats:
			if sm != null:
				sm.set_shader_parameter("player_world_pos", far)
				sm.set_shader_parameter("player_vel_xz", Vector2.ZERO)
				sm.set_shader_parameter("player_speed", 0.0)
				sm.set_shader_parameter("player_wake_boost", 0.0)
				sm.set_shader_parameter("companion_world_pos", far)
				sm.set_shader_parameter("companion_vel_xz", Vector2.ZERO)
				sm.set_shader_parameter("companion_speed", 0.0)
		_wheat_last_player_pos = far
		_wheat_last_comp_pos = far
		_wheat_player_vel_smooth = Vector2.ZERO
		_wheat_comp_vel_smooth = Vector2.ZERO
		_wheat_wake_boost = 0.0
		_wheat_sent_player_pos = far
		_wheat_sent_player_vel = Vector2.ZERO
		_wheat_sent_player_spd = 0.0
		_wheat_sent_wake_boost = 0.0
		_wheat_sent_comp_pos = far
		_wheat_sent_comp_vel = Vector2.ZERO
		_wheat_sent_comp_spd = 0.0
		_wheat_interact_active = false


func _update_field_bird_flocks(delta: float, pl_node: Node3D, cam_x: float = NAN) -> void:
	if _field_bird_flocks.is_empty():
		return
	var has_cam := not is_nan(cam_x)
	for flock in _field_bird_flocks:
		var trig_x: float = float(flock.get("trigger_x", -80.0))
		var st: String = str(flock.get("state", "perched"))
		if has_cam and absf(trig_x - cam_x) > ANIM_CULL_DIST_X:
			if st == "perched":
				continue
			var ft_far: float = float(flock.get("flight_time", 0.0)) + delta
			flock["flight_time"] = ft_far
			if ft_far > 7.5 and (pl_node == null or absf(pl_node.global_position.x - trig_x) > 42.0):
				flock["state"] = "perched"
				flock["flight_time"] = 0.0
			continue
		var birds: Array = flock.get("birds", []) as Array

		if st == "perched":
			for b_var in birds:
				var b: Dictionary = b_var as Dictionary
				var sp := b.get("sprite", null) as Sprite3D
				if sp != null and is_instance_valid(sp):
					var ppos: Vector3 = b.get("perch_pos", Vector3.ZERO) as Vector3
					var ph: float = float(b.get("flap_phase", 0.0))
					# Subtle perched breathing/pecking hop
					sp.position = ppos + Vector3(0.0, absf(sin(_fx_time * 2.2 + ph)) * 0.03, 0.0)
					sp.region_rect = Rect2(0, 0, 24, 24)
					sp.visible = true
			if pl_node != null and pl_node.global_position.y > -1.5 and absf(pl_node.global_position.x - trig_x) <= 10.0:
				flock["state"] = "flying"
				flock["flight_time"] = 0.0
		elif st == "flying":
			var ft: float = float(flock.get("flight_time", 0.0)) + delta
			flock["flight_time"] = ft
			for b_var in birds:
				var b: Dictionary = b_var as Dictionary
				var sp := b.get("sprite", null) as Sprite3D
				if sp == null or not is_instance_valid(sp):
					continue
				var delay: float = float(b.get("delay", 0.0))
				if ft < delay:
					continue
				var bt := ft - delay
				var ppos: Vector3 = b.get("perch_pos", Vector3.ZERO) as Vector3
				var vx: float = float(b.get("speed_x", -5.0))
				var vy: float = float(b.get("speed_y", 2.8))
				var vz: float = float(b.get("speed_z", -1.4))
				var ph: float = float(b.get("flap_phase", 0.0))
				var amp: float = float(b.get("sway_amp", 0.5))
				# Graceful climbing arc into the golden sunset sky
				var climb := vy * bt - 0.14 * bt * bt * minf(1.0, bt * 0.25)
				var wobble := sin(bt * 6.5 + ph) * amp * 0.32
				sp.position = ppos + Vector3(vx * bt, maxf(0.2, climb + wobble), vz * bt)
				# Crisp 11 Hz animated pixel wing-flap (frames 1 & 2)
				var flap_idx := 1 if (int(floor(bt * 11.5 + ph)) % 2 == 0) else 2
				sp.region_rect = Rect2(flap_idx * 24, 0, 24, 24)
				sp.visible = (bt < 6.8)
			if ft > 7.5 and pl_node != null and absf(pl_node.global_position.x - trig_x) > 42.0:
				flock["state"] = "perched"
				flock["flight_time"] = 0.0


func _build_biome_1_outskirts() -> void:
	## Phase 11E: Sector 04 Western Outskirts — 140m Replaced-Style Golden Wheat Farmland
	## ("THE LAST HARVEST FRINGE", X = -24 .. -165) + Natural Early-Game Western Signposting (X = -16 .. -22).
	_build_western_perimeter_signposting()

	var rust_rail_mat := StandardMaterial3D.new()
	rust_rail_mat.albedo_color = Color("#544537")
	rust_rail_mat.roughness = 0.78
	rust_rail_mat.metallic = 0.36
	var wood_fence_mat := StandardMaterial3D.new()
	wood_fence_mat.albedo_color = Color("#523a25")
	wood_fence_mat.roughness = 0.92
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color("#3b2c20")
	pole_mat.roughness = 0.90
	var metal_mat := PixelArtFactory.get_metal_material()

	# =========================================================================
	# SUB-ZONE A: SMOG-WALL BORDER & ABANDONED GRAIN HIGHWAY (X = -38 .. -60)
	# (Unified Western Perimeter Gate Arch + Scout Hollis + Stencil Arrow are in _build_western_perimeter_signposting()!)
	# =========================================================================
	# Rusted Syndicate perimeter concrete barricade blocks strictly clear of West Stairs + 3.5m zone (X <= -40.4)
	var conc_mat := PixelArtFactory.get_concrete_material()
	for bx in [-40.6, -43.2, -45.6]:
		var blk := _create_visual_box("SmogBarricade_%d" % int(bx * 10), Vector3(1.65, 0.92, 0.56), Vector3(bx, 0.46, -2.46), conc_mat)
		blk.rotation_degrees.y = float((int(absf(bx) * 7.0) % 14) - 7)

	# Roadside Billboard: "AGRI-ZONE WEST" / "RESTRICTED" (cleanly clear west of gate!)
	_create_visual_box("AgriBillboardPostL", Vector3(0.22, 5.0, 0.22), Vector3(-46.5, 2.5, -4.8), metal_mat)
	_create_visual_box("AgriBillboardPostR", Vector3(0.22, 5.0, 0.22), Vector3(-42.5, 2.5, -4.8), metal_mat)
	_spawn_weathered_sign("AgriBillboardSign", "AGRI-ZONE WEST", Vector3(-44.5, 4.55, -4.65), Vector2(4.6, 0.88), Color("#ffbe5c"), Color("#1c140e"))
	_spawn_weathered_sign("AgriBillboardSub", "S04 RESTRICTED", Vector3(-44.5, 3.75, -4.65), Vector2(3.4, 0.50), Color("#e06848"), Color("#18100c"))

	# Rusted Pre-Collapse Farm Tractor & Stacked Golden Hay Bales (X = -48.5, where rain stops & sun breaks!)
	_spawn_vintage_tractor(Vector3(-48.5, 0.0, -3.55), _world_root)
	_spawn_hay_bale("HayBaleA1", Vector3(-45.4, 0.0, -3.25), true, 16.0, _world_root)
	_spawn_hay_bale("HayBaleA2", Vector3(-46.4, 0.0, -4.20), true, -22.0, _world_root)
	_spawn_hay_bale("HayBaleA3", Vector3(-51.4, 0.0, -3.15), false, 8.0, _world_root)
	_spawn_hay_bale("HayBaleA4", Vector3(-51.3, 0.62, -3.25), false, -6.0, _world_root)

	# Rusty highway guardrail strictly west of the gate arch (X = -60 .. -40.2)
	_create_visual_box("OutskirtsGuardRailTop", Vector3(19.8, 0.22, 0.08), Vector3(-50.1, 0.62, -2.35), rust_rail_mat)
	for rx in range(-60, -39, 3):
		_create_visual_box("OutskirtsGuardPost_%d" % rx, Vector3(0.10, 0.72, 0.10), Vector3(float(rx), 0.36, -2.38), rust_rail_mat)

	# Old Vance's Retro Camper & Campfire (X = -56.5, seamlessly preserved for side_vance_salvage!)
	var trailer := Node3D.new()
	trailer.name = "OutskirtsCamperTrailer"
	trailer.position = Vector3(-56.8, 0.0, -4.05)
	_world_root.add_child(trailer)
	var body_lower := StandardMaterial3D.new()
	body_lower.albedo_color = Color("#8f4d2e")
	body_lower.roughness = 0.68
	body_lower.metallic = 0.25
	var body_upper := StandardMaterial3D.new()
	body_upper.albedo_color = Color("#b8ad99")
	body_upper.roughness = 0.64
	body_upper.metallic = 0.22
	_create_visual_box("CamperBodyLower", Vector3(5.6, 1.15, 2.2), Vector3(0.0, 0.98, 0.0), body_lower, trailer)
	_create_visual_box("CamperBodyUpper", Vector3(5.45, 1.05, 2.15), Vector3(0.0, 2.02, 0.0), body_upper, trailer)
	_create_visual_box("CamperRoofCap", Vector3(5.2, 0.18, 1.95), Vector3(0.0, 2.60, 0.0), metal_mat, trailer)
	_create_visual_box("CamperHitch", Vector3(1.15, 0.12, 0.42), Vector3(-3.15, 0.44, 0.0), metal_mat, trailer)
	for wx in [-1.45, 1.45]:
		_create_cylinder("CamperWheel_%d" % int(wx * 10), 0.36, 0.26, Vector3(wx, 0.36, 0.98), Vector3(90.0, 0.0, 0.0), metal_mat, trailer)
	var cam_win_mat := _make_emissive_mat(Color("#ffbd6e"), Color("#ff9838"), 1.25)
	_create_visual_box("CamperWinA", Vector3(1.10, 0.56, 0.06), Vector3(-1.1, 1.88, 1.10), cam_win_mat, trailer)
	_create_visual_box("CamperWinB", Vector3(0.85, 0.56, 0.06), Vector3(1.4, 1.88, 1.10), cam_win_mat, trailer)
	_spawn_striped_awning("CamperAwning", 3.4, Vector3(-56.6, 2.24, -2.57), Color("#8f4d2e"), Color("#c4b69d"), 1.1)

	var fire_pos := Vector3(-54.8, 0.0, -1.72)
	_spawn_burning_drum(fire_pos)
	var camp_light := OmniLight3D.new()
	camp_light.name = "OutskirtsCampfireLight"
	camp_light.light_color = Color("#ff943b")
	camp_light.light_energy = 2.2
	camp_light.omni_range = 8.2
	camp_light.light_volumetric_fog_energy = 0.16
	camp_light.position = fire_pos + Vector3(0.0, 1.25, 0.3)
	_world_root.add_child(camp_light)
	_fire_lights.append(camp_light)

	_spawn_npc("vance", "Old Vance", "Outskirts Scavenger", Vector3(-53.2, 0.0, -1.25), {"flip_h": false, "archetype": "scavenger_vance"})
	_spawn_prop(InteractableProp.PropKind.SALVAGE_PART, Vector3(-36.2, 0.0, -0.85), {
		"title": "Overpass Salvage Part", "quest_item_id": "vance_part_overpass"
	})
	_spawn_prop(InteractableProp.PropKind.SALVAGE_PART, Vector3(-51.2, 0.0, -1.05), {
		"title": "Camper Salvage Part", "quest_item_id": "vance_part_camper"
	})
	_spawn_prop(InteractableProp.PropKind.SALVAGE_PART, Vector3(-64.5, 0.0, -0.95), {
		"title": "Highway Salvage Part", "quest_item_id": "vance_part_highway"
	})
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(-59.5, 0.0, -1.25), {
		"title": "Dust-Bowl Perimeter Log", "lore_id": "lore_outskirts"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(-41.8, 0.0, -1.10), {
		"title": "Highway Breakdown Trunk", "scrap": 16, "credits": 45, "chips": 1, "stims": 1
	})

	# =========================================================================
	# SUB-ZONE B: ROLLING GOLDEN WHEAT FIELDS, HARVESTER HOLLOW, HOMESTEAD & GOLDEN CREEK (X = -60 .. -126)
	# =========================================================================
	# Weathered leaning wooden telephone poles with sagging wires receding DIAGONALLY into valley depth!
	var pole_specs := [
		{"x": -43.0, "z": -3.55, "lean": 3.5},
		{"x": -56.0, "z": -4.10, "lean": -2.8},
		{"x": -68.0, "z": -5.30, "lean": 4.2},
		{"x": -82.0, "z": -4.40, "lean": -3.6},
		{"x": -100.5, "z": -5.60, "lean": 4.8},
		{"x": -118.5, "z": -6.80, "lean": -4.0},
	]
	for pi in range(pole_specs.size()):
		var ps: Dictionary = pole_specs[pi]
		var px := float(ps["x"])
		var pz := float(ps["z"])
		var pgy := get_outskirts_ground_y(px, pz)
		var lean := float(ps["lean"])
		var pole_h := 7.2
		var pole_n := _create_cylinder("OutskirtsPole_%d" % pi, 0.13, pole_h, Vector3(px, pgy - 0.12 + pole_h * 0.5, pz), Vector3(0.0, 0.0, lean), pole_mat)
		pole_n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var arm_y := pgy - 0.12 + pole_h - 0.42
		var arm_n := _create_visual_box("OutskirtsCrossarm_%d" % pi, Vector3(0.14, 0.14, 1.48), Vector3(px - sin(deg_to_rad(lean)) * 3.1, arm_y, pz), pole_mat)
		arm_n.rotation_degrees.z = lean
		if pi > 0:
			var prev: Dictionary = pole_specs[pi - 1]
			var prev_x := float(prev["x"])
			var prev_z := float(prev["z"])
			var prev_gy := get_outskirts_ground_y(prev_x, prev_z)
			var ppx := prev_x - sin(deg_to_rad(float(prev["lean"]))) * 3.1
			var prev_cy := prev_gy - 0.12 + pole_h - 0.50
			var cur_cy := pgy - 0.12 + pole_h - 0.50
			var cpx := px - sin(deg_to_rad(lean)) * 3.1
			_spawn_catenary_cable(Vector3(ppx, prev_cy, prev_z + 0.42), Vector3(cpx, cur_cy, pz + 0.42), 0.68)
			_spawn_catenary_cable(Vector3(ppx, prev_cy, prev_z - 0.42), Vector3(cpx, cur_cy, pz - 0.42), 0.76)

	# Secondary diagonal spur pole-line receding deep into the golden hills (X=-56..-144, Z=-8..-37)
	var diag_poles := [
		Vector3(-56.0, 0.0, -4.10),
		Vector3(-69.0, 0.0, -10.8),
		Vector3(-85.0, 0.0, -17.8),
		Vector3(-104.0, 0.0, -24.5),
		Vector3(-124.0, 0.0, -31.5),
		Vector3(-144.0, 0.0, -37.5),
	]
	for dpi in range(diag_poles.size()):
		var dp_base: Vector3 = diag_poles[dpi] as Vector3
		var dpy := get_outskirts_ground_y(dp_base.x, dp_base.z)
		var dlean := float(((dpi * 5) % 9) - 4) * 1.6
		var dp_h := 6.9
		if dpi > 0:
			var dp_c := _create_cylinder("DiagValleyPole_%d" % dpi, 0.11, dp_h, Vector3(dp_base.x, dpy - 0.12 + dp_h * 0.5, dp_base.z), Vector3(0.0, 0.0, dlean), pole_mat, _backdrop_root)
			dp_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var dp_arm := _create_visual_box("DiagValleyCross_%d" % dpi, Vector3(0.12, 0.12, 1.25), Vector3(dp_base.x - sin(deg_to_rad(dlean)) * 2.9, dpy - 0.12 + dp_h - 0.40, dp_base.z), pole_mat, _backdrop_root)
			dp_arm.rotation_degrees.z = dlean
			dp_arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if dpi > 0:
			var prev_b: Vector3 = diag_poles[dpi - 1] as Vector3
			var prev_y := get_outskirts_ground_y(prev_b.x, prev_b.z) - 0.12 + dp_h - 0.48
			var cur_y := dpy - 0.12 + dp_h - 0.48
			_spawn_catenary_cable(Vector3(prev_b.x, prev_y, prev_b.z + 0.35), Vector3(dp_base.x, cur_y, dp_base.z + 0.35), 0.78, _backdrop_root)
			_spawn_catenary_cable(Vector3(prev_b.x, prev_y, prev_b.z - 0.35), Vector3(dp_base.x, cur_y, dp_base.z - 0.35), 0.86, _backdrop_root)

	for lx in [-42.2, -66.2]:
		_spawn_industrial_streetlamp(Vector3(lx, 0.08, -2.28), Color("#ffb057"))

	# Weathered rusted chain-link fence segments with climbing weeds (Sub-Zone A/B perimeter & midground pasture!)
	_spawn_weathered_chainlink_fence("OutskirtsChainlinkBorder", -50.6, -40.8, -2.56, _world_root)
	_spawn_weathered_chainlink_fence("OutskirtsChainlinkPasture", -67.8, -60.2, -2.48, _world_root)
	_spawn_weathered_chainlink_fence("OutskirtsChainlinkMidHill", -71.5, -59.0, -8.4, _backdrop_root)

	# Rustic wooden split-rail fencing along the north wheat verge (open at Homestead, Waystation & Golden Creek Bridge!)
	var fence_spans := [[-76.5, -72.2], [-84.0, -77.5], [-102.0, -95.0], [-110.5, -106.5], [-123.5, -118.0]]
	for fi in range(fence_spans.size()):
		var fx0 := float(fence_spans[fi][0])
		var fx1 := float(fence_spans[fi][1])
		var fpos_x := fx0
		var seg_i := 0
		while fpos_x <= fx1:
			var post_h := 0.94 + float((seg_i * 3) % 3) * 0.08
			var fgy := get_outskirts_ground_y(fpos_x, -2.36)
			var post := _create_visual_box("WheatFencePost_%d_%d" % [fi, seg_i], Vector3(0.11, post_h, 0.11), Vector3(fpos_x, fgy - 0.12 + post_h * 0.5, -2.36), wood_fence_mat)
			post.rotation_degrees.z = float(((seg_i * 7) % 7) - 3) * 1.4
			if fpos_x + 2.6 <= fx1 + 0.1:
				var rail_t := _create_visual_box("WheatFenceRailT_%d_%d" % [fi, seg_i], Vector3(2.65, 0.08, 0.06), Vector3(fpos_x + 1.3, fgy + 0.68, -2.34), wood_fence_mat)
				rail_t.rotation_degrees.z = float(((seg_i * 5) % 5) - 2) * 0.7
				if seg_i % 4 != 2:
					_create_visual_box("WheatFenceRailB_%d_%d" % [fi, seg_i], Vector3(2.65, 0.08, 0.06), Vector3(fpos_x + 1.3, fgy + 0.34, -2.34), wood_fence_mat)
			fpos_x += 2.6
			seg_i += 1

	# Weathered wooden roadside mileposts guiding the player westward
	var mileposts := [
		{"x": -62.5, "txt": "<- HARVEST RD"},
		{"x": -119.5, "txt": "<- SKY-GATE 35M"},
	]
	for mpi in range(mileposts.size()):
		var mp: Dictionary = mileposts[mpi]
		var mx := float(mp["x"])
		_create_visual_box("MilePost_%d" % mpi, Vector3(0.12, 1.55, 0.12), Vector3(mx, 0.78, -2.28), wood_fence_mat)
		_spawn_weathered_sign("MileSign_%d" % mpi, str(mp["txt"]), Vector3(mx, 1.52, -2.18), Vector2(2.35, 0.36), Color("#ffd27d"), Color("#21160e"))

	# Weathered Wooden Rural Transit Waystation Shelter & Metro Terminal ("outskirts" at X = -70.0)
	_spawn_wooden_waystation_shelter(Vector3(-70.0, 0.0, 0.0), _world_root)
	_spawn_metro_terminal("outskirts", Vector3(-70.6, 0.08, -1.55))

	_spawn_npc("drifter", "Silas", "Highway Drifter", Vector3(-67.2, 0.0, -1.35), {
		"ambient": true, "archetype": "commuter_umbrella", "patrol_radius": 0.0, "flip_h": true,
		"bubble_text": "Keep heading west — Mara's homestead still harvests real golden wheat.",
		"talk_line": "Past the waystation, the wheat fields open wide. Mara tends the old barn west of here, and beyond her ridge sits the ancient Sky-Gate."
	})

	# Vista 2 Hero Landmark: Rusted Half-Buried Combine Harvester (X = -75.5, Z = -6.8) + Fluttering Red-and-Gold Field Pennants!
	_spawn_rusted_combine_harvester(Vector3(-75.5, get_outskirts_ground_y(-75.5, -6.8) - 0.12, -6.8), _world_root)
	_spawn_field_pennant_line("FieldPennants_Harvester", Vector3(-72.6, get_outskirts_ground_y(-72.6, -2.65) - 0.10, -2.65), Vector3(-78.8, get_outskirts_ground_y(-78.8, -3.25) - 0.10, -3.25), 7, _world_root)
	_spawn_field_pennant_line("FieldPennants_Homestead", Vector3(-83.0, get_outskirts_ground_y(-83.0, -2.85) - 0.10, -2.85), Vector3(-87.2, get_outskirts_ground_y(-87.2, -2.55) - 0.10, -2.55), 5, _world_root)
	_spawn_field_pennant_line("FieldPennants_Creek", Vector3(-108.5, get_outskirts_ground_y(-108.5, -2.65) - 0.10, -2.65), Vector3(-112.4, get_outskirts_ground_y(-112.4, -2.55) - 0.10, -2.55), 5, _world_root)

	# Vista 4 Hero Landmark: Winding Sunlit Golden Creek & Walkable Timber Footbridge (X = -114.5)
	_spawn_golden_creek_and_footbridge(Vector3(-114.5, 0.0, 0.0), _world_root, _backdrop_root)

	# Rustic Fluttering Scarecrow & Weathered Wooden Farm Cart + Stacked Hay Bales in the Heart of the Wheat!
	_spawn_farmland_scarecrow(Vector3(-78.8, get_outskirts_ground_y(-78.8, -3.75) - 0.10, -3.75), _world_root)
	_spawn_wooden_farm_cart(Vector3(-83.4, get_outskirts_ground_y(-83.4, -3.35) - 0.04, -3.35), _world_root)
	_spawn_hay_bale("HayBaleMid1", Vector3(-72.8, get_outskirts_ground_y(-72.8, -3.95) - 0.06, -3.95), true, -18.0, _world_root)
	_spawn_hay_bale("HayBaleMid2", Vector3(-73.9, get_outskirts_ground_y(-73.9, -4.75) - 0.06, -4.75), true, 12.0, _world_root)
	_spawn_hay_bale("HayBaleMid3", Vector3(-109.5, get_outskirts_ground_y(-109.5, -3.55) - 0.06, -3.55), true, 22.0, _world_root)
	_spawn_hay_bale("HayBaleMid4", Vector3(-110.6, get_outskirts_ground_y(-110.6, -4.35) - 0.06, -4.35), false, -8.0, _world_root)

	# 3 Startled Field-Bird Flocks perched along fences & wheat crests (take flight across sunset sky when player runs within 10m!)
	_spawn_field_bird_flock("FieldBirds_East", -61.5, [
		Vector3(-60.4, 0.96, -2.35), Vector3(-61.2, 1.02, -2.75), Vector3(-61.9, 0.94, -2.35),
		Vector3(-62.6, 1.06, -3.15), Vector3(-63.1, 0.96, -2.55),
	], -1.0, _world_root)
	_spawn_field_bird_flock("FieldBirds_Heartland", -81.5, [
		Vector3(-79.0, 2.02, -3.72), Vector3(-80.2, 0.98, -2.36), Vector3(-81.0, 1.05, -2.85),
		Vector3(-81.9, 0.96, -2.36), Vector3(-82.6, 1.15, -3.25), Vector3(-83.3, 1.38, -3.35),
	], -1.0, _world_root)
	_spawn_field_bird_flock("FieldBirds_WestRidge", -114.5, [
		Vector3(-113.2, 0.96, -2.36), Vector3(-114.1, 1.04, -2.95), Vector3(-114.9, 0.96, -2.36),
		Vector3(-115.6, 1.08, -3.20), Vector3(-116.4, 0.98, -2.55),
	], -1.0, _world_root)

	# Hero Rotating Tall Wooden Wind-Pump Windmill (framed clearly in sunset sky beside Barn!)
	_spawn_wooden_windmill("HomesteadWindmillHero", Vector3(-80.2, get_outskirts_ground_y(-80.2, -7.2) - 0.14, -7.2), 6.4, 28.0, _world_root)

	# Outskirts Homestead Barn & Porch, Grain Silo, Laundry Line & Hay Bales (X = -86..-102)
	_spawn_homestead_barn_and_silo(_world_root)
	_spawn_hay_bale("HayBaleB1", Vector3(-83.6, 0.0, -5.25), true, -12.0, _world_root)
	_spawn_hay_bale("HayBaleB2", Vector3(-94.8, 0.0, -4.60), true, 24.0, _world_root)
	_spawn_hay_bale("HayBaleB3", Vector3(-95.6, 0.0, -3.55), false, 6.0, _world_root)

	# Parked Exile Caravan (X = -105.0, Z = -4.3)
	_spawn_exile_caravan(Vector3(-105.0, 0.0, -4.3), _world_root)

	# Homesteader Mara (X = -88.0), Last Harvest Radio Log Terminal (X = -96.0) & Old-World Supply Stash (X = -108.0)
	_spawn_npc("homesteader_mara", "Homesteader Mara", "Last Harvest Keeper", Vector3(-88.0, 0.0, -2.25), {
		"flip_h": false,
		"archetype": "homesteader_mara",
		"rim_color": Color("#ffd98a"),
		"bubble_text": "Golden hour lasts twice as long past the scrubber wall."
	})
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(-96.0, 0.0, -1.35), {
		"title": "Last Harvest Radio Log", "lore_id": "lore_outskirts_last_harvest"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(-108.0, 0.0, -1.25), {
		"title": "Old-World Supply Stash", "scrap": 40, "credits": 150, "chips": 2, "cells": 1
	})

	# Well-paced Outskirts raiders along the long highway/farmland approach (cleanly west of Scout Hollis & Gate!)
	_spawn_enforcer(Vector3(-44.8, 0.0, -0.3), "skater_dasher")
	_spawn_enforcer(Vector3(-63.0, 0.0, -0.3), "pistol_gunner")
	_spawn_enforcer(Vector3(-115.5, 0.0, -0.3), "bat_brawler")

	# =========================================================================
	# SUB-ZONE C: SUNLIT CYPRESS RIDGE & ICONIC ANCIENT CLOUD-GATE THRESHOLD (X = -122 .. -165)
	# =========================================================================
	var ruin_stone := ShaderMaterial.new()
	ruin_stone.shader = preload("res://shaders/sanctuary_stone.gdshader")
	ruin_stone.set_shader_parameter("limestone_color", Color("#6e6c64"))
	ruin_stone.set_shader_parameter("weathered_color", Color("#3b3c3a"))
	ruin_stone.set_shader_parameter("moss_color", Color("#315e32"))
	ruin_stone.set_shader_parameter("moss_amount", 0.56)
	ruin_stone.set_shader_parameter("rune_intensity", 0.35)
	var lantern_core_mat := _make_emissive_mat(Color("#fff0b5"), Color("#ffc85e"), 1.85)

	# Tasteful weathered low mossy boundary walls along the approach (X = -126 .. -140, zero clutter near Torii!)
	var ruin_blocks := [
		{"x": -126.0, "z": -3.15, "sz": Vector3(2.8, 0.88, 0.52), "ry": 4.0},
		{"x": -138.2, "z": -3.20, "sz": Vector3(3.1, 0.96, 0.54), "ry": -5.0},
	]
	for rbi in range(ruin_blocks.size()):
		var rb: Dictionary = ruin_blocks[rbi]
		var rbx := float(rb["x"])
		var rbz := float(rb["z"])
		var rbsz: Vector3 = rb["sz"] as Vector3
		var rbgy := get_outskirts_ground_y(rbx, rbz)
		var rm := _create_visual_box("CypressRuin_%d" % rbi, rbsz, Vector3(rbx, rbgy - 0.12 + rbsz.y * 0.5, rbz), ruin_stone)
		rm.rotation_degrees.y = float(rb["ry"])

	# Two weathered wayfinder stone lanterns along Cypress Ridge approach (Torii has its own iconic Toro pair!)
	var approach_lantern_xs := [-128.5, -141.5]
	for li in range(approach_lantern_xs.size()):
		var lx := float(approach_lantern_xs[li])
		var lgy := get_outskirts_ground_y(lx, -2.55)
		_create_visual_box("RidgeLanternBase_%d" % li, Vector3(0.42, 0.85, 0.42), Vector3(lx, lgy - 0.10 + 0.425, -2.55), ruin_stone)
		_create_visual_box("RidgeLanternCore_%d" % li, Vector3(0.26, 0.34, 0.26), Vector3(lx, lgy - 0.10 + 1.02, -2.55), lantern_core_mat)
		_create_visual_box("RidgeLanternCap_%d" % li, Vector3(0.58, 0.16, 0.58), Vector3(lx, lgy - 0.10 + 1.26, -2.55), ruin_stone)
		var l_pt := OmniLight3D.new()
		l_pt.light_color = Color("#ffcb70")
		l_pt.light_energy = 1.20
		l_pt.omni_range = 6.0
		l_pt.light_volumetric_fog_energy = 0.0
		l_pt.shadow_enabled = false
		l_pt.position = Vector3(lx, lgy + 1.15, -1.95)
		_world_root.add_child(l_pt)

	# Sculpted 3D Gnarled Wild Sakura Trees organically framing Cypress Ridge & overhanging the Cloud-Gate Torii!
	var sakura_mats := _make_outskirts_sakura_materials(Color("#fff2e6"))
	var sakura_specs := [
		{"x": -129.0, "z": -4.4, "h": 4.2},
		{"x": -137.5, "z": -4.9, "h": 4.6},
		{"x": -148.8, "z": -4.2, "h": 5.2},
		{"x": -159.4, "z": -3.9, "h": 5.5},
		{"x": -162.8, "z": -6.2, "h": 5.8},
	]
	for ski in range(sakura_specs.size()):
		var ss: Dictionary = sakura_specs[ski]
		var sx := float(ss["x"])
		var sz := float(ss["z"])
		var sgy := get_outskirts_ground_y(sx, sz)
		_spawn_sculpted_sakura_tree("OutskirtsSakuraTree_%d" % ski, Vector3(sx, sgy - 0.14, sz), float(ss["h"]), sakura_mats, ski, _backdrop_root)

	# Iconic Weathered Ancient Mossy Stone Torii / Monolith Sky-Gate at X = -154.0!
	_spawn_sanctuary_trailhead_archway()

	# Continuous Rocky Golden-Lit Western Cliff Wall seamlessly closing the far-western horizon behind the Cloud-Gate!
	var cliff_basalt_mat := StandardMaterial3D.new()
	cliff_basalt_mat.albedo_color = Color("#4d382c")
	cliff_basalt_mat.roughness = 0.94
	var cliff_near_mat := StandardMaterial3D.new()
	cliff_near_mat.albedo_color = Color("#6e462a")
	cliff_near_mat.roughness = 0.93
	var cliff_far_mat := StandardMaterial3D.new()
	cliff_far_mat.albedo_color = Color("#945b32")
	cliff_far_mat.roughness = 0.96
	var west_cliffs := [
		{"x": -164.2, "z": 5.0, "r_top": 2.4, "r_bot": 5.8, "h": 6.8, "mat": cliff_basalt_mat},
		{"x": -165.8, "z": -1.5, "r_top": 3.2, "r_bot": 7.2, "h": 9.8, "mat": cliff_basalt_mat},
		{"x": -168.5, "z": -8.5, "r_top": 4.2, "r_bot": 9.2, "h": 13.5, "mat": cliff_near_mat},
		{"x": -172.0, "z": -16.5, "r_top": 5.6, "r_bot": 12.8, "h": 17.5, "mat": cliff_near_mat},
		{"x": -177.5, "z": -26.5, "r_top": 6.8, "r_bot": 15.5, "h": 21.0, "mat": cliff_near_mat},
		{"x": -186.0, "z": -38.0, "r_top": 8.2, "r_bot": 19.5, "h": 25.0, "mat": cliff_far_mat},
		{"x": -194.0, "z": -52.0, "r_top": 10.0, "r_bot": 24.0, "h": 29.0, "mat": cliff_far_mat},
		{"x": -176.0, "z": 2.5, "r_top": 4.5, "r_bot": 10.2, "h": 12.5, "mat": cliff_near_mat},
	]
	for wci in range(west_cliffs.size()):
		var wc: Dictionary = west_cliffs[wci]
		var wcx := float(wc["x"])
		var wcz := float(wc["z"])
		var wch := float(wc["h"])
		var wcgy := get_outskirts_ground_y(wcx, wcz)
		var cm := CylinderMesh.new()
		cm.top_radius = float(wc["r_top"])
		cm.bottom_radius = float(wc["r_bot"])
		cm.height = wch
		cm.radial_segments = 7
		var cinst := MeshInstance3D.new()
		cinst.name = "WestClosureCliff_%d" % wci
		cinst.mesh = cm
		cinst.material_override = wc["mat"] as Material
		cinst.position = Vector3(wcx, wcgy - 1.2 + wch * 0.5, wcz)
		cinst.rotation_degrees = Vector3(0.0, float(wci * 23), 0.0)
		cinst.scale = Vector3(1.30, 1.0, 0.88)
		cinst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_root.add_child(cinst)

	# =========================================================================
	# LAYERS 2-3: SCULPTED FBM ROLLING GOLDEN HILLS, LUSH OVERGROWN MEADOW & VISTA DEPTH
	# =========================================================================
	var wheat_root := Node3D.new()
	wheat_root.name = "OutskirtsGoldenWheatFields"
	_backdrop_root.add_child(wheat_root)

	# True sculpted multi-octave undulating rolling hills terrain with UPWARD normals & drifting cloud shadows!
	_build_outskirts_rolling_hills(wheat_root)
	# Slanted golden volumetric sunset sunbeams angling across the 5 countryside vistas!
	_spawn_outskirts_sunbeams(_backdrop_root)

	# Deterministic seeded MultiMesh LUSH OVERGROWN GOLDEN WHEAT SEA, WILDFLOWERS & DRY SHRUBS
	# EVERY instance strictly grounded via _make_grounded_card_transform(..., embed=0.12..0.16)!
	var rng := RandomNumberGenerator.new()
	rng.seed = 1152026

	var shoulder_quad := Vector2(1.06, 1.40)
	var wildflower_quad := Vector2(1.08, 0.84)
	var shrub_quad := Vector2(1.68, 1.12)
	var mid_row_quad := Vector2(3.40, 1.86)
	var far_row_quad := Vector2(4.90, 2.28)

	var shoulder_buckets: Array = [[], [], [], []]
	var wildflower_buckets: Array = [[], [], []]
	var shrub_buckets: Array = [[], [], []]
	var near_x := -160.0
	while near_x <= -34.5:
		# Leave tidy clearings only right in front of Homestead porch (-91.5..-86.5), Waystation (-72.0..-68.5), Vance (-58.0..-53.5), Creek Bridge (-117.2..-111.8), Cloud-Gate steps (-156.5..-151.5)
		var in_clearing := (near_x > -91.5 and near_x < -86.5) or (near_x > -72.0 and near_x < -68.5) or (near_x > -58.0 and near_x < -53.5) or (near_x > -117.2 and near_x < -111.8) or (near_x > -156.5 and near_x < -151.5)
		var on_bridge := (near_x > -117.2 and near_x < -111.8)
		var is_ridge := (near_x < -126.0)
		var is_border := (near_x > -42.5)
		if not in_clearing:
			# 1. Deep overgrown slender golden wheat shoulder right behind the road (Z = -2.05 .. -6.20)
			var stalk_n := 3 if (is_ridge or is_border) else 4
			for sub in range(stalk_n):
				var wx := near_x + rng.randf_range(-0.42, 0.42)
				var wz := rng.randf_range(-2.05, -6.20)
				var sc_w := rng.randf_range(0.95, 1.42)
				var sc_h := rng.randf_range(0.94, 1.46) if not is_ridge else rng.randf_range(0.76, 1.18)
				var ry_deg := rng.randf_range(-28.0, 28.0) if (sub == 0) else rng.randf_range(-58.0, 58.0)
				var xf := _make_grounded_card_transform(wx, wz, shoulder_quad, sc_w, sc_h, ry_deg, rng.randf_range(-5.5, 5.5), rng.randf() < 0.5, 0.12)
				(shoulder_buckets[rng.randi_range(0, 3)] as Array).append(xf)

		# 2. ENCROACHING PLAYABLE PATH-EDGE & BOOT-LEVEL TALL WHEAT CLUSTERS (Z = -2.02 .. -0.60)
		if not on_bridge and near_x <= -38.0:
			var edge_n := 1 if (in_clearing or is_border) else 2
			for _ei in range(edge_n):
				var ewx := near_x + rng.randf_range(-0.40, 0.40)
				var ewz := rng.randf_range(-2.02, -0.64)
				var center_t := clampf((ewz + 2.02) / 1.38, 0.0, 1.0)
				var sc_h := lerpf(1.06, 0.58, center_t) * rng.randf_range(0.86, 1.16)
				var sc_w := rng.randf_range(0.82, 1.18)
				var xf_e := _make_grounded_card_transform(ewx, ewz, shoulder_quad, sc_w, sc_h, rng.randf_range(-42.0, 42.0), rng.randf_range(-6.0, 6.0), rng.randf() < 0.5, 0.12)
				(shoulder_buckets[rng.randi_range(0, 3)] as Array).append(xf_e)

			# 3. Organic center-track median wild-oat & golden wheat tufts between dirt wheel ruts (Z = -0.52 .. +0.40)
			if not in_clearing and rng.randf() < (0.42 if not is_ridge else 0.30):
				var mwx := near_x + rng.randf_range(-0.34, 0.34)
				var mwz := rng.randf_range(-0.52, 0.40)
				var mh := rng.randf_range(0.38, 0.58)
				var mw := rng.randf_range(0.68, 1.00)
				var xf_m := _make_grounded_card_transform(mwx, mwz, shoulder_quad, mw, mh, rng.randf_range(-48.0, 48.0), rng.randf_range(-6.0, 6.0), rng.randf() < 0.5, 0.12)
				(shoulder_buckets[rng.randi_range(0, 3)] as Array).append(xf_m)

		# 4. Continuous overgrown roadside weeds, golden clover & meadow wildflowers carpeting ALL verges (ZERO bald floor!)
		if not on_bridge:
			var wf_n := 2 if (is_ridge or not in_clearing) else 1
			for _w in range(wf_n):
				var fx := near_x + rng.randf_range(-0.48, 0.48)
				var fz := rng.randf_range(-1.85, -4.90) if not in_clearing else rng.randf_range(-1.95, -2.55)
				var fw := rng.randf_range(0.88, 1.38)
				var fh := rng.randf_range(0.72, 1.16)
				var fxf := _make_grounded_card_transform(fx, fz, wildflower_quad, fw, fh, rng.randf_range(-34.0, 34.0), rng.randf_range(-4.0, 4.0), rng.randf() < 0.5, 0.12)
				(wildflower_buckets[rng.randi_range(0, 2)] as Array).append(fxf)

		# 5. Dry wild shrubs & hedgerow brambles tucked organically along fence lines, camper/barn shoulders & hills!
		if not in_clearing and not on_bridge and rng.randf() < 0.34:
			var shx := near_x + rng.randf_range(-0.55, 0.55)
			var shz := rng.randf_range(-2.65, -8.80)
			var in_barn_pad := (shz > -10.5 and shx > -100.5 and shx < -83.5)
			var in_creek_ch := (absf(shx - _get_golden_creek_center_x(shz)) < 2.2)
			if not in_barn_pad and not in_creek_ch:
				var shw := rng.randf_range(0.85, 1.38)
				var shh := rng.randf_range(0.78, 1.26)
				var sxf := _make_grounded_card_transform(shx, shz, shrub_quad, shw, shh, rng.randf_range(-28.0, 28.0), 0.0, rng.randf() < 0.5, 0.14)
				(shrub_buckets[rng.randi_range(0, 2)] as Array).append(sxf)

		near_x += 0.50

	for vi in range(4):
		var arr_typed: Array[Transform3D] = []
		for t in shoulder_buckets[vi]:
			arr_typed.append(t as Transform3D)
		_spawn_wheat_multimesh_batch(
			"OutskirtsShoulderWheat_%d" % vi,
			shoulder_quad,
			PixelArtFactory.get_outskirts_wheat_material(vi, "mid"),
			arr_typed,
			wheat_root
		)

	for wfi in range(3):
		var arr_wf: Array[Transform3D] = []
		for t in wildflower_buckets[wfi]:
			arr_wf.append(t as Transform3D)
		_spawn_wheat_multimesh_batch(
			"OutskirtsWildflowers_%d" % wfi,
			wildflower_quad,
			PixelArtFactory.get_outskirts_wildflower_material(wfi, false),
			arr_wf,
			wheat_root
		)

	# Midground Organic Undulating Golden Wheat Swaths + Hedgerow Shrubs anchored strictly to sculpted FBM Hills (Z = -4.6 .. -29.0)
	var mid_row_buckets: Array = [[], [], []]
	for patch_i in range(14):
		var z_base := -4.6 - float(patch_i) * 1.75
		var row_x := -166.0 + float(patch_i % 3) * 0.72
		while row_x <= -35.0:
			var wx := row_x + rng.randf_range(-0.95, 0.95)
			var contour_z := sin(wx * 0.095 + float(patch_i) * 0.55) * 1.15
			var wz := z_base + contour_z + rng.randf_range(-0.65, 0.65)
			var behind_barn := (wz > -10.0 and wx > -100.8 and wx < -83.8)
			var in_creek_bed := (absf(wx - _get_golden_creek_center_x(wz)) < 2.25)
			var field_break := sin(wx * 0.14 - wz * 0.12)
			if not behind_barn and not in_creek_bed and field_break > -0.88 and (wx > -142.0 or rng.randf() < 0.76):
				var sc_w := rng.randf_range(0.95, 1.48)
				var sc_h := rng.randf_range(0.90, 1.46)
				var xf := _make_grounded_card_transform(wx, wz, mid_row_quad, sc_w, sc_h, rng.randf_range(-24.0, 24.0), rng.randf_range(-3.5, 3.5), rng.randf() < 0.5, 0.14)
				(mid_row_buckets[rng.randi_range(0, 2)] as Array).append(xf)
				# Occasional hillside hedgerow shrub nestled into the wheat contours
				if patch_i % 3 == 1 and rng.randf() < 0.18:
					var sh_xf := _make_grounded_card_transform(wx + rng.randf_range(-0.8, 0.8), wz - 0.4, shrub_quad, rng.randf_range(1.15, 1.75), rng.randf_range(0.95, 1.45), rng.randf_range(-22.0, 22.0), 0.0, rng.randf() < 0.5, 0.14)
					(shrub_buckets[rng.randi_range(0, 2)] as Array).append(sh_xf)
			row_x += rng.randf_range(1.45, 2.05)

	for shi in range(3):
		var arr_sh: Array[Transform3D] = []
		for t in shrub_buckets[shi]:
			arr_sh.append(t as Transform3D)
		_spawn_wheat_multimesh_batch(
			"OutskirtsMeadowShrubs_%d" % shi,
			shrub_quad,
			PixelArtFactory.get_outskirts_shrub_material(shi),
			arr_sh,
			wheat_root
		)

	for ri in range(3):
		var arr_mid: Array[Transform3D] = []
		for t in mid_row_buckets[ri]:
			arr_mid.append(t as Transform3D)
		_spawn_wheat_multimesh_batch(
			"OutskirtsMidWheatRow_%d" % ri,
			mid_row_quad,
			PixelArtFactory.get_outskirts_wheat_material(ri, "row"),
			arr_mid,
			wheat_root
		)

	# Far Rolling Hillside Wheat Patches anchored cleanly to FBM hill crests (Z = -27.0 .. -56.0)
	var far_row_buckets: Array = [[], [], []]
	for frow in range(8):
		var z_f := -27.5 - float(frow) * 3.6
		var fx := -178.0 + float(frow % 2) * 2.1
		while fx <= -36.5:
			var wx := fx + rng.randf_range(-1.5, 1.5)
			var wz := z_f + sin(wx * 0.06 + float(frow)) * 1.8 + rng.randf_range(-1.0, 1.0)
			if sin(wx * 0.09 + wz * 0.07) > -0.78:
				var sc_w := rng.randf_range(1.12, 1.65)
				var sc_h := rng.randf_range(1.02, 1.54)
				var xf := _make_grounded_card_transform(wx, wz, far_row_quad, sc_w, sc_h, rng.randf_range(-18.0, 18.0), 0.0, rng.randf() < 0.5, 0.16)
				(far_row_buckets[rng.randi_range(0, 2)] as Array).append(xf)
			fx += rng.randf_range(2.9, 4.2)

	for fri in range(3):
		var arr_far: Array[Transform3D] = []
		for t in far_row_buckets[fri]:
			arr_far.append(t as Transform3D)
		_spawn_wheat_multimesh_batch(
			"OutskirtsFarWheatRow_%d" % fri,
			far_row_quad,
			PixelArtFactory.get_outskirts_wheat_material(fri, "far_row"),
			arr_far,
			wheat_root
		)

	# Distant Rural Landmarks perched strictly on the sculpted FBM Rolling Hills (Z = -20 .. -28)
	_spawn_distant_barn("DistantBarnEast", Vector3(-64.0, get_outskirts_ground_y(-64.0, -23.5) - 0.14, -23.5), 0.94, _backdrop_root)
	_spawn_distant_barn("DistantBarnWest", Vector3(-128.0, get_outskirts_ground_y(-128.0, -28.0) - 0.14, -28.0), 0.90, _backdrop_root)
	_spawn_wooden_windmill("DistantWindmillEast", Vector3(-58.5, get_outskirts_ground_y(-58.5, -20.5) - 0.14, -20.5), 11.4, 19.0, _backdrop_root)
	_spawn_wooden_windmill("DistantWindmillWest", Vector3(-108.5, get_outskirts_ground_y(-108.5, -25.0) - 0.14, -25.0), 12.2, -22.0, _backdrop_root)

	# Denser Grounded Sculpted 3D Cypress Windbreaks & Hedgerow Tree-Lines framing all 5 countryside vistas!
	var cypress_near_mats := _make_outskirts_cypress_materials(Color("#253620"))
	var cypress_mid_mats := _make_outskirts_cypress_materials(Color("#34402a"))
	var pine_near_mats := _make_outskirts_pine_materials(Color("#242228"))
	var pine_far_mats := _make_outskirts_pine_materials(Color("#47363d"))

	var cypress_spots := [
		[-42.5, -11.8, 7.6], [-45.4, -13.2, 9.0], [-48.6, -14.8, 8.4],
		[-54.8, -13.5, 8.6], [-59.5, -14.2, 9.2], [-62.8, -15.4, 10.0],
		[-72.0, -14.8, 8.8], [-78.5, -13.2, 9.4], [-81.4, -15.0, 10.6],
		[-96.2, -16.2, 9.6], [-102.5, -13.5, 8.8], [-105.4, -15.2, 10.2],
		[-111.0, -13.8, 8.4], [-120.5, -10.2, 9.4], [-123.5, -12.8, 10.8],
		[-127.5, -14.0, 10.4], [-133.5, -9.8, 8.8], [-139.0, -13.5, 10.4],
		[-143.5, -11.2, 9.6], [-148.5, -10.5, 10.2], [-152.2, -12.4, 11.0],
		[-157.8, -10.8, 11.4], [-161.5, -13.0, 11.8], [-165.0, -15.2, 12.2],
	]
	for cyi in range(cypress_spots.size()):
		var cs: Array = cypress_spots[cyi]
		var cx_c := float(cs[0])
		var cz_c := float(cs[1])
		var ch := float(cs[2])
		var chy := get_outskirts_ground_y(cx_c, cz_c) - 0.14
		var mats_use := cypress_near_mats if cz_c > -13.5 else cypress_mid_mats
		_spawn_sculpted_cypress_tree("OutskirtsCypress_%d" % cyi, Vector3(cx_c, chy, cz_c), ch, mats_use, cyi, _backdrop_root)

	# Grounded Pine Silhouettes along far & mid valley ridges (STRICTLY snapped to get_outskirts_ground_y - 0.14!)
	var px_tree := -182.0
	var p_idx := 0
	while px_tree < -36.0:
		var far_z := -38.0 - float((p_idx * 5) % 4) * 3.8
		var far_h := 9.8 + float((p_idx * 3) % 4) * 1.75
		var far_gy := get_outskirts_ground_y(px_tree, far_z) - 0.14
		_spawn_pine_tree_3d("OutPineFar_%d" % p_idx, Vector3(px_tree, far_gy, far_z), far_h, pine_far_mats, p_idx + 1, 0.0, (p_idx % 2 == 0), _backdrop_root)
		if px_tree < -122.0 or px_tree > -58.0 or (p_idx % 2 == 0):
			var bx := px_tree + 2.2
			var near_z := -19.5 - float(p_idx % 3) * 3.2
			var near_h := 6.6 + float((p_idx * 5) % 3) * 1.25
			var near_gy := get_outskirts_ground_y(bx, near_z) - 0.14
			_spawn_pine_tree_3d("OutPineBorder_%d" % p_idx, Vector3(bx, near_gy, near_z), near_h, pine_near_mats, p_idx, 0.0, (p_idx % 3 == 0), _backdrop_root)
		px_tree += 7.4 + float(p_idx % 3) * 2.1
		p_idx += 1

	# =========================================================================
	# LAYERS 4-5: DISTANT GOLDEN VALLEY HORIZON HILLS & LOW GOLDEN CLOUDS (Z = -52 .. -120)
	# =========================================================================
	# Distant misty valley horizon ridges with twilight indigo-umber depth gradation (Z = -52 .. -120)
	var ridge_near_mat := StandardMaterial3D.new()
	ridge_near_mat.albedo_color = Color("#3a2b32")
	ridge_near_mat.roughness = 0.96
	var ridge_far_mat := StandardMaterial3D.new()
	ridge_far_mat.albedo_color = Color("#4d3846")
	ridge_far_mat.roughness = 0.98
	var ridge_haze_mat := StandardMaterial3D.new()
	ridge_haze_mat.albedo_color = Color("#6c4b52")
	ridge_haze_mat.roughness = 0.99

	for mi in range(14):
		var rx_m := -208.0 + float(mi) * 14.2
		var mw := 24.0 + float((mi * 7) % 5) * 4.2
		var mh := 12.5 + float((mi * 11) % 4) * 4.2
		var rz := -56.0 - float((mi % 3) * 18)
		var peak := CylinderMesh.new()
		peak.top_radius = 2.8 + float(mi % 3) * 1.8
		peak.bottom_radius = mw * 0.72
		peak.height = mh
		peak.radial_segments = 8
		var m_inst := MeshInstance3D.new()
		m_inst.name = "OutskirtsValleyRidge_%d" % mi
		m_inst.mesh = peak
		m_inst.material_override = ridge_near_mat if rz > -65.0 else (ridge_far_mat if rz > -85.0 else ridge_haze_mat)
		m_inst.scale = Vector3(1.65, 0.92, 0.55)
		m_inst.position = Vector3(rx_m, mh * 0.34 - 1.8, rz)
		m_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_root.add_child(m_inst)

	# Low sunlit honey-amber valley cloud ribbons drifting softly along the horizon (QuadMesh bands — ZERO SphereMesh!)
	var cloud_mat := StandardMaterial3D.new()
	cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_mat.albedo_color = Color(0.96, 0.68, 0.36, 0.22)
	cloud_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for ci in range(8):
		var cl_mesh := QuadMesh.new()
		cl_mesh.size = Vector2(36.0 + float(ci % 3) * 12.0, 2.8 + float(ci % 2) * 1.1)
		var cl := MeshInstance3D.new()
		cl.name = "OutskirtsHorizonCloud_%d" % ci
		cl.mesh = cl_mesh
		cl.material_override = cloud_mat
		cl.position = Vector3(-192.0 + float(ci) * 21.0, 12.5 + float((ci * 3) % 4) * 2.4, -84.0 - float(ci % 3) * 12.0)
		cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_root.add_child(cl)

	# Drifting sunlit dandelion/pollen seeds & subtle warm dusk fireflies rising from the golden wheat
	if DisplayServer.get_name() != "headless":
		for pbi in range(3):
			var px_center := -54.0 - float(pbi) * 44.0
			var pollen := GPUParticles3D.new()
			pollen.name = "OutskirtsGoldenPollen_%d" % pbi
			pollen.amount = 85
			pollen.lifetime = 4.8
			pollen.preprocess = 2.5
			pollen.visibility_aabb = AABB(Vector3(-25, -1, -8), Vector3(50, 8, 16))
			var pproc := ParticleProcessMaterial.new()
			pproc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pproc.emission_box_extents = Vector3(23.0, 2.2, 4.4)
			pproc.direction = Vector3(0.82, 0.22, 0.05)
			pproc.spread = 32.0
			pproc.gravity = Vector3(0.06, 0.04, 0.0)
			pproc.initial_velocity_min = 0.30
			pproc.initial_velocity_max = 0.92
			pproc.scale_min = 0.65
			pproc.scale_max = 1.35
			pollen.process_material = pproc
			var pmesh := QuadMesh.new()
			pmesh.size = Vector2(0.06, 0.06)
			var pmat := StandardMaterial3D.new()
			pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			pmat.albedo_color = Color(1.0, 0.88, 0.48, 0.78)
			pmesh.material = pmat
			pollen.draw_pass_1 = pmesh
			pollen.position = Vector3(px_center, 1.55, 0.4)
			_backdrop_root.add_child(pollen)
			_outskirts_pollen_emitters.append(pollen)


func _build_district_2_neon_alley() -> void:
	# Bay A: Fixer Kael Shopfront (X = 9.5..17.9) — solid 6.2m 3D block, warm lit windows & striped awning
	_build_facade_with_bays("ShopBayA", 9.5, 17.9, 6.8, -2.45, PixelArtFactory.get_brick_material(), PixelArtFactory.get_concrete_material(), [
		{"kind": "door", "x": 11.8, "w": 1.45, "h": 2.35, "tint": Color("#ffbe6b")},
		{"kind": "window", "x": 15.0, "w": 2.85, "y0": 0.84, "y1": 2.40, "tint": Color("#ffbe6b"), "props": "shop"},
	], [
		{"x": 11.8, "w": 1.60, "y0": 4.10, "y1": 5.25, "lit": true, "tint": Color("#ffbe6b")},
		{"x": 15.4, "w": 1.60, "y0": 4.10, "y1": 5.25, "lit": true, "tint": Color("#5cd6e6")},
	], {"depth": 6.2, "roof_style": "tank"})
	_spawn_striped_awning("FixerAwning", 5.6, Vector3(13.6, 2.50, -1.96), Color("#8a2d2d"), Color("#e3cfa8"), 0.96)
	_spawn_weathered_sign("Sign_Sector04", "SECTOR 04", Vector3(13.4, 5.95, -2.38), Vector2(2.4, 0.62), Color("#ffaa4c"), Color("#0c151f"))
	_spawn_projecting_blade_sign("Sign_AlleyKanji", ["CYBER_A", "CYBER_B"], "PAWN", Vector3(17.55, 5.15, -2.32), Color("#e65c4f"), Color("#120b0d"))
	_spawn_pack_sprite("ShopOpenSign", "ENVIRONMENT/props/banner-open.png", Vector3(16.2, 2.05, -2.26), 0.028, false)

	_spawn_vending_machine(Vector3(10.5, 0.0, -2.22), Color("#308f8a"))
	_spawn_street_bench(Vector3(15.2, 0.0, -2.12))
	_spawn_clutter_prop("Clutter_FuseBox", Vector3(9.8, 0.0, -2.32))
	_spawn_clutter_prop("Clutter_ACUnit", Vector3(16.8, 2.78, -2.30))
	_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(16.8, 0.0, -2.12))
	_spawn_clutter_prop("Clutter_CoiledCable", Vector3(13.8, 0.0, -2.05))
	_spawn_potted_plants_and_crates("AlleyPlantsA", Vector3(13.0, 0.0, -2.12))

	# Mid-Height Shop Balcony (Y = +3.8) anchored into ShopBayA + Grounded Fire Escape Tower (X = +17.5)
	_register_elevated_zone(Vector3(14.3, 3.80, -0.95), Vector3(8.0, 2.1, 2.8))
	_create_solid_block("KaelShopBalcony", Vector3(6.2, 0.24, 2.0), Vector3(13.7, 3.68, -0.95), PixelArtFactory.get_deck_grating_material())
	_spawn_catwalk_columns("KaelBalc", [10.8, 13.8, 16.7], 0.0, 3.68, -1.85, -2.45)
	_spawn_chain_link_fence(Vector3(13.7, 3.80, -1.92), 6.0, 0.92)
	# Compact wall sconce cleanly tucked under FixerAwning at X=11.8 (clear of Safehouse stair landing!)
	_spawn_wall_sconce(Vector3(11.8, 2.38, -2.38), Color("#ffaa4c"))
	_spawn_catwalk_underlight(Vector3(14.2, 3.50, -1.05), Color("#ffaa4c"))
	var balc_light := OmniLight3D.new()
	balc_light.light_color = Color("#ffaa4c")
	balc_light.light_energy = 1.05
	balc_light.omni_range = 4.8
	balc_light.light_volumetric_fog_energy = 0.0
	balc_light.position = Vector3(12.2, 4.9, -1.2)
	_world_root.add_child(balc_light)

	var kael_balc_landing := _create_pass_through_slab("KaelBalconyLanding", Vector3(1.4, 0.24, 2.0), Vector3(17.5, 3.68, -0.95), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder_backing_frame("KaelLadderFrame", 17.5, 0.0, 3.80, -1.65, -2.45)
	_spawn_ladder(17.5, 0.0, 3.80, -0.95, {
		"style": Ladder3D.LadderStyle.FIRE_ESCAPE,
		"title": "FIRE ESCAPE",
		"bracket_depth": 0.48,
		"pass_through_body": kael_balc_landing
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(11.8, 3.80, -0.95), {
		"title": "Kael Balcony Stash", "scrap": 22, "chips": 2
	})

	# True 3D Chain-Link Fence Alley Gap 1 (X = 17.9..25.0, receding into widened background street) + Alley Sewer Hatch (X = +22.0)
	_spawn_receding_alley_gap("AlleyGap1", 17.9, 25.0, -2.48, -20.0, false)
	_spawn_hanging_lantern_wire("LanternSpan_Alley1", Vector3(21.4, 5.15, -7.8), 82.0, 1.25)
	_spawn_lantern_string("AlleyLanternAcross1", Vector3(18.0, 4.75, -3.2), Vector3(24.9, 4.75, -4.6), 6, 0.42, _world_root)
	_spawn_parked_scooter("Scooter_Alley1", Vector3(19.2, 0.0, -2.06), Color("#8c3832"), 1.0)
	if not _menu_showcase_mode:
		_spawn_ladder(22.0, UNDERGROUND_Y, 0.0, -0.95, {
			"style": Ladder3D.LadderStyle.SEWER_HATCH,
			"title": "SEWER HATCH",
			"is_shaft": true,
			"pass_through_body": _shaft_hatch_bodies.get(22, null)
		})

	# Bay B: Warehouse & Dispatch Bay (X = 25.0..35.5) — weathered brutalist concrete facade
	_build_facade_with_bays("BayB", 25.0, 35.5, 6.2, -2.45, PixelArtFactory.get_concrete_material(), PixelArtFactory.get_metal_material(), [
		{"kind": "shutter", "x": 27.2, "w": 2.35, "h": 2.45},
		{"kind": "window", "x": 32.8, "w": 2.65, "y0": 0.90, "y1": 2.38, "tint": Color("#ffbe6b"), "props": "office"},
	], [
		{"x": 27.4, "w": 1.65, "y0": 3.85, "y1": 5.05, "lit": true, "tint": Color("#5cd6e6")},
		{"x": 32.8, "w": 1.65, "y0": 3.85, "y1": 5.05, "lit": true, "tint": Color("#ff9b4a")},
	], {"depth": 5.6, "roof_style": "clothesline"})
	_spawn_striped_awning("BayBAwning", 3.6, Vector3(32.8, 2.52, -1.96), Color("#254a52"), Color("#d6cbb0"), 0.88)
	_spawn_projecting_blade_sign("Sign_BayBBlade", ["CYBER_A", "NIGHT_A"], "TECH", Vector3(25.4, 4.95, -2.32), Color("#4ecdc4"), Color("#0a1419"))
	_spawn_wall_louver_vent("BayB_VentGrille", Vector3(30.2, 2.10, -2.42), Vector2(1.05, 0.62))
	_spawn_clutter_prop("Clutter_FuseBox", Vector3(30.2, 0.0, -2.30))
	_spawn_clutter_prop("Clutter_FuseBox", Vector3(29.2, 0.0, -2.32))
	_spawn_clutter_prop("Clutter_ACUnit", Vector3(30.2, 3.25, -2.30))

	# True 3D Chain-Link Fence Alley Gap 2 (X = 35.5..44.5, receding into widened background street) + Quarantine Zone Checkpoint
	_spawn_receding_alley_gap("AlleyGap2", 35.5, 44.5, -2.48, -20.0, false)
	_spawn_hanging_lantern_wire("LanternSpan_Alley2", Vector3(41.2, 5.25, -7.8), -84.0, 1.25)
	_spawn_lantern_string("AlleyLanternAcross2", Vector3(35.6, 4.85, -3.5), Vector3(44.2, 4.85, -5.2), 7, 0.45, _world_root)
	_spawn_parked_scooter("Scooter_Alley2", Vector3(42.6, 0.0, -2.06), Color("#385d6b"), -1.0)
	_create_visual_box("QuarantineSignPostL", Vector3(0.14, 5.3, 0.14), Vector3(35.55, 2.65, -2.38), PixelArtFactory.get_metal_material())
	_create_visual_box("QuarantineSignPostR", Vector3(0.14, 5.3, 0.14), Vector3(38.05, 2.65, -2.38), PixelArtFactory.get_metal_material())
	_spawn_weathered_sign("Sign_Quarantine", "QUARANTINE ZONE", Vector3(36.8, 4.95, -2.36), Vector2(3.1, 0.64), Color("#e65058"), Color("#160e12"))

	# Register elevated AlleyBalcony & GateBypassCatwalk BEFORE placing streetlamps/sconces
	_register_elevated_zone(Vector3(30.8, 2.60, -0.55), Vector3(6.6, 1.9, 2.6))
	_register_elevated_zone(Vector3(38.5, 3.25, -0.55), Vector3(7.1, 2.0, 2.6))

	# Streetlamps ONLY in verified open-sky clear gaps (zero collision with balconies/catwalks/fences)
	_spawn_industrial_streetlamp(Vector3(21.8, 0.08, -2.18), Color("#ffaa4c"))
	_spawn_industrial_streetlamp(Vector3(43.45, 0.08, -2.18), Color("#ffaa4c"))
	# Compact under-lights & wall sconces under elevated AlleyBalcony & GateBypassCatwalk
	_spawn_catwalk_underlight(Vector3(31.4, 2.26, -0.95), Color("#ffaa4c"))
	_spawn_catwalk_underlight(Vector3(38.5, 2.94, -0.95), Color("#6fa8c9"))
	_spawn_catenary_cable(Vector3(10.4, 4.95, -2.32), Vector3(21.8, 5.45, -2.18), 0.50)
	_spawn_catenary_cable(Vector3(21.8, 5.45, -2.18), Vector3(35.5, 5.20, -2.35), 0.56)
	_spawn_catenary_cable(Vector3(35.5, 5.20, -2.35), Vector3(43.45, 5.45, -2.18), 0.44)

	_spawn_burning_drum(Vector3(14.8, 0.0, -1.95))
	_spawn_burning_drum(Vector3(31.2, 0.0, 1.85))
	_spawn_steam_vent(Vector3(11.4, 0.10, -2.45), "alley_vent")
	_spawn_steam_vent(Vector3(28.4, 0.10, -2.45), "alley_vent")

	# Fixer Kael + Distinct Ambient Street Citizens (zero adjacent duplicate archetypes)
	_spawn_npc("kael", "Kael", "Sector Zero Fixer", Vector3(12.5, 0.0, -0.85), {"flip_h": true, "archetype": "fixer_kael"})
	_spawn_npc("citizen_a1", "Alley Patron", "Resident", Vector3(15.8, 0.0, -1.65), {
		"ambient": true, "variant": 3, "archetype": "cafe_patron", "patrol_radius": 0.0, "flip_h": true,
		"bubble_text": "Rain never stops in Sector Zero...",
		"talk_line": "Rain never stops in Sector Zero. Keep your blade sharp past the security gate."
	})
	_spawn_npc("citizen_a2", "Rain Commuter", "Resident", Vector3(27.6, 0.0, -1.35), {
		"ambient": true, "variant": 0, "archetype": "commuter_umbrella", "patrol_radius": 1.6,
		"bubble_text": "Sewer hatch at X=22 links straight under the market.",
		"talk_line": "That sewer hatch by the alley drops straight into the maintenance tunnels under Night Market."
	})
	_spawn_npc("citizen_a3", "Gate Sentry", "Watchman", Vector3(33.4, 0.0, -1.62), {
		"ambient": true, "variant": 2, "archetype": "armored_guard", "patrol_radius": 0.0, "flip_h": false,
		"bubble_text": "Laser gantry ahead — hack with [Q] or climb high.",
		"talk_line": "SpireCorp locked down that laser gate. Bypass it on the catwalk or burn 2 RAM with [Q]."
	})
	if not _menu_showcase_mode and not GameState.companion_kairo_recruited:
		_kairo_recruit_npc = _spawn_npc("kairo", "Kairo", "Rogue Street-Ronin", Vector3(36.0, 0.0, -2.45), {
			"flip_h": true,
			"archetype": "kairo",
			"rim_color": Color("#ffbe62")
		})
	if not _menu_showcase_mode and not GameState.companion_recruited_changed.is_connected(_on_companion_recruited_changed):
		GameState.companion_recruited_changed.connect(_on_companion_recruited_changed)

	# Props, Dumpster, Grounded Balcony & Catwalk, Fire Escape, Security Gate & Relay Power Cell Vault
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(16.8, 0.0, -1.1), {
		"title": "Alley Supply Box", "scrap": 14, "chips": 1
	})
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(19.6, 0.0, -1.2), {
		"title": "Public Kiosk #04", "lore_id": "lore_lockdown"
	})
	_spawn_prop(InteractableProp.PropKind.PUSH_CRATE, Vector3(24.5, 0.0, -0.35), {
		"title": "Alley Dumpster", "min_x": 20.5, "max_x": 29.5
	})

	_create_solid_block("AlleyBalcony", Vector3(4.7, 0.26, 2.2), Vector3(31.45, 2.47, -0.55), PixelArtFactory.get_deck_grating_material())
	_spawn_catwalk_columns("AlleyBalc", [29.2, 31.5, 33.7], 0.0, 2.47, -1.55, -2.45)
	_spawn_chain_link_fence(Vector3(31.45, 2.60, -1.62), 4.6, 0.88)
	var alley_balc_landing := _create_pass_through_slab("AlleyBalconyLanding", Vector3(1.4, 0.26, 2.2), Vector3(28.4, 2.47, -0.55), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder_backing_frame("AlleyLadderFrame", 28.4, 0.0, 2.60, -1.50, -2.45)
	_spawn_ladder(28.4, 0.0, 2.60, -0.75, {
		"style": Ladder3D.LadderStyle.FIRE_ESCAPE,
		"title": "BALCONY LADDER",
		"bracket_depth": 0.52,
		"pass_through_body": alley_balc_landing
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(32.0, 2.60, -0.55), {
		"title": "Hidden Balcony Cache", "scrap": 18, "chips": 1
	})

	_create_solid_block("GateBypassCatwalk", Vector3(7.0, 0.24, 2.0), Vector3(38.5, 3.13, -0.55), PixelArtFactory.get_deck_grating_material())
	_spawn_catwalk_columns("GateBypass", [35.4, 38.5, 41.6], 0.0, 3.13, -1.48, -1.48)
	_spawn_chain_link_fence(Vector3(38.5, 3.25, -1.52), 6.8, 0.86)
	_spawn_prop(InteractableProp.PropKind.HACKABLE_GATE, Vector3(38.5, 0.0, 0.0), {"ram_cost": 2})
	_spawn_prop(InteractableProp.PropKind.SEARCHLIGHT, Vector3(37.0, 5.1, -0.8), {"ram_cost": 1})

	_spawn_enforcer(Vector3(43.2, 0.0, -0.3), "syndicate_enforcer")
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(46.0, 0.0, -0.65), {
		"title": "Mk.IV Power Cell Vault", "scrap": 16, "chips": 1, "cells": 1
	})


func _build_district_3_night_market() -> void:
	# Overhead Industrial Gantry Arch with Interlocking Gears at Night Market Entrance (X = 50.9)
	_spawn_gantry_arch_gears("MarketEntryGantry", Vector3(50.9, 0.0, 0.0), Color("#ffaa4c"))

	# 1. Street Pharmacy & Dr. Mara's Clinic (X: 51.5..62.5, top_y=7.0, depth=6.5m) — crisp weathered brick
	_build_facade_with_bays("MarketWallW", 51.5, 62.5, 7.0, -2.45, PixelArtFactory.get_brick_material(), PixelArtFactory.get_concrete_material(), [
		{"kind": "shutter", "x": 53.5, "w": 2.15, "h": 2.45},
		{"kind": "window", "x": 56.9, "w": 2.45, "y0": 0.84, "y1": 2.38, "tint": Color("#6ef0c8"), "props": "clinic"},
		{"kind": "door", "x": CLINIC_STREET_X, "w": 1.85, "h": 2.38, "tint": Color("#4ab89a")},
	], [
		{"x": 54.0, "w": 1.60, "y0": 4.10, "y1": 5.25, "lit": true, "tint": Color("#ffbe6b")},
		{"x": 57.6, "w": 1.65, "y0": 4.10, "y1": 5.25, "lit": true, "tint": Color("#ff9b4a")},
	], {"depth": 6.5, "roof_style": "tank"})
	_spawn_striped_awning("ClinicPharmacyAwning", 4.6, Vector3(56.4, 2.52, -1.96), Color("#1e524a"), Color("#dce3d5"), 0.90)
	_spawn_projecting_blade_sign("Sign_MarketKanjiW", ["NIGHT_A", "MARKET_B"], "MED", Vector3(52.1, 5.40, -2.32), Color("#43f0b8"), Color("#0a1615"))

	# Dr. Mara's Enterable Clinic Entrance (X = +60.0) with compact Clinic Door Canopy & Unclipped CLINIC Signs
	_spawn_clinic_door_canopy(Vector3(CLINIC_STREET_X, 0.0, -2.28))
	_spawn_weathered_sign("Sign_Clinic", "CLINIC", Vector3(CLINIC_STREET_X, 3.22, -2.38), Vector2(1.9, 0.52), Color("#43f0b8"), Color("#0a1816"))
	_spawn_weathered_sign("Sign_ClinicStreet", "MED CLINIC", Vector3(CLINIC_STREET_X, 2.18, -2.18), Vector2(1.45, 0.32), Color("#43f0b8"), Color("#0a1816"))
	var clinic_portal := _spawn_prop(InteractableProp.PropKind.DOOR_PORTAL, Vector3(CLINIC_STREET_X, 0.0, -1.72), {
		"title": "ENTER CLINIC",
		"target_pos": Vector3(56.5, CLINIC_INTERIOR_Y, -0.45),
		"enter_interior": true,
		"accent_color": Color("#43f0b8")
	})
	if clinic_portal != null:
		clinic_portal.name = "ClinicEntrancePortal"
		clinic_portal.portal_requested.connect(func(tp: Vector3, enter_int: bool) -> void: portal_requested.emit(tp, enter_int))

	# 2. Recessed Ramen & Dumpling Bar Alley (X = 62.5..70.5, open to background street & viaduct)
	_spawn_receding_alley_gap("MarketNoodleAlley", 62.5, 70.5, -4.80, -20.0, false)
	_spawn_hanging_lantern_wire("LanternSpan_Market", Vector3(66.5, 5.45, -7.8), 85.0, 1.30)
	_spawn_lantern_string("MarketLanternCanopy1", Vector3(62.4, 4.95, -2.6), Vector3(70.6, 5.05, -7.6), 8, 0.52, _world_root)
	_spawn_lantern_string("MarketLanternCanopy1B", Vector3(70.5, 4.85, -2.8), Vector3(62.6, 4.95, -8.2), 7, 0.48, _world_root)
	_spawn_noodle_cafe_awning(65.5, -2.10)

	# 3. Cyber-Parts Repair Shop (X = 70.5..82.0, top_y=6.8, depth=5.8m) — weathered concrete panel masonry
	_build_facade_with_bays("MarketWallE", 70.5, 82.0, 6.8, -2.45, PixelArtFactory.get_concrete_material(), PixelArtFactory.get_metal_material(), [
		{"kind": "door", "x": 73.6, "w": 1.55, "h": 2.35, "tint": Color("#ffbe6b")},
		{"kind": "window", "x": 77.8, "w": 3.55, "y0": 0.82, "y1": 2.42, "tint": Color("#ffbe6b"), "props": "shop"},
	], [
		{"x": 73.8, "w": 1.65, "y0": 4.10, "y1": 5.25, "lit": true, "tint": Color("#ff9b4a")},
		{"x": 78.8, "w": 1.85, "y0": 4.10, "y1": 5.25, "lit": true, "tint": Color("#5cd6e6")},
	], {"depth": 5.8, "roof_style": "clothesline"})
	_spawn_striped_awning("PartsShopAwning", 4.6, Vector3(77.8, 2.52, -1.96), Color("#8a2f2a"), Color("#ebd2a4"), 0.92)
	_spawn_projecting_blade_sign("Sign_MarketKanjiE", ["RAMEN_A", "RAMEN_B"], "PARTS", Vector3(71.1, 5.35, -2.32), Color("#e6584c"), Color("#14090b"))
	_spawn_vending_bank("MarketVendClusterW", Vector3(71.5, 0.0, -2.18), [Color("#ffaa4c"), Color("#46a8ad")], _world_root)
	_spawn_parked_scooter("Scooter_MarketParts", Vector3(80.9, 0.0, -2.06), Color("#b34a39"), -1.0)

	# 4. Night Market Lantern Corridor & Takoyaki Cart (X = 82.0..89.5)
	_spawn_receding_alley_gap("MarketGapMid", 82.0, 89.5, -2.48, -20.0, false)
	_spawn_hanging_lantern_wire("LanternSpan_MarketMid", Vector3(85.8, 5.25, -7.6), -80.0, 1.25)
	_spawn_lantern_string("MarketLanternCanopy2", Vector3(81.9, 4.90, -2.6), Vector3(89.6, 5.05, -6.2), 8, 0.50, _world_root)
	_spawn_street_food_cart("MarketTakoyakiCart", Vector3(85.8, 0.0, -4.45), Color("#e89a42"), ["DRAGON_A", "RAMEN_B"], "WOK", _world_root)
	_spawn_parked_scooter("Scooter_MarketMid", Vector3(83.2, 0.0, -2.06), Color("#307078"), 1.0)
	_spawn_potted_plants_and_crates("MarketPlantsMid", Vector3(88.2, 0.0, -2.08))

	# 5. Retro Arcade & Pachinko Front (X = 89.5..101.0, top_y=5.2 -> 1.5-story roof reveals Metro Viaduct!)
	_build_facade_with_bays("MarketArcade", 89.5, 101.0, 5.2, -2.45, PixelArtFactory.get_brick_material(), PixelArtFactory.get_metal_material(), [
		{"kind": "window", "x": 92.6, "w": 2.85, "y0": 0.78, "y1": 2.42, "tint": Color("#ff9b4a"), "props": "arcade"},
		{"kind": "door", "x": 95.4, "w": 1.45, "h": 2.38, "tint": Color("#ffbe6b")},
		{"kind": "window", "x": 98.2, "w": 2.85, "y0": 0.78, "y1": 2.42, "tint": Color("#ffbe6b"), "props": "arcade"},
	], [
		{"x": 92.6, "w": 1.75, "y0": 3.35, "y1": 4.45, "lit": true, "tint": Color("#ff9b4a")},
		{"x": 98.0, "w": 1.75, "y0": 3.35, "y1": 4.45, "lit": true, "tint": Color("#5cd6e6")},
	], {"depth": 6.2, "roof_style": "tank"})
	_spawn_striped_awning("ArcadeAwning", 8.8, Vector3(95.4, 2.54, -1.94), Color("#692442"), Color("#ebc88a"), 1.02)
	_spawn_weathered_sign("Sign_Arcade24H", "ARCADE 24H", Vector3(95.4, 4.72, -2.38), Vector2(3.1, 0.56), Color("#ff8f5c"), Color("#160a14"))
	_spawn_projecting_blade_sign("Sign_ArcadeBlade", ["NIGHT_A", "CYBER_A"], "GAME", Vector3(90.0, 4.30, -2.32), Color("#ff6b7a"), Color("#180a14"))
	_spawn_vending_bank("MarketVendClusterArcade", Vector3(90.6, 0.0, -2.18), [Color("#e89a42"), Color("#d94854"), Color("#46a8ad")], _world_root)
	_spawn_parked_scooter("Scooter_Arcade", Vector3(99.8, 0.0, -2.06), Color("#8c3844"), 1.0)

	# 6. Tea & Synth-Coffee Courtyard (X = 101.0..107.5)
	_spawn_receding_alley_gap("MarketTeaAlley", 101.0, 107.5, -2.48, -20.0, false)
	_spawn_street_food_cart("MarketTeaCart", Vector3(104.2, 0.0, -3.55), Color("#46a8ad"), ["TEA_A", "NIGHT_A"], "TEA", _world_root)
	_spawn_lantern_string("MarketLanternCanopy3", Vector3(100.8, 4.70, -2.5), Vector3(107.6, 4.80, -6.4), 7, 0.44, _world_root)
	_spawn_parked_scooter("Scooter_TeaCourtyard", Vector3(101.9, 0.0, -2.06), Color("#2f685a"), -1.0)
	_spawn_potted_plants_and_crates("MarketPlantsTea", Vector3(106.4, 0.0, -2.08))

	# 7. Pawn & Tech Market (107.5..113.8, depth=7.2m) + Night Izakaya & Herbs (113.8..120.0, top_y=5.1, depth=5.4m)
	_build_facade_with_bays("MarketTechRowW", 107.5, 113.8, 6.6, -2.45, PixelArtFactory.get_brick_material(), PixelArtFactory.get_concrete_material(), [
		{"kind": "door", "x": 108.9, "w": 1.40, "h": 2.34, "tint": Color("#ffbe6b")},
		{"kind": "window", "x": 111.5, "w": 2.60, "y0": 0.84, "y1": 2.40, "tint": Color("#ffbe6b"), "props": "shop"},
	], [
		{"x": 109.2, "w": 1.50, "y0": 3.95, "y1": 5.10, "lit": true, "tint": Color("#ffbe6b")},
		{"x": 112.2, "w": 1.50, "y0": 3.95, "y1": 5.10, "lit": true, "tint": Color("#5cd6e6")},
	], {"depth": 7.2, "roof_style": "tank"})
	_spawn_striped_awning("PawnTechAwning", 4.8, Vector3(110.6, 2.52, -1.96), Color("#7d5320"), Color("#ebd9b4"), 0.94)
	_spawn_projecting_blade_sign("Sign_PawnBlade", ["CYBER_B", "MARKET_B"], "TECH", Vector3(108.0, 5.20, -2.32), Color("#ffaa4c"), Color("#120e08"))
	_spawn_vending_bank("MarketVendClusterTech", Vector3(113.2, 0.0, -2.18), [Color("#46a8ad"), Color("#e89a42")], _world_root)

	_build_facade_with_bays("MarketTechRowE", 113.8, 120.0, 5.1, -2.45, PixelArtFactory.get_corrugated_material(), PixelArtFactory.get_metal_material(), [
		{"kind": "window", "x": 116.3, "w": 2.95, "y0": 0.82, "y1": 2.38, "tint": Color("#ff9b4a"), "props": "bar"},
		{"kind": "shutter", "x": 118.9, "w": 1.55, "h": 2.38},
	], [
		{"x": 116.5, "w": 1.95, "y0": 3.30, "y1": 4.40, "lit": true, "tint": Color("#ff9b4a")},
	], {"depth": 5.4, "roof_style": "clothesline"})
	_spawn_striped_awning("IzakayaAwning", 4.6, Vector3(116.6, 2.52, -1.96), Color("#8f2b2b"), Color("#ebd6b5"), 0.94)
	_spawn_projecting_blade_sign("Sign_IzakayaBlade", ["DRAGON_A", "TEA_A"], "BAR", Vector3(119.5, 4.35, -2.32), Color("#e85d4a"), Color("#160a0b"))
	_spawn_parked_scooter("Scooter_Izakaya", Vector3(114.6, 0.0, -2.06), Color("#9c5c2a"), 1.0)
	_spawn_potted_plants_and_crates("MarketPlantsIzakaya", Vector3(118.5, 0.0, -2.08))

	# 8. East Night-Market Courtyard & Yakitori Plaza (X = 120.0..128.0)
	_spawn_receding_alley_gap("MarketGapE", 120.0, 128.0, -2.48, -20.0, false)
	_spawn_hanging_lantern_wire("LanternSpan_MarketE", Vector3(124.0, 5.20, -7.8), -82.0, 1.25)
	_spawn_lantern_string("MarketLanternCanopy4", Vector3(119.8, 4.75, -2.6), Vector3(127.8, 5.05, -6.2), 8, 0.50, _world_root)
	_spawn_street_food_cart("MarketYakitoriCart", Vector3(123.6, 0.0, -4.50), Color("#d94854"), ["RAMEN_A", "DRAGON_A"], "GRILL", _world_root)

	# Vending Machines, Modular Clutter Kit Props, Soft Steam Vents & Safe-Cleared Lighting
	_spawn_vending_machine(Vector3(51.8, 0.0, -2.22), Color("#b57636"))
	_spawn_street_bench(Vector3(55.2, 0.0, -2.12))
	_spawn_street_bench(Vector3(75.4, 0.0, -2.12))
	_spawn_street_bench(Vector3(95.8, 0.0, -2.12))
	_spawn_street_bench(Vector3(115.6, 0.0, -2.12))
	_spawn_clutter_prop("Clutter_FuseBox", Vector3(52.8, 0.0, -2.32))
	_spawn_clutter_prop("Clutter_ACUnit", Vector3(54.8, 2.75, -2.30))
	_spawn_clutter_prop("Clutter_ACUnit", Vector3(75.8, 2.75, -2.30))
	_spawn_clutter_prop("Clutter_ACUnit", Vector3(95.4, 2.85, -2.30))
	_spawn_clutter_prop("Clutter_CoiledCable", Vector3(59.0, 0.0, -2.05))
	_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(71.0, 0.0, -2.12))
	_spawn_clutter_prop("Clutter_Bollard", Vector3(62.8, 0.0, -1.25))
	_spawn_clutter_prop("Clutter_Bollard", Vector3(69.8, 0.0, -1.25))
	_spawn_trash_clutter(Vector3(68.2, 0.0, 1.75))
	_spawn_steam_vent(Vector3(58.0, 0.10, -2.45), "sewer_grate")
	_spawn_steam_vent(Vector3(72.0, 0.10, -2.45), "alley_vent")
	_spawn_steam_vent(Vector3(96.5, 0.10, -2.45), "sewer_grate")
	_spawn_steam_vent(Vector3(114.2, 0.10, -2.45), "alley_vent")

	# Register elevated MarketCatwalk & MarketRoofAwning BEFORE placing lamps/sconces
	_register_elevated_zone(Vector3(62.8, 2.55, -0.45), Vector3(16.4, 1.8, 2.8))
	_register_elevated_zone(Vector3(65.2, 4.00, -0.95), Vector3(28.0, 2.2, 3.0))

	# Under catwalks: compact wall sconces & catwalk under-lights (ZERO streetlamps poking through Y=+4!)
	_spawn_wall_sconce(Vector3(54.0, 2.18, -2.38), Color("#ffaa4c"))
	_spawn_wall_sconce(Vector3(58.6, 2.18, -2.38), Color("#ffaa4c"))
	_spawn_catwalk_underlight(Vector3(63.2, 2.24, -0.65), Color("#ffaa4c"))
	_spawn_wall_sconce(Vector3(73.2, 2.18, -2.38), Color("#ffaa4c"))
	_spawn_catwalk_underlight(Vector3(76.5, 3.68, -0.95), Color("#ffaa4c"))

	# Tall open-sky streetlamps ONLY in clear sky zones away from catwalks & gantries
	_spawn_industrial_streetlamp(Vector3(81.2, 0.08, -2.18), Color("#ffaa4c"))
	_spawn_industrial_streetlamp(Vector3(87.2, 0.08, -2.18), Color("#ffbe6b"))
	_spawn_industrial_streetlamp(Vector3(103.0, 0.08, -2.18), Color("#ffaa4c"))
	_spawn_industrial_streetlamp(Vector3(121.6, 0.08, -2.18), Color("#ffbe6b"))
	_spawn_industrial_streetlamp(Vector3(126.2, 0.08, -2.18), Color("#4ecdc4"))
	_spawn_catenary_cable(Vector3(81.2, 5.45, -2.18), Vector3(87.2, 5.45, -2.18), 0.35)
	_spawn_catenary_cable(Vector3(103.0, 5.45, -2.18), Vector3(121.6, 5.45, -2.18), 0.72)
	_spawn_catenary_cable(Vector3(121.6, 5.45, -2.18), Vector3(126.2, 5.45, -2.18), 0.32)

	# Market Sub-Stairs (X = +68.0) descending into Underground Sub-Metro (Y = -5.5) with stairwell side walls
	_create_visual_box("SubStairsCheekL", Vector3(0.24, 1.35, 1.95), Vector3(66.9, -0.70, -1.15), PixelArtFactory.get_sewer_concrete_material())
	_create_visual_box("SubStairsCheekR", Vector3(0.24, 1.35, 1.95), Vector3(69.1, -0.70, -1.15), PixelArtFactory.get_sewer_concrete_material())
	_spawn_ladder(68.0, UNDERGROUND_Y, 0.0, -0.95, {
		"style": Ladder3D.LadderStyle.STAIRS,
		"title": "SUB-METRO STAIRS",
		"is_shaft": true,
		"accent_color": Color("#4ecdc4"),
		"pass_through_body": _shaft_hatch_bodies.get(68, null)
	})

	# Mid-level Market Catwalk (Y top = 2.57) + Upper Roof Awning Catwalk (Y top = 4.0) with full support stanchions
	var step_body := StaticBody3D.new()
	step_body.name = "MarketStepCrate"
	step_body.collision_layer = 1
	step_body.collision_mask = 0
	step_body.position = Vector3(53.8, 0.0, -0.55)
	_world_root.add_child(step_body)
	_add_collider_box(step_body, Vector3(1.8, 1.35, 1.9), Vector3(0.0, 0.675, 0.0))
	var step_mesh := PixelArtFactory.load_model_instance("loot_crate")
	if step_mesh != null:
		step_mesh.scale = Vector3(1.8, 2.04, 2.35)
		step_body.add_child(step_mesh)

	_create_solid_block("MarketCatwalk", Vector3(14.2, 0.24, 1.8), Vector3(63.3, 2.45, -0.45), PixelArtFactory.get_deck_grating_material())
	_spawn_catwalk_columns("MarketMid", [56.2, 62.2, 70.3], 0.0, 2.45, -1.35, -2.45)
	var m_mid_landing := _create_pass_through_slab("MarketMidLanding", Vector3(1.4, 0.24, 1.8), Vector3(55.5, 2.45, -0.45), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder_backing_frame("MarketMidLadderFrame", 55.5, 0.0, 2.57, -1.35, -2.45)
	_spawn_ladder(55.5, 0.0, 2.57, -0.65, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "MARKET CATWALK",
		"bracket_depth": 0.48,
		"pass_through_body": m_mid_landing
	})

	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(62.2, 2.57, -0.45), {
		"title": "Market Balcony Locker", "scrap": 16, "chips": 1, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(68.2, 2.57, -0.85), {
		"title": "Market Wire Terminal", "lore_id": "lore_market"
	})

	# Elevated Night Market Roof Awnings & Sky-Catwalk (Y = +4.0, X = 52.8 .. 77.6) with full steel support columns
	_create_solid_block("MarketRoofAwningW", Vector3(11.0, 0.24, 2.0), Vector3(58.3, 3.88, -0.95), PixelArtFactory.get_deck_grating_material())
	var m_top_conn_landing := _create_pass_through_slab("MarketTopConnLanding", Vector3(1.4, 0.24, 2.0), Vector3(64.5, 3.88, -0.95), PixelArtFactory.get_deck_grating_material())
	_create_solid_block("MarketRoofAwningE", Vector3(12.4, 0.24, 2.0), Vector3(71.4, 3.88, -0.95), PixelArtFactory.get_deck_grating_material())
	var m_west_landing := _create_pass_through_slab("MarketTopWestLanding", Vector3(1.4, 0.24, 2.0), Vector3(52.1, 3.88, -0.95), PixelArtFactory.get_deck_grating_material())
	var m_east_landing := _create_pass_through_slab("MarketTopEastLanding", Vector3(1.4, 0.24, 2.0), Vector3(78.3, 3.88, -0.95), PixelArtFactory.get_deck_grating_material())

	_spawn_catwalk_columns("MarketTop", [52.1, 58.2, 62.3, 70.7, 78.3], 0.0, 3.88, -1.88, -2.45)
	_spawn_chain_link_fence(Vector3(65.2, 4.00, -1.92), 25.0, 0.90)
	_spawn_ladder_backing_frame("MarketTopWestLadderFrame", 52.1, 0.0, 4.00, -1.65, -2.45)
	_spawn_ladder(52.1, 0.0, 4.00, -0.95, {
		"style": Ladder3D.LadderStyle.FIRE_ESCAPE,
		"title": "MARKET ROOF ESCAPE",
		"bracket_depth": 0.48,
		"pass_through_body": m_west_landing
	})
	_spawn_ladder_backing_frame("MarketTopConnLadderFrame", 64.5, 2.57, 4.00, -1.55, -1.55)
	_spawn_ladder(64.5, 2.57, 4.00, -0.80, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "AWNING LADDER",
		"bracket_depth": 0.52,
		"pass_through_body": m_top_conn_landing
	})
	_spawn_ladder_backing_frame("MarketTopEastLadderFrame", 78.3, 0.0, 4.00, -1.65, -2.45)
	_spawn_ladder(78.3, 0.0, 4.00, -0.95, {
		"style": Ladder3D.LadderStyle.STAIRS,
		"title": "MARKET ROOF STAIRS",
		"accent_color": Color("#ffaa4c"),
		"pass_through_body": m_east_landing
	})

	# Warm tungsten string lights anchored to steel masts on Market Y=+4.0 Roof Awning Catwalk
	for post_x in [52.1, 64.5, 78.3]:
		_create_cylinder("MarketStringPost_%d" % int(post_x * 10), 0.055, 2.25, Vector3(post_x, 5.125, -1.35), Vector3.ZERO, PixelArtFactory.get_metal_material())
	_spawn_catenary_cable(Vector3(52.1, 6.22, -1.35), Vector3(64.5, 6.22, -1.35), 0.28)
	_spawn_catenary_cable(Vector3(64.5, 6.22, -1.35), Vector3(78.3, 6.22, -1.35), 0.28)
	for lx in [54.5, 59.0, 63.5, 68.0, 72.5, 76.5]:
		var m_col := Color("#ffaa4c") if int(lx) % 2 == 0 else Color("#e66a45")
		var bmat := _make_emissive_mat(m_col.lightened(0.20), m_col, 0.90)
		_create_cylinder("MarketStringBulb_%d" % int(lx), 0.06, 0.14, Vector3(lx, 5.96, -1.35), Vector3.ZERO, bmat)
		var ml := OmniLight3D.new()
		ml.light_color = m_col
		ml.light_energy = 0.72
		ml.omni_range = 5.5
		ml.light_volumetric_fog_energy = 0.0
		ml.position = Vector3(lx, 5.65, -0.85)
		_world_root.add_child(ml)

	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(57.5, 4.00, -0.95), {
		"title": "Market Rooftop Supply", "scrap": 18, "chips": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(73.8, 4.00, -0.95), {
		"title": "Clinic Roof Cache", "scrap": 20, "chips": 1, "stims": 1
	})

	# Named NPCs: Sora (Vendor at X=64.2) & Dr. Mara (inside Clinic until Ripperdoc Rig built!)
	_spawn_npc("sora", "Sora", "Night Market Vendor", Vector3(64.2, 0.0, -1.15), {"flip_h": false, "archetype": "vendor_sora"})
	if not _menu_showcase_mode and GameState.stations.get("ripperdoc_rig", false):
		_relocate_mara_to_rooftop(Vector3(-6.95, 4.0, -0.45))

	# Distinct Ambient Street Citizens across expanded Night Market (no adjacent duplicate archetypes)
	_spawn_npc("citizen_m1", "Market Patron", "Market Local", Vector3(52.8, 0.0, -1.48), {
		"ambient": true, "variant": 3, "archetype": "cafe_patron", "patrol_radius": 0.0, "flip_h": false,
		"bubble_text": "Sora's ramen stall is the only warm spot left.",
		"talk_line": "Sora's ramen stall is the only warm spot in Sector Zero. Check her back stock for synth dyes and weapon rifling."
	})
	_spawn_npc("citizen_m2", "Net Punk", "Market Local", Vector3(73.2, 0.0, -1.42), {
		"ambient": true, "variant": 1, "archetype": "street_punk", "patrol_radius": 1.6,
		"bubble_text": "Dr. Mara's clinic door is lit right next to Sora.",
		"talk_line": "Dr. Mara runs her cyberware clinic inside the lit backroom at X=60 — build a Rooftop Rig and she'll move upstairs."
	})
	_spawn_npc("citizen_m3", "Umbrella Courier", "Market Local", Vector3(77.6, 0.0, -1.55), {
		"ambient": true, "variant": 0, "archetype": "commuter_umbrella", "patrol_radius": 0.0, "flip_h": true,
		"bubble_text": "Sub-Metro stairs drop straight down at X=68.",
		"talk_line": "Take the Sub-Metro stairs at X=68 to bypass street patrols, or swipe the Metro kiosk back to your roof."
	})
	_spawn_npc("citizen_m4", "Arcade Runner", "Market Local", Vector3(96.2, 0.0, -1.52), {
		"ambient": true, "variant": 1, "archetype": "street_punk", "patrol_radius": 1.4, "flip_h": false,
		"bubble_text": "Pachinko lights never flicker out on this block.",
		"talk_line": "The retro arcade and tea stalls stay open all night — catch the Metro overhead if you watch the skyline."
	})
	_spawn_npc("citizen_m5", "Tea Patron", "Market Local", Vector3(105.6, 0.0, -1.56), {
		"ambient": true, "variant": 3, "archetype": "cafe_patron", "patrol_radius": 0.0, "flip_h": true,
		"bubble_text": "Hot jasmine synth-tea warms the bones in this rain.",
		"talk_line": "Warm jasmine tea and fresh yakitori keep the market alive before you cross into SpireCorp's Cargo Yard."
	})
	_spawn_npc("citizen_m6", "Izakaya Regular", "Market Local", Vector3(117.4, 0.0, -1.50), {
		"ambient": true, "variant": 0, "archetype": "town_8", "patrol_radius": 0.0, "flip_h": false,
		"bubble_text": "SpireCorp patrols guard the Cargo Yard right ahead.",
		"talk_line": "Past the lantern courtyard lies Old Vance's Cargo Yard underpass. Watch for SpireCorp enforcers."
	})

	# Market Metro Terminal + Syndicate Surveillance Relay #1 (Sora Quest) + Expanded Strip Loot
	_spawn_metro_terminal("market", Vector3(79.6, 0.0, -1.35))
	_spawn_prop(InteractableProp.PropKind.SURVEILLANCE_RELAY, Vector3(95.2, 0.0, -1.45), {
		"title": "Market Surveillance Relay", "quest_item_id": "market_relay", "ram_cost": 1
	})
	_spawn_enforcer(Vector3(81.8, 0.0, -0.3), "skater_dasher")
	_spawn_drone(Vector3(82.5, 2.5, -0.3))
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(122.4, 0.0, -0.75), {
		"title": "East Market Stash", "scrap": 18, "credits": 40, "chips": 1, "stims": 1
	})
	_spawn_enforcer(Vector3(124.5, 0.0, -0.3), "pistol_gunner")
	_spawn_drone(Vector3(125.5, 2.5, -0.3))


func _build_district_4_cargo_yard() -> void:
	# Overhead Industrial Gantry Arch with Interlocking Gears at Cargo Yard Entrance (X = 128.6)
	_spawn_gantry_arch_gears("CargoEntryGantry", Vector3(128.6, 0.0, 0.0), Color("#ffaa4c"))

	# Heavier industrial underpass (X: 128..165): raised concrete overhead highway deck for Y=+5.8 container headroom
	_create_visual_box("UnderpassDeckSlab", Vector3(38.0, 0.95, 6.2), Vector3(146.5, 9.0, -0.4), PixelArtFactory.get_concrete_material())
	_create_visual_box("UnderpassGirder", Vector3(38.0, 0.55, 0.45), Vector3(146.5, 8.35, 2.4), PixelArtFactory.get_metal_material())
	for px in [130.0, 139.0, 148.0, 157.0, 164.0]:
		_create_visual_box("BridgePierB_%d" % int(px), Vector3(1.15, 8.8, 0.95), Vector3(px, 4.4, -2.55), PixelArtFactory.get_concrete_material())
		var front_foot := _create_visual_box("BridgePierF_%d" % int(px), Vector3(0.85, 0.42, 0.55), Vector3(px, 0.21, 3.30), PixelArtFactory.get_concrete_material())
		front_foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Industrial back walls & T-MART Abandoned Mall Entrance (X = 144.2) + Cargo Yard bays
	_build_facade_with_bays("CargoBackBay", 138.0, 150.0, 6.4, -2.45, PixelArtFactory.get_corrugated_material(), PixelArtFactory.get_metal_material(), [
		{"kind": "door", "x": TMART_STREET_X, "w": 2.35, "h": 2.48, "tint": Color("#4ecdc4")},
		{"kind": "window", "x": 147.8, "w": 2.15, "y0": 0.94, "y1": 2.32, "tint": Color("#ffbe6b"), "props": "office"},
	], [
		{"x": 140.4, "w": 1.85, "y0": 3.55, "y1": 4.65, "lit": true, "tint": Color("#ff9b4a")},
		{"x": 146.4, "w": 1.85, "y0": 3.55, "y1": 4.65, "lit": true, "tint": Color("#5cd6e6")},
	], {"depth": 6.4, "roof_style": "tank"})
	_spawn_weathered_sign("Sign_CargoBay", "CARGO BAY", Vector3(140.4, 5.55, -2.38), Vector2(2.6, 0.64), Color("#ffaa4c"), Color("#121820"))
	_spawn_weathered_sign("Sign_TMartHeader", "T-MART MALL", Vector3(TMART_STREET_X, 4.95, -2.36), Vector2(3.1, 0.68), Color("#ff5e6c"), Color("#0a141c"))
	_spawn_weathered_sign("Sign_TMartDoor", "T-MART // OPEN", Vector3(TMART_STREET_X, 2.75, -2.26), Vector2(2.15, 0.38), Color("#4ecdc4"), Color("#0a141c"))
	var tmart_portal := _spawn_prop(InteractableProp.PropKind.DOOR_PORTAL, Vector3(TMART_STREET_X, 0.0, -1.65), {
		"title": "ENTER T-MART MALL",
		"target_pos": Vector3(127.5, TMART_INTERIOR_Y, -0.45),
		"enter_interior": true,
		"accent_color": Color("#ff5e6c")
	})
	if tmart_portal != null:
		tmart_portal.name = "TMartEntrancePortal"
		tmart_portal.portal_requested.connect(func(tp: Vector3, enter_int: bool) -> void: portal_requested.emit(tp, enter_int))
	_spawn_receding_alley_gap("CargoYardGapW", 129.0, 138.0, -2.48, -20.0, false)
	_spawn_receding_alley_gap("CargoYardGapE", 150.0, 165.0, -2.48, -20.0, true)
	_spawn_hanging_lantern_wire("LanternSpan_CargoW", Vector3(133.8, 5.35, -7.8), 83.0, 1.25)
	_spawn_hanging_lantern_wire("LanternSpan_CargoE", Vector3(161.0, 5.35, -7.8), -82.0, 1.25)
	_spawn_cyber_car(Vector3(161.5, 0.10, -3.55), Color("#202830"))
	_spawn_pack_sprite("CargoArrow", "ENVIRONMENT/props/banner-arrow.png", Vector3(163.6, 3.6, -2.02), 0.036, false)
	_spawn_clutter_prop("Clutter_FuseBox", Vector3(139.2, 0.0, -2.32))
	_spawn_clutter_prop("Clutter_CoiledCable", Vector3(130.8, 0.0, -1.85))
	_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(134.6, 0.0, -2.05))
	_spawn_clutter_prop("Clutter_Bollard", Vector3(135.0, 0.0, -1.25))
	_spawn_clutter_prop("Clutter_Bollard", Vector3(160.2, 0.0, -1.25))

	# Register ALL Cargo containers & catwalks BEFORE spawning lamps
	_register_elevated_zone(Vector3(138.6, 1.80, -1.05), Vector3(7.2, 3.6, 2.5))
	_register_elevated_zone(Vector3(143.3, 3.15, -1.05), Vector3(4.2, 2.0, 2.4))
	_register_elevated_zone(Vector3(147.6, 3.00, -1.05), Vector3(7.2, 6.2, 2.5))
	_register_elevated_zone(Vector3(153.2, 5.75, -1.05), Vector3(8.2, 2.0, 2.4))
	_register_elevated_zone(Vector3(156.5, 1.80, -1.05), Vector3(7.2, 3.6, 2.5))

	# Open-sky ground streetlamps ONLY in verified clear yard gaps (zero container/ladder clipping)
	_spawn_industrial_streetlamp(Vector3(132.2, 0.08, -2.18), Color("#ffaa4c"))
	_spawn_industrial_streetlamp(Vector3(162.2, 0.08, -2.18), Color("#6fa8c9"))
	# Compact catwalk under-lights & wall sconces beneath Cargo bridge & containers
	_spawn_catwalk_underlight(Vector3(143.3, 2.86, -0.95), Color("#ffaa4c"))
	_spawn_wall_sconce(Vector3(145.5, 2.15, -0.95), Color("#ffaa4c"))
	_spawn_catwalk_underlight(Vector3(153.2, 5.45, -0.95), Color("#6fa8c9"))

	_spawn_burning_drum(Vector3(130.2, 0.0, -1.90))
	_spawn_burning_drum(Vector3(150.5, 0.0, 1.85))
	_spawn_steam_vent(Vector3(138.5, 0.10, -2.45), "alley_vent")
	_spawn_steam_vent(Vector3(154.8, 0.10, -2.45), "sewer_grate")

	for ex in [135.0, 155.0]:
		var em := OmniLight3D.new()
		em.position = Vector3(ex, 7.5, -0.2)
		em.light_color = Color("#ff7048")
		em.light_energy = 1.20
		em.light_volumetric_fog_energy = 0.65
		em.omni_range = 8.5
		_world_root.add_child(em)
		_emergency_lights.append(em)

	# Cargo Yard Scavenger & Metro Terminals (X=133.8 & X=145.6 right outside T-Mart!) + Ambient Patrol Sentry
	_spawn_npc("citizen_c2", "Scrap Jack", "Yard Scavenger", Vector3(131.5, 0.0, -1.05), {
		"ambient": true, "variant": 1, "archetype": "street_punk", "patrol_radius": 0.0, "flip_h": false,
		"bubble_text": "Old Vance hauled camp west to the Outskirts highway.",
		"talk_line": "Old Vance packed his salvage rig west past your rooftop to the Outskirts camper. T-Mart Mall's locked down just ahead at X=144."
	})
	_spawn_npc("citizen_c1", "Cargo Guard", "Yard Watch", Vector3(136.8, 0.0, -1.60), {
		"ambient": true, "variant": 2, "archetype": "armored_guard", "patrol_radius": 0.0, "flip_h": true,
		"bubble_text": "Overhead catwalk bypasses the laser gate.",
		"talk_line": "That gantry ahead fries anyone without clearance — climb the west cargo stack or override the sewer relay."
	})
	_spawn_metro_terminal("cargo", Vector3(133.8, 0.0, -1.35))
	_spawn_metro_terminal("cargo_tmart", Vector3(145.6, 0.0, -0.82))
	_spawn_weathered_sign("Sign_CargoMetro", "METRO TRANSIT", Vector3(145.6, 2.65, -0.96), Vector2(1.75, 0.34), Color("#4ecdc4"), Color("#0a151c"))
	_spawn_prop(InteractableProp.PropKind.SURVEILLANCE_RELAY, Vector3(139.8, 0.0, -1.45), {
		"title": "Cargo Surveillance Relay", "quest_item_id": "cargo_relay", "ram_cost": 1
	})

	# Climbable Stacked Shipping Containers (Y = +3.2 & Y = +5.8) with grounded steel ladder stanchions
	# West Container (X = 136.4 .. 141.6, top Y = 3.2)
	_spawn_playable_container("CargoContainerWest", 139.0, 5.2, 0.0, 3.2, Color("#254a4f"))
	var c_west_landing := _create_pass_through_slab("CargoWestLanding", Vector3(1.4, 0.20, 1.9), Vector3(135.7, 3.10, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder_backing_frame("CargoWestLadderFrame", 135.7, 0.0, 3.20, -1.65, -1.65)
	_create_visual_box("CargoWestTie", Vector3(0.85, 0.16, 0.24), Vector3(136.05, 2.2, -1.65), PixelArtFactory.get_metal_material())
	_spawn_ladder(135.7, 0.0, 3.20, -1.05, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "CARGO CONTAINER",
		"bracket_depth": 0.45,
		"pass_through_body": c_west_landing
	})

	# Overhead Catwalk Span flying above Laser Gantry (X = 141.6 .. 145.0, Y = 3.2), anchored at ends
	_create_solid_block("CargoGantryBridge", Vector3(3.4, 0.18, 1.9), Vector3(143.3, 3.11, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_catwalk_columns("CargoBridge", [141.6, 145.0], 0.0, 3.11, -1.85, -1.85)
	_spawn_chain_link_fence(Vector3(143.3, 3.20, -1.94), 3.3, 0.85)

	# Center Container (Y = 0..3.2) + Upper Stacked Container (Y = 3.2..5.8)
	_spawn_playable_container("CargoContainerMidLow", 147.7, 5.4, 0.0, 3.2, Color("#3f3328"))
	_spawn_playable_container("CargoContainerHigh", 147.45, 5.9, 3.2, 5.8, Color("#343e4f"))
	var c_high_w_landing := _create_pass_through_slab("CargoHighWestLanding", Vector3(1.4, 0.20, 1.9), Vector3(143.8, 5.70, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder_backing_frame("CargoHighWLadderFrame", 143.8, 3.20, 5.80, -1.65, -1.65)
	_create_visual_box("CargoHighWTie", Vector3(0.85, 0.16, 0.24), Vector3(144.15, 4.6, -1.65), PixelArtFactory.get_metal_material())
	_spawn_ladder(143.8, 3.20, 5.80, -1.05, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "UPPER STACK",
		"bracket_depth": 0.45,
		"pass_through_body": c_high_w_landing
	})

	# High Steel Crane Catwalk (Y = 5.8, X = 150.4 .. 156.0) supported on East Container & steel stanchions
	_create_solid_block("CargoHighCraneWalk", Vector3(5.6, 0.20, 1.9), Vector3(153.2, 5.70, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_catwalk_columns("CargoHighWalk", [150.5, 154.0, 156.0], 3.20, 5.70, -1.85, -1.85)
	_spawn_chain_link_fence(Vector3(153.2, 5.80, -1.94), 5.5, 0.85)
	var c_high_e_landing := _create_pass_through_slab("CargoHighEastLanding", Vector3(1.4, 0.20, 1.9), Vector3(156.7, 5.70, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder_backing_frame("CargoHighELadderFrame", 156.7, 3.20, 5.80, -1.65, -1.65)
	_create_visual_box("CargoHighETie", Vector3(0.85, 0.16, 0.24), Vector3(156.25, 4.6, -1.65), PixelArtFactory.get_metal_material())
	_spawn_ladder(156.7, 3.20, 5.80, -1.05, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "UPPER STACK",
		"bracket_depth": 0.45,
		"pass_through_body": c_high_e_landing
	})

	# East Container (X = 153.8 .. 158.7, Y = 3.2) + Grounded Street Descent Ladder (X = 159.4)
	_spawn_playable_container("CargoContainerEast", 156.25, 4.9, 0.0, 3.2, Color("#4f3325"))
	var c_east_landing := _create_pass_through_slab("CargoEastLanding", Vector3(1.4, 0.20, 1.9), Vector3(159.4, 3.10, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder_backing_frame("CargoEastLadderFrame", 159.4, 0.0, 3.20, -1.65, -1.65)
	_create_visual_box("CargoEastTie", Vector3(0.85, 0.16, 0.24), Vector3(158.95, 2.2, -1.65), PixelArtFactory.get_metal_material())
	_spawn_ladder(159.4, 0.0, 3.20, -1.05, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "CARGO CONTAINER",
		"bracket_depth": 0.45,
		"pass_through_body": c_east_landing
	})

	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(139.0, 3.20, -1.15), {
		"title": "Depot Manifest Terminal", "lore_id": "lore_yard"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(147.6, 5.80, -1.05), {
		"title": "High-Stack Crane Cache", "scrap": 24, "chips": 2, "stims": 1
	})

	# Cargo Yard Storm Drain (X = +152.0, past Laser Gantry at X = 142.5!)
	_spawn_ladder(152.0, UNDERGROUND_Y, 0.0, -0.95, {
		"style": Ladder3D.LadderStyle.SEWER_HATCH,
		"title": "STORM DRAIN",
		"is_shaft": true,
		"accent_color": Color("#4ecdc4"),
		"pass_through_body": _shaft_hatch_bodies.get(152, null)
	})

	# Hackable Laser Security Gantry & Searchlight (also controllable via Underground Junction Box!)
	_cargo_gate = _spawn_prop(InteractableProp.PropKind.HACKABLE_GATE, Vector3(142.5, 0.0, 0.0), {"ram_cost": 2})
	_cargo_searchlight = _spawn_prop(InteractableProp.PropKind.SEARCHLIGHT, Vector3(152.0, 5.1, -0.8), {"ram_cost": 1})

	# Patrolling Distinct Archetypes & Drones (kept clear of T-Mart door & Metro Terminal) + Cargo Caches
	_spawn_enforcer(Vector3(148.6, 0.0, -0.3), "heavy_trooper")
	_spawn_drone(Vector3(150.2, 2.5, -0.3))
	_spawn_enforcer(Vector3(155.5, 0.0, -0.3), "cyber_rifler")
	_spawn_drone(Vector3(159.5, 2.6, -0.3))
	_spawn_enforcer(Vector3(163.0, 0.0, -0.3), "blade_dasher")

	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(158.2, 0.0, -0.55), {
		"title": "Cargo Reactor Vault", "scrap": 22, "credits": 55, "chips": 1, "cells": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(161.4, 0.0, -0.70), {
		"title": "Cargo Fusion Vault", "scrap": 18, "credits": 45, "chips": 1, "stims": 1
	})


func _spawn_bunker_industrial_props() -> void:
	var prop_layout := [
		{"name": "Locker1", "x": 28.0, "px": 0.044, "z": -1.96},
		{"name": "Locker2", "x": 30.2, "px": 0.044, "z": -1.96},
		{"name": "Barrel1", "x": 40.5, "px": 0.036, "z": -1.85},
		{"name": "Barrel2", "x": 41.8, "px": 0.036, "z": -1.78},
		{"name": "Box3",    "x": 54.0, "px": 0.038, "z": -1.88},
		{"name": "Fire-extinguisher1", "x": 63.0, "px": 0.038, "z": -2.02},
		{"name": "Bench",   "x": 82.0, "px": 0.040, "z": -1.86},
		{"name": "Board1",  "x": 91.5, "px": 0.042, "z": -2.02},
		{"name": "Locker3", "x": 103.5, "px": 0.044, "z": -1.96},
		{"name": "Box6",    "x": 118.5, "px": 0.040, "z": -1.88},
		{"name": "Barrel4", "x": 146.0, "px": 0.036, "z": -1.84},
		{"name": "Board2",  "x": 160.5, "px": 0.042, "z": -2.02},
	]
	for p_i in range(prop_layout.size()):
		var pl: Dictionary = prop_layout[p_i]
		var tex := PixelArtFactory.get_industrial_object_texture(str(pl["name"]))
		if tex == null:
			continue
		var sp := Sprite3D.new()
		sp.name = "BunkerObj_%d_%s" % [p_i, str(pl["name"])]
		sp.texture = tex
		sp.pixel_size = float(pl["px"])
		sp.centered = true
		sp.offset = Vector2(0.0, float(tex.get_height()) * 0.5)
		sp.shaded = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.position = Vector3(float(pl["x"]), UNDERGROUND_Y, float(pl["z"]))
		_world_root.add_child(sp)

	var anim_layout := [
		{"key": "screen1",     "x": 72.5,  "px": 0.044, "y": UNDERGROUND_Y + 1.0, "z": -1.96},
		{"key": "transporter", "x": 96.0,  "px": 0.046, "y": UNDERGROUND_Y + 0.0, "z": -1.70},
		{"key": "screen2",     "x": 126.5, "px": 0.046, "y": UNDERGROUND_Y + 0.9, "z": -1.94},
	]
	for a_i in range(anim_layout.size()):
		var al: Dictionary = anim_layout[a_i]
		var sf := PixelArtFactory.get_industrial_anim_frames(str(al["key"]))
		if sf == null:
			continue
		var asp := AnimatedSprite3D.new()
		asp.name = "BunkerAnim_%s_%d" % [str(al["key"]), a_i]
		asp.sprite_frames = sf
		PixelArtFactory.safe_play(asp, "idle")
		asp.pixel_size = float(al["px"])
		asp.centered = true
		var ft: Texture2D = sf.get_frame_texture("idle", 0) if (sf.has_animation("idle") and sf.get_frame_count("idle") > 0) else null
		if ft != null:
			asp.offset = Vector2(0.0, float(ft.get_height()) * 0.5)
		PixelArtFactory.apply_harmonized_sprite_shader(asp, {"saturation_mult": 0.85, "cast_shadow": false})
		asp.position = Vector3(float(al["x"]), float(al["y"]), float(al["z"]))
		_world_root.add_child(asp)


func _spawn_bunker_ceiling_shaft(shaft_x: float) -> void:
	# Slatted overhead bunker grate + angled top-down volumetric steel-teal light shaft
	var metal_mat := PixelArtFactory.get_metal_material()
	for gi in range(5):
		var bar_x := shaft_x - 1.2 + float(gi) * 0.6
		_create_visual_box("BunkerGrateBar_%d_%d" % [int(shaft_x), gi], Vector3(0.14, 0.24, 3.8), Vector3(bar_x, -1.24, -0.35), metal_mat)

	var spot := SpotLight3D.new()
	spot.name = "BunkerShaftSpot_%d" % int(shaft_x)
	spot.light_color = Color("#74cce0")
	spot.light_energy = 5.4
	spot.light_volumetric_fog_energy = 1.65
	spot.spot_range = 10.5
	spot.spot_angle = 36.0
	spot.spot_attenuation = 1.15
	spot.position = Vector3(shaft_x - 0.65, -0.35, -0.55)
	spot.rotation_degrees = Vector3(-80.0, 0.0, 14.0)
	_world_root.add_child(spot)

	var beam_cyl := CylinderMesh.new()
	beam_cyl.top_radius = 0.72
	beam_cyl.bottom_radius = 2.05
	beam_cyl.height = 4.9
	beam_cyl.radial_segments = 16
	beam_cyl.rings = 1
	beam_cyl.cap_top = false
	beam_cyl.cap_bottom = false
	var beam := MeshInstance3D.new()
	beam.name = "BunkerShaftBeam_%d" % int(shaft_x)
	beam.mesh = beam_cyl
	beam.material_override = PixelArtFactory.create_volumetric_beam_material(Color("#76cde0"), 0.17, 1.05, 2.45, 2.15)
	beam.position = Vector3(shaft_x, -3.15, -0.55)
	beam.rotation_degrees = Vector3(0.0, 0.0, -14.0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_root.add_child(beam)


func _build_underground_sewers() -> void:
	# Biome 3 — Expanded Subterranean Industrial Bunker (X: +18 .. +166, floor Y = -5.5, Concrete034 PBR)
	var bunker_conc := PixelArtFactory.get_bunker_concrete_material()
	_create_solid_block("SewerFloor", Vector3(150.0, 0.8, 6.2), Vector3(92.0, UNDERGROUND_Y - 0.4, -0.3), bunker_conc)
	_create_solid_block("SewerEndWallW", Vector3(1.2, 5.8, 6.2), Vector3(17.4, -2.6, -0.3), bunker_conc)
	_create_solid_block("SewerEndWallE", Vector3(1.2, 5.8, 6.2), Vector3(166.6, -2.6, -0.3), bunker_conc)
	_create_visual_box("SewerBackWall", Vector3(150.0, 5.2, 1.0), Vector3(92.0, -3.0, -2.55), bunker_conc)

	# Concrete tunnel ceiling slabs segmented around the 3 ladder shafts (X=22, 68, 152) and 3 grate light shafts (X=48, 96, 126)
	var ceil_spans := [
		[18.0, 20.8],
		[23.2, 46.5],
		[49.5, 66.8],
		[69.2, 94.5],
		[97.5, 124.5],
		[127.5, 150.8],
		[153.2, 166.0],
	]
	for idx in range(ceil_spans.size()):
		var cx0 := float(ceil_spans[idx][0])
		var cx1 := float(ceil_spans[idx][1])
		_create_solid_block("SewerCeiling_%d" % idx, Vector3(cx1 - cx0, 0.36, 4.2), Vector3((cx0 + cx1) * 0.5, -1.24, -0.35), bunker_conc)

	for sx_shaft in [48.0, 96.0, 126.0]:
		_spawn_bunker_ceiling_shaft(sx_shaft)

	# Shallow reflective drainage water channel along the bunker floor
	var water_strip := _create_visual_box("SewerDrainageWater", Vector3(146.5, 0.02, 1.45), Vector3(92.0, UNDERGROUND_Y + 0.01, -0.45), PixelArtFactory.get_sewer_water_material())
	water_strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Concrete tunnel arch ribs every 6m + thick overhead industrial pipes
	var pipe_mat := StandardMaterial3D.new()
	pipe_mat.albedo_color = Color("#2e3a42")
	pipe_mat.roughness = 0.52
	pipe_mat.metallic = 0.55

	for ax in range(20, 166, 6):
		_create_visual_box("SewerArchCol_%d" % ax, Vector3(0.55, 4.3, 0.45), Vector3(float(ax), -3.35, -2.02), bunker_conc)
		_create_visual_box("SewerArchBeam_%d" % ax, Vector3(0.55, 0.42, 3.6), Vector3(float(ax), -1.48, -0.45), bunker_conc)

	_create_cylinder("SewerPipeMainA", 0.18, 147.0, Vector3(92.0, -1.86, -1.78), Vector3(0.0, 0.0, 90.0), pipe_mat)
	_create_cylinder("SewerPipeMainB", 0.13, 147.0, Vector3(92.0, -2.26, -1.86), Vector3(0.0, 0.0, 90.0), PixelArtFactory.get_crate_material())
	for fx in range(24, 164, 8):
		_create_visual_box("PipeFlange_%d" % fx, Vector3(0.16, 0.52, 0.50), Vector3(float(fx), -1.96, -1.80), PixelArtFactory.get_metal_material())

	_spawn_bunker_industrial_props()

	# Steel-teal & muted amber bulkhead maintenance lights + industrial ceiling work-lights along corridor
	var bulb_xs := [22.0, 32.0, 42.0, 56.0, 68.0, 82.0, 108.0, 118.0, 136.0, 152.0, 162.0]
	for i in range(bulb_xs.size()):
		var bx := float(bulb_xs[i])
		var is_amber := (i % 3 == 0)
		var l_col := Color("#b88246") if is_amber else Color("#3c8f92")
		var b_mat := _make_emissive_mat(l_col, l_col, 0.90)
		var cage := _create_visual_box("SewerBulkhead_%d" % i, Vector3(0.36, 0.14, 0.18), Vector3(bx, -2.65, -1.95), b_mat)
		cage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var l := OmniLight3D.new()
		l.light_color = l_col
		l.light_energy = 1.25
		l.omni_range = 9.0
		l.omni_attenuation = 0.95
		l.light_volumetric_fog_energy = 0.0
		l.shadow_enabled = false
		l.position = Vector3(bx, -2.75, -0.95)
		_world_root.add_child(l)

	var worklight_xs := [22.0, 30.0, 38.0, 46.0, 54.0, 62.0, 68.0, 76.0, 84.0, 92.0, 100.0, 108.0, 116.0, 124.0, 132.0, 140.0, 148.0, 152.0, 160.0]
	var metal_fixture_mat := PixelArtFactory.get_metal_material()
	for wi in range(worklight_xs.size()):
		var wx := float(worklight_xs[wi])
		var warm_tone := (wi % 2 == 0)
		var w_col := Color("#d9a464") if warm_tone else Color("#58b8c4")
		var housing := _create_visual_box("BunkerWorkLightHood_%d" % wi, Vector3(0.76, 0.10, 0.24), Vector3(wx, -1.44, -0.35), metal_fixture_mat)
		housing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var strip_mat := _make_emissive_mat(w_col.lightened(0.15), w_col, 0.95)
		var strip := _create_visual_box("BunkerWorkLightLens_%d" % wi, Vector3(0.64, 0.04, 0.16), Vector3(wx, -1.50, -0.35), strip_mat)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var wl := OmniLight3D.new()
		wl.name = "BunkerWorkLight_%d" % wi
		wl.light_color = w_col
		wl.light_energy = 1.45
		wl.omni_range = 9.5
		wl.omni_attenuation = 0.85
		wl.light_volumetric_fog_energy = 0.0
		wl.shadow_enabled = false
		wl.position = Vector3(wx, -1.85, -0.25)
		_world_root.add_child(wl)

	for dx in [29.0, 44.0, 60.0, 77.0, 96.0, 115.0, 134.0, 147.0, 160.0]:
		_spawn_sewer_drip(Vector3(dx, -1.95, -1.15))

	# Subterranean Loot Caches & Encrypted Relay Core Terminal (Act 1 Quest 2)
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(36.5, UNDERGROUND_Y, -1.05), {
		"title": "Bunker Maintenance Cache", "scrap": 18, "credits": 35, "chips": 1, "cells": 1
	})
	_spawn_prop(InteractableProp.PropKind.RELAY_CORE_TERMINAL, Vector3(61.5, UNDERGROUND_Y, -0.92), {
		"title": "Encrypted Relay Core"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(78.5, UNDERGROUND_Y, -1.05), {
		"title": "Sub-Metro Supply Locker", "scrap": 20, "credits": 45, "chips": 2, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(143.5, UNDERGROUND_Y, -1.05), {
		"title": "Culvert Reserve Vault", "scrap": 16, "credits": 40, "chips": 1, "cells": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(163.0, UNDERGROUND_Y, -1.05), {
		"title": "East Reactor Crate", "scrap": 24, "credits": 55, "chips": 2, "cells": 1
	})

	# Hackable Underground Relay Junction Box ([Q] HACK)
	var junction := _spawn_prop(InteractableProp.PropKind.JUNCTION_BOX, Vector3(138.5, UNDERGROUND_Y, -1.25), {
		"ram_cost": 1, "action_label": "HACK STREET RELAY"
	})
	if junction != null:
		junction.name = "UndergroundJunctionBox"
		junction.junction_hacked.connect(_on_underground_junction_hacked)

	# Heavy Bunker Patrols (kept well clear of X=22, 68, 152 ladder landings)
	_spawn_enforcer(Vector3(38.5, UNDERGROUND_Y, -0.3), "bat_brawler")
	_spawn_enforcer(Vector3(56.0, UNDERGROUND_Y, -0.3), "blade_dasher")
	_spawn_drone(Vector3(88.0, UNDERGROUND_Y + 1.7, -0.3))
	_spawn_enforcer(Vector3(114.0, UNDERGROUND_Y, -0.3), "cyber_rifler")
	_spawn_drone(Vector3(134.0, UNDERGROUND_Y + 1.7, -0.3))


func _on_underground_junction_hacked() -> void:
	if _cargo_gate != null and is_instance_valid(_cargo_gate):
		_cargo_gate.remote_disable()
	if _cargo_searchlight != null and is_instance_valid(_cargo_searchlight):
		_cargo_searchlight.remote_disable()
	GameState.push_notification("UNDERGROUND RELAY OVERRIDDEN — STREET LASER GANTRY & SEARCHLIGHT DISABLED ABOVE!")


func _spawn_sewer_drip(pos: Vector3) -> void:
	var drip := GPUParticles3D.new()
	drip.name = "SewerDrip"
	drip.amount = 6
	drip.lifetime = 1.25
	drip.emitting = (DisplayServer.get_name() != "headless")
	drip.visible = (DisplayServer.get_name() != "headless")
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.18, 0.04, 0.12)
	proc.direction = Vector3(0.0, -1.0, 0.0)
	proc.spread = 3.0
	proc.initial_velocity_min = 0.6
	proc.initial_velocity_max = 1.2
	proc.gravity = Vector3(0.0, -6.5, 0.0)
	drip.process_material = proc

	var drop_mesh := CylinderMesh.new()
	drop_mesh.top_radius = 0.008
	drop_mesh.bottom_radius = 0.015
	drop_mesh.height = 0.14
	drop_mesh.radial_segments = 6
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_color = Color(0.55, 0.82, 0.85, 0.42)
	drop_mesh.material = dmat
	drip.draw_pass_1 = drop_mesh
	drip.position = pos
	drip.add_to_group("rain_emitters")
	_world_root.add_child(drip)
	_bunker_drip_emitters.append(drip)


func _build_clinic_interior() -> void:
	# Isolated Interior Pocket at Y = -22.0 (Dr. Mara's Night Market Clinic / Tech Lounge)
	_create_solid_block("ClinicFloor", Vector3(14.0, 0.8, 6.4), Vector3(60.0, CLINIC_INTERIOR_Y - 0.4, -0.3), PixelArtFactory.get_clinic_tile_material())
	_create_solid_block("ClinicCeiling", Vector3(14.0, 0.6, 6.4), Vector3(60.0, CLINIC_INTERIOR_Y + 5.3, -0.3), PixelArtFactory.get_metal_material())
	_create_solid_block("ClinicWallL", Vector3(1.0, 6.0, 6.4), Vector3(53.5, CLINIC_INTERIOR_Y + 2.5, -0.3), PixelArtFactory.get_concrete_material())
	_create_solid_block("ClinicWallR", Vector3(1.0, 6.0, 6.4), Vector3(66.5, CLINIC_INTERIOR_Y + 2.5, -0.3), PixelArtFactory.get_concrete_material())

	# Wide interior back wall so street skyline/rain never peeks in from any angle or zoom preset
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color("#18212b")
	wall_mat.roughness = 0.72
	_create_visual_box("ClinicBackWall", Vector3(30.0, 12.0, 1.0), Vector3(60.0, CLINIC_INTERIOR_Y + 3.0, -2.55), wall_mat)

	var clinic_bounds := StaticBody3D.new()
	clinic_bounds.name = "ClinicDepthBounds"
	clinic_bounds.collision_layer = 32
	clinic_bounds.collision_mask = 0
	_world_root.add_child(clinic_bounds)
	_add_collider_box(clinic_bounds, Vector3(14.0, 6.0, 0.4), Vector3(60.0, CLINIC_INTERIOR_Y + 2.5, -2.05))
	_add_collider_box(clinic_bounds, Vector3(14.0, 6.0, 0.4), Vector3(60.0, CLINIC_INTERIOR_Y + 2.5, 2.45))

	# Warm tungsten overhead lamp + subtle muted cyan monitor glow
	var lamp_mat := _make_emissive_mat(Color("#ffd7a3"), Color("#ffb870"), 1.35)
	_create_visual_box("ClinicLampShade", Vector3(1.4, 0.12, 0.45), Vector3(60.0, CLINIC_INTERIOR_Y + 4.45, -0.6), PixelArtFactory.get_metal_material())
	_create_visual_box("ClinicLampBulb", Vector3(1.2, 0.06, 0.30), Vector3(60.0, CLINIC_INTERIOR_Y + 4.38, -0.6), lamp_mat)
	var warm_lamp := OmniLight3D.new()
	warm_lamp.light_color = Color("#ffb870")
	warm_lamp.light_energy = 1.65
	warm_lamp.omni_range = 8.5
	warm_lamp.light_volumetric_fog_energy = 0.0
	warm_lamp.position = Vector3(60.0, CLINIC_INTERIOR_Y + 4.1, -0.45)
	_world_root.add_child(warm_lamp)

	var mon_frames := PixelArtFactory.get_prop_frames("monitor_face")
	if mon_frames != null:
		var mon := AnimatedSprite3D.new()
		mon.name = "ClinicDiagScreen"
		mon.sprite_frames = mon_frames
		PixelArtFactory.safe_play(mon, "idle")
		mon.pixel_size = 0.032
		mon.shaded = false
		mon.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		mon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mon.position = Vector3(61.5, CLINIC_INTERIOR_Y + 2.2, -1.92)
		_world_root.add_child(mon)

	var cyan_glow := OmniLight3D.new()
	cyan_glow.light_color = Color("#4ecdc4")
	cyan_glow.light_energy = 0.95
	cyan_glow.omni_range = 4.8
	cyan_glow.light_volumetric_fog_energy = 0.0
	cyan_glow.position = Vector3(61.5, CLINIC_INTERIOR_Y + 2.0, -1.1)
	_world_root.add_child(cyan_glow)

	# Examination Rig, Stacked Shelves & Workbench Clutter
	_create_visual_box("ClinicExamBase", Vector3(2.1, 0.55, 0.95), Vector3(60.2, CLINIC_INTERIOR_Y + 0.275, -1.35), PixelArtFactory.get_metal_material())
	var pad_mat := StandardMaterial3D.new()
	pad_mat.albedo_color = Color("#24333d")
	pad_mat.roughness = 0.55
	_create_visual_box("ClinicExamPad", Vector3(2.25, 0.16, 1.02), Vector3(60.2, CLINIC_INTERIOR_Y + 0.62, -1.35), pad_mat)
	_create_visual_box("ClinicExamArm", Vector3(0.14, 1.85, 0.14), Vector3(59.3, CLINIC_INTERIOR_Y + 1.55, -1.65), PixelArtFactory.get_metal_material())
	_create_visual_box("ClinicExamHead", Vector3(0.95, 0.12, 0.40), Vector3(59.9, CLINIC_INTERIOR_Y + 2.42, -1.45), PixelArtFactory.get_crate_material())

	for sx in [57.0, 64.8]:
		_create_visual_box("ClinicShelfL_%d" % int(sx), Vector3(0.08, 2.2, 0.55), Vector3(sx - 0.65, CLINIC_INTERIOR_Y + 1.1, -1.78), PixelArtFactory.get_metal_material())
		_create_visual_box("ClinicShelfR_%d" % int(sx), Vector3(0.08, 2.2, 0.55), Vector3(sx + 0.65, CLINIC_INTERIOR_Y + 1.1, -1.78), PixelArtFactory.get_metal_material())
		for sy in [0.65, 1.35, 2.05]:
			_create_visual_box("ClinicShelfBoard_%d_%d" % [int(sx), int(sy * 10)], Vector3(1.38, 0.06, 0.54), Vector3(sx, CLINIC_INTERIOR_Y + sy, -1.78), PixelArtFactory.get_crate_material())
			_create_visual_box("ClinicCanister_%d_%d" % [int(sx), int(sy * 10)], Vector3(0.24, 0.28, 0.24), Vector3(sx - 0.25, CLINIC_INTERIOR_Y + sy + 0.17, -1.76), _make_emissive_mat(Color("#2a5458"), Color("#3ea8a2"), 0.30))

	for clx in [56.6, 63.6]:
		var side_fill := OmniLight3D.new()
		side_fill.light_color = Color("#ffcf94")
		side_fill.light_energy = 0.85
		side_fill.omni_range = 5.6
		side_fill.light_volumetric_fog_energy = 0.0
		side_fill.position = Vector3(clx, CLINIC_INTERIOR_Y + 2.6, -0.35)
		_world_root.add_child(side_fill)

	_create_visual_box("ClinicWorkbench", Vector3(2.2, 0.85, 0.72), Vector3(62.8, CLINIC_INTERIOR_Y + 0.425, -1.68), PixelArtFactory.get_crate_material())
	_spawn_pack_sprite("ClinicCtrlBox", "ENVIRONMENT/props/control-box-1.png", Vector3(62.4, CLINIC_INTERIOR_Y + 1.25, -1.65), 0.028, true)

	# Dr. Mara inside Clinic until Ripperdoc Rig is constructed on Rooftop
	if not GameState.stations.get("ripperdoc_rig", false):
		_market_mara_node = _spawn_npc("mara", "Dr. Mara", "Ripperdoc", Vector3(61.8, CLINIC_INTERIOR_Y, -1.05), {"flip_h": true})

	# Clinic Stash Crate, Lore Terminal & Left Exit Doorway ([E] EXIT TO STREET)
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(58.2, CLINIC_INTERIOR_Y, -1.20), {
		"title": "Clinic Supply Stash", "scrap": 15, "chips": 1, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(63.8, CLINIC_INTERIOR_Y, -1.20), {
		"title": "Clinic Patient Log", "lore_id": "lore_clinic"
	})

	var exit_portal := _spawn_prop(InteractableProp.PropKind.DOOR_PORTAL, Vector3(55.1, CLINIC_INTERIOR_Y, -1.45), {
		"title": "EXIT TO STREET",
		"target_pos": Vector3(CLINIC_STREET_X, 0.0, -0.95),
		"enter_interior": false,
		"accent_color": Color("#ffb057")
	})
	exit_portal.name = "ClinicExitPortal"
	exit_portal.portal_requested.connect(func(tp: Vector3, enter_int: bool) -> void: portal_requested.emit(tp, enter_int))


func _build_biome_4_tmart_interior() -> void:
	# Biome 4 — Large Playable Abandoned Mall / "T-MART" Multi-Story Interior (Y = -36.0, X = 122 .. 166)
	var floor_y := TMART_INTERIOR_Y
	var conc_mat := PixelArtFactory.get_tmart_floor_material()
	var dark_wall_mat := PixelArtFactory.get_bunker_concrete_material()
	var metal_mat := PixelArtFactory.get_metal_material()

	_create_solid_block("TMartFloor", Vector3(45.0, 0.8, 6.8), Vector3(144.0, floor_y - 0.4, -0.3), conc_mat)
	_create_solid_block("TMartWallL", Vector3(1.2, 12.5, 6.8), Vector3(121.6, floor_y + 5.8, -0.3), dark_wall_mat)
	_create_solid_block("TMartWallR", Vector3(1.2, 12.5, 6.8), Vector3(166.4, floor_y + 5.8, -0.3), dark_wall_mat)

	var back_backdrop := StandardMaterial3D.new()
	back_backdrop.albedo_color = Color("#121a24")
	back_backdrop.roughness = 0.84
	var mall_wall_mat := PixelArtFactory.get_concrete_material()
	_create_visual_box("TMartCavernBackdrop", Vector3(76.0, 22.0, 1.0), Vector3(144.0, floor_y + 6.5, -3.15), back_backdrop)
	_create_visual_box("TMartBackFacade", Vector3(44.4, 11.2, 0.8), Vector3(144.0, floor_y + 5.6, -2.55), mall_wall_mat)

	var tmart_bounds := StaticBody3D.new()
	tmart_bounds.name = "TMartDepthBounds"
	tmart_bounds.collision_layer = 32
	tmart_bounds.collision_mask = 0
	_world_root.add_child(tmart_bounds)
	_add_collider_box(tmart_bounds, Vector3(46.0, 14.0, 0.4), Vector3(144.0, floor_y + 6.0, -2.10))
	_add_collider_box(tmart_bounds, Vector3(46.0, 14.0, 0.4), Vector3(144.0, floor_y + 6.0, 2.55))

	# High Exposed Steel Roof Rafters & Skylight Openings (3 dusty moonlight shafts vs flickering warm bulbs)
	var roof_y := floor_y + 10.6
	for rx in [122.0, 127.0, 137.0, 149.0, 161.0]:
		var span_w := 5.0
		_create_solid_block("TMartRoofSlab_%d" % int(rx), Vector3(span_w, 0.55, 6.8), Vector3(rx + span_w * 0.5, roof_y, -0.3), dark_wall_mat)
	for ix in [124, 130, 136, 144, 150, 156, 162]:
		_create_visual_box("TMartRafterCol_%d" % ix, Vector3(0.42, 10.6, 0.42), Vector3(float(ix), floor_y + 5.3, -2.30), metal_mat)
		_create_visual_box("TMartRafterBeam_%d" % ix, Vector3(0.32, 0.48, 5.4), Vector3(float(ix), floor_y + 9.4, -0.4), metal_mat)
	_create_visual_box("TMartRidgeGirder", Vector3(44.4, 0.40, 0.40), Vector3(144.0, floor_y + 9.4, -1.6), metal_mat)

	for sx_sky in [132.0, 144.0, 156.0]:
		var sky_spot := SpotLight3D.new()
		sky_spot.name = "TMartSkylightSpot_%d" % int(sx_sky)
		sky_spot.light_color = Color("#94c8f2")
		sky_spot.light_energy = 11.5
		sky_spot.light_volumetric_fog_energy = 1.10
		sky_spot.spot_range = 21.0
		sky_spot.spot_angle = 44.0
		sky_spot.spot_attenuation = 0.95
		sky_spot.position = Vector3(sx_sky - 0.8, floor_y + 11.0, 0.2)
		sky_spot.rotation_degrees = Vector3(-84.0, 0.0, 8.0)
		_world_root.add_child(sky_spot)

		var shaft_cyl := CylinderMesh.new()
		shaft_cyl.top_radius = 1.15
		shaft_cyl.bottom_radius = 2.85
		shaft_cyl.height = 10.5
		shaft_cyl.radial_segments = 16
		shaft_cyl.rings = 1
		shaft_cyl.cap_top = false
		shaft_cyl.cap_bottom = false
		var shaft := MeshInstance3D.new()
		shaft.name = "TMartSkylightShaft_%d" % int(sx_sky)
		shaft.mesh = shaft_cyl
		shaft.material_override = PixelArtFactory.create_volumetric_beam_material(Color("#80b4e0"), 0.14, 0.95, 5.2, 2.2)
		shaft.position = Vector3(sx_sky, floor_y + 5.3, -0.55)
		shaft.rotation_degrees = Vector3(0.0, 0.0, -10.0)
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world_root.add_child(shaft)

	for lx_warm in [126.5, 134.5, 142.5, 150.5, 160.5]:
		var em_warm := OmniLight3D.new()
		em_warm.light_color = Color("#ffab5e")
		em_warm.light_energy = 2.65
		em_warm.omni_range = 11.5
		em_warm.light_volumetric_fog_energy = 0.12
		em_warm.position = Vector3(lx_warm, floor_y + 3.6, 0.25)
		_world_root.add_child(em_warm)
		if int(lx_warm) % 2 == 1:
			_emergency_lights.append(em_warm)

	# Dedicated architectural pools illuminating CRT TV wall, Mezzanine Deck & Boss Atrium
	var crt_glow := OmniLight3D.new()
	crt_glow.light_color = Color("#6be8e0")
	crt_glow.light_energy = 2.4
	crt_glow.omni_range = 10.0
	crt_glow.light_volumetric_fog_energy = 0.0
	crt_glow.position = Vector3(140.0, floor_y + 2.2, 0.35)
	_world_root.add_child(crt_glow)

	var mezz_lamp := OmniLight3D.new()
	mezz_lamp.light_color = Color("#ffbf70")
	mezz_lamp.light_energy = 2.5
	mezz_lamp.omni_range = 11.0
	mezz_lamp.light_volumetric_fog_energy = 0.0
	mezz_lamp.position = Vector3(141.5, floor_y + 6.4, 0.20)
	_world_root.add_child(mezz_lamp)

	var boss_spot := SpotLight3D.new()
	boss_spot.name = "TMartBossArenaSpot"
	boss_spot.light_color = Color("#a8d8ff")
	boss_spot.light_energy = 12.0
	boss_spot.light_volumetric_fog_energy = 0.85
	boss_spot.spot_range = 18.0
	boss_spot.spot_angle = 48.0
	boss_spot.position = Vector3(157.5, floor_y + 9.4, 0.85)
	boss_spot.rotation_degrees = Vector3(-82.0, 0.0, 0.0)
	_world_root.add_child(boss_spot)

	var boss_fill := OmniLight3D.new()
	boss_fill.light_color = Color("#ffae66")
	boss_fill.light_energy = 2.35
	boss_fill.omni_range = 11.5
	boss_fill.light_volumetric_fog_energy = 0.0
	boss_fill.position = Vector3(157.5, floor_y + 3.0, 0.95)
	_world_root.add_child(boss_fill)

	# 2nd-Story Playable Steel Mezzanine Deck (X = 133.5 .. 149.0, Y = floor_y + 3.6)
	var mezz_top := floor_y + 3.6
	_register_elevated_zone(Vector3(141.25, mezz_top, -1.05), Vector3(16.0, 2.2, 2.5))
	_create_solid_block("TMartMezzanineDeck", Vector3(14.5, 0.24, 2.1), Vector3(141.75, mezz_top - 0.12, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_catwalk_columns("TMartMezzCol", [135.0, 148.0], floor_y, mezz_top - 0.12, -1.88, -2.55)
	_spawn_chain_link_fence(Vector3(141.75, mezz_top, -1.96), 14.3, 0.92)
	var mezz_landing := _create_pass_through_slab("TMartMezzLanding", Vector3(1.5, 0.24, 2.1), Vector3(133.6, mezz_top - 0.12, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder_backing_frame("TMartMezzLadderFrame", 133.6, floor_y, mezz_top, -1.72, -2.55)
	_spawn_ladder(133.6, floor_y, mezz_top, -1.05, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "MEZZANINE DECK",
		"bracket_depth": 0.45,
		"pass_through_body": mezz_landing
	})

	# Gritty Neo-Noir Recessed Flickering CRT Monitor Bank (X = 136.8 .. 143.2) & Dark Weathered Industrial Shelving
	var dark_chassis := StandardMaterial3D.new()
	dark_chassis.albedo_color = Color("#181f27")
	dark_chassis.roughness = 0.72
	dark_chassis.metallic = 0.42
	var shelf_mat := PixelArtFactory.get_metal_material()
	var dead_glass := StandardMaterial3D.new()
	dead_glass.albedo_color = Color("#0c1218")
	dead_glass.roughness = 0.18
	dead_glass.metallic = 0.35

	_create_visual_box("TMartCRTFrame", Vector3(6.8, 3.1, 0.68), Vector3(140.0, floor_y + 1.55, -2.28), dark_chassis)
	var crt_dim_cols := [Color("#2e666b"), Color("#544032"), Color("#2c4a5e"), Color("#385952")]
	for row_tv in range(3):
		for col_tv in range(5):
			var tvx := 137.4 + float(col_tv) * 1.30
			var tvy := floor_y + 0.68 + float(row_tv) * 0.88
			var tv_c: Color = crt_dim_cols[(row_tv * 5 + col_tv) % crt_dim_cols.size()]
			var tv_lit := ((row_tv * 3 + col_tv) % 5 == 0 or (row_tv == 1 and col_tv == 2))
			var casing := _create_visual_box("CRTCase_%d_%d" % [row_tv, col_tv], Vector3(1.08, 0.72, 0.46), Vector3(tvx, tvy, -2.06), dark_chassis)
			casing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bezel_lip := _create_visual_box("CRTBezel_%d_%d" % [row_tv, col_tv], Vector3(0.94, 0.58, 0.08), Vector3(tvx, tvy, -1.84), shelf_mat)
			bezel_lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var scr_mat: StandardMaterial3D = dead_glass
			if tv_lit:
				scr_mat = _make_emissive_mat(tv_c.darkened(0.45), tv_c, 0.24)
				_tmart_crt_mats.append(scr_mat)
			var scr := _create_visual_box("CRTScreen_%d_%d" % [row_tv, col_tv], Vector3(0.82, 0.46, 0.04), Vector3(tvx, tvy, -1.81), scr_mat)
			scr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Dark Weathered Industrial Warehouse Shelving Bays behind CHROME WARDEN (X = 146.0 .. 162.8)
	var crate_dark := PixelArtFactory.get_crate_material()
	for bay_idx in range(4):
		var bx := 147.2 + float(bay_idx) * 4.4
		for ux in [-1.75, 0.0, 1.75]:
			_create_visual_box("TMartShelfPost_%d_%d" % [bay_idx, int(ux * 10)], Vector3(0.12, 4.4, 0.65), Vector3(bx + ux, floor_y + 2.2, -2.18), dark_chassis)
		for sy in [0.95, 2.05, 3.15, 4.20]:
			_create_visual_box("TMartShelfDeck_%d_%d" % [bay_idx, int(sy * 10)], Vector3(3.62, 0.09, 0.70), Vector3(bx, floor_y + sy, -2.18), shelf_mat)
		# Dark weathered cargo cartons & recessed server modules on shelves
		_create_visual_box("TMartShelfCargoA_%d" % bay_idx, Vector3(0.92, 0.62, 0.54), Vector3(bx - 0.95, floor_y + 1.30, -2.14), crate_dark)
		_create_visual_box("TMartShelfCargoB_%d" % bay_idx, Vector3(0.76, 0.54, 0.52), Vector3(bx + 0.85, floor_y + 2.36, -2.14), dark_chassis)
		var mon_led := _make_emissive_mat(Color("#254f52"), Color("#3e8f94"), 0.28)
		_tmart_crt_mats.append(mon_led)
		_create_visual_box("TMartShelfMonitor_%d" % bay_idx, Vector3(0.68, 0.42, 0.36), Vector3(bx - 0.35, floor_y + 2.30, -2.12), dark_chassis)
		_create_visual_box("TMartShelfScreen_%d" % bay_idx, Vector3(0.54, 0.28, 0.04), Vector3(bx - 0.35, floor_y + 2.30, -1.93), mon_led)

	_spawn_weathered_sign("Sign_TMartBanner", "T-MART // LOGISTICS", Vector3(140.0, floor_y + 7.2, -2.35), Vector2(6.4, 1.25), Color("#c95a63"), Color("#0a141c"))
	_spawn_weathered_sign("Sign_TMartAisle", "SECTOR 04 // VAULT", Vector3(153.5, floor_y + 5.8, -2.35), Vector2(3.8, 0.85), Color("#469e9a"), Color("#0a141c"))
	_create_visual_box("TMartCheckoutCounter", Vector3(3.4, 1.0, 0.85), Vector3(129.8, floor_y + 0.5, -1.65), crate_dark)

	# Industrial props & loot / lore inside T-Mart
	for pl_i in range(4):
		var box_tex := PixelArtFactory.get_industrial_object_texture("Box%d" % ((pl_i % 6) + 1))
		if box_tex != null:
			var bsp := Sprite3D.new()
			bsp.name = "TMartCrateProp_%d" % pl_i
			bsp.texture = box_tex
			bsp.pixel_size = 0.042
			bsp.centered = true
			bsp.offset = Vector2(0.0, float(box_tex.get_height()) * 0.5)
			bsp.shaded = true
			bsp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
			bsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			bsp.position = Vector3(131.5 + float(pl_i) * 6.8, floor_y, -1.85)
			_world_root.add_child(bsp)

	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(135.4, floor_y, -1.25), {
		"title": "T-Mart Security Terminal", "lore_id": "lore_tmart"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(146.8, mezz_top, -1.05), {
		"title": "Mezzanine Vault Crate", "scrap": 28, "chips": 2, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(163.2, floor_y, -1.15), {
		"title": "Backroom Tech Stash", "scrap": 32, "chips": 2, "cells": 1
	})

	# Exit Portal back to Cargo Yard street (X = 125.2)
	var tmart_exit := _spawn_prop(InteractableProp.PropKind.DOOR_PORTAL, Vector3(125.2, floor_y, -1.45), {
		"title": "EXIT TO CARGO YARD",
		"target_pos": Vector3(TMART_STREET_X, 0.0, -0.95),
		"enter_interior": false,
		"accent_color": Color("#ffb057")
	})
	tmart_exit.name = "TMartExitPortal"
	tmart_exit.portal_requested.connect(func(tp: Vector3, enter_int: bool) -> void: portal_requested.emit(tp, enter_int))

	# Tactical Atrium Guards + BOSS 2: Cyber-Enforcer Mech Boss
	_spawn_enforcer(Vector3(136.5, floor_y, -0.3), "skater_dasher")
	_spawn_enforcer(Vector3(145.5, floor_y, -0.3), "cyber_rifler")
	_spawn_enforcer(Vector3(142.0, mezz_top, -0.95), "blade_dasher")
	_spawn_boss(Vector3(157.8, floor_y, -0.25), "cyber_enforcer")


func _spawn_ladder(world_x: float, bottom_y: float, top_y: float, climb_z: float, opts: Dictionary = {}) -> Ladder3D:
	var lad := LADDER_SCRIPT.new() as Ladder3D
	_props_root.add_child(lad)
	lad.setup_ladder(world_x, bottom_y, top_y, climb_z, opts)
	return lad


func _create_pass_through_slab(node_name: String, sz: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	_world_root.add_child(body)
	_add_collider_box(body, sz, Vector3.ZERO)
	_create_visual_box(node_name + "Mesh", sz, Vector3.ZERO, mat, body)
	return body


func _spawn_playable_container(node_name: String, center_x: float, width_x: float, base_y: float, top_y: float, tint: Color) -> void:
	var h := maxf(1.0, top_y - base_y)
	var mat := PixelArtFactory.create_corrugated_container_material(tint)
	var rib_mat := PixelArtFactory.get_metal_material()

	# Solid roof deck spanning playable Z-band (-1.95 .. -0.15)
	_create_solid_block(node_name + "TopDeck", Vector3(width_x, 0.20, 1.9), Vector3(center_x, top_y - 0.10, -1.05), mat)
	# Container wall body tucked along Z = -1.70 so street combat lane (Z = -0.3) stays passable below
	_create_visual_box(node_name + "Body", Vector3(width_x, h - 0.20, 1.35), Vector3(center_x, base_y + (h - 0.20) * 0.5, -1.72), mat)
	var rib_count := maxi(3, int(floor(width_x / 1.1)))
	for i in range(rib_count):
		var rx := center_x - width_x * 0.42 + float(i) * (width_x * 0.84 / float(maxi(1, rib_count - 1)))
		_create_visual_box(node_name + "Rib_%d" % i, Vector3(0.12, h - 0.32, 1.40), Vector3(rx, base_y + (h - 0.20) * 0.5, -1.72), rib_mat)


func _build_district_5_boss_plaza() -> void:
	# Dramatic Open Transit Boss Plaza & East Perimeter (X: 165..220) — ZERO occluding pillars/walls in front of camera (Z > -1.0)!
	_spawn_receding_alley_gap("PlazaGapW", 165.0, 171.0, -2.48, -20.0, false)
	_spawn_hanging_lantern_wire("LanternSpan_Plaza", Vector3(168.0, 5.45, -7.8), -82.0, 1.25)
	_build_facade_with_bays("PlazaBackWall", 171.0, 194.5, 7.6, -2.45, PixelArtFactory.get_concrete_material(), PixelArtFactory.get_metal_material(), [
		{"kind": "window", "x": 175.0, "w": 3.00, "y0": 0.90, "y1": 2.45, "tint": Color("#ffbe6b"), "props": "office"},
		{"kind": "shutter", "x": 182.5, "w": 3.05, "h": 2.55},
		{"kind": "shutter", "x": 190.5, "w": 4.20, "h": 3.20},
	], [
		{"x": 175.0, "w": 2.10, "y0": 4.45, "y1": 5.80, "lit": true, "tint": Color("#ffbe6b")},
		{"x": 182.0, "w": 2.10, "y0": 4.45, "y1": 5.80, "lit": true, "tint": Color("#5cd6e6")},
		{"x": 189.5, "w": 2.30, "y0": 4.75, "y1": 6.00, "lit": true, "tint": Color("#ff9b4a")},
	], {"depth": 6.8, "roof_style": "tank"})

	# Extended East Security Courtyard (X: 194.5 .. 220.0)
	_spawn_receding_alley_gap("PlazaGapE", 194.5, 203.0, -2.48, -20.0, true)
	_build_facade_with_bays("PlazaEastBlock", 203.0, 219.5, 6.8, -2.45, PixelArtFactory.get_corrugated_material(), PixelArtFactory.get_concrete_material(), [
		{"kind": "shutter", "x": 207.5, "w": 2.80, "h": 2.50},
		{"kind": "window", "x": 214.0, "w": 2.60, "y0": 0.95, "y1": 2.40, "tint": Color("#ff9b4a"), "props": "office"},
	], [
		{"x": 207.5, "w": 2.00, "y0": 4.20, "y1": 5.40, "lit": true, "tint": Color("#5cd6e6")},
	], {"depth": 6.4, "roof_style": "tank"})

	# Overpass steel support piers & cantilevered canopies kept strictly behind Z <= -1.2 (never occluding METRO plaza!)
	for ox in [168.0, 178.0, 188.0, 199.0, 211.0]:
		_create_visual_box("PlazaArchCol_%d" % int(ox), Vector3(0.75, 8.2, 0.75), Vector3(ox, 4.1, -2.35), PixelArtFactory.get_metal_material())
		_create_visual_box("PlazaCantilever_%d" % int(ox), Vector3(0.75, 0.58, 1.45), Vector3(ox, 7.85, -1.95), PixelArtFactory.get_metal_material())

	_spawn_industrial_streetlamp(Vector3(172.2, 0.08, -2.18), Color("#ff6870"))
	_spawn_industrial_streetlamp(Vector3(182.8, 0.08, -2.18), Color("#ffaa4c"))
	_spawn_industrial_streetlamp(Vector3(192.6, 0.08, -2.18), Color("#4ecdc4"))
	_spawn_industrial_streetlamp(Vector3(208.0, 0.08, -2.18), Color("#ffaa4c"))
	_spawn_industrial_streetlamp(Vector3(217.5, 0.08, -2.18), Color("#ff6870"))
	_spawn_catenary_cable(Vector3(172.2, 5.45, -2.18), Vector3(182.8, 5.45, -2.18), 0.56)
	_spawn_catenary_cable(Vector3(182.8, 5.45, -2.18), Vector3(192.6, 5.45, -2.18), 0.52)
	_spawn_catenary_cable(Vector3(192.6, 5.45, -2.18), Vector3(208.0, 5.45, -2.18), 0.58)

	_spawn_vending_machine(Vector3(167.6, 0.0, -2.22), Color("#308f8a"))
	_spawn_clutter_prop("Clutter_FuseBox", Vector3(171.5, 0.0, -2.32))
	_spawn_clutter_prop("Clutter_Bollard", Vector3(179.0, 0.0, -1.25))
	_spawn_clutter_prop("Clutter_Bollard", Vector3(187.0, 0.0, -1.25))
	_spawn_clutter_prop("Clutter_Bollard", Vector3(202.0, 0.0, -1.25))
	_spawn_burning_drum(Vector3(170.6, 0.0, 1.85))
	_spawn_burning_drum(Vector3(203.5, 0.0, -1.85))
	_spawn_steam_vent(Vector3(175.0, 0.10, -2.45), "alley_vent")
	_spawn_steam_vent(Vector3(186.5, 0.10, -2.45), "sewer_grate")
	_spawn_steam_vent(Vector3(210.0, 0.10, -2.45), "sewer_grate")

	# Grand Illuminated METRO LINE 04 Station Entrance recessed cleanly on the north Plaza wall (Z <= -1.4)
	var gate_glow_mat := _make_emissive_mat(Color("#4ecdc4"), Color("#4ecdc4"), 1.25)
	_create_visual_box("MetroHeaderStrip", Vector3(5.2, 0.22, 0.24), Vector3(190.5, 3.55, -2.28), gate_glow_mat)
	var gate_red_mat := _make_emissive_mat(Color("#e04553"), Color("#e04553"), 1.15)
	_metro_lock_bars.append(gate_red_mat)
	_create_visual_box("MetroLockBar", Vector3(4.6, 0.16, 0.20), Vector3(190.5, 2.25, -2.28), gate_red_mat)
	_spawn_weathered_sign("Sign_Metro", "METRO", Vector3(190.5, 4.15, -2.34), Vector2(2.6, 0.76), Color("#4ecdc4"), Color("#0a151c"), "Z")
	_spawn_projecting_blade_sign("Sign_MetroBlade", ["CYBER_A", "NIGHT_A"], "METRO", Vector3(186.2, 5.10, -2.32), Color("#4ecdc4"), Color("#08141a"))
	_spawn_striped_awning("MetroStationAwning", 5.6, Vector3(190.5, 3.25, -1.85), Color("#183c4a"), Color("#b8dce0"), 1.10)

	# Low open steel perimeter turnstile barrier at extended eastern street limit X=219.8 (height 0.95m, zero camera blockage!)
	_create_visual_box("PlazaEastBarrierRail", Vector3(0.14, 0.95, 3.4), Vector3(219.8, 0.475, -0.55), PixelArtFactory.get_metal_material())
	_create_visual_box("PlazaEastBarrierTop", Vector3(0.22, 0.10, 3.5), Vector3(219.8, 0.96, -0.55), PixelArtFactory.get_crate_material())

	var plaza_spot := SpotLight3D.new()
	plaza_spot.light_color = Color("#88d4ff")
	plaza_spot.light_energy = 4.6
	plaza_spot.light_volumetric_fog_energy = 0.85
	plaza_spot.spot_range = 16.0
	plaza_spot.spot_angle = 52.0
	plaza_spot.position = Vector3(190.5, 6.8, -0.4)
	plaza_spot.rotation_degrees = Vector3(-72.0, 0.0, 0.0)
	_world_root.add_child(plaza_spot)

	var metro_spill := OmniLight3D.new()
	metro_spill.light_color = Color("#5ce8da")
	metro_spill.light_energy = 1.95
	metro_spill.omni_range = 9.0
	metro_spill.light_volumetric_fog_energy = 0.55
	metro_spill.position = Vector3(190.5, 2.4, -1.2)
	_world_root.add_child(metro_spill)

	# Boss 1 (Heavy Juggernaut Boss) + Support Drone + East Plaza Guards & Metro Terminal
	_spawn_boss(Vector3(181.5, 0.0, -0.2), "juggernaut")
	_spawn_drone(Vector3(185.5, 2.55, -0.25))
	_spawn_enforcer(Vector3(205.5, 0.0, -0.3), "heavy_trooper")
	_spawn_enforcer(Vector3(213.5, 0.0, -0.3), "blade_dasher")
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(216.0, 0.0, -0.85), {
		"title": "East Perimeter Strongbox", "scrap": 28, "chips": 2, "stims": 1
	})
	_spawn_metro_terminal("plaza", Vector3(189.8, 0.0, -1.35))


func _spawn_bounty_wave() -> void:
	# Replayable bounty wave across Cargo Yard & Boss Plaza
	var wave_num := GameState.bounty_wave_count
	var arch_list := ["heavy_trooper", "cyber_rifler", "blade_dasher", "skater_dasher"]
	var wave_xs := [147.0, 156.5, 174.5, 184.0]
	for wi in range(wave_xs.size()):
		_spawn_enforcer(Vector3(float(wave_xs[wi]), 0.0, -0.3), arch_list[wi % arch_list.size()])
	for d_x in [151.5, 179.0, 186.5]:
		_spawn_drone(Vector3(d_x, 2.55, -0.3))
	if GameState.boss_defeated:
		var bounty_boss := _spawn_boss(Vector3(141.5, 0.0, -0.2), "juggernaut")
		bounty_boss.boss_title = "BOUNTY JUGGERNAUT MK.%d" % (wave_num + 1)
	GameState.push_notification("BOUNTY WAVE #%d DEPLOYED IN CARGO YARD & BOSS PLAZA!" % wave_num)


func _build_parallax_megacity() -> void:
	# Layers 3 & 4 — Upgraded High-Detail Stepped Cyberpunk Megastructures (Z = -23.4 .. -68.0)
	# with architectural strip-windows, cantilevered decks, rooftop HVAC/cranes, blinking red
	# spire aviation beacons, vertical holographic cyber-billboards, and translucent mist bands.
	if _skyline_backdrop == null:
		_skyline_backdrop = SKYLINE_BACKDROP_SCRIPT.new()
	_skyline_backdrop.build_skyline_layers(_backdrop_root, {
		"x_min": -34.0,
		"x_max": SKY_SPAN_MAX + 12.0,
		"haze_color": Color("#16283c"),
		"mist_color": Color("#1a3148"),
		"seed_offset": 0,
		"include_smoke": true,
	})

	# Soft atmospheric vertical holographic sky pillars (Z = -66..-78) rendered with smooth volumetric gradient fade (ZERO hard bars)
	var pillar_specs := [
		{"x": -18.0, "z": -68.0, "col": Color("#46a8ad")},
		{"x": 28.0,  "z": -72.0, "col": Color("#e09848")},
		{"x": 76.0,  "z": -67.0, "col": Color("#d4535a")},
		{"x": 124.0, "z": -74.0, "col": Color("#46a8ad")},
		{"x": 168.0, "z": -70.0, "col": Color("#e09848")},
	]
	for pi in range(pillar_specs.size()):
		var ps: Dictionary = pillar_specs[pi]
		var beam_cyl := CylinderMesh.new()
		beam_cyl.top_radius = 1.8
		beam_cyl.bottom_radius = 0.65
		beam_cyl.height = 38.0
		beam_cyl.radial_segments = 16
		beam_cyl.rings = 1
		beam_cyl.cap_top = false
		beam_cyl.cap_bottom = false
		var pmesh := MeshInstance3D.new()
		pmesh.name = "DistantHoloPillar_%d" % pi
		pmesh.mesh = beam_cyl
		pmesh.material_override = PixelArtFactory.create_volumetric_beam_material(ps["col"] as Color, 0.085, 0.72, 19.0, 1.45)
		pmesh.rotation_degrees.x = 180.0
		pmesh.position = Vector3(float(ps["x"]), 22.0, float(ps["z"]))
		pmesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_root.add_child(pmesh)

	# Distant high-altitude hover-vehicles gliding past the monorail and arcologies
	var vehicle_paths := [
		"SPRITES/vehicles/v-red.png",
		"SPRITES/vehicles/v-police.png",
		"SPRITES/vehicles/v-yellow.png",
		"SPRITES/vehicles/v-truck.png"
	]
	for i in range(12):
		var vtex := PixelArtFactory.load_warped_texture(vehicle_paths[i % vehicle_paths.size()])
		if vtex == null:
			continue
		var dir := 1.0 if (i % 2 == 0) else -1.0
		var vsp := Sprite3D.new()
		vsp.name = "HoverVehicle_%d" % i
		vsp.texture = vtex
		vsp.pixel_size = 0.020
		vsp.shaded = false
		vsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		vsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		vsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vsp.flip_h = dir > 0.0
		vsp.modulate = Color(0.55, 0.70, 0.82, 1.0)
		vsp.position = Vector3(
			SKY_SPAN_MIN + float(i) * 23.0,
			15.0 + float((i * 3) % 6) * 1.45,
			-37.5 - float((i * 2) % 4) * 3.6
		)
		_backdrop_root.add_child(vsp)
		_hover_traffic.append({"node": vsp, "speed": dir * (3.6 + float(i % 4) * 1.2)})


func _build_foreground_curb_silhouettes() -> void:
	## Fix Pass A Layer 0 — FOREGROUND INTERACTIVE GOLDEN WHEAT & WILDFLOWERS (Z = +1.35 .. +4.10)
	## Dense Replaced-style swaying sunlit golden wheat stalks, wildflowers & weathered timber fence posts
	## brushing the bottom ~18-24% of the screen (Y strictly <= 0.98m so player, Kairo & footing stay 100% clear!).
	## Urban Sector 04 (X > -33.5) remains 100% clear!
	var fg_root := Node3D.new()
	fg_root.name = "OutskirtsForegroundWheat"
	_backdrop_root.add_child(fg_root)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1159901

	var fg_quad := Vector2(1.0, 1.0)
	var fg_buckets: Array = [[], [], [], []]
	var fg_wf_buckets: Array = [[], [], []]
	var fx := -161.5
	while fx <= -34.0:
		var in_heartland := (fx >= -130.0 and fx <= -44.0)
		var is_ridge := (fx < -130.0)
		var on_bridge := (fx >= -117.2 and fx <= -111.8)
		# Encroaching front-verge & boot-level tall slender wheat (Z = +0.55 .. +2.38, right across player's stride!)
		if not on_bridge:
			var near_n := 5 if in_heartland else 4
			for k in range(near_n):
				var wx := fx + rng.randf_range(-0.44, 0.44)
				var is_encroach := (k == 0 or (k == 1 and in_heartland)) and fx <= -38.0
				var wz := rng.randf_range(0.55, 1.32) if is_encroach else rng.randf_range(1.26, 2.40)
				var card_h := rng.randf_range(0.58, 0.88) if is_encroach else (rng.randf_range(0.76, 1.04) if in_heartland else rng.randf_range(0.62, 0.86))
				var card_w := rng.randf_range(0.80, 1.14) if is_encroach else rng.randf_range(0.90, 1.28)
				var ry := rng.randf_range(-34.0, 34.0) if (k % 2 == 0) else rng.randf_range(-54.0, 54.0)
				var xf := _make_grounded_card_transform(wx, wz, fg_quad, card_w, card_h, ry, rng.randf_range(-5.5, 5.5), rng.randf() < 0.5, 0.12)
				(fg_buckets[rng.randi_range(0, 3)] as Array).append(xf)

		# Closer camera-side foreground wheat band (Z = +2.40 .. +7.10, skipping narrow creek water channel!)
		var in_fg_creek := (absf(fx - _get_golden_creek_center_x(4.5)) < 2.2)
		if not in_fg_creek:
			var close_n := 7 if in_heartland else 5
			for _c in range(close_n):
				var wx2 := fx + rng.randf_range(-0.62, 0.62)
				var wz2 := rng.randf_range(2.40, 7.10)
				var far_fg := wz2 > 4.25
				var card_h2 := rng.randf_range(0.72, 0.94) if far_fg else (rng.randf_range(0.84, 1.04) if in_heartland else rng.randf_range(0.68, 0.90))
				var card_w2 := rng.randf_range(1.18, 1.65) if far_fg else rng.randf_range(0.98, 1.40)
				var xf2 := _make_grounded_card_transform(wx2, wz2, fg_quad, card_w2, card_h2, rng.randf_range(-20.0, 20.0), rng.randf_range(-5.5, 5.5), rng.randf() < 0.5, 0.12)
				(fg_buckets[rng.randi_range(0, 3)] as Array).append(xf2)

		# Continuous foreground roadside weeds, golden clover & wildflowers carpeting the lower verge
		if not on_bridge and rng.randf() < (0.94 if is_ridge else 0.80):
			for _wf_i in range(2):
				var fwx := fx + rng.randf_range(-0.50, 0.50)
				var fwz := rng.randf_range(0.72, 5.45)
				var fwh := rng.randf_range(0.46, 0.74)
				var fww := rng.randf_range(0.82, 1.24)
				var fxf := _make_grounded_card_transform(fwx, fwz, fg_quad, fww, fwh, rng.randf_range(-24.0, 24.0), 0.0, rng.randf() < 0.5, 0.12)
				(fg_wf_buckets[rng.randi_range(0, 2)] as Array).append(fxf)
		fx += 0.58 if in_heartland else 0.76

	# Mobile-only bottom foreground skirt (Z = +6.85 .. +10.45):
	# Mobile HUD hides the 4% bottom letterbox bar (and 21.6:9 phones + sprint/wide pullback expose
	# Z > +7.10), so extend the exact same golden wheat & wildflower carpet to the bottom screen edge
	# with ZERO change to PC Desktop!
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	var is_mobile_farm := mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform"))
	if is_mobile_farm:
		var m_rng := RandomNumberGenerator.new()
		m_rng.seed = 1159907
		var mfx := -161.5
		while mfx <= -34.0:
			var in_hl := (mfx >= -130.0 and mfx <= -44.0)
			var in_creek_near := (absf(mfx - _get_golden_creek_center_x(8.2)) < 2.2)
			if not in_creek_near:
				var skirt_n := 5 if in_hl else 4
				for _si in range(skirt_n):
					var swx := mfx + m_rng.randf_range(-0.62, 0.62)
					var swz := m_rng.randf_range(6.85, 10.45)
					var sc_h := m_rng.randf_range(0.64, 0.88)
					var sc_w := m_rng.randf_range(1.22, 1.72)
					var sxf := _make_grounded_card_transform(swx, swz, fg_quad, sc_w, sc_h, m_rng.randf_range(-18.0, 18.0), m_rng.randf_range(-5.0, 5.0), m_rng.randf() < 0.5, 0.12)
					(fg_buckets[m_rng.randi_range(0, 3)] as Array).append(sxf)
				if m_rng.randf() < 0.75:
					var fwx_m := mfx + m_rng.randf_range(-0.55, 0.55)
					var fwz_m := m_rng.randf_range(6.40, 9.80)
					var fwxf_m := _make_grounded_card_transform(fwx_m, fwz_m, fg_quad, m_rng.randf_range(0.95, 1.38), m_rng.randf_range(0.48, 0.74), m_rng.randf_range(-22.0, 22.0), 0.0, m_rng.randf() < 0.5, 0.12)
					(fg_wf_buckets[m_rng.randi_range(0, 2)] as Array).append(fwxf_m)
			mfx += 0.66 if in_hl else 0.84

	for vi in range(4):
		var arr_fg: Array[Transform3D] = []
		for t in fg_buckets[vi]:
			arr_fg.append(t as Transform3D)
		_spawn_wheat_multimesh_batch(
			"FG_GoldenWheat_%d" % vi,
			fg_quad,
			PixelArtFactory.get_outskirts_wheat_material(vi, "fg"),
			arr_fg,
			fg_root
		)

	for wfi in range(3):
		var arr_fg_wf: Array[Transform3D] = []
		for t in fg_wf_buckets[wfi]:
			arr_fg_wf.append(t as Transform3D)
		_spawn_wheat_multimesh_batch(
			"FG_Wildflowers_%d" % wfi,
			fg_quad,
			PixelArtFactory.get_outskirts_wildflower_material(wfi, true),
			arr_fg_wf,
			fg_root
		)

	# Weathered timber foreground fence posts passing in front of the track (Z = +2.45, grounded at -0.12!)
	var fg_wood_mat := StandardMaterial3D.new()
	fg_wood_mat.albedo_color = Color("#3e2b1c")
	fg_wood_mat.roughness = 0.94
	for fpx in [-42.0, -56.0, -72.0, -84.0, -98.0, -112.0, -126.0, -142.0]:
		var ph := 0.78 + float(posmod(int(absf(fpx)), 3)) * 0.05
		var post := _create_visual_box("FG_FencePost_%d" % int(absf(fpx)), Vector3(0.11, ph, 0.11), Vector3(fpx, ph * 0.5 - 0.12, 2.45), fg_wood_mat, fg_root)
		post.rotation_degrees.z = float(posmod(int(absf(fpx)), 5) - 2) * 1.8
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _spawn_clinic_door_canopy(pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "ClinicDoorCanopy"
	root.position = pos
	_world_root.add_child(root)
	var metal_mat := PixelArtFactory.get_metal_material()
	var canopy_mat := StandardMaterial3D.new()
	canopy_mat.albedo_color = Color("#1d4540")
	canopy_mat.roughness = 0.65
	for sx in [-1.05, 1.05]:
		_create_visual_box("ClinicCanopyPost_%d" % int(sx * 10), Vector3(0.10, 2.25, 0.10), Vector3(sx, 1.125, 0.18), metal_mat, root)
	var roof := _create_visual_box("ClinicCanopyRoof", Vector3(2.35, 0.10, 0.72), Vector3(0.0, 2.25, 0.04), canopy_mat, root)
	roof.rotation_degrees.x = 12.0
	var light := OmniLight3D.new()
	light.light_color = Color("#f0cfa0")
	light.light_energy = 0.78
	light.omni_range = 4.2
	light.light_volumetric_fog_energy = 0.0
	light.position = Vector3(0.0, 1.92, 0.45)
	root.add_child(light)


func _spawn_market_stall(stall_name: String, pos: Vector3, awning_col: Color, trim_col: Color, has_counter: bool = true, roof_y: float = 2.65) -> void:
	var root := Node3D.new()
	root.name = stall_name
	root.position = pos
	_world_root.add_child(root)

	var awning_mat := StandardMaterial3D.new()
	awning_mat.albedo_color = awning_col.darkened(0.45)
	awning_mat.roughness = 0.68
	if has_counter:
		_create_visual_box("StallCounter", Vector3(4.2, 0.95, 0.85), Vector3(0.0, 0.48, 0.0), PixelArtFactory.get_crate_material(), root)
	_create_visual_box("StallPostL", Vector3(0.14, roof_y, 0.14), Vector3(-2.0, roof_y * 0.5, 0.20), PixelArtFactory.get_metal_material(), root)
	_create_visual_box("StallPostR", Vector3(0.14, roof_y, 0.14), Vector3(2.0, roof_y * 0.5, 0.20), PixelArtFactory.get_metal_material(), root)
	var roof := _create_visual_box("StallAwning", Vector3(4.5, 0.14, 0.92), Vector3(0.0, roof_y, 0.12), awning_mat, root)
	roof.rotation_degrees.x = 12.0

	var strip_mat := _make_emissive_mat(trim_col, trim_col, 0.85)
	_create_visual_box("StallNeonTrim", Vector3(4.2, 0.07, 0.07), Vector3(0.0, roof_y - 0.10, 0.58), strip_mat, root)

	var light := OmniLight3D.new()
	light.light_color = trim_col.lerp(Color("#ffd9a8"), 0.45)
	light.light_energy = 1.10
	light.omni_range = 5.0
	light.light_volumetric_fog_energy = 0.0
	light.position = Vector3(0.0, roof_y - 0.45, 0.72)
	root.add_child(light)


func _spawn_vending_machine(pos: Vector3, glow_col: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	_world_root.add_child(root)
	_create_visual_box("VendBody", Vector3(0.92, 1.92, 0.56), Vector3(0.0, 0.96, 0.0), PixelArtFactory.get_metal_material(), root)
	_create_visual_box("VendHeader", Vector3(0.76, 0.16, 0.06), Vector3(0.0, 1.80, 0.28), PixelArtFactory.create_weathered_sign_material("DRINKS", glow_col, Color("#0c1218"), 64, 16, 0.52), root)
	var vend_quad := QuadMesh.new()
	vend_quad.size = Vector2(0.68, 1.04)
	var vend_scr := MeshInstance3D.new()
	vend_scr.name = "VendDisplayFront"
	vend_scr.mesh = vend_quad
	vend_scr.material_override = PixelArtFactory.get_vending_front_material(glow_col)
	vend_scr.position = Vector3(-0.04, 1.16, 0.295)
	vend_scr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(vend_scr)
	var vlight := OmniLight3D.new()
	vlight.light_color = glow_col
	vlight.light_energy = 0.72
	vlight.omni_range = 3.4
	vlight.light_volumetric_fog_energy = 0.0
	vlight.position = Vector3(0.0, 1.2, 0.7)
	root.add_child(vlight)


func _spawn_street_bench(pos: Vector3) -> void:
	var bench_part := PixelArtFactory.load_model_part("street_clutter_kit", "Clutter_MetalBench")
	if bench_part != null:
		bench_part.name = "StreetBenchGLB"
		bench_part.position = pos
		_world_root.add_child(bench_part)
		return
	var bench := Node3D.new()
	bench.position = pos
	_world_root.add_child(bench)
	_create_visual_box("BenchSeat", Vector3(1.55, 0.08, 0.44), Vector3(0.0, 0.42, 0.0), PixelArtFactory.get_crate_material(), bench)
	_create_visual_box("BenchBack", Vector3(1.55, 0.38, 0.07), Vector3(0.0, 0.68, -0.18), PixelArtFactory.get_crate_material(), bench)
	_create_visual_box("BenchLegL", Vector3(0.10, 0.42, 0.40), Vector3(-0.62, 0.21, 0.0), PixelArtFactory.get_metal_material(), bench)
	_create_visual_box("BenchLegR", Vector3(0.10, 0.42, 0.40), Vector3(0.62, 0.21, 0.0), PixelArtFactory.get_metal_material(), bench)


func _spawn_clutter_prop(part_name: String, pos: Vector3, rot_y_deg: float = 0.0, parent: Node = null) -> Node3D:
	var part := PixelArtFactory.load_model_part("street_clutter_kit", part_name)
	if part != null:
		part.position = pos
		part.rotation_degrees.y = rot_y_deg
		(parent if parent != null else _world_root).add_child(part)
		return part
	return null


func _spawn_gantry_arch_gears(arch_name: String, pos: Vector3, light_col: Color) -> void:
	var root := Node3D.new()
	root.name = arch_name
	root.position = pos
	_world_root.add_child(root)

	var gantry := PixelArtFactory.load_model_instance("gantry_arch_gears")
	if gantry != null:
		gantry.name = "GantryArchGearsGLB"
		root.add_child(gantry)

	for lz in [-0.95, 1.70]:
		var l := OmniLight3D.new()
		l.light_color = light_col
		l.light_energy = 1.65
		l.omni_range = 7.5
		l.light_volumetric_fog_energy = 0.0
		l.shadow_enabled = false
		l.position = Vector3(0.0, 4.95, lz)
		root.add_child(l)


func _spawn_hanging_lantern_wire(wire_name: String, center_pos: Vector3, rot_y_deg: float, scale_x: float = 1.0) -> void:
	var root := Node3D.new()
	root.name = wire_name
	root.position = center_pos
	root.rotation_degrees.y = rot_y_deg
	root.add_to_group("lantern_wires")
	_backdrop_root.add_child(root)

	var wire_glb := PixelArtFactory.load_model_instance("hanging_lantern_wire")
	if wire_glb != null:
		wire_glb.name = "HangingLanternWireGLB"
		wire_glb.scale = Vector3(scale_x, 1.0, 1.0)
		root.add_child(wire_glb)

	for lx in [-2.2 * scale_x, 0.0, 2.2 * scale_x]:
		var ol := OmniLight3D.new()
		ol.light_color = Color("#ff9d42")
		ol.light_energy = 1.25
		ol.omni_range = 6.2
		ol.light_volumetric_fog_energy = 0.0
		ol.shadow_enabled = false
		ol.position = Vector3(lx, -0.95, 0.0)
		root.add_child(ol)


func _spawn_trash_clutter(pos: Vector3) -> void:
	var bag_mat := StandardMaterial3D.new()
	bag_mat.albedo_color = Color("#151a22")
	bag_mat.roughness = 0.48
	_create_visual_box("TrashBagA", Vector3(0.42, 0.34, 0.36), pos + Vector3(-0.18, 0.17, 0.0), bag_mat)
	_create_visual_box("TrashBagB", Vector3(0.32, 0.26, 0.30), pos + Vector3(0.20, 0.13, 0.08), bag_mat)


func _spawn_shipping_container(pos: Vector3, tint: Color) -> void:
	var mat := PixelArtFactory.create_corrugated_container_material(tint)
	var rib_mat := PixelArtFactory.get_metal_material()
	_create_visual_box("ShippingContainer", Vector3(5.8, 2.35, 1.45), pos + Vector3(0.0, 1.175, 0.0), mat)
	for rx in [-2.2, -1.1, 0.0, 1.1, 2.2]:
		_create_visual_box("ContainerRib", Vector3(0.12, 2.15, 1.50), pos + Vector3(rx, 1.175, 0.0), rib_mat)


func _spawn_prop(kind: InteractableProp.PropKind, pos: Vector3, opts: Dictionary = {}) -> InteractableProp:
	if _menu_showcase_mode:
		# Spawn pure visual street props without interactive triggers, quest markers, or HUD prompts
		if kind == InteractableProp.PropKind.PUSH_CRATE:
			# Keep the hero foreground alley street clear around X=24.5 so wet asphalt SSR shines
			if absf(pos.x - 24.5) > 2.0:
				var dumpster := PixelArtFactory.load_model_instance("alley_dumpster")
				if dumpster != null:
					dumpster.name = "MenuShowcaseDumpster"
					dumpster.position = pos
					_props_root.add_child(dumpster)
		elif kind == InteractableProp.PropKind.LOOT_CRATE:
			var crate := PixelArtFactory.load_model_instance("loot_crate")
			if crate != null:
				crate.name = "MenuShowcaseCrate"
				crate.position = pos
				_props_root.add_child(crate)
		return null
	var prop := InteractableProp.new()
	_props_root.add_child(prop)
	prop.setup_prop(kind, pos, opts)
	return prop


func _spawn_metro_terminal(station_id: String, pos: Vector3) -> void:
	if _menu_showcase_mode:
		return
	var term := _spawn_prop(InteractableProp.PropKind.METRO_TERMINAL, pos, {"station_id": station_id})
	if term != null:
		term.name = "MetroTerminal_" + station_id
		term.metro_requested.connect(func(sid: String) -> void: metro_requested.emit(sid))


func _spawn_npc(id_str: String, p_name: String, role: String, pos: Vector3, opts: Dictionary = {}) -> NPCContact:
	if _menu_showcase_mode:
		return null
	var npc := NPC_CONTACT_SCRIPT.new()
	npc.name = "NPC_" + id_str
	_entities_root.add_child(npc)
	npc.setup_npc(id_str, p_name, role, pos, opts)
	npc.dialogue_requested.connect(func(target_npc: Node3D) -> void: npc_dialogue_requested.emit(target_npc))
	return npc


func _sanitize_enemy_spawn_pos(pos: Vector3) -> Vector3:
	if get_tree() == null:
		return pos
	var adjusted := pos
	for node in get_tree().get_nodes_in_group("named_npcs"):
		var npc := node as Node3D
		if npc == null or not is_instance_valid(npc):
			continue
		if absf(adjusted.y - npc.global_position.y) > 4.2:
			continue
		var dx := adjusted.x - npc.global_position.x
		var d_3d := adjusted.distance_to(npc.global_position)
		if d_3d <= 6.0 or absf(dx) <= 6.0:
			var push_dir := 1.0 if dx >= 0.0 else -1.0
			adjusted.x = npc.global_position.x + push_dir * 6.5
	return adjusted


func _spawn_enforcer(pos: Vector3, archetype: String = "bat_brawler") -> EnemyEnforcer:
	if _menu_showcase_mode:
		return null
	var safe_pos := _sanitize_enemy_spawn_pos(pos)
	var enf := ENEMY_ENFORCER_SCRIPT.new()
	enf.enemy_archetype = archetype
	enf.position = safe_pos
	_entities_root.add_child(enf)
	return enf


func _spawn_boss(pos: Vector3, variant: String = "juggernaut") -> EnemyBoss:
	if _menu_showcase_mode:
		return null
	var safe_pos := _sanitize_enemy_spawn_pos(pos)
	var boss := ENEMY_BOSS_SCRIPT.new()
	boss.boss_variant = variant
	boss.name = "SectorJuggernautBoss" if variant == "juggernaut" else "TMartCyberBoss"
	boss.position = safe_pos
	_entities_root.add_child(boss)
	return boss


func _spawn_drone(pos: Vector3) -> EnemyDrone:
	if _menu_showcase_mode:
		return null
	var safe_pos := _sanitize_enemy_spawn_pos(pos)
	var drone := ENEMY_DRONE_SCRIPT.new()
	drone.position = safe_pos
	_entities_root.add_child(drone)
	return drone


func _on_companion_recruited_changed(companion_id: String, recruited: bool) -> void:
	if companion_id != "kairo":
		return
	if recruited and _kairo_recruit_npc != null and is_instance_valid(_kairo_recruit_npc):
		_kairo_recruit_npc.queue_free()
		_kairo_recruit_npc = null


func _relocate_mara_to_rooftop(world_pos: Vector3) -> void:
	if _rooftop_mara_node != null and is_instance_valid(_rooftop_mara_node):
		return
	if _market_mara_node != null and is_instance_valid(_market_mara_node):
		_market_mara_node.position = world_pos
		_market_mara_node.npc_role = "Rooftop Ripperdoc"
		var sp := _market_mara_node.get_node_or_null("AnimatedSprite3D") as AnimatedSprite3D
		if sp != null:
			sp.flip_h = false
		_rooftop_mara_node = _market_mara_node
		_market_mara_node = null
		if _rooftop_mara_node.has_method("_refresh_quest_marker"):
			_rooftop_mara_node.call("_refresh_quest_marker")
		return
	_rooftop_mara_node = _spawn_npc("mara", "Dr. Mara", "Rooftop Ripperdoc", world_pos, {"flip_h": false})


func _register_elevated_zone(center: Vector3, sz: Vector3) -> void:
	_elevated_clearances.append(AABB(center - sz * 0.5, sz))


func _has_overhead_obstruction(base_pos: Vector3) -> bool:
	var lamp_box := AABB(
		Vector3(base_pos.x - 1.05, base_pos.y + 0.45, base_pos.z - 0.38),
		Vector3(2.10, 5.15, 0.86)
	)
	for zone in _elevated_clearances:
		if zone.intersects(lamp_box):
			return true
	return false


func _spawn_wall_sconce(pos: Vector3, light_col: Color) -> void:
	var root := Node3D.new()
	root.name = "WallSconce"
	root.position = pos
	root.add_to_group("wall_sconces")
	_world_root.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	_create_visual_box("SconceBackplate", Vector3(0.18, 0.28, 0.08), Vector3(0.0, 0.0, 0.0), metal_mat, root)
	_create_visual_box("SconceArm", Vector3(0.10, 0.08, 0.28), Vector3(0.0, 0.06, 0.14), metal_mat, root)
	_create_cylinder("SconceHood", 0.14, 0.07, Vector3(0.0, 0.02, 0.26), Vector3.ZERO, metal_mat, root)
	var bulb := _create_visual_box("SconceBulb", Vector3(0.12, 0.10, 0.12), Vector3(0.0, -0.05, 0.26), _make_emissive_mat(light_col.lightened(0.25), light_col, 1.35), root)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var ol := OmniLight3D.new()
	ol.light_color = light_col
	ol.light_energy = 1.45
	ol.omni_range = 6.2
	ol.light_volumetric_fog_energy = 0.0
	ol.shadow_enabled = false
	ol.position = Vector3(0.0, -0.20, 0.42)
	root.add_child(ol)


func _spawn_catwalk_underlight(pos: Vector3, light_col: Color) -> void:
	var root := Node3D.new()
	root.name = "CatwalkUnderlight"
	root.position = pos
	root.add_to_group("catwalk_underlights")
	_world_root.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	_create_cylinder("UnderStem", 0.03, 0.14, Vector3(0.0, 0.07, 0.0), Vector3.ZERO, metal_mat, root)
	_create_visual_box("UnderCage", Vector3(0.44, 0.08, 0.18), Vector3(0.0, -0.02, 0.0), metal_mat, root)
	var bulb := _create_visual_box("UnderBulb", Vector3(0.36, 0.06, 0.12), Vector3(0.0, -0.07, 0.0), _make_emissive_mat(light_col.lightened(0.2), light_col, 1.25), root)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var ol := OmniLight3D.new()
	ol.light_color = light_col
	ol.light_energy = 1.55
	ol.omni_range = 6.8
	ol.light_volumetric_fog_energy = 0.0
	ol.shadow_enabled = false
	ol.position = Vector3(0.0, -0.28, 0.12)
	root.add_child(ol)


func _spawn_industrial_streetlamp(base_pos: Vector3, light_col: Color) -> void:
	if _has_overhead_obstruction(base_pos):
		push_warning("DistrictBuilder: Streetlamp at %s conflicted with elevated platform; converting to wall sconce." % str(base_pos))
		_spawn_wall_sconce(Vector3(base_pos.x, 2.25, base_pos.z - 0.12), light_col)
		return

	var root_lamp := Node3D.new()
	root_lamp.name = "Streetlamp_%d" % int(round(base_pos.x))
	root_lamp.position = base_pos
	root_lamp.add_to_group("streetlamps")
	_world_root.add_child(root_lamp)

	var lamp_aabb := AABB(
		Vector3(base_pos.x - 1.05, base_pos.y + 0.45, base_pos.z - 0.38),
		Vector3(2.10, 5.15, 0.86)
	)
	_streetlamp_records.append({"node": root_lamp, "pos": base_pos, "aabb": lamp_aabb})

	var lamp_model := PixelArtFactory.load_model_instance("streetlamp_double")
	if lamp_model != null:
		lamp_model.name = "StreetlampDoubleGLB"
		root_lamp.add_child(lamp_model)

	var heads: Array[float] = [-1.06, 1.06]
	for idx in range(heads.size()):
		var hx: float = heads[idx]
		var spot := SpotLight3D.new()
		spot.light_color = light_col
		spot.light_energy = 8.4 if _menu_showcase_mode else 7.8
		spot.light_volumetric_fog_energy = 0.85 if _menu_showcase_mode else 0.45
		spot.spot_range = 16.5
		spot.spot_angle = 62.0
		spot.spot_attenuation = 1.15
		spot.shadow_enabled = (idx == 0)
		spot.shadow_bias = 0.06
		spot.position = Vector3(hx, 5.26, 0.36)
		spot.rotation_degrees = Vector3(-80.0, 0.0, 0.0)
		root_lamp.add_child(spot)


func _spawn_burning_drum(pos: Vector3) -> void:
	var drum := Node3D.new()
	drum.position = pos
	_world_root.add_child(drum)

	var drum_model := PixelArtFactory.load_model_instance("oil_drum_fire")
	if drum_model != null:
		drum_model.name = "OilDrumFireGLB"
		drum.add_child(drum_model)

	var fl := OmniLight3D.new()
	fl.light_color = Color("#ff7a2f")
	fl.light_energy = 2.1
	fl.light_volumetric_fog_energy = 0.95
	fl.omni_range = 7.8
	fl.omni_attenuation = 1.3
	fl.position = Vector3(0.0, 1.25, 0.0)
	drum.add_child(fl)
	_fire_lights.append(fl)

	var embers := VfxFactory.create_fire_embers_particles()
	embers.position = Vector3(0.0, 0.96, 0.0)
	drum.add_child(embers)

	var smoke := VfxFactory.create_steam_particles("fire_smoke")
	smoke.position = Vector3(0.0, 1.08, 0.0)
	drum.add_child(smoke)


func _spawn_chain_link_fence(pos: Vector3, width: float, height: float) -> void:
	var fence := _create_visual_box("ChainFence", Vector3(width, height, 0.03), pos + Vector3(0, height * 0.5, 0), PixelArtFactory.get_fence_material())
	fence.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_cylinder("FencePostL", 0.045, height, pos + Vector3(-width * 0.5, height * 0.5, 0), Vector3.ZERO, PixelArtFactory.get_metal_material())
	_create_cylinder("FencePostR", 0.045, height, pos + Vector3(width * 0.5, height * 0.5, 0), Vector3.ZERO, PixelArtFactory.get_metal_material())


func _spawn_cyber_car(pos: Vector3, paint_col: Color) -> void:
	var car := Node3D.new()
	car.position = pos
	_world_root.add_child(car)

	var car_model := PixelArtFactory.load_model_instance("retro_car_80s")
	if car_model != null:
		car_model.name = "RetroCar80sGLB"
		_tint_car_paint(car_model, paint_col)
		car.add_child(car_model)

	var tail_glow := OmniLight3D.new()
	tail_glow.light_color = Color("#ff2838")
	tail_glow.light_energy = 0.95
	tail_glow.light_volumetric_fog_energy = 0.0
	tail_glow.omni_range = 3.6
	tail_glow.position = Vector3(-1.95, 0.65, 0.2)
	car.add_child(tail_glow)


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


func _spawn_catenary_cable(a: Vector3, b: Vector3, sag: float, parent: Node = null) -> void:
	var target_parent := parent if parent != null else _world_root
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#0c1017")
	mat.roughness = 0.9

	var segs := 6
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var p0 := a.lerp(b, t0) - Vector3(0.0, sin(t0 * PI) * sag, 0.0)
		var p1 := a.lerp(b, t1) - Vector3(0.0, sin(t1 * PI) * sag, 0.0)
		var diff := p1 - p0
		var len_seg := diff.length()
		if len_seg < 0.01:
			continue
		var mid := (p0 + p1) * 0.5
		var wire := _create_visual_box("CableSeg", Vector3(0.022, 0.022, len_seg + 0.01), mid, mat, target_parent)
		var dir := diff.normalized()
		var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
		wire.basis = Basis.looking_at(dir, up)
		wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _spawn_steam_vent(pos: Vector3, kind: String = "sewer_grate") -> void:
	if kind != "noodle_steam":
		_create_visual_box("SteamGrate", Vector3(0.75, 0.08, 0.55), pos + Vector3(0, 0.04, 0), PixelArtFactory.get_metal_material())
	var steam := VfxFactory.create_steam_particles(kind)
	steam.position = pos + Vector3(0.0, 0.16, 0.0)
	_world_root.add_child(steam)


func _spawn_tileset_panel(node_name: String, region: Rect2i, pos: Vector3, px_size: float) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.name = node_name
	sp.texture = PixelArtFactory.get_tileset_patch_texture(region)
	sp.pixel_size = px_size
	sp.shaded = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.position = pos
	_world_root.add_child(sp)
	return sp


func _spawn_pack_sprite(node_name: String, rel_path: String, pos: Vector3, px_size: float, is_shaded: bool) -> Sprite3D:
	var tex := PixelArtFactory.load_warped_texture(rel_path)
	var sp := Sprite3D.new()
	sp.name = node_name
	sp.texture = tex
	sp.pixel_size = px_size
	sp.shaded = is_shaded
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS if is_shaded else SpriteBase3D.ALPHA_CUT_DISCARD
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.position = pos
	_world_root.add_child(sp)
	return sp


func _spawn_animated_sign(prop_key: String, pos: Vector3, px_size: float) -> AnimatedSprite3D:
	var sf := PixelArtFactory.get_prop_frames(prop_key)
	var sp := AnimatedSprite3D.new()
	sp.name = "Sign_" + prop_key
	if sf != null:
		sp.sprite_frames = sf
		PixelArtFactory.safe_play(sp, "idle")
	sp.pixel_size = px_size
	sp.shaded = false
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.position = pos
	_world_root.add_child(sp)
	return sp


func _make_skyline_sprite(
	node_name: String,
	tex: Texture2D,
	pos: Vector3,
	px_size: float,
	tint: Color,
	use_alpha_cut: bool
) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.name = node_name
	sp.texture = tex
	sp.pixel_size = px_size
	sp.shaded = false
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD if use_alpha_cut else SpriteBase3D.ALPHA_CUT_DISABLED
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.modulate = tint
	sp.position = pos
	return sp


func _create_solid_block(node_name: String, sz: Vector3, pos: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	_world_root.add_child(body)

	_add_collider_box(body, sz, Vector3.ZERO)
	_create_visual_box(node_name + "Mesh", sz, Vector3.ZERO, mat, body)


func _add_collider_box(parent: Node3D, sz: Vector3, pos: Vector3) -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = sz
	col.shape = box
	col.position = pos
	parent.add_child(col)


func _create_visual_box(node_name: String, sz: Vector3, pos: Vector3, mat: Material, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	(parent if parent != null else _world_root).add_child(mi)
	return mi


func _create_cylinder(node_name: String, radius: float, height: float, pos: Vector3, rot_deg: Vector3, mat: Material, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 10
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	(parent if parent != null else _world_root).add_child(mi)
	return mi


func _make_emissive_mat(albedo: Color, emit: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.emission_enabled = true
	mat.emission = emit
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.7
	return mat


func _spawn_brace_beam(a: Vector3, b: Vector3, thickness: float, mat: Material, parent: Node = null) -> MeshInstance3D:
	var diff := b - a
	var length := maxf(0.05, diff.length())
	var mid := (a + b) * 0.5
	var mi := _create_visual_box("BraceBeam", Vector3(thickness, thickness, length), mid, mat, parent)
	var dir := diff.normalized()
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
	mi.basis = Basis.looking_at(dir, up)
	return mi


func _spawn_rooftop_shelter_booth() -> void:
	var shelter := Node3D.new()
	shelter.name = "RooftopShelterBooth"
	_world_root.add_child(shelter)

	var corr_mat := PixelArtFactory.get_corrugated_material()
	var metal_mat := PixelArtFactory.get_metal_material()
	var crate_mat := PixelArtFactory.get_crate_material()
	var dark_steel := StandardMaterial3D.new()
	dark_steel.albedo_color = Color("#161d26")
	dark_steel.roughness = 0.58
	dark_steel.metallic = 0.45

	# Back wall lower corrugated wainscot (X: -26.6 .. -12.6, Y: 4.0 .. 5.05, Z = -1.96)
	_create_visual_box("ShelterBackWainscot", Vector3(14.0, 1.05, 0.16), Vector3(-19.6, 4.525, -1.96), corr_mat, shelter)
	# Upper header fascia above window openings (Y: 6.30 .. 7.08)
	_create_visual_box("ShelterBackHeader", Vector3(14.0, 0.78, 0.16), Vector3(-19.6, 6.69, -1.96), corr_mat, shelter)
	# Solid back pillar bays flanking the two recessed skyline windows
	_create_visual_box("ShelterBackBayW", Vector3(4.0, 1.25, 0.16), Vector3(-24.6, 5.675, -1.96), corr_mat, shelter)
	_create_visual_box("ShelterBackBayM", Vector3(3.2, 1.25, 0.16), Vector3(-17.1, 5.675, -1.96), corr_mat, shelter)
	# Window steel frames, sills & vertical mullions framing view of 3D skyline
	for win_pair in [[-22.6, -18.7], [-15.5, -12.8]]:
		var wx0: float = float(win_pair[0])
		var wx1: float = float(win_pair[1])
		var wc := (wx0 + wx1) * 0.5
		var ww := wx1 - wx0
		_create_visual_box("ShelterWinSill", Vector3(ww + 0.18, 0.08, 0.28), Vector3(wc, 5.05, -1.92), metal_mat, shelter)
		_create_visual_box("ShelterWinHead", Vector3(ww + 0.18, 0.08, 0.28), Vector3(wc, 6.30, -1.92), metal_mat, shelter)
		_create_visual_box("ShelterWinMullion", Vector3(0.06, 1.22, 0.14), Vector3(wc, 5.675, -1.95), dark_steel, shelter)

	# West end framed doorway opening (X = -26.55) leading cleanly onto the Western Steel Stair Landing (Z = -1.92 .. -0.64)
	_create_visual_box("ShelterWestSideBackJamb", Vector3(0.18, 3.05, 0.22), Vector3(-26.55, 5.525, -1.92), corr_mat, shelter)
	_create_visual_box("ShelterWestSideFrontWall", Vector3(0.18, 3.05, 1.06), Vector3(-26.55, 5.525, -0.08), corr_mat, shelter)
	_create_visual_box("ShelterWestDoorHeader", Vector3(0.20, 0.72, 1.32), Vector3(-26.55, 6.69, -1.24), corr_mat, shelter)
	_create_visual_box("ShelterWestDoorTrimB", Vector3(0.22, 2.34, 0.08), Vector3(-26.55, 5.17, -1.80), dark_steel, shelter)
	_create_visual_box("ShelterWestDoorTrimF", Vector3(0.22, 2.34, 0.08), Vector3(-26.55, 5.17, -0.64), dark_steel, shelter)
	_create_visual_box("ShelterWestDoorTrimTop", Vector3(0.22, 0.09, 1.24), Vector3(-26.55, 6.32, -1.22), dark_steel, shelter)
	_create_visual_box("ShelterWestVent", Vector3(0.24, 0.52, 0.64), Vector3(-26.55, 5.85, -0.05), dark_steel, shelter)

	# Vertical steel I-beam columns + cantilevered roof rafters + diagonal knee-braces
	for col_x in [-26.45, -22.65, -18.65, -15.55, -12.70]:
		_create_visual_box("ShelterCol_%d" % int(col_x * 10), Vector3(0.22, 3.12, 0.22), Vector3(col_x, 5.56, -1.86), metal_mat, shelter)
		var rafter := _create_visual_box("ShelterRafter_%d" % int(col_x * 10), Vector3(0.18, 0.20, 2.75), Vector3(col_x, 6.96, -0.68), dark_steel, shelter)
		rafter.rotation_degrees.x = -5.0
		_spawn_brace_beam(Vector3(col_x, 5.95, -1.78), Vector3(col_x, 6.84, -0.75), 0.09, metal_mat, shelter)

	# Sloped corrugated steel roof overhang (X: -27.0 .. -12.3, Z: -2.15 .. +0.65) + rain gutter & downspout
	var roof := _create_visual_box("ShelterRoofSlab", Vector3(14.7, 0.14, 2.85), Vector3(-19.65, 7.08, -0.74), corr_mat, shelter)
	roof.rotation_degrees.x = -5.0
	_create_visual_box("ShelterRoofGutter", Vector3(14.7, 0.10, 0.12), Vector3(-19.65, 6.91, 0.68), dark_steel, shelter)
	_create_cylinder("ShelterDownspout", 0.055, 2.95, Vector3(-26.52, 5.45, 0.52), Vector3.ZERO, dark_steel, shelter)

	# Rooftop Satellite Dish + HVAC Exhaust Unit atop the shelter roof
	var dish_base := Vector3(-24.0, 7.16, -1.28)
	_create_cylinder("DishMast", 0.07, 0.85, dish_base + Vector3(0.0, 0.42, 0.0), Vector3.ZERO, metal_mat, shelter)
	_spawn_brace_beam(dish_base + Vector3(-0.35, 0.0, 0.25), dish_base + Vector3(0.0, 0.65, 0.0), 0.045, dark_steel, shelter)
	_spawn_brace_beam(dish_base + Vector3(0.35, 0.0, -0.25), dish_base + Vector3(0.0, 0.65, 0.0), 0.045, dark_steel, shelter)
	var dish := _create_cylinder("SatelliteDishBowl", 0.72, 0.14, dish_base + Vector3(0.10, 0.92, 0.08), Vector3(48.0, 0.0, -28.0), crate_mat, shelter)
	dish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_create_cylinder("DishFeedHorn", 0.04, 0.55, dish_base + Vector3(0.28, 1.15, 0.26), Vector3(48.0, 0.0, -28.0), dark_steel, shelter)

	_create_visual_box("ShelterRoofHVAC", Vector3(1.55, 0.72, 1.05), Vector3(-16.2, 7.45, -1.25), metal_mat, shelter)
	_create_visual_box("ShelterRoofVent", Vector3(0.75, 0.28, 0.72), Vector3(-16.2, 7.92, -1.25), dark_steel, shelter)

	# Unique weathered SAFEHOUSE 01 stencil signboard mounted on East shelter fascia
	_spawn_weathered_sign("Sign_Safehouse01", "SAFEHOUSE 01", Vector3(-14.3, 6.72, 0.68), Vector2(2.3, 0.48), Color("#ffaa4c"), Color("#0f1722"))


func _spawn_rooftop_monitor_desk(pos: Vector3) -> void:
	var desk := Node3D.new()
	desk.name = "RooftopMonitorDesk"
	desk.position = pos
	_world_root.add_child(desk)

	var metal_mat := PixelArtFactory.get_metal_material()
	var crate_mat := PixelArtFactory.get_crate_material()
	_create_visual_box("DeskTop", Vector3(1.65, 0.07, 0.58), Vector3(0.0, 0.76, 0.0), crate_mat, desk)
	for lx in [-0.74, 0.74]:
		_create_visual_box("DeskLeg_%d" % int(lx * 10), Vector3(0.08, 0.74, 0.50), Vector3(lx, 0.37, 0.0), metal_mat, desk)
	_create_visual_box("DeskTowerPC", Vector3(0.24, 0.46, 0.40), Vector3(0.56, 0.23, -0.04), metal_mat, desk)
	_create_visual_box("DeskCRTBezel", Vector3(0.52, 0.44, 0.34), Vector3(-0.22, 1.02, -0.06), metal_mat, desk)

	var mon_frames := PixelArtFactory.get_prop_frames("monitor_face")
	if mon_frames != null:
		var roof_mon := AnimatedSprite3D.new()
		roof_mon.name = "RoofMonitor"
		roof_mon.sprite_frames = mon_frames
		PixelArtFactory.safe_play(roof_mon, "idle")
		roof_mon.pixel_size = 0.022
		roof_mon.shaded = false
		roof_mon.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		roof_mon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		roof_mon.position = Vector3(-0.22, 1.03, 0.12)
		desk.add_child(roof_mon)

	var amber_scr := PixelArtFactory.create_recessed_window_interior_material(true, Color("#b8793b"), 2.1)
	_create_visual_box("DeskSubBezel", Vector3(0.40, 0.30, 0.05), Vector3(0.32, 0.96, -0.05), PixelArtFactory.get_metal_material(), desk)
	_create_visual_box("DeskSubMonitor", Vector3(0.34, 0.24, 0.02), Vector3(0.32, 0.96, -0.022), amber_scr, desk)
	var status_mat := _make_emissive_mat(Color("#44505c"), Color("#2c3844"), 0.25)
	_rooftop_monitor_mats.append(status_mat)
	_create_visual_box("DeskPowerStrip", Vector3(1.10, 0.06, 0.04), Vector3(0.0, 0.80, 0.27), status_mat, desk)
	var desk_lamp := OmniLight3D.new()
	desk_lamp.light_color = Color("#ffaa4c")
	desk_lamp.light_energy = 0.75
	desk_lamp.omni_range = 3.2
	desk_lamp.light_volumetric_fog_energy = 0.0
	desk_lamp.position = Vector3(0.0, 1.35, 0.35)
	desk.add_child(desk_lamp)
	_rooftop_monitor_lights.append(desk_lamp)


func _spawn_receding_alley_gap(gap_name: String, x_start: float, x_end: float, front_z: float, _back_z: float, has_car: bool) -> void:
	var root := Node3D.new()
	root.name = gap_name
	_world_root.add_child(root)

	var alley_end_z := -9.95
	var width := maxf(2.0, x_end - x_start)
	var cx := (x_start + x_end) * 0.5
	var depth := maxf(1.2, absf(alley_end_z - front_z))
	var cz := (front_z + alley_end_z) * 0.5

	# Low waist-high metal guardrail + bollards when front_z is near sidewalk (keeps clear panoramic view of background street!)
	if front_z > -3.0:
		_spawn_low_alley_rail(Vector3(cx, 0.0, front_z), width - 0.5)

	# Wet receding alley asphalt apron opening directly onto the Z=-10.0 Background Promenade
	var alley_floor := _create_visual_box(gap_name + "_Floor", Vector3(width + 0.8, 0.20, depth + 1.2), Vector3(cx, -0.10, cz), PixelArtFactory.get_bg_asphalt_material(), root)
	alley_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Flanking 3D side brick/concrete walls matching 6..7.5m foreground building depth (Z = -2.45 .. -9.75)
	var wall_depth := maxf(2.4, absf(-9.75 - front_z))
	var wall_cz := (front_z + -9.75) * 0.5
	_create_visual_box(gap_name + "_SideWallL", Vector3(0.75, 6.4, wall_depth), Vector3(x_start - 0.35, 3.2, wall_cz), PixelArtFactory.get_brick_material(), root)
	_create_visual_box(gap_name + "_SideWallR", Vector3(0.75, 6.4, wall_depth), Vector3(x_end + 0.35, 3.2, wall_cz), PixelArtFactory.get_concrete_material(), root)

	# Warm lit alley side windows, stacked AC units & vertical conduit pipes along receding alley walls
	var metal_mat := PixelArtFactory.get_metal_material()
	var crate_mat := PixelArtFactory.get_crate_material()
	var side_win_mat := PixelArtFactory.create_recessed_window_interior_material(true, Color("#ffbe6b"), x_start * 1.13, 0.62, 0.42, 0.35)
	_create_visual_box(gap_name + "_AlleyWinL", Vector3(0.08, 1.05, 1.30), Vector3(x_start + 0.05, 3.85, -6.2), side_win_mat, root)
	_create_visual_box(gap_name + "_AlleyWinR", Vector3(0.08, 1.05, 1.30), Vector3(x_end - 0.05, 3.85, -7.2), side_win_mat, root)
	for ac_y in [2.35, 3.55]:
		for ac_z in [-3.95, -7.85]:
			_create_visual_box(gap_name + "_ACL_%d_%d" % [int(ac_y * 10), abs(int(ac_z))], Vector3(0.45, 0.52, 0.72), Vector3(x_start + 0.22, ac_y, ac_z), metal_mat, root)
			_create_visual_box(gap_name + "_ACR_%d_%d" % [int(ac_y * 10), abs(int(ac_z))], Vector3(0.45, 0.52, 0.72), Vector3(x_end - 0.22, ac_y + 0.45, ac_z - 0.5), crate_mat, root)
	_create_cylinder(gap_name + "_PipeL", 0.08, 6.0, Vector3(x_start + 0.12, 3.0, -5.25), Vector3.ZERO, metal_mat, root)
	_create_cylinder(gap_name + "_PipeR", 0.08, 6.0, Vector3(x_end - 0.12, 3.0, -8.35), Vector3.ZERO, metal_mat, root)

	# Overhead alley cables & warm amber alley lamps illuminating wet receding asphalt
	_spawn_catenary_cable(Vector3(x_start + 0.12, 5.1, -4.6), Vector3(x_end - 0.12, 5.1, -4.6), 0.42)
	_spawn_catenary_cable(Vector3(x_start + 0.12, 5.2, -7.8), Vector3(x_end - 0.12, 5.2, -7.8), 0.38)
	var bulb_mat := _make_emissive_mat(Color("#ffd18a"), Color("#ffaa4c"), 0.95)
	_create_visual_box(gap_name + "_LampHead", Vector3(0.28, 0.14, 0.22), Vector3(x_start + 0.28, 4.15, -4.6), bulb_mat, root)
	var al := OmniLight3D.new()
	al.light_color = Color("#ffb35c")
	al.light_energy = 1.65
	al.omni_range = 8.4
	al.light_volumetric_fog_energy = 0.50
	al.shadow_enabled = false
	al.position = Vector3(cx, 3.75, -5.6)
	root.add_child(al)

	# Vertical hanging weathered sign tucked on side wall (never blocking background street sightline)
	var blade_specs := [
		{"txt": "BAR",   "col": Color("#d94854")},
		{"txt": "TECH",  "col": Color("#46a8ad")},
		{"txt": "RAMEN", "col": Color("#e89a42")},
		{"txt": "NOIR",  "col": Color("#e89a42")},
	]
	var bspec: Dictionary = blade_specs[absi(int(x_start)) % blade_specs.size()]
	_spawn_vertical_blade_sign(gap_name + "_Blade", str(bspec["txt"]), Vector3(x_end - 0.30, 4.15, -2.95), bspec["col"] as Color, root)

	if has_car:
		_spawn_cyber_car(Vector3(cx - 0.4, 0.10, front_z - 1.75), Color("#1b2430"))
	else:
		_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(x_start + 1.05, 0.0, front_z - 1.65), 12.0, root)


func _spawn_underpass_bridge_and_sunken_road() -> void:
	var bridge_root := Node3D.new()
	bridge_root.name = "SunkenUnderpassSet"
	_world_root.add_child(bridge_root)

	var conc_mat := PixelArtFactory.get_concrete_material()

	# Playable invisible flat walk collider (X = 44.5 .. 51.5, Y_top = 0.0, Z = -2.8 .. +3.5)
	var bridge_body := StaticBody3D.new()
	bridge_body.name = "UnderpassBridgeDeck"
	bridge_body.collision_layer = 1
	bridge_body.collision_mask = 0
	bridge_body.position = Vector3(48.0, -0.10, 0.35)
	bridge_root.add_child(bridge_body)
	_add_collider_box(bridge_body, Vector3(7.0, 0.20, 6.3), Vector3.ZERO)

	# Rich Blender open-grate steel bridge with beveled railings, structural I-beams & sagging cables underneath!
	var bridge_glb := PixelArtFactory.load_model_instance("grated_overpass_bridge")
	if bridge_glb != null:
		bridge_glb.name = "GratedOverpassBridgeGLB"
		bridge_glb.position = Vector3(48.0, 0.0, 0.0)
		bridge_root.add_child(bridge_glb)

	# Concrete bridge abutments & tunnel portal retaining walls framing sunken lower road (Y = -4, Z = -3.6..-10.0)
	_create_visual_box("SunkenPortalWallW", Vector3(2.2, 5.2, 6.6), Vector3(42.8, -1.9, -6.8), conc_mat, bridge_root)
	_create_visual_box("SunkenPortalWallE", Vector3(2.2, 5.2, 6.6), Vector3(53.2, -1.9, -6.8), conc_mat, bridge_root)
	_create_visual_box("SunkenBackRetainer", Vector3(14.0, 4.8, 1.0), Vector3(48.0, -2.1, -10.05), conc_mat, bridge_root)
	_create_visual_box("SunkenFrontRetainer", Vector3(7.6, 3.8, 0.7), Vector3(48.0, -2.1, -3.55), conc_mat, bridge_root)

	# Concrete tunnel portal frames on Background pit flank at X = 42.3 and 53.7
	for px_p in [42.3, 53.7]:
		_create_visual_box("BgPortalArch_%d" % int(px_p), Vector3(1.4, 3.6, 4.6), Vector3(px_p, 1.8, -6.8), conc_mat, bridge_root)
		_create_visual_box("BgPortalOpening_%d" % int(px_p), Vector3(1.5, 2.5, 3.2), Vector3(px_p, 1.25, -6.8), _make_emissive_mat(Color("#05070c"), Color("#05070c"), 0.0), bridge_root)

	# Sunken Lower Road at Y = -4.0, Z = -3.7 .. -9.9 (uses wet_asphalt shader + center concrete median)
	var sunken_road := _create_visual_box("SunkenLowerRoad", Vector3(13.5, 0.30, 6.2), Vector3(48.0, -4.15, -6.8), PixelArtFactory.get_bg_asphalt_material(), bridge_root)
	sunken_road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box("SunkenMedianBarrier", Vector3(12.2, 0.46, 0.36), Vector3(48.0, -3.77, -6.8), conc_mat, bridge_root)

	# Recessed amber sodium-vapor glow inside sunken underpass tunnel portals
	for px in [44.2, 51.8]:
		var t_lamp := OmniLight3D.new()
		t_lamp.light_color = Color("#ffaa4c")
		t_lamp.light_energy = 1.95
		t_lamp.omni_range = 9.0
		t_lamp.light_volumetric_fog_energy = 0.35
		t_lamp.position = Vector3(px, -2.1, -6.8)
		bridge_root.add_child(t_lamp)

	# Retro-cyberpunk cars with glowing headlights/taillights gliding beneath the open-grate overpass bridge (Y = -4.0)
	var lane_specs := [
		{"z": -5.3, "dir": 1.0,  "speed": 9.2,  "x0": 34.0, "paint": Color("#181e28"), "cab": false},
		{"z": -5.3, "dir": 1.0,  "speed": 9.2,  "x0": 48.0, "paint": Color("#a37524"), "cab": true},
		{"z": -8.3, "dir": -1.0, "speed": 10.6, "x0": 44.0, "paint": Color("#1d2b3b"), "cab": false},
		{"z": -8.3, "dir": -1.0, "speed": 10.6, "x0": 59.0, "paint": Color("#3c1b24"), "cab": false},
	]
	for idx in range(lane_specs.size()):
		var spec: Dictionary = lane_specs[idx]
		var dir_x := float(spec["dir"])
		var car := _create_traffic_car_node("SunkenCar_%d" % idx, Vector3(float(spec["x0"]), -3.95, float(spec["z"])), dir_x, spec["paint"] as Color, bool(spec["cab"]), false, bridge_root)
		_underpass_traffic.append({
			"node": car,
			"speed": dir_x * float(spec["speed"]),
			"loop_min": 32.0,
			"loop_max": 64.0,
			"vis_min": 43.2,
			"vis_max": 52.8
		})


func _spawn_noodle_cafe_awning(center_x: float, front_z: float) -> void:
	var cafe := Node3D.new()
	cafe.name = "RecessedNoodleCafe"
	cafe.position = Vector3(center_x, 0.0, front_z)
	_world_root.add_child(cafe)

	var metal_mat := PixelArtFactory.get_metal_material()
	var crate_mat := PixelArtFactory.get_crate_material()

	# Detailed Blender open-front street shop booth (tucked cleanly under MarketCatwalk Y=2.33, leaves alley open on east side!)
	var kiosk := PixelArtFactory.load_model_instance("shop_kiosk_detailed")
	if kiosk != null:
		kiosk.name = "ShopKioskDetailedGLB"
		kiosk.position = Vector3(-0.3, 0.0, -0.55)
		cafe.add_child(kiosk)

	for sx in [-1.3, -0.3, 0.7]:
		_create_cylinder("CafeStoolStem_%d" % int(sx * 10), 0.05, 0.56, Vector3(sx, 0.28, 0.28), Vector3.ZERO, metal_mat, cafe)
		_create_cylinder("CafeStoolSeat_%d" % int(sx * 10), 0.19, 0.07, Vector3(sx, 0.58, 0.28), Vector3.ZERO, crate_mat, cafe)

	var warm_spot := OmniLight3D.new()
	warm_spot.light_color = Color("#ffb357")
	warm_spot.light_energy = 2.35
	warm_spot.omni_range = 8.8
	warm_spot.light_volumetric_fog_energy = 0.6
	warm_spot.shadow_enabled = false
	warm_spot.position = Vector3(-0.2, 1.90, 0.56)
	cafe.add_child(warm_spot)

	# Rising soft wispy warm broth steam from the noodle counter
	_spawn_steam_vent(Vector3(center_x + 0.35, 0.98, front_z - 0.15), "noodle_steam")

	# Unique weathered RAMEN & TECH sign mounted cleanly on kiosk header under MarketCatwalk
	_spawn_weathered_sign("Sign_RamenTech", "RAMEN & TECH", Vector3(center_x - 0.3, 2.02, front_z + 0.18), Vector2(2.1, 0.40), Color("#ffaa4c"), Color("#16110c"))


func _spawn_weathered_sign(node_name: String, label: String, pos: Vector3, size_m: Vector2, accent: Color, bg: Color = Color("#0c141d"), facing_axis: String = "Z") -> Node3D:
	var sign_root := Node3D.new()
	sign_root.name = node_name
	sign_root.position = pos
	if facing_axis == "-X":
		sign_root.rotation_degrees.y = -90.0
	_world_root.add_child(sign_root)

	var cabinet := _create_visual_box("Cabinet", Vector3(size_m.x + 0.12, size_m.y + 0.12, 0.14), Vector3.ZERO, PixelArtFactory.get_metal_material(), sign_root)
	cabinet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Mounting strut back to wall
	var mount := _create_visual_box("MountStrut", Vector3(size_m.x * 0.72, 0.10, 0.22), Vector3(0.0, 0.0, -0.14), PixelArtFactory.get_metal_material(), sign_root)
	mount.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var face := MeshInstance3D.new()
	face.name = "SignFace"
	var qm := QuadMesh.new()
	qm.size = size_m
	face.mesh = qm
	face.material_override = PixelArtFactory.create_weathered_sign_material(label, accent, bg)
	face.position = Vector3(0.0, 0.0, 0.075)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign_root.add_child(face)
	return sign_root


func _spawn_ladder_backing_frame(frame_name: String, x_pos: float, bottom_y: float, top_y: float, z_back: float, wall_z: float) -> void:
	var h := maxf(0.5, top_y - bottom_y)
	var mid_y := (bottom_y + top_y) * 0.5
	var metal_mat := PixelArtFactory.get_metal_material()
	# Vertical twin steel ladder stanchions behind the rungs
	for sx in [-0.34, 0.34]:
		_create_visual_box(frame_name + "_Col_%d" % int(sx * 100), Vector3(0.14, h, 0.14), Vector3(x_pos + sx, mid_y, z_back), metal_mat)
	# Horizontal tie-back beams anchoring the ladder frame cleanly into the solid wall/container
	var tie_depth := absf(wall_z - z_back)
	if tie_depth > 0.08:
		var tie_z := (z_back + wall_z) * 0.5
		for ty in [bottom_y + 0.35, mid_y, top_y - 0.18]:
			_create_visual_box(frame_name + "_Tie_%d" % int(ty * 10), Vector3(0.72, 0.12, tie_depth), Vector3(x_pos, ty, tie_z), metal_mat)


func _spawn_catwalk_columns(prefix: String, xs: Array, bottom_y: float, top_y: float, z_pos: float, wall_z: float) -> void:
	var h := maxf(0.4, top_y - bottom_y)
	var mid_y := (bottom_y + top_y) * 0.5
	var metal_mat := PixelArtFactory.get_metal_material()
	var conc_mat := PixelArtFactory.get_concrete_material()
	var tie_depth := absf(wall_z - z_pos)
	var tie_z := (z_pos + wall_z) * 0.5

	for idx in range(xs.size()):
		var cx: float = float(xs[idx])
		_create_visual_box("%s_Col_%d" % [prefix, idx], Vector3(0.22, h, 0.22), Vector3(cx, mid_y, z_pos), metal_mat)
		if bottom_y <= 0.05:
			_create_visual_box("%s_Foot_%d" % [prefix, idx], Vector3(0.40, 0.18, 0.40), Vector3(cx, 0.09, z_pos), conc_mat)
		if tie_depth > 0.1:
			_create_visual_box("%s_Tie_%d" % [prefix, idx], Vector3(0.16, 0.16, tie_depth), Vector3(cx, top_y - 0.14, tie_z), metal_mat)


func _build_facade_with_bays(
	prefix: String,
	x_start: float,
	x_end: float,
	top_y: float,
	front_z: float,
	wall_mat: Material,
	cap_mat: Material,
	ground_bays: Array,
	upper_windows: Array,
	opts: Dictionary = {}
) -> void:
	var full_depth := clampf(float(opts.get("depth", 5.8)), 4.8, 7.6)
	var wall_depth := 1.4
	var wall_cz := front_z - wall_depth * 0.5
	var lower_top_y := 2.75

	# Sort ground bays left-to-right to carve true 3D recessed openings into lower facade
	var sorted_bays := ground_bays.duplicate()
	sorted_bays.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["x"]) < float(b["x"]))

	var cursor_x := x_start
	for bi in range(sorted_bays.size()):
		var bay: Dictionary = sorted_bays[bi]
		var bx := float(bay["x"])
		var bw := float(bay["w"])
		var bx0 := maxf(cursor_x, bx - bw * 0.5)
		var bx1 := minf(x_end, bx + bw * 0.5)
		if bx0 - cursor_x > 0.08:
			var pw := bx0 - cursor_x
			_create_visual_box("%s_Pier_%d" % [prefix, bi], Vector3(pw, lower_top_y, wall_depth), Vector3((cursor_x + bx0) * 0.5, lower_top_y * 0.5, wall_cz), wall_mat)

		var kind := str(bay.get("kind", "window"))
		if kind == "window":
			var y0 := float(bay.get("y0", 0.86))
			var y1 := float(bay.get("y1", 2.38))
			if y0 > 0.05:
				_create_visual_box("%s_Knee_%d" % [prefix, bi], Vector3(bx1 - bx0, y0, wall_depth), Vector3((bx0 + bx1) * 0.5, y0 * 0.5, wall_cz), wall_mat)
			if lower_top_y - y1 > 0.05:
				var uh := lower_top_y - y1
				_create_visual_box("%s_Lint_%d" % [prefix, bi], Vector3(bx1 - bx0, uh, wall_depth), Vector3((bx0 + bx1) * 0.5, y1 + uh * 0.5, wall_cz), wall_mat)
			_spawn_recessed_window_interior("%s_Win_%d" % [prefix, bi], Vector3((bx0 + bx1) * 0.5, y0, front_z), bx1 - bx0, y1 - y0, bay.get("tint", Color("#ffb35c")) as Color, str(bay.get("props", "shop")))
		elif kind == "door":
			var dh := float(bay.get("h", 2.35))
			if lower_top_y - dh > 0.05:
				var duh := lower_top_y - dh
				_create_visual_box("%s_DoorLint_%d" % [prefix, bi], Vector3(bx1 - bx0, duh, wall_depth), Vector3((bx0 + bx1) * 0.5, dh + duh * 0.5, wall_cz), wall_mat)
			_spawn_recessed_door_vestibule("%s_Door_%d" % [prefix, bi], Vector3((bx0 + bx1) * 0.5, 0.0, front_z), bx1 - bx0, dh, bay.get("tint", Color("#ffaa4c")) as Color)
		elif kind == "shutter":
			var sh := float(bay.get("h", 2.45))
			if lower_top_y - sh > 0.05:
				var suh := lower_top_y - sh
				_create_visual_box("%s_ShutLint_%d" % [prefix, bi], Vector3(bx1 - bx0, suh, wall_depth), Vector3((bx0 + bx1) * 0.5, sh + suh * 0.5, wall_cz), wall_mat)
			_spawn_recessed_shutter_bay("%s_Shut_%d" % [prefix, bi], Vector3((bx0 + bx1) * 0.5, 0.0, front_z), bx1 - bx0, sh)

		cursor_x = bx1

	if x_end - cursor_x > 0.08:
		_create_visual_box("%s_PierEnd" % prefix, Vector3(x_end - cursor_x, lower_top_y, wall_depth), Vector3((cursor_x + x_end) * 0.5, lower_top_y * 0.5, wall_cz), wall_mat)

	# Upper facade band (Y = lower_top_y .. top_y) carved cleanly around upper-story recessed windows
	if upper_windows.is_empty():
		var uh := top_y - lower_top_y
		_create_visual_box("%s_UpperSolid" % prefix, Vector3(x_end - x_start, uh, wall_depth), Vector3((x_start + x_end) * 0.5, lower_top_y + uh * 0.5, wall_cz), wall_mat)
	else:
		var sorted_up := upper_windows.duplicate()
		sorted_up.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["x"]) < float(b["x"]))
		var uy0 := float(sorted_up[0].get("y0", 4.2))
		var uy1 := float(sorted_up[0].get("y1", 5.45))
		if uy0 - lower_top_y > 0.05:
			var band_h := uy0 - lower_top_y
			_create_visual_box("%s_UpperBandLow" % prefix, Vector3(x_end - x_start, band_h, wall_depth), Vector3((x_start + x_end) * 0.5, lower_top_y + band_h * 0.5, wall_cz), wall_mat)
		if top_y - uy1 > 0.05:
			var top_band_h := top_y - uy1
			_create_visual_box("%s_UpperBandTop" % prefix, Vector3(x_end - x_start, top_band_h, wall_depth), Vector3((x_start + x_end) * 0.5, uy1 + top_band_h * 0.5, wall_cz), wall_mat)

		var u_cursor := x_start
		for ui in range(sorted_up.size()):
			var uwin: Dictionary = sorted_up[ui]
			var ux := float(uwin["x"])
			var uw := float(uwin["w"])
			var ux0 := maxf(u_cursor, ux - uw * 0.5)
			var ux1 := minf(x_end, ux + uw * 0.5)
			if ux0 - u_cursor > 0.08:
				_create_visual_box("%s_UpperPier_%d" % [prefix, ui], Vector3(ux0 - u_cursor, uy1 - uy0, wall_depth), Vector3((u_cursor + ux0) * 0.5, (uy0 + uy1) * 0.5, wall_cz), wall_mat)
			_spawn_recessed_upper_window("%s_UWin_%d" % [prefix, ui], Vector3((ux0 + ux1) * 0.5, uy0, front_z), ux1 - ux0, uy1 - uy0, bool(uwin.get("lit", false)), uwin.get("tint", Color("#d98b44")) as Color)
			u_cursor = ux1
		if x_end - u_cursor > 0.08:
			_create_visual_box("%s_UpperPierEnd" % prefix, Vector3(x_end - u_cursor, uy1 - uy0, wall_depth), Vector3((u_cursor + x_end) * 0.5, (uy0 + uy1) * 0.5, wall_cz), wall_mat)

	# True 3D Building Core behind front facade (full architectural volume, side returns, solid rooftop slab & parapet)
	var bldg_w := x_end - x_start
	var bldg_cx := (x_start + x_end) * 0.5
	var core_depth := full_depth - wall_depth
	var core_cz := (front_z - wall_depth) - core_depth * 0.5
	var roof_cz := front_z - full_depth * 0.5
	var core_box := _create_visual_box("%s_SolidCore" % prefix, Vector3(bldg_w, top_y, core_depth), Vector3(bldg_cx, top_y * 0.5, core_cz), wall_mat)
	core_box.set_meta("building_depth", full_depth)

	# Corner masonry pilasters & projecting horizontal floor-slab belt course for 3D shadow relief
	_create_visual_box("%s_PilasterL" % prefix, Vector3(0.24, top_y, 0.24), Vector3(x_start + 0.12, top_y * 0.5, front_z - 0.02), cap_mat)
	_create_visual_box("%s_PilasterR" % prefix, Vector3(0.24, top_y, 0.24), Vector3(x_end - 0.12, top_y * 0.5, front_z - 0.02), cap_mat)
	if top_y > 4.2:
		_create_visual_box("%s_BeltCourse" % prefix, Vector3(bldg_w + 0.14, 0.20, 0.18), Vector3(bldg_cx, lower_top_y + 0.04, front_z + 0.03), cap_mat)

	# Side-return architectural windows/AC boxes visible from recessed alleyways & elevated rooftops
	var skip_roof_props := bool(opts.get("skip_rooftop_props", false))
	if not skip_roof_props and top_y >= 4.9 and core_depth >= 3.2:
		for sx_side in [[x_start, -1.0, "L"], [x_end, 1.0, "R"]]:
			var sx := float(sx_side[0])
			var sdir := float(sx_side[1])
			var slbl := str(sx_side[2])
			var side_win_mat := PixelArtFactory.create_recessed_window_interior_material(true, Color("#ffbe6b"), sx * 1.41 + top_y, 0.56, 0.40, 0.35)
			_create_visual_box("%s_SideWin_%s" % [prefix, slbl], Vector3(0.08, 1.05, 1.25), Vector3(sx + sdir * 0.02, 3.85, front_z - 2.95), side_win_mat)
			_create_visual_box("%s_SideWinFrame_%s" % [prefix, slbl], Vector3(0.12, 1.16, 1.38), Vector3(sx + sdir * 0.01, 3.85, front_z - 2.95), cap_mat)
			_create_visual_box("%s_SideAC_%s" % [prefix, slbl], Vector3(0.32, 0.42, 0.58), Vector3(sx + sdir * 0.14, 3.65, front_z - 4.75), PixelArtFactory.get_metal_material())

	# Full-depth solid rooftop slab
	_create_visual_box("%s_RoofCap" % prefix, Vector3(bldg_w + 0.28, 0.28, full_depth + 0.26), Vector3(bldg_cx, top_y + 0.12, roof_cz + 0.02), cap_mat)
	_foreground_buildings.append({
		"name": prefix,
		"x_start": x_start,
		"x_end": x_end,
		"top_y": top_y,
		"front_z": front_z,
		"depth": full_depth,
	})

	if not skip_roof_props:
		var roof_top_y := top_y + 0.26
		var parapet_h := 0.46
		var parapet_y := roof_top_y + parapet_h * 0.5
		_create_visual_box("%s_ParapetF" % prefix, Vector3(bldg_w + 0.28, parapet_h, 0.22), Vector3(bldg_cx, parapet_y, front_z + 0.04), cap_mat)
		_create_visual_box("%s_ParapetB" % prefix, Vector3(bldg_w + 0.28, parapet_h, 0.22), Vector3(bldg_cx, parapet_y, front_z - full_depth - 0.02), cap_mat)
		_create_visual_box("%s_ParapetL" % prefix, Vector3(0.22, parapet_h, full_depth + 0.20), Vector3(x_start + 0.02, parapet_y, roof_cz + 0.01), cap_mat)
		_create_visual_box("%s_ParapetR" % prefix, Vector3(0.22, parapet_h, full_depth + 0.20), Vector3(x_end - 0.02, parapet_y, roof_cz + 0.01), cap_mat)
		_populate_building_rooftop(prefix, x_start, x_end, roof_top_y, front_z, full_depth, str(opts.get("roof_style", "ducts")), cap_mat)


func _spawn_recessed_window_interior(win_name: String, sill_pos: Vector3, width: float, height: float, tint: Color, props_kind: String) -> void:
	var root := Node3D.new()
	root.name = win_name
	root.position = sill_pos
	root.add_to_group("recessed_storefronts")
	_world_root.add_child(root)

	var depth := 1.08
	var room_mat := StandardMaterial3D.new()
	room_mat.albedo_color = Color("#080d14")
	room_mat.roughness = 0.90
	var shelf_mat := PixelArtFactory.get_metal_material()
	var prop_mat := PixelArtFactory.get_crate_material()
	var frame_mat := PixelArtFactory.get_metal_material()

	# Warm tungsten/amber (or jade clinic) 3D interior room box behind clean glass with shelves, stools & rich bottles
	var warm_interior := tint.lerp(Color("#ffbe6b"), 0.72) if props_kind != "clinic" else tint.lerp(Color("#6ef0c8"), 0.48)
	var back_shader_mat := PixelArtFactory.create_recessed_window_interior_material(true, warm_interior, sill_pos.x * 1.37, 0.90, 0.38, 0.32)
	_create_visual_box("BackWall", Vector3(width + 0.10, height + 0.10, 0.08), Vector3(0.0, height * 0.5, -depth), back_shader_mat, root)
	_create_visual_box("SideL", Vector3(0.08, height, depth), Vector3(-width * 0.5 + 0.04, height * 0.5, -depth * 0.5), room_mat, root)
	_create_visual_box("SideR", Vector3(0.08, height, depth), Vector3(width * 0.5 - 0.04, height * 0.5, -depth * 0.5), room_mat, root)
	_create_visual_box("Floor", Vector3(width, 0.08, depth), Vector3(0.0, 0.04, -depth * 0.5), room_mat, root)
	_create_visual_box("Ceiling", Vector3(width, 0.08, depth), Vector3(0.0, height - 0.04, -depth * 0.5), room_mat, root)

	# Interior counter, stools, shelving rack, bottles/steam-pots & arcade/monitor accents for 3D parallax
	_create_visual_box("IntCounter", Vector3(width * 0.68, 0.44, 0.34), Vector3(0.0, 0.22, -0.45), prop_mat, root)
	for stool_x in [-width * 0.18, width * 0.18]:
		_create_cylinder("IntStool_%d" % int((stool_x + 2.0) * 10.0), 0.11, 0.36, Vector3(stool_x, 0.18, -0.22), Vector3.ZERO, shelf_mat, root)
	_create_visual_box("IntShelfPostL", Vector3(0.05, height * 0.82, 0.22), Vector3(-width * 0.28, height * 0.41, -0.84), shelf_mat, root)
	_create_visual_box("IntShelfPostR", Vector3(0.05, height * 0.82, 0.22), Vector3(width * 0.28, height * 0.41, -0.84), shelf_mat, root)
	var bottle_amber := _make_emissive_mat(Color("#e89a42"), Color("#ffb866"), 0.52)
	var bottle_jade := _make_emissive_mat(Color("#4ca89c"), Color("#6ad4c4"), 0.45)
	for sy in [0.46, 0.92]:
		_create_visual_box("IntShelf_%d" % int(sy * 10), Vector3(width * 0.60, 0.04, 0.22), Vector3(0.0, sy, -0.84), shelf_mat, root)
		_create_visual_box("IntStockA_%d" % int(sy * 10), Vector3(0.22, 0.22, 0.16), Vector3(-width * 0.14, sy + 0.13, -0.82), prop_mat, root)
		_create_visual_box("IntStockB_%d" % int(sy * 10), Vector3(0.18, 0.26, 0.16), Vector3(width * 0.12, sy + 0.15, -0.82), bottle_amber, root)
		_create_cylinder("IntBottle_%d" % int(sy * 10), 0.045, 0.20, Vector3(-width * 0.01, sy + 0.12, -0.80), Vector3.ZERO, bottle_jade, root)

	if props_kind == "clinic":
		var jar_mat := PixelArtFactory.create_recessed_window_interior_material(true, Color("#5ce8c4"), sill_pos.x + 1.1, 0.88)
		_create_visual_box("ClinicJar", Vector3(0.16, 0.24, 0.16), Vector3(0.0, 0.58, -0.45), jar_mat, root)
	elif props_kind == "office":
		var crt_mat := PixelArtFactory.create_recessed_window_interior_material(true, Color("#62cfe0"), sill_pos.x + 2.3, 0.82)
		_create_visual_box("OfficeMonitor", Vector3(0.32, 0.24, 0.18), Vector3(0.15, 0.56, -0.48), crt_mat, root)
	elif props_kind == "arcade":
		for cab_i in range(2):
			var cab_x := (-0.28 + float(cab_i) * 0.56) * width * 0.45
			var cab_col := Color("#ff6b7a") if cab_i == 0 else Color("#5cd6e6")
			var cab_scr := _make_emissive_mat(cab_col.lightened(0.2), cab_col, 1.05)
			_create_visual_box("ArcadeCab_%d" % cab_i, Vector3(0.30, 0.82, 0.28), Vector3(cab_x, 0.45, -0.66), shelf_mat, root)
			_create_visual_box("ArcadeScr_%d" % cab_i, Vector3(0.22, 0.20, 0.04), Vector3(cab_x, 0.68, -0.51), cab_scr, root)
	elif props_kind == "bar":
		_create_cylinder("BarSoupPot", 0.16, 0.20, Vector3(-width * 0.14, 0.54, -0.45), Vector3.ZERO, shelf_mat, root)
		for hb in range(4):
			var hbx := (-0.24 + float(hb) * 0.16) * width
			_create_cylinder("BarHangingGlass_%d" % hb, 0.032, 0.16, Vector3(hbx, height - 0.30, -0.38), Vector3.ZERO, bottle_amber, root)
	else:
		var crt_s := PixelArtFactory.create_recessed_window_interior_material(true, warm_interior, sill_pos.x + 3.5, 0.88)
		_create_visual_box("ShopCRT", Vector3(0.26, 0.22, 0.18), Vector3(-0.18, 0.55, -0.45), crt_s, root)

	# Upper horizontal venetian blind slats inside top reveal
	for bi in range(3):
		var slat_y := height - 0.18 - float(bi) * 0.11
		_create_visual_box("IntBlind_%d" % bi, Vector3(width - 0.18, 0.028, 0.08), Vector3(0.0, slat_y, -0.14), frame_mat, root)

	# Warm interior pendant lamp fixture + interior bulb + generous sidewalk spill OmniLight3D
	_create_cylinder("IntLampCord", 0.015, 0.30, Vector3(0.0, height - 0.20, -0.48), Vector3.ZERO, shelf_mat, root)
	var shade_mat := _make_emissive_mat(warm_interior.lightened(0.25), warm_interior, 0.95)
	_create_cylinder("IntLampShade", 0.13, 0.075, Vector3(0.0, height - 0.36, -0.48), Vector3.ZERO, shade_mat, root)
	var int_light := OmniLight3D.new()
	int_light.name = "InteriorLampLight"
	int_light.light_color = warm_interior
	int_light.light_energy = 1.25
	int_light.omni_range = 3.2
	int_light.light_volumetric_fog_energy = 0.0
	int_light.shadow_enabled = false
	int_light.position = Vector3(0.0, height - 0.52, -0.48)
	root.add_child(int_light)

	var spill_light := OmniLight3D.new()
	spill_light.name = "SidewalkWarmSpill"
	spill_light.light_color = Color("#ffba66") if props_kind != "clinic" else Color("#ffd29c")
	spill_light.light_energy = 1.25 if props_kind != "clinic" else 0.95
	spill_light.omni_range = 8.0
	spill_light.omni_attenuation = 1.35
	spill_light.light_volumetric_fog_energy = 0.45
	spill_light.shadow_enabled = false
	spill_light.position = Vector3(0.0, height + 0.08, 0.56)
	root.add_child(spill_light)

	# Beveled outer steel sill, lintel, jambs, cross mullions & rain-specular dark glass pane
	_create_visual_box("Sill", Vector3(width + 0.20, 0.10, 0.22), Vector3(0.0, 0.01, 0.06), frame_mat, root)
	_create_visual_box("Header", Vector3(width + 0.20, 0.10, 0.20), Vector3(0.0, height - 0.01, 0.05), frame_mat, root)
	_create_visual_box("JambL", Vector3(0.09, height, 0.18), Vector3(-width * 0.5 + 0.02, height * 0.5, 0.03), frame_mat, root)
	_create_visual_box("JambR", Vector3(0.09, height, 0.18), Vector3(width * 0.5 - 0.02, height * 0.5, 0.03), frame_mat, root)
	_create_visual_box("CenterMullion", Vector3(0.055, height - 0.10, 0.09), Vector3(0.0, height * 0.5, -0.02), frame_mat, root)
	_create_visual_box("TransomMullion", Vector3(width - 0.10, 0.048, 0.09), Vector3(0.0, height * 0.62, -0.02), frame_mat, root)

	var glass_mat := StandardMaterial3D.new()
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.albedo_color = Color(0.06, 0.11, 0.17, 0.34)
	glass_mat.roughness = 0.04
	glass_mat.metallic = 0.32
	var glass := _create_visual_box("GlassPane", Vector3(width - 0.12, height - 0.12, 0.02), Vector3(0.0, height * 0.5, -0.04), glass_mat, root)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _spawn_recessed_door_vestibule(door_name: String, base_pos: Vector3, width: float, height: float, accent_col: Color) -> void:
	var root := Node3D.new()
	root.name = door_name
	root.position = base_pos
	_world_root.add_child(root)

	var depth := 0.55
	var jamb_mat := PixelArtFactory.get_metal_material()
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color("#18212b")
	leaf_mat.roughness = 0.58
	leaf_mat.metallic = 0.35

	_create_visual_box("DoorLeaf", Vector3(width - 0.14, height - 0.08, 0.12), Vector3(0.0, height * 0.5, -depth), leaf_mat, root)
	_create_visual_box("SideL", Vector3(0.08, height, depth), Vector3(-width * 0.5 + 0.04, height * 0.5, -depth * 0.5), jamb_mat, root)
	_create_visual_box("SideR", Vector3(0.08, height, depth), Vector3(width * 0.5 - 0.04, height * 0.5, -depth * 0.5), jamb_mat, root)
	_create_visual_box("TopLintel", Vector3(width + 0.14, 0.10, depth + 0.08), Vector3(0.0, height - 0.04, -depth * 0.5), jamb_mat, root)
	_create_visual_box("HandleBar", Vector3(0.06, 0.42, 0.07), Vector3(width * 0.24, 1.05, -depth + 0.08), PixelArtFactory.get_crate_material(), root)

	# Warm amber or cool cyan textured apartment/office room interior behind clean mullions
	var vision_mat := PixelArtFactory.create_recessed_window_interior_material(true, accent_col.lerp(Color("#ffbe6b"), 0.65), base_pos.x * 2.13, 0.72)
	_create_visual_box("DoorVisionFrame", Vector3(width * 0.36, 0.52, 0.04), Vector3(-width * 0.10, 1.52, -depth + 0.06), jamb_mat, root)
	_create_visual_box("DoorVisionGlass", Vector3(width * 0.28, 0.44, 0.02), Vector3(-width * 0.10, 1.52, -depth + 0.075), vision_mat, root)
	_create_visual_box("DoorVisionMullion", Vector3(width * 0.28, 0.025, 0.03), Vector3(-width * 0.10, 1.52, -depth + 0.085), jamb_mat, root)
	_create_visual_box("DoorKickPlate", Vector3(width - 0.20, 0.26, 0.03), Vector3(0.0, 0.16, -depth + 0.065), jamb_mat, root)
	var sconce := _make_emissive_mat(accent_col.lightened(0.15), accent_col, 0.65)
	_create_visual_box("DoorSconce", Vector3(0.42, 0.05, 0.10), Vector3(0.0, height - 0.14, -depth * 0.45), sconce, root)


func _spawn_recessed_shutter_bay(shut_name: String, base_pos: Vector3, width: float, height: float) -> void:
	var root := Node3D.new()
	root.name = shut_name
	root.position = base_pos
	_world_root.add_child(root)

	var depth := 0.36
	var frame_mat := PixelArtFactory.get_metal_material()
	_create_visual_box("ShutterDoor", Vector3(width - 0.14, height - 0.12, 0.12), Vector3(0.0, height * 0.5, -depth), PixelArtFactory.get_shutter_material(), root)
	_create_visual_box("TrackL", Vector3(0.10, height, depth), Vector3(-width * 0.5 + 0.04, height * 0.5, -depth * 0.5), frame_mat, root)
	_create_visual_box("TrackR", Vector3(0.10, height, depth), Vector3(width * 0.5 - 0.04, height * 0.5, -depth * 0.5), frame_mat, root)
	_create_visual_box("HoodBox", Vector3(width + 0.16, 0.26, depth + 0.12), Vector3(0.0, height - 0.10, -depth * 0.45), frame_mat, root)


func _spawn_recessed_upper_window(win_name: String, sill_pos: Vector3, width: float, height: float, is_lit: bool, tint: Color) -> void:
	var root := Node3D.new()
	root.name = win_name
	root.position = sill_pos
	_world_root.add_child(root)

	var depth := 0.54
	var frame_mat := PixelArtFactory.get_metal_material()
	var is_cool_tv := tint.b > tint.r * 0.98
	var room_tint := tint.lerp(Color("#69d8e6"), 0.45) if is_cool_tv else tint.lerp(Color("#ffbe6b"), 0.72)
	var glow_val := (0.50 if is_cool_tv else 0.66) if is_lit else 0.055
	var back_mat := PixelArtFactory.create_recessed_window_interior_material(is_lit, room_tint, sill_pos.x * 1.71 + sill_pos.y, glow_val, 0.42, 0.44)

	_create_visual_box("UpperInterior", Vector3(width, height, 0.06), Vector3(0.0, height * 0.5, -depth), back_mat, root)
	var dark_reveal := StandardMaterial3D.new()
	dark_reveal.albedo_color = Color("#121a24")
	dark_reveal.roughness = 0.88
	_create_visual_box("UpperSideL", Vector3(0.06, height, depth), Vector3(-width * 0.5 + 0.03, height * 0.5, -depth * 0.5), dark_reveal, root)
	_create_visual_box("UpperSideR", Vector3(0.06, height, depth), Vector3(width * 0.5 - 0.03, height * 0.5, -depth * 0.5), dark_reveal, root)
	_create_visual_box("UpperSill", Vector3(width + 0.16, 0.09, 0.22), Vector3(0.0, 0.01, 0.05), frame_mat, root)
	_create_visual_box("UpperHead", Vector3(width + 0.16, 0.09, 0.20), Vector3(0.0, height - 0.01, 0.04), frame_mat, root)
	_create_visual_box("UpperJambL", Vector3(0.075, height, 0.18), Vector3(-width * 0.5 + 0.01, height * 0.5, 0.02), frame_mat, root)
	_create_visual_box("UpperJambR", Vector3(0.075, height, 0.18), Vector3(width * 0.5 - 0.01, height * 0.5, 0.02), frame_mat, root)
	_create_visual_box("UpperMullion", Vector3(0.05, height - 0.08, 0.08), Vector3(0.0, height * 0.5, -0.05), frame_mat, root)
	_create_visual_box("UpperTransom", Vector3(width - 0.08, 0.045, 0.08), Vector3(0.0, height * 0.56, -0.05), frame_mat, root)
	# Curtains, blind slats & silhouette potted plant/desk inside recessed depth
	var curtain_mat := StandardMaterial3D.new()
	curtain_mat.albedo_color = Color("#3a2a24") if is_lit else Color("#1c242d")
	curtain_mat.roughness = 0.88
	_create_visual_box("UpperCurtainL", Vector3(width * 0.16, height - 0.14, 0.04), Vector3(-width * 0.34, height * 0.5, -0.18), curtain_mat, root)
	_create_visual_box("UpperCurtainR", Vector3(width * 0.16, height - 0.14, 0.04), Vector3(width * 0.34, height * 0.5, -0.18), curtain_mat, root)
	_create_visual_box("UpperDeskSil", Vector3(width * 0.40, 0.18, 0.18), Vector3(0.08, 0.12, -0.36), dark_reveal, root)
	_create_cylinder("UpperPlantSil", 0.06, 0.22, Vector3(-width * 0.16, 0.18, -0.30), Vector3.ZERO, dark_reveal, root)
	for si in range(2):
		_create_visual_box("UpperBlind_%d" % si, Vector3(width - 0.14, 0.024, 0.06), Vector3(0.0, height * (0.82 - float(si) * 0.11), -0.14), frame_mat, root)
	if is_lit:
		var u_light := OmniLight3D.new()
		u_light.name = "UpperWindowGlow"
		u_light.light_color = room_tint
		u_light.light_energy = 0.45 if is_cool_tv else 0.58
		u_light.omni_range = 2.6
		u_light.light_volumetric_fog_energy = 0.0
		u_light.shadow_enabled = false
		u_light.position = Vector3(0.0, height * 0.62, -0.24)
		root.add_child(u_light)

	var glass_mat := StandardMaterial3D.new()
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.albedo_color = Color(0.06, 0.11, 0.16, 0.36)
	glass_mat.roughness = 0.04
	glass_mat.metallic = 0.34
	var gp := _create_visual_box("UpperGlass", Vector3(width - 0.08, height - 0.08, 0.02), Vector3(0.0, height * 0.5, -0.04), glass_mat, root)
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _spawn_wall_louver_vent(vent_name: String, pos: Vector3, size_xy: Vector2) -> void:
	var root := Node3D.new()
	root.name = vent_name
	root.position = pos
	_world_root.add_child(root)

	var frame_mat := PixelArtFactory.get_metal_material()
	var louver_mat := StandardMaterial3D.new()
	louver_mat.albedo_color = Color("#1b242f")
	louver_mat.roughness = 0.65
	louver_mat.metallic = 0.55

	_create_visual_box("VentHousing", Vector3(size_xy.x, size_xy.y, 0.10), Vector3.ZERO, frame_mat, root)
	var cavity := StandardMaterial3D.new()
	cavity.albedo_color = Color("#070a0f")
	cavity.roughness = 0.92
	_create_visual_box("VentCavity", Vector3(size_xy.x - 0.10, size_xy.y - 0.10, 0.02), Vector3(0.0, 0.0, 0.045), cavity, root)
	var rows := clampi(int(size_xy.y / 0.11), 3, 6)
	for i in range(rows):
		var ly := -size_xy.y * 0.36 + (size_xy.y * 0.72) * (float(i) / float(maxi(1, rows - 1)))
		var slat := _create_visual_box("Louver_%d" % i, Vector3(size_xy.x - 0.12, 0.032, 0.045), Vector3(0.0, ly, 0.058), louver_mat, root)
		slat.rotation_degrees.x = -24.0


func _build_midground_city_layer() -> void:
	# Tier 1 (Z = -10.0..-18.6): Vibrant Tokyo/Beijing Night-Market promenade, food carts, vending banks, lantern canopies.
	# Elevated Monorail Viaduct at Z = -19.0, Y = +7.5 (unobstructed front view above street & alley vistas).
	# Tier 2 Row 2A (Z = -20.65..-27.5) & Row 2B (Z = -31.8..-43.8): Dense overlapping mid-rise housing/shops with warm lit windows & balconies.
	var conc_mat := PixelArtFactory.get_concrete_material()
	var metal_mat := PixelArtFactory.get_metal_material()
	var bg_asphalt := PixelArtFactory.get_bg_asphalt_material()

	# 1. Near Background Promenade Sidewalk (Z = -10.0 .. -11.4, Y = 0.08) across City Sector (X = -32 .. +232)
	var near_prom := _create_visual_box("BgPromenade_Main", Vector3(264.0, 0.14, 1.45), Vector3(100.0, 0.02, -10.70), conc_mat, _backdrop_root)
	near_prom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var near_rail := _create_visual_box("BgPromRailTop_Main", Vector3(264.0, 0.05, 0.05), Vector3(100.0, 0.88, -11.36), metal_mat, _backdrop_root)
	near_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rx := -32.0
	while rx < 232.0:
		var post := _create_visual_box("BgRailPost_%d" % int(rx), Vector3(0.05, 0.88, 0.05), Vector3(rx, 0.44, -11.36), metal_mat, _backdrop_root)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rx += 5.0
	# Protective pit rail overlooking the X=42.4..53.6 sunken underpass
	var pit_rail := _create_visual_box("SunkenPitBackRail", Vector3(11.6, 0.06, 0.06), Vector3(48.0, 0.90, -10.04), metal_mat, _backdrop_root)
	pit_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. Continuous 2-Lane Background Avenue / Highway spanning City Sector (-38 .. +296) into solid Tunnel Portals!
	var bg_road := _create_visual_box("BgStreetAsphalt_Main", Vector3(334.0, 0.20, 5.6), Vector3(129.0, -0.10, -14.10), bg_asphalt, _backdrop_root)
	bg_road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var portal_dark_mat := _make_emissive_mat(Color("#030508"), Color("#030508"), 0.0)
	for px_tunnel in [-37.5, 288.0]:
		var arch_blk := _create_visual_box("BgHighwayTunnelFrame_%d" % int(px_tunnel), Vector3(6.8, 5.4, 7.4), Vector3(px_tunnel, 2.5, -14.10), conc_mat, _backdrop_root)
		arch_blk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mouth := _create_visual_box("BgHighwayTunnelMouth_%d" % int(px_tunnel), Vector3(7.1, 3.6, 5.2), Vector3(px_tunnel, 1.75, -14.10), portal_dark_mat, _backdrop_root)
		mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lane_mat := StandardMaterial3D.new()
	lane_mat.albedo_color = Color("#8c6e38")
	lane_mat.roughness = 0.72
	for dx_mark in range(-34, 284, 7):
		var dash := _create_visual_box("BgRoadDash_%d" % dx_mark, Vector3(2.8, 0.02, 0.14), Vector3(float(dx_mark), 0.015, -14.10), lane_mat, _backdrop_root)
		dash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 3. Visible Far Night-Market Sidewalk (Z = -16.8 .. -18.6) strictly in City Zone (-32 .. +232)
	var far_sw := _create_visual_box("BgFarSidewalk", Vector3(264.0, 0.14, 1.90), Vector3(100.0, 0.03, -17.70), conc_mat, _backdrop_root)
	far_sw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for fseg in [[-32.0, 40.0], [56.0, 232.0]]:
		var fx0 := float(fseg[0])
		var fx1 := float(fseg[1])
		var fw := fx1 - fx0
		var fcx := (fx0 + fx1) * 0.5
		var f_rail := _create_visual_box("BgFarRailTop_%d" % int(fx0), Vector3(fw, 0.05, 0.05), Vector3(fcx, 0.88, -16.88), metal_mat, _backdrop_root)
		f_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var frx := fx0 + 1.5
		while frx < fx1 - 1.5:
			var fpost := _create_visual_box("BgFarRailPost_%d" % int(frx), Vector3(0.05, 0.88, 0.05), Vector3(frx, 0.44, -16.88), metal_mat, _backdrop_root)
			fpost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			frx += 5.5

	# 4. Layer 3 Midground Streetlamps along Near Promenade (Z = -11.00) & Far Sidewalk (Z = -17.15)
	var lamp_xs := [-24.0, -6.0, 12.0, 28.0, 40.0, 56.0, 70.0, 84.0, 99.0, 114.0, 129.0, 144.0, 160.0, 176.0, 192.0, 208.0, 224.0]
	for i in range(lamp_xs.size()):
		var lx := float(lamp_xs[i])
		var lcol := Color("#e89a42") if (i % 3 != 1) else Color("#46a8ad")
		_spawn_midground_streetlamp("BgLamp_%d" % i, Vector3(lx, 0.08, -11.00), lcol)
		_spawn_midground_streetlamp("BgFarLamp_%d" % i, Vector3(lx + 4.0, 0.08, -17.15), Color("#e89a42") if (i % 2 == 0) else Color("#d94854"))
		_spawn_catenary_cable(Vector3(lx, 4.75, -11.00), Vector3(lx + 4.0, 4.75, -17.15), 0.58, _backdrop_root)
		if i > 0:
			_spawn_catenary_cable(Vector3(lx - 10.0, 4.65, -11.00), Vector3(lx + 4.0, 4.75, -17.15), 0.72, _backdrop_root)

	# 5. Far-Sidewalk Night Market Kiosks, Steaming Food Carts & Vending Banks (Z = -17.1 .. -18.1)
	for kx in [-14.0, 11.5, 24.0, 39.5, 64.5, 86.0, 108.0, 130.0, 154.0, 180.0]:
		var far_kiosk := PixelArtFactory.load_model_instance("shop_kiosk_detailed")
		if far_kiosk != null:
			far_kiosk.name = "BgFarShopKiosk_%d" % int(kx)
			far_kiosk.position = Vector3(kx, 0.08, -17.95)
			_backdrop_root.add_child(far_kiosk)
		var fl := OmniLight3D.new()
		fl.light_color = Color("#ffba66")
		fl.light_energy = 1.75
		fl.omni_range = 8.2
		fl.light_volumetric_fog_energy = 0.0
		fl.shadow_enabled = false
		fl.position = Vector3(kx, 1.95, -16.25)
		_backdrop_root.add_child(fl)
		_spawn_clutter_prop("Clutter_MetalBench", Vector3(kx + 2.8, 0.08, -17.30), 0.0, _backdrop_root)
		_spawn_clutter_prop("Clutter_Bollard", Vector3(kx - 2.2, 0.08, -16.95), 0.0, _backdrop_root)

	var cart_specs := [
		{"x": -8.2,  "z": -17.45, "col": Color("#d94854"), "glyphs": ["RAMEN_A", "RAMEN_B"], "lbl": "NOODLE"},
		{"x": 19.8,  "z": -10.50, "col": Color("#e89a42"), "glyphs": ["TEA_A", "RAMEN_A"],   "lbl": "BAOZI"},
		{"x": 59.5,  "z": -17.45, "col": Color("#d94854"), "glyphs": ["DRAGON_A", "NIGHT_A"], "lbl": "YAKITORI"},
		{"x": 81.5,  "z": -10.50, "col": Color("#e89a42"), "glyphs": ["RAMEN_A", "MARKET_B"], "lbl": "NOODLE"},
		{"x": 103.5, "z": -17.45, "col": Color("#46a8ad"), "glyphs": ["TEA_A", "CYBER_A"],   "lbl": "TEA"},
		{"x": 124.5, "z": -10.50, "col": Color("#d94854"), "glyphs": ["DRAGON_A", "RAMEN_B"], "lbl": "WOK"},
		{"x": 146.5, "z": -17.45, "col": Color("#e89a42"), "glyphs": ["RAMEN_A", "NIGHT_A"],  "lbl": "DUMPLING"},
		{"x": 168.5, "z": -10.50, "col": Color("#46a8ad"), "glyphs": ["TEA_A", "MARKET_B"],   "lbl": "BREW"},
	]
	for ci in range(cart_specs.size()):
		var cs_d: Dictionary = cart_specs[ci]
		_spawn_street_food_cart(
			"ChinatownFoodCart_%d" % ci,
			Vector3(float(cs_d["x"]), 0.08, float(cs_d["z"])),
			cs_d["col"] as Color,
			cs_d["glyphs"] as Array,
			str(cs_d["lbl"]),
			_backdrop_root
		)

	var vend_banks := [
		{"x": -1.5,  "z": -17.95, "cols": [Color("#e89a42"), Color("#46a8ad")]},
		{"x": 34.5,  "z": -17.95, "cols": [Color("#d94854"), Color("#46a8ad"), Color("#e89a42")]},
		{"x": 69.2,  "z": -10.58, "cols": [Color("#46a8ad"), Color("#e89a42")]},
		{"x": 96.5,  "z": -17.95, "cols": [Color("#d94854"), Color("#e89a42")]},
		{"x": 124.0, "z": -17.95, "cols": [Color("#46a8ad"), Color("#d94854"), Color("#e89a42")]},
		{"x": 164.0, "z": -17.95, "cols": [Color("#e89a42"), Color("#46a8ad")]},
	]
	for vi in range(vend_banks.size()):
		var vb: Dictionary = vend_banks[vi]
		_spawn_vending_bank("BgVendingBank_%d" % vi, Vector3(float(vb["x"]), 0.08, float(vb["z"])), vb["cols"] as Array, _backdrop_root)

	# Draped crimson & gold Tokyo/Beijing lantern canopies crisscrossing over Background Avenue (Z = -10.9..-17.0)
	var lantern_spans := [
		{"a": Vector3(-16.5, 4.85, -10.9), "b": Vector3(-8.5,  4.95, -16.9), "cnt": 6},
		{"a": Vector3(17.8,  5.05, -10.9), "b": Vector3(26.8,  5.15, -16.9), "cnt": 8},
		{"a": Vector3(34.6,  5.20, -10.9), "b": Vector3(42.5,  5.05, -16.9), "cnt": 7},
		{"a": Vector3(60.5,  5.10, -10.9), "b": Vector3(70.5,  5.15, -16.9), "cnt": 9},
		{"a": Vector3(72.5,  4.85, -10.9), "b": Vector3(85.5,  4.95, -16.9), "cnt": 9},
		{"a": Vector3(92.0,  5.05, -10.9), "b": Vector3(106.0, 5.10, -16.9), "cnt": 9},
		{"a": Vector3(114.0, 5.10, -10.9), "b": Vector3(128.0, 5.05, -16.9), "cnt": 8},
		{"a": Vector3(144.0, 5.15, -10.9), "b": Vector3(158.0, 5.05, -16.9), "cnt": 8},
		{"a": Vector3(172.0, 5.10, -10.9), "b": Vector3(186.0, 5.05, -16.9), "cnt": 8},
	]
	for li in range(lantern_spans.size()):
		var ls: Dictionary = lantern_spans[li]
		_spawn_lantern_string("LanternArch_%d" % li, ls["a"] as Vector3, ls["b"] as Vector3, int(ls["cnt"]), 0.70, _backdrop_root)

	for parked in [
		{"x": 20.5,  "col": Color("#1d2b3b")},
		{"x": 40.5,  "col": Color("#3a2229")},
		{"x": 67.5,  "col": Color("#243632")},
		{"x": 94.5,  "col": Color("#8f6824")},
		{"x": 127.5, "col": Color("#1b222e")},
		{"x": 158.5, "col": Color("#293445")},
		{"x": 182.5, "col": Color("#6e3230")},
	]:
		var pcar := _create_traffic_car_node("BgParkedCar_%d" % int(parked["x"]), Vector3(float(parked["x"]), 0.0, -16.05), 1.0, parked["col"] as Color, false, false, _backdrop_root)
		pcar.add_to_group("bg_parked_cars")

	for svx in [21.5, 40.0, 68.5, 85.5, 94.0, 118.0, 148.0, 178.0]:
		_spawn_steam_vent(Vector3(svx, 0.06, -10.85), "sewer_grate")

	# 6. Detailed Steel Truss Elevated Metro Viaduct & Articulated 4-Car Cyber-Metro Trains (Y = +10.2, Z = -20.4)
	# Positioned cleanly behind Far Sidewalk (-18.6) and in front of Layer 3 Megastructures (-23.8..-35.8)
	_spawn_monorail_viaduct(10.2, -20.4)


func _build_background_promenade_life() -> void:
	# Animated CraftPix pixel-art pedestrians across Near Promenade (Z = -10.35..-10.65), alleys & Far Sidewalk (Z = -17.35)
	var citizen_specs := [
		{"pos": Vector3(-8.5,  0.09, -17.35), "arch": "town_5",            "axis": "x",    "span": 3.4, "dir": 1.0,  "spd": 1.15},
		{"pos": Vector3(2.5,   0.09, -10.45), "arch": "town_8",            "axis": "x",    "span": 3.2, "dir": -1.0, "spd": 1.18},
		{"pos": Vector3(11.5,  0.09, -10.45), "arch": "commuter_umbrella", "axis": "x",    "span": 3.2, "dir": 1.0,  "spd": 1.25},
		{"pos": Vector3(14.5,  0.09, -17.35), "arch": "cafe_patron",       "axis": "idle", "span": 0.0, "flip": false, "warm": true},
		{"pos": Vector3(18.5,  0.09, -17.40), "arch": "town_10",           "axis": "x",    "span": 2.8, "dir": 1.0,  "spd": 1.08},
		{"pos": Vector3(19.2,  0.02, -6.50),  "arch": "street_punk",       "axis": "z",    "span": 2.0, "dir": -1.0, "spd": 1.10},
		{"pos": Vector3(22.2,  0.09, -10.50), "arch": "town_7",            "axis": "idle", "span": 0.0, "flip": true,  "warm": true},
		{"pos": Vector3(23.3,  0.09, -10.55), "arch": "armored_guard",     "axis": "idle", "span": 0.0, "flip": false, "warm": true},
		{"pos": Vector3(31.0,  0.09, -10.42), "arch": "town_11",           "axis": "x",    "span": 3.8, "dir": -1.0, "spd": 1.22},
		{"pos": Vector3(35.0,  0.09, -17.38), "arch": "town_12",           "axis": "idle", "span": 0.0, "flip": false, "warm": true},
		{"pos": Vector3(38.2,  0.02, -6.80),  "arch": "scavenger_vance",   "axis": "z",    "span": 2.1, "dir": 1.0,  "spd": 1.08},
		{"pos": Vector3(40.2,  0.09, -17.35), "arch": "street_punk",       "axis": "x",    "span": 3.0, "dir": 1.0,  "spd": 1.25},
		{"pos": Vector3(57.5,  0.09, -10.42), "arch": "commuter_umbrella", "axis": "x",    "span": 3.6, "dir": 1.0,  "spd": 1.22},
		{"pos": Vector3(60.2,  0.09, -17.40), "arch": "town_5",            "axis": "idle", "span": 0.0, "flip": false, "warm": true},
		{"pos": Vector3(64.2,  0.02, -5.85),  "arch": "cafe_patron",       "axis": "idle", "span": 0.0, "flip": false, "warm": true},
		{"pos": Vector3(66.5,  0.09, -17.35), "arch": "armored_guard",     "axis": "x",    "span": 2.8, "dir": -1.0, "spd": 1.05},
		{"pos": Vector3(68.6,  0.02, -6.80),  "arch": "town_8",            "axis": "z",    "span": 2.0, "dir": -1.0, "spd": 1.14},
		{"pos": Vector3(74.0,  0.09, -17.35), "arch": "town_10",           "axis": "x",    "span": 3.5, "dir": 1.0,  "spd": 1.16},
		{"pos": Vector3(76.5,  0.09, -10.48), "arch": "street_punk",       "axis": "x",    "span": 3.8, "dir": -1.0, "spd": 1.30},
		{"pos": Vector3(82.0,  0.09, -10.45), "arch": "town_7",            "axis": "idle", "span": 0.0, "flip": true,  "warm": true},
		{"pos": Vector3(84.6,  0.09, -10.40), "arch": "armored_guard",     "axis": "idle", "span": 0.0, "flip": true,  "warm": true},
		{"pos": Vector3(85.8,  0.09, -10.45), "arch": "town_11",           "axis": "idle", "span": 0.0, "flip": false, "warm": true},
		{"pos": Vector3(93.5,  0.02, -10.50), "arch": "commuter_umbrella", "axis": "x",    "span": 3.2, "dir": 1.0,  "spd": 1.18},
		{"pos": Vector3(103.0, 0.09, -10.45), "arch": "town_12",           "axis": "x",    "span": 4.2, "dir": -1.0, "spd": 1.24},
		{"pos": Vector3(104.2, 0.09, -17.38), "arch": "town_5",            "axis": "idle", "span": 0.0, "flip": false, "warm": true},
		{"pos": Vector3(114.5, 0.02, -10.45), "arch": "cafe_patron",       "axis": "x",    "span": 2.4, "dir": 1.0,  "spd": 1.10},
		{"pos": Vector3(121.0, 0.09, -10.42), "arch": "town_8",            "axis": "x",    "span": 3.4, "dir": -1.0, "spd": 1.22},
		{"pos": Vector3(125.0, 0.09, -17.35), "arch": "town_7",            "axis": "idle", "span": 0.0, "flip": false, "warm": true},
		{"pos": Vector3(137.5, 0.09, -17.35), "arch": "town_10",           "axis": "x",    "span": 3.2, "dir": 1.0,  "spd": 1.08},
		{"pos": Vector3(145.5, 0.09, -10.45), "arch": "commuter_umbrella", "axis": "x",    "span": 3.4, "dir": -1.0, "spd": 1.20},
		{"pos": Vector3(156.5, 0.02, -6.40),  "arch": "street_punk",       "axis": "z",    "span": 2.0, "dir": 1.0,  "spd": 1.12},
		{"pos": Vector3(167.0, 0.09, -17.38), "arch": "town_11",           "axis": "x",    "span": 3.2, "dir": 1.0,  "spd": 1.18},
		{"pos": Vector3(178.0, 0.09, -10.45), "arch": "cafe_patron",       "axis": "idle", "span": 0.0, "flip": true,  "warm": true},
		{"pos": Vector3(186.0, 0.09, -17.35), "arch": "commuter_umbrella", "axis": "x",    "span": 3.6, "dir": -1.0, "spd": 1.24},
	]
	for idx in range(citizen_specs.size()):
		var cs: Dictionary = citizen_specs[idx]
		var arch := str(cs["arch"])
		var cit := BG_CITIZEN_SCRIPT.new() as BackgroundCitizen
		cit.name = "BgPromCitizen_%d" % idx
		_entities_root.add_child(cit)
		cit.setup_bg_citizen(cs["pos"] as Vector3, idx, arch == "commuter_umbrella", {
			"archetype": arch,
			"axis": str(cs["axis"]),
			"span": float(cs["span"]),
			"dir": float(cs.get("dir", 1.0)),
			"speed": float(cs.get("spd", 1.2)),
			"flip_h": bool(cs.get("flip", false)),
			"warm_lit": bool(cs.get("warm", false)),
			"phase": float(idx) * 0.43,
		})

	# 2. Multi-Lane Background Street Traffic (Z = -12.75 and Z = -15.10) spanning City Sector X = -37.5 .. +290 portals!
	var bg_cars := [
		{"z": -12.75, "dir": 1.0,  "speed": 6.8, "x0": -34.0, "min_x": -37.5, "max_x": 290.0, "paint": Color("#a37524"), "cab": true},
		{"z": -12.75, "dir": 1.0,  "speed": 7.4, "x0": -12.0, "min_x": -37.5, "max_x": 290.0, "paint": Color("#141a24"), "cab": false},
		{"z": -12.75, "dir": 1.0,  "speed": 7.0, "x0": 34.0,  "min_x": -37.5, "max_x": 290.0, "paint": Color("#a37524"), "cab": true},
		{"z": -12.75, "dir": 1.0,  "speed": 7.8, "x0": 98.0,  "min_x": -37.5, "max_x": 290.0, "paint": Color("#1d2b3a"), "cab": false},
		{"z": -12.75, "dir": 1.0,  "speed": 6.9, "x0": 162.0, "min_x": -37.5, "max_x": 290.0, "paint": Color("#3c1a24"), "cab": false},
		{"z": -12.75, "dir": 1.0,  "speed": 7.3, "x0": 236.0, "min_x": -37.5, "max_x": 290.0, "paint": Color("#24333d"), "cab": false},
		{"z": -15.10, "dir": -1.0, "speed": 8.2, "x0": 274.0, "min_x": -37.5, "max_x": 290.0, "paint": Color("#18202b"), "cab": false},
		{"z": -15.10, "dir": -1.0, "speed": 8.6, "x0": 208.0, "min_x": -37.5, "max_x": 290.0, "paint": Color("#a37524"), "cab": true},
		{"z": -15.10, "dir": -1.0, "speed": 8.0, "x0": 144.0, "min_x": -37.5, "max_x": 290.0, "paint": Color("#232d27"), "cab": false},
		{"z": -15.10, "dir": -1.0, "speed": 8.4, "x0": 82.0,  "min_x": -37.5, "max_x": 290.0, "paint": Color("#1c2838"), "cab": false},
		{"z": -15.10, "dir": -1.0, "speed": 8.1, "x0": 18.0,  "min_x": -37.5, "max_x": 290.0, "paint": Color("#8f6824"), "cab": true},
		{"z": -15.10, "dir": -1.0, "speed": 7.9, "x0": -22.0, "min_x": -37.5, "max_x": 290.0, "paint": Color("#2b2622"), "cab": false},
	]
	for idx in range(bg_cars.size()):
		var spec: Dictionary = bg_cars[idx]
		var dir_x := float(spec["dir"])
		var car := _create_traffic_car_node("BgTrafficCar_%d" % idx, Vector3(float(spec["x0"]), 0.0, float(spec["z"])), dir_x, spec["paint"] as Color, bool(spec["cab"]), true, _backdrop_root)
		car.add_to_group("background_traffic")
		_bg_traffic.append({
			"node": car,
			"speed": dir_x * float(spec["speed"]),
			"loop_min": float(spec["min_x"]),
			"loop_max": float(spec["max_x"]),
		})


func get_streetlamp_records() -> Array[Dictionary]:
	return _streetlamp_records


func get_elevated_clearances() -> Array[AABB]:
	return _elevated_clearances


func _create_traffic_car_node(
	node_name: String,
	pos: Vector3,
	dir_x: float,
	paint_col: Color,
	is_cab: bool,
	with_lights: bool,
	parent: Node
) -> Node3D:
	var car := Node3D.new()
	car.name = node_name
	car.position = pos
	car.rotation_degrees.y = 0.0 if dir_x >= 0.0 else 180.0
	parent.add_child(car)

	var car_model := PixelArtFactory.load_model_instance("retro_car_80s")
	if car_model != null:
		car_model.name = "RetroCarGLB"
		_tint_car_paint(car_model, paint_col)
		car.add_child(car_model)

	# Glowing cab roof sign + subtle headlight/taillight beam reflection pools on wet asphalt
	if is_cab:
		var cab_mat := _make_emissive_mat(Color("#ffd16b"), Color("#ffaa3b"), 1.3)
		var sign_box := _create_visual_box("CabRoofSign", Vector3(0.42, 0.14, 0.24), Vector3(-0.20, 1.28, 0.0), cab_mat, car)
		sign_box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Crisp small emissive headlight/taillight lenses + soft volumetric beam cones + soft radial wet-asphalt light pools (ZERO solid beam cubes)
	var lens_head_mat := _make_emissive_mat(Color("#fff5df"), Color("#ffe1ab"), 1.55)
	var lens_tail_mat := _make_emissive_mat(Color("#ff3a4d"), Color("#ff2236"), 1.50)
	for side_z in [-0.52, 0.52]:
		var hl_lens := _create_visual_box("HeadLens_%s" % ("L" if side_z < 0.0 else "R"), Vector3(0.06, 0.09, 0.22), Vector3(1.86, 0.48, side_z), lens_head_mat, car)
		hl_lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tl_lens := _create_visual_box("TailLens_%s" % ("L" if side_z < 0.0 else "R"), Vector3(0.06, 0.09, 0.26), Vector3(-1.86, 0.64, side_z * 1.15), lens_tail_mat, car)
		tl_lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if with_lights:
		var beam_cone := CylinderMesh.new()
		beam_cone.top_radius = 0.06
		beam_cone.bottom_radius = 0.62
		beam_cone.height = 3.1
		beam_cone.radial_segments = 16
		beam_cone.rings = 1
		beam_cone.cap_top = false
		beam_cone.cap_bottom = false
		var beam_mat := PixelArtFactory.create_volumetric_beam_material(Color("#ffdfb0"), 0.21, 1.05, 1.55, 1.95)
		for side_z in [-0.52, 0.52]:
			var cone := MeshInstance3D.new()
			cone.name = "HeadlightCone_%s" % ("L" if side_z < 0.0 else "R")
			cone.mesh = beam_cone
			cone.material_override = beam_mat
			# Rotate local -Y forward (+X) tilted 6 deg downward so narrow cap (top) starts right at the lamp lens (x=1.86, y=0.48)
			cone.rotation_degrees = Vector3(0.0, 0.0, 84.0)
			cone.position = Vector3(1.86 + 1.54, 0.48 - 0.16, side_z)
			cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			car.add_child(cone)

		var hpool_mesh := PlaneMesh.new()
		hpool_mesh.size = Vector2(3.6, 1.85)
		var hpool := MeshInstance3D.new()
		hpool.name = "HeadlightGroundPool"
		hpool.mesh = hpool_mesh
		hpool.material_override = PixelArtFactory.create_ground_pool_material(Color("#ffd99a"), 0.24, 0.68)
		hpool.position = Vector3(3.45, 0.025, 0.0)
		hpool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		car.add_child(hpool)

		var tpool_mesh := PlaneMesh.new()
		tpool_mesh.size = Vector2(1.9, 1.75)
		var tpool := MeshInstance3D.new()
		tpool.name = "TaillightGroundPool"
		tpool.mesh = tpool_mesh
		tpool.material_override = PixelArtFactory.create_ground_pool_material(Color("#ff3548"), 0.14, 0.72)
		tpool.rotation_degrees.y = 180.0
		tpool.position = Vector3(-2.45, 0.024, 0.0)
		tpool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		car.add_child(tpool)

		var hl := OmniLight3D.new()
		hl.light_color = Color("#ffe0a6")
		hl.light_energy = 1.45
		hl.omni_range = 5.5
		hl.light_volumetric_fog_energy = 0.0
		hl.shadow_enabled = false
		hl.position = Vector3(2.25, 0.48, 0.0)
		car.add_child(hl)

		var tl := OmniLight3D.new()
		tl.light_color = Color("#ff2d40")
		tl.light_energy = 1.05
		tl.omni_range = 4.0
		tl.light_volumetric_fog_energy = 0.0
		tl.shadow_enabled = false
		tl.position = Vector3(-2.15, 0.58, 0.0)
		car.add_child(tl)

	return car


func _spawn_midground_streetlamp(lamp_name: String, base_pos: Vector3, light_col: Color) -> void:
	var root := Node3D.new()
	root.name = lamp_name
	root.position = base_pos
	_backdrop_root.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	var pole := _create_cylinder("Mast", 0.075, 4.6, Vector3(0.0, 2.3, 0.0), Vector3.ZERO, metal_mat, root)
	pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var arm := _create_visual_box("Arm", Vector3(0.10, 0.10, 0.95), Vector3(0.0, 4.55, -0.40), metal_mat, root)
	arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bulb := _create_visual_box("Bulb", Vector3(0.28, 0.07, 0.22), Vector3(0.0, 4.48, -0.78), _make_emissive_mat(light_col, light_col, 0.85), root)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var ol := OmniLight3D.new()
	ol.light_color = light_col
	ol.light_energy = 1.95
	ol.omni_range = 10.5
	ol.light_volumetric_fog_energy = 0.0
	ol.shadow_enabled = false
	ol.position = Vector3(0.0, 4.15, -0.75)
	root.add_child(ol)


func _spawn_low_alley_rail(pos: Vector3, width: float) -> void:
	var metal_mat := PixelArtFactory.get_metal_material()
	var rail_top := _create_visual_box("AlleyGuardTop", Vector3(width, 0.06, 0.06), pos + Vector3(0.0, 0.92, 0.0), metal_mat)
	rail_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rail_mid := _create_visual_box("AlleyGuardMid", Vector3(width, 0.04, 0.04), pos + Vector3(0.0, 0.48, 0.0), metal_mat)
	rail_mid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var count := maxi(2, int(round(width / 1.8)) + 1)
	for i in range(count):
		var px := -width * 0.5 + float(i) * (width / float(maxi(1, count - 1)))
		var post := _create_visual_box("AlleyGuardPost_%d" % i, Vector3(0.07, 0.96, 0.07), pos + Vector3(px, 0.48, 0.0), metal_mat)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _spawn_vertical_blade_sign(sign_name: String, label: String, pos: Vector3, accent: Color, parent: Node) -> void:
	var root := Node3D.new()
	root.name = sign_name
	root.position = pos
	parent.add_child(root)

	var sign_h := 2.45
	var sign_w := 0.58
	var cab := _create_visual_box("BladeCabinet", Vector3(sign_w, sign_h, 0.14), Vector3.ZERO, PixelArtFactory.get_metal_material(), root)
	cab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var strut := _create_visual_box("BladeStrut", Vector3(0.10, 0.10, 0.55), Vector3(0.0, sign_h * 0.28, -0.32), PixelArtFactory.get_metal_material(), root)
	strut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var strut_b := _create_visual_box("BladeStrutB", Vector3(0.10, 0.10, 0.55), Vector3(0.0, -sign_h * 0.28, -0.32), PixelArtFactory.get_metal_material(), root)
	strut_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var face := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(sign_h - 0.18, sign_w - 0.10)
	face.mesh = qm
	face.material_override = PixelArtFactory.create_weathered_sign_material(label, accent, Color("#0a1017"), 112, 28, 0.85)
	face.position = Vector3(0.0, 0.0, 0.075)
	face.rotation_degrees.z = -90.0
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(face)


func _spawn_distant_billboard(bb_name: String, label: String, pos: Vector3, size_m: Vector2, accent: Color, bg: Color) -> void:
	var root := Node3D.new()
	root.name = bb_name
	root.position = pos
	_backdrop_root.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	for lx in [-size_m.x * 0.34, size_m.x * 0.34]:
		var leg := _create_visual_box("BB_Leg_%d" % int(lx * 10), Vector3(0.18, 2.2, 0.18), Vector3(lx, -size_m.y * 0.5 - 0.9, -0.15), metal_mat, root)
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var backing := _create_visual_box("BB_Backing", Vector3(size_m.x + 0.28, size_m.y + 0.28, 0.20), Vector3.ZERO, metal_mat, root)
	backing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var face := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size_m
	face.mesh = qm
	face.material_override = PixelArtFactory.create_weathered_sign_material(label, accent, bg, 128, 32, 0.65)
	face.position = Vector3(0.0, 0.0, 0.11)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(face)


func _spawn_chinatown_sign(
	sign_name: String,
	glyphs: Array,
	sub_label: String,
	pos: Vector3,
	accent: Color,
	bg: Color,
	vertical: bool = true,
	parent: Node = null,
	rot_y_deg: float = 0.0
) -> Node3D:
	var target_parent := parent if parent != null else _world_root
	var root := Node3D.new()
	root.name = sign_name
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	root.add_to_group("chinatown_signs")
	target_parent.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	var size_xy := Vector2(0.84, 2.55) if vertical else Vector2(2.75, 0.88)
	var cab := _create_visual_box("ChinatownCab", Vector3(size_xy.x, size_xy.y, 0.16), Vector3.ZERO, metal_mat, root)
	cab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for by_dir in [-1.0, 1.0]:
		var bracket := _create_visual_box("ChinatownBracket_%d" % int(by_dir), Vector3(0.08, 0.08, 0.50), Vector3(0.0, by_dir * size_xy.y * 0.30, -0.28), metal_mat, root)
		bracket.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var face := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(size_xy.x - 0.10, size_xy.y - 0.10)
	face.mesh = qm
	face.material_override = PixelArtFactory.create_chinatown_sign_material(glyphs, sub_label, accent, bg, vertical, 0.68)
	face.position = Vector3(0.0, 0.0, 0.085)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(face)
	return root


func _spawn_lantern_string(wire_name: String, a: Vector3, b: Vector3, count: int, sag: float, parent: Node) -> void:
	_spawn_catenary_cable(a, b, sag, parent)
	var red_mat := _make_emissive_mat(Color("#c4353c"), Color("#d94854"), 0.82)
	var amber_mat := _make_emissive_mat(Color("#d48635"), Color("#e89a42"), 0.78)
	var cap_mat := PixelArtFactory.get_metal_material()

	var total := maxi(2, count)
	for i in range(1, total + 1):
		var t := float(i) / float(total + 1)
		var p := a.lerp(b, t) - Vector3(0.0, sin(t * PI) * sag + 0.14, 0.0)
		var is_red := (i % 2 == 0)
		var bulb := _create_cylinder("%s_L_%d" % [wire_name, i], 0.085, 0.22, p, Vector3.ZERO, red_mat if is_red else amber_mat, parent)
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var top_cap := _create_cylinder("%s_TC_%d" % [wire_name, i], 0.06, 0.03, p + Vector3(0.0, 0.12, 0.0), Vector3.ZERO, cap_mat, parent)
		top_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bot_cap := _create_cylinder("%s_BC_%d" % [wire_name, i], 0.06, 0.03, p - Vector3(0.0, 0.12, 0.0), Vector3.ZERO, cap_mat, parent)
		bot_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _spawn_street_food_cart(cart_name: String, pos: Vector3, accent_col: Color, sign_glyphs: Array, label: String, parent: Node) -> void:
	var root := Node3D.new()
	root.name = cart_name
	root.position = pos
	root.add_to_group("street_food_carts")
	parent.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	var counter_mat := StandardMaterial3D.new()
	counter_mat.albedo_color = Color("#1e2630")
	counter_mat.roughness = 0.55
	var awning_mat := StandardMaterial3D.new()
	awning_mat.albedo_color = accent_col.darkened(0.42)
	awning_mat.roughness = 0.70

	# Cart hull, wheels, stainless counter & corner awning posts
	var body := _create_visual_box("CartBody", Vector3(2.15, 0.88, 1.05), Vector3(0.0, 0.56, 0.0), counter_mat, root)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var slab := _create_visual_box("CartCounter", Vector3(2.26, 0.08, 1.16), Vector3(0.0, 1.02, 0.04), metal_mat, root)
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for wx in [-0.78, 0.78]:
		var wheel := _create_cylinder("CartWheel_%d" % int(wx * 10), 0.16, 0.10, Vector3(wx, 0.16, 0.45), Vector3(90.0, 0.0, 0.0), metal_mat, root)
		wheel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for wz in [-0.45, 0.45]:
			var pole := _create_cylinder("CartPole_%d_%d" % [int(wx * 10), int(wz * 10)], 0.032, 1.45, Vector3(wx, 1.72, wz), Vector3.ZERO, metal_mat, root)
			pole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var canopy := _create_visual_box("CartCanopy", Vector3(2.45, 0.12, 1.42), Vector3(0.0, 2.46, 0.06), awning_mat, root)
	canopy.rotation_degrees.x = 8.0
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Horizontal Chinatown kanji sign header + twin warm red lanterns + gentle noodle steam
	var header := _create_visual_box("CartKanjiHeader", Vector3(1.85, 0.48, 0.08), Vector3(0.0, 2.18, 0.56), PixelArtFactory.create_chinatown_sign_material(sign_glyphs, label, accent_col, Color("#12090b"), false, 0.72), root)
	header.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lantern_mat := _make_emissive_mat(Color("#d44248"), Color("#e85d4a"), 0.85)
	for lx in [-0.95, 0.95]:
		var lant := _create_cylinder("CartLantern_%d" % int(lx * 10), 0.09, 0.24, Vector3(lx, 2.15, 0.62), Vector3.ZERO, lantern_mat, root)
		lant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var steam := VfxFactory.create_steam_particles("noodle_steam")
	steam.position = Vector3(-0.35, 1.08, 0.0)
	root.add_child(steam)

	var warm_l := OmniLight3D.new()
	warm_l.light_color = Color("#ffaa52")
	warm_l.light_energy = 1.25
	warm_l.omni_range = 4.8
	warm_l.light_volumetric_fog_energy = 0.0
	warm_l.shadow_enabled = false
	warm_l.position = Vector3(0.0, 1.85, 0.55)
	root.add_child(warm_l)


func _spawn_vending_bank(bank_name: String, pos: Vector3, cols: Array, parent: Node) -> void:
	var root := Node3D.new()
	root.name = bank_name
	root.position = pos
	parent.add_child(root)
	var metal_mat := PixelArtFactory.get_metal_material()
	var start_x := -0.5 * float(cols.size() - 1) * 0.96
	for i in range(cols.size()):
		var ux := start_x + float(i) * 0.96
		var col: Color = cols[i] as Color
		var hull := _create_visual_box("BankUnit_%d" % i, Vector3(0.88, 1.90, 0.52), Vector3(ux, 0.95, 0.0), metal_mat, root)
		hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var qm := QuadMesh.new()
		qm.size = Vector2(0.68, 1.06)
		var front := MeshInstance3D.new()
		front.name = "BankFront_%d" % i
		front.mesh = qm
		front.material_override = PixelArtFactory.get_vending_front_material(col)
		front.position = Vector3(ux, 1.14, 0.27)
		front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(front)


func _spawn_skybridge(bridge_name: String, x0: float, x1: float, y_pos: float, z_pos: float, accent: Color) -> void:
	var w := x1 - x0
	if w < 1.5:
		return
	var cx := (x0 + x1) * 0.5
	var root := Node3D.new()
	root.name = bridge_name
	root.position = Vector3(cx, y_pos, z_pos)
	root.add_to_group("skybridges")
	_backdrop_root.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	var hull_mat := PixelArtFactory.get_midground_material(2)
	var body := _create_visual_box("SkyBridgeHull", Vector3(w, 2.05, 1.85), Vector3.ZERO, hull_mat, root)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var roof := _create_visual_box("SkyBridgeRoof", Vector3(w + 0.2, 0.22, 2.15), Vector3(0.0, 1.08, 0.0), metal_mat, root)
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var belly := _create_visual_box("SkyBridgeBelly", Vector3(w + 0.2, 0.24, 2.05), Vector3(0.0, -1.06, 0.0), metal_mat, root)
	belly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var win_mat := PixelArtFactory.create_recessed_window_interior_material(true, accent.lerp(Color("#d49248"), 0.55), x0)
	var n_win := clampi(int(w / 1.45), 2, 5)
	for wi in range(n_win):
		var wx := -w * 0.35 + (w * 0.70) * (float(wi) / float(maxi(1, n_win - 1)))
		var wslot := _create_visual_box("SkyBridgeWin_%d" % wi, Vector3(0.76, 0.74, 0.06), Vector3(wx, 0.08, 0.94), win_mat, root)
		wslot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _get_active_camera_x() -> float:
	var vp := get_viewport()
	if vp != null:
		var cam := vp.get_camera_3d()
		if cam != null:
			return cam.global_position.x
	var tree := get_tree()
	if tree != null:
		var pl := tree.get_first_node_in_group("player") as Node3D
		if pl != null:
			return pl.global_position.x
	return NAN


func _spawn_monorail_viaduct(y_level: float, z_pos: float) -> void:
	if _skyline_backdrop == null:
		_skyline_backdrop = SKYLINE_BACKDROP_SCRIPT.new()
	_skyline_backdrop.build_elevated_metro_viaduct(_backdrop_root, {
		"x_min": -38.0,
		"x_max": 320.0,
		"start_x": -38.0,
		"end_x": 275.0,
		"y_level": y_level,
		"z_pos": z_pos,
		"add_west_portal": true,
		"rumble_stream": null if _menu_showcase_mode else _get_metro_rumble_stream(),
		"trains": [
			{
				"x0": 4.0 if _menu_showcase_mode else -36.0,
				"dir": 1.0,
				"spd": 18.0 if _menu_showcase_mode else 26.0,
				"z_off": 0.48,
				"cooldown_min": 10.5 if _menu_showcase_mode else 11.0,
				"cooldown_max": 12.5 if _menu_showcase_mode else 13.5,
				"initial_cooldown": 0.0,
			},
		],
	})


func _spawn_rooftop_fan(fan_name: String, pos: Vector3, radius: float, parent: Node) -> void:
	var root := Node3D.new()
	root.name = fan_name
	root.position = pos + Vector3(0.0, radius * 0.55, 0.0)
	root.rotation_degrees.x = 62.0
	parent.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	var ped := _create_visual_box("FanPedestal", Vector3(radius * 1.4, radius * 0.65, 0.35), Vector3(0.0, -radius * 0.22, 0.0), metal_mat, parent)
	ped.position = pos + Vector3(0.0, radius * 0.12, 0.0)
	ped.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shroud := _create_cylinder("FanShroud", radius, 0.34, Vector3.ZERO, Vector3.ZERO, metal_mat, root)
	shroud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hub := Node3D.new()
	hub.name = "FanHub"
	hub.position = Vector3(0.0, 0.14, 0.0)
	root.add_child(hub)
	for bi in range(4):
		var blade := _create_visual_box("FanBlade_%d" % bi, Vector3(radius * 1.68, 0.03, radius * 0.28), Vector3.ZERO, metal_mat, hub)
		blade.rotation_degrees.y = float(bi) * 45.0
		blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rooftop_fans.append(hub)


func get_foreground_buildings() -> Array[Dictionary]:
	## Returns metadata records (name, x_start, x_end, top_y, front_z, depth) for solid 3D foreground buildings.
	return _foreground_buildings


func _populate_building_rooftop(
	prefix: String,
	x_start: float,
	x_end: float,
	roof_top_y: float,
	front_z: float,
	full_depth: float,
	roof_style: String,
	cap_mat: Material
) -> void:
	## Populates a building's 3D rooftop deck with roof access hatches, HVAC units, exhaust ducts, water tanks or clotheslines.
	var metal_mat := PixelArtFactory.get_metal_material()
	var cx := (x_start + x_end) * 0.5
	var bw := x_end - x_start
	var mid_z := front_z - full_depth * 0.52

	# Roof access stair bulkhead / hatch
	_create_visual_box("%s_RoofHatchBody" % prefix, Vector3(1.35, 0.78, 1.55), Vector3(cx - bw * 0.26, roof_top_y + 0.39, mid_z - 0.65), cap_mat)
	_create_visual_box("%s_RoofHatchLid" % prefix, Vector3(1.50, 0.10, 1.70), Vector3(cx - bw * 0.26, roof_top_y + 0.82, mid_z - 0.65), metal_mat)

	# HVAC condenser units + horizontal sheet-metal exhaust duct run
	for ui in range(2):
		var ux := cx + (0.12 if ui == 0 else 0.30) * bw
		_create_visual_box("%s_RoofAC_%d" % [prefix, ui], Vector3(0.86, 0.64, 0.78), Vector3(ux, roof_top_y + 0.32, front_z - 1.75), metal_mat)
	_create_visual_box("%s_RoofDuct" % prefix, Vector3(bw * 0.44, 0.28, 0.32), Vector3(cx + bw * 0.14, roof_top_y + 0.18, front_z - 2.65), metal_mat)

	if roof_style == "tank":
		var tank_pos := Vector3(cx + bw * 0.22, roof_top_y, mid_z - 0.95)
		for lx in [-0.46, 0.46]:
			for lz in [-0.46, 0.46]:
				_create_visual_box("%s_TankLeg_%d_%d" % [prefix, int(lx * 10), int(lz * 10)], Vector3(0.10, 0.95, 0.10), tank_pos + Vector3(lx, 0.475, lz), metal_mat)
		_create_cylinder("%s_WaterTankBody" % prefix, 0.68, 1.25, tank_pos + Vector3(0.0, 1.55, 0.0), Vector3.ZERO, cap_mat)
		_create_cylinder("%s_WaterTankCap" % prefix, 0.72, 0.16, tank_pos + Vector3(0.0, 2.22, 0.0), Vector3.ZERO, metal_mat)
	elif roof_style == "clothesline" and bw >= 5.2:
		var p1 := Vector3(cx - bw * 0.20, roof_top_y, front_z - 1.20)
		var p2 := Vector3(cx + bw * 0.20, roof_top_y, front_z - 2.40)
		_create_cylinder("%s_LinePoleA" % prefix, 0.045, 1.75, p1 + Vector3(0.0, 0.875, 0.0), Vector3.ZERO, metal_mat)
		_create_cylinder("%s_LinePoleB" % prefix, 0.045, 1.75, p2 + Vector3(0.0, 0.875, 0.0), Vector3.ZERO, metal_mat)
		_spawn_catenary_cable(p1 + Vector3(0.0, 1.65, 0.0), p2 + Vector3(0.0, 1.65, 0.0), 0.26)
		var cloth_cols := [Color("#a34946"), Color("#d4c5a3"), Color("#436d78"), Color("#c48f47")]
		for ci in range(4):
			var t := 0.20 + float(ci) * 0.20
			var hp := p1.lerp(p2, t) + Vector3(0.0, 1.38 - sin(t * PI) * 0.26, 0.0)
			var cm := StandardMaterial3D.new()
			cm.albedo_color = cloth_cols[ci]
			cm.roughness = 0.85
			_create_visual_box("%s_HangingCloth_%d" % [prefix, ci], Vector3(0.42, 0.56, 0.04), hp, cm)


func _spawn_gooseneck_cage_lamp(lamp_name: String, wall_pos: Vector3, dir_x: float = -1.0, light_col: Color = Color("#ffb057")) -> void:
	## Spawns a clean wall-mounted industrial gooseneck cage lamp casting warm amber light downward without clipping stairs/player.
	var root := Node3D.new()
	root.name = lamp_name
	root.position = wall_pos
	root.add_to_group("gooseneck_lamps")
	_world_root.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	var plate := _create_visual_box("GooseneckBackplate", Vector3(0.24, 0.34, 0.06), Vector3(0.0, 0.0, 0.02), metal_mat, root)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Stepped arc curving forward along +Z away from brick facade & toward dir_x (-X over stair landing)
	var stem_out := _create_cylinder("GooseneckStemOut", 0.028, 0.56, Vector3(0.0, 0.06, 0.28), Vector3(90.0, 0.0, 0.0), metal_mat, root)
	stem_out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var arm_diag := _create_cylinder("GooseneckArmCurve", 0.026, 0.96, Vector3(dir_x * 0.44, 0.22, 0.58), Vector3(18.0, 0.0, dir_x * -68.0), metal_mat, root)
	arm_diag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var drop_tip := Vector3(dir_x * 0.88, -0.02, 0.72)
	var elbow := _create_cylinder("GooseneckDrop", 0.026, 0.22, drop_tip + Vector3(0.0, 0.10, 0.0), Vector3.ZERO, metal_mat, root)
	elbow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var shade := _create_cylinder("GooseneckShade", 0.22, 0.14, drop_tip - Vector3(0.0, 0.02, 0.0), Vector3.ZERO, metal_mat, root)
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bulb_mat := _make_emissive_mat(light_col.lightened(0.30), light_col, 2.2)
	var bulb := _create_cylinder("GooseneckBulb", 0.065, 0.13, drop_tip - Vector3(0.0, 0.14, 0.0), Vector3.ZERO, bulb_mat, root)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Industrial wire cage guard ring
	var cage := _create_cylinder("GooseneckCageRim", 0.13, 0.025, drop_tip - Vector3(0.0, 0.22, 0.0), Vector3.ZERO, metal_mat, root)
	cage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var spot := SpotLight3D.new()
	spot.name = "GooseneckSpot"
	spot.light_color = light_col
	spot.light_energy = 3.2
	spot.spot_range = 9.5
	spot.spot_angle = 48.0
	spot.spot_attenuation = 1.25
	spot.light_volumetric_fog_energy = 0.55
	spot.shadow_enabled = false
	spot.position = drop_tip - Vector3(0.0, 0.16, 0.0)
	spot.rotation_degrees = Vector3(-68.0, dir_x * -24.0, 0.0)
	root.add_child(spot)

	var fill := OmniLight3D.new()
	fill.name = "GooseneckWarmPool"
	fill.light_color = light_col
	fill.light_energy = 1.65
	fill.omni_range = 6.8
	fill.light_volumetric_fog_energy = 0.0
	fill.shadow_enabled = false
	fill.position = drop_tip - Vector3(0.0, 0.22, -0.10)
	root.add_child(fill)


func _spawn_projecting_blade_sign(
	sign_name: String,
	glyphs: Array,
	sub_label: String,
	pos: Vector3,
	accent: Color,
	bg: Color = Color("#12090c")
) -> Node3D:
	## Spawns a Tokyo/Beijing double-sided perpendicular projecting vertical blade sign jutting forward (+Z) from a storefront wall.
	var root := Node3D.new()
	root.name = sign_name
	root.position = pos
	root.add_to_group("projecting_blade_signs")
	_world_root.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	var cab_h := 2.35
	var cab_d := 0.86
	var cab_t := 0.14
	var cab := _create_visual_box("BladeCabinet", Vector3(cab_t, cab_h, cab_d), Vector3(0.0, 0.0, cab_d * 0.5), metal_mat, root)
	cab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for by_off in [-cab_h * 0.34, cab_h * 0.34]:
		var strut := _create_visual_box("BladeMountStrut_%d" % int(by_off * 10), Vector3(0.08, 0.08, 0.42), Vector3(0.0, by_off, -0.14), metal_mat, root)
		strut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var face_mat := PixelArtFactory.create_chinatown_sign_material(glyphs, sub_label, accent, bg, true, 0.85)
	for side_dir in [-1.0, 1.0]:
		var qm := QuadMesh.new()
		qm.size = Vector2(cab_d - 0.10, cab_h - 0.12)
		var face := MeshInstance3D.new()
		face.name = "BladeFace_%s" % ("R" if side_dir > 0.0 else "L")
		face.mesh = qm
		face.material_override = face_mat
		face.position = Vector3(side_dir * (cab_t * 0.5 + 0.01), 0.0, cab_d * 0.5)
		face.rotation_degrees.y = 90.0 if side_dir > 0.0 else -90.0
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(face)

	var edge_trim := _create_visual_box("BladeFrontTrim", Vector3(cab_t + 0.02, cab_h - 0.14, 0.04), Vector3(0.0, 0.0, cab_d + 0.01), _make_emissive_mat(accent, accent, 0.90), root)
	edge_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


func _spawn_striped_awning(
	awning_name: String,
	width: float,
	pos: Vector3,
	col_a: Color,
	col_b: Color,
	depth: float = 0.95
) -> Node3D:
	## Spawns a striped cloth night-market awning canopy with scalloped front valance and tension tie-rods.
	var root := Node3D.new()
	root.name = awning_name
	root.position = pos
	root.add_to_group("striped_awnings")
	_world_root.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	var aw_mat := PixelArtFactory.get_striped_awning_material(col_a, col_b)
	var canopy := _create_visual_box("AwningSlope", Vector3(width, 0.08, depth), Vector3(0.0, 0.0, 0.0), aw_mat, root)
	canopy.rotation_degrees.x = 18.0
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var valance := _create_visual_box("AwningValance", Vector3(width, 0.22, 0.05), Vector3(0.0, -0.22, depth * 0.46), aw_mat, root)
	valance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var front_bar := _create_cylinder("AwningFrontBar", 0.025, width, Vector3(0.0, -0.14, depth * 0.46), Vector3(0.0, 0.0, 90.0), metal_mat, root)
	front_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for rod_x in [-width * 0.42, width * 0.42]:
		var rod := _create_cylinder("AwningRod_%d" % int(rod_x * 10), 0.02, depth * 0.85, Vector3(rod_x, 0.14, 0.0), Vector3(72.0, 0.0, 0.0), metal_mat, root)
		rod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


func _spawn_parked_scooter(scooter_name: String, pos: Vector3, body_col: Color, dir_x: float = 1.0) -> void:
	## Spawns a compact parked electric courier scooter beside a night-market storefront curb.
	var root := Node3D.new()
	root.name = scooter_name
	root.position = pos
	root.rotation_degrees.y = 0.0 if dir_x >= 0.0 else 180.0
	root.add_to_group("parked_scooters")
	_props_root.add_child(root)

	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color("#12161c")
	tire_mat.roughness = 0.88
	var paint_mat := StandardMaterial3D.new()
	paint_mat.albedo_color = body_col
	paint_mat.roughness = 0.42
	paint_mat.metallic = 0.35
	var metal_mat := PixelArtFactory.get_metal_material()

	for wx in [-0.46, 0.46]:
		var wheel := _create_cylinder("Wheel_%d" % int(wx * 10), 0.21, 0.11, Vector3(wx, 0.21, 0.0), Vector3(90.0, 0.0, 0.0), tire_mat, root)
		wheel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box("FrameFloor", Vector3(0.68, 0.12, 0.28), Vector3(0.0, 0.26, 0.0), metal_mat, root)
	_create_visual_box("RearCowling", Vector3(0.56, 0.32, 0.34), Vector3(-0.28, 0.46, 0.0), paint_mat, root)
	_create_visual_box("SeatPad", Vector3(0.46, 0.08, 0.26), Vector3(-0.22, 0.64, 0.0), tire_mat, root)
	var neck := _create_visual_box("FrontApron", Vector3(0.24, 0.56, 0.30), Vector3(0.36, 0.52, 0.0), paint_mat, root)
	neck.rotation_degrees.z = 14.0
	_create_cylinder("Handlebars", 0.025, 0.48, Vector3(0.30, 0.88, 0.0), Vector3(90.0, 0.0, 0.0), metal_mat, root)
	_create_visual_box("TailLamp", Vector3(0.05, 0.09, 0.14), Vector3(-0.56, 0.48, 0.0), _make_emissive_mat(Color("#c4333d"), Color("#d43b46"), 0.55), root)


func _spawn_potted_plants_and_crates(group_name: String, pos: Vector3) -> void:
	## Spawns ceramic street planters with evening foliage and stacked drink/produce crates outside storefronts.
	var root := Node3D.new()
	root.name = group_name
	root.position = pos
	_props_root.add_child(root)

	var pot_mat := StandardMaterial3D.new()
	pot_mat.albedo_color = Color("#6e3b2b")
	pot_mat.roughness = 0.82
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color("#245238")
	leaf_mat.roughness = 0.78
	var crate_mat := PixelArtFactory.get_crate_material()

	_create_cylinder("PlanterPot", 0.22, 0.38, Vector3(-0.28, 0.19, 0.0), Vector3.ZERO, pot_mat, root)
	_create_visual_box("PlanterFoliageA", Vector3(0.38, 0.44, 0.34), Vector3(-0.28, 0.54, 0.0), leaf_mat, root)
	_create_visual_box("PlanterFoliageB", Vector3(0.24, 0.34, 0.24), Vector3(-0.22, 0.76, 0.04), leaf_mat, root)
	_create_visual_box("MarketCrateLo", Vector3(0.42, 0.28, 0.36), Vector3(0.28, 0.14, 0.02), crate_mat, root)
	_create_visual_box("MarketCrateHi", Vector3(0.36, 0.24, 0.30), Vector3(0.30, 0.40, 0.02), crate_mat, root)


func _get_metro_rumble_stream() -> AudioStreamWAV:
	## Lazily generates and caches a seamless low-pass rail rumble + rhythmic joint pulse for background Metro trains.
	if _metro_rumble_stream != null:
		return _metro_rumble_stream

	var mix_rate := 11025
	var duration := 1.5
	var samples := int(float(mix_rate) * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var lp := 0.0
	var seed_val: int = 41923
	for i in range(samples):
		seed_val = (seed_val * 1103515245 + 12345) & 0x7fffffff
		var white := (float(seed_val % 2000) / 1000.0) - 1.0
		lp = lp * 0.91 + white * 0.09
		var t := float(i) / float(mix_rate)
		var hum := sin(TAU * 52.0 * t) * 0.38 + sin(TAU * 78.0 * t) * 0.22
		# Subtle double-beat rail-joint click-clack every ~0.75s
		var cycle := fmod(t, 0.75)
		var joint := 0.0
		if cycle < 0.04:
			joint = sin(TAU * 130.0 * cycle) * exp(-cycle * 65.0) * 0.35
		elif cycle > 0.14 and cycle < 0.18:
			var dt := cycle - 0.14
			joint = sin(TAU * 124.0 * dt) * exp(-dt * 65.0) * 0.28
		var v := clampf((lp * 0.45 + hum * 0.35 + joint) * 0.35, -0.95, 0.95)
		var s16 := int(round(v * 32767.0))
		data[i * 2] = s16 & 0xff
		data[i * 2 + 1] = (s16 >> 8) & 0xff

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = samples
	wav.data = data
	_metro_rumble_stream = wav
	return _metro_rumble_stream


func _spawn_sanctuary_trailhead_archway() -> void:
	## Far-west Iconic Weathered Ancient Mossy Stone Torii / Monolith Sky-Gate at X = -154.0.
	## Bridges the Golden-Hour Outskirts farmland organically into Cloudhaven Sky-Citadel (eden_sanctuary.tscn).
	var gate_x := -154.6
	var gate_z := -2.85
	var gate_gy := get_outskirts_ground_y(gate_x, gate_z)
	var gate_root := Node3D.new()
	gate_root.name = "SanctuaryTrailheadArchway"
	gate_root.position = Vector3(gate_x, gate_gy, gate_z)
	gate_root.rotation_degrees = Vector3(0.0, 14.0, 0.0)
	_world_root.add_child(gate_root)

	# Chiseled weathered dark mossy basalt-stone shader (reuses sanctuary_stone.gdshader tuned to ancient dark basalt!)
	var basalt_mat := ShaderMaterial.new()
	basalt_mat.shader = preload("res://shaders/sanctuary_stone.gdshader")
	basalt_mat.set_shader_parameter("limestone_color", Color("#595b5c"))
	basalt_mat.set_shader_parameter("weathered_color", Color("#2c2f33"))
	basalt_mat.set_shader_parameter("moss_color", Color("#325e32"))
	basalt_mat.set_shader_parameter("moss_amount", 0.64)
	basalt_mat.set_shader_parameter("rune_intensity", 0.42)

	var basalt_cap_mat := ShaderMaterial.new()
	basalt_cap_mat.shader = preload("res://shaders/sanctuary_stone.gdshader")
	basalt_cap_mat.set_shader_parameter("limestone_color", Color("#474a4d"))
	basalt_cap_mat.set_shader_parameter("weathered_color", Color("#222529"))
	basalt_cap_mat.set_shader_parameter("moss_color", Color("#2f5c30"))
	basalt_cap_mat.set_shader_parameter("moss_amount", 0.72)
	basalt_cap_mat.set_shader_parameter("rune_intensity", 0.25)

	var rune_cyan_gold := _make_emissive_mat(Color("#76d4c4"), Color("#4bc2b0"), 0.72)
	var rune_gold := _make_emissive_mat(Color("#e8c87a"), Color("#cf9b42"), 0.68)
	var lantern_core_mat := _make_emissive_mat(Color("#fff3c2"), Color("#ffbe52"), 2.15)

	# 1. Three Weathered Chiseled Basalt Stone Threshold Steps rising gently into the Torii opening
	var step_specs := [
		{"w": 5.8, "h": 0.10, "d": 1.15, "y": -0.02, "z": 1.55},
		{"w": 5.3, "h": 0.14, "d": 1.05, "y": 0.05, "z": 0.72},
		{"w": 4.9, "h": 0.18, "d": 1.35, "y": 0.12, "z": -0.10},
	]
	for si in range(step_specs.size()):
		var ss: Dictionary = step_specs[si]
		var sb := _create_visual_box(
			"ToriiStep_%d" % si,
			Vector3(float(ss["w"]), float(ss["h"]), float(ss["d"])),
			Vector3(0.0, float(ss["y"]), float(ss["z"])),
			basalt_mat,
			gate_root
		)
		sb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. Twin Sculpted Battered Chiseled Basalt Torii Monolith Pillars (Hashira) + Kamebara Plinth Bases
	var pillar_x := 2.25
	var pillar_h := 4.85
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var px: float = side * pillar_x
		# Heavy stone plinth base (Kamebara) grounded below step top
		_create_visual_box("ToriiPlinthBot_%d" % int(side), Vector3(1.22, 0.34, 1.22), Vector3(px, 0.14, 0.0), basalt_cap_mat, gate_root)
		_create_visual_box("ToriiPlinthTop_%d" % int(side), Vector3(0.96, 0.24, 0.96), Vector3(px, 0.42, 0.0), basalt_mat, gate_root)
		# Monolithic slightly inward-battered carved basalt pillar
		var pil := _create_visual_box("ToriiPillar_%d" % int(side), Vector3(0.68, pillar_h, 0.72), Vector3(px - side * 0.10, 0.42 + pillar_h * 0.5, 0.0), basalt_mat, gate_root)
		pil.rotation_degrees.z = side * 2.2
		# Upper collar stone (Daiwa) crowning each pillar
		_create_visual_box("ToriiCollar_%d" % int(side), Vector3(0.86, 0.22, 0.86), Vector3(px - side * 0.20, 5.18, 0.0), basalt_cap_mat, gate_root)

		# Subtle faintly glowing cyan-gold carved runic inscriptions recessed cleanly along pillar faces
		for ri in range(4):
			var ry := 1.45 + float(ri) * 0.72
			var rx := (px - side * 0.10) - side * 0.342 + side * (ry - 2.6) * 0.036
			var rmat := rune_cyan_gold if (ri % 2 == 0) else rune_gold
			var glyph := _create_visual_box("ToriiRune_%d_%d" % [int(side), ri], Vector3(0.02, 0.26, 0.06), Vector3(rx, ry, 0.10), rmat, gate_root)
			glyph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Delicate slender vertical + horizontal carved front-face runic inscription
			var f_x := px - side * 0.10 + side * (ry - 2.6) * 0.036
			var fglyph_v := _create_visual_box("ToriiFrontRuneV_%d_%d" % [int(side), ri], Vector3(0.035, 0.22, 0.02), Vector3(f_x, ry, 0.362), rmat, gate_root)
			fglyph_v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var fglyph_h := _create_visual_box("ToriiFrontRuneH_%d_%d" % [int(side), ri], Vector3(0.11, 0.028, 0.02), Vector3(f_x, ry + (0.04 if ri % 2 == 0 else -0.04), 0.362), rmat, gate_root)
			fglyph_h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Flanking Carved Stone Lanterns (Toro) on either side of the 3 stone steps!
		var lx: float = side * 3.35
		var lz: float = 1.05
		var toro_y := -0.08
		_create_visual_box("ToroBase_%d" % int(side), Vector3(0.68, 0.22, 0.68), Vector3(lx, toro_y + 0.11, lz), basalt_cap_mat, gate_root)
		_create_cylinder("ToroShaft_%d" % int(side), 0.17, 0.86, Vector3(lx, toro_y + 0.64, lz), Vector3.ZERO, basalt_mat, gate_root)
		_create_visual_box("ToroPlatform_%d" % int(side), Vector3(0.60, 0.16, 0.60), Vector3(lx, toro_y + 1.12, lz), basalt_mat, gate_root)
		# Carved fire-box corner mullions + warm glowing core
		_create_visual_box("ToroCore_%d" % int(side), Vector3(0.30, 0.36, 0.30), Vector3(lx, toro_y + 1.38, lz), lantern_core_mat, gate_root)
		for mx in [-0.19, 0.19]:
			for mz in [-0.19, 0.19]:
				_create_visual_box("ToroBar_%d_%d_%d" % [int(side), int(mx * 10), int(mz * 10)], Vector3(0.06, 0.38, 0.06), Vector3(lx + mx, toro_y + 1.38, lz + mz), basalt_cap_mat, gate_root)
		# Sweeping tiered stone umbrella roof cap (Kasa) + lotus finial (Hoju)
		_create_visual_box("ToroRoofLow_%d" % int(side), Vector3(0.84, 0.12, 0.84), Vector3(lx, toro_y + 1.62, lz), basalt_cap_mat, gate_root)
		_create_visual_box("ToroRoofMid_%d" % int(side), Vector3(0.56, 0.14, 0.56), Vector3(lx, toro_y + 1.74, lz), basalt_cap_mat, gate_root)
		_create_visual_box("ToroFinial_%d" % int(side), Vector3(0.20, 0.18, 0.20), Vector3(lx, toro_y + 1.88, lz), basalt_mat, gate_root)
		var toro_pt := OmniLight3D.new()
		toro_pt.name = "ToroLight_%d" % int(side)
		toro_pt.light_color = Color("#ffbd59")
		toro_pt.light_energy = 1.65
		toro_pt.omni_range = 6.8
		toro_pt.light_volumetric_fog_energy = 0.08
		toro_pt.shadow_enabled = false
		toro_pt.position = Vector3(lx, toro_y + 1.42, lz + 0.32)
		gate_root.add_child(toro_pt)
		_fire_lights.append(toro_pt)

	# 3. Secondary Piercing Tie-Beam (Nuki) + Carved Central Strut Tablet (Gakuzuka)
	_create_visual_box("ToriiNukiBeam", Vector3(6.25, 0.36, 0.44), Vector3(0.0, 4.38, 0.0), basalt_mat, gate_root)
	# Protruding carved wooden/stone wedges (Kusabi) at both pillar intersections
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		_create_visual_box("ToriiWedge_%d" % int(side), Vector3(0.26, 0.52, 0.56), Vector3(side * 2.08, 4.38, 0.0), basalt_cap_mat, gate_root)
	# Central carved stone tablet between Nuki and Kasagi
	_create_visual_box("ToriiGakuzuka", Vector3(1.55, 0.72, 0.46), Vector3(0.0, 4.86, 0.06), basalt_cap_mat, gate_root)
	var plaque_bg := StandardMaterial3D.new()
	plaque_bg.albedo_color = Color("#161b1e")
	plaque_bg.roughness = 0.52
	_create_visual_box("ToriiPlaquePlate", Vector3(1.38, 0.46, 0.06), Vector3(0.0, 4.86, 0.30), plaque_bg, gate_root)
	var arch_lbl := Label3D.new()
	arch_lbl.name = "SanctuaryArchLabel"
	arch_lbl.text = "CLOUDHAVEN\nSKY-GATE"
	arch_lbl.font_size = 24
	arch_lbl.line_spacing = -4.0
	arch_lbl.pixel_size = 0.0050
	arch_lbl.modulate = Color("#ffeeb8")
	arch_lbl.outline_size = 5
	arch_lbl.outline_modulate = Color(0.04, 0.08, 0.09, 0.98)
	arch_lbl.shaded = false
	arch_lbl.position = Vector3(0.0, 4.86, 0.345)
	gate_root.add_child(arch_lbl)

	# 4. Sweeping Gracefully Upturned Top Crossbeam (Shimaki + Kasagi) draped in hanging moss!
	_create_visual_box("ToriiShimaki", Vector3(5.95, 0.28, 0.68), Vector3(0.0, 5.26, 0.0), basalt_mat, gate_root)
	_create_visual_box("ToriiKasagiCenter", Vector3(4.90, 0.34, 0.92), Vector3(0.0, 5.54, 0.0), basalt_cap_mat, gate_root)
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var wing := _create_visual_box("ToriiKasagiWing_%d" % int(side), Vector3(1.85, 0.32, 0.88), Vector3(side * 3.10, 5.69, 0.0), basalt_cap_mat, gate_root)
		wing.rotation_degrees.z = side * 11.5
		var tip := _create_visual_box("ToriiKasagiTip_%d" % int(side), Vector3(0.65, 0.28, 0.82), Vector3(side * 4.08, 5.93, 0.0), basalt_cap_mat, gate_root)
		tip.rotation_degrees.z = side * 20.0

	# Draped hanging organic moss tufts & vine curtains along the sweeping Kasagi crossbeam (alpha-cut foliage, ZERO pale sticks!)
	var moss_card_mat := ShaderMaterial.new()
	moss_card_mat.shader = preload("res://shaders/outskirts_wheat_sway.gdshader")
	moss_card_mat.set_shader_parameter("wheat_tex", PixelArtFactory.get_outskirts_grass_texture(1))
	moss_card_mat.set_shader_parameter("base_color", Color("#17331a"))
	moss_card_mat.set_shader_parameter("mid_color", Color("#2a5428"))
	moss_card_mat.set_shader_parameter("tip_color", Color("#4e7a3b"))
	moss_card_mat.set_shader_parameter("backlight_color", Color("#87a84a"))
	moss_card_mat.set_shader_parameter("sway_amount", 0.07)
	moss_card_mat.set_shader_parameter("wind_speed", 1.8)
	moss_card_mat.set_shader_parameter("backlight_strength", 0.22)
	moss_card_mat.set_shader_parameter("interact_strength", 0.0)
	for mx_v in [-3.15, -2.15, -1.25, 1.15, 2.25, 3.20]:
		var mx: float = float(mx_v)
		var mlen := 0.56 + fmod(absf(mx) * 0.37, 0.44)
		var base_beam_y := 5.42 if absf(mx) < 2.6 else 5.58
		# Soft hanging moss curtain draped down from the Kasagi underside (rotated 180 deg so root stays pinned at top!)
		var hang := MeshInstance3D.new()
		hang.name = "ToriiMossHang_%d" % int(mx * 100)
		var hqm := QuadMesh.new()
		hqm.size = Vector2(0.76, mlen)
		hang.mesh = hqm
		hang.material_override = moss_card_mat
		hang.position = Vector3(mx, base_beam_y - mlen * 0.42, 0.44)
		hang.rotation_degrees = Vector3(0.0, float(int(mx * 17) % 24 - 12), 180.0)
		hang.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gate_root.add_child(hang)
		# Soft moss cushion resting atop the Kasagi beam
		var top_moss := MeshInstance3D.new()
		top_moss.name = "ToriiMossTop_%d" % int(mx * 100)
		var tqm := QuadMesh.new()
		tqm.size = Vector2(0.92, 0.42)
		top_moss.mesh = tqm
		top_moss.material_override = moss_card_mat
		top_moss.position = Vector3(mx, (5.72 if absf(mx) < 2.6 else 5.88) + 0.06, 0.24)
		top_moss.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gate_root.add_child(top_moss)

	# 5. Fluttering Weathered Red-and-Gold Prayer Ribbons swaying in the sunset breeze along the Nuki tie-beam!
	var white_img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	white_img.fill(Color.WHITE)
	var white_tex := ImageTexture.create_from_image(white_img)
	var ribbon_xs := [-2.75, -1.55, -1.05, 1.05, 1.58, 2.75]
	var ribbon_palette := [Color("#b8372a"), Color("#e0a63b"), Color("#9e2c22"), Color("#e8bd54")]
	for rbi in range(ribbon_xs.size()):
		var rx := float(ribbon_xs[rbi])
		var rcol: Color = ribbon_palette[rbi % ribbon_palette.size()] as Color
		var rlen := 0.72 + float(rbi % 3) * 0.18
		var rmat := ShaderMaterial.new()
		rmat.shader = preload("res://shaders/outskirts_wheat_sway.gdshader")
		rmat.set_shader_parameter("wheat_tex", white_tex)
		rmat.set_shader_parameter("base_color", rcol.darkened(0.22))
		rmat.set_shader_parameter("mid_color", rcol)
		rmat.set_shader_parameter("tip_color", rcol.lightened(0.22))
		rmat.set_shader_parameter("backlight_color", Color("#ffcf6e"))
		rmat.set_shader_parameter("sway_amount", 0.22)
		rmat.set_shader_parameter("wind_speed", 2.9)
		rmat.set_shader_parameter("backlight_strength", 0.42)
		rmat.set_shader_parameter("interact_strength", 0.0)
		var rqm := QuadMesh.new()
		rqm.size = Vector2(0.14, rlen)
		var rib := MeshInstance3D.new()
		rib.name = "ToriiPrayerRibbon_%d" % rbi
		rib.mesh = rqm
		rib.material_override = rmat
		rib.position = Vector3(rx, 4.22 - rlen * 0.5, 0.26)
		rib.rotation_degrees = Vector3(0.0, 0.0, 180.0)
		rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gate_root.add_child(rib)

	# 6. Soft Shimmering Translucent Golden-Azure Mist Veil inside the Torii Archway (signals Sky-City passage!)
	var mist_shader := Shader.new()
	mist_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

float mhash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float mnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mhash(i), mhash(i + vec2(1.0, 0.0)), u.x),
		mix(mhash(i + vec2(0.0, 1.0)), mhash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void fragment() {
	float edge_x = pow(smoothstep(0.04, 0.32, UV.x) * (1.0 - smoothstep(0.68, 0.96, UV.x)), 1.45);
	float edge_y = smoothstep(0.03, 0.24, UV.y) * (1.0 - smoothstep(0.74, 0.98, UV.y));
	float mask = edge_x * edge_y;

	float wisp1 = mnoise(vec2(UV.x * 3.8 + sin(TIME * 0.45 + UV.y * 2.5) * 0.35, UV.y * 3.2 + TIME * 0.38));
	float wisp2 = mnoise(vec2(UV.x * 7.2 - TIME * 0.22, UV.y * 5.8 + TIME * 0.62));
	float wisp = clamp(wisp1 * 0.62 + wisp2 * 0.38, 0.0, 1.0);

	// Warm sunset gold near base/outer rim blending upward into ethereal Cloudhaven sky-azure!
	vec3 gold_col = vec3(1.00, 0.78, 0.38);
	vec3 azure_col = vec3(0.46, 0.84, 1.00);
	float height_t = clamp(1.0 - UV.y, 0.0, 1.0);
	float core_t = smoothstep(0.16, 0.78, height_t) * smoothstep(0.18, 0.78, edge_x);
	vec3 col = mix(gold_col, azure_col, core_t * 0.74 + wisp2 * 0.16);
	float shimmer = 0.84 + 0.16 * sin(TIME * 1.4 + UV.y * 6.0);

	ALBEDO = col * (0.98 + 0.22 * wisp);
	ALPHA = mask * (0.14 + 0.28 * wisp) * shimmer;
}
"""
	var mist_mat := ShaderMaterial.new()
	mist_mat.shader = mist_shader
	var mist_qm := QuadMesh.new()
	mist_qm.size = Vector2(3.85, 4.10)
	var mist_inst := MeshInstance3D.new()
	mist_inst.name = "ToriiSkyMistVeil"
	mist_inst.mesh = mist_qm
	mist_inst.material_override = mist_mat
	mist_inst.position = Vector3(0.0, 2.22, -0.04)
	mist_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gate_root.add_child(mist_inst)

	# Soft warm golden-azure portal illumination inside the Torii archway
	var arch_light := OmniLight3D.new()
	arch_light.name = "SanctuaryArchGlow"
	arch_light.light_color = Color("#ffe3a8")
	arch_light.light_energy = 1.95
	arch_light.omni_range = 9.5
	arch_light.light_volumetric_fog_energy = 0.16
	arch_light.position = Vector3(0.0, 2.55, 0.65)
	gate_root.add_child(arch_light)

	var sky_hint_light := OmniLight3D.new()
	sky_hint_light.name = "ToriiSkyMistLight"
	sky_hint_light.light_color = Color("#88d8ff")
	sky_hint_light.light_energy = 1.10
	sky_hint_light.omni_range = 6.5
	sky_hint_light.light_volumetric_fog_energy = 0.10
	sky_hint_light.shadow_enabled = false
	sky_hint_light.position = Vector3(0.0, 2.95, -0.45)
	gate_root.add_child(sky_hint_light)

	# Warm floating golden-azure motes drifting gently around the ancient Sky-Gate
	if DisplayServer.get_name() != "headless":
		var ff := GPUParticles3D.new()
		ff.name = "SanctuaryArchFireflies"
		ff.amount = 38
		ff.lifetime = 3.4
		ff.preprocess = 2.0
		ff.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 7, 8))
		var proc := ParticleProcessMaterial.new()
		proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		proc.emission_box_extents = Vector3(2.3, 2.2, 1.2)
		proc.direction = Vector3(0.12, 0.62, 0.04)
		proc.spread = 42.0
		proc.gravity = Vector3(0.0, 0.08, 0.0)
		proc.initial_velocity_min = 0.16
		proc.initial_velocity_max = 0.44
		proc.scale_min = 0.65
		proc.scale_max = 1.25
		ff.process_material = proc
		var fmesh := QuadMesh.new()
		fmesh.size = Vector2(0.08, 0.08)
		var fmat := StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.albedo_color = Color("#fff2b8")
		fmat.emission_enabled = true
		fmat.emission = Color("#9ce2ff")
		fmat.emission_energy_multiplier = 2.0
		fmesh.material = fmat
		ff.draw_pass_1 = fmesh
		ff.position = Vector3(0.0, 2.2, 0.45)
		gate_root.add_child(ff)

	# Interactive trigger wired cleanly through ZoneManager + SaveManager (EXACT X = -154.0 preserved!)
	_spawn_prop(InteractableProp.PropKind.SANCTUARY_PORTAL, Vector3(-154.0, 0.0, -0.55), {
		"title": "ENTER CLOUDHAVEN SKY-CITADEL",
		"target_zone_id": "eden_sanctuary"
	})
