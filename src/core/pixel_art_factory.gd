class_name PixelArtFactory
extends RefCounted

## Procedural 32px/m pixel-art sprite, surface, skyline window, and 16x16 UI icon generator
## with automatic external PNG override support from res://assets/sprites/<key>.png.

const OVERRIDE_DIR: String = "res://assets/sprites/"

static var _initialized: bool = false

static var _player_sheet: ImageTexture
static var _enforcer_sheet: ImageTexture
static var _drone_sheet: ImageTexture
static var _fixer_sheet: ImageTexture
static var _ripperdoc_sheet: ImageTexture

static var _portraits: Dictionary = {}
static var _ui_icons: Dictionary = {}
static var _icon_yellow_bolt: ImageTexture
static var _icon_red_bolt: ImageTexture
static var _icon_stun_stars: ImageTexture
static var _scanline_tex: ImageTexture

static var _mat_asphalt: StandardMaterial3D
static var _mat_deck_grating: StandardMaterial3D
static var _mat_brick: StandardMaterial3D
static var _mat_metal: StandardMaterial3D
static var _mat_concrete: StandardMaterial3D
static var _mat_crate: StandardMaterial3D
static var _mat_shutter: StandardMaterial3D
static var _mat_skyline_near: StandardMaterial3D
static var _mat_skyline_mid: StandardMaterial3D
static var _mat_skyline_far: StandardMaterial3D


static func ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_build_character_sheets()
	_build_telegraph_icons()
	_build_ui_icons()
	_build_surface_materials()


static func try_load_override_texture(key: String) -> ImageTexture:
	var res_path := OVERRIDE_DIR + key + ".png"
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is Texture2D:
			var img := (loaded as Texture2D).get_image()
			if img != null and not img.is_empty():
				return ImageTexture.create_from_image(img)
	return null


static func get_player_sheet() -> ImageTexture:
	ensure_initialized()
	return _player_sheet


static func get_enforcer_sheet() -> ImageTexture:
	ensure_initialized()
	return _enforcer_sheet


static func get_drone_sheet() -> ImageTexture:
	ensure_initialized()
	return _drone_sheet


static func get_fixer_sheet() -> ImageTexture:
	ensure_initialized()
	return _fixer_sheet


static func get_ripperdoc_sheet() -> ImageTexture:
	ensure_initialized()
	return _ripperdoc_sheet


static func get_portrait_texture(speaker_id: String) -> ImageTexture:
	ensure_initialized()
	return _portraits.get(speaker_id, _portraits.get("kael")) as ImageTexture


static func get_ui_icon(icon_key: String) -> ImageTexture:
	ensure_initialized()
	return _ui_icons.get(icon_key, null) as ImageTexture


static func get_scanline_texture() -> ImageTexture:
	ensure_initialized()
	return _scanline_tex


static func get_icon_yellow_bolt() -> ImageTexture:
	ensure_initialized()
	return _icon_yellow_bolt


static func get_icon_red_bolt() -> ImageTexture:
	ensure_initialized()
	return _icon_red_bolt


static func get_icon_stun_stars() -> ImageTexture:
	ensure_initialized()
	return _icon_stun_stars


static func get_asphalt_material() -> StandardMaterial3D:
	ensure_initialized()
	return _mat_asphalt


static func get_deck_grating_material() -> StandardMaterial3D:
	ensure_initialized()
	return _mat_deck_grating


static func get_brick_material() -> StandardMaterial3D:
	ensure_initialized()
	return _mat_brick


static func get_metal_material() -> StandardMaterial3D:
	ensure_initialized()
	return _mat_metal


static func get_concrete_material() -> StandardMaterial3D:
	ensure_initialized()
	return _mat_concrete


static func get_crate_material() -> StandardMaterial3D:
	ensure_initialized()
	return _mat_crate


static func get_shutter_material() -> StandardMaterial3D:
	ensure_initialized()
	return _mat_shutter


static func get_skyline_material(band: int) -> StandardMaterial3D:
	ensure_initialized()
	match band:
		0:
			return _mat_skyline_near
		1:
			return _mat_skyline_mid
		_:
			return _mat_skyline_far


static func _hash(x: int, y: int, seed_val: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_val * 1442695041) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xffff) / 65535.0


static func _px(img: Image, ox: int, x: int, y: int, col: Color, fw: int = 32, fh: int = 64) -> void:
	if x < 0 or x >= fw or y < 0 or y >= fh:
		return
	img.set_pixel(ox + x, y, col)


static func _rect(img: Image, ox: int, x0: int, y0: int, x1: int, y1: int, col: Color, fw: int = 32, fh: int = 64) -> void:
	for y in range(maxi(0, y0), mini(fh, y1 + 1)):
		for x in range(maxi(0, x0), mini(fw, x1 + 1)):
			img.set_pixel(ox + x, y, col)


static func _build_character_sheets() -> void:
	var ov_player := try_load_override_texture("player_sheet")
	_player_sheet = ov_player if ov_player != null else _make_player_sheet()

	var ov_enf := try_load_override_texture("enforcer_sheet")
	_enforcer_sheet = ov_enf if ov_enf != null else _make_enforcer_sheet()

	var ov_drone := try_load_override_texture("drone_sheet")
	_drone_sheet = ov_drone if ov_drone != null else _make_drone_sheet()

	var ov_kael := try_load_override_texture("kael_sheet")
	_fixer_sheet = ov_kael if ov_kael != null else _make_npc_sheet("kael")

	var ov_vex := try_load_override_texture("vex_sheet")
	_ripperdoc_sheet = ov_vex if ov_vex != null else _make_npc_sheet("vex")

	var kael_img := _fixer_sheet.get_image().get_region(Rect2i(5, 6, 22, 22))
	_portraits["kael"] = ImageTexture.create_from_image(kael_img)
	var vex_img := _ripperdoc_sheet.get_image().get_region(Rect2i(5, 6, 22, 22))
	_portraits["vex"] = ImageTexture.create_from_image(vex_img)
	var player_img := _player_sheet.get_image().get_region(Rect2i(5, 6, 22, 22))
	_portraits["player"] = ImageTexture.create_from_image(player_img)


static func _make_player_sheet() -> ImageTexture:
	# 8 frames of 32x64: 0=Idle, 1=WalkA, 2=WalkB, 3=Jump, 4=Attack, 5=Parry, 6=Dodge, 7=Shoot
	var img := Image.create(32 * 8, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var pal := {
		"outline": Color("#0b0e14"),
		"coat_hi": Color("#485c75"),
		"coat_mid": Color("#2d394b"),
		"coat_lo": Color("#1a212d"),
		"hair_hi": Color("#465063"),
		"skin": Color("#d4a488"),
		"skin_lo": Color("#9c6d56"),
		"visor": Color("#4ef2ff"),
		"visor_hi": Color("#d9feff"),
		"pants": Color("#1d2431"),
		"boot": Color("#11151d"),
		"boot_sole": Color("#384354"),
		"belt": Color("#c88642"),
		"pack": Color("#3b4657"),
		"led": Color("#ffae52")
	}

	for f in range(8):
		var ox := f * 32
		_draw_shaded_character(img, ox, f, pal, "player")

	return ImageTexture.create_from_image(img)


static func _make_enforcer_sheet() -> ImageTexture:
	# 5 frames of 32x64: 0=Idle, 1=WalkA, 2=WalkB, 3=Windup, 4=Stunned
	var img := Image.create(32 * 5, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var pal := {
		"outline": Color("#120b0e"),
		"coat_hi": Color("#7d3845"),
		"coat_mid": Color("#54242e"),
		"coat_lo": Color("#2f131a"),
		"hair_hi": Color("#353c48"),
		"skin": Color("#b88a72"),
		"skin_lo": Color("#825a48"),
		"visor": Color("#ff4256"),
		"visor_hi": Color("#ffb5be"),
		"pants": Color("#1e2029"),
		"boot": Color("#12131a"),
		"boot_sole": Color("#4a3138"),
		"belt": Color("#788496"),
		"pack": Color("#3b424f"),
		"led": Color("#ff4256")
	}

	var frame_map := [0, 1, 2, 4, 8] # 8 = stunned
	for f in range(5):
		var ox := f * 32
		_draw_shaded_character(img, ox, frame_map[f], pal, "enforcer")

	return ImageTexture.create_from_image(img)


static func _make_npc_sheet(npc_type: String) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var pal := {
		"outline": Color("#0c0f12"),
		"coat_hi": Color("#4e5e4b") if npc_type == "kael" else Color("#782d3a"),
		"coat_mid": Color("#354034") if npc_type == "kael" else Color("#521d27"),
		"coat_lo": Color("#1f261f") if npc_type == "kael" else Color("#2e1016"),
		"hair_hi": Color("#524a3f") if npc_type == "kael" else Color("#7a8699"),
		"skin": Color("#c9997c"),
		"skin_lo": Color("#8f644f"),
		"visor": Color("#ffb252") if npc_type == "kael" else Color("#43f0b8"),
		"visor_hi": Color("#ffe5b3") if npc_type == "kael" else Color("#c7ffed"),
		"pants": Color("#1c2026"),
		"boot": Color("#111419"),
		"boot_sole": Color("#383e47"),
		"belt": Color("#a87442"),
		"pack": Color("#3d4552"),
		"led": Color("#ffae52") if npc_type == "kael" else Color("#43f0b8")
	}

	for f in range(2):
		var ox := f * 32
		_draw_shaded_character(img, ox, 0 if f == 0 else 9, pal, npc_type)
	return ImageTexture.create_from_image(img)


static func _draw_shaded_character(img: Image, ox: int, pose: int, p: Dictionary, role: String) -> void:
	# Pose codes: 0=Idle, 1=WalkA, 2=WalkB, 3=Jump, 4=Attack, 5=Parry, 6=Dodge, 7=Shoot, 8=Stunned, 9=NPC breath
	var bob := 0
	var lean := 0
	var l_step := 0
	var r_step := 0
	var arm_dx := 0
	var arm_dy := 0

	match pose:
		1:
			bob = -1; l_step = -3; r_step = 3; arm_dx = 2
		2:
			bob = 0; l_step = 3; r_step = -3; arm_dx = -2
		3:
			bob = -2; l_step = -2; r_step = 3; arm_dy = -4
		4:
			bob = 1; lean = 2; l_step = -2; r_step = 4; arm_dx = 5; arm_dy = -1
		5:
			bob = 1; lean = -1; arm_dx = 3; arm_dy = -3
		6:
			# Low forward dodge roll/dash silhouette
			_rect(img, ox, 6, 44, 24, 57, p["outline"])
			_rect(img, ox, 7, 45, 22, 55, p["coat_mid"])
			_rect(img, ox, 8, 45, 19, 48, p["coat_hi"])
			_rect(img, ox, 18, 46, 23, 49, p["visor"])
			_rect(img, ox, 20, 46, 23, 47, p["visor_hi"])
			_rect(img, ox, 8, 56, 13, 62, p["boot"])
			_rect(img, ox, 17, 56, 23, 62, p["boot"])
			_rect(img, ox, 8, 62, 13, 63, p["boot_sole"])
			_rect(img, ox, 17, 62, 23, 63, p["boot_sole"])
			return
		7:
			lean = 1; arm_dx = 5; arm_dy = -2
		8:
			bob = 3; lean = -2; arm_dy = 2
		9:
			bob = 1

	# Legs & Boots (feet cleanly on row 63)
	var l_x := 11 + clampi(l_step, -4, 4)
	var r_x := 17 + clampi(r_step, -4, 4)
	var l_foot_y := 63 if pose != 3 else 60
	var r_foot_y := 63 if pose != 3 else 58

	# Back leg
	_rect(img, ox, l_x - 1, 44 + bob, l_x + 4, l_foot_y, p["outline"])
	_rect(img, ox, l_x, 45 + bob, l_x + 3, l_foot_y - 5, p["pants"])
	_rect(img, ox, l_x, l_foot_y - 4, l_x + 4, l_foot_y - 1, p["boot"])
	_rect(img, ox, l_x, l_foot_y, l_x + 4, l_foot_y, p["boot_sole"])

	# Front leg
	_rect(img, ox, r_x - 1, 44 + bob, r_x + 4, r_foot_y, p["outline"])
	_rect(img, ox, r_x, 45 + bob, r_x + 3, r_foot_y - 5, p["pants"])
	_rect(img, ox, r_x, r_foot_y - 4, r_x + 4, r_foot_y - 1, p["boot"])
	_rect(img, ox, r_x, r_foot_y, r_x + 4, r_foot_y, p["boot_sole"])

	# Backpack / rig on back shoulder
	_rect(img, ox, 6 + lean, 25 + bob, 10 + lean, 38 + bob, p["outline"])
	_rect(img, ox, 7 + lean, 26 + bob, 9 + lean, 37 + bob, p["pack"])
	_px(img, ox, 8 + lean, 28 + bob, p["led"])
	_px(img, ox, 8 + lean, 29 + bob, p["led"])

	# Coat / Jacket Torso with outline + 3-tone shading + collar
	_rect(img, ox, 9 + lean, 22 + bob, 22 + lean, 48 + bob, p["outline"])
	_rect(img, ox, 10 + lean, 23 + bob, 21 + lean, 46 + bob, p["coat_mid"])
	_rect(img, ox, 10 + lean, 23 + bob, 14 + lean, 39 + bob, p["coat_hi"])
	_rect(img, ox, 18 + lean, 25 + bob, 21 + lean, 47 + bob, p["coat_lo"])
	_rect(img, ox, 9 + lean, 41 + bob, 22 + lean, 47 + bob, p["coat_lo"]) # coat tail flare

	# High popped collar & lapel
	_rect(img, ox, 11 + lean, 21 + bob, 19 + lean, 24 + bob, p["coat_hi"])
	_rect(img, ox, 16 + lean, 24 + bob, 18 + lean, 34 + bob, p["outline"])

	# Utility belt & buckle
	_rect(img, ox, 10 + lean, 36 + bob, 21 + lean, 38 + bob, p["outline"])
	_rect(img, ox, 16 + lean, 36 + bob, 19 + lean, 38 + bob, p["belt"])

	# Head, jaw, hood/hat, & glowing visor
	_rect(img, ox, 10 + lean, 8 + bob, 21 + lean, 21 + bob, p["outline"])
	_rect(img, ox, 11 + lean, 9 + bob, 20 + lean, 14 + bob, p["hair_hi"])
	_rect(img, ox, 12 + lean, 14 + bob, 20 + lean, 20 + bob, p["skin"])
	_rect(img, ox, 12 + lean, 18 + bob, 15 + lean, 20 + bob, p["skin_lo"])

	if role == "player" or role == "enforcer":
		# Hood + sleek tactical visor
		_rect(img, ox, 10 + lean, 9 + bob, 17 + lean, 19 + bob, p["coat_mid"])
		_rect(img, ox, 11 + lean, 9 + bob, 16 + lean, 11 + bob, p["coat_hi"])
		_rect(img, ox, 15 + lean, 13 + bob, 21 + lean, 16 + bob, p["outline"])
		_rect(img, ox, 16 + lean, 14 + bob, 21 + lean, 15 + bob, p["visor"])
		_px(img, ox, 20 + lean, 14 + bob, p["visor_hi"])
	elif role == "kael":
		# Wide-brim cyberpunk cap & amber optic monocle
		_rect(img, ox, 8 + lean, 11 + bob, 23 + lean, 12 + bob, p["coat_lo"])
		_rect(img, ox, 10 + lean, 8 + bob, 20 + lean, 11 + bob, p["coat_hi"])
		_rect(img, ox, 17 + lean, 14 + bob, 20 + lean, 15 + bob, p["visor"])
		_px(img, ox, 19 + lean, 14 + bob, p["visor_hi"])
	else:
		# Ripperdoc surgical optic loupes
		_rect(img, ox, 15 + lean, 13 + bob, 21 + lean, 16 + bob, p["outline"])
		_rect(img, ox, 17 + lean, 14 + bob, 20 + lean, 15 + bob, p["visor"])
		_px(img, ox, 19 + lean, 14 + bob, p["visor_hi"])

	# Forward Arm & Weapon Pose
	var ax := 16 + lean + clampi(arm_dx, -3, 5)
	var ay := 25 + bob + clampi(arm_dy, -4, 3)
	_rect(img, ox, ax - 1, ay - 1, ax + 4, ay + 11, p["outline"])
	_rect(img, ox, ax, ay, ax + 3, ay + 8, p["coat_hi"])
	_rect(img, ox, ax, ay + 8, ax + 3, ay + 10, p["skin"])

	if role == "player":
		if pose == 4:
			# Melee cyber-blade slash arc
			_rect(img, ox, ax + 2, ay + 4, 30, ay + 7, Color("#4ef2ff"))
			_rect(img, ox, ax + 5, ay + 2, 31, ay + 5, Color("#e0ffff"))
		elif pose == 5:
			# Parry defensive ward arc
			_rect(img, ox, ax + 2, 16, ax + 5, 38, Color("#ffd84d"))
			_rect(img, ox, ax + 3, 18, ax + 6, 35, Color("#7ef6ff"))
		elif pose == 7:
			# Sidearm extended + muzzle flash
			_rect(img, ox, ax + 2, ay + 5, ax + 8, ay + 8, Color("#4b586b"))
			_rect(img, ox, ax + 8, ay + 4, 31, ay + 8, Color("#ffb64d"))
			_rect(img, ox, ax + 9, ay + 5, 31, ay + 7, Color("#fff3bd"))
	elif role == "enforcer":
		if pose == 4:
			# Raised heavy shock-baton windup
			_rect(img, ox, ax + 1, ay - 12, ax + 4, ay + 4, Color("#8894a6"))
			_rect(img, ox, ax + 1, ay - 14, ax + 5, ay - 8, Color("#ff5b42"))
		else:
			_rect(img, ox, ax + 1, ay + 6, ax + 4, ay + 16, Color("#6b7685"))
			if pose == 8:
				_rect(img, ox, 9, 10, 11, 11, Color("#ffd84d"))
				_rect(img, ox, 21, 13, 23, 14, Color("#4ef2ff"))


static func _make_drone_sheet() -> ImageTexture:
	var img := Image.create(32 * 3, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	for f in range(3):
		var ox := f * 32
		var hull := Color("#303947")
		var hi := Color("#55647a")
		var dark := Color("#131820")
		var eye := Color("#46e5ff")
		if f == 1:
			eye = Color("#ff3548")
		elif f == 2:
			eye = Color("#464e59")

		_rect(img, ox, 5, 7, 26, 21, dark, 32, 32)
		_rect(img, ox, 6, 8, 25, 20, hull, 32, 32)
		_rect(img, ox, 8, 6, 23, 9, hi, 32, 32)
		_rect(img, ox, 6, 12, 25, 17, dark, 32, 32)
		_rect(img, ox, 12, 13, 22, 16, eye, 32, 32)
		if f != 2:
			_rect(img, ox, 18, 13, 21, 14, Color("#ffffff"), 32, 32)
		# Thruster pods & flames
		_rect(img, ox, 4, 18, 8, 24, dark, 32, 32)
		_rect(img, ox, 23, 18, 27, 24, dark, 32, 32)
		if f != 2:
			_rect(img, ox, 5, 25, 7, 28, Color("#ffae52"), 32, 32)
			_rect(img, ox, 24, 25, 26, 28, Color("#ffae52"), 32, 32)
		else:
			_rect(img, ox, 7, 9, 10, 11, Color("#ffd84d"), 32, 32)
			_rect(img, ox, 20, 18, 24, 20, Color("#46e5ff"), 32, 32)

	return ImageTexture.create_from_image(img)


static func _build_telegraph_icons() -> void:
	var ov_y := try_load_override_texture("icon_yellow_bolt")
	_icon_yellow_bolt = ov_y if ov_y != null else _make_bolt_icon(Color("#ffe24a"), Color("#ff9f1c"))

	var ov_r := try_load_override_texture("icon_red_bolt")
	_icon_red_bolt = ov_r if ov_r != null else _make_bolt_icon(Color("#ff3b4e"), Color("#8c0c1c"))

	var ov_s := try_load_override_texture("icon_stun_stars")
	_icon_stun_stars = ov_s if ov_s != null else _make_stun_icon()


static func _make_bolt_icon(core: Color, edge: Color) -> ImageTexture:
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var coords := [
		Vector2i(13, 2), Vector2i(14, 2), Vector2i(11, 4), Vector2i(12, 4), Vector2i(13, 4),
		Vector2i(9, 6), Vector2i(10, 6), Vector2i(11, 6), Vector2i(12, 6),
		Vector2i(7, 8), Vector2i(8, 8), Vector2i(9, 8), Vector2i(10, 8), Vector2i(11, 8),
		Vector2i(6, 10), Vector2i(7, 10), Vector2i(8, 10), Vector2i(9, 10), Vector2i(10, 10), Vector2i(11, 10), Vector2i(12, 10), Vector2i(13, 10), Vector2i(14, 10), Vector2i(15, 10),
		Vector2i(11, 12), Vector2i(12, 12), Vector2i(13, 12), Vector2i(14, 12), Vector2i(15, 12),
		Vector2i(10, 14), Vector2i(11, 14), Vector2i(12, 14), Vector2i(13, 14),
		Vector2i(9, 16), Vector2i(10, 16), Vector2i(11, 16),
		Vector2i(8, 18), Vector2i(9, 18), Vector2i(7, 20)
	]
	for p in coords:
		_rect(img, 0, p.x - 1, p.y - 1, p.x + 1, p.y + 1, edge, 24, 24)
	for p in coords:
		_rect(img, 0, p.x, p.y, p.x, p.y + 1, core, 24, 24)
	return ImageTexture.create_from_image(img)


static func _make_stun_icon() -> ImageTexture:
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var stars := [Vector2i(5, 10), Vector2i(12, 5), Vector2i(19, 11), Vector2i(11, 17)]
	for s in stars:
		_rect(img, 0, s.x - 2, s.y, s.x + 2, s.y, Color("#46e5ff"), 24, 24)
		_rect(img, 0, s.x, s.y - 2, s.x, s.y + 2, Color("#ffe24a"), 24, 24)
	return ImageTexture.create_from_image(img)


static func _build_ui_icons() -> void:
	_ui_icons.clear()

	# 16x16 Scrap Gear / Plate
	var scrap_img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	scrap_img.fill(Color(0, 0, 0, 0))
	_rect(scrap_img, 0, 3, 4, 12, 12, Color("#4d5b6e"), 16, 16)
	_rect(scrap_img, 0, 4, 5, 11, 11, Color("#7d8fa6"), 16, 16)
	_rect(scrap_img, 0, 6, 7, 9, 9, Color("#242c36"), 16, 16)
	_rect(scrap_img, 0, 7, 2, 8, 13, Color("#a3b6cc"), 16, 16)
	_ui_icons["scrap"] = ImageTexture.create_from_image(scrap_img)

	# 16x16 Data Chip
	var chip_img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	chip_img.fill(Color(0, 0, 0, 0))
	_rect(chip_img, 0, 3, 3, 12, 12, Color("#1b2e38"), 16, 16)
	_rect(chip_img, 0, 4, 4, 11, 11, Color("#2d7080"), 16, 16)
	_rect(chip_img, 0, 6, 6, 9, 9, Color("#4ecdc4"), 16, 16)
	for p in [4, 7, 10]:
		_px(chip_img, 0, p, 2, Color("#e8a848"), 16, 16)
		_px(chip_img, 0, p, 13, Color("#e8a848"), 16, 16)
	_ui_icons["data_chips"] = ImageTexture.create_from_image(chip_img)

	# 16x16 Power Cell
	var cell_img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	cell_img.fill(Color(0, 0, 0, 0))
	_rect(cell_img, 0, 5, 2, 10, 3, Color("#7b8c9e"), 16, 16)
	_rect(cell_img, 0, 4, 4, 11, 13, Color("#233040"), 16, 16)
	_rect(cell_img, 0, 5, 5, 10, 12, Color("#4ecdc4"), 16, 16)
	_rect(cell_img, 0, 6, 7, 9, 10, Color("#d4fffb"), 16, 16)
	_ui_icons["power_cells"] = ImageTexture.create_from_image(cell_img)

	# 16x16 Med-Stim
	var stim_img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	stim_img.fill(Color(0, 0, 0, 0))
	_rect(stim_img, 0, 4, 2, 11, 13, Color("#303845"), 16, 16)
	_rect(stim_img, 0, 5, 4, 10, 11, Color("#e04a5d"), 16, 16)
	_rect(stim_img, 0, 7, 5, 8, 10, Color("#ffffff"), 16, 16)
	_rect(stim_img, 0, 6, 7, 9, 8, Color("#ffffff"), 16, 16)
	_ui_icons["med_stims"] = ImageTexture.create_from_image(stim_img)

	# 16x16 Heart (HP) & RAM Bolt & Sidearm Bullet
	var hp_img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	hp_img.fill(Color(0, 0, 0, 0))
	_rect(hp_img, 0, 3, 4, 6, 7, Color("#e04a5d"), 16, 16)
	_rect(hp_img, 0, 9, 4, 12, 7, Color("#e04a5d"), 16, 16)
	_rect(hp_img, 0, 4, 6, 11, 10, Color("#e04a5d"), 16, 16)
	_rect(hp_img, 0, 6, 10, 9, 12, Color("#e04a5d"), 16, 16)
	_rect(hp_img, 0, 7, 12, 8, 13, Color("#e04a5d"), 16, 16)
	_ui_icons["hp"] = ImageTexture.create_from_image(hp_img)

	var ram_img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	ram_img.fill(Color(0, 0, 0, 0))
	_rect(ram_img, 0, 3, 4, 12, 11, Color("#24525e"), 16, 16)
	_rect(ram_img, 0, 4, 5, 11, 10, Color("#4ecdc4"), 16, 16)
	_rect(ram_img, 0, 6, 7, 9, 8, Color("#d4fffb"), 16, 16)
	_ui_icons["ram"] = ImageTexture.create_from_image(ram_img)

	var gun_img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	gun_img.fill(Color(0, 0, 0, 0))
	_rect(gun_img, 0, 3, 6, 12, 9, Color("#56657a"), 16, 16)
	_rect(gun_img, 0, 4, 9, 7, 13, Color("#3a4452"), 16, 16)
	_rect(gun_img, 0, 12, 6, 14, 8, Color("#e8a848"), 16, 16)
	_ui_icons["gun"] = ImageTexture.create_from_image(gun_img)

	# 4x4 repeating CRT scanline overlay texture (used inside Wingman PDA)
	var scan := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	for y in range(4):
		var col := Color(0.0, 0.0, 0.0, 0.16) if (y % 2 == 0) else Color(0.25, 0.78, 0.75, 0.03)
		for x in range(4):
			scan.set_pixel(x, y, col)
	_scanline_tex = ImageTexture.create_from_image(scan)


static func _build_surface_materials() -> void:
	# Wet Reflective Asphalt (#1e2533 base + wet puddle roughness variation)
	var ov_asp := try_load_override_texture("tex_asphalt")
	var asp_tex := ov_asp if ov_asp != null else _make_asphalt_tex()
	var asp_rough_tex := _make_asphalt_roughness_tex()
	_mat_asphalt = _make_surface_mat(asp_tex, 0.24, 0.15)
	_mat_asphalt.roughness_texture = asp_rough_tex

	var ov_deck := try_load_override_texture("tex_deck_grating")
	_mat_deck_grating = _make_surface_mat(ov_deck if ov_deck != null else _make_deck_grating_tex(), 0.56, 0.32)

	var ov_brick := try_load_override_texture("tex_brick")
	_mat_brick = _make_surface_mat(ov_brick if ov_brick != null else _make_brick_tex(), 0.86, 0.04)

	var ov_metal := try_load_override_texture("tex_metal")
	_mat_metal = _make_surface_mat(ov_metal if ov_metal != null else _make_metal_tex(), 0.65, 0.30)

	var ov_conc := try_load_override_texture("tex_concrete")
	_mat_concrete = _make_surface_mat(ov_conc if ov_conc != null else _make_concrete_tex(), 0.84, 0.06)

	var ov_crate := try_load_override_texture("tex_crate")
	_mat_crate = _make_surface_mat(ov_crate if ov_crate != null else _make_crate_tex(), 0.72, 0.20)

	_mat_shutter = _make_surface_mat(_make_shutter_tex(), 0.68, 0.26)

	var ov_sky := try_load_override_texture("tex_skyline_win")
	var win_tex := ov_sky if ov_sky != null else _make_skyline_window_tex(0)
	_mat_skyline_near = _make_skyline_mat(win_tex, Color("#151c29"), 0.72)
	_mat_skyline_mid = _make_skyline_mat(_make_skyline_window_tex(1), Color("#111724"), 0.55)
	_mat_skyline_far = _make_skyline_mat(_make_skyline_window_tex(2), Color("#0d1320"), 0.40)


static func _make_surface_mat(tex: ImageTexture, rough: float, metal: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = rough
	mat.metallic = metal
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.5, 0.5, 0.5)
	return mat


static func _make_skyline_mat(emit_tex: ImageTexture, base_col: Color, emit_energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = base_col
	mat.roughness = 0.90
	mat.emission_enabled = true
	mat.emission_texture = emit_tex
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = emit_energy
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.18, 0.18, 0.18)
	return mat


static func _make_asphalt_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#1e2533")
	for y in range(64):
		for x in range(64):
			var n := (_hash(x, y, 5) - 0.5) * 0.06
			var puddle := _hash(x >> 3, y >> 3, 19)
			var col := base.lightened(maxf(0.0, n)).darkened(maxf(0.0, -n))
			if puddle > 0.65:
				col = col.darkened(0.16)
			if y == 61 or y == 62:
				col = Color("#313a4b") # Subtle road curb stripe
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_asphalt_roughness_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var puddle := _hash(x >> 3, y >> 3, 19)
			var r := 0.14 if puddle > 0.65 else (0.58 + (_hash(x, y, 7) - 0.5) * 0.15)
			img.set_pixel(x, y, Color(r, r, r, 1.0))
	return ImageTexture.create_from_image(img)


static func _make_deck_grating_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#3a4454")
	var slot := Color("#1c232d")
	for y in range(64):
		for x in range(64):
			var col := base
			if y % 16 == 0 or x % 16 == 0:
				col = Color("#5b6b80") # Brighter industrial rim & panel weld lines
			elif (x % 8 < 4) and (y % 8 < 4):
				col = slot
			elif y == 1 or y == 2:
				col = Color("#9b7336") # Subtle safety trim
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_brick_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#322c35")
	var mortar := Color("#1b171e")
	for y in range(64):
		var row := y / 8
		var offset := (row % 2) * 8
		for x in range(64):
			if (y % 8 == 0) or ((x + offset) % 16 == 0):
				img.set_pixel(x, y, mortar)
			else:
				var brick_id := _hash((x + offset) / 16, row, 41)
				var n := (_hash(x, y, 53) - 0.5) * 0.06
				var col := base.lightened(brick_id * 0.15 + maxf(0.0, n)).darkened(maxf(0.0, -n))
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_metal_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#333d4b")
	for y in range(64):
		for x in range(64):
			var n := (_hash(x >> 2, y, 73) - 0.5) * 0.04
			var col := base.lightened(maxf(0.0, n)).darkened(maxf(0.0, -n))
			if x % 32 == 0 or y % 32 == 0:
				col = col.darkened(0.32)
			elif x % 32 == 1 or y % 32 == 1:
				col = col.lightened(0.14)
			if (x % 32 == 4 or x % 32 == 27) and (y % 32 == 4 or y % 32 == 27):
				col = Color("#5d6d82")
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_concrete_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#39424f")
	for y in range(64):
		for x in range(64):
			var n := (_hash(x, y, 89) - 0.5) * 0.07
			var col := base.lightened(maxf(0.0, n)).darkened(maxf(0.0, -n))
			if y % 32 == 0 or x % 32 == 0:
				col = col.darkened(0.25)
			elif y % 32 == 1 or x % 32 == 1:
				col = col.lightened(0.08)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_crate_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#334449")
	for y in range(64):
		for x in range(64):
			var col := base
			if x <= 3 or x >= 60 or y <= 3 or y >= 60:
				col = Color("#1b2328")
			elif x == 4 or y == 4 or x == 59 or y == 59:
				col = Color("#546970")
			elif (x % 8 == 0) and y > 8 and y < 55:
				col = base.darkened(0.22)
			elif y == 28 or y == 29:
				col = Color("#b5843d")
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_shutter_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		var col := Color("#232b36")
		if y % 6 == 0:
			col = Color("#151a22")
		elif y % 6 == 1:
			col = Color("#384352")
		for x in range(64):
			if x <= 2 or x >= 61:
				img.set_pixel(x, y, Color("#181e27"))
			else:
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_skyline_window_tex(seed_off: int) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 1))
	for gy in range(8):
		for gx in range(8):
			var r := _hash(gx, gy, 300 + seed_off * 17)
			if r > 0.62:
				var win_col := Color("#d99b43")
				if r > 0.87:
					win_col = Color("#52a8b8")
				elif r > 0.80 and seed_off > 0:
					win_col = Color("#8f4a7a")
				_rect(img, 0, gx * 8 + 2, gy * 8 + 2, gx * 8 + 5, gy * 8 + 4, win_col, 64, 64)
	return ImageTexture.create_from_image(img)
