class_name MainMenuScene
extends Node3D

## Atmospheric PC Forward+ Main Menu for SECTOR ZERO.
## Features a lightweight live 3D District 01 neon alley & rain backdrop,
## clean cyberpunk/neon-noir typography, full keyboard & mouse navigation,
## Continue / New Game (with overwrite confirmation) / Settings / Quit flows,
## persistent settings in user://settings.cfg, and smooth fade/audio transitions.

const SETTINGS_CFG_PATH: String = "user://settings.cfg"
const GAMEPLAY_SCENE_PATH: String = "res://scenes/main.tscn"

const FONT_DISPLAY: FontFile = preload("res://assets/fonts/ChakraPetch-SemiBold.ttf")
const FONT_PIXEL: FontFile = preload("res://assets/fonts/Silkscreen-Regular.ttf")
const FONT_PIXEL_BOLD: FontFile = preload("res://assets/fonts/Silkscreen-Bold.ttf")
const SKYLINE_BACKDROP_SCRIPT := preload("res://src/world/skyline_backdrop_builder.gd")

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

var _skyline_backdrop: SkylineBackdropBuilder = null
var _cam_base_pos: Vector3 = Vector3(-1.4, 3.35, 11.6)
var _cam_base_rot_deg: Vector3 = Vector3(-4.2, -13.5, 0.0)
var _anim_time: float = 0.0
var _neon_pulse_mats: Array[Dictionary] = []

var _settings: Dictionary = DEFAULT_SETTINGS.duplicate(true)
var _settings_path_override: String = ""
var _syncing_settings_ui: bool = false
var _suppress_hover_sfx: bool = true
var _transitioning: bool = false

# UI nodes
var _intro_fade_rect: ColorRect = null
var _main_menu_root: Control = null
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
	_build_3d_backdrop()
	_build_ui()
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


func _enable_hover_sfx() -> void:
	_suppress_hover_sfx = false


func _process(delta: float) -> void:
	_anim_time += delta
	if _camera != null:
		var sway_x := sin(_anim_time * 0.24) * 0.38
		var sway_y := cos(_anim_time * 0.19) * 0.10
		var sway_yaw := sin(_anim_time * 0.17) * 0.75
		_camera.position = _cam_base_pos + Vector3(sway_x, sway_y, 0.0)
		_camera.rotation_degrees = _cam_base_rot_deg + Vector3(0.0, sway_yaw, 0.0)

	if _skyline_backdrop != null:
		var cam_x := _camera.global_position.x if _camera != null else 0.0
		_skyline_backdrop.update_fx(delta, cam_x)

	for item in _neon_pulse_mats:
		var mat := item["mat"] as StandardMaterial3D
		if mat == null:
			continue
		var base_e: float = float(item["base"])
		var amp: float = float(item["amp"])
		var freq: float = float(item["freq"])
		var phase: float = float(item["phase"])
		mat.emission_energy_multiplier = base_e + sin(_anim_time * freq + phase) * amp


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
	_play_confirm_sfx()
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("load_data"):
		sm.call("load_data")
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null:
		zm.set("pending_spawn_zone_id", "")
	if GameState != null:
		GameState.set_modal_open("main_menu", false)
	_transition_to_gameplay()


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
	_transition_to_gameplay()


func _transition_to_gameplay() -> void:
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null and zm.has_method("transition_to_scene"):
		zm.call("transition_to_scene", GAMEPLAY_SCENE_PATH, 0.28)
		return
	if get_tree() != null:
		get_tree().change_scene_to_file(GAMEPLAY_SCENE_PATH)


func open_settings() -> void:
	if _transitioning or _settings_overlay == null:
		return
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
	_play_click_sfx()
	save_user_settings()
	if get_tree() != null:
		get_tree().quit()


# ==============================================================================
# LIVE 3D BACKDROP: DISTRICT 01 NEON ALLEY & RAIN DIORAMA
# ==============================================================================

func _build_3d_backdrop() -> void:
	if _backdrop_root == null:
		return
	for child in _backdrop_root.get_children():
		child.queue_free()
	_neon_pulse_mats.clear()

	if _camera != null:
		_camera.fov = 44.0
		_camera.near = 0.1
		_camera.far = 220.0
		_camera.position = _cam_base_pos
		_camera.rotation_degrees = _cam_base_rot_deg
		_camera.current = true

	# 1. Wet reflective District 01 asphalt alley deck
	var asphalt := MeshInstance3D.new()
	asphalt.name = "WetAlleyAsphalt"
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(54.0, 0.4, 24.0)
	asphalt.mesh = road_mesh
	asphalt.material_override = PixelArtFactory.get_bg_asphalt_material()
	asphalt.position = Vector3(4.0, -0.2, -3.5)
	_backdrop_root.add_child(asphalt)

	# Sidewalk curb & raised drainage lip
	var mat_concrete := _make_pbr_mat(Color("#1d2633"), 0.82, 0.12)
	var mat_dark_metal := _make_pbr_mat(Color("#141d29"), 0.52, 0.62)
	var mat_facade_a := _make_pbr_mat(Color("#182332"), 0.78, 0.18)
	var mat_facade_b := _make_pbr_mat(Color("#121b28"), 0.84, 0.14)

	_add_box(_backdrop_root, "AlleyCurb", Vector3(52.0, 0.28, 3.2), Vector3(4.0, 0.14, -7.8), mat_concrete)
	_add_box(_backdrop_root, "ForegroundRailBase", Vector3(14.0, 1.15, 0.55), Vector3(-6.8, 0.57, 4.4), mat_dark_metal)
	_add_box(_backdrop_root, "ForegroundRailTop", Vector3(14.2, 0.08, 0.14), Vector3(-6.8, 1.48, 4.4), mat_dark_metal)

	# 2. Left dark foreground framing silhouette (creates clean negative space behind menu)
	_add_box(_backdrop_root, "LeftAlleyTower", Vector3(8.5, 19.0, 10.5), Vector3(-11.2, 9.5, -2.5), mat_facade_b)
	_add_box(_backdrop_root, "LeftCanopyOverhang", Vector3(4.2, 0.45, 5.2), Vector3(-6.4, 4.8, -4.0), mat_dark_metal)
	_add_box(_backdrop_root, "LeftPipeA", Vector3(0.18, 16.0, 0.18), Vector3(-6.8, 8.0, 1.2), mat_dark_metal)
	_add_box(_backdrop_root, "LeftPipeB", Vector3(0.12, 16.0, 0.12), Vector3(-6.5, 8.0, 1.3), mat_dark_metal)

	# 3. Right / Midground District 01 neon-lit alley facade & noodle/fixer shopfront
	_add_box(_backdrop_root, "MidAlleyBlockA", Vector3(9.6, 10.6, 6.8), Vector3(7.6, 5.3, -12.2), mat_facade_a)
	_add_box(_backdrop_root, "MidAlleyBlockB", Vector3(8.4, 9.2, 6.2), Vector3(16.4, 4.6, -11.6), mat_facade_b)
	_add_box(_backdrop_root, "MidAlleyRoofTrim", Vector3(10.0, 0.28, 7.1), Vector3(7.6, 10.65, -12.2), mat_dark_metal)
	_add_box(_backdrop_root, "MidAlleyAwning", Vector3(8.4, 0.30, 3.0), Vector3(7.4, 3.55, -7.8), mat_dark_metal)
	_add_box(_backdrop_root, "MidAlleyCatwalk", Vector3(15.5, 0.26, 2.0), Vector3(11.4, 6.8, -8.2), mat_dark_metal)
	_add_box(_backdrop_root, "CatwalkRail", Vector3(15.5, 0.07, 0.08), Vector3(11.4, 7.75, -7.25), mat_dark_metal)

	# Recessed glowing shopfront windows (balanced warm amber & cool cyan neon-noir)
	var mat_warm_win := _make_emissive_mat(Color("#c98b44"), Color("#e89a42"), 1.15)
	var mat_cyan_neon := _make_emissive_mat(Color("#5ce6dc"), Color("#4ecdc4"), 2.1)
	var mat_amber_neon := _make_emissive_mat(Color("#f2ae58"), Color("#e89a3c"), 1.85)
	var mat_crimson_accent := _make_emissive_mat(Color("#d95562"), Color("#d94858"), 1.75)

	_neon_pulse_mats.append({"mat": mat_cyan_neon, "base": 2.05, "amp": 0.22, "freq": 1.35, "phase": 0.0})
	_neon_pulse_mats.append({"mat": mat_amber_neon, "base": 1.80, "amp": 0.18, "freq": 0.95, "phase": 1.7})

	# Shopfront glass bay + warm noodle counter glow
	_add_box(_backdrop_root, "ShopWindowMain", Vector3(4.6, 2.05, 0.14), Vector3(7.0, 1.48, -8.75), mat_warm_win)
	_add_box(_backdrop_root, "ShopCounterSilhouette", Vector3(4.5, 0.72, 0.20), Vector3(7.0, 0.78, -8.66), mat_dark_metal)
	_add_box(_backdrop_root, "ShopShutterTrim", Vector3(5.0, 0.24, 0.28), Vector3(7.0, 2.62, -8.66), mat_dark_metal)
	for mullion_x in [5.4, 7.0, 8.6]:
		_add_box(_backdrop_root, "WindowMullion_%d" % int(mullion_x * 10), Vector3(0.11, 2.15, 0.24), Vector3(mullion_x, 1.48, -8.64), mat_dark_metal)

	# Vertical & horizontal balanced neon signage on alley facade
	_add_box(_backdrop_root, "NeonSignBackingCyan", Vector3(0.95, 4.4, 0.26), Vector3(2.9, 6.2, -8.4), mat_dark_metal)
	_add_box(_backdrop_root, "NeonTubeCyanA", Vector3(0.13, 3.9, 0.13), Vector3(2.65, 6.2, -8.24), mat_cyan_neon)
	_add_box(_backdrop_root, "NeonTubeCyanB", Vector3(0.13, 3.0, 0.13), Vector3(3.12, 5.8, -8.24), mat_cyan_neon)

	_add_box(_backdrop_root, "NeonSignBackingAmber", Vector3(4.2, 0.76, 0.24), Vector3(7.4, 4.15, -6.35), mat_dark_metal)
	_add_box(_backdrop_root, "NeonBarAmberTop", Vector3(3.8, 0.11, 0.11), Vector3(7.4, 4.33, -6.22), mat_amber_neon)
	_add_box(_backdrop_root, "NeonBarAmberBot", Vector3(3.2, 0.10, 0.11), Vector3(7.4, 3.96, -6.22), mat_cyan_neon)

	_add_box(_backdrop_root, "NeonSignFarBacking", Vector3(1.05, 3.6, 0.24), Vector3(13.2, 5.6, -8.1), mat_dark_metal)
	_add_box(_backdrop_root, "NeonStripCrimson", Vector3(0.13, 3.0, 0.12), Vector3(13.2, 5.6, -7.94), mat_crimson_accent)

	# Upper window strip accents (muted twilight interior glow)
	for wx in [5.2, 7.6, 10.0]:
		_add_box(_backdrop_root, "UpperWindow_%d" % int(wx * 10), Vector3(1.45, 0.80, 0.12), Vector3(wx, 8.6, -8.78), mat_cyan_neon if int(wx) % 2 == 0 else mat_warm_win)

	# 4. Streetlamp + moody neon/sodium light pools reflecting off wet asphalt
	_add_box(_backdrop_root, "StreetLampPole", Vector3(0.16, 6.4, 0.16), Vector3(-2.6, 3.2, -5.2), mat_dark_metal)
	_add_box(_backdrop_root, "StreetLampArm", Vector3(1.6, 0.11, 0.13), Vector3(-1.85, 6.32, -5.2), mat_dark_metal)
	_add_box(_backdrop_root, "StreetLampHead", Vector3(0.54, 0.13, 0.22), Vector3(-1.15, 6.23, -5.2), mat_cyan_neon)

	_add_omni_light(_backdrop_root, "StreetLampPool", Vector3(-1.15, 5.6, -4.6), Color("#66d8e0"), 2.4, 15.0)
	_add_omni_light(_backdrop_root, "CyanSignLight", Vector3(2.9, 5.2, -5.6), Color("#58dce0"), 2.8, 16.0)
	_add_omni_light(_backdrop_root, "AmberShopLight", Vector3(7.0, 2.4, -5.8), Color("#ffaa4c"), 2.8, 15.0)
	_add_omni_light(_backdrop_root, "CrimsonAlleyFill", Vector3(13.2, 5.2, -5.8), Color("#e25565"), 1.9, 14.0)
	_add_omni_light(_backdrop_root, "WetRoadBounce", Vector3(4.5, 1.8, 1.5), Color("#4f9cb8"), 1.45, 18.0)

	# 5. Distant Megacity Skyline + Elevated Cyber-Metro Viaduct (lightweight narrow span)
	_skyline_backdrop = SKYLINE_BACKDROP_SCRIPT.new()
	_skyline_backdrop.build_skyline_layers(_backdrop_root, {
		"x_min": -32.0,
		"x_max": 48.0,
		"haze_color": Color("#16283c"),
		"mist_color": Color("#1a3148"),
		"seed_offset": 7,
		"include_smoke": true,
	})
	_skyline_backdrop.build_elevated_metro_viaduct(_backdrop_root, {
		"x_min": -44.0,
		"x_max": 58.0,
		"start_x": -40.0,
		"end_x": 52.0,
		"y_level": 10.2,
		"z_pos": -20.4,
		"add_west_portal": false,
		"trains": [
			{
				"name": "MenuMetroTrain",
				"dir": 1.0,
				"speed": 13.5,
				"initial_x": -34.0,
				"cooldown_min": 6.5,
				"cooldown_max": 9.5,
			}
		],
	})

	# 6. Rising grate steam + angled falling neon-noir rain & wet splash rings
	var steam := VfxFactory.create_steam_particles("sewer_grate")
	steam.position = Vector3(4.4, 0.08, -2.6)
	_backdrop_root.add_child(steam)

	var steam_far := VfxFactory.create_steam_particles("noodle_steam")
	steam_far.position = Vector3(7.4, 1.05, -5.8)
	_backdrop_root.add_child(steam_far)

	_build_menu_rain_vfx(_backdrop_root)


func _build_menu_rain_vfx(parent: Node3D) -> void:
	var is_headless := (DisplayServer.get_name() == "headless")

	var rain := GPUParticles3D.new()
	rain.name = "MenuRainStreaks"
	rain.amount = 420
	rain.lifetime = 0.72
	rain.preprocess = 0.75
	rain.emitting = not is_headless
	rain.visible = not is_headless
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.visibility_aabb = AABB(Vector3(-24, -14, -18), Vector3(48, 28, 36))

	var proc := ParticleProcessMaterial.new()
	proc.particle_flag_align_y = true
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(18.0, 0.8, 9.0)
	proc.direction = Vector3(-0.22, -0.97, 0.0)
	proc.spread = 1.5
	proc.initial_velocity_min = 21.0
	proc.initial_velocity_max = 26.0
	proc.gravity = Vector3.ZERO
	rain.process_material = proc

	var streak := BoxMesh.new()
	streak.size = Vector3(0.012, 0.36, 0.012)
	var streak_mat := StandardMaterial3D.new()
	streak_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	streak_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	streak_mat.albedo_color = Color(0.72, 0.89, 0.98, 0.30)
	streak.material = streak_mat
	rain.draw_pass_1 = streak
	rain.position = Vector3(4.5, 13.5, -1.5)
	parent.add_child(rain)

	var splashes := GPUParticles3D.new()
	splashes.name = "MenuRainSplashes"
	splashes.amount = 110
	splashes.lifetime = 0.28
	splashes.emitting = not is_headless
	splashes.visible = not is_headless
	splashes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	splashes.visibility_aabb = AABB(Vector3(-20, -2, -12), Vector3(40, 4, 24))

	var s_proc := ParticleProcessMaterial.new()
	s_proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	s_proc.emission_box_extents = Vector3(14.0, 0.02, 5.5)
	s_proc.direction = Vector3(0.0, 1.0, 0.0)
	s_proc.spread = 6.0
	s_proc.initial_velocity_min = 0.01
	s_proc.initial_velocity_max = 0.02
	s_proc.gravity = Vector3.ZERO
	s_proc.scale_min = 0.65
	s_proc.scale_max = 1.25
	splashes.process_material = s_proc

	var quad := QuadMesh.new()
	quad.size = Vector2(0.18, 0.18)
	quad.orientation = PlaneMesh.FACE_Y
	var splash_mat := StandardMaterial3D.new()
	splash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	splash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	splash_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	splash_mat.albedo_texture = PixelArtFactory.get_rain_splash_ring_texture()
	splash_mat.albedo_color = Color(0.74, 0.90, 1.0, 0.32)
	quad.material = splash_mat
	splashes.draw_pass_1 = quad
	splashes.position = Vector3(4.5, 0.04, -1.0)
	parent.add_child(splashes)


func _make_pbr_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _make_emissive_mat(albedo: Color, emit_col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = 0.35
	m.emission_enabled = true
	m.emission = emit_col
	m.emission_energy_multiplier = energy
	return m


func _add_box(parent: Node3D, node_name: String, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_omni_light(parent: Node3D, node_name: String, pos: Vector3, col: Color, energy: float, rng: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = col
	light.light_energy = energy
	light.omni_range = rng
	light.omni_attenuation = 1.45
	light.shadow_enabled = false
	parent.add_child(light)
	return light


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

	# 1. Atmospheric left-biased dark gradient + subtle vignette shader (keeps right 3D alley crisp!)
	var vignette := ColorRect.new()
	vignette.name = "AtmosphereVignette"
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vig_shader := Shader.new()
	vig_shader.code = """
shader_type canvas_item;

void fragment() {
	vec2 uv = UV;
	// Subtle dark left rail for crisp typography readability
	float left_grad = smoothstep(0.58, 0.0, uv.x) * 0.66;
	// Subtle edge vignette
	vec2 d = (uv - vec2(0.52, 0.48)) * vec2(1.45, 1.35);
	float radial = smoothstep(0.45, 1.25, length(d)) * 0.48;
	// Slight bottom bar shading for footer legibility
	float bot_grad = smoothstep(0.84, 1.0, uv.y) * 0.36;
	float alpha = clamp(max(left_grad, radial) + bot_grad * 0.5, 0.0, 0.84);
	COLOR = vec4(0.022, 0.036, 0.062, alpha);
}
"""
	var vig_mat := ShaderMaterial.new()
	vig_mat.shader = vig_shader
	vignette.material = vig_mat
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

	var eyebrow := Label.new()
	eyebrow.name = "EyebrowLabel"
	eyebrow.text = "// DISTRICT 01  •  RAIN SECTOR"
	eyebrow.add_theme_font_override("font", FONT_PIXEL)
	eyebrow.add_theme_font_size_override("font_size", 11)
	eyebrow.add_theme_color_override("font_color", COL_AMBER)
	left_rail.add_child(eyebrow)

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
	nav_hint.add_theme_color_override("font_color", COL_TEXT_SUB.darkened(0.22))
	footer.add_child(nav_hint)

	var build_lbl := Label.new()
	build_lbl.name = "BuildLabel"
	build_lbl.text = "SECTOR ZERO  //  PC FORWARD+"
	build_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	build_lbl.add_theme_font_override("font", FONT_DISPLAY)
	build_lbl.add_theme_font_size_override("font_size", 12)
	build_lbl.add_theme_color_override("font_color", COL_TEXT_SUB.darkened(0.22))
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
