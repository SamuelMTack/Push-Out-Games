# Click Battler (Godot 4.7)

An **Osu!-style Timed Reflex Click Battler** built for **Godot 4.7** (`GL Compatibility`), inspired by classic arcade over-the-shoulder duelists (*Punch-Out!!*) and precision rhythm-circle combat (*Osu!*).

## Key Features

- **Osu!-Style Timed Combat Spots**: Click (or tap `Z` / `X` while hovering) on randomly placed shrinking approach-ring targets at the exact lock-in moment:
  - **Attack Spots (Crimson / Crossed Blades)** — Slash the Villain, build your Combo multiplier, and charge your Counter Overdrive meter. Includes linked multi-hit Osu! combo streams (`1 -> 2 -> 3`).
  - **Block Spots (Electric Cyan / Hex Shield)** — Defend against telegraphed Villain assaults (complete with warning glint & threat beam). Land a **Perfect Block (Parry)** to take zero damage, stun the Villain, and immediately spawn a **Golden Counter Spot**!
  - **Counter Spots (Radiant Gold / Riposte Starburst)** — Triggered by Perfect Parries and at 100% **Counter Overdrive** (3-hit golden Counter Barrage!) for huge critical burst damage, micro hit-stop, and bonus sustain.
- **Translucent Foreground Hero**: Your rear-view cyber-fantasy Hero stands in the foreground overlapping the center stage with clean uniform translucency (`SubViewport` + `shaders/hero_ghost.gdshader` rim lighting), keeping the Villain completely visible behind them. Adjust **Hero Opacity live** (18%–90%, default 48%) directly from the bottom-left HUD slider or the Settings modal!
- **8 Built-In Random Villains**: Non-repeating random encounters (with Boss waves every 4th round) against *Kurogane Ronin*, *Vespera the Hex Queen*, *Ironjaw Crusher*, *Volt Viper*, *Lord Dreadbone*, *Pyroclast Titan*, *Frostbite Valkyrie*, and *Eclipse Overlord*.
- **Full Custom Enemy Image Studio**:
  - Open **Change Enemy Image** from the Main Menu or click **ENEMY IMAGE** right inside a live battle to swap any of the 8 Villains — or all 8 at once — with your own `.png`, `.jpg`, `.jpeg`, or `.webp` images!
  - Supports **Native OS File Picker**, **HTML5 Web Upload (`JavaScriptBridge`)**, and **Drag & Drop** directly onto the game window (even mid-battle!).
  - Includes **4 Framing Styles** (*Cutout*, *Arena Card*, *Portrait Emblem*, *Full Fit*), **1-Click Solid-Background Auto-Remover** with adjustable tolerance, scale, vertical offset, horizontal flip, custom Villain name/title, **Pin Villain** toggle, and persistent storage in `user://custom_enemies/`.
  - Also supports Inspector-level customization via `config/battler_pack.tres`.
- **Roguelite Escalation & Procedural SFX**: Pick 1 of 3 battle perks after every Villain KO, chase `SS / S / A / B` accuracy ranks across 3 difficulties (*Apprentice*, *Duelist*, *Grandmaster*), with 100% procedural 16-bit WAV audio synthesis (zero external audio dependencies).

## Controls

| Action | Input |
|---|---|
| Strike / Block / Counter Spot | **Left Click**, **Right Click**, or **`Z` / `X`** (at mouse cursor) |
| Pause / Close Modal | **`Esc`** |
| Live-Swap Current Enemy Image | **Drag & Drop** any `.png` / `.jpg` / `.webp` onto the game window |

## Project Structure

```text
Click Battler/
├── project.godot
├── assets/
│   ├── branding/PushOutGames Logo.png
│   └── enemies/villain_01.png .. villain_08.png
├── config/
│   └── battler_pack.tres
├── scenes/
│   ├── main_menu.tscn
│   └── battle_game.tscn
├── scripts/
│   ├── game_state.gd              # Autoload: settings, hero opacity, villain roster & overrides, save data
│   ├── sfx_player.gd              # Autoload: procedural 16-bit WAV combat SFX synthesizer
│   ├── main_menu.gd               # Live animated Villain + Translucent Hero showcase menu
│   ├── battle_game.gd             # Battle HUD, quick opacity slider, perk picker, pause/gameover, drag-drop
│   ├── battle_arena.gd            # Osu! timed spot engine, Villain AI choreographer, hit detection & VFX
│   ├── hero_fighter_view.gd       # SubViewport articulated foreground Hero renderer
│   ├── enemy_customizer_modal.gd  # Full Enemy Image Studio with live Hero-in-front preview
│   ├── settings_modal.gd          # Hero opacity, difficulty, opponent pin, audio & combat feel settings
│   ├── image_upload_util.gd       # Safe PNG/JPG/WEBP loader, user:// persistence & flood-fill BG remover
│   ├── villain_data.gd            # VillainData Resource class
│   ├── battler_pack_config.gd     # BattlerPackConfig Resource class
│   └── number_formatter.gd        # Score & stat formatting helpers
└── shaders/
    ├── battle_arena.gdshader      # Dynamic themed spotlight/grid/ember combat arena shader
    ├── enemy_portrait.gdshader    # 4-mode Villain framing + telegraph/hit/stun/enrage/KO dissolve shader
    └── hero_ghost.gdshader        # Uniform foreground opacity + luminous silhouette rim shader
```
