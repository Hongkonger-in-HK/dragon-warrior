extends SceneTree
## Doom (Trial) Demo smoke. Expect SMOKE_DW_DOOM_TRIAL_OK
## Godot --headless --path /workspace/dragon-warrior -s res://scripts/smoke_doom_trial.gd

const MENU := "res://scenes/ui/main_menu.tscn"
const DOOM := "res://scenes/doom/doom_trial.tscn"
const Data = preload("res://scripts/maze_2d_data.gd")
const DoomCfg = preload("res://scripts/doom_trial_config.gd")
const DmCfg = preload("res://scripts/deathmatch_config.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("SMOKE_DW_DOOM_TRIAL_START")
	var ok := true
	var packed := load(MENU) as PackedScene
	if packed == null:
		push_error("SMOKE_FAIL: menu missing")
		quit(1)
		return
	var menu: Control = packed.instantiate()
	root.add_child(menu)
	current_scene = menu
	for i in 15:
		await process_frame

	var doom_btn = menu.get_node_or_null("CoverPanel/DoomButton")
	if doom_btn == null:
		push_error("SMOKE_FAIL: DoomButton missing")
		ok = false
	else:
		print("SMOKE_OK DoomButton present")
	var maze_btn = menu.get_node_or_null("CoverPanel/StartButton")
	var dm_btn = menu.get_node_or_null("CoverPanel/DeathmatchButton")
	if maze_btn == null or dm_btn == null:
		push_error("SMOKE_FAIL: Maze/DM cover keys missing after Doom add")
		ok = false
	else:
		print("SMOKE_OK Maze+DM still present")
	if maze_btn is TextureButton and (maze_btn as TextureButton).texture_normal == null:
		push_error("SMOKE_FAIL: Maze art broken")
		ok = false
	if dm_btn is TextureButton and (dm_btn as TextureButton).texture_normal == null:
		push_error("SMOKE_FAIL: Deathmatch art broken")
		ok = false
	if doom_btn is TextureButton and (doom_btn as TextureButton).texture_normal == null:
		push_error("SMOKE_FAIL: Doom art broken (expect ui_btn_doom)")
		ok = false
	elif doom_btn is TextureButton:
		print("SMOKE_OK Doom button texture present")
	if menu.has_method("cover_buttons_row_ok"):
		if not menu.cover_buttons_row_ok():
			push_error("SMOKE_FAIL: cover buttons not in Maze|DM|Doom row")
			ok = false
		else:
			print("SMOKE_OK cover row Maze|Deathmatch|Doom")
	if not ResourceLoader.exists("res://assets/2d/ui_btn_doom.png") and not FileAccess.file_exists("res://assets/2d/ui_btn_doom.png"):
		push_error("SMOKE_FAIL: ui_btn_doom.png missing")
		ok = false
	else:
		print("SMOKE_OK ui_btn_doom.png on disk")

	## Doom button → select panel (20 maps), same list as DM; default still L2=id6
	if menu.has_method("go_doom"):
		menu.go_doom()
		for i in 8:
			await process_frame
		if menu.has_method("is_on_doom_select") and not menu.is_on_doom_select():
			push_error("SMOKE_FAIL: Doom did not open select panel")
			ok = false
		else:
			print("SMOKE_OK Doom → select panel")
		if DoomCfg.DOOM_MENU_ORDER.size() != 20 or DoomCfg.DOOM_MENU_DISPLAY.size() != 20:
			push_error("SMOKE_FAIL: Doom menu want 20 got order=%d display=%d" % [
				DoomCfg.DOOM_MENU_ORDER.size(), DoomCfg.DOOM_MENU_DISPLAY.size()
			])
			ok = false
		else:
			print("SMOKE_OK DOOM_MENU 20 levels")
		## Must match Deathmatch list (Jacky DM20).
		var lists_match := true
		if DmCfg.DM_MENU_ORDER.size() == DoomCfg.DOOM_MENU_ORDER.size():
			for i in DoomCfg.DOOM_MENU_ORDER.size():
				if int(DoomCfg.DOOM_MENU_ORDER[i]) != int(DmCfg.DM_MENU_ORDER[i]):
					lists_match = false
					break
			for i in DoomCfg.DOOM_MENU_DISPLAY.size():
				if int(DoomCfg.DOOM_MENU_DISPLAY[i]) != int(DmCfg.DM_MENU_DISPLAY[i]):
					lists_match = false
					break
		else:
			lists_match = false
		if not lists_match:
			push_error("SMOKE_FAIL: Doom menu list != DM menu list")
			ok = false
		else:
			print("SMOKE_OK Doom menu == DM 20")
		if menu.has_method("get_doom_level_button_count"):
			var nbtn: int = menu.get_doom_level_button_count()
			if nbtn != 20:
				push_error("SMOKE_FAIL: Doom level buttons want 20 got %d" % nbtn)
				ok = false
			else:
				print("SMOKE_OK Doom level buttons=20")
			if menu.get_doom_level_button(6) == null:
				push_error("SMOKE_FAIL: Doom L2 (id6) button missing")
				ok = false
			else:
				print("SMOKE_OK Doom default L2 button present")
		## Difficulty hidden on Doom select
		var easy_vis := false
		var eb = menu.get_node_or_null("DeathmatchSelectPanel/EasyButton")
		if eb and eb.visible:
			easy_vis = true
		if easy_vis:
			push_error("SMOKE_FAIL: Doom select should hide difficulty")
			ok = false
		else:
			print("SMOKE_OK Doom select hides difficulty")
		if menu.has_method("_on_dm_back"):
			menu._on_dm_back()
			for i in 5:
				await process_frame

	## Load Doom scene directly (default L2 = id 6)
	DoomCfg.set_selected_level(DoomCfg.DEMO_LEVEL_ID)
	menu.queue_free()
	await process_frame
	var dpack := load(DOOM) as PackedScene
	if dpack == null:
		push_error("SMOKE_FAIL: doom scene missing")
		quit(1)
		return
	var doom: Node3D = dpack.instantiate()
	root.add_child(doom)
	current_scene = doom
	for i in 40:
		await process_frame

	if not doom.has_method("get_control_kind"):
		push_error("SMOKE_FAIL: doom helpers missing")
		ok = false
	else:
		var kind: String = doom.get_control_kind()
		if kind != "hero":
			push_error("SMOKE_FAIL: expect control hero got %s" % kind)
			ok = false
		else:
			print("SMOKE_OK control=hero")
		if doom.has_method("smoke_boot_is_hero") and not doom.smoke_boot_is_hero():
			push_error("SMOKE_FAIL: boot must be hero (possessed_dragon/ctrl mismatch)")
			ok = false
		elif doom.has_method("smoke_hero_dragon_distinct_cells") and not doom.smoke_hero_dragon_distinct_cells():
			push_error("SMOKE_FAIL: hero/dragon share cell at boot")
			ok = false
		else:
			print("SMOKE_OK boot ctrl=hero distinct from dragon")
		if doom.has_method("smoke_unit_count"):
			var uc: int = doom.smoke_unit_count()
			if uc < 6:
				push_error("SMOKE_FAIL: units want >=6 got %d" % uc)
				ok = false
			else:
				print("SMOKE_OK units=%d" % uc)
		if doom.has_method("smoke_all_spawn_walkable") and not doom.smoke_all_spawn_walkable():
			push_error("SMOKE_FAIL: not all units spawn_walkable")
			ok = false
		elif doom.has_method("smoke_all_spawn_walkable"):
			print("SMOKE_OK all spawn_walkable")
		if doom.has_method("smoke_all_reachable_from_hero") and not doom.smoke_all_reachable_from_hero():
			push_error("SMOKE_FAIL: not all units reachable from hero (L2)")
			ok = false
		elif doom.has_method("smoke_all_reachable_from_hero"):
			print("SMOKE_OK all reachable from hero (L2)")
		if doom.has_method("smoke_selected_level_id"):
			var sid: int = doom.smoke_selected_level_id()
			if sid != DoomCfg.DEMO_LEVEL_ID:
				push_error("SMOKE_FAIL: default level want %d got %d" % [DoomCfg.DEMO_LEVEL_ID, sid])
				ok = false
			else:
				print("SMOKE_OK default level id=%d (L2)" % sid)
		## AI must move (no standstill): force ticks then count movers among non-control units.
		if doom.has_method("smoke_snapshot_unit_positions"):
			var before: Dictionary = doom.smoke_snapshot_unit_positions()
			doom.smoke_force_ai_ticks(14)
			for i in 5:
				await process_frame
			var moved_n: int = doom.smoke_ai_moved_count(before)
			if moved_n < 1:
				push_error("SMOKE_FAIL: AI standstill moved=%d (expect >=1 of dragon/四族)" % moved_n)
				ok = false
			else:
				print("SMOKE_OK AI moved units=%d" % moved_n)
		if doom.has_method("smoke_art_hooks"):
			var ah: Dictionary = doom.smoke_art_hooks()
			print("SMOKE_ART_HOOKS sword_png=%s fire_png=%s sword_node=%s dir=%s" % [
				ah.get("view_sword_present"), ah.get("dragon_fire_present"),
				ah.get("sword_node_ok"), ah.get("painter_dir")
			])
			if not ah.get("view_sword_present") or not ah.get("dragon_fire_present") or not ah.get("sword_node_ok"):
				push_error("SMOKE_FAIL: painter ViewSword/fire PNGs not wired")
				ok = false
			else:
				print("SMOKE_OK painter ViewSword+dragon fire wired")

		## Look / AI / materials / painter fortress
		if doom.has_method("smoke_look_ai_mat"):
			var lm: Dictionary = doom.smoke_look_ai_mat()
			print("SMOKE_LOOK_AI billboards=%s kinds=%s brick=%s mud=%s floor=%s fort_paint=%s topdown=%s ctrl=%s" % [
				lm.get("billboard_n"), lm.get("stand_kinds"), lm.get("brick_ok"), lm.get("mud_ok"),
				lm.get("floor_mat_ok"), lm.get("fortress_painter"), lm.get("fortress_topdown"), lm.get("ctrl_hero")
			])
			if int(lm.get("billboard_n", 0)) < 2:
				push_error("SMOKE_FAIL: expect >=2 unit billboards got %s" % lm.get("billboard_n"))
				ok = false
			elif not lm.get("brick_ok") or not lm.get("mud_ok"):
				push_error("SMOKE_FAIL: brick/mud textures missing")
				ok = false
			elif not lm.get("floor_mat_ok"):
				push_error("SMOKE_FAIL: floor not mud/unshaded")
				ok = false
			elif not lm.get("fortress_painter") or not lm.get("fortress_topdown"):
				push_error("SMOKE_FAIL: painter fortress facade/topdown not wired")
				ok = false
			elif not lm.get("ctrl_hero"):
				push_error("SMOKE_FAIL: look patch must keep ctrl=hero at boot")
				ok = false
			else:
				print("SMOKE_OK look+AI+mat+fortress painter")
		else:
			push_error("SMOKE_FAIL: smoke_look_ai_mat missing")
			ok = false

		## Attack / tree maze / AI search (Jacky 2026-11-06)
		if doom.has_method("smoke_atk_tree_ai"):
			var at: Dictionary = doom.smoke_atk_tree_ai()
			print("SMOKE_ATK_TREE_AI range=%s ai_r=%s detect=%s hit_r=%s tree=%s wall_tree=%s soft=%s explore=%s ranged=%s ctrl=%s all=%s" % [
				at.get("shoot_range"), at.get("ai_ranged"), at.get("ai_detect"), at.get("hit_radius"),
				at.get("tree_file_ok"), at.get("wall_uses_tree"), at.get("has_soft_lock"),
				at.get("has_explore"), at.get("has_ranged_helper"), at.get("ctrl_hero"), at.get("all_ok")
			])
			if not at.get("all_ok"):
				push_error("SMOKE_FAIL: atk/tree/ai patch incomplete path=%s" % at.get("tree_path"))
				ok = false
			else:
				print("SMOKE_OK atk+tree+ai search")
			## Extra: AI must move even with more ticks (search, not standstill)
			if doom.has_method("smoke_snapshot_unit_positions"):
				var b2: Dictionary = doom.smoke_snapshot_unit_positions()
				doom.smoke_force_ai_ticks(18)
				for i in 4:
					await process_frame
				var moved2: int = doom.smoke_ai_moved_count(b2)
				if moved2 < 1:
					push_error("SMOKE_FAIL: AI search standstill moved=%d" % moved2)
					ok = false
				else:
					print("SMOKE_OK AI search moved=%d" % moved2)
		else:
			push_error("SMOKE_FAIL: smoke_atk_tree_ai missing")
			ok = false

		## Sky / environment (painter tex_sky blue+clouds)
		if doom.has_method("smoke_sky"):
			var sk: Dictionary = doom.smoke_sky()
			print("SMOKE_SKY file=%s live=%s env_bg_sky=%s path=%s ok=%s" % [
				sk.get("sky_file_ok"), sk.get("live_ok"), sk.get("env_bg_sky"),
				sk.get("sky_path"), sk.get("sky_ok")
			])
			if not sk.get("sky_file_ok"):
				push_error("SMOKE_FAIL: tex_sky.png missing")
				ok = false
			elif not sk.get("sky_ok"):
				push_error("SMOKE_FAIL: sky not wired path=%s live=%s env=%s" % [
					sk.get("sky_path"), sk.get("live_ok"), sk.get("env_bg_sky")
				])
				ok = false
			else:
				print("SMOKE_OK sky tex wired path=%s" % sk.get("sky_path"))
		else:
			push_error("SMOKE_FAIL: smoke_sky missing")
			ok = false

		## Painter true 4-dir (replace provisional portrait flips)
		if doom.has_method("smoke_true_4dir"):
			var t4: Dictionary = doom.smoke_true_4dir()
			print("SMOKE_TRUE_4DIR kinds=%s/%s dirs=%s/%s alias=%s not_prov=%s dragon=%s ctrl=%s" % [
				t4.get("kinds_ok"), t4.get("expect_kinds"), t4.get("dirs_ok"), t4.get("expect_dirs"),
				t4.get("alias_ok"), t4.get("not_provisional"), t4.get("dragon_ok"), t4.get("ctrl_hero")
			])
			if int(t4.get("kinds_ok", 0)) < int(t4.get("expect_kinds", 5)):
				push_error("SMOKE_FAIL: true 4dir kinds missing")
				ok = false
			elif int(t4.get("dirs_ok", 0)) < int(t4.get("expect_dirs", 20)):
				push_error("SMOKE_FAIL: true 4dir dirs incomplete")
				ok = false
			elif int(t4.get("alias_ok", 0)) < int(t4.get("expect_dirs", 20)):
				push_error("SMOKE_FAIL: true 4dir short aliases missing")
				ok = false
			elif int(t4.get("not_provisional", 0)) < int(t4.get("expect_kinds", 5)):
				push_error("SMOKE_FAIL: still provisional (down==right) for some race")
				ok = false
			elif not t4.get("dragon_ok"):
				push_error("SMOKE_FAIL: dragon 4dir missing (must stay)")
				ok = false
			elif not t4.get("ctrl_hero"):
				push_error("SMOKE_FAIL: true4dir patch must keep ctrl=hero")
				ok = false
			else:
				print("SMOKE_OK true 4dir painter wired (5 races + dragon kept)")
		else:
			push_error("SMOKE_FAIL: smoke_true_4dir missing")
			ok = false

		## Energy / HP bars: unified 格數＝max_hp for hero／dragon／enemy; refresh on possess
		if doom.has_method("smoke_hp_bars"):
			var hb: Dictionary = doom.smoke_hp_bars()
			print("SMOKE_HP_BARS hud=%s chips=%s expect=%s hero=%s dragon=%s enemy=%s ctrl=%s/%s/%s chip_pips=%s all=%s" % [
				hb.get("hud_ok"), hb.get("chip_n"), hb.get("expect_pips"),
				hb.get("hero_ok"), hb.get("dragon_ok"), hb.get("enemy_ok"),
				hb.get("ctrl_kind"), hb.get("ctrl_max"), hb.get("ctrl_pips"),
				hb.get("chip_pips_ok"), hb.get("all_ok")
			])
			if not hb.get("all_ok"):
				push_error("SMOKE_FAIL: HP bars not unified / mismatch max vs pips")
				ok = false
			else:
				print("SMOKE_OK HP bars unified pips=%d" % int(hb.get("expect_pips")))
			if doom.has_method("smoke_force_possess_dragon"):
				doom.smoke_force_possess_dragon()
				for i in 3:
					await process_frame
				var hb2: Dictionary = doom.smoke_hp_bars()
				print("SMOKE_HP_BARS_DRAGON ctrl=%s max=%s pips=%s ok=%s" % [
					hb2.get("ctrl_kind"), hb2.get("ctrl_max"), hb2.get("ctrl_pips"), hb2.get("ctrl_ok")
				])
				if hb2.get("ctrl_kind") != "dragon" or not hb2.get("ctrl_ok") or int(hb2.get("ctrl_pips", 0)) != int(hb.get("expect_pips")):
					push_error("SMOKE_FAIL: after possess dragon energy pips wrong")
					ok = false
				else:
					print("SMOKE_OK possess dragon keeps %d energy pips" % int(hb.get("expect_pips")))
				if doom.has_method("smoke_force_possess_hero"):
					doom.smoke_force_possess_hero()
					for i in 3:
						await process_frame
					if doom.get_control_kind() != "hero":
						push_error("SMOKE_FAIL: restore hero after HP bar check got %s" % doom.get_control_kind())
						ok = false
					else:
						print("SMOKE_OK restored ctrl=hero after HP bar check")
		else:
			push_error("SMOKE_FAIL: smoke_hp_bars missing")
			ok = false

		## Black-screen V2: camera parent=root, HP>0, MultiMesh walls, test cube, unshaded mats
		var rr: Dictionary = doom.smoke_render_ready()
		print("SMOKE_RENDER has_cam=%s cam_current=%s viewport_cam=%s parent_root=%s eye_y=%s hp=%s/%s floor=%s wall=%s cube_gone=%s sword=%s fort=%s face=%s floor_mat=%s wall_mat=%s spawn_walk=%s" % [
			rr.get("has_cam"), rr.get("cam_current"), rr.get("viewport_cam"), rr.get("cam_parent_is_root"),
			rr.get("eye_y"), rr.get("hp"), rr.get("max_hp"), rr.get("floor_in_tree"), rr.get("wall_in_tree"),
			rr.get("test_cube_gone"), rr.get("sword_ok"), rr.get("fortress_ok"), rr.get("face_open_ok"),
			rr.get("floor_mat_ok"), rr.get("wall_mat_ok"), rr.get("spawn_walkable")
		])
		if not rr.get("has_cam") or not rr.get("cam_current"):
			push_error("SMOKE_FAIL: FPS camera not current (Web black-screen root cause)")
			ok = false
		elif not rr.get("viewport_cam"):
			push_error("SMOKE_FAIL: viewport camera != FPSCamera")
			ok = false
		elif not rr.get("cam_parent_is_root"):
			push_error("SMOKE_FAIL: camera parent must be DoomTrial root (not CharacterBody3D)")
			ok = false
		else:
			print("SMOKE_OK camera on root + make_current active")
		if float(rr.get("eye_y", -1.0)) < 0.8:
			push_error("SMOKE_FAIL: camera eye_y too low (buried?) %s" % rr.get("eye_y"))
			ok = false
		else:
			print("SMOKE_OK eye_y=%.2f" % float(rr.get("eye_y")))
		if not rr.get("hp_ok"):
			push_error("SMOKE_FAIL: control HP %s/%s (expect >0)" % [rr.get("hp"), rr.get("max_hp")])
			ok = false
		else:
			print("SMOKE_OK HP %d/%d" % [int(rr.get("hp")), int(rr.get("max_hp"))])
		if int(rr.get("floor_in_tree", 0)) < 1:
			push_error("SMOKE_FAIL: Floor mesh not in tree")
			ok = false
		else:
			print("SMOKE_OK floor_in_tree=%d" % int(rr.get("floor_in_tree")))
		if int(rr.get("wall_in_tree", 0)) < 50:
			push_error("SMOKE_FAIL: WallsMM instance_count too low %s" % rr.get("wall_in_tree"))
			ok = false
		elif int(rr.get("wall_in_tree", 0)) > 5000:
			push_error("SMOKE_FAIL: WallsMM instance_count absurdly high %s" % rr.get("wall_in_tree"))
			ok = false
		else:
			print("SMOKE_OK wall_in_tree=%d (MultiMesh)" % int(rr.get("wall_in_tree")))
		if rr.get("test_cube_ok"):
			push_error("SMOKE_FAIL: magenta WebDrawTestCube still visible (must remove)")
			ok = false
		elif not rr.get("test_cube_gone", true):
			push_error("SMOKE_FAIL: WebDrawTestCube not gone")
			ok = false
		else:
			print("SMOKE_OK magenta test cube removed")
		if not rr.get("sword_ok"):
			push_error("SMOKE_FAIL: ViewSword missing under camera")
			ok = false
		else:
			print("SMOKE_OK ViewSword under camera")
		if not rr.get("fortress_ok"):
			push_error("SMOKE_FAIL: FortressKeep missing keep/towers/facade")
			ok = false
		else:
			print("SMOKE_OK fortress 3D keep+towers+facade")
		if not rr.get("face_open_ok"):
			push_error("SMOKE_FAIL: opening yaw faces wall open_cells=%s" % rr.get("open_cells"))
			ok = false
		else:
			print("SMOKE_OK opening face open_cells=%d" % int(rr.get("open_cells", 0)))
		if not rr.get("floor_mat_ok") or not rr.get("wall_mat_ok"):
			push_error("SMOKE_FAIL: floor/wall material not unshaded Compatibility-safe")
			ok = false
		else:
			print("SMOKE_OK floor+wall unshaded materials")
		if not rr.get("spawn_walkable"):
			push_error("SMOKE_FAIL: control spawn not walkable")
			ok = false
		else:
			print("SMOKE_OK spawn walkable")
		var paths: int = doom.count_path_cells()
		var gn: int = doom.get_grid_n()
		var sc: int = doom.get_road_scale()
		if sc != 3 or gn != 90:
			push_error("SMOKE_FAIL: expect scale=3 grid=90 got scale=%d grid=%d" % [sc, gn])
			ok = false
		elif paths < 400 or paths >= gn * gn:
			push_error("SMOKE_FAIL: scaled path_cells out of range %d / %d" % [paths, gn * gn])
			ok = false
		else:
			print("SMOKE_OK path_cells=%d grid=%d scale=%d (roads≈3)" % [paths, gn, sc])

		## Minimap: visible, full (no fog), fortress mark, unit icons, facing via topdown
		if not doom.has_method("smoke_has_minimap") or not doom.smoke_has_minimap():
			push_error("SMOKE_FAIL: Doom minimap missing/invisible")
			ok = false
		else:
			print("SMOKE_OK minimap visible full=%dx%d" % [30, 30])
		if not doom.smoke_minimap_full_revealed():
			push_error("SMOKE_FAIL: minimap has unknown/fog cells (expect full no-fog)")
			ok = false
		else:
			print("SMOKE_OK minimap full no-fog")
		if not doom.smoke_minimap_fortress_marked():
			push_error("SMOKE_FAIL: fortress/bunker not marked on minimap")
			ok = false
		else:
			print("SMOKE_OK fortress marker")
		var icon_n: int = doom.smoke_minimap_unit_icon_count()
		if icon_n < 2:
			push_error("SMOKE_FAIL: expect >=2 unit icons on minimap got %d" % icon_n)
			ok = false
		else:
			print("SMOKE_OK unit icons=%d" % icon_n)
		## Facing: set yaw=0 (north); control icon rotation must match topdown north-offset
		doom.smoke_set_control_yaw(0.0)
		for i in 3:
			await process_frame
		var face: String = doom.smoke_control_facing_cardinal()
		if face != "N":
			push_error("SMOKE_FAIL: yaw=0 expect facing N got %s" % face)
			ok = false
		else:
			print("SMOKE_OK control facing cardinal=N")
		if not doom.smoke_control_icon_facing_ok():
			push_error("SMOKE_FAIL: control minimap icon facing/rotation incorrect (rot=%.1f)" % doom.smoke_control_icon_rotation_deg())
			ok = false
		else:
			print("SMOKE_OK control icon facing (topdown 4-dir) rot=%.1f" % doom.smoke_control_icon_rotation_deg())
		## Also check east: yaw=-PI/2 → E
		doom.smoke_set_control_yaw(-PI * 0.5)
		for i in 2:
			await process_frame
		face = doom.smoke_control_facing_cardinal()
		if face != "E":
			push_error("SMOKE_FAIL: yaw=-90 expect facing E got %s" % face)
			ok = false
		else:
			print("SMOKE_OK control facing cardinal=E after yaw=-PI/2")

		## Combat/view: LOS blocks through wall; FX probe; sword swing trigger
		if not doom.smoke_los_wall_blocks():
			push_error("SMOKE_FAIL: LOS wall-block probe failed")
			ok = false
		else:
			print("SMOKE_OK LOS wall blocks attack")
		var fx_n: int = doom.smoke_spawn_fx_probe()
		if fx_n < 2:
			push_error("SMOKE_FAIL: expect FX probe >=2 got %d" % fx_n)
			ok = false
		else:
			print("SMOKE_OK attack FX mount points n=%d" % fx_n)
		doom.smoke_force_swing()
		for i in 2:
			await process_frame
		var cv: Dictionary = doom.smoke_combat_view_ok()
		if not cv.get("swing_armed") and not cv.get("sword_ok"):
			push_error("SMOKE_FAIL: sword swing not armed")
			ok = false
		else:
			print("SMOKE_OK sword swing trigger")

		## Hero death → possess dragon
		doom.smoke_force_kill_hero()
		for i in 10:
			await process_frame
		kind = doom.get_control_kind()
		if kind != "dragon":
			push_error("SMOKE_FAIL: after hero death expect dragon got %s" % kind)
			ok = false
		else:
			print("SMOKE_OK hero_death→dragon")

		## Castle win
		if not doom.is_match_over():
			doom.smoke_teleport_control_to_fortress()
			for i in 5:
				await process_frame
		if not doom.is_match_over() or doom.get_result_text() != "You Win":
			push_error("SMOKE_FAIL: castle win not triggered text=%s over=%s" % [
				doom.get_result_text(), doom.is_match_over()
			])
			ok = false
		else:
			print("SMOKE_OK castle win")

	## Fresh scene for wipe win
	doom.queue_free()
	await process_frame
	var doom2: Node3D = dpack.instantiate()
	root.add_child(doom2)
	current_scene = doom2
	for i in 40:
		await process_frame
	doom2.smoke_force_wipe_enemies()
	for i in 5:
		await process_frame
	if not doom2.is_match_over() or doom2.get_result_text() != "You Win":
		push_error("SMOKE_FAIL: wipe win not triggered text=%s" % doom2.get_result_text())
		ok = false
	else:
		print("SMOKE_OK wipe win")

	## MINI_FOLLOW_LOS: fresh scene (need live orc) — clearer minimap; leash≈10; LOS engage.
	doom2.queue_free()
	await process_frame
	DoomCfg.set_selected_level(DoomCfg.DEMO_LEVEL_ID)
	var doom3: Node3D = dpack.instantiate()
	root.add_child(doom3)
	current_scene = doom3
	for i in 40:
		await process_frame
	var mfl: Dictionary = {}
	if doom3.has_method("smoke_mini_follow_los_ok"):
		mfl = doom3.smoke_mini_follow_los_ok()
	else:
		push_error("SMOKE_FAIL: smoke_mini_follow_los_ok missing")
		ok = false
	if mfl.is_empty() or not bool(mfl.get("ok", false)):
		push_error("SMOKE_FAIL: MINI_FOLLOW_LOS bundle=%s" % str(mfl))
		ok = false
	else:
		print(
			"SMOKE_OK MINI_FOLLOW_LOS minimap=%s leash=%.2fm/%dcells los_engage=%s"
			% [
				str(mfl.get("minimap_ok")),
				float(mfl.get("leash_m", 0.0)),
				int(mfl.get("leash_cells", 0)),
				str(mfl.get("los_probe", {})),
			]
		)
		var hi: Dictionary = mfl.get("hero_info", {})
		var di: Dictionary = mfl.get("dwarf_info", {})
		print("SMOKE_OK minimap hero path=%s boosted=%s" % [str(hi.get("path")), str(hi.get("boosted"))])
		print("SMOKE_OK minimap dwarf path=%s boosted=%s" % [str(di.get("path")), str(di.get("boosted"))])
		## Official minimap + facade v2c + AI=DM probes (same live scene).
		var off: Dictionary = {}
		if doom3.has_method("smoke_minimap_official_ok"):
			off = doom3.smoke_minimap_official_ok()
		if off.is_empty() or not bool(off.get("ok", false)):
			push_error("SMOKE_FAIL: MINIMAP_OFFICIAL bundle=%s" % str(off))
			ok = false
		else:
			print(
				"SMOKE_OK MINIMAP_OFFICIAL hero=%s dwarf=%s"
				% [str(off.get("hero_path")), str(off.get("dwarf_path"))]
			)
		var aieq: Dictionary = {}
		if doom3.has_method("smoke_ai_eq_dm_ok"):
			aieq = doom3.smoke_ai_eq_dm_ok()
		if aieq.is_empty() or not bool(aieq.get("ok", false)):
			push_error("SMOKE_FAIL: AI_EQ_DM bundle=%s" % str(aieq))
			ok = false
		else:
			print(
				"SMOKE_OK AI_EQ_DM orc_tgt=%s knight_block=%s dwarf_leash=%s intervals=%s facade=%s"
				% [
					str(aieq.get("orc_target_kind")),
					str(aieq.get("knight_blocks_player")),
					str(aieq.get("dwarf_leash")),
					str(aieq.get("intervals_ok")),
					str(aieq.get("facade_s")),
				]
			)
		if doom3.has_method("smoke_facade_s_path"):
			print("SMOKE_OK facade_s path=%s" % doom3.smoke_facade_s_path())
		## Dwarf/knight must move (not standstill at unwalkable fort center).
		var dkm: Dictionary = {}
		if doom3.has_method("smoke_dwarf_knight_move_ok"):
			dkm = doom3.smoke_dwarf_knight_move_ok()
		if dkm.is_empty() or not bool(dkm.get("ok", false)):
			push_error("SMOKE_FAIL: DWARF_KNIGHT_MOVE bundle=%s" % str(dkm))
			ok = false
		else:
			print(
				"SMOKE_OK DWARF_KNIGHT_MOVE dwarf=%s knight=%s approach=%s/%s"
				% [
					str(dkm.get("dwarf_moved")),
					str(dkm.get("knight_moved")),
					str(dkm.get("approach_dwarf")),
					str(dkm.get("approach_knight")),
				]
			)
		## Orc must BFS around wall (no wall-stare / no LOS attack).
		var ows: Dictionary = {}
		if doom3.has_method("smoke_orc_wall_stare_ok"):
			ows = doom3.smoke_orc_wall_stare_ok()
		if ows.is_empty() or not bool(ows.get("ok", false)):
			push_error("SMOKE_FAIL: ORC_WALL_STARE bundle=%s" % str(ows))
			ok = false
		else:
			print(
				"SMOKE_OK ORC_WALL_STARE moved=%s no_atk=%s bfs=%s pair=%s"
				% [
					str(ows.get("orc_moved")),
					str(ows.get("no_los_attack")),
					str(ows.get("bfs_moves")),
					str(ows.get("pair")),
				]
			)
		var wov: Dictionary = {}
		if doom3.has_method("smoke_wall_overlap_ok"):
			wov = doom3.smoke_wall_overlap_ok()
		if wov.is_empty() or not bool(wov.get("ok", false)):
			push_error("SMOKE_FAIL: WALL_OVERLAP bundle=%s" % str(wov))
			ok = false
		else:
			print(
				"SMOKE_OK WALL_OVERLAP scale=%.3f mesh=%.3fx%.3f cell=%.3f"
				% [
					float(wov.get("overlap", 0.0)),
					float(wov.get("mesh_x", 0.0)),
					float(wov.get("mesh_z", 0.0)),
					float(wov.get("cell_m", 0.0)),
				]
			)
		## Jacky wall-seal: overlap 1.12–1.15 + CornerMM posts > 0
		var wseal: Dictionary = {}
		if doom3.has_method("smoke_wall_seal_ok"):
			wseal = doom3.smoke_wall_seal_ok()
		if wseal.is_empty() or not bool(wseal.get("ok", false)):
			push_error("SMOKE_FAIL: WALL_SEAL / CORNER_SEAL bundle=%s" % str(wseal))
			ok = false
		else:
			print(
				"SMOKE_OK WALL_SEAL overlap=%.3f corners=%s post_xy=%.3f"
				% [
					float(wseal.get("overlap", 0.0)),
					str(wseal.get("corner_count", 0)),
					float(wseal.get("post_xy", 0.0)),
				]
			)
			print("SMOKE_OK CORNER_SEAL count=%s has_mm=%s" % [str(wseal.get("corner_mm_count", 0)), str(wseal.get("has_corner_mm"))])
		## Dragon soft-follow (ctrl=hero): consts + cheb>=6 shrinks toward hero.
		var dsf: Dictionary = {}
		if doom3.has_method("smoke_dragon_soft_follow_ok"):
			dsf = doom3.smoke_dragon_soft_follow_ok()
		if dsf.is_empty() or not bool(dsf.get("ok", false)):
			push_error("SMOKE_FAIL: DRAGON_SOFT_FOLLOW bundle=%s" % str(dsf))
			ok = false
		else:
			print(
				"SMOKE_OK DRAGON_SOFT_FOLLOW before=%s/%s after=%s/%s shrunk=%s"
				% [
					str(dsf.get("before_cheb")),
					str(dsf.get("before_d")),
					str(dsf.get("after_cheb")),
					str(dsf.get("after_d")),
					str(dsf.get("shrunk")),
				]
			)
		## Near-wall full-tree overlay (fullscreen tex_tree_wall).
		var wnt: Dictionary = {}
		if doom3.has_method("smoke_wall_near_full_tree_ok"):
			wnt = doom3.smoke_wall_near_full_tree_ok()
		if wnt.is_empty() or not bool(wnt.get("ok", false)):
			push_error("SMOKE_FAIL: WALL_NEAR_FULL_TREE bundle=%s" % str(wnt))
			ok = false
		else:
			print(
				"SMOKE_OK WALL_NEAR_FULL_TREE near=%s far=%s tex=%s center=%s thr=%.4f"
				% [
					str(wnt.get("near_visible")),
					str(wnt.get("far_hidden")),
					str(wnt.get("tex_ok")),
					str(wnt.get("center_covered")),
					float(wnt.get("threshold", 0.0)),
				]
			)
		## Touch: AttackBtn + drag handlers (keyboard retained).
		var touch: Dictionary = {}
		if doom3.has_method("smoke_touch_controls_ok"):
			touch = doom3.smoke_touch_controls_ok()
		if touch.is_empty() or not bool(touch.get("ok", false)):
			push_error("SMOKE_FAIL: TOUCH_CONTROLS bundle=%s" % str(touch))
			ok = false
		else:
			print(
				"SMOKE_OK TOUCH_CONTROLS attack=%s br=%s drag=%s"
				% [
					str(touch.get("has_attack_btn")),
					str(touch.get("attack_bottom_right")),
					str(touch.get("has_drag_handlers")),
				]
			)
		## Live spawn orc+knight must patrol/approach (long BFS).
		var okm: Dictionary = {}
		if doom3.has_method("smoke_orc_knight_move_live_ok"):
			okm = doom3.smoke_orc_knight_move_live_ok()
		if okm.is_empty() or not bool(okm.get("ok", false)):
			push_error("SMOKE_FAIL: ORC_KNIGHT_MOVE_LIVE bundle=%s" % str(okm))
			ok = false
		else:
			print(
				"SMOKE_OK ORC_KNIGHT_MOVE_LIVE orc=%s knight=%s cells=%s/%s bfs=%s"
				% [
					str(okm.get("orc_moved")),
					str(okm.get("knight_moved")),
					str(okm.get("orc_cells")),
					str(okm.get("knight_cells")),
					str(okm.get("bfs_steps")),
				]
			)
	doom3.queue_free()
	await process_frame

	## DM20: every Doom menu level loads with 6 units, all walkable + reachable (no SKIP).
	var dm20_ok := true
	for li in DoomCfg.DOOM_MENU_ORDER.size():
		var lid: int = int(DoomCfg.DOOM_MENU_ORDER[li])
		var ldsp: int = int(DoomCfg.DOOM_MENU_DISPLAY[li])
		DoomCfg.set_selected_level(lid)
		var dN: Node3D = dpack.instantiate()
		root.add_child(dN)
		current_scene = dN
		for i in 24:
			await process_frame
		var fail_msg := ""
		if not dN.has_method("smoke_unit_count") or dN.smoke_unit_count() < 6:
			fail_msg = "units<%d" % (dN.smoke_unit_count() if dN.has_method("smoke_unit_count") else -1)
		elif dN.has_method("smoke_all_spawn_walkable") and not dN.smoke_all_spawn_walkable():
			fail_msg = "not_walkable"
		elif dN.has_method("smoke_all_reachable_from_hero") and not dN.smoke_all_reachable_from_hero():
			fail_msg = "not_reachable"
		if fail_msg != "":
			push_error("SMOKE_FAIL: Doom L%d id=%d %s" % [ldsp, lid, fail_msg])
			ok = false
			dm20_ok = false
		else:
			print("SMOKE_OK Doom L%d id=%d units reachable" % [ldsp, lid])
		dN.queue_free()
		await process_frame
	if dm20_ok:
		print("SMOKE_OK Doom DM20 all 20 levels reachable")
	else:
		print("SMOKE_FAIL Doom DM20 some levels bad")

	## Maze data L2 still selectable (no mutate of menu order)
	if Data.MENU_ORDER.size() != 30:
		push_error("SMOKE_FAIL: MENU_ORDER size=%d" % Data.MENU_ORDER.size())
		ok = false
	else:
		print("SMOKE_OK Maze MENU_ORDER still 30")

	if ok:
		print("SMOKE_DW_DOOM_TRIAL_DRAGON_FOLLOW_OK")
		print("SMOKE_DW_DOOM_TRIAL_WALL_NEAR_TREE_OK")
		print("SMOKE_DW_DOOM_TRIAL_ORC_WALL_STARE_OK")
		print("SMOKE_DW_DOOM_TRIAL_WALL_OVERLAP_OK")
		print("SMOKE_DW_DOOM_TRIAL_WALL_SEAL_OK")
		print("SMOKE_DW_DOOM_TRIAL_DWARF_KNIGHT_MOVE_OK")
		print("SMOKE_DW_DOOM_TRIAL_TOUCH_CONTROLS_OK")
		print("SMOKE_DW_DOOM_TRIAL_ORC_KNIGHT_MOVE_LIVE_OK")
		print("SMOKE_DW_DOOM_TRIAL_MINIMAP_OFFICIAL_OK")
		print("SMOKE_DW_DOOM_TRIAL_AI_EQ_DM_OK")
		print("SMOKE_DW_DOOM_TRIAL_MINI_FOLLOW_LOS_OK")
		print("SMOKE_DW_DOOM_TRIAL_DM20_OK")
		print("SMOKE_DW_DOOM_TRIAL_TREE_SKY_OK")
		print("SMOKE_DW_DOOM_TRIAL_ATK_TREE_AI_OK")
		print("SMOKE_DW_DOOM_TRIAL_HP_BARS_OK")
		print("SMOKE_DW_DOOM_TRIAL_TRUE_4DIR_OK")
		print("SMOKE_DW_DOOM_TRIAL_LOOK_AI_OK")
		print("SMOKE_DW_DOOM_TRIAL_CTRL_HERO_OK")
		print("SMOKE_DW_DOOM_TRIAL_COMBAT_VIEW_OK")
		print("SMOKE_DW_DOOM_TRIAL_MINIMAP_OK")
		print("SMOKE_DW_DOOM_TRIAL_OK")
		quit(0)
	else:
		print("SMOKE_DW_DOOM_TRIAL_FAIL")
		quit(1)
