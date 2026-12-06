extends SceneTree
## Main menu / level flow smoke. Expect SMOKE_DW_UI_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_ui_menu.gd

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const LEVEL1_SCENE := "res://scenes/maze_2d/maze_2d.tscn"
const Data = preload("res://scripts/maze_2d_data.gd")
const DoomCfg = preload("res://scripts/doom_trial_config.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_UI_START")
	var ok := true

	var main_path: String = ProjectSettings.get_setting("application/run/main_scene", "")
	if main_path != MENU_SCENE:
		push_error("SMOKE_FAIL: main_scene=%s expected %s" % [main_path, MENU_SCENE])
		ok = false
	else:
		print("SMOKE_OK project main_scene = main_menu")

	var packed: PackedScene = load(MENU_SCENE)
	if packed == null:
		push_error("SMOKE_FAIL: cannot load %s" % MENU_SCENE)
		_finish(false)
		return
	var menu: Control = packed.instantiate()
	root.add_child(menu)
	current_scene = menu
	for i in 20:
		await process_frame

	if menu.get_node_or_null("CoverPanel/StartButton") == null:
		push_error("SMOKE_FAIL: StartButton (Maze) missing")
		ok = false
	else:
		print("SMOKE_OK StartButton node present")
	var sb = menu.get_node("CoverPanel/StartButton")
	var dm_btn = menu.get_node_or_null("CoverPanel/DeathmatchButton")
	if sb == null or not (sb is TextureButton):
		push_error("SMOKE_FAIL: Maze cover key should be TextureButton")
		ok = false
	else:
		var tb: TextureButton = sb
		if tb.texture_normal == null or not tb.visible:
			push_error("SMOKE_FAIL: Maze texture_normal missing/invisible")
			ok = false
		else:
			print("SMOKE_OK Maze texture_normal present")
	if dm_btn == null or not (dm_btn is TextureButton):
		push_error("SMOKE_FAIL: Deathmatch cover key should be TextureButton")
		ok = false
	else:
		var tb2: TextureButton = dm_btn
		if tb2.texture_normal == null or not tb2.visible:
			push_error("SMOKE_FAIL: Deathmatch texture_normal missing/invisible")
			ok = false
		else:
			print("SMOKE_OK Deathmatch texture_normal present")
	if menu.has_method("cover_button_textures_ok") and not menu.cover_button_textures_ok():
		push_error("SMOKE_FAIL: cover_button_textures_ok false")
		ok = false
	elif menu.has_method("cover_labels_ok") and not menu.cover_labels_ok():
		push_error("SMOKE_FAIL: cover_labels_ok false")
		ok = false
	else:
		print("SMOKE_OK cover art Maze|Deathmatch|Doom (no Start/Trial/Trail chrome)")
	## Doom (Trial) third key — TextureButton; art may say Trial (allowed only here).
	var doom_btn = menu.get_node_or_null("CoverPanel/DoomButton")
	if doom_btn == null or not (doom_btn is TextureButton):
		push_error("SMOKE_FAIL: DoomButton missing or not TextureButton")
		ok = false
	else:
		var tb3: TextureButton = doom_btn
		if tb3.texture_normal == null or not tb3.visible:
			push_error("SMOKE_FAIL: Doom texture_normal missing/invisible")
			ok = false
		else:
			print("SMOKE_OK Doom texture_normal present")
		if menu.has_method("go_doom"):
			print("SMOKE_OK go_doom helper present")
		else:
			push_error("SMOKE_FAIL: go_doom missing")
			ok = false
		if menu.has_method("cover_buttons_row_ok"):
			if not menu.cover_buttons_row_ok():
				push_error("SMOKE_FAIL: cover not Maze|DM|Doom row")
				ok = false
			else:
				print("SMOKE_OK cover row Maze|Deathmatch|Doom")
		if not ResourceLoader.exists("res://assets/2d/ui_btn_doom.png") and not FileAccess.file_exists("res://assets/2d/ui_btn_doom.png"):
			push_error("SMOKE_FAIL: ui_btn_doom.png missing")
			ok = false
		else:
			print("SMOKE_OK ui_btn_doom.png")
	## Doom → 20-level select (shared panel; difficulty hidden), then back to cover
	if menu.has_method("go_doom"):
		menu.go_doom()
		for i in 8:
			await process_frame
		if menu.has_method("is_on_doom_select") and not menu.is_on_doom_select():
			push_error("SMOKE_FAIL: Doom should open select panel")
			ok = false
		else:
			print("SMOKE_OK Doom → level select")
		if DoomCfg.DOOM_MENU_ORDER.size() != 20:
			push_error("SMOKE_FAIL: Doom menu size want 20 got %d" % DoomCfg.DOOM_MENU_ORDER.size())
			ok = false
		else:
			print("SMOKE_OK Doom menu 20")
		if menu.has_method("get_doom_level_button_count") and menu.get_doom_level_button_count() != 20:
			push_error("SMOKE_FAIL: Doom buttons want 20")
			ok = false
		elif menu.has_method("get_doom_level_button_count"):
			print("SMOKE_OK Doom buttons=20")
		var doom_easy = menu.get_node_or_null("DeathmatchSelectPanel/EasyButton")
		if doom_easy != null and doom_easy.visible:
			push_error("SMOKE_FAIL: Doom select difficulty should be hidden")
			ok = false
		else:
			print("SMOKE_OK Doom difficulty hidden")
		if menu.has_method("_on_dm_back"):
			menu._on_dm_back()
			for i in 5:
				await process_frame
		if not menu.is_on_cover():
			push_error("SMOKE_FAIL: after Doom back should be cover")
			ok = false
		else:
			print("SMOKE_OK Doom back → cover")

	## No visible chrome text carrying Start / Trial / Trail on cover (DoomButton exempt — art says Trial).
	var maze_cap = menu.get_node_or_null("CoverPanel/MazeCaption")
	if maze_cap != null and maze_cap.visible:
		push_error("SMOKE_FAIL: MazeCaption should be hidden (art has Maze label)")
		ok = false
	elif maze_cap != null:
		print("SMOKE_OK MazeCaption hidden")
	for npath in ["CoverPanel/StartButton", "CoverPanel/DeathmatchButton", "CoverPanel/TitleLabel", "CoverPanel/MazeCaption"]:
		var n = menu.get_node_or_null(npath)
		if n == null:
			continue
		var t := ""
		if n is Label and n.visible:
			t = str((n as Label).text)
		elif n is Button and n.visible:
			t = str((n as Button).text)
		var low := t.to_lower()
		for bad in ["start", "trial", "trail"]:
			if bad in low:
				push_error("SMOKE_FAIL: visible UI '%s' has banned '%s' text='%s'" % [npath, bad, t])
				ok = false

	var cover_img: TextureRect = menu.get_node_or_null("CoverPanel/CoverImage")
	if cover_img == null or cover_img.texture == null or not cover_img.visible:
		push_error("SMOKE_FAIL: cover image not loaded")
		quit(1)
		return
	print("SMOKE_OK cover image loaded")
	if not menu.is_on_cover():
		push_error("SMOKE_FAIL: should start on cover")
		ok = false
	else:
		print("SMOKE_OK starts on cover")

	menu.go_start()
	for i in 5:
		await process_frame
	if not menu.is_on_level_select():
		push_error("SMOKE_FAIL: Maze did not open level select")
		ok = false
	else:
		print("SMOKE_OK Maze → level select")

	# Wait a frame for grid layout
	for i in 10:
		await process_frame

	var want_labels := ["Level 1", "Level 2", "Level 3", "Level 4", "Level 5", "Level 6", "Level 7", "Level 8", "Level 9", "Level 10", "Level 11", "Level 12", "Level 13", "Level 14", "Level 15", "Level 16", "Level 17", "Level 18", "Level 19", "Level 20", "Level 21", "Level 22", "Level 23", "Level 24", "Level 25", "Level 26", "Level 27", "Level 28", "Level 29", "Level 30"]
	var want_ids := [1, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34]
	if Data.MENU_ORDER.size() != 30:
		push_error("SMOKE_FAIL: MENU_ORDER size want 30 got %d" % Data.MENU_ORDER.size())
		ok = false
	else:
		print("SMOKE_OK MENU_ORDER size=30")
	for bad_id in [2, 3, 4, 5]:
		if Data.MENU_ORDER.has(bad_id) or Data.DISPLAY_NUMBERS.has(bad_id):
			push_error("SMOKE_FAIL: legacy hard id %d still in MENU/DISPLAY" % bad_id)
			ok = false
		elif menu.get_level_button(bad_id) != null:
			push_error("SMOKE_FAIL: legacy hard id %d still has menu button" % bad_id)
			ok = false
		else:
			print("SMOKE_OK hard id %d off-menu" % bad_id)
	for i in want_ids.size():
		var bid: int = int(want_ids[i])
		var btn: Button = menu.get_level_button(bid)
		if btn == null:
			push_error("SMOKE_FAIL: missing button id %d" % bid)
			ok = false
			continue
		if btn.disabled or not btn.visible:
			push_error("SMOKE_FAIL: button id %d not visible/enabled" % bid)
			ok = false
		elif btn.text != want_labels[i]:
			push_error("SMOKE_FAIL: button id %d text want '%s' got '%s'" % [bid, want_labels[i], btn.text])
			ok = false
		else:
			print("SMOKE_OK menu label ", want_labels[i])

	if menu.level_buttons_overlap():
		push_error("SMOKE_FAIL: Select Level buttons overlap")
		ok = false
	else:
		print("SMOKE_OK Select Level no button overlap")

	# Menu has 30 slots (display 1–30)
	if not menu.has_next_level(0) or not menu.has_next_level(28):
		push_error("SMOKE_FAIL: LEVEL_SCENES should cover 30 levels")
		ok = false
	else:
		print("SMOKE_OK 30 level slots configured")
	if menu.has_next_level(29):
		push_error("SMOKE_FAIL: no slot after 30th")
		ok = false
	else:
		print("SMOKE_OK no 31st level slot")

	# Scroll: thick bar + page buttons + can reach bottom
	var scroll: ScrollContainer = menu.get_node_or_null("LevelSelectPanel/LevelScroll")
	if scroll == null:
		push_error("SMOKE_FAIL: LevelScroll missing")
		ok = false
	elif scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_SHOW_ALWAYS:
		push_error("SMOKE_FAIL: LevelScroll vertical_scroll_mode want SHOW_ALWAYS")
		ok = false
	else:
		print("SMOKE_OK LevelScroll SHOW_ALWAYS")
	if menu.get_node_or_null("LevelSelectPanel/ScrollUpButton") == null or menu.get_node_or_null("LevelSelectPanel/ScrollDownButton") == null:
		push_error("SMOKE_FAIL: ScrollUp/Down buttons missing")
		ok = false
	else:
		print("SMOKE_OK ScrollUp/Down buttons present")
	# 1280×720: scroll viewport ~492px vs ~15×66 content → must scroll
	for i in 15:
		await process_frame
	if menu.has_method("can_scroll_levels") and not menu.can_scroll_levels():
		push_error("SMOKE_FAIL: Select Level should be scrollable")
		ok = false
	else:
		print("SMOKE_OK Select Level scrollable")
	var before_v: int = scroll.scroll_vertical if scroll else 0
	if menu.has_method("_on_scroll_down"):
		menu._on_scroll_down()
		menu._on_scroll_down()
		for i in 5:
			await process_frame
	if scroll and scroll.scroll_vertical <= before_v:
		push_error("SMOKE_FAIL: ScrollDown did not advance scroll")
		ok = false
	else:
		print("SMOKE_OK ScrollDown advanced v=%d" % (scroll.scroll_vertical if scroll else -1))
	if menu.has_method("scroll_to_bottom"):
		await menu.scroll_to_bottom()
		for i in 5:
			await process_frame
	if scroll:
		print("SMOKE_OK scroll_to_bottom v=%d" % scroll.scroll_vertical)
	print("SMOKE_DW_MENU_SCROLL_OK")

	var lvl_packed: PackedScene = load(LEVEL1_SCENE)
	if lvl_packed == null:
		push_error("SMOKE_FAIL: cannot load Level1 %s" % LEVEL1_SCENE)
		ok = false
	else:
		print("SMOKE_OK Level1 scene loadable")

	menu.queue_free()
	for i in 5:
		await process_frame

	# L1 → Next Easy L2
	Data.select_level(1)
	var level: Node2D = lvl_packed.instantiate()
	root.add_child(level)
	current_scene = level
	for i in 30:
		await process_frame
	if not level.has_next_level:
		push_error("SMOKE_FAIL: L1 has_next_level should be true (→Easy2)")
		ok = false
	else:
		print("SMOKE_OK L1 has_next_level true →Easy2")
	if level.has_method("debug_set_cell"):
		level.debug_set_cell(7, 22, true)
		for i in 10:
			await process_frame
		if not level.won:
			push_error("SMOKE_FAIL: win not triggered at fortress")
			ok = false
		else:
			print("SMOKE_OK win triggered")
		var next_btn: Button = level.get_node_or_null("UI/WinPanel/NextLevelButton")
		if next_btn == null or not next_btn.visible or next_btn.disabled:
			push_error("SMOKE_FAIL: after L1 win Next should be usable")
			ok = false
		else:
			print("SMOKE_OK after L1 win Next visible+enabled")
	level.queue_free()
	for i in 5:
		await process_frame

	# Easy L5 (id 9): Next → display L6 (id 10)
	Data.select_level(9)
	var easy5: Node2D = lvl_packed.instantiate()
	root.add_child(easy5)
	current_scene = easy5
	for i in 30:
		await process_frame
	if not easy5.has_next_level:
		push_error("SMOKE_FAIL: Easy L5 has_next should be true (→L6)")
		ok = false
	else:
		print("SMOKE_OK Easy L5 has_next_level true →L6")
	easy5.debug_set_cell(9, 7, true)
	for i in 10:
		await process_frame
	if not easy5.won:
		push_error("SMOKE_FAIL: Easy L5 win not triggered")
		ok = false
	else:
		print("SMOKE_OK Easy L5 win")
	var next_e5: Button = easy5.get_node_or_null("UI/WinPanel/NextLevelButton")
	if next_e5 == null or not next_e5.visible or next_e5.disabled:
		push_error("SMOKE_FAIL: after Easy L5 win Next should be usable")
		ok = false
	elif next_e5:
		print("SMOKE_OK after Easy L5 win Next visible")
	easy5.queue_free()
	for i in 5:
		await process_frame

	# Display L8 (id 12): Next → L9
	Data.select_level(12)
	var level8: Node2D = lvl_packed.instantiate()
	root.add_child(level8)
	current_scene = level8
	for i in 30:
		await process_frame
	if not level8.has_next_level:
		push_error("SMOKE_FAIL: L8 has_next should be true (→L9)")
		ok = false
	else:
		print("SMOKE_OK L8 has_next_level true →L9")
	level8.debug_set_cell(9, 20, true)
	for i in 10:
		await process_frame
	if not level8.won:
		push_error("SMOKE_FAIL: L8 win not triggered")
		ok = false
	else:
		print("SMOKE_OK L8 win")
	var next_l8: Button = level8.get_node_or_null("UI/WinPanel/NextLevelButton")
	if next_l8 == null or not next_l8.visible or next_l8.disabled:
		push_error("SMOKE_FAIL: after L8 win Next should be usable")
		ok = false
	elif next_l8:
		print("SMOKE_OK after L8 win Next visible")
	level8.queue_free()
	for i in 5:
		await process_frame

	# Display L10 (id 14): Next → L11
	Data.select_level(14)
	var level10: Node2D = lvl_packed.instantiate()
	root.add_child(level10)
	current_scene = level10
	for i in 30:
		await process_frame
	if not level10.has_next_level:
		push_error("SMOKE_FAIL: L10 has_next should be true (→L11)")
		ok = false
	else:
		print("SMOKE_OK L10 has_next_level true →L11")
	# Fortress NW rows 7-11 cols 7-11
	level10.debug_set_cell(9, 9, true)
	for i in 10:
		await process_frame
	if not level10.won:
		push_error("SMOKE_FAIL: L10 win not triggered")
		ok = false
	else:
		print("SMOKE_OK L10 win")
	var next_l10: Button = level10.get_node_or_null("UI/WinPanel/NextLevelButton")
	if next_l10 == null or not next_l10.visible or next_l10.disabled:
		push_error("SMOKE_FAIL: after L10 win Next should be usable")
		ok = false
	elif next_l10:
		print("SMOKE_OK after L10 win Next visible")
	level10.queue_free()
	for i in 5:
		await process_frame

	# Display L15 (id 19): Next → L16
	Data.select_level(19)
	var level15: Node2D = lvl_packed.instantiate()
	root.add_child(level15)
	current_scene = level15
	for i in 30:
		await process_frame
	if not level15.has_next_level:
		push_error("SMOKE_FAIL: L15 has_next should be true (→L16)")
		ok = false
	else:
		print("SMOKE_OK L15 has_next_level true →L16")
	level15.debug_set_cell(9, 9, true)
	for i in 10:
		await process_frame
	if not level15.won:
		push_error("SMOKE_FAIL: L15 win not triggered")
		ok = false
	else:
		print("SMOKE_OK L15 win")
	var next_l15: Button = level15.get_node_or_null("UI/WinPanel/NextLevelButton")
	if next_l15 == null or not next_l15.visible or next_l15.disabled:
		push_error("SMOKE_FAIL: after L15 win Next should be usable")
		ok = false
	elif next_l15:
		print("SMOKE_OK after L15 win Next visible")
	level15.queue_free()
	for i in 5:
		await process_frame

	# Display L20 (id 24): Next → L21 (id 25)
	Data.select_level(24)
	var level20: Node2D = lvl_packed.instantiate()
	root.add_child(level20)
	current_scene = level20
	for i in 30:
		await process_frame
	if not level20.has_next_level:
		push_error("SMOKE_FAIL: L20 has_next should be true (→L21)")
		ok = false
	else:
		print("SMOKE_OK L20 has_next_level true →L21")
	# Fortress NW rows 7-11 cols 5-9
	level20.debug_set_cell(9, 7, true)
	for i in 10:
		await process_frame
	if not level20.won:
		push_error("SMOKE_FAIL: L20 win not triggered")
		ok = false
	else:
		print("SMOKE_OK L20 win")
	var next_l20: Button = level20.get_node_or_null("UI/WinPanel/NextLevelButton")
	if next_l20 == null or not next_l20.visible or next_l20.disabled:
		push_error("SMOKE_FAIL: after L20 win Next should be usable")
		ok = false
	elif next_l20:
		print("SMOKE_OK after L20 win Next visible")
	level20.queue_free()
	for i in 5:
		await process_frame

	# Display L24 corrected (id 28): statues knight/orc/elf/dwarf + Next → L25
	Data.select_level(28)
	var level24: Node2D = lvl_packed.instantiate()
	root.add_child(level24)
	current_scene = level24
	for i in 30:
		await process_frame
	if not level24.has_next_level:
		push_error("SMOKE_FAIL: L24 has_next should be true (→L25)")
		ok = false
	else:
		print("SMOKE_OK L24 has_next_level true →L25")
	# Fortress NE rows 7-11 cols 20-24
	level24.debug_set_cell(9, 22, true)
	for i in 10:
		await process_frame
	if not level24.won:
		push_error("SMOKE_FAIL: L24 win not triggered")
		ok = false
	else:
		print("SMOKE_OK L24 win")
	level24.queue_free()
	for i in 5:
		await process_frame

	# Display L30 (id 34): Next hidden
	Data.select_level(34)
	var level30: Node2D = lvl_packed.instantiate()
	root.add_child(level30)
	current_scene = level30
	for i in 30:
		await process_frame
	if level30.has_next_level:
		push_error("SMOKE_FAIL: L30 has_next should be false")
		ok = false
	else:
		print("SMOKE_OK L30 has_next_level false")
	# Fortress SE rows 18-22 cols 20-24
	level30.debug_set_cell(20, 22, true)
	for i in 10:
		await process_frame
	if not level30.won:
		push_error("SMOKE_FAIL: L30 win not triggered")
		ok = false
	else:
		print("SMOKE_OK L30 win")
	var next_l30: Button = level30.get_node_or_null("UI/WinPanel/NextLevelButton")
	if next_l30 and next_l30.visible and not next_l30.disabled:
		push_error("SMOKE_FAIL: after L30 win Next still usable")
		ok = false
	elif next_l30:
		print("SMOKE_OK after L30 win Next hidden/disabled")
	level30.queue_free()
	for i in 5:
		await process_frame

	# Legacy hard ids 2–5 must not be reachable via Next from L30
	Data.select_level(34)
	if Data.has_next_level():
		push_error("SMOKE_FAIL: after L30 Next must stay hidden")
		ok = false
	else:
		print("SMOKE_OK L30 Next stays hidden (no hard chain)")
	print("SMOKE_DW_MENU_1_30_OK")

	Data.select_level(1)
	_finish(ok)


func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DW_UI_OK")
		quit(0)
	else:
		print("SMOKE_DW_UI_FAIL")
		quit(1)
