# FPS Game — SHATTER SECTOR (Godot 4.7)

A fast-paced **10-level Procedural Arcade First-Person Shooter** built for **Godot Engine 4.7** (`GL Compatibility`).  
Every run generates fresh connected 3D rooms, wide flanking corridors, pillars, cover crates, and boss sanctums across **10 uniquely textured biomes** (`40` seamless `512×512` PNG textures), packed with **7 unlockable 3D guns**, **8 glowing power-ups**, **5 epic boss encounters**, procedural audio, and **10 distinct enemy images** that you can replace with **any uploaded image** — individually or all 10 at once — **live right inside the game!**

## Key Features
- **Randomly Generated 3D Levels (Guaranteed Reachable)**:
  - Seeded procedural generator using Room Placement + Prim's Minimum Spanning Tree + extra flanking loop corridors + BFS reachability verification.
  - Auto-orients player spawn facing straight out the Start Room corridor, hides guaranteed gun drops in Armory rooms, places the animated **Exit Portal** in the farthest Boss/Exit Sanctum, and adds waist-high cover crates, corner pillars, and glowing hazard floor grates on late sectors.
  - Fresh random seed every run — plus custom seed input and instant **🎲 Roll / `G` Reroll Layout** hotkey!
  - High-FPS GL-Compatibility rendering: batched vertex-lit `ArrayMesh`es with baked room-center lighting & corner AO, greedy-meshed `BoxShape3D` wall collisions (zero seam snagging), and a dynamic nearest-6 `OmniLight3D` pool.
- **10 Distinct Textured Levels**:
  - Every level ships with its own seamless `wall.png`, `accent.png` (with emissive highlights!), `floor.png`, and `ceiling.png` plus custom lighting, fog, and tempo-matched procedural dark-synth loop.
- **7 Unlockable 3D Guns** (`1`–`7` / Mouse Wheel / `Q`):
  1. **`[1]` Pulse Pistol** — Infinite reserve ammo, crisp precision, `2.0×` headshot crits.
  2. **`[2]` Scatter Shotgun** — 8-pellet pump breacher with massive close-range knockback.
  3. **`[3]` Vector SMG** — Rapid-fire `12.2/s` automatic shredder with high mobility.
  4. **`[4]` Plasma Rifle** — Superheated energy bolts with mini-splash & zero range falloff.
  5. **`[5]` Rail Sniper** — Piercing hitscan beam (up to 5 enemies!) + Right-Click `2.3×` optic scope.
  6. **`[6]` Vulcan Minigun** — Spinning 6-barrel rotary gatling firing `17.5` rounds/sec.
  7. **`[7]` Nova Launcher** — Heavy explosive rocket cannon with fiery radial AoE blasts.
- **8 Glowing 3D Power-Ups & Pickups**:
  - *Instant*: **Medkit** (`+35 HP`), **Armor Cell** (`+40 Shield`, absorbs 60% dmg), **Ammo Satchel** (refills owned guns).
  - *Timed Super Buffs*: **Quad Damage** (`2.5× DMG`, 12s), **Hyper Speed** (`1.5× Move/Jump/Reload`, 12s), **Rapid Overdrive** (`1.75× Fire Rate + Bottomless Mag`, 10s), **Aegis Barrier** (Invulnerability, 8s), **Nano-Radar** (Full-map enemy/loot reveal + pickup magnet pull, 16s).
- **10 Unique Enemy Images — Changeable to Any Uploaded Image!**:
  - Ships with 10 illustrated transparent `512×512` enemy sprites (`enemy_01.png` .. `enemy_10.png`), each with distinct combat AI (Scout, Rusher, Strafer, Bruiser, Cryo, Heavy Tank, Bomber, Duelist, Hover Sniper, and Final Apex Boss).
  - **Upload Your Own Images Live**:
    - Click **`UPLOAD ENEMY IMAGES`** on the Main Menu (press `E`), inside Level Select, OR inside the **Pause Menu (`SWAP ENEMY IMAGES (LIVE!)`)** to hot-swap enemies currently standing in front of you in 3D!
    - Supports **Desktop native file picker**, **Web export HTML5 upload (`JavaScriptBridge`)**, **Drag & Drop** (drop `.png`, `.jpg`, `.jpeg`, `.webp` right onto the window!), **Godot Inspector (`config/fps_pack.tres`)**, and direct disk file replacement.
    - Includes **`UPLOAD TO ALL 10...` / `Copy to All 10`** (one photo takeover mode!), **4 Billboard Frame Styles** (`Cutout`, `Neon Card`, `Circle`, `Fit Full`), **Auto Remove Solid BG** (corner flood-fill + tolerance slider), **Custom Enemy Name** (shows in kill feed, boss HP bar & elimination screen!), **3D Size Slider**, and persistent copies in `user://custom_enemies/`.
- **Live 3D Main Menu Diorama & Full Tactical HUD**:
  - Real-time rotating 3D showcase room on the Main Menu previewing every selected level's actual textures and billboarded enemies.
  - Dynamic per-gun crosshair with recoil bloom, hitmarkers (white / gold crit / red kill), directional damage arcs, floating damage numbers, kill feed, Boss HP bar, kill streaks, and fog-of-war radar minimap (`Tab`/`M` to expand).

## Controls
- `W` `A` `S` `D` (or `↑`/`↓`) — Move & strafe
- `Mouse` (or `←`/`→` arrows) — Aim / Turn
- `Left Click` (or `F`) — Fire
- `Right Click` — Aim Down Sights / Rail Sniper `2.3×` Optic Scope
- `R` — Reload
- `Space` — Jump
- `Shift` — Sprint
- `C` / `Ctrl` — Tactical Dash
- `1`–`7` / `Scroll Wheel` / `Q` — Switch weapons
- `Tab` / `M` — Toggle expanded Radar Minimap
- `G` — Reroll a brand-new random level layout seed
- `P` / `Esc` — Pause / Release mouse cursor (swap enemy images live!)
- `E` *(Main Menu)* — Open Enemy Image Customizer
- `L` *(Main Menu)* — Open 10-Level Select grid

## The 10 Levels & Flagship Enemies

| # | Sector Title | Texture Theme | Flagship Enemy | Archetype | Boss? | New Gun Drop |
| :-: | :--- | :--- | :--- | :--- | :-: | :--- |
| 1 | **Industrial Hangar** | Rust & Steel | Scrap Drone | Scout | — | Scatter Shotgun |
| 2 | **Verdant Overgrowth** | Moss & Ruin | Spore Stalker | Rusher | — | Vector SMG |
| 3 | **Neon Cybergrid** | Synth & Chrome | Neon Phantom | Strafer | ★ Boss | Plasma Rifle |
| 4 | **Sandstone Crypt** | Gold & Dune | Anubis Sentinel | Bruiser | — | Plasma / Shotgun |
| 5 | **Cryo Facility** | Ice & Titanium | Frost Wraith | Cryo | ★ Boss | Rail Sniper |
| 6 | **Toxic Foundry** | Sludge & Iron | Sludge Brute | Heavy Tank | — | Rail / SMG |
| 7 | **Magma Citadel** | Obsidian & Lava | Cinder Imp | Bomber | ★ Boss | Vulcan Minigun |
| 8 | **Velvet Manor** | Crimson & Oak | Crimson Baron | Duelist | — | Nova Launcher |
| 9 | **Starlight Observatory** | Astral & Brass | Astral Eye | Sniper | ★ Boss | Rocket / Rail |
| 10 | **Singularity Core** | Void & Prism | Singularity Overlord | Apex Boss | ★ Final Boss | Full Arsenal |

## Project Layout
```text
FPS Game/
├── project.godot
├── .gitignore
├── README.md
├── assets/
│   ├── branding/                    # PushOutGames Logo.png & cursor.png
│   ├── enemies/                     # enemy_01.png .. enemy_10.png (512×512 RGBA transparent)
│   └── textures/
│       ├── crate.png                # Shared tinted tactical cover crate texture
│       └── level_01/ .. level_10/   # wall.png, accent.png, floor.png, ceiling.png (512×512)
├── config/
│   └── fps_pack.tres                # Master Godot Inspector pack (quick-swap images & textures)
├── shaders/
│   ├── enemy_billboard.gdshader     # GL-Compat Y-billboard w/ Cutout/Card/Circle/Fit & hit-flash
│   └── hud_vignette.gdshader        # Damage, low-HP, heal, power-up, dash lines & optic scope
├── scenes/
│   ├── main_menu.tscn               # Entry scene w/ live 3D rotating biome showcase
│   └── fps_game.tscn                # Active 3D FPS gameplay scene
└── scripts/
    ├── fps_level_data.gd            # Resource: per-level textures, lighting, layout & combat
    ├── fps_enemy_data.gd            # Resource: enemy slot, image, archetype & stats
    ├── fps_pack_config.gd           # Resource: master pack & quick_enemy_images[10]
    ├── weapon_database.gd           # Definitions for all 7 unlockable guns
    ├── powerup_database.gd          # Definitions for all 8 power-ups & pickups
    ├── image_upload_util.gd         # Runtime loader, persistent copy & solid-BG auto-remover
    ├── ui_theme_factory.gd          # Glassmorphic dark arcade UI StyleBoxFlat helpers
    ├── sfx_player.gd                # Autoload: procedural SFX & driving dark-synth pulse loops
    ├── game_state.gd                # Autoload: pack, save data, records & custom enemy overrides
    ├── level_generator.gd           # Seeded procedural dungeon + batched mesh + greedy boxes
    ├── weapon_viewmodel.gd          # Multi-part 3D procedural rigs for all 7 guns
    ├── projectile_entity.gd         # Swept-raycast plasma bolts, rockets & enemy shots
    ├── pickup_entity.gd             # Floating 3D weapon crates & power-ups w/ magnet pull
    ├── enemy_entity.gd              # Billboarded enemy AI (10 archetypes + Boss) & live hot-swap
    ├── player_controller.gd         # FPS controller (move, jump, dash, ADS, 7 guns, buffs)
    ├── minimap_hud.gd               # Custom-drawn fog-of-war radar (corner & expanded Tab view)
    ├── crosshair_hud.gd             # Dynamic per-gun reticle, hitmarkers & damage arcs
    ├── enemy_customizer_modal.gd    # 5×2 Enemy Image Customizer (upload, drag-drop, frame styles)
    ├── settings_modal.gd            # Sensitivity, FOV, audio, difficulty & All-Guns sandbox toggle
    ├── main_menu.gd                 # Live 3D showcase, 5×2 Level Select & Arsenal Codex
    └── fps_game.gd                  # Gameplay controller, FX, HUD, Pause, Victory & Game Over
```
