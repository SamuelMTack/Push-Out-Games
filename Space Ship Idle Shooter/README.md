# Space Ship Idle Shooter — Starfall Arsenal (Godot 4.7)

A polished **Space Ship Idle Shooter** incremental game built for **Godot Engine 4.7** (`GL Compatibility`).  
Command an auto-piloting starfighter against escalating waves of aliens and Dreadnought bosses, spend **Points** on **damage, fire cooldown, overdrive cooldown, multi-shot, crit, bounty, and wingman drone upgrades**, unlock and swap between **6 distinct bullet types**, and permanently unlock **10 illustrated Gallery Images** as your **Total Points** climb.

## Key Features
- **Hands-Free Idle Combat + Optional Active Assist**:
  - Custom-drawn vector starfighter with animated ion thrusters, evolving wingtip weapon pods, recoil, muzzle flashes, and **diegetic radial Shot Cooldown & Overdrive rings**.
  - Custom GL-Compatibility-safe `shaders/space_nebula.gdshader` scrolling deep-space nebula that smoothly shifts palettes across **10 Cosmic Sectors**.
  - **5 Alien Archetypes** (Scout Swarmer, Striker Saucer, Armored Beetle, Phase Wisp, and rare **Golden Comet Treasure UFO** jackpots) plus **Dreadnought Bosses every 5 waves** with a segmented Boss HP bar and retreat timer (no punishing game over — if a boss retreats, you safely farm the previous wave and can click **BOSS W#** anytime to retry).
  - **Click / Drag anywhere in the arena** to temporarily steer, lock onto a specific alien, fire rapid micro-bolts, and recharge **Overdrive** faster. Release to smoothly resume smart Auto-Pilot.
- **7 Incremental Upgrades (`×1` / `×5` / `MAX` Buy Modes + `[1]`–`[7]` Hotkeys)**:
  1. **Weapon Damage (`[1]`)** — Raises base damage dealt by every bullet and drone shot.
  2. **Fire Cooldown (`[2]`)** — Shortens the cooldown between cannon shots (`0.62s` down to `0.085s` base!).
  3. **Volley / Multi-Shot (`[3]`)** — Adds extra bullets, wider scatter fans, deeper railgun pierce, larger nova splash/shells, bigger missile salvos, or extra Tesla lightning chains.
  4. **Overdrive Cooldown (`[4]`)** — Shortens **Overdrive Hyper-Barrage** cooldown (`24.0s` down to `5.5s`) and increases active duration (`6.0s` → `10.4s`).
  5. **Crit Overcharge (`[5]`)** — Raises critical hit chance (`6%` → `68.5%`) and critical damage multiplier (`1.8×` → `5.3×`).
  6. **Bounty Multiplier (`[6]`)** — Multiplies Points earned from alien kills, jackpots, bosses, and wave clear bonuses.
  7. **Wingman Drones (`[7]`)** — Deploys up to **4 autonomous escort drones** that inherit your currently equipped bullet type.
- **6 Unlockable & Swappable Bullet Types (`[Q]` / `[E]` or Quick-Switch Bar)**:
  - Each newly unlocked bullet type **also** grants a permanent **`+20%` Arsenal Mastery Damage Bonus** across **all** weapons!
  1. **Pulse Laser** (Starter) — Rapid, focused twin-core cyan energy bolts (`1.00×` DMG, `1.00×` CD).
  2. **Plasma Scatter** (`260 pts`) — Wide emerald fan volley of 3+ angled plasma darts (`0.72×` DMG/dart, `1.12×` CD).
  3. **Railgun Lance** (`2,600 pts`) — Blazing gold hyper-velocity slug piercing 3+ aliens (`2.25×` DMG, `1.28×` CD).
  4. **Nova Mortar** (`20K pts`) — Unstable coral plasma shells with `75%` AoE blast rings (`2.75×` DMG, `1.34×` CD).
  5. **Seeker Missiles** (`140K pts`) — Twin curving homing micro-torpedoes with thruster trails (`2.45×` DMG, `1.18×` CD).
  6. **Arc Tesla** (`820K pts`) — Instant chain-lightning strike jumping across 3+ nearby aliens (`4.10×` DMG, `0.94×` CD).
- **10 Total-Point-Unlocked Gallery Images + Full-Screen Lightbox**:
  - Gallery unlocks are tracked by **lifetime Total Points** — **spending Points on upgrades or new bullet types never sets back your Gallery unlocks!**
  - Live **Next Gallery Unlock** progress card in the Command Dock, celebratory **clickable Unlock Toast notifications** with mini thumbnails, **All / Unlocked / Locked** filters, `Fit` / `Fill` toggle, and a **Full-Screen Lightbox Viewer** (`←`/`→` browse, `1.0× / 1.5× / 2.0×` zoom, scroll-wheel zoom, drag-to-pan, `F` Fit/Fill, `Esc` close).
  - Open the Gallery right from battle (`[G]`) while your idle spaceship continues fighting and earning points in the background!
- **Persistent Auto-Saves & Zero External Audio Dependencies**:
  - Points, Total Points, upgrade levels, unlocked/equipped bullet types, wave progress, gallery unlocks, and settings save automatically to `user://space_idle_save_<pack_id>.cfg`.
  - Procedural `AudioStreamWAV` synthesizer (`SfxPlayer`) generates weapon-specific firing effects, crits, explosions, boss alarms, upgrade chimes, and gallery unlock fanfares.

## Keyboard Shortcuts
- **Click / Drag (Arena)** — Optional manual steer, target lock, assist bolts & faster Overdrive recharge
- `1`–`7` — Quick-buy upgrades 1 through 7
- `B` — Cycle bulk Buy Mode (`x1` / `x5` / `MAX`)
- `Q` / `E` — Cycle between unlocked Bullet Types
- `Tab` — Switch right dock between **Upgrades** and **Bullets** tabs
- `Space` — Activate **Overdrive Hyper-Barrage** (when ready)
- `G` — Open / close the **10-Image Gallery**
- `←` / `→` — Browse unlocked prints in the Lightbox
- `F` — Toggle `Fit Screen` / `Fill Frame` in the Gallery & Lightbox
- `Esc` — Close Lightbox / modal, or return to Main Menu

---

## Default 10 Gallery Images & Total Point Milestones

| # | Image Title | Sector | Tag | Total Points to Unlock |
| :-: | :--- | :--- | :-: | :-: |
| 1 | Orbital Dawn | Sector 01 • Low Terra Orbit | TIER I | `150` |
| 2 | Emerald Nebula Reef | Sector 02 • Viridian Drift | TIER II | `600` |
| 3 | Crimson Dyson Ring | Sector 03 • Solis Forge | TIER III | `2,200` |
| 4 | Saturnine Ice Gardens | Sector 04 • Cassini Vault | TIER IV | `7,500` |
| 5 | Amethyst Spire Citadel | Sector 05 • Vespera Moon | TIER V | `24,000` |
| 6 | Solar Sail Regatta | Sector 06 • Helios Current | TIER VI | `75,000` |
| 7 | Bioluminescent Exo-Ocean | Sector 07 • Thalassa IX | TIER VII | `220,000` |
| 8 | Obsidian Asteroid Foundry | Sector 08 • Vulcan Belt | TIER VIII | `650,000` |
| 9 | Chronos Wormhole Gate | Sector 09 • Aether Rift | TIER IX | `1,850,000` |
| 10 | Supernova Crown | Sector 10 • Celestial Core | APEX | `5,000,000` |

---

## How to Swap In Your Own 10 Gallery Images

### Option 1 — Quick Drag & Drop in the Godot Inspector
1. Double-click **`config/shooter_pack.tres`** in the Godot FileSystem dock.
2. Under **`Game Branding`**, customize `game_title`, `game_subtitle`, and `pack_id` (changing `pack_id` keeps save files separate per game).
3. Expand **`Quick Image Swap → quick_gallery_images`** and drag textures into slots `0`..`9` — any non-null slot automatically overrides that image!
4. *(Optional)* Expand **`Gallery Collection (10 Images) → gallery_items`** to edit titles, sector subtitles, captions, accent colors, rarity tags, and `unlock_points` milestones.
5. Save `shooter_pack.tres` (`Cmd+S` / `Ctrl+S`).

### Option 2 — Replace PNG Files on Disk
Replace **`assets/gallery/gallery_01.png`** through **`gallery_10.png`** keeping the exact filenames. Default starter prints are `1200×800` (3:2), though any aspect ratio fits cleanly inside the Gallery and Lightbox.

### Option 3 — Reusable Multiple Packs
Duplicate `config/shooter_pack.tres`, assign your images and a unique `pack_id`, and assign it to **`custom_pack`** on the root `MainMenu` node in `scenes/main_menu.tscn`.

## Creator Testing Tips
- Set **`debug_unlock_all_gallery = true`** in `config/shooter_pack.tres` to preview all 10 images immediately in the Gallery & Lightbox (uncheck before exporting).
- Adjust **`unlock_threshold_scale`** (e.g., `0.25` for fast playtesting) in `config/shooter_pack.tres` to scale every image's unlock milestone at once.

## Project Layout
```text
Space Ship Idle Shooter/
├── project.godot
├── .gitignore
├── README.md
├── assets/
│   ├── branding/                  # PushOutGames Logo.png (splash & icon), cursor.png
│   └── gallery/                   # gallery_01.png .. gallery_10.png (1200×800 sci-fi prints)
├── config/
│   └── shooter_pack.tres          # Master Inspector config (branding + 10 gallery images & milestones)
├── shaders/
│   └── space_nebula.gdshader      # GL-Compatibility deep-space scrolling nebula shader
├── scenes/
│   ├── main_menu.tscn             # Entry scene: live demo showcase, stats, gallery preview strip
│   └── shooter_game.tscn          # Active gameplay scene: space arena + Command Dock HUD
└── scripts/
    ├── gallery_image_data.gd      # Resource: per-image texture, title, caption, accent & unlock_points
    ├── shooter_pack_config.gd     # Resource: master pack branding, quick-swap array & tuning
    ├── number_formatter.gd        # Compact & comma-separated incremental number formatting
    ├── ui_theme_factory.gd        # Deep-space cockpit StyleBoxFlat & button styling helpers
    ├── bullet_icon.gd             # Custom-drawn procedural mini icons for all 6 bullet types
    ├── sfx_player.gd              # Autoload: procedural AudioStreamWAV sci-fi SFX engine
    ├── game_state.gd              # Autoload: economy, 7 upgrades, 6 bullet types, 10 gallery unlocks, saves
    ├── space_arena.gd             # Real-time idle shooter engine: ship, drones, bullets, aliens, bosses
    ├── gallery_overlay.gd         # Shared 10-image Gallery grid & full-screen zoom/pan Lightbox viewer
    ├── settings_modal.gd          # Shared Settings & save-reset confirmation modal
    ├── shooter_game.gd            # Gameplay HUD, Overdrive bar, unlock toasts, Upgrades & Bullets dock
    └── main_menu.gd               # Main Menu hero, live 6-weapon showcase & embedded Gallery/Settings
```
