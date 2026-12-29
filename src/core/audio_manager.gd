extends Node

## Central Dynamic AudioManager Autoload for SECTOR ZERO (Phase 9).
##
## Features:
## - Manages 4-bus professional mix (Master + Limiter, Music + LowPass ducking, Ambience, SFX)
##   with persistent user volume & mute settings in user://sector_zero_audio.cfg.
## - Dual-deck smooth Music crossfader (~1.8s) with automatic scene detection, dynamic Boss
##   Music Override, and tasteful low-pass ducking during Pause Menu / Dialogue.
## - Context-aware dual-deck Environmental Ambience crossfader (~1.4s): City Rain outdoors,
##   Underground Hum when player.y < -2.5, Spire Facility inside Syndicate Spire, and Eden
##   Nature inside Verdant Sanctuary.
## - Elevated 4-car Metro train pass-by Doppler rumble cue with proximity detection & cooldown.
## - Pooled SFX playback with ±6% pitch jitter and surface-aware footstep material selection.

signal audio_settings_changed
signal music_track_changed(track_id: String)
signal ambience_track_changed(ambience_id: String)
signal sfx_played(sfx_id: String, volume_db: float, bus_name: String)

const AUDIO_CFG_PATH: String = "user://sector_zero_audio.cfg"
const HEADLESS_AUDIO_CFG_PATH: String = "user://sector_zero_audio_headless_test.cfg"

const BUS_NAMES: Array[String] = ["Master", "Music", "Ambience", "SFX"]
const DEFAULT_VOLUMES: Dictionary = {
	"Master": 0.88,
	"Music": 0.78,
	"Ambience": 0.78,
	"SFX": 0.85,
}

const MUSIC_CROSSFADE_SEC: float = 1.8
const AMBIENCE_CROSSFADE_SEC: float = 1.4
const MUSIC_BASE_DB: float = -8.0
const AMBIENCE_BASE_DB: float = -14.5
const SILENCE_DB: float = -80.0
const DUCK_CUTOFF_HZ: float = 1150.0
const NORMAL_CUTOFF_HZ: float = 18500.0
const DUCK_GAIN_DB: float = -4.0

const FOOTSTEP_MIN_COOLDOWN_SEC: float = 0.30
const FOOTSTEP_DEFAULT_DB: float = -16.5
const FOOTSTEP_MAX_DB: float = -15.0
const FOOTSTEP_MIN_DB: float = -18.5
const SFX_DEDUPE_WINDOW_SEC: float = 0.045

const METRO_PASSBY_RANGE_X: float = 28.0
const METRO_PASSBY_COOLDOWN_SEC: float = 7.5

const MUSIC_TRACKS: Dictionary = {
	"sector04_noir": "res://assets/audio/music/ost_sector04_noir.wav",
	"district07_slums": "res://assets/audio/music/ost_district07_slums.wav",
	"spire_scifi": "res://assets/audio/music/ost_spire_scifi.wav",
	"eden_sanctuary": "res://assets/audio/music/ost_eden_sanctuary.wav",
	"boss_combat": "res://assets/audio/music/ost_boss_combat.wav",
	"prologue_tension": "res://assets/audio/music/bgm_prologue_tension.wav",
	"prologue_escape": "res://assets/audio/music/bgm_prologue_escape.wav",
}

const AMBIENCE_TRACKS: Dictionary = {
	"city_rain": "res://assets/audio/ambience/amb_city_rain.wav",
	"underground_hum": "res://assets/audio/ambience/amb_underground_hum.wav",
	"spire_facility": "res://assets/audio/ambience/amb_spire_facility.wav",
	"eden_nature": "res://assets/audio/ambience/amb_eden_nature.wav",
}

const SFX_PATHS: Dictionary = {
	"step_wet_1": "res://assets/audio/sfx/sfx_step_wet_1.wav",
	"step_wet_2": "res://assets/audio/sfx/sfx_step_wet_2.wav",
	"step_wet_3": "res://assets/audio/sfx/sfx_step_wet_3.wav",
	"step_metal_1": "res://assets/audio/sfx/sfx_step_metal_1.wav",
	"step_metal_2": "res://assets/audio/sfx/sfx_step_metal_2.wav",
	"step_metal_3": "res://assets/audio/sfx/sfx_step_metal_3.wav",
	"step_nature_1": "res://assets/audio/sfx/sfx_step_nature_1.wav",
	"step_nature_2": "res://assets/audio/sfx/sfx_step_nature_2.wav",
	"step_nature_3": "res://assets/audio/sfx/sfx_step_nature_3.wav",
	"melee_swing": "res://assets/audio/sfx/sfx_melee_swing.wav",
	"melee_swing_light": "res://assets/audio/sfx/sfx_melee_swing_light.wav",
	"melee_swing_heavy": "res://assets/audio/sfx/sfx_melee_swing_heavy.wav",
	"uppercut_whoosh": "res://assets/audio/sfx/sfx_uppercut_whoosh.wav",
	"kick_whoosh": "res://assets/audio/sfx/sfx_kick_whoosh.wav",
	"kick_high_whoosh": "res://assets/audio/sfx/sfx_kick_high_whoosh.wav",
	"sweep_scrape": "res://assets/audio/sfx/sfx_sweep_scrape.wav",
	"melee_hit": "res://assets/audio/sfx/sfx_melee_hit.wav",
	"melee_hit_light": "res://assets/audio/sfx/sfx_melee_hit_light.wav",
	"melee_hit_heavy": "res://assets/audio/sfx/sfx_melee_hit_heavy.wav",
	"kick_hit": "res://assets/audio/sfx/sfx_kick_hit.wav",
	"sweep_trip_hit": "res://assets/audio/sfx/sfx_sweep_trip_hit.wav",
	"guard_block": "res://assets/audio/sfx/sfx_guard_block.wav",
	"guard_break": "res://assets/audio/sfx/sfx_guard_break.wav",
	"combat_step_scuff": "res://assets/audio/sfx/sfx_combat_step_scuff.wav",
	"land_thud": "res://assets/audio/sfx/sfx_land_thud.wav",
	"telegraph_gold": "res://assets/audio/sfx/sfx_telegraph_gold.wav",
	"telegraph_red": "res://assets/audio/sfx/sfx_telegraph_red.wav",
	"parry_clang": "res://assets/audio/sfx/sfx_parry_clang.wav",
	"dive_dodge": "res://assets/audio/sfx/sfx_dive_dodge.wav",
	"gun_fire": "res://assets/audio/sfx/sfx_gun_fire.wav",
	"enemy_stagger": "res://assets/audio/sfx/sfx_enemy_stagger.wav",
	"boss_defeat": "res://assets/audio/sfx/sfx_boss_defeat.wav",
	"player_hurt": "res://assets/audio/sfx/sfx_player_hurt.wav",
	"metro_passby": "res://assets/audio/sfx/sfx_metro_passby.wav",
	"blast_gate_open": "res://assets/audio/sfx/sfx_blast_gate_open.wav",
	"hack_pulse": "res://assets/audio/sfx/sfx_hack_pulse.wav",
	"ui_click": "res://assets/audio/sfx/sfx_ui_click.wav",
	"ui_chime": "res://assets/audio/sfx/sfx_ui_chime.wav",
	"craft_build": "res://assets/audio/sfx/sfx_craft_build.wav",
	"med_stim": "res://assets/audio/sfx/sfx_med_stim.wav",
	"metro_chime": "res://assets/audio/sfx/sfx_metro_chime.wav",
	"eden_chime": "res://assets/audio/sfx/sfx_eden_chime.wav",
	"loot_pickup": "res://assets/audio/sfx/sfx_loot_pickup.wav",
	"wheat_rustle": "res://assets/audio/sfx/sfx_wheat_rustle.wav",
	"pod_glass_crack": "res://assets/audio/sfx/sfx_pod_glass_crack.wav",
	"pod_glass_shatter": "res://assets/audio/sfx/sfx_pod_glass_shatter.wav",
	"neural_purge_shock": "res://assets/audio/sfx/sfx_neural_purge_shock.wav",
	"power_blackout": "res://assets/audio/sfx/sfx_power_blackout.wav",
}

var _cfg_path_override: String = ""
var _bus_volumes: Dictionary = DEFAULT_VOLUMES.duplicate(true)
var _muted: bool = false

var _stream_cache: Dictionary = {}
var _music_decks: Array[AudioStreamPlayer] = []
var _music_active_deck: int = 0
var _music_weights: Array[float] = [0.0, 0.0]
var _current_music_id: String = ""

var _amb_decks: Array[AudioStreamPlayer] = []
var _amb_deck_ids: Array[String] = ["", ""]
var _amb_active_deck: int = 0
var _amb_weights: Array[float] = [0.0, 0.0]
var _current_ambience_id: String = ""
var _menu_ambience_override: String = ""
var _rain_bunker_muffle: float = 0.0

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _footstep_player: AudioStreamPlayer = null
var _wheat_rustle_player: AudioStreamPlayer = null
var _wheat_rustle_level: float = 0.0
var _wheat_rustle_burst: float = 0.0
var _wheat_stride_pulse: float = 0.0
var _wheat_rustle_vol_db: float = SILENCE_DB
var _wheat_rustle_pitch: float = 1.0
var _footstep_cooldown_timer: float = 0.0
var _last_step_variant: int = 0
var _sfx_last_trigger_sec: Dictionary = {}
var _procedural_sfx_cache: Dictionary = {}
var _audio_clock_sec: float = 0.0
var _telemetry_enabled: bool = false
var _telemetry_events: Array[Dictionary] = []

var _last_scene_path: String = ""
var _prologue_audio_mode: String = ""
var _boss_combat_active: bool = false
var _active_boss_name: String = ""
var _duck_amount: float = 0.0
var _metro_passby_cooldown: float = 0.0
var _configured_train_rumbles: Dictionary = {}
var _cached_player: Node3D = null
var _cached_metro_trains: Array[Node3D] = []
var _metro_cache_refresh_timer: float = 0.0
var _metro_poll_timer: float = 0.0
var _context_sync_timer: float = 0.0
var _music_lpf_cache: AudioEffectLowPassFilter = null
var _amb_lpf_cache: AudioEffectLowPassFilter = null
var _last_amb_lpf_hz: float = -1.0

const AUDIO_CONTEXT_POLL_SEC: float = 0.10
const METRO_POLL_INTERVAL_SEC: float = 0.125
const METRO_GROUP_REFRESH_SEC: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_resolve_cfg_path_override()
	_ensure_audio_buses()
	_build_players()
	load_audio_settings()
	_connect_game_signals()
	call_deferred("_sync_scene_audio_context")


func _resolve_cfg_path_override() -> void:
	if not _cfg_path_override.is_empty():
		return
	var env_path := OS.get_environment("SECTOR_ZERO_AUDIO_CFG_PATH").strip_edges()
	if not env_path.is_empty():
		_cfg_path_override = env_path
		return
	for arg in OS.get_cmdline_user_args():
		if arg == "--isolated-save":
			_cfg_path_override = HEADLESS_AUDIO_CFG_PATH
			return
	if DisplayServer.get_name() == "headless" and OS.get_environment("SECTOR_ZERO_ALLOW_LIVE_AUDIO_CFG") != "1":
		_cfg_path_override = HEADLESS_AUDIO_CFG_PATH


func get_active_config_path() -> String:
	return _cfg_path_override if not _cfg_path_override.is_empty() else AUDIO_CFG_PATH


func set_config_path_override(path: String) -> void:
	_cfg_path_override = path


func _ensure_audio_buses() -> void:
	# default_bus_layout.tres configures Master, Music, Ambience, SFX.
	# Ensure every required bus exists even if a minimal test scene runs without the layout.
	for bus_name in BUS_NAMES:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			if bus_name != "Master":
				AudioServer.set_bus_send(idx, "Master")

	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx != -1:
		var has_eq := false
		var has_lim := false
		for i in range(AudioServer.get_bus_effect_count(master_idx)):
			var eff := AudioServer.get_bus_effect(master_idx, i)
			if eff is AudioEffectEQ6:
				has_eq = true
			elif eff is AudioEffectLimiter:
				has_lim = true
		if not has_eq:
			var eq := AudioEffectEQ6.new()
			eq.set("band_db/3200_hz", -1.2)
			eq.set("band_db/10000_hz", -3.5)
			AudioServer.add_bus_effect(master_idx, eq, 0)
		if not has_lim:
			var lim := AudioEffectLimiter.new()
			lim.ceiling_db = -0.5
			lim.threshold_db = -1.5
			lim.soft_clip_db = 2.0
			AudioServer.add_bus_effect(master_idx, lim)

	var music_idx := AudioServer.get_bus_index("Music")
	if music_idx != -1 and _find_music_lowpass() == null:
		var lpf := AudioEffectLowPassFilter.new()
		lpf.cutoff_hz = NORMAL_CUTOFF_HZ
		lpf.resonance = 0.50
		AudioServer.add_bus_effect(music_idx, lpf)

	var amb_idx := AudioServer.get_bus_index("Ambience")
	if amb_idx != -1 and _find_ambience_lowpass() == null:
		var amb_lpf := AudioEffectLowPassFilter.new()
		amb_lpf.cutoff_hz = NORMAL_CUTOFF_HZ
		amb_lpf.resonance = 0.50
		AudioServer.add_bus_effect(amb_idx, amb_lpf)


func _find_music_lowpass() -> AudioEffectLowPassFilter:
	if _music_lpf_cache != null:
		return _music_lpf_cache
	var music_idx := AudioServer.get_bus_index("Music")
	if music_idx == -1:
		return null
	var count := AudioServer.get_bus_effect_count(music_idx)
	for i in range(count):
		var eff := AudioServer.get_bus_effect(music_idx, i)
		if eff is AudioEffectLowPassFilter:
			_music_lpf_cache = eff as AudioEffectLowPassFilter
			return _music_lpf_cache
	return null


func _find_ambience_lowpass() -> AudioEffectLowPassFilter:
	if _amb_lpf_cache != null:
		return _amb_lpf_cache
	var amb_idx := AudioServer.get_bus_index("Ambience")
	if amb_idx == -1:
		return null
	var count := AudioServer.get_bus_effect_count(amb_idx)
	for i in range(count):
		var eff := AudioServer.get_bus_effect(amb_idx, i)
		if eff is AudioEffectLowPassFilter:
			_amb_lpf_cache = eff as AudioEffectLowPassFilter
			return _amb_lpf_cache
	return null


func _get_cached_player() -> Node3D:
	if _cached_player != null and is_instance_valid(_cached_player) and _cached_player.is_inside_tree():
		return _cached_player
	_cached_player = null
	if get_tree() != null:
		_cached_player = get_tree().get_first_node_in_group("player") as Node3D
	return _cached_player


func _build_players() -> void:
	for i in range(2):
		var mp := AudioStreamPlayer.new()
		mp.name = "MusicDeck_%d" % i
		mp.bus = "Music"
		mp.volume_db = SILENCE_DB
		mp.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(mp)
		_music_decks.append(mp)

		var ap := AudioStreamPlayer.new()
		ap.name = "AmbienceDeck_%d" % i
		ap.bus = "Ambience"
		ap.volume_db = SILENCE_DB
		ap.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(ap)
		_amb_decks.append(ap)

	for i in range(12):
		var sp := AudioStreamPlayer.new()
		sp.name = "SfxVoice_%d" % i
		sp.bus = "SFX"
		sp.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(sp)
		_sfx_pool.append(sp)

	# Dedicated single footstep voice so footsteps NEVER stack or overlap
	_footstep_player = AudioStreamPlayer.new()
	_footstep_player.name = "FootstepVoice"
	_footstep_player.bus = "SFX"
	_footstep_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_footstep_player)

	# Dedicated velocity-scaled looping voice for walking/sprinting through tall golden wheat
	_wheat_rustle_player = AudioStreamPlayer.new()
	_wheat_rustle_player.name = "WheatRustleLoopVoice"
	_wheat_rustle_player.bus = "SFX"
	_wheat_rustle_player.volume_db = SILENCE_DB
	_wheat_rustle_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_wheat_rustle_player)


func _connect_game_signals() -> void:
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		if gs.has_signal("boss_status_changed") and not gs.is_connected("boss_status_changed", _on_boss_status_changed):
			gs.connect("boss_status_changed", _on_boss_status_changed)


# ==============================================================================
# VOLUME & MUTE CONTROLS (PERSISTED TO user://sector_zero_audio.cfg)
# ==============================================================================

func get_bus_volume(bus_name: String) -> float:
	return clampf(float(_bus_volumes.get(bus_name, DEFAULT_VOLUMES.get(bus_name, 0.8))), 0.0, 1.0)


func set_bus_volume(bus_name: String, linear_val: float, persist: bool = true) -> void:
	if not BUS_NAMES.has(bus_name):
		return
	var clamped := clampf(linear_val, 0.0, 1.0)
	_bus_volumes[bus_name] = clamped
	_apply_bus_volume_to_server(bus_name, clamped)
	if persist:
		save_audio_settings()
	audio_settings_changed.emit()


func is_muted() -> bool:
	return _muted


func set_muted(muted_state: bool, persist: bool = true) -> void:
	_muted = muted_state
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx != -1:
		AudioServer.set_bus_mute(master_idx, _muted)
	if persist:
		save_audio_settings()
	audio_settings_changed.emit()


func toggle_mute(persist: bool = true) -> bool:
	set_muted(not _muted, persist)
	return _muted


func _apply_bus_volume_to_server(bus_name: String, linear_val: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var db := SILENCE_DB if linear_val <= 0.0005 else linear_to_db(linear_val)
	AudioServer.set_bus_volume_db(idx, db)


func save_audio_settings() -> bool:
	var cfg := ConfigFile.new()
	for bus_name in BUS_NAMES:
		cfg.set_value("audio", bus_name.to_lower(), get_bus_volume(bus_name))
	cfg.set_value("audio", "muted", _muted)
	return cfg.save(get_active_config_path()) == OK


func load_audio_settings() -> bool:
	var cfg := ConfigFile.new()
	var err := cfg.load(get_active_config_path())
	if err == OK:
		for bus_name in BUS_NAMES:
			var def_v := float(DEFAULT_VOLUMES.get(bus_name, 0.85))
			var v := clampf(float(cfg.get_value("audio", bus_name.to_lower(), def_v)), 0.0, 1.0)
			_bus_volumes[bus_name] = v
		_muted = bool(cfg.get_value("audio", "muted", false))
	else:
		_bus_volumes = DEFAULT_VOLUMES.duplicate(true)
		_muted = false

	for bus_name in BUS_NAMES:
		_apply_bus_volume_to_server(bus_name, get_bus_volume(bus_name))
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx != -1:
		AudioServer.set_bus_mute(master_idx, _muted)
	audio_settings_changed.emit()
	return err == OK


# ==============================================================================
# STREAM LOADING & LOOP SAFETY
# ==============================================================================

func _load_stream(res_path: String, expect_loop: bool) -> AudioStream:
	if _stream_cache.has(res_path):
		return _stream_cache[res_path] as AudioStream
	if not ResourceLoader.exists(res_path):
		return null
	var stream := ResourceLoader.load(res_path) as AudioStream
	if stream is AudioStreamWAV and expect_loop:
		var wav := stream as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			var bytes_per_sample := (2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1) * (2 if wav.stereo else 1)
			if bytes_per_sample > 0 and wav.data.size() > 0:
				wav.loop_begin = 0
				wav.loop_end = wav.data.size() / bytes_per_sample
	_stream_cache[res_path] = stream
	return stream


# ==============================================================================
# SCENE, BOSS, AMBIENCE, DUCKING & METRO PASS-BY TRACKING
# ==============================================================================

func _physics_process(delta: float) -> void:
	_audio_clock_sec += delta
	if _footstep_cooldown_timer > 0.0:
		_footstep_cooldown_timer = maxf(0.0, _footstep_cooldown_timer - delta)


func _process(delta: float) -> void:
	_context_sync_timer -= delta
	if _context_sync_timer <= 0.0:
		_context_sync_timer = AUDIO_CONTEXT_POLL_SEC
		_sync_scene_audio_context()
	_update_music_crossfade(delta)
	_update_ambience_crossfade(delta)
	_update_rain_bunker_muffle(delta)
	_update_modal_ducking(delta)
	_update_metro_train_passby(delta)
	_update_wheat_rustle(delta)


func set_telemetry_enabled(enabled: bool, clear_existing: bool = true) -> void:
	_telemetry_enabled = enabled
	if clear_existing:
		_telemetry_events.clear()


func get_telemetry_events() -> Array[Dictionary]:
	return _telemetry_events.duplicate(true)


func clear_telemetry_events() -> void:
	_telemetry_events.clear()


func reset_footstep_gate() -> void:
	_footstep_cooldown_timer = 0.0


func _get_active_scene_path() -> String:
	if get_tree() != null and get_tree().current_scene != null:
		var sp := get_tree().current_scene.scene_file_path
		if not sp.is_empty():
			return sp
	else:
		var boot_scene := str(ProjectSettings.get_setting("application/run/main_scene", ""))
		if boot_scene.to_lower().ends_with("intro.tscn"):
			return boot_scene
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null:
		return str(zm.get("current_zone_scene"))
	return "res://scenes/main.tscn"


func resolve_music_for_scene(scene_path: String, boss_active: bool = false) -> String:
	if boss_active:
		return "boss_combat"
	var p := scene_path.to_lower()
	if p.contains("prologue_lab"):
		if _prologue_audio_mode == "silence":
			return ""
		if _prologue_audio_mode == "escape":
			return "prologue_escape"
		return "prologue_tension"
	if p.contains("eden_sanctuary"):
		return "eden_sanctuary"
	if p.contains("syndicate_spire"):
		return "spire_scifi"
	if p.contains("district_07"):
		return "district07_slums"
	return "sector04_noir"


func resolve_ambience_for_context(scene_path: String, player_pos: Vector3) -> String:
	var p := scene_path.to_lower()
	if p.contains("prologue_lab"):
		if _prologue_audio_mode == "silence":
			return ""
		return "spire_facility"
	if p.contains("main_menu"):
		if not _menu_ambience_override.is_empty() and AMBIENCE_TRACKS.has(_menu_ambience_override):
			return _menu_ambience_override
		return "city_rain"
	if p.contains("eden_sanctuary"):
		return "eden_nature"
	if p.contains("syndicate_spire"):
		return "spire_facility"
	if p.contains("district_07"):
		return "underground_hum"
	var gs := get_node_or_null("/root/GameState")
	if gs != null and bool(gs.get("in_interior")):
		return "underground_hum"
	# Smoothly muffle outdoor rain while climbing down the ladder (Y < -1.0),
	# then crossfade into underground bunker hum once deep inside the tunnel (Y < -2.6).
	if player_pos.y < -2.6:
		return "underground_hum"
	# Phase 11E: Smoothly transition from city rain to golden-meadow breeze west of X = -38.0
	if player_pos.x < -38.0:
		return "eden_nature"
	return "city_rain"


func resolve_footstep_surface(scene_path: String, world_pos: Vector3) -> String:
	var p := scene_path.to_lower()
	if p.contains("eden_sanctuary"):
		return "nature"
	if p.contains("syndicate_spire") or p.contains("prologue_lab"):
		return "metal"
	if p.contains("district_07"):
		if world_pos.y >= 2.8:
			return "metal"
		return "nature"
	# Sector 04 (main.tscn)
	if world_pos.x < -30.0 and world_pos.y < 2.8:
		return "nature"
	if world_pos.y >= 2.8:
		return "metal"
	return "wet"


func get_current_music_id() -> String:
	return _current_music_id


func get_current_ambience_id() -> String:
	return _current_ambience_id


func is_boss_combat_active() -> bool:
	return _boss_combat_active


func set_boss_combat_active(active: bool, boss_name: String = "") -> void:
	_boss_combat_active = active
	_active_boss_name = boss_name if active else ""
	_sync_scene_audio_context()


func on_player_respawned() -> void:
	if _boss_combat_active:
		_boss_combat_active = false
		_active_boss_name = ""
		_sync_scene_audio_context()


func set_menu_ambience_override(amb_id: String) -> void:
	_menu_ambience_override = amb_id if AMBIENCE_TRACKS.has(amb_id) else ""
	_context_sync_timer = 0.0
	_sync_scene_audio_context()


func clear_menu_ambience_override() -> void:
	if not _menu_ambience_override.is_empty():
		_menu_ambience_override = ""
		_context_sync_timer = 0.0
		_sync_scene_audio_context()


func on_return_to_main_menu() -> void:
	_prologue_audio_mode = ""
	_boss_combat_active = false
	_active_boss_name = ""
	_rain_bunker_muffle = 0.0
	_wheat_rustle_level = 0.0
	_wheat_rustle_burst = 0.0
	_wheat_stride_pulse = 0.0
	_wheat_rustle_vol_db = SILENCE_DB
	if _wheat_rustle_player != null and _wheat_rustle_player.playing:
		_wheat_rustle_player.stop()
	if _footstep_player != null and _footstep_player.playing:
		_footstep_player.stop()
	_cached_player = null
	_cached_metro_trains.clear()
	_configured_train_rumbles.clear()
	_context_sync_timer = 0.0


func _on_boss_status_changed(active: bool, hp: float, _max_hp: float, boss_name: String) -> void:
	var engaged := active and hp > 0.0
	if engaged != _boss_combat_active:
		_boss_combat_active = engaged
		_active_boss_name = boss_name if engaged else ""
		_sync_scene_audio_context()


func set_prologue_audio_phase(mode: String, immediate: bool = false) -> void:
	## Switches prologue music/ambience phase: "tension", "escape", "silence", or "" (reset).
	_prologue_audio_mode = mode
	if mode == "silence":
		_hard_stop_music_and_ambience()
		return
	if mode == "escape":
		play_music("prologue_escape", immediate)
		return
	if mode == "tension":
		play_music("prologue_tension", immediate)
		return
	_context_sync_timer = 0.0
	_sync_scene_audio_context()


func get_prologue_audio_mode() -> String:
	return _prologue_audio_mode


func _hard_stop_music_and_ambience() -> void:
	_current_music_id = ""
	_current_ambience_id = ""
	for i in range(_music_decks.size()):
		_music_weights[i] = 0.0
		_music_decks[i].volume_db = SILENCE_DB
		if _music_decks[i].playing:
			_music_decks[i].stop()
	for i in range(_amb_decks.size()):
		_amb_weights[i] = 0.0
		_amb_deck_ids[i] = ""
		_amb_decks[i].volume_db = SILENCE_DB
		if _amb_decks[i].playing:
			_amb_decks[i].stop()


func _sync_scene_audio_context() -> void:
	var scene_path := _get_active_scene_path()
	if not scene_path.to_lower().contains("main_menu") and not _menu_ambience_override.is_empty():
		_menu_ambience_override = ""
	if scene_path != _last_scene_path:
		_last_scene_path = scene_path
		if not scene_path.to_lower().contains("prologue_lab"):
			_prologue_audio_mode = ""
		_boss_combat_active = false
		_active_boss_name = ""
		_configured_train_rumbles.clear()
		_cached_player = null
		_cached_metro_trains.clear()
		_metro_cache_refresh_timer = 0.0
		_metro_poll_timer = 0.0
		_metro_passby_cooldown = 1.5

	# Keep background music & city ambience silent during the launch intro sequence
	# so the MIEX synth hum and intro video audio play cleanly without overlap.
	if scene_path.to_lower().ends_with("/intro.tscn") or scene_path.to_lower().ends_with("intro.tscn"):
		if not _current_music_id.is_empty() or not _current_ambience_id.is_empty():
			_hard_stop_music_and_ambience()
		return

	var desired_music := resolve_music_for_scene(scene_path, _boss_combat_active)
	if desired_music.is_empty():
		if not _current_music_id.is_empty():
			_current_music_id = ""
			for i in range(_music_decks.size()):
				_music_weights[i] = 0.0
				_music_decks[i].volume_db = SILENCE_DB
				if _music_decks[i].playing:
					_music_decks[i].stop()
	elif desired_music != _current_music_id:
		play_music(desired_music)

	var player_pos := Vector3.ZERO
	var pl := _get_cached_player()
	if pl != null:
		player_pos = pl.global_position

	var desired_amb := resolve_ambience_for_context(scene_path, player_pos)
	if desired_amb.is_empty():
		if not _current_ambience_id.is_empty():
			_current_ambience_id = ""
			for i in range(_amb_decks.size()):
				_amb_weights[i] = 0.0
				_amb_deck_ids[i] = ""
				_amb_decks[i].volume_db = SILENCE_DB
				if _amb_decks[i].playing:
					_amb_decks[i].stop()
	elif desired_amb != _current_ambience_id:
		play_ambience(desired_amb)
	elif DisplayServer.get_name() != "headless" and _amb_decks.size() > _amb_active_deck:
		var active_amb := _amb_decks[_amb_active_deck]
		if active_amb != null and active_amb.stream != null and not active_amb.playing:
			active_amb.play()


func play_music(track_id: String, immediate: bool = false) -> bool:
	if not MUSIC_TRACKS.has(track_id):
		return false
	if track_id == _current_music_id and not immediate:
		return true
	var stream := _load_stream(str(MUSIC_TRACKS[track_id]), true)
	if stream == null:
		return false

	_current_music_id = track_id
	var next_deck := 1 - _music_active_deck
	_music_active_deck = next_deck
	var player := _music_decks[next_deck]
	player.stream = stream

	if immediate:
		_music_weights[next_deck] = 1.0
		_music_weights[1 - next_deck] = 0.0
		if _music_decks[1 - next_deck].playing:
			_music_decks[1 - next_deck].stop()
	else:
		_music_weights[next_deck] = 0.001

	if DisplayServer.get_name() != "headless":
		player.play()
	_apply_music_deck_volumes()
	music_track_changed.emit(track_id)
	return true


func play_ambience(amb_id: String, immediate: bool = false) -> bool:
	if not AMBIENCE_TRACKS.has(amb_id):
		return false
	if amb_id == _current_ambience_id and not immediate:
		return true
	var stream := _load_stream(str(AMBIENCE_TRACKS[amb_id]), true)
	if stream == null:
		return false

	_current_ambience_id = amb_id
	var next_deck := 1 - _amb_active_deck
	_amb_active_deck = next_deck
	_amb_deck_ids[next_deck] = amb_id
	var player := _amb_decks[next_deck]
	player.stream = stream

	if immediate:
		_amb_weights[next_deck] = 1.0
		_amb_weights[1 - next_deck] = 0.0
		if _amb_decks[1 - next_deck].playing:
			_amb_decks[1 - next_deck].stop()
	else:
		_amb_weights[next_deck] = 0.001

	if DisplayServer.get_name() != "headless":
		player.play()
	_apply_ambience_deck_volumes()
	ambience_track_changed.emit(amb_id)
	return true


func _update_music_crossfade(delta: float) -> void:
	var step := delta / maxf(MUSIC_CROSSFADE_SEC, 0.05)
	var changed := false
	for i in range(2):
		var target := 1.0 if i == _music_active_deck else 0.0
		if not is_equal_approx(_music_weights[i], target):
			_music_weights[i] = move_toward(_music_weights[i], target, step)
			changed = true
			if target == 0.0 and _music_weights[i] <= 0.001 and _music_decks[i].playing:
				_music_decks[i].stop()
	if changed:
		_apply_music_deck_volumes()


func _apply_music_deck_volumes() -> void:
	var duck_db := _duck_amount * DUCK_GAIN_DB
	for i in range(2):
		var w := clampf(_music_weights[i], 0.0, 1.0)
		if w <= 0.0005:
			_music_decks[i].volume_db = SILENCE_DB
		else:
			# Smooth equal-power gain curve for seamless musical crossfade
			var gain := sqrt(w)
			_music_decks[i].volume_db = MUSIC_BASE_DB + duck_db + linear_to_db(gain)


func _update_ambience_crossfade(delta: float) -> void:
	var step := delta / maxf(AMBIENCE_CROSSFADE_SEC, 0.05)
	var changed := false
	for i in range(2):
		var target := 1.0 if i == _amb_active_deck else 0.0
		if not is_equal_approx(_amb_weights[i], target):
			_amb_weights[i] = move_toward(_amb_weights[i], target, step)
			changed = true
			if target == 0.0 and _amb_weights[i] <= 0.001 and _amb_decks[i].playing:
				_amb_decks[i].stop()
	if changed:
		_apply_ambience_deck_volumes()


func get_rain_bunker_muffle() -> float:
	return _rain_bunker_muffle


func get_ambience_rain_attenuation_db() -> float:
	return -10.5 * _rain_bunker_muffle


func _update_rain_bunker_muffle(delta: float) -> void:
	var target_muffle := 0.0
	var scene_path := _last_scene_path.to_lower() if not _last_scene_path.is_empty() else _get_active_scene_path().to_lower()
	if scene_path.ends_with("main.tscn"):
		var pl := _get_cached_player()
		if pl != null:
			var py := pl.global_position.y
			if py < -1.0:
				target_muffle = clampf((-1.0 - py) / 2.6, 0.0, 1.0)
	var next_muffle := lerpf(_rain_bunker_muffle, target_muffle, 1.0 - exp(-5.5 * delta))
	if absf(next_muffle - target_muffle) < 0.002:
		next_muffle = target_muffle
	var changed := not is_equal_approx(next_muffle, _rain_bunker_muffle)
	_rain_bunker_muffle = next_muffle

	var amb_lpf := _find_ambience_lowpass()
	if amb_lpf != null:
		# Apply low-pass muffling only while city_rain is contributing to the ambience mix
		var rain_weight := 0.0
		for i in range(2):
			if _amb_deck_ids[i] == "city_rain":
				rain_weight = maxf(rain_weight, _amb_weights[i])
		var lpf_amt := _rain_bunker_muffle * rain_weight
		var next_hz := exp(lerpf(log(NORMAL_CUTOFF_HZ), log(1050.0), lpf_amt))
		if absf(next_hz - _last_amb_lpf_hz) > 1.0:
			amb_lpf.cutoff_hz = next_hz
			_last_amb_lpf_hz = next_hz
	if changed:
		_apply_ambience_deck_volumes()


func _apply_ambience_deck_volumes() -> void:
	var rain_atten_db := get_ambience_rain_attenuation_db()
	for i in range(2):
		var w := clampf(_amb_weights[i], 0.0, 1.0)
		if w <= 0.0005:
			_amb_decks[i].volume_db = SILENCE_DB
		else:
			var extra_db := rain_atten_db if _amb_deck_ids[i] == "city_rain" else 0.0
			_amb_decks[i].volume_db = AMBIENCE_BASE_DB + extra_db + linear_to_db(sqrt(w))


func _update_modal_ducking(delta: float) -> void:
	var gs := get_node_or_null("/root/GameState")
	var should_duck := false
	if gs != null and gs.has_method("is_modal_open"):
		should_duck = bool(gs.call("is_modal_open", "pause_menu")) or bool(gs.call("is_modal_open", "dialogue"))
	var target := 1.0 if should_duck else 0.0
	if not is_equal_approx(_duck_amount, target):
		_duck_amount = move_toward(_duck_amount, target, delta * 4.5)
		var lpf := _find_music_lowpass()
		if lpf != null:
			# Exponential frequency interpolation sounds smooth to human hearing
			lpf.cutoff_hz = exp(lerpf(log(NORMAL_CUTOFF_HZ), log(DUCK_CUTOFF_HZ), _duck_amount))
		_apply_music_deck_volumes()


func _refresh_metro_trains_cache() -> void:
	_cached_metro_trains.clear()
	if get_tree() == null:
		return
	for tr_node in get_tree().get_nodes_in_group("articulated_metro_trains"):
		var tr := tr_node as Node3D
		if tr == null or not is_instance_valid(tr):
			continue
		_cached_metro_trains.append(tr)
		var iid := tr.get_instance_id()
		if not _configured_train_rumbles.has(iid):
			_configured_train_rumbles[iid] = true
			var r3d := tr.get_node_or_null("MetroRailRumble") as AudioStreamPlayer3D
			if r3d != null:
				r3d.bus = "Ambience"
				r3d.volume_db = minf(r3d.volume_db, -24.0)


func _update_metro_train_passby(delta: float) -> void:
	if _metro_passby_cooldown > 0.0:
		_metro_passby_cooldown = maxf(0.0, _metro_passby_cooldown - delta)
	_metro_cache_refresh_timer -= delta
	if _metro_cache_refresh_timer <= 0.0:
		_metro_cache_refresh_timer = METRO_GROUP_REFRESH_SEC
		_refresh_metro_trains_cache()
	if _cached_metro_trains.is_empty():
		return
	if _metro_passby_cooldown > 0.0:
		return

	_metro_poll_timer -= delta
	if _metro_poll_timer > 0.0:
		return
	_metro_poll_timer = METRO_POLL_INTERVAL_SEC

	# Only play elevated train passby when player is outdoors (not deep underground)
	var pl := _get_cached_player()
	if pl != null and pl.global_position.y < -2.5:
		return

	var cam_x := 0.0
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	if cam != null and is_instance_valid(cam):
		cam_x = cam.global_position.x
	elif pl != null:
		cam_x = pl.global_position.x
	else:
		return

	for tr in _cached_metro_trains:
		if tr == null or not is_instance_valid(tr) or not tr.is_inside_tree() or not tr.visible:
			continue
		if absf(tr.global_position.x - cam_x) < METRO_PASSBY_RANGE_X:
			_metro_passby_cooldown = METRO_PASSBY_COOLDOWN_SEC
			play_sfx("metro_passby", -9.5, 0.05, 1.0, "Ambience")
			break


# ==============================================================================
# POOLED SFX & SURFACE-AWARE FOOTSTEPS
# ==============================================================================

func play_sfx(
	sfx_id: String,
	volume_db: float = -3.5,
	pitch_jitter: float = 0.06,
	base_pitch: float = 1.0,
	bus_override: String = "SFX"
) -> bool:
	if not SFX_PATHS.has(sfx_id):
		return false
	# Prevent duplicate simultaneous triggers of the exact same cue within 45ms
	var prev_t: float = float(_sfx_last_trigger_sec.get(sfx_id, -999.0))
	if (_audio_clock_sec - prev_t) < SFX_DEDUPE_WINDOW_SEC:
		return false
	var stream := _load_stream(str(SFX_PATHS[sfx_id]), false)
	if stream == null:
		return false
	_sfx_last_trigger_sec[sfx_id] = _audio_clock_sec

	var resolved_bus := bus_override if AudioServer.get_bus_index(bus_override) != -1 else "SFX"
	if _telemetry_enabled:
		_telemetry_events.append({
			"sfx_id": sfx_id,
			"volume_db": volume_db,
			"bus": resolved_bus,
			"time": _audio_clock_sec,
		})
	sfx_played.emit(sfx_id, volume_db, resolved_bus)

	if DisplayServer.get_name() == "headless":
		return true

	var voice: AudioStreamPlayer = null
	for v in _sfx_pool:
		if not v.playing:
			voice = v
			break
	if voice == null:
		voice = _sfx_pool[_sfx_cursor % _sfx_pool.size()]
		_sfx_cursor += 1

	voice.bus = resolved_bus
	voice.stream = stream
	voice.volume_db = volume_db
	var jitter := randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	voice.pitch_scale = clampf(base_pitch * jitter, 0.5, 2.0)
	voice.play()
	return true


func play_footstep(world_pos: Vector3, scene_path: String = "", volume_db: float = FOOTSTEP_DEFAULT_DB) -> String:
	# Hard stride cooldown gate (>= 0.30s) prevents frame-spam or seam jitter bursts
	if _footstep_cooldown_timer > 0.0:
		return ""
	var sp := scene_path if not scene_path.is_empty() else _get_active_scene_path()
	var surface := resolve_footstep_surface(sp, world_pos)
	var idx := randi_range(1, 3)
	if idx == _last_step_variant:
		idx = (idx % 3) + 1
	_last_step_variant = idx
	var sfx_id := "step_%s_%d" % [surface, idx]
	if not SFX_PATHS.has(sfx_id):
		return ""
	var stream := _load_stream(str(SFX_PATHS[sfx_id]), false)
	if stream == null:
		return ""

	var clamped_db := clampf(volume_db, FOOTSTEP_MIN_DB, FOOTSTEP_MAX_DB)
	_footstep_cooldown_timer = FOOTSTEP_MIN_COOLDOWN_SEC
	if _telemetry_enabled:
		_telemetry_events.append({
			"sfx_id": sfx_id,
			"volume_db": clamped_db,
			"bus": "SFX",
			"time": _audio_clock_sec,
		})
	sfx_played.emit(sfx_id, clamped_db, "SFX")

	if DisplayServer.get_name() == "headless":
		return surface

	if _footstep_player != null:
		# Single dedicated voice: stop any previous step tail so footsteps never stack
		if _footstep_player.playing:
			_footstep_player.stop()
		_footstep_player.bus = "SFX"
		_footstep_player.stream = stream
		_footstep_player.volume_db = clamped_db
		_footstep_player.pitch_scale = clampf(randf_range(0.94, 1.06), 0.5, 2.0)
		_footstep_player.play()
	return surface


func get_all_audio_asset_paths() -> Array[String]:
	var paths: Array[String] = []
	for p in MUSIC_TRACKS.values():
		paths.append(str(p))
	for p in AMBIENCE_TRACKS.values():
		paths.append(str(p))
	for p in SFX_PATHS.values():
		paths.append(str(p))
	return paths


# ==============================================================================
# DYNAMIC VELOCITY-SCALED GOLDEN WHEAT RUSTLING AUDIO (OUTSKIRTS FARMLAND)
# ==============================================================================

func trigger_wheat_rustle_burst(strength: float = 0.70) -> void:
	_wheat_rustle_burst = clampf(maxf(_wheat_rustle_burst, strength), 0.0, 1.0)


func notify_wheat_footstep_brush(horiz_speed: float = 4.0) -> void:
	## Ties subtle dry-grass brush swells directly to Vex's footstep cadence!
	var cadence_t := clampf((horiz_speed - 0.8) / 6.2, 0.25, 1.0)
	_wheat_stride_pulse = clampf(maxf(_wheat_stride_pulse, 0.52 + 0.48 * cadence_t), 0.0, 1.0)


func get_wheat_rustle_level() -> float:
	return _wheat_rustle_level


func get_wheat_rustle_volume_db() -> float:
	return _wheat_rustle_vol_db


func get_wheat_rustle_pitch() -> float:
	return _wheat_rustle_pitch


func is_wheat_rustle_audible() -> bool:
	return _wheat_rustle_level > 0.02 and _wheat_rustle_vol_db > -59.0


func _update_wheat_rustle(delta: float) -> void:
	if _wheat_rustle_burst > 0.0:
		_wheat_rustle_burst = maxf(0.0, _wheat_rustle_burst - delta * 6.5)
	if _wheat_stride_pulse > 0.0:
		_wheat_stride_pulse = maxf(0.0, _wheat_stride_pulse - delta * 5.2)

	var in_wheat := false
	var horiz_speed := 0.0
	var gs := get_node_or_null("/root/GameState")
	var ui_open := gs != null and gs.has_method("is_ui_open") and bool(gs.call("is_ui_open"))
	var in_interior := gs != null and bool(gs.get("in_interior"))
	var scene_path := _last_scene_path.to_lower() if not _last_scene_path.is_empty() else _get_active_scene_path().to_lower()
	if not ui_open and not in_interior and scene_path.ends_with("main.tscn"):
		var pl := _get_cached_player()
		if pl != null:
			var pos := pl.global_position
			if pos.x < -38.0 and pos.y < 0.8 and pos.y > -1.5:
				in_wheat = true
				if pl is CharacterBody3D:
					var vel := (pl as CharacterBody3D).velocity
					horiz_speed = Vector2(vel.x, vel.z).length()

	var target_level := 0.0
	if in_wheat:
		var motion_t := 0.0
		if horiz_speed >= 0.25:
			motion_t = clampf((horiz_speed - 0.15) / 6.8, 0.0, 1.0)
			# Subtle rhythmic brush contour modulated by actual footstep cadence pulses
			var cadence_mod := 0.62 + 0.38 * _wheat_stride_pulse
			target_level = clampf(motion_t * cadence_mod + _wheat_rustle_burst * 0.45, 0.0, 1.0)
		elif _wheat_rustle_burst > 0.02:
			target_level = clampf(_wheat_rustle_burst * 0.55, 0.0, 0.85)
	else:
		_wheat_rustle_burst = 0.0
		_wheat_stride_pulse = 0.0

	# Fast clean fade-out to silent (-60 dB) within <= 0.15s of stopping!
	var rate := 12.0 if target_level > _wheat_rustle_level else 34.0
	_wheat_rustle_level = lerpf(_wheat_rustle_level, target_level, 1.0 - exp(-rate * delta))
	if _wheat_rustle_level < 0.012 and target_level <= 0.0:
		_wheat_rustle_level = 0.0

	if _wheat_rustle_level <= 0.015:
		_wheat_rustle_vol_db = -60.0
		_wheat_rustle_pitch = 0.96
		if _wheat_rustle_player != null:
			_wheat_rustle_player.volume_db = SILENCE_DB
			if _wheat_rustle_player.playing:
				_wheat_rustle_player.stop()
		return

	# Subtle, realistic dry-grass swish mix: -16.5 dB walking up to -11.0 dB MAX sprinting so music breathes cleanly!
	var base_t := clampf(_wheat_rustle_level, 0.0, 1.0)
	_wheat_rustle_vol_db = clampf(lerpf(-20.0, -11.0, pow(base_t, 0.80)), -60.0, -11.0)
	_wheat_rustle_pitch = lerpf(0.94, 1.12, base_t)

	if _wheat_rustle_player != null:
		_wheat_rustle_player.volume_db = _wheat_rustle_vol_db
		_wheat_rustle_player.pitch_scale = _wheat_rustle_pitch
		if DisplayServer.get_name() != "headless":
			if _wheat_rustle_player.stream == null:
				_wheat_rustle_player.stream = _load_stream(str(SFX_PATHS["wheat_rustle"]), true)
			if _wheat_rustle_player.stream != null and not _wheat_rustle_player.playing:
				_wheat_rustle_player.play()


# ==============================================================================
# PROCEDURAL IN-MEMORY GRAPPLE-SWING SFX (ZERO MODIFICATIONS TO assets/audio/**)
# ==============================================================================

func play_grapple_latch(volume_db: float = -4.5) -> bool:
	return _play_procedural_sfx("grapple_latch", volume_db, 0.05, 1.0)


func play_swing_whoosh(speed_ratio: float = 1.0, volume_db: float = -8.5) -> bool:
	var pitch := clampf(0.88 + clampf(speed_ratio, 0.0, 1.6) * 0.22, 0.80, 1.35)
	return _play_procedural_sfx("swing_whoosh", volume_db, 0.04, pitch)


func play_intro_miex_hum(volume_db: float = -7.5) -> bool:
	return _play_procedural_sfx("intro_miex_hum", volume_db, 0.0, 1.0)


func play_prologue_alarm_pulse(volume_db: float = -12.5) -> bool:
	return _play_procedural_sfx("prologue_alarm_pulse", volume_db, 0.02, 1.0)


func play_prologue_purge_surge(volume_db: float = -2.0) -> bool:
	if SFX_PATHS.has("neural_purge_shock") and play_sfx("neural_purge_shock", volume_db, 0.0, 1.0):
		return true
	return _play_procedural_sfx("prologue_purge_surge", volume_db, 0.0, 1.0)


func _play_procedural_sfx(
	sfx_id: String,
	volume_db: float = -5.0,
	pitch_jitter: float = 0.05,
	base_pitch: float = 1.0
) -> bool:
	var prev_t: float = float(_sfx_last_trigger_sec.get(sfx_id, -999.0))
	if (_audio_clock_sec - prev_t) < 0.08:
		return false
	var stream := _get_or_build_procedural_sfx(sfx_id)
	if stream == null:
		return false
	_sfx_last_trigger_sec[sfx_id] = _audio_clock_sec

	if _telemetry_enabled:
		_telemetry_events.append({
			"sfx_id": sfx_id,
			"volume_db": volume_db,
			"bus": "SFX",
			"time": _audio_clock_sec,
		})
	sfx_played.emit(sfx_id, volume_db, "SFX")

	if DisplayServer.get_name() == "headless":
		return true

	var voice: AudioStreamPlayer = null
	for v in _sfx_pool:
		if not v.playing:
			voice = v
			break
	if voice == null:
		voice = _sfx_pool[_sfx_cursor % _sfx_pool.size()]
		_sfx_cursor += 1
	voice.bus = "SFX"
	voice.stream = stream
	voice.volume_db = volume_db
	var jitter := randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter) if pitch_jitter > 0.0 else 1.0
	voice.pitch_scale = clampf(base_pitch * jitter, 0.5, 2.0)
	voice.play()
	return true


func _get_or_build_procedural_sfx(sfx_id: String) -> AudioStreamWAV:
	if _procedural_sfx_cache.has(sfx_id):
		return _procedural_sfx_cache[sfx_id] as AudioStreamWAV
	var stream: AudioStreamWAV = null
	if sfx_id == "grapple_latch":
		stream = _synth_grapple_latch_wav()
	elif sfx_id == "swing_whoosh":
		stream = _synth_swing_whoosh_wav()
	elif sfx_id == "intro_miex_hum":
		stream = _synth_intro_miex_hum_wav()
	elif sfx_id == "prologue_alarm_pulse":
		stream = _synth_prologue_alarm_pulse_wav()
	elif sfx_id == "prologue_purge_surge":
		stream = _synth_prologue_purge_surge_wav()
	if stream != null:
		_procedural_sfx_cache[sfx_id] = stream
	return stream


func _synth_grapple_latch_wav() -> AudioStreamWAV:
	var sample_rate := 22050
	var dur := 0.21
	var count := int(round(float(sample_rate) * dur))
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40721
	var phase_zip := 0.0
	var phase_clink1 := 0.0
	var phase_clink2 := 0.0
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(sample_rate)
		var env_zip := exp(-t * 22.0) * minf(1.0, t / 0.008)
		var zip_freq := lerpf(420.0, 1950.0, clampf(t / 0.085, 0.0, 1.0))
		phase_zip += TAU * zip_freq / float(sample_rate)
		var noise := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, noise, 0.28)
		var zip_sig := (sin(phase_zip) * 0.45 + (noise - lp) * 0.55) * env_zip

		# Metallic pulley hook magnetic clink at t = 0.048s
		var ct := t - 0.048
		var clink_sig := 0.0
		if ct >= 0.0:
			var c_env := exp(-ct * 28.0) * minf(1.0, ct / 0.0025)
			phase_clink1 += TAU * 1680.0 / float(sample_rate)
			phase_clink2 += TAU * 2890.0 / float(sample_rate)
			clink_sig = (sin(phase_clink1) * 0.62 + sin(phase_clink2) * 0.38) * c_env * 0.85

		var s := clampf((zip_sig * 0.65 + clink_sig) * 0.82, -1.0, 1.0)
		var v := int(round(s * 32767.0))
		pcm[i * 2] = v & 0xFF
		pcm[i * 2 + 1] = (v >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = pcm
	return wav


func _synth_swing_whoosh_wav() -> AudioStreamWAV:
	var sample_rate := 22050
	var dur := 0.30
	var count := int(round(float(sample_rate) * dur))
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90734
	var lp1 := 0.0
	var lp2 := 0.0
	var hp_prev := 0.0
	for i in range(count):
		var t := float(i) / float(sample_rate)
		var u := t / dur
		var env := sin(PI * clampf(u, 0.0, 1.0)) * pow(1.0 - u, 0.55)
		var n := rng.randf_range(-1.0, 1.0)
		var cutoff := lerpf(0.06, 0.24, sin(PI * clampf(u, 0.0, 1.0)))
		lp1 = lerpf(lp1, n, cutoff)
		lp2 = lerpf(lp2, lp1, cutoff * 0.85)
		var bp := lp2 - hp_prev * 0.72
		hp_prev = lerpf(hp_prev, lp2, 0.04)
		var s := clampf(bp * env * 2.2, -1.0, 1.0)
		var v := int(round(s * 32767.0))
		pcm[i * 2] = v & 0xFF
		pcm[i * 2 + 1] = (v >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = pcm
	return wav


func _synth_intro_miex_hum_wav() -> AudioStreamWAV:
	## Subtle, moody low cyberpunk analog synth hum (~1.45s) for the minimalist MIEX credit card.
	var sample_rate := 22050
	var dur := 1.45
	var count := int(round(float(sample_rate) * dur))
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var ph_sub := 0.0
	var ph_fifth := 0.0
	var ph_oct := 0.0
	var ph_detune := 0.0
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(sample_rate)
		var u := clampf(t / dur, 0.0, 1.0)
		var attack := clampf(t / 0.36, 0.0, 1.0)
		attack = attack * attack * (3.0 - 2.0 * attack)
		var release := 1.0
		if t > 0.88:
			var r_t := clampf((t - 0.88) / (dur - 0.88), 0.0, 1.0)
			release = 1.0 - (r_t * r_t * (3.0 - 2.0 * r_t))
		var env := attack * release

		# Slight subtle pitch drift for warm analog synth texture
		var drift := 1.0 + 0.0025 * sin(TAU * 0.9 * t)
		ph_sub += TAU * (55.0 * drift) / float(sample_rate)
		ph_fifth += TAU * (82.41 * drift) / float(sample_rate)
		ph_oct += TAU * (110.0 * drift) / float(sample_rate)
		ph_detune += TAU * (110.55 * drift) / float(sample_rate)

		var raw_sig := (
			sin(ph_sub) * 0.56
			+ sin(ph_fifth) * 0.22
			+ sin(ph_oct) * 0.14
			+ sin(ph_detune) * 0.12
		)
		# Gentle low-pass smoothing that opens slightly around mid-card
		var lpf_alpha := lerpf(0.08, 0.22, sin(PI * u))
		lp = lerpf(lp, raw_sig, lpf_alpha)
		var s := clampf(lp * env * 0.82, -1.0, 1.0)
		var v := int(round(s * 32767.0))
		pcm[i * 2] = v & 0xFF
		pcm[i * 2 + 1] = (v >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = pcm
	return wav


func _synth_prologue_alarm_pulse_wav() -> AudioStreamWAV:
	## Subtle deep electronic facility containment pulse (~0.75s, strictly non-speech).
	var sample_rate := 22050
	var dur := 0.75
	var count := int(round(float(sample_rate) * dur))
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var ph1 := 0.0
	var ph2 := 0.0
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(sample_rate)
		var u := clampf(t / dur, 0.0, 1.0)
		var env := sin(PI * u) * exp(-t * 1.45)
		var freq := lerpf(210.0, 148.0, u * u)
		ph1 += TAU * freq / float(sample_rate)
		ph2 += TAU * (freq * 1.5) / float(sample_rate)
		var raw := sin(ph1) * 0.68 + sin(ph2) * 0.22
		lp = lerpf(lp, raw, 0.16)
		var s := clampf(lp * env * 0.70, -1.0, 1.0)
		var v := int(round(s * 32767.0))
		pcm[i * 2] = v & 0xFF
		pcm[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = pcm
	return wav


func _synth_prologue_purge_surge_wav() -> AudioStreamWAV:
	## Fallback non-speech visceral sub-bass drop + static tear + power-down vacuum (~1.25s, zero laser chirp).
	var sample_rate := 22050
	var dur := 1.25
	var count := int(round(float(sample_rate) * dur))
	var pcm := PackedByteArray()
	pcm.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77319
	var ph_sub := 0.0
	var ph_hum := 0.0
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(sample_rate)
		var u := clampf(t / dur, 0.0, 1.0)
		var spike := exp(-t * 14.0) * minf(1.0, t / 0.004)
		var drop_env := exp(-t * 2.5) * (1.0 - smoothstep(0.78, 0.94, u))
		var sub_freq := 26.0 + 48.0 * exp(-t * 14.0)
		var hum_freq := lerpf(62.0, 28.0, pow(u, 1.5))
		ph_sub += TAU * sub_freq / float(sample_rate)
		ph_hum += TAU * hum_freq / float(sample_rate)
		var static_burst := rng.randf_range(-1.0, 1.0) * (spike * 0.55 + drop_env * 0.22)
		var raw := sin(ph_sub) * 0.65 * drop_env + sin(ph_hum) * 0.24 * drop_env + static_burst
		lp = lerpf(lp, raw, lerpf(0.38, 0.04, pow(u, 1.3)))
		var s := clampf(lp * 0.90, -1.0, 1.0)
		var v := int(round(s * 32767.0))
		pcm[i * 2] = v & 0xFF
		pcm[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	wav.data = pcm
	return wav
