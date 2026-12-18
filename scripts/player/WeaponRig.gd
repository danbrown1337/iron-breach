class_name WeaponRig
extends Node3D
## THE BREACH DRUM — Programmable 6-Chamber Rotating Combo Cannon (Balatro-Order x Quake FPS!)
## Every chamber holds a physical combo payload you can reorder between sectors:
##   GRAV_WELL  -> Pulls enemies into a swirling vortex
##   TETHER     -> Links enemies (shared dmg) OR links co-op teammates (live Clothesline beam!)
##   SAW_DISC   -> Spinning golden buzzsaw that slices clusters & ramps +25% dmg per wall bounce
##   COIN       -> Tosses a spinning Kinetic Mirror-Coin (shoot yours or a teammate's for 2.5x bankshot!)
##   RAIL_LANCE -> Piercing golden-crimson beam that auto-snaps to floating Coins!
##   SUPERNOVA  -> Detonates ALL active Grav-Wells & Tethers AND shatters floor tiles into the Void!
##   SWAP_BLINK -> Teleports you to impact (or swaps positions with a Boss) with a shockwave!
##   BUCKSHOT   -> Heavy kinetic blast cone that shoves enemies & triggers Coins!
##
## LMB: Fire active chamber & physically revolve the 3D 6-barrel drum 60°.
## RMB: FAN THE HAMMER — rapid-fires all 6 chambers in sequence (0.11s/shot) for choreographed combos!
## Keys 1-6: Instant-index directly to Chamber 1..6.

signal weapon_switched(weapon_index: int, weapon_name: String)
signal drum_updated(chambers: Array[String], active_index: int)
signal hit_confirmed(is_kill: bool)
signal shake_requested(amount: float)

const PAYLOADS: Dictionary = {
	"GRAV_WELL":  {"name": "SINGULARITY WELL", "short": "GRAV",  "cd": 0.34, "color": Color(0.98, 0.78, 0.16), "desc": "Pulls all nearby foes into a tight swirling vortex."},
	"TETHER":     {"name": "PLASMA TETHER",    "short": "TETH",  "cd": 0.28, "color": Color(0.18, 0.92, 1.0),  "desc": "Chains foes (60% shared dmg) or teammates (Clothesline)."},
	"SAW_DISC":   {"name": "SOLAR SAW-DISC",   "short": "SAW",   "cd": 0.32, "color": Color(1.0, 0.76, 0.14),  "desc": "Bouncing golden buzzsaw (+25% dmg per wall ricochet)."},
	"COIN":       {"name": "KINETIC COIN",     "short": "COIN",  "cd": 0.20, "color": Color(1.0, 0.90, 0.28),  "desc": "Toss a mirror-coin; shoot it (or ally's) for 2.5x bankshot."},
	"RAIL_LANCE": {"name": "RAIL LANCE",       "short": "RAIL",  "cd": 0.44, "color": Color(0.98, 0.28, 0.32), "desc": "Piercing beam that auto-snaps into floating Kinetic Coins."},
	"SUPERNOVA":  {"name": "SUPERNOVA DET",    "short": "NOVA",  "cd": 0.52, "color": Color(1.0, 0.48, 0.12),  "desc": "Detonates EVERY Grav-Well & Tether + shatters floor tiles!"},
	"SWAP_BLINK": {"name": "PHASE SWAP",       "short": "SWAP",  "cd": 0.36, "color": Color(0.24, 0.85, 0.72), "desc": "Teleports you to impact (or swaps places with an enemy!)."},
	"BUCKSHOT":   {"name": "KINETIC BUCK",     "short": "BUCK",  "cd": 0.36, "color": Color(0.96, 0.58, 0.10), "desc": "10-pellet kinetic shove cone that also triggers Coins."},
}

# Backwards-compatible HUD descriptor array (derived dynamically from the 6 active chambers)
const WEAPON_DEFS: Array[Dictionary] = [
	{"name": "CHAMBER 1", "short": "GRAV", "cd": 0.34, "color": Color(0.98, 0.78, 0.16)},
	{"name": "CHAMBER 2", "short": "TETH", "cd": 0.28, "color": Color(0.18, 0.92, 1.0)},
	{"name": "CHAMBER 3", "short": "SAW",  "cd": 0.32, "color": Color(1.0, 0.76, 0.14)},
	{"name": "CHAMBER 4", "short": "COIN", "cd": 0.20, "color": Color(1.0, 0.90, 0.28)},
	{"name": "CHAMBER 5", "short": "RAIL", "cd": 0.44, "color": Color(0.98, 0.28, 0.32)},
	{"name": "CHAMBER 6", "short": "NOVA", "cd": 0.52, "color": Color(1.0, 0.48, 0.12)},
]

var chambers: Array[String] = ["GRAV_WELL", "TETHER", "SAW_DISC", "COIN", "RAIL_LANCE", "SUPERNOVA"]
var current_weapon: int = 0 # Active chamber index 0..5
var fire_cd: float = 0.0
var fan_remaining: int = 0
var fan_timer: float = 0.0
var fan_cooldown: float = 0.0
var recoil_offset: float = 0.0
var muzzle_timer: float = 0.0
var _hit_counter: int = 0
var _drum_angle_target: float = 0.0

var _drum_pivot: Node3D
var _barrel_mats: Array[StandardMaterial3D] = []
var _muzzle_light: OmniLight3D
var _muzzle_point: Marker3D
var _base_pos: Vector3 = Vector3(0.28, -0.25, -0.54)


func _ready() -> void:
	position = _base_pos
	_build_breach_drum_viewmodel()
	_muzzle_point = Marker3D.new()
	_muzzle_point.position = Vector3(0.0, 0.06, -0.62)
	add_child(_muzzle_point)

	_muzzle_light = OmniLight3D.new()
	_muzzle_light.position = Vector3(0.0, 0.06, -0.66)
	_muzzle_light.omni_range = 8.0
	_muzzle_light.light_energy = 0.0
	add_child(_muzzle_light)

	_refresh_drum_colors()
	select_weapon(0)


func _build_breach_drum_viewmodel() -> void:
	# Matte-obsidian receiver + solar-gold trim frame
	_add_box(self, Vector3(0.0, -0.02, 0.04), Vector3(0.16, 0.15, 0.38), Color(0.09, 0.09, 0.11))
	_add_box(self, Vector3(0.0, 0.075, -0.20), Vector3(0.05, 0.03, 0.62), Color(0.95, 0.72, 0.14)) # Gold top rail
	_add_box(self, Vector3(0.0, -0.09, -0.14), Vector3(0.11, 0.04, 0.44), Color(0.95, 0.72, 0.14)) # Gold underlug

	# Physically rotating 6-chamber golden/obsidian cylinder!
	_drum_pivot = Node3D.new()
	_drum_pivot.position = Vector3(0.0, 0.01, -0.24)
	add_child(_drum_pivot)

	var core := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.055
	cm.bottom_radius = 0.055
	cm.height = 0.42
	cm.radial_segments = 12
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.12, 0.12, 0.14)
	cmat.metallic = 0.6
	core.mesh = cm
	core.material_override = cmat
	core.rotation_degrees.x = 90.0
	_drum_pivot.add_child(core)

	_barrel_mats.clear()
	for i in range(6):
		var ang: float = (TAU / 6.0) * float(i)
		var b_pos := Vector3(sin(ang) * 0.068, cos(ang) * 0.068, -0.04)
		var mi := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.024
		bm.bottom_radius = 0.024
		bm.height = 0.50
		bm.radial_segments = 8
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.98, 0.76, 0.16)
		mi.mesh = bm
		mi.material_override = mat
		mi.position = b_pos
		mi.rotation_degrees.x = 90.0
		_drum_pivot.add_child(mi)
		_barrel_mats.append(mat)


func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, col: Color, emissive: bool = false) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	if emissive:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		mat.roughness = 0.45
		mat.metallic = 0.55
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


func _refresh_drum_colors() -> void:
	for i in range(mini(6, _barrel_mats.size())):
		var pid: String = chambers[i]
		var col: Color = PAYLOADS.get(pid, PAYLOADS["RAIL_LANCE"])["color"]
		_barrel_mats[i].albedo_color = col


func set_chamber(slot_idx: int, payload_id: String) -> void:
	if slot_idx < 0 or slot_idx >= 6 or not PAYLOADS.has(payload_id):
		return
	chambers[slot_idx] = payload_id
	_refresh_drum_colors()
	drum_updated.emit(chambers, current_weapon)


func swap_chambers(idx_a: int, idx_b: int) -> void:
	if idx_a < 0 or idx_a >= 6 or idx_b < 0 or idx_b >= 6:
		return
	var tmp: String = chambers[idx_a]
	chambers[idx_a] = chambers[idx_b]
	chambers[idx_b] = tmp
	_refresh_drum_colors()
	drum_updated.emit(chambers, current_weapon)


func select_weapon(idx: int) -> void:
	current_weapon = wrapi(idx, 0, 6)
	_drum_angle_target = -float(current_weapon) * (TAU / 6.0)
	var pid: String = chambers[current_weapon]
	var def: Dictionary = PAYLOADS.get(pid, PAYLOADS["RAIL_LANCE"])
	weapon_switched.emit(current_weapon, str(def["name"]))
	drum_updated.emit(chambers, current_weapon)


func start_fan_the_hammer() -> bool:
	if fan_remaining > 0 or fan_cooldown > 0.0:
		return false
	fan_remaining = 6
	fan_timer = 0.0
	fan_cooldown = 2.6
	RunState.trigger_callout("FAN THE HAMMER!!")
	return true


func tick(delta: float, bob_phase: float, move_speed: float) -> void:
	if fire_cd > 0.0:
		fire_cd = maxf(0.0, fire_cd - delta)
	if fan_cooldown > 0.0:
		fan_cooldown = maxf(0.0, fan_cooldown - delta)
	recoil_offset = lerpf(recoil_offset, 0.0, minf(1.0, delta * 14.0))

	if _drum_pivot:
		_drum_pivot.rotation.z = lerp_angle(_drum_pivot.rotation.z, _drum_angle_target, minf(1.0, delta * 18.0))

	if muzzle_timer > 0.0:
		muzzle_timer -= delta
		_muzzle_light.light_energy = maxf(0.0, muzzle_timer * 34.0)
	else:
		_muzzle_light.light_energy = 0.0

	var sway_x: float = cos(bob_phase * 0.5) * minf(0.025, move_speed * 0.002)
	var sway_y: float = absf(sin(bob_phase)) * minf(0.022, move_speed * 0.0018)
	position = _base_pos + Vector3(sway_x, -sway_y, recoil_offset * 0.14)
	rotation.x = recoil_offset * 0.24


func process_fan_burst(delta: float, camera: Camera3D, shooter: Node3D, shooter_peer_id: int, world_root: Node, damage_mult: float) -> void:
	if fan_remaining <= 0:
		return
	fan_timer -= delta
	if fan_timer <= 0.0:
		fan_timer = 0.105
		fan_remaining -= 1
		fire_cd = 0.0
		fire(camera, shooter_peer_id, world_root, damage_mult * 1.15, 0.5, false, shooter)


func can_fire() -> bool:
	return fire_cd <= 0.0


func fire(camera: Camera3D, shooter_peer_id: int, world_root: Node, damage_mult: float, rof_mult: float, is_alt: bool = false, shooter_node: Node3D = null) -> void:
	# RMB triggers FAN THE HAMMER (rapidly unloads all 6 chambers in your programmed combo order!)
	if is_alt:
		if start_fan_the_hammer():
			process_fan_burst(0.0, camera, shooter_node, shooter_peer_id, world_root, damage_mult)
		return

	if not can_fire():
		return

	var pid: String = chambers[current_weapon]
	var def: Dictionary = PAYLOADS.get(pid, PAYLOADS["RAIL_LANCE"])
	var mods: Dictionary = RunState.mods
	var g_dmg: float = float(mods.get("global_dmg_mult", 1.0)) * damage_mult
	var g_rof: float = float(mods.get("global_rof_mult", 1.0)) * rof_mult

	var muzzle_pos: Vector3 = _muzzle_point.global_position
	var cam_pos: Vector3 = camera.global_position
	var cam_fwd: Vector3 = -camera.global_transform.basis.z
	var cam_right: Vector3 = camera.global_transform.basis.x
	var cam_up: Vector3 = camera.global_transform.basis.y

	_muzzle_light.light_color = def["color"]
	muzzle_timer = 0.11
	fire_cd = float(def["cd"]) * g_rof
	recoil_offset = 0.95

	match pid:
		"GRAV_WELL":
			shake_requested.emit(0.16)
			AudioSynth.play("plasma", 0.06, 0.0)
			var spot: Vector3 = _raycast_point(camera, 16.0, 1 | 4)
			var well := GravWell3D.new()
			well.owner_peer_id = shooter_peer_id
			world_root.add_child(well)
			well.global_position = spot + Vector3.UP * 0.8
			HitBeam3D.spawn(world_root, muzzle_pos, well.global_position, def["color"], 0.04, 0.22)

		"TETHER":
			shake_requested.emit(0.14)
			AudioSynth.play("lightning", 0.08, -1.0)
			_fire_tether_spear(camera, muzzle_pos, shooter_node, shooter_peer_id, world_root)

		"SAW_DISC":
			shake_requested.emit(0.18)
			AudioSynth.play("flak", 0.10)
			var saw := SawDisc3D.new()
			saw.owner_peer_id = shooter_peer_id
			saw.damage = 55.0 * g_dmg
			saw.velocity = cam_fwd * 26.0
			world_root.add_child(saw)
			saw.global_position = muzzle_pos + cam_fwd * 0.55

		"COIN":
			shake_requested.emit(0.06)
			AudioSynth.play("pickup", 0.12, -2.0)
			var coin := KineticCoin3D.new()
			coin.owner_peer_id = shooter_peer_id
			coin.velocity = cam_fwd * 12.5 + Vector3.UP * 5.8
			world_root.add_child(coin)
			coin.global_position = muzzle_pos + cam_fwd * 0.5 + Vector3.UP * 0.15

		"RAIL_LANCE":
			recoil_offset = 1.35
			shake_requested.emit(0.28)
			AudioSynth.play("railgun")
			_fire_rail_lance(camera, muzzle_pos, 115.0 * g_dmg, shooter_peer_id, world_root, def["color"])

		"SUPERNOVA":
			recoil_offset = 1.45
			shake_requested.emit(0.36)
			_fire_supernova(camera, muzzle_pos, 95.0 * g_dmg, shooter_peer_id, world_root)

		"SWAP_BLINK":
			shake_requested.emit(0.22)
			AudioSynth.play("dash", 0.05)
			_fire_swap_blink(camera, muzzle_pos, shooter_node, shooter_peer_id, world_root, 75.0 * g_dmg)

		"BUCKSHOT":
			recoil_offset = 1.15
			shake_requested.emit(0.20)
			AudioSynth.play("shotgun")
			var space_state := camera.get_world_3d().direct_space_state
			var pellets: int = int(mods.get("shotgun_pellets", 8)) + 2
			for _i in range(pellets):
				var dir: Vector3 = (cam_fwd + cam_right * randf_range(-0.08, 0.08) + cam_up * randf_range(-0.06, 0.06)).normalized()
				_fire_hitscan_with_coins(space_state, cam_pos, dir, 40.0, float(mods.get("shotgun_dmg", 18.0)) * g_dmg, 9.5, shooter_peer_id, world_root)

	# Physically revolve the 6-chamber cylinder to the next slot!
	select_weapon(current_weapon + 1)


func _raycast_point(camera: Camera3D, max_dist: float, mask: int) -> Vector3:
	var origin: Vector3 = camera.global_position
	var fwd: Vector3 = -camera.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(origin, origin + fwd * max_dist, mask)
	var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		return hit["position"]
	return origin + fwd * (max_dist * 0.65)


func _fire_tether_spear(camera: Camera3D, muzzle_pos: Vector3, shooter_node: Node3D, peer_id: int, world_root: Node) -> void:
	var origin: Vector3 = camera.global_position
	var fwd: Vector3 = -camera.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(origin, origin + fwd * 45.0, 2 | 4)
	var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(q)

	var first_target: Node3D = null
	if not hit.is_empty() and hit["collider"] is Node3D:
		first_target = hit["collider"] as Node3D

	# If player aimed at a co-op teammate -> live CO-OP CLOTHESLINE TETHER!
	if first_target != null and first_target.is_in_group("players") and first_target != shooter_node and shooter_node != null:
		TetherLink3D.create_link(world_root, shooter_node, first_target, peer_id, true)
		RunState.trigger_callout("CO-OP CLOTHESLINE ACTIVE!!")
		return

	# Otherwise link the closest pair of enemies (or hit enemy + its nearest neighbor)!
	var enemies: Array = get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return is_instance_valid(n) and n is Node3D)
	if enemies.is_empty():
		HitBeam3D.spawn(world_root, muzzle_pos, origin + fwd * 22.0, Color(0.18, 0.92, 1.0), 0.04, 0.25)
		return
	if first_target == null or not first_target.is_in_group("enemies"):
		enemies.sort_custom(func(a: Node3D, b: Node3D) -> bool:
			return a.global_position.distance_squared_to(origin) < b.global_position.distance_squared_to(origin)
		)
		first_target = enemies[0] as Node3D

	var second_target: Node3D = null
	var best_d: float = 24.0
	for e in enemies:
		if e == first_target:
			continue
		var d: float = (e as Node3D).global_position.distance_to(first_target.global_position)
		if d < best_d:
			best_d = d
			second_target = e as Node3D

	HitBeam3D.spawn(world_root, muzzle_pos, first_target.global_position + Vector3.UP, Color(0.18, 0.92, 1.0), 0.05, 0.28)
	if second_target != null:
		TetherLink3D.create_link(world_root, first_target, second_target, peer_id, false)
	elif shooter_node != null:
		# Solo fallback: tether enemy directly to another spot or deal shock hit
		if first_target.has_method("apply_damage"):
			first_target.call("apply_damage", 42.0, Vector3.ZERO, peer_id, true)


func _fire_rail_lance(camera: Camera3D, muzzle_pos: Vector3, rail_dmg: float, peer_id: int, world_root: Node, col: Color) -> void:
	var cam_pos: Vector3 = camera.global_position
	var cam_fwd: Vector3 = -camera.global_transform.basis.z
	var space_state := camera.get_world_3d().direct_space_state

	# 1. Check for ANY floating Kinetic Coin near our aim ray (generous trickshot assist!)
	var coin_hit: KineticCoin3D = _find_aimed_coin(cam_pos, cam_fwd)
	if coin_hit != null:
		HitBeam3D.spawn(world_root, muzzle_pos, coin_hit.global_position, Color(1.0, 0.88, 0.22), 0.08, 0.45)
		coin_hit.trigger_ricochet(rail_dmg, peer_id, world_root, 1)
		hit_confirmed.emit(false)
		return

	# 2. Standard piercing Rail Lance
	var end_pos: Vector3 = cam_pos + cam_fwd * 90.0
	var wall_q := PhysicsRayQueryParameters3D.create(cam_pos, end_pos, 1)
	var wall_hit: Dictionary = space_state.intersect_ray(wall_q)
	if not wall_hit.is_empty():
		end_pos = wall_hit["position"]
	HitBeam3D.spawn(world_root, muzzle_pos, end_pos, col, 0.065, 0.46)

	var exclude: Array[RID] = []
	for _step in range(12):
		var eq := PhysicsRayQueryParameters3D.create(cam_pos, end_pos, 4)
		eq.exclude = exclude
		var hit: Dictionary = space_state.intersect_ray(eq)
		if hit.is_empty():
			break
		var collider: Object = hit["collider"]
		exclude.append(hit["rid"])
		if collider is Node3D and collider.has_method("apply_damage"):
			var killed: bool = bool(collider.call("apply_damage", rail_dmg, cam_fwd * 12.0, peer_id, true))
			_on_enemy_struck(collider as Node3D, killed, peer_id, world_root)


func _find_aimed_coin(origin: Vector3, fwd: Vector3) -> KineticCoin3D:
	var best: KineticCoin3D = null
	var best_score: float = 0.92 # ~23° cone magnet so trickshots feel heroic & consistent!
	for c in get_tree().get_nodes_in_group("kinetic_coins"):
		if not is_instance_valid(c) or not (c is KineticCoin3D):
			continue
		var dir: Vector3 = ((c as Node3D).global_position - origin).normalized()
		var dot: float = fwd.dot(dir)
		if dot > best_score:
			best_score = dot
			best = c as KineticCoin3D
	return best


func _fire_supernova(camera: Camera3D, muzzle_pos: Vector3, base_dmg: float, peer_id: int, world_root: Node) -> void:
	# Detonate EVERY active Grav-Well AND Tether Link on the arena for massive combo payoffs!
	var combos: int = 0
	for w in get_tree().get_nodes_in_group("grav_wells"):
		if is_instance_valid(w) and w.has_method("detonate_singularity"):
			w.call("detonate_singularity", base_dmg * 1.45)
			combos += 1
	for t in get_tree().get_nodes_in_group("tether_links"):
		if is_instance_valid(t) and t.has_method("detonate_rupture"):
			t.call("detonate_rupture", base_dmg * 1.2)
			combos += 1

	# Also launch an explosive Nova blast at crosshair that SHATTERS floor tiles!
	var impact: Vector3 = _raycast_point(camera, 28.0, 1 | 4)
	HitBeam3D.spawn(world_root, muzzle_pos, impact, Color(1.0, 0.55, 0.14), 0.08, 0.35)
	AudioSynth.play("explosion")
	ExplosionVFX3D.spawn(world_root, impact, 6.2, Color(1.0, 0.48, 0.10))

	# Shatter nearby monolith floor tiles into the Solar Void!
	for tile in get_tree().get_nodes_in_group("shatter_tiles"):
		if is_instance_valid(tile) and tile is Node3D and (tile as Node3D).global_position.distance_to(impact) <= 6.2:
			if tile.has_method("shatter"):
				tile.call("shatter", 100.0)

	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node3D and (e as Node3D).global_position.distance_to(impact) <= 6.5:
			if e.has_method("apply_damage"):
				e.call("apply_damage", base_dmg, ((e as Node3D).global_position - impact).normalized() * 14.0, peer_id, true)

	if combos >= 2:
		RunState.trigger_callout("OMEGA CHAIN x%d!!" % combos)


func _fire_swap_blink(camera: Camera3D, muzzle_pos: Vector3, shooter: Node3D, peer_id: int, world_root: Node, dmg: float) -> void:
	if shooter == null:
		return
	var origin: Vector3 = camera.global_position
	var fwd: Vector3 = -camera.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(origin, origin + fwd * 32.0, 1 | 4)
	var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var col: Object = hit["collider"]
	var old_pos: Vector3 = shooter.global_position
	if col is Node3D and col.is_in_group("enemies"):
		var enemy_pos: Vector3 = (col as Node3D).global_position
		shooter.global_position = enemy_pos + Vector3.UP * 0.4
		(col as Node3D).global_position = old_pos + Vector3.UP * 0.5
		if col.has_method("apply_damage"):
			col.call("apply_damage", dmg, Vector3.UP * 8.0, peer_id, true)
		RunState.trigger_callout("PHASE SWAP!!")
	else:
		shooter.global_position = (hit["position"] as Vector3) + (hit["normal"] as Vector3) * 1.1
	HitBeam3D.spawn(world_root, muzzle_pos, shooter.global_position + Vector3.UP, Color(0.24, 0.85, 0.72), 0.06, 0.30)


func _fire_hitscan_with_coins(space_state: PhysicsDirectSpaceState3D, origin: Vector3, dir: Vector3, max_dist: float, dmg: float, knock: float, peer_id: int, world_root: Node) -> void:
	var coin: KineticCoin3D = _find_aimed_coin(origin, dir)
	if coin != null:
		coin.trigger_ricochet(dmg * 3.0, peer_id, world_root, 1)
		return
	var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * max_dist, 1 | 4)
	var hit: Dictionary = space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var col: Object = hit["collider"]
	if col is Node3D and col.is_in_group("enemies") and col.has_method("apply_damage"):
		var killed: bool = bool(col.call("apply_damage", dmg, dir * knock, peer_id, true))
		_on_enemy_struck(col as Node3D, killed, peer_id, world_root)


func _on_enemy_struck(enemy: Node3D, killed: bool, peer_id: int, world_root: Node) -> void:
	hit_confirmed.emit(killed)
	_hit_counter += 1
	var arc_lvl: int = int(RunState.mods.get("arc_level", 0))
	if arc_lvl > 0 and _hit_counter % 3 == 0:
		var max_jumps: int = 2 + int(RunState.mods.get("arc_extra_targets", 0))
		var jumped: int = 0
		for other in get_tree().get_nodes_in_group("enemies"):
			if other == enemy or not is_instance_valid(other):
				continue
			if other is Node3D and other.global_position.distance_to(enemy.global_position) < 9.0:
				HitBeam3D.spawn(world_root, enemy.global_position + Vector3.UP, other.global_position + Vector3.UP, Color(0.22, 0.74, 0.97), 0.035, 0.25)
				if other.has_method("apply_damage"):
					other.call("apply_damage", 38.0 * arc_lvl, Vector3.ZERO, peer_id, false)
				jumped += 1
				if jumped >= max_jumps:
					break
