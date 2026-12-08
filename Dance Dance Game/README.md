# Dance Dance Game — NEON STEP (Godot 4.7)

A polished **10-level Arrow-Key Dance Rhythm Game** built for **Godot Engine 4.7** (`GL Compatibility`).  
Every single level ships with its own **custom widescreen background image** (`1280×720` PNG) and its own **unique, full-length beat-locked dance music track** (`WAV`, `106`–`174 BPM`) — plus **3 effortless ways** to swap in your own custom background images and custom songs per level (Godot Inspector, files on disk, OR live inside the running game with a **Tap BPM** helper!).

## Key Features
- **Crisp 4-Lane Arrow-Key Gameplay (`← ↓ ↑ →`)**:
  - Dedicated `dance_left`, `dance_down`, `dance_up`, `dance_right` InputMap actions bound to the **Arrow Keys** (with optional toggleable `WASD` comfort bindings in Settings, plus clickable lane strips).
  - Classic **DDR Up-Scroll** (default) or **Down-Scroll** toggle.
  - **Tap Arrows**, **Freeze / Hold Arrows** (with continuous spark ticks, brief slip-grace, and `HOLD OK!` bonus), and **Jump Chords** linked by horizontal sync bars.
  - Switch between **Per-Lane Neon Colors** (Pink / Cyan / Emerald / Gold) and **DDR Beat-Snap Colors** (1/4 Red, 1/8 Blue, 1/12 Green, 1/16 Gold).
- **Precision Hybrid Audio Clock & Arcade Judgments**:
  - Smooth low-jitter hybrid clock synced directly against `AudioServer` playback position & output latency.
  - Timing windows: **MARVELOUS** (`≤42 ms`), **PERFECT** (`≤80 ms`), **GREAT** (`≤120 ms`), **GOOD** (`≤160 ms`), and **MISS** (`>160 ms`), with live `FAST` / `SLOW` millisecond offset callouts and a real-time **Micro Timing Precision Bar**.
  - **Combo Multiplier & FEVER**: `1×` → `2×` (`10+`) → `3×` (`25+`) → `4× FEVER!` (`50+`) → `6× HYPER FEVER!` (`100+`), igniting prismatic rainbow highway rails and beat-reactive spotlights!
  - Full Grades: **`SSS`**, **`S+`**, **`S`**, **`A`**, **`B`**, **`C`**, **`D`**, plus **`FULL COMBO`** and **`ALL MARVELOUS`** banners.
- **Custom Background Image & Custom Music Per Level (10 Levels)**:
  - Each level showcases its custom background image full-screen with beat-synced gentle camera zoom, a GL-Compatibility-safe reactive spotlight/vignette shader (`shaders/stage_fx.gdshader`), flanking beat-reactive visualizer bars, and a frosted translucent center dance highway so arrows remain razor-sharp over any artwork.
  - Live **Music Preview** on the Main Menu and 5×2 **10-Level Select** grid (jumps straight to each song's chorus drop!).
  - **In-Game Stage Customizer**: Click `✎` on any level card (or inside Pause / Results) to load custom `.png` / `.jpg` / `.webp` backgrounds and `.wav` / `.ogg` / `.mp3` songs directly from disk, preview audio, measure tempo with **TAP BPM**, set **Song Offset (ms)**, adjust **Dim** and **Fill / Fit** framing, and save persistently!
- **Modifiers, Calibration & Auto-Play**:
  - Scroll speed presets (`0.75×`, `1.0×`, `1.25×`, `1.5×`, `1.75×`, `2.0×`).
  - Difficulty density modes (`CHILL`, `STANDARD`, `TURBO`) layered cleanly over each level's native chart.
  - Live **Audio Sync Offset** (`-150 ms` to `+150 ms`), **No-Fail Mode**, **Sequential vs. All-Unlocked** progression, and **`AUTO-PLAY` Showcase (`F8`)** so you can immediately watch any stage's background, music, and chart play cleanly (auto-play runs never overwrite legitimate high scores).
  - Pause menu resumes with a crisp **3-2-1 beat countdown**.
- **Persistent Auto-Saves**:
  - Per-level high scores, accuracies, ranks, full combos, settings, and runtime custom background/music paths save to `user://dance_save_<pack_id>.cfg`.

## Keyboard Shortcuts
- `←` `↓` `↑` `→` — Hit dance arrows (and browse stages on Main Menu / Level Select)
- `A` `S` `W` `D` — Optional secondary dance keys (toggleable in Settings)
- `Enter` / `Space` — Start selected level (Main Menu / Level Select) or advance on Results
- `L` — Toggle between Main Menu Home & 10-Level Select grid
- `C` — Open the **In-Game Stage Customizer** for the selected level
- `P` / `Esc` — Pause / Resume (with 3-2-1 countdown) or close modal
- `R` — Quick restart current stage
- `F8` — Toggle **Auto-Play Showcase**

---

## Default 10 Levels (Backgrounds & Music)

| # | Stage Title | Genre / Vibe | BPM | Length | Difficulty | Rating | Background File | Music File |
| :-: | :--- | :--- | :-: | :-: | :-: | :-: | :--- | :--- |
| 1 | **Sunset Boulevard** | Nu-Disco • Funk Pop | `106` | `1:01` | EASY | `2★` | `level_01_bg.png` | `level_01.wav` |
| 2 | **Sakura Arcade** | City Pop • Kawaii Synth | `114` | `0:57` | EASY | `3★` | `level_02_bg.png` | `level_02.wav` |
| 3 | **Emerald Lounge** | Deep House • Groove | `120` | `0:58` | NORMAL | `4★` | `level_03_bg.png` | `level_03.wav` |
| 4 | **Midnight Roller** | Synthwave • Retro Disco | `126` | `0:56` | NORMAL | `5★` | `level_04_bg.png` | `level_04.wav` |
| 5 | **Solar Mirage** | Electro-Funk • Desert Wave | `132` | `0:57` | NORMAL | `6★` | `level_05_bg.png` | `level_05.wav` |
| 6 | **Subzero Club** | Eurodance • Future Bass | `138` | `0:58` | HARD | `7★` | `level_06_bg.png` | `level_06.wav` |
| 7 | **Neon Monsoon** | Cyberpunk • Acid Techno | `145` | `0:58` | HARD | `8★` | `level_07_bg.png` | `level_07.wav` |
| 8 | **Inferno Stage** | High-NRG • Synth Rock | `152` | `0:56` | EXPERT | `9★` | `level_08_bg.png` | `level_08.wav` |
| 9 | **Astral Express** | Uplifting Trance • Rave | `162` | `0:58` | EXPERT | `9★` | `level_09_bg.png` | `level_09.wav` |
| 10 | **Supernova Finale** | Hyper J-Core • Boss Stage | `174` | `1:00` | MASTER | `10★` | `level_10_bg.png` | `level_10.wav` |

---

## How to Use Your Own Custom Background Images & Custom Music

### Option 1 — Live In-Game Stage Customizer (Fastest!)
1. Launch the game and click **`CUSTOMIZE STAGE`** (or press `C`, or click `✎` on any of the 10 cards in Level Select, or inside the Pause/Results menus).
2. Click **`Browse Image...`** to select any `.png`, `.jpg`, `.jpeg`, or `.webp` background image. Toggle **Fill Frame / Fit Full Image** and drag the **Dim** slider while watching the live highway legibility preview.
3. Click **`Browse Audio...`** to select any `.wav`, `.ogg`, or `.mp3` music file.
4. Click **`▶ Test`** and tap **`TAP BPM`** along to the beat (or type the exact BPM) and fine-tune **Song Offset (ms)**.
5. Click **`SAVE STAGE CHANGES`** — the chart automatically adapts to your song's BPM and full duration!

### Option 2 — Drag & Drop in the Godot Inspector (`config/dance_pack.tres`)
1. Double-click **`config/dance_pack.tres`** in the Godot FileSystem dock.
2. Under **`Quick Swap Overrides`**, drag up to 10 textures into `quick_background_images` and up to 10 `AudioStream` files (`.wav`, `.ogg`, `.mp3`) into `quick_music_tracks`.
3. *(Optional)* Expand **`Level Settings (10 Levels) → level_configs`** (`0`..`9`) to edit `level_title`, `artist_label`, `genre_label`, `bpm`, `music_offset_sec`, `background_dim`, `accent_color`, `scroll_speed_px`, difficulty flags, or write a manual beat chart in **`custom_chart_text`**.
4. Save `dance_pack.tres` (`Cmd+S` / `Ctrl+S`).

### Option 3 — Replace Files Directly on Disk
- **Backgrounds**: Replace `assets/backgrounds/level_01_bg.png` through `level_10_bg.png` (`1280×720` recommended; any aspect ratio scales cleanly).
- **Music**: Replace `assets/music/level_01.wav` through `level_10.wav` (update matching `bpm` inside `config/dance_pack.tres` if your replacement song has a different tempo).

### Optional Manual Step Charts (`custom_chart_text`)
Inside any level's `DanceLevelData` in `config/dance_pack.tres`, paste one line per beat event to override the automatic beat generator:
```text
# beat:LANES (L=Left, D=Down, U=Up, R=Right)  |  Add =BEATS for Freeze/Hold arrows
4.0:L
5.0:D
6.0:U
7.0:R
8.0:LR
10.0:U=2.0
```

## Project Layout
```text
Dance Dance Game/
├── project.godot
├── .gitignore
├── README.md
├── assets/
│   ├── branding/                    # PushOutGames Logo.png (splash & icon), cursor.png
│   ├── backgrounds/                 # level_01_bg.png .. level_10_bg.png (1280×720)
│   └── music/                       # level_01.wav .. level_10.wav (106–174 BPM WAV tracks)
├── config/
│   └── dance_pack.tres              # Master Inspector config for all 10 levels
├── shaders/
│   └── stage_fx.gdshader            # GL-Compatibility beat-reactive vignette & spotlights
├── scenes/
│   ├── main_menu.tscn               # Entry scene: Home hero + 10-Level Select
│   └── dance_game.tscn              # Active 4-lane rhythm gameplay scene
└── scripts/
    ├── dance_level_data.gd          # Resource: per-level BG, music, BPM, palette & chart config
    ├── dance_pack_config.gd         # Resource: master pack branding & quick-swap arrays
    ├── audio_loader_util.gd         # Safe runtime loader for PNG/JPG/WEBP & WAV/OGG/MP3
    ├── chart_generator.gd           # Deterministic beat-synced DDR chart generator & parser
    ├── ui_theme_factory.gd          # Neon-arcade glassmorphic StyleBoxFlat helpers
    ├── sfx_player.gd                # Autoload: procedural AudioStreamWAV hit & fanfare SFX
    ├── game_state.gd                # Autoload: pack loading, saves, records & custom overrides
    ├── dance_highway.gd             # Custom-drawn 4-lane arrow highway, particles & visualizer
    ├── settings_modal.gd            # Shared Settings, audio calibration & save-reset modal
    ├── level_customizer_modal.gd    # Shared live Background & Music Customizer + Tap BPM
    ├── main_menu.gd                 # Main Menu, live showcase, 5×2 Level Select & music preview
    └── dance_game.gd                # Gameplay controller, audio sync clock, Pause & Results
```
