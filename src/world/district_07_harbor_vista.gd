class_name District07HarborVista
extends RefCounted

## Builds Layers 2 & 3 of Port Sector 07 (Z = -6.0 .. -195.0):
##  1. Vast Reflective 3D Stormy Dusk Ocean Plane with animated dual-direction waves & quay surf foam
##  2. 3 High-Detail Commercial Container Vessels (2 moored with pier hawsers + 1 passing freighter)
##  3. 2 Grand Illuminated Luxury Cruise Liners (1 diagonally berthed + 1 gliding across dusk channel)
##  4. Distant Breakwater Jetty with Rotating Volumetric Lighthouse Beam
##  5. Bobbing Red/Green Channel Buoys, Far-Horizon Port Skyline & Wheeling Pixel-Art Seagull Flocks

const WATER_Y: float = -2.60
const SEAGULL_TEX_PATH: String = "res://assets/sprites/factions/d07/d07_harbor_seagull.png"


static func _add_box(parent: Node, box_name: String, sz: Vector3, pos: Vector3, mat: Material, shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = box_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node, cyl_name: String, r_top: float, r_bot: float, h: float, pos: Vector3, rot_deg: Vector3, mat: Material, segs: int = 12, shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = cyl_name
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _add_prism_bow(parent: Node, node_name: String, sz: Vector3, pos: Vector3, rot_deg: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var pm := PrismMesh.new()
	pm.size = sz
	pm.left_to_right = 0.5
	mi.mesh = pm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _make_emissive(albedo: Color, emit: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emit
	m.emission_energy_multiplier = energy
	m.roughness = 0.32
	return m


static func _make_matte(col: Color, rough: float = 0.72, metal: float = 0.24) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func _make_foam_mat(alpha: float = 0.62) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.84, 0.92, 0.96, alpha)
	m.emission_enabled = true
	m.emission = Color(0.55, 0.72, 0.80)
	m.emission_energy_multiplier = 0.16
	m.roughness = 0.42
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return m


static func _make_golden_reflection_mat(col: Color, alpha: float = 0.28) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 refl_color : source_color = vec4(1.0, 0.74, 0.34, 0.26);
void fragment() {
	float edge_x = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	float edge_y = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.75, UV.y);
	float ripple = 0.45 + 0.55 * sin(UV.x * 46.0 + TIME * 2.1 + sin(UV.y * 18.0 - TIME * 1.4) * 2.2);
	float shimmer = smoothstep(0.28, 0.88, ripple);
	ALBEDO = refl_color.rgb;
	ALPHA = refl_color.a * edge_x * edge_y * shimmer;
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("refl_color", Color(col.r, col.g, col.b, alpha))
	return sm


static func build_ocean_and_maritime_vista(
	backdrop_root: Node3D,
	mats: Dictionary,
	anim_handles: Dictionary
) -> void:
	## Main entry point: creates the vast 3D ocean, 3 commercial container ships,
	## 2 grand illuminated luxury cruise liners, breakwater lighthouse, channel buoys,
	## far-horizon port silhouettes, and wheeling pixel-art seabird flocks.
	var ocean_root := Node3D.new()
	ocean_root.name = "PortSector07_OceanVista"
	ocean_root.add_to_group("d07_harbor_ocean")
	backdrop_root.add_child(ocean_root)

	# 1. Vast Reflective 3D Stormy Dusk Ocean Plane (Z = -6.0 .. -196.0, X = -120 .. +520)
	var ocean_plane := MeshInstance3D.new()
	ocean_plane.name = "HarborOceanSurface"
	var pm := PlaneMesh.new()
	pm.size = Vector2(640.0, 190.0)
	pm.subdivide_width = 96
	pm.subdivide_depth = 48
	ocean_plane.mesh = pm
	ocean_plane.material_override = mats["ocean"] as Material
	ocean_plane.position = Vector3(200.0, WATER_Y, -101.0)
	ocean_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean_plane.add_to_group("d07_ocean_mesh")
	ocean_root.add_child(ocean_plane)

	# Sub-surface deep seabed plane so nothing ever reveals sky below horizon wave troughs
	var seabed := _add_box(ocean_root, "HarborSeabed", Vector3(660.0, 0.5, 200.0), Vector3(200.0, WATER_Y - 3.0, -102.0), _make_matte(Color("#030910"), 0.98, 0.0))
	seabed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. Commercial Container Ships (Layer 2: Z = -16.5 .. -35.0)
	var ship_1 := _spawn_cargo_container_ship(ocean_root, "CargoShip_IronHorizon", Vector3(44.0, WATER_Y, -16.2), 68.0, 11.4, 1.0, mats, anim_handles, true)
	_attach_pier_hawsers(ocean_root, "Ship1Hawsers", [
		[Vector3(16.0, 0.58, -5.55), Vector3(18.5, 3.3, -11.4)],
		[Vector3(24.0, 0.58, -5.55), Vector3(25.5, 3.1, -10.8)],
		[Vector3(64.0, 0.58, -5.55), Vector3(65.0, 3.2, -10.8)],
		[Vector3(73.0, 0.58, -5.55), Vector3(71.0, 3.4, -11.3)],
	])
	anim_handles["bobbing_ships"].append({"node": ship_1, "base_y": WATER_Y, "amp_y": 0.11, "roll_deg": 0.55, "speed": 0.62, "phase": 0.2})

	var ship_2 := _spawn_cargo_container_ship(ocean_root, "CargoShip_TitanFreight", Vector3(222.0, WATER_Y, -17.0), 76.0, 12.2, -1.0, mats, anim_handles, true)
	_attach_pier_hawsers(ocean_root, "Ship2Hawsers", [
		[Vector3(188.0, 0.58, -5.55), Vector3(191.0, 3.3, -11.6)],
		[Vector3(198.0, 0.58, -5.55), Vector3(200.0, 3.1, -11.2)],
		[Vector3(246.0, 0.58, -5.55), Vector3(245.5, 3.2, -11.2)],
		[Vector3(255.0, 0.58, -5.55), Vector3(252.5, 3.4, -11.7)],
	])
	anim_handles["bobbing_ships"].append({"node": ship_2, "base_y": WATER_Y, "amp_y": 0.13, "roll_deg": 0.62, "speed": 0.56, "phase": 1.9})

	# Third Container Ship gliding slowly along mid-channel (Z = -35.5)
	var ship_3 := _spawn_cargo_container_ship(ocean_root, "CargoShip_PacificMariner", Vector3(105.0, WATER_Y, -35.5), 62.0, 10.6, 1.0, mats, anim_handles, false)
	anim_handles["moving_vessels"].append({
		"node": ship_3, "speed": 2.4, "min_x": -95.0, "max_x": 465.0,
		"base_y": WATER_Y, "amp_y": 0.16, "roll_deg": 0.85, "bob_speed": 0.74, "phase": 3.1
	})

	# 3. Grand Illuminated Luxury Cruise Liners (Layers 2-3: Z = -56.0 & Z = -92.0)
	var cruise_1 := _spawn_luxury_cruise_liner(ocean_root, "CruiseLiner_AureliaSovereign", Vector3(132.0, WATER_Y, -56.0), 108.0, 16.5, -10.5, mats, anim_handles, true)
	anim_handles["bobbing_ships"].append({"node": cruise_1, "base_y": WATER_Y, "amp_y": 0.14, "roll_deg": 0.42, "speed": 0.48, "phase": 0.9})

	var cruise_2 := _spawn_luxury_cruise_liner(ocean_root, "CruiseLiner_CelestialDawn", Vector3(292.0, WATER_Y, -92.0), 98.0, 15.2, 4.0, mats, anim_handles, false)
	anim_handles["moving_vessels"].append({
		"node": cruise_2, "speed": -1.65, "min_x": -105.0, "max_x": 475.0,
		"base_y": WATER_Y, "amp_y": 0.16, "roll_deg": 0.48, "bob_speed": 0.44, "phase": 2.6
	})

	# 4. Distant Breakwater Jetty & Rotating Volumetric Lighthouse (X = 336, Z = -74)
	_build_breakwater_and_lighthouse(ocean_root, Vector3(336.0, WATER_Y, -74.0), mats, anim_handles)

	# 5. Bobbing Red/Green Channel Navigation Buoys across the harbor channel
	var buoy_specs := [
		{"x": -6.0,  "z": -24.0, "port": true},
		{"x": 86.0,  "z": -25.5, "port": false},
		{"x": 152.0, "z": -24.5, "port": true},
		{"x": 196.0, "z": -42.0, "port": false},
		{"x": 274.0, "z": -26.0, "port": true},
		{"x": 318.0, "z": -38.0, "port": false},
		{"x": 362.0, "z": -25.0, "port": true},
		{"x": 48.0,  "z": -46.0, "port": false},
	]
	for bi in range(buoy_specs.size()):
		var bs: Dictionary = buoy_specs[bi]
		_spawn_channel_buoy(ocean_root, "ChannelBuoy_%d" % bi, Vector3(float(bs["x"]), WATER_Y, float(bs["z"])), bool(bs["port"]), bi, anim_handles)

	# 6. Far-Horizon Port Skyline, Distant Bay Suspension Bridge & Syndicate Spire Coastal Pylons (Z = -132 .. -174)
	_build_far_harbor_skyline(ocean_root, mats, anim_handles)

	# 7. Wheeling Pixel-Art Harbor Seagulls over the water & moored cargo vessels
	_spawn_harbor_seagull_flocks(ocean_root, anim_handles)


static func _spawn_cargo_container_ship(
	parent: Node,
	ship_name: String,
	pos: Vector3,
	length_m: float,
	beam_m: float,
	facing_dir: float,
	mats: Dictionary,
	anim_handles: Dictionary,
	is_moored: bool
) -> Node3D:
	var ship := Node3D.new()
	ship.name = ship_name
	ship.position = pos
	ship.add_to_group("d07_cargo_ships")
	parent.add_child(ship)

	var red_hull := mats["ship_hull_red"] as Material
	var navy_hull := mats["ship_hull_navy"] as Material
	var white_super := mats["ship_hull_white"] as Material
	var dark_steel := _make_matte(Color("#1d2630"), 0.56, 0.58)
	var deck_gray := _make_matte(Color("#2a343d"), 0.68, 0.34)
	var container_mats: Array = mats["containers"] as Array

	var main_len := length_m * 0.78
	var bow_len := length_m * 0.22

	# Lower crimson anti-fouling hull (waterline Y=0..+2.85) + upper weathered dark-navy hull (+2.85..+6.85)
	_add_box(ship, "HullLower", Vector3(main_len, 2.95, beam_m), Vector3(-facing_dir * bow_len * 0.22, 1.35, 0.0), red_hull, false)
	_add_box(ship, "HullUpper", Vector3(main_len + 1.2, 4.10, beam_m + 0.35), Vector3(-facing_dir * bow_len * 0.18, 4.80, 0.0), navy_hull, false)
	# Crisp white waterline draft stripe & red deck coaming rim
	_add_box(ship, "PlimsollStripe", Vector3(main_len + 1.4, 0.24, beam_m + 0.42), Vector3(-facing_dir * bow_len * 0.18, 2.86, 0.0), white_super, false)
	_add_box(ship, "MainDeck", Vector3(main_len + 1.0, 0.28, beam_m + 0.2), Vector3(-facing_dir * bow_len * 0.18, 6.95, 0.0), deck_gray, false)

	# Sculpted Tapered Bow Prow & Bulbous Bow + Raised Forecastle Deck
	var bow_x := facing_dir * (main_len * 0.5 - bow_len * 0.18 + bow_len * 0.42)
	var bow_rot := Vector3(0.0, 0.0, -90.0 * facing_dir)
	_add_prism_bow(ship, "BowLower", Vector3(beam_m * 0.94, bow_len * 1.15, 2.95), Vector3(bow_x, 1.35, 0.0), Vector3(90.0, 0.0, -90.0 * facing_dir), red_hull)
	_add_prism_bow(ship, "BowUpper", Vector3(beam_m * 0.98, bow_len * 1.22, 4.35), Vector3(bow_x + facing_dir * 0.6, 4.92, 0.0), Vector3(90.0, 0.0, -90.0 * facing_dir), navy_hull)
	_add_cyl(ship, "BulbousBow", 1.35, 1.10, 4.5, Vector3(bow_x + facing_dir * (bow_len * 0.45), 0.35, 0.0), bow_rot, red_hull, 10, false)
	# Bow anchor hawsepipe & forward mast
	_add_cyl(ship, "ForeMast", 0.16, 0.24, 6.8, Vector3(bow_x - facing_dir * 1.2, 10.4, 0.0), Vector3.ZERO, white_super, 8, false)
	var fore_light := _make_emissive(Color("#fff3c2"), Color("#ffd278"), 2.4)
	_add_box(ship, "ForeMastLight", Vector3(0.35, 0.35, 0.35), Vector3(bow_x - facing_dir * 1.2, 13.9, 0.0), fore_light, false)

	# Transom Stern & Heavy Gunwale Railings along camera-facing starboard/port side
	var stern_x := -facing_dir * (main_len * 0.5 + bow_len * 0.22)
	_add_box(ship, "SternBulwark", Vector3(2.4, 1.25, beam_m + 0.38), Vector3(stern_x + facing_dir * 1.1, 7.55, 0.0), navy_hull, false)
	_add_box(ship, "RailTopNear", Vector3(main_len * 0.96, 0.14, 0.12), Vector3(-facing_dir * bow_len * 0.18, 7.85, beam_m * 0.5 + 0.10), white_super, false)
	_add_box(ship, "RailMidNear", Vector3(main_len * 0.96, 0.10, 0.10), Vector3(-facing_dir * bow_len * 0.18, 7.42, beam_m * 0.5 + 0.10), white_super, false)

	# Multi-Tier White Bridge Superstructure (near stern) with Glowing Amber Bridge Windows!
	var br_x := stern_x + facing_dir * 10.5
	_add_box(ship, "BridgeTier1", Vector3(9.8, 3.6, beam_m * 0.88), Vector3(br_x, 8.85, 0.0), white_super, false)
	_add_box(ship, "BridgeTier2", Vector3(8.2, 3.2, beam_m * 0.80), Vector3(br_x + facing_dir * 0.4, 12.20, 0.0), white_super, false)
	_add_box(ship, "BridgeTier3", Vector3(6.8, 2.8, beam_m * 0.72), Vector3(br_x + facing_dir * 0.6, 15.15, 0.0), white_super, false)
	# Wide overhanging navigation bridge wings spanning full ship beam
	_add_box(ship, "BridgeWings", Vector3(3.4, 2.1, beam_m + 2.8), Vector3(br_x + facing_dir * 1.8, 17.55, 0.0), white_super, false)

	var win_amber := _make_emissive(Color("#f0c274"), Color("#e89a38"), 1.35)
	var win_cyan := _make_emissive(Color("#7ee2f2"), Color("#3cb8d4"), 1.20)
	# Crisp cabin & navigation window rows facing camera (+Z) with dark steel mullions!
	for wy_idx in range(3):
		var wy := 8.8 + float(wy_idx) * 3.2
		var ww := 7.6 - float(wy_idx) * 1.2
		var wz := (beam_m * (0.44 - float(wy_idx) * 0.04)) + 0.08
		_add_box(ship, "BridgeWinRow_%d" % wy_idx, Vector3(ww, 0.54, 0.08), Vector3(br_x + facing_dir * float(wy_idx) * 0.25, wy, wz), win_amber if wy_idx < 2 else win_cyan, false)
		for mi in range(5):
			var mx := br_x + facing_dir * float(wy_idx) * 0.25 + lerpf(-ww * 0.42, ww * 0.42, float(mi) / 4.0)
			_add_box(ship, "BridgeMull_%d_%d" % [wy_idx, mi], Vector3(0.20, 0.60, 0.12), Vector3(mx, wy, wz + 0.02), dark_steel, false)
	# Navigation bridge wing wrap-around glass
	_add_box(ship, "NavBridgeGlass", Vector3(2.8, 0.78, 0.10), Vector3(br_x + facing_dir * 1.8, 17.75, (beam_m + 2.8) * 0.5 + 0.06), win_amber, false)

	# Port (Red) & Starboard (Green) Maritime Navigation Lights on Bridge Wings!
	var nav_red := _make_emissive(Color("#ff4444"), Color("#ff2222"), 3.2)
	var nav_green := _make_emissive(Color("#44ff88"), Color("#22e866"), 3.2)
	_add_box(ship, "NavLightNear", Vector3(0.45, 0.45, 0.45), Vector3(br_x + facing_dir * 2.2, 18.7, (beam_m + 2.6) * 0.5), nav_green if facing_dir > 0.0 else nav_red, false)
	_add_box(ship, "NavLightFar", Vector3(0.45, 0.45, 0.45), Vector3(br_x + facing_dir * 2.2, 18.7, -(beam_m + 2.6) * 0.5), nav_red if facing_dir > 0.0 else nav_green, false)

	# Radar Mast & Rotating Radar Scanner Bar on Bridge Roof
	_add_cyl(ship, "RadarMast", 0.22, 0.36, 5.2, Vector3(br_x + facing_dir * 0.8, 21.1, 0.0), Vector3.ZERO, white_super, 8, false)
	var radar_piv := Node3D.new()
	radar_piv.name = "RadarSpinner"
	radar_piv.position = Vector3(br_x + facing_dir * 0.8, 23.2, 0.0)
	ship.add_child(radar_piv)
	_add_box(radar_piv, "RadarBar", Vector3(3.4, 0.22, 0.30), Vector3.ZERO, white_super, false)
	anim_handles["radars"].append(radar_piv)
	var mast_red := _make_emissive(Color("#ff4d42"), Color("#ff2b1f"), 3.0)
	_add_box(ship, "MastBeacon", Vector3(0.36, 0.36, 0.36), Vector3(br_x + facing_dir * 0.8, 23.9, 0.0), mast_red, false)
	anim_handles["beacon_mats"].append(mast_red)

	# Signature Maritime Smokestack Funnel + Rising Heat-Haze / Exhaust Plume
	var fun_x := br_x - facing_dir * 3.4
	_add_box(ship, "FunnelBase", Vector3(3.8, 4.8, 3.2), Vector3(fun_x, 16.2, 0.0), red_hull, false)
	_add_box(ship, "FunnelBand", Vector3(3.9, 1.1, 3.3), Vector3(fun_x, 17.6, 0.0), navy_hull, false)
	_add_box(ship, "FunnelCap", Vector3(4.0, 0.9, 3.4), Vector3(fun_x, 18.8, 0.0), dark_steel, false)
	if DisplayServer.get_name() != "headless":
		var exhaust := VfxFactory.create_steam_particles("fire_smoke")
		exhaust.position = Vector3(fun_x, 19.5, 0.0)
		exhaust.scale = Vector3(1.85, 1.85, 1.85)
		ship.add_child(exhaust)

	# Dense Multi-Colored Real-PBR Shipping Container Stacks Loaded Across the Cargo Deck!
	var deck_start_x := br_x + facing_dir * 7.8
	var deck_end_x := bow_x - facing_dir * 5.2
	var span_x := absf(deck_end_x - deck_start_x)
	var bay_step := 6.6
	var bays := maxi(3, int(floor(span_x / bay_step)))
	var seed_i := int(absf(pos.x) * 3.0)
	for bi in range(bays):
		var bx := lerpf(deck_start_x, deck_end_x, (float(bi) + 0.5) / float(bays))
		# 3 rows across beam (Z) x 2..4 containers high!
		for rz in [-3.3, 0.0, 3.3]:
			var stack_h := 2 + ((seed_i + bi * 5 + int(absf(rz) * 2.0)) % 3)
			if bi == bays - 1:
				stack_h = mini(stack_h, 2) # Taper down near bow!
			for ti in range(stack_h):
				var cmat := container_mats[(seed_i + bi * 7 + ti * 3 + int(rz + 4.0)) % container_mats.size()] as Material
				var cy := 7.1 + 1.25 + float(ti) * 2.52
				_add_box(ship, "DeckCont_%d_%d_%d" % [bi, int(rz), ti], Vector3(6.1, 2.46, 2.45), Vector3(bx, cy, rz), cmat, false)

	# Warm deck floodlight pool illuminating containers & bridge
	if is_moored:
		var deck_l := OmniLight3D.new()
		deck_l.light_color = Color("#ffba68")
		deck_l.light_energy = 4.2
		deck_l.omni_range = 24.0
		deck_l.light_volumetric_fog_energy = 0.22
		deck_l.shadow_enabled = false
		deck_l.position = Vector3(br_x + facing_dir * 3.5, 16.0, beam_m * 0.5 + 2.5)
		ship.add_child(deck_l)

	# Animated White Waterline Foam Collar & Bow Wake
	var foam_mat := _make_foam_mat(0.58 if is_moored else 0.74)
	_add_box(ship, "WaterlineFoamMain", Vector3(length_m * 1.04, 0.14, beam_m + 1.85), Vector3(0.0, 0.09, 0.0), foam_mat, false)
	if not is_moored:
		_add_box(ship, "SternWakeTrail", Vector3(24.0, 0.10, beam_m * 0.82), Vector3(stern_x - facing_dir * 12.0, 0.07, 0.0), _make_foam_mat(0.36), false)

	return ship


static func _spawn_luxury_cruise_liner(
	parent: Node,
	ship_name: String,
	pos: Vector3,
	length_m: float,
	beam_m: float,
	yaw_deg: float,
	mats: Dictionary,
	anim_handles: Dictionary,
	is_berthed: bool
) -> Node3D:
	## Builds a grand multi-deck illuminated Luxury Cruise Liner with sleek curved white-and-midnight-blue
	## hull, dozens of crisp warm-gold lit cabin balcony tiers, panoramic promenade glass decks,
	## glowing turquoise upper pool deck, twin signature illuminated funnels, and shimmering
	## golden water reflection ribbons across the dark dusk ocean!
	var liner := Node3D.new()
	liner.name = ship_name
	liner.position = pos
	liner.rotation_degrees.y = yaw_deg
	liner.add_to_group("d07_cruise_liners")
	parent.add_child(liner)

	var midnight_hull := mats["ship_hull_navy"] as Material
	var crimson_boot := mats["ship_hull_red"] as Material
	var crisp_white := mats["ship_hull_white"] as Material
	var gold_trim := _make_emissive(Color("#f2cc78"), Color("#e8a43e"), 1.35)
	var warm_balcony := _make_emissive(Color("#f7cf7c"), Color("#efa03c"), 1.55)
	var soft_balcony := _make_emissive(Color("#e8c88c"), Color("#d48a34"), 1.15)
	var prom_glass := _make_emissive(Color("#fae0a0"), Color("#f0ac48"), 1.65)
	var pool_aqua := _make_emissive(Color("#6ee8f5"), Color("#34c8e2"), 1.55)
	var funnel_blue := _make_matte(Color("#122642"), 0.34, 0.45)

	var main_len := length_m * 0.78
	var bow_len := length_m * 0.22

	# 1. Sleek Lower Crimson Waterline Boot + Midnight-Blue Sweeping Hull + Tapered Curved Bow Prow
	_add_box(liner, "CruiseBoot", Vector3(main_len, 1.4, beam_m), Vector3(-bow_len * 0.20, 0.65, 0.0), crimson_boot, false)
	_add_box(liner, "CruiseHullLower", Vector3(main_len + 2.0, 5.2, beam_m + 0.5), Vector3(-bow_len * 0.16, 3.85, 0.0), midnight_hull, false)
	# Sleek curved-prow bow prism & gleaming gold hull accent stripe
	_add_prism_bow(liner, "CruiseBowBoot", Vector3(beam_m * 0.92, bow_len * 1.25, 1.4), Vector3(main_len * 0.5 + bow_len * 0.26, 0.65, 0.0), Vector3(90.0, 0.0, -90.0), crimson_boot)
	_add_prism_bow(liner, "CruiseBowHull", Vector3(beam_m * 0.96, bow_len * 1.38, 5.4), Vector3(main_len * 0.5 + bow_len * 0.30, 3.95, 0.0), Vector3(90.0, 0.0, -90.0), midnight_hull)
	_add_box(liner, "HullGoldRibbon", Vector3(main_len + 5.0, 0.32, beam_m + 0.64), Vector3(-bow_len * 0.12, 6.25, 0.0), gold_trim, false)

	# 2. Panoramic Lower Promenade Glass Deck (Y = 6.5 .. 8.8) — Continuous Warm Golden Glow!
	_add_box(liner, "PromenadeCore", Vector3(main_len - 1.5, 2.3, beam_m - 0.6), Vector3(-bow_len * 0.18, 7.65, 0.0), crisp_white, false)
	_add_box(liner, "PromenadeGlassBand", Vector3(main_len - 4.0, 1.45, beam_m - 0.35), Vector3(-bow_len * 0.18, 7.65, 0.0), prom_glass, false)
	# Crisp dark window mullions breaking promenade into realistic panoramic bay panes
	var mullion_mat := _make_matte(Color("#121a24"), 0.55, 0.50)
	var m_count := 16
	for mi in range(m_count):
		var mx := lerpf(-main_len * 0.45, main_len * 0.36, float(mi) / float(m_count - 1))
		_add_box(liner, "PromMullion_%d" % mi, Vector3(0.32, 1.55, beam_m - 0.22), Vector3(mx, 7.65, 0.0), mullion_mat, false)

	# 3. 6 Stacked Tiers of Illuminated Warm-Gold Cabin Balconies (Y = 8.9 .. 21.8)!
	var tier_specs := [
		{"y": 9.8,  "len": main_len * 0.94, "x": -bow_len * 0.18, "w": beam_m - 1.0},
		{"y": 11.9, "len": main_len * 0.90, "x": -bow_len * 0.20, "w": beam_m - 1.4},
		{"y": 14.0, "len": main_len * 0.85, "x": -bow_len * 0.22, "w": beam_m - 1.8},
		{"y": 16.1, "len": main_len * 0.78, "x": -bow_len * 0.24, "w": beam_m - 2.3},
		{"y": 18.2, "len": main_len * 0.68, "x": -bow_len * 0.26, "w": beam_m - 3.0},
		{"y": 20.3, "len": main_len * 0.54, "x": -bow_len * 0.28, "w": beam_m - 4.0},
	]
	for ti in range(tier_specs.size()):
		var ts: Dictionary = tier_specs[ti]
		var ty: float = float(ts["y"])
		var tlen: float = float(ts["len"])
		var tx: float = float(ts["x"])
		var tw: float = float(ts["w"])
		# Crisp white balcony deck slab & white superstructure core
		_add_box(liner, "DeckCore_%d" % ti, Vector3(tlen, 1.85, tw), Vector3(tx, ty, 0.0), crisp_white, false)
		_add_box(liner, "DeckBalconySlab_%d" % ti, Vector3(tlen + 1.2, 0.36, tw + 0.85), Vector3(tx, ty - 0.88, 0.0), crisp_white, false)
		# Dozens of crisp individual warm-gold lit cabin balcony bays along camera-facing side (+Z)!
		var cabins := maxi(8, int(floor(tlen / 4.2)))
		var front_z := tw * 0.5 + 0.14
		for ci in range(cabins):
			# Realistic lively pattern: ~80% warm-gold illuminated cabins, ~20% dim dark curtains
			var h := (ti * 13 + ci * 7 + int(absf(pos.x))) % 10
			if h == 2 or h == 7:
				continue
			var cx := tx + lerpf(-tlen * 0.45, tlen * 0.45, float(ci) / float(maxi(1, cabins - 1)))
			var cmat := warm_balcony if (h % 2 == 0) else soft_balcony
			_add_box(liner, "Cabin_%d_%d" % [ti, ci], Vector3(2.85, 1.02, 0.16), Vector3(cx, ty + 0.08, front_z), cmat, false)

	# 4. Forward Swept Navigation Bridge Crown + Upper Turquoise Pool Deck & Illuminated Sky-Dome Atrium!
	_add_box(liner, "CruiseBridgeWing", Vector3(6.5, 2.2, beam_m + 3.6), Vector3(main_len * 0.24, 17.5, 0.0), crisp_white, false)
	_add_box(liner, "CruiseBridgeGlass", Vector3(4.8, 0.95, beam_m + 3.72), Vector3(main_len * 0.26, 17.65, 0.0), prom_glass, false)
	# Glowing upper pool deck & glass atrium dome
	_add_box(liner, "UpperPoolGlow", Vector3(22.0, 0.45, 7.2), Vector3(-6.0, 21.55, 0.0), pool_aqua, false)
	_add_cyl(liner, "AtriumSkyDome", 4.6, 5.4, 2.6, Vector3(8.5, 22.4, 0.0), Vector3.ZERO, prom_glass, 12, false)
	# Glowing upper deck fairy-light string silhouette
	_add_box(liner, "TopDeckGoldLine", Vector3(main_len * 0.58, 0.28, beam_m - 3.6), Vector3(-bow_len * 0.28, 21.35, 0.0), gold_trim, false)

	# 5. Twin Signature Illuminated Navy-and-Gold Cruise Funnels + Masthead Floodlights
	for fi in range(2):
		var fx := -14.0 - float(fi) * 14.5
		var fun_root := Node3D.new()
		fun_root.name = "CruiseFunnel_%d" % fi
		fun_root.position = Vector3(fx, 23.6, 0.0)
		fun_root.rotation_degrees.z = 11.0
		liner.add_child(fun_root)
		_add_box(fun_root, "FunnelBody", Vector3(6.4, 5.8, 4.4), Vector3.ZERO, funnel_blue, false)
		_add_box(fun_root, "FunnelCrown", Vector3(7.4, 1.15, 4.9), Vector3(-0.3, 2.6, 0.0), crisp_white, false)
		_add_box(fun_root, "FunnelGoldGlow", Vector3(6.6, 0.72, 4.6), Vector3(0.0, 0.8, 0.0), gold_trim, false)

	# Forward & Aft Radar Masts with aviation red strobe
	_add_cyl(liner, "CruiseMast", 0.22, 0.40, 7.5, Vector3(main_len * 0.22, 22.4, 0.0), Vector3.ZERO, crisp_white, 8, false)
	var mast_beac := _make_emissive(Color("#ff584a"), Color("#ff3224"), 3.2)
	_add_box(liner, "CruiseMastBeacon", Vector3(0.55, 0.55, 0.55), Vector3(main_len * 0.22, 26.3, 0.0), mast_beac, false)
	anim_handles["beacon_mats"].append(mast_beac)

	# 6. Shimmering Golden Light Reflection Ribbons Cast Across the Dark Ocean Waves!
	var refl_gold := _make_golden_reflection_mat(Color("#ffbe5c"), 0.26)
	var refl_soft := _make_golden_reflection_mat(Color("#ff9a38"), 0.16)
	for ri in range(5):
		var rz := beam_m * 0.5 + 3.2 + float(ri) * 3.8
		var rw := length_m * (0.86 - float(ri) * 0.10)
		_add_box(liner, "GoldWaveRefl_%d" % ri, Vector3(rw, 0.06, 1.85), Vector3(-4.0, 0.08, rz), refl_gold if ri < 2 else refl_soft, false)

	# Soft warm glow light radiating over the cruise ship's own hull and water
	var c_light := OmniLight3D.new()
	c_light.light_color = Color("#ffbe62")
	c_light.light_energy = 7.5 if is_berthed else 5.2
	c_light.omni_range = 42.0
	c_light.light_volumetric_fog_energy = 0.28
	c_light.shadow_enabled = false
	c_light.position = Vector3(-4.0, 14.0, beam_m * 0.5 + 8.0)
	liner.add_child(c_light)

	# Animated White Waterline Foam Collar
	_add_box(liner, "CruiseWaterlineFoam", Vector3(length_m * 1.04, 0.14, beam_m + 2.2), Vector3(0.0, 0.09, 0.0), _make_foam_mat(0.52), false)
	return liner


static func _attach_pier_hawsers(parent: Node, group_name: String, pairs: Array) -> void:
	var rope_mat := _make_matte(Color("#2a2622"), 0.88, 0.12)
	var root := Node3D.new()
	root.name = group_name
	parent.add_child(root)
	for pi in range(pairs.size()):
		var pair: Array = pairs[pi]
		var a: Vector3 = pair[0] as Vector3
		var b: Vector3 = pair[1] as Vector3
		var segs := 6
		for si in range(segs):
			var t0 := float(si) / float(segs)
			var t1 := float(si + 1) / float(segs)
			var p0 := a.lerp(b, t0) - Vector3(0.0, sin(t0 * PI) * 0.65, 0.0)
			var p1 := a.lerp(b, t1) - Vector3(0.0, sin(t1 * PI) * 0.65, 0.0)
			var d := p1 - p0
			var l := d.length()
			if l < 0.05:
				continue
			var seg := _add_box(root, "Hawser_%d_%d" % [pi, si], Vector3(0.075, 0.075, l + 0.03), (p0 + p1) * 0.5, rope_mat, false)
			var dir := d.normalized()
			var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
			seg.basis = Basis.looking_at(dir, up)


static func _build_breakwater_and_lighthouse(parent: Node, base_pos: Vector3, mats: Dictionary, anim_handles: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "DistantBreakwaterLighthouse"
	root.position = base_pos
	root.add_to_group("d07_harbor_lighthouse")
	parent.add_child(root)

	var rock_mat := _make_matte(Color("#1d262f"), 0.92, 0.06)
	var white_tower := mats["ship_hull_white"] as Material
	var red_band := mats["ship_hull_red"] as Material
	var dark_cap := _make_matte(Color("#1a222b"), 0.55, 0.55)
	var lantern_glow := _make_emissive(Color("#fff2c4"), Color("#ffd278"), 4.2)

	# Heavy rocky breakwater jetty extending across outer harbor
	_add_box(root, "BreakwaterWall", Vector3(82.0, 4.4, 7.5), Vector3(28.0, 1.4, 0.0), rock_mat, false)
	_add_box(root, "BreakwaterFoam", Vector3(86.0, 0.14, 10.5), Vector3(28.0, 0.09, 0.0), _make_foam_mat(0.50), false)

	# Classic Red-and-White Striped Lighthouse Tower
	_add_cyl(root, "LighthouseBase", 3.4, 4.0, 3.5, Vector3(0.0, 3.8, 0.0), Vector3.ZERO, rock_mat, 12, false)
	_add_cyl(root, "TowerSeg1", 2.8, 3.3, 6.2, Vector3(0.0, 8.6, 0.0), Vector3.ZERO, white_tower, 12, false)
	_add_cyl(root, "TowerSeg2", 2.35, 2.8, 5.4, Vector3(0.0, 14.3, 0.0), Vector3.ZERO, red_band, 12, false)
	_add_cyl(root, "TowerSeg3", 1.95, 2.35, 5.4, Vector3(0.0, 19.6, 0.0), Vector3.ZERO, white_tower, 12, false)
	_add_cyl(root, "GalleryDeck", 2.65, 2.55, 0.55, Vector3(0.0, 22.5, 0.0), Vector3.ZERO, dark_cap, 12, false)
	_add_cyl(root, "LanternGlass", 1.55, 1.55, 2.4, Vector3(0.0, 23.9, 0.0), Vector3.ZERO, lantern_glow, 12, false)
	_add_cyl(root, "LanternRoof", 0.25, 1.95, 1.8, Vector3(0.0, 25.9, 0.0), Vector3.ZERO, red_band, 12, false)

	# Rotating Volumetric Lighthouse Light Beam sweeping smoothly across the dusk bay (soft radial fade, ZERO hard end-cap!)
	var beam_pivot := Node3D.new()
	beam_pivot.name = "LighthouseBeamPivot"
	beam_pivot.position = Vector3(0.0, 23.9, 0.0)
	root.add_child(beam_pivot)

	var beam_shader := Shader.new()
	beam_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 beam_color : source_color = vec4(1.0, 0.88, 0.58, 0.22);
void fragment() {
	float length_fade = pow(1.0 - clamp(UV.y, 0.0, 1.0), 1.85) * smoothstep(0.0, 0.06, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.75);
	ALBEDO = beam_color.rgb;
	ALPHA = beam_color.a * length_fade * edge_fade;
}
"""
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = beam_shader
	beam_mat.set_shader_parameter("beam_color", Color(1.0, 0.88, 0.56, 0.26))

	for side: float in [-1.0, 1.0]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.55
		cone.bottom_radius = 6.8
		cone.height = 54.0
		cone.radial_segments = 18
		cone.cap_top = false
		cone.cap_bottom = false
		var b_mi := MeshInstance3D.new()
		b_mi.name = "VolBeam_%d" % int(side)
		b_mi.mesh = cone
		b_mi.material_override = beam_mat
		b_mi.position = Vector3(side * 27.0, -1.5, 0.0)
		b_mi.rotation_degrees = Vector3(0.0, 0.0, side * 86.0)
		b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam_pivot.add_child(b_mi)

	anim_handles["lighthouse_pivots"].append(beam_pivot)


static func _spawn_channel_buoy(parent: Node, buoy_name: String, pos: Vector3, is_port_red: bool, idx: int, anim_handles: Dictionary) -> void:
	var b := Node3D.new()
	b.name = buoy_name
	b.position = pos
	b.add_to_group("d07_channel_buoys")
	parent.add_child(b)

	var col := Color("#a82c2c") if is_port_red else Color("#1e784c")
	var glow_col := Color("#ff463c") if is_port_red else Color("#3cf288")
	var body_mat := _make_matte(col, 0.55, 0.35)
	var lamp_mat := _make_emissive(glow_col.lightened(0.2), glow_col, 2.8)
	anim_handles["buoy_mats"].append(lamp_mat)

	_add_cyl(b, "FloatBase", 1.15, 1.35, 0.85, Vector3(0.0, 0.25, 0.0), Vector3.ZERO, body_mat, 10, false)
	_add_cyl(b, "Tower", 0.35, 0.72, 2.25, Vector3(0.0, 1.65, 0.0), Vector3.ZERO, body_mat, 8, false)
	_add_box(b, "BeaconLamp", Vector3(0.42, 0.42, 0.42), Vector3(0.0, 2.95, 0.0), lamp_mat, false)
	_add_cyl(b, "FoamRing", 1.65, 1.65, 0.08, Vector3(0.0, 0.08, 0.0), Vector3.ZERO, _make_foam_mat(0.45), 10, false)

	anim_handles["buoys"].append({
		"node": b,
		"base_y": pos.y,
		"phase": float(idx) * 1.15,
		"speed": 1.35 + float(idx % 3) * 0.22,
	})


static func _build_far_harbor_skyline(parent: Node, _mats: Dictionary, anim_handles: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "FarHorizonHarborSkyline"
	root.add_to_group("d07_far_skyline")
	parent.add_child(root)

	var sil_near := _make_matte(Color("#122132"), 0.94, 0.08)
	var sil_far := _make_matte(Color("#16283b"), 0.96, 0.04)
	var spire_pylon := _make_matte(Color("#15202e"), 0.74, 0.42)
	var warm_dot := _make_emissive(Color("#ffd280"), Color("#ffa23c"), 1.9)
	var red_strobe := _make_emissive(Color("#ff5248"), Color("#ff2820"), 2.4)
	anim_handles["beacon_mats"].append(red_strobe)

	# Distant coastal container port cranes & storage silos across the far bay (Z = -142 .. -168)
	for cx in range(-70, 360, 48):
		var fx := float(cx)
		var cz := -146.0 - fposmod(absf(fx) * 0.17, 14.0)
		# Far port crane silhouette
		_add_box(root, "FarCraneLegL_%d" % cx, Vector3(1.8, 34.0, 2.2), Vector3(fx - 4.0, 14.0, cz), sil_near, false)
		_add_box(root, "FarCraneLegR_%d" % cx, Vector3(1.8, 34.0, 2.2), Vector3(fx + 4.0, 14.0, cz), sil_near, false)
		_add_box(root, "FarCraneBoom_%d" % cx, Vector3(32.0, 2.1, 2.2), Vector3(fx + 5.0, 26.5, cz), sil_near, false)
		_add_box(root, "FarCraneLight_%d" % cx, Vector3(0.9, 0.9, 0.9), Vector3(fx + 4.0, 32.2, cz + 1.0), red_strobe, false)
		# Distant harbor warehouse / silo silhouette behind cranes
		_add_box(root, "FarPortCity_%d" % cx, Vector3(26.0, 22.0 + fposmod(absf(fx) * 0.41, 26.0), 8.0), Vector3(fx + 18.0, 10.0, cz - 14.0), sil_far, false)
		_add_box(root, "FarPortGlow_%d" % cx, Vector3(14.0, 0.85, 0.4), Vector3(fx + 18.0, 6.5, cz - 9.8), warm_dot, false)

	# Distant coastal suspension bay bridge towers framing west/central horizon (Z = -164)
	_add_box(root, "FarBayBridgeDeck", Vector3(360.0, 2.2, 3.6), Vector3(95.0, 18.0, -164.0), sil_far, false)
	for bx in [-20.0, 95.0, 210.0]:
		_add_box(root, "FarBridgeTower_%d" % int(bx), Vector3(3.8, 48.0, 3.6), Vector3(bx, 20.0, -164.0), sil_far, false)
		_add_box(root, "FarBridgeBeacon_%d" % int(bx), Vector3(1.1, 1.1, 1.1), Vector3(bx, 44.5, -162.0), red_strobe, false)

	# Monumental Syndicate Spire Coastal Base Pylons rising from the bay on the east end (X = 374..430, Z = -128..-146)
	var spire_gold := _make_emissive(Color("#ffd98c"), Color("#ff9c38"), 2.0)
	for si in range(3):
		var sx := 378.0 + float(si) * 22.0
		var sz := -126.0 - float(si) * 8.0
		var sh := 86.0 + float(si) * 18.0
		_add_box(root, "SpireCoastalPylon_%d" % si, Vector3(13.0, sh, 8.5), Vector3(sx, sh * 0.5 - 6.0, sz), spire_pylon, false)
		_add_box(root, "SpireCoastalStrip_%d" % si, Vector3(0.95, sh * 0.82, 0.45), Vector3(sx - 4.4, sh * 0.44, sz + 4.35), spire_gold, false)
		_add_box(root, "SpireCoastalStripR_%d" % si, Vector3(0.95, sh * 0.82, 0.45), Vector3(sx + 4.4, sh * 0.44, sz + 4.35), spire_gold, false)


static func _spawn_harbor_seagull_flocks(parent: Node, anim_handles: Dictionary) -> void:
	## Flocks of crisp pixel-art seabirds/gulls wheeling gently over the ocean & docked ships!
	var tex := PixelArtFactory.load_pack_texture(SEAGULL_TEX_PATH)
	if tex == null:
		return
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	sf.add_animation("fly")
	sf.set_animation_loop("fly", true)
	sf.set_animation_speed("fly", 6.5)
	var img := tex.get_image()
	if img == null or img.is_empty():
		return
	for fi in range(4):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(fi * 32, 0, 32, 16)
		sf.add_frame("fly", at)

	var flock_centers := [
		Vector3(24.0, 10.8, -12.5),
		Vector3(108.0, 12.2, -16.0),
		Vector3(195.0, 11.4, -14.0),
		Vector3(282.0, 13.0, -18.0),
		Vector3(352.0, 11.6, -15.0),
	]
	for fi in range(flock_centers.size()):
		var fc: Vector3 = flock_centers[fi]
		for bi in range(3):
			var gull := AnimatedSprite3D.new()
			gull.name = "HarborSeagull_%d_%d" % [fi, bi]
			gull.sprite_frames = sf
			gull.animation = "fly"
			gull.frame = (fi + bi) % 4
			gull.play("fly")
			gull.pixel_size = 0.036
			gull.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			gull.shaded = false
			gull.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			gull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			gull.modulate = Color(0.86, 0.92, 0.96, 0.92)
			gull.position = fc + Vector3(float(bi) * 2.8, float(bi) * 0.7, -float(bi) * 2.2)
			gull.add_to_group("d07_harbor_seagulls")
			parent.add_child(gull)
			anim_handles["seagulls"].append({
				"node": gull,
				"center": fc + Vector3(0.0, float(bi) * 0.65, -float(bi) * 1.8),
				"rx": 6.5 + float(bi) * 2.4,
				"rz": 3.0 + float(bi) * 1.1,
				"speed": 0.42 + float((fi + bi) % 3) * 0.11,
				"phase": float(fi) * 1.7 + float(bi) * 2.1,
			})
