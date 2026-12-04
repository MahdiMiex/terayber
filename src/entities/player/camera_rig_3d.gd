class_name CameraRig3D
extends Node3D

## Cinematic Replaced-style Camera3D (FOV=32, offset Y=+2.35 Z=10.2, pitch=-9.5 deg),
## Far & Near Depth of Field, active-combat zoom-in (Z=9.0), micro-shake,
## 15-deg wind-slanted rain streaks, and ground wet-street splash ripples.

const DEFAULT_FOV: float = 32.0
const BASE_OFFSET: Vector3 = Vector3(0.0, 2.35, 10.2)
const COMBAT_ZOOM_Z: float = 9.0
const BASE_PITCH_DEG: float = -9.5

var target: Node3D
var camera: Camera3D

var _current_offset: Vector3 = BASE_OFFSET
var _current_pitch_deg: float = BASE_PITCH_DEG
var _current_lookahead_x: float = 0.0
var _shake_trauma: float = 0.0
var _menu_time: float = 0.0
var _rain_particles: GPUParticles3D
var _splash_particles: GPUParticles3D


func _ready() -> void:
	camera = get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		add_child(camera)

	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = DEFAULT_FOV
	camera.near = 0.1
	camera.far = 140.0
	camera.current = true

	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 16.5
	attrs.dof_blur_far_transition = 12.0
	attrs.dof_blur_amount = 0.09
	attrs.dof_blur_near_enabled = true
	attrs.dof_blur_near_distance = 7.2
	attrs.dof_blur_near_transition = 2.8
	attrs.dof_blur_amount = 0.14
	camera.attributes = attrs

	_setup_rain_and_splashes()


func _setup_rain_and_splashes() -> void:
	if DisplayServer.get_name() == "headless":
		return

	# 1. Thin ~15 deg wind-slanted rain streaks
	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "RainStreaks"
	_rain_particles.amount = 380
	_rain_particles.lifetime = 0.70
	_rain_particles.preprocess = 0.7
	_rain_particles.visibility_aabb = AABB(Vector3(-22, -16, -16), Vector3(44, 32, 32))

	var proc := ParticleProcessMaterial.new()
	proc.particle_flag_align_y = true
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(17.0, 1.2, 8.0)
	proc.direction = Vector3(-0.26, -0.965, 0.0) # ~15.1 deg tilt
	proc.spread = 2.5
	proc.initial_velocity_min = 20.0
	proc.initial_velocity_max = 24.0
	proc.gravity = Vector3.ZERO
	_rain_particles.process_material = proc

	var streak_mesh := BoxMesh.new()
	streak_mesh.size = Vector3(0.012, 0.56, 0.012)
	var rain_mat := StandardMaterial3D.new()
	rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_mat.albedo_color = Color(0.60, 0.78, 0.94, 0.25)
	streak_mesh.material = rain_mat

	_rain_particles.draw_pass_1 = streak_mesh
	_rain_particles.position = Vector3(1.5, 7.6, -7.2)
	add_child(_rain_particles)

	# 2. Ground rain-splash ripples on the wet street surface
	_splash_particles = GPUParticles3D.new()
	_splash_particles.name = "RainSplashes"
	_splash_particles.amount = 110
	_splash_particles.lifetime = 0.28
	_splash_particles.visibility_aabb = AABB(Vector3(-20, -4, -14), Vector3(40, 8, 28))

	var s_proc := ParticleProcessMaterial.new()
	s_proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	s_proc.emission_box_extents = Vector3(12.0, 0.02, 2.8)
	s_proc.direction = Vector3(0.0, 1.0, 0.0)
	s_proc.spread = 35.0
	s_proc.initial_velocity_min = 0.25
	s_proc.initial_velocity_max = 0.65
	s_proc.gravity = Vector3(0.0, -3.5, 0.0)
	_splash_particles.process_material = s_proc

	var splash_mesh := BoxMesh.new()
	splash_mesh.size = Vector3(0.11, 0.02, 0.11)
	var splash_mat := StandardMaterial3D.new()
	splash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	splash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	splash_mat.albedo_color = Color(0.58, 0.74, 0.90, 0.28)
	splash_mesh.material = splash_mat
	_splash_particles.draw_pass_1 = splash_mesh
	add_child(_splash_particles)


func add_shake(amount: float) -> void:
	_shake_trauma = clampf(_shake_trauma + amount, 0.0, 0.45)


func snap_to_target() -> void:
	if target == null:
		return
	var zone := _get_zone_framing(target.global_position.x)
	_current_offset = zone["offset"]
	_current_pitch_deg = zone["pitch"]
	_current_lookahead_x = 0.0
	global_position = target.global_position + _current_offset
	if camera != null:
		camera.fov = zone["fov"]
		camera.rotation_degrees = Vector3(_current_pitch_deg, 0.0, 0.0)


func _process(delta: float) -> void:
	if camera == null:
		return

	if GameState.is_modal_open("main_menu"):
		_menu_time += delta
		var vista_pos := Vector3(
			-10.5 + sin(_menu_time * 0.35) * 1.4,
			6.35 + cos(_menu_time * 0.25) * 0.18,
			10.6
		)
		global_position = global_position.lerp(vista_pos, 1.0 - exp(-2.5 * delta))
		camera.fov = lerpf(camera.fov, DEFAULT_FOV, 1.0 - exp(-3.0 * delta))
		camera.rotation_degrees = Vector3(BASE_PITCH_DEG, 0.0, 0.0)
		camera.position = Vector3.ZERO
		_update_splash_height()
		return

	if target == null:
		return

	var zone := _get_zone_framing(target.global_position.x)
	var desired_offset: Vector3 = zone["offset"]
	var desired_pitch: float = zone["pitch"]
	var desired_fov: float = zone["fov"]

	if _is_in_active_combat():
		desired_offset.z = COMBAT_ZOOM_Z
		desired_offset.y = 2.15

	var blend := 1.0 - exp(-4.5 * delta)
	_current_offset = _current_offset.lerp(desired_offset, blend)
	_current_pitch_deg = lerpf(_current_pitch_deg, desired_pitch, blend)
	camera.fov = lerpf(camera.fov, desired_fov, blend)
	camera.rotation_degrees = Vector3(_current_pitch_deg, 0.0, 0.0)

	var facing := 1.0
	if target.has_method("get_facing_dir"):
		facing = float(target.call("get_facing_dir"))
	_current_lookahead_x = lerpf(_current_lookahead_x, facing * 1.4, 1.0 - exp(-4.2 * delta))

	var desired_pos := Vector3(
		target.global_position.x + _current_offset.x + _current_lookahead_x,
		target.global_position.y + _current_offset.y,
		_current_offset.z
	)
	global_position = global_position.lerp(desired_pos, 1.0 - exp(-7.5 * delta))

	if _shake_trauma > 0.0:
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 1.6)
		var mag := _shake_trauma * 0.32
		camera.position = Vector3(randf_range(-mag, mag), randf_range(-mag, mag), 0.0)
	else:
		camera.position = Vector3.ZERO

	_update_splash_height()


func _update_splash_height() -> void:
	if _splash_particles == null or not is_instance_valid(_splash_particles):
		return
	var surface_y := 4.02 if global_position.x < -1.0 else 0.03
	_splash_particles.global_position = Vector3(global_position.x, surface_y, 0.0)


func _is_in_active_combat() -> bool:
	if target == null or get_tree() == null:
		return false
	for en in get_tree().get_nodes_in_group("enemies"):
		var node := en as Node3D
		if node == null or not is_instance_valid(node):
			continue
		if node.has_method("is_alive") and not node.call("is_alive"):
			continue
		if Vector2(node.global_position.x - target.global_position.x, node.global_position.y - target.global_position.y).length() <= 6.0:
			return true
	return false


func _get_zone_framing(world_x: float) -> Dictionary:
	if world_x < 0.0:
		return {"offset": Vector3(0.0, 2.45, 10.6), "pitch": -9.5, "fov": DEFAULT_FOV}
	elif world_x < 36.0:
		return {"offset": Vector3(0.0, 2.35, 10.2), "pitch": -9.5, "fov": DEFAULT_FOV}
	else:
		return {"offset": Vector3(0.0, 2.40, 10.5), "pitch": -9.5, "fov": DEFAULT_FOV}


func get_camera() -> Camera3D:
	return camera
