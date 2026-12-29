class_name OpeningSequenceController
extends CanvasLayer

## Crisp 3.5s Atmospheric Rooftop Safehouse Arrival Handoff for SECTOR ZERO (scenes/main.tscn).
## Replaces the old scripted rooftop drone flyby & static monologue after completing/skipping
## the playable Lazarus Bio-Lab Prologue:
##   - Smooth rain & rooftop fade-in from black (0.0s..1.1s)
##   - Smooth short camera settle onto Vex/Arthur via CameraRig3D cutscene pan API (0.0s..1.5s)
##   - Brief silent cyan visor HUD boot-up scanline & HUD chrome fade-in (1.5s..3.2s)
##   - Clean gameplay unlock at 3.5s + immediate silent RadioCommsBanner from Fixer Kael
##   - Safe on direct dev/test launches of scenes/main.tscn (never hangs or soft-locks)
##   - Strictly ZERO voice/speech audio and ZERO typewriter blips.

signal sequence_started
signal beat_changed(beat_index: int)
signal sequence_finished(skipped: bool)

const HANDOFF_DURATION_SEC: float = 3.5
const FADE_IN_SEC: float = 1.05
const CAMERA_RELEASE_SEC: float = 1.45
const VISOR_BOOT_SEC: float = 1.55
const HUD_RESTORE_SEC: float = 2.15
const LETTERBOX_TARGET_RATIO: float = 0.08
const LETTERBOX_RETRACT_START_SEC: float = 2.45

var _scene_root: Node3D = null
var _player: Player3D = null
var _camera_rig: CameraRig3D = null
var _hud: GameHUD = null

var _active: bool = false
var _retracting: bool = false
var _total_timer: float = 0.0
var _letterbox_ratio: float = 0.0
var _camera_released: bool = false
var _visor_boot_fired: bool = false
var _hud_restored: bool = false
var _visor_flash_timer: float = -1.0

# Minimal arrival handoff UI nodes
var _root: Control = null
var _fade_veil: ColorRect = null
var _visor_tint: ColorRect = null
var _visor_scanline: ColorRect = null
var _bar_top: ColorRect = null
var _bar_top_line: ColorRect = null
var _bar_bot: ColorRect = null
var _bar_bot_line: ColorRect = null


func _ready() -> void:
	layer = 32
	visible = false
	_build_ui()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_relayout):
		vp.size_changed.connect(_relayout)
	_relayout()


func _exit_tree() -> void:
	if _active:
		_active = false
		if _player != null and is_instance_valid(_player):
			_player.set_cutscene_locked(false)
		if _camera_rig != null and is_instance_valid(_camera_rig):
			_camera_rig.end_cutscene_pan()
		if _hud != null and is_instance_valid(_hud) and _hud.has_method("set_cutscene_chrome_ducked"):
			_hud.set_cutscene_chrome_ducked(false, 0.0)
		var gs := get_node_or_null("/root/GameState")
		if gs != null and gs.has_method("set_modal_open"):
			gs.call("set_modal_open", "opening_sequence", false)


func bind_context(scene_root: Node3D, player: Player3D, camera_rig: CameraRig3D, hud: GameHUD) -> void:
	_scene_root = scene_root
	_player = player
	_camera_rig = camera_rig
	_hud = hud


func try_start_if_needed() -> bool:
	if _active:
		return false
	if GameState == null:
		return false
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null and not str(zm.get("pending_spawn_zone_id")).is_empty():
		GameState.prologue_arrival_handoff_pending = false
		return false
	var should_run := GameState.prologue_arrival_handoff_pending or (not GameState.opening_sequence_seen)
	if not should_run:
		return false
	return start_sequence()


func start_sequence() -> bool:
	if _active or _player == null or _camera_rig == null:
		return false

	_active = true
	_retracting = false
	_total_timer = 0.0
	_letterbox_ratio = LETTERBOX_TARGET_RATIO
	_camera_released = false
	_visor_boot_fired = false
	_hud_restored = false
	_visor_flash_timer = -1.0

	if GameState != null:
		GameState.prologue_arrival_handoff_pending = false
		GameState.prologue_objective_override = ""
		GameState.set_modal_open("opening_sequence", true)

	_player.set_facing_dir(1)
	_player.set_cutscene_locked(true)

	if _hud != null and _hud.has_method("set_cutscene_chrome_ducked"):
		_hud.set_cutscene_chrome_ducked(true, 0.0)

	# Snap camera slightly elevated over the rain-slick Rooftop Safehouse, then glide smoothly down onto the player
	var ppos := _get_player_pos()
	_camera_rig.snap_cutscene_pan(ppos + Vector3(1.85, 1.95, 0.0), 15.6, 2.6)

	visible = true
	if _fade_veil != null:
		_fade_veil.visible = true
		_fade_veil.color = Color(0.008, 0.012, 0.022, 1.0)
	if _visor_tint != null:
		_visor_tint.visible = false
	if _visor_scanline != null:
		_visor_scanline.visible = false

	_relayout()
	sequence_started.emit()
	beat_changed.emit(0)
	return true


func is_sequence_active() -> bool:
	return _active


func skip_sequence() -> void:
	if not _active:
		return
	_finish_sequence(true)


func _process(delta: float) -> void:
	var dt := clampf(delta, 0.0, 0.05)

	if not _active:
		if _retracting:
			_letterbox_ratio = move_toward(_letterbox_ratio, 0.0, dt * 0.35)
			_apply_letterbox_geometry()
			if _letterbox_ratio <= 0.001:
				_retracting = false
				visible = false
		return

	_total_timer += dt
	var t := _total_timer

	# 1. Smooth fade-in from black onto the rain-drenched Rooftop Safehouse
	if _fade_veil != null:
		var fa := clampf(1.0 - (t / FADE_IN_SEC), 0.0, 1.0)
		_fade_veil.color.a = fa
		_fade_veil.visible = fa > 0.005

	# 2. Smoothly settle camera onto the player
	if not _camera_released:
		var u := clampf(t / CAMERA_RELEASE_SEC, 0.0, 1.0)
		var ppos := _get_player_pos()
		if _camera_rig != null and is_instance_valid(_camera_rig):
			_camera_rig.update_cutscene_target(
				ppos + Vector3(lerpf(1.85, 0.25, u), lerpf(1.95, 1.25, u), 0.0),
				lerpf(15.6, 13.8, u)
			)
		if t >= CAMERA_RELEASE_SEC:
			_camera_released = true
			if _camera_rig != null and is_instance_valid(_camera_rig):
				_camera_rig.end_cutscene_pan()

	# 3. Crisp brief visor boot-up scanline (non-speech)
	if not _visor_boot_fired and t >= VISOR_BOOT_SEC:
		_visor_boot_fired = true
		_trigger_visor_boot_flash()
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_intro_miex_hum"):
			am.call("play_intro_miex_hum", -14.5)

	_update_visor_flash(dt)

	# 4. Fade gameplay HUD & mobile touch controls cleanly back in
	if not _hud_restored and t >= HUD_RESTORE_SEC:
		_hud_restored = true
		if _hud != null and is_instance_valid(_hud) and _hud.has_method("set_cutscene_chrome_ducked"):
			_hud.set_cutscene_chrome_ducked(false, 0.90)
		var mc := get_node_or_null("/root/MobileControls")
		if mc != null and mc.has_method("fade_in_from_cutscene"):
			mc.call("fade_in_from_cutscene", 0.90)

	# 5. Smoothly retract arrival letterbox bars
	if t >= LETTERBOX_RETRACT_START_SEC:
		var rt := clampf((t - LETTERBOX_RETRACT_START_SEC) / maxf(0.2, HANDOFF_DURATION_SEC - LETTERBOX_RETRACT_START_SEC), 0.0, 1.0)
		_letterbox_ratio = lerpf(LETTERBOX_TARGET_RATIO, 0.0, rt * rt * (3.0 - 2.0 * rt))
	_apply_letterbox_geometry()

	if t >= HANDOFF_DURATION_SEC:
		_finish_sequence(false)


func _finish_sequence(skipped: bool) -> void:
	if not _active:
		return
	_active = false

	if _camera_rig != null and is_instance_valid(_camera_rig):
		_camera_rig.end_cutscene_pan()

	if _fade_veil != null:
		_fade_veil.visible = false
		_fade_veil.color.a = 0.0
	if _visor_tint != null:
		_visor_tint.visible = false
	if _visor_scanline != null:
		_visor_scanline.visible = false

	if GameState != null:
		GameState.opening_sequence_seen = true
		GameState.prologue_arrival_handoff_pending = false
		GameState.set_modal_open("opening_sequence", false)

	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("save_data"):
		sm.call("save_data")

	if _player != null and is_instance_valid(_player):
		_player.set_cutscene_locked(false)

	if not _hud_restored:
		_hud_restored = true
		var fade_t := 0.20 if skipped else 0.45
		if _hud != null and is_instance_valid(_hud) and _hud.has_method("set_cutscene_chrome_ducked"):
			_hud.set_cutscene_chrome_ducked(false, fade_t)
		var mc := get_node_or_null("/root/MobileControls")
		if mc != null and mc.has_method("fade_in_from_cutscene"):
			mc.call("fade_in_from_cutscene", fade_t)

	# Immediately fire Kael's crisp silent RadioCommsBanner handoff (ZERO voice / ZERO blips)
	if GameState != null and GameState.has_method("push_radio_comms_once"):
		GameState.push_radio_comms_once(
			"opening_kael_handoff",
			"kael",
			"KAEL // SECTOR 04 FIXER",
			"You're alive? Orlov dumped you in Sector 04 three days ago. Drop down to the Alley — we're moving.",
			5.6,
			true
		)

	_retracting = _letterbox_ratio > 0.001
	if not _retracting:
		_letterbox_ratio = 0.0
		_apply_letterbox_geometry()
		visible = false

	sequence_finished.emit(skipped)


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "RooftopHandoffRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_fade_veil = ColorRect.new()
	_fade_veil.name = "ArrivalFadeVeil"
	_fade_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_veil.color = Color(0.008, 0.012, 0.022, 0.0)
	_fade_veil.visible = false
	_root.add_child(_fade_veil)

	_visor_tint = ColorRect.new()
	_visor_tint.name = "VisorBootTint"
	_visor_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_visor_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visor_tint.color = Color(0.28, 0.90, 0.94, 0.0)
	_visor_tint.visible = false
	_root.add_child(_visor_tint)

	_visor_scanline = ColorRect.new()
	_visor_scanline.name = "VisorBootScanline"
	_visor_scanline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visor_scanline.color = Color(0.45, 0.98, 1.0, 0.55)
	_visor_scanline.visible = false
	_root.add_child(_visor_scanline)

	_bar_top = ColorRect.new()
	_bar_top.name = "ArrivalLetterboxTop"
	_bar_top.color = Color(0.008, 0.012, 0.020, 0.96)
	_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bar_top)

	_bar_top_line = ColorRect.new()
	_bar_top_line.color = Color(0.306, 0.804, 0.769, 0.30)
	_bar_top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bar_top_line)

	_bar_bot = ColorRect.new()
	_bar_bot.name = "ArrivalLetterboxBot"
	_bar_bot.color = Color(0.008, 0.012, 0.020, 0.96)
	_bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bar_bot)

	_bar_bot_line = ColorRect.new()
	_bar_bot_line.color = Color(0.306, 0.804, 0.769, 0.30)
	_bar_bot_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bar_bot_line)


func _trigger_visor_boot_flash() -> void:
	_visor_flash_timer = 0.0
	if _visor_tint != null:
		_visor_tint.visible = true
		_visor_tint.color = Color(0.28, 0.90, 0.94, 0.16)
	if _visor_scanline != null:
		_visor_scanline.visible = true


func _update_visor_flash(dt: float) -> void:
	if _visor_flash_timer < 0.0:
		return
	_visor_flash_timer += dt
	var dur := 0.60
	var t := clampf(_visor_flash_timer / dur, 0.0, 1.0)
	var vp := get_viewport()
	var vp_size := vp.get_visible_rect().size if vp != null else Vector2(1280.0, 720.0)
	if _visor_tint != null:
		_visor_tint.color.a = 0.16 * pow(1.0 - t, 2.2)
		_visor_tint.visible = t < 1.0
	if _visor_scanline != null:
		var line_t := clampf(_visor_flash_timer / 0.48, 0.0, 1.0)
		_visor_scanline.position = Vector2(0.0, lerpf(vp_size.y * 0.08, vp_size.y * 0.92, line_t))
		_visor_scanline.size = Vector2(vp_size.x, 3.0)
		_visor_scanline.color.a = 0.50 * (1.0 - line_t)
		_visor_scanline.visible = line_t < 1.0
	if t >= 1.0:
		_visor_flash_timer = -1.0


func _relayout() -> void:
	_apply_letterbox_geometry()


func _apply_letterbox_geometry() -> void:
	var vp := get_viewport()
	var vp_size := vp.get_visible_rect().size if vp != null else Vector2(1280.0, 720.0)
	var h := vp_size.y * clampf(_letterbox_ratio, 0.0, 0.20)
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


func _get_player_pos() -> Vector3:
	if _player != null and is_instance_valid(_player):
		return _player.global_position
	return Vector3(-12.0, 4.05, -0.3)


func get_state() -> Dictionary:
	var vp := get_viewport()
	var vp_size := vp.get_visible_rect().size if vp != null else Vector2(1280.0, 720.0)
	return {
		"active": _active,
		"retracting": _retracting,
		"total_timer": _total_timer,
		"letterbox_ratio": _letterbox_ratio,
		"camera_released": _camera_released,
		"visor_boot_fired": _visor_boot_fired,
		"hud_restored": _hud_restored,
		"viewport_size": vp_size,
	}
