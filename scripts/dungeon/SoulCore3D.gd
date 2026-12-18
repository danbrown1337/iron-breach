class_name SoulCore3D
extends Node3D
## PUZZLE 2: PHYSICAL SOUL CORE BATTERY
## Glowing emerald-gold relic resting in a crypt wing. Press [E] to pick it up,
## carry it through demon ambushes, and socket it into a CorePedestal3D to break a Boss Gate seal!

var is_carried: bool = false
var is_socketed: bool = false
var _mesh: MeshInstance3D
var _ring: MeshInstance3D
var _prompt_lbl: Label3D
var _phase: float = 0.0


func _ready() -> void:
	add_to_group("soul_cores")
	add_to_group("interactables")

	var sm := SphereMesh.new()
	sm.radius = 0.34
	sm.height = 0.68
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.96, 0.58)
	mat.emission_enabled = true
	mat.emission = Color(0.20, 0.95, 0.55)
	mat.emission_energy_multiplier = 3.5
	mat.roughness = 0.15
	_mesh = MeshInstance3D.new()
	_mesh.mesh = sm
	_mesh.material_override = mat
	add_child(_mesh)

	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.52
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.98, 0.78, 0.18)
	rmat.metallic = 0.85
	rmat.roughness = 0.25
	rmat.emission_enabled = true
	rmat.emission = Color(0.95, 0.72, 0.15)
	rmat.emission_energy_multiplier = 1.6
	_ring = MeshInstance3D.new()
	_ring.mesh = tm
	_ring.material_override = rmat
	add_child(_ring)

	var light := OmniLight3D.new()
	light.light_color = Color(0.22, 0.96, 0.58)
	light.light_energy = 2.8
	light.omni_range = 7.5
	add_child(light)

	_prompt_lbl = Label3D.new()
	_prompt_lbl.text = "SOUL CORE\n[E] CARRY TO BOSS GATE PEDESTAL"
	_prompt_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_lbl.position = Vector3(0.0, 0.95, 0.0)
	_prompt_lbl.font_size = 34
	_prompt_lbl.outline_size = 9
	_prompt_lbl.modulate = Color(0.35, 1.0, 0.68)
	add_child(_prompt_lbl)


func _process(delta: float) -> void:
	_phase += delta * 2.8
	if _ring:
		_ring.rotate_y(delta * 2.4)
		_ring.rotate_x(delta * 1.6)
	if not is_carried and not is_socketed and _mesh:
		_mesh.position.y = sin(_phase) * 0.12


func get_interact_prompt() -> String:
	if is_carried or is_socketed:
		return ""
	return "[E] Pick up SOUL CORE"


func interact(player: Node3D) -> void:
	if is_carried or is_socketed:
		return
	if player.has_method("pickup_soul_core") and bool(player.call("pickup_soul_core", self)):
		is_carried = true
		if _prompt_lbl:
			_prompt_lbl.visible = false
		AudioSynth.play("pickup")
		RunState.trigger_callout("SOUL CORE ACQUIRED — SOCKET AT BOSS GATE!")


func mark_socketed(socket_pos: Vector3) -> void:
	is_carried = false
	is_socketed = true
	global_position = socket_pos
	if _prompt_lbl:
		_prompt_lbl.visible = false
