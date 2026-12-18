class_name WaveDirector
extends Node
## Host-authoritative Sector & Wave Director with 1-4 player co-op scaling,
## Mini-Boss encounters (Dreadnought / Void Stalker) on Sectors 2/4/5+,
## Warden-09 Titan Boss every 3rd sector, and between-sector Roguelite Relic Draft triggers.

signal wave_status_changed(remaining_hostiles: int)
signal boss_status_changed(active: bool, hp: float, max_hp: float, boss_label: String)
signal sector_cleared(sector_num: int, choices: Array[Dictionary])

const ENEMY_SCENE: PackedScene = preload("res://scenes/Enemy.tscn")

var arena_gen: ArenaGenerator
var combat_root: Node3D
var pending_spawns: int = 0
var spawn_timer: float = 0.0
var clear_delay: float = 0.0
var active_enemies: Array[EnemyBase] = []
var awaiting_draft: bool = false


func setup(p_arena_gen: ArenaGenerator, p_combat_root: Node3D) -> void:
	arena_gen = p_arena_gen
	combat_root = p_combat_root


func start_sector(sector_num: int) -> Dictionary:
	awaiting_draft = false
	clear_delay = 0.0
	for e in active_enemies:
		if is_instance_valid(e):
			e.queue_free()
	active_enemies.clear()

	var info: Dictionary = arena_gen.build_sector(sector_num)
	RunState.set_sector(sector_num, str(info["name"]))

	var squad_size: int = maxi(1, SteamNet.players.size())
	pending_spawns = 5 + sector_num * 3 + (squad_size - 1) * 2
	spawn_timer = 0.4

	if sector_num % 3 == 0:
		_spawn_enemy("boss", sector_num, squad_size)
		AudioSynth.play("miniboss")
		RunState.trigger_callout("BOSS SECTOR %d: WARDEN-09" % sector_num)
	elif sector_num >= 2:
		var mb_type: String = "dreadnought" if (sector_num % 2 == 0) else "stalker"
		_spawn_enemy(mb_type, sector_num, squad_size)
		AudioSynth.play("miniboss")
		var mb_label: String = str(EnemyBase.ARCHETYPES[mb_type]["label"])
		RunState.trigger_callout("MINI-BOSS: %s" % mb_label)
	else:
		boss_status_changed.emit(false, 0.0, 1.0, "")
		RunState.trigger_callout("SECTOR %d // %s" % [sector_num, str(info["name"])])

	for _i in range(mini(3, pending_spawns)):
		_spawn_random_enemy(sector_num, squad_size)
		pending_spawns -= 1

	_emit_wave_status()
	return info


func _process(delta: float) -> void:
	if not RunState.in_run or awaiting_draft or not SteamNet.is_host():
		return

	active_enemies = active_enemies.filter(func(e: EnemyBase) -> bool: return is_instance_valid(e))

	if pending_spawns > 0:
		spawn_timer -= delta
		if spawn_timer <= 0.0 and active_enemies.size() < 10:
			_spawn_random_enemy(RunState.sector, maxi(1, SteamNet.players.size()))
			pending_spawns -= 1
			spawn_timer = maxf(0.75, 2.0 - float(RunState.sector) * 0.14)
			_emit_wave_status()
	elif active_enemies.is_empty():
		clear_delay += delta
		if clear_delay >= 1.1:
			awaiting_draft = true
			var choices: Array[Dictionary] = RelicDB.roll_draft(3, RunState.run_rng)
			sector_cleared.emit(RunState.sector, choices)


func _spawn_random_enemy(sector: int, squad_size: int) -> void:
	var r: float = RunState.run_rng.randf()
	var kind: String = "imp"
	if sector >= 2 and r > 0.72:
		kind = "brute"
	elif r > 0.48:
		kind = "drone"
	elif r > 0.24:
		kind = "trooper"
	_spawn_enemy(kind, sector, squad_size)


func _spawn_enemy(kind: String, sector: int, squad_size: int) -> EnemyBase:
	var enemy: EnemyBase = ENEMY_SCENE.instantiate() as EnemyBase
	enemy.configure(kind, sector, squad_size)
	combat_root.add_child(enemy)

	var spawns: Array[Vector3] = arena_gen.enemy_spawns
	var pos: Vector3 = spawns[RunState.run_rng.randi() % spawns.size()] if not spawns.is_empty() else Vector3(0.0, 1.0, -14.0)
	enemy.global_position = pos + Vector3(RunState.run_rng.randf_range(-1.2, 1.2), 0.0, RunState.run_rng.randf_range(-1.2, 1.2))

	enemy.died.connect(_on_enemy_died)
	if enemy.is_boss_tier:
		var lbl: String = str(EnemyBase.ARCHETYPES[kind]["label"])
		enemy.boss_hp_changed.connect(func(cur: float, mx: float) -> void: boss_status_changed.emit(cur > 0.0, cur, mx, lbl))
		boss_status_changed.emit(true, enemy.hp, enemy.max_hp, lbl)
	active_enemies.append(enemy)
	return enemy


func _on_enemy_died(enemy: EnemyBase, is_boss_tier: bool, _score_val: int) -> void:
	active_enemies.erase(enemy)
	if is_boss_tier:
		boss_status_changed.emit(false, 0.0, 1.0, "")
	_emit_wave_status()


func _emit_wave_status() -> void:
	wave_status_changed.emit(active_enemies.size() + pending_spawns)
