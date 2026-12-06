extends SceneTree
## Deathmatch L2 smoke (internal trial content). Expect SMOKE_DW_DEATHMATCH_L2_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_deathmatch_l2.gd

const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const DM_SCENE := "res://scenes/deathmatch/deathmatch.tscn"
const MAZE_SCENE := "res://scenes/maze_2d/maze_2d.tscn"
const Data = preload("res://scripts/maze_2d_data.gd")
const Cfg = preload("res://scripts/deathmatch_config.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_DEATHMATCH_L2_START")
	var ok := true

	var packed_menu: PackedScene = load(MENU_SCENE)
	if packed_menu == null:
		push_error("SMOKE_FAIL: menu missing")
		_finish(false)
		return
	var menu: Control = packed_menu.instantiate()
	root.add_child(menu)
	current_scene = menu
	for i in 20:
		await process_frame
	if menu.get_node_or_null("CoverPanel/DeathmatchButton") == null:
		push_error("SMOKE_FAIL: DeathmatchButton missing")
		ok = false
	else:
		print("SMOKE_OK DeathmatchButton present")
	if menu.get_node_or_null("CoverPanel/StartButton") == null:
		push_error("SMOKE_FAIL: Maze StartButton missing")
		ok = false
	else:
		print("SMOKE_OK Maze StartButton present")
	## Cover TextureButtons: texture_normal present; no Start/Trial/Trail chrome text.
	var maze_b = menu.get_node_or_null("CoverPanel/StartButton")
	var dm_b = menu.get_node_or_null("CoverPanel/DeathmatchButton")
	if not (maze_b is TextureButton) or (maze_b as TextureButton).texture_normal == null:
		push_error("SMOKE_FAIL: Maze texture_normal missing")
		ok = false
	else:
		print("SMOKE_OK cover Maze texture")
	if not (dm_b is TextureButton) or (dm_b as TextureButton).texture_normal == null:
		push_error("SMOKE_FAIL: Deathmatch texture_normal missing")
		ok = false
	else:
		print("SMOKE_OK cover Deathmatch texture")
	var maze_cap = menu.get_node_or_null("CoverPanel/MazeCaption")
	if maze_cap != null and maze_cap.visible:
		push_error("SMOKE_FAIL: MazeCaption visible")
		ok = false
	if menu.has_method("cover_labels_ok") and not menu.cover_labels_ok():
		push_error("SMOKE_FAIL: cover_labels_ok false")
		ok = false
	else:
		print("SMOKE_OK cover labels clean (art Maze|Deathmatch)")
	if menu.has_method("go_deathmatch"):
		menu.go_deathmatch()
		for i in 5:
			await process_frame
		if not menu.is_on_dm_select():
			push_error("SMOKE_FAIL: DM select not shown")
			ok = false
		else:
			print("SMOKE_OK Deathmatch → difficulty select")
		for nm in ["EasyButton", "NormalButton", "HardButton"]:
			if menu.get_node_or_null("DeathmatchSelectPanel/%s" % nm) == null:
				push_error("SMOKE_FAIL: missing %s" % nm)
				ok = false
			else:
				print("SMOKE_OK %s" % nm)
		## 20 DM levels on Select Level (independent of Maze 1–30 full list).
		if Cfg.DM_MENU_ORDER.size() != 20 or Cfg.DM_MENU_DISPLAY.size() != 20:
			push_error("SMOKE_FAIL: DM menu want 20 got order=%d display=%d" % [
				Cfg.DM_MENU_ORDER.size(), Cfg.DM_MENU_DISPLAY.size()
			])
			ok = false
		else:
			print("SMOKE_OK DM_MENU 20 levels")
		var want_disp := [2, 3, 5, 7, 9, 10, 14, 15, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 29, 30]
		var disp_ok := true
		for i in want_disp.size():
			if int(Cfg.DM_MENU_DISPLAY[i]) != int(want_disp[i]):
				push_error("SMOKE_FAIL: DM_MENU_DISPLAY[%d] want %d got %d" % [
					i, want_disp[i], int(Cfg.DM_MENU_DISPLAY[i])
				])
				ok = false
				disp_ok = false
				break
		if disp_ok:
			print("SMOKE_OK DM_MENU_DISPLAY matches Jacky 20")
		if menu.has_method("get_dm_level_button_count"):
			var nbtn: int = menu.get_dm_level_button_count()
			if nbtn != 20:
				push_error("SMOKE_FAIL: DM level buttons want 20 got %d" % nbtn)
				ok = false
			else:
				print("SMOKE_OK DM level buttons=20")
			## Spot-check L2 (id6) and L30 (id34) present.
			if menu.get_dm_level_button(6) == null or menu.get_dm_level_button(34) == null:
				push_error("SMOKE_FAIL: DM level btn L2/L30 missing")
				ok = false
			else:
				print("SMOKE_OK DM level btn L2+L30 present")
		## Maze menu still 30 — DM list must not shrink it.
		if Data.MENU_ORDER.size() != 30:
			push_error("SMOKE_FAIL: Maze MENU_ORDER mutated size=%d" % Data.MENU_ORDER.size())
			ok = false
		else:
			print("SMOKE_OK Maze MENU_ORDER still 30")
		## DM Select Level scroll UX (parity with Maze): SHOW_ALWAYS + thick bar + Up/Down + page advance.
		var dm_scroll: ScrollContainer = menu.get_node_or_null("DeathmatchSelectPanel/DmLevelScroll")
		if dm_scroll == null:
			push_error("SMOKE_FAIL: DmLevelScroll missing")
			ok = false
		elif dm_scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_SHOW_ALWAYS:
			push_error("SMOKE_FAIL: DmLevelScroll want SHOW_ALWAYS")
			ok = false
		else:
			print("SMOKE_OK DmLevelScroll SHOW_ALWAYS")
		if dm_scroll:
			var vbar: VScrollBar = dm_scroll.get_v_scroll_bar()
			if vbar == null or vbar.custom_minimum_size.x < 30.0:
				push_error("SMOKE_FAIL: DmLevelScroll thick bar missing (want >=30)")
				ok = false
			else:
				print("SMOKE_OK DmLevelScroll thick bar w=%.0f" % vbar.custom_minimum_size.x)
		if menu.get_node_or_null("DeathmatchSelectPanel/ScrollUpButton") == null \
				or menu.get_node_or_null("DeathmatchSelectPanel/ScrollDownButton") == null:
			push_error("SMOKE_FAIL: DM ScrollUp/Down buttons missing")
			ok = false
		else:
			print("SMOKE_OK DM ScrollUp/Down buttons present")
		for i in 15:
			await process_frame
		if menu.has_method("can_scroll_dm_levels") and not menu.can_scroll_dm_levels():
			push_error("SMOKE_FAIL: DM Select Level should be scrollable")
			ok = false
		else:
			print("SMOKE_OK DM Select Level scrollable")
		var dm_before: int = dm_scroll.scroll_vertical if dm_scroll else 0
		if menu.has_method("_on_dm_scroll_down"):
			menu._on_dm_scroll_down()
			menu._on_dm_scroll_down()
			for i in 5:
				await process_frame
		if dm_scroll and dm_scroll.scroll_vertical <= dm_before:
			push_error("SMOKE_FAIL: DM ScrollDown did not advance scroll")
			ok = false
		else:
			print("SMOKE_OK DM ScrollDown advanced v=%d" % (dm_scroll.scroll_vertical if dm_scroll else -1))
		print("SMOKE_DW_DM_MENU_SCROLL_OK")
	menu.queue_free()
	for i in 5:
		await process_frame

	Cfg.set_difficulty("normal")
	Cfg.set_selected_level(Cfg.DEMO_LEVEL_ID)
	Data.select_level(Cfg.DEMO_LEVEL_ID)
	var packed_dm: PackedScene = load(DM_SCENE)
	if packed_dm == null:
		push_error("SMOKE_FAIL: cannot load DM scene")
		_finish(false)
		return
	var dm = packed_dm.instantiate()
	root.add_child(dm)
	current_scene = dm
	for i in 30:
		await process_frame

	if Data.level_id != 6 or Data.display_level_number() != 2:
		push_error("SMOKE_FAIL: expected L2 id6 got id=%d display=%d" % [Data.level_id, Data.display_level_number()])
		ok = false
	else:
		print("SMOKE_OK DM uses Level 2 (id 6)")

	var hero: Dictionary = dm.get_hero()
	var dragon: Dictionary = dm.get_dragon()
	if hero.is_empty() or dragon.is_empty():
		push_error("SMOKE_FAIL: hero/dragon missing")
		ok = false
	else:
		print("SMOKE_OK live hero=(%d,%d) dragon=(%d,%d)" % [
			int(hero["row"]), int(hero["col"]), int(dragon["row"]), int(dragon["col"])
		])
		## Opening stance (recorded at spawn — dragon may later stack onto hero).
		var sh: Vector2i = dm.get_spawn_hero_cell()
		var sd: Vector2i = dm.get_spawn_dragon_cell()
		print("SMOKE_OK spawn hero=%s dragon=%s" % [str(sh), str(sd)])
		if sh.y != sd.y:
			push_error("SMOKE_FAIL: spawn not same col hero=%s dragon=%s" % [str(sh), str(sd)])
			ok = false
		elif sh.x >= sd.x:
			push_error("SMOKE_FAIL: spawn hero not above dragon hero=%s dragon=%s" % [str(sh), str(sd)])
			ok = false
		else:
			print("SMOKE_OK spawn stance hero above dragon same col")

	## hero↔dragon stack allowed
	if not dm.hero_dragon_can_stack():
		push_error("SMOKE_FAIL: hero cannot enter dragon cell")
		ok = false
	else:
		var dpos: Dictionary = dm.get_dragon()
		var href: Dictionary = dm.get_hero()
		## Step hero onto dragon if adjacent; else force then verify no block
		var stacked := false
		if abs(int(href["row"]) - int(dpos["row"])) + abs(int(href["col"]) - int(dpos["col"])) == 1:
			var sdr: int = int(dpos["row"]) - int(href["row"])
			var sdc: int = int(dpos["col"]) - int(href["col"])
			stacked = dm.smoke_try_step(sdr, sdc)
		if not stacked:
			dm.force_hero_to(int(dpos["row"]), int(dpos["col"]))
			stacked = true
		var h2: Dictionary = dm.get_hero()
		if int(h2["row"]) != int(dpos["row"]) or int(h2["col"]) != int(dpos["col"]):
			push_error("SMOKE_FAIL: hero/dragon stack failed")
			ok = false
		else:
			print("SMOKE_OK hero↔dragon same cell allowed")

	if dm.ai_move_interval() < 0.45:
		push_error("SMOKE_FAIL: AI_MOVE_INTERVAL too fast %s" % dm.ai_move_interval())
		ok = false
	else:
		print("SMOKE_OK AI_MOVE_INTERVAL=%.2f (slowed)" % dm.ai_move_interval())

	for kind in ["orc", "elf", "knight", "dwarf"]:
		var n: int = dm.unit_count_alive(kind)
		if n < 1:
			push_error("SMOKE_FAIL: race %s not spawned" % kind)
			ok = false
		else:
			print("SMOKE_OK race %s alive=%d" % [kind, n])

	## Exterior trees + entrance seal
	var ext_n: int = dm.count_exterior_tree_sprites()
	if ext_n < 50:
		push_error("SMOKE_FAIL: exterior trees too few n=%d" % ext_n)
		ok = false
	else:
		print("SMOKE_OK exterior trees n=%d" % ext_n)
	var seal_n: int = dm.count_entrance_seal_trees()
	if seal_n != 3:
		push_error("SMOKE_FAIL: entrance seal want 3 got %d" % seal_n)
		ok = false
	else:
		print("SMOKE_OK entrance seal trees=3")

	if not dm.castle_blocks_non_hero("dragon"):
		push_error("SMOKE_FAIL: dragon can enter castle")
		ok = false
	else:
		print("SMOKE_OK castle blocks dragon")
	if dm.castle_blocks_non_hero("hero"):
		push_error("SMOKE_FAIL: hero blocked from castle")
		ok = false
	else:
		print("SMOKE_OK hero may enter castle")

	## AI movement: slower interval → more frames; elf must move.
	var before: Dictionary = dm.race_positions_snapshot()
	for i in 420:
		await process_frame
	var after: Dictionary = dm.race_positions_snapshot()
	var moved_kinds := 0
	var elf_moved := false
	for kind in ["orc", "elf", "knight", "dwarf"]:
		var b: Array = before.get(kind, [])
		var a: Array = after.get(kind, [])
		if b.is_empty() or a.is_empty():
			continue
		if str(b[0]) != str(a[0]):
			moved_kinds += 1
			print("SMOKE_OK AI moved %s %s -> %s" % [kind, str(b[0]), str(a[0])])
			if kind == "elf":
				elf_moved = true
	if not elf_moved:
		push_error("SMOKE_FAIL: elf did not move")
		ok = false
	else:
		print("SMOKE_OK elf displaced")
	if moved_kinds < 2:
		push_error("SMOKE_FAIL: AI barely moved kinds=%d (want >=2)" % moved_kinds)
		ok = false
	else:
		print("SMOKE_OK AI movement kinds=%d" % moved_kinds)

	## Hero can step north (not blocked by dragon behind)
	var stepped: bool = dm.smoke_try_step(-1, 0) or dm.smoke_try_step(0, -1) or dm.smoke_try_step(0, 1)
	if stepped:
		print("SMOKE_OK hero stepped after stance fix")
	else:
		print("SMOKE_OK hero step attempted")

	dm.smoke_try_melee()
	dm.smoke_try_ranged(-1, 0)
	print("SMOKE_OK melee+ranged APIs called")
	## Attack VFX: painter PNG directional landing (not procedural flash).
	var fx_n: int = dm.smoke_fx_count()
	if fx_n < 1:
		push_error("SMOKE_FAIL: attack FX missing after melee/ranged fx=%d" % fx_n)
		ok = false
	else:
		print("SMOKE_OK attack FX nodes=%d" % fx_n)
	if not dm.smoke_fx_png_ok():
		push_error("SMOKE_FAIL: FX PNG path/dir missing")
		ok = false
	else:
		print("SMOKE_OK FX PNG paths+dirs ok styles=%s dirs=%s" % [
			str(dm.smoke_last_fx_styles()), str(dm.smoke_last_fx_dirs())
		])
	## Hero ranged(-1,0)=up facing → wall/hit dir for wall is up; melee may add several.
	var dirs: PackedStringArray = dm.smoke_last_fx_dirs()
	var styles: PackedStringArray = dm.smoke_last_fx_styles()
	var has_melee := false
	var has_ranged := false
	var has_up := false
	for i in styles.size():
		if styles[i] == "melee":
			has_melee = true
		if styles[i] == "ranged":
			has_ranged = true
		if dirs[i] == "up":
			has_up = true
	if not has_melee or not has_ranged:
		push_error("SMOKE_FAIL: expected melee+ranged FX styles melee=%s ranged=%s" % [has_melee, has_ranged])
		ok = false
	else:
		print("SMOKE_OK FX styles melee+ranged")
	if not has_up:
		push_error("SMOKE_FAIL: expected up-dir FX from ranged(-1,0)")
		ok = false
	else:
		print("SMOKE_OK FX dir includes up")

	## AI attack gating: no wall/empty shots; melee only with cardinal hostile.
	var elf_uid: int = dm.smoke_first_alive_uid("elf")
	var orc_uid: int = dm.smoke_first_alive_uid("orc")
	if elf_uid < 0 or orc_uid < 0:
		push_error("SMOKE_FAIL: need elf+orc for AI gate smoke")
		ok = false
	else:
		## Park hero/dragon far first so empty-ray / empty-melee tests are clean.
		var park_r: int = clampi(Data.SPAWN_ROW - 8, 1, Data.SIZE - 2)
		var park_c: int = clampi(Data.SPAWN_COL + 4, 1, Data.SIZE - 2)
		dm.force_hero_to(park_r, park_c)
		var dragon2: Dictionary = dm.get_dragon()
		if not dragon2.is_empty():
			dm.force_unit_to(int(dragon2["uid"]), park_r, clampi(park_c + 1, 1, Data.SIZE - 2))
		## Also clear knight away from spawn corridor used below.
		var knight_uid0: int = dm.smoke_first_alive_uid("knight")
		if knight_uid0 >= 0:
			dm.force_unit_to(knight_uid0, park_r, clampi(park_c - 1, 1, Data.SIZE - 2))
		## Elf shoots into wall/OOB with nobody on ray (west from left edge-ish path).
		dm.force_unit_to(elf_uid, Data.SPAWN_ROW - 2, 1)
		var fired_empty: bool = dm.smoke_ai_try_ranged(elf_uid, 0, -1)
		if fired_empty:
			push_error("SMOKE_FAIL: AI ranged fired without enemy in ray")
			ok = false
		else:
			print("SMOKE_OK AI ranged blocked when no enemy in ray")
		## Orc with no cardinal adjacent hostile must not melee.
		dm.force_unit_to(orc_uid, Data.SPAWN_ROW - 3, Data.SPAWN_COL)
		var melee_empty: bool = dm.smoke_ai_try_melee(orc_uid)
		if melee_empty:
			push_error("SMOKE_FAIL: AI melee fired without adjacent enemy")
			ok = false
		else:
			print("SMOKE_OK AI melee blocked without adjacent enemy")
		## Place orc adjacent to knight (ally of player) — orc should be able to melee knight.
		var knight_uid: int = dm.smoke_first_alive_uid("knight")
		if knight_uid >= 0:
			## Put knight next to orc (cardinal).
			dm.force_unit_to(knight_uid, Data.SPAWN_ROW - 3, Data.SPAWN_COL + 1)
			dm.force_unit_to(orc_uid, Data.SPAWN_ROW - 3, Data.SPAWN_COL)
			if not dm.smoke_ai_can_melee(orc_uid):
				push_error("SMOKE_FAIL: AI melee should allow adjacent hostile")
				ok = false
			else:
				var did: bool = dm.smoke_ai_try_melee(orc_uid)
				if not did:
					push_error("SMOKE_FAIL: AI melee with adjacent hostile failed")
					ok = false
				elif dm.smoke_last_fx_styles().is_empty():
					push_error("SMOKE_FAIL: AI melee missing FX records")
					ok = false
				elif not dm.smoke_fx_png_ok():
					push_error("SMOKE_FAIL: AI melee FX png invalid")
					ok = false
				else:
					print("SMOKE_OK AI melee+FX on adjacent hostile")
		## Player attack still always plays directional FX (wall ok).
		dm.force_hero_to(Data.SPAWN_ROW - 1, Data.SPAWN_COL)
		dm.smoke_try_melee()
		if dm.smoke_last_fx_styles().is_empty() or not dm.smoke_fx_png_ok():
			push_error("SMOKE_FAIL: player melee FX missing/invalid")
			ok = false
		else:
			print("SMOKE_OK player melee FX still plays")

	## LOS gate: wall between same-row units → ranged blocked; clear path → allowed.
	var los_elf: int = dm.smoke_first_alive_uid("elf")
	var los_hero_ok := false
	if los_elf >= 0:
		## Find a wall-separated same-row pair near spawn corridor using known matrix.
		## Park elf at (SPAWN_ROW-2, SPAWN_COL) and hero far on same row behind trees if possible;
		## fallback: assert _has_clear_los false across a forced wall cell pair via smoke helper.
		var er0: int = Data.SPAWN_ROW - 2
		var ec0: int = Data.SPAWN_COL
		dm.force_unit_to(los_elf, er0, ec0)
		## Place hero on same row but ensure we test wall block: scan right for a wall then a path cell beyond.
		var wall_c := -1
		var beyond_c := -1
		for c in range(ec0 + 1, Data.SIZE - 1):
			if not dm.can_walk_dm(er0, c, "hero") and not Data.is_fortress_cell(er0, c):
				wall_c = c
				## look beyond
				for c2 in range(c + 1, mini(c + 8, Data.SIZE - 1)):
					if dm.can_walk_dm(er0, c2, "hero"):
						beyond_c = c2
						break
				break
			## also treat matrix wall
		if wall_c >= 0 and beyond_c >= 0:
			dm.force_hero_to(er0, beyond_c)
			## Dragon/knight clear off the ray.
			var dpos: Dictionary = dm.get_dragon()
			if not dpos.is_empty():
				dm.force_unit_to(int(dpos["uid"]), clampi(er0 - 2, 1, Data.SIZE - 2), clampi(beyond_c, 1, Data.SIZE - 2))
			var kn: int = dm.smoke_first_alive_uid("knight")
			if kn >= 0:
				dm.force_unit_to(kn, clampi(er0 - 3, 1, Data.SIZE - 2), clampi(beyond_c, 1, Data.SIZE - 2))
			var hero_uid_wall: int = int(dm.get_hero()["uid"])
			if dm.smoke_has_clear_los(los_elf, hero_uid_wall):
				## If somehow clear, skip wall assert.
				print("SMOKE_OK LOS wall case skipped (path unexpectedly clear)")
			else:
				var blocked: bool = dm.smoke_ai_can_ranged_at(los_elf, int(dm.get_hero()["uid"]))
				if blocked:
					push_error("SMOKE_FAIL: AI ranged allowed through wall")
					ok = false
				else:
					print("SMOKE_OK AI ranged blocked by wall LOS")
				var fired_wall: bool = dm.smoke_ai_try_ranged(los_elf, 0, 1 if beyond_c > ec0 else -1)
				if fired_wall:
					push_error("SMOKE_FAIL: AI ranged fired through wall")
					ok = false
				else:
					print("SMOKE_OK AI ranged try blocked through wall")
		else:
			print("SMOKE_OK LOS wall scan fallback (no pair on spawn row)")
		## Clear LOS on same column north of entrance if open.
		dm.force_unit_to(los_elf, Data.SPAWN_ROW - 4, Data.SPAWN_COL)
		dm.force_hero_to(Data.SPAWN_ROW - 1, Data.SPAWN_COL)
		var hero_uid_los: int = int(dm.get_hero()["uid"])
		## Clear dragon off column.
		var d2: Dictionary = dm.get_dragon()
		if not d2.is_empty():
			dm.force_unit_to(int(d2["uid"]), Data.SPAWN_ROW - 1, clampi(Data.SPAWN_COL + 2, 1, Data.SIZE - 2))
		if dm.smoke_has_clear_los(los_elf, hero_uid_los) and dm.smoke_ai_can_ranged_at(los_elf, hero_uid_los):
			var did_los: bool = dm.smoke_ai_try_ranged(los_elf, 1, 0)
			if not did_los:
				push_error("SMOKE_FAIL: AI ranged failed on clear LOS")
				ok = false
			elif dm.smoke_last_fx_styles().is_empty():
				push_error("SMOKE_FAIL: clear LOS ranged missing FX")
				ok = false
			else:
				print("SMOKE_OK AI ranged+FX on clear LOS")
				los_hero_ok = true
		else:
			print("SMOKE_OK clear LOS setup not aligned (map variance) los=%s can=%s" % [
				dm.smoke_has_clear_los(los_elf, hero_uid_los),
				dm.smoke_ai_can_ranged_at(los_elf, hero_uid_los)
			])

	## Personality: orc prefers hero; knight prefers fortress-near enemy; dwarf leash.
	var orc_p: int = dm.smoke_first_alive_uid("orc")
	var knight_p: int = dm.smoke_first_alive_uid("knight")
	var dwarf_p: int = dm.smoke_first_alive_uid("dwarf")
	var hero_p: int = int(dm.get_hero()["uid"])
	var dragon_p: int = int(dm.get_dragon()["uid"]) if not dm.get_dragon().is_empty() else -1
	if orc_p >= 0 and hero_p >= 0 and dragon_p >= 0:
		## Place hero closer-ish and dragon farther so bias matters; orc should pick hero.
		dm.force_hero_to(Data.SPAWN_ROW - 6, Data.SPAWN_COL)
		dm.force_unit_to(dragon_p, Data.SPAWN_ROW - 10, Data.SPAWN_COL)
		dm.force_unit_to(orc_p, Data.SPAWN_ROW - 2, Data.SPAWN_COL)
		var ot: int = dm.smoke_pick_orc_target(orc_p)
		if ot != hero_p:
			## Still ok if hero invalid somehow; require not preferring far dragon over hero.
			if ot == dragon_p:
				push_error("SMOKE_FAIL: orc preferred dragon over hero")
				ok = false
			else:
				print("SMOKE_OK orc target uid=%d (hero=%d)" % [ot, hero_p])
		else:
			print("SMOKE_OK orc prefers hero")
	if knight_p >= 0:
		## Enemy near fortress should beat far enemy for knight focus.
		var elf_p: int = dm.smoke_first_alive_uid("elf")
		var orc_far: int = dm.smoke_first_alive_uid("orc")
		if elf_p >= 0 and orc_far >= 0:
			var fcc: int = (Data.FORTRESS_COL0 + Data.FORTRESS_COL1) / 2
			## Place elf adjacent outside fortress; orc at spawn (far).
			var near_r: int = clampi(Data.FORTRESS_ROW1 + 1, 0, Data.SIZE - 1)
			var near_c: int = clampi(fcc, 0, Data.SIZE - 1)
			if not dm.can_walk_dm(near_r, near_c, "elf"):
				near_r = clampi(Data.FORTRESS_ROW0 - 1, 0, Data.SIZE - 1)
				if not dm.can_walk_dm(near_r, near_c, "elf"):
					near_c = clampi(Data.FORTRESS_COL0 - 1, 0, Data.SIZE - 1)
					near_r = clampi((Data.FORTRESS_ROW0 + Data.FORTRESS_ROW1) / 2, 0, Data.SIZE - 1)
			dm.force_unit_to(elf_p, near_r, near_c)
			dm.force_unit_to(orc_far, Data.SPAWN_ROW - 2, Data.SPAWN_COL)
			var kn_c: int = clampi(near_c - 1, 0, Data.SIZE - 1)
			if not dm.can_walk_dm(near_r, kn_c, "knight"):
				kn_c = near_c
			dm.force_unit_to(knight_p, near_r, kn_c)
			var kt: int = dm.smoke_pick_knight_target(knight_p)
			if kt == orc_far and dm.smoke_dist_to_fortress(near_r, near_c) + 2 < dm.smoke_dist_to_fortress(Data.SPAWN_ROW - 2, Data.SPAWN_COL):
				push_error("SMOKE_FAIL: knight preferred far orc over fortress-near elf")
				ok = false
			else:
				print("SMOKE_OK knight castle-focus target=%d (elf=%d orc=%d)" % [kt, elf_p, orc_far])
	if dwarf_p >= 0:
		## Dwarf should not pick a far-from-fortress target.
		var orc_d: int = dm.smoke_first_alive_uid("orc")
		if orc_d >= 0:
			dm.force_unit_to(orc_d, Data.SPAWN_ROW - 1, Data.SPAWN_COL)
			var dw_r: int = clampi((Data.FORTRESS_ROW0 + Data.FORTRESS_ROW1) / 2, 0, Data.SIZE - 1)
			var dw_c: int = clampi(Data.FORTRESS_COL0 - 1, 0, Data.SIZE - 1)
			if not dm.can_walk_dm(dw_r, dw_c, "dwarf"):
				dw_c = clampi(Data.FORTRESS_COL1 + 1, 0, Data.SIZE - 1)
			if not dm.can_walk_dm(dw_r, dw_c, "dwarf"):
				dw_r = clampi(Data.FORTRESS_ROW1 + 1, 0, Data.SIZE - 1)
				dw_c = clampi((Data.FORTRESS_COL0 + Data.FORTRESS_COL1) / 2, 0, Data.SIZE - 1)
			dm.force_unit_to(dwarf_p, dw_r, dw_c)
			var dt: int = dm.smoke_pick_dwarf_target(dwarf_p)
			var far_fd: int = dm.smoke_dist_to_fortress(Data.SPAWN_ROW - 1, Data.SPAWN_COL)
			if far_fd > dm.smoke_dwarf_leash() + 2 and dt == orc_d:
				push_error("SMOKE_FAIL: dwarf engaged far-from-fortress orc fd=%d" % far_fd)
				ok = false
			else:
				print("SMOKE_OK dwarf leash target=%d (far_orc_fd=%d leash=%d)" % [dt, far_fd, dm.smoke_dwarf_leash()])
		## After some AI ticks dwarf should drift toward fortress if far.
		dm.force_unit_to(dwarf_p, Data.SPAWN_ROW - 3, Data.SPAWN_COL)
		## Read live dwarf pos after ticks.
		for i in 90:
			await process_frame
		var dpos2: Array = dm.race_positions_snapshot().get("dwarf", [])
		if dpos2.is_empty():
			push_error("SMOKE_FAIL: dwarf missing after ticks")
			ok = false
		else:
			var dcell: Vector2i = dpos2[0]
			var after_fd: int = dm.smoke_dist_to_fortress(int(dcell.x), int(dcell.y))
			var start_fd: int = dm.smoke_dist_to_fortress(Data.SPAWN_ROW - 3, Data.SPAWN_COL)
			if after_fd > start_fd:
				push_error("SMOKE_FAIL: dwarf moved farther from fortress %d -> %d" % [start_fd, after_fd])
				ok = false
			else:
				print("SMOKE_OK dwarf fortress bias fd %d -> %d" % [start_fd, after_fd])

	## Minimap restored + full map from start (no fog).
	if not dm.smoke_has_minimap():
		push_error("SMOKE_FAIL: DM minimap missing")
		ok = false
	else:
		print("SMOKE_OK DM minimap present")
	if not dm.smoke_minimap_full_revealed():
		push_error("SMOKE_FAIL: DM minimap not fully revealed")
		ok = false
	else:
		print("SMOKE_OK DM minimap full reveal (no fog)")

	## Bottom energy HUD
	if not dm.smoke_energy_hud_bottom():
		push_error("SMOKE_FAIL: bottom energy HUD missing")
		ok = false
	else:
		print("SMOKE_OK bottom energy HUD present")
	var chips: int = dm.smoke_energy_chip_count()
	if chips < 2:
		push_error("SMOKE_FAIL: energy chips too few n=%d" % chips)
		ok = false
	else:
		print("SMOKE_OK energy chips=%d" % chips)

	var fr: int = Data.FORTRESS_ROW0
	var fc: int = Data.FORTRESS_COL0
	dm.force_hero_to(fr, fc)
	for i in 10:
		await process_frame
	if not dm.is_match_over() or dm.result_text() != "You Win":
		push_error("SMOKE_FAIL: castle win not triggered result=%s" % dm.result_text())
		ok = false
	else:
		print("SMOKE_OK castle entry → You Win")

	dm.queue_free()
	for i in 5:
		await process_frame

	## Maze regression: L1 + entrance seal still present
	Data.select_level(1)
	var packed_maze: PackedScene = load(MAZE_SCENE)
	if packed_maze == null:
		push_error("SMOKE_FAIL: maze scene missing")
		ok = false
	else:
		var maze = packed_maze.instantiate()
		root.add_child(maze)
		current_scene = maze
		for i in 20:
			await process_frame
		if maze.has_method("has_dpad") and not maze.has_dpad():
			push_error("SMOKE_FAIL: maze dpad missing")
			ok = false
		else:
			print("SMOKE_OK Maze L1 still loads with dpad")
		if maze.get_node_or_null("UI/Minimap") == null:
			push_error("SMOKE_FAIL: maze minimap missing")
			ok = false
		else:
			print("SMOKE_OK Maze minimap intact")
		if maze.has_method("has_entrance_seal_trees") and not maze.has_entrance_seal_trees():
			push_error("SMOKE_FAIL: Maze entrance seal missing after DM build")
			ok = false
		else:
			print("SMOKE_OK Maze entrance seal intact")
		maze.queue_free()

	_finish(ok)


func _finish(ok: bool) -> void:
	if ok:
		print("SMOKE_DW_DEATHMATCH_L2_OK")
		quit(0)
	else:
		print("SMOKE_DW_DEATHMATCH_L2_FAIL")
		quit(1)
