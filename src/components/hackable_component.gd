class_name HackableComponent
extends Node

## Enables RAM-based Wingman hacking (Q) on gates, searchlights, or security drones.

signal hacked(by_actor: Node3D)
signal hack_reset

@export var ram_cost: int = 1
@export var action_label: String = "OVERRIDE"
@export var one_shot: bool = true
@export var reset_cooldown: float = 6.0

var is_hacked: bool = false
var _cooldown_timer: float = 0.0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	if not one_shot and is_hacked and _cooldown_timer > 0.0:
		_cooldown_timer = maxf(0.0, _cooldown_timer - delta)
		if _cooldown_timer <= 0.0:
			is_hacked = false
			set_process(false)
			hack_reset.emit()
	else:
		set_process(false)


func can_hack() -> bool:
	if one_shot and is_hacked:
		return false
	return _cooldown_timer <= 0.0 and not is_hacked


func get_prompt() -> String:
	if not can_hack():
		return ""
	return "[Q] %s (%d RAM)" % [action_label, ram_cost]


func try_hack(by_actor: Node3D) -> bool:
	if not can_hack():
		return false
	if not GameState.spend_ram(ram_cost):
		return false
	is_hacked = true
	if not one_shot:
		_cooldown_timer = reset_cooldown
		if _cooldown_timer > 0.0:
			set_process(true)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "hack_pulse", -2.5, 0.05)
	hacked.emit(by_actor)
	return true
