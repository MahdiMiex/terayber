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


static func _build_rounded_crown_mesh() -> ArrayMesh:
	## Unit Hong Kong IFC-style architectural stepped octagonal crown (crisp flat top parapet with gentle
	## beveled architectural shoulder — NEVER a pointy egg or bullet dome!) with clean outward PBR normals!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 8
	var rings := [
		{"y": -0.50, "r": 0.50},
		{"y":  0.22, "r": 0.49},
		{"y":  0.42, "r": 0.43},
		{"y":  0.50, "r": 0.36},
	]
	for ri in range(rings.size() - 1):
		var y0 := float(rings[ri]["y"])
		var r0 := float(rings[ri]["r"])
		var y1 := float(rings[ri + 1]["y"])
		var r1 := float(rings[ri + 1]["r"])
		for si in range(segs):
			var a0 := (float(si) + 0.5) / float(segs) * TAU
			var a1 := (float(si + 1) + 0.5) / float(segs) * TAU
			var p0 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p1 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p2 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var p3 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			_add_quad(st, p0, p3, p2, p1, 1.0)
	# Flat architectural roof cap closing the octagonal parapet cleanly
	var top_center := Vector3(0.0, 0.50, 0.0)
	for si in range(segs):
		var a0 := (float(si) + 0.5) / float(segs) * TAU
		var a1 := (float(si + 1) + 0.5) / float(segs) * TAU
		var p0 := Vector3(cos(a0) * 0.36, 0.50, sin(a0) * 0.36)
		var p1 := Vector3(cos(a1) * 0.36, 0.50, sin(a1) * 0.36)
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(top_center)
		st.set_uv(Vector2(p0.x + 0.5, p0.z + 0.5)); st.add_vertex(p0)
		st.set_uv(Vector2(p1.x + 0.5, p1.z + 0.5)); st.add_vertex(p1)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


static func _build_chamfered_crown_mesh() -> ArrayMesh:
	## Unit architectural sloped/chamfered skyscraper crown prism (base 1x1 at Y=-0.5, slanted wedge top at Y=+0.5)
	## with clean outward normals & tangents so real PBR glass facade maps project seamlessly across angled crowns!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b0 := Vector3(-0.5, -0.5,  0.5) # front-left bottom
	var b1 := Vector3( 0.5, -0.5,  0.5) # front-right bottom
	var b2 := Vector3( 0.5, -0.5, -0.5) # back-right bottom
	var b3 := Vector3(-0.5, -0.5, -0.5) # back-left bottom
	var t0 := Vector3(-0.5, -0.05,  0.5) # front-left low eave (crisp 35-45 deg architectural slant!)
	var t1 := Vector3( 0.5,  0.50,  0.5) # front-right high peak
	var t2 := Vector3( 0.5,  0.50, -0.5) # back-right high peak
	var t3 := Vector3(-0.5, -0.05, -0.5) # back-left low eave
	# Front face (+Z)
	_add_quad(st, b0, t0, t1, b1, 1.0)
	# Back face (-Z)
	_add_quad(st, b2, t2, t3, b3, 1.0)
	# Right high face (+X)
	_add_quad(st, b1, t1, t2, b2, 1.0)
	# Left low face (-X)
	_add_quad(st, b3, t3, t0, b0, 1.0)
	# Sloped angled glass crown face (faces -X/+Y cleanly!)
	_add_quad(st, t0, t3, t2, t1, 1.0)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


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

	# 4. Parked Container Flatbed Semi-Trucks, Container Chassis Trailers, Yellow Forklift, Windsock & Harbor Crew!
	var truck_w1 := District07Dressing.spawn_flatbed_container_truck(wharf, "WestWharfTruck_1", Vector3(-27.8, 0.14, -18.5), 1.0, Color("#cc8220"), container_mats[2] as Material)
	truck_w1.rotation_degrees.y = 90.0
	var truck_w2 := District07Dressing.spawn_flatbed_container_truck(wharf, "WestWharfTruck_2", Vector3(-27.8, 0.14, -44.0), -1.0, Color("#245878"), container_mats[0] as Material)
	truck_w2.rotation_degrees.y = 90.0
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

	# Single vivid blue foreground container + parked flatbed container semi-truck, yellow forklift, windsock & crew!
	_add_box(pier, "FPApronBlueCont", Vector3(2.45, 2.58, 5.8), Vector3(-3.8, 0.14 + 1.29, -12.5), container_mats[2] as Material, true)
	var truck := District07Dressing.spawn_flatbed_container_truck(pier, "FPFlatbedTruck", Vector3(-3.2, 0.14, -24.5), 1.0, Color("#d48a22"), container_mats[0] as Material)
	truck.rotation_degrees.y = 90.0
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

	# Active Maritime Bay Traffic (Moving Ferry, Escort Tugboat & Patrol Launches with crisp animated white V-wakes!)
	var tug_1 := _spawn_harbor_tugboat(ocean_root, "HarborTug_Atlas", Vector3(154.0, WATER_Y, -34.0), -1.0, mats)
	tug_1.rotation_degrees.y = 24.0
	anim_handles["bobbing_ships"].append({"node": tug_1, "base_y": WATER_Y, "amp_y": 0.13, "roll_deg": 1.2, "speed": 1.10, "phase": 0.7})

	# Underway Working Red-and-Black Tugboat cruising smoothly across the mid-bay channel (Z = -58)
	var tug_escort := _spawn_harbor_tugboat(ocean_root, "HarborTug_EscortRunner", Vector3(208.0, WATER_Y, -58.0), -1.0, mats)
	tug_escort.add_to_group("d07_moving_bay_vessels")
	anim_handles["moving_vessels"].append({
		"node": tug_escort, "speed": -2.1, "min_x": -75.0, "max_x": 455.0,
		"base_y": WATER_Y, "amp_y": 0.12, "roll_deg": 1.15, "bob_speed": 1.12, "phase": 1.8
	})

	# Blue-and-White Double-Deck Coastal Commuter Ferry cruising across the main harbor channel (Z = -70) with white V-wake!
	var ferry_1 := _spawn_coastal_commuter_ferry(ocean_root, "CommuterFerry_BayBreeze", Vector3(106.0, WATER_Y, -70.0), 1.0, mats, anim_handles)
	ferry_1.add_to_group("d07_moving_bay_vessels")
	anim_handles["moving_vessels"].append({
		"node": ferry_1, "speed": 2.4, "min_x": -95.0, "max_x": 485.0,
		"base_y": WATER_Y, "amp_y": 0.11, "roll_deg": 0.75, "bob_speed": 0.92, "phase": 0.4
	})

	var pilot_1 := _spawn_coastal_pilot_launch(ocean_root, "PilotLaunch_Sector07", Vector3(72.0, WATER_Y, -84.0), 1.0, Color("#e05a28"), mats)
	pilot_1.add_to_group("d07_moving_bay_vessels")
	anim_handles["moving_vessels"].append({
		"node": pilot_1, "speed": 3.2, "min_x": -75.0, "max_x": 465.0,
		"base_y": WATER_Y, "amp_y": 0.12, "roll_deg": 1.0, "bob_speed": 1.28, "phase": 1.2
	})

	var pilot_2 := _spawn_coastal_pilot_launch(ocean_root, "PilotLaunch_MorningRunner", Vector3(286.0, WATER_Y, -90.0), -1.0, Color("#24829c"), mats)
	pilot_2.add_to_group("d07_moving_bay_vessels")
	anim_handles["moving_vessels"].append({
		"node": pilot_2, "speed": -2.9, "min_x": -80.0, "max_x": 460.0,
		"base_y": WATER_Y, "amp_y": 0.12, "roll_deg": 1.1, "bob_speed": 1.20, "phase": 4.0
	})

	# 3. LAYER 3 OUTER BAY SHIPPING CHANNEL (Z = -114 .. -144, cleanly clear of all Finger Piers & Breakwaters!)
	var cruise_1 := _spawn_sculpted_luxury_cruise_liner(ocean_root, "CruiseLiner_AureliaDawn", Vector3(284.0, WATER_Y, -142.0), 56.0, 8.4, -1.0, mats, anim_handles)
	cruise_1.add_to_group("d07_moving_bay_vessels")
	anim_handles["moving_vessels"].append({
		"node": cruise_1, "speed": 0.95, "min_x": -120.0, "max_x": 520.0,
		"base_y": WATER_Y, "amp_y": 0.09, "roll_deg": 0.28, "bob_speed": 0.42, "phase": 1.4
	})

	var tanker := _spawn_distant_bulk_tanker(ocean_root, "BulkTanker_HorizonVanguard", Vector3(26.0, WATER_Y, -114.0), 74.0, 11.8, 1.0, mats, anim_handles)
	tanker.add_to_group("d07_moving_bay_vessels")
	anim_handles["moving_vessels"].append({
		"node": tanker, "speed": 1.15, "min_x": -140.0, "max_x": 510.0,
		"base_y": WATER_Y, "amp_y": 0.11, "roll_deg": 0.36, "bob_speed": 0.46, "phase": 2.8
	})

	# Bobbing Red/Green Channel Navigation Buoys across open harbor basins
	var buoy_specs := [
		{"x": 42.0,  "z": -36.0, "port": true},
		{"x": 134.0, "z": -38.0, "port": false},
		{"x": 168.0, "z": -48.0, "port": true},
		{"x": 272.0, "z": -42.0, "port": false},
		{"x": 388.0, "z": -44.0, "port": true},
	]
	for bi in range(buoy_specs.size()):
		var bs: Dictionary = buoy_specs[bi]
		_spawn_channel_buoy(ocean_root, "ChannelBuoy_%d" % bi, Vector3(float(bs["x"]), WATER_Y, float(bs["z"])), bool(bs["port"]), bi, anim_handles)

	# 4. LAYER 4: ICONIC RED-AND-WHITE BREAKWATER LIGHTHOUSE + SWEEPING 3D DIAGONAL STEEL TRUSS ARCH BRIDGE!
	_build_layer4_breakwater_and_lighthouse(ocean_root, Vector3(138.0, WATER_Y, -68.0), mats, anim_handles, 0.88)
	_build_layer4_breakwater_and_lighthouse(ocean_root, Vector3(382.0, WATER_Y, -88.0), mats, anim_handles, 0.88)
	_build_layer4_diagonal_arch_bridge(ocean_root, mats, anim_handles)
	_build_layer4_far_peninsula_port(ocean_root, anim_handles)

	# 5. LAYER 5 (Z = -168 .. -268): SCULPTED 3D COASTAL ISLAND METROPOLIS USING ALL 3 REAL PBR FACADE PACKS!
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
	var bridge_glass := _make_marine_glass(Color("#0c1c2a"), 0.03)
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


static func _make_bridge_steel_mat(base_col: Color, mist_amount: float = 0.12, rust_amt: float = 0.14) -> ShaderMaterial:
	## Dedicated Bright Sunlit Silver-Steel PBR Arch Bridge Shader (d07_bridge_steel.gdshader + PaintedMetal001)!
	return District07Dressing.make_harbor_bridge_steel_mat(base_col, mist_amount, rust_amt, 0.30)


static func _build_layer4_diagonal_arch_bridge(parent: Node, mats: Dictionary, anim_handles: Dictionary) -> void:
	## Monumental Soaring 3D Diagonal Sunlit Silver-Steel Truss Arch Bridge (Sydney Harbour / Shanghai Lupu scale!):
	## Sweeps diagonally across the open harbor bay from the West-Flank Container Wharf (X = +46, Z = -82)
	## UP and HIGH into the bright blue sky (crown Y = +56.8m above water!) over the ships & lighthouse,
	## landing seamlessly into the Coastal Island Metropolis waterfront (X = +248, Z = -172) with ZERO floating ends!
	var p_west := Vector3(46.0, WATER_Y, -82.0)
	var p_east := Vector3(248.0, WATER_Y, -172.0)
	var span_vec := p_east - p_west
	var arch_span := span_vec.length() # ~221.1m grand sweeping parabolic truss arch span!
	var half_span := arch_span * 0.5
	var mid_pos := (p_west + p_east) * 0.5
	var yaw_rad := atan2(-span_vec.z, span_vec.x)
	var yaw_deg := rad_to_deg(yaw_rad) # ~ +24.0 deg diagonal sweep into -Z!

	var bridge := Node3D.new()
	bridge.name = "Layer4_DiagonalSteelArchBridge"
	bridge.position = mid_pos
	bridge.rotation_degrees.y = yaw_deg
	bridge.add_to_group("d07_layer4_bridge")
	bridge.add_to_group("d07_diagonal_arch_bridge")
	bridge.set_meta("start_pos", p_west)
	bridge.set_meta("end_pos", p_east)
	bridge.set_meta("z_span", absf(p_east.z - p_west.z))
	bridge.set_meta("yaw_deg", yaw_deg)
	parent.add_child(bridge)

	# Bright sunlit silver-slate painted structural steel (NOT dull dark grey and NEVER blown-out pure white!) + Concrete034 abutment pylons!
	var arch_light := _make_bridge_steel_mat(Color("#a2b4c6"), 0.08, 0.12)
	var arch_mid := _make_bridge_steel_mat(Color("#8c9fb2"), 0.09, 0.14)
	var arch_dark := _make_bridge_steel_mat(Color("#72869a"), 0.10, 0.18)
	var conc_pier := mats["pier_concrete"] as Material
	var conc_trim := District07Dressing.make_harbor_pier_concrete_mat(Color("#cbd2d8"), 0.06, false, 0.24)
	var cable_steel := _make_bridge_steel_mat(Color("#bacad8"), 0.12, 0.08)
	var road_dark := _make_matte(Color("#2e353d"), 0.84, 0.08)
	var lamp_glow := _make_emissive(Color("#fff2cc"), Color("#ffd27c"), 1.6)
	var car_head := _make_emissive(Color("#fff8e4"), Color("#ffe6a8"), 2.2)
	var car_tail := _make_emissive(Color("#f04a40"), Color("#d82820"), 2.0)

	var deck_y := 16.5
	var rib_half_z := 6.8
	var arch_low_crown := 48.0   # Soaring lower parabolic chord peak (rises +31.5m above deck!)
	var arch_high_crown := 56.8  # Monumental upper parabolic chord peak (open X-truss depth 8.8m crown -> 12.2m haunch!)

	# 1. Elevated Roadway Deck, Guardrails & Grounded Left/Right Highway Viaduct Approaches
	var west_ext := -half_span - 165.0
	var east_ext := half_span + 155.0
	var deck_total_len := east_ext - west_ext
	var deck_cx := (west_ext + east_ext) * 0.5
	_add_box(bridge, "ArchRoadDeckMain", Vector3(deck_total_len, 1.50, rib_half_z * 2.0 + 1.4), Vector3(deck_cx, deck_y, 0.0), arch_light, true)
	_add_box(bridge, "ArchRoadSurface", Vector3(deck_total_len, 0.22, rib_half_z * 2.0 - 0.6), Vector3(deck_cx, deck_y + 0.80, 0.0), road_dark, false)
	_add_box(bridge, "ArchDeckFasciaN", Vector3(deck_total_len, 0.72, 0.46), Vector3(deck_cx, deck_y + 0.92, rib_half_z + 0.65), arch_light, true)
	_add_box(bridge, "ArchDeckFasciaF", Vector3(deck_total_len, 0.72, 0.46), Vector3(deck_cx, deck_y + 0.92, -(rib_half_z + 0.65)), arch_mid, false)
	_add_box(bridge, "ArchGuardrailN", Vector3(deck_total_len, 0.18, 0.16), Vector3(deck_cx, deck_y + 1.66, rib_half_z + 0.66), arch_light, false)
	_add_box(bridge, "ArchGuardrailF", Vector3(deck_total_len, 0.18, 0.16), Vector3(deck_cx, deck_y + 1.66, -(rib_half_z + 0.66)), arch_light, false)
	_add_box(bridge, "ArchDeckBoxGirder", Vector3(deck_total_len, 1.30, rib_half_z * 1.45), Vector3(deck_cx, deck_y - 1.25, 0.0), arch_mid, true)

	# Highway streetlamp poles + overhanging mast arms along the elevated deck
	for lx_i in range(int(west_ext) + 12, int(east_ext) - 10, 18):
		var flx := float(lx_i)
		_add_box(bridge, "ArchLampPost_%d" % lx_i, Vector3(0.18, 3.4, 0.18), Vector3(flx, deck_y + 2.4, rib_half_z + 0.40), arch_mid, false)
		_add_box(bridge, "ArchLampArm_%d" % lx_i, Vector3(0.14, 0.14, 1.55), Vector3(flx, deck_y + 4.05, rib_half_z - 0.35), arch_light, false)
		_add_box(bridge, "ArchLampHead_%d" % lx_i, Vector3(0.26, 0.14, 0.42), Vector3(flx, deck_y + 3.94, rib_half_z - 1.05), lamp_glow, false)

	# 2. Twin Massive Architecturally Detailed Concrete-and-Steel Main Bridge Abutment Pylons!
	for side: float in [-1.0, 1.0]:
		var ax := side * half_span
		var tag := "W" if side < 0.0 else "E"
		# Heavy stepped concrete marine caisson footing + wave-breaker nose
		_add_box(bridge, "AbutCaissonBot_%s" % tag, Vector3(17.5, 4.6, rib_half_z * 2.0 + 7.2), Vector3(ax, 1.2, 0.0), conc_pier, true)
		_add_box(bridge, "AbutCaissonStep_%s" % tag, Vector3(14.8, 3.2, rib_half_z * 2.0 + 5.4), Vector3(ax, 4.8, 0.0), conc_trim, true)
		# Twin massive architectural concrete-and-steel pylon towers flanking the roadway deck
		for pz_s: float in [-1.0, 1.0]:
			var pz := pz_s * (rib_half_z + 1.15)
			var ptag := "%s_%d" % [tag, int(pz_s)]
			_add_box(bridge, "AbutPylonShaft_%s" % ptag, Vector3(10.8, deck_y + 6.5, 4.4), Vector3(ax, (deck_y + 6.5) * 0.5 + 1.0, pz), conc_trim, true)
			# Architectural pilaster ribs & steel arch thrust bearing collar
			_add_box(bridge, "AbutPylonRibF_%s" % ptag, Vector3(3.2, deck_y + 7.2, 4.9), Vector3(ax - 3.6, (deck_y + 7.2) * 0.5 + 1.0, pz), conc_pier, false)
			_add_box(bridge, "AbutPylonRibB_%s" % ptag, Vector3(3.2, deck_y + 7.2, 4.9), Vector3(ax + 3.6, (deck_y + 7.2) * 0.5 + 1.0, pz), conc_pier, false)
			_add_box(bridge, "AbutPylonCrown_%s" % ptag, Vector3(11.6, 1.6, 5.2), Vector3(ax, deck_y + 7.6, pz), arch_light, true)
			# Heavy steel arch-springline thrust shoe housing where parabolic chords anchor!
			_add_box(bridge, "ArchThrustShoe_%s" % ptag, Vector3(5.6, 4.2, 2.4), Vector3(ax - side * 3.8, 5.8, pz_s * rib_half_z), arch_mid, true)
		# Transverse portal cross-beam connecting twin pylon shafts under the roadway
		_add_box(bridge, "AbutCrossPortal_%s" % tag, Vector3(9.6, 3.8, rib_half_z * 2.0 + 1.6), Vector3(ax, deck_y - 2.4, 0.0), conc_trim, true)
		var abut_foam := _add_oval_foam_collar(bridge, "AbutmentFoam_%s" % tag, 23.5, rib_half_z * 2.0 + 12.5, 0.86, 2, 0.56, 0.95)
		abut_foam.position = Vector3(ax, 0.06, 0.0)
		_add_water_contact_shadow(bridge, "AbutmentShadow_%s" % tag, 25.0, rib_half_z * 2.0 + 14.0, Vector3(ax, 0.04, 0.0), 0.58)

	# Grounded Multi-Pier Concrete Highway Viaduct Columns descending cleanly into West-Flank Wharf & East Island!
	var viaduct_xs := [
		-half_span - 36.0, -half_span - 72.0, -half_span - 108.0, -half_span - 144.0,
		half_span + 34.0, half_span + 70.0, half_span + 106.0, half_span + 142.0
	]
	for px: float in viaduct_xs:
		# Stepped concrete plinth footing + twin tapered viaduct columns + flared hammerhead pier cap!
		_add_box(bridge, "ViaductFooting_%d" % int(px), Vector3(6.2, 3.4, rib_half_z * 1.85), Vector3(px, 1.2, 0.0), conc_pier, false)
		for pz: float in [-rib_half_z * 0.62, rib_half_z * 0.62]:
			_add_box(bridge, "ViaductPier_%d_%d" % [int(px), int(pz)], Vector3(3.6, deck_y - 1.2, 3.4), Vector3(px, (deck_y - 1.2) * 0.5 + 0.6, pz), conc_trim, true)
			_add_box(bridge, "ViaductPierCollar_%d_%d" % [int(px), int(pz)], Vector3(4.2, 0.85, 4.0), Vector3(px, deck_y - 2.6, pz), arch_light, false)
		_add_box(bridge, "ViaductCrossCap_%d" % int(px), Vector3(4.6, 1.65, rib_half_z * 2.0 + 1.8), Vector3(px, deck_y - 1.55, 0.0), conc_trim, true)

	# 3. GRAND SOARING OPEN TRIANGULAR STEEL X-TRUSS PARABOLIC ARCH RIBS (30 Crisp Shadow-Casting Bays!)
	var segs := 30
	for side_z: float in [-rib_half_z, rib_half_z]:
		var z_tag := "F" if side_z > 0.0 else "B"
		for si in range(segs):
			var u0 := float(si) / float(segs)
			var u1 := float(si + 1) / float(segs)
			var s0 := (u0 - 0.5) * 2.0 # -1 .. +1
			var s1 := (u1 - 0.5) * 2.0
			var x0 := s0 * half_span
			var x1 := s1 * half_span

			# Soaring lower parabolic chord rises steeply from abutment springline (Y=4.2m) to arch_low_crown (48.0m!)
			var yl0 := lerpf(arch_low_crown, 4.2, s0 * s0)
			var yl1 := lerpf(arch_low_crown, 4.2, s1 * s1)
			# Bold open triangular steel truss depth: 8.8m at crown flaring gracefully to 12.2m at haunches!
			var depth0 := lerpf(arch_high_crown - arch_low_crown, 12.2, pow(absf(s0), 1.55))
			var depth1 := lerpf(arch_high_crown - arch_low_crown, 12.2, pow(absf(s1), 1.55))
			var yh0 := yl0 + depth0
			var yh1 := yl1 + depth1

			var pl0 := Vector3(x0, yl0, side_z)
			var pl1 := Vector3(x1, yl1, side_z)
			var ph0 := Vector3(x0, yh0, side_z)
			var ph1 := Vector3(x1, yh1, side_z)

			# Lower & Upper Parabolic Box-Girder Chords (sunlit silver-steel with real shadows!)
			var dl := pl1 - pl0
			var seg_l := _add_box(bridge, "ArchLow_%s_%d" % [z_tag, si], Vector3(1.22, 1.32, dl.length() + 0.30), (pl0 + pl1) * 0.5, arch_light, true)
			seg_l.basis = Basis.looking_at(dl.normalized(), Vector3.UP)

			var dh := ph1 - ph0
			var seg_h := _add_box(bridge, "ArchHigh_%s_%d" % [z_tag, si], Vector3(1.18, 1.28, dh.length() + 0.30), (ph0 + ph1) * 0.5, arch_light, true)
			seg_h.basis = Basis.looking_at(dh.normalized(), Vector3.UP)

			# Vertical Truss Web Post + Riveted Gusset Plate at chord junctions
			if si > 0:
				var post_h := yh0 - yl0
				_add_box(bridge, "ArchWebPost_%s_%d" % [z_tag, si], Vector3(0.68, post_h, 0.68), Vector3(x0, (yl0 + yh0) * 0.5, side_z), arch_mid, true)
				_add_box(bridge, "ArchGussetL_%s_%d" % [z_tag, si], Vector3(1.48, 1.48, 0.82), Vector3(x0, yl0, side_z), arch_dark, false)
				_add_box(bridge, "ArchGussetH_%s_%d" % [z_tag, si], Vector3(1.42, 1.42, 0.82), Vector3(x0, yh0, side_z), arch_dark, false)

			# Crisp Open Triangular Diagonal Truss Bracing inside EVERY bay!
			var d_a := (ph1 - pl0) if (si % 2 == 0) else (pl1 - ph0)
			var mid_a := ((pl0 + ph1) * 0.5) if (si % 2 == 0) else ((ph0 + pl1) * 0.5)
			var diag_a := _add_box(bridge, "ArchDiagA_%s_%d" % [z_tag, si], Vector3(0.54, 0.56, d_a.length()), mid_a, arch_mid, true)
			diag_a.basis = Basis.looking_at(d_a.normalized(), Vector3.UP)

			# Secondary counter-diagonal across bays for iconic open X-truss filigree!
			if si >= 2 and si <= segs - 3:
				var d_b := (pl1 - ph0) if (si % 2 == 0) else (ph1 - pl0)
				var mid_b := ((ph0 + pl1) * 0.5) if (si % 2 == 0) else ((pl0 + ph1) * 0.5)
				var diag_b := _add_box(bridge, "ArchDiagB_%s_%d" % [z_tag, si], Vector3(0.42, 0.44, d_b.length()), mid_b, arch_dark, false)
				diag_b.basis = Basis.looking_at(d_b.normalized(), Vector3.UP)

			# Clean Slender Vertical Steel Hanger Cables suspending the Elevated Roadway Deck
			if si > 0 and si < segs:
				var hang_h := yl0 - (deck_y + 0.72)
				if hang_h > 0.6:
					_add_box(bridge, "ArchHanger_%s_%d" % [z_tag, si], Vector3(0.22, hang_h, 0.22), Vector3(x0, deck_y + 0.72 + hang_h * 0.5, side_z), cable_steel, false)
				elif deck_y - yl0 > 1.2:
					var sp_h := (deck_y - 0.8) - yh0
					if sp_h > 0.4:
						_add_box(bridge, "ArchSpandrel_%s_%d" % [z_tag, si], Vector3(0.64, sp_h, 0.64), Vector3(x0, yh0 + sp_h * 0.5, side_z), arch_mid, true)

	# Overhead Transverse Lateral Wind-Bracing Struts & X-Diagonals linking Front & Rear Arch Ribs into a true 3D space-truss!
	for si in range(2, segs - 1, 2):
		var u := float(si) / float(segs)
		var s := (u - 0.5) * 2.0
		var x := s * half_span
		var yl := lerpf(arch_low_crown, 4.2, s * s)
		var yh := yl + lerpf(arch_high_crown - arch_low_crown, 12.2, pow(absf(s), 1.55))
		_add_box(bridge, "ArchCrossTop_%d" % si, Vector3(0.72, 0.64, rib_half_z * 2.0), Vector3(x, yh, 0.0), arch_light, true)
		if yl > deck_y + 5.0:
			_add_box(bridge, "ArchCrossLow_%d" % si, Vector3(0.62, 0.54, rib_half_z * 2.0), Vector3(x, yl, 0.0), arch_mid, false)

	# 4. Refined, Properly Scaled Multi-Part Bridge Highway Traffic (seated flush on road_top_y = deck_y + 0.91!)
	# Downscaled ~43% to true engineering scale relative to the 220m Arch Bridge trusses, in realistic muted
	# modern automotive metallic tones (silver, charcoal, pearl-white, deep navy, slate, burgundy, taupe — ZERO toy bricks!)
	var veh_mats := [
		_make_matte(Color("#9aa4b0"), 0.28, 0.48), # Brushed metallic silver
		_make_matte(Color("#3e4752"), 0.32, 0.42), # Gunmetal charcoal
		_make_matte(Color("#cdd4dc"), 0.34, 0.24), # Pearl off-white
		_make_matte(Color("#2c4158"), 0.30, 0.40), # Deep maritime navy
		_make_matte(Color("#586e82"), 0.32, 0.38), # Muted steel-slate blue
		_make_matte(Color("#6b363a"), 0.34, 0.34), # Subdued dark burgundy
		_make_matte(Color("#8c8880"), 0.34, 0.36), # Champagne titanium-taupe
	]
	var trailer_mats := [
		_make_matte(Color("#c4ccd4"), 0.46, 0.24), # Clean brushed silver-white trailer
		_make_matte(Color("#4c5d70"), 0.48, 0.26), # Muted slate-navy logistics trailer
		_make_matte(Color("#8f9aa6"), 0.46, 0.30), # Brushed aluminum freight trailer
	]
	var veh_glass := _make_marine_glass(Color("#10202e"), 0.02)
	var veh_undercarriage := _make_matte(Color("#171c22"), 0.88, 0.14)
	var road_top_y := deck_y + 0.91 # Exact ArchRoadSurface top (center deck_y + 0.80, thickness 0.22)!
	var veh_count := 44
	var road_span := (east_ext - 16.0) - (west_ext + 16.0)
	for ci in range(veh_count):
		var veh := Node3D.new()
		veh.name = "ArchBridgeVehicle_%02d" % ci
		veh.add_to_group("d07_bridge_traffic_vehicles")
		var dir := 1.0 if ci % 2 == 0 else -1.0
		var lane_z := (2.25 if (ci % 4 < 2) else 4.25) * dir
		var start_x := (west_ext + 16.0) + (float(ci) / float(veh_count)) * road_span
		veh.position = Vector3(start_x, road_top_y, lane_z)
		veh.set_meta("flush_road_y", road_top_y)
		bridge.add_child(veh)

		var vkind := ci % 8
		if vkind == 0:
			# Articulated Freight Semi-Truck (compact proportional tractor cab + hitch gap + lower-profile muted trailer + bogies!)
			var tr_mat: Material = trailer_mats[(ci / 2) % trailer_mats.size()] as Material
			var cab_mat: Material = veh_mats[(ci + 2) % 4] as Material
			# Twin dark axle wheel bogies seated flush on road_top_y (Y = 0.0..0.28)
			_add_box(veh, "TruckAxleRear", Vector3(1.15, 0.28, 1.08), Vector3(-dir * 1.95, 0.14, 0.0), veh_undercarriage, false)
			_add_box(veh, "TruckAxleMid", Vector3(0.75, 0.28, 1.08), Vector3(dir * 0.75, 0.14, 0.0), veh_undercarriage, false)
			_add_box(veh, "TruckAxleFront", Vector3(0.55, 0.28, 1.04), Vector3(dir * 2.15, 0.14, 0.0), veh_undercarriage, false)
			# Lower chassis beam & clean silver/navy trailer (separated by crisp 0.24m coupling gap!)
			_add_box(veh, "TruckChassis", Vector3(4.85, 0.16, 0.96), Vector3(-dir * 0.20, 0.30, 0.0), veh_undercarriage, false)
			_add_box(veh, "TruckTrailer", Vector3(3.75, 1.06, 1.14), Vector3(-dir * 0.85, 0.88, 0.0), tr_mat, false)
			# Distinct tractor cab with dark windshield
			_add_box(veh, "TruckCabLower", Vector3(1.28, 0.62, 1.08), Vector3(dir * 1.90, 0.60, 0.0), cab_mat, false)
			_add_box(veh, "TruckCabUpper", Vector3(0.98, 0.44, 1.04), Vector3(dir * 1.76, 1.06, 0.0), cab_mat, false)
			_add_box(veh, "TruckWindshield", Vector3(0.46, 0.32, 1.06), Vector3(dir * 2.08, 1.04, 0.0), veh_glass, false)
			_add_box(veh, "TruckHead", Vector3(0.10, 0.12, 0.82), Vector3(dir * 2.55, 0.40, 0.0), car_head, false)
			_add_box(veh, "TruckTail", Vector3(0.10, 0.12, 0.88), Vector3(-dir * 2.74, 0.42, 0.0), car_tail, false)
		elif vkind == 4:
			# Proportional Commercial Box Van (sloped nose + dark windshield + silver/white cargo body!)
			var vmat: Material = trailer_mats[ci % 2] as Material
			_add_box(veh, "VanWheelsF", Vector3(0.46, 0.24, 1.02), Vector3(dir * 0.95, 0.12, 0.0), veh_undercarriage, false)
			_add_box(veh, "VanWheelsR", Vector3(0.46, 0.24, 1.02), Vector3(-dir * 0.92, 0.12, 0.0), veh_undercarriage, false)
			_add_box(veh, "VanCargo", Vector3(2.15, 0.88, 1.06), Vector3(-dir * 0.38, 0.68, 0.0), vmat, false)
			_add_box(veh, "VanNose", Vector3(0.85, 0.56, 1.02), Vector3(dir * 1.05, 0.50, 0.0), vmat, false)
			_add_box(veh, "VanGlass", Vector3(0.48, 0.34, 1.04), Vector3(dir * 0.92, 0.88, 0.0), veh_glass, false)
			_add_box(veh, "VanHead", Vector3(0.10, 0.11, 0.76), Vector3(dir * 1.48, 0.36, 0.0), car_head, false)
			_add_box(veh, "VanTail", Vector3(0.10, 0.11, 0.78), Vector3(-dir * 1.46, 0.38, 0.0), car_tail, false)
		elif vkind == 2 or vkind == 6:
			# Sleek Modern Commuter SUV / Crossover (2.5m L x 1.02m W x 0.88m H)
			var smat: Material = veh_mats[ci % veh_mats.size()] as Material
			_add_box(veh, "SuvUnder", Vector3(2.20, 0.22, 0.96), Vector3(0.0, 0.11, 0.0), veh_undercarriage, false)
			_add_box(veh, "SuvBody", Vector3(2.50, 0.38, 1.02), Vector3(0.0, 0.40, 0.0), smat, false)
			_add_box(veh, "SuvCabin", Vector3(1.52, 0.34, 0.92), Vector3(-dir * 0.22, 0.74, 0.0), smat, false)
			_add_box(veh, "SuvGlass", Vector3(1.42, 0.24, 0.95), Vector3(-dir * 0.18, 0.73, 0.0), veh_glass, false)
			_add_box(veh, "SuvHead", Vector3(0.10, 0.10, 0.74), Vector3(dir * 1.26, 0.36, 0.0), car_head, false)
			_add_box(veh, "SuvTail", Vector3(0.10, 0.10, 0.74), Vector3(-dir * 1.26, 0.38, 0.0), car_tail, false)
		else:
			# Sleek Commuter Sedan (2.22m L x 0.96m W x 0.76m H — tapered greenhouse & dark wheel-arch underside!)
			var cmat: Material = veh_mats[ci % veh_mats.size()] as Material
			_add_box(veh, "CarUnder", Vector3(1.96, 0.20, 0.90), Vector3(0.0, 0.10, 0.0), veh_undercarriage, false)
			_add_box(veh, "CarBody", Vector3(2.22, 0.32, 0.96), Vector3(0.0, 0.34, 0.0), cmat, false)
			_add_box(veh, "CarCabin", Vector3(1.12, 0.30, 0.84), Vector3(-dir * 0.12, 0.63, 0.0), cmat, false)
			_add_box(veh, "CarGlass", Vector3(1.06, 0.22, 0.87), Vector3(-dir * 0.08, 0.63, 0.0), veh_glass, false)
			_add_box(veh, "CarHead", Vector3(0.10, 0.09, 0.70), Vector3(dir * 1.12, 0.32, 0.0), car_head, false)
			_add_box(veh, "CarTail", Vector3(0.10, 0.09, 0.70), Vector3(-dir * 1.12, 0.34, 0.0), car_tail, false)

		var base_spd := 10.5 if (vkind == 0) else (14.2 + float(ci % 5) * 2.1)
		anim_handles["bridge_traffic"].append({
			"node": veh,
			"speed": dir * base_spd,
			"min_x": west_ext + 8.0,
			"max_x": east_ext - 8.0,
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


static func _build_layer4_far_peninsula_port(parent: Node, anim_handles: Dictionary) -> void:
	## Distant waterfront harbor docks & faint coastal crane silhouettes strictly on the Far-Right Peninsula
	## (X >= +170, Z = -178..-212) — keeping the Central-Left sky (X < +155) 100% BRIGHT, OPEN & UNCLUTTERED!
	var root := Node3D.new()
	root.name = "Layer4_FarPeninsulaPort"
	root.add_to_group("d07_layer4_peninsula")
	parent.add_child(root)

	var crane_sil := _make_misty_horizon_metal_mat(Color("#7a94ac"), 0.56)
	var red_strobe := _make_emissive(Color("#ff5248"), Color("#ff2820"), 1.6)
	anim_handles["beacon_mats"].append(red_strobe)

	for cx: float in [218.0, 272.0, 336.0, 412.0]:
		var cz := -176.0 - fposmod(absf(cx) * 0.07, 8.0)
		_add_box(root, "FarCraneLegL_%d" % int(cx), Vector3(0.65, 16.0, 0.8), Vector3(cx - 2.6, WATER_Y + 8.0, cz), crane_sil, false)
		_add_box(root, "FarCraneLegR_%d" % int(cx), Vector3(0.65, 16.0, 0.8), Vector3(cx + 2.6, WATER_Y + 8.0, cz), crane_sil, false)
		_add_box(root, "FarCraneBoom_%d" % int(cx), Vector3(18.0, 0.72, 0.8), Vector3(cx + 2.8, WATER_Y + 13.8, cz), crane_sil, false)
		_add_box(root, "FarCraneLight_%d" % int(cx), Vector3(0.50, 0.50, 0.50), Vector3(cx + 2.6, WATER_Y + 16.4, cz + 0.5), red_strobe, false)


# ==============================================================================
# LAYER 5 (Z = -175 .. -236): ORGANIC STEPPED 2-PENINSULA COASTAL METROPOLIS
# WITH 160m OPEN SUNRISE BAY CHANNEL (ZERO ROCK HILLS, ZERO MONOLITHIC WALL!)
# ==============================================================================

static func _make_unit_mesh_mm_instance(
	parent: Node,
	node_name: String,
	mesh: Mesh,
	transforms: Array[Transform3D],
	colors: Array[Color],
	mat: Material,
	group_name: String = ""
) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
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


static func _make_unit_box_mm_instance(
	parent: Node,
	node_name: String,
	transforms: Array[Transform3D],
	colors: Array[Color],
	mat: Material,
	group_name: String = ""
) -> MultiMeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	return _make_unit_mesh_mm_instance(parent, node_name, bm, transforms, colors, mat, group_name)


static func _island_shore_z(world_x: float) -> float:
	## Sweeping Diagonal Coastal Bay Coastline Z(x) extending continuously across X = +196 .. +620:
	## Meets the Arch Bridge east landing cleanly at X = +248, Z = -173, curves forward along the crisp
	## right downtown waterfront (X = +290..+540, Z = -172..-186), and recedes diagonally into the bay to the left!
	var west_diag := pow(clampf((268.0 - world_x) / 72.0, 0.0, 1.0), 1.55) * 34.0
	var east_sweep := pow(clampf((world_x - 465.0) / 160.0, 0.0, 1.0), 1.60) * 32.0
	var cove_wave := sin((world_x - 196.0) * 0.022) * 3.2
	return -173.0 - west_diag - east_sweep + cove_wave


static func _append_slender_skyscraper(
	archetype: String,
	pk: String,
	lx: float,
	base_y: float,
	lz: float,
	lw: float,
	lh: float,
	ld: float,
	lcol: Color,
	seed_i: int,
	spire_h: float,
	box_xforms: Dictionary,
	box_cols: Dictionary,
	chamfer_xforms: Dictionary,
	chamfer_cols: Dictionary,
	round_xforms: Dictionary,
	round_cols: Dictionary,
	mech_xforms: Array[Transform3D],
	spire_xforms: Array[Transform3D],
	beacon_xforms: Array[Transform3D]
) -> void:
	## Appends 1 of 6 distinct slender skyscraper architectural archetypes (ZERO squat tin-can boxes!):
	##  1. "ifc_rounded"         - Hong Kong IFC-style slender supertall with tapered rounded/octagonal crown & needle spire
	##  2. "boc_chamfer"         - Bank-of-China-style crystalline glass tower with diagonal-chamfered prism tiers & twin spires
	##  3. "art_deco_step"       - Stepped Manhattan / Art-Deco 4-tier setback tower with recessed mechanical crowns & spire
	##  4. "twin_skybridge"      - Twin slender corporate shafts linked by an elevated glazed skybridge
	##  5. "terraced_cantilever" - Asymmetric terraced cantilevered modern office block with overhanging upper wing
	##  6. "waterfront_port"     - Crisp low-rise coastal maritime terminal / harborfront glass office building
	var cur_y := base_y
	if archetype == "ifc_rounded":
		# Slender tapered IFC-style supertall with corner setbacks & sculpted rounded crown!
		var pod_h := clampf(lh * 0.10, 6.0, 11.0)
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw * 1.12, pod_h, ld * 1.12)), Vector3(lx, cur_y + pod_h * 0.5, lz)))
		box_cols[pk].append(lcol.darkened(0.04))
		cur_y += pod_h
		var s1_h := lh * 0.44
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw, s1_h, ld)), Vector3(lx, cur_y + s1_h * 0.5, lz)))
		box_cols[pk].append(lcol)
		# Vertical sculptural corner fin ribs running up the shaft
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw * 1.08, s1_h * 0.92, ld * 0.48)), Vector3(lx, cur_y + s1_h * 0.46, lz)))
		box_cols[pk].append(lcol.lightened(0.03))
		cur_y += s1_h
		mech_xforms.append(Transform3D(Basis.from_scale(Vector3(lw * 0.88, 1.8, ld * 0.88)), Vector3(lx, cur_y + 0.9, lz)))
		cur_y += 1.8
		var s2_h := lh * 0.26
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw * 0.84, s2_h, ld * 0.84)), Vector3(lx, cur_y + s2_h * 0.5, lz)))
		box_cols[pk].append(lcol.lightened(0.04))
		cur_y += s2_h
		var crown_h := lh * 0.19
		round_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw * 0.84, crown_h, ld * 0.84)), Vector3(lx, cur_y + crown_h * 0.5 - 0.15, lz)))
		round_cols[pk].append(lcol.lightened(0.08))
		cur_y += crown_h - 0.20
		if spire_h > 1.0:
			spire_xforms.append(Transform3D(Basis.from_scale(Vector3(0.42, spire_h * 0.45, 0.42)), Vector3(lx, cur_y + spire_h * 0.225, lz)))
			spire_xforms.append(Transform3D(Basis.from_scale(Vector3(0.20, spire_h * 0.55, 0.20)), Vector3(lx, cur_y + spire_h * 0.45 + spire_h * 0.275, lz)))
			beacon_xforms.append(Transform3D(Basis.from_scale(Vector3(0.62, 0.62, 0.62)), Vector3(lx, cur_y + spire_h + 0.25, lz)))
	elif archetype == "boc_chamfer":
		# Bank-of-China-style crystalline prism: stepped asymmetrical glass shafts capped with diagonal chamfered wedges!
		var flip_sign := 1.0 if (seed_i % 2 == 0) else -1.0
		var flip_rot := Basis.IDENTITY if (seed_i % 2 == 0) else Basis(Vector3.UP, PI)
		var main_h := lh * 0.50
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw, main_h, ld)), Vector3(lx, cur_y + main_h * 0.5, lz)))
		box_cols[pk].append(lcol)
		# Lower flanking triangular-chamfer prism wing
		var wing_h := lh * 0.36
		var wing_x := lx - flip_sign * lw * 0.36
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw * 0.56, wing_h, ld * 0.82)), Vector3(wing_x, cur_y + wing_h * 0.5, lz)))
		box_cols[pk].append(lcol.darkened(0.03))
		chamfer_xforms[pk].append(Transform3D(flip_rot.scaled(Vector3(lw * 0.56, lh * 0.16, ld * 0.82)), Vector3(wing_x, cur_y + wing_h + lh * 0.08 - 0.12, lz)))
		chamfer_cols[pk].append(lcol.lightened(0.05))
		cur_y += main_h
		var mid_h := lh * 0.22
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw * 0.82, mid_h, ld * 0.84)), Vector3(lx + flip_sign * lw * 0.08, cur_y + mid_h * 0.5, lz)))
		box_cols[pk].append(lcol.lightened(0.03))
		cur_y += mid_h
		var ch_h := lh * 0.26
		chamfer_xforms[pk].append(Transform3D(flip_rot.scaled(Vector3(lw * 0.82, ch_h, ld * 0.84)), Vector3(lx + flip_sign * lw * 0.08, cur_y + ch_h * 0.5 - 0.15, lz)))
		chamfer_cols[pk].append(lcol.lightened(0.07))
		cur_y += ch_h - 0.25
		if spire_h > 1.0:
			var sx_peak := lx + flip_sign * lw * 0.38
			spire_xforms.append(Transform3D(Basis.from_scale(Vector3(0.32, spire_h, 0.32)), Vector3(sx_peak, cur_y + spire_h * 0.5, lz - ld * 0.14)))
			spire_xforms.append(Transform3D(Basis.from_scale(Vector3(0.24, spire_h * 0.82, 0.24)), Vector3(sx_peak - flip_sign * lw * 0.16, cur_y + spire_h * 0.41, lz + ld * 0.14)))
			beacon_xforms.append(Transform3D(Basis.from_scale(Vector3(0.60, 0.60, 0.60)), Vector3(sx_peak, cur_y + spire_h + 0.22, lz - ld * 0.14)))
	elif archetype == "art_deco_step":
		# Classic Manhattan / Art-Deco slender telescoping 4-tier setback skyscraper with needle spire!
		var t1_h := lh * 0.42
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw, t1_h, ld)), Vector3(lx, cur_y + t1_h * 0.5, lz)))
		box_cols[pk].append(lcol.darkened(0.02))
		cur_y += t1_h
		mech_xforms.append(Transform3D(Basis.from_scale(Vector3(lw * 0.86, 1.5, ld * 0.86)), Vector3(lx, cur_y + 0.75, lz)))
		cur_y += 1.5
		var t2_h := lh * 0.24
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw * 0.78, t2_h, ld * 0.78)), Vector3(lx, cur_y + t2_h * 0.5, lz)))
		box_cols[pk].append(lcol.lightened(0.03))
		cur_y += t2_h
		var t3_h := lh * 0.18
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw * 0.58, t3_h, ld * 0.58)), Vector3(lx, cur_y + t3_h * 0.5, lz)))
		box_cols[pk].append(lcol.lightened(0.06))
		cur_y += t3_h
		var t4_h := lh * 0.12
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw * 0.36, t4_h, ld * 0.38)), Vector3(lx, cur_y + t4_h * 0.5, lz)))
		box_cols[pk].append(lcol.lightened(0.09))
		cur_y += t4_h
		if spire_h > 1.0:
			spire_xforms.append(Transform3D(Basis.from_scale(Vector3(0.40, spire_h * 0.45, 0.40)), Vector3(lx, cur_y + spire_h * 0.225, lz)))
			spire_xforms.append(Transform3D(Basis.from_scale(Vector3(0.20, spire_h * 0.55, 0.20)), Vector3(lx, cur_y + spire_h * 0.45 + spire_h * 0.275, lz)))
			beacon_xforms.append(Transform3D(Basis.from_scale(Vector3(0.58, 0.58, 0.58)), Vector3(lx, cur_y + spire_h + 0.22, lz)))
	elif archetype == "twin_skybridge":
		# Twin slender vertical corporate shafts connected by an elevated glass skybridge!
		var pod_h := clampf(lh * 0.14, 5.5, 9.5)
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw * 1.18, pod_h, ld * 0.96)), Vector3(lx, cur_y + pod_h * 0.5, lz)))
		box_cols[pk].append(lcol.darkened(0.04))
		cur_y += pod_h
		var shaft_a_h := lh * 0.84
		var shaft_b_h := lh * 0.72
		var off_x := lw * 0.34
		var shaft_w := lw * 0.44
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(shaft_w, shaft_a_h, ld * 0.78)), Vector3(lx + off_x, cur_y + shaft_a_h * 0.5, lz)))
		box_cols[pk].append(lcol)
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(shaft_w, shaft_b_h, ld * 0.78)), Vector3(lx - off_x, cur_y + shaft_b_h * 0.5, lz)))
		box_cols[pk].append(lcol.lightened(0.03))
		# Elevated glass skybridge linking the twin shafts at ~62% height!
		var bridge_y := cur_y + shaft_b_h * 0.62
		box_xforms["glass"].append(Transform3D(Basis.from_scale(Vector3(lw * 0.58, clampf(lh * 0.06, 2.8, 4.4), ld * 0.42)), Vector3(lx, bridge_y, lz)))
		box_cols["glass"].append(Color(0.88, 0.96, 1.04))
		# Subtle sloped crown caps atop each twin shaft
		chamfer_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(shaft_w, lh * 0.09, ld * 0.78)), Vector3(lx + off_x, cur_y + shaft_a_h + lh * 0.045 - 0.12, lz)))
		chamfer_cols[pk].append(lcol.lightened(0.07))
		chamfer_xforms[pk].append(Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(shaft_w, lh * 0.08, ld * 0.78)), Vector3(lx - off_x, cur_y + shaft_b_h + lh * 0.04 - 0.12, lz)))
		chamfer_cols[pk].append(lcol.lightened(0.07))
		if spire_h > 1.0:
			var top_y := cur_y + shaft_a_h + lh * 0.09
			spire_xforms.append(Transform3D(Basis.from_scale(Vector3(0.28, spire_h, 0.28)), Vector3(lx + off_x + shaft_w * 0.30, top_y + spire_h * 0.5, lz)))
			beacon_xforms.append(Transform3D(Basis.from_scale(Vector3(0.56, 0.56, 0.56)), Vector3(lx + off_x + shaft_w * 0.30, top_y + spire_h + 0.20, lz)))
	elif archetype == "terraced_cantilever":
		# Asymmetric terraced cantilevered modern office block with overhanging upper terrace & mechanical pergola
		var side_s := 1.0 if (seed_i % 2 == 0) else -1.0
		var b1_h := lh * 0.46
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw * 0.96, b1_h, ld * 0.94)), Vector3(lx, cur_y + b1_h * 0.5, lz)))
		box_cols[pk].append(lcol.darkened(0.03))
		cur_y += b1_h
		var b2_h := lh * 0.32
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw * 0.88, b2_h, ld * 0.86)), Vector3(lx + side_s * lw * 0.14, cur_y + b2_h * 0.5, lz)))
		box_cols[pk].append(lcol)
		cur_y += b2_h
		var b3_h := lh * 0.22
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw * 0.64, b3_h, ld * 0.72)), Vector3(lx - side_s * lw * 0.08, cur_y + b3_h * 0.5, lz)))
		box_cols[pk].append(lcol.lightened(0.05))
		cur_y += b3_h
		mech_xforms.append(Transform3D(Basis.from_scale(Vector3(lw * 0.42, 1.8, ld * 0.44)), Vector3(lx - side_s * lw * 0.08, cur_y + 0.9, lz)))
	else:
		# "waterfront_port": Crisp low-rise harborfront maritime office / terminal building with glazed cornice
		var pod_h := lh * 0.36
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw * 1.04, pod_h, ld * 1.02)), Vector3(lx, cur_y + pod_h * 0.5, lz)))
		box_cols[pk].append(lcol.darkened(0.04))
		cur_y += pod_h
		var up_h := lh * 0.64
		box_xforms[pk].append(Transform3D(Basis.from_scale(Vector3(lw * 0.88, up_h, ld * 0.88)), Vector3(lx, cur_y + up_h * 0.5, lz)))
		box_cols[pk].append(lcol)
		cur_y += up_h
		mech_xforms.append(Transform3D(Basis.from_scale(Vector3(lw * 0.40, 1.4, ld * 0.42)), Vector3(lx, cur_y + 0.7, lz)))


static func _build_layer5_coastal_skyline(parent: Node, mats: Dictionary, anim_handles: Dictionary) -> void:
	## True 14-Layer Diagonal Receding Coastal Metropolis (X = +46 .. +595, Z = -175 .. -510, 420+ Batched Structures!):
	##  - STRICTLY Z-distance-driven aerial perspective (ZERO Y-axis washout!) cleanly fading from crisp sunlit
	##    waterfront skyscrapers on the right (Layers 1-4, 18%-38% haze) -> mid-diagonal bay curve (Layers 5-8,
	##    42%-66% haze) -> faint kilometers-deep metropolis silhouettes right behind the bridge center span
	##    (Layers 9-14, 68%-88% dissolved into bright horizon sky-blue mist #a7d3f0 -> #c3e3f8)!
	##  - ZERO squat grey tin-can boxes: 6 distinct slender skyscraper archetypes (IFC rounded-crown supertall,
	##    Bank-of-China chamfered prism, Art-Deco setback tower, twin-shaft skybridge tower, terraced cantilever,
	##    low-rise waterfront port offices) across all 3 real ambientCG 1K PBR packs (Facade005, Facade023A, Facade022C)!
	var root := Node3D.new()
	root.name = "Layer5_CoastalSkyline"
	root.add_to_group("d07_far_skyline")
	root.add_to_group("d07_coastal_island_metropolis")
	root.set_meta("open_sky_left_max_x", 164.0)
	parent.add_child(root)

	# 1. Continuous Diagonal Coastal Waterfront Seawall & Promenade (X = +196 .. +612)
	var island_conc := mats["pier_concrete"] as Material
	var prom_conc := District07Dressing.make_harbor_pier_concrete_mat(Color("#c4ced8"), 0.06, false, 0.18)
	var seawall_dark := _make_matte(Color("#4c5c6c"), 0.86, 0.08)
	var dock_roof_mat := _make_bridge_steel_mat(Color("#a4bcd2"), 0.26, 0.08)
	var dock_wall_mat := _make_bridge_steel_mat(Color("#c6d6e4"), 0.24, 0.06)
	var island_base_y := WATER_Y + 3.6 # Waterfront promenade elevation (~ +1.0m world Y)

	var seg_count := 22
	var ix_min := 196.0
	var ix_max := 612.0
	var seg_w := (ix_max - ix_min) / float(seg_count)
	for si in range(seg_count):
		var scx := ix_min + (float(si) + 0.5) * seg_w
		var sz_front := _island_shore_z(scx)
		var island_depth := 180.0
		var sz_center := sz_front - island_depth * 0.5
		_add_box(root, "IslandMass_%02d" % si, Vector3(seg_w + 3.0, 4.2, island_depth), Vector3(scx, WATER_Y + 1.4, sz_center), island_conc, false)
		_add_box(root, "IslandPromenade_%02d" % si, Vector3(seg_w + 3.2, 0.55, 16.0), Vector3(scx, island_base_y - 0.12, sz_front - 8.0), prom_conc, false)
		_add_box(root, "IslandSeawall_%02d" % si, Vector3(seg_w + 2.6, 3.8, 3.2), Vector3(scx, WATER_Y + 1.7, sz_front + 0.5), island_conc, false)
		_add_box(root, "IslandTideBand_%02d" % si, Vector3(seg_w + 2.8, 1.3, 3.6), Vector3(scx, WATER_Y + 0.28, sz_front + 0.6), seawall_dark, false)
		if si % 2 == 0 and si < seg_count - 1:
			_add_linear_water_foam_skirt(root, "IslandShoreFoam_%02d" % si, seg_w * 2.15, 5.2, Vector3(scx, WATER_Y + 0.05, sz_front + 3.1), 0.0, 0.72, 0.48, 0.80)

	# Shoreline Ferry Terminal Piers & Compact Waterfront Maritime Sheds along the boulevard
	for dock_x: float in [232.0, 286.0, 344.0, 408.0, 476.0, 542.0]:
		var dz := _island_shore_z(dock_x)
		_add_box(root, "IslandFerryPier_%d" % int(dock_x), Vector3(9.5, 2.2, 10.0), Vector3(dock_x, WATER_Y + 1.1, dz + 5.0), island_conc, false)
		_add_box(root, "IslandTerminal_%d" % int(dock_x), Vector3(13.5, 4.4, 7.2), Vector3(dock_x + 3.0, island_base_y + 2.2, dz - 4.2), dock_wall_mat, false)
		_add_box(root, "IslandTerminalRoof_%d" % int(dock_x), Vector3(14.4, 0.8, 8.0), Vector3(dock_x + 3.0, island_base_y + 4.7, dz - 4.2), dock_roof_mat, false)

	# Properly Scaled, Muted Waterfront Boulevard Vehicles cruising along the coastal promenade!
	var blvd_mats := [
		_make_matte(Color("#9aa4b0"), 0.30, 0.42),
		_make_matte(Color("#444e5a"), 0.34, 0.36),
		_make_matte(Color("#cdd4dc"), 0.36, 0.22),
		_make_matte(Color("#324a62"), 0.34, 0.34),
		_make_matte(Color("#6a3b3e"), 0.36, 0.28),
	]
	var blvd_glass := _make_marine_glass(Color("#122230"), 0.02)
	var blvd_head := _make_emissive(Color("#fff8e0"), Color("#ffe6a0"), 1.6)
	var blvd_tail := _make_emissive(Color("#e84c40"), Color("#d42c24"), 1.5)
	var blvd_min_x := 224.0
	var blvd_max_x := 566.0
	var blvd_count := 16
	for bi in range(blvd_count):
		var bcar := Node3D.new()
		bcar.name = "WaterfrontBlvdVehicle_%02d" % bi
		bcar.add_to_group("d07_waterfront_traffic_vehicles")
		var dir := 1.0 if bi % 2 == 0 else -1.0
		var bx := lerpf(blvd_min_x, blvd_max_x, float(bi) / float(blvd_count))
		var bz := -175.4 + (1.2 if dir > 0.0 else -1.2)
		bcar.position = Vector3(bx, island_base_y + 0.16, bz)
		root.add_child(bcar)
		var is_van := (bi % 4 == 0)
		var bcol: Material = blvd_mats[bi % blvd_mats.size()] as Material
		if is_van:
			_add_box(bcar, "BlvdVan", Vector3(3.1, 1.02, 1.08), Vector3(0.0, 0.56, 0.0), blvd_mats[2], false)
			_add_box(bcar, "BlvdVanGlass", Vector3(0.85, 0.36, 1.10), Vector3(dir * 1.05, 0.78, 0.0), blvd_glass, false)
		else:
			_add_box(bcar, "BlvdCar", Vector3(2.25, 0.42, 0.96), Vector3(0.0, 0.32, 0.0), bcol, false)
			_add_box(bcar, "BlvdCab", Vector3(1.15, 0.30, 0.86), Vector3(-dir * 0.10, 0.64, 0.0), blvd_glass, false)
		_add_box(bcar, "BlvdHead", Vector3(0.12, 0.12, 0.72), Vector3(dir * (1.58 if is_van else 1.15), 0.32, 0.0), blvd_head, false)
		_add_box(bcar, "BlvdTail", Vector3(0.12, 0.12, 0.72), Vector3(-dir * (1.58 if is_van else 1.15), 0.32, 0.0), blvd_tail, false)
		anim_handles["bridge_traffic"].append({
			"node": bcar,
			"speed": dir * (10.5 + float(bi % 4) * 2.0),
			"min_x": blvd_min_x,
			"max_x": blvd_max_x,
		})

	# 2. Wire ALL 3 Real Scanned ambientCG 1K PBR City Facade Packs with Crisp Micro-Window UV Density!
	var uv_glass := Vector2(0.114, 0.122)
	var uv_modern := Vector2(0.124, 0.132)
	var uv_office := Vector2(0.104, 0.112)
	var mat_glass_reflective := District07Dressing.make_skyline_facade_pbr_mat(
		"glass_reflective", Color("#dff0fc"), uv_glass, 1.30, 0.76
	)
	var mat_skyscraper_modern := District07Dressing.make_skyline_facade_pbr_mat(
		"skyscraper_modern", Color("#e6eef6"), uv_modern, 1.32, 0.66
	)
	var mat_office_grid := District07Dressing.make_skyline_facade_pbr_mat(
		"office_grid", Color("#efeae0"), uv_office, 1.26, 0.46
	)
	var mech_screen_mat := _make_misty_horizon_metal_mat(Color("#a4bed4"), 0.50)
	var spire_steel := _make_misty_horizon_metal_mat(Color("#c2daf0"), 0.54)
	var red_strobe := _make_emissive(Color("#ff6a5c"), Color("#ff3a2e"), 1.6)
	anim_handles["beacon_mats"].append(red_strobe)

	# Distinct subtle architectural material tints: cool sky-glass blue, warm limestone-cream, brushed silver-aluminum, pale slate!
	var glass_tints := [
		Color(0.84, 0.94, 1.04), # Cool sky-glass blue
		Color(0.90, 0.96, 1.02), # Brushed silver-aluminum curtain-wall
		Color(0.80, 0.91, 1.00), # Pale maritime slate glass
		Color(0.94, 0.98, 1.03), # Sunlit ice-blue crystal glass
	]
	var modern_tints := [
		Color(0.96, 0.98, 1.02), # Brushed silver-aluminum
		Color(0.88, 0.94, 1.01), # Pale slate curtain-wall
		Color(1.02, 0.98, 0.92), # Warm sunlit limestone-cream
		Color(0.85, 0.93, 1.00), # Cool coastal blue-grey
	]
	var office_tints := [
		Color(1.03, 0.98, 0.91), # Warm sunlit limestone-cream
		Color(0.95, 0.96, 0.98), # Brushed silver concrete
		Color(1.00, 0.95, 0.89), # Warm sandstone travertine
		Color(0.90, 0.95, 1.00), # Pale slate masonry
	]

	var box_xforms := {"glass": [] as Array[Transform3D], "modern": [] as Array[Transform3D], "office": [] as Array[Transform3D]}
	var box_cols := {"glass": [] as Array[Color], "modern": [] as Array[Color], "office": [] as Array[Color]}
	var chamfer_xforms := {"glass": [] as Array[Transform3D], "modern": [] as Array[Transform3D], "office": [] as Array[Transform3D]}
	var chamfer_cols := {"glass": [] as Array[Color], "modern": [] as Array[Color], "office": [] as Array[Color]}
	var round_xforms := {"glass": [] as Array[Transform3D], "modern": [] as Array[Transform3D], "office": [] as Array[Transform3D]}
	var round_cols := {"glass": [] as Array[Color], "modern": [] as Array[Color], "office": [] as Array[Color]}
	var mech_xforms: Array[Transform3D] = []
	var spire_xforms: Array[Transform3D] = []
	var beacon_xforms: Array[Transform3D] = []

	var archetype_counts := {
		"ifc_rounded": 0, "boc_chamfer": 0, "art_deco_step": 0,
		"twin_skybridge": 0, "terraced_cantilever": 0, "waterfront_port": 0,
	}
	var layer_z_depths: Array[float] = []
	var total_structures := 0

	# --------------------------------------------------------------------------
	# 14 STAGGERED DIAGONAL Z-DEPTH LAYERS (Z = -176 .. -508):
	# Sweeps diagonally from foreground-right waterfront (Layers 1-4: X=+224..+575, Z=-176..-248)
	# -> mid-diagonal bay curve (Layers 5-8: X=+152..+545, Z=-270..-346)
	# -> deep kilometers-wide horizon silhouettes visible right behind the center bridge span
	#    (Layers 9-14: X=+46..+515, Z=-372..-508, 68%-88% dissolved into sky-blue horizon mist!)
	# --------------------------------------------------------------------------
	var diag_layers := [
		# FOREGROUND RIGHT WATERFRONT & DOWNTOWN FRONT (Layers 1-4: 18%-38% crisp morning coastal haze)
		{"idx": 1,  "z": -178.0, "x0": 236.0, "x1": 575.0, "min_h": 11.0, "max_h": 24.0, "min_w": 6.4,  "max_w": 9.8,  "d": 6.8,  "pack": 1.18, "kind": "port"},
		{"idx": 2,  "z": -198.0, "x0": 246.0, "x1": 572.0, "min_h": 22.0, "max_h": 44.0, "min_w": 6.8,  "max_w": 10.4, "d": 7.6,  "pack": 1.24, "kind": "mid_front"},
		{"idx": 3,  "z": -222.0, "x0": 268.0, "x1": 566.0, "min_h": 34.0, "max_h": 68.0, "min_w": 7.6,  "max_w": 11.6, "d": 8.6,  "pack": 1.32, "kind": "tall_front"},
		{"idx": 4,  "z": -246.0, "x0": 238.0, "x1": 558.0, "min_h": 42.0, "max_h": 82.0, "min_w": 8.0,  "max_w": 12.2, "d": 9.2,  "pack": 1.36, "kind": "tall_front"},
		# MID-DIAGONAL BAY CURVE (Layers 5-8: 42%-66% atmospheric bay mist, sweeping progressively left-back!)
		{"idx": 5,  "z": -270.0, "x0": 202.0, "x1": 546.0, "min_h": 46.0, "max_h": 86.0, "min_w": 8.4,  "max_w": 12.8, "d": 9.8,  "pack": 1.42, "kind": "mid_diag"},
		{"idx": 6,  "z": -296.0, "x0": 176.0, "x1": 538.0, "min_h": 44.0, "max_h": 84.0, "min_w": 8.6,  "max_w": 13.0, "d": 10.2, "pack": 1.46, "kind": "mid_diag"},
		{"idx": 7,  "z": -320.0, "x0": 146.0, "x1": 530.0, "min_h": 40.0, "max_h": 78.0, "min_w": 8.8,  "max_w": 13.4, "d": 10.4, "pack": 1.50, "kind": "mid_diag"},
		{"idx": 8,  "z": -346.0, "x0": 118.0, "x1": 524.0, "min_h": 36.0, "max_h": 74.0, "min_w": 9.0,  "max_w": 13.6, "d": 10.8, "pack": 1.52, "kind": "mid_diag"},
		# DEEP CENTER-BACK HORIZON BEHIND THE BRIDGE SPAN (Layers 9-14: 68%-88% dissolved into crisp sky-blue mist!)
		{"idx": 9,  "z": -374.0, "x0": 88.0,  "x1": 518.0, "min_h": 34.0, "max_h": 76.0, "min_w": 9.2,  "max_w": 13.8, "d": 11.0, "pack": 1.56, "kind": "deep_mist"},
		{"idx": 10, "z": -400.0, "x0": 68.0,  "x1": 512.0, "min_h": 32.0, "max_h": 72.0, "min_w": 9.4,  "max_w": 14.0, "d": 11.2, "pack": 1.60, "kind": "deep_mist"},
		{"idx": 11, "z": -426.0, "x0": 56.0,  "x1": 506.0, "min_h": 30.0, "max_h": 68.0, "min_w": 9.6,  "max_w": 14.2, "d": 11.5, "pack": 1.64, "kind": "deep_mist"},
		{"idx": 12, "z": -454.0, "x0": 48.0,  "x1": 500.0, "min_h": 28.0, "max_h": 66.0, "min_w": 9.8,  "max_w": 14.4, "d": 11.8, "pack": 1.68, "kind": "deep_mist"},
		{"idx": 13, "z": -480.0, "x0": 44.0,  "x1": 492.0, "min_h": 26.0, "max_h": 62.0, "min_w": 10.0, "max_w": 14.6, "d": 12.0, "pack": 1.72, "kind": "deep_mist"},
		{"idx": 14, "z": -508.0, "x0": 42.0,  "x1": 484.0, "min_h": 24.0, "max_h": 58.0, "min_w": 10.2, "max_w": 14.8, "d": 12.2, "pack": 1.78, "kind": "deep_mist"},
	]

	for layer_d: Dictionary in diag_layers:
		var li := int(layer_d["idx"])
		var z_nom := float(layer_d["z"])
		layer_z_depths.append(z_nom)
		var sx := float(layer_d["x0"]) + fposmod(float(li) * 7.3, 11.0)
		var x_end := float(layer_d["x1"])
		var kind := str(layer_d["kind"])
		var b_idx := 0
		while sx < x_end:
			var h_seed := fposmod(sin(float(li + 3) * 19.7 + float(b_idx) * 14.13) * 43758.5453, 1.0)
			var w_seed := fposmod(sin(float(li + 3) * 31.3 + float(b_idx) * 73.21) * 28411.1731, 1.0)
			var z_seed := fposmod(sin(float(li + 3) * 7.1  + float(b_idx) * 47.73) * 19341.71, 1.0)
			var s_seed := fposmod(sin(float(li + 3) * 23.9 + float(b_idx) * 61.13) * 31297.53, 1.0)
			var bw := lerpf(float(layer_d["min_w"]), float(layer_d["max_w"]), w_seed)
			var bx := sx + bw * 0.5
			# Diagonal bay coastline sweep: buildings further left sit naturally deeper in Z!
			var diag_z_shift := clampf((310.0 - bx) / 260.0, 0.0, 1.0) * (18.0 if li <= 8 else 8.0)
			var bz := z_nom - diag_z_shift + (z_seed - 0.5) * 9.0
			if li == 1:
				bz = minf(_island_shore_z(bx) - 8.5, bz)
			bz = clampf(bz, -514.0, -175.0)

			# Graceful skyline rhythm envelope: grows progressively taller & bolder moving diagonally right!
			var left_env := clampf(0.42 + (bx - 42.0) / 220.0 * 0.58, 0.38, 1.0)
			var right_env := 1.0 - clampf((bx - 495.0) / 120.0, 0.0, 0.44)
			var total_h := lerpf(float(layer_d["min_h"]), float(layer_d["max_h"]), pow(h_seed, 1.08)) * left_env * right_env
			# Enforce strictly slender aspect ratios (NEVER squat fat grey bricks!)
			if kind != "port":
				total_h = maxf(total_h, bw * 2.85)
			var bd := float(layer_d["d"]) * lerpf(0.84, 1.08, z_seed)

			var pk := "office"
			var arch := "waterfront_port"
			var sp_h := 0.0
			if kind == "port":
				pk = "office" if s_seed < 0.58 else ("modern" if s_seed < 0.86 else "glass")
				arch = "waterfront_port" if s_seed < 0.65 else "terraced_cantilever"
			elif kind == "mid_front":
				pk = "office" if s_seed < 0.36 else ("modern" if s_seed < 0.72 else "glass")
				arch = "terraced_cantilever" if s_seed < 0.46 else ("art_deco_step" if s_seed < 0.78 else "boc_chamfer")
			elif kind == "tall_front":
				pk = "glass" if s_seed < 0.50 else ("modern" if s_seed < 0.84 else "office")
				if s_seed < 0.28:
					arch = "art_deco_step"
					sp_h = lerpf(8.0, 14.0, h_seed) if total_h > 55.0 else 0.0
				elif s_seed < 0.54:
					arch = "boc_chamfer"
					sp_h = lerpf(7.0, 12.0, h_seed) if total_h > 55.0 else 0.0
				elif s_seed < 0.76:
					arch = "twin_skybridge"
				else:
					arch = "terraced_cantilever"
			elif kind == "mid_diag":
				pk = "glass" if s_seed < 0.54 else ("modern" if s_seed < 0.86 else "office")
				if s_seed < 0.36:
					arch = "art_deco_step"
					sp_h = lerpf(8.0, 14.0, h_seed) if total_h > 62.0 else 0.0
				elif s_seed < 0.62:
					arch = "boc_chamfer"
					sp_h = lerpf(9.0, 15.0, h_seed) if total_h > 60.0 else 0.0
				elif s_seed < 0.82:
					arch = "twin_skybridge"
				else:
					arch = "terraced_cantilever"
			else:
				# Deep far-horizon layers (9-14): sleek readable distant rectangular/setback & prism towers fading into mist!
				pk = "glass" if s_seed < 0.55 else "modern"
				if s_seed < 0.42:
					arch = "art_deco_step"
					sp_h = lerpf(8.0, 15.0, h_seed) if (total_h > 48.0 and b_idx % 2 == 0) else 0.0
				elif s_seed < 0.68:
					arch = "boc_chamfer"
					sp_h = lerpf(7.0, 13.0, h_seed) if (total_h > 48.0 and b_idx % 3 == 0) else 0.0
				elif s_seed < 0.86:
					arch = "twin_skybridge"
				else:
					arch = "terraced_cantilever"

			var tint_arr: Array = glass_tints if pk == "glass" else (modern_tints if pk == "modern" else office_tints)
			var col := tint_arr[(li * 5 + b_idx * 3) % tint_arr.size()] as Color
			var base_y := island_base_y if li <= 6 else (WATER_Y + 2.2)

			_append_slender_skyscraper(
				arch, pk, bx, base_y, bz, bw, total_h, bd, col, li * 17 + b_idx, sp_h,
				box_xforms, box_cols, chamfer_xforms, chamfer_cols, round_xforms, round_cols,
				mech_xforms, spire_xforms, beacon_xforms
			)
			archetype_counts[arch] = int(archetype_counts[arch]) + 1
			total_structures += 1
			sx += bw * float(layer_d["pack"])
			b_idx += 1

	# --------------------------------------------------------------------------
	# 16 ICONIC SLENDER LANDMARK SUPERTALL SKYSCRAPERS (74m - 134m, Width 10.5m - 15.5m!)
	# Stepping diagonally from behind the right bridge span out to the crisp foreground right waterfront!
	# --------------------------------------------------------------------------
	var landmark_specs := [
		# Mid-left faint horizon landmarks peeking gracefully behind the bridge arch span (Z = -355..-430)
		{"x": 116.0, "z": -418.0, "w": 11.2, "h": 88.0,  "d": 10.2, "spire": 20.0, "arch": "ifc_rounded",    "pack": "glass"},
		{"x": 154.0, "z": -382.0, "w": 11.8, "h": 98.0,  "d": 10.6, "spire": 22.0, "arch": "boc_chamfer",    "pack": "glass"},
		{"x": 192.0, "z": -348.0, "w": 11.4, "h": 92.0,  "d": 10.4, "spire": 18.0, "arch": "art_deco_step",  "pack": "modern"},
		# Iconic Hero Hong Kong IFC / Bank-of-China Diagonal Right Cluster (matches reference image composition!)
		{"x": 234.0, "z": -302.0, "w": 12.2, "h": 104.0, "d": 11.0, "spire": 24.0, "arch": "boc_chamfer",    "pack": "glass"},
		{"x": 272.0, "z": -274.0, "w": 14.2, "h": 134.0, "d": 12.6, "spire": 26.0, "arch": "ifc_rounded",    "pack": "glass"},  # Hero Hong Kong IFC Supertall!
		{"x": 304.0, "z": -236.0, "w": 11.6, "h": 96.0,  "d": 10.4, "spire": 18.0, "arch": "twin_skybridge", "pack": "modern"},
		{"x": 334.0, "z": -256.0, "w": 12.6, "h": 114.0, "d": 11.2, "spire": 24.0, "arch": "art_deco_step",  "pack": "glass"},
		{"x": 362.0, "z": -212.0, "w": 11.2, "h": 88.0,  "d": 10.2, "spire": 16.0, "arch": "boc_chamfer",    "pack": "modern"},
		# Crisp Foreground-Right Downtown Financial District (Z = -196..-284)
		{"x": 392.0, "z": -244.0, "w": 13.8, "h": 126.0, "d": 12.0, "spire": 25.0, "arch": "ifc_rounded",    "pack": "glass"},
		{"x": 420.0, "z": -208.0, "w": 11.4, "h": 86.0,  "d": 10.0, "spire": 16.0, "arch": "twin_skybridge", "pack": "modern"},
		{"x": 452.0, "z": -264.0, "w": 12.4, "h": 108.0, "d": 11.0, "spire": 22.0, "arch": "boc_chamfer",    "pack": "glass"},
		{"x": 484.0, "z": -226.0, "w": 11.8, "h": 92.0,  "d": 10.4, "spire": 18.0, "arch": "art_deco_step",  "pack": "modern"},
		{"x": 518.0, "z": -252.0, "w": 11.4, "h": 86.0,  "d": 10.2, "spire": 16.0, "arch": "ifc_rounded",    "pack": "glass"},
		# Deep Background Cathedral-Scale Horizon Spires (Z = -410..-488) extending city silhouette for km!
		{"x": 258.0, "z": -436.0, "w": 12.8, "h": 112.0, "d": 11.4, "spire": 22.0, "arch": "art_deco_step",  "pack": "glass"},
		{"x": 344.0, "z": -462.0, "w": 13.2, "h": 118.0, "d": 11.8, "spire": 24.0, "arch": "ifc_rounded",    "pack": "glass"},
		{"x": 438.0, "z": -486.0, "w": 12.6, "h": 102.0, "d": 11.2, "spire": 20.0, "arch": "boc_chamfer",    "pack": "modern"},
	]
	for li in range(landmark_specs.size()):
		var ls: Dictionary = landmark_specs[li]
		var lpack := str(ls["pack"])
		var larch := str(ls["arch"])
		var lcol := (glass_tints[li % glass_tints.size()] if lpack == "glass" else modern_tints[li % modern_tints.size()]) as Color
		var base_y := island_base_y if float(ls["z"]) > -340.0 else (WATER_Y + 2.2)
		_append_slender_skyscraper(
			larch, lpack, float(ls["x"]), base_y, float(ls["z"]),
			float(ls["w"]), float(ls["h"]), float(ls["d"]), lcol, li + 101, float(ls["spire"]),
			box_xforms, box_cols, chamfer_xforms, chamfer_cols, round_xforms, round_cols,
			mech_xforms, spire_xforms, beacon_xforms
		)
		archetype_counts[larch] = int(archetype_counts[larch]) + 1
		total_structures += 1

	root.set_meta("skyline_structure_count", total_structures)
	root.set_meta("z_depth_layer_count", diag_layers.size())
	root.set_meta("layer_z_depths", layer_z_depths)
	root.set_meta("archetype_counts", archetype_counts)
	root.set_meta("uv_scales", {"glass": uv_glass, "modern": uv_modern, "office": uv_office})

	# Commit all 3 real PBR facade pack MultiMesh batches (shafts + chamfered prisms + rounded IFC crowns!)
	var chamfer_mesh := _build_chamfered_crown_mesh()
	var rounded_mesh := _build_rounded_crown_mesh()
	var pack_mats := {
		"glass": mat_glass_reflective,
		"modern": mat_skyscraper_modern,
		"office": mat_office_grid,
	}
	var pack_names := {
		"glass": "CityIsland_GlassReflective_Facade005",
		"modern": "CityIsland_SkyscraperModern_Facade023A",
		"office": "CityIsland_OfficeGrid_Facade022C",
	}
	for pk in ["office", "modern", "glass"]:
		var xf_arr: Array[Transform3D] = box_xforms[pk]
		var col_arr: Array[Color] = box_cols[pk]
		if not xf_arr.is_empty():
			var mmi := _make_unit_box_mm_instance(root, str(pack_names[pk]), xf_arr, col_arr, pack_mats[pk] as Material, "d07_skyline_city_towers")
			mmi.set_meta("facade_pack", pk)
		var cxf_arr: Array[Transform3D] = chamfer_xforms[pk]
		var ccol_arr: Array[Color] = chamfer_cols[pk]
		if not cxf_arr.is_empty():
			var cmmi := _make_unit_mesh_mm_instance(root, str(pack_names[pk]) + "_ChamferCrowns", chamfer_mesh, cxf_arr, ccol_arr, pack_mats[pk] as Material, "d07_skyline_city_towers")
			cmmi.set_meta("facade_pack", pk)
		var rxf_arr: Array[Transform3D] = round_xforms[pk]
		var rcol_arr: Array[Color] = round_cols[pk]
		if not rxf_arr.is_empty():
			var rmmi := _make_unit_mesh_mm_instance(root, str(pack_names[pk]) + "_RoundedCrowns", rounded_mesh, rxf_arr, rcol_arr, pack_mats[pk] as Material, "d07_skyline_city_towers")
			rmmi.set_meta("facade_pack", pk)

	if not mech_xforms.is_empty():
		_make_unit_box_mm_instance(root, "CityIsland_MechanicalScreens", mech_xforms, [], mech_screen_mat)
	if not spire_xforms.is_empty():
		_make_unit_box_mm_instance(root, "CityIsland_SpireAntennas", spire_xforms, [], spire_steel)
	if not beacon_xforms.is_empty():
		_make_unit_box_mm_instance(root, "CityIsland_AviationBeacons", beacon_xforms, [], red_strobe)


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
