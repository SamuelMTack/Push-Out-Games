# Micro War Mayhem (Godot 4.8)

**Micro War Mayhem** is a stylized **Simplified Company of Heroes Micro-RTS** built for **Godot Engine 4.8** (`GL Compatibility`).
Command asymmetric WWII squads across **randomized tactical battlefields**, snap behind **Tank Traps** and smoking **Burnt-Out Tanks** for directional cover, flank around **Rocky Mountains**, garrison **Occupyable Buildings** with cutaway interiors, lock down chokepoints with **Stationary Machine Gunners**, and blast enemy fortresses apart with **AOE Grenadiers**!

## Key Features
- **Asymmetric Combined-Arms Soldiers**:
  - **`[1]` Rifleman (`$45`)**: Cheap frontline skirmisher — shoots slowly and inaccurately with a bolt-action rifle, ideal for capturing Victory Sectors, flanking ridges, soaking cover fire, and occupying buildings early.
  - **`[2]` MG Team (`$105`)**: Heavy tripod Machine Gunner who **must remain stationary to deploy (`1.05s`) and shoot**. Unleashes blistering tracer streams across a visible **`72°` firing arc** that inflict **Suppression** and **Pin** enemy troops!
  - **`[3]` Grenadier (`$95`)**: Lobs high-arc **AOE Frag Explosives** (`62px` blast radius) with visible landing warning rings. Ignores directional cover, wrecks stationary MG Teams, and inflicts **2.35× structural breach damage** on occupied buildings!
  - **`[4]` Sniper (`$125`)**: Pinpoint long-range marksman (`318px` range) who pierces light cover and picks off deployed MG Teams from afar.
  - **`[5]` Field Medic (`$80`)**: Light SMG trooper with an automatic **Heal Aura** that restores nearby friendly troops and patches damaged occupied buildings.
- **Randomized Maps & Tactile Company of Heroes Obstacles**:
  - Every match generates a fresh, navigable battlefield across **3 Visual Biomes** (*Normandy Bocage*, *Ashen Crossroads*, *Scorched Canyon*) with custom GL-Compatibility topographic terrain shading:
    - **Occupyable Buildings** (*Stone Farmhouse*, *Concrete Pillbox*, *Ruined Townhouse*, *Radio Outpost*): Right-click to garrison! Roofs cut away to reveal interior floors and soldiers firing out windows (`-65%` incoming bullet damage, `+22%` range, instant MG setup). Heavy explosive fire can collapse buildings!
    - **Tank Traps (Czech Hedgehogs & Sandbags)**: Directional light cover (`-42%` gunfire damage) that troops can shoot over.
    - **Burnt-Out Tank Wrecks**: Charred smoking WWII hulls providing heavy directional cover (`-54%` gunfire damage) and blocking direct bullets across the hull.
    - **Rocky Mountains**: Impassable crags that block both movement and Line-of-Sight (bullets & grenades) to create flanking lanes.
  - **Cover Snap Preview**: Hover near Tank Traps or Burnt-Out Tanks with selected troops to preview **Green / Yellow Cover Dots** right where your squad will snap!
- **Victory Sector Control & HQ Assault**:
  - Capture **3 Strategic Sectors** (*North Ridge*, *Crossroads*, *South Flank*) to boost Requisition income and drain Enemy Victory Tickets (`200 → 0`), OR push all the way in and destroy the Enemy HQ Bunker!
  - Smart AI Commander recruits combined-arms squads, caps sectors, occupies buildings, deploys MGs, and deploys Grenadiers to breach your garrisons.
- **HQ Armory Upgrades & Zero External Audio Dependencies**:
  - Earn **Command Stars** after every match (saved to `user://micro_war_mayhem_save.cfg`) to permanently upgrade *Rifleman Marksmanship*, *Quick-Tripod MG Crew*, *Heavy Frag Munitions*, *Fortified Cover Training*, *Supply Convoy Logistics*, and *Field Medkits*.
  - Procedural 16-bit `AudioStreamWAV` combat synthesizer (`SfxPlayer`) generates bolt-action cracks, rapid HMG chatter, tripod clanks, grenade blasts, building collapses, radio chirps, and victory bugles.

## Controls & Shortcuts
- **Left-Click / Left-Drag Box** — Select soldier(s) or an Allied-occupied Building (**Double-Click** selects all friendly troops of that class; **Shift+Click** adds to selection)
- **Right-Click Ground** — Tactical Move (auto-snaps to cover near Tank Traps / Burnt-Out Tanks!)
- **Right-Click Empty / Friendly Building** — **Occupy / Garrison Building**
- **Right-Click Enemy Soldier / Enemy Building / Enemy HQ** — Focus Fire / Breach Assault
- **Right-Click Ground while Occupied Building is selected** (or press **`[E]`**) — Ungarrison / Exit Building
- `1`–`5` — Recruit **Rifleman**, **MG Team**, **Grenadier**, **Sniper**, **Medic**
- `Space` / `H` — Stop & **Deploy Machine Gunner Tripod** facing cursor
- `F` — Toggle **Attack-Move** mode
- `A` — Select All friendly field troops
- `R` — Reroll & deploy a **New Randomized Map**
- `P` / `Esc` — Tactical Pause

## Running
Open `Micro War Mayhem/project.godot` in **Godot 4.8** and press **F5** (Play).
