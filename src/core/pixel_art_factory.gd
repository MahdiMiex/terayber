class_name PixelArtFactory
extends RefCounted

## Procedural 32 pixels/meter (pixel_size = 0.03125) pixel-art texture, spritesheet,
## telegraph icon, and architectural surface material generator.

static var _initialized: bool = false

static var _player_sheet: ImageTexture
static var _enforcer_sheet: ImageTexture
static var _drone_sheet: ImageTexture
static var _fixer_sheet: ImageTexture
static var _ripperdoc_sheet: ImageTexture

static var _portraits: Dictionary = {}
static var _icon_yellow_bolt: ImageTexture
static var _icon_red_bolt: ImageTexture
static var _icon_stun_stars: ImageTexture

static var _mat_asphalt: StandardMaterial3D
static var _mat_brick: StandardMaterial3D
static var _mat_metal: StandardMaterial3D
static var _mat_concrete: StandardMaterial3D
static var _mat_crate: StandardMaterial3D


static func ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_build_character_sheets()
	_build_telegraph_icons()
	_build_surface_materials()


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


static func _hash(x: int, y: int, seed_val: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_val * 1442695041) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xffff) / 65535.0


static func _put_rect(img: Image, ox: int, x0: int, y0: int, x1: int, y1: int, col: Color, fw: int = 32, fh: int = 64) -> void:
	for y in range(maxi(0, y0), mini(fh, y1 + 1)):
		for x in range(maxi(0, x0), mini(fw, x1 + 1)):
			img.set_pixel(ox + x, y, col)


static func _build_character_sheets() -> void:
	_player_sheet = _make_player_sheet()
	_enforcer_sheet = _make_enforcer_sheet()
	_drone_sheet = _make_drone_sheet()
	_fixer_sheet = _make_npc_sheet(Color("#2d362d"), Color("#3c473b"), Color("#ffae52"), true)
	_ripperdoc_sheet = _make_npc_sheet(Color("#4a1b24"), Color("#6b2633"), Color("#43f0b8"), false)

	var kael_img := _fixer_sheet.get_image().get_region(Rect2i(6, 7, 20, 20))
	_portraits["kael"] = ImageTexture.create_from_image(kael_img)
	var vex_img := _ripperdoc_sheet.get_image().get_region(Rect2i(6, 7, 20, 20))
	_portraits["vex"] = ImageTexture.create_from_image(vex_img)
	var player_img := _player_sheet.get_image().get_region(Rect2i(6, 7, 20, 20))
	_portraits["player"] = ImageTexture.create_from_image(player_img)


static func _make_player_sheet() -> ImageTexture:
	# 8 frames of 32x64: 0=Idle, 1=WalkA, 2=WalkB, 3=Jump, 4=Attack, 5=Parry, 6=Dodge, 7=Shoot
	var img := Image.create(32 * 8, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	for f in range(8):
		var ox := f * 32
		var bob := 0
		var leg_l := 0
		var leg_r := 0
		var lean := 0
		if f == 1:
			bob = -1
			leg_l = -3
			leg_r = 3
		elif f == 2:
			bob = 0
			leg_l = 3
			leg_r = -3
		elif f == 3:
			bob = -2
			leg_l = -1
			leg_r = 2
		elif f == 4:
			bob = 1
			lean = 2
			leg_l = -2
			leg_r = 3
		elif f == 5:
			bob = 1
			lean = -1
		elif f == 6:
			bob = 10 # Crouched dodge roll
			lean = 2
		elif f == 7:
			bob = 0
			lean = 1

		_draw_humanoid_base(
			img, ox, bob, leg_l, leg_r, lean,
			Color("#212936"), Color("#334054"), Color("#151a24"),
			Color("#46e5ff"), Color("#8e592d"), f == 6
		)

		# Frame-specific weapon/pose overlays
		if f == 4:
			# Melee slash arc + illuminated cyan blade
			_put_rect(img, ox, 20, 26, 30, 28, Color("#56f0ff"))
			_put_rect(img, ox, 25, 22, 31, 32, Color("#d4fbff"))
		elif f == 5:
			# Parry defensive guard + bright ward flash
			_put_rect(img, ox, 19, 17, 22, 37, Color("#ffcf56"))
			_put_rect(img, ox, 20, 19, 24, 34, Color("#7ef6ff"))
		elif f == 7:
			# Extended sidearm pistol + bright muzzle flash
			_put_rect(img, ox, 18, 25, 24, 27, Color("#495566"))
			_put_rect(img, ox, 24, 24, 29, 27, Color("#ffbe5e"))
			_put_rect(img, ox, 26, 25, 31, 26, Color("#fff2b2"))

	return ImageTexture.create_from_image(img)


static func _make_enforcer_sheet() -> ImageTexture:
	# 5 frames of 32x64: 0=Idle, 1=WalkA, 2=WalkB, 3=Windup/Swing, 4=Stunned
	var img := Image.create(32 * 5, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	for f in range(5):
		var ox := f * 32
		var bob := 0
		var leg_l := 0
		var leg_r := 0
		var lean := 0
		if f == 1:
			bob = -1
			leg_l = -2
			leg_r = 2
		elif f == 2:
			leg_l = 2
			leg_r = -2
		elif f == 3:
			bob = -1
			lean = 2
		elif f == 4:
			bob = 3
			lean = -2

		_draw_humanoid_base(
			img, ox, bob, leg_l, leg_r, lean,
			Color("#3d1f26"), Color("#5c2d37"), Color("#241116"),
			Color("#ff4256"), Color("#596370"), false
		)

		# Heavy cyber-baton
		if f == 3:
			_put_rect(img, ox, 20, 14, 24, 32, Color("#8894a6"))
			_put_rect(img, ox, 21, 12, 25, 18, Color("#ff6842"))
		else:
			_put_rect(img, ox, 19 + lean, 28 + bob, 22 + lean, 40 + bob, Color("#6b7685"))
			if f == 4:
				# Glitch spark pixels when stunned
				_put_rect(img, ox, 9, 10, 11, 11, Color("#ffd84d"))
				_put_rect(img, ox, 21, 13, 23, 14, Color("#46e5ff"))

	return ImageTexture.create_from_image(img)


static func _draw_humanoid_base(
	img: Image,
	ox: int,
	bob: int,
	leg_l: int,
	leg_r: int,
	lean: int,
	coat: Color,
	coat_hi: Color,
	coat_lo: Color,
	visor: Color,
	belt: Color,
	crouched: bool
) -> void:
	var boot := Color("#101319")
	var pants := Color("#181d26")
	var mask := Color("#0d1017")

	if crouched:
		_put_rect(img, ox, 9, 44, 22, 57, coat)
		_put_rect(img, ox, 10, 42, 20, 47, coat_hi)
		_put_rect(img, ox, 15, 44, 22, 46, visor)
		_put_rect(img, ox, 10, 58, 15, 63, boot)
		_put_rect(img, ox, 18, 58, 23, 63, boot)
		return

	# Boots & legs (feet end at y=63)
	var fl_y := mini(63, 62 + clampi(leg_l, -3, 0))
	var fr_y := mini(63, 62 + clampi(leg_r, -3, 0))
	_put_rect(img, ox, 11 + clampi(leg_l, -3, 3), 45 + bob, 14 + clampi(leg_l, -3, 3), fl_y - 3, pants)
	_put_rect(img, ox, 10 + clampi(leg_l, -3, 3), fl_y - 2, 15 + clampi(leg_l, -3, 3), fl_y + 1, boot)

	_put_rect(img, ox, 17 + clampi(leg_r, -3, 3), 45 + bob, 20 + clampi(leg_r, -3, 3), fr_y - 3, pants)
	_put_rect(img, ox, 17 + clampi(leg_r, -3, 3), fr_y - 2, 22 + clampi(leg_r, -3, 3), fr_y + 1, boot)

	# Coat torso
	_put_rect(img, ox, 10 + lean, 23 + bob, 21 + lean, 46 + bob, coat)
	_put_rect(img, ox, 9 + lean, 40 + bob, 22 + lean, 48 + bob, coat_lo)
	_put_rect(img, ox, 11 + lean, 24 + bob, 14 + lean, 38 + bob, coat_hi)
	_put_rect(img, ox, 10 + lean, 36 + bob, 21 + lean, 38 + bob, mask)
	_put_rect(img, ox, 15 + lean, 36 + bob, 18 + lean, 38 + bob, belt)

	# Head & visor
	_put_rect(img, ox, 10 + lean, 9 + bob, 21 + lean, 22 + bob, coat)
	_put_rect(img, ox, 11 + lean, 10 + bob, 18 + lean, 12 + bob, coat_hi)
	_put_rect(img, ox, 13 + lean, 14 + bob, 21 + lean, 20 + bob, mask)
	_put_rect(img, ox, 16 + lean, 15 + bob, 21 + lean, 17 + bob, visor)


static func _make_drone_sheet() -> ImageTexture:
	# 3 frames of 32x32 = 96x32: 0=Hover, 1=Laser Charge, 2=Stunned/Hacked
	var img := Image.create(32 * 3, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	for f in range(3):
		var ox := f * 32
		var hull := Color("#2c3440")
		var hi := Color("#4b586b")
		var dark := Color("#161b22")
		var eye := Color("#3de2f5")
		if f == 1:
			eye = Color("#ff3548")
		elif f == 2:
			eye = Color("#4d5561")

		_put_rect(img, ox, 6, 8, 25, 20, hull, 32, 32)
		_put_rect(img, ox, 8, 6, 23, 8, hi, 32, 32)
		_put_rect(img, ox, 5, 11, 26, 17, dark, 32, 32)
		_put_rect(img, ox, 12, 12, 22, 16, eye, 32, 32)
		# Thruster pods
		_put_rect(img, ox, 4, 18, 8, 24, dark, 32, 32)
		_put_rect(img, ox, 23, 18, 27, 24, dark, 32, 32)
		if f != 2:
			_put_rect(img, ox, 5, 25, 7, 27, Color("#ffae52"), 32, 32)
			_put_rect(img, ox, 24, 25, 26, 27, Color("#ffae52"), 32, 32)
		else:
			_put_rect(img, ox, 8, 9, 10, 11, Color("#ffd84d"), 32, 32)
			_put_rect(img, ox, 20, 18, 23, 19, Color("#46e5ff"), 32, 32)

	return ImageTexture.create_from_image(img)


static func _make_npc_sheet(coat: Color, hi: Color, visor: Color, has_hat: bool) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	for f in range(2):
		var ox := f * 32
		var bob := 0 if f == 0 else 1
		_draw_humanoid_base(
			img, ox, bob, 0, 0, 0,
			coat, hi, coat.darkened(0.35), visor, Color("#85663a"), false
		)
		if has_hat:
			_put_rect(img, ox, 8, 8 + bob, 23, 11 + bob, coat.darkened(0.25))
		else:
			# Surgical pack accent for Ripperdoc
			_put_rect(img, ox, 7, 25 + bob, 9, 36 + bob, Color("#3a4452"))
	return ImageTexture.create_from_image(img)


static func _build_telegraph_icons() -> void:
	_icon_yellow_bolt = _make_bolt_icon(Color("#ffe24a"), Color("#ff9f1c"))
	_icon_red_bolt = _make_bolt_icon(Color("#ff3b4e"), Color("#8c0c1c"))
	_icon_stun_stars = _make_stun_icon()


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
		_put_rect(img, 0, p.x - 1, p.y - 1, p.x + 1, p.y + 1, edge, 24, 24)
	for p in coords:
		_put_rect(img, 0, p.x, p.y, p.x, p.y + 1, core, 24, 24)
	return ImageTexture.create_from_image(img)


static func _make_stun_icon() -> ImageTexture:
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var stars := [Vector2i(5, 10), Vector2i(12, 5), Vector2i(19, 11), Vector2i(11, 17)]
	for s in stars:
		_put_rect(img, 0, s.x - 2, s.y, s.x + 2, s.y, Color("#46e5ff"), 24, 24)
		_put_rect(img, 0, s.x, s.y - 2, s.x, s.y + 2, Color("#ffe24a"), 24, 24)
	return ImageTexture.create_from_image(img)


static func _build_surface_materials() -> void:
	_mat_asphalt = _make_surface_mat(_make_asphalt_tex(), 0.28, 0.14)
	_mat_brick = _make_surface_mat(_make_brick_tex(), 0.88, 0.04)
	_mat_metal = _make_surface_mat(_make_metal_tex(), 0.72, 0.28)
	_mat_concrete = _make_surface_mat(_make_concrete_tex(), 0.86, 0.05)
	_mat_crate = _make_surface_mat(_make_crate_tex(), 0.76, 0.18)


static func _make_surface_mat(tex: ImageTexture, rough: float, metal: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = rough
	mat.metallic = metal
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.5, 0.5, 0.5) # 64px texture across 2m -> exact 32 px/m!
	return mat


static func _make_asphalt_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#171c24")
	for y in range(64):
		for x in range(64):
			var n := (_hash(x, y, 5) - 0.5) * 0.06
			var puddle := _hash(x >> 3, y >> 3, 19)
			var col := base.lightened(maxf(0.0, n)).darkened(maxf(0.0, -n))
			if puddle > 0.72:
				col = col.darkened(0.22)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_brick_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#2b262c")
	var mortar := Color("#18151a")
	for y in range(64):
		var row := y / 8
		var offset := (row % 2) * 8
		for x in range(64):
			var is_mortar := (y % 8 == 0) or ((x + offset) % 16 == 0)
			if is_mortar:
				img.set_pixel(x, y, mortar)
			else:
				var brick_id := _hash((x + offset) / 16, row, 41)
				var n := (_hash(x, y, 53) - 0.5) * 0.07
				var col := base.lightened(brick_id * 0.14 + maxf(0.0, n)).darkened(maxf(0.0, -n))
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_metal_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#28303b")
	for y in range(64):
		for x in range(64):
			var n := (_hash(x >> 2, y, 73) - 0.5) * 0.04
			var col := base.lightened(maxf(0.0, n)).darkened(maxf(0.0, -n))
			if x % 32 == 0 or y % 32 == 0:
				col = col.darkened(0.35)
			elif x % 32 == 1 or y % 32 == 1:
				col = col.lightened(0.12)
			if (x % 32 == 4 or x % 32 == 27) and (y % 32 == 4 or y % 32 == 27):
				col = Color("#4d5a6c")
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_concrete_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#333a44")
	for y in range(64):
		for x in range(64):
			var n := (_hash(x, y, 89) - 0.5) * 0.08
			var col := base.lightened(maxf(0.0, n)).darkened(maxf(0.0, -n))
			if y % 32 == 0 or x % 32 == 0:
				col = col.darkened(0.28)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_crate_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#2a373a")
	for y in range(64):
		for x in range(64):
			var col := base
			if x <= 3 or x >= 60 or y <= 3 or y >= 60:
				col = Color("#192124")
			elif x == 4 or y == 4 or x == 59 or y == 59:
				col = Color("#45575b")
			elif (x % 8 == 0) and y > 8 and y < 55:
				col = base.darkened(0.24)
			elif y == 28 or y == 29:
				col = Color("#9b7336") # Muted industrial stripe
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
