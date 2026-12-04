class_name ChunkMeshBuilder
extends RefCounted

## Builds optimized ArrayMesh with neighbor face culling, greedy collision boxes,
## one-way catwalk bodies, and dynamic WORK_LAMP OmniLight3D nodes for a 16x16 chunk.

const CHUNK_SIZE: int = ChunkData.CHUNK_SIZE
const BACK_WALL_TINT: Color = Color(0.58, 0.62, 0.68, 1.0)
const FRONT_TINT: Color = Color(1.0, 1.0, 1.0, 1.0)


static func build_chunk(chunk_data: ChunkData, chunk_manager: Node, chunk_root: Node3D) -> void:
	BlockDatabase.ensure_initialized()

	var mesh_instance := chunk_root.get_node_or_null("ChunkMesh") as MeshInstance3D
	if mesh_instance == null:
		mesh_instance = MeshInstance3D.new()
		mesh_instance.name = "ChunkMesh"
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		chunk_root.add_child(mesh_instance)

	var solid_body := chunk_root.get_node_or_null("SolidCollision") as StaticBody3D
	if solid_body == null:
		solid_body = StaticBody3D.new()
		solid_body.name = "SolidCollision"
		solid_body.collision_layer = 1
		solid_body.collision_mask = 0
		chunk_root.add_child(solid_body)

	var catwalk_root := chunk_root.get_node_or_null("Catwalks") as Node3D
	if catwalk_root == null:
		catwalk_root = Node3D.new()
		catwalk_root.name = "Catwalks"
		chunk_root.add_child(catwalk_root)

	var lights_root := chunk_root.get_node_or_null("LampLights") as Node3D
	if lights_root == null:
		lights_root = Node3D.new()
		lights_root.name = "LampLights"
		chunk_root.add_child(lights_root)

	_clear_children_immediate(solid_body)
	_clear_children_immediate(catwalk_root)
	_clear_children_immediate(lights_root)

	var st_terrain := SurfaceTool.new()
	st_terrain.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_terrain_verts := false

	var st_emissive := SurfaceTool.new()
	st_emissive.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_emissive_verts := false

	var base_gx: int = chunk_data.coord.x * CHUNK_SIZE
	var base_gy: int = chunk_data.coord.y * CHUNK_SIZE

	for ly in range(CHUNK_SIZE):
		for lx in range(CHUNK_SIZE):
			var gx := base_gx + lx
			var gy := base_gy + ly

			# --- Layer 0: Front Gameplay Grid (Z = 0) ---
			var front_id := chunk_data.get_block(lx, ly, ChunkData.LAYER_FRONT)
			if front_id != BlockDatabase.AIR:
				var fdata := BlockDatabase.get_block(front_id)
				var uv_rect := BlockDatabase.get_tile_uv_rect(fdata.atlas_index)
				if fdata.is_opaque_cube:
					has_terrain_verts = true
					_append_front_cube(st_terrain, lx, ly, gx, gy, chunk_data, chunk_manager, uv_rect)
				elif fdata.is_platform:
					has_terrain_verts = true
					_append_catwalk_slab(st_terrain, lx, ly, uv_rect)
				elif fdata.is_light_emitter:
					has_terrain_verts = true
					has_emissive_verts = true
					_append_lamp_geometry(st_terrain, st_emissive, lx, ly, 0, uv_rect, FRONT_TINT)
					_spawn_lamp_light(lights_root, lx, ly, 0)

			# --- Layer -1: Back Wall Layer (Z = -1) ---
			var back_id := chunk_data.get_block(lx, ly, ChunkData.LAYER_BACK)
			if back_id != BlockDatabase.AIR:
				var bdata := BlockDatabase.get_block(back_id)
				var buv_rect := BlockDatabase.get_tile_uv_rect(bdata.atlas_index)
				if bdata.is_opaque_cube:
					has_terrain_verts = true
					_append_back_cube(st_terrain, lx, ly, gx, gy, chunk_data, chunk_manager, buv_rect)
				elif bdata.is_light_emitter:
					has_terrain_verts = true
					has_emissive_verts = true
					_append_lamp_geometry(st_terrain, st_emissive, lx, ly, -1, buv_rect, BACK_WALL_TINT)
					_spawn_lamp_light(lights_root, lx, ly, -1)

	if has_terrain_verts or has_emissive_verts:
		var array_mesh := ArrayMesh.new()
		if has_terrain_verts:
			st_terrain.index()
			array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st_terrain.commit_to_arrays())
			array_mesh.surface_set_material(array_mesh.get_surface_count() - 1, BlockDatabase.get_terrain_material())
		if has_emissive_verts:
			st_emissive.index()
			array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st_emissive.commit_to_arrays())
			array_mesh.surface_set_material(array_mesh.get_surface_count() - 1, BlockDatabase.get_lamp_emissive_material())
		mesh_instance.mesh = array_mesh
	else:
		mesh_instance.mesh = null

	_build_solid_collision(chunk_data, solid_body)
	_build_catwalk_collision(chunk_data, base_gy, catwalk_root)
	chunk_data.dirty = false


static func _clear_children_immediate(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


static func _append_front_cube(
	st: SurfaceTool,
	lx: int,
	ly: int,
	gx: int,
	gy: int,
	chunk_data: ChunkData,
	chunk_manager: Node,
	uv: Rect2
) -> void:
	var x0 := float(lx) - 0.5
	var x1 := float(lx) + 0.5
	var y0 := float(ly) - 0.5
	var y1 := float(ly) + 0.5
	var z0 := -0.5
	var z1 := 0.5

	# +Z (always exposed on primary layer)
	_add_quad_pz(st, x0, x1, y0, y1, z1, uv, FRONT_TINT)

	# -Z (culled if back layer at same cell is an opaque full cube)
	var back_same := chunk_data.get_block(lx, ly, ChunkData.LAYER_BACK)
	if not BlockDatabase.is_opaque_cube(back_same):
		_add_quad_nz(st, x0, x1, y0, y1, z0, uv, FRONT_TINT)

	# Cross-chunk neighbor culling on Z = 0
	if not BlockDatabase.is_opaque_cube(chunk_manager.get_block(gx - 1, gy, ChunkData.LAYER_FRONT)):
		_add_quad_nx(st, x0, y0, y1, z0, z1, uv, FRONT_TINT)
	if not BlockDatabase.is_opaque_cube(chunk_manager.get_block(gx + 1, gy, ChunkData.LAYER_FRONT)):
		_add_quad_px(st, x1, y0, y1, z0, z1, uv, FRONT_TINT)
	if not BlockDatabase.is_opaque_cube(chunk_manager.get_block(gx, gy + 1, ChunkData.LAYER_FRONT)):
		_add_quad_py(st, x0, x1, y1, z0, z1, uv, FRONT_TINT)
	if not BlockDatabase.is_opaque_cube(chunk_manager.get_block(gx, gy - 1, ChunkData.LAYER_FRONT)):
		_add_quad_ny(st, x0, x1, y0, z0, z1, uv, FRONT_TINT)


static func _append_back_cube(
	st: SurfaceTool,
	lx: int,
	ly: int,
	gx: int,
	gy: int,
	chunk_data: ChunkData,
	chunk_manager: Node,
	uv: Rect2
) -> void:
	var x0 := float(lx) - 0.5
	var x1 := float(lx) + 0.5
	var y0 := float(ly) - 0.5
	var y1 := float(ly) + 0.5
	var z0 := -1.5
	var z1 := -0.5

	# +Z (culled if front block at same cell is an opaque full cube)
	var front_same := chunk_data.get_block(lx, ly, ChunkData.LAYER_FRONT)
	if not BlockDatabase.is_opaque_cube(front_same):
		_add_quad_pz(st, x0, x1, y0, y1, z1, uv, BACK_WALL_TINT)

	# -Z (outer back face for crisp shadow silhouette)
	_add_quad_nz(st, x0, x1, y0, y1, z0, uv, BACK_WALL_TINT)

	# Cross-chunk neighbor culling on Z = -1
	if not BlockDatabase.is_opaque_cube(chunk_manager.get_block(gx - 1, gy, ChunkData.LAYER_BACK)):
		_add_quad_nx(st, x0, y0, y1, z0, z1, uv, BACK_WALL_TINT)
	if not BlockDatabase.is_opaque_cube(chunk_manager.get_block(gx + 1, gy, ChunkData.LAYER_BACK)):
		_add_quad_px(st, x1, y0, y1, z0, z1, uv, BACK_WALL_TINT)
	if not BlockDatabase.is_opaque_cube(chunk_manager.get_block(gx, gy + 1, ChunkData.LAYER_BACK)):
		_add_quad_py(st, x0, x1, y1, z0, z1, uv, BACK_WALL_TINT)
	if not BlockDatabase.is_opaque_cube(chunk_manager.get_block(gx, gy - 1, ChunkData.LAYER_BACK)):
		_add_quad_ny(st, x0, x1, y0, z0, z1, uv, BACK_WALL_TINT)


static func _append_catwalk_slab(st: SurfaceTool, lx: int, ly: int, uv: Rect2) -> void:
	var x0 := float(lx) - 0.5
	var x1 := float(lx) + 0.5
	var y0 := float(ly) + 0.35
	var y1 := float(ly) + 0.50
	var z0 := -0.45
	var z1 := 0.45

	# Side faces sample the top deck rail portion of the catwalk texture
	var side_uv := Rect2(uv.position.x, uv.position.y, uv.size.x, uv.size.y * 0.22)

	_add_quad_pz(st, x0, x1, y0, y1, z1, side_uv, FRONT_TINT)
	_add_quad_nz(st, x0, x1, y0, y1, z0, side_uv, FRONT_TINT)
	_add_quad_nx(st, x0, y0, y1, z0, z1, side_uv, FRONT_TINT)
	_add_quad_px(st, x1, y0, y1, z0, z1, side_uv, FRONT_TINT)
	_add_quad_py(st, x0, x1, y1, z0, z1, uv, FRONT_TINT)
	_add_quad_ny(st, x0, x1, y0, z0, z1, uv, FRONT_TINT)


static func _append_lamp_geometry(
	st_terrain: SurfaceTool,
	st_emissive: SurfaceTool,
	lx: int,
	ly: int,
	layer: int,
	uv: Rect2,
	tint: Color
) -> void:
	var cx := float(lx)
	var cy := float(ly)
	var half := 0.22
	var z0 := -0.34 if layer == 0 else -1.04
	var z1 := -0.10 if layer == 0 else -0.80

	_add_quad_pz(st_terrain, cx - half, cx + half, cy - half, cy + half, z1, uv, tint)
	_add_quad_nz(st_terrain, cx - half, cx + half, cy - half, cy + half, z0, uv, tint)
	_add_quad_nx(st_terrain, cx - half, cy - half, cy + half, z0, z1, uv, tint)
	_add_quad_px(st_terrain, cx + half, cy - half, cy + half, z0, z1, uv, tint)
	_add_quad_py(st_terrain, cx - half, cx + half, cy + half, z0, z1, uv, tint)
	_add_quad_ny(st_terrain, cx - half, cx + half, cy - half, z0, z1, uv, tint)

	# Small protruding warm amber emissive lens on front face
	var lens_half := 0.11
	var lens_uv := Rect2(0.0, 0.0, 1.0, 1.0)
	_add_quad_pz(
		st_emissive,
		cx - lens_half,
		cx + lens_half,
		cy - lens_half,
		cy + lens_half,
		z1 + 0.012,
		lens_uv,
		Color.WHITE
	)


static func _spawn_lamp_light(lights_root: Node3D, lx: int, ly: int, layer: int) -> void:
	var light := OmniLight3D.new()
	light.name = "Lamp_%d_%d_%d" % [lx, ly, layer]
	light.position = Vector3(float(lx), float(ly), 0.35 if layer == 0 else -0.35)
	light.light_color = Color("#ffae52")
	light.light_energy = 1.4
	light.omni_range = 7.5
	light.omni_attenuation = 1.15
	light.shadow_enabled = true
	light.shadow_bias = 0.08
	light.shadow_normal_bias = 1.2
	lights_root.add_child(light)


static func _build_solid_collision(chunk_data: ChunkData, solid_body: StaticBody3D) -> void:
	# 2D greedy rectangle merging on Z=0 solid blocks eliminates internal triangle seams.
	var visited: Array[bool] = []
	visited.resize(CHUNK_SIZE * CHUNK_SIZE)
	visited.fill(false)

	for ly in range(CHUNK_SIZE):
		for lx in range(CHUNK_SIZE):
			var idx := ly * CHUNK_SIZE + lx
			if visited[idx]:
				continue
			var block_id := chunk_data.get_block(lx, ly, ChunkData.LAYER_FRONT)
			if not BlockDatabase.is_solid(block_id):
				continue

			# Expand width along X
			var run_w := 1
			while lx + run_w < CHUNK_SIZE:
				var next_idx := ly * CHUNK_SIZE + (lx + run_w)
				if visited[next_idx]:
					break
				var next_id := chunk_data.get_block(lx + run_w, ly, ChunkData.LAYER_FRONT)
				if not BlockDatabase.is_solid(next_id):
					break
				run_w += 1

			# Expand height along Y while full row matches
			var run_h := 1
			while ly + run_h < CHUNK_SIZE:
				var row_ok := true
				for dx in range(run_w):
					var check_idx := (ly + run_h) * CHUNK_SIZE + (lx + dx)
					if visited[check_idx]:
						row_ok = false
						break
					var check_id := chunk_data.get_block(lx + dx, ly + run_h, ChunkData.LAYER_FRONT)
					if not BlockDatabase.is_solid(check_id):
						row_ok = false
						break
				if not row_ok:
					break
				run_h += 1

			for dy in range(run_h):
				for dx in range(run_w):
					visited[(ly + dy) * CHUNK_SIZE + (lx + dx)] = true

			var shape := BoxShape3D.new()
			shape.size = Vector3(float(run_w), float(run_h), 1.0)

			var col := CollisionShape3D.new()
			col.shape = shape
			col.position = Vector3(
				float(lx) + float(run_w) * 0.5 - 0.5,
				float(ly) + float(run_h) * 0.5 - 0.5,
				0.0
			)
			solid_body.add_child(col)


static func _build_catwalk_collision(chunk_data: ChunkData, base_gy: int, catwalk_root: Node3D) -> void:
	for ly in range(CHUNK_SIZE):
		var row_body: StaticBody3D = null
		var lx := 0
		while lx < CHUNK_SIZE:
			var block_id := chunk_data.get_block(lx, ly, ChunkData.LAYER_FRONT)
			if not BlockDatabase.is_platform(block_id):
				lx += 1
				continue

			var run_w := 1
			while lx + run_w < CHUNK_SIZE:
				var next_id := chunk_data.get_block(lx + run_w, ly, ChunkData.LAYER_FRONT)
				if not BlockDatabase.is_platform(next_id):
					break
				run_w += 1

			if row_body == null:
				row_body = StaticBody3D.new()
				row_body.name = "CatwalkRow_%d" % ly
				row_body.collision_layer = 2
				row_body.collision_mask = 0
				row_body.set_meta("platform_top_y", float(base_gy + ly) + 0.5)
				row_body.add_to_group("catwalk_platform_body")
				catwalk_root.add_child(row_body)

			var shape := BoxShape3D.new()
			shape.size = Vector3(float(run_w), 0.15, 0.90)

			var col := CollisionShape3D.new()
			col.shape = shape
			col.position = Vector3(
				float(lx) + float(run_w) * 0.5 - 0.5,
				float(ly) + 0.425,
				0.0
			)
			row_body.add_child(col)
			lx += run_w


# --- Clockwise Quad Helpers (Godot 4 front-face winding: (TR - TL) x (BR - TL) = -normal) ---

static func _emit_quad(
	st: SurfaceTool,
	tl: Vector3,
	tr: Vector3,
	br: Vector3,
	bl: Vector3,
	normal: Vector3,
	uv: Rect2,
	color: Color
) -> void:
	var u0 := uv.position.x
	var v0 := uv.position.y
	var u1 := uv.position.x + uv.size.x
	var v1 := uv.position.y + uv.size.y

	var verts := PackedVector3Array([tl, tr, br, bl])
	var uvs := PackedVector2Array([
		Vector2(u0, v0),
		Vector2(u1, v0),
		Vector2(u1, v1),
		Vector2(u0, v1)
	])
	var colors := PackedColorArray([color, color, color, color])
	var normals := PackedVector3Array([normal, normal, normal, normal])
	st.add_triangle_fan(verts, uvs, colors, PackedVector2Array(), normals)


static func _add_quad_pz(st: SurfaceTool, x0: float, x1: float, y0: float, y1: float, z: float, uv: Rect2, col: Color) -> void:
	_emit_quad(st, Vector3(x0, y1, z), Vector3(x1, y1, z), Vector3(x1, y0, z), Vector3(x0, y0, z), Vector3.BACK, uv, col)


static func _add_quad_nz(st: SurfaceTool, x0: float, x1: float, y0: float, y1: float, z: float, uv: Rect2, col: Color) -> void:
	_emit_quad(st, Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3.FORWARD, uv, col)


static func _add_quad_px(st: SurfaceTool, x: float, y0: float, y1: float, z0: float, z1: float, uv: Rect2, col: Color) -> void:
	_emit_quad(st, Vector3(x, y1, z1), Vector3(x, y1, z0), Vector3(x, y0, z0), Vector3(x, y0, z1), Vector3.RIGHT, uv, col)


static func _add_quad_nx(st: SurfaceTool, x: float, y0: float, y1: float, z0: float, z1: float, uv: Rect2, col: Color) -> void:
	_emit_quad(st, Vector3(x, y1, z0), Vector3(x, y1, z1), Vector3(x, y0, z1), Vector3(x, y0, z0), Vector3.LEFT, uv, col)


static func _add_quad_py(st: SurfaceTool, x0: float, x1: float, y: float, z0: float, z1: float, uv: Rect2, col: Color) -> void:
	_emit_quad(st, Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1), Vector3.UP, uv, col)


static func _add_quad_ny(st: SurfaceTool, x0: float, x1: float, y: float, z0: float, z1: float, uv: Rect2, col: Color) -> void:
	_emit_quad(st, Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0), Vector3.DOWN, uv, col)
