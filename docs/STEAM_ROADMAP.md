# IRON BREACH — Steam Production Roadmap

Commercial production plan for shipping **IRON BREACH** (Quake-speed Neo-Retro Solo + 4-Player Steam P2P Co-op Roguelite Arena FPS) on Steam.

## Milestone 1: Vertical Slice (Current Foundation)
- [x] Godot 4.8 project configured for crisp neo-retro 3D rendering + Steam Deck gamepad bindings
- [x] Quake-inspired 3D movement (ground friction, air-strafe acceleration, coyote time, directional Dash with i-frames + FOV kick, Jump Pads)
- [x] 3 modular 3D weapons (`SG-88 Super Shotgun`, `MK-IV Plasma Carbine`, `Q-9 Railgun`) with relic synergies
- [x] Dual-transport networking (`SteamNet.gd`: GodotSteam P2P Lobbies + ENet UDP LAN fallback)
- [x] 3 rotating procedural industrial arenas + 5 enemy archetypes incl. `Warden-09` Titan Boss
- [x] 10 stackable Combat Relics + between-sector draft UI
- [ ] Replace procedural blockouts with TrenchBroom `.map` arenas (`FuncGodot`) + animated low-poly enemy `.glb` rigs
- [ ] Add downed teammate revive beacon & shared co-op wave RPC sync for projectiles/enemies

## Milestone 2: Steam Store Page & Closed Playtest
- [ ] Register Steamworks Partner account & claim production `AppID` (replace `480` in `steam_appid.txt` & `SteamNet.gd`)
- [ ] Commission/create high-CTR Steam Capsule Art (Header, Main, Small, Vertical) — high-contrast silhouettes, zero AI artifacts
- [ ] Capture 30–45s non-stop gameplay trailer (hook in first 3 seconds: shotgun gib + dash + railgun multi-kill + co-op chaos)
- [ ] Publish "Coming Soon" Steam page + enable **Steam Playtest** for weekend co-op balance tests
- [ ] Implement Steam Cloud Saves (meta-progression unlocks, weapon skins, run history) & 15–25 Steam Achievements

## Milestone 3: Steam Next Fest Demo (Target: 10,000+ Wishlists)
- [ ] Polish 20-minute replayable Demo slice (Biome 1: Foundry + 3 Weapons + 25 Relics + Boss + 4P Steam P2P Co-op)
- [ ] Full Steam Deck Verified pass (60 FPS locked, 1280×800 legible UI, gyro aim option, controller glyph prompts)
- [ ] Submit to Steam Next Fest + outreach to boomer-shooter & roguelite creators (Civvie11-adjacent / co-op indie streamers)

## Milestone 4: Early Access / 1.0 Launch ($14.99–$19.99)
- [ ] 3–4 full biomes with unique hazards, 8+ weapons with alt-fires, 60+ relics with explicit synergy tags
- [ ] Meta-hub armory, Endless Loop / Ascension difficulty tiers, Daily Seeded Runs (Steam Leaderboards)
- [ ] Steamworks Depot pipeline (`steamcmd` automated Windows + Linux/SteamOS builds)
