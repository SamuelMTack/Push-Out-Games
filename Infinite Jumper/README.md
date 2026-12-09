# Infinite Jumper — SKY ASCEND (Godot 4.7)

A simple, bouncy, endlessly replayable **Infinite Platform Jumper** built for **Godot Engine 4.7** (`GL Compatibility`).  
Climb an endless procedural sky tower across **6 smoothly shifting altitude biomes**, collect Star Gems & power-ups, unlock **6 playable characters** (each with its own passive perk), and watch your character **automatically transform its image across 6 escalating evolution stages** as high as you get based on **Points & Platforms Passed** — with full support for uploading your own custom images live right inside the game!

## Key Features
- **Simple, Crisp Infinite Platform Jumping**:
  - Automatic responsive bounce when landing on platforms while descending, smooth air steering (`A`/`D`, `←`/`→`, or optional **Mouse Steering**), seamless **horizontal screen wrap-around** (with edge ghost rendering), rechargeable **Air-Hop** (`Space`/`W`/`↑`), and **Fast-Drop** (`S`/`↓`).
  - **Guaranteed-Reachable Procedural Generator**: Vertical spacing is strictly bounded below base jump height with safe wrap-aware horizontal reach and no impossible fragile-platform traps.
  - **6 Platform Types**:
    - **Standard** — Solid biome-tinted luminous platform.
    - **Moving** — Glides smoothly across a dotted horizontal track.
    - **Spring** — Coiled pad launching you `1.72×` higher, refilling Air-Hop, and boosting your combo!
    - **Fragile Cloud** — Pops into puffs after 1 crisp bounce (never placed as an inescapable gap).
    - **Gold Bonus** — Awards `+40` base bonus points (scaled by Combo & character multiplier) + Air-Hop refill.
    - **Pulse Boost** — Violet high-altitude pad bouncing `1.28×` higher with instant Air-Hop refill.
  - **Collectibles & 4 Power-Ups**: **Star Gems** (`+20` pts × combo), **Rocket Jetpack** (`JET`), **Spring Boots ×5** (`HOP`), **Star Magnet** (`MAG`), and **Cloud Shield** (`SHD` — automatic fall-save bounce!).
- **6 Unlockable Characters** (`36` transparent `512×512` RGBA evolution sprites total!):
  - Unlock by spending cumulative **Bank Points** earned from every run — **OR** instantly via the single-run **Platforms Passed skill shortcut** (whichever comes first!).
  - An instant **`UNLOCK & PLAY NOW`** button even pops up right on the **Game Over** screen as soon as you can afford your next character!
- **Dynamic Character Image Evolution (Points & Platforms Passed)**:
  - Every character ships with **6 unique evolution images** (`Stage I` → `Stage VI`), transforming mid-air with an expanding shockwave ring, radial sky flash, sparkle burst, elastic pop animation, harmonic fanfare chime, and floating top banner!
  - **Live Evolution Monitor HUD** on the right side of gameplay displays your current form portrait, dual **`Points`** and **`Platforms Passed`** progress bars with live checkmarks, and a 6-stage thumbnail strip.
  - **Altitude Milestone Gate Lines** span the climbing tower showing each upcoming image evolution threshold.
  - **4 Configurable Evolution Rules** (click the rule pill right on the HUD, Home screen, or Settings):
    - `PTS & PLATS` *(default)* — Must meet **both** Points AND Platforms Passed.
    - `PTS OR PLATS` — Evolves as soon as **either** bar fills.
    - `POINTS ONLY` — Evolves by run Points alone.
    - `PLATFORMS ONLY` — Evolves by Platforms Passed alone.
  - **Ascension Overdrive (`+1, +2, ...`)**: Climbing past Stage VI triggers endless bonus Ascension pulses every `+1,000 Pts` & `+45 Platforms`!
- **Swap Any Character / Stage Image Live!**:
  - Click **`UPLOAD IMAGES (E)`** on the Main Menu, **`EDIT`** on any character card, **`SWAP IMAGES`** in the gameplay HUD, or **`CUSTOMIZE CHARACTER IMAGES (LIVE!)`** inside the Pause Menu to hot-swap sprites immediately — even mid-run!
  - Supports **Desktop native file picker**, **HTML5 Web export upload (`JavaScriptBridge`)**, **Drag & Drop** (`.png`, `.jpg`, `.jpeg`, `.webp`), **Auto-Remove Solid Background** (corner flood-fill + tolerance slider), **4 Frame Styles** (`Cutout`, `Circle`, `Neon Card`, `Fit Full`), custom character/stage names, custom **Points** & **Platforms** thresholds, **In-Game Size** slider, and **`Upload to All 6...`**.
  - Also fully editable in the Godot Inspector via **`res://config/jumper_pack.tres`** — including adding **more than 6** evolution stages per character!

## Controls
- `A` / `D` or `←` / `→` — Move left / right (wraps smoothly across screen edges)
- `Mouse / Touch Drag` — Optional cursor steering (toggle always-on in **Settings**)
- `Space` / `W` / `↑` *(or Left Click)* — **Air-Hop** mid-air boost (recharges every 2 landings or on Springs/Gold pads)
- `S` / `↓` — Fast-Drop descent
- `R` — Quick restart run
- `P` / `Esc` — Pause & Live Image Swap
- `E` *(Main Menu)* — Open Character & Stage Image Customizer

## The 6 Unlockable Characters

| # | Character | Theme | Rarity | Unlock Cost | Alt Skill Unlock | Passive Perk |
| :-: | :--- | :--- | :---: | :---: | :---: | :--- |
| 1 | **Hopper Pip** | Sky Slime | `STARTER` | Free | — | **Balanced Bounce** — Smooth all-around control |
| 2 | **Mochi Neko** | Cloud Cat | `RARE` | `250 PTS` | `25 Plats` | **Nimble Stride** — `+14%` Air Speed & `+15%` Magnet |
| 3 | **Bolt B-09** | Turbo Bot | `RARE` | `650 PTS` | `45 Plats` | **Hydraulic Springs** — `+9%` Jump Power |
| 4 | **Luma Fox** | Star Kitsune | `EPIC` | `1,400 PTS` | `70 Plats` | **Starlight Fortune** — `+22%` Points & `1.5×` Magnet |
| 5 | **Ember Drake** | Sky Dragon | `EPIC` | `2,600 PTS` | `100 Plats` | **Twin Wing-Flap** — `+1` Air-Hop Charge & `+10%` Points |
| 6 | **Nova Seraph** | Astral Sprite | `LEGENDARY` | `4,200 PTS` | `140 Plats` | **Celestial Aegis** — Free Cloud Shield every run & `+25%` Points |

## Default Evolution Thresholds & Sky Biomes

| Stage | Points Required | Platforms Passed | Sky Biome |
| :---: | :---: | :---: | :--- |
| **Stage I** | `0` | `0` | Sunlit Meadow Sky |
| **Stage II** | `100` | `8` | Golden Cloudline |
| **Stage III** | `300` | `20` | Twilight Stratosphere |
| **Stage IV** | `650` | `38` | Aurora Mesosphere |
| **Stage V** | `1,200` | `60` | Starlight Cosmos |
| **Stage VI** | `2,000` | `90` | Astral Prism Core |
| **Ascension +N** | `+1,000` each | `+45` each | Radiant Prism Overdrive |

## Project Layout
```text
Infinite Jumper/
├── project.godot
├── .gitignore
├── README.md
├── assets/
│   ├── branding/                    # PushOutGames Logo.png & cursor.png
│   └── characters/
│       ├── char_01_pip/             # stage_01.png .. stage_06.png (512×512 RGBA)
│       ├── char_02_mochi/           # stage_01.png .. stage_06.png (512×512 RGBA)
│       ├── char_03_bolt/            # stage_01.png .. stage_06.png (512×512 RGBA)
│       ├── char_04_luma/            # stage_01.png .. stage_06.png (512×512 RGBA)
│       ├── char_05_ember/           # stage_01.png .. stage_06.png (512×512 RGBA)
│       └── char_06_nova/            # stage_01.png .. stage_06.png (512×512 RGBA)
├── config/
│   └── jumper_pack.tres             # Master Godot Inspector pack (characters, sprites, thresholds)
├── scenes/
│   ├── main_menu.tscn               # Entry scene w/ live bouncing showcase & tabs
│   └── jumper_game.tscn             # Active infinite jumper scene
├── shaders/
│   ├── sky_altitude.gdshader        # GL-Compat 6-biome vertical sky, aurora, clouds & stars
│   └── character_sprite.gdshader    # GL-Compat frame styles, shield shimmer & evolution flash
└── scripts/
    ├── character_stage_data.gd      # Resource: single evolution image stage & thresholds
    ├── character_data.gd            # Resource: unlockable character stats, perk & stages[]
    ├── jumper_pack_config.gd        # Resource: master pack & evolution defaults
    ├── game_state.gd                # Autoload: progression, unlocks, saves & live overrides
    ├── sfx_player.gd                # Autoload: procedural AudioStreamWAV sound synth
    ├── image_upload_util.gd         # Runtime loader, user:// copier & BG cutout utility
    ├── ui_theme_factory.gd          # Glassmorphic arcade theme helpers
    ├── jumper_arena.gd              # 2D infinite jumper engine, generator & demo AI
    ├── jumper_game.gd               # Active HUD, Evolution Monitor, Pause & Game Over
    ├── main_menu.gd                 # Home, Characters shop & Evolution Album
    ├── character_customizer_modal.gd # Desktop/Web/Drag-Drop live image & threshold editor
    ├── stage_lightbox_modal.gd      # Full-screen stage viewer & auto-cycle animation
    └── settings_modal.gd            # Settings, Evolution Rule, Sandbox unlock & Save reset
```

## How to Open & Play
1. Open **Godot 4.7** (or compatible Godot 4.x with `GL Compatibility`).
2. Click **Import** and choose `Infinite Jumper/project.godot`.
3. Wait a second for Godot to import the 36 PNG sprites, then press **F5** (`Play`)!
