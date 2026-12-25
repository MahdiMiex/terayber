class_name PlayerRig3D
extends Node3D

## Articulated stylized cyberpunk 3D player rig (pelvis, torso/jacket, cyber-deck backpack,
## head + glowing visor, articulated upper/lower arms & legs, and glowing right-hand melee blade).
## Driven by smooth code-based procedural 3D animations and synced to GameState customization presets.

const TOTAL_HEIGHT: float = 1.76

# Joint pivots
var pelvis: Node3D
var torso: Node3D
var neck: Node3D
var head: Node3D
var shoulder_l: Node3D
var elbow_l: Node3D
var hand_l: Node3D
var shoulder_r: Node3D
var elbow_r: Node3D
var hand_r: Node3D
var weapon_pivot: Node3D
var hip_l: Node3D
var knee_l: Node3D
var foot_l: Node3D
var hip_r: Node3D
var knee_r: Node3D
var foot_r: Node3D
var coat_back: Node3D
var coat_l: Node3D
var coat_r: Node3D
var hair_vex_group: Node3D
var hair_arthur_group: Node3D

# 3D Melee blade slash ribbon attached in rig space
var _slash_pivot: Node3D
var _slash_mesh: MeshInstance3D
var _slash_mat: StandardMaterial3D

# Dynamic PBR materials updated by customization & hit-flash
var _mat_jacket_primary: StandardMaterial3D
var _mat_jacket_secondary: StandardMaterial3D
var _mat_undersuit: StandardMaterial3D
var _mat_armor_dark: StandardMaterial3D
var _mat_trim_primary: StandardMaterial3D
var _mat_trim_secondary: StandardMaterial3D
var _mat_hair_primary: StandardMaterial3D
var _mat_hair_secondary: StandardMaterial3D
var _mat_skin: StandardMaterial3D
var _mat_visor: StandardMaterial3D
var _mat_glow: StandardMaterial3D
var _mat_blade_metal: StandardMaterial3D
var _mat_blade_edge: StandardMaterial3D
var _blade_light: OmniLight3D

var _base_glow_color: Color = Color("#4ecdc4")
var _base_glow_bright: Color = Color("#b8f9ff")
var _hit_flash_strength: float = 0.0

# Procedural animation state
var _idle_time: float = 0.0
var _stride_phase: float = 0.0
var _climb_phase: float = 0.0
var _run_blend: float = 0.0
var _turn_bank_deg: float = 0.0
var _squash_scale: Vector3 = Vector3.ONE

# Base joint neutral positions (feet planted cleanly at Y = 0.0)
const PELVIS_BASE_Y: float = 0.90
const TORSO_OFFSET_Y: float = 0.08
const NECK_OFFSET_Y: float = 0.45
const SHOULDER_OFFSET_X: float = 0.245
const SHOULDER_OFFSET_Y: float = 0.375
const UPPER_ARM_LEN: float = 0.27
const FOREARM_LEN: float = 0.25
const HIP_OFFSET_X: float = 0.115
const HIP_OFFSET_Y: float = -0.04
const THIGH_LEN: float = 0.42
const SHIN_LEN: float = 0.44


func _ready() -> void:
	_init_materials()
	_build_rig()
	apply_customization()


func _init_materials() -> void:
	_mat_jacket_primary = _make_pbr_mat(Color("#4a5343"), 0.64, 0.12)
	_mat_jacket_secondary = _make_pbr_mat(Color("#2c3227"), 0.72, 0.10)
	_mat_undersuit = _make_pbr_mat(Color("#1a2029"), 0.52, 0.24)
	_mat_armor_dark = _make_pbr_mat(Color("#222933"), 0.36, 0.62)
	_mat_trim_primary = _make_pbr_mat(Color("#5c4434"), 0.56, 0.32)
	_mat_trim_secondary = _make_pbr_mat(Color("#36261c"), 0.62, 0.26)
	_mat_hair_primary = _make_pbr_mat(Color("#49464d"), 0.58, 0.08)
	_mat_hair_secondary = _make_pbr_mat(Color("#2d2b30"), 0.65, 0.06)
	_mat_skin = _make_pbr_mat(Color("#cfa488"), 0.68, 0.02)

	_mat_visor = StandardMaterial3D.new()
	_mat_visor.albedo_color = Color("#7cf4ff")
	_mat_visor.roughness = 0.12
	_mat_visor.metallic = 0.35
	_mat_visor.emission_enabled = true
	_mat_visor.emission = Color("#4ecdc4")
	_mat_visor.emission_energy_multiplier = 2.6

	_mat_glow = StandardMaterial3D.new()
	_mat_glow.albedo_color = Color("#8ef6ff")
	_mat_glow.roughness = 0.20
	_mat_glow.metallic = 0.15
	_mat_glow.emission_enabled = true
	_mat_glow.emission = Color("#4ecdc4")
	_mat_glow.emission_energy_multiplier = 2.1

	_mat_blade_metal = _make_pbr_mat(Color("#2a3442"), 0.22, 0.88)

	_mat_blade_edge = StandardMaterial3D.new()
	_mat_blade_edge.albedo_color = Color("#c8fbff")
	_mat_blade_edge.roughness = 0.10
	_mat_blade_edge.metallic = 0.20
	_mat_blade_edge.emission_enabled = true
	_mat_blade_edge.emission = Color("#54eeff")
	_mat_blade_edge.emission_energy_multiplier = 2.8


func _make_pbr_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _add_box(
	parent: Node3D,
	node_name: String,
	sz: Vector3,
	pos: Vector3,
	mat: Material,
	rot_deg: Vector3 = Vector3.ZERO,
	cast_shad: bool = true
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shad else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_capsule(
	parent: Node3D,
	node_name: String,
	radius: float,
	height: float,
	pos: Vector3,
	mat: Material,
	rot_deg: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = height
	cm.radial_segments = 12
	cm.rings = 4
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


func _add_cyl(
	parent: Node3D,
	node_name: String,
	top_r: float,
	bot_r: float,
	height: float,
	pos: Vector3,
	mat: Material,
	rot_deg: Vector3 = Vector3.ZERO,
	cast_shad: bool = true
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = 12
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shad else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_rig() -> void:
	# Note: Rig faces -Z in local space (Godot 3D standard forward).
	pelvis = Node3D.new()
	pelvis.name = "Pelvis"
	pelvis.position = Vector3(0.0, PELVIS_BASE_Y, 0.0)
	add_child(pelvis)

	# Pelvis / hips & tactical utility belt
	_add_box(pelvis, "PelvisCore", Vector3(0.30, 0.14, 0.19), Vector3(0.0, 0.0, 0.0), _mat_undersuit)
	_add_box(pelvis, "BeltBand", Vector3(0.33, 0.065, 0.215), Vector3(0.0, 0.055, 0.0), _mat_trim_secondary)
	_add_box(pelvis, "BeltBuckle", Vector3(0.09, 0.072, 0.03), Vector3(0.0, 0.055, -0.112), _mat_armor_dark)
	_add_box(pelvis, "BeltBuckleLED", Vector3(0.045, 0.022, 0.012), Vector3(0.0, 0.055, -0.128), _mat_glow, Vector3.ZERO, false)
	_add_box(pelvis, "HipPouchL", Vector3(0.055, 0.10, 0.11), Vector3(-0.185, 0.02, 0.02), _mat_trim_primary)
	_add_box(pelvis, "HipPouchR", Vector3(0.055, 0.10, 0.11), Vector3(0.185, 0.02, 0.02), _mat_trim_primary)

	# --- TORSO & CYBERPUNK JACKET ---
	torso = Node3D.new()
	torso.name = "Torso"
	torso.position = Vector3(0.0, TORSO_OFFSET_Y, 0.0)
	pelvis.add_child(torso)

	# Tapered athletic chest core + armored sternum plate
	_add_box(torso, "MidriffCore", Vector3(0.28, 0.16, 0.18), Vector3(0.0, 0.08, 0.0), _mat_undersuit)
	_add_box(torso, "UpperChestJacket", Vector3(0.40, 0.30, 0.23), Vector3(0.0, 0.28, 0.0), _mat_jacket_primary)
	_add_box(torso, "JacketLapelL", Vector3(0.095, 0.30, 0.04), Vector3(-0.115, 0.27, -0.112), _mat_jacket_secondary, Vector3(0.0, 0.0, -7.0))
	_add_box(torso, "JacketLapelR", Vector3(0.095, 0.30, 0.04), Vector3(0.115, 0.27, -0.112), _mat_jacket_secondary, Vector3(0.0, 0.0, 7.0))
	_add_box(torso, "ChestArmorPlate", Vector3(0.19, 0.17, 0.045), Vector3(0.0, 0.31, -0.105), _mat_armor_dark)
	_add_box(torso, "ChestGlowCore", Vector3(0.032, 0.095, 0.015), Vector3(0.0, 0.31, -0.130), _mat_glow, Vector3.ZERO, false)

	# Iconic upturned cyberpunk high collar with glowing inner accent line
	_add_box(torso, "CollarBack", Vector3(0.25, 0.115, 0.035), Vector3(0.0, 0.455, 0.102), _mat_jacket_secondary, Vector3(14.0, 0.0, 0.0))
	_add_box(torso, "CollarSideL", Vector3(0.035, 0.105, 0.18), Vector3(-0.125, 0.450, 0.012), _mat_jacket_secondary, Vector3(0.0, 0.0, 12.0))
	_add_box(torso, "CollarSideR", Vector3(0.035, 0.105, 0.18), Vector3(0.125, 0.450, 0.012), _mat_jacket_secondary, Vector3(0.0, 0.0, -12.0))
	_add_box(torso, "CollarGlowBack", Vector3(0.20, 0.018, 0.014), Vector3(0.0, 0.485, 0.088), _mat_glow, Vector3.ZERO, false)
	_add_box(torso, "CollarGlowL", Vector3(0.014, 0.018, 0.14), Vector3(-0.112, 0.478, 0.005), _mat_glow, Vector3.ZERO, false)
	_add_box(torso, "CollarGlowR", Vector3(0.014, 0.018, 0.14), Vector3(0.112, 0.478, 0.005), _mat_glow, Vector3.ZERO, false)

	# Low-profile cyber-deck backpack on back (hero silhouette from third-person camera!)
	_add_box(torso, "CyberPackBody", Vector3(0.24, 0.25, 0.10), Vector3(0.0, 0.28, 0.155), _mat_armor_dark)
	_add_box(torso, "CyberPackTrim", Vector3(0.26, 0.05, 0.115), Vector3(0.0, 0.36, 0.155), _mat_trim_primary)
	_add_box(torso, "CyberPackFinL", Vector3(0.03, 0.20, 0.055), Vector3(-0.095, 0.27, 0.195), _mat_jacket_secondary)
	_add_box(torso, "CyberPackFinR", Vector3(0.03, 0.20, 0.055), Vector3(0.095, 0.27, 0.195), _mat_jacket_secondary)
	_add_box(torso, "CyberPackSpineLED", Vector3(0.022, 0.15, 0.014), Vector3(0.0, 0.27, 0.208), _mat_glow, Vector3.ZERO, false)
	_add_box(torso, "CyberPackStatusDotL", Vector3(0.035, 0.016, 0.014), Vector3(-0.055, 0.33, 0.208), _mat_glow, Vector3.ZERO, false)
	_add_box(torso, "CyberPackStatusDotR", Vector3(0.035, 0.016, 0.014), Vector3(0.055, 0.33, 0.208), _mat_glow, Vector3.ZERO, false)

	# Articulated jacket coat-tails (hang from lower torso & flutter dynamically!)
	coat_back = Node3D.new()
	coat_back.name = "CoatBackPivot"
	coat_back.position = Vector3(0.0, 0.08, 0.105)
	torso.add_child(coat_back)
	_add_box(coat_back, "CoatBackPanel", Vector3(0.32, 0.34, 0.032), Vector3(0.0, -0.17, 0.018), _mat_jacket_primary, Vector3(6.0, 0.0, 0.0))
	_add_box(coat_back, "CoatBackHemStripe", Vector3(0.28, 0.028, 0.036), Vector3(0.0, -0.31, 0.028), _mat_trim_primary, Vector3(6.0, 0.0, 0.0))

	coat_l = Node3D.new()
	coat_l.name = "CoatLeftPivot"
	coat_l.position = Vector3(-0.165, 0.08, 0.01)
	torso.add_child(coat_l)
	_add_box(coat_l, "CoatLeftPanel", Vector3(0.032, 0.30, 0.18), Vector3(-0.015, -0.15, 0.0), _mat_jacket_secondary, Vector3(0.0, 0.0, -8.0))

	coat_r = Node3D.new()
	coat_r.name = "CoatRightPivot"
	coat_r.position = Vector3(0.165, 0.08, 0.01)
	torso.add_child(coat_r)
	_add_box(coat_r, "CoatRightPanel", Vector3(0.032, 0.30, 0.18), Vector3(0.015, -0.15, 0.0), _mat_jacket_secondary, Vector3(0.0, 0.0, 8.0))

	# --- NECK & HEAD + GLOWING CYAN VISOR ---
	neck = Node3D.new()
	neck.name = "Neck"
	neck.position = Vector3(0.0, NECK_OFFSET_Y, 0.0)
	torso.add_child(neck)
	_add_cyl(neck, "NeckMesh", 0.055, 0.062, 0.09, Vector3(0.0, 0.035, 0.0), _mat_undersuit)

	head = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0.0, 0.075, 0.0)
	neck.add_child(head)

	# Sculpted stylized head
	_add_capsule(head, "Cranium", 0.112, 0.245, Vector3(0.0, 0.115, 0.0), _mat_skin)
	# Tactical lower face mask / jawline guard
	_add_box(head, "JawMask", Vector3(0.165, 0.082, 0.145), Vector3(0.0, 0.058, -0.048), _mat_armor_dark, Vector3(8.0, 0.0, 0.0))
	# Wraparound glowing cyan cyber-visor
	_add_box(head, "CyberVisorFront", Vector3(0.205, 0.054, 0.068), Vector3(0.0, 0.132, -0.094), _mat_visor, Vector3(-4.0, 0.0, 0.0), false)
	_add_box(head, "CyberVisorFrame", Vector3(0.222, 0.070, 0.056), Vector3(0.0, 0.132, -0.080), _mat_armor_dark)
	_add_box(head, "CyberVisorSideL", Vector3(0.022, 0.040, 0.125), Vector3(-0.106, 0.132, -0.025), _mat_visor, Vector3.ZERO, false)
	_add_box(head, "CyberVisorSideR", Vector3(0.022, 0.040, 0.125), Vector3(0.106, 0.132, -0.025), _mat_visor, Vector3.ZERO, false)

	# Stylized Hair (VEX swept cyber-runner crest)
	hair_vex_group = Node3D.new()
	hair_vex_group.name = "HairVex"
	head.add_child(hair_vex_group)
	_add_box(hair_vex_group, "HairTop", Vector3(0.225, 0.095, 0.24), Vector3(0.0, 0.215, 0.015), _mat_hair_primary, Vector3(-10.0, 0.0, 0.0))
	_add_box(hair_vex_group, "HairCrest", Vector3(0.135, 0.085, 0.25), Vector3(0.0, 0.258, 0.025), _mat_hair_primary, Vector3(-16.0, 0.0, 0.0))
	_add_box(hair_vex_group, "HairBackSweep", Vector3(0.215, 0.145, 0.095), Vector3(0.0, 0.145, 0.098), _mat_hair_secondary, Vector3(14.0, 0.0, 0.0))
	_add_box(hair_vex_group, "HairFringeL", Vector3(0.045, 0.085, 0.11), Vector3(-0.102, 0.185, -0.055), _mat_hair_secondary, Vector3(18.0, 0.0, 10.0))
	_add_box(hair_vex_group, "HairFringeR", Vector3(0.045, 0.085, 0.11), Vector3(0.102, 0.185, -0.055), _mat_hair_secondary, Vector3(18.0, 0.0, -10.0))

	# Alternate stylized Hair (ARTHUR outlaw drifter swept undercut)
	hair_arthur_group = Node3D.new()
	hair_arthur_group.name = "HairArthur"
	hair_arthur_group.visible = false
	head.add_child(hair_arthur_group)
	_add_box(hair_arthur_group, "ArthurHairCap", Vector3(0.23, 0.085, 0.245), Vector3(0.0, 0.210, 0.012), _mat_hair_primary, Vector3(-6.0, 0.0, 0.0))
	_add_box(hair_arthur_group, "ArthurHairBack", Vector3(0.22, 0.135, 0.10), Vector3(0.0, 0.145, 0.095), _mat_hair_secondary, Vector3(10.0, 0.0, 0.0))
	_add_box(hair_arthur_group, "ArthurBrowGuard", Vector3(0.235, 0.026, 0.075), Vector3(0.0, 0.178, -0.105), _mat_trim_primary, Vector3(8.0, 0.0, 0.0))

	# --- ARTICULATED LEFT ARM ---
	shoulder_l = Node3D.new()
	shoulder_l.name = "ShoulderL"
	shoulder_l.position = Vector3(-SHOULDER_OFFSET_X, SHOULDER_OFFSET_Y, 0.0)
	torso.add_child(shoulder_l)
	_add_box(shoulder_l, "PauldronL", Vector3(0.135, 0.11, 0.155), Vector3(-0.018, 0.012, 0.0), _mat_jacket_secondary, Vector3(0.0, 0.0, 12.0))
	_add_box(shoulder_l, "PauldronTrimL", Vector3(0.140, 0.022, 0.160), Vector3(-0.020, 0.038, 0.0), _mat_trim_primary, Vector3(0.0, 0.0, 12.0))
	_add_cyl(shoulder_l, "UpperArmMeshL", 0.064, 0.055, UPPER_ARM_LEN, Vector3(0.0, -UPPER_ARM_LEN * 0.5, 0.0), _mat_jacket_primary)

	elbow_l = Node3D.new()
	elbow_l.name = "ElbowL"
	elbow_l.position = Vector3(0.0, -UPPER_ARM_LEN, 0.0)
	shoulder_l.add_child(elbow_l)
	_add_cyl(elbow_l, "ForearmMeshL", 0.055, 0.048, FOREARM_LEN, Vector3(0.0, -FOREARM_LEN * 0.5, 0.0), _mat_armor_dark)
	_add_box(elbow_l, "WristGlowL", Vector3(0.095, 0.024, 0.095), Vector3(0.0, -FOREARM_LEN + 0.045, 0.0), _mat_glow, Vector3.ZERO, false)

	hand_l = Node3D.new()
	hand_l.name = "HandL"
	hand_l.position = Vector3(0.0, -FOREARM_LEN, 0.0)
	elbow_l.add_child(hand_l)
	_add_box(hand_l, "GloveL", Vector3(0.072, 0.095, 0.085), Vector3(0.0, -0.042, 0.0), _mat_armor_dark)

	# --- ARTICULATED RIGHT ARM + GLOWING CYBERPUNK MELEE BLADE ---
	shoulder_r = Node3D.new()
	shoulder_r.name = "ShoulderR"
	shoulder_r.position = Vector3(SHOULDER_OFFSET_X, SHOULDER_OFFSET_Y, 0.0)
	torso.add_child(shoulder_r)
	_add_box(shoulder_r, "PauldronR", Vector3(0.135, 0.11, 0.155), Vector3(0.018, 0.012, 0.0), _mat_jacket_secondary, Vector3(0.0, 0.0, -12.0))
	_add_box(shoulder_r, "PauldronTrimR", Vector3(0.140, 0.022, 0.160), Vector3(0.020, 0.038, 0.0), _mat_trim_primary, Vector3(0.0, 0.0, -12.0))
	_add_cyl(shoulder_r, "UpperArmMeshR", 0.064, 0.055, UPPER_ARM_LEN, Vector3(0.0, -UPPER_ARM_LEN * 0.5, 0.0), _mat_jacket_primary)

	elbow_r = Node3D.new()
	elbow_r.name = "ElbowR"
	elbow_r.position = Vector3(0.0, -UPPER_ARM_LEN, 0.0)
	shoulder_r.add_child(elbow_r)
	_add_cyl(elbow_r, "ForearmMeshR", 0.055, 0.048, FOREARM_LEN, Vector3(0.0, -FOREARM_LEN * 0.5, 0.0), _mat_armor_dark)
	_add_box(elbow_r, "WristGlowR", Vector3(0.095, 0.026, 0.095), Vector3(0.0, -FOREARM_LEN + 0.045, 0.0), _mat_glow, Vector3.ZERO, false)

	hand_r = Node3D.new()
	hand_r.name = "HandR"
	hand_r.position = Vector3(0.0, -FOREARM_LEN, 0.0)
	elbow_r.add_child(hand_r)
	_add_box(hand_r, "GloveR", Vector3(0.072, 0.095, 0.085), Vector3(0.0, -0.042, 0.0), _mat_armor_dark)

	# Glowing Cyberpunk Monoblade mounted in right hand (pointing forward along -Z)
	weapon_pivot = Node3D.new()
	weapon_pivot.name = "CyberBladePivot"
	weapon_pivot.position = Vector3(0.0, -0.055, -0.025)
	hand_r.add_child(weapon_pivot)

	_add_cyl(weapon_pivot, "BladeHilt", 0.020, 0.022, 0.22, Vector3(0.0, 0.0, 0.05), _mat_trim_secondary, Vector3(90.0, 0.0, 0.0))
	_add_box(weapon_pivot, "BladePommel", Vector3(0.046, 0.046, 0.036), Vector3(0.0, 0.0, 0.165), _mat_armor_dark)
	_add_box(weapon_pivot, "BladeGuard", Vector3(0.048, 0.125, 0.045), Vector3(0.0, 0.0, -0.068), _mat_armor_dark)
	_add_box(weapon_pivot, "BladeGuardCore", Vector3(0.054, 0.036, 0.028), Vector3(0.0, 0.0, -0.068), _mat_blade_edge, Vector3.ZERO, false)
	# Metallic katana spine + razor glowing plasma edge + tapered tip
	_add_box(weapon_pivot, "BladeSpine", Vector3(0.022, 0.048, 0.88), Vector3(0.0, 0.015, -0.52), _mat_blade_metal)
	_add_box(weapon_pivot, "BladePlasmaEdge", Vector3(0.016, 0.036, 0.92), Vector3(0.0, -0.020, -0.54), _mat_blade_edge, Vector3.ZERO, false)
	_add_box(weapon_pivot, "BladeTip", Vector3(0.016, 0.042, 0.14), Vector3(0.0, -0.002, -1.01), _mat_blade_edge, Vector3(24.0, 0.0, 0.0), false)

	_blade_light = OmniLight3D.new()
	_blade_light.name = "BladeGlowLight"
	_blade_light.position = Vector3(0.0, -0.02, -0.58)
	_blade_light.light_color = Color("#54eeff")
	_blade_light.light_energy = 0.28
	_blade_light.omni_range = 2.0
	_blade_light.light_volumetric_fog_energy = 0.0
	_blade_light.shadow_enabled = false
	weapon_pivot.add_child(_blade_light)

	# --- ARTICULATED LEFT & RIGHT LEGS ---
	hip_l = _build_leg("L", -HIP_OFFSET_X)
	hip_r = _build_leg("R", HIP_OFFSET_X)

	# --- BUILT-IN 3D MELEE SLASH RIBBON ARC ---
	_build_3d_slash_arc_mesh()


func _build_leg(side: String, offset_x: float) -> Node3D:
	var hip := Node3D.new()
	hip.name = "Hip" + side
	hip.position = Vector3(offset_x, HIP_OFFSET_Y, 0.0)
	pelvis.add_child(hip)

	_add_cyl(hip, "ThighMesh" + side, 0.084, 0.068, THIGH_LEN, Vector3(0.0, -THIGH_LEN * 0.5, 0.0), _mat_undersuit)
	_add_box(hip, "ThighStrap" + side, Vector3(0.165, 0.048, 0.165), Vector3(0.0, -0.18, 0.0), _mat_trim_secondary)

	var knee := Node3D.new()
	knee.name = "Knee" + side
	knee.position = Vector3(0.0, -THIGH_LEN, 0.0)
	hip.add_child(knee)

	_add_box(knee, "KneePad" + side, Vector3(0.122, 0.112, 0.078), Vector3(0.0, -0.015, -0.062), _mat_armor_dark)
	_add_cyl(knee, "ShinMesh" + side, 0.066, 0.056, SHIN_LEN - 0.10, Vector3(0.0, -(SHIN_LEN - 0.10) * 0.5 - 0.02, 0.0), _mat_armor_dark)
	_add_box(knee, "ShinAccent" + side, Vector3(0.018, 0.19, 0.020), Vector3(0.058 * signf(offset_x), -0.19, 0.0), _mat_glow, Vector3.ZERO, false)

	var foot := Node3D.new()
	foot.name = "Foot" + side
	foot.position = Vector3(0.0, -SHIN_LEN, 0.0)
	knee.add_child(foot)

	# Cyberpunk boot resting flush at Y = 0.0
	_add_box(foot, "BootSole" + side, Vector3(0.118, 0.048, 0.255), Vector3(0.0, 0.024, -0.042), _mat_armor_dark)
	_add_box(foot, "BootUpper" + side, Vector3(0.112, 0.088, 0.215), Vector3(0.0, 0.082, -0.028), _mat_trim_secondary)
	_add_box(foot, "BootHeelGlow" + side, Vector3(0.086, 0.018, 0.014), Vector3(0.0, 0.046, 0.088), _mat_glow, Vector3.ZERO, false)

	if side == "L":
		knee_l = knee
		foot_l = foot
	else:
		knee_r = knee
		foot_r = foot
	return hip


func _build_3d_slash_arc_mesh() -> void:
	_slash_pivot = Node3D.new()
	_slash_pivot.name = "MeleeSlashArc3D"
	_slash_pivot.position = Vector3(0.0, 1.16, -0.12)
	_slash_pivot.visible = false
	add_child(_slash_pivot)

	# Procedural curved crescent ribbon mesh in XZ plane wrapping around front (-Z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 18
	var inner_r := 0.72
	var outer_r := 1.48
	var start_ang := deg_to_rad(-80.0)
	var end_ang := deg_to_rad(80.0)
	for i in range(segs):
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a0 := lerpf(start_ang, end_ang, t0)
		var a1 := lerpf(start_ang, end_ang, t1)
		var w0 := sin(t0 * PI)
		var w1 := sin(t1 * PI)
		var r_out0 := lerpf(inner_r + 0.06, outer_r, w0)
		var r_out1 := lerpf(inner_r + 0.06, outer_r, w1)
		var p_in0 := Vector3(sin(a0) * inner_r, 0.0, -cos(a0) * inner_r)
		var p_out0 := Vector3(sin(a0) * r_out0, 0.0, -cos(a0) * r_out0)
		var p_in1 := Vector3(sin(a1) * inner_r, 0.0, -cos(a1) * inner_r)
		var p_out1 := Vector3(sin(a1) * r_out1, 0.0, -cos(a1) * r_out1)

		st.set_uv(Vector2(t0, 0.0))
		st.add_vertex(p_in0)
		st.set_uv(Vector2(t0, 1.0))
		st.add_vertex(p_out0)
		st.set_uv(Vector2(t1, 1.0))
		st.add_vertex(p_out1)

		st.set_uv(Vector2(t0, 0.0))
		st.add_vertex(p_in0)
		st.set_uv(Vector2(t1, 1.0))
		st.add_vertex(p_out1)
		st.set_uv(Vector2(t1, 0.0))
		st.add_vertex(p_in1)

	var arc_mesh := st.commit()
	_slash_mesh = MeshInstance3D.new()
	_slash_mesh.name = "SlashRibbonMesh"
	_slash_mesh.mesh = arc_mesh
	_slash_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_slash_mat = StandardMaterial3D.new()
	_slash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_slash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_slash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_slash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_slash_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_slash_mat.albedo_color = Color(0.45, 0.96, 1.0, 0.0)
	_slash_mat.emission_enabled = true
	_slash_mat.emission = Color("#6cf4ff")
	_slash_mat.emission_energy_multiplier = 2.4
	_slash_mesh.material_override = _slash_mat
	_slash_pivot.add_child(_slash_mesh)


func apply_customization() -> void:
	if _mat_jacket_primary == null:
		return
	var arch := GameState.player_archetype
	if hair_vex_group != null:
		hair_vex_group.visible = (arch != "arthur")
	if hair_arthur_group != null:
		hair_arthur_group.visible = (arch == "arthur")

	var jp: Dictionary = GameState.JACKET_PRESETS.get(GameState.jacket_preset, GameState.JACKET_PRESETS["weathered_olive"])
	var hp: Dictionary = GameState.HAIR_PRESETS.get(GameState.hair_preset, GameState.HAIR_PRESETS["ash_slate"])
	var tp: Dictionary = GameState.TRIM_PRESETS.get(GameState.trim_preset, GameState.TRIM_PRESETS["worn_leather"])
	_base_glow_color = GameState.get_active_glow_color(false)
	_base_glow_bright = GameState.get_active_glow_color(true)

	_mat_jacket_primary.albedo_color = jp["primary"]
	_mat_jacket_secondary.albedo_color = jp["secondary"]
	_mat_hair_primary.albedo_color = hp["primary"]
	_mat_hair_secondary.albedo_color = hp["secondary"]
	_mat_trim_primary.albedo_color = tp["primary"]
	_mat_trim_secondary.albedo_color = tp["secondary"]

	# Keep visor & plasma blade crisp glowing cyan by default (or synced subtly with glow preset)
	var visor_col := Color("#4ecdc4").lerp(_base_glow_color, 0.55)
	_mat_visor.albedo_color = visor_col.lerp(Color.WHITE, 0.35)
	_mat_visor.emission = visor_col
	_mat_glow.albedo_color = _base_glow_bright
	_mat_glow.emission = _base_glow_color
	_mat_blade_edge.albedo_color = _base_glow_bright.lerp(Color("#d2fcff"), 0.55)
	_mat_blade_edge.emission = visor_col.lerp(Color("#54eeff"), 0.45)
	if _blade_light != null:
		_blade_light.light_color = _mat_blade_edge.emission
	if _slash_mat != null:
		_slash_mat.emission = _mat_blade_edge.emission


func set_hit_flash(strength: float) -> void:
	_hit_flash_strength = clampf(strength, 0.0, 1.0)
	var mats: Array[StandardMaterial3D] = [
		_mat_jacket_primary,
		_mat_jacket_secondary,
		_mat_armor_dark,
		_mat_undersuit,
	]
	for m in mats:
		if m == null:
			continue
		if _hit_flash_strength > 0.01:
			m.emission_enabled = true
			m.emission = Color("#ff5b6e")
			m.emission_energy_multiplier = _hit_flash_strength * 2.2
		else:
			m.emission_enabled = false
			m.emission_energy_multiplier = 0.0


func trigger_squash_stretch(target_scale: Vector3) -> void:
	_squash_scale = target_scale


func get_right_hand_world_pos() -> Vector3:
	if hand_r != null and is_inside_tree():
		return hand_r.global_position
	return global_position + Vector3(0.0, 1.15, 0.0)


func get_left_hand_world_pos() -> Vector3:
	if hand_l != null and is_inside_tree():
		return hand_l.global_position
	return global_position + Vector3(0.0, 1.32, 0.0)


func spawn_3d_dodge_afterimage(host: Node, ghost_idx: int = 0) -> void:
	if host == null or not is_instance_valid(host) or DisplayServer.get_name() == "headless":
		return
	var ghost_root := Node3D.new()
	ghost_root.name = "DodgeAfterimage3D_%d" % ghost_idx
	ghost_root.add_to_group("dodge_afterimages")
	ghost_root.add_to_group("combat_vfx")
	host.add_child(ghost_root)
	ghost_root.global_transform = global_transform

	var gmat := StandardMaterial3D.new()
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var gcol := _base_glow_color.lerp(Color("#54eeff"), 0.55)
	gmat.albedo_color = Color(gcol.r, gcol.g, gcol.b, 0.36)

	var parts: Array[Dictionary] = [
		{"node": torso, "sz": Vector3(0.38, 0.44, 0.22), "off": Vector3(0.0, 0.24, 0.0)},
		{"node": head, "sz": Vector3(0.20, 0.24, 0.20), "off": Vector3(0.0, 0.12, 0.0)},
		{"node": shoulder_l, "sz": Vector3(0.11, 0.34, 0.11), "off": Vector3(0.0, -0.18, 0.0)},
		{"node": shoulder_r, "sz": Vector3(0.11, 0.34, 0.11), "off": Vector3(0.0, -0.18, 0.0)},
		{"node": hip_l, "sz": Vector3(0.13, 0.50, 0.13), "off": Vector3(0.0, -0.26, 0.0)},
		{"node": hip_r, "sz": Vector3(0.13, 0.50, 0.13), "off": Vector3(0.0, -0.26, 0.0)},
	]
	for p in parts:
		var src := p["node"] as Node3D
		if src == null or not is_instance_valid(src):
			continue
		var mi := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		var sz: Vector3 = p["sz"]
		cm.radius = maxf(sz.x, sz.z) * 0.46
		cm.height = maxf(sz.y, cm.radius * 2.1)
		cm.radial_segments = 8
		cm.rings = 2
		mi.mesh = cm
		mi.material_override = gmat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ghost_root.add_child(mi)
		mi.global_transform = src.global_transform
		mi.translate_object_local(p["off"])

	var tw := ghost_root.create_tween()
	tw.tween_property(gmat, "albedo_color:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.finished.connect(ghost_root.queue_free)


func update_procedural_anim(delta: float, state: Dictionary) -> void:
	if pelvis == null:
		return

	_idle_time += delta
	_squash_scale = _squash_scale.lerp(Vector3.ONE, 1.0 - exp(-14.0 * delta))
	scale = _squash_scale

	var speed: float = float(state.get("horiz_speed", 0.0))
	var vel_y: float = float(state.get("vel_y", 0.0))
	var on_floor: bool = bool(state.get("on_floor", true))
	var is_dodging: bool = bool(state.get("dodging", false))
	var dodge_t: float = float(state.get("dodge_progress", 0.0))
	var is_attacking: bool = bool(state.get("attacking", false))
	var attack_t: float = float(state.get("attack_progress", 0.0))
	var combo_step: int = int(state.get("combo_step", 0))
	var is_parrying: bool = bool(state.get("parrying", false))
	var is_shooting: bool = bool(state.get("shooting", false))
	var is_climbing: bool = bool(state.get("climbing", false))
	var is_swinging: bool = bool(state.get("swinging", false))
	var swing_tilt: float = float(state.get("swing_tilt_deg", 0.0))
	var is_hurt: bool = bool(state.get("hurt", false))
	var hero_land_t: float = float(state.get("hero_land_t", 0.0))
	var turn_rate: float = float(state.get("turn_rate", 0.0))

	# Target joint rotations (degrees) & pelvis offsets
	var pel_pos := Vector3(0.0, PELVIS_BASE_Y, 0.0)
	var pel_rot := Vector3.ZERO
	var tor_rot := Vector3.ZERO
	var head_rot := Vector3.ZERO
	var sh_l_rot := Vector3(4.0, 0.0, 6.0)
	var el_l_rot := Vector3(14.0, 0.0, 0.0)
	var sh_r_rot := Vector3(8.0, 0.0, -10.0)
	var el_r_rot := Vector3(24.0, 0.0, 0.0)
	var weap_rot := Vector3(-16.0, 0.0, 0.0)
	var h_l_rot := Vector3.ZERO
	var k_l_rot := Vector3.ZERO
	var f_l_rot := Vector3.ZERO
	var h_r_rot := Vector3.ZERO
	var k_r_rot := Vector3.ZERO
	var f_r_rot := Vector3.ZERO
	var coat_b_rot := Vector3(5.0, 0.0, 0.0)
	var coat_l_rot := Vector3.ZERO
	var coat_r_rot := Vector3.ZERO

	var speed_ratio := clampf(speed / 6.2, 0.0, 1.3)
	_run_blend = lerpf(_run_blend, clampf(speed_ratio, 0.0, 1.0) if on_floor else 0.0, 1.0 - exp(-12.0 * delta))
	_turn_bank_deg = lerpf(_turn_bank_deg, clampf(turn_rate * 5.2, -14.0, 14.0), 1.0 - exp(-10.0 * delta))

	# 1. BASE LOCOMOTION: IDLE + WALK/RUN BLEND
	var breathe := sin(_idle_time * 2.35)
	var sway := sin(_idle_time * 1.18)
	pel_pos.y += breathe * 0.014 * (1.0 - _run_blend)
	pel_rot.z += sway * 1.6 * (1.0 - _run_blend)
	tor_rot.x += (-2.0 + breathe * 1.4) * (1.0 - _run_blend)
	tor_rot.y += (-12.0 + sway * 2.5) * (1.0 - _run_blend)
	head_rot.y += (12.0 - sway * 2.0) * (1.0 - _run_blend)
	sh_l_rot += Vector3(6.0 + breathe * 1.8, 0.0, 6.0) * (1.0 - _run_blend)
	el_l_rot += Vector3(20.0, 0.0, 0.0) * (1.0 - _run_blend)
	sh_r_rot += Vector3(-10.0 - breathe * 1.5, -6.0, -14.0) * (1.0 - _run_blend)
	el_r_rot += Vector3(28.0, 0.0, 0.0) * (1.0 - _run_blend)
	h_l_rot.x += 4.0 * (1.0 - _run_blend)
	h_r_rot.x += -6.0 * (1.0 - _run_blend)
	coat_b_rot.x += (4.0 + sin(_idle_time * 3.1) * 3.2) * (1.0 - _run_blend)

	if _run_blend > 0.01:
		var cadence := lerpf(6.5, 11.4, clampf(speed_ratio, 0.0, 1.0))
		_stride_phase = fmod(_stride_phase + delta * cadence, TAU)
		var s := sin(_stride_phase)
		var c := cos(_stride_phase)
		var bounce := absf(c)

		# Energetic 3D stride: pelvis bob, forward lean, banking into turns, alternating limbs
		pel_pos.y += (bounce * 0.068 - 0.045) * _run_blend
		pel_rot.y += (-s * 9.0) * _run_blend
		pel_rot.z += (-c * 2.6 + _turn_bank_deg * 0.35) * _run_blend
		tor_rot.x += (-14.5 * clampf(speed_ratio, 0.35, 1.15)) * _run_blend
		tor_rot.y += (s * 14.0) * _run_blend
		tor_rot.z += (_turn_bank_deg * 0.65) * _run_blend
		head_rot.x += (10.0 * _run_blend)
		head_rot.y += (-s * 8.0) * _run_blend

		# Legs (positive X rotation lifts thigh forward toward -Z; negative knee X bends shin backward!)
		var leg_amp := lerpf(28.0, 48.0, clampf(speed_ratio, 0.0, 1.0))
		var l_swing := s
		var r_swing := -s
		h_l_rot.x = lerpf(h_l_rot.x, l_swing * leg_amp, _run_blend)
		h_r_rot.x = lerpf(h_r_rot.x, r_swing * leg_amp, _run_blend)
		var knee_l_bend := -(maxf(0.0, -c) * 56.0 + maxf(0.0, -l_swing) * 28.0 + 8.0)
		var knee_r_bend := -(maxf(0.0, c) * 56.0 + maxf(0.0, -r_swing) * 28.0 + 8.0)
		k_l_rot.x = lerpf(k_l_rot.x, knee_l_bend, _run_blend)
		k_r_rot.x = lerpf(k_r_rot.x, knee_r_bend, _run_blend)
		f_l_rot.x = lerpf(f_l_rot.x, clampf(-h_l_rot.x * 0.35 - k_l_rot.x * 0.25, -26.0, 22.0), _run_blend)
		f_r_rot.x = lerpf(f_r_rot.x, clampf(-h_r_rot.x * 0.35 - k_r_rot.x * 0.25, -26.0, 22.0), _run_blend)

		# Arms swing opposite to legs; keep right blade angled safely back-outward while running!
		var arm_amp := lerpf(24.0, 46.0, clampf(speed_ratio, 0.0, 1.0))
		sh_l_rot = sh_l_rot.lerp(Vector3(r_swing * arm_amp, 0.0, 9.0), _run_blend)
		el_l_rot = el_l_rot.lerp(Vector3(36.0 + maxf(0.0, r_swing) * 38.0, 0.0, 0.0), _run_blend)
		sh_r_rot = sh_r_rot.lerp(Vector3(l_swing * arm_amp * 0.72 - 14.0, -10.0, -18.0), _run_blend)
		el_r_rot = el_r_rot.lerp(Vector3(24.0 + maxf(0.0, l_swing) * 26.0, 0.0, 0.0), _run_blend)
		weap_rot = weap_rot.lerp(Vector3(-42.0, -12.0, -16.0), _run_blend)

		# Coat-tails trail backward with speed
		coat_b_rot.x = lerpf(coat_b_rot.x, 22.0 + speed_ratio * 18.0 + bounce * 8.0, _run_blend)
		coat_l_rot.z = lerpf(0.0, -10.0 - bounce * 4.0, _run_blend)
		coat_r_rot.z = lerpf(0.0, 10.0 + bounce * 4.0, _run_blend)

	# 2. AIRBORNE: JUMP / FALL POSE
	if not on_floor and not is_climbing and not is_swinging:
		var rising := vel_y > 0.4
		if rising:
			pel_pos.y = PELVIS_BASE_Y + 0.03
			tor_rot = Vector3(-10.0, -6.0, _turn_bank_deg * 0.4)
			h_l_rot = Vector3(54.0, 0.0, 4.0)
			k_l_rot = Vector3(-76.0, 0.0, 0.0)
			h_r_rot = Vector3(-22.0, 0.0, -4.0)
			k_r_rot = Vector3(-28.0, 0.0, 0.0)
			sh_l_rot = Vector3(68.0, 0.0, 18.0)
			el_l_rot = Vector3(44.0, 0.0, 0.0)
			sh_r_rot = Vector3(-34.0, 0.0, -24.0)
			el_r_rot = Vector3(30.0, 0.0, 0.0)
			weap_rot = Vector3(-40.0, 0.0, -14.0)
			coat_b_rot = Vector3(28.0, 0.0, 0.0)
		else:
			pel_pos.y = PELVIS_BASE_Y + 0.02
			tor_rot = Vector3(-16.0, 4.0, _turn_bank_deg * 0.4)
			h_l_rot = Vector3(26.0, 0.0, 7.0)
			k_l_rot = Vector3(-42.0, 0.0, 0.0)
			h_r_rot = Vector3(12.0, 0.0, -7.0)
			k_r_rot = Vector3(-30.0, 0.0, 0.0)
			sh_l_rot = Vector3(28.0, 0.0, 42.0)
			el_l_rot = Vector3(26.0, 0.0, 0.0)
			sh_r_rot = Vector3(14.0, 0.0, -44.0)
			el_r_rot = Vector3(24.0, 0.0, 0.0)
			weap_rot = Vector3(-30.0, 0.0, -20.0)
			coat_b_rot = Vector3(52.0 + sin(_idle_time * 16.0) * 6.0, 0.0, 0.0)
			coat_l_rot = Vector3(18.0, 0.0, -22.0)
			coat_r_rot = Vector3(18.0, 0.0, 22.0)

	# 3. SPECIAL LOCOMOTION STATES: CLIMB, GRAPPLE-SWING, HERO LANDING, DASH/DODGE
	if is_climbing:
		_climb_phase += delta * absf(vel_y) * 2.4
		var cs := sin(_climb_phase)
		pel_pos.y = PELVIS_BASE_Y - 0.04
		tor_rot = Vector3(-6.0, cs * 8.0, 0.0)
		sh_l_rot = Vector3(110.0 + cs * 36.0, 0.0, 12.0)
		el_l_rot = Vector3(45.0 - cs * 22.0, 0.0, 0.0)
		sh_r_rot = Vector3(110.0 - cs * 36.0, 0.0, -12.0)
		el_r_rot = Vector3(45.0 + cs * 22.0, 0.0, 0.0)
		h_l_rot = Vector3(38.0 - cs * 28.0, 0.0, 6.0)
		k_l_rot = Vector3(-68.0 + cs * 22.0, 0.0, 0.0)
		h_r_rot = Vector3(38.0 + cs * 28.0, 0.0, -6.0)
		k_r_rot = Vector3(-68.0 - cs * 22.0, 0.0, 0.0)
		weap_rot = Vector3(-70.0, 0.0, 0.0)
	elif is_swinging:
		pel_pos.y = PELVIS_BASE_Y + 0.06
		pel_rot = Vector3(clampf(-swing_tilt * 0.55, -24.0, 24.0), 0.0, 0.0)
		tor_rot = Vector3(-16.0, -14.0, 0.0)
		sh_l_rot = Vector3(154.0, 0.0, 12.0)
		el_l_rot = Vector3(12.0, 0.0, 0.0)
		sh_r_rot = Vector3(-28.0, 0.0, -34.0)
		el_r_rot = Vector3(36.0, 0.0, 0.0)
		h_l_rot = Vector3(62.0, 0.0, 8.0)
		k_l_rot = Vector3(-86.0, 0.0, 0.0)
		h_r_rot = Vector3(22.0, 0.0, -8.0)
		k_r_rot = Vector3(-48.0, 0.0, 0.0)
		coat_b_rot = Vector3(54.0, 0.0, 0.0)
	elif hero_land_t > 0.0:
		var arc := sin(clampf(hero_land_t, 0.0, 1.0) * PI)
		pel_pos.y = PELVIS_BASE_Y - 0.34 * arc
		tor_rot = Vector3(-38.0 * arc, 16.0 * arc, 0.0)
		head_rot = Vector3(26.0 * arc, -14.0 * arc, 0.0)
		h_l_rot = Vector3(72.0 * arc, 0.0, 10.0)
		k_l_rot = Vector3(-104.0 * arc, 0.0, 0.0)
		h_r_rot = Vector3(-20.0 * arc, 0.0, -10.0)
		k_r_rot = Vector3(-78.0 * arc, 0.0, 0.0)
		sh_l_rot = Vector3(58.0 * arc, 0.0, 18.0)
		el_l_rot = Vector3(14.0, 0.0, 0.0)
		sh_r_rot = Vector3(-44.0 * arc, 0.0, -34.0)
		coat_b_rot = Vector3(42.0 * arc, 0.0, 0.0)
	elif is_dodging:
		var arc := sin(clampf(dodge_t, 0.0, 1.0) * PI)
		pel_pos.y = PELVIS_BASE_Y - 0.24 * arc
		pel_rot.x = -22.0 * arc
		tor_rot = Vector3(-34.0 * arc, -18.0 * arc, 0.0)
		head_rot = Vector3(36.0 * arc, 14.0 * arc, 0.0)
		sh_l_rot = Vector3(-56.0 * arc, 0.0, 26.0)
		el_l_rot = Vector3(28.0, 0.0, 0.0)
		sh_r_rot = Vector3(-62.0 * arc, -12.0, -32.0)
		el_r_rot = Vector3(22.0, 0.0, 0.0)
		weap_rot = Vector3(-54.0, 0.0, -24.0)
		h_l_rot = Vector3(52.0 * arc, 0.0, 6.0)
		k_l_rot = Vector3(-74.0 * arc, 0.0, 0.0)
		h_r_rot = Vector3(-46.0 * arc, 0.0, -6.0)
		k_r_rot = Vector3(-34.0 * arc, 0.0, 0.0)
		coat_b_rot = Vector3(68.0 * arc, 0.0, 0.0)

	# 4. COMBAT OVERLAYS (MELEE 3-HIT ARC, PARRY, SHOOT, HURT)
	var blade_flare := 0.0
	if is_attacking:
		var t := clampf(attack_t, 0.0, 1.0)
		# Snappy windup (0..0.18), explosive slash sweep (0.18..0.68), brief follow-through settle (0.68..1.0)
		var sweep := clampf((t - 0.14) / 0.56, 0.0, 1.0)
		var ease_sweep := 1.0 - pow(1.0 - sweep, 2.8)
		blade_flare = sin(clampf(sweep, 0.0, 1.0) * PI)
		match combo_step % 3:
			0:
				# Right-to-left diagonal slash
				tor_rot.x = lerpf(-8.0, -20.0, ease_sweep)
				tor_rot.y = lerpf(-44.0, 56.0, ease_sweep)
				head_rot.y = -tor_rot.y * 0.62
				sh_r_rot = Vector3(lerpf(68.0, 52.0, ease_sweep), lerpf(-58.0, 72.0, ease_sweep), lerpf(-68.0, -18.0, ease_sweep))
				el_r_rot = Vector3(lerpf(34.0, 14.0, ease_sweep), 0.0, 0.0)
				weap_rot = Vector3(lerpf(12.0, -6.0, ease_sweep), lerpf(-20.0, 32.0, ease_sweep), lerpf(-58.0, -78.0, ease_sweep))
				sh_l_rot = Vector3(-24.0, 0.0, 32.0)
				el_l_rot = Vector3(48.0, 0.0, 0.0)
			1:
				# Reverse backhand slash (left-to-right upward)
				tor_rot.x = lerpf(-16.0, -10.0, ease_sweep)
				tor_rot.y = lerpf(48.0, -52.0, ease_sweep)
				head_rot.y = -tor_rot.y * 0.62
				sh_r_rot = Vector3(lerpf(46.0, 86.0, ease_sweep), lerpf(74.0, -56.0, ease_sweep), lerpf(-12.0, -74.0, ease_sweep))
				el_r_rot = Vector3(lerpf(28.0, 12.0, ease_sweep), 0.0, 0.0)
				weap_rot = Vector3(lerpf(-10.0, 18.0, ease_sweep), lerpf(28.0, -28.0, ease_sweep), lerpf(76.0, 52.0, ease_sweep))
				sh_l_rot = Vector3(-16.0, 0.0, 26.0)
				el_l_rot = Vector3(42.0, 0.0, 0.0)
			_:
				# Heavy combo finisher cleave (high windup -> dramatic cross-cleave)
				tor_rot.x = lerpf(10.0, -28.0, ease_sweep)
				tor_rot.y = lerpf(-56.0, 68.0, ease_sweep)
				head_rot.y = -tor_rot.y * 0.58
				sh_r_rot = Vector3(lerpf(126.0, 24.0, ease_sweep), lerpf(-44.0, 68.0, ease_sweep), lerpf(-46.0, -30.0, ease_sweep))
				el_r_rot = Vector3(lerpf(22.0, 10.0, ease_sweep), 0.0, 0.0)
				weap_rot = Vector3(lerpf(28.0, -22.0, ease_sweep), lerpf(-14.0, 24.0, ease_sweep), lerpf(-34.0, -68.0, ease_sweep))
				sh_l_rot = Vector3(lerpf(42.0, -38.0, ease_sweep), 0.0, 34.0)
				el_l_rot = Vector3(36.0, 0.0, 0.0)
		_update_slash_ribbon(true, sweep, combo_step)
	else:
		_update_slash_ribbon(false, 0.0, 0)
		if is_parrying:
			tor_rot = Vector3(-8.0, 26.0, 0.0)
			head_rot = Vector3(4.0, -22.0, 0.0)
			sh_r_rot = Vector3(76.0, 38.0, -18.0)
			el_r_rot = Vector3(68.0, 0.0, 0.0)
			weap_rot = Vector3(32.0, 22.0, 62.0)
			sh_l_rot = Vector3(46.0, -18.0, 14.0)
			el_l_rot = Vector3(54.0, 0.0, 0.0)
			blade_flare = 0.75
		elif is_shooting:
			tor_rot = Vector3(-6.0, -22.0, 0.0)
			head_rot = Vector3(4.0, 20.0, 0.0)
			sh_l_rot = Vector3(88.0, -12.0, 4.0)
			el_l_rot = Vector3(8.0, 0.0, 0.0)
			sh_r_rot = Vector3(-24.0, 0.0, -22.0)
		elif is_hurt:
			tor_rot.x += 22.0
			head_rot.x += 18.0
			sh_l_rot += Vector3(-18.0, 0.0, 24.0)
			sh_r_rot += Vector3(-18.0, 0.0, -24.0)

	# Blade energy intensity response
	if _mat_blade_edge != null:
		var pulse := 0.5 + 0.5 * sin(_idle_time * 5.2)
		_mat_blade_edge.emission_energy_multiplier = 2.6 + pulse * 0.45 + blade_flare * 2.8
	if _blade_light != null:
		_blade_light.light_energy = 0.28 + blade_flare * 1.45

	# Smooth exponential interpolation onto joints (extra snappy during attacks/dodges)
	var joint_rate := 28.0 if (is_attacking or is_dodging or is_parrying) else 16.0
	var b := 1.0 - exp(-joint_rate * delta)

	pelvis.position = pelvis.position.lerp(pel_pos, b)
	pelvis.rotation_degrees = pelvis.rotation_degrees.lerp(pel_rot, b)
	torso.rotation_degrees = torso.rotation_degrees.lerp(tor_rot, b)
	head.rotation_degrees = head.rotation_degrees.lerp(head_rot, b)
	shoulder_l.rotation_degrees = shoulder_l.rotation_degrees.lerp(sh_l_rot, b)
	elbow_l.rotation_degrees = elbow_l.rotation_degrees.lerp(el_l_rot, b)
	shoulder_r.rotation_degrees = shoulder_r.rotation_degrees.lerp(sh_r_rot, b)
	elbow_r.rotation_degrees = elbow_r.rotation_degrees.lerp(el_r_rot, b)
	weapon_pivot.rotation_degrees = weapon_pivot.rotation_degrees.lerp(weap_rot, b)
	hip_l.rotation_degrees = hip_l.rotation_degrees.lerp(h_l_rot, b)
	knee_l.rotation_degrees = knee_l.rotation_degrees.lerp(k_l_rot, b)
	foot_l.rotation_degrees = foot_l.rotation_degrees.lerp(f_l_rot, b)
	hip_r.rotation_degrees = hip_r.rotation_degrees.lerp(h_r_rot, b)
	knee_r.rotation_degrees = knee_r.rotation_degrees.lerp(k_r_rot, b)
	foot_r.rotation_degrees = foot_r.rotation_degrees.lerp(f_r_rot, b)
	coat_back.rotation_degrees = coat_back.rotation_degrees.lerp(coat_b_rot, 1.0 - exp(-12.0 * delta))
	coat_l.rotation_degrees = coat_l.rotation_degrees.lerp(coat_l_rot, 1.0 - exp(-12.0 * delta))
	coat_r.rotation_degrees = coat_r.rotation_degrees.lerp(coat_r_rot, 1.0 - exp(-12.0 * delta))


func _update_slash_ribbon(active: bool, sweep_t: float, combo_step: int) -> void:
	if _slash_pivot == null or _slash_mat == null:
		return
	if not active or sweep_t <= 0.02 or sweep_t >= 0.98:
		_slash_pivot.visible = false
		return
	_slash_pivot.visible = true
	var alpha := sin(sweep_t * PI)
	var col := _mat_blade_edge.emission
	_slash_mat.albedo_color = Color(col.r, col.g, col.b, alpha * (0.85 if combo_step == 2 else 0.72))
	_slash_mat.emission_energy_multiplier = 2.6 if combo_step == 2 else 2.0
	var sc := lerpf(0.86, 1.18 if combo_step == 2 else 1.06, sweep_t)
	_slash_pivot.scale = Vector3(sc, 1.0, sc)
	match combo_step % 3:
		0:
			_slash_pivot.rotation_degrees = Vector3(6.0, lerpf(-34.0, 32.0, sweep_t), -14.0)
		1:
			_slash_pivot.rotation_degrees = Vector3(-4.0, lerpf(32.0, -34.0, sweep_t), 18.0)
		_:
			_slash_pivot.rotation_degrees = Vector3(12.0, lerpf(-42.0, 44.0, sweep_t), -28.0)
