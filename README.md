<div align="center">

# SECTOR ZERO

**A 2.5D Cyberpunk Action-RPG built in Godot 4 — blending crisp pixel-art characters with full 3D PBR lighting, wet-asphalt reflections, volumetric fog, and tactical parry/dodge combat.**

<br />

**English** · [🇮🇷 فارسی](README.fa.md) · [🇨🇳 简体中文](README.zh.md) · [🇯🇵 日本語](README.ja.md) · [🇫🇷 Français](README.fr.md) · [🇪🇸 Español](README.es.md)

<br />

![Godot 4.3+](https://img.shields.io/badge/Godot-4.3%2B-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/GDScript-100%25-4ecdc4?style=for-the-badge)
![GLSL Shaders](https://img.shields.io/badge/GLSL_Shaders-43_Custom-ffae52?style=for-the-badge)
![Forward+ PBR](https://img.shields.io/badge/Renderer-Forward%2B_PBR-7c5cff?style=for-the-badge)
![Platforms](https://img.shields.io/badge/Platforms-Linux%20%7C%20Windows%20%7C%20Android-2ea043?style=for-the-badge)

<br />

<img src="docs/screenshots/main_menu.png" alt="SECTOR ZERO — Live Forward+ Main Menu" width="100%" />

</div>

---

## Table of Contents

- [Overview & World Showcase](#overview--world-showcase)
- [Key Features & Gameplay Systems](#key-features--gameplay-systems)
- [Technical Architecture & Custom Shaders](#technical-architecture--custom-shaders)
- [Controls (PC Keyboard & Mouse)](#controls-pc-keyboard--mouse)
- [Getting Started & Running Locally](#getting-started--running-locally)
- [Roadmap](#roadmap)
- [Asset Credits](#asset-credits)

---

## Overview & World Showcase

**SECTOR ZERO** pairs nearest-neighbor 2D pixel-art characters (`AnimatedSprite3D` with custom GPU palette swapping and harmonized rim lighting) with deep, multi-layered 3D environments rendered on **Godot 4.3's Vulkan `Forward+` pipeline**. Every district features physically based materials, real-time Screen-Space Reflections (`SSR`), `SSAO`/`SSIL`, ACES tonemapping, directional shadows, volumetric fog, and layered GPU weather.

### The 4 Interconnected Worlds

| World / Scene | Campaign Arc | Atmosphere & Signature Landmarks |
| :--- | :--- | :--- |
| **Sector 04 & Last Harvest Fringe** ([`scenes/main.tscn`](scenes/main.tscn)) | **Act 1** — *Protocol Blackout* | Continuous multi-biome corridor spanning **District 00** (*Last Harvest Fringe* golden sunset wheat homestead & windmill), **District 01** (*Rooftop Safehouse* build hub), **District 02** (*Neon Rain Alley* & Fixer Kael's turf), **District 03** (*Night Market Strip*, Sora's gear & Dr. Mara's Clinic), **District 04** (*Industrial Cargo Yard* & *Abandoned T-Mart Mall*), **District 05** (*Transit Boss Plaza*), and *Underground Industrial Bunker* tunnels. |
| **Port Sector 07 — Container Harbor** ([`scenes/district_07.tscn`](scenes/district_07.tscn)) | **Act 2** — *The Blackout Corridor* | Sunlit coastal freight terminal featuring climbable 6–7 story golden gantry cranes, Spider-Man-style pendulum crane-hook grapple swinging, stacked corrugated containers, moored deep-water cargo ships, turquoise harbor ocean, a soaring cable-stayed suspension bridge, **Lazarus Siphon Relays**, **Exo-Commander Varken**, and **Spire Lift A3**. |
| **Cloudhaven Sanctuary** ([`scenes/eden_sanctuary.tscn`](scenes/eden_sanctuary.tscn)) | **Side Arc** — *Echoes of Eden* | Hidden twilight sky-city above the clouds reached via the Western Outskirts Torii Sky-Gate — featuring machiya townhouses, glowing chochin lanterns, a vermilion drum bridge over a reflective canal, cascading waterfalls with flying spirit koi, Cloud-Market & Sky-Bathhouse, Senbon-Torii Spirit Pond, Celestial Dojo, and the 7-Tier Pagoda & Sakura Sky-Tree Summit. |
| **Syndicate Spire & Bio-Lab** ([`scenes/syndicate_spire.tscn`](scenes/syndicate_spire.tscn)) | **Act 3** — *Protocol Zero* | Vertical corporate megastructure towering over the megacity: Panoramic Sky-Lift Atrium, Project Lazarus Bio-Lab, Neural Server Spire & Sky-Bridge, Director's Observation Gallery, and the molten **Crimson Reactor Core** showdown against **Director Vex // Lazarus Prime**. |

### Live `Forward+` Gallery

All screenshots below are captured live in-engine on Godot 4.3 `Forward+` at `1280×720`:

| | |
| :---: | :---: |
| <img src="docs/screenshots/main_menu.png" alt="Main Menu — Live District 01 Rain Backdrop" width="100%" /><br /><sub><strong>Main Menu</strong> — Live 3D District 01 PBR rain alley with volumetric fog, mouse parallax, and persistent settings</sub> | <img src="docs/screenshots/district_01_alley.png" alt="District 01 / 02 Neon Rain Alley" width="100%" /><br /><sub><strong>Neon Rain Alley (Sector 04)</strong> — Wet-asphalt SSR puddle reflections, street lamps, hanging lanterns, and layered rain</sub> |
| <img src="docs/screenshots/outskirts_farm.png" alt="Last Harvest Fringe — Golden Sunset Farm & Wheat Field" width="100%" /><br /><sub><strong>Last Harvest Fringe (District 00)</strong> — Golden-hour homestead barn, grain silo, rotating windmill, and interactive swaying wheat</sub> | <img src="docs/screenshots/district_07_harbor.png" alt="Port Sector 07 — Container Harbor" width="100%" /><br /><sub><strong>Port Sector 07 Harbor</strong> — Gantry cranes, moored container cargo ship, cable-stayed suspension bridge, and turquoise coastal water</sub> |
| <img src="docs/screenshots/cloudhaven.png" alt="Cloudhaven Sanctuary — Canal, Drum Bridge & Lanterns" width="100%" /><br /><sub><strong>Cloudhaven Sanctuary</strong> — Vermilion drum bridge over reflective canal, twilight sakura canopies, waterfall, and glowing shoji lanterns</sub> | <img src="docs/screenshots/syndicate_spire.png" alt="Syndicate Spire — Panoramic Sky-Lift Atrium" width="100%" /><br /><sub><strong>Syndicate Spire</strong> — Vertical cyberpunk skyline vista through panoramic glass, glossy anodized deck, and Director Vex holo-projection</sub> |

---

## Key Features & Gameplay Systems

- **Tactical Rhythm Combat (`CombatComponent`, `CombatFXManager`)**:
  - **3-Hit Melee Combo** (`18 / 22 / 32` base damage) with close-range magnetic lunge, hit-stop (`0.045s` / `0.075s`), slash arcs (`SlashArcVFX`), instanced impact sparks (`CombatImpactVFX`), and trauma camera shake.
  - **Telegraphed Counter-Parry & Dive-Dodge**: Read **Gold 3-bolt** telegraphs to Counter-Parry (`0.34s` window, staggers for `2.3s` with `1.45×` follow-up bonus) and **Red 3-bolt** unblockable attacks to Dive-Dodge with invulnerability frames (`0.28s` i-frames) and afterimages.
  - **Charged Sidearm & Point-Blank Finisher**: Build sidearm charge via melee, parries, and dodges to fire a ranged blast (`55` dmg) or a devastating Point-Blank Finisher (`90` dmg within `2.65m`).
  - **Enemy & Boss Roster**: 6 enforcer archetypes (`EnemyEnforcer`), aerial EMP-hackable Security Drones (`EnemyDrone`), Cloudhaven Tengu duelists, and multi-phase bosses (`EnemyBoss`) including *Sector Juggernaut*, *Chrome Warden*, *Exo-Commander Varken*, and *Director Vex // Lazarus Prime*.
- **2.5D Movement, Ladders & Pendulum Crane Swinging (`Player3D`, `Ladder3D`)**:
  - Walk horizontally (`X`) and step across depth lanes (`Z` from `-1.75` to `+1.05`), jump with variable height, coyote time, and jump buffering, slide dumpsters (`InteractableProp`), and climb fire escapes, wall ladders, sewer hatches, and exterior crane ladders.
  - **Harbor Pendulum Grapple-Swing**: Latch onto elevated Port Sector 07 crane hooks (`F` / `RMB` / mid-air `Space`), pump momentum with `A`/`D`, launch across sky-booms with forgiving boom-lip mantling, and track targets via a world-space HUD lock-on reticle.
- **Recruitable Combat Companion (`Companion3D`)**:
  - Recruit **Kairo** with session-scoped Follow/Stay control (`[E]` anytime toggle), grounded inertia locomotion, flanking 2-hit combos, and an on-demand **Blitz Disruptor Dash** (`C`, `10s` cooldown) that breaks enemy guard and staggers targets.
- **Wingman RAM Hacking & Power Grid Nodes (`HackableComponent`, `InteractableProp`, `SafehousePad`)**:
  - Spend regenerating RAM (`Q`) to override laser security gantries, sweeping searchlights, underground junction boxes, Syndicate surveillance relays, Bio-Lab overrides, and stun drones.
  - Sabotage armored **Lazarus Siphon Relays** (`PropKind.SIPHON_RELAY`) across Port Sector 07 to break the high-voltage lockout on Spire Lift A3, and construct 4 persistent Rooftop Safehouse rigs (**Power Generator**, **Tactical Workbench**, **Ripperdoc Rig**, **Floodlight Turret**).
- **NPCs, Quests, Waypoints & Dialogue (`QuestManager`, `DialogueDatabase`, `DialogueUI`, `GameHUD`)**:
  - Full 3-Act campaign plus 3 multi-step side arcs (*Highway Salvage*, *Signal Jammer*, *Echoes of Eden*) with live top-right objective tracking, dynamic edge waypoints, lore terminals, and typewriter dialogue featuring **Fixer Kael**, **Dr. Mara**, **Vendor Sora**, **Old Vance**, **Silas**, **Homesteader Mara**, **Chief Rourke**, **Broker Nyx**, **Dr. Elena Vance**, and **Archivist Lyra**.
- **Cross-Scene Metro Fast-Travel (`ZoneManager`, `MetroUI`)**:
  - Threaded background scene loading (`ResourceLoader.load_threaded_request`) with smooth screen fades, spawn marker handoffs, and replayable Bounty Waves across Sector 04 stops, Port Sector 07, and Syndicate Spire.
- **Dynamic 4-Bus Audio & Procedural Synth SFX (`AudioManager`, `ZoneManager`)**:
  - Manages `Master` (with Limiter), `Music` (with Pause/Dialogue Low-Pass ducking), `Ambience`, and `SFX` buses with persistent settings (`user://sector_zero_audio.cfg`).
  - Dual-deck music crossfading (`1.8s`), automatic Boss Music override, context-aware environmental ambience (`city_rain`, `underground_hum`, `spire_facility`, `eden_nature`), Doppler Metro train pass-by rumbles, surface-aware footsteps, interactive golden wheat rustle, and runtime-synthesized procedural WAV cues (grapple latch, swing whoosh, Metro arrival chime, Sanctuary chime, and dialogue voice blips).
- **Main Menu, Archetypes & Persistent Saves (`MainMenuScene`, `SaveManager`, `WardrobeUI`)**:
  - Dedicated PC `Forward+` Main Menu (`scenes/main_menu.tscn`) with Continue, New Game (overwrite confirmation), Settings (`user://settings.cfg` — Master/Music/SFX volumes, Fullscreen, VSync), and Quit flows.
  - Live switching between two playable archetypes (**VEX** & **ARTHUR**) with 16 coat presets, 11 hair/hat presets, trim & cyber-glow accents, and an optional companion mini-drone, saved cleanly to `user://sector_zero_save.json` (with `--isolated-save` and `--save-path=<path>` overrides for safe testing).

---

## Technical Architecture & Custom Shaders

### Tech Stack

- **Engine & Renderer**: Godot `4.3` (`Forward+` Vulkan primary PC renderer with `SSR`, `SSAO`, `SSIL`, Volumetric Fog, ACES tonemapping; `gl_compatibility` mobile fallback configured in `project.godot`).
- **Gameplay & Architecture**: Modular GDScript autoloads (`GameState`, `QuestManager`, `ZoneManager`, `TutorialManager`, `SaveManager`, `AudioManager`, `CombatFXManager`, `MobileRuntimeProfile`, `MobileControls`) + entity components (`CombatComponent`, `HealthComponent`, `HackableComponent`).
- **Custom Shaders**: **43** hand-authored `.gdshader` files in [`shaders/`](shaders/) covering spatial PBR materials, atmospheric skies, water/ocean surfaces, foliage wind/parting, holograms, and nearest-neighbor sprite palette swapping.
- **3D & Asset Tooling**: **28** `.glb` 3D architectural/prop/harbor vehicle models under [`assets/models/`](assets/models/), Python asset/sprite/audio/Blender CLI generators in [`tools/`](tools/) (plus early prototype scaffolding in [`build_project_files.py`](build_project_files.py)), and Zsh/Bash + ADB workflows for Android deployment (`export_presets.cfg`).

### Notable Custom Shaders (`shaders/`)

| Category | Key `.gdshader` Files | Visual Role |
| :--- | :--- | :--- |
| **Sector 04 & Outskirts** | `wet_asphalt.gdshader`, `weathered_wall.gdshader`, `pbr_outskirts_ground.gdshader`, `outskirts_wheat_sway.gdshader`, `noir_sky.gdshader`, `skyline_tower.gdshader`, `volumetric_beam.gdshader`, `recessed_window_interior.gdshader` | World-space wet asphalt & concrete with smooth SSR puddle roughness masks (`0.05` puddles → `0.72` damp tarmac), triplanar weathered brick/concrete/metal with rain grime, anti-tiling farmland ground, real-time player/companion wheat parting, multi-biome sky dome, and soft Fresnel volumetric light cones. |
| **Characters & VFX** | `pixel_palette_swap.gdshader`, `ground_light_pool.gdshader`, `holo_billboard.gdshader`, `foliage_sway.gdshader` | Nearest-neighbor live GPU palette remapping for VEX & ARTHUR with capped diffuse irradiance and rim lighting, dual-lobe wet-street headlight pools, and holographic billboards. |
| **Port Sector 07 Harbor** | `d07_harbor_ocean.gdshader`, `d07_harbor_sky.gdshader`, `d07_harbor_crane_metal.gdshader`, `d07_harbor_container.gdshader`, `d07_bridge_steel.gdshader`, `d07_harbor_ship_hull.gdshader`, `d07_skyline_city.gdshader`, `d07_water_foam.gdshader` | Dual scrolling NormalMap turquoise harbor ocean, Rayleigh/Mie coastal sky with billowing cumulus clouds, weathered ochre gantry crane PBR, metric corrugated shipping containers, sunlit white-concrete cable-stayed bridge, triplanar ship hulls, and aerial-perspective coastal skyline facades. |
| **Cloudhaven Sanctuary** | `sanctuary_anime_water.gdshader`, `sanctuary_water.gdshader`, `sanctuary_cloud_sea.gdshader`, `sanctuary_stone.gdshader`, `sanctuary_wood_shoji.gdshader`, `sanctuary_kawara_roof.gdshader`, `sanctuary_foliage.gdshader` | Shimmering canal/pond/waterfall water with SSR glints, twilight sea of clouds, damp Kyoto basalt flagstones, charred cedar & luminous shoji screens, glazed ceramic kawara roof tiles, and pixel-PBR sakura/maple canopies. |
| **Syndicate Spire** | `spire_bulkhead.gdshader`, `spire_metal_floor.gdshader`, `spire_hologram_glass.gdshader`, `spire_plasma_core.gdshader`, `spire_reactor_armor.gdshader` | Beveled gunmetal titanium bulkheads, glossy dark anodized decks with optical circuit lanes, Fresnel holographic glass, domain-warped molten crimson-amber plasma reactor column, and obsidian heat-shield armor. |

### Performance Engineering

Built-in CPU & GPU optimizations engineered across the codebase with zero visual regressions on PC `Forward+`:

- **Off-Screen Animation & Process Culling**: `DistrictBuilder` and `District07Builder` distance-cull animated lights, fans, traffic, radars, and rotating props beyond `ANIM_CULL_DIST_X = 65.0`; `SkylineBackdropBuilder` culls aviation beacons beyond `BEACON_CULL_DIST_X = 65.0`; `NPCContact` skips patrol processing beyond `PROCESS_CULL_DIST_X = 40.0`.
- **Enemy Distance Sleep**: `EnemyBase` automatically enters distance sleep when further than `ENEMY_SLEEP_DISTANCE_X = 45.0` from the player and wakes immediately upon approach or taking damage.
- **Static Prop Physics Deactivation**: `InteractableProp._update_physics_process_state()` disables `_physics_process` on stationary props and distant salvage nodes until interacted with or actively pushed.
- **HUD & Shader Dirty-Checking**: `GameHUD` dirty-checks waypoint text, direction, size, and position before mutating UI layout and throttles world scans (`HUD_SCAN_INTERVAL_SEC = 0.09`), while `DistrictBuilder` dirty-checks player/companion position, velocity, and wake uniforms before pushing updates to wheat shader materials.
- **`MultiMeshInstance3D` Instancing & Batching**: Chunked golden wheat/wildflower/shrub `MultiMeshInstance3D` batches in `DistrictBuilder`, static harbor prop & ship-local `MultiMeshInstance3D` batching in `District07Builder`, and instanced spark particles in `CombatImpactVFX`.
- **Isolated Desktop vs. Mobile Runtime Profile**: `MobileRuntimeProfile` exits immediately on desktop PC (zero mutations, 100% `Forward+` parity), while on Android/iOS (or `--simulate-mobile-profile`) it enables 10 Hz camera-distance off-screen light/particle/actor/chunk culling, incremental sky radiance baking, and ~720p 3D render scaling.

### Project Directory Tree

```text
.
├── project.godot                # Godot 4.3 Forward+ config, InputMap, autoloads & physics layers
├── default_bus_layout.tres      # 4-bus audio mix (Master, Music, Ambience, SFX)
├── export_presets.cfg           # Android (Galaxy A54 arm64) export preset
├── build_project_files.py       # Early prototype scaffolding script
├── scenes/
│   ├── main_menu.tscn           # Live Forward+ 3D District 01 Main Menu entry scene
│   ├── main.tscn                # Act 1: Sector 04 (Districts 00–05, Bunkers, Clinic, T-Mart)
│   ├── district_07.tscn         # Act 2: Port Sector 07 Container Harbor
│   ├── eden_sanctuary.tscn      # Side Arc: Cloudhaven Sanctuary Sky-City
│   ├── syndicate_spire.tscn     # Act 3: Syndicate Spire & Lazarus Bio-Lab
│   └── ui/
│       └── mobile_controls.tscn # Touch controls overlay autoload (mobile only)
├── shaders/                     # 43 custom GLSL spatial & sky shaders (.gdshader)
├── src/
│   ├── components/              # CombatComponent, HealthComponent, HackableComponent
│   ├── core/                    # GameState, QuestManager, ZoneManager, SaveManager, AudioManager,
│   │                            # CombatFXManager, DialogueDatabase, PixelArtFactory,
│   │                            # TutorialManager, MobileRuntimeProfile, MobileStaticBatcher
│   ├── entities/
│   │   ├── companion/           # Companion3D (Kairo AI & Blitz Assist)
│   │   ├── enemies/             # EnemyBase, EnemyEnforcer, EnemyDrone, EnemyBoss
│   │   ├── npcs/                # NPCContact, BackgroundCitizen
│   │   └── player/              # Player3D, CameraRig3D
│   ├── ui/                      # MainMenuScene, GameHUD, WingmanPDAUI, DialogueUI, MetroUI,
│   │                            # SafehouseUI, WardrobeUI, PauseMenuUI, EndingOverlayUI,
│   │                            # ControlsGuidePanel, CustomizePanel, MobileControlsLayer, ShadowUITheme
│   ├── vfx/                     # CombatImpactVFX, SlashArcVFX
│   └── world/                   # DistrictBuilder, District07Builder/Dressing/HarborVista,
│                                # EdenSanctuaryBuilder, SyndicateSpireBuilder, BiomeMoodController,
│                                # SkylineBackdropBuilder, InteractableProp, Ladder3D, LootPickup,
│                                # SafehousePad, CloudhavenCreature, VfxFactory
├── assets/
│   ├── audio/                   # Synthesized/mastered music, ambience & SFX WAV banks
│   ├── fonts/                   # ChakraPetch, Silkscreen, VT323 TTF fonts
│   ├── models/                  # 28 Blender/harbor .glb 3D models & PBR vehicle maps
│   ├── packs/                   # Extracted pixel-art packs & manifest.json
│   ├── sprites/                 # Arthur, companion, factions, NPCs, Outskirts, Cloudhaven & VFX
│   ├── textures/                # District 07, Harbor PBR/Skyline, Cloudhaven & Spire textures
│   ├── textures_pbr/            # AmbientCG Asphalt019, Concrete034, Ground037 PBR maps
│   ├── themes/                  # cyber_pixel_theme.tres
│   └── ui/                      # Shadow UI assets
├── docs/
│   ├── banner.svg               # Vector title banner
│   └── screenshots/             # Live Forward+ 1280×720 zone screenshots
└── tools/                       # Python scripts for assets, fonts, sprites, audio & Blender GLB generation
```

---

## Controls (PC Keyboard & Mouse)

All bindings below reflect the live `InputMap` in [`project.godot`](project.godot) and handlers in [`player_3d.gd`](src/entities/player/player_3d.gd), [`controls_guide_panel.gd`](src/ui/controls_guide_panel.gd), [`dialogue_ui.gd`](src/ui/dialogue_ui.gd), and [`hud.gd`](src/ui/hud.gd):

| Input | Action |
| :--- | :--- |
| `A` / `D` or `←` / `→` | Move horizontally (and pump pendulum momentum while grapple-swinging) |
| `W` / `S` or `↑` / `↓` | Shift depth lane (`Z`), climb ladders / fire escapes / sewer hatches, navigate menus |
| `Space` | Jump (variable height, coyote time & jump buffer) · Hold mid-air near crane hooks to grapple-swing |
| `LMB` / `J` | 3-Hit Melee Combo with automatic close-range magnetic lunge (`+20%` Sidearm charge) |
| `RMB` / `K` | Counter-Parry Gold 3-bolt telegraphed strikes (`+40%` Sidearm charge) |
| `Shift` / `L` | Action Dive-Dodge with i-frames against Red 3-bolt unblockable strikes (`+35%` Sidearm charge) |
| `F` / `MMB` | Fire Charged Sidearm (`100%`) / Point-Blank Finisher within `2.65m` |
| `F` / `RMB` / Air `Space` | Grapple-Swing — Latch onto Port Sector 07 harbor crane hooks and launch across booms |
| `C` | Companion Assist (**Kairo** Blitz Disruptor Dash — breaks guard & staggers, `10s` CD) |
| `E` | Interact — Talk to NPCs, doors/portals, Safehouse build pads, Metro terminals, Wardrobe, push dumpsters (`E + A/D`) |
| `Q` | Wingman RAM Hack — Override security gates, searchlights, relays, junctions & EMP-stun drones |
| `V` | Cycle Camera Framing (`Close` / `Cinematic Default` / `Wide`) |
| `Tab` | Toggle **Wingman PDA** (`Objectives`, `Intel/Lore`, `Inventory`, `Upgrades`, `Customize`, `Guide`) |
| `1`–`5` / `Enter` | Select dialogue choices during NPC conversations |
| `Esc` | Tactical Pause Menu / Back |
| `F3` | Toggle Debug Telemetry Overlay (FPS, Coordinates, District, Time Scale) |
| `F4` | Toggle God Mode |

---

## Getting Started & Running Locally

### Requirements

- **Godot 4.3+** (Standard edition with Vulkan `Forward+` GPU support)
- Linux or Windows desktop with Vulkan 1.2+ drivers (Android `arm64` export preset also included in `export_presets.cfg`)

### Run via Godot Editor

1. Clone this repository and open [`project.godot`](project.godot) in the **Godot 4.3+** Project Manager.
2. Press **F5** to boot directly into [`scenes/main_menu.tscn`](scenes/main_menu.tscn) on `Forward+`.

### Run via Command Line (PC `Forward+`)

```bash
# Launch with an isolated test save (leaves user://sector_zero_save.json untouched)
godot --path . --rendering-method forward_plus -- --isolated-save

# Launch normally with your live campaign save
godot --path . --rendering-method forward_plus

# Headless asset import & project verification check
godot --headless --path . --import --quit
```

### Optional Asset & Audio Generation Toolchain

All compiled sprites, fonts, audio banks, and `.glb` models are committed in the repository. To regenerate assets locally (`python3` + Pillow, and Blender for `.glb` kits):

```bash
python3 tools/fetch_assets.py
python3 tools/fetch_fonts.py
python3 tools/generate_sector_zero_audio.py
blender --background --python tools/generate_blender_assets.py
```

---

## Roadmap

### Completed Milestones
- [x] **Act 1 (`scenes/main.tscn`)**: Complete Sector 04 corridor (Districts 00–05, Last Harvest Fringe wheat farmland, Rooftop Safehouse construction hub, Underground Bunker, Dr. Mara's Clinic, Abandoned T-Mart Mall).
- [x] **Act 2 (`scenes/district_07.tscn`)**: Port Sector 07 Container Harbor with coastal PBR, climbable gantry cranes, pendulum grapple-swinging, Siphon Relays, and Exo-Commander Varken boss fight.
- [x] **Act 3 (`scenes/syndicate_spire.tscn`)**: Syndicate Spire & Bio-Lab with 5 sub-zones, Director Vex boss battle, and Protocol Zero finale overlay.
- [x] **Side Arc (`scenes/eden_sanctuary.tscn`)**: Cloudhaven Sanctuary twilight sky-city, folklore creatures, Tengu duelists, and *Echoes of Eden* questline.
- [x] **Core Systems & Optimization**: Recruitable companion (Kairo), 4-bus dynamic `AudioManager`, 43 custom GLSL shaders, CPU/physics hotspot optimizations, and live 3D `Forward+` Main Menu.

### Upcoming Polish
- [ ] **Main Menu & Intro Polish**: Title sequence audio mastering, animated camera transitions, and extended settings options.
- [ ] **Custom Game Icon & Branding**: High-resolution desktop/launcher icon set and OS window metadata.
- [ ] **PC Release Builds**: Packaged & signed **Linux** and **Windows** `Forward+` export presets and release artifacts.
- [ ] **Mobile Optimization Pass**: Dedicated Android `gl_compatibility` / `Mobile` shader & thermal profiling pass for sustained 60 FPS on mid-range GPUs.

---

## Asset Credits

- **Pixel Art Packs**: OpenGameArt CC0 (*Warped City* & *Cyberpunk Street Environment* by ansimuz) and [CraftPix Free Assets](https://craftpix.net/file-licenses/) (*Cyberpunk Sprites*, *Bosses*, *City Enemies*, *Industrial Zone*, *Sci-Fi Antagonists*, *Townspeople Cyberpunk*).
- **PBR Surface Textures**: AmbientCG (`Asphalt019`, `Concrete034`, `Ground037`, `DiamondPlate001`, `CorrugatedSteel008C/009`, `PaintedMetal001/004`, facade packs).
- **Typography**: Google Fonts (`Chakra Petch`, `Silkscreen`, `VT323`).
- **Custom 3D Models, Shaders, Audio & Procedural Sprites**: Authored in-repo with Godot 4.3 GDScript, GLSL, Blender Python CLI, and Python audio/sprite tools (`tools/`).
