# IRON BREACH — Local Playtest & Steam Release Guide

## 1. Fastest Ways to Playtest Locally Right Now

### Option A — Instant Download from GitHub Actions (No Godot Install Needed!)
Every push to `main` builds ready-to-run standalone executables:
1. Open the **Actions** tab on https://github.com/danbrown1337/iron-breach/actions.
2. Click the latest green **IRON BREACH — Godot 4.8 CI & Steam Release Builds** run.
3. Download **`IronBreach-Windows-x64`** (unzip & double-click `IronBreach.exe`) or **`IronBreach-Linux-SteamDeck-x64`** (unzip & run `./IronBreach.x86_64`).

### Option B — Open in Godot 4.8 Editor (Best for Tuning Feel)
1. Install **Godot 4.8** from https://godotengine.org.
2. Clone the repo:
   ```bash
   git clone https://github.com/danbrown1337/iron-breach.git
   ```
3. Open `project.godot` in Godot 4.8 and press **F5**.
4. **Local 2-Player Co-op Test**: In Godot go to `Debug -> Customize Run Instances -> 2 Instances`, press **F5**, click **HOST 2-4P CO-OP LOBBY** in Window 1, join `127.0.0.1` in Window 2, and hit **LAUNCH SQUAD DEPLOYMENT**.

### What to Feel-Check During Your First Playtest
- **Movement feel**: Try strafe-jumping (`W + A/D + Space`), directional **Dash (`Shift`)**, and **M-12 Rocket-Jumping (`[4]` aimed at feet + jump)**. Tune `BASE_SPEED`, `AIR_ACCEL`, and `DASH_SPEED` in `scripts/player/PlayerController.gd`.
- **Gun punch**: Cycle all 6 guns (`1`–`6`) and test **Right-Click Alt-Fires** (especially Shotgun Meatshot, Flak Shell, Rocket Airburst, and Ball Lightning).
- **Pacing & readability**: Hit `ESC` mid-run to tweak FOV, Sensitivity, Retro Dither shader, and Music/SFX mix.

---

## 2. Shipping to Steam (Steamworks + SteamPipe)

1. **Swap AppID & Depot IDs**:
   - Replace `480` in `steam_appid.txt`, `scripts/autoload/SteamNet.gd`, and `steam/app_build.vdf` with your assigned Steamworks Partner AppID.
   - Replace `481` (Windows) and `482` (Linux / Steam Deck) in `steam/app_build.vdf`, `steam/depot_windows.vdf`, and `steam/depot_linux.vdf`.
2. **Enable Steam Auto-Cloud Saves** in Steamworks Partner -> *Steam Cloud*:
   - Windows root: `WinAppDataRoaming`, path: `Godot/app_userdata/IRON BREACH`, pattern: `iron_breach_save.json`.
   - Linux / SteamOS root: `LinuxXdgDataHome`, path: `godot/app_userdata/IRON BREACH`, pattern: `iron_breach_save.json`.
3. **Register Steam Achievements** in Steamworks Partner -> *Stats & Achievements*:
   - Add the 12 API names defined in `SaveManager.ACHIEVEMENTS` (`ACH_FIRST_BLOOD` through `ACH_CENTURION`).
4. **Upload Builds via SteamPipe**:
   ```bash
   STEAM_USER=your_steam_build_account ./steam/upload_to_steam.sh
   ```
5. **Cut Tagged Releases**:
   ```bash
   git tag v0.1.0-demo && git push origin v0.1.0-demo
   ```
   GitHub Actions will automatically build and attach `IronBreach-Windows-x64.zip` and `IronBreach-Linux-SteamDeck-x64.zip` to a GitHub Release.
