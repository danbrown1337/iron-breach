class_name ExitPortal3D
extends Area3D
## Swirling Gothic Descent Portal inside the Boss Sanctum.
## Activates once the Floor Boss is slain — step inside or press [E] to descend deeper!

signal descend_requested()

var is_active: bool = false
var _ring: MeshInstance3D
var _core: MeshInstance3D
var _light: OmniLight3D
var _lbl: Label3D


func _ready() -> void:
	add_to_group("exit_portals")
	add_to_group("interactables")
	collision_layer = 0
	collision_mask = 2
	monitoring = true

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 2.0
	col.shape = sph
	col.position = Vector3(0.0, 2.0, 0.0)
	add_child(col)

	var tm := TorusMesh.new()
	tm.inner_radius = 1.6
	tm.outer_radius = 2.1
	_ring = MeshInstance3D.new()
	_ring.mesh = tm
	_ring.material_override = PBRMaterialLib.get_carved_iron(Color(0.18, 0.16, 0.18), Color(0.95, 0.45, 0.10))
	_ring.rotation_degrees.x = 90.0
	_ring.position = Vector3(0.0, 2.2, 0.0)
	add_child(_ring)

	var cm := CylinderMesh.new()
	cm.top_radius = 1.55
	cm.bottom_radius = 1.55
	cm.height = 0.12
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.18, 0.94, 0.56, 0.72)
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.emission_enabled = true
	cmat.emission = Color(0.18, 0.96, 0.58)
	cmat.emission_energy_multiplier = 3.5
	_core = MeshInstance3D.new()
	_core.mesh = cm
	_core.material_override = cmat
	_core.rotation_degrees.x = 90.0
	_core.position = Vector3(0.0, 2.2, 0.0)
	_core.visible = false
	add_child(_core)

	_light = OmniLight3D.new()
	_light.light_color = Color(0.20, 0.96, 0.58)
	_light.light_energy = 0.0
	_light.omni_range = 14.0
	_light.position = Vector3(0.0, 2.2, 0.0)
	add_child(_light)

	_lbl = Label3D.new()
	_lbl.text = "DESCENT PORTAL\n(SLAY THE SANCTUM BOSS TO ACTIVATE)"
	_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_lbl.position = Vector3(0.0, 4.7, 0.0)
	_lbl.font_size = 38
	_lbl.outline_size = 10
	_lbl.modulate = Color(0.85, 0.60, 0.45)
	add_child(_lbl)

	body_entered.connect(_on_body_entered)


func activate() -> void:
	if is_active:
		return
	is_active = true
	_core.visible = true
	_light.light_energy = 4.2
	_lbl.text = "DESCENT PORTAL ACTIVE\nSTEP THROUGH OR PRESS [E] FOR NEXT FLOOR"
	_lbl.modulate = Color(0.28, 1.0, 0.62)
	AudioSynth.play("pickup")
	RunState.trigger_callout("DESCENT PORTAL OPEN — ENTER TO DESCEND!")


func _process(delta: float) -> void:
	if is_active and _ring:
		_ring.rotate_z(delta * 1.4)


func get_interact_prompt() -> String:
	return "[E] Descend to Next Dungeon Floor" if is_active else "Slay the Boss to open the Descent Portal"


func interact(_player: Node3D) -> void:
	if is_active:
		descend_requested.emit()


func _on_body_entered(body: Node3D) -> void:
	if is_active and body.is_in_group("players"):
		descend_requested.emit()
