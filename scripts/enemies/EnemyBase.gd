class_name EnemyBase
extends CharacterBody3D
## 3D Neo-Retro Enemy supporting 5 archetypes: imp, trooper, brute, drone, boss (Warden-09).

signal died(enemy: EnemyBase, is_boss: bool, score_value: int)
signal boss_hp_changed(hp: float, max_hp: float)

const ARCHETYPES: Dictionary = {
	"imp": {
		"hp": 60.0, "speed": 6.4, "scale": 1.0, "hover": 0.0,
		"atk_cd": 1.45, "dmg": 11.0, "score": 120, "label": "SKITTER IMP",
		"body_color": Color(0.62, 0.11, 0.11), "glow_color": Color(0.98, 0.78, 0.16),
	},
	"trooper": {
		"hp": 90.0, "speed": 5.0, "scale": 1.08, "hover": 0.0,
		"atk_cd": 1.50, "dmg": 12.0, "score": 160, "label": "IRON TROOPER",
		"body_color": Color(0.32, 0.34, 0.38), "glow_color": Color(0.97, 0.45, 0.09),
	},
	"brute": {
		"hp": 210.0, "speed": 4.4, "scale": 1.45, "hover": 0.0,
		"atk_cd": 1.15, "dmg": 22.0, "score": 300, "label": "BREACHER BRUTE",
		"body_color": Color(0.36, 0.19, 0.13), "glow_color": Color(0.95, 0.25, 0.15),
	},
	"drone": {
		"hp": 75.0, "speed": 5.8, "scale": 0.9, "hover": 2.4,
		"atk_cd": 1.35, "dmg": 13.0, "score": 180, "label": "PHANTOM DRONE",
		"body_color": Color(0.18, 0.24, 0.33), "glow_color": Color(0.96, 0.24, 0.36),
	},
	"dreadnought": {
		"hp": 420.0, "speed": 3.9, "scale": 1.72, "hover": 0.0,
		"atk_cd": 0.92, "dmg": 16.0, "score": 720, "label": "IRON DREADNOUGHT [MINI-BOSS]",
		"body_color": Color(0.24, 0.26, 0.30), "glow_color": Color(0.98, 0.62, 0.08),
	},
	"stalker": {
		"hp": 330.0, "speed": 7.6, "scale": 1.35, "hover": 0.0,
		"atk_cd": 0.78, "dmg": 14.0, "score": 680, "label": "VOID STALKER [MINI-BOSS]",
		"body_color": Color(0.16, 0.18, 0.22), "glow_color": Color(0.22, 0.85, 0.98),
	},
	"boss": {
		"hp": 840.0, "speed": 3.8, "scale": 2.1, "hover": 0.0,
		"atk_cd": 1.0, "dmg": 18.0, "score": 1500, "label": "WARDEN-09 // ARENA TITAN",
		"body_color": Color(0.28, 0.06, 0.06), "glow_color": Color(0.98, 0.68, 0.10),
	},
}

@export var archetype: String = "imp"
var is_boss_tier: bool = false

var hp: float = 60.0
var max_hp: float = 60.0
var move_speed: float = 6.0
var hover_height: float = 0.0
var atk_cd: float = 1.2
var base_atk_cd: float = 1.4
var attack_damage: float = 12.0
var score_value: int = 120
var chill_timer: float = 0.0
var flash_timer: float = 0.0
var strafe_dir: float = 1.0
var strafe_timer: float = 1.5
var knockback_vel: Vector3 = Vector3.ZERO
var _dead: bool = false
var _body_mat: StandardMaterial3D
var _base_body_color: Color = Color.DARK_RED


func configure(type_name: String, sector: int, player_count: int = 1) -> void:
	archetype = type_name if ARCHETYPES.has(type_name) else "imp"
	is_boss_tier = archetype == "boss" or archetype == "dreadnought" or archetype == "stalker"
	var d: Dictionary = ARCHETYPES[archetype]
	var sector_scale: float = 1.0 + float(sector - 1) * 0.24
	var coop_scale: float = 1.0 + float(maxi(0, player_count - 1)) * 0.45
	max_hp = roundf(float(d["hp"]) * sector_scale * coop_scale)
	hp = max_hp
	move_speed = float(d["speed"])
	hover_height = float(d["hover"])
	base_atk_cd = float(d["atk_cd"])
	atk_cd = randf_range(0.6, base_atk_cd)
	attack_damage = float(d["dmg"])
	score_value = int(d["score"])
	_base_body_color = d["body_color"]
	scale = Vector3.ONE * float(d["scale"])
	strafe_dir = -1.0 if randf() < 0.5 else 1.0


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 4
	_build_visual_rig()


func _build_visual_rig() -> void:
	var visual: Node3D = get_node_or_null("Visual")
	if visual == null:
		visual = Node3D.new()
		visual.name = "Visual"
		add_child(visual)

	var d: Dictionary = ARCHETYPES.get(archetype, ARCHETYPES["imp"])
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = d["body_color"]
	_body_mat.roughness = 0.72
	_body_mat.metallic = 0.25

	var glow_mat := StandardMaterial3D.new()
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.albedo_color = d["glow_color"]

	if archetype == "drone":
		var hull := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.52
		sm.height = 1.04
		sm.radial_segments = 8
		sm.rings = 5
		hull.mesh = sm
		hull.material_override = _body_mat
		hull.position = Vector3(0.0, 1.0, 0.0)
		visual.add_child(hull)

		var eye := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.45, 0.28, 0.22)
		eye.mesh = em
		eye.material_override = glow_mat
		eye.position = Vector3(0.0, 1.0, -0.45)
		visual.add_child(eye)
	else:
		# Chunky boomer-shooter humanoid/titan silhouette
		var torso := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(0.86, 0.95, 0.55)
		torso.mesh = tm
		torso.material_override = _body_mat
		torso.position = Vector3(0.0, 1.15, 0.0)
		visual.add_child(torso)

		var head := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.50, 0.44, 0.48)
		head.mesh = hm
		head.material_override = _body_mat
		head.position = Vector3(0.0, 1.88, 0.0)
		visual.add_child(head)

		var visor := MeshInstance3D.new()
		var vm := BoxMesh.new()
		vm.size = Vector3(0.42, 0.14, 0.12)
		visor.mesh = vm
		visor.material_override = glow_mat
		visor.position = Vector3(0.0, 1.90, -0.22)
		visual.add_child(visor)

		var core := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.32, 0.28, 0.12)
		core.mesh = cm
		core.material_override = glow_mat
		core.position = Vector3(0.0, 1.18, -0.26)
		visual.add_child(core)

		for side in [-0.24, 0.24]:
			var leg := MeshInstance3D.new()
			var lm := BoxMesh.new()
			lm.size = Vector3(0.28, 0.70, 0.32)
			leg.mesh = lm
			leg.material_override = _body_mat
			leg.position = Vector3(side, 0.35, 0.0)
			visual.add_child(leg)


func _physics_process(delta: float) -> void:
	if _dead or not RunState.in_run:
		return

	if flash_timer > 0.0:
		flash_timer -= delta
		if flash_timer <= 0.0 and _body_mat:
			_body_mat.albedo_color = Color(0.35, 0.78, 0.98) if chill_timer > 0.0 else _base_body_color

	if chill_timer > 0.0:
		chill_timer -= delta
		if chill_timer <= 0.0 and flash_timer <= 0.0 and _body_mat:
			_body_mat.albedo_color = _base_body_color

	if not SteamNet.is_host():
		return

	var target: Node3D = _find_nearest_player()
	if target == null:
		return

	var slow_mult: float = 0.55 if chill_timer > 0.0 else 1.0
	var to_target: Vector3 = target.global_position - global_position
	var flat_to := Vector3(to_target.x, 0.0, to_target.z)
	var dist: float = maxf(0.001, flat_to.length())
	var dir: Vector3 = flat_to / dist

	# Face target cleanly
	var target_yaw: float = atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 9.0))

	strafe_timer -= delta
	if strafe_timer <= 0.0:
		strafe_dir *= -1.0
		strafe_timer = randf_range(1.0, 2.4)

	var desired_dist: float = 2.0 if archetype == "brute" else (5.5 if archetype == "imp" else 10.5)
	var move_vec := Vector3.ZERO
	if dist > desired_dist:
		move_vec += dir
	elif dist < desired_dist * 0.65 and archetype != "brute":
		move_vec -= dir * 0.6
	if archetype != "brute":
		var right := Vector3(-dir.z, 0.0, dir.x)
		move_vec += right * strafe_dir * 0.65

	if move_vec.length_squared() > 0.01:
		move_vec = move_vec.normalized() * move_speed * slow_mult

	knockback_vel = knockback_vel.lerp(Vector3.ZERO, minf(1.0, delta * 7.5))
	velocity.x = move_vec.x + knockback_vel.x
	velocity.z = move_vec.z + knockback_vel.z

	if hover_height > 0.0:
		var goal_y: float = hover_height + sin(Time.get_ticks_msec() * 0.004 + global_position.x) * 0.35
		velocity.y = (goal_y - global_position.y) * 4.0
	else:
		if not is_on_floor():
			velocity.y -= 20.0 * delta
		else:
			velocity.y = 0.0

	move_and_slide()

	# SOLAR VOID RING-OUT!! Instant 3x score kill when knocked through shattered floor tiles!
	if global_position.y < -5.5:
		trigger_ring_out()
		return

	# Attacks
	atk_cd -= delta * slow_mult
	if atk_cd <= 0.0:
		if archetype == "brute" and dist < 2.8:
			atk_cd = base_atk_cd
			if target.has_method("apply_damage"):
				target.call("apply_damage", attack_damage)
		elif dist < 28.0:
			atk_cd = base_atk_cd * randf_range(0.85, 1.15)
			_fire_at(target.global_position + Vector3(0.0, 1.1, 0.0))


func apply_external_pull(vec: Vector3) -> void:
	knockback_vel += vec


func trigger_ring_out() -> void:
	if _dead:
		return
	_dead = true
	AudioSynth.play("kill", 0.02, 2.0)
	RunState.trigger_callout("RING-OUT!! +3x STYLE")
	RunState.register_kill(score_value * 3, archetype == "boss")
	died.emit(self, is_boss_tier, score_value * 3)
	queue_free()


func _fire_at(aim_pos: Vector3) -> void:
	var origin: Vector3 = global_position + Vector3(0.0, 1.3 * scale.y, 0.0)
	var base_dir: Vector3 = (aim_pos - origin).normalized()
	var shots: int = 3 if archetype == "boss" else (2 if archetype == "dreadnought" else 1)
	var speed: float = 22.0 if (archetype == "drone" or archetype == "stalker") else (16.5 if archetype == "boss" else 15.0)
	var col: Color = Color(0.22, 0.85, 0.98) if archetype == "stalker" else (Color(0.96, 0.24, 0.36) if archetype == "drone" else Color(0.98, 0.45, 0.09))

	for s in range(shots):
		var yaw_off: float = float(s - 1) * 0.18 if shots == 3 else (float(s * 2 - 1) * 0.10 if shots == 2 else randf_range(-0.04, 0.04))
		var shot_dir: Vector3 = base_dir.rotated(Vector3.UP, yaw_off)
		var proj := Projectile3D.new()
		proj.is_player_owned = false
		proj.damage = attack_damage
		proj.projectile_color = col
		proj.radius = 0.32 if is_boss_tier else 0.22
		proj.velocity = shot_dir * speed
		get_parent().add_child(proj)
		proj.global_position = origin + shot_dir * 0.7


func apply_damage(amount: float, knockback: Vector3 = Vector3.ZERO, attacker_peer: int = 1, can_trigger_chill: bool = true, skip_tether: bool = false) -> bool:
	if _dead:
		return false
	var mods: Dictionary = RunState.mods
	var final_dmg: float = amount
	var exec_b: float = float(mods.get("execute_bonus", 0.0))
	if exec_b > 0.0 and (hp / maxf(1.0, max_hp)) <= 0.45:
		final_dmg *= (1.0 + exec_b)
	var boss_b: float = float(mods.get("boss_hunter_bonus", 0.0))
	if boss_b > 0.0 and (archetype == "brute" or is_boss_tier):
		final_dmg *= (1.0 + boss_b)

	hp -= final_dmg
	knockback_vel += knockback * (0.25 if is_boss_tier else 0.75)
	flash_timer = 0.11
	if _body_mat:
		_body_mat.albedo_color = Color(1.0, 0.96, 0.92)

	if can_trigger_chill and int(mods.get("cryo_level", 0)) > 0:
		chill_timer = 2.5 + float(mods["cryo_level"]) * 0.6

	# Propagate 60% shared damage along any active Plasma Tether!
	if not skip_tether:
		for link in get_tree().get_nodes_in_group("tether_links"):
			if is_instance_valid(link) and link.has_method("propagate_damage"):
				link.call("propagate_damage", self, final_dmg, attacker_peer)

	if get_parent():
		var is_heavy: bool = final_dmg >= 75.0
		var num_col: Color = Color(1.0, 0.78, 0.16) if is_heavy else (Color(0.42, 0.92, 1.0) if chill_timer > 0.0 else Color(0.98, 0.96, 0.92))
		DamageNumber3D.spawn(get_parent(), global_position + Vector3(0.0, 2.0 * scale.y, 0.0), final_dmg, is_heavy, num_col)
		GibBurst3D.spawn(get_parent(), global_position + Vector3(0.0, 1.1 * scale.y, 0.0), 4, _base_body_color, Color(0.98, 0.62, 0.10), 6.0, 0.14)

	if is_boss_tier:
		boss_hp_changed.emit(maxf(0.0, hp), max_hp)

	if hp <= 0.0:
		_dead = true
		AudioSynth.play("kill")
		if get_parent():
			var gib_count: int = 18 if is_boss_tier else 10
			GibBurst3D.spawn(get_parent(), global_position + Vector3(0.0, 1.1 * scale.y, 0.0), gib_count, _base_body_color, Color(0.98, 0.35, 0.08), 10.5, 0.24 if is_boss_tier else 0.19)
		RunState.register_kill(score_value, archetype == "boss")
		_maybe_pyroclasm_burst(attacker_peer)
		_maybe_drop_pickup()
		died.emit(self, is_boss_tier, score_value)
		queue_free()
		return true

	AudioSynth.play("hit")
	return false


func _maybe_pyroclasm_burst(attacker_peer: int) -> void:
	var pyro_dmg: float = float(RunState.mods.get("pyroclasm_dmg", 0.0))
	if pyro_dmg <= 0.0 or get_parent() == null:
		return
	AudioSynth.play("explosion")
	ExplosionVFX3D.spawn(get_parent(), global_position + Vector3.UP, 4.8, Color(0.96, 0.30, 0.10))
	for other in get_tree().get_nodes_in_group("enemies"):
		if other == self or not is_instance_valid(other) or not (other is Node3D):
			continue
		if (other as Node3D).global_position.distance_to(global_position) <= 5.0 and other.has_method("apply_damage"):
			other.call("apply_damage", pyro_dmg, ((other as Node3D).global_position - global_position).normalized() * 6.0, attacker_peer, false)


func _maybe_drop_pickup() -> void:
	if archetype == "brute" or archetype == "boss" or randf() < 0.24:
		var pk := Pickup3D.new()
		pk.pickup_type = "health" if randf() < 0.65 else "armor"
		get_parent().add_child(pk)
		pk.global_position = Vector3(global_position.x, 0.85, global_position.z)


@rpc("any_peer", "call_local", "reliable")
func rpc_take_damage(amount: float, knockback: Vector3, attacker_peer: int, can_trigger_chill: bool) -> void:
	apply_damage(amount, knockback, attacker_peer, can_trigger_chill)


func _find_nearest_player() -> Node3D:
	var best: Node3D = null
	var best_d: float = INF
	for p in get_tree().get_nodes_in_group("players"):
		if p is Node3D and is_instance_valid(p):
			if p.get("is_dead") == true or p.get("is_downed") == true:
				continue
			var d: float = global_position.distance_squared_to(p.global_position)
			if d < best_d:
				best_d = d
				best = p
	return best
