# Evil Survivor — Steam Shipping & Publishing Runbook

Follow these exact steps to export **Evil Survivor v1.0.0** from Godot 4.8 and publish cleanly to Steam via Steamworks & SteamPipe.

---

## Step 1: Set Your Official Steamworks App ID
Once Valve assigns your Steam App ID (and Depot IDs):
1. Open [`steam_manager.gd`](../steam_manager.gd) and replace `const STEAM_APP_ID: int = 480` with your assigned App ID.
2. Update your App ID and Depot IDs in:
   - [`steam/app_build.vdf`](app_build.vdf)
   - [`steam/depot_build_windows.vdf`](depot_build_windows.vdf)
   - [`steam/depot_build_macos.vdf`](depot_build_macos.vdf)
   - [`steam/depot_build_linux.vdf`](depot_build_linux.vdf)
3. *(Optional for live Steam Overlay Achievement popups & Rich Presence)* Install the **GodotSteam** GDExtension for Godot 4.x into `addons/godotsteam/`. `SteamManager` auto-detects `Engine.has_singleton("Steam")` with zero code changes needed—and runs cleanly without it if you ship a DRM-free / standard Godot build!

---

## Step 2: Export Release Builds in Godot 4.8
1. Open `Evil Survivor/project.godot` in **Godot 4.8** (let Godot import `Assets/branding/evil_survivor_icon.png` and `Assets/Backgrounds/Title Background.jpg`).
2. Open **Project → Export…** — all 3 Steam presets are preconfigured with release metadata, icons, no console wrapper, and unused-asset exclusions:
   - **Windows Desktop** → click **Export Project…** → **UNCHECK "Export With Debug"** → saves to `builds/windows/Evil Survivor.exe` (+ `Evil Survivor.pck`).
   - **macOS** → click **Export Project…** → **UNCHECK "Export With Debug"** → saves to `builds/macos/Evil Survivor.zip`.
     - Unzip `Evil Survivor.zip` inside `builds/macos/` so `builds/macos/Evil Survivor.app` exists for SteamPipe.
     - *(Recommended for macOS Gatekeeper)* Sign & notarize with your Apple Developer ID in Export Preset options (`codesign/identity`, `codesign/apple_team_id`, `notarization/notarization`).
   - **Linux** *(SteamOS / Steam Deck)* → click **Export Project…** → **UNCHECK "Export With Debug"** → saves to `builds/linux/EvilSurvivor.x86_64` (+ `EvilSurvivor.pck`).
3. Copy `THIRD_PARTY_LICENSES.txt` into each build folder (`builds/windows/`, `builds/linux/`) alongside the executable for easy player access (it is also bundled inside the `.pck` and visible in-game under **Credits**).
4. **Verify Release Mode:** Launch the exported binary and press **`F1`** in-game — confirm the debug cheat menu does **NOT** open (`OS.is_debug_build()` disables it in release exports).

---

## Step 3: Configure Steamworks Launch Options
In **Steamworks → Edit Steamworks Settings → Installation → General Installation**, add 3 Launch Options:
1. **Windows (64-bit):** Executable = `Evil Survivor.exe`, OS = Windows, Architecture = 64-bit
2. **macOS:** Executable = `Evil Survivor.app`, OS = macOS
3. **Linux / SteamOS:** Executable = `EvilSurvivor.x86_64`, OS = Linux + SteamOS

---

## Step 4: Upload to Steam via SteamPipe (`steamcmd`)
From the `Evil Survivor/steam/` directory:
```bash
# 1. Dry-run first (set "Preview" "1" in app_build.vdf if desired)
steamcmd +login YOUR_STEAMWORKS_USER +run_app_build "$(pwd)/app_build.vdf" +quit
```
Then open **Steamworks → SteamPipe → Builds**, review the uploaded build, and set it live on the `default` (or `beta`) branch.

---

## Step 5: Complete Steam Store Page & Review Checklist
- [ ] Upload all capsules from `steam/store_assets/` (see [`STORE_PAGE.md`](STORE_PAGE.md) dimension table).
- [ ] Capture 5+ high-resolution **1920×1080** gameplay screenshots (hide debug overlays; showcase Knight/Mage/Ranger, weapon evolutions, Boss fight, Level-Up modal, and Power-Up Shop) + record a 30–60s gameplay trailer.
- [ ] Paste Short Description, BBCode About This Game, Tags, and System Requirements from [`STORE_PAGE.md`](STORE_PAGE.md).
- [ ] Import the 15 Achievements from [`STORE_PAGE.md`](STORE_PAGE.md) and upload achievement icons.
- [ ] Configure **Steam Auto-Cloud** for `Godot/app_userdata/Evil Survivor` with pattern `evil_survivor_save.json`.
- [ ] Complete Valve's Content Survey (Mild Fantasy Violence) & Pricing.
- [ ] Submit Store Page & Build for Valve Review (allow 3–5 business days before launch date).
