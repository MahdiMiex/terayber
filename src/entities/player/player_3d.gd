class_name Player3D
extends CharacterBody3D

## Grounded 2.5D Cyberpunk Protagonist using AnimatedSprite3D + SpriteFrames (32px/m),
## footstep dust puffs, dodge afterimages, squash/stretch landing, crate pushing, and tactical combat.

signal nearby_prompts_changed(interact_prompt: String, hack_prompt: String)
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
var _last_footstep_frame: int = -1

var _sprite: AnimatedSprite3D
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
	_sprite.position = Vector3(0.0, spr_h * px_sz * 0.5, 0.0)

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
		_sprite.position = Vector3(0.0, spr_h * px_sz * 0.5, 0.0)
		if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(cur_anim):
			_sprite.play(cur_anim)
		else:
			_sprite.play("idle")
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
	if _climbing_ladder != null:
		_stop_climbing(false)
	global_position = pos
	velocity = Vector3.ZERO
	_cleanup_pass_through_exceptions(true)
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


func set_spawn_position(pos: Vector3) -> void:
	_spawn_pos = pos
	global_position = pos
	if _companion_kairo != null and is_instance_valid(_companion_kairo) and GameState.companion_kairo_following:
		_companion_kairo.warp_near_player(false)


func _unhandled_input(event: InputEvent) -> void:
	if GameState.is_ui_open():
		return

	if event.is_action_pressed("jump"):
		_jump_buffer_timer = JUMP_BUFFER
	elif event.is_action_pressed("attack"):
		combat.try_attack(_facing_dir)
	elif event.is_action_pressed("parry"):
		combat.try_parry(_facing_dir)
		_notify_tutorial_action("parry")
	elif event.is_action_pressed("dodge"):
		var mx := int(signf(Input.get_axis("move_left", "move_right")))
		if combat.try_dodge(mx if mx != 0 else _facing_dir):
			_notify_tutorial_action("dodge")
			_dodge_ghosts_spawned = 0
			_was_dodging = true
			if is_on_floor():
				velocity.y = 2.05
			_spawn_dodge_spray(global_position, combat.get_dodge_dir(), true)
	elif event.is_action_pressed("shoot"):
		combat.try_shoot(_facing_dir)
	elif event.is_action_pressed("companion_assist"):
		if GameState.companion_kairo_following:
			var ally := get_companion()
			if ally != null:
				ally.try_trigger_assist()
	elif event.is_action_pressed("interact"):
		if _climbing_ladder == null and _nearby_ladder != null and _nearby_ladder.is_shaft and global_position.y >= (_nearby_ladder.top_y - 0.55) and _nearby_ladder.can_climb_down(global_position):
			_start_climbing(_nearby_ladder, true)
			_notify_tutorial_action("interact")
		elif _nearest_interactable != null and is_instance_valid(_nearest_interactable):
			if _nearest_interactable.has_method("interact"):
				_nearest_interactable.call("interact", self)
				_notify_tutorial_action("interact")
	elif event.is_action_pressed("hack"):
		if _nearest_hackable != null and is_instance_valid(_nearest_hackable):
			if _nearest_hackable.has_method("try_hack"):
				_nearest_hackable.call("try_hack", self)
				_notify_tutorial_action("hack")


func _physics_process(delta: float) -> void:
	if _hurt_timer > 0.0:
		_hurt_timer = maxf(0.0, _hurt_timer - delta)
	if _ladder_regrab_timer > 0.0:
		_ladder_regrab_timer = maxf(0.0, _ladder_regrab_timer - delta)

	_cleanup_pass_through_exceptions(false)
	_nearby_ladder = _find_nearby_ladder()
	_tick_pending_kairo_session_prompt(delta)

	if GameState.is_ui_open():
		velocity.x = move_toward(velocity.x, 0.0, GROUND_DECEL * delta)
		velocity.z = move_toward(velocity.z, 0.0, GROUND_DECEL * delta)
		if _climbing_ladder == null and not is_on_floor():
			velocity.y = maxf(velocity.y - GRAVITY_DOWN * delta, -MAX_FALL_SPEED)
		elif _climbing_ladder != null:
			velocity.y = 0.0
		move_and_slide()
		_update_animation(delta)
		return

	if _climbing_ladder != null:
		if not is_instance_valid(_climbing_ladder) or not _climbing_ladder.is_player_in_zone(global_position):
			_stop_climbing(false)
		else:
			_process_ladder_climb(delta)
			return

	if is_on_floor():
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = JUMP_BUFFER
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	var move_x := Input.get_axis("move_left", "move_right")
	var move_z := Input.get_axis("move_depth_in", "move_depth_out")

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
		else:
			var moving_now := absf(move_x) > 0.05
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
				velocity.x = move_toward(velocity.x, move_x * speed, accel * delta)
			else:
				var decel := GROUND_DECEL if is_on_floor() else AIR_DECEL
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

	if Input.is_action_just_released("jump") and velocity.y > 0.0:
		velocity.y *= 0.45

	if not is_on_floor():
		var g := GRAVITY_UP if velocity.y > 0.0 else GRAVITY_DOWN
		velocity.y = maxf(velocity.y - g * delta, -MAX_FALL_SPEED)

	move_and_slide()
	global_position.z = clampf(global_position.z, Z_MIN, Z_MAX)

	# Landing dust & squash feedback (only trigger landing step after genuine airtime, never on terrain micro-seams)
	if is_on_floor():
		if not _was_on_floor:
			_spawn_dust_puff(global_position, 6)
			if _sprite != null:
				_sprite.scale = Vector3(1.12, 0.88, 1.0)
			if _airborne_time >= LANDING_MIN_AIRBORNE_SEC and _footstep_cooldown <= 0.0:
				_footstep_cooldown = FOOTSTEP_MIN_COOLDOWN
				var am_land := get_node_or_null("/root/AudioManager")
				if am_land != null and am_land.has_method("play_footstep"):
					am_land.call("play_footstep", global_position, "", FOOTSTEP_LAND_DB)
				if _is_in_outskirts_farmland(global_position) and global_position.x < -38.0:
					_trigger_wheat_motion_burst(0.85)
		_airborne_time = 0.0
	else:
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


func _update_animation(delta: float) -> void:
	if _sprite == null:
		return

	_sprite.flip_h = _facing_dir < 0
	if combat == null or not combat.is_dodging():
		_sprite.scale = _sprite.scale.lerp(Vector3.ONE, 1.0 - exp(-14.0 * delta))
		var target_tilt := (-10.0 * float(_facing_dir)) if (combat != null and (combat.is_lunging() or combat.is_attacking())) else 0.0
		_sprite.rotation_degrees.z = lerpf(_sprite.rotation_degrees.z, target_tilt, 1.0 - exp(-20.0 * delta))

	var target_anim := "idle"
	if _hurt_timer > 0.0:
		target_anim = "hurt"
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

	if target_anim == "climb":
		if _sprite.animation != "climb":
			_sprite.play("climb")
		if absf(velocity.y) < 0.15:
			_sprite.pause()
		elif not _sprite.is_playing():
			_sprite.play("climb")
	else:
		if _sprite.animation != target_anim or not _sprite.is_playing():
			_sprite.play(target_anim)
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
	if _climbing_ladder != null:
		_stop_climbing(false)
	_cleanup_pass_through_exceptions(true)
	GameState.push_notification("SYSTEM CRITICAL — REBOOTING AT SAFEHOUSE")
	health.is_dead = false
	GameState.set_hp(GameState.max_hp)
	global_position = _spawn_pos
	velocity = Vector3.ZERO
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("on_player_respawned"):
		am.call("on_player_respawned")
	player_respawned.emit()
