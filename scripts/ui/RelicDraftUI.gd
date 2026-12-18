class_name RelicDraftUI
extends Control
## Between-sector 1-of-3 Roguelite Relic Draft screen displaying Synergy Set progress
## ([BALLISTIC], [VOLT], [THERMAL], [VANGUARD]) with keyboard [1/2/3], mouse, and gamepad support.

signal relic_picked(relic_id: String)

var _header_label: Label
var _synergy_label: Label
var _cards_row: HBoxContainer
var _current_choices: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.04, 0.05, 0.90)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	center.add_child(vbox)

	_header_label = Label.new()
	_header_label.text = "SECTOR CLEARED — CHOOSE A COMBAT RELIC"
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_label.add_theme_font_size_override("font_size", 26)
	_header_label.add_theme_color_override("font_color", Color(0.96, 0.62, 0.04))
	vbox.add_child(_header_label)

	_synergy_label = Label.new()
	_synergy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_synergy_label.add_theme_font_size_override("font_size", 13)
	_synergy_label.add_theme_color_override("font_color", Color(0.45, 0.82, 0.98))
	vbox.add_child(_synergy_label)

	var hint := Label.new()
	hint.text = "Stack 3 relics of the same tag to unlock a Set Synergy! Press [1], [2], [3] or click."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color(0.74, 0.72, 0.68))
	vbox.add_child(hint)

	_cards_row = HBoxContainer.new()
	_cards_row.add_theme_constant_override("separation", 16)
	vbox.add_child(_cards_row)

	var drum_hdr := Label.new()
	drum_hdr.text = "BREACH DRUM SEQUENCE (Click any 2 chambers to swap your RMB Fan-The-Hammer combo order):"
	drum_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drum_hdr.add_theme_font_size_override("font_size", 12)
	drum_hdr.add_theme_color_override("font_color", Color(0.96, 0.78, 0.24))
	vbox.add_child(drum_hdr)

	_drum_row = HBoxContainer.new()
	_drum_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_drum_row.add_theme_constant_override("separation", 8)
	vbox.add_child(_drum_row)


var _drum_row: HBoxContainer
var _active_rig: WeaponRig = null
var _swap_first_idx: int = -1


func set_weapon_rig(rig: WeaponRig) -> void:
	_active_rig = rig


func _refresh_drum_strip() -> void:
	if _drum_row == null or _active_rig == null:
		return
	for c in _drum_row.get_children():
		c.queue_free()
	for i in range(_active_rig.chambers.size()):
		var pid: String = _active_rig.chambers[i]
		var def: Dictionary = WeaponRig.PAYLOADS.get(pid, WeaponRig.PAYLOADS["RAIL_LANCE"])
		var b := Button.new()
		b.custom_minimum_size = Vector2(124, 44)
		b.text = "#%d %s" % [i + 1, str(def["short"])]
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.24, 0.20, 0.10) if i == _swap_first_idx else Color(0.11, 0.11, 0.13)
		st.border_color = Color(1.0, 0.9, 0.3) if i == _swap_first_idx else def["color"]
		st.set_border_width_all(2)
		st.set_corner_radius_all(5)
		b.add_theme_stylebox_override("normal", st)
		var slot_idx: int = i
		b.pressed.connect(func() -> void:
			if _swap_first_idx == -1:
				_swap_first_idx = slot_idx
			elif _swap_first_idx == slot_idx:
				_swap_first_idx = -1
			else:
				_active_rig.swap_chambers(_swap_first_idx, slot_idx)
				_swap_first_idx = -1
				AudioSynth.play("pickup")
			_refresh_drum_strip()
		)
		_drum_row.add_child(b)


func open_draft(sector_num: int, choices: Array[Dictionary]) -> void:
	_current_choices = choices
	_swap_first_idx = -1
	_refresh_drum_strip()
	var med_heal: int = 25 + int(SaveManager.get_meta_bonuses().get("sector_heal_bonus", 0.0))
	_header_label.text = "SECTOR %d CLEARED (+%d HP) — CHOOSE A COMBAT RELIC" % [sector_num, med_heal]

	var counts: Dictionary = RelicDB.get_tag_counts(RunState.owned_relic_ids)
	var parts: PackedStringArray = []
	for tag in ["BALLISTIC", "VOLT", "THERMAL", "VANGUARD"]:
		var n: int = int(counts.get(tag, 0))
		var mark: String = " ★" if n >= 3 else ""
		parts.append("[%s %d/3%s]" % [tag, mini(3, n), mark])
	_synergy_label.text = "SYNERGY TRACKER:   " + "   ".join(parts)

	for c in _cards_row.get_children():
		c.queue_free()

	for i in range(choices.size()):
		var rel: Dictionary = choices[i]
		var tag: String = str(rel.get("tag", "CORE"))
		var cur_tag_n: int = int(counts.get(tag, 0))
		var syn_hint: String = "  (UNLOCKS SET!)" if cur_tag_n == 2 else ""

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(270, 210)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD
		btn.text = "[%d] %s • [%s]%s\n%s\n\n%s" % [
			i + 1, str(rel["rarity"]), tag, syn_hint, str(rel["name"]), str(rel["desc"])
		]
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.11, 0.10, 0.11)
		st.border_color = rel["accent"]
		st.set_border_width_all(2)
		st.set_corner_radius_all(8)
		st.set_content_margin_all(16)
		btn.add_theme_stylebox_override("normal", st)
		var hv := st.duplicate() as StyleBoxFlat
		hv.bg_color = Color(0.16, 0.15, 0.16)
		btn.add_theme_stylebox_override("hover", hv)
		var rid: String = str(rel["id"])
		btn.pressed.connect(func() -> void: _pick(rid))
		_cards_row.add_child(btn)
		if i == 0:
			btn.call_deferred("grab_focus")

	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_1 and _current_choices.size() >= 1:
			_pick(str(_current_choices[0]["id"]))
		elif event.keycode == KEY_2 and _current_choices.size() >= 2:
			_pick(str(_current_choices[1]["id"]))
		elif event.keycode == KEY_3 and _current_choices.size() >= 3:
			_pick(str(_current_choices[2]["id"]))


func _pick(relic_id: String) -> void:
	visible = false
	relic_picked.emit(relic_id)
