class_name DistrictBuilder
extends Node3D

## Builds the connected non-voxel 2.5D vertical slice across 3 seamless zones:
## 1. Rooftop Safehouse (X = -22 to 0, Y = 4.0) with 4 SafehousePad slots
## 2. Rainy Neon Street & Alley (X = 0 to +38, Y = 0.0) with Fixer Kael, lore, push crate/balcony, gate
## 3. Abandoned Transit Yard (X = +38 to +72, Y = 0.0) with combat encounter, drone, & Power Cell crate

signal safehouse_pad_requested(station_id: String)
signal npc_dialogue_requested(npc: Node3D)

const ENEMY_ENFORCER_SCRIPT := preload("res://src/entities/enemies/enemy_enforcer.gd")
const ENEMY_DRONE_SCRIPT := preload("res://src/entities/enemies/enemy_drone.gd")
const NPC_CONTACT_SCRIPT := preload("res://src/entities/npcs/npc_contact.gd")

var _world_root: Node3D
var _props_root: Node3D
var _entities_root: Node3D
var _backdrop_root: Node3D
var _emergency_lights: Array[OmniLight3D] = []
var _flicker_time: float = 0.0


func build_district() -> Vector3:
	PixelArtFactory.ensure_initialized()

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_emergency_lights.clear()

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

	# Spawn player on the Rooftop Safehouse deck overlooking the city
	return Vector3(-12.0, 4.05, -0.3)


func _process(delta: float) -> void:
	if _emergency_lights.is_empty():
		return
	_flicker_time += delta
	for i in range(_emergency_lights.size()):
		var light := _emergency_lights[i]
		if not is_instance_valid(light):
			continue
		var wave := sin(_flicker_time * (7.0 + float(i) * 3.1)) + 0.5 * sin(_flicker_time * 19.3 + float(i))
		light.light_energy = 1.15 if wave > -0.8 else 0.35


func _build_depth_corridor_bounds() -> void:
	# Keeps 2.5D movement cleanly inside Z = -1.65 .. +0.80
	var bounds := StaticBody3D.new()
	bounds.name = "DepthBounds"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	_world_root.add_child(bounds)

	_add_collider_box(bounds, Vector3(110.0, 16.0, 0.4), Vector3(26.0, 6.0, -1.88))
	_add_collider_box(bounds, Vector3(110.0, 16.0, 0.4), Vector3(26.0, 6.0, 1.02))
	# Outer X boundary walls
	_add_collider_box(bounds, Vector3(1.2, 16.0, 5.0), Vector3(-23.6, 6.0, -0.4))
	_add_collider_box(bounds, Vector3(1.2, 16.0, 5.0), Vector3(74.6, 6.0, -0.4))


func _build_zone_1_rooftop() -> void:
	# Rooftop Safehouse elevated deck (X = -23 to -2, top Y = 4.0)
	_create_solid_block("RooftopDeck", Vector3(21.0, 4.5, 3.4), Vector3(-12.5, 1.75, -0.4), PixelArtFactory.get_concrete_material())

	# Back penthouse shelter wall & overhead corrugated awning
	_create_visual_box("RooftopBackWall", Vector3(21.0, 3.8, 0.5), Vector3(-12.5, 5.9, -2.05), PixelArtFactory.get_brick_material())
	_create_visual_box("RooftopAwning", Vector3(14.5, 0.25, 2.5), Vector3(-14.0, 7.2, -1.1), PixelArtFactory.get_metal_material())

	# Railing posts along front/back visual edge (non-blocking)
	for rx in [-21.0, -16.0, -11.0, -6.0, -2.2]:
		_create_visual_box("RoofPost", Vector3(0.14, 0.9, 0.14), Vector3(rx, 4.45, 0.92), PixelArtFactory.get_metal_material())
	_create_visual_box("RoofRailBar", Vector3(20.5, 0.08, 0.08), Vector3(-12.2, 4.88, 0.92), PixelArtFactory.get_metal_material())

	# Ambient pilot work light on rooftop so it's readable before generator is online
	_spawn_street_lamp(Vector3(-12.0, 6.7, -0.3), Color("#6f99bf"), 0.85, 8.5, false)

	# Smooth sloped stair/catwalk ramp connecting Rooftop (X=-2.0, Y=4.0) to Street (X=+2.8, Y=0.0)
	var ramp_body := StaticBody3D.new()
	ramp_body.name = "RooftopStairRamp"
	ramp_body.collision_layer = 1
	ramp_body.collision_mask = 0
	_world_root.add_child(ramp_body)

	var wedge := ConvexPolygonShape3D.new()
	wedge.points = PackedVector3Array([
		Vector3(-2.0, 4.0, -1.8), Vector3(-2.0, 4.0, 0.9),
		Vector3(2.8,  0.0, -1.8), Vector3(2.8,  0.0, 0.9),
		Vector3(-2.0, 0.0, -1.8), Vector3(-2.0, 0.0, 0.9)
	])
	var ramp_col := CollisionShape3D.new()
	ramp_col.shape = wedge
	ramp_body.add_child(ramp_col)

	# Visual industrial stair treads along the ramp
	var steps := 12
	for i in range(steps):
		var t := float(i) / float(steps)
		var sx := lerpf(-2.0, 2.55, t)
		var sy := lerpf(3.85, 0.15, t)
		_create_visual_box("StairTread_%d" % i, Vector3(0.55, 0.32, 2.4), Vector3(sx, sy, -0.45), PixelArtFactory.get_metal_material())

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
	# Wet reflective asphalt ground (X = -2 to +75, top Y = 0.0)
	_create_solid_block("StreetAsphalt", Vector3(78.0, 1.0, 4.2), Vector3(36.5, -0.5, -0.4), PixelArtFactory.get_asphalt_material())

	# Architectural building facades behind Z = -2.1
	_create_visual_box("AlleyBuildingA", Vector3(14.0, 12.0, 2.0), Vector3(7.0, 6.0, -3.1), PixelArtFactory.get_brick_material())
	_create_visual_box("AlleyBuildingB", Vector3(16.0, 10.5, 2.0), Vector3(23.0, 5.25, -3.2), PixelArtFactory.get_concrete_material())
	_create_visual_box("FixerAwning", Vector3(5.2, 0.20, 1.9), Vector3(6.0, 3.1, -1.2), PixelArtFactory.get_metal_material())

	# Restrained neon signs (moody cyan/amber, never blinding)
	_create_neon_sign("NOODLE // 24H", Vector3(6.0, 3.65, -2.05), Vector3(2.8, 0.45, 0.10), Color("#ffae52"))
	_create_neon_sign("SECTOR 0", Vector3(17.5, 5.2, -2.15), Vector3(3.4, 0.55, 0.10), Color("#35c9d6"))
	_create_neon_sign("TRANSIT EAST", Vector3(34.5, 4.2, -2.05), Vector3(3.0, 0.45, 0.10), Color("#d64958"))

	# Streetlamps reflecting on wet asphalt
	_spawn_street_lamp(Vector3(6.0, 3.0, 0.1), Color("#ffae52"), 1.5, 8.5, true)
	_spawn_street_lamp(Vector3(16.5, 4.2, -0.2), Color("#ffae52"), 1.35, 9.0, true)
	_spawn_street_lamp(Vector3(28.5, 4.5, -0.2), Color("#6ea8cf"), 1.25, 8.5, false)

	# Fixer NPC ("Kael") under sheltered awning near X = 6
	var kael := NPC_CONTACT_SCRIPT.new()
	kael.name = "FixerKael"
	_entities_root.add_child(kael)
	kael.setup_npc("kael", "Kael", "Sector Zero Fixer", Vector3(6.0, 0.0, -0.75))
	kael.dialogue_requested.connect(func(npc: Node3D) -> void: npc_dialogue_requested.emit(npc))

	# Street Loot Crate (X = 10.2)
	var street_loot := InteractableProp.new()
	street_loot.name = "StreetLootCrate"
	_props_root.add_child(street_loot)
	street_loot.setup_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(10.2, 0.0, -1.1), {
		"title": "Alley Supply Box",
		"scrap": 14,
		"chips": 1
	})

	# Lore Terminal #1 (X = 13.0)
	var lore_1 := InteractableProp.new()
	lore_1.name = "LoreTerminal_Lockdown"
	_props_root.add_child(lore_1)
	lore_1.setup_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(13.0, 0.0, -1.2), {
		"title": "Public Kiosk #04",
		"lore_id": "lore_lockdown"
	})

	# Pushable Dumpster/Crate (X = 18.0 -> pushable to X = 21.3 to climb elevated balcony)
	var push_crate := InteractableProp.new()
	push_crate.name = "PushableCrate"
	_props_root.add_child(push_crate)
	push_crate.setup_prop(InteractableProp.PropKind.PUSH_CRATE, Vector3(18.0, 0.0, -0.35), {
		"title": "Cargo Container",
		"min_x": 14.5,
		"max_x": 21.2
	})

	# Elevated Balcony (X = 22.5..27.5, top Y = 2.60) + hidden Data Chip & Scrap Cache
	_create_solid_block("AlleyBalcony", Vector3(5.0, 0.28, 2.2), Vector3(25.0, 2.46, -0.55), PixelArtFactory.get_metal_material())
	_create_visual_box("BalconyPostL", Vector3(0.22, 2.4, 0.22), Vector3(22.7, 1.2, -1.55), PixelArtFactory.get_metal_material())
	_create_visual_box("BalconyPostR", Vector3(0.22, 2.4, 0.22), Vector3(27.3, 1.2, -1.55), PixelArtFactory.get_metal_material())

	var balcony_cache := InteractableProp.new()
	balcony_cache.name = "BalconyCache"
	_props_root.add_child(balcony_cache)
	balcony_cache.setup_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(25.8, 2.60, -0.55), {
		"title": "Hidden Rooftop Cache",
		"scrap": 18,
		"chips": 1
	})

	# Overhead bypass catwalk bridging above Security Gate (X = 28.4..35.4, top Y = 3.25)
	_create_solid_block("GateBypassCatwalk", Vector3(7.0, 0.24, 2.0), Vector3(31.9, 3.13, -0.55), PixelArtFactory.get_metal_material())
	_create_visual_box("GateFrameTop", Vector3(1.2, 4.5, 3.6), Vector3(32.0, 5.25, -0.4), PixelArtFactory.get_concrete_material())

	# Hackable Security Gate at X = 32.0 + Sweeping Searchlight
	var sec_gate := InteractableProp.new()
	sec_gate.name = "SecurityGate"
	_props_root.add_child(sec_gate)
	sec_gate.setup_prop(InteractableProp.PropKind.HACKABLE_GATE, Vector3(32.0, 0.0, 0.0), {"ram_cost": 2})

	var searchlight := InteractableProp.new()
	searchlight.name = "GateSearchlight"
	_props_root.add_child(searchlight)
	searchlight.setup_prop(InteractableProp.PropKind.SEARCHLIGHT, Vector3(30.6, 5.1, -0.8), {"ram_cost": 1})


func _build_zone_3_transit_yard() -> void:
	# Abandoned Transit Yard industrial structure (X = +38 to +74)
	_create_visual_box("DepotBackWall", Vector3(36.0, 11.5, 2.0), Vector3(56.0, 5.75, -3.2), PixelArtFactory.get_concrete_material())
	_create_visual_box("DepotRoofTruss", Vector3(36.0, 0.65, 4.5), Vector3(56.0, 9.2, -0.4), PixelArtFactory.get_metal_material())

	# Structural cover pillars along back line
	for px in [40.5, 50.0, 60.0, 70.0]:
		_create_visual_box("DepotPillar_%d" % int(px), Vector3(0.9, 9.0, 0.9), Vector3(px, 4.5, -1.9), PixelArtFactory.get_metal_material())

	# Step container & elevated Depot Catwalk (X = 46..60, top Y = 2.55)
	_create_solid_block("DepotStepCrate", Vector3(1.8, 1.35, 1.9), Vector3(44.2, 0.675, -0.55), PixelArtFactory.get_crate_material())
	_create_solid_block("DepotCatwalk", Vector3(14.0, 0.26, 2.1), Vector3(53.0, 2.42, -0.55), PixelArtFactory.get_metal_material())

	# Flickering emergency lights & main yard lamp
	_spawn_street_lamp(Vector3(41.5, 5.8, -0.2), Color("#ff8c42"), 1.25, 9.5, true, true)
	_spawn_street_lamp(Vector3(54.5, 5.8, -0.2), Color("#ffae52"), 1.3, 9.5, true, false)
	_spawn_street_lamp(Vector3(66.0, 5.2, -0.2), Color("#ff6f42"), 1.15, 8.5, false, true)

	# Combat Encounter: 2 Street Enforcers + 1 Hackable Security Drone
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

	# Loot crates, Power Cell Crate, & Lore Terminal #2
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
	var mat_far := StandardMaterial3D.new()
	mat_far.albedo_color = Color("#0c111a")
	mat_far.roughness = 0.94

	var mat_mid := StandardMaterial3D.new()
	mat_mid.albedo_color = Color("#131b27")
	mat_mid.roughness = 0.90

	var mat_fg := StandardMaterial3D.new()
	mat_fg.albedo_color = Color("#06090e")
	mat_fg.roughness = 0.95

	var mat_amber := _make_emissive_mat(Color("#c47e36"), Color("#ffae52"), 0.70)
	var mat_cyan := _make_emissive_mat(Color("#247182"), Color("#3ecbe0"), 0.60)

	# Far megastructures (Z = -21 to -10)
	var towers := [
		{"x": -34.0, "y": 14.0, "z": -19.0, "w": 16.0, "h": 54.0, "d": 5.0, "far": true,  "amber": false},
		{"x": -16.0, "y": 18.0, "z": -16.5, "w": 13.0, "h": 62.0, "d": 4.5, "far": true,  "amber": true},
		{"x": 2.0,   "y": 16.0, "z": -20.5, "w": 18.0, "h": 66.0, "d": 5.5, "far": true,  "amber": false},
		{"x": 20.0,  "y": 20.0, "z": -15.0, "w": 12.0, "h": 58.0, "d": 4.2, "far": false, "amber": true},
		{"x": 38.0,  "y": 15.0, "z": -18.5, "w": 16.0, "h": 60.0, "d": 5.0, "far": true,  "amber": false},
		{"x": 56.0,  "y": 19.0, "z": -14.5, "w": 13.0, "h": 56.0, "d": 4.5, "far": false, "amber": true},
		{"x": 76.0,  "y": 16.0, "z": -17.5, "w": 17.0, "h": 62.0, "d": 5.0, "far": true,  "amber": false},
		# Mid-ground silhouettes (Z = -8.5 to -6.0)
		{"x": -8.0,  "y": 10.0, "z": -8.0,  "w": 6.5,  "h": 34.0, "d": 2.5, "far": false, "amber": false},
		{"x": 14.0,  "y": 12.0, "z": -7.5,  "w": 7.5,  "h": 38.0, "d": 2.5, "far": false, "amber": true},
		{"x": 45.0,  "y": 11.0, "z": -8.2,  "w": 8.0,  "h": 36.0, "d": 2.5, "far": false, "amber": false},
		{"x": 68.0,  "y": 12.0, "z": -7.8,  "w": 7.0,  "h": 38.0, "d": 2.5, "far": false, "amber": true}
	]

	for i in range(towers.size()):
		var t: Dictionary = towers[i]
		var w: float = t["w"]
		var h: float = t["h"]
		var d: float = t["d"]
		var z: float = t["z"]
		var mat := mat_far if t["far"] else mat_mid
		var body := _create_visual_box("BgTower_%d" % i, Vector3(w, h, d), Vector3(t["x"], t["y"], z), mat, _backdrop_root)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var trim := mat_amber if t["amber"] else mat_cyan
		_create_visual_box("BgSlitA_%d" % i, Vector3(w * 0.48, 0.24, 0.12), Vector3(t["x"], float(t["y"]) + h * 0.22, z + d * 0.5 + 0.05), trim, _backdrop_root)
		_create_visual_box("BgSlitB_%d" % i, Vector3(w * 0.30, 0.18, 0.12), Vector3(float(t["x"]) - w * 0.16, float(t["y"]) + h * 0.10, z + d * 0.5 + 0.05), trim, _backdrop_root)

	# Foreground silhouette framing girders at Z = +3.5 (sparse, never blocking core combat)
	for fx in [-21.5, 2.8, 36.5, 71.5]:
		var fg := _create_visual_box("FgGirder_%d" % int(fx), Vector3(0.42, 26.0, 0.42), Vector3(fx, 10.0, 3.5), mat_fg, _backdrop_root)
		fg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fg_top := _create_visual_box("FgTopBeam", Vector3(110.0, 0.65, 0.50), Vector3(26.0, 12.2, 3.5), mat_fg, _backdrop_root)
	fg_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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


func _create_neon_sign(sign_name: String, pos: Vector3, sz: Vector3, col: Color) -> void:
	var mat := _make_emissive_mat(col, col, 0.90)
	var sign_mesh := _create_visual_box("Sign_" + sign_name.replace(" ", "_"), sz, pos, mat, _world_root)
	sign_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _spawn_street_lamp(pos: Vector3, col: Color, energy: float, range_m: float, shadows: bool, flicker: bool = false) -> void:
	var fixture := _create_visual_box("LampHousing", Vector3(0.45, 0.16, 0.25), pos + Vector3(0, 0.18, 0), PixelArtFactory.get_metal_material(), _world_root)
	fixture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = col
	light.light_energy = energy
	light.omni_range = range_m
	light.omni_attenuation = 1.25
	light.shadow_enabled = shadows
	light.shadow_bias = 0.08
	light.shadow_normal_bias = 1.2
	_world_root.add_child(light)
	if flicker:
		_emergency_lights.append(light)


func _make_emissive_mat(albedo: Color, emit: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.emission_enabled = true
	mat.emission = emit
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.7
	return mat
