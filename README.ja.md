<div align="center">

<img src="docs/banner.svg" alt="SECTOR ZERO — 2.5D サイバーパンク・アクションRPG" width="100%" />

<br />

[English](README.md) · [🇮🇷 فارسی](README.fa.md) · [🇨🇳 简体中文](README.zh.md) · **🇯🇵 日本語** · [🇫🇷 Français](README.fr.md) · [🇪🇸 Español](README.es.md)

<br />

![Godot 4.3+](https://img.shields.io/badge/Godot-4.3%2B%20Forward%2B-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/Code-GDScript-4ecdc4?style=for-the-badge)
![GLSL Shaders](https://img.shields.io/badge/Shaders-10%20Custom%20GLSL-ffae52?style=for-the-badge)
![Blender GLB](https://img.shields.io/badge/3D%20Kit-12%20Blender%20GLB-ff4fd8?style=for-the-badge&logo=blender&logoColor=white)
![6 Languages](https://img.shields.io/badge/Docs-6%20Languages-9fd8e8?style=for-the-badge)

<p>
  <strong>SECTOR ZERO</strong>（<code>terayber</code>）は、<strong>Godot 4.3（Forward+）</strong>で構築された 2.5D サイバーノワール・アクションRPG／メトロイドヴァニアのプロトタイプです。ドット絵キャラクターとリアルな 3D 都市の奥行き、SSR による濡れたアスファルト反射、ボリュメトリック照明、パリィ＆ドッジ主体の戦術的バトル、そして GPU によるリアルタイムパレットスワップを融合させています。
</p>

</div>

---

## 目次

- [概要とビジュアル](#概要とビジュアル)
- [ゲームプレイと戦闘](#ゲームプレイと戦闘)
- [都市エリアとバイオーム](#都市エリアとバイオーム)
- [プレイアブルキャラとカスタマイズ](#プレイアブルキャラとカスタマイズ)
- [エネミー・ボス・NPC](#エネミーボスnpc)
- [操作方法](#操作方法)
- [シェーダーと制作パイプライン](#シェーダーと制作パイプライン)
- [プロジェクト構成](#プロジェクト構成)
- [はじめに](#はじめに)
- [アセットクレジット](#アセットクレジット)

---

## 概要とビジュアル

**SECTOR ZERO** は、ドット絵アニメーションストリップ（`TEXTURE_FILTER_NEAREST` の `AnimatedSprite3D`）と Blender 製の `.glb` 3D 建築アセットを、シームレスな多層都市コリドー内に融合させています：

- **真の 2.5D 奥行き表現**：横移動（`X`）に加え、歩道や車道の手前・奥（`Z` 軸 `-1.75` 〜 `1.05`）への移動、非常階段・壁面はしご・地下下水道ハッチ（`Ladder3D`）の昇降、多層構造の屋内エリア探索に対応。
- **ノワールな雨夜の空気感**：スクリーンスペース反射（`SSR`）、SSAO、SSIL、ACES トーンマッピング、風で斜めに降る GPU 雨粒、路面の雨しぶきリング、ボリュメトリックフォグ、滑らかなスモークパーティクル（`VfxFactory`）を実装。
- **6 層パララックス都市**：前景シルエット、プレイ可能な街路と高架キャットウォーク、奥行きのある店舗ウィンドウ内装、中景のプロムナード住民と屋台、走行車両とモノレール高架、霧に霞む遠景の高層ビル群で構成されています。

---

## ゲームプレイと戦闘

アーカム系アクション着想の戦術的な戦闘システムは [`CombatComponent`](src/components/combat_component.gd) に実装されています：

| アクション | 入力 | 詳細 |
| :--- | :--- | :--- |
| **3段近接コンボ** | `左クリック` / `J` | 基本ダメージ `18 / 22 / 32`（Weapon Mk.II で `+10`、Sora のライフリング強化で `+5`）、ヒット毎にサイドアームエネルギー `+20%`、ヒットストップ＆火花 VFX |
| **パリィカウンター** | `右クリック` / `K` | **黄色**予兆攻撃を弾き返す（受付 `0.34s`、Synaptic Parry Amp で `+35%`）、`2.3s` スタン（スタン中 `1.45×` 会心）、エネルギー `+40%` |
| **ドッジロール（無敵時間）** | `Shift` / `L` | **赤色**ガード不能攻撃を回避（`0.32s` 無敵時間、Kerenzikov Reflexes でクールダウン `-25%`）、残像エフェクト、エネルギー `+35%` |
| **チャージサイドアーム / フィニッシャー** | `F` / `中クリック` | チャージ `100%` で発射。遠距離（最大 `14m`）は基本 `55` ダメージ、`2.65m` 以内では基本 `90` ダメージの **接射フィニッシャー** |
| **Wingman RAM ハッキング** | `Q` | 自動回復する RAM を消費し、レーザーゲート・監視サーチライト・地下ジャンクションボックスの解除やドローンの EMP スタン（`4.0s`）を実行 |
| **スローモーションチュートリアル** | 自動発生 | 初回の黄色（パリィ）および赤色（ドッジ）攻撃予兆時に、一度限りのスローモーションガイドを表示 |

### セーフハウス建設と進行要素

**ルーフトップ・セーフハウス**（`District 01`）では、**Scrap**・**Data Chips**・**Power Cells**・**Med-Stims** を集めて 4 つの施設を建設し、装備をクラフトできます：

- **Power Generator**（`10 Scrap, 1 Power Cell`）— 屋上電源網を復旧し、作業灯を点灯。
- **Tactical Workbench**（`15 Scrap`）— **Weapon Upgrade Mk.II** と携帯 **Med-Stims** のクラフトを解放。
- **Ripperdoc Rig**（`20 Scrap, 2 Data Chips`）— **Dr. Mara** を屋上へ招致し、`+25 Max HP` ＆ `+1 RAM` を付与。
- **Floodlight Turret**（`15 Scrap, 1 Data Chip`）— 屋上外周アプローチを強力に照射。

---

## 都市エリアとバイオーム

[`BiomeMoodController`](src/world/biome_mood_controller.gd) が、**7 つの連結エリア**（`GameState.DISTRICTS`）および地下メンテナンス通路の探索に応じて、空のグラデーション・フォグ・太陽/月光の角度・遠景ヘイズを **5 種類の環境プロファイル**（`outskirts`, `city`, `bunker`, `tmart`, `clinic`）間で滑らかに補間します：

| エリア ID | 名称 | バイオーム | 主なランドマーク＆イベント |
| :--- | :--- | :--- | :--- |
| `outskirts` | **District 00 — ゴールデンアワー郊外** | Sunset Outskirts | 高速道路アプローチ、キャンパー拠点、低木林、揺れる草地、Silas（`メトロ駅`） |
| `safehouse` | **District 01 — 屋上セーフハウス** | Rainy City | 高台の拠点ハブ、ワードローブミラー、建設可能な 4 種の設備（`メトロ駅`） |
| `alley` | **District 02 — ネオン・レイン・アレイ** | Rainy City | フィクサー Kael（*Blackout Protocol*）、押せるダンプスター、非常階段、ゲート |
| `market` | **District 03 — ナイトマーケット通り** | Rainy City | ラーメン屋台、提灯ワイヤー、商人 Sora、Dr. Mara のクリニック入口（`メトロ駅`） |
| `cargo` | **District 04 — 工業カーゴヤード** | Rainy City | 高架下通路、Old Vance、コンテナ群、レーザーゲート、T-Mart 入口（`メトロ駅`） |
| `plaza` | **District 05 — トランジット高架＆ボス広場** | Rainy City | 地下鉄 04 号線隔壁、**Sector Juggernaut** ボス戦、バウンティウェーブ（`メトロ駅`） |
| `tmart` | **屋内 — 廃墟と化した T-Mart モール** | T-Mart Atrium | 崩壊した多層商業アトリウム、中二階バトル、**Chrome Warden** ボス戦 |
| `sewers` / `clinic` | **地下下水道＆裏通りクリニック** | Bunker / Clinic | 第 2〜4 区画を結ぶ地下保守トンネルと Dr. Mara のサイバーウェア診療所 |

> **メトロ・ファストトラベル**：`MetroUI` を使って `outskirts`、`safehouse`、`market`、`cargo`、`plaza` 間を高速移動したり、リプレイ可能な **バウンティウェーブ（Bounty Waves）** を展開できます。

---

## プレイアブルキャラとカスタマイズ

**メインメニュー**、**屋上ワードローブミラー**、または **Wingman PDA（`Tab`）** から、主人公・カラー・発光アクセントをリアルタイムで変更でき、[`SaveManager`](src/core/save_manager.gd) によって `user://sector_zero_save.json` へ自動保存されます：

- **2 人のプレイアブルアーキタイプ**：
  - **VEX** — *サイバーランナー*（標準カラー：シアン）
  - **ARTHUR** — *アウトロー・ドリフター*（RDR2 着想のサイバードリフター、`assets/sprites/arthur/` に専用 16-bit スプライト収録）
- **リアルタイム GPU パレットスワップ**（[`pixel_palette_swap.gdshader`](shaders/pixel_palette_swap.gdshader)）：
  - **コート／ジャケット 11 色**（初期 9 色 + Sora ショップで 2 色解放：*Hologram Gold*, *Cobalt Synth*）
  - **帽子／ヘア 11 色**（初期 9 色 + Sora ショップで 2 色解放：*Plasma Pink*, *Acid Emerald*）
  - **トリム配色 6 種**（*Worn Leather*, *Carbon Slate*, *Outlaw Crimson*, *Synth Lavender*, *Hazard Amber*, *Neon Crimson*）
  - **サイバー発光アクセント 4 色**（*Cyan*, *Amber*, *Magenta*, *Emerald*）＋ **コンパニオン・ミニドローン** 表示切替

---

## エネミー・ボス・NPC

### エネミー一覧

- **6 種の地上エンフォーサー**（[`EnemyEnforcer`](src/entities/enemies/enemy_enforcer.gd)）：
  `bat_brawler`, `skater_dasher`, `pistol_gunner`, `heavy_trooper`, `cyber_rifler`, `blade_dasher` — 個別の HP・移動速度・攻撃レンジ・近接/突進/射撃パターンと黄/赤予兆を搭載。
- **ホバリング・セキュリティドローン**（[`EnemyDrone`](src/entities/enemies/enemy_drone.gd)）：空中巡回しながらガード不能（赤）レーザーバーストを発射。`Q` でハックすると `4.0s` の EMP スタン状態に。
- **2 体のマルチフェーズ・ボス**（[`EnemyBoss`](src/entities/enemies/enemy_boss.gd)）：
  1. **Sector Juggernaut**（*第 05 区高架広場*、`260 HP`）— パリィ可能な斬撃とガード不能の突進衝撃波を交互に繰り出し、`60% HP` 以下で増援を要請。
  2. **Chrome Warden // T-Mart**（*T-Mart アトリウム*、`290 HP`）— 3 連レーザーオーブ、全方位衝撃波、ダッシュ斬撃の 3 手ローテーション。`55% HP` 以下で増援を要請。

### ネームド NPC と分岐ダイアログ

[`DialogueUI`](src/ui/dialogue_ui.gd) と [`DialogueDatabase`](src/core/dialogue_database.gd) により、レトロなボイスシンセ SE 付きのタイプライター演出と、マウス／キーボード（`1〜4` または `上下キー + Enter`）対応の分岐選択肢を実装しています：

- **Kael**（*セクター・ゼロのフィクサー*）— 第 02 区でミッション *Blackout Protocol* を依頼。
- **Sora**（*ナイトマーケット商人*）— Med-Stim、Overclock Cell（`+1 Max RAM`）、High-Caliber Rifling（`+15 銃撃 / +5 近接`）、追加パレットを販売。
- **Dr. Mara**（*リパードク*）— 体力回復およびインプラント施術：**Subdermal Plating**（`+30 Max HP`）、**Kerenzikov Reflexes**（`ドッジCD -25%`）、**Synaptic Parry Amp**（`パリィ受付 +35%`）。
- **Old Vance**（*高架下のスカベンジャー*）— 第 04 区で *Power Core* 回収クエストを提供。
- **Silas**（*ハイウェイの放浪者*）＆ **街の住民たち** — 全 14 種の NPC スプライトで街並みに生活感を演出。

---

## 操作方法

| キー／ボタン | アクション |
| :--- | :--- |
| `A` / `D` または `←` / `→` | 左右移動 |
| `W` / `S` または `↑` / `↓` | 奥行き（`Z` 軸）移動・はしご／非常階段／ハッチ昇降 |
| `Space` | ジャンプ（可変高度・コヨーテタイム・先行入力対応） |
| `左クリック` / `J` | 3 段近接コンボ（ヒット毎にサイドアーム `+20%`） |
| `右クリック` / `K` | 黄色予兆攻撃のパリィ（成功で `+40%` チャージ） |
| `Shift` / `L` | 無敵時間付きドッジロール（赤攻撃回避で `+35%` チャージ） |
| `F` / `中クリック` | チャージサイドアーム射撃 / 至近距離フィニッシャー |
| `E` | 調べる / 会話 / ショップ / ワードローブ / メトロ / コンテナ押し（`E + A/D`） |
| `Q` | Wingman RAM ハッキング（ゲート・サーチライト・配電盤・ドローン） |
| `V` | カメラ画角プリセット切替（`Close` / `Cinematic Default` / `Wide`） |
| `Tab` | **Wingman PDA** 開閉（`Objectives`, `Lore Logs`, `Inventory`, `Upgrades`, `Customize`, `Controls`） |
| `Esc` | ポーズメニュー |
| `F3` | デバッグオーバーレイ表示切替（FPS・座標・エリア・タイムスケール） |
| `F4` | ゴッドモード（無敵）切替 |

---

## シェーダーと制作パイプライン

### 10 種のカスタム GLSL シェーダー（`shaders/`）

| シェーダー | 役割 |
| :--- | :--- |
| `noir_sky.gdshader` | スモッググラデーション・夕陽グロー・サーチライト対応のマルチバイオーム天球シェーダー |
| `wet_asphalt.gdshader` | ワールド空間 PBR 濡れアスファルト（`Asphalt019`）＆歩道（`Concrete034`）と滑らかな SSR 水たまり反射 |
| `pbr_outskirts_ground.gdshader` | 郊外向けデュアルスケール・アンチタイリング PBR 地面シェーダー（`Ground037`） |
| `weathered_wall.gdshader` | コンクリート・煉瓦・リブ鋼板・下水道壁・雨だれ汚れ・地面際の湿潤表現を備えたトライプラナー壁面シェーダー |
| `skyline_tower.gdshader` | 低コントラストな窓明かりと深度ベースのフォグ融合を備えた中〜遠景スカイラインタワー |
| `recessed_window_interior.gdshader` | ブラインド・カーテン・家具シルエットを描画する奥行き付き室内ウィンドウ |
| `pixel_palette_swap.gdshader` | ドット絵のニアレストネイバー補間・動的パレット置換・上限付きディフューズ＆リムライト |
| `volumetric_beam.gdshader` | 車両ヘッドライトやサーチライト向けの加算・フレネル減衰ボリュメトリック光錐 |
| `ground_light_pool.gdshader` | 濡れたアスファルト上に広がる 2 灯式ヘッドライトの柔らかな路面反射プール |
| `foliage_sway.gdshader` | 郊外エリア草むら用の頂点風揺れ＆プロシージャル草葉マスク |

### Blender 3D モデル＆Python ツール群

- **12 種の `.glb` モデル**（`assets/models/`）：`alley_dumpster.glb`, `gantry_arch_gears.glb`, `grated_overpass_bridge.glb`, `hanging_lantern_wire.glb`, `loot_crate.glb`, `oil_drum_fire.glb`, `retro_car_80s.glb`, `rooftop_deck_truss.glb`, `security_gantry.glb`, `shop_kiosk_detailed.glb`, `street_clutter_kit.glb`, `streetlamp_double.glb`。
- **Python ツール**（`tools/`）：
  - `fetch_assets.py` — CC0 スプライトパック・ローカルアーカイブ・PBR テクスチャの取得/展開、および 445 枚の PNG を索引化した `assets/packs/manifest.json` の生成。
  - `fetch_fonts.py` — `Silkscreen`、`VT323`、`Chakra Petch` フォントの取得。
  - `generate_blender_assets.py` ＆ `generate_blender_kit_v2.py` — ヘッドレス Blender CLI による `.glb` 建築＆プロップ生成。
  - `build_arthur_sprites.py` ＆ `build_npc_sprites.py` — Arthur（`71×67`）および 8 種の NPC アーキタイプ用 16-bit ドット絵の自動生成。

---

## プロジェクト構成

```text
.
├── project.godot              # Godot 4.3 Forward+ 設定・入力マップ・オートロード・物理レイヤー
├── scenes/
│   └── main.tscn              # メインシーン＆環境・ライティング初期化
├── shaders/                   # 10 種の空間・スカイ GLSL シェーダー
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
│   ├── fonts/                 # Silkscreen, VT323, ChakraPetch TTF フォント
│   ├── models/                # Blender 出力の 12 種の .glb モデル
│   ├── packs/                 # 展開済みドット絵パック＆ manifest.json
│   ├── sprites/               # Arthur, NPC, ソフトスモーク VFX, 上書き用スプライト
│   ├── textures_pbr/          # AmbientCG Asphalt019, Concrete034, Ground037 PBR マップ
│   └── themes/                # cyber_pixel_theme.tres
└── tools/                     # アセット取得・Blender GLB・プロシージャルスプライト生成スクリプト
```

---

## はじめに

### 1. Godot エンジンで実行

1. **Godot 4.3+**（Forward+ 対応版）をインストールします。
2. Godot プロジェクトマネージャーから [`project.godot`](project.godot) を含むフォルダを開きます。
3. **F5** キーを押すか、[`scenes/main.tscn`](scenes/main.tscn) を実行して **SECTOR ZERO** を起動します。

### 2. アセット＆Blender ツールチェーン（任意）

生成済みの `.glb` モデル・フォント・スプライト・展開済みパックはすべてリポジトリに含まれています。手動で再生成したい場合は以下を実行してください：

```bash
# アセットパックの同期・展開および assets/packs/manifest.json の再構築
python3 tools/fetch_assets.py

# レトロ／サイバーパンクフォントの取得（オフライン時はローカルフォントへフォールバック）
python3 tools/fetch_fonts.py

# Arthur と NPC のプロシージャル・ドット絵を再生成（Pillow が必要）
python3 tools/build_arthur_sprites.py
python3 tools/build_npc_sprites.py

# ヘッドレス Blender 経由で 3D .glb 建築＆プロップモデルを再出力
blender --background --python tools/generate_blender_assets.py
blender --background --python tools/generate_blender_kit_v2.py
```

---

## アセットクレジット

- **ドット絵環境＆キャラクターパック**：OpenGameArt CC0（ansimuz 氏による *Warped City* ＆ *Cyberpunk Street Environment*）および [CraftPix Free Assets](https://craftpix.net/file-licenses/)（*Cyberpunk Sprites*, *Bosses*, *City Enemies*, *Industrial Zone*, *Sci-Fi Antagonists*, *Townspeople Cyberpunk*）。
- **PBR サーフェスマップ**：AmbientCG（`Asphalt019`, `Concrete034`, `Ground037`）。
- **タイポグラフィ**：Google Fonts（`Silkscreen`, `VT323`, `Chakra Petch`）。
- **オリジナル 3D モデル・シェーダー・プロシージャルスプライト**：Blender Python CLI、GLSL、Godot 4.3 GDScript によりリポジトリ内で制作。
