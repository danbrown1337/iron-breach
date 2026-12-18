class_name RelicAltar3D
extends StaticBody3D
## Physical in-world Roguelike Relic Shrine placed inside Puzzle Vaults & Secret Chambers!
## Walk up and press [E] to draft 1 of 3 Relics directly in the dungeon (no wave-end popups).

signal altar_activated(altar: RelicAltar3D)

var is_claimed: bool = false
var is_secret_mythic: bool = false
var _orb: MeshInstance3D
var _light: OmniLight3D
var _lbl: Label3D


func setup(secret_mythic: bool = false) -> void:
	is_secret_mythic = secret_mythic
	add_to_group("relic_altars")
	add_to_group("interactables")
	collision_layer = 1
	collision_mask = 0

	var col := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.6, 1.2, 1.6)
	col.shape = bs
	col.position = Vector3(0.0, 0.6, 0.0)
	add_child(col)

	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.6, 1.2, 1.6)
	base.mesh = bm
	var accent: Color = Color(0.98, 0.72, 0.14) if secret_mythic else Color(0.24, 0.78, 0.98)
	base.material_override = PBRMaterialLib.get_gothic_stone(Color(0.86, 0.85, 0.88), accent)
	base.position = Vector3(0.0, 0.6, 0.0)
	add_child(base)

	var sm := SphereMesh.new()
	sm.radius = 0.36
	sm.height = 0.72
	var omat := StandardMaterial3D.new()
	omat.albedo_color = accent
	omat.emission_enabled = true
	omat.emission = accent
	omat.emission_energy_multiplier = 3.8
	_orb = MeshInstance3D.new()
	_orb.mesh = sm
	_orb.material_override = omat
	_orb.position = Vector3(0.0, 1.85, 0.0)
	add_child(_orb)

	_light = OmniLight3D.new()
	_light.light_color = accent
	_light.light_energy = 2.8
	_light.omni_range = 8.0
	_light.position = Vector3(0.0, 2.0, 0.0)
	add_child(_light)

	_lbl = Label3D.new()
	_lbl.text = "MYTHIC RELIC SHRINE [E]" if secret_mythic else "RELIC ALTAR [E]"
	_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_lbl.position = Vector3(0.0, 2.65, 0.0)
	_lbl.font_size = 38
	_lbl.outline_size = 10
	_lbl.modulate = accent
	add_child(_lbl)


func _process(delta: float) -> void:
	if _orb and not is_claimed:
		_orb.rotate_y(delta * 2.2)
		_orb.position.y = 1.85 + sin(Time.get_ticks_msec() * 0.004) * 0.12


func get_interact_prompt() -> String:
	return "" if is_claimed else ("[E] Claim %s" % ("MYTHIC RELIC SHRINE" if is_secret_mythic else "RELIC ALTAR"))


func interact(_player: Node3D) -> void:
	if is_claimed:
		return
	is_claimed = true
	if _orb:
		_orb.visible = false
	if _light:
		_light.light_energy = 0.2
	if _lbl:
		_lbl.text = "SHRINE CLAIMED"
		_lbl.modulate = Color(0.5, 0.5, 0.55)
	AudioSynth.play("pickup")
	altar_activated.emit(self)
