class_name IntroScene
extends Control

## Launch Intro Sequence for SECTOR ZERO.
## 1. Brief minimalist MIEX wordmark card (~1.4s) on pure dark backdrop with subtle low synth hum.
## 2. Full-screen aspect-preserved playback of res://assets/video/sector_zero_intro.ogv.
## 3. Smooth fade-to-black handoff into res://scenes/main_menu.tscn on completion or skip
##    (Space, Enter, Escape, or mouse click / touch after a 0.35s grace period).

const MAIN_MENU_SCENE_PATH: String = "res://scenes/main_menu.tscn"
const INTRO_VIDEO_PATH: String = "res://assets/video/sector_zero_intro.ogv"

const MIEX_FADE_IN_SEC: float = 0.35
const MIEX_HOLD_SEC: float = 0.70
const MIEX_FADE_OUT_SEC: float = 0.35
const VIDEO_REVEAL_FADE_SEC: float = 0.18
const FINISH_FADE_OUT_SEC: float = 0.35
const SKIP_FADE_OUT_SEC: float = 0.26
const SKIP_GRACE_SEC: float = 0.35
const VIDEO_WATCHDOG_SEC: float = 11.0

enum Phase {
	MIEX_CARD,
	VIDEO,
	TRANSITIONING,
}

@onready var _video_container: AspectRatioContainer = $VideoContainer
@onready var _video_player: VideoStreamPlayer = $VideoContainer/IntroVideoPlayer
@onready var _miex_container: CenterContainer = $MiexContainer
@onready var _miex_label: Label = $MiexContainer/MiexLabel
@onready var _fade_overlay: ColorRect = $FadeOverlay

var _phase: Phase = Phase.MIEX_CARD
var _elapsed_sec: float = 0.0
var _video_elapsed_sec: float = 0.0
var _active_tween: Tween = null
var _transitioning: bool = false


func _ready() -> void:
	# Keep mobile overlay suppressed during the launch intro.
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("set_modal_open"):
		gs.call("set_modal_open", "main_menu", true)

	_miex_container.visible = true
	_miex_container.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_miex_label.text = "MIEX"
	call_deferred("_sync_miex_pivot")

	_video_container.visible = false
	_video_container.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_fade_overlay.color = Color(0.0, 0.0, 0.0, 0.0)

	# Ensure linear filtering on the upscaled video even when the project default is Nearest.
	_video_player.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if _video_player.stream == null and ResourceLoader.exists(INTRO_VIDEO_PATH):
		_video_player.stream = ResourceLoader.load(INTRO_VIDEO_PATH) as VideoStream
	if not _video_player.finished.is_connected(_on_video_finished):
		_video_player.finished.connect(_on_video_finished)

	_start_miex_card()


func _exit_tree() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = null
	if _video_player != null and _video_player.is_playing():
		_video_player.stop()


func _process(delta: float) -> void:
	_elapsed_sec += delta
	if _phase == Phase.VIDEO and not _transitioning:
		_video_elapsed_sec += delta
		# Safety fallback if a headless or unsupported audio/video backend stops without firing finished.
		if _video_elapsed_sec > 0.6 and not _video_player.is_playing():
			_begin_transition_to_main_menu(FINISH_FADE_OUT_SEC)
		elif _video_elapsed_sec >= VIDEO_WATCHDOG_SEC:
			_begin_transition_to_main_menu(FINISH_FADE_OUT_SEC)


func _input(event: InputEvent) -> void:
	if _transitioning or _elapsed_sec < SKIP_GRACE_SEC:
		return

	var should_skip := false
	if event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			match key_ev.keycode:
				KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE:
					should_skip = true
	elif event is InputEventMouseButton:
		var mb_ev := event as InputEventMouseButton
		if mb_ev.pressed and (mb_ev.button_index == MOUSE_BUTTON_LEFT or mb_ev.button_index == MOUSE_BUTTON_RIGHT):
			should_skip = true
	elif event is InputEventScreenTouch:
		var touch_ev := event as InputEventScreenTouch
		if touch_ev.pressed:
			should_skip = true

	if should_skip:
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		_begin_transition_to_main_menu(SKIP_FADE_OUT_SEC)


func _sync_miex_pivot() -> void:
	if _miex_label != null:
		_miex_label.pivot_offset = _miex_label.size * 0.5


func _start_miex_card() -> void:
	_phase = Phase.MIEX_CARD

	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_intro_miex_hum"):
		am.call("play_intro_miex_hum", -7.5)

	_miex_label.scale = Vector2(0.985, 0.985)
	_active_tween = create_tween()
	_active_tween.set_parallel(true)
	_active_tween.tween_property(_miex_container, "modulate:a", 1.0, MIEX_FADE_IN_SEC)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(_miex_label, "scale", Vector2.ONE, MIEX_FADE_IN_SEC)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_active_tween.set_parallel(false)
	_active_tween.tween_interval(MIEX_HOLD_SEC)
	_active_tween.tween_property(_miex_container, "modulate:a", 0.0, MIEX_FADE_OUT_SEC)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_active_tween.tween_callback(_start_intro_video)


func _start_intro_video() -> void:
	if _transitioning:
		return

	_phase = Phase.VIDEO
	_video_elapsed_sec = 0.0
	_miex_container.visible = false

	if _video_player.stream == null:
		_begin_transition_to_main_menu(SKIP_FADE_OUT_SEC)
		return

	_video_container.visible = true
	_video_container.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_video_player.volume_db = 0.0
	_video_player.play()

	_active_tween = create_tween()
	_active_tween.tween_property(_video_container, "modulate:a", 1.0, VIDEO_REVEAL_FADE_SEC)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_video_finished() -> void:
	if _transitioning:
		return
	_begin_transition_to_main_menu(FINISH_FADE_OUT_SEC)


func _begin_transition_to_main_menu(fade_duration: float) -> void:
	if _transitioning:
		return
	_transitioning = true
	_phase = Phase.TRANSITIONING

	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()

	var dur := maxf(fade_duration, 0.05)
	_active_tween = create_tween()
	_active_tween.set_parallel(true)
	_active_tween.tween_property(_fade_overlay, "color:a", 1.0, dur)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if _video_player != null and _video_player.is_playing():
		_active_tween.tween_property(_video_player, "volume_db", -36.0, dur)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_active_tween.set_parallel(false)
	_active_tween.tween_callback(_complete_scene_handoff)


func _complete_scene_handoff() -> void:
	if _video_player != null and _video_player.is_playing():
		_video_player.stop()
	var tree := get_tree()
	if tree != null:
		tree.change_scene_to_file(MAIN_MENU_SCENE_PATH)
