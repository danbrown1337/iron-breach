extends Node
## Data-driven Roguelite Relic Catalog — 25 build-defining relics across 4 Synergy Sets:
## [BALLISTIC], [VOLT], [THERMAL], and [VANGUARD].
## Stacking 3 relics of the same tag unlocks an automatic Synergy Set Bonus!

const SYNERGY_SETS: Dictionary = {
	"BALLISTIC": {
		"name": "LEAD STORM",
		"req": 3,
		"color": Color(0.96, 0.62, 0.04),
		"desc": "3x [BALLISTIC]: +25% fire rate & +20% all weapon damage.",
	},
	"VOLT": {
		"name": "STORM SURGE",
		"req": 3,
		"color": Color(0.22, 0.74, 0.97),
		"desc": "3x [VOLT]: Arc lightning leaps to +2 extra foes & +40% shock dmg.",
	},
	"THERMAL": {
		"name": "MELTDOWN",
		"req": 3,
		"color": Color(0.98, 0.35, 0.12),
		"desc": "3x [THERMAL]: All blasts +35% radius & kills trigger fiery bursts.",
	},
	"VANGUARD": {
		"name": "APEX PROTOCOL",
		"req": 3,
		"color": Color(0.20, 0.85, 0.56),
		"desc": "3x [VANGUARD]: +20% speed, +30 Max HP & kills restore +6 Armor.",
	},
}

const RELICS: Array[Dictionary] = [
	# --- BALLISTIC (7) ---
	{
		"id": "buckshot_overbore", "name": "Buckshot Overbore", "rarity": "STANDARD", "tag": "BALLISTIC",
		"accent": Color(0.96, 0.62, 0.04),
		"desc": "SG-88 Shotgun fires +4 extra pellets with +20% damage.",
	},
	{
		"id": "sawed_choke", "name": "Titanium Choke", "rarity": "STANDARD", "tag": "BALLISTIC",
		"accent": Color(0.92, 0.68, 0.22),
		"desc": "Tightens shotgun spread by 30% and +18% fire rate.",
	},
	{
		"id": "rail_capacitor", "name": "Hyper-Rail Coils", "rarity": "OVERCLOCKED", "tag": "BALLISTIC",
		"accent": Color(0.98, 0.44, 0.52),
		"desc": "Q-9 Railgun deals +35% damage and recovers 22% faster.",
	},
	{
		"id": "executioner_rounds", "name": "Executioner Slugs", "rarity": "OVERCLOCKED", "tag": "BALLISTIC",
		"accent": Color(0.95, 0.30, 0.35),
		"desc": "+45% bonus weapon damage against enemies below 45% HP.",
	},
	{
		"id": "boss_hunter", "name": "Titan-Bane Core", "rarity": "OVERCLOCKED", "tag": "BALLISTIC",
		"accent": Color(0.96, 0.55, 0.14),
		"desc": "+40% weapon damage vs Heavy Brutes & Warden-09 Titan Boss.",
	},
	{
		"id": "glass_cannon", "name": "Glass Cannon Protocol", "rarity": "MYTHIC", "tag": "BALLISTIC",
		"accent": Color(1.0, 0.25, 0.35),
		"desc": "+45% ALL weapon damage, but -20 Max HP (high-risk speedrun core).",
	},
	{
		"id": "rapid_loader", "name": "Autoloader Servos", "rarity": "STANDARD", "tag": "BALLISTIC",
		"accent": Color(0.90, 0.72, 0.32),
		"desc": "+18% fire rate across every weapon in your arsenal.",
	},

	# --- VOLT (6) ---
	{
		"id": "arc_coils", "name": "Arc Coils", "rarity": "MYTHIC", "tag": "VOLT",
		"accent": Color(0.22, 0.74, 0.97),
		"desc": "Every 3rd hit arcs chain lightning to nearby foes for 38 dmg.",
	},
	{
		"id": "overclocked_plasma", "name": "Overclocked Plasma", "rarity": "STANDARD", "tag": "VOLT",
		"accent": Color(0.35, 0.72, 1.0),
		"desc": "Plasma Carbine fires 28% faster and bolts pierce +1 target.",
	},
	{
		"id": "cryo_capacitor", "name": "Cryo Capacitor", "rarity": "OVERCLOCKED", "tag": "VOLT",
		"accent": Color(0.40, 0.91, 0.98),
		"desc": "Weapon hits chill enemies (-45% movement & attack speed).",
	},
	{
		"id": "tesla_dash", "name": "Tesla Dash Surge", "rarity": "OVERCLOCKED", "tag": "VOLT",
		"accent": Color(0.30, 0.84, 1.0),
		"desc": "Dashing zaps all enemies within 6.5m for 55 shock damage.",
	},
	{
		"id": "reactor_overdrive", "name": "Reactor Overdrive", "rarity": "OVERCLOCKED", "tag": "VOLT",
		"accent": Color(0.96, 0.75, 0.15),
		"desc": "Overdrive (Quad) pickups last +5s longer and +15% global dmg.",
	},
	{
		"id": "plasma_velocity", "name": "Superheated Bolts", "rarity": "STANDARD", "tag": "VOLT",
		"accent": Color(0.18, 0.68, 0.95),
		"desc": "+30% Plasma Carbine bolt damage and +25% projectile velocity.",
	},

	# --- THERMAL (6) ---
	{
		"id": "rail_detonator", "name": "Rail Detonator", "rarity": "MYTHIC", "tag": "THERMAL",
		"accent": Color(0.98, 0.45, 0.09),
		"desc": "Railgun impacts detonate a 70-dmg explosive shockwave (+25% dmg).",
	},
	{
		"id": "cluster_warheads", "name": "Cluster Warheads", "rarity": "MYTHIC", "tag": "THERMAL",
		"accent": Color(0.99, 0.42, 0.14),
		"desc": "M-12 Rockets split into 3 explosive bomblets on detonation!",
	},
	{
		"id": "pyroclasm_kills", "name": "Pyroclasm Core", "rarity": "OVERCLOCKED", "tag": "THERMAL",
		"accent": Color(0.96, 0.32, 0.12),
		"desc": "Slain enemies violently explode for 55 area damage.",
	},
	{
		"id": "blast_shields", "name": "Blast Boots", "rarity": "STANDARD", "tag": "THERMAL",
		"accent": Color(0.95, 0.58, 0.18),
		"desc": "Zero Rocket-Jump self-damage & +25% rocket blast impulse.",
	},
	{
		"id": "thermite_payload", "name": "Thermite Warheads", "rarity": "STANDARD", "tag": "THERMAL",
		"accent": Color(0.94, 0.40, 0.10),
		"desc": "M-12 Rocket Launcher +30% splash damage & +25% blast radius.",
	},
	{
		"id": "napalm_shells", "name": "Dragon's Breath", "rarity": "OVERCLOCKED", "tag": "THERMAL",
		"accent": Color(0.98, 0.48, 0.08),
		"desc": "Shotgun blasts deal +25% incendiary bonus dmg & knockback.",
	},

	# --- VANGUARD (6) ---
	{
		"id": "vampiric_core", "name": "Vampiric Core", "rarity": "OVERCLOCKED", "tag": "VANGUARD",
		"accent": Color(0.95, 0.30, 0.35),
		"desc": "Every kill siphons +8 HP directly into your exo-suit.",
	},
	{
		"id": "quake_thrusters", "name": "Quake Thrusters", "rarity": "STANDARD", "tag": "VANGUARD",
		"accent": Color(0.20, 0.83, 0.60),
		"desc": "+16% run speed, -30% Dash cooldown, and +18% jump height.",
	},
	{
		"id": "phantom_double_jump", "name": "Phantom Air-Jets", "rarity": "MYTHIC", "tag": "VANGUARD",
		"accent": Color(0.26, 0.88, 0.72),
		"desc": "Grants +1 extra Mid-Air Double Jump (stackable) & faster air-strafe.",
	},
	{
		"id": "adrenaline_rush", "name": "Adrenaline Rush", "rarity": "OVERCLOCKED", "tag": "VANGUARD",
		"accent": Color(0.99, 0.80, 0.25),
		"desc": "Kills trigger +30% fire rate & speed surge for 3.5 seconds.",
	},
	{
		"id": "titan_plating", "name": "Titan Plating", "rarity": "STANDARD", "tag": "VANGUARD",
		"accent": Color(0.84, 0.83, 0.80),
		"desc": "+35 Max HP, +50 Armor, and restores 40 HP immediately.",
	},
	{
		"id": "squad_tether", "name": "Vanguard Link", "rarity": "OVERCLOCKED", "tag": "VANGUARD",
		"accent": Color(0.32, 0.82, 0.96),
		"desc": "+22% weapon dmg & speed near allies (or +18% solo armor regen).",
	},
]

var _by_id: Dictionary = {}


func _ready() -> void:
	for r in RELICS:
		_by_id[r["id"]] = r


func get_relic(relic_id: String) -> Dictionary:
	return _by_id.get(relic_id, {})


func roll_draft(count: int = 3, rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var pool: Array[Dictionary] = RELICS.duplicate()
	if rng != null:
		# Deterministic Fisher-Yates shuffle for Daily Seeded Runs
		for i in range(pool.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i)
			var tmp: Dictionary = pool[i]
			pool[i] = pool[j]
			pool[j] = tmp
	else:
		pool.shuffle()
	var result: Array[Dictionary] = []
	for i in range(mini(count, pool.size())):
		result.append(pool[i])
	return result


func get_tag_counts(owned_ids: Array[String]) -> Dictionary:
	var counts := {"BALLISTIC": 0, "VOLT": 0, "THERMAL": 0, "VANGUARD": 0}
	for rid in owned_ids:
		var def: Dictionary = get_relic(rid)
		var tag: String = str(def.get("tag", ""))
		if counts.has(tag):
			counts[tag] = int(counts[tag]) + 1
	return counts


func get_active_synergies(owned_ids: Array[String]) -> Array[String]:
	var counts: Dictionary = get_tag_counts(owned_ids)
	var active: Array[String] = []
	for tag in SYNERGY_SETS.keys():
		if int(counts.get(tag, 0)) >= int(SYNERGY_SETS[tag]["req"]):
			active.append(tag)
	return active


func build_base_mods(meta_bonuses: Dictionary) -> Dictionary:
	return {
		"global_dmg_mult": float(meta_bonuses.get("weapon_dmg_mult", 1.0)),
		"global_rof_mult": 1.0,
		"vamp_heal": 0.0,
		"armor_on_kill": 0.0,
		"shotgun_pellets": 8,
		"shotgun_dmg": 18.0,
		"shotgun_spread_mult": 1.0,
		"shotgun_knock_mult": 1.0,
		"arc_level": 0,
		"arc_extra_targets": 0,
		"tesla_dash_dmg": 0.0,
		"speed_mult": float(meta_bonuses.get("speed_mult", 1.0)),
		"dash_cd_mult": float(meta_bonuses.get("dash_cd_mult", 1.0)),
		"jump_boost": 0.0,
		"extra_air_jumps": 0,
		"cryo_level": 0,
		"plasma_rof_mult": 1.0,
		"plasma_dmg_mult": 1.0,
		"plasma_speed_mult": 1.0,
		"plasma_pierce": 0,
		"rail_blast": 0,
		"rail_dmg": 120.0,
		"rail_cd_mult": 1.0,
		"rocket_dmg_mult": 1.0,
		"rocket_radius_mult": 1.0,
		"cluster_rockets": 0,
		"blast_boots": 0,
		"pyroclasm_dmg": 0.0,
		"execute_bonus": 0.0,
		"boss_hunter_bonus": 0.0,
		"adrenaline_level": 0,
		"max_hp_bonus": float(meta_bonuses.get("start_max_hp_bonus", 0.0)),
		"quad_duration_bonus": 0.0,
		"squad_link": 0,
	}


func apply_relic(relic_id: String, mods: Dictionary) -> void:
	match relic_id:
		"buckshot_overbore":
			mods["shotgun_pellets"] = int(mods["shotgun_pellets"]) + 4
			mods["shotgun_dmg"] = float(mods["shotgun_dmg"]) * 1.2
		"sawed_choke":
			mods["shotgun_spread_mult"] = float(mods["shotgun_spread_mult"]) * 0.70
			mods["global_rof_mult"] = float(mods["global_rof_mult"]) * 0.88
		"rail_capacitor":
			mods["rail_dmg"] = float(mods["rail_dmg"]) * 1.35
			mods["rail_cd_mult"] = float(mods["rail_cd_mult"]) * 0.78
		"executioner_rounds":
			mods["execute_bonus"] = float(mods["execute_bonus"]) + 0.45
		"boss_hunter":
			mods["boss_hunter_bonus"] = float(mods["boss_hunter_bonus"]) + 0.40
		"glass_cannon":
			mods["global_dmg_mult"] = float(mods["global_dmg_mult"]) * 1.45
			mods["max_hp_bonus"] = float(mods["max_hp_bonus"]) - 20.0
		"rapid_loader":
			mods["global_rof_mult"] = float(mods["global_rof_mult"]) * 0.82
		"arc_coils":
			mods["arc_level"] = int(mods["arc_level"]) + 1
		"overclocked_plasma":
			mods["plasma_rof_mult"] = float(mods["plasma_rof_mult"]) * 0.72
			mods["plasma_pierce"] = int(mods["plasma_pierce"]) + 1
		"cryo_capacitor":
			mods["cryo_level"] = int(mods["cryo_level"]) + 1
		"tesla_dash":
			mods["tesla_dash_dmg"] = float(mods["tesla_dash_dmg"]) + 55.0
		"reactor_overdrive":
			mods["quad_duration_bonus"] = float(mods["quad_duration_bonus"]) + 5.0
			mods["global_dmg_mult"] = float(mods["global_dmg_mult"]) * 1.15
		"plasma_velocity":
			mods["plasma_dmg_mult"] = float(mods["plasma_dmg_mult"]) * 1.30
			mods["plasma_speed_mult"] = float(mods["plasma_speed_mult"]) * 1.25
		"rail_detonator":
			mods["rail_blast"] = int(mods["rail_blast"]) + 1
			mods["rail_dmg"] = float(mods["rail_dmg"]) * 1.25
		"cluster_warheads":
			mods["cluster_rockets"] = int(mods["cluster_rockets"]) + 1
		"pyroclasm_kills":
			mods["pyroclasm_dmg"] = float(mods["pyroclasm_dmg"]) + 55.0
		"blast_boots":
			mods["blast_boots"] = int(mods["blast_boots"]) + 1
		"thermite_payload":
			mods["rocket_dmg_mult"] = float(mods["rocket_dmg_mult"]) * 1.30
			mods["rocket_radius_mult"] = float(mods["rocket_radius_mult"]) * 1.25
		"napalm_shells":
			mods["shotgun_dmg"] = float(mods["shotgun_dmg"]) * 1.25
			mods["shotgun_knock_mult"] = float(mods["shotgun_knock_mult"]) * 1.35
		"vampiric_core":
			mods["vamp_heal"] = float(mods["vamp_heal"]) + 8.0
		"quake_thrusters":
			mods["speed_mult"] = float(mods["speed_mult"]) * 1.16
			mods["dash_cd_mult"] = float(mods["dash_cd_mult"]) * 0.70
			mods["jump_boost"] = float(mods["jump_boost"]) + 1.4
		"phantom_double_jump":
			mods["extra_air_jumps"] = int(mods["extra_air_jumps"]) + 1
		"adrenaline_rush":
			mods["adrenaline_level"] = int(mods["adrenaline_level"]) + 1
		"titan_plating":
			mods["max_hp_bonus"] = float(mods["max_hp_bonus"]) + 35.0
		"squad_tether":
			mods["squad_link"] = int(mods["squad_link"]) + 1


func apply_synergy_bonuses(active_synergies: Array[String], mods: Dictionary) -> void:
	if active_synergies.has("BALLISTIC"):
		mods["global_rof_mult"] = float(mods["global_rof_mult"]) * 0.78
		mods["global_dmg_mult"] = float(mods["global_dmg_mult"]) * 1.20
	if active_synergies.has("VOLT"):
		mods["arc_level"] = int(mods["arc_level"]) + 1
		mods["arc_extra_targets"] = int(mods["arc_extra_targets"]) + 2
	if active_synergies.has("THERMAL"):
		mods["rocket_radius_mult"] = float(mods["rocket_radius_mult"]) * 1.35
		mods["pyroclasm_dmg"] = float(mods["pyroclasm_dmg"]) + 45.0
	if active_synergies.has("VANGUARD"):
		mods["speed_mult"] = float(mods["speed_mult"]) * 1.20
		mods["max_hp_bonus"] = float(mods["max_hp_bonus"]) + 30.0
		mods["armor_on_kill"] = float(mods["armor_on_kill"]) + 6.0
