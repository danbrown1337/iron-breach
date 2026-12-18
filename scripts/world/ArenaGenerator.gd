class_name ArenaGenerator
extends Node3D
## Modern Forward+ AAA Gothic-Demon Procedural Dungeon Generator.
## Features: 1024x1024 Quixel-style PBR materials (Albedo/Normal/Roughness/AO/Deep Parallax Height),
## True Volumetric Fog + Cathedral Godray Skylights + SSR Wet Floor Reflections + SSIL + SDFGI + ACES Filmic,
## Pointed Gothic Vaulted Arches, Fluted Stepped Columns, Wall Buttresses, Animated Fire Braziers with Ember Particles,
## 3 Physical Puzzles (3-Sigil Rune Sequence, Soul Core Pedestal, Cracked Secret Wall), and Boss Descent Portal.

signal puzzle_objective_changed(text: String)
signal relic_altar_claimed(altar: RelicAltar3D)
signal boss_gate_opened()
signal descend_requested()

const BIOMES: Array[Dictionary] = [
	{
		"name": "IRON CATACOMBS",
		"stone": Color(0.86, 0.84, 0.82),
		"floor": Color(0.76, 0.78, 0.82),
		"accent": Color(0.98, 0.48, 0.14),
		"torch": Color(1.0, 0.56, 0.18),
		"skylight": Color(0.72, 0.82, 1.0),
		"fog": Color(0.045, 0.045, 0.055),
		"ambient": Color(0.18, 0.19, 0.22),
	},
	{
		"name": "SUNKEN OSSUARY",
		"stone": Color(0.72, 0.82, 0.88),
		"floor": Color(0.68, 0.78, 0.86),
		"accent": Color(0.20, 0.85, 0.98),
		"torch": Color(0.26, 0.86, 1.0),
		"skylight": Color(0.55, 0.88, 1.0),
		"fog": Color(0.03, 0.055, 0.075),
		"ambient": Color(0.15, 0.22, 0.26),
	},
	{
		"name": "HELLFORGE SANCTUM",
		"stone": Color(0.88, 0.70, 0.66),
		"floor": Color(0.80, 0.64, 0.62),
		"accent": Color(1.0, 0.24, 0.14),
		"torch": Color(1.0, 0.34, 0.12),
		"skylight": Color(1.0, 0.54, 0.26),
		"fog": Color(0.07, 0.025, 0.025),
		"ambient": Color(0.24, 0.13, 0.12),
	},
]

const RUNE_DEFS: Array[Dictionary] = [
	{"symbol": "I",   "name": "CRIMSON", "color": Color(0.98, 0.22, 0.18)},
	{"symbol": "II",  "name": "AMBER",   "color": Color(1.0, 0.68, 0.14)},
	{"symbol": "III", "name": "AZURE",   "color": Color(0.20, 0.85, 1.0)},
]

var player_spawns: Array[Vector3] = []
var enemy_spawns: Array[Vector3] = []
var room_encounters: Array[Dictionary] = []
var boss_spawn_pos: Vector3 = Vector3(0.0, 1.0, -32.0)
var current_arena_name: String = "IRON CATACOMBS"

var boss_gate: DungeonDoor3D = null
var exit_portal: ExitPortal3D = null
var rune_sequence: Array[int] = [0, 1, 2]
var rune_progress: int = 0
var rune_puzzle_solved: bool = false
var core_puzzle_solved: bool = false
var _rune_switches: Array[RuneSwitch3D] = []
var _torch_lights: Array[OmniLight3D] = []
var _stone_mat: StandardMaterial3D
var _floor_mat: StandardMaterial3D
var _ceiling_mat: StandardMaterial3D
var _iron_mat: StandardMaterial3D


func _process(_delta: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.008
	for i in range(_torch_lights.size()):
		var l: OmniLight3D = _torch_lights[i]
		if is_instance_valid(l):
			l.light_energy = 3.5 + sin(t + float(i) * 1.9) * 0.45 + sin(t * 2.9 + float(i)) * 0.22


func build_sector(floor_num: int) -> Dictionary:
	for child in get_children():
		child.queue_free()
	_rune_switches.clear()
	_torch_lights.clear()
	room_encounters.clear()
	rune_progress = 0
	rune_puzzle_solved = false
	core_puzzle_solved = false

	var biome: Dictionary = BIOMES[(floor_num - 1) % BIOMES.size()]
	current_arena_name = str(biome["name"])
	_stone_mat = PBRMaterialLib.get_gothic_stone(biome["stone"], biome["accent"])
	_floor_mat = PBRMaterialLib.get_wet_flagstone(biome["floor"])
	_ceiling_mat = PBRMaterialLib.get_gothic_stone((biome["stone"] as Color).darkened(0.28), biome["accent"])
	_iron_mat = PBRMaterialLib.get_carved_iron(Color(0.84, 0.85, 0.88))

	# =========================================================================
	# 1. CARVE 6 INTERCONNECTED GOTHIC CATHEDRAL ROOMS WITH ARCHES & COLUMNS
	# =========================================================================
	# Room 1: Entry Vestibule
	_build_room(Vector3(0, 0, 24), Vector3(14, 7.8, 12), {"N": 6.0}, biome["torch"])
	GothicArchBuilder.add_pointed_arch(self, Vector3(0, 0, 18.0), 6.0, 6.2, false, _stone_mat)
	GothicArchBuilder.add_floor_rubble(self, Vector3(-5.2, 0, 27.5), _stone_mat, 4)

	# Corridor: Entry -> Central Nave
	_build_corridor(Vector3(0, 0, 14.5), Vector3(6.0, 6.4, 7.2), true)

	# Room 2: Grand Central Nave Cathedral Hub
	_build_room(Vector3(0, 0, 0), Vector3(22, 10.5, 22), {"S": 6.0, "W": 6.0, "E": 6.0, "N": 6.0}, biome["torch"])
	GothicArchBuilder.add_volumetric_skylight(self, Vector3(2.5, 10.2, 2.0), biome["skylight"])
	GothicArchBuilder.add_pointed_arch(self, Vector3(0, 0, 11.0), 6.0, 6.4, false, _stone_mat)
	GothicArchBuilder.add_pointed_arch(self, Vector3(0, 0, -11.0), 6.0, 6.4, false, _stone_mat)
	GothicArchBuilder.add_pointed_arch(self, Vector3(-11.0, 0, 0), 6.0, 6.4, true, _stone_mat)
	GothicArchBuilder.add_pointed_arch(self, Vector3( 11.0, 0, 0), 6.0, 6.4, true, _stone_mat)
	for px in [-6.4, 6.4]:
		for pz in [-6.4, 6.4]:
			GothicArchBuilder.add_gothic_column(self, Vector3(px, 0.0, pz), 10.5, _stone_mat, _iron_mat)
	GothicArchBuilder.add_floor_rubble(self, Vector3(-9.0, 0, -9.0), _stone_mat, 5)
	GothicArchBuilder.add_floor_rubble(self, Vector3( 9.0, 0,  9.0), _stone_mat, 5)

	# West Corridor & Room 3: West Crypt
	_build_corridor(Vector3(-14.0, 0, 0), Vector3(6.2, 6.4, 6.0), false)
	_build_room(Vector3(-26, 0, 0), Vector3(18, 8.2, 18), {"E": 6.0, "W": 5.0}, biome["torch"])
	GothicArchBuilder.add_pointed_arch(self, Vector3(-17.0, 0, 0), 6.0, 6.2, true, _stone_mat)
	GothicArchBuilder.add_volumetric_skylight(self, Vector3(-26.0, 8.0, 0.0), Color(0.32, 0.96, 0.65))
	GothicArchBuilder.add_floor_rubble(self, Vector3(-33.0, 0, 3.5), _stone_mat, 6)

	# Secret Cracked Masonry Wall -> Room 6 Hidden Mythic Relic Chamber
	var secret_wall := SecretWall3D.new()
	add_child(secret_wall)
	secret_wall.global_position = Vector3(-35.0, 3.0, 0.0)
	secret_wall.setup(Vector3(1.1, 6.0, 5.2))

	_build_room(Vector3(-41, 0, 0), Vector3(11, 6.8, 11), {"E": 5.0}, Color(1.0, 0.76, 0.20))
	var secret_altar := RelicAltar3D.new()
	add_child(secret_altar)
	secret_altar.global_position = Vector3(-42.5, 0.0, 0.0)
	secret_altar.setup(true)
	secret_altar.altar_activated.connect(func(a: RelicAltar3D) -> void: relic_altar_claimed.emit(a))
	_spawn_pickup("quad", Vector3(-39.5, 0.9, 2.5))

	# East Corridor & Room 4: East Rune Vault
	_build_corridor(Vector3(14.0, 0, 0), Vector3(6.2, 6.4, 6.0), false)
	_build_room(Vector3(26, 0, 0), Vector3(18, 8.4, 18), {"W": 6.0}, biome["torch"])
	GothicArchBuilder.add_pointed_arch(self, Vector3(17.0, 0, 0), 6.0, 6.2, true, _stone_mat)
	GothicArchBuilder.add_volumetric_skylight(self, Vector3(26.0, 8.2, 0.0), biome["skylight"])

	# North Corridor & Room 5: Boss Sanctum
	_build_corridor(Vector3(0, 0, -15.0), Vector3(6.0, 6.4, 8.2), true)
	_build_room(Vector3(0, 0, -31), Vector3(24, 12.0, 24), {"S": 6.0}, Color(1.0, 0.34, 0.14))
	GothicArchBuilder.add_pointed_arch(self, Vector3(0, 0, -19.0), 6.0, 6.4, false, _stone_mat)
	GothicArchBuilder.add_volumetric_skylight(self, Vector3(0, 11.8, -32.0), Color(1.0, 0.42, 0.18))
	for px in [-7.6, 7.6]:
		for pz in [-24.5, -37.5]:
			GothicArchBuilder.add_gothic_column(self, Vector3(px, 0.0, pz), 12.0, _stone_mat, _iron_mat)

	# Drifting Atmospheric Cathedral Dust Motes
	_add_ambient_dust_motes(Vector3(0.0, 4.5, 0.0), Vector3(20.0, 4.0, 20.0), biome["skylight"])

	# =========================================================================
	# 2. WIRE THE 2 MAIN BOSS SEALS + IN-WORLD PUZZLES
	# =========================================================================
	boss_gate = DungeonDoor3D.new()
	add_child(boss_gate)
	boss_gate.global_position = Vector3(0.0, 3.2, -18.5)
	boss_gate.setup("boss_gate", "BOSS SANCTUM GATE", 2, 5.8, 6.2)
	boss_gate.door_opened.connect(func(_id: String) -> void: boss_gate_opened.emit())

	var pedestal := CorePedestal3D.new()
	add_child(pedestal)
	pedestal.global_position = Vector3(-4.2, 0.0, -10.2)
	pedestal.core_socketed.connect(_on_core_socketed)

	var soul_core := SoulCore3D.new()
	add_child(soul_core)
	soul_core.global_position = Vector3(-28.5, 1.35, 0.0)

	rune_sequence = [0, 1, 2]
	for i in range(2, 0, -1):
		var j: int = RunState.run_rng.randi_range(0, i)
		var tmp: int = rune_sequence[i]
		rune_sequence[i] = rune_sequence[j]
		rune_sequence[j] = tmp

	var seq_names: PackedStringArray = []
	for idx in rune_sequence:
		seq_names.append("%s (%s)" % [str(RUNE_DEFS[idx]["symbol"]), str(RUNE_DEFS[idx]["name"])])

	var hint_tablet := Label3D.new()
	hint_tablet.text = "ARCANE RUNE SEAL\nSTRIKE IN ORDER:\n" + "  →  ".join(seq_names)
	hint_tablet.position = Vector3(34.2, 4.2, 0.0)
	hint_tablet.rotation_degrees.y = -90.0
	hint_tablet.font_size = 44
	hint_tablet.outline_size = 12
	hint_tablet.modulate = Color(1.0, 0.84, 0.42)
	add_child(hint_tablet)

	var switch_positions: Array[Vector3] = [
		Vector3(24.0, 0.0, -6.2),
		Vector3(31.0, 0.0,  0.0),
		Vector3(24.0, 0.0,  6.2),
	]
	for i in range(3):
		var sw := RuneSwitch3D.new()
		add_child(sw)
		sw.global_position = switch_positions[i]
		sw.setup(i, str(RUNE_DEFS[i]["symbol"]), RUNE_DEFS[i]["color"])
		sw.activated.connect(_on_rune_switch_activated)
		_rune_switches.append(sw)

	var vault_altar := RelicAltar3D.new()
	add_child(vault_altar)
	vault_altar.global_position = Vector3(26.0, 0.0, -7.2)
	vault_altar.setup(false)
	vault_altar.altar_activated.connect(func(a: RelicAltar3D) -> void: relic_altar_claimed.emit(a))

	exit_portal = ExitPortal3D.new()
	add_child(exit_portal)
	exit_portal.global_position = Vector3(0.0, 0.0, -40.5)
	exit_portal.descend_requested.connect(func() -> void: descend_requested.emit())

	var entry_sign := Label3D.new()
	entry_sign.text = "FLOOR %d — %s\nUNSEAL THE NORTH BOSS GATE:\n◄ WEST CRYPT: CARRY SOUL CORE   |   EAST VAULT: SOLVE RUNE SEAL ►" % [floor_num, current_arena_name]
	entry_sign.position = Vector3(0.0, 4.6, 18.3)
	entry_sign.font_size = 36
	entry_sign.outline_size = 10
	entry_sign.modulate = Color(0.98, 0.80, 0.45)
	add_child(entry_sign)

	_spawn_pickup("health", Vector3(-8.5, 0.9, 8.5))
	_spawn_pickup("armor", Vector3(8.5, 0.9, -8.5))
	_spawn_pickup("health", Vector3(-22.0, 0.9, 6.5))
	_spawn_pickup("armor", Vector3(22.0, 0.9, -6.5))
	var pad := JumpPad3D.new()
	add_child(pad)
	pad.global_position = Vector3(0.0, 0.0, 0.0)

	# =========================================================================
	# 3. FULL FORWARD+ AAA RENDERING STACK (VOLUMETRIC FOG + SSR + SSIL + SDFGI + ACES)
	# =========================================================================
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = biome["fog"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = biome["ambient"]
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.28
	env.glow_hdr_threshold = 0.92
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.9
	env.ssil_enabled = true
	env.ssil_intensity = 1.1
	env.sdfgi_enabled = true
	env.sdfgi_use_occlusion = true
	env.sdfgi_bounce_feedback = 0.45
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.022
	env.volumetric_fog_albedo = (biome["fog"] as Color).lightened(0.35)
	env.volumetric_fog_anisotropy = 0.65
	env.volumetric_fog_gi_inject = 0.85
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.12
	env_node.environment = env
	add_child(env_node)

	player_spawns = [
		Vector3(0.0, 1.2, 26.5),
		Vector3(-2.5, 1.2, 26.5),
		Vector3(2.5, 1.2, 26.5),
		Vector3(0.0, 1.2, 24.5),
	]
	boss_spawn_pos = Vector3(0.0, 1.0, -33.0)
	room_encounters = [
		{"pos": Vector3(-3.5, 1.0, -2.0), "type": "imp"},
		{"pos": Vector3(3.5, 1.0, -2.5),  "type": "imp"},
		{"pos": Vector3(0.0, 1.0, -6.5),  "type": "death_knight"},
		{"pos": Vector3(0.0, 3.0, 2.0),   "type": "cacodemon"},
		{"pos": Vector3(-24.0, 1.0, -4.5), "type": "shambler"},
		{"pos": Vector3(-28.0, 1.0, 4.5),  "type": "imp"},
		{"pos": Vector3(-22.0, 3.0, 0.0),  "type": "cacodemon"},
		{"pos": Vector3(23.0, 1.0, -3.0), "type": "death_knight"},
		{"pos": Vector3(28.0, 1.0, 4.5),  "type": "imp"},
		{"pos": Vector3(27.0, 1.0, -4.5), "type": "shambler"},
	]
	enemy_spawns = [
		Vector3(0, 1, -4), Vector3(-25, 1, 0), Vector3(25, 1, 0), Vector3(0, 1, -31)
	]

	_emit_objective()
	return {
		"name": current_arena_name,
		"player_spawns": player_spawns,
		"enemy_spawns": enemy_spawns,
		"room_encounters": room_encounters,
		"boss_spawn": boss_spawn_pos,
	}


func _on_rune_switch_activated(sw: RuneSwitch3D, idx: int) -> void:
	if rune_puzzle_solved:
		return
	var expected: int = rune_sequence[rune_progress]
	if idx == expected:
		sw.set_lit(true)
		rune_progress += 1
		AudioSynth.play("pickup")
		if rune_progress >= rune_sequence.size():
			rune_puzzle_solved = true
			if boss_gate:
				boss_gate.unlock_one("EAST RUNE SEAL BROKEN!")
			_emit_objective()
		else:
			RunState.trigger_callout("RUNE %d/3 LIT!" % rune_progress)
	else:
		rune_progress = 0
		for s in _rune_switches:
			s.set_lit(false)
		AudioSynth.play("hurt")
		RunState.trigger_callout("WRONG RUNE ORDER — SEQUENCE RESET!")


func _on_core_socketed(_pedestal: CorePedestal3D) -> void:
	if core_puzzle_solved:
		return
	core_puzzle_solved = true
	if boss_gate:
		boss_gate.unlock_one("WEST SOUL CONDUIT POWERED!")
	_emit_objective()


func activate_exit_portal() -> void:
	if exit_portal:
		exit_portal.activate()
		puzzle_objective_changed.emit("OBJECTIVE: STEP THROUGH THE DESCENT PORTAL TO NEXT FLOOR")


func _emit_objective() -> void:
	if rune_puzzle_solved and core_puzzle_solved:
		puzzle_objective_changed.emit("OBJECTIVE: ENTER NORTH BOSS SANCTUM & SLAY THE DEMON LORD")
	else:
		var tasks: PackedStringArray = []
		if not core_puzzle_solved:
			tasks.append("[WEST] Carry Soul Core to Boss Gate")
		if not rune_puzzle_solved:
			tasks.append("[EAST] Solve 3-Rune Seal")
		puzzle_objective_changed.emit("UNSEAL BOSS GATE: " + "  |  ".join(tasks))


func _build_room(center: Vector3, sz: Vector3, openings: Dictionary, torch_col: Color) -> void:
	var hx: float = sz.x * 0.5
	var hz: float = sz.z * 0.5
	var h: float = sz.y
	_add_box(Vector3(center.x, -0.5, center.z), Vector3(sz.x, 1.0, sz.z), _floor_mat)
	_add_box(Vector3(center.x, h + 0.5, center.z), Vector3(sz.x, 1.0, sz.z), _ceiling_mat)

	_build_wall_z(center.x, center.z - hz, sz.x, h, float(openings.get("N", 0.0)))
	_build_wall_z(center.x, center.z + hz, sz.x, h, float(openings.get("S", 0.0)))
	_build_wall_x(center.x - hx, center.z, sz.z, h, float(openings.get("W", 0.0)))
	_build_wall_x(center.x + hx, center.z, sz.z, h, float(openings.get("E", 0.0)))

	GothicArchBuilder.add_wall_buttresses(self, center, sz, _stone_mat, _iron_mat)

	# Hanging animated fire braziers suspended on chains from the vaulted ceiling
	for ox in [-hx + 2.6, hx - 2.6]:
		for oz in [-hz + 2.6, hz - 2.6]:
			var cast_sh: bool = _torch_lights.size() < 8
			var light: OmniLight3D = GothicArchBuilder.add_hanging_brazier(
				self, Vector3(center.x + ox, minf(4.6, h - 2.2), center.z + oz), h, torch_col, _iron_mat, cast_sh
			)
			_torch_lights.append(light)


func _add_ambient_dust_motes(center: Vector3, extents: Vector3, col: Color) -> void:
	var dust := GPUParticles3D.new()
	dust.position = center
	dust.amount = 70
	dust.lifetime = 6.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents * 0.5
	pm.gravity = Vector3(0.0, -0.06, 0.0)
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.22
	pm.scale_min = 0.025
	pm.scale_max = 0.055
	dust.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.albedo_color = Color(col.r, col.g, col.b, 0.45)
	q.material = qm
	dust.draw_pass_1 = q
	add_child(dust)


func _build_wall_z(cx: float, z: float, width: float, height: float, gap: float) -> void:
	if gap <= 0.1:
		_add_box(Vector3(cx, height * 0.5, z), Vector3(width, height, 1.0), _stone_mat)
		return
	var side_w: float = maxf(0.5, (width - gap) * 0.5)
	_add_box(Vector3(cx - gap * 0.5 - side_w * 0.5, height * 0.5, z), Vector3(side_w, height, 1.0), _stone_mat)
	_add_box(Vector3(cx + gap * 0.5 + side_w * 0.5, height * 0.5, z), Vector3(side_w, height, 1.0), _stone_mat)
	var lintel_h: float = maxf(0.5, height - 6.0)
	_add_box(Vector3(cx, 6.0 + lintel_h * 0.5, z), Vector3(gap, lintel_h, 1.0), _stone_mat)


func _build_wall_x(x: float, cz: float, depth: float, height: float, gap: float) -> void:
	if gap <= 0.1:
		_add_box(Vector3(x, height * 0.5, cz), Vector3(1.0, height, depth), _stone_mat)
		return
	var side_d: float = maxf(0.5, (depth - gap) * 0.5)
	_add_box(Vector3(x, height * 0.5, cz - gap * 0.5 - side_d * 0.5), Vector3(1.0, height, side_d), _stone_mat)
	_add_box(Vector3(x, height * 0.5, cz + gap * 0.5 + side_d * 0.5), Vector3(1.0, height, side_d), _stone_mat)
	var lintel_h: float = maxf(0.5, height - 6.0)
	_add_box(Vector3(x, 6.0 + lintel_h * 0.5, cz), Vector3(1.0, lintel_h, gap), _stone_mat)


func _build_corridor(center: Vector3, sz: Vector3, north_south: bool) -> void:
	_add_box(Vector3(center.x, -0.5, center.z), Vector3(sz.x, 1.0, sz.z), _floor_mat)
	_add_box(Vector3(center.x, sz.y + 0.5, center.z), Vector3(sz.x, 1.0, sz.z), _ceiling_mat)
	if north_south:
		_add_box(Vector3(center.x - sz.x * 0.5, sz.y * 0.5, center.z), Vector3(1.0, sz.y, sz.z), _stone_mat)
		_add_box(Vector3(center.x + sz.x * 0.5, sz.y * 0.5, center.z), Vector3(1.0, sz.y, sz.z), _stone_mat)
	else:
		_add_box(Vector3(center.x, sz.y * 0.5, center.z - sz.z * 0.5), Vector3(sz.x, sz.y, 1.0), _stone_mat)
		_add_box(Vector3(center.x, sz.y * 0.5, center.z + sz.z * 0.5), Vector3(sz.x, sz.y, 1.0), _stone_mat)


func _add_box(pos: Vector3, sz: Vector3, mat: Material) -> void:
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
