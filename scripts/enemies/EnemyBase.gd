class_name EnemyBase
extends CharacterBody3D
## Sculpted 3D Demons & Quake Baddies (Modern PBR):
## - imp          : Horned crimson Hell Imp (fast, throws fireballs)
## - shambler     : Bone-white Quake Shambler (leaps & blasts blue chain-lightning!)
## - death_knight : Armored Quake Death Knight (sweeping 5-bolt hellfire fan!)
## - cacodemon    : Floating horned cyclops Cacodemon (hovers & spits plasma spheres)
## - boss         : Arch-Warden Demon Lord (Sanctum Boss — sweeping bolts + lightning!)

signal died(enemy: EnemyBase, is_boss: bool, score_value: int)
signal boss_hp_changed(hp: float, max_hp: float)

const ARCHETYPES: Dictionary = {
	"imp": {
		"hp": 65.0, "speed": 6.4, "scale": 1.0, "hover": 0.0,
		"atk_cd": 1.45, "dmg": 11.0, "score": 130, "label": "HELL IMP",
		"body_color": Color(0.55, 0.14, 0.11), "glow_color": Color(1.0, 0.56, 0.10),
	},
	"shambler": {
		"hp": 210.0, "speed": 5.2, "scale": 1.42, "hover": 0.0,
		"atk_cd": 1.65, "dmg": 18.0, "score": 340, "label": "QUAKE SHAMBLER",
		"body_color": Color(0.76, 0.72, 0.68), "glow_color": Color(0.28, 0.78, 1.0),
	},
	"death_knight": {
		"hp": 145.0, "speed": 4.8, "scale": 1.18, "hover": 0.0,
		"atk_cd": 1.75, "dmg": 13.0, "score": 260, "label": "DEATH KNIGHT",
		"body_color": Color(0.18, 0.19, 0.22), "glow_color": Color(1.0, 0.32, 0.10),
	},
	"cacodemon": {
		"hp": 115.0, "speed": 5.4, "scale": 1.15, "hover": 2.6,
		"atk_cd": 1.55, "dmg": 14.0, "score": 240, "label": "CACODEMON GAZER",
		"body_color": Color(0.68, 0.12, 0.12), "glow_color": Color(0.32, 0.96, 0.42),
	},
	"boss": {
		"hp": 920.0, "speed": 4.2, "scale": 2.15, "hover": 0.0,
		"atk_cd": 1.20, "dmg": 18.0, "score": 1800, "label": "ARCH-WARDEN // DEMON LORD",
		"body_color": Color(0.26, 0.07, 0.07), "glow_color": Color(1.0, 0.48, 0.10),
	},
}

@export var archetype: String = "imp"
var is_boss_tier: bool = false
var aggroed: bool = false

var hp: float = 65.0
var max_hp: float = 65.0
var move_speed: float = 6.0
var hover_height: float = 0.0
var atk_cd: float = 1.2
var base_atk_cd: float = 1.45
var attack_damage: float = 12.0
var score_value: int = 130
var chill_timer: float = 0.0
var flash_timer: float = 0.0
var strafe_dir: float = 1.0
var strafe_timer: float = 1.6
var knockback_vel: Vector3 = Vector3.ZERO
var _dead: bool = false
var _body_mat: StandardMaterial3D
var _base_body_color: Color = Color.DARK_RED


func configure(type_name: String, floor_num: int, player_count: int = 1) -> void:
	archetype = type_name if ARCHETYPES.has(type_name) else "imp"
	is_boss_tier = (archetype == "boss")
	var d: Dictionary = ARCHETYPES[archetype]
	var floor_scale: float = 1.0 + float(floor_num - 1) * 0.28
	var coop_scale: float = 1.0 + float(maxi(0, player_count - 1)) * 0.45
	max_hp = roundf(float(d["hp"]) * floor_scale * coop_scale)
	hp = max_hp
	move_speed = float(d["speed"])
	hover_height = float(d["hover"])
	base_atk_cd = float(d["atk_cd"])
	atk_cd = randf_range(0.5, base_atk_cd)
	attack_damage = float(d["dmg"])
	score_value = int(d["score"])
	_base_body_color = d["body_color"]
	scale = Vector3.ONE * float(d["scale"])
	strafe_dir = -1.0 if randf() < 0.5 else 1.0


const DEMON_SKIN_SHADER: Shader = preload("res://shaders/demon_skin.gdshader")

var _body_shader_mat: ShaderMaterial = null
var _left_arm: Node3D = null
var _right_arm: Node3D = null
var _left_leg: Node3D = null
var _right_leg: Node3D = null
var _anim_phase: float = 0.0


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 4
	_anim_phase = randf() * TAU
	_build_sculpted_demon_rig()


func _build_sculpted_demon_rig() -> void:
	var visual: Node3D = get_node_or_null("Visual")
	if visual == null:
		visual = Node3D.new()
		visual.name = "Visual"
		add_child(visual)

	# 1. Drop-in high-poly .glb model override (res://assets/models/enemies/<archetype>.glb)
	var custom_model: Node3D = AssetLoader.try_instantiate_model("res://assets/models/enemies/%s.glb" % archetype)
	if custom_model != null:
		visual.add_child(custom_model)
		return

	var d: Dictionary = ARCHETYPES.get(archetype, ARCHETYPES["imp"])
	var bc: Color = d["body_color"]
	var gc: Color = d["glow_color"]

	# Modern PBR Fresnel Demon Skin Shader with pulsing glowing veins!
	_body_shader_mat = ShaderMaterial.new()
	_body_shader_mat.shader = DEMON_SKIN_SHADER
	_body_shader_mat.set_shader_parameter("base_color", Vector3(bc.r, bc.g, bc.b))
	_body_shader_mat.set_shader_parameter("vein_color", Vector3(gc.r, gc.g, gc.b))
	_body_shader_mat.set_shader_parameter("metallic_val", 0.78 if archetype == "death_knight" else 0.16)
	_body_shader_mat.set_shader_parameter("roughness_val", 0.32 if archetype == "death_knight" else 0.54)

	var horn_mat := StandardMaterial3D.new()
	horn_mat.albedo_color = Color(0.84, 0.76, 0.64)
	horn_mat.roughness = 0.45

	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = gc
	glow_mat.emission_enabled = true
	glow_mat.emission = gc
	glow_mat.emission_energy_multiplier = 4.2

	if archetype == "cacodemon":
		var body := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.72
		sm.height = 1.44
		body.mesh = sm
		body.material_override = _body_shader_mat
		body.position = Vector3(0.0, 1.0, 0.0)
		visual.add_child(body)

		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.28
		em.height = 0.56
		eye.mesh = em
		eye.material_override = glow_mat
		eye.position = Vector3(0.0, 1.12, -0.60)
		visual.add_child(eye)

		for hx in [-0.45, 0.0, 0.45]:
			var horn := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.02
			cm.bottom_radius = 0.11
			cm.height = 0.62
			horn.mesh = cm
			horn.material_override = horn_mat
			horn.position = Vector3(hx, 1.72, 0.0)
			horn.rotation_degrees.z = -hx * 45.0
			visual.add_child(horn)
	else:
		var torso := MeshInstance3D.new()
		var tm := CapsuleMesh.new()
		tm.radius = 0.46 if archetype == "shambler" else 0.36
		tm.height = 1.15
		torso.mesh = tm
		torso.material_override = _body_shader_mat
		torso.position = Vector3(0.0, 1.15, 0.0)
		visual.add_child(torso)

		# Articulated Clawed / Armored Arms
		for side in [-1.0, 1.0]:
			var arm_pivot := Node3D.new()
			arm_pivot.position = Vector3(side * 0.54, 1.48, 0.0)
			visual.add_child(arm_pivot)
			var sh := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.28 if archetype != "imp" else 0.20
			sm.height = sm.radius * 2.0
			sh.mesh = sm
			sh.material_override = _body_shader_mat
			arm_pivot.add_child(sh)

			var forearm := MeshInstance3D.new()
			var fm := CapsuleMesh.new()
			fm.radius = 0.14 if archetype != "shambler" else 0.20
			fm.height = 0.85
			forearm.mesh = fm
			forearm.material_override = _body_shader_mat
			forearm.position = Vector3(0.0, -0.35, -0.20)
			forearm.rotation_degrees.x = 32.0
			arm_pivot.add_child(forearm)

			if side < 0.0:
				_left_arm = arm_pivot
			else:
				_right_arm = arm_pivot

		if (archetype == "death_knight" or archetype == "boss") and _right_arm != null:
			var blade := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.10, 1.55, 0.20)
			blade.mesh = bm
			blade.material_override = glow_mat
			blade.position = Vector3(0.08, -0.35, -0.65)
			blade.rotation_degrees.x = -48.0
			_right_arm.add_child(blade)

		var head := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.28
		hm.height = 0.56
		head.mesh = hm
		head.material_override = _body_shader_mat
		head.position = Vector3(0.0, 1.88, -0.04)
		visual.add_child(head)

		for hx in [-0.24, 0.24]:
			var horn := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.02
			cm.bottom_radius = 0.09
			cm.height = 0.65 if (archetype == "boss" or archetype == "shambler") else 0.42
			horn.mesh = cm
			horn.material_override = horn_mat
			horn.position = Vector3(hx, 2.20, 0.0)
			horn.rotation_degrees.z = -hx * 95.0
			visual.add_child(horn)

		var eye := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.38, 0.10, 0.14)
		eye.mesh = em
		eye.material_override = glow_mat
		eye.position = Vector3(0.0, 1.92, -0.24)
		visual.add_child(eye)

		# Articulated Striding Legs
		for side in [-1.0, 1.0]:
			var leg_pivot := Node3D.new()
			leg_pivot.position = Vector3(side * 0.22, 0.72, 0.0)
			visual.add_child(leg_pivot)
			var leg := MeshInstance3D.new()
			var lm := CapsuleMesh.new()
			lm.radius = 0.16
			lm.height = 0.78
			leg.mesh = lm
			leg.material_override = _body_shader_mat
			leg.position = Vector3(0.0, -0.35, 0.0)
			leg_pivot.add_child(leg)
			if side < 0.0:
				_left_leg = leg_pivot
			else:
				_right_leg = leg_pivot


func _physics_process(delta: float) -> void:
	if _dead or not RunState.in_run:
		return

	if flash_timer > 0.0:
		flash_timer = maxf(0.0, flash_timer - delta)
	if chill_timer > 0.0:
		chill_timer = maxf(0.0, chill_timer - delta)
	if _body_shader_mat != null:
		_body_shader_mat.set_shader_parameter("hit_flash", clampf(flash_timer * 9.0, 0.0, 1.0))
		_body_shader_mat.set_shader_parameter("chill_amount", 1.0 if chill_timer > 0.0 else 0.0)

	# Articulated procedural walk & combat stride animation!
	var spd_2d: float = Vector2(velocity.x, velocity.z).length()
	_anim_phase += delta * (2.5 + spd_2d * 1.4)
	var swing: float = sin(_anim_phase) * minf(0.65, 0.12 + spd_2d * 0.09)
	if _left_leg: _left_leg.rotation.x = swing
	if _right_leg: _right_leg.rotation.x = -swing
	if _left_arm: _left_arm.rotation.x = -swing * 0.85
	if _right_arm: _right_arm.rotation.x = swing * 0.85

	if not SteamNet.is_host():
		return

	var target: Node3D = _find_nearest_player()
	if target == null:
		return

	var to_target: Vector3 = target.global_position - global_position
	var flat_to := Vector3(to_target.x, 0.0, to_target.z)
	var dist: float = maxf(0.001, flat_to.length())

	# Room-based dungeon aggro! Demons hold their crypt room until spotted or shot.
	if not aggroed:
		if dist <= 18.0 and _has_los(target.global_position + Vector3.UP * 1.2):
			aggroed = true
		else:
			if hover_height > 0.0:
				var g_y: float = hover_height + sin(Time.get_ticks_msec() * 0.003 + global_position.x) * 0.25
				velocity.y = (g_y - global_position.y) * 3.0
				move_and_slide()
			return

	var slow_mult: float = 0.55 if chill_timer > 0.0 else 1.0
	var dir: Vector3 = flat_to / dist
	var target_yaw: float = atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 9.0))

	strafe_timer -= delta
	if strafe_timer <= 0.0:
		strafe_dir *= -1.0
		strafe_timer = randf_range(1.0, 2.2)

	var desired_dist: float = 3.0 if archetype == "shambler" else (6.0 if archetype == "imp" else 10.0)
	var move_vec := Vector3.ZERO
	if dist > desired_dist:
		move_vec += dir
	elif dist < desired_dist * 0.6 and archetype != "shambler":
		move_vec -= dir * 0.55
	var right := Vector3(-dir.z, 0.0, dir.x)
	move_vec += right * strafe_dir * 0.55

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

	# Signature Quake / DOOM Demon Attacks!
	atk_cd -= delta * slow_mult
	if atk_cd <= 0.0 and dist < 24.0 and _has_los(target.global_position + Vector3.UP * 1.1):
		atk_cd = base_atk_cd * randf_range(0.85, 1.15)
		if archetype == "shambler":
			# Classic Quake Shambler: Leap lunge + Blue Chain-Lightning Zap!
			if dist < 9.0:
				knockback_vel += dir * 9.5
				if is_on_floor():
					velocity.y = 6.5
			_fire_shambler_lightning(target)
		elif archetype == "death_knight" or archetype == "boss":
			# Classic Quake Death Knight sweeping 5-bolt hellfire fan!
			_fire_hellbolt_fan(target.global_position + Vector3(0.0, 1.1, 0.0), 5 if archetype == "boss" else 4)
		else:
			_fire_single_orb(target.global_position + Vector3(0.0, 1.1, 0.0))


func _has_los(target_pos: Vector3) -> bool:
	if get_world_3d() == null:
		return true
	var origin: Vector3 = global_position + Vector3(0.0, 1.4, 0.0)
	var q := PhysicsRayQueryParameters3D.create(origin, target_pos, 1)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty()


func _fire_shambler_lightning(target: Node3D) -> void:
	var origin: Vector3 = global_position + Vector3(0.0, 1.8 * scale.y, 0.0)
	var hit_pt: Vector3 = target.global_position + Vector3(0.0, 1.1, 0.0)
	var mid: Vector3 = (origin + hit_pt) * 0.5 + Vector3(randf_range(-0.6, 0.6), randf_range(-0.3, 0.6), randf_range(-0.6, 0.6))
	if get_parent():
		HitBeam3D.spawn(get_parent(), origin, mid, Color(0.28, 0.80, 1.0), 0.07, 0.24)
		HitBeam3D.spawn(get_parent(), mid, hit_pt, Color(0.85, 0.96, 1.0), 0.05, 0.24)
	AudioSynth.play("lightning", 0.08, -2.0)
	if target.has_method("apply_damage"):
		target.call("apply_damage", attack_damage * 0.75)


func _fire_hellbolt_fan(aim_pos: Vector3, count: int) -> void:
	var origin: Vector3 = global_position + Vector3(0.0, 1.3 * scale.y, 0.0)
	var base_dir: Vector3 = (aim_pos - origin).normalized()
	for s in range(count):
		var spread: float = (float(s) - float(count - 1) * 0.5) * 0.14
		var shot_dir: Vector3 = base_dir.rotated(Vector3.UP, spread)
		var proj := Projectile3D.new()
		proj.is_player_owned = false
		proj.damage = attack_damage
		proj.projectile_color = Color(1.0, 0.36, 0.10)
		proj.radius = 0.24
		proj.velocity = shot_dir * 16.0
		get_parent().add_child(proj)
		proj.global_position = origin + shot_dir * 0.7


func _fire_single_orb(aim_pos: Vector3) -> void:
	var origin: Vector3 = global_position + Vector3(0.0, 1.2 * scale.y, 0.0)
	var dir: Vector3 = (aim_pos - origin).normalized()
	var proj := Projectile3D.new()
	proj.is_player_owned = false
	proj.damage = attack_damage
	proj.projectile_color = Color(0.32, 0.96, 0.42) if archetype == "cacodemon" else Color(1.0, 0.48, 0.10)
	proj.radius = 0.28 if archetype == "cacodemon" else 0.22
	proj.velocity = dir * 15.5
	get_parent().add_child(proj)
	proj.global_position = origin + dir * 0.7


func apply_damage(amount: float, knockback: Vector3 = Vector3.ZERO, attacker_peer: int = 1, can_trigger_chill: bool = true) -> bool:
	if _dead:
		return false
	aggroed = true
	var mods: Dictionary = RunState.mods
	var final_dmg: float = amount
	var exec_b: float = float(mods.get("execute_bonus", 0.0))
	if exec_b > 0.0 and (hp / maxf(1.0, max_hp)) <= 0.45:
		final_dmg *= (1.0 + exec_b)
	var boss_b: float = float(mods.get("boss_hunter_bonus", 0.0))
	if boss_b > 0.0 and (archetype == "shambler" or is_boss_tier):
		final_dmg *= (1.0 + boss_b)

	hp -= final_dmg
	knockback_vel += knockback * (0.25 if is_boss_tier else 0.75)
	flash_timer = 0.14
	if _body_shader_mat != null:
		_body_shader_mat.set_shader_parameter("hit_flash", 1.0)

	if can_trigger_chill and int(mods.get("cryo_level", 0)) > 0:
		chill_timer = 2.5 + float(mods["cryo_level"]) * 0.6

	if get_parent():
		var is_heavy: bool = final_dmg >= 75.0
		var num_col: Color = Color(1.0, 0.78, 0.16) if is_heavy else (Color(0.42, 0.92, 1.0) if chill_timer > 0.0 else Color(0.98, 0.96, 0.92))
		DamageNumber3D.spawn(get_parent(), global_position + Vector3(0.0, 2.0 * scale.y, 0.0), final_dmg, is_heavy, num_col)
		GibBurst3D.spawn(get_parent(), global_position + Vector3(0.0, 1.1 * scale.y, 0.0), 4, _base_body_color, Color(0.98, 0.42, 0.10), 6.0, 0.14)

	if is_boss_tier:
		boss_hp_changed.emit(maxf(0.0, hp), max_hp)

	if hp <= 0.0:
		_dead = true
		AudioSynth.play("kill")
		if get_parent():
			var gib_count: int = 20 if is_boss_tier else 10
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
	if archetype == "shambler" or archetype == "boss" or randf() < 0.25:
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
