class_name District07Dressing
extends RefCounted

## Dedicated architectural facade & street-life dressing helpers for District 07
## ("Elevated Highway & Neon Slums").
## Keeps all decorative street props strictly behind Z <= -2.4 (or far foreground
## silhouette parallax at Z >= +4.8 with zero collision) so the combat lane stays
## 100% unobstructed.


static func make_matte_mat(col: Color, rough: float = 0.82, metal: float = 0.18) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func make_emissive_mat(albedo: Color, emit_col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emit_col
	m.emission_energy_multiplier = energy
	m.roughness = 0.42
	return m


static func add_box(parent: Node, box_name: String, sz: Vector3, pos: Vector3, mat: Material, shadow: bool = true) -> MeshInstance3D:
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


static func add_cyl(parent: Node, cyl_name: String, radius: float, height: float, pos: Vector3, rot_deg: Vector3, mat: Material, segs: int = 10, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = cyl_name
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# ==============================================================================
# PART 1: RECESSED DARK-FRAMED MULTI-PANE WINDOWS & FACADE BREAK-UP
# ==============================================================================

static func spawn_recessed_window(
	parent: Node,
	win_name: String,
	center_pos: Vector3,
	width: float,
	height: float,
	mode: String,
	tint: Color,
	seed_val: float
) -> Node3D:
	## Spawns a deeply layered dark-metallic multi-pane window mounted flush against a facade
	## facing +Z. Supports modes: "lit_amber", "lit_cyan", "unlit", "shuttered", "boarded".
	## Never produces flat solid pink/neon rectangles.
	var root := Node3D.new()
	root.name = win_name
	root.position = center_pos
	root.add_to_group("d07_recessed_windows")
	root.set_meta("window_mode", mode)
	root.set_meta("window_tint", tint)
	parent.add_child(root)

	var frame_mat := make_matte_mat(Color("#19212a"), 0.52, 0.62)
	var dark_reveal := make_matte_mat(Color("#0b1017"), 0.90, 0.15)
	var sill_mat := PixelArtFactory.get_metal_material()

	# Recessed outer shadow casing & deep perimeter jambs/head/sill
	add_box(root, "OuterCasing", Vector3(width + 0.14, height + 0.14, 0.10), Vector3(0.0, 0.0, 0.03), dark_reveal, false)
	add_box(root, "Sill", Vector3(width + 0.24, 0.085, 0.24), Vector3(0.0, -height * 0.5 - 0.03, 0.10), sill_mat, false)
	add_box(root, "HeadLintel", Vector3(width + 0.22, 0.09, 0.20), Vector3(0.0, height * 0.5 + 0.03, 0.08), frame_mat, false)
	add_box(root, "JambL", Vector3(0.08, height + 0.04, 0.18), Vector3(-width * 0.5 - 0.02, 0.0, 0.07), frame_mat, false)
	add_box(root, "JambR", Vector3(0.08, height + 0.04, 0.18), Vector3(width * 0.5 + 0.02, 0.0, 0.07), frame_mat, false)

	if mode == "shuttered":
		# Corrugated security roll-down shutter + top roller hood box
		add_box(root, "ShutterPanel", Vector3(width - 0.04, height - 0.06, 0.06), Vector3(0.0, -0.02, 0.06), PixelArtFactory.get_shutter_material(), false)
		add_box(root, "ShutterHood", Vector3(width + 0.18, 0.20, 0.24), Vector3(0.0, height * 0.5 - 0.02, 0.11), frame_mat, false)
		return root

	var is_lit := (mode == "lit_amber" or mode == "lit_cyan")
	var safe_tint := tint
	if mode == "lit_amber":
		safe_tint = tint.lerp(Color("#e6a252"), 0.55)
	elif mode == "lit_cyan":
		safe_tint = tint.lerp(Color("#54a8b8"), 0.55)
	else:
		safe_tint = Color("#1b2c3b")

	var glow := 0.04
	if mode == "lit_amber":
		glow = 0.46 + 0.10 * fposmod(seed_val * 0.37, 1.0)
	elif mode == "lit_cyan":
		glow = 0.36 + 0.08 * fposmod(seed_val * 0.41, 1.0)

	var blind_amt := 0.52 if is_lit else 0.35
	var curtain_amt := 0.44 if is_lit else 0.25
	var interior_mat := PixelArtFactory.create_recessed_window_interior_material(is_lit, safe_tint, seed_val, glow, blind_amt, curtain_amt)

	var pane_quad := QuadMesh.new()
	pane_quad.size = Vector2(width - 0.08, height - 0.08)
	var interior := MeshInstance3D.new()
	interior.name = "RecessedInterior"
	interior.mesh = pane_quad
	interior.material_override = interior_mat
	interior.position = Vector3(0.0, 0.0, 0.086)
	interior.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(interior)

	# 3D Venetian blind slats across upper recess
	var blind_mat := make_matte_mat(Color("#1d2630"), 0.72, 0.25)
	for bi in range(3):
		var by := height * (0.34 - float(bi) * 0.10)
		add_box(root, "BlindSlat_%d" % bi, Vector3(width - 0.12, 0.024, 0.035), Vector3(0.0, by, 0.102), blind_mat, false)

	# Multi-pane steel mullions (vertical + horizontal transom)
	add_box(root, "MullionV", Vector3(0.048, height - 0.06, 0.055), Vector3(0.0, 0.0, 0.115), frame_mat, false)
	add_box(root, "TransomH", Vector3(width - 0.06, 0.044, 0.055), Vector3(0.0, height * 0.12, 0.115), frame_mat, false)
	if width >= 1.9:
		add_box(root, "MullionL", Vector3(0.042, height - 0.06, 0.055), Vector3(-width * 0.28, 0.0, 0.115), frame_mat, false)
		add_box(root, "MullionR", Vector3(0.042, height - 0.06, 0.055), Vector3(width * 0.28, 0.0, 0.115), frame_mat, false)

	# Translucent weathered outer glass sheen
	var glass_mat := StandardMaterial3D.new()
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.albedo_color = Color(0.06, 0.10, 0.15, 0.30 if is_lit else 0.44)
	glass_mat.roughness = 0.08
	glass_mat.metallic = 0.32
	var glass_q := QuadMesh.new()
	glass_q.size = Vector2(width - 0.08, height - 0.08)
	var glass := MeshInstance3D.new()
	glass.name = "OuterGlass"
	glass.mesh = glass_q
	glass.material_override = glass_mat
	glass.position = Vector3(0.0, 0.0, 0.128)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glass)

	if mode == "boarded":
		# Weathered wooden/steel planks nailed diagonally/horizontally across window
		var plank_mat := PixelArtFactory.get_crate_material()
		var p1 := add_box(root, "BoardPlank_0", Vector3(width + 0.08, 0.16, 0.045), Vector3(0.0, 0.22, 0.155), plank_mat, false)
		p1.rotation_degrees.z = -5.5
		var p2 := add_box(root, "BoardPlank_1", Vector3(width + 0.08, 0.16, 0.045), Vector3(0.0, -0.04, 0.155), plank_mat, false)
		p2.rotation_degrees.z = 3.0
		var p3 := add_box(root, "BoardPlank_2", Vector3(width + 0.08, 0.15, 0.045), Vector3(0.0, -0.30, 0.155), plank_mat, false)
		p3.rotation_degrees.z = -2.5

	return root


static func spawn_facade_awning(
	parent: Node,
	awning_name: String,
	wall_pos: Vector3,
	width: float,
	depth: float,
	col_a: Color,
	col_b: Color,
	corrugated: bool = true
) -> Node3D:
	## Sloped corrugated steel or striped fabric awning with angled support brackets.
	var root := Node3D.new()
	root.name = awning_name
	root.position = wall_pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var mat: Material = PixelArtFactory.create_corrugated_container_material(col_a) if corrugated else PixelArtFactory.get_striped_awning_material(col_a, col_b)
	var metal_mat := PixelArtFactory.get_metal_material()

	var roof := add_box(root, "AwningDeck", Vector3(width, 0.07, depth), Vector3(0.0, 0.0, depth * 0.48), mat, false)
	roof.rotation_degrees.x = 18.0
	add_box(root, "AwningFrontLip", Vector3(width + 0.04, 0.11, 0.04), Vector3(0.0, -depth * 0.15, depth * 0.94), metal_mat, false)
	for side: float in [-1.0, 1.0]:
		var bx: float = side * (width * 0.44)
		var strut := add_box(root, "AwningBracket_%d" % int(side), Vector3(0.05, 0.05, depth * 0.88), Vector3(bx, -0.22, depth * 0.40), metal_mat, false)
		strut.rotation_degrees.x = -22.0
	return root


static func spawn_wall_ac_unit(
	parent: Node,
	unit_name: String,
	wall_pos: Vector3,
	spinning_fans: Array[Node3D]
) -> Node3D:
	## Exterior industrial AC compressor box on steel wall brackets with spinning fan blades & refrigerant pipe.
	var root := Node3D.new()
	root.name = unit_name
	root.position = wall_pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var body_mat := make_matte_mat(Color("#54606c"), 0.72, 0.35)
	var metal_mat := PixelArtFactory.get_metal_material()
	var cavity_mat := make_matte_mat(Color("#090d12"), 0.92, 0.10)
	var pipe_mat := make_matte_mat(Color("#4c3a30"), 0.65, 0.55)

	add_box(root, "ACChassis", Vector3(0.96, 0.64, 0.46), Vector3(0.0, 0.0, 0.24), body_mat, false)
	add_box(root, "ACTopCap", Vector3(1.00, 0.05, 0.50), Vector3(0.0, 0.33, 0.24), metal_mat, false)
	add_box(root, "ACRecess", Vector3(0.46, 0.46, 0.04), Vector3(-0.16, 0.0, 0.46), cavity_mat, false)

	# Protective grille bars over right condenser side
	for gi in range(4):
		add_box(root, "ACGrille_%d" % gi, Vector3(0.24, 0.03, 0.03), Vector3(0.28, -0.18 + float(gi) * 0.12, 0.48), metal_mat, false)

	# Spinning 4-blade fan hub
	var hub := Node3D.new()
	hub.name = "ACFanHub"
	hub.position = Vector3(-0.16, 0.0, 0.485)
	root.add_child(hub)
	for bi in range(4):
		var blade := add_box(hub, "Blade_%d" % bi, Vector3(0.38, 0.075, 0.015), Vector3.ZERO, metal_mat, false)
		blade.rotation_degrees.z = float(bi) * 45.0
	spinning_fans.append(hub)

	# Front circular guard ring hint + mounting L-brackets + copper pipe
	add_box(root, "GuardBarH", Vector3(0.46, 0.022, 0.02), Vector3(-0.16, 0.0, 0.505), metal_mat, false)
	add_box(root, "GuardBarV", Vector3(0.022, 0.46, 0.02), Vector3(-0.16, 0.0, 0.505), metal_mat, false)
	for sx: float in [-0.36, 0.36]:
		add_box(root, "BracketV_%d" % int(sx * 10), Vector3(0.05, 0.32, 0.05), Vector3(sx, -0.40, 0.04), metal_mat, false)
		add_box(root, "BracketH_%d" % int(sx * 10), Vector3(0.05, 0.05, 0.46), Vector3(sx, -0.34, 0.24), metal_mat, false)
	add_cyl(root, "CopperPipe", 0.032, 0.65, Vector3(0.54, -0.10, 0.14), Vector3(0.0, 0.0, 18.0), pipe_mat, 8, false)
	return root


static func spawn_drainpipe(
	parent: Node,
	pipe_name: String,
	x_pos: float,
	y_bottom: float,
	y_top: float,
	front_z: float
) -> Node3D:
	## Vertical rusty rainwater drainpipe mounted down a building edge with steel clamps & bottom elbow.
	var root := Node3D.new()
	root.name = pipe_name
	root.position = Vector3(x_pos, y_bottom, front_z + 0.08)
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var h := maxf(1.2, y_top - y_bottom)
	var rust_mat := make_matte_mat(Color("#4c352a"), 0.78, 0.42)
	var clamp_mat := PixelArtFactory.get_metal_material()

	add_cyl(root, "PipeMain", 0.062, h, Vector3(0.0, h * 0.5, 0.0), Vector3.ZERO, rust_mat, 8, false)
	add_box(root, "TopFunnel", Vector3(0.24, 0.22, 0.20), Vector3(0.0, h - 0.10, 0.02), clamp_mat, false)
	var elbow := add_cyl(root, "SplashElbow", 0.062, 0.28, Vector3(0.0, 0.12, 0.09), Vector3(42.0, 0.0, 0.0), rust_mat, 8, false)
	elbow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var cy := 0.9
	var ci := 0
	while cy < h - 0.5:
		add_box(root, "Clamp_%d" % ci, Vector3(0.18, 0.055, 0.16), Vector3(0.0, cy, -0.02), clamp_mat, false)
		cy += 2.2
		ci += 1
	return root


static func spawn_wall_junction_box(
	parent: Node,
	box_name: String,
	wall_pos: Vector3,
	led_col: Color = Color("#ffae52")
) -> Node3D:
	## Weathered electrical junction cabinet + conduit pipes + tiny glowing status LED.
	var root := Node3D.new()
	root.name = box_name
	root.position = wall_pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var box_mat := make_matte_mat(Color("#2a323b"), 0.62, 0.48)
	var metal_mat := PixelArtFactory.get_metal_material()
	var led_mat := make_emissive_mat(led_col.lightened(0.15), led_col, 1.35)

	add_box(root, "JBoxBody", Vector3(0.46, 0.62, 0.20), Vector3(0.0, 0.0, 0.10), box_mat, false)
	add_box(root, "JBoxDoor", Vector3(0.38, 0.52, 0.04), Vector3(0.0, 0.0, 0.205), metal_mat, false)
	add_box(root, "JBoxLED", Vector3(0.05, 0.05, 0.03), Vector3(0.12, 0.18, 0.225), led_mat, false)
	add_cyl(root, "ConduitUp", 0.028, 1.4, Vector3(-0.10, 0.95, 0.08), Vector3.ZERO, metal_mat, 6, false)
	add_cyl(root, "ConduitDown", 0.028, 1.1, Vector3(0.10, -0.82, 0.08), Vector3.ZERO, metal_mat, 6, false)
	return root


static func spawn_recessed_shutter_bay(parent: Node, bay_name: String, base_pos: Vector3, width: float, height: float) -> Node3D:
	## Ground-floor recessed corrugated steel roll-up storefront shutter.
	var root := Node3D.new()
	root.name = bay_name
	root.position = base_pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	add_box(root, "ShutterLeaf", Vector3(width - 0.14, height - 0.16, 0.08), Vector3(0.0, height * 0.5, 0.04), PixelArtFactory.get_shutter_material(), false)
	add_box(root, "TrackL", Vector3(0.09, height, 0.16), Vector3(-width * 0.5 + 0.04, height * 0.5, 0.08), metal_mat, false)
	add_box(root, "TrackR", Vector3(0.09, height, 0.16), Vector3(width * 0.5 - 0.04, height * 0.5, 0.08), metal_mat, false)
	add_box(root, "HoodBox", Vector3(width + 0.14, 0.24, 0.24), Vector3(0.0, height - 0.08, 0.11), metal_mat, false)
	return root


# ==============================================================================
# PART 2: SUB-ZONE 1..4 STREET LIFE & INDUSTRIAL PROPS (STRICTLY Z <= -2.4)
# ==============================================================================

static func spawn_ticket_turnstiles(parent: Node, base_pos: Vector3, count: int = 3) -> Node3D:
	var root := Node3D.new()
	root.name = "MetroTicketTurnstiles"
	root.position = base_pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var steel_mat := PixelArtFactory.get_metal_material()
	var body_mat := make_matte_mat(Color("#273340"), 0.45, 0.60)
	var cyan_led := make_emissive_mat(Color("#7cf2ea"), Color("#4ecdc4"), 1.35)
	var amber_led := make_emissive_mat(Color("#ffc87c"), Color("#ff9e44"), 1.25)

	var spacing := 0.88
	for i in range(count + 1):
		var gx := (float(i) - float(count) * 0.5) * spacing
		add_box(root, "TurnstileBody_%d" % i, Vector3(0.22, 0.96, 0.78), Vector3(gx, 0.48, 0.0), body_mat, false)
		add_box(root, "TurnstileCap_%d" % i, Vector3(0.26, 0.06, 0.82), Vector3(gx, 0.98, 0.0), steel_mat, false)
		add_box(root, "TurnstileLED_%d" % i, Vector3(0.10, 0.05, 0.04), Vector3(gx, 0.84, 0.40), cyan_led if i < count else amber_led, false)
		if i < count:
			# Metallic tripod barrier arms inside aisle
			var arm := add_cyl(root, "Arm_%d" % i, 0.018, 0.52, Vector3(gx + 0.36, 0.74, 0.12), Vector3(0.0, 0.0, 90.0), steel_mat, 6, false)
			arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


static func spawn_departure_kiosk(parent: Node, pos: Vector3) -> Node3D:
	## Glowing transit departure timetable monolith for the D07 Metro Platform.
	var root := Node3D.new()
	root.name = "MetroDepartureKiosk"
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	var frame_mat := make_matte_mat(Color("#151c24"), 0.52, 0.62)

	add_box(root, "Plinth", Vector3(2.45, 0.24, 0.46), Vector3(0.0, 0.12, 0.0), frame_mat, false)
	add_box(root, "PillarL", Vector3(0.16, 2.25, 0.26), Vector3(-1.08, 1.24, 0.0), metal_mat, false)
	add_box(root, "PillarR", Vector3(0.16, 2.25, 0.26), Vector3(1.08, 1.24, 0.0), metal_mat, false)
	add_box(root, "BoardCabinet", Vector3(2.35, 1.32, 0.22), Vector3(0.0, 1.66, 0.0), frame_mat, false)

	var qm_top := QuadMesh.new()
	qm_top.size = Vector2(2.12, 0.42)
	var header := MeshInstance3D.new()
	header.name = "ScheduleHeader"
	header.mesh = qm_top
	header.material_override = PixelArtFactory.create_weathered_sign_material("DEPARTURES // L04", Color("#5ce8e0"), Color("#09131c"), 128, 28, 0.85)
	header.position = Vector3(0.0, 2.02, 0.12)
	header.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(header)

	var qm_row1 := QuadMesh.new()
	qm_row1.size = Vector2(2.12, 0.34)
	var row1 := MeshInstance3D.new()
	row1.name = "ScheduleRow1"
	row1.mesh = qm_row1
	row1.material_override = PixelArtFactory.create_weathered_sign_material("SEC 04 .... ON TIME", Color("#ffb45c"), Color("#0a1118"), 144, 24, 0.72)
	row1.position = Vector3(0.0, 1.60, 0.12)
	row1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(row1)

	var qm_row2 := QuadMesh.new()
	qm_row2.size = Vector2(2.12, 0.34)
	var row2 := MeshInstance3D.new()
	row2.name = "ScheduleRow2"
	row2.mesh = qm_row2
	row2.material_override = PixelArtFactory.create_weathered_sign_material("SPIRE ..... LOCKED", Color("#e86c5a"), Color("#0a1118"), 144, 24, 0.68)
	row2.position = Vector3(0.0, 1.24, 0.12)
	row2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(row2)

	var kl := OmniLight3D.new()
	kl.light_color = Color("#6be6e0")
	kl.light_energy = 0.85
	kl.omni_range = 4.2
	kl.light_volumetric_fog_energy = 0.0
	kl.shadow_enabled = false
	kl.position = Vector3(0.0, 1.65, 0.68)
	root.add_child(kl)
	return root


static func spawn_vending_machine(parent: Node, node_name: String, pos: Vector3, glow_col: Color, header_label: String = "SYNTH-DRINK") -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	var dark_slot := make_matte_mat(Color("#090d12"), 0.88, 0.15)
	add_box(root, "VendBody", Vector3(0.96, 1.94, 0.56), Vector3(0.0, 0.97, 0.0), metal_mat, false)
	add_box(root, "VendSlot", Vector3(0.68, 0.24, 0.06), Vector3(0.0, 0.34, 0.27), dark_slot, false)

	var hdr_q := QuadMesh.new()
	hdr_q.size = Vector2(0.80, 0.18)
	var hdr := MeshInstance3D.new()
	hdr.name = "VendHeader"
	hdr.mesh = hdr_q
	hdr.material_override = PixelArtFactory.create_weathered_sign_material(header_label, glow_col, Color("#0b121a"), 96, 20, 0.65)
	hdr.position = Vector3(0.0, 1.79, 0.29)
	hdr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(hdr)

	var scr_q := QuadMesh.new()
	scr_q.size = Vector2(0.70, 1.04)
	var scr := MeshInstance3D.new()
	scr.name = "VendFront"
	scr.mesh = scr_q
	scr.material_override = PixelArtFactory.get_vending_front_material(glow_col)
	scr.position = Vector3(-0.04, 1.14, 0.292)
	scr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(scr)

	var vl := OmniLight3D.new()
	vl.light_color = glow_col
	vl.light_energy = 0.80
	vl.omni_range = 3.8
	vl.light_volumetric_fog_energy = 0.0
	vl.shadow_enabled = false
	vl.position = Vector3(0.0, 1.25, 0.68)
	root.add_child(vl)
	return root


static func spawn_street_bench(parent: Node, bench_name: String, pos: Vector3) -> Node3D:
	var bench_part := PixelArtFactory.load_model_part("street_clutter_kit", "Clutter_MetalBench")
	if bench_part != null:
		bench_part.name = bench_name
		bench_part.position = pos
		bench_part.add_to_group("d07_decorative_props")
		parent.add_child(bench_part)
		return bench_part

	var root := Node3D.new()
	root.name = bench_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)
	var slat_mat := PixelArtFactory.get_crate_material()
	var leg_mat := PixelArtFactory.get_metal_material()
	add_box(root, "Seat", Vector3(1.62, 0.08, 0.44), Vector3(0.0, 0.44, 0.0), slat_mat, false)
	add_box(root, "Back", Vector3(1.62, 0.36, 0.07), Vector3(0.0, 0.68, -0.18), slat_mat, false)
	add_box(root, "LegL", Vector3(0.10, 0.44, 0.40), Vector3(-0.66, 0.22, 0.0), leg_mat, false)
	add_box(root, "LegR", Vector3(0.10, 0.44, 0.40), Vector3(0.66, 0.22, 0.0), leg_mat, false)
	return root


static func spawn_slum_food_stall(
	parent: Node,
	stall_name: String,
	pos: Vector3,
	accent_col: Color,
	sign_glyphs: Array,
	sub_label: String,
	with_stools: bool = true,
	with_steam: bool = true,
	compact_catwalk: bool = false
) -> Node3D:
	## Active street food / ramen / synth-parts stall with warm lanterns, steaming noodle pot,
	## stacked plastic stools, and striped corrugated awning. Strictly fits Z <= -2.40!
	var root := Node3D.new()
	root.name = stall_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	root.add_to_group("d07_market_stalls")
	parent.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	var counter_mat := make_matte_mat(Color("#232c36"), 0.62, 0.32)
	var wood_top := PixelArtFactory.get_crate_material()
	var pot_mat := make_matte_mat(Color("#7a8592"), 0.32, 0.78)
	var awning_mat := PixelArtFactory.get_striped_awning_material(accent_col.darkened(0.32), Color("#181f28"))

	var w := 2.45 if compact_catwalk else 2.85
	var d := 0.68 if compact_catwalk else 0.78
	var h := 2.25 if compact_catwalk else 2.42

	# Counter body & stainless/wood serving ledge
	add_box(root, "CounterBody", Vector3(w, 0.90, d), Vector3(0.0, 0.45, 0.0), counter_mat, false)
	add_box(root, "CounterTop", Vector3(w + 0.14, 0.07, d + 0.12), Vector3(0.0, 0.93, 0.03), wood_top, false)
	# Corner posts + sloped canopy
	for sx: float in [-w * 0.46, w * 0.46]:
		add_cyl(root, "PostF_%d" % int(sx * 10), 0.032, h, Vector3(sx, h * 0.5, d * 0.44), Vector3.ZERO, metal_mat, 6, false)
		add_cyl(root, "PostB_%d" % int(sx * 10), 0.032, h + 0.12, Vector3(sx, (h + 0.12) * 0.5, -d * 0.44), Vector3.ZERO, metal_mat, 6, false)
	var roof := add_box(root, "StallAwning", Vector3(w + 0.36, 0.09, d + 0.36), Vector3(0.0, h + 0.06, 0.06), awning_mat, false)
	roof.rotation_degrees.x = 12.0

	# Glowing Chinatown/Kanji stall banner mounted under awning
	var hdr_q := QuadMesh.new()
	hdr_q.size = Vector2(w * 0.74, 0.44)
	var hdr := MeshInstance3D.new()
	hdr.name = "StallSignFace"
	hdr.mesh = hdr_q
	hdr.material_override = PixelArtFactory.create_chinatown_sign_material(sign_glyphs, sub_label, accent_col, Color("#120b0d"), false, 0.78)
	hdr.position = Vector3(0.0, h - 0.18, d * 0.48 + 0.04)
	hdr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(hdr)

	# Glowing warm paper lanterns flanking the awning
	var lant_red := make_emissive_mat(Color("#e05542"), Color("#f26b48"), 1.05)
	var lant_amber := make_emissive_mat(Color("#ebb052"), Color("#ffaa44"), 1.0)
	for li in range(2):
		var lx := (-w * 0.46) if li == 0 else (w * 0.46)
		add_cyl(root, "Lantern_%d" % li, 0.095, 0.24, Vector3(lx, h - 0.24, d * 0.52), Vector3.ZERO, lant_red if li == 0 else lant_amber, 8, false)
		add_cyl(root, "LanternCapT_%d" % li, 0.065, 0.025, Vector3(lx, h - 0.11, d * 0.52), Vector3.ZERO, metal_mat, 8, false)
		add_cyl(root, "LanternCapB_%d" % li, 0.065, 0.025, Vector3(lx, h - 0.37, d * 0.52), Vector3.ZERO, metal_mat, 8, false)

	# Steaming noodle pot + condiment bottles on counter
	if with_steam:
		add_cyl(root, "NoodlePot", 0.19, 0.24, Vector3(-0.48, 1.08, 0.02), Vector3.ZERO, pot_mat, 10, false)
		add_cyl(root, "NoodlePotRim", 0.21, 0.03, Vector3(-0.48, 1.20, 0.02), Vector3.ZERO, metal_mat, 10, false)
		var steam := VfxFactory.create_steam_particles("noodle_steam")
		steam.position = Vector3(-0.48, 1.24, 0.02)
		root.add_child(steam)
	else:
		# Synth-parts display boxes on counter
		add_box(root, "PartsCaseA", Vector3(0.42, 0.22, 0.28), Vector3(-0.55, 1.08, 0.0), make_matte_mat(Color("#2d4752"), 0.55, 0.45), false)
		add_box(root, "PartsCaseB", Vector3(0.32, 0.16, 0.22), Vector3(0.42, 1.05, 0.02), make_matte_mat(Color("#5c4430"), 0.60, 0.35), false)

	# Stacked plastic stools tucked neatly beside the stall (at Z = pos.z + 0.15 so still <= -2.4!)
	if with_stools:
		var stool_red := make_matte_mat(Color("#8c3234"), 0.42, 0.06)
		var stool_teal := make_matte_mat(Color("#285862"), 0.42, 0.06)
		for si in range(3):
			var sy := 0.22 + float(si) * 0.095
			add_box(root, "StackedStool_%d" % si, Vector3(0.32, 0.06, 0.32), Vector3(w * 0.5 + 0.32, sy + 0.22, 0.08), stool_red if si % 2 == 0 else stool_teal, false)
		for lx: float in [-0.12, 0.12]:
			for lz: float in [-0.12, 0.12]:
				add_cyl(root, "StoolLeg_%d_%d" % [int(lx * 100), int(lz * 100)], 0.018, 0.42, Vector3(w * 0.5 + 0.32 + lx, 0.21, 0.08 + lz), Vector3.ZERO, stool_red, 6, false)
		# Standalone customer stool tucked at counter side
		add_box(root, "SideStoolTop", Vector3(0.32, 0.06, 0.32), Vector3(-w * 0.5 - 0.30, 0.44, 0.06), stool_teal, false)
		for lx: float in [-0.11, 0.11]:
			add_cyl(root, "SideStoolLeg_%d" % int(lx * 100), 0.018, 0.42, Vector3(-w * 0.5 - 0.30 + lx, 0.21, 0.06), Vector3.ZERO, stool_teal, 6, false)

	# Warm intimate stall pool light
	var sl := OmniLight3D.new()
	sl.light_color = accent_col.lerp(Color("#ffbc6e"), 0.55)
	sl.light_energy = 1.35 if not compact_catwalk else 1.05
	sl.omni_range = 5.4 if not compact_catwalk else 4.2
	sl.light_volumetric_fog_energy = 0.06
	sl.shadow_enabled = false
	sl.position = Vector3(0.0, h - 0.50, 0.65)
	root.add_child(sl)
	return root


static func spawn_bundled_power_cables(parent: Node, a: Vector3, b: Vector3, sag: float, strands: int = 3) -> void:
	## Overhead bundled sagging dark power cables strung between slum shacks.
	var cable_mat := make_matte_mat(Color("#0c1017"), 0.88, 0.12)
	var segs := 8
	for s_idx in range(strands):
		var y_off := float(s_idx) * 0.09
		var z_off := (float(s_idx) - 1.0) * 0.07
		var sag_s := sag + float(s_idx) * 0.11
		var pa := a + Vector3(0.0, y_off, z_off)
		var pb := b + Vector3(0.0, y_off, z_off)
		for i in range(segs):
			var t0 := float(i) / float(segs)
			var t1 := float(i + 1) / float(segs)
			var p0 := pa.lerp(pb, t0) - Vector3(0.0, sin(t0 * PI) * sag_s, 0.0)
			var p1 := pa.lerp(pb, t1) - Vector3(0.0, sin(t1 * PI) * sag_s, 0.0)
			var diff := p1 - p0
			var seg_len := diff.length()
			if seg_len < 0.02:
				continue
			var wire := add_box(parent, "PowerCableSeg", Vector3(0.026, 0.026, seg_len + 0.015), (p0 + p1) * 0.5, cable_mat, false)
			var dir := diff.normalized()
			var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
			wire.basis = Basis.looking_at(dir, up)


static func spawn_lantern_string(parent: Node, wire_name: String, a: Vector3, b: Vector3, count: int, sag: float) -> Node3D:
	## Overhead catenary wire with glowing warm paper/cyber lanterns.
	var root := Node3D.new()
	root.name = wire_name
	root.add_to_group("d07_lantern_wires")
	parent.add_child(root)

	spawn_bundled_power_cables(root, a, b, sag, 1)
	var amber_mat := make_emissive_mat(Color("#e89a42"), Color("#ff9c3c"), 1.05)
	var coral_mat := make_emissive_mat(Color("#d94c42"), Color("#ee5a44"), 1.00)
	var cyan_mat := make_emissive_mat(Color("#5ad8d8"), Color("#44cad0"), 0.92)
	var cap_mat := PixelArtFactory.get_metal_material()

	var total := maxi(3, count)
	for i in range(1, total + 1):
		var t := float(i) / float(total + 1)
		var p := a.lerp(b, t) - Vector3(0.0, sin(t * PI) * sag + 0.16, 0.0)
		var lmat := amber_mat if (i % 3 == 1) else (coral_mat if (i % 3 == 2) else cyan_mat)
		add_cyl(root, "L_%d" % i, 0.095, 0.24, p, Vector3.ZERO, lmat, 8, false)
		add_cyl(root, "TC_%d" % i, 0.065, 0.03, p + Vector3(0.0, 0.13, 0.0), Vector3.ZERO, cap_mat, 8, false)
		add_cyl(root, "BC_%d" % i, 0.065, 0.03, p - Vector3(0.0, 0.13, 0.0), Vector3.ZERO, cap_mat, 8, false)
	return root


static func spawn_curb_clutter_cluster(parent: Node, cluster_name: String, pos: Vector3, variant: int = 0) -> Node3D:
	## Curbside oil drums, trash bags, and stacked shipping pallets at Z <= -2.45.
	var root := Node3D.new()
	root.name = cluster_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var drum_rust := make_matte_mat(Color("#54382c"), 0.72, 0.45)
	var drum_teal := make_matte_mat(Color("#25424a"), 0.68, 0.45)
	var bag_mat := make_matte_mat(Color("#12171f"), 0.36, 0.08)
	var wood_mat := PixelArtFactory.get_crate_material()

	match variant % 3:
		0:
			# Twin oil drums + glossy trash bags
			add_cyl(root, "OilDrumA", 0.28, 0.88, Vector3(-0.32, 0.44, 0.0), Vector3.ZERO, drum_rust, 10, false)
			add_cyl(root, "OilDrumB", 0.28, 0.88, Vector3(0.28, 0.44, -0.10), Vector3.ZERO, drum_teal, 10, false)
			add_box(root, "TrashBagA", Vector3(0.42, 0.34, 0.34), Vector3(0.76, 0.17, 0.06), bag_mat, false)
			add_box(root, "TrashBagB", Vector3(0.32, 0.26, 0.28), Vector3(1.06, 0.13, -0.02), bag_mat, false)
		1:
			# Stacked wooden shipping pallets + strapped crate
			for pi in range(3):
				var py := 0.06 + float(pi) * 0.13
				var pbox := add_box(root, "Pallet_%d" % pi, Vector3(1.18, 0.11, 0.78), Vector3(0.0, py, 0.0), wood_mat, false)
				pbox.rotation_degrees.y = float(pi - 1) * 4.5
			add_box(root, "PalletCrate", Vector3(0.62, 0.52, 0.52), Vector3(-0.14, 0.68, -0.04), make_matte_mat(Color("#323d48"), 0.70, 0.35), false)
		_:
			# Single tilted drum + pallet + trash pile
			add_cyl(root, "OilDrumC", 0.28, 0.88, Vector3(-0.20, 0.44, -0.06), Vector3.ZERO, drum_teal, 10, false)
			var pallet := add_box(root, "LeaningPallet", Vector3(1.05, 0.10, 0.72), Vector3(0.48, 0.46, -0.16), wood_mat, false)
			pallet.rotation_degrees = Vector3(72.0, 8.0, 0.0)
			add_box(root, "TrashBagC", Vector3(0.44, 0.32, 0.36), Vector3(-0.68, 0.16, 0.06), bag_mat, false)
	return root


static func spawn_curb_puddle(parent: Node, puddle_name: String, pos: Vector3, size_xz: Vector2, tint: Color = Color("#203444")) -> MeshInstance3D:
	## Low-roughness reflective wet curb puddle catching overhead stall and sign lights.
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.42)
	mat.roughness = 0.04
	mat.metallic = 0.62
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX

	var mi := MeshInstance3D.new()
	mi.name = puddle_name
	var pm := PlaneMesh.new()
	pm.size = size_xz
	mi.mesh = pm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("d07_decorative_props")
	parent.add_child(mi)
	return mi


static func spawn_road_hazard_beacon(
	parent: Node,
	beacon_name: String,
	pos: Vector3,
	amber_mats: Array[StandardMaterial3D],
	with_light: bool = true
) -> Node3D:
	## Flashing amber road-hazard flare / highway warning beacon strictly at Z <= -2.42.
	var root := Node3D.new()
	root.name = beacon_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var base_mat := make_matte_mat(Color("#1a1f26"), 0.85, 0.25)
	var stripe_mat := make_matte_mat(Color("#b86b24"), 0.65, 0.15)
	var lens_mat := make_emissive_mat(Color("#ffba52"), Color("#ff7e24"), 1.65)
	amber_mats.append(lens_mat)

	add_box(root, "BeaconBase", Vector3(0.44, 0.10, 0.44), Vector3(0.0, 0.05, 0.0), base_mat, false)
	add_cyl(root, "BeaconBody", 0.11, 0.46, Vector3(0.0, 0.32, 0.0), Vector3.ZERO, stripe_mat, 8, false)
	add_cyl(root, "BeaconLens", 0.10, 0.18, Vector3(0.0, 0.62, 0.0), Vector3.ZERO, lens_mat, 8, false)
	add_cyl(root, "BeaconCap", 0.11, 0.04, Vector3(0.0, 0.72, 0.0), Vector3.ZERO, base_mat, 8, false)

	if with_light:
		var bl := OmniLight3D.new()
		bl.light_color = Color("#ff8c2e")
		bl.light_energy = 1.15
		bl.omni_range = 4.6
		bl.light_volumetric_fog_energy = 0.08
		bl.shadow_enabled = false
		bl.position = Vector3(0.0, 0.78, 0.22)
		root.add_child(bl)
	return root


static func spawn_syndicate_supply_cases(parent: Node, group_name: String, pos: Vector3, yaw_deg: float = 0.0) -> Node3D:
	## Scattered Syndicate tactical ordnance/supply cases from the ambushed convoy.
	var root := Node3D.new()
	root.name = group_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var case_mat := make_matte_mat(Color("#2a343f"), 0.58, 0.48)
	var trim_mat := make_matte_mat(Color("#8c5e28"), 0.68, 0.25)
	var latch_mat := PixelArtFactory.get_metal_material()

	add_box(root, "CaseMain", Vector3(1.05, 0.46, 0.56), Vector3(0.0, 0.23, 0.0), case_mat, false)
	add_box(root, "CaseStripe", Vector3(0.92, 0.08, 0.58), Vector3(0.0, 0.28, 0.0), trim_mat, false)
	add_box(root, "CaseLatchL", Vector3(0.08, 0.14, 0.60), Vector3(-0.32, 0.34, 0.0), latch_mat, false)
	add_box(root, "CaseLatchR", Vector3(0.08, 0.14, 0.60), Vector3(0.32, 0.34, 0.0), latch_mat, false)

	var top_case := add_box(root, "CaseTop", Vector3(0.68, 0.34, 0.44), Vector3(-0.12, 0.63, -0.02), case_mat, false)
	top_case.rotation_degrees.y = 14.0
	var fallen := add_box(root, "CaseFallen", Vector3(0.76, 0.32, 0.44), Vector3(0.82, 0.18, 0.06), case_mat, false)
	fallen.rotation_degrees = Vector3(12.0, -24.0, -18.0)
	return root


static func spawn_tilted_highway_gantry_sign(parent: Node, pos: Vector3) -> Node3D:
	## Tilted highway overhead directional gantry sign: "EXIT 07 // LAZARUS GRID"
	## Uses 168x32 pixel buffer so all 23 characters fit crisply with ZERO clipping.
	var root := Node3D.new()
	root.name = "Sign_HighwayGantryExit07"
	root.position = pos
	root.add_to_group("d07_neon_signs")
	root.add_to_group("d07_decorative_props")
	root.set_meta("sign_size", Vector2(6.4, 1.24))
	root.set_meta("sign_text", "EXIT 07 // LAZARUS GRID")
	parent.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	# Left intact vertical steel truss post & right sheared stub
	add_cyl(root, "GantryPostL", 0.14, 5.4, Vector3(-3.35, -2.25, -0.18), Vector3.ZERO, metal_mat, 8, false)
	add_cyl(root, "GantryPostR", 0.14, 4.6, Vector3(3.35, -2.55, -0.18), Vector3(0.0, 0.0, 9.0), metal_mat, 8, false)

	var tilt_pivot := Node3D.new()
	tilt_pivot.name = "TiltedSignPivot"
	tilt_pivot.rotation_degrees = Vector3(0.0, 0.0, -7.2)
	root.add_child(tilt_pivot)

	add_box(tilt_pivot, "GantryTrussBar", Vector3(7.1, 0.18, 0.18), Vector3(0.0, 0.68, -0.10), metal_mat, false)
	add_box(tilt_pivot, "GantryTrussLow", Vector3(7.1, 0.14, 0.14), Vector3(0.0, -0.68, -0.10), metal_mat, false)
	add_box(tilt_pivot, "SignCabinet", Vector3(6.56, 1.38, 0.14), Vector3.ZERO, metal_mat, false)

	var qm := QuadMesh.new()
	qm.size = Vector2(6.40, 1.24)
	var face := MeshInstance3D.new()
	face.name = "SignFace"
	face.mesh = qm
	face.material_override = PixelArtFactory.create_weathered_sign_material(
		"EXIT 07 // LAZARUS GRID",
		Color("#7ef0c4"),
		Color("#0c2420"),
		168,
		32,
		0.72
	)
	face.position = Vector3(0.0, 0.0, 0.08)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tilt_pivot.add_child(face)
	return root


static func spawn_capacitor_bank(
	parent: Node,
	bank_name: String,
	pos: Vector3,
	arc_mats: Array[StandardMaterial3D]
) -> Node3D:
	## Humming high-voltage substation capacitor bank rack strictly behind fence (Z <= -3.2).
	var root := Node3D.new()
	root.name = bank_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var frame_mat := PixelArtFactory.get_metal_material()
	var tank_mat := make_matte_mat(Color("#222d38"), 0.56, 0.55)
	var copper_mat := make_matte_mat(Color("#8c5c36"), 0.42, 0.78)
	var glow_mat := make_emissive_mat(Color("#7cf7ff"), Color("#38e4ff"), 1.35)
	arc_mats.append(glow_mat)

	add_box(root, "CapPlinth", Vector3(2.8, 0.24, 1.1), Vector3(0.0, 0.12, 0.0), PixelArtFactory.get_concrete_material(), false)
	add_box(root, "CapRackFrame", Vector3(2.6, 2.2, 0.92), Vector3(0.0, 1.34, 0.0), frame_mat, false)

	for ci in range(4):
		var cx := -0.90 + float(ci) * 0.60
		add_cyl(root, "CapCell_%d" % ci, 0.19, 1.65, Vector3(cx, 1.28, 0.10), Vector3.ZERO, tank_mat, 10, false)
		add_cyl(root, "CapBus_%d" % ci, 0.045, 0.42, Vector3(cx, 2.28, 0.10), Vector3.ZERO, copper_mat, 8, false)
	add_box(root, "CapStatusBar", Vector3(2.15, 0.08, 0.06), Vector3(0.0, 2.10, 0.48), glow_mat, false)
	add_box(root, "CapCopperRail", Vector3(2.45, 0.06, 0.08), Vector3(0.0, 2.48, 0.10), copper_mat, false)
	return root


static func spawn_substation_floor_conduits(parent: Node, transformer_xs: Array) -> void:
	## Bundled armored floor power conduits running along Z = -2.65..-3.90 into each transformer.
	var root := Node3D.new()
	root.name = "SubstationFloorConduits"
	root.position = Vector3(224.0, 0.0, -2.88)
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var conduit_mat := make_matte_mat(Color("#151c24"), 0.62, 0.55)
	var tray_mat := PixelArtFactory.get_metal_material()
	var cyan_strip := make_emissive_mat(Color("#48d4eb"), Color("#22b8dc"), 0.92)

	# Lateral armored cable tray spine along rear sidewalk behind fence (Z = -2.88)
	add_box(root, "ConduitSpineTray", Vector3(48.0, 0.10, 0.48), Vector3(0.0, 0.19, 0.0), tray_mat, false)
	for bi in range(3):
		var bz := 0.12 - float(bi) * 0.12
		add_cyl(root, "SpineCable_%d" % bi, 0.042, 48.0, Vector3(0.0, 0.25, bz), Vector3(0.0, 0.0, 90.0), conduit_mat, 8, false)
	add_box(root, "SpineCyanTrace", Vector3(47.4, 0.03, 0.04), Vector3(0.0, 0.26, 0.23), cyan_strip, false)

	# Branch bundles feeding directly back into each transformer plinth
	for tx_v in transformer_xs:
		var tx: float = float(tx_v)
		var local_x: float = tx - 224.0
		add_box(root, "BranchTray_%d" % int(tx), Vector3(0.68, 0.09, 1.15), Vector3(local_x, 0.18, -0.57), tray_mat, false)
		for bx_off: float in [-0.18, 0.0, 0.18]:
			add_cyl(root, "BranchPipe_%d_%d" % [int(tx), int(bx_off * 100)], 0.044, 1.15, Vector3(local_x + bx_off, 0.24, -0.57), Vector3(90.0, 0.0, 0.0), conduit_mat, 8, false)


static func create_hv_arc_sparks(parent: Node, pos: Vector3) -> GPUParticles3D:
	## Crackling cyan electrical arc sparks near transformer upper insulators.
	var sparks := GPUParticles3D.new()
	sparks.name = "HVArcSparks_%d" % int(pos.x)
	sparks.position = pos
	sparks.amount = 18
	sparks.lifetime = 0.48
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.visibility_aabb = AABB(Vector3(-2.5, -1.5, -2.0), Vector3(5.0, 3.5, 4.0))
	var is_headless := (DisplayServer.get_name() == "headless")
	sparks.emitting = not is_headless
	sparks.visible = not is_headless

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(1.55, 0.15, 0.12)
	proc.direction = Vector3(0.0, 0.45, 0.15)
	proc.spread = 85.0
	proc.initial_velocity_min = 1.4
	proc.initial_velocity_max = 3.2
	proc.gravity = Vector3(0.0, -4.8, 0.0)
	proc.scale_min = 0.55
	proc.scale_max = 1.15

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = VfxFactory.get_soft_spark_texture()
	mat.albedo_color = Color(0.55, 0.94, 1.0, 1.0)
	mat.emission_enabled = true
	mat.emission = Color("#48ecff")
	mat.emission_energy_multiplier = 2.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	quad.material = mat
	sparks.process_material = proc
	sparks.draw_pass_1 = quad
	parent.add_child(sparks)
	return sparks


# ==============================================================================
# PART 3: FOREGROUND PARALLAX SILHOUETTES & ATMOSPHERIC MOTION
# ==============================================================================

static func build_foreground_parallax_framing(parent: Node) -> void:
	## Sparse, dark matte steel foreground silhouettes at Z = +4.90..+5.35 (ZERO collision).
	## Low highway guardrail along the bottom frame edge & sparse overhead girder lips
	## passing smoothly in parallax without ever blocking the player, enemies, or telegraphs.
	var fg_root := Node3D.new()
	fg_root.name = "D07ForegroundParallax"
	fg_root.add_to_group("d07_fg_parallax")
	parent.add_child(fg_root)

	var silhouette_mat := StandardMaterial3D.new()
	silhouette_mat.albedo_color = Color(0.045, 0.058, 0.078, 0.88)
	silhouette_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	silhouette_mat.roughness = 0.92
	silhouette_mat.metallic = 0.25

	# 1. Low-profile foreground overpass guardrail along bottom edge of viewport (Y = -0.35..+0.28, Z = +4.95)
	var rail := add_box(fg_root, "FgGuardRailBar", Vector3(276.0, 0.14, 0.10), Vector3(120.0, 0.16, 4.95), silhouette_mat, false)
	rail.add_to_group("d07_fg_parallax")
	var px := -12.0
	var pi := 0
	while px <= 252.0:
		var post := add_box(fg_root, "FgGuardPost_%d" % pi, Vector3(0.14, 0.92, 0.14), Vector3(px, -0.14, 4.98), silhouette_mat, false)
		post.add_to_group("d07_fg_parallax")
		px += 9.5
		pi += 1

	# 2. Sparse overhead foreground steel girder brackets passing high across top edge (Y = +4.48, Z = +5.20)
	for gx: float in [10.0, 48.0, 92.0, 138.0, 182.0, 224.0]:
		var girder := add_box(fg_root, "FgOverheadGirder_%d" % int(gx), Vector3(7.5, 0.44, 0.28), Vector3(gx, 4.52, 5.20), silhouette_mat, false)
		girder.add_to_group("d07_fg_parallax")
		var flange := add_box(fg_root, "FgOverheadFlange_%d" % int(gx), Vector3(7.7, 0.08, 0.42), Vector3(gx, 4.30, 5.20), silhouette_mat, false)
		flange.add_to_group("d07_fg_parallax")


static func spawn_drifting_mist_band(parent: Node, mist_name: String, pos: Vector3, span_x: float, tint: Color) -> GPUParticles3D:
	## Subtle drifting neon-lit atmospheric mist wisps floating across the slums/highway.
	var mist := GPUParticles3D.new()
	mist.name = mist_name
	mist.position = pos
	mist.amount = 14
	mist.lifetime = 5.4
	mist.preprocess = 3.2
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.visibility_aabb = AABB(Vector3(-span_x * 0.6, -2.0, -3.0), Vector3(span_x * 1.2, 6.0, 6.0))
	var is_headless := (DisplayServer.get_name() == "headless")
	mist.emitting = not is_headless
	mist.visible = not is_headless

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(span_x * 0.5, 0.85, 0.65)
	proc.direction = Vector3(-1.0, 0.06, 0.0)
	proc.spread = 8.0
	proc.initial_velocity_min = 0.35
	proc.initial_velocity_max = 0.72
	proc.gravity = Vector3(0.0, 0.04, 0.0)
	proc.scale_min = 1.15
	proc.scale_max = 2.05

	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.72, 1.0])
	g.colors = PackedColorArray([
		Color(tint.r, tint.g, tint.b, 0.0),
		Color(tint.r, tint.g, tint.b, 0.11),
		Color(tint.r, tint.g, tint.b, 0.08),
		Color(tint.r, tint.g, tint.b, 0.0),
	])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	proc.color_ramp = gt

	var quad := QuadMesh.new()
	quad.size = Vector2(2.6, 1.55)
	quad.material = VfxFactory.get_soft_smoke_material(Color.WHITE)
	mist.process_material = proc
	mist.draw_pass_1 = quad
	parent.add_child(mist)
	return mist


static func spawn_highway_ash_embers(parent: Node, node_name: String, pos: Vector3, span_x: float) -> GPUParticles3D:
	## Drifting warm ash & glowing ember specks floating in the highway sodium floodlight beams.
	var embers := GPUParticles3D.new()
	embers.name = node_name
	embers.position = pos
	embers.amount = 34
	embers.lifetime = 3.6
	embers.preprocess = 2.0
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	embers.visibility_aabb = AABB(Vector3(-span_x * 0.6, -3.5, -3.5), Vector3(span_x * 1.2, 8.0, 7.0))
	var is_headless := (DisplayServer.get_name() == "headless")
	embers.emitting = not is_headless
	embers.visible = not is_headless

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(span_x * 0.5, 1.8, 1.1)
	proc.direction = Vector3(-0.75, 0.42, 0.0)
	proc.spread = 28.0
	proc.initial_velocity_min = 0.55
	proc.initial_velocity_max = 1.35
	proc.gravity = Vector3(-0.15, 0.08, 0.0)
	proc.scale_min = 0.55
	proc.scale_max = 1.20

	var quad := QuadMesh.new()
	quad.size = Vector2(0.065, 0.065)
	quad.material = VfxFactory.get_soft_spark_material()
	embers.process_material = proc
	embers.draw_pass_1 = quad
	parent.add_child(embers)
	return embers
