class_name CameraRig3D
extends Node3D

## Dual-mode 2.5D Perspective CameraRig (FOV=36):
## Mode 0: Explore 2.5D (Replaced-inspired offset, -5 deg pitch, smooth look-ahead)
## Mode 1: Build Grid (Terraria precision, 0 deg pitch, tighter tracking)

signal camera_mode_changed(mode: int)

enum CameraMode {
	EXPLORE_25D = 0,
	BUILD_GRID = 1
}

const EXPLORE_OFFSET: Vector3 = Vector3(0.0, 1.4, 13.5)
const EXPLORE_PITCH_DEG: float = -5.0
const EXPLORE_FOV: float = 36.0
const EXPLORE_FOLLOW_SPEED: float = 7.5
const EXPLORE_LOOKAHEAD: float = 1.5

const BUILD_OFFSET: Vector3 = Vector3(0.0, 0.8, 16.0)
const BUILD_PITCH_DEG: float = 0.0
const BUILD_FOV: float = 35.0
const BUILD_FOLLOW_SPEED: float = 14.0
const BUILD_LOOKAHEAD: float = 0.20

var target: Node3D
var current_mode: int = CameraMode.EXPLORE_25D
var camera: Camera3D

var _current_offset: Vector3 = EXPLORE_OFFSET
var _current_pitch_deg: float = EXPLORE_PITCH_DEG
var _current_lookahead_x: float = 0.0


func _ready() -> void:
	camera = get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		add_child(camera)

	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = EXPLORE_FOV
	camera.near = 0.1
	camera.far = 140.0
	camera.current = true
	camera.rotation_degrees = Vector3(EXPLORE_PITCH_DEG, 0.0, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_camera_mode"):
		toggle_mode()


func toggle_mode() -> void:
	current_mode = CameraMode.BUILD_GRID if current_mode == CameraMode.EXPLORE_25D else CameraMode.EXPLORE_25D
	camera_mode_changed.emit(current_mode)


func set_mode(mode: int) -> void:
	if current_mode == mode:
		return
	current_mode = mode
	camera_mode_changed.emit(current_mode)


func snap_to_target() -> void:
	if target == null:
		return
	var desired_offset := EXPLORE_OFFSET if current_mode == CameraMode.EXPLORE_25D else BUILD_OFFSET
	var desired_pitch := EXPLORE_PITCH_DEG if current_mode == CameraMode.EXPLORE_25D else BUILD_PITCH_DEG
	_current_offset = desired_offset
	_current_pitch_deg = desired_pitch
	_current_lookahead_x = 0.0
	global_position = target.global_position + _current_offset
	if camera != null:
		camera.rotation_degrees = Vector3(_current_pitch_deg, 0.0, 0.0)
		camera.fov = EXPLORE_FOV if current_mode == CameraMode.EXPLORE_25D else BUILD_FOV


func _process(delta: float) -> void:
	if target == null or camera == null:
		return

	var is_explore := current_mode == CameraMode.EXPLORE_25D
	var desired_offset := EXPLORE_OFFSET if is_explore else BUILD_OFFSET
	var desired_pitch := EXPLORE_PITCH_DEG if is_explore else BUILD_PITCH_DEG
	var desired_fov := EXPLORE_FOV if is_explore else BUILD_FOV
	var follow_speed := EXPLORE_FOLLOW_SPEED if is_explore else BUILD_FOLLOW_SPEED
	var max_lookahead := EXPLORE_LOOKAHEAD if is_explore else BUILD_LOOKAHEAD

	# Smoothly blend mode parameters
	var mode_t := 1.0 - exp(-8.5 * delta)
	_current_offset = _current_offset.lerp(desired_offset, mode_t)
	_current_pitch_deg = lerpf(_current_pitch_deg, desired_pitch, mode_t)
	camera.fov = lerpf(camera.fov, desired_fov, mode_t)
	camera.rotation_degrees = Vector3(_current_pitch_deg, 0.0, 0.0)

	# Compute gentle horizontal look-ahead from mouse position + facing direction
	var look_dir := 0.0
	var vp := get_viewport()
	if vp != null:
		var vp_size := vp.get_visible_rect().size
		if vp_size.x > 1.0:
			var mouse_norm_x := clampf((vp.get_mouse_position().x / vp_size.x) * 2.0 - 1.0, -1.0, 1.0)
			look_dir = mouse_norm_x
	if target.has_method("get_facing_dir"):
		var facing := float(target.call("get_facing_dir"))
		look_dir = lerpf(facing, look_dir, 0.55)

	var desired_lookahead := look_dir * max_lookahead
	_current_lookahead_x = lerpf(_current_lookahead_x, desired_lookahead, 1.0 - exp(-5.0 * delta))

	var desired_pos := target.global_position + _current_offset + Vector3(_current_lookahead_x, 0.0, 0.0)
	var follow_t := 1.0 - exp(-follow_speed * delta)
	global_position = global_position.lerp(desired_pos, follow_t)


func get_camera() -> Camera3D:
	return camera
