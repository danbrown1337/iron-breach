# IRON BREACH (Godot 4.8 — Steam Production Foundation)

A **Neo-Retro Solo & 2–4 Player Steam P2P Co-op Roguelite Arena FPS** built in **Godot 4.8**.

## Instant Quick Start (Zero External Assets Required)
1. Open [project.godot](project.godot) in **Godot 4.8+** and press **F5**.
2. Click **DEPLOY SOLO RUN** to jump immediately into Sector 1.
3. **Test 2–4 Player Co-op Locally Today (No Steam SDK needed yet)**:
   - Run two instances (`Debug -> Customize Run Instances -> 2`).
   - Instance 1: click **HOST 2-4P CO-OP LOBBY** (automatically uses ENet UDP on port `27015`).
   - Instance 2: enter `127.0.0.1` and click **JOIN CO-OP**.
   - Instance 1: click **LAUNCH SQUAD DEPLOYMENT**.

## Enabling Native Steam P2P Lobbies (`GodotSteam`)
`scripts/autoload/SteamNet.gd` automatically detects `GodotSteam` at runtime—zero code edits required:
1. Install the **GodotSteam GDExtension** plugin into `addons/godotsteam/` from the Godot Asset Library (or use the GodotSteam prebuilt editor).
2. Keep `steam_appid.txt` (`480` = Spacewar dev AppID) next to the binary during dev, and swap `STEAM_APP_ID` in `SteamNet.gd` + `steam_appid.txt` once Steamworks assigns your production AppID.
3. Run with the Steam client open—`SteamNet` automatically switches from ENet LAN to **Steam P2P Lobbies + Steam Friend Invites + Steam Achievements + Rich Presence**.

## Architecture & Highlights
- `scripts/autoload/SaveManager.gd` — Persistent Steam Auto-Cloud-ready save system (`user://iron_breach_save.json`), 6 permanent **Vanguard Armory** upgrades, Daily records, and **12 Steam Achievements**
- `scripts/autoload/SteamNet.gd` — Dual-transport Steam P2P + ENet LAN multiplayer lobby manager
- `scripts/autoload/RelicDB.gd` — **25 build-breaking relics** across **4 Synergy Sets** (`BALLISTIC`, `VOLT`, `THERMAL`, `VANGUARD`) with automatic 3-piece Set Bonuses (`LEAD STORM`, `STORM SURGE`, `MELTDOWN`, `APEX PROTOCOL`)
- `scripts/autoload/RunState.gd` — Authoritative run state, deterministic **Daily Seeded Breach** mode, combo callouts & Scrap Core payouts
- `scripts/autoload/AudioSynth.gd` — Procedural PCM retro weapon SFX bank + **looping D-Phrygian industrial combat music** with independent SFX/Music volume controls
- `scripts/player/PlayerController.gd` — Quake air-strafe/bunny-hop physics, **Phantom Double-Jump**, **Tesla Dash Surge**, Rocket-Jumping, **Camera Screen Shake**, **Steam Deck Gyro Fine-Aim**, & **Co-op Downed/Revive Beacons**
- `scripts/player/WeaponRig.gd` — **6 modular 3D weapons** with Right-Click Alt-Fires:
  - `[1]` **SG-88 Super Shotgun** (Alt: Double-Barrel Meatshot)
  - `[2]` **MK-IV Plasma Carbine** (Alt: 5-Bolt Plasma Nova Fan)
  - `[3]` **Q-9 Railgun** (Alt: 1.5x Overcharged Super Beam)
  - `[4]` **M-12 Rocket Launcher** (Alt: Mid-Air Airburst + Cluster Warheads + Quake Rocket-Jumping)
  - `[5]` **FK-7 Flak Cannon** (Primary: 7 bouncing shrapnel shards; Alt: Gravity-arcing bursting Flak Shell)
  - `[6]` **VOLT-X Lightning Gun** (Primary: Quake III tracking Shaft beam; Alt: Drifting Ball Lightning Orb)
- `scripts/combat/GibBurst3D.gd` & `scripts/combat/DamageNumber3D.gd` — Bouncing 3D enemy hit-sparks/gib cubes & billboarded floating 3D damage popups
- `scripts/enemies/EnemyBase.gd` & `scripts/world/ArenaHazard3D.gd` — 7 hostile archetypes including **Iron Dreadnought** & **Void Stalker** Mini-Bosses + **Warden-09** Boss, plus **Biome 2 Sweeping Laser Grids** & **Biome 3 Patrolling Molten Pylons**
- `scripts/ui/ArmoryUI.gd`, `scripts/ui/SettingsUI.gd`, `scripts/ui/RunSummaryUI.gd`, `scripts/ui/GameHUD.gd` — Permanent Upgrade Hub, Settings/Steam Deck Config (FOV, Sensitivity, Audio sliders, Shake & Gyro toggles), Post-Run Debrief, and live Achievement unlock toasts
- `shaders/retro_dither_post.gdshader` — Toggleable *Prodeus/Ultrakill*-style Bayer dither & quantization pass
- `marketing/steam_capsule_keyart.jpg` — Steam Store Header Capsule concept art
- `docs/LEVEL_PIPELINE.md` — TrenchBroom + FuncGodot handcrafted arena workflow
- `.github/workflows/ci-build.yml` — Automated Godot 4.8 headless CI smoke test on every push/PR

## Automated Headless Verification
Run the full Godot 4 headless smoke test from the terminal:
```bash
godot --headless --path . --script res://tests/headless_smoke_test.gd
```

See [docs/STEAM_ROADMAP.md](docs/STEAM_ROADMAP.md) for the milestone plan from Vertical Slice -> Steam Next Fest -> Launch.
