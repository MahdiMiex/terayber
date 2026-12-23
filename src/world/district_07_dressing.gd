class_name District07Dressing
extends RefCounted

## Dedicated architectural facade, industrial PBR material, short-circuiting power grid,
## 5-layer smog-megacity skyline & street-life dressing helpers for District 07
## ("THE BLACKOUT CORRIDOR" — 400m Industrial Viaduct & Scrap-City).
## Keeps all decorative street props strictly behind Z <= -2.4 (or far foreground
## silhouette parallax at Z >= +4.8 with zero collision) so the combat lane stays
## 100% unobstructed.

const D07_RUST_STEEL_SHADER := preload("res://shaders/d07_rust_steel.gdshader")
const D07_CRACKED_CONCRETE_SHADER := preload("res://shaders/d07_cracked_concrete.gdshader")
const D07_INDUSTRIAL_GRATE_SHADER := preload("res://shaders/d07_industrial_grate.gdshader")
const D07_TEX_DIR: String = "res://assets/textures/district_07/"

# Port Sector 07 — 6 Real ambientCG 1K PBR Texture Packs & Harbor Shaders
const HARBOR_PBR_DIR: String = "res://assets/textures/harbor_pbr/"
const HARBOR_CONCRETE_SHADER := preload("res://shaders/d07_harbor_concrete.gdshader")
const HARBOR_CONTAINER_SHADER := preload("res://shaders/d07_harbor_container.gdshader")
const HARBOR_CRANE_SHADER := preload("res://shaders/d07_harbor_crane_metal.gdshader")
const HARBOR_SHIP_HULL_SHADER := preload("res://shaders/d07_ship_hull.gdshader")
const HARBOR_SKYLINE_CITY_SHADER := preload("res://shaders/d07_skyline_city.gdshader")
const HARBOR_CATWALK_SHADER := preload("res://shaders/d07_harbor_catwalk.gdshader")
const HARBOR_OCEAN_SHADER := preload("res://shaders/d07_harbor_ocean.gdshader")
const HARBOR_WATER_FOAM_SHADER := preload("res://shaders/d07_water_foam.gdshader")
const HARBOR_WIND_CLOTH_SHADER := preload("res://shaders/d07_wind_cloth.gdshader")
const HARBOR_BRIDGE_STEEL_SHADER := preload("res://shaders/d07_bridge_steel.gdshader")
const HARBOR_SKYLINE_PARALLAX_SHADER := preload("res://shaders/d07_skyline_parallax.gdshader")
const HARBOR_VEHICLE_PAINT_SHADER := preload("res://shaders/d07_vehicle_paint.gdshader")
const HARBOR_SKYLINE_DIR: String = "res://assets/textures/harbor_skyline/"
const HARBOR_MODELS_DIR: String = "res://assets/models/harbor/"
const HARBOR_VEHICLES_DIR: String = "res://assets/models/harbor/vehicles/"

static var _glb_scene_cache: Dictionary = {}
static var _glb_aabb_cache: Dictionary = {}
static var _ocean_normal_macro: NoiseTexture2D = null
static var _ocean_normal_micro: NoiseTexture2D = null


static func _bind_ambientcg_pbr(sm: ShaderMaterial, subdir: String, prefix: String, has_metal: bool = true, has_ao: bool = false) -> void:
	var base := HARBOR_PBR_DIR + subdir + "/" + prefix + "_1K-JPG_"
	var alb := PixelArtFactory.load_pbr_texture(base + "Color.jpg")
	var nrm := PixelArtFactory.load_pbr_texture(base + "NormalGL.jpg")
	var rgh := PixelArtFactory.load_pbr_texture(base + "Roughness.jpg")
	if alb != null:
		sm.set_shader_parameter("albedo_tex", alb)
	if nrm != null:
		sm.set_shader_parameter("normal_tex", nrm)
	if rgh != null:
		sm.set_shader_parameter("rough_tex", rgh)
	if has_metal:
		var met := PixelArtFactory.load_pbr_texture(base + "Metalness.jpg")
		if met != null:
			sm.set_shader_parameter("metal_tex", met)
	if has_ao:
		var ao := PixelArtFactory.load_pbr_texture(base + "AmbientOcclusion.jpg")
		if ao != null:
			sm.set_shader_parameter("ao_tex", ao)


static func make_harbor_pier_concrete_mat(
	tint: Color = Color("#beb9ae"),
	wetness: float = 0.40,
	enable_stripes: bool = true,
	slab_scale: float = 0.40
) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = HARBOR_CONCRETE_SHADER
	_bind_ambientcg_pbr(sm, "pier_concrete", "Concrete034", false, false)
	sm.set_shader_parameter("concrete_tint", tint)
	sm.set_shader_parameter("puddle_tint", Color("#1e364c"))
	sm.set_shader_parameter("hazard_yellow", Color("#d69a20"))
	sm.set_shader_parameter("slab_scale", slab_scale)
	sm.set_shader_parameter("wetness", wetness)
	sm.set_shader_parameter("enable_quay_stripes", 1.0 if enable_stripes else 0.0)
	sm.set_shader_parameter("normal_depth", 1.80)
	return sm


static func make_harbor_container_mat(
	tint: Color = Color("#8c2428"),
	use_rust_pack: bool = false,
	enable_stencil: bool = true,
	rust_grime: float = 0.36
) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = HARBOR_CONTAINER_SHADER
	if use_rust_pack:
		_bind_ambientcg_pbr(sm, "container_rust", "CorrugatedSteel008C", true, true)
	else:
		_bind_ambientcg_pbr(sm, "container_corrugated", "CorrugatedSteel009", true, true)
	# Always bind CorrugatedSteel008C rust pack into secondary samplers for world-space rust patch blending!
	var r_base := HARBOR_PBR_DIR + "container_rust/CorrugatedSteel008C_1K-JPG_"
	var r_alb := PixelArtFactory.load_pbr_texture(r_base + "Color.jpg")
	var r_nrm := PixelArtFactory.load_pbr_texture(r_base + "NormalGL.jpg")
	var r_rgh := PixelArtFactory.load_pbr_texture(r_base + "Roughness.jpg")
	if r_alb != null:
		sm.set_shader_parameter("rust_albedo_tex", r_alb)
	if r_nrm != null:
		sm.set_shader_parameter("rust_normal_tex", r_nrm)
	if r_rgh != null:
		sm.set_shader_parameter("rust_rough_tex", r_rgh)
	sm.set_shader_parameter("container_tint", tint)
	sm.set_shader_parameter("stripe_color", Color("#eae8e0"))
	sm.set_shader_parameter("tex_scale", 0.66)
	sm.set_shader_parameter("rotate_uv_90", 0.0 if use_rust_pack else 1.0)
	sm.set_shader_parameter("rust_grime", clampf(rust_grime, 0.0, 0.85))
	sm.set_shader_parameter("enable_stencil_band", 0.90 if enable_stencil else 0.0)
	sm.set_shader_parameter("normal_depth", 2.25)
	return sm


static func make_harbor_crane_metal_mat(
	paint_tint: Color = Color("#c99422"),
	hazard_strength: float = 0.0,
	hazard_y: float = 1.15
) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = HARBOR_CRANE_SHADER
	_bind_ambientcg_pbr(sm, "crane_painted_yellow", "PaintedMetal001", true, false)
	sm.set_shader_parameter("crane_paint_tint", paint_tint)
	sm.set_shader_parameter("tex_scale", 0.56)
	sm.set_shader_parameter("hazard_band_strength", hazard_strength)
	sm.set_shader_parameter("hazard_band_y", hazard_y)
	sm.set_shader_parameter("hazard_band_half_h", 0.65)
	sm.set_shader_parameter("normal_depth", 1.60)
	return sm


static func make_harbor_bridge_steel_mat(
	steel_col: Color = Color("#edf2f6"),
	mist_strength: float = 0.14,
	rust_intensity: float = 0.06,
	tex_scale: float = 0.24,
	metal_override: float = 0.12,
	rough_override: float = 0.44
) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = HARBOR_BRIDGE_STEEL_SHADER
	_bind_ambientcg_pbr(sm, "pier_concrete", "Concrete034", false, false)
	sm.set_shader_parameter("steel_col", steel_col)
	sm.set_shader_parameter("shadow_sky_col", Color("#7ca4cc"))
	sm.set_shader_parameter("rust_col", Color("#6a7076"))
	sm.set_shader_parameter("mist_low", Color("#add6f5"))
	sm.set_shader_parameter("mist_high", Color("#92c6f0"))
	sm.set_shader_parameter("sun_dir", Vector3(0.7404, 0.4703, 0.4803).normalized())
	sm.set_shader_parameter("tex_scale", tex_scale)
	sm.set_shader_parameter("mist_strength", mist_strength)
	sm.set_shader_parameter("normal_depth", 0.85)
	sm.set_shader_parameter("rust_intensity", rust_intensity)
	sm.set_shader_parameter("metal_override", metal_override)
	sm.set_shader_parameter("rough_override", rough_override)
	return sm


static func make_harbor_ship_hull_mat(
	hull_tint: Color = Color("#1c232d"),
	salt_weathering: float = 0.26,
	tex_scale: float = 0.38,
	hull_mode: float = 0.0,
	mist_strength: float = 0.12,
	upper_tint: Color = Color("#d8e0e8"),
	deck_spacing: float = 1.65
) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = HARBOR_SHIP_HULL_SHADER
	_bind_ambientcg_pbr(sm, "ship_hull_metal", "PaintedMetal004", true, false)
	sm.set_shader_parameter("hull_tint", hull_tint)
	sm.set_shader_parameter("upper_tint", upper_tint)
	sm.set_shader_parameter("glass_tint", Color("#0a192a"))
	sm.set_shader_parameter("haze_color", Color("#b2d9f2"))
	sm.set_shader_parameter("hull_mode", hull_mode)
	sm.set_shader_parameter("tex_scale", tex_scale)
	sm.set_shader_parameter("waterline_y", -2.60)
	sm.set_shader_parameter("salt_weathering", clampf(salt_weathering, 0.0, 0.50))
	sm.set_shader_parameter("mist_strength", minf(mist_strength, 0.22))
	sm.set_shader_parameter("normal_depth", 1.35)
	sm.set_shader_parameter("deck_spacing", deck_spacing)
	return sm


static func make_skyline_parallax_mat(
	tex_filename: String,
	haze_amount: float = 0.22,
	haze_color: Color = Color(0.68, 0.84, 0.96),
	flip_x: bool = false,
	edge_fade_left: float = 0.06,
	edge_fade_right: float = 0.06,
	render_prio: int = -1,
	brightness: float = 1.08,
	layer_opacity: float = 1.0
) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = HARBOR_SKYLINE_PARALLAX_SHADER
	sm.render_priority = render_prio
	var tex_path := HARBOR_SKYLINE_DIR + tex_filename
	var tex := ResourceLoader.load(tex_path) as Texture2D
	if tex != null:
		sm.set_shader_parameter("skyline_tex", tex)
	sm.set_shader_parameter("haze_amount", clampf(haze_amount, 0.0, 0.95))
	sm.set_shader_parameter("haze_color", Vector3(haze_color.r, haze_color.g, haze_color.b))
	sm.set_shader_parameter("sun_tint", Vector3(1.03, 1.01, 0.98))
	sm.set_shader_parameter("brightness", brightness)
	sm.set_shader_parameter("contrast", 1.06)
	sm.set_shader_parameter("base_mist_strength", 0.14)
	sm.set_shader_parameter("flip_x", 1.0 if flip_x else 0.0)
	sm.set_shader_parameter("edge_fade_left", edge_fade_left)
	sm.set_shader_parameter("edge_fade_right", edge_fade_right)
	sm.set_shader_parameter("layer_opacity", layer_opacity)
	sm.set_meta("skyline_texture_path", tex_path)
	sm.set_meta("haze_amount", haze_amount)
	return sm


static func make_vehicle_paint_mat(paint_col: Color, mist_strength: float = 0.08) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = HARBOR_VEHICLE_PAINT_SHADER
	sm.set_shader_parameter("paint_color", Vector3(paint_col.r, paint_col.g, paint_col.b))
	sm.set_shader_parameter("trim_color", Vector3(0.14, 0.17, 0.21))
	sm.set_shader_parameter("glass_color", Vector3(0.045, 0.105, 0.165))
	sm.set_shader_parameter("mist_strength", mist_strength)
	return sm


static func make_skyline_facade_pbr_mat(
	pack_id: String = "glass_reflective",
	facade_col: Color = Color("#eef6fc"),
	uv_scale: Vector2 = Vector2(0.112, 0.120),
	facade_lift: float = 1.66,
	glass_refl: float = 0.72
) -> ShaderMaterial:
	## Real scanned ambientCG 1K PBR City Facade Material (micro-scale skyscraper window density!):
	##  - "glass_reflective"  -> city_facades/glass_reflective/Facade005_1K-JPG_*
	##  - "skyscraper_modern" -> city_facades/skyscraper_modern/Facade023A_1K-JPG_*
	##  - "office_grid"       -> city_facades/office_grid/Facade022C_1K-JPG_*
	var sm := ShaderMaterial.new()
	sm.shader = HARBOR_SKYLINE_CITY_SHADER
	var subdir := "city_facades/glass_reflective"
	var prefix := "Facade005"
	match pack_id:
		"skyscraper_modern":
			subdir = "city_facades/skyscraper_modern"
			prefix = "Facade023A"
		"office_grid":
			subdir = "city_facades/office_grid"
			prefix = "Facade022C"
		_:
			subdir = "city_facades/glass_reflective"
			prefix = "Facade005"
	_bind_ambientcg_pbr(sm, subdir, prefix, true, false)
	sm.set_shader_parameter("facade_base_col", facade_col)
	sm.set_shader_parameter("sky_refl_low", Color("#94ccf2"))
	sm.set_shader_parameter("sky_refl_high", Color("#3c84cc"))
	sm.set_shader_parameter("mist_near_col", Color("#a7d3f0"))
	sm.set_shader_parameter("mist_far_col", Color("#c3e3f8"))
	sm.set_shader_parameter("sun_dir", Vector3(0.7404, 0.4703, 0.4803).normalized())
	sm.set_shader_parameter("uv_scale", uv_scale)
	sm.set_shader_parameter("facade_lift", facade_lift)
	sm.set_shader_parameter("normal_depth", 1.05)
	sm.set_shader_parameter("glass_refl_boost", glass_refl)
	sm.set_shader_parameter("mist_start_z", 165.0)
	sm.set_shader_parameter("mist_end_z", 480.0)
	sm.set_shader_parameter("water_y", -2.60)
	sm.set_meta("facade_pack_id", pack_id)
	sm.set_meta("facade_prefix", prefix)
	sm.set_meta("uv_scale", uv_scale)
	return sm


static func make_skyline_city_mat(
	facade_col: Color = Color("#e8f2fa"),
	_lit_density: float = 0.22,
	_floor_h: float = 3.2,
	_bay_w: float = 2.3
) -> ShaderMaterial:
	return make_skyline_facade_pbr_mat("skyscraper_modern", facade_col, Vector2(0.118, 0.126), 1.68, 0.72)


static func make_harbor_catwalk_mat(
	tint: Color = Color("#aebbc8"),
	grate_scale: float = 0.92
) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = HARBOR_CATWALK_SHADER
	_bind_ambientcg_pbr(sm, "catwalk_grate", "DiamondPlate001", true, false)
	sm.set_shader_parameter("grate_tint", tint)
	sm.set_shader_parameter("grate_scale", grate_scale)
	sm.set_shader_parameter("normal_depth", 1.75)
	return sm


static func _ensure_ocean_normal_maps() -> void:
	if _ocean_normal_macro == null:
		var fn_macro := FastNoiseLite.new()
		fn_macro.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn_macro.seed = 4071
		fn_macro.frequency = 0.018
		fn_macro.fractal_type = FastNoiseLite.FRACTAL_FBM
		fn_macro.fractal_octaves = 3
		fn_macro.fractal_lacunarity = 2.0
		fn_macro.fractal_gain = 0.48
		var nt_macro := NoiseTexture2D.new()
		nt_macro.width = 512
		nt_macro.height = 512
		nt_macro.seamless = true
		nt_macro.seamless_blend_skirt = 0.18
		nt_macro.as_normal_map = true
		nt_macro.bump_strength = 3.6
		nt_macro.noise = fn_macro
		_ocean_normal_macro = nt_macro

	if _ocean_normal_micro == null:
		var fn_micro := FastNoiseLite.new()
		fn_micro.noise_type = FastNoiseLite.TYPE_PERLIN
		fn_micro.seed = 9083
		fn_micro.frequency = 0.048
		fn_micro.fractal_type = FastNoiseLite.FRACTAL_FBM
		fn_micro.fractal_octaves = 4
		fn_micro.fractal_lacunarity = 2.15
		fn_micro.fractal_gain = 0.50
		var nt_micro := NoiseTexture2D.new()
		nt_micro.width = 512
		nt_micro.height = 512
		nt_micro.seamless = true
		nt_micro.seamless_blend_skirt = 0.18
		nt_micro.as_normal_map = true
		nt_micro.bump_strength = 2.6
		nt_micro.noise = fn_micro
		_ocean_normal_micro = nt_micro


static func make_harbor_ocean_mat() -> ShaderMaterial:
	_ensure_ocean_normal_maps()
	var sm := ShaderMaterial.new()
	sm.shader = HARBOR_OCEAN_SHADER
	sm.set_shader_parameter("normal_map_macro", _ocean_normal_macro)
	sm.set_shader_parameter("normal_map_micro", _ocean_normal_micro)
	sm.set_shader_parameter("inner_turquoise", Color("#1a7496"))
	sm.set_shader_parameter("outer_cerulean", Color("#104d73"))
	sm.set_shader_parameter("grazing_sky_col", Color("#a2d2f0"))
	sm.set_shader_parameter("zenith_sky_col", Color("#3d8fd6"))
	sm.set_shader_parameter("sun_sparkle_col", Color("#fbffff"))
	sm.set_shader_parameter("foam_color", Color("#f2f9ff"))
	sm.set_shader_parameter("sun_dir", Vector3(0.7404, 0.4703, 0.4803).normalized())
	sm.set_shader_parameter("quay_wall_z", -5.8)
	sm.set_shader_parameter("wave_height", 0.036)
	sm.set_shader_parameter("wave_speed", 0.58)
	sm.set_shader_parameter("macro_scale", 0.014)
	sm.set_shader_parameter("micro_scale", 0.046)
	sm.set_shader_parameter("normal_strength", 0.72)
	sm.set_meta("dual_normal_map", true)
	return sm


static func make_harbor_water_foam_mat(
	foam_mode: int = 0,
	foam_intensity: float = 0.88,
	shadow_intensity: float = 0.62,
	foam_scale: float = 1.0,
	lap_speed: float = 1.45
) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = HARBOR_WATER_FOAM_SHADER
	sm.set_shader_parameter("foam_col", Color(0.955, 0.988, 1.0, 0.90))
	sm.set_shader_parameter("shadow_col", Color(0.018, 0.088, 0.142, 0.66))
	sm.set_shader_parameter("foam_mode", foam_mode)
	sm.set_shader_parameter("foam_scale", foam_scale)
	sm.set_shader_parameter("lap_speed", lap_speed)
	sm.set_shader_parameter("foam_intensity", foam_intensity)
	sm.set_shader_parameter("shadow_intensity", shadow_intensity)
	return sm


static func create_harbor_steam_wisp(kind: String = "grate_wisp") -> GPUParticles3D:
	## Subtle, wispy, translucent coastal steam plume (alpha <= 0.18 — NEVER thick cotton balls!).
	var particles := GPUParticles3D.new()
	particles.name = "HarborSteamWisp_%s" % kind
	particles.add_to_group("soft_steam_vfx")
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb = AABB(Vector3(-2.0, -0.5, -2.0), Vector3(4.0, 5.0, 4.0))
	var is_headless := (DisplayServer.get_name() == "headless")
	particles.emitting = not is_headless
	particles.visible = not is_headless

	particles.amount = 8 if kind == "grate_wisp" else 10
	particles.lifetime = 2.2 if kind == "grate_wisp" else 1.85
	particles.preprocess = 1.2

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(0.22, 0.02, 0.12)
	proc.direction = Vector3(0.14, 1.0, -0.06)
	proc.spread = 11.0
	proc.initial_velocity_min = 0.48
	proc.initial_velocity_max = 0.85
	proc.gravity = Vector3(0.18, 0.12, -0.04)
	proc.damping_min = 0.24
	proc.damping_max = 0.38
	proc.angle_min = -18.0
	proc.angle_max = 18.0
	proc.angular_velocity_min = -8.0
	proc.angular_velocity_max = 8.0
	proc.scale_min = 0.72
	proc.scale_max = 1.08

	var sc := Curve.new()
	sc.min_value = 0.0
	sc.max_value = 1.6
	sc.add_point(Vector2(0.0, 0.34))
	sc.add_point(Vector2(0.40, 0.76))
	sc.add_point(Vector2(1.0, 1.22))
	var ct := CurveTexture.new()
	ct.curve = sc
	proc.scale_curve = ct

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.24, 0.65, 1.0])
	var peak_a := 0.16 if kind == "grate_wisp" else 0.19
	var mid_a := 0.09 if kind == "grate_wisp" else 0.11
	grad.colors = PackedColorArray([
		Color(0.86, 0.92, 0.96, 0.0),
		Color(0.88, 0.93, 0.97, peak_a),
		Color(0.82, 0.90, 0.96, mid_a),
		Color(0.82, 0.90, 0.96, 0.0),
	])
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	proc.color_ramp = gt

	var quad := QuadMesh.new()
	# Slim, vertically elongated wisp instead of bulky round cotton puff
	quad.size = Vector2(0.32, 0.56)
	quad.material = VfxFactory.get_soft_smoke_material(Color(0.92, 0.96, 1.0, 0.88))
	particles.process_material = proc
	particles.draw_pass_1 = quad
	return particles


static func _bind_d07_pbr_set(sm: ShaderMaterial, stem: String) -> void:
	var alb := PixelArtFactory.load_pbr_texture(D07_TEX_DIR + stem + "_albedo.png")
	var nrm := PixelArtFactory.load_pbr_texture(D07_TEX_DIR + stem + "_normal.png")
	var rgh := PixelArtFactory.load_pbr_texture(D07_TEX_DIR + stem + "_rough.png")
	if alb != null:
		sm.set_shader_parameter("albedo_tex", alb)
	if nrm != null:
		sm.set_shader_parameter("normal_tex", nrm)
	if rgh != null:
		sm.set_shader_parameter("rough_tex", rgh)


static func make_rust_steel_mat(
	base_iron: Color = Color("#5a626b"),
	rust_col: Color = Color("#8f4320"),
	rust_amt: float = 0.44,
	corrugation: float = 0.85,
	hazard_strength: float = 0.0,
	hazard_y: float = 1.05
) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = D07_RUST_STEEL_SHADER
	_bind_d07_pbr_set(sm, "d07_rusted_corrugated")
	sm.set_shader_parameter("base_iron_color", base_iron)
	sm.set_shader_parameter("rust_color", rust_col)
	sm.set_shader_parameter("dark_rust_color", rust_col.darkened(0.42))
	sm.set_shader_parameter("plate_scale", 0.38 if corrugation > 0.5 else 0.48)
	sm.set_shader_parameter("rust_amount", rust_amt)
	sm.set_shader_parameter("oil_streak_strength", 0.46)
	sm.set_shader_parameter("corrugation_strength", corrugation)
	sm.set_shader_parameter("hazard_band_strength", hazard_strength)
	sm.set_shader_parameter("hazard_band_y", hazard_y)
	sm.set_shader_parameter("normal_depth", 1.20 if corrugation > 0.5 else 0.92)
	return sm


static func make_cracked_concrete_mat(
	light_col: Color = Color("#7e746c"),
	dark_col: Color = Color("#544d47"),
	dust_col: Color = Color("#8c5e3e"),
	enable_stripes: bool = true,
	crack_amt: float = 0.78,
	use_pillar_tex: bool = false
) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = D07_CRACKED_CONCRETE_SHADER
	_bind_d07_pbr_set(sm, "d07_concrete_pillar" if use_pillar_tex else "d07_cracked_viaduct")
	sm.set_shader_parameter("concrete_light", light_col)
	sm.set_shader_parameter("concrete_dark", dark_col)
	sm.set_shader_parameter("dust_tint", dust_col)
	sm.set_shader_parameter("lane_paint_color", Color("#d89c3a"))
	sm.set_shader_parameter("rebar_rust_color", Color("#7c381c"))
	sm.set_shader_parameter("slab_scale", 0.22 if use_pillar_tex else 0.24)
	sm.set_shader_parameter("crack_intensity", crack_amt)
	sm.set_shader_parameter("enable_lane_stripes", 1.0 if enable_stripes else 0.0)
	sm.set_shader_parameter("normal_depth", 1.15 if use_pillar_tex else 1.05)
	return sm


static func make_concrete_pillar_mat(
	light_col: Color = Color("#746e6a"),
	dark_col: Color = Color("#4a4543"),
	dust_col: Color = Color("#7d563c")
) -> ShaderMaterial:
	return make_cracked_concrete_mat(light_col, dark_col, dust_col, false, 0.74, true)


static func make_industrial_grate_mat(
	grate_tint: Color = Color("#e8eef4"),
	grate_scale: float = 0.68
) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = D07_INDUSTRIAL_GRATE_SHADER
	_bind_d07_pbr_set(sm, "d07_industrial_grate")
	sm.set_shader_parameter("grate_tint", grate_tint)
	sm.set_shader_parameter("grate_scale", grate_scale)
	sm.set_shader_parameter("normal_depth", 1.25)
	return sm


static func make_matte_mat(col: Color, rough: float = 0.82, metal: float = 0.18) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func make_emissive_mat(albedo: Color, emit_col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emit_col
	m.emission_energy_multiplier = energy
	m.roughness = 0.42
	return m


static func add_box(parent: Node, box_name: String, sz: Vector3, pos: Vector3, mat: Material, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = box_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func add_cyl(parent: Node, cyl_name: String, radius: float, height: float, pos: Vector3, rot_deg: Vector3, mat: Material, segs: int = 10, shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = cyl_name
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# ==============================================================================
# PART 1: RECESSED DARK-FRAMED MULTI-PANE WINDOWS & FACADE BREAK-UP
# ==============================================================================

static func spawn_recessed_window(
	parent: Node,
	win_name: String,
	center_pos: Vector3,
	width: float,
	height: float,
	mode: String,
	tint: Color,
	seed_val: float
) -> Node3D:
	## Spawns a deeply layered dark-metallic multi-pane window mounted flush against a facade
	## facing +Z. Supports modes: "lit_amber", "lit_cyan", "unlit", "shuttered", "boarded".
	## Never produces flat solid pink/neon rectangles.
	var root := Node3D.new()
	root.name = win_name
	root.position = center_pos
	root.add_to_group("d07_recessed_windows")
	root.set_meta("window_mode", mode)
	root.set_meta("window_tint", tint)
	parent.add_child(root)

	var frame_mat := make_matte_mat(Color("#19212a"), 0.52, 0.62)
	var dark_reveal := make_matte_mat(Color("#0b1017"), 0.90, 0.15)
	var sill_mat := PixelArtFactory.get_metal_material()

	# Recessed outer shadow casing & deep perimeter jambs/head/sill
	add_box(root, "OuterCasing", Vector3(width + 0.14, height + 0.14, 0.10), Vector3(0.0, 0.0, 0.03), dark_reveal, false)
	add_box(root, "Sill", Vector3(width + 0.24, 0.085, 0.24), Vector3(0.0, -height * 0.5 - 0.03, 0.10), sill_mat, false)
	add_box(root, "HeadLintel", Vector3(width + 0.22, 0.09, 0.20), Vector3(0.0, height * 0.5 + 0.03, 0.08), frame_mat, false)
	add_box(root, "JambL", Vector3(0.08, height + 0.04, 0.18), Vector3(-width * 0.5 - 0.02, 0.0, 0.07), frame_mat, false)
	add_box(root, "JambR", Vector3(0.08, height + 0.04, 0.18), Vector3(width * 0.5 + 0.02, 0.0, 0.07), frame_mat, false)

	if mode == "shuttered":
		# Corrugated security roll-down shutter + top roller hood box
		add_box(root, "ShutterPanel", Vector3(width - 0.04, height - 0.06, 0.06), Vector3(0.0, -0.02, 0.06), PixelArtFactory.get_shutter_material(), false)
		add_box(root, "ShutterHood", Vector3(width + 0.18, 0.20, 0.24), Vector3(0.0, height * 0.5 - 0.02, 0.11), frame_mat, false)
		return root

	var is_lit := (mode == "lit_amber" or mode == "lit_cyan")
	var safe_tint := tint
	if mode == "lit_amber":
		safe_tint = tint.lerp(Color("#e6a252"), 0.55)
	elif mode == "lit_cyan":
		safe_tint = tint.lerp(Color("#54a8b8"), 0.55)
	else:
		safe_tint = Color("#1b2c3b")

	var glow := 0.04
	if mode == "lit_amber":
		glow = 0.46 + 0.10 * fposmod(seed_val * 0.37, 1.0)
	elif mode == "lit_cyan":
		glow = 0.36 + 0.08 * fposmod(seed_val * 0.41, 1.0)

	var blind_amt := 0.52 if is_lit else 0.35
	var curtain_amt := 0.44 if is_lit else 0.25
	var interior_mat := PixelArtFactory.create_recessed_window_interior_material(is_lit, safe_tint, seed_val, glow, blind_amt, curtain_amt)

	var pane_quad := QuadMesh.new()
	pane_quad.size = Vector2(width - 0.08, height - 0.08)
	var interior := MeshInstance3D.new()
	interior.name = "RecessedInterior"
	interior.mesh = pane_quad
	interior.material_override = interior_mat
	interior.position = Vector3(0.0, 0.0, 0.086)
	interior.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(interior)

	# 3D Venetian blind slats across upper recess
	var blind_mat := make_matte_mat(Color("#1d2630"), 0.72, 0.25)
	for bi in range(3):
		var by := height * (0.34 - float(bi) * 0.10)
		add_box(root, "BlindSlat_%d" % bi, Vector3(width - 0.12, 0.024, 0.035), Vector3(0.0, by, 0.102), blind_mat, false)

	# Multi-pane steel mullions (vertical + horizontal transom)
	add_box(root, "MullionV", Vector3(0.048, height - 0.06, 0.055), Vector3(0.0, 0.0, 0.115), frame_mat, false)
	add_box(root, "TransomH", Vector3(width - 0.06, 0.044, 0.055), Vector3(0.0, height * 0.12, 0.115), frame_mat, false)
	if width >= 1.9:
		add_box(root, "MullionL", Vector3(0.042, height - 0.06, 0.055), Vector3(-width * 0.28, 0.0, 0.115), frame_mat, false)
		add_box(root, "MullionR", Vector3(0.042, height - 0.06, 0.055), Vector3(width * 0.28, 0.0, 0.115), frame_mat, false)

	# Translucent weathered outer glass sheen
	var glass_mat := StandardMaterial3D.new()
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.albedo_color = Color(0.06, 0.10, 0.15, 0.30 if is_lit else 0.44)
	glass_mat.roughness = 0.08
	glass_mat.metallic = 0.32
	var glass_q := QuadMesh.new()
	glass_q.size = Vector2(width - 0.08, height - 0.08)
	var glass := MeshInstance3D.new()
	glass.name = "OuterGlass"
	glass.mesh = glass_q
	glass.material_override = glass_mat
	glass.position = Vector3(0.0, 0.0, 0.128)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glass)

	if mode == "boarded":
		# Weathered wooden/steel planks nailed diagonally/horizontally across window
		var plank_mat := PixelArtFactory.get_crate_material()
		var p1 := add_box(root, "BoardPlank_0", Vector3(width + 0.08, 0.16, 0.045), Vector3(0.0, 0.22, 0.155), plank_mat, false)
		p1.rotation_degrees.z = -5.5
		var p2 := add_box(root, "BoardPlank_1", Vector3(width + 0.08, 0.16, 0.045), Vector3(0.0, -0.04, 0.155), plank_mat, false)
		p2.rotation_degrees.z = 3.0
		var p3 := add_box(root, "BoardPlank_2", Vector3(width + 0.08, 0.15, 0.045), Vector3(0.0, -0.30, 0.155), plank_mat, false)
		p3.rotation_degrees.z = -2.5

	return root


static func spawn_facade_awning(
	parent: Node,
	awning_name: String,
	wall_pos: Vector3,
	width: float,
	depth: float,
	col_a: Color,
	col_b: Color,
	corrugated: bool = true
) -> Node3D:
	## Sloped corrugated steel or striped fabric awning with angled support brackets.
	var root := Node3D.new()
	root.name = awning_name
	root.position = wall_pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var mat: Material = PixelArtFactory.create_corrugated_container_material(col_a) if corrugated else PixelArtFactory.get_striped_awning_material(col_a, col_b)
	var metal_mat := PixelArtFactory.get_metal_material()

	var roof := add_box(root, "AwningDeck", Vector3(width, 0.07, depth), Vector3(0.0, 0.0, depth * 0.48), mat, false)
	roof.rotation_degrees.x = 18.0
	add_box(root, "AwningFrontLip", Vector3(width + 0.04, 0.11, 0.04), Vector3(0.0, -depth * 0.15, depth * 0.94), metal_mat, false)
	for side: float in [-1.0, 1.0]:
		var bx: float = side * (width * 0.44)
		var strut := add_box(root, "AwningBracket_%d" % int(side), Vector3(0.05, 0.05, depth * 0.88), Vector3(bx, -0.22, depth * 0.40), metal_mat, false)
		strut.rotation_degrees.x = -22.0
	return root


static func spawn_wall_ac_unit(
	parent: Node,
	unit_name: String,
	wall_pos: Vector3,
	spinning_fans: Array[Node3D]
) -> Node3D:
	## Exterior industrial AC compressor box on steel wall brackets with spinning fan blades & refrigerant pipe.
	var root := Node3D.new()
	root.name = unit_name
	root.position = wall_pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var body_mat := make_matte_mat(Color("#54606c"), 0.72, 0.35)
	var metal_mat := PixelArtFactory.get_metal_material()
	var cavity_mat := make_matte_mat(Color("#090d12"), 0.92, 0.10)
	var pipe_mat := make_matte_mat(Color("#4c3a30"), 0.65, 0.55)

	add_box(root, "ACChassis", Vector3(0.96, 0.64, 0.46), Vector3(0.0, 0.0, 0.24), body_mat, false)
	add_box(root, "ACTopCap", Vector3(1.00, 0.05, 0.50), Vector3(0.0, 0.33, 0.24), metal_mat, false)
	add_box(root, "ACRecess", Vector3(0.46, 0.46, 0.04), Vector3(-0.16, 0.0, 0.46), cavity_mat, false)

	# Protective grille bars over right condenser side
	for gi in range(4):
		add_box(root, "ACGrille_%d" % gi, Vector3(0.24, 0.03, 0.03), Vector3(0.28, -0.18 + float(gi) * 0.12, 0.48), metal_mat, false)

	# Spinning 4-blade fan hub
	var hub := Node3D.new()
	hub.name = "ACFanHub"
	hub.position = Vector3(-0.16, 0.0, 0.485)
	root.add_child(hub)
	for bi in range(4):
		var blade := add_box(hub, "Blade_%d" % bi, Vector3(0.38, 0.075, 0.015), Vector3.ZERO, metal_mat, false)
		blade.rotation_degrees.z = float(bi) * 45.0
	spinning_fans.append(hub)

	# Front circular guard ring hint + mounting L-brackets + copper pipe
	add_box(root, "GuardBarH", Vector3(0.46, 0.022, 0.02), Vector3(-0.16, 0.0, 0.505), metal_mat, false)
	add_box(root, "GuardBarV", Vector3(0.022, 0.46, 0.02), Vector3(-0.16, 0.0, 0.505), metal_mat, false)
	for sx: float in [-0.36, 0.36]:
		add_box(root, "BracketV_%d" % int(sx * 10), Vector3(0.05, 0.32, 0.05), Vector3(sx, -0.40, 0.04), metal_mat, false)
		add_box(root, "BracketH_%d" % int(sx * 10), Vector3(0.05, 0.05, 0.46), Vector3(sx, -0.34, 0.24), metal_mat, false)
	add_cyl(root, "CopperPipe", 0.032, 0.65, Vector3(0.54, -0.10, 0.14), Vector3(0.0, 0.0, 18.0), pipe_mat, 8, false)
	return root


static func spawn_drainpipe(
	parent: Node,
	pipe_name: String,
	x_pos: float,
	y_bottom: float,
	y_top: float,
	front_z: float
) -> Node3D:
	## Vertical rusty rainwater drainpipe mounted down a building edge with steel clamps & bottom elbow.
	var root := Node3D.new()
	root.name = pipe_name
	root.position = Vector3(x_pos, y_bottom, front_z + 0.08)
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var h := maxf(1.2, y_top - y_bottom)
	var rust_mat := make_matte_mat(Color("#4c352a"), 0.78, 0.42)
	var clamp_mat := PixelArtFactory.get_metal_material()

	add_cyl(root, "PipeMain", 0.062, h, Vector3(0.0, h * 0.5, 0.0), Vector3.ZERO, rust_mat, 8, false)
	add_box(root, "TopFunnel", Vector3(0.24, 0.22, 0.20), Vector3(0.0, h - 0.10, 0.02), clamp_mat, false)
	var elbow := add_cyl(root, "SplashElbow", 0.062, 0.28, Vector3(0.0, 0.12, 0.09), Vector3(42.0, 0.0, 0.0), rust_mat, 8, false)
	elbow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var cy := 0.9
	var ci := 0
	while cy < h - 0.5:
		add_box(root, "Clamp_%d" % ci, Vector3(0.18, 0.055, 0.16), Vector3(0.0, cy, -0.02), clamp_mat, false)
		cy += 2.2
		ci += 1
	return root


static func spawn_wall_junction_box(
	parent: Node,
	box_name: String,
	wall_pos: Vector3,
	led_col: Color = Color("#ffae52")
) -> Node3D:
	## Weathered electrical junction cabinet + conduit pipes + tiny glowing status LED.
	var root := Node3D.new()
	root.name = box_name
	root.position = wall_pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var box_mat := make_matte_mat(Color("#2a323b"), 0.62, 0.48)
	var metal_mat := PixelArtFactory.get_metal_material()
	var led_mat := make_emissive_mat(led_col.lightened(0.15), led_col, 1.35)

	add_box(root, "JBoxBody", Vector3(0.46, 0.62, 0.20), Vector3(0.0, 0.0, 0.10), box_mat, false)
	add_box(root, "JBoxDoor", Vector3(0.38, 0.52, 0.04), Vector3(0.0, 0.0, 0.205), metal_mat, false)
	add_box(root, "JBoxLED", Vector3(0.05, 0.05, 0.03), Vector3(0.12, 0.18, 0.225), led_mat, false)
	add_cyl(root, "ConduitUp", 0.028, 1.4, Vector3(-0.10, 0.95, 0.08), Vector3.ZERO, metal_mat, 6, false)
	add_cyl(root, "ConduitDown", 0.028, 1.1, Vector3(0.10, -0.82, 0.08), Vector3.ZERO, metal_mat, 6, false)
	return root


static func spawn_recessed_shutter_bay(parent: Node, bay_name: String, base_pos: Vector3, width: float, height: float) -> Node3D:
	## Ground-floor recessed corrugated steel roll-up storefront shutter.
	var root := Node3D.new()
	root.name = bay_name
	root.position = base_pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	add_box(root, "ShutterLeaf", Vector3(width - 0.14, height - 0.16, 0.08), Vector3(0.0, height * 0.5, 0.04), PixelArtFactory.get_shutter_material(), false)
	add_box(root, "TrackL", Vector3(0.09, height, 0.16), Vector3(-width * 0.5 + 0.04, height * 0.5, 0.08), metal_mat, false)
	add_box(root, "TrackR", Vector3(0.09, height, 0.16), Vector3(width * 0.5 - 0.04, height * 0.5, 0.08), metal_mat, false)
	add_box(root, "HoodBox", Vector3(width + 0.14, 0.24, 0.24), Vector3(0.0, height - 0.08, 0.11), metal_mat, false)
	return root


# ==============================================================================
# PART 2: SUB-ZONE 1..4 STREET LIFE & INDUSTRIAL PROPS (STRICTLY Z <= -2.4)
# ==============================================================================

static func spawn_ticket_turnstiles(parent: Node, base_pos: Vector3, count: int = 3) -> Node3D:
	var root := Node3D.new()
	root.name = "MetroTicketTurnstiles"
	root.position = base_pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var steel_mat := PixelArtFactory.get_metal_material()
	var body_mat := make_matte_mat(Color("#273340"), 0.45, 0.60)
	var cyan_led := make_emissive_mat(Color("#7cf2ea"), Color("#4ecdc4"), 1.35)
	var amber_led := make_emissive_mat(Color("#ffc87c"), Color("#ff9e44"), 1.25)

	var spacing := 0.88
	for i in range(count + 1):
		var gx := (float(i) - float(count) * 0.5) * spacing
		add_box(root, "TurnstileBody_%d" % i, Vector3(0.22, 0.96, 0.78), Vector3(gx, 0.48, 0.0), body_mat, false)
		add_box(root, "TurnstileCap_%d" % i, Vector3(0.26, 0.06, 0.82), Vector3(gx, 0.98, 0.0), steel_mat, false)
		add_box(root, "TurnstileLED_%d" % i, Vector3(0.10, 0.05, 0.04), Vector3(gx, 0.84, 0.40), cyan_led if i < count else amber_led, false)
		if i < count:
			# Metallic tripod barrier arms inside aisle
			var arm := add_cyl(root, "Arm_%d" % i, 0.018, 0.52, Vector3(gx + 0.36, 0.74, 0.12), Vector3(0.0, 0.0, 90.0), steel_mat, 6, false)
			arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


static func spawn_departure_kiosk(parent: Node, pos: Vector3) -> Node3D:
	## Glowing transit departure timetable monolith for the D07 Metro Platform.
	var root := Node3D.new()
	root.name = "MetroDepartureKiosk"
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	var frame_mat := make_matte_mat(Color("#151c24"), 0.52, 0.62)

	add_box(root, "Plinth", Vector3(2.45, 0.24, 0.46), Vector3(0.0, 0.12, 0.0), frame_mat, false)
	add_box(root, "PillarL", Vector3(0.16, 2.25, 0.26), Vector3(-1.08, 1.24, 0.0), metal_mat, false)
	add_box(root, "PillarR", Vector3(0.16, 2.25, 0.26), Vector3(1.08, 1.24, 0.0), metal_mat, false)
	add_box(root, "BoardCabinet", Vector3(2.35, 1.32, 0.22), Vector3(0.0, 1.66, 0.0), frame_mat, false)

	var qm_top := QuadMesh.new()
	qm_top.size = Vector2(2.12, 0.42)
	var header := MeshInstance3D.new()
	header.name = "ScheduleHeader"
	header.mesh = qm_top
	header.material_override = PixelArtFactory.create_weathered_sign_material("DEPARTURES // L04", Color("#5ce8e0"), Color("#09131c"), 128, 28, 0.85)
	header.position = Vector3(0.0, 2.02, 0.12)
	header.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(header)

	var qm_row1 := QuadMesh.new()
	qm_row1.size = Vector2(2.12, 0.34)
	var row1 := MeshInstance3D.new()
	row1.name = "ScheduleRow1"
	row1.mesh = qm_row1
	row1.material_override = PixelArtFactory.create_weathered_sign_material("SEC 04 .... ON TIME", Color("#ffb45c"), Color("#0a1118"), 144, 24, 0.72)
	row1.position = Vector3(0.0, 1.60, 0.12)
	row1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(row1)

	var qm_row2 := QuadMesh.new()
	qm_row2.size = Vector2(2.12, 0.34)
	var row2 := MeshInstance3D.new()
	row2.name = "ScheduleRow2"
	row2.mesh = qm_row2
	row2.material_override = PixelArtFactory.create_weathered_sign_material("SPIRE ..... LOCKED", Color("#e86c5a"), Color("#0a1118"), 144, 24, 0.68)
	row2.position = Vector3(0.0, 1.24, 0.12)
	row2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(row2)

	var kl := OmniLight3D.new()
	kl.light_color = Color("#6be6e0")
	kl.light_energy = 0.85
	kl.omni_range = 4.2
	kl.light_volumetric_fog_energy = 0.0
	kl.shadow_enabled = false
	kl.position = Vector3(0.0, 1.65, 0.68)
	root.add_child(kl)
	return root


static func spawn_vending_machine(parent: Node, node_name: String, pos: Vector3, glow_col: Color, header_label: String = "SYNTH-DRINK") -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	var dark_slot := make_matte_mat(Color("#090d12"), 0.88, 0.15)
	add_box(root, "VendBody", Vector3(0.96, 1.94, 0.56), Vector3(0.0, 0.97, 0.0), metal_mat, false)
	add_box(root, "VendSlot", Vector3(0.68, 0.24, 0.06), Vector3(0.0, 0.34, 0.27), dark_slot, false)

	var hdr_q := QuadMesh.new()
	hdr_q.size = Vector2(0.80, 0.18)
	var hdr := MeshInstance3D.new()
	hdr.name = "VendHeader"
	hdr.mesh = hdr_q
	hdr.material_override = PixelArtFactory.create_weathered_sign_material(header_label, glow_col, Color("#0b121a"), 96, 20, 0.65)
	hdr.position = Vector3(0.0, 1.79, 0.29)
	hdr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(hdr)

	var scr_q := QuadMesh.new()
	scr_q.size = Vector2(0.70, 1.04)
	var scr := MeshInstance3D.new()
	scr.name = "VendFront"
	scr.mesh = scr_q
	scr.material_override = PixelArtFactory.get_vending_front_material(glow_col)
	scr.position = Vector3(-0.04, 1.14, 0.292)
	scr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(scr)

	var vl := OmniLight3D.new()
	vl.light_color = glow_col
	vl.light_energy = 0.80
	vl.omni_range = 3.8
	vl.light_volumetric_fog_energy = 0.0
	vl.shadow_enabled = false
	vl.position = Vector3(0.0, 1.25, 0.68)
	root.add_child(vl)
	return root


static func spawn_street_bench(parent: Node, bench_name: String, pos: Vector3) -> Node3D:
	var bench_part := PixelArtFactory.load_model_part("street_clutter_kit", "Clutter_MetalBench")
	if bench_part != null:
		bench_part.name = bench_name
		bench_part.position = pos
		bench_part.add_to_group("d07_decorative_props")
		parent.add_child(bench_part)
		return bench_part

	var root := Node3D.new()
	root.name = bench_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)
	var slat_mat := PixelArtFactory.get_crate_material()
	var leg_mat := PixelArtFactory.get_metal_material()
	add_box(root, "Seat", Vector3(1.62, 0.08, 0.44), Vector3(0.0, 0.44, 0.0), slat_mat, false)
	add_box(root, "Back", Vector3(1.62, 0.36, 0.07), Vector3(0.0, 0.68, -0.18), slat_mat, false)
	add_box(root, "LegL", Vector3(0.10, 0.44, 0.40), Vector3(-0.66, 0.22, 0.0), leg_mat, false)
	add_box(root, "LegR", Vector3(0.10, 0.44, 0.40), Vector3(0.66, 0.22, 0.0), leg_mat, false)
	return root


static func spawn_slum_food_stall(
	parent: Node,
	stall_name: String,
	pos: Vector3,
	accent_col: Color,
	sign_glyphs: Array,
	sub_label: String,
	with_stools: bool = true,
	with_steam: bool = true,
	compact_catwalk: bool = false
) -> Node3D:
	## Active street food / ramen / synth-parts stall with warm lanterns, steaming noodle pot,
	## stacked plastic stools, and striped corrugated awning. Strictly fits Z <= -2.40!
	var root := Node3D.new()
	root.name = stall_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	root.add_to_group("d07_market_stalls")
	parent.add_child(root)

	var metal_mat := make_matte_mat(Color("#7c8ea0"), 0.42, 0.56)
	var counter_mat := make_matte_mat(Color("#c4d3e0"), 0.50, 0.24)
	var wood_top := PixelArtFactory.get_crate_material()
	var pot_mat := make_matte_mat(Color("#9aa8b6"), 0.30, 0.72)
	var awning_mat := PixelArtFactory.get_striped_awning_material(accent_col, Color("#eef4fa"))

	var w := 2.45 if compact_catwalk else 2.85
	var d := 0.68 if compact_catwalk else 0.78
	var h := 2.25 if compact_catwalk else 2.42

	# Counter body & stainless/wood serving ledge
	add_box(root, "CounterBody", Vector3(w, 0.90, d), Vector3(0.0, 0.45, 0.0), counter_mat, false)
	add_box(root, "CounterTop", Vector3(w + 0.14, 0.07, d + 0.12), Vector3(0.0, 0.93, 0.03), wood_top, false)
	# Corner posts + sloped canopy
	for sx: float in [-w * 0.46, w * 0.46]:
		add_cyl(root, "PostF_%d" % int(sx * 10), 0.032, h, Vector3(sx, h * 0.5, d * 0.44), Vector3.ZERO, metal_mat, 6, false)
		add_cyl(root, "PostB_%d" % int(sx * 10), 0.032, h + 0.12, Vector3(sx, (h + 0.12) * 0.5, -d * 0.44), Vector3.ZERO, metal_mat, 6, false)
	var roof := add_box(root, "StallAwning", Vector3(w + 0.36, 0.09, d + 0.36), Vector3(0.0, h + 0.06, 0.06), awning_mat, false)
	roof.rotation_degrees.x = 12.0

	# Glowing Chinatown/Kanji stall banner mounted under awning
	var hdr_q := QuadMesh.new()
	hdr_q.size = Vector2(w * 0.74, 0.44)
	var hdr := MeshInstance3D.new()
	hdr.name = "StallSignFace"
	hdr.mesh = hdr_q
	hdr.material_override = PixelArtFactory.create_chinatown_sign_material(sign_glyphs, sub_label, accent_col, Color("#120b0d"), false, 0.78)
	hdr.position = Vector3(0.0, h - 0.18, d * 0.48 + 0.04)
	hdr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(hdr)

	# Glowing warm paper lanterns flanking the awning
	var lant_red := make_emissive_mat(Color("#e05542"), Color("#f26b48"), 1.05)
	var lant_amber := make_emissive_mat(Color("#ebb052"), Color("#ffaa44"), 1.0)
	for li in range(2):
		var lx := (-w * 0.46) if li == 0 else (w * 0.46)
		add_cyl(root, "Lantern_%d" % li, 0.095, 0.24, Vector3(lx, h - 0.24, d * 0.52), Vector3.ZERO, lant_red if li == 0 else lant_amber, 8, false)
		add_cyl(root, "LanternCapT_%d" % li, 0.065, 0.025, Vector3(lx, h - 0.11, d * 0.52), Vector3.ZERO, metal_mat, 8, false)
		add_cyl(root, "LanternCapB_%d" % li, 0.065, 0.025, Vector3(lx, h - 0.37, d * 0.52), Vector3.ZERO, metal_mat, 8, false)

	# Steaming noodle pot + condiment bottles on counter
	if with_steam:
		add_cyl(root, "NoodlePot", 0.19, 0.24, Vector3(-0.48, 1.08, 0.02), Vector3.ZERO, pot_mat, 10, false)
		add_cyl(root, "NoodlePotRim", 0.21, 0.03, Vector3(-0.48, 1.20, 0.02), Vector3.ZERO, metal_mat, 10, false)
		var steam := VfxFactory.create_steam_particles("noodle_steam")
		steam.position = Vector3(-0.48, 1.24, 0.02)
		root.add_child(steam)
	else:
		# Synth-parts display boxes on counter
		add_box(root, "PartsCaseA", Vector3(0.42, 0.22, 0.28), Vector3(-0.55, 1.08, 0.0), make_matte_mat(Color("#2d4752"), 0.55, 0.45), false)
		add_box(root, "PartsCaseB", Vector3(0.32, 0.16, 0.22), Vector3(0.42, 1.05, 0.02), make_matte_mat(Color("#5c4430"), 0.60, 0.35), false)

	# Stacked plastic stools tucked neatly beside the stall (at Z = pos.z + 0.15 so still <= -2.4!)
	if with_stools:
		var stool_red := make_matte_mat(Color("#8c3234"), 0.42, 0.06)
		var stool_teal := make_matte_mat(Color("#285862"), 0.42, 0.06)
		for si in range(3):
			var sy := 0.22 + float(si) * 0.095
			add_box(root, "StackedStool_%d" % si, Vector3(0.32, 0.06, 0.32), Vector3(w * 0.5 + 0.32, sy + 0.22, 0.08), stool_red if si % 2 == 0 else stool_teal, false)
		for lx: float in [-0.12, 0.12]:
			for lz: float in [-0.12, 0.12]:
				add_cyl(root, "StoolLeg_%d_%d" % [int(lx * 100), int(lz * 100)], 0.018, 0.42, Vector3(w * 0.5 + 0.32 + lx, 0.21, 0.08 + lz), Vector3.ZERO, stool_red, 6, false)
		# Standalone customer stool tucked at counter side
		add_box(root, "SideStoolTop", Vector3(0.32, 0.06, 0.32), Vector3(-w * 0.5 - 0.30, 0.44, 0.06), stool_teal, false)
		for lx: float in [-0.11, 0.11]:
			add_cyl(root, "SideStoolLeg_%d" % int(lx * 100), 0.018, 0.42, Vector3(-w * 0.5 - 0.30 + lx, 0.21, 0.06), Vector3.ZERO, stool_teal, 6, false)

	# Warm intimate stall pool light
	var sl := OmniLight3D.new()
	sl.light_color = accent_col.lerp(Color("#ffbc6e"), 0.55)
	sl.light_energy = 1.35 if not compact_catwalk else 1.05
	sl.omni_range = 5.4 if not compact_catwalk else 4.2
	sl.light_volumetric_fog_energy = 0.06
	sl.shadow_enabled = false
	sl.position = Vector3(0.0, h - 0.50, 0.65)
	root.add_child(sl)
	return root


static func spawn_bundled_power_cables(parent: Node, a: Vector3, b: Vector3, sag: float, strands: int = 3) -> void:
	## Overhead bundled sagging dark power cables strung between slum shacks.
	var cable_mat := make_matte_mat(Color("#0c1017"), 0.88, 0.12)
	var segs := 8
	for s_idx in range(strands):
		var y_off := float(s_idx) * 0.09
		var z_off := (float(s_idx) - 1.0) * 0.07
		var sag_s := sag + float(s_idx) * 0.11
		var pa := a + Vector3(0.0, y_off, z_off)
		var pb := b + Vector3(0.0, y_off, z_off)
		for i in range(segs):
			var t0 := float(i) / float(segs)
			var t1 := float(i + 1) / float(segs)
			var p0 := pa.lerp(pb, t0) - Vector3(0.0, sin(t0 * PI) * sag_s, 0.0)
			var p1 := pa.lerp(pb, t1) - Vector3(0.0, sin(t1 * PI) * sag_s, 0.0)
			var diff := p1 - p0
			var seg_len := diff.length()
			if seg_len < 0.02:
				continue
			var wire := add_box(parent, "PowerCableSeg", Vector3(0.026, 0.026, seg_len + 0.015), (p0 + p1) * 0.5, cable_mat, false)
			var dir := diff.normalized()
			var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
			wire.basis = Basis.looking_at(dir, up)


static func spawn_lantern_string(parent: Node, wire_name: String, a: Vector3, b: Vector3, count: int, sag: float) -> Node3D:
	## Overhead catenary wire with glowing warm paper/cyber lanterns.
	var root := Node3D.new()
	root.name = wire_name
	root.add_to_group("d07_lantern_wires")
	parent.add_child(root)

	spawn_bundled_power_cables(root, a, b, sag, 1)
	var amber_mat := make_emissive_mat(Color("#e89a42"), Color("#ff9c3c"), 1.05)
	var coral_mat := make_emissive_mat(Color("#d94c42"), Color("#ee5a44"), 1.00)
	var cyan_mat := make_emissive_mat(Color("#5ad8d8"), Color("#44cad0"), 0.92)
	var cap_mat := PixelArtFactory.get_metal_material()

	var total := maxi(3, count)
	for i in range(1, total + 1):
		var t := float(i) / float(total + 1)
		var p := a.lerp(b, t) - Vector3(0.0, sin(t * PI) * sag + 0.16, 0.0)
		var lmat := amber_mat if (i % 3 == 1) else (coral_mat if (i % 3 == 2) else cyan_mat)
		add_cyl(root, "L_%d" % i, 0.095, 0.24, p, Vector3.ZERO, lmat, 8, false)
		add_cyl(root, "TC_%d" % i, 0.065, 0.03, p + Vector3(0.0, 0.13, 0.0), Vector3.ZERO, cap_mat, 8, false)
		add_cyl(root, "BC_%d" % i, 0.065, 0.03, p - Vector3(0.0, 0.13, 0.0), Vector3.ZERO, cap_mat, 8, false)
	return root


static func spawn_curb_clutter_cluster(parent: Node, cluster_name: String, pos: Vector3, variant: int = 0) -> Node3D:
	## Curbside oil drums, trash bags, and stacked shipping pallets at Z <= -2.45.
	var root := Node3D.new()
	root.name = cluster_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var drum_rust := make_matte_mat(Color("#54382c"), 0.72, 0.45)
	var drum_teal := make_matte_mat(Color("#25424a"), 0.68, 0.45)
	var bag_mat := make_matte_mat(Color("#12171f"), 0.36, 0.08)
	var wood_mat := PixelArtFactory.get_crate_material()

	match variant % 3:
		0:
			# Twin oil drums + glossy trash bags
			add_cyl(root, "OilDrumA", 0.28, 0.88, Vector3(-0.32, 0.44, 0.0), Vector3.ZERO, drum_rust, 10, false)
			add_cyl(root, "OilDrumB", 0.28, 0.88, Vector3(0.28, 0.44, -0.10), Vector3.ZERO, drum_teal, 10, false)
			add_box(root, "TrashBagA", Vector3(0.42, 0.34, 0.34), Vector3(0.76, 0.17, 0.06), bag_mat, false)
			add_box(root, "TrashBagB", Vector3(0.32, 0.26, 0.28), Vector3(1.06, 0.13, -0.02), bag_mat, false)
		1:
			# Stacked wooden shipping pallets + strapped crate
			for pi in range(3):
				var py := 0.06 + float(pi) * 0.13
				var pbox := add_box(root, "Pallet_%d" % pi, Vector3(1.18, 0.11, 0.78), Vector3(0.0, py, 0.0), wood_mat, false)
				pbox.rotation_degrees.y = float(pi - 1) * 4.5
			add_box(root, "PalletCrate", Vector3(0.62, 0.52, 0.52), Vector3(-0.14, 0.68, -0.04), make_matte_mat(Color("#323d48"), 0.70, 0.35), false)
		_:
			# Single tilted drum + pallet + trash pile
			add_cyl(root, "OilDrumC", 0.28, 0.88, Vector3(-0.20, 0.44, -0.06), Vector3.ZERO, drum_teal, 10, false)
			var pallet := add_box(root, "LeaningPallet", Vector3(1.05, 0.10, 0.72), Vector3(0.48, 0.46, -0.16), wood_mat, false)
			pallet.rotation_degrees = Vector3(72.0, 8.0, 0.0)
			add_box(root, "TrashBagC", Vector3(0.44, 0.32, 0.36), Vector3(-0.68, 0.16, 0.06), bag_mat, false)
	return root


static func spawn_curb_puddle(parent: Node, puddle_name: String, pos: Vector3, size_xz: Vector2, tint: Color = Color("#203444")) -> MeshInstance3D:
	## Low-roughness reflective wet curb puddle catching overhead stall and sign lights.
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.42)
	mat.roughness = 0.04
	mat.metallic = 0.62
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX

	var mi := MeshInstance3D.new()
	mi.name = puddle_name
	var pm := PlaneMesh.new()
	pm.size = size_xz
	mi.mesh = pm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("d07_decorative_props")
	parent.add_child(mi)
	return mi


static func spawn_road_hazard_beacon(
	parent: Node,
	beacon_name: String,
	pos: Vector3,
	amber_mats: Array[StandardMaterial3D],
	with_light: bool = true
) -> Node3D:
	## Flashing amber road-hazard flare / highway warning beacon strictly at Z <= -2.42.
	var root := Node3D.new()
	root.name = beacon_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var base_mat := make_matte_mat(Color("#1a1f26"), 0.85, 0.25)
	var stripe_mat := make_matte_mat(Color("#b86b24"), 0.65, 0.15)
	var lens_mat := make_emissive_mat(Color("#ffba52"), Color("#ff7e24"), 1.65)
	amber_mats.append(lens_mat)

	add_box(root, "BeaconBase", Vector3(0.44, 0.10, 0.44), Vector3(0.0, 0.05, 0.0), base_mat, false)
	add_cyl(root, "BeaconBody", 0.11, 0.46, Vector3(0.0, 0.32, 0.0), Vector3.ZERO, stripe_mat, 8, false)
	add_cyl(root, "BeaconLens", 0.10, 0.18, Vector3(0.0, 0.62, 0.0), Vector3.ZERO, lens_mat, 8, false)
	add_cyl(root, "BeaconCap", 0.11, 0.04, Vector3(0.0, 0.72, 0.0), Vector3.ZERO, base_mat, 8, false)

	if with_light:
		var bl := OmniLight3D.new()
		bl.light_color = Color("#ff8c2e")
		bl.light_energy = 1.15
		bl.omni_range = 4.6
		bl.light_volumetric_fog_energy = 0.08
		bl.shadow_enabled = false
		bl.position = Vector3(0.0, 0.78, 0.22)
		root.add_child(bl)
	return root


static func spawn_syndicate_supply_cases(parent: Node, group_name: String, pos: Vector3, yaw_deg: float = 0.0) -> Node3D:
	## Scattered Syndicate tactical ordnance/supply cases from the ambushed convoy.
	var root := Node3D.new()
	root.name = group_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var case_mat := make_matte_mat(Color("#2a343f"), 0.58, 0.48)
	var trim_mat := make_matte_mat(Color("#8c5e28"), 0.68, 0.25)
	var latch_mat := PixelArtFactory.get_metal_material()

	add_box(root, "CaseMain", Vector3(1.05, 0.46, 0.56), Vector3(0.0, 0.23, 0.0), case_mat, false)
	add_box(root, "CaseStripe", Vector3(0.92, 0.08, 0.58), Vector3(0.0, 0.28, 0.0), trim_mat, false)
	add_box(root, "CaseLatchL", Vector3(0.08, 0.14, 0.60), Vector3(-0.32, 0.34, 0.0), latch_mat, false)
	add_box(root, "CaseLatchR", Vector3(0.08, 0.14, 0.60), Vector3(0.32, 0.34, 0.0), latch_mat, false)

	var top_case := add_box(root, "CaseTop", Vector3(0.68, 0.34, 0.44), Vector3(-0.12, 0.63, -0.02), case_mat, false)
	top_case.rotation_degrees.y = 14.0
	var fallen := add_box(root, "CaseFallen", Vector3(0.76, 0.32, 0.44), Vector3(0.82, 0.18, 0.06), case_mat, false)
	fallen.rotation_degrees = Vector3(12.0, -24.0, -18.0)
	return root


static func spawn_tilted_highway_gantry_sign(parent: Node, pos: Vector3) -> Node3D:
	## Tilted highway overhead directional gantry sign: "EXIT 07 // LAZARUS GRID"
	## Uses 168x32 pixel buffer so all 23 characters fit crisply with ZERO clipping.
	var root := Node3D.new()
	root.name = "Sign_HighwayGantryExit07"
	root.position = pos
	root.add_to_group("d07_neon_signs")
	root.add_to_group("d07_decorative_props")
	root.set_meta("sign_size", Vector2(6.4, 1.24))
	root.set_meta("sign_text", "EXIT 07 // LAZARUS GRID")
	parent.add_child(root)

	var metal_mat := PixelArtFactory.get_metal_material()
	# Left intact vertical steel truss post & right sheared stub
	add_cyl(root, "GantryPostL", 0.14, 5.4, Vector3(-3.35, -2.25, -0.18), Vector3.ZERO, metal_mat, 8, false)
	add_cyl(root, "GantryPostR", 0.14, 4.6, Vector3(3.35, -2.55, -0.18), Vector3(0.0, 0.0, 9.0), metal_mat, 8, false)

	var tilt_pivot := Node3D.new()
	tilt_pivot.name = "TiltedSignPivot"
	tilt_pivot.rotation_degrees = Vector3(0.0, 0.0, -7.2)
	root.add_child(tilt_pivot)

	add_box(tilt_pivot, "GantryTrussBar", Vector3(7.1, 0.18, 0.18), Vector3(0.0, 0.68, -0.10), metal_mat, false)
	add_box(tilt_pivot, "GantryTrussLow", Vector3(7.1, 0.14, 0.14), Vector3(0.0, -0.68, -0.10), metal_mat, false)
	add_box(tilt_pivot, "SignCabinet", Vector3(6.56, 1.38, 0.14), Vector3.ZERO, metal_mat, false)

	var qm := QuadMesh.new()
	qm.size = Vector2(6.40, 1.24)
	var face := MeshInstance3D.new()
	face.name = "SignFace"
	face.mesh = qm
	face.material_override = PixelArtFactory.create_weathered_sign_material(
		"EXIT 07 // LAZARUS GRID",
		Color("#7ef0c4"),
		Color("#0c2420"),
		168,
		32,
		0.72
	)
	face.position = Vector3(0.0, 0.0, 0.08)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tilt_pivot.add_child(face)
	return root


static func spawn_capacitor_bank(
	parent: Node,
	bank_name: String,
	pos: Vector3,
	arc_mats: Array[StandardMaterial3D]
) -> Node3D:
	## Humming high-voltage substation capacitor bank rack strictly behind fence (Z <= -3.2).
	var root := Node3D.new()
	root.name = bank_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var frame_mat := PixelArtFactory.get_metal_material()
	var tank_mat := make_matte_mat(Color("#222d38"), 0.56, 0.55)
	var copper_mat := make_matte_mat(Color("#8c5c36"), 0.42, 0.78)
	var glow_mat := make_emissive_mat(Color("#7cf7ff"), Color("#38e4ff"), 1.35)
	arc_mats.append(glow_mat)

	add_box(root, "CapPlinth", Vector3(2.8, 0.24, 1.1), Vector3(0.0, 0.12, 0.0), PixelArtFactory.get_concrete_material(), false)
	add_box(root, "CapRackFrame", Vector3(2.6, 2.2, 0.92), Vector3(0.0, 1.34, 0.0), frame_mat, false)

	for ci in range(4):
		var cx := -0.90 + float(ci) * 0.60
		add_cyl(root, "CapCell_%d" % ci, 0.19, 1.65, Vector3(cx, 1.28, 0.10), Vector3.ZERO, tank_mat, 10, false)
		add_cyl(root, "CapBus_%d" % ci, 0.045, 0.42, Vector3(cx, 2.28, 0.10), Vector3.ZERO, copper_mat, 8, false)
	add_box(root, "CapStatusBar", Vector3(2.15, 0.08, 0.06), Vector3(0.0, 2.10, 0.48), glow_mat, false)
	add_box(root, "CapCopperRail", Vector3(2.45, 0.06, 0.08), Vector3(0.0, 2.48, 0.10), copper_mat, false)
	return root


static func spawn_substation_floor_conduits(parent: Node, transformer_xs: Array, center_x: float = 342.0) -> void:
	## Bundled armored floor power conduits running along Z = -2.65..-3.90 into each transformer.
	var root := Node3D.new()
	root.name = "SubstationFloorConduits"
	root.position = Vector3(center_x, 0.0, -2.88)
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var conduit_mat := make_matte_mat(Color("#1d1a19"), 0.68, 0.52)
	var tray_mat := make_rust_steel_mat(Color("#36312e"), Color("#7d3b1d"), 0.45, 0.0, 0.0)
	var cyan_strip := make_emissive_mat(Color("#48d4eb"), Color("#22b8dc"), 0.92)

	# Lateral armored cable tray spine along rear sidewalk behind fence (Z = -2.88)
	add_box(root, "ConduitSpineTray", Vector3(48.0, 0.10, 0.48), Vector3(0.0, 0.19, 0.0), tray_mat, false)
	for bi in range(3):
		var bz := 0.12 - float(bi) * 0.12
		add_cyl(root, "SpineCable_%d" % bi, 0.042, 48.0, Vector3(0.0, 0.25, bz), Vector3(0.0, 0.0, 90.0), conduit_mat, 8, false)
	add_box(root, "SpineCyanTrace", Vector3(47.4, 0.03, 0.04), Vector3(0.0, 0.26, 0.23), cyan_strip, false)

	# Branch bundles feeding directly back into each transformer plinth
	for tx_v in transformer_xs:
		var tx: float = float(tx_v)
		var local_x: float = tx - center_x
		add_box(root, "BranchTray_%d" % int(tx), Vector3(0.68, 0.09, 1.15), Vector3(local_x, 0.18, -0.57), tray_mat, false)
		for bx_off: float in [-0.18, 0.0, 0.18]:
			add_cyl(root, "BranchPipe_%d_%d" % [int(tx), int(bx_off * 100)], 0.044, 1.15, Vector3(local_x + bx_off, 0.24, -0.57), Vector3(90.0, 0.0, 0.0), conduit_mat, 8, false)


static func create_hv_arc_sparks(parent: Node, pos: Vector3) -> GPUParticles3D:
	## Crackling cyan electrical arc sparks near transformer upper insulators.
	var sparks := GPUParticles3D.new()
	sparks.name = "HVArcSparks_%d" % int(pos.x)
	sparks.position = pos
	sparks.amount = 18
	sparks.lifetime = 0.48
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.visibility_aabb = AABB(Vector3(-2.5, -1.5, -2.0), Vector3(5.0, 3.5, 4.0))
	var is_headless := (DisplayServer.get_name() == "headless")
	sparks.emitting = not is_headless
	sparks.visible = not is_headless

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(1.55, 0.15, 0.12)
	proc.direction = Vector3(0.0, 0.45, 0.15)
	proc.spread = 85.0
	proc.initial_velocity_min = 1.4
	proc.initial_velocity_max = 3.2
	proc.gravity = Vector3(0.0, -4.8, 0.0)
	proc.scale_min = 0.55
	proc.scale_max = 1.15

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = VfxFactory.get_soft_spark_texture()
	mat.albedo_color = Color(0.55, 0.94, 1.0, 1.0)
	mat.emission_enabled = true
	mat.emission = Color("#48ecff")
	mat.emission_energy_multiplier = 2.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	quad.material = mat
	sparks.process_material = proc
	sparks.draw_pass_1 = quad
	parent.add_child(sparks)
	return sparks


# ==============================================================================
# PART 3: FOREGROUND PARALLAX SILHOUETTES & ATMOSPHERIC MOTION
# ==============================================================================

static func spawn_quay_safety_railing(
	parent: Node,
	rail_name: String,
	pos: Vector3,
	width: float = 3.2,
	with_lifering: bool = false
) -> Node3D:
	## Crisp grey tubular steel harbor safety railing with optional red-and-white marine life-ring buoy!
	var root := Node3D.new()
	root.name = rail_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var steel_mat := make_matte_mat(Color("#76828c"), 0.52, 0.55)
	var base_mat := make_matte_mat(Color("#444e56"), 0.60, 0.62)
	var red_buoy := make_matte_mat(Color("#dc3c28"), 0.40, 0.08)
	var white_band := make_matte_mat(Color("#f4f7fa"), 0.44, 0.06)

	var h := 0.94
	var hw := width * 0.5
	add_box(root, "RailTop", Vector3(width + 0.08, 0.075, 0.075), Vector3(0.0, h, 0.0), steel_mat, true)
	add_box(root, "RailMid", Vector3(width + 0.04, 0.06, 0.06), Vector3(0.0, h * 0.54, 0.0), steel_mat, true)
	var post_count := maxi(3, int(round(width / 1.15)) + 1)
	for pi in range(post_count):
		var px := lerpf(-hw, hw, float(pi) / float(post_count - 1))
		add_box(root, "RailPost_%d" % pi, Vector3(0.07, h, 0.07), Vector3(px, h * 0.5, 0.0), steel_mat, true)
		add_box(root, "RailBase_%d" % pi, Vector3(0.18, 0.05, 0.18), Vector3(px, 0.025, 0.0), base_mat, false)

	if with_lifering:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.20
		torus.outer_radius = 0.34
		torus.rings = 16
		torus.ring_segments = 10
		var buoy := MeshInstance3D.new()
		buoy.name = "LifeRingBuoy"
		buoy.mesh = torus
		buoy.material_override = red_buoy
		buoy.position = Vector3(0.0, h * 0.62, 0.11)
		buoy.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		buoy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(buoy)
		for wi in range(4):
			var ang := deg_to_rad(float(wi) * 90.0)
			var band := add_box(root, "LifeRingWhite_%d" % wi, Vector3(0.14, 0.14, 0.15), Vector3(cos(ang) * 0.27, h * 0.62 + sin(ang) * 0.27, 0.11), white_band, false)
			band.rotation_degrees.z = float(wi) * 90.0
	return root


static func spawn_front_quay_water_ladder(
	parent: Node,
	ladder_name: String,
	x_pos: float,
	wall_z: float = 3.50
) -> Node3D:
	## Iconic bright-yellow recessed steel maritime water-access ladder descending down the front concrete quay wall!
	var root := Node3D.new()
	root.name = ladder_name
	root.position = Vector3(x_pos, 0.0, wall_z)
	root.add_to_group("d07_front_quay_ladders")
	parent.add_child(root)

	var yellow_steel := make_matte_mat(Color("#f2be26"), 0.42, 0.36)
	var dark_bracket := make_matte_mat(Color("#2a323a"), 0.56, 0.65)
	var rail_w := 0.56
	var top_y := 0.30
	var bot_y := -3.30
	var rail_h := top_y - bot_y

	# Twin vertical steel side rails + curved top grab loops gripping the coping
	for side: float in [-1.0, 1.0]:
		var rx := side * rail_w * 0.5
		add_box(root, "LadderRail_%d" % int(side), Vector3(0.075, rail_h, 0.075), Vector3(rx, (top_y + bot_y) * 0.5, 0.0), yellow_steel, true)
		add_box(root, "LadderGrabTop_%d" % int(side), Vector3(0.075, 0.075, 0.34), Vector3(rx, top_y, -0.15), yellow_steel, true)
		add_box(root, "LadderGrabDrop_%d" % int(side), Vector3(0.075, 0.32, 0.075), Vector3(rx, top_y - 0.15, -0.30), yellow_steel, false)
		# Steel wall anchor brackets
		for by: float in [-0.45, -1.65, -2.85]:
			add_box(root, "LadderBrk_%d_%d" % [int(side), int(by * 10)], Vector3(0.11, 0.09, 0.22), Vector3(rx, by, -0.10), dark_bracket, false)
	# Crisp horizontal steel rungs every 0.36m
	var ry := -0.16
	var r_idx := 0
	while ry >= bot_y + 0.16:
		add_box(root, "LadderRung_%d" % r_idx, Vector3(rail_w, 0.055, 0.055), Vector3(0.0, ry, 0.0), yellow_steel, true)
		ry -= 0.36
		r_idx += 1
	return root


static func build_foreground_parallax_framing(parent: Node) -> void:
	## Layer -1 Sunlit Foreground Quay Edge & Front Drop-Off Wall (Z = +2.35 .. +3.58, STRICTLY Y <= 0.88m!):
	## Matches the crisp HD-2D maritime foreground craft with ZERO camera occlusion:
	## - Structural concrete quay pilasters/buttresses & dark waterline bands under front coping overhang
	## - Bright-yellow vertical steel water-access ladders bolted down the front quay wall
	## - Cast-iron T-head mooring bollards on vivid yellow bolted steel baseplates
	## - Recessed rectangular cast-iron storm drainage grates embedded flush in the sunlit pier deck
	## - Crisp low grey steel safety railing sections along select front curb bays
	var root := Node3D.new()
	root.name = "LayerMinus1_ForegroundDockEdge"
	root.add_to_group("d07_foreground_layer_m1")
	parent.add_child(root)

	var pilaster_conc := make_matte_mat(Color("#76756f"), 0.86, 0.06)
	var shadow_conc := make_matte_mat(Color("#545652"), 0.90, 0.05)
	var iron_mat := make_matte_mat(Color("#252d36"), 0.54, 0.68)
	var grate_mat := make_matte_mat(Color("#3a4046"), 0.68, 0.55)
	var yellow_mat := make_matte_mat(Color("#f4be24"), 0.44, 0.28)
	var rope_mat := make_matte_mat(Color("#a88b62"), 0.90, 0.04)

	# 1. Structural Concrete Front Quay Pilasters & Recessed Shadow Niches underneath the coping ledge (Z = +3.36)
	for px_i in range(-12, 384, 6):
		var px := float(px_i)
		add_box(root, "FG_QuayPilaster_%d" % px_i, Vector3(0.88, 3.65, 0.36), Vector3(px, -2.02, 3.36), pilaster_conc, false)
		add_box(root, "FG_QuayNicheTop_%d" % px_i, Vector3(5.10, 0.22, 0.14), Vector3(px + 3.0, -0.34, 3.40), shadow_conc, false)

	# 2. Iconic Bright-Yellow Front Quay Water-Access Ladders descending down the concrete face!
	for lx: float in [24.5, 52.0, 82.0, 110.2, 138.0, 174.0, 212.0, 256.0, 296.0, 336.0, 362.0]:
		spawn_front_quay_water_ladder(root, "FrontQuayLadder_%d" % int(lx), lx, 3.52)

	# 3. Recessed Cast-Iron Rectangular Drainage Grates flush in the sunlit concrete deck (Y = 0.01)
	for gx_i in range(-6, 378, 12):
		var gx := float(gx_i) + 3.0
		var gz := 1.56 if (gx_i % 24 == 0) else -0.82
		add_box(root, "DeckDrainFrame_%d" % gx_i, Vector3(1.18, 0.025, 0.72), Vector3(gx, 0.010, gz), iron_mat, false)
		for gi in range(5):
			var bar_x := gx - 0.44 + float(gi) * 0.22
			add_box(root, "DeckDrainBar_%d_%d" % [gx_i, gi], Vector3(0.06, 0.032, 0.64), Vector3(bar_x, 0.012, gz), grate_mat, false)

	# 4. Crisp Foreground Yellow-Baseplate Cast-Iron Mooring Bollards every 10m (strictly Y <= 0.66m!)
	var b_idx := 0
	for fx_i in range(-6, 382, 10):
		var fx := float(fx_i)
		# Avoid overlapping front quay ladders
		var near_lad := false
		for lx: float in [24.5, 52.0, 82.0, 110.2, 138.0, 174.0, 212.0, 256.0, 296.0, 336.0, 362.0]:
			if absf(fx - lx) < 2.2:
				near_lad = true
				break
		if not near_lad:
			var bpos := Vector3(fx, 0.0, 2.48)
			add_box(root, "FG_BolPlate_%d" % b_idx, Vector3(0.96, 0.075, 0.74), bpos + Vector3(0.0, 0.038, 0.0), yellow_mat, true)
			for bx_c: float in [-0.36, 0.36]:
				for bz_c: float in [-0.24, 0.24]:
					add_box(root, "FG_BolBolt_%d_%d_%d" % [b_idx, int(bx_c * 10), int(bz_c * 10)], Vector3(0.08, 0.04, 0.08), bpos + Vector3(bx_c, 0.09, bz_c), iron_mat, false)
			add_box(root, "FG_BolShaft_%d" % b_idx, Vector3(0.36, 0.44, 0.34), bpos + Vector3(0.0, 0.29, 0.0), iron_mat, true)
			add_box(root, "FG_BolCap_%d" % b_idx, Vector3(0.48, 0.11, 0.42), bpos + Vector3(0.0, 0.54, 0.0), yellow_mat, true)
			if b_idx % 3 == 0:
				for ci in range(3):
					add_cyl(root, "FG_RopeCoil_%d_%d" % [b_idx, ci], 0.30 - float(ci) * 0.045, 0.068, bpos + Vector3(0.76, 0.036 + float(ci) * 0.065, 0.08), Vector3.ZERO, rope_mat, 10, false)

		# Select low grey steel front safety railing bays (Y <= 0.78m — ZERO camera occlusion!)
		if b_idx % 4 == 2:
			var r_x := fx + 4.8
			var r_w := 3.4
			var rail_steel := make_matte_mat(Color("#76828c"), 0.52, 0.55)
			add_box(root, "FG_RailTop_%d" % b_idx, Vector3(r_w, 0.068, 0.068), Vector3(r_x, 0.76, 2.82), rail_steel, true)
			add_box(root, "FG_RailMid_%d" % b_idx, Vector3(r_w, 0.052, 0.052), Vector3(r_x, 0.42, 2.82), rail_steel, true)
			for rpi in range(4):
				var rpx := lerpf(r_x - r_w * 0.5, r_x + r_w * 0.5, float(rpi) / 3.0)
				add_box(root, "FG_RailPost_%d_%d" % [b_idx, rpi], Vector3(0.065, 0.76, 0.065), Vector3(rpx, 0.38, 2.82), rail_steel, true)
		b_idx += 1


static func spawn_drifting_mist_band(parent: Node, mist_name: String, pos: Vector3, span_x: float, tint: Color) -> GPUParticles3D:
	## Subtle drifting neon-lit atmospheric mist wisps floating across the slums/highway.
	var mist := GPUParticles3D.new()
	mist.name = mist_name
	mist.position = pos
	mist.amount = 14
	mist.lifetime = 5.4
	mist.preprocess = 3.2
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.visibility_aabb = AABB(Vector3(-span_x * 0.6, -2.0, -3.0), Vector3(span_x * 1.2, 6.0, 6.0))
	var is_headless := (DisplayServer.get_name() == "headless")
	mist.emitting = not is_headless
	mist.visible = not is_headless

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(span_x * 0.5, 0.85, 0.65)
	proc.direction = Vector3(-1.0, 0.06, 0.0)
	proc.spread = 8.0
	proc.initial_velocity_min = 0.35
	proc.initial_velocity_max = 0.72
	proc.gravity = Vector3(0.0, 0.04, 0.0)
	proc.scale_min = 1.15
	proc.scale_max = 2.05

	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.72, 1.0])
	g.colors = PackedColorArray([
		Color(tint.r, tint.g, tint.b, 0.0),
		Color(tint.r, tint.g, tint.b, 0.11),
		Color(tint.r, tint.g, tint.b, 0.08),
		Color(tint.r, tint.g, tint.b, 0.0),
	])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	proc.color_ramp = gt

	var quad := QuadMesh.new()
	quad.size = Vector2(2.6, 1.55)
	quad.material = VfxFactory.get_soft_smoke_material(Color.WHITE)
	mist.process_material = proc
	mist.draw_pass_1 = quad
	parent.add_child(mist)
	return mist


static func spawn_highway_ash_embers(parent: Node, node_name: String, pos: Vector3, span_x: float) -> GPUParticles3D:
	## Drifting warm ash & glowing ember specks floating in the highway sodium floodlight beams.
	var embers := GPUParticles3D.new()
	embers.name = node_name
	embers.position = pos
	embers.amount = 34
	embers.lifetime = 3.6
	embers.preprocess = 2.0
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	embers.visibility_aabb = AABB(Vector3(-span_x * 0.6, -3.5, -3.5), Vector3(span_x * 1.2, 8.0, 7.0))
	var is_headless := (DisplayServer.get_name() == "headless")
	embers.emitting = not is_headless
	embers.visible = not is_headless

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(span_x * 0.5, 1.8, 1.1)
	proc.direction = Vector3(-0.75, 0.42, 0.0)
	proc.spread = 28.0
	proc.initial_velocity_min = 0.55
	proc.initial_velocity_max = 1.35
	proc.gravity = Vector3(-0.15, 0.08, 0.0)
	proc.scale_min = 0.55
	proc.scale_max = 1.20

	var quad := QuadMesh.new()
	quad.size = Vector2(0.065, 0.065)
	quad.material = VfxFactory.get_soft_spark_material()
	embers.process_material = proc
	embers.draw_pass_1 = quad
	parent.add_child(embers)
	return embers


# ==============================================================================
# PART 4: SHORT-CIRCUITING POWER GRID, ARC-WELDER BAYS & FOUNDRY PROPS
# ==============================================================================

static func spawn_utility_pole(parent: Node, pole_name: String, base_pos: Vector3, height: float = 6.2) -> Node3D:
	## Rusted steel industrial utility pole with cross-arms, ceramic insulators & ladder rungs.
	var root := Node3D.new()
	root.name = pole_name
	root.position = base_pos
	root.add_to_group("d07_decorative_props")
	root.add_to_group("d07_utility_poles")
	parent.add_child(root)

	var rust_mat := make_rust_steel_mat(Color("#2d2827"), Color("#7c381c"), 0.62, 0.0, 0.28, 1.1)
	var ceramic_mat := make_matte_mat(Color("#6b5949"), 0.38, 0.14)
	var conc_mat := make_cracked_concrete_mat(Color("#54483e"), Color("#342c27"), Color("#764f36"), false, 0.55)

	add_box(root, "PoleBase", Vector3(0.54, 0.42, 0.54), Vector3(0.0, 0.21, 0.0), conc_mat, false)
	add_cyl(root, "PoleShaft", 0.125, height, Vector3(0.0, height * 0.5, 0.0), Vector3.ZERO, rust_mat, 8, true)
	# Twin cross-arms near top
	for ay_off in [height - 0.45, height - 1.25]:
		add_box(root, "CrossArm_%d" % int(ay_off * 10), Vector3(1.85, 0.12, 0.14), Vector3(0.0, ay_off, 0.0), rust_mat, false)
		for ix: float in [-0.78, 0.0, 0.78]:
			add_cyl(root, "Ins_%d_%d" % [int(ay_off * 10), int(ix * 10)], 0.055, 0.20, Vector3(ix, ay_off + 0.14, 0.0), Vector3.ZERO, ceramic_mat, 6, false)
	# Diagonal brace struts
	var brace_l := add_box(root, "BraceL", Vector3(0.75, 0.05, 0.05), Vector3(-0.34, height - 0.75, 0.0), rust_mat, false)
	brace_l.rotation_degrees.z = 38.0
	var brace_r := add_box(root, "BraceR", Vector3(0.75, 0.05, 0.05), Vector3(0.34, height - 0.75, 0.0), rust_mat, false)
	brace_r.rotation_degrees.z = -38.0
	return root


static func spawn_short_circuit_fault_node(
	parent: Node,
	fault_name: String,
	pos: Vector3,
	variant: String = "dangling_cable",
	phase_offset: float = 0.0
) -> Dictionary:
	## High-detail short-circuiting electrical fault node (snapped dangling live wire, blown junction box,
	## or overloaded pole insulator). Strictly background (Z <= -2.45) or overhead (Y >= 3.8).
	## Returns an animation handle Dictionary driven by District07Builder._process().
	var root := Node3D.new()
	root.name = fault_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	root.add_to_group("d07_electrical_faults")
	root.set_meta("fault_variant", variant)
	parent.add_child(root)

	var rust_mat := make_rust_steel_mat(Color("#2a2626"), Color("#7a371a"), 0.65, 0.0, 0.0)
	var wire_mat := make_matte_mat(Color("#121112"), 0.85, 0.20)
	var scorch_mat := make_matte_mat(Color("#0c0a0a"), 0.95, 0.05)

	var spark_origin := Vector3.ZERO
	if variant == "blown_junction":
		# Scorched blown junction box with bent open door & exposed frayed copper leads
		add_box(root, "BlownBox", Vector3(0.58, 0.76, 0.28), Vector3(0.0, 0.0, 0.0), rust_mat, false)
		add_box(root, "ScorchMark", Vector3(0.86, 0.96, 0.04), Vector3(0.0, 0.14, -0.14), scorch_mat, false)
		var door := add_box(root, "BentDoor", Vector3(0.46, 0.64, 0.05), Vector3(-0.34, -0.06, 0.22), rust_mat, false)
		door.rotation_degrees = Vector3(12.0, -48.0, -14.0)
		add_cyl(root, "ConduitTop", 0.036, 1.6, Vector3(0.10, 1.15, -0.04), Vector3.ZERO, rust_mat, 6, false)
		spark_origin = Vector3(0.04, 0.02, 0.22)
	elif variant == "pole_insulator":
		# Cracked high-voltage pole insulator bracket bursting sideways
		add_box(root, "InsBracket", Vector3(0.72, 0.14, 0.16), Vector3(0.0, 0.0, 0.0), rust_mat, false)
		add_cyl(root, "InsLeft", 0.07, 0.26, Vector3(-0.24, 0.16, 0.0), Vector3(0.0, 0.0, 14.0), make_matte_mat(Color("#5c4a3d"), 0.42, 0.15), 8, false)
		add_cyl(root, "InsRight", 0.07, 0.26, Vector3(0.24, 0.14, 0.0), Vector3(0.0, 0.0, -18.0), make_matte_mat(Color("#5c4a3d"), 0.42, 0.15), 8, false)
		spark_origin = Vector3(0.0, 0.22, 0.08)
	else:
		# Snapped dangling live power cable swaying slightly from overhead conduit/arm
		var dangle_len := 1.45
		var seg1 := add_cyl(root, "SnappedWireA", 0.024, dangle_len * 0.55, Vector3(-0.04, -dangle_len * 0.25, 0.02), Vector3(6.0, 0.0, 10.0), wire_mat, 6, false)
		seg1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var seg2 := add_cyl(root, "SnappedWireB", 0.022, dangle_len * 0.52, Vector3(0.06, -dangle_len * 0.72, 0.06), Vector3(-8.0, 0.0, -15.0), wire_mat, 6, false)
		seg2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_cyl(root, "CopperTip", 0.030, 0.12, Vector3(0.12, -dangle_len + 0.04, 0.09), Vector3(0.0, 0.0, -14.0), make_matte_mat(Color("#c4753d"), 0.35, 0.85), 6, false)
		spark_origin = Vector3(0.12, -dangle_len + 0.02, 0.10)

	# Razor-Sharp Jagged Electric Cyan & Molten-Amber Lightning Arc Filaments (sleek crackling bolts, zero chunky cubes!)
	var arc_pivot := Node3D.new()
	arc_pivot.name = "ElectricArcFilaments"
	arc_pivot.position = spark_origin
	root.add_child(arc_pivot)

	var core_white_mat := make_emissive_mat(Color("#c4fbff"), Color("#56f4ff"), 4.2)
	var cyan_arc_mat := make_emissive_mat(Color("#7cf2ff"), Color("#1ce0ff"), 3.8)
	var amber_arc_mat := make_emissive_mat(Color("#ffd882"), Color("#ff8822"), 3.2)
	var filaments: Array[MeshInstance3D] = []
	var zig_specs := [
		{"sz": Vector3(0.095, 0.095, 0.07), "p": Vector3(0.0, 0.0, 0.05), "r": Vector3(0.0, 0.0, 45.0), "m": core_white_mat},
		{"sz": Vector3(0.62, 0.032, 0.032), "p": Vector3(-0.26, 0.14, 0.06), "r": Vector3(0.0, 6.0, 28.0), "m": cyan_arc_mat},
		{"sz": Vector3(0.70, 0.030, 0.030), "p": Vector3(0.28, -0.06, 0.07), "r": Vector3(0.0, -8.0, -34.0), "m": cyan_arc_mat},
		{"sz": Vector3(0.58, 0.026, 0.026), "p": Vector3(0.06, -0.34, 0.08), "r": Vector3(0.0, 4.0, 66.0), "m": cyan_arc_mat},
		{"sz": Vector3(0.50, 0.024, 0.024), "p": Vector3(-0.22, -0.28, 0.06), "r": Vector3(0.0, -6.0, -52.0), "m": amber_arc_mat},
		{"sz": Vector3(0.46, 0.022, 0.022), "p": Vector3(0.44, -0.28, 0.06), "r": Vector3(0.0, 6.0, 38.0), "m": amber_arc_mat},
	]
	for zi in range(zig_specs.size()):
		var zs: Dictionary = zig_specs[zi]
		var f := add_box(arc_pivot, "ArcBolt_%d" % zi, zs["sz"] as Vector3, zs["p"] as Vector3, zs["m"] as Material, false)
		f.rotation_degrees = zs["r"] as Vector3
		filaments.append(f)

	# Cascading directional falling spark particles (electric cyan-white core -> hot amber-orange embers)
	var is_headless := (DisplayServer.get_name() == "headless")
	var sparks := GPUParticles3D.new()
	sparks.name = "ShortCircuitSparks"
	sparks.position = spark_origin
	sparks.amount = 34
	sparks.lifetime = 0.85
	sparks.explosiveness = 0.48
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.visibility_aabb = AABB(Vector3(-2.6, -4.4, -1.8), Vector3(5.2, 5.4, 3.6))
	sparks.emitting = not is_headless
	sparks.visible = not is_headless

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	proc.emission_sphere_radius = 0.12
	proc.direction = Vector3(0.10, -0.42, 0.16)
	proc.spread = 64.0
	proc.initial_velocity_min = 2.0
	proc.initial_velocity_max = 5.0
	proc.gravity = Vector3(0.0, -9.8, 0.0)
	proc.damping_min = 0.5
	proc.damping_max = 1.2
	proc.scale_min = 0.65
	proc.scale_max = 1.50

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.24, 0.66, 1.0])
	grad.colors = PackedColorArray([
		Color(0.84, 0.99, 1.0, 1.0),
		Color(1.0, 0.82, 0.38, 1.0),
		Color(1.0, 0.48, 0.16, 0.88),
		Color(0.60, 0.18, 0.06, 0.0),
	])
	var gtex := GradientTexture1D.new()
	gtex.gradient = grad
	proc.color_ramp = gtex

	var smat := StandardMaterial3D.new()
	smat.albedo_texture = VfxFactory.get_soft_spark_texture()
	smat.albedo_color = Color.WHITE
	smat.emission_enabled = true
	smat.emission = Color("#ffe090")
	smat.emission_energy_multiplier = 3.4
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smat.billboard_keep_scale = true
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true

	var squad := QuadMesh.new()
	squad.size = Vector2(0.105, 0.105)
	squad.material = smat
	sparks.process_material = proc
	sparks.draw_pass_1 = squad
	root.add_child(sparks)

	# Synchronized flickering local cyan OmniLight3D illuminating nearby rusted steel & cool teal shadows
	var light := OmniLight3D.new()
	light.name = "FaultArcLight"
	light.light_color = Color("#7cf4ff")
	light.light_energy = 0.0
	light.omni_range = 9.2
	light.omni_attenuation = 1.35
	light.light_volumetric_fog_energy = 0.28
	light.shadow_enabled = false
	light.position = spark_origin + Vector3(0.0, -0.10, 0.42)
	root.add_child(light)

	return {
		"root": root,
		"arc_pivot": arc_pivot,
		"filaments": filaments,
		"sparks": sparks,
		"light": light,
		"phase": phase_offset,
		"world_pos": pos + spark_origin,
		"was_bursting": false,
	}


static func spawn_arc_welder_bay(parent: Node, bay_name: String, base_pos: Vector3, phase_offset: float = 0.0) -> Dictionary:
	## Active Sub-Zone 2 Scrap-Market Arc-Welding Repair Bay (Z <= -2.45).
	## Includes corrugated alcove, steel workbench, suspended chassis frame, blue-white welding sparks & flash light.
	var root := Node3D.new()
	root.name = bay_name
	root.position = base_pos
	root.add_to_group("d07_decorative_props")
	root.add_to_group("d07_welder_bays")
	parent.add_child(root)

	var rust_corr := make_rust_steel_mat(Color("#362b26"), Color("#863a1c"), 0.58, 0.85, 0.35, 0.85)
	var iron_mat := make_rust_steel_mat(Color("#2a2829"), Color("#6e3117"), 0.45, 0.0, 0.0)
	var spark_pos := Vector3(0.15, 1.38, 0.16)

	# Open repair bay frame & corrugated canopy
	add_box(root, "BayBackWall", Vector3(4.2, 3.1, 0.22), Vector3(0.0, 1.55, -0.78), rust_corr, false)
	add_box(root, "BayRoof", Vector3(4.4, 0.18, 1.75), Vector3(0.0, 3.12, -0.02), iron_mat, false)
	add_box(root, "BayPostL", Vector3(0.16, 3.1, 0.16), Vector3(-2.02, 1.55, 0.65), iron_mat, false)
	add_box(root, "BayPostR", Vector3(0.16, 3.1, 0.16), Vector3(2.02, 1.55, 0.65), iron_mat, false)
	# Steel workbench & half-welded cyber-chassis
	add_box(root, "WeldBench", Vector3(2.5, 0.92, 0.78), Vector3(0.0, 0.46, 0.02), iron_mat, false)
	var hull := add_box(root, "ChassisWorkpiece", Vector3(1.35, 0.52, 0.46), Vector3(0.08, 1.18, 0.06), make_rust_steel_mat(Color("#403a38"), Color("#8a4220"), 0.38, 0.0, 0.0), false)
	hull.rotation_degrees.y = 8.0
	# Overhead articulated welder arm + glowing tip
	add_cyl(root, "WeldArm", 0.045, 1.45, Vector3(0.45, 2.28, 0.12), Vector3(0.0, 0.0, 22.0), iron_mat, 6, false)
	var tip_mat := make_emissive_mat(Color("#e8faff"), Color("#66e6ff"), 4.2)
	var tip := add_box(root, "WeldArcTip", Vector3(0.14, 0.14, 0.14), spark_pos, tip_mat, false)

	var is_headless := (DisplayServer.get_name() == "headless")
	var sparks := GPUParticles3D.new()
	sparks.name = "WelderSparks"
	sparks.position = spark_pos
	sparks.amount = 28
	sparks.lifetime = 0.55
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.visibility_aabb = AABB(Vector3(-2.2, -2.0, -1.5), Vector3(4.4, 3.4, 3.0))
	sparks.emitting = not is_headless
	sparks.visible = not is_headless

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT
	proc.direction = Vector3(-0.25, 0.35, 0.45)
	proc.spread = 72.0
	proc.initial_velocity_min = 2.0
	proc.initial_velocity_max = 4.8
	proc.gravity = Vector3(0.0, -10.5, 0.0)
	proc.scale_min = 0.55
	proc.scale_max = 1.15

	var wmat := StandardMaterial3D.new()
	wmat.albedo_texture = VfxFactory.get_soft_spark_texture()
	wmat.albedo_color = Color("#d2f8ff")
	wmat.emission_enabled = true
	wmat.emission = Color("#88eeff")
	wmat.emission_energy_multiplier = 3.2
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	wmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	wmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	wmat.billboard_keep_scale = true
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var quad := QuadMesh.new()
	quad.size = Vector2(0.075, 0.075)
	quad.material = wmat
	sparks.process_material = proc
	sparks.draw_pass_1 = quad
	root.add_child(sparks)

	var light := OmniLight3D.new()
	light.name = "WelderFlashLight"
	light.light_color = Color("#8cf0ff")
	light.light_energy = 0.2
	light.omni_range = 8.4
	light.light_volumetric_fog_energy = 0.25
	light.shadow_enabled = false
	light.position = spark_pos + Vector3(0.0, 0.25, 0.65)
	root.add_child(light)

	return {
		"root": root,
		"tip": tip,
		"sparks": sparks,
		"light": light,
		"phase": phase_offset,
	}


static func spawn_blast_furnace_vent(parent: Node, vent_name: String, pos: Vector3, fire_lights: Array[OmniLight3D]) -> Node3D:
	## Towering midground blast-furnace chimney & glowing molten-orange slag grate for Sub-Zone 4 Foundry.
	## Compact 2.4m depth so centered at Z = -6.1 it fits 100% cleanly inside Layer 1 (Z = -4.9 .. -7.3).
	var root := Node3D.new()
	root.name = vent_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var rust_mat := make_rust_steel_mat(Color("#4c4644"), Color("#7d3f22"), 0.50, 0.85, 0.26, 1.4)
	var molten_mat := make_emissive_mat(Color("#ff661c"), Color("#ff3c0a"), 1.65)
	var cavity_mat := make_matte_mat(Color("#1a0c08"), 0.92, 0.10)

	add_box(root, "FurnaceBase", Vector3(5.6, 4.6, 2.4), Vector3(0.0, 2.3, 0.0), rust_mat, false)
	add_cyl(root, "FurnaceStack", 1.15, 12.8, Vector3(0.0, 10.6, -0.15), Vector3.ZERO, rust_mat, 10, false)
	add_cyl(root, "FurnaceCollar", 1.42, 0.55, Vector3(0.0, 16.8, -0.15), Vector3.ZERO, rust_mat, 10, false)
	# Recessed dark iron firebox frame + vibrant molten-orange ember glow + heavy cross-grate
	add_box(root, "FurnaceRecess", Vector3(4.0, 2.25, 0.14), Vector3(0.0, 2.2, 1.20), cavity_mat, false)
	add_box(root, "FurnaceGlow", Vector3(3.55, 1.78, 0.10), Vector3(0.0, 2.2, 1.26), molten_mat, false)
	for gi in range(6):
		add_box(root, "FurnaceGrateV_%d" % gi, Vector3(0.16, 2.05, 0.20), Vector3(-1.5 + float(gi) * 0.60, 2.2, 1.36), rust_mat, false)
	for hi in range(3):
		add_box(root, "FurnaceGrateH_%d" % hi, Vector3(3.85, 0.14, 0.20), Vector3(0.0, 1.50 + float(hi) * 0.68, 1.36), rust_mat, false)

	var fl := OmniLight3D.new()
	fl.light_color = Color("#ff6e24")
	fl.light_energy = 4.2
	fl.omni_range = 18.5
	fl.light_volumetric_fog_energy = 0.34
	fl.shadow_enabled = false
	fl.position = Vector3(0.0, 2.8, 3.6)
	root.add_child(fl)
	fire_lights.append(fl)

	# Rising sulfur/furnace smoke & molten embers from stack crown
	if DisplayServer.get_name() != "headless":
		var smoke := VfxFactory.create_steam_particles("fire_smoke")
		smoke.position = Vector3(0.0, 17.1, -0.15)
		smoke.scale = Vector3(2.2, 2.2, 2.2)
		root.add_child(smoke)
	return root


static func spawn_overhead_gantry_crane(
	parent: Node,
	crane_name: String,
	pos: Vector3,
	span_x: float,
	swinging_hooks: Array[Dictionary]
) -> Node3D:
	## Overhead industrial foundry gantry truss beam with a slowly swinging suspended cargo crane hook.
	var root := Node3D.new()
	root.name = crane_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var crane_mat := make_rust_steel_mat(Color("#3b2d23"), Color("#8c3e18"), 0.58, 0.0, 0.48, pos.y)
	var chain_mat := make_matte_mat(Color("#191514"), 0.72, 0.65)
	var warn_mat := make_emissive_mat(Color("#ffbc54"), Color("#ff8a24"), 1.6)

	add_box(root, "CraneBridgeTop", Vector3(span_x, 0.55, 0.85), Vector3(0.0, 0.45, 0.0), crane_mat, false)
	add_box(root, "CraneBridgeLow", Vector3(span_x, 0.35, 0.75), Vector3(0.0, -0.35, 0.0), crane_mat, false)
	add_box(root, "CraneLegL", Vector3(0.65, pos.y + 0.5, 0.75), Vector3(-span_x * 0.48, -pos.y * 0.5, -0.35), crane_mat, false)
	add_box(root, "CraneLegR", Vector3(0.65, pos.y + 0.5, 0.75), Vector3(span_x * 0.48, -pos.y * 0.5, -0.35), crane_mat, false)
	add_box(root, "CraneTrolley", Vector3(2.2, 0.62, 1.15), Vector3(0.0, -0.58, 0.0), crane_mat, false)
	add_box(root, "CraneBeacon", Vector3(0.28, 0.22, 0.28), Vector3(0.0, 0.84, 0.36), warn_mat, false)

	var swing_pivot := Node3D.new()
	swing_pivot.name = "SwingingHookPivot"
	swing_pivot.position = Vector3(0.0, -0.82, 0.0)
	root.add_child(swing_pivot)
	add_cyl(swing_pivot, "HookCableL", 0.032, 3.2, Vector3(-0.28, -1.6, 0.0), Vector3.ZERO, chain_mat, 6, false)
	add_cyl(swing_pivot, "HookCableR", 0.032, 3.2, Vector3(0.28, -1.6, 0.0), Vector3.ZERO, chain_mat, 6, false)
	add_box(swing_pivot, "HookBlock", Vector3(0.95, 0.55, 0.45), Vector3(0.0, -3.35, 0.0), crane_mat, false)
	add_box(swing_pivot, "HookClaw", Vector3(0.22, 0.58, 0.20), Vector3(0.0, -3.88, 0.0), chain_mat, false)

	swinging_hooks.append({
		"pivot": swing_pivot,
		"amp_deg": 4.2,
		"speed": 0.68 + fposmod(pos.x * 0.03, 0.35),
		"phase": pos.x * 0.11,
	})
	return root


static func spawn_hanging_chains(parent: Node, node_name: String, top_pos: Vector3, length: float = 2.4, count: int = 3) -> Node3D:
	## Hanging weathered iron chains draped from overhead catwalks or market canopies (Z <= -2.45).
	var root := Node3D.new()
	root.name = node_name
	root.position = top_pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)
	var chain_mat := make_matte_mat(Color("#201a18"), 0.68, 0.62)
	for i in range(count):
		var ox := (float(i) - float(count - 1) * 0.5) * 0.34
		var h := length * (0.72 + 0.28 * fposmod(float(i) * 0.61 + top_pos.x * 0.13, 1.0))
		add_cyl(root, "Chain_%d" % i, 0.022, h, Vector3(ox, -h * 0.5, 0.0), Vector3.ZERO, chain_mat, 6, false)
		add_box(root, "ChainWeight_%d" % i, Vector3(0.09, 0.14, 0.09), Vector3(ox, -h - 0.05, 0.0), chain_mat, false)
	return root


static func spawn_steam_pressure_valve(
	parent: Node,
	valve_name: String,
	pos: Vector3,
	steam_valves: Array[Dictionary],
	phase_offset: float = 0.0
) -> Node3D:
	## Vertical industrial steam pipe with pressure wheel & intermittent sulfur/steam venting plume.
	var root := Node3D.new()
	root.name = valve_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var pipe_mat := make_rust_steel_mat(Color("#36302d"), Color("#803a1c"), 0.55, 0.0, 0.0)
	var wheel_mat := make_matte_mat(Color("#8c3124"), 0.55, 0.42)
	add_cyl(root, "SteamPipe", 0.14, 4.4, Vector3(0.0, 2.2, 0.0), Vector3.ZERO, pipe_mat, 8, false)
	add_box(root, "ValveFlange", Vector3(0.42, 0.22, 0.42), Vector3(0.0, 2.05, 0.0), pipe_mat, false)
	add_cyl(root, "ValveWheel", 0.22, 0.05, Vector3(0.0, 2.05, 0.26), Vector3(90.0, 0.0, 0.0), wheel_mat, 8, false)

	var steam := create_harbor_steam_wisp("valve_wisp")
	steam.name = "ValveSteamPlume"
	steam.position = Vector3(0.24, 2.15, 0.12)
	root.add_child(steam)

	steam_valves.append({
		"emitter": steam,
		"phase": phase_offset,
	})
	return root


static func spawn_warm_smog_shaft(parent: Node, shaft_name: String, pos: Vector3, width: float = 4.2, height: float = 11.5) -> MeshInstance3D:
	## Diagonal hazy industrial-amber sunbeam / smog shaft angled to match the low burnt-copper sun,
	## using soft alpha-feathered smoke texture so there are ZERO hard rectangular card edges!
	var qm := QuadMesh.new()
	qm.size = Vector2(width, height)
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = VfxFactory.get_soft_smoke_texture()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	smat.albedo_color = Color(0.95, 0.56, 0.24, 0.11)

	var mi := MeshInstance3D.new()
	mi.name = shaft_name
	mi.mesh = qm
	mi.material_override = smat
	mi.position = pos
	mi.rotation_degrees = Vector3(0.0, 0.0, -24.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_to_group("d07_smog_shafts")
	parent.add_child(mi)
	return mi


static func spawn_industrial_ash_field(parent: Node, node_name: String, pos: Vector3, span_x: float) -> GPUParticles3D:
	## Drifting heavy industrial ash & glowing copper/amber embers replacing Sector 04's outdoor rain.
	var ash := GPUParticles3D.new()
	ash.name = node_name
	ash.position = pos
	ash.amount = 42
	ash.lifetime = 4.4
	ash.preprocess = 2.4
	ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ash.visibility_aabb = AABB(Vector3(-span_x * 0.6, -4.0, -4.0), Vector3(span_x * 1.2, 10.0, 8.0))
	var is_headless := (DisplayServer.get_name() == "headless")
	ash.emitting = not is_headless
	ash.visible = not is_headless
	ash.add_to_group("d07_industrial_ash")

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(span_x * 0.5, 2.4, 1.05)
	proc.direction = Vector3(-0.85, -0.18, 0.0)
	proc.spread = 24.0
	proc.initial_velocity_min = 0.45
	proc.initial_velocity_max = 1.25
	proc.gravity = Vector3(-0.18, -0.06, 0.0)
	proc.scale_min = 0.50
	proc.scale_max = 1.25

	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.72, 1.0])
	g.colors = PackedColorArray([
		Color(0.95, 0.62, 0.28, 0.0),
		Color(0.96, 0.58, 0.24, 0.62),
		Color(0.74, 0.44, 0.26, 0.45),
		Color(0.42, 0.26, 0.18, 0.0),
	])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	proc.color_ramp = gt

	var quad := QuadMesh.new()
	quad.size = Vector2(0.062, 0.062)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = VfxFactory.get_soft_spark_texture()
	mat.albedo_color = Color.WHITE
	mat.emission_enabled = true
	mat.emission = Color("#e88c3c")
	mat.emission_energy_multiplier = 1.45
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	quad.material = mat
	ash.process_material = proc
	ash.draw_pass_1 = quad
	parent.add_child(ash)
	return ash


# ==============================================================================
# PART 5: 5-LAYER INDUSTRIAL MEGACITY BACKDROP (Z = -10 .. -130)
# ==============================================================================

static func build_industrial_skyline_5_layers(
	backdrop_root: Node3D,
	hover_traffic: Array[Dictionary],
	swinging_hooks: Array[Dictionary],
	flare_mats: Array[StandardMaterial3D]
) -> void:
	## Dedicated Blade Runner 2049 Burnt-Copper 5-Layer Industrial Megacity Backdrop.
	## Strict Non-Overlapping Z-Separation Buffers across all 5 layers:
	##   L1: -2.4 .. -7.5   (built by the 5 Sub-Zones)
	##   L2: -12.0 .. -22.0 (Parallel Highway, Water Towers & Cargo Cranes)
	##   [Buffer -22..-30: Elevated Metro Viaduct centered at Z=-26.0]
	##   L3: -30.0 .. -48.0 (Giant Refinery Cooling Towers, Flare Stacks & Spire Base Buttresses)
	##   L4: -60.0 .. -86.0 (Colossal Mega-Bridges & Distant Syndicate Spire Lower Pylons)
	##   L5: -98.0 .. -130.0 (Jagged Far-Horizon Industrial Skyline Silhouettes)
	var rust_l2 := make_rust_steel_mat(Color("#444042"), Color("#783a1d"), 0.52, 0.85, 0.0)
	var conc_l2 := make_concrete_pillar_mat(Color("#605852"), Color("#3e3835"), Color("#734f38"))
	var ref_l3 := make_matte_mat(Color("#362b2b"), 0.88, 0.25)
	var bridge_l4 := make_matte_mat(Color("#402f2b"), 0.92, 0.18)
	var spire_pylon_mat := make_matte_mat(Color("#292428"), 0.72, 0.48)
	var sil_l5 := make_matte_mat(Color("#4b3228"), 0.96, 0.05)

	var amber_head := make_emissive_mat(Color("#ffe0a0"), Color("#ffa43e"), 2.3)
	var red_tail := make_emissive_mat(Color("#ff5244"), Color("#e82e24"), 1.9)
	var flare_orange := make_emissive_mat(Color("#ffc464"), Color("#ff621c"), 3.0)
	flare_mats.append(flare_orange)
	var spire_trim := make_emissive_mat(Color("#ffda8e"), Color("#ffa03c"), 1.85)
	var smog_billow := StandardMaterial3D.new()
	smog_billow.albedo_texture = VfxFactory.get_soft_smoke_texture()
	smog_billow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smog_billow.albedo_color = Color(0.84, 0.48, 0.24, 0.26)
	smog_billow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smog_billow.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	# ------------------------------------------------------------------
	# LAYER 2 (STRICT Z = -12.0 .. -22.0): Parallel Elevated Highway Decks,
	# Moving Amber Headlights, Rusted Water Towers & Stacked Cargo Cranes
	# ------------------------------------------------------------------
	var l2_root := Node3D.new()
	l2_root.name = "SkylineLayer2_ParallelHighway"
	l2_root.add_to_group("d07_skyline_layer_2")
	backdrop_root.add_child(l2_root)

	# Parallel elevated highway deck running the full length at Z = -14.2 (spans -12.3 .. -16.1)
	add_box(l2_root, "ParallelHwyDeck", Vector3(500.0, 1.05, 3.8), Vector3(190.0, 5.2, -14.2), conc_l2, false)
	add_box(l2_root, "ParallelHwyRail", Vector3(500.0, 0.48, 0.22), Vector3(190.0, 5.95, -12.35), rust_l2, false)
	for px in range(-45, 430, 26):
		add_box(l2_root, "ParallelPier_%d" % px, Vector3(1.85, 11.0, 1.8), Vector3(float(px), 0.2, -14.2), conc_l2, false)

	# Distant moving amber headlights & crimson taillights streaming along the parallel highway
	for hi in range(10):
		var hc := Node3D.new()
		hc.name = "ParallelHwyVehicle_%d" % hi
		var dir := 1.0 if (hi % 2 == 0) else -1.0
		var z_lane := -13.3 if dir > 0.0 else -15.1
		hc.position = Vector3(-40.0 + float(hi) * 46.0, 6.25, z_lane)
		l2_root.add_child(hc)
		add_box(hc, "Hull", Vector3(3.2, 0.72, 1.15), Vector3.ZERO, rust_l2, false)
		add_box(hc, "Head", Vector3(0.32, 0.26, 0.92), Vector3(dir * 1.65, 0.0, 0.0), amber_head, false)
		add_box(hc, "Tail", Vector3(0.28, 0.22, 0.88), Vector3(-dir * 1.65, 0.0, 0.0), red_tail, false)
		hover_traffic.append({
			"node": hc,
			"speed": dir * (13.0 + float(hi % 4) * 2.8),
			"min_x": -60.0,
			"max_x": 440.0,
		})

	# Rusted Water Towers & Stacked Cargo Cranes in Layer 2 (strictly Z = -17.35 .. -21.25, zero clip with ParallelHwy!)
	for wtx in [18.0, 88.0, 152.0, 232.0, 304.0]:
		var wt := Node3D.new()
		wt.name = "L2WaterTower_%d" % int(wtx)
		wt.position = Vector3(wtx, 0.0, -19.2)
		l2_root.add_child(wt)
		for lx in [-0.95, 0.95]:
			for lz in [-0.95, 0.95]:
				add_box(wt, "Leg_%d_%d" % [int(lx * 10), int(lz * 10)], Vector3(0.24, 10.5, 0.24), Vector3(lx, 5.25, lz), rust_l2, false)
		add_cyl(wt, "Tank", 1.85, 4.4, Vector3(0.0, 12.6, 0.0), Vector3.ZERO, rust_l2, 10, false)
		add_cyl(wt, "Roof", 2.00, 0.65, Vector3(0.0, 15.0, 0.0), Vector3.ZERO, rust_l2, 10, false)

	for cx in [52.0, 126.0, 206.0, 276.0, 344.0]:
		var cr := Node3D.new()
		cr.name = "L2CargoCrane_%d" % int(cx)
		cr.position = Vector3(cx, 0.0, -20.6)
		l2_root.add_child(cr)
		add_box(cr, "Mast", Vector3(1.10, 19.5, 1.10), Vector3(0.0, 9.75, 0.0), rust_l2, false)
		var jib := add_box(cr, "Jib", Vector3(18.0, 0.85, 0.90), Vector3(4.2, 18.8, 0.0), rust_l2, false)
		jib.rotation_degrees.z = 5.0
		add_box(cr, "Counterweight", Vector3(3.2, 1.6, 1.25), Vector3(-4.2, 18.4, 0.0), conc_l2, false)
		add_box(cr, "WarnLight", Vector3(0.35, 0.35, 0.35), Vector3(12.6, 19.9, 0.0), flare_orange, false)
		# Swinging suspended cargo crane hook in Layer 2
		var hook_piv := Node3D.new()
		hook_piv.name = "L2CraneSwingHook"
		hook_piv.position = Vector3(9.5, 18.8, 0.0)
		cr.add_child(hook_piv)
		add_cyl(hook_piv, "Cable", 0.04, 6.2, Vector3(0.0, -3.1, 0.0), Vector3.ZERO, make_matte_mat(Color("#151110"), 0.85, 0.3), 6, false)
		add_box(hook_piv, "CargoBlock", Vector3(2.4, 1.25, 1.1), Vector3(0.0, -6.5, 0.0), rust_l2, false)
		swinging_hooks.append({
			"pivot": hook_piv,
			"amp_deg": 3.4,
			"speed": 0.52 + fposmod(cx * 0.017, 0.25),
			"phase": cx * 0.09,
		})

	# ------------------------------------------------------------------
	# LAYER 3 (STRICT Z = -30.0 .. -48.0): Giant Refinery Cooling Towers,
	# Blast Furnaces with Flickering Orange Flare Stacks & Soft Backlit Smog
	# ------------------------------------------------------------------
	var l3_root := Node3D.new()
	l3_root.name = "SkylineLayer3_Refineries"
	l3_root.add_to_group("d07_skyline_layer_3")
	backdrop_root.add_child(l3_root)

	for rx in range(-36, 368, 44):
		var fx := float(rx)
		var rz := -37.2 - fposmod(absf(fx) * 0.23, 4.4)
		var h_cool := 24.0 + fposmod(absf(fx) * 0.53, 12.0)
		# Tapered refinery cooling tower (bottom_radius=5.2 -> Z in -32.0 .. -46.8, strictly inside L3!)
		var cmesh := CylinderMesh.new()
		cmesh.top_radius = 3.8
		cmesh.bottom_radius = 5.2
		cmesh.height = h_cool
		cmesh.radial_segments = 12
		var ct := MeshInstance3D.new()
		ct.name = "L3CoolingTower_%d" % rx
		ct.mesh = cmesh
		ct.material_override = ref_l3
		ct.position = Vector3(fx, h_cool * 0.5 - 2.0, rz)
		ct.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l3_root.add_child(ct)

		# Adjacent tall blast furnace flare stack with flickering orange flame crown
		var stack_h := h_cool + 9.5
		add_cyl(l3_root, "L3FlareStack_%d" % rx, 0.90, stack_h, Vector3(fx + 10.5, stack_h * 0.5 - 2.0, rz - 1.4), Vector3.ZERO, ref_l3, 8, false)
		add_box(l3_root, "L3FlareFlame_%d" % rx, Vector3(1.5, 2.2, 1.5), Vector3(fx + 10.5, stack_h - 0.8, rz - 1.4), flare_orange, false)

		# Glowing industrial refinery slit windows & tank (strictly inside -30..-48)
		add_box(l3_root, "L3RefineryGlow_%d" % rx, Vector3(8.2, 0.72, 0.32), Vector3(fx + 18.5, 12.5, rz + 3.15), amber_head, false)
		add_box(l3_root, "L3RefineryTank_%d" % rx, Vector3(10.5, 14.0, 6.0), Vector3(fx + 18.5, 5.5, rz), ref_l3, false)

		# Soft alpha-feathered copper-orange smog billow card drifting behind cooling tower top
		var bq := QuadMesh.new()
		bq.size = Vector2(22.0, 12.0)
		var bm := MeshInstance3D.new()
		bm.name = "L3SmogPlume_%d" % rx
		bm.mesh = bq
		bm.material_override = smog_billow
		bm.position = Vector3(fx + 4.0, h_cool + 3.2, rz - 2.2)
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l3_root.add_child(bm)

	# ------------------------------------------------------------------
	# LAYER 4 (STRICT Z = -60.0 .. -86.0): Colossal Industrial Bridge Arches
	# & Distant Syndicate Spire Lower Pylons (ZERO Bridge-Pylon Overlap!)
	# ------------------------------------------------------------------
	var l4_root := Node3D.new()
	l4_root.name = "SkylineLayer4_MegaBridgesAndSpirePylons"
	l4_root.add_to_group("d07_skyline_layer_4")
	backdrop_root.add_child(l4_root)

	# Colossal horizontal megabridge deck at Z = -65.0 (spans -62.5 .. -67.5, X = -65 .. +365)
	add_box(l4_root, "L4MegaBridgeDeck", Vector3(430.0, 3.2, 5.0), Vector3(150.0, 26.0, -65.0), bridge_l4, false)
	for bx in range(-40, 360, 68):
		var fbx := float(bx)
		add_box(l4_root, "L4BridgeTower_%d" % bx, Vector3(5.6, 52.0, 4.8), Vector3(fbx, 22.0, -65.0), bridge_l4, false)
		# Diagonal cable-stay / arch braces
		var arch_l := add_box(l4_root, "L4ArchL_%d" % bx, Vector3(32.0, 1.8, 2.0), Vector3(fbx + 17.0, 33.0, -65.0), bridge_l4, false)
		arch_l.rotation_degrees.z = -24.0
		var arch_r := add_box(l4_root, "L4ArchR_%d" % bx, Vector3(32.0, 1.8, 2.0), Vector3(fbx + 51.0, 33.0, -65.0), bridge_l4, false)
		arch_r.rotation_degrees.z = 24.0

	# Monumental Syndicate Spire Lower Pylons cleanly behind bridge at Z = -74..-81 (depth 8.0 -> -70..-85, strictly inside L4!)
	for sp_idx in range(3):
		var spx := 382.0 + float(sp_idx) * 24.0
		var spz := -74.0 - float(sp_idx) * 3.5
		var sph := 96.0 + float(sp_idx) * 18.0
		add_box(l4_root, "L4SpirePylon_%d" % sp_idx, Vector3(13.0 - float(sp_idx) * 1.2, sph, 8.0), Vector3(spx, sph * 0.5 - 6.0, spz), spire_pylon_mat, false)
		add_box(l4_root, "L4SpireTrim_%d" % sp_idx, Vector3(0.95, sph * 0.85, 0.42), Vector3(spx - 4.8, sph * 0.45, spz + 4.1), spire_trim, false)
		add_box(l4_root, "L4SpireTrimR_%d" % sp_idx, Vector3(0.95, sph * 0.85, 0.42), Vector3(spx + 4.8, sph * 0.45, spz + 4.1), spire_trim, false)

	# ------------------------------------------------------------------
	# LAYER 5 (STRICT Z = -98.0 .. -130.0): Hazy Jagged Industrial Skyline
	# Silhouettes Against the Copper-Orange Sunset Horizon (ZERO Overlap!)
	# ------------------------------------------------------------------
	var l5_root := Node3D.new()
	l5_root.name = "SkylineLayer5_FarHorizonSilhouettes"
	l5_root.add_to_group("d07_skyline_layer_5")
	backdrop_root.add_child(l5_root)

	var hx := -75.0
	var hi_idx := 0
	while hx <= 465.0:
		var bw := 16.0 + fposmod(float(hi_idx) * 7.3, 16.0)
		var bh := 38.0 + fposmod(float(hi_idx) * 17.9, 46.0)
		var bz := -105.0 - fposmod(float(hi_idx) * 11.1, 18.0)
		add_box(l5_root, "L5MegaSil_%d" % hi_idx, Vector3(bw, bh, 10.0), Vector3(hx, bh * 0.5 - 8.0, bz), sil_l5, false)
		if hi_idx % 2 == 0:
			# Stepped crown & industrial antenna spire
			add_box(l5_root, "L5Crown_%d" % hi_idx, Vector3(bw * 0.55, bh * 0.24, 8.0), Vector3(hx, bh + bh * 0.10 - 8.0, bz), sil_l5, false)
			add_cyl(l5_root, "L5Ant_%d" % hi_idx, 0.45, 16.0, Vector3(hx + bw * 0.15, bh + bh * 0.24, bz), Vector3.ZERO, sil_l5, 6, false)
		hx += bw + 3.2
		hi_idx += 1


# ==============================================================================
# PART 6: PORT SECTOR 07 — SHIPPING CONTAINERS, QUAY PROPS, CLIMBABLE PORT
# GANTRY CRANES & PHASE-2 SWING ANCHOR RIGS
# ==============================================================================

static func spawn_shipping_container(
	parent: Node,
	cont_name: String,
	center_pos: Vector3,
	size: Vector3,
	cont_mat: Material,
	solid_collider: bool = false
) -> Node3D:
	## Authentic real-PBR corrugated steel shipping container with heavy structural corner castings,
	## top/bottom rail frames, vertical door locking bars, and optional 1:1 StaticBody3D collision.
	var root: Node3D
	if solid_collider:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		root = sb
	else:
		root = Node3D.new()
	root.name = cont_name
	root.position = center_pos
	root.add_to_group("d07_shipping_containers")
	parent.add_child(root)

	var frame_mat := make_matte_mat(Color("#1a222b"), 0.54, 0.65)
	var lock_mat := make_matte_mat(Color("#768492"), 0.36, 0.82)

	# Corrugated steel main body
	add_box(root, "CorrugatedBody", size, Vector3.ZERO, cont_mat, true)

	# Heavy structural corner castings & horizontal frame rails framing the container silhouette
	var hw := size.x * 0.5
	var hh := size.y * 0.5
	var hd := size.z * 0.5
	for sx: float in [-hw + 0.08, hw - 0.08]:
		for sz: float in [-hd + 0.08, hd - 0.08]:
			add_box(root, "CornerPost_%d_%d" % [int(sx * 10), int(sz * 10)], Vector3(0.20, size.y + 0.04, 0.20), Vector3(sx, 0.0, sz), frame_mat, false)
	for sy: float in [-hh + 0.07, hh - 0.07]:
		add_box(root, "RailF_%d" % int(sy * 10), Vector3(size.x + 0.04, 0.14, 0.12), Vector3(0.0, sy, hd - 0.02), frame_mat, false)
		add_box(root, "RailB_%d" % int(sy * 10), Vector3(size.x + 0.04, 0.14, 0.12), Vector3(0.0, sy, -hd + 0.02), frame_mat, false)
	# Steel cargo door locking rods on east end
	for dz: float in [-0.36, 0.36]:
		add_cyl(root, "DoorRod_%d" % int(dz * 100), 0.024, size.y - 0.28, Vector3(hw + 0.02, 0.0, dz), Vector3.ZERO, lock_mat, 6, false)
	return root


static func spawn_mooring_bollard(parent: Node, bollard_name: String, pos: Vector3, with_hawser_coil: bool = true) -> Node3D:
	## Heavy cast-iron harbor T-head mooring bollard mounted on a vivid bolted yellow steel baseplate.
	var root := Node3D.new()
	root.name = bollard_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	root.add_to_group("d07_mooring_bollards")
	parent.add_child(root)

	var iron_mat := make_matte_mat(Color("#222a32"), 0.44, 0.78)
	var yellow_mat := make_matte_mat(Color("#c99422"), 0.42, 0.42)
	var rope_mat := make_matte_mat(Color("#8c724c"), 0.90, 0.04)

	add_box(root, "BollardYellowRim", Vector3(0.96, 0.08, 0.74), Vector3(0.0, 0.04, 0.0), yellow_mat, true)
	for bx_c: float in [-0.36, 0.36]:
		for bz_c: float in [-0.24, 0.24]:
			add_box(root, "BollardBolt_%d_%d" % [int(bx_c * 10), int(bz_c * 10)], Vector3(0.08, 0.04, 0.08), Vector3(bx_c, 0.095, bz_c), iron_mat, false)
	add_box(root, "BollardPlinth", Vector3(0.42, 0.48, 0.38), Vector3(0.0, 0.30, 0.0), iron_mat, true)
	add_box(root, "BollardCap", Vector3(0.52, 0.12, 0.44), Vector3(0.0, 0.58, 0.0), yellow_mat, true)
	add_cyl(root, "BollardHorn", 0.072, 0.62, Vector3(0.0, 0.44, 0.0), Vector3(0.0, 0.0, 90.0), iron_mat, 8, false)

	if with_hawser_coil:
		# Coiled thick dockside mooring hawser beside the bollard
		for ci in range(3):
			add_cyl(root, "HawserCoil_%d" % ci, 0.34 - float(ci) * 0.05, 0.075, Vector3(0.76, 0.04 + float(ci) * 0.072, 0.08), Vector3.ZERO, rope_mat, 12, false)
	return root


static func spawn_quay_rubber_fender(parent: Node, fender_name: String, pos: Vector3) -> Node3D:
	## Heavy cylindrical rubber marine ship fender mounted vertically on the concrete quay sea wall.
	var root := Node3D.new()
	root.name = fender_name
	root.position = pos
	parent.add_child(root)
	var rubber_mat := make_matte_mat(Color("#121519"), 0.84, 0.08)
	var chain_mat := make_matte_mat(Color("#39424c"), 0.62, 0.72)
	add_cyl(root, "RubberBumper", 0.34, 1.95, Vector3(0.0, -1.05, 0.0), Vector3.ZERO, rubber_mat, 10, false)
	add_box(root, "MountStrapT", Vector3(0.18, 0.10, 0.45), Vector3(0.0, -0.15, 0.12), chain_mat, false)
	add_box(root, "MountStrapB", Vector3(0.18, 0.10, 0.45), Vector3(0.0, -1.85, 0.12), chain_mat, false)
	return root


static func spawn_harbor_floodlight_tower(
	parent: Node,
	tower_name: String,
	pos: Vector3,
	crane_mat: Material,
	beacon_mats: Array[StandardMaterial3D]
) -> Node3D:
	## High-mast maritime harbor sodium floodlight tower casting dramatic amber pools across the wet pier.
	var root := Node3D.new()
	root.name = tower_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var steel_mat := make_matte_mat(Color("#36424d"), 0.56, 0.68)
	var lamp_mat := make_emissive_mat(Color("#ffe2a0"), Color("#ff9c34"), 3.6)
	var red_mat := make_emissive_mat(Color("#ff584a"), Color("#ff2a20"), 2.8)
	beacon_mats.append(red_mat)

	add_box(root, "MastPlinth", Vector3(0.85, 0.65, 0.85), Vector3(0.0, 0.32, 0.0), crane_mat, true)
	add_cyl(root, "MastPole", 0.14, 10.8, Vector3(0.0, 5.4, 0.0), Vector3.ZERO, steel_mat, 8, true)
	add_box(root, "LampCrossbar", Vector3(2.4, 0.20, 0.32), Vector3(0.0, 10.7, 0.20), steel_mat, false)
	for lx: float in [-0.85, -0.28, 0.28, 0.85]:
		add_box(root, "FloodHead_%d" % int(lx * 100), Vector3(0.42, 0.26, 0.24), Vector3(lx, 10.65, 0.36), steel_mat, false)
		add_box(root, "FloodLens_%d" % int(lx * 100), Vector3(0.36, 0.18, 0.06), Vector3(lx, 10.62, 0.48), lamp_mat, false)
	add_box(root, "AviationTop", Vector3(0.24, 0.24, 0.24), Vector3(0.0, 11.15, 0.0), red_mat, false)

	var spot := SpotLight3D.new()
	spot.light_color = Color("#ffae52")
	spot.light_energy = 2.8
	spot.spot_range = 20.0
	spot.spot_angle = 50.0
	spot.light_volumetric_fog_energy = 0.12
	spot.shadow_enabled = false
	spot.position = Vector3(0.0, 10.45, 0.55)
	spot.rotation_degrees = Vector3(-68.0, 0.0, 0.0)
	root.add_child(spot)
	return root


static func spawn_crane_swing_anchor(
	parent: Node,
	anchor_name: String,
	world_pos: Vector3,
	crane_mat: Material,
	beacon_mats: Array[StandardMaterial3D],
	overhead_span_x: float = 0.0
) -> Marker3D:
	## Sleek Industrial High-Altitude Crane Swing Anchor Rig (Y = +22m..+25m)!
	## Marker3D in group "crane_swing_anchor" positioned cleanly at world_pos (Z = -0.85) with
	## an open steel lattice cantilever mast behind the quay (Z = -5.45), overhead trolley jib arm,
	## dark-steel pulley sheave wheel, forged iron grapple hook, and ONLY a subtle thin emissive
	## amber-cyan target ring (radius ~0.42m) — ZERO bulky cartoon cubes or neon squares!
	var marker := Marker3D.new()
	marker.name = anchor_name
	marker.position = world_pos
	marker.add_to_group("crane_swing_anchor")
	marker.set_meta("swing_radius", 7.8)
	parent.add_child(marker)

	var dark_steel := make_matte_mat(Color("#1d242c"), 0.48, 0.78)
	var gunmetal := make_matte_mat(Color("#2e3844"), 0.42, 0.82)
	var cable_steel := make_matte_mat(Color("#181e24"), 0.54, 0.75)
	var ring_mat := make_emissive_mat(Color("#b8ece4"), Color("#6ad6cc"), 1.35)
	var pilot_amber := make_emissive_mat(Color("#f2be68"), Color("#e89a38"), 1.25)
	beacon_mats.append(pilot_amber)

	if overhead_span_x > 1.0:
		# Sleek high-altitude crane-to-crane overhead steel suspension cable (ZERO ground mast blocking the open harbor basin!)
		add_cyl(marker, "OverheadSpanCableA", 0.055, overhead_span_x, Vector3(0.0, 2.55, -0.22), Vector3(0.0, 0.0, 90.0), cable_steel, 8, false)
		add_cyl(marker, "OverheadSpanCableB", 0.055, overhead_span_x, Vector3(0.0, 2.55, 0.22), Vector3(0.0, 0.0, 90.0), cable_steel, 8, false)
	else:
		# Tall open-lattice cantilever jib support mast behind quay (Z = -5.45 -> local z = -4.60)
		var mast_h := world_pos.y + 3.6
		var mz := -4.60
		for mx_off: float in [-0.35, 0.35]:
			add_box(marker, "SwingMastLeg_%d" % int(mx_off * 100), Vector3(0.20, mast_h, 0.20), Vector3(mx_off, -world_pos.y + mast_h * 0.5, mz), crane_mat, true)
		var rungs := int(floor(mast_h / 3.4))
		for ri in range(rungs):
			var ry := -world_pos.y + 1.6 + float(ri) * 3.4
			add_box(marker, "SwingMastTie_%d" % ri, Vector3(0.74, 0.12, 0.16), Vector3(0.0, ry, mz), crane_mat, false)
		# Overhead cantilever jib truss reaching from Z=-5.45 out to Z=-0.85 at +3.1m above grapple hook
		add_box(marker, "SwingJibTop", Vector3(0.46, 0.28, 5.2), Vector3(0.0, 3.15, mz * 0.48), crane_mat, false)
		add_box(marker, "SwingJibLow", Vector3(0.38, 0.20, 5.0), Vector3(0.0, 2.58, mz * 0.48), dark_steel, false)
		var diag := add_box(marker, "SwingJibBrace", Vector3(0.16, 0.16, 4.4), Vector3(0.0, 1.55, mz * 0.62), dark_steel, false)
		diag.rotation_degrees.x = 34.0

	# Sleek Industrial Dark-Steel Trolley Carriage with twin flanged steel wheels & vertical wire ropes
	add_box(marker, "TrolleyCarriage", Vector3(1.10, 0.30, 0.72), Vector3(0.0, 2.40, 0.0), dark_steel, false)
	for wx_off: float in [-0.38, 0.38]:
		add_cyl(marker, "TrolleyWheel_%d" % int(wx_off * 100), 0.13, 0.08, Vector3(wx_off, 2.56, 0.38), Vector3(90.0, 0.0, 0.0), gunmetal, 10, false)
		add_cyl(marker, "TrolleyWheelB_%d" % int(wx_off * 100), 0.13, 0.08, Vector3(wx_off, 2.56, -0.38), Vector3(90.0, 0.0, 0.0), gunmetal, 10, false)
	add_cyl(marker, "CableL", 0.022, 1.98, Vector3(-0.14, 1.38, 0.0), Vector3.ZERO, cable_steel, 6, false)
	add_cyl(marker, "CableR", 0.022, 1.98, Vector3(0.14, 1.38, 0.0), Vector3.ZERO, cable_steel, 6, false)

	# Realistic Dark-Steel Pulley Sheave Wheel + Cheek Plates (ZERO bulky neon boxes!)
	add_cyl(marker, "PulleySheaveWheel", 0.24, 0.10, Vector3(0.0, 0.42, 0.0), Vector3(90.0, 0.0, 0.0), gunmetal, 16, false)
	add_cyl(marker, "PulleyAxlePin", 0.06, 0.22, Vector3(0.0, 0.42, 0.0), Vector3(90.0, 0.0, 0.0), dark_steel, 10, false)
	for cz_off: float in [-0.09, 0.09]:
		add_cyl(marker, "PulleyCheek_%d" % int(cz_off * 100), 0.22, 0.035, Vector3(0.0, 0.42, cz_off), Vector3(90.0, 0.0, 0.0), dark_steel, 12, false)
	add_cyl(marker, "TinyPilotLamp", 0.045, 0.06, Vector3(0.0, 0.68, 0.0), Vector3.ZERO, pilot_amber, 8, false)

	# Forged Dark-Iron Crane Grapple Hook (swivel clevis + multi-segment curved J-hook + safety latch)
	add_cyl(marker, "HookSwivel", 0.075, 0.22, Vector3(0.0, 0.16, 0.0), Vector3.ZERO, dark_steel, 8, false)
	add_cyl(marker, "HookShank", 0.052, 0.28, Vector3(-0.04, -0.06, 0.0), Vector3(0.0, 0.0, 14.0), gunmetal, 8, false)
	add_cyl(marker, "HookBendLow", 0.055, 0.30, Vector3(0.04, -0.26, 0.0), Vector3(0.0, 0.0, 82.0), gunmetal, 8, false)
	add_cyl(marker, "HookTip", 0.045, 0.24, Vector3(0.20, -0.16, 0.0), Vector3(0.0, 0.0, -24.0), gunmetal, 8, false)
	add_box(marker, "HookSafetyLatch", Vector3(0.22, 0.025, 0.03), Vector3(0.08, -0.02, 0.0), crane_mat, false)

	# Subtle Thin Emissive Amber-Cyan Target Ring (outer_radius = 0.42m, razor-slim 0.028m tube!)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.392
	torus.outer_radius = 0.420
	torus.rings = 24
	torus.ring_segments = 10
	var ring_mi := MeshInstance3D.new()
	ring_mi.name = "SwingTargetRing"
	ring_mi.mesh = torus
	ring_mi.material_override = ring_mat
	ring_mi.position = Vector3(0.0, -0.06, 0.0)
	ring_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.add_child(ring_mi)

	var gl := OmniLight3D.new()
	gl.light_color = Color("#86e0d2")
	gl.light_energy = 0.45
	gl.omni_range = 3.2
	gl.light_volumetric_fog_energy = 0.03
	gl.shadow_enabled = false
	gl.position = Vector3(0.0, -0.06, 0.35)
	marker.add_child(gl)
	return marker


static func spawn_climbable_port_gantry_crane(
	parent: Node,
	crane_name: String,
	center_x: float,
	span_x: float,
	boom_y: float,
	apex_y: float,
	mats: Dictionary,
	anim_handles: Dictionary,
	with_suspended_container: bool = false
) -> Node3D:
	## Towering 6-7 Story Open-Lattice Steel Port Gantry Crane (boom_y = 16.6..19.5m, apex_y = 24.8..28.5m!):
	## - True open steel truss A-frame portal legs (4 corner chords + horizontal girts + diagonal X-bracing
	##   every ~3.2m bay — 100% transparent latticework, NEVER giant solid opaque yellow walls!)
	## - Heavy wheeled bogie bases sitting directly on the pier's embedded steel crane rails (Z=-2.35 & Z=-5.55)
	## - High-altitude glass-walled operator cabin with warm console light & interior control desk
	## - Rear counterweight machinery house + long seaside cantilever boom (Z=-5.6..-24.5) + diagonal forestay cables
	## - Top apex tower with flashing red maritime aviation strobes
	## - Suspended yellow Container Spreader (optionally holding a real-PBR shipping container mid-hoist!)
	var root := Node3D.new()
	root.name = crane_name
	root.position = Vector3(center_x, 0.0, 0.0)
	root.add_to_group("d07_port_gantry_cranes")
	root.set_meta("boom_y", boom_y)
	root.set_meta("apex_y", apex_y)
	root.set_meta("span_x", span_x)
	parent.add_child(root)

	var yellow_mat := mats["crane_yellow"] as Material
	var yellow_haz := mats["crane_hazard"] as Material
	var dark_steel := make_matte_mat(Color("#1f2832"), 0.50, 0.74)
	var conc_cw := mats["pier_concrete"] as Material
	var red_beacon := make_emissive_mat(Color("#ff5248"), Color("#ff221c"), 3.4)
	var cab_glass := StandardMaterial3D.new()
	cab_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cab_glass.albedo_color = Color(0.18, 0.30, 0.38, 0.48)
	cab_glass.roughness = 0.06
	cab_glass.metallic = 0.65
	var console_glow := make_emissive_mat(Color("#ffce78"), Color("#ff9832"), 1.65)
	var flood_lens := make_emissive_mat(Color("#ffe2a0"), Color("#ffaa48"), 2.2)
	anim_handles["beacon_mats"].append(red_beacon)

	var half_span := span_x * 0.5
	var leg_xs := [-half_span + 2.2, half_span - 2.2]
	var z_front := -2.35
	var z_back := -5.55
	var z_mid := (z_front + z_back) * 0.5
	var leg_dz := absf(z_front - z_back)
	var portal_clear_y := 5.8
	var truss_top_y := boom_y + 2.6

	# 1. Twin Towering Open-Lattice A-Frame Portal Towers + Wheeled Crane Rail Bogies
	for li in range(leg_xs.size()):
		var lx: float = float(leg_xs[li])
		# Heavy wheeled rail bogie carriages sitting directly on embedded steel rails at Z=-2.35 & Z=-5.55!
		for bz_idx in range(2):
			var bz := z_front if bz_idx == 0 else z_back
			add_box(root, "BogieBeam_%d_%d" % [li, bz_idx], Vector3(3.4, 0.58, 0.72), Vector3(lx, 0.56, bz), yellow_haz, true)
			for wx_off: float in [-1.25, -0.45, 0.45, 1.25]:
				add_cyl(root, "BogieWheel_%d_%d_%d" % [li, bz_idx, int(wx_off * 100)], 0.28, 0.22, Vector3(lx + wx_off, 0.28, bz), Vector3(90.0, 0.0, 0.0), dark_steel, 10, false)
		# Transverse sill girder connecting front & back bogies
		add_box(root, "SillTie_%d" % li, Vector3(0.95, 0.54, leg_dz + 0.5), Vector3(lx, 0.88, z_mid), yellow_haz, false)

		# Open-Lattice Twin-Chord Vertical Front & Rear Columns rising all 6-7 stories (Y=0.9 .. boom_y + 2.6 / apex_y)
		for cx_off: float in [-0.46, 0.46]:
			add_box(root, "FrontChord_%d_%d" % [li, int(cx_off * 100)], Vector3(0.28, truss_top_y - 0.8, 0.28), Vector3(lx + cx_off, 0.8 + (truss_top_y - 0.8) * 0.5, z_front), yellow_mat, true)
			add_box(root, "BackChord_%d_%d" % [li, int(cx_off * 100)], Vector3(0.30, apex_y - 0.8, 0.30), Vector3(lx + cx_off, 0.8 + (apex_y - 0.8) * 0.5, z_back), yellow_mat, true)

		# Horizontal Girts & Open Diagonal X-Bracing every ~3.2m bay all the way up the 6-7 story tower!
		var bay_h := 3.2
		var bays := maxi(4, int(floor((boom_y - 1.2) / bay_h)))
		var step_y := (boom_y - 1.2) / float(bays)
		for bi in range(bays):
			var y0 := 1.0 + float(bi) * step_y
			var y1 := y0 + step_y
			var ym := (y0 + y1) * 0.5
			# Horizontal tie-girts on front face, back face & side portals
			add_box(root, "FrontGirt_%d_%d" % [li, bi], Vector3(1.18, 0.18, 0.22), Vector3(lx, y1, z_front), yellow_mat, false)
			add_box(root, "BackGirt_%d_%d" % [li, bi], Vector3(1.22, 0.18, 0.22), Vector3(lx, y1, z_back), yellow_mat, false)
			if y1 >= portal_clear_y or bi == 0:
				add_box(root, "SideGirtL_%d_%d" % [li, bi], Vector3(0.22, 0.22, leg_dz), Vector3(lx - 0.46, y1, z_mid), yellow_mat, false)
				add_box(root, "SideGirtR_%d_%d" % [li, bi], Vector3(0.22, 0.22, leg_dz), Vector3(lx + 0.46, y1, z_mid), yellow_mat, false)
			# Front & back narrow X-diagonals between twin corner chords
			var f_len := Vector2(0.92, step_y).length()
			var f_ang := rad_to_deg(atan2(step_y, 0.92)) * (1.0 if bi % 2 == 0 else -1.0)
			var fd := add_box(root, "FrontDiag_%d_%d" % [li, bi], Vector3(f_len, 0.12, 0.12), Vector3(lx, ym, z_front), yellow_mat, false)
			fd.rotation_degrees.z = f_ang
			var bd := add_box(root, "BackDiag_%d_%d" % [li, bi], Vector3(f_len, 0.12, 0.12), Vector3(lx, ym, z_back), yellow_mat, false)
			bd.rotation_degrees.z = -f_ang
			# Side X-bracing between front & back legs (above vehicle clearance height Y >= 5.8m)
			if y0 >= portal_clear_y - 0.6:
				var s_len := Vector2(leg_dz, step_y).length()
				var s_ang := rad_to_deg(atan2(step_y, leg_dz))
				var s1 := add_box(root, "SideX1_%d_%d" % [li, bi], Vector3(0.14, 0.14, s_len), Vector3(lx, ym, z_mid), yellow_mat, false)
				s1.rotation_degrees.x = s_ang
				var s2 := add_box(root, "SideX2_%d_%d" % [li, bi], Vector3(0.14, 0.14, s_len), Vector3(lx, ym, z_mid), yellow_mat, false)
				s2.rotation_degrees.x = -s_ang

		# Slim Open Triangular Steel A-Frame Apex Lattice rising from front tower top to high apex headblock!
		var rise_y := apex_y - truss_top_y
		var a_len := Vector2(leg_dz, rise_y).length()
		var a_ang := rad_to_deg(atan2(rise_y, leg_dz))
		for cx_off: float in [-0.38, 0.38]:
			var aleg := add_box(root, "ApexStrut_%d_%d" % [li, int(cx_off * 100)], Vector3(0.22, 0.22, a_len), Vector3(lx + cx_off, truss_top_y + rise_y * 0.5, z_mid), yellow_mat, true)
			aleg.rotation_degrees.x = a_ang
		# Light open X-lace tie across the triangular apex legs (100% see-through!)
		add_box(root, "ApexMidTie_%d" % li, Vector3(0.92, 0.16, 0.18), Vector3(lx, (truss_top_y + apex_y) * 0.5, z_back), yellow_mat, false)
		var apex_x := add_box(root, "ApexCrossStrut_%d" % li, Vector3(0.14, 0.14, leg_dz * 0.55), Vector3(lx, (truss_top_y + apex_y) * 0.5, z_mid - 0.55), yellow_mat, false)
		apex_x.rotation_degrees.x = -24.0

	# 2. Slim Open-Lattice Longitudinal Sky-Girder (supporting the 6-7 story runnable DiamondPlate001 boom!)
	add_box(root, "MainGirderFront", Vector3(span_x + 2.4, 0.52, 0.44), Vector3(0.0, boom_y - 0.46, z_front), yellow_mat, true)
	add_box(root, "MainGirderBack", Vector3(span_x + 2.4, 0.52, 0.44), Vector3(0.0, boom_y - 0.46, z_back), yellow_mat, true)
	add_box(root, "UpperTrussChord", Vector3(span_x + 1.4, 0.30, 0.32), Vector3(0.0, truss_top_y, z_back), yellow_mat, false)
	# Sleek open twin-bar apex headblock truss instead of heavy solid box beam!
	add_box(root, "ApexCrownBeamTop", Vector3(span_x - 3.8, 0.34, 0.42), Vector3(0.0, apex_y + 0.18, z_back), yellow_mat, true)
	add_box(root, "ApexCrownBeamBot", Vector3(span_x - 3.8, 0.24, 0.32), Vector3(0.0, apex_y - 0.34, z_back), yellow_mat, false)
	var apex_segs := maxi(4, int(floor((span_x - 4.4) / 4.5)))
	var apex_step := (span_x - 4.4) / float(apex_segs)
	for ai in range(apex_segs):
		var ax := -half_span + 2.2 + (float(ai) + 0.5) * apex_step
		var ad := add_box(root, "ApexTrussDiag_%d" % ai, Vector3(apex_step * 0.95, 0.12, 0.12), Vector3(ax, apex_y - 0.08, z_back), yellow_mat, false)
		ad.rotation_degrees.z = 9.0 if (ai % 2 == 0) else -9.0

	# Open diagonal truss web along the rear upper girder (100% open airy lattice — blue sky & Arch Bridge shine right through!)
	var web_segs := maxi(5, int(floor(span_x / 4.2)))
	var web_step := (span_x - 4.4) / float(web_segs)
	for wi in range(web_segs):
		var wx := -half_span + 2.2 + (float(wi) + 0.5) * web_step
		var diag_l := Vector2(web_step, truss_top_y - boom_y + 0.4).length()
		var diag_a := rad_to_deg(atan2(truss_top_y - boom_y + 0.4, web_step)) * (1.0 if wi % 2 == 0 else -1.0)
		var strut := add_box(root, "WebStrut_%d" % wi, Vector3(diag_l, 0.14, 0.14), Vector3(wx, (boom_y + truss_top_y) * 0.5 - 0.1, z_back), yellow_mat, false)
		strut.rotation_degrees.z = diag_a
	# Longitudinal lower portal knee-braces high up at Y = boom_y - 2.6 so the 6-story bay underneath stays cavernous & dramatic!
	for li in range(leg_xs.size()):
		var lx: float = float(leg_xs[li])
		var dir_in := 1.0 if lx < 0.0 else -1.0
		var kb := add_box(root, "PortalKnee_%d" % li, Vector3(3.8, 0.20, 0.20), Vector3(lx + dir_in * 1.6, boom_y - 1.9, z_front), yellow_mat, false)
		kb.rotation_degrees.z = dir_in * 38.0

	# Flashing Red Aviation Strobe Beacons atop both Apex corners + tension mast cables
	for lx in leg_xs:
		add_cyl(root, "BeaconPole_%d" % int(lx), 0.055, 1.4, Vector3(lx, apex_y + 0.95, z_back), Vector3.ZERO, dark_steel, 6, false)
		add_box(root, "AviationBeacon_%d" % int(lx), Vector3(0.42, 0.42, 0.42), Vector3(lx, apex_y + 1.72, z_back), red_beacon, false)

	# 3. Cantilever Walkable Boom Support Brackets reaching Z = -0.58 underneath DiamondPlate001 deck
	# Skip brackets directly overlapping exterior tower ladders at leg_xs +/- 1.5m so ZERO beams clip ladders!
	var bracket_count := maxi(5, int(floor(span_x / 5.0)) + 1)
	for bi in range(bracket_count):
		var bx := lerpf(-half_span + 1.2, half_span - 1.2, float(bi) / float(maxi(1, bracket_count - 1)))
		var near_ladder := false
		for leg_x_v in leg_xs:
			if absf(bx - float(leg_x_v)) < 1.85:
				near_ladder = true
				break
		if near_ladder:
			continue
		add_box(root, "BoomSupportArm_%d" % bi, Vector3(0.32, 0.28, 2.35), Vector3(bx, boom_y - 0.34, -1.25), yellow_mat, false)
		var knee := add_box(root, "BoomKneeBrace_%d" % bi, Vector3(0.18, 0.18, 2.05), Vector3(bx, boom_y - 1.08, -1.68), yellow_mat, false)
		knee.rotation_degrees.x = -38.0

	# 4. Airy Open-Lattice Seaside Cantilever Ship-to-Shore Boom (Z = -5.55 .. -24.5) + Triangular A-Frame Apex & Tension Cables!
	var sea_boom_y := boom_y + 1.85
	add_box(root, "SeasideBoomL", Vector3(0.36, 0.56, 21.0), Vector3(-2.4, sea_boom_y, -14.2), yellow_mat, false)
	add_box(root, "SeasideBoomR", Vector3(0.36, 0.56, 21.0), Vector3(2.4, sea_boom_y, -14.2), yellow_mat, false)
	for sz_tie in [-7.5, -11.5, -15.5, -19.5, -23.8]:
		add_box(root, "SeaBoomTie_%d" % int(-sz_tie), Vector3(5.2, 0.26, 0.26), Vector3(0.0, sea_boom_y, sz_tie), yellow_mat, false)
	# Replace bulky enclosed yellow box with sleek open triangular steel A-frame lattice apex & compact exposed hoist winch drums!
	var winch_y := sea_boom_y + 0.55
	add_box(root, "WinchSkidFrame", Vector3(4.6, 0.24, 2.2), Vector3(0.0, sea_boom_y + 0.18, -4.4), dark_steel, false)
	add_cyl(root, "HoistWinchDrumA", 0.42, 1.55, Vector3(-1.1, winch_y + 0.12, -4.5), Vector3(0.0, 0.0, 90.0), dark_steel, 10, false)
	add_cyl(root, "HoistWinchDrumB", 0.36, 1.25, Vector3(1.15, winch_y + 0.08, -4.5), Vector3(0.0, 0.0, 90.0), dark_steel, 10, false)
	# Open triangular lattice A-frame masts converging at the apex above the boom center
	var mid_apex_y := apex_y + 0.85
	for sx_a: float in [-2.4, 2.4]:
		var p_top := Vector3(sx_a * 0.72, mid_apex_y, z_back)
		for z_foot: float in [z_front, z_back - 1.4]:
			var p_ft := Vector3(sx_a, sea_boom_y + 0.20, z_foot)
			var d_a := p_top - p_ft
			var strut_a := add_box(root, "OpenApexA_%d_%d" % [int(sx_a * 10), int(-z_foot * 10)], Vector3(0.20, 0.20, d_a.length()), (p_top + p_ft) * 0.5, yellow_mat, false)
			strut_a.basis = Basis.looking_at(d_a.normalized(), Vector3.UP)
	add_box(root, "OpenApexPinBar", Vector3(3.8, 0.24, 0.24), Vector3(0.0, mid_apex_y, z_back), yellow_mat, false)
	# Slender Diagonal Steel Tension Forestays & Backstays from Open Apex to Boom Tips!
	for sx_stay: float in [-2.4, 2.4]:
		var p_apex := Vector3(sx_stay * 0.72, mid_apex_y, z_back)
		for target_z: float in [-14.5, -23.8, -1.6]:
			var p_tip := Vector3(sx_stay, sea_boom_y + 0.24, target_z)
			var d_stay := p_tip - p_apex
			var stay := add_box(root, "Forestay_%d_%d" % [int(sx_stay * 10), int(absf(target_z))], Vector3(0.09, 0.09, d_stay.length()), (p_apex + p_tip) * 0.5, dark_steel, false)
			stay.basis = Basis.looking_at(d_stay.normalized(), Vector3.UP)

	# Swinging Suspended Container Spreader (optionally hoisting a real PBR shipping container mid-air!)
	var sp_piv := Node3D.new()
	sp_piv.name = "SeasideSpreaderPivot"
	sp_piv.position = Vector3(0.0, sea_boom_y - 0.5, -15.0)
	root.add_child(sp_piv)
	var cable_len := 7.2 if with_suspended_container else 6.2
	for cx_c: float in [-2.4, 2.4]:
		for cz_c: float in [-0.90, 0.90]:
			add_cyl(sp_piv, "SpreaderCable_%d_%d" % [int(cx_c * 10), int(cz_c * 10)], 0.036, cable_len, Vector3(cx_c, -cable_len * 0.5, cz_c), Vector3.ZERO, dark_steel, 6, false)
	add_box(sp_piv, "ContainerSpreaderBeam", Vector3(6.2, 0.65, 2.35), Vector3(0.0, -cable_len - 0.25, 0.0), yellow_haz, false)
	if with_suspended_container:
		var cont_arr: Array = mats["containers"] as Array
		var hoist_mat := cont_arr[int(absf(center_x)) % cont_arr.size()] as Material
		add_box(sp_piv, "MidHoistContainer", Vector3(6.1, 2.55, 2.35), Vector3(0.0, -cable_len - 1.85, 0.0), hoist_mat, false)
	anim_handles["swinging_hooks"].append({
		"pivot": sp_piv,
		"amp_deg": 1.8 if with_suspended_container else 2.5,
		"speed": 0.48 + fposmod(center_x * 0.013, 0.24),
		"phase": center_x * 0.07,
	})

	# 5. Authentic Underslung Port Gantry Operator Cabin mounted cleanly UNDERNEATH the boom trolley
	# on heavy structural dark-steel hanger brackets (never sitting atop or blocking the runnable catwalk!)
	var cab_x := half_span * 0.28
	var cab_y := boom_y - 2.45
	var cab_z := -3.95
	# Trolley carriage riding between MainGirderFront & MainGirderBack + 4 structural steel hanger struts
	add_box(root, "OpTrolleyFrame", Vector3(3.6, 0.42, leg_dz + 0.35), Vector3(cab_x, boom_y - 0.56, z_mid), dark_steel, false)
	for hx_off: float in [-1.35, 1.35]:
		for hz_off: float in [-0.95, 0.95]:
			add_box(root, "OpCabHanger_%d_%d" % [int(hx_off * 10), int(hz_off * 10)], Vector3(0.16, 1.15, 0.16), Vector3(cab_x + hx_off, boom_y - 1.12, cab_z + hz_off), dark_steel, false)
	add_box(root, "OpCabRoof", Vector3(3.15, 0.20, 2.35), Vector3(cab_x, cab_y + 0.96, cab_z), yellow_mat, false)
	add_box(root, "OpCabFloor", Vector3(3.05, 0.22, 2.25), Vector3(cab_x, cab_y - 0.96, cab_z), dark_steel, false)
	add_box(root, "OpCabBack", Vector3(2.95, 1.80, 0.16), Vector3(cab_x, cab_y, cab_z - 1.08), yellow_mat, false)
	for cx_p: float in [-1.42, 0.0, 1.42]:
		add_box(root, "OpCabPost_%d" % int(cx_p * 10), Vector3(0.11, 1.82, 0.11), Vector3(cab_x + cx_p, cab_y, cab_z + 1.06), dark_steel, false)
	add_box(root, "OpCabGlassFront", Vector3(2.82, 1.56, 0.06), Vector3(cab_x, cab_y, cab_z + 1.05), cab_glass, false)
	add_box(root, "OpCabGlassSide", Vector3(0.06, 1.56, 2.08), Vector3(cab_x + 1.45, cab_y, cab_z), cab_glass, false)
	add_box(root, "OpCabConsole", Vector3(1.55, 0.55, 0.50), Vector3(cab_x, cab_y - 0.52, cab_z + 0.42), dark_steel, false)
	add_box(root, "OpCabConsoleGlow", Vector3(1.20, 0.14, 0.10), Vector3(cab_x, cab_y - 0.16, cab_z + 0.52), console_glow, false)
	var cab_l := OmniLight3D.new()
	cab_l.light_color = Color("#ffbe62")
	cab_l.light_energy = 1.25
	cab_l.omni_range = 6.0
	cab_l.light_volumetric_fog_energy = 0.06
	cab_l.shadow_enabled = false
	cab_l.position = Vector3(cab_x, cab_y + 0.25, cab_z + 0.45)
	root.add_child(cab_l)

	# 6. Warm Dawn Work-Lamps mounted under high crane girder (subtle dawn accents, never washing out sunrise)
	for fi in range(2):
		var fx: float = (-half_span * 0.42) if fi == 0 else (half_span * 0.42)
		add_box(root, "CraneWorkLamp_%d" % fi, Vector3(0.95, 0.24, 0.42), Vector3(fx, boom_y - 0.94, z_front), dark_steel, false)
		add_box(root, "CraneWorkLens_%d" % fi, Vector3(0.80, 0.08, 0.30), Vector3(fx, boom_y - 1.07, z_front), flood_lens, false)
	return root


# ==============================================================================
# PART 7: BUSTLING PORT LANDMARK VEHICLES, MACHINERY & RECESSED CRANE RAILS
# ==============================================================================

static func spawn_recessed_crane_rails_and_drains(parent: Node, x_min: float, x_max: float) -> void:
	## Embedded steel gantry crane I-rails in sunken channels with rusted tie-plates (Z = -2.35 & Z = -5.55)
	## plus detailed slotted cast-iron storm-drainage grates along both Z = +1.70 and Z = -1.90!
	var root := Node3D.new()
	root.name = "Layer0_CraneRailsAndDrains"
	root.add_to_group("d07_crane_rails")
	parent.add_child(root)

	var span := x_max - x_min
	var mid_x := (x_min + x_max) * 0.5
	var channel_mat := make_matte_mat(Color("#15191e"), 0.88, 0.22)
	var rail_steel := make_matte_mat(Color("#727d88"), 0.28, 0.86)
	var rust_plate := make_matte_mat(Color("#543120"), 0.84, 0.48)
	var grate_frame := make_matte_mat(Color("#2a323a"), 0.62, 0.68)
	var grate_bar := make_matte_mat(Color("#444e58"), 0.46, 0.78)

	for rz: float in [-2.35, -5.55]:
		add_box(root, "RailChannel_%d" % int(-rz * 100), Vector3(span, 0.032, 0.48), Vector3(mid_x, 0.144, rz), channel_mat, false)
		add_box(root, "RailEdgeA_%d" % int(-rz * 100), Vector3(span, 0.038, 0.06), Vector3(mid_x, 0.148, rz + 0.24), rust_plate, false)
		add_box(root, "RailEdgeB_%d" % int(-rz * 100), Vector3(span, 0.038, 0.06), Vector3(mid_x, 0.148, rz - 0.24), rust_plate, false)
		add_box(root, "RailHead_%d" % int(-rz * 100), Vector3(span, 0.056, 0.13), Vector3(mid_x, 0.166, rz), rail_steel, false)
		for tx in range(int(x_min) + 2, int(x_max) - 2, 5):
			add_box(root, "RailTie_%d_%d" % [int(-rz * 10), tx], Vector3(0.32, 0.042, 0.42), Vector3(float(tx), 0.150, rz), rust_plate, false)

	# Heavy slotted cast-iron storm-drainage grates every 10m along front edge (Z = +1.70) & rear curb (Z = -1.88)
	for dx in range(int(x_min) + 4, int(x_max) - 4, 10):
		var fx := float(dx)
		for gz: float in [1.70, -1.86]:
			var gy := 0.008 if gz > 0.0 else 0.010
			add_box(root, "DrainPit_%d_%d" % [dx, int(gz * 10)], Vector3(2.2, 0.018, 0.48), Vector3(fx, gy, gz), channel_mat, false)
			add_box(root, "DrainFrameF_%d_%d" % [dx, int(gz * 10)], Vector3(2.32, 0.028, 0.06), Vector3(fx, gy + 0.008, gz + 0.23), grate_frame, false)
			add_box(root, "DrainFrameB_%d_%d" % [dx, int(gz * 10)], Vector3(2.32, 0.028, 0.06), Vector3(fx, gy + 0.008, gz - 0.23), grate_frame, false)
			for bi in range(6):
				var bx := fx - 0.90 + float(bi) * 0.36
				add_box(root, "DrainBar_%d_%d_%d" % [dx, int(gz * 10), bi], Vector3(0.08, 0.026, 0.40), Vector3(bx, gy + 0.010, gz), grate_bar, false)


static func _load_glb_scene(glb_path: String) -> PackedScene:
	if _glb_scene_cache.has(glb_path):
		return _glb_scene_cache[glb_path] as PackedScene
	var ps := ResourceLoader.load(glb_path) as PackedScene
	_glb_scene_cache[glb_path] = ps
	return ps


static func _accumulate_local_aabb(node: Node, parent_xform: Transform3D, state: Dictionary) -> void:
	var cur_xform := parent_xform
	if node is Node3D:
		cur_xform = parent_xform * (node as Node3D).transform
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var ma := mi.mesh.get_aabb()
			for i in range(8):
				var corner := cur_xform * ma.get_endpoint(i)
				if not bool(state["has"]):
					state["min"] = corner
					state["max"] = corner
					state["has"] = true
				else:
					var mn: Vector3 = state["min"]
					var mx: Vector3 = state["max"]
					state["min"] = Vector3(minf(mn.x, corner.x), minf(mn.y, corner.y), minf(mn.z, corner.z))
					state["max"] = Vector3(maxf(mx.x, corner.x), maxf(mx.y, corner.y), maxf(mx.z, corner.z))
	for ch in node.get_children():
		_accumulate_local_aabb(ch, cur_xform, state)


static func _get_glb_local_aabb(glb_path: String, inst: Node3D) -> AABB:
	if _glb_aabb_cache.has(glb_path):
		return _glb_aabb_cache[glb_path] as AABB
	var state := {"has": false, "min": Vector3.ZERO, "max": Vector3.ZERO}
	for ch in inst.get_children():
		_accumulate_local_aabb(ch, Transform3D.IDENTITY, state)
	if not bool(state["has"]) and inst is MeshInstance3D:
		_accumulate_local_aabb(inst, Transform3D.IDENTITY, state)
	var aabb := AABB(Vector3(-0.5, 0.0, -0.5), Vector3.ONE)
	if bool(state["has"]):
		var mn: Vector3 = state["min"]
		var mx: Vector3 = state["max"]
		aabb = AABB(mn, mx - mn)
	_glb_aabb_cache[glb_path] = aabb
	return aabb


static func _override_glb_meshes_mat(node: Node, mat: Material, cast_shadows: bool = false) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in node.get_children():
		_override_glb_meshes_mat(ch, mat, cast_shadows)


static func _polish_harbor_glb_materials(node: Node, paint_tint: Color = Color(1, 1, 1), cast_shadows: bool = true) -> void:
	## Tunes imported .glb StandardMaterial3D surfaces for 10:00 AM ACES Filmic lighting:
	## matte rubber tires, dark glossy reflective cab windows, crisp satin/metallic industrial paint!
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var nlow := mi.name.to_lower()
		var mesh := mi.mesh
		if mesh != null:
			var scount := mesh.get_surface_count()
			for si in range(scount):
				var src_mat := mi.get_active_material(si)
				if src_mat == null:
					src_mat = mesh.surface_get_material(si)
				var mat_name := (src_mat.resource_name.to_lower() if src_mat != null else "")
				var new_mat := (src_mat.duplicate() as StandardMaterial3D) if (src_mat is StandardMaterial3D) else StandardMaterial3D.new()
				if "window" in nlow or "glass" in nlow or "window" in mat_name or "glass" in mat_name:
					new_mat.albedo_color = Color("#0c1c2b")
					new_mat.roughness = 0.08
					new_mat.metallic = 0.25
					new_mat.metallic_specular = 0.94
					new_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				elif "tire" in mat_name or ("wheel" in nlow and si == 0):
					new_mat.roughness = 0.88
					new_mat.metallic = 0.04
					new_mat.albedo_color = new_mat.albedo_color.darkened(0.18)
				elif "trim_white" in mat_name or "rim" in mat_name:
					new_mat.roughness = 0.26
					new_mat.metallic = 0.65
				else:
					# Industrial painted metal / fiberglass body tuned for crisp 10:00 AM sunlight (zero raw plastic sheen!)
					new_mat.roughness = clampf(new_mat.roughness, 0.30, 0.56)
					if new_mat.roughness > 0.75 or new_mat.roughness < 0.18:
						new_mat.roughness = 0.38
					new_mat.metallic = clampf(maxf(new_mat.metallic, 0.26), 0.22, 0.52)
					if paint_tint != Color(1, 1, 1) and new_mat.albedo_texture == null:
						new_mat.albedo_color = new_mat.albedo_color * paint_tint
				mi.set_surface_override_material(si, new_mat)
	for ch in node.get_children():
		_polish_harbor_glb_materials(ch, paint_tint, cast_shadows)


static func spawn_glb_vehicle(
	parent: Node,
	node_name: String,
	glb_filename: String,
	target_len: float,
	paint_col: Color,
	pos: Vector3,
	yaw_deg: float,
	mist_strength: float = 0.08,
	cast_shadows: bool = false
) -> Node3D:
	## Instantiates a real Kenney Car Kit .glb from assets/models/harbor/vehicles/,
	## normalizes scale to exact target_len (4.2m-5.4m), seats wheel bottoms strictly flush at Y=0,
	## aligns forward +Z to yaw_deg, and applies polished automotive metallic paint + tinted glass shader!
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	root.add_to_group("d07_glb_vehicles")
	parent.add_child(root)

	var glb_path := HARBOR_VEHICLES_DIR + glb_filename
	var ps := _load_glb_scene(glb_path)
	if ps == null:
		return root
	var inst := ps.instantiate() as Node3D
	if inst == null:
		return root

	var aabb := _get_glb_local_aabb(glb_path, inst)
	var raw_len := maxf(aabb.size.z, 0.5)
	var scl := target_len / raw_len
	inst.scale = Vector3.ONE * scl
	var center_xz := aabb.position + aabb.size * 0.5
	# Seat wheel bottoms strictly flush at local Y = 0.0!
	inst.position = Vector3(-center_xz.x * scl, -aabb.position.y * scl, -center_xz.z * scl)
	_override_glb_meshes_mat(inst, make_vehicle_paint_mat(paint_col, mist_strength), cast_shadows)
	root.add_child(inst)
	root.set_meta("glb_source", glb_path)
	root.set_meta("normalized_length", target_len)
	root.set_meta("normalized_height", aabb.size.y * scl)
	root.set_meta("wheel_bottom_y", 0.0)
	return root


static func spawn_glb_harbor_equipment(
	parent: Node,
	node_name: String,
	glb_filename: String,
	target_len: float,
	pos: Vector3,
	yaw_deg: float,
	paint_tint: Color = Color(1, 1, 1),
	cast_shadows: bool = true
) -> Node3D:
	## Instantiates a real .glb semi-truck, tractor, trailer, or forklift from assets/models/harbor/,
	## auto-computes exact AABB so wheels sit 100% flush on concrete deck (local Y = 0.0), and
	## tunes imported StandardMaterial3D roughness/metallic for 10:00 AM ACES Filmic lighting!
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	root.add_to_group("d07_glb_harbor_equipment")
	root.add_to_group("d07_vehicles")
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var glb_path := HARBOR_MODELS_DIR + glb_filename
	var ps := _load_glb_scene(glb_path)
	if ps == null:
		return root
	var inst := ps.instantiate() as Node3D
	if inst == null:
		return root

	var aabb := _get_glb_local_aabb(glb_path, inst)
	var raw_len := maxf(aabb.size.z, 0.5)
	var scl := target_len / raw_len
	inst.scale = Vector3.ONE * scl
	var center_xz := aabb.position + aabb.size * 0.5
	inst.position = Vector3(-center_xz.x * scl, -aabb.position.y * scl, -center_xz.z * scl)
	_polish_harbor_glb_materials(inst, paint_tint, cast_shadows)
	root.add_child(inst)
	root.set_meta("glb_source", glb_path)
	root.set_meta("normalized_length", target_len)
	root.set_meta("normalized_width", aabb.size.x * scl)
	root.set_meta("normalized_height", aabb.size.y * scl)
	root.set_meta("wheel_bottom_y", 0.0)
	return root


static func spawn_flatbed_container_truck(
	parent: Node,
	truck_name: String,
	pos: Vector3,
	facing_dir: float,
	_cab_col: Color,
	_container_mat: Material,
	glb_variant: String = "semi-truck.glb",
	target_len: float = 11.4
) -> Node3D:
	## Real .glb Harbor Semi-Truck / Trailer / Tractor (replaces boxy procedural semi-truck!).
	## Preserves exact +X / -X facing convention (forward +Z of GLB rotated +/-90 deg around Y)
	## with zero negative-scale winding flips and wheels 100% flush on concrete deck!
	var yaw := 90.0 if facing_dir >= 0.0 else -90.0
	return spawn_glb_harbor_equipment(parent, truck_name, glb_variant, target_len, pos, yaw, Color(1, 1, 1), true)


static func spawn_harbor_forklift(parent: Node, node_name: String, pos: Vector3, yaw_deg: float, with_pallet: bool = true) -> Node3D:
	## Real .glb Harbor Forklift (assets/models/harbor/forklift.glb) with AABB wheel grounding
	## and optional wooden cargo pallet seated cleanly on the front forks!
	## Rotated +90 deg internally so local +X matches the legacy forks-forward convention for all callers!
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	root.add_to_group("d07_glb_harbor_equipment")
	root.add_to_group("d07_vehicles")
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var eq := spawn_glb_harbor_equipment(root, "ForkliftGLB", "forklift.glb", 3.15, Vector3.ZERO, 90.0, Color(1, 1, 1), true)
	root.set_meta("glb_source", eq.get_meta("glb_source", HARBOR_MODELS_DIR + "forklift.glb"))
	root.set_meta("normalized_length", 3.15)
	root.set_meta("wheel_bottom_y", 0.0)

	if with_pallet:
		var wood_mat := PixelArtFactory.get_crate_material()
		add_box(root, "LiftedPallet", Vector3(1.05, 0.12, 0.96), Vector3(1.48, 0.24, 0.0), wood_mat, false)
		add_box(root, "CargoCrateA", Vector3(0.86, 0.64, 0.82), Vector3(1.48, 0.62, 0.0), wood_mat, true)
	return root


static func spawn_straddle_carrier(parent: Node, node_name: String, pos: Vector3, crane_mat: Material, container_mat: Material) -> Node3D:
	## Towering 4-legged port Straddle Carrier straddling a shipping container lane (Z = -4.2)
	## with wheeled bogie sills, slender high portal legs, glass top operator cab & spreader!
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.add_to_group("d07_vehicles")
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var dark_steel := make_matte_mat(Color("#1f2832"), 0.54, 0.72)
	var tire_mat := make_matte_mat(Color("#121417"), 0.88, 0.06)
	var glass_mat := make_matte_mat(Color("#223a4c"), 0.08, 0.68)
	var cab_white := make_matte_mat(Color("#e4e8ec"), 0.40, 0.20)

	var leg_h := 7.6
	for sz: float in [-1.75, 1.75]:
		add_box(root, "SillBeam_%d" % int(sz * 100), Vector3(7.8, 0.56, 0.52), Vector3(0.0, 0.84, sz), dark_steel, true)
		for wx: float in [-3.1, -1.1, 1.1, 3.1]:
			add_cyl(root, "StradTire_%d_%d" % [int(sz * 100), int(wx * 10)], 0.52, 0.34, Vector3(wx, 0.52, sz), Vector3(90.0, 0.0, 0.0), tire_mat, 10, false)
		for lx: float in [-2.85, 2.85]:
			add_box(root, "StradLeg_%d_%d" % [int(sz * 100), int(lx * 10)], Vector3(0.42, leg_h, 0.42), Vector3(lx, 1.0 + leg_h * 0.5, sz), crane_mat, true)
		add_box(root, "TopBeam_%d" % int(sz * 100), Vector3(7.4, 0.62, 0.48), Vector3(0.0, leg_h + 1.0, sz), crane_mat, true)

	for lx: float in [-2.85, 0.0, 2.85]:
		add_box(root, "CrossArch_%d" % int(lx * 10), Vector3(0.48, 0.52, 4.0), Vector3(lx, leg_h + 1.1, 0.0), crane_mat, false)
	# Top operator cab & engine housing
	add_box(root, "StradCab", Vector3(2.2, 1.65, 2.4), Vector3(2.4, leg_h + 2.15, 0.0), cab_white, false)
	add_box(root, "StradCabGlass", Vector3(1.8, 0.85, 2.46), Vector3(2.55, leg_h + 2.25, 0.0), glass_mat, false)
	add_box(root, "StradEngine", Vector3(3.4, 1.25, 2.8), Vector3(-1.4, leg_h + 1.95, 0.0), crane_mat, false)
	# Suspended container being straddled inside the carrier frame
	add_box(root, "StradSpreader", Vector3(6.2, 0.38, 2.36), Vector3(0.0, 4.95, 0.0), dark_steel, false)
	for cx: float in [-2.4, 2.4]:
		for cz: float in [-0.9, 0.9]:
			add_cyl(root, "StradCable_%d_%d" % [int(cx * 10), int(cz * 10)], 0.028, 3.2, Vector3(cx, 6.6, cz), Vector3.ZERO, dark_steel, 6, false)
	spawn_shipping_container(root, "StraddledContainer", Vector3(0.0, 3.45, 0.0), Vector3(6.1, 2.55, 2.30), container_mat, false)
	return root


static func spawn_harbor_customs_gate(parent: Node, node_name: String, pos: Vector3) -> Node3D:
	## Authentic red-and-white striped harbor customs boom barrier & guard kiosk post.
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var box_mat := make_matte_mat(Color("#d8941c"), 0.50, 0.30)
	var red_mat := make_matte_mat(Color("#cc2d28"), 0.45, 0.12)
	var white_mat := make_matte_mat(Color("#eff2f5"), 0.45, 0.08)
	var dark_mat := make_matte_mat(Color("#202830"), 0.60, 0.58)

	add_box(root, "BarrierPedestal", Vector3(0.42, 1.15, 0.42), Vector3(0.0, 0.58, 0.0), box_mat, false)
	add_box(root, "BarrierCap", Vector3(0.48, 0.10, 0.48), Vector3(0.0, 1.18, 0.0), dark_mat, false)
	# Raised 45-degree striped customs barrier arm so road lane is open
	var arm_piv := Node3D.new()
	arm_piv.name = "BarrierArmPivot"
	arm_piv.position = Vector3(0.0, 0.98, 0.14)
	arm_piv.rotation_degrees.z = 52.0
	root.add_child(arm_piv)
	for si in range(6):
		add_box(arm_piv, "ArmSeg_%d" % si, Vector3(0.48, 0.09, 0.06), Vector3(0.28 + float(si) * 0.48, 0.0, 0.0), red_mat if si % 2 == 0 else white_mat, false)
	return root


static func spawn_nyx_smuggler_booth(parent: Node, node_name: String, pos: Vector3, container_mat: Material) -> Node3D:
	## Tarp-covered dockside contraband & cargo broker booth built beside Nyx's container,
	## complete with draped tarps, stacked barrels, wooden crates, cable spool & diesel generator!
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	root.add_to_group("d07_market_stalls")
	parent.add_child(root)

	var tarp_teal := make_matte_mat(Color("#2d7c8c"), 0.76, 0.04)
	var tarp_amber := make_matte_mat(Color("#e0922e"), 0.74, 0.04)
	var steel_mat := make_matte_mat(Color("#6a7d90"), 0.46, 0.54)
	var wood_mat := PixelArtFactory.get_crate_material()
	var gen_yellow := make_matte_mat(Color("#dfa028"), 0.48, 0.38)
	var lantern_mat := make_emissive_mat(Color("#ffe29a"), Color("#ffad44"), 1.65)

	# Open-front converted shipping container backdrop + sloped heavy canvas tarp canopy
	spawn_shipping_container(root, "NyxBoothContainer", Vector3(0.0, 1.32, -1.15), Vector3(6.4, 2.64, 2.30), container_mat, false)
	for px: float in [-2.85, 2.85]:
		add_cyl(root, "TarpPole_%d" % int(px * 10), 0.055, 2.65, Vector3(px, 1.32, 0.88), Vector3.ZERO, steel_mat, 8, false)
	var tarp := add_box(root, "CanvasTarp", Vector3(6.4, 0.08, 1.65), Vector3(0.0, 2.72, 0.25), tarp_teal, false)
	tarp.rotation_degrees.x = 14.0
	add_box(root, "TarpValance", Vector3(6.4, 0.28, 0.05), Vector3(0.0, 2.42, 1.02), tarp_amber, false)
	# Cargo broker counter, manifest crate, stacked oil drums, cable spool & portable generator
	add_box(root, "BrokerTable", Vector3(2.6, 0.88, 0.72), Vector3(-0.35, 0.44, 0.35), wood_mat, false)
	add_box(root, "ManifestBox", Vector3(0.58, 0.34, 0.44), Vector3(-0.95, 1.05, 0.32), steel_mat, false)
	add_cyl(root, "CargoDrumA", 0.28, 0.88, Vector3(1.85, 0.44, 0.35), Vector3.ZERO, tarp_amber, 10, false)
	add_cyl(root, "CargoDrumB", 0.28, 0.88, Vector3(2.42, 0.44, 0.22), Vector3.ZERO, steel_mat, 10, false)
	# Heavy wooden cable reel spool + diesel generator on left flank
	add_cyl(root, "CableSpoolFlangeA", 0.56, 0.08, Vector3(-2.35, 0.56, 0.42), Vector3(90.0, 0.0, 0.0), wood_mat, 12, false)
	add_cyl(root, "CableSpoolFlangeB", 0.56, 0.08, Vector3(-2.35, 0.56, 0.06), Vector3(90.0, 0.0, 0.0), wood_mat, 12, false)
	add_cyl(root, "CableSpoolCore", 0.42, 0.36, Vector3(-2.35, 0.56, 0.24), Vector3(90.0, 0.0, 0.0), make_matte_mat(Color("#1a1e22"), 0.85, 0.15), 10, false)
	add_box(root, "DieselGenerator", Vector3(1.15, 0.78, 0.64), Vector3(-3.75, 0.39, 0.15), gen_yellow, false)
	add_cyl(root, "GenExhaust", 0.045, 0.55, Vector3(-4.15, 0.95, 0.05), Vector3.ZERO, steel_mat, 6, false)
	# Warm hanging work-lanterns under tarp
	for lx: float in [-1.5, 1.4]:
		add_cyl(root, "BoothLantern_%d" % int(lx * 10), 0.10, 0.22, Vector3(lx, 2.34, 0.82), Vector3.ZERO, lantern_mat, 8, false)
	var bl := OmniLight3D.new()
	bl.light_color = Color("#ffbd66")
	bl.light_energy = 1.95
	bl.omni_range = 8.5
	bl.light_volumetric_fog_energy = 0.08
	bl.shadow_enabled = false
	bl.position = Vector3(0.0, 2.25, 1.05)
	root.add_child(bl)
	return root


static func spawn_tugboat_repair_slipway(parent: Node, node_name: String, pos: Vector3, welder_bays: Array[Dictionary]) -> Node3D:
	## Dockside tugboat/hull repair slipway cradle with steel dry-dock blocks, keel frame,
	## stacked cable spools, chain hoist gantry & live arc-welding sparks!
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var steel_mat := make_harbor_crane_metal_mat(Color("#323e4a"), 0.0, 1.0)
	var hull_red := make_harbor_ship_hull_mat(Color("#8c2a26"), 0.48, 0.34, 0.0, 0.05)
	var hull_navy := make_harbor_ship_hull_mat(Color("#233a52"), 0.42, 0.34, 0.0, 0.05)
	var hull_white := make_harbor_ship_hull_mat(Color("#bfc7cf"), 0.32, 0.34, 2.0, 0.05)
	var wood_mat := PixelArtFactory.get_crate_material()
	var crane_yel := make_harbor_crane_metal_mat(Color("#dfa022"), 0.0, 1.0)

	# Steel slipway cradle & keel blocks supporting a tugboat hull undergoing repair
	for kx: float in [-3.4, -1.2, 1.2, 3.4]:
		add_box(root, "KeelBlock_%d" % int(kx * 10), Vector3(0.65, 0.72, 2.1), Vector3(kx, 0.36, 0.0), wood_mat, false)
	add_box(root, "RepairHullBot", Vector3(8.2, 1.35, 2.4), Vector3(0.0, 1.35, 0.0), hull_red, true)
	add_box(root, "RepairHullTop", Vector3(8.6, 1.15, 2.55), Vector3(0.2, 2.55, 0.0), hull_navy, true)
	add_box(root, "RepairWheelhouse", Vector3(2.6, 1.75, 1.95), Vector3(-1.4, 3.95, 0.0), hull_white, false)
	add_box(root, "RepairWheelhouseGlass", Vector3(2.68, 0.62, 2.02), Vector3(-1.35, 4.15, 0.0), make_matte_mat(Color("#122432"), 0.08, 0.74), false)
	# A-frame portable dockyard chain hoist straddling the repair hull
	for hx: float in [-4.5, 4.5]:
		add_box(root, "HoistLeg_%d" % int(hx * 10), Vector3(0.24, 5.6, 0.24), Vector3(hx, 2.8, 0.0), crane_yel, false)
	add_box(root, "HoistBeam", Vector3(9.6, 0.36, 0.36), Vector3(0.0, 5.6, 0.0), crane_yel, false)
	# Cable reel spool beside slipway
	add_cyl(root, "SlipwaySpool", 0.62, 0.52, Vector3(5.6, 0.62, 0.55), Vector3(90.0, 0.0, 0.0), wood_mat, 12, false)
	# Live welding sparks right on the hull plating!
	welder_bays.append(spawn_arc_welder_bay(root, "SlipwayWelder", Vector3(1.8, 0.0, 1.45), 0.8))
	return root


static func spawn_harbor_radar_tower(parent: Node, node_name: String, pos: Vector3, radars: Array[Node3D], beacon_mats: Array[StandardMaterial3D]) -> Node3D:
	## Tall pierhead maritime harbor traffic control & radar tower overlooking Berth 05 & the bay!
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var steel_mat := make_harbor_crane_metal_mat(Color("#364452"), 0.0, 1.0)
	var white_cab := make_harbor_ship_hull_mat(Color("#bfc7cf"), 0.30, 0.36, 2.0, 0.05)
	var glass_mat := make_matte_mat(Color("#142838"), 0.08, 0.76)
	var red_mat := make_emissive_mat(Color("#ff5248"), Color("#ff2820"), 3.0)
	beacon_mats.append(red_mat)

	# 4-legged tapered open steel lattice mast (height 12.5m)
	var h := 12.0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var leg := add_box(root, "RadarLeg_%d_%d" % [int(sx), int(sz)], Vector3(0.22, h, 0.22), Vector3(sx * 0.95, h * 0.5, sz * 0.95), steel_mat, true)
			leg.rotation_degrees = Vector3(sz * 3.0, 0.0, -sx * 3.0)
	for ry in [2.8, 5.8, 8.8, 11.4]:
		var w := lerpf(2.2, 1.4, ry / h)
		add_box(root, "RadarRingF_%d" % int(ry), Vector3(w, 0.14, 0.14), Vector3(0.0, ry, w * 0.45), steel_mat, false)
		add_box(root, "RadarRingB_%d" % int(ry), Vector3(w, 0.14, 0.14), Vector3(0.0, ry, -w * 0.45), steel_mat, false)
	# Elevated traffic-control cab + rotating maritime radar scanner bar
	add_box(root, "ControlCab", Vector3(3.4, 2.3, 2.8), Vector3(0.0, 13.0, 0.0), white_cab, true)
	add_box(root, "ControlGlass", Vector3(3.52, 1.05, 2.92), Vector3(0.0, 13.2, 0.0), glass_mat, false)
	add_cyl(root, "RadarPedestal", 0.24, 1.8, Vector3(0.0, 15.0, 0.0), Vector3.ZERO, white_cab, 8, false)
	var spin := Node3D.new()
	spin.name = "PierheadRadarSpinner"
	spin.position = Vector3(0.0, 16.0, 0.0)
	root.add_child(spin)
	add_box(spin, "ScannerBar", Vector3(3.8, 0.24, 0.32), Vector3.ZERO, white_cab, false)
	radars.append(spin)
	add_box(root, "RadarAviationLight", Vector3(0.32, 0.32, 0.32), Vector3(0.0, 16.55, 0.0), red_mat, false)
	return root


# ==============================================================================
# PART 8: DETAILED PBR PORT WAREHOUSES, BERTH 05 EQUIPMENT & PIER STORYTELLING
# ==============================================================================

static func spawn_caged_bulkhead_lamp(parent: Node, lamp_name: String, pos: Vector3, emit_col: Color = Color("#ffba62"), with_light: bool = true) -> Node3D:
	## Industrial marine caged bulkhead wall lamp with steel guard bars & warm amber glow.
	var root := Node3D.new()
	root.name = lamp_name
	root.position = pos
	parent.add_child(root)
	var steel := make_matte_mat(Color("#252e38"), 0.54, 0.70)
	var bulb := make_emissive_mat(emit_col.lightened(0.18), emit_col, 2.2)
	add_box(root, "MountPlate", Vector3(0.28, 0.34, 0.06), Vector3(0.0, 0.0, 0.03), steel, false)
	add_cyl(root, "GlassDome", 0.095, 0.16, Vector3(0.0, 0.0, 0.11), Vector3(90.0, 0.0, 0.0), bulb, 10, false)
	add_box(root, "CageBarV", Vector3(0.025, 0.24, 0.04), Vector3(0.0, 0.0, 0.18), steel, false)
	add_box(root, "CageBarH", Vector3(0.22, 0.025, 0.04), Vector3(0.0, 0.0, 0.18), steel, false)
	if with_light:
		var ol := OmniLight3D.new()
		ol.light_color = emit_col
		ol.light_energy = 1.15
		ol.omni_range = 6.2
		ol.light_volumetric_fog_energy = 0.04
		ol.shadow_enabled = false
		ol.position = Vector3(0.0, -0.08, 0.45)
		root.add_child(ol)
	return root


static func spawn_dock_cable_reel(parent: Node, reel_name: String, pos: Vector3, radius: float = 0.68, yaw_deg: float = 0.0) -> Node3D:
	## Giant weathered wooden & steel maritime cable reel spool sitting on chocks.
	var root := Node3D.new()
	root.name = reel_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var wood := PixelArtFactory.get_crate_material()
	var steel_wire := make_matte_mat(Color("#242b33"), 0.48, 0.76)
	var iron := make_matte_mat(Color("#1e242c"), 0.56, 0.70)
	var w := radius * 0.82
	add_cyl(root, "FlangeF", radius, 0.08, Vector3(0.0, radius, w * 0.5), Vector3(90.0, 0.0, 0.0), wood, 14, true)
	add_cyl(root, "FlangeB", radius, 0.08, Vector3(0.0, radius, -w * 0.5), Vector3(90.0, 0.0, 0.0), wood, 14, true)
	add_cyl(root, "WireDrum", radius * 0.78, w - 0.06, Vector3(0.0, radius, 0.0), Vector3(90.0, 0.0, 0.0), steel_wire, 14, false)
	add_cyl(root, "CenterHub", radius * 0.22, w + 0.14, Vector3(0.0, radius, 0.0), Vector3(90.0, 0.0, 0.0), iron, 10, false)
	add_box(root, "ChockL", Vector3(0.24, 0.14, w + 0.10), Vector3(-radius * 0.65, 0.07, 0.0), wood, false)
	add_box(root, "ChockR", Vector3(0.24, 0.14, w + 0.10), Vector3(radius * 0.65, 0.07, 0.0), wood, false)
	return root


static func spawn_chainlink_fence_section(parent: Node, fence_name: String, pos: Vector3, width: float = 5.2, height: float = 2.45) -> Node3D:
	## Heavy galvanized steel industrial chain-link security fence bay with barbed-wire top arm.
	var root := Node3D.new()
	root.name = fence_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var post_mat := make_matte_mat(Color("#4c5660"), 0.46, 0.78)
	var wire_mat := StandardMaterial3D.new()
	wire_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wire_mat.albedo_color = Color(0.54, 0.60, 0.66, 0.34)
	wire_mat.roughness = 0.42
	wire_mat.metallic = 0.78
	wire_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var posts := maxi(2, int(round(width / 2.4)) + 1)
	for pi in range(posts):
		var px := lerpf(-width * 0.5, width * 0.5, float(pi) / float(posts - 1))
		add_cyl(root, "FencePost_%d" % pi, 0.042, height, Vector3(px, height * 0.5, 0.0), Vector3.ZERO, post_mat, 8, false)
		var arm := add_cyl(root, "BarbArm_%d" % pi, 0.025, 0.42, Vector3(px, height + 0.15, 0.12), Vector3(36.0, 0.0, 0.0), post_mat, 6, false)
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_cyl(root, "TopRail", 0.032, width, Vector3(0.0, height - 0.04, 0.0), Vector3(0.0, 0.0, 90.0), post_mat, 6, false)
	add_cyl(root, "MidRail", 0.026, width, Vector3(0.0, height * 0.50, 0.0), Vector3(0.0, 0.0, 90.0), post_mat, 6, false)
	add_cyl(root, "BotRail", 0.026, width, Vector3(0.0, 0.10, 0.0), Vector3(0.0, 0.0, 90.0), post_mat, 6, false)
	# Crisp open steel mesh lattice bars + subtle translucent wire screen
	add_box(root, "MeshScreen", Vector3(width - 0.08, height - 0.14, 0.02), Vector3(0.0, height * 0.5, 0.0), wire_mat, false)
	var diag_n := maxi(4, int(floor(width / 0.55)))
	for di in range(diag_n):
		var dx := lerpf(-width * 0.46, width * 0.46, float(di) / float(maxi(1, diag_n - 1)))
		var wire := add_box(root, "MeshWire_%d" % di, Vector3(0.016, height - 0.16, 0.016), Vector3(dx, height * 0.5, 0.0), post_mat, false)
		wire.rotation_degrees.z = 16.0 if di % 2 == 0 else -16.0
	return root


static func spawn_port_warehouse_shed(
	parent: Node,
	shed_name: String,
	pos: Vector3,
	width: float,
	height: float,
	depth: float,
	wall_tint: Color,
	concrete_mat: Material,
	spinning_fans: Array[Node3D]
) -> Node3D:
	## Authentic PBR Port Warehouse / Heavy Lift Crane Yard Shed:
	## - Concrete034 stepped foundation plinth + CorrugatedSteel009 weathered siding
	## - Pitched corrugated steel roof with exposed steel rafters, gutters & roof exhaust vents
	## - Recessed roll-up cargo bay shutter doors + multi-pane lit dock office window + weathered awning
	## - Exterior steel conduit runs, wall AC unit, rainwater drainpipe & warm caged bulkhead lamps!
	var root := Node3D.new()
	root.name = shed_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	root.add_to_group("d07_port_buildings")
	parent.add_child(root)

	# Clean sunlit modern maritime steel/white-blue-grey harbor office booth (replaces gloomy dark-brown shack!)
	var clean_tint := wall_tint.lerp(Color("#d2e0ec"), 0.55)
	var wall_mat := make_harbor_container_mat(clean_tint, false, false, 0.04)
	var roof_mat := make_harbor_container_mat(Color("#7c93a8"), false, false, 0.05)
	var trim_steel := make_matte_mat(Color("#4f6376"), 0.46, 0.60)
	var hazard_mat := make_harbor_crane_metal_mat(Color("#e2a628"), 0.85, 0.45)

	var front_z := depth * 0.5
	# Concrete foundation plinth & corrugated main walls
	add_box(root, "ConcreteFoundation", Vector3(width + 0.36, 0.52, depth + 0.28), Vector3(0.0, 0.26, 0.0), concrete_mat, true)
	add_box(root, "CorrugatedWalls", Vector3(width, height, depth), Vector3(0.0, 0.52 + height * 0.5, 0.0), wall_mat, true)
	# Heavy vertical steel I-beam corner pilasters & mid-bay columns
	for px: float in [-width * 0.5, -width * 0.18, width * 0.18, width * 0.5]:
		add_box(root, "SteelPilaster_%d" % int(px * 10), Vector3(0.24, height + 0.12, 0.26), Vector3(px, 0.52 + height * 0.5, front_z + 0.04), trim_steel, false)
	# Pitched corrugated steel roof with overhanging front eave, exposed steel rafters & rain gutter!
	var roof_y := 0.52 + height
	var roof := add_box(root, "PitchedRoof", Vector3(width + 0.85, 0.18, depth + 1.25), Vector3(0.0, roof_y + 0.24, 0.18), roof_mat, true)
	roof.rotation_degrees.x = 7.5
	add_box(root, "FrontEaveFascia", Vector3(width + 0.90, 0.26, 0.14), Vector3(0.0, roof_y + 0.05, front_z + 0.76), trim_steel, false)
	add_box(root, "HazardTrimBand", Vector3(width + 0.10, 0.18, 0.08), Vector3(0.0, 0.62, front_z + 0.06), hazard_mat, false)
	var rafter_n := maxi(4, int(floor(width / 2.2)) + 1)
	for ri in range(rafter_n):
		var rx := lerpf(-width * 0.48, width * 0.48, float(ri) / float(rafter_n - 1))
		add_box(root, "RoofRafter_%d" % ri, Vector3(0.12, 0.18, 0.82), Vector3(rx, roof_y - 0.02, front_z + 0.34), trim_steel, false)
	# Roof exhaust turbine vents & galvanized ducting
	for vx: float in [-width * 0.28, width * 0.26]:
		add_cyl(root, "RoofVentBase_%d" % int(vx * 10), 0.34, 0.42, Vector3(vx, roof_y + 0.58, 0.0), Vector3.ZERO, trim_steel, 10, false)
		add_cyl(root, "RoofVentCap_%d" % int(vx * 10), 0.44, 0.24, Vector3(vx, roof_y + 0.88, 0.0), Vector3.ZERO, make_matte_mat(Color("#6b7885"), 0.38, 0.78), 10, false)

	# Recessed roll-up cargo bay shutter door(s) + recessed lit dock office window + weathered awning
	if width >= 11.0:
		spawn_recessed_shutter_bay(root, "CargoBayDoor_W", Vector3(-width * 0.26, 0.52, front_z + 0.02), 3.4, minf(3.05, height - 0.55))
		spawn_recessed_shutter_bay(root, "CargoBayDoor_E", Vector3(width * 0.26, 0.52, front_z + 0.02), 3.4, minf(3.05, height - 0.55))
		spawn_recessed_window(root, "OfficeWin_Mid", Vector3(0.0, 2.35, front_z + 0.02), 2.4, 1.15, "lit_amber", Color("#f2a648"), pos.x * 0.7)
		spawn_facade_awning(root, "OfficeAwning", Vector3(0.0, 3.18, front_z + 0.04), 3.0, 0.78, Color("#243d58"), Color("#e0a224"), true)
	else:
		spawn_recessed_shutter_bay(root, "CargoBayDoor_Main", Vector3(-width * 0.18, 0.52, front_z + 0.02), 3.2, minf(2.95, height - 0.55))
		spawn_recessed_window(root, "OfficeWin_Side", Vector3(width * 0.25, 2.25, front_z + 0.02), 2.1, 1.10, "lit_amber", Color("#f2a648"), pos.x * 0.9)
		spawn_facade_awning(root, "OfficeAwning", Vector3(width * 0.25, 3.05, front_z + 0.04), 2.6, 0.72, Color("#243d58"), Color("#e0a224"), true)

	# Exterior steel conduits, wall junction box, AC unit, drainpipes & warm caged bulkhead lamps
	spawn_wall_ac_unit(root, "ShedACUnit", Vector3(width * 0.36, 1.42, front_z + 0.02), spinning_fans)
	spawn_wall_junction_box(root, "ShedJBox", Vector3(-width * 0.44, 1.65, front_z + 0.02), Color("#ffae52"))
	spawn_drainpipe(root, "ShedDrainL", -width * 0.49, 0.0, roof_y, front_z)
	spawn_drainpipe(root, "ShedDrainR", width * 0.49, 0.0, roof_y, front_z)
	spawn_caged_bulkhead_lamp(root, "BulkheadLampL", Vector3(-width * 0.26, roof_y - 0.28, front_z + 0.04), Color("#ffba62"), true)
	spawn_caged_bulkhead_lamp(root, "BulkheadLampR", Vector3(width * 0.26, roof_y - 0.28, front_z + 0.04), Color("#ffba62"), false)
	return root


static func spawn_harbor_substation_house(
	parent: Node,
	sub_name: String,
	pos: Vector3,
	concrete_mat: Material,
	crane_yellow: Material,
	arc_mats: Array[StandardMaterial3D]
) -> Node3D:
	## Authentic Harbor Power Substation Switchgear House replacing flat striped blocks at X=192 & X=288:
	## Concrete pad, weathered corrugated steel switchgear cabinet, louvered cooling bays,
	## open HV busbar gantry rack with ceramic insulators, conduit risers & caged warning lamp!
	var root := Node3D.new()
	root.name = sub_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	# Clean sunlit coastal light steel-grey switchgear booth (NO muddy dark-brown shacks!)
	var body_mat := make_harbor_container_mat(Color("#b6c8d8"), false, false, 0.05)
	var steel := make_matte_mat(Color("#54687c"), 0.46, 0.64)
	var ceramic := make_matte_mat(Color("#7c6252"), 0.36, 0.16)
	var copper := make_matte_mat(Color("#b87a46"), 0.36, 0.80)
	var warn_red := make_emissive_mat(Color("#ff6256"), Color("#ff3428"), 1.85)
	arc_mats.append(warn_red)

	add_box(root, "SubPad", Vector3(6.4, 0.36, 2.15), Vector3(0.0, 0.18, 0.0), concrete_mat, true)
	add_box(root, "SwitchgearHouse", Vector3(4.0, 2.55, 1.55), Vector3(-0.6, 1.62, -0.05), body_mat, true)
	add_box(root, "SwitchgearRoof", Vector3(4.4, 0.16, 1.90), Vector3(-0.6, 2.98, 0.04), steel, false)
	# Recessed steel louvered vents, sunlit glass inspection window & access panel door
	for vi in range(4):
		add_box(root, "Louver_%d" % vi, Vector3(1.25, 0.08, 0.10), Vector3(-1.68, 1.18 + float(vi) * 0.20, 0.76), steel, false)
	spawn_recessed_window(root, "SubViewWin", Vector3(-1.68, 2.26, 0.76), 1.25, 0.62, "lit_cyan", Color("#80d8ec"), pos.x)
	add_box(root, "AccessDoorFrame", Vector3(1.08, 1.96, 0.12), Vector3(0.45, 1.34, 0.74), steel, false)
	add_box(root, "AccessDoorLeaf", Vector3(0.94, 1.84, 0.08), Vector3(0.45, 1.34, 0.78), make_matte_mat(Color("#889eb2"), 0.48, 0.46), false)
	spawn_caged_bulkhead_lamp(root, "SubWarnLamp", Vector3(0.45, 2.52, 0.76), Color("#ff9848"), true)
	# Open HV transformer coil & steel busbar gantry on east flank of concrete pad
	add_cyl(root, "HVTankA", 0.52, 1.95, Vector3(2.35, 1.40, -0.05), Vector3.ZERO, steel, 12, true)
	add_box(root, "BusbarGantryL", Vector3(0.14, 3.8, 0.14), Vector3(1.75, 2.30, -0.05), crane_yellow, false)
	add_box(root, "BusbarGantryR", Vector3(0.14, 3.8, 0.14), Vector3(3.05, 2.30, -0.05), crane_yellow, false)
	add_box(root, "BusbarCross", Vector3(1.60, 0.16, 0.18), Vector3(2.40, 4.10, -0.05), crane_yellow, false)
	for ix: float in [-1.6, -0.5, 0.6, 2.35]:
		add_cyl(root, "CeramicIns_%d" % int(ix * 10), 0.13, 0.82, Vector3(ix, 3.92, -0.05), Vector3.ZERO, ceramic, 8, false)
		add_cyl(root, "CopperLead_%d" % int(ix * 10), 0.032, 0.45, Vector3(ix, 4.46, -0.05), Vector3.ZERO, copper, 6, false)
	add_box(root, "StatusBeacon", Vector3(0.18, 0.18, 0.18), Vector3(2.40, 4.30, 0.04), warn_red, false)
	return root


static func spawn_marine_generator_skid(parent: Node, gen_name: String, pos: Vector3, concrete_mat: Material) -> Node3D:
	## Berth 05 Station 0: Heavy weathered marine diesel generator skid with dual exhaust stacks,
	## louver grilles, control panel, yellow fuel belly tank & spill-pallet fuel drums!
	var root := Node3D.new()
	root.name = gen_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var gen_body := make_harbor_container_mat(Color("#4c8290"), false, false, 0.08)
	var steel := make_matte_mat(Color("#4a5c6e"), 0.48, 0.64)
	var fuel_yel := make_matte_mat(Color("#d49622"), 0.50, 0.34)
	var drum_red := make_matte_mat(Color("#7c2824"), 0.62, 0.42)
	var led_grn := make_emissive_mat(Color("#6ef2a4"), Color("#3ae07c"), 1.65)

	add_box(root, "GenPad", Vector3(5.8, 0.24, 2.2), Vector3(0.0, 0.12, 0.0), concrete_mat, false)
	add_box(root, "SkidBeamF", Vector3(4.6, 0.26, 0.24), Vector3(-0.35, 0.36, 0.72), steel, false)
	add_box(root, "SkidBeamB", Vector3(4.6, 0.26, 0.24), Vector3(-0.35, 0.36, -0.72), steel, false)
	add_box(root, "BellyFuelTank", Vector3(4.2, 0.44, 1.52), Vector3(-0.35, 0.68, 0.0), fuel_yel, true)
	add_box(root, "GenEnclosure", Vector3(4.1, 1.95, 1.62), Vector3(-0.35, 1.86, 0.0), gen_body, true)
	add_box(root, "GenRoofCap", Vector3(4.3, 0.14, 1.76), Vector3(-0.35, 2.90, 0.0), steel, false)
	# Recessed intake louvers & hinged inspection doors
	for li in range(5):
		add_box(root, "GenLouver_%d" % li, Vector3(1.35, 0.07, 0.08), Vector3(-1.35, 1.40 + float(li) * 0.20, 0.84), steel, false)
	add_box(root, "ControlCabinet", Vector3(0.95, 1.25, 0.14), Vector3(0.92, 1.85, 0.84), steel, false)
	add_box(root, "ControlLED", Vector3(0.14, 0.08, 0.04), Vector3(1.12, 2.25, 0.92), led_grn, false)
	# Dual vertical muffled exhaust pipes rising above generator
	for ex_x: float in [-1.55, -1.05]:
		add_cyl(root, "ExhaustPipe_%d" % int(ex_x * 100), 0.075, 1.55, Vector3(ex_x, 3.65, -0.25), Vector3.ZERO, steel, 8, false)
		add_cyl(root, "ExhaustMuffler_%d" % int(ex_x * 100), 0.15, 0.62, Vector3(ex_x, 3.42, -0.25), Vector3.ZERO, make_matte_mat(Color("#483830"), 0.72, 0.56), 8, false)
	# Yellow spill containment pallet + 2 weathered fuel drums on right side
	add_box(root, "SpillPallet", Vector3(1.35, 0.18, 1.28), Vector3(2.45, 0.32, 0.15), fuel_yel, false)
	add_cyl(root, "FuelDrumA", 0.28, 0.88, Vector3(2.15, 0.85, 0.22), Vector3.ZERO, drum_red, 10, true)
	add_cyl(root, "FuelDrumB", 0.28, 0.88, Vector3(2.76, 0.85, 0.08), Vector3.ZERO, steel, 10, true)
	return root


static func spawn_dockside_cargo_staging(parent: Node, stage_name: String, pos: Vector3) -> Node3D:
	## Berth 05 Station 1: Stacked timber pallets, strapped cargo crates under weathered canvas tarp,
	## giant wooden steel-cable reel & heavy chain-link security fence bay!
	var root := Node3D.new()
	root.name = stage_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var wood := PixelArtFactory.get_crate_material()
	var tarp_mat := make_matte_mat(Color("#38564c"), 0.86, 0.04)
	var strap_mat := make_matte_mat(Color("#d49622"), 0.65, 0.15)
	var crate_navy := make_matte_mat(Color("#293d4e"), 0.66, 0.32)

	spawn_chainlink_fence_section(root, "StagingFence", Vector3(0.0, 0.0, -0.82), 6.2, 2.55)
	# Stacked wooden pallets + strapped crates under draped weathered canvas tarp
	for pi in range(3):
		add_box(root, "TimberPallet_%d" % pi, Vector3(1.45, 0.13, 1.05), Vector3(-2.15, 0.065 + float(pi) * 0.135, 0.15), wood, false)
	add_box(root, "StrappedCrateA", Vector3(1.32, 0.92, 0.96), Vector3(-2.15, 0.88, 0.15), wood, true)
	add_box(root, "CrateStrap1", Vector3(0.07, 0.95, 1.00), Vector3(-2.45, 0.88, 0.15), strap_mat, false)
	add_box(root, "CrateStrap2", Vector3(0.07, 0.95, 1.00), Vector3(-1.85, 0.88, 0.15), strap_mat, false)
	# Tarped cargo stack in center
	add_box(root, "TarpPalletBase", Vector3(2.25, 0.14, 1.25), Vector3(-0.15, 0.07, 0.10), wood, false)
	add_box(root, "TarpedCargoCore", Vector3(2.05, 1.42, 1.12), Vector3(-0.15, 0.85, 0.10), tarp_mat, true)
	var tarp_top := add_box(root, "TarpRidge", Vector3(2.14, 0.24, 1.18), Vector3(-0.15, 1.56, 0.10), tarp_mat, false)
	tarp_top.rotation_degrees.z = -3.0
	add_box(root, "SideCargoCrate", Vector3(0.88, 0.72, 0.78), Vector3(1.42, 0.36, 0.26), crate_navy, false)
	# Giant wooden steel-cable reel on right flank
	spawn_dock_cable_reel(root, "GiantCableReel", Vector3(2.55, 0.0, 0.12), 0.74, 12.0)
	return root


static func spawn_pierhead_customs_checkpoint(parent: Node, cp_name: String, pos: Vector3, concrete_mat: Material) -> Node3D:
	## Berth 05 Station 3: Compact corrugated-steel harbor customs security booth with caged bulkhead lamp,
	## yellow-black checkpoint bollards, spill-pallet fuel drums, cable reel & lifebuoy station!
	var root := Node3D.new()
	root.name = cp_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	# Clean sunlit white-blue-grey modern maritime customs guard booth with wide glass windows!
	var booth_mat := make_harbor_container_mat(Color("#d2e0ec"), false, false, 0.03)
	var steel := make_matte_mat(Color("#5c748a"), 0.44, 0.58)
	var yel := make_matte_mat(Color("#e6a828"), 0.46, 0.24)
	var drum_teal := make_matte_mat(Color("#2a6a76"), 0.56, 0.36)
	var orange_buoy := make_matte_mat(Color("#e85824"), 0.44, 0.08)

	add_box(root, "BoothPad", Vector3(3.3, 0.20, 1.9), Vector3(-0.9, 0.10, -0.05), concrete_mat, false)
	add_box(root, "BoothWalls", Vector3(2.65, 2.35, 1.55), Vector3(-0.9, 1.37, -0.05), booth_mat, true)
	var broof := add_box(root, "BoothRoof", Vector3(3.25, 0.14, 2.15), Vector3(-0.9, 2.64, 0.15), steel, false)
	broof.rotation_degrees.x = 7.0
	spawn_recessed_window(root, "BoothWindow", Vector3(-0.9, 1.66, 0.74), 2.10, 1.02, "lit_cyan", Color("#8adcf0"), pos.x)
	spawn_caged_bulkhead_lamp(root, "BoothLamp", Vector3(-0.9, 2.34, 0.76), Color("#ffbc62"), true)
	# Yellow-black customs checkpoint bollards
	for bi in range(3):
		var bx := 1.15 + float(bi) * 0.68
		add_cyl(root, "CheckpointBollard_%d" % bi, 0.10, 0.96, Vector3(bx, 0.48, 0.58), Vector3.ZERO, yel, 8, false)
		add_cyl(root, "BollardBand_%d" % bi, 0.106, 0.16, Vector3(bx, 0.76, 0.58), Vector3.ZERO, steel, 8, false)
	# Spill pallet with fuel drums + coiled hose + lifebuoy safety post
	add_box(root, "HazSpillPallet", Vector3(1.38, 0.16, 1.15), Vector3(1.85, 0.08, -0.25), yel, false)
	add_cyl(root, "HazDrumA", 0.27, 0.88, Vector3(1.55, 0.60, -0.22), Vector3.ZERO, drum_teal, 10, false)
	add_cyl(root, "HazDrumB", 0.27, 0.88, Vector3(2.14, 0.60, -0.28), Vector3.ZERO, make_matte_mat(Color("#8c3026"), 0.62, 0.42), 10, false)
	add_cyl(root, "LifePost", 0.045, 1.45, Vector3(-2.65, 0.72, 0.42), Vector3.ZERO, steel, 8, false)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.18
	torus.outer_radius = 0.30
	torus.rings = 14
	torus.ring_segments = 8
	var buoy := MeshInstance3D.new()
	buoy.name = "CheckpointLifeBuoy"
	buoy.mesh = torus
	buoy.material_override = orange_buoy
	buoy.position = Vector3(-2.65, 1.12, 0.50)
	buoy.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	buoy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(buoy)
	return root


static func spawn_harbor_pickup_truck(parent: Node, truck_name: String, pos: Vector3, facing_dir: float, paint_col: Color) -> Node3D:
	## Real .glb Harbor Utility Pickup Truck (assets/models/harbor/vehicles/truck.glb) with metallic paint shader!
	var yaw := 90.0 if facing_dir >= 0.0 else -90.0
	var v := spawn_glb_vehicle(parent, truck_name, "truck.glb", 4.95, paint_col, pos, yaw, 0.02, true)
	v.add_to_group("d07_vehicles")
	v.add_to_group("d07_decorative_props")
	return v


# ==============================================================================
# PART 8: BUSTLING DOCKSIDE OPERATIONS PROPS, WINDSOCKS, BOARDS & PERCHED GULLS
# ==============================================================================

static func spawn_wrapped_cargo_pallet_stack(parent: Node, node_name: String, pos: Vector3, yaw_deg: float = 0.0, tarp_col: Color = Color("#345468")) -> Node3D:
	## Stacked timber cargo pallets wrapped in weathered tarp & yellow tension straps!
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var wood := PixelArtFactory.get_crate_material()
	var tarp := make_matte_mat(tarp_col, 0.84, 0.04)
	var strap := make_matte_mat(Color("#e2a622"), 0.56, 0.14)
	var box_tan := make_matte_mat(Color("#8c6d48"), 0.86, 0.04)

	# Double-stacked timber pallet base with forklift slot cutouts
	for pi in range(2):
		add_box(root, "Pallet_%d" % pi, Vector3(1.42, 0.12, 1.04), Vector3(0.0, 0.06 + float(pi) * 0.125, 0.0), wood, false)
	# Tarped main cargo stack + angled folded tarp corners + yellow ratchet straps
	add_box(root, "WrappedBody", Vector3(1.28, 0.96, 0.92), Vector3(0.0, 0.72, 0.0), tarp, true)
	var top_fold := add_box(root, "TarpTopFold", Vector3(1.34, 0.14, 0.96), Vector3(0.0, 1.24, 0.0), tarp, false)
	top_fold.rotation_degrees.z = 2.5
	for sx: float in [-0.38, 0.38]:
		add_box(root, "RatchetStrap_%d" % int(sx * 100), Vector3(0.065, 1.02, 0.96), Vector3(sx, 0.74, 0.0), strap, false)
	# Secondary strapped carton next to pallet
	add_box(root, "SideBox", Vector3(0.62, 0.52, 0.58), Vector3(0.98, 0.26, 0.12), box_tan, false)
	return root


static func spawn_maritime_fish_crates_and_nets(parent: Node, node_name: String, pos: Vector3, yaw_deg: float = 0.0) -> Node3D:
	## Blue & orange slatted maritime/fish supply crates with draped coiled green fishing nets & orange floats!
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var blue_crate := make_matte_mat(Color("#1f648e"), 0.58, 0.08)
	var org_crate := make_matte_mat(Color("#d45c22"), 0.56, 0.08)
	var rim_white := make_matte_mat(Color("#dce2e6"), 0.62, 0.05)
	var net_green := make_matte_mat(Color("#254a36"), 0.92, 0.02)
	var buoy_org := make_matte_mat(Color("#f05a24"), 0.44, 0.08)

	# Stack of 3 blue/orange maritime supply crates
	add_box(root, "FishCrateA", Vector3(0.84, 0.34, 0.54), Vector3(-0.34, 0.17, 0.04), blue_crate, false)
	add_box(root, "FishCrateARim", Vector3(0.88, 0.06, 0.58), Vector3(-0.34, 0.34, 0.04), rim_white, false)
	var cb := add_box(root, "FishCrateB", Vector3(0.82, 0.34, 0.52), Vector3(-0.32, 0.53, 0.02), org_crate, false)
	cb.rotation_degrees.y = 7.0
	add_box(root, "FishCrateC", Vector3(0.82, 0.34, 0.52), Vector3(0.54, 0.17, -0.06), org_crate, false)
	add_box(root, "FishCrateD", Vector3(0.78, 0.32, 0.50), Vector3(0.56, 0.50, -0.04), blue_crate, false)

	# Coiled weathered green fishing net bundle & spherical orange trawl floats!
	for ni in range(3):
		var nc := add_cyl(root, "NetCoil_%d" % ni, 0.34 - float(ni) * 0.05, 0.12, Vector3(0.14, 0.08 + float(ni) * 0.10, 0.48), Vector3(float(ni) * 4.0, float(ni) * 28.0, 0.0), net_green, 10, false)
		nc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sp := SphereMesh.new()
	sp.radius = 0.12
	sp.height = 0.24
	for fi in range(3):
		var fl := MeshInstance3D.new()
		fl.name = "NetFloat_%d" % fi
		fl.mesh = sp
		fl.material_override = buoy_org
		fl.position = Vector3(-0.12 + float(fi) * 0.24, 0.26 + float(fi % 2) * 0.08, 0.52)
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(fl)
	return root


static func spawn_traffic_cones_and_barricade(parent: Node, node_name: String, pos: Vector3, with_barricade: bool = true, yaw_deg: float = 0.0) -> Node3D:
	## Low-profile striped orange-white traffic cones & folding hazard A-frame barricade (max Y <= 0.74m — ZERO occlusion!).
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var cone_org := make_matte_mat(Color("#f0581e"), 0.44, 0.06)
	var stripe_wht := make_emissive_mat(Color("#f5f7fa"), Color("#e8f0f8"), 0.18)
	var base_blk := make_matte_mat(Color("#181b1f"), 0.86, 0.08)
	var steel := make_matte_mat(Color("#36404a"), 0.52, 0.65)

	var cone_offs := [Vector3(-0.92, 0.0, 0.10), Vector3(0.95, 0.0, -0.06)] if with_barricade else [Vector3(-0.48, 0.0, 0.08), Vector3(0.45, 0.0, -0.08), Vector3(0.05, 0.0, 0.22)]
	for ci in range(cone_offs.size()):
		var cp: Vector3 = cone_offs[ci]
		add_box(root, "ConeBase_%d" % ci, Vector3(0.32, 0.04, 0.32), cp + Vector3(0.0, 0.02, 0.0), base_blk, false)
		var cm := CylinderMesh.new()
		cm.top_radius = 0.032
		cm.bottom_radius = 0.13
		cm.height = 0.56
		cm.radial_segments = 10
		var cmi := MeshInstance3D.new()
		cmi.name = "ConeBody_%d" % ci
		cmi.mesh = cm
		cmi.material_override = cone_org
		cmi.position = cp + Vector3(0.0, 0.31, 0.0)
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(cmi)
		var sm := CylinderMesh.new()
		sm.top_radius = 0.068
		sm.bottom_radius = 0.092
		sm.height = 0.13
		sm.radial_segments = 10
		var smi := MeshInstance3D.new()
		smi.name = "ConeCollar_%d" % ci
		smi.mesh = sm
		smi.material_override = stripe_wht
		smi.position = cp + Vector3(0.0, 0.38, 0.0)
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(smi)

	if with_barricade:
		# Folding orange/white striped steel A-frame barricade (height = 0.72m)
		for lx: float in [-0.56, 0.56]:
			var leg_a := add_box(root, "BarLegA_%d" % int(lx * 100), Vector3(0.045, 0.76, 0.045), Vector3(lx, 0.36, 0.14), steel, false)
			leg_a.rotation_degrees.x = -18.0
			var leg_b := add_box(root, "BarLegB_%d" % int(lx * 100), Vector3(0.045, 0.76, 0.045), Vector3(lx, 0.36, -0.14), steel, false)
			leg_b.rotation_degrees.x = 18.0
		add_box(root, "BarBoardTop", Vector3(1.32, 0.18, 0.04), Vector3(0.0, 0.58, 0.06), cone_org, false)
		for si in range(3):
			add_box(root, "BarStripe_%d" % si, Vector3(0.18, 0.19, 0.048), Vector3(-0.38 + float(si) * 0.38, 0.58, 0.06), stripe_wht, false)
		add_box(root, "BarBoardLow", Vector3(1.26, 0.12, 0.04), Vector3(0.0, 0.30, 0.12), stripe_wht, false)
	return root


static func spawn_wheeled_tool_cart(parent: Node, node_name: String, pos: Vector3, yaw_deg: float = 0.0) -> Node3D:
	## Wheeled yellow industrial harbor mechanic tool cart with recessed drawers, handle & top toolbox!
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var yel := make_matte_mat(Color("#e6a622"), 0.42, 0.45)
	var red_box := make_matte_mat(Color("#b82d26"), 0.46, 0.38)
	var dark := make_matte_mat(Color("#1d232a"), 0.65, 0.60)
	var chrome := make_matte_mat(Color("#bcc6d0"), 0.24, 0.88)

	add_box(root, "CartCabinet", Vector3(0.96, 0.76, 0.54), Vector3(0.0, 0.52, 0.0), yel, true)
	for di in range(4):
		var dy := 0.26 + float(di) * 0.165
		add_box(root, "DrawerFace_%d" % di, Vector3(0.86, 0.13, 0.03), Vector3(0.0, dy, 0.275), yel, false)
		add_box(root, "DrawerPull_%d" % di, Vector3(0.68, 0.028, 0.045), Vector3(0.0, dy + 0.03, 0.29), chrome, false)
	# Chrome push handle & rubber top mat + red portable toolbox
	add_cyl(root, "PushHandle", 0.022, 0.48, Vector3(0.56, 0.86, 0.0), Vector3(90.0, 0.0, 0.0), chrome, 8, false)
	add_box(root, "TopMat", Vector3(0.92, 0.03, 0.50), Vector3(0.0, 0.915, 0.0), dark, false)
	add_box(root, "TopToolbox", Vector3(0.46, 0.22, 0.24), Vector3(-0.18, 1.04, -0.04), red_box, false)
	add_box(root, "TopToolboxHandle", Vector3(0.18, 0.04, 0.03), Vector3(-0.18, 1.17, -0.04), chrome, false)
	for cx: float in [-0.36, 0.36]:
		for cz: float in [-0.20, 0.20]:
			add_cyl(root, "Caster_%d_%d" % [int(cx * 100), int(cz * 100)], 0.07, 0.05, Vector3(cx, 0.07, cz), Vector3(90.0, 0.0, 0.0), dark, 8, false)
	return root


static func spawn_welding_gas_cylinder_cage(parent: Node, node_name: String, pos: Vector3, yaw_deg: float = 0.0) -> Node3D:
	## Yellow steel safety cage holding pressurized oxygen (green), acetylene (maroon) & nitrogen (blue) welding cylinders!
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var cage_yel := make_matte_mat(Color("#dca020"), 0.52, 0.56)
	var steel := make_matte_mat(Color("#2a323a"), 0.58, 0.72)
	var brass := make_matte_mat(Color("#c49d3c"), 0.32, 0.84)
	var tank_cols := [Color("#246840"), Color("#7c2426"), Color("#24527a"), Color("#246840")]

	add_box(root, "CageFloor", Vector3(1.18, 0.08, 0.86), Vector3(0.0, 0.04, 0.0), steel, false)
	for cx: float in [-0.56, 0.56]:
		for cz: float in [-0.40, 0.40]:
			add_box(root, "CagePost_%d_%d" % [int(cx * 100), int(cz * 100)], Vector3(0.05, 1.56, 0.05), Vector3(cx, 0.82, cz), cage_yel, false)
	for hy: float in [0.58, 1.12, 1.58]:
		add_box(root, "CageRailF_%d" % int(hy * 100), Vector3(1.16, 0.045, 0.045), Vector3(0.0, hy, 0.40), cage_yel, false)
		add_box(root, "CageRailB_%d" % int(hy * 100), Vector3(1.16, 0.045, 0.045), Vector3(0.0, hy, -0.40), cage_yel, false)
		add_box(root, "CageRailL_%d" % int(hy * 100), Vector3(0.045, 0.045, 0.82), Vector3(-0.56, hy, 0.0), cage_yel, false)
		add_box(root, "CageRailR_%d" % int(hy * 100), Vector3(0.045, 0.045, 0.82), Vector3(0.56, hy, 0.0), cage_yel, false)
	for ti in range(4):
		var tx := -0.34 + float(ti % 2) * 0.42 + (0.14 if ti >= 2 else 0.0)
		var tz := -0.16 if ti < 2 else 0.16
		var th := 1.24 + float(ti % 2) * 0.14
		var tmat := make_matte_mat(tank_cols[ti] as Color, 0.44, 0.48)
		add_cyl(root, "GasTank_%d" % ti, 0.115, th, Vector3(tx, 0.08 + th * 0.5, tz), Vector3.ZERO, tmat, 10, true)
		add_cyl(root, "GasValve_%d" % ti, 0.045, 0.14, Vector3(tx, 0.08 + th + 0.07, tz), Vector3.ZERO, brass, 8, false)
	return root


static func spawn_port_vessel_schedule_board(parent: Node, node_name: String, pos: Vector3, title_line: String = "PORT SECTOR 07 // VESSEL SCHEDULE") -> Node3D:
	## Glowing Digital Port Vessel Departure/Arrival Board mounted on heavy steel I-posts with rain hood!
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var frame_mat := make_matte_mat(Color("#1d2630"), 0.52, 0.74)
	var hazard_mat := make_matte_mat(Color("#e0a224"), 0.48, 0.30)
	var amber_led := make_emissive_mat(Color("#ffcf6e"), Color("#ff9c2a"), 1.85)
	var cyan_led := make_emissive_mat(Color("#70f0ff"), Color("#28d2f0"), 1.65)
	var green_led := make_emissive_mat(Color("#60f49c"), Color("#28dc72"), 1.65)
	var screen_bg := make_matte_mat(Color("#09111a"), 0.16, 0.30)

	# Heavy steel twin support posts + angled steel rain visor hood
	for px: float in [-1.22, 1.22]:
		add_box(root, "BoardFoot_%d" % int(px * 100), Vector3(0.32, 0.10, 0.32), Vector3(px, 0.05, 0.0), hazard_mat, false)
		add_box(root, "BoardPost_%d" % int(px * 100), Vector3(0.14, 2.72, 0.14), Vector3(px, 1.36, 0.0), frame_mat, true)
	add_box(root, "BoardHousing", Vector3(2.86, 1.56, 0.24), Vector3(0.0, 2.12, 0.0), frame_mat, true)
	var hood := add_box(root, "BoardRainHood", Vector3(2.96, 0.08, 0.56), Vector3(0.0, 2.94, 0.16), frame_mat, false)
	hood.rotation_degrees.x = 12.0
	add_box(root, "BoardScreen", Vector3(2.62, 1.32, 0.04), Vector3(0.0, 2.12, 0.115), screen_bg, false)

	# Crisp pixel-art header sign + glowing LED vessel manifest status bars!
	var hdr_w := maxi(160, title_line.length() * 6 + 22)
	var hdr_mat := PixelArtFactory.create_weathered_sign_material(title_line, Color("#ffbe4c"), Color("#0a131d"), hdr_w, 28, 1.15)
	var hdr_mi := MeshInstance3D.new()
	hdr_mi.name = "BoardHeaderQuad"
	var qm := QuadMesh.new()
	qm.size = Vector2(2.48, 0.28)
	hdr_mi.mesh = qm
	hdr_mi.material_override = hdr_mat
	hdr_mi.position = Vector3(0.0, 2.60, 0.142)
	hdr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(hdr_mi)

	var row_labels := [
		["B01 MV IRON HORIZON MOORED", Color("#5ef2a0")],
		["B03 TITAN FREIGHT LOADING", Color("#ffbe4c")],
		["CH2 AURELIA DAWN INBOUND", Color("#64e4ff")],
		["B05 SPIRE LIFT A3 STANDBY", Color("#ff7654")],
	]
	for ri in range(row_labels.size()):
		var rl: Array = row_labels[ri]
		var rtxt := str(rl[0])
		var rw := maxi(180, rtxt.length() * 6 + 22)
		var rmat := PixelArtFactory.create_weathered_sign_material(rtxt, rl[1] as Color, Color("#0a121b"), rw, 24, 1.10)
		var rmi := MeshInstance3D.new()
		rmi.name = "BoardRow_%d" % ri
		var rqm := QuadMesh.new()
		rqm.size = Vector2(2.46, 0.20)
		rmi.mesh = rqm
		rmi.material_override = rmat
		rmi.position = Vector3(0.0, 2.30 - float(ri) * 0.24, 0.142)
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rmi.add_to_group("d07_schedule_board_rows")
		root.add_child(rmi)

	add_box(root, "BoardBeaconL", Vector3(0.14, 0.14, 0.14), Vector3(-1.28, 2.98, 0.04), amber_led, false)
	add_box(root, "BoardBeaconR", Vector3(0.14, 0.14, 0.14), Vector3(1.28, 2.98, 0.04), cyan_led if int(pos.x) % 2 == 0 else green_led, false)
	return root


static func spawn_halogen_work_light_tripod(parent: Node, node_name: String, pos: Vector3, yaw_deg: float = 0.0, with_omni: bool = false) -> Node3D:
	## Portable yellow industrial tripod with twin glowing warm-white halogen work floodlamps!
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var yel := make_matte_mat(Color("#e8a822"), 0.46, 0.42)
	var steel := make_matte_mat(Color("#242c34"), 0.56, 0.72)
	var lamp_glow := make_emissive_mat(Color("#fff8e0"), Color("#ffdf9c"), 2.65)

	# 3 splayed tripod legs + telescoping yellow mast
	for li in range(3):
		var ang := deg_to_rad(float(li) * 120.0 + 30.0)
		var leg := add_cyl(root, "TripodLeg_%d" % li, 0.022, 0.92, Vector3(cos(ang) * 0.28, 0.38, sin(ang) * 0.28), Vector3(sin(ang) * 28.0, 0.0, -cos(ang) * 28.0), steel, 6, false)
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_cyl(root, "TripodMast", 0.026, 2.05, Vector3(0.0, 1.15, 0.0), Vector3.ZERO, yel, 8, false)
	add_box(root, "LampCrossbar", Vector3(0.68, 0.055, 0.055), Vector3(0.0, 2.18, 0.0), yel, false)
	for hx: float in [-0.24, 0.24]:
		add_box(root, "LampHead_%d" % int(hx * 100), Vector3(0.24, 0.18, 0.14), Vector3(hx, 2.30, 0.0), yel, false)
		add_box(root, "LampFace_%d" % int(hx * 100), Vector3(0.20, 0.14, 0.04), Vector3(hx, 2.30, 0.072), lamp_glow, false)
	if with_omni:
		var ol := OmniLight3D.new()
		ol.light_color = Color("#ffdc9c")
		ol.light_energy = 1.10
		ol.omni_range = 7.5
		ol.light_volumetric_fog_energy = 0.05
		ol.shadow_enabled = false
		ol.position = Vector3(0.0, 2.25, 0.45)
		root.add_child(ol)
	return root


static func spawn_stacked_pier_fenders(parent: Node, node_name: String, pos: Vector3, yaw_deg: float = 0.0) -> Node3D:
	## Low-profile stacked heavy black rubber marine pier fenders on timber cribbing (max Y <= 0.68m!).
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var rubber := make_matte_mat(Color("#15191e"), 0.86, 0.08)
	var wood := PixelArtFactory.get_crate_material()
	var chain := make_matte_mat(Color("#54606c"), 0.50, 0.78)

	add_box(root, "FenderCribbingA", Vector3(1.55, 0.10, 0.16), Vector3(0.0, 0.05, -0.26), wood, false)
	add_box(root, "FenderCribbingB", Vector3(1.55, 0.10, 0.16), Vector3(0.0, 0.05, 0.26), wood, false)
	add_cyl(root, "FenderCylA", 0.22, 1.48, Vector3(0.0, 0.28, -0.22), Vector3(0.0, 0.0, 90.0), rubber, 10, false)
	add_cyl(root, "FenderCylB", 0.22, 1.48, Vector3(0.0, 0.28, 0.24), Vector3(0.0, 0.0, 90.0), rubber, 10, false)
	add_cyl(root, "FenderCylTop", 0.21, 1.44, Vector3(0.02, 0.56, 0.0), Vector3(0.0, 4.0, 90.0), rubber, 10, false)
	add_box(root, "FenderStrap", Vector3(0.07, 0.52, 0.78), Vector3(0.0, 0.38, 0.0), chain, false)
	return root


static func _build_subdivided_cloth_strip(length_x: float, height_y: float, is_cone: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs_x := 10
	if is_cone:
		var segs_r := 8
		for ix in range(segs_x):
			var u0 := float(ix) / float(segs_x)
			var u1 := float(ix + 1) / float(segs_x)
			var x0 := u0 * length_x
			var x1 := u1 * length_x
			var r0 := lerpf(height_y * 0.5, height_y * 0.20, u0)
			var r1 := lerpf(height_y * 0.5, height_y * 0.20, u1)
			for ir in range(segs_r):
				var v0 := float(ir) / float(segs_r)
				var v1 := float(ir + 1) / float(segs_r)
				var a0 := v0 * TAU
				var a1 := v1 * TAU
				var p00 := Vector3(x0, cos(a0) * r0, sin(a0) * r0)
				var p10 := Vector3(x1, cos(a0) * r1, sin(a0) * r1)
				var p11 := Vector3(x1, cos(a1) * r1, sin(a1) * r1)
				var p01 := Vector3(x0, cos(a1) * r0, sin(a1) * r0)
				st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
				st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
				st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
				st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
				st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
				st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
	else:
		var segs_y := 2
		for ix in range(segs_x):
			var u0 := float(ix) / float(segs_x)
			var u1 := float(ix + 1) / float(segs_x)
			var x0 := u0 * length_x
			var x1 := u1 * length_x
			for iy in range(segs_y):
				var v0 := float(iy) / float(segs_y)
				var v1 := float(iy + 1) / float(segs_y)
				var y0 := (v0 - 0.5) * height_y
				var y1 := (v1 - 0.5) * height_y
				var p00 := Vector3(x0, y0, 0.0)
				var p10 := Vector3(x1, y0, 0.0)
				var p11 := Vector3(x1, y1, 0.0)
				var p01 := Vector3(x0, y1, 0.0)
				st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
				st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
				st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
				st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
				st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
				st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
	st.generate_normals()
	return st.commit()


static func spawn_fluttering_windsock_or_flag(
	parent: Node,
	node_name: String,
	pos: Vector3,
	is_windsock: bool = true,
	flag_col: Color = Color("#e85020"),
	pole_h: float = 4.4,
	phase_off: float = 0.0
) -> Node3D:
	## Animated sea-breeze fluttering harbor windsock or weathered maritime warning flag!
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.add_to_group("d07_wind_flags")
	root.add_to_group("d07_decorative_props")
	parent.add_child(root)

	var pole_mat := make_matte_mat(Color("#54626e"), 0.44, 0.78)
	add_cyl(root, "FlagPole", 0.042, pole_h, Vector3(0.0, pole_h * 0.5, 0.0), Vector3.ZERO, pole_mat, 8, false)
	add_box(root, "PoleBase", Vector3(0.26, 0.08, 0.26), Vector3(0.0, 0.04, 0.0), pole_mat, false)

	var cloth_mat := ShaderMaterial.new()
	cloth_mat.shader = HARBOR_WIND_CLOTH_SHADER
	cloth_mat.set_shader_parameter("color_a", flag_col)
	cloth_mat.set_shader_parameter("color_b", Color("#f2f0ea"))
	cloth_mat.set_shader_parameter("stripe_count", 5.0 if is_windsock else 0.0)
	cloth_mat.set_shader_parameter("wind_speed", 4.6 if is_windsock else 5.2)
	cloth_mat.set_shader_parameter("wind_amp", 0.16 if is_windsock else 0.18)
	cloth_mat.set_shader_parameter("phase_offset", phase_off)

	var cloth_mi := MeshInstance3D.new()
	cloth_mi.name = "WindsockCloth" if is_windsock else "MaritimeFlagCloth"
	cloth_mi.mesh = _build_subdivided_cloth_strip(1.75 if is_windsock else 1.55, 0.56 if is_windsock else 0.86, is_windsock)
	cloth_mi.material_override = cloth_mat
	cloth_mi.position = Vector3(0.06, pole_h - (0.30 if is_windsock else 0.48), 0.0)
	cloth_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cloth_mi)
	return root


static func spawn_perched_3d_seagull(
	parent: Node,
	node_name: String,
	pos: Vector3,
	yaw_deg: float,
	perched_handles: Array[Dictionary],
	phase_off: float = 0.0
) -> Node3D:
	## Sculpted animated perched harbor seagull resting on bollards, container corners & crane railings!
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	root.add_to_group("d07_perched_seagulls")
	root.add_to_group("d07_harbor_wildlife")
	parent.add_child(root)

	var white := make_emissive_mat(Color("#f7f4ee"), Color("#ffe6c8"), 0.20)
	var wing_g := make_matte_mat(Color("#9aa6b4"), 0.72, 0.08)
	var tip_d := make_matte_mat(Color("#252d36"), 0.74, 0.08)
	var beak_o := make_matte_mat(Color("#ee8a22"), 0.45, 0.06)

	var body_piv := Node3D.new()
	body_piv.name = "BodyPivot"
	root.add_child(body_piv)

	# Slender yellow-orange legs standing cleanly on perch
	add_cyl(body_piv, "LegL", 0.012, 0.14, Vector3(0.0, 0.07, -0.042), Vector3.ZERO, beak_o, 6, false)
	add_cyl(body_piv, "LegR", 0.012, 0.14, Vector3(0.0, 0.07, 0.042), Vector3.ZERO, beak_o, 6, false)
	# Plump white body & tucked grey wings with dark tips
	var b := add_box(body_piv, "GullBody", Vector3(0.32, 0.15, 0.15), Vector3(0.0, 0.21, 0.0), white, false)
	b.rotation_degrees.z = 8.0
	var wl := add_box(body_piv, "TuckedWingL", Vector3(0.28, 0.11, 0.04), Vector3(-0.04, 0.22, -0.085), wing_g, false)
	wl.rotation_degrees.z = -10.0
	var wr := add_box(body_piv, "TuckedWingR", Vector3(0.28, 0.11, 0.04), Vector3(-0.04, 0.22, 0.085), wing_g, false)
	wr.rotation_degrees.z = -10.0
	add_box(body_piv, "TailTip", Vector3(0.14, 0.04, 0.09), Vector3(-0.21, 0.18, 0.0), tip_d, false)

	var head_piv := Node3D.new()
	head_piv.name = "HeadPivot"
	head_piv.position = Vector3(0.14, 0.30, 0.0)
	body_piv.add_child(head_piv)
	add_box(head_piv, "GullHead", Vector3(0.13, 0.12, 0.11), Vector3(0.02, 0.04, 0.0), white, false)
	add_box(head_piv, "GullBeak", Vector3(0.11, 0.038, 0.036), Vector3(0.12, 0.03, 0.0), beak_o, false)

	perched_handles.append({
		"body": body_piv,
		"head": head_piv,
		"phase": phase_off,
	})
	return root


static func spawn_sunlit_sea_mist_motes(parent: Node, node_name: String, pos: Vector3, span_x: float) -> GPUParticles3D:
	## Subtle golden sunlit sea-mist motes drifting lazily through the coastal morning breeze!
	var motes := GPUParticles3D.new()
	motes.name = node_name
	motes.position = pos
	motes.amount = 28
	motes.lifetime = 5.5
	motes.preprocess = 2.0
	motes.visibility_aabb = AABB(Vector3(-span_x * 0.5, -2.0, -3.5), Vector3(span_x, 8.0, 7.0))

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(span_x * 0.5, 2.2, 2.0)
	pm.direction = Vector3(0.85, 0.22, 0.08)
	pm.spread = 28.0
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.65
	pm.gravity = Vector3(0.0, 0.04, 0.0)
	pm.scale_min = 0.04
	pm.scale_max = 0.11
	var grad := Gradient.new()
	grad.add_point(0.0, Color(1.0, 0.86, 0.64, 0.0))
	grad.add_point(0.28, Color(1.0, 0.86, 0.64, 0.34))
	grad.add_point(0.75, Color(1.0, 0.80, 0.56, 0.26))
	grad.add_point(1.0, Color(1.0, 0.76, 0.50, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	motes.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.14, 0.14)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 0.90, 0.72, 0.55)
	qm.material = mat
	motes.draw_pass_1 = qm
	motes.emitting = (DisplayServer.get_name() != "headless")
	parent.add_child(motes)
	return motes

