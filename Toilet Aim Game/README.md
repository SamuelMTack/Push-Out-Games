# Golden Stream: Toilet Aim (Godot 4.7)

A hilarious first-person precision arcade game built for **Godot Engine 4.7** (`GL Compatibility`).  
Fight unpredictable random directional pulls with your mouse to keep your stream locked on the center of the toilet water, earn continuous **proximity points** & **streak combos**, spend points on **Skin Tokens**, and **upload any custom image** (`.png`, `.jpg`, `.jpeg`, `.webp`) to reimage the toilet as a **3D glazed opacity skin** while preserving the exact toilet shape, contours, chrome hardware, and glossy porcelain lighting!

## Key Features
- **Mouse Control vs. Random Multi-Directional Pull Physics**:
  - Smooth spring-damper mouse steering against layered random directional forces: wandering 360° drift, pressurized liquid turbulence, end-of-stream sputter, and named **Pull Surge Events** (*Sudden Left Pull*, *Sudden Right Pull*, *High Pressure Overshoot*, *Arc Drop Pullback*, *Diagonal Cross-Draft*, *Pee Shiver Jolt*, *Vortex Swirl Drift*).
  - Live translucent **Pull Direction Arrow** and elastic tether around your landing point let you read and counter-steer sudden pulls in real time.
  - Risk/reward **Power Boost** (`Hold Left Mouse` for `+25%` points and wilder pressure) and **Zen Focus Hold** (`Hold Right Mouse` or `Space` to calm pulls during clutch surges).
- **Continuous Proximity Scoring & Streak Combos**:
  - Points scale smoothly with how close your stream lands to the **Bullseye Center** of the bowl water:
    - **Golden Bullseye** (`88%–100%`) — Maximum pts/sec + rapid Streak Combo up to **`×5.00`**
    - **Splash Water** (`58%–88%`) — High points + dynamic shader water ripples & foam bubbles
    - **Inner Porcelain Wall** (`26%–56%`) — Medium points + glistening wet ceramic sheen
    - **Porcelain Rim** (`5%–24%`) — Low points + rim drops & combo drain
    - **Floor Miss** (`0%`) — Splashes puddles onto the bathroom tiles and breaks streak (keep a spotless floor for a **Clean Floor Bonus**!)
  - Animated **Toilet Flush** at round end (or anytime via `[F]`) with chrome lever animation, swirling drain vortex shader, and synthesized flush audio.
- **Points → Skin Tokens → Upload Custom Toilet Opacity Skins**:
  - Buy **1 Skin Token** for **`1,000 PTS`** (or a **5× Token Pack** for **`4,000 PTS`**) directly from the HUD, Round Summary, or **Toilet Skin Studio (`[K]`)**.
  - Spend **1 Skin Token** to upload any `.png`, `.jpg`, `.jpeg`, or `.webp` via native OS File Picker, Drag & Drop onto the game window, or HTML5 Web file upload. Tokens are only spent after a valid image loads.
  - Custom GLSL **`toilet_skin.gdshader`** strictly clips your uploaded image to the **exact 3D Toilet shape silhouette**, keeps chrome flush hardware recognizable, preserves tank bevels, rim curvature, and inner basin shading, and overlays glossy porcelain specular highlights.
  - Real-time **Opacity Skin Tuner**: adjust **Skin Opacity (`10%–100%`)**, **3D Toilet Shape Shading & Glaze (`0%–100%`)**, **4 Ceramic Blend Styles** (*Opacity Glaze*, *Ceramic Dye*, *Vivid Overlay*, *Hydro-Dip Full*), **Image Framing** (*Cover Shape*, *Tile Repeat*, *Stretch Fit*), **Zoom**, **Pan X/Y**, and **Wrap Inner Bowl Wall**.
  - Includes **Classic Porcelain** (free) plus **6 unlockable Designer Skins** (*24K Golden Throne*, *Cosmic Nebula*, *Diner Checkerboard*, *Volcanic Magma*, *Synthwave Grid*, *Emerald Marble*) and unlimited persistent uploaded custom skins saved under `user://custom_toilet_skins/`.
- **Stream Upgrades, 3 Difficulties, Endless Freeplay & Reactive Procedural Audio**:
  - **4 Upgrades (`[U]`)**: *Steady Grip*, *Hydration Tank*, *Golden Stream*, and *Zen Focus Hold*.
  - **3 Difficulties**: *Chill Flow*, *Classic Arcade*, and *Wild Pressure* — plus **Endless Freeplay** mode.
  - **Zero External Audio Files**: `SfxPlayer` synthesizes 3 seamless looping surface-reactive stream voices (hollow water splash, ceramic hiss, floor splatter) that crossfade live as your aim moves, plus flush vortex, chimes, gusts, and token fanfares.

## Controls
- **Mouse Move** — Aim and counter-steer random pulls
- **Left Click / `Space` (when Ready)** — Start stream round
- **Hold Left Mouse** — Power Boost (`+25%` points, stronger wobble)
- **Hold Right Mouse / `Space`** — Zen Focus (calms random pulls)
- **`K`** — Open Toilet Skin Studio & Token Shop
- **`U`** — Open Stream Upgrades
- **`F`** — Manual Flush & Reset
- **`Esc`** — Close open modal or return to Main Menu

## Project Layout
```text
Toilet Aim Game/
├── project.godot
├── .gitignore
├── README.md
├── assets/
│   └── branding/
│       └── PushOutGames Logo.png
├── shaders/
│   ├── toilet_skin.gdshader       # Opacity-skin 3D ceramic glaze shader
│   └── toilet_water.gdshader      # Bowl water ripples, bullseye rings & flush vortex
├── scenes/
│   ├── main_menu.tscn             # Title screen + live equipped toilet showcase
│   └── toilet_game.tscn           # Gameplay scene + HUD + modals
└── scripts/
    ├── number_formatter.gd        # Comma & compact integer formatting
    ├── ui_theme_factory.gd        # Glassmorphic dark-slate & gold UI helpers
    ├── image_upload_util.gd       # Safe PNG/JPG/WEBP loader & user:// persistence
    ├── toilet_art_builder.gd      # Procedural 3D-shaded Toilet silhouette, AO/glaze masks & 6 designer skins
    ├── sfx_player.gd              # Autoload: procedural surface-reactive AudioStreamWAV synth
    ├── game_state.gd              # Autoload: points, Skin Tokens, custom skins, upgrades & save file
    ├── toilet_arena.gd            # Bathroom scene, parabolic stream, random pull engine & proximity scoring
    ├── skin_studio_modal.gd       # Token Shop, image upload (Desktop/Web/Drag&Drop) & Opacity Tuner
    ├── upgrades_modal.gd          # Point upgrade workshop
    ├── settings_modal.gd          # Difficulty, Endless mode, sensitivity & visual helper toggles
    ├── toilet_game.gd             # Gameplay HUD, proximity gauge, surge alerts & round summary
    └── main_menu.gd               # Main menu UI & live toilet preview
```
