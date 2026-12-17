class_name HitBeam3D
extends Node3D
## Fading 3D laser / chain-lightning beam for Railgun tracers and Arc Coils.

var _life: float = 0.35
var _max_life: float = 0.35
var _mat: StandardMaterial3D


static func spawn(parent: Node, from_pos: Vector3, to_pos: Vector3, beam_color: Color, radius: float = 0.045, duration: float = 0.38) -> HitBeam3D:
	var beam := HitBeam3D.new()
	beam._life = duration
	beam._max_life = duration
	parent.add_child(beam)

	var diff: Vector3 = to_pos - from_pos
	var dist: float = maxf(0.05, diff.length())
	var mid: Vector3 = (from_pos + to_pos) * 0.5
	beam.global_position = mid

	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = dist
	cyl.radial_segments = 6

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = beam_color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam._mat = mat

	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = mat
	beam.add_child(mi)

	var dir: Vector3 = diff.normalized()
	if absf(dir.dot(Vector3.UP)) > 0.999:
		beam.basis = Basis.IDENTITY
	else:
		beam.look_at(to_pos, Vector3.UP)
		mi.rotate_x(PI * 0.5)
	return beam


func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	var alpha: float = clampf(_life / _max_life, 0.0, 1.0)
	if _mat:
		_mat.albedo_color.a = alpha
	scale = Vector3(alpha, 1.0, alpha)
