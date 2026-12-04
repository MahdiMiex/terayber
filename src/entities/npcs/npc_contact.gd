class_name NPCContact
extends Node3D

## Shaded Sprite3D Fixer / Ripperdoc NPC with dialogue tree, quest assignment, and turn-in logic.

signal dialogue_requested(npc: Node3D)

var npc_id: String = "kael"
var npc_name: String = "Kael"
var npc_role: String = "Sector Zero Fixer"

var _sprite: Sprite3D
var _anim_timer: float = 0.0


func setup_npc(p_id: String, p_name: String, p_role: String, world_pos: Vector3) -> void:
	npc_id = p_id
	npc_name = p_name
	npc_role = p_role
	position = world_pos
	add_to_group("interactables")
	_build_visuals()


func _build_visuals() -> void:
	PixelArtFactory.ensure_initialized()

	_sprite = Sprite3D.new()
	_sprite.name = "Sprite3D"
	_sprite.texture = PixelArtFactory.get_ripperdoc_sheet() if npc_id == "vex" else PixelArtFactory.get_fixer_sheet()
	_sprite.hframes = 2
	_sprite.frame = 0
	_sprite.pixel_size = 0.03125
	_sprite.shaded = true
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.centered = true
	_sprite.position = Vector3(0.0, 1.0, 0.0)
	add_child(_sprite)


func _process(delta: float) -> void:
	if _sprite != null:
		_anim_timer += delta * 1.8
		_sprite.frame = int(_anim_timer) % 2


func get_interaction_world_pos() -> Vector3:
	return global_position


func get_prompt_text() -> String:
	return "[E] TALK TO %s" % npc_name.to_upper()


func interact(_actor: Node3D) -> void:
	dialogue_requested.emit(self)


func get_dialogue_payload() -> Dictionary:
	if npc_id == "vex":
		return {
			"speaker_id": "vex",
			"speaker_name": "DR. VEX // RIPPERDOC",
			"text": "The neural splice took cleanly. +25 Max Vitality and an extra RAM slot are online. Keep bringing Scrap and Data Chips — there is plenty left in this district.",
			"options": [
				{"label": "Check my vitals (+25 HP if injured)", "action": "heal_small"},
				{"label": "Back to work, Doc.", "action": "close"}
			]
		}

	# Fixer Kael dynamic quest dialogue
	match GameState.quest_stage:
		GameState.QuestStage.TALK_TO_KAEL:
			return {
				"speaker_id": "kael",
				"speaker_name": "KAEL // SECTOR ZERO FIXER",
				"text": "Rain's hiding the SpireCorp patrols, kid, but your rooftop safehouse is still dead in the dark. A Mk.IV Power Cell is sitting in the Abandoned Transit Yard east of here — past the Security Gate (Q to hack, or climb the dumpster balcony).",
				"options": [
					{"label": "I'll get the Power Cell and light up the rooftop.", "action": "accept_quest"},
					{"label": "What's waiting in the Transit Yard?", "action": "lore_hint"}
				]
			}

		GameState.QuestStage.RECOVER_POWER_CELL:
			return {
				"speaker_id": "kael",
				"speaker_name": "KAEL // SECTOR ZERO FIXER",
				"text": "Security Gate's at the end of this alley. Burn 2 RAM with [Q] to override it, or shove that heavy cargo crate under the balcony to take the overhead catwalks. Watch for Enforcers (parry Yellow, dodge Red).",
				"options": [
					{"label": "Got it. Moving east.", "action": "close"}
				]
			}

		GameState.QuestStage.ACTIVATE_GENERATOR:
			return {
				"speaker_id": "kael",
				"speaker_name": "KAEL // SECTOR ZERO FIXER",
				"text": "You got the Power Cell! Haul it back up the stairs to your Rooftop Safehouse and wire it into the Power Generator pad.",
				"options": [
					{"label": "Heading up to the rooftop now.", "action": "close"}
				]
			}

		GameState.QuestStage.REPORT_TO_KAEL:
			return {
				"speaker_id": "kael",
				"speaker_name": "KAEL // SECTOR ZERO FIXER",
				"text": "Saw the rooftop lights kick on through the rain. Nice work — Sector Zero finally has a staging hub. Here's a little extra Scrap and a Data Chip from my stash.",
				"options": [
					{"label": "Take reward (+15 Scrap, +1 Data Chip)", "action": "complete_quest"}
				]
			}

		_:
			return {
				"speaker_id": "kael",
				"speaker_name": "KAEL // SECTOR ZERO FIXER",
				"text": "Safehouse is humming, street's ours for tonight. Keep scavenging Scrap and Data Chips to upgrade your Workbench and recruit Dr. Vex on the roof.",
				"options": [
					{"label": "Keep watch, Kael.", "action": "close"}
				]
			}


func execute_dialogue_action(action: String) -> Dictionary:
	match action:
		"accept_quest":
			GameState.advance_quest(GameState.QuestStage.RECOVER_POWER_CELL)
			GameState.unlock_lore("lore_kael_brief")
			return {"close": true}
		"lore_hint":
			return {
				"close": false,
				"follow_up": {
					"speaker_id": "kael",
					"speaker_name": "KAEL // SECTOR ZERO FIXER",
					"text": "Two street enforcers and a SpireCorp hover-drone. Counter their Yellow swings with [RMB/K], dodge Red blasts with [Shift/L], and press [Q] to short-circuit the drone.",
					"options": [
						{"label": "I'll handle them. Start Blackout Protocol.", "action": "accept_quest"}
					]
				}
			}
		"complete_quest":
			GameState.add_loot(15, 1, 0, 1)
			GameState.advance_quest(GameState.QuestStage.COMPLETED)
			GameState.push_notification("BLACKOUT PROTOCOL COMPLETE (+15 SCRAP, +1 CHIP, +1 STIM)")
			return {"close": true}
		"heal_small":
			if GameState.hp < GameState.max_hp:
				GameState.set_hp(GameState.hp + 25.0)
				GameState.push_notification("DR. VEX PATCHED VITALS (+25 HP)")
			return {"close": true}
	return {"close": true}
