<div align="center">

<img src="docs/banner.svg" alt="SECTOR ZERO — RPG de Acción Cyberpunk 2.5D" width="100%" />

<br />

[English](README.md) · [🇮🇷 فارسی](README.fa.md) · [🇨🇳 简体中文](README.zh.md) · [🇯🇵 日本語](README.ja.md) · [🇫🇷 Français](README.fr.md) · **🇪🇸 Español**

<br />

![Godot 4.3+](https://img.shields.io/badge/Godot-4.3%2B%20Forward%2B-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/Code-GDScript-4ecdc4?style=for-the-badge)
![GLSL Shaders](https://img.shields.io/badge/Shaders-10%20Custom%20GLSL-ffae52?style=for-the-badge)
![Blender GLB](https://img.shields.io/badge/3D%20Kit-12%20Blender%20GLB-ff4fd8?style=for-the-badge&logo=blender&logoColor=white)
![6 Languages](https://img.shields.io/badge/Docs-6%20Languages-9fd8e8?style=for-the-badge)

<p>
  <strong>SECTOR ZERO</strong> (<code>terayber</code>) es un prototipo de Action-RPG y Metroidvania Cyber-Noir en <strong>2.5D</strong> desarrollado en <strong>Godot 4.3 (Forward+)</strong>, que combina personajes pixel-art nítidos con profundidad urbana en 3D real, asfalto mojado con reflejos SSR, iluminación volumétrica, combate táctico de parry y esquiva, y personalización de paletas en tiempo real por GPU.
</p>

</div>

---

## Índice

- [Resumen e identidad visual](#resumen-e-identidad-visual)
- [Jugabilidad y combate](#jugabilidad-y-combate)
- [Distritos y biomas dinámicos](#distritos-y-biomas-dinámicos)
- [Arquetipos jugables y personalización](#arquetipos-jugables-y-personalización)
- [Enemigos, jefes y PNJ](#enemigos-jefes-y-pnj)
- [Controles](#controles)
- [Renderizado, shaders y pipeline 3D](#renderizado-shaders-y-pipeline-3d)
- [Estructura del proyecto](#estructura-del-proyecto)
- [Primeros pasos](#primeros-pasos)
- [Créditos de recursos](#créditos-de-recursos)

---

## Resumen e identidad visual

**SECTOR ZERO** une tiras de animación pixel-art 2D (`AnimatedSprite3D` con `TEXTURE_FILTER_NEAREST`) y arquitectura 3D creada en Blender (`.glb`) dentro de un corredor urbano continuo multicapa:

- **Profundidad 2.5D real**: desplázate horizontalmente (`X`) y muévete en profundidad por aceras y calzadas (`Z` de `-1.75` a `1.05`), escala escaleras de incendios, escaleras de mano y trampillas de alcantarilla (`Ladder3D`), y explora interiores de varias plantas.
- **Atmósfera Cyber-Noir**: reflejos en espacio de pantalla (`SSR`), oclusión ambiental (`SSAO`), iluminación indirecta (`SSIL`), mapeo de tonos ACES, lluvia inclinada por el viento en GPU, salpicaduras sobre el asfalto, niebla volumétrica y humo suave procedural (`VfxFactory`).
- **Metrópoli con paralaje de 6 capas**: siluetas en primer plano, calle jugable y pasarelas elevadas, escaparates con interiores en hueco, paseo intermedio con transeúntes y puestos callejeros, tráfico vehicular y monorraíl elevado, y rascacielos brumosos en el horizonte.

---

## Jugabilidad y combate

El combate táctico inspirado en Arkham está implementado en [`CombatComponent`](src/components/combat_component.gd):

| Mecánica | Entrada | Detalles |
| :--- | :--- | :--- |
| **Combo cuerpo a cuerpo (3 golpes)** | `Clic izquierdo` / `J` | Inflige `18 / 22 / 32` de daño base (`+10` Arma Mk.II, `+5` Estriado de Sora), `+20%` energía de pistola por golpe, hit-stop y chispas |
| **Parry y contraataque** | `Clic derecho` / `K` | Contrarresta ataques con aviso **Amarillo** (ventana de `0.34s`, `+35%` con Synaptic Parry Amp), aturde `2.3s` (`1.45×` crítico), `+40%` energía |
| **Esquiva (i-Frames)** | `Shift` / `L` | Evade ataques **Rojos** imbloqueables (`0.32s` de invulnerabilidad, `-25%` recarga con Kerenzikov Reflexes), estela de postimagen, `+35%` energía |
| **Pistola cargada / Remate** | `F` / `Clic central` | Dispara al `100%` de carga: `55` de daño base a distancia (hasta `14m`) o `90` de daño base como **Remate a quemarropa** bajo `2.65m` |
| **Hackeo RAM Wingman** | `Q` | Consume RAM regenerable para anular portones láser, reflectores, cajas de empalme subterráneas o aturdir drones con EMP (`4.0s`) |
| **Tutorial táctico en cámara lenta** | Automático | Avisos únicos a cámara lenta en tus primeros encuentros con ataques Amarillos (parry) y Rojos (esquiva) |

### Construcción del refugio y progreso

En la **Azotea Refugio** (`District 01`), reúne **Chatarra (Scrap)**, **Chips de datos (Data Chips)**, **Células de energía (Power Cells)** y **Med-Stims** para construir 4 estaciones y fabricar mejoras:

- **Generador eléctrico (`Power Generator`)** (`10 Scrap, 1 Power Cell`) — Restaura la red eléctrica de la azotea y enciende las luces de trabajo.
- **Banco de trabajo táctico (`Tactical Workbench`)** (`15 Scrap`) — Desbloquea la fabricación de **Weapon Upgrade Mk.II** y **Med-Stims**.
- **Equipo Ripperdoc (`Ripperdoc Rig`)** (`20 Scrap, 2 Data Chips`) — Traslada a **Dr. Mara** a la azotea y otorga `+25 Max HP` y `+1 RAM`.
- **Torreta reflector (`Floodlight Turret`)** (`15 Scrap, 1 Data Chip`) — Ilumina el perímetro de acceso a la azotea.

---

## Distritos y biomas dinámicos

[`BiomeMoodController`](src/world/biome_mood_controller.gd) interpola suavemente los colores del cielo, densidad de niebla, ángulo de luz direccional y neblina del horizonte entre **5 perfiles atmosféricos** (`outskirts`, `city`, `bunker`, `tmart`, `clinic`) mientras recorres **7 zonas interconectadas** (`GameState.DISTRICTS`) y túneles subterráneos:

| ID de zona | Título | Clima / Bioma | Puntos clave y encuentros |
| :--- | :--- | :--- | :--- |
| `outskirts` | **Distrito 00 — Afueras del Atardecer Dorado** | Sunset Outskirts | Acceso por autopista, campamento, pinos, hierba mecida por el viento, Silas (`Parada Metro`) |
| `safehouse` | **Distrito 01 — Azotea Refugio** | Rainy City | Base elevada, Espejo de vestuario, 4 estaciones construibles (`Parada Metro`) |
| `alley` | **Distrito 02 — Callejón de Lluvia y Neón** | Rainy City | Fixer Kael (*Blackout Protocol*), contenedores empujables, escaleras de incendios, portones |
| `market` | **Distrito 03 — Bulevar del Mercado Nocturno** | Rainy City | Puestos de ramen, faroles colgantes, vendedora Sora, entrada a la clínica (`Parada Metro`) |
| `cargo` | **Distrito 04 — Patio de Carga Industrial** | Rainy City | Paso subterráneo, Old Vance, contenedores, pórticos láser, entrada a T-Mart (`Parada Metro`) |
| `plaza` | **Distrito 05 — Viaducto de Tránsito y Plaza del Jefe** | Rainy City | Mamparo de la Línea 04, jefe **Sector Juggernaut**, oleadas de recompensa (`Parada Metro`) |
| `tmart` | **Interior — Centro Comercial T-Mart Abandonado** | T-Mart Atrium | Atrio comercial colapsado de varios pisos, combate en entreplanta, jefe **Chrome Warden** |
| `sewers` / `clinic` | **Alcantarillas Subterráneas y Clínica** | Bunker / Clinic | Túneles de mantenimiento entre los distritos 2–4 y clínica cyberware de Dr. Mara |

> **Viaje rápido en metro**: usa `MetroUI` para desplazarte entre `outskirts`, `safehouse`, `market`, `cargo` y `plaza`, o iniciar **Oleadas de recompensa (Bounty Waves)** rejugables.

---

## Arquetipos jugables y personalización

Cambia de protagonista, atuendo y brillo cibernético en directo desde el **Menú Principal**, el **Espejo del Refugio** o el **PDA Wingman (`Tab`)** — todo guardado automáticamente por [`SaveManager`](src/core/save_manager.gd) en `user://sector_zero_save.json`:

- **Dos arquetipos jugables**:
  - **VEX** — *Cyber-Runner* (brillo cian por defecto)
  - **ARTHUR** — *Outlaw Drifter* (forajido ciberpunk inspirado en RDR2 con sprites 16-bit propios en `assets/sprites/arthur/`)
- **Cambio de paleta en tiempo real por GPU** ([`pixel_palette_swap.gdshader`](shaders/pixel_palette_swap.gdshader)):
  - **11 paletas de abrigo / chaqueta** (9 iniciales + 2 desbloqueables con Sora: *Hologram Gold*, *Cobalt Synth*)
  - **11 paletas de sombrero / cabello** (9 iniciales + 2 desbloqueables con Sora: *Plasma Pink*, *Acid Emerald*)
  - **6 paletas de detalles** (*Worn Leather*, *Carbon Slate*, *Outlaw Crimson*, *Synth Lavender*, *Hazard Amber*, *Neon Crimson*)
  - **4 acentos de brillo cyber** (*Cyan*, *Amber*, *Magenta*, *Emerald*) + **Mini-Dron acompañante** opcional

---

## Enemigos, jefes y PNJ

### Plantilla de enemigos

- **6 arquetipos terrestres** ([`EnemyEnforcer`](src/entities/enemies/enemy_enforcer.gd)):
  `bat_brawler`, `skater_dasher`, `pistol_gunner`, `heavy_trooper`, `cyber_rifler` y `blade_dasher` — cada uno con su propia salud, velocidad, rango, estilo de ataque y telegrafiados Amarillos/Rojos.
- **Dron de seguridad aéreo** ([`EnemyDrone`](src/entities/enemies/enemy_drone.gd)): patrulla flotante con ráfagas láser Rojas imbloqueables; hackeable con `Q` para un aturdimiento EMP de `4.0s`.
- **2 Jefes multifase** ([`EnemyBoss`](src/entities/enemies/enemy_boss.gd)):
  1. **Sector Juggernaut** (*Plaza del Distrito 05*, `260 HP`) — Alterna tajos bloqueables con parry y embestidas sísmicas imbloqueables; pide refuerzos al `60% HP`.
  2. **Chrome Warden // T-Mart** (*Atrio de T-Mart*, `290 HP`) — Rota entre ráfagas de 3 orbes láser, ondas de choque radiales y estocadas rápidas; pide refuerzos al `55% HP`.

### Contactos clave y diálogos ramificados

[`DialogueUI`](src/ui/dialogue_ui.gd) y [`DialogueDatabase`](src/core/dialogue_database.gd) ofrecen texto tipo máquina de escribir con sintetizador vocal retro y decisiones con ratón o teclado (`1–4` o `Arriba/Abajo + Enter`):

- **Kael** (*Fixer del Sector Cero*) — Asigna la misión *Blackout Protocol* en el Distrito 02.
- **Sora** (*Vendedora del Mercado Nocturno*) — Vende Med-Stims, Célula Overclock (`+1 Max RAM`), Estriado de Alto Calibre (`+15 Pistola / +5 Cuerpo a cuerpo`) y paletas exclusivas.
- **Dr. Mara** (*Ripperdoc*) — Cura vitales e instala **Subdermal Plating** (`+30 Max HP`), **Kerenzikov Reflexes** (`-25% Recarga de Esquiva`) y **Synaptic Parry Amp** (`+35% Ventana de Parry`).
- **Old Vance** (*Chatarrero del paso subterráneo*) — Encarga la misión *Power Core* en el Distrito 04.
- **Silas** (*Vagabundo de la autopista*) y **Ciudadanos** — Dan vida a las calles con 14 arquetipos de sprites de PNJ.

---

## Controles

| Entrada | Acción |
| :--- | :--- |
| `A` / `D` o `Izquierda` / `Derecha` | Movimiento horizontal |
| `W` / `S` o `Arriba` / `Abajo` | Moverse en profundidad (`Z`) y subir escaleras / salidas de emergencia / trampillas |
| `Espacio` | Saltar (altura variable, coyote time y jump buffer) |
| `Clic izquierdo` / `J` | Combo cuerpo a cuerpo de 3 golpes (`+20%` energía por impacto) |
| `Clic derecho` / `K` | Parry frente a ataques Amarillos (`+40%` energía) |
| `Shift` / `L` | Esquiva con i-frames (`+35%` energía frente a ataques Rojos) |
| `F` / `Clic central` | Disparar pistola cargada / Remate a quemarropa |
| `E` | Interactuar / Hablar / Tienda / Vestuario / Metro / Empujar contenedor (`E + A/D`) |
| `Q` | Hackeo RAM Wingman (Portones, Reflectores, Cajas de empalme, Drones) |
| `V` | Alternar encuadre de cámara (`Close` / `Cinematic Default` / `Wide`) |
| `Tab` | Abrir/Cerrar **Wingman PDA** (`Objectives`, `Lore Logs`, `Inventory`, `Upgrades`, `Customize`, `Controls`) |
| `Esc` | Menú de pausa táctica |
| `F3` | Mostrar/Ocultar panel de telemetría Debug |
| `F4` | Activar/Desactivar God Mode |

---

## Renderizado, shaders y pipeline 3D

### 10 Shaders GLSL personalizados (`shaders/`)

| Shader | Función |
| :--- | :--- |
| `noir_sky.gdshader` | Cúpula celeste multibioma con gradientes de smog, brillo solar y haces de búsqueda |
| `wet_asphalt.gdshader` | Asfalto húmedo PBR en espacio de mundo (`Asphalt019`) y aceras (`Concrete034`) con charcos SSR suaves |
| `pbr_outskirts_ground.gdshader` | Suelo PBR antirrepetición de doble escala (`Ground037`) para las afueras al atardecer |
| `weathered_wall.gdshader` | Arquitectura triplanar procedural (hormigón, ladrillo, metal acanalado, alcantarillas, suciedad de lluvia y humedad) |
| `skyline_tower.gdshader` | Rascacielos 3D medios y lejanos con ventanas tenues y neblina según profundidad |
| `recessed_window_interior.gdshader` | Ventanas con profundidad interior, persianas, cortinas y siluetas de mobiliario |
| `pixel_palette_swap.gdshader` | Intercambio de paleta pixel-art (filtro nearest) con irradiancia difusa controlada e iluminación de borde |
| `volumetric_beam.gdshader` | Conos volumétricos aditivos con atenuación Fresnel para faros y reflectores |
| `ground_light_pool.gdshader` | Reflejos suaves de doble haz proyectados sobre el pavimento húmedo |
| `foliage_sway.gdshader` | Balanceo por viento en shader de vértices y recorte de briznas para la vegetación exterior |

### Modelos Blender 3D y herramientas Python

- **12 modelos `.glb`** (`assets/models/`): `alley_dumpster.glb`, `gantry_arch_gears.glb`, `grated_overpass_bridge.glb`, `hanging_lantern_wire.glb`, `loot_crate.glb`, `oil_drum_fire.glb`, `retro_car_80s.glb`, `rooftop_deck_truss.glb`, `security_gantry.glb`, `shop_kiosk_detailed.glb`, `street_clutter_kit.glb`, `streetlamp_double.glb`.
- **Scripts en Python** (`tools/`):
  - `fetch_assets.py` — Descarga y extrae paquetes CC0, archivos locales y mapas PBR, y genera `assets/packs/manifest.json` (445 PNG indexados).
  - `fetch_fonts.py` — Descarga las fuentes `Silkscreen`, `VT323` y `Chakra Petch`.
  - `generate_blender_assets.py` y `generate_blender_kit_v2.py` — Generadores Blender CLI headless para el kit `.glb`.
  - `build_arthur_sprites.py` y `build_npc_sprites.py` — Generadores procedurales de sprites 16-bit para Arthur (`71×67`) y 8 arquetipos de PNJ.

---

## Estructura del proyecto

```text
.
├── project.godot              # Configuración Godot 4.3 Forward+, controles, autoloads y capas físicas
├── scenes/
│   └── main.tscn              # Escena principal e inicialización de entorno e iluminación
├── shaders/                   # 10 shaders GLSL personalizados (espaciales y de cielo)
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
│   ├── fonts/                 # Fuentes TTF Silkscreen, VT323, ChakraPetch
│   ├── models/                # 12 modelos .glb exportados desde Blender
│   ├── packs/                 # Paquetes pixel-art extraídos y manifest.json
│   ├── sprites/               # Arthur, PNJ, humo suave VFX y sprites de reemplazo
│   ├── textures_pbr/          # Mapas PBR AmbientCG Asphalt019, Concrete034, Ground037
│   └── themes/                # cyber_pixel_theme.tres
└── tools/                     # Descarga de recursos, generación Blender GLB y sprites procedurales
```

---

## Primeros pasos

### 1. Ejecutar en Godot Engine

1. Instala **Godot 4.3+** (compatible con Forward+).
2. Abre la carpeta del proyecto que contiene [`project.godot`](project.godot) desde el Gestor de Proyectos de Godot.
3. Pulsa **F5** (o ejecuta [`scenes/main.tscn`](scenes/main.tscn)) para iniciar **SECTOR ZERO**.

### 2. Pipeline opcional de recursos y Blender

Todos los modelos `.glb`, fuentes, sprites y paquetes extraídos ya están incluidos en el repositorio. Si deseas regenerarlos manualmente:

```bash
# Sincronizar/extraer paquetes de recursos y reconstruir assets/packs/manifest.json
python3 tools/fetch_assets.py

# Descargar fuentes retro/cyberpunk (con respaldo local)
python3 tools/fetch_fonts.py

# Regenerar hojas de sprites procedurales de Arthur y PNJ (requiere Pillow)
python3 tools/build_arthur_sprites.py
python3 tools/build_npc_sprites.py

# Regenerar modelos 3D .glb mediante Blender headless
blender --background --python tools/generate_blender_assets.py
blender --background --python tools/generate_blender_kit_v2.py
```

---

## Créditos de recursos

- **Entornos y paquetes Pixel Art**: OpenGameArt CC0 (*Warped City* y *Cyberpunk Street Environment* por ansimuz) y [CraftPix Free Assets](https://craftpix.net/file-licenses/) (*Cyberpunk Sprites*, *Bosses*, *City Enemies*, *Industrial Zone*, *Sci-Fi Antagonists*, *Townspeople Cyberpunk*).
- **Mapas PBR**: AmbientCG (`Asphalt019`, `Concrete034`, `Ground037`).
- **Tipografía**: Google Fonts (`Silkscreen`, `VT323`, `Chakra Petch`).
- **Modelos 3D, shaders y sprites procedurales**: creados en el repositorio mediante Blender Python CLI, GLSL y GDScript en Godot 4.3.
