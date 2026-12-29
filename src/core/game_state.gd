extends Node

## Autoload singleton storing persistent inventory, player stats, quest progression,
## multi-district unlocks, character customization presets, cyberware upgrades,
## collected lore entries, safehouse station states, floating text events,
## modal UI state, and one-time slow-mo combat onboarding tutorials.

signal inventory_changed
signal stats_changed
signal quest_updated(stage: int, objective_text: String)
signal vance_quest_updated(stage: int)
signal lore_unlocked(lore_id: String)
signal station_built(station_id: String)
signal upgrade_unlocked(upgrade_id: String)
signal notification_pushed(text: String)
signal radio_comms_pushed(speaker_id: String, speaker_label: String, text: String, duration: float)
signal ui_modal_state_changed(is_open: bool)
signal floating_text_requested(world_pos: Vector3, text: String, color: Color)
signal combat_tutorial_changed(kind: String, active: bool)
signal game_started
signal customization_changed
signal camera_preset_changed(preset: int)
signal district_changed(district_id: String)
signal district_unlocked(district_id: String)
signal boss_status_changed(active: bool, hp: float, max_hp: float, boss_name: String)
signal fast_travel_requested(district_id: String)
signal bounty_wave_requested
signal god_mode_changed(enabled: bool)
signal companion_recruited_changed(companion_id: String, recruited: bool)
signal companion_follow_changed(companion_id: String, following: bool)
signal companion_status_changed(hp: float, max_hp: float, downed: bool, downed_timer: float, assist_cd: float, assist_max_cd: float)

enum QuestStage {
	TALK_TO_KAEL = 0,
	RECOVER_POWER_CELL = 1,
	ACTIVATE_GENERATOR = 2,
	REPORT_TO_KAEL = 3,
	COMPLETED = 4
}

enum VanceQuestStage {
	NOT_STARTED = 0,
	SEARCH_CORE = 1,
	RETURN_CORE = 2,
	COMPLETED = 3
}

const ZOOM_PRESET_NAMES: Array[String] = ["CLOSE", "CINEMATIC DEFAULT", "WIDE"]

const DISTRICTS: Dictionary = {
	"outskirts": {
		"title": "DISTRICT 00 // THE LAST HARVEST FRINGE",
		"short": "Last Harvest Fringe",
		"subtitle": "Golden Wheat Farmland, Old Homestead & Sky-Gate Road",
		"spawn": Vector3(-70.0, 0.05, -0.3)
	},
	"safehouse": {
		"title": "DISTRICT 01 // ROOFTOP SAFEHOUSE",
		"short": "Rooftop Safehouse",
		"subtitle": "Elevated Staging Hub & Wardrobe",
		"spawn": Vector3(0.4, 4.05, -0.3)
	},
	"alley": {
		"title": "DISTRICT 02 // NEON RAIN ALLEY",
		"short": "Neon Rain Alley",
		"subtitle": "Fixer Kael's Rain-Slick Turf",
		"spawn": Vector3(11.0, 0.05, -0.3)
	},
	"market": {
		"title": "DISTRICT 03 // NIGHT MARKET STRIP",
		"short": "Night Market Strip",
		"subtitle": "Glowing Ramen Stalls, Sora's Gear & Clinic",
		"spawn": Vector3(78.2, 0.05, 0.1)
	},
	"cargo": {
		"title": "DISTRICT 04 // INDUSTRIAL CARGO YARD",
		"short": "Industrial Cargo Yard",
		"subtitle": "Highway Underpass, T-Mart Mall & Old Vance",
		"spawn": Vector3(133.8, 0.05, 0.1)
	},
	"plaza": {
		"title": "DISTRICT 05 // TRANSIT OVERPASS & BOSS PLAZA",
		"short": "Transit Boss Plaza",
		"subtitle": "Metro Line 04 Bulkhead Perimeter",
		"spawn": Vector3(188.5, 0.05, 0.1)
	},
	"bunker": {
		"title": "UNDERGROUND INDUSTRIAL BUNKER",
		"short": "Underground Bunker",
		"subtitle": "Sub-Metro Maintenance Tunnels & Crashed Relay",
		"spawn": Vector3(22.0, -5.5, -0.3)
	},
	"tmart": {
		"title": "INTERIOR // ABANDONED T-MART MALL",
		"short": "T-Mart Mall",
		"subtitle": "Collapsed Multi-Story Retail Atrium",
		"spawn": Vector3(131.0, -35.95, -0.3)
	},
	"act2_district07": {
		"title": "PORT SECTOR 07 // CONTAINER HARBOR",
		"short": "Port Sector 07",
		"subtitle": "Industrial Container Piers, Gantry Cranes, Deep-Water Berths & Freight Terminal",
		"spawn": Vector3(-3.0, 0.05, -0.3)
	},
	"d07_platform": {
		"title": "PORT SECTOR 07 // BERTH 01 & FOREMAN QUAY",
		"short": "Berth 01 Quay",
		"subtitle": "Metro Pier Terminal, Crane Foreman Rourke & Moored Container Berth",
		"spawn": Vector3(-3.0, 0.05, -0.3)
	},
	"d07_slums": {
		"title": "PORT SECTOR 07 // CONTAINER YARD & DOCKSIDE MARKET",
		"short": "Container Yard",
		"subtitle": "Stacked Freight Containers, Dockside Broker Nyx & Elevated Crane Booms",
		"spawn": Vector3(68.0, 0.05, -0.3)
	},
	"d07_highway": {
		"title": "PORT SECTOR 07 // BERTH 03 FREIGHT CORRIDOR",
		"short": "Berth 03 Freight",
		"subtitle": "Ambush Cargo Convoy, High Gantry Cranes & Crane Power Substation #1",
		"spawn": Vector3(162.0, 0.05, -0.3)
	},
	"d07_foundry": {
		"title": "PORT SECTOR 07 // BERTH 04-05 HEAVY LIFT YARD",
		"short": "Heavy Lift Yard",
		"subtitle": "Deep-Water Container Ship, Towering Gantry Cranes & Crane Power Substation #2",
		"spawn": Vector3(252.0, 0.05, -0.3)
	},
	"d07_substation": {
		"title": "PORT SECTOR 07 // DOCKYARD ARENA & SPIRE LIFT A3",
		"short": "Dockyard Terminal",
		"subtitle": "Harbor Power Substation, Varken Freight Arena & Executive Spire Lift A3",
		"spawn": Vector3(320.0, 0.05, -0.3)
	},
	"act3_syndicate_spire": {
		"title": "ACT 3 // SYNDICATE SPIRE & BIO-LAB",
		"short": "Syndicate Spire",
		"subtitle": "Sky-Lift Atrium, Lazarus Bio-Lab, Neural Server Spire, Gallery & Reactor Core",
		"spawn": Vector3(1.8, 0.05, -0.3)
	},
	"spire_airlock": {
		"title": "SYNDICATE SPIRE // PANORAMIC SKY-LIFT ATRIUM",
		"short": "Sky-Lift Atrium",
		"subtitle": "Spire Lift A3, Panoramic Megacity Glass & Sterilization Gate #1",
		"spawn": Vector3(1.8, 0.05, -0.3)
	},
	"spire_biolab": {
		"title": "SYNDICATE SPIRE // PROJECT LAZARUS BIO-LAB",
		"short": "Lazarus Bio-Lab",
		"subtitle": "Cryo-Containment Gallery, Dr. Elena Vance & Bio-Archive Terminal",
		"spawn": Vector3(74.0, 0.05, -0.3)
	},
	"spire_server_spire": {
		"title": "SYNDICATE SPIRE // NEURAL SERVER SPIRE",
		"short": "Neural Server Spire",
		"subtitle": "Quantum Monoliths, Sky-Bridge Abyss & Neural Override Console",
		"spawn": Vector3(162.0, 0.05, -0.3)
	},
	"spire_tactical_gallery": {
		"title": "SYNDICATE SPIRE // DIRECTOR'S OBSERVATION GALLERY",
		"short": "Observation Gallery",
		"subtitle": "Aegis Armor Displays, Tactical Grid Table & Reactor Blast Vault",
		"spawn": Vector3(248.0, 0.05, -0.3)
	},
	"spire_lazarus_core": {
		"title": "SYNDICATE SPIRE // CRIMSON REACTOR CORE",
		"short": "Lazarus Reactor Core",
		"subtitle": "Rotating Plasma Reactor Column, Director Orlov Arena & Mainframe Core",
		"spawn": Vector3(322.0, 0.05, -0.3)
	},
	"eden_sanctuary": {
		"title": "CLOUDHAVEN SANCTUARY // SKY-CITY ABOVE THE CLOUDS",
		"short": "Cloudhaven Sanctuary",
		"subtitle": "Torii Sky-Gate, Cloud-Market, Spirit Pond & Sakura Sky-Tree",
		"spawn": Vector3(-3.2, 0.05, -0.3)
	},
	"eden_blossom_gate": {
		"title": "CLOUDHAVEN // TORII SKY-GATE & LANTERN PROMENADE",
		"short": "Torii Sky-Gate",
		"subtitle": "Machiya Townhouses, Chochin Lanterns & Vermilion Drum Bridge",
		"spawn": Vector3(-3.2, 0.05, -0.3)
	},
	"eden_crystal_grove": {
		"title": "CLOUDHAVEN // CLOUD-MARKET & SKY-BATHHOUSE",
		"short": "Cloud-Market Plaza",
		"subtitle": "Grand Teahouse, Noren Stalls, Waterfall Cliff & Archivist Lyra",
		"spawn": Vector3(64.0, 0.05, -0.3)
	},
	"eden_spirit_pond": {
		"title": "CLOUDHAVEN // SENBON-TORII SPIRIT POND & GRAND STAIRWAY",
		"short": "Spirit Pond & Stairway",
		"subtitle": "Crimson Torii Colonnade, Mirror Pond & Ascent to the Upper Citadel",
		"spawn": Vector3(122.0, 0.05, -0.3)
	},
	"eden_dojo_citadel": {
		"title": "CLOUDHAVEN // UPPER CLOUD-CITADEL & CELESTIAL DOJO",
		"short": "Upper Cloud-Citadel",
		"subtitle": "Elevated Promenade, Celestial Dojo Courtyard & Tengu Sword-Duelists",
		"spawn": Vector3(220.0, 4.55, -0.3)
	},
	"prologue_biolab": {
		"title": "LAZARUS BIO-LAB // 3 DAYS EARLIER",
		"short": "Lazarus Bio-Lab",
		"subtitle": "Containment Bay 04 — Emergency Lockdown",
		"spawn": Vector3(3.2, 0.05, -0.3)
	},
	"eden_skytree": {
		"title": "CLOUDHAVEN // 7-TIER CELESTIAL PAGODA & SAKURA SUMMIT",
		"short": "Sakura Sky-Tree Summit",
		"subtitle": "7-Tier Celestial Pagoda, Ancient Sakura Sky-Tree & Resonance Altar",
		"spawn": Vector3(336.0, 6.55, -0.3)
	}
}

const METRO_STOPS: Array[String] = ["outskirts", "safehouse", "market", "cargo", "plaza"]

const JACKET_PRESETS: Dictionary = {
	"weathered_olive": {"name": "Drifter Olive Trench", "primary": Color("#4a5343"), "secondary": Color("#2c3227"), "default": true},
	"weathered_charcoal": {"name": "Weathered Charcoal", "primary": Color("#383e47"), "secondary": Color("#21262d"), "default": true},
	"drifter_leather": {"name": "Worn Saddle Leather", "primary": Color("#6e4c36"), "secondary": Color("#452e20"), "default": true},
	"noir_black": {"name": "Noir Black", "primary": Color("#2c3340"), "secondary": Color("#171b24"), "default": true},
	"tactical_olive": {"name": "Tactical Olive", "primary": Color("#5b6e44"), "secondary": Color("#364227"), "default": true},
	"ghost_white": {"name": "Weathered Ash", "primary": Color("#b8c0c9"), "secondary": Color("#707c8a"), "default": true},
	"cyber_yellow": {"name": "Cyber Yellow", "primary": Color("#ffd800"), "secondary": Color("#ec7809"), "default": true},
	"crimson_runner": {"name": "Crimson Runner", "primary": Color("#e83852"), "secondary": Color("#8f182a"), "default": true},
	"teal_synth": {"name": "Teal Synth", "primary": Color("#42e3d4"), "secondary": Color("#1a7b82"), "default": true},
	"hologram_gold": {"name": "Hologram Gold", "primary": Color("#ffe978"), "secondary": Color("#c47c18"), "default": false},
	"cobalt_synth": {"name": "Cobalt Synth", "primary": Color("#5493ff"), "secondary": Color("#214399"), "default": false},
	"sunset_drifter": {"name": "Sunset Drifter", "primary": Color("#d4743b"), "secondary": Color("#78351c"), "default": false, "unlock_tag": "VANCE QUEST"},
	"overpass_crimson": {"name": "Overpass Crimson", "primary": Color("#b8293d"), "secondary": Color("#5c121f"), "default": false, "unlock_tag": "ACT 2 REWARD"},
	"copper_forge": {"name": "Copper Forge", "primary": Color("#c46832"), "secondary": Color("#5c2d18"), "default": false, "unlock_tag": "D07 BLACKOUT"},
	"lazarus_ghost": {"name": "Lazarus Ghost", "primary": Color("#e8f8ff"), "secondary": Color("#38dce8"), "default": false, "unlock_tag": "ACT 3 ENDING"},
	"eden_auric": {"name": "Eden Auric", "primary": Color("#f5e7bd"), "secondary": Color("#38a878"), "default": false, "unlock_tag": "EDEN SANCTUARY"}
}

const JACKET_ORDER: Array[String] = [
	"weathered_olive", "weathered_charcoal", "drifter_leather", "noir_black", "tactical_olive",
	"ghost_white", "cyber_yellow", "crimson_runner", "teal_synth", "hologram_gold", "cobalt_synth", "sunset_drifter", "overpass_crimson", "copper_forge", "lazarus_ghost", "eden_auric"
]

const HAIR_PRESETS: Dictionary = {
	"ash_slate": {"name": "Muted Ash Slate", "primary": Color("#49464d"), "secondary": Color("#2d2b30"), "default": true},
	"noir_chestnut": {"name": "Muted Chestnut", "primary": Color("#544038"), "secondary": Color("#362822"), "default": true},
	"drifter_walnut": {"name": "Drifter Slate", "primary": Color("#574b5e"), "secondary": Color("#372e3d"), "default": true},
	"jet_black": {"name": "Jet Black", "primary": Color("#292f3b"), "secondary": Color("#141821"), "default": true},
	"silver_chrome": {"name": "Silver Chrome", "primary": Color("#c2ccd6"), "secondary": Color("#798799"), "default": true},
	"neon_violet": {"name": "Neon Violet", "primary": Color("#c51aea"), "secondary": Color("#93278f"), "default": true},
	"electric_cyan": {"name": "Electric Cyan", "primary": Color("#3cf2ff"), "secondary": Color("#198fb5"), "default": true},
	"amber_gold": {"name": "Amber Gold", "primary": Color("#ffbe4f"), "secondary": Color("#b56418"), "default": true},
	"crimson": {"name": "Crimson", "primary": Color("#ff3b5c"), "secondary": Color("#9c1632"), "default": true},
	"plasma_pink": {"name": "Plasma Pink", "primary": Color("#ff6be0"), "secondary": Color("#a82489"), "default": false},
	"acid_emerald": {"name": "Acid Emerald", "primary": Color("#4fffa3"), "secondary": Color("#199459"), "default": false}
}

const HAIR_ORDER: Array[String] = [
	"ash_slate", "noir_chestnut", "drifter_walnut", "jet_black", "silver_chrome",
	"neon_violet", "electric_cyan", "amber_gold", "crimson", "plasma_pink", "acid_emerald"
]

const TRIM_PRESETS: Dictionary = {
	"worn_leather": {"name": "Worn Leather", "primary": Color("#5c4434"), "secondary": Color("#36261c")},
	"carbon_slate": {"name": "Carbon Slate", "primary": Color("#788699"), "secondary": Color("#3a4352")},
	"outlaw_crimson": {"name": "Outlaw Crimson", "primary": Color("#a33530"), "secondary": Color("#631917")},
	"synth_lavender": {"name": "Synth Lavender", "primary": Color("#dcdbe8"), "secondary": Color("#8b83b5")},
	"hazard_amber": {"name": "Hazard Amber", "primary": Color("#d9be71"), "secondary": Color("#996022")},
	"neon_crimson": {"name": "Neon Crimson", "primary": Color("#ffd4db"), "secondary": Color("#d93b56")}
}

const TRIM_ORDER: Array[String] = ["worn_leather", "carbon_slate", "outlaw_crimson", "synth_lavender", "hazard_amber", "neon_crimson"]

const ARCHETYPE_ORDER: Array[String] = ["vex", "arthur"]
const ARCHETYPES: Dictionary = {
	"vex": {
		"name": "VEX",
		"subtitle": "Cyber-Runner",
		"accent": Color("#4ecdc4"),
		"default_jacket": "weathered_olive",
		"default_hair": "ash_slate",
		"default_trim": "worn_leather",
		"default_glow": "cyan"
	},
	"arthur": {
		"name": "ARTHUR",
		"subtitle": "Outlaw Drifter",
		"accent": Color("#e8a848"),
		"default_jacket": "weathered_charcoal",
		"default_hair": "noir_chestnut",
		"default_trim": "worn_leather",
		"default_glow": "amber"
	}
}

const GLOW_PRESETS: Dictionary = {
	"cyan": {"name": "Cyan", "color": Color("#4ecdc4"), "bright": Color("#b8f9ff")},
	"amber": {"name": "Amber", "color": Color("#ffae52"), "bright": Color("#ffe8a3")},
	"magenta": {"name": "Magenta", "color": Color("#ff4fd8"), "bright": Color("#ffc2f2")},
	"emerald": {"name": "Emerald", "color": Color("#43f08c"), "bright": Color("#c2ffdc")}
}

const GLOW_ORDER: Array[String] = ["cyan", "amber", "magenta", "emerald"]

const STATION_SPECS: Dictionary = {
	"power_generator": {
		"name": "Power Generator",
		"desc": "Restores Safehouse roof lights/monitors and powers Tactical Workbench upgrades.",
		"scrap": 10,
		"data_chips": 0,
		"power_cells": 1
	},
	"workbench": {
		"name": "Tactical Workbench",
		"desc": "Unlocks Sidearm DMG, Melee Impact, Max RAM, Weapon Mk.II, and Med-Stim crafting.",
		"scrap": 15,
		"data_chips": 0,
		"power_cells": 0
	},
	"ripperdoc_rig": {
		"name": "Ripperdoc Rig",
		"desc": "Relocates Dr. Mara to Safehouse, boosts Max HP & Med-Stim capacity, and enables free Medbay heal.",
		"scrap": 20,
		"data_chips": 2,
		"power_cells": 0
	},
	"defense_turret": {
		"name": "Floodlight Turret",
		"desc": "Spawns an active automated rooftop defense floodlight & perimeter deterrent.",
		"scrap": 15,
		"data_chips": 1,
		"power_cells": 0
	}
}

const LORE_DATABASE: Dictionary = {
	"lore_kael_brief": {
		"title": "FIXER BRIEF // PROTOCOL BLACKOUT",
		"body": "Syndicate troops clamped Sector Zero under Protocol Blackout, cutting district power and sealing the Metro line. Kael intercepted a crashed Syndicate relay deep inside the Underground Bunker (X=22, Y=-6.0) carrying encrypted transit telemetry."
	},
	"lore_bunker_relay": {
		"title": "BUNKER TELEMETRY // CRASHED RELAY",
		"body": "EXTRACTED LOG: Syndicate Blackout routing packets refer to an executive bio-containment directive labeled PROJECT LAZARUS. Raw cipher tables require Dr. Mara's Night Market Clinic diagnostic rig to decrypt."
	},
	"lore_project_lazarus": {
		"title": "PROJECT LAZARUS // SYNDICATE DOSSIER",
		"body": "DECODED BY DR. MARA: Protocol Blackout isn't a riot lockdown — Syndicate bio-engineers sealed Sector Zero to harvest neural test subjects inside quarantined blocks. A single Metro Override Keycard inside T-Mart Mall commands the entire District 04 transit switch."
	},
	"lore_act1_complete": {
		"title": "TRANSIT MANIFEST // QUARANTINE BROKEN",
		"body": "METRO LINE 04 ONLINE: With the Syndicate Warden defeated in T-Mart Mall and the Override Keycard synced, Sector Zero's transit grid is back online — opening fast travel across Sector Zero and routes toward District 07 and the Syndicate Spire."
	},
	"lore_vance_salvage": {
		"title": "HIGHWAY LOG // VANCE'S SALVAGE RIG",
		"body": "OLD VANCE: Syndicate convoy haulers dropped high-grade turbine housings between the Dust-Bowl overpass and my camper. Put them to work patching highway rigs — and earned a Sunset Drifter jacket dye."
	},
	"lore_sora_relays": {
		"title": "SIGNAL JAMMER // NIGHT MARKET WIRE",
		"body": "SORA: Jamming those two Syndicate Surveillance Relays in Night Market and Cargo Bay blinded SpireCorp's street scanners — freeing up contraband Data Chips and cutting Ripperdoc Rig assembly costs."
	},
	"lore_lockdown": {
		"title": "TRANSIT LOCKDOWN BULLETIN // 04:12",
		"body": "AUTHORITY NOTICE: Rain-sector curfew is active across Neon Rain Alley and Night Market Strip. Gate relays require a Level-2 Wingman override (Q) — maintenance catwalks remain unsealed above the dumpster bay."
	},
	"lore_market": {
		"title": "NIGHT MARKET DISPATCH // LINE 04",
		"body": "LOCAL WIRE: Market vendor Sora still trades contraband weapon rifling and synth palettes behind the noodle stalls. Dr. Mara operates a back-alley cyberware clinic until a proper Rooftop Rig is built."
	},
	"lore_yard": {
		"title": "DEPOT MANIFEST #884 // CARGO YARD",
		"body": "INTERNAL LOG: SpireCorp diverted fusion cores into Cargo Yard containers under the overpass. Overhead steel catwalks bypass laser security gantries; watch for patrols and the Vanguard Warden guarding Metro Boss Plaza."
	},
	"lore_clinic": {
		"title": "CLINIC PATIENT LOG // DR. MARA",
		"body": "ENCRYPTED CHART: Night Market backroom clinic running off stolen sub-metro conduit power. Beneath the market stairs and alley hatches, SpireCorp maintenance tunnels connect Districts 2 through 4 — including an override junction under the Cargo Yard laser gantry."
	},
	"lore_outskirts": {
		"title": "CITY LIMITS DISPATCH // OLD HARVEST RD",
		"body": "PERIMETER LOG: Beyond the western smog-scrubber barrier lies the Last Harvest Fringe — the final surviving strip of the old Valley Breadbasket where acid rain ceases and free homesteaders still sow golden grain off SpireCorp's grid."
	},
	"lore_outskirts_last_harvest": {
		"title": "LAST HARVEST FRINGE // VALLEY BREADBASKET ARCHIVE",
		"body": "HOMESTEAD RADIO LOG (X=-96.0): Before SpireCorp sealed Sector 04 behind the atmospheric scrubber wall, this valley fed half the coast. Today only Homesteader Tessa's barns, wind-pumps, and golden wheat terraces still endure past the perimeter. Follow Old Harvest Road past the cypress ridge and ancient stone lanterns — at the end of the valley stands the impossible Cloudhaven Sky-Gate rising above the clouds."
	},
	"lore_tmart": {
		"title": "SECURITY MEMO // T-MART ATRIUM",
		"body": "INTERNAL: T-Mart electronics department was sealed after a Syndicate Cyber-Enforcer Warden locked the Metro Override Keycard inside the mezzanine vault."
	},
	"lore_d07_checkpoint": {
		"title": "PORT 07 DISPATCH // BERTH 01 QUAY",
		"body": "HARBOR DISPATCH: Port Sector 07's container piers lost 80% of their dockside grid when Syndicate engineers spliced two armored Lazarus Siphon Relays straight into the gantry crane substations — starving the harbor to power the Spire above."
	},
	"lore_d07_nyx_signal": {
		"title": "HARBOR RESISTANCE // SIPHON BRIEF",
		"body": "ROURKE & NYX: Syndicate's Lazarus Bio-Lab inside the Spire is bleeding Port Sector 07 dry through two Siphon Relays — one along Berth 03 Freight Corridor (X=+192) and one beneath the Heavy Lift Yard gantry cranes (X=+288) — while locking SPIRE LIFT A3 behind a 440KV lockout."
	},
	"lore_d07_slums": {
		"title": "CONTAINER YARD // CATWALK BYPASS",
		"body": "DOCKWORKER NOTE: Syndicate laser gantries choke the lower pier road, but stacked freight containers and service ladders climb to the upper container decks — where an unguarded Security Relay can kill the dockside barrier from above."
	},
	"lore_d07_blackout_grid": {
		"title": "HARBOR NOTICE // CRANE SURGES & SIPHON GRID",
		"body": "DOCKSIDE BULLETIN (CONTAINER YARD): Every shift the overhead crane conduits arc and trip whole berths of Port Sector 07. Foreman Rourke traced the surge straight up to the Spire's Bio-Lab — Director Orlov is burning our harbor grid to keep hundreds of neural-harvest pods online."
	},
	"lore_d07_lazarus_convoys": {
		"title": "FREIGHT MANIFEST #409 // LAZARUS CONVOYS",
		"body": "INTERCEPTED HARBOR LOG: Armored freight convoys disguised as container haulers have been ferrying quarantined Sector 04 citizens across Port Sector 07's Heavy Lift berths straight to SPIRE LIFT A3. Destination header: BIO-LAB GALLERY 02 // CRYO-POD MATRIX."
	},
	"lore_d07_convoy_blackbox": {
		"title": "LAZARUS-07 BLACKBOX // ROUTING KEYS",
		"body": "DECRYPTED FLIGHT RECORDER: Convoy Lazarus-07 was transferring live neural canisters from Sector 04 toward the Syndicate Spire. Command authority defaulted to EXO-COMMANDER VARKEN at the Berth 05 Pierhead Arena (X=+344)."
	},
	"lore_act3_spire_dossier": {
		"title": "[ACT 3] SYNDICATE SPIRE & BIO-LAB // ACCESS GRANTED",
		"body": "SPIRE ACCESS CIPHER VERIFIED: With both Siphon Relays severed and Exo-Commander Varken neutralized, the high-voltage lockout on SPIRE LIFT A3 (X=+372) is lifted. Board SPIRE LIFT A3 or any Metro Terminal to ascend into the Syndicate Spire & Bio-Lab."
	},
	"lore_spire_airlock": {
		"title": "SPIRE AIRLOCK LOG // ALTITUDE 1,420M",
		"body": "FACILITY TELEMETRY: Above Sector Zero's permanent smog ceiling, SpireCorp's upper tower maintains sterile positive pressure. Circular hydraulic blast gates isolate the Bio-Lab and Lazarus Core under Protocol Zero failsafes."
	},
	"lore_spire_lazarus_truth": {
		"title": "PROJECT LAZARUS // NEURAL HARVEST ARCHIVE",
		"body": "DR. ELENA VANCE & BIO-ARCHIVE TERMINAL (X=+126): The cryo-pods lining Gallery 02 aren't medical stasis tanks — Director Orlov siphoned Port Sector 07's entire harbor power grid to continuously upload neural patterns harvested from Sector 04's missing citizens into an immortal corporate consciousness inside the Spire Core."
	},
	"lore_spire_neural_upload": {
		"title": "EXECUTIVE MANIFEST // NEURAL UPLOAD MATRIX",
		"body": "DIRECTOR'S OBSERVATION GALLERY (X=+280): Phase II upload synchronization is 99.4% complete. Power draw from Port Sector 07 Siphon Relays A & B routed directly into the Rotating Plasma Reactor Column. Director Orlov's Lazarus Prime exo-frame is hard-linked to the Core's magnetic gyro-rings."
	},
	"lore_protocol_zero_ending": {
		"title": "PROTOCOL ZERO // CAMPAIGN FINALE RECORD",
		"body": "SYNDICATE CONTROL BROKEN: With Director Orlov // Lazarus Prime defeated and Protocol Zero executed at the Lazarus Mainframe Core, Sector Zero's blackout grid is permanently shattered. Free roam remains active across all districts."
	},
	"lore_eden_old_world": {
		"title": "OLD WORLD ARCHIVE // BIOSPHERE VAULT EDEN-01",
		"body": "RECOVERED FROM SPIRIT POND MEMORY PLINTHS: Long before SpireCorp choked the sky in acid smog, ecological architects sealed a solar-crystalline microclimate valley west of Highway 09. Powered by resonant quartz pylons and nourished by deep geothermal springs, the Luminous Sky-Tree preserves living flora and clear sky from the Old World."
	}
}

var scrap: int = 10
var credits: int = 0
var data_chips: int = 0
var power_cells: int = 0
var med_stims: int = 1
var max_med_stims: int = 3

var max_hp: float = 100.0
var hp: float = 100.0
var max_ram: int = 3
var ram: float = 3.0
var ram_regen_rate: float = 0.45
var sidearm_energy: float = 0.0

var weapon_mk2_unlocked: bool = false
var ripperdoc_upgrade_unlocked: bool = false
var sidearm_upgrade_level: int = 0
var melee_upgrade_level: int = 0
var workbench_ram_level: int = 0
var ripperdoc_hp_level: int = 0
var ripperdoc_stim_cap_level: int = 0
var sora_ram_level: int = 0
var sora_weapon_upgraded: bool = false
var mara_plating_installed: bool = false
var mara_reflex_installed: bool = false
var mara_parry_installed: bool = false
var sanctuary_blessing_granted: bool = false

var quest_stage: int = QuestStage.TALK_TO_KAEL
var vance_quest_stage: int = VanceQuestStage.NOT_STARTED
var vance_core_recovered: bool = false
var boss_defeated: bool = false
var boss2_defeated: bool = false
var varken_defeated: bool = false
var lazarus_prime_defeated: bool = false
var campaign_ending_choice: String = ""
var bounty_wave_count: int = 0

var tutorial_parry_done: bool = false
var tutorial_dodge_done: bool = false
var onboarding_street_reached: bool = false
var opening_sequence_seen: bool = false
var prologue_arrival_handoff_pending: bool = false
var prologue_objective_override: String = ""
var active_tutorial_kind: String = ""
var _tutorial_token: int = 0

var current_district_id: String = "safehouse"
var unlocked_districts: Array[String] = ["safehouse", "alley"]
var unlocked_lore: Array[String] = []
var seen_radio_beats: Array[String] = []
var stations: Dictionary = {
	"power_generator": false,
	"workbench": false,
	"ripperdoc_rig": false,
	"defense_turret": false
}

# Persistent customization & user settings (synced with SaveManager)
var player_archetype: String = "vex"
var jacket_preset: String = "weathered_olive"
var hair_preset: String = "ash_slate"
var trim_preset: String = "worn_leather"
var glow_preset: String = "cyan"
var companion_drone_enabled: bool = false
var companion_kairo_recruited: bool = false
var companion_kairo_following: bool = false
var companion_kairo_session_prompted: bool = false
var unlocked_palettes: Array[String] = []
var camera_zoom_preset: int = 1
var in_interior: bool = false
var current_interior_id: String = ""
var player_invulnerable: bool = false
var god_mode: bool = false
var portal_transitioning: bool = false
var _modal_grace_timer: float = 0.0

var _open_modals: Array[String] = []


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	if _modal_grace_timer > 0.0:
		_modal_grace_timer = maxf(0.0, _modal_grace_timer - delta)
	if god_mode and hp < max_hp:
		hp = max_hp
		stats_changed.emit()
	var effective_regen := 4.5 if god_mode else ram_regen_rate
	if ram < float(max_ram):
		var old_segs := int(floor(ram))
		ram = minf(float(max_ram), ram + effective_regen * delta)
		if int(floor(ram)) != old_segs or ram >= float(max_ram):
			stats_changed.emit()


func reset_state() -> void:
	Engine.time_scale = 1.0
	scrap = 10
	credits = 0
	data_chips = 0
	power_cells = 0
	med_stims = 1
	max_med_stims = 3
	max_hp = 100.0
	hp = 100.0
	max_ram = 3
	ram = 3.0
	ram_regen_rate = 0.45
	sidearm_energy = 0.0
	weapon_mk2_unlocked = false
	ripperdoc_upgrade_unlocked = false
	sidearm_upgrade_level = 0
	melee_upgrade_level = 0
	workbench_ram_level = 0
	ripperdoc_hp_level = 0
	ripperdoc_stim_cap_level = 0
	sora_ram_level = 0
	sora_weapon_upgraded = false
	mara_plating_installed = false
	mara_reflex_installed = false
	mara_parry_installed = false
	sanctuary_blessing_granted = false
	quest_stage = QuestStage.TALK_TO_KAEL
	vance_quest_stage = VanceQuestStage.NOT_STARTED
	vance_core_recovered = false
	boss_defeated = false
	boss2_defeated = false
	varken_defeated = false
	lazarus_prime_defeated = false
	campaign_ending_choice = ""
	bounty_wave_count = 0
	tutorial_parry_done = false
	tutorial_dodge_done = false
	onboarding_street_reached = false
	opening_sequence_seen = false
	prologue_arrival_handoff_pending = false
	prologue_objective_override = ""
	active_tutorial_kind = ""
	_tutorial_token += 1
	current_district_id = "safehouse"
	unlocked_districts = ["safehouse", "alley"]
	unlocked_lore.clear()
	seen_radio_beats.clear()
	stations = {
		"power_generator": false,
		"workbench": false,
		"ripperdoc_rig": false,
		"defense_turret": false
	}
	_open_modals.clear()
	in_interior = false
	current_interior_id = ""
	player_invulnerable = false
	god_mode = false
	companion_kairo_recruited = false
	companion_kairo_following = false
	companion_kairo_session_prompted = false
	portal_transitioning = false
	_modal_grace_timer = 0.0
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("reset_quests"):
		qm.call("reset_quests", false)
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null and zm.has_method("reset_zones"):
		zm.call("reset_zones")
	inventory_changed.emit()
	stats_changed.emit()
	god_mode_changed.emit(false)
	companion_recruited_changed.emit("kairo", false)
	companion_follow_changed.emit("kairo", false)
	quest_updated.emit(quest_stage, get_objective_text())
	vance_quest_updated.emit(vance_quest_stage)
	combat_tutorial_changed.emit("", false)


func export_campaign_state() -> Dictionary:
	return {
		"scrap": scrap,
		"credits": credits,
		"data_chips": data_chips,
		"power_cells": power_cells,
		"med_stims": med_stims,
		"max_med_stims": max_med_stims,
		"max_hp": max_hp,
		"hp": hp,
		"max_ram": max_ram,
		"ram": ram,
		"sidearm_energy": sidearm_energy,
		"god_mode": god_mode,
		"weapon_mk2_unlocked": weapon_mk2_unlocked,
		"ripperdoc_upgrade_unlocked": ripperdoc_upgrade_unlocked,
		"sidearm_upgrade_level": sidearm_upgrade_level,
		"melee_upgrade_level": melee_upgrade_level,
		"workbench_ram_level": workbench_ram_level,
		"ripperdoc_hp_level": ripperdoc_hp_level,
		"ripperdoc_stim_cap_level": ripperdoc_stim_cap_level,
		"sora_ram_level": sora_ram_level,
		"sora_weapon_upgraded": sora_weapon_upgraded,
		"mara_plating_installed": mara_plating_installed,
		"mara_reflex_installed": mara_reflex_installed,
		"mara_parry_installed": mara_parry_installed,
		"sanctuary_blessing_granted": sanctuary_blessing_granted,
		"boss_defeated": boss_defeated,
		"boss2_defeated": boss2_defeated,
		"varken_defeated": varken_defeated,
		"lazarus_prime_defeated": lazarus_prime_defeated,
		"campaign_ending_choice": campaign_ending_choice,
		"bounty_wave_count": bounty_wave_count,
		"companion_kairo_recruited": companion_kairo_recruited,
		"current_district_id": current_district_id,
		"unlocked_districts": unlocked_districts.duplicate(),
		"unlocked_lore": unlocked_lore.duplicate(),
		"seen_radio_beats": seen_radio_beats.duplicate(),
		"opening_sequence_seen": opening_sequence_seen,
		"stations": stations.duplicate(true)
	}


func apply_saved_profile(data: Dictionary) -> void:
	var raw_unlocked: Variant = data.get("unlocked_palettes", [])
	unlocked_palettes.clear()
	if raw_unlocked is Array:
		for item in raw_unlocked:
			unlocked_palettes.append(str(item))

	var arch := str(data.get("player_archetype", "vex"))
	player_archetype = arch if ARCHETYPES.has(arch) else "vex"

	var jp := str(data.get("jacket_preset", "weathered_olive"))
	jacket_preset = jp if JACKET_PRESETS.has(jp) else "weathered_olive"

	var hp_key := str(data.get("hair_preset", "ash_slate"))
	hair_preset = hp_key if HAIR_PRESETS.has(hp_key) else "ash_slate"

	var tp := str(data.get("trim_preset", "worn_leather"))
	trim_preset = tp if TRIM_PRESETS.has(tp) else "worn_leather"

	var gp := str(data.get("glow_preset", "cyan"))
	glow_preset = gp if GLOW_PRESETS.has(gp) else "cyan"

	companion_drone_enabled = bool(data.get("companion_drone_enabled", false))
	companion_kairo_recruited = bool(data.get("companion_kairo_recruited", false))
	# Session-scoped follow state: always reset on fresh save load so Kairo asks before tagging along!
	companion_kairo_following = false
	companion_kairo_session_prompted = false
	camera_zoom_preset = clampi(int(data.get("camera_zoom_preset", 1)), 0, ZOOM_PRESET_NAMES.size() - 1)

	var camp: Variant = data.get("campaign_state", {})
	if camp is Dictionary and not (camp as Dictionary).is_empty():
		var c := camp as Dictionary
		scrap = int(c.get("scrap", 10))
		credits = int(c.get("credits", 0))
		data_chips = int(c.get("data_chips", 0))
		power_cells = int(c.get("power_cells", 0))
		max_med_stims = maxi(3, int(c.get("max_med_stims", 3)))
		med_stims = clampi(int(c.get("med_stims", 1)), 0, max_med_stims)
		max_hp = maxf(100.0, float(c.get("max_hp", 100.0)))
		hp = clampf(float(c.get("hp", max_hp)), 1.0, max_hp)
		max_ram = maxi(3, int(c.get("max_ram", 3)))
		ram = clampf(float(c.get("ram", float(max_ram))), 0.0, float(max_ram))
		sidearm_energy = clampf(float(c.get("sidearm_energy", 0.0)), 0.0, 100.0)
		god_mode = bool(c.get("god_mode", false))
		weapon_mk2_unlocked = bool(c.get("weapon_mk2_unlocked", false))
		ripperdoc_upgrade_unlocked = bool(c.get("ripperdoc_upgrade_unlocked", false))
		sidearm_upgrade_level = clampi(int(c.get("sidearm_upgrade_level", 0)), 0, 3)
		melee_upgrade_level = clampi(int(c.get("melee_upgrade_level", 0)), 0, 3)
		workbench_ram_level = clampi(int(c.get("workbench_ram_level", 0)), 0, 2)
		ripperdoc_hp_level = clampi(int(c.get("ripperdoc_hp_level", 0)), 0, 2)
		ripperdoc_stim_cap_level = clampi(int(c.get("ripperdoc_stim_cap_level", 0)), 0, 2)
		sora_ram_level = clampi(int(c.get("sora_ram_level", 0)), 0, 2)
		sora_weapon_upgraded = bool(c.get("sora_weapon_upgraded", false))
		mara_plating_installed = bool(c.get("mara_plating_installed", false))
		mara_reflex_installed = bool(c.get("mara_reflex_installed", false))
		mara_parry_installed = bool(c.get("mara_parry_installed", false))
		sanctuary_blessing_granted = bool(c.get("sanctuary_blessing_granted", false))
		boss_defeated = bool(c.get("boss_defeated", false))
		boss2_defeated = bool(c.get("boss2_defeated", false))
		varken_defeated = bool(c.get("varken_defeated", false))
		lazarus_prime_defeated = bool(c.get("lazarus_prime_defeated", false))
		campaign_ending_choice = str(c.get("campaign_ending_choice", ""))
		bounty_wave_count = int(c.get("bounty_wave_count", 0))
		if c.has("companion_kairo_recruited"):
			companion_kairo_recruited = bool(c.get("companion_kairo_recruited", companion_kairo_recruited))
		current_district_id = str(c.get("current_district_id", "safehouse"))

		var ud_raw: Variant = c.get("unlocked_districts", ["safehouse", "alley"])
		if ud_raw is Array:
			unlocked_districts.clear()
			for d in ud_raw:
				unlocked_districts.append(str(d))
		if unlocked_districts.is_empty():
			unlocked_districts = ["safehouse", "alley"]

		var ul_raw: Variant = c.get("unlocked_lore", [])
		unlocked_lore.clear()
		if ul_raw is Array:
			for lid in ul_raw:
				unlocked_lore.append(str(lid))

		var rb_raw: Variant = c.get("seen_radio_beats", [])
		seen_radio_beats.clear()
		if rb_raw is Array:
			for bid in rb_raw:
				var bid_str := str(bid)
				if not bid_str.is_empty() and not seen_radio_beats.has(bid_str):
					seen_radio_beats.append(bid_str)

		var st_raw: Variant = c.get("stations", {})
		if st_raw is Dictionary:
			for sid in stations.keys():
				stations[sid] = bool((st_raw as Dictionary).get(sid, false))

	var q_raw: Variant = data.get("quest_state", {})
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("import_save_data") and q_raw is Dictionary and not (q_raw as Dictionary).is_empty():
		qm.call("import_save_data", q_raw)

	var z_raw: Variant = data.get("zone_state", {})
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null and zm.has_method("import_save_data") and z_raw is Dictionary and not (z_raw as Dictionary).is_empty():
		zm.call("import_save_data", z_raw)

	var camp_dict: Dictionary = (camp as Dictionary) if (camp is Dictionary) else {}
	var quest_dict: Dictionary = (q_raw as Dictionary) if (q_raw is Dictionary) else {}
	if camp_dict.has("opening_sequence_seen"):
		opening_sequence_seen = bool(camp_dict.get("opening_sequence_seen", false))
	else:
		opening_sequence_seen = _infer_legacy_opening_sequence_seen(camp_dict, quest_dict)

	customization_changed.emit()
	camera_preset_changed.emit(camera_zoom_preset)
	inventory_changed.emit()
	stats_changed.emit()
	god_mode_changed.emit(god_mode)
	companion_recruited_changed.emit("kairo", companion_kairo_recruited)
	companion_follow_changed.emit("kairo", companion_kairo_following)
	quest_updated.emit(quest_stage, get_objective_text())


func _infer_legacy_opening_sequence_seen(camp_dict: Dictionary, quest_dict: Dictionary) -> bool:
	# Backward-compatible save rule: older saves lacking `opening_sequence_seen` default to true
	# when `act1_01_reconnect` is completed or the player has any campaign progression, and false
	# only on a genuinely fresh New Game.
	if camp_dict.is_empty() and quest_dict.is_empty():
		return false
	if quest_stage > QuestStage.TALK_TO_KAEL:
		return true
	if not quest_dict.is_empty():
		var q_statuses: Variant = quest_dict.get("quest_statuses", {})
		if q_statuses is Dictionary and str((q_statuses as Dictionary).get("act1_01_reconnect", "")) == "completed":
			return true
		if bool(quest_dict.get("act1_completed", false)) or bool(quest_dict.get("act2_completed", false)) or bool(quest_dict.get("act3_completed", false)):
			return true
		if bool(quest_dict.get("metro_unlocked", false)) or bool(quest_dict.get("has_relay_core", false)):
			return true
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null:
		if qm.has_method("is_quest_completed") and bool(qm.call("is_quest_completed", "act1_01_reconnect")):
			return true
		if bool(qm.get("act1_completed")) or bool(qm.get("act2_completed")) or bool(qm.get("act3_completed")) or bool(qm.get("metro_unlocked")):
			return true
	if boss_defeated or boss2_defeated or varken_defeated or lazarus_prime_defeated:
		return true
	for sid in stations.keys():
		if bool(stations[sid]):
			return true
	if credits > 0 or data_chips > 0 or power_cells > 0 or not unlocked_lore.is_empty() or not seen_radio_beats.is_empty():
		return true
	if current_district_id != "safehouse" or unlocked_districts.size() > 2:
		return true
	return false


func recruit_companion_kairo() -> bool:
	if companion_kairo_recruited:
		return false
	companion_kairo_recruited = true
	companion_kairo_following = true
	companion_kairo_session_prompted = true
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("save_data"):
		sm.call("save_data")
	companion_recruited_changed.emit("kairo", true)
	companion_follow_changed.emit("kairo", true)
	var assist_key := ControlsGuidePanel.get_primary_key_label("companion_assist", "C")
	push_notification("ALLY JOINED: KAIRO — PRESS [%s] FOR TACTICAL ASSIST" % assist_key)
	return true


func set_companion_kairo_following(following: bool, silent: bool = false) -> void:
	if not companion_kairo_recruited:
		companion_kairo_following = false
		return
	var changed := (companion_kairo_following != following) or (not companion_kairo_session_prompted)
	companion_kairo_following = following
	companion_kairo_session_prompted = true
	if changed:
		companion_follow_changed.emit("kairo", following)
	if not silent:
		if following:
			var assist_key := ControlsGuidePanel.get_primary_key_label("companion_assist", "C")
			push_notification("KAIRO JOINED YOUR PARTY — PRESS [%s] FOR BLITZ ASSIST" % assist_key)
		else:
			push_notification("KAIRO IS HOLDING POSITION — PRESS [E] NEAR HIM ANYTIME")


func is_palette_unlocked(category: String, preset_id: String) -> bool:
	var table: Dictionary = {}
	if category == "jacket":
		table = JACKET_PRESETS
	elif category == "hair":
		table = HAIR_PRESETS
	elif category == "trim":
		return TRIM_PRESETS.has(preset_id)
	elif category == "glow":
		return GLOW_PRESETS.has(preset_id)

	if not table.has(preset_id):
		return false
	var spec: Dictionary = table[preset_id]
	if bool(spec.get("default", true)):
		return true
	return unlocked_palettes.has("%s:%s" % [category, preset_id])


func unlock_palette(category: String, preset_id: String) -> bool:
	var key := "%s:%s" % [category, preset_id]
	if unlocked_palettes.has(key):
		return false
	unlocked_palettes.append(key)
	_persist_customization()
	customization_changed.emit()
	return true


func set_player_archetype(archetype_id: String, apply_signature_if_untouched: bool = true) -> void:
	if not ARCHETYPES.has(archetype_id):
		return
	var prev_arch := player_archetype
	player_archetype = archetype_id
	if apply_signature_if_untouched and prev_arch != archetype_id:
		var prev_spec: Dictionary = ARCHETYPES.get(prev_arch, ARCHETYPES["vex"])
		var is_untouched := (
			jacket_preset == str(prev_spec.get("default_jacket", ""))
			and hair_preset == str(prev_spec.get("default_hair", ""))
			and trim_preset == str(prev_spec.get("default_trim", ""))
		)
		if is_untouched:
			var next_spec: Dictionary = ARCHETYPES[archetype_id]
			jacket_preset = str(next_spec["default_jacket"])
			hair_preset = str(next_spec["default_hair"])
			trim_preset = str(next_spec["default_trim"])
			glow_preset = str(next_spec["default_glow"])
	_persist_customization()
	customization_changed.emit()


func set_jacket_preset(preset_id: String) -> void:
	if not JACKET_PRESETS.has(preset_id) or not is_palette_unlocked("jacket", preset_id):
		return
	jacket_preset = preset_id
	_persist_customization()
	customization_changed.emit()


func set_hair_preset(preset_id: String) -> void:
	if not HAIR_PRESETS.has(preset_id) or not is_palette_unlocked("hair", preset_id):
		return
	hair_preset = preset_id
	_persist_customization()
	customization_changed.emit()


func set_trim_preset(preset_id: String) -> void:
	if not TRIM_PRESETS.has(preset_id):
		return
	trim_preset = preset_id
	_persist_customization()
	customization_changed.emit()


func set_glow_preset(preset_id: String) -> void:
	if not GLOW_PRESETS.has(preset_id):
		return
	glow_preset = preset_id
	_persist_customization()
	customization_changed.emit()


func set_companion_drone_enabled(enabled: bool) -> void:
	companion_drone_enabled = enabled
	_persist_customization()
	customization_changed.emit()


func get_active_glow_color(bright: bool = false) -> Color:
	var spec: Dictionary = GLOW_PRESETS.get(glow_preset, GLOW_PRESETS["cyan"])
	return spec["bright"] if bright else spec["color"]


func set_camera_zoom_preset(preset_idx: int) -> void:
	camera_zoom_preset = posmod(preset_idx, ZOOM_PRESET_NAMES.size())
	if get_node_or_null("/root/SaveManager") != null:
		get_node("/root/SaveManager").call("save_settings")
	camera_preset_changed.emit(camera_zoom_preset)


func cycle_camera_zoom_preset() -> int:
	set_camera_zoom_preset(camera_zoom_preset + 1)
	push_notification("CAMERA PRESET: %s" % ZOOM_PRESET_NAMES[camera_zoom_preset])
	return camera_zoom_preset


func _persist_customization() -> void:
	if get_node_or_null("/root/SaveManager") != null:
		get_node("/root/SaveManager").call("save_customization")


func _is_in_district_07_scene() -> bool:
	if get_tree() != null and get_tree().current_scene != null:
		var sp := get_tree().current_scene.scene_file_path
		if sp.ends_with("district_07.tscn"):
			return true
		if not sp.is_empty():
			return false
	var zm := get_node_or_null("/root/ZoneManager")
	return zm != null and str(zm.get("current_zone_scene")).ends_with("district_07.tscn")


func _is_in_syndicate_spire_scene() -> bool:
	if get_tree() != null and get_tree().current_scene != null:
		var sp := get_tree().current_scene.scene_file_path
		if sp.ends_with("syndicate_spire.tscn"):
			return true
		if not sp.is_empty():
			return false
	var zm := get_node_or_null("/root/ZoneManager")
	return zm != null and str(zm.get("current_zone_scene")).ends_with("syndicate_spire.tscn")


func _is_in_prologue_lab_scene() -> bool:
	if get_tree() != null and get_tree().current_scene != null:
		var sp := get_tree().current_scene.scene_file_path
		if sp.ends_with("prologue_lab.tscn"):
			return true
		if not sp.is_empty():
			return false
	var zm := get_node_or_null("/root/ZoneManager")
	return zm != null and str(zm.get("current_zone_scene")).ends_with("prologue_lab.tscn")


func _is_in_eden_sanctuary_scene() -> bool:
	if get_tree() != null and get_tree().current_scene != null:
		var sp := get_tree().current_scene.scene_file_path
		if sp.ends_with("eden_sanctuary.tscn"):
			return true
		if not sp.is_empty():
			return false
	var zm := get_node_or_null("/root/ZoneManager")
	return zm != null and str(zm.get("current_zone_scene")).ends_with("eden_sanctuary.tscn")


func get_district_for_pos(world_pos: Vector3) -> String:
	if _is_in_prologue_lab_scene():
		return "prologue_biolab"
	if _is_in_eden_sanctuary_scene():
		if world_pos.x < 55.0:
			return "eden_blossom_gate"
		if world_pos.x < 115.0:
			return "eden_crystal_grove"
		if world_pos.x < 215.0:
			return "eden_spirit_pond"
		if world_pos.x < 310.0:
			return "eden_dojo_citadel"
		return "eden_skytree"
	if _is_in_syndicate_spire_scene():
		if world_pos.x < 68.0:
			return "spire_airlock"
		if world_pos.x < 155.0:
			return "spire_biolab"
		if world_pos.x < 242.0:
			return "spire_server_spire"
		if world_pos.x < 312.0:
			return "spire_tactical_gallery"
		return "spire_lazarus_core"
	if _is_in_district_07_scene():
		if world_pos.x < 60.0:
			return "d07_platform"
		if world_pos.x < 155.0:
			return "d07_slums"
		if world_pos.x < 245.0:
			return "d07_highway"
		if world_pos.x < 315.0:
			return "d07_foundry"
		return "d07_substation"
	if world_pos.y <= -28.0:
		return "tmart"
	if world_pos.y <= -15.0:
		return "clinic"
	if world_pos.y < -2.5:
		return "bunker"
	if world_pos.x < -28.0:
		return "outskirts"
	if world_pos.x < 8.0 and world_pos.y > 2.0:
		return "safehouse"
	if world_pos.x < 48.0:
		return "alley"
	if world_pos.x < 128.0:
		return "market"
	if world_pos.x < 165.0:
		return "cargo"
	return "plaza"


func update_player_district(world_pos: Vector3) -> void:
	var did := get_district_for_pos(world_pos)
	if did != "prologue_biolab" and not unlocked_districts.has(did):
		unlocked_districts.append(did)
		district_unlocked.emit(did)
		if METRO_STOPS.has(did):
			var dspec: Dictionary = DISTRICTS.get(did, {})
			push_notification("METRO TRANSIT UNLOCKED: %s" % str(dspec.get("short", did)).to_upper())
	if did != current_district_id:
		current_district_id = did
		district_changed.emit(did)


func request_fast_travel(district_id: String) -> void:
	var zm := get_node_or_null("/root/ZoneManager")
	if zm != null and zm.has_method("travel_to_zone"):
		zm.call("travel_to_zone", district_id)
		return
	if unlocked_districts.has(district_id):
		fast_travel_requested.emit(district_id)


func request_bounty_wave() -> void:
	bounty_wave_count += 1
	bounty_wave_requested.emit()


func set_modal_open(modal_id: String, is_open: bool) -> void:
	var was_open := is_ui_open()
	if is_open:
		if not active_tutorial_kind.is_empty():
			complete_combat_tutorial(active_tutorial_kind)
		if not _open_modals.has(modal_id):
			_open_modals.append(modal_id)
	else:
		_open_modals.erase(modal_id)
	var now_open := is_ui_open()
	if was_open != now_open:
		if now_open:
			Engine.time_scale = 1.0
			player_invulnerable = true
		else:
			player_invulnerable = false
			_modal_grace_timer = 0.35
		ui_modal_state_changed.emit(now_open)


func is_ui_open() -> bool:
	return not _open_modals.is_empty() or portal_transitioning


func is_player_invulnerable() -> bool:
	return is_ui_open() or player_invulnerable or _modal_grace_timer > 0.0


func set_god_mode(enabled: bool) -> void:
	if god_mode == enabled:
		return
	god_mode = enabled
	if god_mode:
		hp = max_hp
		ram = float(max_ram)
		stats_changed.emit()
		push_notification("GOD MODE ENABLED [F4] — INVULNERABLE + RAPID RAM")
	else:
		push_notification("GOD MODE DISABLED")
	god_mode_changed.emit(god_mode)


func toggle_god_mode() -> bool:
	set_god_mode(not god_mode)
	return god_mode


func set_interior_active(active: bool, interior_id: String = "") -> void:
	var prev_id := current_interior_id
	in_interior = active
	current_interior_id = interior_id if active else ""
	if not active and prev_id == "tmart":
		var qm := get_node_or_null("/root/QuestManager")
		if qm != null and qm.has_method("ensure_tmart_keycard_collected_if_boss_dead"):
			qm.call("ensure_tmart_keycard_collected_if_boss_dead")


func mark_boss2_defeated() -> void:
	if not boss2_defeated:
		boss2_defeated = true
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("on_tmart_boss_defeated"):
		qm.call("on_tmart_boss_defeated")
	quest_updated.emit(quest_stage, get_objective_text())


func mark_varken_defeated() -> void:
	if not varken_defeated:
		varken_defeated = true
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("on_varken_defeated"):
		qm.call("on_varken_defeated")
	quest_updated.emit(quest_stage, get_objective_text())


func mark_lazarus_prime_defeated(world_pos: Vector3 = Vector3.INF) -> void:
	if not lazarus_prime_defeated:
		lazarus_prime_defeated = true
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("on_lazarus_prime_defeated"):
		qm.call("on_lazarus_prime_defeated", world_pos)
	quest_updated.emit(quest_stage, get_objective_text())


func get_campaign_stats() -> Dictionary:
	var qm := get_node_or_null("/root/QuestManager")
	var quests_done := 0
	var quests_total := 0
	if qm != null:
		var all_q: Array = []
		all_q.append_array(qm.MAIN_QUEST_ORDER)
		all_q.append_array(qm.ACT2_QUEST_ORDER)
		if qm.get("ACT3_QUEST_ORDER") != null:
			all_q.append_array(qm.ACT3_QUEST_ORDER)
		all_q.append_array(qm.SIDE_QUEST_ORDER)
		quests_total = all_q.size()
		for qid in all_q:
			if bool(qm.call("is_quest_completed", str(qid))):
				quests_done += 1
	var upgrades_built := sidearm_upgrade_level + melee_upgrade_level + workbench_ram_level + ripperdoc_hp_level + ripperdoc_stim_cap_level + sora_ram_level
	if weapon_mk2_unlocked:
		upgrades_built += 1
	if sora_weapon_upgraded:
		upgrades_built += 1
	if mara_plating_installed:
		upgrades_built += 1
	if mara_reflex_installed:
		upgrades_built += 1
	if mara_parry_installed:
		upgrades_built += 1
	if sanctuary_blessing_granted:
		upgrades_built += 1
	var stations_built := 0
	for sid in stations.keys():
		if bool(stations[sid]):
			stations_built += 1
	return {
		"quests_completed": quests_done,
		"quests_total": quests_total,
		"credits": credits,
		"scrap": scrap,
		"data_chips": data_chips,
		"upgrades_built": upgrades_built,
		"stations_built": stations_built,
		"stations_total": stations.size(),
		"lore_collected": unlocked_lore.size(),
		"lore_total": LORE_DATABASE.size(),
		"ending_choice": campaign_ending_choice
	}


func is_underground_pos(world_pos: Vector3) -> bool:
	return world_pos.y < -1.5 and world_pos.y > -15.0


func is_modal_open(modal_id: String) -> bool:
	return _open_modals.has(modal_id)


func clear_all_modals() -> void:
	var was_open := is_ui_open()
	_open_modals.clear()
	portal_transitioning = false
	player_invulnerable = false
	_modal_grace_timer = 0.0
	if was_open:
		ui_modal_state_changed.emit(false)


func prepare_return_to_main_menu() -> void:
	Engine.time_scale = 1.0
	var cfx := get_node_or_null("/root/CombatFXManager")
	if cfx != null and cfx.has_method("reset_time_scale_immediately"):
		cfx.call("reset_time_scale_immediately")
	if not active_tutorial_kind.is_empty():
		active_tutorial_kind = ""
		_tutorial_token += 1
		combat_tutorial_changed.emit("", false)
	in_interior = false
	current_interior_id = ""
	prologue_objective_override = ""
	prologue_arrival_handoff_pending = false
	clear_all_modals()


func set_prologue_objective(text: String) -> void:
	prologue_objective_override = text.strip_edges()
	quest_updated.emit(quest_stage, get_objective_text())


func reset_for_act1_handoff() -> void:
	# Clean Act 1 Rooftop Safehouse starting state upon completing or skipping the Prologue
	hp = max_hp
	ram = float(max_ram)
	sidearm_energy = 0.0
	med_stims = maxi(1, med_stims)
	scrap = maxi(10, scrap)
	in_interior = false
	current_interior_id = ""
	prologue_objective_override = ""
	opening_sequence_seen = true
	prologue_arrival_handoff_pending = true
	current_district_id = "safehouse"
	if not unlocked_districts.has("safehouse"):
		unlocked_districts.append("safehouse")
	if not unlocked_districts.has("alley"):
		unlocked_districts.append("alley")
	unlocked_districts.erase("prologue_biolab")
	inventory_changed.emit()
	stats_changed.emit()
	quest_updated.emit(quest_stage, get_objective_text())


func start_game_from_menu() -> void:
	set_modal_open("main_menu", false)
	game_started.emit()


func start_combat_tutorial(kind: String) -> void:
	if is_ui_open() or not active_tutorial_kind.is_empty():
		return
	if kind == "parry" and tutorial_parry_done:
		return
	if kind == "dodge" and tutorial_dodge_done:
		return

	active_tutorial_kind = kind
	_tutorial_token += 1
	var my_token := _tutorial_token
	Engine.time_scale = 0.2
	combat_tutorial_changed.emit(kind, true)

	if get_tree() != null:
		get_tree().create_timer(1.8, true, false, true).timeout.connect(func() -> void:
			if _tutorial_token == my_token and active_tutorial_kind == kind:
				complete_combat_tutorial(kind)
		)


func complete_combat_tutorial(kind: String) -> void:
	if kind == "parry":
		tutorial_parry_done = true
	elif kind == "dodge":
		tutorial_dodge_done = true

	if active_tutorial_kind == kind or not active_tutorial_kind.is_empty():
		active_tutorial_kind = ""
		_tutorial_token += 1
		Engine.time_scale = 1.0
		combat_tutorial_changed.emit(kind, false)


func spawn_floating_text(world_pos: Vector3, text: String, color: Color = Color.WHITE) -> void:
	floating_text_requested.emit(world_pos, text, color)


func add_loot(p_scrap: int, p_chips: int = 0, p_cells: int = 0, p_stims: int = 0, world_pos: Vector3 = Vector3.INF, p_credits: int = 0) -> void:
	scrap += p_scrap
	credits += p_credits
	data_chips += p_chips
	power_cells += p_cells
	if p_stims > 0:
		med_stims = mini(max_med_stims, med_stims + p_stims)
	inventory_changed.emit()

	if world_pos != Vector3.INF:
		var offset_y := 0.0
		if p_scrap > 0:
			spawn_floating_text(world_pos + Vector3(0, 1.2 + offset_y, 0), "+%d SCRAP" % p_scrap, Color("#e8a848"))
			offset_y += 0.35
		if p_credits > 0:
			spawn_floating_text(world_pos + Vector3(0, 1.2 + offset_y, 0), "+%d CREDITS" % p_credits, Color("#ffd86b"))
			offset_y += 0.35
		if p_chips > 0:
			spawn_floating_text(world_pos + Vector3(0, 1.2 + offset_y, 0), "+%d DATA CHIP" % p_chips, Color("#4ecdc4"))
			offset_y += 0.35
		if p_cells > 0:
			spawn_floating_text(world_pos + Vector3(0, 1.2 + offset_y, 0), "+%d POWER CELL" % p_cells, Color("#d4fffb"))
			offset_y += 0.35
		if p_stims > 0:
			spawn_floating_text(world_pos + Vector3(0, 1.2 + offset_y, 0), "+%d MED-STIM" % p_stims, Color("#ff5c6c"))

	if p_cells > 0 and quest_stage == QuestStage.RECOVER_POWER_CELL:
		advance_quest(QuestStage.ACTIVATE_GENERATOR)
		push_notification("POWER CELL ACQUIRED — Return to Rooftop Safehouse!")


func spend_ram(cost: int) -> bool:
	if ram < float(cost):
		push_notification("INSUFFICIENT RAM (%d REQUIRED)" % cost)
		return false
	ram = maxf(0.0, ram - float(cost))
	stats_changed.emit()
	return true


func add_sidearm_energy(amount: float) -> void:
	var prev := sidearm_energy
	sidearm_energy = clampf(sidearm_energy + amount, 0.0, 100.0)
	if not is_equal_approx(prev, sidearm_energy):
		stats_changed.emit()


func consume_sidearm_charge() -> bool:
	if sidearm_energy < 100.0:
		return false
	sidearm_energy = 0.0
	stats_changed.emit()
	return true


func set_hp(new_hp: float) -> void:
	hp = clampf(new_hp, 0.0, max_hp)
	stats_changed.emit()


func use_med_stim() -> bool:
	if med_stims <= 0:
		push_notification("NO MED-STIMS AVAILABLE")
		return false
	if hp >= max_hp:
		push_notification("VITALS ALREADY AT FULL")
		return false
	med_stims -= 1
	set_hp(hp + 45.0)
	inventory_changed.emit()
	_play_ui_sfx("med_stim", -2.0, 0.04)
	push_notification("MED-STIM INJECTED (+45 HP)")
	return true


func is_safehouse_powered() -> bool:
	return bool(stations.get("power_generator", false))


func get_station_cost(station_id: String) -> Dictionary:
	var spec: Dictionary = STATION_SPECS.get(station_id, {})
	if spec.is_empty():
		return {}
	var cost := {
		"scrap": int(spec.get("scrap", 0)),
		"data_chips": int(spec.get("data_chips", 0)),
		"power_cells": int(spec.get("power_cells", 0))
	}
	if station_id == "ripperdoc_rig":
		var qm := get_node_or_null("/root/QuestManager")
		if qm != null and bool(qm.get("ripperdoc_discount_unlocked")):
			cost["scrap"] = 10
			cost["data_chips"] = 0
	return cost


func can_build_station(station_id: String) -> bool:
	if stations.get(station_id, true):
		return false
	if not STATION_SPECS.has(station_id):
		return false
	var qm := get_node_or_null("/root/QuestManager")
	if station_id == "power_generator":
		if qm != null and qm.has_method("are_generator_schematics_unlocked") and not bool(qm.call("are_generator_schematics_unlocked")):
			return false
	elif station_id == "workbench":
		if not is_safehouse_powered():
			return false
	var cost := get_station_cost(station_id)
	return (
		scrap >= int(cost["scrap"])
		and data_chips >= int(cost["data_chips"])
		and power_cells >= int(cost["power_cells"])
	)


func build_station(station_id: String) -> bool:
	if not can_build_station(station_id):
		return false
	var spec: Dictionary = STATION_SPECS[station_id]
	var cost := get_station_cost(station_id)
	scrap -= int(cost["scrap"])
	data_chips -= int(cost["data_chips"])
	power_cells -= int(cost["power_cells"])
	stations[station_id] = true

	if station_id == "ripperdoc_rig" and not ripperdoc_upgrade_unlocked:
		ripperdoc_upgrade_unlocked = true
		max_hp += 25.0
		hp = max_hp
		max_ram += 1
		ram = float(max_ram)
		max_med_stims += 2
		med_stims = mini(max_med_stims, med_stims + 1)
		upgrade_unlocked.emit("ripperdoc_cyberware")
		stats_changed.emit()

	if station_id == "power_generator" and quest_stage <= QuestStage.ACTIVATE_GENERATOR:
		advance_quest(QuestStage.REPORT_TO_KAEL)

	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("on_station_built"):
		qm.call("on_station_built", station_id)

	inventory_changed.emit()
	station_built.emit(station_id)
	_play_ui_sfx("craft_build", -2.0, 0.04)
	push_notification("BUILT: %s" % str(spec["name"]).to_upper())
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("save_data"):
		sm.call("save_data")
	return true


func can_craft_weapon_mk2() -> bool:
	return is_safehouse_powered() and stations.get("workbench", false) and not weapon_mk2_unlocked and scrap >= 12 and data_chips >= 1


func craft_weapon_mk2() -> bool:
	if not can_craft_weapon_mk2():
		return false
	scrap -= 12
	data_chips -= 1
	weapon_mk2_unlocked = true
	inventory_changed.emit()
	upgrade_unlocked.emit("weapon_mk2")
	_play_ui_sfx("craft_build", -1.5, 0.04)
	push_notification("CRAFTED: MONO-BLADE & SIDEARM MK.II (+DMG)")
	_save_progress()
	return true


func can_craft_med_stim() -> bool:
	return is_safehouse_powered() and stations.get("workbench", false) and scrap >= 6 and med_stims < max_med_stims


func craft_med_stim() -> bool:
	if not can_craft_med_stim():
		return false
	scrap -= 6
	med_stims = mini(max_med_stims, med_stims + 1)
	inventory_changed.emit()
	_play_ui_sfx("craft_build", -2.5, 0.05)
	push_notification("CRAFTED: MED-STIM (+1)")
	_save_progress()
	return true


func get_sidearm_upgrade_cost() -> Dictionary:
	var lv := sidearm_upgrade_level
	return {"scrap": 12 + lv * 8, "chips": 1 if lv < 2 else 2}


func can_upgrade_sidearm() -> bool:
	if not is_safehouse_powered() or not stations.get("workbench", false) or sidearm_upgrade_level >= 3:
		return false
	var c := get_sidearm_upgrade_cost()
	return scrap >= int(c["scrap"]) and data_chips >= int(c["chips"])


func upgrade_sidearm() -> bool:
	if not can_upgrade_sidearm():
		return false
	var c := get_sidearm_upgrade_cost()
	scrap -= int(c["scrap"])
	data_chips -= int(c["chips"])
	sidearm_upgrade_level += 1
	inventory_changed.emit()
	upgrade_unlocked.emit("sidearm_tier_%d" % sidearm_upgrade_level)
	_play_ui_sfx("craft_build", -2.0, 0.04)
	push_notification("WORKBENCH: SIDEARM CALIBRATION MK.%d (+12 DMG)" % sidearm_upgrade_level)
	_save_progress()
	return true


func get_melee_upgrade_cost() -> Dictionary:
	var lv := melee_upgrade_level
	return {"scrap": 12 + lv * 8, "chips": 1 if lv < 2 else 2}


func can_upgrade_melee() -> bool:
	if not is_safehouse_powered() or not stations.get("workbench", false) or melee_upgrade_level >= 3:
		return false
	var c := get_melee_upgrade_cost()
	return scrap >= int(c["scrap"]) and data_chips >= int(c["chips"])


func upgrade_melee() -> bool:
	if not can_upgrade_melee():
		return false
	var c := get_melee_upgrade_cost()
	scrap -= int(c["scrap"])
	data_chips -= int(c["chips"])
	melee_upgrade_level += 1
	inventory_changed.emit()
	upgrade_unlocked.emit("melee_tier_%d" % melee_upgrade_level)
	_play_ui_sfx("craft_build", -2.0, 0.04)
	push_notification("WORKBENCH: MONO-BLADE IMPACT MK.%d (+6 DMG & IMPACT)" % melee_upgrade_level)
	_save_progress()
	return true


func get_workbench_ram_cost() -> Dictionary:
	var lv := workbench_ram_level
	return {"scrap": 16 + lv * 8, "chips": 1 + lv}


func can_upgrade_workbench_ram() -> bool:
	if not is_safehouse_powered() or not stations.get("workbench", false) or workbench_ram_level >= 2:
		return false
	var c := get_workbench_ram_cost()
	return scrap >= int(c["scrap"]) and data_chips >= int(c["chips"])


func upgrade_workbench_ram() -> bool:
	if not can_upgrade_workbench_ram():
		return false
	var c := get_workbench_ram_cost()
	scrap -= int(c["scrap"])
	data_chips -= int(c["chips"])
	workbench_ram_level += 1
	max_ram += 1
	ram = float(max_ram)
	inventory_changed.emit()
	stats_changed.emit()
	upgrade_unlocked.emit("workbench_ram_%d" % workbench_ram_level)
	_play_ui_sfx("craft_build", -2.0, 0.04)
	push_notification("WORKBENCH: RAM BUS EXPANDED (+1 MAX RAM)")
	_save_progress()
	return true


func _play_ui_sfx(sfx_id: String, volume_db: float = -2.0, pitch_jitter: float = 0.04) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.call("play_sfx", sfx_id, volume_db, pitch_jitter)


func get_ripperdoc_hp_cost() -> Dictionary:
	var lv := ripperdoc_hp_level
	return {"scrap": 16 + lv * 8, "chips": 1 + lv}


func can_upgrade_ripperdoc_hp() -> bool:
	if not stations.get("ripperdoc_rig", false) or ripperdoc_hp_level >= 2:
		return false
	var c := get_ripperdoc_hp_cost()
	return scrap >= int(c["scrap"]) and data_chips >= int(c["chips"])


func upgrade_ripperdoc_hp() -> bool:
	if not can_upgrade_ripperdoc_hp():
		return false
	var c := get_ripperdoc_hp_cost()
	scrap -= int(c["scrap"])
	data_chips -= int(c["chips"])
	ripperdoc_hp_level += 1
	max_hp += 25.0
	hp = max_hp
	inventory_changed.emit()
	stats_changed.emit()
	upgrade_unlocked.emit("ripperdoc_hp_%d" % ripperdoc_hp_level)
	push_notification("RIPPERDOC RIG: BIO-WEAVE INSTALLED (+25 MAX HP)")
	_save_progress()
	return true


func get_stim_cap_cost() -> Dictionary:
	var lv := ripperdoc_stim_cap_level
	return {"scrap": 14 + lv * 6, "chips": 1}


func can_upgrade_stim_capacity() -> bool:
	if not stations.get("ripperdoc_rig", false) or ripperdoc_stim_cap_level >= 2:
		return false
	var c := get_stim_cap_cost()
	return scrap >= int(c["scrap"]) and data_chips >= int(c["chips"])


func upgrade_stim_capacity() -> bool:
	if not can_upgrade_stim_capacity():
		return false
	var c := get_stim_cap_cost()
	scrap -= int(c["scrap"])
	data_chips -= int(c["chips"])
	ripperdoc_stim_cap_level += 1
	max_med_stims += 1
	med_stims = mini(max_med_stims, med_stims + 1)
	inventory_changed.emit()
	upgrade_unlocked.emit("stim_cap_%d" % ripperdoc_stim_cap_level)
	push_notification("RIPPERDOC RIG: STIM BANDOLIER (+1 CAPACITY & +1 STIM)")
	_save_progress()
	return true


func safehouse_heal_vitals() -> bool:
	if not stations.get("ripperdoc_rig", false) or hp >= max_hp:
		return false
	set_hp(max_hp)
	push_notification("SAFEHOUSE MEDBAY: VITALS RESTORED TO FULL")
	return true


func grant_sanctuary_blessing() -> bool:
	if sanctuary_blessing_granted:
		restore_sanctuary_vitals()
		return false
	sanctuary_blessing_granted = true
	max_hp += 25.0
	hp = max_hp
	ram = float(max_ram)
	stats_changed.emit()
	upgrade_unlocked.emit("sanctuary_vitality_blessing")
	_save_progress()
	return true


func restore_sanctuary_vitals() -> void:
	hp = max_hp
	ram = float(max_ram)
	stats_changed.emit()


func _save_progress() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("save_data"):
		sm.call("save_data")


func advance_quest(new_stage: int) -> void:
	if new_stage <= quest_stage:
		return
	quest_stage = new_stage
	quest_updated.emit(quest_stage, get_objective_text())


func advance_vance_quest(new_stage: int) -> void:
	if new_stage <= vance_quest_stage:
		return
	vance_quest_stage = new_stage
	vance_quest_updated.emit(vance_quest_stage)
	quest_updated.emit(quest_stage, get_objective_text())


func recover_vance_power_core() -> void:
	vance_core_recovered = true
	if vance_quest_stage < VanceQuestStage.RETURN_CORE:
		advance_vance_quest(VanceQuestStage.RETURN_CORE)
	push_notification("LOST POWER CORE RECOVERED — Return to Old Vance!")


func mark_boss_defeated() -> void:
	if not boss_defeated:
		boss_defeated = true
		quest_updated.emit(quest_stage, get_objective_text())


func unlock_lore(lore_id: String) -> bool:
	if not LORE_DATABASE.has(lore_id):
		return false
	if unlocked_lore.has(lore_id):
		return false
	unlocked_lore.append(lore_id)
	lore_unlocked.emit(lore_id)
	var entry: Dictionary = LORE_DATABASE[lore_id]
	push_notification("LORE LOGGED: %s" % str(entry["title"]))
	return true


func push_notification(text: String) -> void:
	notification_pushed.emit(text)


func push_radio_comms(speaker_id: String, speaker_label: String, text: String, duration: float = 4.2) -> void:
	var clean_text := text.strip_edges()
	if clean_text.is_empty():
		return
	var eff_dur := duration
	if eff_dur <= 0.0:
		eff_dur = clampf(2.4 + float(clean_text.length()) * 0.028, 3.8, 5.0)
	else:
		eff_dur = clampf(eff_dur, 2.0, 8.0)
	radio_comms_pushed.emit(speaker_id, speaker_label, clean_text, eff_dur)


func has_seen_radio_beat(beat_id: String) -> bool:
	return not beat_id.is_empty() and seen_radio_beats.has(beat_id)


func mark_radio_beat_seen(beat_id: String, persist: bool = true) -> bool:
	if beat_id.is_empty() or seen_radio_beats.has(beat_id):
		return false
	seen_radio_beats.append(beat_id)
	if persist:
		_save_progress()
	return true


func push_radio_comms_once(beat_id: String, speaker_id: String, speaker_label: String, text: String, duration: float = 4.2, persist: bool = true) -> bool:
	if has_seen_radio_beat(beat_id):
		return false
	mark_radio_beat_seen(beat_id, persist)
	push_radio_comms(speaker_id, speaker_label, text, duration)
	return true


func get_objective_text() -> String:
	if not prologue_objective_override.is_empty():
		return prologue_objective_override
	var qm := get_node_or_null("/root/QuestManager")
	if qm != null and qm.has_method("get_hud_objective_text"):
		return str(qm.call("get_hud_objective_text"))
	match quest_stage:
		QuestStage.TALK_TO_KAEL:
			return "OBJECTIVE: Speak with Fixer Kael in Neon Rain Alley (X=12.5)"
		QuestStage.RECOVER_POWER_CELL:
			return "OBJECTIVE: Breach Security Gate & recover Power Cell (X=46)"
		QuestStage.ACTIVATE_GENERATOR:
			return "OBJECTIVE: Return to Rooftop Safehouse (X=-20.5) & build Generator"
		QuestStage.REPORT_TO_KAEL:
			return "OBJECTIVE: Safehouse Online! Report back to Fixer Kael"
		QuestStage.COMPLETED:
			if vance_quest_stage == VanceQuestStage.SEARCH_CORE:
				return "SIDE QUEST: Recover Vance's Lost Power Core in Cargo Yard (X=158)"
			if vance_quest_stage == VanceQuestStage.RETURN_CORE:
				return "SIDE QUEST: Return Lost Power Core to Old Vance (X=131.5)"
			if not boss_defeated:
				return "OBJECTIVE: Push east to Transit Overpass & defeat Sector Warden"
			return "SECTOR ZERO SECURED — Replay Bounty Waves via Metro Transit"
	return "EXPLORE SECTOR ZERO"
