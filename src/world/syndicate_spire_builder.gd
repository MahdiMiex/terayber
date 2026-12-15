class_name SyndicateSpireBuilder
extends Node3D

## Builds Act 3 standalone map — "SYNDICATE SPIRE & BIO-LAB" (280m, X: -15 .. +265):
## Phase 7A High-Detail Sci-Fi Visual Overhaul, Unclipped Label3D Signage & Final Boss Containment:
## 1. Sub-Zone 1 (X: -15..+45): High-Altitude Spire Airlock & Transit Dock, Panoramic Mullioned Vista,
##    Return Transit Terminal (X=-6.0), Heavy Hydraulic Blast Gate #1 (X=+36.0)
## 2. Sub-Zone 2 (X: +45..+125): Sterile Bio-Lab & Project Lazarus Cryo-Gallery,
##    7 Layered Translucent Glass Cryo-Pods (Z<=-3.65), Glass-Steel Catwalk (Y=3.5),
##    Bio-Lab Override (X=+92.0), Heavy Hydraulic Quarantine Blast Gate #2 (X=+118.0)
## 3. Sub-Zone 3 (X: +125..+195): Deep Reactor Chasm Bridge & Laser Vault,
##    Rotating Cooling Turbines, Energy Conduits, Hackable/Timed Laser Corridor,
##    Colossal Hydraulic Vault Blast Gate #3 (X=+188.0)
## 4. Sub-Zone 4 (X: +195..+265): The Lazarus Core Chamber & Final Boss Arena,
##    Armored Backwall Pylons + Galleries + Backlit Louvers + Multi-Layered Gyro Reactor Core,
##    DIRECTOR VEX // LAZARUS PRIME (X=+232.0, strictly contained in [198..256], trigger X>=194),
##    Sculpted Lazarus Mainframe Monolith & Core Terminal (X=+252.0)

signal metro_requested(station_id: String)
signal lazarus_mainframe_requested

const ENEMY_ENFORCER_SCRIPT := preload("res://src/entities/enemies/enemy_enforcer.gd")
const ENEMY_BOSS_SCRIPT := preload("res://src/entities/enemies/enemy_boss.gd")
const ENEMY_DRONE_SCRIPT := preload("res://src/entities/enemies/enemy_drone.gd")
const NPC_CONTACT_SCRIPT := preload("res://src/entities/npcs/npc_contact.gd")
const LADDER_SCRIPT := preload("res://src/world/ladder_3d.gd")

const FLOOR_SHADER := preload("res://shaders/spire_metal_floor.gdshader")
const BULKHEAD_SHADER := preload("res://shaders/spire_bulkhead.gdshader")
const BEAM_SHADER := preload("res://shaders/volumetric_beam.gdshader")

const WORLD_MIN_X: float = -15.0
const WORLD_MAX_X: float = 265.0
const CATWALK_Y: float = 3.5

const VEX_TRIGGER_MIN_X: float = 194.0
const VEX_ARENA_MIN_X: float = 198.0
const VEX_ARENA_MAX_X: float = 256.0

var _world_root: Node3D
var _props_root: Node3D
var _entities_root: Node3D
var _backdrop_root: Node3D

var _floor_mat_clinical: ShaderMaterial
var _floor_mat_core: ShaderMaterial
var _bulkhead_mat_clinical: ShaderMaterial
var _bulkhead_mat_core: ShaderMaterial
var _glass_mat: ShaderMaterial
var _cryo_glass_mat: ShaderMaterial
var _cryo_fluid_mat: ShaderMaterial
var _hazard_amber_mat: ShaderMaterial
var _hazard_crimson_mat: ShaderMaterial
var _titanium_mat: StandardMaterial3D
var _dark_frame_mat: StandardMaterial3D
var _chrome_mat: StandardMaterial3D
var _copper_pipe_mat: StandardMaterial3D

var _blast_gates: Dictionary = {} # gate_id -> Dictionary
var _service_drones: Array[Dictionary] = []
var _turbines: Array[Node3D] = []
var _core_rings: Array[Node3D] = []
var _core_plasma_mat: ShaderMaterial = null
var _warning_beams: Array[Node3D] = []
var _timed_lasers: Array[Dictionary] = []
var _cryo_specimens: Array[Dictionary] = []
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


func build_spire() -> Vector3:
	PixelArtFactory.ensure_initialized()

	for child in get_children():
		remove_child(child)
		child.queue_free()

	_blast_gates.clear()
	_service_drones.clear()
	_turbines.clear()
	_core_rings.clear()
	_core_plasma_mat = null
	_warning_beams.clear()
	_timed_lasers.clear()
	_cryo_specimens.clear()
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
	_build_subzone_1_airlock_dock()
	_build_subzone_2_biolab_cryo()
	_build_subzone_3_reactor_bridge()
	_build_subzone_4_lazarus_core()
	_register_zone_spawn_markers()

	return Vector3(-4.0, 0.05, -0.3)


func _init_materials() -> void:
	_floor_mat_clinical = ShaderMaterial.new()
	_floor_mat_clinical.shader = FLOOR_SHADER
	_floor_mat_clinical.set_shader_parameter("titanium_color", Color("#2a3544"))
	_floor_mat_clinical.set_shader_parameter("glass_panel_color", Color("#0a1420"))
	_floor_mat_clinical.set_shader_parameter("accent_strip_color", Color("#52eef8"))
	_floor_mat_clinical.set_shader_parameter("accent_energy", 0.72)
	_floor_mat_clinical.set_shader_parameter("alert_mix", 0.0)

	_floor_mat_core = ShaderMaterial.new()
	_floor_mat_core.shader = FLOOR_SHADER
	_floor_mat_core.set_shader_parameter("titanium_color", Color("#252330"))
	_floor_mat_core.set_shader_parameter("glass_panel_color", Color("#110a14"))
	_floor_mat_core.set_shader_parameter("accent_strip_color", Color("#52eef8"))
	_floor_mat_core.set_shader_parameter("alert_strip_color", Color("#ff2a40"))
	_floor_mat_core.set_shader_parameter("accent_energy", 0.96)
	_floor_mat_core.set_shader_parameter("alert_mix", 1.0)

	_bulkhead_mat_clinical = ShaderMaterial.new()
	_bulkhead_mat_clinical.shader = BULKHEAD_SHADER
	_bulkhead_mat_clinical.set_shader_parameter("primary_color", Color("#334152"))
	_bulkhead_mat_clinical.set_shader_parameter("rib_color", Color("#141c26"))
	_bulkhead_mat_clinical.set_shader_parameter("strip_color", Color("#5cf0ff"))
	_bulkhead_mat_clinical.set_shader_parameter("strip_energy", 0.92)
	_bulkhead_mat_clinical.set_shader_parameter("alert_mix", 0.0)

	_bulkhead_mat_core = ShaderMaterial.new()
	_bulkhead_mat_core.shader = BULKHEAD_SHADER
	_bulkhead_mat_core.set_shader_parameter("primary_color", Color("#2a2634"))
	_bulkhead_mat_core.set_shader_parameter("rib_color", Color("#14101a"))
	_bulkhead_mat_core.set_shader_parameter("alert_color", Color("#ff2a3c"))
	_bulkhead_mat_core.set_shader_parameter("strip_energy", 1.08)
	_bulkhead_mat_core.set_shader_parameter("alert_mix", 1.0)

	_titanium_mat = StandardMaterial3D.new()
	_titanium_mat.albedo_color = Color("#4a596b")
	_titanium_mat.metallic = 0.82
	_titanium_mat.roughness = 0.27

	_dark_frame_mat = StandardMaterial3D.new()
	_dark_frame_mat.albedo_color = Color("#161e28")
	_dark_frame_mat.metallic = 0.78
	_dark_frame_mat.roughness = 0.35

	_chrome_mat = StandardMaterial3D.new()
	_chrome_mat.albedo_color = Color("#a8bacb")
	_chrome_mat.metallic = 0.95
	_chrome_mat.roughness = 0.14

	_copper_pipe_mat = StandardMaterial3D.new()
	_copper_pipe_mat.albedo_color = Color("#9b603e")
	_copper_pipe_mat.metallic = 0.84
	_copper_pipe_mat.roughness = 0.32

	# Procedural architectural Fresnel tempered glass shader (panoramic & guardrails)
	var arch_glass_sh := Shader.new()
	arch_glass_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
uniform vec4 tint_color : source_color = vec4(0.38, 0.78, 0.92, 0.16);
uniform vec4 rim_color : source_color = vec4(0.62, 0.94, 1.0, 1.0);
void fragment() {
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.4);
	ALBEDO = mix(tint_color.rgb, rim_color.rgb, fres * 0.65);
	ALPHA = clamp(tint_color.a + fres * 0.32, 0.08, 0.58);
	METALLIC = 0.22;
	ROUGHNESS = 0.05;
	SPECULAR = 0.95;
	EMISSION = rim_color.rgb * (fres * 0.20);
}
"""
	_glass_mat = ShaderMaterial.new()
	_glass_mat.shader = arch_glass_sh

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
	ALPHA = clamp(tint_color.a + fres * 0.56 + spec_band * 0.45 + tick * 0.32, 0.09, 0.84);
	METALLIC = 0.26;
	ROUGHNESS = 0.04;
	SPECULAR = 0.98;
	EMISSION = rim_color.rgb * (fres * 0.36 + tick * 0.34);
}
"""
	_cryo_glass_mat = ShaderMaterial.new()
	_cryo_glass_mat.shader = cryo_glass_sh

	# Inner glowing emerald-teal suspension fluid shader for Cryo-Pods (clear center so bio-specimen silhouette pops!)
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
	ALPHA = clamp(0.18 + rim * 0.34, 0.16, 0.54);
	ROUGHNESS = 0.12;
	METALLIC = 0.05;
	EMISSION = glow_col.rgb * ((0.28 + rim * 0.48) * shimmer);
}
"""
	_cryo_fluid_mat = ShaderMaterial.new()
	_cryo_fluid_mat.shader = cryo_fluid_sh

	# Crisp industrial diagonal hazard chevron shader (amber & crimson variants)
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
		"act3_syndicate_spire": Vector3(-4.0, 0.05, -0.3),
		"spire_airlock": Vector3(-4.0, 0.05, -0.3),
		"spire_biolab": Vector3(52.0, 0.05, -0.3),
		"spire_reactor_bridge": Vector3(132.0, 0.05, -0.3),
		"spire_lazarus_core": Vector3(204.0, 0.05, -0.3)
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
	var player_x := player.global_position.x if player != null else -4.0

	_update_blast_gates(delta, player_x)
	_update_service_drones(delta)
	_update_cryo_specimens()
	_update_turbines_and_core(delta)
	_update_timed_lasers(delta, player)
	_update_core_lighting(delta, player_x)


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
# CORE FLOOR DECK, CEILING RIBS, OVERHEAD CONDUITS & DEPTH BOUNDS (X = -15..+265)
# ==============================================================================

func _build_deck_and_bounds() -> void:
	# Layered anodized-steel / brushed-titanium / reflective inlay deck for Sub-Zones 1..3 (X = -18..+192)
	_create_solid_block("SpireFloorClinical", Vector3(210.0, 0.8, 7.2), Vector3(87.0, -0.4, -0.2), _floor_mat_clinical)
	# Core Chamber crimson-guided reflective titanium floor for Sub-Zone 4 (X = +192..+270)
	_create_solid_block("SpireFloorCore", Vector3(78.0, 0.8, 7.6), Vector3(231.0, -0.4, -0.2), _floor_mat_core)

	# Rear elevated mechanical deck skirt (Z = -4.2) for Sub-Zones 1, 2, 4 (open chasm in Sub-Zone 3!)
	_create_visual_box("SpireRearApron_Z12", Vector3(144.0, 0.30, 3.8), Vector3(54.0, -0.10, -5.0), _dark_frame_mat)
	_create_visual_box("SpireRearApron_Z4", Vector3(76.0, 0.30, 4.4), Vector3(231.0, -0.10, -5.2), _dark_frame_mat)
	# Front structural fascia beam along foreground camera edge
	_create_visual_box("SpireFrontDeckBeam", Vector3(290.0, 1.4, 0.55), Vector3(125.0, -0.82, 3.65), _dark_frame_mat)

	# Overhead megastructure ceiling canopy & structural rib arches (Y = 8.4..9.9)
	_create_visual_box("SpireCeilingSpan", Vector3(288.0, 0.55, 11.4), Vector3(125.0, 9.5, -2.5), _dark_frame_mat)
	for rx in range(-12, 266, 8):
		var is_core_rx := rx >= 190
		var mat_rib: Material = _bulkhead_mat_core if is_core_rx else _titanium_mat
		_create_visual_box("SpireCeilingRib_%d" % rx, Vector3(0.58, 0.88, 10.8), Vector3(float(rx), 8.95, -2.4), mat_rib)
		# Lower flanged girder lip on each rib for bold architectural silhouette
		_create_visual_box("SpireCeilingFlange_%d" % rx, Vector3(0.84, 0.16, 10.4), Vector3(float(rx), 8.48, -2.4), _dark_frame_mat)

	# Continuous overhead bundled cable trays & industrial conduit runs across all 4 sub-zones (Y = 6.9..7.5)
	_build_overhead_conduit_run(-14.0, 34.0, 7.15, -3.55, false)
	_build_overhead_conduit_run(38.0, 116.0, 7.25, -4.45, false)
	_build_overhead_conduit_run(120.0, 186.0, 7.35, -3.35, false)
	_build_overhead_conduit_run(190.0, 262.0, 7.30, -4.55, true)

	# Depth corridor walls & west/east physical bulkheads
	var bounds := StaticBody3D.new()
	bounds.name = "SpireDepthBounds"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	_world_root.add_child(bounds)
	_add_collider_box(bounds, Vector3(290.0, 14.0, 0.4), Vector3(125.0, 6.0, -2.02))
	_add_collider_box(bounds, Vector3(290.0, 14.0, 0.4), Vector3(125.0, 6.0, 1.25))
	_add_collider_box(bounds, Vector3(1.0, 14.0, 8.0), Vector3(WORLD_MIN_X - 0.5, 6.0, -0.3))
	_add_collider_box(bounds, Vector3(1.0, 14.0, 8.0), Vector3(WORLD_MAX_X + 0.5, 6.0, -0.3))

	_create_visual_box("SpireWestBulkhead", Vector3(1.6, 10.2, 10.5), Vector3(WORLD_MIN_X - 0.8, 5.0, -1.8), _bulkhead_mat_clinical)
	_create_visual_box("SpireEastBulkhead", Vector3(1.6, 10.2, 10.5), Vector3(WORLD_MAX_X + 0.8, 5.0, -1.8), _bulkhead_mat_core)


# ==============================================================================
# SUB-ZONE 1: HIGH-ALTITUDE SPIRE AIRLOCK & TRANSIT DOCK (X = -15 .. +45)
# ==============================================================================

func _build_subzone_1_airlock_dock() -> void:
	# Left Transit Dock bulkhead (X = -15 .. +2) & Airlock Chamber framing (X = +31 .. +45)
	_create_visual_box("DockRearWallW", Vector3(18.0, 9.4, 1.2), Vector3(-6.5, 4.7, -4.6), _bulkhead_mat_clinical)
	_create_visual_box("DockRearWallE", Vector3(14.0, 9.4, 1.2), Vector3(38.0, 4.7, -4.6), _bulkhead_mat_clinical)

	# 3D Angled Structural Wall Pilasters framing Transit Dock & Airlock bays
	for px in [-13.5, -1.0, 32.0, 42.5]:
		_build_wall_pilaster(px, -3.95, 8.5, false)

	# Recessed Backlit Industrial Ventilation Louvers & Wall Diagnostic Consoles
	_build_recessed_vent_louver(-11.2, 2.55, -3.96, 2.35, 1.55, Color("#3ce4f8"))
	_build_recessed_vent_louver(40.2, 2.55, -3.96, 2.15, 1.55, Color("#3ce4f8"))
	_build_wall_diagnostic_console(-1.8, -3.82, Color("#4ef0ff"))
	_build_wall_diagnostic_console(33.2, -3.82, Color("#ffae42"))

	# Overhead Recessed Clinical Lighting Coffers (built into ceiling canopy)
	for lx in [-9.0, 2.0, 13.0, 24.0, 33.5]:
		_build_overhead_light_coffer(lx, 8.22, -0.75, 4.4, Color("#c8f4ff"), Color("#70f2ff"), 2.65, 13.8)

	# Crisp Unclipped Label3D Signage mounted cleanly on dock & airlock framing
	_spawn_spire_sign("Sign_SpireDock", "SPIRE DOCK // 1420M", Vector3(-6.0, 4.65, -3.85), Vector2(6.6, 1.04), Color("#6cf4ff"), Color("#091622"))
	_spawn_spire_sign("Sign_SpireTransit", "TRANSIT -> D07 / S04", Vector3(-6.0, 3.35, -3.85), Vector2(6.2, 0.88), Color("#4ecdc4"), Color("#08141e"))
	_spawn_spire_sign("Sign_Airlock01", "AIRLOCK 01 // BIO-LAB", Vector3(29.8, 4.95, -3.75), Vector2(6.4, 0.96), Color("#6cf4ff"), Color("#091520"), true)

	# Floor hazard warning stripes at Transit Pad & Blast Gate #1 threshold
	_build_floor_hazard_strip(-6.0, -1.52, 3.6, 0.42, false)
	_build_floor_hazard_strip(34.3, -0.30, 0.72, 3.1, false)
	_build_floor_hazard_strip(37.7, -0.30, 0.72, 3.1, false)

	# === PANORAMIC ARMORED GLASS WALL WITH STRUCTURAL STEEL MULLIONS (X = +2..+31) ===
	_create_visual_box("PanoParapet", Vector3(30.0, 1.35, 0.72), Vector3(16.5, 0.675, -5.8), _bulkhead_mat_clinical)
	_create_visual_box("PanoSillCap", Vector3(30.2, 0.14, 0.92), Vector3(16.5, 1.38, -5.75), _titanium_mat)
	_create_visual_box("PanoHeader", Vector3(30.0, 1.75, 0.80), Vector3(16.5, 8.60, -5.8), _bulkhead_mat_clinical)
	# Mid-height horizontal structural transom beam across panoramic window
	_create_visual_box("PanoTransomMid", Vector3(29.4, 0.24, 0.44), Vector3(16.5, 5.85, -5.92), _dark_frame_mat)
	_create_visual_box("PanoTransomTrim", Vector3(29.4, 0.08, 0.50), Vector3(16.5, 5.72, -5.88), _titanium_mat)

	var pano_glass := _create_visual_box("PanoArmoredGlass", Vector3(29.2, 6.7, 0.08), Vector3(16.5, 4.65, -6.1), _glass_mat)
	pano_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for mx in [2.5, 8.3, 14.1, 19.9, 25.7, 30.8]:
		# Multi-member I-beam steel window mullion with flange & bolted corner gusset plates
		_create_visual_box("PanoMullionWeb_%d" % int(mx * 10), Vector3(0.28, 8.6, 0.74), Vector3(mx, 4.4, -5.85), _dark_frame_mat)
		_create_visual_box("PanoMullionFlange_%d" % int(mx * 10), Vector3(0.46, 8.6, 0.14), Vector3(mx, 4.4, -5.48), _titanium_mat)
		var gusset_top := _create_visual_box("PanoGussetTop_%d" % int(mx * 10), Vector3(0.32, 1.45, 0.52), Vector3(mx, 7.35, -5.50), _dark_frame_mat)
		gusset_top.rotation_degrees.x = 26.0
		var gusset_bot := _create_visual_box("PanoGussetBot_%d" % int(mx * 10), Vector3(0.36, 0.95, 0.54), Vector3(mx, 1.65, -5.52), _dark_frame_mat)
		gusset_bot.rotation_degrees.x = -22.0

	# High-Altitude Skyscrapers, Cloud Deck & Passing Corporate Service Drones behind the glass
	_build_high_altitude_vista(2.0, 32.0)

	# Return Spire Transit Elevator / Metro Terminal at X = -6.0
	var metro_term := _spawn_prop(InteractableProp.PropKind.METRO_TERMINAL, Vector3(-6.0, 0.0, -0.88), {
		"station_id": "act3_syndicate_spire"
	})
	metro_term.name = "SpireReturnMetroTerminal"
	metro_term.metro_requested.connect(func(sid: String) -> void: metro_requested.emit(sid))

	# Lore Terminal & Starter Supply Cache
	_spawn_prop(InteractableProp.PropKind.LORE_TERMINAL, Vector3(6.5, 0.0, -1.28), {
		"title": "Spire Airlock Telemetry", "lore_id": "lore_spire_airlock"
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(21.5, 0.0, -1.25), {
		"title": "Spire Security Locker", "scrap": 25, "credits": 80, "stims": 1
	})

	# Non-combat Spire Dock Console Officer stationed safely behind background line (Z = -2.75)
	_spawn_spire_personnel("spire_officer_dock", "Spire Console Officer", "Aegis Operations", Vector3(1.6, 0.0, -2.75), {
		"archetype": "spire_npc_tech_officer", "flip_h": true,
		"bubble_text": "Airlock 01 telemetry nominal. Deck seals locked.",
		"talk_line": "Executive deck clearance verified. Do not interfere with Bio-Lab containment cycles."
	})

	# Heavy Hydraulic Sci-Fi Blast Gate #1 at X = +36.0 (auto-opens smoothly on approach!)
	_spawn_blast_gate("gate_1", 36.0, "circular_iris", true, true)


func _build_high_altitude_vista(x_min: float, x_max: float) -> void:
	var cloud_back_mat := StandardMaterial3D.new()
	cloud_back_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloud_back_mat.albedo_color = Color("#1c3650")
	var sky_plane := _create_visual_box("HighAltCloudWall", Vector3(72.0, 36.0, 0.4), Vector3((x_min + x_max) * 0.5, 6.0, -28.0), cloud_back_mat, _backdrop_root)
	sky_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var cloud_band_mat := StandardMaterial3D.new()
	cloud_band_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloud_band_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_band_mat.albedo_color = Color(0.42, 0.66, 0.82, 0.24)
	for ci in range(4):
		var cb := _create_visual_box("AltCloudBand_%d" % ci, Vector3(62.0, 2.8 + float(ci) * 0.8, 0.2), Vector3(17.0, -1.8 + float(ci) * 2.2, -13.0 - float(ci) * 3.4), cloud_band_mat, _backdrop_root)
		cb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var tower_mat := StandardMaterial3D.new()
	tower_mat.albedo_color = Color("#162638")
	tower_mat.metallic = 0.55
	tower_mat.roughness = 0.42
	var tower_win_cyan := _make_emissive_mat(Color("#7cf2ff"), Color("#48dcff"), 1.25)
	var tower_win_amber := _make_emissive_mat(Color("#ffd180"), Color("#ffae42"), 1.15)
	for ti in range(6):
		var tx := -6.0 + float(ti) * 10.5
		var tz := -12.5 - float(ti % 3) * 4.2
		var tw := 3.6 + float(ti % 2) * 1.8
		_create_visual_box("SpireVistaTower_%d" % ti, Vector3(tw, 38.0, 3.8), Vector3(tx, 3.0, tz), tower_mat, _backdrop_root)
		var tmat := tower_win_cyan if (ti % 2 == 0) else tower_win_amber
		var strip := _create_visual_box("SpireVistaTrim_%d" % ti, Vector3(0.18, 34.0, 0.12), Vector3(tx - tw * 0.42, 3.0, tz + 1.96), tmat, _backdrop_root)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for wy in [-2.0, 1.5, 5.0, 8.5, 12.0]:
			var wband := _create_visual_box("SpireVistaBand_%d_%d" % [ti, int(wy)], Vector3(tw * 0.68, 0.24, 0.08), Vector3(tx, wy, tz + 1.95), tmat, _backdrop_root)
			wband.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for di in range(4):
		var drone := Node3D.new()
		drone.name = "CorpServiceDrone_%d" % di
		var dir := 1.0 if (di % 2 == 0) else -1.0
		var dy := 2.4 + float(di) * 1.45
		var dz := -8.4 - float(di % 2) * 2.4
		drone.position = Vector3(4.0 + float(di) * 7.5, dy, dz)
		_backdrop_root.add_child(drone)
		_create_visual_box("DroneHull", Vector3(1.4, 0.42, 0.65), Vector3.ZERO, _titanium_mat, drone)
		var nav_m := _make_emissive_mat(Color("#74f8ff"), Color("#48e6ff"), 1.6)
		var tail_m := _make_emissive_mat(Color("#ff9d42"), Color("#ff7e28"), 1.45)
		_create_visual_box("DroneNav", Vector3(0.24, 0.16, 0.45), Vector3(dir * 0.72, 0.0, 0.0), nav_m, drone)
		_create_visual_box("DroneThrust", Vector3(0.22, 0.14, 0.45), Vector3(-dir * 0.72, 0.0, 0.0), tail_m, drone)
		_service_drones.append({
			"node": drone,
			"base_y": dy,
			"speed": dir * (3.8 + float(di) * 1.1),
			"min_x": -4.0,
			"max_x": 38.0,
			"phase": float(di) * 1.7
		})


# ==============================================================================
# SUB-ZONE 2: STERILE BIO-LAB & PROJECT LAZARUS CRYO-GALLERY (X = +45 .. +125)
# ==============================================================================

func _build_subzone_2_biolab_cryo() -> void:
	# Sterile beveled titanium back bulkhead behind Cryo-Gallery (Z = -5.6)
	_create_visual_box("BioLabBackWall", Vector3(82.0, 9.6, 1.2), Vector3(85.0, 4.8, -5.6), _bulkhead_mat_clinical)

	# Repeating 3D angled structural wall pilasters neatly between Cryo-Pods (never blocking signs or pods!)
	for px in [45.0, 55.0, 65.0, 75.0, 85.0, 95.0, 104.5, 114.0]:
		_build_wall_pilaster(px, -4.95, 8.6, false)

	# Recessed Backlit Bio-Lab Industrial Ventilation Louvers & Diagnostic Consoles
	for vx in [45.0, 65.0, 85.0, 104.5]:
		_build_recessed_vent_louver(vx + 2.4, 2.35, -4.96, 1.75, 1.35, Color("#2ae8c0"))
	for cx in [55.0, 75.0, 95.0]:
		_build_wall_diagnostic_console(cx + 2.3, -4.82, Color("#3cf2cc"))

	# Overhead Recessed Bio-Lab Lighting Coffers
	for lx in [52.0, 66.0, 80.0, 94.0, 108.0]:
		_build_overhead_light_coffer(lx, 8.22, -0.75, 5.4, Color("#c4f6f4"), Color("#48ecd8"), 2.45, 14.2)

	# Crisp Unclipped Label3D Bio-Lab Signage (mounted cleanly at Y=5.18 ABOVE cryo-pod crowns, below top HUD!)
	_spawn_spire_sign("Sign_BioLab01", "PROJECT LAZARUS // BIO-LAB", Vector3(60.0, 5.18, -4.85), Vector2(8.2, 1.02), Color("#46f2c8"), Color("#08191e"))
	_spawn_spire_sign("Sign_BioOverride", "SECURITY OVERRIDE", Vector3(91.5, 5.18, -4.85), Vector2(6.4, 0.94), Color("#ffae42"), Color("#0d151e"))
	_spawn_spire_sign("Sign_Gate02", "BLAST GATE 02 // REACTOR", Vector3(111.5, 5.18, -4.85), Vector2(7.8, 0.98), Color("#6cf4ff"), Color("#091520"))

	# Floor hazard stripes at Stair Landings, Bio-Lab Override, and Blast Gate #2
	_build_floor_hazard_strip(49.0, -0.85, 0.75, 2.2, false)
	_build_floor_hazard_strip(92.0, -1.25, 2.4, 0.55, false)
	_build_floor_hazard_strip(116.3, -0.30, 0.72, 3.1, false)
	_build_floor_hazard_strip(119.7, -0.30, 0.72, 3.1, false)

	# === 7 LAYERED TRANSLUCENT GLASS LAZARUS CRYO-PODS (strictly Z = -3.65, clear of combat lane!) ===
	var pod_xs := [50.0, 60.0, 70.0, 80.0, 90.0, 100.0, 109.0]
	for i in range(pod_xs.size()):
		_spawn_lazarus_cryo_pod(Vector3(pod_xs[i], 0.0, -3.65), i + 1, int(pod_xs[i]))

	# === ELEVATED GLASS-AND-STEEL OBSERVATION CATWALK (Y = 3.5, X = 56.0 .. 110.0) ===
	var catwalk_glass := StandardMaterial3D.new()
	catwalk_glass.albedo_color = Color("#1e3544")
	catwalk_glass.metallic = 0.78
	catwalk_glass.roughness = 0.16
	_create_solid_block("BioCatwalkDeckW", Vector3(26.0, 0.22, 2.25), Vector3(69.0, CATWALK_Y - 0.11, -0.85), catwalk_glass)
	var catwalk_landing := _create_pass_through_slab("BioCatwalkLadderLanding", Vector3(2.0, 0.22, 2.25), Vector3(83.0, CATWALK_Y - 0.11, -0.85), catwalk_glass)
	_create_solid_block("BioCatwalkDeckE", Vector3(26.0, 0.22, 2.25), Vector3(97.0, CATWALK_Y - 0.11, -0.85), catwalk_glass)

	var lip_m := _make_emissive_mat(Color("#7cf8ff"), Color("#42e4ff"), 1.15)
	var lip := _create_visual_box("BioCatwalkLip", Vector3(54.0, 0.06, 0.08), Vector3(83.0, CATWALK_Y - 0.12, 0.28), lip_m)
	lip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glass_rail := _create_visual_box("BioCatwalkGlassRail", Vector3(54.0, 0.92, 0.05), Vector3(83.0, CATWALK_Y + 0.48, -1.94), _glass_mat)
	glass_rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box("BioCatwalkHandrail", Vector3(54.0, 0.07, 0.09), Vector3(83.0, CATWALK_Y + 0.96, -1.94), _titanium_mat)

	for cx in [57.0, 68.0, 79.0, 87.0, 98.0, 109.0]:
		_create_visual_box("BioCatwalkCol_%d" % int(cx), Vector3(0.24, CATWALK_Y - 0.12, 0.24), Vector3(cx, (CATWALK_Y - 0.12) * 0.5, -1.85), _titanium_mat)
		_create_visual_box("BioCatwalkBracket_%d" % int(cx), Vector3(0.36, 0.34, 0.36), Vector3(cx, CATWALK_Y - 0.32, -1.85), _dark_frame_mat)

	_build_walkable_stairs("BioWestStairs", 49.0, 56.0, 0.0, CATWALK_Y, -0.85)
	_build_walkable_stairs("BioEastStairs", 117.0, 110.0, 0.0, CATWALK_Y, -0.85)

	_spawn_ladder(83.0, 0.0, CATWALK_Y, -0.85, {
		"style": Ladder3D.LadderStyle.WALL_LADDER,
		"title": "BIO-LAB OBSERVATION CATWALK",
		"bracket_depth": 0.45,
		"pass_through_body": catwalk_landing
	})

	# Bio-Lab Security Override Terminal at X = +92.0 (Act 3 Quest 1 Target — unlocks Blast Gate #2!)
	var override_term := _spawn_prop(InteractableProp.PropKind.BIOLAB_OVERRIDE, Vector3(92.0, 0.0, -1.15), {
		"title": "Bio-Lab Security Override", "ram_cost": 1
	})
	override_term.name = "SpireBioLabOverrideTerminal"
	override_term.biolab_override_activated.connect(_on_biolab_override_activated)

	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(64.0, CATWALK_Y, -1.25), {
		"title": "Bio-Lab Research Cache", "scrap": 28, "credits": 95, "chips": 1, "stims": 1
	})
	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(102.0, CATWALK_Y, -1.25), {
		"title": "Cryo-Lab Containment Case", "scrap": 26, "credits": 85, "chips": 1
	})

	# Non-combat Spire Bio-Lab Personnel stationed safely behind background line (Z = -2.65..-2.90, near Cryo-Pods & consoles)
	_spawn_spire_personnel("spire_sci_biolab_1", "Lazarus Researcher", "Bio-Lab Staff", Vector3(56.4, 0.0, -2.78), {
		"archetype": "spire_npc_scientist", "flip_h": false,
		"bubble_text": "Cryo-fluid thermal balance within tolerance.",
		"talk_line": "Lazarus stasis pods require continuous coolant pressure. Stay clear of the glass manifold."
	})
	_spawn_spire_personnel("spire_sci_biolab_2", "Lead Bio-Analyst", "Bio-Lab Staff", Vector3(73.6, 0.0, -2.72), {
		"archetype": "spire_npc_scientist", "flip_h": false,
		"bubble_text": "Specimen LZ-04 vitals spiking...",
		"talk_line": "Specimen LZ-04 vitals spiking... Director Vex ordered the neural tether pushed past redline."
	})
	_spawn_spire_personnel("spire_hazmat_biolab", "Containment Tech", "Bio-Lab Staff", Vector3(78.2, 0.0, -2.84), {
		"archetype": "spire_npc_hazmat", "flip_h": true,
		"bubble_text": "Containment seals at 98%.",
		"talk_line": "Containment seals at 98%. Aegis Spec-Ops units are on full Bio-Lab patrol."
	})

	# Corporate Aegis Spec-Ops Exo-Troopers & Aegis Sentry Orbs
	_spawn_enforcer(Vector3(56.5, 0.0, -0.3), "spire_specops", "AEGIS SPEC-OPS")
	_spawn_enforcer(Vector3(68.0, CATWALK_Y, -0.75), "spire_specops", "AEGIS SPEC-OPS")
	_spawn_enforcer(Vector3(75.5, 0.0, -0.3), "spire_specops", "AEGIS SPEC-OPS")
	_spawn_drone(Vector3(81.2, 1.55, -0.3))
	_spawn_enforcer(Vector3(96.5, CATWALK_Y, -0.75), "spire_specops", "AEGIS SPEC-OPS")
	_spawn_enforcer(Vector3(104.0, 0.0, -0.3), "spire_specops", "AEGIS SPEC-OPS")
	_spawn_drone(Vector3(111.5, 2.25, -0.3))

	# Heavy Hydraulic Bio-Lab Quarantine Blast Gate #2 at X = +118.0
	var qm := get_node_or_null("/root/QuestManager")
	var gate2_already_open := qm != null and (bool(qm.get("spire_biolab_overridden")) or bool(qm.call("is_quest_completed", "act3_01_spire_breach")))
	_spawn_blast_gate("gate_2", 118.0, "bio_quarantine", gate2_already_open, false)
	if gate2_already_open:
		unlock_and_open_blast_gate("gate_2", true)


func _spawn_lazarus_cryo_pod(pos: Vector3, pod_num: int, idx_tag: int) -> void:
	var pod := Node3D.new()
	pod.name = "LazarusCryoPod_%d" % idx_tag
	pod.position = pos
	pod.add_to_group("spire_cryo_pods")
	_world_root.add_child(pod)

	# 1. Heavy Dark-Metal Bolted Bottom Pressure Cap & Multi-Tier Plinth
	_create_cylinder("PodPlinthBase", 1.04, 0.24, Vector3(0.0, 0.12, 0.0), Vector3.ZERO, _dark_frame_mat, pod, 16)
	_create_cylinder("PodBottomCap", 0.92, 0.34, Vector3(0.0, 0.40, 0.0), Vector3.ZERO, _titanium_mat, pod, 16)
	_create_cylinder("PodBottomCollar", 0.84, 0.12, Vector3(0.0, 0.62, 0.0), Vector3.ZERO, _dark_frame_mat, pod, 16)

	# 2. Heavy Dark-Metal Bolted Top Pressure Cap & Valve Manifold
	_create_cylinder("PodTopCollar", 0.84, 0.12, Vector3(0.0, 4.02, 0.0), Vector3.ZERO, _dark_frame_mat, pod, 16)
	_create_cylinder("PodTopCap", 0.94, 0.36, Vector3(0.0, 4.26, 0.0), Vector3.ZERO, _titanium_mat, pod, 16)
	_create_cylinder("PodTopDome", 0.64, 0.20, Vector3(0.0, 4.52, 0.0), Vector3.ZERO, _dark_frame_mat, pod, 16)

	# Radial Pressure Bolts around both top and bottom caps (8 bolts each)
	for bi in range(8):
		var ang := TAU * float(bi) / 8.0
		var bx := cos(ang) * 0.88
		var bz := sin(ang) * 0.88
		_create_cylinder("PodBotBolt_%d" % bi, 0.045, 0.09, Vector3(bx, 0.56, bz), Vector3.ZERO, _chrome_mat, pod, 6)
		_create_cylinder("PodTopBolt_%d" % bi, 0.045, 0.09, Vector3(bx, 4.44, bz), Vector3.ZERO, _chrome_mat, pod, 6)

	# Glowing subtle teal sealing rings inside top & bottom pressure caps
	var seal_mat := _make_emissive_mat(Color("#4cf6d4"), Color("#24e4bc"), 1.05)
	var bseal := _create_cylinder("PodBottomSeal", 0.78, 0.05, Vector3(0.0, 0.66, 0.0), Vector3.ZERO, seal_mat, pod, 18)
	var tseal := _create_cylinder("PodTopSeal", 0.78, 0.05, Vector3(0.0, 3.96, 0.0), Vector3.ZERO, seal_mat, pod, 18)
	bseal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tseal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Umbilical Coolant Hoses feeding BACK into rear bulkhead manifold (Z = -1.45, NEVER blocking wall signs above!)
	var coolant_line_mat := _make_emissive_mat(Color("#54f4dc"), Color("#24d8c0"), 0.85)
	for hx in [-0.34, 0.0, 0.34]:
		var h_mat: Material = coolant_line_mat if is_equal_approx(hx, 0.0) else _dark_frame_mat
		var rad := 0.065 if is_equal_approx(hx, 0.0) else 0.11
		# Rear horizontal feeder from top dome into back wall at Y=4.48 (well below signs at Y=5.85!)
		_create_cylinder("PodTopUmbilical_%d" % int(hx * 100), rad, 1.55, Vector3(hx, 4.48, -0.78), Vector3(90.0, 0.0, 0.0), h_mat, pod, 10)
		# Floor umbilical hose from bottom plinth back into floor trough
		_create_cylinder("PodBotUmbilical_%d" % int(hx * 100), rad * 0.9, 1.25, Vector3(hx, 0.24, -0.72), Vector3(90.0, 0.0, 0.0), h_mat, pod, 10)

	# 3. Inner Glowing Emerald-Teal Suspension Fluid Column
	var fluid := _create_cylinder("PodSuspensionFluid", 0.65, 3.24, Vector3(0.0, 2.31, 0.0), Vector3.ZERO, _cryo_fluid_mat, pod, 20)
	fluid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 4. Outer Translucent Specular Fresnel Glass Cylinder
	var glass_cyl := _create_cylinder("PodGlassTank", 0.77, 3.32, Vector3(0.0, 2.31, 0.0), Vector3.ZERO, _cryo_glass_mat, pod, 24)
	glass_cyl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 4 Vertical Steel Pressure Tie-Rods framing the glass cylinder
	for ang_deg in [42.0, 138.0, 222.0, 318.0]:
		var a := deg_to_rad(ang_deg)
		_create_cylinder("PodTieRod_%d" % int(ang_deg), 0.042, 3.55, Vector3(cos(a) * 0.84, 2.31, sin(a) * 0.84), Vector3.ZERO, _dark_frame_mat, pod, 8)

	# 5. Moody Dark Suspended Bio-Specimen Silhouette (sculpted multi-part humanoid + spine neural cables)
	var spec_pivot := Node3D.new()
	spec_pivot.name = "PodBioSpecimen"
	spec_pivot.position = Vector3(0.0, 2.30, 0.0)
	pod.add_child(spec_pivot)

	var spec_mat := StandardMaterial3D.new()
	spec_mat.albedo_color = Color("#030a0e")
	spec_mat.metallic = 0.08
	spec_mat.roughness = 0.72
	# Head + neck + bold angled shoulders + torso + tucked limbs
	var head_mi := MeshInstance3D.new()
	var head_sph := SphereMesh.new()
	head_sph.radius = 0.20
	head_sph.height = 0.44
	head_mi.mesh = head_sph
	head_mi.material_override = spec_mat
	head_mi.position = Vector3(0.0, 0.80, 0.05)
	spec_pivot.add_child(head_mi)

	_create_cylinder("SpecNeck", 0.08, 0.18, Vector3(0.0, 0.56, 0.02), Vector3.ZERO, spec_mat, spec_pivot, 8)
	_create_visual_box("SpecShoulders", Vector3(0.64, 0.22, 0.26), Vector3(0.0, 0.42, 0.02), spec_mat, spec_pivot)
	_create_cylinder("SpecTorso", 0.24, 0.74, Vector3(0.0, 0.08, 0.02), Vector3.ZERO, spec_mat, spec_pivot, 10)
	_create_cylinder("SpecPelvis", 0.20, 0.26, Vector3(0.0, -0.34, 0.02), Vector3.ZERO, spec_mat, spec_pivot, 10)
	for side in [-1.0, 1.0]:
		var arm := _create_cylinder("SpecArm_%d" % int(side), 0.072, 0.66, Vector3(side * 0.34, 0.12, 0.06), Vector3(12.0, 0.0, side * 14.0), spec_mat, spec_pivot, 8)
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var leg := _create_cylinder("SpecLeg_%d" % int(side), 0.088, 0.76, Vector3(side * 0.14, -0.74, 0.05), Vector3(-14.0, 0.0, side * 5.0), spec_mat, spec_pivot, 8)
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Subtle neural tether from specimen neck up to top cap
	_create_cylinder("SpecNeuralTether", 0.025, 0.95, Vector3(0.0, 1.24, -0.06), Vector3.ZERO, _dark_frame_mat, spec_pivot, 6)

	_cryo_specimens.append({
		"node": spec_pivot,
		"base_y": 2.30,
		"phase": float(pod_num) * 1.15
	})

	# 6. Floating Holographic ECG / Status Readout Strip cantilevered beside the tank
	_create_visual_box("PodECGArm", Vector3(0.36, 0.06, 0.06), Vector3(0.96, 2.25, 0.30), _dark_frame_mat, pod)
	var holo_bg := StandardMaterial3D.new()
	holo_bg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	holo_bg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	holo_bg.albedo_color = Color(0.04, 0.22, 0.24, 0.62)
	var holo_panel := _create_visual_box("PodECGPanel", Vector3(0.74, 1.12, 0.025), Vector3(1.38, 2.25, 0.36), holo_bg, pod)
	holo_panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ecg_mat := _make_emissive_mat(Color("#54f8d8"), Color("#28e8c4"), 1.05)
	# Top & bottom holo frame edges + crisp ECG vital telemetry bars
	var top_bar := _create_visual_box("PodECGTopRim", Vector3(0.74, 0.035, 0.03), Vector3(1.38, 2.80, 0.37), ecg_mat, pod)
	var bot_bar := _create_visual_box("PodECGBotRim", Vector3(0.74, 0.035, 0.03), Vector3(1.38, 1.70, 0.37), ecg_mat, pod)
	top_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bot_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bar_widths := [0.52, 0.36, 0.56, 0.28, 0.44]
	for bi in range(bar_widths.size()):
		var bw: float = bar_widths[bi]
		var bar := _create_visual_box("PodECGBar_%d" % bi, Vector3(bw, 0.048, 0.02), Vector3(1.38 - (0.56 - bw) * 0.5, 2.46 - float(bi) * 0.16, 0.385), ecg_mat, pod)
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var id_lbl := Label3D.new()
	id_lbl.name = "PodTankCode"
	id_lbl.text = "LZ-0%d" % pod_num
	id_lbl.font_size = 28
	id_lbl.pixel_size = 0.0046
	id_lbl.modulate = Color("#74fff0")
	id_lbl.outline_size = 4
	id_lbl.outline_modulate = Color(0.02, 0.08, 0.10, 0.9)
	id_lbl.shaded = false
	id_lbl.position = Vector3(1.38, 2.66, 0.39)
	pod.add_child(id_lbl)

	# 7. Subtle Rising Micro-Bubble Particles inside the fluid cylinder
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
		pm.emission_ring_radius = 0.52
		pm.emission_ring_inner_radius = 0.12
		pm.direction = Vector3(0.0, 1.0, 0.0)
		pm.spread = 6.0
		pm.initial_velocity_min = 0.72
		pm.initial_velocity_max = 1.25
		pm.gravity = Vector3.ZERO
		pm.scale_min = 0.65
		pm.scale_max = 1.35
		bub.process_material = pm
		var bm := SphereMesh.new()
		bm.radius = 0.024
		bm.height = 0.048
		bm.radial_segments = 6
		bm.rings = 4
		var bmat := _make_emissive_mat(Color("#b6fff4"), Color("#68fce4"), 1.25)
		bm.material = bmat
		bub.draw_pass_1 = bm
		bub.position = Vector3(0.0, 0.78, 0.0)
		pod.add_child(bub)

	if pod_num % 2 == 1:
		var cl := OmniLight3D.new()
		cl.light_color = Color("#34ecc8")
		cl.light_energy = 1.85
		cl.omni_range = 9.0
		cl.light_volumetric_fog_energy = 0.18
		cl.position = Vector3(0.0, 2.35, 1.30)
		pod.add_child(cl)
		_cryo_lights.append(cl)


func _on_biolab_override_activated() -> void:
	unlock_and_open_blast_gate("gate_2", false)


# ==============================================================================
# SUB-ZONE 3: DEEP REACTOR CHASM BRIDGE & LASER VAULT (X = +125 .. +195)
# ==============================================================================

func _build_subzone_3_reactor_bridge() -> void:
	# Dramatic illuminated vertical Reactor Chasm backdrop (X = 122..192, Z = -7..-26)
	var chasm_wall_mat := StandardMaterial3D.new()
	chasm_wall_mat.albedo_color = Color("#1b2e42")
	chasm_wall_mat.metallic = 0.62
	chasm_wall_mat.roughness = 0.40
	_create_visual_box("ReactorChasmFarWall", Vector3(78.0, 42.0, 1.0), Vector3(156.0, 0.0, -24.5), chasm_wall_mat, _backdrop_root)

	# Illuminated structural chasm girders, backlit vent bays & buttresses on far wall
	var chasm_strip_m := _make_emissive_mat(Color("#38b8d4"), Color("#2498b8"), 0.92)
	for gy in [-4.0, 1.2, 6.4, 11.2]:
		_create_visual_box("ChasmWallGirder_%d" % int(gy * 10), Vector3(76.0, 0.68, 1.4), Vector3(156.0, gy, -23.6), _dark_frame_mat, _backdrop_root)
		var cstrip := _create_visual_box("ChasmWallStrip_%d" % int(gy * 10), Vector3(74.0, 0.12, 0.16), Vector3(156.0, gy + 0.38, -22.85), chasm_strip_m, _backdrop_root)
		cstrip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for gx in range(126, 190, 12):
		_create_visual_box("ChasmWallButtress_%d" % gx, Vector3(1.15, 36.0, 1.85), Vector3(float(gx), 2.0, -23.5), _titanium_mat, _backdrop_root)
	for bfx in [136.0, 156.0, 176.0]:
		var bfill := OmniLight3D.new()
		bfill.light_color = Color("#3ec4e6") if bfx < 170.0 else Color("#ff8a54")
		bfill.light_energy = 4.2
		bfill.omni_range = 24.0
		bfill.light_volumetric_fog_energy = 0.24
		bfill.position = Vector3(bfx, 4.8, -17.5)
		_backdrop_root.add_child(bfill)

	var abyss_glow_mat := _make_emissive_mat(Color("#226b82"), Color("#1e7894"), 1.25)
	var abyss_floor := _create_visual_box("ReactorChasmAbyssFloor", Vector3(76.0, 0.4, 22.0), Vector3(156.0, -14.5, -13.5), abyss_glow_mat, _backdrop_root)
	abyss_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Structural Steel Window Mullions & Safety Guardrails framing the Abyssal Reactor Vista along bridge rear edge (Z = -2.42)
	var bridge_glass := _create_visual_box("ChasmBridgeGlassRail", Vector3(64.0, 1.08, 0.06), Vector3(156.0, 0.58, -2.38), _glass_mat)
	bridge_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box("ChasmBridgeTopRail", Vector3(64.0, 0.10, 0.16), Vector3(156.0, 1.14, -2.38), _titanium_mat)
	for bx in range(126, 188, 6):
		_create_visual_box("BridgePost_%d" % bx, Vector3(0.20, 1.22, 0.20), Vector3(float(bx), 0.60, -2.38), _titanium_mat)
		_create_visual_box("BridgeUnderslungPier_%d" % bx, Vector3(0.46, 14.0, 0.46), Vector3(float(bx), -7.4, -2.6), _dark_frame_mat, _backdrop_root)
	# Overhead bridge structural portal mullions tying into the ceiling canopy every 12m (frames the abyss without blocking view!)
	for bmx in [128.0, 140.0, 152.0, 164.0, 176.0]:
		_create_visual_box("ChasmPortalMullion_%d" % int(bmx), Vector3(0.38, 8.6, 0.54), Vector3(bmx, 4.3, -3.55), _dark_frame_mat)
		_create_visual_box("ChasmPortalTrim_%d" % int(bmx), Vector3(0.46, 8.6, 0.12), Vector3(bmx, 4.3, -3.26), _titanium_mat)
		var brace := _create_visual_box("ChasmPortalBrace_%d" % int(bmx), Vector3(0.28, 1.8, 0.36), Vector3(bmx, 7.6, -2.95), _dark_frame_mat)
		brace.rotation_degrees.x = 32.0

	# Colossal Vertical Cyan & Amber Energy Conduits plunging into the reactor abyss
	var conduit_cyan := _make_emissive_mat(Color("#76f6ff"), Color("#38e4ff"), 1.45)
	var conduit_amber := _make_emissive_mat(Color("#ffd17a"), Color("#ff9a38"), 1.38)
	for ci in range(6):
		var cx := 129.0 + float(ci) * 11.2
		var cz := -9.2 if (ci % 2 == 0) else -16.8
		var cmat := conduit_cyan if (ci % 2 == 0) else conduit_amber
		var tube := _create_cylinder("ReactorConduit_%d" % ci, 0.44, 34.0, Vector3(cx, 1.0, cz), Vector3.ZERO, cmat, _backdrop_root)
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for ry in [-6.0, -1.0, 4.0, 9.0]:
			_create_cylinder("ConduitClamp_%d_%d" % [ci, int(ry)], 0.68, 0.34, Vector3(cx, ry, cz), Vector3.ZERO, _dark_frame_mat, _backdrop_root)

	# 3 Colossal Rotating Cooling Turbines suspended inside the Reactor Shaft
	for ti in range(3):
		var tx := 140.0 + float(ti) * 17.5
		var ty := 3.6 if (ti != 1) else 1.8
		var tz := -13.5
		_create_cylinder("TurbineHousing_%d" % ti, 3.85, 1.2, Vector3(tx, ty, tz - 0.5), Vector3(90.0, 0.0, 0.0), _dark_frame_mat, _backdrop_root)
		var hub := Node3D.new()
		hub.name = "ReactorCoolingTurbine_%d" % ti
		hub.position = Vector3(tx, ty, tz + 0.15)
		hub.set_meta("spin_speed", 1.15 if (ti % 2 == 0) else -1.35)
		_backdrop_root.add_child(hub)
		_create_cylinder("TurbineHubCore", 0.95, 0.65, Vector3.ZERO, Vector3(90.0, 0.0, 0.0), _titanium_mat, hub)
		for bi in range(6):
			var blade := _create_visual_box("TurbineBlade_%d" % bi, Vector3(0.58, 3.45, 0.16), Vector3.ZERO, _titanium_mat, hub)
			var ang := deg_to_rad(float(bi) * 60.0)
			blade.position = Vector3(cos(ang) * 1.95, sin(ang) * 1.95, 0.0)
			blade.rotation.z = ang - PI * 0.5
		_turbines.append(hub)

		var tl := OmniLight3D.new()
		tl.light_color = Color("#ffae52") if (ti == 1) else Color("#48dcff")
		tl.light_energy = 3.2
		tl.omni_range = 18.0
		tl.light_volumetric_fog_energy = 0.28
		tl.position = Vector3(tx, ty + 0.8, -5.5)
		_world_root.add_child(tl)

	# Overhead Recessed Bridge Corridor Lighting Coffers
	for lx in [132.0, 148.0, 164.0, 180.0]:
		var lc := Color("#a8ebff") if lx < 175.0 else Color("#ff8a66")
		var ec := Color("#54e4ff") if lx < 175.0 else Color("#ff5a42")
		_build_overhead_light_coffer(lx, 8.22, -0.75, 4.6, lc, ec, 2.35, 13.8)

	# Crisp Unclipped Overhead Gantry Signage (with steel roof hanger struts, cleanly framed below HUD!)
	_spawn_spire_sign("Sign_ChasmBridge", "REACTOR CHASM // BRIDGE", Vector3(134.5, 4.95, -2.95), Vector2(7.6, 0.98), Color("#ffae52"), Color("#0c141d"), true)
	_spawn_spire_sign("Sign_VaultGate03", "VAULT GATE 03 // LAZARUS CORE", Vector3(180.5, 4.95, -2.95), Vector2(8.6, 1.00), Color("#ff465c"), Color("#160a10"), true)

	# Floor hazard stripes at Laser Vault & Vault Gate #3 threshold
	_build_floor_hazard_strip(152.0, -0.30, 0.72, 3.0, true)
	_build_floor_hazard_strip(164.0, -0.30, 0.55, 2.8, true)
	_build_floor_hazard_strip(175.0, -0.30, 0.55, 2.8, true)
	_build_floor_hazard_strip(186.2, -0.30, 0.78, 3.2, true)
	_build_floor_hazard_strip(189.8, -0.30, 0.78, 3.2, true)

	# === LASER VAULT CORRIDOR ===
	_vault_gate = _spawn_prop(InteractableProp.PropKind.HACKABLE_GATE, Vector3(152.0, 0.0, 0.0), {
		"ram_cost": 2
	})
	_vault_gate.name = "SpireLaserVaultGantry"

	var vault_relay := _spawn_prop(InteractableProp.PropKind.JUNCTION_BOX, Vector3(145.5, 0.0, -1.25), {
		"ram_cost": 1, "action_label": "HACK VAULT LASER RELAY"
	})
	vault_relay.name = "SpireLaserVaultRelay"
	vault_relay.junction_hacked.connect(_on_vault_relay_hacked)

	_spawn_timed_laser_barrier(164.0, 0.0)
	_spawn_timed_laser_barrier(175.0, 1.9)

	_spawn_prop(InteractableProp.PropKind.LOOT_CRATE, Vector3(181.5, 0.0, -1.25), {
		"title": "Vault Emergency Med-Cache", "scrap": 30, "credits": 90, "stims": 2
	})

	_spawn_enforcer(Vector3(138.0, 0.0, -0.3), "spire_specops", "AEGIS SPEC-OPS")
	_spawn_drone(Vector3(157.5, 2.25, -0.3))
	_spawn_enforcer(Vector3(169.5, 0.0, -0.3), "spire_specops", "AEGIS SPEC-OPS")
	_spawn_drone(Vector3(179.0, 2.20, -0.3))

	# Colossal Heavy Hydraulic Vault Blast Gate #3 at X = +188.0
	_spawn_blast_gate("gate_3", 188.0, "hex_vault", true, true)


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


func _on_vault_relay_hacked() -> void:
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
	GameState.push_notification("VAULT LASER RELAY OVERRIDDEN — ALL BRIDGE LASER BARRIERS DISABLED!")


# ==============================================================================
# SUB-ZONE 4: THE LAZARUS CORE CHAMBER & FINAL BOSS ARENA (X = +195 .. +265)
# ==============================================================================

func _build_subzone_4_lazarus_core() -> void:
	# Deep crimson-accented beveled armored bulkhead back wall framing the Core Chamber
	_create_visual_box("CoreBackWallW", Vector3(24.0, 10.0, 1.2), Vector3(204.0, 5.0, -5.8), _bulkhead_mat_core)
	_create_visual_box("CoreBackWallE", Vector3(22.0, 10.0, 1.2), Vector3(256.0, 5.0, -5.8), _bulkhead_mat_core)

	# Heavy 3D Structural Wall Pilasters & Recessed Louvers + Diagnostic Consoles on flanking Core walls
	for px in [195.5, 203.0, 213.5, 246.5, 259.5]:
		_build_wall_pilaster(px, -5.15, 8.8, true)
	_build_recessed_vent_louver(199.2, 2.55, -5.16, 2.35, 1.65, Color("#ff3048"))
	_build_recessed_vent_louver(208.2, 2.55, -5.16, 2.35, 1.65, Color("#ff3048"))
	_build_wall_diagnostic_console(200.5, -5.02, Color("#ff3b52"))
	_build_wall_diagnostic_console(211.0, -5.02, Color("#ffae42"))

	# === STRUCTURED ARMORED REACTOR CHAMBER BACKWALL (Z = -18.5 .. -6.5, ZERO BLACK VOID!) ===
	var core_bg_mat := StandardMaterial3D.new()
	core_bg_mat.albedo_color = Color("#241520")
	core_bg_mat.metallic = 0.64
	core_bg_mat.roughness = 0.38
	_create_visual_box("CoreVaultDeepWall", Vector3(64.0, 24.0, 1.0), Vector3(230.0, 5.5, -18.6), core_bg_mat, _backdrop_root)

	# Heavy Angled A-Frame Steel Support Pylons rising behind the Reactor Core
	for pyx in [208.0, 216.5, 223.5, 236.5, 243.5, 252.0]:
		var lean := 7.0 if pyx < 230.0 else -7.0
		var pylon := _create_visual_box("CoreSupportPylon_%d" % int(pyx * 10), Vector3(1.15, 18.0, 1.55), Vector3(pyx, 5.0, -16.8), _dark_frame_mat, _backdrop_root)
		pylon.rotation_degrees.z = lean
		var p_trim := _create_visual_box("CorePylonTrim_%d" % int(pyx * 10), Vector3(0.28, 17.5, 1.68), Vector3(pyx, 5.0, -16.75), _titanium_mat, _backdrop_root)
		p_trim.rotation_degrees.z = lean

	# 2-Tier Dark Industrial Background Catwalk Galleries (Y = 1.9 & Y = 6.3, Z = -16.0)
	for gy in [1.9, 6.3]:
		_create_visual_box("CoreGalleryDeck_%d" % int(gy * 10), Vector3(54.0, 0.34, 1.85), Vector3(230.0, gy, -16.2), _dark_frame_mat, _backdrop_root)
		_create_visual_box("CoreGalleryRail_%d" % int(gy * 10), Vector3(54.0, 0.08, 0.08), Vector3(230.0, gy + 1.05, -15.32), _titanium_mat, _backdrop_root)
		for rx in range(206, 256, 6):
			_create_visual_box("CoreGalleryPost_%d_%d" % [int(gy * 10), rx], Vector3(0.10, 1.05, 0.10), Vector3(float(rx), gy + 0.54, -15.32), _titanium_mat, _backdrop_root)

	# Backlit Crimson Warning Louver Bays recessed into the deep armored reactor wall
	for lbx in [212.0, 220.0, 230.0, 240.0, 248.0]:
		_build_recessed_vent_louver(lbx, 4.2, -17.95, 4.4, 3.2, Color("#ff2842"), _backdrop_root)
		_build_recessed_vent_louver(lbx, 8.6, -17.95, 4.4, 2.2, Color("#ff4252"), _backdrop_root)

	# Chamber Rear Ambient Wash Lights so architecture reads crisply in deep perspective
	for cwx in [204.0, 218.0, 242.0, 256.0]:
		var cw_l := OmniLight3D.new()
		cw_l.light_color = Color("#e83850") if cwx < 248.0 else Color("#52d8f0")
		cw_l.light_energy = 2.4
		cw_l.omni_range = 16.0
		cw_l.light_volumetric_fog_energy = 0.18
		cw_l.position = Vector3(cwx, 4.0, -3.2 if (cwx < 210.0 or cwx > 250.0) else -13.5)
		_world_root.add_child(cw_l)

	# Structural Steel Window Mullions & Armored Glass framing the Reactor Core Vista (X = 216..244)
	_create_visual_box("CoreWindowParapet", Vector3(29.4, 1.05, 0.72), Vector3(230.0, 0.525, -5.9), _bulkhead_mat_core)
	_create_visual_box("CoreWindowHeader", Vector3(29.4, 1.45, 0.78), Vector3(230.0, 8.75, -5.9), _bulkhead_mat_core)
	var core_glass := _create_visual_box("CoreArmoredGlass", Vector3(29.0, 7.2, 0.10), Vector3(230.0, 4.6, -6.1), _glass_mat)
	core_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sx in [216.2, 222.8, 237.2, 243.8]:
		var lean_z := 6.5 if sx < 230.0 else -6.5
		var strut := _create_visual_box("CoreGlassStrut_%d" % int(sx * 10), Vector3(0.56, 9.6, 0.74), Vector3(sx, 4.8, -5.8), _dark_frame_mat)
		strut.rotation_degrees.z = lean_z
		var trim := _create_visual_box("CoreGlassStrutTrim_%d" % int(sx * 10), Vector3(0.18, 9.4, 0.80), Vector3(sx, 4.8, -5.76), _titanium_mat)
		trim.rotation_degrees.z = lean_z

	# === COLOSSAL MULTI-LAYERED GYRO LAZARUS REACTOR CORE (X = 230.0, Y = 4.65, Z = -11.2) ===
	var core_pivot := Node3D.new()
	core_pivot.name = "LazarusReactorCoreAssembly"
	core_pivot.position = Vector3(230.0, 4.65, -11.2)
	_backdrop_root.add_child(core_pivot)

	# Heavy upper & lower armored reactor containment pedestals anchoring the Core into floor & ceiling
	_create_cylinder("CorePedestalBase", 3.4, 2.2, Vector3(0.0, -4.75, 0.0), Vector3.ZERO, _dark_frame_mat, core_pivot, 12)
	_create_cylinder("CorePedestalRing", 2.6, 0.45, Vector3(0.0, -3.45, 0.0), Vector3.ZERO, _titanium_mat, core_pivot, 12)
	_create_cylinder("CoreCrownCap", 3.2, 1.8, Vector3(0.0, 4.85, 0.0), Vector3.ZERO, _dark_frame_mat, core_pivot, 12)
	_create_cylinder("CoreCrownRing", 2.4, 0.42, Vector3(0.0, 3.85, 0.0), Vector3.ZERO, _titanium_mat, core_pivot, 12)

	# Thick Shielded Power Conduits arcing diagonally from the Reactor Core down into floor bus-bars!
	var conduit_collar_mat := _make_emissive_mat(Color("#ff3b52"), Color("#e81e38"), 1.25)
	for side_dir_v in [-1.0, 1.0]:
		var side_dir: float = float(side_dir_v)
		for ci in range(3):
			var spread_x: float = side_dir * (4.4 + float(ci) * 2.2)
			var spread_z := -0.4 + float(ci) * 1.15
			var cable := _create_cylinder("CoreShieldedConduit_%d_%d" % [int(side_dir + 2), ci], 0.34, 7.6, Vector3(spread_x, -2.15, spread_z), Vector3(0.0, 0.0, side_dir * (26.0 + float(ci) * 6.0)), _dark_frame_mat, core_pivot, 10)
			cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Glowing crimson power coupler collars along each armored feeder conduit
			for k in [-1.8, 0.0, 1.8]:
				var collar := _create_cylinder("CoreConduitCollar_%d_%d_%d" % [int(side_dir + 2), ci, int(k * 10)], 0.42, 0.22, Vector3(0.0, k, 0.0), Vector3.ZERO, conduit_collar_mat, cable, 10)
				collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Floor bus-bar anchor housing
			_create_visual_box("CoreBusJunction_%d_%d" % [int(side_dir + 2), ci], Vector3(1.15, 0.95, 1.15), Vector3(spread_x * 1.38, -4.65, spread_z), _titanium_mat, core_pivot)

	# Controlled Non-Blooming Faceted Energy-Lattice Plasma Core Shader
	var plasma_sh := Shader.new()
	plasma_sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;
uniform vec4 core_dark : source_color = vec4(0.32, 0.04, 0.09, 1.0);
uniform vec4 core_hot : source_color = vec4(1.0, 0.22, 0.30, 1.0);
uniform vec4 lattice_edge : source_color = vec4(1.0, 0.56, 0.40, 1.0);
uniform float pulse_boost = 0.0;
void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.0);
	float grid_u = abs(fract(UV.x * 10.0 + TIME * 0.08) - 0.5);
	float grid_v = abs(fract(UV.y * 6.0 - TIME * 0.06) - 0.5);
	float lattice = 1.0 - smoothstep(0.03, 0.09, min(grid_u, grid_v));
	float beat = 0.85 + 0.15 * sin(TIME * (2.6 + pulse_boost * 3.5));
	vec3 col = mix(core_dark.rgb, core_hot.rgb, 0.45 + fres * 0.45);
	col = mix(col, lattice_edge.rgb, lattice * 0.72);
	ALBEDO = col;
	ROUGHNESS = 0.22;
	METALLIC = 0.35;
	EMISSION = col * ((0.85 + lattice * 0.42 + fres * 0.30) * beat * (1.0 + pulse_boost * 0.25));
}
"""
	_core_plasma_mat = ShaderMaterial.new()
	_core_plasma_mat.shader = plasma_sh
	_core_plasma_mat.set_shader_parameter("pulse_boost", 0.0)

	# Inner Faceted Plasma Crystal Core (radial_segments=10, rings=5 for crisp sci-fi facets!)
	var core_sphere_mi := MeshInstance3D.new()
	core_sphere_mi.name = "CoreFacetedPlasma"
	var sph := SphereMesh.new()
	sph.radius = 2.05
	sph.height = 4.10
	sph.radial_segments = 10
	sph.rings = 5
	core_sphere_mi.mesh = sph
	core_sphere_mi.material_override = _core_plasma_mat
	core_sphere_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core_pivot.add_child(core_sphere_mi)

	# Armored Geodesic Containment Cage wrapping the plasma core
	var cage_node := Node3D.new()
	cage_node.name = "CoreContainmentLattice"
	cage_node.set_meta("spin_axis", Vector3(0.0, 1.0, 0.0))
	cage_node.set_meta("spin_rate", 0.38)
	core_pivot.add_child(cage_node)
	for m_rot in [Vector3(0, 0, 0), Vector3(90, 0, 0), Vector3(90, 0, 60), Vector3(90, 0, -60)]:
		var cage_ring := MeshInstance3D.new()
		var ct := TorusMesh.new()
		ct.inner_radius = 2.12
		ct.outer_radius = 2.28
		ct.rings = 16
		ct.ring_segments = 6
		cage_ring.mesh = ct
		cage_ring.material_override = _dark_frame_mat
		cage_ring.rotation_degrees = m_rot
		cage_node.add_child(cage_ring)
	_core_rings.append(cage_node)

	# 3 Counter-Rotating Dark Armored Containment Gyro-Rings with Glowing Inner Edge Accents
	var ring_specs := [
		{"ir": 2.68, "or": 3.08, "axis": Vector3(0.28, 1.0, 0.22), "rate": 0.92, "fins": 6, "accent": Color("#ff3b52")},
		{"ir": 3.48, "or": 3.92, "axis": Vector3(-0.48, 0.35, 1.0), "rate": -0.78, "fins": 8, "accent": Color("#ff6a42")},
		{"ir": 4.34, "or": 4.82, "axis": Vector3(0.75, -0.42, 0.38), "rate": 0.52, "fins": 8, "accent": Color("#ff2842")},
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
		torus.rings = 24
		torus.ring_segments = 8
		ring_mi.mesh = torus
		ring_mi.material_override = _dark_frame_mat if ri != 1 else _titanium_mat
		ring_node.add_child(ring_mi)

		# Glowing inner edge accent ring
		var glow_ring := MeshInstance3D.new()
		var gtorus := TorusMesh.new()
		gtorus.inner_radius = float(spec["ir"]) - 0.12
		gtorus.outer_radius = float(spec["ir"]) + 0.01
		gtorus.rings = 24
		gtorus.ring_segments = 6
		glow_ring.mesh = gtorus
		var ac: Color = spec["accent"]
		glow_ring.material_override = _make_emissive_mat(ac.lightened(0.15), ac, 1.28)
		glow_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring_node.add_child(glow_ring)

		# Bolted radial armored stabilizer fins around each gyro-ring
		var fin_count: int = int(spec["fins"])
		var mid_r := (float(spec["ir"]) + float(spec["or"])) * 0.5
		for fi in range(fin_count):
			var fa := TAU * float(fi) / float(fin_count)
			var fin := _create_visual_box("GyroFin_%d_%d" % [ri, fi], Vector3(0.32, 0.52, 0.56), Vector3(cos(fa) * mid_r, 0.0, sin(fa) * mid_r), _titanium_mat if ri != 1 else _dark_frame_mat, ring_node)
			fin.rotation.y = -fa

		_core_rings.append(ring_node)

	# Crimson Core Ambient Pulse Lights (controlled intensity)
	for clx in [216.0, 230.0, 244.0]:
		var cl := OmniLight3D.new()
		cl.light_color = Color("#ff2d46")
		cl.light_energy = 3.1
		cl.omni_range = 19.0
		cl.light_volumetric_fog_energy = 0.36
		cl.position = Vector3(clx, 5.2, -5.2)
		_world_root.add_child(cl)
		_core_pulse_lights.append(cl)

	# Sweeping Faint Volumetric Crimson Emergency Warning Beams
	for bi in range(3):
		var bx := 208.0 + float(bi) * 20.0
		var pivot := Node3D.new()
		pivot.name = "CrimsonWarningBeam_%d" % bi
		pivot.position = Vector3(bx, 8.85, -3.4)
		pivot.set_meta("phase", float(bi) * 2.1)
		_world_root.add_child(pivot)

		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.14
		cm.bottom_radius = 2.55
		cm.height = 10.5
		cm.radial_segments = 16
		cone.mesh = cm
		var bmat := ShaderMaterial.new()
		bmat.shader = BEAM_SHADER
		bmat.set_shader_parameter("beam_color", Color("#ff2a40"))
		bmat.set_shader_parameter("beam_opacity", 0.24)
		bmat.set_shader_parameter("beam_intensity", 1.15)
		bmat.set_shader_parameter("half_height", 5.25)
		bmat.set_shader_parameter("fresnel_power", 1.75)
		cone.material_override = bmat
		cone.position = Vector3(0.0, -5.25, 0.0)
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(cone)
		_warning_beams.append(pivot)

	# Crisp Cool-White / Pale-Cyan Overhead Rim Spotlights so Player & Director Vex stay razor-sharp!
	for ax in [206.0, 222.0, 236.0, 252.0]:
		var spot := SpotLight3D.new()
		spot.light_color = Color("#d8f6ff") if ax < 248.0 else Color("#66f2ff")
		spot.light_energy = 12.2
		spot.light_volumetric_fog_energy = 0.38
		spot.spot_range = 21.0
		spot.spot_angle = 46.0
		spot.position = Vector3(ax, 9.0, 0.85)
		spot.rotation_degrees = Vector3(-84.0, 0.0, 0.0)
		_world_root.add_child(spot)

	# Crisp Unclipped Label3D Core Chamber & Mainframe Signage (cleanly above monoliths & below HUD!)
	_spawn_spire_sign("Sign_LazarusCore", "LAZARUS CORE // LOCKDOWN", Vector3(205.8, 5.15, -5.05), Vector2(8.0, 1.00), Color("#ff4258"), Color("#16090e"))
	_spawn_spire_sign("Sign_Mainframe", "MAINFRAME // PROTOCOL ZERO", Vector3(252.2, 5.15, -5.05), Vector2(8.4, 0.98), Color("#5ce8ff"), Color("#091622"))

	# === SCULPTED LAZARUS MAINFRAME DAIS & FLANKING CURVED SERVER MONOLITHS (X = +252.0) ===
	_build_lazarus_mainframe_sanctum(Vector3(252.0, 0.0, -1.15))

	var mainframe := _spawn_prop(InteractableProp.PropKind.LAZARUS_MAINFRAME, Vector3(252.0, 0.0, -1.10), {
		"title": "Lazarus Mainframe Core"
	})
	mainframe.name = "LazarusMainframeCoreTerminal"
	mainframe.lazarus_mainframe_requested.connect(func() -> void: lazarus_mainframe_requested.emit())
	_mainframe_ref = mainframe

	# Final Boss: DIRECTOR VEX // LAZARUS PRIME (X = +232.0)
	# Strictly dormant until player crosses X >= 194.0, strictly clamped inside [198.0, 256.0]!
	if not GameState.lazarus_prime_defeated:
		_boss_ref = _spawn_boss(Vector3(232.0, 0.0, -0.25), "lazarus_prime", "DIRECTOR VEX // LAZARUS PRIME")
		_boss_ref.configure_arena_containment(VEX_TRIGGER_MIN_X, VEX_ARENA_MIN_X, VEX_ARENA_MAX_X)
		_boss_ref.phase2_triggered.connect(_on_boss_phase2_triggered)
		if _boss_ref.health != null:
			_boss_ref.health.died.connect(_on_vex_defeated)

	_refresh_mainframe_sanctum_visuals()


func _build_lazarus_mainframe_sanctum(center: Vector3) -> void:
	var sanctum := Node3D.new()
	sanctum.name = "LazarusMainframeSanctum"
	sanctum.position = center
	_world_root.add_child(sanctum)

	# Flush floor hazard border framing the Mainframe dais
	_build_floor_hazard_strip(center.x, -0.45, 5.2, 0.45, false)

	# Stepped titanium pedestal platform behind the console
	_create_visual_box("MainframeDaisBase", Vector3(6.8, 0.14, 3.2), Vector3(0.0, 0.07, -1.25), _dark_frame_mat, sanctum)
	_create_visual_box("MainframeDaisDeck", Vector3(5.8, 0.10, 2.5), Vector3(0.0, 0.18, -1.30), _titanium_mat, sanctum)

	var accent_mat := _make_emissive_mat(Color("#ff3b52"), Color("#ff2842"), 1.35)
	_mainframe_accent_mats.append(accent_mat)

	# Flanking Curved Dark Armored Server Monoliths angled inward at ±22 deg
	for side in [-1.0, 1.0]:
		var mono := Node3D.new()
		mono.name = "MainframeServerMonolith_%s" % ("L" if side < 0.0 else "R")
		mono.position = Vector3(side * 2.45, 0.0, -1.35)
		mono.rotation_degrees.y = -side * 22.0
		sanctum.add_child(mono)

		# Heavy tapered monolith chassis + chamfered crown (sized cleanly below Sign_Mainframe!)
		_create_visual_box("MonoBody", Vector3(1.38, 3.85, 1.05), Vector3(0.0, 2.05, 0.0), _dark_frame_mat, mono)
		_create_visual_box("MonoArmorLeft", Vector3(0.18, 3.95, 1.15), Vector3(-0.68, 2.05, 0.02), _titanium_mat, mono)
		_create_visual_box("MonoArmorRight", Vector3(0.18, 3.95, 1.15), Vector3(0.68, 2.05, 0.02), _titanium_mat, mono)
		_create_visual_box("MonoCrown", Vector3(1.52, 0.26, 1.20), Vector3(0.0, 4.05, 0.0), _titanium_mat, mono)

		# Stacked recessed server blade louvers & crisp status LED pips
		for bi in range(6):
			var by := 0.78 + float(bi) * 0.50
			_create_visual_box("ServerBlade_%d" % bi, Vector3(1.12, 0.34, 0.10), Vector3(0.0, by, 0.52), _titanium_mat, mono)
			var led_strip := _create_visual_box("ServerLED_%d" % bi, Vector3(0.76, 0.055, 0.04), Vector3(0.0, by + 0.08, 0.58), accent_mat, mono)
			led_strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Overhead data-link arch bar connecting monoliths to central mainframe header
		var link := _create_visual_box("MonoDataLink", Vector3(1.65, 0.20, 0.24), Vector3(-side * 0.95, 3.82, -0.05), _dark_frame_mat, mono)
		link.rotation_degrees.z = side * 10.0

	# Central overhead holographic data projector ring above the Mainframe Core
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
	_mainframe_dais_light.light_volumetric_fog_energy = 0.28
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
# HEAVY HYDRAULIC SCI-FI BLAST GATES (#1 Airlock, #2 Bio-Lab, #3 Hex Vault)
# ==============================================================================

func _spawn_blast_gate(gate_id: String, x_pos: float, style_mode: String, start_unlocked: bool, auto_proximity: bool) -> void:
	var root := Node3D.new()
	root.name = "SciFiBlastGate_%s" % gate_id.to_upper()
	root.position = Vector3(x_pos, 0.0, -0.35)
	root.add_to_group("spire_blast_gates")
	_world_root.add_child(root)

	var is_hex := (style_mode == "hex_vault")
	var is_circ := (style_mode == "circular_iris")
	# Locked / closed shows crisp amber (Gates 1 & 2) or warning crimson (Gate 3); flips crisp cyan on unlock/open!
	var sealed_col := Color("#ff3048") if is_hex else Color("#ff9d2e")
	var status_mat := _make_emissive_mat(sealed_col.lightened(0.12), sealed_col, 1.18)
	var hazard_mat: Material = _hazard_crimson_mat if is_hex else _hazard_amber_mat
	var wall_mat: Material = _bulkhead_mat_core if is_hex else _bulkhead_mat_clinical

	# 1. Thick Chamfered Dark-Steel Outer Archway Frame (foreground side kept open so zero camera occlusion!)
	_create_visual_box("GateWallBack", Vector3(1.85, 9.2, 2.9), Vector3(0.0, 4.6, -3.05), wall_mat, root)
	_create_visual_box("GateRearJambFrame", Vector3(2.10, 6.2, 0.65), Vector3(0.0, 3.1, -1.78), _dark_frame_mat, root)
	_create_visual_box("GateFrontThreshold", Vector3(2.15, 0.44, 0.88), Vector3(0.0, 0.22, 1.86), _dark_frame_mat, root)
	_create_visual_box("GateHeaderArmored", Vector3(2.15, 3.05, 4.85), Vector3(0.0, 7.65, -0.25), _dark_frame_mat, root)
	_create_visual_box("GateHeaderFlange", Vector3(2.32, 0.34, 4.65), Vector3(0.0, 6.12, -0.25), _titanium_mat, root)

	# Chamfered angled inner archway shoulders
	for sz_dir in [-1.0, 1.0]:
		var chamfer := _create_visual_box("GateArchChamfer_%d" % int(sz_dir + 2), Vector3(1.92, 0.55, 1.65), Vector3(0.0, 5.65, -0.25 + sz_dir * 1.65), _dark_frame_mat, root)
		chamfer.rotation_degrees.x = sz_dir * 42.0

	# Industrial Hazard Chevron Trim Plates flanking archway header & rear jamb
	_create_visual_box("GateHeaderHazardW", Vector3(0.12, 0.48, 3.85), Vector3(-1.08, 6.36, -0.25), hazard_mat, root)
	_create_visual_box("GateHeaderHazardE", Vector3(0.12, 0.48, 3.85), Vector3(1.08, 6.36, -0.25), hazard_mat, root)
	_create_visual_box("GateJambHazardW", Vector3(0.12, 4.80, 0.48), Vector3(-1.06, 2.75, -1.68), hazard_mat, root)
	_create_visual_box("GateJambHazardE", Vector3(0.12, 4.80, 0.48), Vector3(1.06, 2.75, -1.68), hazard_mat, root)

	# Recessed Corner Floodlights on both sides of the header
	var flood_lens_mat := _make_emissive_mat(Color("#e8fbff"), Color("#94eeff"), 1.55)
	for fx in [-1.14, 1.14]:
		for fz in [-1.65, 1.15]:
			_create_visual_box("GateFloodHood_%d_%d" % [int(fx * 10), int(fz * 10)], Vector3(0.24, 0.28, 0.36), Vector3(fx, 5.82, fz), _dark_frame_mat, root)
			var lens := _create_visual_box("GateFloodLens_%d_%d" % [int(fx * 10), int(fz * 10)], Vector3(0.12, 0.16, 0.26), Vector3(fx + signf(fx) * 0.08, 5.76, fz), flood_lens_mat, root)
			lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Segmented Armored Ring + Discrete Status Light Ring Segments (switching amber/red -> crisp cyan!)
	var ring_segments := 6 if is_hex else (12 if is_circ else 8)
	var ring_radius := 3.05 if is_hex else (2.82 if is_circ else 2.74)
	var ring_center_y := 2.95 if is_hex else 2.78
	for si in range(ring_segments):
		var a0 := TAU * float(si) / float(ring_segments)
		var seg_len := (2.0 * ring_radius * sin(PI / float(ring_segments))) * 1.06
		var seg := _create_visual_box("GateArmorSeg_%d" % si, Vector3(1.62, 0.44, seg_len), Vector3(0.0, ring_center_y + cos(a0) * ring_radius, -0.25 + sin(a0) * ring_radius), _titanium_mat, root)
		seg.rotation.x = a0
		# Discrete recessed status LED segment (with dark gap between each segment!)
		var glow_seg := _create_visual_box("GateStatusSeg_%d" % si, Vector3(1.74, 0.13, seg_len * 0.66), Vector3(0.0, ring_center_y + cos(a0) * (ring_radius - 0.24), -0.25 + sin(a0) * (ring_radius - 0.24)), status_mat, root)
		glow_seg.rotation.x = a0
		glow_seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. Interlocking Heavy Mechanical Door Leaves (beveled armor ribs + retracting hydraulic locking bolts!)
	var upper_leaf := Node3D.new()
	upper_leaf.name = "BlastDoorUpperLeaf"
	root.add_child(upper_leaf)
	_create_visual_box("UpperCorePlate", Vector3(0.68, 2.72, 3.46), Vector3(0.0, 3.98, -0.25), _dark_frame_mat, upper_leaf)
	# Layered beveled titanium armor ribs on both faces
	for ry in [3.25, 4.10, 4.88]:
		_create_visual_box("UpperArmorRib_%d" % int(ry * 10), Vector3(0.84, 0.42, 3.24), Vector3(0.0, ry, -0.25), _titanium_mat, upper_leaf)
	_create_visual_box("UpperLockSeam", Vector3(0.92, 0.16, 3.36), Vector3(0.0, 2.72, -0.25), status_mat, upper_leaf)

	var lower_leaf := Node3D.new()
	lower_leaf.name = "BlastDoorLowerLeaf"
	root.add_child(lower_leaf)
	_create_visual_box("LowerCorePlate", Vector3(0.68, 2.62, 3.46), Vector3(0.0, 1.32, -0.25), _dark_frame_mat, lower_leaf)
	for ry in [0.68, 1.48, 2.15]:
		_create_visual_box("LowerArmorRib_%d" % int(ry * 10), Vector3(0.84, 0.38, 3.24), Vector3(0.0, ry, -0.25), _titanium_mat, lower_leaf)
	_create_visual_box("LowerLockSeam", Vector3(0.92, 0.14, 3.36), Vector3(0.0, 2.54, -0.25), status_mat, lower_leaf)

	# Heavy Chrome Interlocking Hydraulic Locking Bolts (retract cleanly along Z on unlock!)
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

	# 3. Flanking Twin Hydraulic Piston Cylinders on BOTH sides (X = -0.92 and X = +0.92)
	var piston_rods: Array[Node3D] = []
	for px in [-0.96, 0.96]:
		for pz in [-1.82, -2.28]:
			# Heavy dark-steel hydraulic cylinder sleeve + brass/titanium pressure collars
			_create_cylinder("HydSleeve_%d_%d" % [int(px * 10), int(pz * 10)], 0.18, 2.85, Vector3(px, 4.75, pz), Vector3.ZERO, _dark_frame_mat, root, 12)
			_create_cylinder("HydCapTop_%d_%d" % [int(px * 10), int(pz * 10)], 0.24, 0.22, Vector3(px, 6.18, pz), Vector3.ZERO, _titanium_mat, root, 12)
			_create_cylinder("HydCapBot_%d_%d" % [int(px * 10), int(pz * 10)], 0.24, 0.22, Vector3(px, 3.32, pz), Vector3.ZERO, _titanium_mat, root, 12)
			# Telescoping bright chrome piston rod animated with gate opening
			var rod := _create_cylinder("HydChromeRod_%d_%d" % [int(px * 10), int(pz * 10)], 0.095, 2.70, Vector3(px, 2.05, pz), Vector3.ZERO, _chrome_mat, root, 10)
			rod.set_meta("base_y", 2.05)
			piston_rods.append(rod)
			# Lower anchor manifold block
			_create_visual_box("HydAnchor_%d_%d" % [int(px * 10), int(pz * 10)], Vector3(0.38, 0.72, 0.38), Vector3(px, 0.36, pz), _dark_frame_mat, root)

	# Physical Blocker Collider (disabled cleanly once gate opens!)
	var blocker := StaticBody3D.new()
	blocker.name = "BlastGateBlocker"
	blocker.collision_layer = 1
	blocker.collision_mask = 0
	root.add_child(blocker)
	_add_collider_box(blocker, Vector3(0.85, 5.2, 3.8), Vector3(0.0, 2.6, -0.25))

	# Gate Status Light + Worklight Specular Rim Fill so chamfered armor & chrome hydraulic pistons pop!
	var glight := OmniLight3D.new()
	glight.light_color = sealed_col
	glight.light_energy = 2.65
	glight.omni_range = 11.0
	glight.light_volumetric_fog_energy = 0.24
	glight.position = Vector3(-1.55, 3.65, 0.45)
	root.add_child(glight)

	var work_fill := OmniLight3D.new()
	work_fill.light_color = Color("#cdeeff")
	work_fill.light_energy = 1.65
	work_fill.omni_range = 8.2
	work_fill.light_volumetric_fog_energy = 0.12
	work_fill.position = Vector3(-2.15, 3.25, 1.55)
	root.add_child(work_fill)

	# 4. Dual Pressurized White/Cyan Steam Vent Nozzles & Burst Particles on Gate Open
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
	# Crisp amber/red -> radiant cyan status shift on unlock/open!
	var open_col := Color("#3cf2ff")
	if halo_mat != null:
		halo_mat.albedo_color = open_col.lightened(0.20)
		halo_mat.emission = open_col
	if glight != null:
		glight.light_color = open_col
	var steams: Array = g.get("steam_list", [])
	for s in steams:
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

	# Retract central hydraulic locking bolts outward cleanly during the first 40% of opening
	var bolt_p := clampf(p * 2.5, 0.0, 1.0)
	var bolts: Array = g.get("lock_bolts", [])
	for b in bolts:
		var bn := b as Node3D
		if bn != null and is_instance_valid(bn):
			var base_z := float(bn.get_meta("base_z", 0.0))
			var dir_z := float(bn.get_meta("dir_z", 1.0))
			bn.position.z = base_z + dir_z * bolt_p * 1.15
			bn.visible = p < 0.72

	# Retract twin hydraulic chrome piston rods upward into cylinder sleeves
	var rods: Array = g.get("piston_rods", [])
	for r in rods:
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
		if bool(g["unlocked"]) and not bool(g["is_open"]):
			if bool(g["auto_proximity"]) and absf(player_x - gx) <= 7.2:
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
# LIVE ANIMATION UPDATES (DRONES, CRYO SPECIMENS, TURBINES, CORE, LASERS)
# ==============================================================================

func _update_service_drones(delta: float) -> void:
	for item in _service_drones:
		var node := item["node"] as Node3D
		if not is_instance_valid(node):
			continue
		var spd := float(item["speed"])
		node.position.x += spd * delta
		node.position.y = float(item["base_y"]) + sin(_fx_time * 1.8 + float(item["phase"])) * 0.28
		if spd > 0.0 and node.position.x > float(item["max_x"]):
			node.position.x = float(item["min_x"])
		elif spd < 0.0 and node.position.x < float(item["min_x"]):
			node.position.x = float(item["max_x"])


func _update_cryo_specimens() -> void:
	for item in _cryo_specimens:
		var node := item["node"] as Node3D
		if is_instance_valid(node):
			var ph := float(item["phase"])
			node.position.y = float(item["base_y"]) + sin(_fx_time * 1.15 + ph) * 0.08
			node.rotation.y = sin(_fx_time * 0.45 + ph) * 0.16


func _update_turbines_and_core(delta: float) -> void:
	for tb in _turbines:
		if is_instance_valid(tb):
			tb.rotation.z += float(tb.get_meta("spin_speed", 1.1)) * delta

	var core_mult := 1.0 + _phase2_intensity * 0.85
	for cr in _core_rings:
		if is_instance_valid(cr):
			var axis := (cr.get_meta("spin_axis", Vector3.UP) as Vector3).normalized()
			var rate := float(cr.get_meta("spin_rate", 0.9)) * core_mult
			cr.rotate(axis, rate * delta)

	if _core_plasma_mat != null:
		_core_plasma_mat.set_shader_parameter("pulse_boost", _phase2_intensity)

	for wb in _warning_beams:
		if is_instance_valid(wb):
			var ph := float(wb.get_meta("phase", 0.0))
			wb.rotation_degrees.z = sin(_fx_time * (1.35 + _phase2_intensity * 1.1) + ph) * 28.0
			wb.rotation_degrees.x = 12.0 + cos(_fx_time * 0.9 + ph) * 8.0

	for i in range(_core_pulse_lights.size()):
		var cl := _core_pulse_lights[i]
		if is_instance_valid(cl):
			var pulse := 0.80 + 0.28 * sin(_fx_time * (3.0 + _phase2_intensity * 3.5) + float(i) * 1.4)
			cl.light_energy = (3.0 + _phase2_intensity * 0.85) * pulse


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
	var target_blend := clampf((player_x - 182.0) / 18.0, 0.0, 1.0)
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
		env.ambient_light_color = Color("#1b3246").lerp(Color("#32121b"), _current_core_blend)
		env.ambient_light_energy = lerpf(0.72, 0.64, _current_core_blend)
		env.fog_light_color = Color("#0c1622").lerp(Color("#1a0910"), _current_core_blend)
		env.volumetric_fog_albedo = Color("#74b6cc").lerp(Color("#cc5464"), _current_core_blend)
	var dlight := parent_scene.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if dlight != null:
		dlight.light_color = Color("#bde8ff").lerp(Color("#e8b0bc"), _current_core_blend)


# ==============================================================================
# 3D ARCHITECTURAL DRESSING HELPERS (PILASTERS, COFFERS, CONDUITS, LOUVERS, CONSOLES)
# ==============================================================================

func _build_wall_pilaster(x_pos: float, z_pos: float, height: float, is_core: bool) -> void:
	var root := Node3D.new()
	root.name = "WallPilaster_%d" % int(x_pos * 10)
	root.position = Vector3(x_pos, 0.0, z_pos)
	_world_root.add_child(root)

	# Heavy lower armored kick-plate + vertical structural steel rib + outer brushed titanium flange
	_create_visual_box("KickPlate", Vector3(0.76, 1.38, 0.68), Vector3(0.0, 0.69, 0.08), _dark_frame_mat, root)
	_create_visual_box("MainRib", Vector3(0.54, height, 0.48), Vector3(0.0, height * 0.5, 0.0), _dark_frame_mat, root)
	_create_visual_box("OuterFlange", Vector3(0.62, height - 1.2, 0.14), Vector3(0.0, height * 0.5 + 0.4, 0.24), _titanium_mat, root)

	# Angled 45-degree upper haunch knee bracket tying pilaster into overhead rib
	var knee := _create_visual_box("UpperKnee", Vector3(0.46, 1.65, 0.52), Vector3(0.0, height - 1.15, 0.52), _dark_frame_mat, root)
	knee.rotation_degrees.x = 34.0

	# Thin recessed vertical accent indicator pip at waist height
	var pip_col := Color("#ff354e") if is_core else Color("#4ceeff")
	var pip_mat := _make_emissive_mat(pip_col, pip_col, 0.95)
	var pip := _create_visual_box("PilasterPip", Vector3(0.10, 0.62, 0.04), Vector3(0.0, 2.65, 0.32), pip_mat, root)
	pip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_overhead_light_coffer(x_pos: float, y_pos: float, z_pos: float, length_x: float, light_col: Color, emit_col: Color, light_energy: float, omni_range: float) -> void:
	var coffer := Node3D.new()
	coffer.name = "OverheadCoffer_%d" % int(x_pos)
	coffer.position = Vector3(x_pos, y_pos, z_pos)
	_world_root.add_child(coffer)

	# Recessed dark-steel housing + angled brushed-titanium reflector baffles
	_create_visual_box("CofferHousing", Vector3(length_x + 0.45, 0.36, 0.88), Vector3(0.0, 0.22, 0.0), _dark_frame_mat, coffer)
	for bz in [-0.36, 0.36]:
		var baffle := _create_visual_box("CofferBaffle_%d" % int(bz * 100), Vector3(length_x + 0.30, 0.20, 0.08), Vector3(0.0, -0.02, bz), _titanium_mat, coffer)
		baffle.rotation_degrees.x = -24.0 if bz < 0.0 else 24.0

	var diff_mat := _make_emissive_mat(light_col.lightened(0.22), emit_col, 1.38)
	var tube := _create_visual_box("CofferDiffuser", Vector3(length_x, 0.08, 0.34), Vector3(0.0, 0.03, 0.0), diff_mat, coffer)
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var pl := OmniLight3D.new()
	pl.light_color = light_col
	pl.light_energy = light_energy
	pl.omni_range = omni_range
	pl.light_volumetric_fog_energy = 0.20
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

	# Overhead perforated steel cable tray rails
	_create_visual_box("CableTrayRailF", Vector3(span, 0.14, 0.08), Vector3(mid_x, y_base + 0.52, z_base + 0.42), _dark_frame_mat, run)
	_create_visual_box("CableTrayRailB", Vector3(span, 0.14, 0.08), Vector3(mid_x, y_base + 0.52, z_base - 0.12), _dark_frame_mat, run)
	_create_visual_box("CableTrayDeck", Vector3(span, 0.06, 0.58), Vector3(mid_x, y_base + 0.46, z_base + 0.15), _titanium_mat, run)

	# 3 Bundled Industrial Conduit Pipes: Weathered Copper, Dark Gunmetal Steel, and Glowing Cyan/Crimson Coolant Line
	var copper_pipe := _create_cylinder("CopperConduitPipe", 0.105, span, Vector3(mid_x, y_base + 0.14, z_base + 0.28), Vector3(0.0, 0.0, 90.0), _copper_pipe_mat, run, 10)
	var steel_pipe := _create_cylinder("SteelConduitPipe", 0.135, span, Vector3(mid_x, y_base - 0.12, z_base + 0.14), Vector3(0.0, 0.0, 90.0), _dark_frame_mat, run, 10)
	var cool_col := Color("#ff354e") if is_core else Color("#3ceeff")
	var cool_mat := _make_emissive_mat(cool_col.lightened(0.15), cool_col, 0.88)
	var cool_pipe := _create_cylinder("CoolantConduitPipe", 0.062, span, Vector3(mid_x, y_base + 0.34, z_base + 0.32), Vector3(0.0, 0.0, 90.0), cool_mat, run, 8)
	copper_pipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	steel_pipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cool_pipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Repeating Pipe Clamp Brackets every ~5.5m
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

	# Recessed dark-steel outer frame box
	_create_visual_box("VentFrameT", Vector3(w + 0.22, 0.12, 0.26), Vector3(0.0, h * 0.5 + 0.05, 0.04), _dark_frame_mat, vent)
	_create_visual_box("VentFrameB", Vector3(w + 0.22, 0.12, 0.26), Vector3(0.0, -h * 0.5 - 0.05, 0.04), _dark_frame_mat, vent)
	_create_visual_box("VentFrameL", Vector3(0.12, h + 0.14, 0.26), Vector3(-w * 0.5 - 0.05, 0.0, 0.04), _dark_frame_mat, vent)
	_create_visual_box("VentFrameR", Vector3(0.12, h + 0.14, 0.26), Vector3(w * 0.5 + 0.05, 0.0, 0.04), _dark_frame_mat, vent)

	# Soft backlit industrial plenum behind louver slats
	var back_mat := _make_emissive_mat(backlight_col.darkened(0.35), backlight_col, 0.78)
	var plenum := _create_visual_box("VentBacklight", Vector3(w - 0.04, h - 0.04, 0.04), Vector3(0.0, 0.0, -0.02), back_mat, vent)
	plenum.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 5 Angled horizontal industrial steel louver slats
	var slat_count := 5
	for si in range(slat_count):
		var frac := (float(si) + 0.5) / float(slat_count) - 0.5
		var slat := _create_visual_box("VentSlat_%d" % si, Vector3(w - 0.06, 0.06, 0.20), Vector3(0.0, frac * (h - 0.18), 0.08), _titanium_mat, vent)
		slat.rotation_degrees.x = -26.0
		slat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_wall_diagnostic_console(x_pos: float, z_pos: float, accent_col: Color) -> void:
	var cons := Node3D.new()
	cons.name = "WallDiagConsole_%d" % int(x_pos * 10)
	cons.position = Vector3(x_pos, 0.0, z_pos)
	_world_root.add_child(cons)

	# Wall-mounted housing + angled operator shelf + recessed glowing telemetry monitor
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
	# Twin floor power conduits feeding upward into console
	for cx in [-0.45, 0.45]:
		_create_cylinder("ConsoleFeed_%d" % int(cx * 100), 0.055, 1.25, Vector3(cx, 0.62, -0.02), Vector3.ZERO, _dark_frame_mat, cons, 8)


func _build_floor_hazard_strip(x_pos: float, z_pos: float, w: float, d: float, is_crimson: bool) -> void:
	var mat: Material = _hazard_crimson_mat if is_crimson else _hazard_amber_mat
	var plate := _create_visual_box("FloorHazard_%d_%d" % [int(x_pos * 10), int(z_pos * 10)], Vector3(w, 0.018, d), Vector3(x_pos, 0.011, z_pos), mat)
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ==============================================================================
# HELPERS: STAIRS, LADDERS, PROPS, ENEMIES, ZERO-CLIP LABEL3D SIGNAGE, GEOMETRY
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
	## Sculpted industrial sci-fi wall/gantry sign using centered Label3D with guaranteed >= 14% horizontal margin
	## on BOTH left and right sides so ZERO characters can ever clip or overflow its backing frame!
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

	# Measure exact label width via BOTH Label3D AABB and fallback font string metrics
	var aabb_w := lbl.get_aabb().size.x
	var font_w := 0.0
	if ThemeDB.fallback_font != null:
		font_w = ThemeDB.fallback_font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, lbl.font_size).x * lbl.pixel_size
	var measured_w := maxf(aabb_w, font_w)
	# Fallback conservative lower bound if headless font metrics return 0
	if measured_w < 0.1:
		measured_w = float(label.length()) * 26.0 * lbl.pixel_size

	# Enforce >= 14% horizontal padding on BOTH sides (text <= 72% of panel width)
	var min_panel_w := measured_w / 0.72
	var panel_w := maxf(size_m.x, min_panel_w)
	var panel_h := maxf(size_m.y, 0.92)

	# If panel would be overly wide (> 9.2m), scale pixel_size smoothly down so sign stays well-proportioned & >=14% padded
	if panel_w > 9.2:
		var scale_ratio := (9.2 * 0.72) / maxf(measured_w, 0.1)
		lbl.pixel_size *= scale_ratio
		panel_w = 9.2

	# Outer heavy chamfered dark metallic cabinet housing
	var cabinet := _create_visual_box("Cabinet", Vector3(panel_w + 0.28, panel_h + 0.24, 0.20), Vector3.ZERO, _dark_frame_mat, sign_root)
	cabinet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Inner dark recessed sign backing face plate
	var back_mat := StandardMaterial3D.new()
	back_mat.albedo_color = bg
	back_mat.metallic = 0.42
	back_mat.roughness = 0.36
	var panel := _create_visual_box("SignPanel", Vector3(panel_w, panel_h, 0.04), Vector3(0.0, 0.0, 0.095), back_mat, sign_root)
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Crisp top & bottom glowing accent trim strips + 4 corner titanium bolts
	var trim_mat := _make_emissive_mat(accent.lightened(0.15), accent, 1.15)
	var top_trim := _create_visual_box("SignTopTrim", Vector3(panel_w - 0.16, 0.045, 0.03), Vector3(0.0, panel_h * 0.5 - 0.055, 0.118), trim_mat, sign_root)
	var bot_trim := _create_visual_box("SignBotTrim", Vector3(panel_w - 0.16, 0.045, 0.03), Vector3(0.0, -panel_h * 0.5 + 0.055, 0.118), trim_mat, sign_root)
	top_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bot_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for bx in [-panel_w * 0.5 - 0.05, panel_w * 0.5 + 0.05]:
		for by in [-panel_h * 0.5 - 0.03, panel_h * 0.5 + 0.03]:
			_create_cylinder("SignBolt_%d_%d" % [int(bx * 10), int(by * 10)], 0.038, 0.05, Vector3(bx, by, 0.105), Vector3(90.0, 0.0, 0.0), _titanium_mat, sign_root, 6)

	# Position Label3D cleanly proud of the backing plate
	lbl.position = Vector3(0.0, 0.0, 0.132)

	# Optional overhead steel hanger struts for gantry signs spanning open vistas/chasms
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
	var prop := InteractableProp.new()
	_props_root.add_child(prop)
	prop.setup_prop(kind, pos, opts)
	return prop


func _spawn_spire_personnel(id: String, npc_name: String, role: String, pos: Vector3, opts: Dictionary = {}) -> NPCContact:
	var npc := NPC_CONTACT_SCRIPT.new() as NPCContact
	var cfg := opts.duplicate(true)
	cfg["ambient"] = true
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
	var en := ENEMY_ENFORCER_SCRIPT.new() as EnemyEnforcer
	en.enemy_archetype = archetype
	en.enemy_title = title
	en.position = pos
	_entities_root.add_child(en)
	en.global_position = pos
	if pos.y >= CATWALK_Y - 0.5:
		var is_west := pos.x < 83.0
		var deck_min_x := 57.5 if is_west else 85.5
		var deck_max_x := 80.5 if is_west else 108.5
		en.set_patrol_bounds(deck_min_x, deck_max_x, -1.55, -0.05)
		en.add_to_group("spire_catwalk_enemies")
	return en


func _spawn_drone(pos: Vector3) -> EnemyDrone:
	var dr := ENEMY_DRONE_SCRIPT.new() as EnemyDrone
	dr.enemy_archetype = "spire_sentry_drone"
	dr.enemy_title = "AEGIS SENTRY ORB"
	_entities_root.add_child(dr)
	dr.global_position = pos
	return dr


func _spawn_boss(pos: Vector3, variant_id: String, title: String) -> EnemyBoss:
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
