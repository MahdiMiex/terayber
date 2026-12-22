class_name District07HarborVista
extends RefCounted

## Builds Layers 2, 3, 4, 5 & 6 of Port Sector 07 (Z = -5.8 .. -345.0):
##  - Layer 2-6: Vast Reflective Coastal Sunrise Ocean (Z = -5.8..-345) catching golden sun-path glints
##  - Layer 2 (Z = -12..-42): Sculpted ArrayMesh Commercial Container Freighters (moored & underway),
##    3 Sleek Motor Pleasure Yachts with V-wakes, 1 Classic Coastal Sailboat, 2 Working Harbor Tugboats
##  - Layer 3 (Z = -55..-102): 1 Grand Sculpted Non-Lego Luxury Cruise Liner (thin recessed architectural
##    promenade glass bands, delicate balconies, tender lifeboats, winged twin funnels) + 1 Tanker
##  - Layer 4 (Z = -120..-188): Monumental Bay Suspension Bridge (twin sculpted towers, catenary main
##    cables, vertical suspenders, moving car specks), Rocky Boulder Breakwater & Architectural Striped
##    Lighthouse, Far-Peninsula Oil Tanks & Port Skyline
##  - Layer 5 (Z = -195..-285): Sculpted Procedural FBM 3D Coastal Mountain Islands & Misty Headlands
##    (ZERO PrismMesh triangles!) + Backlit Sunrise Distant Megacity Skyline
##  - Layer 6 (Z = -225..-330): Layered Rose-Gold Morning Cloud Banks, Soft Volumetric Sunbeams &
##    Wheeling Pixel-Art Harbor Seagull Flocks (strictly Z <= -10.0)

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


static func _make_emissive(albedo: Color, emit: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emit
	m.emission_energy_multiplier = energy
	m.roughness = 0.34
	return m


static func _make_matte(col: Color, rough: float = 0.72, metal: float = 0.24) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func _make_marine_glass(tint: Color = Color("#132838"), subtle_warm_emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = 0.06
	m.metallic = 0.72
	if subtle_warm_emit > 0.01:
		m.emission_enabled = true
		m.emission = Color("#e8b878")
		m.emission_energy_multiplier = subtle_warm_emit
	return m


static func _make_hull_foam_collar_mat(alpha: float = 0.52) -> ShaderMaterial:
	## Soft organically feathered oval surf collar around ship waterlines (ZERO sharp polygon edges!)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
uniform vec4 foam_col : source_color = vec4(0.96, 0.94, 0.92, 0.52);
void fragment() {
	vec2 d = (UV - vec2(0.5)) * 2.0;
	float r = length(d);
	float ring = smoothstep(1.0, 0.72, r) * smoothstep(0.45, 0.80, r);
	float wave = 0.65 + 0.35 * sin(UV.x * 38.0 + TIME * 2.6 + cos(UV.y * 24.0 - TIME * 1.9));
	ALBEDO = foam_col.rgb;
	ALPHA = foam_col.a * ring * wave;
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("foam_col", Color(0.96, 0.94, 0.92, alpha))
	return sm


static func _add_oval_foam_collar(parent: Node, node_name: String, len_x: float, width_z: float, alpha: float = 0.48) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2(len_x, width_z)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = pm
	mi.material_override = _make_hull_foam_collar_mat(alpha)
	mi.position = Vector3(0.0, 0.14, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# ==============================================================================
# PROCEDURAL SCULPTED ARRAYMESH HULL & FBM MOUNTAIN BUILDERS
# ==============================================================================

static func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv_scale: float = 0.1) -> void:
	var uva := Vector2(a.x * uv_scale, a.y * uv_scale)
	var uvb := Vector2(b.x * uv_scale, b.y * uv_scale)
	var uvc := Vector2(c.x * uv_scale, c.y * uv_scale)
	var uvd := Vector2(d.x * uv_scale, d.y * uv_scale)
	st.set_uv(uva); st.add_vertex(a)
	st.set_uv(uvb); st.add_vertex(b)
	st.set_uv(uvc); st.add_vertex(c)
	st.set_uv(uva); st.add_vertex(a)
	st.set_uv(uvc); st.add_vertex(c)
	st.set_uv(uvd); st.add_vertex(d)


static func _build_lofted_hull_band(stations: Array, facing_dir: float, uv_scale: float = 0.12) -> ArrayMesh:
	## Lofts a smooth, tapered, curved maritime ship hull band from stern to flared raked bow!
	## Each station dict: {"x": float, "z_bot": float, "z_top": float, "y_bot": float, "y_top": float}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := stations.size()
	for i in range(n - 1):
		var s0: Dictionary = stations[i]
		var s1: Dictionary = stations[i + 1]
		var x0 := float(s0["x"]) * facing_dir
		var x1 := float(s1["x"]) * facing_dir
		var zb0 := float(s0["z_bot"])
		var zt0 := float(s0["z_top"])
		var zb1 := float(s1["z_bot"])
		var zt1 := float(s1["z_top"])
		var yb0 := float(s0["y_bot"])
		var yt0 := float(s0["y_top"])
		var yb1 := float(s1["y_bot"])
		var yt1 := float(s1["y_top"])

		# Camera-facing side (+Z)
		var p_b0 := Vector3(x0, yb0, zb0)
		var p_t0 := Vector3(x0, yt0, zt0)
		var p_t1 := Vector3(x1, yt1, zt1)
		var p_b1 := Vector3(x1, yb1, zb1)
		if facing_dir >= 0.0:
			_add_quad(st, p_b0, p_b1, p_t1, p_t0, uv_scale)
		else:
			_add_quad(st, p_b1, p_b0, p_t0, p_t1, uv_scale)

		# Ocean-facing far side (-Z)
		var q_b0 := Vector3(x0, yb0, -zb0)
		var q_t0 := Vector3(x0, yt0, -zt0)
		var q_t1 := Vector3(x1, yt1, -zt1)
		var q_b1 := Vector3(x1, yb1, -zb1)
		if facing_dir >= 0.0:
			_add_quad(st, q_b1, q_b0, q_t0, q_t1, uv_scale)
		else:
			_add_quad(st, q_b0, q_b1, q_t1, q_t0, uv_scale)

	# Close transom stern & bow stem end-caps cleanly if beam > 0
	var s_first: Dictionary = stations[0]
	if float(s_first["z_top"]) > 0.05 or float(s_first["z_bot"]) > 0.05:
		var xf := float(s_first["x"]) * facing_dir
		var a := Vector3(xf, float(s_first["y_bot"]), -float(s_first["z_bot"]))
		var b := Vector3(xf, float(s_first["y_bot"]), float(s_first["z_bot"]))
		var c := Vector3(xf, float(s_first["y_top"]), float(s_first["z_top"]))
		var d := Vector3(xf, float(s_first["y_top"]), -float(s_first["z_top"]))
		if facing_dir >= 0.0:
			_add_quad(st, a, b, c, d, uv_scale)
		else:
			_add_quad(st, b, a, d, c, uv_scale)

	st.generate_normals()
	return st.commit()


static func _build_lofted_deck_cap(stations: Array, facing_dir: float) -> ArrayMesh:
	## Caps the exact curved tapered top outline of a lofted hull with a weather deck mesh!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(stations.size() - 1):
		var s0: Dictionary = stations[i]
		var s1: Dictionary = stations[i + 1]
		var x0 := float(s0["x"]) * facing_dir
		var x1 := float(s1["x"]) * facing_dir
		var z0 := float(s0["z_top"])
		var z1 := float(s1["z_top"])
		var y0 := float(s0["y_top"])
		var y1 := float(s1["y_top"])
		var a := Vector3(x0, y0, z0)
		var b := Vector3(x1, y1, z1)
		var c := Vector3(x1, y1, -z1)
		var d := Vector3(x0, y0, -z0)
		if facing_dir >= 0.0:
			_add_quad(st, a, b, c, d, 0.08)
		else:
			_add_quad(st, b, a, d, c, 0.08)
	st.generate_normals()
	return st.commit()


static func _add_mesh(parent: Node, mesh_name: String, mesh: Mesh, pos: Vector3, mat: Material, shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _build_v_wake_mesh(wake_len: float, half_start_w: float, half_end_w: float) -> ArrayMesh:
	## Tapered V-shaped translucent white foam wake trailing behind underway vessels!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(0.0, 0.08, half_start_w)
	var b := Vector3(0.0, 0.08, -half_start_w)
	var c := Vector3(-wake_len, 0.06, -half_end_w)
	var d := Vector3(-wake_len, 0.06, half_end_w)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(b)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(c)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(c)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(d)
	st.generate_normals()
	return st.commit()


static func _make_v_wake_mat(alpha: float = 0.55) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
uniform vec4 wake_col : source_color = vec4(0.96, 0.94, 0.92, 0.55);
void fragment() {
	float along = 1.0 - smoothstep(0.0, 1.0, UV.x);
	float v_arms = smoothstep(0.18, 0.48, abs(UV.y - 0.5) * 2.0);
	float core_foam = (1.0 - smoothstep(0.0, 0.45, UV.x)) * 0.55;
	float ripple = 0.55 + 0.45 * sin(UV.x * 28.0 - TIME * 4.5 + abs(UV.y - 0.5) * 14.0);
	float edge_soft = smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.90, UV.y);
	ALBEDO = wake_col.rgb;
	ALPHA = wake_col.a * along * edge_soft * clamp(v_arms * ripple + core_foam, 0.0, 1.0);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("wake_col", Color(0.96, 0.94, 0.92, alpha))
	return sm


# ==============================================================================
# MAIN ENTRY POINT: LAYERS 2, 3, 4, 5 & 6
# ==============================================================================

static func build_ocean_and_maritime_vista(
	backdrop_root: Node3D,
	mats: Dictionary,
	anim_handles: Dictionary
) -> void:
	var ocean_root := Node3D.new()
	ocean_root.name = "PortSector07_OceanVista"
	ocean_root.add_to_group("d07_harbor_ocean")
	backdrop_root.add_child(ocean_root)

	# 1. Vast Reflective Coastal Sunrise Ocean Plane (Z = -5.8 .. -346.0, X = -280 .. +680)
	var ocean_plane := MeshInstance3D.new()
	ocean_plane.name = "HarborOceanSurface"
	var pm := PlaneMesh.new()
	pm.size = Vector2(960.0, 342.0)
	pm.subdivide_width = 120
	pm.subdivide_depth = 68
	ocean_plane.mesh = pm
	ocean_plane.material_override = mats["ocean"] as Material
	ocean_plane.position = Vector3(200.0, WATER_Y, -176.5)
	ocean_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean_plane.add_to_group("d07_ocean_mesh")
	ocean_root.add_child(ocean_plane)

	var seabed := _add_box(ocean_root, "HarborSeabed", Vector3(980.0, 0.6, 355.0), Vector3(200.0, WATER_Y - 3.2, -177.0), _make_matte(Color("#091926"), 0.98, 0.0))
	seabed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. LAYER 2 (Z = -12 .. -42): Sculpted Commercial Container Freighters, Pleasure Yachts, Sailboat & Tugboats!
	var ship_1 := _spawn_sculpted_cargo_ship(ocean_root, "CargoShip_IronHorizon", Vector3(48.0, WATER_Y, -18.8), 72.0, 12.0, 1.0, mats, anim_handles, true)
	_attach_pier_hawsers(ocean_root, "Ship1Hawsers", [
		[Vector3(18.0, 0.56, -5.36), Vector3(22.0, 3.6, -13.2)],
		[Vector3(26.0, 0.56, -5.36), Vector3(29.0, 3.3, -12.8)],
		[Vector3(68.0, 0.56, -5.36), Vector3(68.5, 3.4, -12.9)],
		[Vector3(76.0, 0.56, -5.36), Vector3(74.0, 3.8, -13.4)],
	])
	anim_handles["bobbing_ships"].append({"node": ship_1, "base_y": WATER_Y, "amp_y": 0.11, "roll_deg": 0.48, "speed": 0.60, "phase": 0.2})

	var ship_2 := _spawn_sculpted_cargo_ship(ocean_root, "CargoShip_TitanFreight", Vector3(228.0, WATER_Y, -19.5), 78.0, 12.6, -1.0, mats, anim_handles, true)
	_attach_pier_hawsers(ocean_root, "Ship2Hawsers", [
		[Vector3(192.0, 0.56, -5.36), Vector3(196.0, 3.6, -13.5)],
		[Vector3(202.0, 0.56, -5.36), Vector3(204.0, 3.3, -13.1)],
		[Vector3(252.0, 0.56, -5.36), Vector3(251.5, 3.4, -13.1)],
		[Vector3(262.0, 0.56, -5.36), Vector3(259.0, 3.7, -13.6)],
	])
	anim_handles["bobbing_ships"].append({"node": ship_2, "base_y": WATER_Y, "amp_y": 0.13, "roll_deg": 0.55, "speed": 0.54, "phase": 1.9})

	# Underway Container Freighter gliding across mid-channel (Z = -41.0)
	var ship_3 := _spawn_sculpted_cargo_ship(ocean_root, "CargoShip_PacificMariner", Vector3(115.0, WATER_Y, -41.0), 66.0, 11.2, 1.0, mats, anim_handles, false)
	anim_handles["moving_vessels"].append({
		"node": ship_3, "speed": 2.1, "min_x": -110.0, "max_x": 490.0,
		"base_y": WATER_Y, "amp_y": 0.15, "roll_deg": 0.72, "bob_speed": 0.70, "phase": 3.1
	})

	# Harbor Tugboats & Sleek Pleasure Yachts / Coastal Sailboat (Z = -12.5 .. -35.0)!
	var tug_1 := _spawn_harbor_tugboat(ocean_root, "HarborTug_Atlas", Vector3(92.0, WATER_Y, -13.6), 1.0, mats)
	anim_handles["bobbing_ships"].append({"node": tug_1, "base_y": WATER_Y, "amp_y": 0.16, "roll_deg": 1.4, "speed": 1.15, "phase": 0.7})

	var tug_2 := _spawn_harbor_tugboat(ocean_root, "HarborTug_Brutus", Vector3(282.0, WATER_Y, -28.0), -1.0, mats)
	anim_handles["moving_vessels"].append({
		"node": tug_2, "speed": -2.4, "min_x": -60.0, "max_x": 450.0,
		"base_y": WATER_Y, "amp_y": 0.17, "roll_deg": 1.5, "bob_speed": 1.25, "phase": 2.4
	})

	var yacht_1 := _spawn_pleasure_yacht(ocean_root, "PleasureYacht_Solstice", Vector3(132.0, WATER_Y, -24.5), 1.0, Color("#1b3f66"), mats)
	anim_handles["moving_vessels"].append({
		"node": yacht_1, "speed": 3.8, "min_x": -75.0, "max_x": 465.0,
		"base_y": WATER_Y, "amp_y": 0.14, "roll_deg": 1.2, "bob_speed": 1.32, "phase": 1.2
	})

	var yacht_2 := _spawn_pleasure_yacht(ocean_root, "PleasureYacht_Zephyr", Vector3(26.0, WATER_Y, -32.0), -1.0, Color("#1d595f"), mats)
	anim_handles["moving_vessels"].append({
		"node": yacht_2, "speed": -3.2, "min_x": -80.0, "max_x": 460.0,
		"base_y": WATER_Y, "amp_y": 0.15, "roll_deg": 1.3, "bob_speed": 1.22, "phase": 4.0
	})

	var yacht_3 := _spawn_pleasure_yacht(ocean_root, "PleasureYacht_Marina", Vector3(336.0, WATER_Y, -16.5), -1.0, Color("#7c2832"), mats)
	anim_handles["bobbing_ships"].append({"node": yacht_3, "base_y": WATER_Y, "amp_y": 0.15, "roll_deg": 1.1, "speed": 1.08, "phase": 3.3})

	var sailboat := _spawn_coastal_sailboat(ocean_root, "CoastalSailboat_MorningStar", Vector3(168.0, WATER_Y, -29.5), 1.0, mats)
	anim_handles["moving_vessels"].append({
		"node": sailboat, "speed": 1.65, "min_x": -70.0, "max_x": 460.0,
		"base_y": WATER_Y, "amp_y": 0.16, "roll_deg": 2.2, "bob_speed": 0.96, "phase": 0.5
	})

	# 3. LAYER 3 (Z = -62 .. -98): Grand Sculpted Luxury Cruise Liner + Distant Oil Tanker!
	var cruise_1 := _spawn_sculpted_luxury_cruise_liner(ocean_root, "CruiseLiner_AureliaDawn", Vector3(148.0, WATER_Y, -66.0), 124.0, 18.0, -5.0, mats, anim_handles)
	anim_handles["moving_vessels"].append({
		"node": cruise_1, "speed": 1.25, "min_x": -140.0, "max_x": 520.0,
		"base_y": WATER_Y, "amp_y": 0.14, "roll_deg": 0.38, "bob_speed": 0.44, "phase": 1.4
	})

	var tanker := _spawn_distant_bulk_tanker(ocean_root, "BulkTanker_HorizonVanguard", Vector3(295.0, WATER_Y, -96.0), 108.0, 15.5, -1.0, mats, anim_handles)
	anim_handles["moving_vessels"].append({
		"node": tanker, "speed": -1.35, "min_x": -150.0, "max_x": 530.0,
		"base_y": WATER_Y, "amp_y": 0.16, "roll_deg": 0.46, "bob_speed": 0.48, "phase": 2.8
	})

	# Bobbing Red/Green Channel Navigation Buoys across Layer 2-3 harbor channel
	var buoy_specs := [
		{"x": -4.0,  "z": -24.0, "port": true},
		{"x": 78.0,  "z": -25.5, "port": false},
		{"x": 146.0, "z": -23.5, "port": true},
		{"x": 196.0, "z": -46.0, "port": false},
		{"x": 274.0, "z": -24.0, "port": true},
		{"x": 318.0, "z": -38.0, "port": false},
		{"x": 364.0, "z": -26.0, "port": true},
		{"x": 46.0,  "z": -48.0, "port": false},
	]
	for bi in range(buoy_specs.size()):
		var bs: Dictionary = buoy_specs[bi]
		_spawn_channel_buoy(ocean_root, "ChannelBuoy_%d" % bi, Vector3(float(bs["x"]), WATER_Y, float(bs["z"])), bool(bs["port"]), bi, anim_handles)

	# 4. LAYER 4 (Z = -115 .. -188): Monumental Harbor Suspension Bridge, Rocky Breakwater Lighthouse & Far Port
	_build_layer4_suspension_bridge(ocean_root, anim_handles)
	_build_layer4_breakwater_and_lighthouse(ocean_root, Vector3(336.0, WATER_Y, -122.0), mats, anim_handles)
	_build_layer4_far_peninsula_port(ocean_root, anim_handles)

	# 5. LAYER 5 (Z = -195 .. -285): Sculpted Procedural FBM 3D Mountain Islands & Backlit Sunrise Megacity Skyline
	_build_layer5_coastal_headlands_and_skyline(ocean_root, anim_handles)

	# 6. LAYER 6 (Z = -225 .. -330): Sunlit Rose-Gold Morning Cloud Banks, Soft Sunbeams & Pixel-Art Seagulls
	_build_layer6_sunrise_clouds_and_sunbeams(ocean_root, anim_handles)
	_spawn_harbor_seagull_flocks(ocean_root, anim_handles)


# ==============================================================================
# SCULPTED LAYER 2 VESSELS: CARGO FREIGHTER, PLEASURE YACHT, SAILBOAT, TUGBOAT
# ==============================================================================

static func _spawn_sculpted_cargo_ship(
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
	## Sculpted Commercial Container Ship using smooth lofted ArrayMesh flared steel hull,
	## bulbous bow, fine architectural deck railings, angled dark-tinted panoramic bridge glass,
	## twin open radar masts, orange davit lifeboats, swept funnel & PBR container stacks!
	var ship := Node3D.new()
	ship.name = ship_name
	ship.position = pos
	ship.add_to_group("d07_cargo_ships")
	parent.add_child(ship)

	var red_hull := mats["ship_hull_red"] as Material
	var navy_hull := mats["ship_hull_navy"] as Material
	var white_super := mats["ship_hull_white"] as Material
	var dark_steel := _make_matte(Color("#202a34"), 0.52, 0.65)
	var deck_gray := _make_matte(Color("#36424c"), 0.68, 0.32)
	var bridge_glass := _make_marine_glass(Color("#122634"), 0.16)
	var orange_boat := _make_matte(Color("#e85824"), 0.42, 0.12)
	var container_mats: Array = mats["containers"] as Array

	var hl := length_m * 0.5
	var hb := beam_m * 0.5

	# Smoothly lofted lower anti-fouling red boot-top (Y = -0.6 .. +2.55m)
	var boot_stations := [
		{"x": -hl,        "z_bot": hb * 0.55, "z_top": hb * 0.72, "y_bot": -0.6, "y_top": 2.55},
		{"x": -hl * 0.80, "z_bot": hb * 0.86, "z_top": hb * 0.96, "y_bot": -0.6, "y_top": 2.55},
		{"x": -hl * 0.45, "z_bot": hb * 0.95, "z_top": hb * 1.00, "y_bot": -0.6, "y_top": 2.55},
		{"x":  hl * 0.35, "z_bot": hb * 0.95, "z_top": hb * 1.00, "y_bot": -0.6, "y_top": 2.55},
		{"x":  hl * 0.65, "z_bot": hb * 0.68, "z_top": hb * 0.80, "y_bot": -0.6, "y_top": 2.55},
		{"x":  hl * 0.86, "z_bot": hb * 0.24, "z_top": hb * 0.36, "y_bot": -0.6, "y_top": 2.65},
		{"x":  hl * 1.00, "z_bot": 0.08,      "z_top": 0.14,      "y_bot": -0.4, "y_top": 2.75},
	]
	_add_mesh(ship, "SculptedBootHull", _build_lofted_hull_band(boot_stations, facing_dir, 0.12), Vector3.ZERO, red_hull)

	# Crisp thin white Plimsoll waterline stripe (Y = 2.55 .. 2.85m)
	var plim_stations := []
	for s in boot_stations:
		plim_stations.append({"x": s["x"], "z_bot": s["z_top"], "z_top": float(s["z_top"]) + 0.04, "y_bot": s["y_top"], "y_top": float(s["y_top"]) + 0.28})
	_add_mesh(ship, "PlimsollBand", _build_lofted_hull_band(plim_stations, facing_dir, 0.15), Vector3.ZERO, white_super)

	# Smoothly lofted upper dark-navy hull with sweeping flared bow sheer (Y = 2.83 .. 6.9 -> 8.2m at prow!)
	var upper_stations := [
		{"x": -hl,        "z_bot": hb * 0.72, "z_top": hb * 0.82, "y_bot": 2.82, "y_top": 7.15},
		{"x": -hl * 0.80, "z_bot": hb * 0.96, "z_top": hb * 1.00, "y_bot": 2.82, "y_top": 6.95},
		{"x": -hl * 0.45, "z_bot": hb * 1.00, "z_top": hb * 1.02, "y_bot": 2.82, "y_top": 6.90},
		{"x":  hl * 0.35, "z_bot": hb * 1.00, "z_top": hb * 1.02, "y_bot": 2.82, "y_top": 6.90},
		{"x":  hl * 0.65, "z_bot": hb * 0.80, "z_top": hb * 0.94, "y_bot": 2.82, "y_top": 7.25},
		{"x":  hl * 0.88, "z_bot": hb * 0.38, "z_top": hb * 0.62, "y_bot": 2.90, "y_top": 7.85},
		{"x":  hl * 1.05, "z_bot": 0.14,      "z_top": 0.26,      "y_bot": 3.00, "y_top": 8.45},
	]
	_add_mesh(ship, "SculptedUpperHull", _build_lofted_hull_band(upper_stations, facing_dir, 0.11), Vector3.ZERO, navy_hull)
	_add_mesh(ship, "SculptedWeatherDeck", _build_lofted_deck_cap(upper_stations, facing_dir), Vector3.ZERO, deck_gray)

	# Sculpted Bulbous Bow & Forward Mast
	_add_cyl(ship, "BulbousBow", 1.15, 1.30, 4.4, Vector3(facing_dir * (hl * 1.01), 0.35, 0.0), Vector3(0.0, 0.0, -90.0 * facing_dir), red_hull, 12, false)
	var fore_x := facing_dir * (hl * 0.86)
	_add_cyl(ship, "ForeMast", 0.12, 0.22, 7.6, Vector3(fore_x, 11.4, 0.0), Vector3.ZERO, white_super, 8, false)
	_add_box(ship, "ForeMastCross", Vector3(0.18, 0.14, 2.8), Vector3(fore_x, 13.6, 0.0), white_super, false)
	_add_box(ship, "ForeAnchor", Vector3(0.65, 0.95, 0.22), Vector3(facing_dir * (hl * 0.80), 5.6, hb * 0.64), dark_steel, false)

	# Fine Architectural White Gunwale Railings + Stanchions along camera-facing deck edge
	var rail_len := length_m * 0.72
	_add_box(ship, "DeckRailTop", Vector3(rail_len, 0.08, 0.08), Vector3(-facing_dir * hl * 0.12, 7.85, hb * 0.98), white_super, false)
	_add_box(ship, "DeckRailMid", Vector3(rail_len, 0.06, 0.06), Vector3(-facing_dir * hl * 0.12, 7.42, hb * 0.98), white_super, false)
	for ri in range(12):
		var rx := lerpf(-hl * 0.84, hl * 0.56, float(ri) / 11.0) * facing_dir
		_add_box(ship, "RailPost_%d" % ri, Vector3(0.07, 0.95, 0.07), Vector3(rx, 7.38, hb * 0.98), white_super, false)

	# Sculpted Tiered White Bridge Superstructure (aft) with Angled Tinted Panoramic Bridge Glass!
	var br_x := -facing_dir * (hl * 0.66)
	_add_box(ship, "BridgeTier1", Vector3(9.6, 3.3, beam_m * 0.84), Vector3(br_x, 8.65, 0.0), white_super, false)
	_add_box(ship, "BridgeTier2", Vector3(8.0, 2.9, beam_m * 0.76), Vector3(br_x + facing_dir * 0.35, 11.75, 0.0), white_super, false)
	_add_box(ship, "BridgeTier3", Vector3(6.6, 2.5, beam_m * 0.68), Vector3(br_x + facing_dir * 0.55, 14.45, 0.0), white_super, false)
	# Sleek Overhanging Navigation Bridge Wings with dark tinted recessed glass band
	_add_box(ship, "BridgeWings", Vector3(3.4, 1.95, beam_m + 3.2), Vector3(br_x + facing_dir * 1.85, 16.65, 0.0), white_super, false)
	_add_box(ship, "BridgeWingGlass", Vector3(2.8, 0.72, beam_m + 3.32), Vector3(br_x + facing_dir * 2.05, 16.82, 0.0), bridge_glass, false)

	# Thin architectural recessed cabin window strips on bridge tiers (NO giant glowing squares!)
	for wy_idx in range(3):
		var wy := 8.85 + float(wy_idx) * 2.95
		var ww := 6.8 - float(wy_idx) * 1.1
		var wz := beam_m * (0.42 - float(wy_idx) * 0.04) + 0.06
		_add_box(ship, "BridgeWinStrip_%d" % wy_idx, Vector3(ww, 0.36, 0.08), Vector3(br_x + facing_dir * float(wy_idx) * 0.22, wy, wz), bridge_glass, false)
		for mi in range(6):
			var mx := br_x + facing_dir * float(wy_idx) * 0.22 + lerpf(-ww * 0.44, ww * 0.44, float(mi) / 5.0)
			_add_box(ship, "BridgeMull_%d_%d" % [wy_idx, mi], Vector3(0.14, 0.42, 0.11), Vector3(mx, wy, wz + 0.02), white_super, false)

	# Orange Enclosed Lifeboats mounted in steel davits on camera-facing flank of superstructure!
	for lb_i in range(2):
		var lbx := br_x + facing_dir * (float(lb_i) * 3.4 - 1.5)
		_add_cyl(ship, "LifeboatHull_%d" % lb_i, 0.62, 0.62, 2.8, Vector3(lbx, 8.95, beam_m * 0.48), Vector3(0.0, 0.0, 90.0), orange_boat, 10, false)
		_add_box(ship, "LifeboatDavitL_%d" % lb_i, Vector3(0.14, 1.4, 0.85), Vector3(lbx - 1.1, 9.1, beam_m * 0.45), white_super, false)
		_add_box(ship, "LifeboatDavitR_%d" % lb_i, Vector3(0.14, 1.4, 0.85), Vector3(lbx + 1.1, 9.1, beam_m * 0.45), white_super, false)

	# Port/Starboard Nav Lights + Lattice Radar Mast + Rotating Radar Scanner
	var nav_red := _make_emissive(Color("#ff4444"), Color("#ff2222"), 2.6)
	var nav_green := _make_emissive(Color("#44ff88"), Color("#22e866"), 2.6)
	_add_box(ship, "NavLightNear", Vector3(0.38, 0.38, 0.38), Vector3(br_x + facing_dir * 2.2, 17.75, (beam_m + 3.0) * 0.5), nav_green if facing_dir > 0.0 else nav_red, false)
	_add_box(ship, "NavLightFar", Vector3(0.38, 0.38, 0.38), Vector3(br_x + facing_dir * 2.2, 17.75, -(beam_m + 3.0) * 0.5), nav_red if facing_dir > 0.0 else nav_green, false)

	_add_cyl(ship, "RadarMast", 0.16, 0.32, 6.2, Vector3(br_x + facing_dir * 0.9, 20.6, 0.0), Vector3.ZERO, white_super, 8, false)
	_add_box(ship, "MastYardarm", Vector3(0.16, 0.14, 4.4), Vector3(br_x + facing_dir * 0.9, 21.8, 0.0), white_super, false)
	var radar_piv := Node3D.new()
	radar_piv.name = "RadarSpinner"
	radar_piv.position = Vector3(br_x + facing_dir * 0.9, 23.0, 0.0)
	ship.add_child(radar_piv)
	_add_box(radar_piv, "RadarBar", Vector3(3.4, 0.20, 0.26), Vector3.ZERO, white_super, false)
	anim_handles["radars"].append(radar_piv)
	var mast_red := _make_emissive(Color("#ff4d42"), Color("#ff2b1f"), 2.8)
	_add_box(ship, "MastBeacon", Vector3(0.32, 0.32, 0.32), Vector3(br_x + facing_dir * 0.9, 23.9, 0.0), mast_red, false)
	anim_handles["beacon_mats"].append(mast_red)

	# Swept Maritime Smokestack Funnel with Airline-Style Livery Band & Soft Exhaust Haze
	var fun_root := Node3D.new()
	fun_root.name = "SweptFunnel"
	fun_root.position = Vector3(br_x - facing_dir * 3.8, 15.8, 0.0)
	fun_root.rotation_degrees.z = 9.0 * facing_dir
	ship.add_child(fun_root)
	_add_cyl(fun_root, "FunnelCasing", 1.55, 2.05, 5.2, Vector3.ZERO, Vector3.ZERO, red_hull, 12, false)
	_add_cyl(fun_root, "FunnelStripe", 1.72, 1.82, 1.05, Vector3(0.0, 0.85, 0.0), Vector3.ZERO, white_super, 12, false)
	_add_cyl(fun_root, "FunnelTop", 1.48, 1.58, 0.95, Vector3(0.0, 2.85, 0.0), Vector3.ZERO, dark_steel, 12, false)
	if DisplayServer.get_name() != "headless":
		var exhaust := VfxFactory.create_steam_particles("fire_smoke")
		exhaust.position = Vector3(br_x - facing_dir * 4.2, 19.2, 0.0)
		exhaust.scale = Vector3(1.55, 1.55, 1.55)
		ship.add_child(exhaust)

	# Midship Deck Cargo Crane Pedestal + Multi-Colored Real-PBR Cargo Container Stacks!
	var deck_start_x := br_x + facing_dir * 8.4
	var deck_end_x := facing_dir * (hl * 0.72)
	var span_x := absf(deck_end_x - deck_start_x)
	var bays := maxi(4, int(floor(span_x / 6.5)))
	var seed_i := int(absf(pos.x) * 3.0)
	for bi in range(bays):
		var bx := lerpf(deck_start_x, deck_end_x, (float(bi) + 0.5) / float(bays))
		for rz in [-3.4, 0.0, 3.4]:
			var stack_h := 2 + ((seed_i + bi * 5 + int(absf(rz) * 2.0)) % 3)
			if bi == bays - 1:
				stack_h = mini(stack_h, 2)
			for ti in range(stack_h):
				var cmat := container_mats[(seed_i + bi * 7 + ti * 3 + int(rz + 4.0)) % container_mats.size()] as Material
				var cy := 7.05 + 1.25 + float(ti) * 2.52
				_add_box(ship, "DeckCont_%d_%d_%d" % [bi, int(rz), ti], Vector3(6.0, 2.46, 2.42), Vector3(bx, cy, rz), cmat, false)

	# Shipboard Deck Crane between mid bays
	var dcrane_x := lerpf(deck_start_x, deck_end_x, 0.50)
	_add_cyl(ship, "DeckCranePed", 0.55, 0.72, 7.5, Vector3(dcrane_x, 10.6, 0.0), Vector3.ZERO, mats["crane_yellow"] as Material, 8, false)
	var dc_jib := _add_box(ship, "DeckCraneJib", Vector3(11.5, 0.52, 0.52), Vector3(dcrane_x + facing_dir * 4.8, 16.5, 0.0), mats["crane_yellow"] as Material, false)
	dc_jib.rotation_degrees.z = 26.0 * facing_dir

	# Soft feathered oval waterline surf collar & underway V-wake (ZERO hard straight edges!)
	_add_oval_foam_collar(ship, "WaterlineFoam", length_m * 1.08, beam_m + 3.4, 0.46)
	if not is_moored:
		var wake := _add_mesh(ship, "SternVWake", _build_v_wake_mesh(34.0, hb * 0.82, hb * 1.85), Vector3(-facing_dir * hl, 0.12, 0.0), _make_v_wake_mat(0.50))
		if facing_dir < 0.0:
			wake.scale.x = -1.0
	return ship


static func _spawn_pleasure_yacht(parent: Node, node_name: String, pos: Vector3, facing_dir: float, accent_col: Color, mats: Dictionary) -> Node3D:
	## Sleek sculpted white fiberglass motor pleasure yacht with tapered ArrayMesh hull,
	## dark wrap-around cockpit windshield, radar arch, flybridge rails & crisp V-wake!
	var yacht := Node3D.new()
	yacht.name = node_name
	yacht.position = pos
	yacht.add_to_group("d07_pleasure_vessels")
	parent.add_child(yacht)

	var white_fg := mats["ship_hull_white"] as Material
	var stripe_mat := _make_matte(accent_col, 0.24, 0.30)
	var teak_mat := _make_matte(Color("#8c6239"), 0.74, 0.06)
	var dark_glass := _make_marine_glass(Color("#10202e"), 0.06)
	var chrome_mat := _make_matte(Color("#dce4ec"), 0.16, 0.90)

	# Sleek 15m tapered fiberglass ArrayMesh hull
	var stations := [
		{"x": -7.5, "z_bot": 1.65, "z_top": 1.95, "y_bot": -0.35, "y_top": 1.25},
		{"x": -3.5, "z_bot": 1.85, "z_top": 2.25, "y_bot": -0.35, "y_top": 1.45},
		{"x":  1.5, "z_bot": 1.55, "z_top": 2.05, "y_bot": -0.35, "y_top": 1.70},
		{"x":  5.2, "z_bot": 0.72, "z_top": 1.15, "y_bot": -0.25, "y_top": 2.00},
		{"x":  8.2, "z_bot": 0.06, "z_top": 0.14, "y_bot":  0.05, "y_top": 2.25},
	]
	_add_mesh(yacht, "YachtHull", _build_lofted_hull_band(stations, facing_dir, 0.20), Vector3.ZERO, white_fg)
	_add_mesh(yacht, "YachtDeck", _build_lofted_deck_cap(stations, facing_dir), Vector3.ZERO, teak_mat)

	# Sporty hull accent stripe + aft swim platform
	var stripe_st := [
		{"x": -7.4, "z_bot": 1.90, "z_top": 1.98, "y_bot": 0.78, "y_top": 1.08},
		{"x": -3.5, "z_bot": 2.18, "z_top": 2.28, "y_bot": 0.85, "y_top": 1.18},
		{"x":  1.5, "z_bot": 1.95, "z_top": 2.08, "y_bot": 0.98, "y_top": 1.32},
		{"x":  5.2, "z_bot": 1.04, "z_top": 1.18, "y_bot": 1.18, "y_top": 1.52},
		{"x":  7.9, "z_bot": 0.14, "z_top": 0.18, "y_bot": 1.45, "y_top": 1.75},
	]
	_add_mesh(yacht, "YachtStripe", _build_lofted_hull_band(stripe_st, facing_dir, 0.20), Vector3.ZERO, stripe_mat)
	_add_box(yacht, "SwimPlatform", Vector3(1.1, 0.18, 3.2), Vector3(-facing_dir * 7.8, 0.45, 0.0), teak_mat, false)

	# Sleek Cabin Superstructure + Swept Dark Wrap-Around Cockpit Windshield
	_add_box(yacht, "CabinMain", Vector3(6.4, 1.35, 3.25), Vector3(-facing_dir * 1.4, 2.25, 0.0), white_fg, false)
	var wind := _add_box(yacht, "Windshield", Vector3(2.2, 0.95, 3.05), Vector3(facing_dir * 2.2, 2.38, 0.0), dark_glass, false)
	wind.rotation_degrees.z = -34.0 * facing_dir
	_add_box(yacht, "SideCabinGlass", Vector3(5.2, 0.52, 3.36), Vector3(-facing_dir * 1.4, 2.38, 0.0), dark_glass, false)

	# Flybridge Upper Lounge, Sculpted Swept Radar Arch & Slim Stainless Railings
	_add_box(yacht, "FlybridgeDeck", Vector3(4.6, 0.22, 2.75), Vector3(-facing_dir * 2.0, 3.05, 0.0), white_fg, false)
	var arch := _add_box(yacht, "RadarArch", Vector3(0.45, 1.85, 2.70), Vector3(-facing_dir * 1.5, 3.95, 0.0), white_fg, false)
	arch.rotation_degrees.z = 22.0 * facing_dir
	_add_box(yacht, "RadarDome", Vector3(0.65, 0.28, 0.65), Vector3(-facing_dir * 1.2, 4.92, 0.0), white_fg, false)
	_add_box(yacht, "BowRailNear", Vector3(5.4, 0.05, 0.05), Vector3(facing_dir * 4.2, 2.35, 1.15), chrome_mat, false)
	_add_box(yacht, "BowRailFar", Vector3(5.4, 0.05, 0.05), Vector3(facing_dir * 4.2, 2.35, -1.15), chrome_mat, false)

	# Crisp Translucent V-Shaped White Foam Wake!
	var wake := _add_mesh(yacht, "YachtVWake", _build_v_wake_mesh(18.0, 1.55, 4.4), Vector3(-facing_dir * 7.6, 0.04, 0.0), _make_v_wake_mat(0.62))
	if facing_dir < 0.0:
		wake.scale.x = -1.0
	return yacht


static func _spawn_coastal_sailboat(parent: Node, node_name: String, pos: Vector3, facing_dir: float, mats: Dictionary) -> Node3D:
	## Classic Coastal Sailboat with lofted white & teak hull, tall mast, horizontal boom,
	## taut wire rigging & sculpted gently billowing sunlit white mainsail + foresail jib!
	var boat := Node3D.new()
	boat.name = node_name
	boat.position = pos
	boat.add_to_group("d07_pleasure_vessels")
	parent.add_child(boat)

	var white_fg := mats["ship_hull_white"] as Material
	var teak_mat := _make_matte(Color("#8c6239"), 0.74, 0.06)
	var mast_mat := _make_matte(Color("#cfd8e0"), 0.26, 0.85)
	var sail_mat := StandardMaterial3D.new()
	sail_mat.albedo_color = Color("#fff4e4")
	sail_mat.roughness = 0.72
	sail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	sail_mat.emission_enabled = true
	sail_mat.emission = Color("#ffd4a4")
	sail_mat.emission_energy_multiplier = 0.14

	var stations := [
		{"x": -5.6, "z_bot": 0.68, "z_top": 1.15, "y_bot": -0.35, "y_top": 1.15},
		{"x": -1.5, "z_bot": 1.12, "z_top": 1.65, "y_bot": -0.40, "y_top": 1.25},
		{"x":  2.8, "z_bot": 0.78, "z_top": 1.22, "y_bot": -0.30, "y_top": 1.48},
		{"x":  6.2, "z_bot": 0.05, "z_top": 0.12, "y_bot":  0.00, "y_top": 1.75},
	]
	_add_mesh(boat, "SailHull", _build_lofted_hull_band(stations, facing_dir, 0.22), Vector3.ZERO, white_fg)
	_add_mesh(boat, "SailDeck", _build_lofted_deck_cap(stations, facing_dir), Vector3.ZERO, teak_mat)
	_add_box(boat, "CabinTrunk", Vector3(3.6, 0.65, 1.85), Vector3(-facing_dir * 0.5, 1.55, 0.0), white_fg, false)

	# Tall Aluminum Mast, Horizontal Boom & Taut Stays
	_add_cyl(boat, "MainMast", 0.09, 0.14, 13.5, Vector3(facing_dir * 0.6, 8.1, 0.0), Vector3.ZERO, mast_mat, 8, false)
	_add_cyl(boat, "MainBoom", 0.07, 0.07, 5.2, Vector3(-facing_dir * 2.0, 2.7, 0.0), Vector3(0.0, 0.0, 90.0), mast_mat, 8, false)
	# Forestay & backstay
	var p_top := Vector3(facing_dir * 0.6, 14.5, 0.0)
	var p_bow := Vector3(facing_dir * 6.0, 1.75, 0.0)
	var d_fs := p_bow - p_top
	var fs := _add_box(boat, "Forestay", Vector3(0.03, 0.03, d_fs.length()), (p_top + p_bow) * 0.5, mast_mat, false)
	fs.basis = Basis.looking_at(d_fs.normalized(), Vector3.UP)

	# Sculpted Billowing Curved Mainsail & Jib (ArrayMesh with smooth wind belly!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 6
	for si in range(segs):
		var t0 := float(si) / float(segs)
		var t1 := float(si + 1) / float(segs)
		var y0 := lerpf(2.8, 14.3, t0)
		var y1 := lerpf(2.8, 14.3, t1)
		var aft0 := lerpf(-4.5, 0.55, t0) * facing_dir
		var aft1 := lerpf(-4.5, 0.55, t1) * facing_dir
		var belly0 := sin(t0 * PI) * 0.72
		var belly1 := sin(t1 * PI) * 0.72
		var mx := facing_dir * 0.55
		# Mainsail curved strip
		_add_quad(st, Vector3(mx, y0, 0.0), Vector3(aft0, y0, belly0), Vector3(aft1, y1, belly1), Vector3(mx, y1, 0.0), 0.15)
		# Foresail Jib curved strip
		var jb_y0 := lerpf(1.9, 13.8, t0)
		var jb_y1 := lerpf(1.9, 13.8, t1)
		var jb_x0 := lerpf(5.8, 0.75, t0) * facing_dir
		var jb_x1 := lerpf(5.8, 0.75, t1) * facing_dir
		var j_b0 := sin(t0 * PI) * 0.55
		var j_b1 := sin(t1 * PI) * 0.55
		_add_quad(st, Vector3(facing_dir * 0.75, jb_y0, 0.0), Vector3(jb_x0, jb_y0, j_b0), Vector3(jb_x1, jb_y1, j_b1), Vector3(facing_dir * 0.75, jb_y1, 0.0), 0.15)
	st.generate_normals()
	_add_mesh(boat, "BillowingSails", st.commit(), Vector3.ZERO, sail_mat)

	var wake := _add_mesh(boat, "SailWake", _build_v_wake_mesh(12.0, 0.95, 2.6), Vector3(-facing_dir * 5.6, 0.04, 0.0), _make_v_wake_mat(0.45))
	if facing_dir < 0.0:
		wake.scale.x = -1.0
	return boat


static func _spawn_harbor_tugboat(parent: Node, node_name: String, pos: Vector3, facing_dir: float, mats: Dictionary) -> Node3D:
	## Stocky working red-and-black harbor tugboat with lofted wide-beam hull, row of rubber tire
	## fenders along gunwale, white wheelhouse with wrap-around dark glass & twin exhaust stacks!
	var tug := Node3D.new()
	tug.name = node_name
	tug.position = pos
	tug.add_to_group("d07_tugboats")
	parent.add_child(tug)

	var red_mat := mats["ship_hull_red"] as Material
	var black_mat := _make_matte(Color("#191e24"), 0.64, 0.42)
	var white_mat := mats["ship_hull_white"] as Material
	var deck_mat := _make_matte(Color("#364642"), 0.74, 0.25)
	var glass_mat := _make_marine_glass(Color("#112430"), 0.18)
	var rubber_mat := _make_matte(Color("#111316"), 0.88, 0.06)

	var stations := [
		{"x": -6.2, "z_bot": 1.95, "z_top": 2.35, "y_bot": -0.40, "y_top": 1.75},
		{"x": -2.0, "z_bot": 2.35, "z_top": 2.75, "y_bot": -0.45, "y_top": 1.85},
		{"x":  2.5, "z_bot": 2.15, "z_top": 2.60, "y_bot": -0.40, "y_top": 2.15},
		{"x":  5.6, "z_bot": 1.15, "z_top": 1.65, "y_bot": -0.30, "y_top": 2.55},
		{"x":  7.0, "z_bot": 0.22, "z_top": 0.48, "y_bot": -0.15, "y_top": 2.75},
	]
	_add_mesh(tug, "TugHull", _build_lofted_hull_band(stations, facing_dir, 0.20), Vector3.ZERO, red_mat)
	_add_mesh(tug, "TugDeck", _build_lofted_deck_cap(stations, facing_dir), Vector3.ZERO, deck_mat)
	# Heavy black push-bow bumper & row of cylindrical rubber tire fenders along hull side!
	_add_cyl(tug, "PushBowFender", 0.52, 0.56, 2.35, Vector3(facing_dir * 6.95, 1.75, 0.0), Vector3.ZERO, rubber_mat, 10, false)
	for fi in range(6):
		var fx := lerpf(-4.8, 3.8, float(fi) / 5.0) * facing_dir
		_add_cyl(tug, "SideTire_%d" % fi, 0.34, 0.34, 0.26, Vector3(fx, 1.32, 2.72), Vector3(90.0, 0.0, 0.0), rubber_mat, 10, false)

	# Deckhouse, Elevated Wheelhouse with Wrap-Around Glass, Twin Angled Exhaust Stacks & Mast
	_add_box(tug, "Deckhouse", Vector3(5.6, 2.1, 3.6), Vector3(-facing_dir * 0.4, 2.95, 0.0), white_mat, false)
	_add_box(tug, "Wheelhouse", Vector3(3.4, 1.85, 2.9), Vector3(facing_dir * 0.8, 4.85, 0.0), white_mat, false)
	_add_box(tug, "WheelhouseGlass", Vector3(3.52, 0.72, 3.02), Vector3(facing_dir * 0.85, 5.02, 0.0), glass_mat, false)
	_add_box(tug, "WheelhouseVisor", Vector3(3.8, 0.16, 3.25), Vector3(facing_dir * 0.9, 5.82, 0.0), red_mat, false)
	for sz: float in [-0.85, 0.85]:
		_add_cyl(tug, "TugStack_%d" % int(sz * 100), 0.28, 0.34, 2.8, Vector3(-facing_dir * 1.9, 5.1, sz), Vector3(0.0, 0.0, 10.0 * facing_dir), black_mat, 8, false)
	_add_cyl(tug, "TugMast", 0.08, 0.12, 3.6, Vector3(facing_dir * 0.6, 7.6, 0.0), Vector3.ZERO, white_mat, 8, false)
	# Aft towing winch & coiled orange hawser
	_add_cyl(tug, "TowWinch", 0.45, 0.45, 1.4, Vector3(-facing_dir * 4.2, 2.35, 0.0), Vector3(90.0, 0.0, 0.0), _make_matte(Color("#e27824"), 0.62, 0.20), 10, false)

	var wake := _add_mesh(tug, "TugWake", _build_v_wake_mesh(16.0, 2.1, 4.8), Vector3(-facing_dir * 6.3, 0.05, 0.0), _make_v_wake_mat(0.58))
	if facing_dir < 0.0:
		wake.scale.x = -1.0
	return tug


# ==============================================================================
# SCULPTED LAYER 3 VESSELS: NON-LEGO LUXURY CRUISE LINER & BULK TANKER
# ==============================================================================

static func _spawn_sculpted_luxury_cruise_liner(
	parent: Node,
	ship_name: String,
	pos: Vector3,
	length_m: float,
	beam_m: float,
	yaw_deg: float,
	mats: Dictionary,
	anim_handles: Dictionary
) -> Node3D:
	## Grand Sculpted Luxury Cruise Liner (STRICTLY ZERO giant glowing yellow Lego blocks!):
	## - Sleek 124m lofted ArrayMesh hull with gracefully raked curved white bow, midnight-navy
	##   waterline hull stripe, champagne sheer accent & terraced stern
	## - Thin refined recessed architectural dark-tinted glass promenade bands & delicate balcony dividers
	## - Row of 8 orange-and-white lifeboat tenders in white davits
	## - Sculpted curved observation dome, turquoise pool deck, twin swept winged funnels & V-wake!
	var liner := Node3D.new()
	liner.name = ship_name
	liner.position = pos
	liner.rotation_degrees.y = yaw_deg
	liner.add_to_group("d07_cruise_liners")
	parent.add_child(liner)

	var crisp_white := mats["ship_hull_white"] as Material
	var midnight_navy := mats["ship_hull_navy"] as Material
	var crimson_boot := mats["ship_hull_red"] as Material
	var glass_band := _make_marine_glass(Color("#122638"), 0.14) # Subtle morning tint — ZERO neon yellow!
	var balcony_recess := _make_marine_glass(Color("#1b2d3e"), 0.08)
	var champagne_line := _make_matte(Color("#d4b472"), 0.30, 0.65)
	var teak_deck := _make_matte(Color("#8d6b47"), 0.72, 0.06)
	var pool_aqua := _make_matte(Color("#2db4cc"), 0.12, 0.15)
	var tender_orange := _make_matte(Color("#eb5e28"), 0.40, 0.10)
	var funnel_navy := _make_matte(Color("#162c4a"), 0.32, 0.45)

	var hl := length_m * 0.5
	var hb := beam_m * 0.5

	# 1. Lofted ArrayMesh Sweeping Cruise Hull (red boot -> midnight-navy lower hull -> white upper sheer!)
	var boot_st := [
		{"x": -hl * 0.94, "z_bot": hb * 0.62, "z_top": hb * 0.72, "y_bot": -0.6, "y_top": 1.35},
		{"x": -hl * 0.65, "z_bot": hb * 0.90, "z_top": hb * 0.96, "y_bot": -0.6, "y_top": 1.35},
		{"x":  hl * 0.40, "z_bot": hb * 0.92, "z_top": hb * 0.98, "y_bot": -0.6, "y_top": 1.35},
		{"x":  hl * 0.72, "z_bot": hb * 0.60, "z_top": hb * 0.72, "y_bot": -0.6, "y_top": 1.40},
		{"x":  hl * 0.95, "z_bot": 0.10,      "z_top": 0.16,      "y_bot": -0.3, "y_top": 1.55},
	]
	_add_mesh(liner, "CruiseBootMesh", _build_lofted_hull_band(boot_st, 1.0, 0.09), Vector3.ZERO, crimson_boot)

	var navy_st := [
		{"x": -hl * 0.96, "z_bot": hb * 0.72, "z_top": hb * 0.80, "y_bot": 1.35, "y_top": 4.40},
		{"x": -hl * 0.65, "z_bot": hb * 0.96, "z_top": hb * 1.00, "y_bot": 1.35, "y_top": 4.30},
		{"x":  hl * 0.40, "z_bot": hb * 0.98, "z_top": hb * 1.02, "y_bot": 1.35, "y_top": 4.30},
		{"x":  hl * 0.74, "z_bot": hb * 0.72, "z_top": hb * 0.84, "y_bot": 1.40, "y_top": 4.75},
		{"x":  hl * 1.00, "z_bot": 0.16,      "z_top": 0.24,      "y_bot": 1.55, "y_top": 5.35},
	]
	_add_mesh(liner, "CruiseNavyHull", _build_lofted_hull_band(navy_st, 1.0, 0.09), Vector3.ZERO, midnight_navy)

	var white_hull_st := [
		{"x": -hl * 0.98, "z_bot": hb * 0.80, "z_top": hb * 0.86, "y_bot": 4.40, "y_top": 7.45},
		{"x": -hl * 0.65, "z_bot": hb * 1.00, "z_top": hb * 1.03, "y_bot": 4.30, "y_top": 7.25},
		{"x":  hl * 0.42, "z_bot": hb * 1.02, "z_top": hb * 1.04, "y_bot": 4.30, "y_top": 7.35},
		{"x":  hl * 0.76, "z_bot": hb * 0.84, "z_top": hb * 0.95, "y_bot": 4.75, "y_top": 8.05},
		{"x":  hl * 1.05, "z_bot": 0.24,      "z_top": 0.30,      "y_bot": 5.35, "y_top": 8.95},
	]
	_add_mesh(liner, "CruiseWhiteSheer", _build_lofted_hull_band(white_hull_st, 1.0, 0.09), Vector3.ZERO, crisp_white)
	_add_mesh(liner, "CruiseForeDeck", _build_lofted_deck_cap(white_hull_st, 1.0), Vector3.ZERO, teak_deck)
	_add_box(liner, "CruiseChampagneStripe", Vector3(length_m * 0.84, 0.22, beam_m + 0.45), Vector3(-2.0, 4.35, 0.0), champagne_line, false)

	# 2. Refined Recessed Architectural Promenade Glass Band + Row of 8 Orange-and-White Lifeboat Tenders!
	_add_box(liner, "PromenadeCore", Vector3(length_m * 0.76, 2.2, beam_m - 1.2), Vector3(-5.0, 8.35, 0.0), crisp_white, false)
	_add_box(liner, "PromenadeGlassRibbon", Vector3(length_m * 0.72, 0.68, beam_m - 0.95), Vector3(-5.0, 8.45, 0.0), glass_band, false)
	for li in range(8):
		var lx := lerpf(-hl * 0.68, hl * 0.34, float(li) / 7.0)
		_add_cyl(liner, "CruiseLifeboat_%d" % li, 0.62, 0.62, 3.6, Vector3(lx, 8.15, hb * 0.96), Vector3(0.0, 0.0, 90.0), tender_orange, 10, false)
		_add_cyl(liner, "CruiseLifeboatTop_%d" % li, 0.56, 0.56, 3.2, Vector3(lx, 8.48, hb * 0.96), Vector3(0.0, 0.0, 90.0), crisp_white, 10, false)

	# 3. 5 Sculpted Tiered Cabin Balcony Decks with Thin Continuous Tinted Glass & Fine White Balcony Slabs!
	var deck_tiers := [
		{"y": 10.6, "len": length_m * 0.76, "x": -6.5, "w": beam_m - 1.4},
		{"y": 12.6, "len": length_m * 0.73, "x": -7.2, "w": beam_m - 1.9},
		{"y": 14.6, "len": length_m * 0.69, "x": -7.8, "w": beam_m - 2.4},
		{"y": 16.6, "len": length_m * 0.63, "x": -8.4, "w": beam_m - 3.1},
		{"y": 18.6, "len": length_m * 0.54, "x": -9.0, "w": beam_m - 4.0},
	]
	for ti in range(deck_tiers.size()):
		var dt: Dictionary = deck_tiers[ti]
		var ty := float(dt["y"])
		var tlen := float(dt["len"])
		var tx := float(dt["x"])
		var tw := float(dt["w"])
		# Recessed dark-tinted continuous balcony glass wall + crisp projecting white balcony floor slab!
		_add_box(liner, "BalconyRecess_%d" % ti, Vector3(tlen, 1.52, tw - 0.55), Vector3(tx, ty, 0.0), balcony_recess, false)
		_add_box(liner, "BalconyFloorSlab_%d" % ti, Vector3(tlen + 1.4, 0.34, tw + 0.55), Vector3(tx, ty - 0.84, 0.0), crisp_white, false)
		_add_box(liner, "BalconyGlassRail_%d" % ti, Vector3(tlen + 1.1, 0.42, tw + 0.48), Vector3(tx, ty - 0.44, 0.0), glass_band, false)
		# Delicate thin white vertical balcony privacy dividers every ~4.5m!
		var div_count := maxi(10, int(floor(tlen / 4.6)))
		for di in range(div_count):
			var dx := tx + lerpf(-tlen * 0.48, tlen * 0.48, float(di) / float(div_count - 1))
			_add_box(liner, "BalcDiv_%d_%d" % [ti, di], Vector3(0.14, 1.56, 0.65), Vector3(dx, ty, tw * 0.5 + 0.05), crisp_white, false)

	# 4. Forward Swept Navigation Bridge Wing + Curved Panoramic Observation Dome + Lido Pool Deck!
	_add_box(liner, "CruiseNavBridge", Vector3(7.2, 2.0, beam_m + 4.4), Vector3(hl * 0.40, 15.8, 0.0), crisp_white, false)
	_add_box(liner, "CruiseNavGlass", Vector3(5.6, 0.72, beam_m + 4.55), Vector3(hl * 0.42, 16.0, 0.0), glass_band, false)
	# Sculpted curved forward observation dome (sleek ellipsoid/cylinder cupola)
	_add_cyl(liner, "ObsLoungeBase", 5.8, 6.4, 1.8, Vector3(12.0, 20.5, 0.0), Vector3.ZERO, crisp_white, 16, false)
	_add_cyl(liner, "ObsLoungeGlass", 5.9, 6.2, 0.95, Vector3(12.0, 20.7, 0.0), Vector3.ZERO, glass_band, 16, false)
	_add_cyl(liner, "ObsLoungeCap", 4.2, 5.8, 0.9, Vector3(12.0, 21.8, 0.0), Vector3.ZERO, crisp_white, 16, false)
	# Lido sun deck + aqua swimming pool
	_add_box(liner, "LidoTeakDeck", Vector3(36.0, 0.25, 10.5), Vector3(-12.0, 19.7, 0.0), teak_deck, false)
	_add_box(liner, "LidoPool", Vector3(14.5, 0.28, 5.4), Vector3(-6.0, 19.85, 0.0), pool_aqua, false)

	# 5. Twin Iconic Swept Winged Marine Funnels + Forward/Aft Radar Masts
	for fi in range(2):
		var fx := -16.0 - float(fi) * 15.5
		var fun := Node3D.new()
		fun.name = "CruiseWingFunnel_%d" % fi
		fun.position = Vector3(fx, 22.8, 0.0)
		fun.rotation_degrees.z = 14.0
		liner.add_child(fun)
		_add_cyl(fun, "FunnelCore", 2.0, 2.7, 6.2, Vector3.ZERO, Vector3.ZERO, funnel_navy, 14, false)
		_add_box(fun, "FunnelWing", Vector3(4.6, 0.65, 9.6), Vector3(-0.4, 2.2, 0.0), crisp_white, false)
		_add_cyl(fun, "FunnelStripe", 2.38, 2.48, 0.65, Vector3(0.0, 0.4, 0.0), Vector3.ZERO, champagne_line, 14, false)

	_add_cyl(liner, "CruiseForeMast", 0.18, 0.38, 8.2, Vector3(hl * 0.36, 21.4, 0.0), Vector3.ZERO, crisp_white, 8, false)
	var mast_beac := _make_emissive(Color("#ff584a"), Color("#ff3224"), 2.8)
	_add_box(liner, "CruiseMastBeacon", Vector3(0.45, 0.45, 0.45), Vector3(hl * 0.36, 25.8, 0.0), mast_beac, false)
	anim_handles["beacon_mats"].append(mast_beac)

	# Long Shimmering White V-Wake trailing across the Golden Sunrise Ocean!
	_add_mesh(liner, "CruiseVWake", _build_v_wake_mesh(54.0, hb * 0.86, hb * 2.15), Vector3(-hl * 0.96, 0.06, 0.0), _make_v_wake_mat(0.56))
	return liner


static func _spawn_distant_bulk_tanker(
	parent: Node,
	ship_name: String,
	pos: Vector3,
	length_m: float,
	beam_m: float,
	facing_dir: float,
	mats: Dictionary,
	anim_handles: Dictionary
) -> Node3D:
	## Distant Underway Oil Tanker / Bulk Carrier silhouetted in the golden morning sea mist!
	var tanker := Node3D.new()
	tanker.name = ship_name
	tanker.position = pos
	tanker.add_to_group("d07_cargo_ships")
	parent.add_child(tanker)

	var hull_dark := _make_matte(Color("#2a242c"), 0.64, 0.42)
	var deck_rust := _make_matte(Color("#5c362e"), 0.72, 0.25)
	var white_super := mats["ship_hull_white"] as Material
	var pipe_silver := _make_matte(Color("#8c9aa8"), 0.44, 0.68)
	var glass_mat := _make_marine_glass(Color("#122430"), 0.14)

	var hl := length_m * 0.5
	var hb := beam_m * 0.5
	var st := [
		{"x": -hl,        "z_bot": hb * 0.62, "z_top": hb * 0.78, "y_bot": -0.5, "y_top": 5.2},
		{"x": -hl * 0.72, "z_bot": hb * 0.94, "z_top": hb * 1.00, "y_bot": -0.5, "y_top": 5.0},
		{"x":  hl * 0.55, "z_bot": hb * 0.94, "z_top": hb * 1.00, "y_bot": -0.5, "y_top": 5.0},
		{"x":  hl * 0.85, "z_bot": hb * 0.46, "z_top": hb * 0.64, "y_bot": -0.5, "y_top": 6.1},
		{"x":  hl * 1.02, "z_bot": 0.12,      "z_top": 0.20,      "y_bot": -0.2, "y_top": 6.8},
	]
	_add_mesh(tanker, "TankerHull", _build_lofted_hull_band(st, facing_dir, 0.09), Vector3.ZERO, hull_dark)
	_add_mesh(tanker, "TankerDeck", _build_lofted_deck_cap(st, facing_dir), Vector3.ZERO, deck_rust)

	# Cylindrical deck oil pipelines & midship manifold hose-handling cranes
	for pz: float in [-1.8, 0.0, 1.8]:
		_add_cyl(tanker, "DeckPipe_%d" % int(pz * 10), 0.36, 0.36, length_m * 0.64, Vector3(facing_dir * 6.0, 5.55, pz), Vector3(0.0, 0.0, 90.0), pipe_silver, 8, false)
	for cx: float in [-8.0, 16.0]:
		_add_cyl(tanker, "HoseCrane_%d" % int(cx), 0.42, 0.55, 6.2, Vector3(facing_dir * cx, 8.2, 0.0), Vector3.ZERO, white_super, 8, false)
		var arm := _add_box(tanker, "HoseArm_%d" % int(cx), Vector3(9.5, 0.42, 0.42), Vector3(facing_dir * (cx + 3.8), 11.4, 0.0), white_super, false)
		arm.rotation_degrees.z = 22.0 * facing_dir

	# Aft White Accommodation Tower & Funnel
	var br_x := -facing_dir * (hl * 0.72)
	_add_box(tanker, "TankerBridge1", Vector3(11.0, 6.5, beam_m * 0.78), Vector3(br_x, 8.3, 0.0), white_super, false)
	_add_box(tanker, "TankerBridge2", Vector3(6.8, 4.6, beam_m * 0.62), Vector3(br_x + facing_dir * 0.8, 13.8, 0.0), white_super, false)
	_add_box(tanker, "TankerWings", Vector3(3.2, 1.8, beam_m + 3.2), Vector3(br_x + facing_dir * 2.2, 16.2, 0.0), white_super, false)
	_add_box(tanker, "TankerGlass", Vector3(2.8, 0.65, beam_m + 3.32), Vector3(br_x + facing_dir * 2.3, 16.3, 0.0), glass_mat, false)
	_add_cyl(tanker, "TankerFunnel", 1.6, 2.1, 5.5, Vector3(br_x - facing_dir * 4.5, 14.2, 0.0), Vector3(0.0, 0.0, 8.0 * facing_dir), mats["ship_hull_red"] as Material, 10, false)
	var bcn := _make_emissive(Color("#ff5244"), Color("#ff2820"), 2.4)
	_add_box(tanker, "TankerBeacon", Vector3(0.45, 0.45, 0.45), Vector3(br_x + facing_dir * 1.0, 18.6, 0.0), bcn, false)
	anim_handles["beacon_mats"].append(bcn)

	var wake := _add_mesh(tanker, "TankerWake", _build_v_wake_mesh(44.0, hb * 0.82, hb * 1.9), Vector3(-facing_dir * hl, 0.06, 0.0), _make_v_wake_mat(0.42))
	if facing_dir < 0.0:
		wake.scale.x = -1.0
	return tanker


static func _attach_pier_hawsers(parent: Node, group_name: String, pairs: Array) -> void:
	var rope_mat := _make_matte(Color("#362e26"), 0.88, 0.12)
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


static func _spawn_channel_buoy(parent: Node, buoy_name: String, pos: Vector3, is_port_red: bool, idx: int, anim_handles: Dictionary) -> void:
	var b := Node3D.new()
	b.name = buoy_name
	b.position = pos
	b.add_to_group("d07_channel_buoys")
	parent.add_child(b)

	var col := Color("#b8322c") if is_port_red else Color("#1e7e4e")
	var glow_col := Color("#ff463c") if is_port_red else Color("#3cf288")
	var body_mat := _make_matte(col, 0.52, 0.35)
	var lamp_mat := _make_emissive(glow_col.lightened(0.2), glow_col, 2.5)
	anim_handles["buoy_mats"].append(lamp_mat)

	_add_cyl(b, "FloatBase", 1.15, 1.35, 0.85, Vector3(0.0, 0.25, 0.0), Vector3.ZERO, body_mat, 10, false)
	_add_cyl(b, "Tower", 0.35, 0.72, 2.25, Vector3(0.0, 1.65, 0.0), Vector3.ZERO, body_mat, 8, false)
	_add_box(b, "BeaconLamp", Vector3(0.40, 0.40, 0.40), Vector3(0.0, 2.95, 0.0), lamp_mat, false)
	_add_oval_foam_collar(b, "FoamRing", 3.6, 3.6, 0.45)

	anim_handles["buoys"].append({
		"node": b,
		"base_y": pos.y,
		"phase": float(idx) * 1.15,
		"speed": 1.35 + float(idx % 3) * 0.22,
	})


# ==============================================================================
# LAYER 4 (Z = -115 .. -188): MONUMENTAL BAY SUSPENSION BRIDGE, LIGHTHOUSE & PENINSULA
# ==============================================================================

static func _build_layer4_suspension_bridge(parent: Node, anim_handles: Dictionary) -> void:
	## Monumental Harbor Suspension Bridge spanning diagonally across the misty sunrise bay
	## (Z = -148, twin 68m sculpted steel towers with cross-braces, graceful catenary main cables,
	## vertical steel suspender cables & moving tiny car-headlight specks!).
	var bridge := Node3D.new()
	bridge.name = "Layer4_HarborSuspensionBridge"
	bridge.position = Vector3(135.0, WATER_Y, -148.0)
	bridge.rotation_degrees.y = -4.5
	bridge.add_to_group("d07_layer4_bridge")
	parent.add_child(bridge)

	var steel_mat := _make_matte(Color("#433e54"), 0.66, 0.45) # Crisp backlit bridge steel against sunrise
	var cable_mat := _make_matte(Color("#363346"), 0.62, 0.55)
	var pier_conc := _make_matte(Color("#6b666e"), 0.85, 0.10)
	var red_strobe := _make_emissive(Color("#ff5648"), Color("#ff2a20"), 2.8)
	var car_head := _make_emissive(Color("#ffe6a8"), Color("#ffbe58"), 2.6)
	var car_tail := _make_emissive(Color("#ff5848"), Color("#e82c22"), 2.2)
	anim_handles["beacon_mats"].append(red_strobe)

	var deck_y := 22.5
	var tower_h := 72.0
	var tower_xs := [-88.0, 88.0]
	var total_span := 440.0

	# Roadway Truss Deck
	_add_box(bridge, "BridgeRoadDeck", Vector3(total_span, 2.4, 7.6), Vector3(0.0, deck_y, 0.0), steel_mat, false)
	_add_box(bridge, "BridgeDeckRailF", Vector3(total_span, 0.65, 0.45), Vector3(0.0, deck_y + 1.5, 3.6), steel_mat, false)
	_add_box(bridge, "BridgeDeckRailB", Vector3(total_span, 0.65, 0.45), Vector3(0.0, deck_y + 1.5, -3.6), steel_mat, false)

	# Twin Monumental Sculpted Steel Suspension Towers (concrete caissons, twin tapered legs, 4 portal struts & X-braces!)
	for ti in range(tower_xs.size()):
		var tx: float = float(tower_xs[ti])
		_add_box(bridge, "TowerCaisson_%d" % ti, Vector3(11.0, 6.5, 16.0), Vector3(tx, 2.5, 0.0), pier_conc, false)
		for sz: float in [-4.8, 4.8]:
			_add_box(bridge, "TowerLegLow_%d_%d" % [ti, int(sz)], Vector3(3.4, 38.0, 3.2), Vector3(tx, 22.0, sz), steel_mat, false)
			_add_box(bridge, "TowerLegHi_%d_%d" % [ti, int(sz)], Vector3(2.6, 34.0, 2.5), Vector3(tx, 56.0, sz), steel_mat, false)
		for py in [16.0, 34.0, 50.0, 66.0, 71.5]:
			_add_box(bridge, "TowerStrut_%d_%d" % [ti, int(py)], Vector3(2.2, 2.2, 11.4), Vector3(tx, py, 0.0), steel_mat, false)
		# Diagonal X-bracing between tower legs
		for by in [25.0, 42.0, 58.0]:
			var x1 := _add_box(bridge, "TowerXA_%d_%d" % [ti, int(by)], Vector3(0.9, 0.9, 15.6), Vector3(tx, by, 0.0), steel_mat, false)
			x1.rotation_degrees.x = 46.0
			var x2 := _add_box(bridge, "TowerXB_%d_%d" % [ti, int(by)], Vector3(0.9, 0.9, 15.6), Vector3(tx, by, 0.0), steel_mat, false)
			x2.rotation_degrees.x = -46.0
		_add_box(bridge, "TowerBeacon_%d" % ti, Vector3(1.1, 1.1, 1.1), Vector3(tx, tower_h + 1.6, 0.0), red_strobe, false)

	# Graceful Catenary Main Suspension Cables & Vertical Suspender Cables (front & back cables!)
	for cz: float in [-4.6, 4.6]:
		# Main Center Span (-88 .. +88)
		var main_segs := 18
		for si in range(main_segs):
			var u0 := float(si) / float(main_segs)
			var u1 := float(si + 1) / float(main_segs)
			var x0 := lerpf(-88.0, 88.0, u0)
			var x1 := lerpf(-88.0, 88.0, u1)
			var s0 := (u0 - 0.5) * 2.0
			var s1 := (u1 - 0.5) * 2.0
			var y0 := lerpf(deck_y + 4.5, tower_h, s0 * s0)
			var y1 := lerpf(deck_y + 4.5, tower_h, s1 * s1)
			var p0 := Vector3(x0, y0, cz)
			var p1 := Vector3(x1, y1, cz)
			var dv := p1 - p0
			var cseg := _add_box(bridge, "MainCable_%d_%d" % [int(cz), si], Vector3(0.62, 0.62, dv.length() + 0.3), (p0 + p1) * 0.5, cable_mat, false)
			cseg.basis = Basis.looking_at(dv.normalized(), Vector3.UP)
			# Vertical steel suspender cable down to deck every segment!
			if si > 0 and si < main_segs:
				var susp_h := y0 - deck_y
				_add_box(bridge, "MainSusp_%d_%d" % [int(cz), si], Vector3(0.24, susp_h, 0.24), Vector3(x0, deck_y + susp_h * 0.5, cz), cable_mat, false)

		# West & East Side Backstay Catenary Spans (-215..-88 & +88..+215)
		for side: float in [-1.0, 1.0]:
			var side_segs := 10
			for si in range(side_segs):
				var u0 := float(si) / float(side_segs)
				var u1 := float(si + 1) / float(side_segs)
				var x0 := side * lerpf(88.0, 215.0, u0)
				var x1 := side * lerpf(88.0, 215.0, u1)
				var y0 := lerpf(tower_h, deck_y + 1.5, pow(u0, 0.72))
				var y1 := lerpf(tower_h, deck_y + 1.5, pow(u1, 0.72))
				var p0 := Vector3(x0, y0, cz)
				var p1 := Vector3(x1, y1, cz)
				var dv := p1 - p0
				var cseg := _add_box(bridge, "SideCable_%d_%d_%d" % [int(cz), int(side), si], Vector3(0.58, 0.58, dv.length() + 0.3), (p0 + p1) * 0.5, cable_mat, false)
				cseg.basis = Basis.looking_at(dv.normalized(), Vector3.UP)
				if si > 0 and si < side_segs:
					var susp_h := y0 - deck_y
					_add_box(bridge, "SideSusp_%d_%d_%d" % [int(cz), int(side), si], Vector3(0.22, susp_h, 0.22), Vector3(x0, deck_y + susp_h * 0.5, cz), cable_mat, false)

	# Distant Tiny Moving Car-Headlight & Taillight Specks Crossing the Bridge Deck!
	for ci in range(14):
		var car := Node3D.new()
		car.name = "BridgeCar_%d" % ci
		var dir := 1.0 if ci % 2 == 0 else -1.0
		car.position = Vector3(-200.0 + float(ci) * 30.0, deck_y + 1.65, 1.8 if dir > 0.0 else -1.8)
		bridge.add_child(car)
		_add_box(car, "CarHead", Vector3(0.95, 0.45, 0.85), Vector3(dir * 0.65, 0.0, 0.0), car_head, false)
		_add_box(car, "CarTail", Vector3(0.85, 0.40, 0.80), Vector3(-dir * 0.65, 0.0, 0.0), car_tail, false)
		anim_handles["bridge_traffic"].append({
			"node": car,
			"speed": dir * (14.0 + float(ci % 4) * 3.2),
			"min_x": -215.0,
			"max_x": 215.0,
		})


static func _build_layer4_breakwater_and_lighthouse(parent: Node, base_pos: Vector3, mats: Dictionary, anim_handles: Dictionary) -> void:
	## Sculpted Rocky Stone Breakwater Jetty + Classic Red-and-White Striped Lighthouse with Rotating Sunrise Beacon!
	var root := Node3D.new()
	root.name = "DistantBreakwaterLighthouse"
	root.position = base_pos
	root.add_to_group("d07_harbor_lighthouse")
	parent.add_child(root)

	var rock_a := _make_matte(Color("#3a424c"), 0.92, 0.06)
	var rock_b := _make_matte(Color("#4c4a50"), 0.90, 0.08)
	var white_tower := mats["ship_hull_white"] as Material
	var red_band := mats["ship_hull_red"] as Material
	var dark_cap := _make_matte(Color("#242c36"), 0.52, 0.58)
	var lantern_glow := _make_emissive(Color("#fff4cc"), Color("#ffd278"), 3.8)

	# Organic Sculpted Boulder Breakwater Jetty (overlapping faceted boulders + surf foam!)
	for ri in range(28):
		var rx := -12.0 + float(ri) * 3.6
		var rz := sin(float(ri) * 0.85) * 2.2
		var rw := 4.4 + fposmod(float(ri) * 1.7, 3.2)
		var rh := 2.8 + fposmod(float(ri) * 2.3, 2.4)
		var boulder := _add_cyl(root, "JettyBoulder_%d" % ri, rw * 0.42, rw * 0.62, rh, Vector3(rx, rh * 0.42, rz), Vector3(fposmod(float(ri) * 11.0, 14.0) - 7.0, float(ri) * 35.0, 0.0), rock_a if ri % 2 == 0 else rock_b, 7, false)
		boulder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bw_foam := _add_oval_foam_collar(root, "BreakwaterFoam", 112.0, 14.0, 0.48)
	bw_foam.position = Vector3(36.0, 0.14, 0.0)

	# Architectural Tapered Stone-and-Red-Band Lighthouse Tower + Gallery + Mullioned Lantern Room
	_add_cyl(root, "LighthouseBase", 4.2, 5.2, 4.5, Vector3(0.0, 2.8, 0.0), Vector3.ZERO, rock_b, 14, false)
	_add_cyl(root, "TowerWhite1", 3.5, 4.1, 7.2, Vector3(0.0, 8.6, 0.0), Vector3.ZERO, white_tower, 14, false)
	_add_cyl(root, "TowerRed1", 3.0, 3.5, 6.2, Vector3(0.0, 15.2, 0.0), Vector3.ZERO, red_band, 14, false)
	_add_cyl(root, "TowerWhite2", 2.55, 3.0, 6.2, Vector3(0.0, 21.3, 0.0), Vector3.ZERO, white_tower, 14, false)
	_add_cyl(root, "TowerRed2", 2.25, 2.55, 4.2, Vector3(0.0, 26.4, 0.0), Vector3.ZERO, red_band, 14, false)
	_add_cyl(root, "GalleryDeck", 3.35, 3.15, 0.65, Vector3(0.0, 28.8, 0.0), Vector3.ZERO, dark_cap, 14, false)
	_add_cyl(root, "GalleryRail", 3.25, 3.25, 0.95, Vector3(0.0, 29.6, 0.0), Vector3.ZERO, dark_cap, 14, false)
	_add_cyl(root, "LanternGlass", 1.85, 1.85, 3.0, Vector3(0.0, 30.8, 0.0), Vector3.ZERO, lantern_glow, 14, false)
	_add_cyl(root, "LanternRoof", 0.25, 2.45, 2.6, Vector3(0.0, 33.5, 0.0), Vector3.ZERO, red_band, 14, false)
	# Adjacent Keeper's Cottage on breakwater rock
	_add_box(root, "KeeperCottage", Vector3(7.4, 3.8, 5.4), Vector3(11.0, 4.8, 0.0), white_tower, false)
	_add_box(root, "KeeperRoof", Vector3(8.0, 1.4, 6.0), Vector3(11.0, 7.2, 0.0), red_band, false)

	# Rotating Golden Sunrise Lighthouse Beam (soft feathered volumetric shader, zero hard caps!)
	var beam_pivot := Node3D.new()
	beam_pivot.name = "LighthouseBeamPivot"
	beam_pivot.position = Vector3(0.0, 30.8, 0.0)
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
	beam_mat.set_shader_parameter("beam_color", Color(1.0, 0.88, 0.56, 0.22))

	for side: float in [-1.0, 1.0]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.65
		cone.bottom_radius = 7.2
		cone.height = 58.0
		cone.radial_segments = 18
		cone.cap_top = false
		cone.cap_bottom = false
		var b_mi := MeshInstance3D.new()
		b_mi.name = "VolBeam_%d" % int(side)
		b_mi.mesh = cone
		b_mi.material_override = beam_mat
		b_mi.position = Vector3(side * 29.0, -1.5, 0.0)
		b_mi.rotation_degrees = Vector3(0.0, 0.0, side * 86.0)
		b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam_pivot.add_child(b_mi)
	anim_handles["lighthouse_pivots"].append(beam_pivot)


static func _build_layer4_far_peninsula_port(parent: Node, anim_handles: Dictionary) -> void:
	## Distant Silhouetted Industrial Oil Storage Tanks & Far-Shore Port Crane Skyline (Z = -172..-188).
	var root := Node3D.new()
	root.name = "Layer4_FarPeninsulaPort"
	root.add_to_group("d07_layer4_peninsula")
	parent.add_child(root)

	var tank_mat := _make_matte(Color("#6b6878"), 0.78, 0.22)
	var crane_sil := _make_matte(Color("#544b5e"), 0.85, 0.25)
	var warm_dot := _make_emissive(Color("#ffd892"), Color("#ffaa46"), 1.65)
	var red_strobe := _make_emissive(Color("#ff5248"), Color("#ff2820"), 2.4)
	anim_handles["beacon_mats"].append(red_strobe)

	# West & East Peninsula Cylindrical Oil Tanks + Distant Gantry Crane Silhouettes
	for tx in [-110.0, -86.0, -64.0, 290.0, 316.0, 342.0, 368.0]:
		_add_cyl(root, "OilTank_%d" % int(tx), 9.2, 9.2, 11.5, Vector3(tx, WATER_Y + 5.4, -176.0), Vector3.ZERO, tank_mat, 14, false)
		_add_cyl(root, "OilTankDome_%d" % int(tx), 6.2, 9.2, 2.2, Vector3(tx, WATER_Y + 12.2, -176.0), Vector3.ZERO, tank_mat, 14, false)

	for cx in range(-95, 425, 58):
		var fx := float(cx)
		var cz := -182.0 - fposmod(absf(fx) * 0.13, 10.0)
		_add_box(root, "FarCraneLegL_%d" % cx, Vector3(1.6, 36.0, 1.8), Vector3(fx - 4.2, WATER_Y + 18.0, cz), crane_sil, false)
		_add_box(root, "FarCraneLegR_%d" % cx, Vector3(1.6, 36.0, 1.8), Vector3(fx + 4.2, WATER_Y + 18.0, cz), crane_sil, false)
		_add_box(root, "FarCraneBoom_%d" % cx, Vector3(34.0, 1.8, 1.8), Vector3(fx + 5.0, WATER_Y + 30.0, cz), crane_sil, false)
		_add_box(root, "FarCraneLight_%d" % cx, Vector3(0.95, 0.95, 0.95), Vector3(fx + 4.2, WATER_Y + 36.5, cz + 1.0), red_strobe, false)
		_add_box(root, "FarDockLight_%d" % cx, Vector3(12.0, 0.75, 0.4), Vector3(fx + 14.0, WATER_Y + 4.8, cz + 6.0), warm_dot, false)


# ==============================================================================
# LAYER 5 (Z = -195 .. -285): PROCEDURAL FBM 3D COASTAL MOUNTAIN ISLANDS & MEGACITY
# ==============================================================================

static func _fbm_height(u: float, v: float, seed_v: float) -> float:
	var h := 0.0
	h += 0.52 * (0.5 + 0.5 * sin(u * 4.2 + seed_v) * cos(v * 3.8 + seed_v * 0.7))
	h += 0.28 * (0.5 + 0.5 * sin(u * 9.5 - v * 6.4 + seed_v * 1.9))
	h += 0.14 * (0.5 + 0.5 * cos(u * 17.0 + v * 15.2 - seed_v * 2.3))
	h += 0.06 * (0.5 + 0.5 * sin(u * 31.0 - v * 28.0 + seed_v * 3.1))
	return clampf(h, 0.0, 1.0)


static func _build_fbm_mountain_island(width_x: float, depth_z: float, peak_h: float, seed_v: float) -> ArrayMesh:
	## Sculpted organic 3D coastal mountain headland / island built from a subdivided FBM heightfield
	## ArrayMesh with smooth vertex normals (ZERO raw PrismMesh triangles!).
	var cols := 36
	var rows := 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var grid: Array = []
	for r in range(rows + 1):
		var row_arr: Array[Vector3] = []
		var vz := float(r) / float(rows)
		for c in range(cols + 1):
			var ux := float(c) / float(cols)
			var dx := (ux - 0.5) * 2.0
			var dz := (vz - 0.5) * 2.0
			# Smooth natural elliptical headland envelope dropping cleanly below water at edges
			var env_x := pow(maxf(0.0, 1.0 - dx * dx), 1.35)
			var env_z := pow(maxf(0.0, 1.0 - dz * dz), 1.25)
			var ridge := _fbm_height(ux, vz, seed_v)
			# Secondary coastal sub-peaks for dramatic non-triangular mountain silhouette
			var sub_peak := 0.65 + 0.35 * sin(ux * PI * 2.6 + seed_v * 0.5)
			var y := (env_x * env_z) * peak_h * (0.38 + 0.62 * ridge) * sub_peak - 1.2
			var px := dx * (width_x * 0.5)
			var pz := dz * (depth_z * 0.5)
			row_arr.append(Vector3(px, y, pz))
		grid.append(row_arr)

	for r in range(rows):
		for c in range(cols):
			var p00: Vector3 = grid[r][c]
			var p10: Vector3 = grid[r][c + 1]
			var p11: Vector3 = grid[r + 1][c + 1]
			var p01: Vector3 = grid[r + 1][c]
			st.set_uv(Vector2(float(c) / cols, float(r) / rows)); st.add_vertex(p00)
			st.set_uv(Vector2(float(c + 1) / cols, float(r) / rows)); st.add_vertex(p10)
			st.set_uv(Vector2(float(c + 1) / cols, float(r + 1) / rows)); st.add_vertex(p11)
			st.set_uv(Vector2(float(c) / cols, float(r) / rows)); st.add_vertex(p00)
			st.set_uv(Vector2(float(c + 1) / cols, float(r + 1) / rows)); st.add_vertex(p11)
			st.set_uv(Vector2(float(c) / cols, float(r + 1) / rows)); st.add_vertex(p01)

	st.generate_normals()
	return st.commit()


static func _build_layer5_coastal_headlands_and_skyline(parent: Node, anim_handles: Dictionary) -> void:
	## Layer 5 (Z = -205 .. -285): Sculpted FBM 3D Coastal Mountain Islands framing the bay
	## + Hazy Sunrise-Backlit Distant Megacity Skyline & Syndicate Spire Coastal Pylons!
	var root := Node3D.new()
	root.name = "Layer5_CoastalHeadlandsAndSkyline"
	root.add_to_group("d07_far_skyline")
	root.add_to_group("d07_layer5_headlands")
	parent.add_child(root)

	# Atmospheric perspective coastal ridge shader (cool misty slate-blue valleys + warm rose-gold sunlit crests!)
	var island_sh := Shader.new()
	island_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley;
uniform vec4 base_mist_col : source_color = vec4(0.46, 0.44, 0.56, 1.0);
uniform vec4 ridge_gold_col : source_color = vec4(0.84, 0.62, 0.54, 1.0);
uniform vec4 shadow_blue_col : source_color = vec4(0.26, 0.32, 0.44, 1.0);
varying float v_height;
varying vec3 v_wnrm;
void vertex() {
	v_height = VERTEX.y;
	v_wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float h_t = clamp(v_height / 58.0, 0.0, 1.0);
	float sun_rim = clamp(dot(normalize(v_wnrm), normalize(vec3(0.38, 0.28, -0.88))) * 0.5 + 0.5, 0.0, 1.0);
	vec3 col = mix(shadow_blue_col.rgb, base_mist_col.rgb, 0.45 + 0.55 * h_t);
	col = mix(col, ridge_gold_col.rgb, smoothstep(0.32, 0.92, sun_rim) * (0.35 + 0.55 * h_t));
	ALBEDO = col;
	ROUGHNESS = 0.94;
	METALLIC = 0.02;
}
"""
	var island_mat := ShaderMaterial.new()
	island_mat.shader = island_sh

	var headlands := [
		{"name": "WestCoastalHeadland", "pos": Vector3(-55.0, WATER_Y, -226.0), "w": 240.0, "d": 76.0, "h": 62.0, "seed": 1.3},
		{"name": "MidBayMountainIsland", "pos": Vector3(215.0, WATER_Y, -252.0), "w": 175.0, "d": 64.0, "h": 48.0, "seed": 4.7},
		{"name": "EastMountainPeninsula", "pos": Vector3(445.0, WATER_Y, -234.0), "w": 260.0, "d": 82.0, "h": 72.0, "seed": 8.2},
	]
	for hl in headlands:
		var m := _build_fbm_mountain_island(float(hl["w"]), float(hl["d"]), float(hl["h"]), float(hl["seed"]))
		_add_mesh(root, str(hl["name"]), m, hl["pos"] as Vector3, island_mat)

	# Hazy Sunrise-Backlit Distant Megacity Skyline Silhouette across the far horizon (Z = -270..-286)
	var city_sil := _make_matte(Color("#5c5264"), 0.92, 0.12)
	var spire_sil := _make_matte(Color("#444258"), 0.78, 0.36)
	var spire_gold := _make_emissive(Color("#ffe0a4"), Color("#ffae52"), 1.6)
	var red_strobe := _make_emissive(Color("#ff5648"), Color("#ff2820"), 2.2)
	anim_handles["beacon_mats"].append(red_strobe)

	var sx := -145.0
	var idx := 0
	while sx <= 495.0:
		var bw := 14.0 + fposmod(float(idx) * 7.7, 15.0)
		var bh := 28.0 + fposmod(float(idx) * 21.3, 52.0)
		# Keep a clean sunrise valley opening around X = 80..185 so the rising sun gleams over the bay!
		if sx > 65.0 and sx < 180.0:
			bh *= 0.45
		var bz := -274.0 - fposmod(float(idx) * 9.1, 14.0)
		_add_box(root, "FarCityTower_%d" % idx, Vector3(bw, bh, 12.0), Vector3(sx, WATER_Y + bh * 0.5, bz), city_sil, false)
		if idx % 3 == 0 and bh > 42.0:
			_add_box(root, "FarCityCrown_%d" % idx, Vector3(bw * 0.55, bh * 0.24, 9.0), Vector3(sx, WATER_Y + bh + bh * 0.10, bz), city_sil, false)
			_add_cyl(root, "FarCitySpire_%d" % idx, 0.38, 0.75, 18.0, Vector3(sx, WATER_Y + bh + bh * 0.24 + 8.0, bz), Vector3.ZERO, city_sil, 6, false)
		sx += bw + 4.5
		idx += 1

	# Monumental Syndicate Spire Coastal Megapylons rising dramatically on the far East horizon (X = 390..455)
	for si in range(3):
		var spx := 394.0 + float(si) * 26.0
		var spz := -210.0 - float(si) * 14.0
		var sph := 104.0 + float(si) * 22.0
		_add_box(root, "SpireCoastalPylon_%d" % si, Vector3(14.0, sph, 9.5), Vector3(spx, WATER_Y + sph * 0.5, spz), spire_sil, false)
		_add_box(root, "SpireCoastalStripL_%d" % si, Vector3(0.95, sph * 0.84, 0.45), Vector3(spx - 4.8, WATER_Y + sph * 0.48, spz + 4.8), spire_gold, false)
		_add_box(root, "SpireCoastalStripR_%d" % si, Vector3(0.95, sph * 0.84, 0.45), Vector3(spx + 4.8, WATER_Y + sph * 0.48, spz + 4.8), spire_gold, false)


# ==============================================================================
# LAYER 6 (Z = -225 .. -330): SUNLIT ROSE-GOLD CLOUDS, SUNBEAMS & SEAGULL FLOCKS
# ==============================================================================

static func _build_layer6_sunrise_clouds_and_sunbeams(parent: Node, anim_handles: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "Layer6_SunriseSkyAtmosphere"
	root.add_to_group("d07_layer6_sky")
	parent.add_child(root)

	# Custom soft feathered morning cloud shader (peach-gold sunlit underside/rim + cool lavender-violet top!)
	var cloud_sh := Shader.new()
	cloud_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
uniform vec4 rim_gold : source_color = vec4(1.0, 0.78, 0.54, 1.0);
uniform vec4 belly_rose : source_color = vec4(0.84, 0.56, 0.54, 1.0);
uniform vec4 top_violet : source_color = vec4(0.42, 0.46, 0.64, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.62;
uniform float seed_off = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}
float n2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	v += 0.52 * n2(p);
	v += 0.28 * n2(p * 2.1 + vec2(5.2, 1.3));
	v += 0.14 * n2(p * 4.3 + vec2(9.1, 7.4));
	v += 0.06 * n2(p * 8.5 + vec2(2.7, 4.9));
	return v;
}
void fragment() {
	vec2 c = (UV - vec2(0.5)) * vec2(2.0, 2.3);
	float dist = length(c);
	float puff = fbm(UV * vec2(4.2, 2.8) + vec2(seed_off, TIME * 0.015));
	float mask = smoothstep(0.96, 0.34, dist + (0.48 - puff) * 0.65);
	// Vertical sunrise gradient: radiant golden-peach lower rim -> rose mid -> cool periwinkle top
	float y_t = clamp(1.0 - UV.y, 0.0, 1.0);
	vec3 col = mix(rim_gold.rgb, belly_rose.rgb, smoothstep(0.08, 0.48, y_t));
	col = mix(col, top_violet.rgb, smoothstep(0.45, 0.92, y_t));
	ALBEDO = col;
	ALPHA = mask * opacity;
}
"""

	var cloud_specs := [
		{"x": -40.0,  "y": 48.0, "z": -265.0, "sz": Vector2(118.0, 28.0), "op": 0.60, "sp": 0.45, "sd": 1.2},
		{"x":  82.0,  "y": 62.0, "z": -295.0, "sz": Vector2(142.0, 34.0), "op": 0.56, "sp": 0.38, "sd": 3.7},
		{"x": 205.0,  "y": 46.0, "z": -260.0, "sz": Vector2(128.0, 30.0), "op": 0.64, "sp": 0.52, "sd": 6.4},
		{"x": 325.0,  "y": 68.0, "z": -305.0, "sz": Vector2(150.0, 36.0), "op": 0.54, "sp": 0.34, "sd": 9.1},
		{"x": 455.0,  "y": 52.0, "z": -275.0, "sz": Vector2(124.0, 28.0), "op": 0.58, "sp": 0.46, "sd": 12.5},
		{"x":  18.0,  "y": 82.0, "z": -315.0, "sz": Vector2(160.0, 38.0), "op": 0.46, "sp": 0.28, "sd": 15.8},
		{"x": 258.0,  "y": 86.0, "z": -320.0, "sz": Vector2(168.0, 40.0), "op": 0.44, "sp": 0.30, "sd": 19.3},
	]
	for ci in range(cloud_specs.size()):
		var cs: Dictionary = cloud_specs[ci]
		var sm := ShaderMaterial.new()
		sm.shader = cloud_sh
		sm.set_shader_parameter("opacity", float(cs["op"]))
		sm.set_shader_parameter("seed_off", float(cs["sd"]))
		var qm := QuadMesh.new()
		qm.size = cs["sz"] as Vector2
		var mi := MeshInstance3D.new()
		mi.name = "SunriseCloudBank_%d" % ci
		mi.mesh = qm
		mi.material_override = sm
		mi.position = Vector3(float(cs["x"]), float(cs["y"]), float(cs["z"]))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		anim_handles["drifting_clouds"].append({
			"node": mi,
			"speed": float(cs["sp"]),
			"min_x": -180.0,
			"max_x": 580.0,
		})

	# Soft Golden Morning Sunbeams slanting gently from rising sun across the distant bay & crane skyline (Z <= -36!)
	var shaft_sh := Shader.new()
	shaft_sh.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 shaft_col : source_color = vec4(1.0, 0.78, 0.48, 0.042);
void fragment() {
	float horiz = sin(clamp(UV.x, 0.0, 1.0) * 3.14159);
	float vert = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.20, UV.y);
	float shimmer = 0.80 + 0.20 * sin(UV.x * 9.0 + TIME * 0.45);
	ALBEDO = shaft_col.rgb;
	ALPHA = shaft_col.a * pow(horiz, 2.2) * vert * shimmer;
}
"""
	var shaft_mat := ShaderMaterial.new()
	shaft_mat.shader = shaft_sh
	for si in range(6):
		var sx := 25.0 + float(si) * 68.0
		var qm := QuadMesh.new()
		qm.size = Vector2(22.0, 62.0)
		var mi := MeshInstance3D.new()
		mi.name = "MorningSunbeam_%d" % si
		mi.mesh = qm
		mi.material_override = shaft_mat
		mi.position = Vector3(sx, 26.0, -56.0 - float(si % 3) * 28.0)
		mi.rotation_degrees = Vector3(0.0, 0.0, -24.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)


static func _spawn_harbor_seagull_flocks(parent: Node, anim_handles: Dictionary) -> void:
	## Flocks of pixel-art harbor seagulls gliding gracefully across the sunrise bay (strictly Z <= -10.5)!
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
		Vector3(28.0, 12.0, -14.5),
		Vector3(110.0, 15.5, -18.5),
		Vector3(192.0, 14.0, -16.0),
		Vector3(278.0, 16.5, -20.0),
		Vector3(346.0, 13.0, -16.5),
	]
	for fi in range(flock_centers.size()):
		var fc: Vector3 = flock_centers[fi]
		for bi in range(4):
			var gull := AnimatedSprite3D.new()
			gull.name = "HarborSeagull_%d_%d" % [fi, bi]
			gull.sprite_frames = sf
			gull.animation = "fly"
			gull.frame = (fi + bi) % 4
			gull.play("fly")
			gull.pixel_size = 0.040
			gull.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			gull.shaded = false
			gull.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			gull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Warm sunrise-lit gull tint!
			gull.modulate = Color(1.0, 0.94, 0.88, 0.96)
			gull.position = fc + Vector3(float(bi) * 2.8, float(bi) * 0.8, -float(bi) * 2.2)
			gull.add_to_group("d07_harbor_seagulls")
			parent.add_child(gull)
			anim_handles["seagulls"].append({
				"node": gull,
				"center": fc + Vector3(0.0, float(bi) * 0.70, -float(bi) * 2.0),
				"rx": 7.2 + float(bi) * 2.5,
				"rz": 3.4 + float(bi) * 1.1,
				"speed": 0.44 + float((fi + bi) % 3) * 0.11,
				"phase": float(fi) * 1.7 + float(bi) * 2.1,
			})
