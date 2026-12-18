class_name ArenaHazard3D
extends Area3D
## Dynamic Biome 2 & 3 Environmental Hazards:
## - "laser_grid"   (Reactor Core): Rotating sweeping crimson laser bar (jump or dash through with i-frames!)
## - "moving_pylon" (Obsidian Vault): Patrolling molten iron monolith sweeping corridors.

@export var hazard_mode: String = "laser_grid"
@export var patrol_axis: Vector3 = Vector3(1.0, 0.0, 0.0)
@export var patrol_range: float = 11.0
@export var speed: float = 1.15
@export var damage: float = 16.0

var _origin: Vector3 = Vector3.ZERO
var _time: float = 0.0
var _hit_cooldown: Dictionary = {}


func _ready() -> void:
	add_to_group("arena_hazards")
	_origin = global_position
	collision_layer = 0
	collision_mask = 2 # Players
	monitoring = true
	monitorable = false

	var col := CollisionShape3D.new()
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	if hazard_mode == "laser_grid":
		var bs := BoxShape3D.new()
		bs.size = Vector3(16.0, 0.45, 0.45)
		col.shape = bs
		var bm := BoxMesh.new()
		bm.size = Vector3(16.0, 0.24, 0.24)
		mi.mesh = bm
		mat.albedo_color = Color(0.98, 0.22, 0.16)
		# Center emitter hub
		var hub := MeshInstance3D.new()
		var hm := CylinderMesh.new()
		hm.top_radius = 0.6
		hm.bottom_radius = 0.8
		hm.height = 1.4
		hub.mesh = hm
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color(0.22, 0.24, 0.28)
		hub.material_override = hmat
		add_child(hub)
	else:
		# Patrolling Molten Pylon
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.2, 4.4, 2.2)
		col.shape = bs
		var bm := BoxMesh.new()
		bm.size = Vector3(2.1, 4.4, 2.1)
		mi.mesh = bm
		mat.albedo_color = Color(0.95, 0.36, 0.08)

	mi.material_override = mat
	add_child(col)
	add_child(mi)

	var light := OmniLight3D.new()
	light.light_color = mat.albedo_color
	light.light_energy = 2.4
	light.omni_range = 7.0
	add_child(light)

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_time += delta
	for k in _hit_cooldown.keys():
		_hit_cooldown[k] = float(_hit_cooldown[k]) - delta
		if float(_hit_cooldown[k]) <= 0.0:
			_hit_cooldown.erase(k)

	if hazard_mode == "laser_grid":
		rotation.y += speed * 0.72 * delta
	else:
		global_position = _origin + patrol_axis.normalized() * sin(_time * speed) * patrol_range


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("players") or not body.has_method("apply_damage"):
		return
	var oid: int = body.get_instance_id()
	if _hit_cooldown.has(oid):
		return
	_hit_cooldown[oid] = 0.65
	body.call("apply_damage", damage)
	if body.has_method("add_shake"):
		body.call("add_shake", 0.28)
