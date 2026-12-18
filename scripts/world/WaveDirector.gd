class_name WaveDirector
extends Node
## Dungeon Encounter Director — populates multi-room Gothic Catacombs with room guardians
## (Hell Imps, Quake Shamblers, Death Knights, Cacodemons), awakens the Boss Sanctum Demon Lord
## once the 2 Dungeon Puzzles unseal the Boss Gate, and opens the Descent Portal upon Boss death!

signal wave_status_changed(remaining_hostiles: int)
signal boss_status_changed(active: bool, hp: float, max_hp: float, boss_label: String)

const ENEMY_SCENE: PackedScene = preload("res://scenes/Enemy.tscn")

var arena_gen: ArenaGenerator
var combat_root: Node3D
var active_enemies: Array[EnemyBase] = []
var boss_spawned: bool = false
var _boss_pos: Vector3 = Vector3(0.0, 1.0, -33.0)


func setup(p_arena_gen: ArenaGenerator, p_combat_root: Node3D) -> void:
	arena_gen = p_arena_gen
	combat_root = p_combat_root
	if not arena_gen.boss_gate_opened.is_connected(_on_boss_gate_opened):
		arena_gen.boss_gate_opened.connect(_on_boss_gate_opened)


func start_sector(floor_num: int) -> Dictionary:
	boss_spawned = false
	for e in active_enemies:
		if is_instance_valid(e):
			e.queue_free()
	active_enemies.clear()

	var info: Dictionary = arena_gen.build_sector(floor_num)
	RunState.set_sector(floor_num, str(info["name"]))
	_boss_pos = info.get("boss_spawn", Vector3(0.0, 1.0, -33.0))

	var squad_size: int = maxi(1, SteamNet.players.size())
	var encounters: Array = info.get("room_encounters", [])
	for enc in encounters:
		_spawn_enemy(str(enc["type"]), enc["pos"], floor_num, squad_size, false)

	boss_status_changed.emit(false, 0.0, 1.0, "")
	RunState.trigger_callout("FLOOR %d // %s" % [floor_num, str(info["name"])])
	_emit_status()
	return info


func _on_boss_gate_opened() -> void:
	if boss_spawned or not SteamNet.is_host():
		return
	boss_spawned = true
	var squad_size: int = maxi(1, SteamNet.players.size())
	var boss: EnemyBase = _spawn_enemy("boss", _boss_pos, RunState.sector, squad_size, true)
	AudioSynth.play("miniboss")
	RunState.trigger_callout("SANCTUM UNSEALED — SLAY THE ARCH-WARDEN!")
	var lbl: String = str(EnemyBase.ARCHETYPES["boss"]["label"])
	boss_status_changed.emit(true, boss.hp, boss.max_hp, lbl)
	_emit_status()


func _spawn_enemy(kind: String, pos: Vector3, floor_num: int, squad_size: int, immediate_aggro: bool) -> EnemyBase:
	var enemy: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	enemy.configure(kind, floor_num, squad_size)
	enemy.aggroed = immediate_aggro
	combat_root.add_child(enemy)
	enemy.global_position = pos

	enemy.died.connect(_on_enemy_died)
	if enemy.is_boss_tier:
		var lbl: String = str(EnemyBase.ARCHETYPES[kind]["label"])
		enemy.boss_hp_changed.connect(func(cur: float, mx: float) -> void: boss_status_changed.emit(cur > 0.0, cur, mx, lbl))
	active_enemies.append(enemy)
	return enemy


func _on_enemy_died(enemy: EnemyBase, is_boss_tier: bool, _score_val: int) -> void:
	active_enemies.erase(enemy)
	if is_boss_tier:
		boss_status_changed.emit(false, 0.0, 1.0, "")
		arena_gen.activate_exit_portal()
	_emit_status()


func _emit_status() -> void:
	active_enemies = active_enemies.filter(func(e: EnemyBase) -> bool: return is_instance_valid(e))
	wave_status_changed.emit(active_enemies.size())
