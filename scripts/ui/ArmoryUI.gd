class_name ArmoryUI
extends Control
## Meta-Progression Armory Hub — spend Scrap Cores earned from runs on permanent Exo-Suit upgrades
## and inspect Steam Achievements & career records.

signal closed()

var _scrap_label: Label
var _stats_label: Label
var _grid: GridContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	SaveManager.save_updated.connect(refresh)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.045, 0.05, 0.94)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(780, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.095, 0.095, 0.10, 0.98)
	style.border_color = Color(0.85, 0.47, 0.04)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)

	var title := Label.new()
	title.text = "VANGUARD ARMORY // PERMANENT UPGRADES"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.96, 0.62, 0.04))
	top.add_child(title)

	_scrap_label = Label.new()
	_scrap_label.text = "SCRAP CORES: 0"
	_scrap_label.add_theme_font_size_override("font_size", 18)
	_scrap_label.add_theme_color_override("font_color", Color(0.22, 0.78, 0.98))
	top.add_child(_scrap_label)

	_stats_label = Label.new()
	_stats_label.add_theme_color_override("font_color", Color(0.75, 0.74, 0.70))
	_stats_label.add_theme_font_size_override("font_size", 13)
	vbox.add_child(_stats_label)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 12)
	vbox.add_child(_grid)

	var close_btn := Button.new()
	close_btn.text = "RETURN TO DEPLOYMENT MENU"
	close_btn.custom_minimum_size = Vector2(0, 42)
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color(0.22, 0.23, 0.26)
	cst.set_corner_radius_all(5)
	close_btn.add_theme_stylebox_override("normal", cst)
	close_btn.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	vbox.add_child(close_btn)


func open() -> void:
	refresh()
	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func refresh() -> void:
	if _grid == null:
		return
	_scrap_label.text = "SCRAP CORES: %d" % SaveManager.get_scrap()
	_stats_label.text = "BEST SECTOR: %d  |  HIGH SCORE: %d  |  CAREER KILLS: %d  |  ACHIEVEMENTS: %d/%d" % [
		int(SaveManager.data.get("best_sector", 0)),
		int(SaveManager.data.get("high_score", 0)),
		int(SaveManager.data.get("total_kills", 0)),
		SaveManager.get_unlocked_achievement_count(),
		SaveManager.ACHIEVEMENTS.size(),
	]

	for c in _grid.get_children():
		c.queue_free()

	for up in SaveManager.UPGRADES:
		var uid: String = str(up["id"])
		var rank: int = SaveManager.get_upgrade_rank(uid)
		var max_r: int = int(up["max_rank"])
		var cost: int = SaveManager.get_upgrade_cost(uid)
		var maxed: bool = rank >= max_r
		var can_buy: bool = SaveManager.can_purchase_upgrade(uid)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(355, 92)
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD
		btn.disabled = maxed or not can_buy
		var cost_txt: String = "MAXED" if maxed else ("BUY — %d SCRAP" % cost)
		btn.text = "%s  [RANK %d/%d]\n%s\n%s" % [str(up["name"]), rank, max_r, str(up["desc"]), cost_txt]

		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.13, 0.16, 0.14) if maxed else (Color(0.14, 0.13, 0.12) if can_buy else Color(0.09, 0.09, 0.10))
		st.border_color = Color(0.20, 0.80, 0.45) if maxed else (Color(0.96, 0.62, 0.04) if can_buy else Color(0.28, 0.28, 0.30))
		st.set_border_width_all(2)
		st.set_corner_radius_all(6)
		st.set_content_margin_all(10)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("disabled", st)

		btn.pressed.connect(func() -> void:
			if SaveManager.purchase_upgrade(uid):
				AudioSynth.play("pickup")
				refresh()
		)
		_grid.add_child(btn)
