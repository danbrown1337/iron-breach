class_name GameHUD
extends Control
## Modern Gothic-Demon Dungeon FPS HUD:
## Live Puzzle Objective Tracker, [E] Interaction Prompt, Crosshair/Hitmarker,
## Boss Health Bar, Vitals, 4-Weapon Arsenal Strip, and Achievement Unlock Toasts.

var _sector_label: Label
var _objective_label: Label
var _hostiles_label: Label
var _score_label: Label
var _callout_label: Label
var _interact_label: Label
var _hp_bar: ProgressBar
var _hp_text: Label
var _armor_bar: ProgressBar
var _dash_bar: ProgressBar
var _buff_label: Label
var _weapon_labels: Array[Label] = []
var _boss_box: VBoxContainer
var _boss_title_label: Label
var _boss_bar: ProgressBar
var _flash_rect: ColorRect
var _hitmarker_label: Label
var _toast_panel: PanelContainer
var _toast_label: Label

var _callout_timer: float = 0.0
var _hitmarker_timer: float = 0.0
var _flash_alpha: float = 0.0
var _flash_color: Color = Color(0.85, 0.15, 0.15, 0.0)
var _toast_timer: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()

	RunState.score_changed.connect(_on_score_changed)
	RunState.sector_changed.connect(_on_sector_changed)
	RunState.callout_triggered.connect(show_callout)
	SaveManager.achievement_unlocked.connect(_on_achievement_unlocked)


func _build_hud() -> void:
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.color = Color(1, 0, 0, 0)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash_rect)

	# Crosshair & Hitmarker
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var cross := Label.new()
	cross.text = "+"
	cross.add_theme_font_size_override("font_size", 24)
	cross.add_theme_color_override("font_color", Color(0.98, 0.98, 0.96, 0.88))
	center.add_child(cross)

	_hitmarker_label = Label.new()
	_hitmarker_label.text = "X"
	_hitmarker_label.visible = false
	_hitmarker_label.add_theme_font_size_override("font_size", 22)
	_hitmarker_label.add_theme_color_override("font_color", Color(0.98, 0.72, 0.12))
	center.add_child(_hitmarker_label)

	# Center-Bottom [E] Dungeon Interact Prompt
	_interact_label = Label.new()
	_interact_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_interact_label.offset_left = -280
	_interact_label.offset_right = 280
	_interact_label.offset_top = -135
	_interact_label.offset_bottom = -95
	_interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_interact_label.add_theme_font_size_override("font_size", 18)
	_interact_label.add_theme_color_override("font_color", Color(0.32, 1.0, 0.65))
	_interact_label.visible = false
	add_child(_interact_label)

	# Top-Left Floor, Puzzle Objective & Score
	var tl := VBoxContainer.new()
	tl.position = Vector2(18, 16)
	add_child(tl)

	_sector_label = Label.new()
	_sector_label.text = "FLOOR 1 // IRON CATACOMBS"
	_sector_label.add_theme_color_override("font_color", Color(0.98, 0.62, 0.14))
	_sector_label.add_theme_font_size_override("font_size", 15)
	tl.add_child(_sector_label)

	_objective_label = Label.new()
	_objective_label.text = "UNSEAL BOSS GATE: [WEST] Soul Core  |  [EAST] 3-Rune Seal"
	_objective_label.add_theme_color_override("font_color", Color(0.32, 0.96, 0.64))
	_objective_label.add_theme_font_size_override("font_size", 13)
	tl.add_child(_objective_label)

	_hostiles_label = Label.new()
	_hostiles_label.text = "DEMONS IN DUNGEON: 0"
	_hostiles_label.add_theme_font_size_override("font_size", 13)
	tl.add_child(_hostiles_label)

	_score_label = Label.new()
	_score_label.text = "SCORE: 0   KILLS: 0"
	_score_label.add_theme_color_override("font_color", Color(0.84, 0.82, 0.78))
	_score_label.add_theme_font_size_override("font_size", 13)
	tl.add_child(_score_label)

	# Top-Center Boss Bar & Announcer Callout
	var tc := VBoxContainer.new()
	tc.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tc.offset_left = -240
	tc.offset_right = 240
	tc.offset_top = 18
	tc.offset_bottom = 140
	tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tc)

	_boss_box = VBoxContainer.new()
	_boss_box.visible = false
	tc.add_child(_boss_box)

	_boss_title_label = Label.new()
	_boss_title_label.text = "ARCH-WARDEN // DEMON LORD"
	_boss_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_title_label.add_theme_color_override("font_color", Color(1.0, 0.52, 0.16))
	_boss_box.add_child(_boss_title_label)

	_boss_bar = _make_bar(Color(0.86, 0.15, 0.15), 14)
	_boss_box.add_child(_boss_bar)

	_callout_label = Label.new()
	_callout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_label.add_theme_font_size_override("font_size", 26)
	_callout_label.add_theme_color_override("font_color", Color(0.98, 0.74, 0.18))
	_callout_label.visible = false
	tc.add_child(_callout_label)

	# Bottom-Left Vitals
	var bl := VBoxContainer.new()
	bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl.offset_left = 18
	bl.offset_right = 290
	bl.offset_top = -124
	bl.offset_bottom = -18
	bl.add_theme_constant_override("separation", 6)
	add_child(bl)

	_buff_label = Label.new()
	_buff_label.text = ""
	_buff_label.add_theme_color_override("font_color", Color(0.98, 0.76, 0.16))
	_buff_label.add_theme_font_size_override("font_size", 13)
	bl.add_child(_buff_label)

	_hp_text = Label.new()
	_hp_text.text = "HP 100 / 100"
	_hp_text.add_theme_font_size_override("font_size", 14)
	bl.add_child(_hp_text)

	_hp_bar = _make_bar(Color(0.14, 0.77, 0.37), 14)
	bl.add_child(_hp_bar)

	_armor_bar = _make_bar(Color(0.14, 0.62, 0.92), 10)
	bl.add_child(_armor_bar)

	_dash_bar = _make_bar(Color(0.96, 0.62, 0.04), 8)
	bl.add_child(_dash_bar)

	# Bottom-Right 4-Weapon Arsenal Strip
	var br := HBoxContainer.new()
	br.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br.offset_left = -430
	br.offset_right = -18
	br.offset_top = -54
	br.offset_bottom = -18
	br.add_theme_constant_override("separation", 8)
	add_child(br)

	for i in range(WeaponRig.WEAPON_DEFS.size()):
		var lbl := Label.new()
		lbl.text = "[%d] %s" % [i + 1, str(WeaponRig.WEAPON_DEFS[i]["short"])]
		lbl.custom_minimum_size = Vector2(96, 32)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		br.add_child(lbl)
		_weapon_labels.append(lbl)
	update_weapon(0, "")

	# Top-Right Achievement Unlock Toast
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_toast_panel.offset_left = -330
	_toast_panel.offset_right = -18
	_toast_panel.offset_top = 16
	_toast_panel.offset_bottom = 86
	_toast_panel.visible = false
	var tst := StyleBoxFlat.new()
	tst.bg_color = Color(0.10, 0.11, 0.12, 0.94)
	tst.border_color = Color(0.96, 0.68, 0.10)
	tst.set_border_width_all(2)
	tst.set_corner_radius_all(6)
	tst.set_content_margin_all(10)
	_toast_panel.add_theme_stylebox_override("panel", tst)
	add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_toast_label.add_theme_color_override("font_color", Color(0.98, 0.84, 0.35))
	_toast_label.add_theme_font_size_override("font_size", 12)
	_toast_panel.add_child(_toast_label)


func _make_bar(fill_color: Color, height: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.14, 0.14, 0.16, 0.85)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_color
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
	bar.max_value = 100.0
	bar.value = 100.0
	return bar


func _process(delta: float) -> void:
	if _callout_timer > 0.0:
		_callout_timer -= delta
		_callout_label.visible = _callout_timer > 0.0
		_callout_label.modulate.a = clampf(_callout_timer * 1.4, 0.0, 1.0)
	if _hitmarker_timer > 0.0:
		_hitmarker_timer -= delta
		_hitmarker_label.visible = _hitmarker_timer > 0.0
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 1.6)
		_flash_rect.color = Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_alpha)
	if _toast_timer > 0.0:
		_toast_timer -= delta
		_toast_panel.visible = _toast_timer > 0.0
		_toast_panel.modulate.a = clampf(_toast_timer * 1.5, 0.0, 1.0)


func update_objective(text: String) -> void:
	_objective_label.text = text


func update_interact_prompt(prompt: String) -> void:
	_interact_label.text = prompt
	_interact_label.visible = not prompt.is_empty()


func update_vitals(hp: float, max_hp: float, armor: float, dash_ratio: float, quad_t: float, adren_t: float) -> void:
	_hp_text.text = "HP %d / %d   |   ARM %d" % [ceili(hp), ceili(max_hp), ceili(armor)]
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp
	_armor_bar.value = armor
	_dash_bar.value = dash_ratio * 100.0
	var buffs: PackedStringArray = []
	if quad_t > 0.0:
		buffs.append("QUAD DAMAGE %.1fs" % quad_t)
	if adren_t > 0.0:
		buffs.append("ADRENALINE %.1fs" % adren_t)
	_buff_label.text = "  |  ".join(buffs)


func update_weapon(weapon_index: int, _weapon_name: String) -> void:
	for i in range(_weapon_labels.size()):
		var active: bool = (i == weapon_index)
		var col: Color = WeaponRig.WEAPON_DEFS[i]["color"] if active else Color(0.55, 0.55, 0.58)
		_weapon_labels[i].add_theme_color_override("font_color", col)


func update_hostiles(remaining: int) -> void:
	_hostiles_label.text = "DEMONS IN DUNGEON: %d" % remaining


func update_boss(active: bool, cur_hp: float, max_hp: float, boss_label: String = "ARCH-WARDEN // DEMON LORD") -> void:
	_boss_box.visible = active
	if not boss_label.is_empty():
		_boss_title_label.text = boss_label
	_boss_bar.max_value = maxf(1.0, max_hp)
	_boss_bar.value = cur_hp


func flash_hitmarker(is_kill: bool) -> void:
	_hitmarker_timer = 0.14
	_hitmarker_label.visible = true
	_hitmarker_label.add_theme_color_override("font_color", Color(0.95, 0.22, 0.22) if is_kill else Color(0.98, 0.78, 0.15))


func flash_screen(col: Color, alpha: float = 0.35) -> void:
	_flash_color = col
	_flash_alpha = alpha


func show_callout(text: String) -> void:
	_callout_label.text = text
	_callout_label.visible = true
	_callout_timer = 2.2


func _on_score_changed(score: int, kills: int, combo: int) -> void:
	var combo_txt: String = "   COMBO x%d" % combo if combo >= 2 else ""
	_score_label.text = "SCORE: %d   KILLS: %d%s" % [score, kills, combo_txt]


func _on_sector_changed(sector: int, arena_name: String) -> void:
	_sector_label.text = "FLOOR %d // %s" % [sector, arena_name]


func _on_achievement_unlocked(_ach_id: String, title: String, desc: String) -> void:
	_toast_label.text = "★ ACHIEVEMENT UNLOCKED\n%s — %s" % [title, desc]
	_toast_panel.visible = true
	_toast_timer = 3.6
