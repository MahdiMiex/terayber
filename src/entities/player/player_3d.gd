class_name Player3D
extends CharacterBody3D

## 2.5D Cyberpunk Engineer player locked strictly to Z = 0.0.
## Features Coyote Time, Jump Buffering, variable jump height, one-way catwalk drop-through,
## procedural 32x64 shaded Sprite3D (pixel_size = 0.03125), and personal headlamp OmniLight3D.

const MOVE_SPEED: float = 6.8
const GROUND_ACCEL: float = 52.0
const GROUND_DECEL: float = 56.0
const AIR_ACCEL: float = 34.0
const AIR_DECEL: float = 18.0
const JUMP_HEIGHT_BLOCKS: float = 2.65
const GRAVITY_UP: float = 28.0
const GRAVITY_DOWN: float = 35.0
const MAX_FALL_SPEED: float = 18.0

const COYOTE_TIME_MAX: float = 0.10
const JUMP_BUFFER_MAX: float = 0.10
const DROP_THROUGH_TIME: float = 0.22

const COLLISION_WIDTH: float = 0.62
const COLLISION_HEIGHT: float = 1.75
const SPRITE_PIXEL_SIZE: float = 0.03125 # 32 pixels per meter

var chunk_manager: ChunkManager

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _drop_through_timer: float = 0.0
var _facing_dir: int = 1
var _anim_timer: float = 0.0
var _catwalk_exceptions: Dictionary = {} # instance_id -> StaticBody3D

var _sprite: Sprite3D
var _headlamp: OmniLight3D
var _collision_shape: CollisionShape3D


func _ready() -> void:
	axis_lock_linear_z = true
	global_position.z = 0.0
	collision_layer = 4 # Player layer
	collision_mask = 1 | 2 # Terrain + Catwalk

	_setup_collision()
	_setup_visuals()
	_setup_headlamp()


func _setup_collision() -> void:
	_collision_shape = get_node_or_null("CollisionShape3D") as CollisionShape3D
	if _collision_shape == null:
		_collision_shape = CollisionShape3D.new()
		_collision_shape.name = "CollisionShape3D"
		add_child(_collision_shape)

	var capsule := CapsuleShape3D.new()
	capsule.radius = COLLISION_WIDTH * 0.5
	capsule.height = COLLISION_HEIGHT
	_collision_shape.shape = capsule
	_collision_shape.position = Vector3(0.0, COLLISION_HEIGHT * 0.5, 0.0)


func _setup_visuals() -> void:
	_sprite = get_node_or_null("Sprite3D") as Sprite3D
	if _sprite == null:
		_sprite = Sprite3D.new()
		_sprite.name = "Sprite3D"
		add_child(_sprite)

	_sprite.texture = _generate_engineer_sprite_sheet()
	_sprite.hframes = 4
	_sprite.vframes = 1
	_sprite.frame = 0
	_sprite.pixel_size = SPRITE_PIXEL_SIZE
	_sprite.shaded = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.centered = true
	# 64px tall * 0.03125 = 2.0m; centered at y = 1.0m puts bottom pixel row at feet (y = 0.0)
	_sprite.position = Vector3(0.0, 1.0, 0.0)


func _setup_headlamp() -> void:
	_headlamp = get_node_or_null("Headlamp") as OmniLight3D
	if _headlamp == null:
		_headlamp = OmniLight3D.new()
		_headlamp.name = "Headlamp"
		add_child(_headlamp)

	_headlamp.position = Vector3(0.0, 1.35, 0.42)
	_headlamp.light_color = Color("#b8d4ea")
	_headlamp.light_energy = 0.65
	_headlamp.omni_range = 4.5
	_headlamp.omni_attenuation = 1.4
	_headlamp.shadow_enabled = false


func _physics_process(delta: float) -> void:
	global_position.z = 0.0

	if _drop_through_timer > 0.0:
		_drop_through_timer = maxf(0.0, _drop_through_timer - delta)

	# Coyote time
	if is_on_floor():
		_coyote_timer = COYOTE_TIME_MAX
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	# Jump buffer
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = JUMP_BUFFER_MAX
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	# Horizontal movement
	var move_input := Input.get_axis("move_left", "move_right")
	if absf(move_input) > 0.05:
		_facing_dir = 1 if move_input > 0.0 else -1
		var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
		velocity.x = move_toward(velocity.x, move_input * MOVE_SPEED, accel * delta)
	else:
		var decel := GROUND_DECEL if is_on_floor() else AIR_DECEL
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)

	# Catwalk one-way drop-through: hold S + Space or press/hold S on a catwalk
	var drop_pressed := Input.is_action_pressed("drop_down")
	var standing_on_catwalk := is_on_floor() and _is_standing_on_catwalk() and not _is_standing_on_solid()
	if standing_on_catwalk and (drop_pressed or (drop_pressed and Input.is_action_just_pressed("jump"))):
		_drop_through_timer = DROP_THROUGH_TIME
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0

	# Execute buffered jump (unless dropping through a catwalk)
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and not (drop_pressed and standing_on_catwalk):
		velocity.y = sqrt(2.0 * GRAVITY_UP * JUMP_HEIGHT_BLOCKS)
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0

	# Variable jump height on release
	if Input.is_action_just_released("jump") and velocity.y > 0.0:
		velocity.y *= 0.45

	# Apply gravity
	if not is_on_floor():
		var g := GRAVITY_UP if velocity.y > 0.0 else GRAVITY_DOWN
		velocity.y = maxf(velocity.y - g * delta, -MAX_FALL_SPEED)

	# Update per-row one-way catwalk collision exceptions BEFORE move_and_slide
	_update_catwalk_exceptions()

	move_and_slide()
	global_position.z = 0.0
	velocity.z = 0.0

	_update_animation(delta)


func _update_catwalk_exceptions() -> void:
	if chunk_manager == null:
		return

	var feet_y := global_position.y
	var nearby := chunk_manager.get_catwalk_bodies_near(feet_y - 2.0, feet_y + 2.6)
	var seen_ids: Dictionary = {}

	for body in nearby:
		var id := body.get_instance_id()
		seen_ids[id] = true
		var top_y: float = float(body.get_meta("platform_top_y", -9999.0))
		var should_collide := (
			_drop_through_timer <= 0.0
			and velocity.y <= 0.05
			and feet_y >= top_y - 0.12
		)
		if should_collide:
			if _catwalk_exceptions.has(id):
				remove_collision_exception_with(body)
				_catwalk_exceptions.erase(id)
		else:
			if not _catwalk_exceptions.has(id):
				add_collision_exception_with(body)
				_catwalk_exceptions[id] = body

	# Clean up stale/rebuilt catwalk body exceptions
	for id in _catwalk_exceptions.keys():
		if not seen_ids.has(id):
			var old_body := _catwalk_exceptions[id] as StaticBody3D
			if old_body != null and is_instance_valid(old_body):
				remove_collision_exception_with(old_body)
			_catwalk_exceptions.erase(id)


func _is_standing_on_catwalk() -> bool:
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider() as PhysicsBody3D
		if collider != null and (collider.collision_layer & 2) != 0 and col.get_normal().y > 0.6:
			return true
	return false


func _is_standing_on_solid() -> bool:
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		var collider := col.get_collider() as PhysicsBody3D
		if collider != null and (collider.collision_layer & 1) != 0 and col.get_normal().y > 0.6:
			return true
	return false


func _update_animation(delta: float) -> void:
	if _sprite == null:
		return

	_sprite.flip_h = _facing_dir < 0

	if not is_on_floor():
		_sprite.frame = 3
		return

	if absf(velocity.x) > 0.35:
		_anim_timer += delta * 10.0
		_sprite.frame = 1 if (int(_anim_timer) % 2 == 0) else 2
	else:
		_anim_timer = 0.0
		_sprite.frame = 0


func set_aim_direction_from_world_x(target_x: float) -> void:
	if absf(velocity.x) < 0.25:
		var dx := target_x - global_position.x
		if absf(dx) > 0.18:
			_facing_dir = 1 if dx > 0.0 else -1
			if _sprite != null:
				_sprite.flip_h = _facing_dir < 0


func get_facing_dir() -> int:
	return _facing_dir


func get_world_center() -> Vector3:
	return global_position + Vector3(0.0, COLLISION_HEIGHT * 0.5, 0.0)


func get_hitbox_rect_xy() -> Rect2:
	return Rect2(
		global_position.x - COLLISION_WIDTH * 0.48,
		global_position.y + 0.02,
		COLLISION_WIDTH * 0.96,
		COLLISION_HEIGHT - 0.04
	)


func _generate_engineer_sprite_sheet() -> ImageTexture:
	# 4 frames of 32x64 = 128x64 crisp cyberpunk engineer sprite sheet
	var fw := 32
	var fh := 64
	var img := Image.create(fw * 4, fh, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var frames := [
		{"leg_l": 0, "leg_r": 0, "bob": 0, "arm": 0},   # 0: Idle
		{"leg_l": -2, "leg_r": 2, "bob": -1, "arm": 1}, # 1: Run A
		{"leg_l": 2, "leg_r": -2, "bob": 0, "arm": -1}, # 2: Run B
		{"leg_l": -1, "leg_r": 2, "bob": -2, "arm": -2} # 3: Jump
	]

	for f_idx in range(frames.size()):
		var f: Dictionary = frames[f_idx]
		_draw_engineer_frame(img, f_idx * fw, f["leg_l"], f["leg_r"], f["bob"], f["arm"])

	return ImageTexture.create_from_image(img)


func _draw_engineer_frame(
	img: Image,
	ox: int,
	leg_l_off: int,
	leg_r_off: int,
	bob: int,
	arm_off: int
) -> void:
	var c_outline := Color("#0d1118")
	var c_coat := Color("#232b38")
	var c_coat_hi := Color("#354154")
	var c_coat_lo := Color("#171d26")
	var c_pants := Color("#181e28")
	var c_boot := Color("#11141b")
	var c_belt := Color("#8c582b")
	var c_visor := Color("#46e3ff")
	var c_visor_hi := Color("#baf6ff")
	var c_pack := Color("#2f3846")
	var c_amber := Color("#ffae52")

	# Helper to fill pixel rectangle safely within 32x64 frame
	var put_rect := func(x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
		for y in range(maxi(0, y0), mini(64, y1 + 1)):
			for x in range(maxi(0, x0), mini(32, x1 + 1)):
				img.set_pixel(ox + x, y, col)

	var by := bob

	# Boots & legs (bottom at y = 63 so feet touch ground cleanly)
	var left_foot_y := mini(63, 62 + clampi(leg_l_off, -3, 0))
	var right_foot_y := mini(63, 62 + clampi(leg_r_off, -3, 0))
	put_rect.call(11 + clampi(leg_l_off, -2, 2), 45 + by, 14 + clampi(leg_l_off, -2, 2), left_foot_y - 3, c_pants)
	put_rect.call(10 + clampi(leg_l_off, -2, 2), left_foot_y - 2, 15 + clampi(leg_l_off, -2, 2), left_foot_y + 1, c_boot)

	put_rect.call(17 + clampi(leg_r_off, -2, 2), 45 + by, 20 + clampi(leg_r_off, -2, 2), right_foot_y - 3, c_pants)
	put_rect.call(17 + clampi(leg_r_off, -2, 2), right_foot_y - 2, 22 + clampi(leg_r_off, -2, 2), right_foot_y + 1, c_boot)

	# Backpack rig (back left side when facing right)
	put_rect.call(7, 25 + by, 10, 38 + by, c_pack)
	put_rect.call(8, 27 + by, 9, 28 + by, c_amber) # shoulder rig amber status LED

	# Trenchcoat torso + tail flare
	put_rect.call(10, 23 + by, 21, 46 + by, c_coat)
	put_rect.call(9, 39 + by, 22, 47 + by, c_coat_lo)
	put_rect.call(11, 24 + by, 13, 39 + by, c_coat_hi) # shoulder/lapel highlight
	put_rect.call(20, 25 + by, 21, 44 + by, c_coat_lo)

	# Utility belt & copper buckle
	put_rect.call(10, 36 + by, 21, 38 + by, c_outline)
	put_rect.call(15, 36 + by, 18, 38 + by, c_belt)

	# Forward arm & tool gauntlet
	put_rect.call(16 + arm_off, 25 + by, 19 + arm_off, 35 + by, c_coat_hi)
	put_rect.call(17 + arm_off, 35 + by, 20 + arm_off, 37 + by, c_pack)

	# Hooded helmet head (y = 9..22, top around y = 9 -> 55px tall = 1.72m!)
	put_rect.call(10, 9 + by, 21, 22 + by, c_coat)
	put_rect.call(11, 10 + by, 18, 12 + by, c_coat_hi) # hood crown highlight
	put_rect.call(12, 14 + by, 21, 20 + by, c_outline) # face mask shadow

	# Glowing cyber visor (facing right by default)
	put_rect.call(15, 15 + by, 21, 17 + by, c_visor)
	put_rect.call(18, 15 + by, 21, 16 + by, c_visor_hi)
