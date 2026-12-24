extends Node

## Minimal, zero-visual-mutation mobile platform detector & safe-area helper.
##
## Strictly detects native mobile platforms (Android / iOS) or desktop
## `--simulate-mobile-profile`, and reports viewport-scaled display safe-area
## margins via DisplayServer.get_display_safe_area().
##
## NEVER modifies scaling_3d_scale, WorldEnvironment, lighting, shadows,
## particles, MultiMeshInstance3D, shaders, or FPS caps.

signal safe_area_changed(margins: Dictionary)

var is_mobile_active: bool = false
var is_simulated_mobile: bool = false

var _last_safe_margins: Dictionary = {
	"left": 0.0,
	"top": 0.0,
	"right": 0.0,
	"bottom": 0.0,
}


func _ready() -> void:
	set_process(false)
	set_physics_process(false)

	is_simulated_mobile = _has_cli_flag("--simulate-mobile-profile")
	var is_native_mobile: bool = (
		OS.has_feature("mobile")
		or OS.has_feature("android")
		or OS.has_feature("ios")
	)
	is_mobile_active = is_native_mobile or is_simulated_mobile

	# Hard desktop early-exit: zero overhead, zero listeners, zero mutations.
	if not is_mobile_active:
		return

	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_size_changed):
		vp.size_changed.connect(_on_viewport_size_changed)
	_last_safe_margins = get_safe_margins()


func is_mobile_platform() -> bool:
	return is_mobile_active


func get_safe_margins() -> Dictionary:
	var margins: Dictionary = {
		"left": 0.0,
		"top": 0.0,
		"right": 0.0,
		"bottom": 0.0,
	}
	var vp := get_viewport()
	if vp == null or DisplayServer.get_name() == "headless":
		return margins

	var safe_area: Rect2i = DisplayServer.get_display_safe_area()
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var win_size: Vector2i = DisplayServer.window_get_size()
	if (
		safe_area.size.x <= 0
		or safe_area.size.y <= 0
		or screen_size.x <= 0
		or screen_size.y <= 0
		or win_size.x <= 0
		or win_size.y <= 0
	):
		return margins

	var win_pos: Vector2i = DisplayServer.window_get_position()
	var win_rect := Rect2i(win_pos, win_size)
	var clamped_safe: Rect2i = safe_area.intersection(win_rect)
	if clamped_safe.size.x <= 0 or clamped_safe.size.y <= 0:
		return margins

	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return margins

	var scale_x: float = vp_size.x / float(win_size.x)
	var scale_y: float = vp_size.y / float(win_size.y)

	margins["left"] = maxf(0.0, float(clamped_safe.position.x - win_rect.position.x) * scale_x)
	margins["top"] = maxf(0.0, float(clamped_safe.position.y - win_rect.position.y) * scale_y)
	margins["right"] = maxf(0.0, float(win_rect.end.x - clamped_safe.end.x) * scale_x)
	margins["bottom"] = maxf(0.0, float(win_rect.end.y - clamped_safe.end.y) * scale_y)
	return margins


func _on_viewport_size_changed() -> void:
	var margins := get_safe_margins()
	if margins != _last_safe_margins:
		_last_safe_margins = margins
		safe_area_changed.emit(margins)


func _has_cli_flag(flag: String) -> bool:
	for a in OS.get_cmdline_args():
		if a == flag:
			return true
	for ua in OS.get_cmdline_user_args():
		if ua == flag:
			return true
	return false
