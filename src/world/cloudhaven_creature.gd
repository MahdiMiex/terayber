class_name CloudhavenCreature
extends Node3D

## Phase 11A Living Japanese Folklore Ambient Creature (non-hostile, zero combat interference).
## Supports:
## - "creature_kitsune": trotting, pausing & wagging fluffy tail near Torii gates & plinths
## - "creature_sky_koi": luminous translucent golden koi swimming gracefully through the air
## - "creature_crane": origami white spirit crane gliding smoothly across mid-depth Layer 2
## - "creature_tanuki": cheerful leaf-hatted Tanuki lounging outside teahouse/ramen stalls
## - "creature_kappa": shy emerald river Kappa peeking & blinking beside Spirit Pond
## - "creature_kodama": tiny glowing jade-ivory Kodama tree spirit bobbing near sakura roots

var creature_type: String = "creature_kitsune"
var motion_mode: String = "patrol" # "patrol", "swim", "glide", "idle_bob"
var home_pos: Vector3 = Vector3.ZERO
var patrol_radius: float = 2.6
var move_speed: float = 1.4
var bob_amp: float = 0.0
var bob_freq: float = 1.6
var glide_span: float = 55.0

var _sprite: AnimatedSprite3D
var _sprite_mat: ShaderMaterial
var _contact_shadow: MeshInstance3D
var _glow_light: OmniLight3D
var _dir: float = 1.0
var _pause_timer: float = 0.0
var _time: float = 0.0
var _phase: float = 0.0


func setup_creature(c_type: String, world_pos: Vector3, opts: Dictionary = {}) -> void:
	creature_type = c_type
	home_pos = world_pos
	position = world_pos
	motion_mode = str(opts.get("mode", _default_mode_for_type(c_type)))
	patrol_radius = float(opts.get("patrol_radius", 2.6))
	move_speed = float(opts.get("speed", _default_speed_for_type(c_type)))
	bob_amp = float(opts.get("bob_amp", _default_bob_for_type(c_type)))
	bob_freq = float(opts.get("bob_freq", 1.6))
	glide_span = float(opts.get("glide_span", 60.0))
	_phase = float(opts.get("phase", fmod(absf(world_pos.x) * 0.73 + absf(world_pos.z) * 0.41, TAU)))
	_dir = -1.0 if bool(opts.get("flip_h", false)) else 1.0

	add_to_group("cloudhaven_creatures")
	set_meta("creature_type", creature_type)

	PixelArtFactory.ensure_initialized()
	var sf: SpriteFrames = PixelArtFactory.get_cloudhaven_creature_frames(creature_type)
	var meta: Dictionary = PixelArtFactory.get_cloudhaven_creature_meta(creature_type)
	var px_sz: float = float(opts.get("pixel_size", meta.get("pixel_size", 0.028)))
	var frame_h: float = float(meta.get("frame_h", 44.0))
	var is_luminous: bool = (creature_type == "creature_sky_koi" or creature_type == "creature_kodama" or creature_type == "creature_crane")

	_sprite = AnimatedSprite3D.new()
	_sprite.name = "AnimatedSprite3D"
	_sprite.sprite_frames = sf
	_sprite.pixel_size = px_sz
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.centered = true
	_sprite.flip_h = (_dir < 0.0)
	_sprite.position = Vector3(0.0, frame_h * px_sz * 0.5 if motion_mode in ["patrol", "idle_bob"] else 0.0, 0.0)

	if is_luminous:
		_sprite.shaded = false
		_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var default_mod := Color(1.38, 1.18, 0.82, 0.92) if creature_type == "creature_sky_koi" else (Color(1.08, 1.38, 1.24, 0.94) if creature_type == "creature_kodama" else Color(1.18, 1.16, 1.12, 0.92))
		_sprite.modulate = opts.get("tint_modulate", default_mod) as Color
		add_child(_sprite)
	else:
		_sprite.shaded = true
		_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if motion_mode == "patrol" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_sprite)
		var rim_col: Color = opts.get("rim_color", Color("#ffb86c"))
		_sprite_mat = PixelArtFactory.apply_harmonized_sprite_shader(_sprite, {
			"palette_swap": false,
			"saturation": 0.92,
			"rim_strength": 0.44,
			"wrap_backlight": 0.58,
			"rim_color": rim_col,
		})

	if sf != null:
		if motion_mode in ["swim", "glide"] and sf.has_animation("walk"):
			_sprite.play("walk")
		elif sf.has_animation("idle"):
			_sprite.play("idle")

	if motion_mode == "patrol" or creature_type == "creature_tanuki":
		_contact_shadow = PixelArtFactory.create_contact_shadow_mesh(0.30, 0.16)
		add_child(_contact_shadow)

	if (is_luminous or creature_type == "creature_kitsune") and bool(opts.get("with_light", false)):
		_glow_light = OmniLight3D.new()
		var default_lcol := Color("#ffbe55") if creature_type == "creature_sky_koi" else (Color("#70f2d4") if creature_type == "creature_kodama" else Color("#ff9c5c"))
		_glow_light.light_color = opts.get("light_color", default_lcol) as Color
		_glow_light.light_energy = 0.72 if creature_type == "creature_sky_koi" else (0.55 if creature_type == "creature_kodama" else 0.48)
		_glow_light.omni_range = 5.5 if creature_type == "creature_sky_koi" else 3.4
		_glow_light.light_volumetric_fog_energy = 0.12 if creature_type == "creature_sky_koi" else 0.0
		_glow_light.shadow_enabled = false
		_glow_light.position = Vector3(0.0, 0.35, 0.45)
		add_child(_glow_light)


func _default_mode_for_type(c_type: String) -> String:
	match c_type:
		"creature_kitsune":
			return "patrol"
		"creature_sky_koi":
			return "swim"
		"creature_crane":
			return "glide"
		_:
			return "idle_bob"


func _default_speed_for_type(c_type: String) -> float:
	match c_type:
		"creature_kitsune":
			return 1.55
		"creature_sky_koi":
			return 1.15
		"creature_crane":
			return 2.65
		_:
			return 0.0


func _default_bob_for_type(c_type: String) -> float:
	match c_type:
		"creature_sky_koi":
			return 0.42
		"creature_crane":
			return 0.55
		"creature_kodama":
			return 0.10
		_:
			return 0.0


func _process(delta: float) -> void:
	_time += delta
	if _sprite == null:
		return

	match motion_mode:
		"patrol":
			if _pause_timer > 0.0:
				_pause_timer = maxf(0.0, _pause_timer - delta)
				if _sprite.animation != "idle" and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("idle"):
					_sprite.play("idle")
				return
			position.x += _dir * move_speed * delta
			_sprite.flip_h = _dir < 0.0
			if _sprite.animation != "walk" and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("walk"):
				_sprite.play("walk")
			if position.x >= home_pos.x + patrol_radius:
				_dir = -1.0
				_pause_timer = 2.1 + fmod(_phase, 1.3)
			elif position.x <= home_pos.x - patrol_radius:
				_dir = 1.0
				_pause_timer = 2.1 + fmod(_phase, 1.3)

		"swim":
			var ang := _time * (move_speed * 0.48) + _phase
			var next_x := home_pos.x + sin(ang) * patrol_radius
			var dx := next_x - position.x
			position.x = next_x
			position.y = home_pos.y + sin(ang * 2.0 + 0.5) * bob_amp
			position.z = home_pos.z + cos(ang) * 0.95
			if absf(dx) > 0.001:
				_sprite.flip_h = dx < 0.0

		"glide":
			var offset_x := fmod(_time * move_speed + _phase * 9.0, glide_span) - glide_span * 0.5
			position.x = home_pos.x + offset_x * _dir
			position.y = home_pos.y + sin(_time * bob_freq + _phase) * bob_amp
			_sprite.flip_h = _dir < 0.0

		_:
			if bob_amp > 0.001:
				position.y = home_pos.y + sin(_time * bob_freq + _phase) * bob_amp
