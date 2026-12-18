class_name ArenaGenerator
extends Node3D
## Multi-Room Procedural Modern-PBR Gothic-Demon Dungeon Generator.
## Builds 6 interconnected rooms per floor (Entry Vestibule, Central Nave, West Crypt + Secret Chamber,
## East Rune Vault, and Sealed Boss Sanctum) with real Normal/Roughness PBR stone, dynamic shadow-casting
## braziers, 3-Sigil Rune Sequence Puzzle, Soul-Core Delivery Puzzle, Destructible Secret Wall, and Descent Portal!

signal puzzle_objective_changed(text: String)
signal relic_altar_claimed(altar: RelicAltar3D)
signal boss_gate_opened()
signal descend_requested()

const BIOMES: Array[Dictionary] = [
	{
		"name": "IRON CATACOMBS",
		"stone": Color(0.26, 0.25, 0.24),
		"floor": Color(0.16, 0.16, 0.17),
		"accent": Color(0.95, 0.48, 0.14),
		"torch": Color(1.0, 0.62, 0.24),
		"fog": Color(0.055, 0.05, 0.055),
		"ambient": Color(0.24, 0.22, 0.24),
	},
	{
		"name": "SUNKEN OSSUARY",
		"stone": Color(0.21, 0.25, 0.28),
		"floor": Color(0.13, 0.16, 0.19),
		"accent": Color(0.20, 0.82, 0.96),
		"torch": Color(0.32, 0.86, 1.0),
		"fog": Color(0.04, 0.06, 0.08),
		"ambient": Color(0.20, 0.26, 0.30),
	},
	{
		"name": "HELLFORGE SANCTUM",
		"stone": Color(0.26, 0.18, 0.17),
		"floor": Color(0.16, 0.11, 0.11),
		"accent": Color(0.96, 0.22, 0.16),
		"torch": Color(1.0, 0.36, 0.16),
		"fog": Color(0.08, 0.035, 0.035),
		"ambient": Color(0.30, 0.18, 0.16),
	},
]

const RUNE_DEFS: Array[Dictionary] = [
	{"symbol": "I",   "name": "CRIMSON", "color": Color(0.96, 0.22, 0.20)},
	{"symbol": "II",  "name": "AMBER",   "color": Color(0.98, 0.68, 0.14)},
	{"symbol": "III", "name": "AZURE",   "color": Color(0.20, 0.82, 1.0)},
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


func _process(_delta: float) -> void:
	# Subtle realistic torch/brazier flicker across the dungeon
	var t: float = Time.get_ticks_msec() * 0.007
	for i in range(_torch_lights.size()):
		var l: OmniLight3D = _torch_lights[i]
		if is_instance_valid(l):
			l.light_energy = 2.8 + sin(t + float(i) * 1.9) * 0.35 + sin(t * 2.7 + float(i)) * 0.18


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
	_ceiling_mat = PBRMaterialLib.get_gothic_stone((biome["stone"] as Color).darkened(0.35), biome["accent"])

	# =========================================================================
	# 1. CARVE 6 INTERCONNECTED GOTHIC ROOMS + VAULTED CORRIDORS
	# =========================================================================
	# Room 1: Entry Vestibule (center 0, 0, +24 | size 14 x 12)
	_build_room(Vector3(0, 0, 24), Vector3(14, 7.5, 12), {"N": 6.0}, biome["torch"])

	# Corridor: Entry -> Central Nave (z = 18 -> 11)
	_build_corridor(Vector3(0, 0, 14.5), Vector3(6.0, 6.2, 7.2), true)

	# Room 2: Central Nave Cathedral Hub (center 0, 0, 0 | size 22 x 22)
	_build_room(Vector3(0, 0, 0), Vector3(22, 9.5, 22), {"S": 6.0, "W": 6.0, "E": 6.0, "N": 6.0}, biome["torch"])
	# 4 Cathedral Nave Pillars
	for px in [-6.2, 6.2]:
		for pz in [-6.2, 6.2]:
			_add_box(Vector3(px, 4.75, pz), Vector3(2.0, 9.5, 2.0), _stone_mat)

	# West Corridor: Nave -> West Crypt (x = -11 -> -17)
	_build_corridor(Vector3(-14.0, 0, 0), Vector3(6.2, 6.2, 6.0), false)

	# Room 3: West Crypt (Soul Core Shrine + Cracked Secret Wall on West!) (center -26, 0, 0 | size 18 x 18)
	_build_room(Vector3(-26, 0, 0), Vector3(18, 7.8, 18), {"E": 6.0, "W": 5.0}, biome["torch"])

	# Secret Cracked Masonry Wall sealing Room 6 on the West side of West Crypt!
	var secret_wall := SecretWall3D.new()
	add_child(secret_wall)
	secret_wall.global_position = Vector3(-35.0, 3.0, 0.0)
	secret_wall.setup(Vector3(1.1, 6.0, 5.2))

	# Room 6: Hidden Secret Mythic Relic Chamber (center -41, 0, 0 | size 11 x 11)
	_build_room(Vector3(-41, 0, 0), Vector3(11, 6.5, 11), {"E": 5.0}, Color(0.98, 0.76, 0.18))
	var secret_altar := RelicAltar3D.new()
	add_child(secret_altar)
	secret_altar.global_position = Vector3(-42.5, 0.0, 0.0)
	secret_altar.setup(true)
	secret_altar.altar_activated.connect(func(a: RelicAltar3D) -> void: relic_altar_claimed.emit(a))
	_spawn_pickup("quad", Vector3(-39.5, 0.9, 2.5))

	# East Corridor: Nave -> East Rune Vault (x = +11 -> +17)
	_build_corridor(Vector3(14.0, 0, 0), Vector3(6.2, 6.2, 6.0), false)

	# Room 4: East Rune Vault (3-Sigil Rune Sequence Puzzle + Relic Altar!) (center +26, 0, 0 | size 18 x 18)
	_build_room(Vector3(26, 0, 0), Vector3(18, 8.0, 18), {"W": 6.0}, biome["torch"])

	# North Corridor: Nave -> Boss Sanctum (z = -11 -> -19)
	_build_corridor(Vector3(0, 0, -15.0), Vector3(6.0, 6.4, 8.2), true)

	# Room 5: Boss Sanctum (center 0, 0, -31 | size 24 x 24)
	_build_room(Vector3(0, 0, -31), Vector3(24, 11.0, 24), {"S": 6.0}, Color(0.98, 0.34, 0.16))
	for px in [-7.5, 7.5]:
		for pz in [-24.5, -37.5]:
			_add_box(Vector3(px, 5.5, pz), Vector3(2.2, 11.0, 2.2), _stone_mat)

	# =========================================================================
	# 2. WIRE THE 2 MAIN BOSS SEALS + IN-WORLD PUZZLES
	# =========================================================================
	# Massive Sealed Boss Gate blocking Room 5 (requires 2 seals: East Rune + West Core)
	boss_gate = DungeonDoor3D.new()
	add_child(boss_gate)
	boss_gate.global_position = Vector3(0.0, 3.2, -18.5)
	boss_gate.setup("boss_gate", "BOSS SANCTUM GATE", 2, 5.8, 6.2)
	boss_gate.door_opened.connect(func(_id: String) -> void: boss_gate_opened.emit())

	# Conduit Pedestal right beside the Boss Gate (North end of Central Nave)
	var pedestal := CorePedestal3D.new()
	add_child(pedestal)
	pedestal.global_position = Vector3(-4.2, 0.0, -10.2)
	pedestal.core_socketed.connect(_on_core_socketed)

	# Physical Soul Core resting on a pedestal in West Crypt
	var soul_core := SoulCore3D.new()
	add_child(soul_core)
	soul_core.global_position = Vector3(-28.5, 1.35, 0.0)

	# 3-Sigil Rune Sequence Puzzle in East Rune Vault (procedurally shuffled per floor!)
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

	# Physical Relic Altar in Central Nave's East Wing entrance (rewarded upon solving Rune Puzzle)
	var vault_altar := RelicAltar3D.new()
	add_child(vault_altar)
	vault_altar.global_position = Vector3(26.0, 0.0, -7.2)
	vault_altar.setup(false)
	vault_altar.altar_activated.connect(func(a: RelicAltar3D) -> void: relic_altar_claimed.emit(a))

	# Descent Portal at the far North end of the Boss Sanctum
	exit_portal = ExitPortal3D.new()
	add_child(exit_portal)
	exit_portal.global_position = Vector3(0.0, 0.0, -40.5)
	exit_portal.descend_requested.connect(func() -> void: descend_requested.emit())

	# Entry Vestibule Objective Carved Stone
	var entry_sign := Label3D.new()
	entry_sign.text = "FLOOR %d — %s\nUNSEAL THE NORTH BOSS GATE:\n◄ WEST CRYPT: CARRY SOUL CORE   |   EAST VAULT: SOLVE RUNE SEAL ►" % [floor_num, current_arena_name]
	entry_sign.position = Vector3(0.0, 4.2, 18.2)
	entry_sign.font_size = 36
	entry_sign.outline_size = 10
	entry_sign.modulate = Color(0.98, 0.80, 0.45)
	add_child(entry_sign)

	# Pickups & Jump Pad in Central Nave
	_spawn_pickup("health", Vector3(-8.5, 0.9, 8.5))
	_spawn_pickup("armor", Vector3(8.5, 0.9, -8.5))
	_spawn_pickup("health", Vector3(-22.0, 0.9, 6.5))
	_spawn_pickup("armor", Vector3(22.0, 0.9, -6.5))
	var pad := JumpPad3D.new()
	add_child(pad)
	pad.global_position = Vector3(0.0, 0.0, 0.0)

	# =========================================================================
	# 3. MODERN FORWARD+ ATMOSPHERE (ACES FILMIC + HDR BLOOM + SSAO + FOG)
	# =========================================================================
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = biome["fog"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = biome["ambient"]
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.75
	env.glow_bloom = 0.25
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.6
	env.fog_enabled = true
	env.fog_light_color = biome["fog"]
	env.fog_density = 0.015
	env_node.environment = env
	add_child(env_node)

	# Spawns per Dungeon Room (NOT infinite waves in a single box!)
	player_spawns = [
		Vector3(0.0, 1.2, 26.5),
		Vector3(-2.5, 1.2, 26.5),
		Vector3(2.5, 1.2, 26.5),
		Vector3(0.0, 1.2, 24.5),
	]
	boss_spawn_pos = Vector3(0.0, 1.0, -33.0)
	room_encounters = [
		# Central Nave patrol
		{"pos": Vector3(-3.5, 1.0, -2.0), "type": "imp"},
		{"pos": Vector3(3.5, 1.0, -2.5),  "type": "imp"},
		{"pos": Vector3(0.0, 1.0, -6.5),  "type": "death_knight"},
		{"pos": Vector3(0.0, 3.0, 2.0),   "type": "cacodemon"},
		# West Crypt guardians (protecting the Soul Core)
		{"pos": Vector3(-24.0, 1.0, -4.5), "type": "shambler"},
		{"pos": Vector3(-28.0, 1.0, 4.5),  "type": "imp"},
		{"pos": Vector3(-22.0, 3.0, 0.0),  "type": "cacodemon"},
		# East Rune Vault guardians (protecting the Rune Sequence)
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
		# Wrong sequence — reset all crystals!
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


# =========================================================================
# ARCHITECTURAL ROOM & CORRIDOR BUILDERS (WITH DOORWAY OPENINGS & TORCHES)
# =========================================================================
func _build_room(center: Vector3, sz: Vector3, openings: Dictionary, torch_col: Color) -> void:
	var hx: float = sz.x * 0.5
	var hz: float = sz.z * 0.5
	var h: float = sz.y
	# Floor & vaulted ceiling
	_add_box(Vector3(center.x, -0.5, center.z), Vector3(sz.x, 1.0, sz.z), _floor_mat)
	_add_box(Vector3(center.x, h + 0.5, center.z), Vector3(sz.x, 1.0, sz.z), _ceiling_mat)

	# 4 walls with doorway cutouts where specified
	_build_wall_z(center.x, center.z - hz, sz.x, h, float(openings.get("N", 0.0)))
	_build_wall_z(center.x, center.z + hz, sz.x, h, float(openings.get("S", 0.0)))
	_build_wall_x(center.x - hx, center.z, sz.z, h, float(openings.get("W", 0.0)))
	_build_wall_x(center.x + hx, center.z, sz.z, h, float(openings.get("E", 0.0)))

	# Flickering Gothic Wall Braziers with real-time PBR lighting!
	for ox in [-hx + 2.2, hx - 2.2]:
		for oz in [-hz + 2.2, hz - 2.2]:
			_add_brazier(Vector3(center.x + ox, 3.8, center.z + oz), torch_col)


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


func _add_brazier(pos: Vector3, col: Color) -> void:
	var bowl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.42
	cm.bottom_radius = 0.22
	cm.height = 0.35
	bowl.mesh = cm
	bowl.material_override = PBRMaterialLib.get_carved_iron(Color(0.14, 0.13, 0.14))
	bowl.position = pos
	add_child(bowl)

	var flame := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.44
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = col
	fmat.emission_enabled = true
	fmat.emission = col
	fmat.emission_energy_multiplier = 4.0
	flame.mesh = sm
	flame.material_override = fmat
	flame.position = pos + Vector3(0.0, 0.28, 0.0)
	add_child(flame)

	var light := OmniLight3D.new()
	light.position = pos + Vector3(0.0, 0.45, 0.0)
	light.light_color = col
	light.light_energy = 2.8
	light.omni_range = 16.0
	light.shadow_enabled = _torch_lights.size() < 8 # Cap shadows to 8 key lights for locked 60+ FPS!
	add_child(light)
	_torch_lights.append(light)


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
