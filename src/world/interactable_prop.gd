class_name InteractableProp
extends Node3D

## Unified interactive world prop built from Blender .glb meshes and real pixel-art sprites:
## - PUSH_CRATE (alley_dumpster.glb - slide along X, climbable top lid at Y=1.15)
## - LOOT_CRATE (loot_crate.glb - grants scrap, chips, or power cells)
## - LORE_TERMINAL (Warped City pixel control box + animated monitor screen)
## - HACKABLE_GATE (security_gantry.glb - 3D laser-barrier gate hacked strictly via Q)
## - SEARCHLIGHT (articulated sweeping spotlight hacked strictly via Q)

signal wardrobe_requested
signal metro_requested(station_id: String)
signal portal_requested(target_pos: Vector3, enter_interior: bool)
signal junction_hacked
signal biolab_override_activated
signal lazarus_mainframe_requested
signal eden_altar_pulsed(world_pos: Vector3, newly_blessed: bool)
signal siphon_relay_sabotaged(relay_id: String, world_pos: Vector3)

enum PropKind {
	PUSH_CRATE = 0,
	LOOT_CRATE = 1,
	LORE_TERMINAL = 2,
	HACKABLE_GATE = 3,
	SEARCHLIGHT = 4,
	WARDROBE_LOCKER = 5,
	METRO_TERMINAL = 6,
	VANCE_POWER_CORE = 7,
	DOOR_PORTAL = 8,
	JUNCTION_BOX = 9,
	RELAY_CORE_TERMINAL = 10,
	SURVEILLANCE_RELAY = 11,
	SALVAGE_PART = 12,
	CONVOY_BLACKBOX = 13,
	SPIRE_LIFT = 14,
	BIOLAB_OVERRIDE = 15,
	LAZARUS_MAINFRAME = 16,
	SANCTUARY_PORTAL = 17,
	EDEN_MEMORY_PLINTH = 18,
	EDEN_RESONANCE_ALTAR = 19,
	SIPHON_RELAY = 20
}

@export var prop_kind: PropKind = PropKind.LOOT_CRATE
@export var prop_title: String = "Cargo Crate"
@export var scrap_reward: int = 12
@export var credits_reward: int = 0
@export var chip_reward: int = 0
@export var cell_reward: int = 0
@export var stim_reward: int = 0
@export var lore_id: String = ""
@export var metro_station_id: String = ""
@export var quest_item_id: String = ""
@export var min_push_x: float = 12.0
@export var max_push_x: float = 21.6

var portal_target: Vector3 = Vector3.ZERO
var portal_enter_interior: bool = false
var target_zone_id: String = ""
var is_consumed: bool = false
var hackable: HackableComponent

var _crate_body: CharacterBody3D
var _gate_body: StaticBody3D
var _gate_model: Node3D
var _laser_beams: Array[MeshInstance3D] = []
var _led_mat: StandardMaterial3D
var _laser_mat: StandardMaterial3D
var _gate_light: OmniLight3D
var _spotlight: SpotLight3D
var _searchlight_pivot: Node3D
var _sweep_time: float = 0.0
var _quest_marker: Sprite3D
var _marker_base_y: float = 1.9
var _salvage_visual: Node3D
var _mainframe_holo_pivot: Node3D
var _mainframe_status_label: Label3D
var _push_crate_active: bool = false
var _cached_player: Node3D = null
var _salvage_check_timer: float = 0.0

const SALVAGE_ACTIVE_DIST_X: float = 35.0
const SALVAGE_FAR_POLL_INTERVAL: float = 0.25


func _ready() -> void:
	_update_physics_process_state()


func setup_prop(kind: PropKind, world_pos: Vector3, opts: Dictionary = {}) -> void:
	prop_kind = kind
	position = world_pos
	prop_title = str(opts.get("title", prop_title))
	scrap_reward = int(opts.get("scrap", scrap_reward))
	credits_reward = int(opts.get("credits", credits_reward))
	chip_reward = int(opts.get("chips", chip_reward))
	cell_reward = int(opts.get("cells", cell_reward))
	stim_reward = int(opts.get("stims", stim_reward))
	lore_id = str(opts.get("lore_id", lore_id))
	metro_station_id = str(opts.get("station_id", metro_station_id))
	quest_item_id = str(opts.get("quest_item_id", quest_item_id))
	min_push_x = float(opts.get("min_x", min_push_x))
	max_push_x = float(opts.get("max_x", max_push_x))
	portal_target = opts.get("target_pos", Vector3.ZERO)
	portal_enter_interior = bool(opts.get("enter_interior", false))
	target_zone_id = str(opts.get("target_zone_id", target_zone_id))

	if prop_kind in [PropKind.HACKABLE_GATE, PropKind.SEARCHLIGHT, PropKind.JUNCTION_BOX, PropKind.SURVEILLANCE_RELAY]:
		add_to_group("hackables")
	elif prop_kind in [PropKind.BIOLAB_OVERRIDE, PropKind.SIPHON_RELAY]:
		add_to_group("interactables")
		add_to_group("hackables")
	else:
		add_to_group("interactables")
	if prop_kind == PropKind.SIPHON_RELAY:
		add_to_group("d07_siphon_relays")
	if prop_kind == PropKind.SALVAGE_PART:
		add_to_group("salvage_parts")

	_build_prop_visuals(opts)
	_build_prop_quest_marker()
	if prop_kind == PropKind.PUSH_CRATE:
		_push_crate_active = true
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_signal("quests_changed") and not qm.is_connected("quests_changed", _refresh_prop_quest_state):
		qm.connect("quests_changed", _refresh_prop_quest_state)
	_refresh_prop_quest_state()
	_update_physics_process_state()


func _build_prop_visuals(opts: Dictionary) -> void:
	PixelArtFactory.ensure_initialized()

	_led_mat = StandardMaterial3D.new()
	_led_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	match prop_kind:
		PropKind.PUSH_CRATE:
			_crate_body = CharacterBody3D.new()
			_crate_body.name = "PushCrateBody"
			_crate_body.collision_layer = 16 # PropSolid
			_crate_body.collision_mask = 1   # Terrain
			_crate_body.axis_lock_linear_z = true
			add_child(_crate_body)

			var col := CollisionShape3D.new()
			var box_shape := BoxShape3D.new()
			box_shape.size = Vector3(1.28, 1.15, 1.15)
			col.shape = box_shape
			col.position = Vector3(0.0, 0.575, 0.0)
			_crate_body.add_child(col)

			var dumpster := PixelArtFactory.load_model_instance("alley_dumpster")
			if dumpster != null:
				dumpster.name = "AlleyDumpsterModel"
				_crate_body.add_child(dumpster)

		PropKind.LOOT_CRATE:
			var crate_model := PixelArtFactory.load_model_instance("loot_crate")
			if crate_model != null:
				crate_model.name = "LootCrateModel"
				add_child(crate_model)

			var led_col := Color("#4ecdc4") if cell_reward > 0 else Color("#e8a848")
			_led_mat.albedo_color = led_col
			_led_mat.emission_enabled = true
			_led_mat.emission = led_col
			_led_mat.emission_energy_multiplier = 1.25
			var strip := _box(Vector3(0.42, 0.04, 0.04), Vector3(0.0, 0.42, 0.37), _led_mat, self)
			strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

			if cell_reward > 0:
				var glow := OmniLight3D.new()
				glow.light_color = Color("#4ecdc4")
				glow.light_energy = 1.15
				glow.omni_range = 4.2
				glow.position = Vector3(0.0, 0.85, 0.35)
				add_child(glow)

		PropKind.LORE_TERMINAL:
			# Real Warped City pixel-art control kiosk + CRT bezel & animated monitor screen
			var base_tex := PixelArtFactory.load_warped_texture("ENVIRONMENT/props/control-box-1.png")
			if base_tex != null:
				var base_sp := Sprite3D.new()
				base_sp.texture = base_tex
				base_sp.pixel_size = 0.032
				base_sp.shaded = true
				base_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
				base_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				base_sp.position = Vector3(0.0, 0.48, 0.0)
				add_child(base_sp)

			var bezel := _box(Vector3(0.56, 0.46, 0.24), Vector3(0.0, 1.18, -0.02), PixelArtFactory.get_metal_material(), self)
			bezel.rotation_degrees.x = -10.0

			var mon_frames := PixelArtFactory.get_prop_frames("monitor_face")
			if mon_frames != null:
				var mon_sp := AnimatedSprite3D.new()
				mon_sp.sprite_frames = mon_frames
				PixelArtFactory.safe_play(mon_sp, "idle")
				mon_sp.pixel_size = 0.020
				mon_sp.shaded = false
				mon_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				mon_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				mon_sp.position = Vector3(0.0, 1.19, 0.11)
				mon_sp.rotation_degrees.x = -10.0
				add_child(mon_sp)

			var term_glow := OmniLight3D.new()
			term_glow.light_color = Color("#4ecdc4")
			term_glow.light_energy = 0.85
			term_glow.omni_range = 3.4
			term_glow.position = Vector3(0.0, 1.25, 0.45)
			add_child(term_glow)

		PropKind.HACKABLE_GATE:
			hackable = HackableComponent.new()
			hackable.ram_cost = int(opts.get("ram_cost", 2))
			hackable.action_label = "HACK GATE"
			hackable.one_shot = true
			add_child(hackable)
			hackable.hacked.connect(_on_gate_hacked)

			_gate_model = PixelArtFactory.load_model_instance("security_gantry")
			if _gate_model != null:
				_gate_model.name = "SecurityGantryModel"
				add_child(_gate_model)

			# Collision Barrier Body (disabled cleanly when hacked)
			_gate_body = StaticBody3D.new()
			_gate_body.collision_layer = 1
			_gate_body.collision_mask = 0
			add_child(_gate_body)
			var gcol := CollisionShape3D.new()
			var gshape := BoxShape3D.new()
			gshape.size = Vector3(0.35, 3.0, 3.0)
			gcol.shape = gshape
			gcol.position = Vector3(0.0, 1.5, -0.38)
			_gate_body.add_child(gcol)

			# 4 Horizontal Glowing Red Laser Beams between gantry pillars
			_laser_mat = StandardMaterial3D.new()
			_laser_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_laser_mat.albedo_color = Color("#ff3548")
			_laser_mat.emission_enabled = true
			_laser_mat.emission = Color("#ff283c")
			_laser_mat.emission_energy_multiplier = 1.6
			_laser_beams.clear()
			for ly in [0.55, 1.15, 1.75, 2.35]:
				var beam := MeshInstance3D.new()
				var cyl := CylinderMesh.new()
				cyl.top_radius = 0.026
				cyl.bottom_radius = 0.026
				cyl.height = 2.26
				cyl.radial_segments = 8
				beam.mesh = cyl
				beam.material_override = _laser_mat
				beam.position = Vector3(0.0, ly, -0.36)
				beam.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(beam)
				_laser_beams.append(beam)

			_gate_light = OmniLight3D.new()
			_gate_light.light_color = Color("#ff4256")
			_gate_light.light_energy = 1.1
			_gate_light.omni_range = 4.5
			_gate_light.position = Vector3(-0.4, 1.6, 0.2)
			add_child(_gate_light)

		PropKind.SEARCHLIGHT:
			hackable = HackableComponent.new()
			hackable.ram_cost = int(opts.get("ram_cost", 1))
			hackable.action_label = "DISABLE LIGHT"
			hackable.one_shot = false
			hackable.reset_cooldown = 8.0
			add_child(hackable)
			hackable.hacked.connect(_on_searchlight_hacked)
			hackable.hack_reset.connect(_on_searchlight_reset)

			var box_tex := PixelArtFactory.load_warped_texture("ENVIRONMENT/props/control-box-2.png")
			if box_tex != null:
				var mount_sp := Sprite3D.new()
				mount_sp.texture = box_tex
				mount_sp.pixel_size = 0.024
				mount_sp.shaded = true
				mount_sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
				mount_sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				mount_sp.position = Vector3(0.0, 0.16, -0.15)
				add_child(mount_sp)

			_searchlight_pivot = Node3D.new()
			add_child(_searchlight_pivot)

			var hood_mesh := CylinderMesh.new()
			hood_mesh.top_radius = 0.12
			hood_mesh.bottom_radius = 0.22
			hood_mesh.height = 0.34
			hood_mesh.radial_segments = 12
			var hood := MeshInstance3D.new()
			hood.mesh = hood_mesh
			hood.material_override = PixelArtFactory.get_crate_material()
			hood.position = Vector3(0.0, 0.0, 0.06)
			_searchlight_pivot.add_child(hood)

			_led_mat.albedo_color = Color("#ffcf87")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ffb25a")
			_led_mat.emission_energy_multiplier = 1.4
			var lens_mesh := CylinderMesh.new()
			lens_mesh.top_radius = 0.18
			lens_mesh.bottom_radius = 0.18
			lens_mesh.height = 0.04
			lens_mesh.radial_segments = 12
			var lens := MeshInstance3D.new()
			lens.mesh = lens_mesh
			lens.material_override = _led_mat
			lens.position = Vector3(0.0, -0.17, 0.06)
			_searchlight_pivot.add_child(lens)

			_spotlight = SpotLight3D.new()
			_spotlight.light_color = Color("#ffd596")
			_spotlight.light_energy = 4.2
			_spotlight.light_volumetric_fog_energy = 2.0
			_spotlight.spot_range = 12.0
			_spotlight.spot_angle = 34.0
			_spotlight.rotation_degrees = Vector3(-76.0, 0.0, 0.0)
			_spotlight.shadow_enabled = true
			_searchlight_pivot.add_child(_spotlight)

		PropKind.WARDROBE_LOCKER:
			var metal_mat := PixelArtFactory.get_metal_material()
			var crate_mat := PixelArtFactory.get_crate_material()
			var dark_trim := StandardMaterial3D.new()
			dark_trim.albedo_color = Color("#18202a")
			dark_trim.roughness = 0.55
			dark_trim.metallic = 0.48
			var mirror_glass := StandardMaterial3D.new()
			mirror_glass.albedo_color = Color("#182734")
			mirror_glass.roughness = 0.06
			mirror_glass.metallic = 0.88

			# Grounded double-bay industrial steel locker + recessed vanity mirror
			var base_plinth := _box(Vector3(1.38, 0.10, 0.60), Vector3(0.0, 0.05, 0.0), dark_trim, self)
			base_plinth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			var locker := _box(Vector3(1.32, 2.02, 0.54), Vector3(0.0, 1.11, -0.02), metal_mat, self)
			locker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			var top_cap := _box(Vector3(1.40, 0.09, 0.64), Vector3(0.0, 2.15, 0.02), crate_mat, self)
			top_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

			# Right door panel + vents + handle
			_box(Vector3(0.56, 1.78, 0.04), Vector3(0.32, 1.12, 0.25), dark_trim, self)
			_box(Vector3(0.36, 0.04, 0.05), Vector3(0.32, 1.84, 0.26), crate_mat, self)
			_box(Vector3(0.36, 0.04, 0.05), Vector3(0.32, 1.74, 0.26), crate_mat, self)
			_box(Vector3(0.04, 0.22, 0.06), Vector3(0.11, 1.08, 0.28), crate_mat, self)

			# Left door beveled frame + dark reflective mirror glass (zero blinding white emission)
			_box(Vector3(0.58, 1.44, 0.05), Vector3(-0.31, 1.24, 0.25), dark_trim, self)
			var mirror := _box(Vector3(0.46, 1.28, 0.03), Vector3(-0.31, 1.24, 0.27), mirror_glass, self)
			mirror.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

			# Dim warm tungsten vanity sconce above mirror
			_box(Vector3(0.46, 0.08, 0.22), Vector3(-0.31, 2.04, 0.34), dark_trim, self)
			_led_mat.albedo_color = Color("#ffcf87")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ffb057")
			_led_mat.emission_energy_multiplier = 0.85
			var sconce_bulb := _box(Vector3(0.36, 0.04, 0.08), Vector3(-0.31, 1.99, 0.36), _led_mat, self)
			sconce_bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

			var vlight := OmniLight3D.new()
			vlight.light_color = Color("#ffb86c")
			vlight.light_energy = 0.88
			vlight.omni_range = 3.8
			vlight.light_volumetric_fog_energy = 0.0
			vlight.position = Vector3(-0.15, 1.85, 0.72)
			add_child(vlight)

		PropKind.METRO_TERMINAL:
			var kiosk_tex := PixelArtFactory.load_warped_texture("ENVIRONMENT/props/control-box-3.png")
			if kiosk_tex != null:
				var ksp := Sprite3D.new()
				ksp.texture = kiosk_tex
				ksp.pixel_size = 0.036
				ksp.shaded = true
				ksp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
				ksp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				ksp.position = Vector3(0.0, 0.54, 0.0)
				add_child(ksp)
			var arch := _box(Vector3(1.45, 2.35, 0.28), Vector3(0.0, 1.18, -0.22), PixelArtFactory.get_metal_material(), self)
			arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			var header_hood := _box(Vector3(1.52, 0.14, 0.36), Vector3(0.0, 2.36, -0.18), PixelArtFactory.get_crate_material(), self)
			header_hood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_led_mat.albedo_color = Color("#4ecdc4")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#4ecdc4")
			_led_mat.emission_energy_multiplier = 0.68
			_box(Vector3(1.18, 0.05, 0.04), Vector3(0.0, 2.26, -0.02), _led_mat, self)
			var mon_frames := PixelArtFactory.get_prop_frames("monitor_face")
			if mon_frames != null:
				var mon := AnimatedSprite3D.new()
				mon.sprite_frames = mon_frames
				PixelArtFactory.safe_play(mon, "idle")
				mon.pixel_size = 0.026
				mon.shaded = false
				mon.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				mon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				mon.position = Vector3(0.0, 1.46, 0.04)
				add_child(mon)
			var mlight := OmniLight3D.new()
			mlight.light_color = Color("#6beee3")
			mlight.light_energy = 1.2
			mlight.omni_range = 4.4
			mlight.light_volumetric_fog_energy = 0.0
			mlight.position = Vector3(0.0, 1.5, 0.75)
			add_child(mlight)

		PropKind.VANCE_POWER_CORE:
			var base := PixelArtFactory.load_model_instance("loot_crate")
			if base != null:
				base.scale = Vector3(0.7, 0.7, 0.7)
				add_child(base)
			_led_mat.albedo_color = Color("#74fff3")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#3cf2ff")
			_led_mat.emission_energy_multiplier = 2.0
			var core_cyl := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.16
			cm.bottom_radius = 0.18
			cm.height = 0.62
			core_cyl.mesh = cm
			core_cyl.material_override = _led_mat
			core_cyl.position = Vector3(0.0, 0.68, 0.0)
			add_child(core_cyl)
			var clight := OmniLight3D.new()
			clight.light_color = Color("#4ecdc4")
			clight.light_energy = 1.3
			clight.omni_range = 4.5
			clight.light_volumetric_fog_energy = 0.0
			clight.position = Vector3(0.0, 0.9, 0.4)
			add_child(clight)

		PropKind.DOOR_PORTAL:
			var door_col: Color = opts.get("accent_color", Color("#43f0b8"))
			var dark_mat := StandardMaterial3D.new()
			dark_mat.albedo_color = Color("#04070c")
			dark_mat.roughness = 0.95
			_box(Vector3(1.38, 2.24, 0.14), Vector3(0.0, 1.12, -0.06), dark_mat, self)
			_box(Vector3(0.14, 2.34, 0.24), Vector3(-0.74, 1.17, 0.0), PixelArtFactory.get_metal_material(), self)
			_box(Vector3(0.14, 2.34, 0.24), Vector3(0.74, 1.17, 0.0), PixelArtFactory.get_metal_material(), self)
			_box(Vector3(1.64, 0.18, 0.28), Vector3(0.0, 2.30, 0.0), PixelArtFactory.get_metal_material(), self)

			_led_mat.albedo_color = door_col
			_led_mat.emission_enabled = true
			_led_mat.emission = door_col
			_led_mat.emission_energy_multiplier = 1.05
			var header_bar := _box(Vector3(1.34, 0.10, 0.08), Vector3(0.0, 2.18, 0.12), _led_mat, self)
			header_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

			var dlight := OmniLight3D.new()
			dlight.light_color = door_col.lerp(Color("#ffd9a8"), 0.35)
			dlight.light_energy = 1.25
			dlight.omni_range = 4.2
			dlight.light_volumetric_fog_energy = 0.0
			dlight.position = Vector3(0.0, 1.85, 0.65)
			add_child(dlight)

		PropKind.JUNCTION_BOX:
			hackable = HackableComponent.new()
			hackable.ram_cost = int(opts.get("ram_cost", 1))
			hackable.action_label = str(opts.get("action_label", "HACK RELAY"))
			hackable.one_shot = true
			add_child(hackable)
			hackable.hacked.connect(_on_junction_hacked)

			var jtex := PixelArtFactory.load_warped_texture("ENVIRONMENT/props/control-box-2.png")
			if jtex != null:
				var jsp := Sprite3D.new()
				jsp.texture = jtex
				jsp.pixel_size = 0.034
				jsp.shaded = true
				jsp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
				jsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				jsp.position = Vector3(0.0, 0.56, 0.02)
				add_child(jsp)

			_box(Vector3(0.74, 1.15, 0.30), Vector3(0.0, 0.58, -0.14), PixelArtFactory.get_metal_material(), self)
			_box(Vector3(0.12, 3.2, 0.12), Vector3(-0.18, 2.6, -0.18), PixelArtFactory.get_crate_material(), self)
			_box(Vector3(0.12, 3.2, 0.12), Vector3(0.18, 2.6, -0.18), PixelArtFactory.get_crate_material(), self)

			_led_mat.albedo_color = Color("#ff7048")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ff5030")
			_led_mat.emission_energy_multiplier = 1.5
			var jstrip := _box(Vector3(0.46, 0.10, 0.06), Vector3(0.0, 1.04, 0.04), _led_mat, self)
			jstrip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

			_gate_light = OmniLight3D.new()
			_gate_light.light_color = Color("#ff7048")
			_gate_light.light_energy = 1.05
			_gate_light.omni_range = 3.8
			_gate_light.light_volumetric_fog_energy = 0.0
			_gate_light.position = Vector3(0.0, 1.15, 0.45)
			add_child(_gate_light)

		PropKind.RELAY_CORE_TERMINAL:
			_marker_base_y = 3.05
			var rack_metal := PixelArtFactory.get_metal_material()
			var rack_trim := PixelArtFactory.get_crate_material()
			# Tall armored Syndicate server-rack plinth & chassis (~2.58m tall)
			_box(Vector3(1.38, 0.14, 0.72), Vector3(0.0, 0.07, -0.14), rack_metal, self)
			_box(Vector3(1.24, 2.48, 0.48), Vector3(0.0, 1.32, -0.24), rack_metal, self)
			_box(Vector3(1.36, 0.14, 0.60), Vector3(0.0, 2.58, -0.18), rack_trim, self)
			_box(Vector3(0.08, 0.36, 0.08), Vector3(0.38, 2.80, -0.22), rack_metal, self)
			var base_tex := PixelArtFactory.load_warped_texture("ENVIRONMENT/props/control-box-3.png")
			if base_tex != null:
				var rsp := Sprite3D.new()
				rsp.texture = base_tex
				rsp.pixel_size = 0.036
				rsp.shaded = true
				rsp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
				rsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				rsp.position = Vector3(0.0, 0.54, 0.04)
				add_child(rsp)
			_led_mat.albedo_color = Color("#74fff3")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#3cf2ff")
			_led_mat.emission_energy_multiplier = 2.0
			# Dual vertical cyan server-rack LED rails & framed core containment cylinder
			for sx in [-0.50, 0.50]:
				var rail := _box(Vector3(0.06, 2.18, 0.05), Vector3(sx, 1.34, 0.01), _led_mat, self)
				rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_box(Vector3(0.62, 0.08, 0.34), Vector3(0.0, 0.94, 0.02), rack_trim, self)
			_box(Vector3(0.62, 0.08, 0.34), Vector3(0.0, 1.90, 0.02), rack_trim, self)
			var core_cyl := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.22
			cm.bottom_radius = 0.24
			cm.height = 0.92
			core_cyl.mesh = cm
			core_cyl.material_override = _led_mat
			core_cyl.position = Vector3(0.0, 1.42, 0.06)
			add_child(core_cyl)
			var mon_frames := PixelArtFactory.get_prop_frames("monitor_face")
			if mon_frames != null:
				var rmon := AnimatedSprite3D.new()
				rmon.sprite_frames = mon_frames
				PixelArtFactory.safe_play(rmon, "idle")
				rmon.pixel_size = 0.024
				rmon.shaded = false
				rmon.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				rmon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				rmon.position = Vector3(0.0, 2.22, 0.04)
				add_child(rmon)
			_gate_light = OmniLight3D.new()
			_gate_light.light_color = Color("#4ecdc4")
			_gate_light.light_energy = 2.0
			_gate_light.omni_range = 6.5
			_gate_light.light_volumetric_fog_energy = 0.25
			_gate_light.position = Vector3(0.0, 1.55, 0.65)
			add_child(_gate_light)

		PropKind.SURVEILLANCE_RELAY:
			_marker_base_y = 2.55
			hackable = HackableComponent.new()
			hackable.ram_cost = int(opts.get("ram_cost", 1))
			hackable.action_label = "JAM SURVEILLANCE RELAY"
			hackable.one_shot = true
			add_child(hackable)
			hackable.hacked.connect(_on_surveillance_relay_hacked)

			_box(Vector3(0.68, 1.15, 0.34), Vector3(0.0, 0.58, -0.10), PixelArtFactory.get_metal_material(), self)
			_box(Vector3(0.12, 1.95, 0.12), Vector3(0.0, 1.45, -0.12), PixelArtFactory.get_crate_material(), self)
			_led_mat.albedo_color = Color("#ff475c")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ff3548")
			_led_mat.emission_energy_multiplier = 1.7
			var beacon := _box(Vector3(0.32, 0.20, 0.18), Vector3(0.0, 2.22, -0.05), _led_mat, self)
			beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_gate_light = OmniLight3D.new()
			_gate_light.light_color = Color("#ff475c")
			_gate_light.light_energy = 1.25
			_gate_light.omni_range = 4.2
			_gate_light.light_volumetric_fog_energy = 0.0
			_gate_light.position = Vector3(0.0, 2.2, 0.45)
			add_child(_gate_light)

		PropKind.SALVAGE_PART:
			_marker_base_y = 1.45
			_salvage_visual = Node3D.new()
			add_child(_salvage_visual)
			var hull := _box(Vector3(0.56, 0.32, 0.42), Vector3(0.0, 0.22, 0.0), PixelArtFactory.get_crate_material(), _salvage_visual)
			hull.rotation_degrees.y = 18.0
			_led_mat.albedo_color = Color("#ff9f47")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ff882e")
			_led_mat.emission_energy_multiplier = 1.75
			var band := _box(Vector3(0.34, 0.14, 0.44), Vector3(0.0, 0.28, 0.0), _led_mat, _salvage_visual)
			band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_gate_light = OmniLight3D.new()
			_gate_light.light_color = Color("#ff9f47")
			_gate_light.light_energy = 1.25
			_gate_light.omni_range = 3.8
			_gate_light.light_volumetric_fog_energy = 0.0
			_gate_light.position = Vector3(0.0, 0.55, 0.25)
			add_child(_gate_light)

		PropKind.CONVOY_BLACKBOX:
			_marker_base_y = 2.65
			var rack_metal := PixelArtFactory.get_metal_material()
			var rack_trim := PixelArtFactory.get_crate_material()
			# Armored Syndicate flight-recorder blackbox pedestal salvaged from the crashed convoy
			_box(Vector3(1.18, 0.16, 0.68), Vector3(0.0, 0.08, -0.08), rack_metal, self)
			_box(Vector3(0.96, 1.48, 0.52), Vector3(0.0, 0.88, -0.10), rack_trim, self)
			_box(Vector3(1.06, 0.12, 0.58), Vector3(0.0, 1.66, -0.08), rack_metal, self)
			_box(Vector3(0.08, 0.45, 0.08), Vector3(0.36, 1.94, -0.14), rack_metal, self)
			var bb_tex := PixelArtFactory.load_warped_texture("ENVIRONMENT/props/control-box-1.png")
			if bb_tex != null:
				var bbsp := Sprite3D.new()
				bbsp.texture = bb_tex
				bbsp.pixel_size = 0.034
				bbsp.shaded = true
				bbsp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
				bbsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				bbsp.position = Vector3(0.0, 0.52, 0.19)
				add_child(bbsp)
			_led_mat.albedo_color = Color("#ffae42")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ff9d2e")
			_led_mat.emission_energy_multiplier = 1.85
			for sx in [-0.38, 0.38]:
				var bar := _box(Vector3(0.06, 1.26, 0.05), Vector3(sx, 0.92, 0.18), _led_mat, self)
				bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bb_mon := PixelArtFactory.get_prop_frames("monitor_face")
			if bb_mon != null:
				var msp := AnimatedSprite3D.new()
				msp.sprite_frames = bb_mon
				PixelArtFactory.safe_play(msp, "idle")
				msp.pixel_size = 0.024
				msp.shaded = false
				msp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				msp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				msp.position = Vector3(0.0, 1.28, 0.19)
				add_child(msp)
			_gate_light = OmniLight3D.new()
			_gate_light.light_color = Color("#ffae42")
			_gate_light.light_energy = 1.9
			_gate_light.omni_range = 6.2
			_gate_light.light_volumetric_fog_energy = 0.25
			_gate_light.position = Vector3(0.0, 1.35, 0.65)
			add_child(_gate_light)

		PropKind.SPIRE_LIFT:
			_marker_base_y = 2.95
			var lift_metal := PixelArtFactory.get_metal_material()
			var lift_trim := PixelArtFactory.get_crate_material()
			_box(Vector3(1.55, 0.16, 0.72), Vector3(0.0, 0.08, -0.10), lift_metal, self)
			_box(Vector3(1.32, 2.38, 0.36), Vector3(0.0, 1.25, -0.22), lift_metal, self)
			_box(Vector3(1.48, 0.14, 0.48), Vector3(0.0, 2.48, -0.18), lift_trim, self)
			_led_mat.albedo_color = Color("#ff4256")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ff3548")
			_led_mat.emission_energy_multiplier = 1.65
			var lbar := _box(Vector3(1.08, 0.09, 0.06), Vector3(0.0, 2.28, -0.02), _led_mat, self)
			lbar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var lmon := PixelArtFactory.get_prop_frames("monitor_face")
			if lmon != null:
				var lsp := AnimatedSprite3D.new()
				lsp.sprite_frames = lmon
				PixelArtFactory.safe_play(lsp, "idle")
				lsp.pixel_size = 0.026
				lsp.shaded = false
				lsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				lsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				lsp.position = Vector3(0.0, 1.48, 0.02)
				add_child(lsp)
			_gate_light = OmniLight3D.new()
			_gate_light.light_color = Color("#ff4256")
			_gate_light.light_energy = 1.55
			_gate_light.omni_range = 5.4
			_gate_light.light_volumetric_fog_energy = 0.16
			_gate_light.position = Vector3(0.0, 1.55, 0.70)
			add_child(_gate_light)

		PropKind.BIOLAB_OVERRIDE:
			_marker_base_y = 2.85
			hackable = HackableComponent.new()
			hackable.ram_cost = int(opts.get("ram_cost", 1))
			hackable.action_label = "HACK BIO-LAB OVERRIDE"
			hackable.one_shot = true
			add_child(hackable)
			hackable.hacked.connect(_on_biolab_override_triggered)

			var b_metal := PixelArtFactory.get_metal_material()
			var b_trim := PixelArtFactory.get_crate_material()
			_box(Vector3(1.52, 0.18, 0.80), Vector3(0.0, 0.09, -0.10), b_metal, self)
			_box(Vector3(1.36, 1.55, 0.56), Vector3(0.0, 0.92, -0.12), b_trim, self)
			_box(Vector3(1.18, 0.82, 0.14), Vector3(0.0, 1.88, -0.22), b_metal, self)
			_led_mat.albedo_color = Color("#ffae42")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ff9d2e")
			_led_mat.emission_energy_multiplier = 1.9
			for bx in [-0.52, 0.52]:
				var rail := _box(Vector3(0.06, 1.95, 0.06), Vector3(bx, 1.18, 0.16), _led_mat, self)
				rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bmon := PixelArtFactory.get_prop_frames("monitor_face")
			if bmon != null:
				var bsp := AnimatedSprite3D.new()
				bsp.sprite_frames = bmon
				PixelArtFactory.safe_play(bsp, "idle")
				bsp.pixel_size = 0.028
				bsp.shaded = false
				bsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
				bsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				bsp.position = Vector3(0.0, 1.88, -0.12)
				add_child(bsp)
			_gate_light = OmniLight3D.new()
			_gate_light.light_color = Color("#ffae42")
			_gate_light.light_energy = 2.0
			_gate_light.omni_range = 6.2
			_gate_light.light_volumetric_fog_energy = 0.22
			_gate_light.position = Vector3(0.0, 1.65, 0.72)
			add_child(_gate_light)

		PropKind.LAZARUS_MAINFRAME:
			_marker_base_y = 4.15
			var m_metal := PixelArtFactory.get_metal_material()
			var m_trim := PixelArtFactory.get_crate_material()
			# Heavy stepped pedestal & armored rear spine housing the Holographic Data Core Pillar
			_box(Vector3(2.55, 0.24, 1.35), Vector3(0.0, 0.12, -0.18), m_metal, self)
			_box(Vector3(1.88, 0.34, 0.96), Vector3(0.0, 0.40, -0.25), m_trim, self)
			_box(Vector3(1.85, 3.25, 0.36), Vector3(0.0, 2.02, -0.58), m_trim, self)
			_box(Vector3(2.15, 0.24, 1.02), Vector3(0.0, 3.70, -0.22), m_metal, self)

			# Flanking vertical titanium containment pylons
			for px in [-0.88, 0.88]:
				_box(Vector3(0.22, 3.15, 0.30), Vector3(px, 2.02, -0.15), m_metal, self)

			# Sculpted angled [E] Operator Console Deck in front of the core pillar
			_box(Vector3(1.56, 0.92, 0.56), Vector3(0.0, 0.54, 0.44), m_trim, self)
			var deck_top := _box(Vector3(1.66, 0.12, 0.72), Vector3(0.0, 1.06, 0.50), m_metal, self)
			deck_top.rotation_degrees.x = 18.0
			var holo_desk := _box(Vector3(1.26, 0.04, 0.44), Vector3(0.0, 1.13, 0.52), _led_mat, self)
			holo_desk.rotation_degrees.x = 18.0
			holo_desk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

			_led_mat.albedo_color = Color("#ff3b52")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ff2842")
			_led_mat.emission_energy_multiplier = 1.65

			# Translucent Containment Glass Column surrounding the Holographic Data Core Pillar
			var glass_col := MeshInstance3D.new()
			var gcm := CylinderMesh.new()
			gcm.top_radius = 0.54
			gcm.bottom_radius = 0.54
			gcm.height = 2.68
			gcm.radial_segments = 20
			glass_col.mesh = gcm
			var gmat := StandardMaterial3D.new()
			gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			gmat.albedo_color = Color(0.42, 0.88, 1.0, 0.18)
			gmat.metallic = 0.25
			gmat.roughness = 0.05
			glass_col.material_override = gmat
			glass_col.position = Vector3(0.0, 2.22, -0.14)
			glass_col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(glass_col)

			# Rotating Faceted Holographic Data Core Pillar & Orbiting Data Rings
			_mainframe_holo_pivot = Node3D.new()
			_mainframe_holo_pivot.name = "MainframeHoloCorePivot"
			_mainframe_holo_pivot.position = Vector3(0.0, 2.22, -0.14)
			add_child(_mainframe_holo_pivot)

			var core_col := MeshInstance3D.new()
			var cm2 := CylinderMesh.new()
			cm2.top_radius = 0.18
			cm2.bottom_radius = 0.22
			cm2.height = 2.20
			cm2.radial_segments = 8
			core_col.mesh = cm2
			core_col.material_override = _led_mat
			core_col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_mainframe_holo_pivot.add_child(core_col)

			for ry in [-0.62, 0.0, 0.62]:
				var hring := MeshInstance3D.new()
				var ht := TorusMesh.new()
				ht.inner_radius = 0.34
				ht.outer_radius = 0.40
				ht.rings = 16
				ht.ring_segments = 6
				hring.mesh = ht
				hring.material_override = _led_mat
				hring.position = Vector3(0.0, ry, 0.0)
				hring.rotation_degrees = Vector3(14.0 if ry > 0.0 else -14.0, 0.0, 12.0 * signf(ry))
				hring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_mainframe_holo_pivot.add_child(hring)

			for mx in [-0.74, 0.74]:
				var mrail := _box(Vector3(0.06, 2.85, 0.06), Vector3(mx, 2.05, 0.02), _led_mat, self)
				mrail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

			# Clear Dark-Backed Status Strip on the Mainframe Console (switches LOCKED -> [E] UNLOCKED with crisp contrast!)
			var status_bg := StandardMaterial3D.new()
			status_bg.albedo_color = Color("#061018")
			status_bg.roughness = 0.28
			status_bg.metallic = 0.55
			var status_plate := _box(Vector3(1.62, 0.26, 0.04), Vector3(0.0, 1.38, 0.72), status_bg, self)
			status_plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_mainframe_status_label = Label3D.new()
			_mainframe_status_label.name = "MainframeStatusLabel"
			_mainframe_status_label.text = "LOCKED // ORLOV ACTIVE"
			_mainframe_status_label.font_size = 30
			_mainframe_status_label.pixel_size = 0.0046
			_mainframe_status_label.modulate = Color("#ff5a6e")
			_mainframe_status_label.outline_size = 5
			_mainframe_status_label.outline_modulate = Color(0.02, 0.04, 0.06, 0.98)
			_mainframe_status_label.shaded = false
			_mainframe_status_label.position = Vector3(0.0, 1.38, 0.755)
			add_child(_mainframe_status_label)

			_gate_light = OmniLight3D.new()
			_gate_light.light_color = Color("#ff3b52")
			_gate_light.light_energy = 2.6
			_gate_light.omni_range = 9.0
			_gate_light.light_volumetric_fog_energy = 0.28
			_gate_light.position = Vector3(0.0, 2.10, 0.92)
			add_child(_gate_light)

		PropKind.SANCTUARY_PORTAL:
			# Subtle shimmering floating waypoint crystal in front of the carved stone archway
			_led_mat.albedo_color = Color("#ffe9a3")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ffd56e")
			_led_mat.emission_energy_multiplier = 1.35
			var portal_orb := MeshInstance3D.new()
			var oct := SphereMesh.new()
			oct.radius = 0.14
			oct.height = 0.34
			oct.radial_segments = 6
			oct.rings = 3
			portal_orb.mesh = oct
			portal_orb.material_override = _led_mat
			portal_orb.position = Vector3(0.0, 1.48, 0.0)
			portal_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(portal_orb)
			_salvage_visual = portal_orb

			_gate_light = OmniLight3D.new()
			_gate_light.light_color = Color("#ffe599")
			_gate_light.light_energy = 1.35
			_gate_light.omni_range = 6.2
			_gate_light.light_volumetric_fog_energy = 0.0
			_gate_light.position = Vector3(0.0, 1.85, 0.35)
			add_child(_gate_light)

		PropKind.EDEN_MEMORY_PLINTH:
			_marker_base_y = 2.65
			var stone_mat := ShaderMaterial.new()
			stone_mat.shader = preload("res://shaders/sanctuary_stone.gdshader")
			stone_mat.set_shader_parameter("moss_amount", 0.45)
			stone_mat.set_shader_parameter("rune_intensity", 0.65)

			_box(Vector3(1.18, 0.24, 0.92), Vector3(0.0, 0.12, 0.0), stone_mat, self)
			_box(Vector3(0.76, 1.56, 0.56), Vector3(0.0, 1.00, 0.0), stone_mat, self)
			_box(Vector3(0.92, 0.16, 0.68), Vector3(0.0, 1.82, 0.0), stone_mat, self)

			_led_mat.albedo_color = Color("#5ce8d8")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#46d9c8")
			_led_mat.emission_energy_multiplier = 1.25
			var crystal_holder := Node3D.new()
			crystal_holder.position = Vector3(0.0, 2.22, 0.0)
			add_child(crystal_holder)
			var cm := MeshInstance3D.new()
			var cmesh := PrismMesh.new()
			cmesh.size = Vector3(0.32, 0.54, 0.32)
			cm.mesh = cmesh
			cm.material_override = _led_mat
			cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			crystal_holder.add_child(cm)
			var cm2 := MeshInstance3D.new()
			cm2.mesh = cmesh
			cm2.material_override = _led_mat
			cm2.rotation_degrees = Vector3(180.0, 45.0, 0.0)
			cm2.position = Vector3(0.0, -0.26, 0.0)
			cm2.scale = Vector3(0.85, 0.65, 0.85)
			cm2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			crystal_holder.add_child(cm2)
			_salvage_visual = crystal_holder

			_gate_light = OmniLight3D.new()
			_gate_light.light_color = Color("#6bf5e3")
			_gate_light.light_energy = 1.15
			_gate_light.omni_range = 5.5
			_gate_light.light_volumetric_fog_energy = 0.0
			_gate_light.position = Vector3(0.0, 2.15, 0.48)
			add_child(_gate_light)

		PropKind.EDEN_RESONANCE_ALTAR:
			_marker_base_y = 3.15
			var altar_stone := ShaderMaterial.new()
			altar_stone.shader = preload("res://shaders/sanctuary_stone.gdshader")
			altar_stone.set_shader_parameter("limestone_color", Color("#c7ba9f"))
			altar_stone.set_shader_parameter("weathered_color", Color("#736b58"))
			altar_stone.set_shader_parameter("moss_color", Color("#286132"))
			altar_stone.set_shader_parameter("moss_amount", 0.36)
			altar_stone.set_shader_parameter("rune_intensity", 0.85)

			var step1 := MeshInstance3D.new()
			var s1m := CylinderMesh.new()
			s1m.top_radius = 1.95
			s1m.bottom_radius = 2.15
			s1m.height = 0.22
			s1m.radial_segments = 16
			step1.mesh = s1m
			step1.material_override = altar_stone
			step1.position = Vector3(0.0, 0.11, 0.0)
			add_child(step1)

			var ped := MeshInstance3D.new()
			var ped_m := CylinderMesh.new()
			ped_m.top_radius = 0.68
			ped_m.bottom_radius = 0.86
			ped_m.height = 1.18
			ped_m.radial_segments = 12
			ped.mesh = ped_m
			ped.material_override = altar_stone
			ped.position = Vector3(0.0, 0.80, 0.0)
			add_child(ped)

			_led_mat.albedo_color = Color("#ffe896")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ffd566")
			_led_mat.emission_energy_multiplier = 1.45

			var ring_mesh := TorusMesh.new()
			ring_mesh.inner_radius = 1.48
			ring_mesh.outer_radius = 1.62
			var floor_ring := MeshInstance3D.new()
			floor_ring.mesh = ring_mesh
			floor_ring.material_override = _led_mat
			floor_ring.position = Vector3(0.0, 0.24, 0.0)
			floor_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(floor_ring)

			_mainframe_holo_pivot = Node3D.new()
			_mainframe_holo_pivot.position = Vector3(0.0, 2.05, 0.0)
			add_child(_mainframe_holo_pivot)

			var core_sp := MeshInstance3D.new()
			var spm := SphereMesh.new()
			spm.radius = 0.28
			spm.height = 0.62
			spm.radial_segments = 8
			spm.rings = 4
			core_sp.mesh = spm
			core_sp.material_override = _led_mat
			core_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_mainframe_holo_pivot.add_child(core_sp)

			var orbit_ring := MeshInstance3D.new()
			var orm := TorusMesh.new()
			orm.inner_radius = 0.56
			orm.outer_radius = 0.62
			orbit_ring.mesh = orm
			orbit_ring.material_override = _led_mat
			orbit_ring.rotation_degrees = Vector3(58.0, 0.0, 24.0)
			orbit_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_mainframe_holo_pivot.add_child(orbit_ring)

			_gate_light = OmniLight3D.new()
			_gate_light.light_color = Color("#ffd97d")
			_gate_light.light_energy = 1.05
			_gate_light.omni_range = 7.5
			_gate_light.light_volumetric_fog_energy = 0.0
			_gate_light.position = Vector3(0.0, 2.25, 0.65)
			add_child(_gate_light)

		PropKind.SIPHON_RELAY:
			_marker_base_y = 3.25
			hackable = HackableComponent.new()
			hackable.ram_cost = int(opts.get("ram_cost", 0))
			hackable.action_label = "SABOTAGE %s" % prop_title.to_upper()
			hackable.one_shot = true
			add_child(hackable)
			hackable.hacked.connect(_on_siphon_relay_triggered)

			var s_rust := District07Dressing.make_rust_steel_mat(Color("#2a2422"), Color("#7e361a"), 0.56, 0.0, 0.45, 0.85)
			var s_iron := District07Dressing.make_rust_steel_mat(Color("#1f1d1e"), Color("#5c2814"), 0.35, 0.0, 0.0)
			_box(Vector3(1.85, 0.24, 0.96), Vector3(0.0, 0.12, -0.10), s_iron, self)
			_box(Vector3(1.38, 2.55, 0.68), Vector3(0.0, 1.50, -0.14), s_rust, self)
			_box(Vector3(1.56, 0.22, 0.82), Vector3(0.0, 2.86, -0.14), s_iron, self)
			# Twin industrial siphon feeder conduits rising out of top housing
			for cx_off in [-0.42, 0.42]:
				var cmesh := CylinderMesh.new()
				cmesh.top_radius = 0.10
				cmesh.bottom_radius = 0.12
				cmesh.height = 1.25
				var cmi := MeshInstance3D.new()
				cmi.mesh = cmesh
				cmi.material_override = s_iron
				cmi.position = Vector3(cx_off, 3.45, -0.18)
				add_child(cmi)
			_led_mat.albedo_color = Color("#ff4c5e")
			_led_mat.emission_enabled = true
			_led_mat.emission = Color("#ff2a3e")
			_led_mat.emission_energy_multiplier = 2.35
			# Pulsing crimson high-voltage core column & twin vertical status bars
			var core_bar := _box(Vector3(0.34, 1.72, 0.12), Vector3(0.0, 1.58, 0.22), _led_mat, self)
			core_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for sx_off in [-0.54, 0.54]:
				var rail := _box(Vector3(0.08, 2.10, 0.08), Vector3(sx_off, 1.52, 0.21), _led_mat, self)
				rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var top_b := _box(Vector3(0.46, 0.16, 0.28), Vector3(0.0, 3.04, -0.05), _led_mat, self)
			top_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_gate_light = OmniLight3D.new()
			_gate_light.light_color = Color("#ff3b4f")
			_gate_light.light_energy = 2.45
			_gate_light.omni_range = 8.2
			_gate_light.light_volumetric_fog_energy = 0.24
			_gate_light.position = Vector3(0.0, 1.75, 0.85)
			add_child(_gate_light)


func _build_prop_quest_marker() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if prop_kind not in [
		PropKind.RELAY_CORE_TERMINAL,
		PropKind.SURVEILLANCE_RELAY,
		PropKind.SALVAGE_PART,
		PropKind.METRO_TERMINAL,
		PropKind.DOOR_PORTAL,
		PropKind.CONVOY_BLACKBOX,
		PropKind.SPIRE_LIFT,
		PropKind.BIOLAB_OVERRIDE,
		PropKind.LAZARUS_MAINFRAME,
		PropKind.EDEN_MEMORY_PLINTH,
		PropKind.EDEN_RESONANCE_ALTAR,
		PropKind.SIPHON_RELAY
	]:
		return
	_quest_marker = Sprite3D.new()
	_quest_marker.name = "PropQuestMarker"
	var is_relay := (prop_kind in [PropKind.RELAY_CORE_TERMINAL, PropKind.CONVOY_BLACKBOX, PropKind.BIOLAB_OVERRIDE, PropKind.LAZARUS_MAINFRAME, PropKind.SPIRE_LIFT, PropKind.EDEN_MEMORY_PLINTH, PropKind.EDEN_RESONANCE_ALTAR, PropKind.SIPHON_RELAY])
	_quest_marker.texture = PixelArtFactory.get_ui_icon("quest_objective_gold" if is_relay else "quest_objective")
	_quest_marker.pixel_size = 0.032 if is_relay else 0.026
	_quest_marker.shaded = false
	_quest_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_quest_marker.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_quest_marker.position = Vector3(0.0, _marker_base_y, 0.2)
	_quest_marker.visible = false
	add_child(_quest_marker)


func _refresh_prop_quest_state() -> void:
	var qm := get_node_or_null("/root/QuestManager")
	if prop_kind == PropKind.METRO_TERMINAL and _led_mat != null:
		var m_on := qm != null and bool(qm.call("is_metro_unlocked"))
		_led_mat.albedo_color = Color("#4ecdc4") if m_on else Color("#e04553")
		_led_mat.emission = Color("#4ecdc4") if m_on else Color("#e04553")

	if prop_kind == PropKind.RELAY_CORE_TERMINAL and qm != null:
		if bool(qm.get("has_relay_core")):
			is_consumed = true
			if _led_mat != null:
				_led_mat.albedo_color = Color("#2c3440")
				_led_mat.emission_enabled = false
			if _gate_light != null:
				_gate_light.light_energy = 0.2
		elif not is_consumed:
			if _led_mat != null:
				_led_mat.albedo_color = Color("#74fff3")
				_led_mat.emission_enabled = true
				_led_mat.emission = Color("#3cf2ff")
			if _gate_light != null:
				_gate_light.light_energy = 2.0

	if prop_kind == PropKind.SURVEILLANCE_RELAY and qm != null:
		var disabled_list: Array = qm.get("surveillance_relays_disabled")
		if disabled_list.has(quest_item_id) and hackable != null and not hackable.is_hacked:
			hackable.is_hacked = true
			if _led_mat != null:
				_led_mat.albedo_color = Color("#4ecdc4")
				_led_mat.emission = Color("#4ecdc4")
			if _gate_light != null:
				_gate_light.light_color = Color("#4ecdc4")
				_gate_light.light_energy = 0.55

	if prop_kind == PropKind.SALVAGE_PART and qm != null:
		var collected_list: Array = qm.get("salvage_parts_collected")
		if collected_list.has(quest_item_id):
			is_consumed = true
			visible = false

	if prop_kind == PropKind.CONVOY_BLACKBOX and qm != null:
		if bool(qm.get("has_convoy_blackbox")):
			is_consumed = true
			if _led_mat != null:
				_led_mat.albedo_color = Color("#4ecdc4")
				_led_mat.emission = Color("#4ecdc4")
				_led_mat.emission_energy_multiplier = 0.65
			if _gate_light != null:
				_gate_light.light_color = Color("#4ecdc4")
				_gate_light.light_energy = 0.55

	if prop_kind == PropKind.SPIRE_LIFT and qm != null:
		var is_return_lift := (target_zone_id == "act2_district07")
		var lift_open := is_return_lift or GameState.varken_defeated or bool(qm.get("act2_completed")) or bool(qm.call("is_quest_completed", "act2_03_lazarus_substation")) or bool(qm.get("has_spire_cipher"))
		var lcol := Color("#54f0ff") if is_return_lift else (Color("#43f08c") if lift_open else Color("#ff4256"))
		if _led_mat != null:
			_led_mat.albedo_color = lcol
			_led_mat.emission = lcol
		if _gate_light != null:
			_gate_light.light_color = lcol

	if prop_kind == PropKind.SIPHON_RELAY and qm != null:
		var sabotaged_list: Array = qm.get("d07_siphon_relays_sabotaged") if qm.get("d07_siphon_relays_sabotaged") is Array else []
		var is_off := sabotaged_list.has(quest_item_id) or bool(qm.get("act2_completed")) or GameState.varken_defeated
		if is_off:
			is_consumed = true
			if hackable != null:
				hackable.is_hacked = true
			if _led_mat != null:
				_led_mat.albedo_color = Color("#43f08c")
				_led_mat.emission = Color("#34d97c")
				_led_mat.emission_energy_multiplier = 0.85
			if _gate_light != null:
				_gate_light.light_color = Color("#43f08c")
				_gate_light.light_energy = 0.95

	if prop_kind == PropKind.BIOLAB_OVERRIDE and qm != null:
		if bool(qm.get("spire_biolab_overridden")) or bool(qm.call("is_quest_completed", "act3_01_spire_breach")):
			is_consumed = true
			if hackable != null:
				hackable.is_hacked = true
			if _led_mat != null:
				_led_mat.albedo_color = Color("#4ecdc4")
				_led_mat.emission = Color("#4ecdc4")
				_led_mat.emission_energy_multiplier = 0.95
			if _gate_light != null:
				_gate_light.light_color = Color("#4ecdc4")
				_gate_light.light_energy = 0.95

	if prop_kind == PropKind.LAZARUS_MAINFRAME:
		var vex_dead := GameState.lazarus_prime_defeated or (qm != null and bool(qm.get("lazarus_prime_defeated")))
		var mcol := Color("#4cf2ff") if vex_dead else Color("#ff3b52")
		if _led_mat != null:
			_led_mat.albedo_color = mcol.lightened(0.16)
			_led_mat.emission = mcol
			_led_mat.emission_energy_multiplier = 1.75 if vex_dead else 1.25
		if _gate_light != null:
			_gate_light.light_color = mcol
			_gate_light.light_energy = 3.2 if vex_dead else 2.0
		if _mainframe_status_label != null and is_instance_valid(_mainframe_status_label):
			_mainframe_status_label.text = "[E] PROTOCOL ZERO READY" if vex_dead else "LOCKED // ORLOV ACTIVE"
			_mainframe_status_label.modulate = Color("#6cf8ff") if vex_dead else Color("#ff5a6e")

	if prop_kind == PropKind.EDEN_MEMORY_PLINTH and qm != null:
		var active_plinths: Array = qm.get("eden_plinths_activated")
		if active_plinths.has(quest_item_id):
			is_consumed = true
			if _led_mat != null:
				_led_mat.albedo_color = Color("#ffe999")
				_led_mat.emission = Color("#ffd56b")
				_led_mat.emission_energy_multiplier = 1.75
			if _gate_light != null:
				_gate_light.light_color = Color("#ffe58c")
				_gate_light.light_energy = 1.65

	if prop_kind == PropKind.EDEN_RESONANCE_ALTAR and qm != null:
		var ready_or_done := bool(qm.call("can_attune_eden_altar")) or bool(qm.call("is_quest_completed", "side_eden_01_lost_garden"))
		var acol := Color("#ffe680") if ready_or_done else Color("#7ce8cc")
		if _led_mat != null:
			_led_mat.albedo_color = acol
			_led_mat.emission = acol
			_led_mat.emission_energy_multiplier = 1.65 if ready_or_done else 0.95
		if _gate_light != null:
			_gate_light.light_color = acol
			_gate_light.light_energy = 1.35 if ready_or_done else 0.72

	if _quest_marker == null or qm == null or not qm.has_method("is_prop_quest_target"):
		_update_physics_process_state()
		return
	var extra_id := quest_item_id
	if prop_kind == PropKind.DOOR_PORTAL:
		if portal_target.y <= -28.0:
			extra_id = "tmart"
		elif portal_target.y <= -18.0:
			extra_id = "clinic"
	if prop_kind == PropKind.SPIRE_LIFT and target_zone_id == "act2_district07":
		_quest_marker.visible = false
		_update_physics_process_state()
		return
	_quest_marker.visible = bool(qm.call("is_prop_quest_target", prop_kind, extra_id)) and not is_consumed
	_update_physics_process_state()


func _needs_physics_process() -> bool:
	if _quest_marker != null and _quest_marker.visible:
		return true
	match prop_kind:
		PropKind.PUSH_CRATE:
			return _push_crate_active and _crate_body != null
		PropKind.SEARCHLIGHT:
			return _searchlight_pivot != null and (hackable == null or not hackable.is_hacked)
		PropKind.SALVAGE_PART:
			return not is_consumed
		PropKind.LAZARUS_MAINFRAME, PropKind.EDEN_RESONANCE_ALTAR:
			return _mainframe_holo_pivot != null and is_instance_valid(_mainframe_holo_pivot)
		PropKind.SANCTUARY_PORTAL, PropKind.EDEN_MEMORY_PLINTH:
			return _salvage_visual != null and is_instance_valid(_salvage_visual)
	return false


func _update_physics_process_state() -> void:
	set_physics_process(_needs_physics_process())


func _get_cached_player() -> Node3D:
	if _cached_player == null or not is_instance_valid(_cached_player) or not _cached_player.is_inside_tree():
		var tree := get_tree()
		if tree != null:
			_cached_player = tree.get_first_node_in_group("player") as Node3D
	return _cached_player


func refresh_quest_visuals() -> void:
	_refresh_prop_quest_state()


func _physics_process(delta: float) -> void:
	_sweep_time += delta
	if (prop_kind == PropKind.LAZARUS_MAINFRAME or prop_kind == PropKind.EDEN_RESONANCE_ALTAR) and _mainframe_holo_pivot != null and is_instance_valid(_mainframe_holo_pivot):
		_mainframe_holo_pivot.rotation.y += delta * (0.95 if prop_kind == PropKind.EDEN_RESONANCE_ALTAR else 1.15)
		var base_hy := 2.05 if prop_kind == PropKind.EDEN_RESONANCE_ALTAR else 2.22
		_mainframe_holo_pivot.position.y = base_hy + sin(_sweep_time * 2.2) * 0.06
	if (prop_kind == PropKind.SANCTUARY_PORTAL or prop_kind == PropKind.EDEN_MEMORY_PLINTH) and _salvage_visual != null and is_instance_valid(_salvage_visual):
		_salvage_visual.rotation.y += delta * 1.1
		var base_sy := 1.48 if prop_kind == PropKind.SANCTUARY_PORTAL else 2.22
		_salvage_visual.position.y = base_sy + sin(_sweep_time * 2.4) * 0.07
	if _quest_marker != null and _quest_marker.visible:
		_quest_marker.position.y = _marker_base_y + sin(_sweep_time * 3.8) * 0.09
		if prop_kind == PropKind.RELAY_CORE_TERMINAL:
			var pulse := 1.0 + 0.16 * sin(_sweep_time * 5.2)
			_quest_marker.scale = Vector3(pulse, pulse, 1.0)
			_quest_marker.modulate = Color(1.0 + 0.14 * sin(_sweep_time * 5.2), 0.96, 0.78, 1.0)

	if prop_kind == PropKind.PUSH_CRATE and _crate_body != null:
		if not _crate_body.is_on_floor():
			_crate_body.velocity.y -= 24.0 * delta
		else:
			_crate_body.velocity.y = 0.0
		_crate_body.velocity.x = move_toward(_crate_body.velocity.x, 0.0, 18.0 * delta)
		_crate_body.move_and_slide()
		_crate_body.global_position.x = clampf(_crate_body.global_position.x, min_push_x, max_push_x)
		if _crate_body.is_on_floor() and absf(_crate_body.velocity.x) <= 0.005 and absf(_crate_body.velocity.y) <= 0.005:
			_crate_body.velocity = Vector3.ZERO
			_push_crate_active = false
			_update_physics_process_state()

	elif prop_kind == PropKind.SEARCHLIGHT and _searchlight_pivot != null and (hackable == null or not hackable.is_hacked):
		_searchlight_pivot.rotation_degrees.z = sin(_sweep_time * 1.2) * 26.0

	elif prop_kind == PropKind.SALVAGE_PART and not is_consumed:
		var pl := _get_cached_player()
		var dist_x := absf(pl.global_position.x - global_position.x) if pl != null else 0.0
		if pl != null and dist_x > SALVAGE_ACTIVE_DIST_X:
			_salvage_check_timer += delta
			if _salvage_check_timer < SALVAGE_FAR_POLL_INTERVAL:
				return
			_salvage_check_timer = 0.0
			return
		_salvage_check_timer = 0.0
		if _salvage_visual != null:
			_salvage_visual.rotation.y += delta * 1.6
			_salvage_visual.position.y = sin(_sweep_time * 4.0) * 0.06
		if pl != null and not GameState.is_ui_open():
			if absf(pl.global_position.y - global_position.y) <= 2.2:
				if pl.global_position.distance_to(global_position) <= 1.65:
					_collect_salvage_part()


func push_step(dir_x: float, _delta: float) -> void:
	if prop_kind != PropKind.PUSH_CRATE or _crate_body == null:
		return
	var next_x := _crate_body.global_position.x + dir_x * 0.05
	if next_x < min_push_x or next_x > max_push_x:
		_crate_body.velocity.x = 0.0
		return
	_crate_body.velocity.x = dir_x * 3.6
	_push_crate_active = true
	set_physics_process(true)


func get_interaction_world_pos() -> Vector3:
	if prop_kind == PropKind.PUSH_CRATE and _crate_body != null:
		return _crate_body.global_position
	return global_position


func get_prompt_text() -> String:
	match prop_kind:
		PropKind.PUSH_CRATE:
			return "[E + A/D] PUSH DUMPSTER"
		PropKind.LOOT_CRATE:
			if is_consumed:
				return ""
			return "[E] OPEN %s" % prop_title.to_upper()
		PropKind.LORE_TERMINAL:
			return "[E] READ LOG"
		PropKind.WARDROBE_LOCKER:
			return "[E] WARDROBE / MIRROR"
		PropKind.METRO_TERMINAL:
			var qm := get_node_or_null("/root/QuestManager")
			var is_safehouse := (metro_station_id == "safehouse")
			if qm != null and not bool(qm.call("is_metro_unlocked")):
				if bool(qm.call("has_metro_keycard_item")):
					return "[E] OVERRIDE %s (USE KEYCARD)" % ("SAFEHOUSE TRANSIT" if is_safehouse else "METRO TERMINAL")
				if is_safehouse:
					return "[E] SAFEHOUSE TRANSIT [LOCKED — METRO KEYCARD]"
				return "[E] METRO TRANSIT [LOCKED — METRO KEYCARD]"
			if metro_station_id == "act3_syndicate_spire":
				return "[E] SPIRE TRANSIT ELEVATOR / METRO TERMINAL"
			return "[E] SAFEHOUSE TRANSIT TERMINAL" if is_safehouse else "[E] METRO TRANSIT TERMINAL"
		PropKind.VANCE_POWER_CORE:
			if is_consumed:
				return ""
			return "[E] RECOVER LOST POWER CORE"
		PropKind.RELAY_CORE_TERMINAL:
			if is_consumed:
				return ""
			var qm := get_node_or_null("/root/QuestManager")
			if qm != null and qm.has_method("is_quest_active") and bool(qm.call("is_quest_active", "act1_01_reconnect")):
				return "[E] ENCRYPTED RELAY CORE [MEET KAEL FIRST]"
			return "[E] EXTRACT ENCRYPTED RELAY CORE"
		PropKind.SALVAGE_PART:
			if is_consumed:
				return ""
			return "[E] RECOVER SALVAGE PART"
		PropKind.CONVOY_BLACKBOX:
			if is_consumed:
				return ""
			return "[E] EXTRACT CONVOY BLACKBOX KEYS"
		PropKind.SPIRE_LIFT:
			if target_zone_id == "act2_district07":
				return "[E] BOARD SPIRE LIFT A3 -> RETURN TO DISTRICT 07"
			var qm_lift := get_node_or_null("/root/QuestManager")
			var lift_ok := GameState.varken_defeated or (qm_lift != null and (bool(qm_lift.get("act2_completed")) or bool(qm_lift.call("is_quest_completed", "act2_03_lazarus_substation")) or bool(qm_lift.get("has_spire_cipher"))))
			if lift_ok:
				return "[E] BOARD SPIRE LIFT A3 -> [ACT 3] SYNDICATE SPIRE"
			return "[E] SPIRE LIFT A3 [HIGH-VOLTAGE LOCKOUT — SEVER SIPHONS & DEFEAT VARKEN]"
		PropKind.SIPHON_RELAY:
			if is_consumed:
				return ""
			return "[E / Q] SABOTAGE %s" % prop_title.to_upper()
		PropKind.BIOLAB_OVERRIDE:
			if is_consumed:
				return ""
			var ov_label := prop_title.to_upper() if not prop_title.is_empty() else "NEURAL OVERRIDE CONSOLE"
			return "[E / Q] HACK %s" % ov_label
		PropKind.LAZARUS_MAINFRAME:
			var qm_mf := get_node_or_null("/root/QuestManager")
			var vex_dead := GameState.lazarus_prime_defeated or (qm_mf != null and bool(qm_mf.get("lazarus_prime_defeated")))
			if not vex_dead:
				return "[E] LAZARUS MAINFRAME CORE [LOCKED — DEFEAT DIRECTOR ORLOV]"
			if qm_mf != null and bool(qm_mf.get("act3_completed")):
				return "[E] LAZARUS MAINFRAME CORE [REPLAY PROTOCOL ZERO FINALE]"
			return "[E] ACTIVATE LAZARUS MAINFRAME CORE (PROTOCOL ZERO)"
		PropKind.DOOR_PORTAL:
			return "[E] %s" % prop_title.to_upper()
		PropKind.SANCTUARY_PORTAL:
			return "[E] %s" % prop_title.to_upper()
		PropKind.EDEN_MEMORY_PLINTH:
			if is_consumed:
				return ""
			return "[E] ACTIVATE %s" % prop_title.to_upper()
		PropKind.EDEN_RESONANCE_ALTAR:
			var qm_ed := get_node_or_null("/root/QuestManager")
			if qm_ed != null and bool(qm_ed.call("is_quest_completed", "side_eden_01_lost_garden")):
				return "[E] RESTORE HP & RAM AT RESONANCE ALTAR"
			if qm_ed != null and bool(qm_ed.call("can_attune_eden_altar")):
				return "[E] ATTUNE AT SKY-TREE RESONANCE ALTAR"
			return "[E] RESONANCE ALTAR [RESTORE SPIRIT POND FIRST]"
		PropKind.HACKABLE_GATE, PropKind.SEARCHLIGHT, PropKind.JUNCTION_BOX, PropKind.SURVEILLANCE_RELAY:
			return ""
	return ""


func get_hack_prompt_text() -> String:
	if hackable != null and hackable.can_hack():
		if get_tree() != null:
			var pl := get_tree().get_first_node_in_group("player") as Node3D
			if pl != null and absf(global_position.y - pl.global_position.y) >= 3.0:
				return ""
		return hackable.get_prompt()
	return ""


func interact(actor: Node3D) -> void:
	match prop_kind:
		PropKind.PUSH_CRATE:
			var dir := 1.0
			if actor.has_method("get_facing_dir"):
				dir = float(actor.call("get_facing_dir"))
			push_step(dir, 0.016)

		PropKind.LOOT_CRATE:
			if is_consumed:
				return
			is_consumed = true
			var drop_host := get_parent()
			if drop_host != null:
				if scrap_reward > 0:
					LootPickup.spawn_drop(drop_host, global_position, LootPickup.PickupKind.SCRAP, scrap_reward, "", global_position.y)
				if credits_reward > 0:
					LootPickup.spawn_drop(drop_host, global_position, LootPickup.PickupKind.CREDITS, credits_reward, "", global_position.y)
				if chip_reward > 0:
					LootPickup.spawn_drop(drop_host, global_position, LootPickup.PickupKind.DATA_CHIP, chip_reward, "", global_position.y)
				if cell_reward > 0:
					LootPickup.spawn_drop(drop_host, global_position, LootPickup.PickupKind.POWER_CELL, cell_reward, "", global_position.y)
				if stim_reward > 0:
					LootPickup.spawn_drop(drop_host, global_position, LootPickup.PickupKind.MED_STIM, stim_reward, "", global_position.y)
			else:
				GameState.add_loot(scrap_reward, chip_reward, cell_reward, stim_reward, global_position, credits_reward)
			if _led_mat != null:
				_led_mat.albedo_color = Color("#343c47")
				_led_mat.emission_enabled = false

		PropKind.WARDROBE_LOCKER:
			wardrobe_requested.emit()

		PropKind.METRO_TERMINAL:
			var qm := get_node_or_null("/root/QuestManager")
			if qm != null and not bool(qm.call("is_metro_unlocked")):
				if bool(qm.call("has_metro_keycard_item")):
					qm.call("unlock_metro_with_keycard")
					metro_requested.emit(metro_station_id)
				else:
					var prefix := "SAFEHOUSE TRANSIT LOCKED" if metro_station_id == "safehouse" else "LOCKED"
					GameState.push_notification("%s — REQUIRES METRO OVERRIDE KEYCARD (T-MART MALL BOSS)" % prefix)
			else:
				if qm != null and qm.has_method("try_complete_act2_via_metro"):
					qm.call("try_complete_act2_via_metro")
				metro_requested.emit(metro_station_id)

		PropKind.RELAY_CORE_TERMINAL:
			if is_consumed:
				return
			var qm := get_node_or_null("/root/QuestManager")
			if qm != null and qm.has_method("is_quest_active") and bool(qm.call("is_quest_active", "act1_01_reconnect")):
				GameState.push_notification("ENCRYPTED — Speak with Fixer Kael in Neon Alley (X=+12.5) first!")
				return
			is_consumed = true
			if qm != null and qm.has_method("extract_bunker_relay_core"):
				qm.call("extract_bunker_relay_core", global_position)
			if _led_mat != null:
				_led_mat.albedo_color = Color("#2c3440")
				_led_mat.emission_enabled = false
			if _gate_light != null:
				_gate_light.light_energy = 0.2
			_refresh_prop_quest_state()

		PropKind.SALVAGE_PART:
			_collect_salvage_part()

		PropKind.CONVOY_BLACKBOX:
			if is_consumed:
				return
			is_consumed = true
			var qm := get_node_or_null("/root/QuestManager")
			if qm != null and qm.has_method("extract_convoy_blackbox"):
				qm.call("extract_convoy_blackbox", global_position)
			if _led_mat != null:
				_led_mat.albedo_color = Color("#4ecdc4")
				_led_mat.emission = Color("#4ecdc4")
				_led_mat.emission_energy_multiplier = 0.65
			if _gate_light != null:
				_gate_light.light_color = Color("#4ecdc4")
				_gate_light.light_energy = 0.55
			_refresh_prop_quest_state()

		PropKind.SPIRE_LIFT:
			if target_zone_id == "act2_district07":
				var zm_ret := get_node_or_null("/root/ZoneManager")
				if zm_ret != null and zm_ret.has_method("travel_to_zone"):
					zm_ret.call("travel_to_zone", "act2_district07")
				return
			var qm_l := get_node_or_null("/root/QuestManager")
			var has_cipher := GameState.varken_defeated or (qm_l != null and bool(qm_l.get("has_spire_cipher")))
			var act2_done := qm_l != null and (bool(qm_l.get("act2_completed")) or bool(qm_l.call("is_quest_completed", "act2_03_lazarus_substation")))
			if not act2_done and has_cipher and qm_l != null and qm_l.has_method("complete_act2_lazarus"):
				qm_l.call("complete_act2_lazarus")
				act2_done = true
			if act2_done or GameState.varken_defeated:
				var zm_l := get_node_or_null("/root/ZoneManager")
				if zm_l != null and zm_l.has_method("travel_to_zone"):
					zm_l.call("travel_to_zone", "act3_syndicate_spire")
			else:
				GameState.push_notification("SPIRE LIFT A3 LOCKED — Sabotage both Siphon Relays & defeat Exo-Commander Varken!")

		PropKind.SIPHON_RELAY:
			if is_consumed:
				return
			_on_siphon_relay_triggered(actor)

		PropKind.BIOLAB_OVERRIDE:
			if is_consumed:
				return
			_on_biolab_override_triggered(actor)

		PropKind.LAZARUS_MAINFRAME:
			var qm_m := get_node_or_null("/root/QuestManager")
			var vex_dead := GameState.lazarus_prime_defeated or (qm_m != null and bool(qm_m.get("lazarus_prime_defeated")))
			if not vex_dead:
				GameState.push_notification("LAZARUS MAINFRAME LOCKED — Neutralize DIRECTOR ORLOV // LAZARUS PRIME first!")
				return
			lazarus_mainframe_requested.emit()

		PropKind.VANCE_POWER_CORE:
			if is_consumed:
				return
			is_consumed = true
			GameState.recover_vance_power_core()
			GameState.spawn_floating_text(global_position + Vector3(0, 1.35, 0), "LOST POWER CORE", Color("#74fff3"))
			if _led_mat != null:
				_led_mat.albedo_color = Color("#2c3440")
				_led_mat.emission_enabled = false

		PropKind.LORE_TERMINAL:
			if not lore_id.is_empty():
				var newly_unlocked := GameState.unlock_lore(lore_id)
				if not newly_unlocked:
					var entry: Dictionary = GameState.LORE_DATABASE.get(lore_id, {})
					GameState.push_notification("LOG READ (TAB PDA): %s" % str(entry.get("title", "DATA LOG")))

		PropKind.DOOR_PORTAL:
			portal_requested.emit(portal_target, portal_enter_interior)

		PropKind.SANCTUARY_PORTAL:
			var zm_s := get_node_or_null("/root/ZoneManager")
			var dest_id := target_zone_id if not target_zone_id.is_empty() else "eden_sanctuary"
			if zm_s != null and zm_s.has_method("travel_to_zone"):
				zm_s.call("travel_to_zone", dest_id)

		PropKind.EDEN_MEMORY_PLINTH:
			if is_consumed:
				return
			is_consumed = true
			var qm_p := get_node_or_null("/root/QuestManager")
			if qm_p != null and qm_p.has_method("activate_eden_plinth"):
				qm_p.call("activate_eden_plinth", quest_item_id, global_position)
			var am_p := get_node_or_null("/root/AudioManager")
			if am_p != null and am_p.has_method("play_sfx"):
				am_p.call("play_sfx", "eden_chime", -5.0, 0.03)
			_refresh_prop_quest_state()

		PropKind.EDEN_RESONANCE_ALTAR:
			var qm_a := get_node_or_null("/root/QuestManager")
			var was_done := qm_a != null and bool(qm_a.call("is_quest_completed", "side_eden_01_lost_garden"))
			if qm_a != null and qm_a.has_method("attune_eden_altar"):
				var ok := bool(qm_a.call("attune_eden_altar", global_position))
				if ok:
					var am_a := get_node_or_null("/root/AudioManager")
					if am_a != null and am_a.has_method("play_sfx"):
						am_a.call("play_sfx", "eden_chime", -4.5, 0.02)
					eden_altar_pulsed.emit(global_position, not was_done)
			_refresh_prop_quest_state()


func remote_disable() -> void:
	if hackable != null and not hackable.is_hacked:
		hackable.is_hacked = true
	if prop_kind == PropKind.HACKABLE_GATE:
		_on_gate_hacked(self)
	elif prop_kind == PropKind.SEARCHLIGHT:
		_on_searchlight_hacked(self)


func _collect_salvage_part() -> void:
	if is_consumed:
		return
	is_consumed = true
	visible = false
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("collect_salvage_part"):
		qm.call("collect_salvage_part", quest_item_id, global_position)
	_refresh_prop_quest_state()


func _on_surveillance_relay_hacked(_by: Node3D) -> void:
	if _led_mat != null:
		_led_mat.albedo_color = Color("#4ecdc4")
		_led_mat.emission = Color("#4ecdc4")
	if _gate_light != null:
		_gate_light.light_color = Color("#4ecdc4")
		_gate_light.light_energy = 0.55
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("disable_surveillance_relay"):
		qm.call("disable_surveillance_relay", quest_item_id, global_position)
	_refresh_prop_quest_state()


func _on_junction_hacked(_by: Node3D) -> void:
	if _led_mat != null:
		_led_mat.albedo_color = Color("#4ecdc4")
		_led_mat.emission = Color("#4ecdc4")
	if _gate_light != null:
		_gate_light.light_color = Color("#4ecdc4")
		_gate_light.light_energy = 0.85
	GameState.spawn_floating_text(global_position + Vector3(0, 1.45, 0), "RELAY OVERRIDDEN", Color("#4ecdc4"))
	junction_hacked.emit()


func _on_biolab_override_triggered(_by: Node3D) -> void:
	if is_consumed:
		return
	is_consumed = true
	if hackable != null:
		hackable.is_hacked = true
	if _led_mat != null:
		_led_mat.albedo_color = Color("#4ecdc4")
		_led_mat.emission = Color("#4ecdc4")
		_led_mat.emission_energy_multiplier = 0.95
	if _gate_light != null:
		_gate_light.light_color = Color("#4ecdc4")
		_gate_light.light_energy = 1.0
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("complete_spire_biolab_override"):
		qm.call("complete_spire_biolab_override", global_position)
	var am_bio := get_node_or_null("/root/AudioManager")
	if am_bio != null and am_bio.has_method("play_sfx"):
		am_bio.call("play_sfx", "hack_pulse", -2.0, 0.04)
	GameState.spawn_floating_text(global_position + Vector3(0, 1.65, 0), "BLAST GATE #2 UNLOCKED", Color("#5ce8ff"))
	biolab_override_activated.emit()
	_refresh_prop_quest_state()


func _on_siphon_relay_triggered(_by: Node3D) -> void:
	if is_consumed:
		return
	is_consumed = true
	if hackable != null:
		hackable.is_hacked = true
	if _led_mat != null:
		_led_mat.albedo_color = Color("#43f08c")
		_led_mat.emission = Color("#34d97c")
		_led_mat.emission_energy_multiplier = 0.90
	if _gate_light != null:
		_gate_light.light_color = Color("#43f08c")
		_gate_light.light_energy = 1.05
	# Dramatic electrical arc discharge burst on sabotage
	var fx := get_node_or_null("/root/CombatFXManager")
	if fx != null:
		if fx.has_method("spawn_impact_sparks"):
			fx.call("spawn_impact_sparks", global_position + Vector3(0.0, 1.65, 0.35), Vector3(0.0, 0.45, 0.65), Color("#6cf4ff"), 24, 1.25)
			fx.call("spawn_impact_sparks", global_position + Vector3(0.0, 1.45, 0.35), Vector3(0.25, 0.35, 0.55), Color("#ffaa44"), 18, 1.05)
		if fx.has_method("add_camera_trauma"):
			fx.call("add_camera_trauma", 0.34)
	var am_s := get_node_or_null("/root/AudioManager")
	if am_s != null and am_s.has_method("play_sfx"):
		am_s.call("play_sfx", "hack_pulse", -1.5, 0.05)
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("sabotage_d07_siphon_relay"):
		qm.call("sabotage_d07_siphon_relay", quest_item_id, global_position)
	GameState.spawn_floating_text(global_position + Vector3(0.0, 2.25, 0.0), "%s OFFLINE!" % prop_title.to_upper(), Color("#43f08c"))
	siphon_relay_sabotaged.emit(quest_item_id, global_position)
	_refresh_prop_quest_state()


func try_hack(actor: Node3D) -> bool:
	if hackable == null:
		return false
	if actor != null and absf(global_position.y - actor.global_position.y) >= 3.0:
		return false
	return hackable.try_hack(actor)


func _on_gate_hacked(_by: Node3D) -> void:
	if _gate_body != null:
		_gate_body.collision_layer = 0
	for beam in _laser_beams:
		if is_instance_valid(beam):
			beam.visible = false
	if _gate_model != null:
		_set_gantry_led_color(_gate_model, Color("#4ecdc4"))
	if _gate_light != null:
		_gate_light.light_color = Color("#4ecdc4")
		_gate_light.light_energy = 0.85
	GameState.spawn_floating_text(global_position + Vector3(0, 1.8, 0), "GATE HACKED", Color("#4ecdc4"))
	GameState.push_notification("SECURITY GATE OVERRIDDEN — PATH OPEN")


func _set_gantry_led_color(node: Node, col: Color) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.mesh.surface_get_material(s)
				if mat is StandardMaterial3D and mat.resource_name == "Mat_Gantry_LED":
					var dup := mat.duplicate() as StandardMaterial3D
					dup.albedo_color = col
					dup.emission = col
					mi.set_surface_override_material(s, dup)
	for child in node.get_children():
		_set_gantry_led_color(child, col)


func _on_searchlight_hacked(_by: Node3D) -> void:
	if _spotlight != null:
		_spotlight.visible = false
	if _led_mat != null:
		_led_mat.emission_enabled = false
	_update_physics_process_state()
	GameState.spawn_floating_text(global_position + Vector3(0, -0.5, 0), "LIGHT DISABLED", Color("#4ecdc4"))
	GameState.push_notification("SEARCHLIGHT DISABLED (8s)")


func _on_searchlight_reset() -> void:
	if _spotlight != null:
		_spotlight.visible = true
	if _led_mat != null:
		_led_mat.emission_enabled = true
	_update_physics_process_state()


func _box(sz: Vector3, pos: Vector3, mat: Material, parent: Node) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
