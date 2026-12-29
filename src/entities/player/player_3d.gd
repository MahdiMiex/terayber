class_name Player3D
extends CharacterBody3D

## Grounded 2.5D Cyberpunk Protagonist using AnimatedSprite3D + SpriteFrames (32px/m),
## footstep dust puffs, dodge afterimages, squash/stretch landing, crate pushing, and tactical combat.

signal nearby_prompts_changed(interact_prompt: String, hack_prompt: String)
signal grapple_target_changed(anchor: Node3D, is_swinging: bool)
signal player_respawned

const MOVE_SPEED: float = 6.2
const DEPTH_SPEED: float = 3.8
const DODGE_SPEED: float = 11.2
const GROUND_ACCEL: float = 48.0
const GROUND_DECEL: float = 52.0
const AIR_ACCEL: float = 30.0
const AIR_DECEL: float = 16.0

const JUMP_HEIGHT: float = 1.95
const GRAVITY_UP: float = 26.0
const GRAVITY_DOWN: float = 32.0
const MAX_FALL_SPEED: float = 18.0
const COYOTE_TIME: float = 0.10
const JUMP_BUFFER: float = 0.10
const CLIMB_SPEED: float = 4.6
const LADDER_REGRAB_COOLDOWN: float = 0.24

# Spider-Man-style Pendulum Grapple-Swing & Boom-Lip Mantle constants
const GRAPPLE_MIN_RANGE: float = 3.5
const GRAPPLE_MAX_RANGE: float = 24.0
const GRAPPLE_MIN_ROPE_LEN: float = 3.6
const GRAPPLE_MAX_ROPE_LEN: float = 16.5
const GRAPPLE_GRAVITY: float = 27.5
const GRAPPLE_PUMP_ACCEL: float = 21.0
const GRAPPLE_REEL_SPEED: float = 4.8
const GRAPPLE_AUTO_REEL_SPEED: float = 2.8
const GRAPPLE_MAX_TANGENTIAL_SPEED: float = 23.5
const GRAPPLE_RELEASE_BOOST_X: float = 3.4
const GRAPPLE_RELEASE_BOOST_Y: float = 5.6
const GRAPPLE_RELEASE_MIN_VY: float = 8.4
const GRAPPLE_RELATCH_COOLDOWN: float = 0.22
const GRAPPLE_CHEST_Y: float = 1.15
const BOOM_MANTLE_GRACE_Y: float = 1.35
const HERO_LANDING_MIN_DROP_Y: float = 5.5

const Z_MIN: float = -1.75
const Z_MAX: float = 1.05
const INTERACT_RANGE: float = 2.4
const HACK_RANGE: float = 6.0

const PALETTE_SWAP_SHADER := preload("res://shaders/pixel_palette_swap.gdshader")
const COMPANION_3D_SCRIPT := preload("res://src/entities/companion/companion_3d.gd")

var health: HealthComponent
var combat: CombatComponent
var camera_rig: Node3D

var _facing_dir: int = 1
var _cutscene_locked: bool = false
var _cutscene_pose_mode: String = ""
var _cutscene_pose_time: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _hurt_timer: float = 0.0
var _was_on_floor: bool = true
var _was_moving: bool = false
var _was_dodging: bool = false
var _dodge_ghosts_spawned: int = 0
var _drone_time: float = 0.0
var _spawn_pos: Vector3 = Vector3(-12.0, 4.05, -0.3)
var _climbing_ladder: Ladder3D = null
var _nearby_ladder: Ladder3D = null
var _ladder_regrab_timer: float = 0.0
var _pass_through_ignored: Array[Dictionary] = []
const FOOTSTEP_MIN_COOLDOWN: float = 0.33
const FOOTSTEP_MIN_SPEED: float = 1.2
const FOOTSTEP_RUN_DB: float = -16.5
const FOOTSTEP_LAND_DB: float = -15.5
const LANDING_MIN_AIRBORNE_SEC: float = 0.14

var _footstep_cooldown: float = 0.0
var _airborne_time: float = 0.0
var _airborne_peak_y: float = 0.0
var _last_footstep_frame: int = -1

# Grapple-Swing state & visuals
var _locked_swing_anchor: Node3D = null
var _active_swing_anchor: Node3D = null
var _last_swing_anchor: Node3D = null
var _swing_anchor_pos: Vector3 = Vector3.ZERO
var _swing_rope_len: float = 7.5
var _swing_tangential_vel: float = 0.0
var _swing_time: float = 0.0
var _swing_hold_time: float = 0.0
var _swing_trigger_mode: String = ""
var _swing_toggle_latched: bool = false
var _swing_whoosh_played: bool = false
var _swing_air_momentum_timer: float = 0.0
var _grapple_same_anchor_cd: float = 0.0
var _space_grapple_lockout: float = 0.0
var _swing_tilt_deg: float = 0.0

# Forgiving crane boom-lip mantle & hero fall landing state
var _mantle_timer: float = 0.0
var _mantle_duration: float = 0.15
var _mantle_start_pos: Vector3 = Vector3.ZERO
var _mantle_end_pos: Vector3 = Vector3.ZERO
var _mantle_exit_vx: float = 0.0
var _hero_land_timer: float = 0.0
var _hero_land_dir: int = 1

var _grapple_cable_root: Node3D = null
var _grapple_outer_mesh: MeshInstance3D = null
var _grapple_core_mesh: MeshInstance3D = null
var _grapple_hook_collar: MeshInstance3D = null
var _grapple_hand_glow: MeshInstance3D = null
var _grapple_core_mat: StandardMaterial3D = null
var _wind_streak_mesh: QuadMesh = null
var _wind_streak_mat: StandardMaterial3D = null

var _sprite: AnimatedSprite3D
var _sprite_base_y: float = 0.90
var _palette_mat: ShaderMaterial
var _contact_shadow: MeshInstance3D
var _shadow_ray: RayCast3D
var _active_archetype: String = ""
var _shoulder_light: OmniLight3D
var _companion_drone: Node3D
var _companion_drone_sprite: Sprite3D
var _companion_drone_light: OmniLight3D
var _companion_kairo: Companion3D = null
var _pending_kairo_session_prompt: bool = false
var _kairo_prompt_delay: float = 0.0
var _nearest_interactable: Node3D
var _nearest_hackable: Node3D
var _prompt_scan_timer: float = 0.0
const PROMPT_SCAN_INTERVAL_SEC: float = 0.08
var _dust_mesh: QuadMesh
var _dust_mat: StandardMaterial3D
var _chaff_mesh: QuadMesh
var _chaff_mat: StandardMaterial3D
var _gold_dust_mat: StandardMaterial3D


func _ready() -> void:
	PixelArtFactory.ensure_initialized()
	collision_layer = 2       # Player
	collision_mask = 1 | 16   # Terrain + PropSolid
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.35

	_setup_collision()
	_setup_visuals()
	_setup_grapple_visuals()
	_setup_components()
	_setup_fx_assets()
	_apply_customization()
	if not GameState.customization_changed.is_connected(_apply_customization):
		GameState.customization_changed.connect(_apply_customization)
	if not GameState.companion_recruited_changed.is_connected(_on_companion_recruited_changed):
		GameState.companion_recruited_changed.connect(_on_companion_recruited_changed)
	if not GameState.companion_follow_changed.is_connected(_on_companion_follow_changed):
		GameState.companion_follow_changed.connect(_on_companion_follow_changed)
	_spawn_pos = global_position
	call_deferred("_ensure_companion_spawned", false)


func _setup_collision() -> void:
	var col := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col == null:
		col = CollisionShape3D.new()
		col.name = "CollisionShape3D"
		add_child(col)
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = 1.74
	col.shape = cap
	col.position = Vector3(0.0, 0.87, 0.0)


func _setup_visuals() -> void:
	_sprite = get_node_or_null("AnimatedSprite3D") as AnimatedSprite3D
	if _sprite == null:
		_sprite = AnimatedSprite3D.new()
		_sprite.name = "AnimatedSprite3D"
		add_child(_sprite)

	_active_archetype = GameState.player_archetype
	_sprite.sprite_frames = PixelArtFactory.get_player_frames(_active_archetype)
	if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("idle"):
		_sprite.animation = "idle"
		_sprite.play("idle")
	var px_sz := PixelArtFactory.get_player_pixel_size(_active_archetype)
	var spr_h := PixelArtFactory.get_player_sprite_height(_active_archetype)
	_sprite.pixel_size = px_sz
	_sprite.shaded = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.centered = true
	_sprite_base_y = spr_h * px_sz * 0.5
	_sprite.position = Vector3(0.0, _sprite_base_y, 0.0)

	_palette_mat = ShaderMaterial.new()
	_palette_mat.shader = PALETTE_SWAP_SHADER
	_palette_mat.set_shader_parameter("enable_palette_swap", 1.0)
	_palette_mat.set_shader_parameter("saturation_mult", 0.80)
	_palette_mat.set_shader_parameter("rim_strength", 0.28)
	_palette_mat.set_shader_parameter("wrap_backlight", 0.48)
	_sprite.material_override = _palette_mat
	if not _sprite.frame_changed.is_connected(_sync_sprite_shader_texture):
		_sprite.frame_changed.connect(_sync_sprite_shader_texture)
	if not _sprite.animation_changed.is_connected(_sync_sprite_shader_texture):
		_sprite.animation_changed.connect(_sync_sprite_shader_texture)
	_sync_sprite_shader_texture()

	_contact_shadow = PixelArtFactory.create_contact_shadow_mesh(0.42, 0.22)
	add_child(_contact_shadow)
	_shadow_ray = RayCast3D.new()
	_shadow_ray.name = "ContactShadowRay"
	_shadow_ray.target_position = Vector3(0.0, -7.5, 0.0)
	_shadow_ray.collision_mask = 1 | 16
	_shadow_ray.position = Vector3(0.0, 0.25, 0.0)
	add_child(_shadow_ray)

	_shoulder_light = get_node_or_null("ShoulderLight") as OmniLight3D
	if _shoulder_light == null:
		_shoulder_light = OmniLight3D.new()
		_shoulder_light.name = "ShoulderLight"
		add_child(_shoulder_light)
	_shoulder_light.position = Vector3(0.0, 1.45, 0.55)
	_shoulder_light.light_color = Color("#ffe0b8")
	_shoulder_light.light_energy = 0.10
	_shoulder_light.light_volumetric_fog_energy = 0.0
	_shoulder_light.omni_range = 2.4
	_shoulder_light.omni_attenuation = 1.45
	_shoulder_light.shadow_enabled = false

	var rim_light := get_node_or_null("PlayerRimLight") as OmniLight3D
	if rim_light == null:
		rim_light = OmniLight3D.new()
		rim_light.name = "PlayerRimLight"
		add_child(rim_light)
	rim_light.position = Vector3(0.0, 2.05, -0.42)
	rim_light.light_color = Color("#ffcf94")
	rim_light.light_energy = 0.08
	rim_light.light_volumetric_fog_energy = 0.0
	rim_light.omni_range = 2.2
	rim_light.shadow_enabled = false

	_setup_companion_drone()


func _setup_companion_drone() -> void:
	_companion_drone = Node3D.new()
	_companion_drone.name = "CompanionMiniDrone"
	_companion_drone.position = Vector3(-0.65, 1.85, -0.24)
	_companion_drone.visible = GameState.companion_drone_enabled
	add_child(_companion_drone)

	_companion_drone_sprite = Sprite3D.new()
	_companion_drone_sprite.texture = PixelArtFactory.get_companion_drone_texture()
	_companion_drone_sprite.pixel_size = 0.026
	_companion_drone_sprite.shaded = false
	_companion_drone_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_companion_drone_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_companion_drone.add_child(_companion_drone_sprite)

	_companion_drone_light = OmniLight3D.new()
	_companion_drone_light.light_energy = 0.58
	_companion_drone_light.omni_range = 3.0
	_companion_drone_light.light_volumetric_fog_energy = 0.0
	_companion_drone_light.shadow_enabled = false
	_companion_drone_light.position = Vector3(0.0, 0.0, 0.20)
	_companion_drone.add_child(_companion_drone_light)


func _sync_sprite_shader_texture() -> void:
	if _sprite == null or _palette_mat == null or _sprite.sprite_frames == null:
		return
	var anim := _sprite.animation
	if not _sprite.sprite_frames.has_animation(anim):
		return
	var count := _sprite.sprite_frames.get_frame_count(anim)
	if count <= 0:
		return
	var frame_idx := clampi(_sprite.frame, 0, count - 1)
	var tex := _sprite.sprite_frames.get_frame_texture(anim, frame_idx)
	if tex != null:
		_palette_mat.set_shader_parameter("sprite_texture", tex)


func _apply_customization() -> void:
	var arch := GameState.player_archetype
	if _sprite != null and arch != _active_archetype:
		_active_archetype = arch
		var cur_anim := _sprite.animation
		_sprite.sprite_frames = PixelArtFactory.get_player_frames(arch)
		var px_sz := PixelArtFactory.get_player_pixel_size(arch)
		var spr_h := PixelArtFactory.get_player_sprite_height(arch)
		_sprite.pixel_size = px_sz
		_sprite_base_y = spr_h * px_sz * 0.5
		_sprite.position = Vector3(0.0, _sprite_base_y, 0.0)
		if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(cur_anim):
			_sprite.play(cur_anim)
		else:
			PixelArtFactory.safe_play(_sprite, "idle")
		_sync_sprite_shader_texture()

	var jp: Dictionary = GameState.JACKET_PRESETS.get(GameState.jacket_preset, GameState.JACKET_PRESETS["weathered_olive"])
	var hp: Dictionary = GameState.HAIR_PRESETS.get(GameState.hair_preset, GameState.HAIR_PRESETS["neon_violet"])
	var tp: Dictionary = GameState.TRIM_PRESETS.get(GameState.trim_preset, GameState.TRIM_PRESETS["synth_lavender"])
	var glow_col: Color = GameState.get_active_glow_color(false)

	if _palette_mat != null:
		if arch == "arthur":
			if PixelArtFactory.is_craftpix_arthur_active():
				# Preserve 1 Biker's dark #38002c outline ink; remap jacket, navy sleeves/pants, hair & tech accent cleanly
				_palette_mat.set_shader_parameter("src_jacket_primary", Color("#e6336a"))
				_palette_mat.set_shader_parameter("src_jacket_secondary", Color("#222a5c"))
				_palette_mat.set_shader_parameter("src_hair_primary", Color("#683c34"))
				_palette_mat.set_shader_parameter("src_hair_secondary", Color("#4e2c26"))
				_palette_mat.set_shader_parameter("src_trim_primary", Color("#663b93"))
				_palette_mat.set_shader_parameter("src_trim_secondary", Color("#2c5b6d"))
				_palette_mat.set_shader_parameter("src_glow_color", Color("#158968"))
			else:
				_palette_mat.set_shader_parameter("src_jacket_primary", Color("#9c5c2a"))
				_palette_mat.set_shader_parameter("src_jacket_secondary", Color("#6b3b16"))
				_palette_mat.set_shader_parameter("src_hair_primary", Color("#574b5e"))
				_palette_mat.set_shader_parameter("src_hair_secondary", Color("#372e3d"))
				_palette_mat.set_shader_parameter("src_trim_primary", Color("#d93b36"))
				_palette_mat.set_shader_parameter("src_trim_secondary", Color("#8a1e1c"))
				_palette_mat.set_shader_parameter("src_glow_color", Color("#ff2245"))
		else:
			_palette_mat.set_shader_parameter("src_jacket_primary", Color("#ffd800"))
			_palette_mat.set_shader_parameter("src_jacket_secondary", Color("#ec7809"))
			_palette_mat.set_shader_parameter("src_hair_primary", Color("#c51aea"))
			_palette_mat.set_shader_parameter("src_hair_secondary", Color("#93278f"))
			_palette_mat.set_shader_parameter("src_trim_primary", Color("#fcfcfc"))
			_palette_mat.set_shader_parameter("src_trim_secondary", Color("#a096d1"))
			_palette_mat.set_shader_parameter("src_glow_color", Color("#ff2245"))

		_palette_mat.set_shader_parameter("jacket_primary", jp["primary"])
		_palette_mat.set_shader_parameter("jacket_secondary", jp["secondary"])
		_palette_mat.set_shader_parameter("hair_primary", hp["primary"])
		_palette_mat.set_shader_parameter("hair_secondary", hp["secondary"])
		_palette_mat.set_shader_parameter("trim_primary", tp["primary"])
		_palette_mat.set_shader_parameter("trim_secondary", tp["secondary"])
		_palette_mat.set_shader_parameter("glow_color", glow_col)

	if _companion_drone != null:
		_companion_drone.visible = GameState.companion_drone_enabled
	if _companion_drone_sprite != null:
		_companion_drone_sprite.modulate = glow_col.lerp(Color.WHITE, 0.45)
	if _companion_drone_light != null:
		_companion_drone_light.light_color = glow_col


func teleport_to(pos: Vector3) -> void:
	if _active_swing_anchor != null:
		_cancel_swing_clean()
	_mantle_timer = 0.0
	if _climbing_ladder != null:
		_stop_climbing(false)
	global_position = pos
	velocity = Vector3.ZERO
	_airborne_peak_y = pos.y
	_cleanup_pass_through_exceptions(true)
	_prompt_scan_timer = 0.0
	GameState.update_player_district(global_position)
	if _companion_kairo != null and is_instance_valid(_companion_kairo) and GameState.companion_kairo_following:
		_companion_kairo.warp_near_player(false)
	if camera_rig != null and camera_rig.has_method("snap_to_target"):
		camera_rig.call("snap_to_target")


func _on_companion_recruited_changed(companion_id: String, recruited: bool) -> void:
	if companion_id != "kairo":
		return
	if recruited:
		_ensure_companion_spawned(true)
	elif _companion_kairo != null and is_instance_valid(_companion_kairo):
		_companion_kairo.queue_free()
		_companion_kairo = null


func _on_companion_follow_changed(companion_id: String, following: bool) -> void:
	if companion_id != "kairo":
		return
	if following and GameState.companion_kairo_recruited:
		_ensure_companion_spawned(false)


func _ensure_companion_spawned(from_live_recruit: bool = false) -> void:
	if not GameState.companion_kairo_recruited or get_tree() == null:
		return
	var scene_path := ""
	if get_tree().current_scene != null:
		scene_path = str(get_tree().current_scene.scene_file_path).to_lower()
	# If player already told Kairo to stay behind this session, keep him at the main hub only (don't drag him into other scenes!)
	if GameState.companion_kairo_session_prompted and not GameState.companion_kairo_following and not scene_path.ends_with("main.tscn"):
		return
	if _companion_kairo != null and is_instance_valid(_companion_kairo):
		return
	var existing := get_tree().get_first_node_in_group("companion_kairo") as Companion3D
	if existing != null and is_instance_valid(existing):
		_companion_kairo = existing
		_companion_kairo.bind_player(self)
		return
	var host := get_parent()
	if host == null:
		return
	var kairo := COMPANION_3D_SCRIPT.new() as Companion3D
	var start_pos := global_position + Vector3(-float(_facing_dir) * 2.35, 0.08, -0.10)
	if from_live_recruit:
		# Step out seamlessly from Night Market alley entrance (X=+36.0) when recruited in Sector 04
		var alley_pos := Vector3(36.0, 0.05, -1.55)
		if global_position.distance_to(alley_pos) < 8.0:
			start_pos = alley_pos
	elif not GameState.companion_kairo_session_prompted:
		# Fresh session load/continue: Kairo stands relaxed right beside your starting spot and asks if you want him along!
		start_pos = global_position + Vector3(2.35, 0.06, -0.25)
		_pending_kairo_session_prompt = true
		_kairo_prompt_delay = 0.18
	elif not GameState.companion_kairo_following:
		# Returning to main.tscn while Kairo was told to hold down the fort -> wait calmly at Safehouse rooftop
		start_pos = Vector3(-9.6, 4.06, -0.55)
	kairo.position = start_pos
	host.add_child(kairo)
	kairo.bind_player(self)
	_companion_kairo = kairo


func _tick_pending_kairo_session_prompt(delta: float) -> void:
	if not _pending_kairo_session_prompt:
		return
	if not GameState.companion_kairo_recruited or GameState.companion_kairo_session_prompted:
		_pending_kairo_session_prompt = false
		return
	if GameState.is_ui_open() or GameState.portal_transitioning:
		return
	if _kairo_prompt_delay > 0.0:
		_kairo_prompt_delay = maxf(0.0, _kairo_prompt_delay - delta)
		return
	_pending_kairo_session_prompt = false
	var sc := get_tree().current_scene if get_tree() != null else null
	if sc == null:
		return
	var dui := sc.get_node_or_null("DialogueUI")
	if dui != null and dui.has_method("open_comms_dialogue"):
		dui.call("open_comms_dialogue", "kairo_session_choice")


func get_companion() -> Companion3D:
	if _companion_kairo != null and is_instance_valid(_companion_kairo):
		return _companion_kairo
	if get_tree() != null:
		_companion_kairo = get_tree().get_first_node_in_group("companion_kairo") as Companion3D
	return _companion_kairo


func _setup_components() -> void:
	health = HealthComponent.new()
	health.name = "HealthComponent"
	health.sync_with_game_state = true
	add_child(health)
	health.set_flash_sprite(_sprite)
	health.damaged.connect(func(_amt: float, _src: Node3D) -> void:
		_hurt_timer = 0.22
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_sfx"):
			am.call("play_sfx", "player_hurt", -3.0, 0.06)
	)
	health.died.connect(_on_player_died)

	combat = CombatComponent.new()
	combat.name = "CombatComponent"
	combat.player = self
	combat.health_component = health
	combat.camera_rig = camera_rig
	add_child(combat)


func _setup_fx_assets() -> void:
	_dust_mesh = VfxFactory.create_foot_dust_quad()
	_dust_mat = VfxFactory.get_soft_smoke_material(Color(0.68, 0.78, 0.88, 0.36))


func set_camera_rig(rig: Node3D) -> void:
	camera_rig = rig
	if combat != null:
		combat.camera_rig = rig


var _respawn_notification_text: String = "SYSTEM CRITICAL — REBOOTING AT SAFEHOUSE"


func set_spawn_position(pos: Vector3) -> void:
	_spawn_pos = pos
	global_position = pos
	if _companion_kairo != null and is_instance_valid(_companion_kairo) and GameState.companion_kairo_following:
		_companion_kairo.warp_near_player(false)


func set_respawn_checkpoint(pos: Vector3, notification_text: String = "") -> void:
	_spawn_pos = pos
	if not notification_text.is_empty():
		_respawn_notification_text = notification_text


func get_respawn_checkpoint() -> Vector3:
	return _spawn_pos


func set_cutscene_locked(locked: bool) -> void:
	if _cutscene_locked == locked:
		return
	_cutscene_locked = locked
	if _cutscene_locked:
		if _active_swing_anchor != null:
			_cancel_swing_clean()
		_set_locked_swing_anchor(null)
		_mantle_timer = 0.0
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_hero_land_timer = 0.0
		_airborne_time = 0.0
		_airborne_peak_y = global_position.y
		_was_moving = false
		_was_dodging = false
		velocity.x = 0.0
		velocity.z = 0.0
		if is_on_floor():
			velocity.y = 0.0
		nearby_prompts_changed.emit("", "")
	else:
		_cutscene_pose_mode = ""
		_cutscene_pose_time = 0.0
		_airborne_time = 0.0
		_airborne_peak_y = global_position.y
		_was_on_floor = is_on_floor()
		_prompt_scan_timer = 0.0


func set_cutscene_pose(pose_mode: String) -> void:
	## Cutscene-only pose override (active exclusively while _cutscene_locked == true;
	## uses existing sprite animations without altering combat or sprite shaders).
	_cutscene_pose_mode = pose_mode
	_cutscene_pose_time = 0.0


func get_cutscene_pose() -> String:
	return _cutscene_pose_mode


func is_cutscene_locked() -> bool:
	return _cutscene_locked


func _unhandled_input(event: InputEvent) -> void:
	if GameState.is_ui_open() or _cutscene_locked:
		return

	if event.is_action_pressed("grapple_swing"):
		if _active_swing_anchor != null:
			if _swing_toggle_latched:
				_release_swing(true)
			get_viewport().set_input_as_handled()
			return
		elif _can_start_grapple_from_action(event):
			_start_swing(_locked_swing_anchor, "grapple_action")
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("jump"):
		if _active_swing_anchor != null:
			_release_swing(true)
			get_viewport().set_input_as_handled()
			return
		_jump_buffer_timer = JUMP_BUFFER
	elif event.is_action_pressed("attack"):
		if _active_swing_anchor != null:
			return
		combat.try_attack(_facing_dir, _read_combat_directional_input())
	elif event.is_action_pressed("kick"):
		if _active_swing_anchor != null:
			return
		combat.try_kick(_facing_dir, _read_combat_directional_input())
	elif event.is_action_pressed("parry"):
		if _active_swing_anchor != null:
			return
		combat.try_parry(_facing_dir)
		_notify_tutorial_action("parry")
	elif event.is_action_pressed("dodge"):
		if _active_swing_anchor != null:
			_release_swing(true)
			return
		var mx := int(signf(Input.get_axis("move_left", "move_right")))
		if combat.try_dodge(mx if mx != 0 else _facing_dir):
			_notify_tutorial_action("dodge")
			_dodge_ghosts_spawned = 0
			_was_dodging = true
			if is_on_floor():
				velocity.y = 2.05
			_spawn_dodge_spray(global_position, combat.get_dodge_dir(), true)
	elif event.is_action_pressed("shoot"):
		if _active_swing_anchor != null:
			return
		combat.try_shoot(_facing_dir)
	elif event.is_action_pressed("companion_assist"):
		if GameState.companion_kairo_following:
			var ally := get_companion()
			if ally != null:
				ally.try_trigger_assist()
	elif event.is_action_pressed("interact"):
		_scan_nearby_prompts()
		if _climbing_ladder == null and _nearby_ladder != null and _nearby_ladder.is_shaft and global_position.y >= (_nearby_ladder.top_y - 0.55) and _nearby_ladder.can_climb_down(global_position):
			_start_climbing(_nearby_ladder, true)
			_notify_tutorial_action("interact")
		elif _nearest_interactable != null and is_instance_valid(_nearest_interactable):
			if _nearest_interactable.has_method("interact"):
				_nearest_interactable.call("interact", self)
				_notify_tutorial_action("interact")
	elif event.is_action_pressed("hack"):
		_scan_nearby_prompts()
		if _nearest_hackable != null and is_instance_valid(_nearest_hackable):
			if _nearest_hackable.has_method("try_hack"):
				_nearest_hackable.call("try_hack", self)
				_notify_tutorial_action("hack")


func _process(_delta: float) -> void:
	if _active_swing_anchor != null and is_instance_valid(_active_swing_anchor):
		_update_grapple_cable_visual()


func _physics_process(delta: float) -> void:
	if _hurt_timer > 0.0:
		_hurt_timer = maxf(0.0, _hurt_timer - delta)
	if _ladder_regrab_timer > 0.0:
		_ladder_regrab_timer = maxf(0.0, _ladder_regrab_timer - delta)
	if _grapple_same_anchor_cd > 0.0:
		_grapple_same_anchor_cd = maxf(0.0, _grapple_same_anchor_cd - delta)
	if _space_grapple_lockout > 0.0:
		_space_grapple_lockout = maxf(0.0, _space_grapple_lockout - delta)
	if _swing_air_momentum_timer > 0.0:
		_swing_air_momentum_timer = maxf(0.0, _swing_air_momentum_timer - delta)
	if _hero_land_timer > 0.0:
		_hero_land_timer = maxf(0.0, _hero_land_timer - delta)

	_cleanup_pass_through_exceptions(false)
	_nearby_ladder = _find_nearby_ladder()
	_tick_pending_kairo_session_prompt(delta)

	if GameState.is_ui_open() or _cutscene_locked:
		if _active_swing_anchor != null:
			_cancel_swing_clean()
		_set_locked_swing_anchor(null)
		velocity.x = move_toward(velocity.x, 0.0, GROUND_DECEL * delta)
		velocity.z = move_toward(velocity.z, 0.0, GROUND_DECEL * delta)
		if _climbing_ladder == null and not is_on_floor():
			velocity.y = maxf(velocity.y - GRAVITY_DOWN * delta, -MAX_FALL_SPEED)
		elif _climbing_ladder != null:
			velocity.y = 0.0
		move_and_slide()
		if _cutscene_locked:
			_airborne_time = 0.0
			_airborne_peak_y = global_position.y
			_was_on_floor = is_on_floor()
			_update_companion_drone(delta)
			_update_contact_shadow()
		_update_animation(delta)
		return

	if _mantle_timer > 0.0:
		_process_boom_mantle(delta)
		return

	if _active_swing_anchor != null:
		if not is_instance_valid(_active_swing_anchor):
			_cancel_swing_clean()
		else:
			_process_swing(delta)
			return

	if _climbing_ladder != null:
		_set_locked_swing_anchor(null)
		if not is_instance_valid(_climbing_ladder) or not _climbing_ladder.is_player_in_zone(global_position):
			_stop_climbing(false)
		else:
			_process_ladder_climb(delta)
			return

	_scan_grapple_anchor()

	if is_on_floor():
		_coyote_timer = COYOTE_TIME
		_swing_air_momentum_timer = 0.0
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = JUMP_BUFFER
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	var move_x := Input.get_axis("move_left", "move_right")
	var move_z := Input.get_axis("move_depth_in", "move_depth_out")

	# Mid-air [Space] Hold effortless Spider-Man grapple latch when airborne near a locked crane hook!
	if not is_on_floor() and _locked_swing_anchor != null and is_instance_valid(_locked_swing_anchor):
		if _space_grapple_lockout <= 0.0 and Input.is_action_pressed("jump") and (_airborne_time >= 0.22 or (_airborne_time >= 0.12 and velocity.y <= 5.4)):
			_start_swing(_locked_swing_anchor, "space_hold")
			_process_swing(delta)
			return

	if _nearby_ladder != null and _ladder_regrab_timer <= 0.0 and not combat.is_dodging():
		var want_up := Input.is_action_pressed("move_depth_in")
		var want_down := Input.is_action_pressed("move_depth_out")
		if want_up and _nearby_ladder.can_climb_up(global_position):
			_start_climbing(_nearby_ladder, false)
			_process_ladder_climb(delta)
			return
		elif want_down and _nearby_ladder.can_climb_down(global_position):
			_start_climbing(_nearby_ladder, true)
			_process_ladder_climb(delta)
			return

	if combat.is_dodging():
		var dodge_t := combat.get_dodge_progress()
		var speed_curve := 13.6 * (1.0 - 0.58 * dodge_t * dodge_t)
		velocity.x = float(combat.get_dodge_dir()) * speed_curve
		velocity.z = 0.0
		_facing_dir = combat.get_dodge_dir()
		var dive_arc := sin(clampf(dodge_t, 0.0, 1.0) * PI)
		if _sprite != null:
			_sprite.rotation_degrees.z = -26.0 * float(_facing_dir) * dive_arc
			_sprite.scale = Vector3(1.0 + 0.20 * dive_arc, 1.0 - 0.16 * dive_arc, 1.0)
		# Spawn 3 staggered cyan-tinted pixel-art afterimage ghosts inside the dive-dodge i-frame window
		var ghost_marks := [0.06, 0.28, 0.52]
		while _dodge_ghosts_spawned < ghost_marks.size() and combat.is_dodge_invulnerable() and dodge_t >= float(ghost_marks[_dodge_ghosts_spawned]):
			_spawn_dodge_afterimage(_dodge_ghosts_spawned)
			_dodge_ghosts_spawned += 1
		_was_dodging = true
	else:
		if _was_dodging:
			_was_dodging = false
			_spawn_dodge_spray(global_position, _facing_dir, false)
			if _sprite != null:
				_sprite.scale = Vector3(1.16, 0.85, 1.0)
		if combat.is_lunging():
			combat.tick_lunge(delta)
		elif combat.is_attacking() and combat.get_melee_phase() != CombatComponent.MeleePhase.IDLE:
			# Grounded melee commitment with smooth friction so step-ins feel weighty (still defense-cancellable!)
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
			velocity.z = move_toward(velocity.z, move_z * DEPTH_SPEED * 0.38, GROUND_DECEL * delta)
		else:
			var moving_now := absf(move_x) > 0.05
			var preserve_swing_glide := (not is_on_floor()) and _swing_air_momentum_timer > 0.0
			if moving_now:
				var new_dir := 1 if move_x > 0.0 else -1
				if is_on_floor() and (not _was_moving or new_dir != _facing_dir):
					_spawn_dust_puff(global_position, 4)
				_facing_dir = new_dir
				var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
				var speed := MOVE_SPEED
				if Input.is_action_pressed("interact") and _is_near_push_crate():
					speed = 3.6
					_nearest_interactable.call("push_step", signf(move_x), delta)
				if preserve_swing_glide and (velocity.x * move_x > 0.0) and absf(velocity.x) > speed:
					# Preserve thrilling post-swing forward flight speed instead of clamping down to MOVE_SPEED!
					velocity.x = move_toward(velocity.x, move_x * speed, 3.2 * delta)
				else:
					velocity.x = move_toward(velocity.x, move_x * speed, accel * delta)
			else:
				var decel := GROUND_DECEL if is_on_floor() else (3.6 if preserve_swing_glide else AIR_DECEL)
				velocity.x = move_toward(velocity.x, 0.0, decel * delta)
			_was_moving = moving_now

			if absf(move_z) > 0.05:
				velocity.z = move_toward(velocity.z, move_z * DEPTH_SPEED, GROUND_ACCEL * delta)
			else:
				velocity.z = move_toward(velocity.z, 0.0, GROUND_DECEL * delta)

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and not combat.is_dodging():
		velocity.y = sqrt(2.0 * GRAVITY_UP * JUMP_HEIGHT)
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_spawn_dust_puff(global_position, 5)
		if _sprite != null:
			_sprite.scale = Vector3(0.88, 1.12, 1.0)

	if Input.is_action_just_released("jump") and velocity.y > 0.0 and _swing_air_momentum_timer <= 0.0:
		velocity.y *= 0.45

	if not is_on_floor():
		var g := GRAVITY_UP if velocity.y > 0.0 else GRAVITY_DOWN
		velocity.y = maxf(velocity.y - g * delta, -MAX_FALL_SPEED)

	move_and_slide()
	global_position.z = clampf(global_position.z, Z_MIN, Z_MAX)

	# Forgiving 1.35m crane boom-lip mantle when approaching the lip of an elevated deck mid-air!
	if not is_on_floor() and _try_start_boom_lip_mantle(move_x):
		return

	# Landing dust, squash & superhero drop-roll feedback (ZERO lethal fall damage!)
	if is_on_floor():
		if not _was_on_floor:
			var fall_drop := maxf(0.0, _airborne_peak_y - global_position.y)
			if fall_drop >= HERO_LANDING_MIN_DROP_Y:
				_trigger_hero_landing_roll(fall_drop)
			else:
				_spawn_dust_puff(global_position, 6)
				if _sprite != null:
					_sprite.scale = Vector3(1.12, 0.88, 1.0)
				if _airborne_time >= LANDING_MIN_AIRBORNE_SEC and _footstep_cooldown <= 0.0:
					_footstep_cooldown = FOOTSTEP_MIN_COOLDOWN
					var am_land := get_node_or_null("/root/AudioManager")
					if am_land != null:
						if am_land.has_method("play_sfx"):
							am_land.call("play_sfx", "land_thud", -7.5, 0.06, 1.0)
						if am_land.has_method("play_footstep"):
							am_land.call("play_footstep", global_position, "", FOOTSTEP_LAND_DB)
					if _is_in_outskirts_farmland(global_position) and global_position.x < -38.0:
						_trigger_wheat_motion_burst(0.85)
		_airborne_time = 0.0
		_airborne_peak_y = global_position.y
	else:
		if _was_on_floor:
			_airborne_peak_y = global_position.y
		else:
			_airborne_peak_y = maxf(_airborne_peak_y, global_position.y)
		_airborne_time += delta
	_was_on_floor = is_on_floor()

	if _footstep_cooldown > 0.0:
		_footstep_cooldown = maxf(0.0, _footstep_cooldown - delta)
	_update_run_cycle_footsteps()

	if not GameState.onboarding_street_reached and (global_position.x > 8.5 or global_position.y < 1.5):
		GameState.onboarding_street_reached = true

	GameState.update_player_district(global_position)
	_update_companion_drone(delta)
	_update_contact_shadow()
	_prompt_scan_timer -= delta
	if _prompt_scan_timer <= 0.0:
		_prompt_scan_timer = PROMPT_SCAN_INTERVAL_SEC
		_scan_nearby_prompts()
	_update_animation(delta)


func _update_contact_shadow() -> void:
	if _contact_shadow == null:
		return
	if _climbing_ladder != null:
		_contact_shadow.visible = false
		return
	if is_on_floor():
		_contact_shadow.visible = true
		_contact_shadow.position = Vector3(0.0, 0.018, 0.0)
		_contact_shadow.scale = Vector3.ONE
		return
	if _shadow_ray != null and _shadow_ray.is_colliding():
		var hit_y := _shadow_ray.get_collision_point().y
		var height := maxf(0.0, global_position.y - hit_y)
		if height < 4.5:
			_contact_shadow.visible = true
			_contact_shadow.global_position = Vector3(global_position.x, hit_y + 0.018, global_position.z)
			var s := clampf(1.0 - height * 0.16, 0.35, 1.0)
			_contact_shadow.scale = Vector3(s, 1.0, s)
			return
	_contact_shadow.visible = false


func _update_companion_drone(delta: float) -> void:
	if _companion_drone == null or not _companion_drone.visible:
		return
	_drone_time += delta
	var target_local := Vector3(-float(_facing_dir) * 0.68, 1.85 + sin(_drone_time * 3.1) * 0.11, -0.26)
	_companion_drone.position = _companion_drone.position.lerp(target_local, 1.0 - exp(-7.0 * delta))
	if _companion_drone_sprite != null:
		_companion_drone_sprite.flip_h = _facing_dir < 0


func _is_near_push_crate() -> bool:
	if _nearest_interactable == null or not is_instance_valid(_nearest_interactable):
		return false
	return _nearest_interactable.has_method("push_step") and _nearest_interactable.get("prop_kind") == InteractableProp.PropKind.PUSH_CRATE


func _scan_nearby_prompts() -> void:
	var best_inter: Node3D = null
	var best_inter_dist := INF
	var inter_prompt := ""

	var qm := get_node_or_null("/root/QuestManager")
	for node in get_tree().get_nodes_in_group("interactables"):
		var prop := node as Node3D
		if prop == null or not is_instance_valid(prop):
			continue
		var p_pos := prop.global_position
		if prop.has_method("get_interaction_world_pos"):
			p_pos = prop.call("get_interaction_world_pos")
		var d := Vector2(p_pos.x - global_position.x, p_pos.y - global_position.y).length()
		var dy := absf(p_pos.y - global_position.y)
		var dz := absf(p_pos.z - global_position.z)
		var max_d := INTERACT_RANGE
		var max_dz := 1.85
		var score_d := d
		if prop is InteractableProp and (prop as InteractableProp).prop_kind == InteractableProp.PropKind.RELAY_CORE_TERMINAL:
			max_d = INTERACT_RANGE + 0.65
			max_dz = 2.60
			if qm != null and qm.has_method("is_quest_active") and bool(qm.call("is_quest_active", "act1_02_bunker_core")):
				score_d -= 1.25
		if prop is NPCContact:
			var npc_c := prop as NPCContact
			if npc_c.npc_id == "kairo" or npc_c.npc_id == "rourke" or npc_c.npc_id == "outskirts_scout" or npc_c.npc_id == "homesteader_mara":
				max_d = INTERACT_RANGE + 0.55
				max_dz = 2.75
				score_d -= 0.75
			if qm != null and qm.has_method("get_npc_marker"):
				if str(qm.call("get_npc_marker", npc_c.npc_id)) == "turnin":
					score_d -= 0.65
		elif prop is Companion3D:
			# Keep Kairo easy to talk to, but never steal [E] from adjacent crates, pads, terminals, or NPCs
			score_d += 0.85
		if dy < 3.0 and d <= max_d and dz <= max_dz and score_d < best_inter_dist:
			var text := ""
			if prop.has_method("get_prompt_text"):
				text = str(prop.call("get_prompt_text"))
			if not text.is_empty():
				best_inter = prop
				best_inter_dist = score_d
				inter_prompt = text

	var best_hack: Node3D = null
	var best_hack_dist := INF
	var hack_prompt := ""

	for node in get_tree().get_nodes_in_group("hackables"):
		var hnode := node as Node3D
		if hnode == null or not is_instance_valid(hnode) or hnode == best_inter:
			continue
		var h_pos := hnode.global_position
		var dy := absf(h_pos.y - global_position.y)
		var d := Vector2(h_pos.x - global_position.x, h_pos.y - global_position.y).length()
		if dy < 3.0 and d <= HACK_RANGE and d < best_hack_dist:
			var htext := ""
			if hnode.has_method("get_hack_prompt_text"):
				htext = str(hnode.call("get_hack_prompt_text"))
			if not htext.is_empty():
				best_hack = hnode
				best_hack_dist = d
				hack_prompt = htext

	_nearest_interactable = best_inter
	_nearest_hackable = best_hack
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null and not GameState.is_ui_open():
		if _nearest_hackable != null and tm.has_method("trigger_hint"):
			tm.call("trigger_hint", "hint_hack_relay")
		elif _nearest_interactable is SafehousePad and tm.has_method("has_seen_hint") and bool(tm.call("has_seen_hint", "hint_basics")):
			if str(tm.call("get_active_hint_id")) != "hint_basics":
				tm.call("trigger_hint", "hint_safehouse_hub")
	if _climbing_ladder != null and is_instance_valid(_climbing_ladder):
		inter_prompt = _climbing_ladder.get_prompt_text(global_position, true)
	elif _nearby_ladder != null and is_instance_valid(_nearby_ladder):
		if best_inter == null or (_nearby_ladder.is_shaft and global_position.y >= (_nearby_ladder.top_y - 0.55)) or best_inter_dist > 1.25:
			inter_prompt = _nearby_ladder.get_prompt_text(global_position, false)
	nearby_prompts_changed.emit(inter_prompt, hack_prompt)


func _read_combat_directional_input() -> Vector2:
	var mx := Input.get_axis("move_left", "move_right")
	var up_down := 0.0
	if Input.is_action_pressed("move_depth_in"):
		up_down += 1.0
	if Input.is_action_pressed("move_depth_out"):
		up_down -= 1.0
	return Vector2(mx, up_down)


func spawn_combat_dust_puff(world_pos: Vector3, count: int) -> void:
	_spawn_dust_puff(world_pos, count)


func _update_animation(delta: float) -> void:
	if _sprite == null:
		return

	_sprite.flip_h = _facing_dir < 0
	if _cutscene_locked and not _cutscene_pose_mode.is_empty():
		_cutscene_pose_time += delta
		var cp_scale := Vector3.ONE
		var cp_tilt := 0.0
		var cp_pos := Vector3(0.0, _sprite_base_y, 0.0)
		var cp_anim := "idle"
		var cp_hold_frame := -1
		match _cutscene_pose_mode:
			"pod_strike":
				cp_anim = "attack"
				cp_scale = Vector3(1.06, 0.96, 1.0)
				cp_tilt = -12.0 * float(_facing_dir)
				cp_pos.x = 0.14 * float(_facing_dir)
			"pod_land":
				cp_anim = "dodge" if (_sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("dodge")) else "idle"
				cp_scale = Vector3(1.16, 0.78, 1.0)
				cp_tilt = -8.0 * float(_facing_dir)
				cp_pos.y = _sprite_base_y - 0.12
			"purge_recoil":
				cp_anim = "hurt"
				var spasm := sin(_cutscene_pose_time * 58.0) * 0.045
				cp_scale = Vector3(0.94, 1.04, 1.0)
				cp_tilt = 16.0 * float(_facing_dir)
				cp_pos = Vector3(-0.08 * float(_facing_dir) + spasm, _sprite_base_y - 0.04, 0.0)
			"purge_kneel":
				if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("sweep"):
					cp_anim = "sweep"
					cp_hold_frame = 0
				elif _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("dodge"):
					cp_anim = "dodge"
					cp_hold_frame = 0
				else:
					cp_anim = "hurt"
				var tremor := sin(_cutscene_pose_time * 48.0) * 0.032
				cp_scale = Vector3(1.14, 0.74, 1.0)
				cp_tilt = -14.0 * float(_facing_dir)
				cp_pos = Vector3(tremor, _sprite_base_y - 0.16, 0.0)
		_sprite.scale = _sprite.scale.lerp(cp_scale, 1.0 - exp(-20.0 * delta))
		_sprite.rotation_degrees.z = lerpf(_sprite.rotation_degrees.z, cp_tilt, 1.0 - exp(-22.0 * delta))
		_sprite.position = _sprite.position.lerp(cp_pos, 1.0 - exp(-22.0 * delta))
		if cp_hold_frame >= 0 and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(cp_anim):
			if _sprite.animation != cp_anim:
				_sprite.animation = cp_anim
			_sprite.frame = clampi(cp_hold_frame, 0, maxi(0, _sprite.sprite_frames.get_frame_count(cp_anim) - 1))
			_sprite.pause()
		else:
			PixelArtFactory.safe_play(_sprite, cp_anim)
		_sync_sprite_shader_texture()
		return

	var target_sprite_pos := Vector3(0.0, _sprite_base_y, 0.0)
	if combat == null or not combat.is_dodging():
		if _active_swing_anchor != null:
			_sprite.scale = _sprite.scale.lerp(Vector3(0.95, 1.07, 1.0), 1.0 - exp(-12.0 * delta))
			_sprite.rotation_degrees.z = lerpf(_sprite.rotation_degrees.z, _swing_tilt_deg, 1.0 - exp(-15.0 * delta))
		elif _hero_land_timer > 0.0:
			var roll_t := clampf(_hero_land_timer / 0.28, 0.0, 1.0)
			var roll_arc := sin(roll_t * PI)
			_sprite.scale = _sprite.scale.lerp(Vector3(1.18, 0.78, 1.0), 1.0 - exp(-18.0 * delta))
			_sprite.rotation_degrees.z = lerpf(_sprite.rotation_degrees.z, -24.0 * float(_hero_land_dir) * roll_arc, 1.0 - exp(-22.0 * delta))
		elif combat != null and combat.get_melee_phase() != CombatComponent.MeleePhase.IDLE:
			# Crisp, grounded 3-phase motion cues on original AnimatedSprite3D (NO mixels/distortion!)
			var pose: Dictionary = combat.get_melee_motion_pose()
			var target_tilt := float(pose.get("tilt_deg", 0.0))
			target_sprite_pos = Vector3(float(pose.get("offset_x", 0.0)), _sprite_base_y + float(pose.get("offset_y", 0.0)), 0.0)
			_sprite.scale = _sprite.scale.lerp(Vector3.ONE, 1.0 - exp(-18.0 * delta))
			_sprite.rotation_degrees.z = lerpf(_sprite.rotation_degrees.z, target_tilt, 1.0 - exp(-28.0 * delta))
		else:
			_sprite.scale = _sprite.scale.lerp(Vector3.ONE, 1.0 - exp(-14.0 * delta))
			var target_tilt := (-10.0 * float(_facing_dir)) if (combat != null and combat.is_lunging()) else 0.0
			if not is_on_floor() and _swing_air_momentum_timer > 0.0:
				target_tilt = clampf(-velocity.x * 1.1, -18.0, 18.0)
			_sprite.rotation_degrees.z = lerpf(_sprite.rotation_degrees.z, target_tilt, 1.0 - exp(-20.0 * delta))
	_sprite.position = _sprite.position.lerp(target_sprite_pos, 1.0 - exp(-24.0 * delta))

	var target_anim := "idle"
	if _hurt_timer > 0.0:
		target_anim = "hurt"
	elif _active_swing_anchor != null:
		target_anim = "jump"
	elif _mantle_timer > 0.0:
		target_anim = "jump"
	elif _hero_land_timer > 0.0 and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("dodge"):
		target_anim = "dodge"
	elif _climbing_ladder != null:
		target_anim = "climb"
	elif combat != null:
		if combat.is_dodging():
			target_anim = "dodge"
		elif combat.is_shooting():
			target_anim = "shoot"
		elif combat.is_parrying():
			target_anim = "parry"
		elif combat.is_attacking():
			var move_anim := combat.get_active_move_anim()
			if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(move_anim):
				target_anim = move_anim
			else:
				target_anim = "attack"
		elif not is_on_floor():
			if velocity.y < -0.5 and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("fall"):
				target_anim = "fall"
			else:
				target_anim = "jump"
		elif Vector2(velocity.x, velocity.z).length() > 0.35:
			target_anim = "run" if (_sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("run")) else "walk"
	elif not is_on_floor():
		if velocity.y < -0.5 and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("fall"):
			target_anim = "fall"
		else:
			target_anim = "jump"
	elif Vector2(velocity.x, velocity.z).length() > 0.35:
		target_anim = "run" if (_sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("run")) else "walk"

	var is_melee_anim := (
		target_anim == "attack"
		or target_anim == "attack_2"
		or target_anim == "attack_3"
		or target_anim == "uppercut"
		or target_anim == "kick"
		or target_anim == "high_kick"
		or target_anim == "sweep"
	)

	if is_melee_anim and combat != null and combat.get_melee_phase() != CombatComponent.MeleePhase.IDLE:
		if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(target_anim):
			var fcount := _sprite.sprite_frames.get_frame_count(target_anim)
			if _sprite.animation != target_anim:
				_sprite.animation = target_anim
			if fcount > 0:
				var phase := combat.get_melee_phase()
				var prog := combat.get_phase_progress()
				var desired_frame := 0
				if combat.is_sprite_hitstop_frozen():
					# Always freeze hitstop on the decisive impact/extension frame (frame 1), never on windup!
					desired_frame = mini(1, fcount - 1)
				elif fcount >= 4:
					match phase:
						CombatComponent.MeleePhase.WINDUP:
							desired_frame = 0
						CombatComponent.MeleePhase.ACTIVE:
							desired_frame = 1 if prog < 0.55 else 2
						_:
							desired_frame = 2 if prog < 0.42 else (fcount - 1)
				elif fcount == 3:
					match phase:
						CombatComponent.MeleePhase.WINDUP:
							desired_frame = 0
						CombatComponent.MeleePhase.ACTIVE:
							desired_frame = 1
						_:
							desired_frame = 2
				else:
					desired_frame = clampi(int(floor(prog * float(fcount))), 0, fcount - 1)
				_sprite.frame = clampi(desired_frame, 0, fcount - 1)
			_sprite.pause()
	elif combat != null and combat.is_sprite_hitstop_frozen() and is_melee_anim:
		_sprite.pause()
	elif target_anim == "climb":
		if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("climb"):
			if _sprite.animation != "climb":
				_sprite.play("climb")
			if absf(velocity.y) < 0.15:
				_sprite.pause()
			elif not _sprite.is_playing():
				_sprite.play("climb")
	else:
		PixelArtFactory.safe_play(_sprite, target_anim)
	_sync_sprite_shader_texture()


func _get_vfx_host() -> Node:
	if get_tree() == null:
		return null
	if get_tree().current_scene != null:
		return get_tree().current_scene
	return get_parent() if get_parent() != null else get_tree().root


func _is_in_outskirts_farmland(pos: Vector3) -> bool:
	return (not GameState.in_interior) and pos.x < -34.0 and pos.y > -1.5


func _ensure_farmland_chaff_assets() -> void:
	if _chaff_mesh == null:
		_chaff_mesh = QuadMesh.new()
		_chaff_mesh.size = Vector2(0.11, 0.038)
	if _chaff_mat == null:
		_chaff_mat = StandardMaterial3D.new()
		_chaff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_chaff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_chaff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_chaff_mat.albedo_color = Color(0.98, 0.80, 0.34, 0.88)
	if _gold_dust_mat == null:
		_gold_dust_mat = VfxFactory.get_soft_smoke_material(Color(0.92, 0.74, 0.42, 0.42))


func _spawn_farmland_chaff_puff(world_pos: Vector3, dust_count: int, chaff_count: int, burst: bool = false) -> void:
	var scene_root := _get_vfx_host()
	if DisplayServer.get_name() == "headless" or scene_root == null:
		return
	_ensure_farmland_chaff_assets()

	# Warm golden roadside dust puff
	var dust := GPUParticles3D.new()
	dust.one_shot = true
	dust.amount = maxi(2, dust_count)
	dust.lifetime = 0.42 if burst else 0.34
	dust.explosiveness = 0.90
	dust.emitting = true
	var dproc := ParticleProcessMaterial.new()
	dproc.direction = Vector3(-float(_facing_dir) * 0.45, 0.65, 0.12)
	dproc.spread = 68.0
	dproc.initial_velocity_min = 0.85 if not burst else 1.5
	dproc.initial_velocity_max = 1.9 if not burst else 3.1
	dproc.gravity = Vector3(0.25, -1.6, 0.0)
	dproc.scale_min = 0.55
	dproc.scale_max = 1.15 if not burst else 1.45
	dust.process_material = dproc
	dust.draw_pass_1 = _dust_mesh
	dust.material_override = _gold_dust_mat
	scene_root.add_child(dust)
	dust.global_position = world_pos + Vector3(0.0, 0.08, 0.06)
	get_tree().create_timer(0.60, true, false, true).timeout.connect(dust.queue_free)

	# Stray flying golden wheat chaff & tiny dry leaf specks kicking up around boots
	var chaff := GPUParticles3D.new()
	chaff.one_shot = true
	chaff.amount = maxi(3, chaff_count)
	chaff.lifetime = 0.62 if burst else 0.52
	chaff.explosiveness = 0.88
	chaff.emitting = true
	var cproc := ParticleProcessMaterial.new()
	cproc.direction = Vector3(-float(_facing_dir) * 0.55, 0.95, 0.10)
	cproc.spread = 62.0
	cproc.initial_velocity_min = 1.1 if not burst else 1.9
	cproc.initial_velocity_max = 2.4 if not burst else 3.8
	cproc.gravity = Vector3(0.55, -2.4, 0.0)
	cproc.angle_min = -180.0
	cproc.angle_max = 180.0
	cproc.angular_velocity_min = -220.0
	cproc.angular_velocity_max = 220.0
	cproc.scale_min = 0.65
	cproc.scale_max = 1.35
	chaff.process_material = cproc
	chaff.draw_pass_1 = _chaff_mesh
	chaff.material_override = _chaff_mat
	scene_root.add_child(chaff)
	chaff.global_position = world_pos + Vector3(0.0, 0.12, 0.08)
	get_tree().create_timer(0.78, true, false, true).timeout.connect(chaff.queue_free)


func _spawn_dust_puff(world_pos: Vector3, count: int) -> void:
	if _is_in_outskirts_farmland(world_pos):
		_spawn_farmland_chaff_puff(world_pos, count, maxi(4, count + 1), count >= 6)
		return
	var scene_root := _get_vfx_host()
	if DisplayServer.get_name() == "headless" or scene_root == null:
		return
	var dust := GPUParticles3D.new()
	dust.one_shot = true
	dust.amount = count
	dust.lifetime = 0.28
	dust.explosiveness = 0.92
	dust.emitting = true
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(0.0, 0.5, 0.1)
	proc.spread = 80.0
	proc.initial_velocity_min = 0.8
	proc.initial_velocity_max = 1.8
	proc.gravity = Vector3(0.0, -2.0, 0.0)
	proc.angle_min = -180.0
	proc.angle_max = 180.0
	proc.scale_min = 0.5
	proc.scale_max = 1.1
	dust.process_material = proc
	dust.draw_pass_1 = _dust_mesh
	dust.material_override = _dust_mat
	scene_root.add_child(dust)
	dust.global_position = world_pos + Vector3(0.0, 0.06, 0.05)
	get_tree().create_timer(0.45, true, false, true).timeout.connect(dust.queue_free)


func _trigger_wheat_motion_burst(strength: float = 0.80) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("trigger_wheat_rustle_burst"):
		am.call("trigger_wheat_rustle_burst", strength)
	var sc := get_tree().current_scene if get_tree() != null else null
	if sc != null:
		var db := sc.get_node_or_null("DistrictBuilder")
		if db != null and db.has_method("trigger_wheat_wake_boost"):
			db.call("trigger_wheat_wake_boost", strength * 1.45)


func _spawn_dodge_spray(world_pos: Vector3, dir: int, takeoff: bool) -> void:
	if _is_in_outskirts_farmland(world_pos):
		_spawn_farmland_chaff_puff(world_pos, 10 if takeoff else 8, 14 if takeoff else 10, true)
		if world_pos.x < -38.0:
			_trigger_wheat_motion_burst(0.95 if takeoff else 0.72)
		return
	var scene_root := _get_vfx_host()
	if DisplayServer.get_name() == "headless" or scene_root == null:
		return
	var is_wet := (not GameState.in_interior) and world_pos.y >= -1.5 and world_pos.x >= -30.5
	var spray := GPUParticles3D.new()
	spray.one_shot = true
	spray.amount = 10 if takeoff else 8
	spray.lifetime = 0.34
	spray.explosiveness = 0.94
	spray.emitting = true
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(-float(dir) * 0.75 if takeoff else float(dir) * 0.45, 0.75, 0.15)
	proc.spread = 58.0
	proc.initial_velocity_min = 1.6
	proc.initial_velocity_max = 3.4
	proc.gravity = Vector3(0.0, -7.5, 0.0)
	proc.scale_min = 0.45
	proc.scale_max = 1.05
	spray.process_material = proc
	spray.draw_pass_1 = _dust_mesh
	var tint := Color(0.66, 0.84, 0.98, 0.46) if is_wet else Color(0.72, 0.76, 0.82, 0.38)
	spray.material_override = VfxFactory.get_soft_smoke_material(tint)
	scene_root.add_child(spray)
	spray.global_position = world_pos + Vector3(0.0, 0.06, 0.05)
	get_tree().create_timer(0.5, true, false, true).timeout.connect(spray.queue_free)


func _spawn_dodge_afterimage(ghost_idx: int = 0) -> void:
	var scene_root := _get_vfx_host()
	if _sprite == null or scene_root == null:
		return
	var sf := _sprite.sprite_frames
	if sf == null:
		return
	var anim := _sprite.animation
	if not sf.has_animation(anim):
		return
	var fcount := sf.get_frame_count(anim)
	if fcount <= 0:
		return
	var tex := sf.get_frame_texture(anim, clampi(_sprite.frame, 0, fcount - 1))
	if tex == null:
		return

	var ghost := Sprite3D.new()
	ghost.name = "DodgeAfterimage_%d" % ghost_idx
	ghost.add_to_group("dodge_afterimages")
	ghost.add_to_group("combat_vfx")
	ghost.texture = tex
	ghost.pixel_size = PixelArtFactory.get_player_pixel_size(_active_archetype)
	ghost.flip_h = _sprite.flip_h
	ghost.rotation_degrees = _sprite.rotation_degrees
	ghost.scale = _sprite.scale
	ghost.shaded = false
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	# Crisp translucent cyan-tinted pixel-art ghost (alpha 0.42 -> 0.0 over 0.22s, zero bloom blowout)
	ghost.modulate = Color(0.42, 0.93, 1.0, 0.42)
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("create_cyan_afterimage_material"):
		ghost.material_override = cfx.call("create_cyan_afterimage_material", tex, 0.42)
	scene_root.add_child(ghost)
	var trail_back := 0.14 + float(ghost_idx) * 0.06
	var z_back := 0.06 + float(ghost_idx) * 0.015
	ghost.global_position = _sprite.global_position - Vector3(float(_facing_dir) * trail_back, 0.0, z_back)

	if cfx != null and cfx.has_method("register_fade_ghost"):
		cfx.call("register_fade_ghost", ghost, 0.42, 0.22)
	else:
		var tw := ghost.create_tween()
		tw.tween_property(ghost, "modulate:a", 0.0, 0.22)
		tw.finished.connect(ghost.queue_free)


func is_climbing() -> bool:
	return _climbing_ladder != null


func get_climbing_ladder() -> Ladder3D:
	return _climbing_ladder


func _find_nearby_ladder() -> Ladder3D:
	if get_tree() == null:
		return null
	var best: Ladder3D = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group("ladders"):
		var lad := node as Ladder3D
		if lad == null or not is_instance_valid(lad):
			continue
		if lad.is_player_in_zone(global_position):
			var d := absf(lad.global_position.x - global_position.x)
			if d < best_d:
				best_d = d
				best = lad
	return best


func _start_climbing(ladder: Ladder3D, descending: bool = false) -> void:
	_climbing_ladder = ladder
	velocity = Vector3.ZERO
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	for body in ladder.get_pass_through_bodies():
		if body != null and is_instance_valid(body):
			add_collision_exception_with(body)
			var already := false
			for entry in _pass_through_ignored:
				if entry.get("body") == body:
					already = true
					break
			if not already:
				_pass_through_ignored.append({
					"body": body,
					"top_y": ladder.top_y,
					"ladder_x": ladder.global_position.x,
					"clear_dx": ladder.half_width_x + 0.35
				})
	if descending and global_position.y >= (ladder.top_y - 0.15):
		global_position.y = ladder.top_y - 0.18


func _stop_climbing(jump_off: bool = false, move_x: float = 0.0) -> void:
	_climbing_ladder = null
	_ladder_regrab_timer = LADDER_REGRAB_COOLDOWN
	if jump_off:
		_jump_buffer_timer = 0.0
		velocity.y = sqrt(2.0 * GRAVITY_UP * JUMP_HEIGHT) * 0.85
		velocity.x = move_x * MOVE_SPEED
		_spawn_dust_puff(global_position, 4)
		if _sprite != null:
			_sprite.scale = Vector3(0.88, 1.12, 1.0)
	_cleanup_pass_through_exceptions(false)


func _cleanup_pass_through_exceptions(force_all: bool) -> void:
	if _pass_through_ignored.is_empty():
		return
	var i := _pass_through_ignored.size() - 1
	while i >= 0:
		var entry: Dictionary = _pass_through_ignored[i]
		var body := entry.get("body") as StaticBody3D
		var top_y := float(entry.get("top_y", 0.0))
		var ladder_x := float(entry.get("ladder_x", 0.0))
		var clear_dx := float(entry.get("clear_dx", 1.3))
		if body == null or not is_instance_valid(body):
			_pass_through_ignored.remove_at(i)
		elif force_all or (
			_climbing_ladder == null
			and (
				global_position.y >= top_y + 0.01
				or global_position.y <= top_y - 2.35
				or absf(global_position.x - ladder_x) > clear_dx
			)
		):
			remove_collision_exception_with(body)
			_pass_through_ignored.remove_at(i)
		i -= 1


func _process_ladder_climb(delta: float) -> void:
	var lad := _climbing_ladder
	var move_x := Input.get_axis("move_left", "move_right")
	var climb_in := 0.0
	if Input.is_action_pressed("move_depth_in"):
		climb_in += 1.0
	if Input.is_action_pressed("move_depth_out"):
		climb_in -= 1.0

	if _jump_buffer_timer > 0.0 or Input.is_action_just_pressed("jump"):
		_stop_climbing(true, move_x)
		move_and_slide()
		_update_animation(delta)
		return

	# Allow stepping horizontally onto top platform or bottom floor when aligned near endpoints
	if absf(move_x) > 0.45:
		if global_position.y >= (lad.top_y - 0.30):
			global_position.y = lad.top_y + 0.04
			velocity = Vector3(move_x * MOVE_SPEED, 0.0, 0.0)
			_stop_climbing(false)
			move_and_slide()
			_update_animation(delta)
			return
		elif global_position.y <= (lad.bottom_y + 0.30):
			global_position.y = lad.bottom_y + 0.02
			velocity = Vector3(move_x * MOVE_SPEED, 0.0, 0.0)
			_stop_climbing(false)
			move_and_slide()
			_update_animation(delta)
			return

	# Smoothly center onto ladder rails without fighting Z bounds
	var target_x := lad.global_position.x
	var target_z := clampf(lad.climb_z, Z_MIN, Z_MAX)
	global_position.x = lerpf(global_position.x, target_x, 1.0 - exp(-12.0 * delta))
	global_position.z = lerpf(global_position.z, target_z, 1.0 - exp(-12.0 * delta))

	velocity = Vector3(0.0, climb_in * CLIMB_SPEED, 0.0)
	move_and_slide()
	global_position.z = clampf(global_position.z, Z_MIN, Z_MAX)

	# Auto step-off at top onto upper platform
	if global_position.y >= (lad.top_y + 0.03) and climb_in >= 0.0:
		global_position.y = lad.top_y + 0.04
		velocity = Vector3.ZERO
		_stop_climbing(false)
	# Auto step-off at bottom onto ground/tunnel floor
	elif global_position.y <= (lad.bottom_y + 0.02) and climb_in < 0.0:
		global_position.y = lad.bottom_y + 0.02
		velocity = Vector3.ZERO
		_stop_climbing(false)

	_was_on_floor = is_on_floor()
	GameState.update_player_district(global_position)
	_update_companion_drone(delta)
	_update_contact_shadow()
	_prompt_scan_timer -= delta
	if _prompt_scan_timer <= 0.0:
		_prompt_scan_timer = PROMPT_SCAN_INTERVAL_SEC
		_scan_nearby_prompts()
	_update_animation(delta)


func get_facing_dir() -> int:
	return _facing_dir


func set_facing_dir(dir: int) -> void:
	if dir != 0:
		_facing_dir = 1 if dir > 0 else -1


func _notify_tutorial_action(action_tag: String) -> void:
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null and tm.has_method("notify_action_performed"):
		tm.call("notify_action_performed", action_tag)


func _update_run_cycle_footsteps() -> void:
	if not is_on_floor() or _climbing_ladder != null or (combat != null and combat.is_dodging()):
		_last_footstep_frame = -1
		return
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if horiz_speed <= FOOTSTEP_MIN_SPEED:
		_last_footstep_frame = -1
		return
	if _footstep_cooldown > 0.0:
		return
	# Physical stride cadence (~2.6..3.0 steps/sec when running, strictly >= 0.33s cooldown)
	var stride_interval := clampf(2.15 / horiz_speed, FOOTSTEP_MIN_COOLDOWN, 0.44)
	_footstep_cooldown = stride_interval
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_footstep"):
		am.call("play_footstep", global_position, "", FOOTSTEP_RUN_DB)
	if _is_in_outskirts_farmland(global_position):
		var fast_run := horiz_speed > 5.0
		_spawn_farmland_chaff_puff(global_position, 4 if fast_run else 3, 8 if fast_run else 5, fast_run)
		if global_position.x < -38.0 and am != null and am.has_method("notify_wheat_footstep_brush"):
			am.call("notify_wheat_footstep_brush", horiz_speed)


func _on_player_died() -> void:
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("on_player_died_or_respawned"):
		cfx.call("on_player_died_or_respawned")
	if _active_swing_anchor != null:
		_cancel_swing_clean()
	_mantle_timer = 0.0
	if _climbing_ladder != null:
		_stop_climbing(false)
	_cleanup_pass_through_exceptions(true)
	GameState.push_notification(_respawn_notification_text)
	health.is_dead = false
	GameState.set_hp(GameState.max_hp)
	global_position = _spawn_pos
	velocity = Vector3.ZERO
	_airborne_peak_y = _spawn_pos.y
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("on_player_respawned"):
		am.call("on_player_respawned")
	player_respawned.emit()


# ==============================================================================
# SPIDER-MAN-STYLE PENDULUM GRAPPLE-SWING, BOOM-LIP MANTLE & HERO LANDING
# ==============================================================================

func is_swinging() -> bool:
	return _active_swing_anchor != null and is_instance_valid(_active_swing_anchor)


func get_locked_swing_anchor() -> Node3D:
	if _locked_swing_anchor != null and is_instance_valid(_locked_swing_anchor):
		return _locked_swing_anchor
	return null


func get_active_swing_anchor() -> Node3D:
	if _active_swing_anchor != null and is_instance_valid(_active_swing_anchor):
		return _active_swing_anchor
	return null


func is_grapple_cable_visible() -> bool:
	return _grapple_cable_root != null and is_instance_valid(_grapple_cable_root) and _grapple_cable_root.visible


func get_swing_rope_length() -> float:
	return _swing_rope_len


func _setup_grapple_visuals() -> void:
	_grapple_cable_root = Node3D.new()
	_grapple_cable_root.name = "GrappleTetherCable"
	_grapple_cable_root.top_level = true
	_grapple_cable_root.visible = false
	add_child(_grapple_cable_root)

	# Braided metallic steel cable core
	var outer_cyl := CylinderMesh.new()
	outer_cyl.top_radius = 0.022
	outer_cyl.bottom_radius = 0.025
	outer_cyl.height = 1.0
	outer_cyl.radial_segments = 8
	var steel_mat := StandardMaterial3D.new()
	steel_mat.albedo_color = Color("#283440")
	steel_mat.metallic = 0.88
	steel_mat.roughness = 0.28
	_grapple_outer_mesh = MeshInstance3D.new()
	_grapple_outer_mesh.name = "SteelBraidedCable"
	_grapple_outer_mesh.mesh = outer_cyl
	_grapple_outer_mesh.material_override = steel_mat
	_grapple_outer_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grapple_cable_root.add_child(_grapple_outer_mesh)

	# Translucent luminous cyan-amber energy sheath wrapping the braided steel cable so it reads crisply against both sky and dark hulls
	var core_cyl := CylinderMesh.new()
	core_cyl.top_radius = 0.038
	core_cyl.bottom_radius = 0.038
	core_cyl.height = 1.0
	core_cyl.radial_segments = 8
	_grapple_core_mat = StandardMaterial3D.new()
	_grapple_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_grapple_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_grapple_core_mat.albedo_color = Color(0.42, 0.95, 1.0, 0.56)
	_grapple_core_mat.emission_enabled = true
	_grapple_core_mat.emission = Color("#54eeff")
	_grapple_core_mat.emission_energy_multiplier = 2.0
	_grapple_core_mesh = MeshInstance3D.new()
	_grapple_core_mesh.name = "CableEnergyCore"
	_grapple_core_mesh.mesh = core_cyl
	_grapple_core_mesh.material_override = _grapple_core_mat
	_grapple_core_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grapple_cable_root.add_child(_grapple_core_mesh)

	# Glowing magnetic clamp collar at anchor hook & gauntlet emitter at hand
	var collar_mesh := SphereMesh.new()
	collar_mesh.radius = 0.14
	collar_mesh.height = 0.28
	var amber_mat := StandardMaterial3D.new()
	amber_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amber_mat.albedo_color = Color("#ffe086")
	amber_mat.emission_enabled = true
	amber_mat.emission = Color("#ffbe48")
	amber_mat.emission_energy_multiplier = 2.2
	_grapple_hook_collar = MeshInstance3D.new()
	_grapple_hook_collar.name = "AnchorClampGlow"
	_grapple_hook_collar.mesh = collar_mesh
	_grapple_hook_collar.material_override = amber_mat
	_grapple_hook_collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grapple_cable_root.add_child(_grapple_hook_collar)

	var hand_mesh := SphereMesh.new()
	hand_mesh.radius = 0.095
	hand_mesh.height = 0.19
	_grapple_hand_glow = MeshInstance3D.new()
	_grapple_hand_glow.name = "GauntletEmitterGlow"
	_grapple_hand_glow.mesh = hand_mesh
	_grapple_hand_glow.material_override = _grapple_core_mat
	_grapple_hand_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grapple_cable_root.add_child(_grapple_hand_glow)


func _set_locked_swing_anchor(anchor: Node3D) -> void:
	if _locked_swing_anchor == anchor:
		return
	_locked_swing_anchor = anchor
	grapple_target_changed.emit(_locked_swing_anchor, is_swinging())


func _has_nearby_parry_threat() -> bool:
	if get_tree() == null:
		return false
	for en_node in get_tree().get_nodes_in_group("enemies"):
		var en := en_node as Node3D
		if en == null or not is_instance_valid(en):
			continue
		if en.has_method("is_alive") and not bool(en.call("is_alive")):
			continue
		if en.has_method("is_in_parry_window") and bool(en.call("is_in_parry_window")):
			var d := en.global_position - global_position
			if absf(d.x) <= 4.6 and absf(d.y) <= 2.2:
				return true
	return false


func _has_close_shoot_threat() -> bool:
	if get_tree() == null or GameState.sidearm_energy < 100.0:
		return false
	for en_node in get_tree().get_nodes_in_group("enemies"):
		var en := en_node as Node3D
		if en == null or not is_instance_valid(en):
			continue
		if en.has_method("is_alive") and not bool(en.call("is_alive")):
			continue
		var d := en.global_position - global_position
		if absf(d.y) <= 1.9 and (d.x * float(_facing_dir)) >= -0.4 and absf(d.x) <= 4.5:
			return true
	return false


func _can_start_grapple_from_action(event: InputEvent) -> bool:
	if _locked_swing_anchor == null or not is_instance_valid(_locked_swing_anchor):
		return false
	if _climbing_ladder != null or _mantle_timer > 0.0:
		return false
	if is_on_floor():
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
			if _has_nearby_parry_threat():
				return false
		elif event is InputEventKey:
			if _has_close_shoot_threat():
				return false
	return true


func _scan_grapple_anchor() -> void:
	if get_tree() == null:
		_set_locked_swing_anchor(null)
		return
	var anchors := get_tree().get_nodes_in_group("crane_swing_anchor")
	if anchors.is_empty():
		_set_locked_swing_anchor(null)
		return

	var chest := global_position + Vector3(0.0, GRAPPLE_CHEST_Y, 0.0)
	var move_x := Input.get_axis("move_left", "move_right")
	var intent_dir := float(_facing_dir)
	if absf(move_x) > 0.15:
		intent_dir = 1.0 if move_x > 0.0 else -1.0
	elif absf(velocity.x) > 1.2:
		intent_dir = 1.0 if velocity.x > 0.0 else -1.0

	var space := get_world_3d().direct_space_state if get_world_3d() != null else null
	var best: Node3D = null
	var best_score := INF

	for node in anchors:
		var a := node as Node3D
		if a == null or not is_instance_valid(a):
			continue
		if a == _last_swing_anchor and _grapple_same_anchor_cd > 0.0:
			continue
		var apos := a.global_position
		var to_a := Vector2(apos.x - chest.x, apos.y - chest.y)
		var dist := to_a.length()
		if dist < GRAPPLE_MIN_RANGE or dist > GRAPPLE_MAX_RANGE:
			continue
		# Must be overhead (slightly more forgiving when airborne)
		var min_dy := 1.0 if is_on_floor() else -0.4
		if (apos.y - global_position.y) < min_dy:
			continue
		var dx_signed := to_a.x * intent_dir
		# Prevent accidental latching to far behind-player anchors unless moving that way
		if dx_signed < -3.6:
			continue
		# Line-of-sight check (allow thin deck lip grazes near start/end)
		if space != null:
			var q := PhysicsRayQueryParameters3D.create(chest, apos, 1)
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				var hp: Vector3 = hit["position"]
				if hp.distance_to(apos) > 1.35 and hp.distance_to(chest) > 1.10:
					continue

		var score := dist
		if dx_signed >= 0.4 and dx_signed <= 16.5:
			score -= 5.8
		elif dx_signed < -0.5:
			score += 4.5
		if to_a.y >= 2.2 and to_a.y <= 11.5:
			score -= 2.2
		if score < best_score:
			best_score = score
			best = a

	_set_locked_swing_anchor(best)


func _start_swing(anchor: Node3D, trigger_mode: String) -> void:
	if anchor == null or not is_instance_valid(anchor):
		return
	if _climbing_ladder != null:
		_stop_climbing(false)
	if combat != null:
		combat.cancel_melee_for_defense("grapple")

	_active_swing_anchor = anchor
	_swing_anchor_pos = anchor.global_position
	_swing_trigger_mode = trigger_mode
	_swing_time = 0.0
	_swing_hold_time = 0.0
	_swing_toggle_latched = false
	_swing_whoosh_played = false
	_swing_air_momentum_timer = 0.0
	_hero_land_timer = 0.0
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0

	# Lift smoothly off deck if latching directly from standing on a crane boom edge
	if is_on_floor():
		global_position.y += 0.28

	var chest := global_position + Vector3(0.0, GRAPPLE_CHEST_Y, 0.0)
	var r_vec := Vector2(chest.x - _swing_anchor_pos.x, chest.y - _swing_anchor_pos.y)
	if r_vec.length() < 0.2:
		r_vec = Vector2(-1.0, -3.5)
	_swing_rope_len = clampf(r_vec.length(), GRAPPLE_MIN_ROPE_LEN, GRAPPLE_MAX_ROPE_LEN)

	var r_hat := r_vec.normalized()
	var t_hat := Vector2(-r_hat.y, r_hat.x)
	var v2 := Vector2(velocity.x, velocity.y)
	var proj := v2.dot(t_hat)
	var natural_dir := 1.0 if r_vec.x <= 0.0 else -1.0
	var move_x := Input.get_axis("move_left", "move_right")
	if absf(move_x) > 0.15:
		natural_dir = 1.0 if move_x > 0.0 else -1.0
	elif absf(velocity.x) > 1.5:
		natural_dir = 1.0 if velocity.x > 0.0 else -1.0

	# Conserve sprint/jump speed seamlessly into tangential swing velocity + crisp initial zip!
	var incoming_spd := v2.length()
	var conserved := natural_dir * maxf(incoming_spd * 0.90, 7.2)
	if absf(proj) > absf(conserved) and (proj * natural_dir > 0.0):
		_swing_tangential_vel = proj
	else:
		_swing_tangential_vel = lerpf(proj, conserved, 0.72)
	_swing_tangential_vel = clampf(_swing_tangential_vel, -GRAPPLE_MAX_TANGENTIAL_SPEED, GRAPPLE_MAX_TANGENTIAL_SPEED)
	_facing_dir = 1 if natural_dir >= 0.0 else -1

	_update_grapple_cable_visual()
	if _grapple_cable_root != null:
		_grapple_cable_root.visible = true
	_spawn_grapple_latch_flash(_swing_anchor_pos)
	_spawn_grapple_latch_flash(_get_grapple_hand_world_pos(), 0.55)
	if _sprite != null:
		_sprite.scale = Vector3(0.90, 1.14, 1.0)

	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_grapple_latch"):
		am.call("play_grapple_latch", -4.2)
	grapple_target_changed.emit(_active_swing_anchor, true)


func _process_swing(delta: float) -> void:
	_swing_time += delta
	_swing_anchor_pos = _active_swing_anchor.global_position
	var move_x := Input.get_axis("move_left", "move_right")
	var reel_in := Input.get_axis("move_depth_out", "move_depth_in")

	# Release logic supporting BOTH press-and-hold AND quick-tap toggle + mid-air Space hold!
	if _swing_trigger_mode == "space_hold":
		if _swing_time >= 0.08 and not Input.is_action_pressed("jump"):
			_space_grapple_lockout = 0.18
			_release_swing(true)
			return
	elif _swing_trigger_mode == "grapple_action":
		if Input.is_action_pressed("grapple_swing"):
			_swing_hold_time += delta
		elif not _swing_toggle_latched:
			if _swing_hold_time >= 0.16:
				_release_swing(true)
				return
			else:
				_swing_toggle_latched = true

	var chest := global_position + Vector3(0.0, GRAPPLE_CHEST_Y, 0.0)
	var r_vec := Vector2(chest.x - _swing_anchor_pos.x, chest.y - _swing_anchor_pos.y)
	var cur_dist := r_vec.length()
	if cur_dist < 0.25:
		r_vec = Vector2(0.0, -GRAPPLE_MIN_ROPE_LEN)
		cur_dist = GRAPPLE_MIN_ROPE_LEN

	# Manual W/S reel control OR gentle smart auto-reel so Vex clears the next crane boom effortlessly!
	if absf(reel_in) > 0.12:
		_swing_rope_len = clampf(_swing_rope_len - reel_in * GRAPPLE_REEL_SPEED * delta, GRAPPLE_MIN_ROPE_LEN, GRAPPLE_MAX_ROPE_LEN)
	else:
		var target_auto_len := 7.0
		if _swing_rope_len > target_auto_len:
			var reel_rate := GRAPPLE_AUTO_REEL_SPEED * (1.35 if global_position.y < (_swing_anchor_pos.y - 6.5) else 1.0)
			_swing_rope_len = maxf(target_auto_len, _swing_rope_len - reel_rate * delta)

	var r_hat := r_vec / cur_dist
	var t_hat := Vector2(-r_hat.y, r_hat.x)

	# True pendulum gravity + responsive A/D swing pumping
	var a_grav := Vector2(0.0, -GRAPPLE_GRAVITY).dot(t_hat)
	var a_pump := move_x * GRAPPLE_PUMP_ACCEL * (0.48 + 0.52 * absf(t_hat.x))
	_swing_tangential_vel += (a_grav + a_pump) * delta
	_swing_tangential_vel *= exp(-0.16 * delta)

	# Softly cap swing height near horizontal (~74 deg) so Vex never loops awkwardly over the jib bar
	if r_hat.y > -0.28:
		if (r_hat.x > 0.0 and _swing_tangential_vel > 0.0) or (r_hat.x < 0.0 and _swing_tangential_vel < 0.0):
			_swing_tangential_vel *= exp(-8.5 * delta)

	_swing_tangential_vel = clampf(_swing_tangential_vel, -GRAPPLE_MAX_TANGENTIAL_SPEED, GRAPPLE_MAX_TANGENTIAL_SPEED)

	var v_tan := t_hat * _swing_tangential_vel
	var r_err := cur_dist - _swing_rope_len
	var v_rad := -r_hat * clampf(r_err * 18.0, -16.0, 16.0)
	var vel_2d := v_tan + v_rad

	# Gently align Z to the crane boom centerline (-0.58) so Vex lands squarely on every boom!
	var target_z := clampf(-0.58, Z_MIN, Z_MAX)
	var vel_z := clampf((target_z - global_position.z) * 7.2, -4.5, 4.5)
	velocity = Vector3(vel_2d.x, vel_2d.y, vel_z)

	move_and_slide()
	global_position.z = clampf(global_position.z, Z_MIN, Z_MAX)

	# Update tangential velocity gently from actual motion if a solid wall blocked the arc
	if is_on_wall():
		var post_tan := Vector2(velocity.x, velocity.y).dot(t_hat)
		_swing_tangential_vel = lerpf(_swing_tangential_vel, post_tan, 0.55)

	# Trigger airy wind-whoosh SFX near high-speed bottom of swing arc
	if not _swing_whoosh_played and absf(_swing_tangential_vel) >= 10.2 and absf(r_hat.x) < 0.35:
		_swing_whoosh_played = true
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_swing_whoosh"):
			am.call("play_swing_whoosh", clampf(absf(_swing_tangential_vel) / 14.0, 0.7, 1.5), -9.5)

	# Smoothly face swing direction & compute dynamic Spider-Man sprite lean angle
	if absf(velocity.x) > 0.85:
		_facing_dir = 1 if velocity.x > 0.0 else -1
	var rope_angle_deg := rad_to_deg(atan2(r_hat.x, -r_hat.y))
	_swing_tilt_deg = clampf(rope_angle_deg * 0.45 - clampf(_swing_tangential_vel * 0.85, -16.0, 16.0), -34.0, 34.0)

	_airborne_time += delta
	_airborne_peak_y = maxf(_airborne_peak_y, global_position.y)
	_was_on_floor = false
	_update_grapple_cable_visual()
	GameState.update_player_district(global_position)
	_update_companion_drone(delta)
	_update_contact_shadow()
	_prompt_scan_timer -= delta
	if _prompt_scan_timer <= 0.0:
		_prompt_scan_timer = PROMPT_SCAN_INTERVAL_SEC
		_scan_nearby_prompts()
	_update_animation(delta)


func _release_swing(with_boost: bool = true) -> void:
	if _active_swing_anchor == null:
		return
	var released_anchor := _active_swing_anchor
	var launch_speed := Vector2(velocity.x, velocity.y).length()
	var move_x := Input.get_axis("move_left", "move_right")
	var launch_dir := float(_facing_dir)
	if absf(move_x) > 0.15:
		launch_dir = 1.0 if move_x > 0.0 else -1.0
	elif absf(velocity.x) > 0.85:
		launch_dir = 1.0 if velocity.x > 0.0 else -1.0

	_active_swing_anchor = null
	_last_swing_anchor = released_anchor
	_grapple_same_anchor_cd = GRAPPLE_RELATCH_COOLDOWN
	_swing_trigger_mode = ""
	_swing_toggle_latched = false
	_swing_tilt_deg = 0.0
	if _grapple_cable_root != null:
		_grapple_cable_root.visible = false

	if with_boost:
		var boosted_vx := velocity.x
		if (velocity.x * launch_dir) >= -1.0:
			var base_spd := maxf(absf(velocity.x), 8.2)
			boosted_vx = launch_dir * clampf(base_spd + GRAPPLE_RELEASE_BOOST_X, 9.2, 15.6)
		var boosted_vy := clampf(maxf(velocity.y + GRAPPLE_RELEASE_BOOST_Y, GRAPPLE_RELEASE_MIN_VY), 6.2, 13.8)
		velocity = Vector3(boosted_vx, boosted_vy, 0.0)
		_facing_dir = 1 if launch_dir >= 0.0 else -1
		_swing_air_momentum_timer = 0.90
		_airborne_peak_y = global_position.y
		if _sprite != null:
			_sprite.scale = Vector3(0.88, 1.15, 1.0)
		_spawn_wind_streaks(global_position + Vector3(0.0, 1.0, 0.0), velocity)
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_swing_whoosh"):
			am.call("play_swing_whoosh", clampf(launch_speed / 12.0, 0.85, 1.5), -7.5)

	_scan_grapple_anchor()
	grapple_target_changed.emit(_locked_swing_anchor, false)


func _cancel_swing_clean() -> void:
	_active_swing_anchor = null
	_swing_trigger_mode = ""
	_swing_toggle_latched = false
	_swing_tilt_deg = 0.0
	if _grapple_cable_root != null:
		_grapple_cable_root.visible = false
	grapple_target_changed.emit(_locked_swing_anchor, false)


func _get_grapple_hand_world_pos() -> Vector3:
	return global_position + Vector3(float(_facing_dir) * 0.24, 1.32, 0.08)


func _update_grapple_cable_visual() -> void:
	if _grapple_cable_root == null or _active_swing_anchor == null or not is_instance_valid(_active_swing_anchor):
		return
	var start_pos := _get_grapple_hand_world_pos()
	var end_pos := _active_swing_anchor.global_position
	var diff := end_pos - start_pos
	var dist := diff.length()
	if dist < 0.05:
		return
	var up := diff / dist
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.92 else Vector3.RIGHT
	var x_ax := ref.cross(up).normalized()
	var z_ax := up.cross(x_ax).normalized()
	_grapple_cable_root.global_position = (start_pos + end_pos) * 0.5
	_grapple_cable_root.global_basis = Basis(x_ax, up, z_ax)
	if _grapple_outer_mesh != null:
		_grapple_outer_mesh.scale = Vector3(1.0, dist, 1.0)
	if _grapple_core_mesh != null:
		_grapple_core_mesh.scale = Vector3(1.0, dist, 1.0)
	if _grapple_hook_collar != null:
		_grapple_hook_collar.position = Vector3(0.0, dist * 0.5, 0.0)
	if _grapple_hand_glow != null:
		_grapple_hand_glow.position = Vector3(0.0, -dist * 0.5, 0.0)
	if _grapple_core_mat != null:
		var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.016)
		_grapple_core_mat.emission = Color("#48ecff").lerp(Color("#ffc854"), pulse * 0.42)


func _spawn_grapple_latch_flash(world_pos: Vector3, scale_mult: float = 1.0) -> void:
	var scene_root := _get_vfx_host()
	if DisplayServer.get_name() == "headless" or scene_root == null:
		return
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("spawn_impact_sparks"):
		cfx.call("spawn_impact_sparks", world_pos, Vector3(0.0, -0.4, 0.2), Color("#7cf4ff"), int(round(12.0 * scale_mult)), 0.85 * scale_mult)
	var flash := OmniLight3D.new()
	flash.light_color = Color("#82f4ff")
	flash.light_energy = 2.4 * scale_mult
	flash.omni_range = 3.8 * scale_mult
	flash.light_volumetric_fog_energy = 0.0
	flash.shadow_enabled = false
	scene_root.add_child(flash)
	flash.global_position = world_pos
	var tw := flash.create_tween()
	tw.tween_property(flash, "light_energy", 0.0, 0.14)
	tw.finished.connect(flash.queue_free)


func _spawn_wind_streaks(world_pos: Vector3, vel: Vector3) -> void:
	var scene_root := _get_vfx_host()
	if DisplayServer.get_name() == "headless" or scene_root == null:
		return
	if _wind_streak_mesh == null:
		_wind_streak_mesh = QuadMesh.new()
		_wind_streak_mesh.size = Vector2(0.55, 0.045)
	if _wind_streak_mat == null:
		_wind_streak_mat = StandardMaterial3D.new()
		_wind_streak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_wind_streak_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_wind_streak_mat.albedo_color = Color(0.76, 0.94, 1.0, 0.44)
		_wind_streak_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var streaks := GPUParticles3D.new()
	streaks.one_shot = true
	streaks.amount = 10
	streaks.lifetime = 0.28
	streaks.explosiveness = 0.85
	streaks.emitting = true
	var proc := ParticleProcessMaterial.new()
	var back_dir := -vel.normalized() if vel.length() > 0.5 else Vector3(-float(_facing_dir), -0.2, 0.0)
	proc.direction = back_dir
	proc.spread = 22.0
	proc.initial_velocity_min = 3.5
	proc.initial_velocity_max = 7.2
	proc.gravity = Vector3.ZERO
	proc.scale_min = 0.65
	proc.scale_max = 1.25
	streaks.process_material = proc
	streaks.draw_pass_1 = _wind_streak_mesh
	streaks.material_override = _wind_streak_mat
	scene_root.add_child(streaks)
	streaks.global_position = world_pos
	get_tree().create_timer(0.45, true, false, true).timeout.connect(streaks.queue_free)


func _try_start_boom_lip_mantle(move_x: float) -> bool:
	if global_position.y < 1.8 or velocity.y > 4.2 or get_world_3d() == null:
		return false
	var dir := 0.0
	if absf(velocity.x) > 0.9:
		dir = 1.0 if velocity.x > 0.0 else -1.0
	elif absf(move_x) > 0.2:
		dir = 1.0 if move_x > 0.0 else -1.0
	if dir == 0.0:
		return false

	var space := get_world_3d().direct_space_state
	if space == null:
		return false

	var z_probes := [clampf(global_position.z, -1.20, 0.05), -0.58]
	for probe_dist: float in [0.52, 0.92]:
		var probe_x := global_position.x + dir * probe_dist
		for pz: float in z_probes:
			var ray_start := Vector3(probe_x, global_position.y + BOOM_MANTLE_GRACE_Y + 0.08, pz)
			var ray_end := Vector3(probe_x, global_position.y + 0.04, pz)
			var q := PhysicsRayQueryParameters3D.create(ray_start, ray_end, 1)
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				continue
			var nrm: Vector3 = hit["normal"]
			if nrm.y < 0.85:
				continue
			var col_node := hit.get("collider") as Node
			var is_crane_deck := col_node != null and col_node.is_in_group("d07_crane_deck_slabs")
			if not is_crane_deck:
				continue
			var hit_pos: Vector3 = hit["position"]
			var dy := hit_pos.y - global_position.y
			if dy < 0.06 or dy > BOOM_MANTLE_GRACE_Y:
				continue
			# Verify clear headroom on top of boom deck
			var head_q := PhysicsRayQueryParameters3D.create(
				Vector3(hit_pos.x, hit_pos.y + 0.16, pz),
				Vector3(hit_pos.x, hit_pos.y + 1.65, pz),
				1
			)
			if not space.intersect_ray(head_q).is_empty():
				continue
			_mantle_start_pos = global_position
			_mantle_end_pos = Vector3(hit_pos.x + dir * 0.26, hit_pos.y + 0.04, clampf(pz, Z_MIN, Z_MAX))
			_mantle_exit_vx = dir * maxf(MOVE_SPEED * 0.90, clampf(absf(velocity.x) * 0.72, 4.8, 8.2))
			_mantle_duration = 0.14
			_mantle_timer = _mantle_duration
			_facing_dir = 1 if dir > 0.0 else -1
			velocity = Vector3.ZERO
			_spawn_dust_puff(_mantle_end_pos, 5)
			var am := get_node_or_null("/root/AudioManager")
			if am != null and am.has_method("play_footstep"):
				am.call("play_footstep", _mantle_end_pos, "", FOOTSTEP_LAND_DB)
			return true
	return false


func _process_boom_mantle(delta: float) -> void:
	_mantle_timer = maxf(0.0, _mantle_timer - delta)
	var t := 1.0 - (_mantle_timer / maxf(0.02, _mantle_duration))
	var ease_t := 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 2.2)
	var pos := _mantle_start_pos.lerp(_mantle_end_pos, ease_t)
	pos.y += sin(clampf(t, 0.0, 1.0) * PI) * 0.22
	global_position = pos
	velocity = Vector3.ZERO
	if _mantle_timer <= 0.0:
		global_position = _mantle_end_pos
		velocity = Vector3(_mantle_exit_vx, 0.0, 0.0)
		_airborne_time = 0.0
		_airborne_peak_y = global_position.y
		_was_on_floor = true
		if _sprite != null:
			_sprite.scale = Vector3(1.10, 0.90, 1.0)
	GameState.update_player_district(global_position)
	_update_companion_drone(delta)
	_update_contact_shadow()
	_prompt_scan_timer -= delta
	if _prompt_scan_timer <= 0.0:
		_prompt_scan_timer = PROMPT_SCAN_INTERVAL_SEC
		_scan_nearby_prompts()
	_update_animation(delta)


func _trigger_hero_landing_roll(fall_drop: float) -> void:
	# Dramatic zero-damage superhero landing roll & expanding dust burst after dropping off 6-7 story cranes!
	_hero_land_timer = 0.28
	_hero_land_dir = _facing_dir if absf(velocity.x) < 0.6 else (1 if velocity.x > 0.0 else -1)
	velocity.x = float(_hero_land_dir) * maxf(absf(velocity.x) * 0.55, 3.6)
	_spawn_dust_puff(global_position, 14)
	_spawn_dodge_spray(global_position, _hero_land_dir, false)
	if _sprite != null:
		_sprite.scale = Vector3(1.24, 0.74, 1.0)
	if camera_rig != null and camera_rig.has_method("add_shake"):
		var shake_amt := clampf(0.14 + (fall_drop - HERO_LANDING_MIN_DROP_Y) * 0.012, 0.16, 0.28)
		camera_rig.call("add_shake", shake_amt, Vector2(0.0, -1.0))
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		if am.has_method("play_sfx"):
			am.call("play_sfx", "land_thud", -4.5, 0.06, 0.90)
			am.call("play_sfx", "dive_dodge", -8.0, 0.06, 0.88)
		if am.has_method("play_footstep"):
			am.call("play_footstep", global_position, "", FOOTSTEP_LAND_DB)
