class_name SawDisc3D
extends Area3D
## Chamber Payload: SOLAR SAW-DISC — Giant spinning golden buzzsaw that slices clean through
## clusters of enemies and ricochets off walls up to 5 times, gaining +25% damage per bounce!

var velocity: Vector3 = Vector3.ZERO
var damage: float = 52.0
var bounces_left: int = 5
var life: float = 4.2
var owner_peer_id: int = 1
var _disc: MeshInstance3D
var _hit_cooldown: Dictionary = {}


func _ready() -> void:
	add_to_group("saw_discs")
	collision_layer = 0
	collision_mask = 1 | 4
	monitoring = true
	monitorable = false

	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.72
	cyl.height = 0.28
	col.shape = cyl
	add_child(col)

	var cm := CylinderMesh.new()
	cm.top_radius = 0.72
	cm.bottom_radius = 0.72
	cm.height = 0.08
	cm.radial_segments = 12
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.78, 0.14)
	_disc = MeshInstance3D.new()
	_disc.mesh = cm
	_disc.material_override = mat
	add_child(_disc)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.78, 0.14)
	light.light_energy = 2.0
	light.omni_range = 4.5
	add_child(light)

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if _disc:
		_disc.rotate_y(delta * 26.0)

	for k in _hit_cooldown.keys():
		_hit_cooldown[k] = float(_hit_cooldown[k]) - delta
		if float(_hit_cooldown[k]) <= 0.0:
			_hit_cooldown.erase(k)

	var next_pos: Vector3 = global_position + velocity * delta
	if get_world_3d() != null:
		var q := PhysicsRayQueryParameters3D.create(global_position, next_pos, 1)
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			if bounces_left > 0:
				var n: Vector3 = hit["normal"]
				n.y = 0.0
				if n.length_squared() < 0.01:
					n = hit["normal"]
				velocity = velocity.bounce(n.normalized())
				global_position = (hit["position"] as Vector3) + n.normalized() * 0.4
				bounces_left -= 1
				damage *= 1.25 # Ramp damage every wall ricochet!
				AudioSynth.play("flak", 0.15, -6.0)
				return
			else:
				queue_free()
				return

	global_position = next_pos


func _on_body_entered(body: Node3D) -> void:
	if body == null or not body.is_in_group("enemies") or not body.has_method("apply_damage"):
		return
	var oid: int = body.get_instance_id()
	if _hit_cooldown.has(oid):
		return
	_hit_cooldown[oid] = 0.22
	body.call("apply_damage", damage, velocity.normalized() * 5.0, owner_peer_id, true)
	AudioSynth.play("hit", 0.15)
