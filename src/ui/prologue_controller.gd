class_name PrologueController
extends CanvasLayer

## Orchestrates the playable Orbital Bio-Lab Escape Prologue ("scenes/prologue_lab.tscn"):
## - Beat 1: Player begins trapped inside frosted cryo-pod LZ-00 (Phase A tension music,
##           frost overlay + red pod readout, brief archetype-specific silent caption,
##           responsive 2-hit breakout prompt [J]/[SPACE]/Tap -> crack -> shatter + vapor ->
##           grounded step-out recovery -> full control).
## - Beat 1 Breach: Triggers crimson emergency lockdown & ~132 BPM high-energy escape track!
## - Beat 2-3: Live objectives, silent Orlov RadioCommsBanner, non-intrusive SKIP PROLOGUE button.
## - Beat 4: Elevated Glass Observation Control Room confrontation with Director Orlov ->
##           hard-cut escape music -> visceral neural purge shock SFX + physical player stagger/kneel
##           reaction + electric head/implant arcs -> visor glitch flash -> pure black & DEAD SILENCE
##           for 2.55s "THREE DAYS LATER — SECTOR 04" title card -> seamless Sector 04 rainfall arrival!
## - Strictly ZERO voice/speech audio and ZERO typewriter blips.

signal prologue_completed(skipped: bool)
signal pod_breakout_hit(hit_count: int)
signal pod_breakout_completed

const FONT_DISPLAY: FontFile = preload("res://assets/fonts/ChakraPetch-SemiBold.ttf")
const NEURAL_PURGE_GLITCH_SHADER: Shader = preload("res://shaders/neural_purge_glitch.gdshader")

const LETTERBOX_RATIO: float = 0.085
const BEAT1_CAPTION_HOLD_END: float = 3.1
const POD_HIT_COOLDOWN: float = 0.24
const POD_STEP_OUT_DURATION: float = 0.72

const CLIMAX_LINE1_START: float = 0.70
const CLIMAX_LINE1_END: float = 4.15
const CLIMAX_LINE2_START: float = 4.45
const CLIMAX_LINE2_END: float = 7.20
const CLIMAX_PURGE_TIME: float = 7.35
const CLIMAX_KNEEL_TIME: float = 7.70
const CLIMAX_GLITCH_START: float = 8.02
const CLIMAX_BLACK_TIME: float = 8.85
const CLIMAX_TITLE_DURATION: float = 2.55
const CLIMAX_TOTAL_DURATION: float = CLIMAX_BLACK_TIME + CLIMAX_TITLE_DURATION

enum Phase {
	BEAT1_POD_TRAPPED,
	BEAT1_POD_STEP_OUT,
	PLAYABLE,
	BEAT4_CLIMAX,
	HANDING_OFF,
}

var _builder: PrologueLabBuilder = null
var _player: Player3D = null
var _camera_rig: CameraRig3D = null
var _hud: GameHUD = null
var _pause_menu: PauseMenuUI = null

var _phase: int = Phase.BEAT1_POD_TRAPPED
var _phase_timer: float = 0.0
var _letterbox_ratio: float = LETTERBOX_RATIO
var _pod_hits: int = 0
var _pod_hit_cooldown: float = 0.0
var _pod_strike_pose_timer: float = 0.0
var _step_out_start_pos: Vector3 = Vector3.ZERO
var _step_out_end_pos: Vector3 = Vector3.ZERO
var _purge_fired: bool = false
var _purge_kneel_applied: bool = false
var _purge_start_pos: Vector3 = Vector3.ZERO
var _purge_arc_fx: GPUParticles3D = null
var _climax_line_idx: int = -1
var _handoff_started: bool = false

# UI nodes
var _root: Control = null
var _frost_overlay: Control = null
var _frost_top: ColorRect = null
var _frost_bot: ColorRect = null
var _frost_left: ColorRect = null
var _frost_right: ColorRect = null
var _pod_status_pill: PanelContainer = null
var _pod_status_lbl: Label = null
var _breakout_btn: Button = null
var _breakout_btn_style: StyleBoxFlat = null
var _fade_rect: ColorRect = null
var _purge_glitch_rect: ColorRect = null
var _purge_glitch_mat: ShaderMaterial = null
var _glitch_flash_rect: ColorRect = null
var _glitch_scan_bar: ColorRect = null
var _bar_top: ColorRect = null
var _bar_top_line: ColorRect = null
var _bar_bot: ColorRect = null
var _bar_bot_line: ColorRect = null
var _caption_panel: PanelContainer = null
var _caption_style: StyleBoxFlat = null
var _caption_accent: ColorRect = null
var _caption_portrait_box: PanelContainer = null
var _caption_portrait_style: StyleBoxFlat = null
var _caption_portrait: TextureRect = null
var _caption_tag_label: Label = null
var _caption_body_label: Label = null
var _title_card_center: CenterContainer = null
var _title_card_label: Label = null
var _title_card_line: ColorRect = null
var _skip_btn: Button = null
var _respawn_fade_tween: Tween = null


func _ready() -> void:
	layer = 32
	_build_ui()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_relayout):
		vp.size_changed.connect(_relayout)
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	if mrp != null and mrp.has_signal("safe_area_changed") and not mrp.is_connected("safe_area_changed", _on_safe_area_changed):
		mrp.connect("safe_area_changed", _on_safe_area_changed)
	_relayout()


func _exit_tree() -> void:
	_cleanup_purge_arcs()
	if _player != null and is_instance_valid(_player):
		if _player.has_method("set_cutscene_pose"):
			_player.set_cutscene_pose("")
		_player.set_cutscene_locked(false)
	if _camera_rig != null and is_instance_valid(_camera_rig):
		_camera_rig.end_cutscene_pan()
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("set_cutscene_chrome_ducked"):
		_hud.set_cutscene_chrome_ducked(false, 0.0)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("set_prologue_audio_phase"):
		am.call("set_prologue_audio_phase", "", false)
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		gs.call("set_modal_open", "opening_sequence", false)
		gs.set("prologue_objective_override", "")


func bind_context(
	builder: PrologueLabBuilder,
	player: Player3D,
	camera_rig: CameraRig3D,
	hud: GameHUD,
	pause_menu: PauseMenuUI
) -> void:
	_builder = builder
	_player = player
	_camera_rig = camera_rig
	_hud = hud
	_pause_menu = pause_menu

	if _builder != null:
		if not _builder.cell_override_activated.is_connected(_on_cell_override_activated):
			_builder.cell_override_activated.connect(_on_cell_override_activated)
		if not _builder.security_wing_entered.is_connected(_on_security_wing_entered):
			_builder.security_wing_entered.connect(_on_security_wing_entered)
		if not _builder.junction_override_activated.is_connected(_on_junction_override_activated):
			_builder.junction_override_activated.connect(_on_junction_override_activated)
		if not _builder.airlock_trap_triggered.is_connected(_on_airlock_trap_triggered):
			_builder.airlock_trap_triggered.connect(_on_airlock_trap_triggered)
		if not _builder.checkpoint_reached.is_connected(_on_checkpoint_reached):
			_builder.checkpoint_reached.connect(_on_checkpoint_reached)

	if _pause_menu != null:
		_pause_menu.set_prologue_mode(true)
		if not _pause_menu.skip_prologue_requested.is_connected(skip_prologue):
			_pause_menu.skip_prologue_requested.connect(skip_prologue)

	start_prologue()


func start_prologue() -> void:
	_phase = Phase.BEAT1_POD_TRAPPED
	_phase_timer = 0.0
	_letterbox_ratio = LETTERBOX_RATIO
	_pod_hits = 0
	_pod_hit_cooldown = 0.0
	_pod_strike_pose_timer = 0.0
	_purge_fired = false
	_purge_kneel_applied = false
	_climax_line_idx = -1
	_handoff_started = false
	_cleanup_purge_arcs()

	# Lock player cleanly INSIDE cryo-pod LZ-00 until 2-hit breakout!
	if _player != null:
		_player.set_facing_dir(1)
		_player.set_cutscene_locked(true)
		if _player.has_method("set_cutscene_pose"):
			_player.set_cutscene_pose("")
		var safe_exit := _builder.get_origin_pod_exit_pos() if _builder != null else Vector3(4.35, 0.05, -0.30)
		_player.set_respawn_checkpoint(safe_exit, "NEURAL SHOCK — REBOOTING AT CONTAINMENT CELL")

	if _camera_rig != null and is_instance_valid(_camera_rig) and _builder != null:
		# Tight dramatic Beat 1 close-up framed directly on Pod LZ-00 (frost edges + pulsing red abort readout)
		_camera_rig.snap_cutscene_pan(_builder.get_origin_pod_focus(), 5.65, 4.4)

	GameState.set_modal_open("opening_sequence", false)
	GameState.set_prologue_objective("PROLOGUE // BREAK OUT OF CRYO-POD LZ-00 [J / SPACE]")
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("set_cutscene_chrome_ducked"):
		_hud.set_cutscene_chrome_ducked(true, 0.0)

	if _fade_rect != null:
		_fade_rect.color = Color(0.008, 0.014, 0.024, 1.0)
	_reset_purge_glitch_shader()
	if _frost_overlay != null:
		_frost_overlay.visible = true
		_frost_overlay.modulate.a = 1.0
	if _pod_status_pill != null:
		_pod_status_pill.visible = true
	if _breakout_btn != null:
		_breakout_btn.visible = false
		_breakout_btn.text = "[J] / [SPACE] — BREAK OUT"
	if _glitch_flash_rect != null:
		_glitch_flash_rect.visible = false
	if _glitch_scan_bar != null:
		_glitch_scan_bar.visible = false
	if _title_card_center != null:
		_title_card_center.visible = false
	if _skip_btn != null:
		_skip_btn.visible = true

	# Archetype-specific silent opening caption (Vex / Arthur — zero voice/blips!)
	var is_arthur := GameState != null and GameState.player_archetype == "arthur"
	if is_arthur:
		_set_caption(
			"// ORBITAL LAB 04 // ARTHUR",
			"ORBITAL LAB 04 — 3 DAYS EARLIER.\nORLOV BURNED YOUR BADGE. THEY TRIED TO WIPE WHAT YOU STOLE.",
			Color("#e8a848"),
			""
		)
	else:
		_set_caption(
			"// ORBITAL LAB 04 // VEX",
			"ORBITAL LAB 04 — 3 DAYS EARLIER.\nNEURAL WIPE ABORTED AT 96%. OVERRIDE KEY STILL IN YOUR IMPLANT.",
			Color("#4ecdc4"),
			""
		)

	# Start Phase A Tension Music (sparse orbital hum + low rhythmic heartbeat pulse)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("set_prologue_audio_phase"):
		am.call("set_prologue_audio_phase", "tension", false)

	_relayout()
	call_deferred("_relayout")


func _unhandled_input(event: InputEvent) -> void:
	if _phase != Phase.BEAT1_POD_TRAPPED:
		return
	if GameState != null and GameState.is_ui_open():
		return
	if _phase_timer < 0.45:
		return
	if (
		event.is_action_pressed("attack")
		or event.is_action_pressed("jump")
		or event.is_action_pressed("kick")
		or event.is_action_pressed("interact")
	):
		trigger_pod_breakout_hit()
		get_viewport().set_input_as_handled()


func trigger_pod_breakout_hit() -> bool:
	## Executes one tactile breakout strike against Pod LZ-00 (2 hits to shatter!).
	if _phase != Phase.BEAT1_POD_TRAPPED or _pod_hit_cooldown > 0.0:
		return false
	_pod_hit_cooldown = POD_HIT_COOLDOWN
	_pod_hits += 1

	var am := get_node_or_null("/root/AudioManager")
	var cfx := get_node_or_null("/root/CombatFXManager")

	if _player != null and is_instance_valid(_player) and _player.has_method("set_cutscene_pose"):
		_player.set_cutscene_pose("pod_strike")
		_pod_strike_pose_timer = 0.22

	if _pod_hits == 1:
		# Hit 1: Visible glass cracks + frosty micro-shake + subtle zoom-in tension on Pod LZ-00!
		if _builder != null:
			_builder.apply_origin_pod_hit(1)
		if am != null and am.has_method("play_sfx"):
			am.call("play_sfx", "pod_glass_crack", -1.2, 0.03)
		if cfx != null and cfx.has_method("request_shake"):
			cfx.call("request_shake", 0.36, Vector2(1.0, 0.28))
		if _camera_rig != null and is_instance_valid(_camera_rig) and _builder != null:
			_camera_rig.update_cutscene_target(_builder.get_origin_pod_focus() + Vector3(0.0, 0.04, 0.0), 5.05)
		if _breakout_btn != null:
			_breakout_btn.visible = true
			_breakout_btn.text = "[J] / [SPACE] — SHATTER GLASS! (1/2)"
			if _breakout_btn_style != null:
				_breakout_btn_style.border_color = Color("#ffbe42")
				_breakout_btn_style.bg_color = Color(0.16, 0.08, 0.04, 0.92)
		if _pod_status_lbl != null:
			_pod_status_lbl.text = "LZ-00 // CONTAINMENT GLASS FRACTURED — STRIKE AGAIN!"
		pod_breakout_hit.emit(1)
		_relayout()
		return true

	# Hit 2: Explosive outward glass shatter + cold cryo-vapor burst + smooth cinematic pull-back to gameplay!
	if _builder != null:
		_builder.apply_origin_pod_hit(2)
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "pod_glass_shatter", -0.8, 0.02)
	if cfx != null and cfx.has_method("request_shake"):
		cfx.call("request_shake", 0.48, Vector2(1.0, 0.35))
	pod_breakout_hit.emit(2)

	_phase = Phase.BEAT1_POD_STEP_OUT
	_phase_timer = 0.0
	_step_out_start_pos = _player.global_position if (_player != null and is_instance_valid(_player)) else Vector3(2.4, 0.05, -0.35)
	_step_out_end_pos = _builder.get_origin_pod_exit_pos() if _builder != null else Vector3(4.35, 0.05, -0.30)

	if _breakout_btn != null:
		_breakout_btn.visible = false
	if _pod_status_pill != null:
		_pod_status_pill.visible = false
	if _caption_panel != null:
		_caption_panel.visible = false
		_caption_panel.modulate.a = 0.0
	if _camera_rig != null and is_instance_valid(_camera_rig):
		_camera_rig.end_cutscene_pan(1.42)
	return true


func skip_prologue() -> void:
	if _handoff_started:
		return
	_complete_prologue(true)


func play_checkpoint_respawn_fade() -> void:
	if _fade_rect == null or _phase == Phase.HANDING_OFF:
		return
	if _respawn_fade_tween != null and _respawn_fade_tween.is_valid():
		_respawn_fade_tween.kill()
	_fade_rect.color = Color(0.04, 0.01, 0.02, 0.88)
	if DisplayServer.get_name() == "headless":
		_fade_rect.color.a = 0.0
		return
	_respawn_fade_tween = create_tween()
	_respawn_fade_tween.tween_property(_fade_rect, "color:a", 0.0, 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_cell_override_activated() -> void:
	if _phase == Phase.BEAT1_POD_TRAPPED or _phase == Phase.BEAT1_POD_STEP_OUT:
		_finish_pod_step_out()
	# Trigger Phase B: Driving ~132 BPM High-Energy Cyberpunk Escape Track!
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("set_prologue_audio_phase"):
		am.call("set_prologue_audio_phase", "escape", true)
	GameState.set_prologue_objective("PROLOGUE // BREACH SECURITY WING ->")
	GameState.push_notification("CONTAINMENT LOCKDOWN TRIGGERED — ESCAPE THE BIO-LAB!")


func _on_security_wing_entered() -> void:
	# Silent RadioCommsBanner from Director Orlov (zero voice / zero blip audio)
	GameState.push_radio_comms(
		"director_vex",
		"DIRECTOR ORLOV",
		"Containment breach in Orbital Bay 04. Lock the corridor — bring the implant back intact.",
		5.2
	)


func _on_checkpoint_reached(checkpoint_id: String, respawn_pos: Vector3) -> void:
	if _player != null and is_instance_valid(_player):
		_player.set_respawn_checkpoint(respawn_pos, "NEURAL SHOCK — REBOOTING AT LAB CHECKPOINT")
	if checkpoint_id == "beat3_obstacle":
		GameState.set_prologue_objective("PROLOGUE // CLIMB CATWALK & HIT JUNCTION OVERRIDE [E / Q]")


func _on_junction_override_activated() -> void:
	GameState.set_prologue_objective("PROLOGUE // LASER DROPPED — SPRINT TO EXIT AIRLOCK ->")
	GameState.push_notification("LASER BARRIER OFFLINE — REACH THE EXIT AIRLOCK!")


func _on_airlock_trap_triggered() -> void:
	if _phase == Phase.BEAT4_CLIMAX or _phase == Phase.HANDING_OFF:
		return
	_phase = Phase.BEAT4_CLIMAX
	_phase_timer = 0.0
	_purge_fired = false
	_purge_kneel_applied = false
	_climax_line_idx = -1

	GameState.set_prologue_objective("PROLOGUE // AIRLOCK SEALED")
	GameState.set_modal_open("opening_sequence", true)
	if _player != null and is_instance_valid(_player):
		_player.set_facing_dir(1)
		_player.set_cutscene_locked(true)
		if _player.has_method("set_cutscene_pose"):
			_player.set_cutscene_pose("")
		_purge_start_pos = _player.global_position
	if _hud != null and is_instance_valid(_hud):
		if _hud.has_method("clear_radio_comms"):
			_hud.clear_radio_comms()
		if _hud.has_method("set_cutscene_chrome_ducked"):
			_hud.set_cutscene_chrome_ducked(true, 0.35)
	if _camera_rig != null and is_instance_valid(_camera_rig) and _builder != null:
		_camera_rig.start_cutscene_pan(_builder.get_orlov_observation_focus(), 11.2, 2.3)

	if _caption_panel != null:
		_caption_panel.visible = false
		_caption_panel.modulate.a = 0.0
	_relayout()


func _process(delta: float) -> void:
	var dt := clampf(delta, 0.0, 0.05)
	_phase_timer += dt

	if _skip_btn != null and _skip_btn.visible:
		_layout_skip_button()

	match _phase:
		Phase.BEAT1_POD_TRAPPED:
			_update_beat1_pod_trapped(dt)
		Phase.BEAT1_POD_STEP_OUT:
			_update_beat1_pod_step_out(dt)
		Phase.PLAYABLE:
			if _letterbox_ratio > 0.001:
				_letterbox_ratio = move_toward(_letterbox_ratio, 0.0, dt * 0.24)
				_apply_letterbox_geometry()
		Phase.BEAT4_CLIMAX:
			_update_beat4_climax(dt)
		Phase.HANDING_OFF:
			pass


func _update_beat1_pod_trapped(dt: float) -> void:
	var t := _phase_timer
	if _pod_hit_cooldown > 0.0:
		_pod_hit_cooldown = maxf(0.0, _pod_hit_cooldown - dt)
	if _pod_strike_pose_timer > 0.0:
		_pod_strike_pose_timer = maxf(0.0, _pod_strike_pose_timer - dt)
		if _pod_strike_pose_timer <= 0.0 and _player != null and is_instance_valid(_player) and _player.has_method("set_cutscene_pose"):
			_player.set_cutscene_pose("")

	# Smooth 0.90s fade-in from black into the sterile orbital cryo bay
	if _fade_rect != null:
		_fade_rect.color.a = clampf(1.0 - (t / 0.90), 0.0, 1.0)

	# Pulse the red pod status telemetry pill
	if _pod_status_lbl != null:
		var pulse := 0.72 + 0.28 * sin(t * 6.2)
		_pod_status_lbl.modulate = Color(1.0, 0.35 + 0.2 * pulse, 0.42 + 0.2 * pulse, 1.0)

	# Archetype-specific silent caption (0.20s .. 3.10s), then clear out of the way cleanly
	if _caption_panel != null:
		var ca := 1.0
		if t < 0.20:
			ca = 0.0
		elif t < 0.55:
			ca = clampf((t - 0.20) / 0.35, 0.0, 1.0)
		elif t > BEAT1_CAPTION_HOLD_END - 0.55:
			ca = clampf((BEAT1_CAPTION_HOLD_END - t) / 0.55, 0.0, 1.0)
		if _pod_hits > 0:
			ca = 0.0
		_caption_panel.visible = ca > 0.01
		_caption_panel.modulate.a = ca

	# Show tactile BREAK OUT button promptly (t >= 0.55s or immediately on first strike)
	if _breakout_btn != null:
		var was_vis := _breakout_btn.visible
		var show_prompt := (t >= 0.55) or (_pod_hits > 0)
		_breakout_btn.visible = show_prompt
		if show_prompt:
			var glow_p := 0.84 + 0.16 * sin(t * 7.0)
			_breakout_btn.modulate = Color(1.0, 1.0, 1.0, glow_p)
		if show_prompt != was_vis:
			_relayout()

	_letterbox_ratio = LETTERBOX_RATIO
	_apply_letterbox_geometry()
	_layout_pod_prompt_ui()


func _update_beat1_pod_step_out(dt: float) -> void:
	var u := clampf(_phase_timer / POD_STEP_OUT_DURATION, 0.0, 1.0)

	# Fade frost vignette away quickly on shatter
	if _frost_overlay != null:
		_frost_overlay.modulate.a = clampf(1.0 - u * 2.4, 0.0, 1.0)
		if _frost_overlay.modulate.a <= 0.01:
			_frost_overlay.visible = false

	# Smoothly burst/step player forward out of pod LZ-00 onto the lab deck with a grounded landing beat!
	if _player != null and is_instance_valid(_player):
		var move_u := clampf(u / 0.58, 0.0, 1.0)
		var smooth_u := move_u * move_u * (3.0 - 2.0 * move_u)
		var arc_y := sin(move_u * PI) * 0.28
		var target_pos := _step_out_start_pos.lerp(_step_out_end_pos, smooth_u)
		target_pos.y = _step_out_end_pos.y + arc_y
		_player.global_position = target_pos
		if _player.has_method("set_cutscene_pose"):
			if u < 0.25:
				_player.set_cutscene_pose("pod_strike")
			elif u < 0.82:
				_player.set_cutscene_pose("pod_land")
			else:
				_player.set_cutscene_pose("")

	# Smoothly retract Beat 1 letterbox & restore gameplay HUD
	_letterbox_ratio = lerpf(LETTERBOX_RATIO, 0.0, u * u * (3.0 - 2.0 * u))
	_apply_letterbox_geometry()
	if u > 0.35 and _hud != null and is_instance_valid(_hud) and _hud.has_method("is_cutscene_chrome_ducked") and bool(_hud.call("is_cutscene_chrome_ducked")):
		_hud.set_cutscene_chrome_ducked(false, 0.38)

	if u >= 1.0:
		_finish_pod_step_out()


func _finish_pod_step_out() -> void:
	_phase = Phase.PLAYABLE
	_phase_timer = 0.0
	_letterbox_ratio = 0.0
	_apply_letterbox_geometry()
	if _frost_overlay != null:
		_frost_overlay.visible = false
	if _pod_status_pill != null:
		_pod_status_pill.visible = false
	if _breakout_btn != null:
		_breakout_btn.visible = false
	if _fade_rect != null:
		_fade_rect.color.a = 0.0
	if _caption_panel != null:
		_caption_panel.visible = false
		_caption_panel.modulate.a = 0.0
	if _builder != null and not _builder.is_origin_pod_shattered():
		_builder.force_origin_pod_shattered_instant()
	if _player != null and is_instance_valid(_player):
		_player.global_position = _builder.get_origin_pod_exit_pos() if _builder != null else Vector3(4.35, 0.05, -0.30)
		if _player.has_method("set_cutscene_pose"):
			_player.set_cutscene_pose("")
		_player.set_cutscene_locked(false)
	if _camera_rig != null and is_instance_valid(_camera_rig):
		_camera_rig.end_cutscene_pan()
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("set_cutscene_chrome_ducked"):
		_hud.set_cutscene_chrome_ducked(false, 0.30)
	GameState.set_prologue_objective("PROLOGUE // OVERRIDE CONTAINMENT CELL TERMINAL [E / Q]")
	pod_breakout_completed.emit()


func _update_beat4_climax(dt: float) -> void:
	var t := _phase_timer

	# Slide in ~8.5% cinematic letterbox bars
	if t < CLIMAX_BLACK_TIME:
		_letterbox_ratio = move_toward(_letterbox_ratio, LETTERBOX_RATIO, dt * 0.28)
		_apply_letterbox_geometry()

	# Slowly push camera to frame BOTH illuminated Control Room / Orlov above AND player kneeling below
	if _camera_rig != null and is_instance_valid(_camera_rig) and _builder != null and t < CLIMAX_GLITCH_START:
		var push_u := clampf(t / CLIMAX_PURGE_TIME, 0.0, 1.0)
		var base_focus := _builder.get_orlov_observation_focus()
		_camera_rig.update_cutscene_target(base_focus + Vector3(0.0, lerpf(0.0, 0.12, push_u), 0.0), lerpf(11.8, 10.6, push_u))

	# Two cold, silent lines from DIRECTOR ORLOV (zero voice / zero blips)
	if t >= CLIMAX_LINE1_START and t < CLIMAX_LINE1_END:
		if _climax_line_idx != 0:
			_climax_line_idx = 0
			_set_caption(
				"DIRECTOR ORLOV  //  OBSERVATION DECK",
				"You shouldn't have woken up. Sector 04 can keep what's left of you.",
				Color("#ff465c"),
				"director_vex"
			)
		_update_caption_window_alpha(t, CLIMAX_LINE1_START, CLIMAX_LINE1_END)
	elif t >= CLIMAX_LINE2_START and t < CLIMAX_LINE2_END:
		if _climax_line_idx != 1:
			_climax_line_idx = 1
			_set_caption(
				"DIRECTOR ORLOV  //  OBSERVATION DECK",
				"Initiating remote neural purge.",
				Color("#ff465c"),
				"director_vex"
			)
			if _builder != null:
				_builder.trigger_orlov_purge_gesture()
		_update_caption_window_alpha(t, CLIMAX_LINE2_START, CLIMAX_LINE2_END)
	else:
		if _caption_panel != null:
			_caption_panel.visible = false
			_caption_panel.modulate.a = 0.0

	# === BEAT 4 PHYSICAL KILL-SWITCH REACTION & HARD-CUT ESCAPE AUDIO ===
	if t >= CLIMAX_PURGE_TIME and not _purge_fired:
		_purge_fired = true
		var am := get_node_or_null("/root/AudioManager")
		if am != null:
			# HARD-CUT the ~132 BPM escape music & lab ambience cleanly!
			if am.has_method("set_prologue_audio_phase"):
				am.call("set_prologue_audio_phase", "silence", true)
			# Play visceral redesigned neural_purge_shock (sub-bass drop + glitch tear + power-down vacuum)
			if am.has_method("play_prologue_purge_surge"):
				am.call("play_prologue_purge_surge", -1.2)
		var cfx := get_node_or_null("/root/CombatFXManager")
		if cfx != null and cfx.has_method("request_shake"):
			cfx.call("request_shake", 0.48, Vector2(1.0, 0.35))
		if _player != null and is_instance_valid(_player):
			_purge_start_pos = _player.global_position
			if _player.has_method("set_cutscene_pose"):
				_player.set_cutscene_pose("purge_recoil")
			_spawn_neural_purge_arcs(_player.global_position + Vector3(0.0, 1.38, 0.16))
			if cfx != null and cfx.has_method("spawn_impact_sparks"):
				cfx.call("spawn_impact_sparks", _player.global_position + Vector3(0.0, 1.42, 0.18), Vector3(0.0, 0.6, 0.5), Color("#80f8ff"), 26, 1.25)
		if _skip_btn != null:
			_skip_btn.visible = false

	# Brief staggered recoil -> crouched/kneeling shock posture with electric arcs!
	if _purge_fired and t < CLIMAX_BLACK_TIME and _player != null and is_instance_valid(_player):
		var recoil_u := clampf((t - CLIMAX_PURGE_TIME) / 0.32, 0.0, 1.0)
		_player.global_position.x = _purge_start_pos.x - (1.0 - pow(1.0 - recoil_u, 2.0)) * 0.42
		if t >= CLIMAX_KNEEL_TIME and not _purge_kneel_applied:
			_purge_kneel_applied = true
			if _player.has_method("set_cutscene_pose"):
				_player.set_cutscene_pose("purge_kneel")
			var cfx := get_node_or_null("/root/CombatFXManager")
			if cfx != null and cfx.has_method("request_shake"):
				cfx.call("request_shake", 0.36, Vector2(0.4, -1.0))
		if _purge_arc_fx != null and is_instance_valid(_purge_arc_fx):
			var head_h := 1.08 if _purge_kneel_applied else 1.40
			_purge_arc_fx.global_position = _player.global_position + Vector3(0.0, head_h, 0.18)

	# === FULLSCREEN NEURAL PURGE GLITCH SHADER (Synced directly to recoil -> kneel -> hard black snap!) ===
	if t >= CLIMAX_PURGE_TIME and t < CLIMAX_BLACK_TIME:
		var g_int := 0.0
		var g_chroma := 0.0
		var g_tear := 0.0
		var g_vig := 0.0
		var g_black := 0.0
		if t < CLIMAX_KNEEL_TIME:
			# Phase 1: Initial stagger jolt (7.35s .. 7.70s)
			var u1 := clampf((t - CLIMAX_PURGE_TIME) / maxf(0.01, CLIMAX_KNEEL_TIME - CLIMAX_PURGE_TIME), 0.0, 1.0)
			g_int = lerpf(0.32, 0.56, u1)
			g_chroma = lerpf(0.38, 0.62, u1)
			g_tear = lerpf(0.30, 0.54, u1)
			g_vig = lerpf(0.14, 0.34, u1)
		elif t < CLIMAX_GLITCH_START:
			# Phase 2: Kneeling shock escalation (7.70s .. 8.02s)
			var u2 := clampf((t - CLIMAX_KNEEL_TIME) / maxf(0.01, CLIMAX_GLITCH_START - CLIMAX_KNEEL_TIME), 0.0, 1.0)
			g_int = lerpf(0.56, 0.84, u2)
			g_chroma = lerpf(0.62, 0.88, u2)
			g_tear = lerpf(0.54, 0.82, u2)
			g_vig = lerpf(0.34, 0.60, u2)
		else:
			# Phase 3: Critical overload -> collapsing tunnel vignette -> hard snap to pure black (8.02s .. 8.85s)
			var gt := clampf((t - CLIMAX_GLITCH_START) / maxf(0.01, CLIMAX_BLACK_TIME - CLIMAX_GLITCH_START), 0.0, 1.0)
			g_int = lerpf(0.84, 1.0, minf(1.0, gt * 1.4))
			g_chroma = 1.0
			g_tear = 1.0
			g_vig = lerpf(0.60, 1.0, smoothstep(0.0, 0.88, gt))
			g_black = smoothstep(0.76, 0.96, gt)
			if _fade_rect != null:
				_fade_rect.color = Color(0.002, 0.003, 0.006, smoothstep(0.82, 1.0, gt))
		_apply_purge_glitch_shader(g_int, g_chroma, g_tear, g_vig, g_black, t)
	elif t >= CLIMAX_BLACK_TIME:
		# Pure black + TOTAL DEAD SILENCE + centered 2.55s "THREE DAYS LATER — SECTOR 04" title card!
		_cleanup_purge_arcs()
		_reset_purge_glitch_shader()
		if _glitch_flash_rect != null:
			_glitch_flash_rect.visible = false
		if _glitch_scan_bar != null:
			_glitch_scan_bar.visible = false
		if _fade_rect != null:
			_fade_rect.color = Color(0.002, 0.003, 0.006, 1.0)
		_letterbox_ratio = 0.0
		_apply_letterbox_geometry()

		if _title_card_center != null:
			var ct := clampf((t - CLIMAX_BLACK_TIME) / CLIMAX_TITLE_DURATION, 0.0, 1.0)
			var card_alpha := 1.0
			if ct < 0.20:
				card_alpha = ct / 0.20
			elif ct > 0.82:
				card_alpha = (1.0 - ct) / 0.18
			_title_card_center.visible = true
			_title_card_center.modulate.a = clampf(card_alpha, 0.0, 1.0)

	if t >= CLIMAX_TOTAL_DURATION:
		_complete_prologue(false)


func _spawn_neural_purge_arcs(world_pos: Vector3) -> void:
	_cleanup_purge_arcs()
	if DisplayServer.get_name() == "headless" or _builder == null or not is_instance_valid(_builder):
		return
	var arcs := GPUParticles3D.new()
	arcs.name = "NeuralPurgeElectricArcs"
	arcs.amount = 42
	arcs.lifetime = 0.36
	arcs.explosiveness = 0.35
	arcs.emitting = true
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.34
	pm.direction = Vector3(0.0, 0.35, 0.25)
	pm.spread = 180.0
	pm.initial_velocity_min = 1.6
	pm.initial_velocity_max = 4.4
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.45
	pm.scale_max = 1.25
	arcs.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.055, 0.24)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color("#d4fbff")
	mat.emission_enabled = true
	mat.emission = Color("#58f4ff")
	mat.emission_energy_multiplier = 3.2
	qm.material = mat
	arcs.draw_pass_1 = qm
	_builder.add_child(arcs)
	arcs.global_position = world_pos
	_purge_arc_fx = arcs


func _cleanup_purge_arcs() -> void:
	if _purge_arc_fx != null and is_instance_valid(_purge_arc_fx):
		_purge_arc_fx.queue_free()
	_purge_arc_fx = null


func _update_caption_window_alpha(t: float, t_start: float, t_end: float) -> void:
	if _caption_panel == null:
		return
	var a := 1.0
	if t - t_start < 0.28:
		a = clampf((t - t_start) / 0.28, 0.0, 1.0)
	elif t_end - t < 0.28:
		a = clampf((t_end - t) / 0.28, 0.0, 1.0)
	_caption_panel.visible = a > 0.01
	_caption_panel.modulate.a = a


func _apply_purge_glitch_shader(
	intensity: float,
	chroma: float,
	tear: float,
	vig: float,
	blackout: float,
	t: float
) -> void:
	if _purge_glitch_rect == null or _purge_glitch_mat == null:
		return
	_purge_glitch_rect.visible = intensity > 0.005 or vig > 0.005 or blackout > 0.005
	_purge_glitch_mat.set_shader_parameter("glitch_intensity", clampf(intensity, 0.0, 1.0))
	_purge_glitch_mat.set_shader_parameter("chroma_split", clampf(chroma, 0.0, 1.0))
	_purge_glitch_mat.set_shader_parameter("tear_strength", clampf(tear, 0.0, 1.0))
	_purge_glitch_mat.set_shader_parameter("vignette_collapse", clampf(vig, 0.0, 1.0))
	_purge_glitch_mat.set_shader_parameter("blackout_mix", clampf(blackout, 0.0, 1.0))
	_purge_glitch_mat.set_shader_parameter("glitch_time", t)


func _reset_purge_glitch_shader() -> void:
	_apply_purge_glitch_shader(0.0, 0.0, 0.0, 0.0, 0.0, 0.0)


func _complete_prologue(skipped: bool) -> void:
	if _handoff_started:
		return
	_handoff_started = true
	_phase = Phase.HANDING_OFF
	_cleanup_purge_arcs()
	_reset_purge_glitch_shader()

	if _player != null and is_instance_valid(_player):
		if _player.has_method("set_cutscene_pose"):
			_player.set_cutscene_pose("")
		_player.set_cutscene_locked(false)
	if _camera_rig != null and is_instance_valid(_camera_rig):
		_camera_rig.end_cutscene_pan()
	if _hud != null and is_instance_valid(_hud) and _hud.has_method("set_cutscene_chrome_ducked"):
		_hud.set_cutscene_chrome_ducked(false, 0.0)

	# Cleanly release prologue audio phase so scenes/main.tscn brings in city rain & noir cleanly!
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("set_prologue_audio_phase"):
		if skipped:
			am.call("set_prologue_audio_phase", "silence", true)
		am.call("set_prologue_audio_phase", "", false)

	GameState.set_modal_open("opening_sequence", false)
	GameState.set_modal_open("pause_menu", false)
	GameState.reset_for_act1_handoff()

	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null:
		zm.set("pending_spawn_zone_id", "")
		zm.set("current_zone_id", "safehouse")
		zm.set("last_zone_id", "safehouse")
		zm.set("current_zone_scene", "res://scenes/main.tscn")

	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("save_data"):
		sm.call("save_data")

	prologue_completed.emit(skipped)

	if zm != null and zm.has_method("transition_to_scene"):
		zm.call("transition_to_scene", "res://scenes/main.tscn", 0.20 if skipped else 0.08)
	elif get_tree() != null:
		get_tree().change_scene_to_file("res://scenes/main.tscn")


# ==============================================================================
# UI CONSTRUCTION & RESPONSIVE LAYOUT (1280x720 + 540x960 PORTRAIT SAFE)
# ==============================================================================

func _build_ui() -> void:
	_root = Control.new()
	_root.name = "PrologueOverlayRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Subtle icy cryo-glass edge frame while trapped inside Pod LZ-00
	_frost_overlay = Control.new()
	_frost_overlay.name = "ProloguePodFrostOverlay"
	_frost_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frost_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_frost_overlay)

	var frost_col := Color(0.68, 0.90, 0.98, 0.14)
	_frost_top = ColorRect.new()
	_frost_top.color = frost_col
	_frost_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frost_overlay.add_child(_frost_top)

	_frost_bot = ColorRect.new()
	_frost_bot.color = frost_col
	_frost_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frost_overlay.add_child(_frost_bot)

	_frost_left = ColorRect.new()
	_frost_left.color = frost_col
	_frost_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frost_overlay.add_child(_frost_left)

	_frost_right = ColorRect.new()
	_frost_right.color = frost_col
	_frost_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frost_overlay.add_child(_frost_right)

	# Fullscreen Neural Purge Glitch Shader overlay (Beat 4 kill-switch climax)
	_purge_glitch_rect = ColorRect.new()
	_purge_glitch_rect.name = "PrologueNeuralPurgeGlitch"
	_purge_glitch_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_purge_glitch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_purge_glitch_rect.color = Color(1.0, 1.0, 1.0, 1.0)
	_purge_glitch_mat = ShaderMaterial.new()
	_purge_glitch_mat.shader = NEURAL_PURGE_GLITCH_SHADER
	_purge_glitch_rect.material = _purge_glitch_mat
	_purge_glitch_rect.visible = false
	_root.add_child(_purge_glitch_rect)

	# Fullscreen fade veil (Beat 1 fade-in, checkpoint respawn fade, Beat 4 blackout)
	_fade_rect = ColorRect.new()
	_fade_rect.name = "PrologueFadeVeil"
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.color = Color(0.008, 0.014, 0.024, 0.0)
	_root.add_child(_fade_rect)

	# Beat 4 neural kill-switch cyan-white visor glitch flash
	_glitch_flash_rect = ColorRect.new()
	_glitch_flash_rect.name = "ProloguePurgeFlash"
	_glitch_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glitch_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glitch_flash_rect.color = Color(0.68, 0.98, 1.0, 0.0)
	_glitch_flash_rect.visible = false
	_root.add_child(_glitch_flash_rect)

	_glitch_scan_bar = ColorRect.new()
	_glitch_scan_bar.name = "ProloguePurgeScanBar"
	_glitch_scan_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glitch_scan_bar.color = Color(0.88, 1.0, 1.0, 0.0)
	_glitch_scan_bar.visible = false
	_root.add_child(_glitch_scan_bar)

	# Cinematic top/bottom letterbox bars (Beat 1 pod & Beat 4)
	_bar_top = ColorRect.new()
	_bar_top.name = "PrologueLetterboxTop"
	_bar_top.color = Color(0.008, 0.012, 0.020, 0.96)
	_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bar_top)

	_bar_top_line = ColorRect.new()
	_bar_top_line.color = Color(0.45, 0.85, 0.95, 0.36)
	_bar_top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bar_top_line)

	_bar_bot = ColorRect.new()
	_bar_bot.name = "PrologueLetterboxBot"
	_bar_bot.color = Color(0.008, 0.012, 0.020, 0.96)
	_bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bar_bot)

	_bar_bot_line = ColorRect.new()
	_bar_bot_line.color = Color(0.45, 0.85, 0.95, 0.36)
	_bar_bot_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bar_bot_line)

	# Beat 1 Red Pod Status Telemetry Pill (top-left inside pod framing)
	_pod_status_pill = PanelContainer.new()
	_pod_status_pill.name = "ProloguePodStatusPill"
	_pod_status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ps_sb := StyleBoxFlat.new()
	ps_sb.bg_color = Color(0.14, 0.03, 0.05, 0.88)
	ps_sb.border_color = Color("#ff384e")
	ps_sb.set_border_width_all(1)
	ps_sb.content_margin_left = 12
	ps_sb.content_margin_right = 12
	ps_sb.content_margin_top = 6
	ps_sb.content_margin_bottom = 6
	_pod_status_pill.add_theme_stylebox_override("panel", ps_sb)
	_root.add_child(_pod_status_pill)

	_pod_status_lbl = Label.new()
	_pod_status_lbl.text = "LZ-00 // NEURAL WIPE: 96% — ABORTED"
	_pod_status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pod_status_lbl.add_theme_font_override("font", FONT_DISPLAY)
	_pod_status_lbl.add_theme_font_size_override("font_size", 12)
	_pod_status_lbl.add_theme_color_override("font_color", Color("#ff5064"))
	_pod_status_pill.add_child(_pod_status_lbl)

	# Beat 1 Interactive Breakout Prompt Button (responsive to [J]/[SPACE] AND directly tappable on mobile/mouse!)
	_breakout_btn = Button.new()
	_breakout_btn.name = "ProloguePodBreakoutButton"
	_breakout_btn.text = "[J] / [SPACE] — BREAK OUT"
	_breakout_btn.focus_mode = Control.FOCUS_NONE
	_breakout_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_breakout_btn.visible = false
	_breakout_btn.add_theme_font_override("font", FONT_DISPLAY)
	_breakout_btn.add_theme_font_size_override("font_size", 15)
	_breakout_btn.add_theme_color_override("font_color", Color("#f2fcff"))
	_breakout_btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	_breakout_btn.add_theme_color_override("font_pressed_color", Color("#ffd466"))

	_breakout_btn_style = StyleBoxFlat.new()
	_breakout_btn_style.bg_color = Color(0.04, 0.11, 0.16, 0.92)
	_breakout_btn_style.border_color = Color("#5cf2ff")
	_breakout_btn_style.set_border_width_all(2)
	_breakout_btn_style.content_margin_left = 18
	_breakout_btn_style.content_margin_right = 18
	_breakout_btn_style.content_margin_top = 10
	_breakout_btn_style.content_margin_bottom = 10
	_breakout_btn.add_theme_stylebox_override("normal", _breakout_btn_style)

	var bb_h := _breakout_btn_style.duplicate() as StyleBoxFlat
	bb_h.bg_color = Color(0.08, 0.20, 0.28, 0.96)
	bb_h.border_color = Color("#ffffff")
	_breakout_btn.add_theme_stylebox_override("hover", bb_h)
	_breakout_btn.add_theme_stylebox_override("pressed", bb_h)
	_breakout_btn.pressed.connect(trigger_pod_breakout_hit)
	_root.add_child(_breakout_btn)

	# Lower-third silent caption / Orlov comms card
	_caption_panel = PanelContainer.new()
	_caption_panel.name = "PrologueCaptionCard"
	_caption_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_style = StyleBoxFlat.new()
	_caption_style.bg_color = Color(0.026, 0.042, 0.072, 0.92)
	_caption_style.border_color = Color("#4ecdc4")
	_caption_style.set_border_width_all(1)
	_caption_style.set_corner_radius_all(0)
	_caption_style.content_margin_left = 12
	_caption_style.content_margin_right = 16
	_caption_style.content_margin_top = 10
	_caption_style.content_margin_bottom = 10
	_caption_panel.add_theme_stylebox_override("panel", _caption_style)
	_root.add_child(_caption_panel)

	var chbox := HBoxContainer.new()
	chbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chbox.add_theme_constant_override("separation", 12)
	_caption_panel.add_child(chbox)

	_caption_accent = ColorRect.new()
	_caption_accent.custom_minimum_size = Vector2(3, 0)
	_caption_accent.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_caption_accent.color = Color("#4ecdc4")
	_caption_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chbox.add_child(_caption_accent)

	_caption_portrait_box = PanelContainer.new()
	_caption_portrait_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_portrait_box.visible = false
	_caption_portrait_style = StyleBoxFlat.new()
	_caption_portrait_style.bg_color = Color(0.04, 0.06, 0.10, 0.96)
	_caption_portrait_style.border_color = Color("#ff465c")
	_caption_portrait_style.set_border_width_all(1)
	_caption_portrait_style.set_content_margin_all(2)
	_caption_portrait_box.add_theme_stylebox_override("panel", _caption_portrait_style)
	chbox.add_child(_caption_portrait_box)

	_caption_portrait = TextureRect.new()
	_caption_portrait.custom_minimum_size = Vector2(46, 46)
	_caption_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_caption_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_caption_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_caption_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_portrait_box.add_child(_caption_portrait)

	var cvbox := VBoxContainer.new()
	cvbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cvbox.add_theme_constant_override("separation", 4)
	chbox.add_child(cvbox)

	_caption_tag_label = Label.new()
	_caption_tag_label.name = "PrologueCaptionTag"
	_caption_tag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_tag_label.add_theme_font_size_override("font_size", 10)
	_caption_tag_label.add_theme_color_override("font_color", Color("#4ecdc4"))
	cvbox.add_child(_caption_tag_label)

	_caption_body_label = Label.new()
	_caption_body_label.name = "PrologueCaptionBody"
	_caption_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption_body_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_body_label.add_theme_font_size_override("font_size", 14)
	_caption_body_label.add_theme_color_override("font_color", Color("#edf5ff"))
	_caption_body_label.add_theme_color_override("font_outline_color", Color("#05080f"))
	_caption_body_label.add_theme_constant_override("outline_size", 2)
	cvbox.add_child(_caption_body_label)

	# Centered 2.55s "THREE DAYS LATER — SECTOR 04" Title Card (Beat 4 end)
	_title_card_center = CenterContainer.new()
	_title_card_center.name = "PrologueTitleCardCenter"
	_title_card_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_card_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_card_center.visible = false
	_root.add_child(_title_card_center)

	var tvbox := VBoxContainer.new()
	tvbox.alignment = BoxContainer.ALIGNMENT_CENTER
	tvbox.add_theme_constant_override("separation", 10)
	tvbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_card_center.add_child(tvbox)

	_title_card_label = Label.new()
	_title_card_label.name = "PrologueTitleCardLabel"
	_title_card_label.text = "THREE DAYS LATER — SECTOR 04"
	_title_card_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_card_label.add_theme_font_override("font", FONT_DISPLAY)
	_title_card_label.add_theme_font_size_override("font_size", 28)
	_title_card_label.add_theme_color_override("font_color", Color("#eaf6ff"))
	_title_card_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tvbox.add_child(_title_card_label)

	_title_card_line = ColorRect.new()
	_title_card_line.custom_minimum_size = Vector2(260, 2)
	_title_card_line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_title_card_line.color = Color("#4ecdc4")
	_title_card_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tvbox.add_child(_title_card_line)

	# Subtle, non-intrusive top-right SKIP PROLOGUE button (never hijacks ESC!)
	_skip_btn = Button.new()
	_skip_btn.name = "PrologueSkipButton"
	_skip_btn.text = "SKIP PROLOGUE"
	_skip_btn.add_to_group("prologue_skip_button")
	_skip_btn.focus_mode = Control.FOCUS_NONE
	_skip_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	_skip_btn.add_theme_font_size_override("font_size", 11)
	_skip_btn.add_theme_color_override("font_color", Color("#b8e6ea"))
	_skip_btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	_skip_btn.add_theme_color_override("font_pressed_color", Color("#4ecdc4"))

	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color(0.032, 0.052, 0.084, 0.78)
	sb_n.border_color = Color(0.306, 0.804, 0.769, 0.62)
	sb_n.set_border_width_all(1)
	sb_n.set_corner_radius_all(0)
	sb_n.content_margin_left = 10
	sb_n.content_margin_right = 10
	sb_n.content_margin_top = 6
	sb_n.content_margin_bottom = 6
	_skip_btn.add_theme_stylebox_override("normal", sb_n)

	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.060, 0.115, 0.155, 0.92)
	sb_h.border_color = Color("#4ecdc4")
	_skip_btn.add_theme_stylebox_override("hover", sb_h)
	_skip_btn.add_theme_stylebox_override("pressed", sb_h)

	_skip_btn.pressed.connect(skip_prologue)
	_root.add_child(_skip_btn)


func _set_caption(tag_text: String, body_text: String, accent_col: Color, portrait_id: String) -> void:
	if _caption_tag_label != null:
		_caption_tag_label.text = tag_text
		_caption_tag_label.add_theme_color_override("font_color", accent_col)
	if _caption_body_label != null:
		_caption_body_label.text = body_text
	if _caption_style != null:
		_caption_style.border_color = accent_col
	if _caption_accent != null:
		_caption_accent.color = accent_col
	if _caption_portrait_box != null and _caption_portrait != null:
		if not portrait_id.is_empty():
			var tex := PixelArtFactory.get_portrait_texture(portrait_id)
			_caption_portrait.texture = tex
			_caption_portrait_box.visible = tex != null
			if _caption_portrait_style != null:
				_caption_portrait_style.border_color = accent_col
		else:
			_caption_portrait_box.visible = false
	if _caption_panel != null:
		_caption_panel.visible = true
	call_deferred("_relayout")


func _on_safe_area_changed(_margins: Dictionary) -> void:
	_relayout()


func _get_vp_size() -> Vector2:
	var vp := get_viewport()
	return vp.get_visible_rect().size if vp != null else Vector2(1280.0, 720.0)


func _get_safe_margins() -> Dictionary:
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	if mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform")) and mrp.has_method("get_safe_margins"):
		return mrp.call("get_safe_margins")
	return {"left": 0.0, "right": 0.0, "top": 0.0, "bottom": 0.0}


func _is_mobile_layout() -> bool:
	var mrp := get_node_or_null("/root/MobileRuntimeProfile")
	return mrp != null and mrp.has_method("is_mobile_platform") and bool(mrp.call("is_mobile_platform"))


func _relayout() -> void:
	var vp_size := _get_vp_size()
	var margins := _get_safe_margins()
	var safe_l := float(margins.get("left", 0.0))
	var safe_r := float(margins.get("right", 0.0))
	var safe_t := float(margins.get("top", 0.0))
	var safe_b := float(margins.get("bottom", 0.0))
	var narrow_portrait := vp_size.y > vp_size.x or vp_size.x < 720.0

	_apply_letterbox_geometry()
	_layout_skip_button()
	_layout_pod_prompt_ui()

	if _title_card_label != null:
		_title_card_label.add_theme_font_size_override("font_size", 22 if narrow_portrait else 28)

	if _caption_panel != null:
		var bar_h := vp_size.y * maxf(_letterbox_ratio, LETTERBOX_RATIO)
		var tag_sz := 11 if narrow_portrait else 10
		var body_sz := 15 if narrow_portrait else 14
		if _caption_tag_label != null:
			_caption_tag_label.add_theme_font_size_override("font_size", tag_sz)
		if _caption_body_label != null:
			_caption_body_label.add_theme_font_size_override("font_size", body_sz)

		var pad_h := maxf(maxf(safe_l, safe_r) + 16.0, 18.0)
		var card_w := clampf(vp_size.x - pad_h * 2.0, 260.0, 740.0)
		var portrait_reserve := 64.0 if (_caption_portrait_box != null and _caption_portrait_box.visible) else 0.0
		if _caption_body_label != null:
			_caption_body_label.custom_minimum_size = Vector2(maxf(160.0, card_w - 48.0 - portrait_reserve), 0.0)
		_caption_panel.custom_minimum_size = Vector2(card_w, 0.0)
		_caption_panel.size = Vector2(card_w, 0.0)
		var card_h := maxf(_caption_panel.get_combined_minimum_size().y, 64.0)
		_caption_panel.size = Vector2(card_w, card_h)

		var bot_limit := vp_size.y - maxf(bar_h, safe_b) - 14.0
		if _phase == Phase.BEAT1_POD_TRAPPED and _breakout_btn != null:
			# Always sit strictly ABOVE the breakout button with a clean 14px gap (zero overlap!)
			bot_limit = minf(bot_limit, _breakout_btn.position.y - 14.0)
		var min_top := maxf(bar_h, safe_t) + 14.0
		if _skip_btn != null and _skip_btn.visible:
			min_top = maxf(min_top, _skip_btn.position.y + _skip_btn.size.y + 10.0)
		if _pod_status_pill != null and _pod_status_pill.visible:
			min_top = maxf(min_top, _pod_status_pill.position.y + _pod_status_pill.size.y + 10.0)
		var card_y := clampf(bot_limit - card_h, min_top, maxf(min_top, vp_size.y - card_h - 12.0))
		_caption_panel.position = Vector2((vp_size.x - card_w) * 0.5, card_y)


func _layout_pod_prompt_ui() -> void:
	var vp_size := _get_vp_size()
	var margins := _get_safe_margins()
	var safe_l := float(margins.get("left", 0.0))
	var safe_r := float(margins.get("right", 0.0))
	var safe_t := float(margins.get("top", 0.0))
	var safe_b := float(margins.get("bottom", 0.0))
	var is_mobile := _is_mobile_layout()
	var narrow_portrait := vp_size.x < 720.0
	var bar_h := vp_size.y * (0.0 if (is_mobile and _phase != Phase.BEAT4_CLIMAX) else _letterbox_ratio)

	# Frost vignette edges framing the viewport gently inside Pod LZ-00
	var edge := 22.0 if narrow_portrait else 34.0
	if _frost_top != null:
		_frost_top.position = Vector2(0.0, bar_h)
		_frost_top.size = Vector2(vp_size.x, edge)
	if _frost_bot != null:
		_frost_bot.position = Vector2(0.0, vp_size.y - bar_h - edge)
		_frost_bot.size = Vector2(vp_size.x, edge)
	if _frost_left != null:
		_frost_left.position = Vector2(0.0, bar_h + edge)
		_frost_left.size = Vector2(edge, maxf(0.0, vp_size.y - (bar_h + edge) * 2.0))
	if _frost_right != null:
		_frost_right.position = Vector2(vp_size.x - edge, bar_h + edge)
		_frost_right.size = Vector2(edge, maxf(0.0, vp_size.y - (bar_h + edge) * 2.0))

	if _pod_status_pill != null:
		if _pod_status_lbl != null:
			_pod_status_lbl.add_theme_font_size_override("font_size", 10 if narrow_portrait else 12)
		var psz := _pod_status_pill.get_combined_minimum_size()
		var max_w := vp_size.x - safe_l - safe_r - 24.0
		if _skip_btn != null and _skip_btn.visible and not narrow_portrait:
			max_w = minf(max_w, _skip_btn.position.x - safe_l - 24.0)
		var pw := minf(psz.x + 8.0, maxf(210.0, max_w))
		var py := maxf(safe_t + 10.0, bar_h + 12.0)
		if is_mobile and _skip_btn != null and _skip_btn.visible and narrow_portrait:
			py = maxf(py, _skip_btn.position.y + _skip_btn.size.y + 8.0)
		_pod_status_pill.size = Vector2(pw, psz.y)
		_pod_status_pill.position = Vector2(maxf(safe_l + 14.0, 18.0), py)

	if _breakout_btn != null:
		_breakout_btn.add_theme_font_size_override("font_size", 13 if narrow_portrait else 15)
		var bsz := _breakout_btn.get_combined_minimum_size()
		var bw := maxf(bsz.x + 12.0, 236.0 if narrow_portrait else 278.0)
		var bh := maxf(bsz.y + 4.0, 48.0 if is_mobile else 44.0)
		var bot_y := vp_size.y - maxf(bar_h, safe_b) - bh - (26.0 if not is_mobile else 24.0)
		# On mobile, lift cleanly above virtual thumbstick/action cluster so zero overlap!
		if is_mobile:
			bot_y = minf(bot_y, vp_size.y * (0.56 if narrow_portrait else 0.58) - bh * 0.5)
		_breakout_btn.size = Vector2(bw, bh)
		_breakout_btn.position = Vector2((vp_size.x - bw) * 0.5, maxf(bar_h + 56.0, bot_y))


func _layout_skip_button() -> void:
	if _skip_btn == null:
		return
	var vp_size := _get_vp_size()
	var margins := _get_safe_margins()
	var safe_l := float(margins.get("left", 0.0))
	var safe_r := float(margins.get("right", 0.0))
	var safe_t := float(margins.get("top", 0.0))
	var is_mobile := _is_mobile_layout()
	var narrow_portrait := vp_size.x < 720.0

	var font_sz := 10 if narrow_portrait else 11
	_skip_btn.add_theme_font_size_override("font_size", font_sz)
	var min_sz := _skip_btn.get_combined_minimum_size()
	var btn_w := maxf(min_sz.x, 122.0 if narrow_portrait else 132.0)
	var btn_h := maxf(min_sz.y, 34.0 if is_mobile else 28.0)

	var pad_r := maxf(safe_r + 14.0, 18.0 if is_mobile else 14.0)
	var top_y := maxf(safe_t + 8.0, vp_size.y * 0.04 + 10.0)

	if _phase == Phase.BEAT4_CLIMAX:
		var bar_h := vp_size.y * LETTERBOX_RATIO
		top_y = maxf(safe_t + 8.0, (bar_h - btn_h) * 0.5)
	elif (_phase == Phase.BEAT1_POD_TRAPPED or _phase == Phase.BEAT1_POD_STEP_OUT) and not is_mobile:
		var bar_h := vp_size.y * LETTERBOX_RATIO
		top_y = maxf(safe_t + 8.0, (bar_h - btn_h) * 0.5)
	else:
		if _hud != null and is_instance_valid(_hud):
			var obj_panel: Variant = _hud.get("_objective_panel")
			if obj_panel is Control and (obj_panel as Control).visible:
				var r := (obj_panel as Control).get_global_rect()
				if r.size.y > 4.0:
					top_y = maxf(top_y, r.end.y + (10.0 if is_mobile else 26.0))
			var toast_lbl: Variant = _hud.get("_toast_label")
			if toast_lbl is Control and (toast_lbl as Control).visible:
				var tr := (toast_lbl as Control).get_global_rect()
				if tr.size.y > 4.0:
					top_y = maxf(top_y, tr.end.y + 8.0)
		if is_mobile:
			var mc := get_node_or_null("/root/MobileControls")
			if mc != null and mc.has_method("get_button_rect"):
				var pause_r: Rect2 = mc.call("get_button_rect", "pause")
				if pause_r.size.y > 4.0:
					top_y = maxf(top_y, pause_r.end.y + 8.0)
				for bid in ["hack", "shoot", "blitz", "interact"]:
					var br: Rect2 = mc.call("get_button_rect", bid)
					if br.size.y > 4.0:
						top_y = minf(top_y, maxf(safe_t + 8.0, br.position.y - btn_h - 8.0))
		if _letterbox_ratio > 0.02 and not is_mobile:
			top_y = maxf(top_y, vp_size.y * _letterbox_ratio + 8.0)

	_skip_btn.size = Vector2(btn_w, btn_h)
	_skip_btn.position = Vector2(maxf(safe_l + 10.0, vp_size.x - pad_r - btn_w), top_y)


func _apply_letterbox_geometry() -> void:
	var vp_size := _get_vp_size()
	var eff_ratio := _letterbox_ratio
	if _is_mobile_layout() and _phase != Phase.BEAT4_CLIMAX:
		eff_ratio = 0.0
	var h := vp_size.y * clampf(eff_ratio, 0.0, 0.25)
	var show_bars := h > 0.5
	if _bar_top != null:
		_bar_top.visible = show_bars
		_bar_top.position = Vector2.ZERO
		_bar_top.size = Vector2(vp_size.x, h)
	if _bar_top_line != null:
		_bar_top_line.visible = show_bars
		_bar_top_line.position = Vector2(0.0, h)
		_bar_top_line.size = Vector2(vp_size.x, 1.0)
	if _bar_bot != null:
		_bar_bot.visible = show_bars
		_bar_bot.position = Vector2(0.0, vp_size.y - h)
		_bar_bot.size = Vector2(vp_size.x, h)
	if _bar_bot_line != null:
		_bar_bot_line.visible = show_bars
		_bar_bot_line.position = Vector2(0.0, vp_size.y - h - 1.0)
		_bar_bot_line.size = Vector2(vp_size.x, 1.0)


func get_state() -> Dictionary:
	return {
		"phase": _phase,
		"phase_timer": _phase_timer,
		"pod_hits": _pod_hits,
		"breakout_visible": _breakout_btn != null and _breakout_btn.visible,
		"breakout_rect": _breakout_btn.get_global_rect() if _breakout_btn != null else Rect2(),
		"pod_status_rect": _pod_status_pill.get_global_rect() if _pod_status_pill != null else Rect2(),
		"letterbox_ratio": _letterbox_ratio,
		"caption_tag": _caption_tag_label.text if _caption_tag_label != null else "",
		"caption_text": _caption_body_label.text if _caption_body_label != null else "",
		"caption_visible": _caption_panel != null and _caption_panel.visible and _caption_panel.modulate.a > 0.05,
		"caption_rect": _caption_panel.get_global_rect() if _caption_panel != null else Rect2(),
		"skip_visible": _skip_btn != null and _skip_btn.visible,
		"skip_rect": _skip_btn.get_global_rect() if _skip_btn != null else Rect2(),
		"title_card_visible": _title_card_center != null and _title_card_center.visible and _title_card_center.modulate.a > 0.05,
		"title_card_text": _title_card_label.text if _title_card_label != null else "",
		"purge_fired": _purge_fired,
		"purge_kneel_applied": _purge_kneel_applied,
		"handoff_started": _handoff_started,
	}
