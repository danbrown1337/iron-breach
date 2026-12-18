class_name RuneSwitch3D
extends StaticBody3D
## PUZZLE 1: 3-SIGIL RUNE SEQUENCE SWITCH
## Shoot this glowing rune crystal (or press [E] nearby) in the exact symbol order
## carved above the Vault Gate to unseal it! Wrong order resets with a Demon warning.

signal activated(switch_node: RuneSwitch3D, rune_index: int)

@export var rune_index: int = 0
@export var rune_symbol: String = "I"
@export var rune_color: Color = Color(0.95, 0.25, 0.20)

var is_lit: bool = false
var _crystal_mat: StandardMaterial3D
var _crystal_mesh: MeshInstance3D
var _light: OmniLight3D


func setup(idx: int, symbol: String, col: Color) -> void:
	rune_index = idx
	rune_symbol = symbol
	rune_color = col
	add_to_group("rune_switches")
	add_to_group("interactables")
	collision_layer = 1 | 4 # Shootable AND solid!
	collision_mask = 0

	var col_shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.1, 2.2, 1.1)
	col_shape.shape = bs
	col_shape.position = Vector3(0.0, 1.1, 0.0)
	add_child(col_shape)

	# Carved stone plinth
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.1, 1.1, 1.1)
	base.mesh = bm
	base.material_override = PBRMaterialLib.get_gothic_stone(Color(0.86, 0.85, 0.84), col)
	base.position = Vector3(0.0, 0.55, 0.0)
	add_child(base)

	# Floating rune crystal
	_crystal_mat = StandardMaterial3D.new()
	_crystal_mat.albedo_color = col.darkened(0.35)
	_crystal_mat.emission_enabled = true
	_crystal_mat.emission = col
	_crystal_mat.emission_energy_multiplier = 1.2
	_crystal_mat.roughness = 0.2
	_crystal_mat.metallic = 0.4

	var oct := PrismMesh.new()
	oct.size = Vector3(0.7, 1.1, 0.7)
	_crystal_mesh = MeshInstance3D.new()
	_crystal_mesh.mesh = oct
	_crystal_mesh.material_override = _crystal_mat
	_crystal_mesh.position = Vector3(0.0, 1.75, 0.0)
	add_child(_crystal_mesh)

	_light = OmniLight3D.new()
	_light.light_color = col
	_light.light_energy = 1.6
	_light.omni_range = 5.5
	_light.position = Vector3(0.0, 1.8, 0.0)
	add_child(_light)

	var lbl := Label3D.new()
	lbl.text = "RUNE %s" % symbol
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0.0, 2.65, 0.0)
	lbl.font_size = 44
	lbl.outline_size = 10
	lbl.modulate = col.lightened(0.2)
	add_child(lbl)


func _process(delta: float) -> void:
	if _crystal_mesh:
		_crystal_mesh.rotate_y(delta * (3.2 if is_lit else 1.2))


func get_interact_prompt() -> String:
	return "ALREADY LIT [RUNE %s]" % rune_symbol if is_lit else "[E] or SHOOT — Activate Rune %s" % rune_symbol


func interact(_player: Node3D) -> void:
	trigger()


func apply_damage(_amount: float, _knock: Vector3 = Vector3.ZERO, _peer: int = 1, _chill: bool = false) -> bool:
	trigger()
	return false


func trigger() -> void:
	if is_lit:
		return
	activated.emit(self, rune_index)


func set_lit(lit: bool) -> void:
	is_lit = lit
	if _crystal_mat:
		_crystal_mat.emission_energy_multiplier = 4.5 if lit else 1.2
		_crystal_mat.albedo_color = rune_color.lightened(0.3) if lit else rune_color.darkened(0.35)
	if _light:
		_light.light_energy = 4.0 if lit else 1.6
