class_name ArenaGenerator
extends Node3D
## Procedural Neo-Retro Brutalist 3D Arena Builder.
## Generates crisp nearest-neighbor pixel-art industrial textures, static colliders,
## pillars, cover blocks, glowing reactor beacons, jump pads, and spawn anchors.

const ARENA_THEMES: Array[Dictionary] = [
	{
		"name": "FOUNDRY GRID",
		"wall_base": Color(0.24, 0.25, 0.28),
		"wall_accent": Color(0.85, 0.47, 0.04),
		"floor_base": Color(0.15, 0.13, 0.12),
		"ambient": Color(0.22, 0.19, 0.17),
		"fog": Color(0.08, 0.07, 0.07),
		"pillars": [
			Vector3(-9, 0, -9), Vector3(9, 0, -9), Vector3(-9, 0, 9), Vector3(9, 0, 9),
			Vector3(-4, 0, -4), Vector3(4, 0, -4), Vector3(-4, 0, 4), Vector3(4, 0, 4),
		],
		"jump_pads": [Vector3(-14, 0, 0), Vector3(14, 0, 0)],
	},
	{
		"name": "REACTOR CORE",
		"wall_base": Color(0.18, 0.22, 0.27),
		"wall_accent": Color(0.22, 0.74, 0.97),
		"floor_base": Color(0.11, 0.14, 0.17),
		"ambient": Color(0.15, 0.22, 0.28),
		"fog": Color(0.06, 0.09, 0.12),
		"pillars": [
			Vector3(-11, 0, 0), Vector3(11, 0, 0), Vector3(0, 0, -11), Vector3(0, 0, 11),
			Vector3(-6, 0, -6), Vector3(6, 0, -6), Vector3(-6, 0, 6), Vector3(6, 0, 6),
		],
		"jump_pads": [Vector3(0, 0, 0), Vector3(-13, 0, -13), Vector3(13, 0, 13)],
	},
	{
		"name": "OBSIDIAN VAULT",
		"wall_base": Color(0.19, 0.13, 0.13),
		"wall_accent": Color(0.86, 0.15, 0.15),
		"floor_base": Color(0.14, 0.09, 0.09),
		"ambient": Color(0.26, 0.13, 0.12),
		"fog": Color(0.10, 0.05, 0.05),
		"pillars": [
			Vector3(-10, 0, -6), Vector3(10, 0, -6), Vector3(-10, 0, 6), Vector3(10, 0, 6),
			Vector3(0, 0, -12), Vector3(0, 0, 12), Vector3(-5, 0, 0), Vector3(5, 0, 0),
		],
		"jump_pads": [Vector3(0, 0, -6.5), Vector3(0, 0, 6.5)],
	},
]

const HALF_SIZE: float = 20.0
const WALL_HEIGHT: float = 9.0

var player_spawns: Array[Vector3] = []
var enemy_spawns: Array[Vector3] = []
var current_arena_name: String = "FOUNDRY GRID"


func build_sector(sector_num: int) -> Dictionary:
	for child in get_children():
		child.queue_free()

	var theme: Dictionary = ARENA_THEMES[(sector_num - 1) % ARENA_THEMES.size()]
	current_arena_name = str(theme["name"])

	var wall_mat: StandardMaterial3D = _make_retro_wall_material(theme["wall_base"], theme["wall_accent"])
	var floor_mat: StandardMaterial3D = _make_retro_floor_material(theme["floor_base"])

	# Floor slab
	_add_static_box(Vector3(0.0, -0.5, 0.0), Vector3(HALF_SIZE * 2.0 + 2.0, 1.0, HALF_SIZE * 2.0 + 2.0), floor_mat)

	# Perimeter walls
	_add_static_box(Vector3(0.0, WALL_HEIGHT * 0.5, -HALF_SIZE), Vector3(HALF_SIZE * 2.0, WALL_HEIGHT, 1.5), wall_mat)
	_add_static_box(Vector3(0.0, WALL_HEIGHT * 0.5, HALF_SIZE), Vector3(HALF_SIZE * 2.0, WALL_HEIGHT, 1.5), wall_mat)
	_add_static_box(Vector3(-HALF_SIZE, WALL_HEIGHT * 0.5, 0.0), Vector3(1.5, WALL_HEIGHT, HALF_SIZE * 2.0), wall_mat)
	_add_static_box(Vector3(HALF_SIZE, WALL_HEIGHT * 0.5, 0.0), Vector3(1.5, WALL_HEIGHT, HALF_SIZE * 2.0), wall_mat)

	# Brutalist Arena Pillars + Elevated Combat Blocks
	for p_pos in theme["pillars"]:
		var pv: Vector3 = p_pos
		_add_static_box(Vector3(pv.x, 3.2, pv.z), Vector3(2.8, 6.4, 2.8), wall_mat)

	# Low cover walls for sightline breaks
	_add_static_box(Vector3(-12.5, 1.2, 8.5), Vector3(4.5, 2.4, 1.2), wall_mat)
	_add_static_box(Vector3(12.5, 1.2, -8.5), Vector3(4.5, 2.4, 1.2), wall_mat)

	# Jump Pads
	for jp_pos in theme["jump_pads"]:
		var pad := JumpPad3D.new()
		add_child(pad)
		pad.global_position = jp_pos

	# Biome 2 & 3 Dynamic Environmental Hazards
	var biome_idx: int = (sector_num - 1) % ARENA_THEMES.size()
	if biome_idx == 1: # REACTOR CORE -> Sweeping Laser Grid
		var laser := ArenaHazard3D.new()
		laser.hazard_mode = "laser_grid"
		laser.speed = 1.1
		add_child(laser)
		laser.global_position = Vector3(0.0, 1.05, 0.0)
	elif biome_idx == 2: # OBSIDIAN VAULT -> Twin Patrolling Molten Pylons
		var p_north := ArenaHazard3D.new()
		p_north.hazard_mode = "moving_pylon"
		p_north.patrol_axis = Vector3(1.0, 0.0, 0.0)
		p_north.patrol_range = 10.5
		p_north.speed = 1.25
		add_child(p_north)
		p_north.global_position = Vector3(0.0, 2.2, -9.0)

		var p_south := ArenaHazard3D.new()
		p_south.hazard_mode = "moving_pylon"
		p_south.patrol_axis = Vector3(-1.0, 0.0, 0.0)
		p_south.patrol_range = 10.5
		p_south.speed = 1.25
		add_child(p_south)
		p_south.global_position = Vector3(0.0, 2.2, 9.0)

	# Arena Pickups (Quad Overdrive + Health + Armor)
	_spawn_pickup("quad", Vector3(0.0, 0.9, -2.5))
	_spawn_pickup("health", Vector3(-15.0, 0.9, 14.0))
	_spawn_pickup("armor", Vector3(15.0, 0.9, -14.0))

	# Environment & Atmospheric Lighting
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = theme["fog"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = theme["ambient"]
	env.ambient_light_energy = 1.1
	env.fog_enabled = true
	env.fog_light_color = theme["fog"]
	env.fog_density = 0.018
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 35.0, 0.0)
	sun.light_color = Color(1.0, 0.92, 0.84)
	sun.light_energy = 1.25
	add_child(sun)

	for corner in [Vector3(-14, 6, -14), Vector3(14, 6, -14), Vector3(-14, 6, 14), Vector3(14, 6, 14)]:
		var ol := OmniLight3D.new()
		ol.position = corner
		ol.light_color = theme["wall_accent"]
		ol.light_energy = 2.6
		ol.omni_range = 18.0
		add_child(ol)

	player_spawns = [
		Vector3(0.0, 1.2, 15.5),
		Vector3(-2.5, 1.2, 15.5),
		Vector3(2.5, 1.2, 15.5),
		Vector3(0.0, 1.2, 13.5),
	]
	enemy_spawns = [
		Vector3(-15.5, 1.0, -15.5),
		Vector3(15.5, 1.0, -15.5),
		Vector3(0.0, 1.0, -15.5),
		Vector3(-15.5, 1.0, 0.0),
		Vector3(15.5, 1.0, 0.0),
		Vector3(-15.5, 1.0, 15.5),
		Vector3(15.5, 1.0, 15.5),
	]

	return {"name": current_arena_name, "player_spawns": player_spawns, "enemy_spawns": enemy_spawns}


func _add_static_box(pos: Vector3, sz: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)

	add_child(body)


func _spawn_pickup(kind: String, pos: Vector3) -> void:
	var pk := Pickup3D.new()
	pk.pickup_type = kind
	add_child(pk)
	pk.global_position = pos


func _make_retro_wall_material(base_col: Color, accent_col: Color) -> StandardMaterial3D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var c: Color = base_col
			# Chunky concrete panel grid + noise grit
			var grit: float = (((x * 37 + y * 91) % 19) - 9) * 0.004
			c = Color(clampf(c.r + grit, 0.0, 1.0), clampf(c.g + grit, 0.0, 1.0), clampf(c.b + grit, 0.0, 1.0))
			if x == 0 or y == 0 or y == 32 or (y < 32 and x == 32):
				c = c.darkened(0.45)
			# Hazard caution band near base
			if y >= 52:
				var stripe: bool = (((x + y) / 8) % 2) == 0
				c = accent_col if stripe else Color(0.08, 0.08, 0.09)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.25, 0.25, 0.25)
	mat.roughness = 0.85
	return mat


func _make_retro_floor_material(base_col: Color) -> StandardMaterial3D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var c: Color = base_col
			if (x % 32 == 0) or (y % 32 == 0):
				c = c.darkened(0.35)
			elif ((x + y) % 16) == 0:
				c = c.lightened(0.06)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.35, 0.35, 0.35)
	mat.roughness = 0.92
	return mat
