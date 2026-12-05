class_name PixelArtFactory
extends RefCounted

## Real pixel-art SpriteFrames, animated pack props, tileset surface materials,
## UI icons, and Blender .glb 3D model loader for SECTOR ZERO.

const OVERRIDE_DIR: String = "res://assets/sprites/"
const ARTHUR_DIR: String = "res://assets/sprites/arthur/"
const NPCS_DIR: String = "res://assets/sprites/npcs/"
const PACK_WARPED: String = "res://assets/packs/warped_city/warped city files/"
const PACK_STREET: String = "res://assets/packs/cyberpunk_street/cyberpunk-street-files/PNG/"
const PACK_TOWNSPEOPLE: String = "res://assets/packs/townspeople_cyberpunk/"
const PACK_CYBERPUNK_SPRITES: String = "res://assets/packs/cyberpunk_sprites/"
const MODELS_DIR: String = "res://assets/models/"

const WET_ASPHALT_SHADER := preload("res://shaders/wet_asphalt.gdshader")
const WEATHERED_WALL_SHADER := preload("res://shaders/weathered_wall.gdshader")
const SKYLINE_TOWER_SHADER := preload("res://shaders/skyline_tower.gdshader")
const VOLUMETRIC_BEAM_SHADER := preload("res://shaders/volumetric_beam.gdshader")
const GROUND_POOL_SHADER := preload("res://shaders/ground_light_pool.gdshader")
const RECESSED_WINDOW_SHADER := preload("res://shaders/recessed_window_interior.gdshader")

const HUMAN_PIXEL_SIZE: float = 0.038
const CRAFTPIX_PIXEL_SIZE: float = 0.052
const DRONE_PIXEL_SIZE: float = 0.025

const NPC_ARCHETYPES: Array[String] = [
	"fixer_kael",
	"vendor_sora",
	"dr_mara",
	"scavenger_vance",
	"commuter_umbrella",
	"street_punk",
	"armored_guard",
	"cafe_patron",
	"town_5",
	"town_7",
	"town_8",
	"town_10",
	"town_11",
	"town_12"
]
const PEDESTRIAN_ARCHETYPES: Array[String] = [
	"commuter_umbrella",
	"street_punk",
	"armored_guard",
	"cafe_patron",
	"town_5",
	"town_11",
	"town_12",
	"scavenger_vance",
	"vendor_sora",
	"dr_mara",
	"fixer_kael"
]

static var _initialized: bool = false

static var _player_frames: SpriteFrames
static var _arthur_frames: SpriteFrames
static var _enforcer_frames: SpriteFrames
static var _boss_frames: SpriteFrames
static var _drone_frames: SpriteFrames
static var _kael_frames: SpriteFrames
static var _mara_frames: SpriteFrames
static var _sora_frames: SpriteFrames
static var _vance_frames: SpriteFrames
static var _citizen_frames: Array[SpriteFrames] = []
static var _citizen_umbrella_frames: Array[SpriteFrames] = []
static var _npc_frames_map: Dictionary = {}
static var _npc_sprite_paths: Dictionary = {}
static var _prop_frames: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _model_scene_cache: Dictionary = {}
static var _model_part_cache: Dictionary = {}

static var _portraits: Dictionary = {}
static var _ui_icons: Dictionary = {}
static var _icon_yellow_bolt: ImageTexture
static var _icon_red_bolt: ImageTexture
static var _icon_stun_stars: ImageTexture
static var _scanline_tex: ImageTexture
static var _rain_splash_ring_tex: ImageTexture
static var _companion_drone_tex: ImageTexture

static var _mat_asphalt: Material
static var _mat_bg_asphalt: Material
static var _mat_deck_grating: StandardMaterial3D
static var _mat_brick: Material
static var _mat_metal: Material
static var _mat_concrete: Material
static var _mat_corrugated: Material
static var _mat_crate: StandardMaterial3D
static var _mat_shutter: StandardMaterial3D
static var _mat_fence: StandardMaterial3D
static var _mat_sewer_concrete: Material
static var _mat_sewer_water: StandardMaterial3D
static var _mat_clinic_tile: StandardMaterial3D
static var _mat_ceramic_tile: Material
static var _mat_ceramic_cream: Material
static var _mat_plaster: Material
static var _mat_plaster_teal: Material
static var _mat_midground_brick: Material
static var _mat_midground_concrete: Material
static var _mat_midground_corrugated: Material
static var _mat_midground_tile: Material
static var _mat_midground_plaster: Material
static var _mat_skyline_near: Material
static var _mat_skyline_far: Material
static var _skyline_variants: Array[Material] = []
static var _sign_mat_cache: Dictionary = {}
static var _vending_mat_cache: Dictionary = {}
static var _awning_mat_cache: Dictionary = {}
static var _craftpix_npcs_loaded: bool = false
static var _craftpix_arthur_loaded: bool = false


static func ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_build_sprite_frames()
	_build_animated_prop_frames()
	_build_telegraph_icons()
	_build_ui_icons()
	_build_surface_materials()


static func load_pack_texture(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path] as Texture2D

	var tex: Texture2D = null
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	if tex == null and ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is Texture2D:
			tex = loaded as Texture2D

	if tex != null:
		_tex_cache[res_path] = tex
	return tex


static func load_warped_texture(rel_path: String) -> Texture2D:
	return load_pack_texture(PACK_WARPED + rel_path)


static func load_street_texture(rel_path: String) -> Texture2D:
	return load_pack_texture(PACK_STREET + rel_path)


static func load_arthur_texture(rel_path: String) -> Texture2D:
	return load_pack_texture(ARTHUR_DIR + rel_path)


static func load_model_instance(model_name: String) -> Node3D:
	var res_path := MODELS_DIR + model_name + ".glb"
	if not _model_scene_cache.has(res_path):
		var packed: PackedScene = null
		if ResourceLoader.exists(res_path):
			var loaded := ResourceLoader.load(res_path)
			if loaded is PackedScene:
				packed = loaded as PackedScene
		if packed != null:
			_model_scene_cache[res_path] = packed

	if _model_scene_cache.has(res_path):
		var ps := _model_scene_cache[res_path] as PackedScene
		if ps != null:
			var inst := ps.instantiate()
			if inst is Node3D:
				return inst as Node3D

	# Runtime GLTFDocument fallback if .import cache was not yet generated
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var gltf := GLTFDocument.new()
		var state := GLTFState.new()
		var err := gltf.append_from_file(abs_path, state)
		if err == OK:
			var scene := gltf.generate_scene(state)
			if scene is Node3D:
				return scene as Node3D

	push_warning("PixelArtFactory: missing 3D model " + res_path)
	return null


static func load_model_part(model_name: String, part_name: String) -> MeshInstance3D:
	var cache_key := model_name + "::" + part_name
	if not _model_part_cache.has(cache_key):
		var inst := load_model_instance(model_name)
		if inst != null:
			var found := _find_mesh_part_recursive(inst, part_name)
			if found != null and found.mesh != null:
				_model_part_cache[cache_key] = found.mesh
			inst.free()
	var cached_mesh := _model_part_cache.get(cache_key, null) as Mesh
	if cached_mesh == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.mesh = cached_mesh
	return mi


static func _find_mesh_part_recursive(node: Node, part_name: String) -> MeshInstance3D:
	if node is MeshInstance3D and (node.name == part_name or node.name.begins_with(part_name)):
		return node as MeshInstance3D
	for child in node.get_children():
		var hit := _find_mesh_part_recursive(child, part_name)
		if hit != null:
			return hit
	return null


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


static func get_player_frames(archetype: String = "") -> SpriteFrames:
	ensure_initialized()
	var arch := archetype
	if arch.is_empty():
		var ml := Engine.get_main_loop()
		if ml is SceneTree:
			var gs := (ml as SceneTree).root.get_node_or_null("GameState")
			if gs != null:
				arch = str(gs.get("player_archetype"))
	return _arthur_frames if arch == "arthur" else _player_frames


static func is_craftpix_arthur_active() -> bool:
	ensure_initialized()
	return _craftpix_arthur_loaded


static func is_craftpix_npcs_active() -> bool:
	ensure_initialized()
	return _craftpix_npcs_loaded


static func get_sprite_frame_height(sf: SpriteFrames) -> float:
	if sf != null and sf.has_animation("idle") and sf.get_frame_count("idle") > 0:
		var tex := sf.get_frame_texture("idle", 0)
		if tex != null:
			return float(tex.get_height())
	return 67.0


static func get_sprite_pixel_size(sf: SpriteFrames) -> float:
	var h := get_sprite_frame_height(sf)
	if h <= 54.0:
		return CRAFTPIX_PIXEL_SIZE
	return HUMAN_PIXEL_SIZE


static func get_player_pixel_size(archetype: String = "") -> float:
	return get_sprite_pixel_size(get_player_frames(archetype))


static func get_player_sprite_height(archetype: String = "") -> float:
	return get_sprite_frame_height(get_player_frames(archetype))


static func get_arthur_frames() -> SpriteFrames:
	ensure_initialized()
	return _arthur_frames


static func get_enforcer_frames() -> SpriteFrames:
	ensure_initialized()
	return _enforcer_frames


static func get_boss_frames() -> SpriteFrames:
	ensure_initialized()
	return _boss_frames


static func get_drone_frames() -> SpriteFrames:
	ensure_initialized()
	return _drone_frames


static func get_npc_frames(npc_id: String, variant_idx: int = 0, archetype_override: String = "") -> SpriteFrames:
	ensure_initialized()
	if not archetype_override.is_empty() and _npc_frames_map.has(archetype_override):
		return _npc_frames_map[archetype_override] as SpriteFrames
	if _npc_frames_map.has(npc_id):
		return _npc_frames_map[npc_id] as SpriteFrames
	match npc_id:
		"kael":
			return _kael_frames
		"mara", "vex":
			return _mara_frames
		"sora":
			return _sora_frames
		"vance":
			return _vance_frames
		"commuter":
			return _npc_frames_map.get("commuter_umbrella", _kael_frames) as SpriteFrames
		"punk":
			return _npc_frames_map.get("street_punk", _kael_frames) as SpriteFrames
		"guard":
			return _npc_frames_map.get("armored_guard", _kael_frames) as SpriteFrames
		"patron":
			return _npc_frames_map.get("cafe_patron", _kael_frames) as SpriteFrames
		_:
			if not _citizen_frames.is_empty():
				return _citizen_frames[posmod(variant_idx, _citizen_frames.size())]
			return _kael_frames


static func get_bg_citizen_frames(variant_idx: int = 0, with_umbrella: bool = false, archetype_override: String = "") -> SpriteFrames:
	ensure_initialized()
	if not archetype_override.is_empty() and _npc_frames_map.has(archetype_override):
		return _npc_frames_map[archetype_override] as SpriteFrames
	if with_umbrella and _npc_frames_map.has("commuter_umbrella"):
		return _npc_frames_map["commuter_umbrella"] as SpriteFrames
	if not _citizen_frames.is_empty():
		return _citizen_frames[posmod(variant_idx, _citizen_frames.size())]
	return _kael_frames


static func get_npc_archetype_names() -> Array[String]:
	ensure_initialized()
	return NPC_ARCHETYPES.duplicate()


static func get_npc_archetype_paths() -> Dictionary:
	ensure_initialized()
	return _npc_sprite_paths.duplicate(true)


static func get_fixer_frames() -> SpriteFrames:
	return get_npc_frames("kael")


static func get_ripperdoc_frames() -> SpriteFrames:
	return get_npc_frames("mara")


static func get_rain_splash_ring_texture() -> ImageTexture:
	ensure_initialized()
	return _rain_splash_ring_tex


static func get_companion_drone_texture() -> ImageTexture:
	ensure_initialized()
	return _companion_drone_tex


static func get_prop_frames(key: String) -> SpriteFrames:
	ensure_initialized()
	return _prop_frames.get(key, null) as SpriteFrames


static func get_portrait_texture(speaker_id: String) -> ImageTexture:
	ensure_initialized()
	if speaker_id == "player":
		var ml := Engine.get_main_loop()
		if ml is SceneTree:
			var gs := (ml as SceneTree).root.get_node_or_null("GameState")
			if gs != null and str(gs.get("player_archetype")) == "arthur":
				return _portraits.get("arthur", _portraits.get("player")) as ImageTexture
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


static func get_asphalt_material() -> Material:
	ensure_initialized()
	return _mat_asphalt


static func get_bg_asphalt_material() -> Material:
	ensure_initialized()
	return _mat_bg_asphalt


static func get_deck_grating_material() -> StandardMaterial3D:
	ensure_initialized()
	return _mat_deck_grating


static func get_brick_material() -> Material:
	ensure_initialized()
	return _mat_brick


static func get_metal_material() -> Material:
	ensure_initialized()
	return _mat_metal


static func get_concrete_material() -> Material:
	ensure_initialized()
	return _mat_concrete


static func get_corrugated_material() -> Material:
	ensure_initialized()
	return _mat_corrugated


static func get_crate_material() -> StandardMaterial3D:
	ensure_initialized()
	return _mat_crate


static func get_shutter_material() -> StandardMaterial3D:
	ensure_initialized()
	return _mat_shutter


static func get_fence_material() -> StandardMaterial3D:
	ensure_initialized()
	return _mat_fence


static func get_sewer_concrete_material() -> Material:
	ensure_initialized()
	return _mat_sewer_concrete


static func get_sewer_water_material() -> StandardMaterial3D:
	ensure_initialized()
	return _mat_sewer_water


static func get_clinic_tile_material() -> StandardMaterial3D:
	ensure_initialized()
	return _mat_clinic_tile


static func get_midground_brick_material() -> Material:
	ensure_initialized()
	return _mat_midground_brick


static func get_midground_concrete_material() -> Material:
	ensure_initialized()
	return _mat_midground_concrete


static func get_ceramic_tile_material() -> Material:
	ensure_initialized()
	return _mat_ceramic_tile


static func get_ceramic_cream_tile_material() -> Material:
	ensure_initialized()
	return _mat_ceramic_cream


static func get_plaster_material() -> Material:
	ensure_initialized()
	return _mat_plaster


static func get_plaster_teal_material() -> Material:
	ensure_initialized()
	return _mat_plaster_teal


static func get_midground_material(index: int) -> Material:
	ensure_initialized()
	var pool: Array[Material] = [
		_mat_midground_brick,
		_mat_midground_concrete,
		_mat_midground_corrugated,
		_mat_midground_tile,
		_mat_midground_plaster,
	]
	return pool[posmod(index, pool.size())]


static func get_skyline_tower_material(is_far: bool = false) -> Material:
	ensure_initialized()
	return _mat_skyline_far if is_far else _mat_skyline_near


static func get_skyline_tower_variant(idx: int, z_pos: float) -> Material:
	ensure_initialized()
	if _skyline_variants.is_empty():
		return get_skyline_tower_material(z_pos < -36.0)
	var base := _skyline_variants[posmod(idx, _skyline_variants.size())] as ShaderMaterial
	if z_pos < -58.0:
		var far_dup := base.duplicate() as ShaderMaterial
		far_dup.set_shader_parameter("window_emission_energy", 0.24)
		far_dup.set_shader_parameter("window_density", 0.14)
		return far_dup
	return base


static func create_volumetric_beam_material(col: Color, opacity: float = 0.24, intensity: float = 1.15, half_h: float = 1.5, fresnel_pow: float = 1.85) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = VOLUMETRIC_BEAM_SHADER
	mat.set_shader_parameter("beam_color", col)
	mat.set_shader_parameter("beam_opacity", opacity)
	mat.set_shader_parameter("beam_intensity", intensity)
	mat.set_shader_parameter("half_height", half_h)
	mat.set_shader_parameter("fresnel_power", fresnel_pow)
	return mat


static func create_ground_pool_material(col: Color, opacity: float = 0.28, dual_split: float = 0.65) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = GROUND_POOL_SHADER
	mat.set_shader_parameter("pool_color", col)
	mat.set_shader_parameter("pool_opacity", opacity)
	mat.set_shader_parameter("dual_beam_split", dual_split)
	return mat


static func create_recessed_window_interior_material(
	is_lit: bool,
	warm_col: Color,
	room_seed: float,
	glow_override: float = -1.0,
	blind_amt: float = 0.44,
	curtain_amt: float = 0.36
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = RECESSED_WINDOW_SHADER
	mat.set_shader_parameter("dark_room_color", Color("#0c1724"))
	mat.set_shader_parameter("warm_glow_color", warm_col)
	mat.set_shader_parameter("is_lit", 1.0 if is_lit else 0.0)
	mat.set_shader_parameter("blind_amount", blind_amt)
	mat.set_shader_parameter("curtain_amount", curtain_amt)
	mat.set_shader_parameter("room_seed", room_seed)
	var energy := glow_override if glow_override >= 0.0 else (0.82 if is_lit else 0.0)
	mat.set_shader_parameter("glow_energy", energy)
	return mat


static func get_striped_awning_material(col_a: Color, col_b: Color) -> StandardMaterial3D:
	ensure_initialized()
	var key := "%s_%s" % [col_a.to_html(false), col_b.to_html(false)]
	if _awning_mat_cache.has(key):
		return _awning_mat_cache[key] as StandardMaterial3D
	var w := 64
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var stripe := ((x / 8) % 2 == 0)
			var base := col_a if stripe else col_b
			var seam := (x % 8 == 0) or (y == 0) or (y == h - 1)
			var weave := (_hash(x >> 1, y >> 1, 83) - 0.5) * 0.06
			var c := base.lightened(maxf(0.0, weave)).darkened(maxf(0.0, -weave))
			if seam:
				c = c.darkened(0.24)
			img.set_pixel(x, y, c)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.78
	mat.metallic = 0.04
	mat.uv1_scale = Vector3(2.5, 1.0, 1.0)
	_awning_mat_cache[key] = mat
	return mat


static func get_tileset_patch_texture(region: Rect2i) -> ImageTexture:
	ensure_initialized()
	var tex := load_warped_texture("ENVIRONMENT/tileset.png")
	if tex != null:
		var img := tex.get_image()
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img.get_region(region))
	return null


static func get_tileset_patch_material(region: Rect2i, rough: float = 0.72, metal: float = 0.28, emit_energy: float = 0.0) -> StandardMaterial3D:
	ensure_initialized()
	var sub_tex := get_tileset_patch_texture(region)
	var mat := StandardMaterial3D.new()
	if sub_tex != null:
		mat.albedo_texture = sub_tex
		if emit_energy > 0.0:
			mat.emission_enabled = true
			mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			mat.emission_texture = sub_tex
			mat.emission = Color.WHITE
			mat.emission_energy_multiplier = emit_energy
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = rough
	mat.metallic = metal
	return mat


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


static func _add_frame_sequence(
	sf: SpriteFrames,
	anim_name: String,
	rel_paths: Array,
	fps: float,
	loop_anim: bool,
	palette_map: Dictionary = {}
) -> void:
	if sf.has_animation(anim_name):
		sf.remove_animation(anim_name)
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, loop_anim)

	for rp in rel_paths:
		var tex := load_warped_texture(str(rp))
		if tex == null:
			continue
		if not palette_map.is_empty():
			tex = _remap_texture_palette(tex, palette_map)
		sf.add_frame(anim_name, tex)


static func _remap_texture_palette(tex: Texture2D, palette_map: Dictionary) -> ImageTexture:
	var src := tex.get_image()
	if src == null or src.is_empty():
		return tex as ImageTexture
	var img := src.duplicate() as Image
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)

	var data := img.get_data()
	var total := data.size()
	var i := 0
	while i < total:
		var a := data[i + 3]
		if a > 0:
			var key := (int(data[i]) << 16) | (int(data[i + 1]) << 8) | int(data[i + 2])
			if palette_map.has(key):
				var mapped: Color = palette_map[key]
				data[i] = int(round(mapped.r * 255.0))
				data[i + 1] = int(round(mapped.g * 255.0))
				data[i + 2] = int(round(mapped.b * 255.0))
		i += 4

	var out := Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)
	return ImageTexture.create_from_image(out)


static func _rgb_key(hex_str: String) -> int:
	var c := Color(hex_str)
	return (c.r8 << 16) | (c.g8 << 8) | c.b8


static func _build_sprite_frames() -> void:
	_player_frames = _create_player_frames()
	_arthur_frames = _create_arthur_frames()
	_enforcer_frames = _create_humanoid_enemy_frames({
		_rgb_key("#ffd800"): Color("#c42b40"),
		_rgb_key("#ec7809"): Color("#7d1827"),
		_rgb_key("#c51aea"): Color("#475266"),
		_rgb_key("#93278f"): Color("#303847"),
		_rgb_key("#442b61"): Color("#1d232e"),
		_rgb_key("#a096d1"): Color("#ff475a"),
		_rgb_key("#81709a"): Color("#c92436"),
		_rgb_key("#ff2245"): Color("#ffb3bc"),
		_rgb_key("#323751"): Color("#1c222d"),
		_rgb_key("#fcfcfc"): Color("#8590a3"),
	})
	_boss_frames = _create_humanoid_enemy_frames({
		_rgb_key("#ffd800"): Color("#272d3b"),
		_rgb_key("#ec7809"): Color("#141821"),
		_rgb_key("#c51aea"): Color("#e8a848"),
		_rgb_key("#93278f"): Color("#a3671c"),
		_rgb_key("#442b61"): Color("#161922"),
		_rgb_key("#a096d1"): Color("#ff3b4e"),
		_rgb_key("#81709a"): Color("#a81c2b"),
		_rgb_key("#ff2245"): Color("#ffe066"),
		_rgb_key("#323751"): Color("#141820"),
		_rgb_key("#fcfcfc"): Color("#ff6b7a"),
	})
	_drone_frames = _create_drone_frames()
	_npc_frames_map.clear()
	_npc_sprite_paths.clear()
	_craftpix_npcs_loaded = FileAccess.file_exists(ProjectSettings.globalize_path(PACK_TOWNSPEOPLE + "1/Idle.png"))
	for arch in NPC_ARCHETYPES:
		_npc_frames_map[arch] = _create_npc_archetype_frames(arch)

	_kael_frames = _npc_frames_map.get("fixer_kael", _create_npc_frames("kael")) as SpriteFrames
	_mara_frames = _npc_frames_map.get("dr_mara", _create_npc_frames("mara")) as SpriteFrames
	_sora_frames = _npc_frames_map.get("vendor_sora", _create_npc_frames("sora")) as SpriteFrames
	_vance_frames = _npc_frames_map.get("scavenger_vance", _create_npc_frames("vance")) as SpriteFrames
	_citizen_frames = [
		_npc_frames_map["commuter_umbrella"] as SpriteFrames,
		_npc_frames_map["street_punk"] as SpriteFrames,
		_npc_frames_map["armored_guard"] as SpriteFrames,
		_npc_frames_map["cafe_patron"] as SpriteFrames,
		_npc_frames_map["town_5"] as SpriteFrames,
		_npc_frames_map["town_11"] as SpriteFrames,
		_npc_frames_map["town_12"] as SpriteFrames,
	]
	_citizen_umbrella_frames = [
		_npc_frames_map["commuter_umbrella"] as SpriteFrames,
	]

	var portrait_specs := [
		["kael", _kael_frames],
		["fixer_kael", _kael_frames],
		["mara", _mara_frames],
		["vex", _mara_frames],
		["dr_mara", _mara_frames],
		["sora", _sora_frames],
		["vendor_sora", _sora_frames],
		["vance", _vance_frames],
		["scavenger_vance", _vance_frames],
		["commuter_umbrella", _npc_frames_map["commuter_umbrella"] as SpriteFrames],
		["street_punk", _npc_frames_map["street_punk"] as SpriteFrames],
		["armored_guard", _npc_frames_map["armored_guard"] as SpriteFrames],
		["cafe_patron", _npc_frames_map["cafe_patron"] as SpriteFrames],
		["citizen", _npc_frames_map["cafe_patron"] as SpriteFrames],
		["player", _player_frames],
		["arthur", _arthur_frames]
	]
	for spec in portrait_specs:
		var key: String = str(spec[0])
		var sf: SpriteFrames = spec[1] as SpriteFrames
		if sf != null and sf.has_animation("idle") and sf.get_frame_count("idle") > 0:
			var frame0 := sf.get_frame_texture("idle", 0)
			if frame0 != null:
				var base_img := frame0.get_image()
				if base_img != null and not base_img.is_empty():
					_portraits[key] = _crop_head_portrait(base_img)


static func _create_player_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	_add_frame_sequence(sf, "idle", [
		"SPRITES/player/idle/idle-1.png",
		"SPRITES/player/idle/idle-2.png",
		"SPRITES/player/idle/idle-3.png",
		"SPRITES/player/idle/idle-4.png",
	], 6.0, true)

	_add_frame_sequence(sf, "walk", [
		"SPRITES/player/run/run-1.png",
		"SPRITES/player/run/run-2.png",
		"SPRITES/player/run/run-3.png",
		"SPRITES/player/run/run-4.png",
		"SPRITES/player/run/run-5.png",
		"SPRITES/player/run/run-6.png",
		"SPRITES/player/run/run-7.png",
		"SPRITES/player/run/run-8.png",
	], 13.0, true)

	_add_frame_sequence(sf, "run", [
		"SPRITES/player/run/run-1.png",
		"SPRITES/player/run/run-2.png",
		"SPRITES/player/run/run-3.png",
		"SPRITES/player/run/run-4.png",
		"SPRITES/player/run/run-5.png",
		"SPRITES/player/run/run-6.png",
		"SPRITES/player/run/run-7.png",
		"SPRITES/player/run/run-8.png",
	], 13.0, true)

	_add_frame_sequence(sf, "jump", [
		"SPRITES/player/jump/jump-1.png",
		"SPRITES/player/jump/jump-2.png",
		"SPRITES/player/jump/jump-3.png",
		"SPRITES/player/jump/jump-4.png",
	], 9.0, false)

	_add_frame_sequence(sf, "fall", [
		"SPRITES/player/jump/jump-3.png",
		"SPRITES/player/jump/jump-4.png",
	], 8.0, true)

	_add_frame_sequence(sf, "attack", [
		"SPRITES/player/run-shoot/run-shoot-2.png",
		"SPRITES/player/shoot/shoot.png",
		"SPRITES/player/run-shoot/run-shoot-6.png",
	], 14.0, false)

	_add_frame_sequence(sf, "parry", [
		"SPRITES/player/crouch/crouch.png",
		"SPRITES/player/shoot/shoot.png",
	], 10.0, false)

	_add_frame_sequence(sf, "dodge", [
		"SPRITES/player/back-jump/back-jump-2.png",
		"SPRITES/player/back-jump/back-jump-3.png",
		"SPRITES/player/back-jump/back-jump-4.png",
		"SPRITES/player/back-jump/back-jump-5.png",
	], 13.0, true)

	_add_frame_sequence(sf, "shoot", [
		"SPRITES/player/shoot/shoot.png",
		"SPRITES/player/run-shoot/run-shoot-1.png",
	], 12.0, false)

	_add_frame_sequence(sf, "hurt", [
		"SPRITES/player/hurt/hurt.png",
	], 8.0, false)

	_add_frame_sequence(sf, "climb", [
		"SPRITES/player/climb/climb-1.png",
		"SPRITES/player/climb/climb-2.png",
		"SPRITES/player/climb/climb-3.png",
		"SPRITES/player/climb/climb-4.png",
		"SPRITES/player/climb/climb-5.png",
		"SPRITES/player/climb/climb-6.png",
	], 10.0, true)

	return sf


static func _add_arthur_sequence(sf: SpriteFrames, anim_name: String, rel_paths: Array, fps: float, loop_anim: bool) -> void:
	if sf.has_animation(anim_name):
		sf.remove_animation(anim_name)
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, loop_anim)
	for rp in rel_paths:
		var tex := load_arthur_texture(str(rp))
		if tex != null:
			sf.add_frame(anim_name, tex)


static func _crop_head_portrait(base_img: Image) -> ImageTexture:
	var w := base_img.get_width()
	var h := base_img.get_height()
	var min_x := w
	var max_x := -1
	var min_y := h
	for y in range(h):
		for x in range(w):
			if base_img.get_pixel(x, y).a > 0.08:
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
				min_y = mini(min_y, y)
	if max_x < min_x:
		return ImageTexture.create_from_image(base_img.get_region(Rect2i(0, 0, mini(24, w), mini(24, h))))
	var cx := (min_x + max_x) / 2
	var rx := clampi(cx - 12, 0, maxi(0, w - 24))
	var ry := clampi(min_y - 2, 0, maxi(0, h - 24))
	var port_img := base_img.get_region(Rect2i(rx, ry, mini(24, w), mini(24, h)))
	return ImageTexture.create_from_image(port_img)


static func _measure_strip_center_x(res_path: String, fw: int, fh: int) -> int:
	var tex := load_pack_texture(res_path)
	if tex == null:
		return fw / 2
	var img := tex.get_image()
	if img == null or img.is_empty():
		return fw / 2
	var scan_w := mini(fw, img.get_width())
	var scan_h := mini(fh, img.get_height())
	var min_x := scan_w
	var max_x := -1
	for y in range(scan_h):
		for x in range(scan_w):
			if img.get_pixel(x, y).a > 0.08:
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
	if max_x < min_x:
		return fw / 2
	return (min_x + max_x) / 2


static func _add_craftpix_strip(
	sf: SpriteFrames,
	anim_name: String,
	res_path: String,
	center_x: int,
	fps: float,
	loop_anim: bool,
	out_w: int = 72,
	fw: int = 48,
	fh: int = 48,
	indices: Array = []
) -> void:
	if sf.has_animation(anim_name):
		sf.remove_animation(anim_name)
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, loop_anim)

	var tex := load_pack_texture(res_path)
	if tex == null:
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		return
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)

	var frame_w := mini(fw, img.get_width())
	var frame_h := mini(fh, img.get_height())
	var total := maxi(1, img.get_width() / frame_w)
	var dest_x := clampi((out_w / 2) - center_x, 0, maxi(0, out_w - frame_w))

	var frame_list: Array = indices if not indices.is_empty() else range(total)
	for fi_raw in frame_list:
		var fi := clampi(int(fi_raw), 0, total - 1)
		var canvas := Image.create(out_w, frame_h, false, Image.FORMAT_RGBA8)
		canvas.fill(Color(0, 0, 0, 0))
		canvas.blit_rect(img, Rect2i(fi * frame_w, 0, frame_w, frame_h), Vector2i(dest_x, 0))
		sf.add_frame(anim_name, ImageTexture.create_from_image(canvas))


static func _create_arthur_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	var biker_idle := PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_idle.png"
	if FileAccess.file_exists(ProjectSettings.globalize_path(biker_idle)):
		_craftpix_arthur_loaded = true
		var cx := _measure_strip_center_x(biker_idle, 48, 48)
		_add_craftpix_strip(sf, "idle", biker_idle, cx, 6.0, true)
		_add_craftpix_strip(sf, "run", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_run.png", cx, 12.0, true)
		_add_craftpix_strip(sf, "walk", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_run.png", cx, 12.0, true)
		_add_craftpix_strip(sf, "jump", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_jump.png", cx, 9.0, false)
		_add_craftpix_strip(sf, "fall", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_doublejump.png", cx, 8.0, true, 72, 48, 48, [3, 4, 5])
		_add_craftpix_strip(sf, "climb", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_climb.png", cx, 9.0, true)
		_add_craftpix_strip(sf, "attack", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_attack2.png", cx, 16.0, false)
		_add_craftpix_strip(sf, "parry", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_punch.png", cx, 11.0, false, 72, 48, 48, [0, 1, 2])
		_add_craftpix_strip(sf, "shoot", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_attack3.png", cx, 14.0, false, 72, 48, 48, [0, 2, 4, 5])
		_add_craftpix_strip(sf, "dodge", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_doublejump.png", cx, 13.0, true, 72, 48, 48, [0, 1, 2, 3])
		_add_craftpix_strip(sf, "hurt", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_hurt.png", cx, 10.0, false)
		return sf

	_craftpix_arthur_loaded = false
	_add_arthur_sequence(sf, "idle", [
		"idle/idle-1.png", "idle/idle-2.png", "idle/idle-3.png", "idle/idle-4.png",
	], 6.0, true)
	var run_paths := [
		"run/run-1.png", "run/run-2.png", "run/run-3.png", "run/run-4.png",
		"run/run-5.png", "run/run-6.png", "run/run-7.png", "run/run-8.png",
	]
	_add_arthur_sequence(sf, "run", run_paths, 13.0, true)
	_add_arthur_sequence(sf, "walk", run_paths, 13.0, true)
	_add_arthur_sequence(sf, "jump", ["jump/jump-1.png", "jump/jump-2.png"], 9.0, false)
	_add_arthur_sequence(sf, "fall", ["fall/fall-1.png", "fall/fall-2.png"], 8.0, true)
	_add_arthur_sequence(sf, "climb", [
		"climb/climb-1.png", "climb/climb-2.png", "climb/climb-3.png", "climb/climb-4.png",
	], 9.0, true)
	_add_arthur_sequence(sf, "attack", [
		"attack/attack-1.png", "attack/attack-2.png", "attack/attack-3.png", "attack/attack-4.png",
	], 16.0, false)
	_add_arthur_sequence(sf, "parry", ["parry/parry-1.png", "parry/parry-2.png"], 10.0, false)
	_add_arthur_sequence(sf, "shoot", ["shoot/shoot-1.png", "shoot/shoot-2.png", "shoot/shoot-3.png"], 13.0, false)
	_add_arthur_sequence(sf, "dodge", [
		"dodge/dodge-1.png", "dodge/dodge-2.png", "dodge/dodge-3.png", "dodge/dodge-4.png",
	], 13.0, true)
	_add_arthur_sequence(sf, "hurt", ["hurt/hurt-1.png", "hurt/hurt-2.png"], 10.0, false)
	return sf


static func _create_humanoid_enemy_frames(pal: Dictionary) -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	_add_frame_sequence(sf, "idle", [
		"SPRITES/player/idle/idle-1.png",
		"SPRITES/player/idle/idle-2.png",
		"SPRITES/player/idle/idle-3.png",
		"SPRITES/player/idle/idle-4.png",
	], 5.0, true, pal)

	_add_frame_sequence(sf, "walk", [
		"SPRITES/player/walk/walk-1.png",
		"SPRITES/player/walk/walk-3.png",
		"SPRITES/player/walk/walk-5.png",
		"SPRITES/player/walk/walk-7.png",
		"SPRITES/player/walk/walk-9.png",
		"SPRITES/player/walk/walk-11.png",
		"SPRITES/player/walk/walk-13.png",
		"SPRITES/player/walk/walk-15.png",
	], 9.0, true, pal)

	_add_frame_sequence(sf, "attack", [
		"SPRITES/player/crouch/crouch.png",
		"SPRITES/player/shoot/shoot.png",
	], 8.0, false, pal)

	_add_frame_sequence(sf, "stunned", [
		"SPRITES/player/hurt/hurt.png",
		"SPRITES/player/crouch/crouch.png",
	], 6.0, true, pal)

	_add_frame_sequence(sf, "hurt", [
		"SPRITES/player/hurt/hurt.png",
	], 8.0, false, pal)

	return sf


static func _add_spritesheet_strip(
	sf: SpriteFrames,
	anim_name: String,
	res_path: String,
	frame_w: int,
	frame_h: int,
	fps: float,
	loop_anim: bool
) -> void:
	if sf.has_animation(anim_name):
		sf.remove_animation(anim_name)
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, loop_anim)

	var tex := load_pack_texture(res_path)
	if tex == null:
		push_warning("PixelArtFactory: missing NPC spritesheet " + res_path)
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		return
	var fw := mini(frame_w, img.get_width())
	var fh := mini(frame_h, img.get_height())
	var count := maxi(1, img.get_width() / fw)
	for fi in range(count):
		var sub := img.get_region(Rect2i(fi * fw, 0, fw, fh))
		sf.add_frame(anim_name, ImageTexture.create_from_image(sub))


static func _craftpix_npc_paths(arch_name: String) -> Dictionary:
	var table := {
		"fixer_kael": {
			"idle": PACK_TOWNSPEOPLE + "1/Idle.png",
			"walk": PACK_TOWNSPEOPLE + "1/Walk.png",
		},
		"vendor_sora": {
			"idle": PACK_TOWNSPEOPLE + "9/Idle.png",
			"walk": PACK_TOWNSPEOPLE + "9/Walk.png",
		},
		"dr_mara": {
			"idle": PACK_TOWNSPEOPLE + "6/Idle.png",
			"walk": PACK_TOWNSPEOPLE + "6/Walk.png",
		},
		"scavenger_vance": {
			"idle": PACK_TOWNSPEOPLE + "4/Idle.png",
			"walk": PACK_TOWNSPEOPLE + "4/Walk.png",
		},
		"commuter_umbrella": {
			"idle": PACK_TOWNSPEOPLE + "3/Idle.png",
			"walk": PACK_TOWNSPEOPLE + "3/Walk.png",
		},
		"street_punk": {
			"idle": PACK_CYBERPUNK_SPRITES + "2 Punk/Punk_idle.png",
			"walk": PACK_CYBERPUNK_SPRITES + "2 Punk/Punk_run.png",
		},
		"armored_guard": {
			"idle": PACK_CYBERPUNK_SPRITES + "3 Cyborg/Cyborg_idle.png",
			"walk": PACK_CYBERPUNK_SPRITES + "3 Cyborg/Cyborg_run.png",
		},
		"cafe_patron": {
			"idle": PACK_TOWNSPEOPLE + "2/Idle.png",
			"walk": PACK_TOWNSPEOPLE + "2/Walk.png",
		},
		"town_5": {
			"idle": PACK_TOWNSPEOPLE + "5/Idle.png",
			"walk": PACK_TOWNSPEOPLE + "5/Walk.png",
		},
		"town_7": {
			"idle": PACK_TOWNSPEOPLE + "7/Idle.png",
			"walk": PACK_TOWNSPEOPLE + "7/Special.png",
		},
		"town_8": {
			"idle": PACK_TOWNSPEOPLE + "8/Idle.png",
			"walk": PACK_TOWNSPEOPLE + "8/Special.png",
		},
		"town_10": {
			"idle": PACK_TOWNSPEOPLE + "10/Idle.png",
			"walk": PACK_TOWNSPEOPLE + "10/Walk.png",
		},
		"town_11": {
			"idle": PACK_TOWNSPEOPLE + "11/Idle.png",
			"walk": PACK_TOWNSPEOPLE + "11/Walk.png",
		},
		"town_12": {
			"idle": PACK_TOWNSPEOPLE + "12/Idle.png",
			"walk": PACK_TOWNSPEOPLE + "12/Walk.png",
		},
	}
	return table.get(arch_name, {}) as Dictionary


static func _create_npc_archetype_frames(arch_name: String) -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	var cp_paths := _craftpix_npc_paths(arch_name)
	if not cp_paths.is_empty():
		var cp_idle := str(cp_paths["idle"])
		var cp_walk := str(cp_paths["walk"])
		if FileAccess.file_exists(ProjectSettings.globalize_path(cp_idle)):
			var cx := _measure_strip_center_x(cp_idle, 48, 48)
			_add_craftpix_strip(sf, "idle", cp_idle, cx, 5.2, true)
			if FileAccess.file_exists(ProjectSettings.globalize_path(cp_walk)):
				_add_craftpix_strip(sf, "walk", cp_walk, cx, 7.8, true)
			else:
				_add_craftpix_strip(sf, "walk", cp_idle, cx, 5.2, true)
			_npc_sprite_paths[arch_name] = {
				"idle": cp_idle,
				"walk": cp_walk
			}
			return sf

	var idle_path := NPCS_DIR + arch_name + "_idle.png"
	var walk_path := NPCS_DIR + arch_name + "_walk.png"
	_add_spritesheet_strip(sf, "idle", idle_path, 71, 67, 4.5, true)
	_add_spritesheet_strip(sf, "walk", walk_path, 71, 67, 7.2, true)
	_npc_sprite_paths[arch_name] = {
		"idle": idle_path,
		"walk": walk_path
	}
	return sf


static func _create_npc_frames(npc_id: String) -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	var pal_table := {
		"kael": {
			_rgb_key("#ffd800"): Color("#596b4d"),
			_rgb_key("#ec7809"): Color("#384531"),
			_rgb_key("#c51aea"): Color("#5c4a3a"),
			_rgb_key("#93278f"): Color("#42362b"),
			_rgb_key("#442b61"): Color("#272b33"),
			_rgb_key("#a096d1"): Color("#ffb057"),
			_rgb_key("#81709a"): Color("#b3742d"),
			_rgb_key("#ff2245"): Color("#ffe39e"),
			_rgb_key("#fcfcfc"): Color("#8f9aa8"),
		},
		"mara": {
			_rgb_key("#ffd800"): Color("#7a2d3f"),
			_rgb_key("#ec7809"): Color("#4a1925"),
			_rgb_key("#c51aea"): Color("#9eb0c4"),
			_rgb_key("#93278f"): Color("#6c7d91"),
			_rgb_key("#442b61"): Color("#2b3442"),
			_rgb_key("#a096d1"): Color("#43f0b8"),
			_rgb_key("#81709a"): Color("#229472"),
			_rgb_key("#ff2245"): Color("#c9fff0"),
			_rgb_key("#fcfcfc"): Color("#66788c"),
		},
		"sora": {
			_rgb_key("#ffd800"): Color("#2c808f"),
			_rgb_key("#ec7809"): Color("#194b57"),
			_rgb_key("#c51aea"): Color("#ff6bd6"),
			_rgb_key("#93278f"): Color("#a82c86"),
			_rgb_key("#442b61"): Color("#212638"),
			_rgb_key("#a096d1"): Color("#ffbe5c"),
			_rgb_key("#81709a"): Color("#c4752b"),
			_rgb_key("#ff2245"): Color("#73fff0"),
			_rgb_key("#fcfcfc"): Color("#ffdcf5"),
		},
		"vance": {
			_rgb_key("#ffd800"): Color("#704e38"),
			_rgb_key("#ec7809"): Color("#452c1e"),
			_rgb_key("#c51aea"): Color("#9da6b0"),
			_rgb_key("#93278f"): Color("#636b75"),
			_rgb_key("#442b61"): Color("#27292e"),
			_rgb_key("#a096d1"): Color("#e8a848"),
			_rgb_key("#81709a"): Color("#9e6820"),
			_rgb_key("#ff2245"): Color("#9eff8f"),
			_rgb_key("#fcfcfc"): Color("#877c6d"),
		},
		"citizen_0": {
			_rgb_key("#ffd800"): Color("#3b4a66"),
			_rgb_key("#ec7809"): Color("#252f42"),
			_rgb_key("#c51aea"): Color("#3a7bd5"),
			_rgb_key("#93278f"): Color("#224d8a"),
			_rgb_key("#442b61"): Color("#1c202b"),
			_rgb_key("#a096d1"): Color("#7ca0c4"),
			_rgb_key("#81709a"): Color("#4a6480"),
			_rgb_key("#ff2245"): Color("#85f0ff"),
			_rgb_key("#fcfcfc"): Color("#8f9aa8"),
		},
		"citizen_1": {
			_rgb_key("#ffd800"): Color("#633349"),
			_rgb_key("#ec7809"): Color("#3d1c2c"),
			_rgb_key("#c51aea"): Color("#2c3240"),
			_rgb_key("#93278f"): Color("#191c26"),
			_rgb_key("#442b61"): Color("#24242e"),
			_rgb_key("#a096d1"): Color("#e89264"),
			_rgb_key("#81709a"): Color("#995232"),
			_rgb_key("#ff2245"): Color("#ffd591"),
			_rgb_key("#fcfcfc"): Color("#9e8b95"),
		},
		"citizen_2": {
			_rgb_key("#ffd800"): Color("#44524a"),
			_rgb_key("#ec7809"): Color("#28332d"),
			_rgb_key("#c51aea"): Color("#d98b3f"),
			_rgb_key("#93278f"): Color("#8c511d"),
			_rgb_key("#442b61"): Color("#1f2426"),
			_rgb_key("#a096d1"): Color("#84b89f"),
			_rgb_key("#81709a"): Color("#4a7560"),
			_rgb_key("#ff2245"): Color("#b5ffda"),
			_rgb_key("#fcfcfc"): Color("#8e9c94"),
		}
	}
	var pal: Dictionary = pal_table.get(npc_id, pal_table["kael"])

	_add_frame_sequence(sf, "idle", [
		"SPRITES/player/idle/idle-1.png",
		"SPRITES/player/idle/idle-2.png",
		"SPRITES/player/idle/idle-3.png",
		"SPRITES/player/idle/idle-4.png",
	], 4.5, true, pal)

	if npc_id.begins_with("citizen"):
		_add_frame_sequence(sf, "walk", [
			"SPRITES/player/walk/walk-1.png",
			"SPRITES/player/walk/walk-3.png",
			"SPRITES/player/walk/walk-5.png",
			"SPRITES/player/walk/walk-7.png",
			"SPRITES/player/walk/walk-9.png",
			"SPRITES/player/walk/walk-11.png",
			"SPRITES/player/walk/walk-13.png",
			"SPRITES/player/walk/walk-15.png",
		], 6.5, true, pal)

	return sf


static func _create_umbrella_citizen_frames(citizen_key: String, canopy_light: Color, canopy_dark: Color) -> SpriteFrames:
	var base_sf := _create_npc_frames(citizen_key)
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	var idle_head_ys := [21, 17, 16, 17]
	var walk_head_ys := [18, 18, 16, 17, 18, 18, 16, 17]
	for spec in [
		{"name": "idle", "fps": 4.5, "ys": idle_head_ys},
		{"name": "walk", "fps": 6.5, "ys": walk_head_ys}
	]:
		var aname: String = str(spec["name"])
		if not base_sf.has_animation(aname):
			continue
		sf.add_animation(aname)
		sf.set_animation_speed(aname, float(spec["fps"]))
		sf.set_animation_loop(aname, true)
		var ys: Array = spec["ys"]
		var count := base_sf.get_frame_count(aname)
		for fi in range(count):
			var src_tex := base_sf.get_frame_texture(aname, fi)
			if src_tex == null:
				continue
			var hy := int(ys[fi % ys.size()])
			sf.add_frame(aname, _overlay_pixel_umbrella(src_tex, 35, hy, canopy_light, canopy_dark))
	return sf


static func _overlay_pixel_umbrella(tex: Texture2D, cx: int, head_top_y: int, canopy_light: Color, canopy_dark: Color) -> ImageTexture:
	var src := tex.get_image()
	if src == null or src.is_empty():
		return tex as ImageTexture
	var img := src.duplicate() as Image
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)

	var w := img.get_width()
	var h := img.get_height()
	var outline := Color("#050912")
	var shaft := Color("#6a798c")
	var highlight := canopy_light.lightened(0.22)
	var dome_bot_y := head_top_y - 3
	var dome_top_y := dome_bot_y - 8

	# Vertical umbrella handle shaft extending down beside shoulder
	var shaft_x := cx + 6
	for sy in range(dome_bot_y, mini(h, head_top_y + 16)):
		if shaft_x >= 0 and shaft_x < w and sy >= 0:
			img.set_pixel(shaft_x, sy, shaft)

	# Pixel umbrella canopy dome (23px span centered over cx + 1)
	var ucx := cx + 1
	_px(img, 0, ucx, dome_top_y - 1, outline, w, h)
	_px(img, 0, ucx, dome_top_y, shaft, w, h)
	for dy in range(1, 9):
		var py := dome_top_y + dy
		if py < 0 or py >= h:
			continue
		var half_span := int(round(11.0 * sqrt(float(dy) / 8.0)))
		for dx in range(-half_span - 1, half_span + 2):
			var px := ucx + dx
			if px < 0 or px >= w:
				continue
			if absi(dx) == half_span + 1 or (dy == 8 and absi(dx) % 5 == 0):
				img.set_pixel(px, py, outline)
			elif absi(dx) <= half_span:
				var rib: bool = (absi(dx) == 4 or absi(dx) == 8)
				var col := canopy_dark if (dx > 2 or dy >= 7 or rib) else (highlight if (dx < -2 and dy <= 4) else canopy_light)
				img.set_pixel(px, py, col)

	return ImageTexture.create_from_image(img)


static func _create_drone_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	_add_frame_sequence(sf, "idle", [
		"SPRITES/misc/drone/drone-1.png",
		"SPRITES/misc/drone/drone-2.png",
		"SPRITES/misc/drone/drone-3.png",
		"SPRITES/misc/drone/drone-4.png",
	], 8.0, true)

	_add_frame_sequence(sf, "attack", [
		"SPRITES/misc/drone/drone-3.png",
		"SPRITES/misc/drone/drone-4.png",
	], 10.0, true)

	_add_frame_sequence(sf, "stunned", [
		"SPRITES/misc/drone/drone-2.png",
	], 6.0, true)

	_add_frame_sequence(sf, "hurt", [
		"SPRITES/misc/drone/drone-4.png",
	], 6.0, false)

	_add_frame_sequence(sf, "explode", [
		"SPRITES/misc/enemy-explosion/enemy-explosion-1.png",
		"SPRITES/misc/enemy-explosion/enemy-explosion-2.png",
		"SPRITES/misc/enemy-explosion/enemy-explosion-3.png",
		"SPRITES/misc/enemy-explosion/enemy-explosion-4.png",
		"SPRITES/misc/enemy-explosion/enemy-explosion-5.png",
		"SPRITES/misc/enemy-explosion/enemy-explosion-6.png",
	], 14.0, false)

	return sf


static func _build_animated_prop_frames() -> void:
	_prop_frames.clear()

	var specs := {
		"banner_big": ["ENVIRONMENT/props/banner-big/banner-big-1.png", "ENVIRONMENT/props/banner-big/banner-big-2.png", "ENVIRONMENT/props/banner-big/banner-big-3.png", "ENVIRONMENT/props/banner-big/banner-big-4.png"],
		"banner_coke": ["ENVIRONMENT/props/banner-coke/banner-coke-1.png", "ENVIRONMENT/props/banner-coke/banner-coke-2.png", "ENVIRONMENT/props/banner-coke/banner-coke-3.png"],
		"banner_neon": ["ENVIRONMENT/props/banner-neon/banner-neon-1.png", "ENVIRONMENT/props/banner-neon/banner-neon-2.png", "ENVIRONMENT/props/banner-neon/banner-neon-3.png", "ENVIRONMENT/props/banner-neon/banner-neon-4.png"],
		"banner_scroll": ["ENVIRONMENT/props/banner-scroll/banner-scroll-1.png", "ENVIRONMENT/props/banner-scroll/banner-scroll-2.png", "ENVIRONMENT/props/banner-scroll/banner-scroll-3.png", "ENVIRONMENT/props/banner-scroll/banner-scroll-4.png"],
		"banner_side": ["ENVIRONMENT/props/banner-side/banner-side-1.png", "ENVIRONMENT/props/banner-side/banner-side-2.png", "ENVIRONMENT/props/banner-side/banner-side-3.png", "ENVIRONMENT/props/banner-side/banner-side-4.png"],
		"banner_sushi": ["ENVIRONMENT/props/banner-sushi/banner-sushi-1.png", "ENVIRONMENT/props/banner-sushi/banner-sushi-2.png", "ENVIRONMENT/props/banner-sushi/banner-sushi-3.png"],
		"monitor_face": ["ENVIRONMENT/props/monitorface/monitor-face-1.png", "ENVIRONMENT/props/monitorface/monitor-face-2.png", "ENVIRONMENT/props/monitorface/monitor-face-3.png", "ENVIRONMENT/props/monitorface/monitor-face-4.png"],
		"turret": ["SPRITES/misc/turret/turret-1.png", "SPRITES/misc/turret/turret-2.png", "SPRITES/misc/turret/turret-3.png", "SPRITES/misc/turret/turret-4.png", "SPRITES/misc/turret/turret-5.png", "SPRITES/misc/turret/turret-6.png"],
	}

	for key in specs.keys():
		var sf := SpriteFrames.new()
		if sf.has_animation("default"):
			sf.remove_animation("default")
		_add_frame_sequence(sf, "idle", specs[key], 5.5, true)
		_prop_frames[key] = sf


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

	# Detailed 28x16 pixel sidearm icon for Replaced-style tactical bottom-left HUD
	var side_img := Image.create(28, 16, false, Image.FORMAT_RGBA8)
	side_img.fill(Color(0, 0, 0, 0))
	_rect(side_img, 0, 3, 3, 22, 7, Color("#151c24"), 28, 16)
	_rect(side_img, 0, 4, 4, 21, 6, Color("#73879c"), 28, 16)
	_rect(side_img, 0, 5, 4, 19, 5, Color("#b6cbe0"), 28, 16)
	_rect(side_img, 0, 22, 4, 25, 6, Color("#49596b"), 28, 16)
	_px(side_img, 0, 21, 3, Color("#ffae52"), 28, 16) # front sight pip
	_px(side_img, 0, 5, 3, Color("#4ecdc4"), 28, 16)  # rear tritium dot
	_rect(side_img, 0, 7, 7, 18, 9, Color("#2c3745"), 28, 16)
	_rect(side_img, 0, 10, 9, 13, 11, Color("#182029"), 28, 16) # trigger guard
	_px(side_img, 0, 11, 9, Color("#e8a848"), 28, 16) # trigger
	_rect(side_img, 0, 4, 8, 8, 14, Color("#202833"), 28, 16) # grip frame
	_rect(side_img, 0, 5, 9, 7, 13, Color("#9c5c2a"), 28, 16) # wood/polymer grip scale
	_rect(side_img, 0, 14, 7, 18, 8, Color("#4ecdc4"), 28, 16) # underbarrel rail cell
	_ui_icons["hud_sidearm"] = ImageTexture.create_from_image(side_img)

	var scan := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	for y in range(4):
		var col := Color(0.0, 0.0, 0.0, 0.16) if (y % 2 == 0) else Color(0.25, 0.78, 0.75, 0.03)
		for x in range(4):
			scan.set_pixel(x, y, col)
	_scanline_tex = ImageTexture.create_from_image(scan)

	# Crisp hollow pixel rain-splash ring texture (16x16)
	var ring := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	ring.fill(Color(0, 0, 0, 0))
	for y in range(16):
		for x in range(16):
			var dist := Vector2(float(x) - 7.5, float(y) - 7.5).length()
			if dist >= 5.1 and dist <= 6.8:
				ring.set_pixel(x, y, Color(0.70, 0.88, 1.0, 0.72))
			elif dist >= 4.0 and dist < 5.1:
				ring.set_pixel(x, y, Color(0.55, 0.78, 0.96, 0.25))
	_rain_splash_ring_tex = ImageTexture.create_from_image(ring)

	# Friendly hovering companion mini-drone pixel sprite (16x16)
	var dr := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	dr.fill(Color(0, 0, 0, 0))
	_rect(dr, 0, 4, 4, 11, 9, Color("#242c3a"), 16, 16)
	_rect(dr, 0, 5, 3, 10, 4, Color("#495970"), 16, 16)
	_rect(dr, 0, 3, 5, 3, 8, Color("#5a6c85"), 16, 16)
	_rect(dr, 0, 12, 5, 12, 8, Color("#5a6c85"), 16, 16)
	_rect(dr, 0, 7, 1, 8, 2, Color("#7387a3"), 16, 16)
	_rect(dr, 0, 6, 6, 9, 7, Color("#ffffff"), 16, 16) # Optical eye core (tinted by glow color)
	_px(dr, 0, 4, 10, Color("#75e3ff"), 16, 16)
	_px(dr, 0, 11, 10, Color("#75e3ff"), 16, 16)
	_companion_drone_tex = ImageTexture.create_from_image(dr)


static func _build_surface_materials() -> void:
	# Custom PBR wet cracked asphalt shader with localized SSR puddles & sidewalk curb (Z < -1.2)
	var asp_mat := ShaderMaterial.new()
	asp_mat.shader = WET_ASPHALT_SHADER
	asp_mat.set_shader_parameter("asphalt_dark", Color("#1e2530"))
	asp_mat.set_shader_parameter("asphalt_light", Color("#2a3240"))
	asp_mat.set_shader_parameter("sidewalk_a", Color("#4a5566"))
	asp_mat.set_shader_parameter("sidewalk_b", Color("#374150"))
	asp_mat.set_shader_parameter("curb_color", Color("#647185"))
	asp_mat.set_shader_parameter("marking_color", Color("#a68a48"))
	asp_mat.set_shader_parameter("sidewalk_z", -1.20)
	asp_mat.set_shader_parameter("enable_sidewalk", 1.0)
	asp_mat.set_shader_parameter("lane_center_z", 0.48)
	asp_mat.set_shader_parameter("puddle_threshold", 0.48)
	asp_mat.set_shader_parameter("puddle_roughness", 0.04)
	asp_mat.set_shader_parameter("ripple_strength", 0.68)
	asp_mat.set_shader_parameter("bump_strength", 0.36)
	_mat_asphalt = asp_mat

	var bg_asp_mat := ShaderMaterial.new()
	bg_asp_mat.shader = WET_ASPHALT_SHADER
	bg_asp_mat.set_shader_parameter("asphalt_dark", Color("#19202a"))
	bg_asp_mat.set_shader_parameter("asphalt_light", Color("#242c38"))
	bg_asp_mat.set_shader_parameter("marking_color", Color("#9c8044"))
	bg_asp_mat.set_shader_parameter("enable_sidewalk", 0.0)
	bg_asp_mat.set_shader_parameter("lane_center_z", -13.9)
	bg_asp_mat.set_shader_parameter("puddle_threshold", 0.46)
	bg_asp_mat.set_shader_parameter("puddle_roughness", 0.04)
	bg_asp_mat.set_shader_parameter("ripple_strength", 0.70)
	bg_asp_mat.set_shader_parameter("bump_strength", 0.34)
	_mat_bg_asphalt = bg_asp_mat

	var ov_deck := try_load_override_texture("tex_deck_grating")
	_mat_deck_grating = _make_surface_mat(ov_deck if ov_deck != null else _make_deck_grating_tex(), 0.50, 0.36)

	# 5 Natural Weathered Urban PBR Materials (style 0..4 — smooth, clean, zero static speckles)
	# 1) Realistic damp brick with softer mortar contrast
	var brick_mat := ShaderMaterial.new()
	brick_mat.shader = WEATHERED_WALL_SHADER
	brick_mat.set_shader_parameter("surface_style", 1)
	brick_mat.set_shader_parameter("base_color_a", Color("#594143"))
	brick_mat.set_shader_parameter("base_color_b", Color("#3d2c2f"))
	brick_mat.set_shader_parameter("seam_color", Color("#221b1e"))
	brick_mat.set_shader_parameter("grime_color", Color("#181d25"))
	brick_mat.set_shader_parameter("rust_color", Color("#3a221a"))
	brick_mat.set_shader_parameter("bump_strength", 0.46)
	brick_mat.set_shader_parameter("roughness_min", 0.64)
	brick_mat.set_shader_parameter("roughness_max", 0.84)
	brick_mat.set_shader_parameter("metallic_amount", 0.04)
	brick_mat.set_shader_parameter("wetness_floor_y", 0.0)
	brick_mat.set_shader_parameter("wetness_height", 1.45)
	_mat_brick = brick_mat

	# 2) Weathered galvanized steel siding & metal panels
	var metal_mat := ShaderMaterial.new()
	metal_mat.shader = WEATHERED_WALL_SHADER
	metal_mat.set_shader_parameter("surface_style", 2)
	metal_mat.set_shader_parameter("base_color_a", Color("#435061"))
	metal_mat.set_shader_parameter("base_color_b", Color("#2e3947"))
	metal_mat.set_shader_parameter("seam_color", Color("#18202b"))
	metal_mat.set_shader_parameter("grime_color", Color("#161c24"))
	metal_mat.set_shader_parameter("rust_strength", 0.38)
	metal_mat.set_shader_parameter("bump_strength", 0.48)
	metal_mat.set_shader_parameter("roughness_min", 0.44)
	metal_mat.set_shader_parameter("roughness_max", 0.70)
	metal_mat.set_shader_parameter("metallic_amount", 0.44)
	metal_mat.set_shader_parameter("wetness_floor_y", 0.0)
	metal_mat.set_shader_parameter("wetness_height", 1.45)
	_mat_metal = metal_mat

	var corr_mat := ShaderMaterial.new()
	corr_mat.shader = WEATHERED_WALL_SHADER
	corr_mat.set_shader_parameter("surface_style", 2)
	corr_mat.set_shader_parameter("base_color_a", Color("#3e4e60"))
	corr_mat.set_shader_parameter("base_color_b", Color("#2a3745"))
	corr_mat.set_shader_parameter("seam_color", Color("#161e28"))
	corr_mat.set_shader_parameter("grime_color", Color("#161c25"))
	corr_mat.set_shader_parameter("rust_strength", 0.42)
	corr_mat.set_shader_parameter("bump_strength", 0.48)
	corr_mat.set_shader_parameter("roughness_min", 0.46)
	corr_mat.set_shader_parameter("roughness_max", 0.74)
	corr_mat.set_shader_parameter("metallic_amount", 0.40)
	corr_mat.set_shader_parameter("wetness_floor_y", 4.0)
	corr_mat.set_shader_parameter("wetness_height", 1.10)
	corr_mat.set_shader_parameter("enable_ground_wetness", 0.70)
	_mat_corrugated = corr_mat

	# 0) Larger weathered concrete panels with subtle rust drips
	var conc_mat := ShaderMaterial.new()
	conc_mat.shader = WEATHERED_WALL_SHADER
	conc_mat.set_shader_parameter("surface_style", 0)
	conc_mat.set_shader_parameter("base_color_a", Color("#4e5b6c"))
	conc_mat.set_shader_parameter("base_color_b", Color("#364250"))
	conc_mat.set_shader_parameter("seam_color", Color("#1d2630"))
	conc_mat.set_shader_parameter("grime_color", Color("#171e27"))
	conc_mat.set_shader_parameter("rust_strength", 0.45)
	conc_mat.set_shader_parameter("bump_strength", 0.46)
	conc_mat.set_shader_parameter("panel_scale", Vector2(2.15, 1.55))
	conc_mat.set_shader_parameter("roughness_min", 0.56)
	conc_mat.set_shader_parameter("roughness_max", 0.82)
	conc_mat.set_shader_parameter("metallic_amount", 0.06)
	conc_mat.set_shader_parameter("wetness_floor_y", 0.0)
	conc_mat.set_shader_parameter("wetness_height", 1.45)
	_mat_concrete = conc_mat

	# 3) Clean glazed night-market ceramic tiles (jade & cream/slate variants)
	var tile_mat := ShaderMaterial.new()
	tile_mat.shader = WEATHERED_WALL_SHADER
	tile_mat.set_shader_parameter("surface_style", 3)
	tile_mat.set_shader_parameter("base_color_a", Color("#315955"))
	tile_mat.set_shader_parameter("base_color_b", Color("#224243"))
	tile_mat.set_shader_parameter("seam_color", Color("#142326"))
	tile_mat.set_shader_parameter("grime_color", Color("#111b1f"))
	tile_mat.set_shader_parameter("bump_strength", 0.44)
	tile_mat.set_shader_parameter("roughness_min", 0.16)
	tile_mat.set_shader_parameter("roughness_max", 0.34)
	tile_mat.set_shader_parameter("metallic_amount", 0.08)
	tile_mat.set_shader_parameter("wetness_floor_y", 0.0)
	tile_mat.set_shader_parameter("wetness_height", 1.45)
	_mat_ceramic_tile = tile_mat

	var tile_cream := ShaderMaterial.new()
	tile_cream.shader = WEATHERED_WALL_SHADER
	tile_cream.set_shader_parameter("surface_style", 3)
	tile_cream.set_shader_parameter("base_color_a", Color("#585850"))
	tile_cream.set_shader_parameter("base_color_b", Color("#404340"))
	tile_cream.set_shader_parameter("seam_color", Color("#1d2224"))
	tile_cream.set_shader_parameter("grime_color", Color("#171b20"))
	tile_cream.set_shader_parameter("bump_strength", 0.44)
	tile_cream.set_shader_parameter("roughness_min", 0.18)
	tile_cream.set_shader_parameter("roughness_max", 0.36)
	tile_cream.set_shader_parameter("metallic_amount", 0.06)
	tile_cream.set_shader_parameter("wetness_floor_y", 0.0)
	tile_cream.set_shader_parameter("wetness_height", 1.45)
	_mat_ceramic_cream = tile_cream

	# 4) Painted plaster facades with grime, posters, and flaking paint under awnings
	var plaster_mat := ShaderMaterial.new()
	plaster_mat.shader = WEATHERED_WALL_SHADER
	plaster_mat.set_shader_parameter("surface_style", 4)
	plaster_mat.set_shader_parameter("base_color_a", Color("#58504b"))
	plaster_mat.set_shader_parameter("base_color_b", Color("#403a3a"))
	plaster_mat.set_shader_parameter("undercoat_color", Color("#2c2528"))
	plaster_mat.set_shader_parameter("seam_color", Color("#1d1a1f"))
	plaster_mat.set_shader_parameter("grime_color", Color("#171a20"))
	plaster_mat.set_shader_parameter("poster_strength", 0.72)
	plaster_mat.set_shader_parameter("bump_strength", 0.40)
	plaster_mat.set_shader_parameter("roughness_min", 0.66)
	plaster_mat.set_shader_parameter("roughness_max", 0.86)
	plaster_mat.set_shader_parameter("metallic_amount", 0.02)
	plaster_mat.set_shader_parameter("wetness_floor_y", 0.0)
	plaster_mat.set_shader_parameter("wetness_height", 1.45)
	_mat_plaster = plaster_mat

	var plaster_teal := ShaderMaterial.new()
	plaster_teal.shader = WEATHERED_WALL_SHADER
	plaster_teal.set_shader_parameter("surface_style", 4)
	plaster_teal.set_shader_parameter("base_color_a", Color("#374d56"))
	plaster_teal.set_shader_parameter("base_color_b", Color("#283940"))
	plaster_teal.set_shader_parameter("undercoat_color", Color("#20262e"))
	plaster_teal.set_shader_parameter("seam_color", Color("#172028"))
	plaster_teal.set_shader_parameter("grime_color", Color("#141b22"))
	plaster_teal.set_shader_parameter("poster_strength", 0.70)
	plaster_teal.set_shader_parameter("bump_strength", 0.40)
	plaster_teal.set_shader_parameter("roughness_min", 0.64)
	plaster_teal.set_shader_parameter("roughness_max", 0.84)
	plaster_teal.set_shader_parameter("metallic_amount", 0.03)
	plaster_teal.set_shader_parameter("wetness_floor_y", 0.0)
	plaster_teal.set_shader_parameter("wetness_height", 1.45)
	_mat_plaster_teal = plaster_teal

	var ov_crate := try_load_override_texture("tex_crate")
	_mat_crate = _make_surface_mat(ov_crate if ov_crate != null else _make_crate_tex(), 0.68, 0.24)

	_mat_shutter = _make_surface_mat(_make_shutter_tex(), 0.64, 0.30)

	var sewer_mat := ShaderMaterial.new()
	sewer_mat.shader = WEATHERED_WALL_SHADER
	sewer_mat.set_shader_parameter("surface_style", 0)
	sewer_mat.set_shader_parameter("base_color_a", Color("#3b4954"))
	sewer_mat.set_shader_parameter("base_color_b", Color("#28333b"))
	sewer_mat.set_shader_parameter("seam_color", Color("#12191f"))
	sewer_mat.set_shader_parameter("grime_color", Color("#0e1518"))
	sewer_mat.set_shader_parameter("rust_strength", 0.75)
	sewer_mat.set_shader_parameter("panel_scale", Vector2(2.0, 1.5))
	sewer_mat.set_shader_parameter("roughness_min", 0.55)
	sewer_mat.set_shader_parameter("roughness_max", 0.84)
	sewer_mat.set_shader_parameter("metallic_amount", 0.08)
	sewer_mat.set_shader_parameter("wetness_floor_y", -5.5)
	sewer_mat.set_shader_parameter("wetness_height", 1.25)
	_mat_sewer_concrete = sewer_mat

	_mat_sewer_water = StandardMaterial3D.new()
	_mat_sewer_water.albedo_color = Color("#0b1a1c")
	_mat_sewer_water.roughness = 0.07
	_mat_sewer_water.metallic = 0.38

	_mat_clinic_tile = _make_surface_mat(_make_clinic_tile_tex(), 0.42, 0.14)

	# Varied Tier 2 Midground Building Materials (5 natural surfaces + subtle twilight distance haze)
	var win_near := _make_skyline_facade_textures(false)
	var win_far := _make_skyline_facade_textures(true)

	var make_mid_mat := func(style_id: int, col_a: Color, col_b: Color, rough_lo: float, rough_hi: float, metal_amt: float) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = WEATHERED_WALL_SHADER
		m.set_shader_parameter("surface_style", style_id)
		m.set_shader_parameter("base_color_a", col_a)
		m.set_shader_parameter("base_color_b", col_b)
		m.set_shader_parameter("seam_color", Color("#192432"))
		m.set_shader_parameter("grime_color", Color("#151e2a"))
		m.set_shader_parameter("bump_strength", 0.36)
		m.set_shader_parameter("rust_strength", 0.25)
		m.set_shader_parameter("roughness_min", rough_lo)
		m.set_shader_parameter("roughness_max", rough_hi)
		m.set_shader_parameter("metallic_amount", metal_amt)
		m.set_shader_parameter("enable_ground_wetness", 1.0)
		m.set_shader_parameter("enable_window_grid", 1.0)
		m.set_shader_parameter("window_grid_tex", win_near[0])
		m.set_shader_parameter("window_emit_tex", win_near[1])
		m.set_shader_parameter("window_uv_scale", Vector2(0.088, 0.078))
		m.set_shader_parameter("window_emission_energy", 0.56)
		m.set_shader_parameter("enable_distance_haze", 1.0)
		m.set_shader_parameter("haze_color", Color("#182c42"))
		m.set_shader_parameter("haze_near_z", -18.0)
		m.set_shader_parameter("haze_far_z", -58.0)
		m.set_shader_parameter("haze_max_amount", 0.52)
		m.set_shader_parameter("ambient_lift_energy", 0.22)
		return m

	_mat_midground_brick = make_mid_mat.call(1, Color("#493d44"), Color("#342b33"), 0.64, 0.84, 0.05)
	_mat_midground_concrete = make_mid_mat.call(0, Color("#425266"), Color("#2e3b4d"), 0.58, 0.82, 0.08)
	_mat_midground_corrugated = make_mid_mat.call(2, Color("#394959"), Color("#273442"), 0.46, 0.72, 0.38)
	_mat_midground_tile = make_mid_mat.call(3, Color("#2a4d4d"), Color("#1e393b"), 0.22, 0.40, 0.08)
	_mat_midground_plaster = make_mid_mat.call(4, Color("#494444"), Color("#353338"), 0.66, 0.86, 0.03)

	# Varied Tier 3 Megastructure Skyline Materials (skyline_tower.gdshader, 4 distinct architectural archetypes)
	_skyline_variants.clear()
	for s_idx in range(4):
		var sm := ShaderMaterial.new()
		sm.shader = SKYLINE_TOWER_SHADER
		sm.set_shader_parameter("tower_style", s_idx)
		sm.set_shader_parameter("tower_seed", float(s_idx) * 7.3 + 1.5)
		sm.set_shader_parameter("tower_dark", Color("#111f2f").lerp(Color("#17273b"), float(s_idx % 2) * 0.40))
		sm.set_shader_parameter("tower_light", Color("#1c2f46").lerp(Color("#243b56"), float(s_idx) * 0.24))
		sm.set_shader_parameter("haze_color", Color("#182c42"))
		sm.set_shader_parameter("window_density", 0.24 + float(s_idx % 3) * 0.05)
		sm.set_shader_parameter("window_emission_energy", 0.42 if s_idx != 2 else 0.32)
		sm.set_shader_parameter("near_z", -28.0)
		sm.set_shader_parameter("far_z", -86.0)
		_skyline_variants.append(sm)

	_mat_skyline_near = _skyline_variants[0]
	_mat_skyline_far = _skyline_variants[2]

	var sky_fallback := ShaderMaterial.new()
	sky_fallback.shader = WEATHERED_WALL_SHADER
	sky_fallback.set_shader_parameter("surface_style", 0)
	sky_fallback.set_shader_parameter("window_grid_tex", win_far[0])
	sky_fallback.set_shader_parameter("window_emit_tex", win_far[1])
	sky_fallback.set_shader_parameter("enable_window_grid", 1.0)
	sky_fallback.set_shader_parameter("enable_distance_haze", 1.0)
	sky_fallback.set_shader_parameter("haze_color", Color("#182c42"))

	var ov_fence := try_load_override_texture("tex_fence")
	var fence_tex := ov_fence if ov_fence != null else _make_fence_tex()
	_mat_fence = StandardMaterial3D.new()
	_mat_fence.albedo_texture = fence_tex
	_mat_fence.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mat_fence.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_mat_fence.alpha_scissor_threshold = 0.5
	_mat_fence.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_fence.roughness = 0.72
	_mat_fence.metallic = 0.35
	_mat_fence.uv1_triplanar = true
	_mat_fence.uv1_world_triplanar = true
	_mat_fence.uv1_scale = Vector3(1.0, 1.0, 1.0)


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


static func _puddle_mask(x: int, y: int) -> float:
	# Broad sweeping rainwater puddles & longitudinal tire tracks (non-repetitive at 0.14 uv scale)
	var fx := float(x) / 128.0 * TAU
	var fy := float(y) / 128.0 * TAU
	var w := (
		0.52 * sin(fx + 0.45 * sin(fy * 2.0 + 0.5))
		+ 0.32 * cos(fy * 1.0 - fx + 1.1)
		+ 0.16 * sin(fx * 2.0 + fy * 2.0)
	)
	var track := 0.25 * exp(-pow((float(y) - 44.0) / 14.0, 2.0)) + 0.20 * exp(-pow((float(y) - 88.0) / 14.0, 2.0))
	return clampf(w * 0.45 + 0.36 + track, 0.0, 1.0)


static func _make_asphalt_tex() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var base := Color("#161c26")
	for y in range(128):
		for x in range(128):
			var n := (_hash(x, y, 5) - 0.5) * 0.055
			var wet := _puddle_mask(x, y)
			var col := base.lightened(maxf(0.0, n)).darkened(maxf(0.0, -n))
			if wet > 0.58:
				col = col.darkened(clampf((wet - 0.58) * 0.55, 0.0, 0.22))
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_asphalt_roughness_tex() -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var wet := _puddle_mask(x, y)
			var grain := (_hash(x, y, 7) - 0.5) * 0.06
			var r := lerpf(0.56, 0.08, smoothstep(0.45, 0.78, wet)) + grain
			r = clampf(r, 0.06, 0.65)
			img.set_pixel(x, y, Color(r, r, r, 1.0))
	return ImageTexture.create_from_image(img)


static func _make_deck_grating_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#27303c")
	var slot := Color("#131820")
	for y in range(64):
		for x in range(64):
			var col := base
			if y % 16 == 0 or x % 16 == 0:
				col = Color("#3d4a5c")
			elif (x % 4 == 1) and (y % 4 == 1):
				col = slot
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_brick_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#2a242e")
	var mortar := Color("#161219")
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
	var base := Color("#2e3745")
	for y in range(64):
		for x in range(64):
			var n := (_hash(x >> 2, y, 73) - 0.5) * 0.04
			var col := base.lightened(maxf(0.0, n)).darkened(maxf(0.0, -n))
			if x % 32 == 0 or y % 32 == 0:
				col = col.darkened(0.32)
			elif x % 32 == 1 or y % 32 == 1:
				col = col.lightened(0.14)
			if (x % 32 == 4 or x % 32 == 27) and (y % 32 == 4 or y % 32 == 27):
				col = Color("#58687d")
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_concrete_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var base := Color("#323b47")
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
	var base := Color("#2c3c42")
	for y in range(64):
		for x in range(64):
			var col := base
			if x <= 3 or x >= 60 or y <= 3 or y >= 60:
				col = Color("#182026")
			elif x == 4 or y == 4 or x == 59 or y == 59:
				col = Color("#4d6269")
			elif (x % 8 == 0) and y > 8 and y < 55:
				col = base.darkened(0.22)
			elif y == 28 or y == 29:
				col = Color("#b5843d")
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _make_shutter_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		var col := Color("#212934")
		if y % 6 == 0:
			col = Color("#141920")
		elif y % 6 == 1:
			col = Color("#343f4d")
		for x in range(64):
			if x <= 2 or x >= 61:
				img.set_pixel(x, y, Color("#151b24"))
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


static func _make_clinic_tile_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var tile_a := Color("#232d38")
	var tile_b := Color("#1d2630")
	var grout := Color("#12171e")
	for y in range(64):
		for x in range(64):
			if x % 16 == 0 or y % 16 == 0:
				img.set_pixel(x, y, grout)
			else:
				var checker := ((x / 16) + (y / 16)) % 2 == 0
				var base := tile_a if checker else tile_b
				var n := (_hash(x, y, 107) - 0.5) * 0.03
				img.set_pixel(x, y, base.lightened(maxf(0.0, n)).darkened(maxf(0.0, -n)))
	return ImageTexture.create_from_image(img)


static func _make_skyline_facade_textures(is_far: bool) -> Array[ImageTexture]:
	var sz := 128
	var alb := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var em := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var hull_a := Color("#1a2b3d") if is_far else Color("#21344a")
	var hull_b := Color("#21354c") if is_far else Color("#293f57")
	var frame_col := Color("#142131")
	var amber_win := Color("#d99446") if is_far else Color("#f2ac58")
	var teal_win := Color("#3a858f") if is_far else Color("#4ca4b0")
	var red_win := Color("#b0464c")
	var dark_pane := Color("#152334")

	for y in range(sz):
		var floor_idx := y / 10
		var local_y := y % 10
		var is_slab := (local_y <= 2)
		for x in range(sz):
			var bay_idx := x / 6
			var local_x := x % 6
			var is_mullion := (local_x == 0 or local_x == 5)
			if is_slab or is_mullion:
				var rib := hull_b if (y % 20 == 0) else frame_col
				alb.set_pixel(x, y, rib)
				em.set_pixel(x, y, Color(0, 0, 0, 1))
			else:
				var pane_hash := _hash(bay_idx, floor_idx, 191 if is_far else 97)
				var cluster_hash := _hash(bay_idx / 3, floor_idx / 2, 313)
				var is_lit := (pane_hash > (0.76 if is_far else 0.64)) and (cluster_hash > 0.25)
				if is_lit:
					var cpick := _hash(bay_idx, floor_idx, 409)
					var wcol := amber_win if cpick > 0.30 else (red_win if cpick < 0.08 else teal_win)
					var v_shade := 0.52 if (local_y <= 4 or local_y == 9) else (0.78 + 0.22 * _hash(bay_idx, floor_idx, 503))
					var c := Color(wcol.r * v_shade, wcol.g * v_shade, wcol.b * v_shade, 1.0)
					alb.set_pixel(x, y, c)
					em.set_pixel(x, y, c)
				else:
					var shade := hull_a if ((x + y) % 4 == 0) else dark_pane
					alb.set_pixel(x, y, shade)
					em.set_pixel(x, y, Color(0, 0, 0, 1))

	return [ImageTexture.create_from_image(alb), ImageTexture.create_from_image(em)]


const _FONT_5X7 := {
	"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
	"B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
	"C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"],
	"D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
	"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
	"F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
	"G": ["01111", "10000", "10000", "10111", "10001", "10001", "01110"],
	"H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
	"I": ["01110", "00100", "00100", "00100", "00100", "00100", "01110"],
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
	"6": ["01110", "10000", "10000", "11110", "10001", "10001", "01110"],
	"7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
	"8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
	"9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"],
	"&": ["01100", "10010", "10100", "01000", "10101", "10010", "01101"],
	"+": ["00000", "00100", "00100", "11111", "00100", "00100", "00000"],
	"-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
	"/": ["00001", "00010", "00010", "00100", "01000", "01000", "10000"],
	":": ["00000", "00100", "00100", "00000", "00100", "00100", "00000"],
	" ": ["00000", "00000", "00000", "00000", "00000", "00000", "00000"],
}


static func _draw_pixel_text(alb: Image, em: Image, text: String, start_x: int, start_y: int, scale: int, col: Color, emit_col: Color) -> void:
	var cursor_x := start_x
	var upper := text.to_upper()
	var glow := col.darkened(0.55)
	for i in range(upper.length()):
		var ch := upper.substr(i, 1)
		var glyph: Array = _FONT_5X7.get(ch, _FONT_5X7[" "])
		for row in range(7):
			var line: String = glyph[row]
			for c in range(5):
				if line.substr(c, 1) == "1":
					var px := cursor_x + c * scale
					var py := start_y + row * scale
					for dy in range(scale):
						for dx in range(scale):
							var tx := px + dx
							var ty := py + dy
							if tx >= 1 and tx < alb.get_width() - 1 and ty >= 1 and ty < alb.get_height() - 1:
								alb.set_pixel(tx, ty, col)
								em.set_pixel(tx, ty, emit_col)
							# Soft 1px drop halo on adjacent pixel
							if tx + 1 < alb.get_width() - 1 and ty + 1 < alb.get_height() - 1:
								if em.get_pixel(tx + 1, ty + 1).r < 0.05:
									alb.set_pixel(tx + 1, ty + 1, glow)
		cursor_x += 6 * scale


static func create_weathered_sign_material(label: String, accent: Color, bg: Color = Color("#0c141d"), width_px: int = 112, height_px: int = 28, emit_energy: float = 0.72) -> StandardMaterial3D:
	ensure_initialized()
	var key := "%s_%s_%s_%dx%d" % [label, accent.to_html(false), bg.to_html(false), width_px, height_px]
	if _sign_mat_cache.has(key):
		return _sign_mat_cache[key] as StandardMaterial3D

	var alb := Image.create(width_px, height_px, false, Image.FORMAT_RGBA8)
	var em := Image.create(width_px, height_px, false, Image.FORMAT_RGBA8)
	var frame := Color("#1c2530")
	var frame_dark := Color("#0a0f15")
	var grime := Color("#080c11")

	for y in range(height_px):
		for x in range(width_px):
			var is_outer := (x == 0 or y == 0 or x == width_px - 1 or y == height_px - 1)
			var is_rim := (x == 2 or y == 2 or x == width_px - 3 or y == height_px - 3)
			var is_border := (x <= 1 or y <= 1 or x >= width_px - 2 or y >= height_px - 2)
			var noise := (_hash(x, y, 71) - 0.5) * 0.08
			if is_outer:
				alb.set_pixel(x, y, frame_dark)
				em.set_pixel(x, y, Color(0, 0, 0, 1))
			elif is_border:
				alb.set_pixel(x, y, frame.lightened(maxf(0.0, noise)))
				em.set_pixel(x, y, Color(0, 0, 0, 1))
			elif is_rim and (x % 2 == 0 or y % 2 == 0):
				var rim_c := accent.darkened(0.35)
				alb.set_pixel(x, y, rim_c)
				em.set_pixel(x, y, rim_c * 0.45)
			else:
				var streak := _hash(x >> 1, y >> 2, 137)
				var base := bg.darkened(0.25 if streak > 0.78 else 0.0)
				if streak > 0.90:
					base = grime
				alb.set_pixel(x, y, base)
				em.set_pixel(x, y, Color(0, 0, 0, 1))

	# Rivets in corners
	for rx in [3, width_px - 4]:
		for ry in [3, height_px - 4]:
			alb.set_pixel(rx, ry, Color("#4f5e70"))

	# Auto-fit 5x7 font scale (2x or 1x)
	var text_len := maxi(1, label.length())
	var scale := 2 if (text_len * 12 <= width_px - 10 and height_px >= 22) else 1
	var text_w := (text_len * 6 - 1) * scale
	var text_h := 7 * scale
	var sx := maxi(4, (width_px - text_w) / 2)
	var sy := maxi(4, (height_px - text_h) / 2)
	_draw_pixel_text(alb, em, label, sx, sy, scale, accent.lightened(0.15), accent)

	var alb_tex := ImageTexture.create_from_image(alb)
	var em_tex := ImageTexture.create_from_image(em)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = alb_tex
	mat.emission_enabled = true
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_texture = em_tex
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = emit_energy
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.65
	mat.metallic = 0.28
	_sign_mat_cache[key] = mat
	return mat


const _CHINATOWN_GLYPHS_9X9 := {
	# Stylized 9x9 Kanji / Hanzi pixel glyphs for authentic Chinatown-cyberpunk shop & street signage
	"RAMEN_A": [
		"111111111",
		"001010100",
		"111111111",
		"101010101",
		"111111111",
		"101010101",
		"111111111",
		"001000100",
		"010000010",
	],
	"RAMEN_B": [
		"111111111",
		"100010001",
		"101111101",
		"101010101",
		"101111101",
		"100010001",
		"111111111",
		"000010000",
		"011111110",
	],
	"CYBER_A": [
		"111111111",
		"000010000",
		"111111111",
		"101010101",
		"111111111",
		"101010101",
		"111111111",
		"000010000",
		"000011111",
	],
	"CYBER_B": [
		"010011110",
		"111010010",
		"010011110",
		"101010010",
		"010011110",
		"111001010",
		"010010010",
		"101100010",
		"000000110",
	],
	"NIGHT_A": [
		"000010000",
		"111111111",
		"001000100",
		"011011110",
		"101010010",
		"001001100",
		"001001100",
		"001010010",
		"001100001",
	],
	"MARKET_B": [
		"000010000",
		"111111111",
		"000000000",
		"011111110",
		"010010010",
		"010010010",
		"010010110",
		"000010000",
		"000010000",
	],
	"DRAGON_A": [
		"001010000",
		"111111111",
		"010100100",
		"111110111",
		"001010100",
		"011110111",
		"010010100",
		"100010111",
		"000010001",
	],
	"TEA_A": [
		"001000100",
		"111111111",
		"001000100",
		"000010000",
		"001101100",
		"110000011",
		"011111110",
		"000010000",
		"001010100",
	],
}


static func _draw_kanji_glyph(alb: Image, em: Image, glyph_key: String, x0: int, y0: int, scale: int, col: Color, emit_col: Color) -> void:
	var rows: Array = _CHINATOWN_GLYPHS_9X9.get(glyph_key, _CHINATOWN_GLYPHS_9X9["RAMEN_A"])
	for ry in range(rows.size()):
		var line: String = str(rows[ry])
		for rx in range(line.length()):
			if line.substr(rx, 1) == "1":
				for dy in range(scale):
					for dx in range(scale):
						var tx := x0 + rx * scale + dx
						var ty := y0 + ry * scale + dy
						if tx >= 1 and tx < alb.get_width() - 1 and ty >= 1 and ty < alb.get_height() - 1:
							alb.set_pixel(tx, ty, col)
							em.set_pixel(tx, ty, emit_col)


static func create_chinatown_sign_material(
	glyphs: Array,
	sub_label: String,
	accent: Color,
	bg: Color = Color("#12090c"),
	vertical: bool = true,
	emit_energy: float = 0.72
) -> StandardMaterial3D:
	ensure_initialized()
	var key := "cn_%s_%s_%s_%s_%s" % [",".join(glyphs), sub_label, accent.to_html(false), bg.to_html(false), str(vertical)]
	if _sign_mat_cache.has(key):
		return _sign_mat_cache[key] as StandardMaterial3D

	var width_px := 36 if vertical else 96
	var height_px := 84 if vertical else 30
	var alb := Image.create(width_px, height_px, false, Image.FORMAT_RGBA8)
	var em := Image.create(width_px, height_px, false, Image.FORMAT_RGBA8)
	var rim_col := accent.darkened(0.32)

	for y in range(height_px):
		for x in range(width_px):
			var is_border := (x <= 1 or y <= 1 or x >= width_px - 2 or y >= height_px - 2)
			var is_trim := (x == 2 or y == 2 or x == width_px - 3 or y == height_px - 3)
			if is_border:
				alb.set_pixel(x, y, Color("#0b0f14"))
				em.set_pixel(x, y, Color(0, 0, 0, 1))
			elif is_trim:
				alb.set_pixel(x, y, rim_col)
				em.set_pixel(x, y, rim_col * 0.40)
			else:
				var streak := _hash(x >> 1, y >> 2, 271)
				var base := bg.darkened(0.22 if streak > 0.75 else 0.0)
				alb.set_pixel(x, y, base)
				em.set_pixel(x, y, base * 0.12)

	var bright_c := accent.lightened(0.18)
	if vertical:
		var gy := 6
		for gk in glyphs:
			_draw_kanji_glyph(alb, em, str(gk), 9, gy, 2, bright_c, accent)
			gy += 22
		var trimmed := sub_label.left(5)
		if not trimmed.is_empty() and gy + 10 < height_px:
			var tw := maxi(1, trimmed.length() * 6 - 1)
			var tx := maxi(3, (width_px - tw) / 2)
			_draw_pixel_text(alb, em, trimmed, tx, height_px - 12, 1, Color("#ffe3ad"), accent * 0.78)
	else:
		var gx := 6
		for gk in glyphs:
			_draw_kanji_glyph(alb, em, str(gk), gx, 6, 2, bright_c, accent)
			gx += 22
		if not sub_label.is_empty():
			_draw_pixel_text(alb, em, sub_label.left(7), gx + 2, 11, 1, Color("#ffe3ad"), accent * 0.85)

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.emission_enabled = true
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_texture = ImageTexture.create_from_image(em)
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = emit_energy
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.58
	mat.metallic = 0.22
	_sign_mat_cache[key] = mat
	return mat


static func get_vending_front_material(accent: Color) -> StandardMaterial3D:
	ensure_initialized()
	var key := accent.to_html(false)
	if _vending_mat_cache.has(key):
		return _vending_mat_cache[key] as StandardMaterial3D

	var w := 32
	var h := 48
	var alb := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var em := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var is_frame := (x <= 1 or x >= w - 2 or y <= 1 or y >= h - 2)
			if is_frame:
				alb.set_pixel(x, y, Color("#151c24"))
				em.set_pixel(x, y, Color(0, 0, 0, 1))
			else:
				alb.set_pixel(x, y, Color("#0a1017"))
				em.set_pixel(x, y, Color(0, 0, 0, 1))

	# 4 illuminated drink shelves inside glass case (never a flat single glowing square!)
	var can_cols := [accent, Color("#e8a848"), Color("#4ecdc4"), Color("#d94854")]
	for row_i in range(4):
		var sy := 4 + row_i * 8
		for x in range(3, w - 3):
			alb.set_pixel(x, sy + 5, Color("#24303d"))
			alb.set_pixel(x, sy, accent.darkened(0.45))
			em.set_pixel(x, sy, accent * 0.25)
		for ci in range(5):
			var cx := 4 + ci * 5
			var ccol: Color = can_cols[(row_i + ci) % can_cols.size()]
			_rect(alb, 0, cx, sy + 1, cx + 2, sy + 4, ccol, w, h)
			_rect(em, 0, cx, sy + 1, cx + 2, sy + 4, ccol * 0.65, w, h)

	# Bottom pickup flap & coin slot
	_rect(alb, 0, 4, 38, w - 5, 44, Color("#161d26"), w, h)
	_rect(alb, 0, 6, 40, w - 7, 42, Color("#070a0f"), w, h)

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(alb)
	mat.emission_enabled = true
	mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	mat.emission_texture = ImageTexture.create_from_image(em)
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = 0.62
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.22
	mat.metallic = 0.18
	_vending_mat_cache[key] = mat
	return mat
