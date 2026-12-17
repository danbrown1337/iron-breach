class_name Projectile3D
extends Area3D
## 3D networked energy bolt (Player Plasma Carbine & Enemy Fireballs/Needles).

var velocity: Vector3 = Vector3.ZERO
var damage: float = 24.0
var is_player_owned: bool = true
var shooter_peer_id: int = 1
var pierce_left: int = 0
var life: float = 2.6
var projectile_color: Color = Color(0.22, 0.74, 0.97)
var radius: float = 0.22
var _hit_ids: Dictionary = {}


func _ready() -> void:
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
	var sm := SphereMesh.new()
	sm.radius = radius * 0.85
	sm.height = radius * 1.7
	sm.radial_segments = 8
	sm.rings = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = projectile_color
	mi.mesh = sm
	mi.material_override = mat
	add_child(mi)

	var light := OmniLight3D.new()
	light.light_color = projectile_color
	light.light_energy = 1.6
	light.omni_range = 3.5
	add_child(light)

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	life -= delta
	if life <= 0.0:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body == null:
		return
	var oid: int = body.get_instance_id()
	if _hit_ids.has(oid):
		return

	if is_player_owned:
		if body.is_in_group("enemies") and body.has_method("apply_damage"):
			_hit_ids[oid] = true
			var knock: Vector3 = velocity.normalized() * 3.5
			body.call("apply_damage", damage, knock, shooter_peer_id, true)
			if pierce_left > 0:
				pierce_left -= 1
			else:
				queue_free()
		elif not body.is_in_group("players"):
			queue_free()
	else:
		if body.is_in_group("players") and body.has_method("apply_damage"):
			_hit_ids[oid] = true
			body.call("apply_damage", damage)
			queue_free()
		elif not body.is_in_group("enemies"):
			queue_free()
