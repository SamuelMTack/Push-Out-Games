# Geode Smasher (Godot 4.8)

**Geode Smasher** is a tactile crystal-cracking and gem discovery game built for **Godot Engine 4.8** (`GL Compatibility`, scaling crisply from 720p up to **4K UHD 3840×2160** and 21:9 ultrawide).

Strike rough volcanic geodes right where you want to chip away rocky crust plates, carve glowing branching fissures from your exact click coordinates, hit hidden **Resonance Veins**, and shatter geodes open to reveal **18 shiny minerals** across **12 faceted gem shapes** driven by both **where you click** and **randomness**.

## Key Features
- **Click-Location-Driven Fracturing & Gem Discovery:**
  - **Destructible Crust Plates & Branching Fissures:** Clicking anywhere on the geode blasts rocky plates off that exact spot, launches tumbling debris shards, opens dark crystal cavities with peeking mini-facets, and spiderwebs glowing cracks outward from your strike point.
  - **7 Strike Zones Shape What You Find:**
    - **Core Bullseye (Center):** Favors *Brilliant Round*, *Royal Heart*, *Celestial Star*, and *Antique Cushion* cuts + core gems (*Ruby*, *Star Diamond*, *Rose Quartz*).
    - **Crown Arch (Top):** Favors *Hex Crystal Spire*, *Imperial Teardrop*, *Druzy Cluster*, and *Celestial Star* + *Amethyst*, *Sapphire*, *Tanzanite*.
    - **West & East Flanks (Sides):** Favors *Marquise Navette*, *Kite Spear*, *Lunar Crescent*, and *Druzy Cluster* + *Aquamarine*, *Watermelon Tourmaline*, *Fire Opal*.
    - **Lower Base (Bottom):** Favors *Emerald Step-Cut*, *Trillion Cut*, and *Antique Cushion* + *Emerald*, *Citrine*, *Pyrite*.
    - **Outer Crust Seam (Rim):** Favors *Lunar Crescent*, *Trillion Cut*, and *Kite Spear* + *Moonstone*, *Quartz*, *Pyrite*.
    - **Hidden Resonance Veins (Glowing Faults):** Clicking glowing subsurface veins triggers a **VEIN CRIT**, boosting damage, Combo, Rarity, Luster, and *Celestial Star / Royal Heart* odds!
  - **Multi-Pocket Satellite Gems:** Cracking multiple regions of the same geode (enhanced by *Multi-Pocket Cleave*) pops **1–3 bonus satellite gems** out of the exact zones you chipped, each rolling its own shape and mineral!
- **18 Shiny Minerals & 12 Faceted Shapes (4K Procedural Facet Lighting):**
  - Every gem is rendered in crisp 4K vector geometry with individual pavilion & crown facets, dynamic mouse-tilt directional reflections, rainbow fire dispersion, bi-color gradients (*Watermelon Tourmaline*), color-shifting iridescence (*Chameleon Alexandrite*, *Solar Fire Opal*), cosmic plasma (*Void Nova*), and animated rainbow starlight (*Astral Prismite* & *Prismatic* luster).
  - Move your cursor across newly revealed gems—or inside the **Gem Vault Facet Inspector**—to tilt the light across every facet!
- **6 Geological Geode Tiers + Auto-Mix:**
  - Unlock and smash *River Cobble Geode*, *Sandstone Agate Nodule*, *Obsidian Magma Geode*, *Cobalt Crystal Geode*, *Dragonstone Relic Geode*, and *Celestial Meteor Geode*, or enable **AUTO-MIX** to cycle randomly across unlocked tiers.
- **6 Visual Hammer Tiers & 6 Lapidary Upgrades (`[1]`–`[6]`):**
  - Evolve your live swinging hammer from *Iron Rock Hammer* → *Tempered Lapidary Pick* → *Gilded Brass Mallet* → *Amethyst Resonance Sledge* → *Cobalt Plasma Cleaver* → *Astral Prismatic Maul*.
  - Upgrade **Strike Force**, **Vein Resonance**, **Lucky Fracture**, **Multi-Pocket Cleave**, **Master Appraisal**, and **Seismic Surge (`[Space]`)** with `×1 / ×5` bulk purchasing (`[B]`).
- **Gem Vault, Discovery Codex & Procedural Audio:**
  - Pin favorite gems, inspect every facet under interactive lighting, track all 18 minerals and 12 shape cuts (`[G]`), and enjoy a zero-dependency procedural 16-bit WAV audio synthesizer (`SfxPlayer`) with zone-pitched strikes, vein chimes, and rarity-tiered crystal harp reveals.
  - Auto-saves progress to `user://geode_smasher_save.json`.

## Controls & Shortcuts
- **Left-Click on Geode** — Strike that exact spot (chip plates, carve fissures, hit Resonance Veins)
- **Move Cursor after Shatter** — Tilt light across the revealed gem's facets
- **Left-Click / `Space` after Shatter** — Sweep gems into Vault & load next geode
- **`Space` (while intact)** — Unleash **Harmonic Seismic Slam** when charged to 100%
- **`1`–`6`** — Purchase Lapidary Upgrades 1 through 6
- **`B`** — Toggle Bulk Buy (`×1` / `×5`)
- **`G`** — Open / Close **Gem Vault & Discovery Codex**
- **`Esc`** — Open / Close **Settings & 4K Display** modal
- **`F11` / `Alt+Enter`** — Toggle Fullscreen / Windowed mode

## Running
Open `Geode Smasher/project.godot` in **Godot 4.8** and press **F5** (Play).
