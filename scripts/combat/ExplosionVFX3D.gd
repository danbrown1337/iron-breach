class_name ExplosionVFX3D
extends Node3D
## Expanding fiery 3D blast sphere + light pulse for Rocket Launcher & Rail Detonator impacts.

var _life: float = 0.34
var _max_life: float = 0.34
var _target_radius: float = 4.5
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _light: OmniLight3D


static func spawn(parent: Node, pos: Vector3, radius: float = 4.5, col: Color = Color(0.98, 0.48, 0.08)) -> ExplosionVFX3D:
	var fx := ExplosionVFX3D.new()
	fx._target_radius = radius
	parent.add_child(fx)
	fx.global_position = pos

	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 10
	sm.rings = 6

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fx._mat = mat

	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = mat
	mi.scale = Vector3.ONE * 0.25
	fx._mesh = mi
	fx.add_child(mi)

	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 5.5
	light.omni_range = radius * 2.2
	fx._light = light
	fx.add_child(light)
	return fx


func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	var t: float = 1.0 - clampf(_life / _max_life, 0.0, 1.0)
	var cur_scale: float = lerpf(0.35, _target_radius * 0.65, pow(t, 0.45))
	if _mesh:
		_mesh.scale = Vector3.ONE * cur_scale
	if _mat:
		_mat.albedo_color.a = (1.0 - t) * 0.82
	if _light:
		_light.light_energy = (1.0 - t) * 5.5
