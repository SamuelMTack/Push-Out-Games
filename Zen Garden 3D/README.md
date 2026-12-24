# Karesansui: 3D Zen Garden

An advanced 3D physics-simulated Japanese Zen sand garden (*karesansui*) built in **Godot 4.8** (`GL Compatibility`, 4K scalable with MSAA 3D + soft grazing sunlight shadows).

---

## Granular 3D Sand Physics
- **192 × 192 Real-Time Heightfield (`36,864` sand columns):** 16-bit packed GPU vertex displacement with per-pixel Sobel normal mapping, Shirakawa quartz crystal micro-glints, and trough ambient occlusion.
- **Angle-of-Repose Avalanche Physics:** Excess sand slopes above `34°` physically cascade downhill into realistic ridges, natural craters, and conical poured dunes.
- **Stone Footprint Displacement & Collision:** Dropping any 3D stone or accent onto the sand carves an impact crater, pushes an outward collar of displaced sand, kicks up 3D grains, and automatically deflects rake tines cleanly around obstacles.

## Interactive 3D Tools
- **`1` — Bamboo Rake:** Adjustable `3 / 5 / 7` tines & rake width. Mass-conserving displacement carves troughs and piles crests laterally. Hold **`Shift`** (or toggle **Stone Ripple Assist**) to smoothly trace concentric Kyoto water rings around any placed stone.
- **`2` — Wooden Shovel:** Press **`F`** (or click Dig / Pour) to toggle between excavating craters (physically filling the 3D sand mound inside your shovel scoop) and pouring dunes with a falling 3D grain stream.
- **`3` — Cedar Smoothing Stick:** Sweeps a wide flat *nara-shi* wooden bar across ridges to plane sand silky-smooth (plus one-click *Plane Entire Bed Smooth*).
- **`4` — Stones & Visual Accents:** Drop **4 procedural Zen Stones** (*Standing Monolith*, *Reclining Boulder*, *Balance Cairn*, *Mossy Stone Island*) and **6 living Visual Accents** (*Flickering Stone Lantern*, *Swaying Red Maple Bonsai*, *Rocking Bamboo Water Fountain*, *Velvet Moss Hillock*, *Vermilion Arch Footbridge*, *Lotus Water Basin*). Rotate with **`Q`/`E`**, scale with **`[` / `]`**.
- **`5` — Hand / Move:** Click placed objects to trigger chimes/animations, drag to relocate with drop physics, or press **`Del`** to remove.

## Atmosphere, Audio & Controls
- **4 Time-of-Day Atmospheres:** Golden Hour, Morning Mist, Tranquil Dusk, and Moonlit Night (lanterns & shoji screens glow warmly; maple petals turn into drifting golden fireflies).
- **3 Sand Palettes:** Shirakawa Ivory, Kyoto Warm Gold, and Volcanic Basalt.
- **Tactile Spatial Audio:** Continuous velocity-reactive sand scraping foley, stone drop thuds, hollow bamboo *shishi-odoshi* chimes, and 2 seamless looping Zen tracks (*Koto & Cedar Breeze*, *Singing Bowls & Temple Rain*).
- **Controls:** **Right-Drag** Orbit · **Middle-Drag / WASD** Pan · **Mouse Wheel** Zoom · **`Ctrl+Z`** Undo · **`H`** Zen Photo Mode · **`F11`** Fullscreen · **Save / Load** full sculpted sand + layout.
