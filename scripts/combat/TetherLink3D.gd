class_name TetherLink3D
extends Node3D
## Chamber Payload: PLASMA TETHER — Links two targets (Enemy-to-Enemy OR Player-to-Player Co-op Clothesline!).
## - Enemy-Enemy Tether: 60% of damage dealt to either enemy arcs to the linked enemy!
## - Co-op Clothesline Tether: Any enemy crossing the live beam between two players gets SLICED!
## - Detonated by SUPERNOVA for massive tether rupture damage!

var node_a: Node3D = null
var node_b: Node3D = null
var is_coop_clothesline: bool = false
var owner_peer_id: int = 1
var life: float = 7.5
var _beam: MeshInstance3D
var _slice_cd: Dictionary = {}


static func create_link(parent: Node, a: Node3D, b: Node3D, peer_id: int, coop_line: bool = false) -> TetherLink3D:
	var link := TetherLink3D.new()
	link.node_a = a
	link.node_b = b
	link.owner_peer_id = peer_id
	link.is_coop_clothesline = coop_line
	parent.add_child(link)
	return link


func _ready() -> void:
	add_to_group("tether_links")
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.065 if is_coop_clothesline else 0.055
	cyl.bottom_radius = 0.065 if is_coop_clothesline else 0.055
	cyl.height = 1.0
	cyl.radial_segments = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.18, 0.92, 1.0)
	_beam = MeshInstance3D.new()
	_beam.mesh = cyl
	_beam.material_override = mat
	add_child(_beam)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0 or not is_instance_valid(node_a) or not is_instance_valid(node_b):
		queue_free()
		return

	var pa: Vector3 = node_a.global_position + Vector3.UP * 1.1
	var pb: Vector3 = node_b.global_position + Vector3.UP * 1.1
	var diff: Vector3 = pb - pa
	var dist: float = maxf(0.1, diff.length())
	global_position = (pa + pb) * 0.5
	if absf(diff.normalized().dot(Vector3.UP)) < 0.999:
		look_at(pb, Vector3.UP)
	_beam.rotation.x = PI * 0.5
	_beam.scale = Vector3(1.0, dist, 1.0)

	# Co-op Clothesline or Enemy-Beam slicing!
	for k in _slice_cd.keys():
		_slice_cd[k] = float(_slice_cd[k]) - delta
		if float(_slice_cd[k]) <= 0.0:
			_slice_cd.erase(k)

	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e == node_a or e == node_b or not (e is Node3D):
			continue
		var oid: int = e.get_instance_id()
		if _slice_cd.has(oid):
			continue
		var ep: Vector3 = (e as Node3D).global_position + Vector3.UP * 1.0
		var closest: Vector3 = Geometry3D.get_closest_point_to_segment(ep, pa, pb)
		if ep.distance_to(closest) <= 1.05 and e.has_method("apply_damage"):
			_slice_cd[oid] = 0.28
			var slice_dmg: float = 48.0 if is_coop_clothesline else 24.0
			e.call("apply_damage", slice_dmg, Vector3.UP * 5.0, owner_peer_id, false)


func propagate_damage(source_node: Node3D, dmg: float, attacker_peer: int) -> void:
	if is_coop_clothesline:
		return
	var other: Node3D = node_b if source_node == node_a else (node_a if source_node == node_b else null)
	if other != null and is_instance_valid(other) and other.has_method("apply_damage"):
		other.call("apply_damage", dmg * 0.60, Vector3.ZERO, attacker_peer, false, true) # skip re-propagation


func detonate_rupture(rupture_dmg: float = 110.0) -> void:
	AudioSynth.play("explosion")
	for n in [node_a, node_b]:
		if is_instance_valid(n) and n.is_in_group("enemies") and n.has_method("apply_damage"):
			if get_parent():
				ExplosionVFX3D.spawn(get_parent(), n.global_position + Vector3.UP, 4.2, Color(0.20, 0.90, 1.0))
			n.call("apply_damage", rupture_dmg, Vector3.UP * 8.0, owner_peer_id, false, true)
	RunState.trigger_callout("TETHER RUPTURE!!")
	queue_free()
