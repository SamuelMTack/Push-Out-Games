# Photo Scratch Off — Gilded Foil (Godot 4.7 Template)

A tactile **Photo Scratch-Off Incremental Game** built for **Godot Engine 4.7** (`GL Compatibility`).  
Slowly click and drag your weighted brass coin across embossed metallic foil to uncover **12 illustrated collector prints**, earn **Shimmer Points** from every flake, milestone, and hidden **Lucky Glint**, upgrade your coin's **speed, size, pressure, capacity, value, and autonomous buffer orbs**, and admire every completed print in the **Collector's Gallery**.

## Key Features
- **Tactile Weighted Scratching & 3D Metallic Foil Shader**:
  - Custom GL-Compatibility-safe `scratch_foil.gdshader` with **6 embossed metallic patterns** (Guilloché Stripes, Diamond Lattice, Sunburst Ripples, Hexagon Mesh, Chevron Ribbons, Celestial Rings), brushed satin grain, interactive cursor tilt catch-light, holographic diffraction, **scuffed multi-pass latex breakup**, and **3D bevel rim highlights + cast edge shadows**.
  - Your brass coin physically chases your cursor at your current **Scratch Speed** (showing a subtle dashed tether line when dragging faster than your coin's glide limit) and throws spinning metallic shavings matching the active card's foil palette.
  - **Radial Coin Edge Ring** right around the coin lets you monitor your remaining scratch charge without taking your eyes off the photo.
- **6 Incremental Upgrades (Live Side Workshop + `×1` / `×5` / `MAX` Buy Modes)**:
  1. **Scratch Speed (`[1]`)** — Raises max coin glide speed across the foil.
  2. **Scratch Size (`[2]`)** — Widens coin radius to uncover a wider ribbon per stroke.
  3. **Foil Pressure (`[3]`)** — Increases abrasion power per pass to slice cleanly through thicker high-tier foil.
  4. **Coin Capacity (`[4]`)** — Increases how much foil you can scratch per sweep **and** boosts automatic recharge speed.
  5. **Foil Value (`[5]`)** — Multiplies Shimmer Points from flakes, Lucky Glints, milestones, and completion bonuses.
  6. **Auto-Buffer Orb (`[6]`)** — Unlocks 1–3 autonomous brass helper orbs that seek out unscratched foil and earn points continuously without draining your Coin Edge.
- **Coin Edge Stamina, Lucky Glints & Auto-Peel Finale**:
  - Releasing the mouse automatically refills Coin Edge in ~2 seconds, or tap **`Space` / Polish** anytime for an instant **`+28%`** burst.
  - Every card hides **4–8 pulsing Lucky Glints** that pop for bonus points and **`+25%`** instant Coin Edge.
  - Continuous scratching builds a **`1.00×` → `2.50×` Streak Multiplier**.
  - Milestone bonuses trigger at **25%**, **50%**, and **75%** revealed. At **92%** (configurable), a celebratory diagonal **Auto-Peel Sweep** dissolves the last scraps cleanly (while paying out their full point value!) so you never have to hunt stray pixels.
  - **Re-Foil Replay (`1.25×`)**: Recoat any completed photo to scratch it again with your upgraded coin for bonus payouts while keeping it permanently unlocked in the Gallery.
- **Main Menu, Photo Select & Collector's Gallery**:
  - **Main Menu**: Studio branding, collection stats, quick `Continue / Start`, and a **live interactive scratch-off Polaroid teaser** you can drag right on the title screen.
  - **Choose Photo**: 12 cards with **live GPU metallic foil thumbnails** that show your exact saved partial scratch progress, hardness badges, and sequential or early-unlock options.
  - **Collector's Gallery**: Polaroid wall with **All / Unlocked / In Progress / Locked** filters, `Fit` / `Fill` thumbnail toggle, and a **Full-Screen Lightbox Viewer** (`←`/`→` prev/next, `F` Fit/Fill, `1.0× / 1.5× / 2.0×` zoom with scroll, `Esc` close).
- **Persistent Saves & Zero External Audio Dependencies**:
  - Points, upgrade levels, completion counts, settings, and **exact per-photo `R8` PNG scratch masks** save automatically under `user://scratch_off_save_<pack_id>.cfg` and `user://scratch_masks_<pack_id>/`.
  - Procedural `AudioStreamWAV` audio engine (`SfxPlayer`) synthesizes band-passed metallic foil scraping bursts, whetstone polish chimes, glint pops, upgrade rings, milestone triads, peel swooshes, and victory chords.

## Keyboard Shortcuts
- **Left Drag / Touch Drag** — Scratch foil with the brass coin
- `Space` — **Polish / Sharpen Coin** (`+28%` instant Coin Edge)
- `1`–`6` — Quick-buy Workshop upgrades 1 through 6
- `B` — Cycle Buy Mode (`×1` / `×5` / `MAX`)
- `P` — **Peel Remaining Foil** (available once near completion)
- `[` / `]` — Switch to previous / next unlocked photo
- `G` — Open Collector's Gallery
- `←` / `→` — Navigate unlocked photos inside the Gallery Lightbox
- `F` — Toggle `Fit Screen` / `Fill Frame` in the Lightbox
- `Esc` — Close modal / Lightbox or return to Main Menu

---

## How to Swap In Your Own Photos

### Option 1 — Quick Drag & Drop in the Godot Inspector
1. Double-click **`config/scratch_pack.tres`** in the Godot FileSystem dock.
2. Under **`Game Branding`**, update `game_title`, `game_subtitle`, and `pack_id` (changing `pack_id` isolates save files and cached scratch masks per game).
3. Expand **`Quick Image Swap → quick_photo_images`** and drag textures into slots `0`..`11` — any non-null slot overrides that photo automatically!
4. *(Optional)* Expand **`Photo Collection → photo_configs`** to edit titles, locations, captions, metallic foil colors, embossed patterns, foil hardness, and point rewards — or add/remove entries for any number of photos.
5. Save `scratch_pack.tres` (`Cmd+S` / `Ctrl+S`).

### Option 2 — Replace PNG Files on Disk
Replace **`assets/photos/photo_01.png`** through **`photo_12.png`** keeping the exact filenames. Default starter art is `1200×800` (3:2), though **any resolution or aspect ratio** fits automatically without stretching.

### Option 3 — Reusable Multiple Packs
Duplicate `config/scratch_pack.tres`, assign your images and a new `pack_id`, and assign it to **`custom_pack`** on the root `MainMenu` node in `scenes/main_menu.tscn`.

---

## Default 12-Photo Progression

| # | Photo Title | Location | Foil Coating | Pattern | Hardness | Base Foil + Clear Bonus |
| :-: | :--- | :--- | :--- | :--- | :-: | :-: |
| 1 | Golden Gate Twilight | San Francisco Bay | Brushed Silver | Guilloché Stripes | `1.0×` | `360 + 200` |
| 2 | Sakura Canal | Kyoto Springtime | Rose Quartz | Diamond Lattice | `1.4×` | `780 + 420` |
| 3 | Alpine Dawn | Emerald Glacier Lake | Champagne Gold | Sunburst Ripples | `1.9×` | `1,600 + 850` |
| 4 | Mediterranean Cove | Aegean Cliffside | Seafoam Patina | Hexagon Mesh | `2.6×` | `3,200 + 1,600` |
| 5 | Lantern Night Market | River Pagoda Festival | Burnished Copper | Chevron Ribbons | `3.5×` | `6,200 + 3,000` |
| 6 | Coral Lagoon | Sunlit Reef Depths | Sapphire Prism | Celestial Rings | `4.6×` | `11.5K + 5.5K` |
| 7 | Red Rock Canyon | Sunset Arch Valley | Amber Bronze | Guilloché Stripes | `6.0×` | `21K + 10K` |
| 8 | Neon Tokyo Rain | Midnight Torii Crossing | Violet Chrome | Hexagon Mesh | `7.8×` | `38K + 18K` |
| 9 | Autumn Conservatory | Botanical Glasshouse | Emerald Leaf | Diamond Lattice | `10.0×` | `68K + 32K` |
| 10 | Arctic Aurora | Polar Fjord Cabin | Aurora Holo | Sunburst Ripples | `12.8×` | `120K + 55K` |
| 11 | Desert Stargazer | Ringed Horizon Dunes | Obsidian Gold | Celestial Rings | `16.2×` | `210K + 95K` |
| 12 | Celestial Lighthouse | Starlight Point | Starlight Diamond | Chevron Ribbons | `20.5×` | `360K + 180K` |

## Project Layout
```text
Photo Scratch Off/
├── project.godot
├── .gitignore
├── README.md
├── assets/
│   ├── branding/               # PushOutGames Logo.png (splash & icon), cursor.png
│   └── photos/                 # photo_01.png .. photo_12.png (1200×800 starter prints)
├── config/
│   └── scratch_pack.tres       # Master Inspector config (branding + 12 photos & foil styles)
├── shaders/
│   └── scratch_foil.gdshader   # Embossed 3D-edge metallic foil & diagonal peel sweep shader
├── scenes/
│   ├── main_menu.tscn          # Entry scene: Main Menu, Photo Select, Gallery, Lightbox, Settings
│   └── scratch_game.tscn       # Active gameplay scene: Polaroid desk + Coin Workshop HUD
└── scripts/
    ├── scratch_photo_data.gd   # Resource: per-photo texture, foil palette, pattern, hardness, payouts
    ├── scratch_pack_config.gd  # Resource: master pack branding, quick-swap array & tuning
    ├── number_formatter.gd     # Compact & comma-separated incremental number formatting
    ├── ui_theme_factory.gd     # Studio-obsidian, brushed-brass & ivory Polaroid StyleBox builders
    ├── sfx_player.gd           # Autoload: procedural AudioStreamWAV foil scrape & chime SFX
    ├── game_state.gd           # Autoload: currency, 6 upgrades, saves, R8 mask storage, navigation
    ├── scratch_canvas.gd       # Core scratch engine: weighted coin lag, R8 mask, glints, orbs, particles
    ├── scratch_game.gd         # Gameplay HUD, Charge bar, Upgrade Shop, modals & floating popups
    └── main_menu.gd            # Main Menu teaser, Photo Select, Gallery, Lightbox & Settings UI
```

## Quick Creator Testing Tips
- Check **`debug_unlock_all_gallery = true`** in `config/scratch_pack.tres` to preview every print inside the Gallery & Lightbox right away (uncheck before exporting).
- Check **`unlock_all_photos = true`** in `config/scratch_pack.tres` (or toggle it inside the in-game **Settings** modal) to let players jump into any photo immediately.
