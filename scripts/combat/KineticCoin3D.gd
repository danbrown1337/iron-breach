class_name KineticCoin3D
extends Area3D
## Chamber Payload: KINETIC COIN — Tossed spinning golden mirror-disc!
## Shooting ANY coin (yours OR a co-op teammate's!) auto-ricochets a 2.5x CRIT laser
## to the next floating coin and then straight into the nearest hostile's weakspot!

var velocity: Vector3 = Vector3.ZERO
var life: float = 4.0
var owner_peer_id: int = 1
var _consumed: bool = false
var _mesh: MeshInstance3D


func _ready() -> void:
	add_to_group("kinetic_coins")
	collision_layer = 8 # Dedicated Coin layer (hitscan masks include 8!)
	collision_mask = 0
	monitoring = false
	monitorable = true

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.75 # Generous mid-air trickshot hitbox!
	col.shape = sph
	add_child(col)

	var cm := CylinderMesh.new()
	cm.top_radius = 0.36
	cm.bottom_radius = 0.36
	cm.height = 0.08
	cm.radial_segments = 14
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.88, 0.24)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = cm
	_mesh.material_override = mat
	_mesh.rotation_degrees.z = 90.0
	add_child(_mesh)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.88, 0.24)
	light.light_energy = 2.4
	light.omni_range = 4.2
	add_child(light)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	velocity.y -= 9.8 * delta # Hang-time low-gravity arc for easy trickshots!
	global_position += velocity * delta
	if global_position.y < 0.45:
		global_position.y = 0.45
		velocity.y = absf(velocity.y) * 0.45
	if _mesh:
		_mesh.rotate_x(delta * 14.0)


func trigger_ricochet(base_dmg: float, shooter_peer: int, world_root: Node, chain_depth: int = 1) -> bool:
	if _consumed:
		return false
	_consumed = true
	AudioSynth.play("kill", 0.04, 1.0)
	var crit_dmg: float = base_dmg * (1.8 + float(chain_depth) * 0.75)

	# Chain to another floating Kinetic Coin first for multi-coin bankshots!
	var next_coin: KineticCoin3D = null
	var best_cd: float = 35.0
	for c in get_tree().get_nodes_in_group("kinetic_coins"):
		if c == self or not is_instance_valid(c) or not (c is KineticCoin3D):
			continue
		var kc: KineticCoin3D = c as KineticCoin3D
		if kc._consumed:
			continue
		var d: float = global_position.distance_to(kc.global_position)
		if d < best_cd:
			best_cd = d
			next_coin = kc

	if next_coin != null:
		HitBeam3D.spawn(world_root, global_position, next_coin.global_position, Color(1.0, 0.88, 0.22), 0.08, 0.45)
		next_coin.trigger_ricochet(crit_dmg, shooter_peer, world_root, chain_depth + 1)
		queue_free()
		return true

	# Otherwise auto-snap a golden crit rail beam into the nearest living enemy!
	var target: Node3D = null
	var best_ed: float = 60.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node3D):
			continue
		var d: float = global_position.distance_to((e as Node3D).global_position)
		if d < best_ed:
			best_ed = d
			target = e as Node3D

	if target != null and target.has_method("apply_damage"):
		var aim_pt: Vector3 = target.global_position + Vector3.UP * 1.2
		HitBeam3D.spawn(world_root, global_position, aim_pt, Color(1.0, 0.88, 0.22), 0.09, 0.50)
		target.call("apply_damage", crit_dmg, (aim_pt - global_position).normalized() * 9.0, shooter_peer, true)
		var tag: String = "CO-OP BANKSHOT!!" if shooter_peer != owner_peer_id else ("RICOCHET x%d!!" % chain_depth)
		RunState.trigger_callout(tag)
		queue_free()
		return true

	queue_free()
	return false
