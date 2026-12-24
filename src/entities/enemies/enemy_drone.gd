class_name EnemyDrone
extends EnemyBase

## Hovering security drone using AnimatedSprite3D + HackableComponent (Q)
## and telegraphed Red unblockable laser bursts.

var hackable: HackableComponent

var _hover_base_y: float = 2.5
var _hover_time: float = 0.0
var _shadow_ray: RayCast3D
var _aim_sightline: MeshInstance3D = null
var _aim_sightline_mat: StandardMaterial3D = null
var _aim_locked_target: Vector3 = Vector3.ZERO
var _aim_lock_active: bool = false


const VALID_DRONE_ARCHETYPES: Array[String] = [
	"security_drone",
	"spirit_wisp",
	"d07_industrial_drone",
	"spire_sentry_drone",
]


func _ready() -> void:
	if not VALID_DRONE_ARCHETYPES.has(enemy_archetype):
		enemy_archetype = "security_drone"
	var is_wisp := (enemy_archetype == "spirit_wisp")
	var is_d07 := (enemy_archetype == "d07_industrial_drone")
	var is_spire := (enemy_archetype == "spire_sentry_drone")
	if is_spire:
		max_hp = 64.0
		if enemy_title.is_empty():
			enemy_title = "AEGIS SENTRY ORB"
	elif is_d07:
		max_hp = 58.0
		if enemy_title.is_empty():
			enemy_title = "INDUSTRIAL WELDER DRONE"
	elif is_wisp:
		max_hp = 56.0
		if enemy_title.is_empty():
			enemy_title = "SPIRIT LANTERN"
	else:
		max_hp = 52.0
		if enemy_title.is_empty():
			enemy_title = "RECON DRONE"
	move_speed = 2.85 if is_spire else 2.6
	detect_range = 12.5
	attack_range = 7.5
	scrap_drop = 15 if is_spire else (14 if is_d07 else 12)
	super._ready()
	_hover_base_y = global_position.y

	var rim_col := Color("#8ceeff")
	if is_wisp:
		rim_col = Color("#ffdb8c")
	elif is_d07:
		rim_col = Color("#ffbe5c")
	elif is_spire:
		rim_col = Color("#6cf4ff")

	if _sprite != null:
		_configure_sprite_for_frames(
			PixelArtFactory.get_enemy_frames(enemy_archetype),
			PixelArtFactory.get_enemy_pixel_size(enemy_archetype),
			PixelArtFactory.get_enemy_sprite_height(enemy_archetype),
			0.36, 0.18, rim_col
		)
		_sprite.position = Vector3(0.0, 0.58 if (is_wisp or is_d07 or is_spire) else 0.55, 0.0)

	_shadow_ray = RayCast3D.new()
	_shadow_ray.name = "DroneShadowRay"
	_shadow_ray.target_position = Vector3(0.0, -6.5, 0.0)
	_shadow_ray.collision_mask = 1 | 16
	add_child(_shadow_ray)

	if _telegraph_sprite != null:
		_telegraph_y = 1.48 if is_wisp else (1.36 if (is_d07 or is_spire) else 1.35)
		_telegraph_sprite.position = Vector3(0.0, _telegraph_y, 0.12)

	add_to_group("hackables")
	hackable = HackableComponent.new()
	hackable.name = "HackableComponent"
	hackable.ram_cost = 1
	if is_wisp:
		hackable.action_label = "DISRUPT SPIRIT LANTERN"
	elif is_d07:
		hackable.action_label = "DISRUPT WELDER DRONE"
	elif is_spire:
		hackable.action_label = "HACK SENTRY ORB"
	else:
		hackable.action_label = "DISABLE DRONE"
	hackable.one_shot = false
	hackable.reset_cooldown = 7.0
	add_child(hackable)
	hackable.hacked.connect(_on_drone_hacked)


func _setup_collision() -> void:
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.42
	col.shape = sph
	col.position = Vector3(0.0, 0.5, 0.0)
	add_child(col)


func _apply_gravity_and_move(_delta: float) -> void:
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


func get_hack_prompt_text() -> String:
	if not is_alive() or hackable == null:
		return ""
	return hackable.get_prompt()


func try_hack(actor: Node3D) -> bool:
	if not is_alive() or hackable == null:
		return false
	return hackable.try_hack(actor)


func _can_enter_distance_sleep() -> bool:
	return state == AIState.PATROL and _hurt_timer <= 0.0 and _attack_anim_timer <= 0.0 and _active_projectiles.is_empty() and not _aim_lock_active


func _enter_distance_sleep() -> void:
	super._enter_distance_sleep()
	if _shadow_ray != null:
		_shadow_ray.enabled = false


func _wake_from_distance_sleep() -> void:
	super._wake_from_distance_sleep()
	if _shadow_ray != null:
		_shadow_ray.enabled = true


func _on_drone_hacked(_by: Node3D) -> void:
	if _is_sleeping:
		_wake_from_distance_sleep()
	_clear_aim_sightline()
	state = AIState.STUNNED
	_state_timer = 4.0
	health.apply_stun(4.0)
	_show_telegraph(PixelArtFactory.get_icon_stun_stars())
	if enemy_archetype == "spirit_wisp":
		GameState.spawn_floating_text(global_position + Vector3(0, 1.3, 0), "WARD BROKEN", Color("#b88cff"))
		GameState.push_notification("SPIRIT LANTERN DISRUPTED — VULNERABLE!")
	elif enemy_archetype == "d07_industrial_drone":
		GameState.spawn_floating_text(global_position + Vector3(0, 1.3, 0), "ARC OVERLOAD", Color("#ffbe5c"))
		GameState.push_notification("INDUSTRIAL WELDER DRONE SHORT-CIRCUITED — VULNERABLE!")
	elif enemy_archetype == "spire_sentry_drone":
		GameState.spawn_floating_text(global_position + Vector3(0, 1.3, 0), "AEGIS BYPASS", Color("#5ce8ff"))
		GameState.push_notification("AEGIS SENTRY ORB DISABLED — VULNERABLE!")
	else:
		GameState.spawn_floating_text(global_position + Vector3(0, 1.3, 0), "EMP STUN", Color("#4ecdc4"))
		GameState.push_notification("DRONE SHORT-CIRCUITED — VULNERABLE!")


func _update_ai(delta: float) -> void:
	_hover_time += delta
	var target_hover_y := _hover_base_y + sin(_hover_time * 2.4) * 0.25

	if state == AIState.STUNNED:
		velocity = Vector3(move_toward(velocity.x, 0.0, 8.0 * delta), (_hover_base_y - 0.8 - global_position.y) * 3.0, 0.0)
		_state_timer -= delta
		if _state_timer <= 0.0:
			_hide_telegraph()
			state = AIState.CHASE if _is_target_within_aggro_leash(3.0, MAX_AGGRO_DISTANCE) else AIState.PATROL
		return

	velocity.y = (target_hover_y - global_position.y) * 4.0

	if state == AIState.RECOVER:
		velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
		_state_timer -= delta
		if _state_timer <= 0.0:
			state = AIState.CHASE if _is_target_within_aggro_leash(3.0, MAX_AGGRO_DISTANCE) else AIState.PATROL
		return

	var safe_npc := _should_yield_for_npc_safe_zone()
	if safe_npc != null:
		_clear_aim_sightline()
		_retreat_to_patrol_leash(delta, safe_npc)
		return

	if state == AIState.TELEGRAPH_RED:
		if not _is_target_within_aggro_leash(3.5, MAX_AGGRO_DISTANCE):
			_clear_aim_sightline()
			_hide_telegraph()
			state = AIState.PATROL
			return
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		_state_timer -= delta
		if enemy_archetype == "spire_sentry_drone":
			_update_aim_sightline()
		if _state_timer <= 0.0:
			_clear_aim_sightline()
			_fire_laser_burst()
		return
	elif _aim_lock_active:
		_clear_aim_sightline()

	var has_player := _is_target_within_aggro_leash(3.0, MAX_AGGRO_DISTANCE)
	if has_player:
		var dx := _player_ref.global_position.x - global_position.x
		var adx := absf(dx)
		var ady := absf(_player_ref.global_position.y - global_position.y)
		if adx <= detect_range and ady <= 3.0:
			_facing_dir = 1 if dx >= 0.0 else -1
			if adx <= attack_range:
				state = AIState.TELEGRAPH_RED
				_state_timer = 0.65 if enemy_archetype == "spire_sentry_drone" else 0.60
				if enemy_archetype == "spire_sentry_drone" and _player_ref != null and is_instance_valid(_player_ref):
					_aim_locked_target = _player_ref.global_position + Vector3(0.0, 1.0, 0.0)
					_aim_lock_active = true
					_update_aim_sightline()
				_show_telegraph(PixelArtFactory.get_icon_red_bolt())
				GameState.start_combat_tutorial("dodge")
			else:
				if state != AIState.CHASE:
					var tm := get_node_or_null("/root/TutorialManager")
					if tm != null and tm.has_method("trigger_hint"):
						tm.call("trigger_hint", "hint_combat_telegraph", true)
				state = AIState.CHASE
				velocity.x = move_toward(velocity.x, float(_facing_dir) * move_speed, 8.0 * delta)
			return

	if state == AIState.CHASE or absf(global_position.x - _spawn_x) > 4.2:
		_retreat_to_patrol_leash(delta)
		return

	state = AIState.PATROL
	var near_patrol_npc := _get_blocking_named_npc(global_position + Vector3(float(_patrol_dir) * 0.6, 0.0, 0.0), NPC_SAFE_CHASE_RADIUS + 0.3)
	if near_patrol_npc != null:
		_patrol_dir = 1 if global_position.x >= near_patrol_npc.global_position.x else -1
	elif global_position.y < -1.5:
		for sx in [22.0, 68.0, 112.0]:
			if absf((global_position.x + float(_patrol_dir) * 0.6) - sx) < 15.5:
				_patrol_dir = 1 if global_position.x >= sx else -1
				break
	var eff_min_x := maxf(_spawn_x - 3.5, patrol_min_x) if use_patrol_bounds else (_spawn_x - 3.5)
	var eff_max_x := minf(_spawn_x + 3.5, patrol_max_x) if use_patrol_bounds else (_spawn_x + 3.5)
	if global_position.x > eff_max_x:
		_patrol_dir = -1
	elif global_position.x < eff_min_x:
		_patrol_dir = 1
	_facing_dir = _patrol_dir
	velocity.x = move_toward(velocity.x, float(_patrol_dir) * (move_speed * 0.65), 8.0 * delta)


func is_laser_sightline_active() -> bool:
	return _aim_lock_active


func _update_aim_sightline() -> void:
	if not _aim_lock_active:
		return
	# Track target smoothly for first 0.45s, then hard-lock final 0.20s so player can cleanly dodge!
	if _state_timer > 0.20 and _player_ref != null and is_instance_valid(_player_ref):
		_aim_locked_target = _player_ref.global_position + Vector3(0.0, 1.0, 0.0)
	if DisplayServer.get_name() == "headless" or get_tree() == null or get_tree().current_scene == null:
		return
	if _aim_sightline == null or not is_instance_valid(_aim_sightline):
		_aim_sightline = MeshInstance3D.new()
		_aim_sightline.name = "SentryLaserSightline"
		var bm := BoxMesh.new()
		bm.size = Vector3(1.0, 0.022, 0.022)
		_aim_sightline.mesh = bm
		_aim_sightline_mat = StandardMaterial3D.new()
		_aim_sightline_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_aim_sightline_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_aim_sightline_mat.albedo_color = Color(1.0, 0.16, 0.28, 0.72)
		_aim_sightline_mat.emission_enabled = true
		_aim_sightline_mat.emission = Color("#ff2442")
		_aim_sightline_mat.emission_energy_multiplier = 1.65
		_aim_sightline.material_override = _aim_sightline_mat
		_aim_sightline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_tree().current_scene.add_child(_aim_sightline)
	var start_p := global_position + Vector3(float(_facing_dir) * 0.36, 0.48, 0.0)
	var dist := maxf(0.15, start_p.distance_to(_aim_locked_target))
	_aim_sightline.global_position = (start_p + _aim_locked_target) * 0.5
	_aim_sightline.look_at(_aim_locked_target, Vector3.UP)
	_aim_sightline.rotate_object_local(Vector3.UP, PI * 0.5)
	var pulse_thick := 1.8 if _state_timer <= 0.18 else 1.0
	_aim_sightline.scale = Vector3(dist, pulse_thick, pulse_thick)
	if _aim_sightline_mat != null:
		_aim_sightline_mat.albedo_color.a = 0.92 if _state_timer <= 0.18 else 0.58


func _clear_aim_sightline() -> void:
	_aim_lock_active = false
	if _aim_sightline != null and is_instance_valid(_aim_sightline):
		_aim_sightline.queue_free()
	_aim_sightline = null
	_aim_sightline_mat = null


func _fire_laser_burst() -> void:
	_hide_telegraph()
	_clear_aim_sightline()
	if _should_yield_for_npc_safe_zone() != null or GameState.is_player_invulnerable():
		state = AIState.PATROL
		return
	if _player_ref != null and is_instance_valid(_player_ref):
		var start_p := global_position + Vector3(float(_facing_dir) * 0.35, 0.48, 0.0)
		var end_p := _aim_locked_target if (enemy_archetype == "spire_sentry_drone" and _aim_locked_target != Vector3.ZERO) else (_player_ref.global_position + Vector3(0.0, 1.0, 0.0))
		_spawn_laser_beam(start_p, end_p)

		var dist_xy := Vector2(end_p.x - start_p.x, end_p.y - start_p.y).length()
		var player_near_beam := true
		if enemy_archetype == "spire_sentry_drone":
			var p_torso := _player_ref.global_position + Vector3(0.0, 1.0, 0.0)
			player_near_beam = Vector2(p_torso.x - end_p.x, p_torso.y - end_p.y).length() <= 1.45
		if dist_xy <= attack_range + 2.2 and player_near_beam:
			var combat_comp := _player_ref.get_node_or_null("CombatComponent") as CombatComponent
			if combat_comp != null:
				combat_comp.receive_enemy_attack(self, 22.0, true)

	state = AIState.RECOVER
	_state_timer = 1.45


func _spawn_laser_beam(start_p: Vector3, end_p: Vector3) -> void:
	if DisplayServer.get_name() == "headless" or get_tree() == null or get_tree().current_scene == null:
		return
	var is_spire := (enemy_archetype == "spire_sentry_drone")
	var beam := MeshInstance3D.new()
	var dist := maxf(0.1, start_p.distance_to(end_p))
	var box := BoxMesh.new()
	box.size = Vector3(dist, 0.11 if is_spire else 0.07, 0.11 if is_spire else 0.07)
	beam.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var is_wisp := (enemy_archetype == "spirit_wisp")
	var is_d07 := (enemy_archetype == "d07_industrial_drone")
	mat.albedo_color = Color("#ffbe5c") if is_wisp else (Color("#ffae42") if is_d07 else (Color("#ff98a8") if is_spire else Color("#ff3b4e")))
	mat.emission_enabled = true
	mat.emission = Color("#ff6e2b") if is_wisp else (Color("#ff8822") if is_d07 else Color("#ff2042"))
	mat.emission_energy_multiplier = 2.4 if is_spire else 2.0
	beam.material_override = mat
	get_tree().current_scene.add_child(beam)
	beam.global_position = (start_p + end_p) * 0.5
	beam.look_at(end_p, Vector3.UP)
	beam.rotate_object_local(Vector3.UP, PI * 0.5)
	if is_spire:
		var cfx := get_node_or_null("/root/CombatFXManager")
		if cfx != null and cfx.has_method("spawn_impact_sparks"):
			cfx.call("spawn_impact_sparks", end_p, Vector3(-float(_facing_dir), 0.3, 0.0), Color("#ff425c"), 10, 0.9)
	get_tree().create_timer(0.15 if is_spire else 0.12, true, false, true).timeout.connect(beam.queue_free)


func _get_target_animation() -> String:
	if state == AIState.STUNNED:
		return "stunned"
	if _hurt_timer > 0.0:
		return "hurt"
	if state == AIState.TELEGRAPH_RED:
		return "attack"
	if absf(velocity.x) > 0.35 and _sprite != null and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("walk"):
		return "walk"
	return "idle"


func _update_sprite_visuals(delta: float) -> void:
	super._update_sprite_visuals(delta)
	if _sprite == null or state == AIState.DEAD:
		return
	if _contact_shadow != null and _shadow_ray != null:
		if _shadow_ray.is_colliding():
			var hit_y := _shadow_ray.get_collision_point().y
			_contact_shadow.visible = true
			_contact_shadow.global_position = Vector3(global_position.x, hit_y + 0.018, global_position.z)
		else:
			_contact_shadow.visible = false
	# CraftPix city_enemies/5 drone faces right (+X) by default
	_sprite.flip_h = _facing_dir < 0


func _on_died() -> void:
	_clear_aim_sightline()
	state = AIState.DEAD
	_hide_telegraph()
	collision_layer = 0
	if _contact_shadow != null:
		_contact_shadow.visible = false
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("check_and_trigger_enemy_defeat_finisher"):
		cfx.call("check_and_trigger_enemy_defeat_finisher", self, false, enemy_title)
	var floor_est := -5.5 if global_position.y < -1.5 else 0.0
	if _shadow_ray != null and _shadow_ray.is_colliding():
		floor_est = _shadow_ray.get_collision_point().y
	_drop_loot_pickups(scrap_drop, 25, 1, 0, 0, floor_est)
	if _sprite != null and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("explode"):
		_sprite.play("explode")
		_sprite.animation_finished.connect(queue_free, CONNECT_ONE_SHOT)
	else:
		queue_free()
