extends Node
## Persistent Meta-Progression, Armory Upgrades, Daily Seed Records & Steam Achievements.
## Saves cleanly to user://iron_breach_save.json (Steam Auto-Cloud ready for PC & Steam Deck).

signal save_updated()
signal achievement_unlocked(ach_id: String, title: String, desc: String)

const SAVE_PATH: String = "user://iron_breach_save.json"

const UPGRADES: Array[Dictionary] = [
	{
		"id": "exo_hull",
		"name": "Exo-Hull Plating",
		"max_rank": 3,
		"base_cost": 80,
		"cost_step": 75,
		"desc": "+15 Starting Max HP per rank.",
	},
	{
		"id": "ceramic_vest",
		"name": "Ceramic Armor Rig",
		"max_rank": 3,
		"base_cost": 70,
		"cost_step": 70,
		"desc": "+20 Starting Armor per rank.",
	},
	{
		"id": "capacitor_banks",
		"name": "Thruster Capacitors",
		"max_rank": 3,
		"base_cost": 90,
		"cost_step": 85,
		"desc": "-10% Dash Cooldown & +5% Run Speed per rank.",
	},
	{
		"id": "kinetic_reserves",
		"name": "Kinetic Overcharge",
		"max_rank": 3,
		"base_cost": 100,
		"cost_step": 95,
		"desc": "+10% Base Damage on all 4 weapons per rank.",
	},
	{
		"id": "scrap_salvager",
		"name": "Scrap Salvager",
		"max_rank": 3,
		"base_cost": 65,
		"cost_step": 65,
		"desc": "+25% Scrap Cores earned at end of every run.",
	},
	{
		"id": "combat_medic",
		"name": "Medic Nanite Core",
		"max_rank": 3,
		"base_cost": 95,
		"cost_step": 90,
		"desc": "-22% Co-op Revive Time & +12 HP healed after each Sector.",
	},
]

const ACHIEVEMENTS: Dictionary = {
	"ACH_FIRST_BLOOD": {"title": "First Breach", "desc": "Slay your first hostile in the arena."},
	"ACH_ROCKET_MAN": {"title": "Quake Alumni", "desc": "Execute a Rocket Jump with the M-12 Launcher."},
	"ACH_SLAY_WARDEN": {"title": "Titan Fall", "desc": "Destroy the Warden-09 Arena Titan Boss."},
	"ACH_GODLIKE_STREAK": {"title": "GODLIKE", "desc": "Reach a 12x combat kill combo streak."},
	"ACH_BUILD_MASTER": {"title": "Broken Build", "desc": "Install 5 Combat Relics in a single run."},
	"ACH_SYNERGY_ONLINE": {"title": "System Synergy", "desc": "Activate a 3-piece Relic Synergy Set Bonus."},
	"ACH_FIELD_MEDIC": {"title": "No Marine Left Behind", "desc": "Revive a downed co-op teammate in combat."},
	"ACH_SECTOR_5": {"title": "Deep Foundry", "desc": "Reach Sector 5 in a single run."},
	"ACH_DAILY_BREACH": {"title": "Daily Operative", "desc": "Complete a Daily Seeded Breach run."},
	"ACH_ARMORY_UPGRADE": {"title": "Locked & Loaded", "desc": "Purchase your first permanent Armory upgrade."},
	"ACH_HIGH_SCORER": {"title": "Arena Legend", "desc": "Score 10,000+ points in a single run."},
	"ACH_CENTURION": {"title": "Iron Centurion", "desc": "Reach 100 career hostile kills."},
}

var data: Dictionary = {}
var _pending_new_achievements: Array[Dictionary] = []


func _ready() -> void:
	load_save()


func _default_data() -> Dictionary:
	return {
		"version": 2,
		"scrap_cores": 120, # Small starter stipend so new players can inspect & try Armory early
		"high_score": 0,
		"best_sector": 0,
		"total_kills": 0,
		"runs_played": 0,
		"bosses_slain": 0,
		"upgrades": {},
		"achievements": {},
		"daily_best": {},
		"settings": {
			"fov": 95.0,
			"sensitivity": 0.0024,
			"sfx_volume": 0.85,
			"music_volume": 0.55,
			"retro_shader": false,
			"screen_shake": true,
			"gyro_aim": false,
		},
	}


func get_settings() -> Dictionary:
	var defaults: Dictionary = _default_data()["settings"]
	var saved: Dictionary = data.get("settings", {})
	var merged: Dictionary = defaults.duplicate()
	for k in saved.keys():
		merged[k] = saved[k]
	return merged


func update_setting(key: String, value: Variant) -> void:
	var s: Dictionary = get_settings()
	s[key] = value
	data["settings"] = s
	write_save()


func load_save() -> void:
	data = _default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		for k in parsed.keys():
			data[k] = parsed[k]


func write_save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	save_updated.emit()


func get_scrap() -> int:
	return int(data.get("scrap_cores", 0))


func get_upgrade_rank(upgrade_id: String) -> int:
	var ups: Dictionary = data.get("upgrades", {})
	return int(ups.get(upgrade_id, 0))


func get_upgrade_def(upgrade_id: String) -> Dictionary:
	for u in UPGRADES:
		if str(u["id"]) == upgrade_id:
			return u
	return {}


func get_upgrade_cost(upgrade_id: String) -> int:
	var def: Dictionary = get_upgrade_def(upgrade_id)
	if def.is_empty():
		return 999999
	var rank: int = get_upgrade_rank(upgrade_id)
	return int(def["base_cost"]) + rank * int(def["cost_step"])


func can_purchase_upgrade(upgrade_id: String) -> bool:
	var def: Dictionary = get_upgrade_def(upgrade_id)
	if def.is_empty():
		return false
	var rank: int = get_upgrade_rank(upgrade_id)
	if rank >= int(def["max_rank"]):
		return false
	return get_scrap() >= get_upgrade_cost(upgrade_id)


func purchase_upgrade(upgrade_id: String) -> bool:
	if not can_purchase_upgrade(upgrade_id):
		return false
	var cost: int = get_upgrade_cost(upgrade_id)
	data["scrap_cores"] = get_scrap() - cost
	var ups: Dictionary = data.get("upgrades", {})
	ups[upgrade_id] = int(ups.get(upgrade_id, 0)) + 1
	data["upgrades"] = ups
	write_save()
	unlock_achievement("ACH_ARMORY_UPGRADE")
	return true


func get_meta_bonuses() -> Dictionary:
	var exo: int = get_upgrade_rank("exo_hull")
	var vest: int = get_upgrade_rank("ceramic_vest")
	var cap: int = get_upgrade_rank("capacitor_banks")
	var kin: int = get_upgrade_rank("kinetic_reserves")
	var salv: int = get_upgrade_rank("scrap_salvager")
	var med: int = get_upgrade_rank("combat_medic")
	return {
		"start_max_hp_bonus": float(exo * 15),
		"start_armor_bonus": float(vest * 20),
		"dash_cd_mult": pow(0.90, float(cap)),
		"speed_mult": 1.0 + float(cap) * 0.05,
		"weapon_dmg_mult": 1.0 + float(kin) * 0.10,
		"scrap_mult": 1.0 + float(salv) * 0.25,
		"revive_speed_mult": 1.0 + float(med) * 0.28,
		"sector_heal_bonus": float(med * 12),
	}


func record_run_end(sector: int, score: int, kills: int, boss_kills: int, is_daily: bool, daily_key: String) -> Dictionary:
	var bonuses: Dictionary = get_meta_bonuses()
	var raw_scrap: float = float(sector * 35 + kills * 3 + boss_kills * 85) + float(score) / 30.0
	var earned_scrap: int = maxi(15, int(round(raw_scrap * float(bonuses["scrap_mult"]))))

	data["scrap_cores"] = get_scrap() + earned_scrap
	data["runs_played"] = int(data.get("runs_played", 0)) + 1
	data["total_kills"] = int(data.get("total_kills", 0)) + kills
	data["bosses_slain"] = int(data.get("bosses_slain", 0)) + boss_kills
	var is_new_high: bool = score > int(data.get("high_score", 0))
	if is_new_high:
		data["high_score"] = score
	if sector > int(data.get("best_sector", 0)):
		data["best_sector"] = sector

	if is_daily and not daily_key.is_empty():
		var daily_map: Dictionary = data.get("daily_best", {})
		if score > int(daily_map.get(daily_key, 0)):
			daily_map[daily_key] = score
		data["daily_best"] = daily_map
		unlock_achievement("ACH_DAILY_BREACH")

	if int(data["total_kills"]) >= 100:
		unlock_achievement("ACH_CENTURION")
	if score >= 10000:
		unlock_achievement("ACH_HIGH_SCORER")

	write_save()
	var unlocked_this_run: Array[Dictionary] = _pending_new_achievements.duplicate()
	_pending_new_achievements.clear()
	return {
		"earned_scrap": earned_scrap,
		"total_scrap": get_scrap(),
		"is_new_high": is_new_high,
		"high_score": int(data["high_score"]),
		"best_sector": int(data["best_sector"]),
		"new_achievements": unlocked_this_run,
	}


func clear_pending_achievements() -> void:
	_pending_new_achievements.clear()


func unlock_achievement(ach_id: String) -> bool:
	if not ACHIEVEMENTS.has(ach_id):
		return false
	var unlocked: Dictionary = data.get("achievements", {})
	if unlocked.get(ach_id, false):
		return false
	unlocked[ach_id] = true
	data["achievements"] = unlocked
	var def: Dictionary = ACHIEVEMENTS[ach_id]
	_pending_new_achievements.append({"id": ach_id, "title": def["title"], "desc": def["desc"]})
	write_save()
	SteamNet.unlock_achievement(ach_id)
	achievement_unlocked.emit(ach_id, str(def["title"]), str(def["desc"]))
	return true


func get_unlocked_achievement_count() -> int:
	var unlocked: Dictionary = data.get("achievements", {})
	return unlocked.size()
