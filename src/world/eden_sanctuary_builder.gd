class_name EdenSanctuaryBuilder
extends Node3D

## Builds Phase 8 standalone fantasy-paradise zone — "VERDANT SANCTUARY" (200m, X: -15 .. +185):
## 1. Sub-Zone 1 (X: -15..+45): Blossom Gate & Sunlit Brook
##    - Matching Return Archway to Golden-Hour Outskirts (X=-6.0)
##    - Mossy limestone flagstones, ancient stone lanterns, wildflowers & blossom trees
##    - Arched timber-and-stone footbridge spanning a sparkling turquoise brook (X=+16..+28)
##    - Drifting golden pollen & pink-white blossom petals
## 2. Sub-Zone 2 (X: +45..+105): Solarpunk Ruins & Floating Crystal Grove
##    - Towering weathered pale-marble archways draped in hanging glowing vines
##    - Gently bobbing levitating turquoise-gold crystal monoliths
##    - Cascading background waterfall cliff (Z=-13..-22) with misty sunlit spray
##    - Pixel-art NPC Archivist Lyra (X=+64.0) beside an overgrown ancient data-shrine
## 3. Sub-Zone 3 (X: +105..+152): Spirit Pond & Corrupted Intrusion
##    - Wide mirror-like reflective Spirit Pond (Z<=-2.5) with sunken ruins, lily pads & spirit fireflies
##    - Two interactive Old World Memory Plinths (X=+116.0 & X=+142.0)
##    - Localized rogue intrusion (2 Syndicate Recon Drones + 1 Corrupted Enforcer, strictly clamped X=112..148)
## 4. Sub-Zone 4 (X: +152..+185): The Colossal Sky-Tree & Resonance Altar
##    - Majestic multi-tiered ancient Luminous Sky-Tree with gnarled bark trunk, radiant emerald-gold canopy,
##      cascading sunlit petals & angled volumetric golden sunbeam shafts
##    - Interactive Resonance Altar (X=+172.0) framed by glowing stone runic rings & healing-wave pulse VFX

signal npc_dialogue_requested(npc: Node3D)

const ENEMY_ENFORCER_SCRIPT := preload("res://src/entities/enemies/enemy_enforcer.gd")
const ENEMY_DRONE_SCRIPT := preload("res://src/entities/enemies/enemy_drone.gd")
const NPC_CONTACT_SCRIPT := preload("res://src/entities/npcs/npc_contact.gd")

const WATER_SHADER := preload("res://shaders/sanctuary_water.gdshader")
const FOLIAGE_SHADER := preload("res://shaders/sanctuary_foliage.gdshader")
const STONE_SHADER := preload("res://shaders/sanctuary_stone.gdshader")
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

var _stone_flagstone_mat: ShaderMaterial
var _stone_ruin_mat: ShaderMaterial
var _stone_cliff_mat: ShaderMaterial
var _brook_water_mat: ShaderMaterial
var _waterfall_mat: ShaderMaterial
var _pond_water_mat: ShaderMaterial
var _foliage_emerald_mat: ShaderMaterial
var _foliage_blossom_mat: ShaderMaterial
var _foliage_skytree_mat: ShaderMaterial
var _foliage_vine_mat: ShaderMaterial
var _meadow_mat: StandardMaterial3D
var _meadow_rich_mat: StandardMaterial3D
var _timber_mat: StandardMaterial3D
var _bark_mat: StandardMaterial3D
var _sap_gold_mat: StandardMaterial3D
var _crystal_mat: StandardMaterial3D
var _gold_ring_mat: StandardMaterial3D
var _lantern_glow_mat: StandardMaterial3D
var _tuft_mats: Array[ShaderMaterial] = []

var _floating_monoliths: Array[Dictionary] = []
var _spirit_orbs: Array[Dictionary] = []
var _shrine_holo_pivot: Node3D = null
var _pulse_waves: Array[Dictionary] = []
var _fx_time: float = 0.0


func build_sanctuary() -> Vector3:
	PixelArtFactory.ensure_initialized()

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_floating_monoliths.clear()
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
	_build_corridor_bounds_and_ground()
	_build_valley_panorama_backdrop()
	_build_subzone_1_blossom_gate_and_brook()
	_build_subzone_2_solarpunk_ruins_and_crystals()
	_build_subzone_3_spirit_pond_and_intrusion()
	_build_subzone_4_skytree_and_resonance_altar()
	_build_foreground_blossom_silhouettes()
	_build_ambient_sanctuary_particles()
	_register_spawn_markers()

	return Vector3(-3.2, 0.05, -0.3)


func _init_materials() -> void:
	_stone_flagstone_mat = ShaderMaterial.new()
	_stone_flagstone_mat.shader = STONE_SHADER
	_stone_flagstone_mat.set_shader_parameter("limestone_color", Color("#c7baa0"))
	_stone_flagstone_mat.set_shader_parameter("weathered_color", Color("#7c7560"))
	_stone_flagstone_mat.set_shader_parameter("moss_color", Color("#2a6334"))
	_stone_flagstone_mat.set_shader_parameter("moss_amount", 0.46)
	_stone_flagstone_mat.set_shader_parameter("rune_intensity", 0.32)
	_stone_flagstone_mat.set_shader_parameter("block_scale", 1.15)
	_stone_flagstone_mat.set_shader_parameter("mortar_strength", 0.72)

	_stone_ruin_mat = ShaderMaterial.new()
	_stone_ruin_mat.shader = STONE_SHADER
	_stone_ruin_mat.set_shader_parameter("limestone_color", Color("#c9bda4"))
	_stone_ruin_mat.set_shader_parameter("weathered_color", Color("#736d5b"))
	_stone_ruin_mat.set_shader_parameter("moss_color", Color("#255e31"))
	_stone_ruin_mat.set_shader_parameter("moss_amount", 0.56)
	_stone_ruin_mat.set_shader_parameter("rune_intensity", 0.82)
	_stone_ruin_mat.set_shader_parameter("block_scale", 0.80)
	_stone_ruin_mat.set_shader_parameter("mortar_strength", 0.75)

	_stone_cliff_mat = ShaderMaterial.new()
	_stone_cliff_mat.shader = STONE_SHADER
	_stone_cliff_mat.set_shader_parameter("limestone_color", Color("#64705e"))
	_stone_cliff_mat.set_shader_parameter("weathered_color", Color("#3b4639"))
	_stone_cliff_mat.set_shader_parameter("moss_color", Color("#24572f"))
	_stone_cliff_mat.set_shader_parameter("moss_amount", 0.76)
	_stone_cliff_mat.set_shader_parameter("rune_intensity", 0.0)
	_stone_cliff_mat.set_shader_parameter("block_scale", 0.42)
	_stone_cliff_mat.set_shader_parameter("mortar_strength", 0.0)

	_brook_water_mat = ShaderMaterial.new()
	_brook_water_mat.shader = WATER_SHADER
	_brook_water_mat.set_shader_parameter("shallow_color", Color(0.10, 0.68, 0.66, 0.88))
	_brook_water_mat.set_shader_parameter("deep_color", Color(0.04, 0.34, 0.48, 0.95))
	_brook_water_mat.set_shader_parameter("flow_dir", Vector2(0.06, 0.42))
	_brook_water_mat.set_shader_parameter("ripple_scale", 2.25)
	_brook_water_mat.set_shader_parameter("foam_edge_width", 0.12)
	_brook_water_mat.set_shader_parameter("mirror_clarity", 0.78)

	_waterfall_mat = ShaderMaterial.new()
	_waterfall_mat.shader = WATER_SHADER
	_waterfall_mat.set_shader_parameter("shallow_color", Color(0.28, 0.82, 0.86, 0.90))
	_waterfall_mat.set_shader_parameter("deep_color", Color(0.09, 0.50, 0.66, 0.94))
	_waterfall_mat.set_shader_parameter("is_waterfall", 1.0)
	_waterfall_mat.set_shader_parameter("ripple_scale", 1.75)
	_waterfall_mat.set_shader_parameter("foam_edge_width", 0.14)

	_pond_water_mat = ShaderMaterial.new()
	_pond_water_mat.shader = WATER_SHADER
	_pond_water_mat.set_shader_parameter("shallow_color", Color(0.11, 0.64, 0.64, 0.92))
	_pond_water_mat.set_shader_parameter("deep_color", Color(0.04, 0.26, 0.40, 0.97))
	_pond_water_mat.set_shader_parameter("sky_reflect_tint", Color(0.76, 0.90, 0.95, 1.0))
	_pond_water_mat.set_shader_parameter("flow_dir", Vector2(0.06, 0.04))
	_pond_water_mat.set_shader_parameter("ripple_scale", 1.25)
	_pond_water_mat.set_shader_parameter("ripple_strength", 0.055)
	_pond_water_mat.set_shader_parameter("foam_edge_width", 0.065)
	_pond_water_mat.set_shader_parameter("mirror_clarity", 0.92)

	_foliage_emerald_mat = ShaderMaterial.new()
	_foliage_emerald_mat.shader = FOLIAGE_SHADER
	_foliage_emerald_mat.set_shader_parameter("base_color", Color("#174d2c"))
	_foliage_emerald_mat.set_shader_parameter("tip_color", Color("#47a34b"))
	_foliage_emerald_mat.set_shader_parameter("blossom_tint", Color("#e8d474"))
	_foliage_emerald_mat.set_shader_parameter("blossom_amount", 0.24)
	_foliage_emerald_mat.set_shader_parameter("sway_amount", 0.08)
	_foliage_emerald_mat.set_shader_parameter("translucency", 0.42)

	_foliage_blossom_mat = ShaderMaterial.new()
	_foliage_blossom_mat.shader = FOLIAGE_SHADER
	_foliage_blossom_mat.set_shader_parameter("base_color", Color("#c26f8b"))
	_foliage_blossom_mat.set_shader_parameter("tip_color", Color("#f7c8d8"))
	_foliage_blossom_mat.set_shader_parameter("blossom_tint", Color("#ffe9a6"))
	_foliage_blossom_mat.set_shader_parameter("blossom_amount", 0.42)
	_foliage_blossom_mat.set_shader_parameter("sway_amount", 0.095)
	_foliage_blossom_mat.set_shader_parameter("translucency", 0.48)
	_foliage_blossom_mat.set_shader_parameter("warm_emissive", 0.04)

	_foliage_skytree_mat = ShaderMaterial.new()
	_foliage_skytree_mat.shader = FOLIAGE_SHADER
	_foliage_skytree_mat.set_shader_parameter("base_color", Color("#165933"))
	_foliage_skytree_mat.set_shader_parameter("tip_color", Color("#5ec75c"))
	_foliage_skytree_mat.set_shader_parameter("blossom_tint", Color("#f7cc5c"))
	_foliage_skytree_mat.set_shader_parameter("blossom_amount", 0.50)
	_foliage_skytree_mat.set_shader_parameter("sway_amount", 0.10)
	_foliage_skytree_mat.set_shader_parameter("translucency", 0.54)
	_foliage_skytree_mat.set_shader_parameter("warm_emissive", 0.08)

	_foliage_vine_mat = ShaderMaterial.new()
	_foliage_vine_mat.shader = FOLIAGE_SHADER
	_foliage_vine_mat.set_shader_parameter("base_color", Color("#175434"))
	_foliage_vine_mat.set_shader_parameter("tip_color", Color("#52cf85"))
	_foliage_vine_mat.set_shader_parameter("blossom_tint", Color("#ffe485"))
	_foliage_vine_mat.set_shader_parameter("blossom_amount", 0.30)
	_foliage_vine_mat.set_shader_parameter("wind_speed", 1.55)
	_foliage_vine_mat.set_shader_parameter("sway_amount", 0.10)
	_foliage_vine_mat.set_shader_parameter("warm_emissive", 0.12)

	# Rich dappled sunlit meadow terrain texture (NoiseTexture2D albedo + bump, zero plastic flatness!)
	var meadow_noise := FastNoiseLite.new()
	meadow_noise.seed = 8041
	meadow_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	meadow_noise.frequency = 0.045
	meadow_noise.fractal_octaves = 4
	var meadow_grad := Gradient.new()
	meadow_grad.colors = PackedColorArray([Color("#2b5c31"), Color("#3e783d"), Color("#568f46"), Color("#6b9c49")])
	meadow_grad.offsets = PackedFloat32Array([0.0, 0.38, 0.72, 1.0])
	var meadow_tex := NoiseTexture2D.new()
	meadow_tex.width = 256
	meadow_tex.height = 256
	meadow_tex.seamless = true
	meadow_tex.noise = meadow_noise
	meadow_tex.color_ramp = meadow_grad

	var meadow_bump := NoiseTexture2D.new()
	meadow_bump.width = 256
	meadow_bump.height = 256
	meadow_bump.seamless = true
	meadow_bump.as_normal_map = true
	meadow_bump.bump_strength = 4.2
	meadow_bump.noise = meadow_noise

	_meadow_mat = StandardMaterial3D.new()
	_meadow_mat.albedo_texture = meadow_tex
	_meadow_mat.normal_enabled = true
	_meadow_mat.normal_texture = meadow_bump
	_meadow_mat.normal_scale = 0.65
	_meadow_mat.uv1_triplanar = true
	_meadow_mat.uv1_scale = Vector3(0.22, 0.22, 0.22)
	_meadow_mat.roughness = 0.90
	_meadow_mat.metallic = 0.0

	_meadow_rich_mat = _meadow_mat.duplicate() as StandardMaterial3D
	_meadow_rich_mat.albedo_color = Color("#86a682")

	var bark_noise := FastNoiseLite.new()
	bark_noise.seed = 4099
	bark_noise.frequency = 0.09
	bark_noise.fractal_octaves = 4
	var bark_grad := Gradient.new()
	bark_grad.colors = PackedColorArray([Color("#332218"), Color("#4a3324"), Color("#634632")])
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
	bark_norm.bump_strength = 6.5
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

	_timber_mat = StandardMaterial3D.new()
	_timber_mat.albedo_texture = bark_tex
	_timber_mat.albedo_color = Color("#d49e6a")
	_timber_mat.uv1_triplanar = true
	_timber_mat.uv1_scale = Vector3(0.35, 0.35, 0.35)
	_timber_mat.roughness = 0.78
	_timber_mat.metallic = 0.04

	_sap_gold_mat = _make_emissive_mat(Color("#f7d674"), Color("#f0b83c"), 1.15)

	_crystal_mat = StandardMaterial3D.new()
	_crystal_mat.albedo_color = Color("#1eb8b4")
	_crystal_mat.emission_enabled = true
	_crystal_mat.emission = Color("#2ce0d4")
	_crystal_mat.emission_energy_multiplier = 0.85
	_crystal_mat.roughness = 0.14
	_crystal_mat.metallic = 0.28

	_gold_ring_mat = StandardMaterial3D.new()
	_gold_ring_mat.albedo_color = Color("#cfa03c")
	_gold_ring_mat.emission_enabled = true
	_gold_ring_mat.emission = Color("#e0ad38")
	_gold_ring_mat.emission_energy_multiplier = 0.48
	_gold_ring_mat.roughness = 0.28
	_gold_ring_mat.metallic = 0.65

	_lantern_glow_mat = _make_emissive_mat(Color("#ffe599"), Color("#f5be49"), 1.05)

	# 4 Textured alpha-cut swaying grass & wildflower tuft materials (zero smooth plastic spheres!)
	_tuft_mats.clear()
	var tuft_palettes := [
		[Color("#1b572d"), Color("#56bd58"), Color("#e8dc74"), 0.25],
		[Color("#24592c"), Color("#72c95b"), Color("#ffd966"), 0.55],
		[Color("#215931"), Color("#59b864"), Color("#ffa8c8"), 0.62],
		[Color("#144f44"), Color("#3ec9a8"), Color("#a6fff0"), 0.45],
	]
	for ti in range(tuft_palettes.size()):
		var tp: Array = tuft_palettes[ti]
		var tm := ShaderMaterial.new()
		tm.shader = FOLIAGE_SHADER
		tm.set_shader_parameter("use_texture", true)
		tm.set_shader_parameter("foliage_tex", PixelArtFactory.get_outskirts_grass_texture(ti))
		tm.set_shader_parameter("base_color", tp[0] as Color)
		tm.set_shader_parameter("tip_color", tp[1] as Color)
		tm.set_shader_parameter("blossom_tint", tp[2] as Color)
		tm.set_shader_parameter("blossom_amount", float(tp[3]))
		tm.set_shader_parameter("sway_amount", 0.095)
		tm.set_shader_parameter("translucency", 0.45)
		_tuft_mats.append(tm)


func _build_corridor_bounds_and_ground() -> void:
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

	# Playable ground slabs cleanly split around the Sunlit Brook channel (X = +17.5..+26.5)
	# Segment West: X = -18..+17.5 (width 35.5, center -0.25)
	_create_solid_block("SanctuaryGroundWest", Vector3(35.5, 1.0, 7.6), Vector3(-0.25, -0.5, 0.1), _meadow_mat)
	# Segment East: X = +26.5..+192.0 (width 165.5, center +109.25)
	_create_solid_block("SanctuaryGroundEast", Vector3(165.5, 1.0, 7.6), Vector3(109.25, -0.5, 0.1), _meadow_mat)
	# Sunken brook riverbed solid floor beneath the arched footbridge
	_create_solid_block("BrookRiverbed", Vector3(12.0, 0.6, 26.0), Vector3(22.0, -0.82, -5.0), _stone_cliff_mat)

	# Expansive meadow embankments behind & in front of the playable trail
	# North meadow left of Spirit Pond (X = -24..+105, Z = -2.6..-24)
	_create_visual_box("MeadowNorthWest", Vector3(129.0, 0.5, 22.0), Vector3(40.5, -0.28, -13.6), _meadow_rich_mat, _backdrop_root)
	# North meadow east of Spirit Pond under the Sky-Tree (X = +152..+205, Z = -2.6..-24)
	_create_visual_box("MeadowNorthEast", Vector3(53.0, 0.5, 22.0), Vector3(178.5, -0.28, -13.6), _meadow_rich_mat, _backdrop_root)
	# Far bank behind Spirit Pond (X = +100..+158, Z = -18.5..-30)
	_create_visual_box("SpiritPondFarBank", Vector3(58.0, 0.8, 12.0), Vector3(129.0, -0.20, -24.5), _meadow_rich_mat, _backdrop_root)
	# Soft sunlit foreground grassy bank (Z = +3.8..+10.5)
	_create_visual_box("MeadowSouthBank", Vector3(224.0, 0.5, 7.5), Vector3(85.0, -0.32, 7.2), _meadow_rich_mat, _backdrop_root)

	# Continuous mossy limestone flagstone trail along the playable lane (skipping bridge X=16.5..27.5)
	var fx := -11.5
	var fidx := 0
	while fx <= 180.5:
		if fx < 16.0 or fx > 28.0:
			var fw := 1.65 + float(fidx % 3) * 0.25
			var fz := -0.32 + sin(float(fidx) * 1.1) * 0.22
			var flg := _create_visual_box("Flagstone_%d" % fidx, Vector3(fw, 0.05, 1.75 + float(fidx % 2) * 0.24), Vector3(fx, 0.015, fz), _stone_flagstone_mat)
			flg.rotation_degrees.y = sin(float(fidx) * 1.7) * 4.5
			flg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx += 2.15
		fidx += 1


func _build_valley_panorama_backdrop() -> void:
	## Painterly sunlit distant emerald hills, distant ivory aqueduct silhouettes,
	## and tranquil sky-island ruins framing the entire 200m valley horizon (Z = -26..-68).
	var hill_near_mat := StandardMaterial3D.new()
	hill_near_mat.albedo_color = Color("#4a8a56")
	hill_near_mat.roughness = 0.94

	var hill_mid_mat := StandardMaterial3D.new()
	hill_mid_mat.albedo_color = Color("#5b9c76")
	hill_mid_mat.roughness = 0.96

	var hill_far_mat := StandardMaterial3D.new()
	hill_far_mat.albedo_color = Color("#7eb5a6")
	hill_far_mat.roughness = 0.98

	var ruin_far_mat := StandardMaterial3D.new()
	ruin_far_mat.albedo_color = Color("#d8e3d5")
	ruin_far_mat.roughness = 0.85

	# Rolling near-mid sunlit emerald mounds (Z = -27..-38)
	var near_hills := [
		[-18.0, 4.5, -28.0, 22.0, 7.0, 12.0],
		[8.0, 5.2, -31.0, 26.0, 8.2, 13.0],
		[38.0, 6.2, -33.0, 28.0, 9.6, 14.0],
		[118.0, 4.8, -32.0, 30.0, 7.8, 13.0],
		[152.0, 5.8, -33.0, 28.0, 9.2, 14.0],
		[188.0, 6.8, -30.0, 30.0, 10.5, 14.0],
	]
	for i in range(near_hills.size()):
		var h: Array = near_hills[i]
		var sp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 16
		sm.rings = 8
		sp.mesh = sm
		sp.material_override = hill_near_mat
		sp.position = Vector3(float(h[0]), float(h[1]) - float(h[4]) * 0.55, float(h[2]))
		sp.scale = Vector3(float(h[3]) * 0.5, float(h[4]) * 0.55, float(h[5]) * 0.5)
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_root.add_child(sp)

	# Distant painterly mountain ridges (Z = -48..-66)
	for ri in range(8):
		var rx := -30.0 + float(ri) * 34.0
		var rh := 14.0 + float((ri * 3) % 5) * 3.8
		var sp2 := MeshInstance3D.new()
		var sm2 := SphereMesh.new()
		sm2.radius = 1.0
		sm2.height = 2.0
		sm2.radial_segments = 14
		sm2.rings = 6
		sp2.mesh = sm2
		sp2.material_override = hill_mid_mat if ri % 2 == 0 else hill_far_mat
		sp2.position = Vector3(rx, rh * 0.24, -52.0 - float(ri % 3) * 6.5)
		sp2.scale = Vector3(24.0 + float(ri % 2) * 8.0, rh, 12.0)
		sp2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_root.add_child(sp2)

	# Distant ivory Solarpunk aqueduct colonnade spanning the misty valley (X = -4..+62 & +110..+156, Z = -40)
	for ax in [4.0, 16.0, 28.0, 40.0, 118.0, 130.0, 142.0]:
		var aq := _create_visual_box("FarAqueductPier_%d" % int(ax), Vector3(1.5, 11.5, 1.5), Vector3(ax, 5.75, -40.0), ruin_far_mat, _backdrop_root)
		aq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var aq_span1 := _create_visual_box("FarAqueductSpanW", Vector3(40.0, 1.4, 1.6), Vector3(22.0, 11.6, -40.0), ruin_far_mat, _backdrop_root)
	aq_span1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var aq_span2 := _create_visual_box("FarAqueductSpanE", Vector3(28.0, 1.4, 1.6), Vector3(130.0, 11.6, -40.0), ruin_far_mat, _backdrop_root)
	aq_span2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_subzone_1_blossom_gate_and_brook() -> void:
	## Sub-Zone 1 (X = -15..+45): Return Archway (X=-6.0), blossom trees, wildflowers,
	## glowing stone lanterns, sparkling turquoise brook & arched timber-and-stone footbridge.
	_spawn_return_archway(Vector3(-6.0, 0.0, -2.55))

	# Interactive return portal trigger at X = -6.0
	_spawn_prop(InteractableProp.PropKind.SANCTUARY_PORTAL, Vector3(-6.0, 0.0, -0.75), {
		"title": "RETURN TO GOLDEN-HOUR OUTSKIRTS",
		"target_zone_id": "outskirts_sanctuary_gate"
	})

	# Ancient glowing garden stone lanterns lining the sunlit trail (Z = -2.55)
	for lx in [2.5, 13.5, 30.5, 42.0]:
		_spawn_stone_lantern(Vector3(lx, 0.0, -2.55))

	# Blooming sakura & emerald sanctuary trees strictly at Z <= -3.2
	var sz1_trees := [
		[-12.5, -4.4, 5.4, true],
		[0.5, -5.2, 6.2, true],
		[8.8, -3.9, 5.0, false],
		[12.8, -7.8, 6.8, true],
		[31.8, -4.2, 5.8, true],
		[38.5, -6.5, 6.4, false],
		[43.2, -4.6, 5.2, true],
	]
	for ti in range(sz1_trees.size()):
		var t: Array = sz1_trees[ti]
		_spawn_sanctuary_tree("SZ1Tree_%d" % ti, Vector3(float(t[0]), 0.0, float(t[1])), float(t[2]), bool(t[3]))

	# Wildflower clusters & golden grass tufts along the northern shoulder (Z = -2.45..-5.5)
	for wi in range(26):
		var wx := -12.0 + float(wi) * 2.25
		if wx > 16.5 and wx < 27.5:
			continue
		var wz := -2.50 - float(wi % 4) * 0.72
		_spawn_wildflower_cluster(Vector3(wx, 0.0, wz), wi)

	# Sparkling turquoise spring brook flowing diagonally beneath the arched footbridge (X = +17..+27)
	var brook := MeshInstance3D.new()
	brook.name = "SunlitBrookWater"
	var bplane := PlaneMesh.new()
	bplane.size = Vector2(9.6, 28.0)
	bplane.subdivide_width = 12
	bplane.subdivide_depth = 20
	brook.mesh = bplane
	brook.material_override = _brook_water_mat
	brook.position = Vector3(22.0, -0.34, -5.2)
	brook.rotation_degrees.y = -8.0
	brook.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_root.add_child(brook)

	# Mossy brook river boulders & reeds framing the water banks (strictly outside playable lane)
	var bank_rocks := [
		Vector3(16.6, -0.15, -3.4), Vector3(17.2, -0.10, -6.2), Vector3(16.4, -0.15, -9.8),
		Vector3(27.4, -0.12, -3.5), Vector3(26.8, -0.10, -6.8), Vector3(27.6, -0.15, -10.5),
		Vector3(17.0, -0.18, 2.8), Vector3(27.2, -0.18, 2.9),
	]
	for ri in range(bank_rocks.size()):
		var r := MeshInstance3D.new()
		var rs := SphereMesh.new()
		rs.radius = 0.65 + float(ri % 3) * 0.22
		rs.height = 0.85
		rs.radial_segments = 10
		rs.rings = 5
		r.mesh = rs
		r.material_override = _stone_cliff_mat
		r.position = bank_rocks[ri]
		_world_root.add_child(r)

	# Arched Timber-and-Stone Footbridge (X = +16.5..+27.5, smooth walkable deck!)
	_build_arched_footbridge(22.0)

	# Bonus serene loot cache tucked near the brook landing
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(34.5, 0.0, -1.35), {
		"title": "Overgrown Traveler Chest", "scrap": 18, "credits": 75, "stims": 1
	})


func _build_arched_footbridge(center_x: float) -> void:
	var bridge := Node3D.new()
	bridge.name = "ArchedSunlitFootbridge"
	bridge.position = Vector3(center_x, 0.0, -0.38)
	_world_root.add_child(bridge)

	# Stone bridge abutments at both ends (left X=-5.4, right X=+5.4)
	for side in [-1.0, 1.0]:
		_create_visual_box("BridgeAbut_%d" % int(side), Vector3(1.5, 0.72, 3.9), Vector3(side * 5.2, -0.16, 0.0), _stone_ruin_mat, bridge)
		# Lantern finials on the back stone bollards (Z = -2.05)
		_create_visual_box("BridgePost_%d" % int(side), Vector3(0.42, 1.45, 0.42), Vector3(side * 4.85, 0.72, -1.98), _stone_ruin_mat, bridge)
		_create_visual_box("BridgeLantern_%d" % int(side), Vector3(0.24, 0.28, 0.24), Vector3(side * 4.85, 1.56, -1.98), _lantern_glow_mat, bridge)
		_create_visual_box("BridgeCap_%d" % int(side), Vector3(0.50, 0.14, 0.50), Vector3(side * 4.85, 1.76, -1.98), _stone_ruin_mat, bridge)

	# 5 smooth walkable arched deck spans with solid ramp/crest colliders (max height Y=+0.50)
	var deck_spans := [
		[-4.2, 0.14, 2.35, 8.2],
		[-2.1, 0.39, 2.25, 5.4],
		[0.0, 0.50, 2.25, 0.0],
		[2.1, 0.39, 2.25, -5.4],
		[4.2, 0.14, 2.35, -8.2],
	]
	for si in range(deck_spans.size()):
		var ds: Array = deck_spans[si]
		var sx := float(ds[0])
		var sy := float(ds[1])
		var sw := float(ds[2])
		var rot_z := float(ds[3])

		var seg_body := StaticBody3D.new()
		seg_body.name = "BridgeDeckSeg_%d" % si
		seg_body.collision_layer = 1
		seg_body.collision_mask = 0
		seg_body.position = Vector3(sx, sy - 0.12, 0.0)
		seg_body.rotation_degrees = Vector3(0.0, 0.0, rot_z)
		bridge.add_child(seg_body)
		_add_collider_box(seg_body, Vector3(sw + 0.18, 0.24, 3.85), Vector3.ZERO)

		var deck_vis := _create_visual_box("DeckPlank_%d" % si, Vector3(sw + 0.08, 0.20, 3.70), Vector3.ZERO, _timber_mat, seg_body)
		deck_vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

		# Curved stone arch rib beneath deck
		_create_visual_box("ArchRibBack_%d" % si, Vector3(sw + 0.12, 0.32, 0.32), Vector3(0.0, -0.22, -1.78), _stone_ruin_mat, seg_body)
		_create_visual_box("ArchRibFront_%d" % si, Vector3(sw + 0.12, 0.32, 0.32), Vector3(0.0, -0.22, 1.78), _stone_ruin_mat, seg_body)

		# Back timber handrail along Z = -1.96 (strictly outside playable lane)
		_create_visual_box("BackRail_%d" % si, Vector3(sw + 0.14, 0.12, 0.12), Vector3(0.0, 0.96, -1.96), _timber_mat, seg_body)
		_create_visual_box("BackPost_%d" % si, Vector3(0.12, 0.96, 0.12), Vector3(-sw * 0.42, 0.48, -1.96), _timber_mat, seg_body)


func _build_subzone_2_solarpunk_ruins_and_crystals() -> void:
	## Sub-Zone 2 (X = +45..+105): Towering weathered pale-marble archways draped in hanging
	## glowing vines, levitating turquoise-gold crystal monoliths, dramatic background waterfall
	## cliff (Z = -13..-22) with misty sunlit spray, and pixel-art Archivist Lyra (X = +64.0).

	# 4 Towering Solarpunk Marble Ruin Archways at Z <= -3.6
	_spawn_ruin_archway("SolarpunkArch_0", Vector3(50.5, 0.0, -4.0), 6.2, 4.6)
	_spawn_ruin_archway("SolarpunkArch_1", Vector3(64.0, 0.0, -4.6), 7.4, 5.4)
	_spawn_ruin_archway("SolarpunkArch_2", Vector3(81.5, 0.0, -4.2), 6.8, 5.0)
	_spawn_ruin_archway("SolarpunkArch_3", Vector3(97.0, 0.0, -4.4), 6.0, 4.4)

	# 6 Levitating Turquoise-Gold Crystal Monoliths gently bobbing in the grove (Z = -4.8..-9.8)
	var monolith_specs := [
		[47.5, 3.6, -5.8, 1.15, 0.0],
		[57.2, 4.5, -7.2, 1.35, 1.2],
		[70.8, 4.1, -6.2, 1.28, 2.5],
		[76.4, 5.4, -8.8, 1.50, 3.7],
		[88.6, 3.9, -6.0, 1.22, 4.9],
		[99.5, 4.8, -8.0, 1.38, 5.8],
	]
	for mi in range(monolith_specs.size()):
		var ms: Array = monolith_specs[mi]
		_spawn_floating_crystal_monolith(mi, Vector3(float(ms[0]), float(ms[1]), float(ms[2])), float(ms[3]), float(ms[4]))

	# Dramatic Cascading Background Waterfall Cliff (X = +56..+98, Z = -13..-22)
	_build_waterfall_cliff_complex()

	# Overgrown Ancient Data-Shrine behind Archivist Lyra (X = +64.0, Z = -2.95)
	_build_lyra_data_shrine(Vector3(64.0, 0.0, -2.95))

	# Peaceful Pixel-Art NPC Archivist Lyra (X = +64.0, Z = -1.15, crisp TEXTURE_FILTER_NEAREST sprite!)
	var lyra := NPC_CONTACT_SCRIPT.new() as NPCContact
	lyra.name = "NPC_ArchivistLyra"
	_entities_root.add_child(lyra)
	lyra.setup_npc("lyra", "Archivist Lyra", "Eden-01 Biosphere Keeper", Vector3(64.0, 0.0, -1.15), {
		"archetype": "archivist_lyra",
		"flip_h": true,
		"rim_color": Color("#d8ffbf")
	})
	lyra.dialogue_requested.connect(func(n: Node3D) -> void: npc_dialogue_requested.emit(n))

	# Glowing stone lanterns & blossom trees framing the Crystal Grove
	for lx in [54.0, 74.0, 92.0]:
		_spawn_stone_lantern(Vector3(lx, 0.0, -2.55))
	for ti in range(4):
		var tx := 49.0 + float(ti) * 16.5
		_spawn_sanctuary_tree("SZ2Tree_%d" % ti, Vector3(tx, 0.0, -6.8 - float(ti % 2) * 2.2), 6.2 + float(ti % 2) * 1.1, ti % 2 == 0)
	for wi in range(18):
		_spawn_wildflower_cluster(Vector3(46.0 + float(wi) * 3.2, 0.0, -2.48 - float(wi % 3) * 0.65), wi + 30)


func _build_waterfall_cliff_complex() -> void:
	var wf_root := Node3D.new()
	wf_root.name = "WaterfallCliffComplex"
	_backdrop_root.add_child(wf_root)

	# Sculpted dark mossy rock cliff bluffs (Z = -15.6..-21.0) so the bright turquoise falls POP clearly!
	var cliff_blocks := [
		[Vector3(60.0, 6.4, -17.5), Vector3(14.5, 13.8, 6.2)],
		[Vector3(73.5, 8.2, -18.2), Vector3(19.0, 17.4, 7.2)],
		[Vector3(88.5, 6.6, -17.6), Vector3(15.5, 14.2, 6.4)],
		[Vector3(64.5, 3.6, -15.4), Vector3(8.5, 7.4, 2.8)],
		[Vector3(82.5, 3.8, -15.4), Vector3(8.5, 7.8, 2.8)],
	]
	for ci in range(cliff_blocks.size()):
		var cb: Array = cliff_blocks[ci]
		_create_visual_box("CliffTerrace_%d" % ci, cb[1] as Vector3, cb[0] as Vector3, _stone_cliff_mat, wf_root)

	# Lush emerald forest canopy crowning the waterfall bluff crest
	for cti in range(9):
		var cx := 57.0 + float(cti) * 4.5
		var cy := 13.6 + (3.0 if (cx > 65.0 and cx < 83.0) else 0.0)
		var crown := MeshInstance3D.new()
		var cm := SphereMesh.new()
		cm.radius = 2.8 + float(cti % 3) * 0.65
		cm.height = 4.2
		cm.radial_segments = 12
		cm.rings = 6
		crown.mesh = cm
		crown.material_override = _foliage_emerald_mat if cti % 3 != 0 else _foliage_blossom_mat
		crown.position = Vector3(cx, cy, -16.8 - float(cti % 2) * 1.4)
		crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wf_root.add_child(crown)

	# Three dramatic cascading sunlit waterfall sheets cleanly in front of the dark mossy bluff (Z = -13.4)
	var falls_specs := [
		[Vector3(73.2, 8.2, -13.6), Vector2(7.4, 16.4)],
		[Vector3(67.2, 5.8, -13.8), Vector2(2.6, 11.6)],
		[Vector3(79.4, 6.2, -13.7), Vector2(2.8, 12.4)],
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

	# Turquoise plunge pool at base of the waterfall (Z = -9.8..-14.6)
	var plunge := MeshInstance3D.new()
	plunge.name = "WaterfallPlungePool"
	var pp := PlaneMesh.new()
	pp.size = Vector2(36.0, 7.6)
	plunge.mesh = pp
	plunge.material_override = _pond_water_mat
	plunge.position = Vector3(73.5, -0.04, -12.0)
	plunge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wf_root.add_child(plunge)

	# Delicate sunlit waterfall spray mist tightly contained at the plunge base (Z = -13.0, low alpha, never blurs foreground!)
	if DisplayServer.get_name() != "headless":
		var mist := GPUParticles3D.new()
		mist.name = "WaterfallSunlitSpray"
		mist.amount = 48
		mist.lifetime = 2.0
		mist.preprocess = 1.6
		mist.visibility_aabb = AABB(Vector3(-10, -1, -3), Vector3(20, 5, 6))
		var mproc := ParticleProcessMaterial.new()
		mproc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		mproc.emission_box_extents = Vector3(6.8, 0.4, 0.7)
		mproc.direction = Vector3(0.0, 1.0, 0.08)
		mproc.spread = 24.0
		mproc.gravity = Vector3(0.0, 0.08, 0.0)
		mproc.initial_velocity_min = 0.25
		mproc.initial_velocity_max = 0.65
		mproc.scale_min = 0.55
		mproc.scale_max = 1.15
		mist.process_material = mproc
		var mm := SphereMesh.new()
		mm.radius = 0.24
		mm.height = 0.48
		mm.radial_segments = 8
		mm.rings = 4
		var mmat := StandardMaterial3D.new()
		mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mmat.albedo_color = Color(0.88, 0.98, 0.98, 0.11)
		mm.material = mmat
		mist.draw_pass_1 = mm
		mist.position = Vector3(73.2, 0.55, -13.0)
		wf_root.add_child(mist)


func _build_lyra_data_shrine(pos: Vector3) -> void:
	var shrine := Node3D.new()
	shrine.name = "OvergrownDataShrine"
	shrine.position = pos
	_world_root.add_child(shrine)

	_create_visual_box("ShrineBase", Vector3(3.4, 0.32, 1.8), Vector3(0.0, 0.16, 0.0), _stone_ruin_mat, shrine)
	_create_visual_box("ShrineBackStele", Vector3(2.2, 2.85, 0.42), Vector3(0.0, 1.62, -0.42), _stone_ruin_mat, shrine)
	_create_visual_box("ShrineAltarDesk", Vector3(1.65, 1.02, 0.82), Vector3(0.0, 0.82, 0.18), _stone_ruin_mat, shrine)

	# Rotating golden-cyan holographic biosphere orb hovering above Lyra's shrine
	_shrine_holo_pivot = Node3D.new()
	_shrine_holo_pivot.position = Vector3(0.0, 1.95, 0.22)
	shrine.add_child(_shrine_holo_pivot)

	var orb := MeshInstance3D.new()
	var om := SphereMesh.new()
	om.radius = 0.24
	om.height = 0.48
	om.radial_segments = 10
	om.rings = 5
	orb.mesh = om
	orb.material_override = _crystal_mat
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shrine_holo_pivot.add_child(orb)

	var hring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.47
	hring.mesh = tm
	hring.material_override = _gold_ring_mat
	hring.rotation_degrees = Vector3(62.0, 0.0, 18.0)
	hring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shrine_holo_pivot.add_child(hring)

	# Draped swaying fern & vine tufts crowning Lyra's overgrown Data-Shrine (organic alpha-cut foliage)
	for vx_v in [-0.72, 0.0, 0.72]:
		var vx: float = float(vx_v)
		var qleaf := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.05, 0.76)
		qleaf.mesh = qm
		qleaf.material_override = _tuft_mats[0 if absf(vx) > 0.1 else 2]
		qleaf.position = Vector3(vx, 3.12, -0.18)
		qleaf.rotation_degrees = Vector3(0.0, vx * 18.0, -vx * 12.0)
		qleaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shrine.add_child(qleaf)

	var sl := OmniLight3D.new()
	sl.light_color = Color("#7cf2e0")
	sl.light_energy = 0.62
	sl.omni_range = 5.0
	sl.light_volumetric_fog_energy = 0.0
	sl.position = Vector3(0.0, 2.15, 0.85)
	shrine.add_child(sl)


func _build_subzone_3_spirit_pond_and_intrusion() -> void:
	## Sub-Zone 3 (X = +105..+152): Wide mirror-like reflective Spirit Pond (Z <= -2.5),
	## spirit fireflies, two Old World Memory Plinths (X=+116 & X=+142), and localized
	## Syndicate intrusion (2 Recon Drones + 1 Corrupted Enforcer, strictly clamped X=112..148).

	# Expansive mirror-reflective Spirit Pond surface (X = +104..+154, Z = -2.6..-19.0)
	var pond := MeshInstance3D.new()
	pond.name = "SpiritPondMirrorWater"
	var pm := PlaneMesh.new()
	pm.size = Vector2(50.0, 16.6)
	pm.subdivide_width = 24
	pm.subdivide_depth = 14
	pond.mesh = pm
	pond.material_override = _pond_water_mat
	pond.position = Vector3(129.0, -0.04, -10.9)
	pond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_root.add_child(pond)

	# Dark mossy underwater basin beneath the translucent mirror pond
	var basin := _create_visual_box("SpiritPondBasin", Vector3(52.0, 0.4, 18.0), Vector3(129.0, -0.58, -11.0), _meadow_rich_mat, _backdrop_root)
	basin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Sculpted mossy limestone shoreline coping along the southern edge of the pond (Z = -2.55)
	for sx in range(106, 154, 4):
		var cope := _create_visual_box("PondCoping_%d" % sx, Vector3(3.8, 0.24, 0.62), Vector3(float(sx), 0.06, -2.55), _stone_flagstone_mat)
		cope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Sunken ancient marble columns & half-submerged arches standing in Spirit Pond (Z = -7.2..-14.5)
	var sunken_cols := [
		[112.5, 4.2, -7.8], [120.5, 5.6, -10.2], [129.0, 6.4, -12.6],
		[137.5, 5.2, -9.8], [146.0, 4.4, -8.0],
	]
	for sci in range(sunken_cols.size()):
		var sc: Array = sunken_cols[sci]
		var cx := float(sc[0])
		var ch := float(sc[1])
		var cz := float(sc[2])
		_create_cylinder("SunkenCol_%d" % sci, 0.52, ch, Vector3(cx, ch * 0.5 - 0.35, cz), Vector3.ZERO, _stone_ruin_mat, _backdrop_root)
		_create_visual_box("SunkenCap_%d" % sci, Vector3(1.32, 0.30, 1.32), Vector3(cx, ch - 0.32, cz), _stone_ruin_mat, _backdrop_root)
		var vcap := MeshInstance3D.new()
		var vs := SphereMesh.new()
		vs.radius = 0.68
		vs.height = 0.82
		vcap.mesh = vs
		vcap.material_override = _foliage_vine_mat
		vcap.position = Vector3(cx + 0.15, ch - 0.05, cz + 0.18)
		_backdrop_root.add_child(vcap)

	# Floating lily pads & luminous lotus flowers across the Spirit Pond
	var lotus_mat := _make_emissive_mat(Color("#ffd9ec"), Color("#ffa8d2"), 0.55)
	for li in range(16):
		var lx := 108.0 + float(li) * 2.8 + sin(float(li) * 2.3) * 0.8
		var lz := -4.0 - float((li * 5) % 9) * 1.1
		var pad := _create_cylinder("LilyPad_%d" % li, 0.42 + float(li % 3) * 0.12, 0.03, Vector3(lx, -0.02, lz), Vector3.ZERO, _foliage_emerald_mat, _backdrop_root)
		pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if li % 2 == 0:
			var lotus := MeshInstance3D.new()
			var lm := SphereMesh.new()
			lm.radius = 0.14
			lm.height = 0.16
			lotus.mesh = lm
			lotus.material_override = lotus_mat
			lotus.position = Vector3(lx, 0.06, lz)
			lotus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_backdrop_root.add_child(lotus)

	# Far bank weeping blossom & emerald trees reflecting in Spirit Pond (Z = -19.5)
	for fti in range(5):
		_spawn_sanctuary_tree("PondFarTree_%d" % fti, Vector3(109.0 + float(fti) * 10.2, 0.0, -19.6 - float(fti % 2) * 1.6), 6.8 + float(fti % 2) * 1.2, fti % 2 == 1)

	# Drifting glowing cyan-gold Spirit Fireflies hovering above Spirit Pond
	for oi in range(10):
		var ox := 108.0 + float(oi) * 4.4
		var oy := 1.2 + float(oi % 3) * 0.75
		var oz := -3.8 - float((oi * 3) % 7) * 1.15
		var orb_mi := MeshInstance3D.new()
		var osm := SphereMesh.new()
		osm.radius = 0.085
		osm.height = 0.17
		orb_mi.mesh = osm
		orb_mi.material_override = _crystal_mat if oi % 2 == 0 else _lantern_glow_mat
		orb_mi.position = Vector3(ox, oy, oz)
		orb_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_vfx_root.add_child(orb_mi)
		_spirit_orbs.append({"node": orb_mi, "base": Vector3(ox, oy, oz), "phase": float(oi) * 0.9})

	# Two Interactive Old World Memory Plinths (X = +116.0 & X = +142.0)
	_spawn_prop(InteractableProp.PropKind.EDEN_MEMORY_PLINTH, Vector3(116.0, 0.0, -1.45), {
		"title": "Old World Memory Plinth [West]",
		"quest_item_id": "plinth_west"
	})
	_spawn_prop(InteractableProp.PropKind.EDEN_MEMORY_PLINTH, Vector3(142.0, 0.0, -1.45), {
		"title": "Old World Memory Plinth [East]",
		"quest_item_id": "plinth_east"
	})

	# Localized Rogue Syndicate Intrusion (2 Recon Drones + 1 Corrupted Enforcer),
	# strictly clamped to X = 112..148 so they never disturb Sub-Zone 1 or Archivist Lyra!
	var qm := get_node_or_null("/root/QuestManager")
	var purged_list: Array = qm.get("eden_trespassers_purged") if qm != null else []

	if not purged_list.has("eden_drone_west"):
		_spawn_eden_drone("eden_drone_west", Vector3(122.0, 2.35, -0.3))
	if not purged_list.has("eden_enforcer_mid"):
		_spawn_eden_enforcer("eden_enforcer_mid", Vector3(130.0, 0.0, -0.3), "cyber_rifler")
	if not purged_list.has("eden_drone_east"):
		_spawn_eden_drone("eden_drone_east", Vector3(137.5, 2.45, -0.3))


func _build_subzone_4_skytree_and_resonance_altar() -> void:
	## Sub-Zone 4 (X = +152..+185): Colossal multi-tiered ancient Luminous Sky-Tree
	## with sculpted gnarled bark trunk, sprawling radiant emerald-and-gold canopy,
	## angled volumetric golden sunbeam shafts, cascading sunlit petals, and the
	## interactive Resonance Altar (X = +172.0) framed by glowing stone runic rings.

	# Circular Mossy Marble Sanctuary Terrace inlaid with concentric glowing runic rings
	var terrace := _create_cylinder("SanctuaryAltarTerrace", 10.5, 0.20, Vector3(172.0, -0.06, -1.35), Vector3.ZERO, _stone_flagstone_mat)
	terrace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for r_rad in [3.2, 5.4, 7.6]:
		var tring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r_rad - 0.09
		tm.outer_radius = r_rad + 0.09
		tring.mesh = tm
		tring.material_override = _gold_ring_mat
		tring.position = Vector3(172.0, 0.055, -1.35)
		tring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world_root.add_child(tring)

	# Semi-circle of 4 carved ancient runic standing stones behind the altar (Z <= -3.3)
	var stone_positions := [
		Vector3(163.5, 0.0, -3.5),
		Vector3(167.2, 0.0, -4.6),
		Vector3(176.8, 0.0, -4.6),
		Vector3(180.5, 0.0, -3.5),
	]
	for si in range(stone_positions.size()):
		var sp: Vector3 = stone_positions[si]
		var sh := 3.6 + float(si % 2) * 0.9
		_create_visual_box("RunicMenhir_%d" % si, Vector3(1.15, sh, 0.82), sp + Vector3(0.0, sh * 0.5, 0.0), _stone_ruin_mat)
		_create_visual_box("RunicMenhirCap_%d" % si, Vector3(0.92, 0.45, 0.68), sp + Vector3(0.0, sh + 0.22, 0.0), _stone_ruin_mat)
		var lpos := sp + Vector3(0.0, 1.4, 0.65)
		_spawn_stone_lantern(Vector3(lpos.x, 0.0, minf(-2.55, lpos.z)))

	# THE COLOSSAL LUMINOUS SKY-TREE (centered at X = +172.0, Z = -8.6 — strictly behind playable lane!)
	# Proportioned so its gnarled arched roots, golden-veined trunk, sprawling emerald-and-gold canopy,
	# glowing hanging vines, and angled golden sunbeam shafts ALL fill the camera vista majestically!
	var tree_root := Node3D.new()
	tree_root.name = "ColossalLuminousSkyTree"
	tree_root.position = Vector3(172.0, 0.0, -8.6)
	_world_root.add_child(tree_root)

	# Raised mossy root hillock
	var mound := MeshInstance3D.new()
	var mm := SphereMesh.new()
	mm.radius = 7.2
	mm.height = 3.0
	mound.mesh = mm
	mound.material_override = _meadow_rich_mat
	mound.position = Vector3(0.0, 0.30, -0.8)
	mound.scale = Vector3(1.45, 0.62, 0.78)
	tree_root.add_child(mound)

	# Monumental tapered fluted bark trunk + upper fork
	var trunk_cyl := CylinderMesh.new()
	trunk_cyl.top_radius = 1.38
	trunk_cyl.bottom_radius = 2.65
	trunk_cyl.height = 8.4
	trunk_cyl.radial_segments = 16
	var trunk := MeshInstance3D.new()
	trunk.name = "SkyTreeMainTrunk"
	trunk.mesh = trunk_cyl
	trunk.material_override = _bark_mat
	trunk.position = Vector3(0.0, 4.1, 0.0)
	tree_root.add_child(trunk)

	# Organic multi-segment curved tapering root buttresses merging gracefully into the mossy mound (ZERO stub cylinders!)
	var root_specs := [
		[-1.0, 0.32, 3.6],
		[1.0, 0.34, 3.8],
		[-0.72, 0.68, 2.9],
		[0.72, 0.65, 2.9],
		[-0.95, -0.45, 3.4],
		[0.95, -0.42, 3.4],
	]
	for ri in range(root_specs.size()):
		var rs: Array = root_specs[ri]
		var dir_x: float = float(rs[0])
		var dir_z: float = float(rs[1])
		var reach: float = float(rs[2])
		var upper_r := CylinderMesh.new()
		upper_r.top_radius = 0.56
		upper_r.bottom_radius = 0.78
		upper_r.height = 2.6
		upper_r.radial_segments = 10
		var u_mi := MeshInstance3D.new()
		u_mi.mesh = upper_r
		u_mi.material_override = _bark_mat
		u_mi.position = Vector3(dir_x * 1.95, 1.55, dir_z * 1.45)
		u_mi.rotation_degrees = Vector3(dir_z * 26.0, 0.0, -dir_x * 36.0)
		tree_root.add_child(u_mi)

		var lower_r := CylinderMesh.new()
		lower_r.top_radius = 0.62
		lower_r.bottom_radius = 0.24
		lower_r.height = 2.8
		lower_r.radial_segments = 10
		var l_mi := MeshInstance3D.new()
		l_mi.mesh = lower_r
		l_mi.material_override = _bark_mat
		l_mi.position = Vector3(dir_x * reach, 0.48, dir_z * 2.25)
		l_mi.rotation_degrees = Vector3(dir_z * 48.0, 0.0, -dir_x * 64.0)
		tree_root.add_child(l_mi)

	# Glowing golden sap vein channels climbing up the sculpted bark trunk
	for vi in range(4):
		var vang := deg_to_rad(-42.0 + float(vi) * 28.0)
		var vx := sin(vang) * 1.88
		var vz := cos(vang) * 1.88
		var vein := _create_cylinder("SkyTreeSapVein_%d" % vi, 0.08, 7.6, Vector3(vx, 3.9, vz), Vector3(0.0, 0.0, sin(vang) * 7.0), _sap_gold_mat, tree_root)
		vein.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Sweeping tapered sculptural primary boughs arching wide right inside the camera vista (Y = 6.2..9.8)
	var boughs := [
		[Vector3(-3.8, 7.2, 0.5), Vector3(0.0, 0.0, 56.0), 7.6, 0.34, 0.72],
		[Vector3(3.8, 7.3, 0.5), Vector3(0.0, 0.0, -56.0), 7.8, 0.34, 0.72],
		[Vector3(-2.4, 8.8, 1.1), Vector3(14.0, 0.0, 32.0), 5.6, 0.28, 0.58],
		[Vector3(2.4, 8.9, 1.0), Vector3(14.0, 0.0, -32.0), 5.6, 0.28, 0.58],
		[Vector3(0.0, 9.4, -0.4), Vector3(-10.0, 0.0, 4.0), 4.8, 0.32, 0.62],
	]
	for bi in range(boughs.size()):
		var b: Array = boughs[bi]
		var bm := CylinderMesh.new()
		bm.top_radius = float(b[3])
		bm.bottom_radius = float(b[4])
		bm.height = float(b[2])
		bm.radial_segments = 10
		var bmi := MeshInstance3D.new()
		bmi.name = "SkyTreeBough_%d" % bi
		bmi.mesh = bm
		bmi.material_override = _bark_mat
		bmi.position = b[0] as Vector3
		bmi.rotation_degrees = b[1] as Vector3
		tree_root.add_child(bmi)

	# Sprawling Multi-Tiered Radiant Emerald & Golden-Blossom Canopy Crown (visible right in frame Y = 6.4..14.8!)
	var canopy_domes := [
		# Low sweeping bough foliage framing the upper Shot 4 vista
		[Vector3(-8.4, 7.6, 1.6), Vector3(3.8, 1.85, 2.8), false],
		[Vector3(8.6, 7.8, 1.6), Vector3(3.8, 1.85, 2.8), false],
		[Vector3(-5.8, 8.4, 2.4), Vector3(3.6, 2.0, 2.8), true],
		[Vector3(5.8, 8.5, 2.3), Vector3(3.6, 2.0, 2.8), true],
		[Vector3(-2.6, 8.6, 2.8), Vector3(3.4, 1.9, 2.6), false],
		[Vector3(2.6, 8.7, 2.8), Vector3(3.4, 1.9, 2.6), false],
		[Vector3(0.0, 8.2, 3.0), Vector3(3.8, 1.8, 2.6), true],
		# Mid lush glowing emerald-gold tier
		[Vector3(-6.8, 10.2, 0.4), Vector3(4.2, 2.4, 3.2), false],
		[Vector3(6.8, 10.4, 0.3), Vector3(4.2, 2.4, 3.2), false],
		[Vector3(-3.2, 10.8, 1.2), Vector3(4.4, 2.6, 3.4), true],
		[Vector3(3.2, 11.0, 1.0), Vector3(4.4, 2.6, 3.4), true],
		[Vector3(0.0, 10.6, -1.2), Vector3(5.4, 2.8, 3.6), false],
		# Upper sunlit crown summit
		[Vector3(-3.4, 12.8, 0.0), Vector3(3.9, 2.4, 3.0), false],
		[Vector3(3.4, 13.0, -0.2), Vector3(3.9, 2.4, 3.0), false],
		[Vector3(0.0, 13.8, 0.4), Vector3(4.6, 2.6, 3.2), true],
	]
	for ci in range(canopy_domes.size()):
		var cd: Array = canopy_domes[ci]
		var dome := MeshInstance3D.new()
		var dm := SphereMesh.new()
		dm.radius = 1.0
		dm.height = 2.0
		dm.radial_segments = 14
		dm.rings = 7
		dome.mesh = dm
		dome.material_override = _foliage_blossom_mat if bool(cd[2]) else _foliage_skytree_mat
		dome.position = cd[0] as Vector3
		dome.scale = cd[1] as Vector3
		tree_root.add_child(dome)

	# Glowing golden-emerald hanging vine garlands draping gracefully beneath the Sky-Tree boughs
	for gv in range(11):
		var gx := -8.2 + float(gv) * 1.64
		var gy := 6.8 + (0.6 if absf(gx) < 3.5 else 0.0)
		var glen := 1.8 + float(gv % 3) * 0.75
		var vine := _create_cylinder("SkyTreeVine_%d" % gv, 0.055, glen, Vector3(gx, gy - glen * 0.5, 2.8), Vector3.ZERO, _foliage_vine_mat, tree_root)
		vine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Warm golden crown aura light bathing the Sky-Tree terrace (carefully balanced, zero blowout!)
	var canopy_light := OmniLight3D.new()
	canopy_light.name = "SkyTreeGoldenCanopyLight"
	canopy_light.light_color = Color("#ffde8f")
	canopy_light.light_energy = 1.15
	canopy_light.omni_range = 18.0
	canopy_light.light_volumetric_fog_energy = 0.0
	canopy_light.position = Vector3(0.0, 7.8, 4.5)
	tree_root.add_child(canopy_light)

	# Angled Volumetric Golden Sunbeam Shafts pouring diagonally through the Sky-Tree canopy onto the Resonance Altar!
	var shaft_specs := [
		[Vector3(165.4, 5.4, -3.5), 0.45, 1.85, 13.0, -25.0, 0.24],
		[Vector3(168.6, 5.8, -2.9), 0.55, 2.25, 14.0, -27.0, 0.30],
		[Vector3(172.0, 6.0, -2.5), 0.65, 2.55, 14.5, -26.0, 0.34],
		[Vector3(175.4, 5.6, -3.1), 0.50, 2.10, 13.5, -28.0, 0.28],
		[Vector3(178.6, 5.2, -3.7), 0.42, 1.75, 12.5, -26.0, 0.22],
	]
	for si in range(shaft_specs.size()):
		var sh: Array = shaft_specs[si]
		var beam_h: float = float(sh[3])
		var smat := ShaderMaterial.new()
		smat.shader = BEAM_SHADER
		smat.set_shader_parameter("beam_color", Color("#ffe078"))
		smat.set_shader_parameter("beam_opacity", float(sh[5]))
		smat.set_shader_parameter("beam_intensity", 1.35)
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

	# Interactive Sky-Tree Resonance Altar (X = +172.0, Z = -1.35)
	var altar := _spawn_prop(InteractableProp.PropKind.EDEN_RESONANCE_ALTAR, Vector3(172.0, 0.0, -1.35), {
		"title": "Sky-Tree Resonance Altar"
	})
	if altar != null:
		altar.eden_altar_pulsed.connect(_on_altar_pulsed)

	# Flanking wildflowers & serene trees framing the Sky-Tree glade
	_spawn_sanctuary_tree("SZ4TreeW", Vector3(156.5, 0.0, -5.2), 6.2, true)
	_spawn_sanctuary_tree("SZ4TreeE", Vector3(183.5, 0.0, -5.5), 6.4, true)
	for wi in range(10):
		_spawn_wildflower_cluster(Vector3(155.0 + float(wi) * 3.0, 0.0, -2.55 - float(wi % 3) * 0.55), wi + 70)


func _build_foreground_blossom_silhouettes() -> void:
	## Sparse, non-colliding sunlit foreground swaying grass & blossom silhouettes strictly at Z >= +4.6
	## using crisp alpha-cut foliage cards (zero smooth plastic spheres!).
	var fg_xs := [-4.0, 9.5, 29.0, 44.0, 56.5, 86.0, 118.0, 148.5, 165.5, 178.5]
	for fi in range(fg_xs.size()):
		var fx := float(fg_xs[fi])
		var fz := 4.80 + float(fi % 3) * 0.45
		var mat := _tuft_mats[fi % _tuft_mats.size()]
		var q := MeshInstance3D.new()
		q.name = "ForegroundBlossomTuft_%d" % fi
		var qm := QuadMesh.new()
		qm.size = Vector2(1.45 + float(fi % 2) * 0.45, 0.92 + float(fi % 3) * 0.20)
		q.mesh = qm
		q.material_override = mat
		q.position = Vector3(fx, qm.size.y * 0.42, fz)
		q.rotation_degrees = Vector3(0.0, float((fi * 17) % 24 - 12), 0.0)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_root.add_child(q)


func _build_ambient_sanctuary_particles() -> void:
	## Drifting golden pollen, sunlit pink-white blossom petals & cascading Sky-Tree petals.
	## Zero rain particles anywhere in Eden Sanctuary!
	if DisplayServer.get_name() == "headless":
		return

	# 1. Drifting pink-white blossom petals across Sub-Zones 1 & 2 (X = -10..+95)
	var petals := GPUParticles3D.new()
	petals.name = "SanctuaryBlossomPetals"
	petals.amount = 140
	petals.lifetime = 6.5
	petals.preprocess = 5.0
	petals.visibility_aabb = AABB(Vector3(-60, -4, -14), Vector3(120, 20, 24))
	var pproc := ParticleProcessMaterial.new()
	pproc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pproc.emission_box_extents = Vector3(54.0, 5.5, 7.5)
	pproc.direction = Vector3(0.75, -0.45, 0.12)
	pproc.spread = 28.0
	pproc.gravity = Vector3(0.18, -0.24, 0.0)
	pproc.initial_velocity_min = 0.35
	pproc.initial_velocity_max = 0.85
	pproc.angular_velocity_min = -45.0
	pproc.angular_velocity_max = 45.0
	petals.process_material = pproc
	var pmesh := QuadMesh.new()
	pmesh.size = Vector2(0.14, 0.09)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pmat.albedo_color = Color("#ffdfe9")
	pmat.emission_enabled = true
	pmat.emission = Color("#ffd4e2")
	pmat.emission_energy_multiplier = 0.45
	pmesh.material = pmat
	petals.draw_pass_1 = pmesh
	petals.position = Vector3(42.0, 5.8, -2.5)
	_vfx_root.add_child(petals)

	# 2. Floating golden sunlit pollen & cyan-gold spirit fireflies across Sub-Zones 2..4 (X = +60..+182)
	var pollen := GPUParticles3D.new()
	pollen.name = "SanctuaryGoldenPollen"
	pollen.amount = 150
	pollen.lifetime = 5.0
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
	var gmesh := SphereMesh.new()
	gmesh.radius = 0.045
	gmesh.height = 0.09
	gmesh.radial_segments = 6
	gmesh.rings = 3
	var gmat := StandardMaterial3D.new()
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.albedo_color = Color("#fff2b3")
	gmat.emission_enabled = true
	gmat.emission = Color("#ffe078")
	gmat.emission_energy_multiplier = 1.85
	gmesh.material = gmat
	pollen.draw_pass_1 = gmesh
	pollen.position = Vector3(122.0, 3.2, -3.5)
	_vfx_root.add_child(pollen)

	# 3. Cascading sunlit golden-blossom petals pouring down from the Colossal Sky-Tree (X = +172)
	var sky_petals := GPUParticles3D.new()
	sky_petals.name = "SkyTreeCascadingPetals"
	sky_petals.amount = 110
	sky_petals.lifetime = 7.2
	sky_petals.preprocess = 5.0
	sky_petals.visibility_aabb = AABB(Vector3(-16, -2, -12), Vector3(32, 22, 22))
	var sproc := ParticleProcessMaterial.new()
	sproc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sproc.emission_box_extents = Vector3(10.5, 2.2, 4.8)
	sproc.direction = Vector3(0.32, -0.85, 0.15)
	sproc.spread = 22.0
	sproc.gravity = Vector3(0.08, -0.28, 0.0)
	sproc.initial_velocity_min = 0.42
	sproc.initial_velocity_max = 0.92
	sky_petals.process_material = sproc
	var smesh := QuadMesh.new()
	smesh.size = Vector2(0.16, 0.11)
	var spmat := StandardMaterial3D.new()
	spmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	spmat.albedo_color = Color("#fff0b5")
	spmat.emission_enabled = true
	spmat.emission = Color("#ffe17d")
	spmat.emission_energy_multiplier = 0.72
	smesh.material = spmat
	sky_petals.draw_pass_1 = smesh
	sky_petals.position = Vector3(172.0, 12.2, -3.6)
	_vfx_root.add_child(sky_petals)


func _spawn_return_archway(pos: Vector3) -> void:
	var arch := Node3D.new()
	arch.name = "EdenReturnArchway"
	arch.position = pos
	arch.rotation_degrees = Vector3(0.0, -14.0, 0.0)
	_world_root.add_child(arch)

	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var px: float = side * 1.95
		_create_visual_box("RetPlinth_%d" % int(side), Vector3(1.18, 0.44, 1.18), Vector3(px, 0.22, 0.0), _stone_ruin_mat, arch)
		_create_visual_box("RetPillar_%d" % int(side), Vector3(0.84, 3.35, 0.86), Vector3(px, 2.08, 0.0), _stone_ruin_mat, arch)
		_create_visual_box("RetCapital_%d" % int(side), Vector3(1.12, 0.34, 1.08), Vector3(px, 3.88, 0.0), _stone_ruin_mat, arch)
		for vi in range(4):
			var leaf := MeshInstance3D.new()
			var ls := SphereMesh.new()
			ls.radius = 0.28
			ls.height = 0.42
			leaf.mesh = ls
			leaf.material_override = _foliage_vine_mat
			leaf.position = Vector3(px + side * 0.38, 0.85 + float(vi) * 0.82, 0.32)
			arch.add_child(leaf)

	for ai in range(9):
		var t := float(ai) / 8.0
		var theta := lerpf(PI, 0.0, t)
		var vblock := _create_visual_box(
			"RetVoussoir_%d" % ai,
			Vector3(0.82, 0.58, 0.94),
			Vector3(cos(theta) * 1.95, 3.88 + sin(theta) * 1.52, 0.0),
			_stone_ruin_mat,
			arch
		)
		vblock.rotation_degrees.z = rad_to_deg(theta) - 90.0

	# Crown foliage & crisp dark-backed stone header plaque
	for cx in [-1.2, 0.0, 1.2]:
		var cf := MeshInstance3D.new()
		var cs := SphereMesh.new()
		cs.radius = 0.68
		cs.height = 0.92
		cf.mesh = cs
		cf.material_override = _foliage_blossom_mat if absf(cx) < 0.2 else _foliage_vine_mat
		cf.position = Vector3(cx, 5.42 - absf(cx) * 0.25, 0.16)
		arch.add_child(cf)

	var pbg := StandardMaterial3D.new()
	pbg.albedo_color = Color("#18211b")
	pbg.roughness = 0.55
	_create_visual_box("RetPlaqueFrame", Vector3(3.15, 0.50, 0.12), Vector3(0.0, 4.55, 0.52), _stone_ruin_mat, arch)
	_create_visual_box("RetPlaqueBg", Vector3(2.94, 0.36, 0.06), Vector3(0.0, 4.55, 0.58), pbg, arch)
	var lbl := Label3D.new()
	lbl.name = "ReturnArchLabel"
	lbl.text = "GOLDEN-HOUR OUTSKIRTS"
	lbl.font_size = 30
	lbl.pixel_size = 0.0052
	lbl.modulate = Color("#ffdf94")
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.04, 0.07, 0.05, 0.98)
	lbl.shaded = false
	lbl.position = Vector3(0.0, 4.55, 0.635)
	arch.add_child(lbl)

	var halo_mat := ShaderMaterial.new()
	halo_mat.shader = BEAM_SHADER
	halo_mat.set_shader_parameter("beam_color", Color("#ffe496"))
	halo_mat.set_shader_parameter("beam_opacity", 0.24)
	halo_mat.set_shader_parameter("beam_intensity", 1.15)
	halo_mat.set_shader_parameter("half_height", 2.4)
	halo_mat.set_shader_parameter("fresnel_power", 1.65)
	var halo := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.85
	hm.bottom_radius = 1.65
	hm.height = 4.8
	hm.radial_segments = 16
	hm.cap_top = false
	hm.cap_bottom = false
	halo.mesh = hm
	halo.material_override = halo_mat
	halo.position = Vector3(0.0, 2.35, -0.05)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arch.add_child(halo)


func _spawn_ruin_archway(arch_name: String, pos: Vector3, height: float, span: float) -> void:
	var r := Node3D.new()
	r.name = arch_name
	r.position = pos
	_backdrop_root.add_child(r)

	var half_w := span * 0.5
	var col_h := height * 0.66
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var px: float = side * half_w
		_create_visual_box("PBase_%d" % int(side), Vector3(1.25, 0.45, 1.25), Vector3(px, 0.225, 0.0), _stone_ruin_mat, r)
		_create_cylinder("PCol_%d" % int(side), 0.48, col_h, Vector3(px, col_h * 0.5 + 0.42, 0.0), Vector3.ZERO, _stone_ruin_mat, r)
		_create_visual_box("PCap_%d" % int(side), Vector3(1.18, 0.34, 1.18), Vector3(px, col_h + 0.55, 0.0), _stone_ruin_mat, r)

	for ai in range(9):
		var t := float(ai) / 8.0
		var theta := lerpf(PI, 0.0, t)
		var vb := _create_visual_box(
			"RVous_%d" % ai,
			Vector3(0.95, 0.62, 1.02),
			Vector3(cos(theta) * half_w, col_h + 0.58 + sin(theta) * (half_w * 0.72), 0.0),
			_stone_ruin_mat,
			r
		)
		vb.rotation_degrees.z = rad_to_deg(theta) - 90.0

	# Hanging glowing emerald vines draped beneath the marble arch
	for vi in range(5):
		var vx := lerpf(-half_w * 0.75, half_w * 0.75, float(vi) / 4.0)
		var glen := 1.4 + float((vi * 3) % 4) * 0.55
		var top_y := col_h + 0.55 + sqrt(maxf(0.05, 1.0 - pow(vx / half_w, 2.0))) * (half_w * 0.72)
		var vine := _create_cylinder("RuinVine_%d" % vi, 0.06, glen, Vector3(vx, top_y - glen * 0.5, 0.46), Vector3.ZERO, _foliage_vine_mat, r)
		vine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var crown := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 1.15
	cm.height = 1.35
	crown.mesh = cm
	crown.material_override = _foliage_emerald_mat
	crown.position = Vector3(-half_w * 0.35, col_h + half_w * 0.78 + 0.55, 0.15)
	r.add_child(crown)


func _spawn_floating_crystal_monolith(idx: int, base_pos: Vector3, scale_f: float, phase: float) -> void:
	var pivot := Node3D.new()
	pivot.name = "FloatingCrystalMonolith_%d" % idx
	pivot.position = base_pos
	_backdrop_root.add_child(pivot)

	# Faceted hexagonal sapphire-turquoise crystal obelisk (sharp jewel geometry)
	var top_p := MeshInstance3D.new()
	var pm_top := CylinderMesh.new()
	pm_top.top_radius = 0.04 * scale_f
	pm_top.bottom_radius = 0.44 * scale_f
	pm_top.height = 1.65 * scale_f
	pm_top.radial_segments = 6
	top_p.mesh = pm_top
	top_p.material_override = _crystal_mat
	top_p.position = Vector3(0.0, 0.78 * scale_f, 0.0)
	top_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(top_p)

	var bot_p := MeshInstance3D.new()
	var pm_bot := CylinderMesh.new()
	pm_bot.top_radius = 0.44 * scale_f
	pm_bot.bottom_radius = 0.04 * scale_f
	pm_bot.height = 1.25 * scale_f
	pm_bot.radial_segments = 6
	bot_p.mesh = pm_bot
	bot_p.material_override = _crystal_mat
	bot_p.position = Vector3(0.0, -0.62 * scale_f, 0.0)
	bot_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(bot_p)

	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.78 * scale_f
	rm.outer_radius = 0.87 * scale_f
	ring.mesh = rm
	ring.material_override = _gold_ring_mat
	ring.rotation_degrees = Vector3(68.0, 0.0, 22.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(ring)

	if idx % 2 == 0:
		var cl := OmniLight3D.new()
		cl.light_color = Color("#4de8dc")
		cl.light_energy = 0.55
		cl.omni_range = 7.5
		cl.light_volumetric_fog_energy = 0.0
		pivot.add_child(cl)

	_floating_monoliths.append({"node": pivot, "ring": ring, "base_y": base_pos.y, "phase": phase})


func _spawn_sanctuary_tree(tname: String, pos: Vector3, height: float, is_blossom: bool) -> void:
	var tr := Node3D.new()
	tr.name = tname
	tr.position = pos
	_backdrop_root.add_child(tr)

	var trunk_h := height * 0.54
	var tr_cyl := CylinderMesh.new()
	tr_cyl.top_radius = 0.16
	tr_cyl.bottom_radius = 0.36
	tr_cyl.height = trunk_h
	tr_cyl.radial_segments = 10
	var trunk_mi := MeshInstance3D.new()
	trunk_mi.name = "Trunk"
	trunk_mi.mesh = tr_cyl
	trunk_mi.material_override = _bark_mat
	trunk_mi.position = Vector3(0.0, trunk_h * 0.5, 0.0)
	trunk_mi.rotation_degrees = Vector3(0.0, 0.0, sin(pos.x) * 5.0)
	tr.add_child(trunk_mi)

	# Forked sculptural branches into the canopy
	for bside_v in [-1.0, 1.0]:
		var bside: float = float(bside_v)
		var br := CylinderMesh.new()
		br.top_radius = 0.07
		br.bottom_radius = 0.14
		br.height = height * 0.28
		br.radial_segments = 7
		var bmi := MeshInstance3D.new()
		bmi.mesh = br
		bmi.material_override = _bark_mat
		bmi.position = Vector3(bside * 0.55, trunk_h * 0.92, 0.0)
		bmi.rotation_degrees = Vector3(0.0, 0.0, -bside * 34.0)
		tr.add_child(bmi)

	var leaf_mat := _foliage_blossom_mat if is_blossom else _foliage_emerald_mat
	var puffs := [
		[Vector3(0.0, trunk_h + 0.95, 0.0), Vector3(height * 0.36, height * 0.22, height * 0.30)],
		[Vector3(-height * 0.24, trunk_h + 0.55, 0.25), Vector3(height * 0.28, height * 0.19, height * 0.24)],
		[Vector3(height * 0.25, trunk_h + 0.62, -0.18), Vector3(height * 0.29, height * 0.19, height * 0.24)],
		[Vector3(-height * 0.12, trunk_h + 1.55, -0.10), Vector3(height * 0.26, height * 0.18, height * 0.22)],
		[Vector3(height * 0.14, trunk_h + 1.48, 0.14), Vector3(height * 0.24, height * 0.17, height * 0.22)],
		[Vector3(0.0, trunk_h + 2.05, 0.0), Vector3(height * 0.22, height * 0.15, height * 0.20)],
	]
	for pi in range(puffs.size()):
		var p: Array = puffs[pi]
		var sp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 12
		sm.rings = 6
		sp.mesh = sm
		sp.material_override = leaf_mat
		sp.position = p[0] as Vector3
		sp.scale = p[1] as Vector3
		tr.add_child(sp)


func _spawn_stone_lantern(pos: Vector3) -> void:
	var l := Node3D.new()
	l.position = pos
	_world_root.add_child(l)
	_create_visual_box("LBase", Vector3(0.52, 0.24, 0.52), Vector3(0.0, 0.12, 0.0), _stone_ruin_mat, l)
	_create_visual_box("LStem", Vector3(0.28, 0.88, 0.28), Vector3(0.0, 0.66, 0.0), _stone_ruin_mat, l)
	_create_visual_box("LCore", Vector3(0.32, 0.36, 0.32), Vector3(0.0, 1.28, 0.0), _lantern_glow_mat, l)
	_create_visual_box("LRoof", Vector3(0.68, 0.18, 0.68), Vector3(0.0, 1.54, 0.0), _stone_ruin_mat, l)
	_create_visual_box("LFinial", Vector3(0.22, 0.16, 0.22), Vector3(0.0, 1.70, 0.0), _stone_ruin_mat, l)

	var light := OmniLight3D.new()
	light.light_color = Color("#ffdb85")
	light.light_energy = 0.45
	light.omni_range = 4.8
	light.light_volumetric_fog_energy = 0.0
	light.position = Vector3(0.0, 1.42, 0.45)
	l.add_child(light)


func _spawn_wildflower_cluster(pos: Vector3, idx: int) -> void:
	## Lush crossed alpha-cut swaying grass & wildflower tuft (ZERO smooth green/white spheres!)
	var mat := _tuft_mats[idx % _tuft_mats.size()]
	var w := 0.95 + float(idx % 3) * 0.22
	var h := 0.62 + float((idx * 2) % 3) * 0.18
	for rot_y in [-16.0, 28.0]:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(w, h)
		q.mesh = qm
		q.material_override = mat
		q.position = pos + Vector3(0.0, h * 0.46, 0.0)
		q.rotation_degrees = Vector3(0.0, float(rot_y) + float((idx * 13) % 20 - 10), 0.0)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_backdrop_root.add_child(q)


func _spawn_eden_drone(enemy_id: String, pos: Vector3) -> void:
	var drone := ENEMY_DRONE_SCRIPT.new() as EnemyDrone
	drone.name = "EdenDrone_%s" % enemy_id
	drone.position = pos
	_entities_root.add_child(drone)
	drone.set_patrol_bounds(POND_CLAMP_MIN_X, POND_CLAMP_MAX_X)
	drone.add_to_group("eden_trespassers")
	drone.set_meta("eden_enemy_id", enemy_id)
	if drone.health != null:
		drone.health.died.connect(func() -> void: _on_eden_trespasser_died(enemy_id, drone.global_position), CONNECT_ONE_SHOT)


func _spawn_eden_enforcer(enemy_id: String, pos: Vector3, archetype: String) -> void:
	var enf := ENEMY_ENFORCER_SCRIPT.new() as EnemyEnforcer
	enf.name = "EdenEnforcer_%s" % enemy_id
	enf.enemy_archetype = archetype
	enf.position = pos
	_entities_root.add_child(enf)
	enf.set_patrol_bounds(POND_CLAMP_MIN_X, POND_CLAMP_MAX_X)
	enf.add_to_group("eden_trespassers")
	enf.set_meta("eden_enemy_id", enemy_id)
	if enf.health != null:
		enf.health.died.connect(func() -> void: _on_eden_trespasser_died(enemy_id, enf.global_position), CONNECT_ONE_SHOT)


func _on_eden_trespasser_died(enemy_id: String, world_pos: Vector3) -> void:
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("register_eden_trespasser_purged"):
		qm.call("register_eden_trespasser_purged", enemy_id, world_pos)


func _on_altar_pulsed(world_pos: Vector3, newly_blessed: bool) -> void:
	## Radiant golden light pulse + expanding healing-wave ring VFX when attuning or healing at the Resonance Altar.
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

	for fm in _floating_monoliths:
		var node := fm["node"] as Node3D
		var ring := fm["ring"] as Node3D
		if node != null and is_instance_valid(node):
			var ph := float(fm["phase"])
			node.position.y = float(fm["base_y"]) + sin(_fx_time * 1.25 + ph) * 0.24
			node.rotation.y += delta * 0.32
		if ring != null and is_instance_valid(ring):
			ring.rotation.z += delta * 0.65

	if _shrine_holo_pivot != null and is_instance_valid(_shrine_holo_pivot):
		_shrine_holo_pivot.rotation.y += delta * 0.85
		_shrine_holo_pivot.position.y = 1.95 + sin(_fx_time * 2.1) * 0.06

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


func _create_cylinder(cname: String, rad: float, height: float, pos: Vector3, rot_deg: Vector3, mat: Material, parent: Node = null) -> MeshInstance3D:
	var host := parent if parent != null else _world_root
	var mi := MeshInstance3D.new()
	mi.name = cname
	var cm := CylinderMesh.new()
	cm.top_radius = rad
	cm.bottom_radius = rad
	cm.height = height
	cm.radial_segments = 12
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
