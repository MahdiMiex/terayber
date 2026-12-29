class_name SyndicateSpireBuilder
extends Node3D

## Builds Act 3 standalone map — "SYNDICATE SPIRE & BIO-LAB" (~400m, X: -15 .. +385):
## Phase 11D Grand Sci-Fi Overhaul, 5-Sub-Zone Multi-Wing Expansion & Rotating Plasma Reactor Core:
## 1. Sub-Zone 1 (X: -15..+68): Panoramic Sky-Lift Arrival & Security Sterilization Atrium
##    - Illuminated SPIRE LIFT A3 vestibule (X=0, bidirectional return to District 07) & Metro Terminal (X=-8.5)
##    - Floor-to-ceiling armored holographic glass overlooking deep nocturnal mega-skyline (Z=-18..-120)
##    - Laser security turnstiles, floating Syndicate logo, Holo Director Vex Projector #1 (X=+42), Blast Gate #1 (X=+64)
## 2. Sub-Zone 2 (X: +68..+155): Lazarus Bio-Lab & Cryo-Containment Wing
##    - 7 illuminated Cryo-Pods with silhouettes & micro-bubbles, overhead robotic surgical arms
##    - Unobstructed high-mounted PROJECT LAZARUS header (X=+104, Y=5.25), Dr. Elena Vance whistleblower alcove (X=+104, Z=-2.55)
##    - Lazarus Bio-Archive Terminal (X=+126), flanking elevated catwalks & background lab staff (Z<=-2.75)
## 3. Sub-Zone 3 (X: +155..+242): Neural Server Spire & Elevated Laser-Bridge
##    - Quantum Server Monoliths, glass sky-bridge over glowing elevator abyss & cooling turbines
##    - Elevated tactical catwalks (Y=3.5), Neural Override Console (X=+206, unlocks Blast Gate #2), Blast Gate #2 (X=+238)
##    - Introduces Aegis Shieldbearer hard-light shield elites
## 4. Sub-Zone 4 (X: +242..+312): Aegis Tactical Gauntlet & Director's Observation Gallery
##    - Illuminated glass Aegis armor-display alcoves, Holographic City-Grid Tactical Table (Sector 04 + D07 conduits)
##    - Holo Director Vex Projector #2 (X=+262), Executive Lore Terminal (X=+280), Aegis Elite Squad ambush, Reactor Blast Vault (X=+308)
## 5. Sub-Zone 5 (X: +312..+385): Redesigned Crimson Reactor Core & DIRECTOR VEX // LAZARUS PRIME Arena
##    - Rotating Cylindrical Plasma Reactor Column (Z=-6.8, animated spire_plasma_core.gdshader) + 3 Gyro-Rings
##    - Arched cooling ribs, glowing floor energy conduits, pulsing plasma arcs (ZERO flat red rectangles!)
##    - DIRECTOR VEX (X=+352, dormant X<=304, activates X>=316, clamped [320..376]) & Lazarus Mainframe Core (X=+372)

signal metro_requested(station_id: String)
signal lazarus_mainframe_requested

const ENEMY_ENFORCER_SCRIPT := preload("res://src/entities/enemies/enemy_enforcer.gd")
const ENEMY_BOSS_SCRIPT := preload("res://src/entities/enemies/enemy_boss.gd")
const ENEMY_DRONE_SCRIPT := preload("res://src/entities/enemies/enemy_drone.gd")
const NPC_CONTACT_SCRIPT := preload("res://src/entities/npcs/npc_contact.gd")
const LADDER_SCRIPT := preload("res://src/world/ladder_3d.gd")

const FLOOR_SHADER := preload("res://shaders/spire_metal_floor.gdshader")
const BULKHEAD_SHADER := preload("res://shaders/spire_bulkhead.gdshader")
const REACTOR_ARMOR_SHADER := preload("res://shaders/spire_reactor_armor.gdshader")
const HOLO_GLASS_SHADER := preload("res://shaders/spire_hologram_glass.gdshader")
const PLASMA_CORE_SHADER := preload("res://shaders/spire_plasma_core.gdshader")
const BEAM_SHADER := preload("res://shaders/volumetric_beam.gdshader")
const SPIRE_TEX_DIR: String = "res://assets/textures/syndicate_spire/"

const WORLD_MIN_X: float = -15.0
const WORLD_MAX_X: float = 385.0
const CATWALK_Y: float = 3.5

const VEX_TRIGGER_MIN_X: float = 316.0
const VEX_ARENA_MIN_X: float = 320.0
const VEX_ARENA_MAX_X: float = 376.0

var _world_root: Node3D
var _props_root: Node3D
var _entities_root: Node3D
var _backdrop_root: Node3D

var _floor_mat_clinical: ShaderMaterial
var _floor_mat_biolab: ShaderMaterial
var _floor_mat_catwalk: ShaderMaterial
var _floor_mat_core: ShaderMaterial
var _bulkhead_mat_clinical: ShaderMaterial
var _bulkhead_mat_biolab: ShaderMaterial
var _bulkhead_mat_core: ShaderMaterial
var _monolith_mat: ShaderMaterial
var _glass_mat: ShaderMaterial
var _cryo_glass_mat: ShaderMaterial
var _cryo_fluid_mat: ShaderMaterial
var _hazard_amber_mat: ShaderMaterial
var _hazard_crimson_mat: ShaderMaterial
var _bubble_card_mat: ShaderMaterial
var _titanium_mat: StandardMaterial3D
var _dark_frame_mat: StandardMaterial3D
var _chrome_mat: StandardMaterial3D
var _copper_pipe_mat: StandardMaterial3D

var _blast_gates: Dictionary = {}
var _service_drones: Array[Dictionary] = []
var _aviation_beacons: Array[Dictionary] = []
var _turbines: Array[Node3D] = []
var _abyss_elevators: Array[Dictionary] = []
var _core_rings: Array[Node3D] = []
var _core_column_node: Node3D = null
var _core_plasma_mat: ShaderMaterial = null
var _plasma_arcs: Array[Dictionary] = []
var _warning_beams: Array[Node3D] = []
var _timed_lasers: Array[Dictionary] = []
var _cryo_specimens: Array[Dictionary] = []
var _surgical_arms: Array[Dictionary] = []
var _holo_spinners: Array[Node3D] = []
var _holo_projectors: Array[Dictionary] = []
var _kairo_story_triggers: Array[Dictionary] = []
var _vault_gate: InteractableProp = null
var _vault_relays_disabled: bool = false
var _core_pulse_lights: Array[OmniLight3D] = []
var _cryo_lights: Array[OmniLight3D] = []
var _boss_ref: EnemyBoss = null
var _mainframe_ref: InteractableProp = null
var _mainframe_accent_mats: Array[StandardMaterial3D] = []
var _mainframe_dais_light: OmniLight3D = null
var _phase2_intensity: float = 0.0
var _fx_time: float = 0.0
var _current_core_blend: float = -1.0
var _menu_showcase_mode: bool = false


func build_spire() -> Vector3:
	PixelArtFactory.ensure_initialized()
	_menu_showcase_mode = false

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_blast_gates.clear()
	_service_drones.clear()
	_aviation_beacons.clear()
	_turbines.clear()
	_abyss_elevators.clear()
	_core_rings.clear()
	_core_column_node = null
	_core_plasma_mat = null
	_plasma_arcs.clear()
	_warning_beams.clear()
	_timed_lasers.clear()
	_cryo_specimens.clear()
	_surgical_arms.clear()
	_holo_spinners.clear()
	_holo_projectors.clear()
	_kairo_story_triggers.clear()
	_core_pulse_lights.clear()
	_cryo_lights.clear()
	_mainframe_accent_mats.clear()
	_vault_gate = null
	_vault_relays_disabled = false
	_boss_ref = null
	_mainframe_ref = null
	_mainframe_dais_light = null
	_phase2_intensity = 0.0
	_current_core_blend = -1.0

	_world_root = Node3D.new()
	_world_root.name = "Architecture"
	add_child(_world_root)

	_props_root = Node3D.new()
	_props_root.name = "Props"
	add_child(_props_root)

	_entities_root = Node3D.new()
	_entities_root.name = "Entities"
	add_child(_entities_root)

	_backdrop_root = Node3D.new()
	_backdrop_root.name = "SpireBackdrop"
	add_child(_backdrop_root)

	_init_materials()
	_build_deck_and_bounds()
	_build_subzone_1_atrium()
	_build_subzone_2_biolab()
	_build_subzone_3_server_spire()
	_build_subzone_4_tactical_gallery()
	_build_subzone_5_reactor_core()
	_setup_kairo_story_triggers()
	_register_zone_spawn_markers()

	return Vector3(1.8, 0.05, -0.3)


func build_main_menu_backdrop() -> void:
	## Builds the live Syndicate Spire in pure cinematic showcase mode:
	## NO enemies, NO interactive prompts/NPC markers, NO story notifications/audio leaks.
	PixelArtFactory.ensure_initialized()
	_menu_showcase_mode = true

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_blast_gates.clear()
	_service_drones.clear()
	_aviation_beacons.clear()
	_turbines.clear()
	_abyss_elevators.clear()
	_core_rings.clear()
	_core_column_node = null
	_core_plasma_mat = null
	_plasma_arcs.clear()
	_warning_beams.clear()
	_timed_lasers.clear()
	_cryo_specimens.clear()
	_surgical_arms.clear()
	_holo_spinners.clear()
	_holo_projectors.clear()
	_kairo_story_triggers.clear()
	_core_pulse_lights.clear()
	_cryo_lights.clear()
	_mainframe_accent_mats.clear()
	_vault_gate = null
	_vault_relays_disabled = false
	_boss_ref = null
	_mainframe_ref = null
	_mainframe_dais_light = null
	_phase2_intensity = 0.0
	_current_core_blend = -1.0

	_world_root = Node3D.new()
	_world_root.name = "Architecture"
	add_child(_world_root)

	_props_root = Node3D.new()
	_props_root.name = "Props"
	add_child(_props_root)

	_entities_root = Node3D.new()
	_entities_root.name = "Entities"
	add_child(_entities_root)

	_backdrop_root = Node3D.new()
	_backdrop_root.name = "SpireBackdrop"
	add_child(_backdrop_root)

	_init_materials()
	_build_deck_and_bounds()
	_build_subzone_1_atrium()
	_build_subzone_2_biolab()
	_build_subzone_3_server_spire()
	_build_subzone_4_tactical_gallery()
	_build_subzone_5_reactor_core()


func _bind_spire_pbr_set(sm: ShaderMaterial, stem: String) -> void:
	var alb := PixelArtFactory.load_pbr_texture(SPIRE_TEX_DIR + stem + "_albedo.png")
	var nrm := PixelArtFactory.load_pbr_texture(SPIRE_TEX_DIR + stem + "_normal.png")
	var rgh := PixelArtFactory.load_pbr_texture(SPIRE_TEX_DIR + stem + "_rough.png")
	if alb != null:
		sm.set_shader_parameter("albedo_tex", alb)
	if nrm != null:
		sm.set_shader_parameter("normal_tex", nrm)
	if rgh != null:
		sm.set_shader_parameter("rough_tex", rgh)


func _init_materials() -> void:
	# 1. Restored 9caa5ba Glossy Dark-Anodized Circuit Deck Floor (Atrium, Neural Server Spire, Tactical Gallery)
	_floor_mat_clinical = ShaderMaterial.new()
	_floor_mat_clinical.shader = FLOOR_SHADER
	_floor_mat_clinical.set_shader_parameter("titanium_color", Color("#2d3a4b"))
	_floor_mat_clinical.set_shader_parameter("glass_panel_color", Color("#091522"))
	_floor_mat_clinical.set_shader_parameter("seam_color", Color("#050910"))
	_floor_mat_clinical.set_shader_parameter("accent_strip_color", Color("#4ef2ff"))
	_floor_mat_clinical.set_shader_parameter("accent_energy", 0.78)
	_floor_mat_clinical.set_shader_parameter("circuit_energy", 0.68)
	_floor_mat_clinical.set_shader_parameter("panel_scale", 0.52)
	_floor_mat_clinical.set_shader_parameter("glass_roughness", 0.068)
	_floor_mat_clinical.set_shader_parameter("titanium_roughness", 0.23)
	_floor_mat_clinical.set_shader_parameter("metallic_base", 0.86)
	_floor_mat_clinical.set_shader_parameter("alert_mix", 0.0)
	_floor_mat_clinical.set_shader_parameter("keep_cyan_rim", 0.0)
	_floor_mat_clinical.set_shader_parameter("enable_lane_inlay", 1.0)

	# 2. Sleek Dark Surgical Slate-Teal Bio-Lab Floor (Sub-Zone 2 — glossy & moody, zero chalky white)
	_floor_mat_biolab = ShaderMaterial.new()
	_floor_mat_biolab.shader = FLOOR_SHADER
	_floor_mat_biolab.set_shader_parameter("titanium_color", Color("#283e4b"))
	_floor_mat_biolab.set_shader_parameter("glass_panel_color", Color("#081d26"))
	_floor_mat_biolab.set_shader_parameter("seam_color", Color("#040b10"))
	_floor_mat_biolab.set_shader_parameter("accent_strip_color", Color("#3cf4d8"))
	_floor_mat_biolab.set_shader_parameter("accent_energy", 0.74)
	_floor_mat_biolab.set_shader_parameter("circuit_energy", 0.64)
	_floor_mat_biolab.set_shader_parameter("panel_scale", 0.50)
	_floor_mat_biolab.set_shader_parameter("glass_roughness", 0.065)
	_floor_mat_biolab.set_shader_parameter("titanium_roughness", 0.22)
	_floor_mat_biolab.set_shader_parameter("metallic_base", 0.84)
	_floor_mat_biolab.set_shader_parameter("alert_mix", 0.0)
	_floor_mat_biolab.set_shader_parameter("keep_cyan_rim", 0.0)
	_floor_mat_biolab.set_shader_parameter("enable_lane_inlay", 1.0)

	# 3. Elevated Tactical Catwalk Dark-Titanium Deck (zero lane strip inlay)
	_floor_mat_catwalk = ShaderMaterial.new()
	_floor_mat_catwalk.shader = FLOOR_SHADER
	_floor_mat_catwalk.set_shader_parameter("titanium_color", Color("#2c3a4c"))
	_floor_mat_catwalk.set_shader_parameter("seam_color", Color("#070c14"))
	_floor_mat_catwalk.set_shader_parameter("panel_scale", 0.64)
	_floor_mat_catwalk.set_shader_parameter("titanium_roughness", 0.24)
	_floor_mat_catwalk.set_shader_parameter("metallic_base", 0.88)
	_floor_mat_catwalk.set_shader_parameter("enable_lane_inlay", 0.0)

	# 4. Crimson Reactor Core Obsidian-Titanium Reflective Circuit Floor (molten crimson center + cool cyan rim rails!)
	_floor_mat_core = ShaderMaterial.new()
	_floor_mat_core.shader = FLOOR_SHADER
	_floor_mat_core.set_shader_parameter("titanium_color", Color("#232030"))
	_floor_mat_core.set_shader_parameter("glass_panel_color", Color("#0e0712"))
	_floor_mat_core.set_shader_parameter("seam_color", Color("#09060e"))
	_floor_mat_core.set_shader_parameter("accent_strip_color", Color("#4ef2ff"))
	_floor_mat_core.set_shader_parameter("alert_strip_color", Color("#ff3c2e"))
	_floor_mat_core.set_shader_parameter("accent_energy", 0.94)
	_floor_mat_core.set_shader_parameter("circuit_energy", 0.86)
	_floor_mat_core.set_shader_parameter("panel_scale", 0.50)
	_floor_mat_core.set_shader_parameter("glass_roughness", 0.062)
	_floor_mat_core.set_shader_parameter("titanium_roughness", 0.22)
	_floor_mat_core.set_shader_parameter("metallic_base", 0.88)
	_floor_mat_core.set_shader_parameter("alert_mix", 1.0)
	_floor_mat_core.set_shader_parameter("keep_cyan_rim", 1.0)
	_floor_mat_core.set_shader_parameter("enable_lane_inlay", 1.0)

	# 5. Restored 9caa5ba Dark-Gunmetal Beveled Titanium Bulkhead Wall (Atrium, Server Spire, Tactical Gallery)
	_bulkhead_mat_clinical = ShaderMaterial.new()
	_bulkhead_mat_clinical.shader = BULKHEAD_SHADER
	_bulkhead_mat_clinical.set_shader_parameter("primary_color", Color("#334254"))
	_bulkhead_mat_clinical.set_shader_parameter("rib_color", Color("#131b26"))
	_bulkhead_mat_clinical.set_shader_parameter("strip_color", Color("#52f0ff"))
	_bulkhead_mat_clinical.set_shader_parameter("dado_trim_color", Color("#f2a43c"))
	_bulkhead_mat_clinical.set_shader_parameter("strip_energy", 0.94)
	_bulkhead_mat_clinical.set_shader_parameter("dado_trim_energy", 0.36)
	_bulkhead_mat_clinical.set_shader_parameter("panel_width_x", 0.38)
	_bulkhead_mat_clinical.set_shader_parameter("rib_density_y", 3.2)
	_bulkhead_mat_clinical.set_shader_parameter("alert_mix", 0.0)
	_bulkhead_mat_clinical.set_shader_parameter("enable_status_strip", 1.0)

	# 6. Sleek Dark Clinical Slate-Teal Bio-Lab Bulkhead (Sub-Zone 2 — refined cyber-noir contrast!)
	_bulkhead_mat_biolab = ShaderMaterial.new()
	_bulkhead_mat_biolab.shader = BULKHEAD_SHADER
	_bulkhead_mat_biolab.set_shader_parameter("primary_color", Color("#2c4452"))
	_bulkhead_mat_biolab.set_shader_parameter("rib_color", Color("#10202a"))
	_bulkhead_mat_biolab.set_shader_parameter("strip_color", Color("#40f6dc"))
	_bulkhead_mat_biolab.set_shader_parameter("dado_trim_color", Color("#32d6c4"))
	_bulkhead_mat_biolab.set_shader_parameter("strip_energy", 0.88)
	_bulkhead_mat_biolab.set_shader_parameter("dado_trim_energy", 0.42)
	_bulkhead_mat_biolab.set_shader_parameter("panel_width_x", 0.42)
	_bulkhead_mat_biolab.set_shader_parameter("rib_density_y", 3.4)
	_bulkhead_mat_biolab.set_shader_parameter("alert_mix", 0.0)
	_bulkhead_mat_biolab.set_shader_parameter("enable_status_strip", 1.0)

	# 7. Sub-Zone 5 Heavy Obsidian Heat-Shield Reactor Armor (PRESERVED!)
	_bulkhead_mat_core = ShaderMaterial.new()
	_bulkhead_mat_core.shader = REACTOR_ARMOR_SHADER
	_bind_spire_pbr_set(_bulkhead_mat_core, "spire_reactor_obsidian")
	_bulkhead_mat_core.set_shader_parameter("armor_tint", Color("#dcd4ea"))
	_bulkhead_mat_core.set_shader_parameter("seam_glow_color", Color("#ff4c2a"))
	_bulkhead_mat_core.set_shader_parameter("rim_accent_color", Color("#4ef2ff"))
	_bulkhead_mat_core.set_shader_parameter("tex_scale", 0.24)
	_bulkhead_mat_core.set_shader_parameter("normal_depth", 1.32)
	_bulkhead_mat_core.set_shader_parameter("thermal_glow", 0.64)
	_bulkhead_mat_core.set_shader_parameter("pulse_boost", 0.0)

	# 8. Dark Anodized Titanium Monolith Armor (Quantum Server Monoliths & Abyss Walls)
	_monolith_mat = ShaderMaterial.new()
	_monolith_mat.shader = BULKHEAD_SHADER
	_monolith_mat.set_shader_parameter("primary_color", Color("#1e2938"))
	_monolith_mat.set_shader_parameter("rib_color", Color("#0b1119"))
	_monolith_mat.set_shader_parameter("panel_width_x", 0.56)
	_monolith_mat.set_shader_parameter("rib_density_y", 3.6)
	_monolith_mat.set_shader_parameter("dado_trim_energy", 0.0)
	_monolith_mat.set_shader_parameter("enable_status_strip", 0.0)

	# Crisp billboarded radial micro-bubble card shader for Cryo-Pods (ZERO SphereMesh!)
	var bubble_sh := Shader.new()
	bubble_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
uniform vec4 bubble_col : source_color = vec4(0.68, 0.99, 0.92, 0.90);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float rim = smoothstep(0.45, 0.86, r) * (1.0 - smoothstep(0.86, 1.0, r));
	float spec = 1.0 - smoothstep(0.08, 0.34, length(p - vec2(-0.28, -0.28)));
	float alpha = clamp((rim * 0.85 + spec * 0.92 + (1.0 - r) * 0.22) * bubble_col.a, 0.0, 0.95);
	ALBEDO = mix(bubble_col.rgb, vec3(0.95, 1.0, 1.0), spec * 0.80);
	ALPHA = alpha;
}
"""
	_bubble_card_mat = ShaderMaterial.new()
	_bubble_card_mat.shader = bubble_sh

	_titanium_mat = StandardMaterial3D.new()
	_titanium_mat.albedo_color = Color("#3e4f63")
	_titanium_mat.metallic = 0.87
	_titanium_mat.roughness = 0.22

	_dark_frame_mat = StandardMaterial3D.new()
	_dark_frame_mat.albedo_color = Color("#111822")
	_dark_frame_mat.metallic = 0.82
	_dark_frame_mat.roughness = 0.30

	_chrome_mat = StandardMaterial3D.new()
	_chrome_mat.albedo_color = Color("#aec2d4")
	_chrome_mat.metallic = 0.96
	_chrome_mat.roughness = 0.13

	_copper_pipe_mat = StandardMaterial3D.new()
	_copper_pipe_mat.albedo_color = Color("#9b603e")
	_copper_pipe_mat.metallic = 0.84
	_copper_pipe_mat.roughness = 0.30

	# Phase 11D / Fix Pass D Reinforced Architectural & Holographic Glass Shader
	_glass_mat = ShaderMaterial.new()
	_glass_mat.shader = HOLO_GLASS_SHADER
	_glass_mat.set_shader_parameter("tint_color", Color(0.28, 0.76, 0.94, 0.10))
	_glass_mat.set_shader_parameter("rim_color", Color(0.58, 0.96, 1.0, 1.0))
	_glass_mat.set_shader_parameter("scanline_strength", 0.16)
	_glass_mat.set_shader_parameter("grid_strength", 0.11)
	_glass_mat.set_shader_parameter("emission_scale", 0.18)

	# Translucent specular Fresnel glass shader for Bio-Lab Cryo-Pod containment cylinders
	var cryo_glass_sh := Shader.new()
	cryo_glass_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
uniform vec4 tint_color : source_color = vec4(0.45, 0.92, 0.94, 0.15);
uniform vec4 rim_color : source_color = vec4(0.68, 0.98, 1.0, 1.0);
void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.35);
	float spec_band = pow(max(0.0, sin(UV.x * 6.28318 * 2.0 + 0.8)), 10.0) * 0.22;
	float tick = (1.0 - smoothstep(0.012, 0.032, abs(fract(UV.y * 9.0) - 0.5))) * step(0.86, fract(UV.x * 2.0));
	ALBEDO = mix(tint_color.rgb, rim_color.rgb, clamp(fres * 0.78 + spec_band + tick * 0.45, 0.0, 1.0));
	ALPHA = clamp(tint_color.a + fres * 0.56 + spec_band * 0.45 + tick * 0.32, 0.09, 0.82);
	METALLIC = 0.26;
	ROUGHNESS = 0.04;
	SPECULAR = 0.98;
	EMISSION = rim_color.rgb * (fres * 0.34 + tick * 0.30);
}
"""
	_cryo_glass_mat = ShaderMaterial.new()
	_cryo_glass_mat.shader = cryo_glass_sh

	# Inner glowing emerald-teal suspension fluid shader for Cryo-Pods
	var cryo_fluid_sh := Shader.new()
	cryo_fluid_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
uniform vec4 deep_col : source_color = vec4(0.02, 0.28, 0.26, 1.0);
uniform vec4 glow_col : source_color = vec4(0.10, 0.84, 0.70, 1.0);
void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 1.65);
	float shimmer = 0.88 + 0.12 * sin(UV.y * 22.0 - TIME * 1.9 + UV.x * 6.28318);
	float v_grad = smoothstep(0.0, 0.85, UV.y);
	vec3 col = mix(deep_col.rgb, glow_col.rgb, 0.36 + v_grad * 0.26 + rim * 0.42);
	ALBEDO = col;
	ALPHA = clamp(0.18 + rim * 0.34, 0.16, 0.52);
	ROUGHNESS = 0.12;
	METALLIC = 0.05;
	EMISSION = glow_col.rgb * ((0.26 + rim * 0.46) * shimmer);
}
"""
	_cryo_fluid_mat = ShaderMaterial.new()
	_cryo_fluid_mat.shader = cryo_fluid_sh

	var hazard_sh := Shader.new()
	hazard_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec4 stripe_color : source_color = vec4(0.92, 0.66, 0.14, 1.0);
uniform vec4 dark_color : source_color = vec4(0.07, 0.08, 0.10, 1.0);
uniform float stripe_freq = 3.2;
varying vec3 v_wp;
void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float diag = fract((v_wp.x + v_wp.y + v_wp.z) * stripe_freq);
	float stripe = smoothstep(0.46, 0.50, diag) * (1.0 - smoothstep(0.96, 1.0, diag));
	ALBEDO = mix(dark_color.rgb, stripe_color.rgb, stripe);
	METALLIC = mix(0.62, 0.28, stripe);
	ROUGHNESS = mix(0.42, 0.52, stripe);
	EMISSION = stripe_color.rgb * (stripe * 0.14);
}
"""
	_hazard_amber_mat = ShaderMaterial.new()
	_hazard_amber_mat.shader = hazard_sh
	_hazard_amber_mat.set_shader_parameter("stripe_color", Color("#e8a428"))
	_hazard_amber_mat.set_shader_parameter("dark_color", Color("#10141a"))
	_hazard_amber_mat.set_shader_parameter("stripe_freq", 2.8)

	_hazard_crimson_mat = ShaderMaterial.new()
	_hazard_crimson_mat.shader = hazard_sh
	_hazard_crimson_mat.set_shader_parameter("stripe_color", Color("#e03448"))
	_hazard_crimson_mat.set_shader_parameter("dark_color", Color("#120d12"))
	_hazard_crimson_mat.set_shader_parameter("stripe_freq", 2.8)


func _register_zone_spawn_markers() -> void:
	var zm := get_node_or_null("/root/ZoneManager")
	if zm == null:
		return
	if zm.has_method("clear_spawn_markers"):
		zm.call("clear_spawn_markers")
	var spawn_root := Node3D.new()
	spawn_root.name = "ZoneSpawns"
	_world_root.add_child(spawn_root)

	var markers := {
		"act3_syndicate_spire": Vector3(1.8, 0.05, -0.3),
		"spire_airlock": Vector3(1.8, 0.05, -0.3),
		"spire_biolab": Vector3(74.0, 0.05, -0.3),
		"spire_server_spire": Vector3(162.0, 0.05, -0.3),
		"spire_tactical_gallery": Vector3(248.0, 0.05, -0.3),
		"spire_lazarus_core": Vector3(322.0, 0.05, -0.3)
	}
	for zid in markers.keys():
		var m := Marker3D.new()
		m.name = "spawn_act3_entry" if zid == "act3_syndicate_spire" else ("spawn_" + str(zid))
		m.position = markers[zid] as Vector3
		m.set_meta("zone_id", zid)
		m.add_to_group("zone_spawn_markers")
		spawn_root.add_child(m)
		if zm.has_method("register_spawn_marker"):
			zm.call("register_spawn_marker", zid, m.position)


func _process(delta: float) -> void:
	_fx_time += delta
	var player := _get_player()
	var player_x := player.global_position.x if player != null else 1.8

	_update_blast_gates(delta, player_x)
	_update_service_drones(delta)
	_update_aviation_beacons()
	_update_cryo_specimens()
	_update_surgical_arms()
	_update_holo_elements(delta, player_x)
	_update_turbines_and_core(delta)
	_update_timed_lasers(delta, player)
	if not _menu_showcase_mode:
		_update_core_lighting(delta, player_x)
		_update_kairo_story_triggers(player_x)


func _get_player() -> Node3D:
	if get_tree() == null:
		return null
	return get_tree().get_first_node_in_group("player") as Node3D


func get_blast_gate_state(gate_id: String) -> Dictionary:
	if not _blast_gates.has(gate_id):
		return {}
	var g: Dictionary = _blast_gates[gate_id]
	var body := g.get("collider_body") as StaticBody3D
	return {
		"id": gate_id,
		"x": float(g["x"]),
		"unlocked": bool(g["unlocked"]),
		"open": bool(g["is_open"]),
		"progress": float(g["progress"]),
		"blocking": body != null and body.collision_layer != 0
	}


func unlock_and_open_blast_gate(gate_id: String, instant: bool = false) -> bool:
	if not _blast_gates.has(gate_id):
		return false
	var g: Dictionary = _blast_gates[gate_id]
	g["unlocked"] = true
	if not bool(g["is_open"]):
		g["is_open"] = true
		_trigger_gate_open_fx(g, not instant)
	if instant:
		g["progress"] = 1.0
		_apply_blast_gate_pose(g)
	return true


# ==============================================================================
# CORE FLOOR DECK, CEILING RIBS, OVERHEAD CONDUITS & DEPTH BOUNDS (X = -15..+385)
# ==============================================================================

func _build_deck_and_bounds() -> void:
	# Per-wing PBR flooring with identical continuous collision across X = -18..+390:
	# Sub-Zone 1 Atrium (X = -18..+64): brushed titanium & circuit inlay deck
	_create_solid_block("SpireFloorAtrium", Vector3(82.0, 0.8, 7.2), Vector3(23.0, -0.4, -0.2), _floor_mat_clinical)
	# Sub-Zone 2 Bio-Lab (X = +64..+155): sterile pearl-ivory & ice-cyan clinical lab floor
	_create_solid_block("SpireFloorBioLab", Vector3(91.0, 0.8, 7.2), Vector3(109.5, -0.4, -0.2), _floor_mat_biolab)
	# Sub-Zones 3 & 4 Server Spire & Executive Gallery (X = +155..+310): brushed titanium circuit deck
	_create_solid_block("SpireFloorServerGallery", Vector3(155.0, 0.8, 7.2), Vector3(232.5, -0.4, -0.2), _floor_mat_clinical)
	# Sub-Zone 5 Crimson Reactor Core (X = +310..+390): obsidian-titanium deck + cyan rim rails
	_create_solid_block("SpireFloorCore", Vector3(80.0, 0.8, 7.8), Vector3(350.0, -0.4, -0.2), _floor_mat_core)

	# Rear elevated mechanical deck skirts (open glass sky-bridge chasm in Sub-Zone 3!)
	_create_visual_box("SpireRearApron_Z12", Vector3(174.0, 0.30, 3.8), Vector3(69.0, -0.10, -5.0), _dark_frame_mat)
	_create_visual_box("SpireRearApron_Z4", Vector3(72.0, 0.30, 3.8), Vector3(276.0, -0.10, -5.0), _dark_frame_mat)
	_create_visual_box("SpireRearApron_Z5", Vector3(78.0, 0.30, 4.6), Vector3(350.0, -0.10, -5.2), _dark_frame_mat)
	# Front structural fascia beam strictly beneath floor deck (Y = -0.82)
	_create_visual_box("SpireFrontDeckBeam", Vector3(410.0, 1.4, 0.55), Vector3(185.0, -0.82, 3.65), _dark_frame_mat)

	# Overhead megastructure ceiling canopy & chamfered architectural rib arches (strictly Z <= +1.40 for zero camera occlusion!)
	_create_visual_box("SpireCeilingSpan", Vector3(408.0, 0.55, 9.6), Vector3(185.0, 9.5, -3.4), _dark_frame_mat)
	var arch_trim_cyan := _make_emissive_mat(Color("#62f4ff"), Color("#38e2ff"), 0.92)
	var arch_trim_amber := _make_emissive_mat(Color("#ffbe62"), Color("#f29628"), 0.86)
	for rx in range(-12, 386, 8):
		var is_core_rx := rx >= 310
		var mat_rib: Material = _bulkhead_mat_core if is_core_rx else _monolith_mat
		_create_visual_box("SpireCeilingRib_%d" % rx, Vector3(0.58, 0.88, 9.2), Vector3(float(rx), 8.95, -3.2), mat_rib)
		_create_visual_box("SpireCeilingFlange_%d" % rx, Vector3(0.86, 0.14, 8.8), Vector3(float(rx), 8.48, -3.2), _titanium_mat)
		if not is_core_rx:
			# Chamfered rear arch haunch + sleek soffit spine + recessed hairline trim
			var haunch := _create_visual_box("SpireArchHaunch_%d" % rx, Vector3(0.46, 2.05, 0.54), Vector3(float(rx), 7.82, -5.05), _dark_frame_mat)
			haunch.rotation_degrees.x = 34.0
			var h_flange := _create_visual_box("SpireArchHaunchTrim_%d" % rx, Vector3(0.56, 1.85, 0.10), Vector3(float(rx), 7.76, -4.76), _titanium_mat)
			h_flange.rotation_degrees.x = 34.0
			var soffit_trim := _create_visual_box("SpireArchTrim_%d" % rx, Vector3(0.08, 0.05, 6.4), Vector3(float(rx), 8.39, -2.5), arch_trim_amber if (rx >= 242 and rx % 16 == 0) else arch_trim_cyan)
			soffit_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Continuous overhead bundled cable trays & industrial conduit runs across all 5 sub-zones
	_build_overhead_conduit_run(-14.0, 62.0, 7.20, -3.55, false)
	_build_overhead_conduit_run(66.0, 152.0, 7.30, -4.45, false)
	_build_overhead_conduit_run(156.0, 236.0, 7.35, -3.35, false)
	_build_overhead_conduit_run(240.0, 306.0, 7.25, -4.35, false)
	_build_overhead_conduit_run(310.0, 382.0, 7.35, -4.60, true)

	# Depth corridor walls & west/east physical bulkheads
	var bounds := StaticBody3D.new()
	bounds.name = "SpireDepthBounds"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	_world_root.add_child(bounds)
	_add_collider_box(bounds, Vector3(410.0, 14.0, 0.4), Vector3(185.0, 6.0, -2.02))
	_add_collider_box(bounds, Vector3(410.0, 14.0, 0.4), Vector3(185.0, 6.0, 1.25))
	_add_collider_box(bounds, Vector3(1.0, 14.0, 8.0), Vector3(WORLD_MIN_X - 0.5, 6.0, -0.3))
	_add_collider_box(bounds, Vector3(1.0, 14.0, 8.0), Vector3(WORLD_MAX_X + 0.5, 6.0, -0.3))

	_create_visual_box("SpireWestBulkhead", Vector3(1.6, 10.2, 9.2), Vector3(WORLD_MIN_X - 0.8, 5.0, -3.2), _bulkhead_mat_clinical)
	_create_visual_box("SpireEastBulkhead", Vector3(1.6, 10.2, 9.2), Vector3(WORLD_MAX_X + 0.8, 5.0, -3.2), _bulkhead_mat_core)


# ==============================================================================
# SUB-ZONE 1: PANORAMIC SKY-LIFT ARRIVAL & STERILIZATION ATRIUM (X = -15 .. +68)
# ==============================================================================

func _build_subzone_1_atrium() -> void:
	# Arrival Vestibule bulkhead (X = -15..+8) & East Airlock framing (X = +58..+68)
	_create_visual_box("AtriumRearWallW", Vector3(23.5, 9.4, 1.2), Vector3(-3.5, 4.7, -4.6), _bulkhead_mat_clinical)
	_create_visual_box("AtriumRearWallE", Vector3(11.0, 9.4, 1.2), Vector3(63.0, 4.7, -4.6), _bulkhead_mat_clinical)

	for px in [-13.5, -4.5, 7.2, 58.5, 66.8]:
		_build_wall_pilaster(px, -3.95, 8.5, false)

	# Sleek architectural horizontal dado rails & recessed backlit glass bays along Arrival & Airlock walls
	_create_visual_box("AtriumDadoRailW", Vector3(23.0, 0.14, 0.24), Vector3(-3.5, 1.34, -3.94), _titanium_mat)
	_create_visual_box("AtriumFriezeRailW", Vector3(23.0, 0.16, 0.26), Vector3(-3.5, 5.46, -3.94), _titanium_mat)
	_create_visual_box("AtriumDadoRailE", Vector3(10.6, 0.14, 0.24), Vector3(63.0, 1.34, -3.94), _titanium_mat)
	_build_recessed_architectural_bay(-8.0, 3.15, -3.96, 2.8, 2.7, Color("#4ef2ff"))
	_build_recessed_architectural_bay(4.6, 3.15, -3.96, 3.2, 2.7, Color("#4ef2ff"))
	_build_recessed_architectural_bay(64.1, 3.15, -3.96, 3.2, 2.7, Color("#ffae42"))

	_build_recessed_vent_louver(-11.2, 2.55, -3.96, 2.35, 1.55, Color("#3ce4f8"))
	_build_wall_diagnostic_console(-5.2, -3.82, Color("#4ef0ff"))
	_build_wall_diagnostic_console(60.6, -3.82, Color("#ffae42"))

	# Sculpted Illuminated SPIRE LIFT A3 Arrival Shaft at X = 0.0
	_build_spire_lift_vestibule(0.0)

	# Overhead Recessed Moody Cyber-Cyan Lighting Coffers (rich dark metallic specular contrast!)
	for lx in [-8.0, 2.0, 14.0, 26.0, 38.0, 50.0, 60.0]:
		_build_overhead_light_coffer(lx, 8.22, -0.75, 4.6, Color("#cef6ff"), Color("#56efff"), 2.72, 15.5)

	# Crisp Architectural Signage
	_spawn_spire_sign("Sign_SpireLiftA3", "SPIRE LIFT A3 // ALT 1,420M", Vector3(0.0, 5.10, -3.82), Vector2(7.8, 1.00), Color("#6cf4ff"), Color("#081622"))
	_spawn_spire_sign("Sign_SpireAtrium", "SYNDICATE SPIRE // STERILIZATION ATRIUM", Vector3(24.0, 5.60, -4.80), Vector2(8.8, 0.96), Color("#58f0ff"), Color("#081520"), true)
	_spawn_spire_sign("Sign_Gate01", "AIRLOCK 01 // LAZARUS BIO-LAB", Vector3(56.5, 5.10, -3.75), Vector2(7.6, 0.98), Color("#6cf4ff"), Color("#091520"), true)

	_build_floor_hazard_strip(0.0, -1.42, 3.8, 0.44, false)
	_build_floor_hazard_strip(-8.5, -1.42, 3.0, 0.40, false)
	_build_floor_hazard_strip(62.2, -0.30, 0.72, 3.1, false)
	_build_floor_hazard_strip(65.8, -0.30, 0.72, 3.1, false)

	# === SOARING FLOOR-TO-CEILING ARMORED GLASS ATRIUM WALL (X = +8..+58) ===
	_create_visual_box("PanoParapet", Vector3(51.0, 0.95, 0.68), Vector3(33.0, 0.475, -5.8), _bulkhead_mat_clinical)
	var sill_bevel := _create_visual_box("PanoSillBevel", Vector3(51.2, 0.22, 0.42), Vector3(33.0, 0.88, -5.42), _dark_frame_mat)
	sill_bevel.rotation_degrees.x = 32.0
	_create_visual_box("PanoSillCap", Vector3(51.2, 0.12, 0.84), Vector3(33.0, 0.98, -5.75), _titanium_mat)
	var pano_cove_m := _make_emissive_mat(Color("#6cf4ff"), Color("#38e4ff"), 1.05)
	var pano_cove := _create_visual_box("PanoParapetGlowStrip", Vector3(49.6, 0.045, 0.06), Vector3(33.0, 0.90, -5.32), pano_cove_m)
	pano_cove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box("PanoHeader", Vector3(51.0, 1.40, 0.76), Vector3(33.0, 8.72, -5.8), _bulkhead_mat_clinical)
	_create_visual_box("PanoTransomMid", Vector3(50.4, 0.22, 0.42), Vector3(33.0, 6.20, -5.92), _dark_frame_mat)
	_create_visual_box("PanoTransomTrim", Vector3(50.4, 0.07, 0.48), Vector3(33.0, 6.08, -5.88), _titanium_mat)

	var pano_glass := _create_visual_box("PanoArmoredGlass", Vector3(50.4, 7.1, 0.08), Vector3(33.0, 4.55, -6.1), _glass_mat)
	pano_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for mx in [8.2, 16.5, 24.8, 33.1, 41.4, 49.7, 57.8]:
		_create_visual_box("PanoMullionWeb_%d" % int(mx * 10), Vector3(0.28, 8.6, 0.72), Vector3(mx, 4.4, -5.85), _dark_frame_mat)
		_create_visual_box("PanoMullionFlange_%d" % int(mx * 10), Vector3(0.44, 8.6, 0.14), Vector3(mx, 4.4, -5.48), _titanium_mat)
		_create_visual_box("PanoMullionBase_%d" % int(mx * 10), Vector3(0.62, 1.08, 0.86), Vector3(mx, 0.54, -5.66), _dark_frame_mat)
		var gusset_top := _create_visual_box("PanoGussetTop_%d" % int(mx * 10), Vector3(0.32, 1.65, 0.52), Vector3(mx, 7.50, -5.42), _dark_frame_mat)
		gusset_top.rotation_degrees.x = 30.0
		var gusset_trim := _create_visual_box("PanoGussetTrim_%d" % int(mx * 10), Vector3(0.40, 1.45, 0.10), Vector3(mx, 7.42, -5.18), _titanium_mat)
		gusset_trim.rotation_degrees.x = 30.0

	# Deep Nocturnal Storm-Lit Mega-Skyline View Far Below (Z = -18..-120)
	_build_panoramic_nocturnal_skyline(4.0, 64.0)

	# Laser Security Turnstile Scanners (X = 18 & X = 28, clean sci-fi aesthetics)
	_build_laser_security_turnstile(18.0)
	_build_laser_security_turnstile(28.0)

	# Floating Holographic Syndicate Corporate Logo hovering cleanly below Sign_SpireAtrium at X = +24.0
	_build_syndicate_holo_logo(Vector3(24.0, 3.35, -3.75))

	# Bidirectional SPIRE LIFT A3 Return Terminal at X = 0.0 -> returns cleanly to District 07!
	var lift_ret := _spawn_prop(InteractableProp.PropKind.SPIRE_LIFT, Vector3(0.0, 0.0, -1.18), {
		"title": "Spire Lift A3 (To District 07)",
		"target_zone_id": "act2_district07"
	})
	if lift_ret != null:
		lift_ret.name = "SpireLiftA3Return"

	# Full Sector Metro Transit Terminal at X = -8.5
	var metro_term := _spawn_prop(InteractableProp.PropKind.METRO_TERMINAL, Vector3(-8.5, 0.0, -0.88), {
		"station_id": "act3_syndicate_spire"
	})
	if metro_term != null:
		metro_term.name = "SpireReturnMetroTerminal"
		metro_term.metro_requested.connect(func(sid: String) -> void: metro_requested.emit(sid))

	# Lore Terminal & Starter Supply Cache
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(12.5, 0.0, -1.28), {
		"title": "Spire Airlock Telemetry", "lore_id": "lore_spire_airlock"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(30.5, 0.0, -1.25), {
		"title": "Spire Security Locker", "scrap": 25, "credits": 85, "stims": 1
	})

	# Non-combat Spire Console Officer safely behind background line (Z = -2.8)
	_spawn_spire_personnel("spire_officer_dock", "Spire Console Officer", "Aegis Operations", Vector3(6.2, 0.0, -2.80), {
		"archetype": "spire_npc_tech_officer", "flip_h": true,
		"bubble_text": "Spire Lift A3 pressure sealed. Executive level 100 nominal.",
		"talk_line": "Welcome to Level 100. Unauthorized transit past the sterilization turnstiles triggers Aegis response."
	})

	# Holographic Director Orlov Transmission Projector #1 (X = +42.0, non-blocking!)
	_build_vex_holo_projector(
		"VexHoloProjector_01",
		Vector3(42.0, 0.0, -2.25),
		36.5,
		"spire_holo_01",
		"Port Sector 07 didn't bury you. Welcome to my Spire — Aegis will finish what Varken couldn't."
	)

	# First Atrium Aegis Patrol before Blast Gate #1
	var en1 := _spawn_enforcer(Vector3(53.0, 0.0, -0.3), "spire_specops", "AEGIS SPEC-OPS")
	if en1 != null:
		en1.set_patrol_bounds(46.0, 61.0, -1.6, 0.85)

	# Heavy Hydraulic Blast Gate #1 at X = +64.0
	_spawn_blast_gate("gate_1", 64.0, "circular_iris", true, true)


func _build_spire_lift_vestibule(x_pos: float) -> void:
	var root := Node3D.new()
	root.name = "SpireLiftA3Vestibule"
	root.position = Vector3(x_pos, 0.0, -3.55)
	_world_root.add_child(root)

	# Armored recessed elevator doorway frame + glowing cyan floor-level display
	_create_visual_box("LiftFrameL", Vector3(0.42, 4.4, 0.85), Vector3(-1.95, 2.2, 0.0), _titanium_mat, root)
	_create_visual_box("LiftFrameR", Vector3(0.42, 4.4, 0.85), Vector3(1.95, 2.2, 0.0), _titanium_mat, root)
	_create_visual_box("LiftFrameTop", Vector3(4.4, 0.52, 0.95), Vector3(0.0, 4.45, 0.0), _dark_frame_mat, root)
	# Twin smoked-glass & titanium elevator doors
	_create_visual_box("LiftDoorL", Vector3(1.72, 4.15, 0.14), Vector3(-0.88, 2.08, -0.22), _dark_frame_mat, root)
	_create_visual_box("LiftDoorR", Vector3(1.72, 4.15, 0.14), Vector3(0.88, 2.08, -0.22), _dark_frame_mat, root)
	var seam_m := _make_emissive_mat(Color("#76f8ff"), Color("#38e6ff"), 1.35)
	var seam := _create_visual_box("LiftCenterSeam", Vector3(0.06, 4.10, 0.16), Vector3(0.0, 2.06, -0.18), seam_m, root)
	seam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var trim_l := _create_visual_box("LiftTrimL", Vector3(0.06, 4.15, 0.12), Vector3(-1.72, 2.08, 0.36), seam_m, root)
	var trim_r := _create_visual_box("LiftTrimR", Vector3(0.06, 4.15, 0.12), Vector3(1.72, 2.08, 0.36), seam_m, root)
	trim_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trim_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var fl_lbl := Label3D.new()
	fl_lbl.text = "FL 100 // LIFT A3"
	fl_lbl.font_size = 28
	fl_lbl.pixel_size = 0.0062
	fl_lbl.modulate = Color("#7af8ff")
	fl_lbl.outline_size = 5
	fl_lbl.outline_modulate = Color(0.02, 0.06, 0.10, 0.95)
	fl_lbl.shaded = false
	fl_lbl.position = Vector3(0.0, 4.46, 0.50)
	root.add_child(fl_lbl)


func _build_panoramic_nocturnal_skyline(x_min: float, x_max: float) -> void:
	## Deep nocturnal storm-lit mega-skyline view 100 stories below across Z = -13.5 .. -122.0:
	## Strictly separated non-overlapping Z-layers:
	##   - Aerial Traffic Lane A: Z = -13.5 .. -17.5 (clear behind glass at Z = -6.1)
	##   - MegaTower Tier 1 (L3): Z = -24.3 .. -31.7 (centers -26.5..-29.5)
	##   - Cloud Band 0 + Aerial Traffic Lane B: Z = -35.5 .. -41.5
	##   - MegaTower Tier 2 (L4): Z = -51.0 .. -62.0 (centers -54.0..-58.5)
	##   - Cloud Band 1: Z = -68.0
	##   - MegaTower Tier 3 (L5): Z = -84.0 .. -98.0 (centers -88.0..-94.0)
	##   - Cloud Band 2 (-104), Horizon Glow (-112), Nocturnal Sky Backdrop (-122)
	var mid_x := (x_min + x_max) * 0.5

	# Deep nocturnal atmospheric backdrop veil at Z = -122
	var sky_mat := StandardMaterial3D.new()
	sky_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_mat.albedo_color = Color("#071324")
	var sky_plane := _create_visual_box("NocturnalSkyBackdrop", Vector3(178.0, 76.0, 0.4), Vector3(mid_x, 8.0, -122.0), sky_mat, _backdrop_root)
	sky_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Distant storm-horizon glow strip far below the cloud ceiling
	var horiz_mat := StandardMaterial3D.new()
	horiz_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	horiz_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	horiz_mat.albedo_color = Color(0.16, 0.38, 0.54, 0.38)
	var hglow := _create_visual_box("StormHorizonGlow", Vector3(170.0, 14.0, 0.2), Vector3(mid_x, -11.5, -112.0), horiz_mat, _backdrop_root)
	hglow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# High-altitude storm cloud strata strictly placed in inter-tier gaps (ZERO tower clipping!)
	var cloud_specs := [
		{"y": -3.2, "z": -35.5, "h": 2.6, "a": 0.16},
		{"y": 1.2, "z": -68.0, "h": 3.8, "a": 0.20},
		{"y": 6.2, "z": -104.0, "h": 4.6, "a": 0.18},
	]
	for ci in range(cloud_specs.size()):
		var cs: Dictionary = cloud_specs[ci]
		var cmat := StandardMaterial3D.new()
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat.albedo_color = Color(0.24, 0.44, 0.60, float(cs["a"]))
		var cb := _create_visual_box("StormCloudBand_%d" % ci, Vector3(160.0, float(cs["h"]), 0.2), Vector3(mid_x, float(cs["y"]), float(cs["z"])), cmat, _backdrop_root)
		cb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var win_cyan := _make_emissive_mat(Color("#86f4ff"), Color("#42dcff"), 1.25)
	var win_amber := _make_emissive_mat(Color("#ffd68c"), Color("#ff9e3d"), 1.15)
	var win_pale := _make_emissive_mat(Color("#dcf6ff"), Color("#78d4f0"), 0.98)

	# 3 Strictly Non-Overlapping Depth Tiers of Towering Nocturnal Megastructures
	var tier_cfgs := [
		{"z_base": -26.5, "z_jit": 3.0, "col": Color("#0f1e30"), "count": 9, "x0": -12.0, "step": 10.6, "w_min": 3.4, "top_y": 7.5},
		{"z_base": -54.0, "z_jit": 4.5, "col": Color("#0b1726"), "count": 10, "x0": -22.0, "step": 11.4, "w_min": 4.6, "top_y": 13.0},
		{"z_base": -88.0, "z_jit": 6.0, "col": Color("#08111e"), "count": 11, "x0": -34.0, "step": 13.0, "w_min": 6.0, "top_y": 19.0},
	]
	for tier_idx in range(tier_cfgs.size()):
		var tc: Dictionary = tier_cfgs[tier_idx]
		var t_mat := StandardMaterial3D.new()
		t_mat.albedo_color = tc["col"]
		t_mat.metallic = 0.52
		t_mat.roughness = 0.44
		var cnt: int = int(tc["count"])
		for ti in range(cnt):
			var tx := float(tc["x0"]) + float(ti) * float(tc["step"]) + float((ti * 7 + tier_idx * 3) % 4) * 0.45
			var tz := float(tc["z_base"]) - float((ti * 3 + tier_idx) % 4) * (float(tc["z_jit"]) * 0.33)
			var tw := float(tc["w_min"]) + float((ti + tier_idx) % 3) * 1.1
			var td := tw * 0.80
			var th := 42.0 + float((ti * 5 + tier_idx * 2) % 6) * 4.5
			var top_y := float(tc["top_y"]) + float((ti * 3) % 5) * 2.4 - 6.0
			var center_y := top_y - th * 0.5
			_create_visual_box("MegaTower_T%d_%d" % [tier_idx, ti], Vector3(tw, th, td), Vector3(tx, center_y, tz), t_mat, _backdrop_root)

			var accent_m := win_cyan if ((ti + tier_idx) % 3 == 0) else (win_amber if ((ti + tier_idx) % 3 == 1) else win_pale)
			var front_z := tz + td * 0.5 + 0.08
			# Crisp vertical architectural accent strip & floor window bands
			var vstrip := _create_visual_box("TowerEdge_T%d_%d" % [tier_idx, ti], Vector3(0.18, th * 0.86, 0.08), Vector3(tx - tw * 0.40, center_y + 1.0, front_z), accent_m, _backdrop_root)
			vstrip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for row in range(6):
				var wy := top_y - 2.2 - float(row) * 3.1
				var wband := _create_visual_box("TowerWin_T%d_%d_%d" % [tier_idx, ti, row], Vector3(tw * 0.68, 0.24, 0.06), Vector3(tx + 0.12, wy, front_z), accent_m, _backdrop_root)
				wband.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

			# Spire Antenna + Faceted Sci-Fi Blinking Red Aviation Beacon (ZERO SphereMesh!)
			if (ti + tier_idx) % 2 == 0:
				var ant_h := 3.8 + float(ti % 3) * 1.6
				_create_cylinder("TowerAntenna_T%d_%d" % [tier_idx, ti], 0.09, ant_h, Vector3(tx, top_y + ant_h * 0.5, tz), Vector3.ZERO, _dark_frame_mat, _backdrop_root, 6)
				var bmat := _make_emissive_mat(Color("#ff3c4e"), Color("#ff1a32"), 2.1)
				var b_rad := 0.20 + float(tier_idx) * 0.07
				var beacon_root := Node3D.new()
				beacon_root.name = "AviationBeacon_T%d_%d" % [tier_idx, ti]
				beacon_root.position = Vector3(tx, top_y + ant_h + 0.16, tz)
				_backdrop_root.add_child(beacon_root)
				# Faceted 6-sided diamond beacon emitter
				var b_top := MeshInstance3D.new()
				var bcm_t := CylinderMesh.new()
				bcm_t.top_radius = 0.02
				bcm_t.bottom_radius = b_rad
				bcm_t.height = b_rad * 1.25
				bcm_t.radial_segments = 6
				b_top.mesh = bcm_t
				b_top.material_override = bmat
				b_top.position = Vector3(0.0, b_rad * 0.62, 0.0)
				b_top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				beacon_root.add_child(b_top)
				var b_bot := MeshInstance3D.new()
				var bcm_b := CylinderMesh.new()
				bcm_b.top_radius = b_rad
				bcm_b.bottom_radius = 0.02
				bcm_b.height = b_rad * 1.25
				bcm_b.radial_segments = 6
				b_bot.mesh = bcm_b
				b_bot.material_override = bmat
				b_bot.position = Vector3(0.0, -b_rad * 0.62, 0.0)
				b_bot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				beacon_root.add_child(b_bot)
				_aviation_beacons.append({
					"mat": bmat,
					"phase": float(ti) * 1.13 + float(tier_idx) * 2.1
				})

	# Passing Aerial Spinner Traffic Light-Streaks gliding cleanly inside Lane A (-13.5..-17.5) & Lane B (-37.5..-41.5)
	var spinner_lanes := [-13.8, -15.6, -17.2, -37.5, -39.2, -41.0, -14.6, -38.4]
	for di in range(spinner_lanes.size()):
		var spinner := Node3D.new()
		spinner.name = "AerialSpinnerTraffic_%d" % di
		var dir := 1.0 if (di % 2 == 0) else -1.0
		var dy := -1.2 + float(di) * 1.25
		var dz: float = float(spinner_lanes[di])
		spinner.position = Vector3(x_min + float(di) * 8.5, dy, dz)
		_backdrop_root.add_child(spinner)
		_create_visual_box("SpinnerChassis", Vector3(1.55, 0.36, 0.62), Vector3.ZERO, _dark_frame_mat, spinner)
		var head_m := _make_emissive_mat(Color("#a8fbff"), Color("#4ef0ff"), 1.80)
		var tail_m := _make_emissive_mat(Color("#ff566c"), Color("#ff2442"), 1.72)
		_create_visual_box("SpinnerHeadlight", Vector3(0.32, 0.14, 0.42), Vector3(dir * 0.82, 0.0, 0.0), head_m, spinner)
		var streak := _create_visual_box("SpinnerLightStreak", Vector3(3.6, 0.09, 0.14), Vector3(-dir * 2.35, 0.0, 0.0), tail_m if dir > 0.0 else head_m, spinner)
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_service_drones.append({
			"node": spinner,
			"base_y": dy,
			"speed": dir * (5.4 + float(di % 4) * 1.8),
			"min_x": -18.0,
			"max_x": 86.0,
			"phase": float(di) * 1.35
		})


func _build_laser_security_turnstile(x_pos: float) -> void:
	var root := Node3D.new()
	root.name = "SecurityTurnstile_%d" % int(x_pos)
	root.position = Vector3(x_pos, 0.0, -0.30)
	_world_root.add_child(root)

	# Twin brushed-titanium security scanner bollards + chamfered overhead arch (never blocks camera/player)
	_create_visual_box("TurnstilePostBack", Vector3(0.28, 3.35, 0.30), Vector3(0.0, 1.68, -1.68), _titanium_mat, root)
	_create_visual_box("TurnstilePostPlinth", Vector3(0.44, 0.58, 0.48), Vector3(0.0, 0.29, -1.68), _dark_frame_mat, root)
	_create_visual_box("TurnstileBaseFront", Vector3(0.36, 0.64, 0.38), Vector3(0.0, 0.32, 1.25), _dark_frame_mat, root)
	var front_cap := _create_visual_box("TurnstileFrontBevel", Vector3(0.32, 0.18, 0.32), Vector3(0.0, 0.68, 1.22), _titanium_mat, root)
	front_cap.rotation_degrees.x = -22.0
	_create_visual_box("TurnstileArchTop", Vector3(0.36, 0.22, 2.2), Vector3(0.0, 3.36, -0.75), _dark_frame_mat, root)
	var arch_knee := _create_visual_box("TurnstileArchKnee", Vector3(0.30, 0.62, 0.30), Vector3(0.0, 3.06, -1.46), _titanium_mat, root)
	arch_knee.rotation_degrees.x = 38.0
	var scan_m := _make_emissive_mat(Color("#6cf8ff"), Color("#34e8ff"), 1.30)
	var strip := _create_visual_box("TurnstileScanLED", Vector3(0.06, 2.75, 0.06), Vector3(0.0, 1.65, -1.52), scan_m, root)
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var front_led := _create_visual_box("TurnstileFrontLED", Vector3(0.26, 0.05, 0.05), Vector3(0.0, 0.58, 1.08), scan_m, root)
	front_led.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var holo_pane := _create_visual_box("TurnstileHoloField", Vector3(0.04, 2.85, 1.65), Vector3(0.0, 1.70, -0.72), _glass_mat, root)
	holo_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_syndicate_holo_logo(pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "SyndicateHoloLogo"
	root.position = pos
	_world_root.add_child(root)

	var spin := Node3D.new()
	spin.name = "SyndicateLogoSpinner"
	spin.set_meta("spin_y", 0.72)
	root.add_child(spin)

	var holo_m := _make_emissive_mat(Color("#76f8ff"), Color("#38e4ff"), 1.40)
	var outer := MeshInstance3D.new()
	var ot := TorusMesh.new()
	ot.inner_radius = 1.02
	ot.outer_radius = 1.14
	ot.rings = 6
	ot.ring_segments = 6
	outer.mesh = ot
	outer.material_override = holo_m
	outer.rotation_degrees.x = 90.0
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spin.add_child(outer)

	var core_d := _create_visual_box("HoloDiamond", Vector3(0.72, 0.72, 0.14), Vector3.ZERO, holo_m, spin)
	core_d.rotation_degrees.z = 45.0
	core_d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_holo_spinners.append(spin)

	var lbl := Label3D.new()
	lbl.text = "SPIRECORP // LAZARUS DIVISION"
	lbl.font_size = 24
	lbl.pixel_size = 0.0056
	lbl.modulate = Color("#82f8ff")
	lbl.outline_size = 4
	lbl.outline_modulate = Color(0.02, 0.08, 0.12, 0.90)
	lbl.shaded = false
	lbl.position = Vector3(0.0, -1.48, 0.10)
	root.add_child(lbl)


# ==============================================================================
# SUB-ZONE 2: LAZARUS BIO-LAB & CRYO-CONTAINMENT WING (X = +68 .. +155)
# ==============================================================================

func _build_subzone_2_biolab() -> void:
	_create_visual_box("BioLabBackWall", Vector3(88.0, 9.6, 1.2), Vector3(111.5, 4.8, -5.6), _bulkhead_mat_biolab)

	# Structural wall pilasters neatly framing Cryo-Pods & leaving X = 97..111 open for PROJECT LAZARUS + Dr. Elena Vance!
	for px in [68.5, 79.5, 91.5, 97.5, 110.5, 118.5, 129.5, 140.5, 152.5]:
		_build_wall_pilaster(px, -4.95, 8.6, false)

	# Sleek architectural dado/frieze rails & recessed backlit Bio-Lab glass bays (framing, zero overlap with PROJECT LAZARUS!)
	_create_visual_box("BioLabDadoRail", Vector3(87.0, 0.14, 0.24), Vector3(111.5, 1.34, -4.94), _titanium_mat)
	_create_visual_box("BioLabFriezeRail", Vector3(87.0, 0.16, 0.26), Vector3(111.5, 5.46, -4.94), _titanium_mat)
	for bay_x in [76.0, 86.0, 124.5, 135.5, 147.0]:
		_build_recessed_architectural_bay(bay_x, 3.25, -4.96, 3.6, 2.85, Color("#3cf4d8"))

	for vx in [71.5, 121.0, 143.0]:
		_build_recessed_vent_louver(vx, 2.35, -4.96, 1.75, 1.35, Color("#2ae8c0"))
	for cx in [82.0, 132.0]:
		_build_wall_diagnostic_console(cx, -4.82, Color("#3cf2cc"))

	for lx in [76.0, 90.0, 104.0, 118.0, 132.0, 146.0]:
		_build_overhead_light_coffer(lx, 8.22, -0.75, 5.2, Color("#bcf5f0"), Color("#42ebd6"), 2.02, 14.0)

	# === FIX PROJECT LAZARUS SIGNAGE FRAMING ===
	# Grand architectural header mounted cleanly at Y = 5.18 (>= 4.2, completely above AlcoveLintel & below top HUD!),
	# with ZERO catwalk or enemy patrol ever overlapping X = 94..114!
	_spawn_spire_sign("Sign_ProjectLazarus", "PROJECT LAZARUS // BIO-LAB", Vector3(104.0, 5.18, -4.82), Vector2(8.8, 1.04), Color("#46f6d0"), Color("#07181e"))
	_spawn_spire_sign("Sign_BioLabArchive", "CRYO-ARCHIVE // GALLERY 02", Vector3(126.0, 5.25, -4.82), Vector2(7.8, 0.96), Color("#6cf4ff"), Color("#081620"))
	_spawn_spire_sign("Sign_ServerWing", "NEURAL SERVER SPIRE ->", Vector3(148.5, 5.25, -4.82), Vector2(7.0, 0.94), Color("#ffae42"), Color("#0d151e"))

	# 7 Illuminated Lazarus Cryo-Pods cleanly flanking the central Elena Vance alcove (X = 104)
	var pod_xs := [76.0, 86.0, 95.0, 113.5, 123.5, 133.5, 143.5]
	for i in range(pod_xs.size()):
		_spawn_lazarus_cryo_pod(Vector3(pod_xs[i], 0.0, -3.80), i + 1, int(pod_xs[i]))

	# Overhead Articulated Robotic Surgical Arms suspended from the Bio-Lab ceiling
	for sax in [78.0, 93.0, 116.0, 136.0]:
		_build_robotic_surgical_arm(Vector3(sax, 8.35, -3.10), sax)

	# === DR. ELENA VANCE'S CRACKED OBSERVATION ALCOVE (X = +104.0, Z = -2.55) ===
	_build_elena_observation_alcove(104.0)
	var elena := _spawn_named_npc("elena", "Dr. Elena Vance", "Rogue Lazarus Researcher", Vector3(104.0, 0.0, -2.55), {
		"archetype": "spire_npc_elena",
		"flip_h": true,
		"rim_color": Color("#76f6ff")
	})
	if elena != null:
		elena.name = "DrElenaVance"

	# Flanking Elevated Bio-Lab Catwalks (West: X = 73..91, East: X = 119..145 — leaving X = 91..119 WIDE OPEN for PROJECT LAZARUS!)
	var lip_m := _make_emissive_mat(Color("#7cf8ff"), Color("#42e4ff"), 1.05)

	# West Bio-Lab Mezzanine (X = 73..91)
	_create_solid_block("BioWestCatwalkDeck", Vector3(18.0, 0.22, 2.25), Vector3(82.0, CATWALK_Y - 0.11, -0.85), _floor_mat_catwalk)
	var w_lip := _create_visual_box("BioWestCatwalkLip", Vector3(18.0, 0.06, 0.08), Vector3(82.0, CATWALK_Y - 0.12, 0.28), lip_m)
	w_lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var w_rail := _create_visual_box("BioWestCatwalkGlass", Vector3(18.0, 0.90, 0.05), Vector3(82.0, CATWALK_Y + 0.48, -1.94), _glass_mat)
	w_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box("BioWestCatwalkBar", Vector3(18.0, 0.07, 0.09), Vector3(82.0, CATWALK_Y + 0.94, -1.94), _titanium_mat)
	for cx in [74.5, 82.0, 89.5]:
		_create_visual_box("BioWCol_%d" % int(cx * 10), Vector3(0.24, CATWALK_Y - 0.12, 0.24), Vector3(cx, (CATWALK_Y - 0.12) * 0.5, -1.85), _titanium_mat)
	_build_walkable_stairs("BioWestStairs", 67.5, 73.0, 0.0, CATWALK_Y, -0.85)
	_spawn_ladder(90.2, 0.0, CATWALK_Y, -0.85, {"style": Ladder3D.LadderStyle.WALL_LADDER, "title": "WEST BIO-LAB GALLERY", "bracket_depth": 0.45})

	# East Bio-Lab Mezzanine (X = 119..145)
	_create_solid_block("BioEastCatwalkDeck", Vector3(26.0, 0.22, 2.25), Vector3(132.0, CATWALK_Y - 0.11, -0.85), _floor_mat_catwalk)
	var e_lip := _create_visual_box("BioEastCatwalkLip", Vector3(26.0, 0.06, 0.08), Vector3(132.0, CATWALK_Y - 0.12, 0.28), lip_m)
	e_lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var e_rail := _create_visual_box("BioEastCatwalkGlass", Vector3(26.0, 0.90, 0.05), Vector3(132.0, CATWALK_Y + 0.48, -1.94), _glass_mat)
	e_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box("BioEastCatwalkBar", Vector3(26.0, 0.07, 0.09), Vector3(132.0, CATWALK_Y + 0.94, -1.94), _titanium_mat)
	for cx in [120.5, 132.0, 143.5]:
		_create_visual_box("BioECol_%d" % int(cx * 10), Vector3(0.24, CATWALK_Y - 0.12, 0.24), Vector3(cx, (CATWALK_Y - 0.12) * 0.5, -1.85), _titanium_mat)
	_build_walkable_stairs("BioEastStairs", 151.0, 145.0, 0.0, CATWALK_Y, -0.85)
	_spawn_ladder(120.0, 0.0, CATWALK_Y, -0.85, {"style": Ladder3D.LadderStyle.WALL_LADDER, "title": "EAST BIO-LAB GALLERY", "bracket_depth": 0.45})

	# Lazarus Bio-Archive Lore Terminal at X = +126.0 (Part 4 requirement!)
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(126.0, 0.0, -1.24), {
		"title": "Lazarus Bio-Archive Terminal", "lore_id": "lore_spire_lazarus_truth"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(82.0, CATWALK_Y, -1.25), {
		"title": "Bio-Lab Research Cache", "scrap": 28, "credits": 95, "chips": 1, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(138.0, CATWALK_Y, -1.25), {
		"title": "Cryo-Lab Containment Case", "scrap": 26, "credits": 90, "chips": 1
	})

	# Background Bio-Lab Personnel safely behind the glass line (Z <= -2.76) with natural workstation inspection pauses!
	_spawn_spire_personnel("spire_sci_biolab_1", "Lazarus Researcher", "Bio-Lab Staff", Vector3(81.0, 0.0, -2.82), {
		"archetype": "spire_npc_scientist", "flip_h": false,
		"patrol_radius": 1.85, "patrol_speed": 0.72,
		"pause_min": 3.4, "pause_max": 5.8, "walk_interval_min": 1.8, "walk_interval_max": 3.0,
		"bubble_text": "Cryo-fluid thermal balance within tolerance.",
		"talk_line": "Lazarus stasis pods draw directly from District 07's primary grid feed."
	})
	_spawn_spire_personnel("spire_sci_biolab_2", "Lead Bio-Analyst", "Bio-Lab Staff", Vector3(128.5, 0.0, -2.78), {
		"archetype": "spire_npc_scientist", "flip_h": false,
		"patrol_radius": 1.65, "patrol_speed": 0.68,
		"pause_min": 3.6, "pause_max": 6.0, "walk_interval_min": 1.6, "walk_interval_max": 2.8,
		"bubble_text": "Neural sync array at 94% saturation...",
		"talk_line": "Dr. Vance locked herself in the observation alcove after seeing the Sector 04 manifests."
	})
	_spawn_spire_personnel("spire_hazmat_biolab", "Containment Tech", "Bio-Lab Staff", Vector3(138.5, 0.0, -2.84), {
		"archetype": "spire_npc_hazmat", "flip_h": true,
		"patrol_radius": 1.75, "patrol_speed": 0.64,
		"pause_min": 3.8, "pause_max": 6.2, "walk_interval_min": 1.8, "walk_interval_max": 3.2,
		"bubble_text": "Containment seals nominal. Spec-Ops on deck.",
		"talk_line": "Containment seals at 98%. Aegis units patrol both the West and East galleries."
	})

	# Bio-Lab Combat Encounters (strictly clear of X = 94..114 around PROJECT LAZARUS & Dr. Elena Vance!)
	var b1 := _spawn_enforcer(Vector3(79.0, 0.0, -0.3), "spire_specops", "AEGIS SPEC-OPS")
	if b1 != null:
		b1.set_patrol_bounds(70.0, 91.5, -1.6, 0.85)
	var b2 := _spawn_enforcer(Vector3(82.0, CATWALK_Y, -0.75), "spire_specops", "AEGIS SPEC-OPS")
	if b2 != null:
		b2.set_patrol_bounds(74.8, 89.2, -1.55, -0.05)
		b2.add_to_group("spire_catwalk_enemies")

	var b3 := _spawn_enforcer(Vector3(121.0, 0.0, -0.3), "spire_specops", "AEGIS SPEC-OPS")
	if b3 != null:
		b3.set_patrol_bounds(115.5, 134.0, -1.6, 0.85)
	var b4 := _spawn_enforcer(Vector3(132.0, CATWALK_Y, -0.75), "spire_specops", "AEGIS SPEC-OPS")
	if b4 != null:
		b4.set_patrol_bounds(120.8, 143.2, -1.55, -0.05)
		b4.add_to_group("spire_catwalk_enemies")
	var b5 := _spawn_enforcer(Vector3(145.0, 0.0, -0.3), "spire_specops", "AEGIS SPEC-OPS")
	if b5 != null:
		b5.set_patrol_bounds(135.0, 152.0, -1.6, 0.85)
	var bd1 := _spawn_drone(Vector3(136.5, 2.25, -0.3))
	if bd1 != null:
		bd1.set_patrol_bounds(122.0, 151.0, -1.5, 0.8)


func _build_elena_observation_alcove(x_pos: float) -> void:
	var alc := Node3D.new()
	alc.name = "ElenaObservationAlcove"
	alc.position = Vector3(x_pos, 0.0, -3.20)
	_world_root.add_child(alc)

	# Recessed dark titanium observation bay framing Dr. Elena Vance cleanly below Sign_ProjectLazarus (Y=5.18)!
	_create_visual_box("AlcoveFloorPad", Vector3(6.6, 0.10, 2.5), Vector3(0.0, 0.05, 0.25), _dark_frame_mat, alc)
	_create_visual_box("AlcoveFrameL", Vector3(0.32, 3.86, 1.85), Vector3(-3.2, 1.93, 0.10), _titanium_mat, alc)
	_create_visual_box("AlcoveFrameR", Vector3(0.32, 3.86, 1.85), Vector3(3.2, 1.93, 0.10), _titanium_mat, alc)
	_create_visual_box("AlcovePlinthL", Vector3(0.46, 0.62, 1.96), Vector3(-3.2, 0.31, 0.12), _dark_frame_mat, alc)
	_create_visual_box("AlcovePlinthR", Vector3(0.46, 0.62, 1.96), Vector3(3.2, 0.31, 0.12), _dark_frame_mat, alc)
	_create_visual_box("AlcoveLintel", Vector3(6.8, 0.26, 1.88), Vector3(0.0, 3.84, 0.10), _dark_frame_mat, alc)
	for side_a in [-1.0, 1.0]:
		var alc_knee := _create_visual_box("AlcoveChamfer_%d" % int(side_a + 2), Vector3(0.28, 0.84, 1.72), Vector3(side_a * 2.86, 3.48, 0.10), _dark_frame_mat, alc)
		alc_knee.rotation_degrees.z = side_a * 42.0
		var alc_trim := _create_visual_box("AlcoveSideTrim_%d" % int(side_a + 2), Vector3(0.06, 3.25, 0.06), Vector3(side_a * 3.02, 1.92, 1.02), _make_emissive_mat(Color("#54f4e4"), Color("#2ce0d0"), 1.05), alc)
		alc_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Cracked glass side partitions (open center so Elena is crystal clear & easy to talk to)
	var gl_l := _create_visual_box("AlcoveCrackedGlassL", Vector3(1.45, 3.35, 0.06), Vector3(-2.3, 1.76, 0.88), _glass_mat, alc)
	var gl_r := _create_visual_box("AlcoveCrackedGlassR", Vector3(1.45, 3.35, 0.06), Vector3(2.3, 1.76, 0.88), _glass_mat, alc)
	gl_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gl_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Sleek dark-teal diagnostic terminal behind Elena (low bloom so Dr. Elena Vance's white lab coat pops!)
	var screen_bg_m := StandardMaterial3D.new()
	screen_bg_m.albedo_color = Color("#06161d")
	screen_bg_m.metallic = 0.55
	screen_bg_m.roughness = 0.24
	var desk_m := _make_emissive_mat(Color("#44e8d2"), Color("#22c8b4"), 0.85)
	_create_visual_box("ElenaDataDesk", Vector3(2.4, 0.92, 0.72), Vector3(0.0, 0.46, -0.65), _dark_frame_mat, alc)
	_create_visual_box("ElenaHoloScreenBg", Vector3(1.92, 0.92, 0.06), Vector3(0.0, 1.50, -0.78), screen_bg_m, alc)
	for li in range(4):
		var lw := 1.45 if (li % 2 == 0) else 0.96
		var line_m := _create_visual_box("ElenaScreenLine_%d" % li, Vector3(lw, 0.05, 0.03), Vector3(-0.12, 1.76 - float(li) * 0.18, -0.74), desk_m, alc)
		line_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Subtle amber cracked-glass caution strip along lintel
	var warn_m := _make_emissive_mat(Color("#ffbe5c"), Color("#ff9832"), 1.05)
	var wstrip := _create_visual_box("AlcoveAmberStrip", Vector3(6.2, 0.06, 0.06), Vector3(0.0, 3.70, 1.00), warn_m, alc)
	wstrip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var al := OmniLight3D.new()
	al.light_color = Color("#74f4ff")
	al.light_energy = 1.9
	al.omni_range = 7.5
	al.light_volumetric_fog_energy = 0.14
	al.position = Vector3(0.0, 2.85, 1.15)
	alc.add_child(al)


func _build_robotic_surgical_arm(mount_pos: Vector3, phase_seed: float) -> void:
	var pivot := Node3D.new()
	pivot.name = "RoboticSurgicalArm_%d" % int(mount_pos.x)
	pivot.position = mount_pos
	_world_root.add_child(pivot)

	_create_cylinder("ArmCeilingHub", 0.36, 0.34, Vector3.ZERO, Vector3.ZERO, _dark_frame_mat, pivot, 10)
	var upper := Node3D.new()
	upper.position = Vector3(0.0, -0.20, 0.0)
	pivot.add_child(upper)
	_create_visual_box("ArmUpperStrut", Vector3(0.18, 1.75, 0.18), Vector3(0.0, -0.88, 0.0), _titanium_mat, upper)
	_create_cylinder("ArmElbowJoint", 0.16, 0.28, Vector3(0.0, -1.76, 0.0), Vector3(90.0, 0.0, 0.0), _chrome_mat, upper, 8)
	var lower := Node3D.new()
	lower.position = Vector3(0.0, -1.76, 0.0)
	upper.add_child(lower)
	_create_visual_box("ArmForearm", Vector3(0.12, 1.35, 0.12), Vector3(0.0, -0.68, 0.0), _dark_frame_mat, lower)
	var laser_tip_m := _make_emissive_mat(Color("#54f8ff"), Color("#34e4ff"), 1.35)
	var tip := _create_cylinder("ArmScannerTip", 0.055, 0.24, Vector3(0.0, -1.42, 0.0), Vector3.ZERO, laser_tip_m, lower, 6)
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_surgical_arms.append({
		"upper": upper,
		"lower": lower,
		"phase": phase_seed * 0.37
	})


# ==============================================================================
# SUB-ZONE 3: NEURAL SERVER SPIRE & ELEVATED LASER-BRIDGE (X = +155 .. +242)
# ==============================================================================

func _build_subzone_3_server_spire() -> void:
	# Dramatic illuminated vertical Elevator & Optical Data Abyss backdrop (X = 152..242, Z = -7..-26)
	_create_visual_box("ServerAbyssFarWall", Vector3(94.0, 46.0, 1.0), Vector3(197.0, 0.0, -25.0), _monolith_mat, _backdrop_root)

	var chasm_strip_m := _make_emissive_mat(Color("#38d4f0"), Color("#24a8d0"), 0.96)
	for gy in [-5.0, 0.5, 6.0, 11.5]:
		_create_visual_box("ServerAbyssGirder_%d" % int(gy * 10), Vector3(92.0, 0.65, 1.4), Vector3(197.0, gy, -24.1), _dark_frame_mat, _backdrop_root)
		var cstrip := _create_visual_box("ServerAbyssStrip_%d" % int(gy * 10), Vector3(90.0, 0.11, 0.16), Vector3(197.0, gy + 0.36, -23.35), chasm_strip_m, _backdrop_root)
		cstrip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for gx in range(158, 240, 14):
		_create_visual_box("ServerAbyssButtress_%d" % gx, Vector3(1.15, 38.0, 1.85), Vector3(float(gx), 2.0, -23.8), _titanium_mat, _backdrop_root)

	for bfx in [168.0, 196.0, 224.0]:
		var bfill := OmniLight3D.new()
		bfill.light_color = Color("#3ec8f0") if bfx < 216.0 else Color("#ffae52")
		bfill.light_energy = 4.0
		bfill.omni_range = 26.0
		bfill.light_volumetric_fog_energy = 0.24
		bfill.position = Vector3(bfx, 4.8, -17.5)
		_backdrop_root.add_child(bfill)

	var abyss_glow_mat := _make_emissive_mat(Color("#1a6684"), Color("#187c9e"), 1.25)
	var abyss_floor := _create_visual_box("ServerAbyssFloor", Vector3(92.0, 0.4, 22.0), Vector3(197.0, -15.5, -14.0), abyss_glow_mat, _backdrop_root)
	abyss_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Reinforced Glass Sky-Bridge Guardrails & Structural Portal Mullions (X = 156..236)
	var bridge_glass := _create_visual_box("ServerBridgeGlassRail", Vector3(80.0, 1.12, 0.06), Vector3(196.0, 0.58, -2.38), _glass_mat)
	bridge_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box("ServerBridgeTopRail", Vector3(80.0, 0.10, 0.16), Vector3(196.0, 1.16, -2.38), _titanium_mat)
	for bx in range(158, 236, 6):
		_create_visual_box("ServerBridgePost_%d" % bx, Vector3(0.20, 1.24, 0.20), Vector3(float(bx), 0.60, -2.38), _titanium_mat)
		_create_visual_box("ServerBridgePier_%d" % bx, Vector3(0.46, 15.0, 0.46), Vector3(float(bx), -7.9, -2.6), _dark_frame_mat, _backdrop_root)
	for bmx in [160.0, 174.0, 188.0, 202.0, 216.0, 230.0]:
		_create_visual_box("ServerPortalMullion_%d" % int(bmx), Vector3(0.38, 8.6, 0.56), Vector3(bmx, 4.3, -3.55), _dark_frame_mat)
		_create_visual_box("ServerPortalPlinth_%d" % int(bmx), Vector3(0.56, 1.05, 0.72), Vector3(bmx, 0.52, -3.52), _dark_frame_mat)
		_create_visual_box("ServerPortalTrim_%d" % int(bmx), Vector3(0.46, 8.6, 0.12), Vector3(bmx, 4.3, -3.26), _titanium_mat)
		var p_knee := _create_visual_box("ServerPortalKnee_%d" % int(bmx), Vector3(0.34, 1.75, 0.48), Vector3(bmx, 7.62, -3.02), _dark_frame_mat)
		p_knee.rotation_degrees.x = 34.0
		var p_led := _create_visual_box("ServerPortalLED_%d" % int(bmx), Vector3(0.06, 2.2, 0.05), Vector3(bmx, 2.65, -3.18), _make_emissive_mat(Color("#5cf2ff"), Color("#34e2ff"), 1.05))
		p_led.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# === TOWERING DARK-TITANIUM QUANTUM SERVER MONOLITHS WITH BLINKING OPTICAL CONDUITS ===
	var opt_cyan := _make_emissive_mat(Color("#76f8ff"), Color("#38e6ff"), 1.38)
	var opt_amber := _make_emissive_mat(Color("#ffd27c"), Color("#ff9c38"), 1.28)
	for si in range(7):
		var sx := 160.0 + float(si) * 12.2
		var sz := -6.8 if (si % 2 == 0) else -10.4
		_build_quantum_server_monolith(Vector3(sx, 0.0, sz), si, opt_cyan if (si % 2 == 0) else opt_amber)

	# Vertical Illuminated Glass Service Elevators cruising inside the abyss!
	for ei in range(3):
		var ex := 172.0 + float(ei) * 26.0
		var ez := -16.5
		_create_visual_box("AbyssShaftTrack_%d" % ei, Vector3(0.22, 34.0, 0.22), Vector3(ex - 1.15, 0.0, ez), _dark_frame_mat, _backdrop_root)
		_create_visual_box("AbyssShaftTrackR_%d" % ei, Vector3(0.22, 34.0, 0.22), Vector3(ex + 1.15, 0.0, ez), _dark_frame_mat, _backdrop_root)
		var cab := Node3D.new()
		cab.name = "AbyssServiceElevator_%d" % ei
		cab.position = Vector3(ex, -6.0 + float(ei) * 5.0, ez)
		_backdrop_root.add_child(cab)
		_create_visual_box("CabShell", Vector3(2.05, 2.45, 1.25), Vector3.ZERO, _dark_frame_mat, cab)
		var cab_gl := _create_visual_box("CabGlow", Vector3(1.65, 1.55, 0.12), Vector3(0.0, 0.0, 0.65), opt_cyan if ei != 1 else opt_amber, cab)
		cab_gl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_abyss_elevators.append({"node": cab, "speed": 2.6 + float(ei) * 0.7, "phase": float(ei) * 2.1})

	# 2 Rotating Abyssal Cooling Turbines
	for ti in range(2):
		var tx := 182.0 + float(ti) * 32.0
		var ty := 2.8
		var tz := -15.5
		_create_cylinder("ServerTurbineHousing_%d" % ti, 3.6, 1.2, Vector3(tx, ty, tz - 0.5), Vector3(90.0, 0.0, 0.0), _dark_frame_mat, _backdrop_root)
		var hub := Node3D.new()
		hub.name = "ServerCoolingTurbine_%d" % ti
		hub.position = Vector3(tx, ty, tz + 0.15)
		hub.set_meta("spin_speed", 1.15 if (ti % 2 == 0) else -1.35)
		_backdrop_root.add_child(hub)
		_create_cylinder("TurbineHubCore", 0.90, 0.60, Vector3.ZERO, Vector3(90.0, 0.0, 0.0), _titanium_mat, hub)
		for bi in range(6):
			var blade := _create_visual_box("TurbineBlade_%d" % bi, Vector3(0.54, 3.25, 0.16), Vector3.ZERO, _titanium_mat, hub)
			var ang := deg_to_rad(float(bi) * 60.0)
			blade.position = Vector3(cos(ang) * 1.85, sin(ang) * 1.85, 0.0)
			blade.rotation.z = ang - PI * 0.5
		_turbines.append(hub)

	# Overhead Lighting Coffers
	for lx in [164.0, 180.0, 196.0, 212.0, 228.0]:
		var lc := Color("#b6f0ff") if lx < 220.0 else Color("#ffd29c")
		var ec := Color("#54e8ff") if lx < 220.0 else Color("#ffae42")
		_build_overhead_light_coffer(lx, 8.22, -0.75, 4.8, lc, ec, 2.38, 14.2)

	# Signage
	_spawn_spire_sign("Sign_ServerSpire", "NEURAL SERVER SPIRE // SKY-BRIDGE", Vector3(169.0, 5.15, -2.95), Vector2(8.6, 0.98), Color("#58f0ff"), Color("#081520"), true)
	_spawn_spire_sign("Sign_NeuralOverride", "NEURAL OVERRIDE // VAULT GRID", Vector3(206.0, 5.38, -2.95), Vector2(8.2, 0.96), Color("#ffae42"), Color("#0d151e"), true)
	_spawn_spire_sign("Sign_Gate02", "BLAST GATE 02 // EXECUTIVE GALLERY", Vector3(231.0, 5.15, -2.95), Vector2(8.4, 0.98), Color("#6cf4ff"), Color("#091520"), true)

	# === WALKABLE ELEVATED TACTICAL CATWALK (Y = 3.5, X = 172..226) ===
	_create_solid_block("ServerCatwalkW", Vector3(26.0, 0.22, 2.25), Vector3(185.0, CATWALK_Y - 0.11, -0.85), _floor_mat_catwalk)
	var cat_landing := _create_pass_through_slab("ServerCatwalkLanding", Vector3(2.0, 0.22, 2.25), Vector3(199.0, CATWALK_Y - 0.11, -0.85), _floor_mat_catwalk)
	_create_solid_block("ServerCatwalkE", Vector3(26.0, 0.22, 2.25), Vector3(213.0, CATWALK_Y - 0.11, -0.85), _floor_mat_catwalk)
	var lip_m := _make_emissive_mat(Color("#7cf8ff"), Color("#42e4ff"), 1.15)
	var s_lip := _create_visual_box("ServerCatwalkLip", Vector3(54.0, 0.06, 0.08), Vector3(199.0, CATWALK_Y - 0.12, 0.28), lip_m)
	s_lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s_rail := _create_visual_box("ServerCatwalkGlass", Vector3(54.0, 0.92, 0.05), Vector3(199.0, CATWALK_Y + 0.48, -1.94), _glass_mat)
	s_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box("ServerCatwalkBar", Vector3(54.0, 0.07, 0.09), Vector3(199.0, CATWALK_Y + 0.96, -1.94), _titanium_mat)
	for cx in [173.5, 185.0, 195.5, 202.5, 214.0, 224.5]:
		_create_visual_box("ServerCatCol_%d" % int(cx * 10), Vector3(0.24, CATWALK_Y - 0.12, 0.24), Vector3(cx, (CATWALK_Y - 0.12) * 0.5, -1.85), _titanium_mat)
		_create_visual_box("ServerCatBase_%d" % int(cx * 10), Vector3(0.42, 0.44, 0.42), Vector3(cx, 0.22, -1.85), _dark_frame_mat)
		var cat_brace := _create_visual_box("ServerCatBrace_%d" % int(cx * 10), Vector3(0.18, 0.92, 0.22), Vector3(cx, CATWALK_Y - 0.52, -1.52), _dark_frame_mat)
		cat_brace.rotation_degrees.x = 40.0

	_build_walkable_stairs("ServerWestStairs", 165.0, 172.0, 0.0, CATWALK_Y, -0.85)
	_build_walkable_stairs("ServerEastStairs", 233.0, 226.0, 0.0, CATWALK_Y, -0.85)
	_spawn_ladder(199.0, 0.0, CATWALK_Y, -0.85, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "SERVER SPIRE TACTICAL CATWALK",
		"bracket_depth": 0.45,
		"pass_through_body": cat_landing
	})

	# Floor hazard stripes
	_build_floor_hazard_strip(206.0, -1.25, 2.6, 0.55, false)
	_build_floor_hazard_strip(213.0, -0.30, 0.72, 3.0, true)
	_build_floor_hazard_strip(220.0, -0.30, 0.55, 2.8, true)
	_build_floor_hazard_strip(229.0, -0.30, 0.55, 2.8, true)
	_build_floor_hazard_strip(236.2, -0.30, 0.72, 3.1, false)
	_build_floor_hazard_strip(239.8, -0.30, 0.72, 3.1, false)

	# === NEURAL OVERRIDE CONSOLE (X = +206.0, [E] or [Q] Hack to drop Vault Security Grid & unlock Blast Gate #2!) ===
	var override_term := _spawn_prop(InteractableProp.PropKind.BIOLAB_OVERRIDE, Vector3(206.0, 0.0, -1.15), {
		"title": "Neural Override Console", "ram_cost": 1
	})
	if override_term != null:
		override_term.name = "SpireNeuralOverrideConsole"
		override_term.biolab_override_activated.connect(_on_neural_override_activated)

	# Laser Bridge Security Grid (disabled either by Vault Laser Relay at X=197 or Neural Override Console at X=206!)
	_vault_gate = _spawn_prop(InteractableProp.PropKind.HACKABLE_GATE, Vector3(213.0, 0.0, 0.0), {
		"ram_cost": 1
	})
	if _vault_gate != null:
		_vault_gate.name = "SpireLaserVaultGantry"

	var vault_relay := _spawn_prop(InteractableProp.PropKind.JUNCTION_BOX, Vector3(197.0, 0.0, -1.25), {
		"ram_cost": 1, "action_label": "HACK BRIDGE LASER RELAY"
	})
	if vault_relay != null:
		vault_relay.name = "SpireLaserVaultRelay"
		vault_relay.junction_hacked.connect(_on_vault_relay_hacked)

	_spawn_timed_laser_barrier(220.0, 0.0)
	_spawn_timed_laser_barrier(229.0, 1.9)

	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(188.0, CATWALK_Y, -1.25), {
		"title": "Server Spire Tactical Cache", "scrap": 30, "credits": 100, "chips": 1, "stims": 1
	})

	# Sub-Zone 3 Combat: Introduces Aegis Hard-Light Shieldbearer Elite!
	var s1 := _spawn_enforcer(Vector3(163.5, 0.0, -0.3), "spire_specops", "AEGIS SPEC-OPS")
	if s1 != null:
		s1.set_patrol_bounds(156.5, 173.0, -1.6, 0.85)
	var s2 := _spawn_enforcer(Vector3(179.0, 0.0, -0.3), "spire_aegis_shieldbearer", "AEGIS SHIELDBEARER")
	if s2 != null:
		s2.set_patrol_bounds(172.0, 194.0, -1.6, 0.85)
	var s3 := _spawn_enforcer(Vector3(186.0, CATWALK_Y, -0.75), "spire_specops", "AEGIS SPEC-OPS")
	if s3 != null:
		s3.set_patrol_bounds(174.0, 196.5, -1.55, -0.05)
		s3.add_to_group("spire_catwalk_enemies")
	var sd1 := _spawn_drone(Vector3(195.0, 2.35, -0.3))
	if sd1 != null:
		sd1.set_patrol_bounds(178.0, 212.0, -1.5, 0.8)
	var s4 := _spawn_enforcer(Vector3(212.0, CATWALK_Y, -0.75), "spire_specops", "AEGIS SPEC-OPS")
	if s4 != null:
		s4.set_patrol_bounds(201.5, 224.0, -1.55, -0.05)
		s4.add_to_group("spire_catwalk_enemies")
	var s5 := _spawn_enforcer(Vector3(217.0, 0.0, -0.3), "spire_aegis_shieldbearer", "AEGIS SHIELDBEARER")
	if s5 != null:
		s5.set_patrol_bounds(208.0, 234.0, -1.6, 0.85)
	var sd2 := _spawn_drone(Vector3(231.0, 2.25, -0.3))
	if sd2 != null:
		sd2.set_patrol_bounds(218.0, 235.5, -1.5, 0.8)

	# Heavy Hydraulic Blast Gate #2 at X = +238.0 (unlocked by Neural Override Console at X = +206.0!)
	var qm := get_node_or_null("/root/QuestManager")
	var gate2_already_open := qm != null and (bool(qm.get("spire_biolab_overridden")) or bool(qm.call("is_quest_completed", "act3_01_spire_breach")))
	_spawn_blast_gate("gate_2", 238.0, "bio_quarantine", gate2_already_open, false)
	if gate2_already_open:
		unlock_and_open_blast_gate("gate_2", true)
		_on_vault_relay_hacked(true)


func _build_quantum_server_monolith(pos: Vector3, idx: int, led_mat: Material) -> void:
	var mono := Node3D.new()
	mono.name = "QuantumServerMonolith_%d" % idx
	mono.position = pos
	_backdrop_root.add_child(mono)

	_create_visual_box("MonolithShaft", Vector3(2.8, 24.0, 2.2), Vector3(0.0, 1.5, 0.0), _monolith_mat, mono)
	_create_visual_box("MonolithCoreInset", Vector3(2.15, 23.6, 0.36), Vector3(0.0, 1.5, 1.02), _dark_frame_mat, mono)
	for side in [-1.0, 1.0]:
		_create_visual_box("MonolithArmor_%d" % int(side + 2), Vector3(0.36, 24.4, 2.42), Vector3(side * 1.44, 1.5, 0.02), _titanium_mat, mono)
		var chamfer := _create_visual_box("MonolithChamfer_%d" % int(side + 2), Vector3(0.26, 24.2, 0.44), Vector3(side * 1.24, 1.5, 1.12), _dark_frame_mat, mono)
		chamfer.rotation_degrees.y = side * 35.0
		_create_cylinder("MonolithConduit_%d" % int(side + 2), 0.09, 23.8, Vector3(side * 1.66, 1.5, 0.65), Vector3.ZERO, _copper_pipe_mat if idx % 2 == 1 else _dark_frame_mat, mono, 8)
	# Stepped horizontal heat-sink collars breaking up vertical monolith silhouettes
	for cy in [-2.6, 1.8, 6.2]:
		_create_visual_box("MonolithCollar_%d" % int(cy * 10), Vector3(3.38, 0.42, 2.66), Vector3(0.0, cy, 0.04), _dark_frame_mat, mono)
		_create_visual_box("MonolithCollarRim_%d" % int(cy * 10), Vector3(3.46, 0.10, 2.74), Vector3(0.0, cy + 0.22, 0.04), _titanium_mat, mono)
	# Vertical optical data conduits running full height
	for ox in [-0.74, 0.74]:
		var opt := _create_visual_box("OpticalConduit_%d" % int(ox * 10), Vector3(0.11, 22.0, 0.12), Vector3(ox, 1.5, 1.24), led_mat, mono)
		opt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Stacked blinking quantum blade rows with recessed titanium shrouds
	for ri in range(8):
		var ry := -2.0 + float(ri) * 1.45
		_create_visual_box("QuantumBladeShroud_%d" % ri, Vector3(1.28, 0.34, 0.14), Vector3(0.0, ry, 1.18), _titanium_mat, mono)
		var bar := _create_visual_box("QuantumBlade_%d" % ri, Vector3(1.12, 0.11, 0.08), Vector3(0.0, ry, 1.26), led_mat, mono)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ==============================================================================
# SUB-ZONE 4: AEGIS TACTICAL GAUNTLET & DIRECTOR'S OBSERVATION GALLERY (X = +242..+312)
# ==============================================================================

func _build_subzone_4_tactical_gallery() -> void:
	_create_visual_box("GalleryBackWall", Vector3(70.0, 9.6, 1.2), Vector3(276.0, 4.8, -5.6), _bulkhead_mat_clinical)

	for px in [243.0, 255.0, 265.0, 279.0, 289.0, 302.0]:
		_build_wall_pilaster(px, -4.95, 8.6, px >= 295.0)

	# Executive Gallery dado/frieze rails & recessed amber/cyan backlit glass observation bays
	_create_visual_box("GalleryDadoRail", Vector3(69.0, 0.14, 0.24), Vector3(276.0, 1.34, -4.94), _titanium_mat)
	_create_visual_box("GalleryFriezeRail", Vector3(69.0, 0.16, 0.26), Vector3(276.0, 5.46, -4.94), _titanium_mat)
	_build_recessed_architectural_bay(249.5, 3.25, -4.96, 4.8, 2.9, Color("#52f0ff"))
	_build_recessed_architectural_bay(272.0, 3.25, -4.96, 6.2, 2.9, Color("#ffae42"))
	_build_recessed_architectural_bay(284.0, 3.25, -4.96, 4.4, 2.9, Color("#52f0ff"))
	_build_recessed_architectural_bay(295.5, 3.25, -4.96, 4.8, 2.9, Color("#ff465c"))

	for lx in [250.0, 264.0, 278.0, 292.0, 303.0]:
		var near_vault: bool = float(lx) >= 296.0
		_build_overhead_light_coffer(float(lx), 8.22, -0.75, 4.6, Color("#ffd0c4") if near_vault else Color("#c2eeff"), Color("#ff504c") if near_vault else Color("#52ecff"), 2.15, 13.8)

	# Signage
	_spawn_spire_sign("Sign_ExecGallery", "DIRECTOR'S GALLERY // AEGIS ARMORY", Vector3(256.0, 5.20, -4.82), Vector2(8.6, 0.98), Color("#6cf4ff"), Color("#091622"))
	_spawn_spire_sign("Sign_ReactorVault", "REACTOR BLAST VAULT // LAZARUS CORE", Vector3(297.5, 5.20, -4.82), Vector2(8.6, 1.00), Color("#ff465c"), Color("#160a10"))

	# 3 Illuminated Glass Aegis Exo-Armor Display Alcoves
	for ax in [249.5, 283.5, 296.0]:
		_build_aegis_armor_display(Vector3(ax, 0.0, -4.10))

	# Centerpiece Holographic City-Grid Tactical Table (Sector 04 + District 07 conduits feeding the Spire!)
	_build_holographic_city_grid_table(Vector3(272.0, 0.0, -3.55))

	# Holographic Director Orlov Transmission Projector #2 (X = +262.0, non-blocking!)
	_build_vex_holo_projector(
		"VexHoloProjector_02",
		Vector3(262.0, 0.0, -2.25),
		256.0,
		"spire_holo_02",
		"Port Sector 07's power and Sector 04's minds converge inside my Reactor Core. Aegis Guard — erase them."
	)

	# Executive Lore Terminal at X = +280.0 (Part 4 requirement!)
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(280.0, 0.0, -1.24), {
		"title": "Executive Neural Upload Manifest", "lore_id": "lore_spire_neural_upload"
	})

	# Emergency Med-Cache before Reactor Blast Vault
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(301.5, 0.0, -1.25), {
		"title": "Vault Emergency Med-Cache", "scrap": 32, "credits": 110, "stims": 2
	})

	_build_floor_hazard_strip(306.2, -0.30, 0.78, 3.2, true)
	_build_floor_hazard_strip(309.8, -0.30, 0.78, 3.2, true)

	# Aegis Elite Squad Ambush (strictly clamped <= 304.5 inside Sub-Zone 4!)
	var g1 := _spawn_enforcer(Vector3(255.0, 0.0, -0.3), "spire_specops", "AEGIS SPEC-OPS")
	if g1 != null:
		g1.set_patrol_bounds(244.0, 268.0, -1.6, 0.85)
	var g2 := _spawn_enforcer(Vector3(274.5, 0.0, -0.3), "spire_aegis_shieldbearer", "AEGIS SHIELDBEARER")
	if g2 != null:
		g2.set_patrol_bounds(264.0, 288.0, -1.6, 0.85)
	var gd1 := _spawn_drone(Vector3(284.5, 2.25, -0.3))
	if gd1 != null:
		gd1.set_patrol_bounds(268.0, 302.0, -1.5, 0.8)
	var g3 := _spawn_enforcer(Vector3(292.5, 0.0, -0.3), "spire_aegis_shieldbearer", "AEGIS SHIELDBEARER")
	if g3 != null:
		g3.set_patrol_bounds(282.0, 304.0, -1.6, 0.85)
	var g4 := _spawn_enforcer(Vector3(297.5, 0.0, -0.3), "spire_specops", "AEGIS SPEC-OPS")
	if g4 != null:
		g4.set_patrol_bounds(286.0, 304.5, -1.6, 0.85)

	# Colossal Armored Reactor Blast Vault (#3) at X = +308.0
	_spawn_blast_gate("gate_3", 308.0, "hex_vault", true, true)


func _build_aegis_armor_display(pos: Vector3) -> void:
	var disp := Node3D.new()
	disp.name = "AegisArmorDisplay_%d" % int(pos.x * 10)
	disp.position = pos
	_world_root.add_child(disp)

	_create_cylinder("DisplayPedestal", 0.95, 0.42, Vector3(0.0, 0.21, 0.0), Vector3.ZERO, _dark_frame_mat, disp, 12)
	_create_cylinder("DisplayCrown", 0.96, 0.36, Vector3(0.0, 3.82, 0.0), Vector3.ZERO, _dark_frame_mat, disp, 12)
	var rim_m := _make_emissive_mat(Color("#72f6ff"), Color("#38e4ff"), 1.25)
	var rbot := _create_cylinder("DisplayGlowBot", 0.84, 0.06, Vector3(0.0, 0.44, 0.0), Vector3.ZERO, rim_m, disp, 12)
	var rtop := _create_cylinder("DisplayGlowTop", 0.84, 0.06, Vector3(0.0, 3.62, 0.0), Vector3.ZERO, rim_m, disp, 12)
	rbot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rtop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# White-titanium Aegis exo-armor mannequin inside glass showcase
	var white_armor := StandardMaterial3D.new()
	white_armor.albedo_color = Color("#d8e4f0")
	white_armor.metallic = 0.72
	white_armor.roughness = 0.24
	_create_visual_box("ExoLegs", Vector3(0.52, 1.15, 0.30), Vector3(0.0, 1.05, 0.0), _dark_frame_mat, disp)
	_create_visual_box("ExoTorso", Vector3(0.76, 0.92, 0.38), Vector3(0.0, 2.08, 0.0), white_armor, disp)
	_create_visual_box("ExoPauldronL", Vector3(0.32, 0.38, 0.44), Vector3(-0.52, 2.38, 0.0), white_armor, disp)
	_create_visual_box("ExoPauldronR", Vector3(0.32, 0.38, 0.44), Vector3(0.52, 2.38, 0.0), white_armor, disp)
	_create_cylinder("ExoHelm", 0.22, 0.42, Vector3(0.0, 2.84, 0.0), Vector3.ZERO, white_armor, disp, 10)
	var visor := _create_visual_box("ExoVisor", Vector3(0.34, 0.08, 0.26), Vector3(0.0, 2.86, 0.14), rim_m, disp)
	visor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var glass_case := _create_cylinder("DisplayGlass", 0.86, 3.16, Vector3(0.0, 2.04, 0.0), Vector3.ZERO, _glass_mat, disp, 16)
	glass_case.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_holographic_city_grid_table(pos: Vector3) -> void:
	var tbl := Node3D.new()
	tbl.name = "HolographicCityGridTable"
	tbl.position = pos
	_world_root.add_child(tbl)

	# Sculpted dark-titanium console table plinth with beveled corner buttresses & rim glow
	_create_visual_box("TablePedestal", Vector3(5.4, 0.85, 2.0), Vector3(0.0, 0.425, 0.0), _dark_frame_mat, tbl)
	_create_visual_box("TableBaseSkirt", Vector3(5.9, 0.18, 2.32), Vector3(0.0, 0.09, 0.0), _titanium_mat, tbl)
	for sx_t in [-2.68, 2.68]:
		var buttress := _create_visual_box("TableButtress_%d" % int(sx_t * 10), Vector3(0.28, 0.84, 2.18), Vector3(sx_t, 0.44, 0.0), _titanium_mat, tbl)
		buttress.rotation_degrees.z = -signf(sx_t) * 14.0
	_create_visual_box("TableDeck", Vector3(6.2, 0.18, 2.45), Vector3(0.0, 0.92, 0.0), _titanium_mat, tbl)

	var holo_cyan := _make_emissive_mat(Color("#6cf8ff"), Color("#34e4ff"), 1.32)
	var holo_amber := _make_emissive_mat(Color("#ffbe52"), Color("#ff8e28"), 1.32)
	var holo_crim := _make_emissive_mat(Color("#ff4258"), Color("#ff203c"), 1.45)

	# Glowing tabletop emitter surface
	var surf := _create_visual_box("HoloGridBase", Vector3(5.6, 0.04, 1.95), Vector3(0.0, 1.03, 0.0), holo_cyan, tbl)
	surf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Miniature Sector 04 blocks (West), District 07 Siphon Substation (Mid), and towering Syndicate Spire (East)
	for bi in range(8):
		var bx := -2.35 + float(bi) * 0.44
		var bh := 0.35 + float((bi * 3) % 4) * 0.24
		var bmat := holo_cyan if bi < 4 else holo_amber
		var bldg := _create_visual_box("HoloBlock_%d" % bi, Vector3(0.24, bh, 0.28), Vector3(bx, 1.05 + bh * 0.5, -0.15 + float(bi % 2) * 0.38), bmat, tbl)
		bldg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Central miniature Syndicate Spire hologram & pulsing siphon conduit beams feeding into it!
	var spire_h := _create_cylinder("HoloSpireTower", 0.22, 2.05, Vector3(1.85, 2.08, 0.0), Vector3.ZERO, holo_crim, tbl, 8)
	spire_h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var conduit_line := _create_visual_box("HoloSiphonBeam", Vector3(3.8, 0.05, 0.05), Vector3(-0.1, 1.62, 0.0), holo_amber, tbl)
	conduit_line.rotation_degrees.z = 14.0
	conduit_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var t_lbl := Label3D.new()
	t_lbl.text = "S04 + D07 SIPHON CONDUIT -> SPIRE CORE"
	t_lbl.font_size = 22
	t_lbl.pixel_size = 0.0046
	t_lbl.modulate = Color("#7cf8ff")
	t_lbl.outline_size = 4
	t_lbl.outline_modulate = Color(0.02, 0.06, 0.10, 0.92)
	t_lbl.shaded = false
	t_lbl.position = Vector3(0.0, 3.25, 0.12)
	tbl.add_child(t_lbl)

	var tl := OmniLight3D.new()
	tl.light_color = Color("#54ecff")
	tl.light_energy = 1.85
	tl.omni_range = 7.2
	tl.light_volumetric_fog_energy = 0.14
	tl.position = Vector3(0.0, 2.35, 0.85)
	tbl.add_child(tl)


# ==============================================================================
# SUB-ZONE 5: REDESIGNED CRIMSON REACTOR CORE & DIRECTOR VEX ARENA (X = +312..+385)
# ZERO FLAT RED RECTANGLES!
# ==============================================================================

func _build_subzone_5_reactor_core() -> void:
	# Deep crimson-obsidian armored flanking walls
	_create_visual_box("CoreBackWallW", Vector3(18.0, 10.0, 1.2), Vector3(319.0, 5.0, -5.8), _bulkhead_mat_core)
	_create_visual_box("CoreBackWallE", Vector3(18.0, 10.0, 1.2), Vector3(376.0, 5.0, -5.8), _bulkhead_mat_core)

	for px in [312.5, 320.5, 327.5, 368.5, 378.5]:
		_build_wall_pilaster(px, -5.15, 8.8, true)

	# Deep Architectural Obsidian-Titanium Chamber Enclosure (Z = -19.5, ZERO flat red rectangle louvers!)
	_create_visual_box("CoreChamberDeepWall", Vector3(68.0, 24.0, 1.0), Vector3(348.0, 5.5, -19.5), _bulkhead_mat_core, _backdrop_root)

	# Angled Heavy Obsidian-Armor Buttresses & Industrial Catwalk Galleries behind the Reactor Core (clear of gyro rings!)
	for pyx in [326.0, 333.5, 340.5, 355.5, 362.5, 370.0]:
		var lean := 7.0 if pyx < 348.0 else -7.0
		var pylon := _create_visual_box("CoreSupportPylon_%d" % int(pyx * 10), Vector3(1.10, 18.0, 1.50), Vector3(pyx, 5.0, -17.6), _bulkhead_mat_core, _backdrop_root)
		pylon.rotation_degrees.z = lean
		var p_trim := _create_visual_box("CorePylonTrim_%d" % int(pyx * 10), Vector3(0.24, 17.5, 1.62), Vector3(pyx, 5.0, -17.55), _titanium_mat, _backdrop_root)
		p_trim.rotation_degrees.z = lean

	for gy in [2.1, 6.4]:
		_create_visual_box("CoreGalleryDeck_%d" % int(gy * 10), Vector3(52.0, 0.32, 1.80), Vector3(348.0, gy, -16.8), _dark_frame_mat, _backdrop_root)
		_create_visual_box("CoreGalleryRail_%d" % int(gy * 10), Vector3(52.0, 0.08, 0.08), Vector3(348.0, gy + 1.02, -15.94), _titanium_mat, _backdrop_root)

	# Arched Reinforced Obsidian Cooling Ribs cleanly flanking the Reactor Core (ZERO overlap with center column at X=348!)
	for rx in [330.5, 338.0, 358.0, 365.5]:
		var arch_root := Node3D.new()
		arch_root.name = "ReactorCoolingRib_%d" % int(rx)
		arch_root.position = Vector3(rx, 0.0, -8.2)
		_backdrop_root.add_child(arch_root)
		var lower_rib := _create_visual_box("RibLower", Vector3(0.68, 5.2, 0.88), Vector3(0.0, 2.4, -5.8), _bulkhead_mat_core, arch_root)
		lower_rib.rotation_degrees.x = 12.0
		var upper_rib := _create_visual_box("RibUpper", Vector3(0.68, 5.4, 0.88), Vector3(0.0, 7.1, -3.6), _bulkhead_mat_core, arch_root)
		upper_rib.rotation_degrees.x = 38.0
		_create_cylinder("RibCoolantManifold", 0.16, 9.2, Vector3(0.0, 4.6, -6.4), Vector3.ZERO, _copper_pipe_mat, arch_root, 10)

	# Structural Glass Portal Mullions framing the Reactor Core Chamber (X = 328..368)
	_create_visual_box("CoreWindowParapet", Vector3(40.0, 0.92, 0.68), Vector3(348.0, 0.46, -5.35), _bulkhead_mat_core)
	_create_visual_box("CoreWindowHeader", Vector3(40.0, 1.35, 0.74), Vector3(348.0, 8.80, -5.35), _bulkhead_mat_core)
	var core_glass := _create_visual_box("CoreArmoredGlass", Vector3(39.4, 7.3, 0.08), Vector3(348.0, 4.65, -5.55), _glass_mat)
	core_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sx in [328.5, 338.2, 357.8, 367.5]:
		var lean_z := 5.5 if sx < 348.0 else -5.5
		var strut := _create_visual_box("CoreGlassStrut_%d" % int(sx * 10), Vector3(0.50, 9.5, 0.68), Vector3(sx, 4.8, -5.35), _dark_frame_mat)
		strut.rotation_degrees.z = lean_z
		var trim := _create_visual_box("CoreGlassStrutTrim_%d" % int(sx * 10), Vector3(0.16, 9.3, 0.74), Vector3(sx, 4.8, -5.31), _titanium_mat)
		trim.rotation_degrees.z = lean_z

	# === REDESIGNED CENTERPIECE ROTATING CYLINDRICAL PLASMA REACTOR COLUMN (X = 348.0, Z = -9.8 — ZERO GLASS OR WALL CLIPPING!) ===
	var core_pivot := Node3D.new()
	core_pivot.name = "LazarusReactorCoreAssembly"
	core_pivot.position = Vector3(348.0, 4.65, -9.8)
	_backdrop_root.add_child(core_pivot)

	# Heavy Upper & Lower Armored Magnetic Containment Plinths
	_create_cylinder("CorePedestalBase", 3.45, 2.2, Vector3(0.0, -4.75, 0.0), Vector3.ZERO, _bulkhead_mat_core, core_pivot, 16)
	_create_cylinder("CorePedestalCollar", 2.80, 0.55, Vector3(0.0, -3.50, 0.0), Vector3.ZERO, _titanium_mat, core_pivot, 16)
	_create_cylinder("CoreCrownCap", 3.35, 1.9, Vector3(0.0, 4.85, 0.0), Vector3.ZERO, _bulkhead_mat_core, core_pivot, 16)
	_create_cylinder("CoreCrownCollar", 2.70, 0.50, Vector3(0.0, 3.78, 0.0), Vector3.ZERO, _titanium_mat, core_pivot, 16)

	# Animated Swirling Crimson-Amber Cylindrical Plasma Reactor Column (spire_plasma_core.gdshader!)
	_core_plasma_mat = ShaderMaterial.new()
	_core_plasma_mat.shader = PLASMA_CORE_SHADER
	_core_plasma_mat.set_shader_parameter("pulse_boost", 0.0)
	_core_plasma_mat.set_shader_parameter("swirl_speed", 1.15)

	_core_column_node = Node3D.new()
	_core_column_node.name = "RotatingPlasmaReactorColumn"
	core_pivot.add_child(_core_column_node)

	var col_mi := _create_cylinder("PlasmaReactorCylinder", 1.96, 7.65, Vector3.ZERO, Vector3.ZERO, _core_plasma_mat, _core_column_node, 28)
	col_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Outer Translucent Magnetic Containment Glass Cylinder around the plasma column
	var mag_glass := _create_cylinder("ReactorContainmentGlass", 2.28, 7.55, Vector3.ZERO, Vector3.ZERO, _glass_mat, core_pivot, 24)
	mag_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 4 Vertical Armored Containment Struts gripping the plasma cylinder
	for si in range(4):
		var ang := deg_to_rad(45.0 + float(si) * 90.0)
		var sx := cos(ang) * 2.38
		var sz := sin(ang) * 2.38
		_create_visual_box("CoreContainmentStrut_%d" % si, Vector3(0.26, 7.8, 0.32), Vector3(sx, 0.0, sz), _dark_frame_mat, core_pivot)

	# 3 Counter-Rotating Beveled Dark-Titanium Magnetic Containment Gyro-Rings (max outer radius 3.92 + fin 0.16 = 4.08 -> front Z=-5.72 < glass -5.55!)
	var ring_specs := [
		{"ir": 2.48, "or": 2.74, "axis": Vector3(0.24, 1.0, 0.18), "rate": 0.95, "fins": 6, "accent": Color("#ff3b52")},
		{"ir": 3.04, "or": 3.32, "axis": Vector3(-0.46, 0.38, 1.0), "rate": -0.82, "fins": 8, "accent": Color("#ff8a38")},
		{"ir": 3.62, "or": 3.92, "axis": Vector3(0.74, -0.40, 0.36), "rate": 0.56, "fins": 8, "accent": Color("#ff2846")},
	]
	for ri in range(ring_specs.size()):
		var spec: Dictionary = ring_specs[ri]
		var ring_node := Node3D.new()
		ring_node.name = "CoreGyroRing_%d" % ri
		ring_node.set_meta("spin_axis", spec["axis"])
		ring_node.set_meta("spin_rate", spec["rate"])
		core_pivot.add_child(ring_node)

		var ring_mi := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = float(spec["ir"])
		torus.outer_radius = float(spec["or"])
		torus.rings = 28
		torus.ring_segments = 8
		ring_mi.mesh = torus
		ring_mi.material_override = _dark_frame_mat if ri != 1 else _titanium_mat
		ring_node.add_child(ring_mi)

		var glow_ring := MeshInstance3D.new()
		var gtorus := TorusMesh.new()
		gtorus.inner_radius = float(spec["ir"]) - 0.10
		gtorus.outer_radius = float(spec["ir"]) + 0.01
		gtorus.rings = 28
		gtorus.ring_segments = 6
		glow_ring.mesh = gtorus
		var ac: Color = spec["accent"]
		glow_ring.material_override = _make_emissive_mat(ac.lightened(0.18), ac, 1.28)
		glow_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring_node.add_child(glow_ring)

		var fin_count: int = int(spec["fins"])
		var mid_r := (float(spec["ir"]) + float(spec["or"])) * 0.5
		for fi in range(fin_count):
			var fa := TAU * float(fi) / float(fin_count)
			var fin := _create_visual_box("GyroFin_%d_%d" % [ri, fi], Vector3(0.26, 0.44, 0.42), Vector3(cos(fa) * mid_r, 0.0, sin(fa) * mid_r), _titanium_mat if ri != 1 else _dark_frame_mat, ring_node)
			fin.rotation.y = -fa

		_core_rings.append(ring_node)

	# Glowing Floor Energy Conduits embedded flush into the arena deck converging toward the Reactor Column!
	var floor_cond_m := _make_emissive_mat(Color("#ff5238"), Color("#ff2a38"), 1.08)
	for side_x in [-1.0, 0.0, 1.0]:
		var sx_f: float = float(side_x)
		var cx: float = 348.0 + sx_f * 8.5
		var c_line := _create_visual_box("CoreFloorConduit_%d" % int(sx_f + 2.0), Vector3(0.18, 0.014, 4.4), Vector3(cx, 0.010, -3.2), floor_cond_m)
		c_line.rotation_degrees.y = sx_f * 20.0
		c_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Shielded diagonal power feeder cables arcing from Reactor into floor bus-bars (strictly clear of gyro rings!)
	var collar_mat := _make_emissive_mat(Color("#ff623a"), Color("#ff283c"), 1.05)
	for side_dir_v in [-1.0, 1.0]:
		var side_dir: float = float(side_dir_v)
		for ci in range(3):
			var spread_x: float = side_dir * (5.4 + float(ci) * 2.3)
			var spread_z := -0.4 + float(ci) * 1.05
			var cable := _create_cylinder("CoreShieldedConduit_%d_%d" % [int(side_dir + 2), ci], 0.28, 7.2, Vector3(spread_x, -2.1, spread_z), Vector3(0.0, 0.0, side_dir * (26.0 + float(ci) * 6.0)), _dark_frame_mat, core_pivot, 10)
			cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for k in [-1.6, 0.0, 1.6]:
				var collar := _create_cylinder("CoreCollar_%d_%d_%d" % [int(side_dir + 2), ci, int(k * 10)], 0.36, 0.20, Vector3(0.0, k, 0.0), Vector3.ZERO, collar_mat, cable, 10)
				collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Pulsing Magnetic Plasma Containment Rings hugging the Reactor Column (clean sci-fi silhouette!)
	for ai in range(3):
		var arc_m := _make_emissive_mat(Color("#ff9e5c"), Color("#ff384e"), 1.25)
		var ay := -2.2 + float(ai) * 2.2
		var arc_mi := MeshInstance3D.new()
		arc_mi.name = "PlasmaContainmentArc_%d" % ai
		var at := TorusMesh.new()
		at.inner_radius = 2.30
		at.outer_radius = 2.40
		at.rings = 28
		at.ring_segments = 6
		arc_mi.mesh = at
		arc_mi.material_override = arc_m
		arc_mi.position = Vector3(0.0, ay, 0.0)
		arc_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		core_pivot.add_child(arc_mi)
		_plasma_arcs.append({"node": arc_mi, "mat": arc_m, "phase": float(ai) * 1.9})

	# Molten Crimson-Amber Reactor Core Illumination + Crisp Cool-Cyan Floor-Circuit Rim Contrast Lights!
	for clx in [334.0, 348.0, 362.0]:
		var cl := OmniLight3D.new()
		cl.light_color = Color("#ff4634") if is_equal_approx(clx, 348.0) else Color("#ff3048")
		cl.light_energy = 3.6 if is_equal_approx(clx, 348.0) else 3.0
		cl.omni_range = 22.0
		cl.light_volumetric_fog_energy = 0.34
		cl.position = Vector3(clx, 5.0, -7.2)
		_world_root.add_child(cl)
		_core_pulse_lights.append(cl)
	for rim_x in [326.0, 348.0, 368.0]:
		var cyan_rim := OmniLight3D.new()
		cyan_rim.light_color = Color("#48eeff")
		cyan_rim.light_energy = 1.65
		cyan_rim.omni_range = 13.5
		cyan_rim.light_volumetric_fog_energy = 0.10
		cyan_rim.position = Vector3(rim_x, 1.35, 0.65)
		_world_root.add_child(cyan_rim)

	# Sweeping Faint Volumetric Crimson Warning Beams
	for bi in range(3):
		var bx := 326.0 + float(bi) * 20.0
		var pivot := Node3D.new()
		pivot.name = "CrimsonWarningBeam_%d" % bi
		pivot.position = Vector3(bx, 8.85, -3.4)
		pivot.set_meta("phase", float(bi) * 2.1)
		_world_root.add_child(pivot)
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.14
		cm.bottom_radius = 2.45
		cm.height = 10.5
		cm.radial_segments = 16
		cone.mesh = cm
		var bmat := ShaderMaterial.new()
		bmat.shader = BEAM_SHADER
		bmat.set_shader_parameter("beam_color", Color("#ff2a42"))
		bmat.set_shader_parameter("beam_opacity", 0.22)
		bmat.set_shader_parameter("beam_intensity", 1.12)
		bmat.set_shader_parameter("half_height", 5.25)
		bmat.set_shader_parameter("fresnel_power", 1.75)
		cone.material_override = bmat
		cone.position = Vector3(0.0, -5.25, 0.0)
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(cone)
		_warning_beams.append(pivot)

	# Crisp Cool-White / Pale-Cyan Overhead Combat Rim Spotlights so Player, Kairo & Vex stay razor-sharp!
	for ax in [324.0, 340.0, 356.0, 372.0]:
		var spot := SpotLight3D.new()
		spot.light_color = Color("#dcf6ff") if ax < 366.0 else Color("#68f2ff")
		spot.light_energy = 12.6
		spot.light_volumetric_fog_energy = 0.36
		spot.spot_range = 21.0
		spot.spot_angle = 46.0
		spot.position = Vector3(ax, 9.0, 0.85)
		spot.rotation_degrees = Vector3(-84.0, 0.0, 0.0)
		_world_root.add_child(spot)

	# Core Chamber & Mainframe Signage
	_spawn_spire_sign("Sign_LazarusCore", "LAZARUS REACTOR CORE // LOCKDOWN", Vector3(322.5, 5.18, -5.05), Vector2(8.4, 1.00), Color("#ff4258"), Color("#16090e"))
	_spawn_spire_sign("Sign_Mainframe", "MAINFRAME // PROTOCOL ZERO", Vector3(372.0, 5.18, -5.05), Vector2(8.4, 0.98), Color("#5ce8ff"), Color("#091622"))

	# === SCULPTED LAZARUS MAINFRAME DAIS & FLANKING SERVER MONOLITHS (X = +372.0) ===
	_build_lazarus_mainframe_sanctum(Vector3(372.0, 0.0, -1.15))

	var mainframe := _spawn_prop(InteractableProp.PropKind.LAZARUS_MAINFRAME, Vector3(372.0, 0.0, -1.10), {
		"title": "Lazarus Mainframe Core"
	})
	if mainframe != null:
		mainframe.name = "LazarusMainframeCoreTerminal"
		mainframe.lazarus_mainframe_requested.connect(func() -> void: lazarus_mainframe_requested.emit())
		_mainframe_ref = mainframe

	# Final Boss: DIRECTOR ORLOV // LAZARUS PRIME (X = +352.0)
	# Strictly dormant at X <= 304, activates ONLY at X >= 316.0, strictly clamped inside [320.0, 376.0]!
	if not _menu_showcase_mode and not GameState.lazarus_prime_defeated:
		_boss_ref = _spawn_boss(Vector3(352.0, 0.0, -0.25), "lazarus_prime", "DIRECTOR ORLOV // LAZARUS PRIME")
		if _boss_ref != null:
			_boss_ref.configure_arena_containment(VEX_TRIGGER_MIN_X, VEX_ARENA_MIN_X, VEX_ARENA_MAX_X)
			_boss_ref.phase2_triggered.connect(_on_boss_phase2_triggered)
			if _boss_ref.health != null:
				_boss_ref.health.died.connect(_on_vex_defeated)

	_refresh_mainframe_sanctum_visuals()


# ==============================================================================
# HOLOGRAPHIC DIRECTOR VEX TRANSMISSION PROJECTORS (NON-BLOCKING!)
# ==============================================================================

func _build_vex_holo_projector(node_name: String, pos: Vector3, trigger_x: float, beat_id: String, line: String) -> void:
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.add_to_group("spire_holo_projectors")
	_world_root.add_child(root)

	# Sleek dark-titanium octagonal pedestal base
	_create_cylinder("HoloPedestalBase", 0.72, 0.24, Vector3(0.0, 0.12, 0.0), Vector3.ZERO, _dark_frame_mat, root, 8)
	_create_cylinder("HoloPedestalDeck", 0.56, 0.18, Vector3(0.0, 0.30, 0.0), Vector3.ZERO, _titanium_mat, root, 8)
	var emit_m := _make_emissive_mat(Color("#5cf2ff"), Color("#34e2ff"), 1.35)
	var lens := _create_cylinder("HoloEmitterLens", 0.44, 0.06, Vector3(0.0, 0.42, 0.0), Vector3.ZERO, emit_m, root, 12)
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Compact Holographic Director Vex Bust with Crisp Scanline-Fresnel Hologram Shader (zero flat white blowout!)
	var holo_pivot := Node3D.new()
	holo_pivot.name = "VexHoloBust"
	holo_pivot.position = Vector3(0.0, 1.75, 0.0)
	root.add_child(holo_pivot)

	var holo_bust_sh := Shader.new()
	holo_bust_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;
uniform vec4 core_col : source_color = vec4(0.10, 0.72, 0.92, 0.36);
uniform vec4 rim_col : source_color = vec4(0.45, 0.96, 1.0, 0.92);
uniform vec4 accent_col : source_color = vec4(1.0, 0.24, 0.38, 0.85);
void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	float scan = 0.55 + 0.45 * sin(VERTEX.y * 56.0 - TIME * 7.0);
	float glitch = step(0.94, fract(sin(floor(TIME * 9.0) * 17.3) * 43758.5));
	vec3 col = mix(core_col.rgb, rim_col.rgb, fres * 0.85);
	col = mix(col, accent_col.rgb, fres * 0.35 + glitch * 0.45);
	ALBEDO = col * (0.72 + scan * 0.38);
	ALPHA = clamp((core_col.a + fres * 0.52) * (0.70 + scan * 0.30), 0.14, 0.86);
}
"""
	var holo_bust_m := ShaderMaterial.new()
	holo_bust_m.shader = holo_bust_sh
	# Shoulders + executive collar + horned silhouette head
	var torso := _create_visual_box("HoloTorso", Vector3(0.66, 0.54, 0.28), Vector3(0.0, -0.18, 0.0), holo_bust_m, holo_pivot)
	var head := _create_cylinder("HoloHead", 0.19, 0.36, Vector3(0.0, 0.32, 0.0), Vector3.ZERO, holo_bust_m, holo_pivot, 10)
	var horn_l := _create_visual_box("HoloHornL", Vector3(0.08, 0.24, 0.08), Vector3(-0.18, 0.52, 0.0), holo_bust_m, holo_pivot)
	var horn_r := _create_visual_box("HoloHornR", Vector3(0.08, 0.24, 0.08), Vector3(0.18, 0.52, 0.0), holo_bust_m, holo_pivot)
	horn_l.rotation_degrees.z = 22.0
	horn_r.rotation_degrees.z = -22.0
	for hm in [torso, head, horn_l, horn_r]:
		hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var ring_mi := MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 0.54
	rt.outer_radius = 0.60
	rt.rings = 18
	rt.ring_segments = 6
	ring_mi.mesh = rt
	ring_mi.material_override = emit_m
	ring_mi.position = Vector3(0.0, -0.52, 0.0)
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holo_pivot.add_child(ring_mi)

	var tag := Label3D.new()
	tag.text = "LIVE HOLO-TRANSMISSION // DIRECTOR ORLOV"
	tag.font_size = 20
	tag.pixel_size = 0.0044
	tag.modulate = Color("#86f8ff")
	tag.outline_size = 4
	tag.outline_modulate = Color(0.02, 0.05, 0.09, 0.92)
	tag.shaded = false
	tag.position = Vector3(0.0, 2.72, 0.08)
	root.add_child(tag)

	# Crisp holographic 48x48 Director Vex portrait transmission card floating cleanly beside the bust
	var vex_port := PixelArtFactory.get_portrait_texture("director_vex")
	if vex_port != null:
		var card := Sprite3D.new()
		card.name = "VexHoloPortraitCard"
		card.texture = vex_port
		card.pixel_size = 0.015
		card.shaded = false
		card.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		card.modulate = Color(0.76, 0.96, 1.0, 0.88)
		card.position = Vector3(0.92, 2.02, 0.04)
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(card)

	var hl := OmniLight3D.new()
	hl.light_color = Color("#4eeaff")
	hl.light_energy = 1.45
	hl.omni_range = 6.2
	hl.light_volumetric_fog_energy = 0.14
	hl.position = Vector3(0.0, 1.85, 0.55)
	root.add_child(hl)

	_holo_projectors.append({
		"root": root,
		"bust": holo_pivot,
		"ring": ring_mi,
		"light": hl,
		"trigger_x": trigger_x,
		"x": pos.x,
		"beat_id": beat_id,
		"line": line,
		"triggered": GameState.has_seen_radio_beat(beat_id)
	})


func _setup_kairo_story_triggers() -> void:
	_kairo_story_triggers = [
		{
			"beat_id": "spire_kairo_01",
			"x": 74.0,
			"triggered": GameState.has_seen_radio_beat("spire_kairo_01"),
			"line": "Cryo-pods wall to wall... SpireCorp really turned Level 100 into a human server farm."
		},
		{
			"beat_id": "spire_kairo_02",
			"x": 162.0,
			"triggered": GameState.has_seen_radio_beat("spire_kairo_02"),
			"line": "Watch those Hard-Light Shieldbearers! Hit [Q] Hack or call my [C] Blitz Dash to shatter their guard."
		},
		{
			"beat_id": "spire_kairo_03",
			"x": 298.0,
			"triggered": GameState.has_seen_radio_beat("spire_kairo_03"),
			"line": "Reactor Blast Vault straight ahead. Director Orlov is right behind that seal — ready when you are."
		}
	]


func _update_kairo_story_triggers(player_x: float) -> void:
	if GameState.is_ui_open() or not GameState.companion_kairo_recruited or not GameState.companion_kairo_following:
		return
	var kairo := get_tree().get_first_node_in_group("companion_kairo") if get_tree() != null else null
	for trig in _kairo_story_triggers:
		if bool(trig["triggered"]):
			continue
		if player_x >= float(trig["x"]):
			trig["triggered"] = true
			var beat_id := str(trig.get("beat_id", ""))
			if not beat_id.is_empty() and not GameState.mark_radio_beat_seen(beat_id):
				continue
			var line := str(trig["line"])
			if kairo != null and is_instance_valid(kairo) and kairo.has_method("trigger_story_bark"):
				kairo.call("trigger_story_bark", line, 4.4)
			GameState.push_radio_comms("kairo", "KAIRO // COMBAT ALLY", line, 4.3)


# ==============================================================================
# CRYO-PODS, MAINFRAME SANCTUM, OVERRIDES & TIMED LASERS
# ==============================================================================

func _spawn_lazarus_cryo_pod(pos: Vector3, pod_num: int, idx_tag: int) -> void:
	var pod := Node3D.new()
	pod.name = "LazarusCryoPod_%d" % idx_tag
	pod.position = pos
	pod.add_to_group("spire_cryo_pods")
	_world_root.add_child(pod)

	_create_cylinder("PodPlinthBase", 1.02, 0.24, Vector3(0.0, 0.12, 0.0), Vector3.ZERO, _dark_frame_mat, pod, 16)
	_create_cylinder("PodBottomCap", 0.90, 0.34, Vector3(0.0, 0.40, 0.0), Vector3.ZERO, _titanium_mat, pod, 16)
	_create_cylinder("PodBottomCollar", 0.82, 0.12, Vector3(0.0, 0.62, 0.0), Vector3.ZERO, _dark_frame_mat, pod, 16)

	_create_cylinder("PodTopCollar", 0.82, 0.12, Vector3(0.0, 3.92, 0.0), Vector3.ZERO, _dark_frame_mat, pod, 16)
	_create_cylinder("PodTopCap", 0.92, 0.34, Vector3(0.0, 4.16, 0.0), Vector3.ZERO, _titanium_mat, pod, 16)
	_create_cylinder("PodTopDome", 0.62, 0.18, Vector3(0.0, 4.40, 0.0), Vector3.ZERO, _dark_frame_mat, pod, 16)

	for bi in range(8):
		var ang := TAU * float(bi) / 8.0
		var bx := cos(ang) * 0.86
		var bz := sin(ang) * 0.86
		_create_cylinder("PodBotBolt_%d" % bi, 0.042, 0.08, Vector3(bx, 0.56, bz), Vector3.ZERO, _chrome_mat, pod, 6)
		_create_cylinder("PodTopBolt_%d" % bi, 0.042, 0.08, Vector3(bx, 4.32, bz), Vector3.ZERO, _chrome_mat, pod, 6)

	var seal_mat := _make_emissive_mat(Color("#4cf6d4"), Color("#24e4bc"), 1.05)
	var bseal := _create_cylinder("PodBottomSeal", 0.76, 0.05, Vector3(0.0, 0.66, 0.0), Vector3.ZERO, seal_mat, pod, 18)
	var tseal := _create_cylinder("PodTopSeal", 0.76, 0.05, Vector3(0.0, 3.86, 0.0), Vector3.ZERO, seal_mat, pod, 18)
	bseal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tseal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var coolant_line_mat := _make_emissive_mat(Color("#54f4dc"), Color("#24d8c0"), 0.85)
	for hx in [-0.32, 0.0, 0.32]:
		var h_mat: Material = coolant_line_mat if is_equal_approx(hx, 0.0) else _dark_frame_mat
		var rad := 0.060 if is_equal_approx(hx, 0.0) else 0.10
		_create_cylinder("PodTopUmbilical_%d" % int(hx * 100), rad, 1.50, Vector3(hx, 4.36, -0.78), Vector3(90.0, 0.0, 0.0), h_mat, pod, 10)
		_create_cylinder("PodBotUmbilical_%d" % int(hx * 100), rad * 0.9, 1.20, Vector3(hx, 0.24, -0.72), Vector3(90.0, 0.0, 0.0), h_mat, pod, 10)

	var fluid := _create_cylinder("PodSuspensionFluid", 0.64, 3.16, Vector3(0.0, 2.26, 0.0), Vector3.ZERO, _cryo_fluid_mat, pod, 20)
	fluid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glass_cyl := _create_cylinder("PodGlassTank", 0.75, 3.24, Vector3(0.0, 2.26, 0.0), Vector3.ZERO, _cryo_glass_mat, pod, 24)
	glass_cyl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for ang_deg in [42.0, 138.0, 222.0, 318.0]:
		var a := deg_to_rad(ang_deg)
		_create_cylinder("PodTieRod_%d" % int(ang_deg), 0.040, 3.44, Vector3(cos(a) * 0.82, 2.26, sin(a) * 0.82), Vector3.ZERO, _dark_frame_mat, pod, 8)

	var spec_pivot := Node3D.new()
	spec_pivot.name = "PodBioSpecimen"
	spec_pivot.position = Vector3(0.0, 2.26, 0.0)
	pod.add_child(spec_pivot)

	var spec_mat := StandardMaterial3D.new()
	spec_mat.albedo_color = Color("#030a0e")
	spec_mat.metallic = 0.08
	spec_mat.roughness = 0.72
	var head_mi := MeshInstance3D.new()
	head_mi.name = "SpecCranium"
	var head_cap := CapsuleMesh.new()
	head_cap.radius = 0.17
	head_cap.height = 0.42
	head_cap.radial_segments = 8
	head_cap.rings = 3
	head_mi.mesh = head_cap
	head_mi.material_override = spec_mat
	head_mi.position = Vector3(0.0, 0.78, 0.05)
	spec_pivot.add_child(head_mi)
	_create_cylinder("SpecNeck", 0.08, 0.18, Vector3(0.0, 0.54, 0.02), Vector3.ZERO, spec_mat, spec_pivot, 8)
	_create_visual_box("SpecShoulders", Vector3(0.62, 0.22, 0.26), Vector3(0.0, 0.40, 0.02), spec_mat, spec_pivot)
	_create_cylinder("SpecTorso", 0.23, 0.72, Vector3(0.0, 0.06, 0.02), Vector3.ZERO, spec_mat, spec_pivot, 10)
	_create_cylinder("SpecPelvis", 0.19, 0.25, Vector3(0.0, -0.34, 0.02), Vector3.ZERO, spec_mat, spec_pivot, 10)
	for side in [-1.0, 1.0]:
		var arm := _create_cylinder("SpecArm_%d" % int(side), 0.070, 0.64, Vector3(side * 0.33, 0.10, 0.06), Vector3(12.0, 0.0, side * 14.0), spec_mat, spec_pivot, 8)
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var leg := _create_cylinder("SpecLeg_%d" % int(side), 0.086, 0.74, Vector3(side * 0.14, -0.72, 0.05), Vector3(-14.0, 0.0, side * 5.0), spec_mat, spec_pivot, 8)
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_cylinder("SpecNeuralTether", 0.025, 0.92, Vector3(0.0, 1.22, -0.06), Vector3.ZERO, _dark_frame_mat, spec_pivot, 6)

	_cryo_specimens.append({"node": spec_pivot, "base_y": 2.26, "phase": float(pod_num) * 1.15})

	var id_lbl := Label3D.new()
	id_lbl.name = "PodTankCode"
	id_lbl.text = "LZ-0%d" % pod_num
	id_lbl.font_size = 26
	id_lbl.pixel_size = 0.0046
	id_lbl.modulate = Color("#74fff0")
	id_lbl.outline_size = 4
	id_lbl.outline_modulate = Color(0.02, 0.08, 0.10, 0.9)
	id_lbl.shaded = false
	id_lbl.position = Vector3(0.0, 4.18, 0.94)
	pod.add_child(id_lbl)

	if DisplayServer.get_name() != "headless":
		var bub := GPUParticles3D.new()
		bub.name = "CryoBubbles"
		bub.amount = 20
		bub.lifetime = 2.4
		bub.preprocess = 1.2
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		pm.emission_ring_axis = Vector3.UP
		pm.emission_ring_height = 0.15
		pm.emission_ring_radius = 0.50
		pm.emission_ring_inner_radius = 0.12
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 6.0
		pm.initial_velocity_min = 0.72
		pm.initial_velocity_max = 1.25
		pm.gravity = Vector3.ZERO
		pm.scale_min = 0.65
		pm.scale_max = 1.35
		bub.process_material = pm
		var bm := QuadMesh.new()
		bm.size = Vector2(0.052, 0.052)
		bm.material = _bubble_card_mat
		bub.draw_pass_1 = bm
		bub.position = Vector3(0.0, 0.78, 0.0)
		pod.add_child(bub)

	if pod_num % 2 == 1:
		var cl := OmniLight3D.new()
		cl.light_color = Color("#34ecc8")
		cl.light_energy = 1.80
		cl.omni_range = 9.0
		cl.light_volumetric_fog_energy = 0.16
		cl.position = Vector3(0.0, 2.30, 1.30)
		pod.add_child(cl)
		_cryo_lights.append(cl)


func _on_neural_override_activated() -> void:
	unlock_and_open_blast_gate("gate_2", false)
	_on_vault_relay_hacked(true)


func _spawn_timed_laser_barrier(x_pos: float, phase_offset: float) -> void:
	var root := Node3D.new()
	root.name = "TimedLaserBarrier_%d" % int(x_pos)
	root.position = Vector3(x_pos, 0.0, -0.35)
	_world_root.add_child(root)

	_create_visual_box("EmitterPillarB", Vector3(0.28, 3.2, 0.28), Vector3(0.0, 1.6, -1.55), _dark_frame_mat, root)
	_create_visual_box("EmitterBaseF", Vector3(0.32, 0.48, 0.34), Vector3(0.0, 0.24, 1.38), _dark_frame_mat, root)
	_create_visual_box("EmitterHeader", Vector3(0.32, 0.24, 1.8), Vector3(0.0, 3.2, -0.75), _titanium_mat, root)

	var lmat := _make_emissive_mat(Color("#ff4258"), Color("#ff203c"), 1.75)
	var beams: Array[MeshInstance3D] = []
	for ly in [0.55, 1.25, 1.95, 2.65]:
		var b := _create_cylinder("TimedBeam_%d" % int(ly * 10), 0.028, 2.9, Vector3(0.0, ly, -0.05), Vector3(90.0, 0.0, 0.0), lmat, root)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beams.append(b)

	var bl := OmniLight3D.new()
	bl.light_color = Color("#ff3548")
	bl.light_energy = 1.35
	bl.omni_range = 4.6
	bl.light_volumetric_fog_energy = 0.14
	bl.position = Vector3(0.0, 1.6, 0.0)
	root.add_child(bl)

	_timed_lasers.append({
		"x": x_pos,
		"phase": phase_offset,
		"beams": beams,
		"light": bl,
		"hit_cd": 0.0,
		"active": true
	})


func _on_vault_relay_hacked(silent: bool = false) -> void:
	_vault_relays_disabled = true
	if _vault_gate != null and is_instance_valid(_vault_gate):
		_vault_gate.remote_disable()
	for tl in _timed_lasers:
		tl["active"] = false
		for b in tl["beams"]:
			if is_instance_valid(b):
				(b as MeshInstance3D).visible = false
		var light_n := tl["light"] as OmniLight3D
		if is_instance_valid(light_n):
			light_n.light_energy = 0.0
	if not silent:
		GameState.push_notification("BRIDGE LASER RELAY OVERRIDDEN — ALL LASER BARRIERS DISABLED!")


func _build_lazarus_mainframe_sanctum(center: Vector3) -> void:
	var sanctum := Node3D.new()
	sanctum.name = "LazarusMainframeSanctum"
	sanctum.position = center
	_world_root.add_child(sanctum)

	_build_floor_hazard_strip(center.x, -0.45, 5.2, 0.45, false)
	_create_visual_box("MainframeDaisBase", Vector3(6.8, 0.14, 3.2), Vector3(0.0, 0.07, -1.25), _dark_frame_mat, sanctum)
	_create_visual_box("MainframeDaisDeck", Vector3(5.8, 0.10, 2.5), Vector3(0.0, 0.18, -1.30), _titanium_mat, sanctum)

	var accent_mat := _make_emissive_mat(Color("#ff3b52"), Color("#ff2842"), 1.35)
	_mainframe_accent_mats.append(accent_mat)

	for side in [-1.0, 1.0]:
		var mono := Node3D.new()
		mono.name = "MainframeServerMonolith_%s" % ("L" if side < 0.0 else "R")
		mono.position = Vector3(side * 2.45, 0.0, -1.35)
		mono.rotation_degrees.y = -side * 22.0
		sanctum.add_child(mono)
		_create_visual_box("MonoBody", Vector3(1.38, 3.85, 1.05), Vector3(0.0, 2.05, 0.0), _monolith_mat, mono)
		_create_visual_box("MonoArmorLeft", Vector3(0.18, 3.95, 1.15), Vector3(-0.68, 2.05, 0.02), _titanium_mat, mono)
		_create_visual_box("MonoArmorRight", Vector3(0.18, 3.95, 1.15), Vector3(0.68, 2.05, 0.02), _titanium_mat, mono)
		_create_visual_box("MonoCrown", Vector3(1.52, 0.26, 1.20), Vector3(0.0, 4.05, 0.0), _titanium_mat, mono)
		for bi in range(6):
			var by := 0.78 + float(bi) * 0.50
			_create_visual_box("ServerBlade_%d" % bi, Vector3(1.12, 0.34, 0.10), Vector3(0.0, by, 0.52), _titanium_mat, mono)
			var led_strip := _create_visual_box("ServerLED_%d" % bi, Vector3(0.76, 0.055, 0.04), Vector3(0.0, by + 0.08, 0.58), accent_mat, mono)
			led_strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var link := _create_visual_box("MonoDataLink", Vector3(1.65, 0.20, 0.24), Vector3(-side * 0.95, 3.82, -0.05), _dark_frame_mat, mono)
		link.rotation_degrees.z = side * 10.0

	var proj_ring := MeshInstance3D.new()
	proj_ring.name = "MainframeOverheadHoloEmitter"
	var prt := TorusMesh.new()
	prt.inner_radius = 0.72
	prt.outer_radius = 0.88
	prt.rings = 20
	prt.ring_segments = 8
	proj_ring.mesh = prt
	proj_ring.material_override = _titanium_mat
	proj_ring.position = Vector3(0.0, 3.98, -0.15)
	sanctum.add_child(proj_ring)

	var emitter_glow := MeshInstance3D.new()
	var egt := TorusMesh.new()
	egt.inner_radius = 0.62
	egt.outer_radius = 0.70
	egt.rings = 20
	egt.ring_segments = 6
	emitter_glow.mesh = egt
	emitter_glow.material_override = accent_mat
	emitter_glow.position = Vector3(0.0, 3.95, -0.15)
	emitter_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sanctum.add_child(emitter_glow)

	_mainframe_dais_light = OmniLight3D.new()
	_mainframe_dais_light.light_color = Color("#ff3b52")
	_mainframe_dais_light.light_energy = 2.4
	_mainframe_dais_light.omni_range = 10.5
	_mainframe_dais_light.light_volumetric_fog_energy = 0.26
	_mainframe_dais_light.position = Vector3(0.0, 2.8, 0.65)
	sanctum.add_child(_mainframe_dais_light)


func _refresh_mainframe_sanctum_visuals() -> void:
	var qm := get_node_or_null("/root/QuestManager")
	var unlocked := GameState.lazarus_prime_defeated or (qm != null and bool(qm.get("lazarus_prime_defeated")))
	var col := Color("#48f2ff") if unlocked else Color("#ff354e")
	for mat in _mainframe_accent_mats:
		if mat != null:
			mat.albedo_color = col.lightened(0.16)
			mat.emission = col
			mat.emission_energy_multiplier = 1.65 if unlocked else 1.15
	if _mainframe_dais_light != null and is_instance_valid(_mainframe_dais_light):
		_mainframe_dais_light.light_color = col
		_mainframe_dais_light.light_energy = 3.2 if unlocked else 2.0
	if _mainframe_ref != null and is_instance_valid(_mainframe_ref) and _mainframe_ref.has_method("refresh_quest_visuals"):
		_mainframe_ref.call("refresh_quest_visuals")


func _on_boss_phase2_triggered() -> void:
	_phase2_intensity = 1.0


func _on_vex_defeated() -> void:
	_phase2_intensity = 0.0
	call_deferred("_refresh_mainframe_sanctum_visuals")


# ==============================================================================
# HEAVY HYDRAULIC SCI-FI BLAST GATES (#1 Airlock, #2 Neural Vault, #3 Reactor Vault)
# ==============================================================================

func _spawn_blast_gate(gate_id: String, x_pos: float, style_mode: String, start_unlocked: bool, auto_proximity: bool) -> void:
	var root := Node3D.new()
	root.name = "SciFiBlastGate_%s" % gate_id.to_upper()
	root.position = Vector3(x_pos, 0.0, -0.35)
	root.add_to_group("spire_blast_gates")
	_world_root.add_child(root)

	var is_hex := (style_mode == "hex_vault")
	var is_circ := (style_mode == "circular_iris")
	var sealed_col := Color("#ff3048") if is_hex else Color("#ff9d2e")
	var status_mat := _make_emissive_mat(sealed_col.lightened(0.12), sealed_col, 1.18)
	var hazard_mat: Material = _hazard_crimson_mat if is_hex else _hazard_amber_mat
	var wall_mat: Material = _bulkhead_mat_core if is_hex else _bulkhead_mat_clinical

	_create_visual_box("GateWallBack", Vector3(1.85, 9.2, 2.9), Vector3(0.0, 4.6, -3.05), wall_mat, root)
	_create_visual_box("GateRearJambFrame", Vector3(2.10, 6.2, 0.65), Vector3(0.0, 3.1, -1.78), _dark_frame_mat, root)
	# Flush floor threshold strictly inside camera exclusion zone (world Z <= +1.42)
	_create_visual_box("GateFrontThreshold", Vector3(2.15, 0.16, 0.54), Vector3(0.0, 0.08, 1.48), _dark_frame_mat, root)
	_create_visual_box("GateHeaderArmored", Vector3(2.15, 3.05, 4.20), Vector3(0.0, 7.65, -0.78), wall_mat, root)
	_create_visual_box("GateHeaderFlange", Vector3(2.32, 0.34, 4.00), Vector3(0.0, 6.12, -0.78), _titanium_mat, root)

	for sz_dir in [-1.0, 1.0]:
		var cz := -1.85 if sz_dir < 0.0 else 0.72
		var cdepth := 1.45 if sz_dir < 0.0 else 1.05
		var chamfer := _create_visual_box("GateArchChamfer_%d" % int(sz_dir + 2), Vector3(1.92, 0.55, cdepth), Vector3(0.0, 5.65, cz), _dark_frame_mat, root)
		chamfer.rotation_degrees.x = sz_dir * 42.0

	_create_visual_box("GateHeaderHazardW", Vector3(0.12, 0.48, 3.40), Vector3(-1.08, 6.36, -0.68), hazard_mat, root)
	_create_visual_box("GateHeaderHazardE", Vector3(0.12, 0.48, 3.40), Vector3(1.08, 6.36, -0.68), hazard_mat, root)
	_create_visual_box("GateJambHazardW", Vector3(0.12, 4.80, 0.48), Vector3(-1.06, 2.75, -1.68), hazard_mat, root)
	_create_visual_box("GateJambHazardE", Vector3(0.12, 4.80, 0.48), Vector3(1.06, 2.75, -1.68), hazard_mat, root)

	var flood_lens_mat := _make_emissive_mat(Color("#e8fbff"), Color("#94eeff"), 1.50)
	for fx in [-1.14, 1.14]:
		for fz in [-1.65, 0.92]:
			_create_visual_box("GateFloodHood_%d_%d" % [int(fx * 10), int(fz * 10)], Vector3(0.24, 0.28, 0.36), Vector3(fx, 5.82, fz), _dark_frame_mat, root)
			var lens := _create_visual_box("GateFloodLens_%d_%d" % [int(fx * 10), int(fz * 10)], Vector3(0.12, 0.16, 0.26), Vector3(fx + signf(fx) * 0.08, 5.76, fz), flood_lens_mat, root)
			lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Open-front armored iris C-arch (skips any front camera-side segment whose rotated corner exceeds world Z = +1.48!)
	var ring_segments := 6 if is_hex else (12 if is_circ else 8)
	var ring_radius := 2.92 if is_hex else (2.74 if is_circ else 2.68)
	var ring_center_y := 2.95 if is_hex else 2.78
	for si in range(ring_segments):
		var a0 := TAU * float(si) / float(ring_segments)
		var seg_len := (2.0 * ring_radius * sin(PI / float(ring_segments))) * 1.06
		var local_z := -0.35 + sin(a0) * ring_radius
		var local_y := ring_center_y + cos(a0) * ring_radius
		var corner_max_z := root.position.z + local_z + absf(cos(a0)) * (seg_len * 0.52) + absf(sin(a0)) * 0.26
		if corner_max_z > 1.48 and local_y > 0.20:
			continue
		var seg := _create_visual_box("GateArmorSeg_%d" % si, Vector3(1.62, 0.44, seg_len), Vector3(0.0, local_y, local_z), _titanium_mat, root)
		seg.rotation.x = a0
		var glow_seg := _create_visual_box("GateStatusSeg_%d" % si, Vector3(1.74, 0.13, seg_len * 0.66), Vector3(0.0, ring_center_y + cos(a0) * (ring_radius - 0.24), -0.35 + sin(a0) * (ring_radius - 0.24)), status_mat, root)
		glow_seg.rotation.x = a0
		glow_seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var upper_leaf := Node3D.new()
	upper_leaf.name = "BlastDoorUpperLeaf"
	root.add_child(upper_leaf)
	_create_visual_box("UpperCorePlate", Vector3(0.68, 2.72, 3.20), Vector3(0.0, 3.98, -0.35), _dark_frame_mat, upper_leaf)
	for ry in [3.25, 4.10, 4.88]:
		_create_visual_box("UpperArmorRib_%d" % int(ry * 10), Vector3(0.84, 0.42, 3.04), Vector3(0.0, ry, -0.35), _titanium_mat, upper_leaf)
	_create_visual_box("UpperLockSeam", Vector3(0.92, 0.16, 3.12), Vector3(0.0, 2.72, -0.35), status_mat, upper_leaf)

	var lower_leaf := Node3D.new()
	lower_leaf.name = "BlastDoorLowerLeaf"
	root.add_child(lower_leaf)
	_create_visual_box("LowerCorePlate", Vector3(0.68, 2.62, 3.20), Vector3(0.0, 1.32, -0.35), _dark_frame_mat, lower_leaf)
	for ry in [0.68, 1.48, 2.15]:
		_create_visual_box("LowerArmorRib_%d" % int(ry * 10), Vector3(0.84, 0.38, 3.04), Vector3(0.0, ry, -0.35), _titanium_mat, lower_leaf)
	_create_visual_box("LowerLockSeam", Vector3(0.92, 0.14, 3.12), Vector3(0.0, 2.54, -0.35), status_mat, lower_leaf)

	var lock_bolts: Array[Node3D] = []
	for bside in [-1.0, 1.0]:
		var bolt := Node3D.new()
		bolt.name = "HydraulicLockBolt_%s" % ("B" if bside < 0.0 else "F")
		bolt.position = Vector3(0.0, 2.63, -0.25 + bside * 0.55)
		bolt.set_meta("base_z", -0.25 + bside * 0.55)
		bolt.set_meta("dir_z", bside)
		root.add_child(bolt)
		_create_cylinder("BoltRod", 0.11, 0.92, Vector3.ZERO, Vector3(90.0, 0.0, 0.0), _chrome_mat, bolt, 10)
		_create_visual_box("BoltCollar", Vector3(0.96, 0.30, 0.24), Vector3(0.0, 0.0, bside * 0.28), _titanium_mat, bolt)
		lock_bolts.append(bolt)

	var piston_rods: Array[Node3D] = []
	for px in [-0.96, 0.96]:
		for pz in [-1.82, -2.28]:
			_create_cylinder("HydSleeve_%d_%d" % [int(px * 10), int(pz * 10)], 0.18, 2.85, Vector3(px, 4.75, pz), Vector3.ZERO, _dark_frame_mat, root, 12)
			_create_cylinder("HydCapTop_%d_%d" % [int(px * 10), int(pz * 10)], 0.24, 0.22, Vector3(px, 6.18, pz), Vector3.ZERO, _titanium_mat, root, 12)
			_create_cylinder("HydCapBot_%d_%d" % [int(px * 10), int(pz * 10)], 0.24, 0.22, Vector3(px, 3.32, pz), Vector3.ZERO, _titanium_mat, root, 12)
			var rod := _create_cylinder("HydChromeRod_%d_%d" % [int(px * 10), int(pz * 10)], 0.095, 2.70, Vector3(px, 2.05, pz), Vector3.ZERO, _chrome_mat, root, 10)
			rod.set_meta("base_y", 2.05)
			piston_rods.append(rod)
			_create_visual_box("HydAnchor_%d_%d" % [int(px * 10), int(pz * 10)], Vector3(0.38, 0.72, 0.38), Vector3(px, 0.36, pz), _dark_frame_mat, root)

	var blocker := StaticBody3D.new()
	blocker.name = "BlastGateBlocker"
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	root.add_child(blocker)
	_add_collider_box(blocker, Vector3(0.85, 5.2, 3.8), Vector3(0.0, 2.6, -0.25))

	var glight := OmniLight3D.new()
	glight.light_color = sealed_col
	glight.light_energy = 2.60
	glight.omni_range = 11.0
	glight.light_volumetric_fog_energy = 0.22
	glight.position = Vector3(-1.55, 3.65, 0.45)
	root.add_child(glight)

	var work_fill := OmniLight3D.new()
	work_fill.light_color = Color("#cdeeff")
	work_fill.light_energy = 1.60
	work_fill.omni_range = 8.2
	work_fill.light_volumetric_fog_energy = 0.12
	work_fill.position = Vector3(-2.15, 3.25, 1.55)
	root.add_child(work_fill)

	var steam_emitters: Array[GPUParticles3D] = []
	for side_x in [-1.05, 1.05]:
		_create_cylinder("SteamVentNozzle_%d" % int(side_x * 10), 0.10, 0.32, Vector3(side_x, 3.45, -1.45), Vector3(0.0, 0.0, 90.0), _titanium_mat, root, 8)
		if DisplayServer.get_name() != "headless":
			var steam := GPUParticles3D.new()
			steam.name = "PressurizedSteamVent_%s" % ("L" if side_x < 0.0 else "R")
			steam.amount = 28
			steam.lifetime = 0.95
			steam.one_shot = true
			steam.explosiveness = 0.86
			steam.emitting = false
			var spm := ParticleProcessMaterial.new()
			spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			spm.emission_box_extents = Vector3(0.18, 1.45, 0.95)
			spm.direction = Vector3(signf(side_x), 0.32, 0.25)
			spm.spread = 28.0
			spm.initial_velocity_min = 3.8
			spm.initial_velocity_max = 6.4
			spm.gravity = Vector3(0.0, 0.9, 0.0)
			spm.scale_min = 0.75
			spm.scale_max = 2.2
			steam.process_material = spm
			steam.draw_pass_1 = VfxFactory.create_foot_dust_quad()
			steam.material_override = VfxFactory.get_soft_smoke_material(Color(0.84, 0.96, 1.0, 0.54))
			steam.position = Vector3(side_x * 0.92, 2.55, -0.35)
			root.add_child(steam)
			steam_emitters.append(steam)

	_blast_gates[gate_id] = {
		"id": gate_id,
		"x": x_pos,
		"style": style_mode,
		"unlocked": start_unlocked,
		"auto_proximity": auto_proximity,
		"is_open": false,
		"progress": 0.0,
		"upper_leaf": upper_leaf,
		"lower_leaf": lower_leaf,
		"lock_bolts": lock_bolts,
		"piston_rods": piston_rods,
		"collider_body": blocker,
		"halo_mat": status_mat,
		"light": glight,
		"steam_list": steam_emitters
	}


func _trigger_gate_open_fx(g: Dictionary, play_audio: bool = true) -> void:
	var halo_mat := g.get("halo_mat") as StandardMaterial3D
	var glight := g.get("light") as OmniLight3D
	var open_col := Color("#3cf2ff")
	if halo_mat != null:
		halo_mat.albedo_color = open_col.lightened(0.20)
		halo_mat.emission = open_col
	if glight != null:
		glight.light_color = open_col
	for s in g.get("steam_list", []):
		var sp := s as GPUParticles3D
		if sp != null and is_instance_valid(sp):
			sp.restart()
			sp.emitting = true
	if play_audio:
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_sfx"):
			am.call("play_sfx", "blast_gate_open", -1.5, 0.04)


func _apply_blast_gate_pose(g: Dictionary) -> void:
	var p := clampf(float(g["progress"]), 0.0, 1.0)
	var ease_p := p * p * (3.0 - 2.0 * p)
	var upper := g.get("upper_leaf") as Node3D
	var lower := g.get("lower_leaf") as Node3D
	if upper != null and is_instance_valid(upper):
		upper.position.y = ease_p * 3.18
	if lower != null and is_instance_valid(lower):
		lower.position.y = -ease_p * 2.75

	var bolt_p := clampf(p * 2.5, 0.0, 1.0)
	for b in g.get("lock_bolts", []):
		var bn := b as Node3D
		if bn != null and is_instance_valid(bn):
			var base_z := float(bn.get_meta("base_z", 0.0))
			var dir_z := float(bn.get_meta("dir_z", 1.0))
			bn.position.z = base_z + dir_z * bolt_p * 1.15
			bn.visible = p < 0.72

	for r in g.get("piston_rods", []):
		var rn := r as Node3D
		if rn != null and is_instance_valid(rn):
			var base_y := float(rn.get_meta("base_y", 2.05))
			rn.position.y = base_y + ease_p * 1.65

	var blocker := g.get("collider_body") as StaticBody3D
	if blocker != null and is_instance_valid(blocker):
		blocker.collision_layer = 0 if (bool(g["is_open"]) or p >= 0.30) else 1


func _update_blast_gates(delta: float, player_x: float) -> void:
	for gate_id in _blast_gates.keys():
		var g: Dictionary = _blast_gates[gate_id]
		var gx := float(g["x"])
		if not _menu_showcase_mode and bool(g["unlocked"]) and not bool(g["is_open"]):
			if bool(g["auto_proximity"]) and absf(player_x - gx) <= 7.4:
				g["is_open"] = true
				_trigger_gate_open_fx(g)
		var target_p := 1.0 if bool(g["is_open"]) else 0.0
		var cur_p := float(g["progress"])
		if not is_equal_approx(cur_p, target_p):
			cur_p = move_toward(cur_p, target_p, delta * 1.45)
			g["progress"] = cur_p
			_apply_blast_gate_pose(g)
		var halo_mat := g.get("halo_mat") as StandardMaterial3D
		if halo_mat != null:
			halo_mat.emission_energy_multiplier = 1.05 + 0.22 * sin(_fx_time * 3.4 + gx * 0.05)


# ==============================================================================
# LIVE ANIMATION UPDATES
# ==============================================================================

func _update_service_drones(delta: float) -> void:
	for item in _service_drones:
		var node := item["node"] as Node3D
		if not is_instance_valid(node):
			continue
		var spd := float(item["speed"])
		node.position.x += spd * delta
		node.position.y = float(item["base_y"]) + sin(_fx_time * 1.6 + float(item["phase"])) * 0.24
		if spd > 0.0 and node.position.x > float(item["max_x"]):
			node.position.x = float(item["min_x"])
		elif spd < 0.0 and node.position.x < float(item["min_x"]):
			node.position.x = float(item["max_x"])


func _update_aviation_beacons() -> void:
	for item in _aviation_beacons:
		var mat := item["mat"] as StandardMaterial3D
		if mat != null:
			var blink := 1.0 if sin(_fx_time * 2.8 + float(item["phase"])) > 0.25 else 0.14
			mat.emission_energy_multiplier = 2.1 * blink


func _update_cryo_specimens() -> void:
	for item in _cryo_specimens:
		var node := item["node"] as Node3D
		if is_instance_valid(node):
			var ph := float(item["phase"])
			node.position.y = float(item["base_y"]) + sin(_fx_time * 1.15 + ph) * 0.08
			node.rotation.y = sin(_fx_time * 0.45 + ph) * 0.16


func _update_surgical_arms() -> void:
	for item in _surgical_arms:
		var up := item["upper"] as Node3D
		var lo := item["lower"] as Node3D
		var ph := float(item["phase"])
		if is_instance_valid(up):
			up.rotation_degrees.z = sin(_fx_time * 0.72 + ph) * 14.0
		if is_instance_valid(lo):
			lo.rotation_degrees.z = -sin(_fx_time * 1.05 + ph * 1.4) * 20.0


func _update_holo_elements(delta: float, player_x: float) -> void:
	for hs in _holo_spinners:
		if is_instance_valid(hs):
			hs.rotation.y += float(hs.get_meta("spin_y", 0.75)) * delta

	for hp in _holo_projectors:
		var bust := hp["bust"] as Node3D
		var ring := hp["ring"] as Node3D
		if is_instance_valid(bust):
			bust.rotation.y += delta * 0.65
			bust.position.y = 1.75 + sin(_fx_time * 2.2 + float(hp["x"]) * 0.1) * 0.06
		if is_instance_valid(ring):
			ring.rotation.y -= delta * 1.4
		if not _menu_showcase_mode and not bool(hp["triggered"]) and not GameState.is_ui_open() and player_x >= float(hp["trigger_x"]):
			hp["triggered"] = true
			var beat_id := str(hp.get("beat_id", ""))
			if beat_id.is_empty() or GameState.mark_radio_beat_seen(beat_id):
				GameState.push_radio_comms("director_vex", "DIRECTOR ORLOV // HOLO-FEED", str(hp["line"]), 4.6)


func _update_turbines_and_core(delta: float) -> void:
	for tb in _turbines:
		if is_instance_valid(tb):
			tb.rotation.z += float(tb.get_meta("spin_speed", 1.1)) * delta

	for el in _abyss_elevators:
		var cn := el["node"] as Node3D
		if is_instance_valid(cn):
			cn.position.y = sin(_fx_time * 0.42 * float(el["speed"]) + float(el["phase"])) * 9.5

	var core_mult := 1.0 + _phase2_intensity * 0.85
	if _core_column_node != null and is_instance_valid(_core_column_node):
		_core_column_node.rotation.y += delta * 0.42 * core_mult

	for cr in _core_rings:
		if is_instance_valid(cr):
			var axis := (cr.get_meta("spin_axis", Vector3.UP) as Vector3).normalized()
			var rate := float(cr.get_meta("spin_rate", 0.9)) * core_mult
			cr.rotate(axis, rate * delta)

	if _core_plasma_mat != null:
		_core_plasma_mat.set_shader_parameter("pulse_boost", _phase2_intensity)
	if _bulkhead_mat_core != null:
		_bulkhead_mat_core.set_shader_parameter("pulse_boost", _phase2_intensity)

	for pa in _plasma_arcs:
		var pmat := pa["mat"] as StandardMaterial3D
		if pmat != null:
			var flicker := 0.55 + 0.45 * absf(sin(_fx_time * (8.5 + _phase2_intensity * 6.0) + float(pa["phase"])))
			pmat.emission_energy_multiplier = (1.45 + _phase2_intensity * 0.45) * flicker

	for wb in _warning_beams:
		if is_instance_valid(wb):
			var ph := float(wb.get_meta("phase", 0.0))
			wb.rotation_degrees.z = sin(_fx_time * (1.35 + _phase2_intensity * 1.1) + ph) * 28.0
			wb.rotation_degrees.x = 12.0 + cos(_fx_time * 0.9 + ph) * 8.0

	for i in range(_core_pulse_lights.size()):
		var cl := _core_pulse_lights[i]
		if is_instance_valid(cl):
			var pulse := 0.82 + 0.24 * sin(_fx_time * (3.0 + _phase2_intensity * 3.5) + float(i) * 1.4)
			cl.light_energy = (3.1 + _phase2_intensity * 0.80) * pulse


func _update_timed_lasers(delta: float, player: Node3D) -> void:
	if _vault_relays_disabled:
		return
	for tl in _timed_lasers:
		tl["hit_cd"] = maxf(0.0, float(tl["hit_cd"]) - delta)
		var cycle := fmod(_fx_time + float(tl["phase"]), 4.0)
		var is_on := cycle < 2.2
		tl["active"] = is_on
		for b in tl["beams"]:
			if is_instance_valid(b):
				(b as MeshInstance3D).visible = is_on
		var bl := tl["light"] as OmniLight3D
		if is_instance_valid(bl):
			bl.light_energy = 1.45 if is_on else 0.12
		if is_on and player != null and is_instance_valid(player) and float(tl["hit_cd"]) <= 0.0 and not GameState.is_player_invulnerable():
			if absf(player.global_position.x - float(tl["x"])) <= 0.42 and player.global_position.y < 2.8:
				var combat_comp := player.get_node_or_null("CombatComponent") as CombatComponent
				if combat_comp != null:
					var res := combat_comp.receive_enemy_attack(self, 16.0, true)
					if res != "EVADED":
						tl["hit_cd"] = 0.85


func _update_core_lighting(delta: float, player_x: float) -> void:
	# Clinical cyan-white across Sub-Zones 1..4; smooth crimson-obsidian shift ONLY entering Sub-Zone 5 (X >= 304..320)!
	var target_blend := clampf((player_x - 304.0) / 16.0, 0.0, 1.0)
	if _current_core_blend < 0.0:
		_current_core_blend = target_blend
	else:
		_current_core_blend = lerpf(_current_core_blend, target_blend, 1.0 - exp(-3.5 * delta))

	var parent_scene := get_parent()
	if parent_scene == null:
		return
	var wenv := parent_scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if wenv != null and wenv.environment != null:
		var env := wenv.environment
		env.ambient_light_color = Color("#1e374c").lerp(Color("#2a121e"), _current_core_blend)
		env.ambient_light_energy = lerpf(0.76, 0.68, _current_core_blend)
		env.fog_light_color = Color("#0b1521").lerp(Color("#190910"), _current_core_blend)
		env.volumetric_fog_albedo = Color("#6cb0cd").lerp(Color("#d45658"), _current_core_blend)
	var dlight := parent_scene.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if dlight != null:
		dlight.light_color = Color("#bde8ff").lerp(Color("#f2b4b8"), _current_core_blend)
		dlight.light_energy = lerpf(0.42, 0.48, _current_core_blend)


# ==============================================================================
# 3D ARCHITECTURAL DRESSING HELPERS
# ==============================================================================

func _build_wall_pilaster(x_pos: float, z_pos: float, height: float, is_core: bool) -> void:
	var root := Node3D.new()
	root.name = "WallPilaster_%d" % int(x_pos * 10)
	root.position = Vector3(x_pos, 0.0, z_pos)
	_world_root.add_child(root)

	# Tapered armored plinth foot + chamfered collar
	_create_visual_box("KickPlate", Vector3(0.84, 1.24, 0.74), Vector3(0.0, 0.62, 0.08), _dark_frame_mat, root)
	var plinth_bevel := _create_visual_box("KickBevel", Vector3(0.76, 0.28, 0.46), Vector3(0.0, 1.32, 0.20), _titanium_mat, root)
	plinth_bevel.rotation_degrees.x = 28.0
	# Sleek beveled dark-titanium vertical rib with twin side flanges & recessed center channel
	_create_visual_box("MainRib", Vector3(0.56, height, 0.48), Vector3(0.0, height * 0.5, 0.0), _dark_frame_mat, root)
	for side_f in [-0.26, 0.26]:
		_create_visual_box("SideFlange_%d" % int(side_f * 100), Vector3(0.14, height - 1.15, 0.22), Vector3(side_f, height * 0.5 + 0.45, 0.22), _titanium_mat, root)
	# Twin chamfered upper ceiling arch knees
	var knee := _create_visual_box("UpperKnee", Vector3(0.52, 1.85, 0.56), Vector3(0.0, height - 1.12, 0.56), _dark_frame_mat, root)
	knee.rotation_degrees.x = 34.0
	var knee_trim := _create_visual_box("UpperKneeTrim", Vector3(0.60, 1.65, 0.10), Vector3(0.0, height - 1.18, 0.84), _titanium_mat, root)
	knee_trim.rotation_degrees.x = 34.0
	# Sleek vertical server conduit pipe hugging one side of the rib
	_create_cylinder("PilasterConduit", 0.065, height - 0.8, Vector3(0.42, height * 0.5, 0.14), Vector3.ZERO, _copper_pipe_mat if is_core else _dark_frame_mat, root, 8)
	# Crisp dual recessed LED status slits
	var pip_col := Color("#ff354e") if is_core else Color("#4ceeff")
	var pip_mat := _make_emissive_mat(pip_col, pip_col, 1.05)
	var pip_lo := _create_visual_box("PilasterPipLo", Vector3(0.08, 0.72, 0.04), Vector3(0.0, 2.65, 0.28), pip_mat, root)
	var pip_hi := _create_visual_box("PilasterPipHi", Vector3(0.08, 0.42, 0.04), Vector3(0.0, 5.26, 0.28), pip_mat, root)
	pip_lo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pip_hi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_recessed_architectural_bay(x_pos: float, y_pos: float, z_pos: float, w: float, h: float, accent_col: Color) -> void:
	## Sleek recessed backlit glass & titanium conduit bay breaking up long Sub-Zone 1..4 walls.
	var bay := Node3D.new()
	bay.name = "RecessedGlassBay_%d" % int(x_pos * 10)
	bay.position = Vector3(x_pos, y_pos, z_pos)
	_world_root.add_child(bay)

	# Outer chamfered dark-titanium frame
	_create_visual_box("BayFrameT", Vector3(w + 0.32, 0.18, 0.34), Vector3(0.0, h * 0.5 + 0.08, 0.06), _dark_frame_mat, bay)
	_create_visual_box("BayFrameB", Vector3(w + 0.32, 0.18, 0.34), Vector3(0.0, -h * 0.5 - 0.08, 0.06), _dark_frame_mat, bay)
	_create_visual_box("BayFrameL", Vector3(0.18, h + 0.20, 0.34), Vector3(-w * 0.5 - 0.08, 0.0, 0.06), _titanium_mat, bay)
	_create_visual_box("BayFrameR", Vector3(0.18, h + 0.20, 0.34), Vector3(w * 0.5 + 0.08, 0.0, 0.06), _titanium_mat, bay)

	# Deep dark recessed interior shadow-cavity with subtle server conduits inside
	var cav_mat := StandardMaterial3D.new()
	cav_mat.albedo_color = Color("#050a11")
	cav_mat.metallic = 0.65
	cav_mat.roughness = 0.22
	_create_visual_box("BayCavityBack", Vector3(w - 0.04, h - 0.04, 0.04), Vector3(0.0, 0.0, -0.05), cav_mat, bay)
	for ci in [-0.28, 0.0, 0.28]:
		_create_cylinder("BayConduit_%d" % int(ci * 100), 0.045, h - 0.20, Vector3(ci * w, 0.0, 0.01), Vector3.ZERO, _titanium_mat, bay, 6)
	# Subtle recessed top & bottom architectural cove LED lines
	var cove_mat := _make_emissive_mat(accent_col.lightened(0.16), accent_col, 1.05)
	var cove_t := _create_visual_box("BayCoveTop", Vector3(w - 0.22, 0.045, 0.04), Vector3(0.0, h * 0.5 - 0.06, 0.08), cove_mat, bay)
	var cove_b := _create_visual_box("BayCoveBot", Vector3(w - 0.22, 0.038, 0.04), Vector3(0.0, -h * 0.5 + 0.06, 0.08), cove_mat, bay)
	cove_t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cove_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Translucent reflective holographic glass pane covering the recessed bay
	var pane := _create_visual_box("BayGlassPane", Vector3(w - 0.06, h - 0.06, 0.04), Vector3(0.0, 0.0, 0.14), _glass_mat, bay)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_overhead_light_coffer(x_pos: float, y_pos: float, z_pos: float, length_x: float, light_col: Color, emit_col: Color, light_energy: float, omni_range: float) -> void:
	var coffer := Node3D.new()
	coffer.name = "OverheadCoffer_%d" % int(x_pos)
	coffer.position = Vector3(x_pos, y_pos, z_pos)
	_world_root.add_child(coffer)

	_create_visual_box("CofferHousing", Vector3(length_x + 0.45, 0.36, 0.88), Vector3(0.0, 0.22, 0.0), _dark_frame_mat, coffer)
	for bz in [-0.36, 0.36]:
		var baffle := _create_visual_box("CofferBaffle_%d" % int(bz * 100), Vector3(length_x + 0.30, 0.20, 0.08), Vector3(0.0, -0.02, bz), _titanium_mat, coffer)
		baffle.rotation_degrees.x = -24.0 if bz < 0.0 else 24.0
	var diff_mat := _make_emissive_mat(light_col.lightened(0.22), emit_col, 1.32)
	var tube := _create_visual_box("CofferDiffuser", Vector3(length_x, 0.08, 0.34), Vector3(0.0, 0.03, 0.0), diff_mat, coffer)
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pl := OmniLight3D.new()
	pl.light_color = light_col
	pl.light_energy = light_energy
	pl.omni_range = omni_range
	pl.light_volumetric_fog_energy = 0.18
	pl.position = Vector3(0.0, -1.45, 0.50)
	coffer.add_child(pl)


func _build_overhead_conduit_run(x_start: float, x_end: float, y_base: float, z_base: float, is_core: bool) -> void:
	var span := x_end - x_start
	if span <= 2.0:
		return
	var mid_x := (x_start + x_end) * 0.5
	var run := Node3D.new()
	run.name = "OverheadConduitRun_%d" % int(x_start)
	_world_root.add_child(run)

	_create_visual_box("CableTrayRailF", Vector3(span, 0.14, 0.08), Vector3(mid_x, y_base + 0.52, z_base + 0.42), _dark_frame_mat, run)
	_create_visual_box("CableTrayRailB", Vector3(span, 0.14, 0.08), Vector3(mid_x, y_base + 0.52, z_base - 0.12), _dark_frame_mat, run)
	_create_visual_box("CableTrayDeck", Vector3(span, 0.06, 0.58), Vector3(mid_x, y_base + 0.46, z_base + 0.15), _titanium_mat, run)

	var copper_pipe := _create_cylinder("CopperConduitPipe", 0.105, span, Vector3(mid_x, y_base + 0.14, z_base + 0.28), Vector3(0.0, 0.0, 90.0), _copper_pipe_mat, run, 10)
	var steel_pipe := _create_cylinder("SteelConduitPipe", 0.135, span, Vector3(mid_x, y_base - 0.12, z_base + 0.14), Vector3(0.0, 0.0, 90.0), _dark_frame_mat, run, 10)
	var cool_col := Color("#ff354e") if is_core else Color("#3ceeff")
	var cool_mat := _make_emissive_mat(cool_col.lightened(0.15), cool_col, 0.88)
	var cool_pipe := _create_cylinder("CoolantConduitPipe", 0.062, span, Vector3(mid_x, y_base + 0.34, z_base + 0.32), Vector3(0.0, 0.0, 90.0), cool_mat, run, 8)
	copper_pipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	steel_pipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cool_pipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var cx := x_start + 2.0
	while cx < x_end - 1.5:
		_create_visual_box("ConduitClamp_%d" % int(cx * 10), Vector3(0.22, 0.92, 0.72), Vector3(cx, y_base + 0.18, z_base + 0.16), _titanium_mat, run)
		cx += 5.5


func _build_recessed_vent_louver(x_pos: float, y_pos: float, z_pos: float, w: float, h: float, backlight_col: Color, parent: Node = null) -> void:
	var host := parent if parent != null else _world_root
	var vent := Node3D.new()
	vent.name = "VentLouver_%d_%d" % [int(x_pos * 10), int(y_pos * 10)]
	vent.position = Vector3(x_pos, y_pos, z_pos)
	host.add_child(vent)

	_create_visual_box("VentFrameT", Vector3(w + 0.22, 0.12, 0.26), Vector3(0.0, h * 0.5 + 0.05, 0.04), _dark_frame_mat, vent)
	_create_visual_box("VentFrameB", Vector3(w + 0.22, 0.12, 0.26), Vector3(0.0, -h * 0.5 - 0.05, 0.04), _dark_frame_mat, vent)
	_create_visual_box("VentFrameL", Vector3(0.12, h + 0.14, 0.26), Vector3(-w * 0.5 - 0.05, 0.0, 0.04), _dark_frame_mat, vent)
	_create_visual_box("VentFrameR", Vector3(0.12, h + 0.14, 0.26), Vector3(w * 0.5 + 0.05, 0.0, 0.04), _dark_frame_mat, vent)
	var back_mat := _make_emissive_mat(backlight_col.darkened(0.35), backlight_col, 0.74)
	var plenum := _create_visual_box("VentBacklight", Vector3(w - 0.04, h - 0.04, 0.04), Vector3(0.0, 0.0, -0.02), back_mat, vent)
	plenum.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for si in range(5):
		var frac := (float(si) + 0.5) / 5.0 - 0.5
		var slat := _create_visual_box("VentSlat_%d" % si, Vector3(w - 0.06, 0.06, 0.20), Vector3(0.0, frac * (h - 0.18), 0.08), _titanium_mat, vent)
		slat.rotation_degrees.x = -26.0
		slat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_wall_diagnostic_console(x_pos: float, z_pos: float, accent_col: Color) -> void:
	var cons := Node3D.new()
	cons.name = "WallDiagConsole_%d" % int(x_pos * 10)
	cons.position = Vector3(x_pos, 0.0, z_pos)
	_world_root.add_child(cons)

	_create_visual_box("ConsoleChassis", Vector3(1.55, 1.32, 0.34), Vector3(0.0, 1.92, 0.0), _dark_frame_mat, cons)
	var shelf := _create_visual_box("ConsoleDesk", Vector3(1.48, 0.12, 0.52), Vector3(0.0, 1.24, 0.22), _titanium_mat, cons)
	shelf.rotation_degrees.x = 14.0
	var scr_bg := StandardMaterial3D.new()
	scr_bg.albedo_color = Color("#061218")
	scr_bg.roughness = 0.18
	scr_bg.metallic = 0.45
	_create_visual_box("ConsoleScreenBg", Vector3(1.32, 0.86, 0.04), Vector3(0.0, 2.02, 0.17), scr_bg, cons)
	var scr_mat := _make_emissive_mat(accent_col.lightened(0.15), accent_col, 1.05)
	for bi in range(4):
		var bw := 0.95 if (bi % 2 == 0) else 0.62
		var bar := _create_visual_box("ConsoleLine_%d" % bi, Vector3(bw, 0.055, 0.02), Vector3(-0.14 + (0.95 - bw) * -0.5, 2.26 - float(bi) * 0.16, 0.20), scr_mat, cons)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for cx in [-0.45, 0.45]:
		_create_cylinder("ConsoleFeed_%d" % int(cx * 100), 0.055, 1.25, Vector3(cx, 0.62, -0.02), Vector3.ZERO, _dark_frame_mat, cons, 8)


func _build_floor_hazard_strip(x_pos: float, z_pos: float, w: float, d: float, is_crimson: bool) -> void:
	var mat: Material = _hazard_crimson_mat if is_crimson else _hazard_amber_mat
	var plate := _create_visual_box("FloorHazard_%d_%d" % [int(x_pos * 10), int(z_pos * 10)], Vector3(w, 0.018, d), Vector3(x_pos, 0.011, z_pos), mat)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ==============================================================================
# HELPERS: STAIRS, LADDERS, PROPS, NPCS, ENEMIES, SIGNAGE, GEOMETRY
# ==============================================================================

func _build_walkable_stairs(prefix: String, x_start: float, x_end: float, y_bottom: float, y_top: float, z_center: float) -> void:
	var span := absf(x_end - x_start)
	var height := y_top - y_bottom
	var step_count := 14
	var dx := (x_end - x_start) / float(step_count)
	var dy := height / float(step_count)
	var step_w := absf(dx) + 0.08

	for si in range(step_count):
		var sx := x_start + dx * (float(si) + 0.5)
		var sy := y_bottom + dy * float(si + 1)
		_create_visual_box("%s_Step_%d" % [prefix, si], Vector3(step_w, 0.10, 2.05), Vector3(sx, sy - 0.05, z_center), _titanium_mat)

	var mid_x := (x_start + x_end) * 0.5
	var mid_y := (y_bottom + y_top) * 0.5
	var slope_len := sqrt(span * span + height * height)
	var slope_angle := atan2(height, span) * (1.0 if x_end > x_start else -1.0)
	for sz_off in [-0.98, 0.98]:
		var stringer := _create_visual_box("%s_Str_%d" % [prefix, int(sz_off * 100)], Vector3(slope_len, 0.20, 0.10), Vector3(mid_x, mid_y - 0.14, z_center + sz_off), _dark_frame_mat)
		stringer.rotation.z = slope_angle
		var rail := _create_visual_box("%s_Rail_%d" % [prefix, int(sz_off * 100)], Vector3(slope_len, 0.07, 0.07), Vector3(mid_x, mid_y + 0.88, z_center + sz_off), _titanium_mat)
		rail.rotation.z = slope_angle

	var ramp_body := StaticBody3D.new()
	ramp_body.name = prefix + "_RampCollider"
	ramp_body.collision_layer = 1
	ramp_body.collision_mask = 0
	ramp_body.position = Vector3(mid_x, mid_y - 0.14, z_center)
	ramp_body.rotation.z = slope_angle
	_world_root.add_child(ramp_body)
	var rcol := CollisionShape3D.new()
	var rshape := BoxShape3D.new()
	rshape.size = Vector3(slope_len + 0.15, 0.24, 2.15)
	rcol.shape = rshape
	ramp_body.add_child(rcol)


func _spawn_spire_sign(node_name: String, label: String, pos: Vector3, size_m: Vector2, accent: Color, bg: Color = Color("#08141e"), overhead_hangers: bool = false) -> Node3D:
	var sign_root := Node3D.new()
	sign_root.name = node_name
	sign_root.position = pos
	sign_root.add_to_group("spire_signs")
	_world_root.add_child(sign_root)

	var lbl := Label3D.new()
	lbl.name = "SignLabel"
	lbl.text = label
	lbl.font_size = 44
	lbl.pixel_size = 0.0076
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.modulate = accent.lightened(0.20)
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.02, 0.04, 0.06, 0.96)
	lbl.shaded = false
	lbl.double_sided = false
	lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sign_root.add_child(lbl)

	var aabb_w := lbl.get_aabb().size.x
	var font_w := 0.0
	if ThemeDB.fallback_font != null:
		font_w = ThemeDB.fallback_font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, lbl.font_size).x * lbl.pixel_size
	var measured_w := maxf(aabb_w, font_w)
	if measured_w < 0.1:
		measured_w = float(label.length()) * 26.0 * lbl.pixel_size

	var min_panel_w := measured_w / 0.72
	var panel_w := maxf(size_m.x, min_panel_w)
	var panel_h := maxf(size_m.y, 0.92)
	if panel_w > 9.4:
		var scale_ratio := (9.4 * 0.72) / maxf(measured_w, 0.1)
		lbl.pixel_size *= scale_ratio
		panel_w = 9.4

	var cabinet := _create_visual_box("Cabinet", Vector3(panel_w + 0.28, panel_h + 0.24, 0.20), Vector3.ZERO, _dark_frame_mat, sign_root)
	cabinet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var back_mat := StandardMaterial3D.new()
	back_mat.albedo_color = bg
	back_mat.metallic = 0.42
	back_mat.roughness = 0.36
	var panel := _create_visual_box("SignPanel", Vector3(panel_w, panel_h, 0.04), Vector3(0.0, 0.0, 0.095), back_mat, sign_root)
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var trim_mat := _make_emissive_mat(accent.lightened(0.15), accent, 1.15)
	var top_trim := _create_visual_box("SignTopTrim", Vector3(panel_w - 0.16, 0.045, 0.03), Vector3(0.0, panel_h * 0.5 - 0.055, 0.118), trim_mat, sign_root)
	var bot_trim := _create_visual_box("SignBotTrim", Vector3(panel_w - 0.16, 0.045, 0.03), Vector3(0.0, -panel_h * 0.5 + 0.055, 0.118), trim_mat, sign_root)
	top_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bot_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for bx in [-panel_w * 0.5 - 0.05, panel_w * 0.5 + 0.05]:
		for by in [-panel_h * 0.5 - 0.03, panel_h * 0.5 + 0.03]:
			_create_cylinder("SignBolt_%d_%d" % [int(bx * 10), int(by * 10)], 0.038, 0.05, Vector3(bx, by, 0.105), Vector3(90.0, 0.0, 0.0), _titanium_mat, sign_root, 6)

	lbl.position = Vector3(0.0, 0.0, 0.132)

	if overhead_hangers:
		var hang_h := maxf(1.2, 8.8 - (pos.y + panel_h * 0.5))
		for hx in [-panel_w * 0.36, panel_w * 0.36]:
			_create_visual_box("SignHanger_%d" % int(hx * 10), Vector3(0.14, hang_h, 0.14), Vector3(hx, panel_h * 0.5 + hang_h * 0.5, -0.02), _dark_frame_mat, sign_root)

	sign_root.set_meta("panel_width", panel_w)
	sign_root.set_meta("panel_height", panel_h)
	return sign_root


func _spawn_ladder(world_x: float, bottom_y: float, top_y: float, climb_z: float, opts: Dictionary = {}) -> Ladder3D:
	var lad := LADDER_SCRIPT.new() as Ladder3D
	_props_root.add_child(lad)
	lad.setup_ladder(world_x, bottom_y, top_y, climb_z, opts)
	return lad


func _spawn_prop(kind: InteractableProp.PropKind, pos: Vector3, opts: Dictionary = {}) -> InteractableProp:
	if _menu_showcase_mode:
		return null
	var prop := InteractableProp.new()
	_props_root.add_child(prop)
	prop.setup_prop(kind, pos, opts)
	return prop


func _spawn_named_npc(id: String, npc_name: String, role: String, pos: Vector3, opts: Dictionary = {}) -> NPCContact:
	if _menu_showcase_mode:
		return null
	var npc := NPC_CONTACT_SCRIPT.new() as NPCContact
	var cfg := opts.duplicate(true)
	cfg["ambient"] = false
	cfg["patrol_radius"] = 0.0
	_entities_root.add_child(npc)
	npc.setup_npc(id, npc_name, role, pos, cfg)
	npc.dialogue_requested.connect(func(target_npc: Node3D) -> void:
		if GameState.is_ui_open():
			return
		var parent_sc := get_parent()
		if parent_sc != null:
			var dui := parent_sc.get_node_or_null("DialogueUI")
			if dui != null and dui.has_method("open_dialogue"):
				dui.call("open_dialogue", target_npc)
	)
	return npc


func _spawn_spire_personnel(id: String, npc_name: String, role: String, pos: Vector3, opts: Dictionary = {}) -> NPCContact:
	if _menu_showcase_mode:
		return null
	var npc := NPC_CONTACT_SCRIPT.new() as NPCContact
	var cfg := opts.duplicate(true)
	cfg["ambient"] = true
	if not cfg.has("patrol_radius"):
		cfg["patrol_radius"] = 0.0
	if not cfg.has("rim_color"):
		cfg["rim_color"] = Color("#7cf4ff")
	_entities_root.add_child(npc)
	npc.setup_npc(id, npc_name, role, pos, cfg)
	npc.add_to_group("spire_ambient_npcs")
	npc.dialogue_requested.connect(func(target_npc: Node3D) -> void:
		if GameState.is_ui_open():
			return
		var parent_sc := get_parent()
		if parent_sc != null:
			var dui := parent_sc.get_node_or_null("DialogueUI")
			if dui != null and dui.has_method("open_dialogue"):
				dui.call("open_dialogue", target_npc)
	)
	return npc


func _spawn_enforcer(pos: Vector3, archetype: String = "spire_specops", title: String = "AEGIS SPEC-OPS") -> EnemyEnforcer:
	if _menu_showcase_mode:
		return null
	var en := ENEMY_ENFORCER_SCRIPT.new() as EnemyEnforcer
	en.enemy_archetype = archetype
	en.enemy_title = title
	en.position = pos
	_entities_root.add_child(en)
	en.global_position = pos
	return en


func _spawn_drone(pos: Vector3) -> EnemyDrone:
	if _menu_showcase_mode:
		return null
	var dr := ENEMY_DRONE_SCRIPT.new() as EnemyDrone
	dr.enemy_archetype = "spire_sentry_drone"
	dr.enemy_title = "AEGIS SENTRY ORB"
	_entities_root.add_child(dr)
	dr.global_position = pos
	return dr


func _spawn_boss(pos: Vector3, variant_id: String, title: String) -> EnemyBoss:
	if _menu_showcase_mode:
		return null
	var boss := ENEMY_BOSS_SCRIPT.new() as EnemyBoss
	boss.name = "DirectorVexLazarusPrime"
	boss.boss_variant = variant_id
	boss.boss_title = title
	_entities_root.add_child(boss)
	boss.global_position = pos
	return boss


func _create_solid_block(block_name: String, sz: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = block_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	_world_root.add_child(body)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	col.shape = shape
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	return body


func _create_pass_through_slab(slab_name: String, sz: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var body := _create_solid_block(slab_name, sz, pos, mat)
	body.add_to_group("pass_through_slabs")
	return body


func _create_visual_box(box_name: String, sz: Vector3, pos: Vector3, mat: Material, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = box_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	(parent if parent != null else _world_root).add_child(mi)
	return mi


func _create_cylinder(cyl_name: String, radius: float, height: float, pos: Vector3, rot_deg: Vector3, mat: Material, parent: Node = null, radial_segs: int = 14) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = cyl_name
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = radial_segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	(parent if parent != null else _world_root).add_child(mi)
	return mi


func _add_collider_box(body: StaticBody3D, sz: Vector3, pos: Vector3) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	col.shape = shape
	col.position = pos
	body.add_child(col)


func _make_emissive_mat(albedo: Color, emit_col: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.emission_enabled = true
	mat.emission = emit_col
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.35
	return mat
