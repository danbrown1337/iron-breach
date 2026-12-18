class_name RunSummaryUI
extends Control
## Post-Run Debrief showing Sector, Score, Kills, Scrap Cores earned, Synergies,
## newly unlocked Steam Achievements, and one-click Run It Back / Armory navigation.

signal retry_requested(daily: bool)
signal armory_requested()
signal menu_requested()

var _title_label: Label
var _stats_label: Label
var _scrap_label: Label
var _ach_label: Label
var _last_was_daily: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.035, 0.04, 0.92)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.095, 0.10, 0.98)
	style.border_color = Color(0.86, 0.20, 0.20)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	_title_label = Label.new()
	_title_label.text = "BREACH FAILED // RUN DEBRIEF"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 28)
	_title_label.add_theme_color_override("font_color", Color(0.95, 0.28, 0.28))
	vbox.add_child(_title_label)

	_stats_label = Label.new()
	_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_stats_label.add_theme_font_size_override("font_size", 15)
	vbox.add_child(_stats_label)

	_scrap_label = Label.new()
	_scrap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scrap_label.add_theme_font_size_override("font_size", 18)
	_scrap_label.add_theme_color_override("font_color", Color(0.96, 0.62, 0.04))
	vbox.add_child(_scrap_label)

	_ach_label = Label.new()
	_ach_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_ach_label.add_theme_color_override("font_color", Color(0.22, 0.84, 0.56))
	vbox.add_child(_ach_label)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vbox.add_child(btn_row)

	var retry_btn := _make_btn("RUN IT BACK", Color(0.85, 0.47, 0.04), Color(0.05, 0.05, 0.05))
	retry_btn.pressed.connect(func() -> void:
		visible = false
		retry_requested.emit(_last_was_daily)
	)
	btn_row.add_child(retry_btn)

	var armory_btn := _make_btn("OPEN ARMORY", Color(0.14, 0.42, 0.58), Color(0.96, 0.98, 1.0))
	armory_btn.pressed.connect(func() -> void:
		visible = false
		armory_requested.emit()
	)
	btn_row.add_child(armory_btn)

	var menu_btn := _make_btn("MAIN MENU", Color(0.22, 0.23, 0.26), Color(0.92, 0.92, 0.92))
	menu_btn.pressed.connect(func() -> void:
		visible = false
		menu_requested.emit()
	)
	btn_row.add_child(menu_btn)


func _make_btn(txt: String, bg: Color, fg: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 42)
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(5)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_color_override("font_color", fg)
	return b


func show_summary(summary: Dictionary) -> void:
	_last_was_daily = bool(summary.get("is_daily", false))
	var daily_txt: String = " [DAILY %s]" % str(summary.get("daily_key", "")) if _last_was_daily else ""
	_title_label.text = ("BREACH COMPLETE" if bool(summary.get("victory", false)) else "BREACH FAILED") + daily_txt

	var syns: Array = summary.get("synergies", [])
	var syn_str: String = ", ".join(syns) if not syns.is_empty() else "None"
	var hi_tag: String = "  (NEW RECORD!)" if bool(summary.get("is_new_high", false)) else ""
	_stats_label.text = (
		"SECTOR REACHED: %d\n" +
		"FINAL SCORE: %d%s\n" +
		"HOSTILES SLAIN: %d   |   BOSSES: %d\n" +
		"RELICS INSTALLED: %d   |   SYNERGIES: %s"
	) % [
		int(summary.get("sector", 1)),
		int(summary.get("score", 0)),
		hi_tag,
		int(summary.get("kills", 0)),
		int(summary.get("bosses_slain", 0)),
		int(summary.get("relic_count", 0)),
		syn_str,
	]

	_scrap_label.text = "+%d SCRAP CORES EARNED   (TOTAL: %d)" % [
		int(summary.get("earned_scrap", 0)),
		int(summary.get("total_scrap", 0)),
	]

	var new_achs: Array = summary.get("new_achievements", [])
	if new_achs.is_empty():
		_ach_label.visible = false
	else:
		var lines: PackedStringArray = ["UNLOCKED ACHIEVEMENTS:"]
		for a in new_achs:
			lines.append("★ %s — %s" % [str(a["title"]), str(a["desc"])])
		_ach_label.text = "\n".join(lines)
		_ach_label.visible = true

	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
