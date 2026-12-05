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
const BG_CITIZEN_SCRIPT := preload("res://src/entities/npcs/background_citizen.gd")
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
var _bg_traffic: Array[Dictionary] = []
var _monorail_traffic: Array[Dictionary] = []
var _rooftop_fans: Array[Node3D] = []
var _fx_time: float = 0.0

var _market_mara_node: NPCContact
var _rooftop_mara_node: NPCContact
var _shaft_hatch_bodies: Dictionary = {}
var _cargo_gate: InteractableProp
var _cargo_searchlight: InteractableProp
var _elevated_clearances: Array[AABB] = []
var _streetlamp_records: Array[Dictionary] = []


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
	_bg_traffic.clear()
	_monorail_traffic.clear()
	_rooftop_fans.clear()
	_market_mara_node = null
	_rooftop_mara_node = null
	_shaft_hatch_bodies.clear()
	_cargo_gate = null
	_cargo_searchlight = null
	_elevated_clearances.clear()
	_streetlamp_records.clear()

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
	_build_midground_city_layer()
	_build_background_promenade_life()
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

	for bg_item in _bg_traffic:
		var bnode := bg_item["node"] as Node3D
		if not is_instance_valid(bnode):
			continue
		var bspd: float = float(bg_item["speed"])
		var bmin: float = float(bg_item["loop_min"])
		var bmax: float = float(bg_item["loop_max"])
		bnode.position.x += bspd * delta
		if bspd > 0.0 and bnode.position.x > bmax:
			bnode.position.x = bmin
		elif bspd < 0.0 and bnode.position.x < bmin:
			bnode.position.x = bmax

	for m_item in _monorail_traffic:
		var mnode := m_item["node"] as Node3D
		if not is_instance_valid(mnode):
			continue
		var mspd: float = float(m_item["speed"])
		mnode.position.x += mspd * delta
		if mspd > 0.0 and mnode.position.x > SKY_SPAN_MAX + 24.0:
			mnode.position.x = SKY_SPAN_MIN - 24.0
		elif mspd < 0.0 and mnode.position.x < SKY_SPAN_MIN - 24.0:
			mnode.position.x = SKY_SPAN_MAX + 24.0

	for fan in _rooftop_fans:
		if is_instance_valid(fan):
			fan.rotation_degrees.y = fmod(fan.rotation_degrees.y + delta * 115.0, 360.0)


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
	_register_elevated_zone(Vector3(-12.5, 4.0, -0.4), Vector3(32.0, 1.8, 4.2))
	_register_elevated_zone(Vector3(5.4, 2.2, -0.4), Vector3(5.2, 4.2, 3.6))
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
	# Bay A: Fixer Kael Shopfront (X = 9.5..17.9) with aged dark brick & real recessed 3D depth doorway & pawnshop window
	_build_facade_with_bays("ShopBayA", 9.5, 17.9, 6.8, -2.45, PixelArtFactory.get_brick_material(), PixelArtFactory.get_concrete_material(), [
		{"kind": "door", "x": 11.8, "w": 1.45, "h": 2.35, "tint": Color("#d98b44")},
		{"kind": "window", "x": 15.0, "w": 2.75, "y0": 0.86, "y1": 2.38, "tint": Color("#d9944e"), "props": "shop"},
	], [
		{"x": 11.8, "w": 1.55, "y0": 4.10, "y1": 5.20, "lit": true, "tint": Color("#c47c38")},
		{"x": 15.4, "w": 1.55, "y0": 4.10, "y1": 5.20, "lit": false, "tint": Color("#996432")},
	])
	_spawn_wall_louver_vent("ShopBayA_VentGrille", Vector3(10.1, 2.32, -2.42), Vector2(0.76, 0.56))
	# Sloped storefront awning tucked cleanly under balcony (Y=2.45 < Y=3.68 balcony)
	var fixer_awning := _create_visual_box("FixerAwning", Vector3(5.6, 0.14, 0.96), Vector3(13.3, 2.48, -2.02), PixelArtFactory.get_corrugated_material())
	fixer_awning.rotation_degrees.x = 12.0
	_spawn_weathered_sign("Sign_Sector04", "SECTOR 04", Vector3(13.4, 5.95, -2.38), Vector2(2.4, 0.62), Color("#ffaa4c"), Color("#0c151f"))
	_spawn_chinatown_sign("Sign_AlleyKanji", ["CYBER_A", "CYBER_B"], "PAWN", Vector3(17.45, 5.10, -2.28), Color("#e65c4f"), Color("#120b0d"), true)
	_spawn_pack_sprite("ShopOpenSign", "ENVIRONMENT/props/banner-open.png", Vector3(16.2, 2.05, -2.26), 0.028, false)

	_spawn_vending_machine(Vector3(10.5, 0.0, -2.22), Color("#308f8a"))
	_spawn_street_bench(Vector3(15.2, 0.0, -2.12))
	_spawn_clutter_prop("Clutter_FuseBox", Vector3(9.8, 0.0, -2.32))
	_spawn_clutter_prop("Clutter_ACUnit", Vector3(16.8, 2.78, -2.30))
	_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(16.8, 0.0, -2.12))
	_spawn_clutter_prop("Clutter_CoiledCable", Vector3(13.8, 0.0, -2.05))

	# Mid-Height Shop Balcony (Y = +3.8) anchored into ShopBayA + Grounded Fire Escape Tower (X = +17.5)
	_register_elevated_zone(Vector3(14.3, 3.80, -0.95), Vector3(8.0, 2.1, 2.8))
	_create_solid_block("KaelShopBalcony", Vector3(6.2, 0.24, 2.0), Vector3(13.7, 3.68, -0.95), PixelArtFactory.get_deck_grating_material())
	_spawn_catwalk_columns("KaelBalc", [10.8, 13.8, 16.7], 0.0, 3.68, -1.85, -2.45)
	_spawn_chain_link_fence(Vector3(13.7, 3.80, -1.92), 6.0, 0.92)
	# Compact wall sconce & catwalk under-light instead of tall ground streetlamp under balcony
	_spawn_wall_sconce(Vector3(10.3, 2.25, -2.38), Color("#ffaa4c"))
	_spawn_catwalk_underlight(Vector3(14.2, 3.50, -1.05), Color("#ffaa4c"))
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

	# True 3D Chain-Link Fence Alley Gap 1 (X = 17.9..25.0, receding into widened background street) + Alley Sewer Hatch (X = +22.0)
	_spawn_receding_alley_gap("AlleyGap1", 17.9, 25.0, -2.48, -20.0, false)
	_spawn_hanging_lantern_wire("LanternSpan_Alley1", Vector3(21.4, 5.15, -7.2), 82.0, 1.25)
	_spawn_ladder(22.0, UNDERGROUND_Y, 0.0, -0.95, {
		"style": Ladder3D.LadderStyle.SEWER_HATCH,
		"title": "SEWER HATCH",
		"is_shaft": true,
		"pass_through_body": _shaft_hatch_bodies.get(22, null)
	})

	# Bay B: Warehouse & Dispatch Bay (X = 25.0..35.5) with weathered painted plaster, posters & flaking paint
	_build_facade_with_bays("BayB", 25.0, 35.5, 6.2, -2.45, PixelArtFactory.get_plaster_material(), PixelArtFactory.get_metal_material(), [
		{"kind": "shutter", "x": 27.2, "w": 2.35, "h": 2.45},
		{"kind": "window", "x": 32.8, "w": 2.50, "y0": 0.92, "y1": 2.36, "tint": Color("#c98242"), "props": "office"},
	], [
		{"x": 27.4, "w": 1.65, "y0": 3.85, "y1": 5.05, "lit": false, "tint": Color("#8f6236")},
		{"x": 32.8, "w": 1.65, "y0": 3.85, "y1": 5.05, "lit": true, "tint": Color("#b8793b")},
	])
	_spawn_wall_louver_vent("BayB_VentGrille", Vector3(30.2, 2.10, -2.42), Vector2(1.05, 0.62))
	_spawn_clutter_prop("Clutter_FuseBox", Vector3(30.2, 0.0, -2.30))
	_spawn_clutter_prop("Clutter_FuseBox", Vector3(29.2, 0.0, -2.32))
	_spawn_clutter_prop("Clutter_ACUnit", Vector3(30.2, 3.25, -2.30))

	# True 3D Chain-Link Fence Alley Gap 2 (X = 35.5..44.5, receding into widened background street) + Quarantine Zone Checkpoint
	_spawn_receding_alley_gap("AlleyGap2", 35.5, 44.5, -2.48, -20.0, false)
	_spawn_hanging_lantern_wire("LanternSpan_Alley2", Vector3(41.2, 5.25, -7.2), -84.0, 1.25)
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
	_spawn_npc("citizen_a3", "Gate Sentry", "Watchman", Vector3(36.2, 0.0, -1.62), {
		"ambient": true, "variant": 2, "archetype": "armored_guard", "patrol_radius": 0.0, "flip_h": false,
		"bubble_text": "Laser gantry ahead — hack with [Q] or climb high.",
		"talk_line": "SpireCorp locked down that laser gate. Bypass it on the catwalk or burn 2 RAM with [Q]."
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
	# Overhead Industrial Gantry Arch with Interlocking Gears at Night Market Entrance (X = 50.9)
	_spawn_gantry_arch_gears("MarketEntryGantry", Vector3(50.9, 0.0, 0.0), Color("#ffaa4c"))

	# Night Market Strip (X: 51.5..88): Glossy Ceramic Tile Clinic Wall (51.5..62.5), Recessed Noodle Alley (62.5..70.5), Painted Plaster Market Wall E (70.5..83.0)
	_build_facade_with_bays("MarketWallW", 51.5, 62.5, 7.1, -2.45, PixelArtFactory.get_ceramic_tile_material(), PixelArtFactory.get_concrete_material(), [
		{"kind": "shutter", "x": 53.5, "w": 2.15, "h": 2.45},
		{"kind": "window", "x": 56.9, "w": 2.30, "y0": 0.85, "y1": 2.35, "tint": Color("#5cb89e"), "props": "clinic"},
		{"kind": "door", "x": CLINIC_STREET_X, "w": 1.85, "h": 2.38, "tint": Color("#4ab89a")},
	], [
		{"x": 54.0, "w": 1.55, "y0": 4.10, "y1": 5.20, "lit": false, "tint": Color("#8f6236")},
		{"x": 57.6, "w": 1.65, "y0": 4.10, "y1": 5.20, "lit": false, "tint": Color("#996c3e")},
	])
	_spawn_chinatown_sign("Sign_MarketKanjiW", ["NIGHT_A", "MARKET_B"], "MKT", Vector3(52.2, 5.55, -2.28), Color("#e8a248"), Color("#120d0a"), true)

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
	clinic_portal.name = "ClinicEntrancePortal"
	clinic_portal.portal_requested.connect(func(tp: Vector3, enter_int: bool) -> void: portal_requested.emit(tp, enter_int))

	# Recessed Night Market Alley (X = 62.5..70.5, open to background street) + Detailed Street Shop Kiosk & Warm Noodle Booth
	_spawn_receding_alley_gap("MarketNoodleAlley", 62.5, 70.5, -4.80, -20.0, false)
	_spawn_hanging_lantern_wire("LanternSpan_Market", Vector3(66.5, 5.45, -7.2), 85.0, 1.30)
	_spawn_noodle_cafe_awning(65.5, -2.10)

	_build_facade_with_bays("MarketWallE", 70.5, 83.0, 6.8, -2.45, PixelArtFactory.get_plaster_teal_material(), PixelArtFactory.get_metal_material(), [
		{"kind": "door", "x": 73.6, "w": 1.55, "h": 2.35, "tint": Color("#c98442")},
		{"kind": "window", "x": 78.2, "w": 3.45, "y0": 0.84, "y1": 2.42, "tint": Color("#cc8c4e"), "props": "shop"},
	], [
		{"x": 73.8, "w": 1.65, "y0": 4.10, "y1": 5.25, "lit": true, "tint": Color("#b8793b")},
		{"x": 79.2, "w": 1.85, "y0": 4.10, "y1": 5.25, "lit": false, "tint": Color("#75593d")},
	])
	_spawn_chinatown_sign("Sign_MarketKanjiE", ["RAMEN_A", "RAMEN_B"], "RAMEN", Vector3(71.2, 5.40, -2.28), Color("#d94a4a"), Color("#14090b"), true)

	# East Market Chain-Link Alley Gap (X = 83.0..88.8, open to widened background street)
	_spawn_receding_alley_gap("MarketGapE", 83.0, 88.8, -2.48, -20.0, false)
	_spawn_hanging_lantern_wire("LanternSpan_MarketE", Vector3(85.9, 5.20, -7.0), -80.0, 1.25)

	# Vending Machines, Modular Clutter Kit Props, Soft Steam Vents & Safe-Cleared Lighting
	_spawn_vending_machine(Vector3(51.8, 0.0, -2.22), Color("#b57636"))
	_spawn_vending_machine(Vector3(71.6, 0.0, -2.22), Color("#308f8a"))
	_spawn_street_bench(Vector3(55.2, 0.0, -2.12))
	_spawn_street_bench(Vector3(75.4, 0.0, -2.12))
	_spawn_clutter_prop("Clutter_FuseBox", Vector3(52.8, 0.0, -2.32))
	_spawn_clutter_prop("Clutter_ACUnit", Vector3(54.8, 2.75, -2.30))
	_spawn_clutter_prop("Clutter_ACUnit", Vector3(75.8, 2.75, -2.30))
	_spawn_clutter_prop("Clutter_CoiledCable", Vector3(59.0, 0.0, -2.05))
	_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(71.0, 0.0, -2.12))
	_spawn_clutter_prop("Clutter_Bollard", Vector3(62.8, 0.0, -1.25))
	_spawn_clutter_prop("Clutter_Bollard", Vector3(69.8, 0.0, -1.25))
	_spawn_trash_clutter(Vector3(68.2, 0.0, 1.75))
	_spawn_steam_vent(Vector3(58.0, 0.10, -2.45), "sewer_grate")
	_spawn_steam_vent(Vector3(72.0, 0.10, -2.45), "alley_vent")

	# Register elevated MarketCatwalk & MarketRoofAwning BEFORE placing lamps/sconces
	_register_elevated_zone(Vector3(62.8, 2.55, -0.45), Vector3(16.4, 1.8, 2.8))
	_register_elevated_zone(Vector3(65.2, 4.00, -0.95), Vector3(28.0, 2.2, 3.0))

	# Under catwalks: compact wall sconces & catwalk under-lights (ZERO streetlamps poking through Y=+4!)
	_spawn_wall_sconce(Vector3(54.0, 2.18, -2.38), Color("#ffaa4c"))
	_spawn_wall_sconce(Vector3(58.6, 2.18, -2.38), Color("#43f0b8"))
	_spawn_catwalk_underlight(Vector3(63.2, 2.24, -0.65), Color("#ffaa4c"))
	_spawn_wall_sconce(Vector3(73.2, 2.18, -2.38), Color("#ffaa4c"))
	_spawn_catwalk_underlight(Vector3(76.5, 3.68, -0.95), Color("#ffaa4c"))

	# Tall open-sky streetlamps ONLY east of MarketTopEastLanding (ends X=79.0) & away from X=88.6 gantry
	_spawn_industrial_streetlamp(Vector3(81.8, 0.08, -2.18), Color("#ffaa4c"))
	_spawn_industrial_streetlamp(Vector3(86.2, 0.08, -2.18), Color("#4ecdc4"))
	_spawn_catenary_cable(Vector3(81.8, 5.45, -2.18), Vector3(86.2, 5.45, -2.18), 0.35)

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
	if GameState.stations.get("ripperdoc_rig", false):
		_relocate_mara_to_rooftop(Vector3(-7.6, 4.0, -0.45))

	# 3 Distinct Ambient Street Citizens in Night Market (no adjacent duplicate archetypes)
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

	# Market Metro Terminal + Border Skirmish (kept well outside Old Vance's 6.0m safe zone!)
	_spawn_metro_terminal("market", Vector3(79.6, 0.0, -1.35))
	_spawn_enforcer(Vector3(81.8, 0.0, -0.3))
	_spawn_drone(Vector3(82.5, 2.5, -0.3))


func _build_district_4_cargo_yard() -> void:
	# Overhead Industrial Gantry Arch with Interlocking Gears at Cargo Yard Entrance (X = 88.6)
	_spawn_gantry_arch_gears("CargoEntryGantry", Vector3(88.6, 0.0, 0.0), Color("#ffaa4c"))

	# Heavier industrial underpass (X: 88..125): raised concrete overhead highway deck for Y=+5.8 container headroom
	_create_visual_box("UnderpassDeckSlab", Vector3(38.0, 0.95, 6.2), Vector3(106.5, 9.0, -0.4), PixelArtFactory.get_concrete_material())
	_create_visual_box("UnderpassGirder", Vector3(38.0, 0.55, 0.45), Vector3(106.5, 8.35, 2.4), PixelArtFactory.get_metal_material())
	for px in [90.0, 99.0, 108.0, 117.0, 124.0]:
		_create_visual_box("BridgePierB_%d" % int(px), Vector3(1.15, 8.8, 0.95), Vector3(px, 4.4, -2.55), PixelArtFactory.get_concrete_material())
		var front_foot := _create_visual_box("BridgePierF_%d" % int(px), Vector3(0.85, 0.50, 0.55), Vector3(px, 0.25, 3.30), PixelArtFactory.get_concrete_material())
		front_foot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Industrial back walls & open receding yard bays (X: 89..98, 110..125) — corrugated galvanized steel siding
	_build_facade_with_bays("CargoBackBay", 98.0, 110.0, 6.4, -2.45, PixelArtFactory.get_corrugated_material(), PixelArtFactory.get_metal_material(), [
		{"kind": "shutter", "x": 103.5, "w": 2.75, "h": 2.48},
		{"kind": "window", "x": 107.6, "w": 2.05, "y0": 0.96, "y1": 2.28, "tint": Color("#c47c38"), "props": "office"},
	], [
		{"x": 100.4, "w": 1.75, "y0": 3.55, "y1": 4.65, "lit": true, "tint": Color("#b87435")},
	])
	_spawn_weathered_sign("Sign_CargoBay", "CARGO BAY", Vector3(100.4, 5.55, -2.38), Vector2(2.6, 0.64), Color("#ffaa4c"), Color("#121820"))
	_spawn_receding_alley_gap("CargoYardGapW", 89.0, 98.0, -2.48, -20.0, false)
	_spawn_receding_alley_gap("CargoYardGapE", 110.0, 125.0, -2.48, -20.0, true)
	_spawn_hanging_lantern_wire("LanternSpan_CargoW", Vector3(93.8, 5.35, -7.2), 83.0, 1.25)
	_spawn_hanging_lantern_wire("LanternSpan_CargoE", Vector3(121.0, 5.35, -7.2), -82.0, 1.25)
	_spawn_cyber_car(Vector3(121.0, 0.10, -3.15), Color("#202830"))
	_spawn_pack_sprite("CargoArrow", "ENVIRONMENT/props/banner-arrow.png", Vector3(123.6, 3.6, -2.02), 0.036, false)
	_spawn_clutter_prop("Clutter_FuseBox", Vector3(99.2, 0.0, -2.32))
	_spawn_clutter_prop("Clutter_CoiledCable", Vector3(90.8, 0.0, -1.85))
	_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(94.6, 0.0, -2.05))
	_spawn_clutter_prop("Clutter_Bollard", Vector3(95.0, 0.0, -1.25))
	_spawn_clutter_prop("Clutter_Bollard", Vector3(120.2, 0.0, -1.25))

	# Register ALL Cargo containers & catwalks BEFORE spawning lamps
	_register_elevated_zone(Vector3(98.6, 1.80, -1.05), Vector3(7.2, 3.6, 2.5))
	_register_elevated_zone(Vector3(103.3, 3.15, -1.05), Vector3(4.2, 2.0, 2.4))
	_register_elevated_zone(Vector3(107.6, 3.00, -1.05), Vector3(7.2, 6.2, 2.5))
	_register_elevated_zone(Vector3(113.2, 5.75, -1.05), Vector3(8.2, 2.0, 2.4))
	_register_elevated_zone(Vector3(116.5, 1.80, -1.05), Vector3(7.2, 3.6, 2.5))

	# Open-sky ground streetlamps ONLY in verified clear yard gaps (zero container/ladder clipping)
	_spawn_industrial_streetlamp(Vector3(92.2, 0.08, -2.18), Color("#ffaa4c"))
	_spawn_industrial_streetlamp(Vector3(122.2, 0.08, -2.18), Color("#6fa8c9"))
	# Compact catwalk under-lights & wall sconces beneath Cargo bridge & containers
	_spawn_catwalk_underlight(Vector3(103.3, 2.86, -0.95), Color("#ffaa4c"))
	_spawn_wall_sconce(Vector3(105.5, 2.15, -0.95), Color("#ffaa4c"))
	_spawn_catwalk_underlight(Vector3(113.2, 5.45, -0.95), Color("#6fa8c9"))

	_spawn_burning_drum(Vector3(90.2, 0.0, -1.90))
	_spawn_burning_drum(Vector3(110.5, 0.0, 1.85))
	_spawn_steam_vent(Vector3(98.5, 0.10, -2.45), "alley_vent")
	_spawn_steam_vent(Vector3(114.8, 0.10, -2.45), "sewer_grate")

	for ex in [95.0, 115.0]:
		var em := OmniLight3D.new()
		em.position = Vector3(ex, 7.5, -0.2)
		em.light_color = Color("#ff7048")
		em.light_energy = 1.20
		em.light_volumetric_fog_energy = 0.65
		em.omni_range = 8.5
		_world_root.add_child(em)
		_emergency_lights.append(em)

	# Old Vance + Cargo Yard Metro Terminal + Ambient Patrol Sentry
	_spawn_npc("vance", "Old Vance", "Underpass Scavenger", Vector3(91.5, 0.0, -1.05), {"flip_h": false, "archetype": "scavenger_vance"})
	_spawn_npc("citizen_c1", "Cargo Guard", "Yard Watch", Vector3(96.8, 0.0, -1.60), {
		"ambient": true, "variant": 2, "archetype": "armored_guard", "patrol_radius": 0.0, "flip_h": true,
		"bubble_text": "Overhead catwalk bypasses the laser gate.",
		"talk_line": "That gantry ahead fries anyone without clearance — climb the west cargo stack or override the sewer relay."
	})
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

	# Subtle dripping water droplets from overhead industrial pipes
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
	_create_visual_box("ClinicBackWall", Vector3(30.0, 12.0, 1.0), Vector3(60.0, CLINIC_INTERIOR_Y + 3.0, -2.55), wall_mat)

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
	_spawn_receding_alley_gap("PlazaGapW", 125.0, 131.0, -2.48, -20.0, false)
	_spawn_hanging_lantern_wire("LanternSpan_Plaza", Vector3(128.0, 5.45, -7.2), -82.0, 1.25)
	_build_facade_with_bays("PlazaBackWall", 131.0, 154.0, 7.6, -2.45, PixelArtFactory.get_concrete_material(), PixelArtFactory.get_metal_material(), [
		{"kind": "window", "x": 134.5, "w": 2.90, "y0": 0.90, "y1": 2.45, "tint": Color("#b88246"), "props": "office"},
		{"kind": "shutter", "x": 144.5, "w": 3.05, "h": 2.55},
	], [
		{"x": 134.8, "w": 2.10, "y0": 4.45, "y1": 5.80, "lit": true, "tint": Color("#9a6d3b")},
		{"x": 141.5, "w": 2.10, "y0": 4.45, "y1": 5.80, "lit": false, "tint": Color("#386b75")},
		{"x": 148.0, "w": 2.10, "y0": 4.45, "y1": 5.80, "lit": true, "tint": Color("#c98842")},
	])

	# Overpass steel arch beams framing the Boss Plaza
	for ox in [128.0, 138.0, 148.0]:
		_create_visual_box("PlazaArchCol_%d" % int(ox), Vector3(0.75, 8.2, 0.75), Vector3(ox, 4.1, -2.35), PixelArtFactory.get_metal_material())
		_create_visual_box("PlazaArchBeam_%d" % int(ox), Vector3(0.75, 0.65, 6.2), Vector3(ox, 8.1, 0.2), PixelArtFactory.get_metal_material())

	_spawn_industrial_streetlamp(Vector3(132.2, 0.08, -2.18), Color("#ff6870"))
	_spawn_industrial_streetlamp(Vector3(142.8, 0.08, -2.18), Color("#ffaa4c"))
	_spawn_industrial_streetlamp(Vector3(151.6, 0.08, -2.18), Color("#4ecdc4"))
	_spawn_catenary_cable(Vector3(132.2, 5.45, -2.18), Vector3(142.8, 5.45, -2.18), 0.56)
	_spawn_catenary_cable(Vector3(142.8, 5.45, -2.18), Vector3(151.6, 5.45, -2.18), 0.52)

	_spawn_vending_machine(Vector3(127.6, 0.0, -2.22), Color("#308f8a"))
	_spawn_clutter_prop("Clutter_FuseBox", Vector3(131.5, 0.0, -2.32))
	_spawn_clutter_prop("Clutter_Bollard", Vector3(139.0, 0.0, -1.25))
	_spawn_clutter_prop("Clutter_Bollard", Vector3(147.0, 0.0, -1.25))
	_spawn_burning_drum(Vector3(130.6, 0.0, 1.85))
	_spawn_steam_vent(Vector3(135.0, 0.10, -2.45), "alley_vent")
	_spawn_steam_vent(Vector3(146.5, 0.10, -2.45), "sewer_grate")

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
	# Tier 3 — Towering Colossal Megacity Skyline (Z = -42 .. -80, Height = 24 .. 48m)
	# 4 distinct megastructure silhouettes (Pyramidal Arcology, Twin-Spire Tower, Industrial Smokestack Refinery, Stepped Monolith)
	# with varied irregular low-contrast window grids blended into deep twilight-teal atmospheric distance haze.
	var dark_roof_mat := StandardMaterial3D.new()
	dark_roof_mat.albedo_color = Color("#0f1b28")
	dark_roof_mat.roughness = 0.88
	var truss_mat := StandardMaterial3D.new()
	truss_mat.albedo_color = Color("#132232")
	truss_mat.roughness = 0.80
	truss_mat.metallic = 0.35
	var beacon_mat := _make_emissive_mat(Color("#e03846"), Color("#e03846"), 1.15)
	_beacon_mats.append(beacon_mat)

	# Row 3A (Z = -41 .. -54): Towering Megastructures (22..34m tall) framing behind the Tier 2 monorail
	var cursor_a := SKY_SPAN_MIN - 14.0
	var idx_a := 0
	while cursor_a < SKY_SPAN_MAX + 18.0:
		var arch_kind := idx_a % 4
		var w := 9.8 + float((idx_a * 37) % 5) * 1.55
		var h := 22.0 + float((idx_a * 53) % 7) * 1.85
		var d := 8.5 + float((idx_a * 19) % 3) * 1.6
		var z_pos := -42.5 - float((idx_a * 29) % 4) * 3.1
		var cx := cursor_a + w * 0.5
		var base_y := -4.0
		var tower_mat := PixelArtFactory.get_skyline_tower_variant(idx_a, z_pos)

		if arch_kind == 0:
			# Pyramidal Arcology (broad base + tapered upper monolith + corporate crown)
			var base_h := h * 0.48
			var p_base := _create_visual_box("SkyArcBase_%d" % idx_a, Vector3(w, base_h, d), Vector3(cx, base_y + base_h * 0.5, z_pos), tower_mat, _backdrop_root)
			p_base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mid_h := h * 0.34
			var p_mid := _create_visual_box("SkyArcMid_%d" % idx_a, Vector3(w * 0.72, mid_h, d * 0.76), Vector3(cx, base_y + base_h + mid_h * 0.5, z_pos), tower_mat, _backdrop_root)
			p_mid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var top_h := h * 0.24
			var p_top := _create_visual_box("SkyArcTop_%d" % idx_a, Vector3(w * 0.42, top_h, d * 0.48), Vector3(cx, base_y + base_h + mid_h + top_h * 0.5, z_pos), tower_mat, _backdrop_root)
			p_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var peak_y := base_y + base_h + mid_h + top_h
			var spire := _create_cylinder("SkyArcSpire_%d" % idx_a, 0.12, 6.2, Vector3(cx, peak_y + 3.1, z_pos), Vector3.ZERO, truss_mat, _backdrop_root)
			spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bcn := _create_visual_box("SkyBeacon3A_%d" % idx_a, Vector3(0.24, 0.24, 0.24), Vector3(cx, peak_y + 6.25, z_pos), beacon_mat, _backdrop_root)
			bcn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif arch_kind == 1:
			# Twin-Spire Corporate Tower with upper sky-truss link
			var pod_h := h * 0.30
			var pod := _create_visual_box("SkyTwinPod_%d" % idx_a, Vector3(w, pod_h, d), Vector3(cx, base_y + pod_h * 0.5, z_pos), tower_mat, _backdrop_root)
			pod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var sh_h := h * 0.78
			var sh_w := w * 0.34
			for sx_dir in [-1.0, 1.0]:
				var sx: float = cx + float(sx_dir) * w * 0.26
				var shaft := _create_visual_box("SkyTwinShaft_%d_%d" % [idx_a, int(sx_dir)], Vector3(sh_w, sh_h, d * 0.68), Vector3(sx, base_y + pod_h + sh_h * 0.5, z_pos), tower_mat, _backdrop_root)
				shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var sp := _create_cylinder("SkyTwinSpire_%d_%d" % [idx_a, int(sx_dir)], 0.09, 5.4, Vector3(sx, base_y + pod_h + sh_h + 2.7, z_pos), Vector3.ZERO, truss_mat, _backdrop_root)
				sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var link := _create_visual_box("SkyTwinBridge_%d" % idx_a, Vector3(w * 0.42, 1.45, d * 0.42), Vector3(cx, base_y + pod_h + sh_h * 0.72, z_pos), truss_mat, _backdrop_root)
			link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bcn2 := _create_visual_box("SkyBeacon3A_%d" % idx_a, Vector3(0.24, 0.24, 0.24), Vector3(cx - w * 0.26, base_y + pod_h + sh_h + 5.45, z_pos), beacon_mat, _backdrop_root)
			bcn2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif arch_kind == 2:
			# Industrial Smokestack Refinery + Steaming Stacks
			var ref_h := h * 0.62
			var ref := _create_visual_box("SkyRefinery_%d" % idx_a, Vector3(w * 1.08, ref_h, d), Vector3(cx, base_y + ref_h * 0.5, z_pos), tower_mat, _backdrop_root)
			ref.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var tank := _create_visual_box("SkyRefAnnex_%d" % idx_a, Vector3(w * 0.58, 3.4, d * 0.65), Vector3(cx - w * 0.16, base_y + ref_h + 1.7, z_pos), dark_roof_mat, _backdrop_root)
			tank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for st_i in range(2):
				var st_x := cx + float(st_i) * 2.35 - 1.15
				var stack := _create_cylinder("SkySmokestack_%d_%d" % [idx_a, st_i], 0.52, 9.2, Vector3(st_x, base_y + ref_h + 4.6, z_pos - 0.8), Vector3.ZERO, truss_mat, _backdrop_root)
				stack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var lip := _create_visual_box("SkyStackBeacon_%d_%d" % [idx_a, st_i], Vector3(0.22, 0.22, 0.22), Vector3(st_x + 0.45, base_y + ref_h + 9.0, z_pos - 0.8), beacon_mat, _backdrop_root)
				lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var smoke := VfxFactory.create_steam_particles("fire_smoke")
				smoke.scale = Vector3(2.4, 2.8, 2.4)
				smoke.position = Vector3(st_x, base_y + ref_h + 9.3, z_pos - 0.8)
				_backdrop_root.add_child(smoke)
		else:
			# Cantilevered Cyber Monolith + Mega Holo Sign Blade
			var mono := _create_visual_box("SkyMonolith_%d" % idx_a, Vector3(w * 0.82, h, d * 0.82), Vector3(cx, base_y + h * 0.5, z_pos), tower_mat, _backdrop_root)
			mono.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var cant := _create_visual_box("SkyCantilever_%d" % idx_a, Vector3(w * 0.96, 4.2, d * 0.72), Vector3(cx + w * 0.18, base_y + h * 0.68, z_pos), truss_mat, _backdrop_root)
			cant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var sign_col := Color("#c4553d") if (idx_a % 8 == 3) else Color("#3c848c")
			var holo_mat := PixelArtFactory.create_chinatown_sign_material(["DRAGON_A", "CYBER_A", "NIGHT_A"], "CORP", sign_col, Color("#0a141f"), true, 0.46)
			var holo := _create_visual_box("SkyTowerSign_%d" % idx_a, Vector3(1.65, 6.2, 0.20), Vector3(cx - w * 0.44, base_y + h * 0.72, z_pos + d * 0.38), holo_mat, _backdrop_root)
			holo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		cursor_a += w + 3.2 + float((idx_a * 17) % 3) * 1.4
		idx_a += 1

	# Row 3B (Z = -58 .. -78): Distant Giant Arcology Silhouettes (28..48m tall) wrapped in twilight-teal haze
	var cursor_b := SKY_SPAN_MIN - 20.0
	var idx_b := 0
	while cursor_b < SKY_SPAN_MAX + 24.0:
		var fw := 12.5 + float((idx_b * 41) % 5) * 2.1
		var fh := 28.0 + float((idx_b * 61) % 7) * 2.8
		var fd := 10.0 + float((idx_b * 23) % 3) * 2.0
		var fz := -59.0 - float((idx_b * 31) % 4) * 4.6
		var fcx := cursor_b + fw * 0.5
		var f_base := -6.0
		var far_mat := PixelArtFactory.get_skyline_tower_variant(idx_b + 2, fz)

		var ft := _create_visual_box("SkyMegatowerC2_%d" % idx_b, Vector3(fw, fh, fd), Vector3(fcx, f_base + fh * 0.5, fz), far_mat, _backdrop_root)
		ft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var f_top := f_base + fh

		if idx_b % 2 == 0:
			var s_h := 4.8 + float(idx_b % 3) * 1.6
			var setback := _create_visual_box("SkyMegaSetback_%d" % idx_b, Vector3(fw * 0.56, s_h, fd * 0.60), Vector3(fcx, f_top + s_h * 0.5, fz), far_mat, _backdrop_root)
			setback.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var spire_f := _create_cylinder("SkyMegaSpire_%d" % idx_b, 0.14, 7.2, Vector3(fcx, f_top + s_h + 3.6, fz), Vector3.ZERO, dark_roof_mat, _backdrop_root)
			spire_f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var fb := _create_visual_box("SkyBeacon3B_%d" % idx_b, Vector3(0.28, 0.28, 0.28), Vector3(fcx, f_top + s_h + 7.25, fz), beacon_mat, _backdrop_root)
			fb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		cursor_b += fw + 3.6 + float((idx_b * 13) % 3) * 1.8
		idx_b += 1

	# Soft atmospheric vertical holographic sky pillars (Z = -60..-74) rendered with smooth volumetric gradient fade (opacity 0.085, ZERO hard bars)
	var pillar_specs := [
		{"x": -18.0, "z": -64.0, "col": Color("#46a8ad")},
		{"x": 26.0,  "z": -68.0, "col": Color("#e09848")},
		{"x": 74.0,  "z": -62.0, "col": Color("#d4535a")},
		{"x": 122.0, "z": -70.0, "col": Color("#46a8ad")},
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
		vsp.modulate = Color(0.45, 0.58, 0.70, 1.0)
		vsp.position = Vector3(
			SKY_SPAN_MIN + float(i) * 22.0,
			14.5 + float((i * 3) % 6) * 1.45,
			-33.5 - float((i * 2) % 4) * 3.8
		)
		_backdrop_root.add_child(vsp)
		_hover_traffic.append({"node": vsp, "speed": dir * (3.6 + float(i % 4) * 1.2)})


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
	light.light_color = Color("#8cf5d8")
	light.light_energy = 1.15
	light.omni_range = 4.6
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
		spot.light_energy = 7.8
		spot.light_volumetric_fog_energy = 0.45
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

	var amber_scr := PixelArtFactory.create_recessed_window_interior_material(true, Color("#b8793b"), 2.1)
	_create_visual_box("DeskSubBezel", Vector3(0.40, 0.30, 0.05), Vector3(0.32, 0.96, -0.05), PixelArtFactory.get_metal_material(), desk)
	_create_visual_box("DeskSubMonitor", Vector3(0.34, 0.24, 0.02), Vector3(0.32, 0.96, -0.022), amber_scr, desk)
	var desk_lamp := OmniLight3D.new()
	desk_lamp.light_color = Color("#ffaa4c")
	desk_lamp.light_energy = 0.75
	desk_lamp.omni_range = 3.2
	desk_lamp.light_volumetric_fog_energy = 0.0
	desk_lamp.position = Vector3(0.0, 1.35, 0.35)
	desk.add_child(desk_lamp)


func _spawn_receding_alley_gap(gap_name: String, x_start: float, x_end: float, front_z: float, _back_z: float, has_car: bool) -> void:
	var root := Node3D.new()
	root.name = gap_name
	_world_root.add_child(root)

	var alley_end_z := -6.2
	var width := maxf(2.0, x_end - x_start)
	var cx := (x_start + x_end) * 0.5
	var depth := maxf(1.2, absf(alley_end_z - front_z))
	var cz := (front_z + alley_end_z) * 0.5

	# Low waist-high metal guardrail + bollards when front_z is near sidewalk (keeps clear panoramic view of widened background street!)
	if front_z > -3.0:
		_spawn_low_alley_rail(Vector3(cx, 0.0, front_z), width - 0.5)

	# Wet receding alley asphalt apron opening directly onto the Layer B Background Promenade
	var alley_floor := _create_visual_box(gap_name + "_Floor", Vector3(width + 0.8, 0.20, depth + 1.2), Vector3(cx, -0.10, cz), PixelArtFactory.get_bg_asphalt_material(), root)
	alley_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Flanking 3D side brick/concrete walls with stacked AC units, vertical pipes & hanging neo-noir signage
	var wall_depth := maxf(2.2, absf(-5.7 - (-2.45)))
	var wall_cz := (-2.45 + -5.7) * 0.5
	_create_visual_box(gap_name + "_SideWallL", Vector3(0.75, 6.4, wall_depth), Vector3(x_start - 0.35, 3.2, wall_cz), PixelArtFactory.get_brick_material(), root)
	_create_visual_box(gap_name + "_SideWallR", Vector3(0.75, 6.4, wall_depth), Vector3(x_end + 0.35, 3.2, wall_cz), PixelArtFactory.get_concrete_material(), root)

	# Stacked AC units & vertical conduit pipes mounted on receding alley side walls
	var metal_mat := PixelArtFactory.get_metal_material()
	var crate_mat := PixelArtFactory.get_crate_material()
	for ac_y in [2.35, 3.55]:
		_create_visual_box(gap_name + "_ACL_%d" % int(ac_y * 10), Vector3(0.45, 0.52, 0.72), Vector3(x_start + 0.22, ac_y, -3.95), metal_mat, root)
		_create_visual_box(gap_name + "_ACR_%d" % int(ac_y * 10), Vector3(0.45, 0.52, 0.72), Vector3(x_end - 0.22, ac_y + 0.45, -4.65), crate_mat, root)
	_create_cylinder(gap_name + "_PipeL", 0.08, 6.0, Vector3(x_start + 0.12, 3.0, -4.95), Vector3.ZERO, metal_mat, root)
	_create_cylinder(gap_name + "_PipeR", 0.08, 6.0, Vector3(x_end - 0.12, 3.0, -3.55), Vector3.ZERO, metal_mat, root)

	# Overhead alley cable & warm amber alley lamp illuminating wet pavement
	_spawn_catenary_cable(Vector3(x_start + 0.12, 5.1, -4.6), Vector3(x_end - 0.12, 5.1, -4.6), 0.42)
	var bulb_mat := _make_emissive_mat(Color("#ffd18a"), Color("#ffaa4c"), 0.95)
	_create_visual_box(gap_name + "_LampHead", Vector3(0.28, 0.14, 0.22), Vector3(x_start + 0.28, 4.15, -4.6), bulb_mat, root)
	var al := OmniLight3D.new()
	al.light_color = Color("#ffaa4c")
	al.light_energy = 1.25
	al.omni_range = 7.2
	al.light_volumetric_fog_energy = 0.45
	al.position = Vector3(cx, 3.65, -4.6)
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
		_spawn_cyber_car(Vector3(cx - 0.4, 0.10, front_z - 1.45), Color("#1b2430"))
	else:
		_spawn_clutter_prop("Clutter_StrappedCrates", Vector3(x_start + 1.05, 0.0, front_z - 1.55), 12.0, root)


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

	# Concrete bridge abutments & tunnel portal retaining walls framing sunken lower road (Y = -4, Z = -3.6..-13.0)
	_create_visual_box("SunkenPortalWallW", Vector3(2.2, 5.2, 9.8), Vector3(42.8, -1.9, -8.3), conc_mat, bridge_root)
	_create_visual_box("SunkenPortalWallE", Vector3(2.2, 5.2, 9.8), Vector3(53.2, -1.9, -8.3), conc_mat, bridge_root)
	_create_visual_box("SunkenBackRetainer", Vector3(14.0, 4.8, 1.0), Vector3(48.0, -2.1, -13.1), conc_mat, bridge_root)
	_create_visual_box("SunkenFrontRetainer", Vector3(7.6, 3.8, 0.7), Vector3(48.0, -2.1, -3.55), conc_mat, bridge_root)

	# Concrete tunnel portal frames on Background Avenue (Z = -8.6) at X = 42.4 and 53.6
	for px_p in [42.3, 53.7]:
		_create_visual_box("BgPortalArch_%d" % int(px_p), Vector3(1.4, 3.6, 5.2), Vector3(px_p, 1.8, -8.6), conc_mat, bridge_root)
		_create_visual_box("BgPortalOpening_%d" % int(px_p), Vector3(1.5, 2.5, 3.6), Vector3(px_p, 1.25, -8.6), _make_emissive_mat(Color("#05070c"), Color("#05070c"), 0.0), bridge_root)

	# Sunken Lower Road at Y = -4.0, Z = -3.8 .. -12.6 (uses wet_asphalt shader + center concrete median)
	var sunken_road := _create_visual_box("SunkenLowerRoad", Vector3(13.5, 0.30, 9.2), Vector3(48.0, -4.15, -8.2), PixelArtFactory.get_bg_asphalt_material(), bridge_root)
	sunken_road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box("SunkenMedianBarrier", Vector3(12.2, 0.46, 0.36), Vector3(48.0, -3.77, -8.2), conc_mat, bridge_root)

	# Recessed amber sodium-vapor glow inside sunken underpass tunnel portals
	for px in [44.2, 51.8]:
		var t_lamp := OmniLight3D.new()
		t_lamp.light_color = Color("#ffaa4c")
		t_lamp.light_energy = 1.85
		t_lamp.omni_range = 9.0
		t_lamp.light_volumetric_fog_energy = 0.35
		t_lamp.position = Vector3(px, -2.1, -8.2)
		bridge_root.add_child(t_lamp)

	# Retro-cyberpunk cars with glowing headlights/taillights gliding beneath the open-grate overpass bridge (Y = -4.0)
	var lane_specs := [
		{"z": -6.0,  "dir": 1.0,  "speed": 9.2,  "x0": 34.0, "paint": Color("#181e28"), "cab": false},
		{"z": -6.0,  "dir": 1.0,  "speed": 9.2,  "x0": 48.0, "paint": Color("#a37524"), "cab": true},
		{"z": -10.5, "dir": -1.0, "speed": 10.6, "x0": 44.0, "paint": Color("#1d2b3b"), "cab": false},
		{"z": -10.5, "dir": -1.0, "speed": 10.6, "x0": 59.0, "paint": Color("#3c1b24"), "cab": false},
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
			"vis_min": 42.4,
			"vis_max": 53.6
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
	warm_spot.light_color = Color("#ffaa4c")
	warm_spot.light_energy = 1.65
	warm_spot.omni_range = 6.5
	warm_spot.light_volumetric_fog_energy = 0.0
	warm_spot.position = Vector3(-0.2, 1.85, 0.45)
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
	upper_windows: Array
) -> void:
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

	# Roof cap parapet
	_create_visual_box("%s_RoofCap" % prefix, Vector3((x_end - x_start) + 0.3, 0.34, 1.7), Vector3((x_start + x_end) * 0.5, top_y + 0.15, wall_cz + 0.05), cap_mat)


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

	# True recessed 3D interior room box behind glass (Z = 0 .. -depth) using dark textured room shader (NO flat orange/cyan quad)
	var warm_interior := tint.lerp(Color("#b0743a"), 0.62)
	var back_shader_mat := PixelArtFactory.create_recessed_window_interior_material(true, warm_interior, sill_pos.x * 1.37)
	_create_visual_box("BackWall", Vector3(width + 0.10, height + 0.10, 0.08), Vector3(0.0, height * 0.5, -depth), back_shader_mat, root)
	_create_visual_box("SideL", Vector3(0.08, height, depth), Vector3(-width * 0.5 + 0.04, height * 0.5, -depth * 0.5), room_mat, root)
	_create_visual_box("SideR", Vector3(0.08, height, depth), Vector3(width * 0.5 - 0.04, height * 0.5, -depth * 0.5), room_mat, root)
	_create_visual_box("Floor", Vector3(width, 0.08, depth), Vector3(0.0, 0.04, -depth * 0.5), room_mat, root)
	_create_visual_box("Ceiling", Vector3(width, 0.08, depth), Vector3(0.0, height - 0.04, -depth * 0.5), room_mat, root)

	# Interior counter, shelving rack & silhouette props for real 3D parallax depth
	_create_visual_box("IntCounter", Vector3(width * 0.68, 0.44, 0.34), Vector3(0.0, 0.22, -0.45), prop_mat, root)
	_create_visual_box("IntShelfPostL", Vector3(0.05, height * 0.82, 0.22), Vector3(-width * 0.28, height * 0.41, -0.84), shelf_mat, root)
	_create_visual_box("IntShelfPostR", Vector3(0.05, height * 0.82, 0.22), Vector3(width * 0.28, height * 0.41, -0.84), shelf_mat, root)
	for sy in [0.46, 0.92]:
		_create_visual_box("IntShelf_%d" % int(sy * 10), Vector3(width * 0.60, 0.04, 0.22), Vector3(0.0, sy, -0.84), shelf_mat, root)
		_create_visual_box("IntStockA_%d" % int(sy * 10), Vector3(0.22, 0.22, 0.16), Vector3(-width * 0.14, sy + 0.13, -0.82), prop_mat, root)
		_create_visual_box("IntStockB_%d" % int(sy * 10), Vector3(0.18, 0.26, 0.16), Vector3(width * 0.12, sy + 0.15, -0.82), prop_mat, root)

	if props_kind == "clinic":
		var jar_mat := PixelArtFactory.create_recessed_window_interior_material(true, Color("#3a9e8b"), sill_pos.x + 1.1)
		_create_visual_box("ClinicJar", Vector3(0.14, 0.22, 0.14), Vector3(0.0, 0.58, -0.45), jar_mat, root)
	elif props_kind == "office":
		var crt_mat := PixelArtFactory.create_recessed_window_interior_material(true, Color("#498e9e"), sill_pos.x + 2.3)
		_create_visual_box("OfficeMonitor", Vector3(0.32, 0.24, 0.18), Vector3(0.15, 0.56, -0.48), crt_mat, root)
	else:
		var crt_s := PixelArtFactory.create_recessed_window_interior_material(true, warm_interior, sill_pos.x + 3.5)
		_create_visual_box("ShopCRT", Vector3(0.26, 0.22, 0.18), Vector3(-0.18, 0.55, -0.45), crt_s, root)

	# Upper horizontal venetian blind slats inside top reveal
	for bi in range(3):
		var slat_y := height - 0.18 - float(bi) * 0.11
		_create_visual_box("IntBlind_%d" % bi, Vector3(width - 0.18, 0.028, 0.08), Vector3(0.0, slat_y, -0.14), frame_mat, root)

	# Warm interior pendant lamp fixture + subtle interior OmniLight3D
	_create_cylinder("IntLampCord", 0.015, 0.30, Vector3(0.0, height - 0.20, -0.48), Vector3.ZERO, shelf_mat, root)
	var shade_mat := _make_emissive_mat(warm_interior.lightened(0.20), warm_interior, 0.72)
	_create_cylinder("IntLampShade", 0.13, 0.075, Vector3(0.0, height - 0.36, -0.48), Vector3.ZERO, shade_mat, root)
	var int_light := OmniLight3D.new()
	int_light.light_color = warm_interior
	int_light.light_energy = 0.72
	int_light.omni_range = 2.6
	int_light.light_volumetric_fog_energy = 0.0
	int_light.shadow_enabled = false
	int_light.position = Vector3(0.0, height - 0.52, -0.48)
	root.add_child(int_light)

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

	# Dark wired-glass vision strip framed with metal bars + overhead bulkhead sconce (ZERO flat orange rectangles)
	var vision_mat := PixelArtFactory.create_recessed_window_interior_material(true, accent_col.lerp(Color("#b07438"), 0.55), base_pos.x * 2.13)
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
	var room_tint := tint.lerp(Color("#b37538"), 0.62)
	var back_mat := PixelArtFactory.create_recessed_window_interior_material(is_lit, room_tint, sill_pos.x * 1.71 + sill_pos.y)

	_create_visual_box("UpperInterior", Vector3(width, height, 0.06), Vector3(0.0, height * 0.5, -depth), back_mat, root)
	var dark_reveal := StandardMaterial3D.new()
	dark_reveal.albedo_color = Color("#080c12")
	dark_reveal.roughness = 0.90
	_create_visual_box("UpperSideL", Vector3(0.06, height, depth), Vector3(-width * 0.5 + 0.03, height * 0.5, -depth * 0.5), dark_reveal, root)
	_create_visual_box("UpperSideR", Vector3(0.06, height, depth), Vector3(width * 0.5 - 0.03, height * 0.5, -depth * 0.5), dark_reveal, root)
	_create_visual_box("UpperSill", Vector3(width + 0.16, 0.09, 0.22), Vector3(0.0, 0.01, 0.05), frame_mat, root)
	_create_visual_box("UpperHead", Vector3(width + 0.16, 0.09, 0.20), Vector3(0.0, height - 0.01, 0.04), frame_mat, root)
	_create_visual_box("UpperJambL", Vector3(0.075, height, 0.18), Vector3(-width * 0.5 + 0.01, height * 0.5, 0.02), frame_mat, root)
	_create_visual_box("UpperJambR", Vector3(0.075, height, 0.18), Vector3(width * 0.5 - 0.01, height * 0.5, 0.02), frame_mat, root)
	_create_visual_box("UpperMullion", Vector3(0.05, height - 0.08, 0.08), Vector3(0.0, height * 0.5, -0.05), frame_mat, root)
	_create_visual_box("UpperTransom", Vector3(width - 0.08, 0.045, 0.08), Vector3(0.0, height * 0.56, -0.05), frame_mat, root)
	# Subtle 3D blind slats inside top half
	for si in range(2):
		_create_visual_box("UpperBlind_%d" % si, Vector3(width - 0.14, 0.024, 0.06), Vector3(0.0, height * (0.82 - float(si) * 0.11), -0.14), frame_mat, root)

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
	# Tier 1 (Z = -5.5..-17.8): Chinatown-cyberpunk promenade, street food carts, vending banks, draped lantern strings,
	# Kanji signs, colorful awnings, AC stacks & dense overhead cable webs.
	# Tier 2 (Z = -18.2..-35.0): Varied mid-rise district blocks (all 5 natural PBR materials), sloped pagoda eaves,
	# skybridges across alleys, rotating rooftop fans, water towers & elevated Monorail Viaduct (Z = -27.2).
	var conc_mat := PixelArtFactory.get_concrete_material()
	var metal_mat := PixelArtFactory.get_metal_material()
	var bg_asphalt := PixelArtFactory.get_bg_asphalt_material()

	# 1. Near Background Promenade Sidewalk (Z = -5.6 .. -7.0, Y = 0.08), split at Sunken Underpass (42.4..53.6)
	for seg in [[-38.0, 42.4], [53.6, 168.0]]:
		var x0 := float(seg[0])
		var x1 := float(seg[1])
		var w := x1 - x0
		var cx := (x0 + x1) * 0.5
		var prom := _create_visual_box("BgPromenade_%d" % int(x0), Vector3(w, 0.14, 1.45), Vector3(cx, 0.02, -6.30), conc_mat, _backdrop_root)
		prom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rail := _create_visual_box("BgPromRailTop_%d" % int(x0), Vector3(w, 0.05, 0.05), Vector3(cx, 0.88, -6.96), metal_mat, _backdrop_root)
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rx := x0 + 2.0
		while rx < x1 - 1.5:
			var post := _create_visual_box("BgRailPost_%d" % int(rx), Vector3(0.05, 0.88, 0.05), Vector3(rx, 0.44, -6.96), metal_mat, _backdrop_root)
			post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rx += 4.5

	# 2. Widened 2-Lane Wet Background Street (Z = -7.0 .. -15.4)
	var bg_road_w := _create_visual_box("BgStreetAsphaltW", Vector3(80.6, 0.20, 8.6), Vector3(2.1, -0.10, -11.2), bg_asphalt, _backdrop_root)
	bg_road_w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bg_road_e := _create_visual_box("BgStreetAsphaltE", Vector3(116.4, 0.20, 8.6), Vector3(111.8, -0.10, -11.2), bg_asphalt, _backdrop_root)
	bg_road_e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bg_road_bridge_outer := _create_visual_box("BgStreetAsphaltN", Vector3(12.0, 0.20, 3.6), Vector3(48.0, -0.10, -14.5), bg_asphalt, _backdrop_root)
	bg_road_bridge_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 3. Visible Far Chinatown Sidewalk (Z = -15.4 .. -18.0) with railings, food stalls & vending banks
	var far_sw := _create_visual_box("BgFarSidewalk", Vector3(212.0, 0.14, 2.7), Vector3(66.0, 0.03, -16.75), conc_mat, _backdrop_root)
	far_sw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for fseg in [[-34.0, 40.0], [56.0, 164.0]]:
		var fx0 := float(fseg[0])
		var fx1 := float(fseg[1])
		var fw := fx1 - fx0
		var fcx := (fx0 + fx1) * 0.5
		var f_rail := _create_visual_box("BgFarRailTop_%d" % int(fx0), Vector3(fw, 0.05, 0.05), Vector3(fcx, 0.88, -15.48), metal_mat, _backdrop_root)
		f_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var frx := fx0 + 1.5
		while frx < fx1 - 1.5:
			var fpost := _create_visual_box("BgFarRailPost_%d" % int(frx), Vector3(0.05, 0.88, 0.05), Vector3(frx, 0.44, -15.48), metal_mat, _backdrop_root)
			fpost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			frx += 5.0

	# 4. Midground Streetlamps along both near promenade (Z = -6.55) & far sidewalk (Z = -15.75)
	var lamp_xs := [-22.0, -4.0, 14.0, 29.0, 39.5, 58.0, 72.0, 86.0, 101.0, 117.0, 132.0, 148.0]
	for i in range(lamp_xs.size()):
		var lx := float(lamp_xs[i])
		var lcol := Color("#e89a42") if (i % 3 != 1) else Color("#46a8ad")
		_spawn_midground_streetlamp("BgLamp_%d" % i, Vector3(lx, 0.08, -6.55), lcol)
		_spawn_midground_streetlamp("BgFarLamp_%d" % i, Vector3(lx + 4.0, 0.08, -15.75), Color("#e89a42") if (i % 2 == 0) else Color("#d94854"))
		# Dense overhead power cable webs spanning between foreground street edge and far sidewalk poles
		_spawn_catenary_cable(Vector3(lx, 4.75, -6.55), Vector3(lx + 4.0, 4.75, -15.75), 0.72, _backdrop_root)
		if i > 0:
			_spawn_catenary_cable(Vector3(lx - 10.0, 4.65, -6.55), Vector3(lx + 4.0, 4.75, -15.75), 0.85, _backdrop_root)

	# 5. Far-Sidewalk Chinatown Shop Kiosks, Steaming Food Carts & Vending Banks (Z = -16.0 .. -17.3)
	for kx in [-14.0, 11.5, 22.0, 39.5, 64.5, 86.0, 114.0, 138.0]:
		var far_kiosk := PixelArtFactory.load_model_instance("shop_kiosk_detailed")
		if far_kiosk != null:
			far_kiosk.name = "BgFarShopKiosk_%d" % int(kx)
			far_kiosk.position = Vector3(kx, 0.08, -17.15)
			_backdrop_root.add_child(far_kiosk)
		var fl := OmniLight3D.new()
		fl.light_color = Color("#e89a42")
		fl.light_energy = 1.45
		fl.omni_range = 7.6
		fl.light_volumetric_fog_energy = 0.0
		fl.shadow_enabled = false
		fl.position = Vector3(kx, 1.85, -15.4)
		_backdrop_root.add_child(fl)
		_spawn_clutter_prop("Clutter_MetalBench", Vector3(kx + 2.8, 0.08, -16.15), 0.0, _backdrop_root)
		_spawn_clutter_prop("Clutter_Bollard", Vector3(kx - 2.2, 0.08, -15.55), 0.0, _backdrop_root)

	var cart_specs := [
		{"x": -8.2,  "z": -16.35, "col": Color("#d94854"), "glyphs": ["RAMEN_A", "RAMEN_B"], "lbl": "NOODLE"},
		{"x": 19.8,  "z": -6.20,  "col": Color("#e89a42"), "glyphs": ["TEA_A", "RAMEN_A"],   "lbl": "BAOZI"},
		{"x": 59.5,  "z": -16.35, "col": Color("#d94854"), "glyphs": ["DRAGON_A", "NIGHT_A"], "lbl": "YAKITORI"},
		{"x": 81.5,  "z": -6.20,  "col": Color("#e89a42"), "glyphs": ["RAMEN_A", "MARKET_B"], "lbl": "NOODLE"},
		{"x": 103.5, "z": -16.35, "col": Color("#46a8ad"), "glyphs": ["TEA_A", "CYBER_A"],   "lbl": "TEA"},
		{"x": 127.5, "z": -6.20,  "col": Color("#d94854"), "glyphs": ["DRAGON_A", "RAMEN_B"], "lbl": "WOK"},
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
		{"x": -1.5,  "z": -16.85, "cols": [Color("#e89a42"), Color("#46a8ad")]},
		{"x": 34.5,  "z": -16.85, "cols": [Color("#d94854"), Color("#46a8ad"), Color("#e89a42")]},
		{"x": 69.2,  "z": -6.30,  "cols": [Color("#46a8ad"), Color("#e89a42")]},
		{"x": 96.5,  "z": -16.85, "cols": [Color("#d94854"), Color("#e89a42")]},
		{"x": 124.0, "z": -16.85, "cols": [Color("#46a8ad"), Color("#d94854"), Color("#e89a42")]},
	]
	for vi in range(vend_banks.size()):
		var vb: Dictionary = vend_banks[vi]
		_spawn_vending_bank("BgVendingBank_%d" % vi, Vector3(float(vb["x"]), 0.08, float(vb["z"])), vb["cols"] as Array, _backdrop_root)

	# Draped crimson & amber Chinatown lantern strings crisscrossing over promenade & street gaps
	var lantern_spans := [
		{"a": Vector3(-16.5, 4.85, -3.2),  "b": Vector3(-10.0, 4.95, -6.5),  "cnt": 6},
		{"a": Vector3(17.8,  5.05, -2.8),  "b": Vector3(24.8,  5.15, -15.5), "cnt": 9},
		{"a": Vector3(35.6,  5.20, -2.8),  "b": Vector3(42.5,  5.05, -15.5), "cnt": 9},
		{"a": Vector3(61.5,  5.10, -2.9),  "b": Vector3(70.5,  5.15, -15.6), "cnt": 10},
		{"a": Vector3(71.5,  4.85, -6.5),  "b": Vector3(84.5,  4.95, -15.6), "cnt": 10},
		{"a": Vector3(92.0,  5.05, -6.5),  "b": Vector3(106.0, 5.10, -15.6), "cnt": 9},
		{"a": Vector3(121.0, 5.10, -3.2),  "b": Vector3(132.5, 5.05, -15.6), "cnt": 9},
	]
	for li in range(lantern_spans.size()):
		var ls: Dictionary = lantern_spans[li]
		_spawn_lantern_string("LanternArch_%d" % li, ls["a"] as Vector3, ls["b"] as Vector3, int(ls["cnt"]), 0.78, _backdrop_root)

	for parked in [
		{"x": 20.5, "col": Color("#1d2b3b")},
		{"x": 40.5, "col": Color("#3a2229")},
		{"x": 67.5, "col": Color("#243632")},
		{"x": 94.5, "col": Color("#8f6824")},
		{"x": 127.5, "col": Color("#1b222e")},
	]:
		var pcar := _create_traffic_car_node("BgParkedCar_%d" % int(parked["x"]), Vector3(float(parked["x"]), 0.0, -14.15), 1.0, parked["col"] as Color, false, false, _backdrop_root)
		pcar.add_to_group("bg_parked_cars")

	# Soft wispy steam vents along background promenade
	for svx in [21.5, 40.0, 68.5, 85.5, 94.0, 118.0]:
		_spawn_steam_vent(Vector3(svx, 0.06, -6.45), "sewer_grate")

	# 6. Tier 2 — Varied Mid-Rise District Blocks (Z = -18.2 .. -25.0, Height = 8.6 .. 18.8m)
	# Rotates across all 5 natural PBR urban materials + pagoda eaves + skybridges + rooftop fans + water towers + Chinatown blades
	var sign_catalog := [
		{"glyphs": ["DRAGON_A", "CYBER_A"], "lbl": "CLUB",   "acc": Color("#d94854"), "bg": Color("#14090b")},
		{"glyphs": ["RAMEN_A", "NIGHT_A"],  "lbl": "RAMEN",  "acc": Color("#e89a42"), "bg": Color("#130e09")},
		{"glyphs": ["CYBER_B", "MARKET_B"], "lbl": "MED",    "acc": Color("#46a8ad"), "bg": Color("#091315")},
		{"glyphs": ["TEA_A", "DRAGON_A"],   "lbl": "TEA",    "acc": Color("#d4a24a"), "bg": Color("#12100a")},
		{"glyphs": ["NIGHT_A", "CYBER_A"],  "lbl": "GAME",   "acc": Color("#d94854"), "bg": Color("#130a10")},
	]
	var awning_colors := [Color("#6e2428"), Color("#784b1e"), Color("#1e5256"), Color("#5c441e")]

	var bx := -38.0
	var b_idx := 0
	var prev_top_y := 10.0
	while bx < 172.0:
		var bw := 8.2 + float((b_idx * 29) % 5) * 1.25
		var bh := 8.6 + float((b_idx * 43) % 7) * 1.48
		var bd := 4.8 + float(b_idx % 3) * 0.8
		var b_cz := -20.6 - float(b_idx % 2) * 0.9
		var bcx := bx + bw * 0.5
		var wmat: Material = PixelArtFactory.get_midground_material(b_idx)
		var bldg := _create_visual_box("MidRowBldg_%d" % b_idx, Vector3(bw, bh, bd), Vector3(bcx, bh * 0.5 - 0.2, b_cz), wmat, _backdrop_root)
		bldg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cap := _create_visual_box("MidRowCap_%d" % b_idx, Vector3(bw + 0.30, 0.34, bd + 0.30), Vector3(bcx, bh - 0.05, b_cz), metal_mat, _backdrop_root)
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var roof_y := bh + 0.12
		if b_idx % 3 == 0:
			# Stepped Chinatown sloped / pagoda multi-eave roof trim
			var tier_w := bw * 0.72
			var tier_h := 2.4
			var pag_tier := _create_visual_box("MidPagodaTier_%d" % b_idx, Vector3(tier_w, tier_h, bd * 0.74), Vector3(bcx, roof_y + tier_h * 0.5, b_cz), PixelArtFactory.get_midground_material(b_idx + 2), _backdrop_root)
			pag_tier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var eave_mat := StandardMaterial3D.new()
			eave_mat.albedo_color = Color("#1e2f38")
			eave_mat.roughness = 0.52
			var eave_l := _create_visual_box("MidEaveLower_%d" % b_idx, Vector3(bw + 0.95, 0.18, bd + 0.85), Vector3(bcx, roof_y + 0.04, b_cz + 0.12), eave_mat, _backdrop_root)
			eave_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var eave_u := _create_visual_box("MidEaveUpper_%d" % b_idx, Vector3(tier_w + 0.95, 0.20, bd * 0.74 + 0.85), Vector3(bcx, roof_y + tier_h + 0.06, b_cz + 0.10), eave_mat, _backdrop_root)
			eave_u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif b_idx % 2 == 0:
			var pent := _create_visual_box("MidRowPenthouse_%d" % b_idx, Vector3(bw * 0.52, 2.1, bd * 0.56), Vector3(bcx + bw * 0.1, roof_y + 0.95, b_cz), PixelArtFactory.get_midground_material(b_idx + 1), _backdrop_root)
			pent.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_spawn_rooftop_fan("MidRooftopFan_%d" % b_idx, Vector3(bcx - bw * 0.24, roof_y + 0.25, b_cz + 0.4), 0.75, _backdrop_root)
		else:
			_spawn_rooftop_fan("MidRooftopFan_%d" % b_idx, Vector3(bcx + bw * 0.22, roof_y + 0.25, b_cz + 0.3), 0.68, _backdrop_root)

		_spawn_clutter_prop("Clutter_ACUnit", Vector3(bcx - bw * 0.28, roof_y, b_cz + bd * 0.42), 0.0, _backdrop_root)
		# Vertical AC compressor stack mounted on building front shoulder
		for ac_row in range(3):
			_spawn_clutter_prop("Clutter_ACUnit", Vector3(bcx - bw * 0.36, 3.6 + float(ac_row) * 1.45, -17.85), 0.0, _backdrop_root)

		# Colored corrugated awning + Chinatown vertical & horizontal hanging shop signs
		var aw_mat := StandardMaterial3D.new()
		aw_mat.albedo_color = awning_colors[b_idx % awning_colors.size()]
		aw_mat.roughness = 0.68
		var awning := _create_visual_box("MidRowAwning_%d" % b_idx, Vector3(bw * 0.78, 0.13, 1.25), Vector3(bcx, 2.85, -17.55), aw_mat, _backdrop_root)
		awning.rotation_degrees.x = 15.0
		awning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var sc_item: Dictionary = sign_catalog[b_idx % sign_catalog.size()]
		_spawn_chinatown_sign(
			"MidSignVert_%d" % b_idx,
			sc_item["glyphs"] as Array,
			str(sc_item["lbl"]),
			Vector3(bcx + bw * 0.34, 4.9 + float(b_idx % 3) * 0.9, -17.65),
			sc_item["acc"] as Color,
			sc_item["bg"] as Color,
			true,
			_backdrop_root,
			-12.0 if (b_idx % 2 == 0) else 12.0
		)
		if b_idx % 2 == 1:
			var sc2: Dictionary = sign_catalog[(b_idx + 2) % sign_catalog.size()]
			_spawn_chinatown_sign(
				"MidSignHoriz_%d" % b_idx,
				sc2["glyphs"] as Array,
				str(sc2["lbl"]),
				Vector3(bcx - bw * 0.12, 3.65, -17.70),
				sc2["acc"] as Color,
				sc2["bg"] as Color,
				false,
				_backdrop_root,
				0.0
			)
		if b_idx % 4 == 2:
			_spawn_distant_billboard("MidHoloAd_%d" % b_idx, str(sc_item["lbl"]) + " 24H", Vector3(bcx, roof_y + 1.85, b_cz + 0.5), Vector2(4.4, 1.25), sc_item["acc"] as Color, sc_item["bg"] as Color)

		# Wide open cross-alley between buildings + industrial skybridges across every other gap!
		var gap_w := 4.4 + float(b_idx % 3) * 0.75
		var gap_cx := bx + bw + gap_w * 0.5
		var cross_floor := _create_visual_box("MidCrossFloor_%d" % b_idx, Vector3(gap_w + 0.5, 0.16, 7.6), Vector3(gap_cx, -0.08, -20.5), bg_asphalt, _backdrop_root)
		cross_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if b_idx % 2 == 0:
			var cal := OmniLight3D.new()
			cal.light_color = Color("#e89a42") if (b_idx % 4 == 0) else Color("#46a8ad")
			cal.light_energy = 1.45
			cal.omni_range = 7.5
			cal.light_volumetric_fog_energy = 0.0
			cal.shadow_enabled = false
			cal.position = Vector3(gap_cx, 3.2, -19.2)
			_backdrop_root.add_child(cal)
			var bridge_y := minf(bh, prev_top_y) - 1.8
			if bridge_y >= 6.2:
				_spawn_skybridge("MidSkybridge_%d" % b_idx, bx + bw - 0.35, bx + bw + gap_w + 0.35, bridge_y, -21.2, sc_item["acc"] as Color)

		prev_top_y = bh
		bx += bw + gap_w
		b_idx += 1

	# 7. Elevated Monorail Viaduct + Moving Transit Pods (Z = -27.2, Y = 11.4)
	_spawn_monorail_viaduct(11.4, -27.2)


func _build_background_promenade_life() -> void:
	# 1. Spawn 28 distinct animated handcrafted CraftPix pixel-art pedestrians across near promenade (Z = -5.8..-9.0) & far Chinatown sidewalk (Z = -15.8..-16.6)
	#    Cycling through CraftPix Townspeople (town_5/7/8/10/11/12) + Cyber classes so every crowd member reads clearly!
	var citizen_specs := [
		{"pos": Vector3(-8.5,  0.09, -16.05), "arch": "town_5",            "axis": "x",    "span": 3.4, "dir": 1.0,  "spd": 1.15},
		{"pos": Vector3(2.5,   0.09, -6.15),  "arch": "town_8",            "axis": "x",    "span": 3.2, "dir": -1.0, "spd": 1.18},
		{"pos": Vector3(11.5,  0.09, -6.15),  "arch": "commuter_umbrella", "axis": "x",    "span": 3.2, "dir": 1.0,  "spd": 1.25},
		{"pos": Vector3(14.5,  0.09, -15.90), "arch": "cafe_patron",       "axis": "idle", "span": 0.0, "flip": false, "warm": true},
		{"pos": Vector3(18.5,  0.09, -16.15), "arch": "town_10",           "axis": "x",    "span": 2.8, "dir": 1.0,  "spd": 1.08},
		{"pos": Vector3(19.2,  0.02, -7.80),  "arch": "street_punk",       "axis": "z",    "span": 1.7, "dir": -1.0, "spd": 1.10},
		{"pos": Vector3(22.2,  0.09, -6.22),  "arch": "town_7",            "axis": "idle", "span": 0.0, "flip": true,  "warm": true},
		{"pos": Vector3(23.3,  0.09, -6.28),  "arch": "armored_guard",     "axis": "idle", "span": 0.0, "flip": false, "warm": true},
		{"pos": Vector3(31.0,  0.09, -6.10),  "arch": "town_11",           "axis": "x",    "span": 3.8, "dir": -1.0, "spd": 1.22},
		{"pos": Vector3(35.0,  0.09, -16.10), "arch": "town_12",           "axis": "idle", "span": 0.0, "flip": false, "warm": true},
		{"pos": Vector3(38.2,  0.02, -8.30),  "arch": "scavenger_vance",   "axis": "z",    "span": 1.8, "dir": 1.0,  "spd": 1.08},
		{"pos": Vector3(40.2,  0.09, -15.95), "arch": "street_punk",       "axis": "x",    "span": 3.0, "dir": 1.0,  "spd": 1.25},
		{"pos": Vector3(57.5,  0.09, -6.10),  "arch": "commuter_umbrella", "axis": "x",    "span": 3.6, "dir": 1.0,  "spd": 1.22},
		{"pos": Vector3(60.2,  0.09, -16.15), "arch": "town_5",            "axis": "idle", "span": 0.0, "flip": false, "warm": true},
		{"pos": Vector3(64.2,  0.02, -5.85),  "arch": "cafe_patron",       "axis": "idle", "span": 0.0, "flip": false, "warm": true},
		{"pos": Vector3(66.5,  0.09, -15.90), "arch": "armored_guard",     "axis": "x",    "span": 2.8, "dir": -1.0, "spd": 1.05},
		{"pos": Vector3(68.6,  0.02, -7.60),  "arch": "town_8",            "axis": "z",    "span": 1.7, "dir": -1.0, "spd": 1.14},
		{"pos": Vector3(74.0,  0.09, -16.05), "arch": "town_10",           "axis": "x",    "span": 3.5, "dir": 1.0,  "spd": 1.16},
		{"pos": Vector3(76.5,  0.09, -6.20),  "arch": "street_punk",       "axis": "x",    "span": 3.8, "dir": -1.0, "spd": 1.30},
		{"pos": Vector3(82.0,  0.09, -6.18),  "arch": "town_7",            "axis": "idle", "span": 0.0, "flip": true,  "warm": true},
		{"pos": Vector3(84.6,  0.09, -6.05),  "arch": "armored_guard",     "axis": "idle", "span": 0.0, "flip": true,  "warm": true},
		{"pos": Vector3(85.8,  0.09, -6.12),  "arch": "town_11",           "axis": "idle", "span": 0.0, "flip": false, "warm": true},
		{"pos": Vector3(93.5,  0.02, -8.65),  "arch": "commuter_umbrella", "axis": "x",    "span": 3.2, "dir": 1.0,  "spd": 1.18},
		{"pos": Vector3(103.0, 0.09, -6.15),  "arch": "town_12",           "axis": "x",    "span": 4.2, "dir": -1.0, "spd": 1.24},
		{"pos": Vector3(104.2, 0.09, -16.10), "arch": "town_5",            "axis": "idle", "span": 0.0, "flip": false, "warm": true},
		{"pos": Vector3(114.5, 0.02, -7.85),  "arch": "cafe_patron",       "axis": "z",    "span": 1.6, "dir": 1.0,  "spd": 1.10},
		{"pos": Vector3(121.0, 0.09, -6.10),  "arch": "town_8",            "axis": "x",    "span": 3.4, "dir": -1.0, "spd": 1.22},
		{"pos": Vector3(137.5, 0.09, -15.92), "arch": "town_10",           "axis": "x",    "span": 3.2, "dir": 1.0,  "spd": 1.08},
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

	# 2. Multi-Lane Background Street Traffic (Z = -8.6 and Z = -12.2) with volumetric cone headlights & soft ground pools
	var bg_cars := [
		{"z": -8.6,  "dir": 1.0,  "speed": 6.8, "x0": -12.0, "min_x": -34.0, "max_x": 40.5,  "paint": Color("#a37524"), "cab": true},
		{"z": -8.6,  "dir": 1.0,  "speed": 7.4, "x0": 16.0,  "min_x": -34.0, "max_x": 40.5,  "paint": Color("#141a24"), "cab": false},
		{"z": -8.6,  "dir": 1.0,  "speed": 7.0, "x0": 66.0,  "min_x": 55.5,  "max_x": 162.0, "paint": Color("#a37524"), "cab": true},
		{"z": -8.6,  "dir": 1.0,  "speed": 7.8, "x0": 108.0, "min_x": 55.5,  "max_x": 162.0, "paint": Color("#1d2b3a"), "cab": false},
		{"z": -8.6,  "dir": 1.0,  "speed": 6.9, "x0": 144.0, "min_x": 55.5,  "max_x": 162.0, "paint": Color("#3c1a24"), "cab": false},
		{"z": -12.2, "dir": -1.0, "speed": 8.2, "x0": 148.0, "min_x": -38.0, "max_x": 164.0, "paint": Color("#18202b"), "cab": false},
		{"z": -12.2, "dir": -1.0, "speed": 8.6, "x0": 96.0,  "min_x": -38.0, "max_x": 164.0, "paint": Color("#a37524"), "cab": true},
		{"z": -12.2, "dir": -1.0, "speed": 8.0, "x0": 38.0,  "min_x": -38.0, "max_x": 164.0, "paint": Color("#232d27"), "cab": false},
		{"z": -12.2, "dir": -1.0, "speed": 8.4, "x0": -10.0, "min_x": -38.0, "max_x": 164.0, "paint": Color("#1c2838"), "cab": false},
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


func _spawn_monorail_viaduct(y_level: float, z_pos: float) -> void:
	var root := Node3D.new()
	root.name = "MonorailViaduct"
	_backdrop_root.add_child(root)

	var conc_mat := PixelArtFactory.get_midground_material(1)
	var metal_mat := PixelArtFactory.get_metal_material()
	var span_w := SKY_SPAN_MAX - SKY_SPAN_MIN + 20.0
	var mid_x := (SKY_SPAN_MIN + SKY_SPAN_MAX) * 0.5

	# Continuous elevated box-girder track + twin safety rails
	var girder := _create_visual_box("MonorailGirder", Vector3(span_w, 1.15, 2.10), Vector3(mid_x, y_level - 0.58, z_pos), conc_mat, root)
	girder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var deck := _create_visual_box("MonorailDeck", Vector3(span_w, 0.26, 2.45), Vector3(mid_x, y_level + 0.08, z_pos), metal_mat, root)
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f_rail := _create_visual_box("MonorailGuardFront", Vector3(span_w, 0.08, 0.08), Vector3(mid_x, y_level + 0.78, z_pos + 1.18), metal_mat, root)
	f_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var px := SKY_SPAN_MIN
	while px <= SKY_SPAN_MAX:
		var pylon := _create_visual_box("MonorailPylon_%d" % int(px), Vector3(1.15, y_level + 2.5, 1.35), Vector3(px, (y_level - 1.5) * 0.5 - 1.2, z_pos), conc_mat, root)
		pylon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cap := _create_visual_box("MonorailCap_%d" % int(px), Vector3(1.65, 0.55, 2.35), Vector3(px, y_level - 1.22, z_pos), metal_mat, root)
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		px += 24.0

	# 3 articulated passing monorail trains running in opposing directions
	var cab_win_mat := PixelArtFactory.create_recessed_window_interior_material(true, Color("#e8a84c"), 7.3)
	var hull_mat := StandardMaterial3D.new()
	hull_mat.albedo_color = Color("#1c2b3a")
	hull_mat.roughness = 0.42
	hull_mat.metallic = 0.55
	var train_head_mat := _make_emissive_mat(Color("#fff0cf"), Color("#ffd996"), 1.35)
	var train_tail_mat := _make_emissive_mat(Color("#ff3a4d"), Color("#ff2236"), 1.25)

	var train_specs := [
		{"x0": -10.0, "dir": 1.0,  "spd": 11.5, "z_off": 0.42},
		{"x0": 92.0,  "dir": 1.0,  "spd": 11.5, "z_off": 0.42},
		{"x0": 54.0,  "dir": -1.0, "spd": 13.0, "z_off": -0.42},
	]
	for ti in range(train_specs.size()):
		var ts: Dictionary = train_specs[ti]
		var dir_x := float(ts["dir"])
		var train := Node3D.new()
		train.name = "MonorailTrain_%d" % ti
		train.position = Vector3(float(ts["x0"]), y_level + 0.92, z_pos + float(ts["z_off"]))
		train.rotation_degrees.y = 0.0 if dir_x >= 0.0 else 180.0
		train.add_to_group("monorail_trains")
		root.add_child(train)

		for ci in range(3):
			var cx_off := float(ci - 1) * 4.95
			var car := _create_visual_box("CarHull_%d" % ci, Vector3(4.65, 1.38, 1.05), Vector3(cx_off, 0.0, 0.0), hull_mat, train)
			car.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var stripe := _create_visual_box("CarWindows_%d" % ci, Vector3(4.10, 0.54, 0.04), Vector3(cx_off, 0.14, 0.53), cab_win_mat, train)
			stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var back_win := _create_visual_box("CarWindowsBack_%d" % ci, Vector3(4.10, 0.54, 0.04), Vector3(cx_off, 0.14, -0.53), cab_win_mat, train)
			back_win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var nose := _create_visual_box("TrainHeadLamp", Vector3(0.10, 0.22, 0.72), Vector3(7.32, -0.15, 0.0), train_head_mat, train)
		nose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tail := _create_visual_box("TrainTailLamp", Vector3(0.10, 0.22, 0.72), Vector3(-7.32, -0.15, 0.0), train_tail_mat, train)
		tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_monorail_traffic.append({"node": train, "speed": dir_x * float(ts["spd"])})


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
