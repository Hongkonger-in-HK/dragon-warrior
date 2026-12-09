extends CanvasLayer
## Shared pause overlay for Maze, Deathmatch, and Doom.
## Built in code (no new art). process_mode ALWAYS so it stays clickable while the tree is paused.

signal resumed
signal restart_requested
signal main_menu_requested

var capture_mouse_on_resume: bool = false
var help_text: String = ""
var block_open: Callable = Callable()

var _open: bool = false
var _help_open: bool = false
var _enabled: bool = true

var pause_button: Button
var dim: ColorRect
var panel: PanelContainer
var help_panel: PanelContainer
var help_label: Label
var resume_button: Button
var restart_button: Button
var help_button: Button
var menu_button: Button
var help_back_button: Button


func _ready() -> void:
	name = "PauseLayer"
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_apply_help_text()
	_show_overlay(false)
	pause_button.visible = _enabled


func is_open() -> bool:
	return _open


func is_help_open() -> bool:
	return _help_open


func set_help_text(text: String) -> void:
	help_text = text
	_apply_help_text()


func set_enabled(enabled: bool) -> void:
	_enabled = enabled
	if not enabled and _open:
		close_pause(false)
	if pause_button:
		pause_button.visible = enabled and not _open


func open_pause() -> void:
	if not _enabled or _open:
		return
	if block_open.is_valid() and bool(block_open.call()):
		return
	_open = true
	_help_open = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if get_tree():
		get_tree().paused = true
	_show_overlay(true)
	if help_panel:
		help_panel.visible = false
	if pause_button:
		pause_button.visible = false
	print("PAUSE_OPEN")


func close_pause(as_resume: bool = true) -> void:
	if not _open:
		return
	_teardown_pause(as_resume)
	if as_resume:
		print("PAUSE_RESUME")
		resumed.emit()
	else:
		print("PAUSE_CLOSE")


func _teardown_pause(resume_mouse: bool) -> void:
	_open = false
	_help_open = false
	if get_tree():
		get_tree().paused = false
	_show_overlay(false)
	if help_panel:
		help_panel.visible = false
	if pause_button:
		pause_button.visible = _enabled
	if resume_mouse and capture_mouse_on_resume:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		if not resume_mouse:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if not _enabled:
		return
	if not (event.is_action_pressed("ui_cancel") or event.is_action_pressed("toggle_mouse_capture")):
		return
	get_viewport().set_input_as_handled()
	if _help_open:
		_hide_help()
	elif _open:
		close_pause(true)
	else:
		open_pause()


func _build_ui() -> void:
	pause_button = Button.new()
	pause_button.name = "PauseButton"
	pause_button.text = "Pause"
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.anchor_left = 0.0
	pause_button.anchor_top = 0.0
	pause_button.anchor_right = 0.0
	pause_button.anchor_bottom = 0.0
	pause_button.offset_left = 12.0
	pause_button.offset_top = 10.0
	pause_button.offset_right = 108.0
	pause_button.offset_bottom = 46.0
	pause_button.add_theme_font_size_override("font_size", 16)
	pause_button.pressed.connect(open_pause)
	add_child(pause_button)

	dim = ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.visible = false
	add_child(dim)

	panel = PanelContainer.new()
	panel.name = "PausePanel"
	panel.visible = false
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -170.0
	panel.offset_top = -196.0
	panel.offset_right = 170.0
	panel.offset_bottom = 196.0
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.name = "Buttons"
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var title := Label.new()
	title.name = "TitleLabel"
	title.text = "Paused"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1, 0.92, 0.35))
	vbox.add_child(title)

	resume_button = _make_row_button("ResumeButton", "Resume")
	resume_button.pressed.connect(func() -> void: close_pause(true))
	vbox.add_child(resume_button)

	restart_button = _make_row_button("RestartButton", "Restart Level")
	restart_button.pressed.connect(_on_restart)
	vbox.add_child(restart_button)

	var mute_btn := _make_row_button("MuteButton", "Sound: ON")
	mute_btn.pressed.connect(func() -> void:
		var muted := not AudioServer.is_bus_mute(0)
		AudioServer.set_bus_mute(0, muted)
		mute_btn.text = "Sound: OFF" if muted else "Sound: ON"
	)
	mute_btn.text = "Sound: OFF" if AudioServer.is_bus_mute(0) else "Sound: ON"
	vbox.add_child(mute_btn)

	help_button = _make_row_button("HelpButton", "Controls Help")
	help_button.pressed.connect(_show_help)
	vbox.add_child(help_button)

	menu_button = _make_row_button("MenuButton", "Main Menu")
	menu_button.pressed.connect(_on_main_menu)
	vbox.add_child(menu_button)

	help_panel = PanelContainer.new()
	help_panel.name = "HelpPanel"
	help_panel.visible = false
	help_panel.anchor_left = 0.5
	help_panel.anchor_top = 0.5
	help_panel.anchor_right = 0.5
	help_panel.anchor_bottom = 0.5
	help_panel.offset_left = -250.0
	help_panel.offset_top = -180.0
	help_panel.offset_right = 250.0
	help_panel.offset_bottom = 180.0
	help_panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(help_panel)

	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 12)
	help_panel.add_child(hv)

	var ht := Label.new()
	ht.name = "HelpTitle"
	ht.text = "Controls Help"
	ht.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ht.add_theme_font_size_override("font_size", 24)
	ht.add_theme_color_override("font_color", Color(1, 0.92, 0.35))
	hv.add_child(ht)

	help_label = Label.new()
	help_label.name = "HelpLabel"
	help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	help_label.add_theme_font_size_override("font_size", 18)
	help_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.88))
	hv.add_child(help_label)

	help_back_button = _make_row_button("HelpCloseButton", "Back")
	help_back_button.pressed.connect(_hide_help)
	hv.add_child(help_back_button)


func _make_row_button(node_name: String, text: String) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_size_override("font_size", 20)
	return b


func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.12, 0.96)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(18)
	sb.border_color = Color(0.85, 0.75, 0.35, 0.85)
	sb.set_border_width_all(2)
	return sb


func _show_overlay(vis: bool) -> void:
	if dim:
		dim.visible = vis
	if panel:
		panel.visible = vis


func _apply_help_text() -> void:
	if help_label:
		help_label.text = help_text


func _show_help() -> void:
	if not _open:
		return
	_help_open = true
	if panel:
		panel.visible = false
	if help_panel:
		help_panel.visible = true
	_apply_help_text()


func _hide_help() -> void:
	_help_open = false
	if help_panel:
		help_panel.visible = false
	if panel:
		panel.visible = _open


func _on_restart() -> void:
	_teardown_pause(false)
	print("PAUSE_RESTART")
	restart_requested.emit()


func _on_main_menu() -> void:
	_teardown_pause(false)
	print("PAUSE_MAIN_MENU")
	main_menu_requested.emit()


func nudge_top_hud(ctrl: Control, min_left: float = 116.0) -> void:
	if ctrl == null:
		return
	if ctrl.anchor_left == 0.0 and ctrl.anchor_right <= 1.0 and ctrl.anchor_top == 0.0:
		ctrl.offset_left = maxf(ctrl.offset_left, min_left)
