class_name JumpPad3D
extends Area3D
## Glowing Quake-style vertical launch pad.

@export var launch_velocity: Vector3 = Vector3(0.0, 17.5, 0.0)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Players
	monitoring = true

	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.35
	cyl.height = 0.6
	col.shape = cyl
	col.position = Vector3(0.0, 0.3, 0.0)
	add_child(col)

	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 1.35
	bm.bottom_radius = 1.5
	bm.height = 0.18
	bm.radial_segments = 12
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.96, 0.62, 0.04)
	base.mesh = bm
	base.material_override = mat
	base.position = Vector3(0.0, 0.09, 0.0)
	add_child(base)

	var light := OmniLight3D.new()
	light.light_color = Color(0.98, 0.68, 0.12)
	light.light_energy = 2.0
	light.omni_range = 5.0
	light.position = Vector3(0.0, 0.6, 0.0)
	add_child(light)

	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("players") and body.has_method("launch_impulse"):
		body.call("launch_impulse", launch_velocity)
