class_name EdenSanctuaryBuilder
extends Node3D

## Builds Phase 8B standalone Japanese anime sky-city zone — "CLOUDHAVEN SANCTUARY" (200m, X: -15 .. +185):
## 1. Sub-Zone 1 (X: -15..+45): Vermilion Torii Sky-Gate & Lantern Promenade
##    - Grand vermilion Torii Arrival Gate beside the Outskirts return portal (X=-6.0)
##    - Dense row of 2-story traditional Machiya townhouses (Z<=-3.6) with dark cedar framing,
##      Shikkui plaster walls, curved Kawara roofs, warm glowing Shoji screens & Chochin lantern strings
##    - Real layered painterly Sakura & Crimson Maple trees (zero plastic sphere blobs!)
##    - Arched vermilion Taikobashi drum bridge spanning a shimmering turquoise cloud-fed canal (X=+16.5..+27.5)
## 2. Sub-Zone 2 (X: +45..+105): Cloud-Market Alley & Bathhouse / Teahouse Plaza
##    - Monumental 3-tier Sky-Bathhouse / Grand Teahouse facade with balconies, warm Shoji & rising steam
##    - Street-side Ramen, Matcha Tea & Kitsune Mask stalls with split cloth Noren curtains & sake barrels
##    - Archivist Lyra (X=+64.0) in Miko Shrine Archivist kimono at a carved wooden shrine kiosk
##    - 8 living kimono/yukata townsfolk, merchants & lantern-bearers strolling along Z=-2.5..-2.9
##    - Dramatic sunlit waterfall cascading off an upper cloud-terrace cliff behind the town (Z=-15..-23)
## 3. Sub-Zone 3 (X: +105..+152): Senbon-Torii Corridor, Spirit Pond & Corrupted Shrine Courtyard
##    - Rhythmic colonnade of weathered vermilion Senbon-Torii gates bordering the mirror Spirit Pond
##    - Mossy stone Guardian Fox / Komainu statues & floating glowing Ofuda paper talismans
##    - Two interactive Old World Memory Plinths (X=+116.0 & X=+142.0)
##    - Zone-4 Harmonized Enemies (2 Corrupted Spirit Lanterns + 1 Corrupted Shrine Ronin, clamped X=112..148)
## 4. Sub-Zone 4 (X: +152..+188): Grand Sky-Pagoda Terrace & Colossal Sakura Sky-Tree
##    - Monumental 5-tier Grand Sky-Pagoda & elevated Shrine Sanctuary Cliff Wall with tiered stone stairways
##      wrapping the far-right end cleanly above the billowing Sea of Clouds (zero abrupt cut-off!)
##    - Colossal Ancient Sakura Sky-Tree with gnarled bark trunk, sweeping angled boughs, dozens of layered
##      alpha-cutout Sakura blossom cluster cards, hanging wisteria garlands & angled golden sunbeams
##    - Interactive Resonance Altar (X=+172.0) inlaid with sacred gold rings & healing-wave pulse VFX

signal npc_dialogue_requested(npc: Node3D)

const ENEMY_ENFORCER_SCRIPT := preload("res://src/entities/enemies/enemy_enforcer.gd")
const ENEMY_DRONE_SCRIPT := preload("res://src/entities/enemies/enemy_drone.gd")
const NPC_CONTACT_SCRIPT := preload("res://src/entities/npcs/npc_contact.gd")

const WOOD_SHOJI_SHADER := preload("res://shaders/sanctuary_wood_shoji.gdshader")
const STONE_SHADER := preload("res://shaders/sanctuary_stone.gdshader")
const WATER_SHADER := preload("res://shaders/sanctuary_water.gdshader")
const FOLIAGE_SHADER := preload("res://shaders/sanctuary_foliage.gdshader")
const CLOUD_SEA_SHADER := preload("res://shaders/sanctuary_cloud_sea.gdshader")
const BEAM_SHADER := preload("res://shaders/volumetric_beam.gdshader")

const WORLD_MIN_X: float = -15.0
const WORLD_MAX_X: float = 185.0
const POND_CLAMP_MIN_X: float = 112.0
const POND_CLAMP_MAX_X: float = 148.0

var _world_root: Node3D
var _props_root: Node3D
var _entities_root: Node3D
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

# Painterly alpha-cutout card materials
var _sakura_card_mats: Array[ShaderMaterial] = []
var _maple_card_mats: Array[ShaderMaterial] = []
var _pine_card_mat: ShaderMaterial
var _wisteria_mats: Array[ShaderMaterial] = []
var _cloud_bank_mats: Array[StandardMaterial3D] = []
var _noren_mats: Dictionary = {}
var _ofuda_mat: StandardMaterial3D
var _tuft_mats: Array[ShaderMaterial] = []

# Animated elements
var _drifting_clouds: Array[Dictionary] = []
var _sky_lanterns: Array[Dictionary] = []
var _sky_birds: Array[Dictionary] = []
var _floating_ofuda: Array[Dictionary] = []
var _spirit_orbs: Array[Dictionary] = []
var _shrine_holo_pivot: Node3D = null
var _pulse_waves: Array[Dictionary] = []
var _fx_time: float = 0.0


func build_sanctuary() -> Vector3:
	PixelArtFactory.ensure_initialized()

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_drifting_clouds.clear()
	_sky_lanterns.clear()
	_sky_birds.clear()
	_floating_ofuda.clear()
	_spirit_orbs.clear()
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

	_backdrop_root = Node3D.new()
	_backdrop_root.name = "SanctuaryBackdrop"
	add_child(_backdrop_root)

	_vfx_root = Node3D.new()
	_vfx_root.name = "SanctuaryVFX"
	add_child(_vfx_root)

	_init_materials()
	_build_corridor_bounds_and_promenade()
	_build_cloud_sea_and_sky_horizon()
	_build_subzone_1_torii_gate_and_machiya_promenade()
	_build_subzone_2_cloud_market_and_bathhouse_plaza()
	_build_subzone_3_senbon_torii_and_spirit_pond()
	_build_subzone_4_pagoda_terrace_and_sakura_skytree()
	_build_cloudhaven_townsfolk()
	_build_ambient_sanctuary_particles()
	_register_spawn_markers()

	return Vector3(-3.2, 0.05, -0.3)


func _init_materials() -> void:
	# 1. Carved Granite Flagstone & Cobblestone Sky-Terrace Materials
	_stone_promenade_mat = ShaderMaterial.new()
	_stone_promenade_mat.shader = STONE_SHADER
	_stone_promenade_mat.set_shader_parameter("limestone_color", Color("#c8bfa9"))
	_stone_promenade_mat.set_shader_parameter("weathered_color", Color("#6d675c"))
	_stone_promenade_mat.set_shader_parameter("moss_color", Color("#2d5a34"))
	_stone_promenade_mat.set_shader_parameter("moss_amount", 0.24)
	_stone_promenade_mat.set_shader_parameter("rune_intensity", 0.0)
	_stone_promenade_mat.set_shader_parameter("block_scale", 1.35)
	_stone_promenade_mat.set_shader_parameter("mortar_strength", 0.78)
	_stone_promenade_mat.set_shader_parameter("wet_sheen", 0.18)

	_stone_wall_mat = ShaderMaterial.new()
	_stone_wall_mat.shader = STONE_SHADER
	_stone_wall_mat.set_shader_parameter("limestone_color", Color("#a9a292"))
	_stone_wall_mat.set_shader_parameter("weathered_color", Color("#565249"))
	_stone_wall_mat.set_shader_parameter("moss_color", Color("#295430"))
	_stone_wall_mat.set_shader_parameter("moss_amount", 0.36)
	_stone_wall_mat.set_shader_parameter("rune_intensity", 0.0)
	_stone_wall_mat.set_shader_parameter("block_scale", 0.92)
	_stone_wall_mat.set_shader_parameter("mortar_strength", 0.82)

	_stone_shrine_mat = ShaderMaterial.new()
	_stone_shrine_mat.shader = STONE_SHADER
	_stone_shrine_mat.set_shader_parameter("limestone_color", Color("#cec4ad"))
	_stone_shrine_mat.set_shader_parameter("weathered_color", Color("#736b5d"))
	_stone_shrine_mat.set_shader_parameter("moss_color", Color("#295c32"))
	_stone_shrine_mat.set_shader_parameter("moss_amount", 0.34)
	_stone_shrine_mat.set_shader_parameter("rune_intensity", 0.42)
	_stone_shrine_mat.set_shader_parameter("block_scale", 0.95)
	_stone_shrine_mat.set_shader_parameter("mortar_strength", 0.74)

	_stone_cliff_mat = ShaderMaterial.new()
	_stone_cliff_mat.shader = STONE_SHADER
	_stone_cliff_mat.set_shader_parameter("limestone_color", Color("#64695f"))
	_stone_cliff_mat.set_shader_parameter("weathered_color", Color("#373c36"))
	_stone_cliff_mat.set_shader_parameter("moss_color", Color("#275231"))
	_stone_cliff_mat.set_shader_parameter("moss_amount", 0.62)
	_stone_cliff_mat.set_shader_parameter("rune_intensity", 0.0)
	_stone_cliff_mat.set_shader_parameter("block_scale", 0.45)
	_stone_cliff_mat.set_shader_parameter("mortar_strength", 0.25)

	# 2. Dedicated Japanese Wood, Vermilion Lacquer, Shoji, Kawara Roof & Shikkui Plaster Shaders
	_cedar_dark_mat = _make_wood_shoji_mat(0, Color("#422a1d"), Color("#24160e"), Color.BLACK, 0.0, 1.15, 0.36, 0.08)
	_cedar_warm_mat = _make_wood_shoji_mat(0, Color("#73492c"), Color("#452917"), Color.BLACK, 0.0, 1.25, 0.25, 0.05)
	_vermilion_mat = _make_wood_shoji_mat(4, Color("#c93026"), Color("#7d1812"), Color.BLACK, 0.0, 1.10, 0.24, 0.06)
	_shoji_warm_mat = _make_wood_shoji_mat(1, Color("#fff0cc"), Color("#301e14"), Color("#ffbe5c"), 0.74, 1.0, 0.15, 0.0)
	_shoji_amber_mat = _make_wood_shoji_mat(1, Color("#ffe8b8"), Color("#291910"), Color("#ff9f40"), 0.88, 1.2, 0.15, 0.0)
	_kawara_roof_mat = _make_wood_shoji_mat(2, Color("#3a4454"), Color("#1f2633"), Color.BLACK, 0.0, 1.15, 0.32, 0.22)
	_kawara_shrine_mat = _make_wood_shoji_mat(2, Color("#2f3e4a"), Color("#1a232b"), Color.BLACK, 0.0, 1.25, 0.26, 0.28)
	_shikkui_plaster_mat = _make_wood_shoji_mat(3, Color("#ede4d3"), Color("#362318"), Color.BLACK, 0.0, 0.95, 0.30, 0.05)

	# 3. Shimmering Turquoise Water Shaders
	_canal_water_mat = ShaderMaterial.new()
	_canal_water_mat.shader = WATER_SHADER
	_canal_water_mat.set_shader_parameter("shallow_color", Color(0.11, 0.68, 0.68, 0.90))
	_canal_water_mat.set_shader_parameter("deep_color", Color(0.04, 0.34, 0.50, 0.96))
	_canal_water_mat.set_shader_parameter("flow_dir", Vector2(0.05, 0.42))
	_canal_water_mat.set_shader_parameter("ripple_scale", 2.2)
	_canal_water_mat.set_shader_parameter("foam_edge_width", 0.11)
	_canal_water_mat.set_shader_parameter("mirror_clarity", 0.82)

	_waterfall_mat = ShaderMaterial.new()
	_waterfall_mat.shader = WATER_SHADER
	_waterfall_mat.set_shader_parameter("shallow_color", Color(0.28, 0.82, 0.88, 0.90))
	_waterfall_mat.set_shader_parameter("deep_color", Color(0.09, 0.52, 0.68, 0.95))
	_waterfall_mat.set_shader_parameter("is_waterfall", 1.0)
	_waterfall_mat.set_shader_parameter("ripple_scale", 1.8)
	_waterfall_mat.set_shader_parameter("foam_edge_width", 0.14)

	_pond_water_mat = ShaderMaterial.new()
	_pond_water_mat.shader = WATER_SHADER
	_pond_water_mat.set_shader_parameter("shallow_color", Color(0.08, 0.56, 0.62, 0.94))
	_pond_water_mat.set_shader_parameter("deep_color", Color(0.03, 0.24, 0.42, 0.98))
	_pond_water_mat.set_shader_parameter("sky_reflect_tint", Color(0.60, 0.84, 0.92, 1.0))
	_pond_water_mat.set_shader_parameter("flow_dir", Vector2(0.05, 0.03))
	_pond_water_mat.set_shader_parameter("ripple_scale", 1.35)
	_pond_water_mat.set_shader_parameter("ripple_strength", 0.06)
	_pond_water_mat.set_shader_parameter("foam_edge_width", 0.065)
	_pond_water_mat.set_shader_parameter("mirror_clarity", 0.72)

	# 4. Sunlit Billowing Sea of Clouds Shader Layers
	_cloud_sea_top_mat = _make_cloud_sea_mat(Color("#fff7ea"), Color("#f7d6be"), Color("#9cb2d4"), 0.16, 0.044, 1.8, 0.92, 0.12)
	_cloud_sea_mid_mat = _make_cloud_sea_mat(Color("#ffe9d6"), Color("#ebc3ad"), Color("#8299bf"), 0.10, 0.034, 2.2, 0.96, 0.10)
	_cloud_sea_deep_mat = _make_cloud_sea_mat(Color("#f2d8c7"), Color("#cca89c"), Color("#6b82ad"), 0.06, 0.024, 2.5, 0.98, 0.08)

	# 5. Gnarled Dark Sakura Bark Material (NoiseTexture2D + Normal Map)
	var bark_noise := FastNoiseLite.new()
	bark_noise.seed = 8191
	bark_noise.frequency = 0.095
	bark_noise.fractal_octaves = 4
	var bark_grad := Gradient.new()
	bark_grad.colors = PackedColorArray([Color("#291c18"), Color("#3e2a23"), Color("#543a30")])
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
	_bark_mat.normal_scale = 0.85
	_bark_mat.uv1_triplanar = true
	_bark_mat.uv1_scale = Vector3(0.45, 0.22, 0.45)
	_bark_mat.roughness = 0.92
	_bark_mat.metallic = 0.0

	# 6. Accent Metal, Brass & Warm Paper Lantern Materials
	_gold_brass_mat = StandardMaterial3D.new()
	_gold_brass_mat.albedo_color = Color("#d9a946")
	_gold_brass_mat.roughness = 0.28
	_gold_brass_mat.metallic = 0.78

	_gold_ring_mat = StandardMaterial3D.new()
	_gold_ring_mat.albedo_color = Color("#d9ab42")
	_gold_ring_mat.emission_enabled = true
	_gold_ring_mat.emission = Color("#f0ba42")
	_gold_ring_mat.emission_energy_multiplier = 0.55
	_gold_ring_mat.roughness = 0.26
	_gold_ring_mat.metallic = 0.68

	_dark_iron_mat = StandardMaterial3D.new()
	_dark_iron_mat.albedo_color = Color("#242228")
	_dark_iron_mat.roughness = 0.46
	_dark_iron_mat.metallic = 0.65

	_sap_gold_mat = _make_emissive_mat(Color("#f7d674"), Color("#f0b83c"), 1.05)
	_lantern_red_mat = _make_emissive_mat(Color("#e8543d"), Color("#ff6e3b"), 1.15)
	_lantern_cream_mat = _make_emissive_mat(Color("#ffebc2"), Color("#ffbe5c"), 1.05)
	_lantern_stone_glow_mat = _make_emissive_mat(Color("#ffe49e"), Color("#f5b849"), 1.02)

	_crystal_orb_mat = StandardMaterial3D.new()
	_crystal_orb_mat.albedo_color = Color("#28bfb8")
	_crystal_orb_mat.emission_enabled = true
	_crystal_orb_mat.emission = Color("#3ee8dc")
	_crystal_orb_mat.emission_energy_multiplier = 0.92
	_crystal_orb_mat.roughness = 0.14
	_crystal_orb_mat.metallic = 0.28

	# 7. Painterly Alpha-Cutout Sakura, Maple, Pine & Wisteria Foliage Card Materials (ZERO sphere trees!)
	_sakura_card_mats.clear()
	for i in range(3):
		var sm := _make_painted_foliage_card_mat("sakura_cluster_%d.png" % i, Color("#ffe5d4"), 0.085, 0.62, 0.06)
		_sakura_card_mats.append(sm)

	_maple_card_mats.clear()
	for i in range(2):
		var mm := _make_painted_foliage_card_mat("maple_cluster_%d.png" % i, Color("#ffd199"), 0.075, 0.52, 0.05)
		_maple_card_mats.append(mm)

	_pine_card_mat = _make_painted_foliage_card_mat("pine_bough_0.png", Color("#d9e8a8"), 0.055, 0.35, 0.02)

	_wisteria_mats.clear()
	for i in range(2):
		var wm := _make_painted_foliage_card_mat("wisteria_garland_%d.png" % i, Color("#fff0c4"), 0.11, 0.68, 0.10)
		_wisteria_mats.append(wm)

	# 8. Sunlit Anime Cloud Bank Card Materials
	_cloud_bank_mats.clear()
	for i in range(3):
		var cm := StandardMaterial3D.new()
		cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cm.cull_mode = BaseMaterial3D.CULL_DISABLED
		cm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		cm.albedo_texture = PixelArtFactory.get_cloudhaven_texture("cloud_bank_%d.png" % i)
		cm.albedo_color = Color(1.0, 0.97, 0.94, 0.92)
		_cloud_bank_mats.append(cm)

	# 9. Cloth Noren Shop Curtains & Glowing Ofuda Talismans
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

	_ofuda_mat = StandardMaterial3D.new()
	_ofuda_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_ofuda_mat.alpha_scissor_threshold = 0.45
	_ofuda_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ofuda_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_ofuda_mat.albedo_texture = PixelArtFactory.get_cloudhaven_texture("ofuda_talisman.png")
	_ofuda_mat.emission_enabled = true
	_ofuda_mat.emission = Color("#ffe5a3")
	_ofuda_mat.emission_energy_multiplier = 0.55
	_ofuda_mat.roughness = 0.72

	# 10. Ground Mossy Grass & Blossom Tuft Cards
	_tuft_mats.clear()
	var tuft_palettes := [
		[Color("#1e522d"), Color("#56ab52"), Color("#f2dc7e"), 0.28],
		[Color("#24572d"), Color("#68b85c"), Color("#ffb5ce"), 0.55],
		[Color("#2b4f2b"), Color("#78b556"), Color("#ffe085"), 0.42],
		[Color("#1b4d42"), Color("#45ba9c"), Color("#ffc4d8"), 0.45],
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
	mode: int,
	p_col: Color,
	s_col: Color,
	glow_col: Color,
	glow_energy: float,
	pat_scale: float,
	weath: float,
	moss: float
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
	sun_c: Color,
	peach_c: Color,
	shad_c: Color,
	speed: float,
	scale_f: float,
	billow_h: float,
	opac: float,
	edge_s: float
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
	tex_name: String,
	rim_tint: Color,
	sway: float,
	trans: float,
	warm_emit: float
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
# PART 1 & 2: CONTINUOUS STONE SKY-TERRACE PROMENADE & BALUSTRADES
# ==============================================================================
func _build_corridor_bounds_and_promenade() -> void:
	# Standard Sector Zero 2.5D playable corridor depth bounds (Z: -2.02..+1.25, X: -15..+185)
	var bounds := StaticBody3D.new()
	bounds.name = "DepthBounds"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	_world_root.add_child(bounds)
	_add_collider_box(bounds, Vector3(204.0, 26.0, 0.4), Vector3(85.0, 5.0, -2.02))
	_add_collider_box(bounds, Vector3(204.0, 26.0, 0.4), Vector3(85.0, 5.0, 1.25))
	_add_collider_box(bounds, Vector3(1.2, 26.0, 6.0), Vector3(WORLD_MIN_X - 0.6, 5.0, -0.4))
	_add_collider_box(bounds, Vector3(1.2, 26.0, 6.0), Vector3(WORLD_MAX_X + 0.6, 5.0, -0.4))

	# Carved Granite Sky-Terrace Promenade Slabs cleanly split around the Cloud-Fed Canal (X = +17.5..+26.5)
	# Segment West: X = -26.0..+17.5 (width 43.5, center -4.25), Z = -2.45..+3.85 (depth 6.3)
	_create_solid_block("SkyPromenadeWest", Vector3(43.5, 1.2, 6.3), Vector3(-4.25, -0.6, 0.70), _stone_promenade_mat)
	# Segment East: X = +26.5..+196.0 (width 169.5, center +111.25), Z = -2.45..+3.85 (depth 6.3)
	_create_solid_block("SkyPromenadeEast", Vector3(169.5, 1.2, 6.3), Vector3(111.25, -0.6, 0.70), _stone_promenade_mat)
	# Sunken stone canal bed beneath the arched vermilion Taikobashi drum bridge
	_create_solid_block("CanalRiverbed", Vector3(12.0, 0.8, 28.0), Vector3(22.0, -1.0, -6.0), _stone_cliff_mat)

	# Heavy carved Japanese Ishigaki masonry retaining walls dropping below the sky-terrace into the clouds!
	_create_visual_box("TerraceRetainingWest", Vector3(43.5, 5.8, 6.6), Vector3(-4.25, -4.1, 0.70), _stone_wall_mat, _backdrop_root)
	_create_visual_box("TerraceRetainingEast", Vector3(172.0, 5.8, 6.6), Vector3(112.5, -4.1, 0.70), _stone_wall_mat, _backdrop_root)
	# Stone cornice molding trim along the south cliff face (Z = +3.92)
	_create_visual_box("SouthCorniceWest", Vector3(43.5, 0.34, 0.42), Vector3(-4.25, -0.17, 3.92), _stone_shrine_mat)
	_create_visual_box("SouthCorniceEast", Vector3(170.0, 0.34, 0.42), Vector3(111.5, -0.17, 3.92), _stone_shrine_mat)

	# Raised cedar boardwalk & stone shopfront terrace behind the playable lane for Sub-Zones 1 & 2 (Z = -2.45..-15.5)
	_create_visual_box("TownTerraceWest", Vector3(43.5, 1.4, 13.5), Vector3(-4.25, -0.65, -9.2), _stone_wall_mat, _backdrop_root)
	_create_visual_box("TownTerraceMid", Vector3(79.5, 1.4, 13.5), Vector3(66.25, -0.65, -9.2), _stone_wall_mat, _backdrop_root)
	_create_visual_box("TownVerandaWest", Vector3(42.0, 0.10, 1.65), Vector3(-4.0, 0.03, -3.15), _cedar_warm_mat)
	_create_visual_box("TownVerandaMid", Vector3(77.5, 0.10, 1.65), Vector3(65.5, 0.03, -3.15), _cedar_warm_mat)
	# Eastern shrine cliff plateau behind Sub-Zone 4 (X = +152..+214, Z = -2.45..-22.0)
	_create_visual_box("ShrineTerraceEast", Vector3(62.0, 1.4, 19.5), Vector3(183.0, -0.65, -12.2), _stone_wall_mat, _backdrop_root)
	# Far bank behind Spirit Pond (X = +100..+156, Z = -18.5..-28.0)
	_create_visual_box("SpiritPondFarTerrace", Vector3(56.0, 1.4, 10.0), Vector3(128.0, -0.58, -23.5), _stone_cliff_mat, _backdrop_root)

	# Central inlaid carved flagstone runner tiles along the playable promenade (skipping drum bridge X=16..28)
	var fx := -13.0
	var fidx := 0
	while fx <= 182.0:
		if fx < 16.0 or fx > 28.0:
			var tile := _create_visual_box(
				"PromenadeFlagstone_%d" % fidx,
				Vector3(2.15, 0.04, 1.68),
				Vector3(fx, 0.015, -0.35),
				_stone_shrine_mat if (fidx % 4 == 0) else _stone_promenade_mat
			)
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx += 2.35
		fidx += 1

	# Low Carved Stone & Vermilion Wooden Balustrades framing the Sky-Edge (Z = +3.62) — low enough never to block Player3D!
	_build_sky_balustrade_run(-18.0, 16.5, 3.62, true)
	_build_sky_balustrade_run(27.5, 185.0, 3.62, true)

	# Back-edge low vermilion balustrade along open water/overlook stretches (Z = -2.36)
	_build_sky_balustrade_run(-18.0, -9.2, -2.36, false)
	_build_sky_balustrade_run(14.0, 16.6, -2.36, false)
	_build_sky_balustrade_run(27.4, 30.2, -2.36, false)
	_build_sky_balustrade_run(104.5, 152.5, -2.36, false)
	_build_sky_balustrade_run(155.5, 162.5, -2.36, false)


func _build_sky_balustrade_run(x_start: float, x_end: float, z_pos: float, is_foreground: bool) -> void:
	var length := x_end - x_start
	if length < 1.2:
		return
	var cx := (x_start + x_end) * 0.5
	var rail_h := 0.54 if is_foreground else 0.78
	var curb_h := 0.22 if is_foreground else 0.24

	# Carved stone coping curb
	var curb := _create_visual_box("BalCurb_%d_%d" % [int(x_start), int(z_pos * 10)], Vector3(length, curb_h, 0.28), Vector3(cx, curb_h * 0.5, z_pos), _stone_wall_mat)
	curb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Vermilion lacquered top & mid rails
	var top_rail := _create_visual_box("BalTop_%d_%d" % [int(x_start), int(z_pos * 10)], Vector3(length, 0.08, 0.12), Vector3(cx, rail_h, z_pos), _vermilion_mat)
	top_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mid_rail := _create_visual_box("BalMid_%d_%d" % [int(x_start), int(z_pos * 10)], Vector3(length, 0.055, 0.08), Vector3(cx, curb_h + (rail_h - curb_h) * 0.48, z_pos), _cedar_dark_mat)
	mid_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Regular posts with ornate brass Giboshi finial caps
	var step := 4.0 if is_foreground else 3.4
	var px := x_start
	var pidx := 0
	while px <= x_end + 0.05:
		var post := _create_visual_box("BalPost_%d_%d_%d" % [int(x_start), int(z_pos * 10), pidx], Vector3(0.14, rail_h + 0.06, 0.14), Vector3(minf(px, x_end), (rail_h + 0.06) * 0.5, z_pos), _vermilion_mat)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if pidx % 2 == 0:
			var gib := _create_tapered_cyl("BalGiboshi_%d_%d" % [int(px), pidx], 0.03, 0.085, 0.14, Vector3(minf(px, x_end), rail_h + 0.12, z_pos), Vector3.ZERO, _gold_brass_mat)
			gib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		px += step
		pidx += 1


# ==============================================================================
# PART 3: SEA OF SUNLIT CLOUDS & LAYERS 3-4 PARALLAX SKY-CITY HORIZON
# ==============================================================================
func _build_cloud_sea_and_sky_horizon() -> void:
	## Continuous multi-layer Sea of Clouds below & behind Cloudhaven Sanctuary
	## (X = -90..+320, Y = -3.2..-14.0) plus distant misty mountain peaks,
	## floating sky-islands, distant 5-tier pagodas, suspension sky-bridges,
	## and gently drifting sky-lanterns & horizon birds!

	# 1. Three expansive animated Sea of Clouds layers spanning X = -90..+320 (width 410m!)
	var sea_layers := [
		["CloudSeaTop", Vector2(420.0, 125.0), Vector3(115.0, -3.5, -42.0), _cloud_sea_top_mat],
		["CloudSeaMid", Vector2(440.0, 145.0), Vector3(115.0, -6.9, -46.0), _cloud_sea_mid_mat],
		["CloudSeaDeep", Vector2(460.0, 170.0), Vector3(115.0, -11.4, -50.0), _cloud_sea_deep_mat],
	]
	for sl in sea_layers:
		var mi := MeshInstance3D.new()
		mi.name = str(sl[0])
		var pm := PlaneMesh.new()
		pm.size = sl[1] as Vector2
		pm.subdivide_width = 48
		pm.subdivide_depth = 18
		mi.mesh = pm
		mi.material_override = sl[3] as Material
		mi.position = sl[2] as Vector3
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_root.add_child(mi)

	# 2. Painterly Cumulus Cloud Bank Cards rising gently along the terrace cliffs & horizon
	var cloud_specs := [
		# Foreground/under-terrace billowing cloud puffs (south drop-off Z = +5.6..+8.5, Y = -3.8..-2.2)
		[-20.0, -2.8, 6.2, 18.0, 8.2, 0.35],
		[8.0, -3.1, 6.5, 22.0, 9.0, 0.28],
		[38.0, -2.9, 6.0, 20.0, 8.5, 0.32],
		[72.0, -3.2, 6.4, 24.0, 9.2, 0.25],
		[108.0, -2.8, 6.2, 22.0, 8.6, 0.30],
		[146.0, -3.1, 6.5, 24.0, 9.4, 0.26],
		[182.0, -2.7, 6.0, 26.0, 9.8, 0.30],
		[212.0, -2.5, 5.5, 24.0, 10.5, 0.22],
		# Mid-horizon towering sunlit cumulus banks (Z = -26..-48, Y = -2.0..+10.5)
		[-55.0, 1.5, -34.0, 36.0, 17.0, 0.22],
		[-16.0, 2.2, -32.0, 34.0, 16.5, 0.24],
		[24.0, 3.0, -36.0, 38.0, 18.0, 0.20],
		[66.0, 3.8, -42.0, 42.0, 19.5, 0.18],
		[114.0, 2.6, -34.0, 36.0, 17.0, 0.22],
		[158.0, 3.2, -38.0, 38.0, 18.5, 0.20],
		[206.0, 4.2, -34.0, 40.0, 19.5, 0.18],
		[252.0, 5.0, -40.0, 44.0, 21.0, 0.16],
		# High golden-hour sky clouds (Z = -58..-74, Y = +9.0..+15.5)
		[-40.0, 11.5, -62.0, 54.0, 22.0, 0.14],
		[22.0, 12.8, -66.0, 58.0, 24.0, 0.12],
		[92.0, 13.2, -68.0, 62.0, 25.0, 0.13],
		[162.0, 12.4, -64.0, 56.0, 23.0, 0.14],
		[234.0, 13.8, -68.0, 64.0, 26.0, 0.12],
	]
	for ci in range(cloud_specs.size()):
		var cs: Array = cloud_specs[ci]
		var q := MeshInstance3D.new()
		q.name = "CumulusCloudCard_%d" % ci
		var qm := QuadMesh.new()
		qm.size = Vector2(float(cs[3]), float(cs[4]))
		q.mesh = qm
		q.material_override = _cloud_bank_mats[ci % _cloud_bank_mats.size()]
		q.position = Vector3(float(cs[0]), float(cs[1]), float(cs[2]))
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_root.add_child(q)
		_drifting_clouds.append({
			"node": q,
			"base_x": float(cs[0]),
			"base_y": float(cs[1]),
			"speed": float(cs[5]),
			"phase": float(ci) * 0.85
		})

	# 3. Layered Misty Distant Japanese Mountain Peaks (faceted triangular PrismMesh peaks — zero blob spheres!)
	var peak_near_mat := StandardMaterial3D.new()
	peak_near_mat.albedo_color = Color("#5d6e82")
	peak_near_mat.roughness = 0.96
	var peak_far_mat := StandardMaterial3D.new()
	peak_far_mat.albedo_color = Color("#8792a6")
	peak_far_mat.roughness = 0.98
	var peak_sun_mat := StandardMaterial3D.new()
	peak_sun_mat.albedo_color = Color("#b5a6ab")
	peak_sun_mat.roughness = 0.98

	var mountain_specs := [
		[-52.0, 14.0, -56.0, 48.0, 26.0, 18.0, peak_far_mat],
		[-4.0, 11.5, -52.0, 42.0, 22.0, 16.0, peak_near_mat],
		[44.0, 15.5, -62.0, 56.0, 30.0, 20.0, peak_sun_mat],
		[102.0, 12.0, -55.0, 46.0, 24.0, 16.0, peak_near_mat],
		[154.0, 16.5, -64.0, 58.0, 32.0, 22.0, peak_sun_mat],
		[212.0, 17.5, -52.0, 54.0, 34.0, 20.0, peak_near_mat],
		[264.0, 16.0, -60.0, 56.0, 32.0, 20.0, peak_far_mat],
	]
	for mi_idx in range(mountain_specs.size()):
		var ms: Array = mountain_specs[mi_idx]
		var pm_node := MeshInstance3D.new()
		pm_node.name = "DistantPeak_%d" % mi_idx
		var prism := PrismMesh.new()
		prism.left_to_right = 0.42 + float(mi_idx % 3) * 0.12
		prism.size = Vector3(float(ms[3]), float(ms[4]), float(ms[5]))
		pm_node.mesh = prism
		pm_node.material_override = ms[6] as Material
		pm_node.position = Vector3(float(ms[0]), float(ms[1]) - float(ms[4]) * 0.25, float(ms[2]))
		pm_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_root.add_child(pm_node)

	# 4. Distant Floating Sky-Islands with Silhouetted Japanese Pagodas & Suspension Sky-Bridges (Z = -34..-58)
	var island_specs := [
		[-12.0, 3.8, -38.0, 11.5, 4, true],
		[38.0, 6.2, -46.0, 14.0, 5, true],
		[102.0, 4.5, -42.0, 12.5, 4, true],
		[152.0, 6.8, -48.0, 14.5, 5, true],
		[216.0, 5.2, -36.0, 15.0, 5, false],
	]
	for ii in range(island_specs.size()):
		var isp: Array = island_specs[ii]
		_spawn_distant_floating_island(ii, Vector3(float(isp[0]), float(isp[1]), float(isp[2])), float(isp[3]), int(isp[4]), bool(isp[5]))

	# Sweeping distant vermilion suspension sky-bridges connecting floating islands
	_spawn_distant_sky_bridge(Vector3(-12.0, 4.6, -38.0), Vector3(38.0, 7.0, -46.0))
	_spawn_distant_sky_bridge(Vector3(102.0, 5.3, -42.0), Vector3(152.0, 7.6, -48.0))

	# 5. Tiny Glowing Distant Sky-Lanterns & Soaring Horizon Birds
	var bird_mat := StandardMaterial3D.new()
	bird_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bird_mat.albedo_color = Color("#2e2938")
	for bi in range(10):
		var b_pivot := Node3D.new()
		b_pivot.name = "HorizonBird_%d" % bi
		var bpos := Vector3(-20.0 + float(bi) * 24.0, 8.5 + float(bi % 4) * 2.2, -26.0 - float(bi % 3) * 8.0)
		b_pivot.position = bpos
		_backdrop_root.add_child(b_pivot)
		for side in [-1.0, 1.0]:
			var wing := _create_visual_box("W", Vector3(0.45, 0.04, 0.14), Vector3(side * 0.22, 0.0, 0.0), bird_mat, b_pivot)
			wing.rotation_degrees.z = -side * 18.0
			wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sky_birds.append({"node": b_pivot, "base": bpos, "speed": 1.4 + float(bi % 3) * 0.45, "phase": float(bi) * 1.1})

	for sli in range(16):
		var sl_pos := Vector3(-15.0 + float(sli) * 14.5, 4.0 + float(sli % 5) * 2.4, -22.0 - float((sli * 3) % 7) * 4.5)
		var lbox := _create_visual_box("SkyLantern_%d" % sli, Vector3(0.28, 0.40, 0.28), sl_pos, _lantern_cream_mat, _vfx_root)
		lbox.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_sky_lanterns.append({"node": lbox, "base": sl_pos, "phase": float(sli) * 0.9})


func _spawn_distant_floating_island(idx: int, pos: Vector3, width: float, pagoda_tiers: int, has_fall: bool) -> void:
	var isl := Node3D.new()
	isl.name = "FloatingSkyIsland_%d" % idx
	isl.position = pos
	_backdrop_root.add_child(isl)

	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color("#5f6675")
	rock_mat.roughness = 0.92
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = Color("#567063")
	cap_mat.roughness = 0.90

	# Inverted tapered rocky island underside (sharp faceted cone/cylinder, zero spheres!)
	var under := _create_tapered_cyl("IslandUnder", width * 0.52, width * 0.10, width * 0.72, Vector3(0.0, -width * 0.36, 0.0), Vector3.ZERO, rock_mat, isl)
	under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top_deck := _create_tapered_cyl("IslandTop", width * 0.46, width * 0.54, 1.35, Vector3(0.0, 0.55, 0.0), Vector3.ZERO, cap_mat, isl)
	top_deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Distant Multi-Tiered Japanese Pagoda Silhouette crowning the island!
	var pag_wall := StandardMaterial3D.new()
	pag_wall.albedo_color = Color("#945552")
	pag_wall.roughness = 0.85
	var pag_roof := StandardMaterial3D.new()
	pag_roof.albedo_color = Color("#3a4257")
	pag_roof.roughness = 0.82

	var cur_y := 1.25
	for ti in range(pagoda_tiers):
		var s := 1.0 - float(ti) * 0.14
		var bw := 3.6 * s
		var bh := 1.85 * s
		var body := _create_visual_box("FarPagBody_%d" % ti, Vector3(bw, bh, bw * 0.8), Vector3(0.0, cur_y + bh * 0.5, 0.0), pag_wall, isl)
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var glow_win := _create_visual_box("FarPagWin_%d" % ti, Vector3(bw * 0.55, bh * 0.42, 0.12), Vector3(0.0, cur_y + bh * 0.5, bw * 0.41), _lantern_cream_mat, isl)
		glow_win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var roof := _create_visual_box("FarPagRoof_%d" % ti, Vector3(bw * 1.62, 0.44, bw * 1.28), Vector3(0.0, cur_y + bh + 0.18, 0.0), pag_roof, isl)
		roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cur_y += bh + 0.36

	# Golden pagoda spire
	var spire := _create_tapered_cyl("FarPagSpire", 0.06, 0.22, 3.2, Vector3(0.0, cur_y + 1.5, 0.0), Vector3.ZERO, _gold_brass_mat, isl)
	spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Flanking painted sakura silhouettes on the floating island
	for side in [-1.0, 1.0]:
		var card := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(5.2, 3.9)
		card.mesh = qm
		card.material_override = _sakura_card_mats[idx % _sakura_card_mats.size()]
		card.position = Vector3(side * width * 0.34, 2.9, 0.6)
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		isl.add_child(card)

	# Delicate distant cloud-waterfall ribbon spilling off the island into the clouds
	if has_fall:
		var fall := MeshInstance3D.new()
		var fq := QuadMesh.new()
		fq.size = Vector2(1.4, 12.5)
		fall.mesh = fq
		fall.material_override = _waterfall_mat
		fall.position = Vector3(width * 0.22, -5.8, 0.9)
		fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		isl.add_child(fall)


func _spawn_distant_sky_bridge(p_a: Vector3, p_b: Vector3) -> void:
	var segs := 12
	var bridge_mat := StandardMaterial3D.new()
	bridge_mat.albedo_color = Color("#a84e48")
	bridge_mat.roughness = 0.85
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var tm := (t0 + t1) * 0.5
		var sag := sin(tm * PI) * 2.8
		var pos := p_a.lerp(p_b, tm) - Vector3(0.0, sag, 0.0)
		var p0 := p_a.lerp(p_b, t0) - Vector3(0.0, sin(t0 * PI) * 2.8, 0.0)
		var p1 := p_a.lerp(p_b, t1) - Vector3(0.0, sin(t1 * PI) * 2.8, 0.0)
		var seg := _create_visual_box("SkyBridgeSeg_%d" % i, Vector3(p0.distance_to(p1) + 0.15, 0.32, 0.45), pos, bridge_mat, _backdrop_root)
		seg.look_at(p1, Vector3.UP)
		seg.rotate_object_local(Vector3.UP, PI * 0.5)
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ==============================================================================
# SUB-ZONE 1 (X = -15..+45): VERMILION TORII SKY-GATE & MACHIYA LANTERN PROMENADE
# ==============================================================================
func _build_subzone_1_torii_gate_and_machiya_promenade() -> void:
	# 1. Grand Vermilion Torii Arrival Gate beside the Outskirts Return Portal (X = -6.0)
	_spawn_return_torii_gate(Vector3(-6.0, 0.0, -2.55))

	# Interactive return portal trigger at X = -6.0 (exact existing zone hook!)
	_spawn_prop(InteractableProp.PropKind.SANCTUARY_PORTAL, Vector3(-6.0, 0.0, -0.75), {
		"title": "RETURN TO GOLDEN-HOUR OUTSKIRTS",
		"target_zone_id": "outskirts_sanctuary_gate"
	})

	# West entrance shrine retaining wall & framing sakura grove (X = -16..-22, zero abrupt left cut-off!)
	_create_visual_box("WestEntryWall", Vector3(3.6, 5.2, 8.5), Vector3(-18.5, 2.2, -3.5), _stone_wall_mat, _backdrop_root)
	_spawn_torii_gate("WestEdgeTorii", Vector3(-16.2, 0.0, -0.8), 3.4, 4.4, true, 90.0)
	_spawn_sakura_or_maple_tree("WestEdgeSakuraA", Vector3(-17.8, 0.0, -4.5), 6.2, "sakura")
	_spawn_sakura_or_maple_tree("WestEdgeMapleB", Vector3(-12.2, 0.0, -4.8), 5.6, "maple")

	# 2. Dense Row of 2-Story Traditional Japanese Machiya Townhouses (Z = -4.2..-5.4)
	_spawn_machiya_townhouse("Machiya_Wagashi", Vector3(1.2, 0.0, -4.6), 7.4, 2, "tea", true)
	_spawn_machiya_townhouse("Machiya_LanternShop", Vector3(10.0, 0.0, -4.5), 7.8, 2, "ramen", false)
	_spawn_machiya_townhouse("Machiya_CanalInn", Vector3(33.2, 0.0, -4.6), 7.8, 2, "masks", true)
	_spawn_machiya_townhouse("Machiya_ChimeHouse", Vector3(41.8, 0.0, -4.5), 7.2, 2, "tea", false)

	# 3. Overhead Festooned Warm Chochin Paper Lantern Strings arching between Machiya eaves!
	_spawn_chochin_lantern_string(Vector3(-3.2, 4.9, -2.85), Vector3(14.5, 4.9, -2.85), 7, 0.55)
	_spawn_chochin_lantern_string(Vector3(29.0, 4.9, -2.85), Vector3(45.5, 4.9, -2.85), 7, 0.55)

	# 4. Carved Stone Toro Garden Lanterns & Traditional Wooden Notice Board (Kousatsuba)
	for lx in [-1.8, 6.2, 14.2, 29.8, 38.2, 45.2]:
		_spawn_toro_lantern(Vector3(lx, 0.0, -2.42))
	_spawn_wooden_notice_board(Vector3(-1.2, 0.0, -3.15))

	# 5. Painterly Layered Sakura & Crimson Maple Trees (ZERO plastic sphere blobs!)
	_spawn_sakura_or_maple_tree("SZ1_Sakura_0", Vector3(-2.5, 0.0, -6.8), 6.8, "sakura")
	_spawn_sakura_or_maple_tree("SZ1_Sakura_1", Vector3(15.0, 0.0, -3.9), 5.6, "sakura")
	_spawn_sakura_or_maple_tree("SZ1_Maple_2", Vector3(15.2, 0.0, -8.5), 6.8, "maple")
	_spawn_sakura_or_maple_tree("SZ1_Sakura_3", Vector3(29.2, 0.0, -4.0), 5.8, "sakura")
	_spawn_sakura_or_maple_tree("SZ1_Maple_4", Vector3(37.6, 0.0, -7.8), 6.6, "maple")

	# 6. Shimmering Turquoise Cloud-Fed Canal flowing under the Vermilion Drum Bridge (X = +17..+27)
	var canal := MeshInstance3D.new()
	canal.name = "CloudFedCanalWater"
	var cplane := PlaneMesh.new()
	cplane.size = Vector2(9.6, 26.0)
	cplane.subdivide_width = 12
	cplane.subdivide_depth = 20
	canal.mesh = cplane
	canal.material_override = _canal_water_mat
	canal.position = Vector3(22.0, -0.36, -6.2)
	canal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_root.add_child(canal)

	# Cascading turquoise canal waterfall spilling cleanly off the south terrace stone lip into the Sea of Clouds!
	var canal_spill := MeshInstance3D.new()
	canal_spill.name = "CanalCloudWaterfall"
	var sq := QuadMesh.new()
	sq.size = Vector2(9.2, 5.8)
	canal_spill.mesh = sq
	canal_spill.material_override = _waterfall_mat
	canal_spill.position = Vector3(22.0, -3.15, 3.82)
	canal_spill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_root.add_child(canal_spill)

	# Carved granite canal quay walls framing the channel all the way to the south lip
	_create_visual_box("CanalQuayWest", Vector3(1.1, 2.2, 23.0), Vector3(17.1, -0.82, -7.0), _stone_wall_mat)
	_create_visual_box("CanalQuayEast", Vector3(1.1, 2.2, 23.0), Vector3(26.9, -0.82, -7.0), _stone_wall_mat)

	# 7. Arched Vermilion Taikobashi Wooden Drum Bridge (X = +16.5..+27.5, smooth walkable!)
	_build_vermilion_drum_bridge(22.0)

	# Traveler Loot Chest preserved cleanly near canal landing
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(34.5, 0.0, -1.35), {
		"title": "Sky-Merchant Lacquer Chest", "scrap": 18, "credits": 75, "stims": 1
	})

	# Ground moss & blossom grass tufts tucked neatly along stone edges (Z <= -2.45)
	for wi in range(14):
		var wx := -12.0 + float(wi) * 4.0
		if wx > 15.5 and wx < 28.5:
			continue
		_spawn_wildflower_tuft(Vector3(wx, 0.0, -2.55 - float(wi % 2) * 0.45), wi)


func _build_vermilion_drum_bridge(center_x: float) -> void:
	var bridge := Node3D.new()
	bridge.name = "VermilionTaikobashiBridge"
	bridge.position = Vector3(center_x, 0.0, -0.35)
	_world_root.add_child(bridge)

	# Stone abutments & vermilion corner newel posts with brass Giboshi + warm hanging chochin
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		_create_visual_box("BridgeAbut_%d" % int(side), Vector3(1.5, 0.82, 4.1), Vector3(side * 5.25, -0.18, 0.0), _stone_wall_mat, bridge)
		_create_visual_box("BridgePost_%d" % int(side), Vector3(0.36, 1.48, 0.36), Vector3(side * 4.88, 0.74, -1.96), _vermilion_mat, bridge)
		_create_tapered_cyl("BridgeGiboshi_%d" % int(side), 0.06, 0.16, 0.28, Vector3(side * 4.88, 1.62, -1.96), Vector3.ZERO, _gold_brass_mat, bridge)
		_create_visual_box("BridgeLantern_%d" % int(side), Vector3(0.28, 0.36, 0.28), Vector3(side * 4.88, 1.24, -1.58), _lantern_cream_mat, bridge)

	# 5 smooth walkable arched deck segments with solid colliders (crest Y = +0.52)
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

		# Curved vermilion arch girders beneath deck
		_create_visual_box("ArchGirderBack_%d" % si, Vector3(sw + 0.14, 0.34, 0.26), Vector3(0.0, -0.22, -1.78), _vermilion_mat, seg_body)
		_create_visual_box("ArchGirderFront_%d" % si, Vector3(sw + 0.14, 0.34, 0.26), Vector3(0.0, -0.22, 1.78), _vermilion_mat, seg_body)

		# Back ornate vermilion Taikobashi handrail (Z = -1.96, unobstructed lane!)
		_create_visual_box("TopRail_%d" % si, Vector3(sw + 0.16, 0.12, 0.14), Vector3(0.0, 1.02, -1.96), _vermilion_mat, seg_body)
		_create_visual_box("MidRail_%d" % si, Vector3(sw + 0.14, 0.07, 0.09), Vector3(0.0, 0.56, -1.96), _vermilion_mat, seg_body)
		_create_visual_box("RailPost_%d" % si, Vector3(0.13, 1.04, 0.13), Vector3(-sw * 0.44, 0.52, -1.96), _vermilion_mat, seg_body)
		if si == 2:
			_create_tapered_cyl("CrestGiboshi", 0.04, 0.11, 0.20, Vector3(0.0, 1.18, -1.96), Vector3.ZERO, _gold_brass_mat, seg_body)


# ==============================================================================
# SUB-ZONE 2 (X = +45..+105): CLOUD-MARKET ALLEY & SKY-BATHHOUSE / TEAHOUSE PLAZA
# ==============================================================================
func _build_subzone_2_cloud_market_and_bathhouse_plaza() -> void:
	# 1. Street-Side Cloud-Market Stalls with Split Noren Curtains, Sake Barrels & Warm Lanterns
	_spawn_market_stall("Stall_SkyRamen", Vector3(49.2, 0.0, -3.55), "ramen", "SKY RAMEN")
	_spawn_market_stall("Stall_MatchaTea", Vector3(56.4, 0.0, -3.55), "tea", "CLOUD TEA")
	_spawn_market_stall("Stall_KitsuneMasks", Vector3(95.2, 0.0, -3.55), "masks", "SPIRIT MASKS")

	# Machiya backdrop townhouses behind the market stalls for rich layered anime street depth!
	_spawn_machiya_townhouse("Machiya_MarketWest", Vector3(52.5, 0.0, -8.2), 11.2, 2, "ramen", true)
	_spawn_machiya_townhouse("Machiya_MarketEast", Vector3(98.5, 0.0, -6.2), 8.2, 2, "masks", false)

	# 2. Archivist Lyra's Carved Vermilion & Cedar Shrine Archivist Kiosk (X = +64.0, Z = -3.35)
	_build_lyra_shrine_kiosk(Vector3(64.0, 0.0, -3.35))

	# Peaceful Pixel-Art NPC Archivist Lyra (X = +64.0, Z = -1.15) — new red-and-ivory Miko Shrine Archivist sprite!
	var lyra := NPC_CONTACT_SCRIPT.new() as NPCContact
	lyra.name = "NPC_ArchivistLyra"
	_entities_root.add_child(lyra)
	lyra.setup_npc("lyra", "Archivist Lyra", "Cloudhaven Shrine Archivist", Vector3(64.0, 0.0, -1.15), {
		"archetype": "archivist_lyra",
		"flip_h": true,
		"rim_color": Color("#ffe5b8")
	})
	lyra.dialogue_requested.connect(func(n: Node3D) -> void: npc_dialogue_requested.emit(n))

	# 3. Monumental 3-Tier Sky-Bathhouse / Grand Teahouse Centerpiece (X = +79.5, Z = -6.55 — leaves cedar veranda wide open for strolling townsfolk!)
	_build_grand_sky_bathhouse(Vector3(79.5, 0.0, -6.55))

	# Overhead Chochin lantern festoon strings crisscrossing the bustling Cloud-Market Alley!
	_spawn_chochin_lantern_string(Vector3(46.0, 4.85, -2.75), Vector3(62.5, 5.10, -2.85), 7, 0.48)
	_spawn_chochin_lantern_string(Vector3(66.5, 5.10, -2.85), Vector3(92.0, 5.30, -2.90), 9, 0.62)

	# Stacked wooden cedar sake/tea barrels & garden stone Toro lanterns
	_spawn_sake_barrel_stack(Vector3(45.8, 0.0, -2.95))
	_spawn_sake_barrel_stack(Vector3(69.2, 0.0, -3.05))
	_spawn_sake_barrel_stack(Vector3(90.5, 0.0, -3.05))
	for lx in [52.8, 60.2, 68.0, 89.2, 101.2]:
		_spawn_toro_lantern(Vector3(lx, 0.0, -2.42))

	# 4. Dramatic Sunlit Waterfall Cascading Off Upper Cloud-Terrace Cliff Behind Town (Z = -15..-23)
	_build_waterfall_cliff_complex()

	# Layered Sakura & Maple trees framing the plaza & bathhouse courtyard
	_spawn_sakura_or_maple_tree("SZ2_Sakura_0", Vector3(60.6, 0.0, -5.8), 6.2, "sakura")
	_spawn_sakura_or_maple_tree("SZ2_Maple_1", Vector3(70.4, 0.0, -4.4), 5.8, "maple")
	_spawn_sakura_or_maple_tree("SZ2_Sakura_2", Vector3(90.8, 0.0, -5.2), 6.4, "sakura")
	_spawn_sakura_or_maple_tree("SZ2_Sakura_3", Vector3(102.6, 0.0, -4.2), 6.0, "sakura")


func _build_grand_sky_bathhouse(pos: Vector3) -> void:
	## Iconic 3-tier Spirited Away-inspired Sky-Bathhouse / Grand Teahouse facade with
	## vermilion columns, cantilevered wooden balconies, curved Kawara roofs, glowing Shoji screens,
	## blue onsen Noren curtain, brass chimney, and gently rising bathhouse steam!
	var bh := Node3D.new()
	bh.name = "GrandSkyBathhouse"
	bh.position = pos
	_world_root.add_child(bh)

	# Raised carved granite foundation plinth
	_create_visual_box("BH_Plinth", Vector3(16.2, 0.65, 6.4), Vector3(0.0, 0.325, 0.0), _stone_wall_mat, bh)

	# TIER 1 (Y = 0.65..4.15): Warm Shikkui & dark cedar facade, entrance portico with blue bathhouse Noren
	_create_visual_box("BH_T1_Wall", Vector3(15.2, 3.5, 5.4), Vector3(0.0, 2.40, -0.2), _shikkui_plaster_mat, bh)
	for sx in [-7.2, -4.6, -2.0, 2.0, 4.6, 7.2]:
		_create_visual_box("BH_T1_Col_%d" % int(sx * 10), Vector3(0.32, 3.55, 0.32), Vector3(sx, 2.40, 2.55), _vermilion_mat, bh)
	# Warm Shoji windows flanking entrance
	for wx in [-5.9, -3.3, 3.3, 5.9]:
		_create_visual_box("BH_T1_Shoji_%d" % int(wx * 10), Vector3(2.15, 2.1, 0.14), Vector3(wx, 2.35, 2.52), _shoji_warm_mat, bh)
	# Grand entrance doorway with warm inner light & bathhouse Noren curtain
	_create_visual_box("BH_DoorGlow", Vector3(3.4, 2.65, 0.16), Vector3(0.0, 2.0, 2.48), _shoji_amber_mat, bh)
	var noren := MeshInstance3D.new()
	var nq := QuadMesh.new()
	nq.size = Vector2(3.35, 1.55)
	noren.mesh = nq
	noren.material_override = _noren_mats["bathhouse"]
	noren.position = Vector3(0.0, 2.75, 2.74)
	noren.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bh.add_child(noren)
	# Entrance gable roof & glowing red entrance chochin lanterns
	_spawn_kawara_eave(bh, Vector3(0.0, 4.15, 2.2), 5.6, 2.2, 0.42)
	for lx in [-2.3, 2.3]:
		_spawn_hanging_chochin(bh, Vector3(lx, 3.35, 3.15), true)

	# Wide Tier 1 upturned Kawara eave
	_spawn_kawara_eave(bh, Vector3(0.0, 4.25, 0.0), 17.8, 7.2, 0.52)

	# TIER 2 (Y = 4.5..7.8): Cantilevered vermilion wooden veranda balcony + glowing amber Shoji screens!
	_create_visual_box("BH_T2_Wall", Vector3(13.2, 3.2, 4.6), Vector3(0.0, 6.1, -0.3), _cedar_dark_mat, bh)
	_create_visual_box("BH_T2_BalDeck", Vector3(14.6, 0.18, 1.35), Vector3(0.0, 4.62, 2.45), _cedar_warm_mat, bh)
	_create_visual_box("BH_T2_BalRail", Vector3(14.6, 0.10, 0.12), Vector3(0.0, 5.45, 3.05), _vermilion_mat, bh)
	for bx in [-6.8, -4.5, -2.2, 0.0, 2.2, 4.5, 6.8]:
		_create_visual_box("BH_T2_Post_%d" % int(bx * 10), Vector3(0.16, 0.92, 0.16), Vector3(bx, 5.05, 3.05), _vermilion_mat, bh)
	for wx in [-4.8, -1.6, 1.6, 4.8]:
		_create_visual_box("BH_T2_Shoji_%d" % int(wx * 10), Vector3(2.6, 2.25, 0.14), Vector3(wx, 6.05, 2.02), _shoji_amber_mat, bh)
	_spawn_kawara_eave(bh, Vector3(0.0, 7.85, -0.2), 16.0, 6.6, 0.56)

	# TIER 3 (Y = 8.1..11.2): Ornate imperial curved gable hall & golden roof crest
	_create_visual_box("BH_T3_Wall", Vector3(9.2, 2.85, 3.8), Vector3(0.0, 9.55, -0.4), _shikkui_plaster_mat, bh)
	for wx in [-2.8, 0.0, 2.8]:
		_create_visual_box("BH_T3_Shoji_%d" % int(wx * 10), Vector3(2.05, 1.85, 0.14), Vector3(wx, 9.55, 1.52), _shoji_warm_mat, bh)
	_spawn_kawara_eave(bh, Vector3(0.0, 11.15, -0.4), 12.2, 5.8, 0.65)
	# Ridge beam & golden Shachihoko roof finials
	_create_visual_box("BH_Ridge", Vector3(8.6, 0.45, 0.55), Vector3(0.0, 11.95, -0.4), _kawara_shrine_mat, bh)
	for sx in [-4.3, 4.3]:
		_create_tapered_cyl("BH_Finial_%d" % int(sx), 0.08, 0.24, 0.72, Vector3(sx, 12.45, -0.4), Vector3(0.0, 0.0, -sx * 3.5), _gold_brass_mat, bh)

	# Tall Bathhouse Chimney Stack + Gentle Rising Bathhouse Steam!
	_create_visual_box("BH_Chimney", Vector3(1.15, 5.8, 1.15), Vector3(5.6, 12.6, -2.0), _stone_wall_mat, bh)
	_create_visual_box("BH_ChimneyRim", Vector3(1.42, 0.32, 1.42), Vector3(5.6, 15.5, -2.0), _dark_iron_mat, bh)

	# Warm golden bathhouse plaza light spill
	var bh_light := OmniLight3D.new()
	bh_light.light_color = Color("#ffca7a")
	bh_light.light_energy = 0.85
	bh_light.omni_range = 11.5
	bh_light.light_volumetric_fog_energy = 0.0
	bh_light.position = Vector3(0.0, 3.6, 4.2)
	bh.add_child(bh_light)

	if DisplayServer.get_name() != "headless":
		var steam := GPUParticles3D.new()
		steam.name = "BathhouseGentleSteam"
		steam.amount = 36
		steam.lifetime = 4.6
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
		sproc.scale_min = 0.85
		sproc.scale_max = 2.15
		steam.process_material = sproc
		var sm := QuadMesh.new()
		sm.size = Vector2(1.45, 1.05)
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		smat.albedo_texture = PixelArtFactory.get_cloudhaven_texture("cloud_bank_0.png")
		smat.albedo_color = Color(1.0, 0.96, 0.90, 0.22)
		sm.material = smat
		steam.draw_pass_1 = sm
		steam.position = Vector3(5.6, 15.8, -2.0)
		bh.add_child(steam)


func _build_lyra_shrine_kiosk(pos: Vector3) -> void:
	## Carved vermilion & dark-cedar Japanese Shrine Archivist Kiosk for Archivist Lyra (X = +64.0)
	var kiosk := Node3D.new()
	kiosk.name = "LyraShrineArchivistKiosk"
	kiosk.position = pos
	_world_root.add_child(kiosk)

	_create_visual_box("KioskBase", Vector3(4.6, 0.34, 2.4), Vector3(0.0, 0.17, 0.0), _stone_shrine_mat, kiosk)
	for cx in [-1.95, 1.95]:
		for cz in [-0.95, 0.95]:
			_create_visual_box("KioskCol_%d_%d" % [int(cx * 10), int(cz * 10)], Vector3(0.24, 3.1, 0.24), Vector3(cx, 1.85, cz), _vermilion_mat, kiosk)
	# Glowing warm Shoji lattice back wall & archive scroll counter
	_create_visual_box("KioskBackShoji", Vector3(3.65, 2.75, 0.16), Vector3(0.0, 1.72, -0.92), _shoji_warm_mat, kiosk)
	_create_visual_box("KioskDesk", Vector3(2.85, 0.96, 0.78), Vector3(0.0, 0.82, 0.35), _cedar_dark_mat, kiosk)
	_create_visual_box("KioskDeskTop", Vector3(3.05, 0.10, 0.90), Vector3(0.0, 1.32, 0.35), _vermilion_mat, kiosk)
	# Curved Kawara shrine canopy roof + hanging chochin lanterns
	_spawn_kawara_eave(kiosk, Vector3(0.0, 3.55, 0.0), 5.8, 3.6, 0.45)
	_spawn_hanging_chochin(kiosk, Vector3(-1.85, 2.95, 1.25), false)
	_spawn_hanging_chochin(kiosk, Vector3(1.85, 2.95, 1.25), false)

	# Rotating golden-turquoise biosphere scroll/orb hovering above Lyra's archive desk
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
	sl.light_color = Color("#ffdb9e")
	sl.light_energy = 0.72
	sl.omni_range = 6.2
	sl.light_volumetric_fog_energy = 0.0
	sl.position = Vector3(0.0, 2.4, 1.4)
	kiosk.add_child(sl)


func _build_waterfall_cliff_complex() -> void:
	## Dramatic sunlit waterfall cascading off an upper cloud-terrace cliff behind the town (Z = -15..-23)
	## Crowned with painterly Sakura & Pine cards (ZERO plastic spheres!).
	var wf_root := Node3D.new()
	wf_root.name = "WaterfallCliffComplex"
	_backdrop_root.add_child(wf_root)

	var cliff_blocks := [
		[Vector3(58.0, 6.8, -19.2), Vector3(15.0, 14.5, 6.4)],
		[Vector3(73.5, 8.8, -19.8), Vector3(20.0, 18.2, 7.2)],
		[Vector3(90.0, 7.0, -19.2), Vector3(16.0, 14.8, 6.4)],
		[Vector3(64.5, 3.8, -17.0), Vector3(8.6, 7.8, 2.8)],
		[Vector3(82.5, 4.0, -17.0), Vector3(8.6, 8.2, 2.8)],
	]
	for ci in range(cliff_blocks.size()):
		var cb: Array = cliff_blocks[ci]
		_create_visual_box("CliffTerrace_%d" % ci, cb[1] as Vector3, cb[0] as Vector3, _stone_cliff_mat, wf_root)

	# Painterly Japanese Pine & Sakura cluster cards crowning the upper waterfall cliff crest (ZERO spheres!)
	for cti in range(10):
		var cx := 54.0 + float(cti) * 4.4
		var cy := 15.2 + (3.2 if (cx > 64.0 and cx < 84.0) else 0.0)
		var card := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(6.8 + float(cti % 3) * 1.2, 5.1 + float(cti % 2) * 0.9)
		card.mesh = qm
		card.material_override = _sakura_card_mats[cti % 3] if (cti % 3 == 0) else _pine_card_mat
		card.position = Vector3(cx, cy, -17.8 - float(cti % 2) * 1.4)
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wf_root.add_child(card)

	# Three dramatic cascading turquoise waterfall sheets (Z = -15.4)
	var falls_specs := [
		[Vector3(73.2, 8.6, -15.4), Vector2(7.6, 17.2)],
		[Vector3(66.8, 6.0, -15.6), Vector2(2.8, 12.2)],
		[Vector3(79.6, 6.4, -15.5), Vector2(2.8, 12.8)],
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

	# Turquoise plunge pool at base of the waterfall
	var plunge := MeshInstance3D.new()
	plunge.name = "WaterfallPlungePool"
	var pp := PlaneMesh.new()
	pp.size = Vector2(38.0, 8.0)
	plunge.mesh = pp
	plunge.material_override = _pond_water_mat
	plunge.position = Vector3(73.5, -0.04, -13.6)
	plunge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wf_root.add_child(plunge)

	# Delicate sunlit waterfall spray mist (using soft painted cloud card — zero spheres!)
	if DisplayServer.get_name() != "headless":
		var mist := GPUParticles3D.new()
		mist.name = "WaterfallSunlitSpray"
		mist.amount = 38
		mist.lifetime = 2.2
		mist.preprocess = 1.6
		mist.visibility_aabb = AABB(Vector3(-10, -1, -3), Vector3(20, 5, 6))
		var mproc := ParticleProcessMaterial.new()
		mproc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		mproc.emission_box_extents = Vector3(6.5, 0.4, 0.7)
		mproc.direction = Vector3(0.0, 1.0, 0.06)
		mproc.spread = 22.0
		mproc.gravity = Vector3(0.0, 0.08, 0.0)
		mproc.initial_velocity_min = 0.25
		mproc.initial_velocity_max = 0.65
		mproc.scale_min = 0.65
		mproc.scale_max = 1.35
		mist.process_material = mproc
		var mq := QuadMesh.new()
		mq.size = Vector2(1.4, 0.85)
		var mmat := StandardMaterial3D.new()
		mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mmat.albedo_texture = PixelArtFactory.get_cloudhaven_texture("cloud_bank_1.png")
		mmat.albedo_color = Color(0.92, 0.98, 1.0, 0.16)
		mq.material = mmat
		mist.draw_pass_1 = mq
		mist.position = Vector3(73.2, 0.65, -14.8)
		wf_root.add_child(mist)


# ==============================================================================
# SUB-ZONE 3 (X = +105..+152): SENBON-TORII CORRIDOR, SPIRIT POND & GUARDIANS
# ==============================================================================
func _build_subzone_3_senbon_torii_and_spirit_pond() -> void:
	# 1. Mirror-Reflective Spirit Pond Surface (X = +104..+154, Z = -2.6..-19.2)
	var pond := MeshInstance3D.new()
	pond.name = "SpiritPondMirrorWater"
	var pm := PlaneMesh.new()
	pm.size = Vector2(50.0, 16.8)
	pm.subdivide_width = 24
	pm.subdivide_depth = 14
	pond.mesh = pm
	pond.material_override = _pond_water_mat
	pond.position = Vector3(129.0, -0.05, -11.0)
	pond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_root.add_child(pond)

	# Dark stone underwater basin beneath Spirit Pond
	var basin := _create_visual_box("SpiritPondBasin", Vector3(52.0, 0.45, 18.0), Vector3(129.0, -0.60, -11.0), _stone_cliff_mat, _backdrop_root)
	basin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. Rhythmic Colonnade of Weathered Vermilion Senbon-Torii Gates lining the pond edge (Z = -2.75)
	var torii_xs := [107.0, 113.5, 120.5, 129.0, 137.5, 144.5, 150.5]
	for ti in range(torii_xs.size()):
		var tx: float = float(torii_xs[ti])
		_spawn_torii_gate("SenbonTorii_%d" % ti, Vector3(tx, 0.0, -2.95), 3.1, 4.35, (ti % 2 == 0), 0.0)

	# Iconic Floating Water Torii Gate (Itsukushima-style!) rising from the middle of Spirit Pond!
	_spawn_torii_gate("SpiritPondWaterTorii", Vector3(129.0, -0.35, -10.8), 5.6, 6.8, true, 0.0)

	# 3. Mossy Carved Stone Guardian Fox / Komainu Statues on Pedestals
	for ki in range(4):
		var kx: float = [109.8, 124.8, 133.2, 148.2][ki]
		_spawn_guardian_fox_statue("GuardianFox_%d" % ki, Vector3(kx, 0.0, -2.62), (ki % 2 == 0))

	# 4. Floating Glowing Spirit Paper Talismans (Ofuda) bobbing along the corrupted shrine walkway!
	for ofi in range(12):
		var ox := 110.5 + float(ofi) * 3.45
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

	# Floating lily pads & lotus blossoms (flat disks + crossed blossom cards — zero spheres!)
	var pad_mat := StandardMaterial3D.new()
	pad_mat.albedo_color = Color("#286942")
	pad_mat.roughness = 0.72
	var lotus_mat := _make_emissive_mat(Color("#ffdbe9"), Color("#ff9cc6"), 0.52)
	for li in range(16):
		var lx := 107.5 + float(li) * 2.85 + sin(float(li) * 2.1) * 0.8
		var lz := -4.4 - float((li * 5) % 8) * 1.15
		var pad := _create_tapered_cyl("LilyPad_%d" % li, 0.42 + float(li % 3) * 0.10, 0.42 + float(li % 3) * 0.10, 0.03, Vector3(lx, -0.02, lz), Vector3.ZERO, pad_mat, _backdrop_root)
		pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if li % 2 == 0:
			var lotus := _create_tapered_cyl("Lotus_%d" % li, 0.04, 0.16, 0.14, Vector3(lx, 0.06, lz), Vector3.ZERO, lotus_mat, _backdrop_root)
			lotus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Far-bank painterly Sakura & Maple trees reflecting in Spirit Pond (Z = -19.6)
	for fti in range(5):
		var style := "sakura" if (fti % 2 == 0) else "maple"
		_spawn_sakura_or_maple_tree("PondFarTree_%d" % fti, Vector3(109.0 + float(fti) * 10.2, 0.0, -19.6 - float(fti % 2) * 1.5), 6.8 + float(fti % 2) * 1.0, style)

	# Glowing spirit firefly cards drifting above Spirit Pond
	for oi in range(10):
		var ox := 108.0 + float(oi) * 4.4
		var oy := 1.2 + float(oi % 3) * 0.75
		var oz := -4.0 - float((oi * 3) % 7) * 1.15
		var orb_mi := MeshInstance3D.new()
		var oqm := QuadMesh.new()
		oqm.size = Vector2(0.18, 0.18)
		orb_mi.mesh = oqm
		var omat := StandardMaterial3D.new()
		omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		omat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		omat.albedo_color = Color("#7ef7ec") if (oi % 2 == 0) else Color("#ffe48c")
		omat.emission_enabled = true
		omat.emission = omat.albedo_color
		omat.emission_energy_multiplier = 1.4
		orb_mi.material_override = omat
		orb_mi.position = Vector3(ox, oy, oz)
		orb_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_vfx_root.add_child(orb_mi)
		_spirit_orbs.append({"node": orb_mi, "base": Vector3(ox, oy, oz), "phase": float(oi) * 0.9})

	# 5. Two Interactive Old World Memory Plinths (X = +116.0 & X = +142.0 — exact quest IDs!)
	_spawn_prop(InteractableProp.PropKind.EDEN_MEMORY_PLINTH, Vector3(116.0, 0.0, -1.45), {
		"title": "Old World Memory Plinth [West]",
		"quest_item_id": "plinth_west"
	})
	_spawn_prop(InteractableProp.PropKind.EDEN_MEMORY_PLINTH, Vector3(142.0, 0.0, -1.45), {
		"title": "Old World Memory Plinth [East]",
		"quest_item_id": "plinth_east"
	})

	# 6. Zone-4 Harmonized Enemies (ZERO Sector 04 soldiers or green drones! Strictly clamped X = 112..148)
	# Exact quest enemy IDs preserved so QuestManager's side_eden_01_lost_garden works 100% seamlessly!
	var qm := get_node_or_null("/root/QuestManager")
	var purged_list: Array = qm.get("eden_trespassers_purged") if qm != null else []

	if not purged_list.has("eden_drone_west"):
		_spawn_spirit_lantern_wisp("eden_drone_west", Vector3(122.0, 2.25, -0.3))
	if not purged_list.has("eden_enforcer_mid"):
		_spawn_shrine_ronin("eden_enforcer_mid", Vector3(130.0, 0.0, -0.3))
	if not purged_list.has("eden_drone_east"):
		_spawn_spirit_lantern_wisp("eden_drone_east", Vector3(138.0, 2.35, -0.3))


# ==============================================================================
# SUB-ZONE 4 (X = +152..+188): GRAND SKY-PAGODA TERRACE & COLOSSAL SAKURA TREE
# ==============================================================================
func _build_subzone_4_pagoda_terrace_and_sakura_skytree() -> void:
	# 1. Circular Carved Granite Sanctuary Dais inlaid with glowing golden sacred rings (strictly inside terrace bounds Z=-5.8..+3.4!)
	var terrace := _create_tapered_cyl("SanctuaryAltarDais", 4.5, 4.75, 0.16, Vector3(172.0, -0.04, -1.25), Vector3.ZERO, _stone_shrine_mat)
	terrace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for r_rad in [1.95, 3.10, 4.25]:
		var tring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r_rad - 0.075
		tm.outer_radius = r_rad + 0.075
		tring.mesh = tm
		tring.material_override = _gold_ring_mat
		tring.position = Vector3(172.0, 0.055, -1.25)
		tring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world_root.add_child(tring)

	# Grand approach vermilion Torii framing the entrance to the Sky-Tree terrace (X = +158.0)
	_spawn_torii_gate("GrandTerraceApproachTorii", Vector3(157.5, 0.0, -3.4), 4.6, 5.6, true, 0.0)
	for lx in [162.5, 166.8, 177.2, 181.5]:
		_spawn_toro_lantern(Vector3(lx, 0.0, -2.55))

	# 2. COLOSSAL ANCIENT SAKURA SKY-TREE (X = +172.0, Z = -8.6) — ZERO SPHERES!
	# Sculpted dark gnarled bark trunk, arching root buttresses, sweeping sculptural boughs,
	# ~42 layered painterly alpha-cutout Sakura blossom cluster cards, hanging wisteria garlands & sunbeams!
	_build_colossal_sakura_skytree(Vector3(172.0, 0.0, -8.6))

	# 3. MONUMENTAL 5-TIER GRAND SKY-PAGODA rising prominently behind the eastern sanctuary (X = +183.2, Z = -14.2)
	_build_grand_five_tier_pagoda(Vector3(183.2, 0.0, -14.2))

	# 4. GRAND ELEVATED SHRINE SANCTUARY CLIFF WALL & TIERED STONE STAIRWAYS (X = +182..+208)
	# Completely encloses the far-right end so the map NEVER looks cut off in mid-air!
	_build_eastern_sanctuary_cliff_enclosure()

	# 5. Angled Volumetric Golden Sunbeam Shafts pouring diagonally through the Sakura Sky-Tree onto the Altar!
	var shaft_specs := [
		[Vector3(165.4, 5.4, -3.5), 0.45, 1.85, 13.0, -25.0, 0.22],
		[Vector3(168.6, 5.8, -2.9), 0.55, 2.25, 14.0, -27.0, 0.28],
		[Vector3(172.0, 6.0, -2.5), 0.65, 2.55, 14.5, -26.0, 0.32],
		[Vector3(175.4, 5.6, -3.1), 0.50, 2.10, 13.5, -28.0, 0.26],
		[Vector3(178.6, 5.2, -3.7), 0.42, 1.75, 12.5, -26.0, 0.20],
	]
	for si in range(shaft_specs.size()):
		var sh: Array = shaft_specs[si]
		var beam_h: float = float(sh[3])
		var smat := ShaderMaterial.new()
		smat.shader = BEAM_SHADER
		smat.set_shader_parameter("beam_color", Color("#ffe085"))
		smat.set_shader_parameter("beam_opacity", float(sh[5]))
		smat.set_shader_parameter("beam_intensity", 1.32)
		smat.set_shader_parameter("half_height", beam_h * 0.5)
		smat.set_shader_parameter("fresnel_power", 1.55)
		var cone := MeshInstance3D.new()
		cone.name = "SkyTreeSunbeam_%d" % si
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

	# 6. Interactive Resonance Altar (X = +172.0, Z = -1.35 — exact quest reward & healing pulse hook!)
	var altar := _spawn_prop(InteractableProp.PropKind.EDEN_RESONANCE_ALTAR, Vector3(172.0, 0.0, -1.35), {
		"title": "Sakura Sky-Tree Resonance Altar"
	})
	if altar != null:
		altar.eden_altar_pulsed.connect(_on_altar_pulsed)

	# Flanking Sakura & Crimson Maple trees framing the glade (leaving clear sightline to 5-Tier Sky-Pagoda!)
	_spawn_sakura_or_maple_tree("SZ4_SakuraW", Vector3(155.8, 0.0, -5.6), 6.4, "sakura")
	_spawn_sakura_or_maple_tree("SZ4_MapleE", Vector3(180.6, 0.0, -5.2), 4.9, "maple")


func _build_colossal_sakura_skytree(pos: Vector3) -> void:
	var tree_root := Node3D.new()
	tree_root.name = "ColossalSakuraSkyTree"
	tree_root.position = pos
	_world_root.add_child(tree_root)

	# Stepped carved mossy stone sanctuary mound cradling the roots (zero smooth sphere!)
	_create_tapered_cyl("SkyTreeRootTerraceBot", 6.8, 7.6, 0.85, Vector3(0.0, 0.40, -0.4), Vector3.ZERO, _stone_wall_mat, tree_root)
	_create_tapered_cyl("SkyTreeRootTerraceTop", 4.8, 5.5, 0.72, Vector3(0.0, 1.05, -0.2), Vector3.ZERO, _stone_shrine_mat, tree_root)

	# Monumental tapered fluted dark Sakura bark trunk + sacred Shimenawa rope collar!
	_create_tapered_cyl("SkyTreeMainTrunk", 1.32, 2.55, 8.2, Vector3(0.0, 4.3, 0.0), Vector3.ZERO, _bark_mat, tree_root)
	# Sacred twisted golden Shimenawa shrine rope & hanging paper shide around trunk
	var shim := MeshInstance3D.new()
	var stm := TorusMesh.new()
	stm.inner_radius = 1.98
	stm.outer_radius = 2.26
	shim.mesh = stm
	shim.material_override = _gold_ring_mat
	shim.position = Vector3(0.0, 2.75, 0.0)
	tree_root.add_child(shim)

	# Multi-segment curved tapering root buttresses gripping the stone sanctuary terrace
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

	# Subtle glowing golden sap veins rising up the ancient bark trunk
	for vi in range(4):
		var vang := deg_to_rad(-42.0 + float(vi) * 28.0)
		var vein := _create_tapered_cyl("SapVein_%d" % vi, 0.06, 0.08, 7.2, Vector3(sin(vang) * 1.86, 4.2, cos(vang) * 1.86), Vector3(0.0, 0.0, sin(vang) * 6.5), _sap_gold_mat, tree_root)
		vein.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Sweeping sculptural gnarled primary & secondary boughs arching wide into the upper vista!
	var boughs := [
		[Vector3(-4.2, 7.1, 0.6), Vector3(0.0, 0.0, 58.0), 8.2, 0.30, 0.74],
		[Vector3(4.2, 7.2, 0.6), Vector3(0.0, 0.0, -58.0), 8.2, 0.30, 0.74],
		[Vector3(-2.6, 8.7, 1.3), Vector3(14.0, 0.0, 34.0), 6.2, 0.25, 0.56],
		[Vector3(2.6, 8.8, 1.2), Vector3(14.0, 0.0, -34.0), 6.2, 0.25, 0.56],
		[Vector3(0.0, 9.2, -0.3), Vector3(-8.0, 0.0, 3.0), 5.2, 0.30, 0.60],
		[Vector3(-6.8, 8.6, 1.2), Vector3(6.0, 0.0, 74.0), 5.0, 0.16, 0.34],
		[Vector3(6.8, 8.7, 1.1), Vector3(6.0, 0.0, -74.0), 5.0, 0.16, 0.34],
	]
	for bi in range(boughs.size()):
		var b: Array = boughs[bi]
		_create_tapered_cyl("SkyTreeBough_%d" % bi, float(b[3]), float(b[4]), float(b[2]), b[0] as Vector3, b[1] as Vector3, _bark_mat, tree_root)

	# LAYERED PAINTERLY SAKURA BLOSSOM CANOPY CLUSTER CARDS (ZERO plastic spheres!)
	# Rich multi-tiered overlapping cloud-like blossom shelves across X = -10..+10, Y = 5.6..13.5!
	var cluster_specs := [
		# Front-facing sweeping low blossom boughs framing the upper Shot 4 vista prominently!
		[Vector3(-9.2, 6.2, 2.1), Vector2(5.6, 4.2), 0.0, 8.0],
		[Vector3(-6.2, 6.7, 2.7), Vector2(5.8, 4.4), -14.0, 5.0],
		[Vector3(-3.0, 7.0, 3.0), Vector2(5.6, 4.2), 12.0, -4.0],
		[Vector3(0.0, 6.9, 3.3), Vector2(6.0, 4.4), -6.0, 0.0],
		[Vector3(3.0, 7.1, 3.0), Vector2(5.6, 4.2), -12.0, 4.0],
		[Vector3(6.2, 6.8, 2.6), Vector2(5.8, 4.4), 14.0, -5.0],
		[Vector3(9.2, 6.3, 2.1), Vector2(5.6, 4.2), 0.0, -8.0],
		# Angled depth-cross cards so canopy has lush 3D parallax volume
		[Vector3(-7.6, 8.0, 1.1), Vector2(6.0, 4.5), 24.0, 6.0],
		[Vector3(-4.5, 8.5, 1.7), Vector2(6.2, 4.6), -20.0, 4.0],
		[Vector3(-1.4, 8.6, 1.9), Vector2(6.4, 4.7), 16.0, -3.0],
		[Vector3(1.6, 8.7, 1.9), Vector2(6.4, 4.7), -16.0, 3.0],
		[Vector3(4.6, 8.4, 1.6), Vector2(6.2, 4.6), 20.0, -4.0],
		[Vector3(7.6, 8.1, 1.1), Vector2(6.0, 4.5), -24.0, -6.0],
		# Back & mid lush crown volume
		[Vector3(-8.4, 9.6, -0.5), Vector2(6.4, 4.7), -12.0, 5.0],
		[Vector3(-5.0, 10.2, 0.2), Vector2(6.6, 4.9), 14.0, -3.0],
		[Vector3(-1.8, 10.5, 0.6), Vector2(6.8, 5.0), -10.0, 2.0],
		[Vector3(1.8, 10.6, 0.5), Vector2(6.8, 5.0), 10.0, -2.0],
		[Vector3(5.0, 10.2, 0.1), Vector2(6.6, 4.9), -14.0, 3.0],
		[Vector3(8.4, 9.7, -0.6), Vector2(6.4, 4.7), 12.0, -5.0],
		# Sunlit summit crown clusters
		[Vector3(-3.8, 12.0, 0.0), Vector2(6.4, 4.7), 18.0, 4.0],
		[Vector3(0.0, 12.8, 0.3), Vector2(7.0, 5.1), 0.0, 0.0],
		[Vector3(3.8, 12.1, -0.1), Vector2(6.4, 4.7), -18.0, -4.0],
	]
	for ci in range(cluster_specs.size()):
		var cs: Array = cluster_specs[ci]
		var cpos: Vector3 = cs[0] as Vector3
		var csz: Vector2 = cs[1] as Vector2
		var ry: float = float(cs[2])
		var rz: float = float(cs[3])
		# Crossed pair per cluster anchor for full volumetric painterly density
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

	# Delicate hanging Sakura & Golden Wisteria blossom garlands draping below the sweeping boughs!
	for gi in range(9):
		var gx := -7.8 + float(gi) * 1.95
		var gy := 6.6 + (0.55 if absf(gx) < 3.6 else 0.0)
		var gq := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.45, 2.35 + float(gi % 3) * 0.45)
		gq.mesh = qm
		gq.material_override = _wisteria_mats[gi % 2]
		gq.position = Vector3(gx, gy - qm.size.y * 0.45, 2.75)
		gq.rotation_degrees = Vector3(0.0, float((gi % 3) * 14 - 14), 0.0)
		gq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tree_root.add_child(gq)

	# Warm golden-blossom crown bounce light (balanced, zero blowout!)
	var canopy_light := OmniLight3D.new()
	canopy_light.name = "SkyTreeGoldenCanopyLight"
	canopy_light.light_color = Color("#ffde9c")
	canopy_light.light_energy = 1.10
	canopy_light.omni_range = 18.0
	canopy_light.light_volumetric_fog_energy = 0.0
	canopy_light.position = Vector3(0.0, 7.6, 4.8)
	tree_root.add_child(canopy_light)


func _build_grand_five_tier_pagoda(pos: Vector3) -> void:
	## Monumental 5-Tier Japanese Sky-Pagoda (Gojunoto) anchoring the eastern shrine horizon!
	var pag := Node3D.new()
	pag.name = "GrandFiveTierSkyPagoda"
	pag.position = pos
	_backdrop_root.add_child(pag)

	# Tiered stone pagoda foundation base
	_create_visual_box("PagBaseLow", Vector3(9.4, 2.4, 9.4), Vector3(0.0, 1.2, 0.0), _stone_wall_mat, pag)
	_create_visual_box("PagBaseTop", Vector3(8.0, 0.9, 8.0), Vector3(0.0, 2.85, 0.0), _stone_shrine_mat, pag)

	var cur_y := 3.30
	for tier in range(5):
		var scale_f := 1.0 - float(tier) * 0.115
		var body_w := 5.6 * scale_f
		var body_h := 2.45 * (1.0 - float(tier) * 0.05)

		# Shikkui plaster core + vermilion corner columns + warm glowing Shoji lattice windows
		_create_visual_box("PagTierBody_%d" % tier, Vector3(body_w, body_h, body_w), Vector3(0.0, cur_y + body_h * 0.5, 0.0), _shikkui_plaster_mat, pag)
		var hw := body_w * 0.48
		for cx in [-hw, hw]:
			for cz in [-hw, hw]:
				_create_visual_box("PagCol_%d_%d_%d" % [tier, int(cx * 10), int(cz * 10)], Vector3(0.28, body_h + 0.08, 0.28), Vector3(cx, cur_y + body_h * 0.5, cz), _vermilion_mat, pag)
		# Front & side glowing warm Shoji windows
		_create_visual_box("PagShojiF_%d" % tier, Vector3(body_w * 0.62, body_h * 0.56, 0.14), Vector3(0.0, cur_y + body_h * 0.52, body_w * 0.505), _shoji_amber_mat, pag)
		_create_visual_box("PagShojiL_%d" % tier, Vector3(0.14, body_h * 0.56, body_w * 0.62), Vector3(-body_w * 0.505, cur_y + body_h * 0.52, 0.0), _shoji_warm_mat, pag)

		# Sweeping upturned dark-slate Kawara pagoda eaves
		_spawn_kawara_eave(pag, Vector3(0.0, cur_y + body_h + 0.16, 0.0), body_w * 1.66, body_w * 1.66, 0.46)
		cur_y += body_h + 0.56

	# Golden bronze Sorin sacred pagoda spire finial
	_create_visual_box("PagSpireBase", Vector3(1.1, 0.55, 1.1), Vector3(0.0, cur_y + 0.28, 0.0), _kawara_shrine_mat, pag)
	_create_tapered_cyl("PagSorinSpire", 0.06, 0.26, 4.2, Vector3(0.0, cur_y + 2.55, 0.0), Vector3.ZERO, _gold_brass_mat, pag)
	for ri in range(4):
		var sr := MeshInstance3D.new()
		var stm := TorusMesh.new()
		stm.inner_radius = 0.26 - float(ri) * 0.03
		stm.outer_radius = 0.34 - float(ri) * 0.03
		sr.mesh = stm
		sr.material_override = _gold_brass_mat
		sr.position = Vector3(0.0, cur_y + 1.25 + float(ri) * 0.52, 0.0)
		sr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pag.add_child(sr)


func _build_eastern_sanctuary_cliff_enclosure() -> void:
	## Properly frames the far-right end (X = +182..+208) with a grand elevated Shrine Sanctuary
	## Cliff Wall, tiered stone stairways climbing toward the upper Pagoda, sacred vermilion Torii
	## gates, stone parapet overlook, and towering layered Sakura/Pine groves above the Cloud Sea —
	## guaranteeing ZERO abrupt cut-off world edge from X = 172..185!
	var enc := Node3D.new()
	enc.name = "EasternShrineCliffEnclosure"
	_world_root.add_child(enc)

	# Carved stone sanctuary end-balustrade & gateway framing X = +185.2
	_create_visual_box("EastParapetCurb", Vector3(0.65, 0.95, 6.2), Vector3(185.4, 0.48, 0.65), _stone_shrine_mat, enc)
	_create_visual_box("EastParapetRail", Vector3(0.18, 0.14, 6.1), Vector3(185.4, 1.06, 0.65), _vermilion_mat, enc)
	_spawn_toro_lantern(Vector3(184.4, 0.0, -1.95))
	_spawn_toro_lantern(Vector3(184.4, 0.0, 2.35))

	# Grand ascending carved stone sanctuary staircase climbing eastward up the shrine cliff (X = +185.6..+200.0)
	for st in range(12):
		var sx := 186.0 + float(st) * 1.15
		var sy := 0.22 + float(st) * 0.44
		_create_visual_box("ShrineCliffStep_%d" % st, Vector3(1.35, sy * 2.0 + 1.4, 5.2), Vector3(sx, sy - 0.7, -0.5), _stone_shrine_mat, enc)
		# Vermilion stairway rail posts rising with the stairs
		if st % 3 == 0:
			_create_visual_box("StepPostBack_%d" % st, Vector3(0.16, 1.15, 0.16), Vector3(sx, sy + 0.58, -2.95), _vermilion_mat, enc)
			_create_visual_box("StepPostFront_%d" % st, Vector3(0.16, 0.95, 0.16), Vector3(sx, sy + 0.48, 2.05), _vermilion_mat, enc)

	# Two sacred ascending Vermilion Torii Gates crowning the eastern shrine stairway!
	_spawn_torii_gate("EastStairTorii_0", Vector3(187.4, 0.85, -0.5), 3.6, 4.6, true, 90.0)
	_spawn_torii_gate("EastStairTorii_1", Vector3(193.6, 3.25, -0.5), 3.6, 4.6, true, 90.0)

	# Massive tiered mossy stone Sanctuary Cliff Walls rising seamlessly behind & south-east of the stairs
	var cliff_tiers := [
		[Vector3(196.5, 4.8, -6.5), Vector3(16.0, 10.5, 11.0)],
		[Vector3(204.0, 7.6, -3.0), Vector3(14.0, 16.5, 18.0)],
		[Vector3(194.0, 2.4, 4.2), Vector3(15.0, 6.2, 4.5)],
		[Vector3(205.5, 5.8, 3.8), Vector3(14.0, 12.8, 6.5)],
		[Vector3(196.0, -3.8, 0.5), Vector3(26.0, 6.4, 16.0)],
	]
	for ci in range(cliff_tiers.size()):
		var ct: Array = cliff_tiers[ci]
		_create_visual_box("EastCliffWall_%d" % ci, ct[1] as Vector3, ct[0] as Vector3, _stone_cliff_mat, _backdrop_root)

	# Lush painterly Sakura, Maple & Pine trees crowning the Eastern Sanctuary Cliff (zero spheres!)
	_spawn_sakura_or_maple_tree("EastCliffSakura_0", Vector3(188.5, 2.0, -4.8), 6.2, "sakura")
	_spawn_sakura_or_maple_tree("EastCliffPine_1", Vector3(195.5, 5.2, -5.2), 6.8, "pine")
	_spawn_sakura_or_maple_tree("EastCliffSakura_2", Vector3(198.0, 4.2, 3.2), 5.6, "sakura")
	_spawn_sakura_or_maple_tree("EastCliffMaple_3", Vector3(202.5, 8.2, -2.5), 6.4, "maple")


# ==============================================================================
# PART 4: LIVING CLOUDHAVEN TOWNSFOLK (KIMONO / YUKATA / MERCHANTS / ATTENDANTS)
# ==============================================================================
func _build_cloudhaven_townsfolk() -> void:
	## 8 varied Japanese kimono/yukata townsfolk, teahouse merchants, lantern-bearers,
	## shrine attendants & scholars strolling peacefully at Z = -2.55..-2.88 in Sub-Zones 1 & 2!
	var specs := [
		["town_sakura_1", "Hana", "Cloudhaven Stroller", "cloud_kimono_sakura", Vector3(4.5, 0.04, -2.62), 3.0, "The cherry blossoms never fade above the cloud line.", Color("#ffd6e5")],
		["town_lantern_1", "Kenji", "Lantern Keeper", "cloud_lantern_bearer", Vector3(12.2, 0.04, -2.72), 2.4, "Fresh paper chochin lit for the golden-hour breeze!", Color("#ffcf87")],
		["town_yukata_1", "Ren", "Canal Poet", "cloud_yukata_indigo", Vector3(34.8, 0.04, -2.64), 2.8, "Listen to the cloud-spring rushing beneath the red drum bridge.", Color("#b8d4ff")],
		["town_merchant_1", "Taro", "Sky-Ramen Chef", "cloud_merchant_tea", Vector3(49.4, 0.04, -2.60), 1.6, "Hot broth and mountain bamboo — step under the noren!", Color("#ffc285")],
		["town_shrine_1", "Aoi", "Shrine Attendant", "cloud_shrine_attendant", Vector3(58.4, 0.04, -2.70), 2.2, "Archivist Lyra waits ahead by the sacred archive pavilion.", Color("#ffe8c7")],
		["town_scholar_1", "Master Haru", "Cloud Scholar", "cloud_elder_scholar", Vector3(72.6, 0.04, -2.76), 2.6, "Before the Spire fell, cities like Cloudhaven touched the sun.", Color("#d4e8bf")],
		["town_sakura_2", "Mei", "Bathhouse Guest", "cloud_kimono_sakura", Vector3(83.8, 0.04, -2.66), 3.0, "Warm cedar steam from the sky-bathhouse clears every sorrow.", Color("#ffd6e5")],
		["town_lantern_2", "Sora-Maru", "Mask Artisan", "cloud_lantern_bearer", Vector3(95.4, 0.04, -2.62), 2.0, "Beware the Spirit Pond east of here — cursed masks stir by the Torii.", Color("#ffcf87")],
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


# ==============================================================================
# ARCHITECTURAL & NATURAL BUILDER HELPERS (ZERO SPHERE TREES!)
# ==============================================================================
func _spawn_sakura_or_maple_tree(tname: String, pos: Vector3, height: float, style: String) -> void:
	## Painterly pixel-PBR Japanese Sakura, Crimson Maple, or Black Pine tree:
	## Sculpted dark gnarled bark trunk + angled asymmetric branching boughs +
	## multi-layered crossed alpha-cutout painted blossom/leaf cluster cards (ZERO spheres!).
	var tr := Node3D.new()
	tr.name = tname
	tr.position = pos
	_backdrop_root.add_child(tr)

	var lean := sin(pos.x * 0.73) * 6.5
	var trunk_h := height * 0.52
	# Flared lower trunk + angled upper trunk segment
	_create_tapered_cyl("TrunkLow", 0.21, 0.36, trunk_h * 0.58, Vector3(0.0, trunk_h * 0.28, 0.0), Vector3(0.0, 0.0, lean * 0.6), _bark_mat, tr)
	_create_tapered_cyl("TrunkUp", 0.12, 0.22, trunk_h * 0.52, Vector3(-sin(deg_to_rad(lean)) * 0.35, trunk_h * 0.76, 0.0), Vector3(0.0, 0.0, lean * 1.15), _bark_mat, tr)

	# 4 Asymmetric angled sculptural boughs reaching outward into the blossom crown
	var bough_defs := [
		[Vector3(-0.78, trunk_h * 0.94, 0.15), Vector3(6.0, 0.0, 44.0), height * 0.32],
		[Vector3(0.82, trunk_h * 0.98, -0.10), Vector3(-5.0, 0.0, -42.0), height * 0.34],
		[Vector3(-0.35, trunk_h * 1.14, 0.30), Vector3(14.0, 0.0, 22.0), height * 0.25],
		[Vector3(0.40, trunk_h * 1.16, -0.22), Vector3(-12.0, 0.0, -24.0), height * 0.24],
	]
	for bi in range(bough_defs.size()):
		var bd: Array = bough_defs[bi]
		_create_tapered_cyl("Bough_%d" % bi, 0.055, 0.12, float(bd[2]), bd[0] as Vector3, bd[1] as Vector3, _bark_mat, tr)

	# Select painterly alpha-cutout foliage card material pool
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
		# Crossed pair per cluster so silhouettes stay lush, airy, and dimensional from every angle!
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
	## Authentic 2-story Japanese Machiya wooden townhouse with Shikkui plaster walls,
	## dark cedar kigumi framing, curved Kawara eaves, warm glowing Shoji lattice windows,
	## cloth Noren doorway curtain & hanging warm paper Chochin lanterns.
	var m := Node3D.new()
	m.name = mname
	m.position = pos
	_world_root.add_child(m)

	var depth := 4.0
	var f1_h := 3.15
	var f2_h := 2.75

	# Stone foundation plinth
	_create_visual_box("Plinth", Vector3(width + 0.25, 0.34, depth + 0.25), Vector3(0.0, 0.17, 0.0), _stone_wall_mat, m)

	# Ground Floor (dark cedar storefront + warm Shoji sliding doors + cloth Noren)
	_create_visual_box("F1_Body", Vector3(width, f1_h, depth), Vector3(0.0, 0.34 + f1_h * 0.5, 0.0), _cedar_dark_mat, m)
	# Corner & center cedar posts
	for px in [-width * 0.48, -width * 0.18, width * 0.18, width * 0.48]:
		_create_visual_box("Post_%d" % int(px * 10), Vector3(0.22, f1_h, 0.22), Vector3(px, 0.34 + f1_h * 0.5, depth * 0.50), _cedar_warm_mat, m)
	# Warm glowing Shoji sliding doors across storefront
	_create_visual_box("F1_ShojiL", Vector3(width * 0.28, 2.15, 0.14), Vector3(-width * 0.33, 1.50, depth * 0.502), _shoji_warm_mat, m)
	_create_visual_box("F1_ShojiC", Vector3(width * 0.28, 2.25, 0.14), Vector3(0.0, 1.52, depth * 0.502), _shoji_amber_mat, m)
	_create_visual_box("F1_ShojiR", Vector3(width * 0.28, 2.15, 0.14), Vector3(width * 0.33, 1.50, depth * 0.502), _shoji_warm_mat, m)

	# Split cloth Noren curtain over shop entrance
	var noren := MeshInstance3D.new()
	var nq := QuadMesh.new()
	nq.size = Vector2(2.05, 1.08)
	noren.mesh = nq
	noren.material_override = _noren_mats.get(noren_kind, _noren_mats["tea"])
	noren.position = Vector3(0.0, 2.12, depth * 0.54)
	noren.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(noren)

	# Lower storefront pent Kawara eave + warm hanging Chochin lanterns
	_spawn_kawara_eave(m, Vector3(0.0, 3.55, 0.45), width + 1.15, depth + 1.35, 0.36)
	_spawn_hanging_chochin(m, Vector3(-width * 0.34, 2.95, depth * 0.62), true)
	_spawn_hanging_chochin(m, Vector3(width * 0.34, 2.95, depth * 0.62), false)

	# Second Story (white Shikkui plaster + dark cedar beams + upper Shoji windows + optional veranda)
	if floors >= 2:
		var f2_y := 3.68 + f2_h * 0.5
		_create_visual_box("F2_Body", Vector3(width * 0.94, f2_h, depth * 0.92), Vector3(0.0, f2_y, -0.10), _shikkui_plaster_mat, m)
		for wx in [-width * 0.24, width * 0.24]:
			_create_visual_box("F2_Shoji_%d" % int(wx * 10), Vector3(width * 0.34, 1.58, 0.14), Vector3(wx, f2_y + 0.05, depth * 0.455), _shoji_warm_mat, m)
		if has_balcony:
			_create_visual_box("BalFloor", Vector3(width * 0.88, 0.12, 0.72), Vector3(0.0, 3.82, depth * 0.52), _cedar_warm_mat, m)
			_create_visual_box("BalTop", Vector3(width * 0.88, 0.08, 0.10), Vector3(0.0, 4.48, depth * 0.84), _vermilion_mat, m)
			for bx in [-width * 0.40, -width * 0.14, width * 0.14, width * 0.40]:
				_create_visual_box("BalP_%d" % int(bx * 10), Vector3(0.10, 0.68, 0.10), Vector3(bx, 4.16, depth * 0.84), _cedar_dark_mat, m)
		# Main curved upper Kawara roof + ridge cap
		_spawn_kawara_eave(m, Vector3(0.0, 6.48, -0.10), width + 1.65, depth + 1.65, 0.52)
		_create_visual_box("RoofRidge", Vector3(width + 0.55, 0.34, 0.42), Vector3(0.0, 7.12, -0.10), _kawara_shrine_mat, m)


func _spawn_market_stall(sname: String, pos: Vector3, noren_kind: String, sign_text: String) -> void:
	## Bustling anime street stall (Ramen / Matcha Tea / Kitsune Masks) with cedar frame,
	## curved Kawara awning, split cloth Noren curtain, warm lantern & stacked wooden counter!
	var st := Node3D.new()
	st.name = sname
	st.position = pos
	_world_root.add_child(st)

	var sw := 4.4
	var sd := 2.1
	# Timber corner posts
	for cx in [-sw * 0.46, sw * 0.46]:
		for cz in [-sd * 0.45, sd * 0.45]:
			_create_visual_box("StPost_%d_%d" % [int(cx * 10), int(cz * 10)], Vector3(0.18, 2.85, 0.18), Vector3(cx, 1.425, cz), _cedar_dark_mat, st)
	# Counter & glowing warm rear Shoji screen
	_create_visual_box("StCounter", Vector3(sw * 0.92, 0.98, 0.72), Vector3(0.0, 0.49, 0.48), _cedar_warm_mat, st)
	_create_visual_box("StCounterTop", Vector3(sw * 0.98, 0.10, 0.88), Vector3(0.0, 1.00, 0.50), _vermilion_mat, st)
	_create_visual_box("StBackShoji", Vector3(sw * 0.88, 2.35, 0.14), Vector3(0.0, 1.45, -sd * 0.44), _shoji_amber_mat, st)

	# Split cloth Noren curtain hanging beneath front eave
	var noren := MeshInstance3D.new()
	var nq := QuadMesh.new()
	nq.size = Vector2(3.65, 0.96)
	noren.mesh = nq
	noren.material_override = _noren_mats.get(noren_kind, _noren_mats["ramen"])
	noren.position = Vector3(0.0, 2.28, 0.92)
	noren.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	st.add_child(noren)

	# Pitched Kawara stall roof + glowing Chochin lanterns + crisp carved wooden signboard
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
	## Sculpted Japanese Kawara tiled roof with upturned corner wings & warm timber soffit!
	var eave := Node3D.new()
	eave.position = center
	parent.add_child(eave)
	_create_visual_box("Soffit", Vector3(width * 0.94, 0.12, depth * 0.92), Vector3(0.0, -height * 0.25, 0.0), _cedar_warm_mat, eave)
	_create_visual_box("RoofMain", Vector3(width, height * 0.65, depth), Vector3(0.0, 0.08, 0.0), _kawara_roof_mat, eave)
	_create_visual_box("RoofUpper", Vector3(width * 0.82, height * 0.55, depth * 0.72), Vector3(0.0, height * 0.56, 0.0), _kawara_shrine_mat, eave)
	# Iconic Japanese upturned corner eaves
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
	## Overhead festoon string of warm glowing red-and-cream Chochin paper lanterns!
	var rope_mat := _dark_iron_mat
	for i in range(count + 1):
		var t0 := float(i) / float(count + 1)
		var t1 := float(i + 1) / float(count + 1)
		var tm := (t0 + t1) * 0.5
		var pos0 := p_a.lerp(p_b, t0) - Vector3(0.0, sin(t0 * PI) * sag_max, 0.0)
		var pos1 := p_a.lerp(p_b, t1) - Vector3(0.0, sin(t1 * PI) * sag_max, 0.0)
		var rope := _create_visual_box("LanternRope_%d" % i, Vector3(pos0.distance_to(pos1) + 0.05, 0.035, 0.035), (pos0 + pos1) * 0.5, rope_mat, _world_root)
		rope.look_at(pos1, Vector3.UP)
		rope.rotate_object_local(Vector3.UP, PI * 0.5)
		rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		if i < count:
			var lpos := p_a.lerp(p_b, float(i + 1) / float(count + 1)) - Vector3(0.0, sin((float(i + 1) / float(count + 1)) * PI) * sag_max + 0.30, 0.0)
			_spawn_hanging_chochin(_world_root, lpos, (i % 2 == 0))
			if i % 3 == 1:
				var lgt := OmniLight3D.new()
				lgt.light_color = Color("#ffbd6b")
				lgt.light_energy = 0.52
				lgt.omni_range = 6.5
				lgt.light_volumetric_fog_energy = 0.0
				lgt.position = lpos + Vector3(0.0, -0.35, 0.9)
				_world_root.add_child(lgt)


func _spawn_return_torii_gate(pos: Vector3) -> void:
	## Grand Vermilion Torii Arrival Gate beside the Outskirts return portal (X = -6.0)
	var gate := _spawn_torii_gate("OutskirtsReturnToriiGate", pos, 4.4, 5.4, true, -12.0)

	# Crisp dark-cedar & gold-lettered wooden header plaque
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

	# Golden sunlit portal shimmer halo beneath the Torii gate
	var halo_mat := ShaderMaterial.new()
	halo_mat.shader = BEAM_SHADER
	halo_mat.set_shader_parameter("beam_color", Color("#ffe496"))
	halo_mat.set_shader_parameter("beam_opacity", 0.24)
	halo_mat.set_shader_parameter("beam_intensity", 1.18)
	halo_mat.set_shader_parameter("half_height", 2.35)
	halo_mat.set_shader_parameter("fresnel_power", 1.65)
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


func _spawn_torii_gate(gname: String, pos: Vector3, span: float, height: float, with_lanterns: bool, rot_y_deg: float) -> Node3D:
	## Authentic Japanese Myojin Vermilion Torii Gate with black stone Nemaki bases,
	## tapered vermilion Hashira pillars, Nuki tie-beam, curved Kasagi & black-slate Shimaki lintel!
	var g := Node3D.new()
	g.name = gname
	g.position = pos
	g.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	_world_root.add_child(g)

	var half_w := span * 0.5
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var px := side * half_w
		# Black stone nemaki column foot
		_create_tapered_cyl("Nemaki_%d" % int(side), 0.26, 0.34, 0.58, Vector3(px, 0.29, 0.0), Vector3.ZERO, _dark_iron_mat, g)
		# Slightly inward-battered vermilion column (Hashira)
		_create_tapered_cyl("Hashira_%d" % int(side), 0.19, 0.25, height * 0.86, Vector3(px - side * 0.06, height * 0.46, 0.0), Vector3(0.0, 0.0, side * 2.2), _vermilion_mat, g)

	# Lower tie-beam (Nuki) extending past both columns
	_create_visual_box("NukiBeam", Vector3(span + 1.35, 0.28, 0.26), Vector3(0.0, height * 0.78, 0.0), _vermilion_mat, g)
	# Central vertical strut (Gakuzuka) with gold shrine tablet
	_create_visual_box("Gakuzuka", Vector3(0.46, height * 0.16, 0.22), Vector3(0.0, height * 0.87, 0.0), _cedar_dark_mat, g)
	_create_visual_box("GakuzukaGold", Vector3(0.32, height * 0.11, 0.25), Vector3(0.0, height * 0.87, 0.0), _gold_brass_mat, g)

	# Upper lintel (Shimaki vermilion + Kasagi dark slate cap with upturned wings!)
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
	## Traditional carved granite Japanese Toro garden stone lantern with warm amber core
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
	light.light_color = Color("#ffd580")
	light.light_energy = 0.44
	light.omni_range = 5.0
	light.light_volumetric_fog_energy = 0.0
	light.position = Vector3(0.0, 1.44, 0.48)
	l.add_child(light)


func _spawn_guardian_fox_statue(fname: String, pos: Vector3, facing_right: bool) -> void:
	## Mossy carved granite Inari Guardian Fox (Kitsune) / Komainu statue with sacred vermilion bib!
	var f := Node3D.new()
	f.name = fname
	f.position = pos
	f.rotation_degrees.y = 18.0 if facing_right else -18.0
	_world_root.add_child(f)

	# Stepped mossy stone pedestal
	_create_visual_box("FoxPedLow", Vector3(0.92, 0.34, 0.84), Vector3(0.0, 0.17, 0.0), _stone_wall_mat, f)
	_create_visual_box("FoxPedTop", Vector3(0.74, 0.56, 0.68), Vector3(0.0, 0.62, 0.0), _stone_shrine_mat, f)
	# Seated sculpted fox body, chest, proud snout, pointed ears & upright bushy stone tail
	_create_tapered_cyl("FoxBody", 0.18, 0.26, 0.76, Vector3(0.0, 1.28, -0.02), Vector3(8.0, 0.0, 0.0), _stone_shrine_mat, f)
	_create_visual_box("FoxBib", Vector3(0.32, 0.28, 0.08), Vector3(0.0, 1.38, 0.20), _vermilion_mat, f)
	_create_visual_box("FoxHead", Vector3(0.28, 0.24, 0.36), Vector3(0.0, 1.74, 0.08), _stone_shrine_mat, f)
	_create_tapered_cyl("FoxSnout", 0.04, 0.10, 0.22, Vector3(0.0, 1.71, 0.30), Vector3(90.0, 0.0, 0.0), _stone_shrine_mat, f)
	for sx in [-0.10, 0.10]:
		_create_tapered_cyl("FoxEar_%d" % int(sx * 10), 0.02, 0.065, 0.24, Vector3(sx, 1.94, 0.04), Vector3(0.0, 0.0, -sx * 85.0), _stone_shrine_mat, f)
	_create_tapered_cyl("FoxTail", 0.10, 0.18, 0.78, Vector3(0.0, 1.35, -0.26), Vector3(-24.0, 0.0, 0.0), _stone_shrine_mat, f)


func _spawn_wooden_notice_board(pos: Vector3) -> void:
	## Traditional Japanese Kousatsuba roofed wooden notice board
	var nb := Node3D.new()
	nb.name = "WoodenNoticeBoard"
	nb.position = pos
	_world_root.add_child(nb)
	for sx in [-0.82, 0.82]:
		_create_visual_box("NBPost_%d" % int(sx * 10), Vector3(0.14, 2.25, 0.14), Vector3(sx, 1.125, 0.0), _cedar_dark_mat, nb)
	_create_visual_box("NBPanel", Vector3(1.58, 0.96, 0.10), Vector3(0.0, 1.48, 0.0), _cedar_warm_mat, nb)
	# Paper scrolls pinned onto the notice board
	for px in [-0.42, 0.02, 0.44]:
		_create_visual_box("NBScroll_%d" % int(px * 10), Vector3(0.32, 0.48, 0.04), Vector3(px, 1.48, 0.06), _lantern_cream_mat, nb)
	_spawn_kawara_eave(nb, Vector3(0.0, 2.30, 0.0), 2.15, 0.88, 0.24)


func _spawn_sake_barrel_stack(pos: Vector3) -> void:
	## Stacked traditional cedar Komodaru sake & tea barrels wrapped in ivory straw bands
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


# ==============================================================================
# PART 4: ZONE-4 HARMONIZED ENEMIES (SPIRIT LANTERN WISPS & SHRINE RONIN)
# ==============================================================================
func _spawn_spirit_lantern_wisp(enemy_id: String, pos: Vector3) -> void:
	var wisp := ENEMY_DRONE_SCRIPT.new() as EnemyDrone
	wisp.name = "CloudhavenSpiritWisp_%s" % enemy_id
	wisp.enemy_archetype = "spirit_wisp"
	wisp.position = pos
	_entities_root.add_child(wisp)
	wisp.set_patrol_bounds(POND_CLAMP_MIN_X, POND_CLAMP_MAX_X)
	wisp.add_to_group("eden_trespassers")
	wisp.set_meta("eden_enemy_id", enemy_id)
	if wisp.health != null:
		wisp.health.died.connect(func() -> void: _on_eden_trespasser_died(enemy_id, wisp.global_position), CONNECT_ONE_SHOT)


func _spawn_shrine_ronin(enemy_id: String, pos: Vector3) -> void:
	var ronin := ENEMY_ENFORCER_SCRIPT.new() as EnemyEnforcer
	ronin.name = "CloudhavenShrineRonin_%s" % enemy_id
	ronin.enemy_archetype = "shrine_ronin"
	ronin.position = pos
	_entities_root.add_child(ronin)
	ronin.set_patrol_bounds(POND_CLAMP_MIN_X, POND_CLAMP_MAX_X)
	ronin.add_to_group("eden_trespassers")
	ronin.set_meta("eden_enemy_id", enemy_id)
	if ronin.health != null:
		ronin.health.died.connect(func() -> void: _on_eden_trespasser_died(enemy_id, ronin.global_position), CONNECT_ONE_SHOT)


func _on_eden_trespasser_died(enemy_id: String, world_pos: Vector3) -> void:
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("register_eden_trespasser_purged"):
		qm.call("register_eden_trespasser_purged", enemy_id, world_pos)


# ==============================================================================
# AMBIENT SAKURA PETALS, GOLDEN POLLEN & RESONANCE ALTAR PULSE VFX (ZERO RAIN!)
# ==============================================================================
func _build_ambient_sanctuary_particles() -> void:
	if DisplayServer.get_name() == "headless":
		return

	# 1. Drifting pink-white Sakura petals across Sub-Zones 1 & 2 (X = -10..+105)
	var petals := GPUParticles3D.new()
	petals.name = "CloudhavenSakuraPetals"
	petals.amount = 165
	petals.lifetime = 6.8
	petals.preprocess = 5.0
	petals.visibility_aabb = AABB(Vector3(-64, -4, -14), Vector3(128, 20, 24))
	var pproc := ParticleProcessMaterial.new()
	pproc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pproc.emission_box_extents = Vector3(58.0, 5.5, 7.5)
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
	pmat.albedo_color = Color("#ffdae7")
	pmat.emission_enabled = true
	pmat.emission = Color("#ffc8dc")
	pmat.emission_energy_multiplier = 0.45
	pmesh.material = pmat
	petals.draw_pass_1 = pmesh
	petals.position = Vector3(45.0, 5.8, -2.5)
	_vfx_root.add_child(petals)

	# 2. Floating golden sunlit pollen & shrine embers across Sub-Zones 2..4 (X = +60..+182)
	var pollen := GPUParticles3D.new()
	pollen.name = "CloudhavenGoldenPollen"
	pollen.amount = 140
	pollen.lifetime = 5.2
	pollen.preprocess = 4.0
	pollen.visibility_aabb = AABB(Vector3(-68, -4, -16), Vector3(136, 18, 28))
	var gproc := ParticleProcessMaterial.new()
	gproc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	gproc.emission_box_extents = Vector3(62.0, 4.2, 8.0)
	gproc.direction = Vector3(0.15, 0.45, 0.05)
	gproc.spread = 55.0
	gproc.gravity = Vector3(0.0, 0.06, 0.0)
	gproc.initial_velocity_min = 0.14
	gproc.initial_velocity_max = 0.36
	pollen.process_material = gproc
	var gmesh := QuadMesh.new()
	gmesh.size = Vector2(0.09, 0.09)
	var gmat := StandardMaterial3D.new()
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	gmat.albedo_color = Color("#fff2b3")
	gmat.emission_enabled = true
	gmat.emission = Color("#ffe078")
	gmat.emission_energy_multiplier = 1.65
	gmesh.material = gmat
	pollen.draw_pass_1 = gmesh
	pollen.position = Vector3(122.0, 3.2, -3.5)
	_vfx_root.add_child(pollen)

	# 3. Cascading sunlit pink-and-gold Sakura petals swirling down from the Colossal Sakura Sky-Tree (X = +172)
	var sky_petals := GPUParticles3D.new()
	sky_petals.name = "SkyTreeCascadingPetals"
	sky_petals.amount = 135
	sky_petals.lifetime = 7.4
	sky_petals.preprocess = 5.0
	sky_petals.visibility_aabb = AABB(Vector3(-16, -2, -12), Vector3(32, 22, 22))
	var sproc := ParticleProcessMaterial.new()
	sproc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sproc.emission_box_extents = Vector3(10.5, 2.2, 4.8)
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
	spmat.albedo_color = Color("#ffe3ee")
	spmat.emission_enabled = true
	spmat.emission = Color("#ffd9a8")
	spmat.emission_energy_multiplier = 0.68
	smesh.material = spmat
	sky_petals.draw_pass_1 = smesh
	sky_petals.position = Vector3(172.0, 12.2, -3.6)
	_vfx_root.add_child(sky_petals)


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
	rmat.albedo_color = Color(1.0, 0.92, 0.56, 0.90)
	rmat.emission_enabled = true
	rmat.emission = Color("#ffe578")
	rmat.emission_energy_multiplier = 2.4 if newly_blessed else 1.6
	ring_mi.material_override = rmat
	ring_mi.position = world_pos + Vector3(0.0, 0.35, 0.0)
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vfx_root.add_child(ring_mi)

	var flash := OmniLight3D.new()
	flash.light_color = Color("#fff0a8")
	flash.light_energy = 5.5 if newly_blessed else 3.2
	flash.omni_range = 18.0
	flash.light_volumetric_fog_energy = 0.0
	flash.position = world_pos + Vector3(0.0, 2.2, 0.6)
	_vfx_root.add_child(flash)

	_pulse_waves.append({
		"ring": ring_mi,
		"mat": rmat,
		"light": flash,
		"age": 0.0,
		"duration": 1.65 if newly_blessed else 1.15,
		"max_scale": 9.5 if newly_blessed else 6.0,
		"start_energy": flash.light_energy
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

	# Gentle cloud bank drift
	for dc in _drifting_clouds:
		var node := dc["node"] as Node3D
		if node != null and is_instance_valid(node):
			var ph := float(dc["phase"])
			node.position.x = float(dc["base_x"]) + sin(_fx_time * 0.08 * float(dc["speed"]) + ph) * 3.2
			node.position.y = float(dc["base_y"]) + sin(_fx_time * 0.22 + ph) * 0.22

	# Soaring distant horizon birds
	for sb in _sky_birds:
		var bnode := sb["node"] as Node3D
		if bnode != null and is_instance_valid(bnode):
			var base: Vector3 = sb["base"]
			var ph := float(sb["phase"])
			var dx := fmod(_fx_time * float(sb["speed"]) + ph * 8.0, 260.0) - 40.0
			bnode.position = Vector3(dx, base.y + sin(_fx_time * 1.4 + ph) * 0.65, base.z)

	# Drifting distant glowing sky-lanterns
	for sl in _sky_lanterns:
		var lnode := sl["node"] as Node3D
		if lnode != null and is_instance_valid(lnode):
			var base: Vector3 = sl["base"]
			var ph := float(sl["phase"])
			lnode.position = base + Vector3(sin(_fx_time * 0.35 + ph) * 0.9, sin(_fx_time * 0.55 + ph) * 0.55, 0.0)

	# Floating glowing Ofuda shrine talismans in Sub-Zone 3
	for fo in _floating_ofuda:
		var fnode := fo["node"] as Node3D
		if fnode != null and is_instance_valid(fnode):
			var base: Vector3 = fo["base"]
			var ph := float(fo["phase"])
			fnode.position.y = base.y + sin(_fx_time * 1.65 + ph) * 0.16
			fnode.rotation_degrees.z = sin(_fx_time * 1.35 + ph) * 7.0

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
	cname: String,
	top_rad: float,
	bot_rad: float,
	height: float,
	pos: Vector3,
	rot_deg: Vector3,
	mat: Material,
	parent: Node = null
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
