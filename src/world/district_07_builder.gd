class_name District07Builder
extends Node3D

## Builds Act 2 standalone map — "DISTRICT 07: ELEVATED HIGHWAY & NEON SLUMS" (~270m, X: -15 .. +255):
## 1. Sub-Zone 1 (X: -15..+35): D07 Elevated Metro Platform, Turnstiles, Schedule Kiosk, Return Metro Terminal (X=-6.0) & Broker Nyx (X=+24.0)
## 2. Sub-Zone 2 (X: +35..+115): Stacked Neon Slums, Recessed PBR Windows, Bustling Noodle/Parts Market & Playable Elevated Steel Catwalk Tier (Y=3.5)
## 3. Sub-Zone 3 (X: +115..+195): Collapsed Elevated Highway, Overturned Convoy (Z<=-2.4), Ambush Wreckage & Convoy Blackbox (X=+162.0)
## 4. Sub-Zone 4 (X: +195..+255): Lazarus Substation, High-Voltage Conduits, Capacitor Banks & EXO-COMMANDER VARKEN Boss Arena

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
const WORLD_MAX_X: float = 255.0
const CATWALK_Y: float = 3.5
const SIDEWALK_Y: float = 0.14

var _world_root: Node3D
var _props_root: Node3D
var _entities_root: Node3D
var _backdrop_root: Node3D

var _fire_lights: Array[OmniLight3D] = []
var _flicker_lights: Array[OmniLight3D] = []
var _arc_lights: Array[OmniLight3D] = []
var _arc_mats: Array[StandardMaterial3D] = []
var _beacon_mats: Array[StandardMaterial3D] = []
var _amber_beacon_mats: Array[StandardMaterial3D] = []
var _spinning_fans: Array[Node3D] = []
var _arc_filaments: Array[MeshInstance3D] = []
var _hover_traffic: Array[Dictionary] = []
var _slum_gate: InteractableProp = null
var _skyline_backdrop: SkylineBackdropBuilder = null
var _fx_time: float = 0.0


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
	_spinning_fans.clear()
	_arc_filaments.clear()
	_hover_traffic.clear()
	_slum_gate = null
	if _skyline_backdrop == null:
		_skyline_backdrop = SKYLINE_BACKDROP_SCRIPT.new()
	_skyline_backdrop.clear()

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
	_build_subzone_1_metro_platform()
	_build_subzone_2_neon_slums()
	_build_subzone_3_collapsed_highway()
	_build_subzone_4_lazarus_substation()
	_build_streetlamps_and_cables()
	_build_atmosphere_and_foreground_framing()
	_build_parallax_skyline()
	_register_zone_spawn_markers()

	return Vector3(-4.0, 0.05, -0.3)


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
		"act2_district07": Vector3(-4.0, 0.05, -0.3),
		"d07_platform": Vector3(-4.0, 0.05, -0.3),
		"d07_slums": Vector3(44.0, 0.05, -0.3),
		"d07_highway": Vector3(122.0, 0.05, -0.3),
		"d07_substation": Vector3(204.0, 0.05, -0.3)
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


func _process(delta: float) -> void:
	_fx_time += delta

	for i in range(_fire_lights.size()):
		var fl := _fire_lights[i]
		if is_instance_valid(fl):
			var flick := 0.82 + 0.24 * sin(_fx_time * (11.2 + float(i) * 2.1)) + 0.14 * sin(_fx_time * 21.5 + float(i))
			fl.light_energy = 2.0 * flick

	for i in range(_flicker_lights.size()):
		var sl := _flicker_lights[i]
		if is_instance_valid(sl):
			var w := sin(_fx_time * (6.4 + float(i) * 2.7)) + 0.55 * sin(_fx_time * 18.7 + float(i) * 1.9)
			sl.light_energy = 2.65 if w > -0.72 else 0.78

	for i in range(_arc_lights.size()):
		var al := _arc_lights[i]
		if is_instance_valid(al):
			var pulse := 0.72 + 0.28 * sin(_fx_time * (9.5 + float(i) * 3.3)) + 0.22 * maxf(0.0, sin(_fx_time * 29.0 + float(i) * 2.1))
			al.light_energy = 2.35 * pulse

	for i in range(_arc_mats.size()):
		var am := _arc_mats[i]
		if am != null:
			am.emission_energy_multiplier = 0.88 + 0.34 * maxf(0.0, sin(_fx_time * 12.0 + float(i) * 1.7))

	for i in range(_beacon_mats.size()):
		var bm := _beacon_mats[i]
		if bm != null:
			var p := 0.25 + 0.75 * maxf(0.0, sin(_fx_time * 3.2 + float(i) * 1.3))
			bm.emission_energy_multiplier = 0.5 + 1.5 * p

	for i in range(_amber_beacon_mats.size()):
		var abm := _amber_beacon_mats[i]
		if abm != null:
			var blink := 1.0 if sin(_fx_time * (4.8 + float(i % 3) * 0.6) + float(i) * 1.7) > -0.1 else 0.18
			abm.emission_energy_multiplier = 1.75 * blink

	for i in range(_spinning_fans.size()):
		var fan := _spinning_fans[i]
		if is_instance_valid(fan):
			fan.rotation.z -= delta * (4.4 + float(i % 3) * 1.35)

	for i in range(_arc_filaments.size()):
		var fil := _arc_filaments[i]
		if is_instance_valid(fil):
			var trigger := sin(_fx_time * (19.0 + float(i) * 4.3)) + sin(_fx_time * 37.0 + float(i) * 2.1)
			fil.visible = trigger > 0.78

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

	if _skyline_backdrop != null:
		_skyline_backdrop.update_fx(delta, _get_active_camera_x())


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


# ==============================================================================
# CORE ROADWAY, WET ASPHALT & BOUNDS (X = -15 .. +255)
# ==============================================================================

func _build_road_and_bounds() -> void:
	var asphalt_mat := PixelArtFactory.get_asphalt_material()
	var bg_asphalt := PixelArtFactory.get_bg_asphalt_material()
	var conc_mat := PixelArtFactory.get_concrete_material()
	var metal_mat := PixelArtFactory.get_metal_material()

	# Main playable rain-slick wet asphalt street (X = -20..+260, length 280m)
	_create_solid_block("D07WetAsphaltRoad", Vector3(280.0, 0.8, 7.6), Vector3(120.0, -0.4, 0.4), asphalt_mat)
	# Rear sidewalk curb & overpass deck skirt (top surface Y = SIDEWALK_Y = 0.14, Z = -1.95 .. -6.35)
	_create_visual_box("D07RearSidewalk", Vector3(284.0, 0.16, 4.4), Vector3(120.0, 0.06, -4.15), conc_mat)
	_create_visual_box("D07CurbLip", Vector3(284.0, 0.14, 0.26), Vector3(120.0, 0.07, -1.96), conc_mat)
	# Wide background wet roadway & viaduct drop apron so camera never exposes empty void
	_create_visual_box("D07BgRoadApron", Vector3(340.0, 0.5, 24.0), Vector3(120.0, -0.30, -16.5), bg_asphalt, _backdrop_root)
	_create_visual_box("D07FrontApron", Vector3(290.0, 0.5, 8.0), Vector3(120.0, -0.32, 7.8), bg_asphalt, _backdrop_root)
	# Elevated overpass deck underside skirt along the front edge
	_create_visual_box("D07OverpassSideBeam", Vector3(284.0, 1.35, 0.55), Vector3(120.0, -0.78, 4.25), conc_mat, _backdrop_root)

	# Depth corridor walls & west/east boundary bulkheads
	var bounds := StaticBody3D.new()
	bounds.name = "D07DepthBounds"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	_world_root.add_child(bounds)
	_add_collider_box(bounds, Vector3(284.0, 14.0, 0.4), Vector3(120.0, 6.0, -2.02))
	_add_collider_box(bounds, Vector3(284.0, 14.0, 0.4), Vector3(120.0, 6.0, 1.25))
	_add_collider_box(bounds, Vector3(1.0, 14.0, 8.0), Vector3(WORLD_MIN_X - 0.5, 6.0, -0.3))
	_add_collider_box(bounds, Vector3(1.0, 14.0, 8.0), Vector3(WORLD_MAX_X + 0.5, 6.0, -0.3))

	# West & East physical architectural end walls
	_create_visual_box("D07WestEndBulkhead", Vector3(1.4, 8.5, 7.6), Vector3(WORLD_MIN_X - 0.7, 4.25, -1.2), conc_mat)
	_create_visual_box("D07EastEndBulkhead", Vector3(1.4, 10.5, 8.4), Vector3(WORLD_MAX_X + 0.7, 5.25, -1.4), metal_mat)


# ==============================================================================
# SUB-ZONE 1: D07 ELEVATED METRO PLATFORM & CHECKPOINT (X = -15 .. +35)
# ==============================================================================

func _build_subzone_1_metro_platform() -> void:
	var conc_mat := PixelArtFactory.get_concrete_material()
	var metal_mat := PixelArtFactory.get_metal_material()
	var corr_slate := PixelArtFactory.create_corrugated_container_material(Color("#2d3642"))
	var corr_amber := PixelArtFactory.create_corrugated_container_material(Color("#544032"))

	# Rear elevated metro station concourse wall & security glazing bays (X = -15 .. +20)
	_create_visual_box("MetroBackWallMain", Vector3(36.0, 6.0, 1.2), Vector3(2.5, 3.0, -4.35), conc_mat)
	_create_visual_box("MetroBackParapet", Vector3(18.0, 1.25, 0.45), Vector3(27.0, 0.65, -3.70), conc_mat)
	_spawn_chain_link_fence(Vector3(27.0, 1.25, -3.70), 17.6, 1.45)

	# Recessed architectural concourse windows & service junction boxes along rear metro wall
	for mwx in [-9.2, -1.8, 5.6]:
		District07Dressing.spawn_recessed_window(
			_world_root,
			"MetroConcourseWin_%d" % int(mwx),
			Vector3(mwx, 3.65, -3.74),
			2.4,
			1.25,
			"lit_cyan" if mwx < 0.0 else "lit_amber",
			Color("#5caeb8") if mwx < 0.0 else Color("#d99a4e"),
			mwx * 1.3 + 2.1
		)
	District07Dressing.spawn_wall_junction_box(_world_root, "MetroJBox_W", Vector3(-13.8, 1.85, -3.74), Color("#4ecdc4"))
	District07Dressing.spawn_wall_junction_box(_world_root, "MetroJBox_E", Vector3(8.5, 1.85, -3.74), Color("#ffae52"))
	District07Dressing.spawn_drainpipe(_world_root, "MetroDrain_W", -14.2, SIDEWALK_Y, 5.3, -3.74)
	District07Dressing.spawn_drainpipe(_world_root, "MetroDrain_E", 19.8, SIDEWALK_Y, 5.3, -3.74)

	# Overhead Ribbed Steel Metro Canopy (X = -14.5 .. +19.5, Y = 5.4)
	_create_visual_box("MetroCanopyDeck", Vector3(34.5, 0.34, 6.4), Vector3(2.5, 5.45, -1.8), metal_mat)
	_create_visual_box("MetroCanopyFascia", Vector3(34.8, 0.42, 0.24), Vector3(2.5, 5.32, 1.45), corr_slate)
	for px in [-13.0, -5.5, 2.0, 9.5, 17.0]:
		_create_visual_box("MetroCol_%d" % int(px), Vector3(0.46, 5.4, 0.46), Vector3(px, 2.7, -3.35), metal_mat)
		_create_visual_box("MetroColFoot_%d" % int(px), Vector3(0.74, 0.45, 0.74), Vector3(px, 0.225, -3.35), conc_mat)
		_create_visual_box("MetroRib_%d" % int(px), Vector3(0.28, 0.38, 6.2), Vector3(px, 5.18, -1.8), metal_mat)

	# Overhead Metro Platform Tube Lights (warm sodium-amber + cool transit cyan)
	for li in range(5):
		var lx := -10.5 + float(li) * 7.2
		var is_cyan := (li == 0 or li == 1)
		var lcol := Color("#5ce8e0") if is_cyan else Color("#ffb466")
		var tube_mat := _make_emissive_mat(lcol.lightened(0.2), lcol, 1.25)
		var tube := _create_visual_box("MetroTube_%d" % li, Vector3(2.2, 0.08, 0.16), Vector3(lx, 5.12, -0.9), tube_mat)
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pl := OmniLight3D.new()
		pl.light_color = lcol
		pl.light_energy = 2.15
		pl.omni_range = 10.5
		pl.light_volumetric_fog_energy = 0.18
		pl.position = Vector3(lx, 4.75, -0.35)
		_world_root.add_child(pl)

	# Glowing District 07 Arrival Signage (mounted cleanly clear of columns & kiosks)
	_spawn_weathered_sign("Sign_D07Overpass", "D07 // OVERPASS", Vector3(0.8, 4.35, -3.02), Vector2(6.4, 1.15), Color("#ffae52"), Color("#0d1520"))
	_spawn_weathered_sign("Sign_MetroReturn", "METRO -> SEC 04", Vector3(-6.0, 3.15, -3.02), Vector2(5.2, 0.90), Color("#4ecdc4"), Color("#0a141e"))
	_spawn_weathered_sign("Sign_Checkpoint", "CHECKPOINT 07-A", Vector3(24.0, 4.15, -2.75), Vector2(5.0, 0.88), Color("#5ce8e0"), Color("#0b131d"))

	# === NEW SUB-ZONE 1 LIVING METRO PLATFORM DRESSING (STRICTLY Z <= -2.40, GROUNDED AT SIDEWALK_Y) ===
	# Weathered Ticket Turnstiles framing the west metro boarding gate
	District07Dressing.spawn_ticket_turnstiles(_world_root, Vector3(-9.2, SIDEWALK_Y, -2.85), 3)
	# Glowing Transit Departure Schedule Kiosk
	District07Dressing.spawn_departure_kiosk(_world_root, Vector3(0.8, SIDEWALK_Y, -3.08))
	# Commuter Benches along platform rear sidewalk
	District07Dressing.spawn_street_bench(_world_root, "PlatformBench_W", Vector3(-2.6, SIDEWALK_Y, -2.92))
	District07Dressing.spawn_street_bench(_world_root, "PlatformBench_M", Vector3(5.6, SIDEWALK_Y, -3.10))
	District07Dressing.spawn_street_bench(_world_root, "PlatformBench_E", Vector3(19.6, SIDEWALK_Y, -2.88))
	# Vending Machines with subtle warm/cyan hum lights
	District07Dressing.spawn_vending_machine(_world_root, "PlatformVending_W", Vector3(-11.8, SIDEWALK_Y, -3.28), Color("#5ce8e0"), "METRO-CAFE")
	District07Dressing.spawn_vending_machine(_world_root, "PlatformVending_E", Vector3(15.4, SIDEWALK_Y, -3.28), Color("#ffae52"), "SYNTH-BREW")

	# Umbrella-Sheltered Security Checkpoint Booth (X = 11.5, Z = -3.35 -> front face Z = -2.55 <= -2.4!)
	_create_visual_box("CheckpointBoothBody", Vector3(3.4, 2.85, 1.6), Vector3(11.5, 1.425, -3.35), corr_slate)
	_create_visual_box("CheckpointBoothRoof", Vector3(3.9, 0.22, 2.1), Vector3(11.5, 2.95, -3.22), metal_mat)
	District07Dressing.spawn_recessed_window(
		_world_root,
		"CheckpointBoothWin",
		Vector3(11.5, 1.85, -2.55),
		2.35,
		1.05,
		"lit_amber",
		Color("#e8a85a"),
		1.7
	)
	District07Dressing.spawn_facade_awning(
		_world_root,
		"CheckpointUmbrellaShelter",
		Vector3(11.5, 2.88, -2.55),
		3.8,
		0.86,
		Color("#243947"),
		Color("#141c24"),
		false
	)
	District07Dressing.spawn_wall_ac_unit(_world_root, "CheckpointBoothAC", Vector3(13.65, 2.15, -3.74), _spinning_fans)

	# Stacked Courier Crates, Coiled Cables & Reflective Curb Puddles (Z <= -2.55)
	_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(-4.0, SIDEWALK_Y, -3.05), 8.0)
	_spawn_clutter_prop("Clutter_CoiledCable", Vector3(13.7, SIDEWALK_Y, -2.72), -15.0)
	_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(17.8, SIDEWALK_Y, -3.02), -10.0)
	_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(27.8, SIDEWALK_Y, -2.85), 14.0)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "PlatformCurbClutter_E", Vector3(33.2, SIDEWALK_Y, -2.85), 1)
	District07Dressing.spawn_curb_puddle(_world_root, "MetroPuddle_1", Vector3(2.5, 0.015, -2.45), Vector2(3.2, 0.72), Color("#264652"))
	District07Dressing.spawn_curb_puddle(_world_root, "MetroPuddle_2", Vector3(21.5, 0.015, -2.45), Vector2(2.8, 0.68), Color("#3d3124"))

	# Broker Nyx's Info Kiosk Awning Shelter (X = 24.2, Z = -3.30 -> front face Z = -2.50 <= -2.4!)
	_create_visual_box("NyxKioskBody", Vector3(4.6, 3.1, 1.6), Vector3(24.2, 1.55, -3.30), corr_amber)
	_create_visual_box("NyxKioskRoof", Vector3(5.2, 0.22, 2.5), Vector3(24.2, 3.18, -2.85), metal_mat)
	District07Dressing.spawn_recessed_window(
		_world_root,
		"NyxKioskWin",
		Vector3(24.2, 1.78, -2.50),
		2.8,
		1.08,
		"lit_cyan",
		Color("#56b8c4"),
		4.3
	)
	var nyx_awning := _create_visual_box("NyxAwning", Vector3(4.8, 0.12, 0.95), Vector3(24.2, 2.86, -2.18), PixelArtFactory.get_striped_awning_material(Color("#1f4d57"), Color("#121a24")))
	nyx_awning.rotation_degrees.x = 18.0
	var nyx_light := OmniLight3D.new()
	nyx_light.light_color = Color("#74e8e0")
	nyx_light.light_energy = 1.9
	nyx_light.omni_range = 7.8
	nyx_light.light_volumetric_fog_energy = 0.14
	nyx_light.position = Vector3(24.0, 2.65, -0.45)
	_world_root.add_child(nyx_light)

	# Return Metro Transit Terminal at X = -6.0 (seamless two-way travel back to Sector 04!)
	var metro_term := _spawn_prop(InteractableProp.PropKind.METRO_TERMINAL, Vector3(-6.0, 0.0, -0.88), {
		"station_id": "act2_district07"
	})
	metro_term.name = "D07ReturnMetroTerminal"
	metro_term.metro_requested.connect(func(sid: String) -> void: metro_requested.emit(sid))

	# Lore Terminal & Starter Supply Cache
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(4.8, 0.0, -1.25), {
		"title": "Overpass Transit Log", "lore_id": "lore_d07_checkpoint"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(17.2, 0.0, -1.22), {
		"title": "Platform Emergency Cache", "scrap": 18, "credits": 45, "stims": 1
	})

	_spawn_burning_drum(Vector3(14.0, SIDEWALK_Y, -2.60))
	_spawn_burning_drum(Vector3(29.4, SIDEWALK_Y, -2.60))

	# Named Informant NPC: Broker Nyx at X = +24.0 (crisp TEXTURE_FILTER_NEAREST CraftPix sprite!)
	_spawn_npc("nyx", "Broker Nyx", "D07 Signal Broker", Vector3(24.0, 0.0, -1.05), {
		"archetype": "broker_nyx",
		"flip_h": true
	})

	# Crisp TEXTURE_FILTER_NEAREST District 07 Faction Ambient NPCs (strictly Z <= -2.48, grounded on sidewalk)
	_spawn_npc("d07_platform_vendor", "Platform Vendor", "D07 Vendor", Vector3(-1.8, SIDEWALK_Y, -2.52), {
		"ambient": true, "archetype": "d07_npc_ramen_chef", "patrol_radius": 0.0, "flip_h": false,
		"bubble_text": "Hot synth-caf! Last cup before the slums!",
		"talk_line": "Metro Line 04 only started pulling in an hour ago. Grab a warm drink before heading east."
	})
	_spawn_npc("d07_cit_1", "Overpass Commuter", "D07 Resident", Vector3(5.2, SIDEWALK_Y, -2.52), {
		"ambient": true, "archetype": "d07_npc_commuter_mask", "patrol_radius": 1.6,
		"bubble_text": "Trains finally running to Sector 04 again...",
		"talk_line": "Didn't think Metro Line 04 would ever open up here. Watch yourself east past the slums."
	})
	_spawn_npc("d07_cit_2", "Slum Scavenger", "D07 Resident", Vector3(31.8, SIDEWALK_Y, -2.52), {
		"ambient": true, "archetype": "d07_npc_scavenger", "patrol_radius": 1.6,
		"bubble_text": "Syndicate convoy went down past the highway!",
		"talk_line": "Heard sirens and plasma blasts on the Collapsed Highway all night. Stay on the catwalk if you want the high ground."
	})
	_spawn_bg_citizen(Vector3(2.85, SIDEWALK_Y, -2.62), 2, false, {
		"axis": "idle", "flip_h": true, "warm_lit": true, "archetype": "d07_npc_mechanic"
	})


# ==============================================================================
# SUB-ZONE 2: STACKED NEON SLUMS & PLAYABLE CATWALK TIER (X = +35 .. +115)
# ==============================================================================

func _build_subzone_2_neon_slums() -> void:
	var brick_mat := PixelArtFactory.get_brick_material()
	var conc_mat := PixelArtFactory.get_concrete_material()
	var metal_mat := PixelArtFactory.get_metal_material()
	var grating_mat := PixelArtFactory.get_deck_grating_material()
	var corr_rust := PixelArtFactory.create_corrugated_container_material(Color("#5c3a2e"))
	var corr_teal := PixelArtFactory.create_corrugated_container_material(Color("#27464e"))
	var corr_slate := PixelArtFactory.create_corrugated_container_material(Color("#323a46"))
	var corr_ochre := PixelArtFactory.create_corrugated_container_material(Color("#5e4b30"))

	# Stacked multi-story corrugated shacks & tenements stepped back to Z = -5.15..-5.70
	# (front wall face at Z = -3.45..-4.00, creating a clean 1.0m..1.4m deep market arcade behind Z <= -2.40!)
	# ZERO flat pink/magenta window colors anywhere — exclusively warm sodium-amber, dim cyan-slate, unlit, shuttered & boarded!
	var shack_specs := [
		{"x": 42.0,  "w": 11.5, "h": 8.6, "z": -5.35, "mat": brick_mat,  "palette": "amber"},
		{"x": 54.0,  "w": 10.5, "h": 7.4, "z": -5.15, "mat": corr_teal,  "palette": "cyan"},
		{"x": 54.5,  "w": 8.2,  "h": 4.2, "z": -5.55, "y_off": 7.4, "mat": corr_rust,  "palette": "amber"},
		{"x": 66.0,  "w": 11.8, "h": 9.8, "z": -5.50, "mat": conc_mat,   "palette": "amber"},
		{"x": 78.5,  "w": 10.8, "h": 7.8, "z": -5.20, "mat": corr_slate, "palette": "mixed"},
		{"x": 78.0,  "w": 7.6,  "h": 4.0, "z": -5.65, "y_off": 7.8, "mat": corr_ochre, "palette": "amber"},
		{"x": 91.0,  "w": 12.2, "h": 9.2, "z": -5.40, "mat": brick_mat,  "palette": "cyan"},
		{"x": 104.0, "w": 11.4, "h": 8.4, "z": -5.25, "mat": corr_rust,  "palette": "amber"},
		{"x": 104.5, "w": 8.0,  "h": 3.8, "z": -5.70, "y_off": 8.4, "mat": corr_teal,  "palette": "cyan"},
	]

	# Cleanly separated Neon Signs mounted strictly onto their own shack facades (zero wall/window/lantern overlap)
	var neon_signs := [
		{"name": "Sign_SlumRamen",  "text": "RAMEN 24H",      "pos": Vector3(42.0, 5.72, -3.50), "sz": Vector2(4.4, 0.86), "col": Color("#ff9e4a")},
		{"name": "Sign_SlumTech",   "text": "NEON SLUMS D07", "pos": Vector3(54.0, 5.58, -3.30), "sz": Vector2(4.6, 0.88), "col": Color("#4ecdc4")},
		{"name": "Sign_SlumSynth",  "text": "SYNTH PAWN",     "pos": Vector3(66.0, 5.75, -3.65), "sz": Vector2(4.4, 0.88), "col": Color("#e87a48")},
		{"name": "Sign_SlumClinic", "text": "CYBER OPTICS",   "pos": Vector3(78.5, 5.65, -3.35), "sz": Vector2(4.5, 0.88), "col": Color("#ffae52")},
		{"name": "Sign_SlumGate",   "text": "HIGHWAY ->",     "pos": Vector3(103.5, 5.62, -3.40), "sz": Vector2(4.2, 0.86), "col": Color("#4ecdc4")},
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

		_create_visual_box("SlumShack_%d" % si, Vector3(sw, sh, 3.4), Vector3(sx, y0 + sh * 0.5, sz), s["mat"] as Material)
		# Roof trim, corrugated lip & rooftop silhouette water tank / vent stacks
		_create_visual_box("SlumRoofLip_%d" % si, Vector3(sw + 0.35, 0.20, 3.65), Vector3(sx, y0 + sh + 0.10, sz + 0.05), metal_mat)
		if y0 > 0.1 or sh >= 9.0:
			_create_cylinder("SlumRoofTank_%d" % si, 0.62, 1.25, Vector3(sx + sw * 0.24, y0 + sh + 0.82, sz - 0.15), Vector3.ZERO, corr_slate)
			_create_visual_box("SlumRoofVent_%d" % si, Vector3(0.75, 0.55, 0.68), Vector3(sx - sw * 0.22, y0 + sh + 0.38, sz + 0.10), metal_mat)

		# Ground-floor recessed corrugated shutter bays & awnings to break up lower facades
		if y0 < 0.1:
			District07Dressing.spawn_drainpipe(_world_root, "SlumDrain_%d" % si, sx - sw * 0.46, SIDEWALK_Y, y0 + sh - 0.15, front_z)
			District07Dressing.spawn_wall_junction_box(_world_root, "SlumJBox_%d" % si, Vector3(sx + sw * 0.43, 1.85, front_z), Color("#ffae52") if si % 2 == 0 else Color("#4ecdc4"))
			if si == 0 or si == 3 or si == 4 or si == 7:
				District07Dressing.spawn_recessed_shutter_bay(_world_root, "SlumShutter_%d" % si, Vector3(sx - sw * 0.24, SIDEWALK_Y, front_z), 2.35, 2.35)
				District07Dressing.spawn_facade_awning(
					_world_root,
					"SlumAwning_%d" % si,
					Vector3(sx - sw * 0.24, 2.62, front_z),
					2.85,
					0.62,
					Color("#3c4a54") if si % 2 == 0 else Color("#5e3c2e"),
					Color("#182028"),
					true
				)

		# Recessed dark-framed multi-pane windows (warm amber, dim cyan-slate, unlit, shuttered & boarded mix)
		var win_ys: Array[float] = []
		if y0 > 0.1:
			win_ys = [y0 + 2.05]
		else:
			win_ys = [4.32, 6.95]
			if sh >= 9.0:
				win_ys.append(8.35)

		for r in range(win_ys.size()):
			var wy: float = win_ys[r]
			if wy + 0.85 > y0 + sh:
				continue
			var x_offs: Array[float] = [-sw * 0.34, 0.0, sw * 0.34]
			for ci in range(x_offs.size()):
				var wx_off: float = x_offs[ci]
				var wx: float = sx + wx_off
				# Skip any window overlapping a neon sign
				var overlaps_sign := false
				for ns_chk in neon_signs:
					var sp: Vector3 = ns_chk["pos"]
					var ssz: Vector2 = ns_chk["sz"]
					if absf(wx - sp.x) < (ssz.x * 0.5 + 0.92) and absf(wy - sp.y) < (ssz.y * 0.5 + 0.95):
						overlaps_sign = true
						break
				if overlaps_sign:
					continue
				# Keep clear behind upper catwalk stalls at X=56.5 and X=90.0 (Y = 3.5..6.0)
				if wy < 6.0 and (absf(wx - 56.5) < 1.85 or absf(wx - 90.0) < 1.85):
					continue

				var mode := _pick_slum_window_mode(si, r, ci, palette)
				var wtint := Color("#e8a454") if mode == "lit_amber" else Color("#52a4b6")
				var w_w := 1.26 if (r == 0 and ci == 1) else 1.16
				var w_h := 1.32
				District07Dressing.spawn_recessed_window(
					_world_root,
					"SlumRecessedWin_%d_%d_%d" % [si, r, ci],
					Vector3(wx, wy, front_z),
					w_w,
					w_h,
					mode,
					wtint,
					float(si) * 3.7 + float(r) * 1.9 + float(ci) * 5.3
				)
				# Add corrugated window hood awnings on select mid-story windows
				if r == 0 and ci == 0 and y0 < 0.1 and (si == 0 or si == 4 or si == 6):
					District07Dressing.spawn_facade_awning(
						_world_root,
						"SlumWinAwning_%d_%d" % [si, ci],
						Vector3(wx, wy + w_h * 0.5 + 0.16, front_z),
						w_w + 0.45,
						0.44,
						Color("#34444e"),
						Color("#182028"),
						true
					)

	# Exterior AC Compressor Boxes with Spinning Fans mounted cleanly on shack facades
	var ac_positions := [
		Vector3(37.8, 5.45, -3.65),
		Vector3(49.8, 4.95, -3.45),
		Vector3(61.5, 5.25, -3.80),
		Vector3(73.8, 5.10, -3.50),
		Vector3(86.0, 5.40, -3.70),
		Vector3(99.2, 4.90, -3.55),
		Vector3(108.5, 6.20, -3.55),
	]
	for ai in range(ac_positions.size()):
		District07Dressing.spawn_wall_ac_unit(_world_root, "SlumWallAC_%d" % ai, ac_positions[ai], _spinning_fans)

	# === STREET-LEVEL BUSTLING SLUM MARKET STALLS & KIOSKS (STRICTLY Z <= -2.40, GROUNDED AT SIDEWALK_Y) ===
	# 1. Ramen & Bao Street Food Stall (X = 43.0)
	District07Dressing.spawn_slum_food_stall(
		_world_root, "SlumStall_Ramen43", Vector3(43.0, SIDEWALK_Y, -3.02),
		Color("#e88c3e"), ["RAMEN_A", "RAMEN_B"], "NOODLES", true, true, false
	)
	_spawn_bg_citizen(Vector3(43.0, SIDEWALK_Y, -3.32), 2, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_ramen_chef"})

	# 2. Detailed Synth-Parts / Noodle Kiosk (Blender .glb) at X = 55.5
	_spawn_slum_kiosk_glb(Vector3(55.5, SIDEWALK_Y, -3.22), Color("#ff9e4a"), true)
	_spawn_bg_citizen(Vector3(55.5, SIDEWALK_Y, -3.15), 1, false, {"axis": "idle", "flip_h": true, "warm_lit": true, "archetype": "d07_npc_mechanic"})

	# 3. Wok & Skewers Night-Market Food Stall (X = 68.5)
	District07Dressing.spawn_slum_food_stall(
		_world_root, "SlumStall_Wok68", Vector3(68.5, SIDEWALK_Y, -3.02),
		Color("#d95b43"), ["NOODLE_A", "NOODLE_B"], "WOK BAR", true, true, false
	)
	_spawn_bg_citizen(Vector3(68.5, SIDEWALK_Y, -3.32), 3, false, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_ramen_chef"})

	# 4. Detailed Cyber-Mods Kiosk (Blender .glb) at X = 88.5
	_spawn_slum_kiosk_glb(Vector3(88.5, SIDEWALK_Y, -3.22), Color("#4ecdc4"), false)
	_spawn_bg_citizen(Vector3(88.5, SIDEWALK_Y, -3.15), 0, false, {"axis": "idle", "flip_h": true, "warm_lit": true, "archetype": "d07_npc_mechanic"})

	# 5. East Overpass Synth-Tea & Noodle Cart (X = 101.8)
	District07Dressing.spawn_slum_food_stall(
		_world_root, "SlumStall_Tea101", Vector3(101.8, SIDEWALK_Y, -3.02),
		Color("#54c4bc"), ["RAMEN_A", "NOODLE_B"], "SYNTH TEA", true, true, false
	)

	# === CURBSIDE SLUM CLUTTER, VENDING MACHINES, PALLETS, DUMPSTERS & PUDDLES (STRICTLY Z <= -2.45) ===
	District07Dressing.spawn_vending_machine(_world_root, "SlumVending_47", Vector3(47.4, SIDEWALK_Y, -3.22), Color("#ffae52"), "RAMEN-CUP")
	District07Dressing.spawn_vending_machine(_world_root, "SlumVending_74", Vector3(74.8, SIDEWALK_Y, -3.16), Color("#4ecdc4"), "CYBER-COLA")
	District07Dressing.spawn_vending_machine(_world_root, "SlumVending_95", Vector3(95.2, SIDEWALK_Y, -3.22), Color("#e87a48"), "STIM-VEND")

	District07Dressing.spawn_curb_clutter_cluster(_world_root, "SlumCurbClutter_39", Vector3(38.8, SIDEWALK_Y, -2.78), 0)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "SlumCurbClutter_61", Vector3(61.0, SIDEWALK_Y, -2.82), 1)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "SlumCurbClutter_82", Vector3(82.2, SIDEWALK_Y, -2.78), 2)
	District07Dressing.spawn_curb_clutter_cluster(_world_root, "SlumCurbClutter_106", Vector3(106.8, SIDEWALK_Y, -2.82), 0)

	var dumpster := PixelArtFactory.load_model_instance("alley_dumpster")
	if dumpster != null:
		dumpster.name = "SlumDumpster_84"
		dumpster.position = Vector3(84.4, SIDEWALK_Y, -3.18)
		dumpster.rotation_degrees.y = 6.0
		dumpster.add_to_group("d07_decorative_props")
		_world_root.add_child(dumpster)

	# Reflective Curb Puddles mirroring overhead market stalls & neon signs
	District07Dressing.spawn_curb_puddle(_world_root, "SlumPuddle_43", Vector3(43.2, 0.015, -2.44), Vector2(3.4, 0.76), Color("#3f2e1f"))
	District07Dressing.spawn_curb_puddle(_world_root, "SlumPuddle_56", Vector3(56.0, 0.015, -2.44), Vector2(3.6, 0.74), Color("#1e3d44"))
	District07Dressing.spawn_curb_puddle(_world_root, "SlumPuddle_69", Vector3(68.8, 0.015, -2.44), Vector2(3.2, 0.78), Color("#422822"))
	District07Dressing.spawn_curb_puddle(_world_root, "SlumPuddle_89", Vector3(88.8, 0.015, -2.44), Vector2(3.6, 0.74), Color("#1d3e48"))

	# Spawn clean, unobstructed Neon Signs
	for ns in neon_signs:
		var npos: Vector3 = ns["pos"]
		var ncol: Color = ns["col"]
		var ssz_v: Vector2 = ns["sz"]
		var snode := _spawn_weathered_sign(str(ns["name"]), str(ns["text"]), npos, ssz_v, ncol, Color("#0b121c"))
		var nl := OmniLight3D.new()
		nl.light_color = ncol
		nl.light_energy = 1.45
		nl.omni_range = 7.5
		nl.light_volumetric_fog_energy = 0.12
		nl.position = npos + Vector3(0.0, -0.45, 1.35)
		_world_root.add_child(nl)

	# === OVERHEAD SAGGING BUNDLED POWER CABLES & GLOWING LANTERN STRINGS (CLEAR OF SIGNS & CATWALK) ===
	District07Dressing.spawn_bundled_power_cables(_world_root, Vector3(36.5, 6.95, -3.20), Vector3(54.0, 6.75, -3.05), 0.45, 3)
	District07Dressing.spawn_bundled_power_cables(_world_root, Vector3(54.0, 7.05, -3.10), Vector3(78.5, 6.95, -3.10), 0.52, 3)
	District07Dressing.spawn_bundled_power_cables(_world_root, Vector3(78.5, 7.00, -3.10), Vector3(109.0, 6.85, -3.15), 0.55, 3)

	# Upper market lantern strings (above catwalk headroom & clear of neon signs)
	District07Dressing.spawn_lantern_string(_world_root, "D07LanternString_W", Vector3(37.5, 6.65, -2.65), Vector3(48.5, 6.55, -2.55), 6, 0.36)
	District07Dressing.spawn_lantern_string(_world_root, "D07LanternString_M1", Vector3(58.5, 6.72, -2.65), Vector3(72.5, 6.78, -2.65), 7, 0.40)
	District07Dressing.spawn_lantern_string(_world_root, "D07LanternString_M2", Vector3(83.5, 6.70, -2.65), Vector3(97.5, 6.65, -2.65), 7, 0.38)
	# Under-catwalk warm market arcade lantern strings (Y = 3.08, strictly Z = -2.65 behind combat lane, illuminating street-level market gaps!)
	District07Dressing.spawn_lantern_string(_world_root, "D07ArcadeLanterns_W", Vector3(57.5, 3.12, -2.68), Vector3(66.5, 3.12, -2.68), 5, 0.22)
	District07Dressing.spawn_lantern_string(_world_root, "D07ArcadeLanterns_E", Vector3(71.2, 3.12, -2.68), Vector3(85.5, 3.12, -2.68), 7, 0.24)
	_spawn_hanging_lantern_wire(Vector3(48.2, 7.35, -2.65), 4.0)
	_spawn_hanging_lantern_wire(Vector3(72.2, 7.45, -2.65), -5.0)
	_spawn_hanging_lantern_wire(Vector3(96.5, 7.25, -2.65), 3.0)

	# === PLAYABLE ELEVATED STEEL CATWALK TIER (Y = 3.5, X = 48.0 .. 104.0) ===
	# Left half (48.0..73.0), Ladder pass-through landing (73.0..75.0), Right half (75.0..104.0)
	_create_solid_block("SlumCatwalkDeckW", Vector3(25.0, 0.24, 2.25), Vector3(60.5, CATWALK_Y - 0.12, -0.85), grating_mat)
	var catwalk_landing := _create_pass_through_slab("SlumCatwalkLadderLanding", Vector3(2.0, 0.24, 2.25), Vector3(74.0, CATWALK_Y - 0.12, -0.85), grating_mat)
	_create_solid_block("SlumCatwalkDeckE", Vector3(29.0, 0.24, 2.25), Vector3(89.5, CATWALK_Y - 0.12, -0.85), grating_mat)

	# Steel Support Columns, Back Safety Fencing & Under-Catwalk Amber Strips
	for cx in [49.0, 58.0, 67.0, 77.0, 86.0, 95.0, 103.0]:
		_create_visual_box("CatwalkCol_%d" % int(cx), Vector3(0.24, CATWALK_Y - 0.12, 0.24), Vector3(cx, (CATWALK_Y - 0.12) * 0.5, -1.85), metal_mat)
		_create_visual_box("CatwalkFoot_%d" % int(cx), Vector3(0.42, 0.18, 0.42), Vector3(cx, 0.09, -1.85), conc_mat)
	_spawn_chain_link_fence(Vector3(76.0, CATWALK_Y, -1.94), 56.0, 0.96)

	# Upper Catwalk-Edge Market Stalls on cantilevered rear steel ledges strictly behind Z <= -2.40 (ZERO catwalk collision!)
	for u_stall in [
		{"x": 56.5, "name": "CatwalkStall_Ramen", "col": Color("#e88c3e"), "glyphs": ["RAMEN_A", "RAMEN_B"], "lbl": "SKY RAMEN", "steam": true, "arch": "d07_npc_ramen_chef"},
		{"x": 90.0, "name": "CatwalkStall_Parts", "col": Color("#4ecdc4"), "glyphs": ["NOODLE_A", "RAMEN_B"], "lbl": "SYNTH TECH", "steam": false, "arch": "d07_npc_mechanic"},
	]:
		var ux: float = float(u_stall["x"])
		_create_visual_box(str(u_stall["name"]) + "_Ledge", Vector3(3.6, 0.18, 1.35), Vector3(ux, CATWALK_Y - 0.09, -2.98), grating_mat)
		District07Dressing.spawn_slum_food_stall(
			_world_root,
			str(u_stall["name"]),
			Vector3(ux, CATWALK_Y, -2.95),
			u_stall["col"] as Color,
			u_stall["glyphs"] as Array,
			str(u_stall["lbl"]),
			false,
			bool(u_stall["steam"]),
			true
		)
		_spawn_bg_citizen(Vector3(ux, CATWALK_Y, -3.26), int(ux) % 4, false, {
			"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": str(u_stall["arch"])
		})

	for ulx in [52.0, 61.5, 71.0, 80.5, 90.0, 99.0]:
		var ul := OmniLight3D.new()
		ul.light_color = Color("#ffae52")
		ul.light_energy = 1.65
		ul.omni_range = 8.6
		ul.light_volumetric_fog_energy = 0.08
		ul.position = Vector3(ulx, CATWALK_Y - 0.42, -0.95)
		_world_root.add_child(ul)

	# Playable Walkable Stairs/Ramps up to Catwalk Tier (Y = 0.0 -> 3.5) at West (X=41..48) and East (X=104..111)
	_build_walkable_catwalk_stairs("WestCatwalkRamp", 41.0, 48.0, 0.0, CATWALK_Y, -0.85)
	_build_walkable_catwalk_stairs("EastCatwalkRamp", 111.0, 104.0, 0.0, CATWALK_Y, -0.85)

	# Mid-span Ladder at X = 74.0 (Y = 0.0 -> 3.5)
	_spawn_ladder(74.0, 0.0, CATWALK_Y, -0.85, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "SLUM CATWALK TIER",
		"bracket_depth": 0.45,
		"pass_through_body": catwalk_landing
	})

	# Catwalk Loot Crates, Lore Terminal & Hackable Security Relay ([Q])
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(51.5, CATWALK_Y, -1.35), {
		"title": "Slum Catwalk Note", "lore_id": "lore_d07_slums"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(61.5, CATWALK_Y, -1.25), {
		"title": "Catwalk Smuggler Crate", "scrap": 24, "credits": 65, "chips": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(95.5, CATWALK_Y, -1.25), {
		"title": "Overpass Tech Stash", "scrap": 22, "credits": 55, "chips": 1, "stims": 1
	})

	# Lower Laser Security Gantry (X = 94.0, Y = 0.0) linked to Upper Catwalk Security Relay (X = 82.0, Y = 3.5)!
	_slum_gate = _spawn_prop(InteractableProp.PropKind.HACKABLE_GATE, Vector3(94.0, 0.0, 0.0), {
		"ram_cost": 2
	})
	_slum_gate.name = "D07SlumLaserGantry"

	var catwalk_relay := _spawn_prop(InteractableProp.PropKind.JUNCTION_BOX, Vector3(82.0, CATWALK_Y, -1.35), {
		"ram_cost": 1, "action_label": "HACK SLUM RELAY"
	})
	catwalk_relay.name = "D07CatwalkSecurityRelay"
	catwalk_relay.junction_hacked.connect(_on_catwalk_relay_hacked)

	# Street-level Slum Loot Crate & Burning Drums (strictly Z <= -2.55!)
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(64.5, 0.0, -1.30), {
		"title": "Alley Salvage Crate", "scrap": 18, "credits": 40
	})
	_spawn_burning_drum(Vector3(46.2, SIDEWALK_Y, -2.58))
	_spawn_burning_drum(Vector3(79.2, SIDEWALK_Y, -2.58))

	# === 6 AMBIENT SLUM RESIDENTS / SCAVENGERS (STRICTLY Z = -2.48..-2.62, ZERO COMBAT INTERFERENCE) ===
	_spawn_npc("d07_noodle_patron", "Noodle Patron", "D07 Resident", Vector3(43.2, SIDEWALK_Y, -2.50), {
		"ambient": true, "archetype": "d07_npc_commuter_mask", "patrol_radius": 0.0,
		"bubble_text": "Syndicate sealed the street gate at X=94. Relay's upstairs!",
		"talk_line": "Take the steel stairs onto the catwalk if you don't want to burn 2 RAM on that laser gantry."
	})
	_spawn_npc("d07_slum_res_1", "Overpass Commuter", "D07 Resident", Vector3(51.2, SIDEWALK_Y, -2.52), {
		"ambient": true, "archetype": "d07_npc_commuter_mask", "patrol_radius": 2.0,
		"bubble_text": "Fresh synth-parts on the catwalk if you can dodge the patrols.",
		"talk_line": "Keep your head down — Highway Marauders sweep the main lane every hour."
	})
	_spawn_npc("d07_slum_res_2", "Market Scavenger", "D07 Resident", Vector3(63.2, SIDEWALK_Y, -2.52), {
		"ambient": true, "archetype": "d07_npc_scavenger", "patrol_radius": 2.2,
		"bubble_text": "Acid rain's chewing right through the viaduct cables...",
		"talk_line": "If you're heading toward the Collapsed Highway, check behind the overturned carrier."
	})
	_spawn_bg_citizen(Vector3(76.2, SIDEWALK_Y, -2.56), 2, false, {"axis": "x", "span": 1.6, "speed": 0.85, "warm_lit": true, "archetype": "d07_npc_scavenger"})
	_spawn_bg_citizen(Vector3(84.6, SIDEWALK_Y, -2.56), 1, false, {"axis": "x", "span": 1.8, "speed": 0.95, "warm_lit": true, "archetype": "d07_npc_mechanic"})
	_spawn_bg_citizen(Vector3(97.6, SIDEWALK_Y, -2.56), 3, false, {"axis": "idle", "flip_h": true, "warm_lit": true, "archetype": "d07_npc_commuter_mask"})

	# District 07 Rust-Scrap Marauder Patrols & Industrial Welder Drone (strictly clamped catwalk enemy!)
	_spawn_enforcer(Vector3(50.5, 0.0, -0.3), "d07_marauder", "SLUM ENFORCER")
	_spawn_enforcer(Vector3(69.5, 0.0, -0.3), "d07_marauder", "SLUM ENFORCER")
	_spawn_enforcer(Vector3(80.5, CATWALK_Y, -0.75), "d07_marauder", "SLUM ENFORCER")
	_spawn_enforcer(Vector3(86.0, 0.0, -0.3), "d07_marauder", "SLUM ENFORCER")
	_spawn_drone(Vector3(105.0, 2.05, -0.3))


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
	return "lit_amber" if (h % 4 != 0) else "lit_cyan"


func _spawn_slum_kiosk_glb(pos: Vector3, light_col: Color, with_steam: bool) -> void:
	var kiosk := PixelArtFactory.load_model_instance("shop_kiosk_detailed")
	if kiosk != null:
		kiosk.name = "SlumNoodleKiosk_%d" % int(pos.x)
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
	kl.light_energy = 1.85
	kl.omni_range = 7.8
	kl.light_volumetric_fog_energy = 0.14
	kl.position = Vector3(pos.x, 2.35, -0.85)
	_world_root.add_child(kl)


func _on_catwalk_relay_hacked() -> void:
	if _slum_gate != null and is_instance_valid(_slum_gate):
		_slum_gate.remote_disable()
	GameState.push_notification("SLUM SECURITY RELAY OVERRIDDEN — STREET LASER GANTRY DISABLED!")


# ==============================================================================
# SUB-ZONE 3: COLLAPSED ELEVATED HIGHWAY & CONVOY WRECKAGE (X = +115 .. +195)
# ==============================================================================

func _build_subzone_3_collapsed_highway() -> void:
	var conc_mat := PixelArtFactory.get_concrete_material()
	var metal_mat := PixelArtFactory.get_metal_material()
	var dark_armor := PixelArtFactory.create_corrugated_container_material(Color("#36414f"))
	var rubble_mat := District07Dressing.make_matte_mat(Color("#2e353d"), 0.90, 0.08)

	# Massive Weathered Concrete Overpass Pillars rising into the smoky sky (Z = -4.45 & -10.5)
	for px in [120.0, 138.0, 156.0, 174.0, 190.0]:
		_create_visual_box("HighwayPierF_%d" % int(px), Vector3(2.3, 17.0, 2.2), Vector3(px, 8.5, -4.45), conc_mat)
		_create_visual_box("HighwayPierCapF_%d" % int(px), Vector3(3.6, 0.95, 2.8), Vector3(px, 8.4, -4.45), conc_mat)
		_create_visual_box("HighwayPierB_%d" % int(px), Vector3(2.6, 19.0, 2.6), Vector3(px + 3.0, 9.5, -10.5), conc_mat, _backdrop_root)

	# Upper Intact & Collapsed/Tilted Concrete Highway Deck Spans (Y = 7.65 .. 8.85, Z = -5.6)
	_create_visual_box("HighwayDeckWest", Vector3(26.0, 1.05, 6.2), Vector3(128.0, 8.85, -5.8), conc_mat)
	var broken_slab_a := _create_visual_box("HighwayDeckCollapseA", Vector3(20.0, 0.95, 5.6), Vector3(151.0, 7.65, -5.5), conc_mat)
	broken_slab_a.rotation_degrees = Vector3(4.0, 0.0, -11.5)
	var broken_slab_b := _create_visual_box("HighwayDeckCollapseB", Vector3(18.0, 0.95, 5.6), Vector3(172.0, 8.15, -5.7), conc_mat)
	broken_slab_b.rotation_degrees = Vector3(-3.0, 0.0, 8.5)
	_create_visual_box("HighwayDeckEast", Vector3(18.0, 1.05, 6.2), Vector3(189.0, 8.85, -5.8), conc_mat)

	# Exposed bent steel I-beams & dense cracked concrete jersey barriers (strictly behind Z <= -2.42!)
	for rx in [145.0, 157.0, 166.0, 175.0]:
		var rebar := _create_visual_box("HighwayRebar_%d" % int(rx), Vector3(3.4, 0.14, 0.14), Vector3(rx, 6.4, -3.25), metal_mat)
		rebar.rotation_degrees = Vector3(0.0, 12.0, -28.0)

	var chevron_mat := District07Dressing.make_matte_mat(Color("#b87c2a"), 0.78, 0.12)
	for jx in [117.5, 122.0, 127.5, 131.5, 143.5, 148.0, 165.0, 169.5, 176.5, 183.0, 188.0]:
		var jb := _create_visual_box("JerseyBarrier_%d" % int(jx * 10), Vector3(2.8, 0.88, 0.50), Vector3(jx, SIDEWALK_Y + 0.44, -2.55), conc_mat)
		jb.rotation_degrees.y = 7.0 if (int(jx) % 2 == 0) else -9.0
		jb.add_to_group("d07_decorative_props")
		if int(jx) % 3 == 0:
			var chev := _create_visual_box("JerseyStripe_%d" % int(jx * 10), Vector3(2.1, 0.14, 0.54), Vector3(0.0, 0.22, 0.0), chevron_mat, jb)
			chev.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Cracked concrete rubble chunks tucked at base
		var rub := _create_visual_box("HighwayRubble_%d" % int(jx * 10), Vector3(0.75, 0.30, 0.55), Vector3(jx + 1.45, SIDEWALK_Y + 0.14, -2.68), rubble_mat)
		rub.rotation_degrees = Vector3(8.0, float(int(jx) % 5) * 14.0, -6.0)
		rub.add_to_group("d07_decorative_props")

	# Flashing Amber Road-Hazard Flares / Beacons across the ambush zone (strictly Z <= -2.45)
	for bi in range(7):
		var bx := 119.5 + float(bi) * 11.2
		District07Dressing.spawn_road_hazard_beacon(
			_world_root,
			"HighwayHazardBeacon_%d" % bi,
			Vector3(bx, SIDEWALK_Y, -2.48 if bi % 2 == 0 else -2.68),
			_amber_beacon_mats,
			(bi % 2 == 0)
		)

	# Scattered Syndicate Supply Cases & Tactical Ambush Clutter (strictly Z <= -2.60)
	District07Dressing.spawn_syndicate_supply_cases(_world_root, "SyndicateCases_150", Vector3(150.2, SIDEWALK_Y, -2.88), 11.0)
	District07Dressing.spawn_syndicate_supply_cases(_world_root, "SyndicateCases_161", Vector3(161.2, SIDEWALK_Y, -2.92), -14.0)
	District07Dressing.spawn_syndicate_supply_cases(_world_root, "SyndicateCases_171", Vector3(171.5, SIDEWALK_Y, -2.85), 6.0)
	_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(129.5, SIDEWALK_Y, -2.95), -12.0)
	_spawn_clutter_prop("Clutter_CoiledCable", Vector3(153.2, SIDEWALK_Y, -2.62), 20.0)
	_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(185.5, SIDEWALK_Y, -2.92), 9.0)

	# Burning / Smoking Wreckage Barrels filling the ambush zone (strictly Z <= -2.60)
	_spawn_burning_drum(Vector3(124.2, SIDEWALK_Y, -2.68), true)
	_spawn_burning_drum(Vector3(146.5, SIDEWALK_Y, -2.68), true)
	_spawn_burning_drum(Vector3(167.8, SIDEWALK_Y, -2.68), true)
	_spawn_burning_drum(Vector3(184.2, SIDEWALK_Y, -2.68), true)

	# Flickering Sodium Highway Floodlights + Volumetric Warm Beams
	for fi in range(5):
		var fx := 123.0 + float(fi) * 16.5
		_create_visual_box("HighwayFloodPole_%d" % fi, Vector3(0.24, 6.8, 0.24), Vector3(fx, 3.4, -2.85), metal_mat)
		_create_visual_box("HighwayFloodHead_%d" % fi, Vector3(1.15, 0.28, 0.55), Vector3(fx, 6.82, -2.55), metal_mat)
		var lens_mat := _make_emissive_mat(Color("#ffd188"), Color("#ff9a3d"), 1.6)
		var lens := _create_visual_box("HighwayFloodLens_%d" % fi, Vector3(0.95, 0.10, 0.36), Vector3(fx, 6.66, -2.50), lens_mat)
		lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fl := OmniLight3D.new()
		fl.light_color = Color("#ff9f47")
		fl.light_energy = 2.65
		fl.omni_range = 14.5
		fl.light_volumetric_fog_energy = 0.28
		fl.position = Vector3(fx, 6.1, -0.95)
		_world_root.add_child(fl)
		if fi == 1 or fi == 3:
			_flicker_lights.append(fl)

	# Drifting Ash & Ember Particles floating in the Sodium Floodlight Beams
	District07Dressing.spawn_highway_ash_embers(_world_root, "HighwayAshEmbers_W", Vector3(135.0, 2.8, -2.6), 26.0)
	District07Dressing.spawn_highway_ash_embers(_world_root, "HighwayAshEmbers_C", Vector3(158.0, 2.9, -2.6), 28.0)
	District07Dressing.spawn_highway_ash_embers(_world_root, "HighwayAshEmbers_E", Vector3(181.0, 2.8, -2.6), 24.0)

	# Abandoned Civilian Hover-Sedan Wrecks & Escort Cruiser strictly in back lane (Z <= -3.45!)
	_spawn_wrecked_car(Vector3(125.5, SIDEWALK_Y, -3.85), Color("#4a3228"), -18.0, true)
	_spawn_wrecked_car(Vector3(135.5, SIDEWALK_Y, -3.55), Color("#1e2733"), 14.0, false)
	_spawn_wrecked_car(Vector3(179.0, SIDEWALK_Y, -3.75), Color("#263842"), 16.0, true)

	# Overturned Smoking Syndicate Armored Convoy Vehicle strictly behind combat lane (Z = -3.65 <= -2.4!)
	_spawn_overturned_convoy(Vector3(156.5, 0.0, -3.65), dark_armor, metal_mat)

	# Cleanly Spaced Highway Signage + Tilted Overhead Directional Gantry ("EXIT 07 // LAZARUS GRID")
	_spawn_weathered_sign("Sign_HighwayWarn", "ROUTE 07 // OUT", Vector3(126.5, 5.10, -3.35), Vector2(4.6, 0.90), Color("#ff9e4a"), Color("#0c131c"))
	District07Dressing.spawn_tilted_highway_gantry_sign(_world_root, Vector3(148.5, 4.95, -3.45))
	_spawn_weathered_sign("Sign_ConvoyTag", "CONVOY LAZARUS", Vector3(162.0, 4.60, -3.35), Vector2(5.0, 0.92), Color("#ff5c6c"), Color("#0d121a"))

	# Glowing Interactive Convoy Blackbox Terminal at X = +162.0 (Act 2 Quest 2 Target!)
	var blackbox := _spawn_prop(InteractableProp.PropKind.CONVOY_BLACKBOX, Vector3(162.0, 0.0, -1.15), {
		"title": "Convoy Blackbox Terminal"
	})
	blackbox.name = "D07ConvoyBlackboxTerminal"

	# Highway Loot Crates & Ambush Wave (Drone + Enforcers)
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(141.0, 0.0, -1.25), {
		"title": "Convoy Escort Crate", "scrap": 24, "credits": 70, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(179.5, 0.0, -1.25), {
		"title": "Syndicate Ordnance Case", "scrap": 28, "credits": 85, "chips": 1
	})

	_spawn_enforcer(Vector3(132.0, 0.0, -0.3), "d07_marauder", "HIGHWAY MARAUDER")
	_spawn_drone(Vector3(146.5, 2.05, -0.3))
	_spawn_enforcer(Vector3(152.0, 0.0, -0.3), "d07_marauder", "HIGHWAY MARAUDER")
	_spawn_enforcer(Vector3(173.5, 0.0, -0.3), "d07_marauder", "HIGHWAY MARAUDER")
	_spawn_drone(Vector3(182.0, 2.10, -0.3))


func _spawn_overturned_convoy(pos: Vector3, armor_mat: Material, metal_mat: Material) -> void:
	var convoy := Node3D.new()
	convoy.name = "OverturnedSyndicateConvoy"
	convoy.position = pos
	convoy.add_to_group("d07_vehicles")
	convoy.add_to_group("d07_decorative_props")
	_world_root.add_child(convoy)

	# Rolled armored carrier hull tilted 22 deg, staying strictly behind Z <= -2.4
	var hull_pivot := Node3D.new()
	hull_pivot.position = Vector3(0.0, 1.15, 0.0)
	hull_pivot.rotation_degrees = Vector3(22.0, -7.0, -9.0)
	convoy.add_child(hull_pivot)

	_create_visual_box("ConvoyChassis", Vector3(8.6, 2.2, 2.1), Vector3.ZERO, armor_mat, hull_pivot)
	_create_visual_box("ConvoyCab", Vector3(2.4, 1.7, 1.95), Vector3(4.9, -0.15, 0.0), metal_mat, hull_pivot)
	_create_visual_box("ConvoyRoofTurret", Vector3(1.6, 0.45, 1.2), Vector3(-1.2, 1.25, 0.0), metal_mat, hull_pivot)
	var hazard_mat := StandardMaterial3D.new()
	hazard_mat.albedo_color = Color("#735330")
	hazard_mat.roughness = 0.84
	hazard_mat.metallic = 0.18
	_create_visual_box("ConvoyStripeA", Vector3(5.6, 0.22, 2.14), Vector3(-0.4, 0.25, 0.0), hazard_mat, hull_pivot)
	_create_visual_box("ConvoyStripeB", Vector3(1.4, 0.22, 2.00), Vector3(4.9, 0.10, 0.0), hazard_mat, hull_pivot)
	var hull_fill := OmniLight3D.new()
	hull_fill.light_color = Color("#ffaa5c")
	hull_fill.light_energy = 2.65
	hull_fill.omni_range = 11.5
	hull_fill.light_volumetric_fog_energy = 0.16
	hull_fill.position = Vector3(-0.5, 3.2, 2.1)
	convoy.add_child(hull_fill)

	# Armored Wheels
	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color("#12161c")
	wheel_mat.roughness = 0.88
	for wx in [-3.1, -0.8, 1.8, 4.6]:
		for wz in [-1.08, 1.08]:
			_create_cylinder("ConvoyWheel_%d_%d" % [int(wx * 10), int(wz * 10)], 0.56, 0.34, Vector3(wx, -0.85, wz), Vector3(90.0, 0.0, 0.0), wheel_mat, hull_pivot)

	# Hazard Emergency Beacon + Flickering Fire Glow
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

	# Rising Wreckage Smoke Particles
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
		smoke.material_override = VfxFactory.get_soft_smoke_material(Color(0.22, 0.25, 0.30, 0.42))
		smoke.position = Vector3(2.2, 2.0, 0.15)
		convoy.add_child(smoke)


# ==============================================================================
# SUB-ZONE 4: LAZARUS SUBSTATION & OVERPASS BOSS ARENA (X = +195 .. +255)
# ==============================================================================

func _build_subzone_4_lazarus_substation() -> void:
	var conc_mat := PixelArtFactory.get_concrete_material()
	var metal_mat := PixelArtFactory.get_metal_material()
	var dark_steel := PixelArtFactory.create_corrugated_container_material(Color("#1d2630"))
	var hv_cyan_mat := _make_emissive_mat(Color("#5ce6f5"), Color("#28c8ea"), 1.05)
	_arc_mats.append(hv_cyan_mat)

	# Substation Perimeter Concrete Wall & Reinforced Chain-Link Security Fencing (strictly Z = -2.65 <= -2.6!)
	_create_visual_box("SubstationBackWall", Vector3(60.0, 9.2, 1.2), Vector3(225.5, 4.6, -5.8), conc_mat)
	_spawn_chain_link_fence(Vector3(225.5, SIDEWALK_Y, -2.65), 58.0, 2.8)
	# Intermediate steel fence posts, top rail & angled security wire arms every 6m
	var top_rail := _create_visual_box("SubFenceTopRail", Vector3(58.0, 0.07, 0.07), Vector3(225.5, SIDEWALK_Y + 2.82, -2.65), metal_mat)
	top_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for fpx in range(198, 255, 6):
		_create_cylinder("SubFencePost_%d" % fpx, 0.048, 2.85, Vector3(float(fpx), SIDEWALK_Y + 1.42, -2.65), Vector3.ZERO, metal_mat)
		var arm := _create_visual_box("SubFenceArm_%d" % fpx, Vector3(0.05, 0.46, 0.05), Vector3(float(fpx), SIDEWALK_Y + 3.00, -2.52), metal_mat)
		arm.rotation_degrees.x = 34.0
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Entrance Steel Gantry Arch at X = 198.5 (spans cleanly over combat lane with 5.3m headroom)
	var gantry := PixelArtFactory.load_model_instance("gantry_arch_gears")
	if gantry != null:
		gantry.name = "SubstationEntryGantry"
		gantry.position = Vector3(198.5, 0.0, -1.55)
		_world_root.add_child(gantry)

	# 4 Towering Industrial Power Transformers with Mid-Frame Cyan High-Voltage Insulator Coils & Crackling Arc Sparks
	var transformer_xs := [206.0, 218.0, 230.0, 242.0]
	for ti in range(transformer_xs.size()):
		var tx: float = float(transformer_xs[ti])
		_create_visual_box("TransformerPlinth_%d" % ti, Vector3(6.2, 0.50, 2.6), Vector3(tx, 0.25, -4.05), conc_mat)
		_create_visual_box("TransformerCore_%d" % ti, Vector3(5.2, 3.6, 2.1), Vector3(tx, 2.30, -4.15), dark_steel)
		# Cooling radiator fins
		for fi in range(-2, 3):
			_create_visual_box("TransFin_%d_%d" % [ti, fi], Vector3(0.18, 3.0, 2.45), Vector3(tx + float(fi) * 0.95, 2.3, -4.10), metal_mat)
		# Ceramic insulator stacks & glowing cyan high-voltage coils framed cleanly at Y = 4.2..5.5!
		for cx_off in [-1.5, 0.0, 1.5]:
			_create_cylinder("Insulator_%d_%d" % [ti, int(cx_off * 10)], 0.22, 1.15, Vector3(tx + cx_off, 4.65, -4.10), Vector3.ZERO, metal_mat)
			var coil := _create_cylinder("HVCoil_%d_%d" % [ti, int(cx_off * 10)], 0.16, 0.65, Vector3(tx + cx_off, 5.45, -4.10), Vector3.ZERO, hv_cyan_mat)
			coil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Flickering cyan arc filament jumping between left/center and center/right upper insulators
		var fil := _create_visual_box("HVArcFilament_%d" % ti, Vector3(2.95, 0.06, 0.06), Vector3(tx, 5.56, -4.10), hv_cyan_mat)
		fil.rotation_degrees.z = 3.5 if (ti % 2 == 0) else -3.5
		fil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_arc_filaments.append(fil)
		# Crackling cyan arc spark particles at upper insulators
		District07Dressing.create_hv_arc_sparks(_world_root, Vector3(tx, 5.55, -4.05))
		# Glowing vertical cyan power core bar on front of transformer housing
		var core_bar := _create_visual_box("TransCoreBar_%d" % ti, Vector3(0.18, 2.2, 0.08), Vector3(tx, 2.35, -3.06), hv_cyan_mat)
		core_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Crackling Cyan High-Voltage Arc Light
		var arc_l := OmniLight3D.new()
		arc_l.light_color = Color("#48e6ff")
		arc_l.light_energy = 2.45
		arc_l.omni_range = 13.5
		arc_l.light_volumetric_fog_energy = 0.28
		arc_l.position = Vector3(tx, 4.4, -1.4)
		_world_root.add_child(arc_l)
		_arc_lights.append(arc_l)

	# Humming Capacitor Banks tucked neatly between transformers (strictly Z = -3.45 <= -2.6!)
	for cbi in range(4):
		var cbx := 200.5 + float(cbi) * 11.8
		District07Dressing.spawn_capacitor_bank(_world_root, "SubstationCapBank_%d" % cbi, Vector3(cbx, SIDEWALK_Y, -3.45), _arc_mats)

	# Bundled Floor Power Conduits leading from perimeter fence back into each transformer (Z = -2.65..-3.90)
	District07Dressing.spawn_substation_floor_conduits(_world_root, transformer_xs)

	# Continuous Mid-Frame Cyan High-Voltage Conduit Buses across the Boss Arena (Y = 4.85 & 5.55)
	for cy in [4.85, 5.55]:
		var bus := _create_visual_box("HVConduitBus_%d" % int(cy * 10), Vector3(52.0, 0.085, 0.085), Vector3(226.0, cy, -3.65), hv_cyan_mat)
		bus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Arena Floodlight Pools illuminating Varken & wide unobstructed combat lane cleanly
	for ax in [208.0, 224.0, 240.0]:
		var arena_spot := SpotLight3D.new()
		arena_spot.light_color = Color("#ffd59c") if int(ax) == 224 else Color("#8cd8ff")
		arena_spot.light_energy = 11.0
		arena_spot.light_volumetric_fog_energy = 0.65
		arena_spot.spot_range = 20.0
		arena_spot.spot_angle = 48.0
		arena_spot.position = Vector3(ax, 10.2, 0.65)
		arena_spot.rotation_degrees = Vector3(-84.0, 0.0, 0.0)
		_world_root.add_child(arena_spot)

	# High-Voltage Warning Signs mounted cleanly on perimeter fencing (zero text clipping, zero sign overlap!)
	_spawn_weathered_sign("Sign_HVWarn_1", "DANGER // 440KV", Vector3(201.5, 2.05, -2.58), Vector2(1.95, 0.62), Color("#ffd04a"), Color("#14120c"), 128)
	_spawn_weathered_sign("Sign_HVWarn_2", "HIGH VOLTAGE", Vector3(220.5, 2.05, -2.58), Vector2(1.85, 0.60), Color("#ffd04a"), Color("#14120c"), 112)
	_spawn_weathered_sign("Sign_HVWarn_3", "AUTHORIZED ONLY", Vector3(245.5, 2.05, -2.58), Vector2(1.95, 0.62), Color("#ff685c"), Color("#140d10"), 128)

	_spawn_weathered_sign("Sign_LazarusSub", "LAZARUS // 440KV", Vector3(212.0, 5.10, -3.15), Vector2(5.4, 1.05), Color("#48e6ff"), Color("#09131d"), 128)
	_spawn_weathered_sign("Sign_SpireGate", "SPIRE LIFT [A3]", Vector3(250.5, 4.20, -2.65), Vector2(4.8, 0.92), Color("#ff5c6c"), Color("#0e1018"), 128)

	# Act 3 Spire Lift Bulkhead Door & Interactive Spire Lift Console (X = +248.0)
	_create_visual_box("SpireBulkheadFrame", Vector3(0.8, 5.4, 4.2), Vector3(254.2, 2.7, -0.6), metal_mat)
	var qm_d07 := get_node_or_null("/root/QuestManager")
	var spire_unlocked := qm_d07 != null and (bool(qm_d07.get("act2_completed")) or bool(qm_d07.call("is_quest_completed", "act2_03_lazarus_substation")) or bool(qm_d07.get("has_spire_cipher")))
	var lock_mat := _make_emissive_mat(Color("#4ecdc4") if spire_unlocked else Color("#ff4256"), Color("#3ce0ec") if spire_unlocked else Color("#ff283c"), 1.35)
	_beacon_mats.append(lock_mat)
	_create_visual_box("SpireBulkheadSeal", Vector3(0.18, 0.24, 3.2), Vector3(253.72, 3.8, -0.6), lock_mat)

	var spire_lift := _spawn_prop(InteractableProp.PropKind.SPIRE_LIFT, Vector3(248.0, 0.0, -1.15), {
		"title": "Spire Executive Lift"
	})
	spire_lift.name = "D07SpireLiftConsole"

	# Post-Boss Substation Vault Crate (placed cleanly west of Spire Lift at X = 244.5)
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(244.5, 0.0, -1.25), {
		"title": "Lazarus Substation Vault", "scrap": 30, "credits": 100, "chips": 2, "stims": 1
	})

	# Act 2 Climax Boss: EXO-COMMANDER VARKEN (X = +228.0) — boss floor X=205..245 completely clear!
	if not GameState.varken_defeated:
		_spawn_boss(Vector3(228.0, 0.0, -0.25), "exo_commander", "EXO-COMMANDER VARKEN")


# ==============================================================================
# STREETLAMPS, STEAM VENTS, MIST, FOREGROUND PARALLAX & MEGACITY SKYLINE
# ==============================================================================

func _build_streetlamps_and_cables() -> void:
	# Keep streetlamp poles strictly at Z = -2.48 <= -2.4 and clear of arrival signs, catwalk deck & substation signs
	for lx in [7.5, 28.5, 38.0, 113.0, 148.0, 188.0, 203.0, 241.5]:
		var lamp := PixelArtFactory.load_model_instance("streetlamp_double")
		if lamp != null:
			lamp.name = "D07StreetLamp_%d" % int(lx)
			lamp.position = Vector3(lx, SIDEWALK_Y, -2.48)
			lamp.add_to_group("d07_decorative_props")
			_world_root.add_child(lamp)
		var l := OmniLight3D.new()
		l.light_color = Color("#ffae52") if lx < 195.0 else Color("#66dcff")
		l.light_energy = 1.65
		l.omni_range = 10.5
		l.light_volumetric_fog_energy = 0.14
		l.position = Vector3(lx, 5.1, -0.8)
		_world_root.add_child(l)


func _build_atmosphere_and_foreground_framing() -> void:
	# Rising Street-Grate Steam Vents along curb (strictly Z = -2.48 <= -2.4)
	for sx in [9.8, 28.0, 45.5, 62.5, 83.2, 98.5, 130.0, 164.0, 200.0]:
		_spawn_steam_vent(Vector3(sx, SIDEWALK_Y, -2.48))

	# Subtle Drifting Neon-Lit Mist Wisps across Slums, Highway & Substation (Z = -3.4..-4.2)
	District07Dressing.spawn_drifting_mist_band(_world_root, "D07Mist_Metro", Vector3(10.0, 1.85, -3.4), 32.0, Color("#5ad8e0"))
	District07Dressing.spawn_drifting_mist_band(_world_root, "D07Mist_SlumsW", Vector3(56.0, 2.05, -3.2), 34.0, Color("#ffb066"))
	District07Dressing.spawn_drifting_mist_band(_world_root, "D07Mist_SlumsE", Vector3(92.0, 2.10, -3.2), 34.0, Color("#5cd8d4"))
	District07Dressing.spawn_drifting_mist_band(_world_root, "D07Mist_Highway", Vector3(154.0, 2.25, -3.5), 54.0, Color("#ff9c4c"))
	District07Dressing.spawn_drifting_mist_band(_world_root, "D07Mist_Substation", Vector3(224.0, 2.20, -3.6), 44.0, Color("#54dcff"))

	# Sparse Dark Matte Steel Foreground Parallax Silhouettes (Z = +4.95..+5.20, ZERO collision, ZERO combat obstruction)
	District07Dressing.build_foreground_parallax_framing(_backdrop_root)


func _build_parallax_skyline() -> void:
	if _skyline_backdrop == null:
		_skyline_backdrop = SKYLINE_BACKDROP_SCRIPT.new()

	# Detailed Steel Truss Elevated Viaduct & Single Continuous 4-Car Cyber-Metro Train across the D07 overpass horizon
	_skyline_backdrop.build_elevated_metro_viaduct(_backdrop_root, {
		"x_min": -135.0,
		"x_max": 365.0,
		"start_x": -115.0,
		"end_x": 345.0,
		"y_level": 11.2,
		"z_pos": -20.4,
		"add_west_portal": false,
		"trains": [
			{
				"x0": -115.0,
				"dir": 1.0,
				"spd": 26.0,
				"z_off": 0.48,
				"cooldown_min": 11.0,
				"cooldown_max": 13.5,
				"initial_cooldown": 0.0,
			},
		],
	})

	# Upgraded Layers 3 & 4 Stepped Cyberpunk Megastructures, Vertical Holo Billboards & Mist Bands (Z = -23.8 .. -68.0)
	_skyline_backdrop.build_skyline_layers(_backdrop_root, {
		"x_min": -56.0,
		"x_max": 300.0,
		"haze_color": Color("#1d2432"),
		"mist_color": Color("#242a3a"),
		"seed_offset": 23,
		"include_smoke": true,
	})

	# Passing background hover-cruisers gliding cleanly above the viaduct catenary gantries
	for hi in range(6):
		var hc := Node3D.new()
		hc.name = "D07HoverTraffic_%d" % hi
		var dir := 1.0 if (hi % 2 == 0) else -1.0
		var y_lvl := 16.4 + float(hi % 3) * 3.4
		var z_lvl := -17.5 - float(hi % 3) * 4.5
		hc.position = Vector3(-20.0 + float(hi) * 48.0, y_lvl, z_lvl)
		_backdrop_root.add_child(hc)
		var head_m := _make_emissive_mat(Color("#ffd99c"), Color("#ffae52"), 1.6)
		var tail_m := _make_emissive_mat(Color("#ff3d4e"), Color("#ff2236"), 1.5)
		_create_visual_box("HoverBody", Vector3(2.8, 0.42, 0.85), Vector3.ZERO, PixelArtFactory.get_metal_material(), hc)
		_create_visual_box("HoverHead", Vector3(0.28, 0.20, 0.65), Vector3(dir * 1.45, 0.0, 0.0), head_m, hc)
		_create_visual_box("HoverTail", Vector3(0.26, 0.18, 0.65), Vector3(-dir * 1.45, 0.0, 0.0), tail_m, hc)
		_hover_traffic.append({
			"node": hc,
			"speed": dir * (11.0 + float(hi) * 2.2),
			"min_x": -55.0,
			"max_x": 300.0
		})


# ==============================================================================
# HELPERS: STAIRS, LADDERS, PROPS, NPCS, ENEMIES, SIGNS
# ==============================================================================

func _build_walkable_catwalk_stairs(prefix: String, x_start: float, x_end: float, y_bottom: float, y_top: float, z_center: float) -> void:
	var metal_mat := PixelArtFactory.get_metal_material()
	var grating_mat := PixelArtFactory.get_deck_grating_material()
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
		var stringer := _create_visual_box("%s_Stringer_%d" % [prefix, int(sz_off * 100)], Vector3(slope_len, 0.22, 0.12), Vector3(mid_x, mid_y - 0.14, z_center + sz_off), metal_mat)
		stringer.rotation.z = slope_angle
		var rail := _create_visual_box("%s_Rail_%d" % [prefix, int(sz_off * 100)], Vector3(slope_len, 0.08, 0.08), Vector3(mid_x, mid_y + 0.88, z_center + sz_off), metal_mat)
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
	tail.light_color = Color("#ff2a3c")
	tail.light_energy = 1.05
	tail.omni_range = 4.0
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
	fl.light_color = Color("#ff8a3d")
	fl.light_energy = 2.0
	fl.omni_range = 6.5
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
	var grate := _create_visual_box("SteamGrate_%d" % int(pos.x), Vector3(0.75, 0.06, 0.50), pos + Vector3(0.0, 0.03, 0.0), PixelArtFactory.get_metal_material())
	grate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grate.add_to_group("d07_decorative_props")
	var steam := VfxFactory.create_steam_particles("sewer_grate")
	steam.position = pos + Vector3(0.0, 0.14, 0.0)
	_world_root.add_child(steam)


func _spawn_hanging_lantern_wire(pos: Vector3, yaw_deg: float) -> void:
	var wire := PixelArtFactory.load_model_instance("hanging_lantern_wire")
	if wire != null:
		wire.name = "D07LanternWire_%d" % int(pos.x)
		wire.position = pos
		wire.rotation_degrees.y = yaw_deg
		wire.add_to_group("d07_lantern_wires")
		_world_root.add_child(wire)


func _spawn_chain_link_fence(pos: Vector3, width: float, height: float) -> void:
	var fence := _create_visual_box("ChainFence", Vector3(width, height, 0.03), pos + Vector3(0, height * 0.5, 0), PixelArtFactory.get_fence_material())
	fence.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_cylinder("FencePostL", 0.045, height, pos + Vector3(-width * 0.5, height * 0.5, 0), Vector3.ZERO, PixelArtFactory.get_metal_material())
	_create_cylinder("FencePostR", 0.045, height, pos + Vector3(width * 0.5, height * 0.5, 0), Vector3.ZERO, PixelArtFactory.get_metal_material())


func _spawn_weathered_sign(node_name: String, label: String, pos: Vector3, size_m: Vector2, accent: Color, bg: Color = Color("#0c141d"), width_px: int = 0) -> Node3D:
	var sign_root := Node3D.new()
	sign_root.name = node_name
	sign_root.position = pos
	sign_root.add_to_group("d07_neon_signs")
	sign_root.set_meta("sign_size", size_m)
	sign_root.set_meta("sign_text", label)
	_world_root.add_child(sign_root)

	var cabinet := _create_visual_box("Cabinet", Vector3(size_m.x + 0.12, size_m.y + 0.12, 0.14), Vector3.ZERO, PixelArtFactory.get_metal_material(), sign_root)
	cabinet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var resolved_w := width_px if width_px > 0 else maxi(112, label.length() * 6 + 18)
	var face := MeshInstance3D.new()
	face.name = "SignFace"
	var qm := QuadMesh.new()
	qm.size = size_m
	face.mesh = qm
	face.material_override = PixelArtFactory.create_weathered_sign_material(label, accent, bg, resolved_w, 28, 0.74)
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
	# Strictly clamp every enemy spawned on the Y=3.5 elevated steel catwalk inside walkable deck bounds
	# (>= 1.5m margin from west/east stair edges at X=48 / X=104 and ladder opening at X=73..75)
	if pos.y >= CATWALK_Y - 0.5:
		var is_west_deck := pos.x < 74.0
		var deck_min_x := 49.5 if is_west_deck else 76.5
		var deck_max_x := 71.5 if is_west_deck else 102.5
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
