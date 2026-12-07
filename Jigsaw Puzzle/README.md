# Jigsaw Puzzle (Godot 4.7 Template)

A reusable 10-level, image-based jigsaw puzzle game built for **Godot Engine 4.7** (`GL Compatibility`).  
Pieces are dynamically cut at runtime into smooth interlocking tabs and blanks from any `Texture2D` (PNG, JPG, WebP, or SVG) at any aspect ratio—no pre-sliced art required.

## Features
- **Main Menu & 10-Level Select Gallery**: Live artwork thumbnails, piece counts, solved badges, best times, animated jigsaw silhouette backdrop, and Settings modal.
- **True Interlocking Jigsaw Pieces**: Smooth cubic Bézier tabs/blanks with shared exact neighbor edge contours (zero gaps, zero overlap, zero self-intersections), soft drop shadows, hover/drag highlights, and pixel-exact polygon hit testing.
- **Magnetic Snapping & Juice**: Pieces smoothly snap and lock into place when released near their correct spot, with a golden rim flash, sparkle burst, ascending combo chime, seamless victory reveal, and confetti shower.
- **Helper Tools & Shortcuts**:
  - `G` — Toggle translucent **Guide** (ghost image + faint cutout lines on the board)
  - `P` or `Tab` — Toggle floating **Preview** reference picture
  - `S` — Neatly re-**Scatter** remaining loose pieces into the side/bottom trays
  - `R` — **Restart** level (with confirmation if progress was made)
  - `Esc` — Close open overlay or return to Level Select
- **Saved Progress per Pack**: Stores solved levels, best times, and preferences in `user://jigsaw_save_<puzzle_pack_id>.cfg`.
- **Zero External Audio Dependencies**: Procedural click, drop, snap chime, scatter, and victory arpeggio generated via `AudioStreamWAV`.

---

## How to Change Images for Future Games

All 10 puzzle images live in **one exported array variable** inside `res://config/puzzle_pack.tres`. Pick whichever workflow you prefer:

### Option 1 — Drag & Drop in the Godot Inspector (Fastest)
1. Double-click **`config/puzzle_pack.tres`** in the Godot FileSystem dock.
2. In the Inspector, expand **`Quick Image Swap (10 Levels)` → `level_images`**.
3. Drag your 10 new images into slots `0` through `9` (`0` = Level 1 … `9` = Level 10).
4. Under **`Game Branding`**, update:
   - `game_title` (Main Menu title)
   - `game_subtitle` (Main Menu tagline)
   - `puzzle_pack_id` (unique ID like `"cats_pack"` so saved times don't mix with previous games)
5. *(Optional)* Expand **`Level Settings` → `level_configs`** to rename levels, change `columns` × `rows` piece counts, or override `snap_distance_override` per level.
6. Press `Ctrl+S` / `Cmd+S` to save `puzzle_pack.tres`. Everything updates automatically (Main Menu featured preview, all 10 Level Select thumbnails, ghost guides, previews, and playable boards).

### Option 2 — Replace the Image Files on Disk
Drop 10 new PNG files into **`assets/puzzles/`** named `level_01.png` through `level_10.png` (any resolution or aspect ratio works; the board automatically fits without stretching or cropping).

### Option 3 — Create Multiple Reusable Packs
1. Duplicate `config/puzzle_pack.tres` (e.g. `config/space_pack.tres`).
2. Assign your new images and set a unique `puzzle_pack_id`.
3. Either:
   - Assign it to **`custom_puzzle_pack`** on the root `MainMenu` node in `scenes/main_menu.tscn`, **or**
   - Update `ACTIVE_PACK_PATH` at the top of `scripts/game_state.gd`.

---

## Default 10-Level Progression

| Level | Title | Grid | Pieces | Starter Image |
| :---: | :--- | :---: | :---: | :--- |
| 1 | Sunset Peaks | 2×2 | 4 | `assets/puzzles/level_01.png` |
| 2 | Harbor Lighthouse | 3×2 | 6 | `assets/puzzles/level_02.png` |
| 3 | Balloon Festival | 3×3 | 9 | `assets/puzzles/level_03.png` |
| 4 | Coral Reef | 4×3 | 12 | `assets/puzzles/level_04.png` |
| 5 | Desert Oasis | 5×3 | 15 | `assets/puzzles/level_05.png` |
| 6 | Aurora Forest | 4×4 | 16 | `assets/puzzles/level_06.png` |
| 7 | Autumn Bridge | 5×4 | 20 | `assets/puzzles/level_07.png` |
| 8 | Cosmic Horizon | 6×4 | 24 | `assets/puzzles/level_08.png` |
| 9 | Cottage Garden | 6×5 | 30 | `assets/puzzles/level_09.png` |
| 10 | Neon Skyline | 7×5 | 35 | `assets/puzzles/level_10.png` |

## Project Layout
```text
Jigsaw Puzzle/
├── project.godot
├── README.md
├── assets/
│   ├── branding/          # PushOutGames Logo.png (boot splash & icon), cursor.png
│   └── puzzles/           # level_01.png .. level_10.png (1200×800 starter artwork)
├── config/
│   └── puzzle_pack.tres   # Main Inspector config with `level_images` variable
├── scenes/
│   ├── main_menu.tscn     # Main Menu + 10-Level Select + Settings
│   └── puzzle_game.tscn   # Active gameplay scene (PuzzleBoard + HUDLayer)
└── scripts/
    ├── puzzle_pack_config.gd  # PuzzlePackConfig Resource (`level_images` variable)
    ├── puzzle_level_data.gd   # PuzzleLevelData Resource (title, cols, rows, overrides)
    ├── game_state.gd          # Autoload: active pack, progress/best-time saves, navigation
    ├── sfx_player.gd          # Autoload: procedural AudioStreamWAV sound effects
    ├── ui_theme_factory.gd    # Shared palette & StyleBoxFlat theme helpers
    ├── jigsaw_geometry.gd     # Shared-edge Bézier jigsaw contour generator
    ├── puzzle_piece.gd        # Tactile piece node (shadow, bevel, hit test, snap glow)
    ├── puzzle_board.gd        # Tabletop drawing, smart scatter, drag/snap, particles
    ├── main_menu.gd           # Main Menu, Level Select grid, Settings controller
    └── puzzle_game.gd         # HUD bar, reference preview, victory & confirm modals
```

## Notes
- **Snap Distance Tuning**: Adjust `default_snap_ratio` (default `0.36`) and `min_snap_distance_px` (default `32.0`) in `config/puzzle_pack.tres`, or set `snap_distance_override` on any individual level.
- **Sequential Level Unlock**: Set `unlock_all_levels = false` in `config/puzzle_pack.tres` (players can also toggle this in the in-game Settings modal).
- **Adding More Than 10 Levels**: Just increase the array size of `level_images` and `level_configs` in `config/puzzle_pack.tres`—the Level Select screen scrolls automatically.
