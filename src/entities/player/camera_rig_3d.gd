class_name CameraRig3D
extends Node3D

## Third-Person Cinematic SpringArm3D + Camera3D Rig for SECTOR ZERO (3D Edition).
## Features:
## - Smooth over-the-shoulder SpringArm3D collision avoidance (never clips through walls)
## - Mouse-look 360-degree yaw orbit & clamped pitch with clean pointer-lock lifecycle
##   (auto-releases on Pause/HUD modals/Main Menu, Alt toggles cursor, right-click drag supported)
## - Dynamic V-key zoom presets (Close / Cinematic Default / Wide) + mouse wheel fine zoom
## - Subtle combat zoom punch, nonlinear trauma screen shake, Wardrobe front-orbit preview,
##   and world-aligned rain streaks & asphalt splash rings.

const DEFAULT_FOV: float = 54.0
const PRESET_ARM_LENGTHS: Array[float] = [3.25, 4.35, 5.85]
const PRESET_SHOULDER_X: Array[float] = [0.46, 0.56, 0.42]
const PRESET_PIVOT_Y: Array[float] = [1.46, 1.54, 1.68]

const DEFAULT_YAW_DEG: float = -54.0
const DEFAULT_PITCH_DEG: float = -10.5
const PITCH_MIN_DEG: float = -42.0
const PITCH_MAX_DEG: float = 28.0
const MOUSE_SENSITIVITY: float = 0.0026

var target: Node3D
var camera: Camera3D

var _yaw_pivot: Node3D
var _pitch_pivot: Node3D
var _spring_arm: SpringArm3D
var _cam_shake_pivot: Node3D

var _target_yaw: float = deg_to_rad(DEFAULT_YAW_DEG)
var _current_yaw: float = deg_to_rad(DEFAULT_YAW_DEG)
var _target_pitch: float = deg_to_rad(DEFAULT_PITCH_DEG)
var _current_pitch: float = deg_to_rad(DEFAULT_PITCH_DEG)
var _current_arm_len: float = 4.55
var _current_shoulder_x: float = 0.56
var _current_pivot_y: float = 1.66
var _user_arm_delta: float = 0.0
var _cursor_manually_unlocked: bool = false
var _excluded_target_rid: RID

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

const COMBAT_POLL_INTERVAL_SEC: float = 0.125
const GROUP_REFRESH_INTERVAL_SEC: float = 0.50


func _ready() -> void:
	_last_wall_usec = Time.get_ticks_usec()
	_build_spring_arm_rig()
	_connect_combat_fx_signals()
	if not GameState.ui_modal_state_changed.is_connected(_on_ui_modal_state_changed):
		GameState.ui_modal_state_changed.connect(_on_ui_modal_state_changed)
	_setup_rain_and_splashes()
	call_deferred("_sync_mouse_capture")


func _exit_tree() -> void:
	if DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if DisplayServer.get_name() != "headless":
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _build_spring_arm_rig() -> void:
	# Clean up any legacy direct Camera3D child so SpringArm3D owns the active camera cleanly
	var legacy_cam := get_node_or_null("Camera3D") as Camera3D
	if legacy_cam != null:
		legacy_cam.queue_free()

	_yaw_pivot = Node3D.new()
	_yaw_pivot.name = "YawPivot"
	add_child(_yaw_pivot)

	_pitch_pivot = Node3D.new()
	_pitch_pivot.name = "PitchPivot"
	_pitch_pivot.position = Vector3(PRESET_SHOULDER_X[1], 0.0, 0.0)
	_yaw_pivot.add_child(_pitch_pivot)

	_spring_arm = SpringArm3D.new()
	_spring_arm.name = "SpringArm3D"
	_spring_arm.spring_length = PRESET_ARM_LENGTHS[1]
	_spring_arm.margin = 0.22
	# Collide ONLY with real Terrain (layer 1) & PropSolid (layer 16) — never invisible Z corridor walls (layer 32) or Player (layer 2)
	_spring_arm.collision_mask = 1 | 16
	var arm_sphere := SphereShape3D.new()
	arm_sphere.radius = 0.22
	_spring_arm.shape = arm_sphere
	_pitch_pivot.add_child(_spring_arm)

	_cam_shake_pivot = Node3D.new()
	_cam_shake_pivot.name = "CameraShakePivot"
	_spring_arm.add_child(_cam_shake_pivot)

	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = DEFAULT_FOV
	camera.near = 0.1
	camera.far = 260.0
	camera.current = true
	_cam_shake_pivot.add_child(camera)

	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = false
	attrs.dof_blur_far_distance = 34.0
	attrs.dof_blur_far_transition = 28.0
	attrs.dof_blur_near_enabled = false
	attrs.dof_blur_amount = 0.06
	camera.attributes = attrs


func _is_desktop_pointer_capture_allowed() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	if mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform")):
		return false
	return true


func _sync_mouse_capture() -> void:
	if not _is_desktop_pointer_capture_allowed():
		return
	if GameState.is_ui_open() or _cursor_manually_unlocked:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_VISIBLE:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _on_ui_modal_state_changed(_is_open: bool) -> void:
	_sync_mouse_capture()


func _ensure_target_excluded() -> void:
	if _spring_arm == null or target == null or not (target is CollisionObject3D):
		return
	var rid := (target as CollisionObject3D).get_rid()
	if rid.is_valid() and rid != _excluded_target_rid:
		_spring_arm.add_excluded_object(rid)
		_excluded_target_rid = rid


func get_yaw_rad() -> float:
	return _current_yaw


func get_pitch_rad() -> float:
	return _current_pitch


func get_move_basis_xz() -> Dictionary:
	# Horizontal forward (-Z rotated by yaw) and right (+X rotated by yaw) for camera-relative WASD
	var fwd := Vector3(-sin(_current_yaw), 0.0, -cos(_current_yaw)).normalized()
	var right := Vector3(cos(_current_yaw), 0.0, -sin(_current_yaw)).normalized()
	return {"forward": fwd, "right": right}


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
	if GameState.is_ui_open():
		return

	if event.is_action_pressed("toggle_camera_zoom"):
		GameState.cycle_camera_zoom_preset()
		_user_arm_delta = 0.0
		get_viewport().set_input_as_handled()
		return

	if event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.echo and kev.keycode == KEY_ALT and _is_desktop_pointer_capture_allowed():
			_cursor_manually_unlocked = not _cursor_manually_unlocked
			_sync_mouse_capture()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseButton:
		var mev := event as InputEventMouseButton
		if mev.pressed:
			if mev.button_index == MOUSE_BUTTON_WHEEL_UP:
				_user_arm_delta = clampf(_user_arm_delta - 0.35, -1.15, 2.25)
				get_viewport().set_input_as_handled()
				return
			elif mev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_user_arm_delta = clampf(_user_arm_delta + 0.35, -1.15, 2.25)
				get_viewport().set_input_as_handled()
				return
			elif mev.button_index == MOUSE_BUTTON_LEFT and _is_desktop_pointer_capture_allowed():
				if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
					_cursor_manually_unlocked = false
					Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var allow_orbit := (
			Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		)
		if allow_orbit:
			_target_yaw = wrapf(_target_yaw - mm.relative.x * MOUSE_SENSITIVITY, -PI, PI)
			_target_pitch = clampf(
				_target_pitch - mm.relative.y * MOUSE_SENSITIVITY,
				deg_to_rad(PITCH_MIN_DEG),
				deg_to_rad(PITCH_MAX_DEG)
			)


func _setup_rain_and_splashes() -> void:
	if DisplayServer.get_name() == "headless":
		return

	PixelArtFactory.ensure_initialized()

	# 1. Fine wind-slanted rain droplets around the player in 3D space (world-aligned because CameraRig3D stays unrotated)
	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "RainStreaks"
	_rain_particles.amount = 440
	_rain_particles.lifetime = 0.68
	_rain_particles.preprocess = 0.7
	_rain_particles.visibility_aabb = AABB(Vector3(-30, -18, -18), Vector3(60, 36, 36))

	var proc := ParticleProcessMaterial.new()
	proc.particle_flag_align_y = true
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(22.0, 1.0, 12.0)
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

uniform vec4 albedo_color : source_color = vec4(0.72, 0.88, 0.98, 0.24);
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
	rain_mat.set_shader_parameter("albedo_color", Color(0.72, 0.88, 0.98, 0.24))
	rain_mat.set_shader_parameter("floor_clip_y", 0.04)
	_rain_mat = rain_mat
	streak_mesh.material = rain_mat

	_rain_particles.draw_pass_1 = streak_mesh
	_rain_particles.position = Vector3(0.0, 8.8, 0.0)
	add_child(_rain_particles)

	if not _is_non_rain_scene():
		_rain_floor_collider = GPUParticlesCollisionBox3D.new()
		_rain_floor_collider.name = "RainStreetFloorCollider"
		_rain_floor_collider.size = Vector3(255.0, 16.0, 36.0)
		_rain_floor_collider.top_level = true
		add_child(_rain_floor_collider)
		_rain_floor_collider.global_position = Vector3(92.5, -7.96, 0.0)

	# 2. Crisp ground rain-splash rings on wet asphalt
	_splash_particles = GPUParticles3D.new()
	_splash_particles.name = "RainSplashes"
	_splash_particles.amount = 160
	_splash_particles.lifetime = 0.26
	_splash_particles.visibility_aabb = AABB(Vector3(-26, -4, -14), Vector3(52, 8, 28))

	var s_proc := ParticleProcessMaterial.new()
	s_proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	s_proc.emission_box_extents = Vector3(16.0, 0.015, 2.2)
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
	splash_mat.albedo_color = Color(0.75, 0.90, 1.0, 0.28)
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
		_shake_kick += dir.normalized() * clampf(amount * 0.28, 0.02, 0.14)
		if _shake_kick.length() > 0.18:
			_shake_kick = _shake_kick.normalized() * 0.18


func trigger_zoom_punch(fov_delta: float, z_delta: float = -0.40, hold_sec: float = 0.14, return_sec: float = 0.42) -> void:
	var clamped_fov := clampf(fov_delta, -6.0, 0.0)
	var clamped_z := clampf(z_delta, -0.85, 0.0)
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


func set_orbit_angles_deg(yaw_deg: float, pitch_deg: float) -> void:
	_target_yaw = wrapf(deg_to_rad(yaw_deg), -PI, PI)
	_current_yaw = _target_yaw
	_target_pitch = clampf(deg_to_rad(pitch_deg), deg_to_rad(PITCH_MIN_DEG), deg_to_rad(PITCH_MAX_DEG))
	_current_pitch = _target_pitch


func snap_to_target() -> void:
	if target == null:
		return
	_ensure_target_excluded()
	_shake_trauma = 0.0
	_shake_kick = Vector2.ZERO
	_shake_roll_deg = 0.0
	_zoom_punch_target_fov = 0.0
	_zoom_punch_current_fov = 0.0
	_zoom_punch_target_z = 0.0
	_zoom_punch_current_z = 0.0
	_zoom_punch_hold_timer = 0.0
	_harbor_altitude_blend = _compute_target_harbor_altitude_blend()
	_harbor_swing_blend = 1.0 if (_is_district_07_scene() and target.has_method("is_swinging") and bool(target.call("is_swinging"))) else 0.0

	var framing := _compute_desired_framing(0.0)
	_current_arm_len = float(framing["arm_len"])
	_current_shoulder_x = float(framing["shoulder_x"])
	_current_pivot_y = float(framing["pivot_y"])
	_current_yaw = _target_yaw
	_current_pitch = _target_pitch

	global_position = target.global_position + Vector3(0.0, _current_pivot_y, 0.0)
	if _yaw_pivot != null:
		_yaw_pivot.rotation = Vector3(0.0, _current_yaw, 0.0)
	if _pitch_pivot != null:
		_pitch_pivot.position = Vector3(_current_shoulder_x, 0.0, 0.0)
		_pitch_pivot.rotation = Vector3(_current_pitch, 0.0, 0.0)
	if _spring_arm != null:
		_spring_arm.spring_length = _current_arm_len
	if camera != null:
		camera.fov = float(framing["fov"])
		camera.position = Vector3.ZERO
		camera.rotation_degrees = Vector3.ZERO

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
		var vista_pos := Vector3(
			-7.5 + sin(_menu_time * 0.32) * 1.6,
			7.25 + cos(_menu_time * 0.25) * 0.20,
			14.6
		)
		global_position = global_position.lerp(vista_pos, 1.0 - exp(-2.5 * delta))
		if _yaw_pivot != null:
			_yaw_pivot.rotation = Vector3.ZERO
		if _pitch_pivot != null:
			_pitch_pivot.position = Vector3.ZERO
			_pitch_pivot.rotation_degrees = Vector3(-5.2, 0.0, 0.0)
		if _spring_arm != null:
			_spring_arm.spring_length = 0.0
		camera.fov = lerpf(camera.fov, 38.0, 1.0 - exp(-3.0 * delta))
		camera.position = Vector3.ZERO
		camera.rotation_degrees = Vector3.ZERO
		_update_rain_visibility(delta)
		_update_splash_height()
		return

	if target == null:
		return
	_ensure_target_excluded()

	# Dynamic parry/finisher camera punch-in zoom in real wall-clock time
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
	var desired_arm := clampf(float(framing["arm_len"]) + _zoom_punch_current_z, 2.2, 11.5)
	var desired_shoulder := float(framing["shoulder_x"])
	var desired_pivot_y := float(framing["pivot_y"])
	var desired_fov := clampf(float(framing["fov"]) + _zoom_punch_current_fov, 40.0, 68.0)

	var frame_blend := 1.0 - exp(-5.5 * delta)
	_current_arm_len = lerpf(_current_arm_len, desired_arm, frame_blend)
	_current_shoulder_x = lerpf(_current_shoulder_x, desired_shoulder, frame_blend)
	_current_pivot_y = lerpf(_current_pivot_y, desired_pivot_y, frame_blend)
	var fov_blend := 1.0 - exp((-16.0 if absf(_zoom_punch_current_fov) > 0.05 else -5.5) * real_dt)
	camera.fov = lerpf(camera.fov, desired_fov, fov_blend)

	# Smooth orbit damping (extra responsive for mouse-look; front-orbit override in Wardrobe/Customize preview)
	var use_wardrobe_orbit := bool(framing.get("wardrobe_front", false))
	var goal_yaw := _target_yaw
	var goal_pitch := _target_pitch
	if use_wardrobe_orbit:
		var player_yaw := 0.0
		if target.has_method("get_facing_yaw"):
			player_yaw = float(target.call("get_facing_yaw"))
		goal_yaw = wrapf(player_yaw + PI + deg_to_rad(14.0), -PI, PI)
		goal_pitch = deg_to_rad(-6.0)

	var orbit_blend := 1.0 - exp((-7.0 if use_wardrobe_orbit else -24.0) * real_dt)
	_current_yaw = lerp_angle(_current_yaw, goal_yaw, orbit_blend)
	_current_pitch = lerpf(_current_pitch, goal_pitch, orbit_blend)

	# Smoothly track player pivot position in 3D (XZ snappy, Y softly damped so jumps/stairs feel cinematic)
	var target_focus_y := target.global_position.y
	if _is_district_07_scene() and target.has_method("get_active_swing_anchor"):
		var active_anc := target.call("get_active_swing_anchor") as Node3D
		if active_anc != null and is_instance_valid(active_anc):
			target_focus_y = lerpf(target.global_position.y, active_anc.global_position.y - 1.5, 0.20)

	var desired_pivot := Vector3(
		target.global_position.x,
		target_focus_y + _current_pivot_y,
		target.global_position.z
	)
	var blend_xz := 1.0 - exp(-12.5 * delta)
	var is_climbing_target := target.has_method("is_climbing") and bool(target.call("is_climbing"))
	var is_swinging_target := _is_district_07_scene() and target.has_method("is_swinging") and bool(target.call("is_swinging"))
	var y_rate := 10.0 if (is_climbing_target or is_swinging_target) else 7.8
	var blend_y := 1.0 - exp(-y_rate * delta)
	global_position = Vector3(
		lerpf(global_position.x, desired_pivot.x, blend_xz),
		lerpf(global_position.y, desired_pivot.y, blend_y),
		lerpf(global_position.z, desired_pivot.z, blend_xz)
	)

	if _yaw_pivot != null:
		_yaw_pivot.rotation = Vector3(0.0, _current_yaw, 0.0)
	if _pitch_pivot != null:
		_pitch_pivot.position = Vector3(_current_shoulder_x, 0.0, 0.0)
		_pitch_pivot.rotation = Vector3(_current_pitch, 0.0, 0.0)
	if _spring_arm != null:
		_spring_arm.spring_length = _current_arm_len

	# Decaying nonlinear (trauma^2) micro-shake applied locally on Camera3D inside SpringArm3D
	if not _is_shake_allowed():
		_shake_trauma = 0.0
		_shake_kick = Vector2.ZERO
		_shake_roll_deg = 0.0
		camera.position = Vector3.ZERO
		camera.rotation_degrees = Vector3.ZERO
	elif _shake_trauma > 0.0 or _shake_kick.length_squared() > 0.00001:
		_shake_time += real_dt
		var shake_sq := _shake_trauma * _shake_trauma
		var ox := (sin(_shake_time * 31.0) * 0.65 + sin(_shake_time * 53.0 + 1.3) * 0.35) * 0.24 * shake_sq
		var oy := (cos(_shake_time * 27.0 + 0.7) * 0.65 + sin(_shake_time * 47.0 + 2.1) * 0.35) * 0.18 * shake_sq
		_shake_roll_deg = (sin(_shake_time * 23.0 + 0.4) * 0.65 + cos(_shake_time * 41.0) * 0.35) * 1.65 * shake_sq
		camera.position = Vector3(_shake_kick.x + ox, _shake_kick.y + oy, 0.0)
		camera.rotation_degrees = Vector3(0.0, 0.0, _shake_roll_deg)
		_shake_trauma = maxf(0.0, _shake_trauma - real_dt * 1.55)
		_shake_kick = _shake_kick.lerp(Vector2.ZERO, 1.0 - exp(-24.0 * real_dt))
		if _shake_trauma <= 0.0001:
			_shake_trauma = 0.0
			_shake_roll_deg = 0.0
	else:
		_shake_roll_deg = 0.0
		camera.position = Vector3.ZERO
		camera.rotation_degrees = Vector3.ZERO

	_update_rain_visibility(delta)
	_update_splash_height()
	_update_foreground_dof()


func _compute_desired_framing(delta: float) -> Dictionary:
	var preset := clampi(GameState.camera_zoom_preset, 0, PRESET_ARM_LENGTHS.size() - 1)
	var base_arm: float = PRESET_ARM_LENGTHS[preset] + _user_arm_delta
	var base_shoulder: float = PRESET_SHOULDER_X[preset]
	var base_pivot_y: float = PRESET_PIVOT_Y[preset]

	# Live character customization preview: swing cleanly in front of the 3D hero
	if GameState.is_modal_open("wardrobe") or GameState.is_modal_open("pda_customize"):
		return {
			"arm_len": 2.95,
			"shoulder_x": -0.52,
			"pivot_y": 1.32,
			"fov": 44.0,
			"wardrobe_front": true,
		}

	if target is CharacterBody3D:
		var vel := (target as CharacterBody3D).velocity
		var hspd := Vector2(vel.x, vel.z).length()
		if hspd > 5.2:
			_sprint_hold_timer = minf(1.2, _sprint_hold_timer + delta)
		else:
			_sprint_hold_timer = maxf(0.0, _sprint_hold_timer - delta * 2.5)
	else:
		_sprint_hold_timer = 0.0

	var desired_arm := base_arm
	var desired_shoulder := base_shoulder
	var desired_pivot_y := base_pivot_y
	var desired_fov := DEFAULT_FOV

	var in_interior := GameState.in_interior or target.global_position.y < -15.0
	var in_underground := (not in_interior) and target.global_position.y < -1.5
	var in_dialogue := GameState.is_modal_open("dialogue")
	var in_combat := _poll_is_in_active_combat(delta)

	if in_interior:
		desired_arm = minf(desired_arm, 3.65)
		desired_pivot_y = minf(desired_pivot_y, 1.54)
	elif in_underground:
		desired_arm = minf(desired_arm, 3.85)
		desired_pivot_y = minf(desired_pivot_y, 1.52)
	elif in_dialogue:
		desired_arm = minf(desired_arm, 3.45)
		desired_fov = 48.0
	elif in_combat:
		desired_arm += 0.35
		desired_fov = 56.0
	elif _sprint_hold_timer >= 0.35:
		desired_arm += 0.45
		desired_fov = 57.5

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
		if high_blend > 0.01:
			desired_arm += 2.2 * high_blend + 1.1 * _harbor_swing_blend
			desired_fov = lerpf(desired_fov, 60.0, high_blend)
	else:
		_harbor_altitude_blend = 0.0
		_harbor_swing_blend = 0.0

	return {
		"arm_len": desired_arm,
		"shoulder_x": desired_shoulder,
		"pivot_y": desired_pivot_y,
		"fov": desired_fov,
		"wardrobe_front": false,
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
	if pos.x < -38.0:
		return false
	if global_position.y <= -4.2 and pos.y < -4.5:
		return false
	return true


func get_rain_intensity_factor() -> float:
	if not should_emit_outdoor_rain():
		return 0.0
	var pos := _get_rain_check_position()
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
			_rain_mat.set_shader_parameter("albedo_color", Color(0.72, 0.88, 0.98, 0.24 * rain_factor))
		if _splash_mat != null:
			_splash_mat.albedo_color = Color(0.75, 0.90, 1.0, 0.28 * rain_factor)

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
	var focus := target.global_position if (target != null and is_instance_valid(target)) else global_position
	if _rain_particles != null and is_instance_valid(_rain_particles):
		_rain_particles.global_position = Vector3(focus.x + 1.2, maxf(focus.y + 7.6, 8.8), focus.z)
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
	_splash_particles.global_position = Vector3(focus.x, surface_y, clampf(focus.z, -1.5, 0.35))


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
		if absf(node.global_position.x - tpos.x) > 7.5:
			continue
		if node.has_method("is_alive") and not node.call("is_alive"):
			continue
		if (node.global_position - tpos).length() <= 7.5:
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


func get_spring_arm() -> SpringArm3D:
	return _spring_arm
