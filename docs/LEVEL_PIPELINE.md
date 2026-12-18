# TrenchBroom + FuncGodot Level Authoring Pipeline (IRON BREACH)

While `ArenaGenerator.gd` builds instant procedural arenas out of the box, handcrafted boomer-shooter geometry (curved catwalks, rocket-jump verticality, secret alcoves) is best authored in **TrenchBroom** and imported natively into Godot 4 via **FuncGodot** (the modern Godot 4 successor to Qodot).

## Setup (5 Minutes)
1. Install **TrenchBroom** (https://trenchbroom.github.io) and add the **FuncGodot** plugin from the Godot 4 Asset Library into `addons/func_godot/`.
2. Create a `FuncGodotFGDFile` resource (`res://maps/iron_breach.fgd`) registering the 4 IRON BREACH entities below so TrenchBroom autocompletes them cleanly.

## Standard IRON BREACH Map Entities
| Classname | Type | Purpose & Godot Hook |
|---|---|---|
| `worldspawn` | Solid Brush | Static arena geometry (`collision_layer = 1`, crisp `TEXTURE_FILTER_NEAREST` retro materials) |
| `info_player_start` | Point | Squad spawn anchor (place 4 per arena for 4-player co-op; read by `WaveDirector`) |
| `info_enemy_spawn` | Point | Hostile spawn point (`properties: wave_tier = 1..3`) |
| `trigger_jumppad` | Brush / Point | Instantiates `JumpPad3D` (`properties: launch_y = 17.5`) |
| `item_pickup` | Point | Instantiates `Pickup3D` (`properties: pickup_type = "health" / "armor" / "quad"`) |

## Exporting & Integrating a Custom Arena
1. Build your `.map` in TrenchBroom using 64×64 or 128×128 pixel-art industrial WAD/PNG textures (16 units = 1 meter in Godot).
2. In Godot 4, create a `FuncGodotMap` node pointing at `res://maps/foundry_01.map`, click **Build**, and save the resulting scene as `res://scenes/arenas/Foundry01.tscn`.
3. Register the scene path in `ArenaGenerator.gd` so `WaveDirector` rotates seamlessly between handcrafted TrenchBroom arenas and procedural sectors!
