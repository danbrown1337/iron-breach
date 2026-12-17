class_name RelicDraftUI
extends Control
## Between-sector 1-of-3 Roguelite Relic Draft screen (Mouse, 1/2/3 keys, and Gamepad focus).

signal relic_picked(relic_id: String)

var _header_label: Label
var _cards_row: HBoxContainer
var _current_choices: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.04, 0.05, 0.88)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	center.add_child(vbox)

	_header_label = Label.new()
	_header_label.text = "SECTOR CLEARED — CHOOSE A COMBAT RELIC"
	_header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_label.add_theme_font_size_override("font_size", 26)
	_header_label.add_theme_color_override("font_color", Color(0.96, 0.62, 0.04))
	vbox.add_child(_header_label)

	var hint := Label.new()
	hint.text = "Press [1], [2], [3] or click a card to install and breach the next sector."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color(0.74, 0.72, 0.68))
	vbox.add_child(hint)

	_cards_row = HBoxContainer.new()
	_cards_row.add_theme_constant_override("separation", 16)
	vbox.add_child(_cards_row)


func open_draft(sector_num: int, choices: Array[Dictionary]) -> void:
	_current_choices = choices
	_header_label.text = "SECTOR %d CLEARED (+25 HP) — CHOOSE A COMBAT RELIC" % sector_num
	for c in _cards_row.get_children():
		c.queue_free()

	for i in range(choices.size()):
		var rel: Dictionary = choices[i]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(260, 190)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD
		btn.text = "[%d] %s\n%s\n\n%s" % [i + 1, str(rel["rarity"]), str(rel["name"]), str(rel["desc"])]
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
