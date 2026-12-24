# Evil Survivor (v1.0.0 — Steam Release Edition)

A gothic horde-survival action roguelike built in **Godot 4.8** (`GL Compatibility`) by **Push-Out Games**, prepared for **Steam** shipping on **Windows**, **macOS**, and **Linux / Steam Deck**.

## Features
- **3 Playable Heroes:** Knight (Sword), Mage (Wand), and Ranger (Boomerang).
- **10 Weapons & 9 Evolved Forms:** Combine leveled weapons with gothic Relics (*Bloodroot Elixir, Arcane Codex, Ironplate Ward, Runic Brazier, Quicksilver Vambrace, Echo Sigil, Crimson Heartstone, Gilded Talisman*) to forge *Astral Scepter, Seraphim Greatsword, Cataclysm Core, Phantom Gale, Solaris Halo, Dagger Tempest, Reaper's Halberd, Wraith Bane,* and *Tempest Crown*.
- **10 Stages & Scaling Bosses:** From *Cursed Clearing* to *Throne of Night*, with Treasure Chests, Magnet surges, Time Freezes, and a persistent Power-Up Shop.
- **Steam Ready:**
  - **15 Achievements** tracked in Cloud-ready versioned JSON (`user://evil_survivor_save.json`, auto-migrates legacy `savegame.dat`) with live unlock toast banners and an in-game Achievements viewer.
  - **`SteamManager`** autoload with safe **GodotSteam** detection (SDK init, callbacks, Steam Overlay auto-pause, Rich Presence, and Steam Achievement sync) that also runs cleanly without native Steam DLLs.
  - **Full Controller & Steam Deck Support:** WASD + Arrows + Gamepad Left Stick / D-Pad movement, Start to Pause, A/Enter to confirm upgrades, B/Esc to navigate back across every menu.
  - **4K UHD Ready:** Scales crisply from 720p / Steam Deck (1280×800) up to 4K UHD (3840×2160) & 21:9 Ultrawide with UI Scale and Reduced Screen Shake accessibility options.
  - **Release Safety & Compliance:** Debug (`F1`) menu strictly gated behind `OS.is_debug_build()`, in-game **Credits & Licenses** modal, and [`THIRD_PARTY_LICENSES.txt`](THIRD_PARTY_LICENSES.txt) honoring CC-BY (Avgvst), CC0, and Godot MIT licenses.

## Shipping & Publishing Package
- **Export Presets:** [`export_presets.cfg`](export_presets.cfg) configured for **Windows Desktop (`x86_64`)**, **macOS (`universal`)**, and **Linux / Steam Deck (`x86_64`)** with icons, metadata, and unused-asset exclusions.
- **Steam Store Artwork:** Exact-dimension capsules & icons in `steam/store_assets/`.
- **SteamPipe Scripts & Store Copy:** See [`steam/SHIPPING_GUIDE.md`](steam/SHIPPING_GUIDE.md) and [`steam/STORE_PAGE.md`](steam/STORE_PAGE.md).
