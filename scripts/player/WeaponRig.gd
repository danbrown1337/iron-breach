class_name WeaponRig
extends Node3D
## Modern PBR DOOM / Quake Demon-Slayer Arsenal (4 iconic weapons + Right-Click Alt-Fires):
## [0] SUPER SHOTGUN  (10-pellet steel double-barrel; Alt: Meatshot 2x burst)
## [1] SUPER NAILGUN  (Classic Quake perforated rapid nail-stream; Alt: 5-nail fan)
## [2] RUNIC RAILGUN  (Piercing crimson-rune beam; Alt: 1.5x Overcharged beam)
## [3] ROCKET LAUNCHER(Hellfire warhead — blows open Cracked Secret Walls & Rocket-Jumps!; Alt: Airburst)
## All weapons also trigger shootable RuneSwitch3D crystals and break SecretWall3D masonry!

signal weapon_switched(weapon_index: int, weapon_name: String)
signal hit_confirmed(is_kill: bool)
signal shake_requested(amount: float)

const WEAPON_DEFS: Array[Dictionary] = [
	{"name": "SUPER SHOTGUN",    "short": "SHOTGUN", "cd": 0.58, "color": Color(0.96, 0.58, 0.12)},
	{"name": "SUPER NAILGUN",    "short": "NAILGUN", "cd": 0.11, "color": Color(0.32, 0.82, 0.98)},
	{"name": "RUNIC RAILGUN",    "short": "RAILGUN", "cd": 0.88, "color": Color(0.98, 0.26, 0.24)},
	{"name": "ROCKET LAUNCHER",  "short": "ROCKET",  "cd": 0.80, "color": Color(1.0, 0.46, 0.10)},
]

var current_weapon: int = 0
var fire_cd: float = 0.0
var recoil_offset: float = 0.0
var muzzle_timer: float = 0.0
var _hit_counter: int = 0

var _models: Array[Node3D] = []
var _muzzle_light: OmniLight3D
var _muzzle_point: Marker3D
var _base_pos: Vector3 = Vector3(0.28, -0.25, -0.52)


func _ready() -> void:
	position = _base_pos
	_build_pbr_viewmodels()
	_muzzle_point = Marker3D.new()
	_muzzle_point.position = Vector3(0.0, 0.04, -0.58)
	add_child(_muzzle_point)

	_muzzle_light = OmniLight3D.new()
	_muzzle_light.position = Vector3(0.0, 0.05, -0.62)
	_muzzle_light.omni_range = 10.0
	_muzzle_light.light_energy = 0.0
	add_child(_muzzle_light)

	# Tactical shoulder/weapon flashlight to catch 1024x1024 stone normals & wet puddles!
	var lamp := SpotLight3D.new()
	lamp.position = Vector3(-0.18, 0.14, -0.25)
	lamp.light_color = Color(1.0, 0.94, 0.84)
	lamp.light_energy = 2.4
	lamp.light_volumetric_fog_energy = 1.6
	lamp.spot_range = 24.0
	lamp.spot_angle = 44.0
	lamp.shadow_enabled = true
	add_child(lamp)

	select_weapon(0)


func _build_pbr_viewmodels() -> void:
	var steel := PBRMaterialLib.get_carved_iron(Color(0.90, 0.92, 0.96))
	var dark_iron := PBRMaterialLib.get_carved_iron(Color(0.64, 0.65, 0.70))
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.40, 0.22, 0.12)
	wood.roughness = 0.62

	# [0] SUPER SHOTGUN (or drop-in res://assets/models/weapons/super_shotgun.glb)
	var sg: Node3D = AssetLoader.try_instantiate_model("res://assets/models/weapons/super_shotgun.glb")
	if sg == null:
		sg = Node3D.new()
		_add_cyl(sg, Vector3(-0.042, 0.025, -0.20), 0.028, 0.64, steel)
		_add_cyl(sg, Vector3( 0.042, 0.025, -0.20), 0.028, 0.64, steel)
		_add_box(sg, Vector3(0.0, -0.04, 0.02), Vector3(0.15, 0.09, 0.36), wood)
		_add_box(sg, Vector3(0.0, 0.058, -0.46), Vector3(0.018, 0.018, 0.03), PBRMaterialLib.get_carved_iron(Color(0.95, 0.65, 0.25), Color(1.0, 0.6, 0.12)))
	add_child(sg)
	_models.append(sg)

	# [1] QUAKE SUPER NAILGUN (or drop-in res://assets/models/weapons/super_nailgun.glb)
	var ng: Node3D = AssetLoader.try_instantiate_model("res://assets/models/weapons/super_nailgun.glb")
	if ng == null:
		ng = Node3D.new()
		_add_box(ng, Vector3(0.0, 0.0, -0.04), Vector3(0.16, 0.15, 0.36), dark_iron)
		for ox in [-0.04, 0.04]:
			for oy in [-0.035, 0.035]:
				_add_cyl(ng, Vector3(ox, oy, -0.34), 0.018, 0.44, steel)
		_add_box(ng, Vector3(0.0, 0.085, -0.10), Vector3(0.07, 0.03, 0.22), PBRMaterialLib.get_carved_iron(Color(0.55, 0.72, 0.85), Color(0.24, 0.80, 1.0)))
	add_child(ng)
	_models.append(ng)

	# [2] RUNIC RAILGUN (or drop-in res://assets/models/weapons/runic_railgun.glb)
	var rg: Node3D = AssetLoader.try_instantiate_model("res://assets/models/weapons/runic_railgun.glb")
	if rg == null:
		rg = Node3D.new()
		_add_box(rg, Vector3(-0.062, 0.0, -0.22), Vector3(0.045, 0.085, 0.78), steel)
		_add_box(rg, Vector3( 0.062, 0.0, -0.22), Vector3(0.045, 0.085, 0.78), steel)
		_add_box(rg, Vector3(0.0, 0.0, -0.20), Vector3(0.045, 0.04, 0.68), PBRMaterialLib.get_carved_iron(Color(0.85, 0.35, 0.35), Color(1.0, 0.26, 0.22)))
	add_child(rg)
	_models.append(rg)

	# [3] HELLFIRE ROCKET LAUNCHER (or drop-in res://assets/models/weapons/rocket_launcher.glb)
	var rl: Node3D = AssetLoader.try_instantiate_model("res://assets/models/weapons/rocket_launcher.glb")
	if rl == null:
		rl = Node3D.new()
		_add_cyl(rl, Vector3(0.02, 0.02, -0.18), 0.095, 0.74, dark_iron)
		_add_cyl(rl, Vector3(0.02, 0.02, -0.48), 0.11, 0.12, PBRMaterialLib.get_carved_iron(Color(0.92, 0.55, 0.25), Color(1.0, 0.45, 0.10)))
	add_child(rl)
	_models.append(rl)


func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


func _add_cyl(parent: Node3D, pos: Vector3, rad: float, h: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rad
	cm.bottom_radius = rad
	cm.height = h
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees.x = 90.0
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
		_muzzle_light.light_energy = maxf(0.0, muzzle_timer * 36.0)
	else:
		_muzzle_light.light_energy = 0.0

	var sway_x: float = cos(bob_phase * 0.5) * minf(0.025, move_speed * 0.002)
	var sway_y: float = absf(sin(bob_phase)) * minf(0.022, move_speed * 0.0018)
	position = _base_pos + Vector3(sway_x, -sway_y, recoil_offset * 0.14)
	rotation.x = recoil_offset * 0.22


func can_fire() -> bool:
	return fire_cd <= 0.0


func fire(camera: Camera3D, shooter_peer_id: int, world_root: Node, damage_mult: float, rof_mult: float, is_alt: bool = false, _shooter: Node3D = null) -> void:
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
		0: # SUPER SHOTGUN
			fire_cd = float(def["cd"]) * (1.45 if is_alt else 1.0) * g_rof
			recoil_offset = 1.45 if is_alt else 1.0
			shake_requested.emit(0.26 if is_alt else 0.16)
			AudioSynth.play("shotgun", 0.08 if is_alt else 0.05)
			var pellets: int = (int(mods.get("shotgun_pellets", 8)) + 2) * (2 if is_alt else 1)
			var base_dmg: float = float(mods.get("shotgun_dmg", 18.0)) * g_dmg
			var spread_lim: float = (0.07 if is_alt else 0.08) * float(mods.get("shotgun_spread_mult", 1.0))
			var space_state := camera.get_world_3d().direct_space_state
			for _i in range(pellets):
				var dir: Vector3 = (cam_fwd + cam_right * randf_range(-spread_lim, spread_lim) + cam_up * randf_range(-0.055, 0.055)).normalized()
				_fire_hitscan_ray(space_state, cam_pos, dir, 45.0, base_dmg, 9.0 if is_alt else 4.5, shooter_peer_id, world_root)

		1: # QUAKE SUPER NAILGUN
			var p_spd: float = 38.0 * float(mods.get("plasma_speed_mult", 1.0))
			var p_dmg: float = float(mods.get("plasma_dmg_mult", 1.0)) * g_dmg
			if is_alt:
				fire_cd = 0.52 * float(mods.get("plasma_rof_mult", 1.0)) * g_rof
				recoil_offset = 0.80
				shake_requested.emit(0.14)
				AudioSynth.play("plasma", 0.05, -1.0)
				for k in range(-2, 3):
					var dir: Vector3 = (cam_fwd + cam_right * (float(k) * 0.085)).normalized()
					_spawn_bolt(world_root, muzzle_pos + dir * 0.35, dir * p_spd, 24.0 * p_dmg, shooter_peer_id, def["color"], int(mods.get("plasma_pierce", 0)), false)
			else:
				fire_cd = float(def["cd"]) * float(mods.get("plasma_rof_mult", 1.0)) * g_rof
				recoil_offset = 0.30
				shake_requested.emit(0.045)
				AudioSynth.play("plasma", 0.14)
				var dir: Vector3 = (cam_fwd + cam_right * randf_range(-0.014, 0.014)).normalized()
				_spawn_bolt(world_root, muzzle_pos + dir * 0.3, dir * p_spd, 26.0 * p_dmg, shooter_peer_id, def["color"], int(mods.get("plasma_pierce", 0)), false)

		2: # RUNIC RAILGUN
			fire_cd = float(def["cd"]) * float(mods.get("rail_cd_mult", 1.0)) * (1.35 if is_alt else 1.0) * g_rof
			recoil_offset = 1.55 if is_alt else 1.25
			shake_requested.emit(0.30 if is_alt else 0.22)
			AudioSynth.play("railgun")
			var rail_dmg: float = float(mods.get("rail_dmg", 120.0)) * (1.5 if is_alt else 1.0) * g_dmg
			var beam_col: Color = Color(1.0, 0.78, 0.20) if is_alt else def["color"]
			var space_state := camera.get_world_3d().direct_space_state
			var end_pos: Vector3 = cam_pos + cam_fwd * 90.0

			# Check shootable world objects (RuneSwitch3D / SecretWall3D / walls)
			var wall_q := PhysicsRayQueryParameters3D.create(cam_pos, end_pos, 1)
			var wall_hit: Dictionary = space_state.intersect_ray(wall_q)
			if not wall_hit.is_empty():
				end_pos = wall_hit["position"]
				var wcol: Object = wall_hit["collider"]
				if wcol is Node3D and wcol.has_method("apply_damage"):
					wcol.call("apply_damage", rail_dmg, cam_fwd * 6.0, shooter_peer_id, false)

			HitBeam3D.spawn(world_root, muzzle_pos, end_pos, beam_col, 0.08 if is_alt else 0.055, 0.45)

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
					if collider.is_in_group("enemies"):
						_on_enemy_struck(collider as Node3D, killed, shooter_peer_id, world_root)

		3: # HELLFIRE ROCKET LAUNCHER (Blasts open Cracked Secret Walls + Rocket-Jumping!)
			fire_cd = float(def["cd"]) * g_rof
			recoil_offset = 1.35
			shake_requested.emit(0.24)
			AudioSynth.play("rocket")
			var r_dmg: float = 120.0 * float(mods.get("rocket_dmg_mult", 1.0)) * g_dmg
			_spawn_bolt(world_root, muzzle_pos + cam_fwd * 0.45, cam_fwd * 24.0, r_dmg, shooter_peer_id, def["color"], 0, true)


func _spawn_bolt(world_root: Node, pos: Vector3, vel: Vector3, dmg: float, peer_id: int, col: Color, pierce: int, rocket: bool) -> Projectile3D:
	var bolt := Projectile3D.new()
	bolt.is_player_owned = true
	bolt.is_rocket = rocket
	bolt.blast_radius = 6.2 if rocket else 0.0
	bolt.radius = 0.28 if rocket else 0.20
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
	if col is Node3D and col.has_method("apply_damage"):
		var killed: bool = bool(col.call("apply_damage", dmg, dir * knock, peer_id, true))
		if col.is_in_group("enemies"):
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
