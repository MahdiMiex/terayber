class_name District07HarborVista
extends RefCounted

## Builds Layers 2, 3, 4, 5 & 6 of Port Sector 07 (Z = -5.8 .. -345.0):
##  - Layer 2-6: Vast Reflective Coastal Sunrise Ocean (Z = -5.8..-345) catching golden sun-path glints
##  - Layer 2 (Z = -12..-44): Sculpted ArrayMesh Commercial Container Freighters (moored & underway,
##    strictly hull-aligned containers seated flush on steel hatch covers), Coastal Pilot Launches & Tugboats
##  - Layer 3 (Z = -70..-150): Distant Bulk Tanker & Sleek Horizon Luxury Cruise Liner
##  - Layer 4 (Z = -96..-124): Engineered Concrete Breakwater Jetty & Striped Harbor Lighthouse (Z = -96),
##    Iconic Crisp Cross-Bay Suspension Bridge (Z = -124) spanning the Open Sunrise Bay Channel with
##    double-deck steel truss, twin H-towers, warm deck lamps & gliding headlights/taillights
##  - Layer 5 (Z = -175..-250): Organic Stepped 2-Peninsula Coastal Metropolis (NYC / Shanghai Pudong
##    rhythm: dense 8-22m waterfront base -> 18-38m mid-rises -> slim 55-76m landmark needles) flanking
##    a 160m Open Central-East Sunrise Bay Channel + hazy outer industrial harbor flanks (ZERO rock hills!)
##  - Layer 6 (Z = -225..-330): Layered Rose-Gold Morning Cloud Banks, Soft Volumetric Sunbeams,
##    Articulated 3D Flapping Seagull Flocks & Distant Patrol Air Traffic

const WATER_Y: float = -2.60
const SEAGULL_TEX_PATH: String = "res://assets/sprites/factions/d07/d07_harbor_seagull.png"
const BG_CITIZEN_SCRIPT := preload("res://src/entities/npcs/background_citizen.gd")


static func _spawn_vista_dockworker(parent: Node, pos: Vector3, variant_idx: int, opts: Dictionary = {}, counter_yaw_deg: float = 0.0) -> void:
	var cit := BG_CITIZEN_SCRIPT.new() as BackgroundCitizen
	cit.name = "VistaHarborWorker_%d_%d" % [int(absf(pos.x)), variant_idx]
	parent.add_child(cit)
	cit.setup_bg_citizen(pos, variant_idx, false, opts)
	if absf(counter_yaw_deg) > 0.01:
		var spr := cit.get_node_or_null("CitizenSprite") as Node3D
		if spr != null:
			spr.rotation_degrees.y = counter_yaw_deg
	cit.add_to_group("d07_ambient_npcs")
	cit.add_to_group("d07_background_harbor_crew")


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


static func _make_marine_glass(tint: Color = Color("#0c1c2c"), subtle_warm_emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = 0.06
	m.metallic = 0.25
	m.metallic_specular = 0.95
	if subtle_warm_emit > 0.01:
		m.emission_enabled = true
		m.emission = Color("#e8b878")
		m.emission_energy_multiplier = subtle_warm_emit
	return m


static func _add_oval_foam_collar(
	parent: Node,
	node_name: String,
	len_x: float,
	width_z: float,
	alpha: float = 0.84,
	foam_mode: int = 1,
	shadow_alpha: float = 0.56,
	foam_scale: float = 1.0
) -> MeshInstance3D:
	## Animated lapping white surf-foam & underwater contact shadow collar powered by shaders/d07_water_foam.gdshader!
	var pm := PlaneMesh.new()
	pm.size = Vector2(len_x, width_z)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = pm
	mi.material_override = District07Dressing.make_harbor_water_foam_mat(foam_mode, alpha, shadow_alpha, foam_scale, 1.42)
	mi.position = Vector3(0.0, 0.055, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("d07_waterline_foam_skirts")
	parent.add_child(mi)
	return mi


static func _add_linear_water_foam_skirt(
	parent: Node,
	node_name: String,
	wall_len: float,
	skirt_depth: float,
	pos: Vector3,
	rot_y_deg: float = 0.0,
	foam_intensity: float = 0.90,
	shadow_intensity: float = 0.68,
	foam_scale: float = 1.0
) -> MeshInstance3D:
	## Linear animated lapping white surf-foam + dark under-pier shadow skirt (foam_mode = 0).
	## In PlaneMesh local space, UV.y = 0 sits tucked under the pier overhang (-Z), UV.y = 1 extends into open water (+Z).
	var pm := PlaneMesh.new()
	pm.size = Vector2(wall_len, skirt_depth)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = pm
	mi.material_override = District07Dressing.make_harbor_water_foam_mat(0, foam_intensity, shadow_intensity, foam_scale, 1.50)
	mi.position = pos
	mi.rotation_degrees.y = rot_y_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("d07_waterline_foam_skirts")
	parent.add_child(mi)
	return mi


static func _make_water_contact_shadow_mat(alpha: float = 0.62) -> ShaderMaterial:
	## Deep dark coastal water reflection & ambient-occlusion footprint beneath moored ship hulls,
	## overhanging receding piers, armored breakwaters & bridge abutments so every structure seats heavily IN the water!
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
uniform vec4 shadow_col : source_color = vec4(0.018, 0.082, 0.136, 0.64);
void fragment() {
	vec2 d = (UV - vec2(0.5)) * 2.0;
	float r = length(d);
	float core = smoothstep(1.0, 0.28, r);
	float ripple = 0.88 + 0.12 * sin(UV.x * 32.0 + TIME * 1.45 + UV.y * 22.0);
	ALBEDO = shadow_col.rgb;
	ALPHA = shadow_col.a * core * core * ripple;
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("shadow_col", Color(0.018, 0.082, 0.136, alpha))
	return sm


static func _add_water_contact_shadow(parent: Node, node_name: String, len_x: float, width_z: float, pos: Vector3, alpha: float = 0.62) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2(len_x, width_z)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = pm
	mi.material_override = _make_water_contact_shadow_mat(alpha)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# ==============================================================================
# PROCEDURAL SCULPTED ARRAYMESH HULL BUILDERS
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

		# Camera-facing side (+Z, clockwise viewed from +Z -> outward normal +Z!)
		var p_b0 := Vector3(x0, yb0, zb0)
		var p_t0 := Vector3(x0, yt0, zt0)
		var p_t1 := Vector3(x1, yt1, zt1)
		var p_b1 := Vector3(x1, yb1, zb1)
		if facing_dir >= 0.0:
			_add_quad(st, p_b0, p_t0, p_t1, p_b1, uv_scale)
		else:
			_add_quad(st, p_b1, p_t1, p_t0, p_b0, uv_scale)

		# Ocean-facing far side (-Z, clockwise viewed from -Z -> outward normal -Z!)
		var q_b0 := Vector3(x0, yb0, -zb0)
		var q_t0 := Vector3(x0, yt0, -zt0)
		var q_t1 := Vector3(x1, yt1, -zt1)
		var q_b1 := Vector3(x1, yb1, -zb1)
		if facing_dir >= 0.0:
			_add_quad(st, q_b1, q_t1, q_t0, q_b0, uv_scale)
		else:
			_add_quad(st, q_b0, q_t0, q_t1, q_b1, uv_scale)

	# Close transom stern & bow stem end-caps cleanly with outward-facing winding!
	var s_first: Dictionary = stations[0]
	if float(s_first["z_top"]) > 0.05 or float(s_first["z_bot"]) > 0.05:
		var xf := float(s_first["x"]) * facing_dir
		var a := Vector3(xf, float(s_first["y_bot"]), -float(s_first["z_bot"]))
		var b := Vector3(xf, float(s_first["y_bot"]), float(s_first["z_bot"]))
		var c := Vector3(xf, float(s_first["y_top"]), float(s_first["z_top"]))
		var d := Vector3(xf, float(s_first["y_top"]), -float(s_first["z_top"]))
		if facing_dir >= 0.0:
			_add_quad(st, a, d, c, b, uv_scale)
		else:
			_add_quad(st, b, c, d, a, uv_scale)

	var s_last: Dictionary = stations[n - 1]
	if float(s_last["z_top"]) > 0.05 or float(s_last["z_bot"]) > 0.05:
		var xl := float(s_last["x"]) * facing_dir
		var a := Vector3(xl, float(s_last["y_bot"]), -float(s_last["z_bot"]))
		var b := Vector3(xl, float(s_last["y_bot"]), float(s_last["z_bot"]))
		var c := Vector3(xl, float(s_last["y_top"]), float(s_last["z_top"]))
		var d := Vector3(xl, float(s_last["y_top"]), -float(s_last["z_top"]))
		if facing_dir >= 0.0:
			_add_quad(st, b, c, d, a, uv_scale)
		else:
			_add_quad(st, a, d, c, b, uv_scale)

	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func _build_lofted_deck_cap(stations: Array, facing_dir: float) -> ArrayMesh:
	## Caps the exact curved tapered top outline of a lofted hull with an upward-facing (+Y) weather deck mesh!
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
			_add_quad(st, a, d, c, b, 0.08)
		else:
			_add_quad(st, b, c, d, a, 0.08)
	st.generate_normals()
	st.generate_tangents()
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
	st.generate_tangents()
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

static func _spawn_finger_pier_gantry_crane(
	parent: Node,
	crane_name: String,
	pos: Vector3,
	mats: Dictionary,
	anim_handles: Dictionary,
	hoist_color_idx: int = 0,
	paint_override: Material = null
) -> Node3D:
	## Detailed Lattice STS Portal Gantry Crane straddling an angled receding finger pier
	## with cross-braced portal legs, triangular A-frame apex, cantilevered ship-to-shore boom &
	## mid-air hoisted colorful shipping container hanging from steel spreader cables!
	var root := Node3D.new()
	root.name = crane_name
	root.position = pos
	root.add_to_group("d07_finger_pier_cranes")
	parent.add_child(root)

	var yellow_mat := (paint_override if paint_override != null else mats["crane_yellow"]) as Material
	var dark_steel := _make_matte(Color("#2d3640"), 0.56, 0.62)
	var cable_mat := _make_matte(Color("#1d232a"), 0.62, 0.72)
	var cab_glass := _make_marine_glass(Color("#183244"), 0.05)
	var container_mats: Array = mats["containers"] as Array

	var leg_span_x := 8.8
	var leg_span_z := 9.2
	var boom_y := 17.6
	var apex_y := 25.4

	# 4 Portal Bogie Feet + Slender Lattice-Braced Legs (local +X points seaward over the moored ship!)
	for sx: float in [-leg_span_x * 0.5, leg_span_x * 0.5]:
		for sz: float in [-leg_span_z * 0.5, leg_span_z * 0.5]:
			_add_box(root, "Bogie_%d_%d" % [int(sx), int(sz)], Vector3(1.15, 1.0, 2.4), Vector3(sx, 0.50, sz), dark_steel, false)
			_add_box(root, "Leg_%d_%d" % [int(sx), int(sz)], Vector3(0.68, boom_y, 0.68), Vector3(sx, boom_y * 0.5 + 0.4, sz), yellow_mat, true)
		# Horizontal sill & portal cross-beams along Z
		_add_box(root, "SillZ_%d" % int(sx), Vector3(0.64, 0.78, leg_span_z + 1.4), Vector3(sx, 2.2, 0.0), yellow_mat, false)
		_add_box(root, "MidTieZ_%d" % int(sx), Vector3(0.54, 0.62, leg_span_z + 0.4), Vector3(sx, 10.6, 0.0), yellow_mat, false)
		_add_box(root, "TopTieZ_%d" % int(sx), Vector3(0.62, 0.74, leg_span_z + 0.6), Vector3(sx, boom_y - 0.3, 0.0), yellow_mat, false)
		# Crisp diagonal X-bracing between legs along Z
		var diag_len := Vector2(leg_span_z, 7.2).length()
		for by: float in [6.4, 14.0]:
			var x1 := _add_box(root, "LegXA_%d_%d" % [int(sx), int(by)], Vector3(0.24, 0.24, diag_len), Vector3(sx, by, 0.0), yellow_mat, false)
			x1.rotation_degrees.x = 38.0
			var x2 := _add_box(root, "LegXB_%d_%d" % [int(sx), int(by)], Vector3(0.24, 0.24, diag_len), Vector3(sx, by, 0.0), yellow_mat, false)
			x2.rotation_degrees.x = -38.0

	# Transverse Portal Beams connecting landside & waterside legs + Airy Open Triangular A-Frame Apex
	for sz: float in [-leg_span_z * 0.5, leg_span_z * 0.5]:
		_add_box(root, "PortalBeam_%d" % int(sz), Vector3(leg_span_x + 0.8, 0.68, 0.52), Vector3(0.0, boom_y - 0.1, sz), yellow_mat, false)
		# Slim open A-frame inclined legs converging at apex_y
		var a_l := _add_box(root, "ApexLegL_%d" % int(sz), Vector3(0.32, 9.6, 0.32), Vector3(-leg_span_x * 0.25, boom_y + 3.9, sz * 0.68), yellow_mat, false)
		a_l.rotation_degrees = Vector3(0.0, 0.0, -26.0)
		var a_r := _add_box(root, "ApexLegR_%d" % int(sz), Vector3(0.32, 9.6, 0.32), Vector3(leg_span_x * 0.25, boom_y + 3.9, sz * 0.68), yellow_mat, false)
		a_r.rotation_degrees = Vector3(0.0, 0.0, 26.0)
		# Open cross-tie bar mid-way up the A-frame triangle
		_add_box(root, "ApexTriTie_%d" % int(sz), Vector3(leg_span_x * 0.52, 0.22, 0.22), Vector3(0.0, boom_y + 3.8, sz * 0.68), yellow_mat, false)
	_add_box(root, "ApexCrown", Vector3(0.68, 0.52, leg_span_z * 0.78), Vector3(0.0, apex_y, 0.0), yellow_mat, false)

	# Sleek Open-Lattice Cantilevered Ship-to-Shore Boom extending OUT over the moored ship (+X = +16.5m, back-reach -X = -8.5m!)
	var boom_len := 28.0
	var boom_cx := 4.2
	for bz: float in [-1.45, 1.45]:
		_add_box(root, "BoomGirder_%d" % int(bz * 10), Vector3(boom_len, 0.68, 0.42), Vector3(boom_cx, boom_y + 0.55, bz), yellow_mat, true)
	for bi in range(8):
		var bx := boom_cx - boom_len * 0.46 + float(bi) * 3.6
		_add_box(root, "BoomTie_%d" % bi, Vector3(0.24, 0.26, 3.1), Vector3(bx, boom_y + 0.55, 0.0), yellow_mat, false)

	# Tension Forestay & Backstay Steel Tie Rods from Apex Crown to Boom Tips!
	for bz: float in [-1.35, 1.35]:
		var p_apex := Vector3(0.0, apex_y, bz * 0.85)
		for tip_x: float in [16.5, 9.5, -8.2]:
			var p_tip := Vector3(tip_x, boom_y + 0.82, bz)
			var dv := p_tip - p_apex
			var stay := _add_box(root, "Stay_%d_%d" % [int(bz * 10), int(tip_x)], Vector3(0.12, 0.12, dv.length()), (p_apex + p_tip) * 0.5, yellow_mat, false)
			stay.basis = Basis.looking_at(dv.normalized(), Vector3.UP)

	# Compact Open Winch Skid (replaces bulky enclosed yellow box!) + Glazed Trolley Operator Cab + Hoisted Container!
	_add_box(root, "WinchSkidBase", Vector3(3.6, 0.30, 3.0), Vector3(-1.4, boom_y + 1.05, 0.0), dark_steel, false)
	_add_cyl(root, "WinchDrum", 0.52, 0.52, 2.2, Vector3(-1.4, boom_y + 1.62, 0.0), Vector3(90.0, 0.0, 0.0), dark_steel, 10, false)
	var trolley_x := 11.2
	_add_box(root, "TrolleyFrame", Vector3(2.8, 0.62, 3.2), Vector3(trolley_x, boom_y - 0.15, 0.0), dark_steel, false)
	_add_box(root, "OperatorCab", Vector3(1.75, 1.45, 1.55), Vector3(trolley_x - 0.4, boom_y - 1.25, 0.0), yellow_mat, false)
	_add_box(root, "OperatorGlass", Vector3(1.80, 0.68, 1.38), Vector3(trolley_x - 0.4, boom_y - 1.20, 0.0), cab_glass, false)

	# Gently Swinging Mid-Air Hoisted Shipping Container on 4 Steel Spreader Cables!
	var hook_piv := Node3D.new()
	hook_piv.name = "HoistedContainerPivot"
	hook_piv.position = Vector3(trolley_x, boom_y - 0.4, 0.0)
	root.add_child(hook_piv)
	var drop_len := 5.6
	for cx: float in [-0.95, 0.95]:
		for cz: float in [-2.35, 2.35]:
			_add_cyl(hook_piv, "HoistWire_%d_%d" % [int(cx * 10), int(cz * 10)], 0.04, 0.04, drop_len, Vector3(cx, -drop_len * 0.5, cz), Vector3.ZERO, cable_mat, 6, false)
	_add_box(hook_piv, "SpreaderBar", Vector3(2.55, 0.44, 6.2), Vector3(0.0, -drop_len, 0.0), yellow_mat, false)
	var cmat := container_mats[hoist_color_idx % container_mats.size()] as Material
	_add_box(hook_piv, "HoistedContainer", Vector3(2.40, 2.55, 6.0), Vector3(0.0, -drop_len - 1.50, 0.0), cmat, true)
	anim_handles["swinging_hooks"].append({
		"pivot": hook_piv, "speed": 0.95 + float(hoist_color_idx) * 0.15,
		"phase": float(hoist_color_idx) * 1.4, "amp_deg": 2.6
	})
	return root


static func _build_west_flank_z_container_wharf(
	parent: Node,
	mats: Dictionary,
	anim_handles: Dictionary
) -> Node3D:
	## Deep Receding West-Flank Z-Axis Container Wharf Continuation (X = -98 .. +18, Z = -5.8 .. -112):
	## Eliminates the abrupt empty far-left ocean void at the start of Port Sector 07, forming a natural
	## horseshoe harbor basin matching ref/Gemini_Generated_Image (1).jpeg! Populated with dense colorful
	## PBR container stacks, a signature weathered blue industrial rail/gantry container crane frame,
	## parked container flatbed semi-trucks & chassis trailers, quay edge railings, bollards & pilings,
	## and grounding the Arch Bridge's left concrete viaduct columns seamlessly!
	var wharf := Node3D.new()
	wharf.name = "WestFlankContainerWharf_ZAxis"
	wharf.add_to_group("d07_west_flank_wharf")
	parent.add_child(wharf)

	var conc_deck := mats["pier_concrete"] as Material
	var conc_wall := mats["pier_concrete"] as Material
	var yellow_curb := mats["crane_yellow"] as Material
	var dark_piling := _make_matte(Color("#3a424a"), 0.88, 0.08)
	var dark_fender := _make_matte(Color("#181d22"), 0.84, 0.08)
	var rail_steel := _make_matte(Color("#606c78"), 0.44, 0.68)
	var blue_crane_mat := District07Dressing.make_harbor_crane_metal_mat(Color("#2b567c"), 0.0, 1.1)
	var blue_crane_dark := District07Dressing.make_harbor_crane_metal_mat(Color("#1d3c58"), 0.0, 1.1)
	var container_mats: Array = mats["containers"] as Array

	# 1. Main West-Flank Concrete Wharf Overhanging Deck & Recessed Under-Deck Sea Wall (X = -98 .. -24, Z = -5.8 .. -112)
	var under_shadow_mat := _make_matte(Color("#172028"), 0.94, 0.04)
	_add_box(wharf, "WestWharfDeckMain", Vector3(74.0, 0.58, 106.2), Vector3(-61.0, -0.14, -58.9), conc_deck, true)
	# Recessed concrete sea wall set back 1.6m from the east edge so pilings cast deep dark shadow pockets above the surf!
	_add_box(wharf, "WestWharfSeaWallMain", Vector3(72.0, 3.6, 105.6), Vector3(-61.8, -2.15, -58.9), conc_wall, false)
	_add_box(wharf, "WestWharfUnderApron", Vector3(1.9, 0.24, 105.6), Vector3(-24.95, -0.48, -58.9), under_shadow_mat, false)
	# North-West Basin Return Wharf Apron (X = -26 .. +18, Z = -64 .. -112) catching the Arch Bridge viaduct columns!
	_add_box(wharf, "WestWharfDeckNorth", Vector3(44.0, 0.58, 48.0), Vector3(-4.0, -0.14, -88.0), conc_deck, true)
	_add_box(wharf, "WestWharfSeaWallNorth", Vector3(41.8, 3.6, 46.2), Vector3(-4.8, -2.15, -88.8), conc_wall, false)

	# Yellow Quay Safety Coping, Heavy Recessed Concrete Pilings, Fenders, Bollards & Safety Railings
	_add_box(wharf, "WestQuayCoping", Vector3(0.44, 0.16, 58.0), Vector3(-24.22, 0.18, -35.0), yellow_curb, false)
	_add_box(wharf, "NorthQuayCoping", Vector3(44.0, 0.16, 0.44), Vector3(-4.0, 0.18, -64.22), yellow_curb, false)
	_add_box(wharf, "NorthEastQuayCoping", Vector3(0.44, 0.16, 48.0), Vector3(17.78, 0.18, -88.0), yellow_curb, false)

	var wz := -9.0
	var wi := 0
	while wz >= -62.5:
		# Heavy exposed concrete pier pilings descending cleanly into the water under the overhanging deck!
		_add_box(wharf, "WestPiling_%d" % wi, Vector3(0.92, 3.6, 0.96), Vector3(-24.45, -2.15, wz), dark_piling, true)
		_add_box(wharf, "WestPilingCap_%d" % wi, Vector3(1.18, 0.36, 1.24), Vector3(-24.48, -0.58, wz), conc_wall, false)
		_add_box(wharf, "WestFenderTimber_%d" % wi, Vector3(0.24, 2.35, 0.36), Vector3(-23.92, -1.35, wz), dark_fender, false)
		if wi % 2 == 0:
			_add_box(wharf, "WestBolBase_%d" % wi, Vector3(0.68, 0.08, 0.84), Vector3(-24.85, 0.18, wz), yellow_curb, false)
			_add_box(wharf, "WestBolPost_%d" % wi, Vector3(0.32, 0.42, 0.34), Vector3(-24.85, 0.40, wz), dark_fender, false)
			_add_box(wharf, "WestBolCap_%d" % wi, Vector3(0.38, 0.10, 0.40), Vector3(-24.85, 0.64, wz), yellow_curb, false)
		if wi % 3 == 1:
			_add_box(wharf, "WestRailTop_%d" % wi, Vector3(0.07, 0.07, 3.8), Vector3(-24.48, 1.02, wz), rail_steel, false)
			_add_box(wharf, "WestRailMid_%d" % wi, Vector3(0.05, 0.05, 3.8), Vector3(-24.48, 0.58, wz), rail_steel, false)
			for rpi in range(3):
				_add_box(wharf, "WestRailPost_%d_%d" % [wi, rpi], Vector3(0.06, 0.90, 0.06), Vector3(-24.48, 0.58, wz - 1.9 + float(rpi) * 1.9), rail_steel, false)
		wz -= 4.2
		wi += 1

	# East Quay Face of North-West Return Wharf (X = +18, Z = -66 .. -110)
	for nzi in range(10):
		var nz := -66.5 - float(nzi) * 4.6
		_add_box(wharf, "NWReturnPiling_%d" % nzi, Vector3(0.92, 3.6, 0.96), Vector3(17.45, -2.15, nz), dark_piling, false)
		_add_box(wharf, "NWReturnFender_%d" % nzi, Vector3(0.24, 2.35, 0.36), Vector3(17.98, -1.35, nz), dark_fender, false)

	# Grounded Dark Water-Contact Shadow & Animated Linear White Surf Foam Skirts along West-Flank Wharf waterlines!
	_add_linear_water_foam_skirt(wharf, "WestWharfFoamSkirt", 58.0, 4.4, Vector3(-22.7, WATER_Y + 0.05, -35.0), 90.0, 0.90, 0.70, 0.95)
	_add_linear_water_foam_skirt(wharf, "NWReturnFoamSkirt", 46.0, 4.2, Vector3(19.2, WATER_Y + 0.05, -88.0), 90.0, 0.86, 0.66, 0.95)
	_add_water_contact_shadow(wharf, "WestWharfShadow", 14.0, 110.0, Vector3(-21.5, WATER_Y + 0.04, -59.0), 0.56)
	_add_water_contact_shadow(wharf, "NWWharfShadow", 48.0, 52.0, Vector3(-2.0, WATER_Y + 0.04, -88.0), 0.54)

	# 2. Dense Multi-Tier Colorful PBR Shipping Container Stacks receding along the entire West-Flank Wharf!
	var cont_w := 2.45
	var cont_h := 2.58
	var cont_l := 6.2
	var col_xs := [-32.0, -35.8, -40.5, -45.0, -51.5, -56.5, -64.0, -72.0]
	var r_idx := 0
	var row_z := -14.5
	while row_z >= -104.0:
		for ci in range(col_xs.size()):
			var cx := float(col_xs[ci])
			# Keep clear apron corridor under the blue rail gantry crane at X = -32..-36, Z = -20..-32
			if ci == 0 and row_z > -30.0 and row_z < -18.0:
				continue
			var tiers := 2 + ((r_idx * 3 + ci * 5) % 2)
			if ci >= 2 and r_idx >= 1:
				tiers = 2 + ((r_idx + ci * 2) % 3)
			tiers = mini(tiers, 4)
			for ti in range(tiers):
				var cmat := container_mats[(r_idx * 5 + ci * 3 + ti * 2 + 1) % container_mats.size()] as Material
				var cy := 0.14 + cont_h * 0.5 + float(ti) * cont_h
				var cb := _add_box(wharf, "WestCont_%d_%d_%d" % [r_idx, ci, ti], Vector3(cont_w, cont_h, cont_l), Vector3(cx, cy, row_z), cmat, ti == 0)
				cb.add_to_group("d07_west_flank_containers")
		row_z -= (cont_l + 1.15)
		r_idx += 1

	# Additional Container Stacks on North-West Return Apron (X = -22 .. +12, Z = -74 .. -106)
	var nw_col_xs := [-20.0, -14.0, -7.5, -1.0, 5.5, 11.5]
	for nri in range(4):
		var nrz := -74.0 - float(nri) * 8.2
		for nci in range(nw_col_xs.size()):
			var ncx := float(nw_col_xs[nci])
			var ntiers := 2 + ((nri + nci) % 2)
			for nti in range(ntiers):
				var cmat := container_mats[(nri * 4 + nci * 3 + nti) % container_mats.size()] as Material
				var cy := 0.14 + cont_h * 0.5 + float(nti) * cont_h
				_add_box(wharf, "NWCont_%d_%d_%d" % [nri, nci, nti], Vector3(cont_w, cont_h, cont_l), Vector3(ncx, cy, nrz), cmat, false)

	# 3. Signature Weathered Blue Industrial Rail/Gantry Container Crane Frame (matching left side of ref image!)
	var bcrane := Node3D.new()
	bcrane.name = "WestFlank_BlueRailGantryCrane"
	bcrane.position = Vector3(-31.5, 0.14, -28.0)
	bcrane.add_to_group("d07_west_flank_blue_crane")
	wharf.add_child(bcrane)
	var bg_span_x := 14.5
	var bg_span_z := 12.0
	var bg_h := 11.8
	# 4 Blue Steel Box-Portal Rail Legs with diagonal corner gussets & rail wheel bogies
	for sx: float in [-bg_span_x * 0.5, bg_span_x * 0.5]:
		for sz: float in [-bg_span_z * 0.5, bg_span_z * 0.5]:
			_add_box(bcrane, "BlueBogie_%d_%d" % [int(sx), int(sz)], Vector3(1.1, 0.95, 2.8), Vector3(sx, 0.48, sz), blue_crane_dark, false)
			_add_box(bcrane, "BlueLeg_%d_%d" % [int(sx), int(sz)], Vector3(0.62, bg_h, 0.62), Vector3(sx, bg_h * 0.5 + 0.4, sz), blue_crane_mat, true)
		_add_box(bcrane, "BlueSillZ_%d" % int(sx), Vector3(0.56, 0.66, bg_span_z + 2.4), Vector3(sx, 1.35, 0.0), blue_crane_dark, false)
		_add_box(bcrane, "BlueTopBeamZ_%d" % int(sx), Vector3(0.66, 0.92, bg_span_z + 2.2), Vector3(sx, bg_h + 0.35, 0.0), blue_crane_mat, true)
		# Open X-brace struts between front & rear legs
		var dlen := Vector2(bg_span_z, 5.2).length()
		var xb1 := _add_box(bcrane, "BlueBraceA_%d" % int(sx), Vector3(0.20, 0.20, dlen), Vector3(sx, bg_h - 2.6, 0.0), blue_crane_mat, false)
		xb1.rotation_degrees.x = 24.0
		var xb2 := _add_box(bcrane, "BlueBraceB_%d" % int(sx), Vector3(0.20, 0.20, dlen), Vector3(sx, bg_h - 2.6, 0.0), blue_crane_mat, false)
		xb2.rotation_degrees.x = -24.0
	# Overhead Twin Blue Box-Girder Bridge Beams + Catwalk Handrail + Overhead Container Trolley
	for sz: float in [-2.4, 2.4]:
		_add_box(bcrane, "BlueBridgeGirder_%d" % int(sz * 10), Vector3(bg_span_x + 4.8, 1.05, 0.65), Vector3(0.0, bg_h + 0.55, sz), blue_crane_mat, true)
		_add_box(bcrane, "BlueBridgeRail_%d" % int(sz * 10), Vector3(bg_span_x + 4.4, 0.08, 0.08), Vector3(0.0, bg_h + 1.68, sz + (0.35 if sz > 0.0 else -0.35)), blue_crane_dark, false)
	_add_box(bcrane, "BlueTrolley", Vector3(2.8, 0.72, 5.2), Vector3(2.2, bg_h + 1.15, 0.0), blue_crane_dark, false)
	var blue_piv := Node3D.new()
	blue_piv.name = "BlueCraneHoistPivot"
	blue_piv.position = Vector3(2.2, bg_h + 0.85, 0.0)
	bcrane.add_child(blue_piv)
	_add_box(blue_piv, "BlueSpreader", Vector3(2.5, 0.42, 6.2), Vector3(0.0, -4.45, 0.0), yellow_curb, false)
	_add_box(blue_piv, "BlueHoistedCont", Vector3(2.38, 2.52, 5.95), Vector3(0.0, -5.95, 0.0), container_mats[0] as Material, true)
	for wx: float in [-0.95, 0.95]:
		for wz_c: float in [-2.4, 2.4]:
			_add_cyl(blue_piv, "BlueWire_%d_%d" % [int(wx * 10), int(wz_c * 10)], 0.035, 0.035, 4.4, Vector3(wx, -2.25, wz_c), Vector3.ZERO, dark_fender, 6, false)
	anim_handles["swinging_hooks"].append({
		"pivot": blue_piv, "speed": 0.86, "phase": 0.9, "amp_deg": 2.4
	})

	# Second distant yellow STS portal crane rising further back along the west-flank wharf (X = -32, Z = -76)
	_spawn_finger_pier_gantry_crane(wharf, "WestFlank_DeepYellowCrane", Vector3(-30.0, 0.14, -78.0), mats, anim_handles, 1)

	# 4. Real .glb Semi-Trucks, Tractor, Trailer, Forklift, Windsock & Harbor Crew!
	District07Dressing.spawn_glb_harbor_equipment(wharf, "WestWharfTruck_1", "semi-truck.glb", 13.4, Vector3(-27.8, 0.14, -18.5), 0.0)
	District07Dressing.spawn_glb_harbor_equipment(wharf, "WestWharfTrailer_2", "truck-trailer.glb", 10.6, Vector3(-28.2, 0.14, -44.0), 180.0)
	District07Dressing.spawn_glb_harbor_equipment(wharf, "WestWharfTractor_3", "semi-truck-tractor.glb", 5.8, Vector3(-27.6, 0.14, -56.5), 14.0)
	District07Dressing.spawn_harbor_forklift(wharf, "WestWharfForklift", Vector3(-27.2, 0.14, -33.5), 76.0, true)
	District07Dressing.spawn_fluttering_windsock_or_flag(wharf, "WestWharfWindsock", Vector3(-25.4, 0.14, -13.5), true, Color("#f05a22"), 4.6, 0.5)
	_spawn_vista_dockworker(wharf, Vector3(-25.8, 0.14, -22.5), 0, {"axis": "z", "span": 3.4, "speed": 0.95, "phase": 0.4, "warm_lit": true, "archetype": "d07_npc_dockworker"})
	_spawn_vista_dockworker(wharf, Vector3(-25.6, 0.14, -36.0), 1, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_crane_tech"})

	return wharf


static func _build_receding_finger_pier_and_berth(
	parent: Node,
	pier_name: String,
	anchor_pos: Vector3,
	pier_yaw_deg: float,
	pier_len: float,
	pier_w: float,
	ship_name: String,
	ship_len: float,
	ship_beam: float,
	ship_s_mid: float,
	crane_count: int,
	mats: Dictionary,
	anim_handles: Dictionary
) -> Node3D:
	## Builds a substantial angled 3D Concrete Finger Pier receding deep into the turquoise harbor basin
	## (breaking the flat side-scrolling strip look completely!) populated with colorful container stacks,
	## parked container flatbed trucks, forklifts, concrete pilings, yellow curb stripes, yellow water ladder,
	## towering yellow STS portal gantry cranes & a watertight 3/4-moored commercial cargo container ship!
	var pier := Node3D.new()
	pier.name = pier_name
	pier.position = anchor_pos
	pier.rotation_degrees.y = pier_yaw_deg
	pier.add_to_group("d07_receding_finger_piers")
	pier.set_meta("angle_deg", absf(pier_yaw_deg))
	pier.set_meta("pier_length", pier_len)
	pier.set_meta("pier_width", pier_w)
	parent.add_child(pier)

	var conc_deck := mats["pier_concrete"] as Material
	var conc_wall := mats["pier_concrete"] as Material
	var dark_piling := _make_matte(Color("#363d44"), 0.88, 0.08)
	var wet_piling_base := _make_matte(Color("#1d262c"), 0.62, 0.10)
	var under_deck_shadow := _make_matte(Color("#131a22"), 0.96, 0.02)
	var yellow_curb := mats["crane_yellow"] as Material
	var stripe_black := _make_matte(Color("#1b2026"), 0.86, 0.08)
	var barrier_red := _make_matte(Color("#c4342a"), 0.52, 0.08)
	var barrier_white := _make_matte(Color("#e8edf2"), 0.54, 0.06)
	var cone_orange := _make_matte(Color("#e85c20"), 0.48, 0.06)
	var dark_fender := _make_matte(Color("#161b20"), 0.84, 0.08)
	var rail_steel := _make_matte(Color("#5c6874"), 0.44, 0.68)
	var container_mats: Array = mats["containers"] as Array

	# 1. Authentic Architectural Overhanging Concrete Finger Pier Deck + Recessed Shadowed Under-Deck Apron!
	# East/camera-facing quay edge sits cleanly at local_x = 0.0; sea wall is recessed 1.75m back so heavy concrete
	# pier pilings stand prominently in the water creating deep shadowed under-pier pockets (matching reference image!)
	_add_box(pier, "FingerDeckSlab", Vector3(pier_w, 0.62, pier_len), Vector3(-pier_w * 0.5, -0.14, -pier_len * 0.5), conc_deck, true)
	# Crisp overhanging edge fascia beam & dark recessed soffit shadow apron underneath
	_add_box(pier, "FingerEdgeFascia", Vector3(0.46, 0.72, pier_len), Vector3(-0.23, -0.22, -pier_len * 0.5), conc_wall, true)
	_add_box(pier, "FingerUnderSoffitShadow", Vector3(2.10, 0.28, pier_len - 0.6), Vector3(-1.10, -0.56, -pier_len * 0.5), under_deck_shadow, false)
	# Deep recessed interior sea-wall / shadow backdrop (-1.85m behind the outer piling line -> crisp recessed bays!)
	_add_box(pier, "FingerRecessedSeaWall", Vector3(pier_w - 2.1, 3.65, pier_len - 2.0), Vector3(-pier_w * 0.5 - 0.95, -2.20, -pier_len * 0.5 - 0.5), under_deck_shadow, false)

	# Weathered Yellow-and-Black Quay Hazard Coping Curb along camera-facing east deck edge (local_x = -0.22)
	_add_box(pier, "FingerYellowCoping", Vector3(0.44, 0.16, pier_len), Vector3(-0.22, 0.19, -pier_len * 0.5), yellow_curb, false)
	var st_z := -2.0
	var st_i := 0
	while st_z >= -pier_len + 2.0:
		_add_box(pier, "FingerCurbStripe_%d" % st_i, Vector3(0.46, 0.17, 0.95), Vector3(-0.22, 0.195, st_z), stripe_black, false)
		st_z -= 2.6
		st_i += 1

	# Rhythm of Heavy Architectural Concrete Pier Pilings Descending into the Water + Pile Caps + Timber/Rubber Fenders!
	var pil_z := -3.4
	var pil_i := 0
	while pil_z >= -pier_len + 2.2:
		# Structural concrete support column + flared corbel cap under overhanging deck + dark wet tidal collar!
		_add_box(pier, "PierPiling_%d" % pil_i, Vector3(0.92, 3.55, 0.98), Vector3(-0.56, -2.18, pil_z), dark_piling, true)
		_add_box(pier, "PierPilingWetBase_%d" % pil_i, Vector3(0.96, 1.05, 1.02), Vector3(-0.56, -2.65, pil_z), wet_piling_base, false)
		_add_box(pier, "PierPilingCap_%d" % pil_i, Vector3(1.24, 0.42, 1.32), Vector3(-0.62, -0.68, pil_z), conc_wall, false)
		# Heavy vertical dark timber/rubber bumper fender bolted to outer face of piling
		_add_box(pier, "PierFenderTimber_%d" % pil_i, Vector3(0.24, 2.55, 0.38), Vector3(0.02, -1.42, pil_z), dark_fender, false)
		if pil_i % 2 == 0:
			_add_cyl(pier, "PierFenderDrum_%d" % pil_i, 0.24, 0.24, 1.45, Vector3(0.14, -1.18, pil_z - 1.8), Vector3.ZERO, dark_fender, 8, false)
			_add_box(pier, "PierBolBase_%d" % pil_i, Vector3(0.72, 0.08, 0.86), Vector3(-0.82, 0.19, pil_z), yellow_curb, false)
			_add_box(pier, "PierBolPost_%d" % pil_i, Vector3(0.32, 0.42, 0.34), Vector3(-0.82, 0.41, pil_z), dark_fender, false)
			_add_box(pier, "PierBolCap_%d" % pil_i, Vector3(0.38, 0.10, 0.40), Vector3(-0.82, 0.65, pil_z), yellow_curb, false)
		pil_z -= 3.9
		pil_i += 1

	# Pierhead End Pilings wrapping the outer tip (-pier_len) so pierhead reads architectural from every angle!
	for px_i in range(4):
		var px_e := -1.2 - float(px_i) * ((pier_w - 2.4) / 3.0)
		_add_box(pier, "PierEndPiling_%d" % px_i, Vector3(0.92, 3.55, 0.92), Vector3(px_e, -2.18, -pier_len + 0.55), dark_piling, false)

	# Bright-Yellow Steel Water-Access Ladders descending down the pier face right into the lapping surf!
	for lad_z: float in [-10.8, -32.5]:
		if absf(lad_z) >= pier_len - 4.0:
			continue
		var ltag := int(absf(lad_z))
		for ls: float in [-0.26, 0.26]:
			_add_box(pier, "FingerLadRail_%d_%d" % [ltag, int(ls * 100)], Vector3(0.075, 3.45, 0.075), Vector3(0.16, -1.25, lad_z + ls), yellow_curb, false)
			# Curved grab-handle hoop rising above deck coping
			_add_box(pier, "FingerLadGrab_%d_%d" % [ltag, int(ls * 100)], Vector3(0.36, 0.075, 0.075), Vector3(0.0, 0.46, lad_z + ls), yellow_curb, false)
		for ri in range(9):
			_add_box(pier, "FingerLadRung_%d_%d" % [ltag, ri], Vector3(0.06, 0.055, 0.56), Vector3(0.16, 0.05 - float(ri) * 0.34, lad_z), yellow_curb, false)

	# Low grey steel safety railings + Red-and-White Striped Harbor Dock Barriers & Orange Safety Cones near pier neck!
	for rz: float in [-6.8, -16.8]:
		_add_box(pier, "FingerRailTop_%d" % int(-rz), Vector3(0.07, 0.07, 4.2), Vector3(-0.46, 1.04, rz), rail_steel, false)
		_add_box(pier, "FingerRailMid_%d" % int(-rz), Vector3(0.05, 0.05, 4.2), Vector3(-0.46, 0.60, rz), rail_steel, false)
		for rp_i in range(4):
			_add_box(pier, "FingerRailPost_%d_%d" % [int(-rz), rp_i], Vector3(0.06, 0.90, 0.06), Vector3(-0.46, 0.60, rz - 2.1 + float(rp_i) * 1.40), rail_steel, false)

	# Red-and-White Striped Dock Traffic Barrier + Orange Safety Cones (left yellow circle detail from reference!)
	for b_idx_bar in range(2):
		var bz_bar := -9.2 - float(b_idx_bar) * 12.2
		_add_box(pier, "DockBarrierLegA_%d" % b_idx_bar, Vector3(0.10, 0.88, 0.10), Vector3(-2.6, 0.58, bz_bar - 1.1), rail_steel, false)
		_add_box(pier, "DockBarrierLegB_%d" % b_idx_bar, Vector3(0.10, 0.88, 0.10), Vector3(-2.6, 0.58, bz_bar + 1.1), rail_steel, false)
		for seg_b in range(5):
			var bmat_s := barrier_red if (seg_b % 2 == 0) else barrier_white
			_add_box(pier, "DockBarrierPlank_%d_%d" % [b_idx_bar, seg_b], Vector3(0.12, 0.28, 0.48), Vector3(-2.6, 0.84, bz_bar - 0.96 + float(seg_b) * 0.48), bmat_s, false)
	for cone_p: Vector3 in [Vector3(-1.35, 0.17, -4.6), Vector3(-1.55, 0.17, -5.8), Vector3(-1.40, 0.17, -14.2)]:
		_add_box(pier, "PierConeBase_%d" % int(absf(cone_p.z * 10)), Vector3(0.34, 0.06, 0.34), cone_p, stripe_black, false)
		_add_cyl(pier, "PierCone_%d" % int(absf(cone_p.z * 10)), 0.05, 0.15, 0.56, cone_p + Vector3(0.0, 0.30, 0.0), Vector3.ZERO, cone_orange, 8, false)

	# Animated Lapping White Surf Foam Skirts + Deep Dark Underwater Contact Shadow hugging the receding pier pilings!
	_add_linear_water_foam_skirt(pier, "FingerPierEastFoamSkirt", pier_len + 2.0, 4.4, Vector3(1.15, WATER_Y + 0.05, -pier_len * 0.5), 90.0, 0.92, 0.72, 1.0)
	_add_linear_water_foam_skirt(pier, "FingerPierTipFoamSkirt", pier_w + 2.0, 3.8, Vector3(-pier_w * 0.5, WATER_Y + 0.05, -pier_len - 1.0), 180.0, 0.84, 0.64, 1.0)
	_add_water_contact_shadow(pier, "FingerPierWaterShadow", pier_w + 9.0, pier_len + 9.0, Vector3(-pier_w * 0.5 + 1.4, WATER_Y + 0.04, -pier_len * 0.5), 0.58)

	# 2. Dense Multi-Tier Colorful Corrugated Container Stacks packed across the Receding Finger Pier!
	var seed_p := int(absf(anchor_pos.x) * 3.0)
	var cont_w := 2.45
	var cont_h := 2.58
	var cont_l := 6.2
	var col_xs := [-6.8, -10.2, -13.6]
	if pier_w >= 20.0:
		col_xs.append(-17.0)
	var row_z := -14.0
	var r_idx := 0
	while row_z >= -pier_len + 7.5:
		for ci in range(col_xs.size()):
			var cx := float(col_xs[ci])
			# Step up taller (2-3 tiers) further back on the finger pier so containers build rich skyline terraces!
			var tiers := 1 + ((seed_p + r_idx * 3 + ci * 2) % 2)
			if ci >= 1 and r_idx >= 1:
				tiers = 2 + ((seed_p + r_idx + ci) % 2)
			for ti in range(tiers):
				var cmat := container_mats[(seed_p + r_idx * 5 + ci * 3 + ti * 2) % container_mats.size()] as Material
				var cy := 0.14 + cont_h * 0.5 + float(ti) * cont_h
				var cbox := _add_box(pier, "FPCont_%d_%d_%d" % [r_idx, ci, ti], Vector3(cont_w, cont_h, cont_l), Vector3(cx, cy, row_z), cmat, true)
				cbox.add_to_group("d07_finger_pier_containers")
		row_z -= (cont_l + 1.05)
		r_idx += 1

	# Single vivid blue foreground container + real .glb semi-truck/tractor, real .glb forklift, windsock & crew!
	_add_box(pier, "FPApronBlueCont", Vector3(2.45, 2.58, 5.8), Vector3(-3.8, 0.14 + 1.29, -12.5), container_mats[2] as Material, true)
	var fp_truck_glb := "semi-truck.glb" if (seed_p % 2 == 0) else "truck-trailer.glb"
	var fp_truck_len := 12.6 if (seed_p % 2 == 0) else 10.4
	District07Dressing.spawn_glb_harbor_equipment(pier, "FPFlatbedTruck", fp_truck_glb, fp_truck_len, Vector3(-3.2, 0.14, -24.5), 0.0)
	District07Dressing.spawn_harbor_forklift(pier, "FPForklift", Vector3(-3.2, 0.14, -36.5), 82.0, true)
	District07Dressing.spawn_fluttering_windsock_or_flag(pier, "FPWindFlag", Vector3(-1.4, 0.14, -18.5), (seed_p % 2 == 0), Color("#f25a24") if (seed_p % 2 == 0) else Color("#e6aa22"), 4.4, float(seed_p % 7) * 0.6)
	# Animated background harbor crew patrolling & signaling along the receding finger pier apron!
	_spawn_vista_dockworker(pier, Vector3(-1.8, 0.14, -16.0), seed_p % 4, {"axis": "z", "span": 4.2, "speed": 0.92, "phase": float(seed_p % 5) * 0.7, "warm_lit": true, "archetype": "d07_npc_dockworker"}, -pier_yaw_deg)
	_spawn_vista_dockworker(pier, Vector3(-2.1, 0.14, -31.5), (seed_p + 1) % 4, {"axis": "idle", "flip_h": false, "warm_lit": true, "archetype": "d07_npc_crane_tech"}, -pier_yaw_deg)

	# 3. 1-2 Towering Bright-Yellow Lattice STS Portal Gantry Cranes straddling the Finger Pier!
	if crane_count >= 2:
		_spawn_finger_pier_gantry_crane(pier, pier_name + "_CraneNear", Vector3(-4.8, 0.14, -27.5), mats, anim_handles, 0)
		_spawn_finger_pier_gantry_crane(pier, pier_name + "_CraneFar", Vector3(-4.8, 0.14, -52.5), mats, anim_handles, 0)
	else:
		_spawn_finger_pier_gantry_crane(pier, pier_name + "_CraneMain", Vector3(-4.8, 0.14, -36.0), mats, anim_handles, 0)

	# 4. Watertight 3/4-Perspective Moored Cargo Container Ship berthed flush along East Face (ZERO clipping!)
	# Compute exact world position from the finger pier's rotated basis so the ship is parallel to local_x = 0.0!
	var yaw_rad := deg_to_rad(pier_yaw_deg)
	var dir_xz := Vector2(-sin(yaw_rad), -cos(yaw_rad)) # local -Z in world XZ (receding into harbor)
	var east_n := Vector2(cos(yaw_rad), -sin(yaw_rad))  # local +X in world XZ (outward from east quay face)
	var d_off := ship_beam * 0.5 + 1.45
	var ship_xz := Vector2(anchor_pos.x, anchor_pos.z) + dir_xz * ship_s_mid + east_n * d_off
	var ship_pos := Vector3(ship_xz.x, WATER_Y, ship_xz.y)
	# facing_dir = -1.0 puts bow at local -X, stern/bridge at local +X, and detailed +Z bridge face toward camera!
	var ship_rot_y := 90.0 + pier_yaw_deg
	var ship := _spawn_sculpted_cargo_ship(parent, ship_name, ship_pos, ship_len, ship_beam, -1.0, mats, anim_handles, true)
	ship.rotation_degrees.y = ship_rot_y
	ship.set_meta("moored_angle_deg", absf(ship_rot_y))
	anim_handles["bobbing_ships"].append({
		"node": ship, "base_y": WATER_Y, "amp_y": 0.10, "roll_deg": 0.42, "speed": 0.58, "phase": fposmod(absf(anchor_pos.x) * 0.13, 6.28)
	})

	# Taut Mooring Hawsers tying Ship Bow & Stern to the angled Finger Pier bollards!
	var bow_s := ship_s_mid - ship_len * 0.34
	var stern_s := ship_s_mid + ship_len * 0.34
	var p_bol_b := Vector2(anchor_pos.x, anchor_pos.z) + dir_xz * (bow_s - 4.0) - east_n * 0.78
	var p_shp_b := Vector2(anchor_pos.x, anchor_pos.z) + dir_xz * bow_s + east_n * (d_off - ship_beam * 0.46)
	var p_bol_s := Vector2(anchor_pos.x, anchor_pos.z) + dir_xz * (stern_s + 4.0) - east_n * 0.78
	var p_shp_s := Vector2(anchor_pos.x, anchor_pos.z) + dir_xz * stern_s + east_n * (d_off - ship_beam * 0.46)
	_attach_pier_hawsers(parent, ship_name + "_Hawsers", [
		[Vector3(p_bol_b.x, 0.55, p_bol_b.y), Vector3(p_shp_b.x, WATER_Y + 6.8, p_shp_b.y)],
		[Vector3(p_bol_s.x, 0.55, p_bol_s.y), Vector3(p_shp_s.x, WATER_Y + 6.6, p_shp_s.y)],
	])
	return pier


static func _build_east_flank_cargo_wharf(
	parent: Node,
	mats: Dictionary,
	anim_handles: Dictionary
) -> Node3D:
	## Complementary Angled Right-Flank Cargo Wharf (X = +395..+475, Z = -8..-112) balancing the harbor basin!
	## Features overhanging concrete deck, recessed pilings & dark shadow pockets, animated lapping white surf foam,
	## a weathered crimson-red STS portal gantry crane (distinct from the left-basin yellow cranes!), dense container
	## stacks & a moored cargo freighter while leaving the wide central turquoise channel 100% open to the bridge & skyline!
	var wharf := Node3D.new()
	wharf.name = "EastFlankCargoWharf_RightFrame"
	wharf.position = Vector3(412.0, 0.0, -5.8)
	wharf.rotation_degrees.y = 26.0
	wharf.add_to_group("d07_east_flank_wharf")
	parent.add_child(wharf)

	var pier_len := 102.0
	var pier_w := 34.0
	var conc_deck := mats["pier_concrete"] as Material
	var conc_wall := mats["pier_concrete"] as Material
	var dark_piling := _make_matte(Color("#363d44"), 0.88, 0.08)
	var under_shadow := _make_matte(Color("#131a22"), 0.96, 0.02)
	var dark_fender := _make_matte(Color("#161b20"), 0.84, 0.08)
	var yellow_curb := mats["crane_yellow"] as Material
	var crimson_crane_mat := District07Dressing.make_harbor_crane_metal_mat(Color("#a83028"), 0.0, 1.1)
	var container_mats: Array = mats["containers"] as Array

	# Overhanging Concrete Deck (local_x = 0.0 .. +pier_w, west/channel-facing quay wall sits at local_x = 0.0!)
	_add_box(wharf, "EastWharfDeck", Vector3(pier_w, 0.60, pier_len), Vector3(pier_w * 0.5, -0.14, -pier_len * 0.5), conc_deck, true)
	_add_box(wharf, "EastWharfFascia", Vector3(0.46, 0.72, pier_len), Vector3(0.23, -0.22, -pier_len * 0.5), conc_wall, false)
	_add_box(wharf, "EastWharfUnderShadow", Vector3(2.1, 0.28, pier_len - 0.6), Vector3(1.10, -0.56, -pier_len * 0.5), under_shadow, false)
	_add_box(wharf, "EastWharfRecessedWall", Vector3(pier_w - 2.1, 3.65, pier_len - 1.6), Vector3(pier_w * 0.5 + 0.95, -2.20, -pier_len * 0.5), under_shadow, false)
	_add_box(wharf, "EastWharfYellowCoping", Vector3(0.44, 0.16, pier_len), Vector3(0.22, 0.19, -pier_len * 0.5), yellow_curb, false)

	var pz := -4.0
	var pi := 0
	while pz >= -pier_len + 3.0:
		_add_box(wharf, "EastPiling_%d" % pi, Vector3(0.92, 3.55, 0.98), Vector3(0.56, -2.18, pz), dark_piling, false)
		_add_box(wharf, "EastPilingCap_%d" % pi, Vector3(1.20, 0.40, 1.28), Vector3(0.60, -0.68, pz), conc_wall, false)
		_add_box(wharf, "EastFender_%d" % pi, Vector3(0.24, 2.50, 0.38), Vector3(-0.02, -1.42, pz), dark_fender, false)
		if pi % 2 == 0:
			_add_box(wharf, "EastBolBase_%d" % pi, Vector3(0.68, 0.08, 0.84), Vector3(0.84, 0.19, pz), yellow_curb, false)
			_add_box(wharf, "EastBolPost_%d" % pi, Vector3(0.32, 0.42, 0.34), Vector3(0.84, 0.41, pz), dark_fender, false)
		pz -= 4.2
		pi += 1

	# Animated White Lapping Surf Foam Skirt along the channel-facing west edge (local -X -> rotate_y = -90 deg!)
	_add_linear_water_foam_skirt(wharf, "EastWharfFoamSkirt", pier_len + 2.0, 4.4, Vector3(-1.15, WATER_Y + 0.05, -pier_len * 0.5), -90.0, 0.90, 0.68, 1.0)
	_add_water_contact_shadow(wharf, "EastWharfWaterShadow", pier_w + 8.0, pier_len + 8.0, Vector3(pier_w * 0.5 - 1.4, WATER_Y + 0.04, -pier_len * 0.5), 0.54)

	# Dense Colorful Container Stacks along East-Flank Cargo Wharf
	var cont_w := 2.45
	var cont_h := 2.58
	var cont_l := 6.2
	for r_i in range(11):
		var rz := -14.0 - float(r_i) * 7.4
		for cx_i in range(4):
			var cx := 9.2 + float(cx_i) * 4.2
			var tiers := 2 + ((r_i * 3 + cx_i * 2) % 2)
			for ti in range(tiers):
				var cmat := container_mats[(r_i * 4 + cx_i * 3 + ti + 2) % container_mats.size()] as Material
				_add_box(wharf, "EastCont_%d_%d_%d" % [r_i, cx_i, ti], Vector3(cont_w, cont_h, cont_l), Vector3(cx, 0.14 + cont_h * 0.5 + float(ti) * cont_h, rz), cmat, false)

	# Signature Weathered Crimson-Red STS Portal Gantry Crane reaching seaward (-X) over the right-flank moored freighter!
	var red_crane := _spawn_finger_pier_gantry_crane(wharf, "EastFlank_CrimsonGantryCrane", Vector3(5.6, 0.14, -44.0), mats, anim_handles, 2, crimson_crane_mat)
	red_crane.rotation_degrees.y = 180.0
	var red_crane_2 := _spawn_finger_pier_gantry_crane(wharf, "EastFlank_CrimsonGantryCrane2", Vector3(5.6, 0.14, -76.0), mats, anim_handles, 3, crimson_crane_mat)
	red_crane_2.rotation_degrees.y = 180.0

	# Moored Cargo Freighter berthed flush along the west face of East-Flank Wharf!
	var yaw_rad := deg_to_rad(26.0)
	var dir_xz := Vector2(-sin(yaw_rad), -cos(yaw_rad))
	var west_n := Vector2(-cos(yaw_rad), sin(yaw_rad))
	var ship_beam := 9.2
	var ship_s := 56.0
	var ship_xz := Vector2(412.0, -5.8) + dir_xz * ship_s + west_n * (ship_beam * 0.5 + 1.55)
	var ship := _spawn_sculpted_cargo_ship(parent, "CargoShip_EastChannelMeridian", Vector3(ship_xz.x, WATER_Y, ship_xz.y), 46.0, ship_beam, 1.0, mats, anim_handles, true)
	ship.rotation_degrees.y = 90.0 + 26.0
	anim_handles["bobbing_ships"].append({
		"node": ship, "base_y": WATER_Y, "amp_y": 0.10, "roll_deg": 0.40, "speed": 0.56, "phase": 2.3
	})
	return wharf


static func build_ocean_and_maritime_vista(
	backdrop_root: Node3D,
	mats: Dictionary,
	anim_handles: Dictionary
) -> void:
	var ocean_root := Node3D.new()
	ocean_root.name = "PortSector07_OceanVista"
	ocean_root.add_to_group("d07_harbor_ocean")
	backdrop_root.add_child(ocean_root)

	# 1. Vast Photorealistic Anisotropic Coastal Ocean Surface extending cleanly to Z = -564 under the 14-layer skyline!
	var ocean_plane := MeshInstance3D.new()
	ocean_plane.name = "HarborOceanSurface"
	var pm := PlaneMesh.new()
	pm.size = Vector2(1460.0, 580.0)
	pm.subdivide_width = 160
	pm.subdivide_depth = 96
	ocean_plane.mesh = pm
	ocean_plane.material_override = mats["ocean"] as Material
	ocean_plane.position = Vector3(360.0, WATER_Y, -274.0)
	ocean_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean_plane.add_to_group("d07_ocean_mesh")
	ocean_root.add_child(ocean_plane)

	var seabed := _add_box(ocean_root, "HarborSeabed", Vector3(1480.0, 0.6, 592.0), Vector3(360.0, WATER_Y - 3.2, -276.0), _make_matte(Color("#124562"), 0.98, 0.0))
	seabed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 1B. WEST-FLANK & COMPLEMENTARY EAST-FLANK CARGO WHARVES framing the open turquoise bay channel!
	_build_west_flank_z_container_wharf(ocean_root, mats, anim_handles)
	_build_east_flank_cargo_wharf(ocean_root, mats, anim_handles)

	# 2. TRUE-3D RECEDING FINGER PIERS & 3/4-MOORED CONTAINER SHIPS INSIDE OPEN HARBOR BASINS!
	# Breaks the flat parallel side-scrolling feel completely with 4 deep diagonal harbor basins across X = -24..+380:
	# - Finger Pier 1 (West Berth 01, frames Shot 2 at X = +25!)
	_build_receding_finger_pier_and_berth(
		ocean_root, "RecedingFingerPier_01", Vector3(-26.0, 0.0, -5.8), -52.0, 82.0, 18.0,
		"CargoShip_IronHorizon", 46.0, 9.4, 58.0, 1, mats, anim_handles
	)
	# - Finger Pier 2 (HERO Berth 02-03, exact 3/4 basin composition for Hero Shot 1 at X = +109!)
	_build_receding_finger_pier_and_berth(
		ocean_root, "RecedingFingerPier_02_Hero", Vector3(36.0, 0.0, -5.8), -52.0, 92.0, 22.0,
		"CargoShip_PacificSovereign", 46.0, 9.2, 64.0, 2, mats, anim_handles
	)
	# - Finger Pier 3 (Berth 04 Mid-East Heavy Terminal)
	_build_receding_finger_pier_and_berth(
		ocean_root, "RecedingFingerPier_03", Vector3(184.0, 0.0, -5.8), -54.0, 86.0, 20.0,
		"CargoShip_TitanFreight", 48.0, 9.4, 62.0, 2, mats, anim_handles
	)
	# - Finger Pier 4 (East Berth 05 Pierhead, frames Shot 4 at X = +330 & SPIRE LIFT A3!)
	_build_receding_finger_pier_and_berth(
		ocean_root, "RecedingFingerPier_04", Vector3(300.0, 0.0, -5.8), -50.0, 82.0, 18.0,
		"CargoShip_PierheadStar", 46.0, 9.4, 58.0, 1, mats, anim_handles
	)

	# 3. CLEAN SPACIOUS OPEN BAY CHANNEL (ZERO clunky close toy tugboats or boxy mid-bay ferries!)
	# Keeps the turquoise dual-NormalMap harbor basin wide open so the eye flows naturally from the
	# foreground pier & moored cargo freighters to the soaring sunlit white Cable-Stayed Bridge &
	# 3-layer parallax metropolis! Only 1 sleek distant liner glides gently far out near the bridge horizon.
	var cruise_1 := _spawn_sculpted_luxury_cruise_liner(ocean_root, "CruiseLiner_AureliaDawn", Vector3(312.0, WATER_Y, -162.0), 48.0, 7.6, -1.0, mats, anim_handles)
	cruise_1.add_to_group("d07_moving_bay_vessels")
	anim_handles["moving_vessels"].append({
		"node": cruise_1, "speed": 0.82, "min_x": -110.0, "max_x": 520.0,
		"base_y": WATER_Y, "amp_y": 0.08, "roll_deg": 0.24, "bob_speed": 0.40, "phase": 1.4
	})

	# Subtle Bobbing Red/Green Channel Navigation Buoys flanking outer berth approaches
	var buoy_specs := [
		{"x": 42.0,  "z": -36.0, "port": true},
		{"x": 168.0, "z": -48.0, "port": true},
		{"x": 272.0, "z": -42.0, "port": false},
		{"x": 388.0, "z": -44.0, "port": true},
	]
	for bi in range(buoy_specs.size()):
		var bs: Dictionary = buoy_specs[bi]
		_spawn_channel_buoy(ocean_root, "ChannelBuoy_%d" % bi, Vector3(float(bs["x"]), WATER_Y, float(bs["z"])), bool(bs["port"]), bi, anim_handles)

	# 4. LAYER 4: ICONIC RED-AND-WHITE BREAKWATER LIGHTHOUSE + MONUMENTAL WHITE TWIN-PYLON CABLE-STAYED BRIDGE!
	_build_layer4_breakwater_and_lighthouse(ocean_root, Vector3(138.0, WATER_Y, -68.0), mats, anim_handles, 0.88)
	_build_layer4_breakwater_and_lighthouse(ocean_root, Vector3(382.0, WATER_Y, -88.0), mats, anim_handles, 0.88)
	_build_layer4_diagonal_arch_bridge(ocean_root, mats, anim_handles)

	# 5. LAYER 5 (Z = -195 .. -495): SEAMLESS 3-LAYER / 5-PLANE 3D PARALLAX COASTAL METROPOLIS (ZERO CITY CUBES!)
	_build_layer5_coastal_skyline(ocean_root, mats, anim_handles)

	# 6. LAYER 6: NATURAL SKY CLOUDS (DRIVEN BY d07_harbor_sky.gdshader — ZERO VOXEL BOX CLOUDS!) & FLAPPING SEAGULLS!
	# (Oversized cartoon helicopter removed — crisp flapping 3D seagulls are the authentic sky life!)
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
	var white_super := District07Dressing.make_harbor_ship_hull_mat(Color("#dde4ec"), 0.14, 0.30, 2.0, 0.14)
	var plim_white := _make_matte(Color("#eef4fa"), 0.48, 0.08)
	var dark_steel := District07Dressing.make_harbor_ship_hull_mat(Color("#2b3644"), 0.16, 0.30, 0.0, 0.14)
	var deck_gray := District07Dressing.make_harbor_ship_hull_mat(Color("#40505c"), 0.18, 0.30, 0.0, 0.14)
	var bridge_glass := _make_marine_glass(Color("#081524"), 0.02)
	bridge_glass.roughness = 0.05
	bridge_glass.metallic = 0.30
	bridge_glass.metallic_specular = 0.98
	var orange_boat := _make_matte(Color("#d85224"), 0.44, 0.14)
	var container_mats: Array = mats["containers"] as Array

	var hl := length_m * 0.5
	var hb := beam_m * 0.5
	var deck_top_y := 6.90
	var hatch_h := 0.48
	var hatch_top_y := deck_top_y + hatch_h # 7.38m exact flush cargo hatch cover top!

	# Smoothly lofted lower anti-fouling red boot-top (Y = -0.6 .. +2.55m) with flat parallel midbody [-0.54*hl .. +0.56*hl]
	var boot_stations := [
		{"x": -hl,        "z_bot": hb * 0.58, "z_top": hb * 0.74, "y_bot": -0.6, "y_top": 2.55},
		{"x": -hl * 0.80, "z_bot": hb * 0.88, "z_top": hb * 0.96, "y_bot": -0.6, "y_top": 2.55},
		{"x": -hl * 0.54, "z_bot": hb * 0.96, "z_top": hb * 1.00, "y_bot": -0.6, "y_top": 2.55},
		{"x":  hl * 0.56, "z_bot": hb * 0.96, "z_top": hb * 1.00, "y_bot": -0.6, "y_top": 2.55},
		{"x":  hl * 0.74, "z_bot": hb * 0.68, "z_top": hb * 0.80, "y_bot": -0.6, "y_top": 2.55},
		{"x":  hl * 0.90, "z_bot": hb * 0.24, "z_top": hb * 0.36, "y_bot": -0.6, "y_top": 2.65},
		{"x":  hl * 1.00, "z_bot": 0.08,      "z_top": 0.14,      "y_bot": -0.4, "y_top": 2.75},
	]
	_add_mesh(ship, "SculptedBootHull", _build_lofted_hull_band(boot_stations, facing_dir, 0.12), Vector3.ZERO, red_hull, true)

	# Crisp thin white Plimsoll waterline stripe (Y = 2.55 .. 2.83m)
	var plim_stations := []
	for s in boot_stations:
		plim_stations.append({"x": s["x"], "z_bot": s["z_top"], "z_top": float(s["z_top"]) + 0.04, "y_bot": s["y_top"], "y_top": float(s["y_top"]) + 0.28})
	_add_mesh(ship, "PlimsollBand", _build_lofted_hull_band(plim_stations, facing_dir, 0.15), Vector3.ZERO, plim_white, false)

	# Smoothly lofted upper dark-navy hull with flat parallel cargo hold midbody [-0.54*hl .. +0.56*hl] at Y = 6.90m
	var upper_stations := [
		{"x": -hl,        "z_bot": hb * 0.74, "z_top": hb * 0.84, "y_bot": 2.82, "y_top": 7.15},
		{"x": -hl * 0.80, "z_bot": hb * 0.96, "z_top": hb * 1.00, "y_bot": 2.82, "y_top": 6.95},
		{"x": -hl * 0.54, "z_bot": hb * 1.00, "z_top": hb * 1.02, "y_bot": 2.82, "y_top": deck_top_y},
		{"x":  hl * 0.56, "z_bot": hb * 1.00, "z_top": hb * 1.02, "y_bot": 2.82, "y_top": deck_top_y},
		{"x":  hl * 0.74, "z_bot": hb * 0.80, "z_top": hb * 0.90, "y_bot": 2.82, "y_top": 7.30},
		{"x":  hl * 0.90, "z_bot": hb * 0.38, "z_top": hb * 0.58, "y_bot": 2.90, "y_top": 7.90},
		{"x":  hl * 1.05, "z_bot": 0.14,      "z_top": 0.24,      "y_bot": 3.00, "y_top": 8.45},
	]
	_add_mesh(ship, "SculptedUpperHull", _build_lofted_hull_band(upper_stations, facing_dir, 0.11), Vector3.ZERO, navy_hull, true)
	_add_mesh(ship, "SculptedWeatherDeck", _build_lofted_deck_cap(upper_stations, facing_dir), Vector3.ZERO, deck_gray, false)

	# Sculpted Bulbous Bow, Bow Mooring Winch, Coiled Mooring Lines, Hawsepipe Anchor & Forward Mast
	_add_cyl(ship, "BulbousBow", 1.15, 1.30, 4.4, Vector3(facing_dir * (hl * 1.01), 0.35, 0.0), Vector3(0.0, 0.0, -90.0 * facing_dir), red_hull, 12, false)
	var fore_x := facing_dir * (hl * 0.86)
	_add_cyl(ship, "ForeMast", 0.12, 0.22, 7.6, Vector3(fore_x, 11.4, 0.0), Vector3.ZERO, white_super, 8, false)
	_add_box(ship, "ForeMastCross", Vector3(0.18, 0.14, 2.8), Vector3(fore_x, 13.6, 0.0), white_super, false)
	_add_box(ship, "BowWinchDrum", Vector3(1.8, 0.95, 2.2), Vector3(facing_dir * (hl * 0.82), 8.2, 0.0), dark_steel, true)
	var hawser_rope := _make_matte(Color("#9a825c"), 0.92, 0.04)
	_add_cyl(ship, "BowLineCoilL", 0.55, 0.62, 0.38, Vector3(facing_dir * (hl * 0.78), 7.85, hb * 0.36), Vector3.ZERO, hawser_rope, 10, false)
	_add_cyl(ship, "BowLineCoilR", 0.55, 0.62, 0.38, Vector3(facing_dir * (hl * 0.78), 7.85, -hb * 0.36), Vector3.ZERO, hawser_rope, 10, false)
	_add_box(ship, "BowBreakwater", Vector3(0.45, 1.35, beam_m * 0.42), Vector3(facing_dir * (hl * 0.76), 8.3, 0.0), navy_hull, true)
	_add_box(ship, "ForeAnchor", Vector3(0.65, 0.95, 0.22), Vector3(facing_dir * (hl * 0.80), 5.6, hb * 0.64), dark_steel, true)
	# Heavy anchor hawsepipe collar + galvanized anchor chain links descending cleanly from forecastle!
	_add_cyl(ship, "HawsepipeCollar", 0.32, 0.36, 0.26, Vector3(facing_dir * (hl * 0.80), 6.25, hb * 0.62), Vector3(90.0, 0.0, 0.0), dark_steel, 8, false)
	for ch_i in range(4):
		_add_box(ship, "AnchorChainLink_%d" % ch_i, Vector3(0.16, 0.28, 0.14), Vector3(facing_dir * (hl * 0.80), 6.08 - float(ch_i) * 0.22, hb * 0.65), dark_steel, false)
	# Crisp twin deck mooring bitts & forward deck safety bollards along forecastle gunwale
	for mb_s: float in [-0.42, 0.42]:
		_add_cyl(ship, "ForeMoorBitt_%d" % int(mb_s * 100), 0.16, 0.18, 0.64, Vector3(facing_dir * (hl * 0.68), 7.45, hb * mb_s), Vector3.ZERO, white_super, 8, false)
	var fore_nav := _make_emissive(Color("#ffe6a0"), Color("#ffbe54"), 2.4)
	_add_box(ship, "ForeMastLight", Vector3(0.32, 0.32, 0.32), Vector3(fore_x, 15.2, 0.0), fore_nav, false)

	# Fine Architectural White Gunwale Railings + Stanchions strictly along the flat parallel midbody [-0.54*hl .. +0.56*hl]
	var mid_s0 := -hl * 0.54
	var mid_s1 := hl * 0.56
	var rail_len := mid_s1 - mid_s0
	var rail_cx := ((mid_s0 + mid_s1) * 0.5) * facing_dir
	for gz_sign: float in [-1.0, 1.0]:
		var gz := gz_sign * hb * 0.99
		_add_box(ship, "DeckRailTop_%d" % int(gz_sign), Vector3(rail_len, 0.08, 0.08), Vector3(rail_cx, deck_top_y + 0.96, gz), white_super, false)
		_add_box(ship, "DeckRailMid_%d" % int(gz_sign), Vector3(rail_len, 0.06, 0.06), Vector3(rail_cx, deck_top_y + 0.52, gz), white_super, false)
		for ri in range(11):
			var rx := lerpf(mid_s0, mid_s1, float(ri) / 10.0) * facing_dir
			_add_box(ship, "RailPost_%d_%d" % [int(gz_sign), ri], Vector3(0.07, 0.96, 0.07), Vector3(rx, deck_top_y + 0.48, gz), white_super, false)

	# Sculpted Tiered White Bridge Superstructure (aft) with Fine Architectural Craftsmanship:
	# Dark steel recessed window frames, exterior angled zig-zag side stairs, full perimeter deck railings,
	# white marine satcom radome, rotating radar bar, rust drip streaks & orange gravity-davit lifeboats!
	var br_s := -hl * 0.69
	var br_x := br_s * facing_dir
	_add_box(ship, "BridgeTier1", Vector3(9.2, 3.3, beam_m * 0.82), Vector3(br_x, 8.65, 0.0), white_super, true)
	_add_box(ship, "BridgeTier2", Vector3(8.2, 2.9, beam_m * 0.76), Vector3(br_x + facing_dir * 0.35, 11.75, 0.0), white_super, true)
	_add_box(ship, "BridgeTier3", Vector3(6.8, 2.5, beam_m * 0.68), Vector3(br_x + facing_dir * 0.55, 14.45, 0.0), white_super, true)
	# Sleek Overhanging Navigation Bridge Wings with sun-visor brow & recessed dark steel window frames!
	_add_box(ship, "BridgeWings", Vector3(3.6, 2.05, beam_m + 3.4), Vector3(br_x + facing_dir * 1.85, 16.65, 0.0), white_super, true)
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
		var exhaust := District07Dressing.create_harbor_steam_wisp("valve_wisp")
		exhaust.position = Vector3(br_x - facing_dir * 4.2, 19.2, 0.0)
		exhaust.scale = Vector3(1.15, 1.15, 1.15)
		ship.add_child(exhaust)

	# Exact Hull-Interior Cargo Hold Bounding Alignment:
	# Strictly aft of bow forecastle/taper (<= +0.54*hl), strictly forward of bridge superstructure (>= 2.2m margin),
	# and strictly inset >= 0.95m INSIDE hull gunwales on BOTH port & starboard sides!
	var bay_s_min := maxf(br_s + 4.6 + 2.2, -hl * 0.53)
	var bay_s_max := hl * 0.54
	var bay_z_half := hb - 0.95 # Strict >= 0.95m gunwale inset on both port & starboard!
	var usable_s := bay_s_max - bay_s_min
	var bay_gap := 0.72
	var crane_slot_gap := 2.40
	var cont_h := 2.28
	var cont_w_z := minf(2.24, (bay_z_half * 2.0 - 0.56) / 3.0)
	var row_z_off := minf(bay_z_half - cont_w_z * 0.5 - 0.14, cont_w_z + 0.28)
	var bays := clampi(int(floor((usable_s - crane_slot_gap + bay_gap) / (5.2 + bay_gap))), 3, 6)
	var cont_len := minf(5.6, (usable_s - 0.50 - crane_slot_gap - float(maxi(0, bays - 2)) * bay_gap) / float(bays))
	var aft_bays := int(bays / 2)
	var total_cargo_s := float(bays) * cont_len + float(maxi(0, bays - 2)) * bay_gap + crane_slot_gap
	var start_s := (bay_s_min + bay_s_max) * 0.5 - total_cargo_s * 0.5

	# Store exact hull/cargo-hold bounds on the ship root for programmatic verification
	var hull_x_a := bay_s_min * facing_dir
	var hull_x_b := bay_s_max * facing_dir
	ship.set_meta("hull_x_min", minf(hull_x_a, hull_x_b))
	ship.set_meta("hull_x_max", maxf(hull_x_a, hull_x_b))
	ship.set_meta("hull_z_min", -bay_z_half)
	ship.set_meta("hull_z_max", bay_z_half)
	ship.set_meta("gunwale_z_half", hb)
	ship.set_meta("deck_top_y", deck_top_y)
	ship.set_meta("hatch_top_y", hatch_top_y)
	ship.set_meta("facing_dir", facing_dir)

	var hatch_mat := District07Dressing.make_harbor_ship_hull_mat(Color("#47352f"), 0.54, 0.26, 0.0, 0.20)
	var hatch_w_z := (row_z_off + cont_w_z * 0.5) * 2.0 + 0.22
	var hatch_len_x := cont_len + 0.32
	var seed_i := int(absf(pos.x) * 3.0)
	var cur_s := start_s
	var dcrane_s := 0.0

	for bi in range(bays):
		var bs := cur_s + cont_len * 0.5
		var bx := bs * facing_dir
		# Solid raised steel cargo hatch coaming + hatch cover seated flush on deck_top_y (top == hatch_top_y!)
		_add_box(ship, "HatchCoaming_%d" % bi, Vector3(hatch_len_x, hatch_h - 0.10, hatch_w_z), Vector3(bx, deck_top_y + (hatch_h - 0.10) * 0.5, 0.0), dark_steel, false)
		_add_box(ship, "HatchCover_%d" % bi, Vector3(hatch_len_x + 0.12, 0.10, hatch_w_z + 0.12), Vector3(bx, hatch_top_y - 0.05, 0.0), hatch_mat, false)
		# Crisp container cell-guide / lashing bridge upright stanchions flanking each bay
		for lz_s: float in [-row_z_off * 0.5, row_z_off * 0.5]:
			_add_box(ship, "LashingPost_%d_%d" % [bi, int(lz_s * 10)], Vector3(0.14, 2.55, 0.14), Vector3((bs - cont_len * 0.5 - 0.18) * facing_dir, hatch_top_y + 1.275, lz_s), dark_steel, false)

		var row_zs := [-row_z_off, 0.0, row_z_off]
		for ri in range(row_zs.size()):
			var rz: float = float(row_zs[ri])
			var stack_h := 2 + ((seed_i + bi * 5 + ri * 3) % 2)
			if bi == bays - 1:
				stack_h = 2
			for ti in range(stack_h):
				var cmat := container_mats[(seed_i + bi * 7 + ti * 3 + ri * 2) % container_mats.size()] as Material
				# Exact zero-gap snap: tier 0 bottom == hatch_top_y, each upper tier sits flush on tier below!
				var cy := hatch_top_y + cont_h * 0.5 + float(ti) * cont_h
				var cmi := _add_box(ship, "DeckCont_%d_%d_%d" % [bi, ri, ti], Vector3(cont_len, cont_h, cont_w_z), Vector3(bx, cy, rz), cmat, false)
				cmi.add_to_group("d07_ship_containers")
				cmi.set_meta("ship_root_name", ship_name)
				cmi.set_meta("tier", ti)
				cmi.set_meta("hatch_top_y", hatch_top_y)
				cmi.set_meta("cont_size", Vector3(cont_len, cont_h, cont_w_z))

		if bi == aft_bays - 1:
			dcrane_s = cur_s + cont_len + crane_slot_gap * 0.5
			cur_s += cont_len + crane_slot_gap
		else:
			cur_s += cont_len + bay_gap

	# Shipboard Deck Crane pedestal seated cleanly in dedicated open crane slot between aft & forward bays (ZERO container clipping!)
	var dcrane_x := dcrane_s * facing_dir
	_add_cyl(ship, "DeckCranePed", 0.58, 0.78, 8.6, Vector3(dcrane_x, deck_top_y + 4.3, 0.0), Vector3.ZERO, mats["crane_yellow"] as Material, 10, false)
	_add_box(ship, "DeckCraneCab", Vector3(1.55, 1.45, 1.45), Vector3(dcrane_x, deck_top_y + 9.1, 0.0), mats["crane_yellow"] as Material, false)
	var dc_jib := _add_box(ship, "DeckCraneJib", Vector3(11.5, 0.50, 0.50), Vector3(dcrane_x + facing_dir * 4.8, deck_top_y + 11.8, 0.0), mats["crane_yellow"] as Material, false)
	dc_jib.rotation_degrees.z = 26.0 * facing_dir

	# Crisp animated white lapping waterline surf skirt hugging cleanly OUTSIDE the red hull + bulbous bow + dark reflection!
	_add_water_contact_shadow(ship, "HullWaterReflection", length_m * 1.18, beam_m * 2.40, Vector3(0.0, 0.04, 0.42), 0.68)
	_add_oval_foam_collar(ship, "WaterlineFoam", length_m + 6.4, beam_m + 6.8, 0.96, 1, 0.54, 1.05)
	# Crisp linear white lapping surf ribbons directly hugging the parallel red hull sides (port & starboard)!
	_add_linear_water_foam_skirt(ship, "HullSideFoamNear", length_m * 0.80, 3.6, Vector3(0.0, 0.065, hb + 1.05), 0.0, 0.94, 0.62, 1.10)
	_add_linear_water_foam_skirt(ship, "HullSideFoamFar", length_m * 0.80, 3.6, Vector3(0.0, 0.065, -(hb + 1.05)), 180.0, 0.90, 0.58, 1.10)
	var bow_foam := _add_oval_foam_collar(ship, "BulbousBowFoam", 11.4, beam_m * 0.95, 0.94, 1, 0.44, 1.25)
	bow_foam.position = Vector3(facing_dir * (hl * 0.98), 0.068, 0.0)
	if not is_moored:
		var wake := _add_mesh(ship, "SternVWake", _build_v_wake_mesh(34.0, hb * 0.82, hb * 1.85), Vector3(-facing_dir * hl, 0.10, 0.0), _make_v_wake_mat(0.50))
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
	_add_mesh(tug, "TugHull", _build_lofted_hull_band(stations, facing_dir, 0.22), Vector3.ZERO, red_mat, true)
	_add_mesh(tug, "TugDeck", _build_lofted_deck_cap(stations, facing_dir), Vector3.ZERO, deck_mat, false)
	# Heavy black push-bow bumper & row of cylindrical rubber tire fenders along hull side!
	_add_cyl(tug, "PushBowFender", 0.52, 0.56, 2.35, Vector3(facing_dir * 6.95, 1.75, 0.0), Vector3.ZERO, rubber_mat, 10, false)
	for fi in range(6):
		var fx := lerpf(-4.8, 3.8, float(fi) / 5.0) * facing_dir
		_add_cyl(tug, "SideTire_%d" % fi, 0.34, 0.34, 0.26, Vector3(fx, 1.32, 2.72), Vector3(90.0, 0.0, 0.0), rubber_mat, 10, false)

	# Weathered PBR Deckhouse, Sleek Low-Profile Wheelhouse with Recessed Dark Glass Mullions, Railings & Stacks
	_add_box(tug, "Deckhouse", Vector3(5.4, 1.72, 3.45), Vector3(-facing_dir * 0.4, 2.74, 0.0), white_mat, true)
	_add_box(tug, "DeckhouseBulwark", Vector3(5.55, 0.24, 3.58), Vector3(-facing_dir * 0.4, 1.98, 0.0), black_mat, false)
	_add_box(tug, "Wheelhouse", Vector3(3.15, 1.48, 2.65), Vector3(facing_dir * 0.8, 4.34, 0.0), white_mat, true)
	_add_box(tug, "WheelhouseGlass", Vector3(3.26, 0.56, 2.76), Vector3(facing_dir * 0.85, 4.52, 0.0), glass_mat, false)
	for tm_i in range(4):
		var tmx := facing_dir * (0.85 + lerpf(-1.25, 1.25, float(tm_i) / 3.0))
		_add_box(tug, "TugGlassMull_%d" % tm_i, Vector3(0.09, 0.60, 2.80), Vector3(tmx, 4.52, 0.0), black_mat, false)
	_add_box(tug, "WheelhouseVisor", Vector3(3.55, 0.14, 2.98), Vector3(facing_dir * 0.9, 5.14, 0.0), red_mat, false)
	_add_box(tug, "TugRoofRailN", Vector3(4.8, 0.05, 0.05), Vector3(-facing_dir * 0.4, 4.18, 1.68), black_mat, false)
	_add_box(tug, "TugRoofRailF", Vector3(4.8, 0.05, 0.05), Vector3(-facing_dir * 0.4, 4.18, -1.68), black_mat, false)
	_add_box(tug, "TugNavNear", Vector3(0.20, 0.20, 0.20), Vector3(facing_dir * 1.35, 4.98, 1.44), nav_grn if facing_dir > 0.0 else nav_red, false)
	_add_box(tug, "TugNavFar", Vector3(0.20, 0.20, 0.20), Vector3(facing_dir * 1.35, 4.98, -1.44), nav_red if facing_dir > 0.0 else nav_grn, false)
	for sz: float in [-0.78, 0.78]:
		_add_cyl(tug, "TugStack_%d" % int(sz * 100), 0.22, 0.28, 2.35, Vector3(-facing_dir * 1.85, 4.65, sz), Vector3(0.0, 0.0, 11.0 * facing_dir), black_mat, 8, false)
	_add_cyl(tug, "TugMast", 0.06, 0.09, 3.1, Vector3(facing_dir * 0.6, 6.68, 0.0), Vector3.ZERO, white_mat, 8, false)
	_add_box(tug, "TugMastCross", Vector3(0.08, 0.08, 1.48), Vector3(facing_dir * 0.6, 7.45, 0.0), white_mat, false)
	_add_box(tug, "TugMastLight", Vector3(0.18, 0.18, 0.18), Vector3(facing_dir * 0.6, 8.22, 0.0), mast_warm, false)
	# Aft towing winch & coiled hawser
	_add_cyl(tug, "TowWinch", 0.40, 0.40, 1.32, Vector3(-facing_dir * 4.1, 2.22, 0.0), Vector3(90.0, 0.0, 0.0), _make_matte(Color("#9e5424"), 0.68, 0.22), 10, false)

	_add_water_contact_shadow(tug, "TugWaterShadow", 16.5, 9.2, Vector3(0.0, 0.04, 0.2), 0.56)
	_add_oval_foam_collar(tug, "TugWaterlineFoam", 15.2, 7.6, 0.78, 1, 0.42, 1.15)
	var wake := _add_mesh(tug, "TugWake", _build_v_wake_mesh(19.5, 2.0, 5.4), Vector3(-facing_dir * 6.3, 0.05, 0.0), _make_v_wake_mat(0.64))
	if facing_dir < 0.0:
		wake.scale.x = -1.0
	return tug


static func _spawn_coastal_commuter_ferry(
	parent: Node,
	node_name: String,
	pos: Vector3,
	facing_dir: float,
	mats: Dictionary,
	anim_handles: Dictionary
) -> Node3D:
	## Sleek Low-Profile Maritime Commuter Ferry (25m long) cruising across the mid-bay channel
	## with realistic muted marine navy/off-white hull, dark-tinted mullioned panoramic glass strips,
	## fine perimeter deck stanchion railings, angled forward wheelhouse & animated waterline foam + V-wake!
	var ferry := Node3D.new()
	ferry.name = node_name
	ferry.position = pos
	ferry.add_to_group("d07_commuter_ferries")
	ferry.add_to_group("d07_pleasure_vessels")
	parent.add_child(ferry)

	var hull_blue := District07Dressing.make_harbor_ship_hull_mat(Color("#23496c"), 0.18, 0.34, 0.0, 0.16)
	var boot_red := _make_matte(Color("#7a2a28"), 0.52, 0.14)
	var deck_white := District07Dressing.make_harbor_ship_hull_mat(Color("#d4dce4"), 0.14, 0.34, 2.0, 0.16)
	var trim_navy := _make_matte(Color("#1c3c58"), 0.46, 0.24)
	var deck_floor := _make_matte(Color("#3e4f5c"), 0.72, 0.14)
	var rail_steel := _make_matte(Color("#4c5a68"), 0.44, 0.62)
	var glass_mat := _make_marine_glass(Color("#0c1c2a"), 0.06)
	var orange_ring := _make_matte(Color("#cc4c22"), 0.50, 0.08)
	var nav_warm := _make_emissive(Color("#ffe6a8"), Color("#ffbc54"), 1.8)

	var stations := [
		{"x": -12.4, "z_bot": 2.25, "z_top": 2.68, "y_bot": -0.42, "y_top": 1.82},
		{"x": -5.8,  "z_bot": 2.68, "z_top": 3.05, "y_bot": -0.45, "y_top": 1.92},
		{"x":  4.6,  "z_bot": 2.55, "z_top": 2.95, "y_bot": -0.42, "y_top": 2.08},
		{"x":  10.0, "z_bot": 1.32, "z_top": 1.82, "y_bot": -0.28, "y_top": 2.42},
		{"x":  13.0, "z_bot": 0.16, "z_top": 0.32, "y_bot": -0.08, "y_top": 2.70},
	]
	_add_mesh(ferry, "FerryHullBlue", _build_lofted_hull_band(stations, facing_dir, 0.18), Vector3.ZERO, hull_blue, true)
	_add_mesh(ferry, "FerryMainDeck", _build_lofted_deck_cap(stations, facing_dir), Vector3.ZERO, deck_floor, false)
	_add_box(ferry, "FerryBootStripe", Vector3(21.4, 0.36, 5.65), Vector3(0.0, 0.18, 0.0), boot_red, false)
	_add_box(ferry, "FerrySheerStripe", Vector3(22.2, 0.20, 6.08), Vector3(facing_dir * 0.2, 1.90, 0.0), deck_white, false)

	# Sleek Lower Passenger Cabin Deck with dark mullioned panoramic glass strip
	_add_box(ferry, "FerryLowerCabin", Vector3(17.2, 1.85, 5.20), Vector3(-facing_dir * 1.0, 2.88, 0.0), deck_white, true)
	_add_box(ferry, "FerryLowerGlass", Vector3(15.2, 0.78, 5.32), Vector3(-facing_dir * 0.7, 3.04, 0.0), glass_mat, false)
	_add_box(ferry, "FerryBlueBand", Vector3(17.4, 0.30, 5.28), Vector3(-facing_dir * 1.0, 2.26, 0.0), trim_navy, false)
	for lmi in range(8):
		var lmx := (-facing_dir * 0.7) + lerpf(-7.0, 7.0, float(lmi) / 7.0)
		_add_box(ferry, "FerryLowMull_%d" % lmi, Vector3(0.11, 0.82, 5.36), Vector3(lmx, 3.04, 0.0), trim_navy, false)

	# Low-Profile Upper Commuter Deck + Fine Perimeter Stanchion Railings
	_add_box(ferry, "FerryUpperDeckFloor", Vector3(18.6, 0.22, 5.48), Vector3(-facing_dir * 1.2, 3.88, 0.0), deck_white, true)
	_add_box(ferry, "FerryUpperCabin", Vector3(11.6, 1.58, 4.45), Vector3(facing_dir * 0.4, 4.74, 0.0), deck_white, true)
	_add_box(ferry, "FerryUpperGlass", Vector3(10.2, 0.68, 4.56), Vector3(facing_dir * 0.6, 4.86, 0.0), glass_mat, false)
	for umi in range(6):
		var umx := (facing_dir * 0.6) + lerpf(-4.6, 4.6, float(umi) / 5.0)
		_add_box(ferry, "FerryUpMull_%d" % umi, Vector3(0.10, 0.72, 4.60), Vector3(umx, 4.86, 0.0), trim_navy, false)
	_add_box(ferry, "FerryUpperRoof", Vector3(12.8, 0.18, 4.72), Vector3(facing_dir * 0.1, 5.60, 0.0), trim_navy, false)
	# Fine upper deck railings & vertical stanchions (replaces thick slab look!)
	for rzs: float in [-2.66, 2.66]:
		_add_box(ferry, "FerryDeckRailTop_%d" % int(rzs * 10), Vector3(18.2, 0.055, 0.055), Vector3(-facing_dir * 1.2, 4.62, rzs), rail_steel, false)
		_add_box(ferry, "FerryDeckRailMid_%d" % int(rzs * 10), Vector3(18.2, 0.045, 0.045), Vector3(-facing_dir * 1.2, 4.30, rzs), rail_steel, false)
		for spi in range(9):
			var spx := (-facing_dir * 1.2) + lerpf(-8.9, 8.9, float(spi) / 8.0)
			_add_box(ferry, "FerryRailPost_%d_%d" % [int(rzs * 10), spi], Vector3(0.05, 0.68, 0.05), Vector3(spx, 4.32, rzs), rail_steel, false)

	# Streamlined Forward Pilot Wheelhouse with raked windshield, sleek funnel & radar bar
	_add_box(ferry, "FerryBridgeCab", Vector3(3.6, 1.18, 3.25), Vector3(facing_dir * 4.5, 6.24, 0.0), deck_white, true)
	_add_box(ferry, "FerryBridgeGlass", Vector3(3.1, 0.54, 3.36), Vector3(facing_dir * 4.7, 6.34, 0.0), glass_mat, false)
	var fwind := _add_box(ferry, "FerryBowWindshield", Vector3(0.28, 0.66, 3.20), Vector3(facing_dir * 6.35, 6.30, 0.0), glass_mat, false)
	fwind.rotation_degrees.z = 16.0 * facing_dir
	_add_cyl(ferry, "FerryFunnel", 0.48, 0.62, 1.75, Vector3(-facing_dir * 3.4, 6.42, 0.0), Vector3(0.0, 0.0, 14.0 * facing_dir), trim_navy, 10, false)
	_add_cyl(ferry, "FerryRadarMast", 0.06, 0.09, 1.75, Vector3(facing_dir * 4.2, 7.62, 0.0), Vector3.ZERO, deck_white, 8, false)
	var fradar := Node3D.new()
	fradar.name = "FerryRadarSpinner"
	fradar.position = Vector3(facing_dir * 4.2, 8.38, 0.0)
	ferry.add_child(fradar)
	_add_box(fradar, "FerryRadarBar", Vector3(1.55, 0.11, 0.16), Vector3.ZERO, deck_white, false)
	anim_handles["radars"].append(fradar)
	_add_box(ferry, "FerryMastLight", Vector3(0.18, 0.18, 0.18), Vector3(facing_dir * 4.2, 8.72, 0.0), nav_warm, false)
	for lri in range(3):
		var lrx := (-5.0 + float(lri) * 4.6) * facing_dir
		_add_box(ferry, "FerryLifeRing_%d" % lri, Vector3(0.46, 0.46, 0.12), Vector3(lrx, 4.35, 2.70), orange_ring, false)

	_add_water_contact_shadow(ferry, "FerryWaterShadow", 29.0, 10.6, Vector3(0.0, 0.04, 0.25), 0.56)
	_add_oval_foam_collar(ferry, "FerryWaterlineFoam", 27.2, 8.8, 0.82, 1, 0.44, 1.15)
	var fwake := _add_mesh(ferry, "FerryVWake", _build_v_wake_mesh(30.0, 2.4, 7.0), Vector3(-facing_dir * 12.6, 0.06, 0.0), _make_v_wake_mat(0.66))
	if facing_dir < 0.0:
		fwake.scale.x = -1.0
	return ferry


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
		_add_cyl(tanker, "DeckPipe_%d" % int(pz * 10), 0.30, 0.30, length_m * 0.48, Vector3(0.0, 4.55, pz), Vector3(0.0, 0.0, 90.0), pipe_silver, 8, false)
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
	## Refined Maritime Channel Navigation Buoy (~45% smaller than before, realistic thin open 4-leg steel
	## lattice light-tower & compact glowing maritime beacon — ZERO chunky plastic cones!).
	var b := Node3D.new()
	b.name = buoy_name
	b.position = pos
	b.add_to_group("d07_channel_buoys")
	parent.add_child(b)

	var col := Color("#b6342c") if is_port_red else Color("#1f7d4d")
	var glow_col := Color("#ff463c") if is_port_red else Color("#3cf288")
	var body_mat := _make_matte(col, 0.50, 0.38)
	var steel_mat := _make_matte(Color("#2e3740"), 0.48, 0.68)
	var lamp_mat := _make_emissive(glow_col.lightened(0.25), glow_col, 2.6)
	anim_handles["buoy_mats"].append(lamp_mat)

	# Compact low-freeboard steel float canister (scaled down ~45%)
	_add_cyl(b, "FloatBase", 0.62, 0.72, 0.46, Vector3(0.0, 0.14, 0.0), Vector3.ZERO, body_mat, 12, false)
	_add_cyl(b, "FloatCollar", 0.66, 0.66, 0.10, Vector3(0.0, 0.38, 0.0), Vector3.ZERO, steel_mat, 12, false)

	# Thin Open 4-Leg Steel Lattice Light-Tower (height ~1.30m)
	var tower_h := 1.28
	var r_bot := 0.34
	var r_top := 0.14
	for leg_i in range(4):
		var ang := float(leg_i) * PI * 0.5 + PI * 0.25
		var p0 := Vector3(cos(ang) * r_bot, 0.40, sin(ang) * r_bot)
		var p1 := Vector3(cos(ang) * r_top, 0.40 + tower_h, sin(ang) * r_top)
		var dv := p1 - p0
		var leg := _add_box(b, "LatticeLeg_%d" % leg_i, Vector3(0.045, 0.045, dv.length()), (p0 + p1) * 0.5, body_mat, false)
		leg.basis = Basis.looking_at(dv.normalized(), Vector3.UP)
	# Mid lattice ring & daymark cross-vane
	_add_cyl(b, "LatticeRingMid", 0.25, 0.25, 0.045, Vector3(0.0, 1.02, 0.0), Vector3.ZERO, body_mat, 8, false)
	_add_box(b, "DaymarkPanelA", Vector3(0.32, 0.22, 0.03), Vector3(0.0, 1.32, 0.0), body_mat, false)
	_add_box(b, "DaymarkPanelB", Vector3(0.03, 0.22, 0.32), Vector3(0.0, 1.32, 0.0), body_mat, false)
	# Compact Maritime Lantern Guard & Glowing Beacon
	_add_cyl(b, "BeaconPedestal", 0.16, 0.18, 0.08, Vector3(0.0, 1.70, 0.0), Vector3.ZERO, steel_mat, 8, false)
	_add_cyl(b, "BeaconLamp", 0.095, 0.095, 0.18, Vector3(0.0, 1.83, 0.0), Vector3.ZERO, lamp_mat, 8, false)
	_add_oval_foam_collar(b, "FoamRing", 2.05, 2.05, 0.38)

	anim_handles["buoys"].append({
		"node": b,
		"base_y": pos.y,
		"phase": float(idx) * 1.15,
		"speed": 1.35 + float(idx % 3) * 0.22,
	})


# ==============================================================================
# LAYER 4 (Z = -115 .. -188): MONUMENTAL BAY SUSPENSION BRIDGE, LIGHTHOUSE & PENINSULA
# ==============================================================================

static func _make_misty_horizon_metal_mat(base_col: Color, mist_amount: float = 0.45) -> ShaderMaterial:
	## Clean bright coastal morning sky-blue atmospheric haze steel shader for Layer 4 distant structures
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec4 steel_col : source_color = vec4(0.60, 0.68, 0.76, 1.0);
uniform vec4 mist_low : source_color = vec4(0.70, 0.86, 0.96, 1.0);
uniform vec4 mist_high : source_color = vec4(0.62, 0.82, 0.96, 1.0);
uniform float mist_strength : hint_range(0.0, 1.0) = 0.45;
varying vec3 v_wpos;
void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float elev = max(0.0, v_wpos.y + 2.6);
	float dist_z = max(0.0, -v_wpos.z);
	float dist_m = smoothstep(105.0, 240.0, dist_z);
	float low_m = (1.0 - smoothstep(0.0, 26.0, elev)) * 0.28;
	float mf = clamp(dist_m * mist_strength + low_m * 0.35, 0.08, 0.68);
	vec3 mcol = mix(mist_low.rgb, mist_high.rgb, smoothstep(4.0, 56.0, elev));
	ALBEDO = mix(steel_col.rgb, mcol, mf);
	EMISSION = mcol * mf * 0.04;
	ROUGHNESS = mix(0.56, 0.88, mf);
	METALLIC = mix(0.38, 0.06, mf);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("steel_col", base_col)
	sm.set_shader_parameter("mist_strength", mist_amount)
	return sm


static func _make_bridge_steel_mat(
	base_col: Color,
	mist_amount: float = 0.12,
	rust_amt: float = 0.06,
	metal_ov: float = 0.12,
	rough_ov: float = 0.44
) -> ShaderMaterial:
	## Sunlit Architectural White-Concrete & Silver-Cable Bridge PBR Shader (d07_bridge_steel.gdshader)!
	return District07Dressing.make_harbor_bridge_steel_mat(base_col, mist_amount, rust_amt, 0.24, metal_ov, rough_ov)


static func _bridge_camber_y(local_x: float) -> float:
	## Smooth gentle parabolic bridge deck camber: peaks at +19.6m mid-span, settles cleanly to +15.2m at viaducts!
	var t := clampf(absf(local_x) / 220.0, 0.0, 1.0)
	return lerpf(19.6, 15.2, t * t)


static func _build_layer4_diagonal_arch_bridge(parent: Node, mats: Dictionary, anim_handles: Dictionary) -> void:
	## Monumental Diagonal Sunlit White Twin-Pylon Cable-Stayed Bridge (Sutong / Stonecutters / Erasmus scale!):
	## Sweeps diagonally from West-Flank Container Wharf (X = +36, Z = -95) across the open turquoise harbor
	## bay into the East Metropolis Waterfront (X = +264, Z = -195), featuring:
	##  - Two soaring sculpted white-concrete A-frame / inverted-Y pylons (96m tall above water!) with
	##    recessed architectural shadow flutes, concrete fender caissons + animated surf foam & red peak beacons
	##  - 88 crisp fan-arranged pale silver-white metallic steel stay cables (ZERO cluttered truss cross-bracing!)
	##  - Sleek gently cambered aerodynamic box-girder deck with dark asphalt, crisp white dashed lane lines,
	##    slender curved streetlamps & grounded multi-pier concrete viaduct columns at both landings
	##  - Real .glb moving bridge traffic (Kenney Car Kit sedans, SUVs, vans, trucks + semi-trucks) flush on asphalt!
	var p_west := Vector3(36.0, WATER_Y, -95.0)
	var p_east := Vector3(264.0, WATER_Y, -195.0)
	var span_vec := p_east - p_west
	var main_span := span_vec.length() # ~249.0m sweeping diagonal bay crossing!
	var half_span := main_span * 0.5
	var mid_pos := (p_west + p_east) * 0.5
	var yaw_rad := atan2(-span_vec.z, span_vec.x)
	var yaw_deg := rad_to_deg(yaw_rad) # ~ +23.68 deg diagonal sweep into -Z!

	var bridge := Node3D.new()
	bridge.name = "Layer4_WhiteCableStayedBridge"
	bridge.position = mid_pos
	bridge.rotation_degrees.y = yaw_deg
	bridge.add_to_group("d07_layer4_bridge")
	bridge.add_to_group("d07_cable_stayed_bridge")
	bridge.add_to_group("d07_diagonal_arch_bridge")
	bridge.set_meta("bridge_type", "twin_pylon_cable_stayed")
	bridge.set_meta("start_pos", p_west)
	bridge.set_meta("end_pos", p_east)
	bridge.set_meta("z_span", absf(p_east.z - p_west.z))
	bridge.set_meta("yaw_deg", yaw_deg)
	bridge.set_meta("pylon_count", 2)
	bridge.set_meta("pylon_height_m", 96.0)
	parent.add_child(bridge)

	# Sunlit Architectural White-Concrete, Slate Box-Girder, Pale Silver-White Stay Cables & Roadway Materials
	var pylon_white := _make_bridge_steel_mat(Color("#eef3f7"), 0.12, 0.05, 0.10, 0.44)
	var pylon_flute := _make_bridge_steel_mat(Color("#c4d2de"), 0.14, 0.06, 0.16, 0.50)
	var deck_white := _make_bridge_steel_mat(Color("#e6edf4"), 0.12, 0.06, 0.14, 0.44)
	var deck_slate := _make_bridge_steel_mat(Color("#8c9eae"), 0.14, 0.08, 0.24, 0.52)
	var stay_cable_mat := _make_bridge_steel_mat(Color("#dde8f2"), 0.10, 0.02, 0.64, 0.26)
	var anchor_steel := _make_bridge_steel_mat(Color("#9eb0c0"), 0.12, 0.06, 0.56, 0.34)
	var conc_caisson := mats["pier_concrete"] as Material
	var asphalt_mat := _make_matte(Color("#2a313a"), 0.86, 0.06)
	var lane_white := _make_matte(Color("#e8eef4"), 0.62, 0.04)
	var center_yellow := _make_matte(Color("#e0b23c"), 0.64, 0.06)
	var lamp_pole_mat := _make_matte(Color("#c8d4e0"), 0.28, 0.72)
	var lamp_glow := _make_emissive(Color("#fff4d4"), Color("#ffd88a"), 1.55)
	var aviation_red := _make_emissive(Color("#ff4c44"), Color("#ff221a"), 2.8)
	anim_handles["beacon_mats"].append(aviation_red)

	var deck_half_w := 7.6  # Sleek 15.2m wide 4-lane aerodynamic highway deck
	var west_ext := -260.0  # Extends solidly onto West-Flank Container Wharf!
	var east_ext := 285.0   # Connects seamlessly into distant East Metropolis waterfront!

	# 1. SLEEK GENTLY CAMBERED AERODYNAMIC BOX-GIRDER DECK, ASPHALT, LANE MARKINGS & STREETLAMPS
	var deck_segs := 30
	var seg_step := (east_ext - west_ext) / float(deck_segs)
	for si in range(deck_segs):
		var x0 := west_ext + float(si) * seg_step
		var x1 := x0 + seg_step
		var xm := (x0 + x1) * 0.5
		var y0 := _bridge_camber_y(x0)
		var y1 := _bridge_camber_y(x1)
		var ym := (y0 + y1) * 0.5
		var slope_rad := atan2(y1 - y0, seg_step)
		var seg_len := Vector2(seg_step, y1 - y0).length() + 0.16

		var dseg := Node3D.new()
		dseg.name = "CableDeckSeg_%02d" % si
		dseg.position = Vector3(xm, ym, 0.0)
		dseg.rotation.z = slope_rad
		bridge.add_child(dseg)

		# Sleek white concrete upper deck slab + tapered aerodynamic slate box-girder belly
		_add_box(dseg, "DeckTopSlab", Vector3(seg_len, 0.92, deck_half_w * 2.0 + 0.8), Vector3(0.0, 0.0, 0.0), deck_white, true)
		_add_box(dseg, "DeckAeroBelly", Vector3(seg_len, 1.38, deck_half_w * 1.48), Vector3(0.0, -1.08, 0.0), deck_slate, true)
		# Crisp white aerodynamic outer wind-fairing noses (near +Z & far -Z)
		for fz: float in [-1.0, 1.0]:
			var nose := _add_box(dseg, "AeroFairing_%d" % int(fz), Vector3(seg_len, 0.72, 1.15), Vector3(0.0, -0.32, fz * (deck_half_w + 0.52)), deck_white, false)
			nose.rotation_degrees.x = fz * 26.0
			# Sloped white concrete side Jersey barrier & slim silver safety rail
			_add_box(dseg, "SideBarrier_%d" % int(fz), Vector3(seg_len, 0.82, 0.44), Vector3(0.0, 0.86, fz * (deck_half_w - 0.12)), deck_white, false)
			_add_box(dseg, "SideRail_%d" % int(fz), Vector3(seg_len, 0.10, 0.10), Vector3(0.0, 1.48, fz * (deck_half_w - 0.08)), lamp_pole_mat, false)

		# Dark textured asphalt roadway surface (top sits flush at local Y = +0.58 -> world deck_y + 0.58!)
		_add_box(dseg, "AsphaltSurface", Vector3(seg_len, 0.24, deck_half_w * 2.0 - 1.1), Vector3(0.0, 0.46, 0.0), asphalt_mat, false)
		# Crisp double amber centerline & dashed white lane divider stripes!
		_add_box(dseg, "CenterLineA", Vector3(seg_len, 0.03, 0.14), Vector3(0.0, 0.59, 0.16), center_yellow, false)
		_add_box(dseg, "CenterLineB", Vector3(seg_len, 0.03, 0.14), Vector3(0.0, 0.59, -0.16), center_yellow, false)
		for lz: float in [-3.45, 3.45]:
			for di in range(2):
				var dx := -seg_len * 0.26 + float(di) * (seg_len * 0.52)
				_add_box(dseg, "LaneDash_%d_%d" % [int(lz * 10), di], Vector3(4.2, 0.03, 0.15), Vector3(dx, 0.59, lz), lane_white, false)

		# Slender curved silver highway streetlamp poles along the deck (every segment on center median or outer curb)
		if si >= 1 and si <= deck_segs - 2:
			_add_cyl(dseg, "LampPole", 0.08, 0.12, 4.4, Vector3(0.0, 2.75, 0.0), Vector3.ZERO, lamp_pole_mat, 8, false)
			for arm_z: float in [-1.0, 1.0]:
				var arm := _add_box(dseg, "LampArm_%d" % int(arm_z), Vector3(0.10, 0.10, 1.85), Vector3(0.0, 5.05, arm_z * 0.86), lamp_pole_mat, false)
				arm.rotation_degrees.x = -arm_z * 14.0
				_add_box(dseg, "LampHead_%d" % int(arm_z), Vector3(0.24, 0.12, 0.52), Vector3(0.0, 5.18, arm_z * 1.72), lamp_glow, false)

	# 2. TWO SOARING SCULPTED WHITE-CONCRETE A-FRAME / INVERTED-Y PYLONS (96m TALL ABOVE WATER!)
	var pylon_xs := [-62.0, 62.0]
	var pylon_top_y := 96.0
	var pylon_join_y := 59.5
	var stay_cable_count := 0

	for p_idx in range(pylon_xs.size()):
		var px := float(pylon_xs[p_idx])
		var ptag := "West" if p_idx == 0 else "East"
		var p_deck_y := _bridge_camber_y(px)

		var pylon := Node3D.new()
		pylon.name = "CablePylon_%s" % ptag
		pylon.position = Vector3(px, 0.0, 0.0)
		pylon.add_to_group("d07_bridge_pylons")
		bridge.add_child(pylon)

		# 2A. Heavy Stepped Concrete Marine Fender Caisson Footing seated deep in the ocean + animated surf foam!
		_add_box(pylon, "CaissonSubmerged", Vector3(13.6, 5.2, 29.8), Vector3(0.0, 0.6, 0.0), conc_caisson, true)
		_add_box(pylon, "CaissonPlinth", Vector3(11.4, 3.2, 26.8), Vector3(0.0, 4.4, 0.0), pylon_white, true)
		# Rounded/beveled hydrodynamic cutwater noses at both ends of the marine caisson
		for cz_s: float in [-1.0, 1.0]:
			_add_cyl(pylon, "CaissonNose_%d" % int(cz_s), 5.6, 6.4, 5.2, Vector3(0.0, 0.6, cz_s * 14.4), Vector3.ZERO, conc_caisson, 12, false)
			_add_cyl(pylon, "CaissonCapNose_%d" % int(cz_s), 4.8, 5.3, 3.2, Vector3(0.0, 4.4, cz_s * 13.0), Vector3.ZERO, pylon_white, 12, false)
		var p_foam := _add_oval_foam_collar(pylon, "PylonSurfFoam_%s" % ptag, 20.5, 42.0, 0.90, 2, 0.58, 0.92)
		p_foam.position = Vector3(0.0, 0.065, 0.0)
		_add_water_contact_shadow(pylon, "PylonWaterShadow_%s" % ptag, 23.0, 45.0, Vector3(0.0, 0.04, 0.0), 0.60)

		# 2B. Twin Graceful Tapered Inclined White-Concrete A-Frame Legs (Y = 5.4m -> 60.0m)
		# Starts wide at z = +-11.2m, clears deck cleanly at z = +-9.7m, converges into inverted-Y mast at Y = 59.5m!
		var leg_tiers := 6
		for side_z: float in [-1.0, 1.0]:
			var stag := "N" if side_z > 0.0 else "F"
			for ti in range(leg_tiers):
				var u0 := float(ti) / float(leg_tiers)
				var u1 := float(ti + 1) / float(leg_tiers)
				var ly0 := lerpf(5.0, pylon_join_y + 1.0, u0)
				var ly1 := lerpf(5.0, pylon_join_y + 1.0, u1)
				var lz0 := side_z * lerpf(11.2, 1.45, u0)
				var lz1 := side_z * lerpf(11.2, 1.45, u1)
				var p0 := Vector3(0.0, ly0, lz0)
				var p1 := Vector3(0.0, ly1, lz1)
				var dv := p1 - p0
				var wx := lerpf(4.9, 3.3, (u0 + u1) * 0.5)
				var wz := lerpf(3.4, 2.3, (u0 + u1) * 0.5)
				var leg_seg := _add_box(pylon, "AFrameLeg_%s_%d" % [stag, ti], Vector3(wx, wz, dv.length() + 0.45), (p0 + p1) * 0.5, pylon_white, true)
				leg_seg.basis = Basis.looking_at(dv.normalized(), Vector3.RIGHT)
				# Recessed vertical architectural shadow flute strip along front & rear faces of each leg!
				var fl_seg := _add_box(pylon, "AFrameFlute_%s_%d" % [stag, ti], Vector3(wx * 0.40, wz + 0.16, dv.length() + 0.20), (p0 + p1) * 0.5, pylon_flute, false)
				fl_seg.basis = leg_seg.basis

		# 2C. Three Sculpted Architectural Concrete Cross-Beams tying the A-frame legs cleanly!
		# Lower portal cross-beam supporting the aerodynamic bridge deck
		_add_box(pylon, "LowerCrossBeam", Vector3(4.2, 3.1, 20.6), Vector3(0.0, p_deck_y - 2.65, 0.0), pylon_white, true)
		_add_box(pylon, "LowerCrossFlute", Vector3(4.45, 0.85, 19.4), Vector3(0.0, p_deck_y - 2.65, 0.0), pylon_flute, false)
		# Mid-height sleek A-frame portal tie beam (Y = 41.5m)
		_add_box(pylon, "MidCrossBeam", Vector3(3.2, 2.35, 9.6), Vector3(0.0, 41.5, 0.0), pylon_white, true)
		# Upper A-frame convergence collar (Y = 59.5m)
		_add_box(pylon, "UpperJoinCollar", Vector3(4.2, 3.2, 5.4), Vector3(0.0, pylon_join_y, 0.0), pylon_white, true)

		# 2D. Soaring Tapered Upper Inverted-Y Mast & Cable Anchor Saddle Zone (Y = 60.0m -> 96.0m!)
		var mast_tiers := 4
		for mi in range(mast_tiers):
			var u0 := float(mi) / float(mast_tiers)
			var u1 := float(mi + 1) / float(mast_tiers)
			var ym0 := lerpf(pylon_join_y + 0.8, pylon_top_y, u0)
			var ym1 := lerpf(pylon_join_y + 0.8, pylon_top_y, u1)
			var mh := (ym1 - ym0) + 0.25
			var mwx := lerpf(3.9, 2.5, (u0 + u1) * 0.5)
			var mwz := lerpf(4.4, 2.6, (u0 + u1) * 0.5)
			_add_box(pylon, "UpperMast_%d" % mi, Vector3(mwx, mh, mwz), Vector3(0.0, (ym0 + ym1) * 0.5, 0.0), pylon_white, true)
			# Recessed dark-slate vertical shadow flute + stainless cable anchor spine along upper mast
			_add_box(pylon, "MastFlute_%d" % mi, Vector3(mwx * 0.36, mh + 0.05, mwz + 0.16), Vector3(0.0, (ym0 + ym1) * 0.5, 0.0), pylon_flute, false)
			_add_box(pylon, "MastAnchorSpine_%d" % mi, Vector3(mwx + 0.18, mh - 0.10, mwz * 0.38), Vector3(0.0, (ym0 + ym1) * 0.5, 0.0), anchor_steel, false)

		# Architectural Pylon Crown Cap, Slender Lightning Spire & Subtle Red Aviation Warning Beacon!
		_add_box(pylon, "PylonCrownCap", Vector3(2.9, 1.35, 3.0), Vector3(0.0, pylon_top_y + 0.65, 0.0), pylon_white, false)
		_add_cyl(pylon, "PylonSpire", 0.08, 0.24, 5.4, Vector3(0.0, pylon_top_y + 4.0, 0.0), Vector3.ZERO, lamp_pole_mat, 8, false)
		_add_box(pylon, "PylonAviationBeacon", Vector3(0.62, 0.62, 0.62), Vector3(0.0, pylon_top_y + 6.9, 0.0), aviation_red, false)

		# 2E. CRISP FAN-ARRANGED STEEL STAY CABLES (11 pairs fore & aft on both deck outer edges = 44 per pylon!)
		var cables_per_fan := 11
		for side_x: float in [-1.0, 1.0]:
			var xtag := "L" if side_x < 0.0 else "R"
			for side_z: float in [-1.0, 1.0]:
				var ztag := "F" if side_z > 0.0 else "B"
				var deck_edge_z := side_z * (deck_half_w + 0.15)
				for ci in range(cables_per_fan):
					var u := float(ci) / float(cables_per_fan - 1)
					var top_y := lerpf(66.5, 92.8, u)
					var top_z := side_z * lerpf(1.45, 0.95, u)
					var p_top := Vector3(px + side_x * 1.15, top_y, top_z)
					var deck_dx := side_x * lerpf(11.5, 57.5, u)
					var deck_x := px + deck_dx
					var p_bot := Vector3(deck_x, _bridge_camber_y(deck_x) + 0.55, deck_edge_z)
					var dv := p_bot - p_top
					var cable := _add_box(
						bridge,
						"StayCable_%s_%s_%s_%02d" % [ptag, xtag, ztag, ci],
						Vector3(0.145, 0.145, dv.length()),
						(p_top + p_bot) * 0.5,
						stay_cable_mat,
						false
					)
					cable.basis = Basis.looking_at(dv.normalized(), Vector3.UP)
					cable.add_to_group("d07_bridge_stay_cables")
					# Neat metallic deck anchor collar bracket where stay cable meets deck edge
					_add_box(bridge, "CableAnchor_%s_%s_%s_%02d" % [ptag, xtag, ztag, ci], Vector3(0.56, 0.58, 0.42), p_bot, anchor_steel, false)
					stay_cable_count += 1

	bridge.set_meta("stay_cable_count", stay_cable_count)

	# 3. GROUNDED MULTI-PIER CONCRETE VIADUCT COLUMNS AT BOTH WEST WHARF & EAST METROPOLIS LANDINGS!
	var viaduct_xs := [-126.0, -160.0, -194.0, -228.0, 126.0, 160.0, 194.0, 228.0, 262.0]
	for vx: float in viaduct_xs:
		var v_deck_y := _bridge_camber_y(vx)
		var col_h := v_deck_y - 1.2
		_add_box(bridge, "ViaductCaisson_%d" % int(vx), Vector3(5.8, 3.6, deck_half_w * 1.78), Vector3(vx, 0.8, 0.0), conc_caisson, false)
		for vz: float in [-deck_half_w * 0.56, deck_half_w * 0.56]:
			_add_box(bridge, "ViaductCol_%d_%d" % [int(vx), int(vz)], Vector3(2.8, col_h, 2.8), Vector3(vx, col_h * 0.5 + 0.4, vz), pylon_white, true)
			_add_box(bridge, "ViaductColFlute_%d_%d" % [int(vx), int(vz)], Vector3(1.1, col_h - 1.2, 2.95), Vector3(vx, col_h * 0.5 + 0.4, vz), pylon_flute, false)
		_add_box(bridge, "ViaductHammerCap_%d" % int(vx), Vector3(3.8, 1.55, deck_half_w * 1.92), Vector3(vx, v_deck_y - 1.55, 0.0), pylon_white, true)
		var vf := _add_oval_foam_collar(bridge, "ViaductFoam_%d" % int(vx), 9.5, deck_half_w * 2.1, 0.65, 2, 0.42, 1.0)
		vf.position = Vector3(vx, 0.055, 0.0)

	# 4. REAL .GLB MOVING TRAFFIC ON THE CABLE-STAYED BRIDGE (ZERO procedural box cars!)
	var car_models := [
		{"file": "sedan.glb",            "len": 4.45},
		{"file": "suv.glb",              "len": 4.65},
		{"file": "sedan-sports.glb",     "len": 4.35},
		{"file": "van.glb",              "len": 5.10},
		{"file": "suv-luxury.glb",       "len": 4.85},
		{"file": "hatchback-sports.glb", "len": 4.25},
		{"file": "delivery.glb",         "len": 5.35},
		{"file": "truck.glb",            "len": 5.15},
		{"file": "truck-flat.glb",       "len": 5.05},
	]
	var modern_paints := [
		Color("#9ca6b2"), # Metallic silver
		Color("#3c444f"), # Gunmetal charcoal
		Color("#dce2e8"), # Pearl white
		Color("#283e56"), # Deep maritime navy
		Color("#546c80"), # Slate blue
		Color("#6b3036"), # Dark burgundy
		Color("#8e887e"), # Champagne titanium
		Color("#46525e"), # Graphite steel
	]
	var veh_count := 42
	var min_vx := west_ext + 14.0
	var max_vx := east_ext - 14.0
	var road_span := max_vx - min_vx
	for ci in range(veh_count):
		var dir := 1.0 if ci % 2 == 0 else -1.0
		var lane_z := (2.05 if (ci % 4 < 2) else 4.85) * dir
		var start_x := min_vx + (float(ci) / float(veh_count)) * road_span
		var road_y := _bridge_camber_y(start_x) + 0.59
		var yaw := 90.0 if dir > 0.0 else -90.0

		var veh: Node3D
		if ci % 10 == 0:
			# Real .glb articulated semi-truck cruising in the outer freight lane!
			veh = District07Dressing.spawn_glb_harbor_equipment(
				bridge, "BridgeSemiTruck_%02d" % ci, "semi-truck.glb", 11.8,
				Vector3(start_x, road_y, 4.85 * dir), yaw, Color(1, 1, 1), false
			)
		else:
			var spec: Dictionary = car_models[ci % car_models.size()]
			var pcol: Color = modern_paints[(ci * 3 + 1) % modern_paints.size()]
			veh = District07Dressing.spawn_glb_vehicle(
				bridge, "BridgeVehicleGLB_%02d" % ci, str(spec["file"]), float(spec["len"]),
				pcol, Vector3(start_x, road_y, lane_z), yaw, 0.08, false
			)
		veh.add_to_group("d07_bridge_traffic_vehicles")
		veh.set_meta("flush_road_y", road_y)

		var base_spd := 10.2 if (ci % 10 == 0) else (14.0 + float(ci % 5) * 2.2)
		anim_handles["bridge_traffic"].append({
			"node": veh,
			"speed": dir * base_spd,
			"min_x": min_vx - 6.0,
			"max_x": max_vx + 6.0,
			"camber_peak_y": 19.6 + 0.59,
			"camber_end_y": 15.2 + 0.59,
			"camber_half_span": 220.0,
		})


static func _build_layer4_breakwater_and_lighthouse(
	parent: Node,
	base_pos: Vector3,
	mats: Dictionary,
	anim_handles: Dictionary,
	scale_mult: float = 1.0
) -> void:
	## Iconic Red-and-White Horizontally Banded Masonry Lighthouse on an Armored Concrete Breakwater Pierhead!
	## Framed cleanly in the open turquoise harbor basin right in front of the diagonal Arch Bridge landing!
	var root := Node3D.new()
	root.name = "DistantBreakwaterLighthouse_%d" % int(base_pos.x)
	root.position = base_pos
	root.scale = Vector3.ONE * scale_mult
	root.add_to_group("d07_harbor_lighthouse")
	parent.add_child(root)

	var conc_deck := mats["pier_concrete"] as Material
	var conc_wall := mats["pier_concrete"] as Material
	var armor_stone_dry := _make_matte(Color("#6b737a"), 0.92, 0.04)
	var armor_stone_mid := _make_matte(Color("#505962"), 0.88, 0.06)
	var armor_stone_wet := _make_matte(Color("#323c44"), 0.64, 0.08)
	var steel_rail := _make_matte(Color("#262f38"), 0.42, 0.74)
	var white_tower := _make_matte(Color("#dce2e8"), 0.56, 0.06)
	var red_band := _make_matte(Color("#aa2822"), 0.50, 0.08)
	var dark_cap := _make_matte(Color("#202830"), 0.42, 0.68)
	var lantern_glow := _make_emissive(Color("#fff8dc"), Color("#ffe498"), 2.4)
	var dock_lamp := _make_emissive(Color("#fff2c8"), Color("#ffd278"), 1.6)
	var stone_mats := [armor_stone_dry, armor_stone_mid, armor_stone_wet]

	# 1. Layered Weathered Concrete Breakwater Pierhead & Jetty Mole Core
	_add_cyl(root, "BreakwaterHeadWall", 4.7, 5.1, 2.7, Vector3(0.0, 1.40, 0.0), Vector3.ZERO, conc_wall, 14, true)
	_add_cyl(root, "BreakwaterHeadDeck", 5.0, 5.0, 0.38, Vector3(0.0, 2.92, 0.0), Vector3.ZERO, conc_deck, 14, true)
	_add_box(root, "BreakwaterSeawallCore", Vector3(25.0, 2.7, 5.8), Vector3(-14.0, 1.40, 0.0), conc_wall, false)
	_add_box(root, "BreakwaterDeckSlab", Vector3(25.6, 0.38, 6.2), Vector3(-14.0, 2.92, 0.0), conc_deck, true)

	# 1B. Multi-Tiered Irregular Stacked Coastal Armor Rocks / Riprap Boulders sloping down into animated white surf!
	# 3 staggered concentric rings around the circular lighthouse pierhead (outer wet splash boulders -> upper dry riprap!)
	var rock_idx := 0
	var head_tiers := [
		{"r": 7.6, "y": 0.42, "cnt": 18, "sz": Vector3(2.15, 1.25, 1.85), "mat_i": 2},
		{"r": 6.4, "y": 1.15, "cnt": 16, "sz": Vector3(1.90, 1.30, 1.65), "mat_i": 1},
		{"r": 5.4, "y": 1.92, "cnt": 14, "sz": Vector3(1.60, 1.18, 1.45), "mat_i": 0},
	]
	for ht: Dictionary in head_tiers:
		var cnt := int(ht["cnt"])
		var rad := float(ht["r"])
		var ry := float(ht["y"])
		var bsz: Vector3 = ht["sz"]
		var base_mi := int(ht["mat_i"])
		for hi in range(cnt):
			var ang := float(hi) / float(cnt) * TAU + float(base_mi) * 0.24
			# Skip angles tucked straight inside the west jetty mole (-X)
			if cos(ang) < -0.78 and absf(sin(ang)) < 0.48:
				continue
			var jitter_r := rad + sin(float(hi * 5 + base_mi) * 1.9) * 0.42
			var px := cos(ang) * jitter_r
			var pz := sin(ang) * jitter_r
			var s_mul := 0.84 + fposmod(sin(float(hi * 11 + base_mi * 3)) * 17.3, 0.34)
			var rmat: Material = stone_mats[clampi(base_mi + (hi % 2) - 1, 0, 2)] as Material
			var blk := _add_box(root, "HeadArmorRock_%d" % rock_idx, bsz * s_mul, Vector3(px, ry + sin(float(hi) * 2.1) * 0.16, pz), rmat, base_mi == 0)
			blk.rotation_degrees = Vector3(
				12.0 + sin(float(hi) * 3.1) * 14.0,
				rad_to_deg(-ang) + cos(float(hi) * 2.3) * 22.0,
				sin(float(hi) * 4.2) * 16.0
			)
			blk.add_to_group("d07_breakwater_armor_rocks")
			rock_idx += 1

	# Staggered multi-tier riprap armor boulder slopes lining both flanks & west nose of the jetty mole!
	for side_z: float in [-1.0, 1.0]:
		for tier_i in range(3):
			var z_off := side_z * (4.9 - float(tier_i) * 0.92)
			var y_off := 0.40 + float(tier_i) * 0.76
			var step_x := 2.05 + float(tier_i) * 0.25
			var bx := -26.8 + float(tier_i) * 0.8
			var bi_r := 0
			while bx <= -4.4:
				var jx := bx + sin(float(bi_r * 3 + tier_i) * 2.1) * 0.28
				var jz := z_off + cos(float(bi_r * 5 + tier_i) * 1.7) * 0.34
				var bsz := Vector3(1.95 - float(tier_i) * 0.18, 1.18, 1.65 - float(tier_i) * 0.15)
				var rmat: Material = stone_mats[2 - tier_i] as Material
				var rock := _add_box(root, "MoleArmorRock_%d_%d_%d" % [int(side_z), tier_i, bi_r], bsz, Vector3(jx, y_off, jz), rmat, tier_i == 2)
				rock.rotation_degrees = Vector3(
					side_z * (16.0 - float(tier_i) * 3.0) + sin(float(bi_r) * 2.7) * 9.0,
					sin(float(bi_r * 7 + tier_i)) * 28.0,
					cos(float(bi_r * 4)) * 12.0
				)
				rock.add_to_group("d07_breakwater_armor_rocks")
				bx += step_x
				bi_r += 1

	# Small classic black harbor lamp posts along the breakwater deck (just like ref/Gemini_Generated_Image (1).jpeg!)
	for lx: float in [-21.0, -13.0, -6.5]:
		_add_cyl(root, "JettyLampPole_%d" % int(-lx), 0.08, 0.11, 2.8, Vector3(lx, 4.45, 2.1), Vector3.ZERO, steel_rail, 8, false)
		_add_box(root, "JettyLampHead_%d" % int(-lx), Vector3(0.38, 0.42, 0.38), Vector3(lx, 5.95, 2.1), dock_lamp, false)

	# Frothy Animated White Surf Foam (foam_mode = 2) & Deep Submerged Stone Shadow clearly hugging the outer breakwater rocks!
	var head_foam := _add_oval_foam_collar(root, "BreakwaterHeadSurfFoam", 26.8, 26.8, 0.96, 2, 0.64, 0.92)
	head_foam.position = Vector3(0.5, 0.065, 0.0)
	var mole_foam := _add_oval_foam_collar(root, "BreakwaterMoleSurfFoam", 44.5, 22.0, 0.94, 2, 0.60, 0.90)
	mole_foam.position = Vector3(-14.5, 0.06, 0.0)
	_add_linear_water_foam_skirt(root, "BreakwaterFrontSurfSkirt", 26.0, 3.8, Vector3(-14.5, 0.068, 6.2), 0.0, 0.92, 0.58, 1.05)
	_add_water_contact_shadow(root, "BreakwaterWaterShadow", 50.0, 23.0, Vector3(-11.0, 0.04, 0.0), 0.62)

	# 2. Iconic Crisp Red-and-White Horizontally Banded Conical Lighthouse (total height ~20.8m above water!)
	_add_cyl(root, "LighthousePlinth", 3.1, 3.5, 1.6, Vector3(0.0, 3.85, 0.0), Vector3.ZERO, conc_wall, 12, true)
	_add_cyl(root, "TowerWhite1", 2.40, 2.82, 3.6, Vector3(0.0, 6.45, 0.0), Vector3.ZERO, white_tower, 16, true)
	_add_cyl(root, "TowerRed1", 2.08, 2.40, 3.2, Vector3(0.0, 9.85, 0.0), Vector3.ZERO, red_band, 16, true)
	_add_cyl(root, "TowerWhite2", 1.78, 2.08, 3.2, Vector3(0.0, 13.05, 0.0), Vector3.ZERO, white_tower, 16, true)
	_add_cyl(root, "TowerRed2", 1.54, 1.78, 2.6, Vector3(0.0, 15.95, 0.0), Vector3.ZERO, red_band, 16, true)
	_add_cyl(root, "GalleryDeck", 2.28, 2.05, 0.44, Vector3(0.0, 17.45, 0.0), Vector3.ZERO, dark_cap, 16, false)
	_add_cyl(root, "GalleryRail", 2.22, 2.22, 0.65, Vector3(0.0, 17.98, 0.0), Vector3.ZERO, dark_cap, 16, false)
	_add_cyl(root, "LanternGlass", 1.28, 1.28, 1.95, Vector3(0.0, 18.85, 0.0), Vector3.ZERO, lantern_glow, 16, false)
	_add_cyl(root, "LanternRoof", 0.16, 1.68, 1.75, Vector3(0.0, 20.65, 0.0), Vector3.ZERO, red_band, 16, false)

	# Subtle Rotating Morning Lighthouse Beacon Pivot
	var beam_pivot := Node3D.new()
	beam_pivot.name = "LighthouseBeamPivot"
	beam_pivot.position = Vector3(0.0, 18.85, 0.0)
	root.add_child(beam_pivot)
	anim_handles["lighthouse_pivots"].append(beam_pivot)


# ==============================================================================
# LAYER 5 (Z = -195 .. -495): SEAMLESS 3-LAYER / 5-PLANE 3D PARALLAX METROPOLIS
# (ZERO PROCEDURAL TIN-CAN CUBES — HIGH-RES TRANSPARENT PANORAMAS WITH REAL Z PARALLAX!)
# ==============================================================================

static func _spawn_skyline_parallax_plane(
	parent: Node,
	plane_name: String,
	tex_filename: String,
	width_m: float,
	aspect_ratio: float,
	center_x: float,
	z_pos: float,
	rot_y_deg: float,
	haze_amount: float,
	flip_x: bool,
	edge_fade_left: float,
	edge_fade_right: float,
	render_prio: int,
	brightness: float = 1.08,
	layer_opacity: float = 1.0
) -> MeshInstance3D:
	## Mounts an aspect-ratio-preserved vertical QuadMesh backdrop seated flush at the exact ocean
	## waterline (bottom edge at WATER_Y - 0.35m so seawalls sit cleanly IN the water with ZERO gap!).
	var height_m := width_m / maxf(aspect_ratio, 0.1)
	var bottom_y := WATER_Y - 0.35
	var center_y := bottom_y + height_m * 0.5

	var qm := QuadMesh.new()
	qm.size = Vector2(width_m, height_m)
	var mi := MeshInstance3D.new()
	mi.name = plane_name
	mi.mesh = qm
	mi.position = Vector3(center_x, center_y, z_pos)
	mi.rotation_degrees.y = rot_y_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = District07Dressing.make_skyline_parallax_mat(
		tex_filename,
		haze_amount,
		Color(0.68, 0.84, 0.96),
		flip_x,
		edge_fade_left,
		edge_fade_right,
		render_prio,
		brightness,
		layer_opacity
	)
	mi.add_to_group("d07_skyline_parallax_planes")
	mi.set_meta("skyline_texture", tex_filename)
	mi.set_meta("z_depth", z_pos)
	mi.set_meta("haze_amount", haze_amount)
	mi.set_meta("bottom_y", bottom_y)
	mi.set_meta("plane_size", Vector2(width_m, height_m))
	parent.add_child(mi)
	return mi


static func _build_layer5_coastal_skyline(parent: Node, _mats: Dictionary, anim_handles: Dictionary) -> void:
	## 5 Overlapping True-3D Z-Depth Parallax Metropolis Backdrops (Z = -195 .. -495):
	##  - ZERO procedural tin-can city cubes!
	##  - Uses skyline_front.png (1493x153), skyline_mid.png (1493x382), skyline_far.png (1493x338)
	##    preserving exact native aspect ratios, seated flush at WATER_Y - 0.35m (IN the water!).
	##  - Progressive coastal morning haze (0.16 -> 0.34 -> 0.56 -> 0.76 -> 0.85) delivers rich
	##    genuine 3D parallax motion as the player runs along the pier & swings 7 stories high on cranes!
	var root := Node3D.new()
	root.name = "Layer5_CoastalSkyline"
	root.add_to_group("d07_far_skyline")
	root.add_to_group("d07_coastal_island_metropolis")
	root.add_to_group("d07_parallax_metropolis")
	parent.add_child(root)

	const ASPECT_FRONT: float = 1493.0 / 153.0 # 9.7582 : 1
	const ASPECT_MID: float   = 1493.0 / 382.0 # 3.9084 : 1
	const ASPECT_FAR: float   = 1493.0 / 338.0 # 4.4172 : 1

	# Layer 1 (Waterfront Front — Z = -195..-215, haze = 0.15):
	# Crisp detailed waterfront buildings, brick/glass offices & ferry terminals spanning X = +185..+610
	_spawn_skyline_parallax_plane(
		root, "SkylineParallax_L1_Front", "skyline_front.png",
		425.0, ASPECT_FRONT, 397.5, -205.0, -2.6, 0.15, false, 0.04, 0.06, -1, 1.04, 1.0
	)
	# Subtle matching concrete waterfront seawall, promenade boulevard strip & waterline surf grounding Layer 1 cleanly!
	var seawall_conc := _make_matte(Color("#8c9aa6"), 0.86, 0.06)
	var blvd_asphalt := _make_matte(Color("#36414c"), 0.88, 0.06)
	var shore_wall := _add_box(root, "SkylineL1_SeawallApron", Vector3(416.0, 2.2, 10.5), Vector3(397.5, WATER_Y - 0.35, -200.5), seawall_conc, false)
	shore_wall.rotation_degrees.y = -2.6
	var shore_road := _add_box(root, "SkylineL1_BoulevardRoad", Vector3(414.0, 0.22, 6.2), Vector3(397.5, WATER_Y + 0.78, -200.2), blvd_asphalt, false)
	shore_road.rotation_degrees.y = -2.6
	var shore_shadow := _add_water_contact_shadow(root, "SkylineL1_WaterlineShadow", 422.0, 14.0, Vector3(397.5, WATER_Y + 0.04, -195.2), 0.52)
	shore_shadow.rotation_degrees.y = -2.6
	var shore_foam := _add_linear_water_foam_skirt(root, "SkylineL1_WaterlineFoam", 418.0, 4.8, Vector3(397.5, WATER_Y + 0.055, -195.0), -2.6, 0.58, 0.36, 0.85)
	shore_foam.add_to_group("d07_skyline_waterline_grounding")

	# Layer 2 (Downtown High-Rises — Z = -265..-290, haze = 0.32):
	# Dense iconic modern glass skyscrapers rising majestically above Layer 1 across X = +165..+640
	_spawn_skyline_parallax_plane(
		root, "SkylineParallax_L2_Mid", "skyline_mid.png",
		475.0, ASPECT_MID, 402.5, -278.0, -2.8, 0.32, false, 0.06, 0.06, -2, 1.03, 1.0
	)

	# Layer 3 (Deep Center-Right Metropolis — Z = -345..-375, haze = 0.54):
	# Broad tall skyline extending further left behind the main cable-stayed bridge span (X = +75..+620)
	_spawn_skyline_parallax_plane(
		root, "SkylineParallax_L3_Far", "skyline_far.png",
		545.0, ASPECT_FAR, 347.5, -360.0, -3.0, 0.54, false, 0.08, 0.07, -3, 1.02, 1.0
	)

	# Layer 4 (Ghostly Horizon Center Channel Continuation — Z = -440, haze = 0.74):
	# Horizontally flipped skyline_mid.png visible right through the center channel beneath the bridge!
	_spawn_skyline_parallax_plane(
		root, "SkylineParallax_L4_HorizonCenter", "skyline_mid.png",
		640.0, ASPECT_MID, 275.0, -440.0, -1.8, 0.74, true, 0.12, 0.08, -4, 1.02, 0.96
	)

	# Layer 5 (Ghostly Endless Far-Right Horizon Continuation — Z = -492, haze = 0.84):
	# Horizontally flipped skyline_far.png continuing endlessly past the far-right coastline!
	_spawn_skyline_parallax_plane(
		root, "SkylineParallax_L5_HorizonEast", "skyline_far.png",
		740.0, ASPECT_FAR, 510.0, -492.0, -1.2, 0.84, true, 0.10, 0.12, -5, 1.02, 0.92
	)

	# Subtle Real .glb Waterfront Boulevard Traffic seated 100% flush on SkylineL1_BoulevardRoad!
	var blvd_root := Node3D.new()
	blvd_root.name = "SkylineL1_BoulevardTrafficRoot"
	blvd_root.position = Vector3(397.5, WATER_Y + 0.90, -200.2)
	blvd_root.rotation_degrees.y = -2.6
	root.add_child(blvd_root)
	var blvd_models := [
		{"file": "sedan.glb", "len": 4.4},
		{"file": "suv.glb", "len": 4.6},
		{"file": "van.glb", "len": 5.0},
		{"file": "delivery.glb", "len": 5.2},
	]
	var blvd_paints := [
		Color("#9aa4b0"), Color("#444e5a"), Color("#d6dce2"), Color("#324a62"), Color("#6a3b3e"),
	]
	var blvd_min_x := -180.0
	var blvd_max_x := 180.0
	var blvd_count := 12
	for bi in range(blvd_count):
		var dir := 1.0 if bi % 2 == 0 else -1.0
		var bx := lerpf(blvd_min_x, blvd_max_x, float(bi) / float(blvd_count))
		var bz := 1.35 if dir > 0.0 else -1.35
		var spec: Dictionary = blvd_models[bi % blvd_models.size()]
		var bcar := District07Dressing.spawn_glb_vehicle(
			blvd_root, "WaterfrontBlvdVehicle_%02d" % bi, str(spec["file"]), float(spec["len"]),
			blvd_paints[bi % blvd_paints.size()], Vector3(bx, 0.0, bz),
			90.0 if dir > 0.0 else -90.0, 0.22, false
		)
		bcar.add_to_group("d07_waterfront_traffic_vehicles")
		anim_handles["bridge_traffic"].append({
			"node": bcar,
			"speed": dir * (10.5 + float(bi % 4) * 2.0),
			"min_x": blvd_min_x,
			"max_x": blvd_max_x,
		})

	root.set_meta("parallax_plane_count", 5)
	root.set_meta("procedural_city_cubes", 0)
	root.set_meta("layer_z_depths", [-205.0, -278.0, -360.0, -440.0, -492.0])


# ==============================================================================
# LAYER 6: NATURAL SKY CLOUDS (IN d07_harbor_sky.gdshader — ZERO BOX CLOUDS!)
#          & ARTICULATED 3D SEAGULLS + DISTANT AIR TRAFFIC
# ==============================================================================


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
	var gull_white := _make_emissive(Color("#ffffff"), Color("#f0f8ff"), 0.35)
	gull_white.roughness = 0.62
	# Bright coastal white seagull silhouettes with clean pale-blue-grey upper wings & crisp dark tips
	var gull_grey := _make_emissive(Color("#e8f0f6"), Color("#dceaf4"), 0.22)
	gull_grey.roughness = 0.68
	var gull_tip := _make_matte(Color("#323d48"), 0.72, 0.08)
	var gull_beak := _make_matte(Color("#f49222"), 0.44, 0.06)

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
