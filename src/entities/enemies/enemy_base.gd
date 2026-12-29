class_name EnemyBase
extends CharacterBody3D

## Base 2.5D enemy AI using shaded AnimatedSprite3D + harmonized 3D shader,
## contact shadow decals, Yellow/Red telegraph icons, circling parry stun stars,
## shared projectile & shockwave helpers, and post-parry movement slow penalty.

enum AIState {
	PATROL,
	CHASE,
	TELEGRAPH_YELLOW,
	TELEGRAPH_RED,
	RECOVER,
	STUNNED,
	DEAD,
	GUARD
}

@export var enemy_archetype: String = "bat_brawler"
@export var enemy_title: String = ""
@export var max_hp: float = 65.0
@export var move_speed: float = 3.1
@export var detect_range: float = 10.5
@export var attack_range: float = 1.95
@export var scrap_drop: int = 8

const MAX_ENEMY_HIT_FLASH: float = 0.42
const ENEMY_SLEEP_DISTANCE_X: float = 45.0
const NAMED_NPC_CACHE_REFRESH_FRAMES: int = 15

static var _cached_named_npcs: Array[Node3D] = []
static var _cached_named_npcs_phys_frame: int = -1000
static var _cached_named_npcs_scene_id: int = 0

const NPC_SAFE_CHASE_RADIUS: float = 5.5
const NPC_SAFE_SPAWN_RADIUS: float = 6.0
const MAX_AGGRO_DELTA_Y: float = 4.5
const MAX_AGGRO_DISTANCE: float = 22.0

var health: HealthComponent
var state: int = AIState.PATROL
var _facing_dir: int = -1
var _spawn_x: float = 0.0
var _spawn_y: float = 0.0
var _patrol_dir: int = 1
var use_patrol_bounds: bool = false
var patrol_min_x: float = -10000.0
var patrol_max_x: float = 10000.0
var patrol_min_z: float = -1.65
var patrol_max_z: float = 0.90
var _state_timer: float = 0.0
var _hurt_timer: float = 0.0
var _slow_timer: float = 0.0
var _attack_anim_timer: float = 0.0
var _pending_damage: float = 16.0
var _pending_unblockable: bool = false
var _knockback_scale: float = 1.0
var _stun_spin: float = 0.0
var _telegraph_y: float = 2.25
var _telegraph_pulse: float = 0.0
var _recoil_tilt: float = 0.0
var _attack_is_heavy: bool = false
var _stagger_label_cooldown: float = 0.0
var _sprite_base_y: float = 0.86
var _telegraph_duration: float = 0.45
var _strike_pose_timer: float = 0.0
var _facing_locked: bool = false
var _knockback_slide_timer: float = 0.0
var _knockback_dust_cd: float = 0.0
var _is_tripped: bool = false
var _tripped_dir: float = 1.0
var _hit_freeze_timer: float = 0.0
var _last_wall_usec: int = 0
var _dust_mesh: QuadMesh = null
var _dust_mat: StandardMaterial3D = null

var _sprite: AnimatedSprite3D
var _sprite_mat: ShaderMaterial
var _contact_shadow: MeshInstance3D
var _telegraph_sprite: Sprite3D
var _player_ref: Node3D
var _active_projectiles: Array[Dictionary] = []
var _is_sleeping: bool = false
var _hit_flash_amount: float = 0.0


func _ready() -> void:
	PixelArtFactory.ensure_initialized()
	collision_layer = 4 # Enemy
	collision_mask = 1  # Terrain
	add_to_group("enemies")
	_spawn_x = global_position.x
	_spawn_y = global_position.y
	call_deferred("_sync_spawn_home")

	_setup_collision()
	_setup_visuals()
	_setup_health()
	if not GameState.ui_modal_state_changed.is_connected(_on_ui_modal_state_changed):
		GameState.ui_modal_state_changed.connect(_on_ui_modal_state_changed)


func _sync_spawn_home() -> void:
	if is_instance_valid(self) and state == AIState.PATROL:
		_spawn_x = global_position.x
		_spawn_y = global_position.y


func _setup_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.72
	col.shape = cap
	col.position = Vector3(0.0, 0.86, 0.0)
	add_child(col)


func _setup_visuals() -> void:
	_sprite = AnimatedSprite3D.new()
	_sprite.name = "AnimatedSprite3D"
	_sprite.centered = true
	add_child(_sprite)

	_contact_shadow = PixelArtFactory.create_contact_shadow_mesh(0.42, 0.22)
	add_child(_contact_shadow)

	_configure_sprite_for_frames(
		PixelArtFactory.get_enemy_frames(enemy_archetype),
		PixelArtFactory.get_enemy_pixel_size(enemy_archetype),
		PixelArtFactory.get_enemy_sprite_height(enemy_archetype)
	)

	_telegraph_sprite = Sprite3D.new()
	_telegraph_sprite.name = "TelegraphIcon"
	_telegraph_sprite.pixel_size = 0.038
	_telegraph_sprite.shaded = false
	_telegraph_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_telegraph_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_telegraph_sprite.position = Vector3(0.0, _telegraph_y, 0.14)
	_telegraph_sprite.visible = false
	add_child(_telegraph_sprite)


func _configure_sprite_for_frames(
	sf: SpriteFrames,
	px_sz: float,
	frame_h: float,
	shadow_rx: float = 0.42,
	shadow_rz: float = 0.22,
	rim_col: Color = Color("#ffd8a6")
) -> void:
	if _sprite == null:
		return
	_sprite.sprite_frames = sf
	_sprite.pixel_size = px_sz
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite_base_y = frame_h * px_sz * 0.5
	_sprite.position = Vector3(0.0, _sprite_base_y, 0.0)
	if sf != null and sf.has_animation("idle"):
		_sprite.play("idle")
	_sprite_mat = PixelArtFactory.apply_harmonized_sprite_shader(_sprite, {
		"palette_swap": false,
		"saturation": 0.80,
		"rim_strength": 0.28,
		"wrap_backlight": 0.46,
		"rim_color": rim_col,
	})
	if _contact_shadow != null:
		_contact_shadow.scale = Vector3(shadow_rx / 0.42, 1.0, shadow_rz / 0.22)


func _setup_health() -> void:
	health = HealthComponent.new()
	health.name = "HealthComponent"
	health.max_hp = max_hp
	add_child(health)
	health.set_flash_sprite(_sprite)
	health.stun_changed.connect(_on_stun_changed)
	health.died.connect(_on_died)


func is_alive() -> bool:
	return state != AIState.DEAD and not health.is_dead


func is_in_parry_window() -> bool:
	return state == AIState.TELEGRAPH_YELLOW


func hold_for_parry_lunge(sec: float) -> void:
	if state == AIState.TELEGRAPH_YELLOW:
		_state_timer = maxf(_state_timer, sec)


func is_guarding() -> bool:
	return state == AIState.GUARD


func receive_player_hit(damage: float, from_pos: Vector3, knockback: Vector3, hit_info: Dictionary = {}) -> String:
	if not is_alive():
		return "IGNORED"
	if _is_sleeping:
		_wake_from_distance_sleep()
	var reaction_kind := str(hit_info.get("kind", "light"))
	var mult := 1.45 if state == AIState.STUNNED else 1.0
	health.take_damage(damage * mult)
	var kdir := 1.0 if (knockback.x > 0.05 or (absf(knockback.x) <= 0.05 and global_position.x >= from_pos.x)) else -1.0

	if reaction_kind == "sweep":
		_hurt_timer = 0.28
		_hit_freeze_timer = maxf(_hit_freeze_timer, 0.048)
		velocity.x = knockback.x * _knockback_scale
		if is_on_floor():
			_spawn_enemy_dust_puff(global_position, 7)
		if not (self is EnemyBoss) and is_on_floor():
			_is_tripped = true
			_tripped_dir = kdir
			_recoil_tilt = 26.0 * kdir
			var trip_sec := maxf(0.85, float(hit_info.get("sweep_trip_sec", 0.85)))
			trigger_stagger_window(trip_sec, "SWEPT!", false)
		else:
			_recoil_tilt = -12.0 * kdir
	elif reaction_kind == "uppercut":
		_hurt_timer = 0.28
		_hit_freeze_timer = maxf(_hit_freeze_timer, 0.045)
		_recoil_tilt = 15.0 * kdir
		velocity.x = knockback.x * _knockback_scale
		var pop_scale := 0.28 if (self is EnemyBoss) else maxf(0.65, _knockback_scale)
		velocity.y = maxf(velocity.y, knockback.y * pop_scale)
		if is_on_floor():
			_spawn_enemy_dust_puff(global_position, 5)
	elif reaction_kind == "push" or reaction_kind == "heavy" or reaction_kind == "sidearm" or reaction_kind == "blitz":
		_hurt_timer = 0.26
		_hit_freeze_timer = maxf(_hit_freeze_timer, 0.056)
		_recoil_tilt = -21.0 * kdir
		_knockback_slide_timer = 0.30 if reaction_kind == "push" else 0.22
		velocity.x = knockback.x * _knockback_scale
		velocity.y = maxf(velocity.y, knockback.y * _knockback_scale)
		if is_on_floor() and absf(velocity.x) > 1.8:
			_spawn_enemy_dust_puff(global_position, 6)
	else:
		_hurt_timer = 0.20
		_hit_freeze_timer = maxf(_hit_freeze_timer, 0.032)
		_recoil_tilt = -13.0 * kdir
		velocity.x = knockback.x * _knockback_scale
		velocity.y = maxf(velocity.y, knockback.y * _knockback_scale)

	if _sprite != null and not _is_tripped:
		_sprite.scale = Vector3(1.05, 0.96, 1.0)
	return "HIT"


func apply_parry_counter(damage: float, stun_duration: float, from_pos: Vector3) -> void:
	if not is_alive():
		return
	if _is_sleeping:
		_wake_from_distance_sleep()
	health.take_damage(damage)
	if not is_alive():
		return
	var kdir := 1.0 if global_position.x >= from_pos.x else -1.0
	_recoil_tilt = -24.0 * kdir
	if _sprite != null:
		_sprite.scale = Vector3(0.86, 1.16, 1.0)
	velocity.x = kdir * 3.8 * _knockback_scale
	_slow_timer = 1.8 # 50% speed penalty after recovering from parry stagger
	trigger_stagger_window(stun_duration, "", false)


func trigger_stagger_window(duration: float, callout_text: String = "", play_stagger_sfx: bool = true) -> void:
	if not is_alive():
		return
	if _is_sleeping:
		_wake_from_distance_sleep()
	_release_attack_token()
	state = AIState.STUNNED
	_state_timer = maxf(_state_timer if state == AIState.STUNNED else 0.0, duration)
	_hurt_timer = maxf(_hurt_timer, 0.22)
	health.apply_stun(duration)
	_show_telegraph(PixelArtFactory.get_icon_stun_stars())
	if play_stagger_sfx:
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_sfx"):
			am.call("play_sfx", "enemy_stagger", -3.0, 0.06)
	if not callout_text.is_empty() and _stagger_label_cooldown <= 0.0:
		_stagger_label_cooldown = 0.8
		GameState.spawn_floating_text(global_position + Vector3(0.0, _telegraph_y + 0.35, 0.0), callout_text, Color("#ffe24a"))


func _physics_process(delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	var unscaled_dt := clampf(float(now_usec - _last_wall_usec) / 1000000.0, 0.0, 0.05) if _last_wall_usec > 0 else delta
	_last_wall_usec = now_usec
	if _hit_freeze_timer > 0.0:
		_hit_freeze_timer = maxf(0.0, _hit_freeze_timer - unscaled_dt)

	_update_active_projectiles(delta)

	if state == AIState.DEAD or GameState.is_ui_open():
		return

	if _hurt_timer > 0.0:
		_hurt_timer = maxf(0.0, _hurt_timer - delta)
	if _slow_timer > 0.0:
		_slow_timer = maxf(0.0, _slow_timer - delta)
	if _attack_anim_timer > 0.0:
		_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)
		if _attack_anim_timer <= 0.0 and state != AIState.TELEGRAPH_YELLOW and state != AIState.TELEGRAPH_RED:
			_facing_locked = false
	if _strike_pose_timer > 0.0:
		_strike_pose_timer = maxf(0.0, _strike_pose_timer - delta)
	if _knockback_slide_timer > 0.0:
		_knockback_slide_timer = maxf(0.0, _knockback_slide_timer - delta)
	if _knockback_dust_cd > 0.0:
		_knockback_dust_cd = maxf(0.0, _knockback_dust_cd - delta)
	if _stagger_label_cooldown > 0.0:
		_stagger_label_cooldown = maxf(0.0, _stagger_label_cooldown - delta)
	if state != AIState.STUNNED:
		_is_tripped = false

	if _player_ref == null or not is_instance_valid(_player_ref):
		var tree := get_tree()
		if tree != null:
			_player_ref = tree.get_first_node_in_group("player") as Node3D

	if _player_ref != null and is_instance_valid(_player_ref):
		var dist_x_player := absf(global_position.x - _player_ref.global_position.x)
		if _is_sleeping:
			if dist_x_player <= ENEMY_SLEEP_DISTANCE_X or not _can_enter_distance_sleep():
				_wake_from_distance_sleep()
			else:
				return
		elif dist_x_player > ENEMY_SLEEP_DISTANCE_X and _can_enter_distance_sleep():
			_enter_distance_sleep()
			return
	elif _is_sleeping:
		_wake_from_distance_sleep()

	_update_ai(delta)
	_apply_gravity_and_move(delta)
	_update_sprite_visuals(delta)


func _can_enter_distance_sleep() -> bool:
	return state == AIState.PATROL and _hurt_timer <= 0.0 and _attack_anim_timer <= 0.0 and _active_projectiles.is_empty() and is_on_floor()


func _enter_distance_sleep() -> void:
	_is_sleeping = true
	velocity = Vector3.ZERO


func _wake_from_distance_sleep() -> void:
	_is_sleeping = false


func _set_hit_flash_amount(val: float, max_cap: float = MAX_ENEMY_HIT_FLASH) -> void:
	var clamped := clampf(val, 0.0, max_cap)
	_hit_flash_amount = clamped
	if _sprite_mat != null:
		_sprite_mat.set_shader_parameter("hit_flash_amount", clamped)


func _update_ai(_delta: float) -> void:
	pass


func set_patrol_bounds(min_x: float, max_x: float, min_z: float = -1.65, max_z: float = 0.90) -> void:
	use_patrol_bounds = true
	patrol_min_x = minf(min_x, max_x)
	patrol_max_x = maxf(min_x, max_x)
	patrol_min_z = minf(min_z, max_z)
	patrol_max_z = maxf(min_z, max_z)
	global_position.x = clampf(global_position.x, patrol_min_x, patrol_max_x)
	global_position.z = clampf(global_position.z, patrol_min_z, patrol_max_z)
	_spawn_x = clampf(_spawn_x, patrol_min_x, patrol_max_x)


func _apply_gravity_and_move(delta: float) -> void:
	if not is_on_floor():
		velocity.y = maxf(velocity.y - 26.0 * delta, -16.0)
	elif _knockback_slide_timer > 0.0:
		# Realistic ground friction skid on heavy hits & push kicks
		velocity.x = move_toward(velocity.x, 0.0, 12.5 * delta)
		if absf(velocity.x) > 2.4 and _knockback_dust_cd <= 0.0:
			_knockback_dust_cd = 0.11
			_spawn_enemy_dust_puff(global_position, 3)
	if use_patrol_bounds:
		if global_position.x <= patrol_min_x + 0.04 and velocity.x < 0.0:
			velocity.x = 0.0
			_patrol_dir = 1
		elif global_position.x >= patrol_max_x - 0.04 and velocity.x > 0.0:
			velocity.x = 0.0
			_patrol_dir = -1
	move_and_slide()
	global_position.z = clampf(global_position.z, patrol_min_z, patrol_max_z)
	if use_patrol_bounds:
		var clamped_x := clampf(global_position.x, patrol_min_x, patrol_max_x)
		if clamped_x != global_position.x:
			global_position.x = clamped_x
			velocity.x = 0.0
			_patrol_dir = 1 if clamped_x <= patrol_min_x + 0.05 else -1


func _get_target_animation() -> String:
	if state == AIState.STUNNED:
		return "stunned"
	if _hurt_timer > 0.0:
		return "hurt"
	if _attack_anim_timer > 0.0:
		if _attack_is_heavy and _sprite != null and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("attack_heavy"):
			return "attack_heavy"
		return "attack"
	if Vector2(velocity.x, velocity.z).length() > 0.35:
		return "walk"
	return "idle"


func _update_sprite_visuals(delta: float) -> void:
	if _sprite != null:
		_sprite.flip_h = _facing_dir < 0
		_recoil_tilt = lerpf(_recoil_tilt, 0.0, 1.0 - exp(-15.0 * delta))

		var pose_tilt := 0.0
		var pose_ox := 0.0
		var pose_oy := 0.0
		if state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED:
			# Readable 3-phase anticipation pull-back before strike
			var prog := clampf(1.0 - (_state_timer / maxf(0.06, _telegraph_duration)), 0.0, 1.0)
			var ease_p := sin(prog * PI * 0.5)
			var pull_deg := 18.0 if state == AIState.TELEGRAPH_RED else 13.0
			pose_tilt = pull_deg * float(_facing_dir) * ease_p
			pose_ox = -0.12 * float(_facing_dir) * ease_p
			pose_oy = -0.04 * ease_p
		elif _strike_pose_timer > 0.0:
			# Decisive forward strike lunge lean
			var strike_t := clampf(_strike_pose_timer / 0.24, 0.0, 1.0)
			pose_tilt = (-18.0 if _attack_is_heavy else -13.0) * float(_facing_dir) * strike_t
			pose_ox = 0.15 * float(_facing_dir) * strike_t
		elif state == AIState.GUARD:
			# Braced frontal guard posture
			pose_tilt = 9.5 * float(_facing_dir)
			pose_ox = -0.06 * float(_facing_dir)
			pose_oy = -0.045
		elif state == AIState.STUNNED and _is_tripped:
			# Tripped & recovering posture from Low Leg Sweep
			var rec_t := clampf(_state_timer / 0.35, 0.0, 1.0)
			pose_tilt = 28.0 * _tripped_dir * rec_t
			pose_oy = -0.18 * rec_t

		var target_rot := pose_tilt + _recoil_tilt
		_sprite.rotation_degrees.z = lerpf(_sprite.rotation_degrees.z, target_rot, 1.0 - exp(-22.0 * delta))
		var target_pos := Vector3(pose_ox, _sprite_base_y + pose_oy, 0.0)
		_sprite.position = _sprite.position.lerp(target_pos, 1.0 - exp(-20.0 * delta))
		_sprite.scale = _sprite.scale.lerp(Vector3.ONE, 1.0 - exp(-15.0 * delta))

		if state != AIState.DEAD and _sprite.sprite_frames != null:
			if _hit_freeze_timer > 0.0:
				_sprite.pause()
			else:
				var target_anim := _get_target_animation()
				if _sprite.sprite_frames.has_animation(target_anim):
					if _sprite.animation != target_anim or not _sprite.is_playing():
						_sprite.play(target_anim)
		if _sprite_mat != null:
			var cur_flash := maxf(_hit_flash_amount, health.current_hit_flash if health != null else 0.0)
			if cur_flash > MAX_ENEMY_HIT_FLASH:
				_set_hit_flash_amount(MAX_ENEMY_HIT_FLASH)

	if _telegraph_sprite != null and _telegraph_sprite.visible:
		if state == AIState.STUNNED:
			_stun_spin += delta * 7.5
			_telegraph_sprite.scale = Vector3.ONE
			_telegraph_sprite.modulate = Color.WHITE
			_telegraph_sprite.position.x = sin(_stun_spin) * 0.22
			_telegraph_sprite.position.y = _telegraph_y + cos(_stun_spin * 2.0) * 0.06
		elif state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED:
			_telegraph_pulse += delta * 18.0
			var pulse := 1.08 + sin(_telegraph_pulse) * 0.20
			_telegraph_sprite.scale = Vector3(pulse, pulse, 1.0)
			_telegraph_sprite.position.x = 0.0
			_telegraph_sprite.position.y = _telegraph_y + sin(_telegraph_pulse * 0.5) * 0.06
			_telegraph_sprite.modulate = Color(1.32, 1.24, 0.92, 1.0) if state == AIState.TELEGRAPH_YELLOW else Color(1.42, 0.88, 0.90, 1.0)


func _show_telegraph(tex: ImageTexture) -> void:
	if state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED:
		var tm := get_node_or_null("/root/TutorialManager")
		if tm != null and tm.has_method("trigger_hint"):
			tm.call("trigger_hint", "hint_combat_telegraph", true)
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_sfx"):
			if state == AIState.TELEGRAPH_YELLOW:
				am.call("play_sfx", "telegraph_gold", -3.0, 0.04)
			else:
				am.call("play_sfx", "telegraph_red", -2.5, 0.04)
	if _telegraph_sprite == null:
		return
	_telegraph_sprite.texture = tex
	_telegraph_pulse = 0.0
	_telegraph_sprite.scale = Vector3.ONE
	_telegraph_sprite.modulate = Color.WHITE
	_telegraph_sprite.position = Vector3(0.0, _telegraph_y, 0.14)
	_telegraph_sprite.visible = true


func _hide_telegraph() -> void:
	if _telegraph_sprite != null:
		_telegraph_sprite.visible = false
		_telegraph_sprite.scale = Vector3.ONE
		_telegraph_sprite.modulate = Color.WHITE


func _on_stun_changed(is_stunned: bool) -> void:
	if not is_stunned and state == AIState.STUNNED and is_alive():
		_is_tripped = false
		_hide_telegraph()
		state = AIState.CHASE


func _spawn_enemy_dust_puff(world_pos: Vector3, count: int = 5) -> void:
	var scene_root := _get_vfx_host()
	if DisplayServer.get_name() == "headless" or scene_root == null:
		return
	if _dust_mesh == null:
		_dust_mesh = VfxFactory.create_foot_dust_quad()
	if _dust_mat == null:
		_dust_mat = VfxFactory.get_soft_smoke_material(Color(0.70, 0.78, 0.86, 0.36))
	var dust := GPUParticles3D.new()
	dust.one_shot = true
	dust.amount = maxi(2, count)
	dust.lifetime = 0.28
	dust.explosiveness = 0.92
	dust.emitting = true
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(0.0, 0.52, 0.10)
	proc.spread = 80.0
	proc.initial_velocity_min = 0.75
	proc.initial_velocity_max = 1.9
	proc.gravity = Vector3(0.0, -2.4, 0.0)
	proc.scale_min = 0.45
	proc.scale_max = 1.05
	dust.process_material = proc
	dust.draw_pass_1 = _dust_mesh
	dust.material_override = _dust_mat
	scene_root.add_child(dust)
	dust.global_position = world_pos + Vector3(0.0, 0.06, 0.06)
	get_tree().create_timer(0.45, true, false, true).timeout.connect(dust.queue_free)


func _on_ui_modal_state_changed(is_open: bool) -> void:
	if is_open and (state == AIState.TELEGRAPH_YELLOW or state == AIState.TELEGRAPH_RED):
		_release_attack_token()
		_hide_telegraph()
		state = AIState.PATROL
		velocity = Vector3.ZERO


func _release_attack_token() -> void:
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("release_melee_attack_token"):
		cfx.call("release_melee_attack_token", self)


func _is_same_world_layer(a: Vector3, b: Vector3) -> bool:
	var a_ug := a.y < -1.5 and a.y > -15.0
	var b_ug := b.y < -1.5 and b.y > -15.0
	if a_ug != b_ug:
		return false
	var a_int := a.y <= -15.0
	var b_int := b.y <= -15.0
	if a_int != b_int:
		return false
	if a_int:
		return (a.y <= -28.0) == (b.y <= -28.0)
	return true


func _is_target_within_aggro_leash(max_dy: float = MAX_AGGRO_DELTA_Y, max_dist: float = MAX_AGGRO_DISTANCE) -> bool:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return false
	if not _is_same_world_layer(global_position, _player_ref.global_position):
		return false
	if absf(global_position.y - _player_ref.global_position.y) > max_dy:
		return false
	if global_position.distance_to(_player_ref.global_position) > max_dist:
		return false
	var home_leash := max_dist if state == AIState.CHASE else (max_dist - 3.0)
	if absf(global_position.x - _spawn_x) > home_leash:
		return false
	return true


func _get_cached_named_npcs() -> Array[Node3D]:
	var tree := get_tree()
	if tree == null:
		return []
	var cur_scene_id := tree.current_scene.get_instance_id() if tree.current_scene != null else 0
	var cur_frame := Engine.get_physics_frames()
	if cur_scene_id != _cached_named_npcs_scene_id or cur_frame < _cached_named_npcs_phys_frame or (cur_frame - _cached_named_npcs_phys_frame) >= NAMED_NPC_CACHE_REFRESH_FRAMES:
		_cached_named_npcs.clear()
		for node in tree.get_nodes_in_group("named_npcs"):
			var npc := node as Node3D
			if npc != null and is_instance_valid(npc):
				_cached_named_npcs.append(npc)
		_cached_named_npcs_scene_id = cur_scene_id
		_cached_named_npcs_phys_frame = cur_frame
	return _cached_named_npcs


func _get_blocking_named_npc(check_pos: Vector3, radius: float = NPC_SAFE_CHASE_RADIUS) -> Node3D:
	for npc in _get_cached_named_npcs():
		if npc == null or not is_instance_valid(npc) or not npc.is_inside_tree():
			continue
		var npos := npc.global_position
		if absf(check_pos.x - npos.x) > radius or absf(check_pos.y - npos.y) > 4.2:
			continue
		var d_3d := check_pos.distance_to(npos)
		var d_xz := Vector2(check_pos.x - npos.x, check_pos.z - npos.z).length()
		if d_3d <= radius or d_xz <= radius:
			return npc
	return null


func _should_yield_for_npc_safe_zone() -> Node3D:
	var near_self := _get_blocking_named_npc(global_position, NPC_SAFE_CHASE_RADIUS)
	if near_self != null:
		return near_self
	if _player_ref != null and is_instance_valid(_player_ref):
		var near_player := _get_blocking_named_npc(_player_ref.global_position, NPC_SAFE_CHASE_RADIUS)
		if near_player != null:
			return near_player
	return null


func _retreat_to_patrol_leash(delta: float, avoid_npc: Node3D = null) -> void:
	_release_attack_token()
	_hide_telegraph()
	state = AIState.PATROL
	var target_x := _spawn_x
	if avoid_npc != null and is_instance_valid(avoid_npc) and absf(_spawn_x - avoid_npc.global_position.x) <= NPC_SAFE_CHASE_RADIUS + 0.8:
		var away_dir := 1.0 if global_position.x >= avoid_npc.global_position.x else -1.0
		target_x = avoid_npc.global_position.x + away_dir * (NPC_SAFE_SPAWN_RADIUS + 1.0)
	var dx := target_x - global_position.x
	if absf(dx) > 0.35:
		_facing_dir = 1 if dx > 0.0 else -1
		velocity.x = move_toward(velocity.x, float(_facing_dir) * (move_speed * 0.85), 14.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)


func _get_vfx_host() -> Node:
	if get_tree() == null:
		return null
	if get_tree().current_scene != null:
		return get_tree().current_scene
	return get_parent() if get_parent() != null else get_tree().root


func _spawn_enemy_projectile(
	start_pos: Vector3,
	vel: Vector3,
	dmg: float,
	unblockable: bool,
	tex_key: String,
	tint: Color = Color("#ffbe5c")
) -> void:
	var scene_root := _get_vfx_host()
	if scene_root == null:
		return
	var proj := Node3D.new()
	proj.name = "EnemyProjectile"
	scene_root.add_child(proj)
	proj.global_position = start_pos

	if DisplayServer.get_name() != "headless":
		var tex := PixelArtFactory.get_projectile_texture(tex_key)
		if tex != null:
			var sp := Sprite3D.new()
			sp.texture = tex
			sp.pixel_size = 0.048
			sp.shaded = false
			sp.flip_h = vel.x < 0.0
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			sp.modulate = tint.lightened(0.25)
			proj.add_child(sp)
		else:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.26, 0.08, 0.08)
			mi.mesh = bm
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = tint
			mat.emission_enabled = true
			mat.emission = tint
			mat.emission_energy_multiplier = 2.0
			mi.material_override = mat
			proj.add_child(mi)

	_active_projectiles.append({
		"node": proj,
		"vel": vel,
		"dmg": dmg,
		"unblockable": unblockable,
		"age": 0.0,
		"max_age": 2.2,
	})


func _update_active_projectiles(delta: float) -> void:
	if _active_projectiles.is_empty():
		return
	var i := _active_projectiles.size() - 1
	while i >= 0:
		var item: Dictionary = _active_projectiles[i]
		var pnode := item["node"] as Node3D
		item["age"] = float(item["age"]) + delta
		if pnode == null or not is_instance_valid(pnode) or float(item["age"]) >= float(item["max_age"]):
			if is_instance_valid(pnode):
				pnode.queue_free()
			_active_projectiles.remove_at(i)
			i -= 1
			continue

		if not GameState.is_ui_open():
			var vel: Vector3 = item["vel"]
			pnode.global_position += vel * delta
			if _player_ref != null and is_instance_valid(_player_ref) and not GameState.is_player_invulnerable():
				var ppos := pnode.global_position
				var tpos := _player_ref.global_position + Vector3(0.0, 0.95, 0.0)
				if absf(ppos.x - tpos.x) <= 0.55 and absf(ppos.y - tpos.y) <= 0.95 and absf(ppos.z - tpos.z) <= 0.95:
					var combat_comp := _player_ref.get_node_or_null("CombatComponent") as CombatComponent
					if combat_comp != null:
						combat_comp.receive_enemy_attack(self, float(item["dmg"]), bool(item["unblockable"]))
					pnode.queue_free()
					_active_projectiles.remove_at(i)
					i -= 1
					continue
		i -= 1


func _clear_active_projectiles() -> void:
	for item in _active_projectiles:
		var pnode := item.get("node") as Node3D
		if pnode != null and is_instance_valid(pnode):
			pnode.queue_free()
	_active_projectiles.clear()


func _spawn_heavy_slam_fx(center_pos: Vector3, max_radius: float, col: Color) -> void:
	var scene_root := _get_vfx_host()
	var is_boss := self is EnemyBoss
	if scene_root != null:
		CombatImpactVFX.spawn_shockwave_ring(scene_root, center_pos, "crimson_slam", max_radius, 0.24)
		CombatImpactVFX.spawn_impact_sparks(scene_root, center_pos + Vector3(0.0, 0.22, 0.08), Vector3(0.0, 1.0, 0.0), col, 14, 1.05)

	if _player_ref != null and is_instance_valid(_player_ref) and _player_ref.global_position.distance_to(center_pos) <= (15.0 if is_boss else 10.0):
		var cfx := get_node_or_null("/root/CombatFXManager")
		var shake_amt := 0.46 if is_boss else 0.24
		if cfx != null and cfx.has_method("request_shake"):
			cfx.call("request_shake", shake_amt, Vector2(0.0, -0.4))
		else:
			var rig := _player_ref.get("camera_rig") as Node3D
			if rig != null and rig.has_method("add_shake"):
				rig.call("add_shake", shake_amt, Vector2(0.0, -0.4))

	if DisplayServer.get_name() == "headless" or scene_root == null:
		return

	var dust := GPUParticles3D.new()
	dust.one_shot = true
	dust.amount = 18
	dust.lifetime = 0.45
	dust.explosiveness = 0.94
	dust.emitting = true
	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	proc.emission_ring_axis = Vector3.UP
	proc.emission_ring_height = 0.12
	proc.emission_ring_radius = 0.85
	proc.emission_ring_inner_radius = 0.35
	proc.direction = Vector3(0.0, 0.45, 0.0)
	proc.spread = 85.0
	proc.initial_velocity_min = 2.6
	proc.initial_velocity_max = 5.4
	proc.gravity = Vector3(0.0, -4.5, 0.0)
	proc.scale_min = 0.75
	proc.scale_max = 1.65
	dust.process_material = proc
	var dm := VfxFactory.create_foot_dust_quad()
	dust.draw_pass_1 = dm
	dust.material_override = VfxFactory.get_soft_smoke_material(Color(0.75, 0.78, 0.82, 0.46))
	scene_root.add_child(dust)
	dust.global_position = center_pos + Vector3(0.0, 0.08, 0.0)
	get_tree().create_timer(0.7, true, false, true).timeout.connect(dust.queue_free)


func _spawn_shockwave_ring(center_pos: Vector3, max_radius: float, col: Color) -> void:
	var scene_root := _get_vfx_host()
	if DisplayServer.get_name() == "headless" or scene_root == null:
		return
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.72
	tm.outer_radius = 0.92
	tm.rings = 16
	tm.ring_segments = 6
	ring.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(col.r, col.g, col.b, 0.78)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.6
	ring.material_override = mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene_root.add_child(ring)
	ring.global_position = center_pos + Vector3(0.0, 0.12, 0.0)
	ring.scale = Vector3(0.3, 0.35, 0.3)

	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(max_radius, 0.25, max_radius), 0.34)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.34)
	tw.chain().tween_callback(ring.queue_free)


func _drop_loot_pickups(p_scrap: int, p_credits: int, p_chips: int = 0, p_cells: int = 0, p_stims: int = 0, floor_y_override: float = NAN) -> void:
	var host := get_parent()
	if host == null:
		GameState.add_loot(p_scrap, p_chips, p_cells, p_stims, global_position, p_credits)
		return
	var fy := global_position.y if is_nan(floor_y_override) else floor_y_override
	if p_scrap > 0:
		LootPickup.spawn_drop(host, global_position, LootPickup.PickupKind.SCRAP, p_scrap, "", fy)
	if p_credits > 0:
		LootPickup.spawn_drop(host, global_position, LootPickup.PickupKind.CREDITS, p_credits, "", fy)
	if p_chips > 0:
		LootPickup.spawn_drop(host, global_position, LootPickup.PickupKind.DATA_CHIP, p_chips, "", fy)
	if p_cells > 0:
		LootPickup.spawn_drop(host, global_position, LootPickup.PickupKind.POWER_CELL, p_cells, "", fy)
	if p_stims > 0:
		LootPickup.spawn_drop(host, global_position, LootPickup.PickupKind.MED_STIM, p_stims, "", fy)


func _on_died() -> void:
	_release_attack_token()
	state = AIState.DEAD
	_hide_telegraph()
	_clear_active_projectiles()
	collision_layer = 0
	if _contact_shadow != null:
		_contact_shadow.visible = false
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("check_and_trigger_enemy_defeat_finisher"):
		cfx.call("check_and_trigger_enemy_defeat_finisher", self, false, enemy_title)
	var drop_credits := maxi(10, scrap_drop * 2)
	var drop_chips := 1 if (scrap_drop >= 14) else 0
	_drop_loot_pickups(scrap_drop, drop_credits, drop_chips, 0, 0)
	_fade_out_on_death()


func _fade_out_on_death(delay_sec: float = 0.24) -> void:
	if _sprite == null:
		queue_free()
		return
	if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("death"):
		_sprite.play("death")
	var tw := create_tween()
	if delay_sec > 0.0:
		tw.tween_interval(delay_sec)
	if _sprite_mat != null:
		tw.tween_property(_sprite_mat, "shader_parameter/modulate_tint:a", 0.0, 0.38)
	else:
		tw.tween_property(_sprite, "modulate:a", 0.0, 0.38)
	tw.finished.connect(queue_free)
