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
var _menu_time: float = 0.0
var _sprint_hold_timer: float = 0.0
var _rain_particles: GPUParticles3D
var _splash_particles: GPUParticles3D
var _rain_active: bool = true


func _ready() -> void:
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

	_setup_rain_and_splashes()


func _unhandled_input(event: InputEvent) -> void:
	if GameState.is_ui_open():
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
	_rain_particles.process_material = proc

	var streak_mesh := BoxMesh.new()
	streak_mesh.size = Vector3(0.0032, 0.24, 0.0032)
	var rain_mat := StandardMaterial3D.new()
	rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_mat.albedo_color = Color(0.68, 0.84, 0.96, 0.14)
	streak_mesh.material = rain_mat

	_rain_particles.draw_pass_1 = streak_mesh
	_rain_particles.position = Vector3(1.2, 8.8, -15.6)
	add_child(_rain_particles)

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
	splash_mesh.material = splash_mat
	_splash_particles.draw_pass_1 = splash_mesh
	add_child(_splash_particles)
	_update_rain_visibility()


func add_shake(amount: float, dir: Vector2 = Vector2.ZERO) -> void:
	_shake_trauma = clampf(_shake_trauma + amount, 0.0, 0.48)
	if dir.length_squared() > 0.0001:
		_shake_kick += dir.normalized() * clampf(amount * 0.62, 0.035, 0.20)
		if _shake_kick.length() > 0.24:
			_shake_kick = _shake_kick.normalized() * 0.24


func snap_to_target() -> void:
	if target == null:
		return
	var framing := _compute_desired_framing(0.0)
	_current_offset = framing["offset"]
	_current_pitch_deg = framing["pitch"]
	_current_lookahead_x = 0.0
	global_position = target.global_position + _current_offset
	if camera != null:
		camera.fov = framing["fov"]
		camera.rotation_degrees = Vector3(_current_pitch_deg, 0.0, 0.0)
	_update_rain_visibility()
	_update_splash_height()
	_update_foreground_dof()


func _process(delta: float) -> void:
	if camera == null:
		return

	if GameState.is_modal_open("main_menu"):
		_menu_time += delta
		var vista_pos := Vector3(
			-7.5 + sin(_menu_time * 0.32) * 1.6,
			7.25 + cos(_menu_time * 0.25) * 0.20,
			14.6
		)
		global_position = global_position.lerp(vista_pos, 1.0 - exp(-2.5 * delta))
		camera.fov = lerpf(camera.fov, DEFAULT_FOV, 1.0 - exp(-3.0 * delta))
		camera.rotation_degrees = Vector3(BASE_PITCH_DEG, 0.0, 0.0)
		camera.position = Vector3.ZERO
		_update_rain_visibility()
		_update_splash_height()
		return

	if target == null:
		return

	var framing := _compute_desired_framing(delta)
	var desired_offset: Vector3 = framing["offset"]
	var desired_pitch: float = framing["pitch"]
	var desired_fov: float = framing["fov"]

	var blend := 1.0 - exp(-4.5 * delta)
	_current_offset = _current_offset.lerp(desired_offset, blend)
	_current_pitch_deg = lerpf(_current_pitch_deg, desired_pitch, blend)
	camera.fov = lerpf(camera.fov, desired_fov, blend)
	camera.rotation_degrees = Vector3(_current_pitch_deg, 0.0, 0.0)

	var lookahead_target := 0.0
	if not bool(framing.get("lock_lookahead", false)):
		var facing := 1.0
		if target.has_method("get_facing_dir"):
			facing = float(target.call("get_facing_dir"))
		lookahead_target = facing * 1.6
	_current_lookahead_x = lerpf(_current_lookahead_x, lookahead_target, 1.0 - exp(-4.2 * delta))

	var desired_pos := Vector3(
		target.global_position.x + _current_offset.x + _current_lookahead_x,
		target.global_position.y + _current_offset.y,
		_current_offset.z
	)
	var blend_xz := 1.0 - exp(-7.8 * delta)
	var is_climbing_target := target.has_method("is_climbing") and bool(target.call("is_climbing"))
	var y_damp_rate := 7.2 if is_climbing_target else 5.0
	var blend_y := 1.0 - exp(-y_damp_rate * delta)
	global_position = Vector3(
		lerpf(global_position.x, desired_pos.x, blend_xz),
		lerpf(global_position.y, desired_pos.y, blend_y),
		lerpf(global_position.z, desired_pos.z, blend_xz)
	)

	if _shake_trauma > 0.0 or _shake_kick.length_squared() > 0.00001:
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 1.8)
		_shake_kick = _shake_kick.lerp(Vector2.ZERO, 1.0 - exp(-26.0 * delta))
		var mag := _shake_trauma * 0.28
		camera.position = Vector3(_shake_kick.x + randf_range(-mag, mag), _shake_kick.y + randf_range(-mag, mag), 0.0)
	else:
		camera.position = Vector3.ZERO

	_update_rain_visibility()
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
	var in_combat := _is_in_active_combat()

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

	return {
		"offset": Vector3(0.0, desired_y + y_delta, desired_z + z_delta),
		"pitch": desired_pitch,
		"fov": DEFAULT_FOV,
		"lock_lookahead": in_dialogue
	}


func should_emit_outdoor_rain() -> bool:
	if GameState.in_interior:
		return false
	if owner != null and (owner.scene_file_path.ends_with("syndicate_spire.tscn") or owner.scene_file_path.ends_with("eden_sanctuary.tscn")):
		return false
	if get_parent() != null and (
		get_parent().name == "SyndicateSpire"
		or get_parent().name == "EdenSanctuary"
		or get_parent().scene_file_path.ends_with("syndicate_spire.tscn")
		or get_parent().scene_file_path.ends_with("eden_sanctuary.tscn")
	):
		return false
	if get_tree() != null and get_tree().current_scene != null:
		var sp := get_tree().current_scene.scene_file_path
		if sp.ends_with("syndicate_spire.tscn") or sp.ends_with("eden_sanctuary.tscn"):
			return false
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null:
		var zsc := str(zm.get("current_zone_scene"))
		if zsc.ends_with("syndicate_spire.tscn") or zsc.ends_with("eden_sanctuary.tscn"):
			return false
	var check_node: Node3D = target
	if check_node == null and get_tree() != null:
		check_node = get_tree().get_first_node_in_group("player") as Node3D
	if check_node != null:
		if check_node.global_position.y < -1.5 or check_node.global_position.y < -2.5:
			return false
		# Only disable rain in Act 1 Outskirts (main.tscn, X < -30.5)
		if check_node.global_position.x < -30.5:
			return false
	elif global_position.y < -2.5:
		return false
	return true


func _update_rain_visibility() -> void:
	var outdoor_rain := should_emit_outdoor_rain()
	var transitioned := (outdoor_rain != _rain_active)
	_rain_active = outdoor_rain

	var emitters: Array = [_rain_particles, _splash_particles]
	if get_tree() != null:
		for extra in get_tree().get_nodes_in_group("rain_emitters"):
			if extra is GPUParticles3D and not emitters.has(extra):
				emitters.append(extra)

	for emitter in emitters:
		if emitter == null or not is_instance_valid(emitter):
			continue
		if outdoor_rain:
			emitter.process_mode = Node.PROCESS_MODE_INHERIT
			if transitioned:
				emitter.restart()
			emitter.emitting = true
			emitter.visible = true
		else:
			emitter.emitting = false
			emitter.visible = false
			emitter.process_mode = Node.PROCESS_MODE_DISABLED


func _update_splash_height() -> void:
	if _rain_particles != null and is_instance_valid(_rain_particles):
		# Keep world Z fixed in the street/midground band (-9.0..+5.4) regardless of zoom preset
		_rain_particles.global_position = Vector3(global_position.x + 1.2, global_position.y + 6.4, -1.8)
	if _splash_particles == null or not is_instance_valid(_splash_particles):
		return
	var surface_y := 0.03
	if target != null and target.global_position.y > 2.2:
		var in_d07 := (get_tree() != null and get_tree().current_scene != null and get_tree().current_scene.scene_file_path.ends_with("district_07.tscn"))
		if in_d07:
			surface_y = 3.53
		elif target.global_position.x < 7.5:
			surface_y = 4.02
	elif target == null and GameState.is_modal_open("main_menu") and global_position.x < 3.5:
		surface_y = 4.02
	_splash_particles.global_position = Vector3(global_position.x, surface_y, -1.2)


func _is_in_active_combat() -> bool:
	if target == null or get_tree() == null:
		return false
	for en in get_tree().get_nodes_in_group("enemies"):
		var node := en as Node3D
		if node == null or not is_instance_valid(node):
			continue
		if node.has_method("is_alive") and not node.call("is_alive"):
			continue
		if Vector2(node.global_position.x - target.global_position.x, node.global_position.y - target.global_position.y).length() <= 6.5:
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
