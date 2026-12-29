class_name Companion3D
extends CharacterBody3D

## Recruitable Combat Companion ("KAIRO") — Visual Rescue Overhaul 2.
## - Respects session-scoped Join/Stay choice (`GameState.companion_kairo_following`)
##   and supports anytime `[E]` party toggle ("Come with me" / "Stay here").
## - Natural grounded human locomotion with inertia, walk-to-jog speed matching,
##   relaxed personal-space hysteresis deadzone (ZERO magnetic orbiting/jitter!),
##   smooth stair/slope climbing, real physical ledge jumps, and strict off-screen-only
##   jog-in recovery (ZERO visible mid-screen teleport flashes!).

signal assist_triggered(target: Node3D)
signal phase_blinked(from_pos: Vector3, to_pos: Vector3)

enum CompanionState {
	WAITING,
	FOLLOW,
	ENGAGE_MOVE,
	COMBO_1,
	COMBO_2,
	GUARD,
	ASSIST_DASH,
	DOWNED
}

const WALK_SPEED: float = 3.55
const JOG_SPEED: float = 5.45
const SPRINT_SPEED: float = 7.40
const COMBAT_MOVE_SPEED: float = 6.10
const FOLLOW_ACCEL: float = 14.0
const FOLLOW_DECEL: float = 16.0
const DEPTH_ACCEL: float = 11.0
const DEPTH_MAX_SPEED: float = 2.65
const GRAVITY: float = 28.0
const MAX_FALL_SPEED: float = 18.0
const LEDGE_JUMP_VEL: float = 9.4

const FOLLOW_STOP_DIST: float = 2.25
const FOLLOW_START_DIST: float = 3.40
const WALK_TO_JOG_DIST: float = 3.90
const JOG_TO_SPRINT_DIST: float = 5.40
const PERSONAL_SPACE_MIN: float = 0.82

# Strict off-screen-only recovery thresholds (NEVER teleports while visible within 25m!)
const OFFSCREEN_RECOVERY_DIST: float = 28.0
const OFFSCREEN_STUCK_MIN_DIST: float = 20.0
const OFFSCREEN_STUCK_TIME: float = 4.6
const INTERIOR_LAYER_GAP_Y: float = 8.0
const OFFSCREEN_JOGIN_OFFSET: float = 12.2

const MAX_HP: float = 85.0
const DOWNED_REBOOT_SEC: float = 6.0
const OUT_OF_COMBAT_REGEN: float = 7.5
const ASSIST_COOLDOWN_SEC: float = 10.0
const ASSIST_RANGE_M: float = 16.0
const ASSIST_STAGGER_SEC: float = 1.2
const ASSIST_DAMAGE: float = 16.0
const COMBO_1_DAMAGE: float = 7.5
const COMBO_2_DAMAGE: float = 9.5

const AMBER_SLASH_COLOR: Color = Color("#ffae38")
const AMBER_BLITZ_COLOR: Color = Color("#ffd45a")

const Z_MIN: float = -1.70
const Z_MAX: float = 1.00

const ZONE_BARKS: Dictionary = {
	"main": [
		"Acid rain never washes SpireCorp's stain off Sector 04.",
		"Keep your blade ready — enforcers swarm tight in these alleys.",
		"Kael's block held out longer than most. Good spot to regroup.",
		"Night Market noodles almost smell real through the ozone.",
	],
	"district_07": [
		"Salt air, gantry cranes, and live siphon arcs... SpireCorp bled Port Sector 07 dry.",
		"Dock raiders out here swing heavy scrap-cleavers — watch the red arcs.",
		"Container stacks for miles. Good cover, tight sightlines — stay sharp.",
		"Stick close along the berths and harbor catwalks; I'll flank whoever drops in.",
	],
	"syndicate_spire": [
		"Too sterile up here. Smells like ozone and bio-coolant.",
		"Aegis Spec-Ops carry plasma glaives — stay tight on their parry rhythm.",
		"Used to run couriers past these airlocks. Never thought we'd breach 'em.",
		"Whatever Orlov hid in the Lazarus Core, we finish it together.",
	],
	"outskirts_farmland": [
		"Haven't seen real sunlight like this in ten years...",
		"Golden wheat past the scrubber wall... SpireCorp told everyone nothing grew out here.",
		"Keep your hand near your blade — even out in the sun, scavengers prowl Old Harvest Road.",
		"Listen to that wind through the stalks. Beats sirens and acid rain any day.",
	],
	"eden_sanctuary": [
		"Wait... real golden sunlight? Above the smog ceiling?",
		"Never thought I'd see sakura petals drifting over a sky-citadel.",
		"Stay sharp — those corrupted Shrine Ronin fight like ghosts.",
		"High altitude, clean air, steel blades. Not a bad view for a courier.",
	],
}

var companion_id: String = "kairo"
var player_ref: Node3D = null
var state: int = CompanionState.WAITING

var max_hp: float = MAX_HP
var hp: float = MAX_HP
var _facing_dir: int = 1
var _state_timer: float = 0.0
var _attack_cooldown: float = 0.0
var _hurt_timer: float = 0.0
var _assist_cooldown: float = 0.0
var _downed_timer: float = 0.0
var _combat_idle_timer: float = 0.0
var _stuck_timer: float = 0.0
var _vertical_gap_timer: float = 0.0
var _last_check_pos: Vector3 = Vector3.ZERO
var _guard_timer: float = 0.0
var _recovery_cooldown: float = 0.0
var _jump_cooldown: float = 0.0
var _was_on_floor: bool = true
var _is_following_stride: bool = false
var _crowd_timer: float = 0.0

# Telemetry counters for automated verification (midscreen_teleport_count MUST remain 0!)
var midscreen_teleport_count: int = 0
var offscreen_recovery_count: int = 0

var _target_enemy: Node3D = null
var _assist_target: Node3D = null
var _assist_start_pos: Vector3 = Vector3.ZERO
var _assist_end_pos: Vector3 = Vector3.ZERO
var _assist_elapsed: float = 0.0
var _assist_duration: float = 0.24
var _assist_hit_applied: bool = false
var _assist_ghosts_spawned: int = 0
var _assist_dir: int = 1

var _combo_hit_applied: bool = false
var _combo_step_dir: int = 1

var _bark_timer: float = 10.0
var _active_bark_text: String = ""
var _active_bark_remaining: float = 0.0
var _bark_idx: int = 0
var _outskirts_sun_bark_triggered: bool = false

var _sprite: AnimatedSprite3D
var _sprite_mat: ShaderMaterial
var _contact_shadow: MeshInstance3D
var _shadow_ray: RayCast3D
var _accent_light: OmniLight3D
var _last_hud_emit_key: String = ""
var _farmland_step_cd: float = 0.0
var _farmland_chaff_mesh: QuadMesh = null
var _farmland_chaff_mat: StandardMaterial3D = null
var _land_dust_mesh: QuadMesh = null
var _land_dust_mat: StandardMaterial3D = null


func _ready() -> void:
	PixelArtFactory.ensure_initialized()
	name = "CompanionKairo"
	add_to_group("companions")
	add_to_group("companion_kairo")
	add_to_group("interactables")

	# Non-blocking ally body: walks on Terrain + PropSolid, never blocks Player or Enemies
	collision_layer = 0
	collision_mask = 1 | 16
	floor_max_angle = deg_to_rad(54.0)
	floor_snap_length = 0.55

	_setup_collision()
	_setup_visuals()
	_last_check_pos = global_position
	_bark_timer = 11.0
	state = CompanionState.FOLLOW if GameState.companion_kairo_following else CompanionState.WAITING
	if not GameState.companion_follow_changed.is_connected(_on_companion_follow_changed):
		GameState.companion_follow_changed.connect(_on_companion_follow_changed)
	_emit_hud_status(true)


func _on_companion_follow_changed(cid: String, following: bool) -> void:
	if cid != "kairo":
		return
	if following:
		if state == CompanionState.WAITING:
			state = CompanionState.FOLLOW
			_is_following_stride = false
			trigger_story_bark("Got your six — lead the way.", 3.6)
	else:
		state = CompanionState.WAITING
		_target_enemy = null
		_assist_target = null
		_is_following_stride = false
		trigger_story_bark("I'll hold down the fort. Holler if you need backup.", 4.0)
	_emit_hud_status(true)


func get_prompt_text() -> String:
	if state == CompanionState.DOWNED or state == CompanionState.ASSIST_DASH or state == CompanionState.COMBO_1 or state == CompanionState.COMBO_2:
		return ""
	if _target_enemy != null and is_instance_valid(_target_enemy):
		return ""
	if state == CompanionState.WAITING or not GameState.companion_kairo_following:
		return "[E] KAIRO — ASK TO FOLLOW"
	return "[E] KAIRO — TELL TO WAIT"


func interact(_player: Node3D) -> void:
	if GameState.is_ui_open() or get_tree() == null or get_tree().current_scene == null:
		return
	var dui := get_tree().current_scene.get_node_or_null("DialogueUI")
	if dui != null and dui.has_method("open_comms_dialogue"):
		dui.call("open_comms_dialogue", "kairo_toggle")


func is_waiting() -> bool:
	return state == CompanionState.WAITING or not GameState.companion_kairo_following


func _setup_collision() -> void:
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.68
	col.shape = cap
	col.position = Vector3(0.0, 0.84, 0.0)
	add_child(col)


func _setup_visuals() -> void:
	_sprite = AnimatedSprite3D.new()
	_sprite.name = "AnimatedSprite3D"
	_sprite.centered = true
	var sf := PixelArtFactory.get_companion_frames(companion_id)
	var px_sz := PixelArtFactory.get_companion_pixel_size(companion_id)
	var spr_h := PixelArtFactory.get_companion_sprite_height(companion_id)
	_sprite.sprite_frames = sf
	_sprite.pixel_size = px_sz
	_sprite.position = Vector3(0.0, spr_h * px_sz * 0.5, 0.0)
	_sprite.shaded = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if sf != null and sf.has_animation("idle"):
		_sprite.play("idle")
	add_child(_sprite)

	_sprite_mat = PixelArtFactory.apply_harmonized_sprite_shader(_sprite, {
		"palette_swap": false,
		"saturation": 0.84,
		"rim_strength": 0.30,
		"wrap_backlight": 0.48,
		"rim_color": Color("#ffcb80"),
	})

	_contact_shadow = PixelArtFactory.create_contact_shadow_mesh(0.40, 0.21)
	add_child(_contact_shadow)

	_shadow_ray = RayCast3D.new()
	_shadow_ray.name = "CompanionShadowRay"
	_shadow_ray.target_position = Vector3(0.0, -7.5, 0.0)
	_shadow_ray.collision_mask = 1 | 16
	_shadow_ray.position = Vector3(0.0, 0.25, 0.0)
	add_child(_shadow_ray)

	# Subtle warm amber scarf rim bounce (volumetric_fog_energy = 0.0 so zero haze blowout)
	_accent_light = OmniLight3D.new()
	_accent_light.name = "KairoAccentLight"
	_accent_light.position = Vector3(0.0, 1.38, 0.45)
	_accent_light.light_color = Color("#ffbe62")
	_accent_light.light_energy = 0.14
	_accent_light.omni_range = 2.4
	_accent_light.omni_attenuation = 1.4
	_accent_light.light_volumetric_fog_energy = 0.0
	_accent_light.shadow_enabled = false
	add_child(_accent_light)


func bind_player(player: Node3D) -> void:
	player_ref = player
	if player_ref != null and is_instance_valid(player_ref):
		_last_check_pos = global_position
		if global_position.x > player_ref.global_position.x:
			_facing_dir = -1
		else:
			_facing_dir = 1


func warp_near_player(spawn_afterimages: bool = false) -> void:
	## Used strictly for scene/metro transitions, boss-chamber door entry, or respawns — never mid-screen walk catchup!
	if player_ref == null or not is_instance_valid(player_ref):
		return
	var prev_pos := global_position
	var p_dir := _get_player_facing()
	var target_x := player_ref.global_position.x - float(p_dir) * 2.45
	target_x = _clamp_for_boss_arena(target_x)
	var dest := Vector3(target_x, player_ref.global_position.y + 0.08, clampf(player_ref.global_position.z - 0.12, Z_MIN, Z_MAX))
	global_position = dest
	velocity = Vector3.ZERO
	_stuck_timer = 0.0
	_vertical_gap_timer = 0.0
	_last_check_pos = dest
	if spawn_afterimages:
		phase_blinked.emit(prev_pos, dest)


func _recover_from_offscreen(from_interior_layer: bool = false) -> void:
	## Silent off-screen stranded recovery: places Kairo outside the trailing camera edge
	## (~12.2m behind player on valid ground) with ZERO glowing warp flashes so he jogs naturally back into frame!
	if player_ref == null or not is_instance_valid(player_ref):
		return
	var prev_pos := global_position
	var dist_before := prev_pos.distance_to(player_ref.global_position)
	if not from_interior_layer and dist_before < 20.0:
		midscreen_teleport_count += 1
	offscreen_recovery_count += 1

	var p_dir := _get_player_facing()
	var offset_x := 2.8 if from_interior_layer else OFFSCREEN_JOGIN_OFFSET
	var target_x := _clamp_for_boss_arena(player_ref.global_position.x - float(p_dir) * offset_x)
	var target_z := clampf(player_ref.global_position.z - 0.10, Z_MIN, Z_MAX)
	var ref_y := 0.05 if _is_player_aerial_or_crane_high() else player_ref.global_position.y
	var ground_y := _sample_ground_y(target_x, ref_y, target_z)
	var dest := Vector3(target_x, ground_y + 0.06, target_z)
	global_position = dest
	velocity = Vector3.ZERO
	_stuck_timer = 0.0
	_vertical_gap_timer = 0.0
	_is_following_stride = true
	_last_check_pos = dest
	phase_blinked.emit(prev_pos, dest)


func _sample_ground_y(wx: float, ref_y: float, wz: float) -> float:
	var space := get_world_3d().direct_space_state if get_world_3d() != null else null
	if space != null:
		var query := PhysicsRayQueryParameters3D.create(
			Vector3(wx, ref_y + 3.2, wz),
			Vector3(wx, ref_y - 6.0, wz),
			1 | 16
		)
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			return float((hit["position"] as Vector3).y)
	return ref_y


func is_downed() -> bool:
	return state == CompanionState.DOWNED


func get_assist_cooldown_remaining() -> float:
	return _assist_cooldown


func get_assist_cooldown_max() -> float:
	return ASSIST_COOLDOWN_SEC


func get_active_bark_text() -> String:
	if _active_bark_remaining <= 0.0 or GameState.is_ui_open():
		return ""
	return _active_bark_text


func trigger_story_bark(text: String, duration: float = 4.8) -> void:
	if text.is_empty():
		return
	_active_bark_text = text
	_active_bark_remaining = duration
	_bark_timer = maxf(_bark_timer, duration + 14.0)


func take_companion_damage(amount: float, from_pos: Vector3) -> bool:
	if state == CompanionState.WAITING or state == CompanionState.DOWNED or state == CompanionState.ASSIST_DASH or amount <= 0.0:
		return false
	var dmg := amount * (0.45 if state == CompanionState.GUARD else 1.0)
	hp = maxf(0.0, hp - dmg)
	_combat_idle_timer = 0.0
	_hurt_timer = 0.20
	if _sprite_mat != null:
		_sprite_mat.set_shader_parameter("hit_flash_amount", 0.34)
		if get_tree() != null:
			get_tree().create_timer(0.08, true, false, true).timeout.connect(func() -> void:
				if is_instance_valid(self) and _sprite_mat != null:
					_sprite_mat.set_shader_parameter("hit_flash_amount", 0.0)
			)
	var kb_dir := 1.0 if global_position.x >= from_pos.x else -1.0
	velocity.x = kb_dir * 2.4
	if hp <= 0.0:
		_enter_downed_state()
	_emit_hud_status(true)
	return true


func _enter_downed_state() -> void:
	state = CompanionState.DOWNED
	_downed_timer = DOWNED_REBOOT_SEC
	_target_enemy = null
	_assist_target = null
	velocity.x = 0.0
	velocity.z = 0.0
	GameState.spawn_floating_text(global_position + Vector3(0.0, 2.0, 0.0), "KAIRO: REBOOTING...", Color("#ffae42"))
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("spawn_impact_sparks"):
		cfx.call("spawn_impact_sparks", global_position + Vector3(0.0, 1.0, 0.1), Vector3(0.0, 0.6, 0.0), Color("#ffae42"), 10, 0.9)
	_emit_hud_status(true)


func try_trigger_assist() -> bool:
	if GameState.is_ui_open() or player_ref == null or not is_instance_valid(player_ref):
		return false
	if not GameState.companion_kairo_following or state == CompanionState.WAITING:
		return false
	if state == CompanionState.DOWNED:
		GameState.push_notification("KAIRO REBOOTING (%.1fs)" % _downed_timer)
		return false
	if state == CompanionState.ASSIST_DASH:
		return false
	if _assist_cooldown > 0.0:
		GameState.push_notification("BLITZ DASH RECHARGING (%.1fs)" % _assist_cooldown)
		return false

	var target := _find_assist_target()
	if target == null:
		GameState.push_notification("KAIRO: NO HOSTILE IN RANGE")
		return false

	_assist_target = target
	_assist_cooldown = ASSIST_COOLDOWN_SEC
	_assist_elapsed = 0.0
	_assist_duration = 0.24
	_assist_hit_applied = false
	_assist_ghosts_spawned = 0
	_combat_idle_timer = 0.0

	var dx := target.global_position.x - global_position.x
	if absf(dx) < 0.25:
		dx = float(_get_player_facing())
	_assist_dir = 1 if dx >= 0.0 else -1
	_facing_dir = _assist_dir

	# If Kairo is far behind player, launch smoothly from flanking edge
	if global_position.distance_to(target.global_position) > 9.5:
		var launch_x := _clamp_for_boss_arena(target.global_position.x - float(_assist_dir) * 4.2)
		global_position = Vector3(launch_x, target.global_position.y + 0.05, clampf(target.global_position.z, Z_MIN, Z_MAX))

	_assist_start_pos = global_position
	var end_x := _clamp_for_boss_arena(target.global_position.x + float(_assist_dir) * 2.15)
	_assist_end_pos = Vector3(end_x, target.global_position.y, clampf(target.global_position.z, Z_MIN, Z_MAX))
	state = CompanionState.ASSIST_DASH

	_play_sfx("dive_dodge", -2.5, 0.06, 1.12)
	GameState.spawn_floating_text(global_position + Vector3(0.0, 2.25, 0.0), "BLITZ DISRUPTOR!", AMBER_BLITZ_COLOR)
	assist_triggered.emit(target)
	_emit_hud_status(true)
	return true


func _physics_process(delta: float) -> void:
	if player_ref == null or not is_instance_valid(player_ref):
		if get_tree() != null:
			player_ref = get_tree().get_first_node_in_group("player") as Node3D
		if player_ref == null:
			return

	if _hurt_timer > 0.0:
		_hurt_timer = maxf(0.0, _hurt_timer - delta)
	if _attack_cooldown > 0.0:
		_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if _assist_cooldown > 0.0:
		_assist_cooldown = maxf(0.0, _assist_cooldown - delta)
	if _guard_timer > 0.0:
		_guard_timer = maxf(0.0, _guard_timer - delta)
	if _recovery_cooldown > 0.0:
		_recovery_cooldown = maxf(0.0, _recovery_cooldown - delta)
	if _jump_cooldown > 0.0:
		_jump_cooldown = maxf(0.0, _jump_cooldown - delta)
	if _active_bark_remaining > 0.0:
		_active_bark_remaining = maxf(0.0, _active_bark_remaining - delta)
		if _active_bark_remaining <= 0.0:
			_active_bark_text = ""

	# Keep WAITING / FOLLOW strictly synchronized with GameState.companion_kairo_following
	if not GameState.companion_kairo_following and state != CompanionState.WAITING:
		state = CompanionState.WAITING
		_target_enemy = null
		_assist_target = null
		_is_following_stride = false
	elif GameState.companion_kairo_following and state == CompanionState.WAITING:
		state = CompanionState.FOLLOW

	if GameState.is_ui_open():
		velocity.x = move_toward(velocity.x, 0.0, FOLLOW_DECEL * delta)
		velocity.z = move_toward(velocity.z, 0.0, FOLLOW_DECEL * delta)
		if not is_on_floor():
			velocity.y = maxf(velocity.y - GRAVITY * delta, -MAX_FALL_SPEED)
		move_and_slide()
		_update_animation(delta)
		_update_contact_shadow()
		return

	if state == CompanionState.WAITING:
		_tick_waiting(delta)
		if not is_on_floor():
			velocity.y = maxf(velocity.y - GRAVITY * delta, -MAX_FALL_SPEED)
		move_and_slide()
		global_position.z = clampf(global_position.z, Z_MIN, Z_MAX)
		_update_contact_shadow()
		_update_animation(delta)
		return

	# Director Vex chamber gate synchronization: if player crossed into Vex's Reactor Chamber [320..376], enter cleanly with player!
	if _is_in_spire_boss_chamber(player_ref.global_position) and global_position.x < 319.5:
		warp_near_player(false)

	# Out-of-combat passive regeneration
	_combat_idle_timer += delta
	if state != CompanionState.DOWNED and _combat_idle_timer >= 4.0 and hp < max_hp:
		hp = minf(max_hp, hp + OUT_OF_COMBAT_REGEN * delta)

	match state:
		CompanionState.DOWNED:
			_tick_downed(delta)
		CompanionState.ASSIST_DASH:
			_tick_assist_dash(delta)
		CompanionState.COMBO_1, CompanionState.COMBO_2:
			_tick_melee_combo(delta)
		CompanionState.GUARD:
			_tick_guard(delta)
		_:
			_tick_ai_navigation_and_combat(delta)

	if state != CompanionState.ASSIST_DASH:
		if not is_on_floor():
			velocity.y = maxf(velocity.y - GRAVITY * delta, -MAX_FALL_SPEED)
		move_and_slide()
		global_position.z = clampf(global_position.z, Z_MIN, Z_MAX)
		if _is_in_spire_boss_chamber(player_ref.global_position):
			global_position.x = clampf(global_position.x, 320.2, 375.6)

		# Subtle grounded landing dust after real physical jumps
		if is_on_floor() and not _was_on_floor:
			_spawn_landing_dust(global_position)
		_was_on_floor = is_on_floor()

	_check_anti_stuck_and_catchup(delta)
	_tick_farmland_chaff_steps(delta)
	_tick_contextual_barks(delta)
	_update_contact_shadow()
	_update_animation(delta)
	_emit_hud_status(false)


func _tick_waiting(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, FOLLOW_DECEL * delta)
	velocity.z = move_toward(velocity.z, 0.0, FOLLOW_DECEL * delta)
	if player_ref != null and is_instance_valid(player_ref):
		var dx := player_ref.global_position.x - global_position.x
		if absf(dx) > 0.35 and absf(dx) < 6.5:
			_facing_dir = 1 if dx >= 0.0 else -1


func _spawn_landing_dust(world_pos: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var host: Node = get_tree().current_scene if (get_tree() != null and get_tree().current_scene != null) else get_parent()
	if host == null:
		return
	if _land_dust_mesh == null:
		_land_dust_mesh = VfxFactory.create_foot_dust_quad()
	if _land_dust_mat == null:
		_land_dust_mat = VfxFactory.get_soft_smoke_material(Color(0.76, 0.74, 0.66, 0.36))
	var dust := GPUParticles3D.new()
	dust.one_shot = true
	dust.amount = 5
	dust.lifetime = 0.28
	dust.explosiveness = 0.90
	dust.emitting = true
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(0.0, 0.55, 0.1)
	proc.spread = 76.0
	proc.initial_velocity_min = 0.7
	proc.initial_velocity_max = 1.6
	proc.gravity = Vector3(0.0, -2.0, 0.0)
	proc.scale_min = 0.45
	proc.scale_max = 0.95
	dust.process_material = proc
	dust.draw_pass_1 = _land_dust_mesh
	dust.material_override = _land_dust_mat
	host.add_child(dust)
	dust.global_position = world_pos + Vector3(0.0, 0.06, 0.05)
	get_tree().create_timer(0.45, true, false, true).timeout.connect(dust.queue_free)


func _tick_farmland_chaff_steps(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _farmland_step_cd > 0.0:
		_farmland_step_cd = maxf(0.0, _farmland_step_cd - delta)
		return
	if GameState.in_interior or global_position.x >= -34.0 or global_position.y <= -1.5 or not is_on_floor():
		return
	var spd := Vector2(velocity.x, velocity.z).length()
	if spd < 1.3:
		return
	_farmland_step_cd = clampf(2.25 / spd, 0.32, 0.48)
	var host: Node = get_tree().current_scene if (get_tree() != null and get_tree().current_scene != null) else get_parent()
	if host == null:
		return
	if _farmland_chaff_mesh == null:
		_farmland_chaff_mesh = QuadMesh.new()
		_farmland_chaff_mesh.size = Vector2(0.095, 0.034)
	if _farmland_chaff_mat == null:
		_farmland_chaff_mat = StandardMaterial3D.new()
		_farmland_chaff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_farmland_chaff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_farmland_chaff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_farmland_chaff_mat.albedo_color = Color(0.98, 0.80, 0.34, 0.84)
	var chaff := GPUParticles3D.new()
	chaff.one_shot = true
	chaff.amount = 4
	chaff.lifetime = 0.46
	chaff.explosiveness = 0.88
	chaff.emitting = true
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(-float(_facing_dir) * 0.5, 0.85, 0.08)
	proc.spread = 58.0
	proc.initial_velocity_min = 0.9
	proc.initial_velocity_max = 2.0
	proc.gravity = Vector3(0.45, -2.2, 0.0)
	proc.angle_min = -180.0
	proc.angle_max = 180.0
	proc.scale_min = 0.6
	proc.scale_max = 1.2
	chaff.process_material = proc
	chaff.draw_pass_1 = _farmland_chaff_mesh
	chaff.material_override = _farmland_chaff_mat
	host.add_child(chaff)
	chaff.global_position = global_position + Vector3(0.0, 0.10, 0.06)
	get_tree().create_timer(0.62, true, false, true).timeout.connect(chaff.queue_free)


func _tick_downed(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
	_downed_timer = maxf(0.0, _downed_timer - delta)
	if _downed_timer <= 0.0:
		hp = max_hp * 0.75
		state = CompanionState.FOLLOW
		GameState.spawn_floating_text(global_position + Vector3(0.0, 2.0, 0.0), "KAIRO: BACK ONLINE!", Color("#7af5e8"))
		_emit_hud_status(true)


func _tick_guard(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
	if _guard_timer <= 0.0:
		state = CompanionState.FOLLOW


func _tick_assist_dash(delta: float) -> void:
	_assist_elapsed += delta
	var t := clampf(_assist_elapsed / maxf(0.05, _assist_duration), 0.0, 1.0)
	var ease_t := 1.0 - pow(1.0 - t, 2.2)

	if _assist_target != null and is_instance_valid(_assist_target) and _is_enemy_alive(_assist_target):
		_assist_end_pos.x = _clamp_for_boss_arena(_assist_target.global_position.x + float(_assist_dir) * 2.15)
		_assist_end_pos.y = _assist_target.global_position.y
		_assist_end_pos.z = clampf(_assist_target.global_position.z, Z_MIN, Z_MAX)

	global_position = _assist_start_pos.lerp(_assist_end_pos, ease_t)
	velocity = Vector3.ZERO

	var ghost_marks := [0.08, 0.30, 0.55, 0.78]
	while _assist_ghosts_spawned < ghost_marks.size() and t >= float(ghost_marks[_assist_ghosts_spawned]):
		_spawn_amber_afterimage(global_position, _assist_ghosts_spawned)
		_assist_ghosts_spawned += 1

	if not _assist_hit_applied and t >= 0.45:
		_assist_hit_applied = true
		_apply_assist_dash_impact()

	if t >= 1.0:
		state = CompanionState.FOLLOW
		_attack_cooldown = 0.55
		_assist_target = null


func _apply_assist_dash_impact() -> void:
	var target := _assist_target
	if target == null or not is_instance_valid(target) or not _is_enemy_alive(target):
		return
	var is_boss := target is EnemyBoss
	var dmg := ASSIST_DAMAGE * (0.75 if is_boss else 1.0)
	var hit_pos := target.global_position + Vector3(0.0, 1.08, 0.12)

	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null:
		if cfx.has_method("spawn_melee_slash_arc"):
			cfx.call("spawn_melee_slash_arc", hit_pos, _assist_dir, 2, false, AMBER_BLITZ_COLOR, 1.42)
		if cfx.has_method("spawn_impact_sparks"):
			cfx.call("spawn_impact_sparks", hit_pos, Vector3(float(_assist_dir), 0.35, 0.0), AMBER_BLITZ_COLOR, 18, 1.15)
		if cfx.has_method("trigger_melee_hitstop"):
			cfx.call("trigger_melee_hitstop", false)
		if cfx.has_method("request_shake"):
			cfx.call("request_shake", 0.18, Vector2(float(_assist_dir), 0.14))

	_play_sfx("melee_hit_heavy", -2.5, 0.05, 1.12)
	if target.has_method("shatter_hardlight_shield"):
		target.call("shatter_hardlight_shield", "KAIRO BLITZ SHATTER!")
	if target.has_method("receive_player_hit"):
		target.call("receive_player_hit", dmg, global_position, Vector3(float(_assist_dir) * 3.8, 1.2, 0.0), {"kind": "blitz", "guard_break": true})
	if target.has_method("trigger_stagger_window"):
		target.call("trigger_stagger_window", ASSIST_STAGGER_SEC, "DISRUPTED!", true)
	GameState.spawn_floating_text(target.global_position + Vector3(0.0, 1.95, 0.0), "KAIRO -%d" % int(round(dmg)), AMBER_BLITZ_COLOR)


func _tick_melee_combo(delta: float) -> void:
	_state_timer = maxf(0.0, _state_timer - delta)
	# Track target softly if enemy is sliding from knockback so Kairo doesn't whiff follow-ups
	if not _combo_hit_applied and _target_enemy != null and is_instance_valid(_target_enemy) and _is_enemy_alive(_target_enemy):
		var gap_x := _target_enemy.global_position.x - global_position.x
		var abs_gap := absf(gap_x)
		if abs_gap > 1.55 and abs_gap < 4.25:
			var chase_dir := 1.0 if gap_x >= 0.0 else -1.0
			_combo_step_dir = int(chase_dir)
			_facing_dir = _combo_step_dir
			velocity.x = move_toward(velocity.x, chase_dir * clampf(abs_gap * 3.8, 5.2, 10.2), 28.0 * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 16.0 * delta)

	if not _combo_hit_applied and _state_timer <= 0.14:
		_combo_hit_applied = true
		var is_second := (state == CompanionState.COMBO_2)
		_apply_companion_combo_hit(is_second)

	if _state_timer <= 0.0:
		if state == CompanionState.COMBO_1 and _target_enemy != null and is_instance_valid(_target_enemy) and _is_enemy_alive(_target_enemy):
			var dist_x := absf(_target_enemy.global_position.x - global_position.x)
			if dist_x <= 4.10:
				state = CompanionState.COMBO_2
				_state_timer = 0.24
				_combo_hit_applied = false
				_combo_step_dir = 1 if _target_enemy.global_position.x >= global_position.x else -1
				_facing_dir = _combo_step_dir
				var follow_spd := clampf(maxf(5.2, dist_x * 3.4), 5.2, 10.6)
				velocity.x = float(_combo_step_dir) * follow_spd
				_play_sfx("melee_swing_light", -6.5, 0.06, 1.14)
				return
		state = CompanionState.FOLLOW
		_attack_cooldown = 0.85


func _apply_companion_combo_hit(is_second: bool) -> void:
	var target := _target_enemy
	if target == null or not is_instance_valid(target) or not _is_enemy_alive(target):
		return
	var dpos := target.global_position - global_position
	# Generous vertical & knockback reach so Kairo connects on uppercut/push-kick follow-ups
	if absf(dpos.x) > 2.90 or absf(dpos.y) > 2.35 or absf(dpos.z) > 1.70:
		return

	var is_boss := target is EnemyBoss
	var base_dmg := COMBO_2_DAMAGE if is_second else COMBO_1_DAMAGE
	var dmg := base_dmg * (0.72 if is_boss else 1.0)
	var arc_pos := global_position + Vector3(float(_combo_step_dir) * 0.45, 1.02, 0.08)

	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null:
		if cfx.has_method("spawn_melee_slash_arc"):
			cfx.call("spawn_melee_slash_arc", arc_pos, _combo_step_dir, 1 if is_second else 0, false, AMBER_SLASH_COLOR, 0.94)
		if cfx.has_method("spawn_impact_sparks"):
			cfx.call("spawn_impact_sparks", target.global_position + Vector3(0.0, 1.02, 0.10), Vector3(float(_combo_step_dir), 0.28, 0.0), AMBER_SLASH_COLOR, 8, 0.85)

	_play_sfx("melee_hit_light", -6.5, 0.06, 1.10 if is_second else 1.02)
	if target.has_method("receive_player_hit"):
		target.call("receive_player_hit", dmg, global_position, Vector3(float(_combo_step_dir) * 1.6, 0.5, 0.0), {"kind": "kairo", "guard_break": false})
	GameState.spawn_floating_text(target.global_position + Vector3(0.0, 1.78, 0.0), "-%d" % int(round(dmg)), AMBER_SLASH_COLOR)


func _tick_ai_navigation_and_combat(delta: float) -> void:
	var combat_target := _pick_flank_combat_target()
	_target_enemy = combat_target

	# Check if a nearby enemy is winding up an attack right on Kairo -> raise tanto guard briefly
	if combat_target != null and absf(combat_target.global_position.x - global_position.x) <= 2.35:
		var est: Variant = combat_target.get("state")
		if est is int and (int(est) == EnemyBase.AIState.TELEGRAPH_YELLOW or int(est) == EnemyBase.AIState.TELEGRAPH_RED):
			if _guard_timer <= 0.0 and _attack_cooldown > 0.15:
				state = CompanionState.GUARD
				_guard_timer = 0.36
				_facing_dir = 1 if combat_target.global_position.x >= global_position.x else -1
				velocity.x = 0.0
				return

	if combat_target != null and player_ref.global_position.distance_to(global_position) < 13.5:
		_combat_idle_timer = 0.0
		_is_following_stride = false
		state = CompanionState.ENGAGE_MOVE
		# Flank on the opposite X side of the enemy from the player so we never crowd the player's parry sightline
		var player_side := -1.0 if player_ref.global_position.x <= combat_target.global_position.x else 1.0
		var flank_side := -player_side
		var desired_x := _clamp_for_boss_arena(combat_target.global_position.x + flank_side * 1.48)
		var desired_z := clampf(combat_target.global_position.z, Z_MIN, Z_MAX)
		var dx_slot := desired_x - global_position.x
		var dx_enemy := combat_target.global_position.x - global_position.x
		var dz_enemy := desired_z - global_position.z

		if absf(dx_enemy) <= 2.15 and absf(dz_enemy) <= 1.25 and _attack_cooldown <= 0.0:
			state = CompanionState.COMBO_1
			_state_timer = 0.24
			_combo_hit_applied = false
			_combo_step_dir = 1 if dx_enemy >= 0.0 else -1
			_facing_dir = _combo_step_dir
			velocity.x = float(_combo_step_dir) * 4.5
			velocity.z = 0.0
			_play_sfx("melee_swing_light", -6.8, 0.06, 1.04)
			return

		var move_dir := 1 if dx_slot >= 0.0 else -1
		if absf(dx_slot) > 0.28:
			_facing_dir = move_dir
			var spd := JOG_SPEED if absf(dx_slot) > 4.2 else COMBAT_MOVE_SPEED
			velocity.x = move_toward(velocity.x, float(move_dir) * spd, 22.0 * delta)
		else:
			_facing_dir = 1 if dx_enemy >= 0.0 else -1
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, clampf(dz_enemy * 3.2, -DEPTH_MAX_SPEED, DEPTH_MAX_SPEED), 16.0 * delta)
		return

	# =========================================================================
	# NATURAL HUMAN GROUNDED FOLLOW LOCOMOTION (ZERO MAGNET ORBIT / JITTER!)
	# =========================================================================
	state = CompanionState.FOLLOW
	var p_pos := player_ref.global_position
	var p_dir := _get_player_facing()
	var p_vel_x := (player_ref as CharacterBody3D).velocity.x if player_ref is CharacterBody3D else 0.0
	var player_running := absf(p_vel_x) > 1.15

	var dx_player := p_pos.x - global_position.x
	var dist_x := absf(dx_player)
	var dy := p_pos.y - global_position.y
	var player_aerial_high := _is_player_aerial_or_crane_high()

	# Hysteresis deadzone (2.25m .. 3.40m) anchored to Kairo's current side when player is idle
	# so turning in place or micro-stepping NEVER causes magnetic orbiting!
	if not _is_following_stride:
		if dist_x > FOLLOW_START_DIST or ((not player_aerial_high) and absf(dy) > 1.15 and dist_x > 1.65):
			_is_following_stride = true
	else:
		if dist_x <= FOLLOW_STOP_DIST and (player_aerial_high or absf(dy) <= 0.95) and not player_running:
			_is_following_stride = false

	# Ideal Z tracks player softly, with smart stair-lane centering on Safehouse west stairs (X=-34.5..-26.8)
	var ideal_z := clampf(p_pos.z - 0.14, Z_MIN, Z_MAX)
	var on_west_stair_zone := _is_in_main_scene() and global_position.x >= -34.8 and global_position.x <= -26.8 and (absf(dy) > 0.55 or (global_position.y > 0.30 and global_position.y < 3.90))
	if on_west_stair_zone:
		ideal_z = -1.26

	if _is_following_stride:
		_crowd_timer = 0.0
		var target_x: float
		if player_running:
			var travel_dir := 1.0 if p_vel_x > 0.0 else -1.0
			target_x = _clamp_for_boss_arena(p_pos.x - travel_dir * 2.40)
		else:
			# Stay calmly on the side Kairo is approaching from (no magnetic wrap-around!)
			var my_side := -1.0 if global_position.x <= p_pos.x else 1.0
			target_x = _clamp_for_boss_arena(p_pos.x + my_side * 2.35)

		var dx_slot := target_x - global_position.x
		var gap_x := absf(dx_slot)
		if gap_x > 0.22:
			var move_dir := 1 if dx_slot >= 0.0 else -1
			_facing_dir = move_dir
			# Smooth walk -> jog -> sprint progression with human inertia
			var desired_spd := WALK_SPEED
			if dist_x > JOG_TO_SPRINT_DIST:
				desired_spd = SPRINT_SPEED
			elif dist_x > WALK_TO_JOG_DIST:
				var jt := clampf((dist_x - WALK_TO_JOG_DIST) / (JOG_TO_SPRINT_DIST - WALK_TO_JOG_DIST), 0.0, 1.0)
				desired_spd = lerpf(WALK_SPEED, JOG_SPEED, jt)
			elif gap_x < 1.05 and not player_running:
				desired_spd = lerpf(1.4, WALK_SPEED, clampf(gap_x / 1.05, 0.0, 1.0))
			velocity.x = move_toward(velocity.x, float(move_dir) * desired_spd, FOLLOW_ACCEL * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, FOLLOW_DECEL * delta)
			if not player_running:
				_is_following_stride = false

		# Real physical jump over small ledges/steps (0.45m..2.0m) or wall snags
		if is_on_floor() and _jump_cooldown <= 0.0 and not on_west_stair_zone and not player_aerial_high:
			var hit_step := is_on_wall() and absf(velocity.x) > 0.8
			var need_hop := (dy > 0.55 and dy < 2.05 and dist_x < 3.6 and absf(velocity.x) > 0.5)
			if hit_step or need_hop:
				velocity.y = LEDGE_JUMP_VEL
				_jump_cooldown = 0.65
	else:
		# Relaxed personal-space check ONLY if literally standing on Vex's exact boots while idle
		if dist_x < PERSONAL_SPACE_MIN and not player_running:
			_crowd_timer += delta
			if _crowd_timer > 0.45:
				var step_dir := -p_dir if absf(dx_player) < 0.12 else (-1 if dx_player > 0.0 else 1)
				velocity.x = move_toward(velocity.x, float(step_dir) * 1.9, FOLLOW_ACCEL * delta)
			else:
				velocity.x = move_toward(velocity.x, 0.0, FOLLOW_DECEL * delta)
		else:
			_crowd_timer = 0.0
			velocity.x = move_toward(velocity.x, 0.0, FOLLOW_DECEL * delta)
			# Calmly face same direction as player once planted
			if absf(velocity.x) < 0.25:
				_facing_dir = p_dir

	var dz := ideal_z - global_position.z
	if absf(dz) > (0.10 if on_west_stair_zone else 0.28):
		var z_spd := clampf(dz * 2.8, -DEPTH_MAX_SPEED, DEPTH_MAX_SPEED)
		velocity.z = move_toward(velocity.z, z_spd, DEPTH_ACCEL * delta)
	else:
		velocity.z = move_toward(velocity.z, 0.0, FOLLOW_DECEL * delta)


func _is_player_aerial_or_crane_high() -> bool:
	if player_ref == null or not is_instance_valid(player_ref):
		return false
	if player_ref.has_method("is_swinging") and bool(player_ref.call("is_swinging")):
		return true
	if player_ref.has_method("is_climbing") and bool(player_ref.call("is_climbing")) and player_ref.global_position.y > 2.4:
		return true
	if _resolve_zone_key() == "district_07" and player_ref.global_position.y > 4.5 and global_position.y < 4.0:
		return true
	if player_ref is CharacterBody3D and not (player_ref as CharacterBody3D).is_on_floor() and (player_ref.global_position.y - global_position.y) > 3.6:
		return true
	return false


func _check_anti_stuck_and_catchup(delta: float) -> void:
	if player_ref == null or not is_instance_valid(player_ref) or state == CompanionState.ASSIST_DASH or state == CompanionState.WAITING:
		return

	var dist_3d := global_position.distance_to(player_ref.global_position)
	var dist_x := absf(player_ref.global_position.x - global_position.x)
	var dy := absf(player_ref.global_position.y - global_position.y)
	var player_aerial_high := _is_player_aerial_or_crane_high()

	# While Vex is climbing towering harbor cranes or swinging high in the air, NEVER teleport Kairo
	# mid-screen into the sky — keep Kairo grounded on the pier below and regroup smoothly once Vex lands!
	if player_aerial_high:
		if dist_x > OFFSCREEN_RECOVERY_DIST + 8.0 and _recovery_cooldown <= 0.0:
			_recovery_cooldown = 2.6
			_recover_from_offscreen(false)
		_stuck_timer = 0.0
		_last_check_pos = global_position
		return

	# 1. Separate interior world layer (Bunker Y=-5.5, Clinic Y=-22, T-Mart Y=-36 — strictly below ground/interior!)
	var across_interior_layer := GameState.in_interior or player_ref.global_position.y < -2.0 or global_position.y < -2.0
	if across_interior_layer and dy >= INTERIOR_LAYER_GAP_Y and _recovery_cooldown <= 0.0:
		_recovery_cooldown = 1.6
		_recover_from_offscreen(true)
		return

	# 2. Strictly off-screen stranded distance recovery (> 28m away — NEVER fires when visible on screen!)
	if dist_3d > OFFSCREEN_RECOVERY_DIST and _recovery_cooldown <= 0.0:
		_recovery_cooldown = 2.0
		_recover_from_offscreen(false)
		return

	# 3. Physically blocked off-screen for > 4.6s (strictly requires dist_3d > 20m!)
	var trying_to_move := _is_following_stride and dist_3d > OFFSCREEN_STUCK_MIN_DIST
	if trying_to_move:
		var moved := global_position.distance_to(_last_check_pos)
		if moved < 0.05 * delta * 60.0 * 0.06:
			_stuck_timer += delta
		else:
			_stuck_timer = maxf(0.0, _stuck_timer - delta * 2.0)
		if _stuck_timer >= OFFSCREEN_STUCK_TIME and _recovery_cooldown <= 0.0:
			_recovery_cooldown = 2.2
			_recover_from_offscreen(false)
			return
	else:
		_stuck_timer = 0.0
	_last_check_pos = global_position


func _is_in_main_scene() -> bool:
	if get_tree() == null or get_tree().current_scene == null:
		return false
	return str(get_tree().current_scene.scene_file_path).to_lower().ends_with("main.tscn")


func _pick_flank_combat_target() -> Node3D:
	if get_tree() == null or player_ref == null:
		return null
	var candidates: Array[Dictionary] = []
	for node in get_tree().get_nodes_in_group("enemies"):
		var en := node as Node3D
		if en == null or not is_instance_valid(en) or not _is_enemy_alive(en):
			continue
		if absf(en.global_position.y - player_ref.global_position.y) > 3.2:
			continue
		var d_player := en.global_position.distance_to(player_ref.global_position)
		if d_player > 13.5:
			continue
		var est: Variant = en.get("state")
		var is_aggro := (est is int and int(est) != EnemyBase.AIState.PATROL and int(est) != EnemyBase.AIState.DEAD)
		if not is_aggro and d_player > 6.5:
			continue
		# Skip aerial drones floating high above melee reach unless stunned low
		if en is EnemyDrone and (en.global_position.y - global_position.y) > 1.75:
			continue
		candidates.append({"node": en, "d_player": d_player, "d_kairo": en.global_position.distance_to(global_position)})

	if candidates.is_empty():
		return null
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d_player"]) < float(b["d_player"]))

	# Prioritize secondary flanking threat when 2+ enemies are aggroed so Kairo never blocks the player's primary parry duel
	if candidates.size() >= 2:
		return candidates[1]["node"] as Node3D
	return candidates[0]["node"] as Node3D


func _find_assist_target() -> Node3D:
	if get_tree() == null or player_ref == null:
		return null
	var p_dir := _get_player_facing()
	var best: Node3D = null
	var best_score := INF
	for node in get_tree().get_nodes_in_group("enemies"):
		var en := node as Node3D
		if en == null or not is_instance_valid(en) or not _is_enemy_alive(en):
			continue
		if absf(en.global_position.y - player_ref.global_position.y) > 3.6:
			continue
		var d_p := en.global_position.distance_to(player_ref.global_position)
		if d_p > ASSIST_RANGE_M:
			continue
		var score := d_p
		var est: Variant = en.get("state")
		if est is int and int(est) != EnemyBase.AIState.PATROL:
			score -= 3.0
		var dx := en.global_position.x - player_ref.global_position.x
		if dx * float(p_dir) >= -0.5:
			score -= 1.8
		if score < best_score:
			best_score = score
			best = en
	return best


func _is_enemy_alive(en: Node3D) -> bool:
	if en == null or not is_instance_valid(en):
		return false
	if en.has_method("is_alive"):
		return bool(en.call("is_alive"))
	return true


func _get_player_facing() -> int:
	if player_ref != null and is_instance_valid(player_ref):
		var fd: Variant = player_ref.get("_facing_dir")
		if fd is int and int(fd) != 0:
			return int(fd)
	return 1


func _is_in_spire_boss_chamber(pos: Vector3) -> bool:
	if get_tree() == null or get_tree().current_scene == null:
		return false
	var sc_path := str(get_tree().current_scene.scene_file_path)
	return sc_path.ends_with("syndicate_spire.tscn") and pos.x >= 316.0


func _clamp_for_boss_arena(x_val: float) -> float:
	if player_ref != null and _is_in_spire_boss_chamber(player_ref.global_position):
		return clampf(x_val, 320.4, 375.4)
	return x_val


func _tick_contextual_barks(delta: float) -> void:
	# Trigger an evocative one-shot bark the first time Kairo steps into the golden wheat fields
	var zone_key := _resolve_zone_key()
	if zone_key == "outskirts_farmland" and not _outskirts_sun_bark_triggered and _active_bark_remaining <= 0.0:
		_outskirts_sun_bark_triggered = true
		trigger_story_bark("Haven't seen real sunlight like this in ten years...", 4.6)
		return
	if state != CompanionState.FOLLOW or _combat_idle_timer < 6.0 or _active_bark_remaining > 0.0:
		return
	_bark_timer -= delta
	if _bark_timer > 0.0:
		return
	_bark_timer = randf_range(28.0, 42.0)
	var lines: Array = ZONE_BARKS.get(zone_key, ZONE_BARKS["main"])
	if lines.is_empty():
		return
	_active_bark_text = str(lines[_bark_idx % lines.size()])
	_bark_idx += 1
	_active_bark_remaining = 4.2


func _resolve_zone_key() -> String:
	if get_tree() != null and get_tree().current_scene != null:
		var p := str(get_tree().current_scene.scene_file_path)
		if p.ends_with("district_07.tscn"):
			return "district_07"
		if p.ends_with("syndicate_spire.tscn"):
			return "syndicate_spire"
		if p.ends_with("eden_sanctuary.tscn"):
			return "eden_sanctuary"
	if global_position.x < -42.0 and global_position.y > -2.0:
		return "outskirts_farmland"
	return "main"


func _update_contact_shadow() -> void:
	if _contact_shadow == null:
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


func _update_animation(delta: float) -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	_sprite.flip_h = _facing_dir < 0
	var horiz_spd := Vector2(velocity.x, velocity.z).length()
	var target_tilt := 0.0
	if state == CompanionState.ASSIST_DASH:
		target_tilt = -16.0 * float(_facing_dir)
	elif state == CompanionState.COMBO_1 or state == CompanionState.COMBO_2:
		target_tilt = -8.0 * float(_facing_dir)
	elif horiz_spd > 4.2 and is_on_floor():
		target_tilt = -4.0 * float(_facing_dir)
	_sprite.rotation_degrees.z = lerpf(_sprite.rotation_degrees.z, target_tilt, 1.0 - exp(-16.0 * delta))

	var target_anim := "idle"
	var target_speed_scale := 1.0
	if state == CompanionState.DOWNED:
		target_anim = "downed_recover"
	elif state == CompanionState.ASSIST_DASH:
		target_anim = "assist_dash"
	elif _hurt_timer > 0.0:
		target_anim = "hurt"
	elif state == CompanionState.GUARD:
		target_anim = "guard"
	elif state == CompanionState.COMBO_1:
		target_anim = "attack_1"
	elif state == CompanionState.COMBO_2:
		target_anim = "attack_2"
	elif horiz_spd > 0.45:
		target_anim = "run"
		# Match stride cadence naturally from calm walk -> jog -> sprint
		target_speed_scale = clampf(horiz_spd / 5.4, 0.65, 1.24)

	_sprite.speed_scale = target_speed_scale
	if _sprite.sprite_frames.has_animation(target_anim):
		if _sprite.animation != target_anim:
			_sprite.play(target_anim)
			if target_anim == "downed_recover":
				_sprite.frame = 0
		elif target_anim == "downed_recover":
			if _downed_timer > 1.2 and _sprite.frame >= 3:
				_sprite.frame = 2


func _spawn_amber_afterimage(world_pos: Vector3, idx: int) -> void:
	if DisplayServer.get_name() == "headless" or _sprite == null or _sprite.sprite_frames == null:
		return
	var host: Node = get_tree().current_scene if (get_tree() != null and get_tree().current_scene != null) else get_parent()
	if host == null:
		return
	var anim := _sprite.animation
	if not _sprite.sprite_frames.has_animation(anim):
		anim = "assist_dash" if _sprite.sprite_frames.has_animation("assist_dash") else "idle"
	var fcount := _sprite.sprite_frames.get_frame_count(anim)
	if fcount <= 0:
		return
	var tex := _sprite.sprite_frames.get_frame_texture(anim, clampi(_sprite.frame, 0, fcount - 1))
	if tex == null:
		return

	var ghost := Sprite3D.new()
	ghost.name = "KairoAfterimage_%d" % idx
	ghost.add_to_group("combat_vfx")
	ghost.texture = tex
	ghost.pixel_size = _sprite.pixel_size
	ghost.flip_h = _sprite.flip_h
	ghost.shaded = false
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ghost.modulate = Color(1.0, 0.78, 0.32, 0.46)
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("create_amber_afterimage_material"):
		ghost.material_override = cfx.call("create_amber_afterimage_material", tex, 0.46)
	host.add_child(ghost)
	ghost.global_position = world_pos + Vector3(0.0, _sprite.position.y, -0.05 - float(idx) * 0.015)

	if cfx != null and cfx.has_method("register_fade_ghost"):
		cfx.call("register_fade_ghost", ghost, 0.46, 0.24)
	else:
		var tw := ghost.create_tween()
		tw.tween_property(ghost, "modulate:a", 0.0, 0.24)
		tw.finished.connect(ghost.queue_free)


func _play_sfx(sfx_id: String, vol_db: float = -4.0, jitter: float = 0.06, pitch: float = 1.0) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", sfx_id, vol_db, jitter, pitch)


func _emit_hud_status(force: bool) -> void:
	var key := "%d_%d_%d_%d_%d" % [
		int(round(hp)),
		int(state == CompanionState.DOWNED),
		int(ceil(_downed_timer * 10.0)),
		int(ceil(_assist_cooldown * 10.0)),
		int(GameState.companion_kairo_following)
	]
	if not force and key == _last_hud_emit_key:
		return
	_last_hud_emit_key = key
	GameState.companion_status_changed.emit(hp, max_hp, state == CompanionState.DOWNED, _downed_timer, _assist_cooldown, ASSIST_COOLDOWN_SEC)
