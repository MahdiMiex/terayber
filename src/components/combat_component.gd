class_name CombatComponent
extends Node

## Shadow Fight 2 x Arkham tactical 2.5D combat component:
## - True 3-phase melee state machine (WINDUP -> ACTIVE -> RECOVERY) with 0.14s input buffer
## - Instant defense-cancels (Parry / Dodge immediately cancel windup/active/recovery)
## - Full directional Strike (J/LMB) & Kick (U/X) moveset:
##   Neutral 3-hit combo, Forward Lunge Strike, Up Rising Uppercut, Down Low Spin Cut,
##   Neutral Snap Kick -> Double Snap Kick, Forward Driving Push Kick,
##   Up High Roundhouse, Down Low Leg Sweep (trips & guard-breaks!)
## - Charged Sidearm / point-blank finisher, wall-clock hitstop + sprite freeze sync.

signal action_triggered(action_name: String)
signal combat_callout(text: String, world_pos: Vector3, color: Color)

enum MeleePhase {
	IDLE,
	WINDUP,
	ACTIVE,
	RECOVERY
}

enum AttackKind {
	NEUTRAL_1,
	NEUTRAL_2,
	NEUTRAL_3,
	LUNGE_STRIKE,
	RISING_UPPERCUT,
	LOW_SPIN_CUT,
	SNAP_KICK_1,
	SNAP_KICK_2,
	PUSH_KICK,
	HIGH_ROUNDHOUSE,
	LOW_SWEEP
}

const COMBO_DAMAGES: Array[float] = [17.0, 22.0, 34.0]
const COMBO_RESET_TIME: float = 0.78
const KICK_CHAIN_RESET_TIME: float = 0.56
const INPUT_BUFFER_WINDOW: float = 0.14
const ATTACK_COOLDOWN: float = 0.10
const MELEE_RANGE_X: float = 2.35
const MELEE_RANGE_Y: float = 1.65
const MELEE_RANGE_Z: float = 1.55
const MAGNETIC_LUNGE_RANGE: float = 4.50
const STEP_IN_LUNGE_RANGE: float = 2.75
const STEP_IN_LUNGE_DIST: float = 0.72
const LUNGE_STOP_DISTANCE: float = 1.18

const PARRY_WINDOW: float = 0.34
const PARRY_COOLDOWN: float = 0.42
const PARRY_COUNTER_RANGE: float = 4.50
const PARRY_COUNTER_DAMAGE: float = 28.0
const PARRY_STUN_DURATION: float = 2.30

const DODGE_DURATION: float = 0.36
const DODGE_IFRAMES: float = 0.28
const DODGE_COOLDOWN: float = 0.45

const HIT_STOP_NORMAL: float = 0.042
const HIT_STOP_HEAVY: float = 0.068

const SIDEARM_RANGE: float = 18.0
const SIDEARM_POINT_BLANK_RANGE: float = 2.65
const SIDEARM_DAMAGE: float = 55.0
const SIDEARM_FINISHER_DAMAGE: float = 90.0

const KICK_ARC_COLOR: Color = Color("#ffcf6e")
const KICK_HEAVY_COLOR: Color = Color("#ffe086")
const SLASH_CYAN_COLOR: Color = Color("#8cf4ff")
const SLASH_FINISHER_COLOR: Color = Color("#ffd25a")

const MOVE_SPECS: Dictionary = {
	AttackKind.NEUTRAL_1: {
		"name": "jab_slash",
		"windup": 0.060,
		"active": 0.060,
		"recovery": 0.140,
		"chain_at": 0.42,
		"damage": 17.0,
		"step_vel": 4.6,
		"step_dist": 0.52,
		"reach_x": 2.25,
		"reach_y": 1.65,
		"reach_z": 1.55,
		"kb": Vector3(2.4, 0.9, 0.0),
		"reaction": "light",
		"guard_break": false,
		"heavy": false,
		"is_kick": false,
		"arc_step": 0,
		"vfx_style": "slash",
		"arc_tint": SLASH_CYAN_COLOR,
		"arc_scale": 0.98,
		"arc_y": 1.08,
		"windup_tilt": 8.0,
		"active_tilt": -10.0,
		"windup_ox": -0.07,
		"active_ox": 0.10,
		"windup_oy": 0.0,
		"active_oy": 0.0,
		"dust_count": 0,
		"sfx_pitch": 1.02,
		"swing_sfx": "melee_swing_light",
		"swing_db": -3.2,
		"hit_sfx": "melee_hit_light",
		"hit_db": -2.6,
		"step_scuff": false,
		"anim": "attack",
		"shake": 0.14,
		"energy": 18.0,
	},
	AttackKind.NEUTRAL_2: {
		"name": "reverse_cross",
		"windup": 0.075,
		"active": 0.065,
		"recovery": 0.155,
		"chain_at": 0.44,
		"damage": 22.0,
		"step_vel": 6.1,
		"step_dist": 0.72,
		"reach_x": 2.48,
		"reach_y": 1.68,
		"reach_z": 1.55,
		"kb": Vector3(3.3, 1.1, 0.0),
		"reaction": "light",
		"guard_break": false,
		"heavy": false,
		"is_kick": false,
		"arc_step": 1,
		"vfx_style": "slash",
		"arc_tint": SLASH_CYAN_COLOR,
		"arc_scale": 1.12,
		"arc_y": 1.06,
		"windup_tilt": 10.0,
		"active_tilt": -13.0,
		"windup_ox": -0.09,
		"active_ox": 0.13,
		"windup_oy": 0.0,
		"active_oy": 0.0,
		"dust_count": 3,
		"sfx_pitch": 1.08,
		"swing_sfx": "melee_swing_light",
		"swing_db": -2.8,
		"hit_sfx": "melee_hit_light",
		"hit_db": -2.2,
		"step_scuff": false,
		"anim": "attack_2",
		"shake": 0.17,
		"energy": 20.0,
	},
	AttackKind.NEUTRAL_3: {
		"name": "heavy_finisher",
		"windup": 0.130,
		"active": 0.075,
		"recovery": 0.215,
		"chain_at": 0.62,
		"damage": 34.0,
		"step_vel": 7.4,
		"step_dist": 0.92,
		"reach_x": 2.72,
		"reach_y": 1.75,
		"reach_z": 1.65,
		"kb": Vector3(5.6, 1.75, 0.0),
		"reaction": "heavy",
		"guard_break": true,
		"heavy": true,
		"is_kick": false,
		"arc_step": 2,
		"vfx_style": "slash",
		"arc_tint": SLASH_FINISHER_COLOR,
		"arc_scale": 1.32,
		"arc_y": 1.08,
		"windup_tilt": 15.0,
		"active_tilt": -18.0,
		"windup_ox": -0.14,
		"active_ox": 0.18,
		"windup_oy": -0.02,
		"active_oy": 0.01,
		"dust_count": 6,
		"sfx_pitch": 0.96,
		"swing_sfx": "melee_swing_heavy",
		"swing_db": -2.2,
		"hit_sfx": "melee_hit_heavy",
		"hit_db": -1.6,
		"step_scuff": true,
		"anim": "attack_3",
		"shake": 0.26,
		"energy": 24.0,
	},
	AttackKind.LUNGE_STRIKE: {
		"name": "lunge_strike",
		"windup": 0.090,
		"active": 0.070,
		"recovery": 0.180,
		"chain_at": 0.54,
		"damage": 25.0,
		"step_vel": 9.6,
		"step_dist": 1.35,
		"reach_x": 3.05,
		"reach_y": 1.65,
		"reach_z": 1.55,
		"kb": Vector3(4.6, 1.15, 0.0),
		"reaction": "heavy",
		"guard_break": true,
		"heavy": false,
		"is_kick": false,
		"arc_step": 0,
		"vfx_style": "pierce",
		"arc_tint": SLASH_CYAN_COLOR,
		"arc_scale": 1.24,
		"arc_y": 1.06,
		"windup_tilt": 12.0,
		"active_tilt": -19.0,
		"windup_ox": -0.12,
		"active_ox": 0.22,
		"windup_oy": -0.03,
		"active_oy": -0.01,
		"dust_count": 6,
		"sfx_pitch": 1.04,
		"swing_sfx": "melee_swing_heavy",
		"swing_db": -2.4,
		"hit_sfx": "melee_hit_heavy",
		"hit_db": -1.8,
		"step_scuff": true,
		"anim": "attack_3",
		"shake": 0.21,
		"energy": 22.0,
	},
	AttackKind.RISING_UPPERCUT: {
		"name": "rising_uppercut",
		"windup": 0.085,
		"active": 0.070,
		"recovery": 0.185,
		"chain_at": 0.52,
		"damage": 24.0,
		"step_vel": 4.2,
		"step_dist": 0.50,
		"reach_x": 2.32,
		"reach_y": 2.25,
		"reach_z": 1.55,
		"kb": Vector3(2.2, 5.4, 0.0),
		"reaction": "uppercut",
		"guard_break": false,
		"heavy": false,
		"is_kick": false,
		"arc_step": 0,
		"vfx_style": "uppercut",
		"arc_tint": Color("#a2f8ff"),
		"arc_scale": 1.18,
		"arc_y": 1.38,
		"windup_tilt": 4.0,
		"active_tilt": 5.0,
		"windup_ox": -0.04,
		"active_ox": 0.08,
		"windup_oy": 0.0,
		"active_oy": 0.06,
		"dust_count": 4,
		"sfx_pitch": 1.02,
		"swing_sfx": "uppercut_whoosh",
		"swing_db": -2.6,
		"hit_sfx": "melee_hit_heavy",
		"hit_db": -2.0,
		"step_scuff": false,
		"anim": "uppercut",
		"shake": 0.19,
		"energy": 22.0,
	},
	AttackKind.LOW_SPIN_CUT: {
		"name": "low_spin_cut",
		"windup": 0.075,
		"active": 0.070,
		"recovery": 0.165,
		"chain_at": 0.48,
		"damage": 21.0,
		"step_vel": 5.0,
		"step_dist": 0.62,
		"reach_x": 2.60,
		"reach_y": 1.40,
		"reach_z": 1.68,
		"kb": Vector3(3.1, 0.85, 0.0),
		"reaction": "light",
		"guard_break": false,
		"heavy": false,
		"is_kick": false,
		"arc_step": 1,
		"vfx_style": "low_arc",
		"arc_tint": SLASH_CYAN_COLOR,
		"arc_scale": 1.22,
		"arc_y": 0.56,
		"windup_tilt": 6.0,
		"active_tilt": -14.0,
		"windup_ox": -0.07,
		"active_ox": 0.12,
		"windup_oy": -0.11,
		"active_oy": -0.13,
		"dust_count": 5,
		"sfx_pitch": 0.94,
		"swing_sfx": "melee_swing_light",
		"swing_db": -2.8,
		"hit_sfx": "melee_hit_light",
		"hit_db": -2.4,
		"step_scuff": false,
		"anim": "attack_2",
		"shake": 0.16,
		"energy": 20.0,
	},
	AttackKind.SNAP_KICK_1: {
		"name": "snap_kick",
		"windup": 0.050,
		"active": 0.055,
		"recovery": 0.130,
		"chain_at": 0.36,
		"damage": 12.0,
		"step_vel": 4.2,
		"step_dist": 0.45,
		"reach_x": 2.18,
		"reach_y": 1.60,
		"reach_z": 1.50,
		"kb": Vector3(4.6, 0.8, 0.0),
		"reaction": "push",
		"guard_break": false,
		"heavy": false,
		"is_kick": true,
		"arc_step": 0,
		"vfx_style": "kick_arc",
		"arc_tint": KICK_ARC_COLOR,
		"arc_scale": 0.94,
		"arc_y": 0.78,
		"windup_tilt": 5.0,
		"active_tilt": -6.0,
		"windup_ox": -0.05,
		"active_ox": 0.09,
		"windup_oy": 0.0,
		"active_oy": 0.0,
		"dust_count": 3,
		"sfx_pitch": 1.04,
		"swing_sfx": "kick_whoosh",
		"swing_db": -2.6,
		"hit_sfx": "kick_hit",
		"hit_db": -2.0,
		"step_scuff": false,
		"anim": "kick",
		"shake": 0.13,
		"energy": 14.0,
	},
	AttackKind.SNAP_KICK_2: {
		"name": "double_snap_kick",
		"windup": 0.050,
		"active": 0.060,
		"recovery": 0.155,
		"chain_at": 0.50,
		"damage": 15.0,
		"step_vel": 5.2,
		"step_dist": 0.58,
		"reach_x": 2.34,
		"reach_y": 1.72,
		"reach_z": 1.52,
		"kb": Vector3(5.5, 1.1, 0.0),
		"reaction": "push",
		"guard_break": false,
		"heavy": false,
		"is_kick": true,
		"arc_step": 1,
		"vfx_style": "kick_arc_high",
		"arc_tint": KICK_HEAVY_COLOR,
		"arc_scale": 1.06,
		"arc_y": 0.92,
		"windup_tilt": 6.0,
		"active_tilt": -7.0,
		"windup_ox": -0.06,
		"active_ox": 0.11,
		"windup_oy": 0.0,
		"active_oy": 0.01,
		"dust_count": 4,
		"sfx_pitch": 1.10,
		"swing_sfx": "kick_whoosh",
		"swing_db": -2.4,
		"hit_sfx": "kick_hit",
		"hit_db": -1.8,
		"step_scuff": false,
		"anim": "kick",
		"shake": 0.16,
		"energy": 16.0,
	},
	AttackKind.PUSH_KICK: {
		"name": "driving_push_kick",
		"windup": 0.080,
		"active": 0.065,
		"recovery": 0.180,
		"chain_at": 0.54,
		"damage": 16.0,
		"step_vel": 6.4,
		"step_dist": 0.80,
		"reach_x": 2.48,
		"reach_y": 1.65,
		"reach_z": 1.55,
		"kb": Vector3(6.6, 1.35, 0.0),
		"reaction": "push",
		"guard_break": false,
		"heavy": true,
		"is_kick": true,
		"arc_step": 0,
		"vfx_style": "push_kick",
		"arc_tint": KICK_ARC_COLOR,
		"arc_scale": 1.14,
		"arc_y": 0.84,
		"windup_tilt": 7.0,
		"active_tilt": -9.0,
		"windup_ox": -0.07,
		"active_ox": 0.13,
		"windup_oy": 0.0,
		"active_oy": 0.0,
		"dust_count": 6,
		"sfx_pitch": 0.94,
		"swing_sfx": "kick_whoosh",
		"swing_db": -2.2,
		"hit_sfx": "kick_hit",
		"hit_db": -1.5,
		"step_scuff": true,
		"anim": "kick",
		"shake": 0.22,
		"energy": 18.0,
	},
	AttackKind.HIGH_ROUNDHOUSE: {
		"name": "high_roundhouse",
		"windup": 0.125,
		"active": 0.075,
		"recovery": 0.215,
		"chain_at": 0.60,
		"damage": 29.0,
		"step_vel": 5.6,
		"step_dist": 0.68,
		"reach_x": 2.58,
		"reach_y": 2.08,
		"reach_z": 1.58,
		"kb": Vector3(6.2, 2.2, 0.0),
		"reaction": "heavy",
		"guard_break": true,
		"heavy": true,
		"is_kick": true,
		"arc_step": 2,
		"vfx_style": "roundhouse",
		"arc_tint": KICK_HEAVY_COLOR,
		"arc_scale": 1.30,
		"arc_y": 1.36,
		"windup_tilt": 6.0,
		"active_tilt": -5.0,
		"windup_ox": -0.08,
		"active_ox": 0.10,
		"windup_oy": 0.0,
		"active_oy": 0.03,
		"dust_count": 6,
		"sfx_pitch": 0.98,
		"swing_sfx": "kick_high_whoosh",
		"swing_db": -2.0,
		"hit_sfx": "kick_hit",
		"hit_db": -1.4,
		"step_scuff": false,
		"anim": "high_kick",
		"shake": 0.27,
		"energy": 24.0,
	},
	AttackKind.LOW_SWEEP: {
		"name": "low_leg_sweep",
		"windup": 0.095,
		"active": 0.075,
		"recovery": 0.205,
		"chain_at": 0.56,
		"damage": 16.0,
		"step_vel": 5.4,
		"step_dist": 0.68,
		"reach_x": 2.52,
		"reach_y": 1.20,
		"reach_z": 1.65,
		"kb": Vector3(2.8, 1.35, 0.0),
		"reaction": "sweep",
		"guard_break": true,
		"heavy": false,
		"is_kick": true,
		"sweep_trip_sec": 0.85,
		"arc_step": 1,
		"vfx_style": "low_sweep",
		"arc_tint": KICK_ARC_COLOR,
		"arc_scale": 1.20,
		"arc_y": 0.24,
		"windup_tilt": 4.0,
		"active_tilt": -6.0,
		"windup_ox": -0.05,
		"active_ox": 0.10,
		"windup_oy": 0.0,
		"active_oy": 0.0,
		"dust_count": 8,
		"sfx_pitch": 1.00,
		"swing_sfx": "sweep_scrape",
		"swing_db": -2.4,
		"hit_sfx": "sweep_trip_hit",
		"hit_db": -1.8,
		"step_scuff": false,
		"anim": "sweep",
		"shake": 0.18,
		"energy": 18.0,
	},
}

var player: CharacterBody3D
var health_component: HealthComponent
var camera_rig: Node3D

var combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _kick_chain_step: int = 0
var _kick_reset_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _attack_anim_timer: float = 0.0

# 3-Phase Melee State Machine
var melee_phase: int = MeleePhase.IDLE
var _active_move_kind: int = AttackKind.NEUTRAL_1
var _phase_timer: float = 0.0
var _phase_duration: float = 0.08
var _melee_facing_dir: int = 1
var _melee_locked_target: Node3D = null
var _melee_damage_cached: float = 17.0
var _melee_kb_mult_cached: float = 1.0
var _hit_enemy_ids: Dictionary = {}
var _active_hit_any: bool = false
var _active_heavy_triggered: bool = false

# Responsive 0.14s input buffer during active/recovery
var _buffered_action: String = ""
var _buffered_dir_input: Vector2 = Vector2.ZERO
var _buffered_facing_dir: int = 1
var _input_buffer_timer: float = 0.0

var _parry_active_timer: float = 0.0
var _parry_cooldown_timer: float = 0.0

var _dodge_timer: float = 0.0
var _dodge_iframes_timer: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _dodge_dir: int = 1

var _lunge_timer: float = 0.0
var _lunge_target: Node3D = null
var _lunge_dir: int = 1
var _pending_parry_target: Node3D = null
var _last_cancel_kind: String = ""

var _shoot_anim_timer: float = 0.0
var _hit_stop_active: bool = false
var _hit_stop_token: int = 0
var _hit_stop_end_usec: int = 0
var _sprite_freeze_timer: float = 0.0
var _active_muzzle_vfx: Array[Dictionary] = []
var _last_wall_usec: int = 0

var _spark_mesh: QuadMesh
var _spark_mat: StandardMaterial3D


func _ready() -> void:
	_spark_mesh = QuadMesh.new()
	_spark_mesh.size = Vector2(0.06, 0.16)
	_spark_mat = VfxFactory.get_soft_spark_material()
	_last_wall_usec = Time.get_ticks_usec()


func _exit_tree() -> void:
	if _hit_stop_active:
		_end_hit_stop()
	for fx in _active_muzzle_vfx:
		var node := fx.get("node") as Node
		if node != null and is_instance_valid(node):
			node.queue_free()
	_active_muzzle_vfx.clear()


func _process(delta: float) -> void:
	var now_usec := Time.get_ticks_usec()
	var unscaled_dt := clampf(float(now_usec - _last_wall_usec) / 1000000.0, 0.0, 0.05) if _last_wall_usec > 0 else delta
	_last_wall_usec = now_usec

	if _hit_stop_active and now_usec >= _hit_stop_end_usec:
		_end_hit_stop()
	if _sprite_freeze_timer > 0.0:
		_sprite_freeze_timer = maxf(0.0, _sprite_freeze_timer - unscaled_dt)

	_update_muzzle_vfx(unscaled_dt)

	if _combo_reset_timer > 0.0 and melee_phase == MeleePhase.IDLE:
		_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
		if _combo_reset_timer <= 0.0:
			combo_step = 0
	if _kick_reset_timer > 0.0 and melee_phase == MeleePhase.IDLE:
		_kick_reset_timer = maxf(0.0, _kick_reset_timer - delta)
		if _kick_reset_timer <= 0.0:
			_kick_chain_step = 0

	if _input_buffer_timer > 0.0:
		_input_buffer_timer = maxf(0.0, _input_buffer_timer - delta)
		if _input_buffer_timer <= 0.0:
			_buffered_action = ""

	_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
	_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)
	_parry_active_timer = maxf(0.0, _parry_active_timer - delta)
	_parry_cooldown_timer = maxf(0.0, _parry_cooldown_timer - delta)
	_dodge_timer = maxf(0.0, _dodge_timer - delta)
	_dodge_iframes_timer = maxf(0.0, _dodge_iframes_timer - delta)
	_dodge_cooldown_timer = maxf(0.0, _dodge_cooldown_timer - delta)
	_shoot_anim_timer = maxf(0.0, _shoot_anim_timer - delta)

	_tick_melee_state_machine(delta)


func is_dodging() -> bool:
	return _dodge_timer > 0.0


func is_dodge_invulnerable() -> bool:
	return _dodge_iframes_timer > 0.0


func get_dodge_progress() -> float:
	if _dodge_timer <= 0.0:
		return 1.0
	return clampf(1.0 - (_dodge_timer / DODGE_DURATION), 0.0, 1.0)


func is_lunging() -> bool:
	return _lunge_timer > 0.0


func is_parrying() -> bool:
	return _parry_active_timer > 0.0


func is_attacking() -> bool:
	return melee_phase != MeleePhase.IDLE or _attack_anim_timer > 0.0


func is_shooting() -> bool:
	return _shoot_anim_timer > 0.0


func get_dodge_dir() -> int:
	return _dodge_dir


func get_melee_phase() -> int:
	return melee_phase


func get_active_move_kind() -> int:
	return _active_move_kind


func get_active_move_name() -> String:
	var spec: Dictionary = MOVE_SPECS.get(_active_move_kind, {})
	return str(spec.get("name", ""))


func get_active_move_anim() -> String:
	var spec: Dictionary = MOVE_SPECS.get(_active_move_kind, {})
	return str(spec.get("anim", "attack"))


func get_phase_progress() -> float:
	if melee_phase == MeleePhase.IDLE:
		return 0.0
	return clampf(1.0 - (_phase_timer / maxf(0.001, _phase_duration)), 0.0, 1.0)


func is_sprite_hitstop_frozen() -> bool:
	return _sprite_freeze_timer > 0.0


func get_melee_motion_pose() -> Dictionary:
	if melee_phase == MeleePhase.IDLE:
		return {"tilt_deg": 0.0, "offset_x": 0.0, "offset_y": 0.0}
	var spec: Dictionary = MOVE_SPECS.get(_active_move_kind, MOVE_SPECS[AttackKind.NEUTRAL_1])
	var fdir := float(_melee_facing_dir)
	var t := clampf(1.0 - (_phase_timer / maxf(0.001, _phase_duration)), 0.0, 1.0)
	var w_tilt := float(spec.get("windup_tilt", 8.0)) * fdir
	var a_tilt := float(spec.get("active_tilt", -12.0)) * fdir
	var w_ox := float(spec.get("windup_ox", -0.08)) * fdir
	var a_ox := float(spec.get("active_ox", 0.12)) * fdir
	var w_oy := float(spec.get("windup_oy", 0.0))
	var a_oy := float(spec.get("active_oy", 0.0))

	match melee_phase:
		MeleePhase.WINDUP:
			var ease_w := sin(t * PI * 0.5)
			return {
				"tilt_deg": lerpf(0.0, w_tilt, ease_w),
				"offset_x": lerpf(0.0, w_ox, ease_w),
				"offset_y": lerpf(0.0, w_oy, ease_w),
			}
		MeleePhase.ACTIVE:
			var snap_a := 1.0 - pow(1.0 - t, 2.6)
			return {
				"tilt_deg": lerpf(w_tilt * 0.35, a_tilt, snap_a),
				"offset_x": lerpf(w_ox * 0.35, a_ox, snap_a),
				"offset_y": lerpf(w_oy * 0.35, a_oy, snap_a),
			}
		_:
			var ease_r := t * t * (3.0 - 2.0 * t)
			return {
				"tilt_deg": lerpf(a_tilt, 0.0, ease_r),
				"offset_x": lerpf(a_ox, 0.0, ease_r),
				"offset_y": lerpf(a_oy, 0.0, ease_r),
			}


func _find_magnetic_target(facing_dir: int, max_range: float, require_parry_window: bool) -> Node3D:
	if player == null or get_tree() == null:
		return null
	var best: Node3D = null
	var best_dist := INF
	for enemy_node in get_tree().get_nodes_in_group("enemies"):
		var enemy := enemy_node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_alive") and not bool(enemy.call("is_alive")):
			continue
		if require_parry_window:
			if not (enemy.has_method("is_in_parry_window") and bool(enemy.call("is_in_parry_window"))):
				continue

		var delta_pos := enemy.global_position - player.global_position
		if absf(delta_pos.y) > MELEE_RANGE_Y + 0.35 or absf(delta_pos.z) > MELEE_RANGE_Z + 0.15:
			continue
		if not require_parry_window and (delta_pos.x * float(facing_dir)) < -0.65:
			continue
		var d_x := absf(delta_pos.x)
		if d_x <= max_range and d_x < best_dist:
			best_dist = d_x
			best = enemy
	return best


func tick_lunge(delta: float) -> void:
	if _lunge_timer <= 0.0 or player == null:
		return
	_lunge_timer = maxf(0.0, _lunge_timer - delta)

	var target := _lunge_target
	if target == null or not is_instance_valid(target) or (target.has_method("is_alive") and not bool(target.call("is_alive"))):
		_finish_pending_lunge()
		return

	var dx := target.global_position.x - player.global_position.x
	var dir := 1 if dx >= 0.0 else -1
	_lunge_dir = dir
	_melee_facing_dir = dir
	if player.has_method("set_facing_dir"):
		player.call("set_facing_dir", dir)

	var desired_x := target.global_position.x - float(dir) * LUNGE_STOP_DISTANCE
	var gap := desired_x - player.global_position.x
	var spd := clampf(absf(gap) / maxf(delta, 0.014), 14.0, 36.0)
	player.velocity.x = signf(gap) * spd if absf(gap) > 0.08 else 0.0
	var dz := target.global_position.z - player.global_position.z
	player.velocity.z = clampf(dz * 14.0, -5.0, 5.0)

	var dist_x := absf(dx)
	var stop_thresh := 1.48 if _pending_parry_target != null else (MELEE_RANGE_X * 0.84)
	if dist_x <= stop_thresh or _lunge_timer <= 0.0:
		_finish_pending_lunge()


func _finish_pending_lunge() -> void:
	_lunge_timer = 0.0
	var target := _lunge_target
	_lunge_target = null
	if player != null:
		player.velocity.x = float(_lunge_dir) * 2.2
		player.velocity.z = 0.0
	if _pending_parry_target != null:
		var p_target := _pending_parry_target
		_pending_parry_target = null
		if p_target != null and is_instance_valid(p_target) and p_target.has_method("is_alive") and bool(p_target.call("is_alive")):
			_execute_parry_counter(p_target, _lunge_dir)
		return
	if melee_phase == MeleePhase.WINDUP:
		_melee_locked_target = target
		_enter_active_phase()


func try_attack(facing_dir: int, dir_input: Vector2 = Vector2.ZERO) -> bool:
	return _request_melee_action("attack", facing_dir, dir_input)


func try_kick(facing_dir: int, dir_input: Vector2 = Vector2.ZERO) -> bool:
	return _request_melee_action("kick", facing_dir, dir_input)


func _request_melee_action(kind_str: String, facing_dir: int, dir_input: Vector2) -> bool:
	if player == null or _dodge_timer > 0.0 or _pending_parry_target != null:
		return false

	# Input buffer during active/recovery/late windup so combos chain smoothly without mashing
	if melee_phase != MeleePhase.IDLE or _attack_cooldown_timer > 0.0:
		var can_buffer := false
		if melee_phase == MeleePhase.ACTIVE or melee_phase == MeleePhase.RECOVERY:
			can_buffer = true
		elif melee_phase == MeleePhase.WINDUP and _phase_timer <= 0.05:
			can_buffer = true
		elif _attack_cooldown_timer <= INPUT_BUFFER_WINDOW:
			can_buffer = true
		if can_buffer:
			_buffered_action = kind_str
			_buffered_dir_input = dir_input
			_buffered_facing_dir = facing_dir
			_input_buffer_timer = INPUT_BUFFER_WINDOW
			return true
		return false

	var move_kind := _resolve_directional_move(kind_str, facing_dir, dir_input)
	var eff_dir := facing_dir
	if absf(dir_input.x) > 0.35:
		eff_dir = 1 if dir_input.x > 0.0 else -1
		if player.has_method("set_facing_dir"):
			player.call("set_facing_dir", eff_dir)
	_start_melee_move(move_kind, eff_dir)
	return true


func _resolve_directional_move(kind_str: String, facing_dir: int, dir_input: Vector2) -> int:
	var has_up := dir_input.y > 0.45
	var has_down := dir_input.y < -0.45
	var has_horiz := absf(dir_input.x) > 0.35
	var has_forward := has_horiz and ((dir_input.x * float(facing_dir)) > 0.35 or true)

	if kind_str == "kick":
		if has_up:
			_kick_chain_step = 0
			return AttackKind.HIGH_ROUNDHOUSE
		if has_down:
			_kick_chain_step = 0
			return AttackKind.LOW_SWEEP
		if has_forward and has_horiz:
			_kick_chain_step = 0
			return AttackKind.PUSH_KICK
		var kick_move := AttackKind.SNAP_KICK_2 if _kick_chain_step == 1 else AttackKind.SNAP_KICK_1
		_kick_chain_step = 1 if _kick_chain_step == 0 else 0
		_kick_reset_timer = KICK_CHAIN_RESET_TIME
		return kick_move

	# Strike moveset
	if has_up:
		combo_step = 0
		return AttackKind.RISING_UPPERCUT
	if has_down:
		combo_step = 0
		return AttackKind.LOW_SPIN_CUT
	if has_forward and has_horiz:
		combo_step = 0
		return AttackKind.LUNGE_STRIKE

	var step_move := AttackKind.NEUTRAL_1
	if combo_step == 1:
		step_move = AttackKind.NEUTRAL_2
	elif combo_step >= 2:
		step_move = AttackKind.NEUTRAL_3
	combo_step = (combo_step + 1) % 3
	_combo_reset_timer = COMBO_RESET_TIME
	return step_move


func _start_melee_move(move_kind: int, facing_dir: int) -> void:
	var spec: Dictionary = MOVE_SPECS.get(move_kind, MOVE_SPECS[AttackKind.NEUTRAL_1])
	_active_move_kind = move_kind
	_melee_facing_dir = 1 if facing_dir >= 0 else -1
	_hit_enemy_ids.clear()
	_active_hit_any = false
	_active_heavy_triggered = false
	_buffered_action = ""
	_input_buffer_timer = 0.0

	var is_kick := bool(spec.get("is_kick", false))
	var dmg := float(spec.get("damage", 17.0)) + float(GameState.melee_upgrade_level) * (4.0 if is_kick else 6.0)
	if not is_kick:
		if GameState.weapon_mk2_unlocked:
			dmg += 10.0
		if GameState.sora_weapon_upgraded:
			dmg += 5.0
	else:
		if GameState.weapon_mk2_unlocked:
			dmg += 4.0
	_melee_damage_cached = dmg
	_melee_kb_mult_cached = 1.0 + float(GameState.melee_upgrade_level) * 0.14

	var windup_sec := float(spec.get("windup", 0.06))
	var active_sec := float(spec.get("active", 0.06))
	var recov_sec := float(spec.get("recovery", 0.15))

	melee_phase = MeleePhase.WINDUP
	_phase_duration = windup_sec
	_phase_timer = windup_sec
	_attack_anim_timer = windup_sec + active_sec + recov_sec
	_attack_cooldown_timer = ATTACK_COOLDOWN

	var lunge_cap := MAGNETIC_LUNGE_RANGE if move_kind != AttackKind.LOW_SWEEP else 3.2
	var target := _find_magnetic_target(_melee_facing_dir, lunge_cap, false)
	_melee_locked_target = target
	if target != null:
		var gap_x := absf(target.global_position.x - player.global_position.x)
		var lunge_dir := 1 if target.global_position.x >= player.global_position.x else -1
		_melee_facing_dir = lunge_dir
		if player.has_method("set_facing_dir"):
			player.call("set_facing_dir", lunge_dir)
		if gap_x > 1.60 and _has_safe_ground_ahead(lunge_dir, minf(gap_x - 0.85, 1.85)):
			_lunge_target = target
			_lunge_dir = lunge_dir
			_lunge_timer = clampf(gap_x / 34.0, windup_sec * 0.7, maxf(windup_sec, 0.10))
			_pending_parry_target = null
			player.velocity.x = float(lunge_dir) * 22.0
			if player.is_on_floor() and (gap_x > 2.15 or bool(spec.get("step_scuff", false))):
				_play_combat_sfx("combat_step_scuff", -7.5, 0.06, 1.04)
		else:
			# Subtle anticipation pull-back deceleration during windup
			player.velocity.x *= 0.45
	else:
		player.velocity.x *= 0.45

	action_triggered.emit("kick" if is_kick else "attack")


func _tick_melee_state_machine(delta: float) -> void:
	if melee_phase == MeleePhase.IDLE:
		if not _buffered_action.is_empty() and _input_buffer_timer > 0.0 and _attack_cooldown_timer <= 0.0:
			var act := _buffered_action
			var bdir := _buffered_dir_input
			var bface := _buffered_facing_dir
			_buffered_action = ""
			_input_buffer_timer = 0.0
			_request_melee_action(act, bface, bdir)
		return

	if player == null or _dodge_timer > 0.0:
		return

	_phase_timer = maxf(0.0, _phase_timer - delta)

	match melee_phase:
		MeleePhase.WINDUP:
			if _phase_timer <= 0.0 and _lunge_timer <= 0.0:
				_enter_active_phase()
		MeleePhase.ACTIVE:
			_resolve_active_melee_hits()
			if _phase_timer <= 0.0:
				_enter_recovery_phase()
		MeleePhase.RECOVERY:
			var spec: Dictionary = MOVE_SPECS.get(_active_move_kind, MOVE_SPECS[AttackKind.NEUTRAL_1])
			var chain_at := float(spec.get("chain_at", 0.50))
			var rec_progress := 1.0 - (_phase_timer / maxf(0.001, _phase_duration))
			if not _buffered_action.is_empty() and _input_buffer_timer > 0.0 and rec_progress >= chain_at:
				var act := _buffered_action
				var bdir := _buffered_dir_input
				var bface := _buffered_facing_dir
				_buffered_action = ""
				_input_buffer_timer = 0.0
				melee_phase = MeleePhase.IDLE
				_attack_cooldown_timer = 0.0
				_request_melee_action(act, bface, bdir)
				return
			if _phase_timer <= 0.0:
				melee_phase = MeleePhase.IDLE
				_melee_locked_target = null
				_hit_enemy_ids.clear()


func _enter_active_phase() -> void:
	var spec: Dictionary = MOVE_SPECS.get(_active_move_kind, MOVE_SPECS[AttackKind.NEUTRAL_1])
	var active_sec := float(spec.get("active", 0.06))
	melee_phase = MeleePhase.ACTIVE
	_phase_duration = active_sec
	_phase_timer = active_sec

	var swing_sfx := str(spec.get("swing_sfx", "melee_swing_light"))
	var swing_db := float(spec.get("swing_db", -2.8))
	var swing_pitch := float(spec.get("sfx_pitch", 1.0))
	_play_combat_sfx(swing_sfx, swing_db, 0.06, swing_pitch)
	if bool(spec.get("step_scuff", false)) and player.is_on_floor():
		_play_combat_sfx("combat_step_scuff", -8.0, 0.06, 1.0)

	# Ground-raycast safe forward step-in during active strike
	var step_vel := float(spec.get("step_vel", 4.6))
	var step_dist := float(spec.get("step_dist", 0.65))
	if _melee_locked_target != null and is_instance_valid(_melee_locked_target):
		var gap_x := absf(_melee_locked_target.global_position.x - player.global_position.x)
		if gap_x <= STEP_IN_LUNGE_RANGE and gap_x > 0.72 and _has_safe_ground_ahead(_melee_facing_dir, minf(step_dist, gap_x - 0.70)):
			var desired_step := minf(step_dist, maxf(0.0, gap_x - 0.80))
			player.velocity.x = float(_melee_facing_dir) * clampf(desired_step * 11.2, step_vel * 0.75, step_vel * 1.18)
		elif _has_safe_ground_ahead(_melee_facing_dir, minf(step_dist, 0.95)):
			player.velocity.x = float(_melee_facing_dir) * step_vel * 0.72
	elif _has_safe_ground_ahead(_melee_facing_dir, step_dist):
		player.velocity.x = float(_melee_facing_dir) * step_vel

	# Ground dust puff on heavy step-ins, lunges, kicks, and sweeps
	var dust_ct := int(spec.get("dust_count", 0))
	if dust_ct > 0 and player.is_on_floor() and player.has_method("spawn_combat_dust_puff"):
		var dust_fwd := 0.48 if _active_move_kind == AttackKind.LOW_SWEEP else 0.25
		var dust_y := -0.02 if _active_move_kind == AttackKind.LOW_SWEEP else 0.0
		player.call("spawn_combat_dust_puff", player.global_position + Vector3(float(_melee_facing_dir) * dust_fwd, dust_y, 0.0), dust_ct)

	# Directional slash / kick / piercing streak VFX
	var arc_y := float(spec.get("arc_y", 1.06))
	var arc_origin := player.global_position + Vector3(0.0, arc_y, 0.07)
	var arc_step := int(spec.get("arc_step", 0))
	var arc_tint: Color = spec.get("arc_tint", SLASH_CYAN_COLOR)
	var arc_scale := float(spec.get("arc_scale", 1.0))
	var vfx_style := str(spec.get("vfx_style", "slash"))
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("spawn_melee_slash_arc"):
		cfx.call("spawn_melee_slash_arc", arc_origin, _melee_facing_dir, arc_step, false, arc_tint, arc_scale, vfx_style)
	else:
		SlashArcVFX.spawn_slash_arc(_get_vfx_host(), arc_origin, _melee_facing_dir, arc_step, false, arc_tint, arc_scale, vfx_style)

	if _active_move_kind == AttackKind.LUNGE_STRIKE:
		_spawn_lunge_pierce_streak(arc_origin + Vector3(float(_melee_facing_dir) * 0.35, 0.0, 0.02), _melee_facing_dir, arc_tint)

	_resolve_active_melee_hits()


func _enter_recovery_phase() -> void:
	var spec: Dictionary = MOVE_SPECS.get(_active_move_kind, MOVE_SPECS[AttackKind.NEUTRAL_1])
	var recov_sec := float(spec.get("recovery", 0.15))
	melee_phase = MeleePhase.RECOVERY
	_phase_duration = recov_sec
	_phase_timer = recov_sec


func _has_safe_ground_ahead(dir: int, dist: float) -> bool:
	if player == null or player.get_world_3d() == null:
		return true
	if not player.is_on_floor():
		return true
	var space := player.get_world_3d().direct_space_state
	if space == null:
		return true
	var probe_start := player.global_position + Vector3(float(dir) * dist, 0.35, 0.0)
	var probe_end := probe_start + Vector3(0.0, -1.65, 0.0)
	var query := PhysicsRayQueryParameters3D.create(probe_start, probe_end, 1 | 16)
	var hit := space.intersect_ray(query)
	return not hit.is_empty()


func cancel_melee_for_defense(cancel_kind: String) -> bool:
	var was_melee := (melee_phase != MeleePhase.IDLE or _attack_anim_timer > 0.0 or _lunge_timer > 0.0 or _attack_cooldown_timer > 0.0)
	melee_phase = MeleePhase.IDLE
	_phase_timer = 0.0
	_attack_anim_timer = 0.0
	_attack_cooldown_timer = 0.0
	_lunge_timer = 0.0
	_lunge_target = null
	_melee_locked_target = null
	_pending_parry_target = null
	_hit_enemy_ids.clear()
	_buffered_action = ""
	_input_buffer_timer = 0.0
	if was_melee:
		_last_cancel_kind = cancel_kind
	return was_melee


func get_last_cancel_kind() -> String:
	return _last_cancel_kind


func _resolve_active_melee_hits() -> void:
	if player == null or get_tree() == null:
		return
	var spec: Dictionary = MOVE_SPECS.get(_active_move_kind, MOVE_SPECS[AttackKind.NEUTRAL_1])
	var reach_x_base := float(spec.get("reach_x", MELEE_RANGE_X))
	var reach_y := float(spec.get("reach_y", MELEE_RANGE_Y))
	var reach_z := float(spec.get("reach_z", MELEE_RANGE_Z))
	var base_kb: Vector3 = spec.get("kb", Vector3(2.8, 1.2, 0.0))
	var reaction_kind := str(spec.get("reaction", "light"))
	var is_guard_break := bool(spec.get("guard_break", false))
	var is_heavy_move := bool(spec.get("heavy", false))
	var is_kick := bool(spec.get("is_kick", false))
	var energy_gain := float(spec.get("energy", 20.0))
	var move_shake := float(spec.get("shake", 0.16))

	var hit_this_frame := false
	var guarded_only := true
	var heavy_this_frame := is_heavy_move

	for enemy_node in get_tree().get_nodes_in_group("enemies"):
		var enemy := enemy_node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var eid := enemy.get_instance_id()
		if _hit_enemy_ids.has(eid):
			continue
		if enemy.has_method("is_alive") and not bool(enemy.call("is_alive")):
			continue

		var delta_pos := enemy.global_position - player.global_position
		if enemy != _melee_locked_target and (delta_pos.x * float(_melee_facing_dir)) < -0.50:
			continue
		var reach_x := reach_x_base + (0.42 if enemy == _melee_locked_target else 0.0)
		if absf(delta_pos.x) > reach_x or absf(delta_pos.y) > reach_y or absf(delta_pos.z) > reach_z:
			continue

		_hit_enemy_ids[eid] = true
		var kb_vec := Vector3(float(_melee_facing_dir) * base_kb.x * _melee_kb_mult_cached, base_kb.y, 0.0)
		var hit_info := {
			"kind": reaction_kind,
			"guard_break": is_guard_break,
			"is_kick": is_kick,
			"sweep_trip_sec": float(spec.get("sweep_trip_sec", 0.0)),
			"move_name": str(spec.get("name", "")),
		}

		if enemy.has_method("receive_player_hit"):
			var hit_outcome: Variant = enemy.call("receive_player_hit", _melee_damage_cached, player.global_position, kb_vec, hit_info)
			var outcome_str := str(hit_outcome) if hit_outcome != null else "HIT"
			hit_this_frame = true
			_active_hit_any = true

			if outcome_str == "GUARDED" or outcome_str == "SHIELDED":
				GameState.add_sidearm_energy(8.0)
				continue

			guarded_only = false
			var was_guard_break := (outcome_str == "GUARD_BROKEN")
			GameState.add_sidearm_energy(energy_gain + (10.0 if was_guard_break else 0.0))
			var is_stunned := int(enemy.get("state")) == EnemyBase.AIState.STUNNED
			var is_crit: bool = is_heavy_move or is_stunned or was_guard_break
			if is_stunned or was_guard_break:
				heavy_this_frame = true
			var col := Color("#ffbe4f") if is_crit else (Color("#ffe29e") if is_kick else Color.WHITE)
			GameState.spawn_floating_text(enemy.global_position + Vector3(0, 1.85, 0), "-%d" % int(round(_melee_damage_cached)), col)
			var spark_tint := Color("#ffd25a") if is_crit else (KICK_ARC_COLOR if is_kick else SLASH_CYAN_COLOR)
			_spawn_impact_sparks(enemy.global_position + Vector3(0.0, 1.05, 0.12), spark_tint, _melee_facing_dir, 14 if is_crit else 10)

	if hit_this_frame:
		if guarded_only:
			_sprite_freeze_timer = maxf(_sprite_freeze_timer, 0.025)
			_trigger_shake(0.09, Vector2(float(_melee_facing_dir), 0.10))
		else:
			var play_heavy := heavy_this_frame and not _active_heavy_triggered
			if play_heavy:
				_active_heavy_triggered = true
			var hit_sfx := str(spec.get("hit_sfx", "melee_hit_light"))
			if not is_kick and heavy_this_frame and hit_sfx == "melee_hit_light":
				hit_sfx = "melee_hit_heavy"
			var hit_db := float(spec.get("hit_db", -2.2))
			if heavy_this_frame:
				hit_db = maxf(hit_db, -1.6)
			var hit_pitch := 0.94 if (heavy_this_frame and hit_sfx == "kick_hit") else (1.04 if (is_kick and not heavy_this_frame) else 1.0)
			_play_combat_sfx(hit_sfx, hit_db, 0.06, hit_pitch)
			_trigger_hit_stop(HIT_STOP_HEAVY if heavy_this_frame else HIT_STOP_NORMAL, heavy_this_frame)
			_sprite_freeze_timer = maxf(_sprite_freeze_timer, 0.058 if heavy_this_frame else 0.038)
			_trigger_shake(maxf(move_shake, 0.24 if heavy_this_frame else 0.15), Vector2(float(_melee_facing_dir), 0.18))


func try_parry(facing_dir: int) -> bool:
	if _parry_cooldown_timer > 0.0 or _dodge_timer > 0.0 or player == null:
		return false

	# Instant Parry-Cancel out of windup/active/recovery
	cancel_melee_for_defense("parry_cancel")

	if GameState.active_tutorial_kind == "parry":
		GameState.complete_combat_tutorial("parry")

	var parry_win := PARRY_WINDOW * (1.35 if GameState.mara_parry_installed else 1.0)
	_parry_active_timer = parry_win
	_parry_cooldown_timer = PARRY_COOLDOWN
	action_triggered.emit("parry")

	var enemy := _find_magnetic_target(facing_dir, PARRY_COUNTER_RANGE, true)
	if enemy != null:
		var dir_to := 1 if enemy.global_position.x >= player.global_position.x else -1
		if player.has_method("set_facing_dir"):
			player.call("set_facing_dir", dir_to)
		var gap_x := absf(enemy.global_position.x - player.global_position.x)
		if gap_x > 1.55:
			if enemy.has_method("hold_for_parry_lunge"):
				enemy.call("hold_for_parry_lunge", 0.14)
			_lunge_target = enemy
			_lunge_dir = dir_to
			_lunge_timer = clampf(gap_x / 42.0, 0.035, 0.085)
			_pending_parry_target = enemy
			player.velocity.x = float(dir_to) * 32.0
			return true
		_execute_parry_counter(enemy, dir_to)
		return true
	return true


func _execute_parry_counter(enemy: Node3D, facing_dir: int) -> void:
	_parry_active_timer = 0.0
	var counter_dmg := PARRY_COUNTER_DAMAGE + float(GameState.melee_upgrade_level) * 6.0 + (10.0 if GameState.weapon_mk2_unlocked else 0.0) + (5.0 if GameState.sora_weapon_upgraded else 0.0)
	var enemy_pos := enemy.global_position
	if enemy.has_method("apply_parry_counter"):
		enemy.call("apply_parry_counter", counter_dmg, PARRY_STUN_DURATION, player.global_position)
	GameState.add_sidearm_energy(40.0)
	_play_combat_sfx("parry_clang", 0.0, 0.04)
	_sprite_freeze_timer = maxf(_sprite_freeze_timer, 0.072)
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("trigger_parry_impact"):
		cfx.call("trigger_parry_impact", enemy_pos, facing_dir, player.global_position)
	else:
		_trigger_hit_stop(HIT_STOP_HEAVY, true)
		_trigger_shake(0.38, Vector2(float(facing_dir), 0.25))
		_spawn_impact_sparks(enemy_pos + Vector3(0.0, 1.15, 0.15), Color("#ffd25a"), facing_dir, 18)
	GameState.spawn_floating_text(enemy_pos + Vector3(0, 2.0, 0), "COUNTER -%d" % int(round(counter_dmg)), Color("#ffe24a"))
	combat_callout.emit("PARRY COUNTER!", enemy_pos + Vector3(0, 2.3, 0), Color("#ffe24a"))


func try_dodge(move_dir: int) -> bool:
	if _dodge_cooldown_timer > 0.0 or player == null:
		return false
	if GameState.active_tutorial_kind == "dodge":
		GameState.complete_combat_tutorial("dodge")

	# Instant Dodge-Cancel out of windup/active/recovery
	cancel_melee_for_defense("dodge_cancel")
	_dodge_dir = move_dir if move_dir != 0 else 1
	_dodge_timer = DODGE_DURATION
	_dodge_iframes_timer = DODGE_IFRAMES
	_dodge_cooldown_timer = DODGE_COOLDOWN * (0.75 if GameState.mara_reflex_installed else 1.0)
	_parry_active_timer = 0.0
	_play_combat_sfx("dive_dodge", -3.0, 0.06)
	action_triggered.emit("dodge")
	return true


func try_shoot(facing_dir: int) -> bool:
	if player == null or GameState.sidearm_energy < 100.0:
		if GameState.sidearm_energy < 100.0:
			GameState.push_notification("SIDEARM CHARGING (%d%%)" % int(GameState.sidearm_energy))
		return false

	var best_enemy: Node3D = null
	var best_dist := INF

	for enemy_node in get_tree().get_nodes_in_group("enemies"):
		var enemy := enemy_node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_alive") and not enemy.call("is_alive"):
			continue
		var dx := enemy.global_position.x - player.global_position.x
		var dy := absf(enemy.global_position.y - player.global_position.y)
		var dz := absf(enemy.global_position.z - player.global_position.z)
		if (dx * float(facing_dir)) < -0.35:
			continue
		if absf(dx) <= SIDEARM_RANGE and dy <= 2.4 and dz <= 1.7:
			var d := absf(dx)
			if d < best_dist:
				best_dist = d
				best_enemy = enemy

	if not GameState.consume_sidearm_charge():
		return false

	cancel_melee_for_defense("shoot_cancel")
	_shoot_anim_timer = 0.24
	_play_combat_sfx("gun_fire", -1.2, 0.05)
	action_triggered.emit("shoot")

	var muzzle := player.global_position + Vector3(float(facing_dir) * 0.58, 1.24, 0.10)
	var end_pos := muzzle + Vector3(float(facing_dir) * SIDEARM_RANGE, 0.0, 0.0)

	if best_enemy != null:
		end_pos = best_enemy.global_position + Vector3(0.0, 1.02, 0.08)
		var is_finisher := best_dist <= SIDEARM_POINT_BLANK_RANGE
		var dmg := (SIDEARM_FINISHER_DAMAGE if is_finisher else SIDEARM_DAMAGE) + float(GameState.sidearm_upgrade_level) * 12.0
		if GameState.weapon_mk2_unlocked:
			dmg += 15.0
		if GameState.sora_weapon_upgraded:
			dmg += 15.0
		if best_enemy.has_method("receive_player_hit"):
			best_enemy.call("receive_player_hit", dmg, player.global_position, Vector3(float(facing_dir) * 7.5, 2.1, 0.0), {"kind": "sidearm", "guard_break": true})
		var glow_col := GameState.get_active_glow_color(false)
		_spawn_impact_sparks(end_pos, Color("#ffae52"), facing_dir, 16)
		_trigger_hit_stop(HIT_STOP_HEAVY if is_finisher else HIT_STOP_NORMAL, is_finisher)
		_trigger_shake(0.26 if is_finisher else 0.12, Vector2(-float(facing_dir), 0.15))
		GameState.spawn_floating_text(end_pos + Vector3(0, 0.9, 0), ("FINISHER -%d" if is_finisher else "-%d") % int(round(dmg)), Color("#ffcf7a"))
		if is_finisher:
			combat_callout.emit("POINT-BLANK FINISHER!", best_enemy.global_position + Vector3(0, 2.3, 0), glow_col)
		else:
			combat_callout.emit("CHARGED SHOT!", best_enemy.global_position + Vector3(0, 2.3, 0), Color("#ffcf7a"))
	else:
		_trigger_shake(0.12, Vector2(-float(facing_dir), 0.10))

	_spawn_muzzle_fx(muzzle, end_pos, facing_dir)
	return true


func receive_enemy_attack(attacker: Node3D, damage: float, is_unblockable: bool) -> String:
	if GameState.is_ui_open() or GameState.player_invulnerable:
		return "IGNORED"
	if _dodge_iframes_timer > 0.0:
		if is_unblockable:
			GameState.add_sidearm_energy(35.0)
			GameState.spawn_floating_text(player.global_position + Vector3(0, 2.0, 0), "DODGE +35%", Color("#4ecdc4"))
			combat_callout.emit("DODGE +35% CHARGE", player.global_position + Vector3(0, 2.2, 0), Color("#4ecdc4"))
			if attacker != null and is_instance_valid(attacker) and attacker.has_method("on_heavy_attack_dodged"):
				attacker.call("on_heavy_attack_dodged")
		else:
			combat_callout.emit("EVADED", player.global_position + Vector3(0, 2.2, 0), Color("#9fd8e8"))
		return "EVADED"
	if GameState.is_player_invulnerable():
		return "IGNORED"

	if not is_unblockable and _parry_active_timer > 0.0:
		var facing := 1 if (attacker.global_position.x >= player.global_position.x) else -1
		_execute_parry_counter(attacker, facing)
		return "PARRIED"

	if GameState.god_mode:
		if health_component != null:
			health_component.trigger_subtle_flash(0.24, 0.07)
		return "IGNORED"

	if health_component != null:
		if health_component.take_damage(damage, attacker):
			cancel_melee_for_defense("hurt_interrupt")
			var hit_dir := 1.0 if (attacker == null or player.global_position.x >= attacker.global_position.x) else -1.0
			_trigger_shake(0.34, Vector2(hit_dir, 0.20))
			_spawn_impact_sparks(player.global_position + Vector3(0, 1.0, 0.1), Color("#ff4256"), int(hit_dir), 14)
			GameState.spawn_floating_text(player.global_position + Vector3(0, 1.9, 0), "-%d" % int(round(damage)), Color("#ff4d5e"))
			return "HIT"
	return "IGNORED"


func trigger_boss_stagger_feedback(world_pos: Vector3) -> void:
	_play_combat_sfx("enemy_stagger", -1.5, 0.05)
	_trigger_hit_stop(HIT_STOP_HEAVY, true)
	_trigger_shake(0.28, Vector2(0.0, -0.35))
	_spawn_impact_sparks(world_pos + Vector3(0.0, 1.1, 0.15), Color("#ffd25a"), 1, 16)


func _play_combat_sfx(sfx_id: String, volume_db: float = 0.0, pitch_jitter: float = 0.06, base_pitch: float = 1.0) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", sfx_id, volume_db, pitch_jitter, base_pitch)


func _trigger_hit_stop(duration: float, heavy: bool = false) -> void:
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("trigger_melee_hitstop"):
		cfx.call("trigger_melee_hitstop", heavy)
		return
	if get_tree() == null or duration <= 0.0:
		return
	var dur := clampf(duration, 0.015, 0.12)
	var now_usec := Time.get_ticks_usec()
	var target_end := now_usec + int(round(dur * 1000000.0))
	_hit_stop_end_usec = maxi(_hit_stop_end_usec, target_end)
	_hit_stop_token += 1
	var my_token := _hit_stop_token
	_hit_stop_active = true
	Engine.time_scale = 0.08
	get_tree().create_timer(dur, true, false, true).timeout.connect(func() -> void:
		if _hit_stop_token == my_token:
			_end_hit_stop()
	)


func _end_hit_stop() -> void:
	_hit_stop_active = false
	_hit_stop_end_usec = 0
	if GameState.active_tutorial_kind.is_empty():
		Engine.time_scale = 1.0
	else:
		Engine.time_scale = 0.2


func _trigger_shake(strength: float, dir: Vector2 = Vector2.ZERO) -> void:
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("request_shake"):
		cfx.call("request_shake", strength, dir)
		return
	if camera_rig != null and camera_rig.has_method("add_shake"):
		camera_rig.call("add_shake", strength, dir)


func _get_vfx_host() -> Node:
	if get_tree() == null:
		return null
	if get_tree().current_scene != null:
		return get_tree().current_scene
	if player != null and player.get_parent() != null:
		return player.get_parent()
	return get_tree().root


func _spawn_impact_sparks(world_pos: Vector3, tint: Color, dir_x: int = 1, amount_ct: int = 12) -> void:
	var scene_root := _get_vfx_host()
	if scene_root == null:
		return
	var hit_vec := Vector3(float(dir_x), 0.32, 0.0)
	CombatImpactVFX.spawn_impact_sparks(scene_root, world_pos, hit_vec, tint, amount_ct, 1.0)


func _spawn_lunge_pierce_streak(origin: Vector3, facing_dir: int, tint: Color) -> void:
	var scene_root := _get_vfx_host()
	if DisplayServer.get_name() == "headless" or scene_root == null:
		return
	var streak := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.35, 0.085, 0.03)
	streak.mesh = box
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.88)
	streak.material_override = mat
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene_root.add_child(streak)
	streak.global_position = origin + Vector3(float(facing_dir) * 1.05, 0.0, 0.04)
	_active_muzzle_vfx.append({"node": streak, "kind": "streak", "age": 0.0, "life": 0.115, "start_alpha": 0.88})


func _update_muzzle_vfx(unscaled_dt: float) -> void:
	if _active_muzzle_vfx.is_empty():
		return
	var i := _active_muzzle_vfx.size() - 1
	while i >= 0:
		var fx: Dictionary = _active_muzzle_vfx[i]
		var node := fx.get("node") as Node
		fx["age"] = float(fx["age"]) + unscaled_dt
		var age := float(fx["age"])
		var life := float(fx["life"])
		if node == null or not is_instance_valid(node) or age >= life:
			if node != null and is_instance_valid(node):
				node.queue_free()
			_active_muzzle_vfx.remove_at(i)
			i -= 1
			continue

		var t := clampf(age / life, 0.0, 1.0)
		var kind := str(fx.get("kind", ""))
		if kind == "light" and node is OmniLight3D:
			var l := node as OmniLight3D
			l.light_energy = lerpf(float(fx["start_energy"]), 0.0, t * t)
		elif kind == "burst" and node is MeshInstance3D:
			var b := node as MeshInstance3D
			b.scale = Vector3(1.0 + 0.45 * t, maxf(0.35, 1.0 - 0.60 * t), 1.0)
			var mat := b.material_override as StandardMaterial3D
			if mat != null:
				mat.albedo_color.a = 1.0 - t
		elif kind == "streak" and node is MeshInstance3D:
			var s := node as MeshInstance3D
			var fade_t := clampf((age - 0.03) / maxf(0.01, life - 0.03), 0.0, 1.0)
			s.scale.y = lerpf(1.0, 0.14, fade_t)
			var mat := s.material_override as StandardMaterial3D
			if mat != null:
				mat.albedo_color.a = float(fx["start_alpha"]) * (1.0 - fade_t)
		i -= 1


func _spawn_muzzle_fx(start_pos: Vector3, end_pos: Vector3, facing_dir: int = 1) -> void:
	var scene_root := _get_vfx_host()
	if DisplayServer.get_name() == "headless" or scene_root == null:
		return

	var flash := OmniLight3D.new()
	flash.light_color = Color("#ff9636")
	flash.light_energy = 5.4
	flash.light_volumetric_fog_energy = 0.70
	flash.omni_range = 5.5
	flash.omni_attenuation = 1.05
	flash.shadow_enabled = false
	scene_root.add_child(flash)
	flash.global_position = start_pos + Vector3(float(facing_dir) * 0.24, 0.04, 0.30)
	_active_muzzle_vfx.append({"node": flash, "kind": "light", "age": 0.0, "life": 0.070, "start_energy": 5.4})

	var burst := MeshInstance3D.new()
	var b_quad := QuadMesh.new()
	b_quad.size = Vector2(0.52, 0.28)
	burst.mesh = b_quad
	var b_mat := StandardMaterial3D.new()
	b_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	b_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	b_mat.albedo_color = Color("#ffcf7a")
	b_mat.emission_enabled = true
	b_mat.emission = Color("#ff8c32")
	b_mat.emission_energy_multiplier = 3.6
	burst.material_override = b_mat
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene_root.add_child(burst)
	burst.global_position = start_pos + Vector3(float(facing_dir) * 0.16, 0.0, 0.04)
	_active_muzzle_vfx.append({"node": burst, "kind": "burst", "age": 0.0, "life": 0.070})

	var dist := maxf(0.5, start_pos.distance_to(end_pos))
	var mid_pos := (start_pos + end_pos) * 0.5

	var trail := MeshInstance3D.new()
	var trail_box := BoxMesh.new()
	trail_box.size = Vector3(dist, 0.12, 0.032)
	trail.mesh = trail_box
	var trail_mat := StandardMaterial3D.new()
	trail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trail_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	trail_mat.albedo_color = Color(1.0, 0.415, 0.169, 0.94)
	trail_mat.emission_enabled = true
	trail_mat.emission = Color("#ff6a2b")
	trail_mat.emission_energy_multiplier = 3.2
	trail.material_override = trail_mat
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene_root.add_child(trail)
	trail.global_position = mid_pos
	trail.look_at(end_pos, Vector3.UP)
	trail.rotate_object_local(Vector3.UP, PI * 0.5)
	_active_muzzle_vfx.append({"node": trail, "kind": "streak", "age": 0.0, "life": 0.135, "start_alpha": 0.94})

	var core := MeshInstance3D.new()
	var core_box := BoxMesh.new()
	core_box.size = Vector3(dist, 0.046, 0.024)
	core.mesh = core_box
	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.albedo_color = Color(1.0, 0.812, 0.478, 1.0)
	core_mat.emission_enabled = true
	core_mat.emission = Color("#ffcf7a")
	core_mat.emission_energy_multiplier = 4.8
	core.material_override = core_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene_root.add_child(core)
	core.global_position = mid_pos
	core.look_at(end_pos, Vector3.UP)
	core.rotate_object_local(Vector3.UP, PI * 0.5)
	_active_muzzle_vfx.append({"node": core, "kind": "streak", "age": 0.0, "life": 0.110, "start_alpha": 1.0})

	var casing := GPUParticles3D.new()
	casing.one_shot = true
	casing.amount = 3
	casing.lifetime = 0.45
	casing.explosiveness = 1.0
	casing.emitting = true
	var cproc := ParticleProcessMaterial.new()
	cproc.direction = Vector3(-float(facing_dir) * 0.8, 1.0, 0.25)
	cproc.spread = 22.0
	cproc.initial_velocity_min = 2.2
	cproc.initial_velocity_max = 3.6
	cproc.gravity = Vector3(0.0, -12.0, 0.0)
	casing.process_material = cproc
	var cmesh := BoxMesh.new()
	cmesh.size = Vector3(0.05, 0.025, 0.025)
	cmesh.material = _spark_mat
	casing.draw_pass_1 = cmesh
	scene_root.add_child(casing)
	casing.global_position = start_pos

	get_tree().create_timer(0.65, true, false, true).timeout.connect(func() -> void:
		if is_instance_valid(casing):
			casing.queue_free()
	)
