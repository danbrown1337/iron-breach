class_name GibBurst3D
extends Node3D
## Chunky neo-retro 3D hit sparks and enemy death gib cubes with gravity, spin, and floor bounce.

var _chunks: Array[Dictionary] = []
var _life: float = 0.85


static func spawn(parent: Node, pos: Vector3, count: int, primary_col: Color, secondary_col: Color = Color(0.96, 0.52, 0.08), burst_speed: float = 8.5, chunk_scale: float = 0.22) -> GibBurst3D:
	var burst := GibBurst3D.new()
	parent.add_child(burst)
	burst.global_position = pos

	var mat_a := StandardMaterial3D.new()
	mat_a.albedo_color = primary_col
	mat_a.roughness = 0.75

	var mat_b := StandardMaterial3D.new()
	mat_b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_b.albedo_color = secondary_col

	var box := BoxMesh.new()
	box.size = Vector3.ONE * chunk_scale

	for i in range(count):
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.material_override = mat_b if (i % 3 == 0) else mat_a
		mi.scale = Vector3(randf_range(0.6, 1.4), randf_range(0.6, 1.4), randf_range(0.6, 1.4))
		burst.add_child(mi)
		var vel := Vector3(
			randf_range(-1.0, 1.0),
			randf_range(0.35, 1.35),
			randf_range(-1.0, 1.0)
		).normalized() * randf_range(burst_speed * 0.45, burst_speed)
		var spin := Vector3(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
		burst._chunks.append({"node": mi, "vel": vel, "spin": spin})
	return burst


func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	var fade: float = clampf(_life * 1.6, 0.0, 1.0)
	for c in _chunks:
		var mi: MeshInstance3D = c["node"]
		var vel: Vector3 = c["vel"]
		vel.y -= 20.0 * delta
		mi.position += vel * delta
		if global_position.y + mi.position.y < 0.08:
			mi.position.y = 0.08 - global_position.y
			vel.y = absf(vel.y) * 0.42
			vel.x *= 0.72
			vel.z *= 0.72
		c["vel"] = vel
		var sp: Vector3 = c["spin"]
		mi.rotation += sp * delta
		if fade < 0.5:
			mi.scale = mi.scale.lerp(Vector3.ZERO, minf(1.0, delta * 8.0))
