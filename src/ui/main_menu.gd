class_name MainMenuScene
extends Node3D

## Atmospheric PC Forward+ Main Menu for SECTOR ZERO.
## Features a random multi-zone / multi-vantage live 3D Forward+ backdrop pool across all 6 major
## areas (30 curated vantage points — 5 distinct angles per area across District 01 Neon Streets,
## District 01 Underground Sewer/Bunker, Last Harvest Fringe Golden-Sunset Outskirts, District 07
## Sunrise Harbor, Cloudhaven Sky-Citadel Sanctuary, and Syndicate Spire), dynamic location tag,
## smooth ~25s idle auto-cycle transitions, clean cyberpunk/neon-noir typography, full keyboard &
## mouse navigation, Continue / New Game / Settings / Quit flows, persistent settings in
## user://settings.cfg, and smooth fade/audio transitions.

const SETTINGS_CFG_PATH: String = "user://settings.cfg"
const GAMEPLAY_SCENE_PATH: String = "res://scenes/main.tscn"
const PROLOGUE_SCENE_PATH: String = "res://scenes/prologue_lab.tscn"
const IDLE_CYCLE_SECONDS: float = 25.0
const IDLE_CYCLE_FADE_OUT_SEC: float = 0.55
const IDLE_CYCLE_FADE_IN_SEC: float = 0.65

const FONT_DISPLAY: FontFile = preload("res://assets/fonts/ChakraPetch-SemiBold.ttf")
const FONT_PIXEL: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")
const FONT_PIXEL_BOLD: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")
const DISTRICT_BUILDER_SCRIPT := preload("res://src/world/district_builder.gd")
const DISTRICT_07_BUILDER_SCRIPT := preload("res://src/world/district_07_builder.gd")
const EDEN_SANCTUARY_BUILDER_SCRIPT := preload("res://src/world/eden_sanctuary_builder.gd")
const SYNDICATE_SPIRE_BUILDER_SCRIPT := preload("res://src/world/syndicate_spire_builder.gd")
const NOIR_SKY_SHADER := preload("res://shaders/noir_sky.gdshader")
const D07_HARBOR_SKY_SHADER := preload("res://shaders/d07_harbor_sky.gdshader")

const ZONE_IDS: Array[String] = [
	"d01_streets",
	"d01_sewer",
	"outskirts",
	"d07_harbor",
	"cloudhaven",
	"syndicate_spire",
]

static var _last_backdrop_spot_id: String = ""
static var _last_backdrop_zone_id: String = ""

const COL_CYAN := Color("#4ecdc4")
const COL_CYAN_BRIGHT := Color("#88f2ea")
const COL_AMBER := Color("#e8a848")
const COL_CORAL := Color("#d96b73")
const COL_TEXT_MAIN := Color("#eef6ff")
const COL_TEXT_SUB := Color("#8eaac2")
const COL_TEXT_DIM := Color("#5c748a")
const COL_PANEL_BG := Color(0.036, 0.054, 0.086, 0.92)
const COL_BTN_BG := Color(0.048, 0.074, 0.118, 0.84)
const COL_BTN_HOVER := Color(0.082, 0.128, 0.194, 0.94)
const COL_BTN_BORDER := Color("#2a4057")

const DEFAULT_SETTINGS: Dictionary = {
	"master": 0.88,
	"music": 0.78,
	"sfx": 0.85,
	"fullscreen": false,
	"vsync": true,
}

@onready var _world_env: WorldEnvironment = $WorldEnvironment
@onready var _dir_light: DirectionalLight3D = $DirectionalLight3D
@onready var _camera: Camera3D = $MenuCamera
@onready var _backdrop_root: Node3D = $BackdropRoot
@onready var _ui_layer: CanvasLayer = $MenuUI

var _district_builder: DistrictBuilder = null
var _active_builder_node: Node3D = null
var _active_backdrop_spot: Dictionary = {}
var _cam_base_pos: Vector3 = Vector3(24.9, 1.82, 5.55)
var _cam_look_target: Vector3 = Vector3(14.8, 2.55, -6.8)
var _cam_base_basis: Basis = Basis.IDENTITY
var _cam_sway_scale: float = 1.0
var _mouse_parallax_target: Vector2 = Vector2.ZERO
var _mouse_parallax_current: Vector2 = Vector2.ZERO
var _anim_time: float = 0.0
var _accent_pulse_lights: Array[Dictionary] = []

var _settings: Dictionary = DEFAULT_SETTINGS.duplicate(true)
var _settings_path_override: String = ""
var _syncing_settings_ui: bool = false
var _suppress_hover_sfx: bool = true
var _transitioning: bool = false
var _idle_cycle_enabled: bool = true
var _idle_cycle_interval: float = IDLE_CYCLE_SECONDS
var _idle_cycle_timer: float = 0.0
var _backdrop_cycling: bool = false
var _cycle_tween: Tween = null

# UI nodes
var _backdrop_cycle_fade_rect: ColorRect = null
var _intro_fade_rect: ColorRect = null
var _main_menu_root: Control = null
var _vignette_mat: ShaderMaterial = null
var _eyebrow_lbl: Label = null
var _continue_btn: Button = null
var _new_game_btn: Button = null
var _settings_btn: Button = null
var _quit_btn: Button = null
var _save_status_lbl: Label = null

var _settings_overlay: Control = null
var _master_slider: HSlider = null
var _music_slider: HSlider = null
var _sfx_slider: HSlider = null
var _master_pct_lbl: Label = null
var _music_pct_lbl: Label = null
var _sfx_pct_lbl: Label = null
var _fullscreen_btn: Button = null
var _vsync_btn: Button = null
var _settings_reset_btn: Button = null
var _settings_back_btn: Button = null

var _confirm_overlay: Control = null
var _confirm_cancel_btn: Button = null
var _confirm_start_btn: Button = null


func _ready() -> void:
	PixelArtFactory.ensure_initialized()
	_resolve_settings_path_override()

	# Clean any leftover gameplay/pause/interior/time-scale state
	if GameState != null:
		if GameState.has_method("prepare_return_to_main_menu"):
			GameState.call("prepare_return_to_main_menu")
		GameState.set_modal_open("main_menu", true)

	load_user_settings()
	_idle_cycle_enabled = _resolve_backdrop_override().is_empty()
	_idle_cycle_timer = 0.0
	_build_ui()
	_build_3d_backdrop()
	_refresh_save_state()
	_sync_settings_ui()

	# Set initial keyboard focus cleanly without triggering hover SFX
	_suppress_hover_sfx = true
	_focus_primary_menu_button()
	call_deferred("_enable_hover_sfx")

	# Smooth fade-in (either from ZoneManager transition or cold boot)
	var zm := get_node_or_null("/root/ZoneManager")
	var used_zm_fade := false
	if zm != null and zm.has_method("complete_scene_fade_in"):
		var fade_rect_v: Variant = zm.get("_fade_rect")
		if fade_rect_v is ColorRect and (fade_rect_v as ColorRect).color.a > 0.05:
			zm.call_deferred("complete_scene_fade_in", 0.38)
			used_zm_fade = true
	if not used_zm_fade and _intro_fade_rect != null and DisplayServer.get_name() != "headless":
		_intro_fade_rect.color.a = 1.0
		var tw := create_tween()
		tw.tween_property(_intro_fade_rect, "color:a", 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	elif _intro_fade_rect != null:
		_intro_fade_rect.color.a = 0.0


func _exit_tree() -> void:
	if _cycle_tween != null and _cycle_tween.is_valid():
		_cycle_tween.kill()
	_cycle_tween = null
	_backdrop_cycling = false
	_accent_pulse_lights.clear()
	_active_builder_node = null
	_district_builder = null
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("clear_menu_ambience_override"):
		am.call("clear_menu_ambience_override")


func _enable_hover_sfx() -> void:
	_suppress_hover_sfx = false


func _process(delta: float) -> void:
	_anim_time += delta
	if _camera != null:
		# Smoothly track subtle mouse parallax (normalized -1..+1 around viewport center)
		var vp := get_viewport()
		if vp != null and DisplayServer.get_name() != "headless":
			var vp_sz := vp.get_visible_rect().size
			if vp_sz.x > 1.0 and vp_sz.y > 1.0:
				var mpos := vp.get_mouse_position()
				if mpos.x >= 0.0 and mpos.y >= 0.0 and mpos.x <= vp_sz.x and mpos.y <= vp_sz.y:
					var nx := clampf((mpos.x / vp_sz.x) * 2.0 - 1.0, -1.0, 1.0)
					var ny := clampf((mpos.y / vp_sz.y) * 2.0 - 1.0, -1.0, 1.0)
					_mouse_parallax_target = Vector2(nx, ny)
		var par_blend := 1.0 - exp(-3.2 * delta)
		_mouse_parallax_current = _mouse_parallax_current.lerp(_mouse_parallax_target, par_blend)

		# Subtle multi-frequency cinematic breathing sway + damped mouse parallax
		var cam_right := _cam_base_basis.x
		var cam_up := Vector3.UP
		var cam_fwd := -_cam_base_basis.z
		var s_mul := _cam_sway_scale
		var sway_lat := (sin(_anim_time * 0.22) * 0.26 + sin(_anim_time * 0.41 + 1.1) * 0.07) * s_mul
		var sway_vert := (cos(_anim_time * 0.18 + 0.4) * 0.09 + sin(_anim_time * 0.35) * 0.03) * s_mul
		var sway_depth := (sin(_anim_time * 0.14 + 2.2) * 0.16) * s_mul

		var parallax_lat := _mouse_parallax_current.x * 0.28 * s_mul
		var parallax_vert := -_mouse_parallax_current.y * 0.14 * s_mul
		var cam_pos := (
			_cam_base_pos
			+ cam_right * (sway_lat + parallax_lat)
			+ cam_up * (sway_vert + parallax_vert)
			+ cam_fwd * sway_depth
		)
		var look_pos := (
			_cam_look_target
			+ cam_right * (sin(_anim_time * 0.16 + 0.7) * 0.22 * s_mul - _mouse_parallax_current.x * 0.26 * s_mul)
			+ cam_up * (cos(_anim_time * 0.15) * 0.08 * s_mul + _mouse_parallax_current.y * 0.14 * s_mul)
		)
		_camera.position = cam_pos
		_camera.look_at(look_pos, Vector3.UP)

	for item in _accent_pulse_lights:
		var light := item["light"] as Light3D
		if light == null or not is_instance_valid(light):
			continue
		var base_e: float = float(item["base"])
		var amp: float = float(item["amp"])
		var freq: float = float(item["freq"])
		var phase: float = float(item["phase"])
		light.light_energy = base_e + sin(_anim_time * freq + phase) * amp

	if _idle_cycle_enabled and not _transitioning and not _backdrop_cycling:
		if is_settings_open() or is_confirm_modal_open():
			_idle_cycle_timer = 0.0
		else:
			_idle_cycle_timer += delta
			if _idle_cycle_timer >= _idle_cycle_interval:
				cycle_to_next_backdrop_smooth()


func _input(event: InputEvent) -> void:
	if _transitioning:
		return
	if (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo) \
			or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) \
			or (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed):
		_idle_cycle_timer = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if _transitioning:
		return

	if event.is_action_pressed("ui_cancel"):
		if is_settings_open():
			close_settings()
			get_viewport().set_input_as_handled()
			return
		if is_confirm_modal_open():
			close_new_game_confirm()
			get_viewport().set_input_as_handled()
			return

	# Support W / S navigation alongside Arrow keys when no modal slider is capturing horizontal input
	if event.is_action_pressed("move_depth_in"):
		_move_focus_vertical(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_depth_out"):
		_move_focus_vertical(1)
		get_viewport().set_input_as_handled()


func _move_focus_vertical(step: int) -> void:
	var focus_list: Array[Control] = []
	if is_settings_open():
		focus_list = [_master_slider, _music_slider, _sfx_slider, _fullscreen_btn, _vsync_btn, _settings_reset_btn, _settings_back_btn]
	elif is_confirm_modal_open():
		focus_list = [_confirm_cancel_btn, _confirm_start_btn]
	else:
		if _continue_btn != null and _continue_btn.visible and not _continue_btn.disabled:
			focus_list.append(_continue_btn)
		focus_list.append(_new_game_btn)
		focus_list.append(_settings_btn)
		focus_list.append(_quit_btn)

	if focus_list.is_empty():
		return
	var vp := get_viewport()
	var current := vp.gui_get_focus_owner() if vp != null else null
	var idx := focus_list.find(current)
	if idx == -1:
		focus_list[0].grab_focus()
		return
	var next_idx := wrapi(idx + step, 0, focus_list.size())
	focus_list[next_idx].grab_focus()


# ==============================================================================
# SETTINGS PERSISTENCE (user://settings.cfg)
# ==============================================================================

func _resolve_settings_path_override() -> void:
	if not _settings_path_override.is_empty():
		return
	var env_path := OS.get_environment("SECTOR_ZERO_USER_SETTINGS_PATH").strip_edges()
	if not env_path.is_empty():
		_settings_path_override = env_path
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--settings-cfg="):
			var p := arg.substr("--settings-cfg=".length()).strip_edges()
			if not p.is_empty():
				_settings_path_override = p
				return


func get_active_settings_path() -> String:
	return _settings_path_override if not _settings_path_override.is_empty() else SETTINGS_CFG_PATH


func set_settings_path_override(path: String) -> void:
	_settings_path_override = path


func load_user_settings() -> bool:
	var cfg := ConfigFile.new()
	var path := get_active_settings_path()
	var err := cfg.load(path)
	if err == OK:
		_settings["master"] = clampf(float(cfg.get_value("audio", "master", DEFAULT_SETTINGS["master"])), 0.0, 1.0)
		_settings["music"] = clampf(float(cfg.get_value("audio", "music", DEFAULT_SETTINGS["music"])), 0.0, 1.0)
		_settings["sfx"] = clampf(float(cfg.get_value("audio", "sfx", DEFAULT_SETTINGS["sfx"])), 0.0, 1.0)
		_settings["fullscreen"] = bool(cfg.get_value("display", "fullscreen", DEFAULT_SETTINGS["fullscreen"]))
		_settings["vsync"] = bool(cfg.get_value("display", "vsync", DEFAULT_SETTINGS["vsync"]))
	else:
		_settings = DEFAULT_SETTINGS.duplicate(true)
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("get_bus_volume"):
			_settings["master"] = clampf(float(am.call("get_bus_volume", "Master")), 0.0, 1.0)
			_settings["music"] = clampf(float(am.call("get_bus_volume", "Music")), 0.0, 1.0)
			_settings["sfx"] = clampf(float(am.call("get_bus_volume", "SFX")), 0.0, 1.0)
		if DisplayServer.get_name() != "headless":
			var mode := DisplayServer.window_get_mode()
			_settings["fullscreen"] = (mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
			_settings["vsync"] = (DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED)

	_apply_audio_settings(false)
	_apply_display_settings()
	return err == OK


func save_user_settings() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", clampf(float(_settings.get("master", 0.88)), 0.0, 1.0))
	cfg.set_value("audio", "music", clampf(float(_settings.get("music", 0.78)), 0.0, 1.0))
	cfg.set_value("audio", "sfx", clampf(float(_settings.get("sfx", 0.85)), 0.0, 1.0))
	cfg.set_value("display", "fullscreen", bool(_settings.get("fullscreen", false)))
	cfg.set_value("display", "vsync", bool(_settings.get("vsync", true)))
	return cfg.save(get_active_settings_path()) == OK


func get_current_settings() -> Dictionary:
	return _settings.duplicate(true)


func _apply_audio_settings(persist_audio_mgr: bool) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am == null or not am.has_method("set_bus_volume"):
		return
	am.call("set_bus_volume", "Master", float(_settings["master"]), persist_audio_mgr)
	am.call("set_bus_volume", "Music", float(_settings["music"]), persist_audio_mgr)
	am.call("set_bus_volume", "SFX", float(_settings["sfx"]), persist_audio_mgr)


func _apply_display_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want_fs := bool(_settings.get("fullscreen", false))
	var current_mode := DisplayServer.window_get_mode()
	var is_fs := (current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN or current_mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	if want_fs != is_fs:
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if want_fs else DisplayServer.WINDOW_MODE_WINDOWED
		)
	var want_vsync := bool(_settings.get("vsync", true))
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if want_vsync else DisplayServer.VSYNC_DISABLED
	)


# ==============================================================================
# MENU ACTIONS & NAVIGATION FLOW
# ==============================================================================

func has_valid_save() -> bool:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("has_valid_save_file"):
		return bool(sm.call("has_valid_save_file"))
	return false


func _refresh_save_state() -> void:
	var save_exists := has_valid_save()
	if _continue_btn != null:
		_continue_btn.visible = save_exists
		_continue_btn.disabled = not save_exists
	if _save_status_lbl != null:
		if save_exists:
			_save_status_lbl.text = "SAVED PROFILE READY  //  RESUME SECTOR 04"
			_save_status_lbl.add_theme_color_override("font_color", COL_CYAN.lerp(COL_TEXT_SUB, 0.35))
		else:
			_save_status_lbl.text = "NO SAVE DETECTED  //  INITIALIZE NEW RUN"
			_save_status_lbl.add_theme_color_override("font_color", COL_TEXT_DIM)
	_wire_main_menu_focus_neighbors()


func _focus_primary_menu_button() -> void:
	if _continue_btn != null and _continue_btn.visible and not _continue_btn.disabled:
		_continue_btn.grab_focus()
	elif _new_game_btn != null:
		_new_game_btn.grab_focus()


func continue_game() -> void:
	if _transitioning or not has_valid_save():
		return
	_transitioning = true
	_cancel_backdrop_cycle(false)
	_play_confirm_sfx()
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("load_data"):
		sm.call("load_data")
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null:
		zm.set("pending_spawn_zone_id", "")
	if GameState != null:
		GameState.set_modal_open("main_menu", false)
	var target_scene := GAMEPLAY_SCENE_PATH
	if GameState != null and not GameState.opening_sequence_seen:
		target_scene = PROLOGUE_SCENE_PATH
	elif zm != null:
		var saved_scene := str(zm.get("current_zone_scene"))
		if not saved_scene.is_empty() and saved_scene != PROLOGUE_SCENE_PATH and saved_scene != "res://scenes/main_menu.tscn" and ResourceLoader.exists(saved_scene):
			target_scene = saved_scene
	_transition_to_gameplay(target_scene)


func request_new_game() -> void:
	if _transitioning:
		return
	_play_click_sfx()
	if has_valid_save():
		open_new_game_confirm()
	else:
		start_fresh_new_game()


func start_fresh_new_game() -> void:
	if _transitioning:
		return
	_transitioning = true
	_cancel_backdrop_cycle(false)
	if _confirm_overlay != null:
		_confirm_overlay.visible = false
	_play_confirm_sfx()
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("reset_campaign_save"):
		sm.call("reset_campaign_save")
	elif GameState != null:
		GameState.reset_state()
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null:
		zm.set("pending_spawn_zone_id", "")
	if GameState != null:
		GameState.set_modal_open("main_menu", false)
	var target_scene := PROLOGUE_SCENE_PATH if (GameState == null or not GameState.opening_sequence_seen) else GAMEPLAY_SCENE_PATH
	_transition_to_gameplay(target_scene)


func _transition_to_gameplay(scene_path: String = GAMEPLAY_SCENE_PATH) -> void:
	var resolved_path := scene_path if (not scene_path.is_empty() and ResourceLoader.exists(scene_path)) else GAMEPLAY_SCENE_PATH
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("clear_menu_ambience_override"):
		am.call("clear_menu_ambience_override")
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null and zm.has_method("transition_to_scene"):
		zm.call("transition_to_scene", resolved_path, 0.28)
		return
	if get_tree() != null:
		get_tree().change_scene_to_file(resolved_path)


func open_settings() -> void:
	if _transitioning or _settings_overlay == null:
		return
	_cancel_backdrop_cycle(true)
	_idle_cycle_timer = 0.0
	_play_click_sfx()
	_sync_settings_ui()
	_settings_overlay.visible = true
	if _confirm_overlay != null:
		_confirm_overlay.visible = false
	_suppress_hover_sfx = true
	if _master_slider != null:
		_master_slider.grab_focus()
	call_deferred("_enable_hover_sfx")


func close_settings() -> void:
	if _settings_overlay == null or not _settings_overlay.visible:
		return
	_play_click_sfx()
	save_user_settings()
	_settings_overlay.visible = false
	_suppress_hover_sfx = true
	if _settings_btn != null:
		_settings_btn.grab_focus()
	call_deferred("_enable_hover_sfx")


func is_settings_open() -> bool:
	return _settings_overlay != null and _settings_overlay.visible


func open_new_game_confirm() -> void:
	if _confirm_overlay == null:
		return
	_cancel_backdrop_cycle(true)
	_idle_cycle_timer = 0.0
	_confirm_overlay.visible = true
	if _settings_overlay != null:
		_settings_overlay.visible = false
	_suppress_hover_sfx = true
	if _confirm_cancel_btn != null:
		_confirm_cancel_btn.grab_focus()
	call_deferred("_enable_hover_sfx")


func close_new_game_confirm() -> void:
	if _confirm_overlay == null or not _confirm_overlay.visible:
		return
	_play_click_sfx()
	_confirm_overlay.visible = false
	_suppress_hover_sfx = true
	if _new_game_btn != null:
		_new_game_btn.grab_focus()
	call_deferred("_enable_hover_sfx")


func is_confirm_modal_open() -> bool:
	return _confirm_overlay != null and _confirm_overlay.visible


func quit_game() -> void:
	if _transitioning:
		return
	_transitioning = true
	_cancel_backdrop_cycle(false)
	_play_click_sfx()
	save_user_settings()
	if get_tree() != null:
		get_tree().quit()


# ==============================================================================
# LIVE 3D MULTI-ZONE / MULTI-VANTAGE BACKDROP POOL (6 AREAS × 5 SPOTS = 30 TOTAL)
# ==============================================================================

func get_backdrop_pool() -> Array[Dictionary]:
	return [
		# ----------------------------------------------------------------------
		# 1. DISTRICT 01 — NEON STREETS (5 distinct street/alley/rooftop/market/plaza spots; toned-down rain)
		# ----------------------------------------------------------------------
		{
			"id": "d01_neon_alley",
			"zone": "d01_streets",
			"location_tag": "// DISTRICT 01  ·  RAIN SECTOR",
			"tag_color": COL_AMBER,
			"ambience": "city_rain",
			"cam_pos": Vector3(24.9, 1.82, 5.55),
			"cam_look": Vector3(14.8, 2.55, -6.8),
			"fov": 45.0,
			"far": 220.0,
			"dof_dist": 34.0,
			"dof_trans": 28.0,
			"dof_amt": 0.052,
			"sway_scale": 1.0,
			"scrim_strength": 0.78,
			"rain_center_x": 19.2,
			"steam_specs": [
				{"name": "MenuSteam_FgCyan", "pos": Vector3(24.4, 0.10, -2.55), "tint": Color(0.50, 0.86, 0.92, 0.15), "mid": Color(0.36, 0.66, 0.78, 0.08), "amt": 18, "size": 1.15, "scale_end": 2.20},
				{"name": "MenuSteam_AlleyAmber", "pos": Vector3(20.8, 0.12, -3.50), "tint": Color(0.98, 0.78, 0.54, 0.18), "mid": Color(0.74, 0.66, 0.64, 0.09), "amt": 22, "size": 1.35, "scale_end": 2.50},
				{"name": "MenuSteam_ShopWarm", "pos": Vector3(15.6, 0.12, -1.85), "tint": Color(0.94, 0.70, 0.56, 0.16), "mid": Color(0.66, 0.64, 0.76, 0.08), "amt": 18, "size": 1.18, "scale_end": 2.25},
				{"name": "MenuSteam_RoadMist", "pos": Vector3(18.8, 0.06, -0.55), "tint": Color(0.58, 0.78, 0.90, 0.11), "mid": Color(0.42, 0.62, 0.78, 0.05), "amt": 14, "size": 1.38, "scale_end": 2.50},
			],
			"accent_lights": [
				{"name": "MenuCyanBladeFogLight", "pos": Vector3(24.6, 4.4, -1.65), "col": Color("#4adbd4"), "e": 2.0, "r": 13.5, "ve": 0.75, "amp": 0.15, "freq": 1.25, "ph": 0.0},
				{"name": "MenuAmberLampFogLight", "pos": Vector3(21.4, 4.8, -2.05), "col": Color("#ffaa4c"), "e": 2.4, "r": 16.0, "ve": 0.88, "amp": 0.16, "freq": 0.92, "ph": 1.4},
				{"name": "MenuCrimsonSignFogLight", "pos": Vector3(17.1, 4.6, -1.45), "col": Color("#e65864"), "e": 2.0, "r": 14.0, "ve": 0.70, "amp": 0.14, "freq": 1.55, "ph": 2.7},
				{"name": "MenuAlleyDepthGlow", "pos": Vector3(21.2, 3.4, -6.8), "col": Color("#ff9c46"), "e": 1.9, "r": 14.5, "ve": 0.85, "amp": 0.14, "freq": 0.85, "ph": 2.1},
				{"name": "MenuWetRoadCyanSheen", "pos": Vector3(18.8, 1.25, 1.15), "col": Color("#4ec8d4"), "e": 1.15, "r": 13.5, "ve": 0.32, "amp": 0.08, "freq": 0.75, "ph": 0.8},
			],
		},
		{
			"id": "d01_night_market",
			"zone": "d01_streets",
			"location_tag": "// DISTRICT 01  ·  NIGHT MARKET",
			"tag_color": COL_AMBER,
			"ambience": "city_rain",
			"cam_pos": Vector3(81.8, 1.88, 5.75),
			"cam_look": Vector3(94.6, 2.75, -5.6),
			"fov": 45.0,
			"far": 220.0,
			"dof_dist": 36.0,
			"dof_trans": 28.0,
			"dof_amt": 0.050,
			"sway_scale": 1.0,
			"scrim_strength": 0.78,
			"rain_center_x": 91.5,
			"steam_specs": [
				{"name": "MenuSteam_MarketCart", "pos": Vector3(86.2, 0.14, -3.9), "tint": Color(0.98, 0.76, 0.52, 0.18), "mid": Color(0.72, 0.62, 0.62, 0.08), "amt": 20, "size": 1.28, "scale_end": 2.40},
				{"name": "MenuSteam_ArcadeCurb", "pos": Vector3(92.4, 0.10, -2.0), "tint": Color(0.92, 0.58, 0.66, 0.16), "mid": Color(0.58, 0.56, 0.76, 0.08), "amt": 18, "size": 1.20, "scale_end": 2.30},
				{"name": "MenuSteam_MarketRoad", "pos": Vector3(90.5, 0.06, 0.45), "tint": Color(0.54, 0.80, 0.90, 0.11), "mid": Color(0.40, 0.62, 0.78, 0.05), "amt": 14, "size": 1.35, "scale_end": 2.45},
			],
			"accent_lights": [
				{"name": "MenuMarketLanternGlow", "pos": Vector3(86.4, 4.3, -3.6), "col": Color("#ffaa4c"), "e": 2.3, "r": 16.0, "ve": 0.85, "amp": 0.16, "freq": 0.95, "ph": 0.4},
				{"name": "MenuArcadeCoralGlow", "pos": Vector3(93.8, 4.1, -1.5), "col": Color("#ff6b7a"), "e": 2.2, "r": 15.0, "ve": 0.78, "amp": 0.18, "freq": 1.45, "ph": 1.9},
				{"name": "MenuMarketRoadCyan", "pos": Vector3(91.2, 1.25, 1.35), "col": Color("#4ecdc4"), "e": 1.25, "r": 13.5, "ve": 0.34, "amp": 0.09, "freq": 0.80, "ph": 2.6},
			],
		},
		{
			"id": "d01_metro_plaza",
			"zone": "d01_streets",
			"location_tag": "// DISTRICT 01  ·  METRO PLAZA",
			"tag_color": COL_CYAN,
			"ambience": "city_rain",
			"cam_pos": Vector3(199.8, 1.92, 6.60),
			"cam_look": Vector3(188.6, 2.78, -5.20),
			"fov": 44.0,
			"far": 220.0,
			"dof_dist": 36.0,
			"dof_trans": 28.0,
			"dof_amt": 0.050,
			"sway_scale": 1.0,
			"scrim_strength": 0.78,
			"rain_center_x": 192.0,
			"steam_specs": [
				{"name": "MenuSteam_PlazaGrate", "pos": Vector3(186.5, 0.12, -2.25), "tint": Color(0.50, 0.88, 0.92, 0.17), "mid": Color(0.38, 0.68, 0.80, 0.08), "amt": 20, "size": 1.25, "scale_end": 2.35},
				{"name": "MenuSteam_MetroCanopy", "pos": Vector3(191.5, 0.10, -1.65), "tint": Color(0.54, 0.90, 0.90, 0.15), "mid": Color(0.42, 0.70, 0.82, 0.07), "amt": 16, "size": 1.20, "scale_end": 2.25},
			],
			"accent_lights": [
				{"name": "MenuMetroCyanHero", "pos": Vector3(190.4, 4.2, -1.4), "col": Color("#4ecdc4"), "e": 2.4, "r": 16.5, "ve": 0.88, "amp": 0.18, "freq": 1.15, "ph": 0.6},
				{"name": "MenuPlazaAmberLamp", "pos": Vector3(183.0, 4.8, -1.8), "col": Color("#ffaa4c"), "e": 2.0, "r": 14.5, "ve": 0.76, "amp": 0.14, "freq": 0.88, "ph": 1.8},
				{"name": "MenuPlazaWetSheen", "pos": Vector3(187.0, 1.20, 1.35), "col": Color("#56d6dc"), "e": 1.20, "r": 14.0, "ve": 0.30, "amp": 0.08, "freq": 0.75, "ph": 2.9},
			],
		},
		{
			"id": "d01_rooftop_overlook",
			"zone": "d01_streets",
			"location_tag": "// DISTRICT 01  ·  ROOFTOP OVERLOOK",
			"tag_color": COL_CYAN,
			"ambience": "city_rain",
			"cam_pos": Vector3(7.5, 5.85, 6.80),
			"cam_look": Vector3(19.8, 2.75, -8.80),
			"fov": 43.0,
			"far": 240.0,
			"dof_dist": 42.0,
			"dof_trans": 32.0,
			"dof_amt": 0.046,
			"sway_scale": 0.85,
			"scrim_strength": 0.78,
			"rain_center_x": 14.5,
			"steam_specs": [
				{"name": "MenuSteam_RoofAlley", "pos": Vector3(11.4, 0.12, -2.35), "tint": Color(0.96, 0.76, 0.52, 0.17), "mid": Color(0.68, 0.62, 0.64, 0.08), "amt": 20, "size": 1.30, "scale_end": 2.40},
				{"name": "MenuSteam_RoofGap", "pos": Vector3(21.0, 0.12, -3.20), "tint": Color(0.50, 0.86, 0.92, 0.16), "mid": Color(0.36, 0.64, 0.78, 0.08), "amt": 20, "size": 1.35, "scale_end": 2.45},
			],
			"accent_lights": [
				{"name": "MenuRoofKaelAmber", "pos": Vector3(13.8, 4.8, -1.35), "col": Color("#ffaa4c"), "e": 2.3, "r": 16.5, "ve": 0.85, "amp": 0.15, "freq": 0.92, "ph": 0.4},
				{"name": "MenuRoofBladeCrimson", "pos": Vector3(18.0, 5.3, -1.65), "col": Color("#e85a68"), "e": 2.1, "r": 15.0, "ve": 0.76, "amp": 0.16, "freq": 1.40, "ph": 1.7},
				{"name": "MenuRoofCyanStreet", "pos": Vector3(24.2, 3.6, -1.40), "col": Color("#4ecdc4"), "e": 2.0, "r": 16.0, "ve": 0.78, "amp": 0.14, "freq": 1.08, "ph": 2.6},
			],
		},
		{
			"id": "d01_izakaya_alley",
			"zone": "d01_streets",
			"location_tag": "// DISTRICT 01  ·  IZAKAYA ALLEY",
			"tag_color": COL_CORAL,
			"ambience": "city_rain",
			"cam_pos": Vector3(114.2, 1.52, 3.65),
			"cam_look": Vector3(124.2, 2.45, -5.80),
			"fov": 46.0,
			"far": 220.0,
			"dof_dist": 30.0,
			"dof_trans": 24.0,
			"dof_amt": 0.052,
			"sway_scale": 0.78,
			"scrim_strength": 0.78,
			"rain_center_x": 122.0,
			"steam_specs": [
				{"name": "MenuSteam_IzakayaCurb", "pos": Vector3(118.4, 0.10, -2.15), "tint": Color(0.98, 0.62, 0.56, 0.18), "mid": Color(0.68, 0.48, 0.58, 0.08), "amt": 20, "size": 1.22, "scale_end": 2.30},
				{"name": "MenuSteam_YakitoriGrill", "pos": Vector3(123.6, 0.16, -4.10), "tint": Color(1.0, 0.78, 0.52, 0.20), "mid": Color(0.76, 0.60, 0.54, 0.09), "amt": 24, "size": 1.38, "scale_end": 2.55},
				{"name": "MenuSteam_GantryGrate", "pos": Vector3(127.6, 0.10, -2.10), "tint": Color(0.50, 0.86, 0.90, 0.16), "mid": Color(0.36, 0.64, 0.76, 0.07), "amt": 18, "size": 1.24, "scale_end": 2.30},
			],
			"accent_lights": [
				{"name": "MenuIzakayaBarGlow", "pos": Vector3(119.2, 4.2, -1.65), "col": Color("#ff625c"), "e": 2.3, "r": 14.5, "ve": 0.82, "amp": 0.16, "freq": 1.32, "ph": 0.5},
				{"name": "MenuYakitoriAmberGlow", "pos": Vector3(123.8, 3.8, -4.20), "col": Color("#ffaa48"), "e": 2.4, "r": 15.5, "ve": 0.90, "amp": 0.18, "freq": 0.96, "ph": 1.6},
				{"name": "MenuIzakayaWetCyan", "pos": Vector3(122.4, 1.15, 0.95), "col": Color("#4ecdc4"), "e": 1.20, "r": 13.0, "ve": 0.34, "amp": 0.08, "freq": 0.82, "ph": 2.4},
			],
		},
		# ----------------------------------------------------------------------
		# 2. DISTRICT 01 — UNDERGROUND SEWER / BUNKER (5 spots; NO outdoor rain)
		# ----------------------------------------------------------------------
		{
			"id": "d01_sewer_shaft",
			"zone": "d01_sewer",
			"location_tag": "// DISTRICT 01  ·  UNDERGROUND SEWER",
			"tag_color": COL_CYAN,
			"ambience": "underground_hum",
			"cam_pos": Vector3(38.4, -3.72, 1.28),
			"cam_look": Vector3(49.2, -3.45, -1.20),
			"fov": 48.0,
			"far": 140.0,
			"dof_dist": 26.0,
			"dof_trans": 20.0,
			"dof_amt": 0.045,
			"sway_scale": 0.42,
			"scrim_strength": 0.76,
			"steam_specs": [
				{"name": "MenuSewerMist_Shaft", "pos": Vector3(48.0, -5.38, -0.75), "tint": Color(0.46, 0.82, 0.88, 0.14), "mid": Color(0.28, 0.58, 0.66, 0.07), "amt": 16, "size": 1.25, "scale_end": 2.20},
				{"name": "MenuSewerMist_Pipe", "pos": Vector3(43.2, -5.38, -1.40), "tint": Color(0.76, 0.66, 0.52, 0.11), "mid": Color(0.36, 0.56, 0.62, 0.05), "amt": 12, "size": 1.05, "scale_end": 1.95},
			],
			"accent_lights": [
				{"name": "MenuSewerShaftRim", "pos": Vector3(48.0, -2.55, -0.55), "col": Color("#64d6e6"), "e": 2.4, "r": 14.0, "ve": 1.25, "amp": 0.16, "freq": 0.85, "ph": 0.5},
				{"name": "MenuSewerAmberBulkhead", "pos": Vector3(42.2, -3.0, -1.25), "col": Color("#d69856"), "e": 1.4, "r": 10.5, "ve": 0.62, "amp": 0.10, "freq": 1.35, "ph": 1.9},
			],
		},
		{
			"id": "d01_bunker_relay",
			"zone": "d01_sewer",
			"location_tag": "// DISTRICT 01  ·  SUBTERRANEAN BUNKER",
			"tag_color": COL_CYAN,
			"ambience": "underground_hum",
			"cam_pos": Vector3(86.4, -3.70, 1.28),
			"cam_look": Vector3(96.8, -3.45, -1.30),
			"fov": 48.0,
			"far": 140.0,
			"dof_dist": 26.0,
			"dof_trans": 20.0,
			"dof_amt": 0.045,
			"sway_scale": 0.42,
			"scrim_strength": 0.76,
			"steam_specs": [
				{"name": "MenuBunkerMist_Core", "pos": Vector3(96.0, -5.38, -0.85), "tint": Color(0.48, 0.84, 0.90, 0.14), "mid": Color(0.28, 0.58, 0.68, 0.07), "amt": 16, "size": 1.25, "scale_end": 2.20},
				{"name": "MenuBunkerMist_Pipe", "pos": Vector3(91.5, -5.38, -1.45), "tint": Color(0.72, 0.68, 0.56, 0.10), "mid": Color(0.34, 0.54, 0.64, 0.05), "amt": 12, "size": 1.05, "scale_end": 1.90},
			],
			"accent_lights": [
				{"name": "MenuBunkerShaftRim", "pos": Vector3(96.0, -2.55, -0.55), "col": Color("#66dce8"), "e": 2.4, "r": 14.5, "ve": 1.28, "amp": 0.18, "freq": 0.90, "ph": 1.1},
				{"name": "MenuBunkerWorkAmber", "pos": Vector3(92.0, -2.9, -0.80), "col": Color("#dca05a"), "e": 1.5, "r": 10.5, "ve": 0.58, "amp": 0.12, "freq": 1.20, "ph": 2.4},
			],
		},
		{
			"id": "d01_pipe_junction",
			"zone": "d01_sewer",
			"location_tag": "// DISTRICT 01  ·  PIPE JUNCTION",
			"tag_color": COL_AMBER,
			"ambience": "underground_hum",
			"cam_pos": Vector3(63.4, -2.28, 1.32),
			"cam_look": Vector3(74.8, -3.55, -1.55),
			"fov": 48.0,
			"far": 140.0,
			"dof_dist": 24.0,
			"dof_trans": 18.0,
			"dof_amt": 0.045,
			"sway_scale": 0.35,
			"scrim_strength": 0.76,
			"steam_specs": [
				{"name": "MenuSewerPipeVentA", "pos": Vector3(71.5, -5.36, -1.45), "tint": Color(0.84, 0.70, 0.52, 0.14), "mid": Color(0.42, 0.58, 0.64, 0.06), "amt": 16, "size": 1.15, "scale_end": 2.10},
				{"name": "MenuSewerPipeVentB", "pos": Vector3(76.2, -5.36, -0.95), "tint": Color(0.46, 0.82, 0.88, 0.13), "mid": Color(0.28, 0.56, 0.66, 0.06), "amt": 14, "size": 1.12, "scale_end": 2.00},
			],
			"accent_lights": [
				{"name": "MenuPipeJunctionAmber", "pos": Vector3(68.2, -2.45, -1.15), "col": Color("#e09d52"), "e": 1.9, "r": 12.0, "ve": 0.86, "amp": 0.14, "freq": 1.15, "ph": 0.4},
				{"name": "MenuPipeScreenCyan", "pos": Vector3(73.0, -3.55, -1.15), "col": Color("#54d8e4"), "e": 2.1, "r": 12.5, "ve": 0.96, "amp": 0.16, "freq": 1.48, "ph": 1.7},
			],
		},
		{
			"id": "d01_vent_shaft",
			"zone": "d01_sewer",
			"location_tag": "// DISTRICT 01  ·  VENTILATION SHAFT",
			"tag_color": COL_CYAN_BRIGHT,
			"ambience": "underground_hum",
			"cam_pos": Vector3(117.4, -4.62, 1.48),
			"cam_look": Vector3(127.8, -2.55, -1.05),
			"fov": 50.0,
			"far": 140.0,
			"dof_dist": 24.0,
			"dof_trans": 18.0,
			"dof_amt": 0.044,
			"sway_scale": 0.35,
			"scrim_strength": 0.76,
			"steam_specs": [
				{"name": "MenuVentShaftMistA", "pos": Vector3(126.0, -5.38, -0.75), "tint": Color(0.50, 0.86, 0.94, 0.16), "mid": Color(0.30, 0.60, 0.72, 0.07), "amt": 18, "size": 1.30, "scale_end": 2.30},
				{"name": "MenuVentShaftMistB", "pos": Vector3(122.2, -5.38, -1.35), "tint": Color(0.74, 0.66, 0.54, 0.11), "mid": Color(0.36, 0.56, 0.64, 0.05), "amt": 12, "size": 1.08, "scale_end": 1.95},
			],
			"accent_lights": [
				{"name": "MenuVentShaftOverhead", "pos": Vector3(126.0, -2.20, -0.55), "col": Color("#70e0f0"), "e": 2.6, "r": 15.0, "ve": 1.40, "amp": 0.18, "freq": 0.82, "ph": 0.9},
				{"name": "MenuVentShaftAmberRim", "pos": Vector3(121.4, -3.15, -1.20), "col": Color("#d89852"), "e": 1.4, "r": 10.5, "ve": 0.56, "amp": 0.10, "freq": 1.28, "ph": 2.1},
			],
		},
		{
			"id": "d01_flooded_culvert",
			"zone": "d01_sewer",
			"location_tag": "// DISTRICT 01  ·  FLOODED CULVERT",
			"tag_color": COL_CYAN,
			"ambience": "underground_hum",
			"cam_pos": Vector3(29.2, -5.06, 0.38),
			"cam_look": Vector3(47.2, -3.72, -0.82),
			"fov": 46.0,
			"far": 140.0,
			"dof_dist": 28.0,
			"dof_trans": 22.0,
			"dof_amt": 0.044,
			"sway_scale": 0.24,
			"scrim_strength": 0.76,
			"steam_specs": [
				{"name": "MenuCulvertWaterMistA", "pos": Vector3(38.0, -5.42, -0.65), "tint": Color(0.46, 0.80, 0.88, 0.13), "mid": Color(0.26, 0.54, 0.64, 0.06), "amt": 14, "size": 1.28, "scale_end": 2.25},
				{"name": "MenuCulvertWaterMistB", "pos": Vector3(47.5, -5.40, -0.60), "tint": Color(0.52, 0.86, 0.92, 0.15), "mid": Color(0.30, 0.58, 0.68, 0.07), "amt": 16, "size": 1.32, "scale_end": 2.30},
			],
			"accent_lights": [
				{"name": "MenuCulvertShaftGlow", "pos": Vector3(48.0, -2.50, -0.55), "col": Color("#68dce8"), "e": 2.5, "r": 15.0, "ve": 1.32, "amp": 0.18, "freq": 0.86, "ph": 0.3},
				{"name": "MenuCulvertWaterSheen", "pos": Vector3(37.5, -4.45, -0.45), "col": Color("#dc9c54"), "e": 1.35, "r": 11.5, "ve": 0.45, "amp": 0.10, "freq": 1.12, "ph": 1.8},
			],
		},
		# ----------------------------------------------------------------------
		# 3. LAST HARVEST FRINGE — OUTSKIRTS FARM (5 golden-sunset spots; NO rain)
		# ----------------------------------------------------------------------
		{
			"id": "outskirts_homestead",
			"zone": "outskirts",
			"location_tag": "// OUTSKIRTS  ·  LAST HARVEST",
			"tag_color": COL_AMBER,
			"ambience": "eden_nature",
			"cam_pos": Vector3(-98.2, 2.35, 7.65),
			"cam_look": Vector3(-86.2, 2.85, -6.2),
			"fov": 44.0,
			"far": 280.0,
			"dof_dist": 48.0,
			"dof_trans": 36.0,
			"dof_amt": 0.042,
			"sway_scale": 0.90,
			"scrim_strength": 0.84,
		},
		{
			"id": "outskirts_harvest_ridge",
			"zone": "outskirts",
			"location_tag": "// OUTSKIRTS  ·  GOLDEN FRINGE",
			"tag_color": COL_AMBER,
			"ambience": "eden_nature",
			"cam_pos": Vector3(-83.5, 2.65, 6.65),
			"cam_look": Vector3(-68.5, 2.45, -8.5),
			"fov": 45.0,
			"far": 300.0,
			"dof_dist": 52.0,
			"dof_trans": 40.0,
			"dof_amt": 0.040,
			"sway_scale": 0.90,
			"scrim_strength": 0.84,
		},
		{
			"id": "outskirts_wheat_skyline",
			"zone": "outskirts",
			"location_tag": "// OUTSKIRTS  ·  WHEAT HORIZON",
			"tag_color": COL_AMBER,
			"ambience": "eden_nature",
			"cam_pos": Vector3(-65.5, 1.15, 2.40),
			"cam_look": Vector3(-40.0, 4.90, -24.5),
			"fov": 40.0,
			"far": 360.0,
			"dof_dist": 58.0,
			"dof_trans": 44.0,
			"dof_amt": 0.038,
			"sway_scale": 0.62,
			"scrim_strength": 0.84,
		},
		{
			"id": "outskirts_windmill_sunset",
			"zone": "outskirts",
			"location_tag": "// OUTSKIRTS  ·  WINDMILL RIDGE",
			"tag_color": COL_AMBER,
			"ambience": "eden_nature",
			"cam_pos": Vector3(-86.0, 1.52, 4.85),
			"cam_look": Vector3(-78.5, 4.45, -7.80),
			"fov": 44.0,
			"far": 320.0,
			"dof_dist": 46.0,
			"dof_trans": 36.0,
			"dof_amt": 0.040,
			"sway_scale": 0.78,
			"scrim_strength": 0.84,
		},
		{
			"id": "outskirts_perimeter_gate",
			"zone": "outskirts",
			"location_tag": "// OUTSKIRTS  ·  PERIMETER GATE",
			"tag_color": COL_AMBER,
			"ambience": "eden_nature",
			"cam_pos": Vector3(-31.2, 2.30, 6.85),
			"cam_look": Vector3(-44.5, 3.10, -7.80),
			"fov": 44.0,
			"far": 340.0,
			"dof_dist": 50.0,
			"dof_trans": 38.0,
			"dof_amt": 0.040,
			"sway_scale": 0.86,
			"scrim_strength": 0.84,
		},
		# ----------------------------------------------------------------------
		# 4. DISTRICT 07 — HARBOR (5 coastal sunrise spots; NO rain)
		# ----------------------------------------------------------------------
		{
			"id": "d07_gantry_berth",
			"zone": "d07_harbor",
			"location_tag": "// DISTRICT 07  ·  HARBOR BERTH",
			"tag_color": COL_CYAN_BRIGHT,
			"ambience": "underground_hum",
			"cam_pos": Vector3(20.5, 3.10, 3.05),
			"cam_look": Vector3(44.5, 5.80, -21.0),
			"fov": 45.0,
			"far": 1150.0,
			"dof_dist": 95.0,
			"dof_trans": 65.0,
			"dof_amt": 0.032,
			"sway_scale": 0.95,
			"scrim_strength": 0.86,
		},
		{
			"id": "d07_pier_corridor",
			"zone": "d07_harbor",
			"location_tag": "// DISTRICT 07  ·  CONTAINER PIER",
			"tag_color": COL_AMBER,
			"ambience": "underground_hum",
			"cam_pos": Vector3(58.8, 2.65, 2.65),
			"cam_look": Vector3(79.0, 4.95, -19.5),
			"fov": 44.0,
			"far": 1150.0,
			"dof_dist": 85.0,
			"dof_trans": 58.0,
			"dof_amt": 0.034,
			"sway_scale": 0.85,
			"scrim_strength": 0.86,
		},
		{
			"id": "d07_bay_bridge",
			"zone": "d07_harbor",
			"location_tag": "// DISTRICT 07  ·  SUNRISE BAY",
			"tag_color": COL_CYAN_BRIGHT,
			"ambience": "underground_hum",
			"cam_pos": Vector3(95.5, 4.65, 8.4),
			"cam_look": Vector3(114.5, 6.2, -52.0),
			"fov": 46.0,
			"far": 1150.0,
			"dof_dist": 120.0,
			"dof_trans": 80.0,
			"dof_amt": 0.028,
			"sway_scale": 0.95,
			"scrim_strength": 0.86,
		},
		{
			"id": "d07_crane_catwalk",
			"zone": "d07_harbor",
			"location_tag": "// DISTRICT 07  ·  CRANE CATWALK",
			"tag_color": COL_AMBER,
			"ambience": "underground_hum",
			"cam_pos": Vector3(74.2, 19.95, 5.50),
			"cam_look": Vector3(114.0, 8.20, -40.0),
			"fov": 48.0,
			"far": 1150.0,
			"dof_dist": 135.0,
			"dof_trans": 90.0,
			"dof_amt": 0.026,
			"sway_scale": 0.72,
			"scrim_strength": 0.86,
		},
		{
			"id": "d07_container_canyon",
			"zone": "d07_harbor",
			"location_tag": "// DISTRICT 07  ·  CONTAINER CANYON",
			"tag_color": COL_AMBER,
			"ambience": "underground_hum",
			"cam_pos": Vector3(116.5, 2.45, 2.55),
			"cam_look": Vector3(135.5, 5.20, -17.5),
			"fov": 44.0,
			"far": 1150.0,
			"dof_dist": 78.0,
			"dof_trans": 54.0,
			"dof_amt": 0.034,
			"sway_scale": 0.78,
			"scrim_strength": 0.86,
		},
		# ----------------------------------------------------------------------
		# 5. CLOUDHAVEN — SANCTUARY / CANAL (5 twilight sky-city spots; NO rain)
		# ----------------------------------------------------------------------
		{
			"id": "cloudhaven_canal",
			"zone": "cloudhaven",
			"location_tag": "// CLOUDHAVEN  ·  LANTERN CANAL",
			"tag_color": COL_AMBER,
			"ambience": "eden_nature",
			"cam_pos": Vector3(13.8, 2.35, 3.15),
			"cam_look": Vector3(26.5, 3.25, -9.80),
			"fov": 44.0,
			"far": 320.0,
			"dof_dist": 52.0,
			"dof_trans": 38.0,
			"dof_amt": 0.042,
			"sway_scale": 0.90,
			"scrim_strength": 0.80,
		},
		{
			"id": "cloudhaven_market",
			"zone": "cloudhaven",
			"location_tag": "// CLOUDHAVEN  ·  CLOUD MARKET",
			"tag_color": COL_AMBER,
			"ambience": "eden_nature",
			"cam_pos": Vector3(62.0, 2.55, 2.90),
			"cam_look": Vector3(77.5, 4.35, -13.5),
			"fov": 44.0,
			"far": 320.0,
			"dof_dist": 54.0,
			"dof_trans": 40.0,
			"dof_amt": 0.042,
			"sway_scale": 0.90,
			"scrim_strength": 0.80,
		},
		{
			"id": "cloudhaven_pagoda",
			"zone": "cloudhaven",
			"location_tag": "// CLOUDHAVEN  ·  SANCTUARY SUMMIT",
			"tag_color": COL_AMBER,
			"ambience": "eden_nature",
			"cam_pos": Vector3(331.5, 8.65, 3.25),
			"cam_look": Vector3(347.5, 11.6, -16.5),
			"fov": 44.0,
			"far": 340.0,
			"dof_dist": 65.0,
			"dof_trans": 48.0,
			"dof_amt": 0.038,
			"sway_scale": 0.90,
			"scrim_strength": 0.80,
		},
		{
			"id": "cloudhaven_waterfall_cliff",
			"zone": "cloudhaven",
			"location_tag": "// CLOUDHAVEN  ·  WATERFALL CLIFF",
			"tag_color": COL_CYAN_BRIGHT,
			"ambience": "eden_nature",
			"cam_pos": Vector3(28.2, 1.85, 4.35),
			"cam_look": Vector3(21.5, 4.95, -16.8),
			"fov": 48.0,
			"far": 340.0,
			"dof_dist": 56.0,
			"dof_trans": 40.0,
			"dof_amt": 0.040,
			"sway_scale": 0.78,
			"scrim_strength": 0.86,
		},
		{
			"id": "cloudhaven_citadel_rooftops",
			"zone": "cloudhaven",
			"location_tag": "// CLOUDHAVEN  ·  CITADEL ROOFTOPS",
			"tag_color": COL_AMBER,
			"ambience": "eden_nature",
			"cam_pos": Vector3(219.5, 9.60, 3.10),
			"cam_look": Vector3(246.0, 7.60, -24.5),
			"fov": 44.0,
			"far": 360.0,
			"dof_dist": 72.0,
			"dof_trans": 52.0,
			"dof_amt": 0.036,
			"sway_scale": 0.85,
			"scrim_strength": 0.80,
		},
		# ----------------------------------------------------------------------
		# 6. SYNDICATE SPIRE (5 dramatic vertical sci-fi/cyberpunk spots; NO rain)
		# ----------------------------------------------------------------------
		{
			"id": "spire_atrium_skyline",
			"zone": "syndicate_spire",
			"location_tag": "// SYNDICATE SPIRE  ·  UPPER DECK",
			"tag_color": COL_CYAN_BRIGHT,
			"ambience": "spire_facility",
			"cam_pos": Vector3(13.5, 2.35, 2.65),
			"cam_look": Vector3(26.5, 3.35, -11.0),
			"fov": 45.0,
			"far": 260.0,
			"dof_dist": 46.0,
			"dof_trans": 34.0,
			"dof_amt": 0.042,
			"sway_scale": 0.55,
			"scrim_strength": 0.78,
			"spire_core_mode": false,
		},
		{
			"id": "spire_reactor_core",
			"zone": "syndicate_spire",
			"location_tag": "// SYNDICATE SPIRE  ·  REACTOR CORE",
			"tag_color": COL_CORAL,
			"ambience": "spire_facility",
			"cam_pos": Vector3(336.5, 2.25, 3.25),
			"cam_look": Vector3(348.5, 4.35, -9.8),
			"fov": 48.0,
			"far": 220.0,
			"dof_dist": 40.0,
			"dof_trans": 30.0,
			"dof_amt": 0.042,
			"sway_scale": 0.55,
			"scrim_strength": 0.78,
			"spire_core_mode": true,
		},
		{
			"id": "spire_data_chasm",
			"zone": "syndicate_spire",
			"location_tag": "// SYNDICATE SPIRE  ·  DATA CHASM",
			"tag_color": COL_CYAN_BRIGHT,
			"ambience": "spire_facility",
			"cam_pos": Vector3(174.5, 1.15, 0.95),
			"cam_look": Vector3(192.0, 4.10, -18.5),
			"fov": 52.0,
			"far": 260.0,
			"dof_dist": 44.0,
			"dof_trans": 32.0,
			"dof_amt": 0.040,
			"sway_scale": 0.48,
			"scrim_strength": 0.78,
			"spire_core_mode": false,
		},
		{
			"id": "spire_skyline_corridor",
			"zone": "syndicate_spire",
			"location_tag": "// SYNDICATE SPIRE  ·  SKYLINE CORRIDOR",
			"tag_color": COL_CYAN,
			"ambience": "spire_facility",
			"cam_pos": Vector3(45.5, 4.15, 2.35),
			"cam_look": Vector3(29.0, 3.25, -15.5),
			"fov": 45.0,
			"far": 280.0,
			"dof_dist": 52.0,
			"dof_trans": 38.0,
			"dof_amt": 0.040,
			"sway_scale": 0.50,
			"scrim_strength": 0.78,
			"spire_core_mode": false,
		},
		{
			"id": "spire_biolab_overlook",
			"zone": "syndicate_spire",
			"location_tag": "// SYNDICATE SPIRE  ·  LAZARUS BIO-LAB",
			"tag_color": COL_CYAN_BRIGHT,
			"ambience": "spire_facility",
			"cam_pos": Vector3(92.0, 4.75, 2.15),
			"cam_look": Vector3(106.5, 2.55, -11.5),
			"fov": 45.0,
			"far": 220.0,
			"dof_dist": 38.0,
			"dof_trans": 28.0,
			"dof_amt": 0.042,
			"sway_scale": 0.45,
			"scrim_strength": 0.78,
			"spire_core_mode": false,
		},
	]


func set_idle_cycle_enabled(enabled: bool) -> void:
	_idle_cycle_enabled = enabled
	if not enabled:
		_cancel_backdrop_cycle(true)
	_idle_cycle_timer = 0.0


func is_idle_cycle_enabled() -> bool:
	return _idle_cycle_enabled


func set_idle_cycle_interval(seconds: float) -> void:
	_idle_cycle_interval = maxf(1.0, seconds)


func is_backdrop_cycling() -> bool:
	return _backdrop_cycling


func _cancel_backdrop_cycle(restore_alpha: bool) -> void:
	if _cycle_tween != null and _cycle_tween.is_valid():
		_cycle_tween.kill()
	_cycle_tween = null
	_backdrop_cycling = false
	if restore_alpha:
		if _backdrop_cycle_fade_rect != null:
			_backdrop_cycle_fade_rect.color.a = 0.0
		if _eyebrow_lbl != null:
			_eyebrow_lbl.modulate.a = 1.0


func cycle_to_next_backdrop_smooth(forced_spot_id: String = "") -> void:
	if _transitioning or _backdrop_cycling or is_settings_open() or is_confirm_modal_open():
		return

	var next_spot: Dictionary = {}
	if not forced_spot_id.is_empty():
		for sp in get_backdrop_pool():
			if str(sp["id"]) == forced_spot_id:
				next_spot = sp
				break
	if next_spot.is_empty():
		next_spot = _pick_random_backdrop_spot(true)
	if next_spot.is_empty():
		return

	_idle_cycle_timer = 0.0
	if DisplayServer.get_name() == "headless" or _backdrop_cycle_fade_rect == null:
		_apply_backdrop_spot(next_spot)
		return

	_backdrop_cycling = true
	if _cycle_tween != null and _cycle_tween.is_valid():
		_cycle_tween.kill()
	_cycle_tween = create_tween()
	_cycle_tween.set_parallel(true)
	_cycle_tween.tween_property(_backdrop_cycle_fade_rect, "color:a", 1.0, IDLE_CYCLE_FADE_OUT_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if _eyebrow_lbl != null:
		_cycle_tween.tween_property(_eyebrow_lbl, "modulate:a", 0.0, IDLE_CYCLE_FADE_OUT_SEC * 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_cycle_tween.chain().tween_callback(func() -> void:
		if _transitioning or is_settings_open() or is_confirm_modal_open():
			_cancel_backdrop_cycle(true)
			return
		_apply_backdrop_spot(next_spot)
	)
	_cycle_tween.chain().tween_interval(0.08)
	_cycle_tween.chain().set_parallel(true)
	_cycle_tween.tween_property(_backdrop_cycle_fade_rect, "color:a", 0.0, IDLE_CYCLE_FADE_IN_SEC).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _eyebrow_lbl != null:
		_cycle_tween.tween_property(_eyebrow_lbl, "modulate:a", 1.0, IDLE_CYCLE_FADE_IN_SEC * 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_cycle_tween.chain().tween_callback(func() -> void:
		_backdrop_cycling = false
		_cycle_tween = null
		_idle_cycle_timer = 0.0
	)


func get_active_backdrop_spot() -> Dictionary:
	return _active_backdrop_spot.duplicate(true)


func select_backdrop_by_id(spot_id: String) -> bool:
	var pool := get_backdrop_pool()
	for sp in pool:
		if str(sp["id"]) == spot_id:
			_apply_backdrop_spot(sp)
			return true
	return false


func _resolve_backdrop_override() -> String:
	var env_spot := OS.get_environment("SECTOR_ZERO_MENU_BACKDROP").strip_edges()
	if not env_spot.is_empty():
		return env_spot
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--menu-backdrop="):
			var v := arg.substr("--menu-backdrop=".length()).strip_edges()
			if not v.is_empty():
				return v
	return ""


func _pick_random_backdrop_spot(ignore_override: bool = false) -> Dictionary:
	var pool := get_backdrop_pool()
	if not ignore_override:
		var override_id := _resolve_backdrop_override()
		if not override_id.is_empty():
			for sp in pool:
				if str(sp["id"]) == override_id or str(sp["zone"]) == override_id:
					return sp

	var rng := RandomNumberGenerator.new()
	rng.randomize()

	# Uniformly pick 1 of the 6 major zones first (so all 6 areas have equal odds),
	# preferring a fresh zone when available, and NEVER repeating the exact same spot back-to-back.
	var zone_candidates: Array[String] = []
	for z in ZONE_IDS:
		if z != _last_backdrop_zone_id:
			zone_candidates.append(z)
	if zone_candidates.is_empty():
		zone_candidates = ZONE_IDS.duplicate()
	var chosen_zone: String = zone_candidates[rng.randi_range(0, zone_candidates.size() - 1)]

	var spot_candidates: Array[Dictionary] = []
	for sp in pool:
		if str(sp["zone"]) == chosen_zone and str(sp["id"]) != _last_backdrop_spot_id:
			spot_candidates.append(sp)
	if spot_candidates.is_empty():
		for sp in pool:
			if str(sp["id"]) != _last_backdrop_spot_id:
				spot_candidates.append(sp)
	if spot_candidates.is_empty():
		return pool[0]
	return spot_candidates[rng.randi_range(0, spot_candidates.size() - 1)]


func _build_3d_backdrop() -> void:
	var spot := _pick_random_backdrop_spot()
	_apply_backdrop_spot(spot)


func _apply_backdrop_spot(spot: Dictionary) -> void:
	if _backdrop_root == null:
		return
	for child in _backdrop_root.get_children():
		_backdrop_root.remove_child(child)
		child.queue_free()
	_accent_pulse_lights.clear()
	_district_builder = null
	_active_builder_node = null

	_active_backdrop_spot = spot.duplicate(true)
	_last_backdrop_spot_id = str(spot.get("id", ""))
	_last_backdrop_zone_id = str(spot.get("zone", ""))

	var zone_id := str(spot.get("zone", "d01_streets"))

	# 1. Configure Forward+ WorldEnvironment, Sky & DirectionalLight3D for the active zone
	_configure_environment_for_spot(spot)

	# 2. Configure MenuCamera framing, FOV, far clip & subtle cinematic far DOF
	_cam_base_pos = spot.get("cam_pos", Vector3(24.9, 1.82, 5.55)) as Vector3
	_cam_look_target = spot.get("cam_look", Vector3(14.8, 2.55, -6.8)) as Vector3
	_cam_sway_scale = float(spot.get("sway_scale", 1.0))
	_mouse_parallax_target = Vector2.ZERO
	_mouse_parallax_current = Vector2.ZERO
	if _camera != null:
		_camera.fov = float(spot.get("fov", 45.0))
		_camera.near = 0.1
		_camera.far = float(spot.get("far", 220.0))
		_camera.position = _cam_base_pos
		_camera.look_at(_cam_look_target, Vector3.UP)
		_cam_base_basis = _camera.basis
		_camera.current = true
		var attrs := CameraAttributesPractical.new()
		attrs.dof_blur_far_enabled = true
		attrs.dof_blur_far_distance = float(spot.get("dof_dist", 34.0))
		attrs.dof_blur_far_transition = float(spot.get("dof_trans", 28.0))
		attrs.dof_blur_near_enabled = false
		attrs.dof_blur_amount = float(spot.get("dof_amt", 0.05))
		_camera.attributes = attrs

	# 3. Instance the REAL live zone builder in pure showcase mode (zero enemies/HUD/prompts)
	match zone_id:
		"d01_streets":
			_district_builder = DISTRICT_BUILDER_SCRIPT.new() as DistrictBuilder
			_district_builder.name = "District01LiveBackdrop"
			_backdrop_root.add_child(_district_builder)
			_district_builder.build_main_menu_backdrop("d01_streets")
			_active_builder_node = _district_builder
			_apply_skyline_haze(Color("#16283c"), 0.20)
			_spawn_spot_accent_lights(spot)
			_build_lit_alley_steam_vfx(_backdrop_root, spot.get("steam_specs", []))
			_build_menu_rain_vfx(_backdrop_root, float(spot.get("rain_center_x", 19.2)))
		"d01_sewer":
			_district_builder = DISTRICT_BUILDER_SCRIPT.new() as DistrictBuilder
			_district_builder.name = "District01SewerLiveBackdrop"
			_backdrop_root.add_child(_district_builder)
			_district_builder.build_main_menu_backdrop("d01_sewer")
			_active_builder_node = _district_builder
			_spawn_spot_accent_lights(spot)
			_build_lit_alley_steam_vfx(_backdrop_root, spot.get("steam_specs", []))
		"outskirts":
			_district_builder = DISTRICT_BUILDER_SCRIPT.new() as DistrictBuilder
			_district_builder.name = "OutskirtsLiveBackdrop"
			_backdrop_root.add_child(_district_builder)
			_district_builder.build_main_menu_backdrop("outskirts")
			_active_builder_node = _district_builder
			_apply_skyline_haze(Color("#5c4150"), 0.06)
		"d07_harbor":
			var d07 := DISTRICT_07_BUILDER_SCRIPT.new() as District07Builder
			d07.name = "District07HarborLiveBackdrop"
			_backdrop_root.add_child(d07)
			d07.build_main_menu_backdrop()
			_active_builder_node = d07
		"cloudhaven":
			var eden := EDEN_SANCTUARY_BUILDER_SCRIPT.new() as EdenSanctuaryBuilder
			eden.name = "CloudhavenLiveBackdrop"
			_backdrop_root.add_child(eden)
			eden.build_main_menu_backdrop()
			_active_builder_node = eden
		"syndicate_spire":
			var spire := SYNDICATE_SPIRE_BUILDER_SCRIPT.new() as SyndicateSpireBuilder
			spire.name = "SyndicateSpireLiveBackdrop"
			_backdrop_root.add_child(spire)
			spire.build_main_menu_backdrop()
			_active_builder_node = spire

	# 4. Update dynamic top-left location tag, left-scrim contrast, and ambient audio
	_sync_backdrop_ui(spot)
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("set_menu_ambience_override"):
		am.call("set_menu_ambience_override", str(spot.get("ambience", "city_rain")))


func _sync_backdrop_ui(spot: Dictionary) -> void:
	if _eyebrow_lbl != null:
		_eyebrow_lbl.text = str(spot.get("location_tag", "// DISTRICT 01  ·  RAIN SECTOR"))
		var tag_col: Color = spot.get("tag_color", COL_AMBER) as Color
		_eyebrow_lbl.add_theme_color_override("font_color", tag_col)
	if _vignette_mat != null:
		_vignette_mat.set_shader_parameter("left_scrim_strength", float(spot.get("scrim_strength", 0.78)))


func _apply_skyline_haze(haze_col: Color, win_energy: float) -> void:
	var skyline_mats := PixelArtFactory.get_skyline_variants()
	for i in range(skyline_mats.size()):
		var sm := skyline_mats[i] as ShaderMaterial
		if sm != null:
			sm.set_shader_parameter("haze_color", haze_col)
			var base_scale := 0.55 if i >= 4 else 1.0
			sm.set_shader_parameter("window_emission_energy", win_energy * base_scale)
	for m in PixelArtFactory.get_midground_materials():
		var mm := m as ShaderMaterial
		if mm != null:
			mm.set_shader_parameter("haze_color", haze_col)


func _spawn_spot_accent_lights(spot: Dictionary) -> void:
	var lights_arr: Array = spot.get("accent_lights", [])
	for item in lights_arr:
		var d := item as Dictionary
		_add_volumetric_accent_light(
			_backdrop_root,
			str(d["name"]),
			d["pos"] as Vector3,
			d["col"] as Color,
			float(d["e"]),
			float(d["r"]),
			float(d["ve"]),
			float(d["amp"]),
			float(d["freq"]),
			float(d["ph"])
		)


func _configure_environment_for_spot(spot: Dictionary) -> void:
	if _world_env == null or _dir_light == null:
		return
	var zone_id := str(spot.get("zone", "d01_streets"))
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ssr_enabled = true
	env.ssr_max_steps = 64
	env.ssr_fade_in = 0.06
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.22
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.ssil_enabled = true
	env.ssil_radius = 4.5
	env.ssil_intensity = 0.65
	env.glow_enabled = true
	env.adjustment_enabled = true

	# Reset directional light defaults
	_dir_light.shadow_enabled = true
	_dir_light.shadow_bias = 0.04
	_dir_light.shadow_normal_bias = 1.0
	_dir_light.shadow_opacity = 0.90
	_dir_light.shadow_blur = 1.0
	_dir_light.directional_shadow_max_distance = 110.0
	_dir_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY

	match zone_id:
		"d01_streets":
			var sky_mat := ShaderMaterial.new()
			sky_mat.shader = NOIR_SKY_SHADER
			sky_mat.set_shader_parameter("horizon_color", Color("#1b344d"))
			sky_mat.set_shader_parameter("mid_color", Color("#102236"))
			sky_mat.set_shader_parameter("zenith_color", Color("#081322"))
			sky_mat.set_shader_parameter("smog_tint", Color("#22415f"))
			sky_mat.set_shader_parameter("searchlight_color", Color("#5ca6cf"))
			sky_mat.set_shader_parameter("searchlight_strength", 0.10)
			sky_mat.set_shader_parameter("sun_glow_strength", 0.0)
			sky_mat.set_shader_parameter("sky_energy_multiplier", 0.94)
			var sky := Sky.new()
			sky.sky_material = sky_mat
			env.sky = sky
			env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			env.ambient_light_color = Color("#1d324a")
			env.ambient_light_sky_contribution = 0.45
			env.ambient_light_energy = 0.54
			env.tonemap_exposure = 1.08
			env.glow_intensity = 0.26
			env.glow_bloom = 0.055
			env.glow_hdr_threshold = 1.22
			env.fog_enabled = true
			env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			env.fog_light_color = Color("#16283c")
			env.fog_light_energy = 0.92
			env.fog_density = 0.011
			env.fog_sky_affect = 0.24
			env.fog_height = 8.0
			env.fog_height_density = 0.035
			env.volumetric_fog_enabled = true
			env.volumetric_fog_density = 0.0105
			env.volumetric_fog_albedo = Color("#6ba3c7")
			env.volumetric_fog_anisotropy = 0.68
			env.volumetric_fog_length = 68.0
			env.volumetric_fog_sky_affect = 0.0
			env.adjustment_contrast = 1.05
			env.adjustment_saturation = 0.98
			_dir_light.basis = Basis.looking_at(Vector3(-0.3485, -0.6691, 0.6562).normalized(), Vector3.UP)
			_dir_light.light_color = Color("#7fa8d4")
			_dir_light.light_energy = 0.36
			_dir_light.light_volumetric_fog_energy = 0.0
			_dir_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
			_dir_light.directional_shadow_max_distance = 85.0

		"d01_sewer":
			var sky_mat := ShaderMaterial.new()
			sky_mat.shader = NOIR_SKY_SHADER
			sky_mat.set_shader_parameter("horizon_color", Color("#0a1921"))
			sky_mat.set_shader_parameter("mid_color", Color("#061017"))
			sky_mat.set_shader_parameter("zenith_color", Color("#03090d"))
			sky_mat.set_shader_parameter("smog_tint", Color("#0c2029"))
			sky_mat.set_shader_parameter("searchlight_strength", 0.0)
			sky_mat.set_shader_parameter("sun_glow_strength", 0.0)
			sky_mat.set_shader_parameter("sky_energy_multiplier", 0.18)
			var sky := Sky.new()
			sky.sky_material = sky_mat
			env.sky = sky
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color("#142f3d")
			env.ambient_light_energy = 0.42
			env.tonemap_exposure = 1.12
			env.glow_intensity = 0.28
			env.glow_bloom = 0.055
			env.glow_hdr_threshold = 1.18
			env.fog_enabled = true
			env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			env.fog_light_color = Color("#0c1f29")
			env.fog_light_energy = 0.92
			env.fog_density = 0.019
			env.fog_sky_affect = 0.05
			env.fog_height = -1.0
			env.fog_height_density = 0.035
			env.volumetric_fog_enabled = true
			env.volumetric_fog_density = 0.022
			env.volumetric_fog_albedo = Color("#2b6678")
			env.volumetric_fog_anisotropy = 0.65
			env.volumetric_fog_length = 46.0
			env.volumetric_fog_sky_affect = 0.0
			env.adjustment_contrast = 1.08
			env.adjustment_saturation = 1.02
			_dir_light.basis = Basis.looking_at(Vector3(0.18, -0.92, 0.35).normalized(), Vector3.UP)
			_dir_light.light_color = Color("#487e8f")
			_dir_light.light_energy = 0.10
			_dir_light.light_volumetric_fog_energy = 0.0
			_dir_light.shadow_enabled = false

		"outskirts":
			var sky_mat := ShaderMaterial.new()
			sky_mat.shader = NOIR_SKY_SHADER
			sky_mat.set_shader_parameter("horizon_color", Color("#e88438"))
			sky_mat.set_shader_parameter("mid_color", Color("#5c354c"))
			sky_mat.set_shader_parameter("zenith_color", Color("#191d38"))
			sky_mat.set_shader_parameter("smog_tint", Color("#b56436"))
			sky_mat.set_shader_parameter("searchlight_strength", 0.0)
			sky_mat.set_shader_parameter("sun_glow_color", Color("#ffbe5c"))
			sky_mat.set_shader_parameter("sun_glow_strength", 0.92)
			sky_mat.set_shader_parameter("sky_energy_multiplier", 1.06)
			var sky := Sky.new()
			sky.sky_material = sky_mat
			env.sky = sky
			env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			env.ambient_light_color = Color("#2e3152")
			env.ambient_light_sky_contribution = 0.24
			env.ambient_light_energy = 0.46
			env.tonemap_exposure = 1.08
			env.glow_intensity = 0.26
			env.glow_bloom = 0.06
			env.glow_hdr_threshold = 1.22
			env.fog_enabled = true
			env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			env.fog_light_color = Color("#5d4352")
			env.fog_light_energy = 0.94
			env.fog_density = 0.0054
			env.fog_sky_affect = 0.28
			env.fog_height = 8.0
			env.fog_height_density = 0.018
			env.volumetric_fog_enabled = true
			env.volumetric_fog_density = 0.0102
			env.volumetric_fog_albedo = Color("#e89a4d")
			env.volumetric_fog_anisotropy = 0.66
			env.volumetric_fog_length = 72.0
			env.volumetric_fog_sky_affect = 0.0
			env.adjustment_contrast = 1.06
			env.adjustment_saturation = 1.04
			_dir_light.basis = Basis.looking_at(Vector3(0.74, -0.21, 0.64).normalized(), Vector3.UP)
			_dir_light.light_color = Color("#ffab4a")
			_dir_light.light_energy = 2.15
			_dir_light.light_volumetric_fog_energy = 1.45
			_dir_light.shadow_opacity = 0.86
			_dir_light.shadow_blur = 1.45
			_dir_light.directional_shadow_max_distance = 135.0

		"d07_harbor":
			var sky_mat := ShaderMaterial.new()
			sky_mat.shader = D07_HARBOR_SKY_SHADER
			sky_mat.set_shader_parameter("zenith_color", Color(0.062, 0.245, 0.52, 1.0))
			sky_mat.set_shader_parameter("mid_sky_color", Color(0.215, 0.495, 0.775, 1.0))
			sky_mat.set_shader_parameter("horizon_color", Color(0.785, 0.878, 0.945, 1.0))
			sky_mat.set_shader_parameter("ocean_bounce_color", Color(0.032, 0.145, 0.25, 1.0))
			sky_mat.set_shader_parameter("sun_disc_color", Color(1.0, 0.93, 0.78, 1.0))
			sky_mat.set_shader_parameter("cloud_lit_color", Color(1.0, 0.975, 0.93, 1.0))
			sky_mat.set_shader_parameter("cloud_shade_color", Color(0.46, 0.56, 0.72, 1.0))
			sky_mat.set_shader_parameter("cloud_coverage", 0.50)
			sky_mat.set_shader_parameter("cloud_speed", 0.01)
			sky_mat.set_shader_parameter("cirrus_strength", 0.40)
			sky_mat.set_shader_parameter("sky_exposure", 1.12)
			var sky := Sky.new()
			sky.sky_material = sky_mat
			sky.radiance_size = Sky.RADIANCE_SIZE_512
			env.sky = sky
			env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			env.ambient_light_color = Color(0.498, 0.698, 0.863, 1.0)
			env.ambient_light_sky_contribution = 0.72
			env.ambient_light_energy = 0.46
			env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
			env.tonemap_exposure = 1.02
			env.tonemap_white = 6.0
			env.ssr_fade_in = 0.12
			env.ssr_fade_out = 1.6
			env.ssr_depth_tolerance = 0.25
			env.ssao_radius = 1.3
			env.ssao_intensity = 1.45
			env.ssao_power = 1.45
			env.ssil_radius = 4.0
			env.ssil_intensity = 0.68
			env.glow_intensity = 0.36
			env.glow_bloom = 0.10
			env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
			env.glow_hdr_threshold = 1.18
			env.fog_enabled = true
			env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			env.fog_light_color = Color(0.718, 0.863, 0.957, 1.0)
			env.fog_light_energy = 0.90
			env.fog_sun_scatter = 0.18
			env.fog_density = 0.00042
			env.fog_aerial_perspective = 0.36
			env.fog_sky_affect = 0.0
			env.fog_height = 18.0
			env.fog_height_density = 0.0
			env.volumetric_fog_enabled = false
			env.adjustment_brightness = 1.02
			env.adjustment_contrast = 1.05
			env.adjustment_saturation = 1.08
			_dir_light.transform = Transform3D(
				Vector3(0.5442, 0.0, -0.8389),
				Vector3(-0.3945, 0.8825, -0.256),
				Vector3(0.7404, 0.4703, 0.4803),
				Vector3(40.0, 38.0, 30.0)
			)
			_dir_light.light_color = Color(1.0, 0.901961, 0.760784, 1.0)
			_dir_light.light_energy = 2.4
			_dir_light.light_volumetric_fog_energy = 0.0
			_dir_light.shadow_bias = 0.03
			_dir_light.shadow_normal_bias = 1.2
			_dir_light.shadow_opacity = 0.72
			_dir_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			_dir_light.directional_shadow_max_distance = 220.0

		"cloudhaven":
			var sky_mat := ProceduralSkyMaterial.new()
			sky_mat.sky_top_color = Color(0.0588235, 0.12549, 0.258824, 1.0)
			sky_mat.sky_horizon_color = Color(0.909804, 0.580392, 0.352941, 1.0)
			sky_mat.sky_curve = 0.19
			sky_mat.sky_energy_multiplier = 0.88
			sky_mat.ground_bottom_color = Color(0.0470588, 0.0862745, 0.184314, 1.0)
			sky_mat.ground_horizon_color = Color(0.286275, 0.278431, 0.415686, 1.0)
			sky_mat.ground_curve = 0.14
			sky_mat.sun_angle_max = 18.0
			sky_mat.sun_curve = 0.12
			var sky := Sky.new()
			sky.sky_material = sky_mat
			env.sky = sky
			env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			env.ambient_light_color = Color(0.109804, 0.168627, 0.282353, 1.0)
			env.ambient_light_sky_contribution = 0.34
			env.ambient_light_energy = 0.26
			env.tonemap_exposure = 1.04
			env.ssao_radius = 1.25
			env.ssao_intensity = 1.65
			env.ssao_power = 1.38
			env.ssil_radius = 5.0
			env.ssil_intensity = 0.65
			env.glow_intensity = 0.32
			env.glow_bloom = 0.06
			env.glow_hdr_threshold = 1.15
			env.fog_enabled = true
			env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			env.fog_light_color = Color(0.117647, 0.192157, 0.341176, 1.0)
			env.fog_light_energy = 0.85
			env.fog_density = 0.0036
			env.fog_sky_affect = 0.12
			env.volumetric_fog_enabled = true
			env.volumetric_fog_density = 0.0085
			env.volumetric_fog_albedo = Color(0.329412, 0.45098, 0.65098, 1.0)
			env.volumetric_fog_anisotropy = 0.68
			env.volumetric_fog_length = 72.0
			env.volumetric_fog_sky_affect = 0.0
			env.adjustment_contrast = 1.10
			env.adjustment_saturation = 1.08
			_dir_light.transform = Transform3D(
				Vector3(0.788011, 0.0, -0.615661),
				Vector3(-0.230633, 0.927184, -0.295194),
				Vector3(0.570831, 0.374607, 0.730631),
				Vector3(40.0, 28.0, 32.0)
			)
			_dir_light.light_color = Color(1.0, 0.807843, 0.54902, 1.0)
			_dir_light.light_energy = 1.28
			_dir_light.light_volumetric_fog_energy = 0.32
			_dir_light.shadow_bias = 0.032
			_dir_light.shadow_opacity = 0.82
			_dir_light.shadow_blur = 1.35
			_dir_light.directional_shadow_max_distance = 160.0

		"syndicate_spire":
			var is_core := bool(spot.get("spire_core_mode", false))
			var sky_mat := ShaderMaterial.new()
			sky_mat.shader = NOIR_SKY_SHADER
			sky_mat.set_shader_parameter("horizon_color", Color("#152a42"))
			sky_mat.set_shader_parameter("mid_color", Color("#0a1628"))
			sky_mat.set_shader_parameter("zenith_color", Color("#040913"))
			sky_mat.set_shader_parameter("smog_tint", Color("#26496a"))
			sky_mat.set_shader_parameter("searchlight_color", Color("#73dbf5"))
			sky_mat.set_shader_parameter("searchlight_strength", 0.16)
			sky_mat.set_shader_parameter("sun_glow_strength", 0.0)
			sky_mat.set_shader_parameter("sky_energy_multiplier", 0.96)
			var sky := Sky.new()
			sky.sky_material = sky_mat
			env.sky = sky
			env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			env.ambient_light_color = Color("#2a121e") if is_core else Color("#1e374c")
			env.ambient_light_sky_contribution = 0.40
			env.ambient_light_energy = 0.68 if is_core else 0.76
			env.tonemap_exposure = 1.12
			env.ssr_depth_tolerance = 0.18
			env.ssao_radius = 1.15
			env.ssao_intensity = 1.56
			env.ssil_intensity = 0.76
			env.glow_intensity = 0.24
			env.glow_bloom = 0.032
			env.glow_hdr_threshold = 1.30
			env.fog_enabled = true
			env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			env.fog_light_color = Color("#190910") if is_core else Color("#0b1521")
			env.fog_light_energy = 0.92
			env.fog_density = 0.0052
			env.fog_sky_affect = 0.16
			env.volumetric_fog_enabled = true
			env.volumetric_fog_density = 0.0054 if is_core else 0.0048
			env.volumetric_fog_albedo = Color("#d45658") if is_core else Color("#6cb0cd")
			env.volumetric_fog_anisotropy = 0.60
			env.volumetric_fog_length = 78.0
			env.volumetric_fog_sky_affect = 0.0
			env.adjustment_contrast = 1.12
			env.adjustment_saturation = 1.06
			_dir_light.transform = Transform3D(
				Vector3(-0.848048, 0.0, -0.529919),
				Vector3(-0.340719, 0.766044, 0.545115),
				Vector3(0.405865, 0.642788, -0.649642),
				Vector3(24.0, 30.0, -22.0)
			)
			_dir_light.light_color = Color("#f2b4b8") if is_core else Color("#bde8ff")
			_dir_light.light_energy = 0.48 if is_core else 0.42
			_dir_light.light_volumetric_fog_energy = 0.0
			_dir_light.shadow_bias = 0.05
			_dir_light.directional_shadow_max_distance = 96.0

	_world_env.environment = env


func _add_volumetric_accent_light(
	parent: Node3D,
	node_name: String,
	pos: Vector3,
	col: Color,
	energy: float,
	rng: float,
	vol_energy: float,
	pulse_amp: float,
	pulse_freq: float,
	pulse_phase: float
) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = col
	light.light_energy = energy
	light.light_volumetric_fog_energy = vol_energy
	light.omni_range = rng
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	parent.add_child(light)
	if pulse_amp > 0.001:
		_accent_pulse_lights.append({
			"light": light,
			"base": energy,
			"amp": pulse_amp,
			"freq": pulse_freq,
			"phase": pulse_phase,
		})
	return light


func _build_lit_alley_steam_vfx(parent: Node3D, steam_specs: Array = []) -> void:
	var is_headless := (DisplayServer.get_name() == "headless")
	if steam_specs.is_empty():
		return
	for spec in steam_specs:
		var steam := VfxFactory.create_steam_particles("sewer_grate")
		steam.name = str(spec["name"])
		steam.position = spec["pos"] as Vector3
		steam.amount = int(spec["amt"])
		steam.lifetime = 3.2
		steam.preprocess = 2.4
		steam.emitting = not is_headless
		steam.visible = not is_headless
		steam.visibility_aabb = AABB(Vector3(-5.0, -1.0, -5.0), Vector3(10.0, 9.0, 10.0))

		var proc := (steam.process_material as ParticleProcessMaterial).duplicate() as ParticleProcessMaterial
		proc.emission_box_extents = Vector3(0.55, 0.06, 0.42)
		proc.direction = Vector3(-0.18, 1.0, 0.08)
		proc.spread = 22.0
		proc.initial_velocity_min = 0.42
		proc.initial_velocity_max = 0.82
		proc.gravity = Vector3(-0.18, 0.16, 0.06)
		proc.damping_min = 0.24
		proc.damping_max = 0.42
		var g := Gradient.new()
		var peak_col: Color = spec["tint"] as Color
		var mid_col: Color = spec["mid"] as Color
		g.offsets = PackedFloat32Array([0.0, 0.20, 0.62, 1.0])
		g.colors = PackedColorArray([
			Color(peak_col.r, peak_col.g, peak_col.b, 0.0),
			peak_col,
			mid_col,
			Color(mid_col.r, mid_col.g, mid_col.b, 0.0),
		])
		var gt := GradientTexture1D.new()
		gt.gradient = g
		proc.color_ramp = gt
		var sc := Curve.new()
		var sc_end: float = float(spec["scale_end"])
		sc.min_value = 0.0
		sc.max_value = maxf(2.4, sc_end + 0.3)
		sc.add_point(Vector2(0.0, 0.55))
		sc.add_point(Vector2(0.4, lerpf(0.55, sc_end, 0.50)))
		sc.add_point(Vector2(1.0, sc_end))
		var sct := CurveTexture.new()
		sct.curve = sc
		proc.scale_curve = sct
		steam.process_material = proc

		var qm := QuadMesh.new()
		var qsz: float = float(spec["size"])
		qm.size = Vector2(qsz, qsz)
		qm.material = VfxFactory.get_soft_smoke_material(Color.WHITE)
		steam.draw_pass_1 = qm
		parent.add_child(steam)


func _build_menu_rain_vfx(parent: Node3D, center_x: float = 19.2) -> void:
	var is_headless := (DisplayServer.get_name() == "headless")
	var rain_root := Node3D.new()
	rain_root.name = "MenuLayeredRainFX"
	parent.add_child(rain_root)

	# Shared clipped rain streak shader — delicate soft cool-blue/white translucency so the scene breathes cleanly
	var rain_shader := Shader.new()
	rain_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform vec4 albedo_color : source_color = vec4(0.64, 0.84, 0.98, 0.14);
uniform float floor_clip_y = 0.02;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (v_world_pos.y < floor_clip_y) {
		discard;
	}
	// Silky tapered fade toward top & bottom ends for subtle natural raindrop motion blur
	float v_fade = pow(clamp(sin(UV.y * 3.14159265), 0.0, 1.0), 1.35);
	ALBEDO = albedo_color.rgb;
	ALPHA = albedo_color.a * v_fade;
}
"""

	# Layer 1: Light atmospheric background rain veil (~52% fewer streaks, thinner & softer)
	_spawn_rain_layer(
		rain_root, "RainSheetBackground", rain_shader,
		Vector3(center_x - 2.5, 13.5, -7.2), Vector3(18.0, 1.4, 8.5),
		680, 0.78, Vector3(-0.18, -0.98, 0.05), 20.0, 25.0,
		Vector3(0.0042, 0.46, 0.0042), Color(0.58, 0.78, 0.94, 0.105),
		not is_headless
	)

	# Layer 2: Soft midground street rain catching streetlamps & neon facade glow
	_spawn_rain_layer(
		rain_root, "RainCurtainMidground", rain_shader,
		Vector3(center_x, 12.2, -1.8), Vector3(12.5, 1.2, 4.6),
		580, 0.64, Vector3(-0.21, -0.97, 0.06), 23.0, 28.0,
		Vector3(0.0032, 0.40, 0.0032), Color(0.64, 0.84, 0.98, 0.135),
		not is_headless
	)

	# Layer 3: Delicate fine foreground rain streaks cleanly ahead of camera lens
	_spawn_rain_layer(
		rain_root, "RainStreaksForeground", rain_shader,
		Vector3(center_x + 2.0, 10.2, 1.2), Vector3(6.8, 0.9, 2.2),
		300, 0.48, Vector3(-0.24, -0.96, 0.08), 26.0, 32.0,
		Vector3(0.0024, 0.34, 0.0024), Color(0.72, 0.88, 1.0, 0.155),
		not is_headless
	)

	# Layer 4A: Subtle expanding raindrop ripple rings across wet asphalt puddles
	var splashes := GPUParticles3D.new()
	splashes.name = "MenuRainPuddleRipples"
	splashes.amount = 220
	splashes.lifetime = 0.36
	splashes.preprocess = 0.40
	splashes.emitting = not is_headless
	splashes.visible = not is_headless
	splashes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	splashes.visibility_aabb = AABB(Vector3(-22, -2, -10), Vector3(44, 4, 20))

	var s_proc := ParticleProcessMaterial.new()
	s_proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	s_proc.emission_box_extents = Vector3(11.5, 0.01, 4.4)
	s_proc.direction = Vector3(0.0, 1.0, 0.0)
	s_proc.spread = 4.0
	s_proc.initial_velocity_min = 0.005
	s_proc.initial_velocity_max = 0.015
	s_proc.gravity = Vector3.ZERO
	s_proc.scale_min = 0.55
	s_proc.scale_max = 1.10

	var ripple_curve := Curve.new()
	ripple_curve.min_value = 0.0
	ripple_curve.max_value = 1.5
	ripple_curve.add_point(Vector2(0.0, 0.25))
	ripple_curve.add_point(Vector2(0.45, 0.92))
	ripple_curve.add_point(Vector2(1.0, 1.36))
	var ripple_ct := CurveTexture.new()
	ripple_ct.curve = ripple_curve
	s_proc.scale_curve = ripple_ct

	var ripple_grad := Gradient.new()
	ripple_grad.offsets = PackedFloat32Array([0.0, 0.18, 0.65, 1.0])
	ripple_grad.colors = PackedColorArray([
		Color(0.78, 0.91, 1.0, 0.0),
		Color(0.74, 0.89, 1.0, 0.24),
		Color(0.64, 0.84, 0.96, 0.12),
		Color(0.60, 0.82, 0.95, 0.0),
	])
	var ripple_gt := GradientTexture1D.new()
	ripple_gt.gradient = ripple_grad
	s_proc.color_ramp = ripple_gt
	splashes.process_material = s_proc

	var quad := QuadMesh.new()
	quad.size = Vector2(0.17, 0.17)
	quad.orientation = PlaneMesh.FACE_Y
	var splash_mat := StandardMaterial3D.new()
	splash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	splash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	splash_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	splash_mat.vertex_color_use_as_albedo = true
	splash_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	splash_mat.albedo_texture = PixelArtFactory.get_rain_splash_ring_texture()
	splash_mat.albedo_color = Color(0.80, 0.92, 1.0, 0.58)
	quad.material = splash_mat
	splashes.draw_pass_1 = quad
	splashes.position = Vector3(center_x - 0.4, 0.022, 0.65)
	rain_root.add_child(splashes)

	# Layer 4B: Soft micro-droplet spray bouncing off wet foreground asphalt puddles
	var micro_splash := GPUParticles3D.new()
	micro_splash.name = "MenuRainMicroSplashes"
	micro_splash.amount = 140
	micro_splash.lifetime = 0.22
	micro_splash.preprocess = 0.30
	micro_splash.emitting = not is_headless
	micro_splash.visible = not is_headless
	micro_splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	micro_splash.visibility_aabb = AABB(Vector3(-16, -1, -8), Vector3(32, 4, 16))

	var ms_proc := ParticleProcessMaterial.new()
	ms_proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	ms_proc.emission_box_extents = Vector3(9.5, 0.01, 3.6)
	ms_proc.direction = Vector3(-0.08, 1.0, 0.0)
	ms_proc.spread = 38.0
	ms_proc.initial_velocity_min = 0.60
	ms_proc.initial_velocity_max = 1.20
	ms_proc.gravity = Vector3(0.0, -9.8, 0.0)
	ms_proc.scale_min = 0.48
	ms_proc.scale_max = 0.96
	ms_proc.color_ramp = ripple_gt
	micro_splash.process_material = ms_proc

	var ms_quad := QuadMesh.new()
	ms_quad.size = Vector2(0.038, 0.055)
	var ms_mat := StandardMaterial3D.new()
	ms_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ms_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ms_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ms_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	ms_mat.vertex_color_use_as_albedo = true
	ms_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	ms_mat.albedo_texture = VfxFactory.get_soft_spark_texture()
	ms_mat.albedo_color = Color(0.74, 0.89, 1.0, 0.36)
	ms_quad.material = ms_mat
	micro_splash.draw_pass_1 = ms_quad
	micro_splash.position = Vector3(center_x + 0.4, 0.025, 1.05)
	rain_root.add_child(micro_splash)


func _spawn_rain_layer(
	parent: Node3D,
	node_name: String,
	rain_shader: Shader,
	pos: Vector3,
	box_extents: Vector3,
	amount: int,
	lifetime: float,
	dir: Vector3,
	vel_min: float,
	vel_max: float,
	streak_size: Vector3,
	col: Color,
	active: bool
) -> GPUParticles3D:
	var rain := GPUParticles3D.new()
	rain.name = node_name
	rain.amount = amount
	rain.lifetime = lifetime
	rain.preprocess = lifetime * 1.15
	rain.emitting = active
	rain.visible = active
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.visibility_aabb = AABB(-box_extents - Vector3(6.0, 18.0, 6.0), box_extents * 2.0 + Vector3(12.0, 22.0, 12.0))

	var proc := ParticleProcessMaterial.new()
	proc.particle_flag_align_y = true
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = box_extents
	proc.direction = dir.normalized()
	proc.spread = 2.6
	proc.initial_velocity_min = vel_min
	proc.initial_velocity_max = vel_max
	proc.scale_min = 0.72
	proc.scale_max = 1.28
	proc.gravity = Vector3.ZERO
	rain.process_material = proc

	var streak := BoxMesh.new()
	streak.size = streak_size
	var smat := ShaderMaterial.new()
	smat.shader = rain_shader
	smat.set_shader_parameter("albedo_color", col)
	smat.set_shader_parameter("floor_clip_y", 0.02)
	streak.material = smat
	rain.draw_pass_1 = streak
	rain.position = pos
	parent.add_child(rain)
	return rain


# ==============================================================================
# CYBERPUNK / NEON-NOIR MENU UI CONSTRUCTION
# ==============================================================================

func _build_ui() -> void:
	if _ui_layer == null:
		return
	for child in _ui_layer.get_children():
		child.queue_free()

	_main_menu_root = Control.new()
	_main_menu_root.name = "MainMenuRoot"
	_main_menu_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_menu_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui_layer.add_child(_main_menu_root)

	# 0. Dedicated backdrop idle auto-cycle fade-to-black curtain (behind menu buttons so UI stays responsive!)
	_backdrop_cycle_fade_rect = ColorRect.new()
	_backdrop_cycle_fade_rect.name = "BackdropCycleFadeRect"
	_backdrop_cycle_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop_cycle_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop_cycle_fade_rect.color = Color(0.010, 0.016, 0.028, 0.0)
	_main_menu_root.add_child(_backdrop_cycle_fade_rect)

	# 1. Smooth left-side dark gradient scrim + subtle edge vignette (keeps right two-thirds crisp & vibrant!)
	var vignette := ColorRect.new()
	vignette.name = "AtmosphereVignette"
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vig_shader := Shader.new()
	vig_shader.code = """
shader_type canvas_item;

uniform float left_scrim_strength = 0.78;

void fragment() {
	vec2 uv = UV;
	// Smooth dark left-side scrim behind the menu rail for 100% crisp typography across dark & sunlit zones
	float left_grad = smoothstep(0.52, 0.0, uv.x) * left_scrim_strength;
	// Very gentle outer-edge vignette without dulling the hero right two-thirds vista
	vec2 d = (uv - vec2(0.58, 0.48)) * vec2(1.32, 1.30);
	float radial = smoothstep(0.58, 1.32, length(d)) * 0.34;
	// Subtle bottom bar shading for footer legibility across bright wet street or sunlit quay reflections
	float bot_grad = smoothstep(0.84, 1.0, uv.y) * 0.58;
	float alpha = clamp(max(left_grad, radial) + bot_grad * 0.62, 0.0, 0.90);
	COLOR = vec4(0.016, 0.026, 0.048, alpha);
}
"""
	_vignette_mat = ShaderMaterial.new()
	_vignette_mat.shader = vig_shader
	_vignette_mat.set_shader_parameter("left_scrim_strength", 0.78)
	vignette.material = _vignette_mat
	_main_menu_root.add_child(vignette)

	# 2. Main responsive margin layout
	var margin := MarginContainer.new()
	margin.name = "ContentMargin"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 68)
	margin.add_theme_constant_override("margin_right", 56)
	margin.add_theme_constant_override("margin_top", 54)
	margin.add_theme_constant_override("margin_bottom", 28)
	_main_menu_root.add_child(margin)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.name = "OuterVBox"
	outer_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(outer_vbox)

	# Top breathing spacer for balanced vertical framing
	var top_spacer := Control.new()
	top_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_spacer.size_flags_stretch_ratio = 0.55
	outer_vbox.add_child(top_spacer)

	# --- LEFT TITLE & ACTION RAIL ---
	var left_rail := VBoxContainer.new()
	left_rail.name = "LeftRail"
	left_rail.custom_minimum_size = Vector2(460, 0)
	left_rail.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left_rail.add_theme_constant_override("separation", 6)
	outer_vbox.add_child(left_rail)

	_eyebrow_lbl = Label.new()
	_eyebrow_lbl.name = "EyebrowLabel"
	_eyebrow_lbl.text = "// DISTRICT 01  ·  RAIN SECTOR"
	_eyebrow_lbl.add_theme_font_override("font", FONT_PIXEL)
	_eyebrow_lbl.add_theme_font_size_override("font_size", 11)
	_eyebrow_lbl.add_theme_color_override("font_color", COL_AMBER)
	left_rail.add_child(_eyebrow_lbl)

	var title_lbl := Label.new()
	title_lbl.name = "TitleLabel"
	title_lbl.text = "SECTOR ZERO"
	title_lbl.add_theme_font_override("font", FONT_DISPLAY)
	title_lbl.add_theme_font_size_override("font_size", 58)
	title_lbl.add_theme_color_override("font_color", COL_TEXT_MAIN)
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.18, 0.72, 0.70, 0.42))
	title_lbl.add_theme_constant_override("shadow_offset_x", 0)
	title_lbl.add_theme_constant_override("shadow_offset_y", 3)
	title_lbl.add_theme_constant_override("shadow_outline_size", 8)
	left_rail.add_child(title_lbl)

	# Balanced neon accent hairline under title
	var accent_row := HBoxContainer.new()
	accent_row.add_theme_constant_override("separation", 6)
	left_rail.add_child(accent_row)

	var accent_primary := ColorRect.new()
	accent_primary.custom_minimum_size = Vector2(128, 3)
	accent_primary.color = COL_CYAN
	accent_row.add_child(accent_primary)

	var accent_secondary := ColorRect.new()
	accent_secondary.custom_minimum_size = Vector2(42, 3)
	accent_secondary.color = COL_AMBER
	accent_row.add_child(accent_secondary)

	var accent_tail := ColorRect.new()
	accent_tail.custom_minimum_size = Vector2(118, 1)
	accent_tail.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	accent_tail.color = Color(0.31, 0.80, 0.77, 0.28)
	accent_row.add_child(accent_tail)

	var subtitle := Label.new()
	subtitle.name = "SubtitleLabel"
	subtitle.text = "PROTOCOL BLACKOUT  //  2.5D CYBERPUNK ACTION-RPG"
	subtitle.add_theme_font_override("font", FONT_DISPLAY)
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", COL_TEXT_SUB)
	left_rail.add_child(subtitle)

	var title_gap := Control.new()
	title_gap.custom_minimum_size = Vector2(0, 26)
	left_rail.add_child(title_gap)

	# Menu Buttons Stack
	var btn_stack := VBoxContainer.new()
	btn_stack.name = "MenuButtons"
	btn_stack.custom_minimum_size = Vector2(292, 0)
	btn_stack.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn_stack.add_theme_constant_override("separation", 10)
	left_rail.add_child(btn_stack)

	_continue_btn = _make_nav_button("CONTINUE", COL_CYAN, "ContinueButton")
	_continue_btn.pressed.connect(continue_game)
	btn_stack.add_child(_continue_btn)

	_new_game_btn = _make_nav_button("NEW GAME", COL_CYAN_BRIGHT, "NewGameButton")
	_new_game_btn.pressed.connect(request_new_game)
	btn_stack.add_child(_new_game_btn)

	_settings_btn = _make_nav_button("SETTINGS", COL_AMBER, "SettingsButton")
	_settings_btn.pressed.connect(open_settings)
	btn_stack.add_child(_settings_btn)

	_quit_btn = _make_nav_button("QUIT", COL_CORAL, "QuitButton")
	_quit_btn.pressed.connect(quit_game)
	btn_stack.add_child(_quit_btn)

	var status_gap := Control.new()
	status_gap.custom_minimum_size = Vector2(0, 12)
	left_rail.add_child(status_gap)

	_save_status_lbl = Label.new()
	_save_status_lbl.name = "SaveStatusLabel"
	_save_status_lbl.text = ""
	_save_status_lbl.add_theme_font_override("font", FONT_PIXEL)
	_save_status_lbl.add_theme_font_size_override("font_size", 10)
	_save_status_lbl.add_theme_color_override("font_color", COL_TEXT_DIM)
	left_rail.add_child(_save_status_lbl)

	# Bottom flexible spacer pushing footer cleanly to bottom edge
	var bot_spacer := Control.new()
	bot_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_spacer.size_flags_stretch_ratio = 1.0
	outer_vbox.add_child(bot_spacer)

	# --- FOOTER BAR ---
	var footer := HBoxContainer.new()
	footer.name = "FooterBar"
	footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer_vbox.add_child(footer)

	var nav_hint := Label.new()
	nav_hint.name = "NavHintLabel"
	nav_hint.text = "[W/S / ARROWS] NAVIGATE    [ENTER] SELECT    [ESC] BACK"
	nav_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_hint.add_theme_font_override("font", FONT_DISPLAY)
	nav_hint.add_theme_font_size_override("font_size", 12)
	nav_hint.add_theme_color_override("font_color", COL_TEXT_SUB.darkened(0.08))
	nav_hint.add_theme_color_override("font_shadow_color", Color(0.01, 0.02, 0.04, 0.85))
	nav_hint.add_theme_constant_override("shadow_offset_x", 0)
	nav_hint.add_theme_constant_override("shadow_offset_y", 1)
	footer.add_child(nav_hint)

	var build_lbl := Label.new()
	build_lbl.name = "BuildLabel"
	build_lbl.text = "SECTOR ZERO  //  PC FORWARD+"
	build_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	build_lbl.add_theme_font_override("font", FONT_DISPLAY)
	build_lbl.add_theme_font_size_override("font_size", 12)
	build_lbl.add_theme_color_override("font_color", COL_TEXT_SUB.darkened(0.08))
	build_lbl.add_theme_color_override("font_shadow_color", Color(0.01, 0.02, 0.04, 0.85))
	build_lbl.add_theme_constant_override("shadow_offset_x", 0)
	build_lbl.add_theme_constant_override("shadow_offset_y", 1)
	footer.add_child(build_lbl)

	# 3. Settings Overlay Modal
	_build_settings_overlay(_main_menu_root)

	# 4. New Game Overwrite Confirmation Modal
	_build_confirm_overlay(_main_menu_root)

	# 5. Cold-boot fade overlay (topmost inside MenuUI)
	_intro_fade_rect = ColorRect.new()
	_intro_fade_rect.name = "IntroFadeRect"
	_intro_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_intro_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_fade_rect.color = Color(0.012, 0.018, 0.032, 0.0)
	_ui_layer.add_child(_intro_fade_rect)


func _build_settings_overlay(parent: Control) -> void:
	_settings_overlay = Control.new()
	_settings_overlay.name = "SettingsOverlay"
	_settings_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_overlay.visible = false
	parent.add_child(_settings_overlay)

	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.016, 0.026, 0.046, 0.74)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_overlay.add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.add_child(center)

	var panel := _make_modal_panel(COL_CYAN, Vector2(490, 0))
	panel.name = "SettingsPanel"
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "SETTINGS"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_override("font", FONT_DISPLAY)
	hdr.add_theme_font_size_override("font_size", 24)
	hdr.add_theme_color_override("font_color", COL_TEXT_MAIN)
	vbox.add_child(hdr)

	var sub := Label.new()
	sub.text = "AUDIO MIX & DISPLAY CONFIGURATION"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", FONT_PIXEL)
	sub.add_theme_font_size_override("font_size", 10)
	sub.add_theme_color_override("font_color", COL_CYAN)
	vbox.add_child(sub)

	vbox.add_child(_make_divider())

	var audio_hdr := Label.new()
	audio_hdr.text = "AUDIO LEVELS"
	audio_hdr.add_theme_font_override("font", FONT_PIXEL_BOLD)
	audio_hdr.add_theme_font_size_override("font_size", 11)
	audio_hdr.add_theme_color_override("font_color", COL_TEXT_SUB)
	vbox.add_child(audio_hdr)

	var master_row := _create_slider_row("MASTER VOLUME", COL_TEXT_MAIN, "MasterSlider")
	_master_slider = master_row["slider"] as HSlider
	_master_pct_lbl = master_row["pct"] as Label
	_master_slider.value_changed.connect(_on_master_slider_changed)
	vbox.add_child(master_row["root"] as Control)

	var music_row := _create_slider_row("MUSIC VOLUME", COL_CYAN, "MusicSlider")
	_music_slider = music_row["slider"] as HSlider
	_music_pct_lbl = music_row["pct"] as Label
	_music_slider.value_changed.connect(_on_music_slider_changed)
	vbox.add_child(music_row["root"] as Control)

	var sfx_row := _create_slider_row("SFX VOLUME", COL_AMBER, "SfxSlider")
	_sfx_slider = sfx_row["slider"] as HSlider
	_sfx_pct_lbl = sfx_row["pct"] as Label
	_sfx_slider.value_changed.connect(_on_sfx_slider_changed)
	vbox.add_child(sfx_row["root"] as Control)

	vbox.add_child(_make_divider())

	var disp_hdr := Label.new()
	disp_hdr.text = "DISPLAY"
	disp_hdr.add_theme_font_override("font", FONT_PIXEL_BOLD)
	disp_hdr.add_theme_font_size_override("font_size", 11)
	disp_hdr.add_theme_color_override("font_color", COL_TEXT_SUB)
	vbox.add_child(disp_hdr)

	# Fullscreen / Windowed toggle row
	var fs_row := HBoxContainer.new()
	fs_row.add_theme_constant_override("separation", 12)
	vbox.add_child(fs_row)

	var fs_lbl := Label.new()
	fs_lbl.text = "DISPLAY MODE"
	fs_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fs_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fs_lbl.add_theme_font_override("font", FONT_DISPLAY)
	fs_lbl.add_theme_font_size_override("font_size", 15)
	fs_lbl.add_theme_color_override("font_color", COL_TEXT_MAIN)
	fs_row.add_child(fs_lbl)

	_fullscreen_btn = _make_toggle_button("WINDOWED", COL_CYAN, "FullscreenToggleButton")
	_fullscreen_btn.pressed.connect(_on_toggle_fullscreen)
	fs_row.add_child(_fullscreen_btn)

	# VSync toggle row
	var vs_row := HBoxContainer.new()
	vs_row.add_theme_constant_override("separation", 12)
	vbox.add_child(vs_row)

	var vs_lbl := Label.new()
	vs_lbl.text = "VSYNC"
	vs_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vs_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vs_lbl.add_theme_font_override("font", FONT_DISPLAY)
	vs_lbl.add_theme_font_size_override("font_size", 15)
	vs_lbl.add_theme_color_override("font_color", COL_TEXT_MAIN)
	vs_row.add_child(vs_lbl)

	_vsync_btn = _make_toggle_button("ENABLED", COL_CYAN, "VSyncToggleButton")
	_vsync_btn.pressed.connect(_on_toggle_vsync)
	vs_row.add_child(_vsync_btn)

	vbox.add_child(_make_divider())

	# Action footer
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 12)
	vbox.add_child(actions)

	_settings_reset_btn = _make_modal_button("RESET DEFAULTS", COL_TEXT_SUB, "SettingsResetButton", 180)
	_settings_reset_btn.pressed.connect(_on_reset_settings_defaults)
	actions.add_child(_settings_reset_btn)

	_settings_back_btn = _make_modal_button("BACK", COL_CYAN, "SettingsBackButton", 180)
	_settings_back_btn.pressed.connect(close_settings)
	actions.add_child(_settings_back_btn)

	# Focus chain inside settings
	_master_slider.focus_neighbor_bottom = _music_slider.get_path()
	_music_slider.focus_neighbor_top = _master_slider.get_path()
	_music_slider.focus_neighbor_bottom = _sfx_slider.get_path()
	_sfx_slider.focus_neighbor_top = _music_slider.get_path()
	_sfx_slider.focus_neighbor_bottom = _fullscreen_btn.get_path()
	_fullscreen_btn.focus_neighbor_top = _sfx_slider.get_path()
	_fullscreen_btn.focus_neighbor_bottom = _vsync_btn.get_path()
	_vsync_btn.focus_neighbor_top = _fullscreen_btn.get_path()
	_vsync_btn.focus_neighbor_bottom = _settings_back_btn.get_path()
	_settings_reset_btn.focus_neighbor_top = _vsync_btn.get_path()
	_settings_reset_btn.focus_neighbor_right = _settings_back_btn.get_path()
	_settings_back_btn.focus_neighbor_top = _vsync_btn.get_path()
	_settings_back_btn.focus_neighbor_left = _settings_reset_btn.get_path()


func _build_confirm_overlay(parent: Control) -> void:
	_confirm_overlay = Control.new()
	_confirm_overlay.name = "ConfirmNewGameOverlay"
	_confirm_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_overlay.visible = false
	parent.add_child(_confirm_overlay)

	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.016, 0.024, 0.042, 0.78)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_overlay.add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.add_child(center)

	var panel := _make_modal_panel(COL_AMBER, Vector2(460, 0))
	panel.name = "ConfirmNewGamePanel"
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "START NEW GAME?"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_override("font", FONT_DISPLAY)
	hdr.add_theme_font_size_override("font_size", 22)
	hdr.add_theme_color_override("font_color", COL_AMBER)
	vbox.add_child(hdr)

	vbox.add_child(_make_divider())

	var body := Label.new()
	body.text = "An existing save file was detected.\nStarting a new game will overwrite your current campaign progress."
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_override("font", FONT_DISPLAY)
	body.add_theme_font_size_override("font_size", 14)
	body.add_theme_color_override("font_color", COL_TEXT_MAIN)
	vbox.add_child(body)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vbox.add_child(btn_row)

	_confirm_cancel_btn = _make_modal_button("CANCEL", COL_TEXT_SUB, "ConfirmCancelButton", 170)
	_confirm_cancel_btn.pressed.connect(close_new_game_confirm)
	btn_row.add_child(_confirm_cancel_btn)

	_confirm_start_btn = _make_modal_button("START NEW GAME", COL_AMBER, "ConfirmStartButton", 190)
	_confirm_start_btn.pressed.connect(start_fresh_new_game)
	btn_row.add_child(_confirm_start_btn)

	_confirm_cancel_btn.focus_neighbor_right = _confirm_start_btn.get_path()
	_confirm_start_btn.focus_neighbor_left = _confirm_cancel_btn.get_path()


func _wire_main_menu_focus_neighbors() -> void:
	var visible_btns: Array[Button] = []
	for b in [_continue_btn, _new_game_btn, _settings_btn, _quit_btn]:
		if b != null and b.visible and not b.disabled:
			visible_btns.append(b)
	for i in range(visible_btns.size()):
		var prev_b := visible_btns[wrapi(i - 1, 0, visible_btns.size())]
		var next_b := visible_btns[wrapi(i + 1, 0, visible_btns.size())]
		visible_btns[i].focus_neighbor_top = prev_b.get_path()
		visible_btns[i].focus_neighbor_bottom = next_b.get_path()


# ==============================================================================
# SETTINGS CALLBACKS & UI SYNC
# ==============================================================================

func _sync_settings_ui() -> void:
	_syncing_settings_ui = true
	if _master_slider != null:
		_master_slider.value = float(_settings["master"])
	if _music_slider != null:
		_music_slider.value = float(_settings["music"])
	if _sfx_slider != null:
		_sfx_slider.value = float(_settings["sfx"])
	_update_pct_label(_master_pct_lbl, float(_settings["master"]))
	_update_pct_label(_music_pct_lbl, float(_settings["music"]))
	_update_pct_label(_sfx_pct_lbl, float(_settings["sfx"]))

	if _fullscreen_btn != null:
		var fs := bool(_settings["fullscreen"])
		_fullscreen_btn.text = "FULLSCREEN" if fs else "WINDOWED"
		_fullscreen_btn.add_theme_color_override("font_color", COL_CYAN if fs else COL_TEXT_MAIN)
	if _vsync_btn != null:
		var vs := bool(_settings["vsync"])
		_vsync_btn.text = "ENABLED" if vs else "DISABLED"
		_vsync_btn.add_theme_color_override("font_color", COL_CYAN if vs else COL_TEXT_SUB)
	_syncing_settings_ui = false


func _update_pct_label(lbl: Label, val: float) -> void:
	if lbl != null:
		lbl.text = "%d%%" % int(round(clampf(val, 0.0, 1.0) * 100.0))


func _on_master_slider_changed(val: float) -> void:
	if _syncing_settings_ui:
		return
	_settings["master"] = clampf(val, 0.0, 1.0)
	_update_pct_label(_master_pct_lbl, _settings["master"])
	_apply_audio_settings(false)
	save_user_settings()


func _on_music_slider_changed(val: float) -> void:
	if _syncing_settings_ui:
		return
	_settings["music"] = clampf(val, 0.0, 1.0)
	_update_pct_label(_music_pct_lbl, _settings["music"])
	_apply_audio_settings(false)
	save_user_settings()


func _on_sfx_slider_changed(val: float) -> void:
	if _syncing_settings_ui:
		return
	_settings["sfx"] = clampf(val, 0.0, 1.0)
	_update_pct_label(_sfx_pct_lbl, _settings["sfx"])
	_apply_audio_settings(false)
	save_user_settings()


func _on_toggle_fullscreen() -> void:
	_settings["fullscreen"] = not bool(_settings["fullscreen"])
	_apply_display_settings()
	save_user_settings()
	_sync_settings_ui()
	_play_click_sfx()


func _on_toggle_vsync() -> void:
	_settings["vsync"] = not bool(_settings["vsync"])
	_apply_display_settings()
	save_user_settings()
	_sync_settings_ui()
	_play_click_sfx()


func _on_reset_settings_defaults() -> void:
	_settings = DEFAULT_SETTINGS.duplicate(true)
	_apply_audio_settings(false)
	_apply_display_settings()
	save_user_settings()
	_sync_settings_ui()
	_play_click_sfx()


# ==============================================================================
# UI FACTORY HELPERS (CLEAN CYBERPUNK / NEON-NOIR STYLING)
# ==============================================================================

func _make_nav_button(label_text: String, accent: Color, node_name: String) -> Button:
	var btn := Button.new()
	btn.name = node_name
	btn.text = label_text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(286, 46)
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", FONT_DISPLAY)
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", COL_TEXT_MAIN)
	btn.add_theme_color_override("font_hover_color", accent.lerp(Color.WHITE, 0.35))
	btn.add_theme_color_override("font_focus_color", accent.lerp(Color.WHITE, 0.35))
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", COL_TEXT_DIM)

	var normal := StyleBoxFlat.new()
	normal.bg_color = COL_BTN_BG
	normal.border_color = COL_BTN_BORDER
	normal.border_width_left = 3
	normal.border_width_top = 1
	normal.border_width_right = 1
	normal.border_width_bottom = 1
	normal.content_margin_left = 18
	normal.content_margin_right = 16
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = COL_BTN_HOVER
	hover.border_color = accent
	hover.border_width_left = 4
	hover.content_margin_left = 22

	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.bg_color = accent.darkened(0.68)
	pressed.border_color = accent.lerp(Color.WHITE, 0.35)

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.04, 0.055, 0.08, 0.55)
	disabled.border_color = Color("#1c2b3a")

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)

	btn.mouse_entered.connect(func() -> void:
		if not btn.disabled and not btn.has_focus():
			btn.grab_focus()
		else:
			_play_hover_sfx()
	)
	btn.focus_entered.connect(_play_hover_sfx)
	return btn


func _make_modal_panel(border_col: Color, min_size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = min_size
	var st := StyleBoxFlat.new()
	st.bg_color = COL_PANEL_BG
	st.border_color = border_col
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.content_margin_left = 26
	st.content_margin_right = 26
	st.content_margin_top = 22
	st.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", st)
	return panel


func _make_modal_button(label_text: String, accent: Color, node_name: String, min_w: float) -> Button:
	var btn := Button.new()
	btn.name = node_name
	btn.text = label_text
	btn.custom_minimum_size = Vector2(min_w, 40)
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", FONT_DISPLAY)
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", accent)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_focus_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.06, 0.09, 0.14, 0.92)
	normal.border_color = COL_BTN_BORDER
	normal.set_border_width_all(1)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = COL_BTN_HOVER
	hover.border_color = accent
	hover.set_border_width_all(2)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", hover)

	btn.mouse_entered.connect(_play_hover_sfx)
	btn.focus_entered.connect(_play_hover_sfx)
	return btn


func _make_toggle_button(initial_text: String, accent: Color, node_name: String) -> Button:
	var btn := _make_modal_button(initial_text, accent, node_name, 168)
	btn.custom_minimum_size = Vector2(168, 36)
	return btn


func _create_slider_row(label_text: String, accent: Color, slider_name: String) -> Dictionary:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 4)

	var top := HBoxContainer.new()
	row.add_child(top)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_override("font", FONT_DISPLAY)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", COL_TEXT_MAIN)
	top.add_child(lbl)

	var pct := Label.new()
	pct.text = "85%"
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct.add_theme_font_override("font", FONT_DISPLAY)
	pct.add_theme_font_size_override("font_size", 14)
	pct.add_theme_color_override("font_color", accent)
	top.add_child(pct)

	var slider := HSlider.new()
	slider.name = slider_name
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = 0.85
	slider.focus_mode = Control.FOCUS_ALL
	slider.custom_minimum_size = Vector2(0, 22)

	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.075, 0.115, 0.175, 0.96)
	track.border_color = COL_BTN_BORDER
	track.set_border_width_all(1)
	track.content_margin_top = 5
	track.content_margin_bottom = 5

	var fill := StyleBoxFlat.new()
	fill.bg_color = accent
	fill.content_margin_top = 5
	fill.content_margin_bottom = 5

	var fill_hi := fill.duplicate() as StyleBoxFlat
	fill_hi.bg_color = accent.lerp(Color.WHITE, 0.22)

	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hi)
	slider.focus_entered.connect(_play_hover_sfx)
	row.add_child(slider)

	return {"root": row, "slider": slider, "pct": pct}


func _make_divider() -> ColorRect:
	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 1)
	div.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	div.color = Color(0.24, 0.38, 0.50, 0.55)
	return div


# ==============================================================================
# UI AUDIO HELPERS
# ==============================================================================

func _play_hover_sfx() -> void:
	if _suppress_hover_sfx or _transitioning:
		return
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "ui_click", -13.0, 0.03, 1.28)


func _play_click_sfx() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "ui_click", -6.5, 0.04, 1.0)


func _play_confirm_sfx() -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "ui_chime", -4.5, 0.02, 1.0)
