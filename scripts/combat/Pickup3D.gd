class_name Pickup3D
extends Area3D
## Bobbing 3D arena pickup: "health", "armor", or "quad" (Overdrive x2.5 dmg).

@export var pickup_type: String = "health"

var _base_y: float = 0.8
var _phase: float = 0.0
var _visual: Node3D


func _ready() -> void:
	_base_y = global_position.y
	_phase = randf() * TAU
	collision_layer = 0
	collision_mask = 2 # Players
	monitoring = true

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.75
	col.shape = sph
	add_child(col)

	_visual = Node3D.new()
	add_child(_visual)

	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	match pickup_type:
		"armor":
			var prism := PrismMesh.new()
			prism.size = Vector3(0.55, 0.65, 0.25)
			mi.mesh = prism
			mat.albedo_color = Color(0.22, 0.74, 0.97)
		"quad":
			var oct := SphereMesh.new()
			oct.radius = 0.36
			oct.height = 0.72
			oct.radial_segments = 4
			oct.rings = 2
			mi.mesh = oct
			mat.albedo_color = Color(0.96, 0.62, 0.04)
		_:
			var box := BoxMesh.new()
			box.size = Vector3(0.55, 0.42, 0.55)
			mi.mesh = box
			mat.albedo_color = Color(0.13, 0.77, 0.37)

	mi.material_override = mat
	_visual.add_child(mi)

	var light := OmniLight3D.new()
	light.light_color = mat.albedo_color
	light.light_energy = 1.4
	light.omni_range = 3.2
	_visual.add_child(light)

	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_phase += delta * 3.0
	if _visual:
		_visual.position.y = sin(_phase) * 0.16
		_visual.rotation.y += delta * 1.8


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("players") and body.has_method("collect_pickup"):
		if body.call("collect_pickup", pickup_type):
			AudioSynth.play("pickup")
			queue_free()
