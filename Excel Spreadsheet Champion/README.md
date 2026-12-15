# Excel Spreadsheet Champion (Godot 4.8)

**Excel Spreadsheet Champion** is a frantic comedy stealth-typing game built for **Godot Engine 4.8** (`GL Compatibility`).  
You are a cubicle office analyst moonlighting as an esports pro in the **Hyper Valor Legends Grand Finals**: **Hold `[SPACE]` down** to snap into the esports match and furiously type out savage PG-13 trash-talk insults to tilt the enemy team to 0% Morale — then **let go of `[SPACE]`** the instant your boss (**Mr. Henderson, VP of Synergy**) patrols around your cubicle and frantically type Excel spreadsheet work to fool him and keep your job!

## Core Gameplay Loop
- **Hold `[SPACE]` → Pro Gamer Mode (*Hyper Valor Legends*)**:
  - Holding down the Space Bar instantaneously Alt-Tabs your office monitor (with an RGB glitch wipe shader and mechanical thock) into a live animated 5v5 esports arena with scrolling **All-Chat** and live tilted enemy replies.
  - Keep your thumb on `[SPACE]` and type the highlighted trash-talk insults (`A–Z`). **Word spaces auto-skip** seamlessly so you never have to release `[SPACE]` mid-insult!
  - Every completed insult launches a neon Roast Rocket across the arena, dealing **Emotional Damage** to enemy team morale, racking up combo multipliers, and earning prize cash.
- **Release `[SPACE]` → Corporate Office Mode (*Excel Spreadsheet Champion 365*)**:
  - Letting go of `[SPACE]` instantly snaps your monitor back to a live corporate spreadsheet (`Q4_Synergy_Final_v9.xlsx`) with dynamic formulas (`=SUM(...)`, `=VLOOKUP(...)`) and a real-time **Q4 Synergy Revenue Bar Chart**.
  - **Mid-insult progress persists!** Dropping `[SPACE]` when the Boss shows up saves your half-typed insult right where you left it so you can finish roasting the enemy the second the coast clears.
- **Random Boss Patrols, Footsteps, Fake-Outs & Typing Quotas**:
  - **Mr. Henderson** patrols the office hallway at randomized intervals with directional approaching **footsteps**, hallway animations, and a **Cubicle Rearview Mirror** mounted on the corner of your monitor bezel.
  - On higher difficulties & matches, he performs cheeky **fake-outs** (stopping to compliment Brenda or turning back for his stapler).
  - When he looms behind your cubicle, you must have **`[SPACE]` released AND actively type Excel entries** to fill his **Boss Audit Quota**! Sitting idle raises Suspicion; crushing Excel cells slashes Suspicion, grows your Q4 Revenue bar chart, earns Corporate Bonus Cash, and sends him away grinning (*"PROMOTION MATERIAL!"*).
  - Dropping `[SPACE]` right before he peeks earns a **Clutch Alt-Tab Bonus**; jumping back into Gamer Mode before he clears your cubicle wall makes him whip back around!
- **5-Round Championship Ladder + Endless Title Defense**:
  - Battle through *Open Qualifier* → *Quarterfinals* → *Semifinals* → *Regional Finals* → *Grand Finals* (*MegaCorp Esports*) to claim the **Excel Spreadsheet Champion** trophy, then continue into endless **Title Defense** matches.
- **6 Persistent Desk Upgrades & 3 Shift Difficulties**:
  - Spend esports prize money & corporate bonuses on **Cherry-RGB Switches**, **Cubicle Rearview Mirror**, **Privacy Screen Filter**, **Excel Macro Shortcuts**, **Triple-Shot Espresso**, and **Noise-Canceling Headset**.
  - Choose between **Intern**, **Pro Analyst**, and **VP of Chaos** (`1.5×` score & cash), plus an optional **Chill Endless Clock** and **Spacebar Toggle Accessibility Mode** in Settings.
- **Zero External Audio Dependencies**:
  - `SfxPlayer` procedurally synthesizes 16-bit `AudioStreamWAV` audio for Cherry-RGB clicks, corporate chiclet taps, Spacebar Alt-Tab thocks, approaching leather footsteps, Boss throat-clears, caught klaxons, roast crit blasts, Excel dings, and victory fanfares.

## Controls
- **Hold `[SPACE]`** — Switch monitor to **Pro Gamer Mode** (*Hyper Valor Legends*)
- **Release `[SPACE]`** — Switch monitor back to **Excel Spreadsheet Mode** (Safe from Boss)
- **`A–Z` Keys** — Type insults (while holding `[SPACE]`) or Excel spreadsheet entries (with `[SPACE]` released). *Spaces auto-skip automatically!*
- **`Esc`** — Pause / Close Modal
- **`Enter`** — Start Shift / Next Match / Replay on overlays
- **`U`** — Open Desk Upgrades Workshop (on Main Menu / Match Victory / Shift Summary)

## Project Layout
```text
Excel Spreadsheet Champion/
├── project.godot
├── .gitignore
├── README.md
├── assets/
│   └── branding/
│       └── PushOutGames Logo.png
├── shaders/
│   ├── office_backdrop.gdshader       # Cubicle fluorescent glow, RGB monitor spill & boss warning pulse
│   └── monitor_crt_switch.gdshader    # Alt-Tab glitch wipe, Gamer scanlines & danger vignette
├── scenes/
│   ├── main_menu.tscn                 # Animated demo title screen, career stats & difficulty selector
│   └── office_game.tscn               # Live cubicle stealth-typing gameplay scene
└── scripts/
    ├── number_formatter.gd            # Comma & cash number formatting
    ├── ui_theme_factory.gd            # Dual Excel-Emerald & Cyber-Neon StyleBoxFlat builders
    ├── prompt_bank.gd                 # 4-tier PG-13 gamer insults, enemy rage replies, Excel tasks & boss quips
    ├── sfx_player.gd                  # Autoload: procedural 16-bit AudioStreamWAV synthesizer
    ├── game_state.gd                  # Autoload: cash economy, 6 upgrades, career ranks, settings & auto-saves
    ├── office_arena.gd                # 2D office hallway, animated Boss, dual-mode monitor & Spacebar visualizer
    ├── upgrades_modal.gd              # Cubicle Gear & Desk Upgrades workshop modal
    ├── settings_modal.gd              # Difficulty, volume, FX toggles, accessibility & save reset modal
    ├── office_game.gd                 # Hold-SPACE input engine, typing evaluator, Boss AI & match loop
    └── main_menu.gd                   # Main menu UI & live cubicle showcase
```

## Running
Open `Excel Spreadsheet Champion/project.godot` in **Godot 4.8** and press **F5** (Play).
