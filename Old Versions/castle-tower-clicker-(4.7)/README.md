# Skyward Citadel — Castle Tower Clicker

An endlessly looping, graphically detailed **Castle Tower Clicker** built for **Godot 4.7 (`GL Compatibility`)** — ready for Desktop and Web export with zero external audio or sprite-sheet dependencies.

## Features

- **True Brick-by-Brick 2.5D Cylindrical Masonry (`scripts/tower_renderer.gd` & `scripts/tower_art_builder.gd`):**
  - Pre-bakes a high-resolution procedural stone texture atlas (**12 architectural eras × 6 hand-chiselled brick variants = 72 unique carved blocks**) with directional 3D bevels, mortar seams, granite speckles, moss clusters, sedimentary sandstone strata, Carrara marble veins, brass-riveted obsidian, crystalline frost glaze, hammered gold medallions, glowing cyan runes, moonstone sheen, cosmic prism facets, and starfire filigree.
  - Every click (or auto-builder pulse) arcs sculpted bricks from cranes and scaffolding into exact alternating **running-bond** cylindrical slots with squash-and-stretch settle, mortar dust clouds, chisel sparks, and subtle camera impact shake.
  - **Golden Keystone Sweet-Spots:** Periodically highlights the next brick slot in radiant gold — clicking it lands a guaranteed **Masterwork Crit** with bonus bricks and multiplied Gold!
- **Living Castle Architecture Built Automatically Into Every Story:**
  - **Grand Courtyard Foundation & Gatehouse (0 m):** Battered fortress plinth, arched iron portcullis with glowing interior lanterns, flanked curtain walls, stone drawbridge over a shimmering animated moat, evergreen pines, and rolling parallax mountain hills.
  - **Per-Story Detail:** Carved stone cornices, alternating **Gothic Arched Lancet Windows** & **8-Spoke Stained-Glass Rose Windows** with warm flickering candlelight, wrought-iron **Wall Torches**, wind-rippling **Heraldic Banners** bearing 6 bespoke crests, overhanging **Corbelled Battlement Balconies** (every 5 stories), carved **Stone Gargoyles**, twin **Bartizan Side Turrets** with conical tiled spire roofs (every 10 stories), climbing ivy vines, hanging icicles, and orbiting **Celestial Halo Rings**.
  - **Visible Construction Site & Animated Workers:** Timber scaffolding, swinging medieval **Treadwheel Cranes**, walking/hammering **Apprentice Masons**, puffing **Steam Mortar Hoists**, runic **Stone Golems**, swooping **Sky-Griffin Carriers**, orbiting **Arcane Architects**, circling **Celestial Dragons**, and a cosmic **Aether Singularity Loom**!
- **Endless Vertical Ascent & Seamless 6,000 m Celestial Sky Loops (`shaders/castle_sky.gdshader`):**
  - Climb continuously through **12 distinct material & sky eras**:
    1. *Mossy Fieldstone* (`0 m` — Emerald Meadowlands)
    2. *Dressed Limestone* (`100 m` — Sunlit Foothills)
    3. *Sandstone Bastion* (`250 m` — Golden Cloudline)
    4. *Slate Keep* (`450 m` — Misty High Peaks)
    5. *White Marble Spire* (`700 m` — Cumulus Citadel)
    6. *Obsidian & Brass* (`1,050 m` — Thunderhead Squall with live sheet lightning!)
    7. *Glacial Alabaster* (`1,500 m` — Stratosphere Frost)
    8. *Sunforged Gold* (`2,050 m` — Twilight Mesosphere)
    9. *Starlight Aetherium* (`2,750 m` — Aurora Thermosphere with shimmering Aurora Borealis curtains!)
    10. *Celestial Moonstone* (`3,600 m` — Orbital Exosphere with curved planet horizon & ringed gas giant!)
    11. *Nebula Prismstone* (`4,650 m` — Astral Nebula)
    12. *Eternity Crownstone* (`5,400 m` — Celestial Veil)
  - **Infinite Seamless Looping:** Every **6,000 m**, pierce the luminous **Celestial Sky Veil** into **Realm Loop II, III, IV... ∞** — seamlessly entering Floating Emerald Sky-Island Realms with cascading waterfalls, automatic **Royal Crowns (`♛`)**, and stacking `×2.5` Realm Gold multipliers with virtualized 60 FPS windowed masonry rendering at any altitude!
- **Deep Clicker & Idle Progression (`scripts/game_state.gd`):**
  - **4 Masonry Craft Upgrades** (*Master Trowel, Golden Mortar, Royal Cornices, Forge Fervor*) + **8 Automated Builders** with `Lv.10 / 25 / 50 / 100` synergy multipliers + **Bulk Buy (`×1`, `×10`, `×25`, `MAX`)**.
  - **Mason's Frenzy / Royal Fever (`[F]`):** Rapid clicking charges the golden Fever meter for explosive `3×+` Gold, `2×` Build Speed, and boosted Crits bathed in golden sunbeams.
  - **Clickable Sky Treasures:** Click drifting *Royal Tax Balloons*, *Sky Merchant Airships*, and *Starlight Comets* for Gold windfalls and temporary 2.5× Gold / 2× Speed / 100% Crit buffs!
  - **Architectural Blueprints (`[B]`):** Unlock & customize 6 **Heraldic Banners**, 6 **Window Glow Styles**, and Auto-Evolve or Lock any unlocked Masonry Era!
  - **20 Royal Chronicles & Optional Spire Coronation (`[C]`):** Permanent `+6%` Gold per Chronicle, optional Spire Coronation at `500 m+` to immortalize spires in the **Hall of Spires**, and 5 permanent **Royal Decrees**.
  - **Tower Spyglass Camera:** Scroll mouse wheel (or `▲/▼`) to pan down and admire every story you built, then snap right back to the active rim!
  - **Autosave & Offline Masonry Progress:** Automatically saves to `user://castle_tower_clicker_save.cfg` and awards offline masonry earnings when returning.
- **Procedural Soundscape (`scripts/sfx_player.gd`):**
  - Synthesizes tactile chiseled stone clacks, crystalline Masterwork Crit pings, ascending pentatonic course plucks, medieval carillon story chords, celestial loop fanfares, brass frenzy horns, and altitude-reactive wind ambience using pure `AudioStreamWAV` buffers.

## Controls & Shortcuts

| Input | Action |
|---|---|
| `Left Click / Hold` anywhere | Lay bricks (click near Golden Keystones for Masterwork Crits!) |
| `Space` / `Enter` | Keyboard brick placement |
| `Click Drifting Balloon / Airship / Comet` | Claim Sky Treasure Gold & temporary buff |
| `F` | Ignite **Royal Fever** when Mason's Frenzy reaches 100% |
| `Mouse Wheel` or `Up` / `Down` | Pan **Spyglass Camera** up & down your tower |
| `Home` / `Esc` | Snap Spyglass Camera back to top working rim |
| `Tab` | Collapse / expand right-side Royal Workshop Drawer |
| `B` / `C` | Open Architectural Blueprints / Royal Chronicles & Hall of Spires |

## Project Structure

```text
Castle Tower Clicker/
├── project.godot
├── assets/branding/PushOutGames Logo.png
├── scenes/
│   ├── main_menu.tscn            # Live animated castle diorama title screen
│   └── tower_game.tscn           # Main gameplay HUD & collapsible workshop
├── shaders/
│   ├── castle_sky.gdshader       # Endless 6,000m cyclical sky, aurora, stars, nebula & veil
│   └── atmospheric_glow.gdshader # Sunbeams, Royal Fever shimmer & framing vignette
└── scripts/
    ├── number_formatter.gd       # Compact K..Td numbers, altitude (m/km/Mm) & Roman numerals
    ├── tower_eras.gd             # 12 architectural eras, 6 heraldries & 6 window palettes
    ├── tower_art_builder.gd      # Procedural 72-brick carved stone RGBA8 atlas generator
    ├── game_state.gd             # Autoload progression, endless loops, chronicles & autosave
    ├── sfx_player.gd             # Autoload procedural AudioStreamWAV synthesizer
    ├── ui_theme_factory.gd       # Royal Obsidian & Burnished Gold glassmorphic theme
    ├── tower_renderer.gd         # 2.5D cylindrical masonry, architecture, workers & parallax world
    ├── blueprints_modal.gd       # Heraldry, window glow & stone era appearance selector
    ├── chronicles_modal.gd       # 20 Milestones, Spire Coronation & Hall of Spires log
    ├── settings_modal.gd         # Audio, wind ambience, shake, particles & save controls
    ├── main_menu.gd              # Title screen controller
    └── tower_game.gd             # Gameplay HUD, Frenzy, Spyglass & Workshop controller
```

## Opening in Godot

1. Open **Godot 4.7** (`GL Compatibility` renderer).
2. Click **Import** and select `Castle Tower Clicker/project.godot`.
3. Press **F5** (Play Project) to launch **Skyward Citadel**.
