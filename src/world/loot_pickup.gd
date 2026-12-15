class_name LootPickup
extends Node3D

## Magnetic collectible world pickup for Scrap, Data Chips, Power Cells, Credits,
## Med-Stims, Vance's Salvage Parts, and T-Mart's Metro Override Keycard.

enum PickupKind {
	SCRAP,
	DATA_CHIP,
	POWER_CELL,
	CREDITS,
	MED_STIM,
	SALVAGE_PART,
	METRO_KEYCARD,
	SPIRE_CIPHER
}

const MAGNET_RADIUS: float = 4.4
const KEYCARD_MAGNET_RADIUS: float = 16.0
const COLLECT_RADIUS: float = 0.85
const GRAVITY: float = 18.0

var pickup_kind: int = PickupKind.SCRAP
var amount: int = 1
var quest_item_id: String = ""

var _vel: Vector3 = Vector3.ZERO
var _floor_y: float = 0.0
var _age: float = 0.0
var _collected: bool = false
var _visual_node: Node3D
var _light: OmniLight3D
var _player_ref: Node3D

static var _chime_stream: AudioStreamWAV = null


static func spawn_drop(parent: Node, world_pos: Vector3, kind: int, amt: int = 1, item_id: String = "", floor_y: float = NAN) -> LootPickup:
	if parent == null or amt <= 0:
		return null
	var p := LootPickup.new()
	p.pickup_kind = kind
	p.amount = amt
	p.quest_item_id = item_id
	var base_floor := world_pos.y if is_nan(floor_y) else floor_y
	p._floor_y = base_floor
	parent.add_child(p)
	p.global_position = world_pos + Vector3(0.0, 0.55, 0.0)
	p._vel = Vector3(randf_range(-1.8, 1.8), randf_range(2.8, 4.4), randf_range(-0.4, 0.4))
	return p


func _ready() -> void:
	add_to_group("loot_pickups")
	if pickup_kind == PickupKind.SALVAGE_PART:
		add_to_group("interactables")
	_build_visuals()


func _build_visuals() -> void:
	if DisplayServer.get_name() == "headless":
		return

	var col := _get_color()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.65 if pickup_kind in [PickupKind.POWER_CELL, PickupKind.METRO_KEYCARD, PickupKind.SPIRE_CIPHER] else 1.25
	mat.roughness = 0.25
	mat.metallic = 0.35

	var mi := MeshInstance3D.new()
	match pickup_kind:
		PickupKind.POWER_CELL:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.10
			cyl.bottom_radius = 0.11
			cyl.height = 0.34
			mi.mesh = cyl
		PickupKind.DATA_CHIP, PickupKind.METRO_KEYCARD, PickupKind.SPIRE_CIPHER:
			var card := BoxMesh.new()
			card.size = Vector3(0.30, 0.22, 0.06) if pickup_kind in [PickupKind.METRO_KEYCARD, PickupKind.SPIRE_CIPHER] else Vector3(0.20, 0.20, 0.06)
			mi.mesh = card
		PickupKind.CREDITS:
			var coin := CylinderMesh.new()
			coin.top_radius = 0.13
			coin.bottom_radius = 0.13
			coin.height = 0.05
			mi.mesh = coin
			mi.rotation_degrees.x = 90.0
		_:
			var box := BoxMesh.new()
			box.size = Vector3(0.22, 0.22, 0.22)
			mi.mesh = box
			mi.rotation_degrees = Vector3(25.0, 35.0, 20.0)

	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_node = mi
	add_child(_visual_node)

	_light = OmniLight3D.new()
	_light.light_color = col
	_light.light_energy = 1.15 if pickup_kind in [PickupKind.METRO_KEYCARD, PickupKind.SPIRE_CIPHER, PickupKind.POWER_CELL, PickupKind.SALVAGE_PART] else 0.65
	_light.omni_range = 2.6
	_light.light_volumetric_fog_energy = 0.0
	_light.shadow_enabled = false
	add_child(_light)


func _get_color() -> Color:
	match pickup_kind:
		PickupKind.SCRAP:
			return Color("#e8a848")
		PickupKind.DATA_CHIP:
			return Color("#4ecdc4")
		PickupKind.POWER_CELL:
			return Color("#74fff3")
		PickupKind.CREDITS:
			return Color("#ffd86b")
		PickupKind.MED_STIM:
			return Color("#ff5c6c")
		PickupKind.SALVAGE_PART:
			return Color("#ff9447")
		PickupKind.METRO_KEYCARD:
			return Color("#74fff3")
		PickupKind.SPIRE_CIPHER:
			return Color("#ff4d6d")
	return Color("#e8a848")


func _process(delta: float) -> void:
	if _collected:
		return
	_age += delta

	if _visual_node != null:
		_visual_node.rotation.y += delta * 2.8
		_visual_node.position.y = sin(_age * 5.0) * 0.08

	if _player_ref == null or not is_instance_valid(_player_ref):
		if get_tree() != null:
			_player_ref = get_tree().get_first_node_in_group("player") as Node3D

	var magnet_r := KEYCARD_MAGNET_RADIUS if pickup_kind in [PickupKind.METRO_KEYCARD, PickupKind.SPIRE_CIPHER] else MAGNET_RADIUS
	var attracted := false
	if _age >= 0.14 and _player_ref != null and is_instance_valid(_player_ref):
		var target_pos := _player_ref.global_position + Vector3(0.0, 0.85, 0.0)
		if _same_layer(global_position, _player_ref.global_position):
			var dist := global_position.distance_to(target_pos)
			if dist <= COLLECT_RADIUS:
				_collect()
				return
			if dist <= magnet_r:
				attracted = true
				var dir := (target_pos - global_position).normalized()
				var pull_spd := 14.5 if pickup_kind in [PickupKind.METRO_KEYCARD, PickupKind.SPIRE_CIPHER] else 11.5
				global_position += dir * pull_spd * delta

	if not attracted:
		_vel.y -= GRAVITY * delta
		global_position += _vel * delta
		if global_position.y <= _floor_y + 0.22:
			global_position.y = _floor_y + 0.22
			_vel.y = 0.0
			_vel.x = move_toward(_vel.x, 0.0, 8.0 * delta)
			_vel.z = move_toward(_vel.z, 0.0, 8.0 * delta)


func _same_layer(a: Vector3, b: Vector3) -> bool:
	if (a.y <= -28.0) != (b.y <= -28.0):
		return false
	if (a.y <= -15.0) != (b.y <= -15.0):
		return false
	if (a.y < -1.5 and a.y > -15.0) != (b.y < -1.5 and b.y > -15.0):
		return false
	return absf(a.y - b.y) <= 4.5


func get_interaction_world_pos() -> Vector3:
	return global_position


func get_prompt_text() -> String:
	if not _collected and pickup_kind == PickupKind.SALVAGE_PART:
		return "[E] RECOVER SALVAGE PART"
	return ""


func interact(_actor: Node3D) -> void:
	if not _collected:
		_collect()


func collect_now() -> void:
	if not _collected:
		_collect()


func _collect() -> void:
	if _collected:
		return
	_collected = true
	var gs := get_node_or_null("/root/GameState")
	var qm := get_node_or_null("/root/QuestManager")
	var fx_pos := global_position

	match pickup_kind:
		PickupKind.SCRAP:
			if gs != null:
				gs.add_loot(amount, 0, 0, 0, fx_pos, 0)
		PickupKind.DATA_CHIP:
			if gs != null:
				gs.add_loot(0, amount, 0, 0, fx_pos, 0)
		PickupKind.POWER_CELL:
			if gs != null:
				gs.add_loot(0, 0, amount, 0, fx_pos, 0)
		PickupKind.CREDITS:
			if gs != null:
				gs.add_loot(0, 0, 0, 0, fx_pos, amount)
		PickupKind.MED_STIM:
			if gs != null:
				gs.add_loot(0, 0, 0, amount, fx_pos, 0)
		PickupKind.SALVAGE_PART:
			if qm != null and qm.has_method("collect_salvage_part"):
				qm.call("collect_salvage_part", quest_item_id, fx_pos)
		PickupKind.METRO_KEYCARD:
			if qm != null and qm.has_method("collect_metro_keycard"):
				qm.call("collect_metro_keycard", fx_pos)
		PickupKind.SPIRE_CIPHER:
			if qm != null and qm.has_method("collect_spire_cipher"):
				qm.call("collect_spire_cipher", fx_pos)

	_play_pickup_chime()
	queue_free()


func _play_pickup_chime() -> void:
	if DisplayServer.get_name() == "headless" or get_tree() == null or get_tree().current_scene == null:
		return
	var pitch := 1.18 if pickup_kind in [PickupKind.DATA_CHIP, PickupKind.POWER_CELL, PickupKind.METRO_KEYCARD, PickupKind.SPIRE_CIPHER] else 1.0
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx") and bool(am.call("play_sfx", "loot_pickup", -5.5, 0.05, pitch)):
		return
	if _chime_stream == null:
		_chime_stream = _make_pickup_chime_wav()
	var ap := AudioStreamPlayer.new()
	ap.bus = "SFX"
	ap.stream = _chime_stream
	ap.volume_db = -16.0
	ap.pitch_scale = pitch
	get_tree().current_scene.add_child(ap)
	ap.play()
	ap.finished.connect(ap.queue_free)


static func _make_pickup_chime_wav() -> AudioStreamWAV:
	var mix_rate := 16000
	var duration := 0.14
	var samples := int(float(mix_rate) * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var t := float(i) / float(mix_rate)
		var freq := 880.0 if t < 0.06 else 1318.5
		var v := sin(TAU * freq * t) * exp(-t * 18.0) * 0.45
		var s16 := int(round(clampf(v, -0.95, 0.95) * 32767.0))
		data[i * 2] = s16 & 0xff
		data[i * 2 + 1] = (s16 >> 8) & 0xff
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	return wav
