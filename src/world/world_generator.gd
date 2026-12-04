class_name WorldGenerator
extends RefCounted

## Generates Phase 1 vertical slice (5x4 chunks = 80x64 blocks):
## Layer 3 (Neon Slums Street, shelter room, catwalks, warm lamps) +
## vertical service shaft down to Layer 4 (Undercity reinforced tunnel).


static func generate(chunk_manager: ChunkManager) -> Vector3:
	BlockDatabase.ensure_initialized()

	# Pre-allocate all 5 x 4 chunks
	for cy in range(ChunkManager.WORLD_CHUNKS_Y):
		for cx in range(ChunkManager.WORLD_CHUNKS_X):
			chunk_manager.get_or_create_chunk(cx, cy)

	var width: int = ChunkManager.WORLD_WIDTH   # 80
	var height: int = ChunkManager.WORLD_HEIGHT # 64

	# 1. Base geological strata (y = 0..35)
	for gx in range(width):
		var surface_top := 35
		if gx >= 48 and gx <= 68:
			surface_top = 36
		elif gx >= 6 and gx <= 11:
			surface_top = 36

		for gy in range(surface_top + 1):
			var block_id := BlockDatabase.CONCRETE
			if gy <= 23:
				block_id = BlockDatabase.REINFORCED_CONCRETE
			elif gy == surface_top and (gx >= 13 and gx <= 46):
				block_id = BlockDatabase.STEEL_PANEL

			chunk_manager.set_block(gx, gy, ChunkData.LAYER_FRONT, block_id, false)

			# Fill solid subterranean back wall so carved rooms & shafts stay enclosed
			if gy <= surface_top - 1:
				chunk_manager.set_block(gx, gy, ChunkData.LAYER_BACK, BlockDatabase.BACK_WALL_PANEL, false)

	# 2. Outer perimeter containment walls so player stays cleanly inside the 80x64 slice
	for gy in range(height):
		if gy <= 52:
			chunk_manager.set_block(0, gy, ChunkData.LAYER_FRONT, BlockDatabase.REINFORCED_CONCRETE, false)
			chunk_manager.set_block(width - 1, gy, ChunkData.LAYER_FRONT, BlockDatabase.REINFORCED_CONCRETE, false)

	# 3. Layer 3 — Slums Shelter Room (gx = 14..30, floor y = 35, interior y = 36..42, roof y = 43)
	for gx in range(14, 31):
		for gy in range(36, 43):
			chunk_manager.set_block(gx, gy, ChunkData.LAYER_BACK, BlockDatabase.BACK_WALL_PANEL, false)
		chunk_manager.set_block(gx, 43, ChunkData.LAYER_FRONT, BlockDatabase.STEEL_PANEL, false)

	# Side walls of shelter with 3-block-tall open doorways (y = 36..38)
	for gy in range(39, 43):
		chunk_manager.set_block(14, gy, ChunkData.LAYER_FRONT, BlockDatabase.CONCRETE, false)
		chunk_manager.set_block(30, gy, ChunkData.LAYER_FRONT, BlockDatabase.CONCRETE, false)

	# Interior catwalk mezzanine + rooftop access catwalks
	for gx in range(16, 25):
		chunk_manager.set_block(gx, 39, ChunkData.LAYER_FRONT, BlockDatabase.CATWALK_PLATFORM, false)
	for gx in range(25, 28):
		chunk_manager.set_block(gx, 43, ChunkData.LAYER_FRONT, BlockDatabase.CATWALK_PLATFORM, false)
	for gx in range(10, 14):
		chunk_manager.set_block(gx, 39, ChunkData.LAYER_FRONT, BlockDatabase.CATWALK_PLATFORM, false)
	for gx in range(31, 35):
		chunk_manager.set_block(gx, 39, ChunkData.LAYER_FRONT, BlockDatabase.CATWALK_PLATFORM, false)

	# Shelter & street warm work lamps
	chunk_manager.set_block(18, 41, ChunkData.LAYER_FRONT, BlockDatabase.WORK_LAMP, false)
	chunk_manager.set_block(26, 41, ChunkData.LAYER_FRONT, BlockDatabase.WORK_LAMP, false)
	chunk_manager.set_block(12, 40, ChunkData.LAYER_FRONT, BlockDatabase.WORK_LAMP, false)

	# Street light post near shaft entrance (gx = 35)
	for gy in range(36, 41):
		chunk_manager.set_block(35, gy, ChunkData.LAYER_BACK, BlockDatabase.STEEL_PANEL, false)
	chunk_manager.set_block(36, 40, ChunkData.LAYER_FRONT, BlockDatabase.WORK_LAMP, false)

	# Right-side street industrial overhang / crane platform (gx = 52..65)
	for gx in range(52, 66):
		chunk_manager.set_block(gx, 41, ChunkData.LAYER_FRONT, BlockDatabase.CATWALK_PLATFORM, false)
		if gx == 52 or gx == 65:
			for gy in range(37, 42):
				chunk_manager.set_block(gx, gy, ChunkData.LAYER_BACK, BlockDatabase.STEEL_PANEL, false)
	chunk_manager.set_block(58, 40, ChunkData.LAYER_FRONT, BlockDatabase.WORK_LAMP, false)

	# 4. Layer 4 — Undercity Horizontal Tunnel (gx = 8..71, floor y = 4, ceiling y = 13)
	for gx in range(8, 72):
		for gy in range(5, 13):
			chunk_manager.set_block(gx, gy, ChunkData.LAYER_FRONT, BlockDatabase.AIR, false)
			chunk_manager.set_block(gx, gy, ChunkData.LAYER_BACK, BlockDatabase.BACK_WALL_PANEL, false)

		# Reinforced framing ribs every 10 blocks along back wall
		if gx % 10 == 0:
			for gy in range(5, 13):
				chunk_manager.set_block(gx, gy, ChunkData.LAYER_BACK, BlockDatabase.STEEL_PANEL, false)

	# Undercity catwalk walkways + sparse warm emergency lamps
	for gx in range(14, 26):
		chunk_manager.set_block(gx, 8, ChunkData.LAYER_FRONT, BlockDatabase.CATWALK_PLATFORM, false)
	for gx in range(50, 63):
		chunk_manager.set_block(gx, 8, ChunkData.LAYER_FRONT, BlockDatabase.CATWALK_PLATFORM, false)

	chunk_manager.set_block(16, 11, ChunkData.LAYER_FRONT, BlockDatabase.WORK_LAMP, false)
	chunk_manager.set_block(32, 11, ChunkData.LAYER_FRONT, BlockDatabase.WORK_LAMP, false)
	chunk_manager.set_block(48, 11, ChunkData.LAYER_FRONT, BlockDatabase.WORK_LAMP, false)
	chunk_manager.set_block(64, 11, ChunkData.LAYER_FRONT, BlockDatabase.WORK_LAMP, false)

	# 5. Vertical Service Shaft connecting Layer 3 (y=35) to Layer 4 (y=13) at gx = 38..42
	for gy in range(5, 36):
		for gx in range(38, 43):
			chunk_manager.set_block(gx, gy, ChunkData.LAYER_FRONT, BlockDatabase.AIR, false)
			chunk_manager.set_block(gx, gy, ChunkData.LAYER_BACK, BlockDatabase.BACK_WALL_PANEL, false)
		# Steel casing trim on shaft side walls
		if gy >= 13 and gy <= 35:
			chunk_manager.set_block(37, gy, ChunkData.LAYER_FRONT, BlockDatabase.STEEL_PANEL, false)
			chunk_manager.set_block(43, gy, ChunkData.LAYER_FRONT, BlockDatabase.STEEL_PANEL, false)

	# Staggered descent/ascent catwalks inside the service shaft
	var shaft_steps := [
		{"y": 32, "x0": 38, "x1": 40},
		{"y": 28, "x0": 40, "x1": 42},
		{"y": 24, "x0": 38, "x1": 40},
		{"y": 20, "x0": 40, "x1": 42},
		{"y": 16, "x0": 38, "x1": 40},
		{"y": 12, "x0": 40, "x1": 42},
		{"y": 8,  "x0": 38, "x1": 40}
	]
	for step in shaft_steps:
		var sy: int = int(step["y"])
		for sx in range(int(step["x0"]), int(step["x1"]) + 1):
			chunk_manager.set_block(sx, sy, ChunkData.LAYER_FRONT, BlockDatabase.CATWALK_PLATFORM, false)

	# Shaft emergency lights
	chunk_manager.set_block(38, 29, ChunkData.LAYER_FRONT, BlockDatabase.WORK_LAMP, false)
	chunk_manager.set_block(42, 21, ChunkData.LAYER_FRONT, BlockDatabase.WORK_LAMP, false)
	chunk_manager.set_block(38, 14, ChunkData.LAYER_FRONT, BlockDatabase.WORK_LAMP, false)

	chunk_manager.rebuild_all_chunks()
	chunk_manager.notify_world_generated()

	# Spawn inside the Slums Shelter Room standing on gy=35 (surface Y = 35.5)
	return Vector3(22.0, 35.5, 0.0)
