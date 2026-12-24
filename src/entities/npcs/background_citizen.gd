class_name BackgroundCitizen
extends Node3D

## Lightweight animated background pixel-art citizen for the John-Wick style
## bustling Background Promenade & Recessed Alleys (Z = -5.8 to -9.5).
## No physics colliders, no HUD bubbles, no heavy per-citizen lights.

var archetype_id: String = ""
var _sprite: AnimatedSprite3D
var _home_pos: Vector3 = Vector3.ZERO
var _patrol_axis: String = "x" # "x", "z", or "idle"
var _patrol_span: float = 0.0
var _patrol_dir: float = 1.0
var _walk_speed: float = 1.15
var _pause_timer: float = 0.0
var _admire_timer: float = 3.4
var _bob_phase: float = 0.0


func setup_bg_citizen(
	world_pos: Vector3,
	variant_idx: int,
	with_umbrella: bool,
	opts: Dictionary = {}
) -> void:
	PixelArtFactory.ensure_initialized()
	position = world_pos
	_home_pos = world_pos
	_patrol_axis = str(opts.get("axis", "x"))
	_patrol_span = float(opts.get("span", 0.0))
	_patrol_dir = float(opts.get("dir", 1.0))
	_walk_speed = float(opts.get("speed", 1.15))
	_bob_phase = float(opts.get("phase", 0.0))
	_admire_timer = 2.4 + fmod(absf(_bob_phase) * 1.3 + absf(world_pos.x) * 0.19, 3.2)
	archetype_id = str(opts.get("archetype", ""))
	if archetype_id.is_empty():
		if with_umbrella:
			archetype_id = "commuter_umbrella"
		else:
			var pool := ["street_punk", "armored_guard", "cafe_patron", "commuter_umbrella"]
			archetype_id = pool[posmod(variant_idx, pool.size())]

	add_to_group("background_citizens")

	_sprite = AnimatedSprite3D.new()
	_sprite.name = "CitizenSprite"
	_sprite.sprite_frames = PixelArtFactory.get_bg_citizen_frames(variant_idx, with_umbrella, archetype_id)
	var px_sz := PixelArtFactory.get_npc_pixel_size(archetype_id, _sprite.sprite_frames)
	var spr_h := PixelArtFactory.get_sprite_frame_height(_sprite.sprite_frames)
	_sprite.pixel_size = px_sz
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.centered = true
	_sprite.position = Vector3(0.0, spr_h * px_sz * 0.5, 0.0)
	_sprite.flip_h = bool(opts.get("flip_h", _patrol_dir < 0.0))

	# Subtle depth haze dimming + real 3D scene shading so background citizens sit naturally in world light
	var depth_t := clampf((absf(world_pos.z) - 5.5) / 6.5, 0.0, 1.0)
	var base_tint := Color(0.84, 0.88, 0.94, 1.0).lerp(Color(0.58, 0.68, 0.78, 1.0), depth_t)
	if bool(opts.get("warm_lit", false)):
		base_tint = base_tint.lerp(Color(0.95, 0.86, 0.74, 1.0), 0.35)
	add_child(_sprite)

	PixelArtFactory.apply_harmonized_sprite_shader(_sprite, {
		"palette_swap": false,
		"saturation": 0.78,
		"rim_strength": 0.22,
		"wrap_backlight": 0.55,
		"tint": base_tint,
		"cast_shadow": false,
	})
	var shadow := PixelArtFactory.create_contact_shadow_mesh(0.36, 0.18)
	add_child(shadow)

	if _patrol_span > 0.1 and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("walk"):
		_sprite.play("walk")
	else:
		PixelArtFactory.safe_play(_sprite, "idle")


func _process(delta: float) -> void:
	if _sprite == null or _patrol_span <= 0.1 or _patrol_axis == "idle":
		return

	if _pause_timer > 0.0:
		_pause_timer = maxf(0.0, _pause_timer - delta)
		if _sprite.animation != "idle":
			PixelArtFactory.safe_play(_sprite, "idle")
		return

	_admire_timer -= delta
	if _admire_timer <= 0.0:
		_bob_phase = fmod(_bob_phase + 1.618, 12.0)
		_pause_timer = 1.6 + fmod(_bob_phase * 0.85, 2.2)
		_admire_timer = 3.2 + fmod(_bob_phase * 1.25, 3.4)
		if _sprite.animation != "idle":
			PixelArtFactory.safe_play(_sprite, "idle")
		return

	if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("walk"):
		if _sprite.animation != "walk":
			_sprite.play("walk")

	if _patrol_axis == "z":
		position.z += _patrol_dir * _walk_speed * delta
		_sprite.flip_h = _patrol_dir < 0.0
		if position.z >= _home_pos.z + _patrol_span:
			_patrol_dir = -1.0
			_pause_timer = 1.1 + fmod(_bob_phase, 1.2)
		elif position.z <= _home_pos.z - _patrol_span:
			_patrol_dir = 1.0
			_pause_timer = 1.1 + fmod(_bob_phase, 1.2)
	else:
		position.x += _patrol_dir * _walk_speed * delta
		_sprite.flip_h = _patrol_dir < 0.0
		if position.x >= _home_pos.x + _patrol_span:
			_patrol_dir = -1.0
			_pause_timer = 0.9 + fmod(_bob_phase, 1.3)
		elif position.x <= _home_pos.x - _patrol_span:
			_patrol_dir = 1.0
			_pause_timer = 0.9 + fmod(_bob_phase, 1.3)
