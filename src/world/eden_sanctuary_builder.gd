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
var _shrine_holo_pivot: Node3D = null
var _pulse_waves: Array[Dictionary] = []
var _fx_time: float = 0.0


func build_sanctuary() -> Vector3:
	PixelArtFactory.ensure_initialized()

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_drifting_clouds.clear()
	_mist_wisps.clear()
	_sky_lanterns.clear()
	_floating_ofuda.clear()
	_spirit_orbs.clear()
	_dojo_banners.clear()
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


func _load_cloudhaven_pbr_tex(filename: String) -> Texture2D:
	var path := CLOUDHAVEN_TEX_DIR + filename
	if ResourceLoader.exists(path):
		var res := load(path)
		if res is Texture2D:
			return res as Texture2D
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img != null and not img.is_empty():
		return ImageTexture.create_from_image(img)
	return null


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
	m.set_shader_parameter("sky_sheen_color", Color("#8ad4ff"))
	m.set_shader_parameter("tile_scale", tile_scale)
	m.set_shader_parameter("normal_depth", 0.96)
	m.set_shader_parameter("sky_sheen_strength", sheen_strength)
	return m


func _init_materials() -> void:
	# 1. Real Seamless 512x512 Painterly Japanese Ishigaki Stonework & Kyoto Flagstone PBR Materials
	_stone_promenade_mat = _make_pbr_stone_mat(
		"flagstone_path", Color("#ebe6dc"), Color("#8196ad"), Color("#347840"),
		0.14, 0.30, 0.18, 0.88, 0.0
	)
	_stone_wall_mat = _make_pbr_stone_mat(
		"ishigaki_stone", Color("#cad4e0"), Color("#657c99"), Color("#31733d"),
		0.22, 0.28, 0.10, 0.98, 0.0
	)
	_stone_shrine_mat = _make_pbr_stone_mat(
		"flagstone_path", Color("#f2e8d4"), Color("#8e9eb3"), Color("#387d44"),
		0.12, 0.36, 0.18, 0.90, 0.48
	)
	_stone_cliff_mat = _make_pbr_stone_mat(
		"ishigaki_stone", Color("#b4c2d1"), Color("#566e8c"), Color("#2c703b"),
		0.48, 0.18, 0.08, 1.05, 0.0
	)

	# 2. Luminous Ghibli Japanese Architecture: Real Textured Machiya White Shikkui Plaster,
	#    Warm/Dark Cedar Timber, Vivid Vermilion Lacquer, Glowing Shoji & Fluted Kawara Tile Roofs!
	_cedar_dark_mat = _make_wood_shoji_mat(0, Color("#523424"), Color("#2c1b12"), Color.BLACK, 0.0, 1.15, 0.22, 0.04)
	_cedar_warm_mat = _make_wood_shoji_mat(0, Color("#8f5a36"), Color("#57341e"), Color.BLACK, 0.0, 1.25, 0.18, 0.03)
	_vermilion_mat = _make_wood_shoji_mat(4, Color("#e33629"), Color("#8c1712"), Color.BLACK, 0.0, 1.15, 0.14, 0.02)
	_shoji_warm_mat = _make_wood_shoji_mat(1, Color("#fff2d4"), Color("#3b2316"), Color("#ffc46b"), 0.72, 1.05, 0.12, 0.0)
	_shoji_amber_mat = _make_wood_shoji_mat(1, Color("#ffebd1"), Color("#331d12"), Color("#ffa84c"), 0.88, 1.18, 0.12, 0.0)

	_kawara_roof_mat = _make_kawara_roof_mat(Color("#f0f6ff"), 0.42, 0.28)
	_kawara_shrine_mat = _make_kawara_roof_mat(Color("#dcebff"), 0.48, 0.34)

	_shikkui_plaster_mat = _make_wood_shoji_mat(3, Color("#ffffff"), Color("#3d261a"), Color.BLACK, 0.0, 1.0, 0.14, 0.0)
	_shikkui_plaster_mat.set_shader_parameter("use_plaster_textures", true)
	_shikkui_plaster_mat.set_shader_parameter("plaster_albedo_tex", _load_cloudhaven_pbr_tex("machiya_plaster_wood_albedo.png"))
	_shikkui_plaster_mat.set_shader_parameter("plaster_normal_tex", _load_cloudhaven_pbr_tex("machiya_plaster_wood_normal.png"))
	_shikkui_plaster_mat.set_shader_parameter("plaster_rough_tex", _load_cloudhaven_pbr_tex("machiya_plaster_wood_rough.png"))

	# 3. Luminous Stylized Turquoise-Emerald Anime Water (Cloud-Canal, Spirit Pond & Waterfalls!)
	_canal_water_mat = ShaderMaterial.new()
	_canal_water_mat.shader = ANIME_WATER_SHADER
	_canal_water_mat.set_shader_parameter("shallow_color", Color(0.10, 0.72, 0.72, 0.94))
	_canal_water_mat.set_shader_parameter("deep_color", Color(0.04, 0.38, 0.58, 0.98))
	_canal_water_mat.set_shader_parameter("caustic_color", Color(0.84, 0.98, 0.98, 1.0))
	_canal_water_mat.set_shader_parameter("sky_reflect_tint", Color(0.45, 0.80, 0.98, 1.0))
	_canal_water_mat.set_shader_parameter("sun_glint_color", Color(1.0, 0.96, 0.82, 1.0))
	_canal_water_mat.set_shader_parameter("flow_dir", Vector2(0.04, 0.38))
	_canal_water_mat.set_shader_parameter("ripple_scale", 1.85)
	_canal_water_mat.set_shader_parameter("caustic_intensity", 0.76)
	_canal_water_mat.set_shader_parameter("foam_edge_width", 0.095)
	_canal_water_mat.set_shader_parameter("petal_amount", 0.72)
	_canal_water_mat.set_shader_parameter("is_waterfall", 0.0)

	_waterfall_mat = ShaderMaterial.new()
	_waterfall_mat.shader = ANIME_WATER_SHADER
	_waterfall_mat.set_shader_parameter("shallow_color", Color(0.18, 0.76, 0.84, 0.92))
	_waterfall_mat.set_shader_parameter("deep_color", Color(0.06, 0.44, 0.68, 0.96))
	_waterfall_mat.set_shader_parameter("sky_reflect_tint", Color(0.62, 0.88, 1.0, 1.0))
	_waterfall_mat.set_shader_parameter("is_waterfall", 1.0)
	_waterfall_mat.set_shader_parameter("ripple_scale", 1.75)
	_waterfall_mat.set_shader_parameter("caustic_intensity", 0.48)
	_waterfall_mat.set_shader_parameter("foam_edge_width", 0.13)
	_waterfall_mat.set_shader_parameter("petal_amount", 0.0)

	_pond_water_mat = ShaderMaterial.new()
	_pond_water_mat.shader = ANIME_WATER_SHADER
	_pond_water_mat.set_shader_parameter("shallow_color", Color(0.09, 0.68, 0.68, 0.94))
	_pond_water_mat.set_shader_parameter("deep_color", Color(0.03, 0.34, 0.54, 0.98))
	_pond_water_mat.set_shader_parameter("caustic_color", Color(0.84, 0.98, 0.96, 1.0))
	_pond_water_mat.set_shader_parameter("sky_reflect_tint", Color(0.46, 0.80, 0.98, 1.0))
	_pond_water_mat.set_shader_parameter("sun_glint_color", Color(1.0, 0.96, 0.82, 1.0))
	_pond_water_mat.set_shader_parameter("flow_dir", Vector2(0.04, 0.03))
	_pond_water_mat.set_shader_parameter("ripple_scale", 1.45)
	_pond_water_mat.set_shader_parameter("ripple_strength", 0.065)
	_pond_water_mat.set_shader_parameter("caustic_intensity", 0.74)
	_pond_water_mat.set_shader_parameter("foam_edge_width", 0.065)
	_pond_water_mat.set_shader_parameter("petal_amount", 0.85)
	_pond_water_mat.set_shader_parameter("is_waterfall", 0.0)

	# 4. Luminous Ghibli Sunlit White & Periwinkle-Azure Sea of Clouds (strictly below Y = -8.0!)
	_cloud_sea_top_mat = _make_cloud_sea_mat(Color("#fffef9"), Color("#edf5ff"), Color("#7da8de"), 0.14, 0.036, 1.6, 0.94, 0.10)
	_cloud_sea_mid_mat = _make_cloud_sea_mat(Color("#f5f9ff"), Color("#d4e6fa"), Color("#6391cf"), 0.09, 0.028, 2.0, 0.96, 0.09)
	_cloud_sea_deep_mat = _make_cloud_sea_mat(Color("#e3f0fc"), Color("#b5d2f2"), Color("#4f7ec0"), 0.05, 0.021, 2.4, 0.98, 0.08)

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

	_sap_gold_mat = _make_emissive_mat(Color("#ffe082"), Color("#ffbe42"), 1.05)
	_lantern_red_mat = _make_emissive_mat(Color("#f03e30"), Color("#ff5938"), 1.35)
	_lantern_cream_mat = _make_emissive_mat(Color("#fff0c4"), Color("#ffc466"), 1.15)
	_lantern_stone_glow_mat = _make_emissive_mat(Color("#ffe49e"), Color("#ffb84d"), 1.15)
	_brazier_ember_mat = _make_emissive_mat(Color("#ff6e30"), Color("#ff4c1f"), 1.65)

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

	# 8. Luminous Ghibli Sunlit White & Periwinkle Cumulus Cloud-Tower Materials (strictly Layer 6 Z = -134..-165!)
	_cloud_bank_mats.clear()
	for i in range(3):
		var cm := StandardMaterial3D.new()
		cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cm.cull_mode = BaseMaterial3D.CULL_DISABLED
		cm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		cm.albedo_texture = PixelArtFactory.get_cloudhaven_texture("cloud_bank_%d.png" % i)
		cm.albedo_color = Color(1.0, 1.0, 1.0, 0.94)
		_cloud_bank_mats.append(cm)

	_mist_wisp_mat = StandardMaterial3D.new()
	_mist_wisp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mist_wisp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mist_wisp_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mist_wisp_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mist_wisp_mat.albedo_texture = PixelArtFactory.get_cloudhaven_texture("cloud_bank_1.png")
	_mist_wisp_mat.albedo_color = Color(0.94, 0.97, 1.0, 0.14)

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
	# Playable 2.5D corridor bounds spanning X = -15..+362, Y = -6..+36
	var bounds := StaticBody3D.new()
	bounds.name = "DepthBounds"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	_world_root.add_child(bounds)
	_add_collider_box(bounds, Vector3(382.0, 44.0, 0.4), Vector3(173.5, 14.0, -2.02))
	_add_collider_box(bounds, Vector3(382.0, 44.0, 0.4), Vector3(173.5, 14.0, 1.25))
	_add_collider_box(bounds, Vector3(1.2, 44.0, 6.0), Vector3(WORLD_MIN_X - 0.6, 14.0, -0.4))
	_add_collider_box(bounds, Vector3(1.2, 44.0, 6.0), Vector3(WORLD_MAX_X + 0.6, 14.0, -0.4))

	# 1. LOWER PROMENADE (Y = 0.0): X = -26..+17.5 (West) & X = +26.5..+168.4 (East)
	_create_solid_block("SkyPromenadeLowerWest", Vector3(43.5, 1.2, 6.3), Vector3(-4.25, -0.6, 0.70), _stone_promenade_mat)
	_create_solid_block("SkyPromenadeLowerEast", Vector3(141.9, 1.2, 6.3), Vector3(97.45, -0.6, 0.70), _stone_promenade_mat)
	var canal_bed_mat := StandardMaterial3D.new()
	canal_bed_mat.albedo_color = Color("#1b828a")
	canal_bed_mat.roughness = 0.78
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

	# --- LAYER 5 (Z = -100.0 .. -122.0): Distant Misty Celestial Pagoda Silhouettes (Anime Sky-Blue Perspective) ---
	var layer5 := Node3D.new()
	layer5.name = "DepthLayer_5_PagodaSpires"
	_backdrop_root.add_child(layer5)

	var l5_spire_mat := StandardMaterial3D.new()
	l5_spire_mat.albedo_color = Color("#8eb4db")
	l5_spire_mat.roughness = 0.94
	var l5_roof_mat := StandardMaterial3D.new()
	l5_roof_mat.albedo_color = Color("#5f87b5")
	l5_roof_mat.roughness = 0.92
	var l5_win_mat := _make_emissive_mat(Color("#fff0bf"), Color("#ffd275"), 0.72)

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

	# --- LAYER 6 (Z = -134.0 .. -165.0): Towering Sunlit Ghibli Cumulus Cloud-Towers + Distant Azure Mountain Ridges ---
	var layer6 := Node3D.new()
	layer6.name = "DepthLayer_6_MountainsAndClouds"
	_backdrop_root.add_child(layer6)

	var peak_azure := StandardMaterial3D.new()
	peak_azure.albedo_color = Color("#6b99cc")
	peak_azure.roughness = 0.96
	var peak_cerulean := StandardMaterial3D.new()
	peak_cerulean.albedo_color = Color("#7eaad6")
	peak_cerulean.roughness = 0.96
	var peak_mist := StandardMaterial3D.new()
	peak_mist.albedo_color = Color("#94bce0")
	peak_mist.roughness = 0.96

	var l6_mountains := [
		[-85.0, 18.0, -156.0, 84.0, 44.0, 14.0, peak_cerulean],
		[-20.0, 16.0, -154.0, 72.0, 38.0, 14.0, peak_azure],
		[48.0, 22.0, -158.0, 96.0, 54.0, 14.0, peak_mist],
		[118.0, 17.5, -155.0, 78.0, 42.0, 14.0, peak_azure],
		[188.0, 24.0, -160.0, 102.0, 58.0, 14.0, peak_mist],
		[256.0, 19.5, -156.0, 86.0, 46.0, 14.0, peak_cerulean],
		[324.0, 26.0, -161.0, 108.0, 62.0, 14.0, peak_mist],
		[396.0, 22.0, -157.0, 92.0, 52.0, 14.0, peak_cerulean],
		[462.0, 20.0, -159.0, 88.0, 48.0, 14.0, peak_azure],
	]
	for mi_idx in range(l6_mountains.size()):
		var ms: Array = l6_mountains[mi_idx]
		var pm_node := MeshInstance3D.new()
		pm_node.name = "AnimePeak_%d" % mi_idx
		var prism := PrismMesh.new()
		prism.left_to_right = 0.34 + float(mi_idx % 4) * 0.11
		prism.size = Vector3(float(ms[3]), float(ms[4]), float(ms[5]))
		pm_node.mesh = prism
		pm_node.material_override = ms[6] as Material
		pm_node.position = Vector3(float(ms[0]), float(ms[1]) - float(ms[4]) * 0.25, float(ms[2]))
		pm_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer6.add_child(pm_node)

	# STRICT ZERO-CLOUD CAMERA EXCLUSION: ALL Cumulus Cloud-Towers strictly in Layer 6 (Z = -136.0 .. -150.0)!
	# ZERO foreground/under-terrace clouds anywhere near the camera!
	var cloud_specs := [
		[-62.0, 20.0, -138.0, 88.0, 40.0, 0.14],
		[12.0, 24.0, -144.0, 96.0, 44.0, 0.12],
		[88.0, 22.0, -137.0, 90.0, 42.0, 0.13],
		[168.0, 27.0, -147.0, 104.0, 48.0, 0.11],
		[246.0, 25.0, -140.0, 98.0, 44.0, 0.12],
		[326.0, 30.0, -149.0, 108.0, 50.0, 0.10],
		[406.0, 28.0, -142.0, 102.0, 46.0, 0.12],
		[472.0, 25.0, -146.0, 96.0, 44.0, 0.12],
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

	# Tiny golden drifting sky-lanterns floating across the distant sky-city horizon (Z = -58..-112)
	for sli in range(32):
		var sl_pos := Vector3(-30.0 + float(sli) * 14.5, 8.0 + float(sli % 6) * 3.4, -58.0 - float((sli * 7) % 10) * 5.6)
		var lbox := _create_visual_box("HorizonSkyLantern_%d" % sli, Vector3(0.34, 0.48, 0.34), sl_pos, _lantern_cream_mat if sli % 2 == 0 else _lantern_red_mat, layer6)
		lbox.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sky_lanterns.append({"node": lbox, "base": sl_pos, "phase": float(sli) * 0.72})


func _spawn_varied_hillside_inn(parent: Node3D, iname: String, pos: Vector3, width: float, tiers: int, seed_idx: int) -> void:
	var inn := Node3D.new()
	inn.name = iname
	inn.position = pos
	parent.add_child(inn)
	var cur_y := 0.0
	var depth := 3.8 + float(seed_idx % 2) * 0.6
	for ti in range(tiers):
		var w := width * (1.0 - float(ti) * 0.14)
		var h := 2.85 + float((seed_idx + ti) % 3) * 0.35
		var wall_mat := _shikkui_plaster_mat if ((ti + seed_idx) % 2 == 0) else _cedar_dark_mat
		var body := _create_visual_box("InnBody_%d" % ti, Vector3(w, h, depth), Vector3(0.0, cur_y + h * 0.5, 0.0), wall_mat, inn)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var win_mat := _shoji_amber_mat if ((seed_idx + ti) % 2 == 0) else _shoji_warm_mat
		var win_count := 2 if w < 8.5 else 3
		for wi in range(win_count):
			var wx := lerpf(-w * 0.32, w * 0.32, float(wi) / maxf(1.0, float(win_count - 1)))
			var sh := _create_visual_box("InnWin_%d_%d" % [ti, wi], Vector3(w * 0.24, h * 0.54, 0.14), Vector3(wx, cur_y + h * 0.52, depth * 0.505), win_mat, inn)
			sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_spawn_kawara_eave(inn, Vector3(0.0, cur_y + h + 0.12, 0.0), w + 1.45, depth + 1.25, 0.44)
		cur_y += h + 0.38
	if seed_idx % 3 == 0:
		_spawn_hanging_chochin(inn, Vector3(-width * 0.35, 2.2, depth * 0.62), true)
		_spawn_hanging_chochin(inn, Vector3(width * 0.35, 2.2, depth * 0.62), false)


func _spawn_layer2_aqueduct(parent: Node3D, pos: Vector3, width: float, arches: int, with_fall: bool = false) -> void:
	var aq := Node3D.new()
	aq.name = "SkyAqueduct_%d" % int(pos.x)
	aq.position = pos
	parent.add_child(aq)
	_create_visual_box("AqDeck", Vector3(width, 0.72, 2.2), Vector3(0.0, 0.0, 0.0), _stone_wall_mat, aq)
	_create_visual_box("AqTrim", Vector3(width, 0.16, 2.4), Vector3(0.0, 0.40, 0.0), _vermilion_mat, aq)
	var span := width / float(arches)
	for i in range(arches + 1):
		var px := -width * 0.5 + float(i) * span
		_create_visual_box("AqPier_%d" % i, Vector3(0.85, 8.5, 1.9), Vector3(px, -4.4, 0.0), _stone_wall_mat, aq)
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
	var lm := Node3D.new()
	lm.name = "L3_%s_%d" % [kind.capitalize(), idx]
	lm.position = pos
	parent.add_child(lm)

	# Massive Ishigaki stone castle cliff foundation (kept compact in Z to respect Layer 3 bounds Z = -36..-52)
	var base_d := minf(9.2, base_w * 0.60)
	_create_visual_box("L3_CliffBase", Vector3(base_w * 1.18, 15.0, base_d), Vector3(0.0, -7.0, 0.0), _stone_cliff_mat, lm)

	var cur_y := 0.5
	for ti in range(tiers):
		var sc := 1.0 - float(ti) * (0.14 if kind == "castle" else 0.10)
		var bw := base_w * sc
		var bd := minf(8.2, base_d * sc)
		var bh := 3.1 if kind == "bathhouse" else 2.75
		var mat := _shikkui_plaster_mat if (kind == "castle" or ti % 2 == 1) else _cedar_dark_mat
		var b := _create_visual_box("L3_Tier_%d" % ti, Vector3(bw, bh, bd), Vector3(0.0, cur_y + bh * 0.5, 0.0), mat, lm)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var win_m := _shoji_amber_mat if kind == "bathhouse" else _shoji_warm_mat
		var wbox := _create_visual_box("L3_Win_%d" % ti, Vector3(bw * 0.74, bh * 0.44, 0.18), Vector3(0.0, cur_y + bh * 0.52, bd * 0.506), win_m, lm)
		wbox.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if kind == "bathhouse" and ti == 1:
			_create_visual_box("L3_VermBand", Vector3(bw * 1.04, 0.36, bd * 1.04), Vector3(0.0, cur_y + 0.2, 0.0), _vermilion_mat, lm)
		_spawn_kawara_eave(lm, Vector3(0.0, cur_y + bh + 0.18, 0.0), bw * 1.32, bd * 1.24, 0.56)
		cur_y += bh + 0.44

	if kind == "bathhouse":
		_create_visual_box("L3_Chimney", Vector3(1.5, 6.8, 1.5), Vector3(base_w * 0.28, cur_y + 2.2, -1.4), _stone_wall_mat, lm)
		_create_visual_box("L3_ChimneyCap", Vector3(1.85, 0.4, 1.85), Vector3(base_w * 0.28, cur_y + 5.7, -1.4), _dark_iron_mat, lm)
	else:
		_create_visual_box("L3_KeepRidge", Vector3(base_w * 0.55, 0.65, 0.75), Vector3(0.0, cur_y + 0.45, 0.0), _kawara_shrine_mat, lm)
		for sx in [-base_w * 0.26, base_w * 0.26]:
			_create_tapered_cyl("L3_Finial_%d" % int(sx), 0.10, 0.30, 1.1, Vector3(sx, cur_y + 1.15, 0.0), Vector3.ZERO, _gold_brass_mat, lm)


func _spawn_layer4_floating_island(
	parent: Node3D, idx: int, pos: Vector3, width: float, pagoda_tiers: int, has_fall: bool, has_giant_torii: bool
) -> void:
	var isl := Node3D.new()
	isl.name = "FloatingSkyIsland_%d" % idx
	isl.position = pos
	parent.add_child(isl)

	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color("#4a8c5c")
	cap_mat.roughness = 0.88

	# Craggy sculpted sky-island cliff mass using real textured stonework/rock (NOT a smooth untextured cone!)
	var under := _create_tapered_cyl("IslandUnder", width * 0.48, width * 0.10, width * 0.72, Vector3(0.0, -width * 0.34, 0.0), Vector3.ZERO, _stone_cliff_mat, isl)
	under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var crag_l := _create_tapered_cyl("IslandCragL", width * 0.28, width * 0.05, width * 0.56, Vector3(-width * 0.24, -width * 0.24, 0.4), Vector3(0.0, 0.0, 12.0), _stone_cliff_mat, isl)
	crag_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var crag_r := _create_tapered_cyl("IslandCragR", width * 0.26, width * 0.06, width * 0.52, Vector3(width * 0.25, -width * 0.22, -0.3), Vector3(0.0, 0.0, -10.0), _stone_cliff_mat, isl)
	crag_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top_deck := _create_tapered_cyl("IslandTop", width * 0.46, width * 0.52, 1.35, Vector3(0.0, 0.55, 0.0), Vector3.ZERO, cap_mat, isl)
	top_deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Crisp white-plaster & slate-indigo distant island pagoda (centered at X = -width * 0.06, well clear of right cliff-lip waterfall!)
	var pag_wall := StandardMaterial3D.new()
	pag_wall.albedo_color = Color("#ebe6db")
	pag_wall.roughness = 0.86
	var pag_roof := StandardMaterial3D.new()
	pag_roof.albedo_color = Color("#3e5578")
	pag_roof.roughness = 0.82

	var pag_x := -width * 0.06 if has_fall else 0.0
	var cur_y := 1.25
	for ti in range(pagoda_tiers):
		var s := 1.0 - float(ti) * 0.13
		var bw := 3.8 * s
		var bh := 2.0 * s
		var body := _create_visual_box("FarPagBody_%d" % ti, Vector3(bw, bh, bw * 0.78), Vector3(pag_x, cur_y + bh * 0.5, 0.0), pag_wall, isl)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var win := _create_visual_box("FarPagWin_%d" % ti, Vector3(bw * 0.56, bh * 0.40, 0.14), Vector3(pag_x, cur_y + bh * 0.5, bw * 0.40), _lantern_cream_mat, isl)
		win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var roof := _create_visual_box("FarPagRoof_%d" % ti, Vector3(bw * 1.62, 0.46, bw * 1.24), Vector3(pag_x, cur_y + bh + 0.20, 0.0), pag_roof, isl)
		roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cur_y += bh + 0.36
	var spire := _create_tapered_cyl("FarPagSpire", 0.07, 0.22, 3.4, Vector3(pag_x, cur_y + 1.5, 0.0), Vector3.ZERO, _gold_brass_mat, isl)
	spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Clustered village huts positioned strictly on the left/center side — NEVER near the dedicated right cliff-lip waterfall chute!
	var hut_xs := [-width * 0.32, -width * 0.22] if has_fall else [-width * 0.30, width * 0.28]
	for vi in range(hut_xs.size()):
		var vx: float = float(hut_xs[vi])
		var hut := _create_visual_box("IslHut_%d" % vi, Vector3(2.1, 1.5, 1.7), Vector3(vx, 1.8, 1.5), pag_wall, isl)
		hut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var hut_r := _create_visual_box("IslHutRoof_%d" % vi, Vector3(2.8, 0.35, 2.2), Vector3(vx, 2.7, 1.5), pag_roof, isl)
		hut_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var hl := _create_visual_box("IslHutGlow_%d" % vi, Vector3(1.0, 0.60, 0.12), Vector3(vx, 1.8, 2.40), _lantern_red_mat if vi % 2 == 0 else _lantern_cream_mat, isl)
		hl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Fixed: parent IslandMonolithTorii directly to `isl` so it stands ON the floating sky-island!
	if has_giant_torii:
		_spawn_torii_gate("IslandMonolithTorii_%d" % idx, Vector3(-width * 0.28, 1.15, 2.1), 4.0, 5.4, false, 0.0, isl)

	# Layered non-blobby painted Sakura & Pine canopy cards crowning the floating island (well clear of waterfall chute)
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

	# Dedicated cliff-lip waterfall chute strictly on the outer right rocky lip (x = +width * 0.44, y <= +0.55)
	# Cascading straight down into the Sea of Clouds — ZERO intersection with any building or roof!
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
	var cur_y := 0.0
	for ti in range(tiers):
		var sc := (1.0 - float(ti) * 0.105) * scale_mult
		var bw := 6.2 * sc
		var bh := 2.9 * sc
		var body := _create_visual_box("SpBody_%d" % ti, Vector3(bw, bh, bw * 0.7), Vector3(0.0, cur_y + bh * 0.5, 0.0), body_mat, sp)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if ti % 2 == 0:
			var win := _create_visual_box("SpWin_%d" % ti, Vector3(bw * 0.45, bh * 0.30, 0.2), Vector3(0.0, cur_y + bh * 0.5, bw * 0.36), win_mat, sp)
			win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var roof := _create_visual_box("SpRoof_%d" % ti, Vector3(bw * 1.72, 0.65 * scale_mult, bw * 1.15), Vector3(0.0, cur_y + bh + 0.24 * scale_mult, 0.0), roof_mat, sp)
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
	pond_bed_mat.albedo_color = Color("#187882")
	pond_bed_mat.roughness = 0.80
	var basin := _create_visual_box("SpiritPondBasin", Vector3(54.0, 0.45, 11.4), Vector3(141.0, -0.58, -7.7), pond_bed_mat, _backdrop_root)
	basin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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

	# Warm golden courtyard light spilling across the combat floor
	var d_light := OmniLight3D.new()
	d_light.light_color = Color("#ffbd66")
	d_light.light_energy = 1.05
	d_light.omni_range = 16.0
	d_light.light_volumetric_fog_energy = 0.0
	d_light.position = Vector3(0.0, 4.2, 5.2)
	dojo.add_child(d_light)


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
	lgt.light_color = Color("#ff8a3d")
	lgt.light_energy = 0.78
	lgt.omni_range = 6.8
	lgt.light_volumetric_fog_energy = 0.0
	lgt.position = Vector3(0.0, 1.55, 0.55)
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
	## Living non-hostile Japanese folklore ambient creatures (TEXTURE_FILTER_NEAREST, zero combat interference!)
	# 1. White Kitsune Spirit Foxes (4 foxes trotting & wagging fluffy tails near Torii gates & Plinths)
	var kitsune_specs := [
		["Kitsune_Arrival", Vector3(8.2, 0.03, -2.42), 2.8, false],
		["Kitsune_SpiritPond", Vector3(120.2, 0.03, -2.48), 2.8, true],
		["Kitsune_UpperCitadel", Vector3(211.5, UPPER_Y + 0.03, -2.48), 2.8, false],
		["Kitsune_SummitSakura", Vector3(338.0, SUMMIT_Y + 0.03, -2.52), 3.0, true],
	]
	for ks in kitsune_specs:
		_spawn_creature(str(ks[0]), "creature_kitsune", ks[1] as Vector3, {
			"mode": "patrol", "patrol_radius": float(ks[2]), "speed": 1.6,
			"flip_h": bool(ks[3]), "rim_color": Color("#ffe5c7")
		})

	# 2. Floating Luminous Golden Sky-Koi swimming gracefully around Bathhouse, Stairway & 7-Tier Pagoda eaves!
	var koi_specs := [
		["SkyKoi_BathhouseA", Vector3(76.5, 4.4, -3.6), 4.8, 0.45, 0.0],
		["SkyKoi_BathhouseB", Vector3(85.5, 5.6, -4.4), 5.2, 0.50, 2.1],
		["SkyKoi_StairwayA", Vector3(178.5, 4.8, -3.8), 4.6, 0.42, 1.0],
		["SkyKoi_StairwayB", Vector3(190.5, 6.8, -4.2), 4.8, 0.46, 3.4],
		["SkyKoi_SummitA", Vector3(341.0, SUMMIT_Y + 4.8, -4.2), 5.4, 0.55, 0.6],
		["SkyKoi_SummitB", Vector3(353.0, SUMMIT_Y + 7.2, -6.5), 6.0, 0.60, 2.8],
	]
	for sk in koi_specs:
		_spawn_creature(str(sk[0]), "creature_sky_koi", sk[1] as Vector3, {
			"mode": "swim", "patrol_radius": float(sk[2]), "bob_amp": float(sk[3]),
			"phase": float(sk[4]), "speed": 1.15, "with_light": true
		})

	# 3. Origami Spirit Cranes gliding gracefully across Layer 2!
	var crane_specs := [
		["OrigamiCrane_0", Vector3(40.0, 8.8, -11.5), 1.0, 75.0, 0.0],
		["OrigamiCrane_1", Vector3(115.0, 10.2, -13.8), -1.0, 80.0, 1.4],
		["OrigamiCrane_2", Vector3(185.0, 12.0, -11.2), 1.0, 82.0, 2.7],
		["OrigamiCrane_3", Vector3(255.0, 13.8, -14.2), -1.0, 85.0, 0.8],
		["OrigamiCrane_4", Vector3(330.0, 15.8, -12.4), 1.0, 90.0, 2.1],
		["OrigamiCrane_5", Vector3(355.0, 17.4, -16.0), -1.0, 95.0, 3.6],
	]
	for cr in crane_specs:
		_spawn_creature(str(cr[0]), "creature_crane", cr[1] as Vector3, {
			"mode": "glide", "flip_h": float(cr[2]) < 0.0, "glide_span": float(cr[3]),
			"phase": float(cr[4]), "speed": 2.6, "bob_amp": 0.55, "rim_color": Color("#ffdcb5")
		})

	# 4. Playful Leaf-Hatted Tanuki lounging outside Arrival Teahouse, Sky-Ramen & Upper Tea Pavilion!
	_spawn_creature("Tanuki_ArrivalTeahouse", "creature_tanuki", Vector3(4.6, 0.02, -2.55), {
		"mode": "idle_bob", "bob_amp": 0.0, "flip_h": false, "rim_color": Color("#ffcf99")
	})
	_spawn_creature("Tanuki_MarketStall", "creature_tanuki", Vector3(46.6, 0.02, -2.62), {
		"mode": "idle_bob", "bob_amp": 0.0, "flip_h": false, "rim_color": Color("#ffcf99")
	})
	_spawn_creature("Tanuki_UpperTea", "creature_tanuki", Vector3(207.2, UPPER_Y + 0.02, -2.62), {
		"mode": "idle_bob", "bob_amp": 0.0, "flip_h": true, "rim_color": Color("#ffcf99")
	})

	# 5. Shy Emerald Pond Kappa peeking beside Spirit Pond!
	_spawn_creature("Kappa_SpiritPondW", "creature_kappa", Vector3(127.2, -0.02, -3.05), {
		"mode": "idle_bob", "bob_amp": 0.03, "bob_freq": 1.3, "flip_h": false, "rim_color": Color("#9ef5d4")
	})
	_spawn_creature("Kappa_SpiritPondE", "creature_kappa", Vector3(153.5, -0.02, -3.05), {
		"mode": "idle_bob", "bob_amp": 0.03, "bob_freq": 1.5, "flip_h": true, "rim_color": Color("#9ef5d4")
	})

	# 6. Tiny Glowing Kodama Tree Spirits gently bobbing around ancient sakura roots!
	var kodama_positions := [
		Vector3(137.8, 0.10, -3.25),
		Vector3(221.2, UPPER_Y + 0.12, -3.45),
		Vector3(339.2, SUMMIT_Y + 0.15, -4.15),
		Vector3(344.2, SUMMIT_Y + 0.25, -4.55),
		Vector3(348.8, SUMMIT_Y + 0.15, -4.20),
	]
	for ki in range(kodama_positions.size()):
		_spawn_creature("Kodama_%d" % ki, "creature_kodama", kodama_positions[ki], {
			"mode": "idle_bob", "bob_amp": 0.10, "bob_freq": 1.8 + float(ki) * 0.2,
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
	bh_light.light_color = Color("#ffd08a")
	bh_light.light_energy = 0.95
	bh_light.omni_range = 13.5
	bh_light.light_volumetric_fog_energy = 0.0
	bh_light.position = Vector3(0.0, 3.6, 3.8)
	bh.add_child(bh_light)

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
	## Dedicated Canal Source Waterfall Cliff cleanly positioned in the open Layer 2 channel
	## behind the Vermilion Taikobashi Drum Bridge (X = 14..30, Z = -18.0..-23.5) — ZERO buildings nearby!
	var wf_root := Node3D.new()
	wf_root.name = "WaterfallCliffComplex"
	_backdrop_root.add_child(wf_root)

	var cliff_blocks := [
		[Vector3(16.2, 4.4, -21.2), Vector3(6.2, 11.2, 4.6)],
		[Vector3(22.0, 5.8, -21.6), Vector3(8.8, 13.8, 4.8)],
		[Vector3(27.8, 4.4, -21.2), Vector3(6.2, 11.2, 4.6)],
	]
	for ci in range(cliff_blocks.size()):
		var cb: Array = cliff_blocks[ci]
		_create_visual_box("CliffTerrace_%d" % ci, cb[1] as Vector3, cb[0] as Vector3, _stone_cliff_mat, wf_root)

	for cti in range(5):
		var cx := 15.2 + float(cti) * 3.4
		var cy := 10.6 + (2.2 if (cx > 18.5 and cx < 25.5) else 0.0)
		var card := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(5.2 + float(cti % 2) * 0.9, 4.0 + float(cti % 2) * 0.6)
		card.mesh = qm
		card.material_override = _sakura_card_mats[cti % 3] if (cti % 2 == 0) else _pine_card_mat
		card.position = Vector3(cx, cy, -20.2 - float(cti % 2) * 0.8)
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wf_root.add_child(card)

	var falls_specs := [
		[Vector3(22.0, 6.2, -18.8), Vector2(5.6, 13.0)],
		[Vector3(17.8, 4.6, -18.6), Vector2(1.9, 9.8)],
		[Vector3(26.2, 4.6, -18.6), Vector2(1.9, 9.8)],
	]
	for fi in range(falls_specs.size()):
		var fs: Array = falls_specs[fi]
		var fall_mi := MeshInstance3D.new()
		fall_mi.name = "WaterfallSheet_%d" % fi
		var qm := QuadMesh.new()
		qm.size = fs[1] as Vector2
		fall_mi.mesh = qm
		fall_mi.material_override = _waterfall_mat
		fall_mi.position = fs[0] as Vector3
		fall_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wf_root.add_child(fall_mi)

	var plunge := MeshInstance3D.new()
	plunge.name = "WaterfallPlungePool"
	var pp := PlaneMesh.new()
	pp.size = Vector2(11.6, 5.2)
	plunge.mesh = pp
	plunge.material_override = _canal_water_mat
	plunge.position = Vector3(22.0, -0.20, -17.4)
	plunge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wf_root.add_child(plunge)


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
	_spawn_hanging_chochin(m, Vector3(-width * 0.34, 2.95, depth * 0.62), true)
	_spawn_hanging_chochin(m, Vector3(width * 0.34, 2.95, depth * 0.62), false)

	var top_y := 3.68
	if floors >= 2:
		var f2_y := top_y + f2_h * 0.5
		_create_visual_box("F2_Body", Vector3(width * 0.94, f2_h, depth * 0.92), Vector3(0.0, f2_y, -0.10), _shikkui_plaster_mat, m)
		for wx in [-width * 0.24, width * 0.24]:
			_create_visual_box("F2_Shoji_%d" % int(wx * 10), Vector3(width * 0.34, 1.58, 0.14), Vector3(wx, f2_y + 0.05, depth * 0.455), _shoji_amber_mat, m)
		if has_balcony:
			_create_visual_box("BalFloor", Vector3(width * 0.88, 0.12, 0.72), Vector3(0.0, 3.82, depth * 0.52), _cedar_warm_mat, m)
			_create_visual_box("BalTop", Vector3(width * 0.88, 0.08, 0.10), Vector3(0.0, 4.48, depth * 0.84), _vermilion_mat, m)
			for bx in [-width * 0.40, -width * 0.14, width * 0.14, width * 0.40]:
				_create_visual_box("BalP_%d" % int(bx * 10), Vector3(0.10, 0.68, 0.10), Vector3(bx, 4.16, depth * 0.84), _cedar_dark_mat, m)
		_spawn_kawara_eave(m, Vector3(0.0, 6.48, -0.10), width + 1.65, depth + 1.65, 0.50)
		top_y = 6.72
	if floors >= 3:
		var f3_h := 2.35
		var f3_y := top_y + f3_h * 0.5
		_create_visual_box("F3_Body", Vector3(width * 0.72, f3_h, depth * 0.76), Vector3(0.0, f3_y, -0.15), _cedar_dark_mat, m)
		_create_visual_box("F3_Shoji", Vector3(width * 0.42, 1.35, 0.14), Vector3(0.0, f3_y, depth * 0.34), _shoji_warm_mat, m)
		_spawn_kawara_eave(m, Vector3(0.0, top_y + f3_h + 0.12, -0.15), width * 1.02, depth * 1.08, 0.48)
		_create_visual_box("RoofRidge3", Vector3(width * 0.76, 0.34, 0.42), Vector3(0.0, top_y + f3_h + 0.72, -0.15), _kawara_shrine_mat, m)
	elif floors >= 2:
		_create_visual_box("RoofRidge2", Vector3(width + 0.55, 0.34, 0.42), Vector3(0.0, 7.12, -0.10), _kawara_shrine_mat, m)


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
			if i % 3 == 1:
				var lgt := OmniLight3D.new()
				lgt.light_color = Color("#ff9f4d") if (i % 2 == 0) else Color("#ffc46b")
				lgt.light_energy = 0.72
				lgt.omni_range = 7.5
				lgt.light_volumetric_fog_energy = 0.0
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
	light.light_color = Color("#ffbd66")
	light.light_energy = 0.68
	light.omni_range = 6.2
	light.light_volumetric_fog_energy = 0.0
	light.position = Vector3(0.0, 1.44, 0.48)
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
			lnode.position = base + Vector3(sin(_fx_time * 0.32 + ph) * 1.1, sin(_fx_time * 0.52 + ph) * 0.65, 0.0)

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
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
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
	var cm := CylinderMesh.new()
	cm.top_radius = top_rad
	cm.bottom_radius = bot_rad
	cm.height = height
	cm.radial_segments = 10
	mi.mesh = cm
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
