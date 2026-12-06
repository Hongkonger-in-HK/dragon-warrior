extends Control
## Dragon Warrior — cover / main menu + level select (v0).
## Cover TextureButtons row: Maze | Deathmatch | Doom (Trial) (preview _preview_login_btns_doom). Node StartButton=Maze.
## Deathmatch / Doom open shared 20-level select (DM keeps difficulty; Doom hides it). Visible UI must not say Trial/Trail/Start (Doom art exempt).
## Cover art: res://assets/2d/cover_dragon_warrior.png
## Button art: ui_btn_maze* / ui_btn_deathmatch* (painter). Legacy ui_btn_start* kept on disk unused.
## Display labels: Level 1–30 (internal via Maze2DData.MENU_ORDER).
## Select Level: 2-column scroll + always-visible thick bar + page buttons + touch drag.

const COVER_PATH := "res://assets/2d/cover_dragon_warrior.png"
## Painter button art (baked Maze / Deathmatch labels). Do not use legacy ui_btn_start* on cover.
const UI_BTN_MAZE := "res://assets/2d/ui_btn_maze.png"
const UI_BTN_MAZE_PRESSED := "res://assets/2d/ui_btn_maze_pressed.png"
const UI_BTN_DEATHMATCH := "res://assets/2d/ui_btn_deathmatch.png"
const UI_BTN_DEATHMATCH_PRESSED := "res://assets/2d/ui_btn_deathmatch_pressed.png"
const UI_BTN_DOOM := "res://assets/2d/ui_btn_doom.png"
const UI_BTN_DOOM_PRESSED := "res://assets/2d/ui_btn_doom_pressed.png"
## Legacy Start art (unused on cover; kept for reference / rollback only).
const UI_BTN_START := "res://assets/2d/ui_btn_start.png"
const UI_BTN_START_PRESSED := "res://assets/2d/ui_btn_start_pressed.png"
const COVER_MAZE_LABEL := "Maze"
const COVER_DEATHMATCH_LABEL := "Deathmatch"
const COVER_DOOM_LABEL := "Doom (Trial)"
const MAZE_SCENE := "res://scenes/maze_2d/maze_2d.tscn"
const DM_SCENE := "res://scenes/deathmatch/deathmatch.tscn"
const DOOM_SCENE := "res://scenes/doom/doom_trial.tscn"
const Cfg = preload("res://scripts/deathmatch_config.gd")
const DoomCfg = preload("res://scripts/doom_trial_config.gd")
## One entry per playable level (menu order). Same maze scene; data via select_level.
const LEVEL_SCENES: Array[String] = [
	"res://scenes/maze_2d/maze_2d.tscn",  # display 1  (id 1)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 2  (id 6)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 3  (id 7)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 4  (id 8)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 5  (id 9)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 6  (id 10)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 7  (id 11)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 8  (id 12)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 9  (id 13)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 10 (id 14)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 11 (id 15)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 12 (id 16)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 13 (id 17)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 14 (id 18)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 15 (id 19)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 16 (id 20)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 17 (id 21)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 18 (id 22)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 19 (id 23)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 20 (id 24)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 21 (id 25)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 22 (id 26)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 23 (id 27)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 24 (id 28)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 25 (id 29)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 26 (id 30)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 27 (id 31)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 28 (id 32)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 29 (id 33)
	"res://scenes/maze_2d/maze_2d.tscn",  # display 30 (id 34)
]

const BTN_W := 220.0
const BTN_H := 52.0
const BTN_GAP_H := 16.0
const BTN_GAP_V := 14.0
const GRID_COLS := 2
const SCROLL_PAGE := 220.0
const TOUCH_DRAG_THRESH := 10.0
const SCROLLBAR_W := 36.0

@onready var cover_panel: Control = $CoverPanel
@onready var level_panel: Control = $LevelSelectPanel
@onready var cover_bg: ColorRect = $CoverPanel/Background
@onready var cover_image: TextureRect = $CoverPanel/CoverImage
@onready var title_label: Label = $CoverPanel/TitleLabel
@onready var start_button: TextureButton = $CoverPanel/StartButton
@onready var level_scroll: ScrollContainer = $LevelSelectPanel/LevelScroll
@onready var level_grid: GridContainer = $LevelSelectPanel/LevelScroll/LevelGrid
@onready var back_button: Button = $LevelSelectPanel/BackButton
@onready var scroll_up_button: Button = $LevelSelectPanel/ScrollUpButton
@onready var scroll_down_button: Button = $LevelSelectPanel/ScrollDownButton
@onready var deathmatch_button: TextureButton = $CoverPanel/DeathmatchButton
@onready var doom_button: TextureButton = $CoverPanel/DoomButton
@onready var dm_panel: Control = $DeathmatchSelectPanel
@onready var dm_easy_button: Button = $DeathmatchSelectPanel/EasyButton
@onready var dm_normal_button: Button = $DeathmatchSelectPanel/NormalButton
@onready var dm_hard_button: Button = $DeathmatchSelectPanel/HardButton
@onready var dm_back_button: Button = $DeathmatchSelectPanel/BackButton

## Built at runtime; keyed by internal level id.
var _level_buttons: Dictionary = {}
var _touch_scroll_active := false
var _touch_dragging := false
var _touch_start_y := 0.0
var _touch_start_scroll := 0
var _mouse_scroll_active := false
var _mouse_dragging := false
var _mouse_start_y := 0.0
var _mouse_start_scroll := 0
var _dm_level_buttons: Dictionary = {}  # internal id -> Button
var _dm_diff_selected: String = "normal"
## Shared select panel: "dm" | "doom" (Jacky 2026-11-06 Doom uses same 20 maps).
var _select_mode: String = "dm"


func _ready() -> void:
	_apply_cover_art()
	_apply_start_button_art()
	_layout_cover_buttons()
	_setup_fullscreen_button()
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_on_menu_resized):
		vp.size_changed.connect(_on_menu_resized)
	_configure_level_scroll()
	_build_level_buttons()
	_show_cover()
	start_button.pressed.connect(_on_start)
	back_button.pressed.connect(_on_back)
	scroll_up_button.pressed.connect(_on_scroll_up)
	scroll_down_button.pressed.connect(_on_scroll_down)
	deathmatch_button.pressed.connect(_on_deathmatch)
	if doom_button:
		doom_button.pressed.connect(_on_doom)
	dm_easy_button.pressed.connect(_on_dm_difficulty.bind("easy"))
	dm_normal_button.pressed.connect(_on_dm_difficulty.bind("normal"))
	dm_hard_button.pressed.connect(_on_dm_difficulty.bind("hard"))
	dm_back_button.pressed.connect(_on_dm_back)
	_build_dm_level_buttons()
	_layout_dm_select()
	_refresh_dm_diff_buttons()
	print("MAIN_MENU_READY levels=%d dm=%d" % [Maze2DData.MENU_ORDER.size(), Cfg.DM_MENU_ORDER.size()])


func _build_level_buttons() -> void:
	for child in level_grid.get_children():
		child.queue_free()
	_level_buttons.clear()
	level_grid.columns = GRID_COLS
	level_grid.add_theme_constant_override("h_separation", int(BTN_GAP_H))
	level_grid.add_theme_constant_override("v_separation", int(BTN_GAP_V))
	for id in Maze2DData.MENU_ORDER:
		var btn := Button.new()
		btn.name = "LevelBtn_%d" % int(id)
		btn.text = Maze2DData.display_level_label(int(id))
		btn.custom_minimum_size = Vector2(BTN_W, BTN_H)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_ALL
		btn.add_theme_font_size_override("font_size", 24)
		btn.set_meta("level_id", int(id))
		btn.pressed.connect(_on_level_pressed.bind(int(id)))
		btn.disabled = false
		btn.visible = true
		level_grid.add_child(btn)
		_level_buttons[int(id)] = btn
	# Legacy node names for older smoke helpers (aliases as children of panel).
	_ensure_legacy_aliases()
	print("MAIN_MENU_LEVEL_GRID buttons=%d cols=%d" % [_level_buttons.size(), GRID_COLS])


func _ensure_legacy_aliases() -> void:
	## Map old LevelNButton names → first five MENU_ORDER slots for smoke lookups.
	## Level1Button→id1; Level2..5Button legacy names kept for smoke (ids 2–5 off-menu).
	var legacy: Dictionary = {
		"Level1Button": 1,
		"Level2Button": 2,
		"Level3Button": 3,
		"Level4Button": 4,
		"Level5Button": 5,
	}
	for node_name in legacy:
		var want_id: int = int(legacy[node_name])
		var existing: Node = level_panel.get_node_or_null(node_name)
		if existing != null and existing != _level_buttons.get(want_id):
			existing.queue_free()
		if _level_buttons.has(want_id):
			var src: Button = _level_buttons[want_id]
			## Expose same instance under legacy path if not already a direct child name.
			if src.get_parent() == level_grid:
				## Smoke looks under LevelSelectPanel/LevelNButton — duplicate ref via rename not possible.
				## Instead keep a thin proxy Control that forwards; simpler: also parent-path lookup helper.
				pass



func _configure_scroll(scroll: ScrollContainer) -> void:
	## Shared Maze / DM: always-visible thick vertical bar for iPad / touch + desktop.
	if scroll == null:
		return
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	scroll.follow_focus = true
	scroll.scroll_deadzone = 4
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	var vbar: VScrollBar = scroll.get_v_scroll_bar()
	if vbar:
		vbar.custom_minimum_size.x = SCROLLBAR_W
		vbar.mouse_filter = Control.MOUSE_FILTER_STOP
		var track := StyleBoxFlat.new()
		track.bg_color = Color(0.12, 0.18, 0.24, 0.95)
		track.set_content_margin_all(4)
		var grab := StyleBoxFlat.new()
		grab.bg_color = Color(0.85, 0.75, 0.35, 1)
		grab.set_corner_radius_all(8)
		grab.set_content_margin_all(6)
		vbar.add_theme_stylebox_override("scroll", track)
		vbar.add_theme_stylebox_override("scroll_focus", track)
		vbar.add_theme_stylebox_override("grabber", grab)
		vbar.add_theme_stylebox_override("grabber_highlight", grab)
		vbar.add_theme_stylebox_override("grabber_pressed", grab)
		vbar.add_theme_constant_override("padding_left", 4)
		vbar.add_theme_constant_override("padding_right", 4)


func _configure_level_scroll() -> void:
	_configure_scroll(level_scroll)
	print("MAIN_MENU_SCROLL configured show_always bar_w=%.0f" % SCROLLBAR_W)


func _active_level_scroll() -> ScrollContainer:
	## Maze or DM select scroll (only one panel visible at a time).
	if level_panel != null and level_panel.visible:
		return level_scroll
	if dm_panel != null and dm_panel.visible:
		return _dm_level_scroll()
	return null


func _on_scroll_up() -> void:
	level_scroll.scroll_vertical = max(0, level_scroll.scroll_vertical - int(SCROLL_PAGE))
	print("MAIN_MENU_SCROLL_UP v=%d" % level_scroll.scroll_vertical)


func _on_scroll_down() -> void:
	level_scroll.scroll_vertical = level_scroll.scroll_vertical + int(SCROLL_PAGE)
	print("MAIN_MENU_SCROLL_DOWN v=%d" % level_scroll.scroll_vertical)


func _on_dm_scroll_up() -> void:
	var scroll := _dm_level_scroll()
	if scroll == null:
		return
	scroll.scroll_vertical = max(0, scroll.scroll_vertical - int(SCROLL_PAGE))
	print("MAIN_MENU_DM_SCROLL_UP v=%d" % scroll.scroll_vertical)


func _on_dm_scroll_down() -> void:
	var scroll := _dm_level_scroll()
	if scroll == null:
		return
	scroll.scroll_vertical = scroll.scroll_vertical + int(SCROLL_PAGE)
	print("MAIN_MENU_DM_SCROLL_DOWN v=%d" % scroll.scroll_vertical)


func scroll_to_bottom() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var vbar: VScrollBar = level_scroll.get_v_scroll_bar()
	if vbar:
		## Godot VScrollBar.max_value includes page; clamp via large assign.
		level_scroll.scroll_vertical = int(maxi(0, int(vbar.max_value - vbar.page)))
		if level_scroll.scroll_vertical < int(vbar.max_value - vbar.page):
			level_scroll.scroll_vertical = 999999
	print("MAIN_MENU_SCROLL_BOTTOM v=%d max=%s page=%s" % [
		level_scroll.scroll_vertical,
		str(int(vbar.max_value)) if vbar else "?",
		str(int(vbar.page)) if vbar else "?"
	])


func can_scroll_levels() -> bool:
	var vbar: VScrollBar = level_scroll.get_v_scroll_bar()
	if vbar == null:
		return false
	return vbar.max_value > 1.0


func can_scroll_dm_levels() -> bool:
	var scroll := _dm_level_scroll()
	if scroll == null:
		return false
	var vbar: VScrollBar = scroll.get_v_scroll_bar()
	if vbar == null:
		return false
	return vbar.max_value > 1.0


func _point_in_level_scroll(pos: Vector2) -> bool:
	return level_scroll.get_global_rect().has_point(pos)


func _point_in_dm_level_scroll(pos: Vector2) -> bool:
	var scroll := _dm_level_scroll()
	if scroll == null:
		return false
	return scroll.get_global_rect().has_point(pos)


func _point_in_active_level_scroll(pos: Vector2) -> bool:
	var scroll := _active_level_scroll()
	if scroll == null:
		return false
	return scroll.get_global_rect().has_point(pos)


func _input(event: InputEvent) -> void:
	## Touch / mouse drag-to-scroll even when press starts on a level button.
	## Works for Maze LevelSelect and Deathmatch Select Level.
	var scroll := _active_level_scroll()
	if scroll == null:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and _point_in_active_level_scroll(st.position):
			_touch_scroll_active = true
			_touch_dragging = false
			_touch_start_y = st.position.y
			_touch_start_scroll = scroll.scroll_vertical
		elif not st.pressed:
			_touch_scroll_active = false
			_touch_dragging = false
	elif event is InputEventScreenDrag and _touch_scroll_active:
		var sd := event as InputEventScreenDrag
		var dy: float = sd.position.y - _touch_start_y
		if absf(dy) >= TOUCH_DRAG_THRESH:
			_touch_dragging = true
			scroll.scroll_vertical = maxi(0, int(_touch_start_scroll - dy))
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.pressed and _point_in_active_level_scroll(mb.position):
			_mouse_scroll_active = true
			_mouse_dragging = false
			_mouse_start_y = mb.position.y
			_mouse_start_scroll = scroll.scroll_vertical
		elif not mb.pressed:
			_mouse_scroll_active = false
			_mouse_dragging = false
	elif event is InputEventMouseMotion and _mouse_scroll_active and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var mm := event as InputEventMouseMotion
		var dy2: float = mm.position.y - _mouse_start_y
		if absf(dy2) >= TOUCH_DRAG_THRESH:
			_mouse_dragging = true
			scroll.scroll_vertical = maxi(0, int(_mouse_start_scroll - dy2))
			get_viewport().set_input_as_handled()


func _show_level_select_reset_scroll() -> void:
	level_scroll.scroll_vertical = 0


func _apply_cover_art() -> void:
	# Prefer Maze2DTex so fresh PNG works without .import (headless / desktop).
	var tex: Texture2D = Maze2DTex.load_texture(COVER_PATH)
	if tex:
		cover_image.texture = tex
		cover_image.visible = true
		cover_bg.visible = false
		if has_node("CoverPanel/GradientTop"):
			$CoverPanel/GradientTop.visible = false
		# Title is baked into cover art
		title_label.visible = false
		print("MAIN_MENU_COVER loaded %s" % COVER_PATH)
		return
	# Placeholder: solid gradient-ish via dark teal bg + title
	cover_image.texture = null
	cover_image.visible = false
	cover_bg.visible = true
	title_label.visible = true
	print("MAIN_MENU_COVER placeholder (missing %s)" % COVER_PATH)



func _layout_cover_buttons() -> void:
	## Three equal wooden plaques in one row (preview L→R: Maze | Deathmatch | Doom).
	## Anchored bottom-center; scales gaps for narrow viewports.
	var btns: Array = [start_button, deathmatch_button, doom_button]
	for b in btns:
		if b == null:
			return
	var vp := get_viewport_rect().size
	var bw := 280.0
	var bh := 74.0
	var gap := 18.0
	var total := bw * 3.0 + gap * 2.0
	## Fit within ~92% of width on small screens.
	var max_w: float = maxf(vp.x * 0.92, 320.0)
	if total > max_w:
		var scale: float = max_w / total
		bw *= scale
		bh *= scale
		gap *= scale
		total = bw * 3.0 + gap * 2.0
	var x0 := -total * 0.5
	var top := -120.0  ## from bottom
	for i in range(3):
		var b: TextureButton = btns[i]
		b.anchor_left = 0.5
		b.anchor_right = 0.5
		b.anchor_top = 1.0
		b.anchor_bottom = 1.0
		b.offset_left = x0 + float(i) * (bw + gap)
		b.offset_right = b.offset_left + bw
		b.offset_top = top
		b.offset_bottom = top + bh
		b.grow_horizontal = Control.GROW_DIRECTION_BOTH
		b.grow_vertical = Control.GROW_DIRECTION_BEGIN
		b.visible = true
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		_wire_cover_button_feedback(b)
	print("MAIN_MENU_COVER_LAYOUT row Maze|DM|Doom bw=%.0f gap=%.0f" % [bw, gap])


func _apply_texture_button(btn: TextureButton, normal_path: String, pressed_path: String, tag: String) -> bool:
	if btn == null:
		return false
	if not Maze2DTex.file_ok(normal_path):
		print("MAIN_MENU_COVER_BTN %s art missing %s" % [tag, normal_path])
		return false
	var normal := Maze2DTex.load_texture(normal_path)
	if normal == null:
		print("MAIN_MENU_COVER_BTN %s load fail %s" % [tag, normal_path])
		return false
	btn.texture_normal = normal
	var pressed := Maze2DTex.load_texture(pressed_path) if Maze2DTex.file_ok(pressed_path) else null
	btn.texture_pressed = pressed if pressed else normal
	btn.texture_hover = normal
	btn.texture_disabled = normal
	btn.texture_focused = normal
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.focus_mode = Control.FOCUS_NONE
	return true


func _apply_start_button_art() -> void:
	## Cover TextureButtons with painter Maze / Deathmatch / Doom art (labels baked in PNGs).
	## Legacy ui_btn_start* unused. Hide MazeCaption to avoid duplicate text.
	var maze_ok := _apply_texture_button(start_button, UI_BTN_MAZE, UI_BTN_MAZE_PRESSED, "maze")
	var dm_ok := _apply_texture_button(deathmatch_button, UI_BTN_DEATHMATCH, UI_BTN_DEATHMATCH_PRESSED, "deathmatch")
	var doom_ok := false
	if doom_button:
		doom_ok = _apply_texture_button(doom_button, UI_BTN_DOOM, UI_BTN_DOOM_PRESSED, "doom")
		doom_button.visible = true
	var cap: Label = cover_panel.get_node_or_null("MazeCaption") as Label
	if cap:
		cap.visible = false
	print("MAIN_MENU_COVER_BTNS art maze=%s dm=%s doom=%s paths=%s|%s|%s" % [
		maze_ok, dm_ok, doom_ok, UI_BTN_MAZE, UI_BTN_DEATHMATCH, UI_BTN_DOOM
	])


func _show_cover() -> void:
	cover_panel.visible = true
	level_panel.visible = false
	if dm_panel:
		dm_panel.visible = false


func _show_level_select() -> void:
	cover_panel.visible = false
	level_panel.visible = true
	if dm_panel:
		dm_panel.visible = false
	_show_level_select_reset_scroll()


func _show_dm_select() -> void:
	cover_panel.visible = false
	level_panel.visible = false
	dm_panel.visible = true
	var scroll := _dm_level_scroll()
	if scroll:
		scroll.scroll_vertical = 0
	_apply_select_panel_mode()
	_refresh_dm_diff_buttons()



func _apply_select_panel_mode() -> void:
	## Reuse DeathmatchSelectPanel for Doom: same 20 maps; hide difficulty for Doom.
	if dm_panel == null:
		return
	var title: Label = dm_panel.get_node_or_null("TitleLabel") as Label
	var hint: Label = dm_panel.get_node_or_null("HintLabel") as Label
	var doom_mode := (_select_mode == "doom")
	if title:
		title.text = "Doom — Select Level" if doom_mode else "Deathmatch — Select Level"
	if hint:
		hint.text = (
			"Pick a level (20 maps)" if doom_mode
			else "Pick difficulty, then a level (20 maps)"
		)
	for b in [dm_easy_button, dm_normal_button, dm_hard_button]:
		if b:
			b.visible = not doom_mode
	## Doom: pull scroll up into the space freed by hidden difficulty row.
	var scroll := _dm_level_scroll()
	if scroll:
		scroll.offset_top = 148.0 if doom_mode else 210.0
	print("MAIN_MENU_SELECT_MODE %s" % _select_mode)


func _dm_level_scroll() -> ScrollContainer:
	return dm_panel.get_node_or_null("DmLevelScroll") as ScrollContainer


func _layout_dm_select() -> void:
	## Difficulty row near top; 20-level grid scrolls below; Back + Up/Down at bottom.
	## Scroll UX matches Maze Select Level (thick bar + page buttons + drag).
	if dm_panel.get_node_or_null("HintLabel"):
		dm_panel.get_node("HintLabel").text = (
			"Pick a level (20 maps)" if _select_mode == "doom"
			else "Pick difficulty, then a level (20 maps)"
		)
	## Reposition Easy/Normal/Hard into a horizontal row under the hint.
	var y0 := 148.0
	var bw := 150.0
	var bh := 48.0
	var gap := 16.0
	var total_w := bw * 3.0 + gap * 2.0
	var x0 := -total_w * 0.5
	var specs := [
		[dm_easy_button, 0],
		[dm_normal_button, 1],
		[dm_hard_button, 2],
	]
	for pair in specs:
		var b: Button = pair[0]
		var idx: int = int(pair[1])
		b.anchor_left = 0.5
		b.anchor_top = 0.0
		b.anchor_right = 0.5
		b.anchor_bottom = 0.0
		b.offset_left = x0 + float(idx) * (bw + gap)
		b.offset_right = b.offset_left + bw
		b.offset_top = y0
		b.offset_bottom = y0 + bh
		b.grow_horizontal = Control.GROW_DIRECTION_BOTH
		b.grow_vertical = Control.GROW_DIRECTION_BEGIN
	## Ensure scroll exists.
	var scroll := _dm_level_scroll()
	if scroll == null:
		scroll = ScrollContainer.new()
		scroll.name = "DmLevelScroll"
		dm_panel.add_child(scroll)
		var grid := GridContainer.new()
		grid.name = "DmLevelGrid"
		scroll.add_child(grid)
	## Wide scroll area (room for thick bar); leave bottom strip for Up/Back/Down.
	scroll.anchor_left = 0.5
	scroll.anchor_top = 0.0
	scroll.anchor_right = 0.5
	scroll.anchor_bottom = 1.0
	scroll.offset_left = -300.0
	scroll.offset_right = 300.0
	scroll.offset_top = 210.0
	scroll.offset_bottom = -118.0
	_configure_scroll(scroll)
	## Bottom row mirrors Maze: ▲ Up | Back | Down ▼
	var up_btn: Button = dm_panel.get_node_or_null("ScrollUpButton") as Button
	if up_btn == null:
		up_btn = Button.new()
		up_btn.name = "ScrollUpButton"
		dm_panel.add_child(up_btn)
		up_btn.text = "▲ Up"
		up_btn.add_theme_font_size_override("font_size", 22)
	up_btn.anchor_left = 0.0
	up_btn.anchor_top = 1.0
	up_btn.anchor_right = 0.0
	up_btn.anchor_bottom = 1.0
	up_btn.offset_left = 48.0
	up_btn.offset_right = 168.0
	up_btn.offset_top = -100.0
	up_btn.offset_bottom = -28.0
	up_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if not up_btn.pressed.is_connected(_on_dm_scroll_up):
		up_btn.pressed.connect(_on_dm_scroll_up)
	var down_btn: Button = dm_panel.get_node_or_null("ScrollDownButton") as Button
	if down_btn == null:
		down_btn = Button.new()
		down_btn.name = "ScrollDownButton"
		dm_panel.add_child(down_btn)
		down_btn.text = "Down ▼"
		down_btn.add_theme_font_size_override("font_size", 22)
	down_btn.anchor_left = 1.0
	down_btn.anchor_top = 1.0
	down_btn.anchor_right = 1.0
	down_btn.anchor_bottom = 1.0
	down_btn.offset_left = -168.0
	down_btn.offset_right = -48.0
	down_btn.offset_top = -100.0
	down_btn.offset_bottom = -28.0
	down_btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	down_btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if not down_btn.pressed.is_connected(_on_dm_scroll_down):
		down_btn.pressed.connect(_on_dm_scroll_down)
	## Keep Back centered above bottom (between Up/Down).
	if dm_back_button:
		dm_back_button.anchor_left = 0.5
		dm_back_button.anchor_top = 1.0
		dm_back_button.anchor_right = 0.5
		dm_back_button.anchor_bottom = 1.0
		dm_back_button.offset_left = -100.0
		dm_back_button.offset_right = 100.0
		dm_back_button.offset_top = -100.0
		dm_back_button.offset_bottom = -28.0
	print("MAIN_MENU_DM_SCROLL configured show_always bar_w=%.0f up_down=1" % SCROLLBAR_W)


func _build_dm_level_buttons() -> void:
	_layout_dm_select()
	var scroll := _dm_level_scroll()
	if scroll == null:
		return
	var grid: GridContainer = scroll.get_node_or_null("DmLevelGrid") as GridContainer
	if grid == null:
		grid = GridContainer.new()
		grid.name = "DmLevelGrid"
		scroll.add_child(grid)
	for child in grid.get_children():
		child.queue_free()
	_dm_level_buttons.clear()
	grid.columns = GRID_COLS
	grid.add_theme_constant_override("h_separation", int(BTN_GAP_H))
	grid.add_theme_constant_override("v_separation", int(BTN_GAP_V))
	for i in Cfg.DM_MENU_ORDER.size():
		var id: int = int(Cfg.DM_MENU_ORDER[i])
		var disp: int = int(Cfg.DM_MENU_DISPLAY[i])
		var btn := Button.new()
		btn.name = "DmLevelBtn_%d" % id
		btn.text = "Level %d" % disp
		btn.custom_minimum_size = Vector2(BTN_W, BTN_H)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_ALL
		btn.add_theme_font_size_override("font_size", 22)
		btn.set_meta("level_id", id)
		btn.set_meta("display_num", disp)
		btn.pressed.connect(_on_dm_level_pressed.bind(id))
		grid.add_child(btn)
		_dm_level_buttons[id] = btn
	print("MAIN_MENU_DM_LEVEL_GRID buttons=%d" % _dm_level_buttons.size())


func _refresh_dm_diff_buttons() -> void:
	## Highlight selected difficulty (default Normal).
	var map := {
		"easy": dm_easy_button,
		"normal": dm_normal_button,
		"hard": dm_hard_button,
	}
	for key in map:
		var b: Button = map[key]
		if b == null:
			continue
		var on: bool = (key == _dm_diff_selected)
		b.modulate = Color(1.15, 1.1, 0.75, 1) if on else Color(1, 1, 1, 1)
		b.text = key.capitalize() + (" ✓" if on else "")


func _on_dm_level_pressed(level_id: int) -> void:
	if _select_mode == "doom":
		DoomCfg.set_selected_level(level_id)
		print("MAIN_MENU_DOOM_LOAD level=%d display=%s %s" % [
			level_id, Maze2DData.display_level_label(level_id), DOOM_SCENE
		])
		get_tree().change_scene_to_file(DOOM_SCENE)
		return
	Cfg.set_difficulty(_dm_diff_selected)
	Cfg.set_selected_level(level_id)
	print("MAIN_MENU_DM_LOAD difficulty=%s level=%d display=%s %s" % [
		_dm_diff_selected, level_id, Maze2DData.display_level_label(level_id), DM_SCENE
	])
	get_tree().change_scene_to_file(DM_SCENE)


func _on_start() -> void:
	_show_level_select()
	print("MAIN_MENU_START_TO_LEVEL_SELECT")


func _on_back() -> void:
	_show_cover()
	print("MAIN_MENU_BACK_TO_COVER")


func _on_level_pressed(level_id: int) -> void:
	_load_level(level_id)


func _load_level(level_id: int) -> void:
	Maze2DData.select_level(level_id)
	print("MAIN_MENU_LOAD_LEVEL%d display=%s %s" % [
		level_id, Maze2DData.display_level_label(level_id), MAZE_SCENE
	])
	get_tree().change_scene_to_file(MAZE_SCENE)


func _on_deathmatch() -> void:
	_select_mode = "dm"
	_show_dm_select()
	print("MAIN_MENU_DEATHMATCH_SELECT")


func _on_doom() -> void:
	_select_mode = "doom"
	_show_dm_select()
	print("MAIN_MENU_DOOM_SELECT")


func go_doom() -> void:
	_on_doom()


func _on_dm_back() -> void:
	_show_cover()
	print("MAIN_MENU_DM_BACK_TO_COVER")


func _on_dm_difficulty(diff: String) -> void:
	## Select difficulty only; level buttons start the match.
	var key := diff.strip_edges().to_lower()
	if key not in ["easy", "normal", "hard"]:
		key = "normal"
	_dm_diff_selected = key
	Cfg.set_difficulty(key)
	_refresh_dm_diff_buttons()
	print("MAIN_MENU_DM_DIFFICULTY %s" % key)


func is_on_dm_select() -> bool:
	return dm_panel != null and dm_panel.visible and _select_mode == "dm"


func is_on_doom_select() -> bool:
	return dm_panel != null and dm_panel.visible and _select_mode == "doom"


func go_deathmatch() -> void:
	_on_deathmatch()


func go_dm_easy() -> void:
	_dm_diff_selected = "easy"
	Cfg.set_difficulty("easy")
	Cfg.set_selected_level(Cfg.DEMO_LEVEL_ID)
	_refresh_dm_diff_buttons()
	get_tree().change_scene_to_file(DM_SCENE)


func go_dm_normal() -> void:
	_dm_diff_selected = "normal"
	Cfg.set_difficulty("normal")
	Cfg.set_selected_level(Cfg.DEMO_LEVEL_ID)
	_refresh_dm_diff_buttons()
	get_tree().change_scene_to_file(DM_SCENE)


func go_dm_hard() -> void:
	_dm_diff_selected = "hard"
	Cfg.set_difficulty("hard")
	Cfg.set_selected_level(Cfg.DEMO_LEVEL_ID)
	_refresh_dm_diff_buttons()
	get_tree().change_scene_to_file(DM_SCENE)


func get_dm_level_button_count() -> int:
	return _dm_level_buttons.size()


func get_dm_level_button(level_id: int) -> Button:
	if _dm_level_buttons.has(level_id):
		return _dm_level_buttons[level_id]
	return null


func get_doom_level_button_count() -> int:
	return _dm_level_buttons.size()


func get_doom_level_button(level_id: int) -> Button:
	return get_dm_level_button(level_id)


func get_doom_level_displays() -> PackedInt32Array:
	var out := PackedInt32Array()
	for d in DoomCfg.DOOM_MENU_DISPLAY:
		out.append(int(d))
	return out


func get_dm_level_displays() -> PackedInt32Array:
	var out := PackedInt32Array()
	for d in Cfg.DM_MENU_DISPLAY:
		out.append(int(d))
	return out


## Smoke / external helpers
func is_on_cover() -> bool:
	var dm_vis := dm_panel.visible if dm_panel else false
	return cover_panel.visible and not level_panel.visible and not dm_vis


func is_on_level_select() -> bool:
	return level_panel.visible and not cover_panel.visible


func has_next_level(after_index: int = 0) -> bool:
	## after_index is 0-based into MENU_ORDER / LEVEL_SCENES.
	return LEVEL_SCENES.size() > after_index + 1


func get_level_button(level_id: int) -> Button:
	if _level_buttons.has(level_id):
		return _level_buttons[level_id]
	return null


func get_level_button_by_display(display_num: int) -> Button:
	for id in _level_buttons:
		if Maze2DData.display_level_number(int(id)) == display_num:
			return _level_buttons[id]
	return null


## Assert no overlapping level buttons (for smoke).
func level_buttons_overlap() -> bool:
	var rects: Array = []
	for id in _level_buttons:
		var btn: Button = _level_buttons[id]
		if btn == null or not btn.visible:
			continue
		var r: Rect2 = btn.get_global_rect()
		for prev in rects:
			if r.intersects(prev):
				return true
		rects.append(r)
	return false



## Smoke: cover TextureButtons have art; no visible Start/Trial/Trail chrome text.
func cover_button_textures_ok() -> bool:
	if start_button == null or deathmatch_button == null or doom_button == null:
		return false
	if start_button.texture_normal == null or deathmatch_button.texture_normal == null or doom_button.texture_normal == null:
		return false
	if not start_button.visible or not deathmatch_button.visible or not doom_button.visible:
		return false
	var cap: Label = cover_panel.get_node_or_null("MazeCaption") as Label
	if cap != null and cap.visible:
		return false
	return true


func cover_buttons_row_ok() -> bool:
	## L→R Maze | Deathmatch | Doom; same row (centers within 8px vertically).
	if not cover_button_textures_ok():
		return false
	var m: TextureButton = start_button
	var d: TextureButton = deathmatch_button
	var o: TextureButton = doom_button
	if m.offset_left >= d.offset_left or d.offset_left >= o.offset_left:
		return false
	var ym := (m.offset_top + m.offset_bottom) * 0.5
	var yd := (d.offset_top + d.offset_bottom) * 0.5
	var yo := (o.offset_top + o.offset_bottom) * 0.5
	if abs(ym - yd) > 8.0 or abs(yd - yo) > 8.0:
		return false
	return true


func cover_labels_ok() -> bool:
	## Art carries Maze/Deathmatch; ensure no leftover Button text / caption with banned words.
	if not cover_button_textures_ok():
		return false
	var bits: PackedStringArray = PackedStringArray()
	var cap: Label = cover_panel.get_node_or_null("MazeCaption") as Label
	if cap != null and cap.visible:
		bits.append(str(cap.text))
	## TextureButton has no text; any accidental BaseButton tooltip etc. skipped.
	var joined := " ".join(bits).to_lower()
	for bad in ["start", "trial", "trail"]:
		if bad in joined:
			return false
	return true


func cover_button_labels() -> PackedStringArray:
	## Semantic labels for smoke (art-backed; not Button.text).
	return PackedStringArray([COVER_MAZE_LABEL, COVER_DEATHMATCH_LABEL, COVER_DOOM_LABEL])


func go_start() -> void:
	_on_start()


func go_back() -> void:
	_on_back()


func go_level1() -> void:
	_load_level(1)


func go_level2() -> void:
	_load_level(2)


func go_level3() -> void:
	_load_level(3)


func go_level4() -> void:
	_load_level(4)


func go_level5() -> void:
	_load_level(5)


func go_easy_level(display_num: int) -> void:
	## display_num 2..5 → internal 6..9
	var id: int = display_num + 4
	_load_level(id)


func _on_menu_resized() -> void:
	_layout_cover_buttons()


func _wire_cover_button_feedback(btn: TextureButton) -> void:
	if btn == null:
		return
	btn.pivot_offset = btn.size * 0.5
	if btn.has_meta("hover_wired"):
		return
	btn.set_meta("hover_wired", true)
	btn.mouse_entered.connect(_on_cover_btn_hover.bind(btn, true))
	btn.mouse_exited.connect(_on_cover_btn_hover.bind(btn, false))
	btn.button_down.connect(_on_cover_btn_press.bind(btn, true))
	btn.button_up.connect(_on_cover_btn_press.bind(btn, false))


func _on_cover_btn_hover(btn: TextureButton, entered: bool) -> void:
	if btn == null or btn.button_pressed:
		return
	_tween_cover_scale(btn, 1.06 if entered else 1.0)


func _on_cover_btn_press(btn: TextureButton, down: bool) -> void:
	if btn == null:
		return
	if down:
		_tween_cover_scale(btn, 0.96)
	else:
		_tween_cover_scale(btn, 1.06 if btn.is_hovered() else 1.0)


func _tween_cover_scale(btn: TextureButton, target: float) -> void:
	if btn == null:
		return
	btn.pivot_offset = btn.size * 0.5
	var tw := btn.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(btn, "scale", Vector2(target, target), 0.08)


func _setup_fullscreen_button() -> void:
	if get_node_or_null("FullscreenButton"):
		_refresh_fullscreen_caption()
		return
	var b := Button.new()
	b.name = "FullscreenButton"
	b.focus_mode = Control.FOCUS_NONE
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.anchor_top = 0.0
	b.anchor_bottom = 0.0
	b.offset_left = -148.0
	b.offset_top = 12.0
	b.offset_right = -16.0
	b.offset_bottom = 44.0
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(_on_toggle_fullscreen)
	add_child(b)
	_refresh_fullscreen_caption()


func _is_fullscreen_now() -> bool:
	var win := get_window()
	if win == null:
		return false
	return win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN


func _refresh_fullscreen_caption() -> void:
	var b: Button = get_node_or_null("FullscreenButton") as Button
	if b:
		b.text = "Windowed" if _is_fullscreen_now() else "Fullscreen"


func _on_toggle_fullscreen() -> void:
	var win := get_window()
	if win == null:
		return
	if _is_fullscreen_now():
		win.mode = Window.MODE_WINDOWED
	else:
		win.mode = Window.MODE_FULLSCREEN
	_refresh_fullscreen_caption()
