class_name DistrictBuilder
extends Node3D

## Builds the connected non-voxel 2.5D vertical slice across 3 seamless zones:
## 1. Rooftop Safehouse (X = -23 to -2, Y = 4.0) with chain-link, truss substructure, & open skyline
## 2. Rainy Neon Street & Alley (X = 0 to +38) with wide wet SSR roadway, volumetric lamps, fire drums, cars, steam vents
## 3. Abandoned Transit Yard (X = +38 to +74) with depot, combat encounter, & Power Cell vault

signal safehouse_pad_requested(station_id: String)
signal npc_dialogue_requested(npc: Node3D)

const ENEMY_ENFORCER_SCRIPT := preload("res://src/entities/enemies/enemy_enforcer.gd")
const ENEMY_DRONE_SCRIPT := preload("res://src/entities/enemies/enemy_drone.gd")
const NPC_CONTACT_SCRIPT := preload("res://src/entities/npcs/npc_contact.gd")

var _world_root: Node3D
var _props_root: Node3D
var _entities_root: Node3D
var _backdrop_root: Node3D

var _rooftop_pilot_lights: Array[OmniLight3D] = []
var _rooftop_bulb_mats: Array[StandardMaterial3D] = []
var _fire_lights: Array[OmniLight3D] = []
var _emergency_lights: Array[OmniLight3D] = []
var _beacon_mats: Array[StandardMaterial3D] = []
var _hover_traffic: Array[Dictionary] = []
var _fx_time: float = 0.0


func build_district() -> Vector3:
	PixelArtFactory.ensure_initialized()

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_rooftop_pilot_lights.clear()
	_rooftop_bulb_mats.clear()
	_fire_lights.clear()
	_emergency_lights.clear()
	_beacon_mats.clear()
	_hover_traffic.clear()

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

	_build_depth_corridor_bounds()
	_build_zone_1_rooftop()
	_build_zone_2_street_and_alley()
	_build_zone_3_transit_yard()
	_build_parallax_megacity()
	_build_foreground_silhouettes()

	if not GameState.station_built.is_connected(_on_station_built):
		GameState.station_built.connect(_on_station_built)

	return Vector3(-12.0, 4.05, -0.3)


func _process(delta: float) -> void:
	_fx_time += delta

	for i in range(_fire_lights.size()):
		var fl := _fire_lights[i]
		if is_instance_valid(fl):
			var flicker := 0.8 + 0.25 * sin(_fx_time * (11.5 + float(i) * 2.3)) + 0.15 * sin(_fx_time * 23.0 + float(i))
			fl.light_energy = 2.0 * flicker

	for i in range(_emergency_lights.size()):
		var light := _emergency_lights[i]
		if is_instance_valid(light):
			var wave := sin(_fx_time * (7.0 + float(i) * 3.1)) + 0.5 * sin(_fx_time * 19.3 + float(i))
			light.light_energy = 1.15 if wave > -0.8 else 0.35

	for i in range(_beacon_mats.size()):
		var bmat := _beacon_mats[i]
		var pulse := 0.25 + 0.75 * maxf(0.0, sin(_fx_time * 2.6 + float(i) * 1.4))
		bmat.emission_energy_multiplier = 0.4 + 1.4 * pulse

	for item in _hover_traffic:
		var mesh := item["node"] as MeshInstance3D
		if not is_instance_valid(mesh):
			continue
		var spd: float = float(item["speed"])
		mesh.position.x += spd * delta
		if spd > 0.0 and mesh.position.x > 95.0:
			mesh.position.x = -45.0
		elif spd < 0.0 and mesh.position.x < -45.0:
			mesh.position.x = 95.0


func _on_station_built(station_id: String) -> void:
	if station_id == "power_generator":
		for l in _rooftop_pilot_lights:
			if is_instance_valid(l):
				l.light_color = Color("#ffb057")
				l.light_energy = 1.45
		for bmat in _rooftop_bulb_mats:
			bmat.albedo_color = Color("#ffd596")
			bmat.emission = Color("#ffb057")
			bmat.emission_energy_multiplier = 1.4


func _build_depth_corridor_bounds() -> void:
	# Walkable gameplay corridor Z = -1.75 .. +1.05 over the wide Z=-3.4..+3.6 wet street
	var bounds := StaticBody3D.new()
	bounds.name = "DepthBounds"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	_world_root.add_child(bounds)

	_add_collider_box(bounds, Vector3(110.0, 16.0, 0.4), Vector3(26.0, 6.0, -2.02))
	_add_collider_box(bounds, Vector3(110.0, 16.0, 0.4), Vector3(26.0, 6.0, 1.25))
	_add_collider_box(bounds, Vector3(1.2, 16.0, 6.0), Vector3(-23.6, 6.0, -0.4))
	_add_collider_box(bounds, Vector3(1.2, 16.0, 6.0), Vector3(74.6, 6.0, -0.4))


func _build_zone_1_rooftop() -> void:
	_create_solid_block("RooftopDeck", Vector3(21.0, 0.48, 3.4), Vector3(-12.5, 3.76, -0.4), PixelArtFactory.get_deck_grating_material())
	_create_visual_box("RooftopFrontRim", Vector3(21.0, 0.14, 0.14), Vector3(-12.5, 3.96, 1.25), PixelArtFactory.get_metal_material())

	# Under-deck structural columns, truss X-bracing, pipes, & cables
	for cx in [-21.5, -16.5, -11.5, -6.5, -2.5]:
		_create_visual_box("UnderColF_%d" % int(-cx), Vector3(0.32, 3.6, 0.32), Vector3(cx, 1.8, 0.90), PixelArtFactory.get_metal_material())
		_create_visual_box("UnderColB_%d" % int(-cx), Vector3(0.32, 3.6, 0.32), Vector3(cx, 1.8, -1.78), PixelArtFactory.get_metal_material())
	for bx in [-19.0, -14.0, -9.0, -4.5]:
		var diag_a := _create_visual_box("TrussA_%d" % int(-bx), Vector3(5.2, 0.12, 0.12), Vector3(bx, 1.85, -1.74), PixelArtFactory.get_metal_material())
		diag_a.rotation_degrees.z = 34.0
		var diag_b := _create_visual_box("TrussB_%d" % int(-bx), Vector3(5.2, 0.12, 0.12), Vector3(bx, 1.85, -1.74), PixelArtFactory.get_metal_material())
		diag_b.rotation_degrees.z = -34.0

	_create_cylinder("UnderPipeTop", 0.18, 20.0, Vector3(-12.5, 2.95, -1.35), Vector3(0, 0, 90), PixelArtFactory.get_crate_material())
	_create_cylinder("UnderPipeBot", 0.24, 20.0, Vector3(-12.5, 1.55, -1.50), Vector3(0, 0, 90), PixelArtFactory.get_metal_material())

	# Open back steel guardrail + chain-link fence overlooking skyline
	for rx in range(-22, -1, 2):
		_create_visual_box("BackRailPost_%d" % rx, Vector3(0.10, 1.20, 0.10), Vector3(float(rx), 4.60, -2.02), PixelArtFactory.get_metal_material())
	_create_visual_box("BackRailTop", Vector3(20.8, 0.08, 0.08), Vector3(-12.2, 5.18, -2.02), PixelArtFactory.get_metal_material())
	var roof_fence := _create_visual_box("RooftopChainFence", Vector3(20.6, 1.15, 0.03), Vector3(-12.2, 4.58, -2.04), PixelArtFactory.get_fence_material())
	roof_fence.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Penthouse utility shack, AC vents, antenna mast, & rooftop string work-lights
	_create_visual_box("PenthouseUtility", Vector3(2.4, 2.8, 2.4), Vector3(-21.8, 5.4, -0.85), PixelArtFactory.get_concrete_material())
	_create_visual_box("ACUnit_1", Vector3(1.1, 0.85, 0.75), Vector3(-17.2, 4.42, -1.48), PixelArtFactory.get_metal_material())
	_create_visual_box("ACUnit_2", Vector3(0.95, 0.75, 0.70), Vector3(-7.0, 4.38, -1.50), PixelArtFactory.get_metal_material())
	_create_cylinder("RoofAntenna", 0.06, 6.2, Vector3(-22.2, 7.6, -1.65), Vector3.ZERO, PixelArtFactory.get_metal_material())

	var beacon_mat := _make_emissive_mat(Color("#ff3b4e"), Color("#ff3b4e"), 1.2)
	_beacon_mats.append(beacon_mat)
	_create_visual_box("AntennaBeacon", Vector3(0.16, 0.16, 0.16), Vector3(-22.2, 10.75, -1.65), beacon_mat)

	_spawn_catenary_cable(Vector3(-21.0, 6.8, -1.1), Vector3(-2.5, 6.8, -1.1), 0.35)
	for lx in [-18.0, -12.5, -7.0]:
		var bmat := _make_emissive_mat(Color("#6b8399"), Color("#5f7c99"), 0.55)
		_rooftop_bulb_mats.append(bmat)
		_create_visual_box("RoofStringBulb", Vector3(0.18, 0.18, 0.18), Vector3(lx, 6.52, -1.1), bmat)
		var l := OmniLight3D.new()
		l.position = Vector3(lx, 6.3, -0.4)
		l.light_color = Color("#7094b8")
		l.light_energy = 0.75
		l.light_volumetric_fog_energy = 1.1
		l.omni_range = 8.0
		_world_root.add_child(l)
		_rooftop_pilot_lights.append(l)

	# Sloped industrial stair ramp (Rooftop X=-2, Y=4 -> Street X=2.8, Y=0)
	var ramp_body := StaticBody3D.new()
	ramp_body.name = "RooftopStairRamp"
	ramp_body.collision_layer = 1
	ramp_body.collision_mask = 0
	_world_root.add_child(ramp_body)

	var wedge := ConvexPolygonShape3D.new()
	wedge.points = PackedVector3Array([
		Vector3(-2.0, 4.0, -1.9), Vector3(-2.0, 4.0, 1.0),
		Vector3(2.8,  0.0, -1.9), Vector3(2.8,  0.0, 1.0),
		Vector3(-2.0, 0.0, -1.9), Vector3(-2.0, 0.0, 1.0)
	])
	var ramp_col := CollisionShape3D.new()
	ramp_col.shape = wedge
	ramp_body.add_child(ramp_col)

	for i in range(12):
		var t := float(i) / 12.0
		_create_visual_box(
			"StairTread_%d" % i,
			Vector3(0.55, 0.30, 2.5),
			Vector3(lerpf(-2.0, 2.55, t), lerpf(3.85, 0.15, t), -0.45),
			PixelArtFactory.get_metal_material()
		)

	# 4 Safehouse Build/Upgrade Pads
	var pad_coords := [
		{"id": "power_generator", "x": -19.5},
		{"id": "workbench",       "x": -14.5},
		{"id": "ripperdoc_rig",   "x": -9.5},
		{"id": "defense_turret",  "x": -4.8}
	]
	for p in pad_coords:
		var pad := SafehousePad.new()
		pad.name = "SafehousePad_" + str(p["id"])
		_props_root.add_child(pad)
		var cb := Callable(self, "_spawn_ripperdoc_npc") if str(p["id"]) == "ripperdoc_rig" else Callable()
		pad.setup_pad(str(p["id"]), Vector3(float(p["x"]), 4.0, -0.45), cb)
		pad.pad_interacted.connect(func(sid: String) -> void: safehouse_pad_requested.emit(sid))


func _build_zone_2_street_and_alley() -> void:
	# Wide wet reflective asphalt road (Z = -3.2 to +3.6) + sidewalk & lane markings
	_create_solid_block("StreetAsphalt", Vector3(98.0, 1.0, 6.8), Vector3(26.5, -0.5, 0.2), PixelArtFactory.get_asphalt_material())
	_create_visual_box("BackSidewalk", Vector3(98.0, 0.10, 1.3), Vector3(26.5, 0.05, -2.75), PixelArtFactory.get_concrete_material())
	_create_visual_box("FrontCurb", Vector3(98.0, 0.08, 0.45), Vector3(26.5, 0.04, 3.35), PixelArtFactory.get_concrete_material())

	# Faded dashed road markings reflecting wet SSR light
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color("#736442")
	stripe_mat.roughness = 0.65
	for lx in range(-18, 72, 4):
		var stripe := _create_visual_box("LaneDash_%d" % lx, Vector3(1.8, 0.012, 0.14), Vector3(float(lx), 0.008, 0.85), stripe_mat)
		stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Bay A: Fixer Kael Shopfront + Awning
	_create_visual_box("ShopBayA_Frame", Vector3(7.2, 6.2, 1.4), Vector3(6.6, 3.1, -3.1), PixelArtFactory.get_brick_material())
	_create_visual_box("ShopBayA_Shutter", Vector3(5.0, 2.7, 0.2), Vector3(6.5, 1.35, -2.35), PixelArtFactory.get_shutter_material())
	_create_visual_box("FixerAwning", Vector3(5.4, 0.18, 1.8), Vector3(6.2, 3.05, -1.55), PixelArtFactory.get_metal_material())
	_create_neon_sign("NOODLE // 24H", Vector3(6.2, 3.62, -2.32), Vector3(2.8, 0.42, 0.10), Color("#e8a848"))

	# Alley Gap 1 (X = 10.5..15.5) with chain-link fence & parked car
	_spawn_chain_link_fence(Vector3(13.0, 0.10, -2.30), 4.8, 2.2)
	_spawn_cyber_car(Vector3(14.2, 0.10, -2.65), Color("#262f3d"))

	# Bay B: Warehouse & Balcony Bay
	_create_visual_box("BayB_Body", Vector3(10.5, 5.4, 1.4), Vector3(21.0, 2.7, -3.1), PixelArtFactory.get_concrete_material())
	_create_visual_box("BayB_Shutter", Vector3(4.0, 2.5, 0.2), Vector3(18.6, 1.25, -2.35), PixelArtFactory.get_shutter_material())
	_create_neon_sign("SECTOR 0", Vector3(20.5, 4.75, -2.32), Vector3(3.2, 0.46, 0.10), Color("#4ecdc4"))

	# Alley Gap 2 (X = 26.5..31.8) with chain-link fence
	_spawn_chain_link_fence(Vector3(29.0, 0.10, -2.30), 4.8, 2.2)
	_create_neon_sign("TRANSIT EAST", Vector3(33.4, 4.35, -2.10), Vector3(2.8, 0.40, 0.10), Color("#d64958"))

	# Real Volumetric Streetlamps + Hanging Catenary Cables
	_spawn_industrial_streetlamp(Vector3(3.8, 0.08, -2.28), Color("#ffb057"))
	_spawn_industrial_streetlamp(Vector3(15.8, 0.08, -2.28), Color("#ffb057"))
	_spawn_industrial_streetlamp(Vector3(27.8, 0.08, -2.28), Color("#80b8e0"))
	_spawn_catenary_cable(Vector3(3.8, 5.1, -2.1), Vector3(15.8, 5.1, -2.1), 0.65)
	_spawn_catenary_cable(Vector3(15.8, 5.1, -2.1), Vector3(27.8, 5.1, -2.1), 0.72)

	# Burning Oil Drums & Sidewalk Steam Vents
	_spawn_burning_drum(Vector3(8.8, 0.0, -1.95))
	_spawn_burning_drum(Vector3(24.2, 0.0, 1.85))
	_spawn_steam_vent(Vector3(4.6, 0.10, -2.45))
	_spawn_steam_vent(Vector3(21.4, 0.10, -2.45))

	# Fixer NPC ("Kael")
	var kael := NPC_CONTACT_SCRIPT.new()
	kael.name = "FixerKael"
	_entities_root.add_child(kael)
	kael.setup_npc("kael", "Kael", "Sector Zero Fixer", Vector3(6.0, 0.0, -0.75))
	kael.dialogue_requested.connect(func(npc: Node3D) -> void: npc_dialogue_requested.emit(npc))

	# Street Loot, Lore Terminal #1, Pushable Crate, Elevated Balcony & Catwalk Bypass
	var street_loot := InteractableProp.new()
	street_loot.name = "StreetLootCrate"
	_props_root.add_child(street_loot)
	street_loot.setup_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(10.2, 0.0, -1.1), {
		"title": "Alley Supply Box",
		"scrap": 14,
		"chips": 1
	})

	var lore_1 := InteractableProp.new()
	lore_1.name = "LoreTerminal_Lockdown"
	_props_root.add_child(lore_1)
	lore_1.setup_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(13.2, 0.0, -1.2), {
		"title": "Public Kiosk #04",
		"lore_id": "lore_lockdown"
	})

	var push_crate := InteractableProp.new()
	push_crate.name = "PushableCrate"
	_props_root.add_child(push_crate)
	push_crate.setup_prop(InteractableProp.PropKind.PUSH_CRATE, Vector3(18.0, 0.0, -0.35), {
		"title": "Cargo Container",
		"min_x": 14.5,
		"max_x": 21.2
	})

	_create_solid_block("AlleyBalcony", Vector3(5.0, 0.26, 2.2), Vector3(25.0, 2.47, -0.55), PixelArtFactory.get_deck_grating_material())
	_create_visual_box("BalconyPostL", Vector3(0.20, 2.4, 0.20), Vector3(22.7, 1.2, -1.55), PixelArtFactory.get_metal_material())
	_create_visual_box("BalconyPostR", Vector3(0.20, 2.4, 0.20), Vector3(27.3, 1.2, -1.55), PixelArtFactory.get_metal_material())

	var balcony_cache := InteractableProp.new()
	balcony_cache.name = "BalconyCache"
	_props_root.add_child(balcony_cache)
	balcony_cache.setup_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(25.8, 2.60, -0.55), {
		"title": "Hidden Rooftop Cache",
		"scrap": 18,
		"chips": 1
	})

	_create_solid_block("GateBypassCatwalk", Vector3(7.0, 0.24, 2.0), Vector3(31.9, 3.13, -0.55), PixelArtFactory.get_deck_grating_material())

	var sec_gate := InteractableProp.new()
	sec_gate.name = "SecurityGate"
	_props_root.add_child(sec_gate)
	sec_gate.setup_prop(InteractableProp.PropKind.HACKABLE_GATE, Vector3(32.0, 0.0, 0.0), {"ram_cost": 2})

	var searchlight := InteractableProp.new()
	searchlight.name = "GateSearchlight"
	_props_root.add_child(searchlight)
	searchlight.setup_prop(InteractableProp.PropKind.SEARCHLIGHT, Vector3(30.6, 5.1, -0.8), {"ram_cost": 1})


func _build_zone_3_transit_yard() -> void:
	_create_visual_box("DepotRoofTruss", Vector3(36.0, 0.55, 4.6), Vector3(56.0, 8.6, -0.4), PixelArtFactory.get_metal_material())
	for px in [40.5, 50.5, 60.5, 70.5]:
		_create_visual_box("DepotPillar_%d" % int(px), Vector3(0.65, 8.6, 0.65), Vector3(px, 4.3, -2.18), PixelArtFactory.get_metal_material())

	_create_visual_box("DepotCenterBay", Vector3(9.0, 5.2, 1.4), Vector3(55.5, 2.6, -3.1), PixelArtFactory.get_concrete_material())
	_create_visual_box("DepotCenterShutter", Vector3(5.6, 2.8, 0.2), Vector3(55.5, 1.4, -2.35), PixelArtFactory.get_shutter_material())

	_spawn_chain_link_fence(Vector3(45.5, 0.10, -2.30), 8.5, 2.4)
	_spawn_cyber_car(Vector3(37.8, 0.10, -2.65), Color("#2c2529"))
	_spawn_cyber_car(Vector3(63.2, 0.10, -2.65), Color("#202a36"))

	_create_solid_block("DepotStepCrate", Vector3(1.8, 1.35, 1.9), Vector3(44.2, 0.675, -0.55), PixelArtFactory.get_crate_material())
	_create_solid_block("DepotCatwalk", Vector3(14.0, 0.24, 2.1), Vector3(53.0, 2.43, -0.55), PixelArtFactory.get_deck_grating_material())

	_spawn_industrial_streetlamp(Vector3(41.5, 0.08, -2.28), Color("#ffb057"))
	_spawn_industrial_streetlamp(Vector3(56.5, 0.08, -2.28), Color("#ffb057"))
	_spawn_industrial_streetlamp(Vector3(67.2, 0.08, -2.28), Color("#ff8a4c"))
	_spawn_catenary_cable(Vector3(41.5, 5.1, -2.1), Vector3(56.5, 5.1, -2.1), 0.70)

	_spawn_burning_drum(Vector3(47.8, 0.0, -1.95))
	_spawn_steam_vent(Vector3(45.2, 0.10, -2.45))

	for ex in [43.0, 64.5]:
		var em := OmniLight3D.new()
		em.position = Vector3(ex, 5.4, -0.2)
		em.light_color = Color("#ff7048")
		em.light_energy = 1.1
		em.light_volumetric_fog_energy = 1.2
		em.omni_range = 7.5
		_world_root.add_child(em)
		_emergency_lights.append(em)

	var enf1 := ENEMY_ENFORCER_SCRIPT.new()
	enf1.name = "StreetEnforcer_1"
	_entities_root.add_child(enf1)
	enf1.global_position = Vector3(49.5, 0.0, -0.3)

	var enf2 := ENEMY_ENFORCER_SCRIPT.new()
	enf2.name = "StreetEnforcer_2"
	_entities_root.add_child(enf2)
	enf2.global_position = Vector3(59.0, 0.0, -0.3)

	var drone := ENEMY_DRONE_SCRIPT.new()
	drone.name = "SecurityDrone_1"
	_entities_root.add_child(drone)
	drone.global_position = Vector3(52.5, 2.5, -0.3)

	var yard_catwalk_crate := InteractableProp.new()
	yard_catwalk_crate.name = "YardCatwalkLoot"
	_props_root.add_child(yard_catwalk_crate)
	yard_catwalk_crate.setup_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(54.0, 2.55, -0.55), {
		"title": "Depot Maintenance Locker",
		"scrap": 16,
		"chips": 1
	})

	var lore_2 := InteractableProp.new()
	lore_2.name = "LoreTerminal_Yard"
	_props_root.add_child(lore_2)
	lore_2.setup_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(62.5, 0.0, -1.2), {
		"title": "Depot Manifest Terminal",
		"lore_id": "lore_yard"
	})

	var power_cell_crate := InteractableProp.new()
	power_cell_crate.name = "PowerCellCrate"
	_props_root.add_child(power_cell_crate)
	power_cell_crate.setup_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(67.0, 0.0, -0.55), {
		"title": "Mk.IV Power Cell Vault",
		"scrap": 18,
		"chips": 1,
		"cells": 1
	})


func _build_parallax_megacity() -> void:
	var mat_near := PixelArtFactory.get_skyline_material(0)
	var mat_mid := PixelArtFactory.get_skyline_material(1)
	var mat_far := PixelArtFactory.get_skyline_material(2)
	var mat_pipe := PixelArtFactory.get_metal_material()
	var mat_amber := _make_emissive_mat(Color("#d99b43"), Color("#e8a848"), 0.72)
	var mat_cyan := _make_emissive_mat(Color("#3b8a99"), Color("#4ecdc4"), 0.65)
	var mat_magenta := _make_emissive_mat(Color("#8c4878"), Color("#a85892"), 0.58)

	var towers := [
		{"x": -20.0, "y": 4.0,  "z": -10.5, "w": 8.0,  "h": 28.0, "d": 4.0, "band": 0, "sign": "cyan"},
		{"x": -6.0,  "y": 5.5,  "z": -9.5,  "w": 7.5,  "h": 30.0, "d": 3.8, "band": 0, "sign": "amber"},
		{"x": 12.5,  "y": 6.0,  "z": -11.5, "w": 9.0,  "h": 34.0, "d": 4.2, "band": 0, "sign": "cyan"},
		{"x": 29.0,  "y": 5.0,  "z": -10.2, "w": 8.2,  "h": 32.0, "d": 4.0, "band": 0, "sign": "amber"},
		{"x": 45.5,  "y": 6.5,  "z": -12.0, "w": 9.5,  "h": 35.0, "d": 4.5, "band": 0, "sign": "magenta"},
		{"x": 64.5,  "y": 5.0,  "z": -11.0, "w": 8.8,  "h": 33.0, "d": 4.0, "band": 0, "sign": "cyan"},

		{"x": -32.0, "y": 11.0, "z": -19.0, "w": 12.0, "h": 48.0, "d": 5.5, "band": 1, "sign": "amber"},
		{"x": -14.0, "y": 13.0, "z": -18.0, "w": 11.0, "h": 52.0, "d": 5.0, "band": 1, "sign": "cyan"},
		{"x": 3.0,   "y": 12.0, "z": -21.5, "w": 14.0, "h": 54.0, "d": 6.0, "band": 1, "sign": "magenta"},
		{"x": 21.0,  "y": 14.0, "z": -17.5, "w": 11.5, "h": 50.0, "d": 5.2, "band": 1, "sign": "amber"},
		{"x": 38.0,  "y": 11.5, "z": -22.5, "w": 13.5, "h": 52.0, "d": 5.8, "band": 1, "sign": "cyan"},
		{"x": 55.0,  "y": 13.5, "z": -18.5, "w": 12.0, "h": 51.0, "d": 5.4, "band": 1, "sign": "amber"},
		{"x": 75.0,  "y": 12.0, "z": -20.5, "w": 13.0, "h": 52.0, "d": 5.5, "band": 1, "sign": "cyan"},

		{"x": -25.0, "y": 18.0, "z": -33.0, "w": 18.0, "h": 72.0, "d": 7.0, "band": 2, "sign": "amber"},
		{"x": -3.0,  "y": 21.0, "z": -37.0, "w": 20.0, "h": 78.0, "d": 7.5, "band": 2, "sign": "cyan"},
		{"x": 19.0,  "y": 19.0, "z": -31.0, "w": 16.0, "h": 70.0, "d": 6.5, "band": 2, "sign": "magenta"},
		{"x": 42.0,  "y": 22.0, "z": -39.0, "w": 22.0, "h": 82.0, "d": 8.0, "band": 2, "sign": "amber"},
		{"x": 66.0,  "y": 20.0, "z": -34.0, "w": 18.0, "h": 74.0, "d": 7.0, "band": 2, "sign": "cyan"}
	]

	for i in range(towers.size()):
		var t: Dictionary = towers[i]
		var w: float = t["w"]
		var h: float = t["h"]
		var d: float = t["d"]
		var z: float = t["z"]
		var band: int = int(t["band"])
		var bmat := mat_near if band == 0 else (mat_mid if band == 1 else mat_far)

		var tower := _create_visual_box("SkyTower_%d" % i, Vector3(w, h, d), Vector3(t["x"], t["y"], z), bmat, _backdrop_root)
		tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		if band >= 1:
			_create_cylinder("TowerSpire_%d" % i, 0.12, 6.0, Vector3(t["x"], float(t["y"]) + h * 0.5 + 3.0, z), Vector3.ZERO, mat_pipe, _backdrop_root)
			var bcol := _make_emissive_mat(Color("#ff4256"), Color("#ff4256"), 1.05)
			_beacon_mats.append(bcol)
			_create_visual_box("TowerBeacon_%d" % i, Vector3(0.28, 0.28, 0.28), Vector3(t["x"], float(t["y"]) + h * 0.5 + 6.1, z), bcol, _backdrop_root)

		var smat := mat_amber if t["sign"] == "amber" else (mat_cyan if t["sign"] == "cyan" else mat_magenta)
		_create_visual_box("SkySign_%d" % i, Vector3(w * 0.44, 0.36, 0.14), Vector3(t["x"], float(t["y"]) + h * 0.24, z + d * 0.5 + 0.06), smat, _backdrop_root)

	_create_cylinder("SkyBridgePipe1", 0.34, 96.0, Vector3(24.0, 12.0, -8.5), Vector3(0, 0, 90), mat_pipe, _backdrop_root)
	_create_cylinder("SkyBridgePipe2", 0.22, 96.0, Vector3(24.0, 11.1, -8.5), Vector3(0, 0, 90), mat_pipe, _backdrop_root)

	var traf_amber := _make_emissive_mat(Color("#ffb057"), Color("#ffb057"), 1.2)
	var traf_cyan := _make_emissive_mat(Color("#4ecdc4"), Color("#4ecdc4"), 1.2)
	var traf_red := _make_emissive_mat(Color("#ff4256"), Color("#ff4256"), 1.2)
	for i in range(18):
		var dir := 1.0 if (i % 2 == 0) else -1.0
		var tmat := traf_amber if (i % 3 == 0) else (traf_cyan if (i % 3 == 1) else traf_red)
		var dot := _create_visual_box(
			"HoverTraffic_%d" % i,
			Vector3(0.55, 0.10, 0.10),
			Vector3(-35.0 + float(i) * 7.2, 6.5 + float((i * 5) % 14), -14.0 - float((i * 3) % 16)),
			tmat,
			_backdrop_root
		)
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hover_traffic.append({"node": dot, "speed": dir * (3.5 + float(i % 5) * 1.1)})


func _build_foreground_silhouettes() -> void:
	var mat_fg := StandardMaterial3D.new()
	mat_fg.albedo_color = Color("#05080d")
	mat_fg.roughness = 0.95

	# Dark blurred foreground I-beams, overhead pipe, and parked silhouette cars (Z = +2.8..+3.3)
	for fx in [-17.5, -1.5, 11.5, 29.0, 46.5, 64.0]:
		var beam := _create_visual_box("FgIBeam_%d" % int(fx), Vector3(0.32, 22.0, 0.32), Vector3(fx, 8.0, 2.9), mat_fg, _backdrop_root)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var top_pipe := _create_cylinder("FgOverheadPipe", 0.22, 110.0, Vector3(25.0, 9.2, 2.9), Vector3(0, 0, 90), mat_fg, _backdrop_root)
	top_pipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Foreground silhouette car & low barrier passing smoothly in front of near-DOF
	_spawn_cyber_car(Vector3(19.5, 0.0, 3.15), Color("#070b10"), true)
	_spawn_cyber_car(Vector3(52.0, 0.0, 3.15), Color("#070b10"), true)


func _spawn_industrial_streetlamp(base_pos: Vector3, light_col: Color) -> void:
	var root_lamp := Node3D.new()
	root_lamp.position = base_pos
	_world_root.add_child(root_lamp)

	var mat_pole := PixelArtFactory.get_metal_material()
	_create_visual_box("Plinth", Vector3(0.34, 0.42, 0.34), Vector3(0.0, 0.21, 0.0), PixelArtFactory.get_concrete_material(), root_lamp)
	_create_cylinder("Pole", 0.075, 5.2, Vector3(0.0, 2.75, 0.0), Vector3.ZERO, mat_pole, root_lamp)
	var arm := _create_visual_box("CantileverArm", Vector3(0.10, 0.10, 1.55), Vector3(0.0, 5.25, 0.68), mat_pole, root_lamp)
	arm.rotation_degrees.x = -12.0
	_create_visual_box("LampHood", Vector3(0.46, 0.14, 0.58), Vector3(0.0, 5.38, 1.38), PixelArtFactory.get_crate_material(), root_lamp)

	var bulb_mat := _make_emissive_mat(light_col, light_col, 1.6)
	_create_visual_box("LampBulb", Vector3(0.28, 0.06, 0.36), Vector3(0.0, 5.28, 1.38), bulb_mat, root_lamp)

	# Genuine Volumetric SpotLight3D (zero fake cone meshes!)
	var spot := SpotLight3D.new()
	spot.light_color = light_col
	spot.light_energy = 4.5
	spot.light_volumetric_fog_energy = 2.2
	spot.spot_range = 13.0
	spot.spot_angle = 44.0
	spot.spot_attenuation = 1.4
	spot.shadow_enabled = true
	spot.shadow_bias = 0.06
	spot.position = Vector3(0.0, 5.20, 1.38)
	spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	root_lamp.add_child(spot)


func _spawn_burning_drum(pos: Vector3) -> void:
	var drum := Node3D.new()
	drum.position = pos
	_world_root.add_child(drum)

	_create_cylinder("DrumBody", 0.34, 0.92, Vector3(0.0, 0.46, 0.0), Vector3.ZERO, PixelArtFactory.get_crate_material(), drum)
	var ember_mat := _make_emissive_mat(Color("#ff7a2f"), Color("#ff681f"), 2.0)
	_create_cylinder("EmberCore", 0.28, 0.06, Vector3(0.0, 0.91, 0.0), Vector3.ZERO, ember_mat, drum)

	var fl := OmniLight3D.new()
	fl.light_color = Color("#ff7a2f")
	fl.light_energy = 2.0
	fl.light_volumetric_fog_energy = 1.8
	fl.omni_range = 7.5
	fl.omni_attenuation = 1.3
	fl.position = Vector3(0.0, 1.25, 0.0)
	drum.add_child(fl)
	_fire_lights.append(fl)

	if DisplayServer.get_name() == "headless":
		return

	# Rising fire sparks
	var sparks := GPUParticles3D.new()
	sparks.amount = 24
	sparks.lifetime = 0.85
	var sp_proc := ParticleProcessMaterial.new()
	sp_proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	sp_proc.emission_sphere_radius = 0.22
	sp_proc.direction = Vector3(0.0, 1.0, 0.0)
	sp_proc.spread = 22.0
	sp_proc.initial_velocity_min = 1.2
	sp_proc.initial_velocity_max = 2.5
	sp_proc.gravity = Vector3(-0.3, 0.5, 0.0)
	sparks.process_material = sp_proc
	var sp_mesh := BoxMesh.new()
	sp_mesh.size = Vector3(0.045, 0.045, 0.045)
	var sp_mat := _make_emissive_mat(Color("#ffbe5e"), Color("#ff7a2f"), 1.8)
	sp_mesh.material = sp_mat
	sparks.draw_pass_1 = sp_mesh
	sparks.position = Vector3(0.0, 0.96, 0.0)
	drum.add_child(sparks)


func _spawn_chain_link_fence(pos: Vector3, width: float, height: float) -> void:
	var fence := _create_visual_box("ChainFence", Vector3(width, height, 0.03), pos + Vector3(0, height * 0.5, 0), PixelArtFactory.get_fence_material())
	fence.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_cylinder("FencePostL", 0.045, height, pos + Vector3(-width * 0.5, height * 0.5, 0), Vector3.ZERO, PixelArtFactory.get_metal_material())
	_create_cylinder("FencePostR", 0.045, height, pos + Vector3(width * 0.5, height * 0.5, 0), Vector3.ZERO, PixelArtFactory.get_metal_material())


func _spawn_cyber_car(pos: Vector3, body_col: Color, is_foreground: bool = false) -> void:
	var car := Node3D.new()
	car.position = pos
	(_backdrop_root if is_foreground else _world_root).add_child(car)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = body_col
	mat.roughness = 0.52 if not is_foreground else 0.90
	mat.metallic = 0.25 if not is_foreground else 0.05

	var wheel_mat := StandardMaterial3D.new()
	wheel_mat.albedo_color = Color("#0b0d12")
	wheel_mat.roughness = 0.88

	# Sleek retro-cyberpunk wedge chassis & cabin
	var c1 := _create_visual_box("Chassis", Vector3(3.4, 0.62, 1.55), Vector3(0.0, 0.52, 0.0), mat, car)
	var c2 := _create_visual_box("Cabin", Vector3(1.85, 0.48, 1.32), Vector3(-0.15, 1.05, 0.0), mat, car)
	if is_foreground:
		c1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for wx in [-1.05, 1.05]:
		for wz in [-0.72, 0.72]:
			var w := _create_cylinder("Wheel", 0.30, 0.22, Vector3(wx, 0.30, wz), Vector3(90, 0, 0), wheel_mat, car)
			if is_foreground:
				w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if not is_foreground:
		var tail_mat := _make_emissive_mat(Color("#9c2432"), Color("#c42b3c"), 0.85)
		_create_visual_box("TailLight", Vector3(0.06, 0.12, 1.25), Vector3(-1.71, 0.65, 0.0), tail_mat, car)


func _spawn_catenary_cable(a: Vector3, b: Vector3, sag: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#0c1017")
	mat.roughness = 0.9

	var segs := 6
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var p0 := a.lerp(b, t0) - Vector3(0.0, sin(t0 * PI) * sag, 0.0)
		var p1 := a.lerp(b, t1) - Vector3(0.0, sin(t1 * PI) * sag, 0.0)
		var mid := (p0 + p1) * 0.5
		var len_seg := p0.distance_to(p1)
		var wire := _create_visual_box("CableSeg", Vector3(len_seg, 0.028, 0.028), mid, mat)
		wire.look_at(p1, Vector3.UP)
		wire.rotate_object_local(Vector3.UP, PI * 0.5)
		wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _spawn_steam_vent(pos: Vector3) -> void:
	_create_visual_box("SteamGrate", Vector3(0.75, 0.08, 0.55), pos + Vector3(0, 0.04, 0), PixelArtFactory.get_metal_material())
	if DisplayServer.get_name() == "headless":
		return

	var steam := GPUParticles3D.new()
	steam.amount = 18
	steam.lifetime = 1.6
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.26, 0.04, 0.18)
	proc.direction = Vector3(-0.15, 1.0, 0.0)
	proc.spread = 18.0
	proc.initial_velocity_min = 0.8
	proc.initial_velocity_max = 1.5
	proc.gravity = Vector3.ZERO
	steam.process_material = proc

	var puff := BoxMesh.new()
	puff.size = Vector3(0.28, 0.28, 0.28)
	var smat := StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_color = Color(0.65, 0.78, 0.90, 0.12)
	smat.roughness = 1.0
	puff.material = smat
	steam.draw_pass_1 = puff
	steam.position = pos + Vector3(0.0, 0.15, 0.0)
	_world_root.add_child(steam)


func _spawn_ripperdoc_npc(world_pos: Vector3) -> void:
	if _entities_root.get_node_or_null("RipperdocVex") != null:
		return
	var vex := NPC_CONTACT_SCRIPT.new()
	vex.name = "RipperdocVex"
	_entities_root.add_child(vex)
	vex.setup_npc("vex", "Dr. Vex", "Rooftop Ripperdoc", world_pos)
	vex.dialogue_requested.connect(func(npc: Node3D) -> void: npc_dialogue_requested.emit(npc))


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


func _create_neon_sign(sign_name: String, pos: Vector3, sz: Vector3, col: Color) -> void:
	var mat := _make_emissive_mat(col, col, 0.85)
	var sign_mesh := _create_visual_box("Sign_" + sign_name.replace(" ", "_"), sz, pos, mat, _world_root)
	sign_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _make_emissive_mat(albedo: Color, emit: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.emission_enabled = true
	mat.emission = emit
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.7
	return mat
