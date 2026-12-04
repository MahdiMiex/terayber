class_name DistrictBuilder
extends Node3D

## Builds the 2.5D vertical slice across 3 atmospheric zones using:
## - Blender .glb architectural & prop models (rooftop_deck_truss, streetlamp_double, retro_car_80s, oil_drum_fire, security_gantry, alley_dumpster, loot_crate)
## - Real Warped City & Cyberpunk Street pixel-art sprites, animated signs, and Z=-12/-22/-34 skyline layers
## - Wet reflective SSR asphalt, downward volumetric SpotLight3D lamp cones, and unobstructed bottom curb framing (Y < 0.55).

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
	_build_foreground_curb_silhouettes()

	if not GameState.station_built.is_connected(_on_station_built):
		GameState.station_built.connect(_on_station_built)

	return Vector3(-12.0, 4.05, -0.3)


func _process(delta: float) -> void:
	_fx_time += delta

	for i in range(_fire_lights.size()):
		var fl := _fire_lights[i]
		if is_instance_valid(fl):
			var flicker := 0.8 + 0.25 * sin(_fx_time * (11.5 + float(i) * 2.3)) + 0.15 * sin(_fx_time * 23.0 + float(i))
			fl.light_energy = 2.2 * flicker

	for i in range(_emergency_lights.size()):
		var light := _emergency_lights[i]
		if is_instance_valid(light):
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
		var spd: float = float(item["speed"])
		sp.position.x += spd * delta
		if spd > 0.0 and sp.position.x > 102.0:
			sp.position.x = -52.0
		elif spd < 0.0 and sp.position.x < -52.0:
			sp.position.x = 102.0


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


func _build_depth_corridor_bounds() -> void:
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
	# Invisible collision shapes exactly aligned to Blender rooftop_deck_truss.glb
	var deck_col_body := StaticBody3D.new()
	deck_col_body.name = "RooftopDeckCol"
	deck_col_body.collision_layer = 1
	deck_col_body.collision_mask = 0
	deck_col_body.position = Vector3(-12.5, 3.76, -0.4)
	_world_root.add_child(deck_col_body)
	_add_collider_box(deck_col_body, Vector3(21.0, 0.48, 3.4), Vector3.ZERO)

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

	# Visual Blender modular rooftop steel deck, trusses, pipes, guardrail, and stairs
	var deck_model := PixelArtFactory.load_model_instance("rooftop_deck_truss")
	if deck_model != null:
		deck_model.name = "RooftopDeckTrussGLB"
		deck_model.position = Vector3(-2.0, 0.0, -0.4)
		_world_root.add_child(deck_model)

	# Chain-link safety mesh along back guardrail overlooking the skyline
	var roof_fence := _create_visual_box("RooftopChainFence", Vector3(20.6, 1.10, 0.03), Vector3(-12.2, 4.58, -2.03), PixelArtFactory.get_fence_material())
	roof_fence.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Real Warped City pixel-art rooftop machinery, antenna mast & animated monitor
	_spawn_pack_sprite("RoofUtilityAC1", "ENVIRONMENT/props/control-box-3.png", Vector3(-17.1, 4.54, -1.55), 0.036, true)
	_spawn_pack_sprite("RoofUtilityAC2", "ENVIRONMENT/props/control-box-1.png", Vector3(-7.1, 4.54, -1.55), 0.036, true)
	_spawn_pack_sprite("RoofAntennaSprite", "ENVIRONMENT/props/antenna.png", Vector3(-21.9, 6.64, -1.62), 0.055, true)

	var beacon_mat := _make_emissive_mat(Color("#ff3b4e"), Color("#ff3b4e"), 1.3)
	_beacon_mats.append(beacon_mat)
	var beacon := _create_visual_box("AntennaBeacon", Vector3(0.14, 0.14, 0.14), Vector3(-21.9, 9.25, -1.62), beacon_mat)
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mon_frames := PixelArtFactory.get_prop_frames("monitor_face")
	if mon_frames != null:
		var roof_mon := AnimatedSprite3D.new()
		roof_mon.name = "RoofMonitor"
		roof_mon.sprite_frames = mon_frames
		roof_mon.play("idle")
		roof_mon.pixel_size = 0.034
		roof_mon.shaded = false
		roof_mon.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		roof_mon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		roof_mon.position = Vector3(-21.2, 5.2, -1.42)
		_world_root.add_child(roof_mon)

	# Warm dusk/amber-indigo ambiance + overhead string lights
	_spawn_catenary_cable(Vector3(-21.0, 6.8, -1.1), Vector3(-2.5, 6.8, -1.1), 0.35)
	for lx in [-18.0, -12.5, -7.0]:
		var bmat := _make_emissive_mat(Color("#e8a264"), Color("#d6874b"), 0.85)
		_rooftop_bulb_mats.append(bmat)
		_create_visual_box("RoofStringBulb", Vector3(0.14, 0.14, 0.14), Vector3(lx, 6.52, -1.1), bmat)
		var l := OmniLight3D.new()
		l.position = Vector3(lx, 6.3, -0.35)
		l.light_color = Color("#d18c66") if lx < -10.0 else Color("#808ec9")
		l.light_energy = 1.05
		l.light_volumetric_fog_energy = 1.1
		l.omni_range = 8.5
		_world_root.add_child(l)
		_rooftop_pilot_lights.append(l)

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

	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color("#736442")
	stripe_mat.roughness = 0.65
	for lx in range(-18, 72, 4):
		var stripe := _create_visual_box("LaneDash_%d" % lx, Vector3(1.8, 0.012, 0.14), Vector3(float(lx), 0.008, 0.85), stripe_mat)
		stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Bay A: Fixer Kael Shopfront with crisp 1:1 Warped City tileset facade panels & animated signs
	_create_visual_box("ShopBayA_Wall", Vector3(7.2, 6.2, 1.4), Vector3(6.6, 3.1, -3.15), PixelArtFactory.get_brick_material())
	_spawn_tileset_panel("ShopBayA_DoorPanel", Rect2i(224, 176, 48, 64), Vector3(5.3, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("ShopBayA_WindowPanel", Rect2i(48, 16, 48, 64), Vector3(8.1, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("ShopBayA_Vent", Rect2i(176, 144, 32, 32), Vector3(3.7, 2.35, -2.42), 0.036)
	_create_visual_box("FixerAwning", Vector3(5.6, 0.16, 1.75), Vector3(6.6, 3.0, -1.60), PixelArtFactory.get_metal_material())
	_spawn_animated_sign("banner_coke", Vector3(4.3, 3.35, -2.25), 0.030)
	_spawn_animated_sign("banner_sushi", Vector3(7.2, 3.05, -1.72), 0.044)
	_spawn_pack_sprite("ShopOpenSign", "ENVIRONMENT/props/banner-open.png", Vector3(9.4, 2.25, -2.24), 0.032, false)

	# Alley Gap 1 (X = 10.5..15.5) with chain-link fence & Blender retro_car_80s
	_spawn_chain_link_fence(Vector3(13.0, 0.10, -2.30), 4.8, 2.2)
	_spawn_cyber_car(Vector3(14.2, 0.10, -2.65), Color("#1e2836"))

	# Bay B: Warehouse & Balcony Bay
	_create_visual_box("BayB_Wall", Vector3(10.5, 5.4, 1.4), Vector3(21.0, 2.7, -3.15), PixelArtFactory.get_concrete_material())
	_spawn_tileset_panel("BayB_ShutterPanel", Rect2i(224, 96, 48, 64), Vector3(18.6, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("BayB_PipePanel", Rect2i(160, 96, 48, 32), Vector3(21.8, 2.10, -2.42), 0.040)
	_spawn_pack_sprite("BayB_ControlBox", "ENVIRONMENT/props/control-box-3.png", Vector3(22.2, 0.65, -2.22), 0.038, true)
	_spawn_pack_sprite("BayB_HotelSign", "ENVIRONMENT/props/hotel-sign.png", Vector3(20.6, 3.70, -2.26), 0.034, false)
	_spawn_animated_sign("banner_big", Vector3(24.4, 3.20, -2.26), 0.028)

	# Alley Gap 2 (X = 26.5..31.8) with chain-link fence & animated signs
	_spawn_chain_link_fence(Vector3(29.0, 0.10, -2.30), 4.8, 2.2)
	_spawn_animated_sign("banner_side", Vector3(26.6, 3.60, -2.25), 0.038)
	_spawn_animated_sign("banner_neon", Vector3(33.4, 4.30, -2.15), 0.040)

	# Double-headed Volumetric Blender Streetlamps + Hanging Catenary Cables
	_spawn_industrial_streetlamp(Vector3(3.8, 0.08, -2.28), Color("#ffb057"))
	_spawn_industrial_streetlamp(Vector3(15.8, 0.08, -2.28), Color("#ffb057"))
	_spawn_industrial_streetlamp(Vector3(27.8, 0.08, -2.28), Color("#7eb6e6"))
	_spawn_catenary_cable(Vector3(3.8, 5.1, -2.1), Vector3(15.8, 5.1, -2.1), 0.65)
	_spawn_catenary_cable(Vector3(15.8, 5.1, -2.1), Vector3(27.8, 5.1, -2.1), 0.72)

	# Burning Oil Drums (oil_drum_fire.glb) & Sidewalk Steam Vents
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

	# Street Loot, Lore Terminal #1, Pushable Alley Dumpster, Elevated Balcony & Security Gantry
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
		"title": "Alley Dumpster",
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

	_create_visual_box("DepotCenterBay", Vector3(9.0, 5.2, 1.4), Vector3(55.5, 2.6, -3.15), PixelArtFactory.get_concrete_material())
	_spawn_tileset_panel("DepotCenterShutter", Rect2i(224, 16, 48, 64), Vector3(55.5, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("DepotSideDoor", Rect2i(224, 176, 48, 64), Vector3(53.0, 1.44, -2.42), 0.045)
	_spawn_animated_sign("banner_scroll", Vector3(51.2, 3.60, -2.26), 0.042)
	_spawn_pack_sprite("DepotArrowSign", "ENVIRONMENT/props/banner-arrow.png", Vector3(58.5, 3.55, -2.26), 0.042, false)
	_spawn_pack_sprite("DepotCtrlBox", "ENVIRONMENT/props/control-box-3.png", Vector3(60.0, 0.65, -2.22), 0.038, true)

	_spawn_chain_link_fence(Vector3(45.5, 0.10, -2.30), 8.5, 2.4)
	_spawn_cyber_car(Vector3(37.8, 0.10, -2.65), Color("#362028"))
	_spawn_cyber_car(Vector3(63.2, 0.10, -2.65), Color("#1d2b38"))

	var step_body := StaticBody3D.new()
	step_body.name = "DepotStepCrate"
	step_body.collision_layer = 1
	step_body.collision_mask = 0
	step_body.position = Vector3(44.2, 0.0, -0.55)
	_world_root.add_child(step_body)
	_add_collider_box(step_body, Vector3(1.8, 1.35, 1.9), Vector3(0.0, 0.675, 0.0))
	var step_mesh := PixelArtFactory.load_model_instance("loot_crate")
	if step_mesh != null:
		step_mesh.scale = Vector3(1.8, 2.04, 2.35)
		step_body.add_child(step_mesh)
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
		em.light_energy = 1.25
		em.light_volumetric_fog_energy = 1.2
		em.omni_range = 8.0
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
	# Layer 1 (Z = -34): Warped City starry dusk/sunset horizon backdrop
	var sky_tex := PixelArtFactory.load_warped_texture("demo/assets/environment/bg-1.png")
	if sky_tex != null:
		var px := 0.11
		var step_x := float(sky_tex.get_width()) * px - 0.1
		for i in range(-2, 5):
			var sp := _make_skyline_sprite(
				"SkyHorizon_%d" % i,
				sky_tex,
				Vector3(-12.0 + float(i) * step_x, 8.8, -34.0),
				px,
				Color(0.55, 0.62, 0.78, 1.0),
				false
			)
			_backdrop_root.add_child(sp)

	# Layer 2 (Z = -22): Cyberpunk Street warm purple/amber towers + Warped City mid skyline
	var back_tex := PixelArtFactory.load_street_texture("layers/back-buildings.png")
	var mid_tex := PixelArtFactory.load_warped_texture("demo/assets/environment/bg-2.png")
	if back_tex != null:
		var px_b := 0.092
		var step_b := float(back_tex.get_width()) * px_b - 0.2
		for i in range(-3, 7):
			var sp := _make_skyline_sprite(
				"MidBackSky_%d" % i,
				back_tex,
				Vector3(-12.0 + float(i) * step_b, 6.8, -22.0),
				px_b,
				Color(0.68, 0.68, 0.84, 1.0),
				true
			)
			_backdrop_root.add_child(sp)
	elif mid_tex != null:
		var px_m := 0.088
		var step_m := float(mid_tex.get_width()) * px_m - 0.2
		for i in range(-2, 5):
			var sp := _make_skyline_sprite(
				"MidSky_%d" % i,
				mid_tex,
				Vector3(-10.0 + float(i) * step_m, 6.6, -22.0),
				px_m,
				Color(0.68, 0.72, 0.88, 1.0),
				true
			)
			_backdrop_root.add_child(sp)

	# Layer 3 (Z = -12): Warped City detailed near megacity towers
	var near_tex := PixelArtFactory.load_warped_texture("ENVIRONMENT/background/near-buildings-bg.png")
	if near_tex != null:
		var px_n := 0.070
		var step_n := float(near_tex.get_width()) * px_n + 1.2
		for i in range(-2, 4):
			var sp := _make_skyline_sprite(
				"NearSky_%d" % i,
				near_tex,
				Vector3(-8.0 + float(i) * step_n, 5.2, -12.0),
				px_n,
				Color(0.76, 0.82, 0.94, 1.0),
				true
			)
			_backdrop_root.add_child(sp)

	# Animated Warped City flying hover-vehicles in the distant sky lane
	var vehicle_paths := [
		"SPRITES/vehicles/v-red.png",
		"SPRITES/vehicles/v-police.png",
		"SPRITES/vehicles/v-yellow.png",
		"SPRITES/vehicles/v-truck.png"
	]
	for i in range(8):
		var vtex := PixelArtFactory.load_warped_texture(vehicle_paths[i % vehicle_paths.size()])
		if vtex == null:
			continue
		var dir := 1.0 if (i % 2 == 0) else -1.0
		var vsp := Sprite3D.new()
		vsp.name = "HoverVehicle_%d" % i
		vsp.texture = vtex
		vsp.pixel_size = 0.022
		vsp.shaded = false
		vsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		vsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		vsp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Warped City vehicle sprites face left by default
		vsp.flip_h = dir > 0.0
		vsp.modulate = Color(0.80, 0.86, 0.96, 1.0)
		vsp.position = Vector3(
			-34.0 + float(i) * 16.5,
			7.8 + float((i * 3) % 7) * 0.95,
			-15.0 - float((i * 2) % 5) * 2.2
		)
		_backdrop_root.add_child(vsp)
		_hover_traffic.append({"node": vsp, "speed": dir * (3.6 + float(i % 4) * 1.2)})


func _build_foreground_curb_silhouettes() -> void:
	# Strictly low curb silhouettes (Y < 0.55) so nothing blocks the center view
	var mat_fg := StandardMaterial3D.new()
	mat_fg.albedo_color = Color("#080c12")
	mat_fg.roughness = 0.88

	for cx in range(-18, 70, 8):
		var bollard := _create_visual_box(
			"CurbBollard_%d" % cx,
			Vector3(0.22, 0.42, 0.22),
			Vector3(float(cx), 0.21, 3.30),
			mat_fg,
			_backdrop_root
		)
		bollard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var wheel_stop := _create_visual_box(
			"CurbStop_%d" % cx,
			Vector3(1.65, 0.14, 0.24),
			Vector3(float(cx) + 3.2, 0.07, 3.32),
			mat_fg,
			_backdrop_root
		)
		wheel_stop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _spawn_industrial_streetlamp(base_pos: Vector3, light_col: Color) -> void:
	var root_lamp := Node3D.new()
	root_lamp.position = base_pos
	_world_root.add_child(root_lamp)

	var lamp_model := PixelArtFactory.load_model_instance("streetlamp_double")
	if lamp_model != null:
		lamp_model.name = "StreetlampDoubleGLB"
		root_lamp.add_child(lamp_model)

	# Dual real volumetric downward SpotLight3D cones positioned under left & right cobra heads
	var heads: Array[float] = [-1.06, 1.06]
	for idx in range(heads.size()):
		var hx: float = heads[idx]
		var spot := SpotLight3D.new()
		spot.light_color = light_col
		spot.light_energy = 7.8
		spot.light_volumetric_fog_energy = 2.0
		spot.spot_range = 16.0
		spot.spot_angle = 54.0
		spot.spot_attenuation = 1.25
		spot.shadow_enabled = (idx == 0)
		spot.shadow_bias = 0.06
		spot.position = Vector3(hx, 5.26, 0.36)
		spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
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
	fl.light_energy = 2.2
	fl.light_volumetric_fog_energy = 1.8
	fl.omni_range = 7.8
	fl.omni_attenuation = 1.3
	fl.position = Vector3(0.0, 1.25, 0.0)
	drum.add_child(fl)
	_fire_lights.append(fl)

	if DisplayServer.get_name() == "headless":
		return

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
	tail_glow.omni_range = 3.6
	tail_glow.position = Vector3(-1.95, 0.65, 0.2)
	car.add_child(tail_glow)


func _tint_car_paint(node: Node, paint_col: Color) -> void:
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
		sp.play("idle")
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
