extends Node

## Studio-Grade Mobile Runtime Profile for SECTOR ZERO (Android / iOS & --simulate-mobile-profile).
##
## Guarantees 100% Desktop PC parity: when `is_mobile_active == false`, `_ready()` exits immediately
## with ZERO viewport, shader, lighting, shadow, environment, or UI mutations.
##
## When `is_mobile_active == true` (targeting Galaxy A54 Mali-G68 at 45-60 FPS):
## - Reconstructs PC visual atmosphere using fast mobile-native equivalents (exponential fog +
##   aerial perspective, warm bounce ambient, fast glow levels 2-4, box-projected UPDATE_ONCE
##   ReflectionProbes + wet-asphalt Fresnel sheen, and grass/wheat root-base fake contact AO).
## - Batches static world MeshInstance3D nodes by shared material & 40m spatial X-chunks into
##   combined ArrayMesh batches (MobileStaticBatcher) for massive draw-call reduction with zero visual change.
## - Keeps crisp single-cascade orthogonal DirectionalLight3D shadows (1024px, 55m) while disabling
##   positional shadow atlas (0px) and shadow_enabled on OmniLight3D/SpotLight3D.
## - Uses incremental sky radiance baking (`PROCESS_MODE_INCREMENTAL`, `RADIANCE_SIZE_64`) to eliminate
##   per-frame 6-face cubemap + 8-mip GGX convolution stalls on Mali-G68 with zero visual loss.
## - Runs a 10 Hz camera-distance off-screen culler keeping ALL visible lights within <= 48m X lit
##   (zero light cap, zero dark zones) and ALL farm foliage chunks within >= 56m X visible, while
##   culling far off-screen lights, stationary particles, ambient citizens/creatures, and farm chunks.
## - Caps 3D render height to ~720p equivalent (`clampf(720.0 / viewport_height, 0.65, 0.85)`) while
##   keeping 2D HUD native sharp, and displays live telemetry (`MobileFPSOverlay`) in the top-left safe area.

signal safe_area_changed(margins: Dictionary)

const MOBILE_TARGET_3D_HEIGHT: float = 720.0
const MOBILE_RENDER_SCALE_MIN: float = 0.65
const MOBILE_RENDER_SCALE_MAX: float = 0.85
const CULL_INTERVAL_SEC: float = 0.10
const FPS_UPDATE_INTERVAL_SEC: float = 0.25

const LIGHT_ENABLE_DX: float = 48.0
const LIGHT_DISABLE_DX: float = 52.0
const LIGHT_ENABLE_DY: float = 18.0
const LIGHT_DISABLE_DY: float = 22.0

const PARTICLE_ENABLE_DX: float = 40.0
const PARTICLE_DISABLE_DX: float = 44.0
const PARTICLE_ENABLE_DY: float = 16.0
const PARTICLE_DISABLE_DY: float = 18.0

const ACTOR_ENABLE_DX: float = 44.0
const ACTOR_DISABLE_DX: float = 48.0
const ACTOR_ENABLE_DY: float = 16.0
const ACTOR_DISABLE_DY: float = 18.0

const FARM_CHUNK_ENABLE_DX: float = 56.0
const FARM_CHUNK_DISABLE_DX: float = 62.0

const NOISE_LUT_SIZE: int = 256
const MOBILE_FAST_SHADER_PATHS: Dictionary = {
	"res://shaders/wet_asphalt.gdshader": true,
	"res://shaders/pbr_outskirts_ground.gdshader": true,
	"res://shaders/weathered_wall.gdshader": true,
	"res://shaders/sanctuary_anime_water.gdshader": true,
	"res://shaders/sanctuary_wood_shoji.gdshader": true,
	"res://shaders/sanctuary_cloud_sea.gdshader": true,
	"res://shaders/sanctuary_stone.gdshader": true,
	"res://shaders/sanctuary_water.gdshader": true,
	"res://shaders/spire_plasma_core.gdshader": true,
	"res://shaders/d07_harbor_sky.gdshader": true,
	"res://shaders/d07_coastal_mountain.gdshader": true,
	"res://shaders/d07_ship_hull.gdshader": true,
}

var is_mobile_active: bool = false
var is_simulated_mobile: bool = false

var _last_safe_margins: Dictionary = {
	"left": 0.0,
	"top": 0.0,
	"right": 0.0,
	"bottom": 0.0,
}

var _fps_layer: CanvasLayer = null
var _fps_panel: PanelContainer = null
var _fps_label: Label = null
var _fps_timer: float = 0.0

var _noise_lut_tex: ImageTexture = null
var _bound_fast_shader_mat_ids: Dictionary = {}

var _tracked_scene_id: int = 0
var _scene_setup_pending: bool = false
var _cull_warmup_frames: int = 0
var _cull_timer: float = 0.0
var _mobile_shaders_applied: bool = false

var _tracked_lights: Array[Light3D] = []
var _always_on_lights: Array[Light3D] = []
var _tracked_particles: Array[Node3D] = []
var _tracked_ambient_actors: Array[Node3D] = []
var _tracked_farm_chunks: Array[MultiMeshInstance3D] = []
var _tracked_ids: Dictionary = {}
var _last_batch_stats: Dictionary = {}


func _ready() -> void:
	set_process(false)
	set_physics_process(false)

	is_simulated_mobile = _has_cli_flag("--simulate-mobile-profile")
	var is_native_mobile: bool = (
		OS.has_feature("mobile")
		or OS.has_feature("android")
		or OS.has_feature("ios")
	)
	is_mobile_active = is_native_mobile or is_simulated_mobile

	# Hard desktop early-exit: zero overhead, zero listeners, zero mutations, 100% PC parity.
	if not is_mobile_active:
		return

	# Prevent 120Hz AMOLED thermal throttling on native mobile devices (e.g., Galaxy A54)
	if is_native_mobile and Engine.max_fps == 0:
		Engine.max_fps = 60

	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.connect(_on_viewport_size_changed)
	_last_safe_margins = get_safe_margins()

	_apply_viewport_render_budget()
	_ensure_noise_lut()
	_build_fps_overlay()

	var tree := get_tree()
	if tree != null and not tree.node_added.is_connected(_on_tree_node_added):
		tree.node_added.connect(_on_tree_node_added)

	set_process(true)
	call_deferred("_check_and_prepare_current_scene")


func is_mobile_platform() -> bool:
	return is_mobile_active


func is_fps_overlay_visible() -> bool:
	return _fps_layer != null and is_instance_valid(_fps_layer) and _fps_layer.visible


func get_safe_margins() -> Dictionary:
	var margins: Dictionary = {
		"left": 0.0,
		"top": 0.0,
		"right": 0.0,
		"bottom": 0.0,
	}
	var vp := get_viewport()
	if vp == null or DisplayServer.get_name() == "headless":
		return margins

	var safe_area: Rect2i = DisplayServer.get_display_safe_area()
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var win_size: Vector2i = DisplayServer.window_get_size()
	if (
		safe_area.size.x <= 0
		or safe_area.size.y <= 0
		or screen_size.x <= 0
		or screen_size.y <= 0
		or win_size.x <= 0
		or win_size.y <= 0
	):
		return margins

	var win_pos: Vector2i = DisplayServer.window_get_position()
	var win_rect := Rect2i(win_pos, win_size)
	var clamped_safe: Rect2i = safe_area.intersection(win_rect)
	if clamped_safe.size.x <= 0 or clamped_safe.size.y <= 0:
		return margins

	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return margins

	var scale_x: float = vp_size.x / float(win_size.x)
	var scale_y: float = vp_size.y / float(win_size.y)

	margins["left"] = maxf(0.0, float(clamped_safe.position.x - win_rect.position.x) * scale_x)
	margins["top"] = maxf(0.0, float(clamped_safe.position.y - win_rect.position.y) * scale_y)
	margins["right"] = maxf(0.0, float(win_rect.end.x - clamped_safe.end.x) * scale_x)
	margins["bottom"] = maxf(0.0, float(win_rect.end.y - clamped_safe.end.y) * scale_y)
	return margins


func _on_viewport_size_changed() -> void:
	_apply_viewport_render_budget()
	var margins := get_safe_margins()
	if margins != _last_safe_margins:
		_last_safe_margins = margins
		safe_area_changed.emit(margins)
	_reposition_fps_overlay()


func _compute_mobile_render_scale(vp: Viewport) -> float:
	var pixel_h: int = 0
	if DisplayServer.get_name() != "headless":
		pixel_h = DisplayServer.window_get_size().y
	if pixel_h <= 0 and vp != null:
		pixel_h = int(vp.size.y)
	if pixel_h <= 0:
		return MOBILE_RENDER_SCALE_MAX
	return clampf(MOBILE_TARGET_3D_HEIGHT / float(pixel_h), MOBILE_RENDER_SCALE_MIN, MOBILE_RENDER_SCALE_MAX)


func _apply_viewport_render_budget() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = _compute_mobile_render_scale(vp)
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.use_taa = false
	vp.use_debanding = false
	vp.positional_shadow_atlas_size = 0
	if DisplayServer.get_name() != "headless":
		var vp_rid := vp.get_viewport_rid()
		if vp_rid.is_valid():
			RenderingServer.viewport_set_positional_shadow_atlas_size(vp_rid, 0)
		RenderingServer.directional_shadow_atlas_set_size(1024, true)


func _ensure_noise_lut() -> ImageTexture:
	if _noise_lut_tex != null:
		return _noise_lut_tex

	# Generate once at startup: seamless tileable 256x256 RGBA8 ImageTexture with mipmaps:
	#   R = 3-octave seamless FBM noise
	#   G = 4-octave seamless FBM noise (offset seed)
	#   B = high-frequency detail noise
	#   A = smooth low-frequency macro variation (puddles / wetness / ground patches)
	var n_r := FastNoiseLite.new()
	n_r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_r.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_r.fractal_octaves = 3
	n_r.fractal_lacunarity = 2.04
	n_r.fractal_gain = 0.5
	n_r.frequency = 0.03125
	n_r.seed = 101

	var n_g := FastNoiseLite.new()
	n_g.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_g.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_g.fractal_octaves = 4
	n_g.fractal_lacunarity = 2.03
	n_g.fractal_gain = 0.5
	n_g.frequency = 0.03125
	n_g.seed = 407

	var n_b := FastNoiseLite.new()
	n_b.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_b.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_b.fractal_octaves = 2
	n_b.fractal_lacunarity = 2.1
	n_b.fractal_gain = 0.5
	n_b.frequency = 0.125
	n_b.seed = 919

	var n_a := FastNoiseLite.new()
	n_a.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_a.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_a.fractal_octaves = 2
	n_a.fractal_lacunarity = 2.0
	n_a.fractal_gain = 0.48
	n_a.frequency = 0.015625
	n_a.seed = 211

	var img_r := n_r.get_seamless_image(NOISE_LUT_SIZE, NOISE_LUT_SIZE, false, false, 0.15, true)
	var img_g := n_g.get_seamless_image(NOISE_LUT_SIZE, NOISE_LUT_SIZE, false, false, 0.15, true)
	var img_b := n_b.get_seamless_image(NOISE_LUT_SIZE, NOISE_LUT_SIZE, false, false, 0.15, true)
	var img_a := n_a.get_seamless_image(NOISE_LUT_SIZE, NOISE_LUT_SIZE, false, false, 0.15, true)

	var br: PackedByteArray = img_r.get_data()
	var bg: PackedByteArray = img_g.get_data()
	var bb: PackedByteArray = img_b.get_data()
	var ba: PackedByteArray = img_a.get_data()

	var pixel_count: int = NOISE_LUT_SIZE * NOISE_LUT_SIZE
	var rgba := PackedByteArray()
	rgba.resize(pixel_count * 4)
	var di: int = 0
	for i in range(pixel_count):
		rgba[di] = br[i]
		rgba[di + 1] = bg[i]
		rgba[di + 2] = bb[i]
		rgba[di + 3] = ba[i]
		di += 4

	var lut_img := Image.create_from_data(NOISE_LUT_SIZE, NOISE_LUT_SIZE, false, Image.FORMAT_RGBA8, rgba)
	lut_img.generate_mipmaps()
	_noise_lut_tex = ImageTexture.create_from_image(lut_img)
	return _noise_lut_tex


func get_noise_lut_texture() -> ImageTexture:
	if not is_mobile_active:
		return null
	return _ensure_noise_lut()


func _bind_fast_shader_material(mat: Material) -> void:
	if mat == null or not (mat is ShaderMaterial):
		return
	var sm := mat as ShaderMaterial
	if sm.shader == null:
		return
	var spath := sm.shader.resource_path
	if not MOBILE_FAST_SHADER_PATHS.has(spath):
		return
	var mid := sm.get_instance_id()
	if _bound_fast_shader_mat_ids.has(mid):
		return
	_bound_fast_shader_mat_ids[mid] = true
	sm.set_shader_parameter("mobile_fast_shader", 1.0)
	var lut := _ensure_noise_lut()
	if lut != null:
		sm.set_shader_parameter("noise_lut", lut)


func _bind_fast_shaders_on_node(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override != null:
			_bind_fast_shader_material(mi.material_override)
		var mesh := mi.mesh
		if mesh != null:
			var sc := mesh.get_surface_count()
			for si in range(sc):
				var ov := mi.get_surface_override_material(si)
				if ov != null:
					_bind_fast_shader_material(ov)
				var smat := mesh.surface_get_material(si)
				if smat != null:
					_bind_fast_shader_material(smat)
	elif node is MultiMeshInstance3D:
		var mmi := node as MultiMeshInstance3D
		if mmi.material_override != null:
			_bind_fast_shader_material(mmi.material_override)
		if mmi.multimesh != null and mmi.multimesh.mesh != null:
			var mmesh := mmi.multimesh.mesh
			for si in range(mmesh.get_surface_count()):
				var smat := mmesh.surface_get_material(si)
				if smat != null:
					_bind_fast_shader_material(smat)
	elif node is WorldEnvironment:
		var we := node as WorldEnvironment
		if we.environment != null and we.environment.sky != null and we.environment.sky.sky_material != null:
			_bind_fast_shader_material(we.environment.sky.sky_material)


func _apply_mobile_shader_uniforms() -> void:
	_ensure_noise_lut()
	if _mobile_shaders_applied:
		return
	PixelArtFactory.ensure_initialized()
	_mobile_shaders_applied = true

	# 1. Mobile wet-asphalt Fresnel & neon specular bounce boost (replaces unsupported SSR)
	#    + shared Noise LUT fast path binding on PixelArtFactory cached world shaders.
	for asp_mat in [PixelArtFactory.get_asphalt_material(), PixelArtFactory.get_bg_asphalt_material()]:
		if asp_mat is ShaderMaterial:
			(asp_mat as ShaderMaterial).set_shader_parameter("mobile_wet_reflection_boost", 0.85)
			_bind_fast_shader_material(asp_mat)
	_bind_fast_shader_material(PixelArtFactory.get_outskirts_ground_material())
	for wall_mat in [
		PixelArtFactory.get_brick_material(),
		PixelArtFactory.get_metal_material(),
		PixelArtFactory.get_corrugated_material(),
		PixelArtFactory.get_concrete_material(),
	]:
		_bind_fast_shader_material(wall_mat)

	# 2. Subtle grounded contact AO near soil root (softer on foreground wheat so bases blend naturally)
	for wi in range(4):
		for mode in ["fg", "mid", "row", "far_row"]:
			var wmat := PixelArtFactory.get_outskirts_wheat_material(wi, mode)
			if wmat is ShaderMaterial:
				var ao_str := 0.22 if mode == "fg" else 0.42
				(wmat as ShaderMaterial).set_shader_parameter("mobile_root_ao_strength", ao_str)
	for wfi in range(3):
		for is_fg in [false, true]:
			var wfmat := PixelArtFactory.get_outskirts_wildflower_material(wfi, is_fg)
			if wfmat is ShaderMaterial:
				(wfmat as ShaderMaterial).set_shader_parameter("mobile_root_ao_strength", 0.22 if is_fg else 0.42)
	for shi in range(3):
		var shmat := PixelArtFactory.get_outskirts_shrub_material(shi)
		if shmat is ShaderMaterial:
			(shmat as ShaderMaterial).set_shader_parameter("mobile_root_ao_strength", 0.42)
	for gi in range(3):
		for dark in [false, true]:
			var gmat := PixelArtFactory.get_outskirts_grass_material(gi, dark)
			if gmat is ShaderMaterial:
				(gmat as ShaderMaterial).set_shader_parameter("mobile_root_ao_strength", 0.28)


func _build_fps_overlay() -> void:
	if _fps_layer != null and is_instance_valid(_fps_layer):
		return
	_fps_layer = CanvasLayer.new()
	_fps_layer.name = "MobileFPSOverlay"
	_fps_layer.layer = 25
	_fps_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_fps_layer)

	_fps_panel = PanelContainer.new()
	_fps_panel.name = "MobileFPSPanel"
	_fps_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.048, 0.068, 0.80)
	st.border_color = Color("#48737a")
	st.set_border_width_all(1)
	st.set_corner_radius_all(0)
	st.content_margin_left = 6
	st.content_margin_right = 6
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	_fps_panel.add_theme_stylebox_override("panel", st)
	_fps_layer.add_child(_fps_panel)

	_fps_label = Label.new()
	_fps_label.name = "MobileFPSLabel"
	_fps_label.text = "FPS: -- | DC: --- | L: -- | CPU: --ms"
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps_label.add_theme_font_size_override("font_size", 10)
	_fps_label.add_theme_color_override("font_color", Color("#7ef5c6"))
	_fps_label.add_theme_constant_override("outline_size", 0)
	_fps_panel.add_child(_fps_label)

	_reposition_fps_overlay()
	call_deferred("_reposition_fps_overlay")


func _reposition_fps_overlay() -> void:
	var margins := get_safe_margins()
	if _fps_panel != null and is_instance_valid(_fps_panel):
		var left_px := maxf(float(margins.get("left", 0.0)), 18.0) + 8.0
		var top_px := maxf(float(margins.get("top", 0.0)), 8.0) + 4.0
		_fps_panel.position = Vector2(left_px, top_px)


func _process(delta: float) -> void:
	if not is_mobile_active:
		return

	_fps_timer += delta
	if _fps_timer >= FPS_UPDATE_INTERVAL_SEC:
		_fps_timer = 0.0
		_update_fps_label()

	_check_and_prepare_current_scene()

	if _scene_setup_pending:
		return

	if _cull_warmup_frames > 0:
		_cull_warmup_frames -= 1
		if _cull_warmup_frames == 0:
			_run_distance_cull()
			_update_fps_label()
		return

	_cull_timer += delta
	if _cull_timer >= CULL_INTERVAL_SEC:
		_cull_timer = 0.0
		_run_distance_cull()


func _update_fps_label() -> void:
	if _fps_label == null or not is_instance_valid(_fps_label):
		return
	var fps := int(Engine.get_frames_per_second())
	var dc := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var active_lights := _count_active_visible_lights()
	var cpu_ms := int(round(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0))
	_fps_label.text = "FPS: %d | DC: %d | L: %d | CPU: %dms" % [fps, dc, active_lights, cpu_ms]
	if fps >= 45:
		_fps_label.add_theme_color_override("font_color", Color("#7ef5c6"))
	elif fps >= 30:
		_fps_label.add_theme_color_override("font_color", Color("#ffd166"))
	else:
		_fps_label.add_theme_color_override("font_color", Color("#ff7582"))


func _count_active_visible_lights() -> int:
	var count := 0
	for l in _tracked_lights:
		if l != null and is_instance_valid(l) and l.is_inside_tree() and l.visible:
			count += 1
	for al in _always_on_lights:
		if al != null and is_instance_valid(al) and al.is_inside_tree() and al.visible:
			count += 1
	return count


func _check_and_prepare_current_scene() -> void:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var cur := tree.current_scene
	var cid := cur.get_instance_id()
	if cid == _tracked_scene_id:
		return
	_tracked_scene_id = cid
	_scene_setup_pending = true
	call_deferred("_prepare_scene_for_mobile", cur)


func _prepare_scene_for_mobile(scene: Node) -> void:
	if scene == null or not is_instance_valid(scene):
		_scene_setup_pending = false
		return
	if get_tree() == null or get_tree().current_scene != scene:
		_scene_setup_pending = false
		return

	_apply_viewport_render_budget()
	_apply_mobile_shader_uniforms()

	_tracked_lights.clear()
	_always_on_lights.clear()
	_tracked_particles.clear()
	_tracked_ambient_actors.clear()
	_tracked_farm_chunks.clear()
	_tracked_ids.clear()

	_last_batch_stats = MobileStaticBatcher.batch_scene(scene)
	_configure_scene_environment_and_sun(scene)
	_inject_mobile_reflection_probes(scene)
	_index_subtree(scene)

	# Keep all lights enabled for 2 frames so UPDATE_ONCE ReflectionProbes bake full neon color
	# before the 10 Hz off-screen light culler activates.
	_cull_warmup_frames = 2
	_cull_timer = 0.0
	_scene_setup_pending = false


func _configure_scene_environment_and_sun(scene: Node) -> void:
	var we := scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we != null and we.environment != null:
		var env := we.environment
		# Disable Forward+-only effects cleanly on Mobile renderer
		env.ssao_enabled = false
		env.ssil_enabled = false
		env.ssr_enabled = false
		env.volumetric_fog_enabled = false

		# Eliminate #1 Mali-G68 GPU bottleneck: prevent per-frame 6-face cubemap + 8-mip GGX
		# radiance re-baking triggered by sky TIME shaders / mood updates (zero visual loss:
		# the visible sky dome still renders full-res directly from the sky shader!).
		if env.sky != null:
			env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
			env.sky.radiance_size = Sky.RADIANCE_SIZE_64

		# Fast mobile-friendly bloom (levels 2-4 only, preserving PC glow character)
		env.glow_enabled = true
		env.set_glow_level(0, 0.0)
		env.set_glow_level(1, 0.72)
		env.set_glow_level(2, 1.0)
		env.set_glow_level(3, 0.58)
		env.set_glow_level(4, 0.0)
		env.set_glow_level(5, 0.0)
		env.set_glow_level(6, 0.0)
		if env.glow_blend_mode != Environment.GLOW_BLEND_MODE_ADDITIVE and env.glow_blend_mode != Environment.GLOW_BLEND_MODE_SCREEN:
			env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

		env.fog_enabled = true
		var prev_fog_density := env.fog_density
		if env.fog_mode != Environment.FOG_MODE_EXPONENTIAL:
			env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			env.fog_density = prev_fog_density
		env.fog_height_density = 0.0

		var sname := scene.name
		if sname == "EdenSanctuary":
			# Compensate for unsupported Volumetric Fog & SSIL in Cloudhaven Sky-Citadel
			env.fog_light_color = Color("#34507a")
			env.fog_light_energy = 1.05
			env.fog_density = 0.0056
			env.fog_aerial_perspective = 0.50
			env.fog_sun_scatter = 0.30
			env.fog_sky_affect = 0.16
			env.ambient_light_color = Color("#2e3e5e")
			env.ambient_light_energy = 0.44
			env.ambient_light_sky_contribution = 0.42
		elif sname == "District07":
			env.fog_aerial_perspective = 0.44
			env.ambient_light_energy = 0.56
		elif sname == "SyndicateSpire":
			env.fog_density = 0.0074
			env.fog_aerial_perspective = 0.28
			env.ambient_light_energy = 0.84
		else:
			# Main scene: BiomeMoodController drives live mobile exponential fog & warm ambient parity!
			var mood := scene.get_node_or_null("BiomeMoodController")
			if mood != null and mood.has_method("apply_mobile_profile_now"):
				mood.call("apply_mobile_profile_now")

	var sun := scene.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if sun != null:
		# Single-cascade orthogonal directional shadow cuts shadow-pass draw calls in half on Mali-G68
		# while keeping foreground characters, buildings & props grounded with crisp shadows.
		sun.shadow_enabled = true
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_blend_splits = false
		sun.directional_shadow_max_distance = 55.0


func _inject_mobile_reflection_probes(scene: Node) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if scene.name != "Main":
		return
	if scene.get_node_or_null("MobileWetStreetProbes") != null:
		return

	var probes_root := Node3D.new()
	probes_root.name = "MobileWetStreetProbes"
	scene.add_child(probes_root)

	# 3 lightweight box-projected UPDATE_ONCE ReflectionProbes over District 01 / Alley / Market / Cargo
	# wet-asphalt spans so puddles catch vivid neon reflections with zero per-frame baking cost.
	var probe_specs := [
		{"name": "NeonProbe_Alley", "pos": Vector3(14.0, 3.2, -1.5), "size": Vector3(52.0, 14.0, 22.0)},
		{"name": "NeonProbe_Market", "pos": Vector3(82.0, 3.2, -1.5), "size": Vector3(72.0, 14.0, 22.0)},
		{"name": "NeonProbe_CargoPlaza", "pos": Vector3(162.0, 3.2, -1.5), "size": Vector3(84.0, 14.0, 22.0)},
	]
	for spec in probe_specs:
		var probe := ReflectionProbe.new()
		probe.name = str(spec["name"])
		probe.position = spec["pos"] as Vector3
		probe.size = spec["size"] as Vector3
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.box_projection = true
		probe.enable_shadows = false
		probe.interior = false
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		probe.intensity = 1.35
		probe.max_distance = 40.0
		probes_root.add_child(probe)


func _on_tree_node_added(node: Node) -> void:
	if not is_mobile_active or node == null or not is_instance_valid(node):
		return
	if _scene_setup_pending:
		return
	_register_single_node(node)


func _index_subtree(root: Node) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		_register_single_node(n)
		for child in n.get_children():
			stack.append(child)


func _register_single_node(node: Node) -> void:
	var nid := node.get_instance_id()
	if _tracked_ids.has(nid):
		return

	# Bind shared seamless Noise LUT + mobile_fast_shader=1.0 on matching ShaderMaterials
	_bind_fast_shaders_on_node(node)

	if node is OmniLight3D or node is SpotLight3D:
		var light := node as Light3D
		# Huge Mali-G68 win: kill all positional shadow maps while keeping light color/energy intact!
		light.shadow_enabled = false
		_tracked_ids[nid] = true
		if _is_player_or_camera_descendant(light):
			light.light_cull_mask = 1 | 2 | 4 | 8
			_always_on_lights.append(light)
		else:
			_assign_mobile_light_cull_mask(light)
			_tracked_lights.append(light)
		return

	if node is VisualInstance3D and not (node is Light3D) and not (node is ReflectionProbe) and not (node is GPUParticlesCollision3D):
		var vi := node as VisualInstance3D
		if vi.layers == 1 and not _is_mobile_batch_node(vi):
			_assign_mobile_visual_layers(vi)

	if node is GPUParticles3D or node is CPUParticles3D:
		var p3 := node as Node3D
		if _is_cullable_stationary_particle(p3):
			_tracked_ids[nid] = true
			_tracked_particles.append(p3)
		return

	if node is BackgroundCitizen or node is CloudhavenCreature:
		var actor := node as Node3D
		_tracked_ids[nid] = true
		_tracked_ambient_actors.append(actor)
		return

	if node is MultiMeshInstance3D and node.is_in_group("farm_foliage_chunks"):
		var mmi := node as MultiMeshInstance3D
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.extra_cull_margin = maxf(mmi.extra_cull_margin, 2.5)
		_tracked_ids[nid] = true
		_tracked_farm_chunks.append(mmi)


func _is_mobile_batch_node(node: Node) -> bool:
	var p := node.get_parent()
	return p != null and p.name == MobileStaticBatcher.BATCH_ROOT_NAME


func _is_npc_descendant(node: Node) -> bool:
	var cur := node.get_parent()
	while cur != null:
		if cur is NPCContact or cur is BackgroundCitizen:
			return true
		cur = cur.get_parent()
	return false


func _is_dynamic_actor_or_prop(node: Node) -> bool:
	var cur: Node = node
	while cur != null:
		if (
			cur is Player3D
			or cur is Companion3D
			or cur is CharacterBody3D
			or cur is RigidBody3D
			or cur is NPCContact
			or cur is BackgroundCitizen
			or cur.is_in_group("enemies")
			or cur.is_in_group("interactables")
			or cur.is_in_group("player")
			or cur.is_in_group("companions")
		):
			return true
		cur = cur.get_parent()
	return false


func _assign_mobile_light_cull_mask(light: Light3D) -> void:
	# Partition Forward Mobile positional lights into non-overlapping visual layer zones
	# so underground, midground, and tiny NPC-rim lights never exhaust Forward Mobile's
	# 8-light-per-mesh limit on surface storefronts and wet asphalt:
	#   Bit 1 (1): Surface street corridor lights (Y >= -1.5, Z > -8.5)
	#   Bit 2 (2): Underground / interior lights (Y < -1.5)
	#   Bit 3 (4): Tiny NPC rim lights (NPCRimLight)
	#   Bit 4 (8): Midground / backdrop lights (Y >= -1.5, Z <= -8.5)
	if light.name == "NPCRimLight" or (light.light_energy <= 0.16 and _is_npc_descendant(light)):
		light.light_cull_mask = 4
		return
	var lp := light.global_position
	if lp.y < -1.5:
		light.light_cull_mask = 2
	elif lp.z <= -8.5:
		light.light_cull_mask = 8
	else:
		light.light_cull_mask = 1


func _assign_mobile_visual_layers(vi: VisualInstance3D) -> void:
	if _is_npc_descendant(vi):
		vi.layers = 1 | 2 | 4
		return
	if _is_dynamic_actor_or_prop(vi):
		vi.layers = 1 | 2
		return
	# Static unbatched geometry (e.g. single-instance walls/floors/props) gets exact zone layer
	var wp := vi.global_position
	if wp.y < -1.2:
		vi.layers = 2
	elif wp.z <= -8.5:
		vi.layers = 8
	else:
		vi.layers = 1


func _is_player_or_camera_descendant(node: Node) -> bool:
	var cur := node.get_parent()
	while cur != null:
		if cur is Player3D or cur is CameraRig3D or cur is Companion3D:
			return true
		cur = cur.get_parent()
	return false


func _is_cullable_stationary_particle(p3: Node3D) -> bool:
	if _is_player_or_camera_descendant(p3):
		return false
	if p3.name == "RainStreaks" or p3.name == "RainSplashes":
		return false
	if p3 is GPUParticles3D and (p3 as GPUParticles3D).one_shot:
		return false
	if p3 is CPUParticles3D and (p3 as CPUParticles3D).one_shot:
		return false
	return true


func _get_cull_origin() -> Vector3:
	var vp := get_viewport()
	if vp != null:
		var cam := vp.get_camera_3d()
		if cam != null and is_instance_valid(cam):
			return cam.global_position
	var tree := get_tree()
	if tree != null:
		var pl := tree.get_first_node_in_group("player") as Node3D
		if pl != null and is_instance_valid(pl):
			return pl.global_position
	return Vector3.ZERO


func force_cull_now() -> void:
	if not is_mobile_active:
		return
	_cull_warmup_frames = 0
	_run_distance_cull()


func _run_distance_cull() -> void:
	var cam_pos := _get_cull_origin()
	var cam_x := cam_pos.x
	var cam_y := cam_pos.y

	# 1. Full Visible City Lighting on Mobile (NO light cap!):
	#    Every light within the camera frustum + generous margin (<= 48m X, <= 18m Y) stays
	#    visible = true with zero light popping or dark zones; only far off-screen lights (> 52m X) cull.
	var ali := _always_on_lights.size() - 1
	while ali >= 0:
		var al := _always_on_lights[ali]
		if al == null or not is_instance_valid(al) or not al.is_inside_tree():
			_always_on_lights.remove_at(ali)
			ali -= 1
			continue
		if al.shadow_enabled:
			al.shadow_enabled = false
		ali -= 1

	var li := _tracked_lights.size() - 1
	while li >= 0:
		var l := _tracked_lights[li]
		if l == null or not is_instance_valid(l) or not l.is_inside_tree():
			_tracked_lights.remove_at(li)
			li -= 1
			continue
		if l.shadow_enabled:
			l.shadow_enabled = false
		var was_culled := bool(l.get_meta("_mobile_culled", false))
		# Respect lights explicitly turned off by gameplay logic
		if not l.visible and not was_culled:
			li -= 1
			continue
		var lp := l.global_position
		var dx := absf(lp.x - cam_x)
		var dy := absf(lp.y - cam_y)
		if was_culled:
			if dx <= LIGHT_ENABLE_DX and dy <= LIGHT_ENABLE_DY:
				l.visible = true
				l.set_meta("_mobile_culled", false)
		else:
			if l.visible and (dx > LIGHT_DISABLE_DX or dy > LIGHT_DISABLE_DY):
				l.visible = false
				l.set_meta("_mobile_culled", true)
		li -= 1

	# 2. Off-screen stationary particle culling (36-40m X, keeping player/camera rain intact)
	var pi := _tracked_particles.size() - 1
	while pi >= 0:
		var p := _tracked_particles[pi]
		if p == null or not is_instance_valid(p) or not p.is_inside_tree():
			_tracked_particles.remove_at(pi)
			pi -= 1
			continue
		var pp := p.global_position
		var dx := absf(pp.x - cam_x)
		var dy := absf(pp.y - cam_y)
		var was_culled := bool(p.get_meta("_mobile_culled", false))
		if was_culled:
			if dx <= PARTICLE_ENABLE_DX and dy <= PARTICLE_ENABLE_DY:
				p.visible = true
				if p is GPUParticles3D:
					(p as GPUParticles3D).emitting = true
				elif p is CPUParticles3D:
					(p as CPUParticles3D).emitting = true
				p.set_meta("_mobile_culled", false)
		else:
			if p.visible and (dx > PARTICLE_DISABLE_DX or dy > PARTICLE_DISABLE_DY):
				p.visible = false
				if p is GPUParticles3D:
					(p as GPUParticles3D).emitting = false
				elif p is CPUParticles3D:
					(p as CPUParticles3D).emitting = false
				p.set_meta("_mobile_culled", true)
		pi -= 1

	# 3. Off-screen ambient BackgroundCitizen & CloudhavenCreature culling (40-44m X)
	var ai := _tracked_ambient_actors.size() - 1
	while ai >= 0:
		var actor := _tracked_ambient_actors[ai]
		if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree():
			_tracked_ambient_actors.remove_at(ai)
			ai -= 1
			continue
		var ap := actor.global_position
		var dx := absf(ap.x - cam_x)
		if actor is CloudhavenCreature:
			dx = minf(dx, absf((actor as CloudhavenCreature).home_pos.x - cam_x))
		var dy := absf(ap.y - cam_y)
		var was_culled := bool(actor.get_meta("_mobile_culled", false))
		if was_culled:
			if dx <= ACTOR_ENABLE_DX and dy <= ACTOR_ENABLE_DY:
				actor.visible = true
				actor.set_process(true)
				actor.set_meta("_mobile_culled", false)
		else:
			if actor.visible and (dx > ACTOR_DISABLE_DX or dy > ACTOR_DISABLE_DY):
				actor.visible = false
				actor.set_process(false)
				actor.set_meta("_mobile_culled", true)
		ai -= 1

	# 4. Off-screen chunked farm wheat/wildflower/shrub MultiMesh culling (56-62m X)
	var ci := _tracked_farm_chunks.size() - 1
	while ci >= 0:
		var chunk := _tracked_farm_chunks[ci]
		if chunk == null or not is_instance_valid(chunk) or not chunk.is_inside_tree():
			_tracked_farm_chunks.remove_at(ci)
			ci -= 1
			continue
		var min_x := float(chunk.get_meta("chunk_min_x", -180.0))
		var max_x := float(chunk.get_meta("chunk_max_x", -30.0))
		var dx := 0.0
		if cam_x < min_x:
			dx = min_x - cam_x
		elif cam_x > max_x:
			dx = cam_x - max_x
		var was_culled := bool(chunk.get_meta("_mobile_culled", false))
		if was_culled:
			if dx <= FARM_CHUNK_ENABLE_DX and cam_y >= -4.0:
				chunk.visible = true
				chunk.set_meta("_mobile_culled", false)
		else:
			if chunk.visible and (dx > FARM_CHUNK_DISABLE_DX or cam_y < -5.0):
				chunk.visible = false
				chunk.set_meta("_mobile_culled", true)
		ci -= 1


func get_mobile_diagnostics() -> Dictionary:
	var vis_scene_lights := 0
	var vis_always_on_lights := 0
	var shadow_lights := 0
	for l in _tracked_lights:
		if l != null and is_instance_valid(l):
			if l.visible:
				vis_scene_lights += 1
			if l.shadow_enabled:
				shadow_lights += 1
	for al in _always_on_lights:
		if al != null and is_instance_valid(al):
			if al.visible:
				vis_always_on_lights += 1
			if al.shadow_enabled:
				shadow_lights += 1
	var vis_lights := vis_scene_lights + vis_always_on_lights
	var vis_chunks := 0
	for c in _tracked_farm_chunks:
		if c != null and is_instance_valid(c) and c.visible:
			vis_chunks += 1
	var vis_particles := 0
	for p in _tracked_particles:
		if p != null and is_instance_valid(p) and p.visible:
			vis_particles += 1
	var vis_actors := 0
	for a in _tracked_ambient_actors:
		if a != null and is_instance_valid(a) and a.visible:
			vis_actors += 1
	return {
		"is_mobile_active": is_mobile_active,
		"fps_overlay_visible": is_fps_overlay_visible(),
		"noise_lut_ready": _noise_lut_tex != null,
		"fast_shader_materials_bound": _bound_fast_shader_mat_ids.size(),
		"scaling_3d_scale": get_viewport().scaling_3d_scale if get_viewport() != null else 1.0,
		"visible_lights": vis_lights,
		"visible_scene_lights": vis_scene_lights,
		"visible_always_on_lights": vis_always_on_lights,
		"total_tracked_lights": _tracked_lights.size(),
		"shadow_positional_lights": shadow_lights,
		"visible_farm_chunks": vis_chunks,
		"total_farm_chunks": _tracked_farm_chunks.size(),
		"visible_particles": vis_particles,
		"total_particles": _tracked_particles.size(),
		"visible_actors": vis_actors,
		"total_actors": _tracked_ambient_actors.size(),
		"batch_stats": _last_batch_stats.duplicate(),
	}


func _has_cli_flag(flag: String) -> bool:
	for a in OS.get_cmdline_args():
		if a == flag:
			return true
	for ua in OS.get_cmdline_user_args():
		if ua == flag:
			return true
	return false
