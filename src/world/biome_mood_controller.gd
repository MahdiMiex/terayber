class_name BiomeMoodController
extends Node

## Smoothly transitions atmospheric fog, volumetric lighting, sky shader colors,
## DirectionalLight3D angle/tint, and horizon tower haze across the 4 biomes:
##   - outskirts: Golden-Hour sunset highway approach (X < -28)
##   - city: Rainy Neon-Noir street, alley, night market, cargo & plaza
##   - bunker: Subterranean Industrial Bunker (Y < -2.2, outdoor)
##   - tmart: Large Abandoned T-Mart Mall multi-story interior
##   - clinic: Dr. Mara's subterranean clinic interior

var world_env: WorldEnvironment = null
var dir_light: DirectionalLight3D = null
var target: Node3D = null

var _sky_mat: ShaderMaterial = null
var _skyline_mats: Array[Material] = []
var _midground_mats: Array[Material] = []

var _active_biome_id: String = "city"
var _current: Dictionary = {}
var _current_quat: Quaternion = Quaternion.IDENTITY
var _initialized: bool = false
var _is_mobile_active: bool = false

const BLEND_SPEED: float = 3.2
const OUTSKIRTS_BLEND_WEST_X: float = -52.0
const OUTSKIRTS_BLEND_EAST_X: float = -22.0

static var _profiles: Dictionary = {}
static var _mobile_profiles: Dictionary = {}


func _init() -> void:
	_ensure_profiles()


static func _ensure_profiles() -> void:
	if not _profiles.is_empty():
		return
	var city_quat := Basis.looking_at(Vector3(-0.3485, -0.6691, 0.6562).normalized(), Vector3.UP).get_rotation_quaternion()
	# Low raking golden-amber sunset key light slanting from the western horizon to carve deep 3D shadow relief!
	var sun_quat := Basis.looking_at(Vector3(0.74, -0.21, 0.64).normalized(), Vector3.UP).get_rotation_quaternion()
	var bunker_quat := Basis.looking_at(Vector3(0.18, -0.92, 0.35).normalized(), Vector3.UP).get_rotation_quaternion()
	var tmart_quat := Basis.looking_at(Vector3(0.24, -0.88, 0.41).normalized(), Vector3.UP).get_rotation_quaternion()

	_profiles = {
		"outskirts": {
			"horizon_color": Color("#e88438"),
			"mid_color": Color("#5c354c"),
			"zenith_color": Color("#191d38"),
			"smog_tint": Color("#b56436"),
			"searchlight_strength": 0.0,
			"sun_glow_color": Color("#ffbe5c"),
			"sun_glow_strength": 0.92,
			"sky_energy_multiplier": 1.06,
			"fog_light_color": Color("#5d4352"),
			"fog_density": 0.0056,
			"fog_height_density": 0.018,
			"fog_sky_affect": 0.28,
			"volumetric_fog_albedo": Color("#e89a4d"),
			"volumetric_fog_density": 0.0105,
			# Deep cool violet-indigo twilight shadow fill contrasted against low raking golden sunset key sun!
			"ambient_light_color": Color("#2e3152"),
			"ambient_light_energy": 0.46,
			"ambient_light_sky_contribution": 0.24,
			"dir_light_color": Color("#ffab4a"),
			"dir_light_energy": 2.15,
			"dir_light_volumetric_fog_energy": 1.45,
			"dir_shadow_opacity": 0.86,
			"dir_shadow_blur": 1.45,
			"dir_quat": sun_quat,
			"haze_color": Color("#5c4150"),
			"skyline_window_energy": 0.06,
		},
		"city": {
			"horizon_color": Color("#1b344d"),
			"mid_color": Color("#102236"),
			"zenith_color": Color("#081322"),
			"smog_tint": Color("#22415f"),
			"searchlight_strength": 0.0,
			"sun_glow_color": Color("#ffb35c"),
			"sun_glow_strength": 0.0,
			"sky_energy_multiplier": 0.94,
			"fog_light_color": Color("#16283c"),
			"fog_density": 0.011,
			"fog_height_density": 0.035,
			"fog_sky_affect": 0.25,
			"volumetric_fog_albedo": Color("#6ba3c7"),
			"volumetric_fog_density": 0.009,
			"ambient_light_color": Color("#1d324a"),
			"ambient_light_energy": 0.55,
			"ambient_light_sky_contribution": 0.45,
			"dir_light_color": Color("#7fa7d4"),
			"dir_light_energy": 0.42,
			"dir_light_volumetric_fog_energy": 0.0,
			"dir_shadow_opacity": 1.0,
			"dir_shadow_blur": 1.0,
			"dir_quat": city_quat,
			"haze_color": Color("#16283c"),
			"skyline_window_energy": 0.20,
		},
		"bunker": {
			"horizon_color": Color("#0a1921"),
			"mid_color": Color("#061017"),
			"zenith_color": Color("#03090d"),
			"smog_tint": Color("#0c2029"),
			"searchlight_strength": 0.0,
			"sun_glow_color": Color("#ffb35c"),
			"sun_glow_strength": 0.0,
			"sky_energy_multiplier": 0.16,
			"fog_light_color": Color("#0c1f29"),
			"fog_density": 0.022,
			"fog_height_density": 0.055,
			"fog_sky_affect": 0.05,
			"volumetric_fog_albedo": Color("#245869"),
			"volumetric_fog_density": 0.024,
			"ambient_light_color": Color("#112834"),
			"ambient_light_energy": 0.34,
			"ambient_light_sky_contribution": 0.45,
			"dir_light_color": Color("#3a6978"),
			"dir_light_energy": 0.08,
			"dir_light_volumetric_fog_energy": 0.0,
			"dir_quat": bunker_quat,
			"haze_color": Color("#0c1f29"),
			"skyline_window_energy": 0.05,
		},
		"tmart": {
			"horizon_color": Color("#15202b"),
			"mid_color": Color("#0e1720"),
			"zenith_color": Color("#080e14"),
			"smog_tint": Color("#1c2d3d"),
			"searchlight_strength": 0.0,
			"sun_glow_color": Color("#ffb35c"),
			"sun_glow_strength": 0.0,
			"sky_energy_multiplier": 0.22,
			"fog_light_color": Color("#192938"),
			"fog_density": 0.0175,
			"fog_height_density": 0.032,
			"fog_sky_affect": 0.05,
			"volumetric_fog_albedo": Color("#5b7e99"),
			"volumetric_fog_density": 0.020,
			"ambient_light_color": Color("#1f2e3d"),
			"ambient_light_energy": 0.44,
			"ambient_light_sky_contribution": 0.45,
			"dir_light_color": Color("#749ec2"),
			"dir_light_energy": 0.16,
			"dir_light_volumetric_fog_energy": 0.0,
			"dir_quat": tmart_quat,
			"haze_color": Color("#192938"),
			"skyline_window_energy": 0.05,
		},
		"clinic": {
			"horizon_color": Color("#13262e"),
			"mid_color": Color("#0b1920"),
			"zenith_color": Color("#061015"),
			"smog_tint": Color("#1a3440"),
			"searchlight_strength": 0.0,
			"sun_glow_color": Color("#ffb35c"),
			"sun_glow_strength": 0.0,
			"sky_energy_multiplier": 0.24,
			"fog_light_color": Color("#162c34"),
			"fog_density": 0.0085,
			"fog_height_density": 0.020,
			"fog_sky_affect": 0.05,
			"volumetric_fog_albedo": Color("#4f8799"),
			"volumetric_fog_density": 0.006,
			"ambient_light_color": Color("#284650"),
			"ambient_light_energy": 0.62,
			"ambient_light_sky_contribution": 0.45,
			"dir_light_color": Color("#9ad0de"),
			"dir_light_energy": 0.24,
			"dir_light_volumetric_fog_energy": 0.0,
			"dir_quat": tmart_quat,
			"haze_color": Color("#162c34"),
			"skyline_window_energy": 0.05,
		},
	}

	# Mobile-only atmosphere parity overrides (compensates for unsupported Volumetric Fog & SSIL
	# on Godot's Mobile renderer using exponential fog + aerial perspective + warm golden bounce).
	# NEVER used on Desktop PC!
	_mobile_profiles = {}
	for k in _profiles.keys():
		_mobile_profiles[k] = (_profiles[k] as Dictionary).duplicate()

	# Last Harvest Fringe (Farm): warm golden-amber sunset haze + aerial perspective + golden bounce
	# Note: keep fog_height_density = 0.0 on Mobile (Godot 4.3 Forward Mobile height-fog floods below fog_height).
	_mobile_profiles["outskirts"]["fog_light_color"] = Color("#e08b42")
	_mobile_profiles["outskirts"]["fog_light_energy"] = 1.05
	_mobile_profiles["outskirts"]["fog_density"] = 0.0062
	_mobile_profiles["outskirts"]["fog_height"] = 0.0
	_mobile_profiles["outskirts"]["fog_height_density"] = 0.0
	_mobile_profiles["outskirts"]["fog_aerial_perspective"] = 0.65
	_mobile_profiles["outskirts"]["fog_sun_scatter"] = 0.28
	_mobile_profiles["outskirts"]["fog_sky_affect"] = 0.24
	_mobile_profiles["outskirts"]["ambient_light_color"] = Color("#5a4146")
	_mobile_profiles["outskirts"]["ambient_light_energy"] = 0.58
	_mobile_profiles["outskirts"]["ambient_light_sky_contribution"] = 0.32

	# Rainy Neon-Noir City: rich cool atmospheric fog + gentle bounce fill (zero height-fog soup)
	_mobile_profiles["city"]["fog_light_color"] = Color("#182c42")
	_mobile_profiles["city"]["fog_light_energy"] = 0.90
	_mobile_profiles["city"]["fog_density"] = 0.0095
	_mobile_profiles["city"]["fog_height"] = 0.0
	_mobile_profiles["city"]["fog_height_density"] = 0.0
	_mobile_profiles["city"]["fog_aerial_perspective"] = 0.30
	_mobile_profiles["city"]["fog_sun_scatter"] = 0.0
	_mobile_profiles["city"]["ambient_light_color"] = Color("#223852")
	_mobile_profiles["city"]["ambient_light_energy"] = 0.62
	_mobile_profiles["city"]["ambient_light_sky_contribution"] = 0.45

	# Subterranean / Interiors: mild ambient & depth-fog compensation for missing SSIL/volumetric fog
	for int_id in ["bunker", "tmart", "clinic"]:
		_mobile_profiles[int_id]["fog_light_energy"] = 0.90
		_mobile_profiles[int_id]["fog_height"] = 0.0
		_mobile_profiles[int_id]["fog_height_density"] = 0.0
		_mobile_profiles[int_id]["fog_aerial_perspective"] = 0.0
		_mobile_profiles[int_id]["fog_sun_scatter"] = 0.0
		_mobile_profiles[int_id]["fog_density"] = float(_profiles[int_id]["fog_density"])
		_mobile_profiles[int_id]["ambient_light_energy"] = float(_profiles[int_id]["ambient_light_energy"]) + 0.10


func setup(p_world_env: WorldEnvironment, p_dir_light: DirectionalLight3D, p_target: Node3D) -> void:
	_ensure_profiles()
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	_is_mobile_active = mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform"))
	world_env = p_world_env
	dir_light = p_dir_light
	target = p_target
	_refresh_material_refs()
	var start_pos := target.global_position if target != null else Vector3(-12.0, 4.0, -0.3)
	snap_to_pos(start_pos)


func apply_mobile_profile_now() -> void:
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	_is_mobile_active = mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform"))
	if not _is_mobile_active:
		return
	var pos := target.global_position if target != null else Vector3(-12.0, 4.0, -0.3)
	snap_to_pos(pos)


func _refresh_material_refs() -> void:
	if world_env != null and world_env.environment != null and world_env.environment.sky != null:
		if world_env.environment.sky.sky_material is ShaderMaterial:
			_sky_mat = world_env.environment.sky.sky_material as ShaderMaterial
	_skyline_mats = PixelArtFactory.get_skyline_variants()
	_midground_mats = PixelArtFactory.get_midground_materials()


func get_active_biome_id() -> String:
	return _active_biome_id


func resolve_biome_id(pos: Vector3) -> String:
	if GameState.in_interior or pos.y <= -14.0:
		if GameState.current_interior_id == "tmart" or pos.y <= -28.0:
			return "tmart"
		return "clinic"
	if pos.y < -2.2:
		return "bunker"
	if pos.x < -34.0:
		return "outskirts"
	return "city"


func compute_target_profile(pos: Vector3) -> Dictionary:
	_ensure_profiles()
	var prof_src: Dictionary = _mobile_profiles if _is_mobile_active else _profiles
	_active_biome_id = resolve_biome_id(pos)
	if _active_biome_id == "bunker" or _active_biome_id == "tmart" or _active_biome_id == "clinic":
		return (prof_src[_active_biome_id] as Dictionary).duplicate()

	# Smooth spatial dusk blend as the player walks between Golden-Hour Outskirts and Rainy City
	var t_city := clampf((pos.x - OUTSKIRTS_BLEND_WEST_X) / (OUTSKIRTS_BLEND_EAST_X - OUTSKIRTS_BLEND_WEST_X), 0.0, 1.0)
	t_city = t_city * t_city * (3.0 - 2.0 * t_city)
	return _lerp_profile(prof_src["outskirts"], prof_src["city"], t_city)


func snap_to_pos(pos: Vector3) -> void:
	_refresh_material_refs()
	var desired := compute_target_profile(pos)
	_current = desired.duplicate()
	_current_quat = desired.get("dir_quat", Quaternion.IDENTITY)
	_initialized = true
	_apply_current()


func _process(delta: float) -> void:
	if world_env == null or world_env.environment == null:
		return
	var pos := target.global_position if target != null else Vector3(-12.0, 4.0, -0.3)
	if not _initialized:
		snap_to_pos(pos)
		return
	var desired := compute_target_profile(pos)
	var alpha := clampf(1.0 - exp(-BLEND_SPEED * delta), 0.0, 1.0)
	var next_prof := _lerp_profile(_current, desired, alpha)
	var next_quat := _current_quat.slerp(desired.get("dir_quat", Quaternion.IDENTITY), alpha)
	next_prof["dir_quat"] = next_quat
	if _is_mobile_active and _is_profile_converged(_current, next_prof, _current_quat, next_quat):
		return
	_current = next_prof
	_current_quat = next_quat
	_apply_current()


static func _is_profile_converged(a: Dictionary, b: Dictionary, qa: Quaternion, qb: Quaternion) -> bool:
	if qa.angle_to(qb) > 0.0005:
		return false
	for k_var in b.keys():
		var k: String = str(k_var)
		if k == "dir_quat":
			continue
		var va = a.get(k, null)
		var vb = b[k]
		if va == null:
			return false
		if vb is Color:
			var ca := va as Color
			var cb := vb as Color
			if absf(ca.r - cb.r) > 0.0005 or absf(ca.g - cb.g) > 0.0005 or absf(ca.b - cb.b) > 0.0005:
				return false
		elif vb is float or vb is int:
			if absf(float(va) - float(vb)) > 0.0005:
				return false
	return true


static func _lerp_profile(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out: Dictionary = {}
	for k_var in b.keys():
		var k: String = str(k_var)
		var va = a.get(k, b[k])
		var vb = b[k]
		if vb is Color:
			out[k] = (va as Color).lerp(vb as Color, t)
		elif vb is float or vb is int:
			out[k] = lerpf(float(va), float(vb), t)
		elif vb is Quaternion:
			out[k] = (va as Quaternion).slerp(vb as Quaternion, t)
		else:
			out[k] = vb
	return out


func _apply_current() -> void:
	if world_env != null and world_env.environment != null:
		var env := world_env.environment
		if _is_mobile_active:
			# CRITICAL (Godot 4.3): set fog_mode ONLY if needed and strictly BEFORE fog_density,
			# because Environment::set_fog_mode() resets fog_density to 1.0!
			env.fog_enabled = true
			if env.fog_mode != Environment.FOG_MODE_EXPONENTIAL:
				env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			env.fog_light_color = _current.get("fog_light_color", env.fog_light_color)
			env.fog_light_energy = float(_current.get("fog_light_energy", env.fog_light_energy))
			env.fog_density = float(_current.get("fog_density", env.fog_density))
			env.fog_height = float(_current.get("fog_height", 0.0))
			env.fog_height_density = float(_current.get("fog_height_density", 0.0))
			env.fog_aerial_perspective = float(_current.get("fog_aerial_perspective", 0.30))
			env.fog_sun_scatter = float(_current.get("fog_sun_scatter", 0.0))
			env.fog_sky_affect = float(_current.get("fog_sky_affect", env.fog_sky_affect))
			env.volumetric_fog_enabled = false
		else:
			env.fog_light_color = _current.get("fog_light_color", env.fog_light_color)
			env.fog_density = float(_current.get("fog_density", env.fog_density))
			env.fog_height_density = float(_current.get("fog_height_density", env.fog_height_density))
			env.fog_sky_affect = float(_current.get("fog_sky_affect", env.fog_sky_affect))
			env.volumetric_fog_albedo = _current.get("volumetric_fog_albedo", env.volumetric_fog_albedo)
			env.volumetric_fog_density = float(_current.get("volumetric_fog_density", env.volumetric_fog_density))
		env.ambient_light_color = _current.get("ambient_light_color", env.ambient_light_color)
		env.ambient_light_energy = float(_current.get("ambient_light_energy", env.ambient_light_energy))
		env.ambient_light_sky_contribution = float(_current.get("ambient_light_sky_contribution", 0.45))

	if dir_light != null:
		dir_light.light_color = _current.get("dir_light_color", dir_light.light_color)
		dir_light.light_energy = float(_current.get("dir_light_energy", dir_light.light_energy))
		dir_light.light_volumetric_fog_energy = float(_current.get("dir_light_volumetric_fog_energy", 0.0))
		dir_light.shadow_opacity = float(_current.get("dir_shadow_opacity", 1.0))
		dir_light.shadow_blur = float(_current.get("dir_shadow_blur", 1.0))
		var q: Quaternion = _current.get("dir_quat", Quaternion.IDENTITY)
		dir_light.basis = Basis(q)

	if _sky_mat != null:
		_sky_mat.set_shader_parameter("horizon_color", _current.get("horizon_color", Color("#1b344d")))
		_sky_mat.set_shader_parameter("mid_color", _current.get("mid_color", Color("#102236")))
		_sky_mat.set_shader_parameter("zenith_color", _current.get("zenith_color", Color("#081322")))
		_sky_mat.set_shader_parameter("smog_tint", _current.get("smog_tint", Color("#22415f")))
		_sky_mat.set_shader_parameter("searchlight_strength", float(_current.get("searchlight_strength", 0.26)))
		_sky_mat.set_shader_parameter("sun_glow_color", _current.get("sun_glow_color", Color("#ffb35c")))
		_sky_mat.set_shader_parameter("sun_glow_strength", float(_current.get("sun_glow_strength", 0.0)))
		_sky_mat.set_shader_parameter("sky_energy_multiplier", float(_current.get("sky_energy_multiplier", 0.94)))

	var haze_col: Color = _current.get("haze_color", Color("#182c42"))
	var win_energy: float = float(_current.get("skyline_window_energy", 0.20))
	for i in range(_skyline_mats.size()):
		var sm := _skyline_mats[i] as ShaderMaterial
		if sm != null:
			sm.set_shader_parameter("haze_color", haze_col)
			var is_far := (i >= 4)
			var base_scale := 0.55 if is_far else 1.0
			sm.set_shader_parameter("window_emission_energy", win_energy * base_scale)
	for m in _midground_mats:
		var mm := m as ShaderMaterial
		if mm != null:
			mm.set_shader_parameter("haze_color", haze_col)
