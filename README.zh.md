<div align="center">

<img src="docs/banner.svg" alt="SECTOR ZERO — 2.5D 赛博朋克动作角色扮演游戏" width="100%" />

<br />

[English](README.md) · [🇮🇷 فارسی](README.fa.md) · **🇨🇳 简体中文** · [🇯🇵 日本語](README.ja.md) · [🇫🇷 Français](README.fr.md) · [🇪🇸 Español](README.es.md)

<br />

![Godot 4.3+](https://img.shields.io/badge/Godot-4.3%2B%20Forward%2B-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/Code-GDScript-4ecdc4?style=for-the-badge)
![GLSL Shaders](https://img.shields.io/badge/Shaders-10%20Custom%20GLSL-ffae52?style=for-the-badge)
![Blender GLB](https://img.shields.io/badge/3D%20Kit-12%20Blender%20GLB-ff4fd8?style=for-the-badge&logo=blender&logoColor=white)
![6 Languages](https://img.shields.io/badge/Docs-6%20Languages-9fd8e8?style=for-the-badge)

<p>
  <strong>SECTOR ZERO</strong>（<code>terayber</code>）是一款基于 <strong>Godot 4.3（Forward+）</strong>打造的 2.5D 赛博黑色电影风格动作 RPG 与类银河战士恶魔城原型——将像素艺术角色融入真实的 3D 雨夜都市景深、SSR 湿滑沥青路面、体积雾效、弹反/闪避战术战斗以及 GPU 实时换色系统之中。
</p>

</div>

---

## 目录

- [概述与视觉风格](#概述与视觉风格)
- [核心玩法与战斗](#核心玩法与战斗)
- [城市街区与生态氛围](#城市街区与生态氛围)
- [可玩角色与换装系统](#可玩角色与换装系统)
- [敌人、首领与 NPC](#敌人首领与-npc)
- [操作按键](#操作按键)
- [渲染管线与资产工具链](#渲染管线与资产工具链)
- [项目结构](#项目结构)
- [快速开始](#快速开始)
- [资源致谢](#资源致谢)

---

## 概述与视觉风格

**SECTOR ZERO** 将手绘/程序生成的 2D 像素动画序列帧（使用 `TEXTURE_FILTER_NEAREST` 的 `AnimatedSprite3D`）与 Blender 制作的 `.glb` 3D 建筑模型结合在一条连续的多层次都市走廊中：

- **真实 2.5D 纵深**：支持沿水平轴（`X`）奔跑及人行道/街道纵深移动（`Z` 轴 `-1.75` 至 `1.05`），可攀爬消防逃生梯、墙面爬梯与地下水道井盖（`Ladder3D`），并自由出入多层室内场景。
- **赛博黑色电影氛围**：实时屏幕空间反射（`SSR`）、环境光遮蔽（`SSAO`）、屏幕空间间接光照（`SSIL`）、ACES 色调映射、GPU 风斜雨丝、路面水花涟漪、体积雾以及柔和烟雾粒子（`VfxFactory`）。
- **六层视差都市景深**：前景剪影、可游玩街道与高架天桥、带室内细节的凹陷商铺橱窗、中景行人长廊与夜市摊车、穿梭车流与高架单轨列车，以及远景雾化摩天大楼。

---

## 核心玩法与战斗

战斗循环灵感源自《阿卡姆》系列的战术节奏，核心逻辑位于 [`CombatComponent`](src/components/combat_component.gd)：

| 机制 | 触发方式 | 详细说明 |
| :--- | :--- | :--- |
| **三段近战连击** | `鼠标左键` / `J` | 造成 `18 / 22 / 32` 基础伤害（Weapon Mk.II `+10`，Sora 膛线改装 `+5`），每次命中充能 `+20%` 副武器能量，附带顿帧与火花特效 |
| **弹反与反击** | `鼠标右键` / `K` | 招架**黄色**预警攻击（基础判定窗口 `0.34s`，神经弹反增幅器 `+35%`），眩晕敌人 `2.3s`（眩晕期间享 `1.45×` 暴击加成），充能 `+40%` |
| **闪避翻滚（无敌帧）** | `Shift` / `L` | 规避**红色**不可格挡攻击（`0.32s` 无敌帧，克伦齐科夫反射器 `-25%` 冷却），产生残影，成功闪避红招充能 `+35%` |
| **充能副武器 / 处决** | `F` / `鼠标中键` | 能量达 `100%` 后发射，远程（最远 `14m`）造成 `55` 基础伤害，在 `2.65m` 内触发 **贴脸处决（Point-Blank Finisher）**造成 `90` 基础伤害 |
| **Wingman RAM 黑客入侵** | `Q` | 消耗自动恢复的 RAM 入侵激光门禁、巡逻探照灯、地下接线箱，或对悬浮安保无人机施加 `4.0s` EMP 瘫痪 |
| **战术慢动作教学** | 自动触发 | 首次遭遇黄色（弹反）和红色（闪避）敌方攻击预警时自动激活一次性慢动作提示 |

### 安全屋建设与进度系统

在 **天台安全屋**（`District 01`），玩家可收集 **废料（Scrap）**、**数据芯片（Data Chips）**、**能源电池（Power Cells）** 与 **医疗兴奋剂（Med-Stims）**，用于建造 4 座基地设施并制作升级：

- **发电机（Power Generator）**（`10 废料, 1 能源电池`）— 恢复天台供电并点亮暖色工作灯。
- **战术工作台（Tactical Workbench）**（`15 废料`）— 解锁制作 **Weapon Upgrade Mk.II** 与便携 **Med-Stims**。
- **义体医生工作站（Ripperdoc Rig）**（`20 废料, 2 数据芯片`）— 将 **Dr. Mara** 迁至天台，并永久提升 `+25 Max HP` 与 `+1 RAM`。
- **探照灯炮塔（Floodlight Turret）**（`15 废料, 1 数据芯片`）— 照亮天台外围警戒通道。

---

## 城市街区与生态氛围

[`BiomeMoodController`](src/world/biome_mood_controller.gd) 会在你探索 **7 个相连区域**（`GameState.DISTRICTS`）及地下维护通道时，在 **5 套大气环境配置**（`outskirts`、`city`、`bunker`、`tmart`、`clinic`）之间平滑插值过渡天空渐变、雾效、太阳/月光角度与地平线薄雾：

| 区域 ID | 地区名称 | 环境氛围 | 核心地标与事件 |
| :--- | :--- | :--- | :--- |
| `outskirts` | **第 00 区 — 金色黄昏郊区** | Sunset Outskirts | 公路入口、露营车营地、灌木松林、随风摇曳的草地、Silas（`地铁站`） |
| `safehouse` | **第 01 区 — 天台安全屋** | Rainy City | 高架据点枢纽、换装镜、4 座可建造工作站（`地铁站`） |
| `alley` | **第 02 区 — 霓虹雨巷** | Rainy City | 中间人 Kael（*Blackout Protocol* 任务）、可推动垃圾箱、消防梯、激光门禁 |
| `market` | **第 03 区 — 夜市街区** | Rainy City | 拉面摊位、悬垂灯笼、商人 Sora、Dr. Mara 地下诊所入口（`地铁站`） |
| `cargo` | **第 04 区 — 工业货运场** | Rainy City | 高架桥涵洞、Old Vance、集装箱堆场、激光门架、T-Mart 商场入口（`地铁站`） |
| `plaza` | **第 05 区 — 换乘天桥与 Boss 广场** | Rainy City | 地铁 4 号线防爆闸门、**Sector Juggernaut** 首领战、可重玩赏金波次（`地铁站`） |
| `tmart` | **室内 — 废弃 T-Mart 商场** | T-Mart Atrium | 多层坍塌商业中庭、夹层战斗、**Chrome Warden** 首领战 |
| `sewers` / `clinic` | **地下管网与秘密诊所** | Bunker / Clinic | 连通第 2–4 区的地下维护下水道，以及 Dr. Mara 的义体诊所 |

> **地铁快速传送**：通过 `MetroUI` 在 `outskirts`、`safehouse`、`market`、`cargo` 与 `plaza` 站点之间快速移动，或部署可重复挑战的 **赏金波次（Bounty Waves）**。

---

## 可玩角色与换装系统

可在 **主菜单**、**天台换装镜** 或 **Wingman PDA（`Tab`）** 中实时切换主角、配色方案与义体发光颜色，所有数据由 [`SaveManager`](src/core/save_manager.gd) 自动保存至 `user://sector_zero_save.json`：

- **两位可玩主角原型**：
  - **VEX** — *赛博跑者（Cyber-Runner）*（默认青色霓虹）
  - **ARTHUR** — *法外浪客（Outlaw Drifter）*（灵感源自《荒野大镖客 2》，在 `assets/sprites/arthur/` 拥有专属 16-bit 像素精灵）
- **GPU 实时调色板替换**（[`pixel_palette_swap.gdshader`](shaders/pixel_palette_swap.gdshader)）：
  - **11 种风衣/夹克配色**（9 种默认解锁 + 2 种可向 Sora 购买：*Hologram Gold*、*Cobalt Synth*）
  - **11 种帽子/发色配色**（9 种默认解锁 + 2 种可向 Sora 购买：*Plasma Pink*、*Acid Emerald*）
  - **6 种饰边配色**（*Worn Leather*、*Carbon Slate*、*Outlaw Crimson*、*Synth Lavender*、*Hazard Amber*、*Neon Crimson*）
  - **4 种赛博发光色**（*Cyan*、*Amber*、*Magenta*、*Emerald*）+ 可开关的 **伴随迷你无人机**

---

## 敌人、首领与 NPC

### 敌方战斗阵容

- **6 种地面执法者原型**（[`EnemyEnforcer`](src/entities/enemies/enemy_enforcer.gd)）：
  `bat_brawler`、`skater_dasher`、`pistol_gunner`、`heavy_trooper`、`cyber_rifler` 与 `blade_dasher`——各自拥有独立的生命值、移速、近战/突进/远程行为与黄/红预警提示。
- **悬浮安保无人机**（[`EnemyDrone`](src/entities/enemies/enemy_drone.gd)）：空中巡逻并射出红色不可格挡激光束；按 `Q` 可黑入并使其陷入 `4.0s` EMP 瘫痪。
- **2 位多阶段首领**（[`EnemyBoss`](src/entities/enemies/enemy_boss.gd)）：
  1. **Sector Juggernaut**（*第 05 区天桥广场*，`260 HP`）— 交替发动可弹反重劈与不可格挡冲锋震地；生命值降至 `60%` 时呼叫增援。
  2. **Chrome Warden // T-Mart**（*T-Mart 商场中庭*，`290 HP`）— 循环释放三连激光球齐射、不可格挡环形地面冲击波与冲刺斩击；生命值降至 `55%` 时呼叫增援。

### 关键 NPC 与分支对话

[`DialogueUI`](src/ui/dialogue_ui.gd) 与 [`DialogueDatabase`](src/core/dialogue_database.gd) 提供打字机逐字显示、程序合成复古语音音效以及鼠标/键盘选项导航（`1–4` 或 `上下方向键 + Enter`）：

- **Kael**（*第零区中间人*）— 在第 02 区发布 *Blackout Protocol* 主线任务。
- **Sora**（*夜市商人*）— 出售医疗兴奋剂、超频电池（`+1 Max RAM`）、高膛线枪管改装（`+15 枪械 / +5 近战`）及限定外观配色。
- **Dr. Mara**（*义体医生*）— 提供急救治疗与义体植入：**Subdermal Plating**（`+30 Max HP`）、**Kerenzikov Reflexes**（`-25% 闪避冷却`）与 **Synaptic Parry Amp**（`+35% 弹反窗口`）。
- **Old Vance**（*桥底拾荒者*）— 第 04 区 *Power Core* 回收支线任务发布者。
- **Silas**（*公路浪客*）与 **街头市民** — 共有 14 种 NPC 像素原型活跃在街道与市场之中。

---

## 操作按键

| 按键 | 功能 |
| :--- | :--- |
| `A` / `D` 或 `左` / `右` | 水平左右移动 |
| `W` / `S` 或 `上` / `下` | 调整景深（`Z` 轴）及攀爬梯子/消防梯/井盖 |
| `Space` | 跳跃（支持可控跳跃高度、土狼时间与输入缓冲） |
| `鼠标左键` / `J` | 三段近战连击（每次命中充能 `+20%` 副武器） |
| `鼠标右键` / `K` | 弹反黄色预警攻击（成功 `+40%` 副武器能量） |
| `Shift` / `L` | 无敌帧闪避翻滚（规避红色攻击充能 `+35%`） |
| `F` / `鼠标中键` | 发射充能副武器 / 贴脸处决 |
| `E` | 交互 / 对话 / 商店 / 换装镜 / 地铁 / 推动垃圾箱（`E + A/D`） |
| `Q` | Wingman RAM 黑客入侵（门禁、探照灯、接线箱、无人机） |
| `V` | 切换镜头焦距预设（`Close` / `Cinematic Default` / `Wide`） |
| `Tab` | 打开/关闭 **Wingman PDA**（任务目标、世界观日志、背包、升级、换装、按键说明） |
| `Esc` | 战术暂停菜单 |
| `F3` | 切换调试信息浮窗（FPS、坐标、所在街区、时间倍率） |
| `F4` | 切换无敌模式（God Mode） |

---

## 渲染管线与资产工具链

### 10 个自定义 GLSL 着色器（`shaders/`）

| 着色器文件 | 作用 |
| :--- | :--- |
| `noir_sky.gdshader` | 多生态大气天空穹顶，支持雾霭渐变、日落余晖与探照灯光束 |
| `wet_asphalt.gdshader` | 世界空间 PBR 湿沥青（`Asphalt019`）与人行道混凝土（`Concrete034`），带有自然水洼与 SSR 镜面反射 |
| `pbr_outskirts_ground.gdshader` | 郊区金色黄昏地面 PBR 着色器（`Ground037`），采用双尺度抗平铺采样 |
| `weathered_wall.gdshader` | 三平面程序化建筑墙面（混凝土板、砖墙、波纹金属、下水道内壁、雨水污渍与底部潮湿变暗） |
| `skyline_tower.gdshader` | 中远景 3D 摩天大楼着色器，呈现稀疏微光窗户与基于深度的雾化融合 |
| `recessed_window_interior.gdshader` | 凹陷室内窗户着色器，包含百叶窗、窗帘与室内家具剪影 |
| `pixel_palette_swap.gdshader` | 像素精灵最近邻采样与 GPU 实时换色，具备漫反射上限控制与轮廓边缘光 |
| `volumetric_beam.gdshader` | 基于 Fresnel 柔边衰减的加色混合车灯与探照灯体积光锥 |
| `ground_light_pool.gdshader` | 投射在湿滑路面上的柔和双瓣车灯光斑 |
| `foliage_sway.gdshader` | 郊区草丛的顶点风吹摇曳与程序化叶片裁剪着色器 |

### Blender 3D 模型与 Python 工具脚本

- **12 个 `.glb` 3D 模型**（`assets/models/`）：`alley_dumpster.glb`、`gantry_arch_gears.glb`、`grated_overpass_bridge.glb`、`hanging_lantern_wire.glb`、`loot_crate.glb`、`oil_drum_fire.glb`、`retro_car_80s.glb`、`rooftop_deck_truss.glb`、`security_gantry.glb`、`shop_kiosk_detailed.glb`、`street_clutter_kit.glb`、`streetlamp_double.glb`。
- **Python 工具集**（`tools/`）：
  - `fetch_assets.py` — 下载与解压 CC0 像素包、本地压缩包及 PBR 贴图，并生成索引 445 张 PNG 的 `assets/packs/manifest.json`。
  - `fetch_fonts.py` — 下载 `Silkscreen`、`VT323` 与 `Chakra Petch` TTF 字体。
  - `generate_blender_assets.py` 与 `generate_blender_kit_v2.py` — 通过无头 Blender CLI 批量生成 `.glb` 建筑与道具套件。
  - `build_arthur_sprites.py` 与 `build_npc_sprites.py` — 程序化生成 Arthur（`71×67`）及 8 种 NPC 原型的 16-bit 像素精灵表。

---

## 项目结构

```text
.
├── project.godot              # Godot 4.3 Forward+ 配置、按键映射、全局单例与物理层
├── scenes/
│   └── main.tscn              # 主入口场景与环境/光照初始化
├── shaders/                   # 10 个自定义空间与天空 GLSL 着色器
├── src/
│   ├── components/            # CombatComponent、HealthComponent、HackableComponent
│   ├── core/                  # GameState、SaveManager、DialogueDatabase、PixelArtFactory
│   ├── entities/
│   │   ├── enemies/           # EnemyBase、EnemyEnforcer、EnemyDrone、EnemyBoss
│   │   ├── npcs/              # NPCContact、BackgroundCitizen
│   │   └── player/            # Player3D、CameraRig3D
│   ├── ui/                    # GameHUD、WingmanPDAUI、DialogueUI、SafehouseUI、WardrobeUI、MetroUI、MainMenuUI、PauseMenuUI、CustomizePanel
│   └── world/                 # DistrictBuilder、BiomeMoodController、InteractableProp、Ladder3D、SafehousePad、VfxFactory
├── assets/
│   ├── fonts/                 # Silkscreen、VT323、ChakraPetch 字体文件
│   ├── models/                # 12 个 Blender 导出的 .glb 建筑与道具模型
│   ├── packs/                 # 解压后的像素资源包与 manifest.json
│   ├── sprites/               # Arthur、NPC、柔和烟雾 VFX 与覆盖精灵条
│   ├── textures_pbr/          # AmbientCG Asphalt019、Concrete034、Ground037 PBR 贴图
│   └── themes/                # cyber_pixel_theme.tres
└── tools/                     # 资源抓取、Blender GLB 生成与程序化精灵脚本
```

---

## 快速开始

### 1. 在 Godot 引擎中运行

1. 安装 **Godot 4.3+**（支持 Standard / Forward+ 渲染器）。
2. 在 Godot 项目管理器中导入包含 [`project.godot`](project.godot) 的项目目录。
3. 按下 **F5**（或运行 [`scenes/main.tscn`](scenes/main.tscn)）即可启动 **SECTOR ZERO**。

### 2. 可选资源与 Blender 生成管线

所有 `.glb` 模型、字体、精灵图与解包资源均已随仓库附带。如需手动重新生成：

```bash
# 同步/解压资源包并重建 assets/packs/manifest.json
python3 tools/fetch_assets.py

# 下载复古像素/赛博字体（含离线回退机制）
python3 tools/fetch_fonts.py

# 重新生成 Arthur 与 NPC 程序化像素精灵表（需安装 Pillow）
python3 tools/build_arthur_sprites.py
python3 tools/build_npc_sprites.py

# 通过无头 Blender CLI 重新导出 3D .glb 建筑与道具模型
blender --background --python tools/generate_blender_assets.py
blender --background --python tools/generate_blender_kit_v2.py
```

---

## 资源致谢

- **像素环境与角色素材包**：OpenGameArt CC0（ansimuz 创作的 *Warped City* 与 *Cyberpunk Street Environment*）及 [CraftPix Free Assets](https://craftpix.net/file-licenses/)（*Cyberpunk Sprites*、*Bosses*、*City Enemies*、*Industrial Zone*、*Sci-Fi Antagonists*、*Townspeople Cyberpunk*）。
- **PBR 材质贴图**：AmbientCG（`Asphalt019`、`Concrete034`、`Ground037`）。
- **字体排版**：Google Fonts（`Silkscreen`、`VT323`、`Chakra Petch`）。
- **自研 3D 模型、着色器与程序化精灵**：本仓库内基于 Blender Python CLI、GLSL 与 Godot 4.3 GDScript 构建。
