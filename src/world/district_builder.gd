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
var _underpass_traffic: Array[Dictionary] = []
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
	_underpass_traffic.clear()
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

	for car_item in _underpass_traffic:
		var cnode := car_item["node"] as Node3D
		if not is_instance_valid(cnode):
			continue
		var cspd: float = float(car_item["speed"])
		var loop_min: float = float(car_item["loop_min"])
		var loop_max: float = float(car_item["loop_max"])
		var vis_min: float = float(car_item["vis_min"])
		var vis_max: float = float(car_item["vis_max"])
		cnode.position.x += cspd * delta
		if cspd > 0.0 and cnode.position.x > loop_max:
			cnode.position.x = loop_min
		elif cspd < 0.0 and cnode.position.x < loop_min:
			cnode.position.x = loop_max
		cnode.visible = (cnode.position.x >= vis_min and cnode.position.x <= vis_max)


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

	# Front wet asphalt lane split cleanly around the X=44.5..51.5 Sunken Underpass Bridge
	_create_solid_block("StreetAsphaltFrontW", Vector3(77.5, 1.0, 3.85), Vector3(5.75, -0.5, 1.675), PixelArtFactory.get_asphalt_material())
	_create_solid_block("StreetAsphaltFrontE", Vector3(111.5, 1.0, 3.85), Vector3(107.25, -0.5, 1.675), PixelArtFactory.get_asphalt_material())

	# Back wet asphalt lane leaves clean shaft openings at X=22, 68, 112 and bridge chasm X=44.5..51.5
	var back_spans := [
		[-33.0, 20.8],
		[23.2, 44.5],
		[51.5, 66.8],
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

	# Back concrete sidewalk ledge behind playable bounds (Z < -2.10) + front curb split at bridge
	for idx in range(2):
		var sx0 := -33.0 if idx == 0 else 51.5
		var sx1 := 44.5 if idx == 0 else 163.0
		var sw := sx1 - sx0
		var scx := (sx0 + sx1) * 0.5
		_create_visual_box("BackSidewalk_%d" % idx, Vector3(sw, 0.12, 1.1), Vector3(scx, 0.06, -2.65), PixelArtFactory.get_concrete_material())
		_create_visual_box("FrontCurb_%d" % idx, Vector3(sw, 0.08, 0.45), Vector3(scx, 0.04, 3.35), PixelArtFactory.get_concrete_material())

	# Playable grated steel overpass bridge (X=44.5..51.5) spanning sunken lower road (Y=-4, Z=-4..-14)
	_spawn_underpass_bridge_and_sunken_road()


func _build_district_1_rooftop() -> void:
	# Main Blender truss deck placed at X=+3.0 -> covers X = -18.0 .. +3.0, stairs +3.0 .. +7.8
	var deck_col_body := StaticBody3D.new()
	deck_col_body.name = "RooftopDeckCol"
	deck_col_body.collision_layer = 1
	deck_col_body.collision_mask = 0
	deck_col_body.position = Vector3(-12.5, 3.76, -0.4)
	_world_root.add_child(deck_col_body)
	_add_collider_box(deck_col_body, Vector3(31.2, 0.48, 3.4), Vector3.ZERO)

	# Western annex extension (-28.0 .. -18.0) matching Blender deck elevation, trusses & thick rusted pipes
	_create_visual_box("RoofWestDeckPlate", Vector3(10.0, 0.26, 3.4), Vector3(-23.0, 3.87, -0.4), PixelArtFactory.get_deck_grating_material())
	_create_visual_box("RoofWestGirder", Vector3(10.0, 0.36, 0.24), Vector3(-23.0, 3.72, 1.22), PixelArtFactory.get_metal_material())
	_create_visual_box("RoofWestBackGirder", Vector3(10.0, 0.36, 0.24), Vector3(-23.0, 3.72, -2.02), PixelArtFactory.get_metal_material())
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
	_create_cylinder("RoofWestPipeU", 0.17, 10.2, Vector3(-23.0, 2.95, -1.35), Vector3(0.0, 0.0, 90.0), rust_pipe_mat)
	_create_cylinder("RoofWestPipeL", 0.22, 10.2, Vector3(-23.0, 1.65, -1.50), Vector3(0.0, 0.0, 90.0), PixelArtFactory.get_metal_material())
	for cx_p in [-26.0, -21.5]:
		_create_cylinder("RoofWestClampU_%d" % int(cx_p), 0.21, 0.14, Vector3(cx_p, 2.95, -1.35), Vector3(0.0, 0.0, 90.0), PixelArtFactory.get_crate_material())
		_create_cylinder("RoofWestClampL_%d" % int(cx_p), 0.26, 0.14, Vector3(cx_p, 1.65, -1.50), Vector3(0.0, 0.0, 90.0), PixelArtFactory.get_crate_material())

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

	# Ground-level support alley below rooftop broken by recessed under-deck alley passage (-16..-10)
	_create_visual_box("UnderRoofBackWallW", Vector3(12.0, 3.7, 1.2), Vector3(-22.0, 1.85, -3.15), PixelArtFactory.get_brick_material())
	_create_visual_box("UnderRoofBackWallE", Vector3(12.0, 3.7, 1.2), Vector3(-4.0, 1.85, -3.15), PixelArtFactory.get_concrete_material())
	_spawn_receding_alley_gap("UnderRoofAlleyGap", -16.0, -10.0, -2.45, -17.0, false)
	_spawn_cyber_car(Vector3(-19.5, 0.10, -2.65), Color("#1b222e"))
	_spawn_burning_drum(Vector3(-5.5, 0.0, -1.95))

	# Half-Open Industrial Rooftop Shelter Booth (-26.6 .. -12.6), Satellite Dish, Desk & Crates
	_spawn_rooftop_shelter_booth()
	_spawn_rooftop_monitor_desk(Vector3(-22.9, 4.0, -1.56))
	_spawn_pack_sprite("RoofUtilityAC1", "ENVIRONMENT/props/control-box-3.png", Vector3(-17.4, 4.54, -1.55), 0.036, true)
	_spawn_pack_sprite("RoofUtilityAC2", "ENVIRONMENT/props/control-box-1.png", Vector3(-5.6, 4.54, -1.55), 0.036, true)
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

	# Warm draped string lights under shelter eaves (Z=+0.45) & eastward along back rail (Z=-1.55)
	_spawn_catenary_cable(Vector3(-26.4, 6.80, 0.44), Vector3(-12.7, 6.80, 0.44), 0.24)
	_spawn_catenary_cable(Vector3(-12.7, 6.45, -1.55), Vector3(2.2, 6.45, -1.55), 0.36)
	var bulb_positions := [
		Vector3(-25.2, 6.66, 0.44),
		Vector3(-21.8, 6.57, 0.44),
		Vector3(-18.4, 6.56, 0.44),
		Vector3(-14.6, 6.65, 0.44),
		Vector3(-9.5, 6.18, -1.55),
		Vector3(-4.2, 6.10, -1.55),
		Vector3(0.6, 6.24, -1.55),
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
	# Bay A: Fixer Kael Shopfront (X = 9.5..17.9)
	_create_visual_box("ShopBayA_Wall", Vector3(8.4, 6.6, 1.4), Vector3(13.7, 3.3, -3.15), PixelArtFactory.get_brick_material())
	_create_visual_box("ShopBayA_RoofCap", Vector3(8.7, 0.34, 1.7), Vector3(13.7, 6.75, -3.10), PixelArtFactory.get_concrete_material())
	_spawn_tileset_panel("ShopBayA_DoorPanel", Rect2i(224, 176, 48, 64), Vector3(11.8, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("ShopBayA_WindowPanel", Rect2i(48, 16, 48, 64), Vector3(14.8, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("ShopBayA_Vent", Rect2i(176, 144, 32, 32), Vector3(10.2, 2.35, -2.42), 0.036)
	# Sloped storefront awning tucked cleanly under balcony (Y=2.45 < Y=3.68 balcony)
	var fixer_awning := _create_visual_box("FixerAwning", Vector3(5.6, 0.14, 0.96), Vector3(13.3, 2.48, -2.02), PixelArtFactory.get_corrugated_material())
	fixer_awning.rotation_degrees.x = 12.0
	_spawn_weathered_sign("Sign_Sector04", "SECTOR 04", Vector3(13.4, 5.35, -2.38), Vector2(2.4, 0.65), Color("#ffaa4c"), Color("#0c151f"))
	_spawn_pack_sprite("ShopOpenSign", "ENVIRONMENT/props/banner-open.png", Vector3(16.2, 2.05, -2.26), 0.028, false)

	_spawn_vending_machine(Vector3(10.5, 0.0, -2.22), Color("#308f8a"))
	_spawn_street_bench(Vector3(15.2, 0.0, -2.15))
	_spawn_trash_clutter(Vector3(16.8, 0.0, -2.15))

	# Mid-Height Shop Balcony (Y = +3.8) anchored into ShopBayA + Grounded Fire Escape Tower (X = +17.5)
	_create_solid_block("KaelShopBalcony", Vector3(6.2, 0.24, 2.0), Vector3(13.7, 3.68, -0.95), PixelArtFactory.get_deck_grating_material())
	_spawn_catwalk_columns("KaelBalc", [10.8, 13.8, 16.7], 0.0, 3.68, -1.85, -2.45)
	_spawn_chain_link_fence(Vector3(13.7, 3.80, -1.92), 6.0, 0.92)
	var balc_light := OmniLight3D.new()
	balc_light.light_color = Color("#ffaa4c")
	balc_light.light_energy = 0.95
	balc_light.omni_range = 4.6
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

	# True 3D Chain-Link Fence Alley Gap 1 (X = 17.9..25.0, receding to Z = -20) + Alley Sewer Hatch (X = +22.0)
	_spawn_receding_alley_gap("AlleyGap1", 17.9, 25.0, -2.30, -20.0, true)
	_spawn_ladder(22.0, UNDERGROUND_Y, 0.0, -0.95, {
		"style": Ladder3D.LadderStyle.SEWER_HATCH,
		"title": "SEWER HATCH",
		"is_shaft": true,
		"pass_through_body": _shaft_hatch_bodies.get(22, null)
	})

	# Bay B: Warehouse & Grounded Balcony Bay (X = 25.0..35.5)
	_create_visual_box("BayB_Wall", Vector3(10.5, 6.2, 1.4), Vector3(30.25, 3.1, -3.15), PixelArtFactory.get_concrete_material())
	_create_visual_box("BayB_RoofCap", Vector3(10.8, 0.34, 1.7), Vector3(30.25, 6.35, -3.10), PixelArtFactory.get_metal_material())
	_spawn_tileset_panel("BayB_ShutterPanel", Rect2i(224, 96, 48, 64), Vector3(26.8, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("BayB_PipePanel", Rect2i(160, 96, 48, 32), Vector3(30.4, 2.10, -2.42), 0.040)
	_spawn_pack_sprite("BayB_ControlBox", "ENVIRONMENT/props/control-box-3.png", Vector3(31.2, 0.65, -2.24), 0.038, true)

	# True 3D Chain-Link Fence Alley Gap 2 (X = 35.5..44.5, receding to Z = -20) + Quarantine Zone Checkpoint
	_spawn_receding_alley_gap("AlleyGap2", 35.5, 44.5, -2.30, -20.0, false)
	_create_visual_box("QuarantineSignPostL", Vector3(0.14, 4.8, 0.14), Vector3(35.55, 2.4, -2.32), PixelArtFactory.get_metal_material())
	_create_visual_box("QuarantineSignPostR", Vector3(0.14, 4.8, 0.14), Vector3(38.05, 2.4, -2.32), PixelArtFactory.get_metal_material())
	_spawn_weathered_sign("Sign_Quarantine", "QUARANTINE ZONE", Vector3(36.8, 4.45, -2.22), Vector2(3.1, 0.68), Color("#e65058"), Color("#160e12"))

	# Streetlamps + Hanging Catenary Cables + Drums + Steam Vents (Unified Noir Amber & Slate-Teal)
	_spawn_industrial_streetlamp(Vector3(10.2, 0.08, -2.28), Color("#ffaa4c"))
	_spawn_industrial_streetlamp(Vector3(23.5, 0.08, -2.28), Color("#ffaa4c"))
	_spawn_industrial_streetlamp(Vector3(35.8, 0.08, -2.28), Color("#6fa8c9"))
	_spawn_industrial_streetlamp(Vector3(44.2, 0.08, -2.28), Color("#ffaa4c"))
	_spawn_catenary_cable(Vector3(10.2, 5.1, -2.1), Vector3(23.5, 5.1, -2.1), 0.65)
	_spawn_catenary_cable(Vector3(23.5, 5.1, -2.1), Vector3(35.8, 5.1, -2.1), 0.72)
	_spawn_catenary_cable(Vector3(35.8, 5.1, -2.1), Vector3(44.2, 5.1, -2.1), 0.58)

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

	_spawn_enforcer(Vector3(43.2, 0.0, -0.3))
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(46.0, 0.0, -0.65), {
		"title": "Mk.IV Power Cell Vault", "scrap": 16, "chips": 1, "cells": 1
	})


func _build_district_3_night_market() -> void:
	# Night Market Strip (X: 51.5..88): Clinic Wall (51.5..62.5), Recessed Noodle Alley (62.5..70.5), Market Wall E (70.5..83.0)
	_create_visual_box("MarketWallW", Vector3(11.0, 6.6, 1.4), Vector3(57.0, 3.3, -3.15), PixelArtFactory.get_brick_material())
	_create_visual_box("MarketRoofCapW", Vector3(11.3, 0.34, 1.7), Vector3(57.0, 6.75, -3.10), PixelArtFactory.get_concrete_material())
	_spawn_tileset_panel("MarketShutterW", Rect2i(224, 16, 48, 64), Vector3(53.4, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("MarketClinicDoorPanel", Rect2i(224, 176, 48, 64), Vector3(CLINIC_STREET_X, 1.44, -2.42), 0.045)

	# Dr. Mara's Enterable Clinic Entrance (X = +60.0) with restrained Clinic Awning & Unique CLINIC Sign
	_spawn_market_stall("ClinicEntranceStall", Vector3(CLINIC_STREET_X, 0.0, -2.20), Color("#2c8070"), Color("#43f0b8"), false, 2.30)
	_spawn_weathered_sign("Sign_Clinic", "CLINIC", Vector3(CLINIC_STREET_X, 5.35, -2.38), Vector2(1.9, 0.56), Color("#43f0b8"), Color("#0a1816"))
	var clinic_portal := _spawn_prop(InteractableProp.PropKind.DOOR_PORTAL, Vector3(CLINIC_STREET_X, 0.0, -1.72), {
		"title": "ENTER CLINIC",
		"target_pos": Vector3(56.5, CLINIC_INTERIOR_Y, -0.45),
		"enter_interior": true,
		"accent_color": Color("#43f0b8")
	})
	clinic_portal.name = "ClinicEntrancePortal"
	clinic_portal.portal_requested.connect(func(tp: Vector3, enter_int: bool) -> void: portal_requested.emit(tp, enter_int))

	# Recessed Night Market Alley (X = 62.5..70.5, open to Z = -20) + Warm Sheltered Street Cafe / Tech Noodle Awning
	_spawn_receding_alley_gap("MarketNoodleAlley", 62.5, 70.5, -4.80, -20.0, false)
	_spawn_noodle_cafe_awning(65.5, -2.10)

	_create_visual_box("MarketWallE", Vector3(12.5, 6.6, 1.4), Vector3(76.75, 3.3, -3.15), PixelArtFactory.get_concrete_material())
	_create_visual_box("MarketRoofCapE", Vector3(12.8, 0.34, 1.7), Vector3(76.75, 6.75, -3.10), PixelArtFactory.get_metal_material())
	_spawn_tileset_panel("MarketDoorE", Rect2i(224, 176, 48, 64), Vector3(74.2, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("MarketWindowE", Rect2i(48, 16, 48, 64), Vector3(78.2, 1.44, -2.42), 0.045)

	# East Market Chain-Link Alley Gap (X = 83.0..88.8, open to Z = -20)
	_spawn_receding_alley_gap("MarketGapE", 83.0, 88.8, -2.30, -20.0, false)

	# Vending Machines, Benches, Trash, Steam Vents, Streetlamps & Overhead Cables (Warm Noir Amber + Restrained Teal)
	_spawn_vending_machine(Vector3(51.8, 0.0, -2.22), Color("#b57636"))
	_spawn_vending_machine(Vector3(71.6, 0.0, -2.22), Color("#308f8a"))
	_spawn_street_bench(Vector3(55.2, 0.0, -2.15))
	_spawn_street_bench(Vector3(75.4, 0.0, -2.15))
	_spawn_trash_clutter(Vector3(53.8, 0.0, -2.18))
	_spawn_trash_clutter(Vector3(68.2, 0.0, 1.75))
	_spawn_steam_vent(Vector3(58.0, 0.10, -2.45))
	_spawn_steam_vent(Vector3(72.0, 0.10, -2.45))

	_spawn_industrial_streetlamp(Vector3(55.5, 0.08, -2.28), Color("#ffaa4c"))
	_spawn_industrial_streetlamp(Vector3(67.5, 0.08, -2.28), Color("#4ecdc4"))
	_spawn_industrial_streetlamp(Vector3(80.5, 0.08, -2.28), Color("#ffaa4c"))
	_spawn_catenary_cable(Vector3(44.2, 5.1, -2.1), Vector3(55.5, 5.1, -2.1), 0.62)
	_spawn_catenary_cable(Vector3(55.5, 5.1, -2.1), Vector3(67.5, 5.1, -2.1), 0.65)
	_spawn_catenary_cable(Vector3(67.5, 5.1, -2.1), Vector3(80.5, 5.1, -2.1), 0.68)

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

	# Warm tungsten string lights over the Market Y=+4.0 Roof Awning Catwalk (no neon pink!)
	_spawn_catenary_cable(Vector3(52.0, 6.25, -1.35), Vector3(65.0, 6.25, -1.35), 0.34)
	_spawn_catenary_cable(Vector3(65.0, 6.25, -1.35), Vector3(78.5, 6.25, -1.35), 0.34)
	for lx in [54.5, 59.0, 63.5, 68.0, 72.5, 76.5]:
		var m_col := Color("#ffaa4c") if int(lx) % 2 == 0 else Color("#4ecdc4")
		var bmat := _make_emissive_mat(m_col.lightened(0.20), m_col, 0.90)
		_create_visual_box("MarketStringBulb_%d" % int(lx), Vector3(0.11, 0.11, 0.11), Vector3(lx, 5.96, -1.35), bmat)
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

	# Industrial back walls & open receding yard bays (X: 89..98, 110..125)
	_create_visual_box("CargoBackBay", Vector3(12.0, 5.6, 1.4), Vector3(104.0, 2.8, -3.15), PixelArtFactory.get_concrete_material())
	_create_visual_box("CargoBackCap", Vector3(12.4, 0.32, 1.7), Vector3(104.0, 5.72, -3.10), PixelArtFactory.get_metal_material())
	_spawn_tileset_panel("CargoShutter", Rect2i(224, 96, 48, 64), Vector3(103.5, 1.44, -2.42), 0.045)
	_spawn_weathered_sign("Sign_CargoBay", "CARGO BAY", Vector3(100.2, 4.55, -2.38), Vector2(2.6, 0.68), Color("#ffaa4c"), Color("#121820"))
	_spawn_receding_alley_gap("CargoYardGapW", 89.0, 98.0, -2.35, -20.0, false)
	_spawn_receding_alley_gap("CargoYardGapE", 110.0, 125.0, -2.35, -20.0, true)
	_spawn_cyber_car(Vector3(121.0, 0.10, -2.65), Color("#202830"))
	_spawn_pack_sprite("CargoArrow", "ENVIRONMENT/props/banner-arrow.png", Vector3(120.5, 3.6, -2.25), 0.036, false)

	# Lamps, Emergency Strobes, Oil Drums, Steam Vents (Unified Noir Amber & Restrained Teal)
	_spawn_industrial_streetlamp(Vector3(92.5, 0.08, -2.28), Color("#ffaa4c"))
	_spawn_industrial_streetlamp(Vector3(105.5, 0.08, -2.28), Color("#ffaa4c"))
	_spawn_industrial_streetlamp(Vector3(119.5, 0.08, -2.28), Color("#6fa8c9"))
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
		em.light_energy = 1.20
		em.light_volumetric_fog_energy = 0.65
		em.omni_range = 8.5
		_world_root.add_child(em)
		_emergency_lights.append(em)

	# Old Vance + Cargo Yard Metro Terminal
	_spawn_npc("vance", "Old Vance", "Underpass Scavenger", Vector3(91.5, 0.0, -1.05), {"flip_h": false})
	_spawn_metro_terminal("cargo", Vector3(93.8, 0.0, -1.35))

	# Climbable Stacked Shipping Containers (Y = +3.2 & Y = +5.8) with grounded steel ladder stanchions
	# West Container (X = 96.4 .. 101.6, top Y = 3.2)
	_spawn_playable_container("CargoContainerWest", 99.0, 5.2, 0.0, 3.2, Color("#254a4f"))
	var c_west_landing := _create_pass_through_slab("CargoWestLanding", Vector3(1.4, 0.20, 1.9), Vector3(95.7, 3.10, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder_backing_frame("CargoWestLadderFrame", 95.7, 0.0, 3.20, -1.65, -1.65)
	_create_visual_box("CargoWestTie", Vector3(0.85, 0.16, 0.24), Vector3(96.05, 2.2, -1.65), PixelArtFactory.get_metal_material())
	_spawn_ladder(95.7, 0.0, 3.20, -1.05, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "CARGO CONTAINER",
		"bracket_depth": 0.45,
		"pass_through_body": c_west_landing
	})

	# Overhead Catwalk Span flying above Laser Gantry (X = 101.6 .. 105.0, Y = 3.2), anchored at ends
	_create_solid_block("CargoGantryBridge", Vector3(3.4, 0.18, 1.9), Vector3(103.3, 3.11, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_catwalk_columns("CargoBridge", [101.6, 105.0], 0.0, 3.11, -1.85, -1.85)
	_spawn_chain_link_fence(Vector3(103.3, 3.20, -1.94), 3.3, 0.85)

	# Center Container (Y = 0..3.2) + Upper Stacked Container (Y = 3.2..5.8)
	_spawn_playable_container("CargoContainerMidLow", 107.7, 5.4, 0.0, 3.2, Color("#3f3328"))
	_spawn_playable_container("CargoContainerHigh", 107.45, 5.9, 3.2, 5.8, Color("#343e4f"))
	var c_high_w_landing := _create_pass_through_slab("CargoHighWestLanding", Vector3(1.4, 0.20, 1.9), Vector3(103.8, 5.70, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder_backing_frame("CargoHighWLadderFrame", 103.8, 3.20, 5.80, -1.65, -1.65)
	_create_visual_box("CargoHighWTie", Vector3(0.85, 0.16, 0.24), Vector3(104.15, 4.6, -1.65), PixelArtFactory.get_metal_material())
	_spawn_ladder(103.8, 3.20, 5.80, -1.05, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "UPPER STACK",
		"bracket_depth": 0.45,
		"pass_through_body": c_high_w_landing
	})

	# High Steel Crane Catwalk (Y = 5.8, X = 110.4 .. 116.0) supported on East Container & steel stanchions
	_create_solid_block("CargoHighCraneWalk", Vector3(5.6, 0.20, 1.9), Vector3(113.2, 5.70, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_catwalk_columns("CargoHighWalk", [110.5, 114.0, 116.0], 3.20, 5.70, -1.85, -1.85)
	_spawn_chain_link_fence(Vector3(113.2, 5.80, -1.94), 5.5, 0.85)
	var c_high_e_landing := _create_pass_through_slab("CargoHighEastLanding", Vector3(1.4, 0.20, 1.9), Vector3(116.7, 5.70, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder_backing_frame("CargoHighELadderFrame", 116.7, 3.20, 5.80, -1.65, -1.65)
	_create_visual_box("CargoHighETie", Vector3(0.85, 0.16, 0.24), Vector3(116.25, 4.6, -1.65), PixelArtFactory.get_metal_material())
	_spawn_ladder(116.7, 3.20, 5.80, -1.05, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "UPPER STACK",
		"bracket_depth": 0.45,
		"pass_through_body": c_high_e_landing
	})

	# East Container (X = 113.8 .. 118.7, Y = 3.2) + Grounded Street Descent Ladder (X = 119.4)
	_spawn_playable_container("CargoContainerEast", 116.25, 4.9, 0.0, 3.2, Color("#4f3325"))
	var c_east_landing := _create_pass_through_slab("CargoEastLanding", Vector3(1.4, 0.20, 1.9), Vector3(119.4, 3.10, -1.05), PixelArtFactory.get_deck_grating_material())
	_spawn_ladder_backing_frame("CargoEastLadderFrame", 119.4, 0.0, 3.20, -1.65, -1.65)
	_create_visual_box("CargoEastTie", Vector3(0.85, 0.16, 0.24), Vector3(118.95, 2.2, -1.65), PixelArtFactory.get_metal_material())
	_spawn_ladder(119.4, 0.0, 3.20, -1.05, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "CARGO CONTAINER",
		"bracket_depth": 0.45,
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
	# Dramatic Open Plaza (X: 125..155) with recessed West Plaza Gap (125..131) + Sector Gate / Metro Station Facade
	_spawn_receding_alley_gap("PlazaGapW", 125.0, 131.0, -2.35, -20.0, false)
	_create_visual_box("PlazaBackWall", Vector3(23.0, 7.6, 1.4), Vector3(142.5, 3.8, -3.15), PixelArtFactory.get_concrete_material())
	_create_visual_box("PlazaBackCap", Vector3(23.4, 0.38, 1.7), Vector3(142.5, 7.75, -3.10), PixelArtFactory.get_metal_material())
	_spawn_tileset_panel("PlazaFacadePanelA", Rect2i(224, 96, 48, 64), Vector3(134.0, 1.44, -2.42), 0.045)
	_spawn_tileset_panel("PlazaFacadePanelB", Rect2i(224, 16, 48, 64), Vector3(144.5, 1.44, -2.42), 0.045)

	# Overpass steel arch beams framing the Boss Plaza
	for ox in [128.0, 138.0, 148.0]:
		_create_visual_box("PlazaArchCol_%d" % int(ox), Vector3(0.75, 8.2, 0.75), Vector3(ox, 4.1, -2.35), PixelArtFactory.get_metal_material())
		_create_visual_box("PlazaArchBeam_%d" % int(ox), Vector3(0.75, 0.65, 6.2), Vector3(ox, 8.1, 0.2), PixelArtFactory.get_metal_material())

	_spawn_industrial_streetlamp(Vector3(129.0, 0.08, -2.28), Color("#ff6870"))
	_spawn_industrial_streetlamp(Vector3(140.5, 0.08, -2.28), Color("#ffaa4c"))
	_spawn_industrial_streetlamp(Vector3(150.5, 0.08, -2.28), Color("#4ecdc4"))
	_spawn_catenary_cable(Vector3(129.0, 5.1, -2.1), Vector3(140.5, 5.1, -2.1), 0.62)
	_spawn_catenary_cable(Vector3(140.5, 5.1, -2.1), Vector3(150.5, 5.1, -2.1), 0.62)

	_spawn_vending_machine(Vector3(127.6, 0.0, -2.22), Color("#308f8a"))
	_spawn_burning_drum(Vector3(130.6, 0.0, 1.85))
	_spawn_steam_vent(Vector3(135.0, 0.10, -2.45))
	_spawn_steam_vent(Vector3(146.5, 0.10, -2.45))

	# MASSIVE CLOSED SECTOR GATE / METRO STATION FACADE (X = 154 .. 162, NO empty void!)
	_create_visual_box("MetroBulkheadTowerL", Vector3(4.5, 11.0, 8.0), Vector3(156.5, 5.5, -0.2), PixelArtFactory.get_concrete_material())
	_create_visual_box("MetroShutterDoor", Vector3(1.2, 5.4, 5.6), Vector3(154.4, 2.7, -0.2), PixelArtFactory.get_shutter_material())
	_create_visual_box("MetroGateLintel", Vector3(2.2, 1.4, 7.2), Vector3(154.6, 6.1, -0.2), PixelArtFactory.get_metal_material())
	_create_visual_box("MetroFacadeBack", Vector3(8.0, 12.0, 1.6), Vector3(158.0, 6.0, -3.1), PixelArtFactory.get_brick_material())

	var gate_glow_mat := _make_emissive_mat(Color("#4ecdc4"), Color("#4ecdc4"), 1.05)
	_create_visual_box("MetroHeaderStrip", Vector3(0.35, 0.24, 4.8), Vector3(153.8, 5.95, -0.2), gate_glow_mat)
	var gate_red_mat := _make_emissive_mat(Color("#e04553"), Color("#e04553"), 1.10)
	_create_visual_box("MetroLockBar", Vector3(0.30, 0.18, 4.4), Vector3(153.7, 2.95, -0.2), gate_red_mat)
	_spawn_weathered_sign("Sign_Metro", "METRO", Vector3(152.0, 3.85, -2.36), Vector2(2.3, 0.72), Color("#4ecdc4"), Color("#0a151c"), "Z")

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
	# Deep rainy noir teal-slate gradient horizon curtain (NO purple/magenta 2D wallpaper!)
	var grad_img := Image.create(2, 64, false, Image.FORMAT_RGBA8)
	var sky_top := Color("#070d16")
	var sky_mid := Color("#0d1c2b")
	var sky_low := Color("#162c3f")
	for gy in range(64):
		var t := float(gy) / 63.0
		var col := sky_top.lerp(sky_mid, smoothstep(0.0, 0.55, t)).lerp(sky_low, smoothstep(0.55, 1.0, t))
		grad_img.set_pixel(0, gy, col)
		grad_img.set_pixel(1, gy, col)
	var mist_mat := StandardMaterial3D.new()
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.albedo_texture = ImageTexture.create_from_image(grad_img)
	var sky_bg := _create_visual_box("NoirSkyHorizon", Vector3(260.0, 56.0, 0.5), Vector3(66.0, 20.0, -44.0), mist_mat, _backdrop_root)
	sky_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var near_mat := PixelArtFactory.get_skyline_tower_material(false)
	var far_mat := PixelArtFactory.get_skyline_tower_material(true)
	var dark_roof_mat := StandardMaterial3D.new()
	dark_roof_mat.albedo_color = Color("#09111a")
	dark_roof_mat.roughness = 0.85
	var beacon_mat := _make_emissive_mat(Color("#cf3a46"), Color("#cf3a46"), 1.10)
	_beacon_mats.append(beacon_mat)

	# Layer A (Z = -17..-22): Mid-distance true 3D noir skyscrapers receding behind gaps
	var x_cursor := SKY_SPAN_MIN
	var mid_idx := 0
	while x_cursor < SKY_SPAN_MAX:
		var w := 6.2 + float((mid_idx * 37) % 5) * 1.15
		var h := 11.5 + float((mid_idx * 53) % 7) * 1.85
		var d := 4.5 + float((mid_idx * 19) % 3) * 1.2
		var z_pos := -18.0 - float((mid_idx * 29) % 4) * 1.35
		var cx := x_cursor + w * 0.5
		var twr := _create_visual_box("MidTower3D_%d" % mid_idx, Vector3(w, h, d), Vector3(cx, h * 0.5 - 2.0, z_pos), near_mat, _backdrop_root)
		twr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Stepped penthouse crown + rooftop HVAC / water tower / antenna
		if mid_idx % 2 == 0:
			var crown_h := 2.4 + float(mid_idx % 3) * 0.9
			var crown := _create_visual_box("MidCrown_%d" % mid_idx, Vector3(w * 0.62, crown_h, d * 0.68), Vector3(cx, h - 2.0 + crown_h * 0.5, z_pos), near_mat, _backdrop_root)
			crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var top_y := h - 2.0 + crown_h
			if mid_idx % 4 == 0:
				var mast := _create_cylinder("MidMast_%d" % mid_idx, 0.06, 3.6, Vector3(cx, top_y + 1.8, z_pos), Vector3.ZERO, dark_roof_mat, _backdrop_root)
				mast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var bcn := _create_visual_box("MidBeacon_%d" % mid_idx, Vector3(0.18, 0.18, 0.18), Vector3(cx, top_y + 3.65, z_pos), beacon_mat, _backdrop_root)
				bcn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			var tank := _create_cylinder("MidWaterTank_%d" % mid_idx, 0.68, 1.35, Vector3(cx - w * 0.18, h - 1.3, z_pos), Vector3.ZERO, dark_roof_mat, _backdrop_root)
			tank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		x_cursor += w + 2.4 + float((mid_idx * 17) % 3) * 1.2
		mid_idx += 1

	# Layer B (Z = -27..-37): Deep background 3D megatower monoliths fading into teal mist
	var far_x := SKY_SPAN_MIN - 4.0
	var far_idx := 0
	while far_x < SKY_SPAN_MAX + 6.0:
		var fw := 8.5 + float((far_idx * 41) % 5) * 1.6
		var fh := 18.0 + float((far_idx * 61) % 7) * 2.6
		var fd := 6.5 + float((far_idx * 23) % 3) * 1.4
		var fz := -28.0 - float((far_idx * 31) % 4) * 2.2
		var fcx := far_x + fw * 0.5
		var ft := _create_visual_box("FarTower3D_%d" % far_idx, Vector3(fw, fh, fd), Vector3(fcx, fh * 0.5 - 3.0, fz), far_mat, _backdrop_root)
		ft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if far_idx % 3 == 0:
			var f_spire := _create_cylinder("FarSpire_%d" % far_idx, 0.08, 5.2, Vector3(fcx, fh - 3.0 + 2.6, fz), Vector3.ZERO, dark_roof_mat, _backdrop_root)
			f_spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var fb := _create_visual_box("FarBeacon_%d" % far_idx, Vector3(0.22, 0.22, 0.22), Vector3(fcx, fh - 3.0 + 5.25, fz), beacon_mat, _backdrop_root)
			fb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		far_x += fw + 1.8 + float((far_idx * 13) % 3) * 1.4
		far_idx += 1

	# Distant high-altitude hover-vehicles + restrained amber/teal/crimson light trails (Z = -22..-34)
	var vehicle_paths := [
		"SPRITES/vehicles/v-red.png",
		"SPRITES/vehicles/v-police.png",
		"SPRITES/vehicles/v-yellow.png",
		"SPRITES/vehicles/v-truck.png"
	]
	for i in range(10):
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
		vsp.modulate = Color(0.55, 0.68, 0.78, 1.0)
		vsp.position = Vector3(
			SKY_SPAN_MIN + float(i) * 24.0,
			10.5 + float((i * 3) % 6) * 1.05,
			-22.0 - float((i * 2) % 4) * 2.5
		)
		_backdrop_root.add_child(vsp)
		_hover_traffic.append({"node": vsp, "speed": dir * (3.6 + float(i % 4) * 1.2)})

	var trail_colors := [Color("#e09145"), Color("#4c9e9b"), Color("#b83b48")]
	for t in range(16):
		var dir_t := 1.0 if (t % 2 == 0) else -1.0
		var t_col: Color = trail_colors[t % trail_colors.size()]
		var t_mat := _make_emissive_mat(t_col, t_col, 1.0)
		var trail := _create_visual_box(
			"HoverLightTrail_%d" % t,
			Vector3(0.85 + float(t % 3) * 0.40, 0.08, 0.08),
			Vector3(SKY_SPAN_MIN + float(t) * 15.5, 9.2 + float((t * 5) % 7) * 1.1, -23.0 - float((t * 3) % 5) * 2.6),
			t_mat,
			_backdrop_root
		)
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hover_traffic.append({"node": trail, "speed": dir_t * (5.0 + float(t % 5) * 1.3)})


func _build_foreground_curb_silhouettes() -> void:
	# Low, out-of-focus foreground silhouettes along the bottom edge (Z = +3.2, strictly Y < 0.75)
	var mat_fg := StandardMaterial3D.new()
	mat_fg.albedo_color = Color("#070b10")
	mat_fg.roughness = 0.88
	var mat_rust_fg := StandardMaterial3D.new()
	mat_rust_fg.albedo_color = Color("#161110")
	mat_rust_fg.roughness = 0.82

	# Low rusted horizontal curb pipe runs (Y = 0.20) in discrete spans
	for pipe_x in [-20.0, 14.0, 58.0, 96.0, 134.0]:
		var fpipe := _create_cylinder("FG_CurbPipe_%d" % int(pipe_x), 0.085, 8.5, Vector3(pipe_x, 0.22, 3.22), Vector3(0.0, 0.0, 90.0), mat_rust_fg, _backdrop_root)
		fpipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for br_x in [pipe_x - 3.6, pipe_x, pipe_x + 3.6]:
			var br := _create_visual_box("FG_PipeBracket_%d_%d" % [int(pipe_x), int(br_x)], Vector3(0.14, 0.28, 0.18), Vector3(br_x, 0.14, 3.22), mat_fg, _backdrop_root)
			br.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for cx in range(-26, 152, 8):
		if cx >= 44 and cx <= 52:
			continue
		var bollard := _create_visual_box(
			"CurbBollard_%d" % cx,
			Vector3(0.22, 0.44, 0.22),
			Vector3(float(cx), 0.22, 3.22),
			mat_fg,
			_backdrop_root
		)
		bollard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var wheel_stop := _create_visual_box(
			"CurbStop_%d" % cx,
			Vector3(1.65, 0.14, 0.24),
			Vector3(float(cx) + 3.2, 0.07, 3.26),
			mat_fg,
			_backdrop_root
		)
		wheel_stop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Occasional low fire hydrant (0.58m tall) or low curb trash bags (0.34m tall)
		if posmod(cx, 24) == 0:
			var hyd := _create_cylinder("FG_Hydrant_%d" % cx, 0.12, 0.56, Vector3(float(cx) + 1.4, 0.28, 3.20), Vector3.ZERO, mat_rust_fg, _backdrop_root)
			hyd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var hyd_cap := _create_cylinder("FG_HydrantCap_%d" % cx, 0.15, 0.10, Vector3(float(cx) + 1.4, 0.56, 3.20), Vector3.ZERO, mat_fg, _backdrop_root)
			hyd_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif posmod(cx, 16) == 8:
			var bag1 := _create_visual_box("FG_TrashA_%d" % cx, Vector3(0.44, 0.34, 0.36), Vector3(float(cx) + 4.8, 0.17, 3.18), mat_fg, _backdrop_root)
			bag1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bag2 := _create_visual_box("FG_TrashB_%d" % cx, Vector3(0.32, 0.26, 0.30), Vector3(float(cx) + 5.15, 0.13, 3.24), mat_fg, _backdrop_root)
			bag2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
	var screen_mat := _make_emissive_mat(glow_col, glow_col, 0.55)
	_create_visual_box("VendDisplay", Vector3(0.62, 0.92, 0.04), Vector3(-0.06, 1.22, 0.29), screen_mat, root)
	var vlight := OmniLight3D.new()
	vlight.light_color = glow_col
	vlight.light_energy = 0.85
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
		spot.light_energy = 7.8
		spot.light_volumetric_fog_energy = 0.55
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

	# West end windbreak side wall (X = -26.55) with louvered vent
	_create_visual_box("ShelterWestSide", Vector3(0.18, 3.05, 2.45), Vector3(-26.55, 5.525, -0.78), corr_mat, shelter)
	_create_visual_box("ShelterWestVent", Vector3(0.24, 0.52, 0.72), Vector3(-26.55, 5.85, -0.85), dark_steel, shelter)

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
		roof_mon.play("idle")
		roof_mon.pixel_size = 0.022
		roof_mon.shaded = false
		roof_mon.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		roof_mon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		roof_mon.position = Vector3(-0.22, 1.03, 0.12)
		desk.add_child(roof_mon)

	var amber_scr := _make_emissive_mat(Color("#e89c4c"), Color("#ffaa4c"), 0.75)
	_create_visual_box("DeskSubMonitor", Vector3(0.36, 0.26, 0.04), Vector3(0.32, 0.96, -0.04), amber_scr, desk)
	var desk_lamp := OmniLight3D.new()
	desk_lamp.light_color = Color("#ffaa4c")
	desk_lamp.light_energy = 0.75
	desk_lamp.omni_range = 3.2
	desk_lamp.light_volumetric_fog_energy = 0.0
	desk_lamp.position = Vector3(0.0, 1.35, 0.35)
	desk.add_child(desk_lamp)


func _spawn_receding_alley_gap(gap_name: String, x_start: float, x_end: float, front_z: float, back_z: float, has_car: bool) -> void:
	var root := Node3D.new()
	root.name = gap_name
	_world_root.add_child(root)

	var width := maxf(2.0, x_end - x_start)
	var cx := (x_start + x_end) * 0.5
	var depth := absf(back_z - front_z)
	var cz := (front_z + back_z) * 0.5

	# Front chain-link fence when front_z is near sidewalk
	if front_z > -3.0:
		_spawn_chain_link_fence(Vector3(cx, 0.10, front_z), width - 0.3, 2.2)

	# Wet receding alley asphalt floor stretching back to Z = -20
	var alley_floor := _create_visual_box(gap_name + "_Floor", Vector3(width + 0.8, 0.20, depth + 1.0), Vector3(cx, -0.10, cz), PixelArtFactory.get_asphalt_material(), root)
	alley_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Flanking 3D side brick/concrete walls creating a true receding urban canyon
	_create_visual_box(gap_name + "_SideWallL", Vector3(0.8, 6.8, depth), Vector3(x_start - 0.35, 3.4, cz), PixelArtFactory.get_brick_material(), root)
	_create_visual_box(gap_name + "_SideWallR", Vector3(0.8, 6.8, depth), Vector3(x_end + 0.35, 3.4, cz), PixelArtFactory.get_concrete_material(), root)
	# Layered distant building silhouette closing the rear of the alley at Z = back_z
	_create_visual_box(gap_name + "_RearBldg", Vector3(width + 2.4, 9.5, 1.6), Vector3(cx, 4.75, back_z - 0.8), PixelArtFactory.get_skyline_tower_material(false), root)

	# Utility poles & sagging overhead catenary wires crisscrossing the receding alley
	var pole_mat := PixelArtFactory.get_metal_material()
	var z_poles := [front_z - 3.8, front_z - 10.2]
	for pi in range(z_poles.size()):
		var pz: float = float(z_poles[pi])
		if pz <= back_z + 1.5:
			continue
		_create_cylinder(gap_name + "_PoleL_%d" % pi, 0.09, 5.8, Vector3(x_start + 0.45, 2.9, pz), Vector3.ZERO, pole_mat, root)
		_create_cylinder(gap_name + "_PoleR_%d" % pi, 0.09, 5.8, Vector3(x_end - 0.45, 2.9, pz), Vector3.ZERO, pole_mat, root)
		_spawn_catenary_cable(Vector3(x_start + 0.45, 5.2, pz), Vector3(x_end - 0.45, 5.2, pz), 0.48)

		# Recessed glowing amber alley bulkhead lamp reflecting in distant wet asphalt
		var bulb_mat := _make_emissive_mat(Color("#ffd18a"), Color("#ffaa4c"), 0.95)
		var l_x := x_start + 0.58 if pi % 2 == 0 else x_end - 0.58
		_create_visual_box(gap_name + "_LampHead_%d" % pi, Vector3(0.28, 0.14, 0.22), Vector3(l_x, 4.15, pz), bulb_mat, root)
		var al := OmniLight3D.new()
		al.light_color = Color("#ffaa4c")
		al.light_energy = 1.35
		al.omni_range = 7.5
		al.light_volumetric_fog_energy = 0.55
		al.position = Vector3(cx, 3.85, pz)
		root.add_child(al)

	if has_car:
		_spawn_cyber_car(Vector3(cx - 0.4, 0.10, front_z - 1.65), Color("#1b2430"))
	else:
		var crate := PixelArtFactory.load_model_instance("loot_crate")
		if crate != null:
			crate.position = Vector3(x_start + 1.2, 0.0, front_z - 3.4)
			root.add_child(crate)


func _spawn_underpass_bridge_and_sunken_road() -> void:
	var bridge_root := Node3D.new()
	bridge_root.name = "SunkenUnderpassSet"
	_world_root.add_child(bridge_root)

	var metal_mat := PixelArtFactory.get_metal_material()
	var conc_mat := PixelArtFactory.get_concrete_material()
	var grate_mat := PixelArtFactory.get_deck_grating_material()

	# Playable grated steel overpass bridge (X = 44.5 .. 51.5, Y_top = 0.0, Z = -2.8 .. +3.5)
	var bridge_body := StaticBody3D.new()
	bridge_body.name = "UnderpassBridgeDeck"
	bridge_body.collision_layer = 1
	bridge_body.collision_mask = 0
	bridge_body.position = Vector3(48.0, -0.10, 0.35)
	bridge_root.add_child(bridge_body)
	_add_collider_box(bridge_body, Vector3(7.0, 0.20, 6.3), Vector3.ZERO)
	_create_visual_box("BridgeGrateMesh", Vector3(7.0, 0.18, 6.1), Vector3.ZERO, grate_mat, bridge_body)

	# Heavy steel I-beam edge girders & back safety guardrail overlooking sunken road
	_create_visual_box("BridgeGirderB", Vector3(7.2, 0.42, 0.28), Vector3(48.0, -0.22, -2.65), metal_mat, bridge_root)
	_create_visual_box("BridgeGirderF", Vector3(7.2, 0.42, 0.28), Vector3(48.0, -0.22, 3.32), metal_mat, bridge_root)
	_spawn_chain_link_fence(Vector3(48.0, 0.02, -2.52), 6.8, 0.96)

	# Concrete bridge abutments & tunnel portal retaining walls framing sunken lower road (Y = -4, Z = -4..-14)
	_create_visual_box("SunkenPortalWallW", Vector3(2.2, 5.2, 11.4), Vector3(42.8, -1.9, -9.2), conc_mat, bridge_root)
	_create_visual_box("SunkenPortalWallE", Vector3(2.2, 5.2, 11.4), Vector3(53.2, -1.9, -9.2), conc_mat, bridge_root)
	_create_visual_box("SunkenBackRetainer", Vector3(14.0, 4.8, 1.2), Vector3(48.0, -2.1, -14.8), conc_mat, bridge_root)
	_create_visual_box("SunkenFrontRetainer", Vector3(7.6, 3.8, 0.7), Vector3(48.0, -2.1, -3.55), conc_mat, bridge_root)

	# Sunken Lower Road at Y = -4.0, Z = -4 .. -14 (uses wet_asphalt shader + center concrete median)
	var sunken_road := _create_visual_box("SunkenLowerRoad", Vector3(13.5, 0.30, 10.6), Vector3(48.0, -4.15, -9.1), PixelArtFactory.get_asphalt_material(), bridge_root)
	sunken_road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box("SunkenMedianBarrier", Vector3(12.2, 0.46, 0.38), Vector3(48.0, -3.77, -9.1), conc_mat, bridge_root)

	# Recessed amber sodium-vapor glow inside sunken underpass tunnel portals
	for px in [44.2, 51.8]:
		var t_lamp := OmniLight3D.new()
		t_lamp.light_color = Color("#ffaa4c")
		t_lamp.light_energy = 1.65
		t_lamp.omni_range = 8.5
		t_lamp.light_volumetric_fog_energy = 0.65
		t_lamp.position = Vector3(px, -2.1, -8.8)
		bridge_root.add_child(t_lamp)

	# Tiny glowing car headlight/taillight streaks periodically gliding underneath (Y = -3.65, Z = -6.2 & -11.6)
	var head_mat := _make_emissive_mat(Color("#ffe2ad"), Color("#ffd085"), 2.1)
	var tail_mat := _make_emissive_mat(Color("#ff3b4e"), Color("#e82538"), 2.0)
	var hull_mat := StandardMaterial3D.new()
	hull_mat.albedo_color = Color("#0c121a")
	hull_mat.roughness = 0.55

	var lane_specs := [
		{"z": -6.2,  "dir": 1.0,  "speed": 9.5,  "x0": 33.0},
		{"z": -6.2,  "dir": 1.0,  "speed": 9.5,  "x0": 48.0},
		{"z": -11.6, "dir": -1.0, "speed": 11.0, "x0": 44.0},
		{"z": -11.6, "dir": -1.0, "speed": 11.0, "x0": 60.0},
	]
	for idx in range(lane_specs.size()):
		var spec: Dictionary = lane_specs[idx]
		var dir_x := float(spec["dir"])
		var car := Node3D.new()
		car.name = "SunkenCarStreak_%d" % idx
		car.position = Vector3(float(spec["x0"]), -3.66, float(spec["z"]))
		bridge_root.add_child(car)

		_create_visual_box("StreakHull", Vector3(1.55, 0.34, 0.72), Vector3.ZERO, hull_mat, car)
		var front_x := dir_x * 0.85
		var rear_x := -dir_x * 0.85
		var hl := _create_visual_box("HeadlightStreak", Vector3(0.55, 0.08, 0.54), Vector3(front_x, 0.02, 0.0), head_mat, car)
		hl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tl := _create_visual_box("TaillightStreak", Vector3(0.45, 0.08, 0.54), Vector3(rear_x, 0.02, 0.0), tail_mat, car)
		tl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		_underpass_traffic.append({
			"node": car,
			"speed": dir_x * float(spec["speed"]),
			"loop_min": 30.0,
			"loop_max": 66.0,
			"vis_min": 42.2,
			"vis_max": 53.8
		})


func _spawn_noodle_cafe_awning(center_x: float, front_z: float) -> void:
	var cafe := Node3D.new()
	cafe.name = "RecessedNoodleCafe"
	cafe.position = Vector3(center_x, 0.0, front_z)
	_world_root.add_child(cafe)

	var metal_mat := PixelArtFactory.get_metal_material()
	var crate_mat := PixelArtFactory.get_crate_material()
	var corr_mat := PixelArtFactory.get_corrugated_material()
	var cloth_mat := StandardMaterial3D.new()
	cloth_mat.albedo_color = Color("#2f3e46")
	cloth_mat.roughness = 0.82

	# Recessed kitchen booth back wall & serving counter window (tucked behind Sora at Z = -2.10..-4.3)
	_create_visual_box("CafeKitchenBack", Vector3(5.6, 2.95, 0.45), Vector3(0.0, 1.475, -2.25), corr_mat, cafe)
	_create_visual_box("CafeServingCounter", Vector3(4.8, 0.96, 0.72), Vector3(0.0, 0.48, -0.05), crate_mat, cafe)
	for sx in [-1.5, -0.3, 0.9]:
		# Industrial counter stools tucked neatly at Z = -2.10 + 0.35 = -1.75 (never blocking street!)
		_create_cylinder("CafeStoolStem_%d" % int(sx * 10), 0.05, 0.56, Vector3(sx, 0.28, 0.36), Vector3.ZERO, metal_mat, cafe)
		_create_cylinder("CafeStoolSeat_%d" % int(sx * 10), 0.19, 0.07, Vector3(sx, 0.58, 0.36), Vector3.ZERO, crate_mat, cafe)

	# Warm interior kitchen glow behind pass-through counter
	var pass_glow := _make_emissive_mat(Color("#7a451c"), Color("#b86b2a"), 0.45)
	_create_visual_box("CafeKitchenGlow", Vector3(3.8, 0.72, 0.06), Vector3(0.0, 1.48, -2.0), pass_glow, cafe)

	# Sloped corrugated/cloth Street Cafe Awning tucked cleanly below MarketCatwalk (Y=2.33)
	for px in [-2.6, 2.6]:
		_create_visual_box("CafePost_%d" % int(px * 10), Vector3(0.14, 2.16, 0.14), Vector3(px, 1.08, 0.28), metal_mat, cafe)
	var awning := _create_visual_box("CafeAwningRoof", Vector3(5.8, 0.12, 2.75), Vector3(0.0, 2.24, -0.95), cloth_mat, cafe)
	awning.rotation_degrees.x = 10.0
	_create_visual_box("CafeAwningFascia", Vector3(5.8, 0.16, 0.08), Vector3(0.0, 2.02, 0.40), metal_mat, cafe)

	# 3 warm hanging tungsten bulbs under the awning eaves
	var bulb_mat := _make_emissive_mat(Color("#ffd89e"), Color("#ffaa4c"), 1.05)
	for bx in [-1.8, 0.0, 1.8]:
		_create_cylinder("CafeBulbCord_%d" % int(bx * 10), 0.015, 0.26, Vector3(bx, 1.96, 0.20), Vector3.ZERO, metal_mat, cafe)
		_create_visual_box("CafeBulb_%d" % int(bx * 10), Vector3(0.10, 0.12, 0.10), Vector3(bx, 1.82, 0.20), bulb_mat, cafe)

	var warm_spot := OmniLight3D.new()
	warm_spot.light_color = Color("#ffaa4c")
	warm_spot.light_energy = 1.45
	warm_spot.omni_range = 6.2
	warm_spot.light_volumetric_fog_energy = 0.0
	warm_spot.position = Vector3(0.0, 1.90, 0.65)
	cafe.add_child(warm_spot)

	# Rising warm broth steam from the noodle counter
	_spawn_steam_vent(Vector3(center_x - 0.8, 0.96, front_z - 0.10))

	# Unique weathered RAMEN & TECH sign mounted cleanly on cafe fascia under MarketCatwalk
	_spawn_weathered_sign("Sign_RamenTech", "RAMEN & TECH", Vector3(center_x, 2.04, front_z + 0.46), Vector2(2.4, 0.44), Color("#ffaa4c"), Color("#16110c"))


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
