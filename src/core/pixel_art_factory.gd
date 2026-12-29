class_name PixelArtFactory
extends RefCounted

## Real pixel-art SpriteFrames, animated pack props, tileset surface materials,
## UI icons, and Blender .glb 3D model loader for SECTOR ZERO.

const OVERRIDE_DIR: String = "res://assets/sprites/"
const ARTHUR_DIR: String = "res://assets/sprites/arthur/"
const PLAYER_COMBAT_DIR: String = "res://assets/sprites/player_combat/"
const NPCS_DIR: String = "res://assets/sprites/npcs/"
const OUTSKIRTS_SPRITES_DIR: String = "res://assets/sprites/outskirts/"
const CLOUDHAVEN_SPRITES_DIR: String = "res://assets/sprites/cloudhaven/"
const COMPANION_SPRITES_DIR: String = "res://assets/sprites/companion/"
const FACTION_D07_DIR: String = "res://assets/sprites/factions/d07/"
const FACTION_SPIRE_DIR: String = "res://assets/sprites/factions/spire/"
const PACK_WARPED: String = "res://assets/packs/warped_city/warped city files/"
const PACK_STREET: String = "res://assets/packs/cyberpunk_street/cyberpunk-street-files/PNG/"
const PACK_TOWNSPEOPLE: String = "res://assets/packs/townspeople_cyberpunk/"
const PACK_CYBERPUNK_SPRITES: String = "res://assets/packs/cyberpunk_sprites/"
const PACK_BOSSES: String = "res://assets/packs/bosses/"
const PACK_CITY_ENEMIES: String = "res://assets/packs/city_enemies/"
const PACK_SCIFI_ANTAGONISTS: String = "res://assets/packs/scifi_antagonists/"
const PACK_INDUSTRIAL_ZONE: String = "res://assets/packs/industrial_zone/"
const PBR_EXTRACTED_DIR: String = "res://assets/textures_pbr/extracted/"
const MODELS_DIR: String = "res://assets/models/"

const WET_ASPHALT_SHADER := preload("res://shaders/wet_asphalt.gdshader")
const WEATHERED_WALL_SHADER := preload("res://shaders/weathered_wall.gdshader")
const SKYLINE_TOWER_SHADER := preload("res://shaders/skyline_tower.gdshader")
const VOLUMETRIC_BEAM_SHADER := preload("res://shaders/volumetric_beam.gdshader")
const GROUND_POOL_SHADER := preload("res://shaders/ground_light_pool.gdshader")
const RECESSED_WINDOW_SHADER := preload("res://shaders/recessed_window_interior.gdshader")
const PALETTE_SWAP_SHADER := preload("res://shaders/pixel_palette_swap.gdshader")
const OUTSKIRTS_GROUND_SHADER := preload("res://shaders/pbr_outskirts_ground.gdshader")
const FOLIAGE_SWAY_SHADER := preload("res://shaders/foliage_sway.gdshader")
const OUTSKIRTS_WHEAT_SHADER := preload("res://shaders/outskirts_wheat_sway.gdshader")

const HUMAN_PIXEL_SIZE: float = 0.038
const CRAFTPIX_PIXEL_SIZE: float = 0.052
const DRONE_PIXEL_SIZE: float = 0.025

const NPC_ARCHETYPES: Array[String] = [
	"fixer_kael",
	"vendor_sora",
	"dr_mara",
	"scavenger_vance",
	"broker_nyx",
	"archivist_lyra",
	"commuter_umbrella",
	"street_punk",
	"armored_guard",
	"cafe_patron",
	"town_5",
	"town_7",
	"town_8",
	"town_10",
	"town_11",
	"town_12",
	"cloud_kimono_sakura",
	"cloud_yukata_indigo",
	"cloud_merchant_tea",
	"cloud_lantern_bearer",
	"cloud_shrine_attendant",
	"cloud_elder_scholar",
	"d07_npc_mechanic",
	"d07_npc_ramen_chef",
	"d07_npc_scavenger",
	"d07_npc_commuter_mask",
	"d07_npc_dockworker",
	"d07_npc_sailor",
	"d07_npc_customs_broker",
	"d07_npc_crane_tech",
	"spire_npc_scientist",
	"spire_npc_hazmat",
	"spire_npc_tech_officer",
	"spire_npc_elena",
	"homesteader_mara",
	"outskirts_scout",
	"kairo"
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
static var _companion_kairo_frames: SpriteFrames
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
static var _enemy_frames_map: Dictionary = {}
static var _enemy_meta_map: Dictionary = {}
static var _cloudhaven_creature_frames: Dictionary = {}
static var _cloudhaven_creature_meta: Dictionary = {}
static var _boss_frames_map: Dictionary = {}
static var _boss_meta_map: Dictionary = {}
static var _industrial_anim_frames: Dictionary = {}
static var _prop_frames: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _pbr_tex_cache: Dictionary = {}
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
static var _contact_shadow_tex: ImageTexture
static var _contact_shadow_mat: StandardMaterial3D

static var _mat_asphalt: Material
static var _mat_bg_asphalt: Material
static var _mat_outskirts_ground: Material
static var _mat_bunker_concrete: Material
static var _mat_tmart_floor: Material
static var _mat_foliage_sway: Material
static var _mat_foliage_dark: Material
static var _outskirts_pine_texs: Array[Texture2D] = []
static var _outskirts_cypress_texs: Array[Texture2D] = []
static var _outskirts_cypress_canopy_texs: Array[Texture2D] = []
static var _outskirts_sakura_texs: Array[Texture2D] = []
static var _outskirts_sakura_canopy_texs: Array[Texture2D] = []
static var _outskirts_wildflower_mats: Array[Material] = []
static var _outskirts_wildflower_fg_mats: Array[Material] = []
static var _outskirts_shrub_mats: Array[Material] = []
static var _outskirts_chainlink_mat: StandardMaterial3D = null
static var _outskirts_bird_tex: Texture2D = null
static var _outskirts_grass_mats: Array[Material] = []
static var _outskirts_grass_dark_mats: Array[Material] = []
static var _outskirts_wheat_fg_mats: Array[Material] = []
static var _outskirts_wheat_mid_mats: Array[Material] = []
static var _outskirts_wheat_row_mats: Array[Material] = []
static var _outskirts_wheat_far_row_mats: Array[Material] = []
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
static var _far_skyline_variants: Array[Material] = []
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


static func _get_readable_rgba8_image(tex: Texture2D) -> Image:
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


static func safe_play(sprite: AnimatedSprite3D, anim_name: String) -> void:
	if sprite == null or sprite.sprite_frames == null:
		return
	if sprite.sprite_frames.has_animation(anim_name):
		if sprite.animation != anim_name or not sprite.is_playing():
			sprite.play(anim_name)
	elif sprite.sprite_frames.has_animation("idle"):
		if sprite.animation != "idle" or not sprite.is_playing():
			sprite.play("idle")


static func load_pbr_texture(res_path: String) -> Texture2D:
	if _pbr_tex_cache.has(res_path):
		return _pbr_tex_cache[res_path] as Texture2D

	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is Texture2D:
			tex = loaded as Texture2D
		else:
			push_warning("PixelArtFactory: PBR resource is not Texture2D: %s" % res_path)
	else:
		push_warning("PixelArtFactory: Missing PBR resource path: %s" % res_path)
	if tex != null:
		_pbr_tex_cache[res_path] = tex
	return tex


static func load_pack_texture(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path] as Texture2D

	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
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
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is Texture2D:
			var img := _get_readable_rgba8_image(loaded as Texture2D)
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


static func get_npc_pixel_size(arch_name: String, sf: SpriteFrames) -> float:
	if arch_name == "kairo":
		return get_companion_pixel_size("kairo")
	if arch_name.begins_with("d07_npc_") or arch_name.begins_with("spire_npc_") or arch_name == "broker_nyx":
		return 0.032
	return get_sprite_pixel_size(sf)


static func get_player_pixel_size(archetype: String = "") -> float:
	return get_sprite_pixel_size(get_player_frames(archetype))


static func get_player_sprite_height(archetype: String = "") -> float:
	return get_sprite_frame_height(get_player_frames(archetype))


static func get_arthur_frames() -> SpriteFrames:
	ensure_initialized()
	return _arthur_frames


static func get_companion_frames(companion_id: String = "kairo") -> SpriteFrames:
	ensure_initialized()
	if companion_id == "kairo" and _companion_kairo_frames != null:
		return _companion_kairo_frames
	return _companion_kairo_frames if _companion_kairo_frames != null else _player_frames


static func get_companion_pixel_size(companion_id: String = "kairo") -> float:
	ensure_initialized()
	if companion_id == "kairo":
		return 0.0315
	return HUMAN_PIXEL_SIZE


static func get_companion_sprite_height(companion_id: String = "kairo") -> float:
	ensure_initialized()
	if companion_id == "kairo":
		return 67.0
	return get_sprite_frame_height(get_companion_frames(companion_id))


static func get_enforcer_frames() -> SpriteFrames:
	ensure_initialized()
	return _enforcer_frames


static func get_boss_frames(variant_id: String = "juggernaut") -> SpriteFrames:
	ensure_initialized()
	if _boss_frames_map.has(variant_id):
		return _boss_frames_map[variant_id] as SpriteFrames
	return _boss_frames


static func get_boss_pixel_size(variant_id: String = "juggernaut") -> float:
	ensure_initialized()
	var meta: Dictionary = _boss_meta_map.get(variant_id, {})
	return float(meta.get("pixel_size", 0.048))


static func get_boss_sprite_height(variant_id: String = "juggernaut") -> float:
	ensure_initialized()
	var meta: Dictionary = _boss_meta_map.get(variant_id, {})
	return float(meta.get("frame_h", 72.0))


static func get_enemy_frames(archetype_id: String) -> SpriteFrames:
	ensure_initialized()
	if _enemy_frames_map.has(archetype_id):
		return _enemy_frames_map[archetype_id] as SpriteFrames
	return _enforcer_frames


static func get_enemy_pixel_size(archetype_id: String) -> float:
	ensure_initialized()
	var meta: Dictionary = _enemy_meta_map.get(archetype_id, {})
	return float(meta.get("pixel_size", CRAFTPIX_PIXEL_SIZE))


static func get_enemy_sprite_height(archetype_id: String) -> float:
	ensure_initialized()
	var meta: Dictionary = _enemy_meta_map.get(archetype_id, {})
	return float(meta.get("frame_h", 48.0))


static func get_enemy_archetype_keys() -> Array:
	ensure_initialized()
	return _enemy_frames_map.keys()


static func get_boss_variant_keys() -> Array:
	ensure_initialized()
	return _boss_frames_map.keys()


static func get_projectile_texture(key: String) -> Texture2D:
	ensure_initialized()
	match key:
		"city_bullet":
			return load_pack_texture(PACK_CITY_ENEMIES + "6/Ball1.png")
		"scifi_bolt":
			return load_pack_texture(PACK_SCIFI_ANTAGONISTS + "2/Projectile.png")
		"boss_orb":
			return load_pack_texture(PACK_BOSSES + "3/Ball.png")
		"boss_bullet":
			return load_pack_texture(PACK_BOSSES + "2/Bullet.png")
	return null


static func get_industrial_object_texture(obj_name: String) -> Texture2D:
	ensure_initialized()
	return load_pack_texture(PACK_INDUSTRIAL_ZONE + "3 Objects/" + obj_name + ".png")


static func get_industrial_anim_frames(anim_key: String) -> SpriteFrames:
	ensure_initialized()
	return _industrial_anim_frames.get(anim_key, null) as SpriteFrames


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
		"nyx", "broker_nyx":
			return _npc_frames_map.get("broker_nyx", _kael_frames) as SpriteFrames
		"rourke":
			return _npc_frames_map.get("d07_npc_mechanic", _kael_frames) as SpriteFrames
		"lyra", "archivist_lyra":
			return _npc_frames_map.get("archivist_lyra", _kael_frames) as SpriteFrames
		"elena", "spire_npc_elena":
			return _npc_frames_map.get("spire_npc_elena", _kael_frames) as SpriteFrames
		"homesteader_mara":
			return _npc_frames_map.get("homesteader_mara", _kael_frames) as SpriteFrames
		"outskirts_scout", "hollis":
			return _npc_frames_map.get("outskirts_scout", _kael_frames) as SpriteFrames
		"kairo":
			return _companion_kairo_frames if _companion_kairo_frames != null else (_npc_frames_map.get("kairo", _kael_frames) as SpriteFrames)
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


static func get_outskirts_ground_material() -> Material:
	ensure_initialized()
	return _mat_outskirts_ground


static func get_bunker_concrete_material() -> Material:
	ensure_initialized()
	return _mat_bunker_concrete


static func get_tmart_floor_material() -> Material:
	ensure_initialized()
	return _mat_tmart_floor


static func get_foliage_sway_material(dark_variant: bool = false) -> Material:
	ensure_initialized()
	return _mat_foliage_dark if dark_variant else _mat_foliage_sway


static func get_outskirts_pine_texture(variant_idx: int) -> Texture2D:
	ensure_initialized()
	if _outskirts_pine_texs.is_empty():
		for i in range(4):
			var tex := load_pack_texture(OUTSKIRTS_SPRITES_DIR + "pine_tree_%d.png" % i)
			if tex != null:
				_outskirts_pine_texs.append(tex)
	if _outskirts_pine_texs.is_empty():
		return null
	return _outskirts_pine_texs[posmod(variant_idx, _outskirts_pine_texs.size())]


static func get_outskirts_grass_texture(variant_idx: int) -> Texture2D:
	ensure_initialized()
	return load_pack_texture(OUTSKIRTS_SPRITES_DIR + "grass_tuft_%d.png" % posmod(variant_idx, 4))


static func get_cloudhaven_texture(filename: String) -> Texture2D:
	ensure_initialized()
	return load_pack_texture(CLOUDHAVEN_SPRITES_DIR + filename)


static func get_cloudhaven_creature_frames(creature_name: String) -> SpriteFrames:
	ensure_initialized()
	return _cloudhaven_creature_frames.get(creature_name, null) as SpriteFrames


static func get_cloudhaven_creature_meta(creature_name: String) -> Dictionary:
	ensure_initialized()
	return _cloudhaven_creature_meta.get(creature_name, {"pixel_size": 0.028, "frame_h": 44.0}) as Dictionary


static func get_outskirts_grass_material(variant_idx: int, dark_variant: bool = false) -> Material:
	ensure_initialized()
	var pool: Array[Material] = _outskirts_grass_dark_mats if dark_variant else _outskirts_grass_mats
	if not pool.is_empty():
		return pool[posmod(variant_idx, pool.size())]
	return _mat_foliage_dark if dark_variant else _mat_foliage_sway


static func get_outskirts_wheat_material(variant_idx: int, layer_mode: String = "mid") -> Material:
	ensure_initialized()
	var pool: Array[Material] = _outskirts_wheat_mid_mats
	match layer_mode:
		"fg":
			pool = _outskirts_wheat_fg_mats
		"row":
			pool = _outskirts_wheat_row_mats
		"far_row":
			pool = _outskirts_wheat_far_row_mats
		_:
			pool = _outskirts_wheat_mid_mats
	if not pool.is_empty():
		return pool[posmod(variant_idx, pool.size())]
	return _mat_foliage_sway


static func get_outskirts_wildflower_material(variant_idx: int, dark_fg: bool = false) -> Material:
	ensure_initialized()
	var pool: Array[Material] = _outskirts_wildflower_fg_mats if dark_fg else _outskirts_wildflower_mats
	if not pool.is_empty():
		return pool[posmod(variant_idx, pool.size())]
	return get_outskirts_wheat_material(variant_idx, "fg" if dark_fg else "mid")


static func get_outskirts_shrub_material(variant_idx: int) -> Material:
	ensure_initialized()
	if not _outskirts_shrub_mats.is_empty():
		return _outskirts_shrub_mats[posmod(variant_idx, _outskirts_shrub_mats.size())]
	return get_outskirts_wildflower_material(variant_idx, false)


static func get_outskirts_chainlink_material() -> Material:
	ensure_initialized()
	if _outskirts_chainlink_mat == null:
		var mat := StandardMaterial3D.new()
		var tex := load_pack_texture(OUTSKIRTS_SPRITES_DIR + "chainlink_fence.png")
		if tex != null:
			mat.albedo_texture = tex
		mat.albedo_color = Color("#e0d2be")
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.35
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.roughness = 0.78
		mat.metallic = 0.34
		_outskirts_chainlink_mat = mat
	return _outskirts_chainlink_mat


static func get_all_interactive_wheat_materials() -> Array[ShaderMaterial]:
	ensure_initialized()
	var out: Array[ShaderMaterial] = []
	for pool in [_outskirts_wheat_fg_mats, _outskirts_wheat_mid_mats, _outskirts_wheat_row_mats, _outskirts_wildflower_mats, _outskirts_wildflower_fg_mats]:
		for m in pool:
			if m is ShaderMaterial:
				out.append(m as ShaderMaterial)
	return out


static func get_outskirts_cypress_canopy_texture(variant_idx: int) -> Texture2D:
	ensure_initialized()
	if _outskirts_cypress_canopy_texs.is_empty():
		for i in range(2):
			var tex := load_pack_texture(OUTSKIRTS_SPRITES_DIR + "cypress_canopy_%d.png" % i)
			if tex != null:
				_outskirts_cypress_canopy_texs.append(tex)
	if _outskirts_cypress_canopy_texs.is_empty():
		return get_outskirts_cypress_texture(variant_idx)
	return _outskirts_cypress_canopy_texs[posmod(variant_idx, _outskirts_cypress_canopy_texs.size())]


static func get_outskirts_sakura_canopy_texture(variant_idx: int) -> Texture2D:
	ensure_initialized()
	if _outskirts_sakura_canopy_texs.is_empty():
		for i in range(2):
			var tex := load_pack_texture(OUTSKIRTS_SPRITES_DIR + "sakura_canopy_%d.png" % i)
			if tex != null:
				_outskirts_sakura_canopy_texs.append(tex)
	if _outskirts_sakura_canopy_texs.is_empty():
		return get_outskirts_sakura_texture(variant_idx)
	return _outskirts_sakura_canopy_texs[posmod(variant_idx, _outskirts_sakura_canopy_texs.size())]


static func get_outskirts_bird_texture() -> Texture2D:
	ensure_initialized()
	if _outskirts_bird_tex == null:
		_outskirts_bird_tex = load_pack_texture(OUTSKIRTS_SPRITES_DIR + "field_bird_sheet.png")
	return _outskirts_bird_tex


static func get_outskirts_cypress_texture(variant_idx: int) -> Texture2D:
	ensure_initialized()
	if _outskirts_cypress_texs.is_empty():
		for i in range(2):
			var tex := load_pack_texture(OUTSKIRTS_SPRITES_DIR + "cypress_tree_%d.png" % i)
			if tex != null:
				_outskirts_cypress_texs.append(tex)
	if _outskirts_cypress_texs.is_empty():
		return get_outskirts_pine_texture(variant_idx)
	return _outskirts_cypress_texs[posmod(variant_idx, _outskirts_cypress_texs.size())]


static func get_outskirts_sakura_texture(variant_idx: int) -> Texture2D:
	ensure_initialized()
	if _outskirts_sakura_texs.is_empty():
		for i in range(2):
			var tex := load_pack_texture(OUTSKIRTS_SPRITES_DIR + "sakura_sapling_%d.png" % i)
			if tex != null:
				_outskirts_sakura_texs.append(tex)
	if _outskirts_sakura_texs.is_empty():
		return get_outskirts_pine_texture(variant_idx)
	return _outskirts_sakura_texs[posmod(variant_idx, _outskirts_sakura_texs.size())]


static func get_skyline_variants() -> Array[Material]:
	ensure_initialized()
	var out: Array[Material] = []
	out.append_array(_skyline_variants)
	out.append_array(_far_skyline_variants)
	return out


static func get_midground_materials() -> Array[Material]:
	ensure_initialized()
	return [
		_mat_midground_brick,
		_mat_midground_concrete,
		_mat_midground_corrugated,
		_mat_midground_tile,
		_mat_midground_plaster,
	]


static func apply_harmonized_sprite_shader(sprite: AnimatedSprite3D, opts: Dictionary = {}) -> ShaderMaterial:
	if sprite == null:
		return null
	sprite.shaded = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(opts.get("cast_shadow", true)) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat := ShaderMaterial.new()
	mat.shader = PALETTE_SWAP_SHADER
	mat.set_shader_parameter("enable_palette_swap", 1.0 if bool(opts.get("palette_swap", false)) else 0.0)
	mat.set_shader_parameter("saturation_mult", float(opts.get("saturation", 0.82)))
	mat.set_shader_parameter("rim_strength", float(opts.get("rim_strength", 0.28)))
	mat.set_shader_parameter("wrap_backlight", float(opts.get("wrap_backlight", 0.46)))
	mat.set_shader_parameter("modulate_tint", opts.get("tint", Color.WHITE))
	mat.set_shader_parameter("rim_color", opts.get("rim_color", Color("#ffd8a6")))
	sprite.material_override = mat

	var sync_fn := func() -> void:
		if not is_instance_valid(sprite) or sprite.sprite_frames == null:
			return
		var anim := sprite.animation
		if not sprite.sprite_frames.has_animation(anim):
			return
		var cnt := sprite.sprite_frames.get_frame_count(anim)
		if cnt <= 0:
			return
		var fi := clampi(sprite.frame, 0, cnt - 1)
		var tex := sprite.sprite_frames.get_frame_texture(anim, fi)
		if tex != null:
			mat.set_shader_parameter("sprite_texture", tex)

	if not sprite.frame_changed.is_connected(sync_fn):
		sprite.frame_changed.connect(sync_fn)
	if not sprite.animation_changed.is_connected(sync_fn):
		sprite.animation_changed.connect(sync_fn)
	sync_fn.call()
	return mat


static func get_contact_shadow_texture() -> ImageTexture:
	if _contact_shadow_tex != null:
		return _contact_shadow_tex
	var sz := 32
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var nx := (float(x) - half) / half
			var ny := (float(y) - half) / half
			var r := sqrt(nx * nx + ny * ny)
			var a := pow(clampf(1.0 - smoothstep(0.05, 0.94, r), 0.0, 1.0), 1.8) * 0.62
			if x == 0 or y == 0 or x == sz - 1 or y == sz - 1:
				a = 0.0
			img.set_pixel(x, y, Color(0.02, 0.03, 0.05, a))
	_contact_shadow_tex = ImageTexture.create_from_image(img)
	return _contact_shadow_tex


static func create_contact_shadow_mesh(radius_x: float = 0.42, radius_z: float = 0.22) -> MeshInstance3D:
	if _contact_shadow_mat == null:
		_contact_shadow_mat = StandardMaterial3D.new()
		_contact_shadow_mat.albedo_texture = get_contact_shadow_texture()
		_contact_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_contact_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_contact_shadow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_contact_shadow_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		_contact_shadow_mat.render_priority = 1
	var qm := QuadMesh.new()
	qm.orientation = PlaneMesh.FACE_Y
	qm.size = Vector2(radius_x * 2.0, radius_z * 2.0)
	var mi := MeshInstance3D.new()
	mi.name = "ContactShadow"
	mi.mesh = qm
	mi.material_override = _contact_shadow_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0.0, 0.018, 0.0)
	return mi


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


static func create_corrugated_container_material(tint: Color) -> ShaderMaterial:
	ensure_initialized()
	var mat := ShaderMaterial.new()
	mat.shader = WEATHERED_WALL_SHADER
	mat.set_shader_parameter("surface_style", 2)
	mat.set_shader_parameter("base_color_a", tint.lightened(0.08))
	mat.set_shader_parameter("base_color_b", tint.darkened(0.28))
	mat.set_shader_parameter("seam_color", Color("#111720"))
	mat.set_shader_parameter("grime_color", Color("#10141c"))
	mat.set_shader_parameter("bump_strength", 0.38)
	mat.set_shader_parameter("roughness_min", 0.48)
	mat.set_shader_parameter("roughness_max", 0.78)
	mat.set_shader_parameter("metallic_amount", 0.38)
	mat.set_shader_parameter("wetness_floor_y", 0.0)
	mat.set_shader_parameter("wetness_height", 1.25)
	return mat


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
		return get_skyline_tower_material(z_pos < -40.0)
	if z_pos < -40.0 and not _far_skyline_variants.is_empty():
		return _far_skyline_variants[posmod(idx, _far_skyline_variants.size())]
	return _skyline_variants[posmod(idx, _skyline_variants.size())]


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
		var img := _get_readable_rgba8_image(tex)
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
	var src := _get_readable_rgba8_image(tex)
	if src == null or src.is_empty():
		return tex as ImageTexture
	var img := src.duplicate() as Image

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
	_companion_kairo_frames = _create_companion_kairo_frames()
	_build_enemy_and_boss_frames()
	_npc_frames_map.clear()
	_npc_sprite_paths.clear()
	_craftpix_npcs_loaded = ResourceLoader.exists(PACK_TOWNSPEOPLE + "1/Idle.png")
	for arch in NPC_ARCHETYPES:
		_npc_frames_map[arch] = _create_npc_archetype_frames(arch)

	_kael_frames = _npc_frames_map["fixer_kael"] as SpriteFrames if _npc_frames_map.has("fixer_kael") else _create_npc_frames("kael")
	_mara_frames = _npc_frames_map["dr_mara"] as SpriteFrames if _npc_frames_map.has("dr_mara") else _create_npc_frames("mara")
	_sora_frames = _npc_frames_map["vendor_sora"] as SpriteFrames if _npc_frames_map.has("vendor_sora") else _create_npc_frames("sora")
	_vance_frames = _npc_frames_map["scavenger_vance"] as SpriteFrames if _npc_frames_map.has("scavenger_vance") else _create_npc_frames("vance")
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
		["nyx", _npc_frames_map.get("broker_nyx", _kael_frames) as SpriteFrames],
		["broker_nyx", _npc_frames_map.get("broker_nyx", _kael_frames) as SpriteFrames],
		["lyra", _npc_frames_map.get("archivist_lyra", _kael_frames) as SpriteFrames],
		["archivist_lyra", _npc_frames_map.get("archivist_lyra", _kael_frames) as SpriteFrames],
		["cloud_kimono_sakura", _npc_frames_map.get("cloud_kimono_sakura", _kael_frames) as SpriteFrames],
		["cloud_yukata_indigo", _npc_frames_map.get("cloud_yukata_indigo", _kael_frames) as SpriteFrames],
		["cloud_merchant_tea", _npc_frames_map.get("cloud_merchant_tea", _kael_frames) as SpriteFrames],
		["cloud_lantern_bearer", _npc_frames_map.get("cloud_lantern_bearer", _kael_frames) as SpriteFrames],
		["cloud_shrine_attendant", _npc_frames_map.get("cloud_shrine_attendant", _kael_frames) as SpriteFrames],
		["cloud_elder_scholar", _npc_frames_map.get("cloud_elder_scholar", _kael_frames) as SpriteFrames],
		["d07_npc_mechanic", _npc_frames_map.get("d07_npc_mechanic", _kael_frames) as SpriteFrames],
		["rourke", _npc_frames_map.get("d07_npc_mechanic", _kael_frames) as SpriteFrames],
		["d07_npc_ramen_chef", _npc_frames_map.get("d07_npc_ramen_chef", _kael_frames) as SpriteFrames],
		["d07_npc_scavenger", _npc_frames_map.get("d07_npc_scavenger", _kael_frames) as SpriteFrames],
		["d07_npc_commuter_mask", _npc_frames_map.get("d07_npc_commuter_mask", _kael_frames) as SpriteFrames],
		["d07_npc_dockworker", _npc_frames_map.get("d07_npc_dockworker", _kael_frames) as SpriteFrames],
		["d07_npc_sailor", _npc_frames_map.get("d07_npc_sailor", _kael_frames) as SpriteFrames],
		["d07_npc_customs_broker", _npc_frames_map.get("d07_npc_customs_broker", _kael_frames) as SpriteFrames],
		["d07_npc_crane_tech", _npc_frames_map.get("d07_npc_crane_tech", _kael_frames) as SpriteFrames],
		["spire_npc_scientist", _npc_frames_map.get("spire_npc_scientist", _kael_frames) as SpriteFrames],
		["spire_npc_hazmat", _npc_frames_map.get("spire_npc_hazmat", _kael_frames) as SpriteFrames],
		["spire_npc_tech_officer", _npc_frames_map.get("spire_npc_tech_officer", _kael_frames) as SpriteFrames],
		["spire_npc_elena", _npc_frames_map.get("spire_npc_elena", _kael_frames) as SpriteFrames],
		["elena", _npc_frames_map.get("spire_npc_elena", _kael_frames) as SpriteFrames],
		["homesteader_mara", _npc_frames_map.get("homesteader_mara", _kael_frames) as SpriteFrames],
		["outskirts_scout", _npc_frames_map.get("outskirts_scout", _kael_frames) as SpriteFrames],
		["hollis", _npc_frames_map.get("outskirts_scout", _kael_frames) as SpriteFrames],
		["commuter_umbrella", _npc_frames_map["commuter_umbrella"] as SpriteFrames],
		["street_punk", _npc_frames_map["street_punk"] as SpriteFrames],
		["armored_guard", _npc_frames_map["armored_guard"] as SpriteFrames],
		["cafe_patron", _npc_frames_map["cafe_patron"] as SpriteFrames],
		["citizen", _npc_frames_map["cafe_patron"] as SpriteFrames],
		["player", _player_frames],
		["arthur", _arthur_frames],
		["kairo", _companion_kairo_frames]
	]
	for spec in portrait_specs:
		var key: String = str(spec[0])
		var sf: SpriteFrames = spec[1] as SpriteFrames
		if sf != null and sf.has_animation("idle") and sf.get_frame_count("idle") > 0:
			var frame0 := sf.get_frame_texture("idle", 0)
			if frame0 != null:
				var base_img := _get_readable_rgba8_image(frame0)
				if base_img != null and not base_img.is_empty():
					_portraits[key] = _crop_head_portrait(base_img)

	# Override Kairo with dedicated crisp 32x32 pixel portrait if present
	var kairo_port_tex := load_pack_texture(COMPANION_SPRITES_DIR + "kairo_portrait.png")
	if kairo_port_tex != null:
		var kp_img := _get_readable_rgba8_image(kairo_port_tex)
		if kp_img != null and not kp_img.is_empty():
			_portraits["kairo"] = ImageTexture.create_from_image(kp_img)

	# Override Outskirts Mara & Hollis with dedicated crisp 32x32 portraits
	for out_p in [["homesteader_mara", "homesteader_mara_portrait.png"], ["outskirts_scout", "outskirts_scout_portrait.png"], ["hollis", "outskirts_scout_portrait.png"]]:
		var otex := load_pack_texture(OUTSKIRTS_SPRITES_DIR + str(out_p[1]))
		if otex != null:
			var oimg := _get_readable_rgba8_image(otex)
			if oimg != null and not oimg.is_empty():
				_portraits[str(out_p[0])] = ImageTexture.create_from_image(oimg)

	# Fix Pass C: Override District 07 Chief Rourke & Broker Nyx with dedicated crisp 48x48 head-centered portraits
	for d07_p in [
		["rourke", "rourke_portrait.png"],
		["d07_npc_mechanic", "rourke_portrait.png"],
		["nyx", "nyx_portrait.png"],
		["broker_nyx", "nyx_portrait.png"],
	]:
		var dtex := load_pack_texture(FACTION_D07_DIR + str(d07_p[1]))
		if dtex != null:
			var dimg := _get_readable_rgba8_image(dtex)
			if dimg != null and not dimg.is_empty():
				_portraits[str(d07_p[0])] = ImageTexture.create_from_image(dimg)

	# Fix Pass D: Override Syndicate Spire Dr. Elena Vance & Director Vex with dedicated crisp 48x48 portraits
	for spire_p in [
		["elena", "elena_portrait.png"],
		["spire_npc_elena", "elena_portrait.png"],
		["director_vex", "director_vex_portrait.png"],
		["lazarus_prime", "director_vex_portrait.png"],
	]:
		var stex := load_pack_texture(FACTION_SPIRE_DIR + str(spire_p[1]))
		if stex != null:
			var simg := _get_readable_rgba8_image(stex)
			if simg != null and not simg.is_empty():
				_portraits[str(spire_p[0])] = ImageTexture.create_from_image(simg)


static func _create_companion_kairo_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var idle_p := COMPANION_SPRITES_DIR + "kairo_idle.png"
	var run_p := COMPANION_SPRITES_DIR + "kairo_run.png"
	_add_spritesheet_strip(sf, "idle", idle_p, 71, 67, 6.0, true)
	_add_spritesheet_strip(sf, "run", run_p, 71, 67, 13.0, true)
	_add_spritesheet_strip(sf, "walk", run_p, 71, 67, 10.5, true)
	_add_spritesheet_strip(sf, "attack_1", COMPANION_SPRITES_DIR + "kairo_attack_1.png", 71, 67, 16.0, false)
	_add_spritesheet_strip(sf, "attack_2", COMPANION_SPRITES_DIR + "kairo_attack_2.png", 71, 67, 16.0, false)
	_add_spritesheet_strip(sf, "assist_dash", COMPANION_SPRITES_DIR + "kairo_assist_dash.png", 71, 67, 16.0, true)
	_add_spritesheet_strip(sf, "guard", COMPANION_SPRITES_DIR + "kairo_guard.png", 71, 67, 8.0, true)
	_add_spritesheet_strip(sf, "hurt", COMPANION_SPRITES_DIR + "kairo_hurt.png", 71, 67, 10.0, false)
	_add_spritesheet_strip(sf, "downed_recover", COMPANION_SPRITES_DIR + "kairo_downed_recover.png", 71, 67, 4.5, false)
	return sf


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

	# Distinct pixel-art combat animations for Vex (71x67, exact palette bands, safe fallback to "attack")
	_add_player_combat_sequence(sf, "attack_2", "vex", 4, 15.0)
	_add_player_combat_sequence(sf, "attack_3", "vex", 4, 13.0)
	_add_player_combat_sequence(sf, "uppercut", "vex", 4, 14.0)
	_add_player_combat_sequence(sf, "kick", "vex", 4, 16.0)
	_add_player_combat_sequence(sf, "high_kick", "vex", 4, 13.0)
	_add_player_combat_sequence(sf, "sweep", "vex", 4, 14.0)

	return sf


static func _add_player_combat_sequence(
	sf: SpriteFrames,
	anim_name: String,
	archetype_folder: String,
	frame_count: int,
	fps: float
) -> void:
	if sf.has_animation(anim_name):
		sf.remove_animation(anim_name)
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, false)

	var loaded_frames: Array[Texture2D] = []
	for i in range(1, frame_count + 1):
		var res_path := "%s%s/%s/%s-%d.png" % [PLAYER_COMBAT_DIR, archetype_folder, anim_name, anim_name, i]
		var tex := load_pack_texture(res_path)
		if tex != null:
			loaded_frames.append(tex)

	if loaded_frames.size() == frame_count:
		for t in loaded_frames:
			sf.add_frame(anim_name, t)
	elif sf.has_animation("attack") and sf.get_frame_count("attack") > 0:
		for fi in range(sf.get_frame_count("attack")):
			sf.add_frame(anim_name, sf.get_frame_texture("attack", fi))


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
	var img := _get_readable_rgba8_image(tex)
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
	var img := _get_readable_rgba8_image(tex)
	if img == null or img.is_empty():
		return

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
	if ResourceLoader.exists(biker_idle):
		_craftpix_arthur_loaded = true
		var cx := _measure_strip_center_x(biker_idle, 48, 48)
		_add_craftpix_strip(sf, "idle", biker_idle, cx, 6.0, true)
		_add_craftpix_strip(sf, "run", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_run.png", cx, 12.0, true)
		_add_craftpix_strip(sf, "walk", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_run.png", cx, 12.0, true)
		_add_craftpix_strip(sf, "jump", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_jump.png", cx, 9.0, false)
		_add_craftpix_strip(sf, "fall", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_doublejump.png", cx, 8.0, true, 72, 48, 48, [3, 4, 5])
		_add_craftpix_strip(sf, "climb", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_climb.png", cx, 9.0, true)
		_add_craftpix_strip(sf, "attack", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_attack1.png", cx, 16.0, false, 72, 48, 48, [2, 3, 4, 5])
		_add_craftpix_strip(sf, "attack_2", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_attack2.png", cx, 16.0, false, 72, 48, 48, [5, 6, 7, 5])
		_add_craftpix_strip(sf, "kick", PACK_CYBERPUNK_SPRITES + "1 Biker/Biker_punch.png", cx, 16.0, false, 72, 48, 48, [2, 3, 4, 5])
		_add_player_combat_sequence(sf, "attack_3", "arthur", 4, 13.0)
		_add_player_combat_sequence(sf, "uppercut", "arthur", 4, 14.0)
		_add_player_combat_sequence(sf, "high_kick", "arthur", 4, 13.0)
		_add_player_combat_sequence(sf, "sweep", "arthur", 4, 14.0)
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
	for extra_anim: String in ["attack_2", "attack_3", "uppercut", "kick", "high_kick", "sweep"]:
		_add_player_combat_sequence(sf, extra_anim, "arthur", 4, 14.0)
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
	var img := _get_readable_rgba8_image(tex)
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
		"broker_nyx": {
			"idle": PACK_TOWNSPEOPLE + "2/Idle.png",
			"walk": PACK_TOWNSPEOPLE + "2/Walk.png",
		},
		"archivist_lyra": {
			"idle": PACK_TOWNSPEOPLE + "12/Idle.png",
			"walk": PACK_TOWNSPEOPLE + "12/Walk.png",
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
	if arch_name == "kairo" and _companion_kairo_frames != null:
		_npc_sprite_paths[arch_name] = {
			"idle": COMPANION_SPRITES_DIR + "kairo_idle.png",
			"walk": COMPANION_SPRITES_DIR + "kairo_run.png"
		}
		return _companion_kairo_frames

	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	# Phase 8B: Dedicated Japanese anime sky-city pixel sprites for Zone 4 (Archivist Lyra Miko + Cloudhaven townsfolk)
	if arch_name == "archivist_lyra" or arch_name.begins_with("cloud_"):
		var file_stem := "archivist_lyra_miko" if arch_name == "archivist_lyra" else arch_name
		var ch_idle := CLOUDHAVEN_SPRITES_DIR + file_stem + "_idle.png"
		var ch_walk := CLOUDHAVEN_SPRITES_DIR + file_stem + "_walk.png"
		if ResourceLoader.exists(ch_idle):
			_add_spritesheet_strip(sf, "idle", ch_idle, 71, 67, 4.6, true)
			if ResourceLoader.exists(ch_walk):
				_add_spritesheet_strip(sf, "walk", ch_walk, 71, 67, 7.2, true)
			else:
				_add_spritesheet_strip(sf, "walk", ch_idle, 71, 67, 4.6, true)
			_npc_sprite_paths[arch_name] = {
				"idle": ch_idle,
				"walk": ch_walk
			}
			return sf

	# Phase 11E: Dedicated Outskirts Farmland NPCs (Homesteader Mara & Gate Scout Hollis)
	if arch_name == "homesteader_mara" or arch_name == "outskirts_scout":
		var out_idle := OUTSKIRTS_SPRITES_DIR + arch_name + "_idle.png"
		var out_walk := OUTSKIRTS_SPRITES_DIR + arch_name + "_walk.png"
		if ResourceLoader.exists(out_idle):
			_add_spritesheet_strip(sf, "idle", out_idle, 71, 67, 4.6, true)
			if ResourceLoader.exists(out_walk):
				_add_spritesheet_strip(sf, "walk", out_walk, 71, 67, 7.2, true)
			else:
				_add_spritesheet_strip(sf, "walk", out_idle, 71, 67, 4.6, true)
			_npc_sprite_paths[arch_name] = {
				"idle": out_idle,
				"walk": out_walk
			}
			return sf

	# Phase 9B + Fix Pass C: Dedicated Faction NPC pixel sprites for District 07 (including Broker Nyx) & Syndicate Spire
	if arch_name.begins_with("d07_npc_") or arch_name.begins_with("spire_npc_") or arch_name == "broker_nyx":
		var fac_dir := FACTION_SPIRE_DIR if arch_name.begins_with("spire_npc_") else FACTION_D07_DIR
		var fac_idle := fac_dir + arch_name + "_idle.png"
		var fac_walk := fac_dir + arch_name + "_walk.png"
		if ResourceLoader.exists(fac_idle):
			_add_spritesheet_strip(sf, "idle", fac_idle, 71, 67, 4.6, true)
			if ResourceLoader.exists(fac_walk):
				_add_spritesheet_strip(sf, "walk", fac_walk, 71, 67, 7.2, true)
			else:
				_add_spritesheet_strip(sf, "walk", fac_idle, 71, 67, 4.6, true)
			_npc_sprite_paths[arch_name] = {
				"idle": fac_idle,
				"walk": fac_walk
			}
			return sf

	var cp_paths := _craftpix_npc_paths(arch_name)
	if not cp_paths.is_empty():
		var cp_idle := str(cp_paths["idle"])
		var cp_walk := str(cp_paths["walk"])
		if ResourceLoader.exists(cp_idle):
			var cx := _measure_strip_center_x(cp_idle, 48, 48)
			_add_craftpix_strip(sf, "idle", cp_idle, cx, 5.2, true)
			if ResourceLoader.exists(cp_walk):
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


static func _build_enemy_and_boss_frames() -> void:
	_enemy_frames_map.clear()
	_enemy_meta_map.clear()
	_boss_frames_map.clear()
	_boss_meta_map.clear()

	# 1. Bat Brawler & Sector 04 Syndicate Shock-Baton Enforcer -> Free 3 Cyberpunk Sprites (#2 Punk)
	_enemy_frames_map["bat_brawler"] = _build_craftpix_unit_frames(PACK_CYBERPUNK_SPRITES + "2 Punk/", {
		"idle": ["Punk_idle.png", 5.5, true],
		"walk": ["Punk_run.png", 9.5, true],
		"attack": ["Punk_attack2.png", 14.0, false],
		"hurt": ["Punk_hurt.png", 8.0, false],
		"stunned": ["Punk_hurt.png", 4.0, true],
		"death": ["Punk_death.png", 9.5, false],
	}, 48, 48, 84)
	_enemy_meta_map["bat_brawler"] = {"pixel_size": 0.052, "frame_h": 48.0}

	_enemy_frames_map["syndicate_enforcer"] = _build_craftpix_unit_frames(PACK_CYBERPUNK_SPRITES + "3 Cyborg/", {
		"idle": ["Cyborg_idle.png", 5.8, true],
		"walk": ["Cyborg_run.png", 10.5, true],
		"attack": ["Cyborg_attack2.png", 15.0, false],
		"attack_heavy": ["Cyborg_attack3.png", 14.0, false],
		"hurt": ["Cyborg_hurt.png", 8.5, false],
		"stunned": ["Cyborg_hurt.png", 4.0, true],
		"death": ["Cyborg_death.png", 9.5, false],
	}, 48, 48, 84)
	_enemy_meta_map["syndicate_enforcer"] = {"pixel_size": 0.052, "frame_h": 48.0}

	# 2. Skater / Fast Dasher (Free City Enemies #2 — 48x48 tall agile dash punk)
	_enemy_frames_map["skater_dasher"] = _build_craftpix_unit_frames(PACK_CITY_ENEMIES + "2/", {
		"idle": ["Idle.png", 6.0, true],
		"walk": ["Walk.png", 11.5, true],
		"attack": ["Attack.png", 14.0, false],
		"hurt": ["Hurt.png", 9.0, false],
		"stunned": ["Hurt.png", 4.0, true],
		"death": ["Death.png", 9.0, false],
	}, 48, 48, 84)
	_enemy_meta_map["skater_dasher"] = {"pixel_size": 0.048, "frame_h": 48.0}

	# 3. Pistol Gunner (Free City Enemies #6 — 48x48 armed street shooter)
	_enemy_frames_map["pistol_gunner"] = _build_craftpix_unit_frames(PACK_CITY_ENEMIES + "6/", {
		"idle": ["Idle.png", 5.0, true],
		"walk": ["Walk.png", 8.5, true],
		"attack": ["Attack.png", 10.5, false],
		"hurt": ["Hurt.png", 8.0, false],
		"stunned": ["Hurt.png", 4.0, true],
		"death": ["Death.png", 8.5, false],
	}, 48, 48, 84)
	_enemy_meta_map["pistol_gunner"] = {"pixel_size": 0.052, "frame_h": 48.0}

	# 4. Hovering Security Drone (Free City Enemies #5 — 48x48 hovering rotor drone)
	_enemy_frames_map["security_drone"] = _build_craftpix_unit_frames(PACK_CITY_ENEMIES + "5/", {
		"idle": ["Idle.png", 8.0, true],
		"walk": ["Walk.png", 9.5, true],
		"attack": ["Attack.png", 10.0, false],
		"hurt": ["Hurt.png", 8.0, false],
		"stunned": ["Hurt.png", 5.0, true],
		"explode": ["Death.png", 10.0, false],
		"death": ["Death.png", 10.0, false],
	}, 48, 48, 84)
	_enemy_meta_map["security_drone"] = {"pixel_size": 0.046, "frame_h": 48.0}

	# 5. Heavy Trooper / Exo-Mech (Sci-Fi Antagonists #2 — 96x96 hulking armored trooper, avoiding pickup truck sprite #1)
	_enemy_frames_map["heavy_trooper"] = _build_craftpix_unit_frames(PACK_SCIFI_ANTAGONISTS + "2/", {
		"idle": ["Idle.png", 5.0, true],
		"walk": ["Walk.png", 7.5, true],
		"attack": ["Attack2.png", 10.0, false],
		"attack_heavy": ["Special.png", 11.0, false],
		"hurt": ["Hurt.png", 7.0, false],
		"stunned": ["Hurt.png", 4.0, true],
		"death": ["Death.png", 8.5, false],
	}, 96, 96, 144)
	_enemy_meta_map["heavy_trooper"] = {"pixel_size": 0.044, "frame_h": 96.0}

	# 6. Cyber Rifler (Sci-Fi Antagonists #2 — 96x96 sci-fi rifleman)
	_enemy_frames_map["cyber_rifler"] = _build_craftpix_unit_frames(PACK_SCIFI_ANTAGONISTS + "2/", {
		"idle": ["Idle.png", 5.5, true],
		"walk": ["Walk.png", 9.0, true],
		"attack": ["Attack1.png", 11.5, false],
		"attack_heavy": ["Special.png", 11.0, false],
		"hurt": ["Hurt.png", 8.0, false],
		"stunned": ["Hurt.png", 4.0, true],
		"death": ["Death.png", 9.0, false],
	}, 96, 96, 144)
	_enemy_meta_map["cyber_rifler"] = {"pixel_size": 0.038, "frame_h": 96.0}

	# 7. Blade Dasher (Sci-Fi Antagonists #3 — 96x96 horned cyber operative)
	_enemy_frames_map["blade_dasher"] = _build_craftpix_unit_frames(PACK_SCIFI_ANTAGONISTS + "3/", {
		"idle": ["Idle.png", 6.5, true],
		"walk": ["Walk.png", 11.5, true],
		"attack": ["Attack1.png", 13.5, false],
		"attack_heavy": ["Attack4.png", 13.5, false],
		"hurt": ["Hurt.png", 8.5, false],
		"stunned": ["Hurt.png", 4.0, true],
		"death": ["Death.png", 9.5, false],
	}, 96, 96, 144)
	_enemy_meta_map["blade_dasher"] = {"pixel_size": 0.044, "frame_h": 96.0}

	# 8. Phase 8B Zone-4 Harmonized Enemies: Corrupted Spirit Lantern (spirit_wisp) & Corrupted Shrine Ronin (shrine_ronin)
	var wisp_sf := SpriteFrames.new()
	if wisp_sf.has_animation("default"):
		wisp_sf.remove_animation("default")
	_add_spritesheet_strip(wisp_sf, "idle", CLOUDHAVEN_SPRITES_DIR + "spirit_wisp_idle.png", 56, 56, 6.0, true)
	_add_spritesheet_strip(wisp_sf, "walk", CLOUDHAVEN_SPRITES_DIR + "spirit_wisp_walk.png", 56, 56, 7.5, true)
	_add_spritesheet_strip(wisp_sf, "attack", CLOUDHAVEN_SPRITES_DIR + "spirit_wisp_attack.png", 56, 56, 9.5, false)
	_add_spritesheet_strip(wisp_sf, "hurt", CLOUDHAVEN_SPRITES_DIR + "spirit_wisp_hurt.png", 56, 56, 8.0, false)
	_add_spritesheet_strip(wisp_sf, "stunned", CLOUDHAVEN_SPRITES_DIR + "spirit_wisp_stunned.png", 56, 56, 5.0, true)
	_add_spritesheet_strip(wisp_sf, "explode", CLOUDHAVEN_SPRITES_DIR + "spirit_wisp_death.png", 56, 56, 10.0, false)
	_add_spritesheet_strip(wisp_sf, "death", CLOUDHAVEN_SPRITES_DIR + "spirit_wisp_death.png", 56, 56, 10.0, false)
	_enemy_frames_map["spirit_wisp"] = wisp_sf
	_enemy_meta_map["spirit_wisp"] = {"pixel_size": 0.031, "frame_h": 56.0}

	var ronin_sf := SpriteFrames.new()
	if ronin_sf.has_animation("default"):
		ronin_sf.remove_animation("default")
	_add_spritesheet_strip(ronin_sf, "idle", CLOUDHAVEN_SPRITES_DIR + "shrine_ronin_idle.png", 71, 67, 5.2, true)
	_add_spritesheet_strip(ronin_sf, "walk", CLOUDHAVEN_SPRITES_DIR + "shrine_ronin_walk.png", 71, 67, 8.8, true)
	_add_spritesheet_strip(ronin_sf, "attack", CLOUDHAVEN_SPRITES_DIR + "shrine_ronin_attack.png", 71, 67, 12.0, false)
	_add_spritesheet_strip(ronin_sf, "attack_heavy", CLOUDHAVEN_SPRITES_DIR + "shrine_ronin_attack_heavy.png", 71, 67, 11.5, false)
	_add_spritesheet_strip(ronin_sf, "hurt", CLOUDHAVEN_SPRITES_DIR + "shrine_ronin_hurt.png", 71, 67, 8.0, false)
	_add_spritesheet_strip(ronin_sf, "stunned", CLOUDHAVEN_SPRITES_DIR + "shrine_ronin_stunned.png", 71, 67, 4.5, true)
	_add_spritesheet_strip(ronin_sf, "death", CLOUDHAVEN_SPRITES_DIR + "shrine_ronin_death.png", 71, 67, 8.0, false)
	_enemy_frames_map["shrine_ronin"] = ronin_sf
	_enemy_meta_map["shrine_ronin"] = {"pixel_size": 0.036, "frame_h": 67.0}

	# Phase 11A Zone-4 Winged Mountain-Spirit Duelist: Tengu Blademaster
	var tengu_sf := SpriteFrames.new()
	if tengu_sf.has_animation("default"):
		tengu_sf.remove_animation("default")
	_add_spritesheet_strip(tengu_sf, "idle", CLOUDHAVEN_SPRITES_DIR + "tengu_blademaster_idle.png", 71, 67, 5.6, true)
	_add_spritesheet_strip(tengu_sf, "walk", CLOUDHAVEN_SPRITES_DIR + "tengu_blademaster_walk.png", 71, 67, 9.5, true)
	_add_spritesheet_strip(tengu_sf, "attack", CLOUDHAVEN_SPRITES_DIR + "tengu_blademaster_attack.png", 71, 67, 13.0, false)
	_add_spritesheet_strip(tengu_sf, "attack_heavy", CLOUDHAVEN_SPRITES_DIR + "tengu_blademaster_attack_heavy.png", 71, 67, 12.0, false)
	_add_spritesheet_strip(tengu_sf, "hurt", CLOUDHAVEN_SPRITES_DIR + "tengu_blademaster_hurt.png", 71, 67, 8.0, false)
	_add_spritesheet_strip(tengu_sf, "stunned", CLOUDHAVEN_SPRITES_DIR + "tengu_blademaster_stunned.png", 71, 67, 4.5, true)
	_add_spritesheet_strip(tengu_sf, "death", CLOUDHAVEN_SPRITES_DIR + "tengu_blademaster_death.png", 71, 67, 8.5, false)
	_enemy_frames_map["tengu_blademaster"] = tengu_sf
	_enemy_meta_map["tengu_blademaster"] = {"pixel_size": 0.038, "frame_h": 67.0}

	# Phase 11A Living Japanese Folklore Creatures (Cloudhaven Sky-Citadel)
	var creature_defs := {
		"creature_kitsune": [56, 44, 5.2, 8.2, 0.029, true],
		"creature_sky_koi": [48, 32, 6.4, 7.2, 0.032, true],
		"creature_crane": [48, 36, 6.2, 7.4, 0.038, true],
		"creature_tanuki": [48, 44, 4.5, 5.2, 0.028, true],
		"creature_kappa": [44, 44, 4.2, 5.0, 0.026, true],
		"creature_kodama": [28, 32, 3.8, 3.8, 0.024, false],
	}
	for cname in creature_defs.keys():
		var cd: Array = creature_defs[cname]
		var csf := SpriteFrames.new()
		if csf.has_animation("default"):
			csf.remove_animation("default")
		_add_spritesheet_strip(csf, "idle", CLOUDHAVEN_SPRITES_DIR + "%s_idle.png" % cname, int(cd[0]), int(cd[1]), float(cd[2]), true)
		if bool(cd[5]):
			_add_spritesheet_strip(csf, "walk", CLOUDHAVEN_SPRITES_DIR + "%s_walk.png" % cname, int(cd[0]), int(cd[1]), float(cd[3]), true)
		_cloudhaven_creature_frames[cname] = csf
		_cloudhaven_creature_meta[cname] = {"pixel_size": float(cd[4]), "frame_h": float(cd[1])}

	# 9. Phase 9B Distinct Faction Enemies — District 07 (Scrap-Marauder & Industrial Welder Drone)
	var d07_mar_sf := SpriteFrames.new()
	if d07_mar_sf.has_animation("default"):
		d07_mar_sf.remove_animation("default")
	_add_spritesheet_strip(d07_mar_sf, "idle", FACTION_D07_DIR + "d07_marauder_idle.png", 71, 67, 5.2, true)
	_add_spritesheet_strip(d07_mar_sf, "walk", FACTION_D07_DIR + "d07_marauder_walk.png", 71, 67, 9.0, true)
	_add_spritesheet_strip(d07_mar_sf, "attack", FACTION_D07_DIR + "d07_marauder_attack.png", 71, 67, 12.0, false)
	_add_spritesheet_strip(d07_mar_sf, "attack_heavy", FACTION_D07_DIR + "d07_marauder_attack_heavy.png", 71, 67, 11.5, false)
	_add_spritesheet_strip(d07_mar_sf, "hurt", FACTION_D07_DIR + "d07_marauder_hurt.png", 71, 67, 8.0, false)
	_add_spritesheet_strip(d07_mar_sf, "stunned", FACTION_D07_DIR + "d07_marauder_stunned.png", 71, 67, 4.5, true)
	_add_spritesheet_strip(d07_mar_sf, "death", FACTION_D07_DIR + "d07_marauder_death.png", 71, 67, 8.5, false)
	_enemy_frames_map["d07_marauder"] = d07_mar_sf
	_enemy_meta_map["d07_marauder"] = {"pixel_size": 0.033, "frame_h": 67.0}

	var d07_dr_sf := SpriteFrames.new()
	if d07_dr_sf.has_animation("default"):
		d07_dr_sf.remove_animation("default")
	_add_spritesheet_strip(d07_dr_sf, "idle", FACTION_D07_DIR + "d07_industrial_drone_idle.png", 56, 56, 6.5, true)
	_add_spritesheet_strip(d07_dr_sf, "walk", FACTION_D07_DIR + "d07_industrial_drone_walk.png", 56, 56, 8.0, true)
	_add_spritesheet_strip(d07_dr_sf, "attack", FACTION_D07_DIR + "d07_industrial_drone_attack.png", 56, 56, 10.0, false)
	_add_spritesheet_strip(d07_dr_sf, "hurt", FACTION_D07_DIR + "d07_industrial_drone_hurt.png", 56, 56, 8.0, false)
	_add_spritesheet_strip(d07_dr_sf, "stunned", FACTION_D07_DIR + "d07_industrial_drone_stunned.png", 56, 56, 5.0, true)
	_add_spritesheet_strip(d07_dr_sf, "explode", FACTION_D07_DIR + "d07_industrial_drone_death.png", 56, 56, 10.0, false)
	_add_spritesheet_strip(d07_dr_sf, "death", FACTION_D07_DIR + "d07_industrial_drone_death.png", 56, 56, 10.0, false)
	_enemy_frames_map["d07_industrial_drone"] = d07_dr_sf
	_enemy_meta_map["d07_industrial_drone"] = {"pixel_size": 0.029, "frame_h": 56.0}

	# 10. Phase 9B Distinct Faction Enemies — Syndicate Spire (Aegis Spec-Ops & Aegis Sentry Orb)
	var spire_ops_sf := SpriteFrames.new()
	if spire_ops_sf.has_animation("default"):
		spire_ops_sf.remove_animation("default")
	_add_spritesheet_strip(spire_ops_sf, "idle", FACTION_SPIRE_DIR + "spire_specops_idle.png", 71, 67, 5.5, true)
	_add_spritesheet_strip(spire_ops_sf, "walk", FACTION_SPIRE_DIR + "spire_specops_walk.png", 71, 67, 9.6, true)
	_add_spritesheet_strip(spire_ops_sf, "attack", FACTION_SPIRE_DIR + "spire_specops_attack.png", 71, 67, 13.0, false)
	_add_spritesheet_strip(spire_ops_sf, "attack_heavy", FACTION_SPIRE_DIR + "spire_specops_attack_heavy.png", 71, 67, 12.0, false)
	_add_spritesheet_strip(spire_ops_sf, "hurt", FACTION_SPIRE_DIR + "spire_specops_hurt.png", 71, 67, 8.0, false)
	_add_spritesheet_strip(spire_ops_sf, "stunned", FACTION_SPIRE_DIR + "spire_specops_stunned.png", 71, 67, 4.5, true)
	_add_spritesheet_strip(spire_ops_sf, "death", FACTION_SPIRE_DIR + "spire_specops_death.png", 71, 67, 8.5, false)
	_enemy_frames_map["spire_specops"] = spire_ops_sf
	_enemy_meta_map["spire_specops"] = {"pixel_size": 0.033, "frame_h": 67.0}

	var spire_shield_sf := SpriteFrames.new()
	if spire_shield_sf.has_animation("default"):
		spire_shield_sf.remove_animation("default")
	_add_spritesheet_strip(spire_shield_sf, "idle", FACTION_SPIRE_DIR + "spire_aegis_shieldbearer_idle.png", 71, 67, 5.2, true)
	_add_spritesheet_strip(spire_shield_sf, "walk", FACTION_SPIRE_DIR + "spire_aegis_shieldbearer_walk.png", 71, 67, 8.8, true)
	_add_spritesheet_strip(spire_shield_sf, "attack", FACTION_SPIRE_DIR + "spire_aegis_shieldbearer_attack.png", 71, 67, 12.5, false)
	_add_spritesheet_strip(spire_shield_sf, "attack_heavy", FACTION_SPIRE_DIR + "spire_aegis_shieldbearer_attack_heavy.png", 71, 67, 11.5, false)
	_add_spritesheet_strip(spire_shield_sf, "hurt", FACTION_SPIRE_DIR + "spire_aegis_shieldbearer_hurt.png", 71, 67, 8.0, false)
	_add_spritesheet_strip(spire_shield_sf, "stunned", FACTION_SPIRE_DIR + "spire_aegis_shieldbearer_stunned.png", 71, 67, 4.5, true)
	_add_spritesheet_strip(spire_shield_sf, "death", FACTION_SPIRE_DIR + "spire_aegis_shieldbearer_death.png", 71, 67, 8.5, false)
	_enemy_frames_map["spire_aegis_shieldbearer"] = spire_shield_sf
	_enemy_meta_map["spire_aegis_shieldbearer"] = {"pixel_size": 0.035, "frame_h": 67.0}

	var spire_orb_sf := SpriteFrames.new()
	if spire_orb_sf.has_animation("default"):
		spire_orb_sf.remove_animation("default")
	_add_spritesheet_strip(spire_orb_sf, "idle", FACTION_SPIRE_DIR + "spire_sentry_drone_idle.png", 56, 56, 6.5, true)
	_add_spritesheet_strip(spire_orb_sf, "walk", FACTION_SPIRE_DIR + "spire_sentry_drone_walk.png", 56, 56, 8.5, true)
	_add_spritesheet_strip(spire_orb_sf, "attack", FACTION_SPIRE_DIR + "spire_sentry_drone_attack.png", 56, 56, 10.5, false)
	_add_spritesheet_strip(spire_orb_sf, "hurt", FACTION_SPIRE_DIR + "spire_sentry_drone_hurt.png", 56, 56, 8.0, false)
	_add_spritesheet_strip(spire_orb_sf, "stunned", FACTION_SPIRE_DIR + "spire_sentry_drone_stunned.png", 56, 56, 5.0, true)
	_add_spritesheet_strip(spire_orb_sf, "explode", FACTION_SPIRE_DIR + "spire_sentry_drone_death.png", 56, 56, 10.0, false)
	_add_spritesheet_strip(spire_orb_sf, "death", FACTION_SPIRE_DIR + "spire_sentry_drone_death.png", 56, 56, 10.0, false)
	_enemy_frames_map["spire_sentry_drone"] = spire_orb_sf
	_enemy_meta_map["spire_sentry_drone"] = {"pixel_size": 0.029, "frame_h": 56.0}

	_enforcer_frames = _enemy_frames_map["bat_brawler"] as SpriteFrames
	_drone_frames = _enemy_frames_map["security_drone"] as SpriteFrames

	# Boss 1: Heavy Juggernaut Boss (Free Bosses #2 — 72x72, ~2.5m tall hulking bruiser)
	_boss_frames_map["juggernaut"] = _build_craftpix_unit_frames(PACK_BOSSES + "2/", {
		"idle": ["Idle.png", 5.0, true],
		"walk": ["Walk.png", 7.8, true],
		"attack": ["Attack1.png", 11.5, false],
		"attack_heavy": ["Attack2.png", 11.0, false],
		"sneer": ["Sneer.png", 8.0, false],
		"hurt": ["Hurt.png", 7.0, false],
		"stunned": ["Hurt.png", 4.0, true],
		"death": ["Death.png", 8.0, false],
	}, 72, 72, 108)
	_boss_meta_map["juggernaut"] = {"pixel_size": 0.048, "frame_h": 72.0}

	# Boss 2: Cyber-Enforcer Boss (Free Bosses #3 — 72x72, ~2.3m tall ranged laser/shockwave warden)
	_boss_frames_map["cyber_enforcer"] = _build_craftpix_unit_frames(PACK_BOSSES + "3/", {
		"idle": ["Idle.png", 5.5, true],
		"walk": ["Walk.png", 8.5, true],
		"attack": ["Attack1.png", 11.0, false],
		"attack_heavy": ["Attack3.png", 11.0, false],
		"sneer": ["Sneer.png", 8.0, false],
		"hurt": ["Hurt.png", 7.5, false],
		"stunned": ["Hurt.png", 4.0, true],
		"death": ["Death.png", 8.0, false],
	}, 72, 72, 108)
	_boss_meta_map["cyber_enforcer"] = {"pixel_size": 0.052, "frame_h": 72.0}

	# Boss Variant 3: Mech Walker (Free Bosses #1 — 72x72)
	_boss_frames_map["mech_walker"] = _build_craftpix_unit_frames(PACK_BOSSES + "1/", {
		"idle": ["Idle.png", 5.0, true],
		"walk": ["Walk.png", 7.5, true],
		"attack": ["Attack.png", 10.0, false],
		"attack_heavy": ["Out.png", 10.0, false],
		"hurt": ["Hurt.png", 7.0, false],
		"stunned": ["Hurt.png", 4.0, true],
		"death": ["Death.png", 8.0, false],
	}, 72, 72, 108)
	_boss_meta_map["mech_walker"] = {"pixel_size": 0.054, "frame_h": 72.0}

	# Boss Variant 4 (Act 2 Climax): EXO-COMMANDER VARKEN (Sci-Fi Antagonists #2 — 96x96 armored exo-suit)
	_boss_frames_map["exo_commander"] = _build_craftpix_unit_frames(PACK_SCIFI_ANTAGONISTS + "2/", {
		"idle": ["Idle.png", 5.5, true],
		"walk": ["Walk.png", 8.0, true],
		"attack": ["Attack1.png", 11.0, false],
		"attack_heavy": ["Attack3.png", 10.5, false],
		"sneer": ["Special.png", 8.0, false],
		"hurt": ["Idle.png", 6.0, false],
		"stunned": ["Idle.png", 4.0, true],
		"death": ["Death.png", 8.5, false],
	}, 96, 96, 144)
	_boss_meta_map["exo_commander"] = {"pixel_size": 0.056, "frame_h": 96.0}

	# Boss Variant 5 (Act 3 Climax Final Boss): DIRECTOR VEX // LAZARUS PRIME (Sci-Fi Antagonists #3 — 96x96 horned cyber-blade executive)
	_boss_frames_map["lazarus_prime"] = _build_craftpix_unit_frames(PACK_SCIFI_ANTAGONISTS + "3/", {
		"idle": ["Idle.png", 6.5, true],
		"walk": ["Walk.png", 10.5, true],
		"attack": ["Attack1.png", 13.5, false],
		"attack_heavy": ["Attack4.png", 12.5, false],
		"sneer": ["Special.png", 9.5, false],
		"hurt": ["Idle.png", 6.0, false],
		"stunned": ["Idle.png", 4.0, true],
		"death": ["Death.png", 9.0, false],
	}, 96, 96, 144)
	_boss_meta_map["lazarus_prime"] = {"pixel_size": 0.058, "frame_h": 96.0}

	_boss_frames = _boss_frames_map["juggernaut"] as SpriteFrames


static func _build_craftpix_unit_frames(
	base_dir: String,
	anim_specs: Dictionary,
	fw: int,
	fh: int,
	out_w: int
) -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var idle_spec: Array = anim_specs.get("idle", ["Idle.png"])
	var idle_path := base_dir + str(idle_spec[0])
	var cx := _measure_strip_center_x(idle_path, fw, fh)
	for anim_name in anim_specs.keys():
		var spec: Array = anim_specs[anim_name]
		var file_path := base_dir + str(spec[0])
		if ResourceLoader.exists(file_path):
			_add_craftpix_strip(sf, str(anim_name), file_path, cx, float(spec[1]), bool(spec[2]), out_w, fw, fh)
	if not sf.has_animation("idle") or sf.get_frame_count("idle") == 0:
		push_warning("PixelArtFactory: craftpix unit missing idle animation at " + base_dir)
		if _player_frames != null and _player_frames.has_animation("idle") and _player_frames.get_frame_count("idle") > 0:
			if not sf.has_animation("idle"):
				sf.add_animation("idle")
			sf.set_animation_speed("idle", 5.0)
			sf.set_animation_loop("idle", true)
			sf.add_frame("idle", _player_frames.get_frame_texture("idle", 0))
	return sf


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

	_industrial_anim_frames.clear()
	var ind_specs := {
		"entry": ["Entry.png", 64, 64, 6.0, true],
		"hammer": ["Hammer.png", 32, 64, 7.0, true],
		"screen1": ["Screen1.png", 32, 32, 6.0, true],
		"screen2": ["Screen2.png", 42, 42, 5.5, true],
		"transporter": ["Transporter.png", 32, 32, 10.0, true],
		"chest": ["Chest.png", 32, 32, 7.0, false],
	}
	for ikey in ind_specs.keys():
		var ispec: Array = ind_specs[ikey]
		var rp := PACK_INDUSTRIAL_ZONE + "4 Animated objects/" + str(ispec[0])
		if ResourceLoader.exists(rp):
			var isf := SpriteFrames.new()
			if isf.has_animation("default"):
				isf.remove_animation("default")
			_add_spritesheet_strip(isf, "idle", rp, int(ispec[1]), int(ispec[2]), float(ispec[3]), bool(ispec[4]))
			_industrial_anim_frames[ikey] = isf


static func _build_telegraph_icons() -> void:
	var ov_y := try_load_override_texture("icon_yellow_bolt")
	_icon_yellow_bolt = ov_y if ov_y != null else _make_bolt_icon(Color("#ffe24a"), Color("#f58d12"), Color("#fff8b8"))
	var ov_r := try_load_override_texture("icon_red_bolt")
	_icon_red_bolt = ov_r if ov_r != null else _make_bolt_icon(Color("#ff354e"), Color("#990b1d"), Color("#ffb5be"))
	var ov_s := try_load_override_texture("icon_stun_stars")
	_icon_stun_stars = ov_s if ov_s != null else _make_stun_icon()


static func _make_bolt_icon(core: Color, edge: Color, hot_core: Color = Color.WHITE) -> ImageTexture:
	# Crisp 36x24 pixel-art 3-bolt cluster (Batman: Arkham / Replaced style combat telegraph)
	var w := 36
	var h := 24
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var outline := Color("#080c14")

	# 3 jagged lightning bolts: left small (-10, +2), center main (0, 0), right small (+10, +2)
	var bolts: Array[Array] = [
		# Left bolt (tilted slightly left)
		[
			Vector2i(7, 4), Vector2i(8, 4),
			Vector2i(6, 6), Vector2i(7, 6),
			Vector2i(5, 8), Vector2i(6, 8),
			Vector2i(4, 10), Vector2i(5, 10), Vector2i(6, 10), Vector2i(7, 10), Vector2i(8, 10),
			Vector2i(7, 12), Vector2i(8, 12),
			Vector2i(6, 14), Vector2i(7, 14),
			Vector2i(5, 16), Vector2i(6, 16),
			Vector2i(4, 18)
		],
		# Center hero bolt
		[
			Vector2i(19, 1), Vector2i(20, 1),
			Vector2i(18, 3), Vector2i(19, 3), Vector2i(20, 3),
			Vector2i(16, 5), Vector2i(17, 5), Vector2i(18, 5), Vector2i(19, 5),
			Vector2i(15, 7), Vector2i(16, 7), Vector2i(17, 7), Vector2i(18, 7),
			Vector2i(14, 9), Vector2i(15, 9), Vector2i(16, 9), Vector2i(17, 9), Vector2i(18, 9), Vector2i(19, 9), Vector2i(20, 9), Vector2i(21, 9),
			Vector2i(17, 11), Vector2i(18, 11), Vector2i(19, 11), Vector2i(20, 11),
			Vector2i(16, 13), Vector2i(17, 13), Vector2i(18, 13), Vector2i(19, 13),
			Vector2i(15, 15), Vector2i(16, 15), Vector2i(17, 15),
			Vector2i(14, 17), Vector2i(15, 17),
			Vector2i(13, 19), Vector2i(14, 19),
			Vector2i(12, 21)
		],
		# Right bolt (tilted slightly right)
		[
			Vector2i(28, 4), Vector2i(29, 4),
			Vector2i(27, 6), Vector2i(28, 6),
			Vector2i(26, 8), Vector2i(27, 8),
			Vector2i(25, 10), Vector2i(26, 10), Vector2i(27, 10), Vector2i(28, 10), Vector2i(29, 10),
			Vector2i(28, 12), Vector2i(29, 12),
			Vector2i(27, 14), Vector2i(28, 14),
			Vector2i(26, 16), Vector2i(27, 16),
			Vector2i(25, 18)
		]
	]

	for bolt in bolts:
		for p in bolt:
			_rect(img, 0, p.x - 1, p.y - 1, p.x + 2, p.y + 2, outline, w, h)
	for bolt in bolts:
		for p in bolt:
			_rect(img, 0, p.x - 1, p.y - 1, p.x + 1, p.y + 1, edge, w, h)
	for bolt in bolts:
		for p in bolt:
			_rect(img, 0, p.x, p.y, p.x, p.y + 1, core, w, h)
	# Bright center filament along hero bolt
	for p in bolts[1]:
		_px(img, 0, p.x, p.y, hot_core, w, h)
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

	var cred_img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	cred_img.fill(Color(0, 0, 0, 0))
	_rect(cred_img, 0, 3, 3, 12, 12, Color("#6b4f1b"), 16, 16)
	_rect(cred_img, 0, 4, 4, 11, 11, Color("#ffd86b"), 16, 16)
	_rect(cred_img, 0, 6, 5, 9, 6, Color("#fff3bd"), 16, 16)
	_rect(cred_img, 0, 6, 7, 7, 9, Color("#6b4f1b"), 16, 16)
	_rect(cred_img, 0, 6, 9, 9, 10, Color("#fff3bd"), 16, 16)
	_ui_icons["credits"] = ImageTexture.create_from_image(cred_img)

	# Crisp 14x14 pixel quest markers ([!], [?], objective diamond)
	var qa_img := Image.create(14, 14, false, Image.FORMAT_RGBA8)
	qa_img.fill(Color(0, 0, 0, 0))
	_rect(qa_img, 0, 2, 1, 11, 12, Color("#121a24"), 14, 14)
	_rect(qa_img, 0, 3, 2, 10, 11, Color("#e8a848"), 14, 14)
	_rect(qa_img, 0, 6, 3, 7, 8, Color("#121a24"), 14, 14)
	_rect(qa_img, 0, 6, 10, 7, 10, Color("#121a24"), 14, 14)
	_ui_icons["quest_available"] = ImageTexture.create_from_image(qa_img)

	var qt_img := Image.create(14, 14, false, Image.FORMAT_RGBA8)
	qt_img.fill(Color(0, 0, 0, 0))
	_rect(qt_img, 0, 2, 1, 11, 12, Color("#121a24"), 14, 14)
	_rect(qt_img, 0, 3, 2, 10, 11, Color("#4ecdc4"), 14, 14)
	_rect(qt_img, 0, 5, 3, 8, 4, Color("#121a24"), 14, 14)
	_rect(qt_img, 0, 7, 4, 8, 6, Color("#121a24"), 14, 14)
	_rect(qt_img, 0, 6, 6, 7, 8, Color("#121a24"), 14, 14)
	_rect(qt_img, 0, 6, 10, 7, 10, Color("#121a24"), 14, 14)
	_ui_icons["quest_turnin"] = ImageTexture.create_from_image(qt_img)

	var qo_img := Image.create(14, 14, false, Image.FORMAT_RGBA8)
	qo_img.fill(Color(0, 0, 0, 0))
	_rect(qo_img, 0, 2, 1, 11, 12, Color("#0a141c"), 14, 14)
	_rect(qo_img, 0, 3, 2, 10, 11, Color("#74fff3"), 14, 14)
	_rect(qo_img, 0, 6, 3, 7, 8, Color("#0a141c"), 14, 14)
	_rect(qo_img, 0, 6, 10, 7, 10, Color("#0a141c"), 14, 14)
	_ui_icons["quest_objective"] = ImageTexture.create_from_image(qo_img)

	var qg_img := Image.create(14, 14, false, Image.FORMAT_RGBA8)
	qg_img.fill(Color(0, 0, 0, 0))
	_rect(qg_img, 0, 2, 1, 11, 12, Color("#1a1306"), 14, 14)
	_rect(qg_img, 0, 3, 2, 10, 11, Color("#ffd447"), 14, 14)
	_rect(qg_img, 0, 6, 3, 7, 8, Color("#1a1306"), 14, 14)
	_rect(qg_img, 0, 6, 10, 7, 10, Color("#1a1306"), 14, 14)
	_ui_icons["quest_objective_gold"] = ImageTexture.create_from_image(qg_img)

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
	# Real PBR Texture Maps extracted from assets/textures_pbr/extracted/
	var asp_alb := load_pbr_texture(PBR_EXTRACTED_DIR + "Asphalt019/Asphalt019_1K-JPG_Color.jpg")
	var asp_nrm := load_pbr_texture(PBR_EXTRACTED_DIR + "Asphalt019/Asphalt019_1K-JPG_NormalGL.jpg")
	var asp_rgh := load_pbr_texture(PBR_EXTRACTED_DIR + "Asphalt019/Asphalt019_1K-JPG_Roughness.jpg")

	var conc_alb := load_pbr_texture(PBR_EXTRACTED_DIR + "Concrete034/Concrete034_2K-JPG_Color.jpg")
	var conc_nrm := load_pbr_texture(PBR_EXTRACTED_DIR + "Concrete034/Concrete034_2K-JPG_NormalGL.jpg")
	var conc_rgh := load_pbr_texture(PBR_EXTRACTED_DIR + "Concrete034/Concrete034_2K-JPG_Roughness.jpg")

	var gnd_alb := load_pbr_texture(PBR_EXTRACTED_DIR + "Ground037/Ground037_1K-JPG_Color.jpg")
	var gnd_nrm := load_pbr_texture(PBR_EXTRACTED_DIR + "Ground037/Ground037_1K-JPG_NormalGL.jpg")
	var gnd_rgh := load_pbr_texture(PBR_EXTRACTED_DIR + "Ground037/Ground037_1K-JPG_Roughness.jpg")
	var gnd_ao := load_pbr_texture(PBR_EXTRACTED_DIR + "Ground037/Ground037_1K-JPG_AmbientOcclusion.jpg")

	# Real PBR Wet Asphalt & Raised Concrete034 Sidewalk (smooth organic puddles, ZERO glue rings!)
	var asp_mat := ShaderMaterial.new()
	asp_mat.shader = WET_ASPHALT_SHADER
	if asp_alb != null:
		asp_mat.set_shader_parameter("asphalt_albedo_tex", asp_alb)
	if asp_nrm != null:
		asp_mat.set_shader_parameter("asphalt_normal_tex", asp_nrm)
	if asp_rgh != null:
		asp_mat.set_shader_parameter("asphalt_roughness_tex", asp_rgh)
	if conc_alb != null:
		asp_mat.set_shader_parameter("concrete_albedo_tex", conc_alb)
	if conc_nrm != null:
		asp_mat.set_shader_parameter("concrete_normal_tex", conc_nrm)
	if conc_rgh != null:
		asp_mat.set_shader_parameter("concrete_roughness_tex", conc_rgh)
	asp_mat.set_shader_parameter("world_uv_scale", 0.42)
	asp_mat.set_shader_parameter("sidewalk_uv_scale", 0.40)
	asp_mat.set_shader_parameter("asphalt_tint", Color("#eef3fa"))
	asp_mat.set_shader_parameter("sidewalk_tint", Color("#d4dbe4"))
	asp_mat.set_shader_parameter("curb_color", Color("#5c6778"))
	asp_mat.set_shader_parameter("marking_color", Color("#a3894c"))
	asp_mat.set_shader_parameter("sidewalk_z", -1.20)
	asp_mat.set_shader_parameter("enable_sidewalk", 1.0)
	asp_mat.set_shader_parameter("lane_center_z", 0.48)
	asp_mat.set_shader_parameter("puddle_threshold", 0.48)
	asp_mat.set_shader_parameter("puddle_roughness", 0.05)
	asp_mat.set_shader_parameter("damp_roughness", 0.72)
	asp_mat.set_shader_parameter("normal_strength", 1.15)
	_mat_asphalt = asp_mat

	var bg_asp_mat := ShaderMaterial.new()
	bg_asp_mat.shader = WET_ASPHALT_SHADER
	if asp_alb != null:
		bg_asp_mat.set_shader_parameter("asphalt_albedo_tex", asp_alb)
	if asp_nrm != null:
		bg_asp_mat.set_shader_parameter("asphalt_normal_tex", asp_nrm)
	if asp_rgh != null:
		bg_asp_mat.set_shader_parameter("asphalt_roughness_tex", asp_rgh)
	if conc_alb != null:
		bg_asp_mat.set_shader_parameter("concrete_albedo_tex", conc_alb)
	if conc_nrm != null:
		bg_asp_mat.set_shader_parameter("concrete_normal_tex", conc_nrm)
	if conc_rgh != null:
		bg_asp_mat.set_shader_parameter("concrete_roughness_tex", conc_rgh)
	bg_asp_mat.set_shader_parameter("world_uv_scale", 0.28)
	bg_asp_mat.set_shader_parameter("asphalt_tint", Color("#cfd8e6"))
	bg_asp_mat.set_shader_parameter("marking_color", Color("#8f7640"))
	bg_asp_mat.set_shader_parameter("enable_sidewalk", 0.0)
	bg_asp_mat.set_shader_parameter("lane_center_z", -13.9)
	bg_asp_mat.set_shader_parameter("puddle_threshold", 0.46)
	bg_asp_mat.set_shader_parameter("puddle_roughness", 0.05)
	bg_asp_mat.set_shader_parameter("damp_roughness", 0.72)
	bg_asp_mat.set_shader_parameter("normal_strength", 0.95)
	_mat_bg_asphalt = bg_asp_mat

	# Real Ground037 PBR Outskirts Earth/Grass Material (Biome 1)
	var out_mat := ShaderMaterial.new()
	out_mat.shader = OUTSKIRTS_GROUND_SHADER
	if gnd_alb != null:
		out_mat.set_shader_parameter("ground_albedo_tex", gnd_alb)
	if gnd_nrm != null:
		out_mat.set_shader_parameter("ground_normal_tex", gnd_nrm)
	if gnd_rgh != null:
		out_mat.set_shader_parameter("ground_roughness_tex", gnd_rgh)
	if gnd_ao != null:
		out_mat.set_shader_parameter("ground_ao_tex", gnd_ao)
	out_mat.set_shader_parameter("world_uv_scale", 0.58)
	out_mat.set_shader_parameter("normal_strength", 1.65)
	out_mat.set_shader_parameter("ground_tint", Color("#dee6cd"))
	_mat_outskirts_ground = out_mat

	# Swaying Outskirts Grass / Foreground Weed Materials (alpha-cutout wispy grass textures)
	_outskirts_grass_mats.clear()
	_outskirts_grass_dark_mats.clear()
	for gi in range(4):
		var gtex := load_pack_texture(OUTSKIRTS_SPRITES_DIR + "grass_tuft_%d.png" % gi)
		var gmat := ShaderMaterial.new()
		gmat.shader = FOLIAGE_SWAY_SHADER
		if gtex != null:
			gmat.set_shader_parameter("grass_tex", gtex)
		gmat.set_shader_parameter("base_color", Color("#2a2d18"))
		gmat.set_shader_parameter("tip_color", Color("#877136"))
		gmat.set_shader_parameter("sway_amount", 0.085)
		gmat.set_shader_parameter("alpha_cut", 0.42)
		_outskirts_grass_mats.append(gmat)

		var gfg := ShaderMaterial.new()
		gfg.shader = FOLIAGE_SWAY_SHADER
		if gtex != null:
			gfg.set_shader_parameter("grass_tex", gtex)
		gfg.set_shader_parameter("base_color", Color("#14140e"))
		gfg.set_shader_parameter("tip_color", Color("#473a1f"))
		gfg.set_shader_parameter("sway_amount", 0.105)
		gfg.set_shader_parameter("alpha_cut", 0.42)
		_outskirts_grass_dark_mats.append(gfg)

	_mat_foliage_sway = _outskirts_grass_mats[0]
	_mat_foliage_dark = _outskirts_grass_dark_mats[0]

	# Phase 11E + Visual Rescue Overhaul 2: Deep Replaced-Style Multi-Layer Golden Wheat Materials
	# Rich moody shaded olive-umber stalk bases contrasted against glowing sunlit honey-gold tips
	# + highly responsive radial/velocity stalk parting & drifting cloud-shadow waves!
	_outskirts_wheat_fg_mats.clear()
	_outskirts_wheat_mid_mats.clear()
	for wi in range(4):
		var wtex := load_pack_texture(OUTSKIRTS_SPRITES_DIR + "wheat_stalk_%d.png" % wi)
		# Foreground & encroaching path-front stalks: deep warm umber roots with luminous backlit golden-amber tips
		var wfg := ShaderMaterial.new()
		wfg.shader = OUTSKIRTS_WHEAT_SHADER
		if wtex != null:
			wfg.set_shader_parameter("wheat_tex", wtex)
		wfg.set_shader_parameter("base_color", Color("#2a1d11"))
		wfg.set_shader_parameter("mid_color", Color("#c88a2a"))
		wfg.set_shader_parameter("tip_color", Color("#fff29c"))
		wfg.set_shader_parameter("backlight_color", Color("#ffe06e"))
		wfg.set_shader_parameter("wind_speed", 2.25)
		wfg.set_shader_parameter("sway_amount", 0.17)
		wfg.set_shader_parameter("backlight_strength", 0.88)
		wfg.set_shader_parameter("dark_foreground_factor", 0.94)
		wfg.set_shader_parameter("cloud_shadow_strength", 0.22)
		wfg.set_shader_parameter("interact_radius", 2.05)
		wfg.set_shader_parameter("interact_strength", 0.96)
		_outskirts_wheat_fg_mats.append(wfg)

		# Playable shoulder, encroaching path-edge & near-field stalks: deep umber-shadowed roots -> luminous golden-amber ears
		var wmid := ShaderMaterial.new()
		wmid.shader = OUTSKIRTS_WHEAT_SHADER
		if wtex != null:
			wmid.set_shader_parameter("wheat_tex", wtex)
		wmid.set_shader_parameter("base_color", Color("#332314"))
		wmid.set_shader_parameter("mid_color", Color("#dfa034"))
		wmid.set_shader_parameter("tip_color", Color("#fff4a0"))
		wmid.set_shader_parameter("backlight_color", Color("#ffdc68"))
		wmid.set_shader_parameter("wind_speed", 2.15)
		wmid.set_shader_parameter("sway_amount", 0.18)
		wmid.set_shader_parameter("backlight_strength", 0.82)
		wmid.set_shader_parameter("dark_foreground_factor", 1.02)
		wmid.set_shader_parameter("cloud_shadow_strength", 0.26)
		wmid.set_shader_parameter("interact_radius", 2.05)
		wmid.set_shader_parameter("interact_strength", 0.98)
		_outskirts_wheat_mid_mats.append(wmid)

	_outskirts_wildflower_mats.clear()
	_outskirts_wildflower_fg_mats.clear()
	for wfi in range(3):
		var wftex := load_pack_texture(OUTSKIRTS_SPRITES_DIR + "wildflower_cluster_%d.png" % wfi)
		for is_fg in [false, true]:
			var wfmat := ShaderMaterial.new()
			wfmat.shader = OUTSKIRTS_WHEAT_SHADER
			if wftex != null:
				wfmat.set_shader_parameter("wheat_tex", wftex)
			wfmat.set_shader_parameter("preserve_tex_color", 0.92)
			wfmat.set_shader_parameter("backlight_color", Color("#ffe082"))
			wfmat.set_shader_parameter("wind_speed", 2.35)
			wfmat.set_shader_parameter("sway_amount", 0.15)
			wfmat.set_shader_parameter("backlight_strength", 0.48)
			wfmat.set_shader_parameter("dark_foreground_factor", 0.84 if is_fg else 1.02)
			wfmat.set_shader_parameter("cloud_shadow_strength", 0.22)
			wfmat.set_shader_parameter("interact_radius", 1.85)
			wfmat.set_shader_parameter("interact_strength", 0.84)
			if is_fg:
				_outskirts_wildflower_fg_mats.append(wfmat)
			else:
				_outskirts_wildflower_mats.append(wfmat)

	_outskirts_shrub_mats.clear()
	for shi in range(3):
		var shtex := load_pack_texture(OUTSKIRTS_SPRITES_DIR + "meadow_shrub_%d.png" % shi)
		var shmat := ShaderMaterial.new()
		shmat.shader = OUTSKIRTS_WHEAT_SHADER
		if shtex != null:
			shmat.set_shader_parameter("wheat_tex", shtex)
		shmat.set_shader_parameter("preserve_tex_color", 0.88)
		shmat.set_shader_parameter("base_color", Color("#2a2216"))
		shmat.set_shader_parameter("mid_color", Color("#8a7d3f"))
		shmat.set_shader_parameter("tip_color", Color("#e5be64"))
		shmat.set_shader_parameter("backlight_color", Color("#ffd46e"))
		shmat.set_shader_parameter("wind_speed", 1.55)
		shmat.set_shader_parameter("sway_amount", 0.065)
		shmat.set_shader_parameter("backlight_strength", 0.42)
		shmat.set_shader_parameter("dark_foreground_factor", 0.96)
		shmat.set_shader_parameter("cloud_shadow_strength", 0.28)
		shmat.set_shader_parameter("interact_strength", 0.0)
		_outskirts_shrub_mats.append(shmat)

	_outskirts_wheat_row_mats.clear()
	_outskirts_wheat_far_row_mats.clear()
	for ri in range(3):
		var rtex := load_pack_texture(OUTSKIRTS_SPRITES_DIR + "wheat_field_row_%d.png" % ri)
		var rmat := ShaderMaterial.new()
		rmat.shader = OUTSKIRTS_WHEAT_SHADER
		if rtex != null:
			rmat.set_shader_parameter("wheat_tex", rtex)
		rmat.set_shader_parameter("base_color", Color("#322214"))
		rmat.set_shader_parameter("mid_color", Color("#d2942e"))
		rmat.set_shader_parameter("tip_color", Color("#ffea82"))
		rmat.set_shader_parameter("backlight_color", Color("#ffd662"))
		rmat.set_shader_parameter("wind_speed", 2.05)
		rmat.set_shader_parameter("sway_amount", 0.19)
		rmat.set_shader_parameter("backlight_strength", 0.62)
		rmat.set_shader_parameter("dark_foreground_factor", 1.00)
		rmat.set_shader_parameter("cloud_shadow_strength", 0.34)
		_outskirts_wheat_row_mats.append(rmat)

		var fmat := ShaderMaterial.new()
		fmat.shader = OUTSKIRTS_WHEAT_SHADER
		if rtex != null:
			fmat.set_shader_parameter("wheat_tex", rtex)
		fmat.set_shader_parameter("base_color", Color("#342422"))
		fmat.set_shader_parameter("mid_color", Color("#bc7e32"))
		fmat.set_shader_parameter("tip_color", Color("#f6c460"))
		fmat.set_shader_parameter("backlight_color", Color("#ffbe58"))
		fmat.set_shader_parameter("wind_speed", 1.85)
		fmat.set_shader_parameter("sway_amount", 0.20)
		fmat.set_shader_parameter("backlight_strength", 0.42)
		fmat.set_shader_parameter("dark_foreground_factor", 0.92)
		fmat.set_shader_parameter("cloud_shadow_strength", 0.40)
		_outskirts_wheat_far_row_mats.append(fmat)

	var ov_deck := try_load_override_texture("tex_deck_grating")
	_mat_deck_grating = _make_surface_mat(ov_deck if ov_deck != null else _make_deck_grating_tex(), 0.50, 0.36)

	# Clean Phase 3B/3C weathered architectural materials (brick, ribbed metal, brutalist concrete)
	var brick_mat := ShaderMaterial.new()
	brick_mat.shader = WEATHERED_WALL_SHADER
	brick_mat.set_shader_parameter("surface_style", 1)
	brick_mat.set_shader_parameter("base_color_a", Color("#46383e"))
	brick_mat.set_shader_parameter("base_color_b", Color("#2f262c"))
	brick_mat.set_shader_parameter("seam_color", Color("#161419"))
	brick_mat.set_shader_parameter("grime_color", Color("#12151c"))
	brick_mat.set_shader_parameter("bump_strength", 0.44)
	brick_mat.set_shader_parameter("roughness_min", 0.62)
	brick_mat.set_shader_parameter("roughness_max", 0.85)
	brick_mat.set_shader_parameter("metallic_amount", 0.04)
	brick_mat.set_shader_parameter("wetness_floor_y", 0.0)
	brick_mat.set_shader_parameter("wetness_height", 1.20)
	_mat_brick = brick_mat

	var metal_mat := ShaderMaterial.new()
	metal_mat.shader = WEATHERED_WALL_SHADER
	metal_mat.set_shader_parameter("surface_style", 2)
	metal_mat.set_shader_parameter("base_color_a", Color("#435061"))
	metal_mat.set_shader_parameter("base_color_b", Color("#2c3645"))
	metal_mat.set_shader_parameter("seam_color", Color("#141a23"))
	metal_mat.set_shader_parameter("grime_color", Color("#12161d"))
	metal_mat.set_shader_parameter("bump_strength", 0.38)
	metal_mat.set_shader_parameter("roughness_min", 0.48)
	metal_mat.set_shader_parameter("roughness_max", 0.76)
	metal_mat.set_shader_parameter("metallic_amount", 0.40)
	metal_mat.set_shader_parameter("wetness_floor_y", 0.0)
	metal_mat.set_shader_parameter("wetness_height", 1.15)
	_mat_metal = metal_mat

	var corr_mat := ShaderMaterial.new()
	corr_mat.shader = WEATHERED_WALL_SHADER
	corr_mat.set_shader_parameter("surface_style", 2)
	corr_mat.set_shader_parameter("base_color_a", Color("#3d4d5e"))
	corr_mat.set_shader_parameter("base_color_b", Color("#283442"))
	corr_mat.set_shader_parameter("seam_color", Color("#121922"))
	corr_mat.set_shader_parameter("grime_color", Color("#131820"))
	corr_mat.set_shader_parameter("bump_strength", 0.38)
	corr_mat.set_shader_parameter("roughness_min", 0.55)
	corr_mat.set_shader_parameter("roughness_max", 0.82)
	corr_mat.set_shader_parameter("metallic_amount", 0.34)
	corr_mat.set_shader_parameter("wetness_floor_y", 4.0)
	corr_mat.set_shader_parameter("wetness_height", 0.85)
	corr_mat.set_shader_parameter("enable_ground_wetness", 0.65)
	_mat_corrugated = corr_mat

	var conc_mat := ShaderMaterial.new()
	conc_mat.shader = WEATHERED_WALL_SHADER
	conc_mat.set_shader_parameter("surface_style", 0)
	conc_mat.set_shader_parameter("base_color_a", Color("#475363"))
	conc_mat.set_shader_parameter("base_color_b", Color("#313b47"))
	conc_mat.set_shader_parameter("seam_color", Color("#181f28"))
	conc_mat.set_shader_parameter("grime_color", Color("#12171f"))
	conc_mat.set_shader_parameter("bump_strength", 0.42)
	conc_mat.set_shader_parameter("panel_scale", Vector2(1.85, 1.45))
	conc_mat.set_shader_parameter("roughness_min", 0.58)
	conc_mat.set_shader_parameter("roughness_max", 0.85)
	conc_mat.set_shader_parameter("metallic_amount", 0.06)
	conc_mat.set_shader_parameter("wetness_floor_y", 0.0)
	conc_mat.set_shader_parameter("wetness_height", 1.20)
	_mat_concrete = conc_mat

	# All facade getters route to clean weathered brick/concrete/metal (ZERO flat plaster or glossy static tiles)
	var warm_brick := ShaderMaterial.new()
	warm_brick.shader = WEATHERED_WALL_SHADER
	warm_brick.set_shader_parameter("surface_style", 1)
	warm_brick.set_shader_parameter("base_color_a", Color("#4d3a3b"))
	warm_brick.set_shader_parameter("base_color_b", Color("#332528"))
	warm_brick.set_shader_parameter("seam_color", Color("#171317"))
	warm_brick.set_shader_parameter("grime_color", Color("#12151c"))
	warm_brick.set_shader_parameter("bump_strength", 0.44)
	warm_brick.set_shader_parameter("roughness_min", 0.64)
	warm_brick.set_shader_parameter("roughness_max", 0.86)
	warm_brick.set_shader_parameter("metallic_amount", 0.04)
	warm_brick.set_shader_parameter("wetness_floor_y", 0.0)
	warm_brick.set_shader_parameter("wetness_height", 1.20)
	_mat_ceramic_tile = warm_brick

	var slate_conc := ShaderMaterial.new()
	slate_conc.shader = WEATHERED_WALL_SHADER
	slate_conc.set_shader_parameter("surface_style", 0)
	slate_conc.set_shader_parameter("base_color_a", Color("#4c555f"))
	slate_conc.set_shader_parameter("base_color_b", Color("#353d47"))
	slate_conc.set_shader_parameter("seam_color", Color("#171e26"))
	slate_conc.set_shader_parameter("grime_color", Color("#12171e"))
	slate_conc.set_shader_parameter("panel_scale", Vector2(1.90, 1.45))
	slate_conc.set_shader_parameter("bump_strength", 0.42)
	slate_conc.set_shader_parameter("roughness_min", 0.60)
	slate_conc.set_shader_parameter("roughness_max", 0.86)
	slate_conc.set_shader_parameter("metallic_amount", 0.05)
	slate_conc.set_shader_parameter("wetness_floor_y", 0.0)
	slate_conc.set_shader_parameter("wetness_height", 1.20)
	_mat_ceramic_cream = slate_conc

	_mat_plaster = brick_mat
	_mat_plaster_teal = slate_conc

	var ov_crate := try_load_override_texture("tex_crate")
	_mat_crate = _make_surface_mat(ov_crate if ov_crate != null else _make_crate_tex(), 0.68, 0.24)

	_mat_shutter = _make_surface_mat(_make_shutter_tex(), 0.64, 0.30)

	var sewer_mat := ShaderMaterial.new()
	sewer_mat.shader = WEATHERED_WALL_SHADER
	sewer_mat.set_shader_parameter("surface_style", 3)
	sewer_mat.set_shader_parameter("base_color_a", Color("#3a4952"))
	sewer_mat.set_shader_parameter("base_color_b", Color("#253139"))
	sewer_mat.set_shader_parameter("seam_color", Color("#10171c"))
	sewer_mat.set_shader_parameter("grime_color", Color("#0c1317"))
	sewer_mat.set_shader_parameter("bump_strength", 0.42)
	sewer_mat.set_shader_parameter("panel_scale", Vector2(2.0, 1.5))
	sewer_mat.set_shader_parameter("roughness_min", 0.54)
	sewer_mat.set_shader_parameter("roughness_max", 0.84)
	sewer_mat.set_shader_parameter("metallic_amount", 0.08)
	sewer_mat.set_shader_parameter("wetness_floor_y", -5.5)
	sewer_mat.set_shader_parameter("wetness_height", 1.25)
	_mat_sewer_concrete = sewer_mat
	_mat_bunker_concrete = sewer_mat

	var tmart_floor_mat := ShaderMaterial.new()
	tmart_floor_mat.shader = WEATHERED_WALL_SHADER
	tmart_floor_mat.set_shader_parameter("surface_style", 0)
	tmart_floor_mat.set_shader_parameter("base_color_a", Color("#4c5259"))
	tmart_floor_mat.set_shader_parameter("base_color_b", Color("#353b42"))
	tmart_floor_mat.set_shader_parameter("seam_color", Color("#191e24"))
	tmart_floor_mat.set_shader_parameter("grime_color", Color("#13171d"))
	tmart_floor_mat.set_shader_parameter("bump_strength", 0.72)
	tmart_floor_mat.set_shader_parameter("panel_scale", Vector2(1.8, 1.8))
	tmart_floor_mat.set_shader_parameter("roughness_min", 0.34)
	tmart_floor_mat.set_shader_parameter("roughness_max", 0.62)
	tmart_floor_mat.set_shader_parameter("metallic_amount", 0.06)
	tmart_floor_mat.set_shader_parameter("wetness_floor_y", -36.0)
	tmart_floor_mat.set_shader_parameter("wetness_height", 0.65)
	_mat_tmart_floor = tmart_floor_mat

	_mat_sewer_water = StandardMaterial3D.new()
	_mat_sewer_water.albedo_color = Color("#0b1a1c")
	_mat_sewer_water.roughness = 0.07
	_mat_sewer_water.metallic = 0.38

	_mat_clinic_tile = _make_surface_mat(_make_clinic_tile_tex(), 0.42, 0.14)

	# Varied Layer 4 Mid-Rise Materials using clean Phase 3B/3C weathered architectural shader
	var make_mid_mat := func(style_id: int, col_a: Color, col_b: Color, rough_lo: float, rough_hi: float, metal_amt: float) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = WEATHERED_WALL_SHADER
		m.set_shader_parameter("surface_style", style_id)
		m.set_shader_parameter("base_color_a", col_a)
		m.set_shader_parameter("base_color_b", col_b)
		m.set_shader_parameter("seam_color", Color("#161d28"))
		m.set_shader_parameter("grime_color", Color("#121922"))
		m.set_shader_parameter("bump_strength", 0.36)
		m.set_shader_parameter("roughness_min", rough_lo)
		m.set_shader_parameter("roughness_max", rough_hi)
		m.set_shader_parameter("metallic_amount", metal_amt)
		m.set_shader_parameter("enable_ground_wetness", 1.0)
		m.set_shader_parameter("enable_distance_haze", 1.0)
		m.set_shader_parameter("haze_color", Color("#16283c"))
		m.set_shader_parameter("haze_near_z", -18.0)
		m.set_shader_parameter("haze_far_z", -58.0)
		m.set_shader_parameter("haze_max_amount", 0.62)
		m.set_shader_parameter("ambient_lift_energy", 0.18)
		return m

	_mat_midground_brick = make_mid_mat.call(1, Color("#40363e"), Color("#2c252d"), 0.68, 0.86, 0.05)
	_mat_midground_concrete = make_mid_mat.call(0, Color("#3b495b"), Color("#293444"), 0.62, 0.85, 0.06)
	_mat_midground_corrugated = make_mid_mat.call(2, Color("#334150"), Color("#232e3b"), 0.50, 0.76, 0.34)
	_mat_midground_tile = make_mid_mat.call(0, Color("#37444f"), Color("#25303a"), 0.60, 0.84, 0.08)
	_mat_midground_plaster = make_mid_mat.call(1, Color("#453b41"), Color("#30282f"), 0.68, 0.88, 0.04)

	# Atmospheric Layer 3 & Layer 4 Megastructure Skyline Materials (architectural strip-windows + cool depth separation)
	_skyline_variants.clear()
	_far_skyline_variants.clear()
	for s_idx in range(4):
		var sm := ShaderMaterial.new()
		sm.shader = SKYLINE_TOWER_SHADER
		sm.set_shader_parameter("tower_style", s_idx)
		sm.set_shader_parameter("tower_seed", float(s_idx) * 7.3 + 1.5)
		sm.set_shader_parameter("tower_dark", Color("#101d2d").lerp(Color("#152538"), float(s_idx % 2) * 0.35))
		sm.set_shader_parameter("tower_light", Color("#1a2c42").lerp(Color("#223852"), float(s_idx) * 0.22))
		sm.set_shader_parameter("haze_color", Color("#182c42"))
		sm.set_shader_parameter("window_density", 0.16 + float(s_idx % 3) * 0.03)
		sm.set_shader_parameter("window_emission_energy", 0.24 if s_idx != 2 else 0.16)
		sm.set_shader_parameter("near_z", -20.0)
		sm.set_shader_parameter("far_z", -74.0)
		sm.set_shader_parameter("far_cool_shift", 0.0)
		_skyline_variants.append(sm)

		var fm := sm.duplicate() as ShaderMaterial
		fm.set_shader_parameter("tower_dark", Color("#0a1422").lerp(Color("#0e1c2e"), float(s_idx % 2) * 0.3))
		fm.set_shader_parameter("tower_light", Color("#122136").lerp(Color("#182b44"), float(s_idx) * 0.2))
		fm.set_shader_parameter("window_density", 0.09 + float(s_idx % 2) * 0.025)
		fm.set_shader_parameter("window_emission_energy", 0.12)
		fm.set_shader_parameter("far_cool_shift", 0.85)
		_far_skyline_variants.append(fm)

	_mat_skyline_near = _skyline_variants[0]
	_mat_skyline_far = _far_skyline_variants[2]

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
