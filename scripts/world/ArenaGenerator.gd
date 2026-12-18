class_name ArenaGenerator
extends Node3D
## SOLAR-BRUTALIST MONOLITH CATHEDRAL ARENA GENERATOR
## Stark sunlit alabaster-white monolith architecture + matte-obsidian pillars + solar-gold trim
## floating above a blinding golden Solar Void, with DESTRUCTIBLE ShatterTile3D floor panels!

const ARENA_THEMES: Array[Dictionary] = [
	{
		"name": "SOLAR SANCTUM",
		"wall_base": Color(0.90, 0.88, 0.84),   # Stark sunlit alabaster monolith
		"pillar_base": Color(0.10, 0.10, 0.12), # Matte obsidian contrast pillars
		"wall_accent": Color(0.96, 0.72, 0.14), # Molten solar gold trim
		"tile_base": Color(0.84, 0.82, 0.78),
		"sky_color": Color(0.96, 0.82, 0.48),   # Bright golden solar horizon
		"ambient": Color(0.62, 0.56, 0.48),
		"pillars": [
			Vector3(-10, 0, -10), Vector3(10, 0, -10), Vector3(-10, 0, 10), Vector3(10, 0, 10),
			Vector3(-5, 0, -5), Vector3(5, 0, -5), Vector3(-5, 0, 5), Vector3(5, 0, 5),
		],
		"jump_pads": [Vector3(-15, 0, 0), Vector3(15, 0, 0)],
	},
	{
		"name": "OBSIDIAN ATRIUM",
		"wall_base": Color(0.86, 0.88, 0.90),   # Cool alabaster marble
		"pillar_base": Color(0.08, 0.10, 0.14),
		"wall_accent": Color(0.18, 0.86, 0.98), # High-voltage kinetic cyan
		"tile_base": Color(0.78, 0.82, 0.86),
		"sky_color": Color(0.78, 0.90, 0.96),
		"ambient": Color(0.55, 0.62, 0.68),
		"pillars": [
			Vector3(-12, 0, 0), Vector3(12, 0, 0), Vector3(0, 0, -12), Vector3(0, 0, 12),
			Vector3(-7, 0, -7), Vector3(7, 0, -7), Vector3(-7, 0, 7), Vector3(7, 0, 7),
		],
		"jump_pads": [Vector3(0, 0, 0), Vector3(-14, 0, -14), Vector3(14, 0, 14)],
	},
	{
		"name": "CRIMSON SPIRE",
		"wall_base": Color(0.92, 0.86, 0.82),   # Sun-bleached bone cathedral
		"pillar_base": Color(0.14, 0.08, 0.09),
		"wall_accent": Color(0.92, 0.18, 0.20), # Blood vermilion monolith
		"tile_base": Color(0.84, 0.78, 0.75),
		"sky_color": Color(0.96, 0.66, 0.44),
		"ambient": Color(0.64, 0.48, 0.44),
		"pillars": [
			Vector3(-10, 0, -6), Vector3(10, 0, -6), Vector3(-10, 0, 6), Vector3(10, 0, 6),
			Vector3(0, 0, -13), Vector3(0, 0, 13), Vector3(-6, 0, 0), Vector3(6, 0, 0),
		],
		"jump_pads": [Vector3(0, 0, -7.0), Vector3(0, 0, 7.0)],
	},
]

const HALF_SIZE: float = 20.0
const WALL_HEIGHT: float = 11.0

var player_spawns: Array[Vector3] = []
var enemy_spawns: Array[Vector3] = []
var current_arena_name: String = "SOLAR SANCTUM"


func build_sector(sector_num: int) -> Dictionary:
	for child in get_children():
		child.queue_free()

	var theme: Dictionary = ARENA_THEMES[(sector_num - 1) % ARENA_THEMES.size()]
	current_arena_name = str(theme["name"])

	var wall_mat: StandardMaterial3D = _make_monolith_material(theme["wall_base"], theme["wall_accent"])
	var pillar_mat: StandardMaterial3D = _make_monolith_material(theme["pillar_base"], theme["wall_accent"])
	var rim_mat: StandardMaterial3D = _make_floor_rim_material(theme["tile_base"])

	# Outer solid perimeter walkways (safe border around the shatterable center abyss!)
	_add_static_box(Vector3(0.0, -0.5, -16.0), Vector3(42.0, 1.0, 10.0), rim_mat)
	_add_static_box(Vector3(0.0, -0.5,  16.0), Vector3(42.0, 1.0, 10.0), rim_mat)
	_add_static_box(Vector3(-16.0, -0.5, 0.0), Vector3(10.0, 1.0, 22.0), rim_mat)
	_add_static_box(Vector3( 16.0, -0.5, 0.0), Vector3(10.0, 1.0, 22.0), rim_mat)

	# Center 5x5 Grid of DESTRUCTIBLE ShatterTile3D Floor Panels over the Solar Void!
	var tile_sz: float = 4.4
	for gx in range(-2, 3):
		for gz in range(-2, 3):
			var tile := ShatterTile3D.new()
			add_child(tile)
			tile.global_position = Vector3(float(gx) * tile_sz, -0.5, float(gz) * tile_sz)
			var checker: Color = (theme["tile_base"] as Color).darkened(0.08 if ((gx + gz) % 2 == 0) else 0.0)
			tile.setup_tile(tile_sz, checker)

	# Glowing Solar Void plane far below shattered tiles
	var void_plane := MeshInstance3D.new()
	var vm := PlaneMesh.new()
	vm.size = Vector2(90.0, 90.0)
	var vmat := StandardMaterial3D.new()
	vmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vmat.albedo_color = theme["sky_color"]
	void_plane.mesh = vm
	void_plane.material_override = vmat
	void_plane.position = Vector3(0.0, -14.0, 0.0)
	add_child(void_plane)

	# Perimeter Sunlit Cathedral Walls (with dramatic open arch cutouts above!)
	_add_static_box(Vector3(0.0, 3.2, -HALF_SIZE), Vector3(HALF_SIZE * 2.0, 6.4, 1.5), wall_mat)
	_add_static_box(Vector3(0.0, 3.2,  HALF_SIZE), Vector3(HALF_SIZE * 2.0, 6.4, 1.5), wall_mat)
	_add_static_box(Vector3(-HALF_SIZE, 3.2, 0.0), Vector3(1.5, 6.4, HALF_SIZE * 2.0), wall_mat)
	_add_static_box(Vector3( HALF_SIZE, 3.2, 0.0), Vector3(1.5, 6.4, HALF_SIZE * 2.0), wall_mat)

	# Matte-Obsidian Monolith Pillars (soaring contrast against alabaster & solar sky!)
	for p_pos in theme["pillars"]:
		var pv: Vector3 = p_pos
		_add_static_box(Vector3(pv.x, 4.5, pv.z), Vector3(2.4, 9.0, 2.4), pillar_mat)

	# Jump Pads
	for jp_pos in theme["jump_pads"]:
		var pad := JumpPad3D.new()
		add_child(pad)
		pad.global_position = jp_pos

	# Biome 2 & 3 Dynamic Hazards
	var biome_idx: int = (sector_num - 1) % ARENA_THEMES.size()
	if biome_idx == 1:
		var laser := ArenaHazard3D.new()
		laser.hazard_mode = "laser_grid"
		laser.speed = 1.1
		add_child(laser)
		laser.global_position = Vector3(0.0, 1.05, 0.0)
	elif biome_idx == 2:
		for z_off in [-9.0, 9.0]:
			var pylon := ArenaHazard3D.new()
			pylon.hazard_mode = "moving_pylon"
			pylon.patrol_axis = Vector3(1.0 if z_off < 0.0 else -1.0, 0.0, 0.0)
			pylon.patrol_range = 10.5
			pylon.speed = 1.25
			add_child(pylon)
			pylon.global_position = Vector3(0.0, 2.2, z_off)

	# Pickups
	_spawn_pickup("quad", Vector3(0.0, 0.9, -2.5))
	_spawn_pickup("health", Vector3(-15.0, 0.9, 14.0))
	_spawn_pickup("armor", Vector3(15.0, 0.9, -14.0))

	# High-Contrast Sunlit Solar Environment (ZERO dark grey cave lighting!)
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = theme["sky_color"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = theme["ambient"]
	env.ambient_light_energy = 1.25
	env.fog_enabled = true
	env.fog_light_color = theme["sky_color"]
	env.fog_density = 0.008
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 38.0, 0.0)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.65
	add_child(sun)

	player_spawns = [
		Vector3(0.0, 1.2, 16.0),
		Vector3(-2.5, 1.2, 16.0),
		Vector3(2.5, 1.2, 16.0),
		Vector3(0.0, 1.2, 14.0),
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


func _make_monolith_material(base_col: Color, accent_col: Color) -> StandardMaterial3D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var c: Color = base_col
			if x == 0 or y == 0 or y == 32:
				c = c.darkened(0.22)
			# Crisp geometric solar-gold inlay strip near top & bottom
			if y == 56 or y == 57 or y == 58:
				c = accent_col
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.22, 0.22, 0.22)
	mat.roughness = 0.72
	return mat


func _make_floor_rim_material(base_col: Color) -> StandardMaterial3D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var c: Color = base_col
			if (x % 32 == 0) or (y % 32 == 0):
				c = c.darkened(0.20)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	mat.roughness = 0.80
	return mat
