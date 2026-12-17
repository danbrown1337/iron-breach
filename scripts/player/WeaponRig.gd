class_name WeaponRig
extends Node3D
## Modular 3-weapon first-person rig:
## [0] SG-88 Super Shotgun (8+ pellet hitscan burst)
## [1] MK-IV Plasma Carbine (3D energy projectiles)
## [2] Q-9 Railgun (piercing laser + detonator blast synergy)

signal weapon_switched(weapon_index: int, weapon_name: String)
signal hit_confirmed(is_kill: bool)

const WEAPON_DEFS: Array[Dictionary] = [
	{"name": "SG-88 SUPER SHOTGUN", "short": "SG-88", "cd": 0.60, "color": Color(0.96, 0.62, 0.04)},
	{"name": "MK-IV PLASMA CARBINE", "short": "MK-IV", "cd": 0.13, "color": Color(0.22, 0.74, 0.97)},
	{"name": "Q-9 RAILGUN", "short": "RAIL", "cd": 0.90, "color": Color(0.98, 0.44, 0.52)},
]

var current_weapon: int = 0
var fire_cd: float = 0.0
var recoil_offset: float = 0.0
var muzzle_timer: float = 0.0
var _hit_counter: int = 0

var _models: Array[Node3D] = []
var _muzzle_light: OmniLight3D
var _muzzle_point: Marker3D
var _base_pos: Vector3 = Vector3(0.28, -0.26, -0.52)


func _ready() -> void:
	position = _base_pos
	_build_viewmodels()
	_muzzle_point = Marker3D.new()
	_muzzle_point.position = Vector3(0.0, 0.04, -0.55)
	add_child(_muzzle_point)

	_muzzle_light = OmniLight3D.new()
	_muzzle_light.position = Vector3(0.0, 0.05, -0.6)
	_muzzle_light.omni_range = 7.5
	_muzzle_light.light_energy = 0.0
	add_child(_muzzle_light)

	select_weapon(0)


func _build_viewmodels() -> void:
	# [0] SG-88 Super Shotgun (Twin dark steel barrels + rust-brown forend)
	var sg := Node3D.new()
	_add_box(sg, Vector3(-0.045, 0.02, -0.18), Vector3(0.06, 0.06, 0.62), Color(0.22, 0.23, 0.26))
	_add_box(sg, Vector3(0.045, 0.02, -0.18), Vector3(0.06, 0.06, 0.62), Color(0.22, 0.23, 0.26))
	_add_box(sg, Vector3(0.0, -0.04, 0.02), Vector3(0.16, 0.09, 0.34), Color(0.45, 0.22, 0.08))
	_add_box(sg, Vector3(0.0, 0.06, -0.45), Vector3(0.02, 0.02, 0.03), Color(0.96, 0.62, 0.04), true)
	add_child(sg)
	_models.append(sg)

	# [1] MK-IV Plasma Carbine (Industrial chassis + glowing cyan coils)
	var pl := Node3D.new()
	_add_box(pl, Vector3(0.0, 0.0, -0.10), Vector3(0.14, 0.14, 0.58), Color(0.16, 0.20, 0.27))
	for i in range(3):
		_add_box(pl, Vector3(0.0, 0.03, -0.32 + i * 0.12), Vector3(0.155, 0.04, 0.05), Color(0.22, 0.74, 0.97), true)
	add_child(pl)
	_models.append(pl)

	# [2] Q-9 Railgun (Twin long magnetic rails + crimson energy core)
	var rg := Node3D.new()
	_add_box(rg, Vector3(-0.065, 0.0, -0.22), Vector3(0.045, 0.09, 0.78), Color(0.25, 0.25, 0.29))
	_add_box(rg, Vector3(0.065, 0.0, -0.22), Vector3(0.045, 0.09, 0.78), Color(0.25, 0.25, 0.29))
	_add_box(rg, Vector3(0.0, 0.0, -0.20), Vector3(0.05, 0.04, 0.68), Color(0.98, 0.44, 0.52), true)
	add_child(rg)
	_models.append(rg)


func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, col: Color, emissive: bool = false) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	if emissive:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		mat.roughness = 0.65
		mat.metallic = 0.35
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


func select_weapon(idx: int) -> void:
	current_weapon = wrapi(idx, 0, WEAPON_DEFS.size())
	for i in range(_models.size()):
		_models[i].visible = (i == current_weapon)
	weapon_switched.emit(current_weapon, str(WEAPON_DEFS[current_weapon]["name"]))


func tick(delta: float, bob_phase: float, move_speed: float) -> void:
	if fire_cd > 0.0:
		fire_cd = maxf(0.0, fire_cd - delta)
	recoil_offset = lerpf(recoil_offset, 0.0, minf(1.0, delta * 14.0))

	if muzzle_timer > 0.0:
		muzzle_timer -= delta
		_muzzle_light.light_energy = maxf(0.0, muzzle_timer * 32.0)
	else:
		_muzzle_light.light_energy = 0.0

	var sway_x: float = cos(bob_phase * 0.5) * minf(0.025, move_speed * 0.002)
	var sway_y: float = absf(sin(bob_phase)) * minf(0.022, move_speed * 0.0018)
	position = _base_pos + Vector3(sway_x, -sway_y, recoil_offset * 0.14)
	rotation.x = recoil_offset * 0.22


func can_fire() -> bool:
	return fire_cd <= 0.0


func fire(camera: Camera3D, shooter_peer_id: int, world_root: Node, damage_mult: float, rof_mult: float) -> void:
	if not can_fire():
		return

	var mods: Dictionary = RunState.mods
	var def: Dictionary = WEAPON_DEFS[current_weapon]
	var muzzle_pos: Vector3 = _muzzle_point.global_position
	var cam_pos: Vector3 = camera.global_position
	var cam_fwd: Vector3 = -camera.global_transform.basis.z
	var cam_right: Vector3 = camera.global_transform.basis.x
	var cam_up: Vector3 = camera.global_transform.basis.y

	_muzzle_light.light_color = def["color"]
	muzzle_timer = 0.10

	match current_weapon:
		0: # SG-88 SUPER SHOTGUN
			fire_cd = float(def["cd"]) * rof_mult
			recoil_offset = 1.0
			AudioSynth.play("shotgun")
			var pellets: int = int(mods.get("shotgun_pellets", 8))
			var base_dmg: float = float(mods.get("shotgun_dmg", 18.0)) * damage_mult
			var space_state := camera.get_world_3d().direct_space_state
			for _i in range(pellets):
				var spread_x: float = randf_range(-0.085, 0.085)
				var spread_y: float = randf_range(-0.065, 0.065)
				var dir: Vector3 = (cam_fwd + cam_right * spread_x + cam_up * spread_y).normalized()
				_fire_hitscan_ray(space_state, cam_pos, dir, 40.0, base_dmg, 4.5, shooter_peer_id, world_root)

		1: # MK-IV PLASMA CARBINE
			fire_cd = float(def["cd"]) * float(mods.get("plasma_rof_mult", 1.0)) * rof_mult
			recoil_offset = 0.35
			AudioSynth.play("plasma", 0.12)
			var bolt := Projectile3D.new()
			bolt.is_player_owned = true
			bolt.shooter_peer_id = shooter_peer_id
			bolt.damage = 26.0 * damage_mult
			bolt.pierce_left = int(mods.get("plasma_pierce", 0))
			bolt.projectile_color = def["color"]
			bolt.velocity = (cam_fwd + cam_right * randf_range(-0.015, 0.015)).normalized() * 34.0
			world_root.add_child(bolt)
			bolt.global_position = muzzle_pos + cam_fwd * 0.3

		2: # Q-9 RAILGUN (Piercing Hitscan + Optional Detonator Shockwave)
			fire_cd = float(def["cd"]) * rof_mult
			recoil_offset = 1.25
			AudioSynth.play("railgun")
			var rail_dmg: float = float(mods.get("rail_dmg", 120.0)) * damage_mult
			var space_state := camera.get_world_3d().direct_space_state
			var end_pos: Vector3 = cam_pos + cam_fwd * 90.0

			# Find wall stop point first (mask 1 = world)
			var wall_q := PhysicsRayQueryParameters3D.create(cam_pos, end_pos, 1)
			var wall_hit: Dictionary = space_state.intersect_ray(wall_q)
			if not wall_hit.is_empty():
				end_pos = wall_hit["position"]

			HitBeam3D.spawn(world_root, muzzle_pos, end_pos, def["color"], 0.055, 0.42)

			# Pierce every enemy along segment (mask 4 = enemies)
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
					var killed: bool = bool(collider.call("apply_damage", rail_dmg, cam_fwd * 10.0, shooter_peer_id, true))
					_on_enemy_struck(collider as Node3D, killed, shooter_peer_id, world_root)
					# Rail Detonator blast synergy
					var blast_lvl: int = int(mods.get("rail_blast", 0))
					if blast_lvl > 0:
						AudioSynth.play("explosion")
						_trigger_splash(hit["position"], 5.5, 70.0 * blast_lvl, collider, shooter_peer_id, world_root)


func _fire_hitscan_ray(space_state: PhysicsDirectSpaceState3D, origin: Vector3, dir: Vector3, max_dist: float, dmg: float, knock: float, peer_id: int, world_root: Node) -> void:
	var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * max_dist, 1 | 4)
	var hit: Dictionary = space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var col: Object = hit["collider"]
	if col is Node3D and col.is_in_group("enemies") and col.has_method("apply_damage"):
		var dist: float = origin.distance_to(hit["position"])
		var falloff: float = 1.0 if dist < 12.0 else maxf(0.45, 1.0 - (dist - 12.0) * 0.03)
		var killed: bool = bool(col.call("apply_damage", dmg * falloff, dir * knock, peer_id, true))
		_on_enemy_struck(col as Node3D, killed, peer_id, world_root)


func _on_enemy_struck(enemy: Node3D, killed: bool, peer_id: int, world_root: Node) -> void:
	hit_confirmed.emit(killed)
	_hit_counter += 1
	var arc_lvl: int = int(RunState.mods.get("arc_level", 0))
	if arc_lvl > 0 and _hit_counter % 3 == 0:
		var jumped: int = 0
		for other in get_tree().get_nodes_in_group("enemies"):
			if other == enemy or not is_instance_valid(other):
				continue
			if other is Node3D and other.global_position.distance_to(enemy.global_position) < 7.5:
				HitBeam3D.spawn(world_root, enemy.global_position + Vector3.UP, other.global_position + Vector3.UP, Color(0.22, 0.74, 0.97), 0.035, 0.25)
				if other.has_method("apply_damage"):
					other.call("apply_damage", 38.0 * arc_lvl, Vector3.ZERO, peer_id, false)
				jumped += 1
				if jumped >= 2:
					break


func _trigger_splash(center: Vector3, radius: float, dmg: float, ignore: Object, peer_id: int, world_root: Node) -> void:
	for other in get_tree().get_nodes_in_group("enemies"):
		if other == ignore or not is_instance_valid(other):
			continue
		if other is Node3D and other.global_position.distance_to(center) <= radius:
			HitBeam3D.spawn(world_root, center, other.global_position + Vector3.UP, Color(0.98, 0.45, 0.09), 0.04, 0.22)
			if other.has_method("apply_damage"):
				other.call("apply_damage", dmg, (other.global_position - center).normalized() * 7.0, peer_id, false)
