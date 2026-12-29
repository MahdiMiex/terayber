class_name PrologueLabBuilder
extends Node3D

## Builds the dedicated playable Prologue map — "ORBITAL LAB 04 // LAZARUS ESCAPE" (~128m, X: -4 .. +124):
## Sterile high-altitude orbital bio-lab visual identity contrasting sharply with rainy dark Sector 04:
##   - Matte ceramic-white & brushed titanium-silver modular bulkheads, clean gunmetal floor grates,
##     overhead cold-white linear lab strip lights (~6000K), ceiling ribs, insulated conduits, stencil decals.
##   - Reinforced panoramic deep-space / upper-atmosphere observation windows with starfield,
##     subtle nebula, orbital ring silhouette, and glowing atmospheric planet curvature far below.
##   - Beat 1 (X = 0..24):   Interactive Cryo-Pod LZ-00 breakout (player starts trapped inside frosted glass,
##                           2-hit crack & shatter + vapor burst) -> Cell Override Terminal -> crimson lockdown.
##   - Beat 2 (X = 24..68):  Security Wing Combat — Orlov silent RadioCommsBanner, upgraded frosted cryo-pods
##                           with ECG pulse screens & hoses, patrol trooper & guarding enforcer encounter.
##   - Beat 3 (X = 68..104): Forward-Flow Laser Bypass — ascent stairs, ladder & grapple anchor with yellow
##                           floor chevrons & lit upward arrows placed right BEFORE the laser barrier (X = 86),
##                           Junction Override Switch on catwalk right above -> drop straight into final sprint.
##   - Beat 4 (X = 104..122): Illuminated Elevated Glass Observation Control Room overlooking Exit Airlock,
##                           glowing server racks, telemetry consoles, warm-amber/crimson clinical strips,
##                           and clearly readable standing Director Orlov behind reinforced glass.

signal cell_override_activated
signal security_wing_entered
signal junction_override_activated
signal airlock_trap_triggered
signal checkpoint_reached(checkpoint_id: String, respawn_pos: Vector3)

const ENEMY_ENFORCER_SCRIPT := preload("res://src/entities/enemies/enemy_enforcer.gd")
const LADDER_SCRIPT := preload("res://src/world/ladder_3d.gd")
const PROLOGUE_INTERACTABLE_SCRIPT := preload("res://src/world/prologue_interactable.gd")

const HOLO_GLASS_SHADER := preload("res://shaders/spire_hologram_glass.gdshader")

const WORLD_MIN_X: float = -4.0
const WORLD_MAX_X: float = 123.5
const CATWALK_Y: float = 3.4
const ORIGIN_POD_POS: Vector3 = Vector3(2.4, 0.0, -0.35)
const ORIGIN_POD_EXIT_POS: Vector3 = Vector3(4.35, 0.05, -0.30)

var _world_root: Node3D
var _props_root: Node3D
var _entities_root: Node3D

# Materials
var _floor_mat_cell: ShaderMaterial
var _floor_mat_wing: ShaderMaterial
var _floor_mat_catwalk: ShaderMaterial
var _floor_mat_airlock: ShaderMaterial
var _bulkhead_mat_cell: ShaderMaterial
var _bulkhead_mat_wing: ShaderMaterial
var _bulkhead_mat_ctrl: ShaderMaterial
var _space_vista_mat: ShaderMaterial
var _window_glass_mat: ShaderMaterial
var _obs_glass_mat: ShaderMaterial
var _cryo_frosted_mat: ShaderMaterial
var _origin_pod_glass_mat: ShaderMaterial
var _cryo_fluid_mat: ShaderMaterial
var _bubble_card_mat: ShaderMaterial
var _ecg_normal_mat: ShaderMaterial
var _ecg_alert_mat: ShaderMaterial
var _hazard_amber_mat: ShaderMaterial
var _hazard_crimson_mat: ShaderMaterial
var _arrow_up_mat: ShaderMaterial
var _ceramic_white_mat: StandardMaterial3D
var _titanium_mat: StandardMaterial3D
var _brushed_steel_mat: StandardMaterial3D
var _dark_frame_mat: StandardMaterial3D
var _blast_door_mat: StandardMaterial3D
var _foreground_dark_mat: StandardMaterial3D
var _chrome_mat: StandardMaterial3D
var _hose_white_mat: StandardMaterial3D
var _copper_pipe_mat: StandardMaterial3D
var _light_cone_shader: Shader
var _cryo_silhouette_tex: Texture2D
var _orlov_tex_idle: Texture2D
var _orlov_tex_trigger: Texture2D

# Live animated & stateful elements
var _blast_gates: Dictionary = {}
var _cryo_specimens: Array[Dictionary] = []
var _surgical_arms: Array[Dictionary] = []
var _cell_lights: Array[Dictionary] = []
var _lockdown_beacons: Array[Dictionary] = []
var _escape_spotlights: Array[Node3D] = []
var _server_led_mats: Array[StandardMaterial3D] = []
var _laser_barrier_blocker: StaticBody3D = null
var _laser_barrier_beams: Array[MeshInstance3D] = []
var _laser_barrier_lights: Array[OmniLight3D] = []
var _laser_barrier_status_mats: Array[StandardMaterial3D] = []
var _laser_barrier_active: bool = true

# Interactive Beat 1 Origin Pod LZ-00 state
var _origin_pod_root: Node3D = null
var _origin_pod_front_glass: Node3D = null
var _origin_pod_label: Label3D = null
var _origin_pod_console_status: Label3D = null
var _origin_pod_seal_mat: StandardMaterial3D = null
var _origin_pod_light: OmniLight3D = null
var _origin_pod_vapor_burst: GPUParticles3D = null
var _origin_pod_ambient_mist: GPUParticles3D = null
var _origin_pod_hit_count: int = 0
var _origin_pod_shattered: bool = false
var _origin_pod_shake_timer: float = 0.0
var _flying_shards: Array[Dictionary] = []

var _cell_terminal: PrologueInteractable = null
var _junction_terminal: PrologueInteractable = null
var _guarding_enforcer_ref: EnemyEnforcer = null
var _guarding_enforcer_primed: bool = false
var _orlov_silhouette_root: Node3D = null
var _orlov_sprite: Sprite3D = null
var _orlov_right_arm: Node3D = null
var _orlov_purge_gesturing: bool = false
var _orlov_rim_light: OmniLight3D = null
var _orlov_trigger_light: OmniLight3D = null
var _orlov_visor_mat: StandardMaterial3D = null
var _airlock_emergency_light: OmniLight3D = null
var _airlock_blackout: bool = false
var _airlock_blackout_timer: float = 0.0

# Progression flags
var _lockdown_active: bool = false
var _lockdown_blend: float = 0.0
var _escape_sprint_active: bool = false
var _security_wing_triggered: bool = false
var _airlock_trapped: bool = false
var _checkpoint_flags: Dictionary = {}
var _fx_time: float = 0.0
var _alarm_pulse_timer: float = 0.0


func build_prologue_lab() -> Vector3:
	PixelArtFactory.ensure_initialized()

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_blast_gates.clear()
	_cryo_specimens.clear()
	_surgical_arms.clear()
	_cell_lights.clear()
	_lockdown_beacons.clear()
	_escape_spotlights.clear()
	_server_led_mats.clear()
	_laser_barrier_beams.clear()
	_laser_barrier_lights.clear()
	_laser_barrier_status_mats.clear()
	_flying_shards.clear()
	_laser_barrier_blocker = null
	_laser_barrier_active = true
	_origin_pod_root = null
	_origin_pod_front_glass = null
	_origin_pod_label = null
	_origin_pod_console_status = null
	_origin_pod_seal_mat = null
	_origin_pod_light = null
	_origin_pod_vapor_burst = null
	_origin_pod_ambient_mist = null
	_origin_pod_hit_count = 0
	_origin_pod_shattered = false
	_origin_pod_shake_timer = 0.0
	_cell_terminal = null
	_junction_terminal = null
	_guarding_enforcer_ref = null
	_guarding_enforcer_primed = false
	_orlov_silhouette_root = null
	_orlov_sprite = null
	_orlov_right_arm = null
	_orlov_purge_gesturing = false
	_orlov_rim_light = null
	_orlov_trigger_light = null
	_orlov_visor_mat = null
	_airlock_emergency_light = null
	_airlock_blackout = false
	_airlock_blackout_timer = 0.0
	_lockdown_active = false
	_lockdown_blend = 0.0
	_escape_sprint_active = false
	_security_wing_triggered = false
	_airlock_trapped = false
	_checkpoint_flags.clear()
	_fx_time = 0.0
	_alarm_pulse_timer = 0.0

	_world_root = Node3D.new()
	_world_root.name = "Architecture"
	add_child(_world_root)

	_props_root = Node3D.new()
	_props_root.name = "Props"
	add_child(_props_root)

	_entities_root = Node3D.new()
	_entities_root.name = "Entities"
	add_child(_entities_root)

	_init_materials()
	_build_deck_and_bounds()
	_build_beat1_containment_cell()
	_build_beat2_security_wing()
	_build_beat3_lockdown_obstacle()
	_build_beat4_observation_airlock()
	_build_atmosphere_and_foreground_parallax()

	# Spawn player trapped inside sealed cryo-pod LZ-00!
	return Vector3(ORIGIN_POD_POS.x, 0.05, ORIGIN_POD_POS.z)


func _load_tex(rel_path: String) -> Texture2D:
	var full := "res://assets/textures/prologue_lab/" + rel_path
	if ResourceLoader.exists(full):
		return ResourceLoader.load(full) as Texture2D
	return null


func _init_materials() -> void:
	# Load deterministic offline PBR maps & crisp pixel-art/cryo sprites
	var bh_albedo := _load_tex("prologue_bulkhead_albedo.png")
	var bh_normal := _load_tex("prologue_bulkhead_normal.png")
	var bh_rough := _load_tex("prologue_bulkhead_rough.png")
	var bh_metal := _load_tex("prologue_bulkhead_metal.png")

	var trim_albedo := _load_tex("prologue_titanium_trim_albedo.png")
	var trim_normal := _load_tex("prologue_titanium_trim_normal.png")
	var trim_rough := _load_tex("prologue_titanium_trim_rough.png")

	var gr_albedo := _load_tex("prologue_grate_floor_albedo.png")
	var gr_normal := _load_tex("prologue_grate_floor_normal.png")
	var gr_rough := _load_tex("prologue_grate_floor_rough.png")
	var gr_metal := _load_tex("prologue_grate_floor_metal.png")

	var bd_albedo := _load_tex("prologue_blast_door_albedo.png")
	var bd_normal := _load_tex("prologue_blast_door_normal.png")
	var bd_rough := _load_tex("prologue_blast_door_rough.png")

	_cryo_silhouette_tex = _load_tex("prologue_cryo_specimen_silhouette.png")
	_orlov_tex_idle = _load_tex("director_orlov_idle.png")
	_orlov_tex_trigger = _load_tex("director_orlov_trigger.png")

	# 1. Weathered Industrial Gunmetal Grate Floor Shader (Real PBR Albedo+Normal+Rough+Metal + Specular Edge Wear!)
	var grate_floor_sh := Shader.new()
	grate_floor_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : filter_linear_mipmap, repeat_enable;

uniform vec4 deck_tint : source_color = vec4(0.86, 0.91, 0.96, 1.0);
uniform vec4 accent_strip_color : source_color = vec4(0.68, 0.92, 1.0, 1.0);
uniform vec4 alert_strip_color : source_color = vec4(1.0, 0.16, 0.24, 1.0);
uniform float uv_scale = 0.42;
uniform float accent_energy : hint_range(0.0, 3.0) = 0.72;
uniform float alert_mix : hint_range(0.0, 1.0) = 0.0;
uniform float enable_lane_inlay : hint_range(0.0, 1.0) = 1.0;

varying vec3 v_wp;
varying vec3 v_wn;

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = abs(v_wn);
	float is_top = step(0.65, wn.y);
	vec2 wp = is_top > 0.5 ? v_wp.xz : vec2(v_wp.x + v_wp.z, v_wp.y);
	vec2 tuv = wp * uv_scale;

	vec3 alb = texture(albedo_tex, tuv).rgb * deck_tint.rgb;
	vec3 nrm = texture(normal_tex, tuv).rgb;
	float rgh = texture(rough_tex, tuv).r;
	float met = texture(metal_tex, tuv).r;

	// Subtle center walk-lane sheen & side floor guide strips (Z = -1.32 and Z = +0.76)
	float dist_lane = abs(v_wp.z + 0.28);
	float center_wear = (1.0 - smoothstep(0.45, 0.95, dist_lane)) * is_top * enable_lane_inlay;
	// Worn metallic polish down the center walkway so overhead lights & red beacons gleam cleanly
	rgh = clamp(rgh - center_wear * 0.09, 0.12, 0.90);
	alb *= (1.0 + center_wear * 0.10);

	float rail_back = 1.0 - smoothstep(0.016, 0.036, abs(v_wp.z + 1.32));
	float rail_front = 1.0 - smoothstep(0.016, 0.036, abs(v_wp.z - 0.76));
	float rail_dash = step(0.18, fract(v_wp.x * 0.36));
	float strip_mask = clamp((rail_back + rail_front) * rail_dash, 0.0, 1.0) * is_top * enable_lane_inlay;
	float groove = clamp((1.0 - smoothstep(0.036, 0.068, abs(v_wp.z + 1.32))) + (1.0 - smoothstep(0.036, 0.068, abs(v_wp.z - 0.76))), 0.0, 1.0) * (1.0 - strip_mask) * is_top * enable_lane_inlay;

	vec3 led_col = mix(accent_strip_color.rgb, alert_strip_color.rgb, alert_mix);
	float pulse = 0.86 + 0.14 * sin(TIME * (2.2 + alert_mix * 5.0) + v_wp.x * 0.28);

	alb = mix(alb, vec3(0.03, 0.04, 0.06), groove * 0.85);
	alb = mix(alb, led_col, strip_mask * 0.90);

	ALBEDO = alb;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.15;
	ROUGHNESS = clamp(mix(rgh, 0.20, strip_mask), 0.10, 0.92);
	METALLIC = clamp(mix(met, 0.15, groove + strip_mask), 0.08, 0.94);
	SPECULAR = 0.78;
	EMISSION = led_col * (strip_mask * accent_energy * (1.0 + alert_mix * 0.85) * pulse);
}
"""

	_floor_mat_cell = ShaderMaterial.new()
	_floor_mat_cell.shader = grate_floor_sh
	_floor_mat_cell.set_shader_parameter("albedo_tex", gr_albedo)
	_floor_mat_cell.set_shader_parameter("normal_tex", gr_normal)
	_floor_mat_cell.set_shader_parameter("rough_tex", gr_rough)
	_floor_mat_cell.set_shader_parameter("metal_tex", gr_metal)
	_floor_mat_cell.set_shader_parameter("deck_tint", Color("#98a8b8"))
	_floor_mat_cell.set_shader_parameter("accent_strip_color", Color("#9be8ff"))
	_floor_mat_cell.set_shader_parameter("alert_strip_color", Color("#ff243a"))
	_floor_mat_cell.set_shader_parameter("uv_scale", 0.42)
	_floor_mat_cell.set_shader_parameter("accent_energy", 0.72)
	_floor_mat_cell.set_shader_parameter("alert_mix", 0.0)
	_floor_mat_cell.set_shader_parameter("enable_lane_inlay", 1.0)

	_floor_mat_wing = _floor_mat_cell.duplicate() as ShaderMaterial
	_floor_mat_wing.set_shader_parameter("deck_tint", Color("#8c9cac"))

	_floor_mat_catwalk = _floor_mat_cell.duplicate() as ShaderMaterial
	_floor_mat_catwalk.set_shader_parameter("deck_tint", Color("#a2b2c0"))
	_floor_mat_catwalk.set_shader_parameter("uv_scale", 0.56)
	_floor_mat_catwalk.set_shader_parameter("enable_lane_inlay", 0.0)

	_floor_mat_airlock = _floor_mat_cell.duplicate() as ShaderMaterial
	_floor_mat_airlock.set_shader_parameter("deck_tint", Color("#7c8b9a"))
	_floor_mat_airlock.set_shader_parameter("accent_strip_color", Color("#8ae2ff"))
	_floor_mat_airlock.set_shader_parameter("alert_strip_color", Color("#ff2036"))
	_floor_mat_airlock.set_shader_parameter("alert_mix", 0.25)

	# 2. Modular Titanium/Ceramic Orbital Bulkhead PBR Shader (Real Albedo+Normal+Rough+Metal + Floor Grime + Status Strips)
	var orbital_wall_sh := Shader.new()
	orbital_wall_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_tex : filter_linear_mipmap, repeat_enable;

uniform vec4 panel_tint : source_color = vec4(0.84, 0.88, 0.92, 1.0);
uniform vec4 dado_tint : source_color = vec4(0.48, 0.55, 0.63, 1.0);
uniform vec4 strip_color : source_color = vec4(0.76, 0.94, 1.0, 1.0);
uniform vec4 alert_color : source_color = vec4(1.0, 0.16, 0.24, 1.0);
uniform float alert_mix : hint_range(0.0, 1.0) = 0.0;
uniform float strip_energy : hint_range(0.0, 3.0) = 0.85;
uniform float uv_scale_x = 0.22;
uniform float uv_scale_y = 0.24;
uniform float enable_status_strip : hint_range(0.0, 1.0) = 1.0;

varying vec3 v_wp;
varying vec3 v_wn;

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 wn = abs(v_wn);
	float is_wall = 1.0 - step(0.65, wn.y);
	float horiz = wn.x > 0.6 ? v_wp.z : v_wp.x;
	float vert = wn.y >= 0.65 ? v_wp.z : v_wp.y;

	vec2 tuv = vec2(horiz * uv_scale_x, vert * uv_scale_y);
	vec3 tex_alb = texture(albedo_tex, tuv).rgb;
	vec3 tex_nrm = texture(normal_tex, tuv).rgb;
	float tex_rgh = texture(rough_tex, tuv).r;
	float tex_met = texture(metal_tex, tuv).r;

	float lower_dado = (1.0 - smoothstep(1.38, 1.48, vert)) * is_wall;
	float upper_frieze = smoothstep(5.52, 5.64, vert) * is_wall;
	float metal_band = clamp(lower_dado + upper_frieze * 0.78, 0.0, 1.0);

	// Subtle real-world floor-trim grime & ambient scuff occlusion near floor Y=0..0.75
	float floor_grime = (1.0 - smoothstep(0.0, 0.75, vert)) * is_wall;

	vec3 col = tex_alb * mix(panel_tint.rgb, dado_tint.rgb, metal_band);
	col *= mix(1.0, 0.66, floor_grime * 0.72);

	// Recessed horizontal trim groove & linear LED status strip (cold-white -> crimson lockdown)
	float s_low = (1.0 - smoothstep(0.016, 0.034, abs(vert - 1.44))) * step(0.14, fract(horiz * 0.65)) * enable_status_strip * is_wall;
	float s_hi = (1.0 - smoothstep(0.020, 0.038, abs(vert - 5.58))) * step(0.12, fract(horiz * 0.50)) * enable_status_strip * is_wall;
	float led = clamp(s_low * 0.80 + s_hi, 0.0, 1.0);

	vec3 active_led = mix(strip_color.rgb, alert_color.rgb, alert_mix);
	float pulse = 0.88 + 0.12 * sin(TIME * (2.2 + alert_mix * 5.2) + horiz * 0.25);

	ALBEDO = mix(col, active_led, led * 0.92);
	NORMAL_MAP = tex_nrm;
	NORMAL_MAP_DEPTH = 1.08;
	METALLIC = clamp(mix(tex_met, max(tex_met, 0.68), metal_band) * (1.0 - floor_grime * 0.35), 0.06, 0.88);
	ROUGHNESS = clamp(tex_rgh + floor_grime * 0.22 - metal_band * 0.08, 0.16, 0.88);
	SPECULAR = 0.68;
	EMISSION = active_led * (led * strip_energy * (1.0 + alert_mix * 0.85) * pulse);
}
"""

	_bulkhead_mat_cell = ShaderMaterial.new()
	_bulkhead_mat_cell.shader = orbital_wall_sh
	_bulkhead_mat_cell.set_shader_parameter("albedo_tex", bh_albedo)
	_bulkhead_mat_cell.set_shader_parameter("normal_tex", bh_normal)
	_bulkhead_mat_cell.set_shader_parameter("rough_tex", bh_rough)
	_bulkhead_mat_cell.set_shader_parameter("metal_tex", bh_metal)
	_bulkhead_mat_cell.set_shader_parameter("panel_tint", Color("#aab8c6"))
	_bulkhead_mat_cell.set_shader_parameter("dado_tint", Color("#566474"))
	_bulkhead_mat_cell.set_shader_parameter("strip_color", Color("#a2e6ff"))
	_bulkhead_mat_cell.set_shader_parameter("alert_color", Color("#ff1e34"))
	_bulkhead_mat_cell.set_shader_parameter("alert_mix", 0.0)
	_bulkhead_mat_cell.set_shader_parameter("strip_energy", 0.85)
	_bulkhead_mat_cell.set_shader_parameter("uv_scale_x", 0.22)
	_bulkhead_mat_cell.set_shader_parameter("uv_scale_y", 0.24)
	_bulkhead_mat_cell.set_shader_parameter("enable_status_strip", 1.0)

	_bulkhead_mat_wing = _bulkhead_mat_cell.duplicate() as ShaderMaterial
	_bulkhead_mat_wing.set_shader_parameter("panel_tint", Color("#9eadbc"))
	_bulkhead_mat_wing.set_shader_parameter("dado_tint", Color("#4e5c6b"))

	_bulkhead_mat_ctrl = _bulkhead_mat_cell.duplicate() as ShaderMaterial
	_bulkhead_mat_ctrl.set_shader_parameter("panel_tint", Color("#8a9aa8"))
	_bulkhead_mat_ctrl.set_shader_parameter("dado_tint", Color("#404e5d"))
	_bulkhead_mat_ctrl.set_shader_parameter("strip_color", Color("#ffaa3c"))
	_bulkhead_mat_ctrl.set_shader_parameter("alert_color", Color("#ff2c42"))
	_bulkhead_mat_ctrl.set_shader_parameter("alert_mix", 0.35)
	_bulkhead_mat_ctrl.set_shader_parameter("strip_energy", 1.25)

	# 3. Triplanar Industrial PBR Standard Materials (Zero flat untextured greybox surfaces!)
	_ceramic_white_mat = StandardMaterial3D.new()
	_ceramic_white_mat.albedo_color = Color("#a8b6c4")
	_ceramic_white_mat.albedo_texture = bh_albedo
	_ceramic_white_mat.normal_enabled = bh_normal != null
	_ceramic_white_mat.normal_texture = bh_normal
	_ceramic_white_mat.normal_scale = 0.85
	_ceramic_white_mat.roughness_texture = bh_rough
	_ceramic_white_mat.metallic = 0.22
	_ceramic_white_mat.roughness = 0.85
	_ceramic_white_mat.uv1_triplanar = true
	_ceramic_white_mat.uv1_scale = Vector3(0.32, 0.32, 0.32)

	_titanium_mat = StandardMaterial3D.new()
	_titanium_mat.albedo_color = Color("#8f9fae")
	_titanium_mat.albedo_texture = trim_albedo
	_titanium_mat.normal_enabled = trim_normal != null
	_titanium_mat.normal_texture = trim_normal
	_titanium_mat.normal_scale = 1.05
	_titanium_mat.roughness_texture = trim_rough
	_titanium_mat.metallic = 0.78
	_titanium_mat.roughness = 0.88
	_titanium_mat.uv1_triplanar = true
	_titanium_mat.uv1_scale = Vector3(0.45, 0.45, 0.45)

	_brushed_steel_mat = StandardMaterial3D.new()
	_brushed_steel_mat.albedo_color = Color("#5a6876")
	_brushed_steel_mat.albedo_texture = trim_albedo
	_brushed_steel_mat.normal_enabled = trim_normal != null
	_brushed_steel_mat.normal_texture = trim_normal
	_brushed_steel_mat.normal_scale = 1.15
	_brushed_steel_mat.roughness_texture = trim_rough
	_brushed_steel_mat.metallic = 0.86
	_brushed_steel_mat.roughness = 0.82
	_brushed_steel_mat.uv1_triplanar = true
	_brushed_steel_mat.uv1_scale = Vector3(0.55, 0.55, 0.55)

	_dark_frame_mat = StandardMaterial3D.new()
	_dark_frame_mat.albedo_color = Color("#283340")
	_dark_frame_mat.albedo_texture = trim_albedo
	_dark_frame_mat.normal_enabled = trim_normal != null
	_dark_frame_mat.normal_texture = trim_normal
	_dark_frame_mat.normal_scale = 0.95
	_dark_frame_mat.roughness_texture = trim_rough
	_dark_frame_mat.metallic = 0.76
	_dark_frame_mat.roughness = 0.90
	_dark_frame_mat.uv1_triplanar = true
	_dark_frame_mat.uv1_scale = Vector3(0.50, 0.50, 0.50)

	_blast_door_mat = StandardMaterial3D.new()
	_blast_door_mat.albedo_color = Color("#aebbc8")
	_blast_door_mat.albedo_texture = bd_albedo
	_blast_door_mat.normal_enabled = bd_normal != null
	_blast_door_mat.normal_texture = bd_normal
	_blast_door_mat.normal_scale = 1.25
	_blast_door_mat.roughness_texture = bd_rough
	_blast_door_mat.metallic = 0.82
	_blast_door_mat.roughness = 0.86
	_blast_door_mat.uv1_triplanar = true
	_blast_door_mat.uv1_scale = Vector3(0.36, 0.36, 0.36)

	_foreground_dark_mat = StandardMaterial3D.new()
	_foreground_dark_mat.albedo_color = Color("#0c1118")
	_foreground_dark_mat.albedo_texture = trim_albedo
	_foreground_dark_mat.normal_enabled = trim_normal != null
	_foreground_dark_mat.normal_texture = trim_normal
	_foreground_dark_mat.normal_scale = 0.75
	_foreground_dark_mat.metallic = 0.72
	_foreground_dark_mat.roughness = 0.36
	_foreground_dark_mat.uv1_triplanar = true
	_foreground_dark_mat.uv1_scale = Vector3(0.45, 0.45, 0.45)

	_chrome_mat = StandardMaterial3D.new()
	_chrome_mat.albedo_color = Color("#c8d8e6")
	_chrome_mat.metallic = 0.96
	_chrome_mat.roughness = 0.12

	_hose_white_mat = StandardMaterial3D.new()
	_hose_white_mat.albedo_color = Color("#9aa8b4")
	_hose_white_mat.albedo_texture = trim_albedo
	_hose_white_mat.normal_enabled = trim_normal != null
	_hose_white_mat.normal_texture = trim_normal
	_hose_white_mat.normal_scale = 0.55
	_hose_white_mat.metallic = 0.24
	_hose_white_mat.roughness = 0.56
	_hose_white_mat.uv1_triplanar = true
	_hose_white_mat.uv1_scale = Vector3(0.8, 0.8, 0.8)

	_copper_pipe_mat = StandardMaterial3D.new()
	_copper_pipe_mat.albedo_color = Color("#b57340")
	_copper_pipe_mat.metallic = 0.86
	_copper_pipe_mat.roughness = 0.26

	# Subtle volumetric downward light-cone haze shader for overhead light coffers
	_light_cone_shader = Shader.new()
	_light_cone_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, fog_disabled;
uniform vec4 cone_color : source_color = vec4(0.76, 0.92, 1.0, 1.0);
uniform float cone_opacity : hint_range(0.0, 0.6) = 0.11;
void fragment() {
	// UV.y = 0 at top (fixture), 1 at bottom (floor)
	float v_fade = smoothstep(0.0, 0.14, UV.y) * pow(1.0 - UV.y, 1.65);
	float half_w = mix(0.24, 0.50, UV.y);
	float dx = abs(UV.x - 0.5) / max(half_w, 0.01);
	float h_fade = pow(clamp(1.0 - dx, 0.0, 1.0), 1.85);
	float a = v_fade * h_fade * cone_opacity;
	ALBEDO = cone_color.rgb * a;
	ALPHA = a;
}
"""

	# 4. High-Contrast Deep-Space / Upper-Atmosphere Orbital Vista Shader (fog_disabled so NEVER washed out!)
	var space_sh := Shader.new()
	space_sh.code = """
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, fog_disabled;

varying vec3 v_wp;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.52;
	for (int i = 0; i < 4; i++) {
		s += vnoise(p) * a;
		p = p * 2.06 + vec2(13.7, 7.3);
		a *= 0.5;
	}
	return s;
}

float star_layer(vec2 uv, float scale, float thresh, float radius) {
	vec2 g = uv * scale;
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float h = hash21(id);
	if (h < thresh) return 0.0;
	vec2 jitter = vec2(hash21(id + 11.3) - 0.5, hash21(id + 27.9) - 0.5) * 0.66;
	float d = length(f - jitter);
	float twinkle = 0.72 + 0.28 * sin(TIME * (1.4 + fract(h * 23.7) * 3.4) + h * 62.8);
	float core = smoothstep(radius, radius * 0.14, d);
	float halo = smoothstep(radius * 2.6, radius * 0.2, d) * 0.22;
	return (core + halo) * twinkle;
}

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 sky_uv = vec2(v_wp.x * 0.015, (v_wp.y - 1.55) / 3.95);

	// Deep obsidian-navy space void (razor-dark upper void so stars & atmosphere pop cleanly!)
	vec3 col = mix(vec3(0.002, 0.004, 0.012), vec3(0.005, 0.011, 0.028), smoothstep(0.90, 0.24, sky_uv.y));
	float neb = fbm(sky_uv * vec2(4.0, 2.8) + vec2(1.2, 0.3));
	float neb_band = smoothstep(0.56, 0.90, neb) * smoothstep(0.42, 0.96, sky_uv.y);
	col += vec3(0.022, 0.062, 0.135) * neb_band * 0.42;

	// Razor-sharp multi-size twinkling starfield (aspect-square world coords so stars are crisp pinpoints!)
	float star_zone = smoothstep(0.24, 0.42, sky_uv.y);
	vec2 star_uv = vec2(v_wp.x, v_wp.y - 1.55) * 0.25;
	float s_tiny = star_layer(star_uv + vec2(0.11, 0.23), 9.5, 0.855, 0.045);
	float s_med = star_layer(star_uv + vec2(4.71, 1.93), 5.2, 0.910, 0.042);
	float s_bright = star_layer(star_uv + vec2(8.33, 5.17), 2.8, 0.952, 0.036);
	vec3 star_tint = mix(vec3(0.76, 0.90, 1.0), vec3(1.0, 0.93, 0.80), hash21(floor(star_uv * 5.2)));
	col += (vec3(0.70, 0.86, 1.0) * s_tiny * 0.88 + star_tint * s_med * 1.25 + vec3(0.98, 0.99, 1.0) * s_bright * 1.65) * star_zone;

	// Distant crisp orbital ring silhouette with structural truss & blinking red/white nav lights
	float ring_curve = 0.77 - 0.13 * pow(sin(sky_uv.x * 1.80 + 0.42), 2.0);
	float ring_dist = abs(sky_uv.y - ring_curve);
	float ring_body = 1.0 - smoothstep(0.006, 0.015, ring_dist);
	float ring_rim = (1.0 - smoothstep(0.001, 0.005, abs(sky_uv.y - (ring_curve - 0.009))));
	float ring_truss = step(0.30, fract(v_wp.x * 0.85));
	col = mix(col, vec3(0.07, 0.11, 0.16), ring_body * (0.80 + 0.20 * ring_truss));
	col += vec3(0.26, 0.46, 0.64) * ring_rim * 0.55;

	float nav_id = floor(v_wp.x * 0.32);
	float nav_cell = fract(v_wp.x * 0.32);
	float nav_is_red = step(0.45, fract(nav_id * 0.5));
	float nav_blink = smoothstep(0.42, 0.95, sin(TIME * (2.4 + nav_is_red * 1.1) + nav_id * 1.9));
	float nav_dot = (1.0 - smoothstep(0.003, 0.013, ring_dist)) * (1.0 - smoothstep(0.015, 0.055, abs(nav_cell - 0.5)));
	vec3 nav_col = mix(vec3(0.96, 0.98, 1.0), vec3(1.0, 0.18, 0.26), nav_is_red);
	col += nav_col * nav_dot * nav_blink * 1.55;

	// Clean thin glowing cyan-blue planetary atmosphere arc far below over dark nightside curvature
	float planet_x = fract(sky_uv.x * 0.56 + 0.18) * 2.0 - 1.0;
	float horizon_y = 0.27 - 0.14 * (planet_x * planet_x);
	float h_diff = sky_uv.y - horizon_y;

	float atmo_outer = exp(-max(h_diff, 0.0) * 24.0) * step(-0.025, h_diff);
	float atmo_rim = exp(-abs(h_diff) * 48.0);
	col += vec3(0.08, 0.48, 0.92) * atmo_outer * 0.72;
	col += vec3(0.48, 0.90, 1.0) * atmo_rim * 1.08;

	if (h_diff < 0.0) {
		float depth_p = clamp(-h_diff / 0.34, 0.0, 1.0);
		vec2 cloud_uv = vec2(sky_uv.x * 8.0 + TIME * 0.007, depth_p * 5.5);
		float clouds = fbm(cloud_uv);
		float wisp = fbm(cloud_uv * 2.2 + vec2(3.4, -1.2));
		vec3 ocean_col = mix(vec3(0.015, 0.065, 0.16), vec3(0.005, 0.014, 0.038), depth_p);
		vec3 cloud_col = mix(vec3(0.32, 0.58, 0.78), vec3(0.09, 0.18, 0.30), depth_p);
		float cloud_mask = smoothstep(0.44, 0.78, clouds * 0.72 + wisp * 0.28);
		vec3 planet_col = mix(ocean_col, cloud_col, cloud_mask * 0.78);
		float city_n = hash21(floor(vec2(sky_uv.x * 96.0, depth_p * 44.0)));
		float city_glow = step(0.952, city_n) * (1.0 - cloud_mask) * smoothstep(0.12, 0.65, depth_p);
		planet_col += vec3(1.0, 0.64, 0.24) * city_glow * 0.68;
		planet_col = mix(planet_col, vec3(0.46, 0.88, 1.0), exp(-depth_p * 12.5) * 0.82);
		col = planet_col;
	}

	ALBEDO = col;
}
"""
	_space_vista_mat = ShaderMaterial.new()
	_space_vista_mat.shader = space_sh

	# 5. Clean Reinforced Space Window Glass (fog_disabled, razor-clear view of deep obsidian space!)
	var win_glass_sh := Shader.new()
	win_glass_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx, fog_disabled;
void fragment() {
	float diag = smoothstep(0.44, 0.50, fract(UV.x * 1.4 + UV.y * 0.65)) * (1.0 - smoothstep(0.50, 0.56, fract(UV.x * 1.4 + UV.y * 0.65)));
	float edge = max(1.0 - smoothstep(0.0, 0.06, min(UV.x, 1.0 - UV.x)), 1.0 - smoothstep(0.0, 0.07, min(UV.y, 1.0 - UV.y)));
	ALBEDO = vec3(0.58, 0.84, 1.0);
	ALPHA = clamp(0.018 + diag * 0.032 + edge * 0.11, 0.015, 0.16);
	METALLIC = 0.22;
	ROUGHNESS = 0.05;
	SPECULAR = 0.95;
}
"""
	_window_glass_mat = ShaderMaterial.new()
	_window_glass_mat.shader = win_glass_sh

	# 6. Beat 4 Observation Deck Glass (clear clinical reinforced glass so Orlov reads unmistakably!)
	_obs_glass_mat = ShaderMaterial.new()
	_obs_glass_mat.shader = HOLO_GLASS_SHADER
	_obs_glass_mat.set_shader_parameter("tint_color", Color(0.55, 0.80, 0.92, 0.09))
	_obs_glass_mat.set_shader_parameter("rim_color", Color(0.76, 0.94, 1.0, 1.0))
	_obs_glass_mat.set_shader_parameter("scanline_strength", 0.06)
	_obs_glass_mat.set_shader_parameter("grid_strength", 0.05)
	_obs_glass_mat.set_shader_parameter("emission_scale", 0.10)

	# 7. Frosted Semi-Opaque Cryo-Pod Glass & Interactive Crackable LZ-00 Glass
	var frosted_sh := Shader.new()
	frosted_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

uniform vec4 frost_tint : source_color = vec4(0.74, 0.91, 0.97, 0.44);
uniform vec4 rim_color : source_color = vec4(0.84, 0.97, 1.0, 1.0);
uniform float crack_level : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.53);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void fragment() {
	float ndv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float fres = pow(1.0 - clamp(ndv, 0.0, 1.0), 2.1);

	// Frosted icy cryo-condensation micro-grain (heavier at top/bottom caps, clearer band in middle)
	float frost_n = vnoise(UV * vec2(26.0, 34.0)) * 0.65 + vnoise(UV * vec2(68.0, 84.0)) * 0.35;
	float cap_frost = smoothstep(0.28, 0.0, UV.y) + smoothstep(0.72, 1.0, UV.y);
	float frost_mask = clamp(0.32 + frost_n * 0.34 + cap_frost * 0.48, 0.0, 1.0);
	float tick = (1.0 - smoothstep(0.010, 0.024, abs(fract(UV.y * 8.0) - 0.5))) * step(0.88, fract(UV.x * 2.0));

	// Procedural radial spiderweb glass fracture overlay when crack_level > 0 (Hit 1!)
	float crack_mask = 0.0;
	if (crack_level > 0.01) {
		vec2 p = UV - vec2(0.50, 0.52);
		float r = length(p);
		float ang = atan(p.y, p.x);
		float radial_wobble = (vnoise(vec2(ang * 3.5, r * 14.0)) - 0.5) * 0.24;
		float spokes = abs(sin((ang + radial_wobble) * 7.0));
		float spoke_line = (1.0 - smoothstep(0.015, 0.055, spokes)) * (1.0 - smoothstep(0.05, 0.58, r));
		float ring1 = 1.0 - smoothstep(0.008, 0.022, abs(r - 0.14 - radial_wobble * 0.14));
		float ring2 = 1.0 - smoothstep(0.007, 0.020, abs(r - 0.29 + radial_wobble * 0.16));
		float center_star = 1.0 - smoothstep(0.01, 0.09, r);
		crack_mask = clamp((spoke_line + ring1 * 0.85 + ring2 * 0.72 + center_star) * crack_level, 0.0, 1.0);
	}

	vec3 col = mix(frost_tint.rgb, rim_color.rgb, clamp(fres * 0.72 + frost_mask * 0.25 + tick * 0.4, 0.0, 1.0));
	col = mix(col, vec3(0.98, 1.0, 1.0), crack_mask * 0.95);
	float alpha = clamp(frost_tint.a * (0.68 + frost_mask * 0.55) + fres * 0.36 + crack_mask * 0.55, 0.22, 0.92);

	ALBEDO = col;
	ALPHA = alpha;
	METALLIC = 0.08;
	ROUGHNESS = clamp(0.32 + frost_n * 0.28 - crack_mask * 0.18, 0.08, 0.72);
	SPECULAR = 0.38;
	EMISSION = rim_color.rgb * (fres * 0.16 + tick * 0.20) + vec3(0.92, 0.98, 1.0) * (crack_mask * 0.95);
}
"""
	_cryo_frosted_mat = ShaderMaterial.new()
	_cryo_frosted_mat.shader = frosted_sh
	_cryo_frosted_mat.set_shader_parameter("frost_tint", Color(0.68, 0.86, 0.94, 0.44))
	_cryo_frosted_mat.set_shader_parameter("rim_color", Color(0.84, 0.96, 1.0, 1.0))
	_cryo_frosted_mat.set_shader_parameter("crack_level", 0.0)

	_origin_pod_glass_mat = ShaderMaterial.new()
	_origin_pod_glass_mat.shader = frosted_sh
	_origin_pod_glass_mat.set_shader_parameter("frost_tint", Color(0.68, 0.86, 0.95, 0.28))
	_origin_pod_glass_mat.set_shader_parameter("rim_color", Color(0.84, 0.96, 1.0, 1.0))
	_origin_pod_glass_mat.set_shader_parameter("crack_level", 0.0)

	# Soft misty pale-cyan cryo suspension glow (replacing raw neon green cylinder!)
	var cryo_fluid_sh := Shader.new()
	cryo_fluid_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
uniform vec4 deep_col : source_color = vec4(0.16, 0.34, 0.42, 1.0);
uniform vec4 glow_col : source_color = vec4(0.52, 0.82, 0.92, 1.0);
void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 1.8);
	float shimmer = 0.92 + 0.08 * sin(UV.y * 16.0 - TIME * 1.4 + UV.x * 6.28318);
	vec3 col = mix(deep_col.rgb, glow_col.rgb, 0.38 + UV.y * 0.22 + rim * 0.40);
	ALBEDO = col;
	ALPHA = clamp(0.16 + rim * 0.24, 0.14, 0.42);
	ROUGHNESS = 0.20;
	METALLIC = 0.04;
	EMISSION = glow_col.rgb * ((0.18 + rim * 0.28) * shimmer);
}
"""
	_cryo_fluid_mat = ShaderMaterial.new()
	_cryo_fluid_mat.shader = cryo_fluid_sh

	# Rising cryo micro-bubbles
	var bubble_sh := Shader.new()
	bubble_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
uniform vec4 bubble_col : source_color = vec4(0.84, 0.97, 1.0, 0.82);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float rim = smoothstep(0.45, 0.86, r) * (1.0 - smoothstep(0.86, 1.0, r));
	float spec = 1.0 - smoothstep(0.08, 0.34, length(p - vec2(-0.28, -0.28)));
	ALBEDO = mix(bubble_col.rgb, vec3(1.0), spec * 0.80);
	ALPHA = clamp((rim * 0.78 + spec * 0.88 + (1.0 - r) * 0.18) * bubble_col.a, 0.0, 0.90);
}
"""
	_bubble_card_mat = ShaderMaterial.new()
	_bubble_card_mat.shader = bubble_sh

	# 8. Animated ECG / Vital-Sign Pulse Monitor Shader (normal green/cyan vs red flatline/erratic!)
	var ecg_sh := Shader.new()
	ecg_sh.code = """
shader_type spatial;
render_mode unshaded, cull_back;

uniform vec4 line_color : source_color = vec4(0.28, 0.96, 0.82, 1.0);
uniform vec4 bg_color : source_color = vec4(0.03, 0.08, 0.11, 1.0);
uniform float is_alert = 0.0;

void fragment() {
	float gx = 1.0 - smoothstep(0.015, 0.04, abs(fract(UV.x * 6.0) - 0.5));
	float gy = 1.0 - smoothstep(0.02, 0.05, abs(fract(UV.y * 4.0) - 0.5));
	float grid = max(gx, gy) * 0.14;

	float sx = fract(UV.x - TIME * (is_alert > 0.5 ? 0.55 : 0.35));
	float wave = 0.5;
	if (is_alert > 0.5) {
		// Erratic neural wipe spike -> flatline drop
		float spike = exp(-pow((sx - 0.22) * 32.0, 2.0)) * 0.34 - exp(-pow((sx - 0.27) * 36.0, 2.0)) * 0.26;
		wave = 0.50 + spike * step(0.35, sin(TIME * 3.8));
	} else {
		// Clean periodic QRS heartbeat pulse
		float p_bump = exp(-pow((sx - 0.30) * 24.0, 2.0)) * 0.06;
		float q_dip = -exp(-pow((sx - 0.42) * 44.0, 2.0)) * 0.08;
		float r_spike = exp(-pow((sx - 0.47) * 52.0, 2.0)) * 0.34;
		float s_dip = -exp(-pow((sx - 0.52) * 46.0, 2.0)) * 0.14;
		float t_bump = exp(-pow((sx - 0.66) * 18.0, 2.0)) * 0.10;
		wave = 0.46 + p_bump + q_dip + r_spike + s_dip + t_bump;
	}

	float dist = abs(UV.y - wave);
	float trace = 1.0 - smoothstep(0.014, 0.042, dist);
	float glow = (1.0 - smoothstep(0.02, 0.11, dist)) * 0.38;
	float sweep_fade = smoothstep(0.0, 0.14, sx) * (1.0 - smoothstep(0.92, 1.0, sx));
	vec3 col = bg_color.rgb + line_color.rgb * (grid + (trace + glow) * (0.45 + 0.55 * sweep_fade));
	ALBEDO = col;
}
"""
	_ecg_normal_mat = ShaderMaterial.new()
	_ecg_normal_mat.shader = ecg_sh
	_ecg_normal_mat.set_shader_parameter("line_color", Color("#32f2cc"))
	_ecg_normal_mat.set_shader_parameter("bg_color", Color("#07151c"))
	_ecg_normal_mat.set_shader_parameter("is_alert", 0.0)

	_ecg_alert_mat = ShaderMaterial.new()
	_ecg_alert_mat.shader = ecg_sh
	_ecg_alert_mat.set_shader_parameter("line_color", Color("#ff3048"))
	_ecg_alert_mat.set_shader_parameter("bg_color", Color("#1a070c"))
	_ecg_alert_mat.set_shader_parameter("is_alert", 1.0)

	# 9. Diagonal Yellow/Black & Crimson/Black Hazard Chevrons
	var hazard_sh := Shader.new()
	hazard_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec4 stripe_color : source_color = vec4(0.95, 0.76, 0.14, 1.0);
uniform vec4 dark_color : source_color = vec4(0.07, 0.08, 0.10, 1.0);
uniform float stripe_freq = 3.0;
varying vec3 v_wp;
void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float diag = fract((v_wp.x + v_wp.y + v_wp.z) * stripe_freq);
	float stripe = smoothstep(0.45, 0.49, diag) * (1.0 - smoothstep(0.95, 0.99, diag));
	ALBEDO = mix(dark_color.rgb, stripe_color.rgb, stripe);
	METALLIC = mix(0.45, 0.18, stripe);
	ROUGHNESS = mix(0.42, 0.48, stripe);
	EMISSION = stripe_color.rgb * (stripe * 0.22);
}
"""
	_hazard_amber_mat = ShaderMaterial.new()
	_hazard_amber_mat.shader = hazard_sh
	_hazard_amber_mat.set_shader_parameter("stripe_color", Color("#f2c228"))
	_hazard_amber_mat.set_shader_parameter("dark_color", Color("#11151b"))
	_hazard_amber_mat.set_shader_parameter("stripe_freq", 2.9)

	_hazard_crimson_mat = ShaderMaterial.new()
	_hazard_crimson_mat.shader = hazard_sh
	_hazard_crimson_mat.set_shader_parameter("stripe_color", Color("#e83448"))
	_hazard_crimson_mat.set_shader_parameter("dark_color", Color("#140d12"))
	_hazard_crimson_mat.set_shader_parameter("stripe_freq", 2.9)

	# 10. Animated Lit Upward Chevron Arrow Shader (Beat 3 Forward Ascent Guidance!)
	var arrow_sh := Shader.new()
	arrow_sh.code = """
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec4 arrow_col : source_color = vec4(1.0, 0.80, 0.18, 1.0);
uniform vec4 bg_col : source_color = vec4(0.08, 0.11, 0.15, 1.0);
void fragment() {
	// Flip UV.y so 0 is bottom and 1 is top on BoxMesh front face -> crisp UPWARD chevrons ^^^
	float uy = 1.0 - UV.y;
	float cx = abs(UV.x - 0.5);
	float scroll_y = fract(uy * 2.5 - TIME * 1.55);
	float peak_y = 0.72 - cx * 1.35;
	float chev = (1.0 - smoothstep(0.06, 0.12, abs(scroll_y - peak_y))) * step(cx, 0.36);
	float border = max(1.0 - smoothstep(0.0, 0.05, min(UV.x, 1.0 - UV.x)), 1.0 - smoothstep(0.0, 0.04, min(UV.y, 1.0 - UV.y)));
	ALBEDO = mix(bg_col.rgb, arrow_col.rgb * 1.35, clamp(chev + border * 0.45, 0.0, 1.0));
}
"""
	_arrow_up_mat = ShaderMaterial.new()
	_arrow_up_mat.shader = arrow_sh


# ==============================================================================
# CORE DECK, CEILING RIBS, CONDUITS, SPACE VISTA & DEPTH BOUNDS (X = -4 .. +124)
# ==============================================================================

func _build_deck_and_bounds() -> void:
	# Clean gunmetal & brushed-titanium floor decks for each beat
	_create_solid_block("PrologueFloorCell", Vector3(29.0, 0.8, 7.2), Vector3(9.5, -0.4, -0.2), _floor_mat_cell)
	_create_solid_block("PrologueFloorWing", Vector3(81.0, 0.8, 7.2), Vector3(64.5, -0.4, -0.2), _floor_mat_wing)
	_create_solid_block("PrologueFloorAirlock", Vector3(22.0, 0.8, 7.4), Vector3(115.0, -0.4, -0.2), _floor_mat_airlock)

	# Rear mechanical deck apron & front under-deck fascia (strictly below Y=0)
	_create_visual_box("PrologueRearApron", Vector3(134.0, 0.30, 3.8), Vector3(60.0, -0.10, -5.0), _brushed_steel_mat)
	_create_visual_box("PrologueFrontFascia", Vector3(136.0, 1.4, 0.55), Vector3(60.0, -0.82, 3.65), _dark_frame_mat)

	# Overhead sterile white ceiling canopy & brushed-titanium structural arch ribs (Z <= +1.4)
	_create_visual_box("PrologueCeilingSpan", Vector3(136.0, 0.55, 9.6), Vector3(60.0, 9.5, -3.4), _ceramic_white_mat)
	var arch_trim := _make_emissive_mat(Color("#e8f8ff"), Color("#d2f0ff"), 0.82)
	for rx in range(-2, 124, 8):
		_create_visual_box("PrologueCeilingRib_%d" % rx, Vector3(0.56, 0.86, 9.2), Vector3(float(rx), 8.95, -3.2), _titanium_mat)
		_create_visual_box("PrologueCeilingFlange_%d" % rx, Vector3(0.84, 0.14, 8.8), Vector3(float(rx), 8.48, -3.2), _brushed_steel_mat)
		var haunch := _create_visual_box("PrologueHaunch_%d" % rx, Vector3(0.44, 2.05, 0.54), Vector3(float(rx), 7.82, -5.05), _titanium_mat)
		haunch.rotation_degrees.x = 34.0
		var trim := _create_visual_box("PrologueArchTrim_%d" % rx, Vector3(0.08, 0.05, 6.2), Vector3(float(rx), 8.39, -2.5), arch_trim)
		trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Continuous insulated overhead conduit runs (thermal-white cryo lines + brushed steel + copper)
	_build_overhead_conduit_run(-3.0, 22.0, 7.25, -4.35, false)
	_build_overhead_conduit_run(25.0, 102.0, 7.30, -4.40, false)
	_build_overhead_conduit_run(105.0, 122.0, 7.40, -4.55, true)

	# Continuous recessed Deep-Space & Planetary Curvature Panorama Backdrop behind Beats 1-3 windows!
	var space_pane := _create_visual_box("OrbitalSpaceVistaBackdrop", Vector3(110.0, 4.9, 0.12), Vector3(50.0, 3.55, -6.85), _space_vista_mat)
	space_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Split rear sterile white modular bulkheads cleanly around Panoramic Space Windows!
	# Beat 1 (X = -4..24): Panoramic window at X = 6.2..15.2
	_build_windowed_rear_wall(-4.0, 24.0, _bulkhead_mat_cell, [Vector2(6.2, 15.2)], "Cell")
	# Beats 2-3 (X = 24..104.5): Panoramic windows at 29.5..39.5, 47.5..57.5, 69.5..78.5, 91.5..100.5
	_build_windowed_rear_wall(24.0, 104.5, _bulkhead_mat_wing, [
		Vector2(29.5, 39.5),
		Vector2(47.5, 57.5),
		Vector2(69.5, 78.5),
		Vector2(91.5, 100.5),
	], "Wing")

	# Depth corridor bounds & west/east sealed bulkheads
	var bounds := StaticBody3D.new()
	bounds.name = "PrologueDepthBounds"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	_world_root.add_child(bounds)
	_add_collider_box(bounds, Vector3(136.0, 14.0, 0.4), Vector3(60.0, 6.0, -2.02))
	_add_collider_box(bounds, Vector3(136.0, 14.0, 0.4), Vector3(60.0, 6.0, 1.25))
	_add_collider_box(bounds, Vector3(1.0, 14.0, 8.0), Vector3(WORLD_MIN_X - 0.5, 6.0, -0.3))
	_add_collider_box(bounds, Vector3(1.0, 14.0, 8.0), Vector3(WORLD_MAX_X + 0.5, 6.0, -0.3))

	_create_visual_box("PrologueWestBulkhead", Vector3(1.6, 10.2, 9.2), Vector3(WORLD_MIN_X - 0.8, 5.0, -3.2), _bulkhead_mat_cell)
	_create_visual_box("PrologueEastBulkhead", Vector3(1.6, 10.2, 9.2), Vector3(WORLD_MAX_X + 0.8, 5.0, -3.2), _bulkhead_mat_wing)


func _build_windowed_rear_wall(x_min: float, x_max: float, wall_mat: Material, windows: Array[Vector2], tag: String) -> void:
	var span := x_max - x_min
	var mid_x := (x_min + x_max) * 0.5
	# Lower sterile dado wall (Y = 0.0 .. 1.65) and Upper header wall (Y = 5.45 .. 9.6)
	_create_visual_box("%sLowerWall" % tag, Vector3(span, 1.65, 1.2), Vector3(mid_x, 0.825, -5.6), wall_mat)
	_create_visual_box("%sUpperWall" % tag, Vector3(span, 4.15, 1.2), Vector3(mid_x, 7.525, -5.6), wall_mat)
	_create_visual_box("%sDadoRail" % tag, Vector3(span, 0.14, 0.24), Vector3(mid_x, 1.56, -4.92), _titanium_mat)
	_create_visual_box("%sFriezeRail" % tag, Vector3(span, 0.16, 0.26), Vector3(mid_x, 5.52, -4.92), _titanium_mat)

	var cursor := x_min
	var wi := 0
	for win in windows:
		var wx0 := win.x
		var wx1 := win.y
		if wx0 > cursor + 0.05:
			var pw := wx0 - cursor
			_create_visual_box("%sMidPier_%d" % [tag, wi], Vector3(pw, 3.84, 1.2), Vector3((cursor + wx0) * 0.5, 3.55, -5.6), wall_mat)
		_build_panoramic_space_window(wx0, wx1, 1.65, 5.45, -5.08, "%sWin_%d" % [tag, wi])
		cursor = wx1
		wi += 1
	if x_max > cursor + 0.05:
		var pw_end := x_max - cursor
		_create_visual_box("%sMidPier_End" % tag, Vector3(pw_end, 3.84, 1.2), Vector3((cursor + x_max) * 0.5, 3.55, -5.6), wall_mat)


func _build_panoramic_space_window(x0: float, x1: float, y0: float, y1: float, z_face: float, prefix: String) -> void:
	var w := x1 - x0
	var h := y1 - y0
	var cx := (x0 + x1) * 0.5
	var cy := (y0 + y1) * 0.5
	var root := Node3D.new()
	root.name = "PanoramicSpaceWindow_" + prefix
	root.position = Vector3(cx, cy, z_face)
	_world_root.add_child(root)

	# Heavy chamfered brushed-titanium viewport frame + deep recess reveal casing
	_create_visual_box("FrameBot", Vector3(w + 0.36, 0.24, 1.50), Vector3(0.0, -h * 0.5 + 0.06, -0.60), _titanium_mat, root)
	_create_visual_box("FrameTop", Vector3(w + 0.36, 0.24, 1.50), Vector3(0.0, h * 0.5 - 0.06, -0.60), _titanium_mat, root)
	_create_visual_box("FrameLeft", Vector3(0.28, h, 1.50), Vector3(-w * 0.5 + 0.10, 0.0, -0.60), _titanium_mat, root)
	_create_visual_box("FrameRight", Vector3(0.28, h, 1.50), Vector3(w * 0.5 - 0.10, 0.0, -0.60), _titanium_mat, root)
	_create_visual_box("InnerLipBot", Vector3(w - 0.10, 0.08, 0.32), Vector3(0.0, -h * 0.5 + 0.18, 0.10), _dark_frame_mat, root)
	_create_visual_box("InnerLipTop", Vector3(w - 0.10, 0.08, 0.32), Vector3(0.0, h * 0.5 - 0.18, 0.10), _dark_frame_mat, root)

	# Structural reinforced vertical mullions (2 angled space-station ribs)
	var m_count := 2 if w >= 8.0 else 1
	for mi in range(m_count):
		var frac := float(mi + 1) / float(m_count + 1)
		var mx := -w * 0.5 + w * frac
		_create_visual_box("Mullion_%d" % mi, Vector3(0.16, h - 0.24, 0.36), Vector3(mx, 0.0, -0.05), _brushed_steel_mat, root)
		_create_visual_box("MullionCap_%d" % mi, Vector3(0.10, h - 0.30, 0.10), Vector3(mx, 0.0, 0.14), _dark_frame_mat, root)

	# Clean orbital safety handrail bar along lower viewport sill
	var rail := _create_cylinder("ViewportHandrail", 0.032, w - 0.20, Vector3(0.0, -h * 0.5 + 0.42, 0.34), Vector3(0.0, 0.0, 90.0), _chrome_mat, root, 8)
	rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Transparent glazed viewport pane
	var glass := _create_visual_box("ViewportGlass", Vector3(w - 0.24, h - 0.28, 0.04), Vector3(0.0, 0.0, -0.10), _window_glass_mat, root)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ==============================================================================
# BEAT 1: CONTAINMENT CELL & INTERACTIVE CRYO-POD LZ-00 BREAKOUT (X = 0 .. +24)
# ==============================================================================

func _build_beat1_containment_cell() -> void:
	for px in [-2.5, 5.8, 15.6, 20.6]:
		_build_wall_pilaster(px, -4.92, 8.6, false)

	_build_wall_diagnostic_console(2.2, -4.82, Color("#38d8f0"))
	_build_wall_diagnostic_console(18.2, -4.82, Color("#ffae42"))

	# Focused cold-white overhead light pools casting readable thriller shadows
	_build_shiftable_light_coffer(2.6, 8.22, -0.55, 4.4, Color("#dcefff"), Color("#c4ecff"), 3.25, 13.5, false, true, false)
	_build_shiftable_light_coffer(11.2, 8.22, -0.55, 4.4, Color("#dcefff"), Color("#c4ecff"), 2.75, 13.0, false, false, false)
	_build_shiftable_light_coffer(19.4, 8.22, -0.55, 4.4, Color("#dcefff"), Color("#c4ecff"), 2.95, 13.0, false, true, false)

	# Crisp orbital stencil decals painted directly onto sterile white bulkheads
	_spawn_stencil_decal("Stencil_OrbitalLab", "ORBITAL LAB 04", "LAZARUS BIO-RESEARCH STATION // HIGH ORBIT", Vector3(1.5, 6.45, -4.96), Color("#1b2633"), Color("#2c9ec0"))
	_spawn_stencil_decal("Stencil_CryoBay", "CRYO BAY", "SUBJECT CONTAINMENT DECK 01", Vector3(10.7, 6.45, -4.96), Color("#1b2633"), Color("#2c9ec0"))
	_spawn_stencil_decal("Stencil_Containment", "CONTAINMENT", "BULKHEAD 01 // OVERRIDE REQUIRED", Vector3(18.5, 6.45, -4.96), Color("#1b2633"), Color("#d9821e"))

	# Interactive Sealed Cryo-Pod LZ-00 right in the playable lane (player spawns inside!)
	_spawn_interactive_origin_cryo_pod(ORIGIN_POD_POS)

	# Upgraded background specimen pods flanking the space window
	_spawn_lazarus_cryo_pod(Vector3(17.5, 0.0, -3.75), 1, 17)

	# Articulated robotic surgical arms overhead
	_build_robotic_surgical_arm(Vector3(4.8, 8.35, -3.05), 4.8)
	_build_robotic_surgical_arm(Vector3(14.5, 8.35, -3.10), 14.5)

	# Lockdown warning beacons (dormant cool-white -> rotating high-contrast crimson on breach!)
	_build_lockdown_beacon(Vector3(5.8, 6.25, -4.55), 0.0)
	_build_lockdown_beacon(Vector3(20.6, 6.25, -4.55), 1.4)

	_build_floor_hazard_strip(16.2, -1.18, 2.2, 0.55, false)
	_build_floor_hazard_strip(21.4, -0.30, 0.78, 3.1, false)
	_build_floor_hazard_strip(24.6, -0.30, 0.78, 3.1, false)

	# Cell Override Terminal ([E] or [Q] works cleanly, RAM cost 0)
	_cell_terminal = PROLOGUE_INTERACTABLE_SCRIPT.new() as PrologueInteractable
	_cell_terminal.name = "CellOverrideTerminal"
	_props_root.add_child(_cell_terminal)
	_cell_terminal.setup_terminal(
		"cell_override",
		Vector3(16.2, 0.0, -1.18),
		"CELL OVERRIDE TERMINAL",
		"OVERRIDE BULKHEAD",
		"HACK CELL LOCK",
		"LOCKDOWN BREACHED — BULKHEAD 01 OPEN",
		Color("#f2a628"),
		Color("#2ef08a"),
		0
	)
	_cell_terminal.activated.connect(_on_cell_override_activated)

	# Industrial Double-Leaf Metallic Blast Door at X = +23.0
	_spawn_blast_gate("gate_cell", 23.0, "BULKHEAD 01", false, false)


# ==============================================================================
# BEAT 2: SECURITY WING COMBAT (X = +24 .. +68)
# ==============================================================================

func _build_beat2_security_wing() -> void:
	for px in [28.6, 40.4, 46.6, 58.4, 66.2]:
		_build_wall_pilaster(px, -4.92, 8.6, false)

	_build_wall_diagnostic_console(43.5, -4.82, Color("#38d8f0"))
	_build_wall_diagnostic_console(62.2, -4.82, Color("#e89a28"))

	# Focused security wing light pools with 2 subtly flickering damaged ceiling strips (X = 42, 64)!
	_build_shiftable_light_coffer(30.0, 8.22, -0.55, 4.6, Color("#d8ecff"), Color("#c0e8ff"), 2.85, 13.5, false, true, false)
	_build_shiftable_light_coffer(42.0, 8.22, -0.55, 4.6, Color("#cfe8ff"), Color("#b2e2ff"), 2.70, 13.5, true, false, false)
	_build_shiftable_light_coffer(54.0, 8.22, -0.55, 4.6, Color("#d8ecff"), Color("#c0e8ff"), 2.85, 13.5, false, true, false)
	_build_shiftable_light_coffer(64.0, 8.22, -0.55, 4.6, Color("#cfe8ff"), Color("#b2e2ff"), 2.65, 13.5, true, false, false)

	_spawn_stencil_decal("Stencil_SecWing", "CONTAINMENT", "SECURITY WING // CRYO CORRIDOR 02", Vector3(34.5, 6.45, -4.96), Color("#1b2633"), Color("#2c9ec0"))
	_spawn_stencil_decal("Stencil_CryoRow", "CRYO BAY 02", "SPECIMEN ARCHIVE LZ-02 // LZ-05", Vector3(52.5, 6.45, -4.96), Color("#1b2633"), Color("#2c9ec0"))
	_spawn_stencil_decal("Stencil_MaintAhead", "MAINTENANCE", "BYPASS & AIRLOCK ACCESS ->", Vector3(63.2, 6.45, -4.96), Color("#1b2633"), Color("#d9821e"))

	# Upgraded Cryo-Pods LZ-02 .. LZ-05 positioned cleanly beside solid piers so space windows stay clear!
	_spawn_lazarus_cryo_pod(Vector3(26.8, 0.0, -3.75), 2, 26)
	_spawn_lazarus_cryo_pod(Vector3(43.2, 0.0, -3.75), 3, 43)
	_spawn_lazarus_cryo_pod(Vector3(60.5, 0.0, -3.75), 4, 60)
	_spawn_lazarus_cryo_pod(Vector3(64.2, 0.0, -3.75), 5, 64)
	_build_robotic_surgical_arm(Vector3(34.5, 8.35, -3.05), 34.5)
	_build_robotic_surgical_arm(Vector3(52.0, 8.35, -3.10), 52.0)

	# Clean sterile medical equipment carts/crates (Z <= -2.6, zero path obstruction)
	for prop_x in [29.2, 46.8, 62.5]:
		_create_visual_box("LabCrate_%d" % int(prop_x), Vector3(1.50, 0.98, 0.88), Vector3(prop_x, 0.49, -2.78), _ceramic_white_mat)
		_create_visual_box("LabCrateLid_%d" % int(prop_x), Vector3(1.58, 0.14, 0.94), Vector3(prop_x, 1.04, -2.78), _titanium_mat)
		_create_visual_box("LabCrateTrim_%d" % int(prop_x), Vector3(1.52, 0.08, 0.04), Vector3(prop_x, 0.72, -2.33), _hazard_amber_mat)

	for bx in [28.6, 46.6, 66.2]:
		_build_lockdown_beacon(Vector3(bx, 6.25, -4.55), bx * 0.15)

	# === ENCOUNTER 1 (X = 39.5): Solo Patrol Trooper ===
	var e1 := _spawn_prologue_enforcer(Vector3(39.5, 0.0, -0.3), "syndicate_enforcer", "LAZARUS PATROL TROOPER", 56.0, 10.0)
	if e1 != null:
		e1.name = "ProloguePatrolTrooper"
		e1.set_patrol_bounds(30.5, 46.5, -1.55, 0.80)

	# === ENCOUNTER 2 (X = 56.0 & 61.5): Pair featuring a Guarding Enforcer ===
	var e2a := _spawn_prologue_enforcer(Vector3(56.0, 0.0, -0.55), "pistol_gunner", "SECURITY BATON UNIT", 50.0, 9.0)
	if e2a != null:
		e2a.name = "PrologueSecurityUnit"
		e2a.set_patrol_bounds(49.5, 66.0, -1.55, 0.80)

	var e2b := _spawn_prologue_enforcer(Vector3(61.5, 0.0, 0.10), "syndicate_enforcer", "AEGIS GUARD ENFORCER", 66.0, 11.0)
	if e2b != null:
		e2b.name = "PrologueGuardingEnforcer"
		e2b.set_patrol_bounds(50.5, 66.5, -1.55, 0.80)
		_guarding_enforcer_ref = e2b


# ==============================================================================
# BEAT 3: SMOOTH FORWARD-FLOW LASER BYPASS & ESCAPE SPRINT (X = +68 .. +104)
# ==============================================================================

func _build_beat3_lockdown_obstacle() -> void:
	for px in [68.8, 79.2, 90.6, 101.2]:
		_build_wall_pilaster(px, -4.92, 8.6, px >= 90.0)

	_build_shiftable_light_coffer(74.0, 8.22, -0.55, 4.6, Color("#d8ecff"), Color("#c2eaff"), 2.80, 13.5, false, false, false)
	_build_shiftable_light_coffer(84.5, 8.22, -0.55, 4.6, Color("#d8ecff"), Color("#c2eaff"), 2.85, 13.5, false, true, false)
	_build_shiftable_light_coffer(95.5, 8.22, -0.55, 4.6, Color("#d8ecff"), Color("#c2eaff"), 2.70, 13.5, false, false, false)

	_spawn_stencil_decal("Stencil_MaintBypass", "BYPASS ROUTE", "CATWALK ASCEND -> JUNCTION OVERRIDE", Vector3(74.2, 6.45, -4.96), Color("#1b2633"), Color("#e0981c"))
	_spawn_stencil_decal("Stencil_ExitAirlock", "EXIT AIRLOCK", "ORBITAL DROP POD ACCESS ->", Vector3(96.0, 6.45, -4.96), Color("#1b2633"), Color("#d6283c"))

	# === UPPER MAINTENANCE CATWALK (X = 78.5 .. 91.5, Y = 3.4) ===
	# Directly overlooking and straddling the laser barrier at X = 86.0!
	_create_solid_block("MaintenanceCatwalkDeck", Vector3(13.0, 0.22, 2.30), Vector3(85.0, CATWALK_Y - 0.11, -0.82), _floor_mat_catwalk)
	var lip_m := _make_emissive_mat(Color("#f4c430"), Color("#f2a820"), 1.25)
	var c_lip := _create_visual_box("MaintenanceCatwalkLip", Vector3(13.0, 0.08, 0.08), Vector3(85.0, CATWALK_Y - 0.11, 0.34), lip_m)
	c_lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c_rail := _create_visual_box("MaintenanceCatwalkGlass", Vector3(13.0, 0.90, 0.05), Vector3(85.0, CATWALK_Y + 0.48, -1.94), _window_glass_mat)
	c_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box("MaintenanceCatwalkBar", Vector3(13.0, 0.07, 0.09), Vector3(85.0, CATWALK_Y + 0.94, -1.94), _titanium_mat)

	for cx in [79.2, 84.5, 90.8]:
		_create_visual_box("CatCol_%d" % int(cx * 10), Vector3(0.24, CATWALK_Y - 0.12, 0.24), Vector3(cx, (CATWALK_Y - 0.12) * 0.5, -1.85), _titanium_mat)
		_create_visual_box("CatColBase_%d" % int(cx * 10), Vector3(0.42, 0.42, 0.42), Vector3(cx, 0.21, -1.85), _dark_frame_mat)

	# === FORWARD-FLOW ASCENT RIGHT BEFORE THE LASER BARRIER (Zero Backtracking!) ===
	# Stairs: X = 73.5 -> 78.5 right in front of the laser barrier at X = 86.0
	_build_walkable_stairs("MaintenanceWestStairs", 73.5, 78.5, 0.0, CATWALK_Y, -0.82)
	# Fast east descent stairs after the barrier (X = 95.8 -> 91.5), or players can drop straight down past X = 86.5!
	_build_walkable_stairs("MaintenanceEastStairs", 95.8, 91.5, 0.0, CATWALK_Y, -0.82)
	# Wall ladder directly beside stair landing & before barrier (X = 80.5)
	_spawn_ladder(80.5, 0.0, CATWALK_Y, -0.82, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "MAINTENANCE CATWALK",
		"bracket_depth": 0.45
	})
	# Grapple anchor directly in forward approach arc (X = 81.2, Y = 6.0)
	_build_grapple_anchor(Vector3(81.2, 6.0, -0.35))

	# Unmistakable painted yellow floor chevrons leading straight into the stair ascent
	_build_floor_hazard_strip(71.2, -0.55, 1.8, 1.35, false)
	_build_floor_hazard_strip(73.1, -0.78, 1.1, 1.65, false)
	# Lit animated upward directional arrow boards right at stair approach & ladder!
	_build_lit_upward_arrow_sign("UpArrow_Stairs", Vector3(75.4, 2.05, -2.02), Vector2(0.95, 1.45))
	_build_lit_upward_arrow_sign("UpArrow_Ladder", Vector3(81.55, 1.85, -1.96), Vector2(0.82, 1.25))

	# === FULL-HEIGHT LASER BARRIER AT X = +86.0 (Visible right ahead of the stairs!) ===
	_build_full_height_laser_barrier(86.0)
	_build_floor_hazard_strip(84.6, -0.30, 0.72, 3.1, true)
	_build_floor_hazard_strip(87.4, -0.30, 0.72, 3.1, true)

	# === JUNCTION OVERRIDE SWITCH ON UPPER CATWALK RIGHT ABOVE/BESIDE BARRIER (X = +84.4, Y = 3.4) ===
	_junction_terminal = PROLOGUE_INTERACTABLE_SCRIPT.new() as PrologueInteractable
	_junction_terminal.name = "JunctionOverrideSwitch"
	_props_root.add_child(_junction_terminal)
	_junction_terminal.setup_terminal(
		"junction_override",
		Vector3(84.4, CATWALK_Y, -1.10),
		"JUNCTION OVERRIDE SWITCH",
		"DROP LASER BARRIER",
		"HACK JUNCTION RELAY",
		"LASER BARRIER DROPPED — SPRINT TO AIRLOCK!",
		Color("#f2a628"),
		Color("#2ef08a"),
		0
	)
	_junction_terminal.activated.connect(_on_junction_override_activated)

	# Rear lockdown flashing beacons & sweeping crimson emergency spotlights
	for bx in [68.8, 79.2, 90.6, 101.2]:
		_build_lockdown_beacon(Vector3(bx, 6.25, -4.55), bx * 0.22)
	for sx in [76.5, 94.0]:
		_build_sweeping_alert_spotlight(Vector3(sx, 8.15, -1.25), sx * 0.17)

	# === FINAL SECURITY INTERCEPT BEFORE AIRLOCK (X = +97.2) ===
	var e3 := _spawn_prologue_enforcer(Vector3(97.2, 0.0, -0.3), "skater_dasher", "AEGIS INTERCEPTOR", 52.0, 10.0)
	if e3 != null:
		e3.name = "PrologueFinalInterceptor"
		e3.set_patrol_bounds(88.5, 103.2, -1.55, 0.80)


# ==============================================================================
# BEAT 4: ILLUMINATED ELEVATED GLASS CONTROL ROOM & EXIT AIRLOCK (X = 104 .. 122)
# ==============================================================================

func _build_beat4_observation_airlock() -> void:
	# Rear airlock bulkhead framing the wide elevated glass Observation Control Room (X = 108.4..118.6, Y = 2.65..6.15)
	_create_visual_box("AirlockRearLowerWall", Vector3(20.0, 2.65, 1.2), Vector3(114.0, 1.325, -4.6), _bulkhead_mat_wing)
	_create_visual_box("AirlockRearUpperWall", Vector3(20.0, 3.45, 1.2), Vector3(114.0, 7.875, -4.6), _bulkhead_mat_wing)
	_create_visual_box("AirlockRearSideL", Vector3(4.6, 3.60, 1.2), Vector3(106.3, 4.40, -4.6), _bulkhead_mat_wing)
	_create_visual_box("AirlockRearSideR", Vector3(5.6, 3.60, 1.2), Vector3(121.2, 4.40, -4.6), _bulkhead_mat_wing)

	for px in [108.2, 118.8]:
		_build_wall_pilaster(px, -3.95, 8.5, true)

	# Heavy brushed-titanium observation deck window frame & clean mullions
	_create_visual_box("ObsFrameBottom", Vector3(10.8, 0.30, 0.80), Vector3(113.5, 2.68, -4.22), _titanium_mat)
	_create_visual_box("ObsFrameTop", Vector3(10.8, 0.32, 0.80), Vector3(113.5, 6.12, -4.22), _titanium_mat)
	_create_visual_box("ObsFrameTrimBot", Vector3(10.4, 0.08, 0.84), Vector3(113.5, 2.86, -4.16), _dark_frame_mat)
	_create_visual_box("ObsFrameTrimTop", Vector3(10.4, 0.08, 0.84), Vector3(113.5, 5.94, -4.16), _dark_frame_mat)
	for mx in [111.0, 116.0]:
		_create_visual_box("ObsMullion_%d" % int(mx * 10), Vector3(0.14, 3.22, 0.30), Vector3(mx, 4.40, -4.18), _brushed_steel_mat)

	# Clear reinforced observation glass overlooking the airlock
	var obs_glass := _create_visual_box("ObservationTintedGlass", Vector3(10.2, 3.16, 0.06), Vector3(113.5, 4.40, -4.14), _obs_glass_mat)
	obs_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# === ILLUMINATED ELEVATED CONTROL ROOM INTERIOR (Z = -4.2 .. -7.8) ===
	_create_visual_box("ObsBoothBackWall", Vector3(11.4, 4.2, 0.4), Vector3(113.5, 4.45, -7.65), _bulkhead_mat_ctrl)
	_create_visual_box("ObsBoothSideL", Vector3(0.4, 4.2, 3.6), Vector3(108.0, 4.45, -5.9), _bulkhead_mat_ctrl)
	_create_visual_box("ObsBoothSideR", Vector3(0.4, 4.2, 3.6), Vector3(119.0, 4.45, -5.9), _bulkhead_mat_ctrl)
	_create_visual_box("ObsBoothFloor", Vector3(11.2, 0.25, 3.6), Vector3(113.5, 2.55, -5.9), _brushed_steel_mat)
	_create_visual_box("ObsBoothCeiling", Vector3(11.2, 0.25, 3.6), Vector3(113.5, 6.28, -5.9), _ceramic_white_mat)

	# Warm-amber & crimson clinical overhead light strips inside the Control Room
	var amber_strip_m := _make_emissive_mat(Color("#ffd68a"), Color("#ff9c32"), 2.2)
	var crimson_strip_m := _make_emissive_mat(Color("#ff6a78"), Color("#ff243c"), 1.9)
	for lx in [-3.1, 0.0, 3.1]:
		var sm := amber_strip_m if absf(lx) < 1.0 else crimson_strip_m
		var strip := _create_visual_box("CtrlOverheadStrip_%d" % int(lx * 10), Vector3(2.4, 0.08, 0.24), Vector3(113.5 + lx, 6.10, -5.55), sm)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Bright warm-amber clinical interior fill lights (makes Control Room pop dramatically without white blowout!)
	for ilx in [110.8, 113.5, 116.2]:
		var ctrl_l := OmniLight3D.new()
		ctrl_l.light_color = Color("#ffad58") if absf(ilx - 113.5) < 0.5 else Color("#ff4a58")
		ctrl_l.light_energy = 2.0 if absf(ilx - 113.5) < 0.5 else 1.5
		ctrl_l.omni_range = 8.0
		ctrl_l.light_volumetric_fog_energy = 0.16
		ctrl_l.position = Vector3(ilx, 5.45, -5.85)
		_world_root.add_child(ctrl_l)

	# Flanking Glowing Server Racks inside Control Room
	for rack_x in [109.3, 110.35, 116.65, 117.7]:
		_build_control_room_server_rack(Vector3(rack_x, 2.68, -6.95))

	# Large central illuminated orbital telemetry tactical display behind Orlov (crisp contrast silhouette backdrop!)
	var scr_frame := _create_visual_box("ObsCenterDisplayBezel", Vector3(4.6, 2.10, 0.14), Vector3(113.5, 4.42, -7.35), _dark_frame_mat)
	scr_frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tactical_sh := Shader.new()
	tactical_sh.code = """
shader_type spatial;
render_mode unshaded, cull_back;
void fragment() {
	vec2 p = UV - 0.5;
	float gx = 1.0 - smoothstep(0.012, 0.028, abs(fract(UV.x * 10.0) - 0.5));
	float gy = 1.0 - smoothstep(0.015, 0.032, abs(fract(UV.y * 6.0) - 0.5));
	float grid = max(gx, gy) * 0.25;
	float r = length(p * vec2(1.8, 1.0));
	float ring1 = 1.0 - smoothstep(0.008, 0.022, abs(r - 0.28));
	float ring2 = 1.0 - smoothstep(0.008, 0.022, abs(r - 0.44));
	float scan = 0.85 + 0.15 * sin(UV.y * 80.0 - TIME * 4.0);
	vec3 bg = mix(vec3(0.42, 0.14, 0.08), vec3(0.68, 0.30, 0.12), exp(-r * 2.4));
	vec3 col = (bg + vec3(1.0, 0.62, 0.24) * (grid + ring1 * 0.75 + ring2 * 0.55)) * scan;
	ALBEDO = col;
}
"""
	var tactical_mat := ShaderMaterial.new()
	tactical_mat.shader = tactical_sh
	var scr_panel := _create_visual_box("ObsCenterDisplayGlow", Vector3(4.32, 1.82, 0.05), Vector3(113.5, 4.42, -7.27), tactical_mat)
	scr_panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var scr_bar := _create_visual_box("ObsCenterDisplayHeader", Vector3(4.20, 0.14, 0.04), Vector3(113.5, 5.18, -7.23), crimson_strip_m)
	scr_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Angled Telemetry Operator Consoles directly along the front glass sill
	var cons_cyan := _make_emissive_mat(Color("#7af4ff"), Color("#38dcff"), 1.35)
	var cons_amber := _make_emissive_mat(Color("#ffd274"), Color("#ff9e2c"), 1.45)
	for cx in [-2.4, 0.0, 2.4]:
		_create_visual_box("CtrlConsoleBase_%d" % int(cx * 10), Vector3(1.95, 0.78, 0.62), Vector3(113.5 + cx, 3.06, -4.62), _dark_frame_mat)
		var desk := _create_visual_box("CtrlConsoleTop_%d" % int(cx * 10), Vector3(1.90, 0.08, 0.68), Vector3(113.5 + cx, 3.48, -4.65), _titanium_mat)
		desk.rotation_degrees.x = -18.0
		var disp := _create_visual_box("CtrlConsoleScreen_%d" % int(cx * 10), Vector3(1.55, 0.05, 0.34), Vector3(113.5 + cx, 3.54, -4.66), cons_amber if absf(cx) < 0.5 else cons_cyan)
		disp.rotation_degrees.x = -18.0
		disp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# === CLEARLY READABLE STANDING FIGURE OF DIRECTOR ORLOV BEHIND THE GLASS ===
	_build_orlov_observation_figure(Vector3(113.5, 2.68, -5.28))

	# Airlock Lower Console directly below the observation glass
	_create_visual_box("AirlockConsoleBase", Vector3(4.6, 1.05, 0.85), Vector3(113.5, 0.525, -3.35), _titanium_mat)
	var console_top := _create_visual_box("AirlockConsoleDeck", Vector3(4.5, 0.12, 0.96), Vector3(113.5, 1.08, -3.28), _dark_frame_mat)
	console_top.rotation_degrees.x = 12.0
	var console_glow := _create_visual_box("AirlockConsoleReadout", Vector3(3.8, 0.05, 0.24), Vector3(113.5, 1.16, -3.20), crimson_strip_m)
	console_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_spawn_stencil_decal("Stencil_Airlock", "EXIT AIRLOCK", "OBSERVATION DECK // CONTAINMENT PURGE CHAMBER", Vector3(113.5, 6.82, -3.96), Color("#1b2633"), Color("#d6283c"))

	_build_floor_hazard_strip(106.2, -0.30, 0.78, 3.1, false)
	_build_floor_hazard_strip(119.4, -0.30, 0.78, 3.1, true)

	# Airlock main overhead light coffer (blacks out dramatically on Beat 4 lock!) & emergency beacons
	_build_shiftable_light_coffer(113.5, 8.22, -0.55, 4.8, Color("#dceeff"), Color("#c6ecff"), 2.85, 13.0, false, true, true)
	_build_lockdown_beacon(Vector3(108.2, 6.25, -3.65), 0.7)
	_build_lockdown_beacon(Vector3(118.8, 6.25, -3.65), 2.3)

	# Low crimson emergency deck glow that activates when Beat 4 airlock main lights cut out!
	_airlock_emergency_light = OmniLight3D.new()
	_airlock_emergency_light.name = "AirlockBlackoutCrimsonGlow"
	_airlock_emergency_light.light_color = Color("#ff1e34")
	_airlock_emergency_light.light_energy = 0.0
	_airlock_emergency_light.omni_range = 10.5
	_airlock_emergency_light.light_volumetric_fog_energy = 0.55
	_airlock_emergency_light.position = Vector3(113.5, 1.85, 0.85)
	_world_root.add_child(_airlock_emergency_light)

	# Rear Airlock Blast Door (X = 104.5): starts OPEN, SLAMS SHUT on Beat 4!
	_spawn_blast_gate("gate_airlock_rear", 104.5, "AIRLOCK 04", true, false)
	unlock_and_open_blast_gate("gate_airlock_rear", true)

	# Front Exit Airlock Blast Door (X = 121.0): sealed shut!
	_spawn_blast_gate("gate_airlock_exit", 121.0, "EXIT AIRLOCK", false, false)


func _build_control_room_server_rack(pos: Vector3) -> void:
	var rack := Node3D.new()
	rack.name = "CtrlServerRack_%d" % int(pos.x * 10)
	rack.position = pos
	_world_root.add_child(rack)
	_create_visual_box("RackBody", Vector3(0.82, 2.75, 0.68), Vector3(0.0, 1.375, 0.0), _dark_frame_mat, rack)
	_create_visual_box("RackTrimT", Vector3(0.86, 0.10, 0.72), Vector3(0.0, 2.76, 0.0), _titanium_mat, rack)
	for row in range(6):
		var is_red := (row == 1 or row == 4)
		var lcol := Color("#ff384c") if is_red else (Color("#ffbe48") if row % 2 == 0 else Color("#4cf0ff"))
		var lmat := _make_emissive_mat(lcol.lightened(0.2), lcol, 1.65)
		_server_led_mats.append(lmat)
		var strip := _create_visual_box("RackLED_%d" % row, Vector3(0.62, 0.06, 0.04), Vector3(0.0, 0.45 + float(row) * 0.38, 0.35), lmat, rack)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_orlov_observation_figure(pos: Vector3) -> void:
	## Crisp, high-detail pixel-art sprite of Director Orlov standing behind the illuminated
	## Control Room glass looking down at the player (matching game pixel-art aesthetic, zero boxy primitives!).
	var root := Node3D.new()
	root.name = "DirectorOrlovObservationFigure"
	root.position = pos
	_world_root.add_child(root)
	_orlov_silhouette_root = root
	_orlov_right_arm = null

	_orlov_sprite = Sprite3D.new()
	_orlov_sprite.name = "DirectorOrlovSprite3D"
	_orlov_sprite.texture = _orlov_tex_idle
	_orlov_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_orlov_sprite.pixel_size = 0.0172
	_orlov_sprite.centered = true
	_orlov_sprite.shaded = false
	_orlov_sprite.double_sided = true
	_orlov_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_orlov_sprite.alpha_scissor_threshold = 0.08
	_orlov_sprite.modulate = Color("#f6fbff")
	_orlov_sprite.position = Vector3(0.0, 1.38, 0.0)
	root.add_child(_orlov_sprite)

	# Dramatic warm-amber/crimson rim light backlighting the Control Room behind Orlov
	_orlov_rim_light = OmniLight3D.new()
	_orlov_rim_light.light_color = Color("#ff8444")
	_orlov_rim_light.light_energy = 4.2
	_orlov_rim_light.omni_range = 9.0
	_orlov_rim_light.light_volumetric_fog_energy = 0.36
	_orlov_rim_light.position = Vector3(0.0, 2.05, -1.25)
	root.add_child(_orlov_rim_light)

	# Subtle cyan telemetry console uplight on glass & booth sill
	var front_glint := OmniLight3D.new()
	front_glint.light_color = Color("#74eaff")
	front_glint.light_energy = 1.65
	front_glint.omni_range = 4.8
	front_glint.light_volumetric_fog_energy = 0.14
	front_glint.position = Vector3(0.0, 1.35, 0.72)
	root.add_child(front_glint)

	# Crimson holo-trigger flare light that activates when Orlov raises his arm to initiate purge!
	_orlov_trigger_light = OmniLight3D.new()
	_orlov_trigger_light.light_color = Color("#ff243c")
	_orlov_trigger_light.light_energy = 0.0
	_orlov_trigger_light.omni_range = 5.5
	_orlov_trigger_light.light_volumetric_fog_energy = 0.32
	_orlov_trigger_light.position = Vector3(0.75, 1.92, 0.42)
	root.add_child(_orlov_trigger_light)


# ==============================================================================
# INTERACTIVE BEAT 1 ORIGIN CRYO-POD LZ-00 (SEALED -> CRACKED -> SHATTERED!)
# ==============================================================================

func _spawn_interactive_origin_cryo_pod(pos: Vector3) -> void:
	var pod := Node3D.new()
	pod.name = "InteractiveOriginCryoPod_LZ00"
	pod.position = pos
	pod.add_to_group("spire_cryo_pods")
	_world_root.add_child(pod)
	_origin_pod_root = pod

	# Low flush floor plinth (player stands cleanly at Y=0.05 without floating!)
	_create_cylinder("PodPlinthBase", 1.06, 0.10, Vector3(0.0, -0.01, 0.0), Vector3.ZERO, _dark_frame_mat, pod, 20)
	_create_cylinder("PodPlinthRing", 0.96, 0.05, Vector3(0.0, 0.04, 0.0), Vector3.ZERO, _titanium_mat, pod, 20)

	# Overhead heavy brushed-titanium mechanical cap (high above player's head, Y=3.20..4.15)
	_create_cylinder("PodTopCollar", 0.88, 0.14, Vector3(0.0, 3.24, 0.0), Vector3.ZERO, _dark_frame_mat, pod, 20)
	_create_cylinder("PodTopCap", 0.98, 0.36, Vector3(0.0, 3.50, 0.0), Vector3.ZERO, _titanium_mat, pod, 20)
	_create_cylinder("PodTopDome", 0.66, 0.22, Vector3(0.0, 3.78, 0.0), Vector3.ZERO, _brushed_steel_mat, pod, 16)

	# Pressurized coolant hoses arching cleanly from top cap back to rear wall manifold
	for hx in [-0.36, 0.36]:
		var hose_v := _create_cylinder("OriginHoseVert_%d" % int(hx * 100), 0.062, 1.85, Vector3(hx, 4.45, -0.55), Vector3(-28.0, 0.0, 0.0), _hose_white_mat, pod, 8)
		var hose_h := _create_cylinder("OriginHoseRun_%d" % int(hx * 100), 0.062, 3.80, Vector3(hx, 5.10, -2.55), Vector3(90.0, 0.0, 0.0), _hose_white_mat, pod, 8)
		hose_v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hose_h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Red emergency containment LED rings (sleek torus rings instead of solid pancake discs!)
	_origin_pod_seal_mat = _make_emissive_mat(Color("#ff465c"), Color("#ff1e38"), 2.2)
	for sy_name in [["PodBottomSeal", 0.08], ["PodTopSeal", 3.16]]:
		var ring_mi := MeshInstance3D.new()
		ring_mi.name = str(sy_name[0])
		var tm := TorusMesh.new()
		tm.inner_radius = 0.76
		tm.outer_radius = 0.84
		tm.rings = 24
		tm.ring_segments = 8
		ring_mi.mesh = tm
		ring_mi.material_override = _origin_pod_seal_mat
		ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring_mi.position = Vector3(0.0, float(sy_name[1]), 0.0)
		pod.add_child(ring_mi)

	# Rear curved armored cradle shell (strictly behind player at Z < -0.58 so player walks right out cleanly!)
	for si in range(5):
		var ang := deg_to_rad(200.0 + float(si) * 35.0)
		var panel := _create_visual_box("PodRearShell_%d" % si, Vector3(0.50, 3.06, 0.09), Vector3(cos(ang) * 0.78, 1.60, sin(ang) * 0.78), _titanium_mat, pod)
		panel.rotation.y = -ang + PI * 0.5
	# Two rear structural tie rods (never blocking forward/+X exit!)
	for ang_deg in [145.0, 215.0, 325.0]:
		var a := deg_to_rad(ang_deg)
		_create_cylinder("OriginTieRod_%d" % int(ang_deg), 0.038, 3.16, Vector3(cos(a) * 0.84, 1.62, sin(a) * 0.84), Vector3.ZERO, _chrome_mat, pod, 8)

	# === FRONT SEALED FROSTED-GLASS CURVED SHELL (CRACKS ON HIT 1, SHATTERS ON HIT 2!) ===
	_origin_pod_front_glass = Node3D.new()
	_origin_pod_front_glass.name = "OriginPodFrontGlass"
	pod.add_child(_origin_pod_front_glass)
	# 5 curved translucent frosted-glass panels wrapping front (+Z) and right (+X) directly around the player
	for gi in range(5):
		var deg := -35.0 + float(gi) * 42.0  # spans -35° (+X) through +90° (+Z camera-facing) to +133°
		var rad := deg_to_rad(deg)
		var gpane := _create_visual_box(
			"FrontGlassSeg_%d" % gi,
			Vector3(0.62, 3.04, 0.045),
			Vector3(cos(rad) * 0.78, 1.60, sin(rad) * 0.78),
			_origin_pod_glass_mat,
			_origin_pod_front_glass
		)
		gpane.rotation.y = -rad + PI * 0.5
		gpane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Pod Header Label
	_origin_pod_label = Label3D.new()
	_origin_pod_label.text = "LZ-00 // SEALED"
	_origin_pod_label.font_size = 26
	_origin_pod_label.pixel_size = 0.0048
	_origin_pod_label.modulate = Color("#ff5064")
	_origin_pod_label.outline_size = 5
	_origin_pod_label.outline_modulate = Color(0.05, 0.02, 0.04, 0.96)
	_origin_pod_label.shaded = false
	_origin_pod_label.position = Vector3(0.0, 3.55, 1.06)
	pod.add_child(_origin_pod_label)

	# Dedicated Side Red Pod Console pulsing "NEURAL WIPE: 96% — ABORTED" (at X = +1.55, Z = -0.95)
	var console := Node3D.new()
	console.name = "OriginPodStatusConsole"
	console.position = Vector3(1.58, 0.0, -0.92)
	pod.add_child(console)
	_create_visual_box("ConsStand", Vector3(0.18, 1.25, 0.18), Vector3(0.0, 0.625, 0.0), _titanium_mat, console)
	_create_visual_box("ConsBase", Vector3(0.56, 0.10, 0.44), Vector3(0.0, 0.05, 0.0), _dark_frame_mat, console)
	_create_visual_box("ConsBezel", Vector3(0.92, 0.62, 0.10), Vector3(0.0, 1.48, 0.06), _dark_frame_mat, console)
	var ecg_scr := _create_visual_box("ConsECGScreen", Vector3(0.82, 0.50, 0.03), Vector3(0.0, 1.48, 0.12), _ecg_alert_mat, console)
	ecg_scr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_origin_pod_console_status = Label3D.new()
	_origin_pod_console_status.text = "NEURAL WIPE: 96%\n— ABORTED —"
	_origin_pod_console_status.font_size = 22
	_origin_pod_console_status.pixel_size = 0.0044
	_origin_pod_console_status.modulate = Color("#ff465c")
	_origin_pod_console_status.outline_size = 5
	_origin_pod_console_status.outline_modulate = Color(0.05, 0.02, 0.04, 0.96)
	_origin_pod_console_status.shaded = false
	_origin_pod_console_status.position = Vector3(0.0, 2.02, 0.12)
	console.add_child(_origin_pod_console_status)

	# Pod internal clinical overhead backlight (soft cool-cyan rim illuminating subject cleanly!)
	_origin_pod_light = OmniLight3D.new()
	_origin_pod_light.light_color = Color("#b8eeff")
	_origin_pod_light.light_energy = 1.95
	_origin_pod_light.omni_range = 6.5
	_origin_pod_light.light_volumetric_fog_energy = 0.16
	_origin_pod_light.position = Vector3(0.15, 2.75, 0.65)
	pod.add_child(_origin_pod_light)

	if DisplayServer.get_name() != "headless":
		# Explosive cold white cryo-vapor burst (one-shot on Hit 2 shatter!)
		_origin_pod_vapor_burst = GPUParticles3D.new()
		_origin_pod_vapor_burst.name = "OriginPodVaporBurst"
		_origin_pod_vapor_burst.amount = 54
		_origin_pod_vapor_burst.lifetime = 1.65
		_origin_pod_vapor_burst.one_shot = true
		_origin_pod_vapor_burst.explosiveness = 0.92
		_origin_pod_vapor_burst.emitting = false
		var vpm := ParticleProcessMaterial.new()
		vpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		vpm.emission_box_extents = Vector3(0.55, 1.10, 0.45)
		vpm.direction = Vector3(0.75, 0.15, 0.65)
		vpm.spread = 48.0
		vpm.initial_velocity_min = 2.6
		vpm.initial_velocity_max = 6.2
		vpm.gravity = Vector3(0.0, -1.2, 0.0)
		vpm.scale_min = 1.15
		vpm.scale_max = 2.65
		_origin_pod_vapor_burst.process_material = vpm
		_origin_pod_vapor_burst.draw_pass_1 = VfxFactory.create_foot_dust_quad()
		_origin_pod_vapor_burst.material_override = VfxFactory.get_soft_smoke_material(Color(0.86, 0.97, 1.0, 0.62))
		_origin_pod_vapor_burst.position = Vector3(0.35, 1.35, 0.35)
		pod.add_child(_origin_pod_vapor_burst)

		# Gentle lingering floor cryo-mist activated after shatter
		_origin_pod_ambient_mist = GPUParticles3D.new()
		_origin_pod_ambient_mist.name = "OriginPodResidualMist"
		_origin_pod_ambient_mist.amount = 24
		_origin_pod_ambient_mist.lifetime = 2.0
		_origin_pod_ambient_mist.emitting = false
		var mpm := ParticleProcessMaterial.new()
		mpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		mpm.emission_box_extents = Vector3(0.65, 0.20, 0.55)
		mpm.direction = Vector3(0.45, -0.20, 0.75)
		mpm.spread = 35.0
		mpm.initial_velocity_min = 0.40
		mpm.initial_velocity_max = 1.05
		mpm.gravity = Vector3(0.0, -0.55, 0.0)
		mpm.scale_min = 0.85
		mpm.scale_max = 1.85
		_origin_pod_ambient_mist.process_material = mpm
		_origin_pod_ambient_mist.draw_pass_1 = VfxFactory.create_foot_dust_quad()
		_origin_pod_ambient_mist.material_override = VfxFactory.get_soft_smoke_material(Color(0.80, 0.96, 1.0, 0.30))
		_origin_pod_ambient_mist.position = Vector3(0.25, 0.55, 0.30)
		pod.add_child(_origin_pod_ambient_mist)


func apply_origin_pod_hit(hit_num: int) -> void:
	if _origin_pod_shattered:
		return
	_origin_pod_hit_count = maxi(_origin_pod_hit_count, hit_num)
	_origin_pod_shake_timer = 0.28

	if hit_num == 1:
		# Hit 1: Visible spiderweb glass cracks + frosty shake + small frost spark burst
		if _origin_pod_glass_mat != null:
			_origin_pod_glass_mat.set_shader_parameter("crack_level", 1.0)
		if _origin_pod_label != null:
			_origin_pod_label.text = "LZ-00 // FRACTURED!"
			_origin_pod_label.modulate = Color("#ffb848")
		var cfx := get_node_or_null("/root/CombatFXManager")
		if cfx != null and cfx.has_method("spawn_impact_sparks"):
			cfx.call("spawn_impact_sparks", ORIGIN_POD_POS + Vector3(0.65, 1.45, 0.45), Vector3(0.8, 0.3, 0.5), Color("#dff8ff"), 14, 1.0)
	elif hit_num >= 2:
		# Hit 2: Explosive outward glass shatter + flying 3D shards + cold white cryo-vapor burst!
		_origin_pod_shattered = true
		if _origin_pod_front_glass != null and is_instance_valid(_origin_pod_front_glass):
			_origin_pod_front_glass.visible = false
		if _origin_pod_label != null:
			_origin_pod_label.text = "LZ-00 // BREACHED"
			_origin_pod_label.modulate = Color("#ffae52")
		if _origin_pod_console_status != null:
			_origin_pod_console_status.text = "LZ-00 // BREACHED"
			_origin_pod_console_status.modulate = Color("#ffae52")
		if _origin_pod_seal_mat != null:
			_origin_pod_seal_mat.albedo_color = Color("#ffae48")
			_origin_pod_seal_mat.emission = Color("#ff7e24")
		if _origin_pod_vapor_burst != null and is_instance_valid(_origin_pod_vapor_burst):
			_origin_pod_vapor_burst.restart()
			_origin_pod_vapor_burst.emitting = true
		if _origin_pod_ambient_mist != null and is_instance_valid(_origin_pod_ambient_mist):
			_origin_pod_ambient_mist.emitting = true
		_spawn_origin_pod_shatter_shards()
		var cfx := get_node_or_null("/root/CombatFXManager")
		if cfx != null and cfx.has_method("spawn_impact_sparks"):
			cfx.call("spawn_impact_sparks", ORIGIN_POD_POS + Vector3(0.75, 1.50, 0.45), Vector3(1.0, 0.4, 0.6), Color("#e6fbff"), 28, 1.35)


func force_origin_pod_shattered_instant() -> void:
	if _origin_pod_shattered:
		return
	_origin_pod_shattered = true
	_origin_pod_hit_count = 2
	if _origin_pod_front_glass != null and is_instance_valid(_origin_pod_front_glass):
		_origin_pod_front_glass.visible = false
	if _origin_pod_label != null:
		_origin_pod_label.text = "LZ-00 // BREACHED"
	if _origin_pod_console_status != null:
		_origin_pod_console_status.text = "LZ-00 // BREACHED"
	if _origin_pod_ambient_mist != null and is_instance_valid(_origin_pod_ambient_mist):
		_origin_pod_ambient_mist.emitting = true


func _spawn_origin_pod_shatter_shards() -> void:
	if _origin_pod_root == null or not is_instance_valid(_origin_pod_root):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 40400
	for i in range(18):
		var w := rng.randf_range(0.14, 0.34)
		var h := rng.randf_range(0.16, 0.42)
		var deg := rng.randf_range(-40.0, 125.0)
		var rad := deg_to_rad(deg)
		var start_pos := Vector3(cos(rad) * 0.78, rng.randf_range(0.45, 2.75), sin(rad) * 0.78)
		var shard := _create_visual_box("PodShatterShard_%d" % i, Vector3(w, h, 0.032), start_pos, _cryo_frosted_mat, _origin_pod_root)
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var vel := Vector3(
			cos(rad) * rng.randf_range(3.2, 7.6) + rng.randf_range(1.2, 2.8),
			rng.randf_range(0.8, 3.8),
			sin(rad) * rng.randf_range(1.6, 4.2)
		)
		var spin := Vector3(rng.randf_range(-9.0, 9.0), rng.randf_range(-11.0, 11.0), rng.randf_range(-9.0, 9.0))
		_flying_shards.append({
			"node": shard,
			"vel": vel,
			"spin": spin,
			"settled": false
		})


func is_origin_pod_shattered() -> bool:
	return _origin_pod_shattered


func get_origin_pod_focus() -> Vector3:
	return Vector3(ORIGIN_POD_POS.x + 0.55, 1.58, ORIGIN_POD_POS.z)


func get_origin_pod_exit_pos() -> Vector3:
	return ORIGIN_POD_EXIT_POS


func trigger_orlov_purge_gesture() -> void:
	_orlov_purge_gesturing = true
	if _orlov_sprite != null and is_instance_valid(_orlov_sprite) and _orlov_tex_trigger != null:
		_orlov_sprite.texture = _orlov_tex_trigger
	if _orlov_rim_light != null and is_instance_valid(_orlov_rim_light):
		_orlov_rim_light.light_color = Color("#ff283c")
		_orlov_rim_light.light_energy = 5.6
	if _orlov_trigger_light != null and is_instance_valid(_orlov_trigger_light):
		_orlov_trigger_light.light_energy = 3.6


# ==============================================================================
# STATE CALLBACKS, LOCKDOWN SHIFT & PUBLIC HELPERS
# ==============================================================================

func _on_cell_override_activated(_terminal_id: String) -> void:
	_lockdown_active = true
	_alarm_pulse_timer = 0.25
	unlock_and_open_blast_gate("gate_cell", false)
	_trigger_checkpoint("beat2_corridor", Vector3(24.8, 0.05, -0.3))
	cell_override_activated.emit()


func _on_junction_override_activated(_terminal_id: String) -> void:
	_escape_sprint_active = true
	_disable_laser_barrier()
	_trigger_checkpoint("beat3_post_laser", Vector3(87.5, 0.05, -0.3))
	junction_override_activated.emit()


func _disable_laser_barrier() -> void:
	if not _laser_barrier_active:
		return
	_laser_barrier_active = false
	if _laser_barrier_blocker != null and is_instance_valid(_laser_barrier_blocker):
		_laser_barrier_blocker.collision_layer = 0
	for b in _laser_barrier_beams:
		if is_instance_valid(b):
			b.visible = false
	for l in _laser_barrier_lights:
		if is_instance_valid(l):
			l.light_color = Color("#2ef08a")
			l.light_energy = 0.90
	for sm in _laser_barrier_status_mats:
		if sm != null:
			sm.albedo_color = Color("#48ff9e")
			sm.emission = Color("#24e87e")
			sm.emission_energy_multiplier = 1.25
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "blast_gate_open", -2.5, 0.05)


func lock_airlock_trap() -> void:
	if _airlock_trapped:
		return
	_airlock_trapped = true
	_airlock_blackout = true
	_airlock_blackout_timer = 0.0
	_close_blast_gate("gate_airlock_rear")
	# Keep elevated Control Room sharply backlit while main airlock plunges into crimson emergency darkness!
	if _orlov_rim_light != null and is_instance_valid(_orlov_rim_light):
		_orlov_rim_light.light_energy = 5.2
	if _floor_mat_airlock != null:
		_floor_mat_airlock.set_shader_parameter("alert_mix", 1.0)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "blast_gate_open", -1.2, 0.02)
		am.call("play_sfx", "power_blackout", -0.6, 0.01)
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("request_shake"):
		cfx.call("request_shake", 0.34, Vector2(0.0, -1.0))


func get_orlov_observation_focus() -> Vector3:
	return Vector3(113.5, 2.68, -2.0)


func is_lockdown_active() -> bool:
	return _lockdown_active


func is_laser_barrier_active() -> bool:
	return _laser_barrier_active


func is_airlock_trapped() -> bool:
	return _airlock_trapped


func get_cell_terminal() -> PrologueInteractable:
	return _cell_terminal


func get_junction_terminal() -> PrologueInteractable:
	return _junction_terminal


func get_guarding_enforcer() -> EnemyEnforcer:
	return _guarding_enforcer_ref


func get_blast_gate_state(gate_id: String) -> Dictionary:
	if not _blast_gates.has(gate_id):
		return {}
	var g: Dictionary = _blast_gates[gate_id]
	var body := g.get("collider_body") as StaticBody3D
	return {
		"id": gate_id,
		"x": float(g["x"]),
		"unlocked": bool(g["unlocked"]),
		"open": bool(g["is_open"]),
		"progress": float(g["progress"]),
		"blocking": body != null and body.collision_layer != 0
	}


func unlock_and_open_blast_gate(gate_id: String, instant: bool = false) -> bool:
	if not _blast_gates.has(gate_id):
		return false
	var g: Dictionary = _blast_gates[gate_id]
	g["unlocked"] = true
	if not bool(g["is_open"]):
		g["is_open"] = true
		_trigger_gate_open_fx(g, not instant)
	if instant:
		g["progress"] = 1.0
		_apply_blast_gate_pose(g)
	return true


func _close_blast_gate(gate_id: String) -> void:
	if not _blast_gates.has(gate_id):
		return
	var g: Dictionary = _blast_gates[gate_id]
	g["unlocked"] = false
	g["is_open"] = false
	var halo_mat := g.get("halo_mat") as StandardMaterial3D
	var glight := g.get("light") as OmniLight3D
	var seal_col := Color("#ff283c")
	if halo_mat != null:
		halo_mat.albedo_color = seal_col.lightened(0.18)
		halo_mat.emission = seal_col
	if glight != null:
		glight.light_color = seal_col
	var blocker := g.get("collider_body") as StaticBody3D
	if blocker != null and is_instance_valid(blocker):
		blocker.collision_layer = 1


func _trigger_checkpoint(cid: String, pos: Vector3) -> void:
	if _checkpoint_flags.has(cid):
		return
	_checkpoint_flags[cid] = true
	checkpoint_reached.emit(cid, pos)


# ==============================================================================
# PROCESS LOOP: BEATS, CHECKPOINTS, SHARDS, LOCKDOWN LIGHTING & ANIMATIONS
# ==============================================================================

func _process(delta: float) -> void:
	var dt := clampf(delta, 0.0, 0.05)
	_fx_time += dt
	var player := _get_player()
	var player_x := player.global_position.x if player != null else ORIGIN_POD_POS.x

	_update_origin_pod_fx(dt)
	_update_blast_gates(dt)
	_update_cryo_specimens()
	_update_surgical_arms()
	_update_lockdown_lighting(dt)
	_update_progression_triggers(player_x)


func _get_player() -> Node3D:
	if get_tree() == null:
		return null
	return get_tree().get_first_node_in_group("player") as Node3D


func _update_origin_pod_fx(dt: float) -> void:
	if _origin_pod_root != null and is_instance_valid(_origin_pod_root):
		if _origin_pod_shake_timer > 0.0:
			_origin_pod_shake_timer = maxf(0.0, _origin_pod_shake_timer - dt)
			var amp := (_origin_pod_shake_timer / 0.28) * 0.065
			_origin_pod_root.position = ORIGIN_POD_POS + Vector3(sin(_fx_time * 82.0) * amp, 0.0, cos(_fx_time * 95.0) * amp * 0.5)
		else:
			_origin_pod_root.position = ORIGIN_POD_POS

	if _origin_pod_console_status != null and is_instance_valid(_origin_pod_console_status) and not _origin_pod_shattered:
		var pulse := 0.55 + 0.45 * sin(_fx_time * 6.4)
		_origin_pod_console_status.modulate = Color(1.0, 0.24 + 0.14 * pulse, 0.30 + 0.14 * pulse, 0.85 + 0.15 * pulse)

	# Simulate flying shattered glass shards bouncing & settling on the lab floor!
	for item in _flying_shards:
		if bool(item["settled"]):
			continue
		var node := item["node"] as Node3D
		if not is_instance_valid(node):
			item["settled"] = true
			continue
		var vel: Vector3 = item["vel"]
		var spin: Vector3 = item["spin"]
		vel.y -= 15.5 * dt
		node.position += vel * dt
		node.rotation += spin * dt
		if node.position.y <= 0.025:
			node.position.y = 0.025
			vel.y = -vel.y * 0.22
			vel.x *= 0.45
			vel.z *= 0.45
			spin *= 0.35
			if absf(vel.y) < 0.35 and Vector2(vel.x, vel.z).length() < 0.30:
				node.rotation_degrees.x = 90.0
				item["settled"] = true
		item["vel"] = vel
		item["spin"] = spin


func _update_progression_triggers(player_x: float) -> void:
	if not _security_wing_triggered and player_x >= 25.5:
		_security_wing_triggered = true
		security_wing_entered.emit()

	if player_x >= 47.5:
		_trigger_checkpoint("beat2_mid", Vector3(47.5, 0.05, -0.3))

	# Prime Beat 2 Guarding Enforcer into frontal guard once
	if not _guarding_enforcer_primed and player_x >= 50.5:
		_guarding_enforcer_primed = true
		if _guarding_enforcer_ref != null and is_instance_valid(_guarding_enforcer_ref) and _guarding_enforcer_ref.is_alive():
			if _guarding_enforcer_ref.has_method("_enter_frontal_guard"):
				var p := _get_player()
				_guarding_enforcer_ref.call("_enter_frontal_guard", p.global_position if p != null else Vector3(52.0, 0.0, -0.3))

	if player_x >= 68.5:
		_trigger_checkpoint("beat3_obstacle", Vector3(68.5, 0.05, -0.3))

	if not _airlock_trapped and player_x >= 109.0:
		lock_airlock_trap()
		airlock_trap_triggered.emit()


func _update_lockdown_lighting(delta: float) -> void:
	var target_blend := 1.0 if _lockdown_active else 0.0
	_lockdown_blend = lerpf(_lockdown_blend, target_blend, 1.0 - exp(-2.8 * delta))

	var pulse_rate := 5.0 if _escape_sprint_active else 3.2
	var pulse := 0.5 + 0.5 * sin(_fx_time * pulse_rate)

	if _floor_mat_cell != null:
		_floor_mat_cell.set_shader_parameter("alert_mix", _lockdown_blend * (0.72 + 0.24 * pulse))
	if _floor_mat_wing != null:
		_floor_mat_wing.set_shader_parameter("alert_mix", _lockdown_blend * (0.68 + 0.28 * pulse))
	if _bulkhead_mat_cell != null:
		_bulkhead_mat_cell.set_shader_parameter("alert_mix", _lockdown_blend * (0.78 + 0.20 * pulse))
	if _bulkhead_mat_wing != null:
		_bulkhead_mat_wing.set_shader_parameter("alert_mix", _lockdown_blend * (0.74 + 0.24 * pulse))

	if _airlock_blackout:
		_airlock_blackout_timer += delta

	# Focused cold-white overhead light pools + damaged strip flicker + Beat 4 airlock lights-out blackout!
	for item in _cell_lights:
		var spot := item.get("spot") as SpotLight3D
		var pl := item.get("light") as OmniLight3D
		var mat := item.get("mat") as StandardMaterial3D
		var cone_mat := item.get("cone_mat") as ShaderMaterial
		var base_lcol: Color = item["base_lcol"]
		var base_ecol: Color = item["base_ecol"]
		var base_e: float = float(item["base_e"])
		var is_damaged := bool(item.get("damaged", false))
		var is_airlock_main := bool(item.get("is_airlock_main", false))
		var flicker_seed := float(item.get("flicker_seed", 0.0))

		var flick_mult := 1.0
		if is_airlock_main and _airlock_blackout:
			# Dramatic 0.16s dying ballast sputter -> total main-lights blackout in Beat 4 airlock!
			if _airlock_blackout_timer < 0.16:
				flick_mult = 0.55 if (int(_airlock_blackout_timer * 48.0) % 2 == 0) else 0.06
			else:
				flick_mult = 0.0
		elif is_damaged:
			# Realistic erratic damaged ceiling fluorescent strip flicker in security corridor
			var ft := _fx_time + flicker_seed
			var wave := sin(ft * 19.3) * sin(ft * 7.7) + sin(ft * 43.1) * 0.45
			var dip := 0.18 if (fmod(ft, 3.7) < 0.16 or wave < -0.78) else (0.62 if wave < -0.35 else 1.0)
			flick_mult = dip

		var red_lcol := Color("#ff5060")
		var red_ecol := Color("#ff1e34")
		var active_lcol := base_lcol.lerp(red_lcol, _lockdown_blend * (0.36 + 0.26 * pulse))
		var active_ecol := base_ecol.lerp(red_ecol, _lockdown_blend * (0.50 + 0.34 * pulse))
		var energy_scale := (1.0 - _lockdown_blend * 0.18 + _lockdown_blend * 0.16 * pulse) * flick_mult

		if spot != null and is_instance_valid(spot):
			spot.light_color = active_lcol
			spot.light_energy = base_e * 2.15 * energy_scale
		if pl != null and is_instance_valid(pl):
			pl.light_color = active_lcol
			pl.light_energy = base_e * 0.32 * energy_scale
		if mat != null:
			mat.albedo_color = active_ecol.lightened(0.18) if flick_mult > 0.05 else Color("#182028")
			mat.emission = active_ecol
			mat.emission_energy_multiplier = (1.35 + _lockdown_blend * 0.55 * pulse) * flick_mult
		if cone_mat != null:
			cone_mat.set_shader_parameter("cone_color", active_lcol)
			cone_mat.set_shader_parameter("cone_opacity", (0.115 if not _lockdown_active else 0.135) * flick_mult)

	# Beat 4 Airlock dark crimson emergency deck illumination once main lights drop
	if _airlock_emergency_light != null and is_instance_valid(_airlock_emergency_light):
		if _airlock_blackout and _airlock_blackout_timer >= 0.12:
			var emerg_u := clampf((_airlock_blackout_timer - 0.12) / 0.45, 0.0, 1.0)
			var emerg_pulse := 0.80 + 0.20 * sin(_fx_time * 4.2)
			_airlock_emergency_light.light_energy = emerg_u * 2.45 * emerg_pulse
		else:
			_airlock_emergency_light.light_energy = 0.0

	# Rotating high-contrast crimson emergency beacons sweeping across dark titanium bulkheads & grate floor!
	for b in _lockdown_beacons:
		var bmat := b["mat"] as StandardMaterial3D
		var bl := b["light"] as OmniLight3D
		var rotor := b.get("rotor") as Node3D
		var sweep_spot := b.get("sweep_spot") as SpotLight3D
		var ph := float(b["phase"])
		var spin_spd := 4.8 if _escape_sprint_active else 3.2
		var bp := 0.5 + 0.5 * sin(_fx_time * (6.2 if _escape_sprint_active else 4.0) + ph)
		var active_beacon := _lockdown_active or _airlock_blackout
		var b_blend := 1.0 if _airlock_blackout else _lockdown_blend
		if bmat != null:
			if active_beacon:
				bmat.albedo_color = Color("#ff4a5e")
				bmat.emission = Color("#ff1830")
				bmat.emission_energy_multiplier = 0.75 + 3.2 * bp
			else:
				bmat.albedo_color = Color("#6e8c9e")
				bmat.emission = Color("#4a788c")
				bmat.emission_energy_multiplier = 0.18
		if bl != null and is_instance_valid(bl):
			bl.light_energy = (0.45 + 2.4 * bp) * b_blend if active_beacon else 0.0
		if rotor != null and is_instance_valid(rotor):
			rotor.rotation.y = _fx_time * spin_spd + ph
		if sweep_spot != null and is_instance_valid(sweep_spot):
			sweep_spot.light_energy = (6.8 if _escape_sprint_active else 4.8) * b_blend if active_beacon else 0.0

	# Sweeping emergency spotlights in Beat 3
	for i in range(_escape_spotlights.size()):
		var sp := _escape_spotlights[i]
		if is_instance_valid(sp):
			var ph := float(sp.get_meta("phase", 0.0))
			var spd := 2.5 if _escape_sprint_active else 1.3
			sp.rotation_degrees.z = sin(_fx_time * spd + ph) * 32.0
			var spot := sp.get_node_or_null("AlertSpot") as SpotLight3D
			if spot != null:
				spot.light_energy = (5.0 if _escape_sprint_active else 2.4) * _lockdown_blend

	# Subtle blinking server LEDs inside Beat 4 Control Room
	for si in range(_server_led_mats.size()):
		var sm := _server_led_mats[si]
		if sm != null:
			sm.emission_energy_multiplier = 1.1 + 0.75 * (0.5 + 0.5 * sin(_fx_time * 3.8 + float(si) * 1.37))

	# Subtle periodic facility alarm pulse during active lockdown (strictly non-speech!)
	if _lockdown_active and not _airlock_trapped and not GameState.is_ui_open():
		_alarm_pulse_timer -= delta
		if _alarm_pulse_timer <= 0.0:
			_alarm_pulse_timer = 4.6 if _escape_sprint_active else 6.4
			var am := get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("play_prologue_alarm_pulse"):
				am.call("play_prologue_alarm_pulse", -14.5 if _escape_sprint_active else -16.5)

	# Director Orlov subtle idle breathing & crimson trigger flare pulse
	if _orlov_silhouette_root != null and is_instance_valid(_orlov_silhouette_root):
		_orlov_silhouette_root.position.y = 2.68 + sin(_fx_time * 1.15) * 0.016
	if _orlov_trigger_light != null and is_instance_valid(_orlov_trigger_light) and _orlov_purge_gesturing:
		_orlov_trigger_light.light_energy = 3.2 + 1.4 * sin(_fx_time * 11.0)


# ==============================================================================
# LASER BARRIER, GRAPPLE ANCHOR, UPWARD GUIDANCE ARROWS & LIGHT COFFERS
# ==============================================================================

func _build_full_height_laser_barrier(x_pos: float) -> void:
	var root := Node3D.new()
	root.name = "PrologueLaserBarrier"
	root.position = Vector3(x_pos, 0.0, -0.30)
	_world_root.add_child(root)

	_create_visual_box("BarrierPillarBack", Vector3(0.48, 8.4, 0.56), Vector3(0.0, 4.2, -1.78), _dark_frame_mat, root)
	_create_visual_box("BarrierPillarTrim", Vector3(0.56, 8.2, 0.14), Vector3(0.0, 4.2, -1.48), _titanium_mat, root)
	_create_visual_box("BarrierFrontBase", Vector3(0.48, 0.72, 0.48), Vector3(0.0, 0.36, 1.32), _dark_frame_mat, root)
	_create_visual_box("BarrierHeaderBeam", Vector3(0.62, 0.46, 3.2), Vector3(0.0, 8.25, -0.35), _titanium_mat, root)

	var status_mat := _make_emissive_mat(Color("#ff5062"), Color("#ff243c"), 1.9)
	_laser_barrier_status_mats.append(status_mat)
	var strip_b := _create_visual_box("BarrierStatusBack", Vector3(0.14, 7.6, 0.08), Vector3(0.0, 4.1, -1.42), status_mat, root)
	strip_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var beam_mat := _make_emissive_mat(Color("#ff4258"), Color("#ff1e38"), 2.2)
	for ly in [0.55, 1.20, 1.85, 2.50, 3.15, 4.10, 4.85, 5.60, 6.35]:
		var beam := _create_cylinder("BarrierBeam_%d" % int(ly * 10), 0.032, 3.10, Vector3(0.0, ly, -0.22), Vector3(90.0, 0.0, 0.0), beam_mat, root, 8)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_laser_barrier_beams.append(beam)

	var bl := OmniLight3D.new()
	bl.light_color = Color("#ff2e46")
	bl.light_energy = 2.6
	bl.omni_range = 7.5
	bl.light_volumetric_fog_energy = 0.24
	bl.position = Vector3(-0.85, 2.4, 0.10)
	root.add_child(bl)
	_laser_barrier_lights.append(bl)

	var bl_hi := OmniLight3D.new()
	bl_hi.light_color = Color("#ff2e46")
	bl_hi.light_energy = 2.0
	bl_hi.omni_range = 6.5
	bl_hi.light_volumetric_fog_energy = 0.20
	bl_hi.position = Vector3(-0.85, 5.2, 0.10)
	root.add_child(bl_hi)
	_laser_barrier_lights.append(bl_hi)

	_laser_barrier_blocker = StaticBody3D.new()
	_laser_barrier_blocker.name = "LaserBarrierBlocker"
	_laser_barrier_blocker.collision_layer = 1
	_laser_barrier_blocker.collision_mask = 0
	root.add_child(_laser_barrier_blocker)
	_add_collider_box(_laser_barrier_blocker, Vector3(0.55, 8.4, 3.8), Vector3(0.0, 4.2, -0.25))


func _build_lit_upward_arrow_sign(node_name: String, pos: Vector3, sz: Vector2) -> void:
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	_world_root.add_child(root)
	_create_visual_box("ArrowHousing", Vector3(sz.x + 0.14, sz.y + 0.14, 0.12), Vector3(0.0, 0.0, -0.04), _dark_frame_mat, root)
	var face := _create_visual_box("ArrowFace", Vector3(sz.x, sz.y, 0.03), Vector3(0.0, 0.0, 0.03), _arrow_up_mat, root)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var al := OmniLight3D.new()
	al.light_color = Color("#ffca3a")
	al.light_energy = 1.25
	al.omni_range = 4.2
	al.light_volumetric_fog_energy = 0.10
	al.position = Vector3(0.0, 0.0, 0.55)
	root.add_child(al)


func _build_grapple_anchor(pos: Vector3) -> void:
	var anchor := Node3D.new()
	anchor.name = "PrologueCatwalkGrappleAnchor"
	anchor.position = pos
	anchor.add_to_group("crane_swing_anchor")
	_props_root.add_child(anchor)

	_create_visual_box("GrappleMount", Vector3(0.46, 0.22, 0.46), Vector3(0.0, 0.28, 0.0), _titanium_mat, anchor)
	var ring_m := _make_emissive_mat(Color("#ffd24a"), Color("#ffae24"), 1.85)
	var torus := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.18
	tm.outer_radius = 0.25
	tm.rings = 14
	tm.ring_segments = 6
	torus.mesh = tm
	torus.material_override = ring_m
	torus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anchor.add_child(torus)


func _build_shiftable_light_coffer(
	x_pos: float,
	y_pos: float,
	z_pos: float,
	length_x: float,
	light_col: Color,
	emit_col: Color,
	light_energy: float,
	omni_range: float,
	is_damaged_flicker: bool = false,
	cast_shadows: bool = false,
	is_airlock_main: bool = false
) -> void:
	var coffer := Node3D.new()
	coffer.name = "PrologueCoffer_%d" % int(x_pos)
	coffer.position = Vector3(x_pos, y_pos, z_pos)
	_world_root.add_child(coffer)

	_create_visual_box("CofferHousing", Vector3(length_x + 0.48, 0.34, 0.92), Vector3(0.0, 0.22, 0.0), _titanium_mat, coffer)
	var diff_mat := _make_emissive_mat(light_col.lightened(0.12), emit_col, 1.38)
	var tube := _create_visual_box("CofferDiffuser", Vector3(length_x, 0.08, 0.36), Vector3(0.0, 0.03, 0.0), diff_mat, coffer)
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Focused downward thriller spotlight pool casting crisp readable light pools & shadows
	var spot := SpotLight3D.new()
	spot.name = "CofferPoolSpot"
	spot.light_color = light_col
	spot.light_energy = light_energy * 2.15
	spot.spot_range = omni_range + 2.5
	spot.spot_angle = 44.0
	spot.spot_attenuation = 1.35
	spot.light_volumetric_fog_energy = 0.65
	spot.shadow_enabled = cast_shadows
	spot.shadow_bias = 0.04
	spot.position = Vector3(0.0, -0.18, 0.10)
	spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	coffer.add_child(spot)

	# Restrained local bounce fill (keeps shadows moody rather than washed out)
	var pl := OmniLight3D.new()
	pl.light_color = light_col
	pl.light_energy = light_energy * 0.32
	pl.omni_range = omni_range * 0.68
	pl.light_volumetric_fog_energy = 0.16
	pl.position = Vector3(0.0, -1.65, 0.35)
	coffer.add_child(pl)

	# Subtle translucent downward volumetric light-cone haze plane
	var cone_mat := ShaderMaterial.new()
	cone_mat.shader = _light_cone_shader
	cone_mat.set_shader_parameter("cone_color", light_col)
	cone_mat.set_shader_parameter("cone_opacity", 0.115)
	var cone_mi := MeshInstance3D.new()
	cone_mi.name = "CofferLightConeHaze"
	var qm := QuadMesh.new()
	qm.size = Vector2(length_x * 1.45, 7.6)
	cone_mi.mesh = qm
	cone_mi.material_override = cone_mat
	cone_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cone_mi.position = Vector3(0.0, -3.85, -0.05)
	coffer.add_child(cone_mi)

	_cell_lights.append({
		"spot": spot,
		"light": pl,
		"mat": diff_mat,
		"cone_mat": cone_mat,
		"base_lcol": light_col,
		"base_ecol": emit_col,
		"base_e": light_energy,
		"damaged": is_damaged_flicker,
		"is_airlock_main": is_airlock_main,
		"flicker_seed": x_pos * 0.37
	})


func _build_lockdown_beacon(pos: Vector3, phase: float) -> void:
	var root := Node3D.new()
	root.name = "LockdownBeacon_%d" % int(pos.x * 10)
	root.position = pos
	_world_root.add_child(root)

	_create_visual_box("BeaconMount", Vector3(0.30, 0.32, 0.26), Vector3(0.0, 0.0, -0.10), _dark_frame_mat, root)
	var bmat := _make_emissive_mat(Color("#6e8c9e"), Color("#4a788c"), 0.18)
	var lamp := _create_cylinder("BeaconLamp", 0.12, 0.24, Vector3(0.0, 0.0, 0.12), Vector3(90.0, 0.0, 0.0), bmat, root, 10)
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var bl := OmniLight3D.new()
	bl.light_color = Color("#ff1e34")
	bl.light_energy = 0.0
	bl.omni_range = 10.5
	bl.light_volumetric_fog_energy = 0.38
	bl.position = Vector3(0.0, -0.25, 0.75)
	root.add_child(bl)

	# Rotating crimson emergency beacon spotlight sweeping dramatically across bulkheads & floor grates!
	var rotor := Node3D.new()
	rotor.name = "BeaconRotor"
	rotor.position = Vector3(0.0, -0.12, 0.32)
	root.add_child(rotor)
	var sweep_spot := SpotLight3D.new()
	sweep_spot.name = "BeaconSweepSpot"
	sweep_spot.light_color = Color("#ff1a32")
	sweep_spot.light_energy = 0.0
	sweep_spot.spot_range = 17.0
	sweep_spot.spot_angle = 32.0
	sweep_spot.spot_attenuation = 1.15
	sweep_spot.light_volumetric_fog_energy = 0.95
	sweep_spot.shadow_enabled = false
	sweep_spot.rotation_degrees = Vector3(-34.0, 0.0, 0.0)
	rotor.add_child(sweep_spot)

	_lockdown_beacons.append({
		"mat": bmat,
		"light": bl,
		"rotor": rotor,
		"sweep_spot": sweep_spot,
		"phase": phase
	})


func _build_sweeping_alert_spotlight(pos: Vector3, phase: float) -> void:
	var pivot := Node3D.new()
	pivot.name = "SweepingAlertSpot_%d" % int(pos.x)
	pivot.position = pos
	pivot.set_meta("phase", phase)
	_world_root.add_child(pivot)

	_create_cylinder("SpotHousing", 0.18, 0.30, Vector3.ZERO, Vector3.ZERO, _dark_frame_mat, pivot, 10)
	var spot := SpotLight3D.new()
	spot.name = "AlertSpot"
	spot.light_color = Color("#ff243a")
	spot.light_energy = 0.0
	spot.spot_range = 13.5
	spot.spot_angle = 26.0
	spot.light_volumetric_fog_energy = 0.85
	spot.shadow_enabled = false
	spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	pivot.add_child(spot)
	_escape_spotlights.append(pivot)


# ==============================================================================
# UPGRADED FROSTED CRYO-PODS (LZ-01..05) & INDUSTRIAL DOUBLE-LEAF BLAST DOORS
# ==============================================================================

func _spawn_lazarus_cryo_pod(pos: Vector3, pod_num: int, idx_tag: int) -> void:
	var pod := Node3D.new()
	pod.name = "LazarusCryoPod_%d" % idx_tag
	pod.position = pos
	pod.add_to_group("spire_cryo_pods")
	_world_root.add_child(pod)

	# Heavy brushed-titanium top/bottom mechanical caps & gunmetal plinth
	_create_cylinder("PodPlinthBase", 1.04, 0.24, Vector3(0.0, 0.12, 0.0), Vector3.ZERO, _dark_frame_mat, pod, 18)
	_create_cylinder("PodBottomCap", 0.92, 0.36, Vector3(0.0, 0.42, 0.0), Vector3.ZERO, _titanium_mat, pod, 18)
	_create_cylinder("PodBottomCollar", 0.84, 0.12, Vector3(0.0, 0.64, 0.0), Vector3.ZERO, _brushed_steel_mat, pod, 18)
	_create_cylinder("PodTopCollar", 0.84, 0.12, Vector3(0.0, 3.88, 0.0), Vector3.ZERO, _brushed_steel_mat, pod, 18)
	_create_cylinder("PodTopCap", 0.94, 0.36, Vector3(0.0, 4.14, 0.0), Vector3.ZERO, _titanium_mat, pod, 18)
	_create_cylinder("PodTopDome", 0.64, 0.20, Vector3(0.0, 4.42, 0.0), Vector3.ZERO, _dark_frame_mat, pod, 16)

	# Pressurized insulated coolant hoses running cleanly into rear bulkhead manifolds
	for hx in [-0.34, 0.34]:
		var h_top := _create_cylinder("PodTopHose_%d" % int(hx * 100), 0.052, 1.35, Vector3(hx, 4.28, -0.78), Vector3(72.0, 0.0, 0.0), _hose_white_mat, pod, 8)
		var h_bot := _create_cylinder("PodBotHose_%d" % int(hx * 100), 0.048, 1.25, Vector3(hx, 0.42, -0.78), Vector3(90.0, 0.0, 0.0), _hose_white_mat, pod, 8)
		h_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h_bot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var seal_mat := _make_emissive_mat(Color("#a8f0ff"), Color("#5ad8f0"), 0.95)
	var bseal := _create_cylinder("PodBottomSeal", 0.78, 0.045, Vector3(0.0, 0.68, 0.0), Vector3.ZERO, seal_mat, pod, 18)
	var tseal := _create_cylinder("PodTopSeal", 0.78, 0.045, Vector3(0.0, 3.82, 0.0), Vector3.ZERO, seal_mat, pod, 18)
	bseal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tseal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Soft misty suspension core + Frosted semi-opaque glass cylinder
	var fluid := _create_cylinder("PodSuspensionFluid", 0.64, 3.12, Vector3(0.0, 2.25, 0.0), Vector3.ZERO, _cryo_fluid_mat, pod, 20)
	fluid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glass_cyl := _create_cylinder("PodGlassTank", 0.76, 3.20, Vector3(0.0, 2.25, 0.0), Vector3.ZERO, _cryo_frosted_mat, pod, 24)
	glass_cyl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for ang_deg in [42.0, 138.0, 222.0, 318.0]:
		var a := deg_to_rad(ang_deg)
		_create_cylinder("PodTieRod_%d" % int(ang_deg), 0.036, 3.38, Vector3(cos(a) * 0.84, 2.25, sin(a) * 0.84), Vector3.ZERO, _chrome_mat, pod, 8)

	# Anatomically proportioned, softly backlit suspended human silhouette behind frosted cryo glass!
	var spec_pivot := Node3D.new()
	spec_pivot.name = "PodBioSpecimen"
	spec_pivot.position = Vector3(0.0, 2.26, -0.02)
	pod.add_child(spec_pivot)

	var spec_sprite := Sprite3D.new()
	spec_sprite.name = "PodSpecimenSilhouette"
	spec_sprite.texture = _cryo_silhouette_tex
	spec_sprite.pixel_size = 0.0074
	spec_sprite.centered = true
	spec_sprite.shaded = false
	spec_sprite.double_sided = true
	spec_sprite.transparent = true
	spec_sprite.modulate = Color(0.82, 0.96, 1.0, 0.92)
	spec_sprite.flip_h = (pod_num % 2 == 0)
	spec_pivot.add_child(spec_sprite)
	_cryo_specimens.append({"node": spec_pivot, "base_y": 2.26, "phase": float(pod_num) * 1.15})

	# Side status monitor stand with animated ECG vital-pulse waveform!
	var side_x := 1.18 if (pod_num % 2 == 1) else -1.18
	_create_visual_box("PodECGStand", Vector3(0.14, 1.32, 0.14), Vector3(side_x, 0.66, 0.25), _brushed_steel_mat, pod)
	_create_visual_box("PodECGBezel", Vector3(0.76, 0.52, 0.09), Vector3(side_x, 1.48, 0.30), _dark_frame_mat, pod)
	var ecg_pane := _create_visual_box("PodECGScreen", Vector3(0.68, 0.42, 0.03), Vector3(side_x, 1.48, 0.36), _ecg_normal_mat, pod)
	ecg_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var id_lbl := Label3D.new()
	id_lbl.text = "LZ-0%d" % pod_num
	id_lbl.font_size = 24
	id_lbl.pixel_size = 0.0045
	id_lbl.modulate = Color("#dff6ff")
	id_lbl.outline_size = 4
	id_lbl.outline_modulate = Color(0.05, 0.10, 0.14, 0.92)
	id_lbl.shaded = false
	id_lbl.position = Vector3(0.0, 4.16, 1.02)
	pod.add_child(id_lbl)

	if DisplayServer.get_name() != "headless":
		var bub := GPUParticles3D.new()
		bub.name = "CryoBubbles"
		bub.amount = 16
		bub.lifetime = 2.6
		bub.preprocess = 1.0
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		pm.emission_ring_axis = Vector3.UP
		pm.emission_ring_height = 0.15
		pm.emission_ring_radius = 0.48
		pm.emission_ring_inner_radius = 0.14
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 5.0
		pm.initial_velocity_min = 0.65
		pm.initial_velocity_max = 1.15
		pm.gravity = Vector3.ZERO
		pm.scale_min = 0.60
		pm.scale_max = 1.20
		bub.process_material = pm
		var bm := QuadMesh.new()
		bm.size = Vector2(0.048, 0.048)
		bm.material = _bubble_card_mat
		bub.draw_pass_1 = bm
		bub.position = Vector3(0.0, 0.78, 0.0)
		pod.add_child(bub)

	if pod_num % 2 == 1:
		var cl := OmniLight3D.new()
		cl.light_color = Color("#92e6ff")
		cl.light_energy = 1.15
		cl.omni_range = 7.2
		cl.light_volumetric_fog_energy = 0.12
		cl.position = Vector3(0.0, 3.65, 1.35)
		pod.add_child(cl)


func _build_robotic_surgical_arm(mount_pos: Vector3, phase_seed: float) -> void:
	var pivot := Node3D.new()
	pivot.name = "RoboticSurgicalArm_%d" % int(mount_pos.x)
	pivot.position = mount_pos
	_world_root.add_child(pivot)

	_create_cylinder("ArmCeilingHub", 0.36, 0.34, Vector3.ZERO, Vector3.ZERO, _titanium_mat, pivot, 10)
	var upper := Node3D.new()
	upper.position = Vector3(0.0, -0.20, 0.0)
	pivot.add_child(upper)
	_create_visual_box("ArmUpperStrut", Vector3(0.18, 1.75, 0.18), Vector3(0.0, -0.88, 0.0), _ceramic_white_mat, upper)
	_create_cylinder("ArmElbowJoint", 0.16, 0.28, Vector3(0.0, -1.76, 0.0), Vector3(90.0, 0.0, 0.0), _chrome_mat, upper, 8)
	var lower := Node3D.new()
	lower.position = Vector3(0.0, -1.76, 0.0)
	upper.add_child(lower)
	_create_visual_box("ArmForearm", Vector3(0.12, 1.35, 0.12), Vector3(0.0, -0.68, 0.0), _brushed_steel_mat, lower)
	var laser_tip_m := _make_emissive_mat(Color("#7ef6ff"), Color("#3ce4ff"), 1.35)
	var tip := _create_cylinder("ArmScannerTip", 0.055, 0.24, Vector3(0.0, -1.42, 0.0), Vector3.ZERO, laser_tip_m, lower, 6)
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_surgical_arms.append({"upper": upper, "lower": lower, "phase": phase_seed * 0.37})


func _spawn_blast_gate(gate_id: String, x_pos: float, stencil_title: String, start_unlocked: bool, auto_proximity: bool) -> void:
	## Heavy segmented double-leaf metallic airlock door with yellow/black hazard chevrons,
	## visible pneumatic pistons, crimson-locked -> green-open status bars & steam puffs.
	var root := Node3D.new()
	root.name = "BlastGate_" + gate_id
	root.position = Vector3(x_pos, 0.0, -0.15)
	_world_root.add_child(root)

	var init_col := Color("#2ef08a") if start_unlocked else Color("#ff283c")
	var status_mat := _make_emissive_mat(init_col.lightened(0.22), init_col, 1.65)

	# Sleek beveled steel airlock portal frame (strictly Z <= +1.36, zero chunky yellow hazard pillars!)
	_create_visual_box("GatePillarBack", Vector3(1.26, 8.6, 1.28), Vector3(0.0, 4.30, -2.52), _brushed_steel_mat, root)
	_create_visual_box("GatePillarChamferL", Vector3(0.18, 6.2, 0.34), Vector3(-0.66, 3.10, -1.86), _dark_frame_mat, root)
	_create_visual_box("GatePillarChamferR", Vector3(0.18, 6.2, 0.34), Vector3(0.66, 3.10, -1.86), _dark_frame_mat, root)
	_create_visual_box("GatePillarBackTrim", Vector3(1.36, 8.2, 0.16), Vector3(0.0, 4.20, -1.84), _titanium_mat, root)
	_create_visual_box("GateLintelBulkhead", Vector3(1.44, 2.30, 3.80), Vector3(0.0, 7.35, -0.82), _brushed_steel_mat, root)
	_create_visual_box("GateLintelTrim", Vector3(1.52, 0.20, 3.74), Vector3(0.0, 6.18, -0.82), _dark_frame_mat, root)
	# Sleek recessed thin hazard stripe accents (restrained 0.07m inset strips, NOT bulky yellow columns)
	_create_visual_box("GateHazardHeaderThin", Vector3(1.54, 0.08, 3.48), Vector3(0.0, 6.04, -0.82), _hazard_amber_mat, root)
	_create_visual_box("GateHazardInsetL", Vector3(0.06, 4.80, 0.06), Vector3(-0.68, 2.90, -1.68), _hazard_amber_mat, root)
	_create_visual_box("GateHazardInsetR", Vector3(0.06, 4.80, 0.06), Vector3(0.68, 2.90, -1.68), _hazard_amber_mat, root)
	# Low beveled front threshold bumper (strictly <= Y=0.68)
	_create_visual_box("GateFrontBumper", Vector3(1.28, 0.62, 0.38), Vector3(0.0, 0.31, 1.32), _dark_frame_mat, root)
	_create_visual_box("GateFrontHazardThin", Vector3(1.30, 0.065, 0.39), Vector3(0.0, 0.64, 1.32), _hazard_amber_mat, root)

	# Overhead status indicator bars (red locked -> green open!) facing both sides
	for sx in [-0.78, 0.78]:
		var sbar := _create_visual_box("GateStatusBar_%d" % int(sx * 100), Vector3(0.07, 0.14, 2.85), Vector3(sx, 6.45, -0.65), status_mat, root)
		sbar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Crisp stencil placard above the airlock
	var lbl := Label3D.new()
	lbl.text = stencil_title
	lbl.font_size = 32
	lbl.pixel_size = 0.0055
	lbl.modulate = Color("#edf5ff")
	lbl.outline_size = 5
	lbl.outline_modulate = Color(0.06, 0.09, 0.12, 0.96)
	lbl.shaded = false
	lbl.rotation_degrees.y = -90.0
	lbl.position = Vector3(-0.78, 7.05, -0.55)
	root.add_child(lbl)

	# Visible pneumatic hydraulic pistons + machined collars mounted above the lintel
	var pistons: Array[Node3D] = []
	for pz in [-1.25, 0.25]:
		_create_cylinder("PistonHousing_%d" % int(pz * 100), 0.14, 1.45, Vector3(0.0, 6.75, pz), Vector3.ZERO, _dark_frame_mat, root, 10)
		_create_cylinder("PistonCollar_%d" % int(pz * 100), 0.17, 0.12, Vector3(0.0, 6.08, pz), Vector3.ZERO, _titanium_mat, root, 10)
		var rod := _create_cylinder("PistonRod_%d" % int(pz * 100), 0.075, 1.85, Vector3(0.0, 5.55, pz), Vector3.ZERO, _chrome_mat, root, 10)
		pistons.append(rod)

	# === REFINED NORMAL-MAPPED DOUBLE-LEAF ARMORED BLAST DOORS ===
	var upper_leaf := Node3D.new()
	upper_leaf.name = "BlastDoorUpperLeaf"
	root.add_child(upper_leaf)
	_create_visual_box("UpperCorePlate", Vector3(0.62, 2.88, 3.16), Vector3(0.0, 4.18, -0.28), _blast_door_mat, upper_leaf)
	for ry in [3.46, 4.38, 5.18]:
		_create_visual_box("UpperArmorRib_%d" % int(ry * 10), Vector3(0.74, 0.34, 2.98), Vector3(0.0, ry, -0.28), _titanium_mat, upper_leaf)
	# Sleek beveled hydraulic seal edge + thin recessed hazard line + status seam bar
	_create_visual_box("UpperSealBevel", Vector3(0.76, 0.16, 3.10), Vector3(0.0, 2.88, -0.28), _dark_frame_mat, upper_leaf)
	_create_visual_box("UpperHazardLipThin", Vector3(0.78, 0.07, 3.04), Vector3(0.0, 2.86, -0.28), _hazard_amber_mat, upper_leaf)
	var useam := _create_visual_box("UpperLockSeam", Vector3(0.80, 0.08, 3.04), Vector3(0.0, 2.74, -0.28), status_mat, upper_leaf)
	useam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var lower_leaf := Node3D.new()
	lower_leaf.name = "BlastDoorLowerLeaf"
	root.add_child(lower_leaf)
	_create_visual_box("LowerCorePlate", Vector3(0.62, 2.66, 3.16), Vector3(0.0, 1.34, -0.28), _blast_door_mat, lower_leaf)
	for ry in [0.68, 1.52, 2.18]:
		_create_visual_box("LowerArmorRib_%d" % int(ry * 10), Vector3(0.74, 0.34, 2.98), Vector3(0.0, ry, -0.28), _titanium_mat, lower_leaf)
	_create_visual_box("LowerSealBevel", Vector3(0.76, 0.16, 3.10), Vector3(0.0, 2.54, -0.28), _dark_frame_mat, lower_leaf)
	_create_visual_box("LowerHazardLipThin", Vector3(0.78, 0.07, 3.04), Vector3(0.0, 2.56, -0.28), _hazard_amber_mat, lower_leaf)
	var lseam := _create_visual_box("LowerLockSeam", Vector3(0.80, 0.08, 3.04), Vector3(0.0, 2.66, -0.28), status_mat, lower_leaf)
	lseam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var blocker := StaticBody3D.new()
	blocker.name = "BlastGateBlocker"
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	root.add_child(blocker)
	_add_collider_box(blocker, Vector3(0.88, 5.4, 3.8), Vector3(0.0, 2.7, -0.25))

	var glight := OmniLight3D.new()
	glight.light_color = init_col
	glight.light_energy = 2.0
	glight.omni_range = 9.0
	glight.light_volumetric_fog_energy = 0.18
	glight.position = Vector3(-1.45, 3.65, 0.45)
	root.add_child(glight)

	var steam_emitters: Array[GPUParticles3D] = []
	if DisplayServer.get_name() != "headless":
		for side_x in [-1.02, 1.02]:
			var steam := GPUParticles3D.new()
			steam.name = "PressurizedSteamVent_%s" % ("L" if side_x < 0.0 else "R")
			steam.amount = 28
			steam.lifetime = 0.95
			steam.one_shot = true
			steam.explosiveness = 0.88
			steam.emitting = false
			var spm := ParticleProcessMaterial.new()
			spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			spm.emission_box_extents = Vector3(0.18, 1.45, 0.95)
			spm.direction = Vector3(signf(side_x), 0.30, 0.25)
			spm.spread = 28.0
			spm.initial_velocity_min = 3.8
			spm.initial_velocity_max = 6.2
			spm.gravity = Vector3(0.0, 0.8, 0.0)
			spm.scale_min = 0.80
			spm.scale_max = 2.10
			steam.process_material = spm
			steam.draw_pass_1 = VfxFactory.create_foot_dust_quad()
			steam.material_override = VfxFactory.get_soft_smoke_material(Color(0.90, 0.96, 1.0, 0.56))
			steam.position = Vector3(side_x * 0.90, 2.65, -0.28)
			root.add_child(steam)
			steam_emitters.append(steam)

	_blast_gates[gate_id] = {
		"id": gate_id,
		"x": x_pos,
		"unlocked": start_unlocked,
		"auto_proximity": auto_proximity,
		"is_open": false,
		"progress": 0.0,
		"upper_leaf": upper_leaf,
		"lower_leaf": lower_leaf,
		"pistons": pistons,
		"collider_body": blocker,
		"halo_mat": status_mat,
		"light": glight,
		"steam_list": steam_emitters
	}


func _trigger_gate_open_fx(g: Dictionary, play_audio: bool = true) -> void:
	var halo_mat := g.get("halo_mat") as StandardMaterial3D
	var glight := g.get("light") as OmniLight3D
	# Crisp emerald green OPEN indicator!
	var open_col := Color("#2ef08a")
	if halo_mat != null:
		halo_mat.albedo_color = open_col.lightened(0.20)
		halo_mat.emission = open_col
	if glight != null:
		glight.light_color = open_col
	for s in g.get("steam_list", []):
		var sp := s as GPUParticles3D
		if sp != null and is_instance_valid(sp):
			sp.restart()
			sp.emitting = true
	if play_audio:
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_sfx"):
			am.call("play_sfx", "blast_gate_open", -1.5, 0.04)


func _apply_blast_gate_pose(g: Dictionary) -> void:
	var p := clampf(float(g["progress"]), 0.0, 1.0)
	var ease_p := p * p * (3.0 - 2.0 * p)
	var upper := g.get("upper_leaf") as Node3D
	var lower := g.get("lower_leaf") as Node3D
	if upper != null and is_instance_valid(upper):
		upper.position.y = ease_p * 3.18
	if lower != null and is_instance_valid(lower):
		lower.position.y = -ease_p * 2.72
	for rod in g.get("pistons", []):
		if rod is Node3D and is_instance_valid(rod):
			(rod as Node3D).position.y = 5.55 + ease_p * 1.15
	var blocker := g.get("collider_body") as StaticBody3D
	if blocker != null and is_instance_valid(blocker):
		blocker.collision_layer = 0 if (bool(g["is_open"]) or p >= 0.30) else 1


func _update_blast_gates(delta: float) -> void:
	for gate_id in _blast_gates.keys():
		var g: Dictionary = _blast_gates[gate_id]
		var target_p := 1.0 if bool(g["is_open"]) else 0.0
		var cur_p := float(g["progress"])
		if not is_equal_approx(cur_p, target_p):
			var rate := 2.6 if not bool(g["is_open"]) else 1.55
			cur_p = move_toward(cur_p, target_p, delta * rate)
			g["progress"] = cur_p
			_apply_blast_gate_pose(g)
		var halo_mat := g.get("halo_mat") as StandardMaterial3D
		if halo_mat != null:
			halo_mat.emission_energy_multiplier = 1.35 + 0.25 * sin(_fx_time * 3.4 + float(g["x"]) * 0.05)


func _update_cryo_specimens() -> void:
	for item in _cryo_specimens:
		var node := item["node"] as Node3D
		if is_instance_valid(node):
			var ph := float(item["phase"])
			node.position.y = float(item["base_y"]) + sin(_fx_time * 1.05 + ph) * 0.07
			node.rotation.y = sin(_fx_time * 0.42 + ph) * 0.14


func _update_surgical_arms() -> void:
	for item in _surgical_arms:
		var up := item["upper"] as Node3D
		var lo := item["lower"] as Node3D
		var ph := float(item["phase"])
		if is_instance_valid(up):
			up.rotation_degrees.z = sin(_fx_time * 0.72 + ph) * 14.0
		if is_instance_valid(lo):
			lo.rotation_degrees.z = -sin(_fx_time * 1.05 + ph * 1.4) * 20.0


# ==============================================================================
# ATMOSPHERE (CRYO-VAPOR FLOOR MIST, DUST MOTES) & DARK FOREGROUND PARALLAX LAYER
# ==============================================================================

func _build_atmosphere_and_foreground_parallax() -> void:
	## 1. Dark Foreground Parallax Layer (Z = +3.55 .. +4.40, strictly non-blocking to gameplay!)
	##    Sparse silhouetted overhead pipes, dark structural upper cross-beams & slim outer
	##    vertical cable conduits passing across the frame edges as the player runs.
	var fg := Node3D.new()
	fg.name = "ForegroundParallaxLayer"
	_world_root.add_child(fg)

	# Continuous dark silhouetted overhead foreground pipes high at top frame edge (Y >= 5.55)
	var fg_pipe_main := _create_cylinder("FgOverheadPipeMain", 0.16, 128.0, Vector3(60.0, 6.05, 3.85), Vector3(0.0, 0.0, 90.0), _foreground_dark_mat, fg, 8)
	var fg_pipe_sub := _create_cylinder("FgOverheadPipeSub", 0.095, 128.0, Vector3(60.0, 5.66, 4.15), Vector3(0.0, 0.0, 90.0), _foreground_dark_mat, fg, 8)
	var fg_beam_top := _create_visual_box("FgOverheadBeam", Vector3(128.0, 0.34, 0.28), Vector3(60.0, 6.52, 3.72), _foreground_dark_mat, fg)
	fg_pipe_main.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fg_pipe_sub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fg_beam_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Sparse silhouetted overhead cross-beam gussets & slim vertical outer cable conduits
	# Positioned carefully clear of Pod LZ-00, terminals, encounters, and Beat 4 center framing!
	for fx in [11.8, 28.8, 49.6, 70.6, 91.6, 106.2]:
		var strut := _create_visual_box("FgCrossBeam_%d" % int(fx), Vector3(0.24, 1.85, 0.26), Vector3(fx, 5.85, 3.82), _foreground_dark_mat, fg)
		strut.rotation_degrees.z = 28.0 if (int(fx) % 2 == 0) else -28.0
		strut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Slim dark foreground vertical cable conduit bundle sweeping smoothly in parallax
		var cond_a := _create_cylinder("FgVertConduitA_%d" % int(fx), 0.075, 7.6, Vector3(fx, 3.25, 4.18), Vector3.ZERO, _foreground_dark_mat, fg, 8)
		var cond_b := _create_cylinder("FgVertConduitB_%d" % int(fx), 0.048, 7.6, Vector3(fx + 0.16, 3.25, 4.24), Vector3.ZERO, _foreground_dark_mat, fg, 6)
		cond_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cond_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Small subtle industrial clamp brackets along the conduit
		for cy in [1.4, 3.8, 5.6]:
			var clamp_b := _create_visual_box("FgClamp_%d_%d" % [int(fx), int(cy * 10)], Vector3(0.32, 0.10, 0.18), Vector3(fx + 0.07, cy, 4.20), _dark_frame_mat, fg)
			clamp_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if DisplayServer.get_name() == "headless":
		return

	## 2. Low-lying drifting Cold Cryo-Vapor / Floor Mist hugging the deck near Cryo-Pods & Vents
	for mx in [4.2, 17.5, 27.2, 43.2, 62.0]:
		var mist := GPUParticles3D.new()
		mist.name = "CryoFloorMist_%d" % int(mx)
		mist.amount = 14
		mist.lifetime = 3.6
		mist.preprocess = 1.5
		mist.visibility_aabb = AABB(Vector3(-8, -1, -5), Vector3(16, 3, 10))
		var mpm := ParticleProcessMaterial.new()
		mpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		mpm.emission_box_extents = Vector3(4.2, 0.06, 1.4)
		mpm.direction = Vector3(0.92, -0.06, 0.18)
		mpm.spread = 18.0
		mpm.initial_velocity_min = 0.24
		mpm.initial_velocity_max = 0.56
		mpm.gravity = Vector3(0.0, -0.28, 0.0)
		mpm.scale_min = 1.65
		mpm.scale_max = 3.10
		mist.process_material = mpm
		mist.draw_pass_1 = VfxFactory.create_foot_dust_quad()
		mist.material_override = VfxFactory.get_soft_smoke_material(Color(0.68, 0.88, 0.98, 0.095))
		mist.position = Vector3(mx, 0.12, -1.65)
		_props_root.add_child(mist)

	## 3. Faint Floating Dust Motes catching overhead cold-white light beams
	var dust_mat := StandardMaterial3D.new()
	dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dust_mat.albedo_color = Color(0.84, 0.94, 1.0, 0.34)

	var dust_quad := QuadMesh.new()
	dust_quad.size = Vector2(0.032, 0.032)
	dust_quad.material = dust_mat

	for dx in [10.0, 42.0, 78.0, 113.0]:
		var motes := GPUParticles3D.new()
		motes.name = "LabLightDustMotes_%d" % int(dx)
		motes.amount = 34
		motes.lifetime = 5.5
		motes.preprocess = 2.0
		motes.visibility_aabb = AABB(Vector3(-16, -4, -6), Vector3(32, 10, 12))
		var dpm := ParticleProcessMaterial.new()
		dpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		dpm.emission_box_extents = Vector3(13.5, 2.8, 2.4)
		dpm.direction = Vector3(0.20, -0.15, 0.05)
		dpm.spread = 120.0
		dpm.initial_velocity_min = 0.04
		dpm.initial_velocity_max = 0.16
		dpm.gravity = Vector3(0.0, -0.02, 0.0)
		dpm.scale_min = 0.65
		dpm.scale_max = 1.45
		motes.process_material = dpm
		motes.draw_pass_1 = dust_quad
		motes.position = Vector3(dx, 3.6, -0.8)
		_props_root.add_child(motes)


# ==============================================================================
# ARCHITECTURAL DETAILS: PILASTERS, CONDUITS, STENCIL DECALS, STAIRS
# ==============================================================================

func _build_wall_pilaster(x_pos: float, z_pos: float, height: float, is_alert: bool) -> void:
	var root := Node3D.new()
	root.name = "WallPilaster_%d" % int(x_pos * 10)
	root.position = Vector3(x_pos, 0.0, z_pos)
	_world_root.add_child(root)

	_create_visual_box("KickPlate", Vector3(0.84, 1.32, 0.72), Vector3(0.0, 0.66, 0.08), _brushed_steel_mat, root)
	_create_visual_box("MainRib", Vector3(0.56, height, 0.46), Vector3(0.0, height * 0.5, 0.0), _titanium_mat, root)
	for side_f in [-0.26, 0.26]:
		_create_visual_box("SideFlange_%d" % int(side_f * 100), Vector3(0.14, height - 1.15, 0.22), Vector3(side_f, height * 0.5 + 0.45, 0.22), _ceramic_white_mat, root)
	var knee := _create_visual_box("UpperKnee", Vector3(0.52, 1.85, 0.56), Vector3(0.0, height - 1.12, 0.56), _titanium_mat, root)
	knee.rotation_degrees.x = 34.0
	var pip_col := Color("#ff3248") if is_alert else Color("#d8f4ff")
	var pip_mat := _make_emissive_mat(pip_col, pip_col, 1.05)
	var pip_lo := _create_visual_box("PilasterPipLo", Vector3(0.08, 0.82, 0.04), Vector3(0.0, 2.75, 0.26), pip_mat, root)
	pip_lo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_overhead_conduit_run(x_start: float, x_end: float, y_base: float, z_base: float, is_alert: bool) -> void:
	var span := x_end - x_start
	if span <= 2.0:
		return
	var mid_x := (x_start + x_end) * 0.5
	var run := Node3D.new()
	run.name = "OverheadConduitRun_%d" % int(x_start)
	_world_root.add_child(run)

	_create_visual_box("CableTrayDeck", Vector3(span, 0.06, 0.60), Vector3(mid_x, y_base + 0.46, z_base + 0.15), _titanium_mat, run)
	var ins_pipe := _create_cylinder("InsulatedPipe", 0.125, span, Vector3(mid_x, y_base + 0.16, z_base + 0.28), Vector3(0.0, 0.0, 90.0), _hose_white_mat, run, 8)
	var steel_pipe := _create_cylinder("SteelConduitPipe", 0.115, span, Vector3(mid_x, y_base - 0.12, z_base + 0.14), Vector3(0.0, 0.0, 90.0), _brushed_steel_mat, run, 8)
	var copper_pipe := _create_cylinder("CopperConduitPipe", 0.065, span, Vector3(mid_x, y_base + 0.34, z_base + 0.34), Vector3(0.0, 0.0, 90.0), _copper_pipe_mat if not is_alert else _dark_frame_mat, run, 8)
	ins_pipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	steel_pipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	copper_pipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_wall_diagnostic_console(x_pos: float, z_pos: float, accent_col: Color) -> void:
	var cons := Node3D.new()
	cons.name = "WallDiagConsole_%d" % int(x_pos * 10)
	cons.position = Vector3(x_pos, 0.0, z_pos)
	_world_root.add_child(cons)

	_create_visual_box("ConsoleChassis", Vector3(1.55, 1.32, 0.34), Vector3(0.0, 1.92, 0.0), _titanium_mat, cons)
	var shelf := _create_visual_box("ConsoleDesk", Vector3(1.48, 0.12, 0.52), Vector3(0.0, 1.24, 0.22), _dark_frame_mat, cons)
	shelf.rotation_degrees.x = 14.0
	_create_visual_box("ConsoleScrBg", Vector3(1.26, 0.88, 0.04), Vector3(0.0, 2.02, 0.17), _dark_frame_mat, cons)
	var scr_mat := _make_emissive_mat(accent_col.lightened(0.18), accent_col, 1.15)
	for bi in range(4):
		var bw := 0.92 if (bi % 2 == 0) else 0.58
		var bar := _create_visual_box("ConsoleLine_%d" % bi, Vector3(bw, 0.055, 0.02), Vector3(-0.14 + (0.92 - bw) * -0.5, 2.26 - float(bi) * 0.16, 0.21), scr_mat, cons)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_floor_hazard_strip(x_pos: float, z_pos: float, w: float, d: float, is_crimson: bool) -> void:
	var mat: Material = _hazard_crimson_mat if is_crimson else _hazard_amber_mat
	var plate := _create_visual_box("FloorHazard_%d_%d" % [int(x_pos * 10), int(z_pos * 10)], Vector3(w, 0.018, d), Vector3(x_pos, 0.011, z_pos), mat)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_walkable_stairs(prefix: String, x_start: float, x_end: float, y_bottom: float, y_top: float, z_center: float) -> void:
	var span := absf(x_end - x_start)
	var height := y_top - y_bottom
	var step_count := 14
	var dx := (x_end - x_start) / float(step_count)
	var dy := height / float(step_count)
	var step_w := absf(dx) + 0.08

	for si in range(step_count):
		var sx := x_start + dx * (float(si) + 0.5)
		var sy := y_bottom + dy * float(si + 1)
		_create_visual_box("%s_Step_%d" % [prefix, si], Vector3(step_w, 0.10, 2.05), Vector3(sx, sy - 0.05, z_center), _titanium_mat)
		if si % 3 == 0:
			var nosing := _create_visual_box("%s_Nose_%d" % [prefix, si], Vector3(0.06, 0.04, 2.02), Vector3(sx - signf(dx) * step_w * 0.45, sy - 0.01, z_center), _hazard_amber_mat)
			nosing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mid_x := (x_start + x_end) * 0.5
	var mid_y := (y_bottom + y_top) * 0.5
	var slope_len := sqrt(span * span + height * height)
	var slope_angle := atan2(height, span) * (1.0 if x_end > x_start else -1.0)
	for sz_off in [-0.98, 0.98]:
		var stringer := _create_visual_box("%s_Str_%d" % [prefix, int(sz_off * 100)], Vector3(slope_len, 0.22, 0.10), Vector3(mid_x, mid_y - 0.14, z_center + sz_off), _dark_frame_mat)
		stringer.rotation.z = slope_angle
		var rail := _create_visual_box("%s_Rail_%d" % [prefix, int(sz_off * 100)], Vector3(slope_len, 0.07, 0.07), Vector3(mid_x, mid_y + 0.88, z_center + sz_off), _hazard_amber_mat)
		rail.rotation.z = slope_angle

	var ramp_body := StaticBody3D.new()
	ramp_body.name = prefix + "_RampCollider"
	ramp_body.collision_layer = 1
	ramp_body.collision_mask = 0
	ramp_body.position = Vector3(mid_x, mid_y - 0.14, z_center)
	ramp_body.rotation.z = slope_angle
	_world_root.add_child(ramp_body)
	var rcol := CollisionShape3D.new()
	var rshape := BoxShape3D.new()
	rshape.size = Vector3(slope_len + 0.15, 0.24, 2.15)
	rcol.shape = rshape
	ramp_body.add_child(rcol)


func _spawn_stencil_decal(node_name: String, title: String, subtitle: String, pos: Vector3, _text_col: Color, accent_col: Color) -> Node3D:
	## Crisp orbital facility stencil decal mounted cleanly on brushed titanium bulkheads.
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	_world_root.add_child(root)

	var bar_mat := StandardMaterial3D.new()
	bar_mat.albedo_color = accent_col
	bar_mat.emission_enabled = true
	bar_mat.emission = accent_col
	bar_mat.emission_energy_multiplier = 0.55
	bar_mat.roughness = 0.42
	bar_mat.metallic = 0.25
	var accent_bar := _create_visual_box("StencilStripe", Vector3(5.6, 0.08, 0.02), Vector3(0.0, -0.34, 0.01), bar_mat, root)
	accent_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var title_lbl := Label3D.new()
	title_lbl.name = "StencilTitle"
	title_lbl.text = title
	title_lbl.font_size = 56
	title_lbl.pixel_size = 0.0085
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.modulate = Color("#d8e8f6")
	title_lbl.outline_size = 6
	title_lbl.outline_modulate = Color(0.03, 0.05, 0.08, 0.95)
	title_lbl.shaded = false
	title_lbl.double_sided = false
	title_lbl.position = Vector3(0.0, 0.06, 0.03)
	root.add_child(title_lbl)

	var sub_lbl := Label3D.new()
	sub_lbl.name = "StencilSub"
	sub_lbl.text = subtitle
	sub_lbl.font_size = 24
	sub_lbl.pixel_size = 0.0062
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub_lbl.modulate = Color("#9cb6cc")
	sub_lbl.outline_size = 4
	sub_lbl.outline_modulate = Color(0.03, 0.05, 0.08, 0.92)
	sub_lbl.shaded = false
	sub_lbl.double_sided = false
	sub_lbl.position = Vector3(0.0, -0.56, 0.03)
	root.add_child(sub_lbl)
	return root


func _spawn_ladder(world_x: float, bottom_y: float, top_y: float, climb_z: float, opts: Dictionary = {}) -> Ladder3D:
	var lad := LADDER_SCRIPT.new() as Ladder3D
	_props_root.add_child(lad)
	lad.setup_ladder(world_x, bottom_y, top_y, climb_z, opts)
	return lad


func _spawn_prologue_enforcer(pos: Vector3, archetype: String, title: String, tuned_hp: float, dmg_yellow: float) -> EnemyEnforcer:
	var en := ENEMY_ENFORCER_SCRIPT.new() as EnemyEnforcer
	en.enemy_archetype = archetype
	en.enemy_title = title
	en.position = pos
	_entities_root.add_child(en)
	en.global_position = pos
	en.max_hp = tuned_hp
	if en.health != null:
		en.health.max_hp = tuned_hp
		en.health.current_hp = tuned_hp
	en.scrap_drop = 0
	if en._cfg is Dictionary:
		en._cfg = en._cfg.duplicate(true)
		en._cfg["dmg_yellow"] = dmg_yellow
		en._cfg["dmg_red"] = dmg_yellow + 7.0
	return en


func _create_solid_block(block_name: String, sz: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = block_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	_world_root.add_child(body)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	col.shape = shape
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	return body


func _create_visual_box(box_name: String, sz: Vector3, pos: Vector3, mat: Material, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = box_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	(parent if parent != null else _world_root).add_child(mi)
	return mi


func _create_cylinder(cyl_name: String, radius: float, height: float, pos: Vector3, rot_deg: Vector3, mat: Material, parent: Node = null, radial_segs: int = 14) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = cyl_name
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = radial_segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	(parent if parent != null else _world_root).add_child(mi)
	return mi


func _add_collider_box(body: StaticBody3D, sz: Vector3, pos: Vector3) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	col.shape = shape
	col.position = pos
	body.add_child(col)


func _make_emissive_mat(albedo: Color, emit_col: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.emission_enabled = true
	mat.emission = emit_col
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.35
	return mat
