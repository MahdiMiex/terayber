class_name NPCContact
extends Node3D

## Shaded AnimatedSprite3D NPC (Named Contacts + Ambient Street Citizens)
## with warm local storefront/rim OmniLight3D (volumetric_fog_energy = 0.0),
## optional strolling patrol, overhead speech bubbles, and branching DialogueDatabase integration.

signal dialogue_requested(npc: Node3D)

var npc_id: String = "kael"
var npc_name: String = "Kael"
var npc_role: String = "Sector Zero Fixer"
var npc_archetype: String = "fixer_kael"
var is_ambient_citizen: bool = false
var ambient_bubble_text: String = ""
var citizen_talk_line: String = ""

var _sprite: AnimatedSprite3D
var _sprite_base_y: float = 0.85
var _sprite_mat: ShaderMaterial
var _contact_shadow: MeshInstance3D
var _rim_light: OmniLight3D
var _home_x: float = 0.0
var _patrol_radius: float = 0.0
var _patrol_dir: float = 1.0
var _patrol_speed: float = 1.05
var _cur_walk_speed: float = 0.0
var _pause_timer: float = 0.0
var _turn_delay_timer: float = 0.0
var _pending_flip_h: bool = false
var _has_pending_flip: bool = false
var _pause_min: float = 2.0
var _pause_span: float = 2.2
var _walk_interval_min: float = 3.0
var _walk_interval_span: float = 3.2
var _next_admire_timer: float = 2.6
var _admire_seed: float = 0.0
var _variant_idx: int = 0
var _rim_color: Color = Color("#ffd6a3")
const PROCESS_CULL_DIST_X: float = 40.0

# Ambient combat commotion awareness (strictly ambient citizens only)
var _commotion_scan_timer: float = 0.0
var _commotion_react_timer: float = 0.0
var _commotion_focus_x: float = 0.0
var _commotion_retreat_x: float = 0.0

var _quest_marker: Sprite3D
var _marker_base_y: float = 2.25
var _marker_time: float = 0.0
var _cached_player: Node3D = null


func setup_npc(p_id: String, p_name: String, p_role: String, world_pos: Vector3, opts: Dictionary = {}) -> void:
	npc_id = p_id
	npc_name = p_name
	npc_role = p_role
	position = world_pos
	_home_x = world_pos.x
	is_ambient_citizen = bool(opts.get("ambient", false))
	ambient_bubble_text = str(opts.get("bubble_text", ""))
	citizen_talk_line = str(opts.get("talk_line", ambient_bubble_text))
	_patrol_radius = float(opts.get("patrol_radius", 0.0))
	_variant_idx = int(opts.get("variant", 0))
	_admire_seed = fmod(absf(world_pos.x * 0.37) + float(_variant_idx) * 1.13, 3.7)
	_patrol_speed = lerpf(0.88, 1.18, fmod(_admire_seed * 0.71, 1.0))
	if opts.has("patrol_speed"):
		_patrol_speed = float(opts.get("patrol_speed"))
	_pause_min = float(opts.get("pause_min", 2.0))
	_pause_span = maxf(0.2, float(opts.get("pause_max", 4.2)) - _pause_min)
	_walk_interval_min = float(opts.get("walk_interval_min", 3.0))
	_walk_interval_span = maxf(0.4, float(opts.get("walk_interval_max", 6.2)) - _walk_interval_min)
	_next_admire_timer = _walk_interval_min * 0.6 + fmod(_admire_seed * 1.37, _walk_interval_span * 0.75)
	_pause_timer = _pause_min * 0.5 + fmod(_admire_seed, _pause_span * 0.65)
	npc_archetype = str(opts.get("archetype", _default_archetype_for_id(p_id, _variant_idx)))
	_rim_color = opts.get("rim_color", _default_rim_color(p_id))

	add_to_group("interactables")
	if is_ambient_citizen:
		add_to_group("ambient_citizens")
	else:
		add_to_group("named_npcs")
	_build_visuals(opts)


func _default_archetype_for_id(id_str: String, variant_idx: int) -> String:
	match id_str:
		"kael":
			return "fixer_kael"
		"sora":
			return "vendor_sora"
		"mara", "vex":
			return "dr_mara"
		"vance":
			return "scavenger_vance"
		"nyx":
			return "broker_nyx"
		"rourke":
			return "d07_npc_mechanic"
		"lyra":
			return "archivist_lyra"
		"elena":
			return "spire_npc_elena"
		"homesteader_mara":
			return "homesteader_mara"
		"outskirts_scout", "hollis":
			return "outskirts_scout"
		"kairo":
			return "kairo"
		_:
			var pool := ["commuter_umbrella", "street_punk", "armored_guard", "cafe_patron"]
			return pool[posmod(variant_idx, pool.size())]


func _default_rim_color(id_str: String) -> Color:
	match id_str:
		"kael":
			return Color("#ffd7a3")
		"sora":
			return Color("#ffc685")
		"mara", "vex":
			return Color("#9effea")
		"vance":
			return Color("#ffbe82")
		"nyx":
			return Color("#78dce8")
		"rourke":
			return Color("#ffaa5c")
		"lyra":
			return Color("#d8ffbf")
		"elena":
			return Color("#72f6ff")
		"homesteader_mara":
			return Color("#ffd98a")
		"outskirts_scout", "hollis":
			return Color("#ffae52")
		"kairo":
			return Color("#ffbe62")
		_:
			return Color("#c7ddf2")


func _build_visuals(opts: Dictionary) -> void:
	PixelArtFactory.ensure_initialized()

	_sprite = AnimatedSprite3D.new()
	_sprite.name = "AnimatedSprite3D"
	_sprite.sprite_frames = PixelArtFactory.get_npc_frames(npc_id, _variant_idx, npc_archetype)
	PixelArtFactory.safe_play(_sprite, "idle")
	var px_sz := PixelArtFactory.get_npc_pixel_size(npc_archetype, _sprite.sprite_frames)
	var spr_h := PixelArtFactory.get_sprite_frame_height(_sprite.sprite_frames)
	_sprite.pixel_size = px_sz
	_sprite.shaded = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.centered = true
	_sprite.flip_h = bool(opts.get("flip_h", npc_id == "kael"))
	_sprite_base_y = spr_h * px_sz * 0.5
	_sprite.position = Vector3(0.0, _sprite_base_y, 0.0)
	add_child(_sprite)

	_sprite_mat = PixelArtFactory.apply_harmonized_sprite_shader(_sprite, {
		"palette_swap": false,
		"saturation": 0.80,
		"rim_strength": 0.28,
		"wrap_backlight": 0.48,
		"rim_color": _rim_color,
	})

	_contact_shadow = PixelArtFactory.create_contact_shadow_mesh(0.40, 0.21)
	add_child(_contact_shadow)

	# Gentle local key bounce (kept low so NPCs respond realistically to streetlamps & sunset)
	_rim_light = OmniLight3D.new()
	_rim_light.name = "NPCRimLight"
	_rim_light.position = Vector3(0.0, 1.48, 0.72)
	_rim_light.light_color = _rim_color
	_rim_light.light_energy = 0.12 if not is_ambient_citizen else 0.08
	_rim_light.omni_range = 2.6
	_rim_light.omni_attenuation = 1.35
	_rim_light.light_volumetric_fog_energy = 0.0
	_rim_light.shadow_enabled = false
	add_child(_rim_light)

	if not is_ambient_citizen:
		_build_quest_marker(spr_h * px_sz)
		var qm := get_node_or_null("/root/QuestManager")
		if qm != null and qm.has_signal("quests_changed") and not qm.is_connected("quests_changed", _refresh_quest_marker):
			qm.connect("quests_changed", _refresh_quest_marker)
		_refresh_quest_marker()


func _build_quest_marker(sprite_height_m: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_marker_base_y = maxf(1.85, sprite_height_m + 0.42)
	_quest_marker = Sprite3D.new()
	_quest_marker.name = "NPCQuestMarker"
	_quest_marker.pixel_size = 0.028
	_quest_marker.shaded = false
	_quest_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_quest_marker.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_quest_marker.position = Vector3(0.0, _marker_base_y, 0.14)
	_quest_marker.visible = false
	add_child(_quest_marker)


func _refresh_quest_marker() -> void:
	if _quest_marker == null:
		return
	var qm := get_node_or_null("/root/QuestManager")
	if qm == null or not qm.has_method("get_npc_marker"):
		_quest_marker.visible = false
		return
	var marker_kind := str(qm.call("get_npc_marker", npc_id))
	if marker_kind == "available":
		_quest_marker.texture = PixelArtFactory.get_ui_icon("quest_available")
		_quest_marker.visible = true
	elif marker_kind == "turnin":
		_quest_marker.texture = PixelArtFactory.get_ui_icon("quest_turnin")
		_quest_marker.visible = true
	elif marker_kind == "objective":
		_quest_marker.texture = PixelArtFactory.get_ui_icon("quest_objective")
		_quest_marker.visible = true
	else:
		_quest_marker.visible = false


func _get_active_camera_x() -> float:
	var vp := get_viewport()
	if vp != null:
		var cam := vp.get_camera_3d()
		if cam != null and is_instance_valid(cam):
			return cam.global_position.x
	if _cached_player == null or not is_instance_valid(_cached_player) or not _cached_player.is_inside_tree():
		var tree := get_tree()
		if tree != null:
			_cached_player = tree.get_first_node_in_group("player") as Node3D
	if _cached_player != null and is_instance_valid(_cached_player):
		return _cached_player.global_position.x
	return NAN


func _process(delta: float) -> void:
	var cam_x := _get_active_camera_x()
	if not is_nan(cam_x) and absf(global_position.x - cam_x) > PROCESS_CULL_DIST_X:
		return

	_marker_time += delta
	if _quest_marker != null and _quest_marker.visible:
		_quest_marker.position.y = _marker_base_y + sin(_marker_time * 3.6) * 0.07

	# Subtle grounded idle breathing cadence (applied cleanly without disturbing interaction zones)
	if _sprite != null:
		var breath_amp := 0.004 if absf(_cur_walk_speed) > 0.15 else 0.008
		var breath_y := sin(_marker_time * 2.2 + _admire_seed * 2.1) * breath_amp
		_sprite.position.y = _sprite_base_y + breath_y
		if _has_pending_flip:
			_turn_delay_timer = maxf(0.0, _turn_delay_timer - delta)
			if _turn_delay_timer <= 0.0:
				_sprite.flip_h = _pending_flip_h
				_has_pending_flip = false

	if not is_ambient_citizen or GameState.is_ui_open():
		_cur_walk_speed = move_toward(_cur_walk_speed, 0.0, 4.0 * delta)
		if _sprite != null and _sprite.animation != "idle":
			PixelArtFactory.safe_play(_sprite, "idle")
		return

	# Throttled nearby combat commotion check for ambient citizens (never touches named/quest NPCs!)
	_commotion_scan_timer -= delta
	if _commotion_scan_timer <= 0.0:
		_commotion_scan_timer = 0.28
		var commotion_x := _detect_nearby_combat_commotion_x()
		if not is_nan(commotion_x):
			_commotion_focus_x = commotion_x
			_commotion_react_timer = 1.65
			var away_dir := 1.0 if global_position.x >= commotion_x else -1.0
			var safe_span := maxf(_patrol_radius, 1.35)
			_commotion_retreat_x = clampf(position.x + away_dir * 0.85, _home_x - safe_span, _home_x + safe_span)
			_queue_facing_turn(commotion_x < global_position.x, 0.14)

	if _commotion_react_timer > 0.0:
		_commotion_react_timer = maxf(0.0, _commotion_react_timer - delta)
		var dx_retreat := _commotion_retreat_x - position.x
		if absf(dx_retreat) > 0.10:
			var step_dir := 1.0 if dx_retreat > 0.0 else -1.0
			var target_spd := _patrol_speed * 1.15 * clampf(absf(dx_retreat) / 0.45, 0.35, 1.0)
			_cur_walk_speed = move_toward(_cur_walk_speed, step_dir * target_spd, 4.5 * delta)
			position.x += _cur_walk_speed * delta
			if _sprite != null and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("walk") and _sprite.animation != "walk":
				_sprite.play("walk")
		else:
			_cur_walk_speed = move_toward(_cur_walk_speed, 0.0, 5.0 * delta)
			if _sprite != null:
				_queue_facing_turn(_commotion_focus_x < global_position.x, 0.12)
				if _sprite.animation != "idle":
					PixelArtFactory.safe_play(_sprite, "idle")
		return

	if _patrol_radius <= 0.1:
		_cur_walk_speed = move_toward(_cur_walk_speed, 0.0, 4.0 * delta)
		if _sprite != null and _sprite.animation != "idle":
			PixelArtFactory.safe_play(_sprite, "idle")
		return

	if _pause_timer > 0.0:
		_pause_timer = maxf(0.0, _pause_timer - delta)
		_cur_walk_speed = move_toward(_cur_walk_speed, 0.0, 3.8 * delta)
		if absf(_cur_walk_speed) > 0.06:
			position.x = clampf(position.x + _cur_walk_speed * delta, _home_x - _patrol_radius, _home_x + _patrol_radius)
		elif _sprite != null and _sprite.animation != "idle":
			PixelArtFactory.safe_play(_sprite, "idle")
		return

	# Natural mid-stroll admiration/workstation inspection pause (never robotic pacing)
	_next_admire_timer -= delta
	if _next_admire_timer <= 0.0:
		_admire_seed = fmod(_admire_seed + 1.6180339, 10.0)
		_pause_timer = _pause_min + fmod(_admire_seed * 1.25, _pause_span)
		_next_admire_timer = _walk_interval_min + fmod(_admire_seed * 1.73, _walk_interval_span)
		return

	# Smooth start/stop & endpoint deceleration easing so strolling feels alive and grounded
	var dist_to_end := (_home_x + _patrol_radius - position.x) if _patrol_dir > 0.0 else (position.x - (_home_x - _patrol_radius))
	var ease_factor := clampf(dist_to_end / 0.78, 0.28, 1.0)
	var desired_vel := _patrol_dir * _patrol_speed * ease_factor
	_cur_walk_speed = move_toward(_cur_walk_speed, desired_vel, 2.8 * delta)
	position.x += _cur_walk_speed * delta
	if _sprite != null:
		_queue_facing_turn(_patrol_dir < 0.0, 0.16)
		if absf(_cur_walk_speed) > 0.18 and _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation("walk"):
			if _sprite.animation != "walk":
				_sprite.play("walk")

	if position.x >= _home_x + _patrol_radius:
		position.x = _home_x + _patrol_radius
		_patrol_dir = -1.0
		_admire_seed = fmod(_admire_seed + 1.17, 10.0)
		_pause_timer = _pause_min + fmod(_admire_seed * 0.95, _pause_span)
		_next_admire_timer = _walk_interval_min + fmod(_admire_seed * 1.4, _walk_interval_span)
	elif position.x <= _home_x - _patrol_radius:
		position.x = _home_x - _patrol_radius
		_patrol_dir = 1.0
		_admire_seed = fmod(_admire_seed + 1.17, 10.0)
		_pause_timer = _pause_min + fmod(_admire_seed * 0.95, _pause_span)
		_next_admire_timer = _walk_interval_min + fmod(_admire_seed * 1.4, _walk_interval_span)


func _queue_facing_turn(want_flip_h: bool, delay_sec: float = 0.15) -> void:
	if _sprite == null:
		return
	if _sprite.flip_h == want_flip_h:
		_has_pending_flip = false
		return
	if not _has_pending_flip or _pending_flip_h != want_flip_h:
		_pending_flip_h = want_flip_h
		_has_pending_flip = true
		_turn_delay_timer = delay_sec


func _detect_nearby_combat_commotion_x() -> float:
	var tree := get_tree()
	if tree == null:
		return NAN
	for node in tree.get_nodes_in_group("enemies"):
		var en := node as Node3D
		if en == null or not is_instance_valid(en):
			continue
		if absf(en.global_position.y - global_position.y) > 2.2:
			continue
		if absf(en.global_position.x - global_position.x) > 4.8:
			continue
		var st: Variant = en.get("state")
		if st is int and int(st) != EnemyBase.AIState.PATROL and int(st) != EnemyBase.AIState.DEAD:
			return en.global_position.x
	return NAN


func get_interaction_world_pos() -> Vector3:
	return global_position


func get_prompt_text() -> String:
	if is_ambient_citizen:
		return "[E] TALK"
	return "[E] TALK TO %s" % npc_name.to_upper()


func get_ambient_bubble_text() -> String:
	return ambient_bubble_text


func interact(_actor: Node3D) -> void:
	dialogue_requested.emit(self)


func get_dialogue_payload() -> Dictionary:
	return DialogueDatabase.get_node_payload(npc_id, "root", {
		"npc_name": npc_name,
		"talk_line": citizen_talk_line,
		"speaker_id": npc_archetype
	})


func execute_dialogue_action(action: String) -> Dictionary:
	return DialogueDatabase.execute_action(npc_id, action, {
		"npc_name": npc_name,
		"talk_line": citizen_talk_line,
		"speaker_id": npc_archetype
	})
