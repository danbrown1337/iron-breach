class_name DungeonDoor3D
extends StaticBody3D
## Massive carved Gothic Iron/Stone Vault Gate controlled by Dungeon Puzzles.
## Smoothly rises into the stone archway when all required puzzle locks are broken.

signal door_opened(door_id: String)

@export var door_id: String = "boss_gate"
@export var door_label: String = "SANCTUM BOSS GATE"
@export var required_locks: int = 2

var locks_broken: int = 0
var is_open: bool = false
var _closed_y: float = 3.2
var _open_y: float = 9.4
var _seal_mat: StandardMaterial3D
var _seal_light: OmniLight3D
var _status_lbl: Label3D


func setup(p_id: String, p_label: String, req_locks: int, width: float = 5.6, height: float = 6.2) -> void:
	door_id = p_id
	door_label = p_label
	required_locks = req_locks
	add_to_group("dungeon_doors")
	collision_layer = 1
	collision_mask = 0

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, height, 1.1)
	col.shape = bs
	add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(width, height, 1.0)
	mi.mesh = bm
	mi.material_override = PBRMaterialLib.get_carved_iron(Color(0.14, 0.13, 0.14))
	add_child(mi)

	# Glowing arcane rune seal medallion on both faces
	_seal_mat = StandardMaterial3D.new()
	_seal_mat.albedo_color = Color(0.95, 0.25, 0.12)
	_seal_mat.emission_enabled = true
	_seal_mat.emission = Color(0.95, 0.28, 0.10)
	_seal_mat.emission_energy_multiplier = 3.0

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.85
	tm.outer_radius = 1.18
	ring.mesh = tm
	ring.material_override = _seal_mat
	ring.rotation_degrees.x = 90.0
	ring.position = Vector3(0.0, 0.2, 0.56)
	add_child(ring)

	_seal_light = OmniLight3D.new()
	_seal_light.light_color = Color(0.98, 0.32, 0.14)
	_seal_light.light_energy = 2.6
	_seal_light.omni_range = 8.0
	_seal_light.position = Vector3(0.0, 0.2, 1.4)
	add_child(_seal_light)

	_status_lbl = Label3D.new()
	_status_lbl.position = Vector3(0.0, 2.2, 0.72)
	_status_lbl.font_size = 38
	_status_lbl.outline_size = 10
	_status_lbl.modulate = Color(1.0, 0.78, 0.45)
	add_child(_status_lbl)

	_closed_y = global_position.y
	_open_y = _closed_y + height + 0.4
	_refresh_label()


func unlock_one(reason: String = "") -> void:
	if is_open:
		return
	locks_broken += 1
	_refresh_label()
	if locks_broken >= required_locks:
		open_door(reason)
	else:
		AudioSynth.play("pickup")
		RunState.trigger_callout("%s: SEAL %d/%d BROKEN!" % [door_label, locks_broken, required_locks])


func open_door(reason: String = "") -> void:
	if is_open:
		return
	is_open = true
	_seal_mat.albedo_color = Color(0.18, 0.92, 0.52)
	_seal_mat.emission = Color(0.18, 0.95, 0.55)
	_seal_light.light_color = Color(0.18, 0.95, 0.55)
	_status_lbl.text = "%s — UNSEALED" % door_label
	_status_lbl.modulate = Color(0.25, 0.95, 0.55)
	AudioSynth.play("explosion", 0.04, -4.0)
	RunState.trigger_callout(reason if not reason.is_empty() else ("%s UNSEALED!" % door_label))
	door_opened.emit(door_id)


func _refresh_label() -> void:
	if _status_lbl:
		_status_lbl.text = "%s\nSEALS: %d / %d" % [door_label, locks_broken, required_locks]


func _process(delta: float) -> void:
	if is_open and global_position.y < _open_y:
		global_position.y = move_toward(global_position.y, _open_y, delta * 3.8)
