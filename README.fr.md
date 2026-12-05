<div align="center">

<img src="docs/banner.svg" alt="SECTOR ZERO — Action-RPG Cyberpunk 2.5D" width="100%" />

<br />

[English](README.md) · [🇮🇷 فارسی](README.fa.md) · [🇨🇳 简体中文](README.zh.md) · [🇯🇵 日本語](README.ja.md) · **🇫🇷 Français** · [🇪🇸 Español](README.es.md)

<br />

![Godot 4.3+](https://img.shields.io/badge/Godot-4.3%2B%20Forward%2B-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/Code-GDScript-4ecdc4?style=for-the-badge)
![GLSL Shaders](https://img.shields.io/badge/Shaders-10%20Custom%20GLSL-ffae52?style=for-the-badge)
![Blender GLB](https://img.shields.io/badge/3D%20Kit-12%20Blender%20GLB-ff4fd8?style=for-the-badge&logo=blender&logoColor=white)
![6 Languages](https://img.shields.io/badge/Docs-6%20Languages-9fd8e8?style=for-the-badge)

<p>
  <strong>SECTOR ZERO</strong> (<code>terayber</code>) est un prototype d'Action-RPG / Metroidvania Cyber-Noir en <strong>2.5D</strong> conçu sous <strong>Godot 4.3 (Forward+)</strong> — mêlant personnages en pixel art net, profondeur urbaine 3D, asphalte mouillé en SSR, éclairage volumétrique, combats tactiques basés sur la parade et l'esquive, ainsi qu'une personnalisation de palette en temps réel sur GPU.
</p>

</div>

---

## Sommaire

- [Présentation et identité visuelle](#présentation-et-identité-visuelle)
- [Système de jeu et combat](#système-de-jeu-et-combat)
- [Quartiers et biomes dynamiques](#quartiers-et-biomes-dynamiques)
- [Personnages jouables et personnalisation](#personnages-jouables-et-personnalisation)
- [Ennemis, boss et PNJ](#ennemis-boss-et-pnj)
- [Contrôles](#contrôles)
- [Rendu, shaders et pipeline 3D](#rendu-shaders-et-pipeline-3d)
- [Structure du projet](#structure-du-projet)
- [Démarrage rapide](#démarrage-rapide)
- [Crédits des ressources](#crédits-des-ressources)

---

## Présentation et identité visuelle

**SECTOR ZERO** associe des planches de sprites pixel art 2D (`AnimatedSprite3D` avec `TEXTURE_FILTER_NEAREST`) et une architecture 3D modélisée sous Blender (`.glb`) au sein d'un corridor urbain continu à plusieurs strates :

- **Véritable profondeur 2.5D** : déplacez-vous horizontalement (`X`) et en profondeur sur la chaussée et les trottoirs (`Z` de `-1.75` à `1.05`), grimpez aux escaliers de secours, échelles murales et trappes d'égouts (`Ladder3D`), et explorez des intérieurs sur plusieurs étages.
- **Atmosphère Cyber-Noir** : réflexions en espace écran (`SSR`), occlusion ambiante (`SSAO`), éclairage indirect (`SSIL`), tonemapping ACES, pluie GPU inclinée par le vent, éclaboussures sur le bitume, brouillard volumétrique et fumée douce procédurale (`VfxFactory`).
- **Mégapole en parallaxe sur 6 plans** : silhouettes d'avant-plan, rue jouable et passerelles surélevées, intérieurs de vitrines en retrait, promenade intermédiaire avec passants et stands de cuisine, trafic routier et monorail sur viaduc, et gratte-ciels brumeux à l'horizon.

---

## Système de jeu et combat

Le système de combat tactique inspiré d'Arkham est orchestré par [`CombatComponent`](src/components/combat_component.gd) :

| Mécanique | Touche | Détails |
| :--- | :--- | :--- |
| **Combo mêlée en 3 coups** | `Clic gauche` / `J` | Inflige `18 / 22 / 32` dégâts de base (`+10` Arme Mk.II, `+5` Canon rayé de Sora), `+20%` d'énergie d'arme de poing par coup, hit-stop et étincelles |
| **Parade et contre-attaque** | `Clic droit` / `K` | Contre les attaques télégraphiées **Jaunes** (fenêtre de `0.34s`, `+35%` avec Synaptic Parry Amp), étourdit `2.3s` (bonus critique `1.45×`), `+40%` d'énergie |
| **Esquive (i-Frames)** | `Shift` / `L` | Esquive les attaques **Rouges** imparables (`0.32s` d'invulnérabilité, `-25%` de recharge avec Kerenzikov Reflexes), images rémanentes, `+35%` d'énergie |
| **Tir chargé / Exécution** | `F` / `Clic molette` | Tire à `100%` d'énergie : `55` dégâts de base à distance (jusqu'à `14m`) ou `90` dégâts de base en **Exécution à bout portant** sous `2.65m` |
| **Piratage RAM Wingman** | `Q` | Dépense de la RAM régénérable pour pirater portiques laser, projecteurs, boîtiers souterrains ou paralyser les drones par EMP (`4.0s`) |
| **Tutoriels au ralenti** | Automatique | Des alertes tactiques uniques au ralenti s'affichent lors de vos premières menaces Jaune (parade) et Rouge (esquive) |

### Construction du repaire et progression

Sur le **Toit-Repaire** (`District 01`), récupérez **Ferraille (Scrap)**, **Puces de données (Data Chips)**, **Cellules d'énergie (Power Cells)** et **Med-Stims** pour bâtir 4 stations et fabriquer des améliorations :

- **Générateur électrique (`Power Generator`)** (`10 Scrap, 1 Power Cell`) — Rétablit le courant du toit et allume les projecteurs de chantier.
- **Établi tactique (`Tactical Workbench`)** (`15 Scrap`) — Débloque la fabrication de **Weapon Upgrade Mk.II** et de **Med-Stims**.
- **Station Ripperdoc (`Ripperdoc Rig`)** (`20 Scrap, 2 Data Chips`) — Installe **Dr. Mara** sur le toit et confère `+25 Max HP` et `+1 RAM`.
- **Tourelle projecteur (`Floodlight Turret`)** (`15 Scrap, 1 Data Chip`) — Éclaire les abords périmétriques du toit.

---

## Quartiers et biomes dynamiques

[`BiomeMoodController`](src/world/biome_mood_controller.gd) interpole en douceur les couleurs du ciel, la densité du brouillard, l'angle solaire/lunaire et la brume d'horizon entre **5 profils atmosphériques** (`outskirts`, `city`, `bunker`, `tmart`, `clinic`) à travers **7 zones connectées** (`GameState.DISTRICTS`) et les tunnels souterrains :

| ID de zone | Nom | Ambiance | Points clés et rencontres |
| :--- | :--- | :--- | :--- |
| `outskirts` | **District 00 — Périphérie crépusculaire** | Sunset Outskirts | Approche autoroutière, campement, pins, herbes ondulantes, Silas (`Station Métro`) |
| `safehouse` | **District 01 — Repaire sur le toit** | Rainy City | Hub surélevé, Miroir de garde-robe, 4 stations constructibles (`Station Métro`) |
| `alley` | **District 02 — Ruelle au néon sous la pluie** | Rainy City | Fixer Kael (*Blackout Protocol*), bennes poussables, escaliers de secours, portiques |
| `market` | **District 03 — Marché nocturne** | Rainy City | Stands de ramen, lanternes suspendues, marchande Sora, entrée de la clinique (`Station Métro`) |
| `cargo` | **District 04 — Zone de fret industrielle** | Rainy City | Passage sous autoroute, Old Vance, conteneurs, portiques laser, accès T-Mart (`Station Métro`) |
| `plaza` | **District 05 — Viaduc et Esplanade du Boss** | Rainy City | Sas du Métro Ligne 04, boss **Sector Juggernaut**, vagues de primes (`Station Métro`) |
| `tmart` | **Intérieur — Centre commercial T-Mart abandonné** | T-Mart Atrium | Atrium effondré sur plusieurs niveaux, mezzanine, boss **Chrome Warden** |
| `sewers` / `clinic` | **Égouts souterrains et Clinique** | Bunker / Clinic | Tunnels de maintenance reliant les districts 2 à 4 et clinique cybernétique de Dr. Mara |

> **Voyage rapide en métro** : utilisez `MetroUI` pour voyager entre `outskirts`, `safehouse`, `market`, `cargo` et `plaza`, ou lancer des **Vagues de primes (Bounty Waves)** rejouables.

---

## Personnages jouables et personnalisation

Changez d'archétype, de tenue et d'éclat cybernétique en direct depuis le **Menu Principal**, le **Miroir du Repaire** ou le **PDA Wingman (`Tab`)** — le tout sauvegardé automatiquement par [`SaveManager`](src/core/save_manager.gd) dans `user://sector_zero_save.json` :

- **Deux archétypes jouables** :
  - **VEX** — *Cyber-Runner* (accent cyan par défaut)
  - **ARTHUR** — *Outlaw Drifter* (vagabond cyber inspiré de RDR2, sprites 16-bit dédiés dans `assets/sprites/arthur/`)
- **Échange de palette GPU en direct** ([`pixel_palette_swap.gdshader`](shaders/pixel_palette_swap.gdshader)) :
  - **11 palettes de manteau / veste** (9 de départ + 2 à débloquer chez Sora : *Hologram Gold*, *Cobalt Synth*)
  - **11 palettes de chapeau / cheveux** (9 de départ + 2 à débloquer chez Sora : *Plasma Pink*, *Acid Emerald*)
  - **6 palettes de garnitures** (*Worn Leather*, *Carbon Slate*, *Outlaw Crimson*, *Synth Lavender*, *Hazard Amber*, *Neon Crimson*)
  - **4 lueurs cyber** (*Cyan*, *Amber*, *Magenta*, *Emerald*) + option **Mini-Drone compagnon**

---

## Ennemis, boss et PNJ

### Bestiaire et menaces

- **6 archétypes d'Exécuteurs au sol** ([`EnemyEnforcer`](src/entities/enemies/enemy_enforcer.gd)) :
  `bat_brawler`, `skater_dasher`, `pistol_gunner`, `heavy_trooper`, `cyber_rifler` et `blade_dasher` — chacun doté de ses propres PV, vitesse, portée, attaques et signaux Jaunes/Rouges.
- **Drone de sécurité volant** ([`EnemyDrone`](src/entities/enemies/enemy_drone.gd)) : patrouille aérienne tirant des salves laser Rouges imparables ; piratable via `Q` pour un étourdissement EMP de `4.0s`.
- **2 Boss à phases multiples** ([`EnemyBoss`](src/entities/enemies/enemy_boss.gd)) :
  1. **Sector Juggernaut** (*Esplanade District 05*, `260 HP`) — Alterne fentes parables et charges sismiques imparables ; appelle des renforts à `60% HP`.
  2. **Chrome Warden // T-Mart** (*Atrium T-Mart*, `290 HP`) — Enchaîne salves de 3 orbes laser, ondes de choc radiales et ruées tranchantes ; appelle des renforts à `55% HP`.

### Contacts clés et dialogues à choix

[`DialogueUI`](src/ui/dialogue_ui.gd) et [`DialogueDatabase`](src/core/dialogue_database.gd) proposent un affichage machine à écrire avec synthétiseur vocal rétro et choix à la souris ou au clavier (`1–4` ou `Haut/Bas + Entrée`) :

- **Kael** (*Fixer du Secteur Zéro*) — Confie la mission *Blackout Protocol* dans le District 02.
- **Sora** (*Marchande du Marché Nocturne*) — Vend Med-Stims, Cellule d'overclocking (`+1 Max RAM`), Canon rayé (`+15 Pistolet / +5 Mêlée`) et palettes exclusives.
- **Dr. Mara** (*Ripperdoc*) — Soigne et implante **Subdermal Plating** (`+30 Max HP`), **Kerenzikov Reflexes** (`-25% Recharge Esquive`) et **Synaptic Parry Amp** (`+35% Fenêtre de Parade`).
- **Old Vance** (*Pilleur sous le viaduc*) — Propose la quête de récupération *Power Core* dans le District 04.
- **Silas** (*Vagabond de l'autoroute*) et **Citoyens** — Animent les rues à travers 14 archétypes de sprites PNJ.

---

## Contrôles

| Touche / Bouton | Action |
| :--- | :--- |
| `A` / `D` ou `Gauche` / `Droite` | Déplacement horizontal |
| `W` / `S` ou `Haut` / `Bas` | Déplacement en profondeur (`Z`) et escalade (échelles, escaliers, trappes) |
| `Espace` | Sauter (hauteur variable, coyote time et jump buffer) |
| `Clic gauche` / `J` | Combo mêlée en 3 coups (`+20%` énergie d'arme de poing par coup) |
| `Clic droit` / `K` | Parer les attaques télégraphiées Jaunes (`+40%` énergie) |
| `Shift` / `L` | Esquive avec i-frames (`+35%` énergie face aux attaques Rouges) |
| `F` / `Clic molette` | Tir chargé / Exécution à bout portant |
| `E` | Interagir / Parler / Boutique / Garde-robe / Métro / Pousser une benne (`E + A/D`) |
| `Q` | Piratage RAM Wingman (Portiques, Projecteurs, Boîtiers, Drones) |
| `V` | Changer le cadrage caméra (`Close` / `Cinematic Default` / `Wide`) |
| `Tab` | Ouvrir/Fermer le **Wingman PDA** (`Objectives`, `Lore Logs`, `Inventory`, `Upgrades`, `Customize`, `Controls`) |
| `Échap` | Menu Pause tactique |
| `F3` | Afficher/Masquer l'overlay de télémétrie Debug |
| `F4` | Activer/Désactiver le God Mode |

---

## Rendu, shaders et pipeline 3D

### 10 Shaders GLSL personnalisés (`shaders/`)

| Shader | Rôle |
| :--- | :--- |
| `noir_sky.gdshader` | Dôme céleste multi-biomes avec dégradés de smog, lueur solaire et faisceaux |
| `wet_asphalt.gdshader` | Bitume mouillé PBR en espace monde (`Asphalt019`) et trottoirs (`Concrete034`) avec flaques SSR lisses |
| `pbr_outskirts_ground.gdshader` | Sol PBR anti-répétition double échelle (`Ground037`) pour la périphérie au coucher du soleil |
| `weathered_wall.gdshader` | Architecture procédurale triplanaire (panneaux béton, briques, métal nervuré, égouts, coulures de pluie) |
| `skyline_tower.gdshader` | Gratte-ciels d'arrière-plan à fenêtres discrètes et brume atmosphérique selon la distance |
| `recessed_window_interior.gdshader` | Intérieurs de fenêtres en retrait avec stores vénitiens, rideaux et silhouettes |
| `pixel_palette_swap.gdshader` | Remplacement de palette pixel art (filtrage nearest) avec irradiance diffuse plafonnée et rim light |
| `volumetric_beam.gdshader` | Cônes lumineux additifs doux (effet Fresnel) pour phares et projecteurs |
| `ground_light_pool.gdshader` | Halos de phares doux bilobes projetés sur l'asphalte humide |
| `foliage_sway.gdshader` | Ondulation par le vent en vertex shader et découpe d'herbes pour la périphérie |

### Modèles Blender 3D et outillage Python

- **12 modèles `.glb`** (`assets/models/`) : `alley_dumpster.glb`, `gantry_arch_gears.glb`, `grated_overpass_bridge.glb`, `hanging_lantern_wire.glb`, `loot_crate.glb`, `oil_drum_fire.glb`, `retro_car_80s.glb`, `rooftop_deck_truss.glb`, `security_gantry.glb`, `shop_kiosk_detailed.glb`, `street_clutter_kit.glb`, `streetlamp_double.glb`.
- **Scripts Python** (`tools/`) :
  - `fetch_assets.py` — Télécharge/extrait les packs CC0, archives locales, textures PBR et génère `assets/packs/manifest.json` (445 PNG indexés).
  - `fetch_fonts.py` — Télécharge les polices `Silkscreen`, `VT323` et `Chakra Petch`.
  - `generate_blender_assets.py` & `generate_blender_kit_v2.py` — Générateurs Blender CLI headless pour les modèles `.glb`.
  - `build_arthur_sprites.py` & `build_npc_sprites.py` — Générateurs procéduraux de sprites 16-bit pour Arthur (`71×67`) et 8 archétypes de PNJ.

---

## Structure du projet

```text
.
├── project.godot              # Configuration Godot 4.3 Forward+, entrées, autoloads & couches physiques
├── scenes/
│   └── main.tscn              # Scène principale et initialisation de l'environnement/éclairage
├── shaders/                   # 10 shaders GLSL personnalisés (espace et ciel)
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
│   ├── fonts/                 # Polices TTF Silkscreen, VT323, ChakraPetch
│   ├── models/                # 12 modèles .glb exportés depuis Blender
│   ├── packs/                 # Packs pixel art extraits & manifest.json
│   ├── sprites/               # Arthur, PNJ, fumée douce VFX & sprites de surcharge
│   ├── textures_pbr/          # Cartes PBR AmbientCG Asphalt019, Concrete034, Ground037
│   └── themes/                # cyber_pixel_theme.tres
└── tools/                     # Récupération d'assets, génération Blender GLB & sprites procéduraux
```

---

## Démarrage rapide

### 1. Lancer dans Godot Engine

1. Installez **Godot 4.3+** (compatible Forward+).
2. Ouvrez le dossier contenant [`project.godot`](project.godot) dans le gestionnaire de projets Godot.
3. Appuyez sur **F5** (ou lancez [`scenes/main.tscn`](scenes/main.tscn)) pour démarrer **SECTOR ZERO**.

### 2. Chaîne d'outils et régénération des ressources (optionnel)

Tous les modèles `.glb`, polices, sprites et packs extraits sont déjà inclus dans le dépôt. Pour les régénérer manuellement :

```bash
# Synchroniser/extraire les packs d'assets et reconstruire assets/packs/manifest.json
python3 tools/fetch_assets.py

# Télécharger les polices rétro/cyberpunk (avec solution de repli locale)
python3 tools/fetch_fonts.py

# Régénérer les planches de sprites procéduraux d'Arthur et des PNJ (nécessite Pillow)
python3 tools/build_arthur_sprites.py
python3 tools/build_npc_sprites.py

# Régénérer les modèles 3D .glb via Blender en mode headless
blender --background --python tools/generate_blender_assets.py
blender --background --python tools/generate_blender_kit_v2.py
```

---

## Crédits des ressources

- **Environnements et packs Pixel Art** : OpenGameArt CC0 (*Warped City* & *Cyberpunk Street Environment* par ansimuz) et [CraftPix Free Assets](https://craftpix.net/file-licenses/) (*Cyberpunk Sprites*, *Bosses*, *City Enemies*, *Industrial Zone*, *Sci-Fi Antagonists*, *Townspeople Cyberpunk*).
- **Textures PBR** : AmbientCG (`Asphalt019`, `Concrete034`, `Ground037`).
- **Typographie** : Google Fonts (`Silkscreen`, `VT323`, `Chakra Petch`).
- **Modèles 3D, shaders et sprites procéduraux** : réalisés dans le dépôt avec Blender Python CLI, GLSL et GDScript (Godot 4.3).
