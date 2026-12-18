class_name SettingsUI
extends Control
## Settings & Steam Deck Configuration Menu:
## FOV (75-120), Mouse Sensitivity, SFX & Combat Music Volumes, Retro Dither, Screen Shake, and Gyro Aim.

signal closed()
signal settings_changed()

var _fov_label: Label
var _fov_slider: HSlider
var _sens_label: Label
var _sens_slider: HSlider
var _sfx_label: Label
var _sfx_slider: HSlider
var _music_label: Label
var _music_slider: HSlider
var _retro_check: CheckButton
var _shake_check: CheckButton
var _gyro_check: CheckButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	_sync_from_save()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.04, 0.045, 0.92)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.095, 0.095, 0.105, 0.98)
	style.border_color = Color(0.85, 0.47, 0.04)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "SYSTEM SETTINGS & STEAM DECK CONFIG"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.96, 0.62, 0.04))
	vbox.add_child(title)

	# FOV Slider
	var fov_pair: Array = _make_slider_row(vbox, "Field of View (FOV)", 75.0, 120.0, 1.0)
	_fov_label = fov_pair[0]
	_fov_slider = fov_pair[1]
	_fov_slider.value_changed.connect(func(v: float) -> void:
		_fov_label.text = "Field of View (FOV): %d°" % int(v)
		RunState.apply_setting("fov", v)
		settings_changed.emit()
	)

	# Mouse Sensitivity Slider
	var sens_pair: Array = _make_slider_row(vbox, "Aim Sensitivity", 0.5, 5.0, 0.1)
	_sens_label = sens_pair[0]
	_sens_slider = sens_pair[1]
	_sens_slider.value_changed.connect(func(v: float) -> void:
		_sens_label.text = "Aim Sensitivity: %.1f" % v
		RunState.apply_setting("sensitivity", v * 0.001)
		settings_changed.emit()
	)

	# SFX Volume
	var sfx_pair: Array = _make_slider_row(vbox, "Combat SFX Volume", 0.0, 100.0, 1.0)
	_sfx_label = sfx_pair[0]
	_sfx_slider = sfx_pair[1]
	_sfx_slider.value_changed.connect(func(v: float) -> void:
		_sfx_label.text = "Combat SFX Volume: %d%%" % int(v)
		RunState.apply_setting("sfx_volume", v / 100.0)
		settings_changed.emit()
	)

	# Music Volume
	var mus_pair: Array = _make_slider_row(vbox, "Industrial Combat Music", 0.0, 100.0, 1.0)
	_music_label = mus_pair[0]
	_music_slider = mus_pair[1]
	_music_slider.value_changed.connect(func(v: float) -> void:
		_music_label.text = "Industrial Combat Music: %d%%" % int(v)
		RunState.apply_setting("music_volume", v / 100.0)
		settings_changed.emit()
	)

	# Toggles
	_retro_check = CheckButton.new()
	_retro_check.text = "Neo-Retro Dither & Quantization Pass"
	_retro_check.toggled.connect(func(on: bool) -> void:
		RunState.apply_setting("retro_shader", on)
		settings_changed.emit()
	)
	vbox.add_child(_retro_check)

	_shake_check = CheckButton.new()
	_shake_check.text = "Camera Screen Shake & Recoil Impulse"
	_shake_check.toggled.connect(func(on: bool) -> void:
		RunState.apply_setting("screen_shake", on)
		settings_changed.emit()
	)
	vbox.add_child(_shake_check)

	_gyro_check = CheckButton.new()
	_gyro_check.text = "Steam Deck / Controller Gyro Fine-Aim"
	_gyro_check.toggled.connect(func(on: bool) -> void:
		RunState.apply_setting("gyro_aim", on)
		settings_changed.emit()
	)
	vbox.add_child(_gyro_check)

	var done_btn := Button.new()
	done_btn.text = "SAVE & CLOSE"
	done_btn.custom_minimum_size = Vector2(0, 42)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.85, 0.47, 0.04)
	st.set_corner_radius_all(5)
	done_btn.add_theme_stylebox_override("normal", st)
	done_btn.add_theme_color_override("font_color", Color(0.05, 0.05, 0.05))
	done_btn.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	vbox.add_child(done_btn)


func _make_slider_row(parent: VBoxContainer, label_text: String, min_v: float, max_v: float, step_v: float) -> Array:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	parent.add_child(box)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 13)
	box.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	box.add_child(sl)
	return [lbl, sl]


func _sync_from_save() -> void:
	var s: Dictionary = SaveManager.get_settings()
	var fov: float = float(s.get("fov", 95.0))
	var sens: float = float(s.get("sensitivity", 0.0024)) * 1000.0
	var sfx: float = float(s.get("sfx_volume", 0.85)) * 100.0
	var mus: float = float(s.get("music_volume", 0.55)) * 100.0

	_fov_slider.set_value_no_signal(fov)
	_fov_label.text = "Field of View (FOV): %d°" % int(fov)
	_sens_slider.set_value_no_signal(sens)
	_sens_label.text = "Aim Sensitivity: %.1f" % sens
	_sfx_slider.set_value_no_signal(sfx)
	_sfx_label.text = "Combat SFX Volume: %d%%" % int(sfx)
	_music_slider.set_value_no_signal(mus)
	_music_label.text = "Industrial Combat Music: %d%%" % int(mus)

	_retro_check.set_pressed_no_signal(bool(s.get("retro_shader", true)))
	_shake_check.set_pressed_no_signal(bool(s.get("screen_shake", true)))
	_gyro_check.set_pressed_no_signal(bool(s.get("gyro_aim", false)))


func open() -> void:
	_sync_from_save()
	visible = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
