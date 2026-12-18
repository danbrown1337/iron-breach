class_name DamageNumber3D
extends Label3D
## Crisp billboarded floating 3D damage popup above struck enemies.

var _vel: Vector3 = Vector3(0.0, 2.2, 0.0)
var _life: float = 0.62
var _max_life: float = 0.62


static func spawn(parent: Node, pos: Vector3, amount: float, is_heavy: bool = false, col: Color = Color(0.98, 0.96, 0.92)) -> DamageNumber3D:
	var lbl := DamageNumber3D.new()
	lbl.text = "%d" % maxi(1, int(round(amount)))
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 56 if is_heavy else 40
	lbl.outline_size = 10
	lbl.modulate = col
	lbl._vel = Vector3(randf_range(-0.9, 0.9), randf_range(2.0, 3.0), randf_range(-0.9, 0.9))
	parent.add_child(lbl)
	lbl.global_position = pos + Vector3(randf_range(-0.35, 0.35), 0.15, randf_range(-0.35, 0.35))
	return lbl


func _process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	global_position += _vel * delta
	_vel.y = maxf(0.2, _vel.y - 3.6 * delta)
	modulate.a = clampf((_life / _max_life) * 1.6, 0.0, 1.0)
