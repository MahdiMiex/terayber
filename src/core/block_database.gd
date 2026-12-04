class_name BlockDatabase
extends RefCounted

## Static registry of Phase 1 block types and procedural 32x32 pixel-art texture atlas generator.

const AIR: int = 0
const CONCRETE: int = 1
const STEEL_PANEL: int = 2
const BACK_WALL_PANEL: int = 3
const CATWALK_PLATFORM: int = 4
const WORK_LAMP: int = 5
const REINFORCED_CONCRETE: int = 6

const TILE_SIZE: int = 32
const NUM_TILES: int = 6
const UV_INSET: float = 0.0004

static var _initialized: bool = false
static var _blocks: Dictionary = {}
static var _atlas_image: Image
static var _atlas_texture: ImageTexture
static var _tile_textures: Dictionary = {}
static var _terrain_material: StandardMaterial3D
static var _lamp_emissive_material: StandardMaterial3D


static func ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_register_blocks()
	_build_procedural_atlas()
	_build_materials()


static func get_block(block_id: int) -> BlockData:
	ensure_initialized()
	return _blocks.get(block_id, _blocks[AIR]) as BlockData


static func is_solid(block_id: int) -> bool:
	return get_block(block_id).is_solid


static func is_opaque_cube(block_id: int) -> bool:
	return get_block(block_id).is_opaque_cube


static func is_platform(block_id: int) -> bool:
	return get_block(block_id).is_platform


static func is_light_emitter(block_id: int) -> bool:
	return get_block(block_id).is_light_emitter


static func can_place_on_layer(block_id: int, layer: int) -> bool:
	var data := get_block(block_id)
	if data.id == AIR:
		return false
	return data.allowed_front if layer == 0 else data.allowed_back


static func get_terrain_material() -> StandardMaterial3D:
	ensure_initialized()
	return _terrain_material


static func get_lamp_emissive_material() -> StandardMaterial3D:
	ensure_initialized()
	return _lamp_emissive_material


static func get_atlas_texture() -> ImageTexture:
	ensure_initialized()
	return _atlas_texture


static func get_tile_texture(block_id: int) -> ImageTexture:
	ensure_initialized()
	return _tile_textures.get(block_id, null) as ImageTexture


static func get_tile_uv_rect(atlas_index: int) -> Rect2:
	if atlas_index < 0 or atlas_index >= NUM_TILES:
		return Rect2(0.0, 0.0, 1.0, 1.0)
	var tile_w := 1.0 / float(NUM_TILES)
	var u0 := float(atlas_index) * tile_w + UV_INSET
	var u1 := float(atlas_index + 1) * tile_w - UV_INSET
	return Rect2(u0, UV_INSET, u1 - u0, 1.0 - UV_INSET * 2.0)


static func _register_blocks() -> void:
	_blocks.clear()

	_add_block(AIR, &"air", "Air", 0.0, false, false, false, false, false, false, -1, Color.TRANSPARENT)
	_add_block(CONCRETE, &"concrete", "Concrete", 0.45, true, true, false, false, true, true, 0, Color("#6e7785"))
	_add_block(STEEL_PANEL, &"steel_panel", "Steel Panel", 0.75, true, true, false, false, true, true, 1, Color("#495869"))
	_add_block(BACK_WALL_PANEL, &"back_wall_panel", "Back Wall", 0.40, true, true, false, false, false, true, 2, Color("#343e4c"))
	_add_block(CATWALK_PLATFORM, &"catwalk_platform", "Catwalk", 0.35, false, false, true, false, true, false, 3, Color("#7d8b9c"))
	_add_block(WORK_LAMP, &"work_lamp", "Work Lamp", 0.25, false, false, false, true, true, true, 4, Color("#ffae52"))
	_add_block(REINFORCED_CONCRETE, &"reinforced_concrete", "Reinforced", 1.10, true, true, false, false, true, true, 5, Color("#383e47"))


static func _add_block(
	id: int,
	code_name: StringName,
	display_name: String,
	hardness: float,
	is_solid_flag: bool,
	is_opaque_flag: bool,
	is_platform_flag: bool,
	is_light_flag: bool,
	allowed_front: bool,
	allowed_back: bool,
	atlas_index: int,
	ui_color: Color
) -> void:
	var b := BlockData.new()
	b.id = id
	b.code_name = code_name
	b.display_name = display_name
	b.hardness = hardness
	b.is_solid = is_solid_flag
	b.is_opaque_cube = is_opaque_flag
	b.is_platform = is_platform_flag
	b.is_light_emitter = is_light_flag
	b.allowed_front = allowed_front
	b.allowed_back = allowed_back
	b.atlas_index = atlas_index
	b.ui_color = ui_color
	_blocks[id] = b


static func _build_materials() -> void:
	_terrain_material = StandardMaterial3D.new()
	_terrain_material.albedo_texture = _atlas_texture
	_terrain_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_terrain_material.vertex_color_use_as_albedo = true
	_terrain_material.roughness = 0.85
	_terrain_material.metallic = 0.08

	_lamp_emissive_material = StandardMaterial3D.new()
	_lamp_emissive_material.albedo_color = Color("#ffbe73")
	_lamp_emissive_material.emission_enabled = true
	_lamp_emissive_material.emission = Color("#ffae52")
	_lamp_emissive_material.emission_energy_multiplier = 1.45
	_lamp_emissive_material.roughness = 0.65


static func _build_procedural_atlas() -> void:
	_atlas_image = Image.create(TILE_SIZE * NUM_TILES, TILE_SIZE, false, Image.FORMAT_RGBA8)
	_tile_textures.clear()

	_draw_concrete(0 * TILE_SIZE)
	_draw_steel_panel(1 * TILE_SIZE)
	_draw_back_wall(2 * TILE_SIZE)
	_draw_catwalk(3 * TILE_SIZE)
	_draw_work_lamp(4 * TILE_SIZE)
	_draw_reinforced_concrete(5 * TILE_SIZE)

	_atlas_texture = ImageTexture.create_from_image(_atlas_image)

	for block_id in [CONCRETE, STEEL_PANEL, BACK_WALL_PANEL, CATWALK_PLATFORM, WORK_LAMP, REINFORCED_CONCRETE]:
		var data := _blocks[block_id] as BlockData
		var tile_img := _atlas_image.get_region(Rect2i(data.atlas_index * TILE_SIZE, 0, TILE_SIZE, TILE_SIZE))
		_tile_textures[block_id] = ImageTexture.create_from_image(tile_img)


static func _hash(x: int, y: int, seed_val: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_val * 1442695041) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xffff) / 65535.0


static func _draw_concrete(ox: int) -> void:
	var base := Color("#4e5661")
	for y in range(TILE_SIZE):
		for x in range(TILE_SIZE):
			var n := (_hash(x, y, 11) - 0.5) * 0.08
			var macro := (_hash(x >> 2, y >> 2, 23) - 0.5) * 0.05
			var col := base.lightened(maxf(0.0, n + macro)).darkened(maxf(0.0, -(n + macro)))
			# Subtle horizontal expansion seam + dampness near bottom
			if y == 0 or x == 0:
				col = col.darkened(0.28)
			elif y == 1 or x == 1:
				col = col.lightened(0.08)
			elif y == 16:
				col = col.darkened(0.20)
			elif y == 17:
				col = col.lightened(0.05)
			if y > 26:
				col = col.darkened(0.10 * float(y - 26) / 5.0)
			_atlas_image.set_pixel(ox + x, y, col)


static func _draw_steel_panel(ox: int) -> void:
	var base := Color("#333d4a")
	var rivet_coords := [
		Vector2i(3, 3), Vector2i(28, 3),
		Vector2i(3, 28), Vector2i(28, 28),
		Vector2i(3, 15), Vector2i(28, 15)
	]
	for y in range(TILE_SIZE):
		for x in range(TILE_SIZE):
			var brush := (_hash(x >> 2, y, 47) - 0.5) * 0.04
			var col := base.lightened(maxf(0.0, brush)).darkened(maxf(0.0, -brush))
			# Beveled industrial frame
			if x == 0 or y == 0 or x == 31 or y == 31:
				col = Color("#1b2129")
			elif x == 1 or y == 1:
				col = Color("#4a5768")
			elif x == 30 or y == 30:
				col = Color("#232a34")
			elif y == 15 or y == 16:
				col = col.darkened(0.22 if y == 15 else 0.0)
				if y == 16:
					col = col.lightened(0.06)
			_atlas_image.set_pixel(ox + x, y, col)

	for r in rivet_coords:
		_atlas_image.set_pixel(ox + r.x, r.y, Color("#5c6b7e"))
		_atlas_image.set_pixel(ox + r.x + 1, r.y, Color("#404c5b"))
		_atlas_image.set_pixel(ox + r.x, r.y + 1, Color("#404c5b"))
		_atlas_image.set_pixel(ox + r.x + 1, r.y + 1, Color("#1a2028"))


static func _draw_back_wall(ox: int) -> void:
	var base := Color("#28303b")
	for y in range(TILE_SIZE):
		for x in range(TILE_SIZE):
			var n := (_hash(x, y, 71) - 0.5) * 0.04
			var col := base.lightened(maxf(0.0, n)).darkened(maxf(0.0, -n))
			var rib := x % 8
			if rib == 0:
				col = col.darkened(0.32)
			elif rib == 1:
				col = col.lightened(0.10)
			elif rib == 7:
				col = col.darkened(0.14)
			# Horizontal conduit band
			if y == 13 or y == 18:
				col = Color("#1a2028")
			elif y >= 14 and y <= 17:
				col = Color("#343e4d")
				if (x % 8) == 4 and (y == 15 or y == 16):
					col = Color("#495668")
			_atlas_image.set_pixel(ox + x, y, col)


static func _draw_catwalk(ox: int) -> void:
	var deck := Color("#556272")
	var grate_dark := Color("#1c222a")
	for y in range(TILE_SIZE):
		for x in range(TILE_SIZE):
			var col := grate_dark
			if y <= 1:
				col = Color("#718093")
			elif y <= 4:
				col = deck
				if (x / 4) % 2 == 0 and y == 3:
					col = Color("#b8863b") # muted amber safety tick
			elif y == 5:
				col = Color("#28303a")
			else:
				# Perforated girder grid below top rail (used on HUD icon & underside)
				var gx := x % 6
				var gy := (y - 6) % 6
				if gx == 0 or gy == 0 or gx == gy:
					col = Color("#3a4451")
				else:
					col = Color("#181e25")
			_atlas_image.set_pixel(ox + x, y, col)


static func _draw_work_lamp(ox: int) -> void:
	var casing := Color("#2c333d")
	var dark_casing := Color("#191d24")
	var amber := Color("#ffae52")
	var core := Color("#ffe0a3")
	for y in range(TILE_SIZE):
		for x in range(TILE_SIZE):
			var col := casing
			if x <= 3 or x >= 28 or y <= 3 or y >= 28:
				col = dark_casing if (x == 0 or y == 0 or x == 31 or y == 31) else casing
			elif x >= 7 and x <= 24 and y >= 7 and y <= 24:
				var dx := absf(float(x) - 15.5)
				var dy := absf(float(y) - 15.5)
				var dist := sqrt(dx * dx + dy * dy)
				if dist < 4.5:
					col = core
				elif dist < 8.5:
					col = amber
				else:
					col = Color("#b86b24")
				# Protective wire cage bars
				if x == 12 or x == 19 or y == 15:
					col = Color("#262c35")
			else:
				col = Color("#3b4452") if (x == 4 or y == 4) else casing
			_atlas_image.set_pixel(ox + x, y, col)


static func _draw_reinforced_concrete(ox: int) -> void:
	var base := Color("#292e36")
	for y in range(TILE_SIZE):
		for x in range(TILE_SIZE):
			var n := (_hash(x, y, 109) - 0.5) * 0.06
			var macro := (_hash(x >> 2, y >> 2, 131) - 0.5) * 0.05
			var col := base.lightened(maxf(0.0, n + macro)).darkened(maxf(0.0, -(n + macro)))
			# Heavy cross-panel plates and deep shadow joints
			if x == 0 or y == 0 or x == 31 or y == 31:
				col = Color("#14171c")
			elif x == 15 or y == 15:
				col = Color("#1b1f26")
			elif x == 16 or y == 16:
				col = col.lightened(0.07)
			if (x == 4 or x == 27) and (y == 4 or y == 27):
				col = Color("#454e5c")
			_atlas_image.set_pixel(ox + x, y, col)
