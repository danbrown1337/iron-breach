class_name WeaponRig
extends Node3D
## Modular 6-weapon first-person rig with primary & Right-Click Alt-Fires + Camera Screen Shake:
## [0] SG-88 Super Shotgun  (Alt: Double-Barrel Meatshot 2x burst)
## [1] MK-IV Plasma Carbine (Alt: 5-bolt Plasma Nova fan)
## [2] Q-9 Railgun          (Alt: 1.5x Overcharged Piercer)
## [3] M-12 Rocket Launcher (Alt: Mid-Air Airburst Detonation; Rocket-Jumping!)
## [4] FK-7 Flak Cannon     (Primary: 7 bouncing shrapnel shards; Alt: Bursting Flak Shell!)
## [5] VOLT-X Lightning Gun (Primary: Continuous tracking lightning beam; Alt: Ball Lightning Orb!)

signal weapon_switched(weapon_index: int, weapon_name: String)
signal hit_confirmed(is_kill: bool)
signal shake_requested(amount: float)

const WEAPON_DEFS: Array[Dictionary] = [
	{"name": "SG-88 SUPER SHOTGUN", "short": "SG-88", "cd": 0.60, "color": Color(0.96, 0.62, 0.04)},
	{"name": "MK-IV PLASMA CARBINE", "short": "MK-IV", "cd": 0.13, "color": Color(0.22, 0.74, 0.97)},
	{"name": "Q-9 RAILGUN", "short": "RAIL", "cd": 0.90, "color": Color(0.98, 0.44, 0.52)},
	{"name": "M-12 ROCKET LAUNCHER", "short": "M-12", "cd": 0.82, "color": Color(0.98, 0.45, 0.09)},
	{"name": "FK-7 FLAK CANNON", "short": "FLAK", "cd": 0.66, "color": Color(1.0, 0.72, 0.14)},
	{"name": "VOLT-X LIGHTNING GUN", "short": "VOLT", "cd": 0.085, "color": Color(0.32, 0.90, 1.0)},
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
	# [0] SG-88 Super Shotgun
	var sg := Node3D.new()
	_add_box(sg, Vector3(-0.045, 0.02, -0.18), Vector3(0.06, 0.06, 0.62), Color(0.22, 0.23, 0.26))
	_add_box(sg, Vector3(0.045, 0.02, -0.18), Vector3(0.06, 0.06, 0.62), Color(0.22, 0.23, 0.26))
	_add_box(sg, Vector3(0.0, -0.04, 0.02), Vector3(0.16, 0.09, 0.34), Color(0.45, 0.22, 0.08))
	_add_box(sg, Vector3(0.0, 0.06, -0.45), Vector3(0.02, 0.02, 0.03), Color(0.96, 0.62, 0.04), true)
	add_child(sg)
	_models.append(sg)

	# [1] MK-IV Plasma Carbine
	var pl := Node3D.new()
	_add_box(pl, Vector3(0.0, 0.0, -0.10), Vector3(0.14, 0.14, 0.58), Color(0.16, 0.20, 0.27))
	for i in range(3):
		_add_box(pl, Vector3(0.0, 0.03, -0.32 + i * 0.12), Vector3(0.155, 0.04, 0.05), Color(0.22, 0.74, 0.97), true)
	add_child(pl)
	_models.append(pl)

	# [2] Q-9 Railgun
	var rg := Node3D.new()
	_add_box(rg, Vector3(-0.065, 0.0, -0.22), Vector3(0.045, 0.09, 0.78), Color(0.25, 0.25, 0.29))
	_add_box(rg, Vector3(0.065, 0.0, -0.22), Vector3(0.045, 0.09, 0.78), Color(0.25, 0.25, 0.29))
	_add_box(rg, Vector3(0.0, 0.0, -0.20), Vector3(0.05, 0.04, 0.68), Color(0.98, 0.44, 0.52), true)
	add_child(rg)
	_models.append(rg)

	# [3] M-12 Rocket Launcher
	var rl := Node3D.new()
	_add_box(rl, Vector3(0.02, 0.02, -0.16), Vector3(0.19, 0.19, 0.72), Color(0.24, 0.27, 0.22))
	_add_box(rl, Vector3(0.02, 0.02, -0.46), Vector3(0.22, 0.22, 0.10), Color(0.88, 0.48, 0.06))
	_add_box(rl, Vector3(0.02, 0.13, -0.24), Vector3(0.05, 0.05, 0.18), Color(0.98, 0.35, 0.15), true)
	add_child(rl)
	_models.append(rl)

	# [4] FK-7 Flak Cannon (Wide industrial yellow-plated shredder mouth)
	var fk := Node3D.new()
	_add_box(fk, Vector3(0.0, 0.0, -0.12), Vector3(0.24, 0.17, 0.52), Color(0.20, 0.20, 0.22))
	_add_box(fk, Vector3(0.0, 0.0, -0.36), Vector3(0.28, 0.20, 0.14), Color(0.86, 0.58, 0.06))
	_add_box(fk, Vector3(0.0, 0.0, -0.42), Vector3(0.18, 0.10, 0.06), Color(1.0, 0.76, 0.18), true)
	add_child(fk)
	_models.append(fk)

	# [5] VOLT-X Lightning Gun (Three Tesla emitter prongs + glowing arc capacitor)
	var vl := Node3D.new()
	_add_box(vl, Vector3(0.0, -0.02, -0.08), Vector3(0.15, 0.14, 0.48), Color(0.15, 0.19, 0.26))
	_add_box(vl, Vector3(-0.07, 0.03, -0.36), Vector3(0.03, 0.03, 0.32), Color(0.70, 0.76, 0.84))
	_add_box(vl, Vector3(0.07, 0.03, -0.36), Vector3(0.03, 0.03, 0.32), Color(0.70, 0.76, 0.84))
	_add_box(vl, Vector3(0.0, -0.04, -0.36), Vector3(0.03, 0.03, 0.32), Color(0.70, 0.76, 0.84))
	_add_box(vl, Vector3(0.0, 0.02, -0.32), Vector3(0.07, 0.07, 0.22), Color(0.32, 0.90, 1.0), true)
	add_child(vl)
	_models.append(vl)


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


func fire(camera: Camera3D, shooter_peer_id: int, world_root: Node, damage_mult: float, rof_mult: float, is_alt: bool = false) -> void:
	if is_alt and current_weapon == 3:
		var detonated_any: bool = false
		for r in get_tree().get_nodes_in_group("active_rockets"):
			if is_instance_valid(r) and int(r.get("shooter_peer_id")) == shooter_peer_id and r.has_method("detonate"):
				r.call("detonate", 1.25)
				detonated_any = true
		if detonated_any:
			recoil_offset = 0.35
			shake_requested.emit(0.24)
			return

	if not can_fire():
		return

	var mods: Dictionary = RunState.mods
	var g_dmg: float = float(mods.get("global_dmg_mult", 1.0)) * damage_mult
	var g_rof: float = float(mods.get("global_rof_mult", 1.0)) * rof_mult
	var def: Dictionary = WEAPON_DEFS[current_weapon]
	var muzzle_pos: Vector3 = _muzzle_point.global_position
	var cam_pos: Vector3 = camera.global_position
	var cam_fwd: Vector3 = -camera.global_transform.basis.z
	var cam_right: Vector3 = camera.global_transform.basis.x
	var cam_up: Vector3 = camera.global_transform.basis.y

	_muzzle_light.light_color = def["color"]
	muzzle_timer = 0.11

	match current_weapon:
		0: # SG-88 SUPER SHOTGUN
			fire_cd = float(def["cd"]) * (1.45 if is_alt else 1.0) * g_rof
			recoil_offset = 1.45 if is_alt else 1.0
			shake_requested.emit(0.26 if is_alt else 0.16)
			AudioSynth.play("shotgun", 0.08 if is_alt else 0.05)
			var pellets: int = int(mods.get("shotgun_pellets", 8)) * (2 if is_alt else 1)
			var base_dmg: float = float(mods.get("shotgun_dmg", 18.0)) * g_dmg
			var knock_amt: float = (9.0 if is_alt else 4.5) * float(mods.get("shotgun_knock_mult", 1.0))
			var spread_lim: float = (0.075 if is_alt else 0.085) * float(mods.get("shotgun_spread_mult", 1.0))
			var space_state := camera.get_world_3d().direct_space_state
			for _i in range(pellets):
				var spread_x: float = randf_range(-spread_lim, spread_lim)
				var spread_y: float = randf_range(-0.06, 0.06) * float(mods.get("shotgun_spread_mult", 1.0))
				var dir: Vector3 = (cam_fwd + cam_right * spread_x + cam_up * spread_y).normalized()
				_fire_hitscan_ray(space_state, cam_pos, dir, 40.0, base_dmg, knock_amt, shooter_peer_id, world_root)

		1: # MK-IV PLASMA CARBINE
			var p_spd: float = 34.0 * float(mods.get("plasma_speed_mult", 1.0))
			var p_dmg: float = float(mods.get("plasma_dmg_mult", 1.0)) * g_dmg
			if is_alt:
				fire_cd = 0.58 * float(mods.get("plasma_rof_mult", 1.0)) * g_rof
				recoil_offset = 0.85
				shake_requested.emit(0.14)
				AudioSynth.play("plasma", 0.04, -1.0)
				for k in range(-2, 3):
					var dir: Vector3 = (cam_fwd + cam_right * (float(k) * 0.095)).normalized()
					_spawn_bolt(world_root, muzzle_pos + dir * 0.35, dir * p_spd, 22.0 * p_dmg, shooter_peer_id, def["color"], int(mods.get("plasma_pierce", 0)), false)
			else:
				fire_cd = float(def["cd"]) * float(mods.get("plasma_rof_mult", 1.0)) * g_rof
				recoil_offset = 0.35
				shake_requested.emit(0.05)
				AudioSynth.play("plasma", 0.12)
				var dir: Vector3 = (cam_fwd + cam_right * randf_range(-0.015, 0.015)).normalized()
				_spawn_bolt(world_root, muzzle_pos + dir * 0.3, dir * p_spd, 26.0 * p_dmg, shooter_peer_id, def["color"], int(mods.get("plasma_pierce", 0)), false)

		2: # Q-9 RAILGUN
			fire_cd = float(def["cd"]) * float(mods.get("rail_cd_mult", 1.0)) * (1.35 if is_alt else 1.0) * g_rof
			recoil_offset = 1.55 if is_alt else 1.25
			shake_requested.emit(0.32 if is_alt else 0.22)
			AudioSynth.play("railgun")
			var rail_dmg: float = float(mods.get("rail_dmg", 120.0)) * (1.5 if is_alt else 1.0) * g_dmg
			var beam_col: Color = Color(1.0, 0.82, 0.22) if is_alt else def["color"]
			var space_state := camera.get_world_3d().direct_space_state
			var end_pos: Vector3 = cam_pos + cam_fwd * 90.0

			var wall_q := PhysicsRayQueryParameters3D.create(cam_pos, end_pos, 1)
			var wall_hit: Dictionary = space_state.intersect_ray(wall_q)
			if not wall_hit.is_empty():
				end_pos = wall_hit["position"]

			HitBeam3D.spawn(world_root, muzzle_pos, end_pos, beam_col, 0.085 if is_alt else 0.055, 0.48)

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
					var blast_lvl: int = int(mods.get("rail_blast", 0))
					if blast_lvl > 0:
						AudioSynth.play("explosion")
						var b_rad: float = 5.5 * float(mods.get("rocket_radius_mult", 1.0))
						ExplosionVFX3D.spawn(world_root, hit["position"], b_rad, Color(0.98, 0.45, 0.09))
						_trigger_splash(hit["position"], b_rad, 70.0 * blast_lvl, collider, shooter_peer_id, world_root)

		3: # M-12 ROCKET LAUNCHER
			fire_cd = float(def["cd"]) * g_rof
			recoil_offset = 1.35
			shake_requested.emit(0.24)
			AudioSynth.play("rocket")
			var r_dmg: float = 115.0 * float(mods.get("rocket_dmg_mult", 1.0)) * g_dmg
			_spawn_bolt(world_root, muzzle_pos + cam_fwd * 0.45, cam_fwd * 24.0, r_dmg, shooter_peer_id, def["color"], 0, true)

		4: # FK-7 FLAK CANNON (Primary: 7 bouncing shards; Alt: Bursting gravity Flak Shell)
			if is_alt:
				fire_cd = 0.88 * g_rof
				recoil_offset = 1.25
				shake_requested.emit(0.22)
				AudioSynth.play("flak", 0.05)
				var shell := Projectile3D.new()
				shell.is_player_owned = true
				shell.is_flak_shell = true
				shell.gravity_scale = 0.95
				shell.shooter_peer_id = shooter_peer_id
				shell.damage = 78.0 * g_dmg
				shell.projectile_color = def["color"]
				shell.radius = 0.28
				shell.life = 2.4
				shell.velocity = (cam_fwd + Vector3.UP * 0.22).normalized() * 21.0
				world_root.add_child(shell)
				shell.global_position = muzzle_pos + cam_fwd * 0.4
			else:
				fire_cd = float(def["cd"]) * g_rof
				recoil_offset = 1.05
				shake_requested.emit(0.18)
				AudioSynth.play("flak", 0.1)
				for _i in range(7):
					var dir: Vector3 = (cam_fwd + cam_right * randf_range(-0.11, 0.11) + cam_up * randf_range(-0.08, 0.08)).normalized()
					var shard := Projectile3D.new()
					shard.is_player_owned = true
					shard.bounces_left = 2
					shard.gravity_scale = 0.35
					shard.shooter_peer_id = shooter_peer_id
					shard.damage = 22.0 * g_dmg
					shard.projectile_color = def["color"]
					shard.radius = 0.16
					shard.life = 1.65
					shard.velocity = dir * 29.0
					world_root.add_child(shard)
					shard.global_position = muzzle_pos + dir * 0.35

		5: # VOLT-X LIGHTNING GUN (Primary: Quake III tracking Shaft beam; Alt: Ball Lightning Orb)
			if is_alt:
				fire_cd = 1.15 * g_rof
				recoil_offset = 0.9
				shake_requested.emit(0.16)
				AudioSynth.play("lightning", 0.04, 0.0)
				var orb := Projectile3D.new()
				orb.is_player_owned = true
				orb.is_ball_lightning = true
				orb.shooter_peer_id = shooter_peer_id
				orb.damage = 24.0 * g_dmg
				orb.projectile_color = def["color"]
				orb.radius = 0.45
				orb.life = 3.2
				orb.velocity = cam_fwd * 8.5
				world_root.add_child(orb)
				orb.global_position = muzzle_pos + cam_fwd * 0.6
			else:
				fire_cd = float(def["cd"]) * g_rof
				recoil_offset = 0.16
				shake_requested.emit(0.035)
				AudioSynth.play("lightning", 0.18, -7.0)
				var space_state := camera.get_world_3d().direct_space_state
				var end_pos: Vector3 = cam_pos + cam_fwd * 24.0
				var q := PhysicsRayQueryParameters3D.create(cam_pos, end_pos, 1 | 4)
				var hit: Dictionary = space_state.intersect_ray(q)
				if not hit.is_empty():
					end_pos = hit["position"]
					var col: Object = hit["collider"]
					if col is Node3D and col.is_in_group("enemies") and col.has_method("apply_damage"):
						var killed: bool = bool(col.call("apply_damage", 16.5 * g_dmg, cam_fwd * 2.2, shooter_peer_id, true))
						_on_enemy_struck(col as Node3D, killed, shooter_peer_id, world_root)
				# Slight jagged midpoint visual
				var mid: Vector3 = (muzzle_pos + end_pos) * 0.5 + Vector3(randf_range(-0.18, 0.18), randf_range(-0.18, 0.18), randf_range(-0.18, 0.18))
				HitBeam3D.spawn(world_root, muzzle_pos, mid, def["color"], 0.038, 0.09)
				HitBeam3D.spawn(world_root, mid, end_pos, Color(0.85, 0.98, 1.0), 0.032, 0.09)


func _spawn_bolt(world_root: Node, pos: Vector3, vel: Vector3, dmg: float, peer_id: int, col: Color, pierce: int, rocket: bool) -> Projectile3D:
	var bolt := Projectile3D.new()
	bolt.is_player_owned = true
	bolt.is_rocket = rocket
	bolt.blast_radius = 6.0 if rocket else 0.0
	bolt.radius = 0.28 if rocket else 0.22
	bolt.shooter_peer_id = peer_id
	bolt.damage = dmg
	bolt.pierce_left = pierce
	bolt.projectile_color = col
	bolt.velocity = vel
	world_root.add_child(bolt)
	bolt.global_position = pos
	return bolt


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


func _trigger_splash(center: Vector3, radius: float, dmg: float, ignore: Object, peer_id: int, world_root: Node) -> void:
	for other in get_tree().get_nodes_in_group("enemies"):
		if other == ignore or not is_instance_valid(other):
			continue
		if other is Node3D and other.global_position.distance_to(center) <= radius:
			HitBeam3D.spawn(world_root, center, other.global_position + Vector3.UP, Color(0.98, 0.45, 0.09), 0.04, 0.22)
			if other.has_method("apply_damage"):
				other.call("apply_damage", dmg, (other.global_position - center).normalized() * 7.0, peer_id, false)
