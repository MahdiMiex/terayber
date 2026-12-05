<div align="center">

<img src="docs/banner.svg" alt="SECTOR ZERO — 2.5D Cyberpunk Action-RPG" width="100%" />

<br />

**English** · [🇮🇷 فارسی](README.fa.md) · [🇨🇳 简体中文](README.zh.md) · [🇯🇵 日本語](README.ja.md) · [🇫🇷 Français](README.fr.md) · [🇪🇸 Español](README.es.md)

<br />

![Godot 4.3+](https://img.shields.io/badge/Godot-4.3%2B%20Forward%2B-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/Code-GDScript-4ecdc4?style=for-the-badge)
![GLSL Shaders](https://img.shields.io/badge/Shaders-10%20Custom%20GLSL-ffae52?style=for-the-badge)
![Blender GLB](https://img.shields.io/badge/3D%20Kit-12%20Blender%20GLB-ff4fd8?style=for-the-badge&logo=blender&logoColor=white)
![6 Languages](https://img.shields.io/badge/Docs-6%20Languages-9fd8e8?style=for-the-badge)

<p>
  <strong>SECTOR ZERO</strong> (<code>terayber</code>) is a rainy 2.5D Cyber-Noir Action-RPG &amp; Metroidvania prototype built in <strong>Godot 4.3 (Forward+)</strong> — blending nearest-neighbor pixel-art characters with true 3D city depth, SSR wet asphalt, volumetric lighting, tactical parry/dodge combat, and live GPU palette customization.
</p>

</div>

---

## Table of Contents

- [Overview & Visual Identity](#overview--visual-identity)
- [Core Gameplay & Combat](#core-gameplay--combat)
- [World Districts & Dynamic Biomes](#world-districts--dynamic-biomes)
- [Playable Archetypes & Customization](#playable-archetypes--customization)
- [Enemies, Bosses & NPCs](#enemies-bosses--npcs)
- [Controls](#controls)
- [Rendering, Shaders & 3D Asset Pipeline](#rendering-shaders--3d-asset-pipeline)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Asset Credits](#asset-credits)

---

## Overview & Visual Identity

**SECTOR ZERO** combines handcrafted 2D pixel-art animation strips (`AnimatedSprite3D` with `TEXTURE_FILTER_NEAREST`) and procedural Blender `.glb` 3D architecture inside a continuous multi-layered city corridor:

- **True 2.5D Depth**: Walk horizontally (`X`) and step across sidewalk/street depth lanes (`Z` from `-1.75` to `1.05`), climb fire escapes, wall ladders, and underground sewer hatches (`Ladder3D`), and traverse multi-story interiors.
- **Noir Atmosphere**: Real-time Screen-Space Reflections (`SSR`), Screen-Space Ambient Occlusion (`SSAO`), Indirect Lighting (`SSIL`), ACES tonemapping, wind-slanted GPU rain streaks, asphalt splash rings, volumetric fog, and soft smoke particles (`VfxFactory`).
- **6-Layer Parallax City**: Foreground silhouettes, playable street & elevated catwalks, recessed shopfront interiors, midground promenade citizens & street food carts, hovering/underpass traffic & monorail viaducts, and distant hazy skyscrapers.

---

## Core Gameplay & Combat

Built around an Arkham-inspired tactical combat loop in [`CombatComponent`](src/components/combat_component.gd):

| Mechanic | Trigger | Details |
| :--- | :--- | :--- |
| **3-Hit Melee Combo** | `LMB` / `J` | Deals `18 / 22 / 32` base damage (`+10` Weapon Mk.II, `+5` Sora Rifling), `+20%` Sidearm energy per hit, hit-stop & impact sparks |
| **Parry Counter** | `RMB` / `K` | Counters **Yellow** telegraphed strikes (`0.34s` window, `+35%` with Synaptic Parry Amp), stuns for `2.3s` (`1.45×` crit bonus), `+40%` Sidearm energy |
| **Dodge Roll (i-Frames)** | `Shift` / `L` | Evades **Red** unblockable strikes (`0.32s` i-frames, `-25%` cooldown with Kerenzikov Reflexes), spawns afterimages, `+35%` Sidearm energy |
| **Charged Sidearm / Finisher** | `F` / `MMB` | Fires at `100%` energy for `55` base ranged damage (up to `14m`) or `90` base damage **Point-Blank Finisher** within `2.65m` |
| **Wingman RAM Hacking** | `Q` | Spends regenerating RAM to override Laser Gantries, sweeping Searchlights, Underground Junction Boxes, or EMP-stun Drones (`4.0s`) |
| **Onboarding Slow-Mo** | Automatic | One-time slow-motion tactical prompts appear on your first Yellow (parry) and Red (dodge) enemy telegraphs |

### Safehouse Construction & Progression

On the **Rooftop Safehouse** (`District 01`), players gather **Scrap**, **Data Chips**, **Power Cells**, and **Med-Stims** to build 4 persistent hub rigs and craft upgrades:

- **Power Generator** (`10 Scrap, 1 Power Cell`) — Restores rooftop power grid and warm work lights.
- **Tactical Workbench** (`15 Scrap`) — Unlocks crafting **Weapon Upgrade Mk.II** and field **Med-Stims**.
- **Ripperdoc Rig** (`20 Scrap, 2 Data Chips`) — Relocates **Dr. Mara** to the rooftop and grants `+25 Max HP` & `+1 RAM`.
- **Floodlight Turret** (`15 Scrap, 1 Data Chip`) — Illuminates the rooftop perimeter approach.

---

## World Districts & Dynamic Biomes

[`BiomeMoodController`](src/world/biome_mood_controller.gd) smoothly interpolates sky gradients, fog density, directional sun/moon angles, and horizon haze across **5 atmospheric profiles** (`outskirts`, `city`, `bunker`, `tmart`, `clinic`) as you explore **7 interconnected zones** (`GameState.DISTRICTS`) and underground maintenance tunnels:

| Zone ID | Title | Biome Mood | Key Landmarks & Encounters |
| :--- | :--- | :--- | :--- |
| `outskirts` | **District 00 — Golden-Hour Outskirts** | Sunset Outskirts | Highway approach, camper camp, scrub pines, swaying grass, Silas (`Metro Stop`) |
| `safehouse` | **District 01 — Rooftop Safehouse** | Rainy City | Elevated staging hub, Wardrobe Mirror, 4 buildable stations (`Metro Stop`) |
| `alley` | **District 02 — Neon Rain Alley** | Rainy City | Fixer Kael (*Blackout Protocol*), pushable dumpsters, fire escapes, security gates |
| `market` | **District 03 — Night Market Strip** | Rainy City | Ramen stalls, hanging lanterns, Vendor Sora, Dr. Mara's Clinic entrance (`Metro Stop`) |
| `cargo` | **District 04 — Industrial Cargo Yard** | Rainy City | Highway underpass, Old Vance, shipping containers, laser gantries, T-Mart portal (`Metro Stop`) |
| `plaza` | **District 05 — Transit Overpass & Boss Plaza** | Rainy City | Metro Line 04 bulkhead, **Sector Juggernaut** boss, replayable Bounty Waves (`Metro Stop`) |
| `tmart` | **Interior — Abandoned T-Mart Mall** | T-Mart Atrium | Multi-story collapsed retail interior, mezzanine combat, **Chrome Warden** boss |
| `sewers` / `clinic` | **Sub-Metro Sewers & Backroom Clinic** | Bunker / Clinic | Underground maintenance tunnels linking Districts 2–4 & Dr. Mara's cyberware clinic |

> **Metro Fast-Travel**: Unlock stations across `outskirts`, `safehouse`, `market`, `cargo`, and `plaza` via `MetroUI` to fast-travel or deploy replayable **Bounty Waves**.

---

## Playable Archetypes & Customization

Switch protagonists, outfits, and cyberware glow live in the **Main Menu**, **Rooftop Wardrobe Mirror**, or **Wingman PDA (`Tab`)** — persisted automatically by [`SaveManager`](src/core/save_manager.gd) to `user://sector_zero_save.json`:

- **Two Playable Archetypes**:
  - **VEX** — *Cyber-Runner* (Cyan default accent)
  - **ARTHUR** — *Outlaw Drifter* (RDR2-inspired cyber-drifter with custom 16-bit sprites in `assets/sprites/arthur/`)
- **Live GPU Palette Swapping** ([`pixel_palette_swap.gdshader`](shaders/pixel_palette_swap.gdshader)):
  - **11 Coat / Jacket Palettes** (9 starter + 2 unlockable via Sora: *Hologram Gold*, *Cobalt Synth*)
  - **11 Hat / Hair Palettes** (9 starter + 2 unlockable via Sora: *Plasma Pink*, *Acid Emerald*)
  - **6 Trim Palettes** (*Worn Leather*, *Carbon Slate*, *Outlaw Crimson*, *Synth Lavender*, *Hazard Amber*, *Neon Crimson*)
  - **4 Cyber-Glow Accents** (*Cyan*, *Amber*, *Magenta*, *Emerald*) + toggleable **Companion Mini-Drone**

---

## Enemies, Bosses & NPCs

### Combat Roster

- **6 Ground Enforcer Archetypes** ([`EnemyEnforcer`](src/entities/enemies/enemy_enforcer.gd)):
  `bat_brawler`, `skater_dasher`, `pistol_gunner`, `heavy_trooper`, `cyber_rifler`, and `blade_dasher` — each with distinct HP, speed, melee/dash/ranged behavior, and Yellow/Red attack telegraphs.
- **Hovering Security Drone** ([`EnemyDrone`](src/entities/enemies/enemy_drone.gd)): Aerial patrol firing Red unblockable laser bursts; hackable via `Q` for a `4.0s` EMP stun.
- **2 Multi-Phase Bosses** ([`EnemyBoss`](src/entities/enemies/enemy_boss.gd)):
  1. **Sector Juggernaut** (*District 05 Overpass Plaza*, `260 HP`) — Alternates parryable cleaves and unblockable charge/shockwave slams; calls reinforcements at `60% HP`.
  2. **Chrome Warden // T-Mart** (*T-Mart Mall Atrium*, `290 HP`) — Cycles 3-orb laser bursts, unblockable radial shockwaves, and dash cleaves; calls reinforcements at `55% HP`.

### Named Contacts & RPG Dialogue

[`DialogueUI`](src/ui/dialogue_ui.gd) & [`DialogueDatabase`](src/core/dialogue_database.gd) deliver typewriter dialogue with procedural retro voice-blip synth and keyboard/mouse choices (`1–4` or `Up/Down + Enter`):

- **Kael** (*Sector Zero Fixer*) — Assigns the *Blackout Protocol* mission in District 02.
- **Sora** (*Night Market Vendor*) — Trades Med-Stims, Overclock Cell (`+1 Max RAM`), High-Caliber Rifling (`+15 Gun / +5 Melee`), and unlockable palettes.
- **Dr. Mara** (*Ripperdoc*) — Heals vitals and installs **Subdermal Plating** (`+30 Max HP`), **Kerenzikov Reflexes** (`-25% Dodge Cooldown`), and **Synaptic Parry Amp** (`+35% Parry Window`).
- **Old Vance** (*Underpass Scavenger*) — Quest giver in District 04 (*Power Core* salvage mission).
- **Silas** (*Highway Drifter*) & **Ambient Citizens** — Populate streets, stalls, and promenades across 14 NPC sprite archetypes.

---

## Controls

| Input | Action |
| :--- | :--- |
| `A` / `D` or `Left` / `Right` | Move horizontally |
| `W` / `S` or `Up` / `Down` | Step depth (`Z`) & climb ladders / fire escapes / sewer hatches |
| `Space` | Jump (variable height, coyote time & jump buffer) |
| `Left Click` / `J` | 3-Hit Melee Combo (`+20%` Sidearm energy per hit) |
| `Right Click` / `K` | Parry Yellow telegraphed attacks (`+40%` Sidearm energy) |
| `Shift` / `L` | Dodge Roll with i-frames (`+35%` Sidearm energy vs Red attacks) |
| `F` / `Middle Click` | Fire Charged Sidearm / Point-Blank Finisher |
| `E` | Interact / Talk / Shop / Wardrobe / Metro / Push Dumpster (`E + A/D`) |
| `Q` | Wingman RAM Hack (Gates, Searchlights, Junctions, Drones) |
| `V` | Cycle Camera Framing (`Close` / `Cinematic Default` / `Wide`) |
| `Tab` | Toggle **Wingman PDA** (`Objectives`, `Lore Logs`, `Inventory`, `Upgrades`, `Customize`, `Controls`) |
| `Esc` | Tactical Pause Menu |
| `F3` | Toggle Debug Telemetry Overlay (FPS, Coordinates, District, Time Scale) |
| `F4` | Toggle God Mode |

---

## Rendering, Shaders & 3D Asset Pipeline

### 10 Custom GLSL Shaders (`shaders/`)

| Shader | Purpose |
| :--- | :--- |
| `noir_sky.gdshader` | Multi-biome atmospheric sky dome with smog gradients, sun glow & searchlight cones |
| `wet_asphalt.gdshader` | World-space PBR wet asphalt (`Asphalt019`) & concrete (`Concrete034`) with smooth SSR puddle masks |
| `pbr_outskirts_ground.gdshader` | Dual-scale anti-tiling PBR ground shader (`Ground037`) for Golden-Hour Outskirts |
| `weathered_wall.gdshader` | Triplanar procedural architecture (concrete panels, brick, ribbed metal, sewer walls, rain grime & wetness) |
| `skyline_tower.gdshader` | Mid-rise & distant 3D skyline towers with sparse lit windows and depth-based fog haze |
| `recessed_window_interior.gdshader` | Recessed room interiors with venetian blinds, curtains, and furniture silhouettes |
| `pixel_palette_swap.gdshader` | Nearest-neighbor sprite palette swapping with capped diffuse irradiance and rim lighting |
| `volumetric_beam.gdshader` | Additive soft Fresnel light cones for vehicle headlights and searchlights |
| `ground_light_pool.gdshader` | Soft radial & dual-lobe headlight ground pools on wet asphalt |
| `foliage_sway.gdshader` | Vertex wind-sway and procedural grass blade masking for Outskirts vegetation |

### Blender 3D Models & Python Tooling

- **12 `.glb` Models** (`assets/models/`): `alley_dumpster.glb`, `gantry_arch_gears.glb`, `grated_overpass_bridge.glb`, `hanging_lantern_wire.glb`, `loot_crate.glb`, `oil_drum_fire.glb`, `retro_car_80s.glb`, `rooftop_deck_truss.glb`, `security_gantry.glb`, `shop_kiosk_detailed.glb`, `street_clutter_kit.glb`, `streetlamp_double.glb`.
- **Python Scripts** (`tools/`):
  - `fetch_assets.py` — Fetches/extracts CC0 sprite packs, local archives, PBR textures, and builds `assets/packs/manifest.json` (445 indexed PNGs).
  - `fetch_fonts.py` — Downloads `Silkscreen`, `VT323`, and `Chakra Petch` fonts into `assets/fonts/`.
  - `generate_blender_assets.py` & `generate_blender_kit_v2.py` — Headless Blender CLI generators for the `.glb` architectural/prop kit.
  - `build_arthur_sprites.py` & `build_npc_sprites.py` — Procedural 16-bit pixel-art sprite generators for Arthur (`71×67`) and 8 distinct NPC archetypes.

---

## Project Structure

```text
.
├── project.godot              # Godot 4.3 Forward+ config, inputs, autoloads & physics layers
├── scenes/
│   └── main.tscn              # Main entry scene & environment/lighting bootstrap
├── shaders/                   # 10 custom spatial & sky GLSL shaders
├── src/
│   ├── components/            # CombatComponent, HealthComponent, HackableComponent
│   ├── core/                  # GameState, SaveManager, DialogueDatabase, PixelArtFactory
│   ├── entities/
│   │   ├── enemies/           # EnemyBase, EnemyEnforcer, EnemyDrone, EnemyBoss
│   │   ├── npcs/              # NPCContact, BackgroundCitizen
│   │   └── player/            # Player3D, CameraRig3D
│   ├── ui/                    # GameHUD, WingmanPDAUI, DialogueUI, SafehouseUI, WardrobeUI, MetroUI, MainMenuUI, PauseMenuUI, CustomizePanel
│   └── world/                 # DistrictBuilder, BiomeMoodController, InteractableProp, Ladder3D, SafehousePad, VfxFactory
├── assets/
│   ├── fonts/                 # Silkscreen, VT323, ChakraPetch TTF fonts
│   ├── models/                # 12 Blender-exported .glb architectural & prop meshes
│   ├── packs/                 # Extracted pixel-art packs & manifest.json
│   ├── sprites/               # Arthur, NPCs, VFX soft smoke & override strips
│   ├── textures_pbr/          # AmbientCG Asphalt019, Concrete034, Ground037 PBR maps
│   └── themes/                # cyber_pixel_theme.tres
└── tools/                     # Asset fetching, Blender GLB & procedural sprite generators
```

---

## Getting Started

### 1. Run in Godot Engine

1. Install **Godot 4.3+** (Standard / Forward+ support).
2. Open the project folder containing [`project.godot`](project.godot) in the Godot Project Manager.
3. Press **F5** (or run [`scenes/main.tscn`](scenes/main.tscn)) to launch **SECTOR ZERO**.

### 2. Optional Asset & Blender Toolchain

All generated `.glb` models, fonts, sprites, and extracted packs are already included in the repository. To regenerate or inspect assets manually:

```bash
# Sync / extract asset packs & rebuild assets/packs/manifest.json
python3 tools/fetch_assets.py

# Download retro pixel/cyberpunk fonts (with local fallback)
python3 tools/fetch_fonts.py

# Regenerate procedural Arthur & NPC pixel-art spritesheets (requires Pillow)
python3 tools/build_arthur_sprites.py
python3 tools/build_npc_sprites.py

# Regenerate 3D .glb architectural & prop models via headless Blender
blender --background --python tools/generate_blender_assets.py
blender --background --python tools/generate_blender_kit_v2.py
```

---

## Asset Credits

- **Pixel Art Environments & Packs**: OpenGameArt CC0 (*Warped City* & *Cyberpunk Street Environment* by ansimuz) and [CraftPix Free Assets](https://craftpix.net/file-licenses/) (*Cyberpunk Sprites*, *Bosses*, *City Enemies*, *Industrial Zone*, *Sci-Fi Antagonists*, *Townspeople Cyberpunk*).
- **PBR Surface Maps**: AmbientCG (`Asphalt019`, `Concrete034`, `Ground037`).
- **Typography**: Google Fonts (`Silkscreen`, `VT323`, `Chakra Petch`).
- **Custom 3D Models, Shaders & Procedural Sprites**: Built in-repo with Blender Python CLI, GLSL, and Godot 4.3 GDScript.
