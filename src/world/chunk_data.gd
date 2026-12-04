class_name ChunkData
extends RefCounted

## Stores dual-layer (Z=0 front, Z=-1 back) 16x16 block IDs for a single world chunk.

const CHUNK_SIZE: int = 16
const LAYER_FRONT: int = 0
const LAYER_BACK: int = -1

var coord: Vector2i = Vector2i.ZERO
var front_blocks: PackedByteArray
var back_blocks: PackedByteArray
var dirty: bool = true


func _init(chunk_coord: Vector2i = Vector2i.ZERO) -> void:
	coord = chunk_coord
	front_blocks = PackedByteArray()
	front_blocks.resize(CHUNK_SIZE * CHUNK_SIZE)
	front_blocks.fill(BlockDatabase.AIR)

	back_blocks = PackedByteArray()
	back_blocks.resize(CHUNK_SIZE * CHUNK_SIZE)
	back_blocks.fill(BlockDatabase.AIR)


func is_valid_local(lx: int, ly: int) -> bool:
	return lx >= 0 and lx < CHUNK_SIZE and ly >= 0 and ly < CHUNK_SIZE


func get_block(lx: int, ly: int, layer: int = LAYER_FRONT) -> int:
	if not is_valid_local(lx, ly):
		return BlockDatabase.AIR
	var idx := ly * CHUNK_SIZE + lx
	if layer == LAYER_BACK:
		return int(back_blocks[idx])
	return int(front_blocks[idx])


func set_block(lx: int, ly: int, layer: int, block_id: int) -> bool:
	if not is_valid_local(lx, ly):
		return false
	var idx := ly * CHUNK_SIZE + lx
	var target := back_blocks if layer == LAYER_BACK else front_blocks
	var old_id := int(target[idx])
	if old_id == block_id:
		return false
	target[idx] = block_id
	dirty = true
	return true
