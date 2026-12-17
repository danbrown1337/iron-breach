class_name MainMenu
extends Control
## Steam-ready Title & Co-op Lobby UI (Solo, Host Steam/LAN Co-op, Join Lobby/IP, Retro Shader toggle).

signal solo_requested()
signal host_coop_requested()
signal join_coop_requested(target: String)
signal launch_lobby_requested()
signal retro_toggled(enabled: bool)

var _status_label: Label
var _transport_badge: Label
var _roster_label: Label
var _join_input: LineEdit
var _launch_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	SteamNet.steam_status_changed.connect(_on_steam_status)
	SteamNet.players_updated.connect(_on_players_updated)
	SteamNet.lobby_ready.connect(_on_lobby_ready)
	SteamNet.lobby_failed.connect(_on_lobby_failed)
	_on_steam_status(SteamNet.steam_available, SteamNet.persona_name)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.055, 0.05, 0.05, 0.90)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.095, 0.095, 0.96)
	style.border_color = Color(0.85, 0.47, 0.04)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	var sub := Label.new()
	sub.text = "SECTOR 01 // NEO-RETRO ROGUELITE ARENA FPS"
	sub.add_theme_color_override("font_color", Color(0.96, 0.62, 0.04))
	sub.add_theme_font_size_override("font_size", 12)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)

	var title := Label.new()
	title.text = "IRON BREACH"
	title.add_theme_font_size_override("font_size", 42)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	_transport_badge = Label.new()
	_transport_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_transport_badge.add_theme_color_override("font_color", Color(0.68, 0.72, 0.76))
	_transport_badge.add_theme_font_size_override("font_size", 13)
	vbox.add_child(_transport_badge)

	var solo_btn := _make_button("DEPLOY SOLO RUN", Color(0.85, 0.47, 0.04), Color(0.06, 0.05, 0.05))
	solo_btn.pressed.connect(func() -> void: solo_requested.emit())
	vbox.add_child(solo_btn)

	var host_btn := _make_button("HOST 2-4P CO-OP LOBBY (STEAM P2P / LAN)", Color(0.18, 0.21, 0.25), Color(0.95, 0.95, 0.95))
	host_btn.pressed.connect(func() -> void: host_coop_requested.emit())
	vbox.add_child(host_btn)

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	vbox.add_child(join_row)

	_join_input = LineEdit.new()
	_join_input.placeholder_text = "Steam Lobby ID or Host IP (127.0.0.1)"
	_join_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_row.add_child(_join_input)

	var join_btn := _make_button("JOIN CO-OP", Color(0.14, 0.34, 0.48), Color(0.95, 0.98, 1.0))
	join_btn.custom_minimum_size = Vector2(130, 38)
	join_btn.pressed.connect(func() -> void: join_coop_requested.emit(_join_input.text))
	join_row.add_child(join_btn)

	_launch_btn = _make_button("LAUNCH SQUAD DEPLOYMENT", Color(0.13, 0.65, 0.32), Color(0.04, 0.08, 0.05))
	_launch_btn.visible = false
	_launch_btn.pressed.connect(func() -> void: launch_lobby_requested.emit())
	vbox.add_child(_launch_btn)

	_roster_label = Label.new()
	_roster_label.text = ""
	_roster_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_roster_label.add_theme_color_override("font_color", Color(0.35, 0.78, 0.98))
	vbox.add_child(_roster_label)

	var retro_check := CheckButton.new()
	retro_check.text = "Neo-Retro Dither & Pixel Pass (Prodeus / Ultrakill Style)"
	retro_check.button_pressed = RunState.retro_shader_enabled
	retro_check.toggled.connect(func(on: bool) -> void:
		RunState.retro_shader_enabled = on
		retro_toggled.emit(on)
	)
	vbox.add_child(retro_check)

	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.68))
	_status_label.add_theme_font_size_override("font_size", 12)
	_status_label.text = "WASD Move • Mouse/Right-Stick Aim • Shift Dash • Space Jump • 1-3 Weapons"
	vbox.add_child(_status_label)


func _make_button(label_text: String, bg_col: Color, fg_col: Color) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0, 42)
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.set_corner_radius_all(5)
	btn.add_theme_stylebox_override("normal", st)
	var hover := st.duplicate() as StyleBoxFlat
	hover.bg_color = bg_col.lightened(0.12)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_color_override("font_color", fg_col)
	btn.add_theme_color_override("font_hover_color", fg_col)
	return btn


func _on_steam_status(active: bool, persona: String) -> void:
	if active:
		_transport_badge.text = "STEAMWORKS ONLINE (%s) • Steam P2P Lobbies Ready" % persona
		_transport_badge.add_theme_color_override("font_color", Color(0.25, 0.85, 0.50))
	else:
		_transport_badge.text = "LOCAL MODE (%s) • ENet LAN Co-op Active (Install GodotSteam for Steam P2P)" % persona


func _on_lobby_ready(info: Dictionary) -> void:
	var mode: String = str(info.get("mode", "SOLO"))
	if mode == "SOLO":
		return
	if mode == "STEAM_P2P":
		_status_label.text = "Steam Lobby Open! Lobby ID: %s — Invite friends via Steam Overlay." % str(info.get("lobby_id", ""))
	else:
		_status_label.text = "Co-op Lobby Live (%s). Launch when squad is ready." % str(info.get("address", "connected"))
	_launch_btn.visible = SteamNet.is_host()


func _on_lobby_failed(reason: String) -> void:
	_status_label.text = "ERROR: %s" % reason
	_launch_btn.visible = false


func _on_players_updated(roster: Dictionary) -> void:
	if roster.is_empty():
		_roster_label.text = ""
		return
	var names: PackedStringArray = []
	for pid in roster.keys():
		var pinfo: Dictionary = roster[pid]
		names.append("%s%s" % [str(pinfo.get("name", "PLAYER")), " [HOST]" if int(pid) == 1 else ""])
	_roster_label.text = "SQUAD (%d/%d): %s" % [names.size(), SteamNet.MAX_PLAYERS, ", ".join(names)]
