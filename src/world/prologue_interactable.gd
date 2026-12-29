class_name PrologueInteractable
extends Node3D

## Dedicated Prologue Bio-Lab terminal / junction switch that supports BOTH
## [E] Interact and [Q] Hack simultaneously (via a sibling child proxy node in
## the "hackables" group so Player3D highlights both prompts cleanly without
## ever touching Act 3 quest state).

signal activated(terminal_id: String)

var terminal_id: String = ""
var display_title: String = "OVERRIDE TERMINAL"
var interact_verb: String = "OVERRIDE"
var hack_verb: String = "HACK OVERRIDE"
var ram_cost: int = 0
var floating_callout: String = "OVERRIDE ACCEPTED"
var is_activated: bool = false

var _led_mat: StandardMaterial3D = null
var _light: OmniLight3D = null
var _marker_label: Label3D = null
var _hack_proxy: Node3D = null
var _idle_col: Color = Color("#ffae42")
var _done_col: Color = Color("#4ecdc4")
var _fx_time: float = 0.0


class _HackProxy extends Node3D:
	var owner_terminal: PrologueInteractable = null

	func get_hack_prompt_text() -> String:
		if owner_terminal == null or not is_instance_valid(owner_terminal):
			return ""
		return owner_terminal.get_hack_prompt_text()

	func try_hack(actor: Node3D) -> bool:
		if owner_terminal == null or not is_instance_valid(owner_terminal):
			return false
		return owner_terminal.try_hack(actor)


func setup_terminal(
	p_id: String,
	world_pos: Vector3,
	p_title: String,
	p_interact_verb: String,
	p_hack_verb: String,
	p_callout: String,
	p_idle_col: Color = Color("#ffae42"),
	p_done_col: Color = Color("#4ecdc4"),
	p_ram_cost: int = 0
) -> void:
	terminal_id = p_id
	position = world_pos
	display_title = p_title
	interact_verb = p_interact_verb
	hack_verb = p_hack_verb
	floating_callout = p_callout
	_idle_col = p_idle_col
	_done_col = p_done_col
	ram_cost = p_ram_cost
	is_activated = false

	add_to_group("interactables")
	add_to_group("prologue_terminals")

	_hack_proxy = _HackProxy.new()
	_hack_proxy.name = "HackProxy"
	_hack_proxy.owner_terminal = self
	_hack_proxy.add_to_group("hackables")
	add_child(_hack_proxy)

	_build_visuals()


func _build_visuals() -> void:
	PixelArtFactory.ensure_initialized()

	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color("#283546")
	metal_mat.metallic = 0.86
	metal_mat.roughness = 0.26

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color("#0f1620")
	dark_mat.metallic = 0.78
	dark_mat.roughness = 0.34

	_led_mat = StandardMaterial3D.new()
	_led_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_led_mat.albedo_color = _idle_col
	_led_mat.emission_enabled = true
	_led_mat.emission = _idle_col
	_led_mat.emission_energy_multiplier = 2.0

	# Sleek armored Lazarus Lab override pedestal
	_add_box("BasePlinth", Vector3(1.36, 0.16, 0.72), Vector3(0.0, 0.08, -0.06), dark_mat)
	_add_box("PedestalBody", Vector3(1.16, 1.38, 0.48), Vector3(0.0, 0.84, -0.10), metal_mat)
	var desk := _add_box("ConsoleSlope", Vector3(1.20, 0.12, 0.56), Vector3(0.0, 1.48, 0.06), dark_mat)
	desk.rotation_degrees.x = 20.0
	_add_box("MonitorHood", Vector3(1.12, 0.76, 0.16), Vector3(0.0, 1.92, -0.22), dark_mat)

	for sx in [-0.50, 0.50]:
		var rail := _add_box("SideLED_%d" % int(sx * 100), Vector3(0.06, 1.88, 0.06), Vector3(sx, 1.12, 0.16), _led_mat)
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var screen_strip := _add_box("ScreenStrip", Vector3(0.84, 0.06, 0.04), Vector3(0.0, 1.56, 0.24), _led_mat)
	screen_strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mon_frames := PixelArtFactory.get_prop_frames("monitor_face")
	if mon_frames != null:
		var msp := AnimatedSprite3D.new()
		msp.sprite_frames = mon_frames
		PixelArtFactory.safe_play(msp, "idle")
		msp.pixel_size = 0.026
		msp.shaded = false
		msp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		msp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		msp.position = Vector3(0.0, 1.92, -0.12)
		add_child(msp)

	_marker_label = Label3D.new()
	_marker_label.name = "TerminalBeaconLabel"
	_marker_label.text = "[E / Q] %s" % display_title
	_marker_label.font_size = 24
	_marker_label.pixel_size = 0.0052
	_marker_label.modulate = _idle_col.lightened(0.22)
	_marker_label.outline_size = 5
	_marker_label.outline_modulate = Color(0.02, 0.04, 0.07, 0.96)
	_marker_label.shaded = false
	_marker_label.position = Vector3(0.0, 2.62, 0.08)
	add_child(_marker_label)

	_light = OmniLight3D.new()
	_light.light_color = _idle_col
	_light.light_energy = 2.0
	_light.omni_range = 6.2
	_light.light_volumetric_fog_energy = 0.22
	_light.position = Vector3(0.0, 1.68, 0.65)
	add_child(_light)


func _process(delta: float) -> void:
	_fx_time += delta
	if _marker_label != null and is_instance_valid(_marker_label):
		_marker_label.position.y = 2.62 + sin(_fx_time * 3.0) * 0.06
	if _led_mat != null and not is_activated:
		_led_mat.emission_energy_multiplier = 1.65 + 0.45 * sin(_fx_time * 4.4)


func get_prompt_text() -> String:
	if is_activated:
		return ""
	return "[E] %s — %s" % [interact_verb, display_title]


func get_hack_prompt_text() -> String:
	if is_activated:
		return ""
	if ram_cost > 0:
		return "[Q] %s (%d RAM)" % [hack_verb, ram_cost]
	return "[Q] %s" % hack_verb


func interact(actor: Node3D) -> void:
	_trigger(actor, false)


func try_hack(actor: Node3D) -> bool:
	if is_activated:
		return false
	if actor != null and absf(global_position.y - actor.global_position.y) >= 3.0:
		return false
	if ram_cost > 0 and not GameState.spend_ram(ram_cost):
		return false
	_trigger(actor, true)
	return true


func _trigger(_actor: Node3D, _via_hack: bool) -> void:
	if is_activated:
		return
	is_activated = true

	if _led_mat != null:
		_led_mat.albedo_color = _done_col
		_led_mat.emission = _done_col
		_led_mat.emission_energy_multiplier = 1.05
	if _light != null:
		_light.light_color = _done_col
		_light.light_energy = 1.1
	if _marker_label != null:
		_marker_label.text = "%s // ONLINE" % display_title
		_marker_label.modulate = _done_col

	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", "hack_pulse", -2.0, 0.04)

	var fx := get_node_or_null("/root/CombatFXManager")
	if fx != null and fx.has_method("spawn_impact_sparks"):
		fx.call("spawn_impact_sparks", global_position + Vector3(0.0, 1.55, 0.25), Vector3(0.0, 0.4, 0.5), _done_col, 16, 1.0)

	GameState.spawn_floating_text(global_position + Vector3(0.0, 1.75, 0.0), floating_callout, _done_col)
	activated.emit(terminal_id)


func _add_box(bname: String, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = bname
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi
