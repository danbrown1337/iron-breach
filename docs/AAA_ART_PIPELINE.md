# AAA 3D Asset & Art Pipeline (IRON BREACH — Godot 4.8 Forward+)

IRON BREACH ships with **1024×1024 Quixel-style PBR textures** (Albedo, Normal, Roughness, Cavity AO, Deep Parallax Height), **Volumetric Fog + SSR + SSIL + SDFGI**, **pointed Gothic cathedral architecture**, and **Fresnel PBR Demon Skin shaders** out of the box.

To take character and weapon silhouettes all the way to commercial Steam AA/AAA quality, `AssetLoader.gd` automatically detects and mounts **drop-in `.glb` / `.gltf` 3D models** with zero code changes!

## Drop-In High-Poly `.glb` Model Paths
Drop rigged or static `.glb` models into these paths (from Blender, Sketchfab CC0, Quaternius, Mixamo, or Meshy/Tripo 3D):

| Asset | Drop-In Path | Notes |
|---|---|---|
| Hell Imp | `res://assets/models/enemies/imp.glb` | Facing `-Z`, ~1.9m tall |
| Quake Shambler | `res://assets/models/enemies/shambler.glb` | Facing `-Z`, ~2.8m tall |
| Death Knight | `res://assets/models/enemies/death_knight.glb` | Facing `-Z`, ~2.2m tall |
| Cacodemon Gazer | `res://assets/models/enemies/cacodemon.glb` | Centered spherical demon |
| Arch-Warden Boss | `res://assets/models/enemies/boss.glb` | Facing `-Z`, ~4.0m tall |
| Super Shotgun | `res://assets/models/weapons/shotgun.glb` | First-person barrel facing `-Z` |
| Super Nailgun | `res://assets/models/weapons/nailgun.glb` | First-person barrel facing `-Z` |
| Runic Railgun | `res://assets/models/weapons/railgun.glb` | First-person barrel facing `-Z` |
| Rocket Launcher | `res://assets/models/weapons/rocket.glb` | First-person barrel facing `-Z` |

If a `.glb` exists at that path, `AssetLoader` loads it automatically (and plays `"Walk"` / `"Idle"` animations if an `AnimationPlayer` is present). Otherwise, the game falls back cleanly to the built-in animated PBR demon/weapon rigs!
