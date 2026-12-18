extends Node3D
## Root Game Orchestrator for IRON BREACH — Modern PBR Gothic-Demon Dungeon Crawler FPS.
## Connects Multi-Room Procedural Dungeons, Puzzles (Rune Seals, Soul Cores, Secret Walls),
## Physical Relic Shrines, Descent Portals, Steam P2P/LAN Co-op, Armory, Settings, and Music.

const PLAYER_SCENE: PackedScene = preload("res://scenes/Player.tscn")

@onready var arena_gen: ArenaGenerator = $ArenaGenerator
@onready var combat_root: Node3D = $CombatRoot
@onready var wave_director: WaveDirector = $WaveDirector
@onready var retro_overlay: ColorRect = $RetroPostLayer/RetroPass
@onready var main_menu: MainMenu = $UILayer/MainMenu
@onready var armory_ui: ArmoryUI = $UILayer/ArmoryUI
@onready var settings_ui: SettingsUI = $UILayer/SettingsUI
@onready var run_summary_ui: RunSummaryUI = $UILayer/RunSummaryUI
@onready var game_hud: GameHUD = $UILayer/GameHUD
@onready var relic_draft_ui: RelicDraftUI = $UILayer/RelicDraftUI

var _players_by_id: Dictionary = {}
var _local_player: PlayerController = null


func _ready() -> void:
	wave_director.setup(arena_gen, combat_root)
	wave_director.wave_status_changed.connect(game_hud.update_hostiles)
	wave_director.boss_status_changed.connect(game_hud.update_boss)

	arena_gen.puzzle_objective_changed.connect(game_hud.update_objective)
	arena_gen.relic_altar_claimed.connect(_on_relic_altar_claimed)
	arena_gen.descend_requested.connect(_on_descend_requested)

	main_menu.solo_requested.connect(func() -> void: _start_solo(false))
	main_menu.daily_requested.connect(func() -> void: _start_solo(true))
	main_menu.armory_requested.connect(_open_armory)
	main_menu.settings_requested.connect(_open_settings)
	main_menu.host_coop_requested.connect(func() -> void: SteamNet.host_coop())
	main_menu.join_coop_requested.connect(func(target: String) -> void: SteamNet.join_coop(target))
	main_menu.launch_lobby_requested.connect(_on_launch_lobby_requested)
	main_menu.retro_toggled.connect(func(on: bool) -> void:
		RunState.apply_setting("retro_shader", on)
		_apply_retro_shader(on)
	)

	armory_ui.closed.connect(func() -> void: main_menu.visible = true)
	settings_ui.settings_changed.connect(func() -> void: _apply_retro_shader(RunState.retro_shader_enabled))
	settings_ui.closed.connect(_on_settings_closed)

	run_summary_ui.retry_requested.connect(func(daily: bool) -> void: _start_solo(daily))
	run_summary_ui.armory_requested.connect(_open_armory)
	run_summary_ui.menu_requested.connect(func() -> void: main_menu.visible = true)
	relic_draft_ui.relic_picked.connect(_on_relic_picked)

	SteamNet.peer_disconnected_id.connect(_on_peer_left)
	RunState.run_over.connect(_on_run_over)

	game_hud.visible = false
	_apply_retro_shader(RunState.retro_shader_enabled)
	arena_gen.build_sector(1)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and RunState.in_run and not relic_draft_ui.visible:
		if settings_ui.visible:
			settings_ui.visible = false
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		else:
			settings_ui.open()


func _apply_retro_shader(enabled: bool) -> void:
	if retro_overlay and retro_overlay.material is ShaderMaterial:
		(retro_overlay.material as ShaderMaterial).set_shader_parameter("enabled", enabled)


func _open_armory() -> void:
	main_menu.visible = false
	run_summary_ui.visible = false
	armory_ui.open()


func _open_settings() -> void:
	main_menu.visible = false
	settings_ui.open()


func _on_settings_closed() -> void:
	if RunState.in_run:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	else:
		main_menu.visible = true


func _on_solo_requested() -> void:
	_start_solo(false)


func _start_solo(daily: bool) -> void:
	SteamNet.start_solo()
	_rpc_begin_run.rpc(SteamNet.players, daily)


func _on_launch_lobby_requested() -> void:
	if SteamNet.is_host():
		_rpc_begin_run.rpc(SteamNet.players, false)


@rpc("authority", "call_local", "reliable")
func _rpc_begin_run(roster: Dictionary, daily_mode: bool = false) -> void:
	RunState.reset_run(daily_mode)
	RunState.in_run = true
	main_menu.visible = false
	armory_ui.visible = false
	settings_ui.visible = false
	run_summary_ui.visible = false
	game_hud.visible = true
	relic_draft_ui.visible = false

	_clear_combat_entities()
	var info: Dictionary = wave_director.start_sector(1)
	var spawns: Array[Vector3] = info["player_spawns"]

	var idx: int = 0
	for pid_key in roster.keys():
		var pid: int = int(pid_key)
		var p_info: Dictionary = roster[pid_key]
		var spawn_pos: Vector3 = spawns[idx % spawns.size()]
		_spawn_player(pid, str(p_info.get("name", "SLAYER")), spawn_pos)
		idx += 1

	AudioSynth.set_music_playing(true)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _spawn_player(pid: int, p_name: String, pos: Vector3) -> PlayerController:
	var p: PlayerController = PLAYER_SCENE.instantiate() as PlayerController
	p.name = "Player_%d" % pid
	p.peer_id = pid
	p.callsign = p_name
	combat_root.add_child(p)
	p.global_position = pos
	_players_by_id[pid] = p

	if p.is_multiplayer_authority():
		_local_player = p
		p.stats_changed.connect(game_hud.update_vitals)
		p.interact_prompt_changed.connect(game_hud.update_interact_prompt)
		p.weapon_rig.weapon_switched.connect(game_hud.update_weapon)
		p.hitmarker_flash.connect(game_hud.flash_hitmarker)
		p.hurt_flash.connect(func() -> void:
			game_hud.flash_screen(Color(0.88, 0.14, 0.14), 0.36)
			p.add_shake(0.24)
		)
		p.heal_flash.connect(func() -> void: game_hud.flash_screen(Color(0.16, 0.80, 0.36), 0.22))
		p.player_died.connect(_on_player_died)
	return p


func _on_relic_altar_claimed(altar: RelicAltar3D) -> void:
	var title: String = "SECRET MYTHIC RELIC SHRINE — CHOOSE 1" if altar.is_secret_mythic else "ANCIENT RELIC ALTAR — CHOOSE 1"
	var choices: Array[Dictionary] = RelicDB.roll_draft(3, RunState.run_rng)
	relic_draft_ui.open_draft(title, choices)


func _on_relic_picked(relic_id: String) -> void:
	RunState.add_relic(relic_id)
	AudioSynth.play("pickup")
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _on_descend_requested() -> void:
	if SteamNet.is_host():
		_rpc_descend_floor.rpc(RunState.sector + 1)


@rpc("authority", "call_local", "reliable")
func _rpc_descend_floor(next_floor: int) -> void:
	if _local_player and not _local_player.is_dead:
		var heal_amt: float = 30.0 + float(SaveManager.get_meta_bonuses().get("sector_heal_bonus", 0.0))
		_local_player.heal(heal_amt)
	var info: Dictionary = wave_director.start_sector(next_floor)
	var spawns: Array[Vector3] = info["player_spawns"]
	var idx: int = 0
	for p in _players_by_id.values():
		if is_instance_valid(p) and p is PlayerController:
			if p.is_downed:
				p._rpc_complete_revive.rpc()
			p.carried_core = null
			p.global_position = spawns[idx % spawns.size()]
			p.velocity = Vector3.ZERO
			idx += 1
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func _on_player_died(_pid: int) -> void:
	var any_alive: bool = false
	for p in _players_by_id.values():
		if is_instance_valid(p) and p is PlayerController and not p.is_dead and not p.is_downed:
			any_alive = true
			break
	if not any_alive:
		RunState.finish_run(false)


func _on_run_over(summary: Dictionary) -> void:
	AudioSynth.set_music_playing(false)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	game_hud.visible = false
	relic_draft_ui.visible = false
	settings_ui.visible = false
	run_summary_ui.show_summary(summary)


func _on_peer_left(pid: int) -> void:
	if _players_by_id.has(pid):
		var node: Node = _players_by_id[pid]
		if is_instance_valid(node):
			node.queue_free()
		_players_by_id.erase(pid)


func _clear_combat_entities() -> void:
	_players_by_id.clear()
	_local_player = null
	for child in combat_root.get_children():
		child.queue_free()
