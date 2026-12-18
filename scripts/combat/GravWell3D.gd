class_name GravWell3D
extends Node3D
## Chamber Payload: SINGULARITY WELL — Pulls all nearby enemies & projectiles into a tight
## swirling cluster for 3.8s. Detonated by SUPERNOVA for a massive chain blast!

var pull_radius: float = 11.5
var pull_strength: float = 15.0
var life: float = 3.8
var owner_peer_id: int = 1
var _core: MeshInstance3D
var _ring: MeshInstance3D


func _ready() -> void:
	add_to_group("grav_wells")

	var sm := SphereMesh.new()
	sm.radius = 0.55
	sm.height = 1.1
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color = Color(0.05, 0.04, 0.08)
	_core = MeshInstance3D.new()
	_core.mesh = sm
	_core.material_override = cmat
	add_child(_core)

	var tm := TorusMesh.new()
	tm.inner_radius = 0.85
	tm.outer_radius = 1.15
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(0.98, 0.78, 0.16)
	_ring = MeshInstance3D.new()
	_ring.mesh = tm
	_ring.material_override = rmat
	add_child(_ring)

	var light := OmniLight3D.new()
	light.light_color = Color(0.98, 0.78, 0.16)
	light.light_energy = 3.0
	light.omni_range = 10.0
	add_child(light)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	if _ring:
		_ring.rotate_y(delta * 6.5)
		_ring.rotate_x(delta * 3.8)
	if _core:
		var pulse: float = 1.0 + sin(Time.get_ticks_msec() * 0.015) * 0.15
		_core.scale = Vector3.ONE * pulse

	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is CharacterBody3D):
			continue
		var enemy: CharacterBody3D = e as CharacterBody3D
		var to_well: Vector3 = global_position - (enemy.global_position + Vector3.UP * 0.9)
		var dist: float = to_well.length()
		if dist > 0.4 and dist <= pull_radius:
			var force: float = (1.0 - dist / pull_radius) * pull_strength
			var pull_vec: Vector3 = to_well.normalized() * force
			enemy.velocity += pull_vec * delta * 6.0
			if enemy.has_method("apply_external_pull"):
				enemy.call("apply_external_pull", pull_vec * delta * 3.2)


func detonate_singularity(bonus_dmg: float = 135.0) -> void:
	AudioSynth.play("explosion")
	if get_parent():
		ExplosionVFX3D.spawn(get_parent(), global_position, 9.0, Color(1.0, 0.80, 0.18))
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node3D and (e as Node3D).global_position.distance_to(global_position) <= 9.5:
			if e.has_method("apply_damage"):
				e.call("apply_damage", bonus_dmg, ((e as Node3D).global_position - global_position).normalized() * 14.0, owner_peer_id, true)
	RunState.trigger_callout("SINGULARITY DETONATION!!")
	queue_free()
