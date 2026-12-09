# SandFall — Alchemical Physics Sandbox

A real-time falling-sand cellular automata & hybrid ballistic physics game built for **Godot 4.7 (`GL Compatibility`)** — ready for Desktop and Web export with zero external audio dependencies.

## Features

- **32 Paintable Elements + 3 Emergent Cells (`Blossom`, `Ember`, `Spark`)** across 5 filterable categories:
  - **Powders:** `Sand`, `Soil`, `Salt`, `Snow`, `Ash`, `Gunpowder`
  - **Liquids:** `Water`, `Oil` *(floats on Water!)*, `Lava`, `Acid` *(dissolves solids, contained by Glass/Obsidian)*, `Liquid Cryo`, `Nitro`
  - **Solids:** `Stone`, `Wood`, `Metal` *(conducts electricity!)*, `Glass`, `Ice`, `Obsidian`, `Cloner` *(infinite emitter)*, `Void` *(drain)*
  - **Gas & Life:** `Seed`, `Plant` *(drinks Water & grows glowing `Blossom`s!)*, `Fire`, `Steam` *(condenses into falling rain!)*, `Smoke`, `Methane Gas`
  - **Pyro & FX:** `Firework` *(6 multi-pattern bursts!)*, `Mortar Shell` *(fuse/wire-triggered launcher)*, `Fuse`, `TNT`, `Lightning`, `Meteor`
- **Hybrid Ballistic Physics:**
  - Explosions (`TNT`, `Nitro`, `Gunpowder`, `Meteor`) and the `Blast` / `Wind` / `Vortex` tools launch real loose grid cells into flying ballistic debris that arcs under gravity and re-solidifies seamlessly back into the grid.
  - **6 Randomized Firework Starburst Patterns:** *Peony Sphere, Chrysanthemum Trails, Double Ring, Willow Cascade, Crossette Split (secondary mini-bursts), and Heart / Rainbow Spiral Pinwheel*.
  - Glowing firework & fuse sparks physically ignite Oil, Gas, Gunpowder, Fuse, and Plants on contact.
- **Real-Time GLSL Lighting & Post-FX (`shaders/sandfall_canvas.gdshader`):**
  - Crisp nearest-neighbor cellular grains with subtle micro-bevel shading.
  - Incremental GPU emissive buffer with dual-ring radial bloom casting colored bounce light onto adjacent matter.
  - Up to 4 simultaneous radial shockwave distortion rings on explosions & firework bursts.
  - Toggleable **Infrared Thermal Vision** (`[T]`) mapping `-196°C` Cryo to `1250°C` Lava.
- **High-Performance Cellular Engine (`scripts/sand_sim.gd`):**
  - Flat `PackedByteArray` buffers with `16×16` dirty-chunk wake/sleep skipping.
  - Incremental RGBA8 albedo & glow byte writes (zero full-grid render pass).
  - Alternating horizontal scan parity for symmetrical sand piles and fluid flow.
  - Wireworld-style refractory electric current wave propagation across `Metal` & `Water`.
- **8 Instant Playable Scene Presets:**
  - *Alchemist Terrarium*, *Fireworks Citadel*, *Volcano Island*, *Oil Rig Inferno*, *Acid Laboratory*, *Prism Hourglass*, *Tesla Circuit*, and *Blank Obsidian*.
- **Alchemy Reaction Codex & Mini Challenges:**
  - **20 Discoverable Physics Reactions** with animated toast alerts, Alchemy Score, and persistent `user://sandfall_save.cfg` tracking.
  - **6 Playable Physics Challenges** (*Bloom the Oasis*, *Glassblower's Forge*, *Grand Finale Show*, *Oil Slick Cleanup*, *Obsidian Forgemaster*, *Sky Rainmaker*).
- **Interactive Tools & Chamber Physics:**
  - `Paint`, `Line` (`Shift+Drag`), `Erase` (`Right-Click`), `Wind Gust`, `Gravity Vortex`, `Blast Shockwave`, and `Eyedropper` (`Alt+Click`).
  - Circle, Block, and Spray brush shapes + Overwrite toggle + 8-step FastLZ Undo (`Ctrl/Cmd+Z`).
  - **Gravity modes:** Normal, Low-G Moon, Zero-G Float, Reverse Anti-Gravity.
  - **Wind presets:** Gale Left, Breeze Left, Calm, Breeze Right, Gale Right, plus Edge Wrap and Open Sky toggles.
- **4-Slot Persistent World Snapshots & HD PNG Export:**
  - Save/load FastLZ-compressed worlds with live pixel thumbnails, or export crisp 4× pixel-art PNG captures to `user://`.
- **Procedural Sound Synth (`scripts/sfx_player.gd`):**
  - Rate-limited 16-voice `AudioStreamWAV` synthesizer for sand pour, water plinks, fire crackle, steam/acid sizzle, fuse hiss, rocket whooshes, booming firework bursts, TNT explosions, electric zaps, sprouts, freeze chimes, and discovery fanfares.
- **Live Interactive Main Menu:**
  - Full-screen running SandFall diorama — click anywhere on the night sky behind the card to launch live fireworks!

## Controls & Shortcuts

| Shortcut | Action |
|---|---|
| `Left Click / Drag` | Apply active tool / paint element |
| `Right Click / Drag` | Quick erase anytime |
| `Shift + Drag` | Draw straight line segment |
| `Alt + Click` | Eyedropper sample element under cursor |
| `Mouse Wheel` or `[` / `]` | Adjust brush radius (`1–24`) |
| `1`–`0` | Quick elements (`Sand`, `Water`, `Oil`, `Fire`, `Lava`, `Acid`, `Stone`, `Gunpowder`, `Plant`, `Firework`) |
| `B` / `L` / `E` | Brush / Line / Eraser tool |
| `W` / `V` / `X` / `I` | Wind / Vortex / Blast / Eyedropper tool |
| `Space` / `.` | Pause-Resume / Single-frame Step |
| `Ctrl+Z` / `Cmd+Z` | Undo last stroke (up to 8 steps) |
| `F` | Launch quick 3-rocket Firework salute |
| `T` / `G` | Toggle Thermal Vision / Blueprint Grid |
| `R` / `C` | Reload current preset / Clear chamber |
| `Esc` | Close modal or return to Paint tool |

## Inspector Customization

Edit [`config/sandfall_config.tres`](config/sandfall_config.tres) in the Godot Inspector to tune default grid resolution (`256×144` recommended; switchable in-game to `192×112` for ultra-fast Web performance), default brush radius, bloom strength, default preset, and ballistic particle caps.

## Project Structure

```text
SandFall Game/
├── project.godot
├── assets/branding/          # PushOutGames Logo & cursor
├── config/sandfall_config.tres
├── scenes/
│   ├── main_menu.tscn        # Live diorama title screen
│   └── sandfall_game.tscn    # Main physics sandbox & challenge HUD
├── shaders/
│   └── sandfall_canvas.gdshader
└── scripts/
    ├── elements.gd           # 36-ID element registry & physical properties
    ├── reactions.gd          # 20 Codex reactions, 8 presets & 6 challenges
    ├── sandfall_config.gd    # Inspector Resource class
    ├── game_state.gd         # Autoload persistence & 4 snapshot slots
    ├── sfx_player.gd         # Autoload procedural AudioStreamWAV synth
    ├── ui_theme_factory.gd   # Obsidian Alchemist glassmorphic UI styles
    ├── sand_sim.gd           # Cellular automata + hybrid ballistic engine
    ├── sand_canvas.gd        # Shader host, vector overlay & input controller
    ├── codex_modal.gd        # 20-reaction discovery codex modal
    ├── challenges_modal.gd   # 6-challenge selector modal
    ├── snapshots_modal.gd    # 4-slot world save/load & PNG export modal
    ├── settings_modal.gd     # Audio, glow, debug & resolution settings
    ├── main_menu.gd          # Title screen controller
    └── sandfall_game.gd      # Main gameplay HUD & shortcuts
```

## Opening in Godot

1. Open **Godot 4.7** (GL Compatibility renderer).
2. Click **Import** and select `SandFall Game/project.godot`.
3. Press **F5** (Play Project) to launch the live diorama Main Menu.
