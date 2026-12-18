extends Node
## Authoritative run state, Daily Seeded Run RNG, Synergy Set activation, combo tracking & Steam Achievements.

signal score_changed(score: int, kills: int, combo: int)
signal sector_changed(sector: int, arena_name: String)
signal callout_triggered(text: String)
signal relics_changed(owned_ids: Array[String])
signal synergy_unlocked(tag: String, set_name: String)
signal run_over(summary: Dictionary)

var in_run: bool = false
var is_daily_run: bool = false
var daily_seed_label: String = ""
var run_rng: RandomNumberGenerator = RandomNumberGenerator.new()

var sector: int = 1
var arena_name: String = "FOUNDRY GRID"
var score: int = 0
var kills: int = 0
var bosses_slain: int = 0
var combo: int = 0
var combo_timer: float = 0.0
var retro_shader_enabled: bool = false
var screen_shake_enabled: bool = true
var gyro_aim_enabled: bool = false
var mouse_sensitivity: float = 0.0024
var base_fov: float = 95.0

var owned_relic_ids: Array[String] = []
var active_synergies: Array[String] = []
var mods: Dictionary = {}


func _ready() -> void:
	_load_user_settings()
	reset_run(false)


func _load_user_settings() -> void:
	var s: Dictionary = SaveManager.get_settings()
	base_fov = float(s.get("fov", 95.0))
	mouse_sensitivity = float(s.get("sensitivity", 0.0024))
	retro_shader_enabled = bool(s.get("retro_shader", false))
	screen_shake_enabled = bool(s.get("screen_shake", true))
	gyro_aim_enabled = bool(s.get("gyro_aim", false))


func apply_setting(key: String, value: Variant) -> void:
	SaveManager.update_setting(key, value)
	match key:
		"fov":
			base_fov = float(value)
		"sensitivity":
			mouse_sensitivity = float(value)
		"retro_shader":
			retro_shader_enabled = bool(value)
		"screen_shake":
			screen_shake_enabled = bool(value)
		"gyro_aim":
			gyro_aim_enabled = bool(value)
		"sfx_volume":
			AudioSynth.set_sfx_volume(float(value))
		"music_volume":
			AudioSynth.set_music_volume(float(value))
			AudioSynth.set_music_playing(in_run and float(value) > 0.01)


func _process(delta: float) -> void:
	if not in_run:
		return
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo = 0
			score_changed.emit(score, kills, combo)


func get_today_daily_key() -> String:
	var dt: Dictionary = Time.get_date_dict_from_system(true)
	return "%04d-%02d-%02d" % [int(dt["year"]), int(dt["month"]), int(dt["day"])]


func reset_run(daily_mode: bool = false) -> void:
	in_run = false
	is_daily_run = daily_mode
	sector = 1
	arena_name = "FOUNDRY GRID"
	score = 0
	kills = 0
	bosses_slain = 0
	combo = 0
	combo_timer = 0.0
	owned_relic_ids.clear()
	active_synergies.clear()
	SaveManager.clear_pending_achievements()

	run_rng = RandomNumberGenerator.new()
	if daily_mode:
		daily_seed_label = get_today_daily_key()
		run_rng.seed = hash("IRON_BREACH_DAILY_" + daily_seed_label)
	else:
		daily_seed_label = ""
		run_rng.randomize()

	_recompute_mods()
	score_changed.emit(score, kills, combo)
	relics_changed.emit(owned_relic_ids)


func _recompute_mods() -> void:
	var bonuses: Dictionary = SaveManager.get_meta_bonuses()
	mods = RelicDB.build_base_mods(bonuses)
	for rid in owned_relic_ids:
		RelicDB.apply_relic(rid, mods)
	var new_syns: Array[String] = RelicDB.get_active_synergies(owned_relic_ids)
	RelicDB.apply_synergy_bonuses(new_syns, mods)

	for s in new_syns:
		if not active_synergies.has(s):
			var sname: String = str(RelicDB.SYNERGY_SETS[s]["name"])
			trigger_callout("SYNERGY ONLINE: %s!" % sname)
			synergy_unlocked.emit(s, sname)
			SaveManager.unlock_achievement("ACH_SYNERGY_ONLINE")
	active_synergies = new_syns


func register_kill(base_points: int, is_boss: bool = false) -> void:
	kills += 1
	combo += 1
	combo_timer = 4.0
	var mult: float = 1.0 + minf(float(combo), 12.0) * 0.15
	score += int(round(float(base_points) * mult))
	score_changed.emit(score, kills, combo)

	if kills == 1:
		SaveManager.unlock_achievement("ACH_FIRST_BLOOD")

	if is_boss:
		bosses_slain += 1
		trigger_callout("TITAN DESTROYED!")
		SaveManager.unlock_achievement("ACH_SLAY_WARDEN")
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
		SaveManager.unlock_achievement("ACH_GODLIKE_STREAK")


func trigger_callout(text: String) -> void:
	callout_triggered.emit(text)


func add_relic(relic_id: String) -> Dictionary:
	var def: Dictionary = RelicDB.get_relic(relic_id)
	if def.is_empty():
		return {}
	owned_relic_ids.append(relic_id)
	_recompute_mods()
	relics_changed.emit(owned_relic_ids)
	if owned_relic_ids.size() >= 5:
		SaveManager.unlock_achievement("ACH_BUILD_MASTER")
	return def


func set_sector(new_sector: int, new_arena_name: String) -> void:
	sector = new_sector
	arena_name = new_arena_name
	sector_changed.emit(sector, arena_name)
	if sector >= 5:
		SaveManager.unlock_achievement("ACH_SECTOR_5")
	var tag: String = " [DAILY]" if is_daily_run else ""
	SteamNet.set_rich_presence("status", "Sector %d — %s%s" % [sector, arena_name, tag])


func finish_run(victory: bool = false) -> void:
	if not in_run and score == 0 and kills == 0:
		return
	in_run = false
	var payout: Dictionary = SaveManager.record_run_end(
		sector, score, kills, bosses_slain, is_daily_run, daily_seed_label
	)
	var summary := {
		"victory": victory,
		"is_daily": is_daily_run,
		"daily_key": daily_seed_label,
		"sector": sector,
		"score": score,
		"kills": kills,
		"bosses_slain": bosses_slain,
		"relic_count": owned_relic_ids.size(),
		"synergies": active_synergies.duplicate(),
		"earned_scrap": int(payout["earned_scrap"]),
		"total_scrap": int(payout["total_scrap"]),
		"is_new_high": bool(payout["is_new_high"]),
		"high_score": int(payout["high_score"]),
		"new_achievements": payout["new_achievements"],
	}
	run_over.emit(summary)
