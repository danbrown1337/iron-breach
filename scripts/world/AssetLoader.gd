class_name AssetLoader
extends RefCounted
## Automatic drop-in .glb / .gltf 3D model loader for enemies and weapons.
## Drop high-poly meshes into res://assets/models/enemies/<name>.glb or weapons/<name>.glb
## and they mount & animate automatically with zero code edits!

static func try_instantiate_model(res_path: String) -> Node3D:
	if not ResourceLoader.exists(res_path):
		return null
	var packed: Resource = load(res_path)
	if packed is PackedScene:
		var inst: Node = (packed as PackedScene).instantiate()
		if inst is Node3D:
			var anim: AnimationPlayer = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if anim != null and anim.get_animation_list().size() > 0:
				var list: PackedStringArray = anim.get_animation_list()
				var pick: String = "Walk" if anim.has_animation("Walk") else ("Idle" if anim.has_animation("Idle") else list[0])
				anim.play(pick)
			return inst as Node3D
	return null
