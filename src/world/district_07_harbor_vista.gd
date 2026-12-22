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
const COASTAL_MOUNTAIN_SHADER := preload("res://shaders/d07_coastal_mountain.gdshader")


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

	# 1. Vast Reflective Coastal Sunrise Ocean Plane (Z = -5.8 .. -356.0, X = -320 .. +960 — zero horizon edge visible!)
	var ocean_plane := MeshInstance3D.new()
	ocean_plane.name = "HarborOceanSurface"
	var pm := PlaneMesh.new()
	pm.size = Vector2(1280.0, 352.0)
	pm.subdivide_width = 148
	pm.subdivide_depth = 72
	ocean_plane.mesh = pm
	ocean_plane.material_override = mats["ocean"] as Material
	ocean_plane.position = Vector3(320.0, WATER_Y, -181.5)
	ocean_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean_plane.add_to_group("d07_ocean_mesh")
	ocean_root.add_child(ocean_plane)

	var seabed := _add_box(ocean_root, "HarborSeabed", Vector3(1300.0, 0.6, 365.0), Vector3(320.0, WATER_Y - 3.2, -182.0), _make_matte(Color("#091926"), 0.98, 0.0))
	seabed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. LAYER 2 (Z = -16 .. -45): Sculpted PBR Commercial Container Freighters, Harbor Tugboats & Coastal Pilot Launches!
	# (ZERO paper-triangle sailboats and ZERO raw untextured gray/white blocks!)
	var ship_1 := _spawn_sculpted_cargo_ship(ocean_root, "CargoShip_IronHorizon", Vector3(48.0, WATER_Y, -19.2), 72.0, 12.0, 1.0, mats, anim_handles, true)
	_attach_pier_hawsers(ocean_root, "Ship1Hawsers", [
		[Vector3(18.0, 0.56, -5.36), Vector3(22.0, 3.6, -13.6)],
		[Vector3(26.0, 0.56, -5.36), Vector3(29.0, 3.3, -13.2)],
		[Vector3(68.0, 0.56, -5.36), Vector3(68.5, 3.4, -13.3)],
		[Vector3(76.0, 0.56, -5.36), Vector3(74.0, 3.8, -13.8)],
	])
	anim_handles["bobbing_ships"].append({"node": ship_1, "base_y": WATER_Y, "amp_y": 0.11, "roll_deg": 0.48, "speed": 0.60, "phase": 0.2})

	var ship_2 := _spawn_sculpted_cargo_ship(ocean_root, "CargoShip_TitanFreight", Vector3(228.0, WATER_Y, -20.2), 78.0, 12.6, -1.0, mats, anim_handles, true)
	_attach_pier_hawsers(ocean_root, "Ship2Hawsers", [
		[Vector3(192.0, 0.56, -5.36), Vector3(196.0, 3.6, -14.0)],
		[Vector3(202.0, 0.56, -5.36), Vector3(204.0, 3.3, -13.6)],
		[Vector3(252.0, 0.56, -5.36), Vector3(251.5, 3.4, -13.6)],
		[Vector3(262.0, 0.56, -5.36), Vector3(259.0, 3.7, -14.1)],
	])
	anim_handles["bobbing_ships"].append({"node": ship_2, "base_y": WATER_Y, "amp_y": 0.13, "roll_deg": 0.55, "speed": 0.54, "phase": 1.9})

	# Moored East Pierhead Container Freighter framing SPIRE LIFT A3 (X = 368, textured PBR bow visible behind terminal!)
	var ship_east := _spawn_sculpted_cargo_ship(ocean_root, "CargoShip_PierheadStar", Vector3(382.0, WATER_Y, -26.5), 68.0, 11.4, -1.0, mats, anim_handles, true)
	anim_handles["bobbing_ships"].append({"node": ship_east, "base_y": WATER_Y, "amp_y": 0.12, "roll_deg": 0.52, "speed": 0.58, "phase": 2.6})

	# Underway Container Freighter gliding across mid-channel (Z = -43.5)
	var ship_3 := _spawn_sculpted_cargo_ship(ocean_root, "CargoShip_PacificMariner", Vector3(118.0, WATER_Y, -43.5), 64.0, 10.8, 1.0, mats, anim_handles, false)
	anim_handles["moving_vessels"].append({
		"node": ship_3, "speed": 2.0, "min_x": -110.0, "max_x": 490.0,
		"base_y": WATER_Y, "amp_y": 0.15, "roll_deg": 0.72, "bob_speed": 0.70, "phase": 3.1
	})

	# Working PBR Harbor Tugboats & Low-Profile Coastal Pilot / Motor Launches (Z = -16.8 .. -38.0)!
	var tug_1 := _spawn_harbor_tugboat(ocean_root, "HarborTug_Atlas", Vector3(96.0, WATER_Y, -16.8), 1.0, mats)
	anim_handles["bobbing_ships"].append({"node": tug_1, "base_y": WATER_Y, "amp_y": 0.14, "roll_deg": 1.3, "speed": 1.15, "phase": 0.7})

	var tug_2 := _spawn_harbor_tugboat(ocean_root, "HarborTug_Brutus", Vector3(282.0, WATER_Y, -28.0), -1.0, mats)
	anim_handles["moving_vessels"].append({
		"node": tug_2, "speed": -2.2, "min_x": -60.0, "max_x": 450.0,
		"base_y": WATER_Y, "amp_y": 0.16, "roll_deg": 1.4, "bob_speed": 1.25, "phase": 2.4
	})

	var tug_3 := _spawn_harbor_tugboat(ocean_root, "HarborTug_HarborWatch", Vector3(172.0, WATER_Y, -31.5), 1.0, mats)
	anim_handles["moving_vessels"].append({
		"node": tug_3, "speed": 1.85, "min_x": -65.0, "max_x": 460.0,
		"base_y": WATER_Y, "amp_y": 0.15, "roll_deg": 1.35, "bob_speed": 1.18, "phase": 1.1
	})

	var pilot_1 := _spawn_coastal_pilot_launch(ocean_root, "PilotLaunch_Sector07", Vector3(136.0, WATER_Y, -23.5), 1.0, Color("#c85224"), mats)
	anim_handles["moving_vessels"].append({
		"node": pilot_1, "speed": 3.4, "min_x": -75.0, "max_x": 465.0,
		"base_y": WATER_Y, "amp_y": 0.12, "roll_deg": 1.1, "bob_speed": 1.32, "phase": 1.2
	})

	var pilot_2 := _spawn_coastal_pilot_launch(ocean_root, "PilotLaunch_DawnRunner", Vector3(24.0, WATER_Y, -34.0), -1.0, Color("#246878"), mats)
	anim_handles["moving_vessels"].append({
		"node": pilot_2, "speed": -3.0, "min_x": -80.0, "max_x": 460.0,
		"base_y": WATER_Y, "amp_y": 0.13, "roll_deg": 1.2, "bob_speed": 1.22, "phase": 4.0
	})

	var pilot_3 := _spawn_coastal_pilot_launch(ocean_root, "PilotLaunch_Pierhead", Vector3(322.0, WATER_Y, -18.8), -1.0, Color("#c85224"), mats)
	anim_handles["bobbing_ships"].append({"node": pilot_3, "base_y": WATER_Y, "amp_y": 0.13, "roll_deg": 1.0, "speed": 1.08, "phase": 3.3})

	# 3. LAYER 3-4 DEEP CHANNEL (Z = -104 .. -138): Sleek Distant Luxury Cruise Liner (Z <= -125, scaled ~55% down!) + Distant Bulk Tanker!
	var cruise_1 := _spawn_sculpted_luxury_cruise_liner(ocean_root, "CruiseLiner_AureliaDawn", Vector3(156.0, WATER_Y, -138.0), 58.0, 8.6, -3.5, mats, anim_handles)
	anim_handles["moving_vessels"].append({
		"node": cruise_1, "speed": 0.95, "min_x": -140.0, "max_x": 520.0,
		"base_y": WATER_Y, "amp_y": 0.10, "roll_deg": 0.30, "bob_speed": 0.42, "phase": 1.4
	})

	var tanker := _spawn_distant_bulk_tanker(ocean_root, "BulkTanker_HorizonVanguard", Vector3(295.0, WATER_Y, -108.0), 86.0, 13.0, -1.0, mats, anim_handles)
	anim_handles["moving_vessels"].append({
		"node": tanker, "speed": -1.15, "min_x": -150.0, "max_x": 530.0,
		"base_y": WATER_Y, "amp_y": 0.13, "roll_deg": 0.40, "bob_speed": 0.46, "phase": 2.8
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

	# 6. LAYER 6 (Z = -225 .. -330): Sunlit Rose-Gold Morning Cloud Banks, Soft Sunbeams,
	# Articulated 3D Flapping Seagulls & Distant Harbor Patrol Air Traffic!
	_build_layer6_sunrise_clouds_and_sunbeams(ocean_root, anim_handles)
	_spawn_harbor_seagull_flocks(ocean_root, anim_handles)
	_spawn_distant_harbor_air_traffic(ocean_root, anim_handles)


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
	var white_super := District07Dressing.make_harbor_ship_hull_mat(Color("#b6bec6"), 0.36, 0.24, 2.0, 0.22)
	var dark_steel := District07Dressing.make_harbor_ship_hull_mat(Color("#25303c"), 0.44, 0.28, 0.0, 0.22)
	var deck_gray := District07Dressing.make_harbor_ship_hull_mat(Color("#36444e"), 0.48, 0.26, 0.0, 0.22)
	var bridge_glass := _make_marine_glass(Color("#0c1c2a"), 0.03)
	var orange_boat := _make_matte(Color("#d85224"), 0.44, 0.14)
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

	# Sculpted Bulbous Bow, Bow Mooring Winch, Hawsepipe Anchor & Forward Mast
	_add_cyl(ship, "BulbousBow", 1.15, 1.30, 4.4, Vector3(facing_dir * (hl * 1.01), 0.35, 0.0), Vector3(0.0, 0.0, -90.0 * facing_dir), red_hull, 12, false)
	var fore_x := facing_dir * (hl * 0.86)
	_add_cyl(ship, "ForeMast", 0.12, 0.22, 7.6, Vector3(fore_x, 11.4, 0.0), Vector3.ZERO, white_super, 8, false)
	_add_box(ship, "ForeMastCross", Vector3(0.18, 0.14, 2.8), Vector3(fore_x, 13.6, 0.0), white_super, false)
	_add_box(ship, "BowWinchDrum", Vector3(1.8, 0.95, 2.2), Vector3(facing_dir * (hl * 0.82), 8.2, 0.0), dark_steel, false)
	_add_box(ship, "BowBreakwater", Vector3(0.45, 1.35, beam_m * 0.42), Vector3(facing_dir * (hl * 0.76), 8.3, 0.0), navy_hull, false)
	_add_box(ship, "ForeAnchor", Vector3(0.65, 0.95, 0.22), Vector3(facing_dir * (hl * 0.80), 5.6, hb * 0.64), dark_steel, false)
	var fore_nav := _make_emissive(Color("#ffe6a0"), Color("#ffbe54"), 2.4)
	_add_box(ship, "ForeMastLight", Vector3(0.32, 0.32, 0.32), Vector3(fore_x, 15.2, 0.0), fore_nav, false)

	# Fine Architectural White Gunwale Railings + Stanchions along camera-facing deck edge
	var rail_len := length_m * 0.72
	_add_box(ship, "DeckRailTop", Vector3(rail_len, 0.08, 0.08), Vector3(-facing_dir * hl * 0.12, 7.85, hb * 0.98), white_super, false)
	_add_box(ship, "DeckRailMid", Vector3(rail_len, 0.06, 0.06), Vector3(-facing_dir * hl * 0.12, 7.42, hb * 0.98), white_super, false)
	for ri in range(12):
		var rx := lerpf(-hl * 0.84, hl * 0.56, float(ri) / 11.0) * facing_dir
		_add_box(ship, "RailPost_%d" % ri, Vector3(0.07, 0.95, 0.07), Vector3(rx, 7.38, hb * 0.98), white_super, false)

	# Sculpted Tiered White Bridge Superstructure (aft) with Fine Architectural Craftsmanship:
	# Dark steel recessed window frames, exterior angled zig-zag side stairs, full perimeter deck railings,
	# white marine satcom radome, rotating radar bar, rust drip streaks & orange gravity-davit lifeboats!
	var br_x := -facing_dir * (hl * 0.66)
	var rust_streak_mat := _make_matte(Color("#5c2d1b"), 0.88, 0.14)
	_add_box(ship, "BridgeTier1", Vector3(9.8, 3.3, beam_m * 0.84), Vector3(br_x, 8.65, 0.0), white_super, false)
	_add_box(ship, "BridgeTier2", Vector3(8.2, 2.9, beam_m * 0.76), Vector3(br_x + facing_dir * 0.35, 11.75, 0.0), white_super, false)
	_add_box(ship, "BridgeTier3", Vector3(6.8, 2.5, beam_m * 0.68), Vector3(br_x + facing_dir * 0.55, 14.45, 0.0), white_super, false)
	# Sleek Overhanging Navigation Bridge Wings with sun-visor brow & recessed dark steel window frames!
	_add_box(ship, "BridgeWings", Vector3(3.6, 2.05, beam_m + 3.4), Vector3(br_x + facing_dir * 1.85, 16.65, 0.0), white_super, false)
	_add_box(ship, "BridgeWingFrameTop", Vector3(3.75, 0.16, beam_m + 3.55), Vector3(br_x + facing_dir * 1.92, 17.68, 0.0), dark_steel, false)
	_add_box(ship, "BridgeWingBrow", Vector3(4.15, 0.12, beam_m + 3.65), Vector3(br_x + facing_dir * 2.08, 17.52, 0.0), white_super, false)
	_add_box(ship, "BridgeWingGlass", Vector3(2.95, 0.78, beam_m + 3.46), Vector3(br_x + facing_dir * 2.02, 16.86, 0.0), bridge_glass, false)
	# Vertical steel bridge wing window mullions & dark steel lower sill
	_add_box(ship, "BridgeWingSill", Vector3(3.15, 0.12, beam_m + 3.54), Vector3(br_x + facing_dir * 2.02, 16.44, 0.0), dark_steel, false)
	for wm_i in range(5):
		var wmx := br_x + facing_dir * (0.85 + float(wm_i) * 0.58)
		_add_box(ship, "BridgeWingMull_%d" % wm_i, Vector3(0.11, 0.82, 0.12), Vector3(wmx, 16.86, (beam_m + 3.50) * 0.5), dark_steel, false)

	# Dark steel framed cabin window strips, rust drip streaks under scuppers, & full deck railings with stanchions!
	for wy_idx in range(3):
		var wy := 8.85 + float(wy_idx) * 2.95
		var ww := 7.0 - float(wy_idx) * 1.1
		var tier_cx := br_x + facing_dir * float(wy_idx) * 0.22
		var wz := beam_m * (0.42 - float(wy_idx) * 0.04) + 0.06
		# Recessed dark steel window frame (top lintel, bottom sill, glass recess, vertical mullions)
		_add_box(ship, "BridgeWinFrameTop_%d" % wy_idx, Vector3(ww + 0.22, 0.10, 0.16), Vector3(tier_cx, wy + 0.28, wz + 0.03), dark_steel, false)
		_add_box(ship, "BridgeWinFrameBot_%d" % wy_idx, Vector3(ww + 0.22, 0.10, 0.16), Vector3(tier_cx, wy - 0.28, wz + 0.03), dark_steel, false)
		_add_box(ship, "BridgeWinStrip_%d" % wy_idx, Vector3(ww, 0.46, 0.08), Vector3(tier_cx, wy, wz), bridge_glass, false)
		for mi in range(7):
			var mx := tier_cx + lerpf(-ww * 0.48, ww * 0.48, float(mi) / 6.0)
			_add_box(ship, "BridgeMull_%d_%d" % [wy_idx, mi], Vector3(0.12, 0.56, 0.15), Vector3(mx, wy, wz + 0.03), dark_steel, false)
			# Subtle rust drip streak beneath window sills/scuppers on alternating bays
			if (mi + wy_idx) % 2 == 0:
				_add_box(ship, "BridgeRustDrip_%d_%d" % [wy_idx, mi], Vector3(0.16, 0.68, 0.03), Vector3(mx + 0.24, wy - 0.68, wz + 0.01), rust_streak_mat, false)
		# Crisp two-bar exterior steel balcony railing + vertical stanchions along each bridge tier
		var rail_y := wy - 1.02
		var rail_w := ww + 2.2
		_add_box(ship, "BridgeDeckRailTop_%d" % wy_idx, Vector3(rail_w, 0.075, 0.075), Vector3(tier_cx, rail_y + 0.34, wz + 0.28), dark_steel, false)
		_add_box(ship, "BridgeDeckRailMid_%d" % wy_idx, Vector3(rail_w, 0.055, 0.055), Vector3(tier_cx, rail_y + 0.06, wz + 0.28), dark_steel, false)
		for sp_i in range(7):
			var spx := tier_cx + lerpf(-rail_w * 0.48, rail_w * 0.48, float(sp_i) / 6.0)
			_add_box(ship, "BridgeRailPost_%d_%d" % [wy_idx, sp_i], Vector3(0.06, 0.72, 0.06), Vector3(spx, rail_y + 0.02, wz + 0.28), dark_steel, false)

	# Exterior Angled Zig-Zag Steel Side Stairways connecting Tier 1 -> Tier 2 -> Tier 3 -> Bridge Wing!
	for st_i in range(3):
		var st_y0 := 7.6 + float(st_i) * 2.95
		var st_z := beam_m * (0.43 - float(st_i) * 0.04) + 0.26
		var st_dir := 1.0 if (st_i % 2 == 0) else -1.0
		var st_x := br_x - facing_dir * (3.35 - float(st_i) * 0.42)
		var stringer_a := _add_box(ship, "ExtStairStringerA_%d" % st_i, Vector3(0.14, 3.6, 0.14), Vector3(st_x, st_y0 + 1.45, st_z), dark_steel, false)
		stringer_a.rotation_degrees.z = 34.0 * st_dir * facing_dir
		var stringer_b := _add_box(ship, "ExtStairStringerB_%d" % st_i, Vector3(0.14, 3.6, 0.14), Vector3(st_x, st_y0 + 1.45, st_z + 0.38), dark_steel, false)
		stringer_b.rotation_degrees.z = 34.0 * st_dir * facing_dir
		var stair_handrail := _add_box(ship, "ExtStairRail_%d" % st_i, Vector3(0.065, 3.5, 0.065), Vector3(st_x, st_y0 + 2.18, st_z + 0.38), white_super, false)
		stair_handrail.rotation_degrees.z = 34.0 * st_dir * facing_dir
		# Stair landing plate at top of each flight
		_add_box(ship, "ExtStairLanding_%d" % st_i, Vector3(1.15, 0.12, 0.62), Vector3(st_x - st_dir * facing_dir * 0.95, st_y0 + 2.75, st_z + 0.18), dark_steel, false)

	# Dark Steel Watertight Cabin Doors + Circular Porthole Frames + Inflatable Life-Raft Canisters
	_add_box(ship, "BridgeDoor1", Vector3(0.92, 1.92, 0.16), Vector3(br_x + facing_dir * 3.1, 8.28, beam_m * 0.43), dark_steel, false)
	_add_box(ship, "BridgeDoor2", Vector3(0.86, 1.84, 0.16), Vector3(br_x + facing_dir * 2.6, 11.22, beam_m * 0.39), dark_steel, false)
	for lr_i in range(3):
		var lrx := br_x + facing_dir * (-2.6 + float(lr_i) * 1.45)
		_add_cyl(ship, "LifeRaftCanister_%d" % lr_i, 0.24, 0.24, 0.78, Vector3(lrx, 7.65, beam_m * 0.46), Vector3(0.0, 0.0, 90.0), white_super, 8, false)

	# Orange Enclosed Lifeboats mounted in twin angled steel gravity davits + steel cable falls!
	for lb_i in range(2):
		var lbx := br_x + facing_dir * (float(lb_i) * 3.5 - 1.55)
		var lbz := beam_m * 0.49
		_add_cyl(ship, "LifeboatHull_%d" % lb_i, 0.66, 0.66, 3.0, Vector3(lbx, 8.95, lbz), Vector3(0.0, 0.0, 90.0), orange_boat, 10, false)
		_add_box(ship, "LifeboatCanopy_%d" % lb_i, Vector3(2.2, 0.34, 0.78), Vector3(lbx, 9.48, lbz), white_super, false)
		_add_box(ship, "LifeboatWin_%d" % lb_i, Vector3(1.5, 0.18, 0.84), Vector3(lbx, 9.52, lbz), bridge_glass, false)
		for dav_s: float in [-1.18, 1.18]:
			var dav := _add_box(ship, "LifeboatDavit_%d_%d" % [lb_i, int(dav_s * 10)], Vector3(0.16, 1.95, 0.18), Vector3(lbx + dav_s, 9.45, lbz - 0.18), dark_steel, false)
			dav.rotation_degrees.x = 18.0
			_add_box(ship, "LifeboatDavitArm_%d_%d" % [lb_i, int(dav_s * 10)], Vector3(0.14, 0.16, 0.92), Vector3(lbx + dav_s, 10.32, lbz - 0.04), dark_steel, false)
			_add_cyl(ship, "LifeboatFall_%d_%d" % [lb_i, int(dav_s * 10)], 0.03, 0.03, 1.15, Vector3(lbx + dav_s, 9.75, lbz + 0.05), Vector3.ZERO, dark_steel, 6, false)

	# Port/Starboard Nav Lights + Lattice Radar Mast + Rotating Radar Scanner + White Marine Satcom Radome!
	var nav_red := _make_emissive(Color("#ff4444"), Color("#ff2222"), 2.6)
	var nav_green := _make_emissive(Color("#44ff88"), Color("#22e866"), 2.6)
	_add_box(ship, "NavLightNear", Vector3(0.38, 0.38, 0.38), Vector3(br_x + facing_dir * 2.2, 17.85, (beam_m + 3.2) * 0.5), nav_green if facing_dir > 0.0 else nav_red, false)
	_add_box(ship, "NavLightFar", Vector3(0.38, 0.38, 0.38), Vector3(br_x + facing_dir * 2.2, 17.85, -(beam_m + 3.2) * 0.5), nav_red if facing_dir > 0.0 else nav_green, false)

	# White Spherical Marine Satcom Radome on Steel Pedestal atop Bridge Roof!
	var radome_x := br_x - facing_dir * 0.65
	_add_cyl(ship, "SatcomPedestal", 0.34, 0.44, 1.25, Vector3(radome_x, 18.25, 1.65), Vector3.ZERO, dark_steel, 10, false)
	var radome_sp := SphereMesh.new()
	radome_sp.radius = 0.95
	radome_sp.height = 1.90
	radome_sp.radial_segments = 14
	radome_sp.rings = 8
	_add_mesh(ship, "SatcomRadome", radome_sp, Vector3(radome_x, 19.55, 1.65), white_super, false)
	# Secondary compact radome dome on opposite wing
	var radome_sp2 := SphereMesh.new()
	radome_sp2.radius = 0.62
	radome_sp2.height = 1.24
	radome_sp2.radial_segments = 12
	radome_sp2.rings = 6
	_add_cyl(ship, "SatcomPedestal2", 0.22, 0.30, 0.95, Vector3(radome_x + facing_dir * 1.35, 18.10, -1.85), Vector3.ZERO, dark_steel, 8, false)
	_add_mesh(ship, "SatcomRadome2", radome_sp2, Vector3(radome_x + facing_dir * 1.35, 19.02, -1.85), white_super, false)

	_add_cyl(ship, "RadarMast", 0.16, 0.34, 6.4, Vector3(br_x + facing_dir * 0.9, 20.7, 0.0), Vector3.ZERO, white_super, 8, false)
	_add_box(ship, "RadarMastPlatform", Vector3(1.4, 0.14, 1.8), Vector3(br_x + facing_dir * 0.9, 21.1, 0.0), dark_steel, false)
	_add_box(ship, "MastYardarm", Vector3(0.16, 0.14, 4.8), Vector3(br_x + facing_dir * 0.9, 21.9, 0.0), white_super, false)
	var radar_piv := Node3D.new()
	radar_piv.name = "RadarSpinner"
	radar_piv.position = Vector3(br_x + facing_dir * 0.9, 23.1, 0.0)
	ship.add_child(radar_piv)
	_add_box(radar_piv, "RadarBar", Vector3(3.8, 0.22, 0.28), Vector3.ZERO, white_super, false)
	_add_box(radar_piv, "RadarHub", Vector3(0.42, 0.38, 0.42), Vector3(0.0, -0.18, 0.0), dark_steel, false)
	anim_handles["radars"].append(radar_piv)
	var mast_red := _make_emissive(Color("#ff4d42"), Color("#ff2b1f"), 2.8)
	_add_box(ship, "MastBeacon", Vector3(0.34, 0.34, 0.34), Vector3(br_x + facing_dir * 0.9, 24.0, 0.0), mast_red, false)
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


static func _spawn_coastal_pilot_launch(parent: Node, node_name: String, pos: Vector3, facing_dir: float, cabin_accent: Color, mats: Dictionary) -> Node3D:
	## Low-profile realistic Coastal Pilot / Harbor Motor Launch (replaces paper-triangle sailboat
	## and blank fiberglass yachts): textured dark-navy PBR steel hull, black rubber gunwale rub-rail,
	## weathered wheelhouse with wrap-around tinted glass, orange/teal pilot stripe, radar arch & V-wake!
	var launch := Node3D.new()
	launch.name = node_name
	launch.position = pos
	launch.add_to_group("d07_pleasure_vessels")
	parent.add_child(launch)

	var hull_mat := mats["ship_hull_navy"] as Material
	var cabin_mat := District07Dressing.make_harbor_ship_hull_mat(cabin_accent, 0.28, 0.36, 0.0, 0.18)
	var white_trim := District07Dressing.make_harbor_ship_hull_mat(Color("#c4cbd2"), 0.24, 0.36, 2.0, 0.18)
	var deck_mat := District07Dressing.make_harbor_ship_hull_mat(Color("#323f48"), 0.42, 0.36, 0.0, 0.18)
	var dark_glass := _make_marine_glass(Color("#0e1e2b"), 0.10)
	var rubber_mat := _make_matte(Color("#121518"), 0.88, 0.06)
	var steel_mat := _make_matte(Color("#586672"), 0.36, 0.78)
	var nav_amber := _make_emissive(Color("#ffd278"), Color("#ff9c2a"), 2.2)

	# Low-profile 13.5m tapered harbor pilot launch ArrayMesh hull
	var stations := [
		{"x": -6.6, "z_bot": 1.45, "z_top": 1.75, "y_bot": -0.35, "y_top": 1.15},
		{"x": -2.6, "z_bot": 1.70, "z_top": 2.05, "y_bot": -0.35, "y_top": 1.32},
		{"x":  1.8, "z_bot": 1.40, "z_top": 1.85, "y_bot": -0.32, "y_top": 1.55},
		{"x":  5.0, "z_bot": 0.62, "z_top": 1.02, "y_bot": -0.22, "y_top": 1.82},
		{"x":  7.2, "z_bot": 0.08, "z_top": 0.16, "y_bot":  0.00, "y_top": 2.05},
	]
	_add_mesh(launch, "LaunchHull", _build_lofted_hull_band(stations, facing_dir, 0.22), Vector3.ZERO, hull_mat)
	_add_mesh(launch, "LaunchDeck", _build_lofted_deck_cap(stations, facing_dir), Vector3.ZERO, deck_mat)

	# Heavy black rubber D-fender gunwale rub-rail along camera-facing sheer
	_add_box(launch, "RubRail", Vector3(11.4, 0.22, 0.24), Vector3(-facing_dir * 0.6, 1.24, 1.98), rubber_mat, false)
	for fi in range(4):
		var fx := lerpf(-4.6, 2.8, float(fi) / 3.0) * facing_dir
		_add_cyl(launch, "LaunchFender_%d" % fi, 0.20, 0.20, 0.58, Vector3(fx, 0.92, 2.06), Vector3.ZERO, rubber_mat, 8, false)

	# Low-profile Pilot Wheelhouse with reverse-raked tinted windshield & orange/teal cabin livery
	_add_box(launch, "PilotCabinBase", Vector3(5.2, 1.15, 2.75), Vector3(-facing_dir * 1.1, 1.95, 0.0), cabin_mat, false)
	_add_box(launch, "PilotCabinTop", Vector3(4.6, 0.85, 2.50), Vector3(-facing_dir * 1.2, 2.75, 0.0), white_trim, false)
	var wind := _add_box(launch, "PilotWindshield", Vector3(0.45, 0.78, 2.42), Vector3(facing_dir * 1.12, 2.74, 0.0), dark_glass, false)
	wind.rotation_degrees.z = 14.0 * facing_dir
	_add_box(launch, "PilotSideGlass", Vector3(3.8, 0.54, 2.58), Vector3(-facing_dir * 1.2, 2.76, 0.0), dark_glass, false)
	_add_box(launch, "PilotRoofVisor", Vector3(5.0, 0.14, 2.68), Vector3(-facing_dir * 1.15, 3.24, 0.0), cabin_mat, false)

	# Slender Mast, Radar Scanner, Bow Safety Rail & Navigation Lights
	_add_cyl(launch, "PilotMast", 0.06, 0.09, 2.4, Vector3(-facing_dir * 1.6, 4.35, 0.0), Vector3.ZERO, steel_mat, 8, false)
	_add_box(launch, "PilotRadar", Vector3(1.15, 0.14, 0.18), Vector3(-facing_dir * 1.6, 4.92, 0.0), white_trim, false)
	_add_box(launch, "PilotBeacon", Vector3(0.18, 0.18, 0.18), Vector3(-facing_dir * 1.6, 5.62, 0.0), nav_amber, false)
	_add_box(launch, "BowGrabRailN", Vector3(4.4, 0.05, 0.05), Vector3(facing_dir * 3.8, 2.08, 0.96), steel_mat, false)
	_add_box(launch, "BowGrabRailF", Vector3(4.4, 0.05, 0.05), Vector3(facing_dir * 3.8, 2.08, -0.96), steel_mat, false)

	var wake := _add_mesh(launch, "LaunchVWake", _build_v_wake_mesh(15.0, 1.35, 3.8), Vector3(-facing_dir * 6.7, 0.04, 0.0), _make_v_wake_mat(0.54))
	if facing_dir < 0.0:
		wake.scale.x = -1.0
	return launch


static func _spawn_harbor_tugboat(parent: Node, node_name: String, pos: Vector3, facing_dir: float, mats: Dictionary) -> Node3D:
	## Stocky working red-and-black PBR harbor tugboat with lofted wide-beam hull (PaintedMetal004),
	## row of rubber tire fenders along gunwale, weathered steel wheelhouse with dark tinted glass,
	## slender mast, port/starboard nav lights, twin angled exhaust stacks & gentle wake!
	var tug := Node3D.new()
	tug.name = node_name
	tug.position = pos
	tug.add_to_group("d07_tugboats")
	parent.add_child(tug)

	var red_mat := mats["ship_hull_red"] as Material
	var black_mat := District07Dressing.make_harbor_ship_hull_mat(Color("#1e252d"), 0.44, 0.34, 0.0, 0.18)
	var white_mat := District07Dressing.make_harbor_ship_hull_mat(Color("#c0c7ce"), 0.34, 0.34, 2.0, 0.18)
	var deck_mat := District07Dressing.make_harbor_ship_hull_mat(Color("#344440"), 0.46, 0.34, 0.0, 0.18)
	var glass_mat := _make_marine_glass(Color("#0f202c"), 0.16)
	var rubber_mat := _make_matte(Color("#111316"), 0.88, 0.06)
	var nav_red := _make_emissive(Color("#ff463c"), Color("#ff241c"), 2.4)
	var nav_grn := _make_emissive(Color("#46f28a"), Color("#24dc6c"), 2.4)
	var mast_warm := _make_emissive(Color("#ffe29a"), Color("#ffba4c"), 2.2)

	var stations := [
		{"x": -6.2, "z_bot": 1.95, "z_top": 2.35, "y_bot": -0.40, "y_top": 1.75},
		{"x": -2.0, "z_bot": 2.35, "z_top": 2.75, "y_bot": -0.45, "y_top": 1.85},
		{"x":  2.5, "z_bot": 2.15, "z_top": 2.60, "y_bot": -0.40, "y_top": 2.15},
		{"x":  5.6, "z_bot": 1.15, "z_top": 1.65, "y_bot": -0.30, "y_top": 2.55},
		{"x":  7.0, "z_bot": 0.22, "z_top": 0.48, "y_bot": -0.15, "y_top": 2.75},
	]
	_add_mesh(tug, "TugHull", _build_lofted_hull_band(stations, facing_dir, 0.22), Vector3.ZERO, red_mat)
	_add_mesh(tug, "TugDeck", _build_lofted_deck_cap(stations, facing_dir), Vector3.ZERO, deck_mat)
	# Heavy black push-bow bumper & row of cylindrical rubber tire fenders along hull side!
	_add_cyl(tug, "PushBowFender", 0.52, 0.56, 2.35, Vector3(facing_dir * 6.95, 1.75, 0.0), Vector3.ZERO, rubber_mat, 10, false)
	for fi in range(6):
		var fx := lerpf(-4.8, 3.8, float(fi) / 5.0) * facing_dir
		_add_cyl(tug, "SideTire_%d" % fi, 0.34, 0.34, 0.26, Vector3(fx, 1.32, 2.72), Vector3(90.0, 0.0, 0.0), rubber_mat, 10, false)

	# Weathered PBR Deckhouse, Elevated Wheelhouse with Wrap-Around Glass, Twin Exhaust Stacks, Mast & Nav Lights
	_add_box(tug, "Deckhouse", Vector3(5.6, 2.0, 3.6), Vector3(-facing_dir * 0.4, 2.88, 0.0), white_mat, false)
	_add_box(tug, "Wheelhouse", Vector3(3.4, 1.80, 2.85), Vector3(facing_dir * 0.8, 4.72, 0.0), white_mat, false)
	_add_box(tug, "WheelhouseGlass", Vector3(3.52, 0.68, 2.98), Vector3(facing_dir * 0.85, 4.92, 0.0), glass_mat, false)
	_add_box(tug, "WheelhouseVisor", Vector3(3.8, 0.16, 3.22), Vector3(facing_dir * 0.9, 5.68, 0.0), red_mat, false)
	_add_box(tug, "TugNavNear", Vector3(0.24, 0.24, 0.24), Vector3(facing_dir * 1.4, 5.50, 1.54), nav_grn if facing_dir > 0.0 else nav_red, false)
	_add_box(tug, "TugNavFar", Vector3(0.24, 0.24, 0.24), Vector3(facing_dir * 1.4, 5.50, -1.54), nav_red if facing_dir > 0.0 else nav_grn, false)
	for sz: float in [-0.85, 0.85]:
		_add_cyl(tug, "TugStack_%d" % int(sz * 100), 0.26, 0.32, 2.6, Vector3(-facing_dir * 1.9, 4.95, sz), Vector3(0.0, 0.0, 10.0 * facing_dir), black_mat, 8, false)
	_add_cyl(tug, "TugMast", 0.07, 0.11, 3.4, Vector3(facing_dir * 0.6, 7.35, 0.0), Vector3.ZERO, white_mat, 8, false)
	_add_box(tug, "TugMastCross", Vector3(0.10, 0.10, 1.65), Vector3(facing_dir * 0.6, 8.20, 0.0), white_mat, false)
	_add_box(tug, "TugMastLight", Vector3(0.22, 0.22, 0.22), Vector3(facing_dir * 0.6, 9.05, 0.0), mast_warm, false)
	# Aft towing winch & coiled hawser
	_add_cyl(tug, "TowWinch", 0.44, 0.44, 1.4, Vector3(-facing_dir * 4.2, 2.30, 0.0), Vector3(90.0, 0.0, 0.0), _make_matte(Color("#c66824"), 0.64, 0.22), 10, false)

	var wake := _add_mesh(tug, "TugWake", _build_v_wake_mesh(16.0, 2.1, 4.8), Vector3(-facing_dir * 6.3, 0.05, 0.0), _make_v_wake_mat(0.54))
	if facing_dir < 0.0:
		wake.scale.x = -1.0
	return tug


# ==============================================================================
# SCULPTED LAYER 3-4 VESSELS: SLEEK DISTANT CRUISE LINER & BULK TANKER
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
	## Sleek Distant Horizon Cruise Liner (strictly Z <= -125, scaled ~55% smaller than before!):
	## Uses dedicated shaders/d07_ship_hull.gdshader (hull_mode = 1) rendering dark-navy/pearl-white
	## hull plating, ultra-fine dark-tinted glass deck bands, delicate hairline balcony shadows,
	## slender proportional twin funnels & coastal sunrise mist fade — NEVER a giant striped wall!
	var liner := Node3D.new()
	liner.name = ship_name
	liner.position = pos
	liner.rotation_degrees.y = yaw_deg
	liner.add_to_group("d07_cruise_liners")
	parent.add_child(liner)

	var cruise_hull_navy := District07Dressing.make_harbor_ship_hull_mat(Color("#1c324a"), 0.18, 0.18, 0.0, 0.58)
	var cruise_boot_red := District07Dressing.make_harbor_ship_hull_mat(Color("#7a2c2b"), 0.22, 0.18, 0.0, 0.58)
	var cruise_white := District07Dressing.make_harbor_ship_hull_mat(Color("#cfd4da"), 0.12, 0.20, 0.0, 0.62)
	var cruise_decks := District07Dressing.make_harbor_ship_hull_mat(Color("#24394f"), 0.10, 0.22, 1.0, 0.62, Color("#cfd5dc"), 1.38)
	var glass_band := _make_marine_glass(Color("#122436"), 0.06)
	var funnel_navy := District07Dressing.make_harbor_ship_hull_mat(Color("#1b3048"), 0.14, 0.22, 0.0, 0.60)
	var teak_deck := District07Dressing.make_harbor_ship_hull_mat(Color("#6b5542"), 0.20, 0.24, 0.0, 0.62)

	var hl := length_m * 0.5
	var hb := beam_m * 0.5

	# 1. Sleek Low-Slung Lofted Hull (crimson waterline -> dark navy hull -> pearl-white sheer)
	var boot_st := [
		{"x": -hl * 0.95, "z_bot": hb * 0.60, "z_top": hb * 0.72, "y_bot": -0.5, "y_top": 0.95},
		{"x": -hl * 0.60, "z_bot": hb * 0.90, "z_top": hb * 0.96, "y_bot": -0.5, "y_top": 0.95},
		{"x":  hl * 0.42, "z_bot": hb * 0.92, "z_top": hb * 0.98, "y_bot": -0.5, "y_top": 0.95},
		{"x":  hl * 0.76, "z_bot": hb * 0.56, "z_top": hb * 0.68, "y_bot": -0.5, "y_top": 1.02},
		{"x":  hl * 0.98, "z_bot": 0.08,      "z_top": 0.14,      "y_bot": -0.2, "y_top": 1.15},
	]
	_add_mesh(liner, "CruiseBootMesh", _build_lofted_hull_band(boot_st, 1.0, 0.14), Vector3.ZERO, cruise_boot_red)

	var navy_st := [
		{"x": -hl * 0.97, "z_bot": hb * 0.72, "z_top": hb * 0.80, "y_bot": 0.95, "y_top": 2.95},
		{"x": -hl * 0.60, "z_bot": hb * 0.96, "z_top": hb * 1.00, "y_bot": 0.95, "y_top": 2.85},
		{"x":  hl * 0.42, "z_bot": hb * 0.98, "z_top": hb * 1.02, "y_bot": 0.95, "y_top": 2.85},
		{"x":  hl * 0.78, "z_bot": hb * 0.68, "z_top": hb * 0.82, "y_bot": 1.02, "y_top": 3.20},
		{"x":  hl * 1.02, "z_bot": 0.14,      "z_top": 0.22,      "y_bot": 1.15, "y_top": 3.65},
	]
	_add_mesh(liner, "CruiseNavyHull", _build_lofted_hull_band(navy_st, 1.0, 0.14), Vector3.ZERO, cruise_hull_navy)

	var white_hull_st := [
		{"x": -hl * 0.98, "z_bot": hb * 0.80, "z_top": hb * 0.86, "y_bot": 2.95, "y_top": 4.45},
		{"x": -hl * 0.60, "z_bot": hb * 1.00, "z_top": hb * 1.02, "y_bot": 2.85, "y_top": 4.35},
		{"x":  hl * 0.44, "z_bot": hb * 1.02, "z_top": hb * 1.04, "y_bot": 2.85, "y_top": 4.45},
		{"x":  hl * 0.80, "z_bot": hb * 0.82, "z_top": hb * 0.92, "y_bot": 3.20, "y_top": 4.95},
		{"x":  hl * 1.06, "z_bot": 0.22,      "z_top": 0.26,      "y_bot": 3.65, "y_top": 5.55},
	]
	_add_mesh(liner, "CruiseWhiteSheer", _build_lofted_hull_band(white_hull_st, 1.0, 0.14), Vector3.ZERO, cruise_white)
	_add_mesh(liner, "CruiseForeDeck", _build_lofted_deck_cap(white_hull_st, 1.0), Vector3.ZERO, teak_deck)

	# 2. Refined Stepped Superstructure Blocks shaded by d07_ship_hull.gdshader (ultra-fine dark glass deck bands & hairline balconies!)
	_add_box(liner, "SuperTierLower", Vector3(length_m * 0.72, 2.85, beam_m * 0.88), Vector3(-hl * 0.14, 5.75, 0.0), cruise_decks, false)
	_add_box(liner, "SuperTierMid", Vector3(length_m * 0.62, 2.75, beam_m * 0.78), Vector3(-hl * 0.18, 8.45, 0.0), cruise_decks, false)
	_add_box(liner, "SuperTierUpper", Vector3(length_m * 0.44, 1.55, beam_m * 0.64), Vector3(-hl * 0.20, 10.55, 0.0), cruise_decks, false)

	# Sleek Forward Bridge Wing & Curved Observation Lounge
	_add_box(liner, "CruiseNavBridge", Vector3(3.6, 1.05, beam_m + 2.2), Vector3(hl * 0.34, 8.2, 0.0), cruise_white, false)
	_add_box(liner, "CruiseNavGlass", Vector3(3.1, 0.42, beam_m + 2.30), Vector3(hl * 0.36, 8.32, 0.0), glass_band, false)
	_add_cyl(liner, "ObsDomeBase", 2.8, 3.2, 1.0, Vector3(hl * 0.14, 11.4, 0.0), Vector3.ZERO, cruise_white, 14, false)
	_add_cyl(liner, "ObsDomeGlass", 2.9, 3.0, 0.52, Vector3(hl * 0.14, 11.5, 0.0), Vector3.ZERO, glass_band, 14, false)

	# 3. Slender Proportional Tapered Twin Funnels (subtle 6-deg rake, ZERO crooked blocks!)
	for fi in range(2):
		var fx := -hl * 0.26 - float(fi) * 8.2
		var fun := Node3D.new()
		fun.name = "CruiseFunnel_%d" % fi
		fun.position = Vector3(fx, 12.6, 0.0)
		fun.rotation_degrees.z = 6.0
		liner.add_child(fun)
		_add_cyl(fun, "FunnelCasing", 0.82, 1.22, 3.2, Vector3.ZERO, Vector3.ZERO, funnel_navy, 12, false)
		_add_cyl(fun, "FunnelBand", 0.98, 1.06, 0.38, Vector3(0.0, 0.45, 0.0), Vector3.ZERO, cruise_white, 12, false)
		_add_cyl(fun, "FunnelCap", 0.72, 0.84, 0.45, Vector3(0.0, 1.78, 0.0), Vector3.ZERO, cruise_white, 12, false)

	_add_cyl(liner, "CruiseForeMast", 0.10, 0.18, 4.6, Vector3(hl * 0.32, 11.2, 0.0), Vector3.ZERO, cruise_white, 8, false)
	var mast_beac := _make_emissive(Color("#ff584a"), Color("#ff3224"), 2.0)
	_add_box(liner, "CruiseMastBeacon", Vector3(0.32, 0.32, 0.32), Vector3(hl * 0.32, 13.6, 0.0), mast_beac, false)
	anim_handles["beacon_mats"].append(mast_beac)

	# Soft Distant White V-Wake blending into sunlit horizon water
	_add_mesh(liner, "CruiseVWake", _build_v_wake_mesh(34.0, hb * 0.80, hb * 1.95), Vector3(-hl * 0.96, 0.06, 0.0), _make_v_wake_mat(0.36))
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
	## Distant Underway Oil Tanker / Bulk Carrier shaded with weathered PBR marine steel & sunrise mist!
	var tanker := Node3D.new()
	tanker.name = ship_name
	tanker.position = pos
	tanker.add_to_group("d07_cargo_ships")
	parent.add_child(tanker)

	var hull_dark := District07Dressing.make_harbor_ship_hull_mat(Color("#28303b"), 0.48, 0.18, 0.0, 0.50)
	var deck_rust := District07Dressing.make_harbor_ship_hull_mat(Color("#66382c"), 0.56, 0.22, 0.0, 0.50)
	var white_super := District07Dressing.make_harbor_ship_hull_mat(Color("#b6bec6"), 0.34, 0.24, 2.0, 0.52)
	var pipe_silver := District07Dressing.make_harbor_ship_hull_mat(Color("#7c8a98"), 0.28, 0.28, 0.0, 0.50)
	var glass_mat := _make_marine_glass(Color("#122430"), 0.12)

	var hl := length_m * 0.5
	var hb := beam_m * 0.5
	var st := [
		{"x": -hl,        "z_bot": hb * 0.62, "z_top": hb * 0.78, "y_bot": -0.5, "y_top": 4.4},
		{"x": -hl * 0.72, "z_bot": hb * 0.94, "z_top": hb * 1.00, "y_bot": -0.5, "y_top": 4.2},
		{"x":  hl * 0.55, "z_bot": hb * 0.94, "z_top": hb * 1.00, "y_bot": -0.5, "y_top": 4.2},
		{"x":  hl * 0.85, "z_bot": hb * 0.46, "z_top": hb * 0.64, "y_bot": -0.5, "y_top": 5.2},
		{"x":  hl * 1.02, "z_bot": 0.12,      "z_top": 0.20,      "y_bot": -0.2, "y_top": 5.8},
	]
	_add_mesh(tanker, "TankerHull", _build_lofted_hull_band(st, facing_dir, 0.11), Vector3.ZERO, hull_dark)
	_add_mesh(tanker, "TankerDeck", _build_lofted_deck_cap(st, facing_dir), Vector3.ZERO, deck_rust)

	for pz: float in [-1.6, 0.0, 1.6]:
		_add_cyl(tanker, "DeckPipe_%d" % int(pz * 10), 0.30, 0.30, length_m * 0.64, Vector3(facing_dir * 4.5, 4.70, pz), Vector3(0.0, 0.0, 90.0), pipe_silver, 8, false)
	for cx: float in [-6.5, 13.5]:
		_add_cyl(tanker, "HoseCrane_%d" % int(cx), 0.36, 0.48, 5.4, Vector3(facing_dir * cx, 7.0, 0.0), Vector3.ZERO, white_super, 8, false)
		var arm := _add_box(tanker, "HoseArm_%d" % int(cx), Vector3(8.0, 0.36, 0.36), Vector3(facing_dir * (cx + 3.2), 9.8, 0.0), white_super, false)
		arm.rotation_degrees.z = 22.0 * facing_dir

	var br_x := -facing_dir * (hl * 0.72)
	_add_box(tanker, "TankerBridge1", Vector3(9.2, 5.4, beam_m * 0.76), Vector3(br_x, 7.0, 0.0), white_super, false)
	_add_box(tanker, "TankerBridge2", Vector3(5.8, 3.8, beam_m * 0.60), Vector3(br_x + facing_dir * 0.7, 11.4, 0.0), white_super, false)
	_add_box(tanker, "TankerWings", Vector3(2.8, 1.5, beam_m + 2.6), Vector3(br_x + facing_dir * 1.9, 13.5, 0.0), white_super, false)
	_add_box(tanker, "TankerGlass", Vector3(2.4, 0.56, beam_m + 2.72), Vector3(br_x + facing_dir * 2.0, 13.6, 0.0), glass_mat, false)
	_add_cyl(tanker, "TankerFunnel", 1.3, 1.75, 4.6, Vector3(br_x - facing_dir * 3.8, 11.8, 0.0), Vector3(0.0, 0.0, 8.0 * facing_dir), mats["ship_hull_red"] as Material, 10, false)
	var bcn := _make_emissive(Color("#ff5244"), Color("#ff2820"), 2.2)
	_add_box(tanker, "TankerBeacon", Vector3(0.38, 0.38, 0.38), Vector3(br_x + facing_dir * 0.9, 15.6, 0.0), bcn, false)
	anim_handles["beacon_mats"].append(bcn)

	var wake := _add_mesh(tanker, "TankerWake", _build_v_wake_mesh(38.0, hb * 0.80, hb * 1.85), Vector3(-facing_dir * hl, 0.06, 0.0), _make_v_wake_mat(0.38))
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

static func _make_misty_horizon_metal_mat(base_col: Color, mist_amount: float = 0.52) -> ShaderMaterial:
	## Soft atmospheric morning-mist steel shader for Layer 4 bay bridge & distant peninsula structures
	## so distant steel reads as sleek misty slate-blue/rose — NEVER flat orange-brown Lego bars!
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec4 steel_col : source_color = vec4(0.28, 0.34, 0.44, 1.0);
uniform vec4 mist_low : source_color = vec4(0.84, 0.62, 0.54, 1.0);
uniform vec4 mist_high : source_color = vec4(0.58, 0.56, 0.70, 1.0);
uniform float mist_strength : hint_range(0.0, 1.0) = 0.52;
varying vec3 v_wpos;
void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float elev = max(0.0, v_wpos.y + 2.6);
	float dist_z = max(0.0, -v_wpos.z);
	float dist_m = smoothstep(105.0, 225.0, dist_z);
	float low_m = (1.0 - smoothstep(0.0, 32.0, elev)) * 0.40;
	float mf = clamp(dist_m * mist_strength + low_m * 0.55, 0.16, 0.76);
	vec3 mcol = mix(mist_low.rgb, mist_high.rgb, smoothstep(4.0, 56.0, elev));
	ALBEDO = mix(steel_col.rgb, mcol, mf);
	EMISSION = mcol * mf * 0.08;
	ROUGHNESS = mix(0.58, 0.92, mf);
	METALLIC = mix(0.45, 0.06, mf);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("steel_col", base_col)
	sm.set_shader_parameter("mist_strength", mist_amount)
	return sm


static func _build_layer4_suspension_bridge(parent: Node, anim_handles: Dictionary) -> void:
	## Refined Architectural Bay Suspension Bridge veiled in coastal morning mist (Z = -164.0):
	## Slender 3-tier tapered steel H-towers with crisp X-truss cross-bracing & concrete pier footings,
	## thin graceful 26-segment catenary suspension cables, delicate vertical steel hangers,
	## sleek thin roadway truss deck, spaced tiny warm bridge streetlights & moving car specks!
	var bridge := Node3D.new()
	bridge.name = "Layer4_HarborSuspensionBridge"
	bridge.position = Vector3(135.0, WATER_Y, -164.0)
	bridge.rotation_degrees.y = -1.6
	bridge.add_to_group("d07_layer4_bridge")
	parent.add_child(bridge)

	var steel_mat := _make_misty_horizon_metal_mat(Color("#36465a"), 0.56)
	var cable_mat := _make_misty_horizon_metal_mat(Color("#2a384a"), 0.52)
	var pier_conc := _make_misty_horizon_metal_mat(Color("#606772"), 0.62)
	var red_strobe := _make_emissive(Color("#ff5648"), Color("#ff2a20"), 2.4)
	var street_lamp := _make_emissive(Color("#ffe2a0"), Color("#ffba5c"), 2.2)
	var car_head := _make_emissive(Color("#ffe6a8"), Color("#ffbe58"), 2.2)
	var car_tail := _make_emissive(Color("#ff5848"), Color("#e82c22"), 1.9)
	anim_handles["beacon_mats"].append(red_strobe)

	var deck_y := 20.5
	var tower_h := 66.0
	var tower_xs := [-92.0, 92.0]
	var total_span := 460.0

	# Sleek Thin Open-Truss Roadway Deck (1.25m depth — zero chunky bar silhouette!)
	_add_box(bridge, "BridgeRoadDeckTop", Vector3(total_span, 0.55, 6.2), Vector3(0.0, deck_y + 0.35, 0.0), steel_mat, false)
	_add_box(bridge, "BridgeRoadDeckBot", Vector3(total_span, 0.38, 5.6), Vector3(0.0, deck_y - 0.52, 0.0), steel_mat, false)
	for ti_deck in range(-210, 215, 16):
		_add_box(bridge, "DeckTrussPost_%d" % ti_deck, Vector3(0.28, 0.85, 5.8), Vector3(float(ti_deck), deck_y - 0.08, 0.0), steel_mat, false)
	# Spaced tiny warm bridge streetlights along the slender deck
	for lx in range(-204, 210, 14):
		var flx := float(lx)
		_add_box(bridge, "BridgeLampPost_%d" % lx, Vector3(0.14, 1.85, 0.14), Vector3(flx, deck_y + 1.50, 2.8), steel_mat, false)
		_add_box(bridge, "BridgeLampGlow_%d" % lx, Vector3(0.45, 0.28, 0.32), Vector3(flx, deck_y + 2.48, 2.8), street_lamp, false)

	# Twin Slender Tapered Architectural Steel H-Towers with Concrete Pier Footings & Truss Cross-Bracing!
	for ti in range(tower_xs.size()):
		var tx: float = float(tower_xs[ti])
		# Stepped concrete waterline pier caisson footing
		_add_box(bridge, "TowerFootingBase_%d" % ti, Vector3(9.6, 3.8, 14.4), Vector3(tx, 1.4, 0.0), pier_conc, false)
		_add_box(bridge, "TowerFootingCap_%d" % ti, Vector3(7.4, 2.4, 12.2), Vector3(tx, 4.4, 0.0), pier_conc, false)
		for sz: float in [-4.5, 4.5]:
			# 3-tier gracefully tapered slender steel legs (1.9m -> 1.45m -> 1.05m!)
			_add_box(bridge, "TowerLegTier1_%d_%d" % [ti, int(sz)], Vector3(1.90, 22.0, 1.85), Vector3(tx, 16.5, sz), steel_mat, false)
			_add_box(bridge, "TowerLegTier2_%d_%d" % [ti, int(sz)], Vector3(1.45, 20.0, 1.40), Vector3(tx, 37.5, sz * 0.96), steel_mat, false)
			_add_box(bridge, "TowerLegTier3_%d_%d" % [ti, int(sz)], Vector3(1.05, 19.0, 1.05), Vector3(tx, 56.8, sz * 0.92), steel_mat, false)
		# Crisp slender horizontal portal cross-struts
		for py in [15.5, 29.0, 42.5, 55.0, 65.2]:
			var w_z := lerpf(9.6, 8.6, py / tower_h)
			_add_box(bridge, "TowerStrut_%d_%d" % [ti, int(py)], Vector3(1.05, 1.05, w_z), Vector3(tx, py, 0.0), steel_mat, false)
		# Delicate steel X-bracing diagonals between tower legs
		for by in [22.2, 35.8, 48.8, 60.0]:
			var x1 := _add_box(bridge, "TowerXA_%d_%d" % [ti, int(by)], Vector3(0.38, 0.38, 12.4), Vector3(tx, by, 0.0), steel_mat, false)
			x1.rotation_degrees.x = 48.0
			var x2 := _add_box(bridge, "TowerXB_%d_%d" % [ti, int(by)], Vector3(0.38, 0.38, 12.4), Vector3(tx, by, 0.0), steel_mat, false)
			x2.rotation_degrees.x = -48.0
		# Slender top spire & tiny red aviation beacon
		_add_cyl(bridge, "TowerSpire_%d" % ti, 0.14, 0.28, 3.6, Vector3(tx, tower_h + 1.8, 0.0), Vector3.ZERO, steel_mat, 6, false)
		_add_box(bridge, "TowerBeacon_%d" % ti, Vector3(0.75, 0.75, 0.75), Vector3(tx, tower_h + 3.8, 0.0), red_strobe, false)

	# Thin Crisp Catenary Main Suspension Cables & Delicate Vertical Steel Suspender Hangers!
	for cz: float in [-4.1, 4.1]:
		var main_segs := 26
		for si in range(main_segs):
			var u0 := float(si) / float(main_segs)
			var u1 := float(si + 1) / float(main_segs)
			var x0 := lerpf(-92.0, 92.0, u0)
			var x1 := lerpf(-92.0, 92.0, u1)
			var s0 := (u0 - 0.5) * 2.0
			var s1 := (u1 - 0.5) * 2.0
			var y0 := lerpf(deck_y + 3.2, tower_h, s0 * s0)
			var y1 := lerpf(deck_y + 3.2, tower_h, s1 * s1)
			var p0 := Vector3(x0, y0, cz)
			var p1 := Vector3(x1, y1, cz)
			var dv := p1 - p0
			var cseg := _add_box(bridge, "MainCable_%d_%d" % [int(cz), si], Vector3(0.28, 0.28, dv.length() + 0.18), (p0 + p1) * 0.5, cable_mat, false)
			cseg.basis = Basis.looking_at(dv.normalized(), Vector3.UP)
			if si > 0 and si < main_segs:
				var susp_h := y0 - deck_y
				_add_box(bridge, "MainSusp_%d_%d" % [int(cz), si], Vector3(0.11, susp_h, 0.11), Vector3(x0, deck_y + susp_h * 0.5, cz), cable_mat, false)

		for side: float in [-1.0, 1.0]:
			var side_segs := 14
			for si in range(side_segs):
				var u0 := float(si) / float(side_segs)
				var u1 := float(si + 1) / float(side_segs)
				var x0 := side * lerpf(92.0, 224.0, u0)
				var x1 := side * lerpf(92.0, 224.0, u1)
				var y0 := lerpf(tower_h, deck_y + 1.2, pow(u0, 0.72))
				var y1 := lerpf(tower_h, deck_y + 1.2, pow(u1, 0.72))
				var p0 := Vector3(x0, y0, cz)
				var p1 := Vector3(x1, y1, cz)
				var dv := p1 - p0
				var cseg := _add_box(bridge, "SideCable_%d_%d_%d" % [int(cz), int(side), si], Vector3(0.26, 0.26, dv.length() + 0.18), (p0 + p1) * 0.5, cable_mat, false)
				cseg.basis = Basis.looking_at(dv.normalized(), Vector3.UP)
				if si > 0 and si < side_segs:
					var susp_h := y0 - deck_y
					_add_box(bridge, "SideSusp_%d_%d_%d" % [int(cz), int(side), si], Vector3(0.10, susp_h, 0.10), Vector3(x0, deck_y + susp_h * 0.5, cz), cable_mat, false)

	# Distant Tiny Moving Car-Headlight & Taillight Specks Crossing the Bridge Deck!
	for ci in range(14):
		var car := Node3D.new()
		car.name = "BridgeCar_%d" % ci
		var dir := 1.0 if ci % 2 == 0 else -1.0
		car.position = Vector3(-210.0 + float(ci) * 32.0, deck_y + 1.05, 1.4 if dir > 0.0 else -1.4)
		bridge.add_child(car)
		_add_box(car, "CarHead", Vector3(0.75, 0.34, 0.65), Vector3(dir * 0.55, 0.0, 0.0), car_head, false)
		_add_box(car, "CarTail", Vector3(0.68, 0.30, 0.60), Vector3(-dir * 0.55, 0.0, 0.0), car_tail, false)
		anim_handles["bridge_traffic"].append({
			"node": car,
			"speed": dir * (13.0 + float(ci % 4) * 3.0),
			"min_x": -224.0,
			"max_x": 224.0,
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

	var tank_mat := _make_misty_horizon_metal_mat(Color("#626d7a"), 0.74)
	var crane_sil := _make_misty_horizon_metal_mat(Color("#546072"), 0.76)
	var warm_dot := _make_emissive(Color("#ffd892"), Color("#ffaa46"), 1.35)
	var red_strobe := _make_emissive(Color("#ff5248"), Color("#ff2820"), 2.0)
	anim_handles["beacon_mats"].append(red_strobe)

	# West & East Peninsula Cylindrical Oil Tanks + Slender Distant Gantry Crane Silhouettes
	for tx in [-110.0, -86.0, -64.0, 290.0, 316.0, 342.0, 368.0]:
		_add_cyl(root, "OilTank_%d" % int(tx), 9.2, 9.2, 11.5, Vector3(tx, WATER_Y + 5.4, -182.0), Vector3.ZERO, tank_mat, 14, false)
		_add_cyl(root, "OilTankDome_%d" % int(tx), 6.2, 9.2, 2.2, Vector3(tx, WATER_Y + 12.2, -182.0), Vector3.ZERO, tank_mat, 14, false)

	for cx in range(-95, 425, 76):
		var fx := float(cx)
		var cz := -192.0 - fposmod(absf(fx) * 0.13, 10.0)
		_add_box(root, "FarCraneLegL_%d" % cx, Vector3(0.85, 28.0, 1.0), Vector3(fx - 3.6, WATER_Y + 14.0, cz), crane_sil, false)
		_add_box(root, "FarCraneLegR_%d" % cx, Vector3(0.85, 28.0, 1.0), Vector3(fx + 3.6, WATER_Y + 14.0, cz), crane_sil, false)
		_add_box(root, "FarCraneBoom_%d" % cx, Vector3(26.0, 0.95, 1.0), Vector3(fx + 4.0, WATER_Y + 23.0, cz), crane_sil, false)
		_add_box(root, "FarCraneLight_%d" % cx, Vector3(0.70, 0.70, 0.70), Vector3(fx + 3.6, WATER_Y + 28.5, cz + 0.8), red_strobe, false)
		_add_box(root, "FarDockLight_%d" % cx, Vector3(10.0, 0.55, 0.35), Vector3(fx + 12.0, WATER_Y + 4.5, cz + 5.0), warm_dot, false)


# ==============================================================================
# LAYER 5 (Z = -178 .. -335): 10-ROW COASTAL METROPOLIS & RIDGED MOUNTAINS BEHIND
# ==============================================================================

static func _ridged_mountain_height(u: float, v: float, seed_v: float) -> float:
	## Sharp multi-octave ridged coastal mountain profile (ZERO smooth clay domes!).
	var a1 := 1.0 - absf(sin(u * 6.8 + v * 2.4 + seed_v))
	var a2 := 1.0 - absf(sin(u * 13.4 - v * 7.8 + seed_v * 1.7))
	var a3 := 1.0 - absf(cos(u * 23.2 + v * 16.5 - seed_v * 2.6))
	var a4 := 1.0 - absf(sin(u * 39.0 - v * 31.0 + seed_v * 3.9))
	# Square ridged signals to create crisp alpine/coastal knife-edge crests & steep gullies
	var h := (a1 * a1) * 0.46 + (a2 * a2) * 0.30 + (a3 * a3) * 0.16 + (a4 * a4) * 0.08
	return clampf(h, 0.0, 1.0)


static func _build_fbm_mountain_island(width_x: float, depth_z: float, peak_h: float, seed_v: float) -> ArrayMesh:
	## Sculpted craggy 3D coastal mountain range built from a subdivided ridged heightfield
	## ArrayMesh with crisp faceted ridges, sub-peaks & dramatic skyline silhouette!
	var cols := 56
	var rows := 18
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
			var env_x := pow(maxf(0.0, 1.0 - dx * dx), 0.78)
			var env_z := pow(maxf(0.0, 1.0 - dz * dz), 0.82)
			var ridge := _ridged_mountain_height(ux, vz, seed_v)
			# Sweeping, broad coastal mountain massif silhouette with craggy shoulders (ZERO skinny spike cones!)
			var broad_profile := 0.72 + 0.18 * sin(ux * PI * 2.1 + seed_v) + 0.10 * cos(ux * PI * 4.7 - seed_v * 0.8)
			var crag_sculpt := 0.74 + 0.34 * ridge
			var y := (env_x * env_z) * peak_h * broad_profile * crag_sculpt - 2.0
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


static func _make_unit_box_mm_instance(
	parent: Node,
	node_name: String,
	transforms: Array[Transform3D],
	colors: Array[Color],
	mat: Material,
	group_name: String = ""
) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	mm.mesh = bm
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		if mm.use_colors and i < colors.size():
			mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not group_name.is_empty():
		mmi.add_to_group(group_name)
	parent.add_child(mmi)
	return mmi


static func _build_layer5_coastal_headlands_and_skyline(parent: Node, anim_handles: Dictionary) -> void:
	## Layer 5:
	##  A) Deep 10-Row Coastal Metropolis Skyline (Z = -178.0 .. -254.0, X = -168 .. +568) built with
	##     high-performance MultiMeshInstance3D tiers — dense waterfront warehouses sealing the shoreline,
	##     packed mid-rises, overlapping downtown skyscrapers & far horizon megatowers with blinking beacons!
	##  B) Craggy Ridged Coastal Mountain Ranges strictly BEHIND BOTH the Bay Bridge (Z = -164) AND the
	##     10-row metropolis (every single mountain vertex strictly Z <= -260.0, clearance >= 90m behind bridge!).
	var root := Node3D.new()
	root.name = "Layer5_CoastalHeadlandsAndSkyline"
	root.add_to_group("d07_far_skyline")
	root.add_to_group("d07_layer5_headlands")
	parent.add_child(root)

	# ------------------------------------------------------------------
	# A) CRAGGY RIDGED COASTAL MOUNTAIN RANGES (STRICTLY Z = -264 .. -336!)
	# Rising majestically ABOVE & BEHIND the 10-row metropolis skyline!
	# ------------------------------------------------------------------
	var mountain_mat := ShaderMaterial.new()
	mountain_mat.shader = COASTAL_MOUNTAIN_SHADER
	mountain_mat.set_shader_parameter("sun_dir", Vector3(0.381, 0.241, -0.893).normalized())
	mountain_mat.set_shader_parameter("water_y", WATER_Y)
	mountain_mat.set_shader_parameter("peak_scale", 158.0)

	# Every range has center_z - depth*0.5 >= -338 and center_z + depth*0.5 <= -264 (ZERO bridge/city overlap!)
	var mountain_ranges := [
		{"name": "WestCoastalMountainRange",    "pos": Vector3(-88.0, WATER_Y, -298.0), "w": 290.0, "d": 62.0, "h": 152.0, "seed": 1.4},
		{"name": "MidWestCoastalMountainRange", "pos": Vector3(96.0,  WATER_Y, -304.0), "w": 265.0, "d": 58.0, "h": 144.0, "seed": 3.9},
		{"name": "MidEastCoastalMountainRange", "pos": Vector3(276.0, WATER_Y, -302.0), "w": 275.0, "d": 60.0, "h": 168.0, "seed": 6.7},
		{"name": "EastCoastalMountainRange",    "pos": Vector3(488.0, WATER_Y, -298.0), "w": 310.0, "d": 62.0, "h": 176.0, "seed": 9.5},
	]
	for mr in mountain_ranges:
		var m := _build_fbm_mountain_island(float(mr["w"]), float(mr["d"]), float(mr["h"]), float(mr["seed"]))
		var mi := _add_mesh(root, str(mr["name"]), m, mr["pos"] as Vector3, mountain_mat)
		mi.add_to_group("d07_coastal_mountains")

	# ------------------------------------------------------------------
	# B) DEEP 10-ROW COASTAL METROPOLIS SKYLINE (Z = -178.0 .. -254.0!)
	# ------------------------------------------------------------------
	var seawall_mat := _make_misty_horizon_metal_mat(Color("#2d3642"), 0.44)
	_add_box(root, "FarCityShoreSeawall", Vector3(760.0, 5.4, 4.2), Vector3(200.0, WATER_Y + 2.2, -177.8), seawall_mat, false)

	var city_mat_front := District07Dressing.make_skyline_city_mat(Color("#3a4658"), 0.16, 3.0, 2.4)
	var city_mat_mid := District07Dressing.make_skyline_city_mat(Color("#414e64"), 0.20, 3.3, 2.3)
	var city_mat_tall := District07Dressing.make_skyline_city_mat(Color("#3b4962"), 0.24, 3.6, 2.2)
	var spire_mat := District07Dressing.make_skyline_city_mat(Color("#313e54"), 0.26, 3.8, 2.4)
	var spire_steel := _make_misty_horizon_metal_mat(Color("#465266"), 0.66)
	var spire_gold := _make_emissive(Color("#ffe0a4"), Color("#ffae52"), 1.35)
	var red_strobe := _make_emissive(Color("#ff5648"), Color("#ff2820"), 2.3)
	anim_handles["beacon_mats"].append(red_strobe)

	# 10 Staggered Depth Rows spanning Z = -179.0 out to Z = -252.5 across X = -168 .. +568:
	# Rows 0-1: Dense waterfront port warehouses, harbor terminals & silos (sealing the shoreline!)
	# Rows 2-4: Packed mid-rise coastal residential & commercial office blocks
	# Rows 5-7: Dense overlapping downtown financial-district skyscrapers
	# Rows 8-9: Towering distant megastructures & communication spires framed by craggy mountains behind!
	var row_specs := [
		{"z": -179.2, "min_h": 7.5,  "max_h": 14.5, "min_w": 11.0, "max_w": 20.0, "depth": 6.4, "pack": 0.86, "tier": 0},
		{"z": -186.2, "min_h": 11.5, "max_h": 21.0, "min_w": 10.5, "max_w": 18.5, "depth": 6.8, "pack": 0.88, "tier": 0},
		{"z": -194.2, "min_h": 16.0, "max_h": 28.0, "min_w": 10.0, "max_w": 17.5, "depth": 7.4, "pack": 0.90, "tier": 1},
		{"z": -202.2, "min_h": 20.0, "max_h": 35.0, "min_w": 10.0, "max_w": 17.5, "depth": 7.8, "pack": 0.90, "tier": 1},
		{"z": -210.2, "min_h": 24.0, "max_h": 42.0, "min_w": 10.5, "max_w": 18.0, "depth": 8.2, "pack": 0.92, "tier": 1},
		{"z": -218.2, "min_h": 30.0, "max_h": 54.0, "min_w": 11.0, "max_w": 18.5, "depth": 8.8, "pack": 0.92, "tier": 2},
		{"z": -226.2, "min_h": 36.0, "max_h": 64.0, "min_w": 11.5, "max_w": 19.0, "depth": 9.2, "pack": 0.94, "tier": 2},
		{"z": -234.4, "min_h": 42.0, "max_h": 74.0, "min_w": 12.0, "max_w": 20.0, "depth": 9.8, "pack": 0.94, "tier": 2},
		{"z": -243.0, "min_h": 48.0, "max_h": 84.0, "min_w": 13.0, "max_w": 21.5, "depth": 10.4, "pack": 0.96, "tier": 2},
		{"z": -252.0, "min_h": 52.0, "max_h": 92.0, "min_w": 14.0, "max_w": 23.0, "depth": 11.0, "pack": 0.96, "tier": 2},
	]

	var palette_tints := [
		Color(0.86, 0.92, 1.02),
		Color(1.04, 0.95, 0.90),
		Color(0.76, 0.84, 0.96),
		Color(0.92, 0.88, 0.94),
		Color(0.82, 0.95, 1.00),
		Color(0.98, 0.88, 0.84),
	]

	var crown_xforms: Array[Transform3D] = []
	var crown_cols: Array[Color] = []
	var rooftop_xforms: Array[Transform3D] = []
	var spire_xforms: Array[Transform3D] = []
	var beacon_xforms: Array[Transform3D] = []

	for row_i in range(row_specs.size()):
		var rs: Dictionary = row_specs[row_i]
		var base_z := float(rs["z"])
		var min_h := float(rs["min_h"])
		var max_h := float(rs["max_h"])
		var min_w := float(rs["min_w"])
		var max_w := float(rs["max_w"])
		var base_d := float(rs["depth"])
		var pack := float(rs["pack"])
		var tier := int(rs["tier"])

		var row_xforms: Array[Transform3D] = []
		var row_cols: Array[Color] = []

		# Stagger starting X per row so buildings overlap gaps from the row directly in front!
		var sx := -168.0 + fposmod(float(row_i) * 5.7, 11.0)
		var b_idx := 0
		while sx <= 568.0:
			var h_seed := fposmod(sin(float(row_i) * 19.7 + float(b_idx) * 12.9898) * 43758.5453, 1.0)
			var w_seed := fposmod(sin(float(row_i) * 31.3 + float(b_idx) * 78.233) * 28411.1731, 1.0)
			var z_seed := fposmod(sin(float(row_i) * 7.1 + float(b_idx) * 41.73) * 19341.71, 1.0)

			var bw := lerpf(min_w, max_w, w_seed)
			var bh := lerpf(min_h, max_h, h_seed)
			var bd := base_d * lerpf(0.82, 1.15, z_seed)

			# Natural metropolitan skyline clusters (dense financial districts at West X~-20..+65, Center-East X~185..320, East X~380..495)
			# with only a subtle gentle saddle around X~105..155 on high rows — NEVER a hole down to the water!
			var cluster_boost := 1.0
			if row_i >= 5:
				var c_w := exp(-pow((sx - 18.0) / 85.0, 2.0)) * 0.28
				var c_m := exp(-pow((sx - 245.0) / 95.0, 2.0)) * 0.34
				var c_e := exp(-pow((sx - 425.0) / 80.0, 2.0)) * 0.30
				var saddle := exp(-pow((sx - 125.0) / 48.0, 2.0)) * 0.18
				cluster_boost = 0.86 + c_w + c_m + c_e - saddle
			bh *= cluster_boost

			var bz := base_z + (z_seed - 0.5) * 2.2
			var bx := sx + bw * 0.5
			var by := WATER_Y + bh * 0.5
			var xform := Transform3D(Basis.from_scale(Vector3(bw, bh, bd)), Vector3(bx, by, bz))
			row_xforms.append(xform)

			var tint := palette_tints[(row_i * 3 + b_idx) % palette_tints.size()] as Color
			# Waterfront warehouses slightly earthier/darker; distant tall towers cooler glass-blue
			if row_i <= 1:
				tint = tint.darkened(0.10)
			row_cols.append(tint)

			var top_y := WATER_Y + bh
			# Stepped architectural setback crowns on mid-to-tall towers!
			if row_i >= 4 and h_seed > 0.38:
				var cw := bw * lerpf(0.56, 0.74, w_seed)
				var ch := bh * lerpf(0.14, 0.24, z_seed)
				var cd := bd * 0.72
				crown_xforms.append(Transform3D(Basis.from_scale(Vector3(cw, ch, cd)), Vector3(bx, top_y + ch * 0.5, bz)))
				crown_cols.append(tint.lightened(0.06))
				top_y += ch
				# Secondary narrow penthouse tier on tallest skyscrapers
				if row_i >= 7 and h_seed > 0.68:
					var cw2 := cw * 0.60
					var ch2 := ch * 0.68
					crown_xforms.append(Transform3D(Basis.from_scale(Vector3(cw2, ch2, cd * 0.65)), Vector3(bx, top_y + ch2 * 0.5, bz)))
					crown_cols.append(tint.lightened(0.12))
					top_y += ch2

			# Rooftop mechanical penthouses, AC boxes & harbor water towers across Rows 0-8
			if b_idx % 2 == 0:
				var pw := bw * lerpf(0.28, 0.44, z_seed)
				var ph := lerpf(2.2, 4.4, w_seed)
				var pd := bd * 0.46
				rooftop_xforms.append(Transform3D(Basis.from_scale(Vector3(pw, ph, pd)), Vector3(bx - bw * 0.14, top_y + ph * 0.5, bz)))

			# Slender communication spires & blinking red aviation beacons on tall towers (Rows 6-9)
			if row_i >= 6 and (b_idx % 3 == 0) and h_seed > 0.48:
				var sp_h := lerpf(11.0, 24.0, z_seed)
				var sp_x := bx + bw * 0.10
				spire_xforms.append(Transform3D(Basis.from_scale(Vector3(0.55, sp_h, 0.55)), Vector3(sp_x, top_y + sp_h * 0.5, bz)))
				beacon_xforms.append(Transform3D(Basis.from_scale(Vector3(0.85, 0.85, 0.85)), Vector3(sp_x, top_y + sp_h + 0.5, bz)))

			sx += bw * pack
			b_idx += 1

		var row_mat := city_mat_front if tier == 0 else (city_mat_mid if tier == 1 else city_mat_tall)
		var row_mmi := _make_unit_box_mm_instance(root, "CitySkylineRow_%02d" % row_i, row_xforms, row_cols, row_mat, "d07_skyline_city_towers")
		row_mmi.set_meta("skyline_row_index", row_i)
		row_mmi.set_meta("skyline_row_z", base_z)

	if not crown_xforms.is_empty():
		_make_unit_box_mm_instance(root, "CitySkylineCrowns", crown_xforms, crown_cols, city_mat_tall)
	if not rooftop_xforms.is_empty():
		_make_unit_box_mm_instance(root, "CitySkylineRooftops", rooftop_xforms, [], spire_steel)
	if not spire_xforms.is_empty():
		_make_unit_box_mm_instance(root, "CitySkylineSpires", spire_xforms, [], spire_steel)
	if not beacon_xforms.is_empty():
		_make_unit_box_mm_instance(root, "CitySkylineBeacons", beacon_xforms, [], red_strobe)

	# Monumental Syndicate Spire Coastal Megapylons rising dramatically on the far East horizon (X = 394..455)
	for si in range(3):
		var spx := 394.0 + float(si) * 26.0
		var spz := -228.0 - float(si) * 11.0
		var sph := 112.0 + float(si) * 22.0
		var py := _add_box(root, "SpireCoastalPylon_%d" % si, Vector3(13.5, sph, 9.6), Vector3(spx, WATER_Y + sph * 0.5, spz), spire_mat, false)
		py.add_to_group("d07_skyline_city_towers")
		_add_box(root, "SpireCoastalStripL_%d" % si, Vector3(0.82, sph * 0.84, 0.40), Vector3(spx - 4.6, WATER_Y + sph * 0.48, spz + 4.9), spire_gold, false)
		_add_box(root, "SpireCoastalStripR_%d" % si, Vector3(0.82, sph * 0.84, 0.40), Vector3(spx + 4.6, WATER_Y + sph * 0.48, spz + 4.9), spire_gold, false)
		_add_cyl(root, "SpireCoastalAntenna_%d" % si, 0.25, 0.55, 18.0, Vector3(spx, WATER_Y + sph + 9.0, spz), Vector3.ZERO, spire_steel, 6, false)
		_add_box(root, "SpireCoastalBeacon_%d" % si, Vector3(0.90, 0.90, 0.90), Vector3(spx, WATER_Y + sph + 18.4, spz), red_strobe, false)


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


static func _create_3d_articulated_seagull(
	parent: Node,
	gull_name: String,
	wingspan_m: float,
	white_mat: Material,
	wing_grey_mat: Material,
	tip_dark_mat: Material,
	beak_mat: Material
) -> Dictionary:
	## Sculpted, unmistakably readable 3D articulated harbor seagull (wingspan 0.95m-1.35m)
	## with sleek body, orange beak, fanned tail & articulated Left/Right flapping gull-wings!
	var gull := Node3D.new()
	gull.name = gull_name
	gull.add_to_group("d07_harbor_seagulls")
	parent.add_child(gull)

	var sc := wingspan_m / 1.15
	# Fuselage body, neck/head, orange beak & fanned white tail (faces +X locally)
	_add_box(gull, "Body", Vector3(0.46 * sc, 0.14 * sc, 0.16 * sc), Vector3.ZERO, white_mat, false)
	_add_box(gull, "Head", Vector3(0.16 * sc, 0.12 * sc, 0.12 * sc), Vector3(0.28 * sc, 0.04 * sc, 0.0), white_mat, false)
	_add_box(gull, "Beak", Vector3(0.12 * sc, 0.045 * sc, 0.045 * sc), Vector3(0.40 * sc, 0.03 * sc, 0.0), beak_mat, false)
	_add_box(gull, "Tail", Vector3(0.22 * sc, 0.04 * sc, 0.18 * sc), Vector3(-0.30 * sc, 0.01 * sc, 0.0), white_mat, false)

	var half_span := wingspan_m * 0.5
	var inner_len := half_span * 0.56
	var outer_len := half_span * 0.44

	var wing_l := Node3D.new()
	wing_l.name = "LeftWingPivot"
	wing_l.position = Vector3(0.03 * sc, 0.04 * sc, -0.06 * sc)
	gull.add_child(wing_l)
	var wl_in := _add_box(wing_l, "LInner", Vector3(0.22 * sc, 0.038 * sc, inner_len), Vector3(0.0, 0.04 * sc, -inner_len * 0.5), wing_grey_mat, false)
	wl_in.rotation_degrees.x = 12.0
	var wl_out := _add_box(wing_l, "LOuter", Vector3(0.16 * sc, 0.030 * sc, outer_len), Vector3(-0.05 * sc, 0.05 * sc, -inner_len - outer_len * 0.46), tip_dark_mat, false)
	wl_out.rotation_degrees = Vector3(-14.0, 14.0, 0.0)

	var wing_r := Node3D.new()
	wing_r.name = "RightWingPivot"
	wing_r.position = Vector3(0.03 * sc, 0.04 * sc, 0.06 * sc)
	gull.add_child(wing_r)
	var wr_in := _add_box(wing_r, "RInner", Vector3(0.22 * sc, 0.038 * sc, inner_len), Vector3(0.0, 0.04 * sc, inner_len * 0.5), wing_grey_mat, false)
	wr_in.rotation_degrees.x = -12.0
	var wr_out := _add_box(wing_r, "ROuter", Vector3(0.16 * sc, 0.030 * sc, outer_len), Vector3(-0.05 * sc, 0.05 * sc, inner_len + outer_len * 0.46), tip_dark_mat, false)
	wr_out.rotation_degrees = Vector3(14.0, -14.0, 0.0)

	return {"root": gull, "wing_l": wing_l, "wing_r": wing_r}


static func _spawn_harbor_seagull_flocks(parent: Node, anim_handles: Dictionary) -> void:
	## 32 Articulated 3D Flapping & Soaring Harbor Seagulls across Z = -8.5 .. -56.0, Y = +7.5 .. +29.5
	## (wingspan ~0.95m-1.35m — clearly readable from both street level AND 20m crane booms, ZERO camera occlusion!)
	var gull_white := _make_emissive(Color("#faf7f0"), Color("#ffe8cc"), 0.22)
	gull_white.roughness = 0.72
	# Authentic Western/Herring gull contrast: crisp white body + bold dark slate-grey upper wing mantle + charcoal wingtips
	# so soaring M-wing silhouettes pop dramatically against BOTH dark blue upper sky AND warm sunrise mist!
	var gull_grey := _make_matte(Color("#546270"), 0.72, 0.08)
	var gull_tip := _make_matte(Color("#192028"), 0.76, 0.08)
	var gull_beak := _make_matte(Color("#ee8c26"), 0.45, 0.06)

	var wildlife_root := Node3D.new()
	wildlife_root.name = "CoastalWildlife_SeagullFlocks"
	wildlife_root.add_to_group("d07_harbor_wildlife")
	parent.add_child(wildlife_root)

	# 1. Five Active Circling Harbor Flocks (25 birds) swooping over the pier, cranes & moored ships!
	var flock_centers := [
		Vector3(34.0,  12.5, -12.5),
		Vector3(114.0, 21.5, -24.0),
		Vector3(186.0, 17.5, -18.5),
		Vector3(262.0, 22.5, -26.0),
		Vector3(340.0, 15.5, -18.5),
	]
	for fi in range(flock_centers.size()):
		var fc: Vector3 = flock_centers[fi]
		for bi in range(5):
			var span := lerpf(1.15, 1.48, fposmod(float(fi * 7 + bi * 3) * 0.27, 1.0))
			var g := _create_3d_articulated_seagull(wildlife_root, "HarborSeagull_C%d_%d" % [fi, bi], span, gull_white, gull_grey, gull_tip, gull_beak)
			var root_n: Node3D = g["root"] as Node3D
			var bird_center := fc + Vector3(float(bi - 2) * 4.2, float((bi * 3) % 5) * 1.85 - 1.2, -float(bi) * 4.2)
			bird_center.z = clampf(bird_center.z, -54.0, -8.5)
			bird_center.y = clampf(bird_center.y, 8.0, 30.5)
			root_n.position = bird_center
			anim_handles["seagulls"].append({
				"node": root_n,
				"wing_l": g["wing_l"],
				"wing_r": g["wing_r"],
				"mode": "circle",
				"center": bird_center,
				"rx": 12.0 + float(bi) * 3.8,
				"rz": 4.4 + float(bi) * 1.4,
				"speed": 0.38 + float((fi + bi) % 4) * 0.08,
				"phase": float(fi) * 1.45 + float(bi) * 1.25,
				"flap_freq": 6.2 + float((fi + bi) % 3) * 0.85,
				"flap_phase": float(fi * 5 + bi) * 1.3,
			})

	# 2. High-Altitude Loose V-Formation Flock (7 birds) gliding gracefully across the sunrise sky!
	for vi in range(7):
		var v_rank := vi - 3
		var span := lerpf(1.22, 1.52, float(vi % 3) * 0.45)
		var g := _create_3d_articulated_seagull(wildlife_root, "HarborSeagull_VForm_%d" % vi, span, gull_white, gull_grey, gull_tip, gull_beak)
		var root_n: Node3D = g["root"] as Node3D
		var start_x := 118.0 - absf(float(v_rank)) * 3.8
		var start_y := 24.5 + float(v_rank % 2) * 1.35 + absf(float(v_rank)) * 0.45
		var start_z := -28.0 - float(v_rank) * 3.2
		root_n.position = Vector3(start_x, start_y, start_z)
		anim_handles["seagulls"].append({
			"node": root_n,
			"wing_l": g["wing_l"],
			"wing_r": g["wing_r"],
			"mode": "glide_v",
			"base_y": start_y,
			"base_z": start_z,
			"speed_x": 5.8,
			"min_x": -45.0,
			"max_x": 415.0,
			"phase": float(vi) * 0.9,
			"flap_freq": 5.6 + float(vi % 3) * 0.55,
			"flap_phase": float(vi) * 1.1,
		})


static func _spawn_distant_harbor_air_traffic(parent: Node, anim_handles: Dictionary) -> void:
	## 2 Slow-Cruising Distant Coastal Patrol Aircraft (Z = -126 .. -172, Y = +44 .. +60):
	##  1) Harbor Patrol Helicopter with spinning main/tail rotors & blinking red/white strobes
	##  2) Distant Cargo Tilt-Rotor Craft with twin proprotors traversing the misty sunrise skyline!
	var air_root := Node3D.new()
	air_root.name = "Layer4_DistantCoastalAirTraffic"
	air_root.add_to_group("d07_distant_air_traffic")
	parent.add_child(air_root)

	var body_dark := _make_misty_horizon_metal_mat(Color("#242f3d"), 0.44)
	var accent_org := _make_misty_horizon_metal_mat(Color("#c45428"), 0.44)
	var rotor_mat := _make_matte(Color("#1d242c"), 0.52, 0.48)
	var cockpit_glow := _make_emissive(Color("#ffdf9c"), Color("#ffae48"), 1.6)
	var strobe_red := _make_emissive(Color("#ff4a3e"), Color("#ff221a"), 3.0)
	var strobe_wht := _make_emissive(Color("#f4f8ff"), Color("#d6ecff"), 2.8)
	anim_handles["beacon_mats"].append(strobe_red)

	# 1. Distant Harbor Patrol Helicopter (Z = -126.0, Y = +44.0) cruising East
	var heli := Node3D.new()
	heli.name = "HarborPatrolHelicopter"
	heli.position = Vector3(148.0, 44.0, -126.0)
	heli.add_to_group("d07_distant_air_traffic")
	air_root.add_child(heli)
	_add_box(heli, "HeliFuse", Vector3(6.4, 2.0, 2.2), Vector3.ZERO, body_dark, false)
	_add_box(heli, "HeliStripe", Vector3(4.2, 0.55, 2.32), Vector3(-0.3, -0.15, 0.0), accent_org, false)
	_add_box(heli, "HeliCockpit", Vector3(2.2, 1.25, 2.05), Vector3(2.8, 0.15, 0.0), cockpit_glow, false)
	_add_box(heli, "HeliTailBoom", Vector3(6.2, 0.62, 0.62), Vector3(-5.8, 0.35, 0.0), body_dark, false)
	_add_box(heli, "HeliTailFin", Vector3(1.2, 2.2, 0.25), Vector3(-8.6, 1.05, 0.0), accent_org, false)
	_add_box(heli, "HeliSkidL", Vector3(4.8, 0.18, 0.18), Vector3(0.4, -1.45, 1.05), body_dark, false)
	_add_box(heli, "HeliSkidR", Vector3(4.8, 0.18, 0.18), Vector3(0.4, -1.45, -1.05), body_dark, false)
	_add_box(heli, "HeliRedStrobe", Vector3(0.55, 0.55, 0.55), Vector3(-8.6, 2.25, 0.0), strobe_red, false)
	_add_box(heli, "HeliWhiteNav", Vector3(0.50, 0.50, 0.50), Vector3(3.6, -0.55, 0.0), strobe_wht, false)
	var heli_rotor := Node3D.new()
	heli_rotor.name = "MainRotorPivot"
	heli_rotor.position = Vector3(0.2, 1.45, 0.0)
	heli.add_child(heli_rotor)
	_add_box(heli_rotor, "BladeA", Vector3(11.8, 0.10, 0.42), Vector3.ZERO, rotor_mat, false)
	_add_box(heli_rotor, "BladeB", Vector3(0.42, 0.10, 11.8), Vector3.ZERO, rotor_mat, false)
	var tail_rotor := Node3D.new()
	tail_rotor.name = "TailRotorPivot"
	tail_rotor.position = Vector3(-8.6, 0.65, 0.32)
	heli.add_child(tail_rotor)
	_add_box(tail_rotor, "TailBlade", Vector3(0.22, 2.3, 0.10), Vector3.ZERO, rotor_mat, false)

	anim_handles["air_traffic"].append({
		"node": heli,
		"rotors": [heli_rotor],
		"side_rotors": [tail_rotor],
		"speed_x": 6.8,
		"min_x": -150.0,
		"max_x": 540.0,
		"base_y": 44.0,
		"bob_amp": 0.95,
		"phase": 0.4,
	})

	# 2. Distant Heavy Cargo Tilt-Rotor (Z = -170.0, Y = +59.0) cruising West across the skyline
	var tilt := Node3D.new()
	tilt.name = "CoastalCargoTiltRotor"
	tilt.position = Vector3(286.0, 59.0, -170.0)
	tilt.scale.x = -1.0
	tilt.add_to_group("d07_distant_air_traffic")
	air_root.add_child(tilt)
	_add_box(tilt, "TiltFuse", Vector3(9.8, 2.6, 2.8), Vector3.ZERO, body_dark, false)
	_add_box(tilt, "TiltNose", Vector3(2.8, 1.8, 2.4), Vector3(5.6, -0.15, 0.0), cockpit_glow, false)
	_add_box(tilt, "TiltWing", Vector3(2.8, 0.55, 13.5), Vector3(0.4, 1.35, 0.0), body_dark, false)
	_add_box(tilt, "TiltTailH", Vector3(1.8, 0.36, 6.2), Vector3(-5.2, 1.25, 0.0), body_dark, false)
	_add_box(tilt, "TiltTailVL", Vector3(1.8, 2.6, 0.28), Vector3(-5.4, 2.3, 2.8), accent_org, false)
	_add_box(tilt, "TiltTailVR", Vector3(1.8, 2.6, 0.28), Vector3(-5.4, 2.3, -2.8), accent_org, false)
	_add_box(tilt, "TiltStrobeTop", Vector3(0.65, 0.65, 0.65), Vector3(0.2, 2.05, 0.0), strobe_red, false)
	_add_box(tilt, "TiltStrobeWingN", Vector3(0.55, 0.55, 0.55), Vector3(0.4, 1.45, 6.8), strobe_wht, false)
	_add_box(tilt, "TiltStrobeWingF", Vector3(0.55, 0.55, 0.55), Vector3(0.4, 1.45, -6.8), strobe_red, false)
	var proprotors: Array = []
	for nz: float in [-6.5, 6.5]:
		_add_cyl(tilt, "Nacelle_%d" % int(nz), 0.72, 0.78, 3.2, Vector3(0.8, 1.45, nz), Vector3(0.0, 0.0, 74.0), accent_org, 8, false)
		var pr := Node3D.new()
		pr.name = "Proprotor_%d" % int(nz)
		pr.position = Vector3(2.4, 1.85, nz)
		tilt.add_child(pr)
		_add_box(pr, "PropA", Vector3(0.14, 5.2, 0.34), Vector3.ZERO, rotor_mat, false)
		_add_box(pr, "PropB", Vector3(0.14, 0.34, 5.2), Vector3.ZERO, rotor_mat, false)
		proprotors.append(pr)

	anim_handles["air_traffic"].append({
		"node": tilt,
		"rotors": [],
		"side_rotors": proprotors,
		"speed_x": -5.4,
		"min_x": -160.0,
		"max_x": 550.0,
		"base_y": 59.0,
		"bob_amp": 0.75,
		"phase": 2.3,
	})
