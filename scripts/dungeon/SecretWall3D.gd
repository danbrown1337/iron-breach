class_name SecretWall3D
extends StaticBody3D
## PUZZLE 3: CLASSIC DOOM / QUAKE DESTRUCTIBLE CRACKED SECRET WALL
## Glowing fractured masonry hiding a secret Mythic Relic chamber. Blast it open!

signal secret_discovered(wall: SecretWall3D)

var hp: float = 65.0
var is_broken: bool = false


func setup(sz: Vector3) -> void:
	add_to_group("secret_walls")
	collision_layer = 1 | 4 # Shootable!
	collision_mask = 0

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	col.shape = bs
	add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = PBRMaterialLib.get_cracked_secret_stone()
	add_child(mi)


func apply_damage(amount: float, _knock: Vector3 = Vector3.ZERO, _peer: int = 1, _chill: bool = false) -> bool:
	if is_broken:
		return false
	hp -= amount
	AudioSynth.play("flak", 0.1, -4.0)
	if get_parent():
		GibBurst3D.spawn(get_parent(), global_position, 5, Color(0.32, 0.28, 0.25), Color(0.98, 0.50, 0.12), 7.0, 0.32)
	if hp <= 0.0:
		is_broken = true
		AudioSynth.play("explosion")
		if get_parent():
			GibBurst3D.spawn(get_parent(), global_position, 16, Color(0.30, 0.26, 0.24), Color(0.98, 0.55, 0.15), 11.0, 0.48)
		RunState.trigger_callout("SECRET CHAMBER DISCOVERED!! +250 SCORE")
		RunState.score += 250
		RunState.score_changed.emit(RunState.score, RunState.kills, RunState.combo)
		secret_discovered.emit(self)
		queue_free()
		return true
	return false
