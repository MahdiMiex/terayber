class_name SkylineBackdropBuilder
extends RefCounted

## Reusable high-detail Phase 6A cyberpunk megacity backdrop & transit builder for both
## Sector 04 (DistrictBuilder) and District 07 (District07Builder).
##
## Strictly operates in background depth layers (Z <= -18.0) with zero foreground overlap:
##   - Steel Truss Elevated Viaduct + Articulated 4-Car Cyber-Metro Trains (Z ~ -20.4)
##   - Layer 3 Stepped Architectural Megastructures + Vertical Holographic Billboards (Z = -23.0 .. -36.0)
##   - Translucent Atmospheric Mist Bands separating Layer 3 & Layer 4 (Z = -39.2 .. -41.6)
##   - Layer 4 Colossal Hazy Silhouette Arcologies, Cranes, Smokestacks & Spire Beacons (Z = -44.0 .. -68.0)

const HOLO_BILLBOARD_SHADER := preload("res://shaders/holo_billboard.gdshader")
const MIST_BAND_SHADER := preload("res://shaders/skyline_mist_band.gdshader")
const TRAIN_HALF_LEN: float = 28.0       # Full 4-car articulated train (~23.3m hull + forward headlight beam) half-extent
const CAMERA_SAFE_MARGIN: float = 55.0   # Never snap/teleport/toggle train while any part is within ±55m of camera X
const BEACON_CULL_DIST_X: float = 65.0   # Distance-cull off-screen aviation beacon pulses

static var _billboard_tex_cache: Dictionary = {}

# Compact 5x7 pixel font subset for crisp vertical holographic billboard typography
const _FONT_5X7: Dictionary = {
	"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
	"B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
	"C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"],
	"D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
	"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
	"F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
	"G": ["01111", "10000", "10000", "10111", "10001", "10001", "01110"],
	"H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
	"I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
	"J": ["00111", "00010", "00010", "00010", "10010", "10010", "01100"],
	"K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
	"L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
	"M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
	"N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
	"O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
	"P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
	"Q": ["01110", "10001", "10001", "10001", "10101", "10010", "01101"],
	"R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
	"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
	"T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
	"U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
	"V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
	"W": ["10001", "10001", "10001", "10101", "10101", "11011", "10001"],
	"X": ["10001", "10001", "01010", "00100", "01010", "10001", "10001"],
	"Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
	"Z": ["11111", "00001", "00010", "00100", "01000", "10000", "11111"],
	"0": ["01110", "10011", "10101", "10101", "11001", "10001", "01110"],
	"1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
	"2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
	"3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
	"4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
	"5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
	"6": ["01110", "10000", "11110", "10001", "10001", "10001", "01110"],
	"7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
	"8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
	"9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
	"-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
}

var _beacon_entries: Array[Dictionary] = []
var _metro_trains: Array[Dictionary] = []
var _fx_time: float = 0.0

var _mat_dark_steel: StandardMaterial3D
var _mat_truss_steel: StandardMaterial3D
var _mat_far_truss: StandardMaterial3D
var _mat_pier_concrete: StandardMaterial3D
var _mat_eave_metal: StandardMaterial3D
var _mat_accent_amber: StandardMaterial3D
var _mat_accent_teal: StandardMaterial3D
var _mat_accent_crimson: StandardMaterial3D


func _init() -> void:
	_mat_dark_steel = StandardMaterial3D.new()
	_mat_dark_steel.albedo_color = Color("#131e2c")
	_mat_dark_steel.roughness = 0.78
	_mat_dark_steel.metallic = 0.48

	_mat_truss_steel = StandardMaterial3D.new()
	_mat_truss_steel.albedo_color = Color("#1c2938")
	_mat_truss_steel.roughness = 0.68
	_mat_truss_steel.metallic = 0.56

	_mat_far_truss = StandardMaterial3D.new()
	_mat_far_truss.albedo_color = Color("#0f1c2b")
	_mat_far_truss.roughness = 0.90
	_mat_far_truss.metallic = 0.25

	_mat_pier_concrete = StandardMaterial3D.new()
	_mat_pier_concrete.albedo_color = Color("#24303e")
	_mat_pier_concrete.roughness = 0.88
	_mat_pier_concrete.metallic = 0.06

	_mat_eave_metal = StandardMaterial3D.new()
	_mat_eave_metal.albedo_color = Color("#1a2b38")
	_mat_eave_metal.roughness = 0.64
	_mat_eave_metal.metallic = 0.42

	_mat_accent_amber = _make_emissive_mat(Color("#c98640"), Color("#d98b3a"), 0.72)
	_mat_accent_teal = _make_emissive_mat(Color("#369ca3"), Color("#42bac2"), 0.68)
	_mat_accent_crimson = _make_emissive_mat(Color("#b03644"), Color("#cc3d4c"), 0.72)


func clear() -> void:
	_beacon_entries.clear()
	_metro_trains.clear()
	_fx_time = 0.0


func get_metro_trains() -> Array[Dictionary]:
	return _metro_trains


func update_fx(delta: float, camera_x: float = NAN) -> void:
	_fx_time += delta

	var cam_x := camera_x
	if is_nan(cam_x) and not _metro_trains.is_empty():
		cam_x = _resolve_camera_x(_metro_trains[0]["node"] as Node3D)
	var has_cam := not is_nan(cam_x)

	# Slowly blinking red aviation warning beacons on tall spire tips (distance-culled > 65m X)
	for entry in _beacon_entries:
		var mat := entry["mat"] as StandardMaterial3D
		if mat == null:
			continue
		if has_cam:
			var bx: float
			if entry.has("world_x"):
				bx = float(entry["world_x"])
			else:
				var bnode := entry.get("node", null) as Node3D
				if bnode != null and is_instance_valid(bnode) and bnode.is_inside_tree():
					bx = bnode.global_position.x
					entry["world_x"] = bx
				else:
					bx = cam_x
			if absf(bx - cam_x) > BEACON_CULL_DIST_X:
				continue
		var phase: float = float(entry["phase"])
		var freq: float = float(entry["freq"])
		var wave := sin(_fx_time * freq + phase)
		var pulse := pow(maxf(0.0, wave), 3.0)
		mat.emission_energy_multiplier = 0.28 + 1.55 * pulse

	# Continuous full-map run + off-screen cooldown headway for articulated 4-car metro trains
	for item in _metro_trains:
		var node := item["node"] as Node3D
		if not is_instance_valid(node):
			continue
		var dir_x: float = float(item["dir"])
		var spd: float = float(item["speed"])
		var start_x: float = float(item["start_x"])
		var end_x: float = float(item["end_x"])
		var half_len: float = float(item.get("half_len", TRAIN_HALF_LEN))
		var park_x: float = start_x if dir_x > 0.0 else end_x
		var rumble := item.get("rumble", null) as AudioStreamPlayer3D

		if str(item["state"]) == "cooldown":
			var cd_left: float = maxf(0.0, float(item["cooldown_left"]) - delta)
			item["cooldown_left"] = cd_left
			node.visible = false
			node.position.x = park_x
			if rumble != null and rumble.playing:
				rumble.stop()
			if cd_left <= 0.0:
				# Never unhide/dispatch while any part of the 4-car train would be within ±55m of camera X
				if _is_train_near_camera(park_x, half_len, cam_x):
					continue
				node.position.x = park_x
				node.visible = true
				item["state"] = "running"
				if rumble != null and DisplayServer.get_name() != "headless" and not rumble.playing:
					rumble.play()
		else:
			node.visible = true
			node.position.x += spd * delta
			var reached_end := (dir_x > 0.0 and node.position.x >= end_x) or (dir_x < 0.0 and node.position.x <= start_x)
			if reached_end:
				# Never snap, hide, or teleport while any part of the 4-car train is within ±55m of camera X
				if _is_train_near_camera(node.position.x, half_len, cam_x):
					continue
				node.visible = false
				node.position.x = park_x
				if rumble != null and rumble.playing:
					rumble.stop()
				var cd_min: float = float(item.get("cooldown_min", 11.0))
				var cd_max: float = float(item.get("cooldown_max", 13.5))
				item["cooldown_left"] = randf_range(cd_min, cd_max) if cd_max > cd_min else cd_min
				item["state"] = "cooldown"


func _resolve_camera_x(ref_node: Node3D) -> float:
	if not is_instance_valid(ref_node) or not ref_node.is_inside_tree():
		return NAN
	var vp := ref_node.get_viewport()
	if vp != null:
		var cam := vp.get_camera_3d()
		if cam != null:
			return cam.global_position.x
	var tree := ref_node.get_tree()
	if tree != null:
		var pl := tree.get_first_node_in_group("player") as Node3D
		if pl != null:
			return pl.global_position.x
	return NAN


func _is_train_near_camera(train_x: float, half_len: float, cam_x: float) -> bool:
	if is_nan(cam_x):
		return false
	return absf(train_x - cam_x) <= (CAMERA_SAFE_MARGIN + half_len)


# ==============================================================================
# PART 1: HIGH-DETAIL SKYLINE LAYERS 3 & 4 (Z = -22 .. -68)
# ==============================================================================

func build_skyline_layers(parent: Node3D, opts: Dictionary = {}) -> Node3D:
	var x_min: float = float(opts.get("x_min", -36.0))
	var x_max: float = float(opts.get("x_max", 272.0))
	var haze_col: Color = opts.get("haze_color", Color("#16283c"))
	var mist_col: Color = opts.get("mist_color", Color("#1b3147"))
	var seed_offset: int = int(opts.get("seed_offset", 0))
	var include_smoke: bool = bool(opts.get("include_smoke", true))

	var root := Node3D.new()
	root.name = "CyberMegacitySkyline"
	root.add_to_group("skyline_megastructures")
	parent.add_child(root)

	# --- LAYER 3A (Z = -23.4 .. -28.0): Stepped Mid-Skyline Megastructures + Vertical Holo Billboards ---
	var layer3a := Node3D.new()
	layer3a.name = "SkylineLayer3A"
	root.add_child(layer3a)
	_build_layer3_row(layer3a, x_min, x_max, -23.8, -26.8, 15.0, 25.0, seed_offset, haze_col, true)

	# --- LAYER 3B (Z = -31.0 .. -36.5): Taller Stepped Megablocks, Cranes & Cantilevered Decks ---
	var layer3b := Node3D.new()
	layer3b.name = "SkylineLayer3B"
	root.add_child(layer3b)
	_build_layer3_row(layer3b, x_min - 4.0, x_max + 8.0, -31.4, -35.8, 22.0, 34.0, seed_offset + 17, haze_col, true)

	# --- ATMOSPHERIC MIST BANDS BETWEEN LAYER 3 AND LAYER 4 (Z = -39.2 & -41.4) ---
	_build_mist_separation_bands(root, x_min - 18.0, x_max + 24.0, mist_col)

	# --- LAYER 4A (Z = -44.5 .. -54.0): Colossal Hazy Silhouette Arcologies & Refineries ---
	var layer4a := Node3D.new()
	layer4a.name = "SkylineLayer4A"
	root.add_child(layer4a)
	_build_layer4_row(layer4a, x_min - 8.0, x_max + 16.0, -45.0, -53.5, 29.0, 44.0, seed_offset + 41, include_smoke)

	# --- LAYER 4B (Z = -58.0 .. -68.0): Deep Horizon Mega-Spire Silhouettes ---
	var layer4b := Node3D.new()
	layer4b.name = "SkylineLayer4B"
	root.add_child(layer4b)
	_build_layer4_row(layer4b, x_min - 14.0, x_max + 22.0, -58.5, -67.5, 36.0, 54.0, seed_offset + 83, false)

	return root


func _build_layer3_row(
	parent: Node3D,
	x_min: float,
	x_max: float,
	z_front_near: float,
	z_front_far: float,
	h_min: float,
	h_max: float,
	seed_offset: int,
	haze_col: Color,
	allow_billboards: bool
) -> void:
	var cursor := x_min
	var idx := 0
	var billboard_specs := [
		{"title": "SYNTH", "sub": "04", "col": Color("#48e2dc"), "bg": Color("#091922"), "emblem": 0},
		{"title": "NEXUS", "sub": "99", "col": Color("#ffaa4c"), "bg": Color("#1c1209"), "emblem": 1},
		{"title": "KINETIC", "sub": "07", "col": Color("#e04c5c"), "bg": Color("#1b0c12"), "emblem": 2},
		{"title": "LAZARUS", "sub": "X2", "col": Color("#38c4cc"), "bg": Color("#0a1820"), "emblem": 3},
		{"title": "ORBIT", "sub": "24", "col": Color("#f09c44"), "bg": Color("#19110a"), "emblem": 0},
		{"title": "SPIRE", "sub": "A3", "col": Color("#d44a62"), "bg": Color("#190d14"), "emblem": 1},
	]

	while cursor < x_max:
		var s := idx + seed_offset
		var arch_kind := posmod(s * 3 + idx, 5)
		var w := 9.2 + float(posmod(s * 29, 5)) * 1.45
		var h := lerpf(h_min, h_max, float(posmod(s * 43, 11)) / 10.0)
		var d := 5.8 + float(posmod(s * 17, 4)) * 0.95
		var front_z := lerpf(z_front_near, z_front_far, float(posmod(s * 19, 5)) / 4.0)
		var cz := front_z - d * 0.5
		var cx := cursor + w * 0.5
		var base_y := -1.8
		var tower_mat := PixelArtFactory.get_skyline_tower_variant(s, front_z)

		var tower := Node3D.new()
		tower.name = "Layer3Tower_%d_%d" % [int(absf(z_front_near)), idx]
		tower.position = Vector3(cx, base_y, cz)
		parent.add_child(tower)

		var top_y := h
		if arch_kind == 0:
			# Stepped Setback Corporate Tower + Diagonal Structural Buttresses + Spire Beacon
			var p_h := h * 0.44
			var m_h := h * 0.34
			var u_h := h * 0.22
			_box(tower, "Podium", Vector3(w, p_h, d), Vector3(0.0, p_h * 0.5, 0.0), tower_mat)
			_box(tower, "PodiumLedge", Vector3(w + 0.55, 0.36, d + 0.45), Vector3(0.0, p_h + 0.14, 0.0), _mat_dark_steel)
			_box(tower, "MidShaft", Vector3(w * 0.78, m_h, d * 0.84), Vector3(-w * 0.04, p_h + m_h * 0.5, 0.0), tower_mat)
			_box(tower, "MidLedge", Vector3(w * 0.82, 0.32, d * 0.88), Vector3(-w * 0.04, p_h + m_h + 0.12, 0.0), _mat_truss_steel)
			_box(tower, "UpperSetback", Vector3(w * 0.54, u_h, d * 0.64), Vector3(-w * 0.06, p_h + m_h + u_h * 0.5, 0.0), tower_mat)
			# Diagonal base structural buttresses flanking tower shoulders
			for bside: float in [-1.0, 1.0]:
				_brace_beam(tower, "Buttress_%d" % int(bside), Vector3(bside * (w * 0.52), 0.6, d * 0.38), Vector3(bside * (w * 0.39), p_h + 0.2, d * 0.38), 0.42, _mat_truss_steel)
			_add_rooftop_hvac_cluster(tower, Vector3(w * 0.14, p_h + m_h + 0.32, 0.0), w * 0.26, _mat_dark_steel)
			_add_spire_with_beacon(tower, Vector3(-w * 0.06, h, 0.0), 5.6 + float(posmod(s, 4)) * 1.1, _mat_truss_steel, s)
			# Subtle recessed vertical architectural accent fin on front facade
			var fin_mat := _mat_accent_teal if (s % 2 == 0) else _mat_accent_amber
			_box(tower, "VertLightShaft", Vector3(0.16, m_h * 0.86, 0.10), Vector3(w * 0.32, p_h + m_h * 0.5, d * 0.42 + 0.04), fin_mat)

		elif arch_kind == 1:
			# Cantilevered Cyber-Hub Tower with Overhanging Sky-Deck & Support Struts
			var core_w := w * 0.72
			var lower_h := h * 0.60
			var deck_h := h * 0.22
			var crown_h := h * 0.18
			_box(tower, "CoreLower", Vector3(core_w, lower_h, d * 0.85), Vector3(-w * 0.08, lower_h * 0.5, 0.0), tower_mat)
			_box(tower, "CantileverDeck", Vector3(w * 1.12, deck_h, d * 0.94), Vector3(w * 0.10, lower_h + deck_h * 0.5, 0.0), tower_mat)
			_box(tower, "CantileverLipB", Vector3(w * 1.16, 0.42, d * 0.98), Vector3(w * 0.10, lower_h + 0.16, 0.0), _mat_dark_steel)
			_box(tower, "CantileverLipT", Vector3(w * 1.16, 0.34, d * 0.98), Vector3(w * 0.10, lower_h + deck_h + 0.12, 0.0), _mat_truss_steel)
			# Angled structural struts bracing the overhanging cantilever
			for sz_off: float in [-d * 0.32, d * 0.32]:
				_brace_beam(tower, "CantStrut_%d" % int(sz_off * 10), Vector3(core_w * 0.38, lower_h - 3.8, sz_off), Vector3(w * 0.56, lower_h + 0.1, sz_off), 0.34, _mat_truss_steel)
			_box(tower, "CrownPent", Vector3(w * 0.56, crown_h, d * 0.62), Vector3(0.0, lower_h + deck_h + crown_h * 0.5, 0.0), tower_mat)
			_add_rooftop_hvac_cluster(tower, Vector3(-w * 0.22, lower_h + deck_h + 0.32, 0.0), w * 0.28, _mat_dark_steel)
			_add_spire_with_beacon(tower, Vector3(w * 0.12, h, 0.0), 4.8 + float(posmod(s, 3)) * 1.2, _mat_truss_steel, s)

		elif arch_kind == 2:
			# Brutalist Industrial Tower + Rooftop Construction Tower Crane Silhouette
			var b_h := h * 0.56
			var t_h := h * 0.44
			_box(tower, "BrutBase", Vector3(w * 1.04, b_h, d), Vector3(0.0, b_h * 0.5, 0.0), tower_mat)
			_box(tower, "BrutUpper", Vector3(w * 0.70, t_h, d * 0.80), Vector3(-w * 0.14, b_h + t_h * 0.5, 0.0), tower_mat)
			# Heavy external structural corner ribs
			for rx: float in [-w * 0.48, w * 0.48]:
				_box(tower, "Rib_%d" % int(rx * 10), Vector3(0.48, b_h + 0.4, d * 0.96), Vector3(rx, b_h * 0.5, 0.0), _mat_dark_steel)
			# Industrial rooftop crane on the upper setback
			var crane_dir := 1.0 if (s % 2 == 0) else -1.0
			_add_industrial_crane(tower, Vector3(w * 0.24, b_h, 0.0), 7.8, 9.6, crane_dir, _mat_truss_steel, s)
			_add_rooftop_hvac_cluster(tower, Vector3(-w * 0.14, h, 0.0), w * 0.46, _mat_dark_steel)

		elif arch_kind == 3:
			# Twin-Shaft Stepped Megablock linked by Elevated Structural Skybridge
			var pod_h := h * 0.34
			var sh_h := h * 0.66
			var sh_w := w * 0.36
			_box(tower, "TwinPod", Vector3(w * 1.02, pod_h, d), Vector3(0.0, pod_h * 0.5, 0.0), tower_mat)
			_box(tower, "TwinPodCap", Vector3(w * 1.06, 0.35, d + 0.3), Vector3(0.0, pod_h + 0.15, 0.0), _mat_dark_steel)
			for side_d: float in [-1.0, 1.0]:
				var sx: float = side_d * w * 0.29
				var s_h := sh_h * (1.0 if side_d < 0.0 else 0.86)
				_box(tower, "TwinShaft_%d" % int(side_d), Vector3(sh_w, s_h, d * 0.78), Vector3(sx, pod_h + s_h * 0.5, 0.0), tower_mat)
				_box(tower, "TwinCrown_%d" % int(side_d), Vector3(sh_w * 0.70, 2.2, d * 0.56), Vector3(sx, pod_h + s_h + 1.1, 0.0), _mat_dark_steel)
				_add_spire_with_beacon(tower, Vector3(sx, pod_h + s_h + 2.2, 0.0), 4.2 + (1.2 if side_d < 0.0 else 0.0), _mat_truss_steel, s + int(side_d + 2.0))
			# Truss Skybridge linking twin shafts
			var br_y := pod_h + sh_h * 0.62
			_box(tower, "SkyBridgeDeck", Vector3(w * 0.42, 1.35, d * 0.42), Vector3(0.0, br_y, 0.0), _mat_truss_steel)
			_box(tower, "SkyBridgeStrip", Vector3(w * 0.38, 0.22, 0.08), Vector3(0.0, br_y + 0.12, d * 0.22), _mat_accent_amber)
			top_y = pod_h + sh_h + 2.2

		else:
			# Buttressed Pagoda-Noir Monolith with Overhanging Eaves & Cooling Stacks
			var t1_h := h * 0.52
			var t2_h := h * 0.30
			var t3_h := h * 0.18
			_box(tower, "MonoT1", Vector3(w, t1_h, d), Vector3(0.0, t1_h * 0.5, 0.0), tower_mat)
			_box(tower, "Eave1", Vector3(w + 1.3, 0.28, d + 0.9), Vector3(0.0, t1_h + 0.10, 0.0), _mat_eave_metal)
			_box(tower, "MonoT2", Vector3(w * 0.74, t2_h, d * 0.78), Vector3(0.0, t1_h + t2_h * 0.5, 0.0), tower_mat)
			_box(tower, "Eave2", Vector3(w * 0.74 + 1.2, 0.26, d * 0.78 + 0.8), Vector3(0.0, t1_h + t2_h + 0.10, 0.0), _mat_eave_metal)
			_box(tower, "MonoT3", Vector3(w * 0.48, t3_h, d * 0.56), Vector3(0.0, t1_h + t2_h + t3_h * 0.5, 0.0), tower_mat)
			_box(tower, "Eave3", Vector3(w * 0.48 + 1.0, 0.24, d * 0.56 + 0.7), Vector3(0.0, h + 0.10, 0.0), _mat_eave_metal)
			for bside: float in [-1.0, 1.0]:
				_brace_beam(tower, "MonoButtress_%d" % int(bside), Vector3(bside * (w * 0.54), 1.0, d * 0.34), Vector3(bside * (w * 0.36), t1_h, d * 0.34), 0.38, _mat_dark_steel)
			_add_cooling_stacks(tower, Vector3(w * 0.24, t1_h + 0.24, 0.0), 2, 3.2, _mat_truss_steel)
			_add_spire_with_beacon(tower, Vector3(0.0, h + 0.22, 0.0), 5.2, _mat_truss_steel, s)

		# Mount tall weathered vertical holographic cyber-billboards on Layer 3 facades (Z = -22..-34)
		if allow_billboards and (idx % 2 == 0) and front_z >= -34.5 and front_z <= -22.0:
			var bspec: Dictionary = billboard_specs[posmod(s, billboard_specs.size())]
			var bb_w := 2.4 + float(posmod(s, 3)) * 0.38
			var bb_h := clampf(top_y * 0.42, 6.2, 10.6)
			var side_sign := -1.0 if (idx % 4 == 0) else 1.0
			var bb_x := side_sign * (w * 0.28)
			var bb_y := clampf(h * 0.54, 11.8, top_y - bb_h * 0.45)
			var bb_z := d * 0.5 + 0.28
			_add_vertical_holo_billboard(
				tower,
				"HoloBillboard_%d" % idx,
				Vector3(bb_x, bb_y, bb_z),
				Vector2(bb_w, bb_h),
				bspec,
				haze_col,
				0.22 if front_z > -28.0 else 0.38,
				float(s) * 1.9
			)

		cursor += w + 2.4 + float(posmod(s * 13, 4)) * 1.15
		idx += 1


func _build_layer4_row(
	parent: Node3D,
	x_min: float,
	x_max: float,
	z_near: float,
	z_far: float,
	h_min: float,
	h_max: float,
	seed_offset: int,
	include_smoke: bool
) -> void:
	var cursor := x_min
	var idx := 0
	while cursor < x_max:
		var s := idx + seed_offset
		var arch_kind := posmod(s * 5 + idx, 5)
		var w := 12.0 + float(posmod(s * 37, 5)) * 2.2
		var h := lerpf(h_min, h_max, float(posmod(s * 53, 9)) / 8.0)
		var d := 9.2 + float(posmod(s * 23, 3)) * 2.0
		var z_pos := lerpf(z_near, z_far, float(posmod(s * 29, 5)) / 4.0)
		var cx := cursor + w * 0.5
		var base_y := -4.5
		var far_mat := PixelArtFactory.get_skyline_tower_variant(s, z_pos)

		var mega := Node3D.new()
		mega.name = "Layer4Mega_%d_%d" % [int(absf(z_near)), idx]
		mega.position = Vector3(cx, base_y, z_pos)
		parent.add_child(mega)

		if arch_kind == 0:
			# Stepped Pyramidal Arcology + Buttress Wings + Tall Spire Beacon
			var h1 := h * 0.42
			var h2 := h * 0.34
			var h3 := h * 0.24
			_box(mega, "ArcBase", Vector3(w, h1, d), Vector3(0.0, h1 * 0.5, 0.0), far_mat)
			_box(mega, "ArcMid", Vector3(w * 0.72, h2, d * 0.78), Vector3(0.0, h1 + h2 * 0.5, 0.0), far_mat)
			_box(mega, "ArcTop", Vector3(w * 0.42, h3, d * 0.52), Vector3(0.0, h1 + h2 + h3 * 0.5, 0.0), far_mat)
			for bside: float in [-1.0, 1.0]:
				_brace_beam(mega, "ArcWing_%d" % int(bside), Vector3(bside * w * 0.56, 2.0, 0.0), Vector3(bside * w * 0.34, h1 + h2 * 0.4, 0.0), 1.15, _mat_far_truss)
			_add_spire_with_beacon(mega, Vector3(0.0, h, 0.0), 8.2 + float(posmod(s, 3)) * 1.8, _mat_far_truss, s)

		elif arch_kind == 1:
			# Twin-Spire Megatower with High-Altitude Skybridge
			var p_h := h * 0.28
			var t_h := h * 0.72
			var t_w := w * 0.34
			_box(mega, "MegaPod", Vector3(w, p_h, d), Vector3(0.0, p_h * 0.5, 0.0), far_mat)
			for sd: float in [-1.0, 1.0]:
				var sx: float = sd * w * 0.28
				var sh := t_h * (1.0 if sd < 0.0 else 0.90)
				_box(mega, "MegaShaft_%d" % int(sd), Vector3(t_w, sh, d * 0.72), Vector3(sx, p_h + sh * 0.5, 0.0), far_mat)
				_add_spire_with_beacon(mega, Vector3(sx, p_h + sh, 0.0), 7.0, _mat_far_truss, s + int(sd + 3.0))
			_box(mega, "MegaSkybridge", Vector3(w * 0.44, 2.0, d * 0.42), Vector3(0.0, p_h + t_h * 0.68, 0.0), _mat_far_truss)

		elif arch_kind == 2:
			# Industrial Smokestack Refinery + Cooling Silos
			var r_h := h * 0.58
			_box(mega, "RefHull", Vector3(w * 1.08, r_h, d), Vector3(0.0, r_h * 0.5, 0.0), far_mat)
			_box(mega, "RefAnnex", Vector3(w * 0.55, 4.2, d * 0.66), Vector3(-w * 0.18, r_h + 2.1, 0.0), _mat_far_truss)
			for si in range(2):
				var sx := (float(si) - 0.5) * 3.4 + w * 0.12
				_cyl(mega, "RefStack_%d" % si, 0.68, 12.0, Vector3(sx, r_h + 6.0, 0.0), Vector3.ZERO, _mat_far_truss)
				_add_beacon_dot(mega, "RefBeacon_%d" % si, Vector3(sx + 0.5, r_h + 11.8, 0.4), s + si)
				if include_smoke and DisplayServer.get_name() != "headless":
					var smoke := VfxFactory.create_steam_particles("fire_smoke")
					smoke.scale = Vector3(2.8, 3.2, 2.8)
					smoke.position = Vector3(sx, r_h + 12.2, 0.0)
					mega.add_child(smoke)

		elif arch_kind == 3:
			# Cantilevered Mega-Block + Silhouette Crane
			var low_h := h * 0.55
			var up_h := h * 0.45
			_box(mega, "MegaCore", Vector3(w * 0.78, low_h, d * 0.86), Vector3(-w * 0.08, low_h * 0.5, 0.0), far_mat)
			_box(mega, "MegaOverhang", Vector3(w * 1.12, up_h * 0.56, d * 0.92), Vector3(w * 0.10, low_h + up_h * 0.28, 0.0), far_mat)
			_box(mega, "MegaCap", Vector3(w * 0.58, up_h * 0.44, d * 0.68), Vector3(0.0, low_h + up_h * 0.78, 0.0), far_mat)
			_brace_beam(mega, "MegaCantBrace", Vector3(w * 0.26, low_h - 5.5, 0.0), Vector3(w * 0.58, low_h + 0.2, 0.0), 0.72, _mat_far_truss)
			_add_industrial_crane(mega, Vector3(-w * 0.18, h, 0.0), 7.5, 11.5, 1.0 if (s % 2 == 0) else -1.0, _mat_far_truss, s)

		else:
			# Tapered Cooling Towers + Stepped Monolith
			var m_h := h * 0.88
			_box(mega, "SteppedShaft", Vector3(w * 0.68, m_h, d * 0.78), Vector3(-w * 0.14, m_h * 0.5, 0.0), far_mat)
			_box(mega, "SteppedCrown", Vector3(w * 0.42, h * 0.16, d * 0.54), Vector3(-w * 0.14, m_h + h * 0.08, 0.0), far_mat)
			var silo_h := h * 0.52
			var silo_cm := CylinderMesh.new()
			silo_cm.top_radius = 2.1
			silo_cm.bottom_radius = 3.4
			silo_cm.height = silo_h
			silo_cm.radial_segments = 12
			var silo := MeshInstance3D.new()
			silo.name = "FarCoolingTower"
			silo.mesh = silo_cm
			silo.material_override = far_mat
			silo.position = Vector3(w * 0.34, silo_h * 0.5, 0.5)
			silo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mega.add_child(silo)
			_add_spire_with_beacon(mega, Vector3(-w * 0.14, m_h + h * 0.16, 0.0), 8.6, _mat_far_truss, s)

		cursor += w + 3.2 + float(posmod(s * 17, 4)) * 1.65
		idx += 1


func _build_mist_separation_bands(parent: Node3D, x_min: float, x_max: float, mist_col: Color) -> void:
	var span_w := x_max - x_min
	var mid_x := (x_min + x_max) * 0.5
	var band_specs := [
		{"name": "SkylineMistBandNear", "z": -39.2, "y": 14.0, "h": 30.0, "op": 0.30, "spd": 0.011, "seed": 1.3, "col": mist_col.lightened(0.08)},
		{"name": "SkylineMistBandFar",  "z": -41.6, "y": 19.5, "h": 36.0, "op": 0.24, "spd": -0.008, "seed": 5.7, "col": mist_col.lerp(Color("#193450"), 0.42)},
	]
	for bs in band_specs:
		var qm := QuadMesh.new()
		qm.size = Vector2(span_w, float(bs["h"]))
		var mat := ShaderMaterial.new()
		mat.shader = MIST_BAND_SHADER
		mat.set_shader_parameter("mist_color", bs["col"] as Color)
		mat.set_shader_parameter("mist_opacity", float(bs["op"]))
		mat.set_shader_parameter("drift_speed", float(bs["spd"]))
		mat.set_shader_parameter("phase_seed", float(bs["seed"]))
		var mi := MeshInstance3D.new()
		mi.name = str(bs["name"])
		mi.mesh = qm
		mi.material_override = mat
		mi.position = Vector3(mid_x, float(bs["y"]), float(bs["z"]))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)


# ==============================================================================
# PART 2: STEEL TRUSS VIADUCT & ARTICULATED 4-CAR CYBER-METRO TRAIN
# ==============================================================================

func build_elevated_metro_viaduct(parent: Node3D, opts: Dictionary = {}) -> Node3D:
	var start_x: float = float(opts.get("start_x", opts.get("x_min", -165.0)))
	var end_x: float = float(opts.get("end_x", opts.get("x_max", 275.0)))
	var x_min: float = minf(float(opts.get("x_min", start_x - 20.0)), start_x - 16.0)
	var x_max: float = maxf(float(opts.get("x_max", end_x + 20.0)), end_x + 16.0)
	var y_level: float = float(opts.get("y_level", 10.6))
	var z_pos: float = float(opts.get("z_pos", -20.4))
	var add_west_portal: bool = bool(opts.get("add_west_portal", false))
	var rumble_stream: AudioStreamWAV = opts.get("rumble_stream", null)

	var root := Node3D.new()
	root.name = "ElevatedMetroViaduct"
	root.set_meta("viaduct_y", y_level)
	root.set_meta("viaduct_z", z_pos)
	root.set_meta("viaduct_x_min", x_min)
	root.set_meta("viaduct_x_max", x_max)
	root.set_meta("train_start_x", start_x)
	root.set_meta("train_end_x", end_x)
	root.add_to_group("metro_viaducts")
	parent.add_child(root)

	var span_w := x_max - x_min
	var mid_x := (x_min + x_max) * 0.5
	var truss_h := 1.48
	var truss_top_y := y_level - 0.14
	var truss_bot_y := truss_top_y - truss_h

	# 1. Open Steel Truss Rail Girder (upper/lower chords + Warren diagonal truss web + vertical stiffeners)
	for side_z: float in [-1.18, 1.18]:
		var z_chord: float = z_pos + side_z
		_box(root, "TrussTopChord_%d" % int(side_z * 10), Vector3(span_w, 0.24, 0.24), Vector3(mid_x, truss_top_y, z_chord), _mat_truss_steel)
		_box(root, "TrussBotChord_%d" % int(side_z * 10), Vector3(span_w, 0.24, 0.24), Vector3(mid_x, truss_bot_y, z_chord), _mat_truss_steel)

	# Steel track bed slab & twin running rails (cleanly above upper chords, zero Z-fighting)
	_box(root, "ViaductTrackDeck", Vector3(span_w, 0.22, 2.62), Vector3(mid_x, y_level + 0.04, z_pos), _mat_dark_steel)
	for rail_z: float in [-0.72, -0.22, 0.22, 0.72]:
		_box(root, "SteelRail_%d" % int(rail_z * 100), Vector3(span_w, 0.08, 0.07), Vector3(mid_x, y_level + 0.19, z_pos + rail_z), _mat_truss_steel)

	# Side safety walkway rails (front & back handrails + mid-rails)
	for rail_side: float in [-1.28, 1.28]:
		var rz: float = z_pos + rail_side
		_box(root, "SafetyTopRail_%d" % int(rail_side * 10), Vector3(span_w, 0.06, 0.06), Vector3(mid_x, y_level + 0.88, rz), _mat_truss_steel)
		_box(root, "SafetyMidRail_%d" % int(rail_side * 10), Vector3(span_w, 0.045, 0.045), Vector3(mid_x, y_level + 0.48, rz), _mat_dark_steel)

	# Open Warren-truss diagonal steel web + vertical posts + stanchions along the entire span
	var panel_w := 3.2
	var bx := x_min
	var p_idx := 0
	var under_sig_mat := _make_emissive_mat(Color("#e89a45"), Color("#ff9c38"), 0.92)
	var catenary_wire_y := y_level + 3.45

	while bx + panel_w <= x_max + 0.1:
		var x0 := bx
		var x1 := bx + panel_w
		var up_dir := (p_idx % 2 == 0)
		# Front & back open truss diagonals
		for side_z: float in [-1.18, 1.18]:
			var zc: float = z_pos + side_z
			var a := Vector3(x0, truss_bot_y if up_dir else truss_top_y, zc)
			var b := Vector3(x1, truss_top_y if up_dir else truss_bot_y, zc)
			_brace_beam(root, "TrussDiag_%d_%d" % [p_idx, int(side_z * 10)], a, b, 0.14, _mat_truss_steel)
			if p_idx % 2 == 0:
				_box(root, "TrussPost_%d_%d" % [p_idx, int(side_z * 10)], Vector3(0.15, truss_h, 0.15), Vector3(x0, (truss_top_y + truss_bot_y) * 0.5, zc), _mat_dark_steel)
				_box(root, "RailStanchion_%d_%d" % [p_idx, int(side_z * 10)], Vector3(0.06, 0.78, 0.06), Vector3(x0, y_level + 0.50, z_pos + (1.28 if side_z > 0.0 else -1.28)), _mat_truss_steel)
		# Subtle warm/amber viaduct underside signal lights every 2 panels (~6.4m)
		if p_idx % 2 == 0:
			_box(root, "ViaductSignalHousing_%d" % p_idx, Vector3(0.28, 0.16, 0.24), Vector3(x0 + panel_w * 0.5, truss_bot_y - 0.16, z_pos + 1.18), _mat_dark_steel)
			_box(root, "ViaductUnderSignal_%d" % p_idx, Vector3(0.18, 0.10, 0.10), Vector3(x0 + panel_w * 0.5, truss_bot_y - 0.20, z_pos + 1.28), under_sig_mat)
		bx += panel_w
		p_idx += 1

	# 2. Overhead Catenary Gantries + Continuous Overhead Power Contact Wires
	_box(root, "CatenaryWireF", Vector3(span_w, 0.04, 0.04), Vector3(mid_x, catenary_wire_y, z_pos + 0.46), _mat_dark_steel)
	_box(root, "CatenaryWireB", Vector3(span_w, 0.04, 0.04), Vector3(mid_x, catenary_wire_y, z_pos - 0.46), _mat_dark_steel)
	var gx := x_min + 6.0
	var g_idx := 0
	while gx < x_max - 4.0:
		var gantry_h := 3.95
		for gside: float in [-1.34, 1.34]:
			_box(root, "CatenaryMast_%d_%d" % [g_idx, int(gside * 10)], Vector3(0.16, gantry_h, 0.16), Vector3(gx, y_level + gantry_h * 0.5, z_pos + gside), _mat_truss_steel)
		_box(root, "CatenaryBeam_%d" % g_idx, Vector3(0.20, 0.22, 2.92), Vector3(gx, y_level + gantry_h - 0.12, z_pos), _mat_truss_steel)
		# Diagonal knee braces on overhead gantry
		_brace_beam(root, "CatKneeF_%d" % g_idx, Vector3(gx, y_level + gantry_h - 0.85, z_pos + 1.32), Vector3(gx, y_level + gantry_h - 0.15, z_pos + 0.62), 0.09, _mat_dark_steel)
		_brace_beam(root, "CatKneeB_%d" % g_idx, Vector3(gx, y_level + gantry_h - 0.85, z_pos - 1.32), Vector3(gx, y_level + gantry_h - 0.15, z_pos - 0.62), 0.09, _mat_dark_steel)
		# Dropper insulators holding the contact wires
		for wire_z: float in [-0.46, 0.46]:
			_cyl(root, "CatInsul_%d_%d" % [g_idx, int(wire_z * 10)], 0.06, 0.44, Vector3(gx, catenary_wire_y + 0.22, z_pos + wire_z), Vector3.ZERO, _mat_dark_steel)
		gx += 19.2
		g_idx += 1

	# 3. Heavy Tapered Concrete Support Piers Extending Downward
	var px := x_min + 10.0
	var pier_idx := 0
	while px < x_max - 6.0:
		var pier_top := truss_bot_y - 0.12
		var pier_bot := -3.5
		var pier_h := pier_top - pier_bot
		# Heavy pier capital / crosshead beam cradling the steel truss
		_box(root, "PierCrosshead_%d" % pier_idx, Vector3(2.45, 0.72, 3.05), Vector3(px, pier_top - 0.36, z_pos), _mat_pier_concrete)
		_box(root, "PierSteelSeat_%d" % pier_idx, Vector3(2.10, 0.18, 2.75), Vector3(px, pier_top + 0.04, z_pos), _mat_dark_steel)
		# Tapered concrete pier column (stepped lower pedestal + tapered shaft via 4-sided frustum)
		var taper_mesh := CylinderMesh.new()
		taper_mesh.top_radius = 0.82
		taper_mesh.bottom_radius = 1.28
		taper_mesh.height = pier_h - 0.65
		taper_mesh.radial_segments = 4
		var pier_mi := MeshInstance3D.new()
		pier_mi.name = "ViaductTaperPier_%d" % pier_idx
		pier_mi.mesh = taper_mesh
		pier_mi.material_override = _mat_pier_concrete
		pier_mi.position = Vector3(px, pier_bot + (pier_h - 0.65) * 0.5, z_pos)
		pier_mi.rotation_degrees.y = 45.0
		pier_mi.scale = Vector3(0.92, 1.0, 1.08)
		pier_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(pier_mi)
		# Concrete base plinth
		_box(root, "PierFooting_%d" % pier_idx, Vector3(2.35, 0.95, 2.65), Vector3(px, pier_bot + 0.48, z_pos), _mat_pier_concrete)
		px += 22.4
		pier_idx += 1

	# Optional western concrete viaduct portal bulkhead (keeps Golden-Hour Outskirts skyline pristine)
	if add_west_portal:
		var portal_dark := _make_emissive_mat(Color("#05080d"), Color("#05080d"), 0.0)
		_box(root, "WestViaductAbutment", Vector3(4.6, y_level + 7.2, 4.8), Vector3(x_min - 1.2, (y_level + 4.0) * 0.5 - 1.6, z_pos), _mat_pier_concrete)
		_box(root, "WestViaductTunnelMouth", Vector3(0.4, 3.2, 3.0), Vector3(x_min + 1.15, y_level + 1.55, z_pos), portal_dark)

	# 4. Single Continuous Full-Map Articulated 4-Car Cyber-Metro Train (off-screen headway cooldown)
	var train_specs: Array = opts.get("trains", [
		{
			"x0": start_x,
			"dir": 1.0,
			"spd": 26.0,
			"z_off": 0.48,
			"cooldown_min": 11.0,
			"cooldown_max": 13.5,
			"initial_cooldown": 0.0,
		},
	])

	for ti in range(train_specs.size()):
		var ts: Dictionary = train_specs[ti]
		var dir_x := 1.0 if float(ts.get("dir", 1.0)) >= 0.0 else -1.0
		var spd_mag := absf(float(ts.get("spd", 26.0)))
		var t_start_x := float(ts.get("start_x", start_x))
		var t_end_x := float(ts.get("end_x", end_x))
		var park_x := t_start_x if dir_x > 0.0 else t_end_x
		var init_cd := maxf(0.0, float(ts.get("initial_cooldown", 0.0)))
		var cd_min := maxf(10.0, float(ts.get("cooldown_min", 11.0)))
		var cd_max := maxf(cd_min, float(ts.get("cooldown_max", 13.5)))
		var train := _build_articulated_4car_train(
			"ArticulatedMetroTrain_%d" % ti,
			dir_x,
			rumble_stream
		)
		var x0 := float(ts.get("x0", park_x))
		train.position = Vector3(x0, y_level + 0.24, z_pos + float(ts.get("z_off", 0.48)))
		train.visible = (init_cd <= 0.0)
		root.add_child(train)
		var rumble_node := train.get_node_or_null("MetroRailRumble") as AudioStreamPlayer3D
		if rumble_node != null and init_cd > 0.0 and rumble_node.playing:
			rumble_node.stop()
		_metro_trains.append({
			"node": train,
			"rumble": rumble_node,
			"dir": dir_x,
			"speed": dir_x * spd_mag,
			"start_x": t_start_x,
			"end_x": t_end_x,
			"half_len": TRAIN_HALF_LEN,
			"cooldown_min": cd_min,
			"cooldown_max": cd_max,
			"cooldown_left": init_cd,
			"state": "cooldown" if init_cd > 0.0 else "running",
		})

	return root


func _build_articulated_4car_train(train_name: String, dir_x: float, rumble_stream: AudioStreamWAV = null) -> Node3D:
	var train := Node3D.new()
	train.name = train_name
	train.rotation_degrees.y = 0.0 if dir_x >= 0.0 else 180.0
	train.add_to_group("monorail_trains")
	train.add_to_group("articulated_metro_trains")

	# Cohesive cyber-noir transit livery materials
	var hull_upper := StandardMaterial3D.new()
	hull_upper.albedo_color = Color("#202c3b")
	hull_upper.roughness = 0.36
	hull_upper.metallic = 0.66

	var hull_lower := StandardMaterial3D.new()
	hull_lower.albedo_color = Color("#131b26")
	hull_lower.roughness = 0.48
	hull_lower.metallic = 0.58

	var livery_stripe := StandardMaterial3D.new()
	livery_stripe.albedo_color = Color("#c26f34")
	livery_stripe.roughness = 0.44
	livery_stripe.metallic = 0.25

	var pillar_mat := StandardMaterial3D.new()
	pillar_mat.albedo_color = Color("#0c1118")
	pillar_mat.roughness = 0.55
	pillar_mat.metallic = 0.45

	var bellow_rib_a := StandardMaterial3D.new()
	bellow_rib_a.albedo_color = Color("#0a0e14")
	bellow_rib_a.roughness = 0.88

	var bellow_rib_b := StandardMaterial3D.new()
	bellow_rib_b.albedo_color = Color("#18202c")
	bellow_rib_b.roughness = 0.82

	var glass_dark := StandardMaterial3D.new()
	glass_dark.albedo_color = Color("#091119")
	glass_dark.roughness = 0.22
	glass_dark.metallic = 0.75

	# Sleek recessed warm panoramic window glow (clean interior band, non-blooming!)
	var win_band_mat := _make_emissive_mat(Color("#7a5a34"), Color("#f2b66d"), 1.05)
	var head_lamp_mat := _make_emissive_mat(Color("#fff4dc"), Color("#ffe6b8"), 1.65)
	var tail_lamp_mat := _make_emissive_mat(Color("#e83848"), Color("#ff2a3c"), 1.45)
	var dest_led_mat := _make_emissive_mat(Color("#4ecdc4"), Color("#54e6dc"), 1.15)

	var car_len := 4.85
	var car_gap := 0.52
	var car_pitch := car_len + car_gap  # 5.37m center-to-center -> 4 cars total ~22.6m with aerodynamic noses
	var body_w := 1.06
	var body_cy := 0.96  # Bottom of skirt sits at y=0.23 above rail top

	for ci in range(4):
		var cx := (float(ci) - 1.5) * car_pitch
		var car := Node3D.new()
		car.name = "MetroCar_%d" % ci
		car.position = Vector3(cx, 0.0, 0.0)
		train.add_child(car)

		# 1. Underbody bogie wheel trucks & equipment boxes
		_box(car, "UnderSkirt", Vector3(car_len - 0.30, 0.26, body_w - 0.14), Vector3(0.0, 0.24, 0.0), hull_lower)
		for bx_off: float in [-1.48, 1.48]:
			_box(car, "BogieFrame_%d" % int(bx_off * 10), Vector3(1.10, 0.22, body_w - 0.06), Vector3(bx_off, 0.14, 0.0), pillar_mat)
			for wx_off: float in [-0.34, 0.34]:
				_cyl(car, "Wheel_%d_%d" % [int(bx_off * 10), int(wx_off * 10)], 0.14, body_w + 0.02, Vector3(bx_off + wx_off, 0.12, 0.0), Vector3(90.0, 0.0, 0.0), _mat_truss_steel)

		# 2. Split upper/lower brushed-metal body shell + crisp cyber-amber livery stripe
		_box(car, "CarLowerBody", Vector3(car_len, 0.56, body_w), Vector3(0.0, 0.62, 0.0), hull_lower)
		_box(car, "CarLiveryStripe", Vector3(car_len + 0.02, 0.11, body_w + 0.02), Vector3(0.0, 0.89, 0.0), livery_stripe)
		# Recessed window band core (inset slightly in Z so outer hull frames create true recessed depth!)
		_box(car, "CarWindowCore", Vector3(car_len - 0.18, 0.48, body_w - 0.08), Vector3(0.0, 1.18, 0.0), hull_lower)
		_box(car, "CarUpperHeader", Vector3(car_len, 0.28, body_w), Vector3(0.0, 1.54, 0.0), hull_upper)
		# Beveled roof crown
		_box(car, "CarRoofCrown", Vector3(car_len - 0.12, 0.14, body_w * 0.82), Vector3(0.0, 1.72, 0.0), hull_upper)

		# 3. Sleek Continuous Recessed Panoramic Window Band + Dark Interior Pillar Dividers & Door Mullions
		for side_z: float in [-1.0, 1.0]:
			var wz: float = side_z * (body_w * 0.5 - 0.015)
			var pz: float = side_z * (body_w * 0.5 + 0.008)
			# Dark window bezel surround
			_box(car, "WinBezel_%d" % int(side_z), Vector3(car_len - 0.34, 0.46, 0.02), Vector3(0.0, 1.18, wz - side_z * 0.008), pillar_mat)
			# Continuous glowing warm panoramic interior window strip (ZERO floating dots!)
			_box(car, "PanoramicGlow_%d" % int(side_z), Vector3(car_len - 0.42, 0.38, 0.02), Vector3(0.0, 1.18, wz), win_band_mat)
			# Subtle dark interior pillar dividers & twin sliding door mullions segmenting the panoramic band
			var pillar_xs := [-1.95, -1.28, -0.62, 0.0, 0.62, 1.28, 1.95]
			for pi in range(pillar_xs.size()):
				var p_x: float = float(pillar_xs[pi])
				var is_door_post := (pi == 1 or pi == 5)
				var pw := 0.14 if is_door_post else 0.08
				_box(car, "WinPillar_%d_%d" % [int(side_z), pi], Vector3(pw, 0.44, 0.025), Vector3(p_x, 1.18, pz), pillar_mat)
			# Door outline vertical seam lines
			for door_x: float in [-1.06, 1.06]:
				_box(car, "DoorSeam_%d_%d" % [int(side_z), int(door_x * 10)], Vector3(0.04, 1.08, 0.015), Vector3(door_x, 0.92, pz), pillar_mat)

		# 4. Rooftop AC/HVAC Modules & Articulated Z-Arm Pantograph Collectors
		_box(car, "RoofHVAC_A", Vector3(1.45, 0.20, 0.66), Vector3(-1.05, 1.86, 0.0), _mat_truss_steel)
		_box(car, "RoofHVAC_B", Vector3(1.15, 0.18, 0.62), Vector3(1.15, 1.85, 0.0), _mat_dark_steel)
		if ci == 1 or ci == 2:
			_add_pantograph(car, Vector3(0.0, 1.79, 0.0))

		# 5. Dark Ribbed Gangway Bellows Couplers connecting adjacent cars (ci -> ci + 1)
		if ci < 3:
			var bx := cx + car_pitch * 0.5
			_box(train, "BellowCore_%d" % ci, Vector3(car_gap + 0.08, 1.24, body_w - 0.18), Vector3(bx, body_cy + 0.04, 0.0), bellow_rib_a)
			for ri in range(3):
				var rx := bx + (float(ri) - 1.0) * 0.16
				_box(train, "BellowRib_%d_%d" % [ci, ri], Vector3(0.07, 1.30, body_w - 0.10), Vector3(rx, body_cy + 0.04, 0.0), bellow_rib_b)

	# 6. Sloped Aerodynamic Front Cab Nose (+X end) with Twin Forward Headlights & Soft Volumetric Beam
	var front_x := 1.5 * car_pitch + car_len * 0.5  # +10.48m
	var nose_root := Node3D.new()
	nose_root.name = "FrontAerodynamicCab"
	nose_root.position = Vector3(front_x, 0.0, 0.0)
	train.add_child(nose_root)

	# Lower wedge nose + sloped windshield cowl + aerodynamic roof fairing + steel rail plow
	_box(nose_root, "NoseLowerBase", Vector3(0.95, 0.62, body_w * 0.96), Vector3(0.46, 0.66, 0.0), hull_lower)
	var plow := _box(nose_root, "NosePlow", Vector3(0.55, 0.30, body_w * 0.90), Vector3(0.86, 0.34, 0.0), _mat_truss_steel)
	plow.rotation_degrees.z = -24.0
	var slope_vis := _box(nose_root, "NoseWindshield", Vector3(0.92, 0.68, body_w * 0.90), Vector3(0.40, 1.24, 0.0), glass_dark)
	slope_vis.rotation_degrees.z = -30.0
	var nose_cap := _box(nose_root, "NoseRoofFairing", Vector3(0.76, 0.24, body_w * 0.80), Vector3(0.18, 1.62, 0.0), hull_upper)
	nose_cap.rotation_degrees.z = -18.0
	_box(nose_root, "NoseLiveryWrap", Vector3(0.96, 0.11, body_w * 0.98), Vector3(0.46, 0.89, 0.0), livery_stripe)
	_box(nose_root, "DestRouteLED", Vector3(0.08, 0.14, 0.56), Vector3(0.54, 1.56, 0.0), dest_led_mat)

	# Twin bright warm-white forward headlights (corner-wrapped so clearly visible from side camera) + soft volumetric beam
	for hz: float in [-0.34, 0.34]:
		_box(nose_root, "HeadlightHousing_%d" % int(hz * 10), Vector3(0.22, 0.22, 0.24), Vector3(0.92, 0.72, hz), pillar_mat)
		_box(nose_root, "HeadlightLens_%d" % int(hz * 10), Vector3(0.16, 0.18, 0.22), Vector3(0.98, 0.72, hz * 1.12), head_lamp_mat)

	var head_cone_mesh := CylinderMesh.new()
	head_cone_mesh.top_radius = 0.18
	head_cone_mesh.bottom_radius = 1.65
	head_cone_mesh.height = 8.4
	head_cone_mesh.radial_segments = 14
	head_cone_mesh.cap_top = false
	head_cone_mesh.cap_bottom = false
	var head_cone_mat := PixelArtFactory.create_volumetric_beam_material(Color("#ffe5b8"), 0.28, 1.35, 4.2, 1.65)
	var head_cone := MeshInstance3D.new()
	head_cone.name = "TrainHeadBeamCone"
	head_cone.mesh = head_cone_mesh
	head_cone.material_override = head_cone_mat
	head_cone.rotation_degrees = Vector3(0.0, 0.0, 86.5)
	head_cone.position = Vector3(5.15, 0.56, 0.0)
	head_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nose_root.add_child(head_cone)

	# 7. Sloped Aerodynamic Rear Cab Tail (-X end) with Crisp Corner-Wrapped Twin Red Rear Tail-Lights
	var rear_x := -front_x
	var tail_root := Node3D.new()
	tail_root.name = "RearAerodynamicCab"
	tail_root.position = Vector3(rear_x, 0.0, 0.0)
	train.add_child(tail_root)

	_box(tail_root, "TailLowerBase", Vector3(0.95, 0.62, body_w * 0.96), Vector3(-0.46, 0.66, 0.0), hull_lower)
	var tail_slope := _box(tail_root, "TailWindshield", Vector3(0.92, 0.68, body_w * 0.90), Vector3(-0.40, 1.24, 0.0), glass_dark)
	tail_slope.rotation_degrees.z = 30.0
	var tail_cap := _box(tail_root, "TailRoofFairing", Vector3(0.76, 0.24, body_w * 0.80), Vector3(-0.18, 1.62, 0.0), hull_upper)
	tail_cap.rotation_degrees.z = 18.0
	_box(tail_root, "TailLiveryWrap", Vector3(0.96, 0.11, body_w * 0.98), Vector3(-0.46, 0.89, 0.0), livery_stripe)

	for tz: float in [-0.34, 0.34]:
		_box(tail_root, "TaillightHousing_%d" % int(tz * 10), Vector3(0.20, 0.22, 0.22), Vector3(-0.92, 0.74, tz), pillar_mat)
		_box(tail_root, "TaillightLens_%d" % int(tz * 10), Vector3(0.15, 0.17, 0.22), Vector3(-0.97, 0.74, tz * 1.12), tail_lamp_mat)

	# 8. Soft Dynamic Lights (Cab Window Spill + Forward Headlight Track Pool)
	var cab_spill := OmniLight3D.new()
	cab_spill.name = "TrainCabinSpill"
	cab_spill.light_color = Color("#f2b66d")
	cab_spill.light_energy = 0.95
	cab_spill.omni_range = 11.5
	cab_spill.light_volumetric_fog_energy = 0.18
	cab_spill.shadow_enabled = false
	cab_spill.position = Vector3(0.0, 1.25, 0.85)
	train.add_child(cab_spill)

	var head_spill := OmniLight3D.new()
	head_spill.name = "TrainHeadSpill"
	head_spill.light_color = Color("#ffebc2")
	head_spill.light_energy = 2.0
	head_spill.omni_range = 12.5
	head_spill.light_volumetric_fog_energy = 0.28
	head_spill.shadow_enabled = false
	head_spill.position = Vector3(front_x + 2.4, 0.75, 0.0)
	train.add_child(head_spill)

	if rumble_stream != null:
		var rumble := AudioStreamPlayer3D.new()
		rumble.name = "MetroRailRumble"
		rumble.stream = rumble_stream
		rumble.unit_size = 18.0
		rumble.max_distance = 44.0
		rumble.volume_db = -17.0
		rumble.autoplay = (DisplayServer.get_name() != "headless")
		train.add_child(rumble)

	return train


func _add_pantograph(parent: Node3D, pos: Vector3) -> void:
	var p := Node3D.new()
	p.name = "Pantograph"
	p.position = pos
	parent.add_child(p)
	_box(p, "PantoBase", Vector3(0.70, 0.08, 0.56), Vector3(0.0, 0.04, 0.0), _mat_dark_steel)
	_brace_beam(p, "PantoLowerArm", Vector3(-0.24, 0.08, 0.0), Vector3(0.32, 0.72, 0.0), 0.055, _mat_truss_steel)
	_brace_beam(p, "PantoUpperArm", Vector3(0.32, 0.72, 0.0), Vector3(-0.10, 1.38, 0.0), 0.048, _mat_truss_steel)
	_box(p, "PantoCollectorHead", Vector3(0.28, 0.05, 0.74), Vector3(-0.10, 1.40, 0.0), _mat_truss_steel)


# ==============================================================================
# ARCHITECTURAL DETAILS: SPIRES, CRANES, HVAC STACKS & VERTICAL HOLO BILLBOARDS
# ==============================================================================

func _add_rooftop_hvac_cluster(parent: Node3D, pos: Vector3, span: float, mat: Material) -> void:
	var hvac := Node3D.new()
	hvac.name = "RooftopHVAC"
	hvac.position = pos
	parent.add_child(hvac)
	var u1_w := clampf(span * 0.55, 1.1, 2.8)
	_box(hvac, "HVACBoxA", Vector3(u1_w, 1.35, u1_w * 0.75), Vector3(-span * 0.22, 0.68, 0.0), mat)
	_box(hvac, "HVACBoxB", Vector3(u1_w * 0.72, 1.90, u1_w * 0.62), Vector3(span * 0.24, 0.95, -0.2), mat)
	_cyl(hvac, "CoolStack", 0.26, 2.5, Vector3(span * 0.24, 2.25, -0.2), Vector3.ZERO, _mat_truss_steel)


func _add_cooling_stacks(parent: Node3D, pos: Vector3, count: int, height: float, mat: Material) -> void:
	for i in range(count):
		var sx := pos.x + (float(i) - float(count - 1) * 0.5) * 1.15
		_cyl(parent, "CoolingStack_%d" % i, 0.34, height, Vector3(sx, pos.y + height * 0.5, pos.z), Vector3.ZERO, mat)
		_box(parent, "CoolingRing_%d" % i, Vector3(0.86, 0.16, 0.86), Vector3(sx, pos.y + height * 0.84, pos.z), _mat_dark_steel)


func _add_spire_with_beacon(parent: Node3D, base_pos: Vector3, height: float, mat: Material, seed_idx: int) -> void:
	_box(parent, "SpirePedestal", Vector3(0.82, 1.15, 0.82), base_pos + Vector3(0.0, 0.56, 0.0), _mat_dark_steel)
	var spire_cm := CylinderMesh.new()
	spire_cm.top_radius = 0.05
	spire_cm.bottom_radius = 0.22
	spire_cm.height = height
	spire_cm.radial_segments = 6
	var spire := MeshInstance3D.new()
	spire.name = "SpireMast"
	spire.mesh = spire_cm
	spire.material_override = mat
	spire.position = base_pos + Vector3(0.0, 0.9 + height * 0.5, 0.0)
	spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(spire)
	# Crossbar aerial dish
	_box(parent, "SpireCrossbar", Vector3(1.65, 0.08, 0.08), base_pos + Vector3(0.0, 0.9 + height * 0.65, 0.0), mat)
	_add_beacon_dot(parent, "SpireBeacon", base_pos + Vector3(0.0, 0.95 + height, 0.0), seed_idx)


func _add_industrial_crane(parent: Node3D, base_pos: Vector3, mast_h: float, jib_len: float, dir_x: float, mat: Material, seed_idx: int) -> void:
	var crane := Node3D.new()
	crane.name = "IndustrialCrane"
	crane.position = base_pos
	parent.add_child(crane)

	# Vertical lattice mast (twin rails + cross braces)
	for mx: float in [-0.36, 0.36]:
		_box(crane, "MastRail_%d" % int(mx * 10), Vector3(0.14, mast_h, 0.14), Vector3(mx, mast_h * 0.5, 0.0), mat)
	for my_i in range(4):
		var y0 := float(my_i) * (mast_h * 0.24)
		var y1 := y0 + mast_h * 0.24
		_brace_beam(crane, "MastDiag_%d" % my_i, Vector3(-0.36, y0, 0.0), Vector3(0.36, y1, 0.0), 0.08, mat)

	# Slewing operator cab
	_box(crane, "CraneCab", Vector3(1.15, 0.95, 0.95), Vector3(dir_x * 0.65, mast_h - 0.55, 0.25), _mat_dark_steel)
	# Horizontal jib boom + counter-jib + counterweight block
	var counter_len := jib_len * 0.36
	var total_jib := jib_len + counter_len
	var jib_mid_x := dir_x * (jib_len - counter_len) * 0.5
	_box(crane, "CraneJibBoom", Vector3(total_jib, 0.42, 0.42), Vector3(jib_mid_x, mast_h + 0.12, 0.0), mat)
	_box(crane, "CraneCounterweight", Vector3(1.65, 0.95, 0.95), Vector3(-dir_x * (counter_len - 0.8), mast_h - 0.22, 0.0), _mat_dark_steel)
	# Apex tower & diagonal tie-back cables
	var apex := Vector3(0.0, mast_h + 2.45, 0.0)
	_box(crane, "CraneApex", Vector3(0.22, 2.4, 0.22), Vector3(0.0, mast_h + 1.2, 0.0), mat)
	_brace_beam(crane, "CraneTieF", apex, Vector3(dir_x * jib_len * 0.82, mast_h + 0.25, 0.0), 0.06, mat)
	_brace_beam(crane, "CraneTieB", apex, Vector3(-dir_x * counter_len * 0.92, mast_h + 0.25, 0.0), 0.06, mat)
	# Hanging hoist cable & hook silhouette
	_box(crane, "CraneHoistCable", Vector3(0.05, 3.6, 0.05), Vector3(dir_x * jib_len * 0.62, mast_h - 1.85, 0.0), mat)
	_add_beacon_dot(crane, "CraneApexBeacon", apex + Vector3(0.0, 0.18, 0.0), seed_idx)
	_add_beacon_dot(crane, "CraneTipBeacon", Vector3(dir_x * jib_len, mast_h + 0.42, 0.0), seed_idx + 5)


func _add_beacon_dot(parent: Node3D, node_name: String, pos: Vector3, seed_idx: int) -> void:
	var bmat := _make_emissive_mat(Color("#ff4654"), Color("#ff2436"), 1.85)
	var bnode := _box(parent, node_name, Vector3(0.42, 0.42, 0.42), pos, bmat)
	_beacon_entries.append({
		"node": bnode,
		"mat": bmat,
		"phase": float(seed_idx) * 1.63,
		"freq": 1.55 + float(posmod(seed_idx, 4)) * 0.28,
	})


func _add_vertical_holo_billboard(
	parent: Node3D,
	node_name: String,
	pos: Vector3,
	size_xy: Vector2,
	spec: Dictionary,
	haze_col: Color,
	haze_amt: float,
	flicker_phase: float
) -> void:
	var bb := Node3D.new()
	bb.name = node_name
	bb.position = pos
	bb.add_to_group("skyline_holo_billboards")
	parent.add_child(bb)

	# Heavy steel billboard frame & wall-mount struts (cleanly offset from facade, zero Z-fighting)
	_box(bb, "FrameBacking", Vector3(size_xy.x + 0.28, size_xy.y + 0.28, 0.14), Vector3(0.0, 0.0, -0.09), _mat_dark_steel)
	for sy: float in [-size_xy.y * 0.36, size_xy.y * 0.36]:
		for sx: float in [-size_xy.x * 0.38, size_xy.x * 0.38]:
			_box(bb, "WallBracket_%d_%d" % [int(sy * 10), int(sx * 10)], Vector3(0.14, 0.14, 0.34), Vector3(sx, sy, -0.24), _mat_truss_steel)

	var tex := _get_or_create_billboard_texture(
		str(spec["title"]),
		str(spec["sub"]),
		spec["col"] as Color,
		spec["bg"] as Color,
		int(spec["emblem"])
	)
	var mat := ShaderMaterial.new()
	mat.shader = HOLO_BILLBOARD_SHADER
	mat.set_shader_parameter("albedo_tex", tex)
	mat.set_shader_parameter("tint_color", spec["col"] as Color)
	mat.set_shader_parameter("haze_color", haze_col)
	mat.set_shader_parameter("emission_strength", 0.86)
	mat.set_shader_parameter("flicker_phase", flicker_phase)
	mat.set_shader_parameter("haze_amount", haze_amt)
	mat.set_shader_parameter("scanline_density", 58.0)

	var qm := QuadMesh.new()
	qm.size = size_xy
	var face := MeshInstance3D.new()
	face.name = "HoloFace"
	face.mesh = qm
	face.material_override = mat
	face.position = Vector3(0.0, 0.0, 0.01)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bb.add_child(face)


static func _get_or_create_billboard_texture(title: String, sub: String, accent: Color, bg: Color, emblem_kind: int) -> ImageTexture:
	var key := "%s_%s_%s_%d" % [title, sub, accent.to_html(false), emblem_kind]
	if _billboard_tex_cache.has(key):
		return _billboard_tex_cache[key] as ImageTexture

	var w := 36
	var h := 108
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var border_col := accent.darkened(0.38)
	var dim_accent := accent.darkened(0.55)
	var bright_accent := accent.lightened(0.28)

	# Dark weathered panel background with subtle grime bands
	for y in range(h):
		for x in range(w):
			var is_frame := (x <= 1 or x >= w - 2 or y <= 1 or y >= h - 2)
			var is_inner_rim := (x == 3 or x == w - 4 or y == 3 or y == h - 4)
			if is_frame:
				img.set_pixel(x, y, Color("#0a0f16"))
			elif is_inner_rim and ((x + y) % 2 == 0):
				img.set_pixel(x, y, border_col)
			else:
				var stripe_dim := 0.86 if ((y / 6) % 2 == 0) else 1.0
				img.set_pixel(x, y, Color(bg.r * stripe_dim, bg.g * stripe_dim, bg.b * stripe_dim, 1.0))

	# Top cyber-emblem / geometric sigil block (Y = 7 .. 23)
	for ey in range(7, 23):
		for ex in range(8, 28):
			var lx := ex - 18
			var ly := ey - 15
			var draw_pix := false
			if emblem_kind == 0:
				# Diamond + inner core
				var md := absi(lx) + absi(ly)
				draw_pix = (md == 7 or md == 6 or md <= 2)
			elif emblem_kind == 1:
				# Bold horizontal cyber-bars / kanji-inspired block
				draw_pix = (ey == 8 or ey == 9 or ey == 14 or ey == 15 or ey == 20 or ey == 21 or abs(lx) <= 1)
			elif emblem_kind == 2:
				# Chevrons pointing up
				draw_pix = (absi(absi(lx) - (22 - ey)) <= 1 and ey >= 9 and ey <= 20)
			else:
				# Concentric cyber-frame
				draw_pix = (absi(lx) == 8 or absi(ly) == 6 or (absi(lx) <= 3 and absi(ly) <= 2))
			if draw_pix:
				img.set_pixel(ex, ey, bright_accent if ((ex + ey) % 3 != 0) else accent)

	# Divider bar below emblem
	for x in range(5, w - 5):
		img.set_pixel(x, 26, accent)
		img.set_pixel(x, 27, dim_accent)

	# Vertical stacked crisp pixel typography (Y = 31 .. 88)
	var upper := title.to_upper()
	var max_chars := mini(upper.length(), 6)
	var char_step := 9
	var start_y := 32
	for ci in range(max_chars):
		var ch := upper.substr(ci, 1)
		var glyph: Array = _FONT_5X7.get(ch, [])
		if glyph.is_empty():
			continue
		var gx0 := (w - 10) / 2
		var gy0 := start_y + ci * char_step
		for row in range(7):
			var row_str := str(glyph[row])
			for col in range(5):
				if row_str.substr(col, 1) == "1":
					var px := gx0 + col * 2
					var py := gy0 + row
					if px >= 4 and px + 1 < w - 4 and py >= 4 and py < h - 14:
						img.set_pixel(px, py, bright_accent)
						img.set_pixel(px + 1, py, accent)

	# Bottom telemetry barcode & sector code footer (Y = 91 .. 102)
	for x in range(5, w - 5):
		img.set_pixel(x, 90, dim_accent)
	for bx in range(6, w - 6):
		var bar_on := ((bx * 7 + emblem_kind * 3) % 5) < 3
		if bar_on:
			for by in range(93, 102):
				img.set_pixel(bx, by, accent if (bx % 3 != 0) else dim_accent)

	var tex := ImageTexture.create_from_image(img)
	_billboard_tex_cache[key] = tex
	return tex


# ==============================================================================
# LOW-LEVEL GEOMETRY HELPERS (ALL SHADOWS OFF FOR BACKGROUND PERFORMANCE)
# ==============================================================================

func _box(parent: Node3D, node_name: String, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, node_name: String, radius: float, height: float, pos: Vector3, rot_deg: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 8
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _brace_beam(parent: Node3D, node_name: String, a: Vector3, b: Vector3, thickness: float, mat: Material) -> MeshInstance3D:
	var delta := b - a
	var length := delta.length()
	if length < 0.05:
		return null
	var mi := _box(parent, node_name, Vector3(thickness, thickness, length), (a + b) * 0.5, mat)
	var dir := delta.normalized()
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
	mi.basis = Basis.looking_at(dir, up)
	return mi


func _make_emissive_mat(albedo: Color, emit_col: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.emission_enabled = true
	mat.emission = emit_col
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.42
	return mat
