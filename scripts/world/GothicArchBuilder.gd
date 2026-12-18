class_name GothicArchBuilder
extends RefCounted
## Sculpted Gothic Cathedral Architectural Prop Kit for Modern Forward+ Dungeons.
## Replaces flat box walls with pointed gothic vaulted arches, fluted stepped columns,
## wall buttresses, iron chains, animated fire braziers, rising ember GPUParticles3D,
## volumetric cathedral skylight shafts, and scattered floor masonry rubble!

const FIRE_SHADER: Shader = preload("res://shaders/fire_brazier.gdshader")


static func add_gothic_column(parent: Node3D, pos: Vector3, height: float, stone_mat: Material, iron_mat: Material) -> void:
	var col := StaticBody3D.new()
	col.collision_layer = 1
	col.collision_mask = 0
	col.position = pos
	parent.add_child(col)

	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.8, height, 1.8)
	shape.shape = bs
	shape.position = Vector3(0.0, height * 0.5, 0.0)
	col.add_child(shape)

	# Stepped carved plinth base
	_box(col, Vector3(0.0, 0.25, 0.0), Vector3(2.4, 0.5, 2.4), stone_mat)
	_box(col, Vector3(0.0, 0.72, 0.0), Vector3(2.0, 0.45, 2.0), stone_mat)

	# Fluted 12-sided stone shaft
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.72
	cm.bottom_radius = 0.78
	cm.height = height - 1.7
	cm.radial_segments = 12
	shaft.mesh = cm
	shaft.material_override = stone_mat
	shaft.position = Vector3(0.0, height * 0.5, 0.0)
	col.add_child(shaft)

	# Forged iron reinforcement collars
	for ry in [2.2, height - 2.2]:
		var band := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.80
		bm.bottom_radius = 0.80
		bm.height = 0.24
		bm.radial_segments = 12
		band.mesh = bm
		band.material_override = iron_mat
		band.position = Vector3(0.0, ry, 0.0)
		col.add_child(band)

	# Flared carved capital crown
	_box(col, Vector3(0.0, height - 0.65, 0.0), Vector3(2.05, 0.5, 2.05), stone_mat)
	_box(col, Vector3(0.0, height - 0.22, 0.0), Vector3(2.5, 0.44, 2.5), stone_mat)


static func add_pointed_arch(parent: Node3D, pos: Vector3, span: float, height: float, rotate_y_90: bool, stone_mat: Material) -> void:
	var arch := Node3D.new()
	arch.position = pos
	if rotate_y_90:
		arch.rotation_degrees.y = 90.0
	parent.add_child(arch)

	var half: float = span * 0.5
	# Side jamb ribs
	_box(arch, Vector3(-half, height * 0.35, 0.0), Vector3(0.75, height * 0.7, 1.35), stone_mat)
	_box(arch, Vector3( half, height * 0.35, 0.0), Vector3(0.75, height * 0.7, 1.35), stone_mat)

	# Angled pointed gothic vault ribs meeting at apex keystone
	var rib_len: float = half * 1.18
	var left_rib := _box(arch, Vector3(-half * 0.52, height * 0.82, 0.0), Vector3(rib_len, 0.72, 1.30), stone_mat)
	left_rib.rotation_degrees.z = 34.0
	var right_rib := _box(arch, Vector3( half * 0.52, height * 0.82, 0.0), Vector3(rib_len, 0.72, 1.30), stone_mat)
	right_rib.rotation_degrees.z = -34.0
	# Carved keystone at apex
	_box(arch, Vector3(0.0, height * 0.98, 0.0), Vector3(0.85, 0.95, 1.45), stone_mat)


static func add_wall_buttresses(parent: Node3D, center: Vector3, sz: Vector3, stone_mat: Material, iron_mat: Material) -> void:
	var hx: float = sz.x * 0.5 - 0.45
	var hz: float = sz.z * 0.5 - 0.45
	var h: float = sz.y
	# Corner stone pilasters & upper ceiling rib beams
	for sx in [-hx, hx]:
		for sz_off in [-hz, hz]:
			_box(parent, Vector3(center.x + sx, h * 0.5, center.z + sz_off), Vector3(1.1, h, 1.1), stone_mat)
	# Overhead vaulted stone ceiling ribs + dark iron tie-beams
	_box(parent, Vector3(center.x, h - 0.35, center.z - hz * 0.45), Vector3(sz.x - 1.0, 0.75, 0.85), stone_mat)
	_box(parent, Vector3(center.x, h - 0.35, center.z + hz * 0.45), Vector3(sz.x - 1.0, 0.75, 0.85), stone_mat)
	_box(parent, Vector3(center.x, h - 0.9, center.z), Vector3(sz.x - 2.0, 0.22, 0.22), iron_mat)


static func add_hanging_brazier(parent: Node3D, pos: Vector3, ceiling_y: float, flame_col: Color, iron_mat: Material, cast_shadow: bool) -> OmniLight3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)

	# Iron hanging chain up to ceiling
	var chain_h: float = maxf(0.5, ceiling_y - pos.y)
	var chain := MeshInstance3D.new()
	var chm := CylinderMesh.new()
	chm.top_radius = 0.05
	chm.bottom_radius = 0.05
	chm.height = chain_h
	chm.radial_segments = 6
	chain.mesh = chm
	chain.material_override = iron_mat
	chain.position = Vector3(0.0, chain_h * 0.5, 0.0)
	root.add_child(chain)

	# Ornate iron brazier basin + 3 iron claws
	var basin := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.62
	bm.bottom_radius = 0.26
	bm.height = 0.45
	bm.radial_segments = 10
	basin.mesh = bm
	basin.material_override = iron_mat
	root.add_child(basin)

	# Glowing coal bed
	var coals := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.52
	cm.bottom_radius = 0.42
	cm.height = 0.12
	var coal_mat := StandardMaterial3D.new()
	coal_mat.albedo_color = flame_col
	coal_mat.emission_enabled = true
	coal_mat.emission = flame_col
	coal_mat.emission_energy_multiplier = 4.5
	coals.mesh = cm
	coals.material_override = coal_mat
	coals.position = Vector3(0.0, 0.20, 0.0)
	root.add_child(coals)

	# Animated Flame Shader Cone!
	var flame := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.04
	fm.bottom_radius = 0.46
	fm.height = 1.05
	fm.radial_segments = 10
	var smat := ShaderMaterial.new()
	smat.shader = FIRE_SHADER
	smat.set_shader_parameter("outer_color", Vector3(flame_col.r, flame_col.g, flame_col.b))
	smat.set_shader_parameter("core_color", Vector3(1.0, 0.94, 0.72))
	flame.mesh = fm
	flame.material_override = smat
	flame.position = Vector3(0.0, 0.72, 0.0)
	root.add_child(flame)

	# Rising glowing Ember GPUParticles3D!
	var embers := GPUParticles3D.new()
	embers.position = Vector3(0.0, 0.45, 0.0)
	embers.amount = 14
	embers.lifetime = 2.0
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 28.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.8
	pm.gravity = Vector3(0.0, 0.35, 0.0)
	pm.scale_min = 0.03
	pm.scale_max = 0.07
	pm.color = flame_col
	embers.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.14, 0.14)
	var qmat := StandardMaterial3D.new()
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qmat.albedo_color = flame_col.lightened(0.35)
	quad.material = qmat
	embers.draw_pass_1 = quad
	root.add_child(embers)

	# Volumetric Shadow-Casting Brazier Light
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 0.75, 0.0)
	light.light_color = flame_col
	light.light_energy = 3.6
	light.light_volumetric_fog_energy = 2.4
	light.omni_range = 19.0
	light.shadow_enabled = cast_shadow
	light.shadow_bias = 0.08
	root.add_child(light)
	return light


static func add_volumetric_skylight(parent: Node3D, pos: Vector3, light_col: Color) -> void:
	# Dramatic volumetric cathedral godray beam pouring down onto wet stone floor!
	var spot := SpotLight3D.new()
	spot.position = pos
	spot.rotation_degrees = Vector3(-72.0, 22.0, 0.0)
	spot.light_color = light_col
	spot.light_energy = 8.5
	spot.light_volumetric_fog_energy = 5.5
	spot.spot_range = 24.0
	spot.spot_angle = 28.0
	spot.shadow_enabled = true
	parent.add_child(spot)


static func add_floor_rubble(parent: Node3D, pos: Vector3, stone_mat: Material, count: int = 5) -> void:
	for _i in range(count):
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(randf_range(0.28, 0.72), randf_range(0.16, 0.38), randf_range(0.28, 0.72))
		mi.mesh = bm
		mi.material_override = stone_mat
		mi.position = pos + Vector3(randf_range(-1.4, 1.4), bm.size.y * 0.45, randf_range(-1.4, 1.4))
		mi.rotation_degrees = Vector3(randf_range(-14, 14), randf_range(0, 360), randf_range(-14, 14))
		parent.add_child(mi)


static func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
