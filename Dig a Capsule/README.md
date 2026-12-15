# Dig a Capsule (Godot 4.8)

**Dig a Capsule** is a tactile **2D flat-view physics digging adventure** built for **Godot Engine 4.8** (`GL Compatibility`).  
Wield a physics-driven shovel to carve down through **6 layered geological strata**, trigger falling sand cascades and tumbling boulders, scoop up **6 escalating levels of bouncing coins** for points, evolve your shovel across **8 visual tiers & 6 upgrades**, and unearth **10 buried Treasure Capsules** holding illustrated **Gallery Images**.

## Key Features
- **2D Cross-Section Physics Excavation**:
  - **Spring-Damper Physics Shovel**: Hold **Left-Click & drag** (or use **WASD / Arrow Keys**, or enable **Auto-Dig on Hover** in Settings) to drive the shovel blade into the earth with real momentum, angular swing, wall collisions, recoil, and directional soil flinging.
  - **Destructible Layered Earth (`0m` → `180m`)**: Chunked real-time destructible terrain across **6 Geological Strata** — *Sunlit Topsoil*, *Ochre Clay & Sandstone*, *Slate Shale & Limestone*, *Basalt & Copper Cavern*, *Amethyst Crystal Geode*, and *Molten Magma Vault* — with recessed cavern lighting and a custom GL-Compatibility backdrop shader.
  - **Real Underground Physics**:
    - **Excavated Dirt Clods & Rock Shards** launch out of each scoop, bounce off dug cave walls, and tumble down your hole.
    - **Falling Loose Sand Pockets** cascade and slide downward via cellular gravity when undermined.
    - **Tumbling Boulders** fall and roll when you dig dirt out beneath them; shove them aside with your shovel or shatter them for bonus coin showers!
    - **Shockwave Slam (`[Space]`)** builds charge as you dig and unleashes a massive seismic blast crater + long-range Capsule Sonar ping.
- **6 Escalating Coin Levels & Combo Streaks**:
  1. **Lv.1 Copper Penny** (`5 pts`, `0m+`)
  2. **Lv.2 Silver Shilling** (`20 pts`, `12m+`)
  3. **Lv.3 Gold Sovereign** (`75 pts`, `32m+`)
  4. **Lv.4 Emerald Florin** (`260 pts`, `58m+`)
  5. **Lv.5 Sapphire Crown** (`900 pts`, `90m+`)
  6. **Lv.6 Mythril Sun** (`3,200 pts`, `126m+`)
  - Embedded coins glint inside soil seams and rich **Coin Veins**; freeing them pops spinning 2D physics coins that bounce down tunnels and curve into your shovel's magnet reach with combo multipliers!
- **8 Visual Shovel Tiers & 6 Continuous Shovel Upgrades**:
  - Evolve your shovel visually and mechanically from **Garden Spade** → **Forged Iron Spade** → **Steel Trencher** → **Brass Miner's Scoop** → **Titanium Auger Spade** → **Emerald Excavator** → **Obsidian Plasma Blade** → **Solar Mythril Shovel** to slice effortlessly through tougher deep-earth strata.
  - Upgrade **Dig Power `[1]`**, **Scoop Width `[2]`**, **Swing Torque `[3]`**, **Coin Appraisal `[4]`**, **Magnet Reach `[5]`**, and **Capsule Radar `[6]`** with `x1 / x5 / MAX` bulk buying (`[B]`).
- **10 Buried Gallery Capsules + Crack-Open Reveal + Lightbox Viewer**:
  - Track capsule burial depths along the interactive left **Depth Gauge** and ping nearby capsules with **Sonar (`[R]`)**.
  - Carve soil away around a buried capsule to pop it loose with full bounce/roll physics, then click or scoop it to crack it open in a celebratory confetti reveal modal!
  - Browse all 10 unearthed prints anytime in the **Capsule Gallery (`[G]`)** with `All / Found / Buried` filters, `Fit / Fill [F]` toggle, and a **Full-Screen Lightbox** (`1.0x / 1.5x / 2.0x` zoom, scroll zoom, drag-to-pan, `←`/`→` browse).
  - Click **NEW SHAFT** anytime to dig a fresh randomized earth shaft while keeping all Shovel Upgrades and unlocked Gallery Images (re-excavating capsules grants huge Duplicate Relic Jackpots!).
- **Zero External Audio Dependencies & Auto-Saves**:
  - Procedural 16-bit `AudioStreamWAV` synthesizer (`SfxPlayer`) generates soil scoops, rock chips, metallic clinks, falling sand, boulder thuds, 6-tier coin chimes, shockwaves, and capsule unlock fanfares.
  - All progress saves automatically to `user://dig_a_capsule_save_<pack_id>.cfg`.

## Controls & Shortcuts
- **Left-Click & Drag** (or **WASD / Arrows**) — Steer and dig down with the physics shovel
- **Mouse Wheel** / **Click Left Depth Gauge** — Scroll up & down your excavation shaft
- **Click or Scoop Freed Capsule** — Crack open the capsule and reveal its Gallery Image
- `1`–`6` — Buy Shovel Upgrades 1 through 6
- `B` — Cycle bulk Buy Mode (`x1` / `x5` / `MAX`)
- `Space` — Trigger **Shockwave Slam** (when charged)
- `R` — Trigger **Capsule Seismic Sonar** ping
- `Home` — Jump camera back to Surface (`0m`)
- `G` — Open / close the **10-Capsule Gallery**
- `←` / `→` / `F` / `Esc` — Browse, Fit/Fill, and close inside the Lightbox

---

## Default 10 Buried Capsules

| # | Capsule Artwork | Stratum | Burial Depth | Rarity |
| :-: | :--- | :--- | :-: | :-: |
| 1 | Sunlit Clover Burrow | Stratum 01 • Sunlit Topsoil | ~11m | COMMON |
| 2 | Terracotta Fossil Arch | Stratum 02 • Ochre Clay | ~24m | COMMON |
| 3 | Clockwork Relic Vault | Stratum 02 • Deep Sandstone | ~39m | UNCOMMON |
| 4 | Lantern Mushroom Grotto | Stratum 03 • Slate Shale | ~54m | UNCOMMON |
| 5 | Sunken Pirate Galleon | Stratum 03 • Limestone Cavern | ~70m | RARE |
| 6 | Copper Forge Sanctum | Stratum 04 • Basalt Cavern | ~87m | RARE |
| 7 | Emerald Dragon Geode | Stratum 05 • Crystal Geode | ~105m | EPIC |
| 8 | Amethyst Starlight Cathedral | Stratum 05 • Deep Amethyst | ~124m | EPIC |
| 9 | Obsidian Magma Falls | Stratum 06 • Molten Core | ~144m | LEGENDARY |
| 10 | Heart of the Earth Crown | Stratum 06 • Golden Vault | ~164m | MYTHIC |

---

## How to Swap In Your Own 10 Gallery Images

### Option 1 — Quick Drag & Drop in the Godot Inspector
1. Double-click **`config/capsule_pack.tres`** in the Godot FileSystem dock.
2. Under **`Game Branding`**, customize `game_title`, `game_subtitle`, and `pack_id` (changing `pack_id` keeps save files separate per game).
3. Expand **`Quick Image Swap → quick_gallery_images`** and drag textures into slots `0`..`9` — any non-null slot automatically overrides that capsule's image!
4. *(Optional)* Expand **`Capsule Collection → gallery_items`** to edit titles, captions, stratum labels, burial depths, discovery bounties, and accent colors.
5. Save `capsule_pack.tres` (`Cmd+S` / `Ctrl+S`).

### Option 2 — Replace PNG Files on Disk
Replace **`assets/gallery/capsule_01.png`** through **`capsule_10.png`** keeping the exact filenames. Default illustrations are `1200×800` (3:2), though any aspect ratio fits cleanly inside the Reveal Modal, Gallery, and Lightbox.

## Running
Open `Dig a Capsule/project.godot` in **Godot 4.8** and press **F5** (Play).
