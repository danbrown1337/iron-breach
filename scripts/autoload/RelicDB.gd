extends Node
## Data-driven Roguelite Relic Catalog with stackable build synergies.

const RELICS: Array[Dictionary] = [
	{
		"id": "vampiric_core",
		"name": "Vampiric Core",
		"rarity": "OVERCLOCKED",
		"accent": Color(0.95, 0.30, 0.35),
		"desc": "Every kill siphons +8 HP directly into your exo-suit.",
	},
	{
		"id": "buckshot_overbore",
		"name": "Buckshot Overbore",
		"rarity": "STANDARD",
		"accent": Color(0.96, 0.62, 0.04),
		"desc": "SG-88 Shotgun fires +4 extra pellets with +20% damage.",
	},
	{
		"id": "arc_coils",
		"name": "Arc Coils",
		"rarity": "MYTHIC",
		"accent": Color(0.22, 0.74, 0.97),
		"desc": "Every 3rd hit arcs chain lightning to 2 nearby foes for 38 dmg.",
	},
	{
		"id": "quake_thrusters",
		"name": "Quake Thrusters",
		"rarity": "STANDARD",
		"accent": Color(0.20, 0.83, 0.60),
		"desc": "+16% run speed, -30% Dash cooldown, and +18% jump impulse.",
	},
	{
		"id": "cryo_capacitor",
		"name": "Cryo Capacitor",
		"rarity": "OVERCLOCKED",
		"accent": Color(0.40, 0.91, 0.98),
		"desc": "Weapon hits chill enemies (-45% movement & fire speed).",
	},
	{
		"id": "overclocked_plasma",
		"name": "Overclocked Plasma",
		"rarity": "STANDARD",
		"accent": Color(0.35, 0.72, 1.0),
		"desc": "Plasma Carbine fires 30% faster and bolts pierce +1 target.",
	},
	{
		"id": "rail_detonator",
		"name": "Rail Detonator",
		"rarity": "MYTHIC",
		"accent": Color(0.98, 0.45, 0.09),
		"desc": "Railgun impacts detonate a 70-dmg explosive shockwave (+25% dmg).",
	},
	{
		"id": "adrenaline_rush",
		"name": "Adrenaline Rush",
		"rarity": "OVERCLOCKED",
		"accent": Color(0.99, 0.80, 0.25),
		"desc": "Kills grant +30% fire rate & movement surge for 3.5 seconds.",
	},
	{
		"id": "titan_plating",
		"name": "Titan Plating",
		"rarity": "STANDARD",
		"accent": Color(0.84, 0.83, 0.80),
		"desc": "+35 Max HP, +50 Armor, and restores 40 HP immediately.",
	},
	{
		"id": "reactor_overdrive",
		"name": "Reactor Overdrive",
		"rarity": "OVERCLOCKED",
		"accent": Color(0.96, 0.75, 0.15),
		"desc": "Overdrive (Quad) pickups last +5s longer and boost +15% all damage.",
	},
]

var _by_id: Dictionary = {}


func _ready() -> void:
	for r in RELICS:
		_by_id[r["id"]] = r


func get_relic(relic_id: String) -> Dictionary:
	return _by_id.get(relic_id, {})


func roll_draft(count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = RELICS.duplicate()
	pool.shuffle()
	var result: Array[Dictionary] = []
	for i in range(mini(count, pool.size())):
		result.append(pool[i])
	return result


func apply_relic(relic_id: String, mods: Dictionary) -> void:
	match relic_id:
		"vampiric_core":
			mods["vamp_heal"] = float(mods.get("vamp_heal", 0.0)) + 8.0
		"buckshot_overbore":
			mods["shotgun_pellets"] = int(mods.get("shotgun_pellets", 8)) + 4
			mods["shotgun_dmg"] = float(mods.get("shotgun_dmg", 18.0)) * 1.2
		"arc_coils":
			mods["arc_level"] = int(mods.get("arc_level", 0)) + 1
		"quake_thrusters":
			mods["speed_mult"] = float(mods.get("speed_mult", 1.0)) * 1.16
			mods["dash_cd_mult"] = float(mods.get("dash_cd_mult", 1.0)) * 0.7
			mods["jump_boost"] = float(mods.get("jump_boost", 0.0)) + 1.4
		"cryo_capacitor":
			mods["cryo_level"] = int(mods.get("cryo_level", 0)) + 1
		"overclocked_plasma":
			mods["plasma_rof_mult"] = float(mods.get("plasma_rof_mult", 1.0)) * 0.72
			mods["plasma_pierce"] = int(mods.get("plasma_pierce", 0)) + 1
		"rail_detonator":
			mods["rail_blast"] = int(mods.get("rail_blast", 0)) + 1
			mods["rail_dmg"] = float(mods.get("rail_dmg", 120.0)) * 1.25
		"adrenaline_rush":
			mods["adrenaline_level"] = int(mods.get("adrenaline_level", 0)) + 1
		"titan_plating":
			mods["max_hp_bonus"] = float(mods.get("max_hp_bonus", 0.0)) + 35.0
		"reactor_overdrive":
			mods["quad_duration_bonus"] = float(mods.get("quad_duration_bonus", 0.0)) + 5.0
			mods["shotgun_dmg"] = float(mods.get("shotgun_dmg", 18.0)) * 1.15
			mods["rail_dmg"] = float(mods.get("rail_dmg", 120.0)) * 1.15
