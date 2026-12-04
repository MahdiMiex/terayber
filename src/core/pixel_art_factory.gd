class_name PixelArtFactory
extends RefCounted

## Procedural 32px/m pixel-art SpriteFrames, surface, chain-link fence, skyline window,
## and 16x16 UI icon generator with automatic horizontal PNG strip override support.

const OVERRIDE_DIR: String = "res://assets/sprites/"

static var _initialized: bool = false

static var _player_frames: SpriteFrames
static var _enforcer_frames: SpriteFrames
static var _drone_frames: SpriteFrames
static var _kael_frames: SpriteFrames
static var _vex_frames: SpriteFrames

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
static var _mat_fence: StandardMaterial3D
static var _mat_skyline_near: StandardMaterial3D
static var _mat_skyline_mid: StandardMaterial3D
static var _mat_skyline_far: StandardMaterial3D


static func ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_build_sprite_frames()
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


static func get_player_frames() -> SpriteFrames:
	ensure_initialized()
	return _player_frames


static func get_enforcer_frames() -> SpriteFrames:
	ensure_initialized()
	return _enforcer_frames


static func get_drone_frames() -> SpriteFrames:
	ensure_initialized()
	return _drone_frames


static func get_fixer_frames() -> SpriteFrames:
	ensure_initialized()
	return _kael_frames


static func get_ripperdoc_frames() -> SpriteFrames:
	ensure_initialized()
	return _vex_frames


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


static func get_fence_material() -> StandardMaterial3D:
	ensure_initialized()
	return _mat_fence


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


static func _px(img: Image, ox: int, x: int, y: int, col: Color, fw: int = 48, fh: int = 64) -> void:
	if x < 0 or x >= fw or y < 0 or y >= fh:
		return
	img.set_pixel(ox + x, y, col)


static func _rect(img: Image, ox: int, x0: int, y0: int, x1: int, y1: int, col: Color, fw: int = 48, fh: int = 64) -> void:
	for y in range(maxi(0, y0), mini(fh, y1 + 1)):
		for x in range(maxi(0, x0), mini(fw, x1 + 1)):
			img.set_pixel(ox + x, y, col)


static func _slice_strip_into_anim(sf: SpriteFrames, anim_name: String, strip_tex: Texture2D, default_fw: int, fps: float, loop_anim: bool) -> void:
	if sf.has_animation(anim_name):
		sf.remove_animation(anim_name)
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, loop_anim)

	var w := strip_tex.get_width()
	var h := strip_tex.get_height()
	var fw := default_fw
	if h <= 48:
		fw = h if (w % h == 0) else mini(default_fw, w)
	else:
		# Auto-detect 48x64 vs 64x64 strips cleanly
		if w % default_fw == 0:
			fw = default_fw
		elif w % h == 0:
			fw = h
		else:
			fw = mini(default_fw, w)

	var count := maxi(1, w / maxi(1, fw))
	for i in range(count):
		var atlas := AtlasTexture.new()
		atlas.atlas = strip_tex
		atlas.region = Rect2(i * fw, 0, fw, h)
		sf.add_frame(anim_name, atlas)


static func _build_sprite_frames() -> void:
	_player_frames = _create_player_frames()
	_enforcer_frames = _create_enforcer_frames()
	_drone_frames = _create_drone_frames()
	_kael_frames = _create_npc_frames("kael")
	_vex_frames = _create_npc_frames("vex")

	# Build crisp 24x24 head portraits from idle frame 0
	for pair in [["kael", _kael_frames], ["vex", _vex_frames], ["player", _player_frames]]:
		var key: String = pair[0]
		var sf: SpriteFrames = pair[1]
		var frame0 := sf.get_frame_texture("idle", 0)
		var base_img: Image = frame0.get_image()
		var rw := mini(24, base_img.get_width())
		var rh := mini(24, base_img.get_height())
		var rx := maxi(0, (base_img.get_width() - rw) / 2)
		var port_img := base_img.get_region(Rect2i(rx, 4, rw, rh))
		_portraits[key] = ImageTexture.create_from_image(port_img)


static func _create_player_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	var pal := {
		"outline": Color("#090c12"),
		"coat_hi": Color("#4e6480"),
		"coat_mid": Color("#2f3c4f"),
		"coat_lo": Color("#1b2330"),
		"hair": Color("#465266"),
		"skin": Color("#d4a488"),
		"skin_lo": Color("#996a54"),
		"visor": Color("#4ef2ff"),
		"visor_hi": Color("#e0ffff"),
		"pants": Color("#1e2533"),
		"boot": Color("#11151d"),
		"sole": Color("#3f4c61"),
		"belt": Color("#c98842"),
		"pack": Color("#3a4659"),
		"led": Color("#ffb057")
	}

	var anim_specs := [
		{"name": "idle",   "key": "player_idle",   "poses": ["idle_a", "idle_b"],               "fps": 3.0,  "loop": true},
		{"name": "walk",   "key": "player_walk",   "poses": ["walk_1", "walk_2", "walk_3", "walk_4"], "fps": 9.0,  "loop": true},
		{"name": "jump",   "key": "player_jump",   "poses": ["jump"],                           "fps": 6.0,  "loop": false},
		{"name": "attack", "key": "player_attack", "poses": ["atk_1", "atk_2", "atk_3"],        "fps": 14.0, "loop": false},
		{"name": "parry",  "key": "player_parry",  "poses": ["parry_1", "parry_2"],             "fps": 10.0, "loop": false},
		{"name": "dodge",  "key": "player_dodge",  "poses": ["dodge_1", "dodge_2"],             "fps": 10.0, "loop": true},
		{"name": "shoot",  "key": "player_shoot",  "poses": ["shoot_1", "shoot_2"],             "fps": 12.0, "loop": false},
		{"name": "hurt",   "key": "player_hurt",   "poses": ["hurt"],                           "fps": 8.0,  "loop": false}
	]

	for spec in anim_specs:
		var ov := try_load_override_texture(str(spec["key"]))
		var tex: Texture2D = ov if ov != null else _make_tall_strip(spec["poses"], pal, "player")
		_slice_strip_into_anim(sf, str(spec["name"]), tex, 48, float(spec["fps"]), bool(spec["loop"]))
	return sf


static func _create_enforcer_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	var pal := {
		"outline": Color("#120b0e"),
		"coat_hi": Color("#823a48"),
		"coat_mid": Color("#592530"),
		"coat_lo": Color("#30131a"),
		"hair": Color("#343c4a"),
		"skin": Color("#ba8b72"),
		"skin_lo": Color("#825947"),
		"visor": Color("#ff4256"),
		"visor_hi": Color("#ffc2c9"),
		"pants": Color("#1d2029"),
		"boot": Color("#11131a"),
		"sole": Color("#4d333b"),
		"belt": Color("#788699"),
		"pack": Color("#3a4250"),
		"led": Color("#ff4256")
	}

	var anim_specs := [
		{"name": "idle",    "key": "enforcer_idle",    "poses": ["idle_a", "idle_b"],               "fps": 3.0, "loop": true},
		{"name": "walk",    "key": "enforcer_walk",    "poses": ["walk_1", "walk_2", "walk_3", "walk_4"], "fps": 7.5, "loop": true},
		{"name": "attack",  "key": "enforcer_attack",  "poses": ["atk_1", "atk_2"],                 "fps": 8.0, "loop": false},
		{"name": "stunned", "key": "enforcer_stunned", "poses": ["hurt", "stun_b"],                 "fps": 6.0, "loop": true},
		{"name": "hurt",    "key": "enforcer_hurt",    "poses": ["hurt"],                           "fps": 8.0, "loop": false}
	]

	for spec in anim_specs:
		var ov := try_load_override_texture(str(spec["key"]))
		var tex: Texture2D = ov if ov != null else _make_tall_strip(spec["poses"], pal, "enforcer")
		_slice_strip_into_anim(sf, str(spec["name"]), tex, 48, float(spec["fps"]), bool(spec["loop"]))
	return sf


static func _create_npc_frames(npc_id: String) -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	var pal := {
		"outline": Color("#0b0e12"),
		"coat_hi": Color("#546650") if npc_id == "kael" else Color("#7a303d"),
		"coat_mid": Color("#384536") if npc_id == "kael" else Color("#521e28"),
		"coat_lo": Color("#1f261e") if npc_id == "kael" else Color("#2e1016"),
		"hair": Color("#524a3f") if npc_id == "kael" else Color("#7f8c9e"),
		"skin": Color("#c9997c"),
		"skin_lo": Color("#8f644f"),
		"visor": Color("#ffb057") if npc_id == "kael" else Color("#43f0b8"),
		"visor_hi": Color("#ffe7bd") if npc_id == "kael" else Color("#c7ffed"),
		"pants": Color("#1c2026"),
		"boot": Color("#111419"),
		"sole": Color("#3b424d"),
		"belt": Color("#a87442"),
		"pack": Color("#3c4452"),
		"led": Color("#ffb057") if npc_id == "kael" else Color("#43f0b8")
	}

	var key := npc_id + "_idle"
	var ov := try_load_override_texture(key)
	var tex: Texture2D = ov if ov != null else _make_tall_strip(["idle_a", "idle_b"], pal, npc_id)
	_slice_strip_into_anim(sf, "idle", tex, 48, 2.5, true)
	return sf


static func _create_drone_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	var specs := [
		{"name": "idle",    "key": "drone_idle",    "frames": [0, 1], "fps": 5.0, "loop": true},
		{"name": "attack",  "key": "drone_attack",  "frames": [2, 3], "fps": 8.0, "loop": true},
		{"name": "stunned", "key": "drone_stunned", "frames": [4],    "fps": 6.0, "loop": true},
		{"name": "hurt",    "key": "drone_hurt",    "frames": [4],    "fps": 6.0, "loop": false}
	]

	for s in specs:
		var ov := try_load_override_texture(str(s["key"]))
		var tex: Texture2D = ov if ov != null else _make_drone_strip(s["frames"])
		_slice_strip_into_anim(sf, str(s["name"]), tex, 32, float(s["fps"]), bool(s["loop"]))
	return sf


static func _make_tall_strip(poses: Array, pal: Dictionary, role: String) -> ImageTexture:
	# Sleek 48x64 humanoid proportions (centered around x=24, feet cleanly at y=63)
	var fw := 48
	var fh := 64
	var img := Image.create(fw * poses.size(), fh, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in range(poses.size()):
		_draw_sleek_humanoid(img, i * fw, str(poses[i]), pal, role)
	return ImageTexture.create_from_image(img)


static func _draw_sleek_humanoid(img: Image, ox: int, pose: String, p: Dictionary, role: String) -> void:
	var bob := 0
	var lean := 0
	var l_step := 0
	var r_step := 0
	var arm_dx := 0
	var arm_dy := 0

	match pose:
		"idle_b":
			bob = 1
		"walk_1":
			bob = -1; l_step = -4; r_step = 4; arm_dx = 3
		"walk_2":
			bob = 0; l_step = -1; r_step = 1; arm_dx = 1
		"walk_3":
			bob = -1; l_step = 4; r_step = -4; arm_dx = -3
		"walk_4":
			bob = 0; l_step = 1; r_step = -1; arm_dx = -1
		"jump":
			bob = -3; l_step = -3; r_step = 4; arm_dy = -4
		"atk_1":
			bob = 1; lean = 2; l_step = -3; r_step = 4; arm_dx = 5; arm_dy = -2
		"atk_2":
			bob = 1; lean = 4; l_step = -4; r_step = 6; arm_dx = 8; arm_dy = 0
		"atk_3":
			bob = 0; lean = 3; l_step = -2; r_step = 5; arm_dx = 6; arm_dy = 2
		"parry_1", "parry_2":
			bob = 1; lean = -1; arm_dx = 4; arm_dy = -4
		"dodge_1", "dodge_2":
			# Sleek crouched forward dash silhouette
			var dy := 0 if pose == "dodge_1" else 2
			_rect(img, ox, 10, 40 + dy, 35, 56 + dy, p["outline"])
			_rect(img, ox, 11, 41 + dy, 33, 54 + dy, p["coat_mid"])
			_rect(img, ox, 12, 41 + dy, 28, 45 + dy, p["coat_hi"])
			_rect(img, ox, 28, 42 + dy, 35, 46 + dy, p["visor"])
			_rect(img, ox, 31, 42 + dy, 35, 44 + dy, p["visor_hi"])
			_rect(img, ox, 11, 56, 17, 62, p["boot"])
			_rect(img, ox, 26, 56, 33, 62, p["boot"])
			_rect(img, ox, 11, 62, 17, 63, p["sole"])
			_rect(img, ox, 26, 62, 33, 63, p["sole"])
			return
		"shoot_1", "shoot_2":
			lean = 2; l_step = -2; r_step = 3; arm_dx = 7; arm_dy = -2
		"hurt", "stun_b":
			bob = 2; lean = -3 if pose == "hurt" else -1; arm_dy = 2

	# Slender articulated legs & boots (feet on y=63)
	var lx := 18 + l_step
	var rx := 25 + r_step
	var l_fy := 63 if pose != "jump" else 59
	var r_fy := 63 if pose != "jump" else 57

	_rect(img, ox, lx - 1, 41 + bob, lx + 4, l_fy, p["outline"])
	_rect(img, ox, lx, 42 + bob, lx + 3, l_fy - 6, p["pants"])
	_rect(img, ox, lx, l_fy - 5, lx + 4, l_fy - 1, p["boot"])
	_rect(img, ox, lx, l_fy, lx + 4, l_fy, p["sole"])

	_rect(img, ox, rx - 1, 41 + bob, rx + 4, r_fy, p["outline"])
	_rect(img, ox, rx, 42 + bob, rx + 3, r_fy - 6, p["pants"])
	_rect(img, ox, rx, r_fy - 5, rx + 4, r_fy - 1, p["boot"])
	_rect(img, ox, rx, r_fy, rx + 4, r_fy, p["sole"])

	# Tech backpack / shoulder rig
	_rect(img, ox, 13 + lean, 22 + bob, 18 + lean, 36 + bob, p["outline"])
	_rect(img, ox, 14 + lean, 23 + bob, 17 + lean, 35 + bob, p["pack"])
	_px(img, ox, 15 + lean, 25 + bob, p["led"])
	_px(img, ox, 15 + lean, 26 + bob, p["led"])

	# Tapered trenchcoat torso & swaying coat tails
	_rect(img, ox, 17 + lean, 20 + bob, 30 + lean, 45 + bob, p["outline"])
	_rect(img, ox, 18 + lean, 21 + bob, 29 + lean, 44 + bob, p["coat_mid"])
	_rect(img, ox, 18 + lean, 21 + bob, 22 + lean, 37 + bob, p["coat_hi"])
	_rect(img, ox, 26 + lean, 23 + bob, 29 + lean, 43 + bob, p["coat_lo"])
	_rect(img, ox, 16 + lean, 37 + bob, 31 + lean, 46 + bob, p["coat_lo"])

	# High collar + belt buckle
	_rect(img, ox, 19 + lean, 18 + bob, 28 + lean, 22 + bob, p["coat_hi"])
	_rect(img, ox, 18 + lean, 33 + bob, 29 + lean, 35 + bob, p["outline"])
	_rect(img, ox, 24 + lean, 33 + bob, 27 + lean, 35 + bob, p["belt"])

	# Sculpted head, hood/hair & glowing visor
	_rect(img, ox, 18 + lean, 6 + bob, 29 + lean, 19 + bob, p["outline"])
	_rect(img, ox, 19 + lean, 7 + bob, 28 + lean, 12 + bob, p["hair"])
	_rect(img, ox, 20 + lean, 12 + bob, 28 + lean, 18 + bob, p["skin"])
	_rect(img, ox, 20 + lean, 16 + bob, 23 + lean, 18 + bob, p["skin_lo"])

	if role == "player" or role == "enforcer":
		_rect(img, ox, 18 + lean, 7 + bob, 25 + lean, 17 + bob, p["coat_mid"])
		_rect(img, ox, 19 + lean, 7 + bob, 24 + lean, 9 + bob, p["coat_hi"])
		_rect(img, ox, 23 + lean, 11 + bob, 29 + lean, 14 + bob, p["outline"])
		_rect(img, ox, 24 + lean, 12 + bob, 29 + lean, 13 + bob, p["visor"])
		_px(img, ox, 28 + lean, 12 + bob, p["visor_hi"])
	elif role == "kael":
		_rect(img, ox, 16 + lean, 9 + bob, 31 + lean, 10 + bob, p["coat_lo"])
		_rect(img, ox, 18 + lean, 6 + bob, 28 + lean, 9 + bob, p["coat_hi"])
		_rect(img, ox, 25 + lean, 12 + bob, 28 + lean, 13 + bob, p["visor"])
		_px(img, ox, 27 + lean, 12 + bob, p["visor_hi"])
	else:
		_rect(img, ox, 23 + lean, 11 + bob, 29 + lean, 14 + bob, p["outline"])
		_rect(img, ox, 25 + lean, 12 + bob, 28 + lean, 13 + bob, p["visor"])

	# Forward arm & weapon silhouettes
	var ax := 24 + lean + arm_dx
	var ay := 23 + bob + arm_dy
	_rect(img, ox, ax - 1, ay - 1, ax + 4, ay + 11, p["outline"])
	_rect(img, ox, ax, ay, ax + 3, ay + 8, p["coat_hi"])
	_rect(img, ox, ax, ay + 8, ax + 3, ay + 10, p["skin"])

	if role == "player":
		if pose == "atk_1" or pose == "atk_2" or pose == "atk_3":
			var reach := 45 if pose == "atk_2" else 41
			_rect(img, ox, ax + 3, ay + 4, reach, ay + 7, Color("#4ef2ff"))
			_rect(img, ox, ax + 7, ay + 2, reach + 2, ay + 5, Color("#e0ffff"))
		elif pose == "parry_1" or pose == "parry_2":
			_rect(img, ox, ax + 3, 14, ax + 6, 36, Color("#ffd84d"))
			_rect(img, ox, ax + 4, 16, ax + 7, 33, Color("#7ef6ff"))
		elif pose == "shoot_1" or pose == "shoot_2":
			_rect(img, ox, ax + 2, ay + 5, ax + 9, ay + 8, Color("#4b586b"))
			if pose == "shoot_1":
				_rect(img, ox, ax + 9, ay + 4, ax + 14, ay + 8, Color("#ffb64d"))
				_rect(img, ox, ax + 10, ay + 5, ax + 15, ay + 7, Color("#fff3bd"))
	elif role == "enforcer":
		if pose == "atk_1" or pose == "atk_2":
			_rect(img, ox, ax + 1, ay - 13, ax + 4, ay + 4, Color("#8894a6"))
			_rect(img, ox, ax + 1, ay - 15, ax + 5, ay - 9, Color("#ff5b42"))
		else:
			_rect(img, ox, ax + 1, ay + 6, ax + 4, ay + 17, Color("#6b7685"))
			if pose == "stun_b":
				_rect(img, ox, 16, 8, 19, 10, Color("#ffd84d"))
				_rect(img, ox, 29, 11, 32, 13, Color("#4ef2ff"))


static func _make_drone_strip(frame_modes: Array) -> ImageTexture:
	var img := Image.create(32 * frame_modes.size(), 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in range(frame_modes.size()):
		var ox := i * 32
		var mode := int(frame_modes[i])
		var bob := 1 if (mode == 1 or mode == 3) else 0
		var eye := Color("#46e5ff")
		if mode == 2 or mode == 3:
			eye = Color("#ff3548")
		elif mode == 4:
			eye = Color("#464e59")

		_rect(img, ox, 5, 7 + bob, 26, 21 + bob, Color("#131820"), 32, 32)
		_rect(img, ox, 6, 8 + bob, 25, 20 + bob, Color("#303947"), 32, 32)
		_rect(img, ox, 8, 6 + bob, 23, 9 + bob, Color("#55647a"), 32, 32)
		_rect(img, ox, 6, 12 + bob, 25, 17 + bob, Color("#131820"), 32, 32)
		_rect(img, ox, 12, 13 + bob, 22, 16 + bob, eye, 32, 32)
		_rect(img, ox, 4, 18 + bob, 8, 24 + bob, Color("#131820"), 32, 32)
		_rect(img, ox, 23, 18 + bob, 27, 24 + bob, Color("#131820"), 32, 32)
		if mode != 4:
			_rect(img, ox, 5, 25 + bob, 7, 28 + bob, Color("#ffb057"), 32, 32)
			_rect(img, ox, 24, 25 + bob, 26, 28 + bob, Color("#ffb057"), 32, 32)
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
	for s in [Vector2i(5, 10), Vector2i(12, 5), Vector2i(19, 11), Vector2i(11, 17)]:
		_rect(img, 0, s.x - 2, s.y, s.x + 2, s.y, Color("#46e5ff"), 24, 24)
		_rect(img, 0, s.x, s.y - 2, s.x, s.y + 2, Color("#ffe24a"), 24, 24)
	return ImageTexture.create_from_image(img)


static func _build_ui_icons() -> void:
	_ui_icons.clear()

	var scrap_img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	scrap_img.fill(Color(0, 0, 0, 0))
	_rect(scrap_img, 0, 3, 4, 12, 12, Color("#4d5b6e"), 16, 16)
	_rect(scrap_img, 0, 4, 5, 11, 11, Color("#7d8fa6"), 16, 16)
	_rect(scrap_img, 0, 6, 7, 9, 9, Color("#242c36"), 16, 16)
	_rect(scrap_img, 0, 7, 2, 8, 13, Color("#a3b6cc"), 16, 16)
	_ui_icons["scrap"] = ImageTexture.create_from_image(scrap_img)

	var chip_img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	chip_img.fill(Color(0, 0, 0, 0))
	_rect(chip_img, 0, 3, 3, 12, 12, Color("#1b2e38"), 16, 16)
	_rect(chip_img, 0, 4, 4, 11, 11, Color("#2d7080"), 16, 16)
	_rect(chip_img, 0, 6, 6, 9, 9, Color("#4ecdc4"), 16, 16)
	for p in [4, 7, 10]:
		_px(chip_img, 0, p, 2, Color("#e8a848"), 16, 16)
		_px(chip_img, 0, p, 13, Color("#e8a848"), 16, 16)
	_ui_icons["data_chips"] = ImageTexture.create_from_image(chip_img)

	var cell_img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	cell_img.fill(Color(0, 0, 0, 0))
	_rect(cell_img, 0, 5, 2, 10, 3, Color("#7b8c9e"), 16, 16)
	_rect(cell_img, 0, 4, 4, 11, 13, Color("#233040"), 16, 16)
	_rect(cell_img, 0, 5, 5, 10, 12, Color("#4ecdc4"), 16, 16)
	_rect(cell_img, 0, 6, 7, 9, 10, Color("#d4fffb"), 16, 16)
	_ui_icons["power_cells"] = ImageTexture.create_from_image(cell_img)

	var stim_img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	stim_img.fill(Color(0, 0, 0, 0))
	_rect(stim_img, 0, 4, 2, 11, 13, Color("#303845"), 16, 16)
	_rect(stim_img, 0, 5, 4, 10, 11, Color("#e04a5d"), 16, 16)
	_rect(stim_img, 0, 7, 5, 8, 10, Color("#ffffff"), 16, 16)
	_rect(stim_img, 0, 6, 7, 9, 8, Color("#ffffff"), 16, 16)
	_ui_icons["med_stims"] = ImageTexture.create_from_image(stim_img)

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

	var scan := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	for y in range(4):
		var col := Color(0.0, 0.0, 0.0, 0.16) if (y % 2 == 0) else Color(0.25, 0.78, 0.75, 0.03)
		for x in range(4):
			scan.set_pixel(x, y, col)
	_scanline_tex = ImageTexture.create_from_image(scan)


static func _build_surface_materials() -> void:
	# Wet Reflective Asphalt (#1a212d base + wet puddle roughness 0.08..0.55 for SSR)
	var ov_asp := try_load_override_texture("tex_asphalt")
	var asp_tex := ov_asp if ov_asp != null else _make_asphalt_tex()
	_mat_asphalt = _make_surface_mat(asp_tex, 1.0, 0.18)
	_mat_asphalt.roughness_texture = _make_asphalt_roughness_tex()

	var ov_deck := try_load_override_texture("tex_deck_grating")
	_mat_deck_grating = _make_surface_mat(ov_deck if ov_deck != null else _make_deck_grating_tex(), 0.52, 0.32)

	var ov_brick := try_load_override_texture("tex_brick")
	_mat_brick = _make_surface_mat(ov_brick if ov_brick != null else _make_brick_tex(), 0.86, 0.04)

	var ov_metal := try_load_override_texture("tex_metal")
	_mat_metal = _make_surface_mat(ov_metal if ov_metal != null else _make_metal_tex(), 0.62, 0.30)

	var ov_conc := try_load_override_texture("tex_concrete")
	_mat_concrete = _make_surface_mat(ov_conc if ov_conc != null else _make_concrete_tex(), 0.82, 0.06)

	var ov_crate := try_load_override_texture("tex_crate")
	_mat_crate = _make_surface_mat(ov_crate if ov_crate != null else _make_crate_tex(), 0.70, 0.22)

	_mat_shutter = _make_surface_mat(_make_shutter_tex(), 0.66, 0.28)

	# Chain-link alpha-cut fence material
	var ov_fence := try_load_override_texture("tex_fence")
	var fence_tex := ov_fence if ov_fence != null else _make_fence_tex()
	_mat_fence = StandardMaterial3D.new()
	_mat_fence.albedo_texture = fence_tex
	_mat_fence.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mat_fence.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_mat_fence.alpha_scissor_threshold = 0.5
	_mat_fence.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_fence.roughness = 0.7
	_mat_fence.metallic = 0.35
	_mat_fence.uv1_triplanar = true
	_mat_fence.uv1_world_triplanar = true
	_mat_fence.uv1_scale = Vector3(1.0, 1.0, 1.0)

	var ov_sky := try_load_override_texture("tex_skyline_win")
	var win_tex := ov_sky if ov_sky != null else _make_skyline_window_tex(0)
	_mat_skyline_near = _make_skyline_mat(win_tex, Color("#111722"), 0.72)
	_mat_skyline_mid = _make_skyline_mat(_make_skyline_window_tex(1), Color("#0d121c"), 0.55)
	_mat_skyline_far = _make_skyline_mat(_make_skyline_window_tex(2), Color("#0a0f18"), 0.40)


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
	mat.roughness = 0.92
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
	var base := Color("#1a212d")
	for y in range(64):
		for x in range(64):
			var n := (_hash(x, y, 5) - 0.5) * 0.06
			var puddle := _hash(x >> 3, y >> 3, 19)
			var col := base.lightened(maxf(0.0, n)).darkened(maxf(0.0, -n))
			if puddle > 0.58:
				col = col.darkened(0.18)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_asphalt_roughness_tex() -> ImageTexture:
	# Oscillates between 0.08 in wet puddles and 0.55 on damp asphalt
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var puddle := _hash(x >> 3, y >> 3, 19)
			var r := 0.08 if puddle > 0.58 else (0.52 + (_hash(x, y, 7) - 0.5) * 0.08)
			img.set_pixel(x, y, Color(r, r, r, 1.0))
	return ImageTexture.create_from_image(img)


static func _make_deck_grating_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#3a4454")
	var slot := Color("#1a212b")
	for y in range(64):
		for x in range(64):
			var col := base
			if y % 16 == 0 or x % 16 == 0:
				col = Color("#617288")
			elif (x % 8 < 4) and (y % 8 < 4):
				col = slot
			elif y == 1 or y == 2:
				col = Color("#a87b39")
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_brick_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#2e2832")
	var mortar := Color("#19151c")
	for y in range(64):
		var row := y / 8
		var offset := (row % 2) * 8
		for x in range(64):
			if (y % 8 == 0) or ((x + offset) % 16 == 0):
				img.set_pixel(x, y, mortar)
			else:
				var brick_id := _hash((x + offset) / 16, row, 41)
				var n := (_hash(x, y, 53) - 0.5) * 0.06
				var col := base.lightened(brick_id * 0.14 + maxf(0.0, n)).darkened(maxf(0.0, -n))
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
	var base := Color("#38424f")
	for y in range(64):
		for x in range(64):
			var n := (_hash(x, y, 89) - 0.5) * 0.07
			var col := base.lightened(maxf(0.0, n)).darkened(maxf(0.0, -n))
			if y % 32 == 0 or x % 32 == 0:
				col = col.darkened(0.24)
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


static func _make_fence_tex() -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var wire := Color("#506073")
	var dark := Color("#28313d")
	for y in range(32):
		for x in range(32):
			var d1 := (x + y) % 8
			var d2 := (x - y + 32) % 8
			if d1 == 0 or d2 == 0:
				img.set_pixel(x, y, wire)
			elif d1 == 1 or d2 == 1:
				img.set_pixel(x, y, dark)
	return ImageTexture.create_from_image(img)


static func _make_skyline_window_tex(seed_off: int) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 1))
	for gy in range(8):
		for gx in range(8):
			var r := _hash(gx, gy, 300 + seed_off * 17)
			if r > 0.68:
				var win_col := Color("#d99b43")
				if r > 0.89:
					win_col = Color("#4ecdc4")
				elif r > 0.83 and seed_off > 0:
					win_col = Color("#7d406b")
				_rect(img, 0, gx * 8 + 2, gy * 8 + 2, gx * 8 + 5, gy * 8 + 4, win_col, 64, 64)
	return ImageTexture.create_from_image(img)
