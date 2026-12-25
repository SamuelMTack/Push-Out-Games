# Zen Garden 3D — SteamPipe Shipping Runbook (Windows & macOS)

## 1. Set Your Steamworks App ID & Depot IDs
Replace placeholder IDs (`480`, `481`, `482`) in:
- `steam/app_build.vdf`
- `steam/depot_build_windows.vdf`
- `steam/depot_build_macos.vdf`

## 2. Exported Build Layout (Ready for SteamPipe)
- **Windows (x86_64):** `builds/windows/Zen Garden 3D.exe` + `builds/windows/Zen Garden 3D.pck`
- **macOS (Universal Apple Silicon + Intel):** `builds/macos/Zen Garden 3D.app` (also archived as `builds/macos/Zen Garden 3D.zip`)

## 3. Steamworks Launch Options
In **Steamworks → Installation → General Installation**, add 2 Launch Options:
1. **Windows (64-bit):** Executable = `Zen Garden 3D.exe`, OS = Windows, Architecture = 64-bit
2. **macOS:** Executable = `Zen Garden 3D.app`, OS = macOS

## 4. Upload via SteamPipe (`steamcmd`)
```bash
cd "Zen Garden 3D/steam"
steamcmd +login YOUR_STEAMWORKS_USER +run_app_build "$(pwd)/app_build.vdf" +quit
```
Set `"Preview" "1"` in `app_build.vdf` for a dry-run before uploading live.
