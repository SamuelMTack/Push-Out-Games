# Evil Survivor — Steam Storefront Copy & Steamworks Configuration

## 1. Basic Store Info
- **Title:** Evil Survivor
- **Developer / Publisher:** Push-Out Games
- **Primary Genre:** Action, Casual, Indie, RPG
- **Recommended Steam Tags:** Action Roguelike, Bullet Heaven, Arena Shooter, Roguelite, Gothic, Dark Fantasy, 2D, Arcade, Controller, Singleplayer, Survival, Replay Value
- **Player Mode:** Single-player
- **Controller Support:** Full Controller Support (Keyboard/Mouse + Xbox/PlayStation/Steam Deck tested bindings)
- **Steam Features:** Steam Achievements (15), Steam Cloud, Full Controller Support, Steam Deck Playable/Verified ready

---

## 2. Short Description (274 / 300 characters max)
> Stand alone against an endless gothic horde in **Evil Survivor**! Choose from 3 distinct heroes, wield 10 weapons with 9 devastating evolutions, conquer 10 atmospheric stages, and invest your spoils into permanent upgrades—with full controller & 4K UHD support.

---

## 3. About This Game (Steam BBCode Ready — Copy & Paste Directly)

```bbcode
[h2]Survive the Endless Gothic Horde[/h2]
Darkness has swallowed the realm, and only you stand between the cursed night and oblivion. [b]Evil Survivor[/b] is a fast-paced gothic horde-survival action roguelike where crisp positioning, explosive weapon builds, and relentless swarms collide.

[h2]Key Features[/h2]
[list]
[*][b]3 Distinct Playable Heroes:[/b] Enter the fray as the balanced [b]Knight[/b] (Sweeping Sword), the high-burst [b]Mage[/b] (Homing Arcane Wand), or the agile [b]Ranger[/b] (Piercing Boomerang).
[*][b]10 Weapons & 9 Ultimate Evolutions:[/b] Combine leveled weapons with matching gothic Relics ([i]Bloodroot Elixir, Arcane Codex, Ironplate Ward, Runic Brazier, Quicksilver Vambrace, Echo Sigil, Crimson Heartstone[/i]) to forge devastating evolved armaments like the [b]Astral Scepter[/b], [b]Seraphim Greatsword[/b], [b]Solaris Halo[/b], [b]Dagger Tempest[/b], and [b]Tempest Crown[/b].
[*][b]10 Escalating Gothic Stages:[/b] Fight through [i]Cursed Clearing, Moonlit Woods, Ashen Ruins, Blood Marsh, Bone Catacombs, Obsidian Keep, Blighted Wastes, Abyssal Sanctum, Crimson Citadel[/i], and the [i]Throne of Night[/i], each with unique music and scaling hordes.
[*][b]Boss Encounters & Treasure Chests:[/b] Defeat colossal Stage Bosses to claim golden Treasure Chests, Magnet surges, and Time Freezes.
[*][b]Permanent Power-Up Shop:[/b] Spend collected Gold Coins between runs on permanent Might, Swiftness, Vitality, Haste, Echo Volley, Magnet, and Recovery ranks.
[*][b]15 Steam Achievements & Cloud Saves:[/b] Track lifetime slaying stats, unlock all 15 achievements, and sync your progress seamlessly across PC and Steam Deck.
[*][b]Built for Modern Displays & Controllers:[/b] Native 4K UHD (3840×2160) & 21:9 ultrawide scaling, adjustable UI scale, screen-shake accessibility toggle, and full Keyboard + Gamepad / Steam Deck support.
[/list]

[h2]How Will You Survive?[/h2]
Every run is a race to outscale the night. Carve through hundreds of skeletons, bats, golems, werewolves, shooters, and chargers—evolve your arsenal, claim the Throne of Night, and conquer the horde!
```

---

## 4. Steamworks Achievements Import Table (15 Achievements)

Configure these exact **API Name** strings in **Steamworks → Stats & Achievements → Achievements**:

| # | API Name | Display Name | Description |
|---|----------|--------------|-------------|
| 1 | `ACH_FIRST_BLOOD` | First Blood | Defeat your first enemy in Evil Survivor. |
| 2 | `ACH_SLAY_100` | Horde Breaker | Defeat 100 total enemies across your runs. |
| 3 | `ACH_SLAY_1000` | Reaper of Shadows | Defeat 1,000 total enemies across your runs. |
| 4 | `ACH_SLAY_5000` | Scourge of the Night | Defeat 5,000 total enemies across your runs. |
| 5 | `ACH_BOSS_SLAYER` | Bane of Champions | Defeat a Stage Boss and claim its spoils. |
| 6 | `ACH_STAGE_1` | Clearing Survivor | Complete Stage 1: Cursed Clearing. |
| 7 | `ACH_STAGE_5` | Catacomb Conqueror | Complete Stage 5: Bone Catacombs. |
| 8 | `ACH_STAGE_10` | Lord of the Throne | Complete Stage 10: Throne of Night. |
| 9 | `ACH_EVOLVE_1` | Ascended Arsenal | Evolve any weapon into its ultimate form. |
| 10 | `ACH_FULL_ARSENAL` | Armory Master | Wield 4 or more weapons at once in a single run. |
| 11 | `ACH_LEVEL_20` | Paragon Rising | Reach Hero Level 20 in a single run. |
| 12 | `ACH_SURVIVOR_10M` | Halfway Through Hell | Survive for 10 minutes in a single stage. |
| 13 | `ACH_HOARDER_1000` | Gilded Hoard | Earn 1,000 lifetime Gold Coins. |
| 14 | `ACH_MAX_UPGRADE` | Permanent Power | Max out any upgrade in the Power-Up Shop. |
| 15 | `ACH_ALL_HEROES` | Triad of Survivors | Enter battle with all 3 playable Heroes. |

---

## 5. Steam Auto-Cloud Save Configuration

Configure in **Steamworks → Application → Steam Cloud → Auto-Cloud Configuration**:

- **Root:** `WinAppDataRoaming` (Windows) / `MacAppSupport` (macOS) / `LinuxXdgDataHome` (Linux / Steam Deck)
- **Subdirectory:** `Godot/app_userdata/Evil Survivor`
- **Pattern:** `*.json`
- **Recursive:** No
- **Files Synced Automatically:**
  - `evil_survivor_save.json` (Progression, Coins, Upgrades, Unlocks, Lifetime Stats, Achievements)
  - `evil_survivor_settings.json` (Display, Audio & Accessibility preferences — *optional: if you only want gameplay progress synced across PC + Steam Deck, set Pattern to `evil_survivor_save.json` so Deck and 4K Desktop keep independent display resolutions!*)

> **Pro Tip:** Use Pattern `evil_survivor_save.json` (instead of `*.json`) so a player's 4K Desktop monitor settings don't overwrite their 1280×800 Steam Deck display settings!

---

## 6. System Requirements

### Windows
- **Minimum:** Windows 10 (64-bit), Dual-Core 2.0 GHz CPU, 2 GB RAM, OpenGL 3.3 compatible GPU, 150 MB available space.
- **Recommended:** Windows 10/11 (64-bit), Quad-Core 2.4 GHz+ CPU, 4 GB RAM, Dedicated GPU (1080p–4K), 150 MB available space.

### macOS
- **Minimum:** macOS 11.0 (Intel x86_64) or macOS 13.0 (Apple Silicon arm64), 2 GB RAM, Metal / OpenGL capable GPU, 150 MB available space.

### SteamOS + Linux (Steam Deck Ready)
- **Minimum:** 64-bit Ubuntu 20.04+ / SteamOS 3.0+, Dual-Core 2.0 GHz CPU, 2 GB RAM, OpenGL 3.3 compatible GPU, 150 MB available space.

---

## 7. Prepared Storefront Graphical Assets (`steam/store_assets/`)

| Asset File | Exact Size | Steamworks Slot |
|------------|------------|-----------------|
| `header_capsule_920x430.png` | `920 × 430` | Store Header Capsule |
| `main_capsule_1232x706.png` | `1232 × 706` | Store Main Capsule |
| `small_capsule_462x174.png` | `462 × 174` | Store Small Capsule |
| `library_capsule_600x900.png` | `600 × 900` | Library Vertical Capsule |
| `library_header_920x430.png` | `920 × 430` | Library Header |
| `library_hero_3840x1240.png` | `3840 × 1240` | Library Hero *(strictly no text)* |
| `community_icon_184x184.jpg` | `184 × 184` | Community / App Icon |
| `client_icon.ico` | Multi-res `.ico` | Steam Client / Windows Shortcut Icon |
| `game_icon_512x512.png` | `512 × 512` | High-Res Master Icon |
