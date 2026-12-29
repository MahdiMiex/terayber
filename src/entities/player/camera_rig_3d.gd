class_name CameraRig3D
extends Node3D

## Cinematic Camera3D (FOV=36, offset Y=+2.75 Z=13.8, pitch=-8.5 deg),
## dynamic sprint/rooftop pullback (Z=15.2) & combat/dialogue zoom (Z=12.6),
## live V-key zoom preset cycling (Close / Cinematic Default / Wide),
## subtle far DOF blur, look-ahead, micro-shake, slim rain streaks, and splash rings.

const DEFAULT_FOV: float = 38.0
const BASE_OFFSET: Vector3 = Vector3(0.0, 2.50, 13.8)
const PULLBACK_Z: float = 15.2
const CLOSE_ZOOM_Z: float = 12.6
const BASE_PITCH_DEG: float = -5.2

const PRESET_Z_DELTAS: Array[float] = [-1.6, 0.0, 2.2]
const PRESET_Y_DELTAS: Array[float] = [-0.18, 0.0, 0.25]

var target: Node3D
var camera: Camera3D

var _current_offset: Vector3 = BASE_OFFSET
var _current_pitch_deg: float = BASE_PITCH_DEG
var _current_lookahead_x: float = 0.0
var _shake_trauma: float = 0.0
var _shake_kick: Vector2 = Vector2.ZERO
var _shake_time: float = 0.0
var _shake_roll_deg: float = 0.0
var _zoom_punch_target_fov: float = 0.0
var _zoom_punch_current_fov: float = 0.0
var _zoom_punch_target_z: float = 0.0
var _zoom_punch_current_z: float = 0.0
var _zoom_punch_hold_timer: float = 0.0
var _zoom_punch_return_sec: float = 0.42
var _last_wall_usec: int = 0
var _menu_time: float = 0.0
var _sprint_hold_timer: float = 0.0
var _rain_particles: GPUParticles3D
var _splash_particles: GPUParticles3D
var _rain_floor_collider: GPUParticlesCollisionBox3D
var _rain_mat: ShaderMaterial
var _splash_mat: StandardMaterial3D
var _rain_active: bool = true
var _rain_depth_fade: float = 1.0
var _last_rain_factor: float = -1.0
var _harbor_altitude_blend: float = 0.0
var _harbor_swing_blend: float = 0.0
var _cached_is_d07_known: bool = false
var _cached_is_d07: bool = false
var _cached_is_non_rain_known: bool = false
var _cached_is_non_rain: bool = false
var _cached_player_fallback: Node3D = null
var _cached_enemies: Array[Node3D] = []
var _enemy_group_refresh_timer: float = 0.0
var _combat_poll_timer: float = 0.0
var _cached_in_combat: bool = false
var _cached_rain_emitters: Array[GPUParticles3D] = []
var _rain_group_refresh_timer: float = 0.0
var _rain_emitters_initialized: bool = false
var _cutscene_pan_active: bool = false
var _cutscene_focus_world_pos: Vector3 = Vector3.ZERO
var _cutscene_zoom_z: float = -1.0
var _cutscene_blend_speed: float = 3.2
var _cutscene_return_timer: float = 0.0
var _cutscene_return_duration: float = 1.15

const COMBAT_POLL_INTERVAL_SEC: float = 0.125
const GROUP_REFRESH_INTERVAL_SEC: float = 0.50


func _ready() -> void:
	_last_wall_usec = Time.get_ticks_usec()
	camera = get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		add_child(camera)

	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = DEFAULT_FOV
	camera.near = 0.1
	camera.far = 220.0
	camera.current = true

	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = false
	attrs.dof_blur_far_distance = 26.0
	attrs.dof_blur_far_transition = 28.0
	attrs.dof_blur_near_enabled = false
	attrs.dof_blur_near_distance = 11.4
	attrs.dof_blur_near_transition = 2.0
	attrs.dof_blur_amount = 0.08
	camera.attributes = attrs

	_connect_combat_fx_signals()
	_setup_rain_and_splashes()


func _connect_combat_fx_signals() -> void:
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx == null:
		return
	if cfx.has_signal("trauma_shake_requested") and not cfx.is_connected("trauma_shake_requested", add_shake):
		cfx.connect("trauma_shake_requested", add_shake)
	if cfx.has_signal("camera_zoom_punch_requested") and not cfx.is_connected("camera_zoom_punch_requested", trigger_zoom_punch):
		cfx.connect("camera_zoom_punch_requested", trigger_zoom_punch)
	if cfx.has_signal("screen_shake_setting_changed") and not cfx.is_connected("screen_shake_setting_changed", _on_screen_shake_setting_changed):
		cfx.connect("screen_shake_setting_changed", _on_screen_shake_setting_changed)


func _on_screen_shake_setting_changed(enabled: bool) -> void:
	if not enabled:
		_shake_trauma = 0.0
		_shake_kick = Vector2.ZERO
		_shake_roll_deg = 0.0
		if camera != null:
			camera.position = Vector3.ZERO
			camera.rotation_degrees.z = 0.0


func _is_shake_allowed() -> bool:
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("is_screen_shake_enabled"):
		return bool(cfx.call("is_screen_shake_enabled"))
	return true


func _unhandled_input(event: InputEvent) -> void:
	if GameState.is_ui_open() or _cutscene_pan_active:
		return
	if event.is_action_pressed("toggle_camera_zoom"):
		GameState.cycle_camera_zoom_preset()
		get_viewport().set_input_as_handled()


func _setup_rain_and_splashes() -> void:
	if DisplayServer.get_name() == "headless":
		return

	PixelArtFactory.ensure_initialized()

	# 1. Fine, crisp ~14 deg wind-slanted rain droplets restricted to street/midground Z (-9.2..+5.2),
	# never passing directly in front of the camera lens at Z=8.8..16.0
	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "RainStreaks"
	_rain_particles.amount = 440
	_rain_particles.lifetime = 0.68
	_rain_particles.preprocess = 0.7
	_rain_particles.visibility_aabb = AABB(Vector3(-30, -18, -14), Vector3(60, 36, 28))

	var proc := ParticleProcessMaterial.new()
	proc.particle_flag_align_y = true
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(24.0, 1.0, 7.2)
	proc.direction = Vector3(-0.24, -0.97, 0.0)
	proc.spread = 1.6
	proc.initial_velocity_min = 22.0
	proc.initial_velocity_max = 26.0
	proc.gravity = Vector3.ZERO
	proc.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	_rain_particles.process_material = proc

	var streak_mesh := BoxMesh.new()
	streak_mesh.size = Vector3(0.011, 0.34, 0.011)
	var rain_shader := Shader.new()
	rain_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

uniform vec4 albedo_color : source_color = vec4(0.72, 0.88, 0.98, 0.28);
uniform float floor_clip_y = 0.04;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (v_world_pos.y < floor_clip_y) {
		discard;
	}
	ALBEDO = albedo_color.rgb;
	ALPHA = albedo_color.a;
}
"""
	var rain_mat := ShaderMaterial.new()
	rain_mat.shader = rain_shader
	rain_mat.set_shader_parameter("albedo_color", Color(0.72, 0.88, 0.98, 0.28))
	rain_mat.set_shader_parameter("floor_clip_y", 0.04)
	_rain_mat = rain_mat
	streak_mesh.material = rain_mat

	_rain_particles.draw_pass_1 = streak_mesh
	_rain_particles.position = Vector3(1.2, 8.8, -15.6)
	add_child(_rain_particles)

	# Physical street-level particle collider (X = -35..+220, top face at Y = 0.04) paired with
	# the shader floor_clip_y so zero raindrops ever penetrate asphalt into the underground tunnel.
	if not _is_non_rain_scene():
		_rain_floor_collider = GPUParticlesCollisionBox3D.new()
		_rain_floor_collider.name = "RainStreetFloorCollider"
		_rain_floor_collider.size = Vector3(255.0, 16.0, 36.0)
		_rain_floor_collider.top_level = true
		add_child(_rain_floor_collider)
		_rain_floor_collider.global_position = Vector3(92.5, -7.96, 0.0)

	# 2. Crisp ground rain-splash rings on the wet asphalt surface
	_splash_particles = GPUParticles3D.new()
	_splash_particles.name = "RainSplashes"
	_splash_particles.amount = 160
	_splash_particles.lifetime = 0.26
	_splash_particles.visibility_aabb = AABB(Vector3(-26, -4, -14), Vector3(52, 8, 28))

	var s_proc := ParticleProcessMaterial.new()
	s_proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	s_proc.emission_box_extents = Vector3(18.0, 0.015, 4.2)
	s_proc.direction = Vector3(0.0, 1.0, 0.0)
	s_proc.spread = 8.0
	s_proc.initial_velocity_min = 0.01
	s_proc.initial_velocity_max = 0.03
	s_proc.gravity = Vector3.ZERO
	s_proc.scale_min = 0.60
	s_proc.scale_max = 1.25
	_splash_particles.process_material = s_proc

	var splash_mesh := QuadMesh.new()
	splash_mesh.size = Vector2(0.16, 0.16)
	splash_mesh.orientation = PlaneMesh.FACE_Y
	var splash_mat := StandardMaterial3D.new()
	splash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	splash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	splash_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	splash_mat.albedo_texture = PixelArtFactory.get_rain_splash_ring_texture()
	splash_mat.albedo_color = Color(0.75, 0.90, 1.0, 0.30)
	_splash_mat = splash_mat
	splash_mesh.material = splash_mat
	_splash_particles.draw_pass_1 = splash_mesh
	add_child(_splash_particles)
	_update_rain_visibility()


func add_shake(amount: float, dir: Vector2 = Vector2.ZERO) -> void:
	if not _is_shake_allowed():
		_shake_trauma = 0.0
		_shake_kick = Vector2.ZERO
		_shake_roll_deg = 0.0
		return
	if amount <= 0.0:
		return
	_shake_trauma = clampf(_shake_trauma + amount, 0.0, 1.0)
	if dir.length_squared() > 0.0001:
		_shake_kick += dir.normalized() * clampf(amount * 0.45, 0.03, 0.22)
		if _shake_kick.length() > 0.26:
			_shake_kick = _shake_kick.normalized() * 0.26


func trigger_zoom_punch(fov_delta: float, z_delta: float = -0.60, hold_sec: float = 0.14, return_sec: float = 0.42) -> void:
	var clamped_fov := clampf(fov_delta, -6.0, 0.0)
	var clamped_z := clampf(z_delta, -1.0, 0.0)
	_zoom_punch_target_fov = minf(_zoom_punch_target_fov, clamped_fov) if _zoom_punch_hold_timer > 0.0 else clamped_fov
	_zoom_punch_target_z = minf(_zoom_punch_target_z, clamped_z) if _zoom_punch_hold_timer > 0.0 else clamped_z
	_zoom_punch_hold_timer = maxf(_zoom_punch_hold_timer, maxf(0.02, hold_sec))
	_zoom_punch_return_sec = clampf(return_sec, 0.30, 0.70)


func get_shake_trauma() -> float:
	return _shake_trauma


func get_zoom_punch_fov() -> float:
	return _zoom_punch_current_fov


func get_zoom_punch_z() -> float:
	return _zoom_punch_current_z


func start_cutscene_pan(focus_world_pos: Vector3, zoom_z: float = -1.0, blend_speed: float = 3.2) -> void:
	_cutscene_pan_active = true
	_cutscene_focus_world_pos = focus_world_pos
	_cutscene_zoom_z = zoom_z
	_cutscene_blend_speed = maxf(0.4, blend_speed)
	_cutscene_return_timer = 0.0


func update_cutscene_target(focus_world_pos: Vector3, zoom_z: float = -1.0) -> void:
	_cutscene_focus_world_pos = focus_world_pos
	if zoom_z > 0.0:
		_cutscene_zoom_z = zoom_z


func snap_cutscene_pan(focus_world_pos: Vector3, zoom_z: float = -1.0, blend_speed: float = 3.2) -> void:
	start_cutscene_pan(focus_world_pos, zoom_z, blend_speed)
	_current_pitch_deg = BASE_PITCH_DEG
	_current_lookahead_x = 0.0
	_shake_trauma = 0.0
	_shake_kick = Vector2.ZERO
	_shake_roll_deg = 0.0
	global_position = _compute_cutscene_camera_pos(focus_world_pos, zoom_z)
	if camera != null:
		camera.fov = DEFAULT_FOV
		camera.position = Vector3.ZERO
		camera.rotation_degrees = Vector3(_current_pitch_deg, 0.0, 0.0)
	_update_rain_visibility(0.0)
	_update_splash_height()
	_update_foreground_dof()


func end_cutscene_pan(return_duration: float = 1.15) -> void:
	if not _cutscene_pan_active:
		return
	_cutscene_pan_active = false
	_cutscene_return_duration = maxf(0.35, return_duration)
	_cutscene_return_timer = _cutscene_return_duration


func is_cutscene_pan_active() -> bool:
	return _cutscene_pan_active


func _compute_cutscene_camera_pos(focus_world_pos: Vector3, zoom_z: float) -> Vector3:
	var desired_z := maxf(4.2, zoom_z) if zoom_z > 0.0 else BASE_OFFSET.z
	var pitch_rad := deg_to_rad(-BASE_PITCH_DEG)
	var dz := maxf(0.0, desired_z - focus_world_pos.z)
	var pitch_y_comp := tan(pitch_rad) * dz
	return Vector3(focus_world_pos.x, focus_world_pos.y + pitch_y_comp, desired_z)


func snap_to_target() -> void:
	if target == null:
		return
	_shake_trauma = 0.0
	_shake_kick = Vector2.ZERO
	_shake_roll_deg = 0.0
	_zoom_punch_target_fov = 0.0
	_zoom_punch_current_fov = 0.0
	_zoom_punch_target_z = 0.0
	_zoom_punch_current_z = 0.0
	_zoom_punch_hold_timer = 0.0
	_cutscene_return_timer = 0.0
	_harbor_altitude_blend = _compute_target_harbor_altitude_blend()
	_harbor_swing_blend = 1.0 if (_is_district_07_scene() and target.has_method("is_swinging") and bool(target.call("is_swinging"))) else 0.0
	var framing := _compute_desired_framing(0.0)
	_current_offset = framing["offset"]
	_current_pitch_deg = framing["pitch"]
	_current_lookahead_x = 0.0
	global_position = target.global_position + _current_offset
	if camera != null:
		camera.fov = framing["fov"]
		camera.position = Vector3.ZERO
		camera.rotation_degrees = Vector3(_current_pitch_deg, 0.0, 0.0)
	_rain_depth_fade = _compute_target_depth_rain_factor()
	_last_rain_factor = -1.0
	_rain_emitters_initialized = false
	_combat_poll_timer = 0.0
	_enemy_group_refresh_timer = 0.0
	_update_rain_visibility(0.0)
	_update_splash_height()
	_update_foreground_dof()


func _process(delta: float) -> void:
	if camera == null:
		return

	var now_usec := Time.get_ticks_usec()
	var real_dt := clampf(float(now_usec - _last_wall_usec) / 1000000.0, 0.0, 0.05) if _last_wall_usec > 0 else clampf(delta, 0.0, 0.05)
	_last_wall_usec = now_usec

	if GameState.is_modal_open("main_menu"):
		_menu_time += delta
		_shake_trauma = 0.0
		_shake_kick = Vector2.ZERO
		_shake_roll_deg = 0.0
		_zoom_punch_current_fov = 0.0
		_zoom_punch_current_z = 0.0
		_zoom_punch_hold_timer = 0.0
		var vista_pos := Vector3(
			-7.5 + sin(_menu_time * 0.32) * 1.6,
			7.25 + cos(_menu_time * 0.25) * 0.20,
			14.6
		)
		global_position = global_position.lerp(vista_pos, 1.0 - exp(-2.5 * delta))
		camera.fov = lerpf(camera.fov, DEFAULT_FOV, 1.0 - exp(-3.0 * delta))
		camera.rotation_degrees = Vector3(BASE_PITCH_DEG, 0.0, 0.0)
		camera.position = Vector3.ZERO
		_update_rain_visibility(delta)
		_update_splash_height()
		return

	if _cutscene_pan_active:
		_zoom_punch_hold_timer = 0.0
		_zoom_punch_target_fov = 0.0
		_zoom_punch_target_z = 0.0
		_zoom_punch_current_fov = lerpf(_zoom_punch_current_fov, 0.0, 1.0 - exp(-8.0 * real_dt))
		_zoom_punch_current_z = lerpf(_zoom_punch_current_z, 0.0, 1.0 - exp(-8.0 * real_dt))
		var pan_blend := 1.0 - exp(-_cutscene_blend_speed * delta)
		_current_pitch_deg = lerpf(_current_pitch_deg, BASE_PITCH_DEG, 1.0 - exp(-4.0 * delta))
		_current_lookahead_x = lerpf(_current_lookahead_x, 0.0, 1.0 - exp(-4.5 * delta))
		camera.fov = lerpf(camera.fov, DEFAULT_FOV, 1.0 - exp(-4.0 * real_dt))
		var cut_pos := _compute_cutscene_camera_pos(_cutscene_focus_world_pos, _cutscene_zoom_z)
		global_position = global_position.lerp(cut_pos, pan_blend)
		if not _is_shake_allowed():
			_shake_trauma = 0.0
			_shake_kick = Vector2.ZERO
			_shake_roll_deg = 0.0
			camera.position = Vector3.ZERO
		elif _shake_trauma > 0.0 or _shake_kick.length_squared() > 0.00001:
			_shake_time += real_dt
			var shake_sq := _shake_trauma * _shake_trauma
			var ox := (sin(_shake_time * 34.0) * 0.65 + sin(_shake_time * 57.0 + 1.3) * 0.35) * 0.28 * shake_sq
			var oy := (cos(_shake_time * 29.0 + 0.7) * 0.65 + sin(_shake_time * 49.0 + 2.1) * 0.35) * 0.22 * shake_sq
			_shake_roll_deg = (sin(_shake_time * 25.0 + 0.4) * 0.65 + cos(_shake_time * 43.0) * 0.35) * 1.45 * shake_sq
			camera.position = Vector3(_shake_kick.x * 0.65 + ox, _shake_kick.y * 0.65 + oy, 0.0)
			_shake_trauma = maxf(0.0, _shake_trauma - real_dt * 1.85)
			_shake_kick = _shake_kick.lerp(Vector2.ZERO, 1.0 - exp(-22.0 * real_dt))
			if _shake_trauma <= 0.0001:
				_shake_trauma = 0.0
				_shake_roll_deg = 0.0
		else:
			_shake_roll_deg = 0.0
			camera.position = Vector3.ZERO
		camera.rotation_degrees = Vector3(_current_pitch_deg, 0.0, _shake_roll_deg)
		_update_rain_visibility(delta)
		_update_splash_height()
		_update_foreground_dof()
		return

	if target == null:
		return

	# Update dynamic parry/finisher camera punch-in zoom in real wall-clock time
	if _zoom_punch_hold_timer > 0.0:
		_zoom_punch_hold_timer = maxf(0.0, _zoom_punch_hold_timer - real_dt)
		var punch_in_blend := 1.0 - exp(-22.0 * real_dt)
		_zoom_punch_current_fov = lerpf(_zoom_punch_current_fov, _zoom_punch_target_fov, punch_in_blend)
		_zoom_punch_current_z = lerpf(_zoom_punch_current_z, _zoom_punch_target_z, punch_in_blend)
		if _zoom_punch_hold_timer <= 0.0:
			_zoom_punch_target_fov = 0.0
			_zoom_punch_target_z = 0.0
	else:
		var return_rate := 5.6 / maxf(0.25, _zoom_punch_return_sec)
		var return_blend := 1.0 - exp(-return_rate * real_dt)
		_zoom_punch_current_fov = lerpf(_zoom_punch_current_fov, 0.0, return_blend)
		_zoom_punch_current_z = lerpf(_zoom_punch_current_z, 0.0, return_blend)
		if absf(_zoom_punch_current_fov) < 0.015:
			_zoom_punch_current_fov = 0.0
		if absf(_zoom_punch_current_z) < 0.008:
			_zoom_punch_current_z = 0.0

	var framing := _compute_desired_framing(delta)
	var desired_offset: Vector3 = framing["offset"]
	var desired_pitch: float = framing["pitch"]
	var desired_fov: float = clampf(float(framing["fov"]) + _zoom_punch_current_fov, 28.0, 50.0)

	var blend := 1.0 - exp(-4.5 * delta)
	_current_offset = _current_offset.lerp(desired_offset, blend)
	_current_pitch_deg = lerpf(_current_pitch_deg, desired_pitch, blend)
	var fov_blend := 1.0 - exp((-16.0 if absf(_zoom_punch_current_fov) > 0.05 else -4.5) * real_dt)
	camera.fov = lerpf(camera.fov, desired_fov, fov_blend)

	var lookahead_target := 0.0
	var is_d07_high := _is_district_07_scene() and (_harbor_altitude_blend > 0.05 or _harbor_swing_blend > 0.05)
	if not bool(framing.get("lock_lookahead", false)):
		var facing := 1.0
		if target.has_method("get_facing_dir"):
			facing = float(target.call("get_facing_dir"))
		lookahead_target = facing * (1.6 + 1.15 * _harbor_altitude_blend)
		if is_d07_high and target is CharacterBody3D:
			var vel_x := (target as CharacterBody3D).velocity.x
			var vel_lead := clampf(vel_x * 0.24, -3.4, 3.4)
			lookahead_target = lerpf(lookahead_target, vel_lead + facing * 1.45, maxf(_harbor_swing_blend, _harbor_altitude_blend * 0.65))
	_current_lookahead_x = lerpf(_current_lookahead_x, lookahead_target, 1.0 - exp(-4.2 * delta))

	var desired_z := maxf(8.2, _current_offset.z + _zoom_punch_current_z)
	var target_focus_y := target.global_position.y
	if _is_district_07_scene() and target.has_method("get_active_swing_anchor"):
		var active_anc := target.call("get_active_swing_anchor") as Node3D
		if active_anc != null and is_instance_valid(active_anc):
			# Frame both the swinging operative AND the overhead pulley hook + taut grapple tether!
			target_focus_y = lerpf(target.global_position.y, active_anc.global_position.y - 1.2, 0.24)
	var desired_pos := Vector3(
		target.global_position.x + _current_offset.x + _current_lookahead_x,
		target_focus_y + _current_offset.y,
		desired_z
	)
	var xz_damp_rate := 7.8
	var is_climbing_target := target.has_method("is_climbing") and bool(target.call("is_climbing"))
	var is_swinging_target := _is_district_07_scene() and target.has_method("is_swinging") and bool(target.call("is_swinging"))
	var y_damp_rate := 7.2 if is_climbing_target else (6.8 if is_swinging_target else 5.0)
	if _cutscene_return_timer > 0.0:
		_cutscene_return_timer = maxf(0.0, _cutscene_return_timer - delta)
		var ret_t := clampf(1.0 - (_cutscene_return_timer / maxf(0.35, _cutscene_return_duration)), 0.0, 1.0)
		xz_damp_rate = lerpf(2.8, xz_damp_rate, ret_t * ret_t)
		y_damp_rate = lerpf(2.8, y_damp_rate, ret_t * ret_t)
	var blend_xz := 1.0 - exp(-xz_damp_rate * delta)
	var blend_y := 1.0 - exp(-y_damp_rate * delta)
	global_position = Vector3(
		lerpf(global_position.x, desired_pos.x, blend_xz),
		lerpf(global_position.y, desired_pos.y, blend_y),
		lerpf(global_position.z, desired_pos.z, blend_xz)
	)

	# Decaying nonlinear (trauma^2) horizontal/vertical + slight roll screen shake
	if not _is_shake_allowed():
		_shake_trauma = 0.0
		_shake_kick = Vector2.ZERO
		_shake_roll_deg = 0.0
		camera.position = Vector3.ZERO
	elif _shake_trauma > 0.0 or _shake_kick.length_squared() > 0.00001:
		_shake_time += real_dt
		var shake_sq := _shake_trauma * _shake_trauma
		var ox := (sin(_shake_time * 31.0) * 0.65 + sin(_shake_time * 53.0 + 1.3) * 0.35) * 0.42 * shake_sq
		var oy := (cos(_shake_time * 27.0 + 0.7) * 0.65 + sin(_shake_time * 47.0 + 2.1) * 0.35) * 0.30 * shake_sq
		_shake_roll_deg = (sin(_shake_time * 23.0 + 0.4) * 0.65 + cos(_shake_time * 41.0) * 0.35) * 1.95 * shake_sq
		camera.position = Vector3(_shake_kick.x + ox, _shake_kick.y + oy, 0.0)
		_shake_trauma = maxf(0.0, _shake_trauma - real_dt * 1.55)
		_shake_kick = _shake_kick.lerp(Vector2.ZERO, 1.0 - exp(-24.0 * real_dt))
		if _shake_trauma <= 0.0001:
			_shake_trauma = 0.0
			_shake_roll_deg = 0.0
	else:
		_shake_roll_deg = 0.0
		camera.position = Vector3.ZERO

	camera.rotation_degrees = Vector3(_current_pitch_deg, 0.0, _shake_roll_deg)

	_update_rain_visibility(delta)
	_update_splash_height()
	_update_foreground_dof()


func _compute_desired_framing(delta: float) -> Dictionary:
	var preset := clampi(GameState.camera_zoom_preset, 0, PRESET_Z_DELTAS.size() - 1)
	var z_delta: float = PRESET_Z_DELTAS[preset]
	var y_delta: float = PRESET_Y_DELTAS[preset]

	# Live character customization preview framing: pull slightly closer & offset right so player is left-center
	if GameState.is_modal_open("wardrobe") or GameState.is_modal_open("pda_customize"):
		return {
			"offset": Vector3(1.65, 1.80, 8.8),
			"pitch": -6.0,
			"fov": DEFAULT_FOV,
			"lock_lookahead": true
		}

	if target is CharacterBody3D:
		var vel_x := absf((target as CharacterBody3D).velocity.x)
		if vel_x > 5.3:
			_sprint_hold_timer = minf(1.2, _sprint_hold_timer + delta)
		else:
			_sprint_hold_timer = maxf(0.0, _sprint_hold_timer - delta * 2.5)
	else:
		_sprint_hold_timer = 0.0

	var desired_z := BASE_OFFSET.z
	var desired_y := BASE_OFFSET.y
	var desired_pitch := BASE_PITCH_DEG
	var in_interior := GameState.in_interior or target.global_position.y < -15.0
	var in_underground := (not in_interior) and target.global_position.y < -1.5
	var on_elevated := target.global_position.y > 2.4
	var in_dialogue := GameState.is_modal_open("dialogue")
	var in_combat := _poll_is_in_active_combat(delta)

	if in_interior:
		desired_z = 10.6
		desired_y = 2.05
		desired_pitch = -6.0
	elif in_underground:
		desired_z = 11.6
		desired_y = 2.05
		desired_pitch = -5.5
	elif in_combat or in_dialogue:
		desired_z = CLOSE_ZOOM_Z
		desired_y = 2.55
	elif on_elevated or _sprint_hold_timer >= 0.35:
		desired_z = PULLBACK_Z
		desired_y = 2.95

	if (in_interior or in_underground) and (in_combat or in_dialogue):
		desired_z = minf(desired_z, 10.8)
		desired_y = 1.95

	var desired_fov := DEFAULT_FOV
	# Elevated-Diorama Coastal Framing & High-Altitude Panoramic Crane Camera —
	# STRICTLY isolated to Port Sector 07 (district_07.tscn)! Zero changes to Sector 04, Spire, or Cloudhaven.
	if _is_district_07_scene() and not in_interior and not in_dialogue:
		var target_alt := _compute_target_harbor_altitude_blend()
		var swinging_now := target.has_method("is_swinging") and bool(target.call("is_swinging"))
		var target_swing := 1.0 if swinging_now else 0.0
		if delta <= 0.0:
			_harbor_altitude_blend = target_alt
			_harbor_swing_blend = target_swing
		else:
			var alt_rate := 2.9 if target_alt >= _harbor_altitude_blend else 2.2
			_harbor_altitude_blend = lerpf(_harbor_altitude_blend, target_alt, 1.0 - exp(-alt_rate * delta))
			_harbor_swing_blend = lerpf(_harbor_swing_blend, target_swing, 1.0 - exp(-3.4 * delta))

		var high_blend := maxf(_harbor_altitude_blend, _harbor_swing_blend)
		var street_diorama_blend := clampf(1.0 - high_blend, 0.0, 1.0)
		# Street-level elevated HD-2D diorama framing (+1.50m height, -7.2 deg downward pitch, +1.2m Z)
		# so the broad sunlit pier deck, front quay drop-off wall, open turquoise basin, receding piers & arch bridge read as ONE 3D space!
		if street_diorama_blend > 0.004:
			desired_y += 1.50 * street_diorama_blend
			desired_z += 1.20 * street_diorama_blend
			desired_pitch = lerpf(desired_pitch, -7.2, street_diorama_blend)
			desired_fov = lerpf(desired_fov, 41.0, street_diorama_blend)

		if _harbor_altitude_blend > 0.004 or _harbor_swing_blend > 0.004:
			# Pull back +4.5m..+7.4m smoothly so player sees sweeping crane skyline, overhead hooks, ships & diagonal arch bridge!
			var extra_z := lerpf(0.0, 6.1, _harbor_altitude_blend) + 1.35 * _harbor_swing_blend
			var extra_y := lerpf(0.0, 1.25, _harbor_altitude_blend) + 0.65 * _harbor_swing_blend
			desired_z += extra_z
			desired_y += extra_y
			desired_pitch = lerpf(desired_pitch, -6.5, maxf(_harbor_altitude_blend, _harbor_swing_blend * 0.85))
			desired_fov = lerpf(desired_fov, 41.8, maxf(_harbor_altitude_blend, _harbor_swing_blend * 0.90))
	else:
		_harbor_altitude_blend = 0.0
		_harbor_swing_blend = 0.0

	return {
		"offset": Vector3(0.0, desired_y + y_delta, desired_z + z_delta),
		"pitch": desired_pitch,
		"fov": desired_fov,
		"lock_lookahead": in_dialogue
	}


func _is_district_07_scene() -> bool:
	if _cached_is_d07_known:
		return _cached_is_d07
	if get_parent() != null and get_parent().name == "District07":
		_cached_is_d07 = true
		_cached_is_d07_known = true
		return true
	var sp := _resolve_active_scene_path().to_lower()
	if not sp.is_empty():
		_cached_is_d07 = sp.ends_with("district_07.tscn")
		_cached_is_d07_known = true
		return _cached_is_d07
	return false


func _compute_target_harbor_altitude_blend() -> float:
	if target == null or not _is_district_07_scene():
		return 0.0
	var py := target.global_position.y
	var swinging := target.has_method("is_swinging") and bool(target.call("is_swinging"))
	if swinging:
		return clampf(maxf((py - 3.0) / 11.5, 0.76), 0.0, 1.0)
	if py > 4.5:
		return clampf((py - 4.5) / 11.5, 0.0, 1.0)
	if py < 3.0:
		return 0.0
	# Smooth hysteresis band (3.0..4.5m) eases cleanly down to street framing
	return clampf(_harbor_altitude_blend * 0.45, 0.0, 1.0)


func get_harbor_altitude_blend() -> float:
	return _harbor_altitude_blend


func _resolve_active_scene_path() -> String:
	if owner != null and not owner.scene_file_path.is_empty():
		return owner.scene_file_path
	if get_parent() != null and not get_parent().scene_file_path.is_empty():
		return get_parent().scene_file_path
	if get_tree() != null and get_tree().current_scene != null and not get_tree().current_scene.scene_file_path.is_empty():
		return get_tree().current_scene.scene_file_path
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null:
		return str(zm.get("current_zone_scene"))
	return ""


func _is_non_rain_scene() -> bool:
	if _cached_is_non_rain_known:
		return _cached_is_non_rain
	if get_parent() != null and (
		get_parent().name == "SyndicateSpire"
		or get_parent().name == "EdenSanctuary"
		or get_parent().name == "District07"
		or get_parent().name == "PrologueLab"
	):
		_cached_is_non_rain = true
		_cached_is_non_rain_known = true
		return true
	var sp := _resolve_active_scene_path().to_lower()
	if not sp.is_empty():
		_cached_is_non_rain = (
			sp.ends_with("syndicate_spire.tscn")
			or sp.ends_with("eden_sanctuary.tscn")
			or sp.ends_with("district_07.tscn")
			or sp.ends_with("prologue_lab.tscn")
		)
		_cached_is_non_rain_known = true
		return _cached_is_non_rain
	return false


func _get_rain_check_position() -> Vector3:
	if GameState.is_modal_open("main_menu"):
		return global_position
	var check_node: Node3D = target
	if check_node == null:
		if _cached_player_fallback == null or not is_instance_valid(_cached_player_fallback) or not _cached_player_fallback.is_inside_tree():
			if get_tree() != null:
				_cached_player_fallback = get_tree().get_first_node_in_group("player") as Node3D
		check_node = _cached_player_fallback
	if check_node != null and is_instance_valid(check_node):
		return check_node.global_position
	return global_position


func _compute_target_depth_rain_factor() -> float:
	if GameState.is_modal_open("main_menu"):
		return 1.0
	if GameState.in_interior:
		return 0.0
	var pos := _get_rain_check_position()
	if pos.y < -12.0:
		return 0.0
	# Keep full rain on street above while player climbs down the ladder; only smoothly dim
	# rain emission once the camera itself descends deep underground where street Y=0 leaves frame.
	if global_position.y >= -1.8:
		return 1.0
	return clampf((global_position.y - (-4.2)) / 2.4, 0.0, 1.0)


func should_emit_outdoor_rain() -> bool:
	if _is_non_rain_scene():
		return false
	if GameState.is_modal_open("main_menu"):
		return global_position.y >= -4.2
	if GameState.in_interior:
		return false
	var pos := _get_rain_check_position()
	if pos.y < -12.0:
		return false
	# Smoothly disable outdoor city rain west of X = -38.0 (Golden Wheat Farmland)
	if pos.x < -38.0:
		return false
	# Only stop emission once camera is deep underground and street Y=0 is fully off-screen
	if global_position.y <= -4.2 and pos.y < -4.5:
		return false
	return true


func get_rain_intensity_factor() -> float:
	if not should_emit_outdoor_rain():
		return 0.0
	var pos := _get_rain_check_position()
	# Keep urban Sector 04 outdoors (including Safehouse rooftop X=-26..+6 & street east of X=-28.0) at 100% rain;
	# smoothly fade to 0% across X = -28.0..-38.0 into the Golden Wheat Farmland.
	var horiz_factor := 1.0
	if pos.x < -28.0:
		horiz_factor = clampf((pos.x - (-38.0)) / 10.0, 0.0, 1.0)
	return clampf(horiz_factor * _rain_depth_fade, 0.0, 1.0)


func get_rain_floor_clip_y() -> float:
	if _rain_mat != null:
		return float(_rain_mat.get_shader_parameter("floor_clip_y"))
	return 0.04


func _refresh_rain_emitters_cache() -> void:
	_cached_rain_emitters.clear()
	if _rain_particles != null and is_instance_valid(_rain_particles):
		_cached_rain_emitters.append(_rain_particles)
	if _splash_particles != null and is_instance_valid(_splash_particles):
		_cached_rain_emitters.append(_splash_particles)
	if get_tree() != null:
		for extra in get_tree().get_nodes_in_group("rain_emitters"):
			if extra is GPUParticles3D and not _cached_rain_emitters.has(extra):
				# Do not override underground SewerDrip emitters managed by DistrictBuilder
				if extra.name.begins_with("SewerDrip") or (extra as Node3D).global_position.y < -0.5:
					continue
				_cached_rain_emitters.append(extra as GPUParticles3D)
	_rain_emitters_initialized = true


func _update_rain_visibility(delta: float = 0.0) -> void:
	var target_depth := _compute_target_depth_rain_factor()
	if delta <= 0.0:
		_rain_depth_fade = target_depth
	else:
		_rain_depth_fade = lerpf(_rain_depth_fade, target_depth, 1.0 - exp(-5.0 * delta))
		if absf(_rain_depth_fade - target_depth) < 0.002:
			_rain_depth_fade = target_depth

	var outdoor_rain := should_emit_outdoor_rain()
	var rain_factor := get_rain_intensity_factor()
	var transitioned := (outdoor_rain != _rain_active)
	var factor_changed := (not is_equal_approx(rain_factor, _last_rain_factor))
	_rain_active = outdoor_rain

	_rain_group_refresh_timer -= delta
	var emitters_refreshed := false
	if (not _rain_emitters_initialized) or _rain_group_refresh_timer <= 0.0 or delta <= 0.0:
		_rain_group_refresh_timer = GROUP_REFRESH_INTERVAL_SEC
		_refresh_rain_emitters_cache()
		emitters_refreshed = true

	if factor_changed:
		_last_rain_factor = rain_factor
		if _rain_mat != null:
			_rain_mat.set_shader_parameter("albedo_color", Color(0.72, 0.88, 0.98, 0.28 * rain_factor))
		if _splash_mat != null:
			_splash_mat.albedo_color = Color(0.75, 0.90, 1.0, 0.30 * rain_factor)

	if not transitioned and not factor_changed and not emitters_refreshed:
		return

	for emitter in _cached_rain_emitters:
		if emitter == null or not is_instance_valid(emitter):
			continue
		if outdoor_rain and rain_factor > 0.004:
			var was_disabled: bool = (emitter.process_mode == Node.PROCESS_MODE_DISABLED) or (not emitter.emitting) or (not emitter.visible)
			emitter.process_mode = Node.PROCESS_MODE_INHERIT
			emitter.amount_ratio = clampf(rain_factor, 0.05, 1.0)
			emitter.visible = true
			if transitioned and was_disabled:
				emitter.restart()
			emitter.emitting = true
		else:
			emitter.amount_ratio = 0.0
			emitter.emitting = false
			emitter.visible = false
			emitter.process_mode = Node.PROCESS_MODE_DISABLED


func _update_splash_height() -> void:
	if _rain_particles != null and is_instance_valid(_rain_particles):
		# Keep world Z fixed in the street/midground band (-9.0..+5.4) and always spawn above street
		# (Y >= 8.8) so streaks fall down onto asphalt Y=0.04 and never originate inside the bunker.
		_rain_particles.global_position = Vector3(global_position.x + 1.2, maxf(global_position.y + 6.4, 8.8), -1.8)
	if _splash_particles == null or not is_instance_valid(_splash_particles):
		return
	var surface_y := 0.045
	if target != null and target.global_position.y > 2.2:
		if _is_district_07_scene():
			surface_y = 3.53
		elif target.global_position.x < 7.5:
			surface_y = 4.02
	elif target == null and GameState.is_modal_open("main_menu") and global_position.x < 3.5:
		surface_y = 4.02
	_splash_particles.global_position = Vector3(global_position.x, surface_y, -1.2)


func _refresh_enemies_cache() -> void:
	_cached_enemies.clear()
	if get_tree() == null:
		return
	for en in get_tree().get_nodes_in_group("enemies"):
		var node := en as Node3D
		if node != null and is_instance_valid(node):
			_cached_enemies.append(node)


func _poll_is_in_active_combat(delta: float) -> bool:
	_enemy_group_refresh_timer -= delta
	if _enemy_group_refresh_timer <= 0.0 or delta <= 0.0:
		_enemy_group_refresh_timer = GROUP_REFRESH_INTERVAL_SEC
		_refresh_enemies_cache()
	_combat_poll_timer -= delta
	if _combat_poll_timer <= 0.0 or delta <= 0.0:
		_combat_poll_timer = COMBAT_POLL_INTERVAL_SEC
		_cached_in_combat = _is_in_active_combat()
	return _cached_in_combat


func _is_in_active_combat() -> bool:
	if target == null:
		return false
	if _cached_enemies.is_empty() and get_tree() != null:
		_refresh_enemies_cache()
	var tpos := target.global_position
	for node in _cached_enemies:
		if node == null or not is_instance_valid(node) or not node.is_inside_tree():
			continue
		if absf(node.global_position.x - tpos.x) > 6.5:
			continue
		if node.has_method("is_alive") and not node.call("is_alive"):
			continue
		if Vector2(node.global_position.x - tpos.x, node.global_position.y - tpos.y).length() <= 6.5:
			return true
	return false


func _update_foreground_dof() -> void:
	if camera == null or not (camera.attributes is CameraAttributesPractical):
		return
	var attrs := camera.attributes as CameraAttributesPractical
	attrs.dof_blur_far_enabled = false
	attrs.dof_blur_near_enabled = false


func get_camera() -> Camera3D:
	return camera
