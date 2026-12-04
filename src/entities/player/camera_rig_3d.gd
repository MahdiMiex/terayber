class_name CameraRig3D
extends Node3D

## Cinematic 2.5D Camera3D (FOV=34) with CameraAttributesPractical Depth of Field,
## zone-based framing shifts, smooth look-ahead, combat micro-shake, and moving rain particles.

const DEFAULT_FOV: float = 34.0

var target: Node3D
var camera: Camera3D

var _current_offset: Vector3 = Vector3(0.0, 2.2, 14.8)
var _current_pitch_deg: float = -6.0
var _current_lookahead_x: float = 0.0
var _shake_trauma: float = 0.0
var _rain_particles: GPUParticles3D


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
	attrs.dof_blur_far_distance = 19.5
	attrs.dof_blur_far_transition = 8.0
	attrs.dof_blur_amount = 0.08
	camera.attributes = attrs

	_setup_rain_particles()


func _setup_rain_particles() -> void:
	if DisplayServer.get_name() == "headless":
		return

	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "RainStreaks"
	_rain_particles.amount = 220
	_rain_particles.lifetime = 0.95
	_rain_particles.preprocess = 0.8
	_rain_particles.visibility_aabb = AABB(Vector3(-18, -12, -12), Vector3(36, 24, 24))

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(16.0, 1.0, 8.0)
	proc.direction = Vector3(-0.22, -1.0, 0.0)
	proc.spread = 4.0
	proc.initial_velocity_min = 15.0
	proc.initial_velocity_max = 19.0
	proc.gravity = Vector3.ZERO
	_rain_particles.process_material = proc

	var streak_mesh := BoxMesh.new()
	streak_mesh.size = Vector3(0.018, 0.48, 0.018)
	var rain_mat := StandardMaterial3D.new()
	rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_mat.albedo_color = Color(0.55, 0.72, 0.88, 0.28)
	streak_mesh.material = rain_mat

	_rain_particles.draw_pass_1 = streak_mesh
	_rain_particles.position = Vector3(0.0, 7.5, -10.5)
	add_child(_rain_particles)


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
	if target == null or camera == null:
		return

	var zone := _get_zone_framing(target.global_position.x)
	var desired_offset: Vector3 = zone["offset"]
	var desired_pitch: float = zone["pitch"]
	var desired_fov: float = zone["fov"]

	var blend := 1.0 - exp(-4.5 * delta)
	_current_offset = _current_offset.lerp(desired_offset, blend)
	_current_pitch_deg = lerpf(_current_pitch_deg, desired_pitch, blend)
	camera.fov = lerpf(camera.fov, desired_fov, blend)
	camera.rotation_degrees = Vector3(_current_pitch_deg, 0.0, 0.0)

	var facing := 1.0
	if target.has_method("get_facing_dir"):
		facing = float(target.call("get_facing_dir"))
	_current_lookahead_x = lerpf(_current_lookahead_x, facing * 1.4, 1.0 - exp(-4.0 * delta))

	var desired_pos := Vector3(
		target.global_position.x + _current_offset.x + _current_lookahead_x,
		target.global_position.y + _current_offset.y,
		_current_offset.z
	)
	global_position = global_position.lerp(desired_pos, 1.0 - exp(-7.5 * delta))

	if _shake_trauma > 0.0:
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 1.4)
		var mag := _shake_trauma * 0.35
		camera.position = Vector3(randf_range(-mag, mag), randf_range(-mag, mag), 0.0)
	else:
		camera.position = Vector3.ZERO


func _get_zone_framing(world_x: float) -> Dictionary:
	if world_x < 0.0:
		# Zone 1: Rooftop Safehouse wider scenic framing
		return {"offset": Vector3(0.0, 2.2, 14.8), "pitch": -6.0, "fov": 34.0}
	elif world_x < 36.0:
		# Zone 2: Rainy Street & Alley intimate framing
		return {"offset": Vector3(0.0, 1.85, 13.2), "pitch": -5.0, "fov": 33.5}
	else:
		# Zone 3: Abandoned Transit Yard tactical framing
		return {"offset": Vector3(0.0, 2.1, 14.2), "pitch": -6.0, "fov": 35.0}


func get_camera() -> Camera3D:
	return camera
