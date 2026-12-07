# Match 3 — Heartbloom Match (Godot 4.7 Template)

A HuniePop-inspired **10-level Match-3 game** built for **Godot Engine 4.7** (`GL Compatibility`).  
Each level features a large side portrait showcase that smoothly transforms across **3 unlockable images** as you hit higher point thresholds—plus a persistent **30-image Gallery** with filters and a full-screen Lightbox viewer, and a full **Main Menu**.

## Key Features
- **HuniePop-Style Row/Column Slide + Classic Swap**:
  - **Slide Mode (Default)**: Grab any gem and freely slide its entire row horizontally or column vertically with seamless wrap-around and **live glowing match-preview rings**! Releasing without a match springs smoothly back without costing a move. You can also click two tiles in the same row/column to slide.
  - **Classic Swap Mode**: Toggle anytime (`M` or HUD button or Settings) for traditional adjacent tile swapping (`+12%` score bonus to balance both styles).
- **Dynamic 3-Stage Side Portrait Panel**:
  - Reach `stage_1_points`, `stage_2_points`, and `stage_3_points` in each level to watch the side image cross-fade and zoom into the next stage with a radial glow flash, rising hearts/sparkles, celebratory chime, and `"SAVED TO GALLERY"` banner.
  - Click the `I` / `II` / `III` milestone buttons under the progress meter to peek at unlocked stages, or click the portrait itself to zoom full-screen.
- **Power Gems & HuniePop-Inspired Synergies**:
  - **Favorite Gem (`+50%`)**: Every level highlights a favorite jewel token with a golden sparkle dot and HUD badge.
  - **Passion Multiplier (`1.00×` → `2.50×`)**: Match cascades, **Sentiment (Amber Sun)**, and **Romance (Rose Blossom)** gems to build your multiplier!
  - **Match 4** → Spawns a **Line Blast** gem (blasts entire row or column) + **`+1 Move`**.
  - **Match 5 or L/T Shape** → Spawns a **Nova Bomb** gem (clears 3×3 + radiant cross) + **`+2 Moves`**.
  - Special gems **chain-detonate** when caught in another blast.
- **Main Menu, 10-Level Select & 30-Image Gallery**:
  - **Main Menu**: Studio branding, overall cleared levels & gallery progress bar, featured showcase portrait, quick `Continue / Play`, `Select Level`, `Gallery`, and `Settings`.
  - **Level Select**: 10 visual level cards showing highest unlocked stage art, `♥` stage pips (`0/3`–`3/3`), favorite gem icon, and best scores.
  - **Unlockable Gallery (`0 / 30`)**: Grouped by level (10 × 3 portraits), with **All / Unlocked / Locked** status filters, a **Level jump dropdown**, locked threshold cards (click to jump straight to that level!), and a **Full-Screen Lightbox Viewer** (`←`/`→` prev/next, `Fit Screen`/`Fill Frame`, `Esc` close).
- **Persistent Saves & Zero External Audio Dependencies**:
  - Unlocked images save **immediately** the instant you hit a point threshold (even if you run out of moves before Stage 3!) in `user://match3_save_<pack_id>.cfg`.
  - Procedural `AudioStreamWAV` audio engine for slide ticks, ascending match cascades, blasts, bonus moves, 3-tier stage unlock fanfares, victory, and UI clicks.

## Keyboard Shortcuts
- `H` — Highlight a strong valid move (**Hint**)
- `S` — Free **Shuffle** (2–3 charges per level; zero-move boards also auto-shuffle!)
- `M` — Toggle **Slide Mode (HuniePop)** / **Classic Swap**
- `R` — **Restart** level (with confirmation if moves were used)
- `Esc` — Close modal / lightbox or return back
- `←` / `→` — Navigate unlocked portraits inside the Gallery Lightbox

---

## How to Swap All 30 Images (10 Levels × 3 Stages)

### Option 1 — Drag & Drop in the Godot Inspector
1. Double-click **`config/match3_pack.tres`** in the Godot FileSystem dock.
2. Under **`Game Branding`**, update `game_title`, `game_subtitle`, and `pack_id` (changing `pack_id` keeps save data separate per game).
3. Expand **`Level Settings (10 Levels)` → `level_configs`**.
4. For each level (`0` = Level 1 … `9` = Level 10), drag your 3 textures into:
   - `stage_1_image` (and set `stage_1_points`, `stage_1_title`, `stage_1_caption`)
   - `stage_2_image` (and set `stage_2_points`, `stage_2_title`, `stage_2_caption`)
   - `stage_3_image` (and set `stage_3_points`, `stage_3_title`, `stage_3_caption`)
   - *(Optional)* `intro_image` shown before reaching Stage 1 (leave empty for the default frosted mystery veil).
5. Save `match3_pack.tres` (`Cmd+S` / `Ctrl+S`). The Main Menu, Level Select, Side Portrait Panel, and Gallery all update automatically.

### Option 2 — Replace PNG Files on Disk
Replace the files inside **`assets/levels/`** keeping the exact names:
- `level_01_stage_1.png`, `level_01_stage_2.png`, `level_01_stage_3.png`
- … through `level_10_stage_1.png`, `level_10_stage_2.png`, `level_10_stage_3.png`

Default starter artwork is `720×960` (3:4 portrait), though **any aspect ratio** fits automatically without stretching. Toggle `portrait_crop_to_fill` in `config/match3_pack.tres` to switch between full-image fit (`false`) and edge-to-edge fill (`true`).

---

## Default 10-Level Progression

| Level | Name | Setting | Favorite Gem (+50%) | Gem Colors | Moves | Stage 1 / 2 / 3 Points |
| :---: | :--- | :--- | :--- | :---: | :---: | :---: |
| 1 | Hana | Sakura Terrace | Romance Blossom | 5 | 18 | `700 / 1,600 / 2,800` |
| 2 | Marina | Sunlit Pier | Flirt Star | 5 | 18 | `900 / 2,100 / 3,600` |
| 3 | Claire | Velvet Café | Sentiment Sun | 6 | 19 | `1,000 / 2,400 / 4,000` |
| 4 | Sylvie | Emerald Conservatory | Talent Clover | 6 | 19 | `1,150 / 2,750 / 4,600` |
| 5 | Ruby | Lantern Festival | Passion Heart | 6 | 20 | `1,300 / 3,100 / 5,200` |
| 6 | Celeste | Sky Observatory | Flirt Star | 6 | 20 | `1,450 / 3,450 / 5,800` |
| 7 | Autumn | Maple Overlook | Sentiment Sun | 7 | 21 | `1,500 / 3,600 / 6,000` |
| 8 | Freya | Aurora Chalet | Prism Diamond | 7 | 22 | `1,650 / 4,000 / 6,700` |
| 9 | Nova | Neon Rooftop | Joy Teardrop | 7 | 23 | `1,850 / 4,400 / 7,400` |
| 10 | Aurelia | Starlight Gala | Passion Heart | 7 | 24 | `2,100 / 5,000 / 8,500` |

## Project Layout
```text
Match 3/
├── project.godot
├── README.md
├── assets/
│   ├── branding/               # PushOutGames Logo.png (splash & icon), cursor.png
│   ├── gems/                   # gem_0_passion.png .. gem_6_prism.png (128×128 glossy tokens)
│   └── levels/                 # level_01_stage_1.png .. level_10_stage_3.png (30 portraits)
├── config/
│   └── match3_pack.tres        # Master Inspector config (branding + 10 levels × 3 images)
├── scenes/
│   ├── main_menu.tscn          # Main Menu, Level Select, 30-Image Gallery, Lightbox, Settings
│   └── match3_game.tscn        # Active Match-3 gameplay scene
└── scripts/
    ├── match3_level_data.gd    # Match3LevelData Resource (3 images, 3 thresholds, favorite gem)
    ├── match3_pack_config.gd   # Match3PackConfig Resource (master pack settings)
    ├── game_state.gd           # Autoload: pack loader, permanent gallery saves, navigation
    ├── sfx_player.gd           # Autoload: procedural AudioStreamWAV sound effects
    ├── ui_theme_factory.gd     # Shared twilight-rose & champagne-gold StyleBoxFlat builders
    ├── gem_texture_factory.gd  # Gem icon cache, colors, display names, procedural fallback
    ├── portrait_panel.gd       # Side showcase image panel (cross-fade, particles, 3-tier meter)
    ├── match3_board.gd         # 8×7 board (HuniePop Row/Col Slide + Classic Swap + specials)
    ├── main_menu.gd            # Main Menu, Level Select, Gallery + Lightbox, Settings UI
    └── match3_game.gd          # Gameplay HUD, Passion meter, flying orbs, Victory/Fail modals
```

## Notes
- **Testing the Full Gallery Quickly**: Temporarily check `debug_unlock_all_gallery = true` inside `config/match3_pack.tres` to preview all 30 images in the Gallery without playing through every level (uncheck before exporting).
- **Start With Image 1 Visible**: Check `start_with_stage_1_revealed = true` inside `config/match3_pack.tres` if you want Stage 1 visible immediately at 0 points instead of requiring `stage_1_points`.
- **Sequential Level Unlock**: Uncheck `unlock_all_levels` inside `config/match3_pack.tres` (or toggle it in the in-game Settings modal).
