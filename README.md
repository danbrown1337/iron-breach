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

## Architecture
- `scripts/autoload/SteamNet.gd` — Dual-transport Steam P2P + ENet LAN multiplayer lobby manager
- `scripts/autoload/RelicDB.gd` — 10 stackable roguelite relics & draft roller
- `scripts/autoload/RunState.gd` — Authoritative run state, combo callouts & Steam Achievement hooks
- `scripts/autoload/AudioSynth.gd` — Procedural PCM retro weapon/combat SFX bank
- `scripts/player/PlayerController.gd` — Quake air-strafe/bunny-hop physics, Dash i-frames, Steam Deck gamepad look
- `scripts/player/WeaponRig.gd` — Modular 3-weapon 3D rig (Shotgun, Plasma Carbine, Railgun) with relic synergies
- `scripts/enemies/EnemyBase.gd` — 5 enemy archetypes (`imp`, `trooper`, `brute`, `drone`, `boss` Warden-09)
- `scripts/world/ArenaGenerator.gd` — Procedural brutalist 3D arenas with nearest-neighbor pixel textures & Jump Pads
- `scripts/world/WaveDirector.gd` — Squad-scaled wave director & between-sector Relic Draft triggers
- `shaders/retro_dither_post.gdshader` — Toggleable *Prodeus/Ultrakill*-style Bayer dither & quantization pass

## Automated Headless Verification
Run the full Godot 4 headless smoke test from the terminal:
```bash
godot --headless --path . --script res://tests/headless_smoke_test.gd
```

See [docs/STEAM_ROADMAP.md](docs/STEAM_ROADMAP.md) for the milestone plan from Vertical Slice -> Steam Next Fest -> Launch.
