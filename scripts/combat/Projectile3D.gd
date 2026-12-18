class_name Projectile3D
extends Area3D
## 3D networked energy bolt, M-12 Rocket, Bouncing FK-7 Flak Shards/Shells, and VOLT-X Ball Lightning.

var velocity: Vector3 = Vector3.ZERO
var damage: float = 24.0
var is_player_owned: bool = true
var is_rocket: bool = false
var is_cluster_child: bool = false
var is_flak_shell: bool = false
var is_ball_lightning: bool = false
var bounces_left: int = 0
var gravity_scale: float = 0.0
var blast_radius: float = 5.5
var shooter_peer_id: int = 1
var pierce_left: int = 0
var life: float = 2.8
var projectile_color: Color = Color(0.22, 0.74, 0.97)
var radius: float = 0.22
var _hit_ids: Dictionary = {}
var _detonated: bool = false
var _zap_timer: float = 0.0


func _ready() -> void:
	if is_rocket:
		add_to_group("active_rockets")
	if is_ball_lightning:
		add_to_group("ball_lightning")
	collision_layer = 0
	collision_mask = 1 | 2 | 4 # World (1), Players (2), Enemies (4)
	monitoring = true
	monitorable = false

	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	shape.shape = sphere
	add_child(shape)

	var mi := MeshInstance3D.new()
	if is_rocket:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.08
		cm.bottom_radius = 0.14
		cm.height = 0.55
		cm.radial_segments = 8
		mi.mesh = cm
		mi.rotation_degrees.x = 90.0
	elif bounces_left > 0:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.16, 0.16, 0.32)
		mi.mesh = bm
	else:
		var sm := SphereMesh.new()
		sm.radius = radius * 0.9
		sm.height = radius * 1.8
		sm.radial_segments = 10
		sm.rings = 6
		mi.mesh = sm

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = projectile_color
	mi.material_override = mat
	add_child(mi)

	var light := OmniLight3D.new()
	light.light_color = projectile_color
	light.light_energy = 2.8 if (is_rocket or is_ball_lightning) else 1.4
	light.omni_range = 6.5 if is_ball_lightning else (4.5 if is_rocket else 3.0)
	add_child(light)

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if gravity_scale > 0.0:
		velocity.y -= 18.0 * gravity_scale * delta

	var next_pos: Vector3 = global_position + velocity * delta

	# Wall/floor ricochet raycast for bouncing Flak Shards!
	if bounces_left > 0 and get_world_3d() != null:
		var q := PhysicsRayQueryParameters3D.create(global_position, next_pos, 1)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			var n: Vector3 = hit["normal"]
			velocity = velocity.bounce(n) * 0.86
			global_position = (hit["position"] as Vector3) + n * 0.18
			bounces_left -= 1
			AudioSynth.play("hit", 0.2, -10.0)
			return

	global_position = next_pos
	if (is_rocket or bounces_left > 0) and velocity.length_squared() > 0.1:
		look_at(global_position + velocity, Vector3.UP)

	# VOLT-X Ball Lightning Orb: continuously zaps nearby enemies!
	if is_ball_lightning:
		_zap_timer -= delta
		if _zap_timer <= 0.0:
			_zap_timer = 0.16
			_pulse_ball_lightning()

	life -= delta
	if life <= 0.0:
		if is_rocket:
			detonate(1.0)
		elif is_flak_shell:
			_burst_flak_shell()
		else:
			queue_free()


func _pulse_ball_lightning() -> void:
	if get_parent() == null:
		return
	var zapped: bool = false
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node3D):
			continue
		if (e as Node3D).global_position.distance_to(global_position) <= 6.8:
			HitBeam3D.spawn(get_parent(), global_position, (e as Node3D).global_position + Vector3.UP, Color(0.32, 0.88, 1.0), 0.04, 0.14)
			if e.has_method("apply_damage"):
				e.call("apply_damage", damage, Vector3.ZERO, shooter_peer_id, true)
			zapped = true
	if zapped:
		AudioSynth.play("lightning", 0.12, -8.0)


func _burst_flak_shell() -> void:
	if _detonated:
		return
	_detonated = true
	AudioSynth.play("explosion")
	if get_parent():
		ExplosionVFX3D.spawn(get_parent(), global_position, 4.2, Color(0.98, 0.68, 0.14))
		# Radial shell blast + 7 bouncing flak shards
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e is Node3D and (e as Node3D).global_position.distance_to(global_position) <= 4.5:
				if e.has_method("apply_damage"):
					e.call("apply_damage", damage, ((e as Node3D).global_position - global_position).normalized() * 8.0, shooter_peer_id, true)
		for i in range(7):
			var ang: float = (TAU / 7.0) * float(i) + randf_range(-0.2, 0.2)
			var sh := Projectile3D.new()
			sh.is_player_owned = true
			sh.bounces_left = 2
			sh.gravity_scale = 0.55
			sh.shooter_peer_id = shooter_peer_id
			sh.damage = damage * 0.42
			sh.projectile_color = Color(1.0, 0.72, 0.15)
			sh.radius = 0.16
			sh.life = 1.4
			sh.velocity = Vector3(cos(ang) * 18.0, randf_range(2.5, 6.5), sin(ang) * 18.0)
			get_parent().add_child(sh)
			sh.global_position = global_position + Vector3(cos(ang) * 0.35, 0.2, sin(ang) * 0.35)
	queue_free()


func detonate(radius_mult: float = 1.0) -> void:
	if _detonated:
		return
	_detonated = true
	var mods: Dictionary = RunState.mods
	var r: float = blast_radius * radius_mult * float(mods.get("rocket_radius_mult", 1.0))
	AudioSynth.play("explosion")
	if get_parent():
		ExplosionVFX3D.spawn(get_parent(), global_position, r, Color(0.98, 0.50, 0.08))

	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node3D):
			continue
		var diff: Vector3 = (e as Node3D).global_position + Vector3.UP - global_position
		var dist: float = diff.length()
		if dist <= r:
			var falloff: float = clampf(1.0 - (dist / r) * 0.55, 0.35, 1.0)
			var knock: Vector3 = (diff.normalized() + Vector3.UP * 0.35).normalized() * (14.0 * falloff)
			if e.has_method("apply_damage"):
				e.call("apply_damage", damage * falloff, knock, shooter_peer_id, true)

	# Rockets blast open Cracked Secret Walls in 1 shot!
	for sw in get_tree().get_nodes_in_group("secret_walls"):
		if is_instance_valid(sw) and sw is Node3D and (sw as Node3D).global_position.distance_to(global_position) <= r + 1.5:
			if sw.has_method("apply_damage"):
				sw.call("apply_damage", damage, Vector3.ZERO, shooter_peer_id, false)

	# Cluster Warheads Relic
	var cluster_lvl: int = int(mods.get("cluster_rockets", 0))
	if is_rocket and not is_cluster_child and cluster_lvl > 0 and get_parent():
		var count: int = 2 + cluster_lvl
		for c in range(count):
			var ang: float = (TAU / float(count)) * float(c) + randf_range(-0.2, 0.2)
			var sub := Projectile3D.new()
			sub.is_player_owned = true
			sub.is_rocket = true
			sub.is_cluster_child = true
			sub.shooter_peer_id = shooter_peer_id
			sub.damage = damage * 0.45
			sub.blast_radius = 3.8
			sub.radius = 0.18
			sub.life = 0.42
			sub.projectile_color = Color(1.0, 0.72, 0.14)
			sub.velocity = Vector3(cos(ang) * 9.0, 4.5, sin(ang) * 9.0)
			get_parent().add_child(sub)
			sub.global_position = global_position + Vector3(cos(ang) * 0.4, 0.3, sin(ang) * 0.4)

	# Quake Rocket-Jumping
	if not is_cluster_child:
		var boot_lvl: int = int(mods.get("blast_boots", 0))
		var boot_mult: float = 1.0 + float(boot_lvl) * 0.25
		for p in get_tree().get_nodes_in_group("players"):
			if not is_instance_valid(p) or not (p is Node3D):
				continue
			if int(p.get("peer_id")) != shooter_peer_id:
				continue
			var p_center: Vector3 = (p as Node3D).global_position + Vector3.UP * 0.9
			var diff: Vector3 = p_center - global_position
			var dist: float = diff.length()
			if dist <= r * 0.95 and p.has_method("apply_rocket_jump"):
				var factor: float = clampf(1.0 - (dist / (r * 0.95)), 0.25, 1.0)
				var dir: Vector3 = (diff.normalized() + Vector3.UP * 0.85).normalized()
				var impulse: Vector3 = dir * (16.0 * factor * boot_mult)
				impulse.y = maxf(impulse.y, 13.5 * factor * boot_mult)
				var self_dmg: float = 0.0 if boot_lvl > 0 else roundf(14.0 * factor)
				p.call("apply_rocket_jump", impulse, self_dmg)

	queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body == null or _detonated:
		return
	var oid: int = body.get_instance_id()
	if _hit_ids.has(oid):
		return

	if is_player_owned:
		if body.is_in_group("players") and int(body.get("peer_id")) == shooter_peer_id:
			return
		if is_rocket:
			detonate(1.0)
			return
		if is_flak_shell:
			_burst_flak_shell()
			return
		if is_ball_lightning:
			if not body.is_in_group("enemies") and not body.is_in_group("players"):
				queue_free()
			return
		if body.is_in_group("enemies") and body.has_method("apply_damage"):
			_hit_ids[oid] = true
			var knock: Vector3 = velocity.normalized() * 3.8
			body.call("apply_damage", damage, knock, shooter_peer_id, true)
			if pierce_left > 0:
				pierce_left -= 1
			else:
				queue_free()
		elif not body.is_in_group("players") and bounces_left <= 0:
			queue_free()
	else:
		if body.is_in_group("players") and body.has_method("apply_damage"):
			_hit_ids[oid] = true
			body.call("apply_damage", damage)
			queue_free()
		elif not body.is_in_group("enemies"):
			queue_free()
