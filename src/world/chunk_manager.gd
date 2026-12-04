class_name ChunkManager
extends Node3D

## Manages 16x16 dual-layer chunks, coordinate conversions, cross-chunk neighbor lookups,
## and incremental mesh/collision rebuilds.

signal block_changed(grid_pos: Vector2i, layer: int, old_id: int, new_id: int)
signal chunk_rebuilt(chunk_coord: Vector2i)
signal world_generated(bounds_min: Vector2i, bounds_max: Vector2i)

const CHUNK_SIZE: int = ChunkData.CHUNK_SIZE
const WORLD_CHUNKS_X: int = 5
const WORLD_CHUNKS_Y: int = 4
const WORLD_WIDTH: int = WORLD_CHUNKS_X * CHUNK_SIZE
const WORLD_HEIGHT: int = WORLD_CHUNKS_Y * CHUNK_SIZE

var _chunks: Dictionary = {} # Vector2i -> ChunkData
var _chunk_nodes: Dictionary = {} # Vector2i -> Node3D


func _ready() -> void:
	BlockDatabase.ensure_initialized()


func world_to_grid(world_pos: Vector3) -> Vector2i:
	return Vector2i(floori(world_pos.x + 0.5), floori(world_pos.y + 0.5))


func grid_to_world(grid_pos: Vector2i, layer: int = ChunkData.LAYER_FRONT) -> Vector3:
	var z_val := 0.0 if layer == ChunkData.LAYER_FRONT else -1.0
	return Vector3(float(grid_pos.x), float(grid_pos.y), z_val)


func grid_to_chunk(grid_pos: Vector2i) -> Vector2i:
	return Vector2i(
		floori(float(grid_pos.x) / float(CHUNK_SIZE)),
		floori(float(grid_pos.y) / float(CHUNK_SIZE))
	)


func grid_to_local(grid_pos: Vector2i) -> Vector2i:
	return Vector2i(posmod(grid_pos.x, CHUNK_SIZE), posmod(grid_pos.y, CHUNK_SIZE))


func is_in_world_bounds(gx: int, gy: int) -> bool:
	return gx >= 0 and gx < WORLD_WIDTH and gy >= 0 and gy < WORLD_HEIGHT


func get_or_create_chunk(cx: int, cy: int) -> ChunkData:
	var coord := Vector2i(cx, cy)
	if _chunks.has(coord):
		return _chunks[coord] as ChunkData

	var data := ChunkData.new(coord)
	_chunks[coord] = data

	var chunk_node := Node3D.new()
	chunk_node.name = "Chunk_%d_%d" % [cx, cy]
	chunk_node.position = Vector3(float(cx * CHUNK_SIZE), float(cy * CHUNK_SIZE), 0.0)
	add_child(chunk_node)
	_chunk_nodes[coord] = chunk_node

	return data


func get_chunk(cx: int, cy: int) -> ChunkData:
	return _chunks.get(Vector2i(cx, cy), null) as ChunkData


func get_block(gx: int, gy: int, layer: int = ChunkData.LAYER_FRONT) -> int:
	var grid_pos := Vector2i(gx, gy)
	var chunk_coord := grid_to_chunk(grid_pos)
	var chunk := _chunks.get(chunk_coord, null) as ChunkData
	if chunk == null:
		return BlockDatabase.AIR
	var local := grid_to_local(grid_pos)
	return chunk.get_block(local.x, local.y, layer)


func set_block(gx: int, gy: int, layer: int, block_id: int, rebuild_now: bool = true) -> bool:
	if not is_in_world_bounds(gx, gy):
		return false

	var grid_pos := Vector2i(gx, gy)
	var chunk_coord := grid_to_chunk(grid_pos)
	var chunk := get_or_create_chunk(chunk_coord.x, chunk_coord.y)
	var local := grid_to_local(grid_pos)
	var old_id := chunk.get_block(local.x, local.y, layer)

	if not chunk.set_block(local.x, local.y, layer, block_id):
		return false

	# Mark adjacent chunks dirty if editing on a chunk boundary so face culling updates cleanly
	if local.x == 0:
		_mark_dirty(chunk_coord + Vector2i(-1, 0))
	elif local.x == CHUNK_SIZE - 1:
		_mark_dirty(chunk_coord + Vector2i(1, 0))
	if local.y == 0:
		_mark_dirty(chunk_coord + Vector2i(0, -1))
	elif local.y == CHUNK_SIZE - 1:
		_mark_dirty(chunk_coord + Vector2i(0, 1))

	if rebuild_now:
		rebuild_dirty_chunks()

	block_changed.emit(grid_pos, layer, old_id, block_id)
	return true


func _mark_dirty(coord: Vector2i) -> void:
	var chunk := _chunks.get(coord, null) as ChunkData
	if chunk != null:
		chunk.dirty = true


func rebuild_dirty_chunks() -> void:
	for coord in _chunks.keys():
		var chunk := _chunks[coord] as ChunkData
		if chunk.dirty:
			var node := _chunk_nodes.get(coord, null) as Node3D
			if node != null:
				ChunkMeshBuilder.build_chunk(chunk, self, node)
				chunk_rebuilt.emit(coord)


func rebuild_all_chunks() -> void:
	for coord in _chunks.keys():
		var chunk := _chunks[coord] as ChunkData
		chunk.dirty = true
	rebuild_dirty_chunks()


func notify_world_generated() -> void:
	world_generated.emit(Vector2i(0, 0), Vector2i(WORLD_WIDTH - 1, WORLD_HEIGHT - 1))


func get_catwalk_bodies_near(min_y: float, max_y: float) -> Array[StaticBody3D]:
	var result: Array[StaticBody3D] = []
	for node in get_tree().get_nodes_in_group("catwalk_platform_body"):
		var body := node as StaticBody3D
		if body == null or not is_instance_valid(body):
			continue
		var top_y: float = float(body.get_meta("platform_top_y", -9999.0))
		if top_y >= min_y and top_y <= max_y:
			result.append(body)
	return result
