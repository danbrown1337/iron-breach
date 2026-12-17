extends Node
## Authoritative run state, relic modifier aggregation, combo tracking, and Steam Achievement hooks.

signal score_changed(score: int, kills: int, combo: int)
signal sector_changed(sector: int, arena_name: String)
signal callout_triggered(text: String)
signal relics_changed(owned_ids: Array[String])
signal run_over(summary: Dictionary)

var in_run: bool = false
var sector: int = 1
var arena_name: String = "FOUNDRY GRID"
var score: int = 0
var kills: int = 0
var combo: int = 0
var combo_timer: float = 0.0
var retro_shader_enabled: bool = true
var mouse_sensitivity: float = 0.0024
var base_fov: float = 95.0

var owned_relic_ids: Array[String] = []
var mods: Dictionary = {}


func _ready() -> void:
	reset_run()


func _process(delta: float) -> void:
	if not in_run:
		return
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo = 0
			score_changed.emit(score, kills, combo)


func reset_run() -> void:
	in_run = false
	sector = 1
	arena_name = "FOUNDRY GRID"
	score = 0
	kills = 0
	combo = 0
	combo_timer = 0.0
	owned_relic_ids.clear()
	mods = {
		"vamp_heal": 0.0,
		"shotgun_pellets": 8,
		"shotgun_dmg": 18.0,
		"arc_level": 0,
		"speed_mult": 1.0,
		"dash_cd_mult": 1.0,
		"jump_boost": 0.0,
		"cryo_level": 0,
		"plasma_rof_mult": 1.0,
		"plasma_pierce": 0,
		"rail_blast": 0,
		"rail_dmg": 120.0,
		"adrenaline_level": 0,
		"max_hp_bonus": 0.0,
		"quad_duration_bonus": 0.0,
	}
	score_changed.emit(score, kills, combo)
	relics_changed.emit(owned_relic_ids)


func register_kill(base_points: int, is_boss: bool = false) -> void:
	kills += 1
	combo += 1
	combo_timer = 4.0
	var mult: float = 1.0 + minf(float(combo), 12.0) * 0.15
	score += int(round(float(base_points) * mult))
	score_changed.emit(score, kills, combo)

	if is_boss:
		trigger_callout("TITAN DESTROYED!")
		SteamNet.unlock_achievement("ACH_SLAY_WARDEN")
	elif combo == 2:
		trigger_callout("DOUBLE KILL")
	elif combo == 3:
		trigger_callout("MULTI KILL")
	elif combo == 5:
		trigger_callout("RAMPAGE!")
	elif combo == 8:
		trigger_callout("UNSTOPPABLE!")
	elif combo == 12:
		trigger_callout("GODLIKE!")
		SteamNet.unlock_achievement("ACH_GODLIKE_STREAK")


func trigger_callout(text: String) -> void:
	callout_triggered.emit(text)


func add_relic(relic_id: String) -> Dictionary:
	var def: Dictionary = RelicDB.get_relic(relic_id)
	if def.is_empty():
		return {}
	owned_relic_ids.append(relic_id)
	RelicDB.apply_relic(relic_id, mods)
	relics_changed.emit(owned_relic_ids)
	if owned_relic_ids.size() >= 5:
		SteamNet.unlock_achievement("ACH_BUILD_MASTER")
	return def


func set_sector(new_sector: int, new_arena_name: String) -> void:
	sector = new_sector
	arena_name = new_arena_name
	sector_changed.emit(sector, arena_name)
	SteamNet.set_rich_presence("status", "Sector %d — %s" % [sector, arena_name])


func finish_run(victory: bool = false) -> void:
	in_run = false
	var summary := {
		"victory": victory,
		"sector": sector,
		"score": score,
		"kills": kills,
		"relic_count": owned_relic_ids.size(),
	}
	run_over.emit(summary)
