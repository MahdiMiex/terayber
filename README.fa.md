<div align="center">

<img src="docs/banner.svg" alt="SECTOR ZERO — اکشن-نقش‌آفرینی سایبرپانک ۲.۵ بعدی" width="100%" />

<br />

[English](README.md) · **🇮🇷 فارسی** · [🇨🇳 简体中文](README.zh.md) · [🇯🇵 日本語](README.ja.md) · [🇫🇷 Français](README.fr.md) · [🇪🇸 Español](README.es.md)

<br />

![Godot 4.3+](https://img.shields.io/badge/Godot-4.3%2B%20Forward%2B-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/Code-GDScript-4ecdc4?style=for-the-badge)
![GLSL Shaders](https://img.shields.io/badge/Shaders-10%20Custom%20GLSL-ffae52?style=for-the-badge)
![Blender GLB](https://img.shields.io/badge/3D%20Kit-12%20Blender%20GLB-ff4fd8?style=for-the-badge&logo=blender&logoColor=white)
![6 Languages](https://img.shields.io/badge/Docs-6%20Languages-9fd8e8?style=for-the-badge)

</div>

<div dir="rtl">

> **SECTOR ZERO** (`terayber`) یک بازی اکشن-نقش‌آفرینی و مترویدونیای سایبرپانک/نوآر **۲.۵ بعدی** ساخته‌شده با موتور **Godot 4.3 (Forward+)** است؛ ترکیبی از کاراکترهای پیکسلی دقیق درون یک کلان‌شهر سه‌بعدی بارانی با آسفالت خیس و بازتاب SSR، نورپردازی حجمی، مبارزات تاکتیکی مبتنی بر پری و جاخالی، و تغییر رنگ زنده روی GPU.

</div>

---

## فهرست مطالب

- [معرفی و هویت بصری](#معرفی-و-هویت-بصری)
- [گیم‌پلی و سیستم مبارزه](#گیمپلی-و-سیستم-مبارزه)
- [مناطق شهر و بایوم‌های پویا](#مناطق-شهر-و-بایومهای-پویا)
- [شخصیت‌های قابل‌بازی و شخصی‌سازی](#شخصیتهای-قابلبازی-و-شخصیسازی)
- [دشمنان، باس‌ها و NPCها](#دشمنان-باسها-و-npcها)
- [کنترل‌های بازی](#کنترلهای-بازی)
- [رندرینگ، شیدرها و خط تولید سه‌بعدی](#رندرینگ-شیدرها-و-خط-تولید-سهبعدی)
- [ساختار پروژه](#ساختار-پروژه)
- [راه‌اندازی و اجرا](#راهاندازی-و-اجرا)
- [منابع و اعتبار دارایی‌ها](#منابع-و-اعتبار-داراییها)

---

## معرفی و هویت بصری

پروژه **SECTOR ZERO** انیمیشن‌های پیکسلی دو‌بعدی (`AnimatedSprite3D` با فیلتر `TEXTURE_FILTER_NEAREST`) را با معماری سه‌بعدی ساخته‌شده در بلندر (`.glb`) در یک شهر پیوسته و چندلایه ترکیب می‌کند:

- **عمق واقعی ۲.۵ بعدی**: حرکت افقی در محور `X` و جابه‌جایی در عمق خیابان (`Z` بین `-1.75` تا `1.05`)، بالارفتن از پله‌های فرار اضطراری، نردبان‌های دیواری و دریچه‌های فاضلاب زیرزمینی (`Ladder3D`) و ورود به فضاهای داخلی چندطبقه.
- **اتمسفر سایبر-نوآر**: بازتاب‌های سطح خیس (`SSR`)، سایه‌زنی محیطی (`SSAO`)، نور غیرمستقیم (`SSIL`)، نگاشت رنگ ACES، قطرات باران زاویه‌دار GPU، حلقه‌های پاشش آب روی آسفالت، مه حجمی و دود نرم رویه‌ای (`VfxFactory`).
- **شهر ۶ لایه با پارالاکس**: سیلوئت‌های پیش‌زمینه، خیابان قابل‌بازی و پل‌های هوایی، ویترین و فضای داخلی مغازه‌ها، پیاده‌روهای میانی با شهروندان و دکه‌های غذا، ترافیک خودروها و مونوریل هوایی، و آسمان‌خراش‌های مه‌آلود افق.

---

## گیم‌پلی و سیستم مبارزه

مبارزات بازی در [`CombatComponent`](src/components/combat_component.gd) با الهام از سیستم مبارزه تاکتیکی Arkham طراحی شده است:

| مکانیک | کلید | توضیحات |
| :--- | :--- | :--- |
| **کمبوی ۳ ضربه‌ای سرد** | `کلیک چپ` / `J` | واردکردن `18 / 22 / 32` آسیب پایه (`+10` با ارتقای سلاح Mk.II و `+5` با خان‌کشی Sora)، شارژ `+20%` سلاح کمری در هر ضربه، مکث ضربه و جرقه |
| **پری و ضدحمله** | `کلیک راست` / `K` | دفاع مقابل حملات هشدار **زرد** (بازه `0.34s` و `+35%` با ایمپلنت Synaptic Parry Amp)، گیج‌کردن دشمن برای `2.3s` (ضربه بحرانی `1.45×`) و شارژ `+40%` |
| **جاخالی (i-Frames)** | `Shift` / `L` | گریز از حملات **قرمز** غیرقابل‌دفاع (`0.32s` مصونیت، `-25%` کول‌داون با Kerenzikov Reflexes)، ایجاد پس‌تصویر و شارژ `+35%` سلاح |
| **شلیک شارژی / تمام‌کننده** | `F` / `کلیک وسط` | در شارژ `100%` شلیک با `55` آسیب از راه دور (تا `14m`) یا `90` آسیب **تمام‌کننده نزدیک** در فاصله زیر `2.65m` |
| **هک با RAM وینگ‌من** | `Q` | هک دروازه‌های لیزری، نورافکن‌های نگهبانی، جعبه‌های تقسیم زیرزمینی و غیرفعال‌سازی پهپادها (`4.0s` شوک EMP) |
| **آموزش صحنه‌آهسته** | خودکار | نمایش راهنمای صحنه‌آهسته یک‌باره هنگام اولین حمله زرد (پری) و قرمز (جاخالی) دشمنان |

### ساخت‌وساز در پناهگاه پشت‌بام و ارتقاها

در **پناهگاه پشت‌بام** (`District 01`) با جمع‌آوری **Scrap**، **Data Chips**، **Power Cells** و **Med-Stims** می‌توانید ۴ ایستگاه بسازید و تجهیزات بسازید:

- **ژنراتور برق (`Power Generator`)** (`10 Scrap, 1 Power Cell`) — بازگردانی برق پشت‌بام و روشن‌شدن چراغ‌های کار.
- **میز کار تاکتیکی (`Tactical Workbench`)** (`15 Scrap`) — بازکردن ساخت **Weapon Upgrade Mk.II** و **Med-Stim**.
- **تجهیزات ریپرداک (`Ripperdoc Rig`)** (`20 Scrap, 2 Data Chips`) — انتقال **دکتر مارا** به پشت‌بام و افزودن `+25 Max HP` و `+1 RAM`.
- **برجک نورافکن (`Floodlight Turret`)** (`15 Scrap, 1 Data Chip`) — روشن‌کردن حاشیه امنیتی پشت‌بام.

---

## مناطق شهر و بایوم‌های پویا

کنترلر [`BiomeMoodController`](src/world/biome_mood_controller.gd) رنگ آسمان، چگالی مه، زاویه نور خورشید/ماه و غبار افق را به‌صورت نرم میان **۵ پروفایل بایوم** (`outskirts`، `city`، `bunker`، `tmart`، `clinic`) جابه‌جا می‌کند تا **۷ بخش به‌هم‌پیوسته** (`GameState.DISTRICTS`) و تونل‌های زیرزمینی را تجربه کنید:

| شناسه منطقه | نام بخش | بایوم | ویژگی‌ها و رویدادهای کلیدی |
| :--- | :--- | :--- | :--- |
| `outskirts` | **بخش ۰۰ — حومه غروب طلایی** | Sunset Outskirts | جاده ورودی، کمپ، درختان کاج، چمن متحرک با باد، سایلاس (`ایستگاه مترو`) |
| `safehouse` | **بخش ۰۱ — پناهگاه پشت‌بام** | Rainy City | پایگاه مرکزی، آینه تغییر لباس، ۴ ایستگاه قابل‌ساخت (`ایستگاه مترو`) |
| `alley` | **بخش ۰۲ — کوچه بارانی نئونی** | Rainy City | قلمرو فیکسر کائل (ماموریت *Blackout Protocol*)، سطل‌های قابل‌هل‌دادن، دروازه‌های امنیتی |
| `market` | **بخش ۰۳ — بازار شبانه** | Rainy City | دکه‌های رامن، فانوس‌های آویزان، فروشگاه سورا و درِ کلینیک دکتر مارا (`ایستگاه مترو`) |
| `cargo` | **بخش ۰۴ — محوطه بار صنعتی** | Rainy City | زیرگذر اتوبان، ونس پیر، کانتینرها، دروازه‌های لیزری و ورودی T-Mart (`ایستگاه مترو`) |
| `plaza` | **بخش ۰۵ — پلازای ترانزیت و باس** | Rainy City | ورودی خط ۴ مترو، نبرد با باس **Sector Juggernaut** و موج‌های Bounty (`ایستگاه مترو`) |
| `tmart` | **فضای داخلی — مرکز خرید متروکه T-Mart** | T-Mart Atrium | تالار چندطبقه ویران‌شده و نبرد با باس **Chrome Warden** |
| `sewers` / `clinic` | **فاضلاب زیرزمینی و کلینیک مخفی** | Bunker / Clinic | تونل‌های تعمیراتی متصل‌کننده بخش‌های ۲ تا ۴ و کلینیک سایبرور دکتر مارا |

> **سفر سریع با مترو**: از طریق `MetroUI` بین ایستگاه‌های `outskirts`، `safehouse`، `market`، `cargo` و `plaza` سفر سریع انجام دهید یا **Bounty Wave** جدید فعال کنید.

---

## شخصیت‌های قابل‌بازی و شخصی‌سازی

امکان تغییر شخصیت، رنگ لباس و نور سایبری به‌صورت زنده از طریق **منوی اصلی**، **آینه پناهگاه** یا **PDA وینگ‌من (`Tab`)** فراهم است و تمام تنظیمات توسط [`SaveManager`](src/core/save_manager.gd) در مسیر `user://sector_zero_save.json` ذخیره می‌شود:

- **۲ آرکتایپ قابل‌بازی**:
  - **VEX** — *سایبر-رانر* (تم پیش‌فرض فیروزه‌ای)
  - **ARTHUR** — *آواره‌ی یاغی* (الهام‌گرفته از RDR2 با اسپرایت‌های ۱۶ بیتی اختصاصی در `assets/sprites/arthur/`)
- **تغییر رنگ زنده روی GPU** ([`pixel_palette_swap.gdshader`](shaders/pixel_palette_swap.gdshader)):
  - **۱۱ پالت کت / ژاکت** (۹ رنگ آزاد + ۲ رنگ قابل‌خرید از سورا: *Hologram Gold*، *Cobalt Synth*)
  - **۱۱ پالت کلاه / مو** (۹ رنگ آزاد + ۲ رنگ قابل‌خرید از سورا: *Plasma Pink*، *Acid Emerald*)
  - **۶ پالت یقه و جزئیات** (*Worn Leather*، *Carbon Slate*، *Outlaw Crimson*، *Synth Lavender*، *Hazard Amber*، *Neon Crimson*)
  - **۴ رنگ درخشش سایبری** (*Cyan*، *Amber*، *Magenta*، *Emerald*) + قابلیت فعال‌سازی **مینی‌پهپاد همراه**

---

## دشمنان، باس‌ها و NPCها

### فهرست نیروهای دشمن

- **۶ نوع سرباز زمینی** ([`EnemyEnforcer`](src/entities/enemies/enemy_enforcer.gd)):
  `bat_brawler`، `skater_dasher`، `pistol_gunner`، `heavy_trooper`، `cyber_rifler` و `blade_dasher` — هرکدام با جان، سرعت، برد و الگوی حمله متمایز و هشدارهای زرد/قرمز.
- **پهپاد امنیتی معلق** ([`EnemyDrone`](src/entities/enemies/enemy_drone.gd)): گشت‌زنی هوایی با شلیک لیزر غیرقابل‌دفاع (قرمز)؛ قابل هک با `Q` برای `4.0s` گیجی EMP.
- **۲ باس چندفازی** ([`EnemyBoss`](src/entities/enemies/enemy_boss.gd)):
  1. **Sector Juggernaut** (*پلازای بخش ۵*، `260 HP`) — ترکیب ضربات قابل‌پری و یورش/موج ضربه‌ای غیرقابل‌دفاع؛ فراخوانی نیروی کمکی در `60% HP`.
  2. **Chrome Warden // T-Mart** (*تالار T-Mart*، `290 HP`) — چرخه ۳ حرکتی شامل رگبار گوی لیزری، موج شوک شعاعی و یورش تیغه‌ای؛ نیروی کمکی در `55% HP`.

### شخصیت‌های کلیدی و گفت‌وگوهای شاخه‌ای

سیستم [`DialogueUI`](src/ui/dialogue_ui.gd) و [`DialogueDatabase`](src/core/dialogue_database.gd) دیالوگ‌های تایپ‌شونده با افکت صدای رترو و انتخاب گزینه با ماوس یا کیبورد (`1–4` یا `بالا/پایین + Enter`) ارائه می‌دهد:

- **کائل (`Kael`)** — فیکسر بخش صفر و ارائه‌دهنده ماموریت *Blackout Protocol* در کوچه نئونی.
- **سورا (`Sora`)** — فروشنده بازار شبانه؛ فروش Med-Stim، سلول رم اضافی (`+1 Max RAM`)، خان‌کشی سلاح (`+15 Gun / +5 Melee`) و پالت‌های رنگ.
- **دکتر مارا (`Dr. Mara`)** — ریپرداک؛ درمان و نصب ایمپلنت‌های **Subdermal Plating** (`+30 Max HP`)، **Kerenzikov Reflexes** (`-25%` کول‌داون جاخالی) و **Synaptic Parry Amp** (`+35%` پنجره پری).
- **ونس پیر (`Old Vance`)** — اسکونجر زیرگذر در بخش ۴ و ماموریت بازیابی *Power Core*.
- **سایلاس (`Silas`)** و **شهروندان عادی** — حضور در خیابان‌ها و بازارها با ۱۴ آرکتایپ پیکسلی.

---

## کنترل‌های بازی

| کلید | عملکرد |
| :--- | :--- |
| `A` / `D` یا `چپ` / `راست` | حرکت افقی |
| `W` / `S` یا `بالا` / `پایین` | جابه‌جایی در عمق (`Z`) و بالارفتن از نردبان و پله |
| `Space` | پرش (با پشتیبانی از Coyote Time و Jump Buffer) |
| `کلیک چپ` / `J` | کمبوی ۳ ضربه‌ای سرد (`+20%` شارژ سلاح کمری) |
| `کلیک راست` / `K` | پری مقابل حملات زرد (`+40%` شارژ سلاح کمری) |
| `Shift` / `L` | جاخالی با مصونیت لحظه‌ای (`+35%` شارژ مقابل حمله قرمز) |
| `F` / `کلیک وسط` | شلیک سلاح شارژی / ضربه تمام‌کننده نزدیک |
| `E` | تعامل / گفت‌وگو / فروشگاه / کمد لباس / مترو / هل‌دادن سطل (`E + A/D`) |
| `Q` | هک کردن دروازه‌ها، نورافکن‌ها، جعبه‌های تقسیم و پهپادها با RAM |
| `V` | تغییر زاویه و فاصله دوربین (`Close` / `Cinematic Default` / `Wide`) |
| `Tab` | باز و بسته کردن **Wingman PDA** (۶ تب: ماموریت‌ها، لاگ‌ها، کوله‌پشتی، ارتقاها، ظاهر، کنترل‌ها) |
| `Esc` | منوی توقف تاکتیکی |
| `F3` | نمایش اطلاعات دیباگ (FPS، مختصات، منطقه، مقیاس زمان) |
| `F4` | فعال‌سازی حالت شکست‌ناپذیری (God Mode) |

---

## رندرینگ، شیدرها و خط تولید سه‌بعدی

### ۱۰ شیدر اختصاصی GLSL (`shaders/`)

| نام شیدر | کاربرد |
| :--- | :--- |
| `noir_sky.gdshader` | گنبد آسمان چندبایومی با گرادیان مه، درخشش غروب خورشید و نور افکن‌ها |
| `wet_asphalt.gdshader` | آسفالت خیس PBR (`Asphalt019`) و پیاده‌رو بتنی (`Concrete034`) با گودال‌های آب و بازتاب SSR |
| `pbr_outskirts_ground.gdshader` | شیدر زمین حومه با بافت `Ground037` و حذف تکرار کاشی در دو مقیاس |
| `weathered_wall.gdshader` | شیدر رویه‌ای سه‌صفحه‌ای برای بتن، آجر، فلز شیاردار و دیوارهای فاضلاب با رد باران |
| `skyline_tower.gdshader` | برج‌های میانی و دوردست با پنجره‌های ظریف و محوشدگی تدریجی در مه |
| `recessed_window_interior.gdshader` | پنجره‌های عمق‌دار با پرده، کرکره و سیلوئت فضای داخلی روشن یا تاریک |
| `pixel_palette_swap.gdshader` | تغییر پالت رنگی پیکسل‌آرت با لبه‌های تیز و نورپردازی کنترل‌شده بدون سوختگی تصویر |
| `volumetric_beam.gdshader` | مخروط نور حجمی چراغ خودروها و نورافکن‌ها با لبه‌های نرم Fresnel |
| `ground_light_pool.gdshader` | بازتاب نرم دوگانه نور چراغ خودرو روی زمین خیس |
| `foliage_sway.gdshader` | تکان‌خوردن علف‌های حومه با باد در شیدر ورتکس |

### مدل‌های بلندر و ابزارهای پایتون

- **۱۲ مدل سه‌بعدی `.glb`** در مسیر `assets/models/`: شامل خودروی رترو دهه ۸۰، دروازه امنیتی، تیر چراغ دوتایی، بشکه آتش، دکه فروش، پل مشبک، فانوس‌های آویزان، جعبه لوت، سطل زباله و پکیج قطعات خیابانی.
- **اسکریپت‌های پایتون** (`tools/`):
  - `fetch_assets.py` — دریافت و استخراج بسته‌های پیکسلی و بافت‌های PBR و تولید `assets/packs/manifest.json` (شامل ۴۴۵ فایل PNG).
  - `fetch_fonts.py` — دانلود فونت‌های `Silkscreen`، `VT323` و `Chakra Petch`.
  - `generate_blender_assets.py` و `generate_blender_kit_v2.py` — ساخت خودکار فایل‌های `.glb` از طریق Blender CLI.
  - `build_arthur_sprites.py` و `build_npc_sprites.py` — تولید رویه‌ای اسپرایت‌های ۱۶ بیتی برای آرتور (`71×67`) و ۸ آرکتایپ NPC.

---

## ساختار پروژه

<div dir="ltr">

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

</div>

---

## راه‌اندازی و اجرا

### ۱. اجرا در موتور Godot

۱. موتور **Godot 4.3+** را نصب کنید.  
۲. پوشه پروژه حاوی [`project.godot`](project.godot) را در Project Manager باز کنید.  
۳. کلید **F5** را بزنید (یا [`scenes/main.tscn`](scenes/main.tscn) را اجرا کنید) تا **SECTOR ZERO** آغاز شود.

### ۲. ابزارهای اختیاری تولید دارایی‌ها

تمامی مدل‌های `.glb`، فونت‌ها و اسپرایت‌ها از قبل در مخزن قرار دارند. در صورت نیاز به بازسازی دستی:

<div dir="ltr">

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

</div>

---

## منابع و اعتبار دارایی‌ها

- **پک‌های پیکسل‌آرت و محیط**: OpenGameArt CC0 (*Warped City* و *Cyberpunk Street Environment* اثر ansimuz) و [CraftPix Free Assets](https://craftpix.net/file-licenses/) (*Cyberpunk Sprites*، *Bosses*، *City Enemies*، *Industrial Zone*، *Sci-Fi Antagonists*، *Townspeople Cyberpunk*).
- **بافت‌های PBR**: از مجموعه AmbientCG (`Asphalt019`، `Concrete034`، `Ground037`).
- **تایپوگرافی**: Google Fonts (`Silkscreen`، `VT323`، `Chakra Petch`).
- **مدل‌های سه‌بعدی، شیدرها و اسپرایت‌های اختصاصی**: توسعه‌یافته با Blender Python CLI، زبان GLSL و GDScript در گودو ۴.۳.
