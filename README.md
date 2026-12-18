# IRON BREACH — Modern PBR Gothic-Demon & Quake Roguelike Dungeon FPS (Godot 4.8)

**Demons, Quake monsters, multi-room environmental puzzles, roguelike progression, and modern Forward+ PBR lighting** — solo or 2–4 player Steam P2P Co-op.

![IRON BREACH Key Art](marketing/steam_capsule_keyart.jpg)

## Core Game Loop (No Flat Wave-Arena Box!)
Each floor is a **6-room procedural Gothic-Demon Catacomb complex** (*Iron Catacombs*, *Sunken Ossuary*, *Hellforge Sanctum*) with real Forward+ PBR normal-mapped stone, wet flagstone reflections, flickering shadow-casting braziers, ACES Filmic tonemapping, HDR bloom, and SSAO:

1. **Explore Interconnected Rooms & Corridors**: Entry Vestibule → Central Cathedral Nave → West Crypt → East Rune Vault → Hidden Secret Chamber → Sealed North Boss Sanctum.
2. **Solve 3 Physical Dungeon Puzzles**:
   - **3-Sigil Rune Sequence Lock (East Vault)**: Read the procedurally shuffled rune sequence carved on the sanctuary tablet and shoot or press `[E]` on the 3 glowing crystals in order to break **Boss Seal #1**.
   - **Soul Core Carry & Conduit Pedestal (West Crypt → North Gate)**: Fight past the crypt guardians, pick up (`[E]`) the glowing emerald **Soul Core**, carry it through the dark halls, and socket it into the **Boss Gate Conduit Pedestal** to break **Boss Seal #2** and raise the massive iron Boss Gate!
   - **Cracked Secret Walls**: Blast open glowing fractured masonry with the Shotgun or Rocket Launcher to uncover hidden **Mythic Relic Shrines**!
3. **Slay Demons & Quake Baddies**:
   - **Hell Imps** (agile fireball skirmishers)
   - **Quake Shamblers** (towering bone-white beasts that leap & fire blue chain-lightning!)
   - **Death Knights** (armored gothic crusaders firing sweeping 4–5 bolt hellfire fans!)
   - **Cacodemon Gazers** (floating horned cyclops demons hovering across cathedral vaults)
   - **Arch-Warden Demon Lord** (Boss Sanctum titan guarding the **Descent Portal** to Floor 2, 3, 4...)
4. **Roguelike Buildcrafting**: Claim physical **Relic Altars (`[E]`)** inside puzzle vaults & secret rooms (25 relics across 4 Synergy Sets), bank Scrap Cores in the **Vanguard Armory**, and test **Daily Seeded Runs** or **2–4P Steam P2P / ENet Co-op** with downed teammate Revive Beacons!

## Modern Forward+ Visuals & AAA Art Pipeline
- **Photorealistic 1024×1024 PBR Texture Sets** (`assets/textures/`): Albedo, Tangent Normal, Roughness, Cavity AO, and Deep Parallax Heightmaps for Gothic Masonry, Wet Flagstone (with clearcoat puddles), and Ornate Dark Iron.
- **Full Godot 4.8 Forward+ Rendering Stack**: True **Volumetric Fog** with cathedral skylight godray beams, **SSR** wet-floor reflections, **SSIL** real-time bounce lighting, **SDFGI**, **SSAO**, **ACES Filmic** tonemapping, and HDR bloom.
- **Sculpted Gothic Cathedral Architecture & VFX**: Pointed vaulted arches, fluted 12-sided columns, wall buttresses, hanging chained fire braziers with animated `fire_brazier.gdshader` + rising ember `GPUParticles3D`, floating cathedral dust motes, and a tactical shoulder flashlight.
- **Custom Demon-Skin Shader & Articulated Rigs**: Procedural Fresnel rim lighting, pulsing molten/arcane veins, cryo frost, and hit-flash via `shaders/demon_skin.gdshader`.
- **Zero-Code Drop-In `.glb` Art Pipeline**: Drop high-poly Blender/Fab/Sketchfab `.glb` models into `assets/models/enemies/` or `assets/models/weapons/` — see [docs/AAA_ART_PIPELINE.md](docs/AAA_ART_PIPELINE.md).

## Download & Play Locally
- **Zero-Setup Builds**: Download `IronBreach-Windows-x64.zip` or `IronBreach-Linux-SteamDeck-x64.zip` from [GitHub Actions](https://github.com/danbrown1337/iron-breach/actions).
- **Godot 4.8 Editor**: Clone and press **F5** on `project.godot`.

See [docs/AAA_ART_PIPELINE.md](docs/AAA_ART_PIPELINE.md), [docs/STEAM_RELEASE_GUIDE.md](docs/STEAM_RELEASE_GUIDE.md), [docs/LEVEL_PIPELINE.md](docs/LEVEL_PIPELINE.md), and [docs/STEAM_ROADMAP.md](docs/STEAM_ROADMAP.md).
