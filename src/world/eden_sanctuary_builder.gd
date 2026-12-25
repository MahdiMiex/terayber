class_name EdenSanctuaryBuilder
extends Node3D

## Phase 11A Grand Reimagining — "CLOUDHAVEN SKY-CITADEL" (375m Multi-Elevation Anime Sky-Metropolis):
## Playable Corridor: X = -15.0 .. +360.0 across 4 epic districts & 3 elevations (Y = 0.0 -> +4.5 -> +6.5):
##
## 1. Lower District — Lantern Arrival & Cloud-Canal Market (X = -15..+115, Y = 0.0):
##    - Grand Vermilion Arrival Torii & Outskirts return portal (X = -6.0)
##    - Bustling multi-story Machiya townhouses, ramen/tea/mask stalls, red lantern alleys, arched Taikobashi
##      drum bridge over turquoise Cloud-Canal, Archivist Lyra (X = +64.0), and Dogo Onsen-inspired Sky-Bathhouse
## 2. Mid District — Senbon-Torii Spirit Pond & First Grand Climbable Staircase (X = +115..+215, Y = 0.0 -> +4.5):
##    - Mirror Spirit Pond with Floating Water Torii, Old World Memory Plinth #1 (X = +122.0), weeping sakura,
##      Guardian Fox statues, Pond Kappa & Spirit Pond Shrine Ronin guard
##    - MASSIVE walkable Grand Vermilion-and-Stone Stairway (X = +168..+196, climbing Y = 0.0 -> +4.5) lined
##      with Toro stone lanterns, 4 overhead ascending Torii arches & terraced hillside balconies (ZERO dead-end!)
## 3. Upper District — Elevated Cloud-Citadel Promenade & Celestial Dojo Courtyard (X = +215..+310, Y = +4.5):
##    - High-altitude stone promenade overlooking lower lantern roofs & twilight sea of clouds
##    - Ornate Celestial Dojo Courtyard (X = +225..+285, Y = +4.5) with fluttering crimson-gold silk banners,
##      glowing bronze incense braziers, Old World Memory Plinth #2 (X = +232.0), and close-quarters swordplay
##      against Shrine Ronin & winged Tengu Blademaster (strictly clamped X = 230..282) + 1 hackable Spirit Wisp
##    - Second Ceremonial Stone Stairway (X = +292..+308, climbing Y = +4.5 -> +6.5) ascending to the Summit
## 4. Summit — Colossal 7-Tier Celestial Pagoda & Ancient Sakura Sky-Tree (X = +310..+365, Y = +6.5):
##    - Monumental 7-Tier Celestial Pagoda, Colossal Ancient Sakura Sky-Tree, Resonance Altar (X = +344.0, Y = +6.5)
##    - Open panoramic twilight overlook across endless floating sky-islands & apricot-gold cumulus clouds
##
## Plus: 6 distinct non-repeating anime megacity depth layers (Z = -2.4 down to -145.0),
## living Japanese folklore creatures (Kitsune, Sky-Koi, Origami Cranes, Tanuki, Kappa, Kodama),
## upgraded kimono townsfolk on Lower & Upper promenades, and layered Shinkai twilight sky-city weather.

signal npc_dialogue_requested(npc: Node3D)

const ENEMY_ENFORCER_SCRIPT := preload("res://src/entities/enemies/enemy_enforcer.gd")
const ENEMY_DRONE_SCRIPT := preload("res://src/entities/enemies/enemy_drone.gd")
const NPC_CONTACT_SCRIPT := preload("res://src/entities/npcs/npc_contact.gd")
const CREATURE_SCRIPT := preload("res://src/world/cloudhaven_creature.gd")

const WOOD_SHOJI_SHADER := preload("res://shaders/sanctuary_wood_shoji.gdshader")
const STONE_SHADER := preload("res://shaders/sanctuary_stone.gdshader")
const KAWARA_ROOF_SHADER := preload("res://shaders/sanctuary_kawara_roof.gdshader")
const ANIME_WATER_SHADER := preload("res://shaders/sanctuary_anime_water.gdshader")
const FOLIAGE_SHADER := preload("res://shaders/sanctuary_foliage.gdshader")
const CLOUD_SEA_SHADER := preload("res://shaders/sanctuary_cloud_sea.gdshader")
const BEAM_SHADER := preload("res://shaders/volumetric_beam.gdshader")

const CLOUDHAVEN_TEX_DIR: String = "res://assets/textures/cloudhaven/"

const WORLD_MIN_X: float = -15.0
const WORLD_MAX_X: float = 362.0
const UPPER_Y: float = 4.5
const SUMMIT_Y: float = 6.5

const POND_CLAMP_MIN_X: float = 124.0
const POND_CLAMP_MAX_X: float = 160.0
const DOJO_CLAMP_MIN_X: float = 230.0
const DOJO_CLAMP_MAX_X: float = 282.0

# Shared quantized mesh & texture caches (dramatically speeds up Cloudhaven scene build & cuts GPU buffers)
static var _pbr_tex_cache: Dictionary = {}
static var _box_mesh_cache: Dictionary = {}
static var _cyl_mesh_cache: Dictionary = {}

var _world_root: Node3D
var _props_root: Node3D
var _entities_root: Node3D
var _creatures_root: Node3D
var _backdrop_root: Node3D
var _vfx_root: Node3D

# Architecture & Environment Materials
var _stone_promenade_mat: ShaderMaterial
var _stone_wall_mat: ShaderMaterial
var _stone_cliff_mat: ShaderMaterial
var _stone_shrine_mat: ShaderMaterial
var _cedar_dark_mat: ShaderMaterial
var _cedar_warm_mat: ShaderMaterial
var _vermilion_mat: ShaderMaterial
var _shoji_warm_mat: ShaderMaterial
var _shoji_amber_mat: ShaderMaterial
var _kawara_roof_mat: ShaderMaterial
var _kawara_shrine_mat: ShaderMaterial
var _shikkui_plaster_mat: ShaderMaterial
var _canal_water_mat: ShaderMaterial
var _waterfall_mat: ShaderMaterial
var _pond_water_mat: ShaderMaterial
var _cloud_sea_top_mat: ShaderMaterial
var _cloud_sea_mid_mat: ShaderMaterial
var _cloud_sea_deep_mat: ShaderMaterial

var _bark_mat: StandardMaterial3D
var _gold_brass_mat: StandardMaterial3D
var _gold_ring_mat: StandardMaterial3D
var _sap_gold_mat: StandardMaterial3D
var _lantern_red_mat: StandardMaterial3D
var _lantern_cream_mat: StandardMaterial3D
var _lantern_stone_glow_mat: StandardMaterial3D
var _crystal_orb_mat: StandardMaterial3D
var _dark_iron_mat: StandardMaterial3D
var _brazier_ember_mat: StandardMaterial3D

# Painterly alpha-cutout card materials
var _sakura_card_mats: Array[ShaderMaterial] = []
var _maple_card_mats: Array[ShaderMaterial] = []
var _pine_card_mat: ShaderMaterial
var _wisteria_mats: Array[ShaderMaterial] = []
var _cloud_bank_mats: Array[StandardMaterial3D] = []
var _mist_wisp_mat: StandardMaterial3D
var _noren_mats: Dictionary = {}
var _dojo_banner_mats: Array[StandardMaterial3D] = []
var _ofuda_mat: StandardMaterial3D
var _tuft_mats: Array[ShaderMaterial] = []

# Animated elements
var _drifting_clouds: Array[Dictionary] = []
var _mist_wisps: Array[Dictionary] = []
var _sky_lanterns: Array[Dictionary] = []
var _floating_ofuda: Array[Dictionary] = []
var _spirit_orbs: Array[Dictionary] = []
var _dojo_banners: Array[Dictionary] = []
var _splash_rings: Array[Dictionary] = []
var _swaying_lanterns: Array[Dictionary] = []
var _shrine_holo_pivot: Node3D = null
var _pulse_waves: Array[Dictionary] = []
var _fx_time: float = 0.0
var _menu_showcase_mode: bool = false


func build_sanctuary() -> Vector3:
	PixelArtFactory.ensure_initialized()
	_menu_showcase_mode = false

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_drifting_clouds.clear()
	_mist_wisps.clear()
	_sky_lanterns.clear()
	_floating_ofuda.clear()
	_spirit_orbs.clear()
	_dojo_banners.clear()
	_splash_rings.clear()
	_swaying_lanterns.clear()
	_pulse_waves.clear()
	_shrine_holo_pivot = null
	_fx_time = 0.0

	_world_root = Node3D.new()
	_world_root.name = "Architecture"
	add_child(_world_root)

	_props_root = Node3D.new()
	_props_root.name = "Props"
	add_child(_props_root)

	_entities_root = Node3D.new()
	_entities_root.name = "Entities"
	add_child(_entities_root)

	_creatures_root = Node3D.new()
	_creatures_root.name = "FolkloreCreatures"
	add_child(_creatures_root)

	_backdrop_root = Node3D.new()
	_backdrop_root.name = "SanctuaryBackdrop"
	add_child(_backdrop_root)

	_vfx_root = Node3D.new()
	_vfx_root.name = "SanctuaryVFX"
	add_child(_vfx_root)

	_init_materials()
	_build_corridor_bounds_and_multi_elevation_promenade()
	_build_retaining_wall_details()
	_build_six_megacity_depth_layers()
	_build_district_1_lower_lantern_market()
	_build_district_2_spirit_pond_and_grand_stairway()
	_build_district_3_upper_citadel_and_celestial_dojo()
	_build_district_4_summit_pagoda_and_sakura_skytree()
	_build_cloudhaven_townsfolk()
	_build_folklore_creatures()
	_build_zone4_melee_duelists()
	_build_twilight_sky_city_weather()
	_register_spawn_markers()

	return Vector3(-3.2, 0.05, -0.3)


func build_main_menu_backdrop() -> void:
	## Builds the live Cloudhaven Sky-Citadel in pure cinematic showcase mode:
	## NO enemies, NO interactive gameplay prompts/NPC markers, keeps folklore creatures & sky-city weather.
	PixelArtFactory.ensure_initialized()
	_menu_showcase_mode = true

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_drifting_clouds.clear()
	_mist_wisps.clear()
	_sky_lanterns.clear()
	_floating_ofuda.clear()
	_spirit_orbs.clear()
	_dojo_banners.clear()
	_splash_rings.clear()
	_swaying_lanterns.clear()
	_pulse_waves.clear()
	_shrine_holo_pivot = null
	_fx_time = 0.0

	_world_root = Node3D.new()
	_world_root.name = "Architecture"
	add_child(_world_root)

	_props_root = Node3D.new()
	_props_root.name = "Props"
	add_child(_props_root)

	_entities_root = Node3D.new()
	_entities_root.name = "Entities"
	add_child(_entities_root)

	_creatures_root = Node3D.new()
	_creatures_root.name = "FolkloreCreatures"
	add_child(_creatures_root)

	_backdrop_root = Node3D.new()
	_backdrop_root.name = "SanctuaryBackdrop"
	add_child(_backdrop_root)

	_vfx_root = Node3D.new()
	_vfx_root.name = "SanctuaryVFX"
	add_child(_vfx_root)

	_init_materials()
	_build_corridor_bounds_and_multi_elevation_promenade()
	_build_retaining_wall_details()
	_build_six_megacity_depth_layers()
	_build_district_1_lower_lantern_market()
	_build_district_2_spirit_pond_and_grand_stairway()
	_build_district_3_upper_citadel_and_celestial_dojo()
	_build_district_4_summit_pagoda_and_sakura_skytree()
	_build_folklore_creatures()
	_build_twilight_sky_city_weather()


func _load_cloudhaven_pbr_tex(filename: String) -> Texture2D:
	if _pbr_tex_cache.has(filename):
		return _pbr_tex_cache[filename] as Texture2D
	var path := CLOUDHAVEN_TEX_DIR + filename
	if ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is Texture2D:
			_pbr_tex_cache[filename] = res as Texture2D
			return res as Texture2D
	return null


static func _get_cached_box_mesh(sz: Vector3) -> BoxMesh:
	var key := Vector3i(
		maxi(1, roundi(sz.x * 100.0)),
		maxi(1, roundi(sz.y * 100.0)),
		maxi(1, roundi(sz.z * 100.0))
	)
	if _box_mesh_cache.has(key):
		return _box_mesh_cache[key] as BoxMesh
	var bm := BoxMesh.new()
	bm.size = Vector3(float(key.x) * 0.01, float(key.y) * 0.01, float(key.z) * 0.01)
	_box_mesh_cache[key] = bm
	return bm


static func _get_cached_cyl_mesh(top_rad: float, bot_rad: float, height: float, radial_segs: int = 10) -> CylinderMesh:
	var key := "%d_%d_%d_%d" % [
		maxi(0, roundi(top_rad * 100.0)),
		maxi(0, roundi(bot_rad * 100.0)),
		maxi(1, roundi(height * 100.0)),
		radial_segs
	]
	if _cyl_mesh_cache.has(key):
		return _cyl_mesh_cache[key] as CylinderMesh
	var cm := CylinderMesh.new()
	cm.top_radius = float(maxi(0, roundi(top_rad * 100.0))) * 0.01
	cm.bottom_radius = float(maxi(0, roundi(bot_rad * 100.0))) * 0.01
	cm.height = float(maxi(1, roundi(height * 100.0))) * 0.01
	cm.radial_segments = radial_segs
	_cyl_mesh_cache[key] = cm
	return cm


func _make_pbr_stone_mat(
	tex_stem: String,
	tint: Color,
	weath_col: Color,
	moss_col: Color,
	moss_amt: float,
	tile_scale: float,
	wet: float,
	norm_depth: float,
	gold_sheen: float = 0.0
) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STONE_SHADER
	m.set_shader_parameter("albedo_tex", _load_cloudhaven_pbr_tex("%s_albedo.png" % tex_stem))
	m.set_shader_parameter("normal_tex", _load_cloudhaven_pbr_tex("%s_normal.png" % tex_stem))
	m.set_shader_parameter("rough_tex", _load_cloudhaven_pbr_tex("%s_rough.png" % tex_stem))
	m.set_shader_parameter("limestone_color", tint)
	m.set_shader_parameter("weathered_color", weath_col)
	m.set_shader_parameter("moss_color", moss_col)
	m.set_shader_parameter("moss_amount", moss_amt)
	m.set_shader_parameter("block_scale", tile_scale)
	m.set_shader_parameter("wet_sheen", wet)
	m.set_shader_parameter("normal_depth", norm_depth)
	m.set_shader_parameter("shrine_gold_sheen", gold_sheen)
	m.set_shader_parameter("rune_intensity", 0.0)
	return m


func _make_kawara_roof_mat(tint: Color, tile_scale: float, sheen_strength: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = KAWARA_ROOF_SHADER
	m.set_shader_parameter("albedo_tex", _load_cloudhaven_pbr_tex("kawara_roof_albedo.png"))
	m.set_shader_parameter("normal_tex", _load_cloudhaven_pbr_tex("kawara_roof_normal.png"))
	m.set_shader_parameter("rough_tex", _load_cloudhaven_pbr_tex("kawara_roof_rough.png"))
	m.set_shader_parameter("roof_tint", tint)
	m.set_shader_parameter("sky_sheen_color", Color("#567ec7"))
	m.set_shader_parameter("warm_rim_color", Color("#ff9c4a"))
	m.set_shader_parameter("tile_scale", tile_scale)
	m.set_shader_parameter("normal_depth", 1.45)
	m.set_shader_parameter("sky_sheen_strength", sheen_strength)
	return m


func _init_materials() -> void:
	# 1. True 3D Twilight Kyoto Basalt Ishigaki & Damp Temple Flagstone PBR Materials (normal_depth >= 1.35!)
	_stone_promenade_mat = _make_pbr_stone_mat(
		"flagstone_path", Color("#b8c2cf"), Color("#2c3c54"), Color("#1d3d24"),
		0.18, 0.30, 0.74, 1.48, 0.0
	)
	_stone_wall_mat = _make_pbr_stone_mat(
		"ishigaki_stone", Color("#98a6ba"), Color("#243248"), Color("#193822"),
		0.30, 0.28, 0.44, 1.62, 0.0
	)
	_stone_shrine_mat = _make_pbr_stone_mat(
		"flagstone_path", Color("#cfc4b2"), Color("#38475e"), Color("#204027"),
		0.14, 0.36, 0.56, 1.45, 0.42
	)
	_stone_cliff_mat = _make_pbr_stone_mat(
		"ishigaki_stone", Color("#7b8aa1"), Color("#1b273d"), Color("#163621"),
		0.52, 0.18, 0.38, 1.68, 0.0
	)

	# 2. Blue-Hour Twilight Japanese Architecture: Charred Shou Sugi Ban Cedar, Aged Shikkui Plaster,
	#    Glossy Cinnabar Vermilion Lacquer, Rich Amber Glowing Shoji & Deep Indigo-Charcoal Kawara Roofs!
	_cedar_dark_mat = _make_wood_shoji_mat(0, Color("#2b1c15"), Color("#140d0a"), Color.BLACK, 0.0, 1.20, 0.32, 0.05)
	_cedar_warm_mat = _make_wood_shoji_mat(0, Color("#633b24"), Color("#331d12"), Color.BLACK, 0.0, 1.28, 0.24, 0.04)
	_vermilion_mat = _make_wood_shoji_mat(4, Color("#cc2b20"), Color("#6b100d"), Color.BLACK, 0.0, 1.15, 0.16, 0.02)
	_shoji_warm_mat = _make_wood_shoji_mat(1, Color("#e8b878"), Color("#24150e"), Color("#f08d32"), 0.68, 1.05, 0.14, 0.0)
	_shoji_amber_mat = _make_wood_shoji_mat(1, Color("#e0a664"), Color("#1e110a"), Color("#e87620"), 0.86, 1.18, 0.14, 0.0)

	_kawara_roof_mat = _make_kawara_roof_mat(Color("#cad8f0"), 0.42, 0.34)
	_kawara_shrine_mat = _make_kawara_roof_mat(Color("#b4c8e8"), 0.48, 0.38)

	_shikkui_plaster_mat = _make_wood_shoji_mat(3, Color("#b8ae9e"), Color("#241610"), Color.BLACK, 0.0, 1.0, 0.24, 0.0)
	_shikkui_plaster_mat.set_shader_parameter("use_plaster_textures", true)
	_shikkui_plaster_mat.set_shader_parameter("plaster_albedo_tex", _load_cloudhaven_pbr_tex("machiya_plaster_wood_albedo.png"))
	_shikkui_plaster_mat.set_shader_parameter("plaster_normal_tex", _load_cloudhaven_pbr_tex("machiya_plaster_wood_normal.png"))
	_shikkui_plaster_mat.set_shader_parameter("plaster_rough_tex", _load_cloudhaven_pbr_tex("machiya_plaster_wood_rough.png"))

	# 3. True 3D Reflective Deep Teal-Indigo Twilight Water (#0a2838 -> #195c6e) & Cascading Waterfalls!
	_canal_water_mat = ShaderMaterial.new()
	_canal_water_mat.shader = ANIME_WATER_SHADER
	_canal_water_mat.set_shader_parameter("shallow_color", Color("#195c6e"))
	_canal_water_mat.set_shader_parameter("deep_color", Color("#0a2838"))
	_canal_water_mat.set_shader_parameter("caustic_color", Color(0.28, 0.74, 0.78, 1.0))
	_canal_water_mat.set_shader_parameter("sky_reflect_tint", Color(0.18, 0.34, 0.58, 1.0))
	_canal_water_mat.set_shader_parameter("sun_glint_color", Color(1.0, 0.74, 0.40, 1.0))
	_canal_water_mat.set_shader_parameter("lantern_reflect_color", Color(1.0, 0.50, 0.20, 1.0))
	_canal_water_mat.set_shader_parameter("flow_dir", Vector2(0.04, 0.38))
	_canal_water_mat.set_shader_parameter("ripple_scale", 1.95)
	_canal_water_mat.set_shader_parameter("ripple_strength", 0.28)
	_canal_water_mat.set_shader_parameter("caustic_intensity", 0.40)
	_canal_water_mat.set_shader_parameter("foam_edge_width", 0.085)
	_canal_water_mat.set_shader_parameter("petal_amount", 0.72)
	_canal_water_mat.set_shader_parameter("koi_amount", 0.78)
	_canal_water_mat.set_shader_parameter("is_waterfall", 0.0)

	_waterfall_mat = ShaderMaterial.new()
	_waterfall_mat.shader = ANIME_WATER_SHADER
	_waterfall_mat.set_shader_parameter("shallow_color", Color("#1a6375"))
	_waterfall_mat.set_shader_parameter("deep_color", Color("#0b2c3d"))
	_waterfall_mat.set_shader_parameter("foam_color", Color(0.84, 0.92, 0.96, 0.94))
	_waterfall_mat.set_shader_parameter("sky_reflect_tint", Color(0.32, 0.54, 0.78, 1.0))
	_waterfall_mat.set_shader_parameter("lantern_reflect_color", Color(1.0, 0.68, 0.38, 1.0))
	_waterfall_mat.set_shader_parameter("is_waterfall", 1.0)
	_waterfall_mat.set_shader_parameter("ripple_scale", 1.85)
	_waterfall_mat.set_shader_parameter("ripple_strength", 0.34)
	_waterfall_mat.set_shader_parameter("caustic_intensity", 0.32)
	_waterfall_mat.set_shader_parameter("foam_edge_width", 0.14)
	_waterfall_mat.set_shader_parameter("petal_amount", 0.0)
	_waterfall_mat.set_shader_parameter("koi_amount", 0.0)

	_pond_water_mat = ShaderMaterial.new()
	_pond_water_mat.shader = ANIME_WATER_SHADER
	_pond_water_mat.set_shader_parameter("shallow_color", Color("#165466"))
	_pond_water_mat.set_shader_parameter("deep_color", Color("#082230"))
	_pond_water_mat.set_shader_parameter("caustic_color", Color(0.28, 0.72, 0.76, 1.0))
	_pond_water_mat.set_shader_parameter("sky_reflect_tint", Color(0.20, 0.36, 0.60, 1.0))
	_pond_water_mat.set_shader_parameter("sun_glint_color", Color(1.0, 0.74, 0.42, 1.0))
	_pond_water_mat.set_shader_parameter("lantern_reflect_color", Color(1.0, 0.56, 0.24, 1.0))
	_pond_water_mat.set_shader_parameter("flow_dir", Vector2(0.03, 0.02))
	_pond_water_mat.set_shader_parameter("ripple_scale", 1.55)
	_pond_water_mat.set_shader_parameter("ripple_strength", 0.22)
	_pond_water_mat.set_shader_parameter("caustic_intensity", 0.36)
	_pond_water_mat.set_shader_parameter("foam_edge_width", 0.060)
	_pond_water_mat.set_shader_parameter("petal_amount", 0.85)
	_pond_water_mat.set_shader_parameter("koi_amount", 0.88)
	_pond_water_mat.set_shader_parameter("is_waterfall", 0.0)

	# 4. Blue-Hour Twilight Sea of Clouds (deep indigo troughs + warm peach-amber crests, strictly below Y = -8.0!)
	_cloud_sea_top_mat = _make_cloud_sea_mat(Color("#db8d60"), Color("#424d78"), Color("#111b36"), 0.14, 0.036, 1.6, 0.94, 0.10)
	_cloud_sea_mid_mat = _make_cloud_sea_mat(Color("#c47c58"), Color("#313d66"), Color("#0c152c"), 0.09, 0.028, 2.0, 0.96, 0.09)
	_cloud_sea_deep_mat = _make_cloud_sea_mat(Color("#9e6450"), Color("#222d52"), Color("#080f22"), 0.05, 0.021, 2.4, 0.98, 0.08)

	# 5. Gnarled Dark Sakura Bark Material
	var bark_noise := FastNoiseLite.new()
	bark_noise.seed = 8191
	bark_noise.frequency = 0.095
	bark_noise.fractal_octaves = 4
	var bark_grad := Gradient.new()
	bark_grad.colors = PackedColorArray([Color("#2b1c18"), Color("#452e26"), Color("#614338")])
	bark_grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var bark_tex := NoiseTexture2D.new()
	bark_tex.width = 128
	bark_tex.height = 256
	bark_tex.seamless = true
	bark_tex.noise = bark_noise
	bark_tex.color_ramp = bark_grad
	var bark_norm := NoiseTexture2D.new()
	bark_norm.width = 128
	bark_norm.height = 256
	bark_norm.seamless = true
	bark_norm.as_normal_map = true
	bark_norm.bump_strength = 6.8
	bark_norm.noise = bark_noise

	_bark_mat = StandardMaterial3D.new()
	_bark_mat.albedo_texture = bark_tex
	_bark_mat.normal_enabled = true
	_bark_mat.normal_texture = bark_norm
	_bark_mat.normal_scale = 0.88
	_bark_mat.uv1_triplanar = true
	_bark_mat.uv1_scale = Vector3(0.45, 0.22, 0.45)
	_bark_mat.roughness = 0.90
	_bark_mat.metallic = 0.0

	# 6. Accent Metal, Brass & Vibrant Glowing Paper Lantern Materials
	_gold_brass_mat = StandardMaterial3D.new()
	_gold_brass_mat.albedo_color = Color("#e8b84b")
	_gold_brass_mat.roughness = 0.24
	_gold_brass_mat.metallic = 0.82

	_gold_ring_mat = StandardMaterial3D.new()
	_gold_ring_mat.albedo_color = Color("#e8b84b")
	_gold_ring_mat.emission_enabled = true
	_gold_ring_mat.emission = Color("#ffd15c")
	_gold_ring_mat.emission_energy_multiplier = 0.72
	_gold_ring_mat.roughness = 0.22
	_gold_ring_mat.metallic = 0.72

	_dark_iron_mat = StandardMaterial3D.new()
	_dark_iron_mat.albedo_color = Color("#242936")
	_dark_iron_mat.roughness = 0.42
	_dark_iron_mat.metallic = 0.68

	_sap_gold_mat = _make_emissive_mat(Color("#ffe082"), Color("#ffb538"), 1.65)
	_lantern_red_mat = _make_emissive_mat(Color("#e83828"), Color("#ff5028"), 2.35)
	_lantern_cream_mat = _make_emissive_mat(Color("#ffe8b8"), Color("#ffb84d"), 2.15)
	_lantern_stone_glow_mat = _make_emissive_mat(Color("#ffdf94"), Color("#ffad3b"), 2.05)
	_brazier_ember_mat = _make_emissive_mat(Color("#ff6528"), Color("#ff4618"), 2.65)

	_crystal_orb_mat = StandardMaterial3D.new()
	_crystal_orb_mat.albedo_color = Color("#2ed8cc")
	_crystal_orb_mat.emission_enabled = true
	_crystal_orb_mat.emission = Color("#5cf5ea")
	_crystal_orb_mat.emission_energy_multiplier = 1.00
	_crystal_orb_mat.roughness = 0.14
	_crystal_orb_mat.metallic = 0.26

	# 7. Painterly Alpha-Cutout Sakura, Maple, Pine & Wisteria Foliage Card Materials
	_sakura_card_mats.clear()
	for i in range(3):
		_sakura_card_mats.append(_make_painted_foliage_card_mat("sakura_cluster_%d.png" % i, Color("#fff0f5"), 0.085, 0.56, 0.04))

	_maple_card_mats.clear()
	for i in range(2):
		_maple_card_mats.append(_make_painted_foliage_card_mat("maple_cluster_%d.png" % i, Color("#ffe2a8"), 0.075, 0.48, 0.04))

	_pine_card_mat = _make_painted_foliage_card_mat("pine_bough_0.png", Color("#d6f0b0"), 0.055, 0.34, 0.02)

	_wisteria_mats.clear()
	for i in range(2):
		_wisteria_mats.append(_make_painted_foliage_card_mat("wisteria_garland_%d.png" % i, Color("#fff2cc"), 0.11, 0.62, 0.06))

	# 8. Blue-Hour Twilight Cumulus Cloud-Tower Materials (strictly Layer 6 Z = -134..-165!)
	_cloud_bank_mats.clear()
	for i in range(3):
		var cm := StandardMaterial3D.new()
		cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cm.cull_mode = BaseMaterial3D.CULL_DISABLED
		cm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		cm.albedo_texture = PixelArtFactory.get_cloudhaven_texture("cloud_bank_%d.png" % i)
		cm.albedo_color = Color(0.95, 0.88, 0.92, 0.86)
		_cloud_bank_mats.append(cm)

	_mist_wisp_mat = StandardMaterial3D.new()
	_mist_wisp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mist_wisp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mist_wisp_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mist_wisp_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mist_wisp_mat.albedo_texture = PixelArtFactory.get_cloudhaven_texture("cloud_bank_1.png")
	_mist_wisp_mat.albedo_color = Color(0.54, 0.62, 0.85, 0.16)

	# 9. Cloth Noren Shop Curtains, Fluttering Dojo Silk Banners & Glowing Ofuda Talismans
	_noren_mats.clear()
	for kind in ["ramen", "tea", "masks", "bathhouse"]:
		var nm := StandardMaterial3D.new()
		nm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		nm.alpha_scissor_threshold = 0.45
		nm.cull_mode = BaseMaterial3D.CULL_DISABLED
		nm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		nm.albedo_texture = PixelArtFactory.get_cloudhaven_texture("noren_%s.png" % kind)
		nm.roughness = 0.85
		_noren_mats[kind] = nm

	_dojo_banner_mats.clear()
	for bi in range(2):
		var bm := StandardMaterial3D.new()
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		bm.alpha_scissor_threshold = 0.45
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		bm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		bm.albedo_texture = PixelArtFactory.get_cloudhaven_texture("dojo_banner_%d.png" % bi)
		bm.roughness = 0.74
		_dojo_banner_mats.append(bm)

	_ofuda_mat = StandardMaterial3D.new()
	_ofuda_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_ofuda_mat.alpha_scissor_threshold = 0.45
	_ofuda_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ofuda_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_ofuda_mat.albedo_texture = PixelArtFactory.get_cloudhaven_texture("ofuda_talisman.png")
	_ofuda_mat.emission_enabled = true
	_ofuda_mat.emission = Color("#ffe094")
	_ofuda_mat.emission_energy_multiplier = 0.68
	_ofuda_mat.roughness = 0.72

	# 10. Ground Mossy Grass & Blossom Tuft Cards
	_tuft_mats.clear()
	var tuft_palettes := [
		[Color("#1b4a29"), Color("#4b9948"), Color("#ebd073"), 0.28],
		[Color("#214f29"), Color("#5ea652"), Color("#f7a6c2"), 0.55],
		[Color("#264726"), Color("#6ca34e"), Color("#fad578"), 0.42],
		[Color("#18453b"), Color("#3da68b"), Color("#fab5cc"), 0.45],
	]
	for ti in range(tuft_palettes.size()):
		var tp: Array = tuft_palettes[ti]
		var tm := ShaderMaterial.new()
		tm.shader = FOLIAGE_SHADER
		tm.set_shader_parameter("use_texture", true)
		tm.set_shader_parameter("preserve_painted_colors", false)
		tm.set_shader_parameter("foliage_tex", PixelArtFactory.get_outskirts_grass_texture(ti))
		tm.set_shader_parameter("base_color", tp[0] as Color)
		tm.set_shader_parameter("tip_color", tp[1] as Color)
		tm.set_shader_parameter("blossom_tint", tp[2] as Color)
		tm.set_shader_parameter("blossom_amount", float(tp[3]))
		tm.set_shader_parameter("sway_amount", 0.085)
		tm.set_shader_parameter("translucency", 0.45)
		_tuft_mats.append(tm)


func _make_wood_shoji_mat(
	mode: int, p_col: Color, s_col: Color, glow_col: Color, glow_energy: float,
	pat_scale: float, weath: float, moss: float
) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = WOOD_SHOJI_SHADER
	m.set_shader_parameter("surface_mode", mode)
	m.set_shader_parameter("primary_color", p_col)
	m.set_shader_parameter("secondary_color", s_col)
	m.set_shader_parameter("shoji_glow_color", glow_col)
	m.set_shader_parameter("shoji_glow_energy", glow_energy)
	m.set_shader_parameter("pattern_scale", pat_scale)
	m.set_shader_parameter("weathering", weath)
	m.set_shader_parameter("moss_amount", moss)
	return m


func _make_cloud_sea_mat(
	sun_c: Color, peach_c: Color, shad_c: Color, speed: float,
	scale_f: float, billow_h: float, opac: float, edge_s: float
) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CLOUD_SEA_SHADER
	m.set_shader_parameter("cloud_sun_color", sun_c)
	m.set_shader_parameter("cloud_peach_color", peach_c)
	m.set_shader_parameter("cloud_shadow_color", shad_c)
	m.set_shader_parameter("drift_speed", speed)
	m.set_shader_parameter("cloud_scale", scale_f)
	m.set_shader_parameter("billow_height", billow_h)
	m.set_shader_parameter("base_opacity", opac)
	m.set_shader_parameter("edge_softness", edge_s)
	return m


func _make_painted_foliage_card_mat(
	tex_name: String, rim_tint: Color, sway: float, trans: float, warm_emit: float
) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FOLIAGE_SHADER
	m.set_shader_parameter("use_texture", true)
	m.set_shader_parameter("preserve_painted_colors", true)
	m.set_shader_parameter("foliage_tex", PixelArtFactory.get_cloudhaven_texture(tex_name))
	m.set_shader_parameter("alpha_cut", 0.42)
	m.set_shader_parameter("blossom_tint", rim_tint)
	m.set_shader_parameter("sway_amount", sway)
	m.set_shader_parameter("translucency", trans)
	m.set_shader_parameter("warm_emissive", warm_emit)
	return m


# ==============================================================================
# PART 2: 375m MULTI-ELEVATION PROMENADE & CLIMBABLE GRAND STAIRWAYS
# ==============================================================================
func _build_corridor_bounds_and_multi_elevation_promenade() -> void:
	# Playable 3D corridor bounds (invisible Z-planes on layer 32 so SpringArm3D ignores them!)
	var bounds := StaticBody3D.new()
	bounds.name = "DepthBounds"
	bounds.collision_layer = 32
	bounds.collision_mask = 0
	_world_root.add_child(bounds)
	_add_collider_box(bounds, Vector3(382.0, 44.0, 0.4), Vector3(173.5, 14.0, -2.12))
	_add_collider_box(bounds, Vector3(382.0, 44.0, 0.4), Vector3(173.5, 14.0, 3.25))

	var x_bounds := StaticBody3D.new()
	x_bounds.name = "EdenEndBounds"
	x_bounds.collision_layer = 1
	x_bounds.collision_mask = 0
	_world_root.add_child(x_bounds)
	_add_collider_box(x_bounds, Vector3(1.2, 44.0, 10.0), Vector3(WORLD_MIN_X - 0.6, 14.0, 0.5))
	_add_collider_box(x_bounds, Vector3(1.2, 44.0, 10.0), Vector3(WORLD_MAX_X + 0.6, 14.0, 0.5))

	# 1. LOWER PROMENADE (Y = 0.0): X = -26..+17.5 (West) & X = +26.5..+168.4 (East)
	_create_solid_block("SkyPromenadeLowerWest", Vector3(43.5, 1.2, 6.3), Vector3(-4.25, -0.6, 0.70), _stone_promenade_mat)
	_create_solid_block("SkyPromenadeLowerEast", Vector3(141.9, 1.2, 6.3), Vector3(97.45, -0.6, 0.70), _stone_promenade_mat)
	var canal_bed_mat := StandardMaterial3D.new()
	canal_bed_mat.albedo_color = Color("#071c26")
	canal_bed_mat.roughness = 0.85
	_create_solid_block("CanalRiverbed", Vector3(11.6, 0.8, 22.0), Vector3(22.0, -0.95, -5.8), canal_bed_mat)

	# Heavy Ishigaki masonry retaining walls dropping cleanly into the sunlit Sea of Clouds
	_create_visual_box("TerraceRetainingLowerW", Vector3(43.5, 6.8, 6.6), Vector3(-4.25, -4.6, 0.70), _stone_wall_mat, _backdrop_root)
	_create_visual_box("TerraceRetainingLowerE", Vector3(144.0, 6.8, 6.6), Vector3(98.0, -4.6, 0.70), _stone_wall_mat, _backdrop_root)
	_create_visual_box("SouthCorniceLowerW", Vector3(43.5, 0.34, 0.42), Vector3(-4.25, -0.17, 3.92), _stone_shrine_mat)
	_create_visual_box("SouthCorniceLowerE", Vector3(142.0, 0.34, 0.42), Vector3(97.5, -0.17, 3.92), _stone_shrine_mat)

	# Raised town shopfront terraces & cedar verandas strictly within Layer 1 (Z = -2.4..-9.4)
	_create_visual_box("TownTerraceWest", Vector3(43.5, 1.4, 7.2), Vector3(-4.25, -0.65, -6.0), _stone_wall_mat, _backdrop_root)
	_create_visual_box("TownTerraceMarket", Vector3(90.0, 1.4, 7.2), Vector3(71.5, -0.65, -6.0), _stone_wall_mat, _backdrop_root)
	_create_visual_box("TownVerandaWest", Vector3(42.0, 0.10, 1.65), Vector3(-4.0, 0.03, -3.15), _cedar_warm_mat)
	_create_visual_box("TownVerandaMarket", Vector3(88.0, 0.10, 1.65), Vector3(70.5, 0.03, -3.15), _cedar_warm_mat)
	_create_visual_box("SpiritPondFarTerrace", Vector3(54.0, 1.4, 2.6), Vector3(141.0, -0.58, -13.3), _stone_cliff_mat, _backdrop_root)

	# 2. UPPER CLOUD-CITADEL PROMENADE & DOJO COURTYARD (Y = +4.5): X = +195.6..+292.4
	_create_solid_block("SkyPromenadeUpper", Vector3(96.8, 1.2, 6.5), Vector3(244.0, UPPER_Y - 0.6, 0.70), _stone_promenade_mat)
	_create_visual_box("TerraceRetainingUpper", Vector3(98.0, 12.2, 6.8), Vector3(244.0, UPPER_Y - 7.3, 0.70), _stone_wall_mat, _backdrop_root)
	_create_visual_box("SouthCorniceUpper", Vector3(96.8, 0.38, 0.46), Vector3(244.0, UPPER_Y - 0.19, 3.98), _stone_shrine_mat)
	# Elevated Upper Terrace backdrop plateau strictly within Layer 1 (Z = -2.4..-9.4)
	_create_visual_box("UpperCitadelTerrace", Vector3(99.0, 11.2, 7.2), Vector3(244.5, UPPER_Y - 5.65, -6.0), _stone_wall_mat, _backdrop_root)
	_create_visual_box("UpperVerandaDeck", Vector3(94.0, 0.12, 1.85), Vector3(243.5, UPPER_Y + 0.03, -3.25), _cedar_warm_mat)

	# 3. SUMMIT SKY-TREE & 7-TIER PAGODA TERRACE (Y = +6.5): X = +307.6..+366.0
	_create_solid_block("SkyPromenadeSummit", Vector3(58.4, 1.2, 7.2), Vector3(336.8, SUMMIT_Y - 0.6, 0.60), _stone_promenade_mat)
	_create_visual_box("TerraceRetainingSummit", Vector3(60.0, 14.5, 7.6), Vector3(337.0, SUMMIT_Y - 8.4, 0.60), _stone_wall_mat, _backdrop_root)
	_create_visual_box("SouthCorniceSummit", Vector3(58.4, 0.40, 0.48), Vector3(336.8, SUMMIT_Y - 0.20, 4.22), _stone_shrine_mat)
	_create_visual_box("SummitSanctuaryPlateau", Vector3(62.0, 14.0, 7.8), Vector3(338.0, SUMMIT_Y - 7.1, -6.4), _stone_wall_mat, _backdrop_root)

	# 4. GRAND CLIMBABLE STAIRWAYS (Smooth inclined ramp colliders + crisp stone treads & vermilion rails!)
	_build_climbable_grand_stairway("GrandStairway_LowerToUpper", 168.0, 196.0, 0.0, UPPER_Y, 24, true)
	_build_climbable_grand_stairway("GrandStairway_UpperToSummit", 292.0, 308.0, UPPER_Y, SUMMIT_Y, 12, false)

	# 5. Inlaid carved flagstone runner tiles along Lower, Upper & Summit promenades
	_build_flagstone_runner(-13.0, 166.0, 0.0, true)
	_build_flagstone_runner(197.5, 290.5, UPPER_Y, false)
	_build_flagstone_runner(309.5, 359.0, SUMMIT_Y, false)

	# 6. Low Carved Stone & Vermilion Balustrades framing the Sky-Edge (low so NEVER occludes Player3D!)
	_build_sky_balustrade_run(-18.0, 16.5, 0.0, 3.62, true)
	_build_sky_balustrade_run(27.5, 167.8, 0.0, 3.62, true)
	_build_sky_balustrade_run(196.2, 291.8, UPPER_Y, 3.68, true)
	_build_sky_balustrade_run(308.2, 364.0, SUMMIT_Y, 3.88, true)

	# Back-edge balustrades along open overlooks & Spirit Pond
	_build_sky_balustrade_run(-18.0, -9.2, 0.0, -2.36, false)
	_build_sky_balustrade_run(14.0, 16.6, 0.0, -2.36, false)
	_build_sky_balustrade_run(27.4, 30.2, 0.0, -2.36, false)
	_build_sky_balustrade_run(115.0, 167.5, 0.0, -2.36, false)
	_build_sky_balustrade_run(196.5, 224.0, UPPER_Y, -2.36, false)
	_build_sky_balustrade_run(284.0, 291.5, UPPER_Y, -2.36, false)
	_build_sky_balustrade_run(308.5, 326.0, SUMMIT_Y, -2.42, false)


func _build_retaining_wall_details() -> void:
	## Visual Rescue Overhaul 1 (Part 2): Breaks up the long foreground Ishigaki retaining walls
	## strictly BELOW walkway elevation (Y <= -0.15) with protruding stone buttress piers, recessed
	## mossy drainage arches, hanging ivy/wisteria vines, iron wall-lantern brackets with swaying
	## glowing lanterns + warm OmniLights, carved shrine reliefs, moss ledges & wooden dock ladders!
	var detail_root := Node3D.new()
	detail_root.name = "RetainingWallArchitecturalDetail"
	_backdrop_root.add_child(detail_root)

	var cavity_mat := StandardMaterial3D.new()
	cavity_mat.albedo_color = Color("#070c14")
	cavity_mat.roughness = 0.96
	var moss_ledge_mat := StandardMaterial3D.new()
	moss_ledge_mat.albedo_color = Color("#1d3b23")
	moss_ledge_mat.roughness = 0.88
	var relief_mat := _stone_shrine_mat

	# [x_start, x_end, y_top, wall_front_z, wall_depth_h]
	var runs := [
		[-14.0, 15.0, 0.0, 4.02, 6.2],
		[29.0, 165.0, 0.0, 4.02, 6.2],
		[198.0, 290.0, UPPER_Y, 4.10, 9.6],
		[310.0, 361.0, SUMMIT_Y, 4.40, 11.0],
	]

	var pier_idx := 0
	for run in runs:
		var x0: float = float(run[0])
		var x1: float = float(run[1])
		var y_top: float = float(run[2])
		var fz: float = float(run[3])
		var wh: float = float(run[4])

		var x := x0 + 2.5
		while x <= x1 - 2.0:
			# 1. Protruding beveled stone buttress pier with iron tie-bands & mossy capstone
			var pier_h := wh * 0.92
			var pier := _create_visual_box(
				"WallButtress_%d" % pier_idx,
				Vector3(1.18, pier_h, 0.52),
				Vector3(x, y_top - pier_h * 0.5 - 0.18, fz + 0.16),
				_stone_wall_mat, detail_root
			)
			pier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_create_visual_box(
				"ButtressCap_%d" % pier_idx,
				Vector3(1.36, 0.24, 0.66),
				Vector3(x, y_top - 0.28, fz + 0.22),
				_stone_shrine_mat, detail_root
			)
			_create_visual_box(
				"ButtressBand_%d" % pier_idx,
				Vector3(1.24, 0.12, 0.58),
				Vector3(x, y_top - 1.55, fz + 0.18),
				_dark_iron_mat, detail_root
			)
			# Moss ledge clinging to every other buttress shoulder
			if pier_idx % 2 == 0:
				_create_visual_box(
					"ButtressMoss_%d" % pier_idx,
					Vector3(1.42, 0.18, 0.42),
					Vector3(x, y_top - 0.42, fz + 0.36),
					moss_ledge_mat, detail_root
				)

			# 2. Wrought-iron lantern bracket + swaying glowing paper lantern bathing the stone in warm gold!
			if pier_idx % 2 == 0:
				var by := y_top - 0.72
				_create_visual_box("IronBracket_%d" % pier_idx, Vector3(0.08, 0.08, 0.56), Vector3(x, by, fz + 0.44), _dark_iron_mat, detail_root)
				_create_visual_box("IronBrace_%d" % pier_idx, Vector3(0.06, 0.42, 0.06), Vector3(x, by - 0.20, fz + 0.32), _dark_iron_mat, detail_root)
				var l_piv := Node3D.new()
				l_piv.name = "WallLanternPivot_%d" % pier_idx
				l_piv.position = Vector3(x, by - 0.06, fz + 0.68)
				detail_root.add_child(l_piv)
				_spawn_hanging_chochin(l_piv, Vector3(0.0, -0.32, 0.0), (pier_idx % 4 == 0))
				_swaying_lanterns.append({"node": l_piv, "phase": float(pier_idx) * 0.95})
				if pier_idx % 4 == 0:
					var wl := OmniLight3D.new()
					wl.light_color = Color("#ff9c42") if (pier_idx % 8 == 0) else Color("#ffbe5e")
					wl.light_energy = 1.45
					wl.omni_range = 8.5
					wl.light_volumetric_fog_energy = 0.22
					wl.shadow_enabled = false
					wl.position = Vector3(x, by - 0.42, fz + 1.05)
					detail_root.add_child(wl)

			# 3. Between buttress bays: recessed mossy drainage arch OR carved stone relief OR wooden dock ladder
			var bay_x := x + 4.8
			if bay_x <= x1 - 2.6:
				var bay_kind := pier_idx % 3
				if bay_kind == 0:
					# Recessed mossy stone drainage arch with dark cavity & damp moss sill
					_create_visual_box("DrainCavity_%d" % pier_idx, Vector3(1.65, 1.85, 0.24), Vector3(bay_x, y_top - 2.35, fz + 0.02), cavity_mat, detail_root)
					_create_visual_box("DrainLintel_%d" % pier_idx, Vector3(2.15, 0.34, 0.42), Vector3(bay_x, y_top - 1.32, fz + 0.14), _stone_shrine_mat, detail_root)
					_create_visual_box("DrainSill_%d" % pier_idx, Vector3(2.05, 0.26, 0.48), Vector3(bay_x, y_top - 3.32, fz + 0.18), _stone_shrine_mat, detail_root)
					_create_visual_box("DrainMoss_%d" % pier_idx, Vector3(1.90, 0.18, 0.32), Vector3(bay_x, y_top - 3.16, fz + 0.30), moss_ledge_mat, detail_root)
					for side_s in [-0.94, 0.94]:
						_create_visual_box("DrainJamb_%d_%d" % [pier_idx, int(side_s * 10)], Vector3(0.30, 1.85, 0.36), Vector3(bay_x + side_s, y_top - 2.35, fz + 0.12), _stone_wall_mat, detail_root)
				elif bay_kind == 1:
					# Carved Kyoto stone relief medallion + cantilevered stone shelf
					_create_visual_box("ReliefFrame_%d" % pier_idx, Vector3(2.40, 1.15, 0.24), Vector3(bay_x, y_top - 1.55, fz + 0.08), relief_mat, detail_root)
					_create_visual_box("ReliefInner_%d" % pier_idx, Vector3(1.95, 0.72, 0.16), Vector3(bay_x, y_top - 1.55, fz + 0.16), _stone_wall_mat, detail_root)
					_create_tapered_cyl("ReliefCrest_%d" % pier_idx, 0.26, 0.26, 0.14, Vector3(bay_x, y_top - 1.55, fz + 0.22), Vector3(90.0, 0.0, 0.0), _gold_brass_mat, detail_root)
					_create_visual_box("MossLedge_%d" % pier_idx, Vector3(2.75, 0.22, 0.45), Vector3(bay_x, y_top - 2.30, fz + 0.18), _stone_shrine_mat, detail_root)
				else:
					# Weathered wooden dock / maintenance ladder bolted to the Ishigaki retaining wall!
					var lad_h := minf(4.2, wh - 0.8)
					var lad_y := y_top - lad_h * 0.5 - 0.35
					for rx in [-0.34, 0.34]:
						_create_visual_box("DockLadRail_%d_%d" % [pier_idx, int(rx * 10)], Vector3(0.09, lad_h, 0.10), Vector3(bay_x + rx, lad_y, fz + 0.22), _cedar_warm_mat, detail_root)
					var rung_n := int(lad_h / 0.55)
					for ri in range(rung_n):
						var ry := y_top - 0.65 - float(ri) * 0.55
						_create_visual_box("DockLadRung_%d_%d" % [pier_idx, ri], Vector3(0.72, 0.07, 0.08), Vector3(bay_x, ry, fz + 0.24), _cedar_dark_mat, detail_root)

				# Hanging dark emerald ivy vines cascading naturally over the stone cornice
				if pier_idx % 2 == 1:
					var vine := MeshInstance3D.new()
					vine.name = "WallVine_%d" % pier_idx
					var vq := QuadMesh.new()
					vq.size = Vector2(1.45 + float(pier_idx % 3) * 0.30, 1.85 + float(pier_idx % 2) * 0.55)
					vine.mesh = vq
					vine.material_override = _pine_card_mat
					vine.position = Vector3(bay_x + 1.45, y_top - vq.size.y * 0.42 - 0.18, fz + 0.30)
					vine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					detail_root.add_child(vine)

			x += 9.6
			pier_idx += 1


func _build_climbable_grand_stairway(
	sname: String,
	x_start: float,
	x_end: float,
	y_start: float,
	y_end: float,
	step_count: int,
	is_grand_first: bool
) -> void:
	## Walkable carved granite & vermilion Grand Stairway inspired by Hyakudan Kaidan!
	## Uses a single continuous smooth inclined ramp collider (angle <= 9.2 deg — zero step snags!)
	## beneath crisp carved stone steps, glowing Toro lanterns, ascending balustrades & overhead Torii arches.
	var st_root := Node3D.new()
	st_root.name = sname
	_world_root.add_child(st_root)

	var dx := x_end - x_start
	var dy := y_end - y_start
	var slope_rad := atan2(dy, dx)
	var slope_deg := rad_to_deg(slope_rad)
	var ramp_len := sqrt(dx * dx + dy * dy) + 0.55
	var ramp_thick := 0.65
	var mid_x := (x_start + x_end) * 0.5
	var mid_y := (y_start + y_end) * 0.5

	# Continuous smooth inclined ramp collider (top surface sits strictly on line (x_start,y_start)->(x_end,y_end))
	var ramp_body := StaticBody3D.new()
	ramp_body.name = sname + "_WalkableRamp"
	ramp_body.collision_layer = 1
	ramp_body.collision_mask = 0
	ramp_body.position = Vector3(
		mid_x + sin(slope_rad) * (ramp_thick * 0.5),
		mid_y - cos(slope_rad) * (ramp_thick * 0.5),
		0.45
	)
	ramp_body.rotation_degrees = Vector3(0.0, 0.0, slope_deg)
	st_root.add_child(ramp_body)
	_add_collider_box(ramp_body, Vector3(ramp_len, ramp_thick, 6.2), Vector3.ZERO)

	# Continuous stone ramp spine & stepped Ishigaki cliff masonry underneath
	var spine := _create_visual_box("StairSpine", Vector3(ramp_len, 0.42, 6.2), Vector3(0.0, 0.08, 0.0), _stone_promenade_mat, ramp_body)
	spine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	# Ascending front (low 0.48m) & back (0.82m) vermilion stairway handrails
	var f_rail := _create_visual_box("StairFrontRail", Vector3(ramp_len, 0.09, 0.14), Vector3(0.0, 0.80, 3.12), _vermilion_mat, ramp_body)
	f_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b_rail := _create_visual_box("StairBackRail", Vector3(ramp_len, 0.11, 0.16), Vector3(0.0, 1.12, -2.84), _vermilion_mat, ramp_body)
	b_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Crisp visual stone treads & solid Ishigaki masonry piers stepping up cleanly
	var step_w := dx / float(step_count)
	var step_h := dy / float(step_count)
	for i in range(step_count):
		var sx := x_start + (float(i) + 0.5) * step_w
		var top_y := y_start + float(i + 1) * step_h
		var tread_h := top_y + 4.8
		var tread := _create_visual_box(
			"StepTread_%d" % i,
			Vector3(step_w + 0.08, 0.18, 6.1),
			Vector3(sx, top_y - 0.09, 0.55),
			_stone_shrine_mat if (i % 4 == 0) else _stone_promenade_mat,
			st_root
		)
		tread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i % 2 == 0:
			_create_visual_box(
				"StepFoundation_%d" % i,
				Vector3(step_w * 2.1, tread_h, 6.4),
				Vector3(sx + step_w * 0.5, top_y - tread_h * 0.5 - 0.12, 0.55),
				_stone_wall_mat,
				_backdrop_root
			)
		# Vermilion balustrade posts + glowing stone Toro lanterns lining the ascent!
		if i % 4 == 1:
			_create_visual_box("StairPostF_%d" % i, Vector3(0.14, 0.62, 0.14), Vector3(sx, top_y + 0.30, 3.56), _vermilion_mat, st_root)
			_create_visual_box("StairPostB_%d" % i, Vector3(0.16, 0.96, 0.16), Vector3(sx, top_y + 0.46, -2.40), _vermilion_mat, st_root)
			_spawn_toro_lantern(Vector3(sx, top_y, -2.55))

	# Overhead ascending Vermilion Torii Arches spanning right over the Grand Stairway!
	var torii_fracs: Array = [0.14, 0.40, 0.66, 0.90] if is_grand_first else [0.28, 0.78]
	for ti in range(torii_fracs.size()):
		var ft: float = float(torii_fracs[ti])
		var tx := lerpf(x_start, x_end, ft)
		var ty := lerpf(y_start, y_end, ft)
		# Pillars sit at Z = -2.85 and Z = +2.65 (span 5.5m) — completely unobstructed walkable lane!
		_spawn_torii_gate("%s_AscentTorii_%d" % [sname, ti], Vector3(tx, ty, -0.10), 5.5, 5.2, true, 90.0)


func _build_flagstone_runner(x_start: float, x_end: float, y_lvl: float, skip_bridge: bool) -> void:
	var fx := x_start
	var fidx := 0
	while fx <= x_end:
		if not (skip_bridge and fx > 16.0 and fx < 28.0):
			var tile := _create_visual_box(
				"PromenadeFlag_%d_%d" % [int(y_lvl * 10), fidx],
				Vector3(2.15, 0.04, 1.68),
				Vector3(fx, y_lvl + 0.015, -0.35),
				_stone_shrine_mat if (fidx % 4 == 0) else _stone_promenade_mat
			)
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx += 2.35
		fidx += 1


func _build_sky_balustrade_run(x_start: float, x_end: float, y_lvl: float, z_pos: float, is_foreground: bool) -> void:
	var length := x_end - x_start
	if length < 1.2:
		return
	var cx := (x_start + x_end) * 0.5
	var rail_h := 0.52 if is_foreground else 0.78
	var curb_h := 0.22 if is_foreground else 0.24

	var curb := _create_visual_box("BalCurb_%d_%d" % [int(x_start), int(z_pos * 10)], Vector3(length, curb_h, 0.28), Vector3(cx, y_lvl + curb_h * 0.5, z_pos), _stone_wall_mat)
	curb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top_rail := _create_visual_box("BalTop_%d_%d" % [int(x_start), int(z_pos * 10)], Vector3(length, 0.08, 0.12), Vector3(cx, y_lvl + rail_h, z_pos), _vermilion_mat)
	top_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mid_rail := _create_visual_box("BalMid_%d_%d" % [int(x_start), int(z_pos * 10)], Vector3(length, 0.055, 0.08), Vector3(cx, y_lvl + curb_h + (rail_h - curb_h) * 0.48, z_pos), _cedar_dark_mat)
	mid_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var step := 4.4 if is_foreground else 3.6
	var px := x_start
	var pidx := 0
	while px <= x_end + 0.05:
		var post := _create_visual_box("BalPost_%d_%d_%d" % [int(x_start), int(z_pos * 10), pidx], Vector3(0.14, rail_h + 0.06, 0.14), Vector3(minf(px, x_end), y_lvl + (rail_h + 0.06) * 0.5, z_pos), _vermilion_mat)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if pidx % 2 == 0:
			var gib := _create_tapered_cyl("BalGiboshi_%d_%d" % [int(px), pidx], 0.03, 0.085, 0.14, Vector3(minf(px, x_end), y_lvl + rail_h + 0.12, z_pos), Vector3.ZERO, _gold_brass_mat)
			gib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		px += step
		pidx += 1


# ==============================================================================
# PART 3: STRICT NON-OVERLAPPING 6-LAYER ANIME SKY-CITADEL (Z = -2.4 .. -165.0)
# ==============================================================================
func _build_six_megacity_depth_layers() -> void:
	## Fix Pass B Strict Depth-Layer Segregation & Zero-Cloud Camera Exclusion:
	## - Sea of Clouds: STRICTLY below floating city floor (Y = -8.2 .. -15.6, NEVER > Y = -5.0!)
	## - Layer 1 (Z = -2.4 .. -8.8):  Playable street Machiya, stalls, Taikobashi Bridge, Bathhouse, Dojo, Sky-Tree
	## - Layer 2 (Z = -15.0 .. -25.0): Terraced hillside inns, wooden walkways & lantern alleys (>= 6m gap behind L1!)
	## - Layer 3 (Z = -36.0 .. -52.0): Grand Bathhouse spires, castle keeps & suspended sky-bridges (>= 11m gap!)
	## - Layer 4 (Z = -66.0 .. -86.0): Floating rocky Sky-Islands with sakura crowns & clean cliff-lip waterfalls (>= 14m gap!)
	## - Layer 5 (Z = -100.0 .. -122.0): Distant misty celestial pagoda silhouettes in anime sky-blue aerial perspective
	## - Layer 6 (Z = -134.0 .. -165.0): Towering sunlit Ghibli white cumulus cloud-towers + distant azure mountain ridges

	# Luminous Ghibli Sunlit Sea of Clouds strictly BELOW the floating city floor (Y = -8.2 .. -15.6)!
	var sea_layers := [
		["CloudSeaTop", Vector2(580.0, 190.0), Vector3(190.0, -8.2, -74.0), _cloud_sea_top_mat],
		["CloudSeaMid", Vector2(610.0, 210.0), Vector3(190.0, -11.8, -84.0), _cloud_sea_mid_mat],
		["CloudSeaDeep", Vector2(640.0, 235.0), Vector3(190.0, -15.6, -94.0), _cloud_sea_deep_mat],
	]
	for sl in sea_layers:
		var mi := MeshInstance3D.new()
		mi.name = str(sl[0])
		var pm := PlaneMesh.new()
		pm.size = sl[1] as Vector2
		pm.subdivide_width = 56
		pm.subdivide_depth = 20
		mi.mesh = pm
		mi.material_override = sl[3] as Material
		mi.position = sl[2] as Vector3
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_root.add_child(mi)

	# --- LAYER 2 (Z = -15.0 .. -25.0): Terraced Hillside Inns, Wooden Walkways & Lantern Alleys ---
	var layer2 := Node3D.new()
	layer2.name = "DepthLayer_2_MidTerraces"
	_backdrop_root.add_child(layer2)

	# X = 12..32 reserved for Canal Source Waterfall cliff; X = 342..368 reserved for Summit 7-Tier Pagoda!
	var l2_xs := [-22.0, -6.0, 7.0, 38.0, 54.0, 70.0, 88.0, 106.0, 126.0, 152.0, 174.0, 192.0, 210.0, 228.0, 248.0, 268.0, 286.0, 304.0, 326.0, 382.0]
	for i in range(l2_xs.size()):
		var lx := float(l2_xs[i])
		var h_seed := fmod(sin(float(i) * 12.9898 + 4.1414) * 43758.5453, 1.0)
		var v := absf(h_seed)
		var base_y := 1.4 if lx < 168.0 else (UPPER_Y + 0.6 if lx < 296.0 else SUMMIT_Y + 0.4)
		var lz := -18.8 - v * 2.8  # Depth <= 5.2 -> total Z strictly in [-15.5 .. -24.5]!
		var bw := 6.4 + fmod(v * 4.8, 4.4)
		var tiers := 2 + (i % 2)
		var base_h := 2.4 + fmod(v * 6.5, 3.0)
		_create_visual_box("L2_Cliff_%d" % i, Vector3(bw + 2.2, base_y + base_h + 7.2, 5.2), Vector3(lx, (base_y + base_h - 7.2) * 0.5, lz - 0.3), _stone_wall_mat, layer2)
		_spawn_varied_hillside_inn(layer2, "L2_HillInn_%d" % i, Vector3(lx, base_y + base_h, lz), bw, tiers, i)
		# Elevated wooden sky-walkways linking neighboring hillside inns (never spanning open waterfall gap)
		if i > 0 and absf(lx - float(l2_xs[i - 1])) < 21.0 and i % 2 == 1:
			var prev_x := float(l2_xs[i - 1])
			var span := lx - prev_x
			var wy := base_y + base_h + 2.8
			_create_visual_box("L2_Walkway_%d" % i, Vector3(span, 0.28, 1.15), Vector3((lx + prev_x) * 0.5, wy, lz + 1.8), _cedar_warm_mat, layer2)
			_create_visual_box("L2_WalkRail_%d" % i, Vector3(span, 0.10, 0.12), Vector3((lx + prev_x) * 0.5, wy + 0.72, lz + 2.3), _vermilion_mat, layer2)
			_spawn_hanging_chochin(layer2, Vector3((lx + prev_x) * 0.5, wy - 0.45, lz + 2.35), (i % 3 == 0))

	# Clean arched stone sky-viaducts in Layer 2 (dry bridges — ZERO waterfalls passing through any roofs!)
	_spawn_layer2_aqueduct(layer2, Vector3(183.0, 6.8, -16.6), 22.0, 5, false)
	_spawn_layer2_aqueduct(layer2, Vector3(295.0, 8.6, -16.8), 20.0, 4, false)

	# --- LAYER 3 (Z = -36.0 .. -52.0): Grand Bathhouse Spires, Castle Keeps & Suspended Sky-Bridges ---
	var layer3 := Node3D.new()
	layer3.name = "DepthLayer_3_Landmarks"
	_backdrop_root.add_child(layer3)

	var l3_landmarks := [
		[-18.0, 1.8, -42.5, 13.0, 4, "bathhouse"],
		[34.0, 3.4, -45.5, 14.5, 5, "castle"],
		[92.0, 4.6, -43.0, 15.5, 5, "bathhouse"],
		[148.0, 4.0, -46.0, 14.0, 4, "castle"],
		[206.0, 6.4, -42.5, 15.8, 6, "bathhouse"],
		[262.0, 7.2, -45.8, 15.0, 5, "castle"],
		[318.0, 8.4, -43.0, 14.8, 5, "bathhouse"],
		[386.0, 7.8, -46.0, 16.0, 6, "castle"],
	]
	for li in range(l3_landmarks.size()):
		var lm: Array = l3_landmarks[li]
		_spawn_layer3_grand_landmark(layer3, li, Vector3(float(lm[0]), float(lm[1]), float(lm[2])), float(lm[3]), int(lm[4]), str(lm[5]))

	# Suspended lantern-lit vermilion sky-bridges arcing cleanly between Layer 3 keeps!
	_spawn_distant_sky_bridge(layer3, Vector3(-18.0, 6.8, -42.5), Vector3(34.0, 8.6, -45.5), true)
	_spawn_distant_sky_bridge(layer3, Vector3(92.0, 9.6, -43.0), Vector3(148.0, 8.8, -46.0), true)
	_spawn_distant_sky_bridge(layer3, Vector3(206.0, 12.4, -42.5), Vector3(262.0, 13.0, -45.8), true)
	_spawn_distant_sky_bridge(layer3, Vector3(318.0, 14.0, -43.0), Vector3(386.0, 13.4, -46.0), true)

	# --- LAYER 4 (Z = -66.0 .. -86.0): Floating Rocky Sky-Islands, Sakura Crowns & Dedicated Cliff-Lip Waterfalls ---
	var layer4 := Node3D.new()
	layer4.name = "DepthLayer_4_SkyIslands"
	_backdrop_root.add_child(layer4)

	var l4_islands := [
		[-38.0, 6.0, -73.0, 14.0, 4, true, false],
		[14.0, 9.5, -78.0, 16.5, 5, true, true],
		[66.0, 7.0, -72.0, 14.5, 3, false, false],
		[118.0, 11.2, -79.0, 17.0, 5, true, true],
		[170.0, 9.0, -73.5, 15.5, 4, true, false],
		[224.0, 13.4, -77.5, 17.5, 5, true, true],
		[278.0, 11.0, -72.5, 15.5, 4, false, false],
		[332.0, 15.0, -79.5, 18.0, 6, true, true],
		[384.0, 11.8, -74.0, 16.5, 5, true, false],
		[430.0, 14.2, -78.0, 17.0, 5, true, true],
	]
	for ii in range(l4_islands.size()):
		var isp: Array = l4_islands[ii]
		_spawn_layer4_floating_island(
			layer4, ii, Vector3(float(isp[0]), float(isp[1]), float(isp[2])),
			float(isp[3]), int(isp[4]), bool(isp[5]), bool(isp[6])
		)

	# --- LAYER 5 (Z = -100.0 .. -122.0): Distant Twilight Celestial Pagoda Silhouettes w/ Warm Glowing Windows ---
	var layer5 := Node3D.new()
	layer5.name = "DepthLayer_5_PagodaSpires"
	_backdrop_root.add_child(layer5)

	var l5_spire_mat := StandardMaterial3D.new()
	l5_spire_mat.albedo_color = Color("#1e2d4d")
	l5_spire_mat.roughness = 0.90
	var l5_roof_mat := StandardMaterial3D.new()
	l5_roof_mat.albedo_color = Color("#121c33")
	l5_roof_mat.roughness = 0.84
	var l5_win_mat := _make_emissive_mat(Color("#ffd88a"), Color("#ff9c3b"), 1.65)

	var l5_specs := [
		[-50.0, 6.5, -106.0, 5, 1.05],
		[4.0, 10.5, -114.0, 7, 1.35],
		[56.0, 8.0, -105.0, 4, 0.95],
		[108.0, 12.5, -117.0, 7, 1.45],
		[158.0, 9.0, -108.0, 5, 1.15],
		[210.0, 13.8, -115.0, 8, 1.55],
		[262.0, 10.0, -106.0, 5, 1.10],
		[312.0, 15.0, -118.0, 7, 1.50],
		[362.0, 12.4, -109.0, 6, 1.30],
		[414.0, 15.4, -116.0, 8, 1.60],
		[454.0, 11.4, -110.0, 5, 1.20],
	]
	for si in range(l5_specs.size()):
		var sp: Array = l5_specs[si]
		_spawn_layer5_citadel_spire(layer5, si, Vector3(float(sp[0]), float(sp[1]), float(sp[2])), int(sp[3]), float(sp[4]), l5_spire_mat, l5_roof_mat, l5_win_mat)

	# --- LAYER 6 (Z = -124.0 .. -172.0): REAL SCULPTED 3D PROCEDURAL MOUNTAIN RANGES (ArrayMesh) + Twilight Cumulus ---
	var layer6 := Node3D.new()
	layer6.name = "DepthLayer_6_MountainsAndClouds"
	_backdrop_root.add_child(layer6)

	_build_sculpted_3d_mountain_ranges(layer6, l5_spire_mat, l5_roof_mat, l5_win_mat)

	# STRICT ZERO-CLOUD CAMERA EXCLUSION: ALL Cumulus Cloud-Towers strictly in Layer 6 (Z = -142.0 .. -162.0)!
	var cloud_specs := [
		[-62.0, 24.0, -144.0, 92.0, 42.0, 0.14],
		[12.0, 28.0, -152.0, 100.0, 46.0, 0.12],
		[88.0, 26.0, -143.0, 94.0, 44.0, 0.13],
		[168.0, 31.0, -155.0, 108.0, 50.0, 0.11],
		[246.0, 29.0, -146.0, 102.0, 46.0, 0.12],
		[326.0, 34.0, -158.0, 112.0, 52.0, 0.10],
		[406.0, 32.0, -148.0, 106.0, 48.0, 0.12],
		[472.0, 28.0, -154.0, 98.0, 46.0, 0.12],
	]
	for ci in range(cloud_specs.size()):
		var cs: Array = cloud_specs[ci]
		var q := MeshInstance3D.new()
		q.name = "CumulusCloudTower_%d" % ci
		var qm := QuadMesh.new()
		qm.size = Vector2(float(cs[3]), float(cs[4]))
		q.mesh = qm
		q.material_override = _cloud_bank_mats[ci % _cloud_bank_mats.size()]
		q.position = Vector3(float(cs[0]), float(cs[1]), float(cs[2]))
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer6.add_child(q)
		_drifting_clouds.append({
			"node": q, "base_x": float(cs[0]), "base_y": float(cs[1]),
			"speed": float(cs[5]), "phase": float(ci) * 0.85
		})

	# 72 Slowly Rising Glowing Golden Sky-Lanterns (Toro) drifting upward across Z = -14..-96 over the twilight city!
	for sli in range(72):
		var sx := -28.0 + float(sli) * 6.05 + sin(float(sli) * 1.9) * 3.5
		var sy := 3.5 + fmod(float(sli) * 3.7, 22.0)
		var sz := -14.0 - float((sli * 11) % 24) * 3.4
		var lsz := 0.28 + float(sli % 3) * 0.10
		var lmat := _lantern_cream_mat if (sli % 3 != 0) else _lantern_red_mat
		var lbox := _create_visual_box("RisingSkyLantern_%d" % sli, Vector3(lsz, lsz * 1.42, lsz), Vector3(sx, sy, sz), lmat, layer6)
		lbox.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sky_lanterns.append({
			"node": lbox,
			"base": Vector3(sx, sy, sz),
			"rise_speed": 0.45 + float(sli % 5) * 0.14,
			"min_y": 2.5,
			"span_y": 26.0 + float(sli % 4) * 4.5,
			"phase": float(sli) * 0.72,
		})


func _mountain_hash(x: float, z: float) -> float:
	var h: float = sin(x * 127.1 + z * 311.7) * 43758.5453
	return h - floorf(h)


func _mountain_noise(x: float, z: float) -> float:
	var ix: float = floorf(x)
	var iz: float = floorf(z)
	var fx: float = x - ix
	var fz: float = z - iz
	var ux: float = fx * fx * (3.0 - 2.0 * fx)
	var uz: float = fz * fz * (3.0 - 2.0 * fz)
	var a: float = _mountain_hash(ix, iz)
	var b: float = _mountain_hash(ix + 1.0, iz)
	var c: float = _mountain_hash(ix, iz + 1.0)
	var d: float = _mountain_hash(ix + 1.0, iz + 1.0)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uz)


func _mountain_ridged_fbm(x: float, z: float, seed_off: float) -> float:
	var v := 0.0
	var amp := 0.56
	var freq := 1.0
	var weight := 1.0
	for _o in range(5):
		var n := _mountain_noise(x * freq + seed_off, z * freq + seed_off * 0.7)
		var ridge := 1.0 - absf(n * 2.0 - 1.0)
		ridge = ridge * ridge * weight
		weight = clampf(ridge * 1.65, 0.25, 1.0)
		v += ridge * amp
		freq *= 2.08
		amp *= 0.48
	return v


func _build_sculpted_3d_mountain_ranges(parent: Node3D, spire_mat: Material, roof_mat: Material, win_mat: Material) -> void:
	## Visual Rescue Overhaul 1 (Part 4): True sculpted multi-ridge 3D procedural alpine ArrayMesh
	## terrain ranges with craggy rock facets, misty atmospheric valley bands, twilight golden-rimmed
	## crests & glowing distant mountain-shrine pagodas perched on the peaks (ZERO flat raw triangles!).
	var ranges := [
		# [name, z_center, z_depth, base_y, peak_scale, seed, col_valley, col_rock, col_crest, add_shrines]
		["SculptedMountainRange_Mid", -128.0, 26.0, -14.0, 44.0, 11.4, Color("#0d1730"), Color("#1e2f54"), Color("#9e6b66"), true],
		["SculptedMountainRange_Far", -158.0, 34.0, -14.0, 66.0, 37.9, Color("#0a142b"), Color("#18294a"), Color("#c98660"), true],
	]

	var x_min := -120.0
	var x_max := 500.0
	var seg_x := 112
	var seg_z := 14

	for ri in range(ranges.size()):
		var rs: Array = ranges[ri]
		var r_name: String = str(rs[0])
		var z_center: float = float(rs[1])
		var z_depth: float = float(rs[2])
		var base_y: float = float(rs[3])
		var peak_scale: float = float(rs[4])
		var seed_off: float = float(rs[5])
		var col_valley: Color = rs[6] as Color
		var col_rock: Color = rs[7] as Color
		var col_crest: Color = rs[8] as Color
		var add_shrines: bool = bool(rs[9])

		var verts: Array[Vector3] = []
		var cols: Array[Color] = []
		verts.resize((seg_x + 1) * (seg_z + 1))
		cols.resize((seg_x + 1) * (seg_z + 1))

		var peak_markers: Array[Vector3] = []
		var stride := seg_x + 1

		for iz in range(seg_z + 1):
			var tz := float(iz) / float(seg_z)
			var z_pos := z_center + (tz - 0.5) * z_depth
			# Cross-section ridge envelope: steep craggy spine along middle Z, tapering cleanly to valleys
			var z_env := sin(tz * PI)
			z_env = pow(maxf(0.0, z_env), 0.72)
			for ix in range(seg_x + 1):
				var tx := float(ix) / float(seg_x)
				var x_pos := lerpf(x_min, x_max, tx)
				# Macro dramatic alpine peak silhouettes + ridged FBM crags
				var macro_peaks := 0.55 + 0.45 * sin(x_pos * 0.024 + seed_off) * cos(x_pos * 0.011 - seed_off * 0.5)
				var fbm_h := _mountain_ridged_fbm(x_pos * 0.016, z_pos * 0.045, seed_off)
				var crag := _mountain_noise(x_pos * 0.085 + seed_off, z_pos * 0.085) * 0.14
				var elev := (fbm_h * (0.65 + 0.65 * macro_peaks) + crag) * z_env
				var y_pos := base_y + elev * peak_scale

				var idx := iz * stride + ix
				verts[idx] = Vector3(x_pos, y_pos, z_pos)

				# Vertex color gradient: deep sapphire valley -> craggy slate-indigo slopes -> warm golden-amber ridge rim!
				var h_t := clampf((y_pos - base_y) / maxf(1.0, peak_scale * 0.92), 0.0, 1.0)
				var vc := col_valley.lerp(col_rock, smoothstep(0.08, 0.58, h_t))
				vc = vc.lerp(col_crest, smoothstep(0.62, 0.96, h_t) * (0.68 + 0.32 * tz))
				cols[idx] = vc

				# Record prominent crest peaks for distant glowing mountain-shrine pagodas!
				if add_shrines and iz == int(seg_z / 2) and ix > 6 and ix < seg_x - 6 and ix % 18 == 9:
					if h_t > 0.42:
						peak_markers.append(Vector3(x_pos, y_pos - 0.6, z_pos + 1.5))

		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for iz in range(seg_z):
			for ix in range(seg_x):
				var i00 := iz * stride + ix
				var i10 := iz * stride + (ix + 1)
				var i01 := (iz + 1) * stride + ix
				var i11 := (iz + 1) * stride + (ix + 1)
				# Front-facing (+Z) winding
				st.set_color(cols[i00])
				st.add_vertex(verts[i00])
				st.set_color(cols[i01])
				st.add_vertex(verts[i01])
				st.set_color(cols[i10])
				st.add_vertex(verts[i10])

				st.set_color(cols[i10])
				st.add_vertex(verts[i10])
				st.set_color(cols[i01])
				st.add_vertex(verts[i01])
				st.set_color(cols[i11])
				st.add_vertex(verts[i11])
		st.generate_normals()

		var mesh_inst := MeshInstance3D.new()
		mesh_inst.name = r_name
		mesh_inst.mesh = st.commit()
		var m_mat := StandardMaterial3D.new()
		m_mat.vertex_color_use_as_albedo = true
		m_mat.roughness = 0.92
		m_mat.metallic = 0.04
		m_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh_inst.material_override = m_mat
		mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mesh_inst)

		# Glowing distant mountain-shrine pagodas perched right on alpine crests!
		for pi in range(peak_markers.size()):
			var pm: Vector3 = peak_markers[pi]
			_spawn_layer5_citadel_spire(parent, 100 + ri * 20 + pi, pm, 4 + (pi % 3), 0.72, spire_mat, roof_mat, win_mat)

	# Atmospheric twilight valley mist bands weaving cleanly between the two sculpted mountain ranges (Z = -142)
	var valley_mist_mat := StandardMaterial3D.new()
	valley_mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	valley_mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	valley_mist_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	valley_mist_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	valley_mist_mat.albedo_texture = PixelArtFactory.get_cloudhaven_texture("cloud_bank_0.png")
	valley_mist_mat.albedo_color = Color(0.36, 0.44, 0.68, 0.28)
	for vmi in range(7):
		var vm := MeshInstance3D.new()
		vm.name = "AlpineValleyMist_%d" % vmi
		var vq := QuadMesh.new()
		vq.size = Vector2(115.0, 24.0)
		vm.mesh = vq
		vm.material_override = valley_mist_mat
		vm.position = Vector3(-70.0 + float(vmi) * 88.0, 6.0 + float(vmi % 3) * 3.5, -142.0)
		vm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(vm)


func _spawn_varied_hillside_inn(parent: Node3D, iname: String, pos: Vector3, width: float, tiers: int, seed_idx: int) -> void:
	## Rich Layer 2 multi-story Machiya / Hillside Inn with glowing Shoji grids, cantilevered vermilion
	## balconies, exterior wooden staircases, ridge ornaments & hanging red lantern garlands!
	var inn := Node3D.new()
	inn.name = iname
	inn.position = pos
	parent.add_child(inn)
	var cur_y := 0.0
	var depth := 4.0 + float(seed_idx % 2) * 0.65
	for ti in range(tiers):
		var w := width * (1.0 - float(ti) * 0.13)
		var h := 2.95 + float((seed_idx + ti) % 3) * 0.35
		var wall_mat := _shikkui_plaster_mat if ((ti + seed_idx) % 2 == 0) else _cedar_dark_mat
		var body := _create_visual_box("InnBody_%d" % ti, Vector3(w, h, depth), Vector3(0.0, cur_y + h * 0.5, 0.0), wall_mat, inn)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Corner dark-cedar structural timber posts & vermilion gallery trim
		for px in [-w * 0.49, w * 0.49]:
			_create_visual_box("InnPost_%d_%d" % [ti, int(px * 10)], Vector3(0.24, h, 0.24), Vector3(px, cur_y + h * 0.5, depth * 0.50), _cedar_dark_mat, inn)
		# Multi-pane glowing amber Shoji window grid
		var win_mat := _shoji_amber_mat if ((seed_idx + ti) % 2 == 0) else _shoji_warm_mat
		var win_count := 3 if w < 8.4 else 4
		for wi in range(win_count):
			var wx := lerpf(-w * 0.34, w * 0.34, float(wi) / maxf(1.0, float(win_count - 1)))
			var sh := _create_visual_box("InnWin_%d_%d" % [ti, wi], Vector3(w * 0.18, h * 0.52, 0.15), Vector3(wx, cur_y + h * 0.54, depth * 0.505), win_mat, inn)
			sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Projecting cantilevered balcony on tier 1+
		if ti >= 1:
			_create_visual_box("InnBalFloor_%d" % ti, Vector3(w * 1.06, 0.14, 0.85), Vector3(0.0, cur_y + 0.12, depth * 0.52), _cedar_warm_mat, inn)
			_create_visual_box("InnBalRail_%d" % ti, Vector3(w * 1.06, 0.10, 0.12), Vector3(0.0, cur_y + 0.78, depth * 0.88), _vermilion_mat, inn)
			for bpx in [-w * 0.46, 0.0, w * 0.46]:
				_create_visual_box("InnBalPost_%d_%d" % [ti, int(bpx * 10)], Vector3(0.12, 0.68, 0.12), Vector3(bpx, cur_y + 0.45, depth * 0.88), _vermilion_mat, inn)
		_spawn_kawara_eave(inn, Vector3(0.0, cur_y + h + 0.14, 0.0), w + 1.65, depth + 1.35, 0.48)
		cur_y += h + 0.40
	# Rooftop ridge beam + brass finials
	_create_visual_box("InnRidge", Vector3(width * 0.62, 0.36, 0.42), Vector3(0.0, cur_y + 0.32, 0.0), _kawara_shrine_mat, inn)
	for sx in [-width * 0.28, width * 0.28]:
		_create_tapered_cyl("InnFin_%d" % int(sx * 10), 0.06, 0.16, 0.65, Vector3(sx, cur_y + 0.72, 0.0), Vector3.ZERO, _gold_brass_mat, inn)
	# Glowing hanging paper chochin under eaves
	_spawn_hanging_chochin(inn, Vector3(-width * 0.36, 2.35, depth * 0.68), true)
	_spawn_hanging_chochin(inn, Vector3(width * 0.36, 2.35, depth * 0.68), (seed_idx % 2 == 0))
	if seed_idx % 2 == 0:
		var inn_l := OmniLight3D.new()
		inn_l.light_color = Color("#ff9d47")
		inn_l.light_energy = 1.15
		inn_l.omni_range = 12.0
		inn_l.light_volumetric_fog_energy = 0.0
		inn_l.shadow_enabled = false
		inn_l.position = Vector3(0.0, 3.2, depth * 0.95)
		inn.add_child(inn_l)


func _spawn_layer2_aqueduct(parent: Node3D, pos: Vector3, width: float, arches: int, with_fall: bool = false) -> void:
	## Ornate arched stone sky-aqueduct with sculpted arch voussoirs, vermilion parapet & dangling arch lanterns!
	var aq := Node3D.new()
	aq.name = "SkyAqueduct_%d" % int(pos.x)
	aq.position = pos
	parent.add_child(aq)
	_create_visual_box("AqDeck", Vector3(width + 0.8, 0.82, 2.4), Vector3(0.0, 0.0, 0.0), _stone_wall_mat, aq)
	_create_visual_box("AqCornice", Vector3(width + 1.1, 0.22, 2.65), Vector3(0.0, 0.48, 0.0), _stone_shrine_mat, aq)
	_create_visual_box("AqTrim", Vector3(width + 0.6, 0.14, 0.16), Vector3(0.0, 0.98, 1.15), _vermilion_mat, aq)
	var span := width / float(arches)
	for i in range(arches + 1):
		var px := -width * 0.5 + float(i) * span
		_create_visual_box("AqPier_%d" % i, Vector3(0.95, 9.2, 2.0), Vector3(px, -4.6, 0.0), _stone_wall_mat, aq)
		_create_visual_box("AqPierCap_%d" % i, Vector3(1.18, 0.28, 2.24), Vector3(px, -0.52, 0.0), _stone_shrine_mat, aq)
		_create_visual_box("AqPost_%d" % i, Vector3(0.16, 0.65, 0.16), Vector3(px, 0.72, 1.15), _vermilion_mat, aq)
		if i < arches:
			var mid_x := px + span * 0.5
			# Sculpted angled arch haunches framing each open bay
			for s_dir in [-1.0, 1.0]:
				var haunch := _create_visual_box("AqArch_%d_%d" % [i, int(s_dir)], Vector3(span * 0.48, 0.42, 1.85), Vector3(mid_x + s_dir * span * 0.24, -0.95, 0.0), _stone_shrine_mat, aq)
				haunch.rotation_degrees.z = -s_dir * 26.0
			_spawn_hanging_chochin(aq, Vector3(mid_x, -1.65, 0.95), (i % 2 == 0))
	if with_fall:
		var fall := MeshInstance3D.new()
		fall.name = "AqueductWaterfall"
		var fq := QuadMesh.new()
		fq.size = Vector2(2.6, 8.8)
		fall.mesh = fq
		fall.material_override = _waterfall_mat
		fall.position = Vector3(0.0, -4.2, 1.15)
		fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		aq.add_child(fall)


func _spawn_layer3_grand_landmark(parent: Node3D, idx: int, pos: Vector3, base_w: float, tiers: int, kind: String) -> void:
	## Visual Rescue Overhaul 1 (Part 4): Genuinely crafted multi-tiered Tenshukaku Castle Keeps &
	## Spirited Away-style Cliffside Bathhouses (multi-pane warm amber Shoji grids, cantilevered
	## vermilion galleries, illuminated exterior staircases, ornate Chidori-hafu gables & lantern strings!).
	var lm := Node3D.new()
	lm.name = "L3_%s_%d" % [kind.capitalize(), idx]
	lm.position = pos
	parent.add_child(lm)

	var base_d := minf(9.2, base_w * 0.60)
	# Tapered Ishigaki castle bastion cliff foundation with corner buttresses
	_create_visual_box("L3_CliffBase", Vector3(base_w * 1.22, 15.5, base_d), Vector3(0.0, -7.2, 0.0), _stone_cliff_mat, lm)
	for bx in [-base_w * 0.56, 0.0, base_w * 0.56]:
		_create_visual_box("L3_CliffButt_%d" % int(bx * 10), Vector3(1.6, 15.0, base_d * 0.26), Vector3(bx, -7.2, base_d * 0.48), _stone_wall_mat, lm)

	var cur_y := 0.5
	for ti in range(tiers):
		var sc := 1.0 - float(ti) * (0.135 if kind == "castle" else 0.095)
		var bw := base_w * sc
		var bd := minf(8.2, base_d * sc)
		var bh := 3.25 if kind == "bathhouse" else 2.85
		var mat := _shikkui_plaster_mat if (kind == "castle" or ti % 2 == 1) else _cedar_dark_mat
		var b := _create_visual_box("L3_Tier_%d" % ti, Vector3(bw, bh, bd), Vector3(0.0, cur_y + bh * 0.5, 0.0), mat, lm)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Individual multi-pane warm glowing amber/gold Shoji window grids (KILL empty flat strips!)
		var win_m := _shoji_amber_mat if (kind == "bathhouse" or ti % 2 == 0) else _shoji_warm_mat
		var n_wins := clampi(int(bw / 2.6), 2, 5)
		var win_w := (bw * 0.68) / float(n_wins)
		for wi in range(n_wins):
			var wx := lerpf(-bw * 0.36, bw * 0.36, float(wi) / maxf(1.0, float(n_wins - 1)))
			var wbox := _create_visual_box("L3_Win_%d_%d" % [ti, wi], Vector3(win_w, bh * 0.48, 0.20), Vector3(wx, cur_y + bh * 0.52, bd * 0.508), win_m, lm)
			wbox.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Vertical structural columns framing the facade
		for col_i in range(n_wins + 1):
			var cx := lerpf(-bw * 0.48, bw * 0.48, float(col_i) / float(n_wins))
			_create_visual_box("L3_Col_%d_%d" % [ti, col_i], Vector3(0.28, bh, 0.28), Vector3(cx, cur_y + bh * 0.5, bd * 0.50), _vermilion_mat if kind == "bathhouse" else _cedar_dark_mat, lm)

		# Cantilevered red lacquer gallery balcony + glowing lantern string on lower/mid tiers
		if ti == 0 or (kind == "bathhouse" and ti <= 2):
			_create_visual_box("L3_BalDeck_%d" % ti, Vector3(bw * 1.12, 0.22, 1.35), Vector3(0.0, cur_y + 0.14, bd * 0.54), _cedar_warm_mat, lm)
			_create_visual_box("L3_BalRail_%d" % ti, Vector3(bw * 1.12, 0.16, 0.18), Vector3(0.0, cur_y + 0.96, bd * 0.54 + 0.60), _vermilion_mat, lm)
			for lx_i in range(4):
				var lx := lerpf(-bw * 0.46, bw * 0.46, float(lx_i) / 3.0)
				_create_visual_box("L3_Lan_%d_%d" % [ti, lx_i], Vector3(0.32, 0.48, 0.32), Vector3(lx, cur_y + bh - 0.35, bd * 0.54 + 0.55), _lantern_red_mat if (lx_i % 2 == 0) else _lantern_cream_mat, lm)

		# Illuminated exterior wooden staircase ascending diagonally along cliffside bathhouse / keep facade!
		if ti < tiers - 1 and (ti % 2 == 0):
			var stair_side := 1.0 if ((idx + ti) % 2 == 0) else -1.0
			var st_mesh := _create_visual_box("L3_ExtStair_%d" % ti, Vector3(bw * 0.44, 0.28, 0.95), Vector3(stair_side * bw * 0.26, cur_y + bh * 0.55, bd * 0.58), _cedar_warm_mat, lm)
			st_mesh.rotation_degrees.z = -stair_side * 28.0
			var st_rail := _create_visual_box("L3_ExtStairRail_%d" % ti, Vector3(bw * 0.44, 0.14, 0.14), Vector3(stair_side * bw * 0.26, cur_y + bh * 0.55 + 0.62, bd * 0.68), _vermilion_mat, lm)
			st_rail.rotation_degrees.z = -stair_side * 28.0

		# Sweeping Kawara eave + central triangular Chidori-hafu ornate gable pediment!
		_spawn_kawara_eave(lm, Vector3(0.0, cur_y + bh + 0.18, 0.0), bw * 1.38, bd * 1.28, 0.60)
		if ti == 1 or ti == tiers - 2:
			var gable := MeshInstance3D.new()
			var gprism := PrismMesh.new()
			gprism.size = Vector3(bw * 0.42, 1.65, 1.2)
			gable.mesh = gprism
			gable.material_override = _kawara_shrine_mat
			gable.position = Vector3(0.0, cur_y + bh + 1.05, bd * 0.52)
			gable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lm.add_child(gable)
			_create_visual_box("L3_GableGlow_%d" % ti, Vector3(bw * 0.18, 0.65, 0.18), Vector3(0.0, cur_y + bh + 0.85, bd * 0.60), _shoji_amber_mat, lm)
		cur_y += bh + 0.46

	if kind == "bathhouse":
		# Spirited Away-inspired red turret cupola + tall stone boiler stack with warm ember top!
		_create_visual_box("L3_Cupola", Vector3(base_w * 0.34, 2.2, base_d * 0.36), Vector3(0.0, cur_y + 1.1, 0.0), _vermilion_mat, lm)
		_create_visual_box("L3_CupolaGlow", Vector3(base_w * 0.22, 1.1, 0.18), Vector3(0.0, cur_y + 1.1, base_d * 0.19), _shoji_amber_mat, lm)
		_spawn_kawara_eave(lm, Vector3(0.0, cur_y + 2.35, 0.0), base_w * 0.54, base_d * 0.52, 0.54)
		_create_tapered_cyl("L3_CupolaFinial", 0.08, 0.24, 1.35, Vector3(0.0, cur_y + 3.25, 0.0), Vector3.ZERO, _gold_brass_mat, lm)
		_create_visual_box("L3_Chimney", Vector3(1.65, 7.4, 1.65), Vector3(base_w * 0.30, cur_y + 2.4, -1.4), _stone_wall_mat, lm)
		_create_visual_box("L3_ChimneyCap", Vector3(2.0, 0.42, 2.0), Vector3(base_w * 0.30, cur_y + 6.2, -1.4), _dark_iron_mat, lm)
	else:
		# Tenshukaku Castle Keep upper watch-gable + twin curved golden Shachihoko finials!
		_create_visual_box("L3_KeepRidge", Vector3(base_w * 0.58, 0.72, 0.82), Vector3(0.0, cur_y + 0.48, 0.0), _kawara_shrine_mat, lm)
		for sx in [-base_w * 0.28, base_w * 0.28]:
			_create_tapered_cyl("L3_Finial_%d" % int(sx), 0.12, 0.34, 1.45, Vector3(sx, cur_y + 1.30, 0.0), Vector3(0.0, 0.0, -sx * 2.0), _gold_brass_mat, lm)


func _spawn_layer4_floating_island(
	parent: Node3D, idx: int, pos: Vector3, width: float, pagoda_tiers: int, has_fall: bool, has_giant_torii: bool
) -> void:
	## Visual Rescue Overhaul 1 (Part 4): Detailed twilight floating Sky-Island Citadel with multi-story
	## lit castle keep / bathhouse, warm glowing Shoji grids, arched stone viaduct & misty cliff-lip fall!
	var isl := Node3D.new()
	isl.name = "FloatingSkyIsland_%d" % idx
	isl.position = pos
	parent.add_child(isl)

	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color("#1d3b2c")
	cap_mat.roughness = 0.88

	var under := _create_tapered_cyl("IslandUnder", width * 0.48, width * 0.10, width * 0.74, Vector3(0.0, -width * 0.35, 0.0), Vector3.ZERO, _stone_cliff_mat, isl)
	under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var crag_l := _create_tapered_cyl("IslandCragL", width * 0.28, width * 0.05, width * 0.58, Vector3(-width * 0.25, -width * 0.24, 0.4), Vector3(0.0, 0.0, 12.0), _stone_cliff_mat, isl)
	crag_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var crag_r := _create_tapered_cyl("IslandCragR", width * 0.26, width * 0.06, width * 0.54, Vector3(width * 0.26, -width * 0.22, -0.3), Vector3(0.0, 0.0, -10.0), _stone_cliff_mat, isl)
	crag_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top_deck := _create_tapered_cyl("IslandTop", width * 0.46, width * 0.52, 1.35, Vector3(0.0, 0.55, 0.0), Vector3.ZERO, cap_mat, isl)
	top_deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Deep twilight indigo-slate architecture glowing warmly through blue-hour mist (KILL pale flat boxes!)
	var pag_wall := StandardMaterial3D.new()
	pag_wall.albedo_color = Color("#2e3a54")
	pag_wall.roughness = 0.84
	var pag_roof := StandardMaterial3D.new()
	pag_roof.albedo_color = Color("#162138")
	pag_roof.roughness = 0.68
	var pag_trim := StandardMaterial3D.new()
	pag_trim.albedo_color = Color("#8f2422")
	pag_trim.roughness = 0.65
	var warm_win_mat := _make_emissive_mat(Color("#ffdf94"), Color("#ff9c38"), 1.85)

	var pag_x := -width * 0.06 if has_fall else 0.0
	var cur_y := 1.25
	for ti in range(pagoda_tiers):
		var s := 1.0 - float(ti) * 0.125
		var bw := 4.4 * s
		var bh := 2.15 * s
		var body := _create_visual_box("FarPagBody_%d" % ti, Vector3(bw, bh, bw * 0.78), Vector3(pag_x, cur_y + bh * 0.5, 0.0), pag_wall, isl)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Multi-pane warm amber Shoji window grid on every story!
		var win_n := 3 if bw > 3.0 else 2
		for wi in range(win_n):
			var wx := pag_x + lerpf(-bw * 0.30, bw * 0.30, float(wi) / maxf(1.0, float(win_n - 1)))
			var win := _create_visual_box("FarPagWin_%d_%d" % [ti, wi], Vector3(bw * 0.20, bh * 0.42, 0.16), Vector3(wx, cur_y + bh * 0.50, bw * 0.41), warm_win_mat, isl)
			win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if ti == 1:
			_create_visual_box("FarPagBal_%d" % ti, Vector3(bw * 1.18, 0.24, bw * 0.90), Vector3(pag_x, cur_y + 0.15, 0.0), pag_trim, isl)
		var roof := _create_visual_box("FarPagRoof_%d" % ti, Vector3(bw * 1.66, 0.48, bw * 1.26), Vector3(pag_x, cur_y + bh + 0.20, 0.0), pag_roof, isl)
		roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for r_side in [-1.0, 1.0]:
			var wing := _create_visual_box("FarPagWing_%d_%d" % [ti, int(r_side)], Vector3(0.85, 0.34, bw * 1.20), Vector3(pag_x + r_side * (bw * 0.86), cur_y + bh + 0.30, 0.0), pag_roof, isl)
			wing.rotation_degrees.z = r_side * 16.0
			wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cur_y += bh + 0.38
	var spire := _create_tapered_cyl("FarPagSpire", 0.08, 0.24, 3.8, Vector3(pag_x, cur_y + 1.6, 0.0), Vector3.ZERO, _gold_brass_mat, isl)
	spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Flanking cliffside village shrines & glowing lanterns
	var hut_xs := [-width * 0.34, -width * 0.21] if has_fall else [-width * 0.32, width * 0.28]
	for vi in range(hut_xs.size()):
		var vx: float = float(hut_xs[vi])
		var hut := _create_visual_box("IslHut_%d" % vi, Vector3(2.4, 1.8, 1.8), Vector3(vx, 2.0, 1.5), pag_wall, isl)
		hut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var hut_r := _create_visual_box("IslHutRoof_%d" % vi, Vector3(3.2, 0.40, 2.4), Vector3(vx, 3.05, 1.5), pag_roof, isl)
		hut_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var hl := _create_visual_box("IslHutGlow_%d" % vi, Vector3(1.2, 0.70, 0.16), Vector3(vx, 1.95, 2.44), warm_win_mat if vi % 2 == 0 else _lantern_red_mat, isl)
		hl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if has_giant_torii:
		_spawn_torii_gate("IslandMonolithTorii_%d" % idx, Vector3(-width * 0.28, 1.15, 2.1), 4.0, 5.4, false, 0.0, isl)

	var tree_positions := [Vector3(-width * 0.36, 3.6, 0.2), Vector3(width * 0.16, 3.4, -0.6)]
	for ti in range(tree_positions.size()):
		var card := MeshInstance3D.new()
		card.name = "IslandCanopyCard_%d" % ti
		var qm := QuadMesh.new()
		qm.size = Vector2(6.4, 4.8)
		card.mesh = qm
		card.material_override = _sakura_card_mats[(idx + ti) % _sakura_card_mats.size()] if ti == 0 else _pine_card_mat
		card.position = tree_positions[ti]
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		isl.add_child(card)

	if has_fall:
		var chute := _create_visual_box("IslandWaterfallLip", Vector3(2.2, 0.7, 2.0), Vector3(width * 0.43, 0.55, 1.8), _stone_cliff_mat, isl)
		chute.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fall := MeshInstance3D.new()
		fall.name = "IslandWaterfallSheet_%d" % idx
		var fq := QuadMesh.new()
		fq.size = Vector2(1.9, 17.5)
		fall.mesh = fq
		fall.material_override = _waterfall_mat
		fall.position = Vector3(width * 0.44, -8.35, 2.85)
		fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		isl.add_child(fall)


func _spawn_layer5_citadel_spire(
	parent: Node3D, idx: int, pos: Vector3, tiers: int, scale_mult: float,
	body_mat: Material, roof_mat: Material, win_mat: Material
) -> void:
	var sp := Node3D.new()
	sp.name = "L5_CitadelSpire_%d" % idx
	sp.position = pos
	parent.add_child(sp)
	# Craggy mountain/island cliff pedestal anchoring every distant pagoda spire (ZERO floating boxes!)
	var base_crag := _create_tapered_cyl("SpCliffBase", 4.6 * scale_mult, 1.4 * scale_mult, 11.5 * scale_mult, Vector3(0.0, -5.6 * scale_mult, 0.0), Vector3.ZERO, roof_mat, sp)
	base_crag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cur_y := 0.0
	for ti in range(tiers):
		var sc := (1.0 - float(ti) * 0.105) * scale_mult
		var bw := 6.2 * sc
		var bh := 2.9 * sc
		var body := _create_visual_box("SpBody_%d" % ti, Vector3(bw, bh, bw * 0.7), Vector3(0.0, cur_y + bh * 0.5, 0.0), body_mat, sp)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Warm multi-window beacon pairs glowing softly through the twilight haze!
		for wx in [-bw * 0.22, bw * 0.22]:
			var win := _create_visual_box("SpWin_%d_%d" % [ti, int(wx * 10)], Vector3(bw * 0.22, bh * 0.34, 0.22), Vector3(wx, cur_y + bh * 0.5, bw * 0.37), win_mat, sp)
			win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var roof := _create_visual_box("SpRoof_%d" % ti, Vector3(bw * 1.76, 0.66 * scale_mult, bw * 1.18), Vector3(0.0, cur_y + bh + 0.24 * scale_mult, 0.0), roof_mat, sp)
		roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cur_y += bh + 0.48 * scale_mult
	var finial := _create_tapered_cyl("SpFinial", 0.12, 0.42, 6.2 * scale_mult, Vector3(0.0, cur_y + 2.8 * scale_mult, 0.0), Vector3.ZERO, roof_mat, sp)
	finial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _spawn_distant_sky_bridge(parent: Node3D, p_a: Vector3, p_b: Vector3, with_lanterns: bool) -> void:
	var segs := 14
	var bridge_mat := StandardMaterial3D.new()
	bridge_mat.albedo_color = Color("#963838")
	bridge_mat.roughness = 0.85
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var tm := (t0 + t1) * 0.5
		var sag := sin(tm * PI) * 3.4
		var pos := p_a.lerp(p_b, tm) - Vector3(0.0, sag, 0.0)
		var p0 := p_a.lerp(p_b, t0) - Vector3(0.0, sin(t0 * PI) * 3.4, 0.0)
		var p1 := p_a.lerp(p_b, t1) - Vector3(0.0, sin(t1 * PI) * 3.4, 0.0)
		var seg := _create_visual_box("SkyBridgeSeg_%d" % i, Vector3(p0.distance_to(p1) + 0.18, 0.38, 0.52), pos, bridge_mat, parent)
		seg.look_at(p1, Vector3.UP)
		seg.rotate_object_local(Vector3.UP, PI * 0.5)
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if with_lanterns and i % 3 == 1:
			var bl := _create_visual_box("SkyBridgeLan_%d" % i, Vector3(0.32, 0.42, 0.32), pos + Vector3(0.0, 0.65, 0.35), _lantern_cream_mat, parent)
			bl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ==============================================================================
# DISTRICT 1 (X = -15..+115, Y = 0.0): LANTERN ARRIVAL & CLOUD-CANAL MARKET
# ==============================================================================
func _build_district_1_lower_lantern_market() -> void:
	# 1. Grand Vermilion Arrival Torii & Outskirts Return Portal (X = -6.0)
	_spawn_return_torii_gate(Vector3(-6.0, 0.0, -2.55))
	_spawn_prop(InteractableProp.PropKind.SANCTUARY_PORTAL, Vector3(-6.0, 0.0, -0.75), {
		"title": "RETURN TO GOLDEN-HOUR OUTSKIRTS",
		"target_zone_id": "outskirts_sanctuary_gate"
	})

	# West entrance shrine retaining wall & framing sakura/maple grove
	_create_visual_box("WestEntryWall", Vector3(3.6, 5.2, 8.5), Vector3(-18.5, 2.2, -3.5), _stone_wall_mat, _backdrop_root)
	_spawn_torii_gate("WestEdgeTorii", Vector3(-16.2, 0.0, -0.8), 3.4, 4.4, true, 90.0)
	_spawn_sakura_or_maple_tree("D1_WestSakura", Vector3(-17.8, 0.0, -4.5), 6.2, "sakura")
	_spawn_sakura_or_maple_tree("D1_WestMaple", Vector3(-12.2, 0.0, -4.8), 5.6, "maple")

	# 2. Varied 2 & 3-Story Machiya Townhouses flanking Arrival & Canal (with panoramic sky-city vista gap X=+6..+30!)
	_spawn_machiya_townhouse("Machiya_Wagashi", Vector3(0.8, 0.0, -4.8), 6.8, 2, "tea", true)
	_spawn_machiya_townhouse("Machiya_LanternShop", Vector3(33.4, 0.0, -4.7), 7.6, 3, "ramen", false)
	_spawn_machiya_townhouse("Machiya_CanalInn", Vector3(42.2, 0.0, -4.8), 7.4, 2, "masks", true)

	# Low open back balustrade along the Arrival Panoramic Overlook (X = +4.8..+16.6) revealing all 6 megacity depth layers!
	_build_sky_balustrade_run(4.8, 16.6, 0.0, -2.36, false)

	# Overhead festooned warm red-and-cream Chochin paper lantern strings
	_spawn_chochin_lantern_string(Vector3(-3.2, 4.9, -2.85), Vector3(14.5, 4.9, -2.85), 7, 0.55)
	_spawn_chochin_lantern_string(Vector3(29.0, 4.9, -2.85), Vector3(45.5, 4.9, -2.85), 7, 0.55)
	_spawn_chochin_lantern_string(Vector3(46.0, 4.85, -2.75), Vector3(62.5, 5.10, -2.85), 7, 0.48)
	_spawn_chochin_lantern_string(Vector3(66.5, 5.10, -2.85), Vector3(94.0, 5.30, -2.90), 9, 0.62)

	for lx in [-1.8, 6.2, 14.2, 29.8, 38.2, 45.2, 52.8, 60.2, 68.5, 92.5, 104.5, 112.0]:
		_spawn_toro_lantern(Vector3(lx, 0.0, -2.42))
	_spawn_wooden_notice_board(Vector3(-1.2, 0.0, -3.15))

	# 3. Glistening Turquoise-Emerald Anime Cloud-Canal & Arched Vermilion Taikobashi Drum Bridge (X = +16.5..+27.5)
	var canal := MeshInstance3D.new()
	canal.name = "CloudFedCanalWater"
	var cplane := PlaneMesh.new()
	cplane.size = Vector2(10.2, 22.5)
	cplane.subdivide_width = 16
	cplane.subdivide_depth = 24
	canal.mesh = cplane
	canal.material_override = _canal_water_mat
	canal.position = Vector3(22.0, -0.22, -5.8)
	canal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_root.add_child(canal)

	var canal_spill := MeshInstance3D.new()
	canal_spill.name = "CanalCloudWaterfall"
	var sq := QuadMesh.new()
	sq.size = Vector2(9.2, 7.6)
	canal_spill.mesh = sq
	canal_spill.material_override = _waterfall_mat
	canal_spill.position = Vector3(22.0, -4.05, 3.82)
	canal_spill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_root.add_child(canal_spill)

	_create_visual_box("CanalQuayWest", Vector3(1.1, 2.2, 21.0), Vector3(17.1, -0.82, -6.2), _stone_wall_mat)
	_create_visual_box("CanalQuayEast", Vector3(1.1, 2.2, 21.0), Vector3(26.9, -0.82, -6.2), _stone_wall_mat)
	_build_vermilion_drum_bridge(22.0)

	# 4. Cloud-Market Stalls, Archivist Lyra (X = +64.0), Towering Dogo Onsen Sky-Bathhouse (X = +81.5)
	_spawn_market_stall("Stall_SkyRamen", Vector3(49.2, 0.0, -3.55), "ramen", "SKY RAMEN")
	_spawn_market_stall("Stall_MatchaTea", Vector3(56.4, 0.0, -3.55), "tea", "CLOUD TEA")
	_spawn_market_stall("Stall_KitsuneMasks", Vector3(97.8, 0.0, -3.55), "masks", "SPIRIT MASKS")
	_spawn_market_stall("Stall_TwilightSake", Vector3(106.5, 0.0, -3.55), "ramen", "ONSEN SAKE")

	_spawn_machiya_townhouse("Machiya_MarketWest", Vector3(52.5, 0.0, -6.5), 11.2, 2, "ramen", true)
	_spawn_machiya_townhouse("Machiya_MarketEast", Vector3(102.0, 0.0, -6.4), 10.6, 2, "masks", true)

	_build_lyra_shrine_kiosk(Vector3(64.0, 0.0, -3.35))
	if not _menu_showcase_mode:
		var lyra := NPC_CONTACT_SCRIPT.new() as NPCContact
		lyra.name = "NPC_ArchivistLyra"
		_entities_root.add_child(lyra)
		lyra.setup_npc("lyra", "Archivist Lyra", "Cloudhaven Shrine Archivist", Vector3(64.0, 0.0, -1.15), {
			"archetype": "archivist_lyra",
			"flip_h": true,
			"rim_color": Color("#fff0d1")
		})
		lyra.dialogue_requested.connect(func(n: Node3D) -> void: npc_dialogue_requested.emit(n))

	_build_grand_sky_bathhouse(Vector3(81.5, 0.0, -6.1))
	_build_waterfall_cliff_complex()

	_spawn_sake_barrel_stack(Vector3(45.8, 0.0, -2.95))
	_spawn_sake_barrel_stack(Vector3(70.2, 0.0, -3.05))
	_spawn_sake_barrel_stack(Vector3(93.2, 0.0, -3.05))

	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(34.5, 0.0, -1.35), {
		"title": "Sky-Merchant Lacquer Chest", "scrap": 18, "credits": 75, "stims": 1
	})

	# Painterly Sakura & Crimson Maple trees across District 1
	_spawn_sakura_or_maple_tree("D1_Sakura_0", Vector3(-2.5, 0.0, -6.8), 6.8, "sakura")
	_spawn_sakura_or_maple_tree("D1_Sakura_1", Vector3(15.0, 0.0, -3.9), 5.6, "sakura")
	_spawn_sakura_or_maple_tree("D1_Maple_2", Vector3(15.2, 0.0, -8.5), 6.8, "maple")
	_spawn_sakura_or_maple_tree("D1_Sakura_3", Vector3(29.2, 0.0, -4.0), 5.8, "sakura")
	_spawn_sakura_or_maple_tree("D1_Maple_4", Vector3(37.6, 0.0, -7.8), 6.6, "maple")
	_spawn_sakura_or_maple_tree("D1_Sakura_5", Vector3(60.6, 0.0, -5.8), 6.2, "sakura")
	_spawn_sakura_or_maple_tree("D1_Maple_6", Vector3(71.4, 0.0, -4.4), 5.8, "maple")
	_spawn_sakura_or_maple_tree("D1_Sakura_7", Vector3(92.8, 0.0, -5.2), 6.4, "sakura")
	_spawn_sakura_or_maple_tree("D1_Sakura_8", Vector3(111.5, 0.0, -4.2), 6.0, "sakura")

	for wi in range(18):
		var wx := -12.0 + float(wi) * 6.5
		if wx > 15.5 and wx < 28.5:
			continue
		_spawn_wildflower_tuft(Vector3(wx, 0.0, -2.55 - float(wi % 2) * 0.45), wi)


# ==============================================================================
# DISTRICT 2 (X = +115..+215, Y = 0.0 -> +4.5): SPIRIT POND & GRAND STAIRWAY
# ==============================================================================
func _build_district_2_spirit_pond_and_grand_stairway() -> void:
	# 1. Luminous Turquoise-Emerald Spirit Pond Surface (X = +115..+167, Z = -2.6..-12.6 — strictly clear of Layer 2!)
	var pond := MeshInstance3D.new()
	pond.name = "SpiritPondMirrorWater"
	var pm := PlaneMesh.new()
	pm.size = Vector2(52.0, 10.2)
	pm.subdivide_width = 24
	pm.subdivide_depth = 14
	pond.mesh = pm
	pond.material_override = _pond_water_mat
	pond.position = Vector3(141.0, -0.05, -7.7)
	pond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_root.add_child(pond)

	var pond_bed_mat := StandardMaterial3D.new()
	pond_bed_mat.albedo_color = Color("#061a24")
	pond_bed_mat.roughness = 0.85
	var basin := _create_visual_box("SpiritPondBasin", Vector3(54.0, 0.45, 11.4), Vector3(141.0, -0.58, -7.7), pond_bed_mat, _backdrop_root)
	basin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Soft turquoise water bounce lights skimming across Spirit Pond & illuminating the Floating Water Torii!
	for wbx in [124.0, 141.0, 158.0]:
		var wb_l := OmniLight3D.new()
		wb_l.light_color = Color("#24cfc4")
		wb_l.light_energy = 1.15
		wb_l.omni_range = 12.5
		wb_l.light_volumetric_fog_energy = 0.16
		wb_l.shadow_enabled = false
		wb_l.position = Vector3(wbx, 0.85, -6.2)
		_world_root.add_child(wb_l)

	# 2. Rhythmic Colonnade of Vermilion Senbon-Torii Gates lining Spirit Pond
	var torii_xs := [117.5, 124.5, 132.0, 141.0, 149.5, 157.0, 164.0]
	for ti in range(torii_xs.size()):
		_spawn_torii_gate("SenbonTorii_%d" % ti, Vector3(float(torii_xs[ti]), 0.0, -2.95), 3.2, 4.45, (ti % 2 == 0), 0.0)

	# Iconic Floating Water Torii Gate rising from center of Spirit Pond!
	_spawn_torii_gate("SpiritPondWaterTorii", Vector3(141.0, -0.35, -7.8), 5.4, 6.6, true, 0.0)

	# 3. Mossy Carved Stone Guardian Fox / Komainu Statues & Lantern Piers
	for ki in range(4):
		var kx: float = [119.5, 136.0, 146.0, 161.5][ki]
		_spawn_guardian_fox_statue("GuardianFox_%d" % ki, Vector3(kx, 0.0, -2.62), (ki % 2 == 0))
	for lx in [121.0, 130.0, 141.0, 152.5, 165.5]:
		_spawn_toro_lantern(Vector3(lx, 0.0, -2.42))

	# 4. Floating Glowing Spirit Paper Talismans (Ofuda) & Lily Pads
	for ofi in range(14):
		var ox := 119.0 + float(ofi) * 3.4
		var oy := 1.65 + float(ofi % 3) * 0.62
		var oz := -2.55 - float((ofi * 5) % 4) * 0.65
		var of_mi := MeshInstance3D.new()
		of_mi.name = "FloatingOfuda_%d" % ofi
		var oq := QuadMesh.new()
		oq.size = Vector2(0.28, 0.56)
		of_mi.mesh = oq
		of_mi.material_override = _ofuda_mat
		of_mi.position = Vector3(ox, oy, oz)
		of_mi.rotation_degrees = Vector3(0.0, float((ofi * 23) % 30 - 15), float((ofi % 2) * 8 - 4))
		of_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_vfx_root.add_child(of_mi)
		_floating_ofuda.append({"node": of_mi, "base": Vector3(ox, oy, oz), "phase": float(ofi) * 0.78})

	var pad_mat := StandardMaterial3D.new()
	pad_mat.albedo_color = Color("#2e8a4c")
	pad_mat.roughness = 0.66
	var lotus_mat := _make_emissive_mat(Color("#ffe0ed"), Color("#ff96c2"), 0.45)
	for li in range(20):
		var lx := 118.0 + float(li) * 2.55 + sin(float(li) * 2.1) * 0.7
		var lz := -3.8 - float((li * 5) % 7) * 1.15
		var pad := _create_tapered_cyl("LilyPad_%d" % li, 0.42 + float(li % 3) * 0.10, 0.42 + float(li % 3) * 0.10, 0.03, Vector3(lx, -0.02, lz), Vector3.ZERO, pad_mat, _backdrop_root)
		pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if li % 2 == 0:
			var lotus := _create_tapered_cyl("Lotus_%d" % li, 0.04, 0.16, 0.14, Vector3(lx, 0.06, lz), Vector3.ZERO, lotus_mat, _backdrop_root)
			lotus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Weeping Sakura & Crimson Maple trees framing the far bank of Spirit Pond (Z = -12.9 — strictly clear of Layer 2!)
	for fti in range(5):
		var style := "sakura" if (fti % 2 == 0) else "maple"
		_spawn_sakura_or_maple_tree("PondFarTree_%d" % fti, Vector3(120.0 + float(fti) * 10.6, 0.0, -12.9 - float(fti % 2) * 0.45), 6.8 + float(fti % 2) * 0.8, style)

	# Stepped hillside terrace balconies & sakura framing behind the Grand Climbable Stairway (strictly Layer 1 Z = -2.4..-8.8!)
	_create_visual_box("StairHillsideTerraceA", Vector3(14.0, 5.2, 5.2), Vector3(175.0, -1.6, -6.2), _stone_cliff_mat, _backdrop_root)
	_create_visual_box("StairHillsideTerraceB", Vector3(14.0, 6.8, 5.2), Vector3(190.0, -0.4, -6.2), _stone_cliff_mat, _backdrop_root)
	_spawn_machiya_townhouse("StairTerraceTeahouseA", Vector3(172.0, 1.0, -6.3), 7.2, 2, "tea", true)
	_spawn_machiya_townhouse("StairTerraceShrineB", Vector3(192.5, 3.0, -6.4), 7.6, 2, "masks", true)
	_spawn_sakura_or_maple_tree("StairSakuraLow", Vector3(168.5, 0.0, -5.2), 6.0, "sakura")
	_spawn_sakura_or_maple_tree("StairMapleMid", Vector3(183.0, 2.2, -6.8), 5.6, "maple")
	_spawn_sakura_or_maple_tree("StairSakuraHigh", Vector3(196.5, UPPER_Y, -5.2), 6.0, "sakura")

	# Glowing spirit firefly orbs drifting above Spirit Pond
	for oi in range(12):
		var ox := 118.0 + float(oi) * 4.2
		var oy := 1.2 + float(oi % 3) * 0.75
		var oz := -4.0 - float((oi * 3) % 7) * 1.15
		_spawn_spirit_firefly_orb(Vector3(ox, oy, oz), oi)

	# 5. Old World Memory Plinth #1 (X = +122.0, Y = 0.0 — exact quest ID "plinth_west"!)
	_spawn_prop(InteractableProp.PropKind.EDEN_MEMORY_PLINTH, Vector3(122.0, 0.0, -1.45), {
		"title": "Old World Memory Plinth [Spirit Pond]",
		"quest_item_id": "plinth_west"
	})


# ==============================================================================
# DISTRICT 3 (X = +196..+310, Y = +4.5): UPPER CLOUD-CITADEL & CELESTIAL DOJO
# ==============================================================================
func _build_district_3_upper_citadel_and_celestial_dojo() -> void:
	# 1. Elevated Cloud-Citadel Overlook Promenade (X = +196..+225, Y = +4.5)
	_spawn_machiya_townhouse("UpperPromenadeInn", Vector3(204.5, UPPER_Y, -5.2), 8.2, 2, "tea", true)
	_spawn_market_stall("UpperSkyTeaPavilion", Vector3(214.5, UPPER_Y, -3.65), "tea", "CITADEL TEA")
	_spawn_chochin_lantern_string(Vector3(197.5, UPPER_Y + 4.8, -2.75), Vector3(222.0, UPPER_Y + 5.0, -2.85), 8, 0.50)

	for lx in [199.0, 208.5, 218.5, 226.5, 236.5, 248.0, 260.0, 272.0, 283.5, 290.5]:
		_spawn_toro_lantern(Vector3(lx, UPPER_Y, -2.44))

	_spawn_sakura_or_maple_tree("UpperSakuraW", Vector3(221.5, UPPER_Y, -5.4), 6.2, "sakura")
	_spawn_sakura_or_maple_tree("UpperMapleE", Vector3(286.5, UPPER_Y, -5.4), 6.4, "maple")

	# 2. ORNATE CELESTIAL DOJO COURTYARD (X = +225..+285, Y = +4.5)
	# Grand open-air Dojo Pavilion backdrop kept strictly within Layer 1 (Z = -2.4 .. -8.8)!
	_build_celestial_dojo_pavilion(Vector3(256.0, UPPER_Y, -6.2))

	# Ceremonial entrance & exit Torii framing the Celestial Dojo duel arena
	_spawn_torii_gate("DojoEntryTorii", Vector3(227.5, UPPER_Y, -0.10), 5.4, 5.2, true, 90.0)
	_spawn_torii_gate("DojoExitTorii", Vector3(285.5, UPPER_Y, -0.10), 5.4, 5.2, true, 90.0)

	# Fluttering Crimson-and-Gold Silk Dojo Banners flanking the courtyard!
	var banner_xs := [230.0, 239.0, 248.5, 263.5, 273.0, 282.0]
	for bi in range(banner_xs.size()):
		_spawn_fluttering_dojo_banner(Vector3(float(banner_xs[bi]), UPPER_Y, -2.75), bi)

	# Glowing Bronze Incense Braziers with warm crackling ember light!
	for bzx in [234.5, 245.5, 266.5, 277.5]:
		_spawn_bronze_incense_brazier(Vector3(bzx, UPPER_Y, -2.52))

	# Inlaid sacred bronze-gold Dojo duel circle strictly inside the stone promenade (Z = -2.4..+3.4)
	for r_rad in [2.1, 3.3]:
		var dring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r_rad - 0.055
		tm.outer_radius = r_rad + 0.055
		dring.mesh = tm
		dring.material_override = _gold_ring_mat
		dring.position = Vector3(256.0, UPPER_Y + 0.04, -0.55)
		dring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world_root.add_child(dring)

	# 3. Old World Memory Plinth #2 (X = +232.0, Y = +4.5 — exact quest ID "plinth_east"!)
	_spawn_prop(InteractableProp.PropKind.EDEN_MEMORY_PLINTH, Vector3(232.0, UPPER_Y, -1.45), {
		"title": "Old World Memory Plinth [Celestial Dojo]",
		"quest_item_id": "plinth_east"
	})

	# Bonus Upper Citadel Lacquer Treasure Chest near the Overlook
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(209.0, UPPER_Y, -1.35), {
		"title": "Citadel Tea-Master Chest", "scrap": 24, "credits": 110, "stims": 1
	})

	# Grass/blossom tufts along the Upper Promenade edge
	for wi in range(12):
		_spawn_wildflower_tuft(Vector3(198.0 + float(wi) * 7.8, UPPER_Y, -2.58), wi + 3)


func _build_celestial_dojo_pavilion(pos: Vector3) -> void:
	## Monumental 2-tier Japanese Celestial Dojo Hall framing the Upper Courtyard (X = +256, Y = +4.5)
	var dojo := Node3D.new()
	dojo.name = "CelestialDojoPavilion"
	dojo.position = pos
	_world_root.add_child(dojo)

	# Raised carved stone dojo foundation & wooden engawa veranda (compact depth keeping Z strictly inside Layer 1)
	_create_visual_box("DojoPlinth", Vector3(28.0, 0.85, 5.2), Vector3(0.0, 0.425, 0.0), _stone_shrine_mat, dojo)
	_create_visual_box("DojoEngawa", Vector3(27.0, 0.14, 1.8), Vector3(0.0, 0.90, 2.3), _cedar_warm_mat, dojo)

	# Ground Hall: Shikkui plaster + tall glowing amber Shoji dojo screens + vermilion columns
	_create_visual_box("DojoMainWall", Vector3(25.6, 4.4, 4.2), Vector3(0.0, 3.05, -0.3), _shikkui_plaster_mat, dojo)
	for cx in [-12.2, -8.2, -4.0, 0.0, 4.0, 8.2, 12.2]:
		_create_visual_box("DojoCol_%d" % int(cx * 10), Vector3(0.36, 4.45, 0.36), Vector3(cx, 3.05, 1.85), _vermilion_mat, dojo)
	for wx in [-10.2, -6.1, -2.0, 2.0, 6.1, 10.2]:
		_create_visual_box("DojoShoji_%d" % int(wx * 10), Vector3(3.3, 3.0, 0.15), Vector3(wx, 2.95, 1.82), _shoji_amber_mat, dojo)

	# Sweeping lower Kawara dojo roof
	_spawn_kawara_eave(dojo, Vector3(0.0, 5.45, 0.1), 29.8, 5.4, 0.64)

	# Second Tier Celestial Belfry Gable
	_create_visual_box("DojoUpperWall", Vector3(15.2, 3.4, 3.6), Vector3(0.0, 7.45, -0.4), _cedar_dark_mat, dojo)
	for wx in [-4.4, 0.0, 4.4]:
		_create_visual_box("DojoUpShoji_%d" % int(wx * 10), Vector3(3.4, 2.15, 0.14), Vector3(wx, 7.45, 1.42), _shoji_warm_mat, dojo)
	_spawn_kawara_eave(dojo, Vector3(0.0, 9.35, -0.4), 19.2, 4.8, 0.72)
	_create_visual_box("DojoRidge", Vector3(13.5, 0.55, 0.65), Vector3(0.0, 10.25, -0.4), _kawara_shrine_mat, dojo)
	for sx in [-6.8, 6.8]:
		_create_tapered_cyl("DojoFinial_%d" % int(sx), 0.10, 0.28, 0.92, Vector3(sx, 10.85, -0.4), Vector3(0.0, 0.0, -sx * 2.5), _gold_brass_mat, dojo)

	# Crisp carved wooden Dojo Plaque ("CELESTIAL DOJO")
	_create_visual_box("DojoPlaque", Vector3(5.2, 0.85, 0.16), Vector3(0.0, 5.05, 2.85), _cedar_dark_mat, dojo)
	var lbl := Label3D.new()
	lbl.text = "CELESTIAL DOJO"
	lbl.font_size = 34
	lbl.pixel_size = 0.0062
	lbl.modulate = Color("#ffe8a6")
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.08, 0.04, 0.02, 0.98)
	lbl.shaded = false
	lbl.position = Vector3(0.0, 5.05, 2.96)
	dojo.add_child(lbl)

	# Warm golden courtyard light & subtle volumetric lantern glow spilling across the combat floor
	var d_light := OmniLight3D.new()
	d_light.light_color = Color("#ffab4c")
	d_light.light_energy = 2.15
	d_light.omni_range = 18.0
	d_light.light_volumetric_fog_energy = 0.34
	d_light.position = Vector3(0.0, 4.4, 5.2)
	dojo.add_child(d_light)
	for side_x in [-9.0, 9.0]:
		var ds_l := OmniLight3D.new()
		ds_l.light_color = Color("#ff9638")
		ds_l.light_energy = 1.45
		ds_l.omni_range = 12.0
		ds_l.light_volumetric_fog_energy = 0.18
		ds_l.position = Vector3(side_x, 3.6, 3.4)
		dojo.add_child(ds_l)


func _spawn_fluttering_dojo_banner(pos: Vector3, idx: int) -> void:
	var b_root := Node3D.new()
	b_root.name = "DojoSilkBanner_%d" % idx
	b_root.position = pos
	_world_root.add_child(b_root)
	_create_tapered_cyl("BannerPole", 0.055, 0.075, 4.4, Vector3(0.0, 2.2, 0.0), Vector3.ZERO, _vermilion_mat, b_root)
	_create_tapered_cyl("BannerCap", 0.03, 0.09, 0.16, Vector3(0.0, 4.48, 0.0), Vector3.ZERO, _gold_brass_mat, b_root)
	var cloth := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.88, 2.65)
	cloth.mesh = qm
	cloth.material_override = _dojo_banner_mats[idx % _dojo_banner_mats.size()]
	cloth.position = Vector3(0.46, 2.95, 0.04)
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b_root.add_child(cloth)
	_dojo_banners.append({"node": cloth, "phase": float(idx) * 1.15})


func _spawn_bronze_incense_brazier(pos: Vector3) -> void:
	var bz := Node3D.new()
	bz.name = "BronzeBrazier_%d" % int(pos.x)
	bz.position = pos
	_world_root.add_child(bz)
	_create_tapered_cyl("BrazierBase", 0.34, 0.44, 0.32, Vector3(0.0, 0.16, 0.0), Vector3.ZERO, _stone_shrine_mat, bz)
	_create_tapered_cyl("BrazierStem", 0.16, 0.22, 0.56, Vector3(0.0, 0.58, 0.0), Vector3.ZERO, _dark_iron_mat, bz)
	_create_tapered_cyl("BrazierBowl", 0.48, 0.28, 0.38, Vector3(0.0, 1.02, 0.0), Vector3.ZERO, _gold_brass_mat, bz)
	var ember := _create_tapered_cyl("BrazierCoal", 0.38, 0.32, 0.12, Vector3(0.0, 1.22, 0.0), Vector3.ZERO, _brazier_ember_mat, bz)
	ember.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var lgt := OmniLight3D.new()
	lgt.light_color = Color("#ff7e2e")
	lgt.light_energy = 1.65
	lgt.omni_range = 9.2
	lgt.light_volumetric_fog_energy = 0.32
	lgt.position = Vector3(0.0, 1.65, 0.55)
	bz.add_child(lgt)


# ==============================================================================
# DISTRICT 4 (X = +310..+365, Y = +6.5): 7-TIER CELESTIAL PAGODA & SAKURA SUMMIT
# ==============================================================================
func _build_district_4_summit_pagoda_and_sakura_skytree() -> void:
	var sy := SUMMIT_Y
	# 1. Circular Carved Granite Sanctuary Dais inlaid with glowing sacred golden rings (X = +344.0, Y = +6.5)
	var terrace := _create_tapered_cyl("SanctuaryAltarDais", 5.2, 5.5, 0.18, Vector3(344.0, sy - 0.04, -1.25), Vector3.ZERO, _stone_shrine_mat)
	terrace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for r_rad in [2.1, 3.4, 4.7]:
		var tring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r_rad - 0.075
		tm.outer_radius = r_rad + 0.075
		tring.mesh = tm
		tring.material_override = _gold_ring_mat
		tring.position = Vector3(344.0, sy + 0.055, -1.25)
		tring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world_root.add_child(tring)

	# Grand Approach Vermilion Torii & flanking Stone Toro Lanterns
	_spawn_torii_gate("SummitApproachTorii", Vector3(322.0, sy, -0.10), 5.4, 5.6, true, 90.0)
	for lx in [314.0, 326.5, 335.0, 353.0, 360.5]:
		_spawn_toro_lantern(Vector3(lx, sy, -2.55))
	_spawn_guardian_fox_statue("SummitFoxW", Vector3(332.5, sy, -2.65), true)
	_spawn_guardian_fox_statue("SummitFoxE", Vector3(355.5, sy, -2.65), false)

	# 2. COLOSSAL ANCIENT SAKURA SKY-TREE (X = +344.0, Y = +6.5, Z = -7.0 — Layer 1)
	_build_colossal_sakura_skytree(Vector3(344.0, sy, -7.0))

	# 3. MONUMENTAL 7-TIER CELESTIAL PAGODA rising majestically in Layer 2 (X = +355.5, Y = +5.2, Z = -20.0)
	_build_grand_seven_tier_pagoda(Vector3(355.5, sy - 1.3, -20.0))

	# 4. Seamless Panoramic East Horizon Parapet Overlook (X = +363.2, Y = +6.5 — ZERO dead-end blocking wall!)
	_create_visual_box("SummitEastParapetCurb", Vector3(0.45, 0.36, 7.2), Vector3(363.2, sy + 0.18, 0.55), _stone_shrine_mat)
	_create_visual_box("SummitEastParapetRail", Vector3(0.14, 0.10, 7.0), Vector3(363.2, sy + 0.82, 0.55), _vermilion_mat)
	for pz in [-2.6, 0.5, 3.6]:
		_create_visual_box("SummitEastPost_%d" % int(pz * 10), Vector3(0.16, 0.88, 0.16), Vector3(363.2, sy + 0.44, pz), _vermilion_mat)
		_create_tapered_cyl("SummitEastGib_%d" % int(pz * 10), 0.04, 0.10, 0.18, Vector3(363.2, sy + 0.96, pz), Vector3.ZERO, _gold_brass_mat)
	_spawn_toro_lantern(Vector3(362.0, sy, -2.35))
	_spawn_toro_lantern(Vector3(362.0, sy, 2.85))

	# 5. Controlled Soft Diagonal Golden Twilight Sunbeam Shafts (low alpha 0.12..0.18, ZERO white blowout!)
	var shaft_specs := [
		[Vector3(338.0, sy + 5.6, -3.5), 0.42, 1.75, 13.0, -25.0, 0.13],
		[Vector3(341.2, sy + 6.0, -2.9), 0.52, 2.15, 14.0, -27.0, 0.16],
		[Vector3(344.2, sy + 6.2, -2.6), 0.58, 2.35, 14.5, -26.0, 0.18],
		[Vector3(347.5, sy + 5.7, -3.1), 0.48, 2.00, 13.5, -28.0, 0.14],
		# Subtle secondary sunbeams catching the Grand Climbable Stairway!
		[Vector3(181.0, 7.8, -3.4), 0.45, 1.95, 13.0, -26.0, 0.12],
		[Vector3(186.5, 8.6, -3.2), 0.42, 1.85, 12.5, -27.0, 0.11],
	]
	for si in range(shaft_specs.size()):
		var sh: Array = shaft_specs[si]
		var beam_h: float = float(sh[3])
		var smat := ShaderMaterial.new()
		smat.shader = BEAM_SHADER
		smat.set_shader_parameter("beam_color", Color("#fff0c4"))
		smat.set_shader_parameter("beam_opacity", float(sh[5]))
		smat.set_shader_parameter("beam_intensity", 0.86)
		smat.set_shader_parameter("half_height", beam_h * 0.5)
		smat.set_shader_parameter("fresnel_power", 1.75)
		var cone := MeshInstance3D.new()
		cone.name = "TwilightSunbeam_%d" % si
		var cm := CylinderMesh.new()
		cm.top_radius = float(sh[1])
		cm.bottom_radius = float(sh[2])
		cm.height = beam_h
		cm.radial_segments = 16
		cm.cap_top = false
		cm.cap_bottom = false
		cone.mesh = cm
		cone.material_override = smat
		cone.position = sh[0] as Vector3
		cone.rotation_degrees = Vector3(0.0, 0.0, float(sh[4]))
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_vfx_root.add_child(cone)

	# 6. Interactive Resonance Altar (X = +344.0, Y = +6.5, Z = -1.35 — exact quest hook!)
	var altar := _spawn_prop(InteractableProp.PropKind.EDEN_RESONANCE_ALTAR, Vector3(344.0, sy, -1.35), {
		"title": "Sakura Sky-Tree Resonance Altar"
	})
	if altar != null:
		altar.eden_altar_pulsed.connect(_on_altar_pulsed)

	# Flanking Sakura & Crimson Maple trees framing the Summit vista cleanly
	_spawn_sakura_or_maple_tree("SummitSakuraW", Vector3(316.0, sy, -5.6), 6.5, "sakura")
	_spawn_sakura_or_maple_tree("SummitMapleW", Vector3(329.0, sy, -6.2), 5.8, "maple")
	_spawn_sakura_or_maple_tree("SummitSakuraE", Vector3(361.0, sy, -5.6), 5.6, "sakura")


func _build_grand_seven_tier_pagoda(pos: Vector3) -> void:
	## Monumental 7-Tier Celestial Pagoda soaring ~29m above the Summit Terrace!
	var pag := Node3D.new()
	pag.name = "GrandSevenTierCelestialPagoda"
	pag.position = pos
	_backdrop_root.add_child(pag)

	_create_visual_box("PagBaseLow", Vector3(9.8, 2.8, 9.8), Vector3(0.0, 1.4, 0.0), _stone_wall_mat, pag)
	_create_visual_box("PagBaseTop", Vector3(8.6, 1.0, 8.6), Vector3(0.0, 3.3, 0.0), _stone_shrine_mat, pag)

	var cur_y := 3.8
	for tier in range(7):
		var scale_f := 1.0 - float(tier) * 0.088
		var body_w := 6.6 * scale_f
		var body_h := 2.42 * (1.0 - float(tier) * 0.04)

		_create_visual_box("PagTierBody_%d" % tier, Vector3(body_w, body_h, body_w), Vector3(0.0, cur_y + body_h * 0.5, 0.0), _shikkui_plaster_mat, pag)
		var hw := body_w * 0.48
		for cx in [-hw, hw]:
			for cz in [-hw, hw]:
				_create_visual_box("PagCol_%d_%d_%d" % [tier, int(cx * 10), int(cz * 10)], Vector3(0.28, body_h + 0.08, 0.28), Vector3(cx, cur_y + body_h * 0.5, cz), _vermilion_mat, pag)
		_create_visual_box("PagShojiF_%d" % tier, Vector3(body_w * 0.64, body_h * 0.56, 0.15), Vector3(0.0, cur_y + body_h * 0.52, body_w * 0.506), _shoji_amber_mat, pag)
		_create_visual_box("PagShojiL_%d" % tier, Vector3(0.15, body_h * 0.56, body_w * 0.64), Vector3(-body_w * 0.506, cur_y + body_h * 0.52, 0.0), _shoji_warm_mat, pag)
		_spawn_kawara_eave(pag, Vector3(0.0, cur_y + body_h + 0.16, 0.0), body_w * 1.68, body_w * 1.68, 0.48)
		cur_y += body_h + 0.56

	# Golden bronze Sorin sacred pagoda spire finial
	_create_visual_box("PagSpireBase", Vector3(1.25, 0.62, 1.25), Vector3(0.0, cur_y + 0.30, 0.0), _kawara_shrine_mat, pag)
	_create_tapered_cyl("PagSorinSpire", 0.07, 0.30, 5.2, Vector3(0.0, cur_y + 3.0, 0.0), Vector3.ZERO, _gold_brass_mat, pag)
	for ri in range(5):
		var sr := MeshInstance3D.new()
		var stm := TorusMesh.new()
		stm.inner_radius = 0.30 - float(ri) * 0.03
		stm.outer_radius = 0.39 - float(ri) * 0.03
		sr.mesh = stm
		sr.material_override = _gold_brass_mat
		sr.position = Vector3(0.0, cur_y + 1.35 + float(ri) * 0.54, 0.0)
		sr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pag.add_child(sr)
	# Warm golden multi-tier practical twilight illumination crowning the 7-Tier Summit Pagoda!
	for p_tier_y in [6.5, 13.5, 20.5]:
		var pl := OmniLight3D.new()
		pl.light_color = Color("#ffa647")
		pl.light_energy = 1.95
		pl.omni_range = 18.0
		pl.light_volumetric_fog_energy = 0.25
		pl.shadow_enabled = false
		pl.position = Vector3(0.0, float(p_tier_y), 5.2)
		pag.add_child(pl)


# ==============================================================================
# PART 4: UPGRADED TOWNSFOLK (LOWER + UPPER) & LIVING JAPANESE FOLKLORE CREATURES
# ==============================================================================
func _build_cloudhaven_townsfolk() -> void:
	## 12 upgraded kimono/yukata townsfolk, merchants & shrine keepers strolling
	## across BOTH the Lower Cloud-Market AND the new Upper Cloud-Citadel Promenade!
	var specs := [
		# Lower District (Y = 0.0)
		["town_sakura_1", "Hana", "Cloudhaven Stroller", "cloud_kimono_sakura", Vector3(4.5, 0.04, -2.62), 3.0, "Golden twilight above the clouds feels like a dream.", Color("#ffd1e0")],
		["town_lantern_1", "Kenji", "Lantern Keeper", "cloud_lantern_bearer", Vector3(12.2, 0.04, -2.72), 2.4, "Paper chochin lit for the dusk breeze!", Color("#ffc270")],
		["town_yukata_1", "Ren", "Canal Poet", "cloud_yukata_indigo", Vector3(34.8, 0.04, -2.64), 2.8, "Watch the golden sky-koi circle the bathhouse eaves!", Color("#b8d4ff")],
		["town_merchant_1", "Taro", "Sky-Ramen Chef", "cloud_merchant_tea", Vector3(49.4, 0.04, -2.60), 1.6, "Hot broth and mountain bamboo — even the Tanuki loves it!", Color("#ffba78")],
		["town_shrine_1", "Aoi", "Shrine Attendant", "cloud_shrine_attendant", Vector3(58.4, 0.04, -2.70), 2.2, "Archivist Lyra waits ahead by the archive pavilion.", Color("#ffe0b8")],
		["town_scholar_1", "Master Haru", "Cloud Scholar", "cloud_elder_scholar", Vector3(73.2, 0.04, -2.76), 2.6, "Climb the Grand Stairway past Spirit Pond to see the Upper Citadel.", Color("#d4e8bf")],
		["town_sakura_2", "Mei", "Bathhouse Guest", "cloud_kimono_sakura", Vector3(86.2, 0.04, -2.66), 3.0, "Warm cedar steam from Dogo Sky-Bathhouse melts every worry.", Color("#ffd1e0")],
		["town_lantern_2", "Sora-Maru", "Mask Artisan", "cloud_lantern_bearer", Vector3(99.5, 0.04, -2.62), 2.2, "A winged Tengu Blademaster has claimed the Upper Celestial Dojo!", Color("#ffc270")],
		# Upper Cloud-Citadel Promenade (Y = +4.5) & Summit Approach (Y = +6.5)
		["town_upper_sakura", "Yuki", "Citadel Stroller", "cloud_kimono_sakura", Vector3(203.5, UPPER_Y + 0.04, -2.64), 3.0, "From up here you can see all six tiers of the sky-city!", Color("#ffd1e0")],
		["town_upper_yukata", "Kaito", "Cloud Calligrapher", "cloud_yukata_indigo", Vector3(216.0, UPPER_Y + 0.04, -2.68), 2.6, "Careful ahead — the Celestial Dojo rings with steel!", Color("#b8d4ff")],
		["town_summit_shrine", "Satsuki", "Summit Shrine Maiden", "cloud_shrine_attendant", Vector3(317.5, SUMMIT_Y + 0.04, -2.66), 2.4, "The 7-Tier Celestial Pagoda has stood here for five centuries.", Color("#ffe0b8")],
		["town_summit_scholar", "Elder Jin", "Sky-Tree Keeper", "cloud_elder_scholar", Vector3(329.5, SUMMIT_Y + 0.04, -2.72), 2.2, "White Kitsune gather whenever the ancient Sakura awakens.", Color("#d4e8bf")],
	]
	for idx in range(specs.size()):
		var sp: Array = specs[idx]
		var npc := NPC_CONTACT_SCRIPT.new() as NPCContact
		npc.name = "CloudhavenNPC_%s" % str(sp[0])
		_entities_root.add_child(npc)
		npc.setup_npc(str(sp[0]), str(sp[1]), str(sp[2]), sp[4] as Vector3, {
			"ambient": true,
			"archetype": str(sp[3]),
			"variant": idx,
			"patrol_radius": float(sp[5]),
			"bubble_text": str(sp[6]),
			"talk_line": str(sp[6]),
			"flip_h": (idx % 2 == 1),
			"rim_color": sp[7] as Color,
		})
		npc.dialogue_requested.connect(func(n: Node3D) -> void: npc_dialogue_requested.emit(n))


func _build_folklore_creatures() -> void:
	## Visual Rescue Overhaul 1 (Part 4): Abundant living Japanese twilight sky & street creatures
	## strictly respecting the camera exclusion zone (sky life Z <= -6.0, grounded creatures Z <= -2.4)!

	# 1. White Kitsune Spirit Foxes (7 foxes with soft warm twilight rim glow near shrines, Torii & stairs)
	var kitsune_specs := [
		["Kitsune_Arrival", Vector3(8.2, 0.03, -2.42), 2.8, false, true],
		["Kitsune_BridgeEast", Vector3(31.2, 0.03, -2.46), 2.4, true, false],
		["Kitsune_Bathhouse", Vector3(74.8, 0.03, -2.48), 2.6, false, true],
		["Kitsune_SpiritPond", Vector3(120.2, 0.03, -2.48), 2.8, true, true],
		["Kitsune_StairMid", Vector3(182.5, 2.28, -2.45), 1.8, false, true],
		["Kitsune_UpperCitadel", Vector3(211.5, UPPER_Y + 0.03, -2.48), 2.8, false, true],
		["Kitsune_SummitSakura", Vector3(338.0, SUMMIT_Y + 0.03, -2.52), 3.0, true, true],
	]
	for ks in kitsune_specs:
		_spawn_creature(str(ks[0]), "creature_kitsune", ks[1] as Vector3, {
			"mode": "patrol", "patrol_radius": float(ks[2]), "speed": 1.6,
			"flip_h": bool(ks[3]), "rim_color": Color("#ffba70"), "with_light": bool(ks[4])
		})

	# 2. Luminous Ribbon-Tailed Sky-Koi Schools (18 spirit fish in gold, vermilion & luminous cyan!)
	#    Strictly Z = -6.2 .. -14.5 between Layer 1 & Layer 2 eaves, around Bridge, Bathhouse, Dojo & Pagoda!
	var koi_gold := Color(1.50, 1.24, 0.70, 0.94)
	var koi_verm := Color(1.55, 0.72, 0.52, 0.92)
	var koi_cyan := Color(0.68, 1.48, 1.52, 0.92)
	var koi_specs := [
		# Arrival & Canal Drum Bridge school
		["SkyKoi_BridgeA", Vector3(16.0, 5.2, -6.8), 5.4, 0.48, 0.0, koi_gold, Color("#ffbf52"), true],
		["SkyKoi_BridgeB", Vector3(22.5, 6.4, -8.2), 6.0, 0.55, 1.6, koi_cyan, Color("#5ce8e0"), false],
		["SkyKoi_BridgeC", Vector3(28.0, 4.8, -7.2), 5.0, 0.44, 3.1, koi_verm, Color("#ff7648"), false],
		# Lantern Market & Dogo Sky-Bathhouse swirling school
		["SkyKoi_MarketA", Vector3(52.0, 5.8, -7.5), 5.6, 0.50, 0.7, koi_gold, Color("#ffbf52"), false],
		["SkyKoi_BathhouseA", Vector3(76.5, 4.8, -6.5), 5.0, 0.46, 0.0, koi_gold, Color("#ffbf52"), true],
		["SkyKoi_BathhouseB", Vector3(82.0, 6.4, -7.8), 5.8, 0.56, 1.9, koi_verm, Color("#ff7648"), true],
		["SkyKoi_BathhouseC", Vector3(88.5, 5.4, -6.8), 5.2, 0.48, 3.7, koi_cyan, Color("#5ce8e0"), false],
		["SkyKoi_BathhouseD", Vector3(95.0, 7.6, -10.4), 6.6, 0.62, 5.0, koi_gold, Color("#ffbf52"), false],
		# Spirit Pond & Grand Stairway ascending school
		["SkyKoi_PondA", Vector3(136.0, 4.4, -7.2), 6.2, 0.50, 0.4, koi_cyan, Color("#5ce8e0"), true],
		["SkyKoi_PondB", Vector3(148.0, 5.6, -8.8), 6.4, 0.52, 2.5, koi_gold, Color("#ffbf52"), false],
		["SkyKoi_StairwayA", Vector3(178.5, 5.4, -6.8), 5.0, 0.45, 1.0, koi_verm, Color("#ff7648"), true],
		["SkyKoi_StairwayB", Vector3(190.5, 7.4, -7.6), 5.4, 0.50, 3.4, koi_gold, Color("#ffbf52"), false],
		# Upper Citadel & Celestial Dojo eaves school
		["SkyKoi_DojoA", Vector3(244.0, UPPER_Y + 5.8, -7.4), 6.0, 0.52, 0.9, koi_gold, Color("#ffbf52"), true],
		["SkyKoi_DojoB", Vector3(264.0, UPPER_Y + 6.6, -8.6), 6.4, 0.56, 2.9, koi_cyan, Color("#5ce8e0"), false],
		["SkyKoi_DojoC", Vector3(282.0, UPPER_Y + 5.2, -7.2), 5.2, 0.46, 4.4, koi_verm, Color("#ff7648"), false],
		# Summit Pagoda & Colossal Sakura Sky-Tree circling school
		["SkyKoi_SummitA", Vector3(336.0, SUMMIT_Y + 5.2, -7.2), 5.8, 0.55, 0.6, koi_gold, Color("#ffbf52"), true],
		["SkyKoi_SummitB", Vector3(348.0, SUMMIT_Y + 7.4, -9.2), 6.5, 0.62, 2.4, koi_verm, Color("#ff7648"), true],
		["SkyKoi_SummitC", Vector3(356.0, SUMMIT_Y + 9.2, -11.5), 7.2, 0.65, 4.3, koi_cyan, Color("#5ce8e0"), false],
	]
	for sk in koi_specs:
		_spawn_creature(str(sk[0]), "creature_sky_koi", sk[1] as Vector3, {
			"mode": "swim", "patrol_radius": float(sk[2]), "bob_amp": float(sk[3]),
			"phase": float(sk[4]), "speed": 1.18, "tint_modulate": sk[5] as Color,
			"light_color": sk[6] as Color, "with_light": bool(sk[7]), "pixel_size": 0.032
		})

	# 3. Flocks of Glowing Origami Spirit Cranes & White Herons soaring across Z = -10..-36!
	var crane_specs := [
		["OrigamiCrane_0", Vector3(12.0, 9.2, -12.0), 1.0, 75.0, 0.0, 2.5],
		["OrigamiCrane_1", Vector3(22.0, 10.6, -15.5), 1.0, 78.0, 0.4, 2.5],
		["OrigamiCrane_2", Vector3(48.0, 8.8, -11.8), 1.0, 76.0, 1.2, 2.6],
		["OrigamiCrane_3", Vector3(84.0, 11.4, -18.5), -1.0, 84.0, 2.1, 2.4],
		["OrigamiCrane_4", Vector3(92.0, 12.2, -21.0), -1.0, 84.0, 2.4, 2.4],
		["OrigamiCrane_5", Vector3(125.0, 10.4, -14.2), -1.0, 80.0, 1.4, 2.6],
		["OrigamiCrane_6", Vector3(156.0, 13.0, -24.5), 1.0, 92.0, 3.1, 2.2],
		["OrigamiCrane_7", Vector3(185.0, 12.2, -12.0), 1.0, 82.0, 2.7, 2.7],
		["OrigamiCrane_8", Vector3(196.0, 13.6, -16.5), 1.0, 85.0, 3.0, 2.7],
		["OrigamiCrane_9", Vector3(235.0, 14.8, -19.0), -1.0, 88.0, 0.8, 2.5],
		["OrigamiCrane_10", Vector3(255.0, 13.8, -13.6), -1.0, 85.0, 1.1, 2.5],
		["OrigamiCrane_11", Vector3(284.0, 16.4, -26.0), 1.0, 94.0, 2.2, 2.3],
		["OrigamiCrane_12", Vector3(315.0, 15.6, -14.8), 1.0, 90.0, 1.7, 2.6],
		["OrigamiCrane_13", Vector3(332.0, 17.0, -18.5), 1.0, 92.0, 2.0, 2.6],
		["OrigamiCrane_14", Vector3(352.0, 18.2, -22.0), -1.0, 95.0, 3.5, 2.4],
		["OrigamiCrane_15", Vector3(362.0, 19.8, -32.0), -1.0, 105.0, 4.1, 2.2],
	]
	for cr in crane_specs:
		_spawn_creature(str(cr[0]), "creature_crane", cr[1] as Vector3, {
			"mode": "glide", "flip_h": float(cr[2]) < 0.0, "glide_span": float(cr[3]),
			"phase": float(cr[4]), "speed": float(cr[5]), "bob_amp": 0.58,
			"tint_modulate": Color(1.24, 1.20, 1.14, 0.94)
		})

	# 4. Playful Leaf-Hatted Tanuki (5 lounging near stalls, teahouses & bathhouse!)
	var tanuki_specs := [
		["Tanuki_ArrivalTeahouse", Vector3(4.6, 0.02, -2.55), false],
		["Tanuki_MarketStall", Vector3(46.6, 0.02, -2.62), false],
		["Tanuki_Bathhouse", Vector3(90.8, 0.02, -2.58), true],
		["Tanuki_UpperTea", Vector3(207.2, UPPER_Y + 0.02, -2.62), true],
		["Tanuki_SummitApproach", Vector3(314.8, SUMMIT_Y + 0.02, -2.58), false],
	]
	for tn in tanuki_specs:
		_spawn_creature(str(tn[0]), "creature_tanuki", tn[1] as Vector3, {
			"mode": "idle_bob", "bob_amp": 0.0, "flip_h": bool(tn[2]), "rim_color": Color("#ffba72")
		})

	# 5. Shy Emerald Pond & Canal Kappa (4 peeking beside waterlines!)
	var kappa_specs := [
		["Kappa_CanalWest", Vector3(17.6, -0.02, -3.15), false, 1.2],
		["Kappa_CanalEast", Vector3(26.4, -0.02, -3.15), true, 1.4],
		["Kappa_SpiritPondW", Vector3(127.2, -0.02, -3.05), false, 1.3],
		["Kappa_SpiritPondE", Vector3(153.5, -0.02, -3.05), true, 1.5],
	]
	for kp in kappa_specs:
		_spawn_creature(str(kp[0]), "creature_kappa", kp[1] as Vector3, {
			"mode": "idle_bob", "bob_amp": 0.03, "bob_freq": float(kp[3]),
			"flip_h": bool(kp[2]), "rim_color": Color("#7ef5dc")
		})

	# 6. Luminescent Kodama Tree & Shadow Spirits (10 softly glowing jade-ivory wisps in twilight shadows!)
	var kodama_positions := [
		Vector3(-11.5, 0.12, -3.25),
		Vector3(14.6, 0.10, -3.45),
		Vector3(61.5, 0.12, -3.45),
		Vector3(111.8, 0.12, -3.25),
		Vector3(137.8, 0.10, -3.25),
		Vector3(169.5, 0.25, -3.45),
		Vector3(221.2, UPPER_Y + 0.12, -3.45),
		Vector3(339.2, SUMMIT_Y + 0.15, -4.15),
		Vector3(344.2, SUMMIT_Y + 0.25, -4.55),
		Vector3(348.8, SUMMIT_Y + 0.15, -4.20),
	]
	for ki in range(kodama_positions.size()):
		_spawn_creature("Kodama_%d" % ki, "creature_kodama", kodama_positions[ki], {
			"mode": "idle_bob", "bob_amp": 0.11, "bob_freq": 1.8 + float(ki) * 0.18,
			"phase": float(ki) * 1.3, "with_light": (ki % 2 == 0)
		})


func _spawn_creature(cname: String, c_type: String, pos: Vector3, opts: Dictionary) -> CloudhavenCreature:
	var cr := CREATURE_SCRIPT.new() as CloudhavenCreature
	cr.name = cname
	_creatures_root.add_child(cr)
	cr.setup_creature(c_type, pos, opts)
	return cr


# ==============================================================================
# PART 5: TRUE CLOSE-QUARTERS MELEE DUELISTS (SHRINE RONIN & TENGU BLADEMASTER)
# ==============================================================================
func _build_zone4_melee_duelists() -> void:
	## 90% close-quarters choreographed melee swordplay (ZERO ranged-only spam!):
	## - Spirit Pond Guard (clamped X = 124..160, Y = 0.0): Shrine Ronin
	## - Upper Celestial Dojo Courtyard (clamped X = 230..282, Y = +4.5):
	##     1) Winged Tengu Blademaster (crimson-masked sword duelist)
	##     2) Corrupted Shrine Ronin (katana duelist)
	##     3) 1 Hovering Spirit Lantern Wisp (hackable [Q] support unit)
	var qm := get_node_or_null("/root/QuestManager")
	var purged_list: Array = qm.get("eden_trespassers_purged") if qm != null else []

	if not purged_list.has("eden_enforcer_mid"):
		_spawn_melee_duelist("eden_enforcer_mid", "shrine_ronin", Vector3(140.0, 0.0, -0.3), POND_CLAMP_MIN_X, POND_CLAMP_MAX_X)
	if not purged_list.has("eden_tengu_dojo"):
		_spawn_melee_duelist("eden_tengu_dojo", "tengu_blademaster", Vector3(252.0, UPPER_Y, -0.3), DOJO_CLAMP_MIN_X, DOJO_CLAMP_MAX_X)
	if not purged_list.has("eden_ronin_dojo"):
		_spawn_melee_duelist("eden_ronin_dojo", "shrine_ronin", Vector3(259.5, UPPER_Y, -0.3), DOJO_CLAMP_MIN_X, DOJO_CLAMP_MAX_X)
	if not purged_list.has("eden_drone_west"):
		_spawn_spirit_lantern_wisp("eden_drone_west", Vector3(262.8, UPPER_Y + 2.25, -0.3), DOJO_CLAMP_MIN_X, DOJO_CLAMP_MAX_X)


func _spawn_melee_duelist(enemy_id: String, arch: String, pos: Vector3, min_x: float, max_x: float) -> void:
	var duelist := ENEMY_ENFORCER_SCRIPT.new() as EnemyEnforcer
	duelist.name = "CloudhavenDuelist_%s_%s" % [arch, enemy_id]
	duelist.enemy_archetype = arch
	duelist.position = pos
	_entities_root.add_child(duelist)
	duelist.set_patrol_bounds(min_x, max_x)
	duelist.add_to_group("eden_trespassers")
	duelist.set_meta("eden_enemy_id", enemy_id)
	if duelist.health != null:
		duelist.health.died.connect(func() -> void: _on_eden_trespasser_died(enemy_id, duelist.global_position), CONNECT_ONE_SHOT)


func _spawn_spirit_lantern_wisp(enemy_id: String, pos: Vector3, min_x: float, max_x: float) -> void:
	var wisp := ENEMY_DRONE_SCRIPT.new() as EnemyDrone
	wisp.name = "CloudhavenSpiritWisp_%s" % enemy_id
	wisp.enemy_archetype = "spirit_wisp"
	wisp.position = pos
	_entities_root.add_child(wisp)
	wisp.set_patrol_bounds(min_x, max_x)
	wisp.add_to_group("eden_trespassers")
	wisp.set_meta("eden_enemy_id", enemy_id)
	if wisp.health != null:
		wisp.health.died.connect(func() -> void: _on_eden_trespasser_died(enemy_id, wisp.global_position), CONNECT_ONE_SHOT)


func _on_eden_trespasser_died(enemy_id: String, world_pos: Vector3) -> void:
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("register_eden_trespasser_purged"):
		qm.call("register_eden_trespasser_purged", enemy_id, world_pos)


# ==============================================================================
# LAYERED TWILIGHT ANIME SKY-CITY WEATHER (PETALS, LANTERN EMBERS, CLOUD MIST)
# ==============================================================================
func _build_twilight_sky_city_weather() -> void:
	# 1. Slow High-Altitude Drifting Mist Wisps strictly in far aerial gaps (Z = -58..-94 — NEVER in camera exclusion zone!)
	var wisp_specs := [
		[-12.0, 12.0, -58.0, 56.0, 14.0, 0.24],
		[92.0, 13.5, -60.0, 62.0, 15.0, 0.22],
		[192.0, 15.5, -59.0, 64.0, 15.5, 0.23],
		[292.0, 18.0, -61.0, 66.0, 16.0, 0.20],
		[380.0, 19.5, -60.0, 68.0, 16.0, 0.21],
		[45.0, 16.0, -92.0, 76.0, 18.0, 0.16],
		[210.0, 20.0, -94.0, 82.0, 19.0, 0.15],
		[365.0, 22.5, -93.0, 80.0, 18.5, 0.16],
	]
	for wi in range(wisp_specs.size()):
		var ws: Array = wisp_specs[wi]
		var q := MeshInstance3D.new()
		q.name = "HighAltitudeMistWisp_%d" % wi
		var qm := QuadMesh.new()
		qm.size = Vector2(float(ws[3]), float(ws[4]))
		q.mesh = qm
		q.material_override = _mist_wisp_mat
		q.position = Vector3(float(ws[0]), float(ws[1]), float(ws[2]))
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_vfx_root.add_child(q)
		_mist_wisps.append({"node": q, "base_x": float(ws[0]), "base_y": float(ws[1]), "speed": float(ws[5]), "phase": float(wi) * 1.1})

	if DisplayServer.get_name() == "headless":
		return

	# 2. Drifting Golden-Rim Sakura Petals spanning Lower & Mid Districts (X = -15..+195)
	_spawn_sakura_petal_emitter("CloudhavenPetalsLower", Vector3(85.0, 6.2, -2.5), Vector3(95.0, 5.5, 7.5), 185)
	# 3. Drifting Sakura Petals spanning Upper Cloud-Citadel & Summit (X = +195..+365)
	_spawn_sakura_petal_emitter("CloudhavenPetalsUpper", Vector3(280.0, 11.5, -2.5), Vector3(85.0, 6.0, 7.5), 175)

	# 4. Warm Rising Lantern Embers floating upward across the twilight sky-city!
	var embers := GPUParticles3D.new()
	embers.name = "TwilightLanternEmbers"
	embers.amount = 180
	embers.lifetime = 5.6
	embers.preprocess = 4.2
	embers.visibility_aabb = AABB(Vector3(-195, -4, -18), Vector3(390, 26, 32))
	var eproc := ParticleProcessMaterial.new()
	eproc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	eproc.emission_box_extents = Vector3(185.0, 4.5, 9.0)
	eproc.direction = Vector3(0.16, 0.92, 0.04)
	eproc.spread = 36.0
	eproc.gravity = Vector3(0.04, 0.12, 0.0)
	eproc.initial_velocity_min = 0.22
	eproc.initial_velocity_max = 0.56
	embers.process_material = eproc
	var emesh := QuadMesh.new()
	emesh.size = Vector2(0.09, 0.09)
	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	emat.albedo_color = Color("#ffcf75")
	emat.emission_enabled = true
	emat.emission = Color("#ff9838")
	emat.emission_energy_multiplier = 1.65
	emesh.material = emat
	embers.draw_pass_1 = emesh
	embers.position = Vector3(175.0, 5.2, -3.5)
	_vfx_root.add_child(embers)

	# 5. Cascading Pink-and-Gold Sakura Petals swirling down from the Colossal Summit Sky-Tree (X = +344, Y = +6.5)
	var sky_petals := GPUParticles3D.new()
	sky_petals.name = "SummitSkyTreePetals"
	sky_petals.amount = 140
	sky_petals.lifetime = 7.4
	sky_petals.preprocess = 5.0
	sky_petals.visibility_aabb = AABB(Vector3(-18, -2, -12), Vector3(36, 24, 24))
	var sproc := ParticleProcessMaterial.new()
	sproc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sproc.emission_box_extents = Vector3(11.5, 2.4, 5.2)
	sproc.direction = Vector3(0.32, -0.82, 0.15)
	sproc.spread = 24.0
	sproc.gravity = Vector3(0.08, -0.26, 0.0)
	sproc.initial_velocity_min = 0.40
	sproc.initial_velocity_max = 0.90
	sky_petals.process_material = sproc
	var smesh := QuadMesh.new()
	smesh.size = Vector2(0.17, 0.11)
	var spmat := StandardMaterial3D.new()
	spmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	spmat.albedo_color = Color("#ffdae8")
	spmat.emission_enabled = true
	spmat.emission = Color("#ffbf85")
	spmat.emission_energy_multiplier = 0.72
	smesh.material = spmat
	sky_petals.draw_pass_1 = smesh
	sky_petals.position = Vector3(344.0, SUMMIT_Y + 12.2, -3.6)
	_vfx_root.add_child(sky_petals)


func _spawn_sakura_petal_emitter(ename: String, pos: Vector3, extents: Vector3, amt: int) -> void:
	var petals := GPUParticles3D.new()
	petals.name = ename
	petals.amount = amt
	petals.lifetime = 6.8
	petals.preprocess = 5.0
	petals.visibility_aabb = AABB(-extents - Vector3(10, 6, 8), extents * 2.0 + Vector3(20, 14, 16))
	var pproc := ParticleProcessMaterial.new()
	pproc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pproc.emission_box_extents = extents
	pproc.direction = Vector3(0.75, -0.42, 0.10)
	pproc.spread = 28.0
	pproc.gravity = Vector3(0.18, -0.22, 0.0)
	pproc.initial_velocity_min = 0.35
	pproc.initial_velocity_max = 0.88
	pproc.angular_velocity_min = -55.0
	pproc.angular_velocity_max = 55.0
	petals.process_material = pproc
	var pmesh := QuadMesh.new()
	pmesh.size = Vector2(0.15, 0.10)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pmat.albedo_color = Color("#ffd4e3")
	pmat.emission_enabled = true
	pmat.emission = Color("#ffb98a")
	pmat.emission_energy_multiplier = 0.55
	pmesh.material = pmat
	petals.draw_pass_1 = pmesh
	petals.position = pos
	_vfx_root.add_child(petals)


# ==============================================================================
# ARCHITECTURAL & NATURAL BUILDER HELPERS (DRUM BRIDGE, BATHHOUSE, KIOSK, TREES)
# ==============================================================================
func _build_vermilion_drum_bridge(center_x: float) -> void:
	var bridge := Node3D.new()
	bridge.name = "VermilionTaikobashiBridge"
	bridge.position = Vector3(center_x, 0.0, -0.35)
	_world_root.add_child(bridge)

	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		_create_visual_box("BridgeAbut_%d" % int(side), Vector3(1.5, 0.82, 4.1), Vector3(side * 5.25, -0.18, 0.0), _stone_wall_mat, bridge)
		_create_visual_box("BridgePost_%d" % int(side), Vector3(0.36, 1.48, 0.36), Vector3(side * 4.88, 0.74, -1.96), _vermilion_mat, bridge)
		_create_tapered_cyl("BridgeGiboshi_%d" % int(side), 0.06, 0.16, 0.28, Vector3(side * 4.88, 1.62, -1.96), Vector3.ZERO, _gold_brass_mat, bridge)
		_create_visual_box("BridgeLantern_%d" % int(side), Vector3(0.28, 0.36, 0.28), Vector3(side * 4.88, 1.24, -1.58), _lantern_cream_mat, bridge)
		var bl := OmniLight3D.new()
		bl.light_color = Color("#ffb254")
		bl.light_energy = 1.65
		bl.omni_range = 10.5
		bl.light_volumetric_fog_energy = 0.28
		bl.position = Vector3(side * 4.88, 1.48, -1.10)
		bridge.add_child(bl)

	# Soft turquoise canal water bounce light illuminating the red vermilion bridge underside & stone quays!
	var canal_bounce := OmniLight3D.new()
	canal_bounce.light_color = Color("#24d4c8")
	canal_bounce.light_energy = 1.35
	canal_bounce.omni_range = 11.5
	canal_bounce.light_volumetric_fog_energy = 0.22
	canal_bounce.position = Vector3(0.0, 0.35, -2.2)
	bridge.add_child(canal_bounce)

	var deck_spans := [
		[-4.2, 0.14, 2.35, 8.2],
		[-2.1, 0.40, 2.25, 5.4],
		[0.0, 0.52, 2.25, 0.0],
		[2.1, 0.40, 2.25, -5.4],
		[4.2, 0.14, 2.35, -8.2],
	]
	for si in range(deck_spans.size()):
		var ds: Array = deck_spans[si]
		var sx := float(ds[0])
		var sy := float(ds[1])
		var sw := float(ds[2])
		var rot_z := float(ds[3])

		var seg_body := StaticBody3D.new()
		seg_body.name = "TaikobashiDeck_%d" % si
		seg_body.collision_layer = 1
		seg_body.collision_mask = 0
		seg_body.position = Vector3(sx, sy - 0.12, 0.0)
		seg_body.rotation_degrees = Vector3(0.0, 0.0, rot_z)
		bridge.add_child(seg_body)
		_add_collider_box(seg_body, Vector3(sw + 0.18, 0.24, 3.85), Vector3.ZERO)

		var deck_vis := _create_visual_box("DeckPlank_%d" % si, Vector3(sw + 0.10, 0.20, 3.72), Vector3.ZERO, _cedar_warm_mat, seg_body)
		deck_vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_create_visual_box("ArchGirderBack_%d" % si, Vector3(sw + 0.14, 0.34, 0.26), Vector3(0.0, -0.22, -1.78), _vermilion_mat, seg_body)
		_create_visual_box("ArchGirderFront_%d" % si, Vector3(sw + 0.14, 0.34, 0.26), Vector3(0.0, -0.22, 1.78), _vermilion_mat, seg_body)
		_create_visual_box("TopRail_%d" % si, Vector3(sw + 0.16, 0.12, 0.14), Vector3(0.0, 1.02, -1.96), _vermilion_mat, seg_body)
		_create_visual_box("MidRail_%d" % si, Vector3(sw + 0.14, 0.07, 0.09), Vector3(0.0, 0.56, -1.96), _vermilion_mat, seg_body)
		_create_visual_box("RailPost_%d" % si, Vector3(0.13, 1.04, 0.13), Vector3(-sw * 0.44, 0.52, -1.96), _vermilion_mat, seg_body)
		if si == 2:
			_create_tapered_cyl("CrestGiboshi", 0.04, 0.11, 0.20, Vector3(0.0, 1.18, -1.96), Vector3.ZERO, _gold_brass_mat, seg_body)


func _build_grand_sky_bathhouse(pos: Vector3) -> void:
	## Iconic 4-tier Dogo Onsen / Spirited Away-inspired Sky-Bathhouse facade with ornate eaves & rising steam!
	var bh := Node3D.new()
	bh.name = "GrandSkyBathhouse"
	bh.position = pos
	_world_root.add_child(bh)

	_create_visual_box("BH_Plinth", Vector3(17.4, 0.65, 5.0), Vector3(0.0, 0.325, 0.0), _stone_wall_mat, bh)

	# TIER 1 (kept compact in Z so Bathhouse sits cleanly inside Layer 1 Z = -2.4 .. -8.8!)
	_create_visual_box("BH_T1_Wall", Vector3(16.4, 3.5, 4.4), Vector3(0.0, 2.40, -0.1), _shikkui_plaster_mat, bh)
	for sx in [-7.8, -5.0, -2.1, 2.1, 5.0, 7.8]:
		_create_visual_box("BH_T1_Col_%d" % int(sx * 10), Vector3(0.32, 3.55, 0.32), Vector3(sx, 2.40, 2.15), _vermilion_mat, bh)
	for wx in [-6.4, -3.5, 3.5, 6.4]:
		_create_visual_box("BH_T1_Shoji_%d" % int(wx * 10), Vector3(2.25, 2.1, 0.14), Vector3(wx, 2.35, 2.12), _shoji_warm_mat, bh)
	_create_visual_box("BH_DoorGlow", Vector3(3.6, 2.65, 0.16), Vector3(0.0, 2.0, 2.08), _shoji_amber_mat, bh)
	var noren := MeshInstance3D.new()
	var nq := QuadMesh.new()
	nq.size = Vector2(3.55, 1.55)
	noren.mesh = nq
	noren.material_override = _noren_mats["bathhouse"]
	noren.position = Vector3(0.0, 2.75, 2.34)
	noren.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bh.add_child(noren)
	_spawn_kawara_eave(bh, Vector3(0.0, 4.15, 1.9), 5.8, 1.9, 0.44)
	for lx in [-2.4, 2.4]:
		_spawn_hanging_chochin(bh, Vector3(lx, 3.35, 2.65), true)
	_spawn_kawara_eave(bh, Vector3(0.0, 4.25, 0.0), 19.0, 5.4, 0.54)

	# TIER 2: Cantilevered vermilion balcony & glowing amber Shoji
	_create_visual_box("BH_T2_Wall", Vector3(14.2, 3.3, 4.0), Vector3(0.0, 6.15, -0.2), _cedar_dark_mat, bh)
	_create_visual_box("BH_T2_BalDeck", Vector3(15.6, 0.18, 1.2), Vector3(0.0, 4.62, 2.05), _cedar_warm_mat, bh)
	_create_visual_box("BH_T2_BalRail", Vector3(15.6, 0.10, 0.12), Vector3(0.0, 5.45, 2.58), _vermilion_mat, bh)
	for bx in [-7.4, -4.9, -2.4, 0.0, 2.4, 4.9, 7.4]:
		_create_visual_box("BH_T2_Post_%d" % int(bx * 10), Vector3(0.16, 0.92, 0.16), Vector3(bx, 5.05, 2.58), _vermilion_mat, bh)
	for wx in [-5.1, -1.7, 1.7, 5.1]:
		_create_visual_box("BH_T2_Shoji_%d" % int(wx * 10), Vector3(2.75, 2.30, 0.14), Vector3(wx, 6.10, 1.82), _shoji_amber_mat, bh)
	_spawn_kawara_eave(bh, Vector3(0.0, 7.95, -0.15), 17.2, 5.0, 0.58)

	# TIER 3: Ornate imperial gable hall
	_create_visual_box("BH_T3_Wall", Vector3(10.2, 2.95, 3.4), Vector3(0.0, 9.70, -0.25), _shikkui_plaster_mat, bh)
	for wx in [-3.1, 0.0, 3.1]:
		_create_visual_box("BH_T3_Shoji_%d" % int(wx * 10), Vector3(2.25, 1.95, 0.14), Vector3(wx, 9.70, 1.48), _shoji_amber_mat, bh)
	_spawn_kawara_eave(bh, Vector3(0.0, 11.35, -0.25), 13.4, 4.6, 0.65)

	# TIER 4: Dogo Onsen Shinrokaku red-glass turret pavilion crowning the roof!
	_create_visual_box("BH_T4_Turret", Vector3(4.6, 2.4, 2.8), Vector3(0.0, 12.9, -0.25), _vermilion_mat, bh)
	_create_visual_box("BH_T4_Glow", Vector3(3.2, 1.5, 0.16), Vector3(0.0, 12.9, 1.18), _shoji_amber_mat, bh)
	_spawn_kawara_eave(bh, Vector3(0.0, 14.3, -0.25), 6.8, 3.8, 0.55)
	_create_tapered_cyl("BH_EgretFinial", 0.06, 0.24, 1.15, Vector3(0.0, 15.2, -0.25), Vector3.ZERO, _gold_brass_mat, bh)

	# Tall Bathhouse Chimney Stack + Gentle White Rising Steam
	_create_visual_box("BH_Chimney", Vector3(1.25, 6.8, 1.25), Vector3(6.2, 13.4, -1.6), _stone_wall_mat, bh)
	_create_visual_box("BH_ChimneyRim", Vector3(1.52, 0.34, 1.52), Vector3(6.2, 16.8, -1.6), _dark_iron_mat, bh)

	var bh_light := OmniLight3D.new()
	bh_light.light_color = Color("#ffad4d")
	bh_light.light_energy = 2.25
	bh_light.omni_range = 16.5
	bh_light.light_volumetric_fog_energy = 0.35
	bh_light.position = Vector3(0.0, 3.8, 3.8)
	bh.add_child(bh_light)
	for bh_up in [[Vector3(-5.2, 6.8, 3.4), 1.45], [Vector3(5.2, 6.8, 3.4), 1.45], [Vector3(0.0, 12.6, 2.8), 1.60]]:
		var upl := OmniLight3D.new()
		upl.light_color = Color("#ff9838")
		upl.light_energy = float(bh_up[1])
		upl.omni_range = 13.0
		upl.light_volumetric_fog_energy = 0.20
		upl.position = bh_up[0] as Vector3
		bh.add_child(upl)

	if DisplayServer.get_name() != "headless":
		var steam := GPUParticles3D.new()
		steam.name = "BathhouseGentleSteam"
		steam.amount = 32
		steam.lifetime = 4.4
		steam.preprocess = 3.5
		steam.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 12, 8))
		var sproc := ParticleProcessMaterial.new()
		sproc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		sproc.emission_box_extents = Vector3(0.45, 0.2, 0.45)
		sproc.direction = Vector3(0.28, 1.0, 0.0)
		sproc.spread = 16.0
		sproc.gravity = Vector3(0.08, 0.14, 0.0)
		sproc.initial_velocity_min = 0.55
		sproc.initial_velocity_max = 1.05
		sproc.scale_min = 0.80
		sproc.scale_max = 1.85
		steam.process_material = sproc
		var sm := QuadMesh.new()
		sm.size = Vector2(1.35, 0.95)
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		smat.albedo_texture = PixelArtFactory.get_cloudhaven_texture("cloud_bank_0.png")
		smat.albedo_color = Color(1.0, 1.0, 1.0, 0.22)
		sm.material = smat
		steam.draw_pass_1 = sm
		steam.position = Vector3(6.2, 17.1, -1.6)
		bh.add_child(steam)


func _build_lyra_shrine_kiosk(pos: Vector3) -> void:
	var kiosk := Node3D.new()
	kiosk.name = "LyraShrineArchivistKiosk"
	kiosk.position = pos
	_world_root.add_child(kiosk)

	_create_visual_box("KioskBase", Vector3(4.6, 0.34, 2.4), Vector3(0.0, 0.17, 0.0), _stone_shrine_mat, kiosk)
	for cx in [-1.95, 1.95]:
		for cz in [-0.95, 0.95]:
			_create_visual_box("KioskCol_%d_%d" % [int(cx * 10), int(cz * 10)], Vector3(0.24, 3.1, 0.24), Vector3(cx, 1.85, cz), _vermilion_mat, kiosk)
	_create_visual_box("KioskBackShoji", Vector3(3.65, 2.75, 0.16), Vector3(0.0, 1.72, -0.92), _shoji_warm_mat, kiosk)
	_create_visual_box("KioskDesk", Vector3(2.85, 0.96, 0.78), Vector3(0.0, 0.82, 0.35), _cedar_dark_mat, kiosk)
	_create_visual_box("KioskDeskTop", Vector3(3.05, 0.10, 0.90), Vector3(0.0, 1.32, 0.35), _vermilion_mat, kiosk)
	_spawn_kawara_eave(kiosk, Vector3(0.0, 3.55, 0.0), 5.8, 3.6, 0.45)
	_spawn_hanging_chochin(kiosk, Vector3(-1.85, 2.95, 1.25), false)
	_spawn_hanging_chochin(kiosk, Vector3(1.85, 2.95, 1.25), false)

	_shrine_holo_pivot = Node3D.new()
	_shrine_holo_pivot.position = Vector3(0.0, 2.02, 0.35)
	kiosk.add_child(_shrine_holo_pivot)

	var orb := _create_tapered_cyl("ArchiveCrystalTop", 0.03, 0.22, 0.34, Vector3(0.0, 0.17, 0.0), Vector3.ZERO, _crystal_orb_mat, _shrine_holo_pivot)
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var orb_b := _create_tapered_cyl("ArchiveCrystalBot", 0.22, 0.03, 0.34, Vector3(0.0, -0.17, 0.0), Vector3.ZERO, _crystal_orb_mat, _shrine_holo_pivot)
	orb_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var hring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.40
	tm.outer_radius = 0.45
	hring.mesh = tm
	hring.material_override = _gold_ring_mat
	hring.rotation_degrees = Vector3(62.0, 0.0, 18.0)
	hring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shrine_holo_pivot.add_child(hring)

	var sl := OmniLight3D.new()
	sl.light_color = Color("#ffc878")
	sl.light_energy = 0.92
	sl.omni_range = 7.2
	sl.light_volumetric_fog_energy = 0.0
	sl.position = Vector3(0.0, 2.4, 1.4)
	kiosk.add_child(sl)


func _build_waterfall_cliff_complex() -> void:
	## Visual Rescue Overhaul 1 (Part 3): Multi-layered Sculpted Cascading 3D Waterfall behind
	## the Vermilion Taikobashi Drum Bridge (X = 14..30, Z = -16.8..-23.5) — tiered dark wet basalt
	## cliff ledges breaking the flow, 5 staggered normal-mapped frothy water curtains, animated
	## concentric splash rings, rising backlit twilight mist spray & turquoise/amber bounce lights!
	var wf_root := Node3D.new()
	wf_root.name = "WaterfallCliffComplex"
	_backdrop_root.add_child(wf_root)

	# Multi-tiered craggy wet dark basalt cliffs framing the cascade
	var cliff_blocks := [
		[Vector3(15.6, 4.4, -21.2), Vector3(6.6, 11.4, 4.8)],
		[Vector3(22.0, 6.0, -21.8), Vector3(9.4, 14.2, 5.0)],
		[Vector3(28.4, 4.4, -21.2), Vector3(6.6, 11.4, 4.8)],
	]
	for ci in range(cliff_blocks.size()):
		var cb: Array = cliff_blocks[ci]
		_create_visual_box("CliffTerrace_%d" % ci, cb[1] as Vector3, cb[0] as Vector3, _stone_cliff_mat, wf_root)

	# Organic sculpted craggy basalt rock outcrops & mossy ledges breaking the waterfall flow naturally!
	var crag_rocks := [
		[Vector3(22.0, 8.7, -19.4), 3.1, 3.8, 1.8, Vector3(6.0, 0.0, 4.0)],
		[Vector3(19.5, 4.7, -19.0), 1.4, 2.2, 2.2, Vector3(8.0, 0.0, 14.0)],
		[Vector3(24.7, 3.4, -18.9), 1.6, 2.5, 2.4, Vector3(6.0, 0.0, -16.0)],
		[Vector3(17.2, 1.3, -18.2), 1.5, 2.4, 2.8, Vector3(0.0, 0.0, 10.0)],
		[Vector3(26.8, 1.3, -18.2), 1.5, 2.4, 2.8, Vector3(0.0, 0.0, -10.0)],
	]
	for ri in range(crag_rocks.size()):
		var cr: Array = crag_rocks[ri]
		_create_tapered_cyl("WaterfallRockCrag_%d" % ri, float(cr[1]), float(cr[2]), float(cr[3]), cr[0] as Vector3, cr[4] as Vector3, _stone_cliff_mat, wf_root)

	# Crown of twilight sakura & black-pine trees framing the waterfall cliff crest
	for cti in range(5):
		var cx := 15.2 + float(cti) * 3.4
		var cy := 10.8 + (2.2 if (cx > 18.5 and cx < 25.5) else 0.0)
		var card := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(5.4 + float(cti % 2) * 0.9, 4.2 + float(cti % 2) * 0.6)
		card.mesh = qm
		card.material_override = _sakura_card_mats[cti % 3] if (cti % 2 == 0) else _pine_card_mat
		card.position = Vector3(cx, cy, -20.2 - float(cti % 2) * 0.8)
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wf_root.add_child(card)

	# 5 Staggered Multi-Layered Cascading Frothy Normal-Mapped Water Curtains (ZERO flat single blue stripe!)
	var falls_specs := [
		# [position, size, rot_x_deg]
		[Vector3(22.0, 10.8, -18.9), Vector2(6.0, 4.6), 8.0],    # Upper spill pouring over top rock shelf
		[Vector3(22.0, 4.4, -18.2), Vector2(5.4, 9.2), 4.0],     # Main forward torrent crashing into plunge pool
		[Vector3(22.0, 4.8, -18.9), Vector2(6.6, 10.0), 2.0],    # Recessed deep-teal secondary backing veil
		[Vector3(18.0, 3.8, -18.1), Vector2(2.3, 8.2), 6.0],     # West rocky chute cascade
		[Vector3(26.0, 3.5, -18.0), Vector2(2.4, 7.6), 6.0],     # East stepped rock cascade
	]
	for fi in range(falls_specs.size()):
		var fs: Array = falls_specs[fi]
		var fall_mi := MeshInstance3D.new()
		fall_mi.name = "WaterfallSheet_%d" % fi
		var qm := QuadMesh.new()
		qm.size = fs[1] as Vector2
		qm.subdivide_width = 8
		qm.subdivide_depth = 14
		fall_mi.mesh = qm
		fall_mi.material_override = _waterfall_mat
		fall_mi.position = fs[0] as Vector3
		fall_mi.rotation_degrees = Vector3(float(fs[2]), 0.0, 0.0)
		fall_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wf_root.add_child(fall_mi)

	# Deep reflective dark plunge pool at waterfall base
	var plunge := MeshInstance3D.new()
	plunge.name = "WaterfallPlungePool"
	var pp := PlaneMesh.new()
	pp.size = Vector2(13.2, 6.2)
	pp.subdivide_width = 16
	pp.subdivide_depth = 10
	plunge.mesh = pp
	plunge.material_override = _canal_water_mat
	plunge.position = Vector3(22.0, -0.20, -17.0)
	plunge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wf_root.add_child(plunge)

	# Foaming Animated Concentric Splash Rings radiating out where the cascades slam into the pool!
	for sri in range(4):
		var sring := MeshInstance3D.new()
		sring.name = "WaterfallSplashRing_%d" % sri
		var tm := TorusMesh.new()
		tm.inner_radius = 1.2 + float(sri) * 0.55
		tm.outer_radius = 1.48 + float(sri) * 0.55
		sring.mesh = tm
		var rmat := StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.albedo_color = Color(0.76, 0.92, 0.96, 0.52)
		rmat.emission_enabled = true
		rmat.emission = Color("#74d8e0")
		rmat.emission_energy_multiplier = 0.45
		sring.material_override = rmat
		sring.position = Vector3(22.0 + (0.0 if sri < 2 else (-3.6 if sri == 2 else 3.6)), -0.14, -17.8)
		sring.scale = Vector3(1.2, 0.25, 0.72)
		sring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wf_root.add_child(sring)
		_splash_rings.append({"node": sring, "mat": rmat, "phase": float(sri) * 0.25, "base_x": sring.position.x})

	# Soft turquoise & backlit twilight bounce lights illuminating the wet waterfall cliffs & rising mist!
	var wf_teal := OmniLight3D.new()
	wf_teal.light_color = Color("#2fd8d2")
	wf_teal.light_energy = 1.95
	wf_teal.omni_range = 16.0
	wf_teal.light_volumetric_fog_energy = 0.45
	wf_teal.position = Vector3(22.0, 2.2, -16.2)
	wf_root.add_child(wf_teal)

	var wf_warm := OmniLight3D.new()
	wf_warm.light_color = Color("#ffac5c")
	wf_warm.light_energy = 1.35
	wf_warm.omni_range = 15.0
	wf_warm.light_volumetric_fog_energy = 0.30
	wf_warm.position = Vector3(22.0, 8.8, -16.8)
	wf_root.add_child(wf_warm)

	# Glowing Backlit Mist Spray GPUParticles3D billowing upward from the waterfall splash pool!
	if DisplayServer.get_name() != "headless":
		var spray := GPUParticles3D.new()
		spray.name = "WaterfallSplashMist"
		spray.amount = 64
		spray.lifetime = 3.2
		spray.preprocess = 2.6
		spray.visibility_aabb = AABB(Vector3(-8, -2, -5), Vector3(16, 12, 10))
		var sproc := ParticleProcessMaterial.new()
		sproc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		sproc.emission_box_extents = Vector3(5.2, 0.45, 1.2)
		sproc.direction = Vector3(0.0, 1.0, 0.35)
		sproc.spread = 32.0
		sproc.gravity = Vector3(0.0, 0.12, 0.05)
		sproc.initial_velocity_min = 0.65
		sproc.initial_velocity_max = 1.45
		sproc.scale_min = 0.90
		sproc.scale_max = 2.35
		spray.process_material = sproc
		var sm := QuadMesh.new()
		sm.size = Vector2(2.2, 1.6)
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		smat.albedo_texture = PixelArtFactory.get_cloudhaven_texture("cloud_bank_1.png")
		smat.albedo_color = Color(0.58, 0.84, 0.90, 0.18)
		sm.material = smat
		spray.draw_pass_1 = sm
		spray.position = Vector3(22.0, 0.45, -17.4)
		wf_root.add_child(spray)


func _build_colossal_sakura_skytree(pos: Vector3) -> void:
	var tree_root := Node3D.new()
	tree_root.name = "ColossalSakuraSkyTree"
	tree_root.position = pos
	_world_root.add_child(tree_root)

	_create_tapered_cyl("SkyTreeRootTerraceBot", 6.8, 7.6, 0.85, Vector3(0.0, 0.40, -0.4), Vector3.ZERO, _stone_wall_mat, tree_root)
	_create_tapered_cyl("SkyTreeRootTerraceTop", 4.8, 5.5, 0.72, Vector3(0.0, 1.05, -0.2), Vector3.ZERO, _stone_shrine_mat, tree_root)
	_create_tapered_cyl("SkyTreeMainTrunk", 1.35, 2.60, 8.4, Vector3(0.0, 4.4, 0.0), Vector3.ZERO, _bark_mat, tree_root)

	var shim := MeshInstance3D.new()
	var stm := TorusMesh.new()
	stm.inner_radius = 2.02
	stm.outer_radius = 2.30
	shim.mesh = stm
	shim.material_override = _gold_ring_mat
	shim.position = Vector3(0.0, 2.80, 0.0)
	tree_root.add_child(shim)

	var root_specs := [
		[-1.0, 0.34, 3.6], [1.0, 0.34, 3.8],
		[-0.72, 0.68, 3.0], [0.72, 0.66, 3.0],
		[-0.95, -0.45, 3.4], [0.95, -0.42, 3.4],
	]
	for ri in range(root_specs.size()):
		var rs: Array = root_specs[ri]
		var dx := float(rs[0])
		var dz := float(rs[1])
		var reach := float(rs[2])
		_create_tapered_cyl("RootUpper_%d" % ri, 0.54, 0.78, 2.5, Vector3(dx * 1.9, 1.85, dz * 1.4), Vector3(dz * 26.0, 0.0, -dx * 36.0), _bark_mat, tree_root)
		_create_tapered_cyl("RootLower_%d" % ri, 0.58, 0.22, 2.8, Vector3(dx * reach, 0.85, dz * 2.2), Vector3(dz * 48.0, 0.0, -dx * 64.0), _bark_mat, tree_root)

	for vi in range(4):
		var vang := deg_to_rad(-42.0 + float(vi) * 28.0)
		var vein := _create_tapered_cyl("SapVein_%d" % vi, 0.06, 0.08, 7.2, Vector3(sin(vang) * 1.88, 4.2, cos(vang) * 1.88), Vector3(0.0, 0.0, sin(vang) * 6.5), _sap_gold_mat, tree_root)
		vein.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var boughs := [
		[Vector3(-4.4, 7.2, 0.6), Vector3(0.0, 0.0, 58.0), 8.6, 0.30, 0.74],
		[Vector3(4.4, 7.3, 0.6), Vector3(0.0, 0.0, -58.0), 8.6, 0.30, 0.74],
		[Vector3(-2.6, 8.8, 1.3), Vector3(14.0, 0.0, 34.0), 6.4, 0.25, 0.56],
		[Vector3(2.6, 8.9, 1.2), Vector3(14.0, 0.0, -34.0), 6.4, 0.25, 0.56],
		[Vector3(0.0, 9.4, -0.3), Vector3(-8.0, 0.0, 3.0), 5.4, 0.30, 0.60],
		[Vector3(-7.0, 8.7, 1.2), Vector3(6.0, 0.0, 74.0), 5.2, 0.16, 0.34],
		[Vector3(7.0, 8.8, 1.1), Vector3(6.0, 0.0, -74.0), 5.2, 0.16, 0.34],
	]
	for bi in range(boughs.size()):
		var b: Array = boughs[bi]
		_create_tapered_cyl("SkyTreeBough_%d" % bi, float(b[3]), float(b[4]), float(b[2]), b[0] as Vector3, b[1] as Vector3, _bark_mat, tree_root)

	var cluster_specs := [
		[Vector3(-9.4, 6.2, 2.1), Vector2(5.8, 4.3), 0.0, 8.0],
		[Vector3(-6.2, 6.8, 2.7), Vector2(6.0, 4.5), -14.0, 5.0],
		[Vector3(-3.0, 7.1, 3.0), Vector2(5.8, 4.3), 12.0, -4.0],
		[Vector3(0.0, 7.0, 3.3), Vector2(6.2, 4.5), -6.0, 0.0],
		[Vector3(3.0, 7.2, 3.0), Vector2(5.8, 4.3), -12.0, 4.0],
		[Vector3(6.2, 6.9, 2.6), Vector2(6.0, 4.5), 14.0, -5.0],
		[Vector3(9.4, 6.3, 2.1), Vector2(5.8, 4.3), 0.0, -8.0],
		[Vector3(-7.6, 8.2, 1.1), Vector2(6.2, 4.6), 24.0, 6.0],
		[Vector3(-4.5, 8.7, 1.7), Vector2(6.4, 4.7), -20.0, 4.0],
		[Vector3(-1.4, 8.8, 1.9), Vector2(6.6, 4.8), 16.0, -3.0],
		[Vector3(1.6, 8.9, 1.9), Vector2(6.6, 4.8), -16.0, 3.0],
		[Vector3(4.6, 8.6, 1.6), Vector2(6.4, 4.7), 20.0, -4.0],
		[Vector3(7.6, 8.3, 1.1), Vector2(6.2, 4.6), -24.0, -6.0],
		[Vector3(-8.4, 9.8, -0.5), Vector2(6.6, 4.8), -12.0, 5.0],
		[Vector3(-5.0, 10.4, 0.2), Vector2(6.8, 5.0), 14.0, -3.0],
		[Vector3(-1.8, 10.7, 0.6), Vector2(7.0, 5.1), -10.0, 2.0],
		[Vector3(1.8, 10.8, 0.5), Vector2(7.0, 5.1), 10.0, -2.0],
		[Vector3(5.0, 10.4, 0.1), Vector2(6.8, 5.0), -14.0, 3.0],
		[Vector3(8.4, 9.9, -0.6), Vector2(6.6, 4.8), 12.0, -5.0],
		[Vector3(-3.8, 12.2, 0.0), Vector2(6.6, 4.8), 18.0, 4.0],
		[Vector3(0.0, 13.0, 0.3), Vector2(7.2, 5.2), 0.0, 0.0],
		[Vector3(3.8, 12.3, -0.1), Vector2(6.6, 4.8), -18.0, -4.0],
	]
	for ci in range(cluster_specs.size()):
		var cs: Array = cluster_specs[ci]
		var cpos: Vector3 = cs[0] as Vector3
		var csz: Vector2 = cs[1] as Vector2
		var ry: float = float(cs[2])
		var rz: float = float(cs[3])
		for sub in range(2):
			var q := MeshInstance3D.new()
			q.name = "SkyTreeBlossomCard_%d_%d" % [ci, sub]
			var qm := QuadMesh.new()
			qm.size = csz * (1.0 if sub == 0 else 0.90)
			q.mesh = qm
			q.material_override = _sakura_card_mats[(ci + sub) % _sakura_card_mats.size()]
			q.position = cpos + (Vector3.ZERO if sub == 0 else Vector3(0.0, 0.25, -0.55))
			q.rotation_degrees = Vector3(10.0 if sub == 0 else -12.0, ry + (0.0 if sub == 0 else 32.0), rz)
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tree_root.add_child(q)

	for gi in range(9):
		var gx := -7.8 + float(gi) * 1.95
		var gy := 6.7 + (0.55 if absf(gx) < 3.6 else 0.0)
		var gq := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.45, 2.35 + float(gi % 3) * 0.45)
		gq.mesh = qm
		gq.material_override = _wisteria_mats[gi % 2]
		gq.position = Vector3(gx, gy - qm.size.y * 0.45, 2.75)
		gq.rotation_degrees = Vector3(0.0, float((gi % 3) * 14 - 14), 0.0)
		gq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tree_root.add_child(gq)

	var canopy_light := OmniLight3D.new()
	canopy_light.name = "SkyTreeGoldenCanopyLight"
	canopy_light.light_color = Color("#ffbe78")
	canopy_light.light_energy = 1.25
	canopy_light.omni_range = 19.0
	canopy_light.light_volumetric_fog_energy = 0.0
	canopy_light.position = Vector3(0.0, 7.6, 5.2)
	tree_root.add_child(canopy_light)


func _spawn_sakura_or_maple_tree(tname: String, pos: Vector3, height: float, style: String) -> void:
	var tr := Node3D.new()
	tr.name = tname
	tr.position = pos
	_backdrop_root.add_child(tr)

	var lean := sin(pos.x * 0.73) * 6.5
	var trunk_h := height * 0.52
	_create_tapered_cyl("TrunkLow", 0.21, 0.36, trunk_h * 0.58, Vector3(0.0, trunk_h * 0.28, 0.0), Vector3(0.0, 0.0, lean * 0.6), _bark_mat, tr)
	_create_tapered_cyl("TrunkUp", 0.12, 0.22, trunk_h * 0.52, Vector3(-sin(deg_to_rad(lean)) * 0.35, trunk_h * 0.76, 0.0), Vector3(0.0, 0.0, lean * 1.15), _bark_mat, tr)

	var bough_defs := [
		[Vector3(-0.78, trunk_h * 0.94, 0.15), Vector3(6.0, 0.0, 44.0), height * 0.32],
		[Vector3(0.82, trunk_h * 0.98, -0.10), Vector3(-5.0, 0.0, -42.0), height * 0.34],
		[Vector3(-0.35, trunk_h * 1.14, 0.30), Vector3(14.0, 0.0, 22.0), height * 0.25],
		[Vector3(0.40, trunk_h * 1.16, -0.22), Vector3(-12.0, 0.0, -24.0), height * 0.24],
	]
	for bi in range(bough_defs.size()):
		var bd: Array = bough_defs[bi]
		_create_tapered_cyl("Bough_%d" % bi, 0.055, 0.12, float(bd[2]), bd[0] as Vector3, bd[1] as Vector3, _bark_mat, tr)

	var card_pool: Array[ShaderMaterial] = _sakura_card_mats
	if style == "maple":
		card_pool = _maple_card_mats
	elif style == "pine":
		card_pool = [_pine_card_mat]

	var s_base := height * 0.54
	var clusters := [
		[Vector3(-s_base * 0.52, trunk_h + 0.55, 0.38), Vector2(s_base * 1.02, s_base * 0.78), 14.0, 6.0],
		[Vector3(s_base * 0.54, trunk_h + 0.65, 0.30), Vector2(s_base * 1.05, s_base * 0.78), -16.0, -6.0],
		[Vector3(0.0, trunk_h + 0.85, 0.45), Vector2(s_base * 1.12, s_base * 0.84), 4.0, 0.0],
		[Vector3(-s_base * 0.34, trunk_h + 1.48, 0.10), Vector2(s_base * 1.00, s_base * 0.76), -18.0, 4.0],
		[Vector3(s_base * 0.36, trunk_h + 1.52, -0.08), Vector2(s_base * 1.00, s_base * 0.76), 18.0, -4.0],
		[Vector3(0.0, trunk_h + 2.02, -0.05), Vector2(s_base * 0.96, s_base * 0.72), 0.0, 0.0],
	]
	for ci in range(clusters.size()):
		var cl: Array = clusters[ci]
		var cpos: Vector3 = cl[0] as Vector3
		var csz: Vector2 = cl[1] as Vector2
		var ry: float = float(cl[2])
		var rz: float = float(cl[3])
		for sub in range(2):
			var q := MeshInstance3D.new()
			q.name = "LeafCard_%d_%d" % [ci, sub]
			var qm := QuadMesh.new()
			qm.size = csz * (1.0 if sub == 0 else 0.90)
			q.mesh = qm
			q.material_override = card_pool[(ci + sub + int(absf(pos.x))) % card_pool.size()]
			q.position = cpos + (Vector3.ZERO if sub == 0 else Vector3(0.0, 0.12, -0.35))
			q.rotation_degrees = Vector3(8.0 if sub == 0 else -10.0, ry + (0.0 if sub == 0 else 36.0), rz)
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tr.add_child(q)


func _spawn_machiya_townhouse(mname: String, pos: Vector3, width: float, floors: int, noren_kind: String, has_balcony: bool) -> void:
	var m := Node3D.new()
	m.name = mname
	m.position = pos
	_world_root.add_child(m)

	var depth := 4.0
	var f1_h := 3.15
	var f2_h := 2.75

	_create_visual_box("Plinth", Vector3(width + 0.25, 0.34, depth + 0.25), Vector3(0.0, 0.17, 0.0), _stone_wall_mat, m)
	_create_visual_box("F1_Body", Vector3(width, f1_h, depth), Vector3(0.0, 0.34 + f1_h * 0.5, 0.0), _cedar_dark_mat, m)
	for px in [-width * 0.48, -width * 0.18, width * 0.18, width * 0.48]:
		_create_visual_box("Post_%d" % int(px * 10), Vector3(0.22, f1_h, 0.22), Vector3(px, 0.34 + f1_h * 0.5, depth * 0.50), _cedar_warm_mat, m)
	_create_visual_box("F1_ShojiL", Vector3(width * 0.28, 2.15, 0.14), Vector3(-width * 0.33, 1.50, depth * 0.502), _shoji_warm_mat, m)
	_create_visual_box("F1_ShojiC", Vector3(width * 0.28, 2.25, 0.14), Vector3(0.0, 1.52, depth * 0.502), _shoji_amber_mat, m)
	_create_visual_box("F1_ShojiR", Vector3(width * 0.28, 2.15, 0.14), Vector3(width * 0.33, 1.50, depth * 0.502), _shoji_warm_mat, m)

	var noren := MeshInstance3D.new()
	var nq := QuadMesh.new()
	nq.size = Vector2(2.05, 1.08)
	noren.mesh = nq
	noren.material_override = _noren_mats.get(noren_kind, _noren_mats["tea"])
	noren.position = Vector3(0.0, 2.12, depth * 0.54)
	noren.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(noren)

	_spawn_kawara_eave(m, Vector3(0.0, 3.55, 0.45), width + 1.15, depth + 1.35, 0.36)
	# Projecting charred-cedar timber awning brackets & warm Shoji spill light onto the damp flagstones!
	for brx in [-width * 0.42, 0.0, width * 0.42]:
		var brk := _create_visual_box("AwningBracket_%d" % int(brx * 10), Vector3(0.14, 0.14, 0.92), Vector3(brx, 3.22, depth * 0.62), _cedar_dark_mat, m)
		brk.rotation_degrees.x = 24.0
	_spawn_hanging_chochin(m, Vector3(-width * 0.34, 2.95, depth * 0.62), true)
	_spawn_hanging_chochin(m, Vector3(width * 0.34, 2.95, depth * 0.62), false)

	var shop_light := OmniLight3D.new()
	shop_light.light_color = Color("#ffaa4c")
	shop_light.light_energy = 1.45
	shop_light.omni_range = 9.5
	shop_light.light_volumetric_fog_energy = 0.22
	shop_light.shadow_enabled = false
	shop_light.position = Vector3(0.0, 2.45, depth * 0.85)
	m.add_child(shop_light)

	var top_y := 3.68
	if floors >= 2:
		var f2_y := top_y + f2_h * 0.5
		_create_visual_box("F2_Body", Vector3(width * 0.94, f2_h, depth * 0.92), Vector3(0.0, f2_y, -0.10), _shikkui_plaster_mat, m)
		for wx in [-width * 0.24, width * 0.24]:
			_create_visual_box("F2_Shoji_%d" % int(wx * 10), Vector3(width * 0.34, 1.58, 0.14), Vector3(wx, f2_y + 0.05, depth * 0.455), _shoji_amber_mat, m)
		if has_balcony:
			_create_visual_box("BalFloor", Vector3(width * 0.88, 0.12, 0.72), Vector3(0.0, 3.82, depth * 0.52), _cedar_warm_mat, m)
			_create_visual_box("BalTop", Vector3(width * 0.88, 0.08, 0.10), Vector3(0.0, 4.48, depth * 0.84), _vermilion_mat, m)
			for bx in [-width * 0.40, -width * 0.24, -width * 0.08, width * 0.08, width * 0.24, width * 0.40]:
				_create_visual_box("BalP_%d" % int(bx * 10), Vector3(0.09, 0.68, 0.09), Vector3(bx, 4.16, depth * 0.84), _cedar_dark_mat, m)
		_spawn_kawara_eave(m, Vector3(0.0, 6.48, -0.10), width + 1.65, depth + 1.65, 0.50)
		top_y = 6.72
	if floors >= 3:
		var f3_h := 2.35
		var f3_y := top_y + f3_h * 0.5
		_create_visual_box("F3_Body", Vector3(width * 0.72, f3_h, depth * 0.76), Vector3(0.0, f3_y, -0.15), _cedar_dark_mat, m)
		_create_visual_box("F3_Shoji", Vector3(width * 0.42, 1.35, 0.14), Vector3(0.0, f3_y, depth * 0.34), _shoji_warm_mat, m)
		_spawn_kawara_eave(m, Vector3(0.0, top_y + f3_h + 0.12, -0.15), width * 1.02, depth * 1.08, 0.48)
		_create_visual_box("RoofRidge3", Vector3(width * 0.76, 0.34, 0.42), Vector3(0.0, top_y + f3_h + 0.72, -0.15), _kawara_shrine_mat, m)
		for rx in [-width * 0.36, width * 0.36]:
			_create_tapered_cyl("RidgeOrn3_%d" % int(rx * 10), 0.05, 0.14, 0.56, Vector3(rx, top_y + f3_h + 1.12, -0.15), Vector3.ZERO, _gold_brass_mat, m)
	elif floors >= 2:
		_create_visual_box("RoofRidge2", Vector3(width + 0.55, 0.34, 0.42), Vector3(0.0, 7.12, -0.10), _kawara_shrine_mat, m)
		for rx in [-width * 0.48, width * 0.48]:
			_create_tapered_cyl("RidgeOrn2_%d" % int(rx * 10), 0.05, 0.14, 0.52, Vector3(rx, 7.50, -0.10), Vector3.ZERO, _gold_brass_mat, m)


func _spawn_market_stall(sname: String, pos: Vector3, noren_kind: String, sign_text: String) -> void:
	var st := Node3D.new()
	st.name = sname
	st.position = pos
	_world_root.add_child(st)

	var sw := 4.4
	var sd := 2.1
	for cx in [-sw * 0.46, sw * 0.46]:
		for cz in [-sd * 0.45, sd * 0.45]:
			_create_visual_box("StPost_%d_%d" % [int(cx * 10), int(cz * 10)], Vector3(0.18, 2.85, 0.18), Vector3(cx, 1.425, cz), _cedar_dark_mat, st)
	_create_visual_box("StCounter", Vector3(sw * 0.92, 0.98, 0.72), Vector3(0.0, 0.49, 0.48), _cedar_warm_mat, st)
	_create_visual_box("StCounterTop", Vector3(sw * 0.98, 0.10, 0.88), Vector3(0.0, 1.00, 0.50), _vermilion_mat, st)
	_create_visual_box("StBackShoji", Vector3(sw * 0.88, 2.35, 0.14), Vector3(0.0, 1.45, -sd * 0.44), _shoji_amber_mat, st)

	# Warm-lit open shop interior dressing (steaming ramen cauldron, glowing tea kettle, or fox mask rack!)
	if noren_kind == "ramen":
		_create_tapered_cyl("RamenPot", 0.34, 0.28, 0.42, Vector3(-0.85, 1.24, 0.32), Vector3.ZERO, _dark_iron_mat, st)
		for bwi in range(3):
			_create_tapered_cyl("RamenBowl_%d" % bwi, 0.18, 0.11, 0.14, Vector3(0.25 + float(bwi) * 0.46, 1.12, 0.56), Vector3.ZERO, _vermilion_mat, st)
	elif noren_kind == "tea":
		_create_tapered_cyl("TeaKettle", 0.20, 0.28, 0.32, Vector3(-0.65, 1.20, 0.42), Vector3.ZERO, _dark_iron_mat, st)
		_create_visual_box("TeaBox", Vector3(0.75, 0.38, 0.48), Vector3(0.85, 1.24, 0.42), _cedar_dark_mat, st)
		for ci in range(3):
			_create_tapered_cyl("TeaCup_%d" % ci, 0.08, 0.07, 0.12, Vector3(0.05 + float(ci) * 0.24, 1.11, 0.62), Vector3.ZERO, _lantern_cream_mat, st)
	else:
		# Mask rack displaying illuminated Kitsune & Tengu festival masks!
		_create_visual_box("MaskRackBar", Vector3(3.4, 0.08, 0.08), Vector3(0.0, 1.65, 0.12), _cedar_dark_mat, st)
		for mki in range(5):
			var mx := -1.25 + float(mki) * 0.62
			_create_visual_box("FestivalMask_%d" % mki, Vector3(0.28, 0.36, 0.08), Vector3(mx, 1.56, 0.18), _lantern_cream_mat if (mki % 2 == 0) else _lantern_red_mat, st)

	var noren := MeshInstance3D.new()
	var nq := QuadMesh.new()
	nq.size = Vector2(3.65, 0.96)
	noren.mesh = nq
	noren.material_override = _noren_mats.get(noren_kind, _noren_mats["ramen"])
	noren.position = Vector3(0.0, 2.28, 0.92)
	noren.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	st.add_child(noren)

	_spawn_kawara_eave(st, Vector3(0.0, 2.95, 0.05), sw + 0.95, sd + 1.05, 0.34)
	_spawn_hanging_chochin(st, Vector3(-sw * 0.44, 2.32, 1.10), true)
	_spawn_hanging_chochin(st, Vector3(sw * 0.44, 2.32, 1.10), false)

	# Cozy warm practical lantern light spilling out over the shop counter & wet street stones!
	var st_light := OmniLight3D.new()
	st_light.light_color = Color("#ffa84c")
	st_light.light_energy = 1.65
	st_light.omni_range = 9.0
	st_light.light_volumetric_fog_energy = 0.26
	st_light.shadow_enabled = false
	st_light.position = Vector3(0.0, 1.95, 1.15)
	st.add_child(st_light)

	_create_visual_box("SignWood", Vector3(2.2, 0.44, 0.10), Vector3(0.0, 3.42, 1.02), _cedar_dark_mat, st)
	var lbl := Label3D.new()
	lbl.text = sign_text
	lbl.font_size = 24
	lbl.pixel_size = 0.0052
	lbl.modulate = Color("#ffe7a8")
	lbl.outline_size = 5
	lbl.outline_modulate = Color(0.08, 0.05, 0.03, 0.96)
	lbl.shaded = false
	lbl.position = Vector3(0.0, 3.42, 1.085)
	st.add_child(lbl)


func _spawn_kawara_eave(parent: Node3D, center: Vector3, width: float, depth: float, height: float) -> void:
	var eave := Node3D.new()
	eave.position = center
	parent.add_child(eave)
	_create_visual_box("Soffit", Vector3(width * 0.94, 0.12, depth * 0.92), Vector3(0.0, -height * 0.25, 0.0), _cedar_warm_mat, eave)
	_create_visual_box("RoofMain", Vector3(width, height * 0.65, depth), Vector3(0.0, 0.08, 0.0), _kawara_roof_mat, eave)
	_create_visual_box("RoofUpper", Vector3(width * 0.82, height * 0.55, depth * 0.72), Vector3(0.0, height * 0.56, 0.0), _kawara_shrine_mat, eave)
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var wing := _create_visual_box("Upturn_%d" % int(side), Vector3(0.85, height * 0.42, depth * 0.98), Vector3(side * (width * 0.5 + 0.18), 0.18, 0.0), _kawara_roof_mat, eave)
		wing.rotation_degrees.z = side * 16.0


func _spawn_hanging_chochin(parent: Node3D, pos: Vector3, is_red: bool) -> void:
	var c := Node3D.new()
	c.position = pos
	parent.add_child(c)
	var mat := _lantern_red_mat if is_red else _lantern_cream_mat
	var body := _create_tapered_cyl("ChochinBody", 0.19, 0.19, 0.46, Vector3.ZERO, Vector3.ZERO, mat, c)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box("CapTop", Vector3(0.28, 0.07, 0.28), Vector3(0.0, 0.25, 0.0), _dark_iron_mat, c)
	_create_visual_box("CapBot", Vector3(0.26, 0.07, 0.26), Vector3(0.0, -0.25, 0.0), _dark_iron_mat, c)


func _spawn_chochin_lantern_string(p_a: Vector3, p_b: Vector3, count: int, sag_max: float) -> void:
	for i in range(count + 1):
		var t0 := float(i) / float(count + 1)
		var t1 := float(i + 1) / float(count + 1)
		var pos0 := p_a.lerp(p_b, t0) - Vector3(0.0, sin(t0 * PI) * sag_max, 0.0)
		var pos1 := p_a.lerp(p_b, t1) - Vector3(0.0, sin(t1 * PI) * sag_max, 0.0)
		var rope := _create_visual_box("LanternRope_%d" % i, Vector3(pos0.distance_to(pos1) + 0.05, 0.035, 0.035), (pos0 + pos1) * 0.5, _dark_iron_mat, _world_root)
		rope.look_at(pos1, Vector3.UP)
		rope.rotate_object_local(Vector3.UP, PI * 0.5)
		rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		if i < count:
			var lpos := p_a.lerp(p_b, float(i + 1) / float(count + 1)) - Vector3(0.0, sin((float(i + 1) / float(count + 1)) * PI) * sag_max + 0.30, 0.0)
			_spawn_hanging_chochin(_world_root, lpos, (i % 2 == 0))
			if i % 2 == 1:
				var lgt := OmniLight3D.new()
				lgt.light_color = Color("#ff8636") if (i % 2 == 0) else Color("#ffb552")
				lgt.light_energy = 1.45
				lgt.omni_range = 9.5
				lgt.light_volumetric_fog_energy = 0.28
				lgt.position = lpos + Vector3(0.0, -0.35, 0.9)
				_world_root.add_child(lgt)


func _spawn_return_torii_gate(pos: Vector3) -> void:
	var gate := _spawn_torii_gate("OutskirtsReturnToriiGate", pos, 4.4, 5.4, true, -12.0)
	_create_visual_box("RetPlaqueFrame", Vector3(3.35, 0.54, 0.14), Vector3(0.0, 4.35, 0.44), _cedar_dark_mat, gate)
	var lbl := Label3D.new()
	lbl.name = "ReturnArchLabel"
	lbl.text = "GOLDEN-HOUR OUTSKIRTS"
	lbl.font_size = 30
	lbl.pixel_size = 0.0050
	lbl.modulate = Color("#ffe399")
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.08, 0.04, 0.02, 0.98)
	lbl.shaded = false
	lbl.position = Vector3(0.0, 4.35, 0.53)
	gate.add_child(lbl)

	var halo_mat := ShaderMaterial.new()
	halo_mat.shader = BEAM_SHADER
	halo_mat.set_shader_parameter("beam_color", Color("#f5c26b"))
	halo_mat.set_shader_parameter("beam_opacity", 0.20)
	halo_mat.set_shader_parameter("beam_intensity", 1.05)
	halo_mat.set_shader_parameter("half_height", 2.35)
	halo_mat.set_shader_parameter("fresnel_power", 1.70)
	var halo := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.85
	hm.bottom_radius = 1.60
	hm.height = 4.7
	hm.radial_segments = 16
	hm.cap_top = false
	hm.cap_bottom = false
	halo.mesh = hm
	halo.material_override = halo_mat
	halo.position = Vector3(0.0, 2.35, -0.05)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gate.add_child(halo)


func _spawn_torii_gate(gname: String, pos: Vector3, span: float, height: float, with_lanterns: bool, rot_y_deg: float, parent: Node3D = null) -> Node3D:
	var g := Node3D.new()
	g.name = gname
	g.position = pos
	g.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	var host: Node3D = parent if parent != null else _world_root
	host.add_child(g)

	var half_w := span * 0.5
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var px := side * half_w
		_create_tapered_cyl("Nemaki_%d" % int(side), 0.26, 0.34, 0.58, Vector3(px, 0.29, 0.0), Vector3.ZERO, _dark_iron_mat, g)
		_create_tapered_cyl("Hashira_%d" % int(side), 0.19, 0.25, height * 0.86, Vector3(px - side * 0.06, height * 0.46, 0.0), Vector3(0.0, 0.0, side * 2.2), _vermilion_mat, g)

	_create_visual_box("NukiBeam", Vector3(span + 1.35, 0.28, 0.26), Vector3(0.0, height * 0.78, 0.0), _vermilion_mat, g)
	_create_visual_box("Gakuzuka", Vector3(0.46, height * 0.16, 0.22), Vector3(0.0, height * 0.87, 0.0), _cedar_dark_mat, g)
	_create_visual_box("GakuzukaGold", Vector3(0.32, height * 0.11, 0.25), Vector3(0.0, height * 0.87, 0.0), _gold_brass_mat, g)
	_create_visual_box("Shimaki", Vector3(span + 1.55, 0.26, 0.36), Vector3(0.0, height * 0.94, 0.0), _vermilion_mat, g)
	_create_visual_box("KasagiCenter", Vector3(span + 1.45, 0.28, 0.48), Vector3(0.0, height * 1.00, 0.0), _kawara_shrine_mat, g)
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var wing := _create_visual_box("KasagiWing_%d" % int(side), Vector3(0.78, 0.26, 0.46), Vector3(side * (half_w + 0.96), height * 1.02, 0.0), _kawara_shrine_mat, g)
		wing.rotation_degrees.z = side * 14.0

	if with_lanterns:
		_spawn_hanging_chochin(g, Vector3(-half_w * 0.62, height * 0.71, 0.28), true)
		_spawn_hanging_chochin(g, Vector3(half_w * 0.62, height * 0.71, 0.28), true)
	return g


func _spawn_toro_lantern(pos: Vector3) -> void:
	var l := Node3D.new()
	l.position = pos
	_world_root.add_child(l)
	_create_visual_box("ToroBase", Vector3(0.56, 0.22, 0.56), Vector3(0.0, 0.11, 0.0), _stone_shrine_mat, l)
	_create_tapered_cyl("ToroStem", 0.12, 0.16, 0.86, Vector3(0.0, 0.65, 0.0), Vector3.ZERO, _stone_shrine_mat, l)
	_create_visual_box("ToroPlatform", Vector3(0.52, 0.12, 0.52), Vector3(0.0, 1.12, 0.0), _stone_shrine_mat, l)
	_create_visual_box("ToroFirebox", Vector3(0.32, 0.34, 0.32), Vector3(0.0, 1.35, 0.0), _lantern_stone_glow_mat, l)
	_create_visual_box("ToroKasa", Vector3(0.76, 0.18, 0.76), Vector3(0.0, 1.60, 0.0), _kawara_shrine_mat, l)
	_create_tapered_cyl("ToroHoju", 0.04, 0.12, 0.20, Vector3(0.0, 1.78, 0.0), Vector3.ZERO, _stone_shrine_mat, l)

	var light := OmniLight3D.new()
	light.light_color = Color("#ffab47")
	light.light_energy = 1.48
	light.omni_range = 8.6
	light.light_volumetric_fog_energy = 0.24
	light.position = Vector3(0.0, 1.44, 0.55)
	l.add_child(light)


func _spawn_guardian_fox_statue(fname: String, pos: Vector3, facing_right: bool) -> void:
	var f := Node3D.new()
	f.name = fname
	f.position = pos
	f.rotation_degrees.y = 18.0 if facing_right else -18.0
	_world_root.add_child(f)

	_create_visual_box("FoxPedLow", Vector3(0.92, 0.34, 0.84), Vector3(0.0, 0.17, 0.0), _stone_wall_mat, f)
	_create_visual_box("FoxPedTop", Vector3(0.74, 0.56, 0.68), Vector3(0.0, 0.62, 0.0), _stone_shrine_mat, f)
	_create_tapered_cyl("FoxBody", 0.18, 0.26, 0.76, Vector3(0.0, 1.28, -0.02), Vector3(8.0, 0.0, 0.0), _stone_shrine_mat, f)
	_create_visual_box("FoxBib", Vector3(0.32, 0.28, 0.08), Vector3(0.0, 1.38, 0.20), _vermilion_mat, f)
	_create_visual_box("FoxHead", Vector3(0.28, 0.24, 0.36), Vector3(0.0, 1.74, 0.08), _stone_shrine_mat, f)
	_create_tapered_cyl("FoxSnout", 0.04, 0.10, 0.22, Vector3(0.0, 1.71, 0.30), Vector3(90.0, 0.0, 0.0), _stone_shrine_mat, f)
	for sx in [-0.10, 0.10]:
		_create_tapered_cyl("FoxEar_%d" % int(sx * 10), 0.02, 0.065, 0.24, Vector3(sx, 1.94, 0.04), Vector3(0.0, 0.0, -sx * 85.0), _stone_shrine_mat, f)
	_create_tapered_cyl("FoxTail", 0.10, 0.18, 0.78, Vector3(0.0, 1.35, -0.26), Vector3(-24.0, 0.0, 0.0), _stone_shrine_mat, f)


func _spawn_wooden_notice_board(pos: Vector3) -> void:
	var nb := Node3D.new()
	nb.name = "WoodenNoticeBoard"
	nb.position = pos
	_world_root.add_child(nb)
	for sx in [-0.82, 0.82]:
		_create_visual_box("NBPost_%d" % int(sx * 10), Vector3(0.14, 2.25, 0.14), Vector3(sx, 1.125, 0.0), _cedar_dark_mat, nb)
	_create_visual_box("NBPanel", Vector3(1.58, 0.96, 0.10), Vector3(0.0, 1.48, 0.0), _cedar_warm_mat, nb)
	for px in [-0.42, 0.02, 0.44]:
		_create_visual_box("NBScroll_%d" % int(px * 10), Vector3(0.32, 0.48, 0.04), Vector3(px, 1.48, 0.06), _lantern_cream_mat, nb)
	_spawn_kawara_eave(nb, Vector3(0.0, 2.30, 0.0), 2.15, 0.88, 0.24)


func _spawn_sake_barrel_stack(pos: Vector3) -> void:
	var st := Node3D.new()
	st.position = pos
	_world_root.add_child(st)
	var offsets := [Vector3(-0.32, 0.34, 0.0), Vector3(0.32, 0.34, 0.0), Vector3(0.0, 0.98, -0.04)]
	for i in range(offsets.size()):
		var bp: Vector3 = offsets[i]
		_create_tapered_cyl("SakeBarrel_%d" % i, 0.27, 0.29, 0.66, bp, Vector3.ZERO, _shikkui_plaster_mat, st)
		_create_tapered_cyl("BarrelBandT_%d" % i, 0.285, 0.285, 0.08, bp + Vector3(0.0, 0.22, 0.0), Vector3.ZERO, _cedar_dark_mat, st)
		_create_tapered_cyl("BarrelBandB_%d" % i, 0.295, 0.295, 0.08, bp - Vector3(0.0, 0.22, 0.0), Vector3.ZERO, _cedar_dark_mat, st)


func _spawn_wildflower_tuft(pos: Vector3, idx: int) -> void:
	var mat := _tuft_mats[idx % _tuft_mats.size()]
	var w := 0.92 + float(idx % 3) * 0.20
	var h := 0.56 + float((idx * 2) % 3) * 0.16
	for rot_y in [-16.0, 28.0]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(w, h)
		q.mesh = qm
		q.material_override = mat
		q.position = pos + Vector3(0.0, h * 0.44, 0.0)
		q.rotation_degrees = Vector3(0.0, float(rot_y) + float((idx * 13) % 20 - 10), 0.0)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_root.add_child(q)


func _spawn_spirit_firefly_orb(pos: Vector3, idx: int) -> void:
	var orb_mi := MeshInstance3D.new()
	var oqm := QuadMesh.new()
	oqm.size = Vector2(0.18, 0.18)
	orb_mi.mesh = oqm
	var omat := StandardMaterial3D.new()
	omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	omat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	omat.albedo_color = Color("#7ef7ec") if (idx % 2 == 0) else Color("#ffcf6b")
	omat.emission_enabled = true
	omat.emission = omat.albedo_color
	omat.emission_energy_multiplier = 1.5
	orb_mi.material_override = omat
	orb_mi.position = pos
	orb_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vfx_root.add_child(orb_mi)
	_spirit_orbs.append({"node": orb_mi, "base": pos, "phase": float(idx) * 0.9})


func _on_altar_pulsed(world_pos: Vector3, newly_blessed: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var ring_mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.85
	tm.outer_radius = 1.05
	ring_mi.mesh = tm
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(1.0, 0.88, 0.48, 0.90)
	rmat.emission_enabled = true
	rmat.emission = Color("#ffcf5c")
	rmat.emission_energy_multiplier = 2.2 if newly_blessed else 1.5
	ring_mi.material_override = rmat
	ring_mi.position = world_pos + Vector3(0.0, 0.35, 0.0)
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vfx_root.add_child(ring_mi)

	var flash := OmniLight3D.new()
	flash.light_color = Color("#ffe08a")
	flash.light_energy = 4.8 if newly_blessed else 2.8
	flash.omni_range = 18.0
	flash.light_volumetric_fog_energy = 0.0
	flash.position = world_pos + Vector3(0.0, 2.2, 0.6)
	_vfx_root.add_child(flash)

	_pulse_waves.append({
		"ring": ring_mi, "mat": rmat, "light": flash,
		"age": 0.0, "duration": 1.65 if newly_blessed else 1.15,
		"max_scale": 9.5 if newly_blessed else 6.0, "start_energy": flash.light_energy
	})


func _spawn_prop(kind: InteractableProp.PropKind, world_pos: Vector3, opts: Dictionary = {}) -> InteractableProp:
	if _menu_showcase_mode:
		return null
	var prop := InteractableProp.new()
	_props_root.add_child(prop)
	prop.setup_prop(kind, world_pos, opts)
	return prop


func _register_spawn_markers() -> void:
	var zm := get_node_or_null("/root/ZoneManager")
	if zm == null:
		return
	if zm.has_method("clear_spawn_markers"):
		zm.call("clear_spawn_markers")
	var spawn_root := Node3D.new()
	spawn_root.name = "ZoneSpawns"
	_world_root.add_child(spawn_root)
	var m := Marker3D.new()
	m.name = "spawn_eden_entry"
	m.position = Vector3(-3.2, 0.05, -0.3)
	m.set_meta("zone_id", "eden_sanctuary")
	m.add_to_group("zone_spawn_markers")
	spawn_root.add_child(m)
	if zm.has_method("register_spawn_marker"):
		zm.call("register_spawn_marker", "eden_sanctuary", m.position)


func _process(delta: float) -> void:
	_fx_time += delta

	for dc in _drifting_clouds:
		var node := dc["node"] as Node3D
		if node != null and is_instance_valid(node):
			var ph := float(dc["phase"])
			node.position.x = float(dc["base_x"]) + sin(_fx_time * 0.08 * float(dc["speed"]) + ph) * 3.8
			node.position.y = float(dc["base_y"]) + sin(_fx_time * 0.22 + ph) * 0.25

	for mw in _mist_wisps:
		var mnode := mw["node"] as Node3D
		if mnode != null and is_instance_valid(mnode):
			var ph := float(mw["phase"])
			mnode.position.x = float(mw["base_x"]) + sin(_fx_time * 0.14 * float(mw["speed"]) + ph) * 6.5
			mnode.position.y = float(mw["base_y"]) + cos(_fx_time * 0.28 + ph) * 0.35

	for sl in _sky_lanterns:
		var lnode := sl["node"] as Node3D
		if lnode != null and is_instance_valid(lnode):
			var base: Vector3 = sl["base"]
			var ph := float(sl["phase"])
			var min_y := float(sl.get("min_y", 2.5))
			var span_y := float(sl.get("span_y", 26.0))
			var rise := float(sl.get("rise_speed", 0.55))
			var cur_y := min_y + fposmod((base.y - min_y) + _fx_time * rise, span_y)
			lnode.position = Vector3(
				base.x + sin(_fx_time * 0.34 + ph) * 1.45,
				cur_y,
				base.z + cos(_fx_time * 0.26 + ph) * 0.65
			)

	for sring in _splash_rings:
		var rnode := sring["node"] as Node3D
		var rmat := sring["mat"] as StandardMaterial3D
		if rnode != null and is_instance_valid(rnode):
			var cyc := fposmod(_fx_time * 0.65 + float(sring["phase"]), 1.0)
			var sc := lerpf(0.65, 1.85, cyc)
			rnode.scale = Vector3(sc * 1.15, 0.22, sc * 0.72)
			if rmat != null:
				rmat.albedo_color.a = (1.0 - cyc) * 0.58

	for swl in _swaying_lanterns:
		var snode := swl["node"] as Node3D
		if snode != null and is_instance_valid(snode):
			var ph := float(swl["phase"])
			snode.rotation_degrees.z = sin(_fx_time * 1.45 + ph) * 5.2
			snode.rotation_degrees.x = cos(_fx_time * 1.15 + ph * 0.7) * 2.8

	for fo in _floating_ofuda:
		var fnode := fo["node"] as Node3D
		if fnode != null and is_instance_valid(fnode):
			var base: Vector3 = fo["base"]
			var ph := float(fo["phase"])
			fnode.position.y = base.y + sin(_fx_time * 1.65 + ph) * 0.16
			fnode.rotation_degrees.z = sin(_fx_time * 1.35 + ph) * 7.0

	for db in _dojo_banners:
		var bnode := db["node"] as Node3D
		if bnode != null and is_instance_valid(bnode):
			var ph := float(db["phase"])
			bnode.rotation_degrees.y = sin(_fx_time * 2.1 + ph) * 9.5
			bnode.rotation_degrees.z = sin(_fx_time * 1.7 + ph * 0.8) * 3.2

	if _shrine_holo_pivot != null and is_instance_valid(_shrine_holo_pivot):
		_shrine_holo_pivot.rotation.y += delta * 0.85
		_shrine_holo_pivot.position.y = 2.02 + sin(_fx_time * 2.1) * 0.06

	for so in _spirit_orbs:
		var onode := so["node"] as Node3D
		if onode != null and is_instance_valid(onode):
			var base: Vector3 = so["base"]
			var ph := float(so["phase"])
			onode.position = base + Vector3(
				sin(_fx_time * 0.75 + ph) * 0.55,
				sin(_fx_time * 1.45 + ph * 1.3) * 0.28,
				cos(_fx_time * 0.65 + ph) * 0.35
			)

	var keep: Array[Dictionary] = []
	for pw in _pulse_waves:
		pw["age"] = float(pw["age"]) + delta
		var t := clampf(float(pw["age"]) / float(pw["duration"]), 0.0, 1.0)
		var ring := pw["ring"] as Node3D
		var rmat := pw["mat"] as StandardMaterial3D
		var light := pw["light"] as OmniLight3D
		if t >= 1.0:
			if ring != null and is_instance_valid(ring):
				ring.queue_free()
			if light != null and is_instance_valid(light):
				light.queue_free()
			continue
		var s := lerpf(1.0, float(pw["max_scale"]), 1.0 - pow(1.0 - t, 2.0))
		if ring != null and is_instance_valid(ring):
			ring.scale = Vector3(s, 1.0, s)
			ring.position.y += delta * 0.55
		if rmat != null:
			rmat.albedo_color.a = (1.0 - t) * 0.85
		if light != null and is_instance_valid(light):
			light.light_energy = float(pw["start_energy"]) * (1.0 - t)
		keep.append(pw)
	_pulse_waves = keep


func _create_solid_block(bname: String, sz: Vector3, pos: Vector3, mat: Material, parent: Node = null) -> StaticBody3D:
	var host := parent if parent != null else _world_root
	var sb := StaticBody3D.new()
	sb.name = bname
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = pos
	host.add_child(sb)
	_add_collider_box(sb, sz, Vector3.ZERO)
	_create_visual_box(bname + "Mesh", sz, Vector3.ZERO, mat, sb)
	return sb


func _add_collider_box(body: StaticBody3D, sz: Vector3, offset: Vector3) -> void:
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	col.shape = sh
	col.position = offset
	body.add_child(col)


func _create_visual_box(bname: String, sz: Vector3, pos: Vector3, mat: Material, parent: Node = null) -> MeshInstance3D:
	var host := parent if parent != null else _world_root
	var mi := MeshInstance3D.new()
	mi.name = bname
	mi.mesh = _get_cached_box_mesh(sz)
	mi.material_override = mat
	mi.position = pos
	host.add_child(mi)
	return mi


func _create_tapered_cyl(
	cname: String, top_rad: float, bot_rad: float, height: float,
	pos: Vector3, rot_deg: Vector3, mat: Material, parent: Node = null
) -> MeshInstance3D:
	var host := parent if parent != null else _world_root
	var mi := MeshInstance3D.new()
	mi.name = cname
	mi.mesh = _get_cached_cyl_mesh(top_rad, bot_rad, height, 10)
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	host.add_child(mi)
	return mi


func _make_emissive_mat(albedo: Color, emissive: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emissive
	m.emission_energy_multiplier = energy
	m.roughness = 0.28
	return m
