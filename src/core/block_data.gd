class_name BlockData
extends Resource

## Defines a single block type in SECTOR ZERO's dual-layer voxel world.

@export var id: int = 0
@export var code_name: StringName = &"air"
@export var display_name: String = "Air"
@export var hardness: float = 0.45
@export var is_solid: bool = false
@export var is_opaque_cube: bool = false
@export var is_platform: bool = false
@export var is_light_emitter: bool = false
@export var allowed_front: bool = true
@export var allowed_back: bool = true
@export var atlas_index: int = -1
@export var ui_color: Color = Color(0.5, 0.5, 0.5, 1.0)
