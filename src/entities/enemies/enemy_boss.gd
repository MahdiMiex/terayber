class_name EnemyBoss
extends EnemyEnforcer

## District 5 Boss: SpireCorp Sector Warden (heavy armored enforcer + drone reinforcement call).
## Broadcasts Boss HP bar updates via GameState.boss_status_changed and grants rich bounty rewards.

@export var boss_title: String = "SPIRECORP SECTOR WARDEN"

const DRONE_SCRIPT := preload("res://src/entities/enemies/enemy_drone.gd")
var _reinforcement_called: bool = false


func _ready() -> void:
	max_hp = 240.0
	move_speed = 2.75
	detect_range = 16.5
	attack_range = 2.45
	scrap_drop = 45
	super._ready()

	if _sprite != null:
		_sprite.sprite_frames = PixelArtFactory.get_boss_frames()
		_sprite.pixel_size = 0.048
		_sprite.position = Vector3(0.0, 67.0 * 0.048 * 0.5, 0.0)
		_sprite.play("idle")

	if _telegraph_sprite != null:
		_telegraph_sprite.position = Vector3(0.0, 2.85, 0.14)

	var rim := get_node_or_null("VisorRimLight") as OmniLight3D
	if rim != null:
		rim.light_color = Color("#ff475a")
		rim.light_energy = 1.05
		rim.omni_range = 4.6
		rim.light_volumetric_fog_energy = 0.0

	if health != null:
		health.damaged.connect(_on_boss_damaged)

	GameState.boss_status_changed.emit(true, max_hp, max_hp, boss_title)


func _start_attack_telegraph() -> void:
	_attack_counter += 1
	var is_red := (_attack_counter % 2 == 0)
	_pending_unblockable = is_red
	_pending_damage = 30.0 if is_red else 20.0
	if is_red:
		state = AIState.TELEGRAPH_RED
		_state_timer = 0.62
		_show_telegraph(PixelArtFactory.get_icon_red_bolt())
		GameState.start_combat_tutorial("dodge")
	else:
		state = AIState.TELEGRAPH_YELLOW
		_state_timer = 0.48
		_show_telegraph(PixelArtFactory.get_icon_yellow_bolt())
		GameState.start_combat_tutorial("parry")


func _on_boss_damaged(_amt: float, _src: Node3D) -> void:
	if health == null:
		return
	GameState.boss_status_changed.emit(is_alive(), health.current_hp, health.max_hp, boss_title)
	if not _reinforcement_called and is_alive() and health.current_hp <= health.max_hp * 0.60:
		_reinforcement_called = true
		_call_support_drone()


func _call_support_drone() -> void:
	if get_parent() == null:
		return
	var drone := DRONE_SCRIPT.new()
	drone.name = "BossSupportDrone"
	get_parent().add_child(drone)
	drone.global_position = Vector3(clampf(global_position.x + 3.2, 128.0, 150.0), 2.55, -0.25)
	GameState.spawn_floating_text(global_position + Vector3(0, 2.6, 0), "DRONE REINFORCEMENT!", Color("#ff4d5e"))
	GameState.push_notification("SECTOR WARDEN DEPLOYED SUPPORT DRONE!")


func _on_died() -> void:
	state = AIState.DEAD
	_hide_telegraph()
	collision_layer = 0
	GameState.add_loot(scrap_drop, 3, 1, 1, global_position)
	GameState.mark_boss_defeated()
	GameState.boss_status_changed.emit(false, 0.0, max_hp, boss_title)
	GameState.push_notification("SECTOR WARDEN DEFEATED! (+45 SCRAP, +3 CHIPS, +1 POWER CELL)")
	if _sprite != null:
		var tw := create_tween()
		tw.tween_property(_sprite, "modulate:a", 0.0, 0.45)
		tw.finished.connect(queue_free)
	else:
		queue_free()
