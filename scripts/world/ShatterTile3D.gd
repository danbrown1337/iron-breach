class_name ShatterTile3D
extends StaticBody3D
## Destructible Alabaster Monolith Floor Tile suspended over the Solar Void!
## Explosions / Supernovas / Heavy slams SHATTER tiles open, letting players shove or
## Grav-Pull enemies straight into the Solar Abyss for instant RING-OUT!! (3x score) kills!

var hp: float = 75.0
var is_shattered: bool = false
var _mesh: MeshInstance3D
var _col: CollisionShape3D
var _mat: StandardMaterial3D


func setup_tile(tile_size: float, col_base: Color) -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("shatter_tiles")

	_col = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(tile_size - 0.12, 0.9, tile_size - 0.12)
	_col.shape = bs
	add_child(_col)

	var bm := BoxMesh.new()
	bm.size = Vector3(tile_size - 0.14, 0.9, tile_size - 0.14)
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = col_base
	_mat.roughness = 0.72
	_mesh = MeshInstance3D.new()
	_mesh.mesh = bm
	_mesh.material_override = _mat
	add_child(_mesh)


func shatter(dmg: float = 100.0) -> bool:
	if is_shattered:
		return false
	hp -= dmg
	if hp > 0.0:
		if _mat:
			_mat.albedo_color = Color(0.95, 0.72, 0.24) # Cracked solar gold warning!
		return false
	is_shattered = true
	if _col:
		_col.set_deferred("disabled", true)
	if _mesh:
		_mesh.visible = false
	AudioSynth.play("flak", 0.08, -2.0)
	if get_parent():
		GibBurst3D.spawn(get_parent(), global_position + Vector3.UP * 0.4, 8, Color(0.92, 0.90, 0.86), Color(0.98, 0.74, 0.16), 9.0, 0.45)
	return true
