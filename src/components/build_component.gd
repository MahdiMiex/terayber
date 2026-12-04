class_name BuildComponent
extends Node3D

## Handles exact Z-plane raycasting, mining progress accumulation with spark bursts,
## block placement validation against player AABB/layer rules, and holographic 3D cursor.

signal active_layer_changed(layer: int)
signal hotbar_slot_changed(slot_index: int)
signal cursor_updated(grid_pos: Vector2i, layer: int, is_valid: bool, block_id: int)
signal mining_progress_changed(progress: float)

const MAX_REACH_BLOCKS: float = 5.5
const HOTBAR_SLOTS: Array[int] = [
	-1,                               # Slot 1: Plasma Cutter (Mining tool)
	BlockDatabase.CONCRETE,           # Slot 2
	BlockDatabase.STEEL_PANEL,        # Slot 3
	BlockDatabase.BACK_WALL_PANEL,    # Slot 4
	BlockDatabase.CATWALK_PLATFORM,   # Slot 5
	BlockDatabase.WORK_LAMP           # Slot 6
]

var chunk_manager: ChunkManager
var player: Player3D
var camera_rig: CameraRig3D

var active_layer: int = ChunkData.LAYER_FRONT
var selected_slot: int = 0

var _has_cursor_hit: bool = false
var _cursor_grid: Vector2i = Vector2i.ZERO
var _cursor_valid: bool = false
var _hovered_block_id: int = BlockDatabase.AIR

var _mining_target: Vector3i = Vector3i(-9999, -9999, 0)
var _mining_elapsed: float = 0.0
var _last_placed_cell: Vector3i = Vector3i(-9999, -9999, 0)
var _pulse_time: float = 0.0

var _cursor_pivot: Node3D
var _wireframe_mesh: MeshInstance3D
var _fill_mesh: MeshInstance3D
var _wireframe_mat: StandardMaterial3D
var _fill_mat: StandardMaterial3D
var _spark_mesh: BoxMesh
var _spark_mat: StandardMaterial3D


func _ready() -> void:
	BlockDatabase.ensure_initialized()
	_setup_cursor_visuals()
	_setup_spark_assets()


func _setup_cursor_visuals() -> void:
	_cursor_pivot = Node3D.new()
	_cursor_pivot.name = "HolographicCursor"
	_cursor_pivot.visible = false
	add_child(_cursor_pivot)

	_wireframe_mat = StandardMaterial3D.new()
	_wireframe_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wireframe_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wireframe_mat.albedo_color = Color(0.18, 0.92, 0.85, 0.9)
	_wireframe_mat.no_depth_test = false

	_wireframe_mesh = MeshInstance3D.new()
	_wireframe_mesh.name = "CursorWireframe"
	_wireframe_mesh.mesh = _build_wireframe_cube_mesh(1.02)
	_wireframe_mesh.material_override = _wireframe_mat
	_wireframe_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cursor_pivot.add_child(_wireframe_mesh)

	_fill_mat = StandardMaterial3D.new()
	_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fill_mat.albedo_color = Color(0.18, 0.92, 0.85, 0.16)

	_fill_mesh = MeshInstance3D.new()
	_fill_mesh.name = "CursorFill"
	var fill_box := BoxMesh.new()
	fill_box.size = Vector3(0.96, 0.96, 0.96)
	_fill_mesh.mesh = fill_box
	_fill_mesh.material_override = _fill_mat
	_fill_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cursor_pivot.add_child(_fill_mesh)


func _setup_spark_assets() -> void:
	_spark_mesh = BoxMesh.new()
	_spark_mesh.size = Vector3(0.075, 0.075, 0.075)

	_spark_mat = StandardMaterial3D.new()
	_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spark_mat.albedo_color = Color("#ffbe6b")
	_spark_mat.emission_enabled = true
	_spark_mat.emission = Color("#ff9838")
	_spark_mat.emission_energy_multiplier = 1.6


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_layer"):
		toggle_layer()
		return

	for i in range(6):
		var action_name := "hotbar_%d" % (i + 1)
		if event.is_action_pressed(action_name):
			select_slot(i)
			return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				select_slot(posmod(selected_slot - 1, HOTBAR_SLOTS.size()))
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				select_slot(posmod(selected_slot + 1, HOTBAR_SLOTS.size()))


func toggle_layer() -> void:
	active_layer = ChunkData.LAYER_BACK if active_layer == ChunkData.LAYER_FRONT else ChunkData.LAYER_FRONT
	_reset_mining()
	_last_placed_cell = Vector3i(-9999, -9999, 0)
	active_layer_changed.emit(active_layer)


func select_slot(slot_index: int) -> void:
	var clamped := clampi(slot_index, 0, HOTBAR_SLOTS.size() - 1)
	if selected_slot == clamped:
		return
	selected_slot = clamped
	_reset_mining()
	hotbar_slot_changed.emit(selected_slot)


func get_selected_block_id() -> int:
	return HOTBAR_SLOTS[selected_slot]


func get_active_layer() -> int:
	return active_layer


func _process(delta: float) -> void:
	_pulse_time += delta
	_update_cursor_raycast()
	_handle_mouse_actions(delta)
	_update_cursor_visuals()


func _update_cursor_raycast() -> void:
	if camera_rig == null or chunk_manager == null or player == null:
		_has_cursor_hit = false
		return

	var cam := camera_rig.get_camera()
	if cam == null:
		_has_cursor_hit = false
		return

	var vp := get_viewport()
	if vp == null:
		_has_cursor_hit = false
		return

	var mouse_pos := vp.get_mouse_position()
	var target_z := 0.0 if active_layer == ChunkData.LAYER_FRONT else -1.0
	var plane := Plane(Vector3.BACK, target_z)
	var hit = plane.intersects_ray(cam.project_ray_origin(mouse_pos), cam.project_ray_normal(mouse_pos))

	if hit == null:
		_has_cursor_hit = false
		_cursor_valid = false
		_hovered_block_id = BlockDatabase.AIR
		cursor_updated.emit(_cursor_grid, active_layer, false, BlockDatabase.AIR)
		return

	var hit_vec := hit as Vector3
	var gx := floori(hit_vec.x + 0.5)
	var gy := floori(hit_vec.y + 0.5)
	_has_cursor_hit = true
	_cursor_grid = Vector2i(gx, gy)
	player.set_aim_direction_from_world_x(hit_vec.x)

	var in_bounds := chunk_manager.is_in_world_bounds(gx, gy)
	_hovered_block_id = chunk_manager.get_block(gx, gy, active_layer) if in_bounds else BlockDatabase.AIR
	var in_reach := _is_within_reach(gx, gy)

	if selected_slot == 0:
		_cursor_valid = in_bounds and in_reach and _hovered_block_id != BlockDatabase.AIR
	else:
		var sel_id := get_selected_block_id()
		_cursor_valid = (
			in_bounds
			and in_reach
			and _hovered_block_id == BlockDatabase.AIR
			and BlockDatabase.can_place_on_layer(sel_id, active_layer)
			and not _overlaps_player_on_front(gx, gy, sel_id)
		)

	cursor_updated.emit(_cursor_grid, active_layer, _cursor_valid, _hovered_block_id)


func _handle_mouse_actions(delta: float) -> void:
	if not _has_cursor_hit or chunk_manager == null or player == null:
		_reset_mining()
		return

	# Do not mine/place when pointer is over clickable HUD controls
	var vp := get_viewport()
	if vp != null:
		var hovered_ctrl := vp.gui_get_hovered_control()
		if hovered_ctrl != null and hovered_ctrl.mouse_filter == Control.MOUSE_FILTER_STOP:
			_reset_mining()
			return

	var gx := _cursor_grid.x
	var gy := _cursor_grid.y
	var in_bounds := chunk_manager.is_in_world_bounds(gx, gy)
	var in_reach := _is_within_reach(gx, gy)

	# Mining (Hold Left Click)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and in_bounds and in_reach and _hovered_block_id != BlockDatabase.AIR:
		var target_key := Vector3i(gx, gy, active_layer)
		if _mining_target != target_key:
			_mining_target = target_key
			_mining_elapsed = 0.0

		var bdata := BlockDatabase.get_block(_hovered_block_id)
		var hardness := maxf(0.05, bdata.hardness)
		_mining_elapsed += delta
		var progress := clampf(_mining_elapsed / hardness, 0.0, 1.0)
		mining_progress_changed.emit(progress)

		if _mining_elapsed >= hardness:
			var target_z := 0.0 if active_layer == ChunkData.LAYER_FRONT else -1.0
			if chunk_manager.set_block(gx, gy, active_layer, BlockDatabase.AIR, true):
				_spawn_break_sparks(Vector3(float(gx), float(gy), target_z))
				_hovered_block_id = BlockDatabase.AIR
			_reset_mining()
	else:
		_reset_mining()

	# Placing (Right Click — slots 2..6)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		if selected_slot >= 1:
			var place_key := Vector3i(gx, gy, active_layer)
			if place_key != _last_placed_cell:
				var sel_id := get_selected_block_id()
				if (
					in_bounds
					and in_reach
					and _hovered_block_id == BlockDatabase.AIR
					and BlockDatabase.can_place_on_layer(sel_id, active_layer)
					and not _overlaps_player_on_front(gx, gy, sel_id)
				):
					if chunk_manager.set_block(gx, gy, active_layer, sel_id, true):
						_hovered_block_id = sel_id
						_last_placed_cell = place_key
	else:
		_last_placed_cell = Vector3i(-9999, -9999, 0)


func _reset_mining() -> void:
	if _mining_elapsed > 0.0 or _mining_target.x != -9999:
		_mining_elapsed = 0.0
		_mining_target = Vector3i(-9999, -9999, 0)
		mining_progress_changed.emit(0.0)


func _is_within_reach(gx: int, gy: int) -> bool:
	var center := player.get_world_center()
	var dist := Vector2(center.x, center.y).distance_to(Vector2(float(gx), float(gy)))
	return dist <= MAX_REACH_BLOCKS


func _overlaps_player_on_front(gx: int, gy: int, block_id: int) -> bool:
	if active_layer != ChunkData.LAYER_FRONT:
		return false
	var bdata := BlockDatabase.get_block(block_id)
	# Non-blocking fixtures (WORK_LAMP) can be placed freely
	if not bdata.is_solid and not bdata.is_platform:
		return false

	var player_rect := player.get_hitbox_rect_xy()
	var block_rect := Rect2(float(gx) - 0.5, float(gy) - 0.5, 1.0, 1.0)
	if bdata.is_platform:
		block_rect = Rect2(float(gx) - 0.5, float(gy) + 0.35, 1.0, 0.15)
	return player_rect.intersects(block_rect)


func _update_cursor_visuals() -> void:
	if _cursor_pivot == null:
		return
	if not _has_cursor_hit:
		_cursor_pivot.visible = false
		return

	_cursor_pivot.visible = true
	var target_z := 0.0 if active_layer == ChunkData.LAYER_FRONT else -1.0
	_cursor_pivot.global_position = Vector3(float(_cursor_grid.x), float(_cursor_grid.y), target_z)

	var is_mining := _mining_elapsed > 0.0 and _mining_target == Vector3i(_cursor_grid.x, _cursor_grid.y, active_layer)
	var valid_visual := _cursor_valid or is_mining

	var col_wire := Color(0.18, 0.92, 0.85, 0.92) if valid_visual else Color(0.84, 0.28, 0.35, 0.82)
	var fill_alpha := 0.16 if valid_visual else 0.12
	var scale_pulse := 1.0 + 0.02 * sin(_pulse_time * 5.0)

	if is_mining:
		var hardness := maxf(0.05, BlockDatabase.get_block(_hovered_block_id).hardness)
		var prog := clampf(_mining_elapsed / hardness, 0.0, 1.0)
		col_wire = Color("#ffae52").lerp(Color("#ffe29a"), prog)
		fill_alpha = 0.18 + 0.34 * prog
		scale_pulse = 1.0 - 0.10 * prog + 0.03 * sin(_pulse_time * 36.0)

	_wireframe_mat.albedo_color = col_wire
	_fill_mat.albedo_color = Color(col_wire.r, col_wire.g, col_wire.b, fill_alpha)
	_cursor_pivot.scale = Vector3.ONE * scale_pulse


func _spawn_break_sparks(world_pos: Vector3) -> void:
	# Guard against headless/dummy renderers while keeping particle burst clean on real rendering
	if DisplayServer.get_name() == "headless":
		return

	var particles := GPUParticles3D.new()
	particles.one_shot = true
	particles.amount = 14
	particles.lifetime = 0.36
	particles.explosiveness = 0.95
	particles.emitting = true
	particles.draw_pass_1 = _spark_mesh
	particles.material_override = _spark_mat

	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(0.0, 0.6, 0.2)
	proc.spread = 180.0
	proc.initial_velocity_min = 2.2
	proc.initial_velocity_max = 5.4
	proc.gravity = Vector3(0.0, -9.8, 0.0)
	proc.scale_min = 0.6
	proc.scale_max = 1.2
	particles.process_material = proc

	get_tree().current_scene.add_child(particles)
	particles.global_position = world_pos
	get_tree().create_timer(0.6).timeout.connect(particles.queue_free)


func _build_wireframe_cube_mesh(size: float) -> ArrayMesh:
	var h := size * 0.5
	var corners := [
		Vector3(-h, -h, -h), Vector3(h, -h, -h),
		Vector3(h,  h, -h),  Vector3(-h,  h, -h),
		Vector3(-h, -h,  h), Vector3(h, -h,  h),
		Vector3(h,  h,  h),  Vector3(-h,  h,  h)
	]
	var edges := [
		0, 1, 1, 2, 2, 3, 3, 0,
		4, 5, 5, 6, 6, 7, 7, 4,
		0, 4, 1, 5, 2, 6, 3, 7
	]
	var verts := PackedVector3Array()
	for idx in edges:
		verts.append(corners[idx])

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	return mesh
