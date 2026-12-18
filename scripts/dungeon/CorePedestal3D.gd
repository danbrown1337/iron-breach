class_name CorePedestal3D
extends StaticBody3D
## PUZZLE 2 RECEIVER: Conduit Pedestal beside a Sealed Gate.
## Press [E] while carrying a SoulCore3D to socket it in and break a Boss Gate seal!

signal core_socketed(pedestal: CorePedestal3D)

var is_powered: bool = false
var _lbl: Label3D
var _ring_mat: StandardMaterial3D
var _light: OmniLight3D


func _ready() -> void:
	add_to_group("core_pedestals")
	add_to_group("interactables")
	collision_layer = 1
	collision_mask = 0

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.4, 1.3, 1.4)
	col.shape = bs
	col.position = Vector3(0.0, 0.65, 0.0)
	add_child(col)

	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.4, 1.25, 1.4)
	base.mesh = bm
	base.material_override = PBRMaterialLib.get_gothic_stone(Color(0.86, 0.86, 0.88), Color(0.22, 0.92, 0.56))
	base.position = Vector3(0.0, 0.625, 0.0)
	add_child(base)

	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_color = Color(0.95, 0.55, 0.14)
	_ring_mat.emission_enabled = true
	_ring_mat.emission = Color(0.95, 0.55, 0.14)
	_ring_mat.emission_energy_multiplier = 2.0

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.36
	tm.outer_radius = 0.52
	ring.mesh = tm
	ring.material_override = _ring_mat
	ring.position = Vector3(0.0, 1.32, 0.0)
	add_child(ring)

	_light = OmniLight3D.new()
	_light.light_color = Color(0.95, 0.55, 0.14)
	_light.light_energy = 1.6
	_light.omni_range = 6.0
	_light.position = Vector3(0.0, 1.8, 0.0)
	add_child(_light)

	_lbl = Label3D.new()
	_lbl.text = "EMPTY CONDUIT PEDESTAL\nNEEDS SOUL CORE [E]"
	_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_lbl.position = Vector3(0.0, 2.35, 0.0)
	_lbl.font_size = 34
	_lbl.outline_size = 9
	_lbl.modulate = Color(1.0, 0.78, 0.35)
	add_child(_lbl)


func get_interact_prompt() -> String:
	if is_powered:
		return "CONDUIT POWERED"
	return "[E] Socket SOUL CORE into Conduit Pedestal"


func interact(player: Node3D) -> void:
	if is_powered:
		return
	if player.has_method("deliver_soul_core"):
		var core: Node3D = player.call("deliver_soul_core")
		if core != null:
			is_powered = true
			if core.has_method("mark_socketed"):
				core.call("mark_socketed", global_position + Vector3(0.0, 1.85, 0.0))
			_ring_mat.albedo_color = Color(0.20, 0.96, 0.55)
			_ring_mat.emission = Color(0.20, 0.96, 0.55)
			_ring_mat.emission_energy_multiplier = 4.0
			_light.light_color = Color(0.20, 0.96, 0.55)
			_light.light_energy = 3.5
			_lbl.text = "CONDUIT POWERED!"
			_lbl.modulate = Color(0.25, 0.98, 0.58)
			AudioSynth.play("pickup")
			core_socketed.emit(self)
		else:
			RunState.trigger_callout("FIND A SOUL CORE IN THE WEST CRYPT!")
