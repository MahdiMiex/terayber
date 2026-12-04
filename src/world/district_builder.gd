class_name DistrictBuilder
extends Node3D

## Builds the expansive 5-District 2.5D city (X: -28 .. +155):
## 1. Rooftop Safehouse (-28..+8) with Upgrade Pads, Wardrobe/Mirror & Metro Lift
## 2. Neon Rain Alley (+8..+48) with Fixer Kael, storefronts, pushable dumpster, Security Gate
## 3. Night Market Strip (+48..+88) with Ramen/Tech stalls, Sora, Dr. Mara, Citizens & Catwalks
## 4. Industrial Underpass & Cargo Yard (+88..+125) with Bridge Piers, Containers, Vance & Upper Catwalk
## 5. Transit Overpass & Boss Plaza (+125..+155) with Sector Gate Facade, Boss & Metro Fast-Travel

signal safehouse_pad_requested(station_id: String)
signal npc_dialogue_requested(npc: Node3D)
signal wardrobe_requested
signal metro_requested(station_id: String)
signal portal_requested(target_pos: Vector3, enter_interior: bool)

const ENEMY_ENFORCER_SCRIPT := preload("res://src/entities/enemies/enemy_enforcer.gd")
const ENEMY_BOSS_SCRIPT := preload("res://src/entities/enemies/enemy_boss.gd")
const ENEMY_DRONE_SCRIPT := preload("res://src/entities/enemies/enemy_drone.gd")
const NPC_CONTACT_SCRIPT := preload("res://src/entities/npcs/npc_contact.gd")
const LADDER_SCRIPT := preload("res://src/world/ladder_3d.gd")

const SKY_SPAN_MIN: float = -58.0
const SKY_SPAN_MAX: float = 190.0
const UNDERGROUND_Y: float = -5.5
const CLINIC_INTERIOR_Y: float = -22.0
const CLINIC_STREET_X: float = 60.0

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

var _market_mara_node: NPCContact
var _rooftop_mara_node: NPCContact
var _shaft_hatch_bodies: Dictionary = {}
var _cargo_gate: InteractableProp
var _cargo_searchlight: InteractableProp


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
	_market_mara_node = null
	_rooftop_mara_node = null
	_shaft_hatch_bodies.clear()
	_cargo_gate = null
	_cargo_searchlight = null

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
	_build_district_1_rooftop()
	_build_district_2_neon_alley()
	_build_district_3_night_market()
	_build_district_4_cargo_yard()
	_build_district_5_boss_plaza()
	_build_underground_sewers()
	_build_clinic_interior()
	_build_parallax_megacity()
	_build_foreground_curb_silhouettes()

	if not GameState.station_built.is_connected(_on_station_built):
		GameState.station_built.connect(_on_station_built)
	if not GameState.bounty_wave_requested.is_connected(_spawn_bounty_wave):
		GameState.bounty_wave_requested.connect(_spawn_bounty_wave)

	return Vector3(-12.0, 4.05, -0.3)


func _process(delta: float) -> void:
	_fx_time += delta

	for i in range(_fire_lights.size()):
		var fl := _fire_lights[i]
		if is_instance_valid(fl):
			var flicker := 0.8 + 0.25 * sin(_fx_time * (11.5 + float(i) * 2.3)) + 0.15 * sin(_fx_time * 23.0 + float(i))
			fl.light_energy = 2.1 * flicker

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
		if spd > 0.0 and sp.position.x > SKY_SPAN_MAX:
			sp.position.x = SKY_SPAN_MIN
		elif spd < 0.0 and sp.position.x < SKY_SPAN_MIN:
			sp.position.x = SKY_SPAN_MAX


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


func _build_depth_corridor_and_road() -> void:
	var bounds := StaticBody3D.new()
	bounds.name = "DepthBounds"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	_world_root.add_child(bounds)

	# Corridor spans X: -28 .. +154.5 and Y: -8 .. +18 (street + underground)
	_add_collider_box(bounds, Vector3(188.0, 26.0, 0.4), Vector3(63.0, 5.0, -2.02))
	_add_collider_box(bounds, Vector3(188.0, 26.0, 0.4), Vector3(63.0, 5.0, 1.25))
	_add_collider_box(bounds, Vector3(1.2, 26.0, 6.0), Vector3(-28.4, 5.0, -0.4))
	_add_collider_box(bounds, Vector3(1.2, 26.0, 6.0), Vector3(154.6, 5.0, -0.4))

	# Front asphalt lane (Z = -0.25 .. +3.60) stays continuous; back lane leaves clean shaft openings at X=22, 68, 112
	_create_solid_block("StreetAsphaltFront", Vector3(196.0, 1.0, 3.85), Vector3(65.0, -0.5, 1.675), PixelArtFactory.get_asphalt_material())
	var back_spans := [
		[-33.0, 20.8],
		[23.2, 66.8],
		[69.2, 110.8],
		[113.2, 163.0],
	]
	for idx in range(back_spans.size()):
		var x0 := float(back_spans[idx][0])
		var x1 := float(back_spans[idx][1])
		_create_solid_block("StreetAsphaltBack_%d" % idx, Vector3(x1 - x0, 1.0, 2.95), Vector3((x0 + x1) * 0.5, -0.5, -1.725), PixelArtFactory.get_asphalt_material())

	for sx in [22.0, 68.0, 112.0]:
		var hatch_body := StaticBody3D.new()
		hatch_body.name = "ShaftHatchCover_%d" % int(sx)
		hatch_body.collision_layer = 1
		hatch_body.collision_mask = 0
		hatch_body.position = Vector3(sx, -0.10, -1.225)
		_world_root.add_child(hatch_body)
		_add_collider_box(hatch_body, Vector3(2.4, 0.20, 1.95), Vector3.ZERO)
		_shaft_hatch_bodies[int(sx)] = hatch_body

		# Concrete shaft sleeve walls flanking the underground entry opening
		_create_visual_box("ShaftSleeveL_%d" % int(sx), Vector3(0.24, 1.5, 1.95), Vector3(sx - 1.18, -0.90, -1.15), PixelArtFactory.get_sewer_concrete_material())
		_create_visual_box("ShaftSleeveR_%d" % int(sx), Vector3(0.24, 1.5, 1.95), Vector3(sx + 1.18, -0.90, -1.15), PixelArtFactory.get_sewer_concrete_material())
		_create_visual_box("ShaftSleeveB_%d" % int(sx), Vector3(2.4, 1.5, 0.24), Vector3(sx, -0.90, -2.05), PixelArtFactory.get_sewer_concrete_material())

	_create_visual_box("BackSidewalk", Vector3(196.0, 0.10, 1.1), Vector3(65.0, 0.05, -2.65), PixelArtFactory.get_concrete_material())
	_create_visual_box("FrontCurb", Vector3(196.0, 0.08, 0.45), Vector3(65.0, 0.04, 3.35), PixelArtFactory.get_concrete_material())

	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color("#736442")
	stripe_mat.roughness = 0.65
	for lx in range(-26, 152, 4):
		var stripe := _create_visual_box("LaneDash_%d" % lx, Vector3(1.8, 0.012, 0.14), Vector3(float(lx), 0.008, 0.85), stripe_mat)
		stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_district_1_rooftop() -> void:
	# Main Blender truss deck placed at X=+3.0 -> covers X = -18.0 .. +3.0, stairs +3.0 .. +7.8
	var deck_col_body := StaticBody3D.new()
	deck_col_body.name = "RooftopDeckCol"
	deck_col_body.collision_layer = 1
	deck_col_body.collision_mask = 0
	deck_col_body.position = Vector3(-12.5, 3.76, -0.4)
	_world_root.add_child(deck_col_body)
	_add_collider_box(deck_col_body, Vector3(31.2, 0.48, 3.4), Vector3.ZERO)

	# Western annex extension (-28.0 .. -18.0) matching Blender deck elevation & steel framing
	_create_visual_box("RoofWestDeckPlate", Vector3(10.0, 0.26, 3.4), Vector3(-23.0, 3.87, -0.4), PixelArtFactory.get_deck_grating_material())
	_create_visual_box("RoofWestGirder", Vector3(10.0, 0.36, 0.24), Vector3(-23.0, 3.72, 1.22), PixelArtFactory.get_metal_material())
	_create_visual_box("RoofWestBackGirder", Vector3(10.0, 0.36, 0.24), Vector3(-23.0, 3.72, -2.02), PixelArtFactory.get_metal_material())
	for wx in [-27.2, -22.8, -18.4]:
		_create_visual_box("RoofWestColF_%d" % int(wx), Vector3(0.30, 3.65, 0.30), Vector3(wx, 1.82, 1.08), PixelArtFactory.get_metal_material())
		_create_visual_box("RoofWestColB_%d" % int(wx), Vector3(0.30, 3.65, 0.30), Vector3(wx, 1.82, -1.88), PixelArtFactory.get_metal_material())
	var west_end_fence := _create_visual_box("RoofWestEndFence", Vector3(0.05, 1.15, 3.2), Vector3(-27.95, 4.58, -0.4), PixelArtFactory.get_fence_material())
	west_end_fence.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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

	# Ground-level support alley below rooftop so zero void shows beneath deck
	_create_visual_box("UnderRoofBackWall", Vector3(30.0, 3.8, 1.2), Vector3(-13.0, 1.9, -3.15), PixelArtFactory.get_brick_material())
	_spawn_cyber_car(Vector3(-14.0, 0.10, -2.65), Color("#1b222e"))
	_spawn_burning_drum(Vector3(-5.5, 0.0, -1.95))

	# Rooftop props & beacons
	_spawn_pack_sprite("RoofUtilityAC1", "ENVIRONMENT/props/control-box-3.png", Vector3(-17.4, 4.54, -1.55), 0.036, true)
	_spawn_pack_sprite("RoofUtilityAC2", "ENVIRONMENT/props/control-box-1.png", Vector3(-5.6, 4.54, -1.55), 0.036, true)
	_spawn_pack_sprite("RoofAntennaSprite", "ENVIRONMENT/props/antenna.png", Vector3(-26.8, 6.64, -1.62), 0.055, true)

	var beacon_mat := _make_emissive_mat(Color("#ff3b4e"), Color("#ff3b4e"), 1.3)
	_beacon_mats.append(beacon_mat)
	var beacon := _create_visual_box("AntennaBeacon", Vector3(0.14, 0.14, 0.14), Vector3(-26.8, 9.25, -1.62), beacon_mat)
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
		roof_mon.position = Vector3(-22.5, 5.2, -1.42)
		_world_root.add_child(roof_mon)

	# Warm string lights across the rooftop
	_spawn_catenary_cable(Vector3(-26.5, 6.8, -1.1), Vector3(2.2, 6.8, -1.1), 0.35)
	for lx in [-24.0, -17.5, -11.0, -4.5, 1.0]:
		var bmat := _make_emissive_mat(Color("#e8a264"), Color("#d6874b"), 0.85)
		_rooftop_bulb_mats.append(bmat)
		_create_visual_box("RoofStringBulb", Vector3(0.14, 0.14, 0.14), Vector3(lx, 6.52, -1.1), bmat)
		var l := OmniLight3D.new()
		l.position = Vector3(lx, 6.3, -0.35)
		l.light_color = Color("#d18c66") if lx < -10.0 else Color("#808ec9")
		l.light_energy = 1.05
		l.light_volumetric_fog_energy = 0.85
		l.omni_range = 8.5
		_world_root.add_child(l)
		_rooftop_pilot_lights.append(l)

	# Rooftop [E] WARDROBE / MIRROR locker
	var wardrobe := _spawn_prop(InteractableProp.PropKind.WARDROBE_LOCKER, Vector3(-25.2, 4.0, -1.25), {"title": "Wardrobe"})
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


func _build_district_2_neon_alley() -> void:
	# Bay A: Fixer Kael Shopfront (X = 10..17.5)
	_create_visual_box("ShopBayA_Wall", Vector3(7.4, 6.2, 1.4), Vector3(13.5, 3.1, -3.15), PixelArtFactory.get_brick_material())
	_spawn_tileset_panel("ShopBayA_DoorPanel", Rect2i(224, 176, 48, 64), Vector3(11.8, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("ShopBayA_WindowPanel", Rect2i(48, 16, 48, 64), Vector3(14.8, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("ShopBayA_Vent", Rect2i(176, 144, 32, 32), Vector3(10.2, 2.35, -2.42), 0.036)
	_create_visual_box("FixerAwning", Vector3(5.8, 0.16, 1.45), Vector3(13.2, 2.85, -1.78), PixelArtFactory.get_metal_material())
	_spawn_animated_sign("banner_coke", Vector3(10.2, 4.45, -2.25), 0.030)
	_spawn_animated_sign("banner_sushi", Vector3(13.8, 2.70, -1.72), 0.042)
	_spawn_pack_sprite("ShopOpenSign", "ENVIRONMENT/props/banner-open.png", Vector3(16.0, 2.15, -2.24), 0.032, false)

	_spawn_vending_machine(Vector3(17.9, 0.0, -2.20), Color("#4ecdc4"))
	_spawn_street_bench(Vector3(15.2, 0.0, -2.15))
	_spawn_trash_clutter(Vector3(16.8, 0.0, -2.15))

	# Mid-Height Shop Balcony (Y = +3.8) overlooking Kael's alley + Fire Escape Ladder (X = +17.5)
	_create_solid_block("KaelShopBalcony", Vector3(6.2, 0.24, 2.0), Vector3(13.7, 3.68, -0.95), PixelArtFactory.get_deck_grating_material())
	_create_visual_box("KaelBalconyPostL", Vector3(0.18, 3.6, 0.18), Vector3(10.7, 1.8, -1.85), PixelArtFactory.get_metal_material())
	_create_visual_box("KaelBalconyPostR", Vector3(0.18, 3.6, 0.18), Vector3(16.7, 1.8, -1.85), PixelArtFactory.get_metal_material())
	_spawn_chain_link_fence(Vector3(13.7, 3.80, -1.92), 6.0, 0.92)
	var balc_light := OmniLight3D.new()
	balc_light.light_color = Color("#ffb057")
	balc_light.light_energy = 0.90
	balc_light.omni_range = 4.2
	balc_light.light_volumetric_fog_energy = 0.0
	balc_light.position = Vector3(12.2, 4.9, -1.2)
	_world_root.add_child(balc_light)

	var kael_balc_landing := _create_pass_through_slab("KaelBalconyLanding", Vector3(1.4, 0.24, 2.0), Vector3(17.5, 3.68, -0.95), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder(17.5, 0.0, 3.80, -0.95, {
		"style": Ladder3D.LadderStyle.FIRE_ESCAPE,
		"title": "FIRE ESCAPE",
		"pass_through_body": kael_balc_landing
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(11.8, 3.80, -0.95), {
		"title": "Kael Balcony Stash", "scrap": 22, "chips": 2
	})

	# Alley Gap 1 (X = 17.5..23.5) with chain-link fence, parked car & Alley Sewer Hatch (X = +22.0)
	_spawn_chain_link_fence(Vector3(20.5, 0.10, -2.30), 5.2, 2.2)
	_spawn_cyber_car(Vector3(21.6, 0.10, -2.65), Color("#1e2836"))
	_spawn_ladder(22.0, UNDERGROUND_Y, 0.0, -0.95, {
		"style": Ladder3D.LadderStyle.SEWER_HATCH,
		"title": "SEWER HATCH",
		"is_shaft": true,
		"pass_through_body": _shaft_hatch_bodies.get(22, null)
	})

	# Bay B: Warehouse & Balcony Bay (X = 24..35)
	_create_visual_box("BayB_Wall", Vector3(11.0, 5.4, 1.4), Vector3(29.5, 2.7, -3.15), PixelArtFactory.get_concrete_material())
	_spawn_tileset_panel("BayB_ShutterPanel", Rect2i(224, 96, 48, 64), Vector3(26.5, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("BayB_PipePanel", Rect2i(160, 96, 48, 32), Vector3(29.8, 2.10, -2.42), 0.040)
	_spawn_pack_sprite("BayB_ControlBox", "ENVIRONMENT/props/control-box-3.png", Vector3(30.4, 0.65, -2.22), 0.038, true)
	_spawn_pack_sprite("BayB_HotelSign", "ENVIRONMENT/props/hotel-sign.png", Vector3(28.5, 3.70, -2.26), 0.034, false)
	_spawn_animated_sign("banner_big", Vector3(32.5, 3.20, -2.26), 0.028)

	_spawn_chain_link_fence(Vector3(37.5, 0.10, -2.30), 5.4, 2.2)
	_spawn_animated_sign("banner_side", Vector3(34.6, 3.60, -2.25), 0.038)
	_spawn_animated_sign("banner_neon", Vector3(41.2, 4.20, -2.15), 0.040)

	# Streetlamps + Hanging Catenary Cables + Drums + Steam Vents
	_spawn_industrial_streetlamp(Vector3(10.2, 0.08, -2.28), Color("#ffb057"))
	_spawn_industrial_streetlamp(Vector3(23.5, 0.08, -2.28), Color("#ffb057"))
	_spawn_industrial_streetlamp(Vector3(35.8, 0.08, -2.28), Color("#7eb6e6"))
	_spawn_industrial_streetlamp(Vector3(46.2, 0.08, -2.28), Color("#ffb057"))
	_spawn_catenary_cable(Vector3(10.2, 5.1, -2.1), Vector3(23.5, 5.1, -2.1), 0.65)
	_spawn_catenary_cable(Vector3(23.5, 5.1, -2.1), Vector3(35.8, 5.1, -2.1), 0.72)
	_spawn_catenary_cable(Vector3(35.8, 5.1, -2.1), Vector3(46.2, 5.1, -2.1), 0.58)

	_spawn_burning_drum(Vector3(14.8, 0.0, -1.95))
	_spawn_burning_drum(Vector3(31.2, 0.0, 1.85))
	_spawn_steam_vent(Vector3(11.4, 0.10, -2.45))
	_spawn_steam_vent(Vector3(28.4, 0.10, -2.45))

	# Fixer Kael + 2 Ambient Street Citizens
	_spawn_npc("kael", "Kael", "Sector Zero Fixer", Vector3(12.5, 0.0, -0.75), {"flip_h": true})
	_spawn_npc("citizen_a1", "Alley Runner", "Resident", Vector3(16.0, 0.0, -1.15), {
		"ambient": true, "variant": 0, "patrol_radius": 1.6,
		"bubble_text": "Rain never stops in Sector Zero...",
		"talk_line": "Rain never stops in Sector Zero. Keep your blade sharp past the security gate."
	})
	_spawn_npc("citizen_a2", "Night Shift", "Resident", Vector3(28.0, 0.0, -1.25), {
		"ambient": true, "variant": 1, "patrol_radius": 1.4,
		"bubble_text": "Sewer hatch at X=22 links straight under the market.",
		"talk_line": "That sewer hatch by the parked car drops straight into the maintenance tunnels under Night Market."
	})

	# Props, Dumpster, Catwalk, Fire Escape, Security Gate & Relay Power Cell Vault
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
	var alley_balc_landing := _create_pass_through_slab("AlleyBalconyLanding", Vector3(1.4, 0.26, 2.2), Vector3(28.4, 2.47, -0.55), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder(28.4, 0.0, 2.60, -0.75, {
		"style": Ladder3D.LadderStyle.FIRE_ESCAPE,
		"title": "BALCONY LADDER",
		"pass_through_body": alley_balc_landing
	})
	_create_visual_box("BalconyPostL", Vector3(0.20, 2.4, 0.20), Vector3(29.0, 1.2, -1.55), PixelArtFactory.get_metal_material())
	_create_visual_box("BalconyPostR", Vector3(0.20, 2.4, 0.20), Vector3(33.6, 1.2, -1.55), PixelArtFactory.get_metal_material())
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(32.0, 2.60, -0.55), {
		"title": "Hidden Balcony Cache", "scrap": 18, "chips": 1
	})

	_create_solid_block("GateBypassCatwalk", Vector3(7.0, 0.24, 2.0), Vector3(38.5, 3.13, -0.55), PixelArtFactory.get_deck_grating_material())
	_spawn_prop(InteractableProp.PropKind.HACKABLE_GATE, Vector3(38.5, 0.0, 0.0), {"ram_cost": 2})
	_spawn_prop(InteractableProp.PropKind.SEARCHLIGHT, Vector3(37.0, 5.1, -0.8), {"ram_cost": 1})

	_spawn_enforcer(Vector3(43.2, 0.0, -0.3))
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(46.0, 0.0, -0.65), {
		"title": "Mk.IV Power Cell Vault", "scrap": 16, "chips": 1, "cells": 1
	})


func _build_district_3_night_market() -> void:
	# Vibrant sheltered Night Market Strip (X: 48..88): Clinic Entrance (X=60), Sora, Catwalks & Roof Awnings (Y=+4.0)
	_create_visual_box("MarketWallW", Vector3(14.0, 6.2, 1.4), Vector3(57.0, 3.1, -3.15), PixelArtFactory.get_brick_material())
	_spawn_tileset_panel("MarketShutterW", Rect2i(224, 16, 48, 64), Vector3(53.0, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("MarketClinicDoorPanel", Rect2i(224, 176, 48, 64), Vector3(CLINIC_STREET_X, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("MarketWindowW", Rect2i(48, 16, 48, 64), Vector3(63.4, 1.44, -2.42), 0.045)

	# Dr. Mara's Enterable Clinic Entrance (X = +60.0)
	_spawn_market_stall("ClinicEntranceStall", Vector3(CLINIC_STREET_X, 0.0, -2.15), Color("#43f0b8"), Color("#43f0b8"), false)
	var clinic_portal := _spawn_prop(InteractableProp.PropKind.DOOR_PORTAL, Vector3(CLINIC_STREET_X, 0.0, -1.72), {
		"title": "ENTER CLINIC",
		"target_pos": Vector3(56.5, CLINIC_INTERIOR_Y, -0.45),
		"enter_interior": true,
		"accent_color": Color("#43f0b8")
	})
	clinic_portal.name = "ClinicEntrancePortal"
	clinic_portal.portal_requested.connect(func(tp: Vector3, enter_int: bool) -> void: portal_requested.emit(tp, enter_int))

	# Sora's Ramen & Synth Stall (shifted cleanly east to X = +64.2)
	_spawn_market_stall("SoraRamenStall", Vector3(64.2, 0.0, -2.15), Color("#ff52c2"), Color("#4ecdc4"), true)
	_spawn_animated_sign("banner_sushi", Vector3(64.2, 2.75, -1.82), 0.040)
	_spawn_animated_sign("banner_coke", Vector3(56.2, 4.75, -2.22), 0.032)
	_spawn_animated_sign("banner_scroll", Vector3(67.2, 4.75, -2.22), 0.040)

	_create_visual_box("MarketWallE", Vector3(15.5, 6.2, 1.4), Vector3(74.5, 3.1, -3.15), PixelArtFactory.get_concrete_material())
	_spawn_tileset_panel("MarketDoorE", Rect2i(224, 176, 48, 64), Vector3(73.8, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("MarketWindowE", Rect2i(48, 16, 48, 64), Vector3(77.5, 1.44, -2.42), 0.045)
	_spawn_pack_sprite("MarketHotelSign", "ENVIRONMENT/props/hotel-sign.png", Vector3(72.0, 4.95, -2.25), 0.036, false)
	_spawn_animated_sign("banner_neon", Vector3(81.5, 4.40, -2.20), 0.040)

	_spawn_chain_link_fence(Vector3(49.2, 0.10, -2.30), 3.6, 2.2)
	_spawn_chain_link_fence(Vector3(84.2, 0.10, -2.30), 5.6, 2.2)

	# Glowing Vending Machines, Benches, Trash, Steam Vents, Streetlamps & Overhead Cables
	_spawn_vending_machine(Vector3(50.6, 0.0, -2.22), Color("#ff6be0"))
	_spawn_vending_machine(Vector3(71.6, 0.0, -2.22), Color("#ffae52"))
	_spawn_street_bench(Vector3(55.2, 0.0, -2.15))
	_spawn_street_bench(Vector3(75.4, 0.0, -2.15))
	_spawn_trash_clutter(Vector3(53.8, 0.0, -2.18))
	_spawn_trash_clutter(Vector3(68.2, 0.0, 1.75))
	_spawn_steam_vent(Vector3(58.0, 0.10, -2.45))
	_spawn_steam_vent(Vector3(72.0, 0.10, -2.45))

	_spawn_industrial_streetlamp(Vector3(55.5, 0.08, -2.28), Color("#ff98d6"))
	_spawn_industrial_streetlamp(Vector3(67.5, 0.08, -2.28), Color("#4ecdc4"))
	_spawn_industrial_streetlamp(Vector3(80.5, 0.08, -2.28), Color("#ffb057"))
	_spawn_catenary_cable(Vector3(46.2, 5.1, -2.1), Vector3(55.5, 5.1, -2.1), 0.55)
	_spawn_catenary_cable(Vector3(55.5, 5.1, -2.1), Vector3(67.5, 5.1, -2.1), 0.65)
	_spawn_catenary_cable(Vector3(67.5, 5.1, -2.1), Vector3(80.5, 5.1, -2.1), 0.68)

	# Market Sub-Stairs (X = +68.0) descending into Underground Sub-Metro (Y = -5.5)
	_spawn_ladder(68.0, UNDERGROUND_Y, 0.0, -0.95, {
		"style": Ladder3D.LadderStyle.STAIRS,
		"title": "SUB-METRO STAIRS",
		"is_shaft": true,
		"accent_color": Color("#4ecdc4"),
		"pass_through_body": _shaft_hatch_bodies.get(68, null)
	})

	# Mid-level Market Catwalk (Y top = 2.57) + Upper Roof Awning Catwalk (Y top = 4.0)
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
	var m_mid_landing := _create_pass_through_slab("MarketMidLanding", Vector3(1.4, 0.24, 1.8), Vector3(55.5, 2.45, -0.45), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder(55.5, 0.0, 2.57, -0.65, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "MARKET CATWALK",
		"pass_through_body": m_mid_landing
	})
	_create_visual_box("MarketCatwalkPostL", Vector3(0.22, 2.4, 0.22), Vector3(56.4, 1.2, -1.35), PixelArtFactory.get_metal_material())
	_create_visual_box("MarketCatwalkPostR", Vector3(0.22, 2.4, 0.22), Vector3(70.0, 1.2, -1.35), PixelArtFactory.get_metal_material())

	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(62.2, 2.57, -0.45), {
		"title": "Market Balcony Locker", "scrap": 16, "chips": 1, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(68.2, 2.57, -0.85), {
		"title": "Market Wire Terminal", "lore_id": "lore_market"
	})

	# Elevated Night Market Roof Awnings & Sky-Catwalk (Y = +4.0, X = 52.8 .. 77.6) with String Lights
	_create_solid_block("MarketRoofAwningW", Vector3(11.0, 0.24, 2.0), Vector3(58.3, 3.88, -0.95), PixelArtFactory.get_deck_grating_material())
	var m_top_conn_landing := _create_pass_through_slab("MarketTopConnLanding", Vector3(1.4, 0.24, 2.0), Vector3(64.5, 3.88, -0.95), PixelArtFactory.get_deck_grating_material())
	_create_solid_block("MarketRoofAwningE", Vector3(12.4, 0.24, 2.0), Vector3(71.4, 3.88, -0.95), PixelArtFactory.get_deck_grating_material())
	var m_west_landing := _create_pass_through_slab("MarketTopWestLanding", Vector3(1.4, 0.24, 2.0), Vector3(52.1, 3.88, -0.95), PixelArtFactory.get_deck_grating_material())
	var m_east_landing := _create_pass_through_slab("MarketTopEastLanding", Vector3(1.4, 0.24, 2.0), Vector3(78.3, 3.88, -0.95), PixelArtFactory.get_deck_grating_material())

	_spawn_chain_link_fence(Vector3(65.2, 4.00, -1.92), 25.0, 0.90)
	_spawn_ladder(52.1, 0.0, 4.00, -0.95, {
		"style": Ladder3D.LadderStyle.FIRE_ESCAPE,
		"title": "MARKET ROOF ESCAPE",
		"pass_through_body": m_west_landing
	})
	_spawn_ladder(64.5, 2.57, 4.00, -0.80, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "AWNING LADDER",
		"pass_through_body": m_top_conn_landing
	})
	_spawn_ladder(78.3, 0.0, 4.00, -0.95, {
		"style": Ladder3D.LadderStyle.STAIRS,
		"title": "MARKET ROOF STAIRS",
		"accent_color": Color("#ff98d6"),
		"pass_through_body": m_east_landing
	})

	# Warm string lights over the Market Y=+4.0 Roof Awning Catwalk
	_spawn_catenary_cable(Vector3(52.0, 6.25, -1.35), Vector3(65.0, 6.25, -1.35), 0.34)
	_spawn_catenary_cable(Vector3(65.0, 6.25, -1.35), Vector3(78.5, 6.25, -1.35), 0.34)
	for lx in [54.5, 59.0, 63.5, 68.0, 72.5, 76.5]:
		var m_col := Color("#ffae52") if int(lx) % 2 == 0 else Color("#ff75cb")
		var bmat := _make_emissive_mat(m_col.lightened(0.25), m_col, 1.15)
		_create_visual_box("MarketStringBulb_%d" % int(lx), Vector3(0.14, 0.14, 0.14), Vector3(lx, 5.96, -1.35), bmat)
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
	_spawn_npc("sora", "Sora", "Night Market Vendor", Vector3(64.2, 0.0, -1.05), {"flip_h": false})
	if GameState.stations.get("ripperdoc_rig", false):
		_relocate_mara_to_rooftop(Vector3(-7.6, 4.0, -0.45))

	# 3 Ambient Street Citizens strolling/leaning in Night Market
	_spawn_npc("citizen_m1", "Noodle Patron", "Market Local", Vector3(52.5, 0.0, -1.15), {
		"ambient": true, "variant": 2, "patrol_radius": 1.3,
		"bubble_text": "Sora's ramen stall is the only warm spot left.",
		"talk_line": "Sora's ramen stall is the only warm spot in Sector Zero. Check her back stock for synth dyes and weapon rifling."
	})
	_spawn_npc("citizen_m2", "Net Scroller", "Market Local", Vector3(73.4, 0.0, -1.20), {
		"ambient": true, "variant": 0, "patrol_radius": 1.8,
		"bubble_text": "Dr. Mara's clinic door is lit right next to Sora.",
		"talk_line": "Dr. Mara runs her cyberware clinic inside the lit backroom at X=60 — build a Rooftop Rig and she'll move upstairs."
	})
	_spawn_npc("citizen_m3", "Courier", "Market Local", Vector3(76.8, 0.0, -1.10), {
		"ambient": true, "variant": 1, "patrol_radius": 0.0, "flip_h": true,
		"bubble_text": "Sub-Metro stairs drop straight down at X=68.",
		"talk_line": "Take the Sub-Metro stairs at X=68 to bypass street patrols, or swipe the Metro kiosk back to your roof."
	})

	# Market Metro Terminal + Border Skirmish (kept well outside Old Vance's 6.0m safe zone!)
	_spawn_metro_terminal("market", Vector3(79.6, 0.0, -1.35))
	_spawn_enforcer(Vector3(81.8, 0.0, -0.3))
	_spawn_drone(Vector3(82.5, 2.5, -0.3))


func _build_district_4_cargo_yard() -> void:
	# Heavier industrial underpass (X: 88..125): raised concrete overhead highway deck for Y=+5.8 container headroom
	_create_visual_box("UnderpassDeckSlab", Vector3(38.0, 0.95, 6.2), Vector3(106.5, 9.0, -0.4), PixelArtFactory.get_concrete_material())
	_create_visual_box("UnderpassGirder", Vector3(38.0, 0.55, 0.45), Vector3(106.5, 8.35, 2.4), PixelArtFactory.get_metal_material())
	for px in [90.0, 99.0, 108.0, 117.0, 124.0]:
		_create_visual_box("BridgePierB_%d" % int(px), Vector3(1.15, 8.8, 0.95), Vector3(px, 4.4, -2.55), PixelArtFactory.get_concrete_material())
		var front_foot := _create_visual_box("BridgePierF_%d" % int(px), Vector3(0.85, 0.50, 0.55), Vector3(px, 0.25, 3.30), PixelArtFactory.get_concrete_material())
		front_foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Industrial back walls & background props
	_create_visual_box("CargoBackBay", Vector3(12.0, 5.2, 1.4), Vector3(103.5, 2.6, -3.15), PixelArtFactory.get_concrete_material())
	_spawn_tileset_panel("CargoShutter", Rect2i(224, 96, 48, 64), Vector3(103.5, 1.44, -2.42), 0.045)
	_spawn_cyber_car(Vector3(121.0, 0.10, -2.65), Color("#2b232a"))
	_spawn_pack_sprite("CargoArrow", "ENVIRONMENT/props/banner-arrow.png", Vector3(120.5, 3.6, -2.25), 0.042, false)
	_spawn_animated_sign("banner_big", Vector3(107.2, 4.6, -2.24), 0.030)

	# Lamps, Emergency Strobes, Oil Drums, Steam Vents
	_spawn_industrial_streetlamp(Vector3(92.5, 0.08, -2.28), Color("#ff8a4c"))
	_spawn_industrial_streetlamp(Vector3(105.5, 0.08, -2.28), Color("#ffb057"))
	_spawn_industrial_streetlamp(Vector3(119.5, 0.08, -2.28), Color("#7eb6e6"))
	_spawn_catenary_cable(Vector3(92.5, 5.1, -2.1), Vector3(105.5, 5.1, -2.1), 0.65)
	_spawn_catenary_cable(Vector3(105.5, 5.1, -2.1), Vector3(119.5, 5.1, -2.1), 0.65)

	_spawn_burning_drum(Vector3(90.2, 0.0, -1.90))
	_spawn_burning_drum(Vector3(110.5, 0.0, 1.85))
	_spawn_steam_vent(Vector3(98.5, 0.10, -2.45))
	_spawn_steam_vent(Vector3(114.8, 0.10, -2.45))

	for ex in [95.0, 115.0]:
		var em := OmniLight3D.new()
		em.position = Vector3(ex, 7.5, -0.2)
		em.light_color = Color("#ff7048")
		em.light_energy = 1.25
		em.light_volumetric_fog_energy = 0.85
		em.omni_range = 8.5
		_world_root.add_child(em)
		_emergency_lights.append(em)

	# Old Vance + Cargo Yard Metro Terminal
	_spawn_npc("vance", "Old Vance", "Underpass Scavenger", Vector3(91.5, 0.0, -1.05), {"flip_h": false})
	_spawn_metro_terminal("cargo", Vector3(93.8, 0.0, -1.35))

	# Climbable Stacked Shipping Containers (Y = +3.2 & Y = +5.8) forming high-ground route over Laser Gantry!
	# West Container (X = 96.4 .. 101.6, top Y = 3.2)
	_spawn_playable_container("CargoContainerWest", 99.0, 5.2, 0.0, 3.2, Color("#254a4f"))
	var c_west_landing := _create_pass_through_slab("CargoWestLanding", Vector3(1.4, 0.20, 1.9), Vector3(95.7, 3.10, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder(95.7, 0.0, 3.20, -1.05, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "CARGO CONTAINER",
		"pass_through_body": c_west_landing
	})

	# Overhead Catwalk Span flying directly above the Y=3.0 Laser Gantry (X = 101.6 .. 105.0, Y = 3.2)
	_create_solid_block("CargoGantryBridge", Vector3(3.4, 0.18, 1.9), Vector3(103.3, 3.11, -1.05), PixelArtFactory.get_deck_grating_material())

	# Center Container (Y = 0..3.2) + Upper Stacked Container (Y = 3.2..5.8)
	_spawn_playable_container("CargoContainerMidLow", 107.7, 5.4, 0.0, 3.2, Color("#3f3328"))
	_spawn_playable_container("CargoContainerHigh", 107.45, 5.9, 3.2, 5.8, Color("#343e4f"))
	var c_high_w_landing := _create_pass_through_slab("CargoHighWestLanding", Vector3(1.4, 0.20, 1.9), Vector3(103.8, 5.70, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder(103.8, 3.20, 5.80, -1.05, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "UPPER STACK",
		"pass_through_body": c_high_w_landing
	})

	# High Steel Crane Catwalk (Y = 5.8, X = 110.4 .. 116.0) bridging over Storm Drain Bay
	_create_solid_block("CargoHighCraneWalk", Vector3(5.6, 0.20, 1.9), Vector3(113.2, 5.70, -1.05), PixelArtFactory.get_deck_grating_material())
	var c_high_e_landing := _create_pass_through_slab("CargoHighEastLanding", Vector3(1.4, 0.20, 1.9), Vector3(116.7, 5.70, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder(116.7, 3.20, 5.80, -1.05, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "UPPER STACK",
		"pass_through_body": c_high_e_landing
	})

	# East Container (X = 113.8 .. 118.7, Y = 3.2) + Street Descent Ladder (X = 119.4)
	_spawn_playable_container("CargoContainerEast", 116.25, 4.9, 0.0, 3.2, Color("#4f3325"))
	var c_east_landing := _create_pass_through_slab("CargoEastLanding", Vector3(1.4, 0.20, 1.9), Vector3(119.4, 3.10, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder(119.4, 0.0, 3.20, -1.05, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "CARGO CONTAINER",
		"pass_through_body": c_east_landing
	})

	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(99.0, 3.20, -1.15), {
		"title": "Depot Manifest Terminal", "lore_id": "lore_yard"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(107.6, 5.80, -1.05), {
		"title": "High-Stack Crane Cache", "scrap": 24, "chips": 2, "stims": 1
	})

	# Cargo Yard Storm Drain (X = +112.0, past Laser Gantry at X = 102.5!)
	_spawn_ladder(112.0, UNDERGROUND_Y, 0.0, -0.95, {
		"style": Ladder3D.LadderStyle.SEWER_HATCH,
		"title": "STORM DRAIN",
		"is_shaft": true,
		"accent_color": Color("#4ecdc4"),
		"pass_through_body": _shaft_hatch_bodies.get(112, null)
	})

	# Hackable Laser Security Gantry & Searchlight (also controllable via Underground Junction Box!)
	_cargo_gate = _spawn_prop(InteractableProp.PropKind.HACKABLE_GATE, Vector3(102.5, 0.0, 0.0), {"ram_cost": 2})
	_cargo_searchlight = _spawn_prop(InteractableProp.PropKind.SEARCHLIGHT, Vector3(112.0, 5.1, -0.8), {"ram_cost": 1})

	# Patrolling Enforcers & Drones (well outside Vance's 6.0m safe zone) + Lost Power Core + Vault
	_spawn_enforcer(Vector3(105.0, 0.0, -0.3))
	_spawn_drone(Vector3(109.0, 2.5, -0.3))
	_spawn_enforcer(Vector3(115.5, 0.0, -0.3))
	_spawn_drone(Vector3(119.5, 2.6, -0.3))

	_spawn_prop(InteractableProp.PropKind.VANCE_POWER_CORE, Vector3(118.2, 0.0, -0.55), {"title": "Lost Power Core"})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(121.4, 0.0, -0.70), {
		"title": "Cargo Fusion Vault", "scrap": 18, "chips": 1, "stims": 1
	})


func _build_underground_sewers() -> void:
	# Connected Underground Maintenance Sewers & Sub-Metro (X: +18 .. +118, floor Y = -5.5)
	_create_solid_block("SewerFloor", Vector3(102.0, 0.8, 6.2), Vector3(68.0, UNDERGROUND_Y - 0.4, -0.3), PixelArtFactory.get_sewer_concrete_material())
	_create_solid_block("SewerEndWallW", Vector3(1.2, 5.8, 6.2), Vector3(17.4, -2.6, -0.3), PixelArtFactory.get_sewer_concrete_material())
	_create_solid_block("SewerEndWallE", Vector3(1.2, 5.8, 6.2), Vector3(118.6, -2.6, -0.3), PixelArtFactory.get_sewer_concrete_material())
	_create_visual_box("SewerBackWall", Vector3(102.0, 5.2, 1.0), Vector3(68.0, -3.0, -2.55), PixelArtFactory.get_sewer_concrete_material())

	# Concrete tunnel ceiling slabs segmented around the 3 shaft openings (X=22, 68, 112)
	var ceil_spans := [
		[18.0, 20.8],
		[23.2, 66.8],
		[69.2, 110.8],
		[113.2, 118.0],
	]
	for idx in range(ceil_spans.size()):
		var cx0 := float(ceil_spans[idx][0])
		var cx1 := float(ceil_spans[idx][1])
		_create_solid_block("SewerCeiling_%d" % idx, Vector3(cx1 - cx0, 0.36, 4.2), Vector3((cx0 + cx1) * 0.5, -1.24, -0.35), PixelArtFactory.get_sewer_concrete_material())

	# Shallow reflective drainage water channel along the sewer floor (leverages existing SSR)
	var water_strip := _create_visual_box("SewerDrainageWater", Vector3(98.5, 0.02, 1.45), Vector3(68.0, UNDERGROUND_Y + 0.01, -0.45), PixelArtFactory.get_sewer_water_material())
	water_strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Concrete tunnel arch ribs every 6m + thick overhead industrial pipes
	var pipe_mat := StandardMaterial3D.new()
	pipe_mat.albedo_color = Color("#2e3a42")
	pipe_mat.roughness = 0.52
	pipe_mat.metallic = 0.55

	for ax in range(20, 118, 6):
		_create_visual_box("SewerArchCol_%d" % ax, Vector3(0.55, 4.3, 0.45), Vector3(float(ax), -3.35, -2.02), PixelArtFactory.get_sewer_concrete_material())
		_create_visual_box("SewerArchBeam_%d" % ax, Vector3(0.55, 0.42, 3.6), Vector3(float(ax), -1.48, -0.45), PixelArtFactory.get_sewer_concrete_material())

	_create_cylinder("SewerPipeMainA", 0.18, 99.0, Vector3(68.0, -1.86, -1.78), Vector3(0.0, 0.0, 90.0), pipe_mat)
	_create_cylinder("SewerPipeMainB", 0.13, 99.0, Vector3(68.0, -2.26, -1.86), Vector3(0.0, 0.0, 90.0), PixelArtFactory.get_crate_material())
	for fx in range(24, 116, 8):
		_create_visual_box("PipeFlange_%d" % fx, Vector3(0.16, 0.52, 0.50), Vector3(float(fx), -1.96, -1.80), PixelArtFactory.get_metal_material())

	# Moderated warm-amber / sickly-teal bulkhead maintenance lights (zero blinding neon, zero white fog)
	var bulb_xs := [22.0, 32.0, 42.0, 52.0, 62.0, 68.0, 76.0, 86.0, 98.0, 108.0, 112.0]
	for i in range(bulb_xs.size()):
		var bx := float(bulb_xs[i])
		var is_amber := (i % 2 == 0)
		var l_col := Color("#c48a46") if is_amber else Color("#3c8f82")
		var b_mat := _make_emissive_mat(l_col, l_col, 0.95)
		var cage := _create_visual_box("SewerBulkhead_%d" % i, Vector3(0.36, 0.14, 0.18), Vector3(bx, -2.65, -1.95), b_mat)
		cage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var l := OmniLight3D.new()
		l.light_color = l_col
		l.light_energy = 1.05
		l.omni_range = 7.6
		l.omni_attenuation = 1.25
		l.light_volumetric_fog_energy = 0.0
		l.shadow_enabled = false
		l.position = Vector3(bx, -2.75, -0.95)
		_world_root.add_child(l)

	# Subtle dripping water particles from overhead industrial pipes
	if DisplayServer.get_name() != "headless":
		for dx in [29.0, 44.0, 60.0, 77.0, 94.0, 107.0]:
			_spawn_sewer_drip(Vector3(dx, -1.95, -1.15))

	# 3 Subterranean Loot Caches (Power Cells & Data Chips)
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(36.5, UNDERGROUND_Y, -1.05), {
		"title": "Sewer Maintenance Cache", "scrap": 18, "chips": 1, "cells": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(78.5, UNDERGROUND_Y, -1.05), {
		"title": "Sub-Metro Supply Locker", "scrap": 20, "chips": 2, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(103.5, UNDERGROUND_Y, -1.05), {
		"title": "Culvert Reserve Vault", "scrap": 16, "chips": 1, "cells": 1
	})

	# Hackable Underground Relay Junction Box ([Q] HACK) disabling Cargo Yard Laser Gantry & Turret above
	var junction := _spawn_prop(InteractableProp.PropKind.JUNCTION_BOX, Vector3(98.5, UNDERGROUND_Y, -1.25), {
		"ram_cost": 1, "action_label": "HACK STREET RELAY"
	})
	junction.name = "UndergroundJunctionBox"
	junction.junction_hacked.connect(_on_underground_junction_hacked)

	# 2 Patrolling Subterranean Security Drones (kept >16m away from X=22, 68, 112 ladder landings)
	_spawn_drone(Vector3(45.0, UNDERGROUND_Y + 1.7, -0.3))
	_spawn_drone(Vector3(90.0, UNDERGROUND_Y + 1.7, -0.3))


func _on_underground_junction_hacked() -> void:
	if _cargo_gate != null and is_instance_valid(_cargo_gate):
		_cargo_gate.remote_disable()
	if _cargo_searchlight != null and is_instance_valid(_cargo_searchlight):
		_cargo_searchlight.remote_disable()
	GameState.push_notification("UNDERGROUND RELAY OVERRIDDEN — STREET LASER GANTRY & SEARCHLIGHT DISABLED ABOVE!")


func _spawn_sewer_drip(pos: Vector3) -> void:
	var drip := GPUParticles3D.new()
	drip.amount = 6
	drip.lifetime = 1.25
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.18, 0.04, 0.12)
	proc.direction = Vector3(0.0, -1.0, 0.0)
	proc.spread = 3.0
	proc.initial_velocity_min = 0.6
	proc.initial_velocity_max = 1.2
	proc.gravity = Vector3(0.0, -6.5, 0.0)
	drip.process_material = proc

	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(0.025, 0.14, 0.025)
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_color = Color(0.55, 0.82, 0.85, 0.42)
	drop_mesh.material = dmat
	drip.draw_pass_1 = drop_mesh
	drip.position = pos
	_world_root.add_child(drip)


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
	_create_visual_box("ClinicBackWall", Vector3(24.0, 10.0, 1.0), Vector3(60.0, CLINIC_INTERIOR_Y + 2.5, -2.55), wall_mat)

	var clinic_bounds := StaticBody3D.new()
	clinic_bounds.name = "ClinicDepthBounds"
	clinic_bounds.collision_layer = 1
	clinic_bounds.collision_mask = 0
	_world_root.add_child(clinic_bounds)
	_add_collider_box(clinic_bounds, Vector3(14.0, 6.0, 0.4), Vector3(60.0, CLINIC_INTERIOR_Y + 2.5, -2.02))
	_add_collider_box(clinic_bounds, Vector3(14.0, 6.0, 0.4), Vector3(60.0, CLINIC_INTERIOR_Y + 2.5, 1.25))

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
		mon.play("idle")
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
			_create_visual_box("ClinicCanister_%d_%d" % [int(sx), int(sy * 10)], Vector3(0.24, 0.28, 0.24), Vector3(sx - 0.25, CLINIC_INTERIOR_Y + sy + 0.17, -1.76), _make_emissive_mat(Color("#2a5458"), Color("#4ecdc4"), 0.55))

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
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.68
	mat.metallic = 0.35
	var rib_mat := StandardMaterial3D.new()
	rib_mat.albedo_color = tint.darkened(0.25)
	rib_mat.roughness = 0.72
	rib_mat.metallic = 0.38

	# Solid roof deck spanning playable Z-band (-1.95 .. -0.15)
	_create_solid_block(node_name + "TopDeck", Vector3(width_x, 0.20, 1.9), Vector3(center_x, top_y - 0.10, -1.05), mat)
	# Container wall body tucked along Z = -1.70 so street combat lane (Z = -0.3) stays passable below
	_create_visual_box(node_name + "Body", Vector3(width_x, h - 0.20, 1.35), Vector3(center_x, base_y + (h - 0.20) * 0.5, -1.72), mat)
	var rib_count := maxi(3, int(floor(width_x / 1.1)))
	for i in range(rib_count):
		var rx := center_x - width_x * 0.42 + float(i) * (width_x * 0.84 / float(maxi(1, rib_count - 1)))
		_create_visual_box(node_name + "Rib_%d" % i, Vector3(0.12, h - 0.32, 1.40), Vector3(rx, base_y + (h - 0.20) * 0.5, -1.72), rib_mat)


func _build_district_5_boss_plaza() -> void:
	# Dramatic Open Plaza (X: 125..155) framed by massive closed Sector Gate / Metro Station Facade
	_create_visual_box("PlazaBackWall", Vector3(29.0, 7.6, 1.4), Vector3(139.5, 3.8, -3.15), PixelArtFactory.get_concrete_material())
	_spawn_tileset_panel("PlazaFacadePanelA", Rect2i(224, 96, 48, 64), Vector3(132.0, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("PlazaFacadePanelB", Rect2i(224, 16, 48, 64), Vector3(144.0, 1.44, -2.42), 0.045)
	_spawn_animated_sign("banner_side", Vector3(135.5, 4.10, -2.25), 0.040)
	_spawn_animated_sign("banner_neon", Vector3(147.0, 4.10, -2.25), 0.040)

	# Overpass steel arch beams framing the Boss Plaza
	for ox in [128.0, 138.0, 148.0]:
		_create_visual_box("PlazaArchCol_%d" % int(ox), Vector3(0.75, 8.2, 0.75), Vector3(ox, 4.1, -2.35), PixelArtFactory.get_metal_material())
		_create_visual_box("PlazaArchBeam_%d" % int(ox), Vector3(0.75, 0.65, 6.2), Vector3(ox, 8.1, 0.2), PixelArtFactory.get_metal_material())

	_spawn_industrial_streetlamp(Vector3(129.0, 0.08, -2.28), Color("#ff6870"))
	_spawn_industrial_streetlamp(Vector3(140.5, 0.08, -2.28), Color("#ffb057"))
	_spawn_industrial_streetlamp(Vector3(150.5, 0.08, -2.28), Color("#4ecdc4"))
	_spawn_catenary_cable(Vector3(129.0, 5.1, -2.1), Vector3(140.5, 5.1, -2.1), 0.62)
	_spawn_catenary_cable(Vector3(140.5, 5.1, -2.1), Vector3(150.5, 5.1, -2.1), 0.62)

	_spawn_vending_machine(Vector3(127.6, 0.0, -2.22), Color("#4ecdc4"))
	_spawn_burning_drum(Vector3(130.6, 0.0, 1.85))
	_spawn_steam_vent(Vector3(135.0, 0.10, -2.45))
	_spawn_steam_vent(Vector3(146.5, 0.10, -2.45))

	# MASSIVE CLOSED SECTOR GATE / METRO STATION FACADE (X = 154 .. 162, NO empty void!)
	_create_visual_box("MetroBulkheadTowerL", Vector3(4.5, 11.0, 8.0), Vector3(156.5, 5.5, -0.2), PixelArtFactory.get_concrete_material())
	_create_visual_box("MetroShutterDoor", Vector3(1.2, 5.4, 5.6), Vector3(154.4, 2.7, -0.2), PixelArtFactory.get_shutter_material())
	_create_visual_box("MetroGateLintel", Vector3(2.2, 1.4, 7.2), Vector3(154.6, 6.1, -0.2), PixelArtFactory.get_metal_material())
	_create_visual_box("MetroFacadeBack", Vector3(8.0, 12.0, 1.6), Vector3(158.0, 6.0, -3.1), PixelArtFactory.get_brick_material())

	var gate_glow_mat := _make_emissive_mat(Color("#4ecdc4"), Color("#4ecdc4"), 1.6)
	_create_visual_box("MetroHeaderStrip", Vector3(0.35, 0.28, 4.8), Vector3(153.8, 5.95, -0.2), gate_glow_mat)
	var gate_red_mat := _make_emissive_mat(Color("#ff3b4e"), Color("#ff3b4e"), 1.5)
	_create_visual_box("MetroLockBar", Vector3(0.30, 0.20, 4.4), Vector3(153.7, 2.95, -0.2), gate_red_mat)
	_spawn_pack_sprite("MetroStationHotel", "ENVIRONMENT/props/hotel-sign.png", Vector3(153.6, 7.0, -0.6), 0.042, false)

	var plaza_spot := SpotLight3D.new()
	plaza_spot.light_color = Color("#88d4ff")
	plaza_spot.light_energy = 4.6
	plaza_spot.light_volumetric_fog_energy = 1.1
	plaza_spot.spot_range = 16.0
	plaza_spot.spot_angle = 48.0
	plaza_spot.position = Vector3(152.5, 6.8, 0.0)
	plaza_spot.rotation_degrees = Vector3(-65.0, 90.0, 0.0)
	_world_root.add_child(plaza_spot)

	# District Boss + Support Drone + Boss Plaza Metro Terminal
	_spawn_boss(Vector3(141.5, 0.0, -0.2))
	_spawn_drone(Vector3(145.5, 2.55, -0.25))
	_spawn_metro_terminal("plaza", Vector3(149.8, 0.0, -1.35))


func _spawn_bounty_wave() -> void:
	# Replayable bounty wave across Cargo Yard & Boss Plaza
	var wave_num := GameState.bounty_wave_count
	for pos_x in [107.0, 116.5, 134.5, 144.0]:
		_spawn_enforcer(Vector3(pos_x, 0.0, -0.3))
	for d_x in [111.5, 139.0, 146.5]:
		_spawn_drone(Vector3(d_x, 2.55, -0.3))
	if GameState.boss_defeated:
		var bounty_boss := _spawn_boss(Vector3(141.5, 0.0, -0.2))
		bounty_boss.boss_title = "BOUNTY WARDEN MK.%d" % (wave_num + 1)
	GameState.push_notification("BOUNTY WAVE #%d DEPLOYED IN CARGO YARD & BOSS PLAZA!" % wave_num)


func _build_parallax_megacity() -> void:
	# Layer 1 (Z = -34): Starry dusk/sunset horizon backdrop across full city (-58 .. +190)
	var sky_tex := PixelArtFactory.load_warped_texture("demo/assets/environment/bg-1.png")
	if sky_tex != null:
		var px := 0.115
		var step_x := float(sky_tex.get_width()) * px - 0.1
		var count := int(ceil((SKY_SPAN_MAX - SKY_SPAN_MIN) / step_x)) + 2
		for i in range(count):
			var sp := _make_skyline_sprite(
				"SkyHorizon_%d" % i,
				sky_tex,
				Vector3(SKY_SPAN_MIN + float(i) * step_x, 9.2, -34.0),
				px,
				Color(0.55, 0.62, 0.78, 1.0),
				false
			)
			_backdrop_root.add_child(sp)

	# Layer 2 (Z = -22): Mid skyline towers across full city
	var back_tex := PixelArtFactory.load_street_texture("layers/back-buildings.png")
	if back_tex != null:
		var px_b := 0.092
		var step_b := float(back_tex.get_width()) * px_b - 0.2
		var count_b := int(ceil((SKY_SPAN_MAX - SKY_SPAN_MIN) / step_b)) + 2
		for i in range(count_b):
			var sp := _make_skyline_sprite(
				"MidBackSky_%d" % i,
				back_tex,
				Vector3(SKY_SPAN_MIN + float(i) * step_b, 7.0, -22.0),
				px_b,
				Color(0.68, 0.68, 0.84, 1.0),
				true
			)
			_backdrop_root.add_child(sp)

	# Layer 3 (Z = -12): Detailed near megacity towers across full city
	var near_tex := PixelArtFactory.load_warped_texture("ENVIRONMENT/background/near-buildings-bg.png")
	if near_tex != null:
		var px_n := 0.070
		var step_n := float(near_tex.get_width()) * px_n + 1.4
		var count_n := int(ceil((SKY_SPAN_MAX - SKY_SPAN_MIN) / step_n)) + 2
		for i in range(count_n):
			var sp := _make_skyline_sprite(
				"NearSky_%d" % i,
				near_tex,
				Vector3(SKY_SPAN_MIN + float(i) * step_n, 5.4, -12.0),
				px_n,
				Color(0.76, 0.82, 0.94, 1.0),
				true
			)
			_backdrop_root.add_child(sp)

	# Animated Warped City flying hover-vehicles + distant glowing amber/red/cyan hover-traffic trails (Z = -18..-36)
	var vehicle_paths := [
		"SPRITES/vehicles/v-red.png",
		"SPRITES/vehicles/v-police.png",
		"SPRITES/vehicles/v-yellow.png",
		"SPRITES/vehicles/v-truck.png"
	]
	for i in range(14):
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
		vsp.flip_h = dir > 0.0
		vsp.modulate = Color(0.80, 0.86, 0.96, 1.0)
		vsp.position = Vector3(
			SKY_SPAN_MIN + float(i) * 18.0,
			8.0 + float((i * 3) % 7) * 0.95,
			-16.0 - float((i * 2) % 5) * 2.4
		)
		_backdrop_root.add_child(vsp)
		_hover_traffic.append({"node": vsp, "speed": dir * (3.8 + float(i % 4) * 1.3)})

	var trail_colors := [Color("#ffb057"), Color("#ff3b4e"), Color("#4ecdc4")]
	for t in range(20):
		var dir_t := 1.0 if (t % 2 == 0) else -1.0
		var t_col: Color = trail_colors[t % trail_colors.size()]
		var t_mat := _make_emissive_mat(t_col, t_col, 1.8)
		var trail := _create_visual_box(
			"HoverLightTrail_%d" % t,
			Vector3(0.95 + float(t % 3) * 0.45, 0.09, 0.09),
			Vector3(SKY_SPAN_MIN + float(t) * 12.5, 6.8 + float((t * 5) % 8) * 1.05, -18.5 - float((t * 3) % 6) * 2.9),
			t_mat,
			_backdrop_root
		)
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hover_traffic.append({"node": trail, "speed": dir_t * (5.2 + float(t % 5) * 1.4)})


func _build_foreground_curb_silhouettes() -> void:
	var mat_fg := StandardMaterial3D.new()
	mat_fg.albedo_color = Color("#080c12")
	mat_fg.roughness = 0.88

	for cx in range(-26, 152, 8):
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


func _spawn_market_stall(stall_name: String, pos: Vector3, awning_col: Color, trim_col: Color, has_counter: bool = true) -> void:
	var root := Node3D.new()
	root.name = stall_name
	root.position = pos
	_world_root.add_child(root)

	var awning_mat := StandardMaterial3D.new()
	awning_mat.albedo_color = awning_col.darkened(0.45)
	awning_mat.roughness = 0.65
	if has_counter:
		_create_visual_box("StallCounter", Vector3(4.2, 0.95, 0.85), Vector3(0.0, 0.48, 0.0), PixelArtFactory.get_crate_material(), root)
	_create_visual_box("StallPostL", Vector3(0.14, 2.6, 0.14), Vector3(-2.0, 1.3, 0.20), PixelArtFactory.get_metal_material(), root)
	_create_visual_box("StallPostR", Vector3(0.14, 2.6, 0.14), Vector3(2.0, 1.3, 0.20), PixelArtFactory.get_metal_material(), root)
	var roof := _create_visual_box("StallAwning", Vector3(4.5, 0.16, 1.05), Vector3(0.0, 2.65, 0.15), awning_mat, root)
	roof.rotation_degrees.x = 12.0

	var strip_mat := _make_emissive_mat(trim_col, trim_col, 1.35)
	_create_visual_box("StallNeonTrim", Vector3(4.2, 0.08, 0.08), Vector3(0.0, 2.54, 0.68), strip_mat, root)

	var light := OmniLight3D.new()
	light.light_color = trim_col.lerp(Color.WHITE, 0.35)
	light.light_energy = 1.25
	light.omni_range = 5.2
	light.light_volumetric_fog_energy = 0.0
	light.position = Vector3(0.0, 2.15, 0.75)
	root.add_child(light)


func _spawn_vending_machine(pos: Vector3, glow_col: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	_world_root.add_child(root)
	_create_visual_box("VendBody", Vector3(0.92, 1.92, 0.56), Vector3(0.0, 0.96, 0.0), PixelArtFactory.get_metal_material(), root)
	var screen_mat := _make_emissive_mat(glow_col, glow_col, 1.3)
	_create_visual_box("VendDisplay", Vector3(0.62, 0.92, 0.04), Vector3(-0.06, 1.22, 0.29), screen_mat, root)
	var vlight := OmniLight3D.new()
	vlight.light_color = glow_col
	vlight.light_energy = 0.95
	vlight.omni_range = 3.6
	vlight.light_volumetric_fog_energy = 0.0
	vlight.position = Vector3(0.0, 1.2, 0.7)
	root.add_child(vlight)


func _spawn_street_bench(pos: Vector3) -> void:
	var bench := Node3D.new()
	bench.position = pos
	_world_root.add_child(bench)
	_create_visual_box("BenchSeat", Vector3(1.55, 0.08, 0.44), Vector3(0.0, 0.42, 0.0), PixelArtFactory.get_crate_material(), bench)
	_create_visual_box("BenchBack", Vector3(1.55, 0.38, 0.07), Vector3(0.0, 0.68, -0.18), PixelArtFactory.get_crate_material(), bench)
	_create_visual_box("BenchLegL", Vector3(0.10, 0.42, 0.40), Vector3(-0.62, 0.21, 0.0), PixelArtFactory.get_metal_material(), bench)
	_create_visual_box("BenchLegR", Vector3(0.10, 0.42, 0.40), Vector3(0.62, 0.21, 0.0), PixelArtFactory.get_metal_material(), bench)


func _spawn_trash_clutter(pos: Vector3) -> void:
	var bag_mat := StandardMaterial3D.new()
	bag_mat.albedo_color = Color("#151a22")
	bag_mat.roughness = 0.48
	_create_visual_box("TrashBagA", Vector3(0.42, 0.34, 0.36), pos + Vector3(-0.18, 0.17, 0.0), bag_mat)
	_create_visual_box("TrashBagB", Vector3(0.32, 0.26, 0.30), pos + Vector3(0.20, 0.13, 0.08), bag_mat)


func _spawn_shipping_container(pos: Vector3, tint: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.68
	mat.metallic = 0.35
	var rib_mat := StandardMaterial3D.new()
	rib_mat.albedo_color = tint.darkened(0.25)
	rib_mat.roughness = 0.72
	rib_mat.metallic = 0.38
	_create_visual_box("ShippingContainer", Vector3(5.8, 2.35, 1.45), pos + Vector3(0.0, 1.175, 0.0), mat)
	for rx in [-2.2, -1.1, 0.0, 1.1, 2.2]:
		_create_visual_box("ContainerRib", Vector3(0.12, 2.15, 1.50), pos + Vector3(rx, 1.175, 0.0), rib_mat)


func _spawn_prop(kind: InteractableProp.PropKind, pos: Vector3, opts: Dictionary = {}) -> InteractableProp:
	var prop := InteractableProp.new()
	_props_root.add_child(prop)
	prop.setup_prop(kind, pos, opts)
	return prop


func _spawn_metro_terminal(station_id: String, pos: Vector3) -> void:
	var term := _spawn_prop(InteractableProp.PropKind.METRO_TERMINAL, pos, {"station_id": station_id})
	term.name = "MetroTerminal_" + station_id
	term.metro_requested.connect(func(sid: String) -> void: metro_requested.emit(sid))


func _spawn_npc(id_str: String, p_name: String, role: String, pos: Vector3, opts: Dictionary = {}) -> NPCContact:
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


func _spawn_enforcer(pos: Vector3) -> EnemyEnforcer:
	var safe_pos := _sanitize_enemy_spawn_pos(pos)
	var enf := ENEMY_ENFORCER_SCRIPT.new()
	enf.position = safe_pos
	_entities_root.add_child(enf)
	return enf


func _spawn_boss(pos: Vector3) -> EnemyBoss:
	var safe_pos := _sanitize_enemy_spawn_pos(pos)
	var boss := ENEMY_BOSS_SCRIPT.new()
	boss.name = "SectorWardenBoss"
	boss.position = safe_pos
	_entities_root.add_child(boss)
	return boss


func _spawn_drone(pos: Vector3) -> EnemyDrone:
	var safe_pos := _sanitize_enemy_spawn_pos(pos)
	var drone := ENEMY_DRONE_SCRIPT.new()
	drone.position = safe_pos
	_entities_root.add_child(drone)
	return drone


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
		return
	_rooftop_mara_node = _spawn_npc("mara", "Dr. Mara", "Rooftop Ripperdoc", world_pos, {"flip_h": false})


func _spawn_industrial_streetlamp(base_pos: Vector3, light_col: Color) -> void:
	var root_lamp := Node3D.new()
	root_lamp.position = base_pos
	_world_root.add_child(root_lamp)

	var lamp_model := PixelArtFactory.load_model_instance("streetlamp_double")
	if lamp_model != null:
		lamp_model.name = "StreetlampDoubleGLB"
		root_lamp.add_child(lamp_model)

	var heads: Array[float] = [-1.06, 1.06]
	for idx in range(heads.size()):
		var hx: float = heads[idx]
		var spot := SpotLight3D.new()
		spot.light_color = light_col
		spot.light_energy = 7.4
		spot.light_volumetric_fog_energy = 1.6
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
	fl.light_energy = 2.1
	fl.light_volumetric_fog_energy = 1.5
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
	sp_mesh.material = _make_emissive_mat(Color("#ffbe5e"), Color("#ff7a2f"), 1.8)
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
