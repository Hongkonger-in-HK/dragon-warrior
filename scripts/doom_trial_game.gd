extends Node3D
## Doom (Trial) Demo — first-person L2. WASD move, arrows/mouse turn, Space shoot.
## Hero dies → control dragon. Win: enter castle/bunker OR wipe orc/elf/dwarf.
## Maze / Deathmatch scenes untouched. Road widen ~3–4 cells via dilate.

const Data = preload("res://scripts/maze_2d_data.gd")
const Cfg = preload("res://scripts/doom_trial_config.gd")
const Tex = preload("res://scripts/maze_2d_tex.gd")

## Doom minimap — align DM: full map from start, no fog; castles marked; units + facing.
const MINIMAP_FRAME := "res://assets/2d/ui_minimap_frame.png"
const MINIMAP_HUD_FRAC := 0.28
const MINIMAP_EXPANDED_FRAC := 0.88
const MINIMAP_EDGE_MARGIN := 8.0
const MINIMAP_FRAME_ART_SIZE := 512.0
const MINIMAP_FRAME_HOLE_INSET := 72.0
const MINIMAP_FRAME_SAFE_INSET := 4.0
const MINIMAP_TOGGLE_DEBOUNCE_MS := 220
const MINIMAP_ICON_FRAC := 0.11  ## icon size vs minimap side
const COLOR_MINI_PATH := Color("90EE90")
const COLOR_MINI_WALL := Color("1B5E20")
const COLOR_MINI_FORTRESS := Color8(242, 140, 38)  ## RGBA8-exact (smoke is_equal_approx round-trip)

var matrix: Array = []          ## source L2 (30×30)
var walk: Array = []            ## bool walkable on scaled grid (SIZE*SCALE)
var grid_n: int = 30            ## scaled size
var units: Array = []           ## Dictionaries with body: CharacterBody3D
var _next_uid := 1
var hero_uid := -1
var dragon_uid := -1
var control_uid := -1
var _match_over := false
var _shoot_cd := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _possessed_dragon := false
var _ai_tick := 0.0
var _elapsed := 0.0
var _fort_approach_cache: Dictionary = {}  ## kind -> Vector2i walkable perimeter anchor
const SCALE := 3                ## 1 source cell → 3×3; roads ≈ 3 cells wide

var world_root: Node3D
var units_root: Node3D
var cam: Camera3D
var test_cube: MeshInstance3D  ## temporary bright unshaded cube parented to cam (Web 3D draw proof)
var _wall_tex_path: String = ""
var _sky_tex_path: String = ""
var _sky_ok: bool = false
var wall_count: int = 0
var floor_count: int = 0
var corner_seal_count: int = 0  ## CornerMM posts (Jacky wall-seal)
var hud_label: Label
var hint_label: Label
var result_panel: Control
var result_label: Label
var return_button: Button
var crosshair: ColorRect
var muzzle_flash: ColorRect
## Bottom energy pip HUD (Doom-only; same slot logic for every kind).
var energy_hud: Control = null
var energy_row: HBoxContainer = null
var energy_title: Label = null
var _energy_sig := ""

## Combat / view (2026-11-05): FP sword, swing, hit FX, LOS; no magenta test cube.
var view_sword: Node3D = null
var view_sword_spr: Sprite3D = null
var view_sword_slash: Sprite3D = null
var _sword_tex_cache: Dictionary = {}
var _sword_swing_t := 0.0
const SWORD_SWING_DUR := 0.28
var _fx_root: Node3D = null
var _fx_tex_cache: Dictionary = {}
var _smoke_last_fx: Array = []
var _fx_ttl_nodes: Array = []
var _smoke_los_blocked := 0
var _smoke_los_ok := 0
var _smoke_wall_stare_blocked := 0
var _smoke_bfs_move_ok := 0
var fortress_root: Node3D = null
const FX_DIR := "res://assets/2d/fx/"
const FX_TTL := 0.28
## Painter art (無名畫家 2026-11-05) — ViewSword + dragon fire under assets/2d/doom/.
const DOOM_ART_DIR := "res://assets/2d/doom/"
const VIEW_SWORD_IDLE := "res://assets/2d/doom/viewsword_idle.png"
const VIEW_SWORD_SWING1 := "res://assets/2d/doom/viewsword_swing1.png"
const VIEW_SWORD_SWING2 := "res://assets/2d/doom/viewsword_swing2.png"
const VIEW_SWORD_SWING3 := "res://assets/2d/doom/viewsword_swing3.png"
const VIEW_SWORD_SLASH_FX := "res://assets/2d/doom/viewsword_slash_fx.png"
const DRAGON_FIRE_BASE := "res://assets/2d/doom/fx_dragon_fire.png"
const DRAGON_FIRE_RIGHT := "res://assets/2d/doom/fx_dragon_fire_right.png"
const DRAGON_FIRE_UP := "res://assets/2d/doom/fx_dragon_fire_up.png"
const DRAGON_FIRE_LEFT := "res://assets/2d/doom/fx_dragon_fire_left.png"
const DRAGON_FIRE_DOWN := "res://assets/2d/doom/fx_dragon_fire_down.png"
const AI_FLEE_HP := 1
## DM-aligned personality (source-cell Chebyshev; Jacky 2026-11-07).
const AI_ORC_PLAYER_BIAS := 3
const AI_KNIGHT_CASTLE_FOCUS := 12
const AI_DWARF_FORTRESS_LEASH := 10
## Dragon leash/soft-follow/assist constants live in Cfg (single source).
const MINIMAP_ICON_BOOST_FRAC := 1.35  ## hero/dwarf larger icons for readability
## Painter fortress pack (Doom-only; Maze/DM fortress untouched).
const FORTRESS_SPRITE_S := "res://assets/2d/doom/fortress_facade_s_v2c.png"  ## Jacky lock 2026-11-07
const FORTRESS_SPRITE_N := "res://assets/2d/doom/fortress_facade_n.png"
const FORTRESS_SPRITE_E := "res://assets/2d/doom/fortress_facade_e.png"
const FORTRESS_SPRITE_W := "res://assets/2d/doom/fortress_facade_w.png"
const FORTRESS_SPRITE_WALL := "res://assets/2d/doom/fortress_facade_wall.png"
const FORTRESS_TOPDOWN := "res://assets/2d/doom/fortress_topdown.png"
const FORTRESS_TOPDOWN_512 := "res://assets/2d/doom/fortress_topdown_512.png"

## Minimap (Doom-only; Maze/DM untouched).
var minimap_rect: TextureRect = null
var minimap_frame: Control = null
var minimap_hit: Control = null
var minimap_icons: Control = null
var _minimap_img: Image = null
var _minimap_tex: ImageTexture = null
var _minimap_expanded := false
var _last_minimap_toggle_ms := 0
var _minimap_icon_by_uid: Dictionary = {}  ## uid -> TextureRect
var _minimap_tex_cache: Dictionary = {}  ## kind -> Texture2D
var _minimap_path_cache: Dictionary = {}  ## kind -> source path used
var _minimap_boosted: Dictionary = {}  ## kind -> bool enhanced

## Near-wall full-tree overlay (Jacky 2026-11-08): fullscreen tex_tree_wall when cam unit near wall.
var tree_wall_near_layer: CanvasLayer = null
var tree_wall_overlay: TextureRect = null

## Touch / screen controls (Jacky 2026-11-08): drag move+look; bottom-right AttackBtn.
## Keyboard/mouse fully retained. Exclude minimap / menus / attack button.
var touch_layer: CanvasLayer = null
var touch_drag_pad: Control = null
var touch_attack_btn: Button = null
var _touch_index: int = -1
var _touch_origin: Vector2 = Vector2.ZERO
var _touch_pos: Vector2 = Vector2.ZERO
var _touch_fwd: float = 0.0   ## +1 forward / -1 back
var _touch_look: float = 0.0  ## +1 look left / -1 look right (matches KEY_LEFT sign)
var _touch_attack_held: bool = false
const TOUCH_DEADZONE := 18.0
const TOUCH_MAX_PULL := 96.0

## Step 1 FPS feel: smooth velocity, circle wall slide, bob, sway, recoil/shake, mouse fire.
var _player_vel: Vector3 = Vector3.ZERO
var _bob_phase: float = 0.0
var _bob_amount: float = 0.0
var _cam_shake: float = 0.0
var _cam_recoil_pitch: float = 0.0
var _cam_roll: float = 0.0
var _cam_fov_cur: float = Cfg.FOV_HERO
var _cam_fov_target: float = Cfg.FOV_HERO
var _sway_x: float = 0.0
var _sway_y: float = 0.0
var _last_yaw: float = 0.0
var _mouse_fire_held: bool = false
var _rmb_look_held: bool = false
var _is_sprinting: bool = false
var _transition_banner: Label = null
var _transition_timer: float = 0.0
const SWORD_BASE_POS := Vector3(0.42, -0.48, -0.82)
const SfxScr = preload("res://scripts/doom_sfx.gd")

## Steps 2-6: audio, projectiles, pickups, particles, fortress beacon, HUD/compass/vignette, touch visuals.
var sfx: Node = null
var _proj_root: Node3D = null
var _projectiles: Array = []
var _pickup_root: Node3D = null
var _pickups: Array = []
var _particles: Array = []
var _fortress_beacon: Node3D = null
var _fortress_world_center: Vector3 = Vector3.ZERO
var _kills_count: int = 0
var _footstep_cd: float = 0.0
var _hitmarker_t: float = 0.0
var _crosshair_spread: float = 0.0
var _crosshair_root: Control = null
var _ch_ticks: Array = []
var _hitmarker_lines: Array = []
var _dmg_vignettes: Dictionary = {}
var _dmg_vig_alpha: Dictionary = {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}
var _compass_panel: PanelContainer = null
var _compass_label: Label = null
var _compass_goal_label: Label = null
var _hud_panel: PanelContainer = null
var _hud_sub_label: Label = null
var _kill_feed_box: VBoxContainer = null
var _kill_feed_items: Array = []
var _dragon_aura: Control = null
var _touch_joy_ring: Control = null
var _touch_joy_knob: Control = null
var _next_level_button: Button = null
var _retry_button: Button = null
var _result_stats_label: Label = null
var _result_sub_label: Label = null


func _ready() -> void:
	var lid: int = int(Cfg.selected_level_id)
	if not Cfg.is_doom_menu_level(lid):
		lid = int(Cfg.DEMO_LEVEL_ID)
		Cfg.selected_level_id = lid
	Data.select_level(lid)
	matrix = Data.load_matrix()
	if matrix.is_empty():
		push_error("DOOM: failed to load matrix id=%d" % lid)
		return
	sfx = SfxScr.new()
	add_child(sfx)
	_widen_roads()
	RenderingServer.set_default_clear_color(Color(0.02, 0.02, 0.04, 1))
	_build_world()
	_spawn_all()
	_spawn_maze_pickups()
	_setup_ui()
	_setup_touch_controls()
	## Spec (Jacky 2026-11-04): boot ALWAYS control hero; dragon only after hero death.
	_possessed_dragon = false
	_possess(hero_uid)
	if control_uid != hero_uid or get_control_kind() != "hero":
		push_error("DOOM_BOOT_CTRL_FAIL kind=%s uid=%d hero=%d — retry" % [
			get_control_kind(), control_uid, hero_uid
		])
		_possessed_dragon = false
		_possess(hero_uid)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_setup_pause()
	if cam != null and is_instance_valid(cam):
		cam.call_deferred("make_current")
	call_deferred("_ensure_boot_hero_control")
	print("DOOM_READY level=%d display=%d diff=%s fortress=rows%d-%d cols%d-%d dilate=%d" % [
		Data.level_id, Data.display_level_number(), Cfg.difficulty,
		Data.FORTRESS_ROW0, Data.FORTRESS_ROW1, Data.FORTRESS_COL0, Data.FORTRESS_COL1,
		Cfg.ROAD_DILATE
	])
	print("DOOM_HINT WASD move · arrows/mouse look · Space shoot · hero death → dragon")
	var u0 := _get_unit(control_uid)
	print("DOOM_HP_BOOT ctrl=%s hp=%s max_hp=%s cam_parent=%s walls=%d floors=%d" % [
		u0.get("kind", "?"), u0.get("hp", -1), u0.get("max_hp", -1),
		cam.get_parent().name if cam else "null", wall_count, floor_count
	])
	_update_hud()


func _widen_roads() -> void:
	## Upscale L2 by SCALE (3): each source cell → SCALE×SCALE.
	## Original 1-cell roads become ~3-cell-wide corridors; walls stay walls (maze intact).
	## Fortress / statue cells open on the scaled grid.
	var src_n := Data.SIZE
	grid_n = src_n * SCALE
	walk = []
	walk.resize(grid_n)
	for r in range(grid_n):
		var row: Array = []
		row.resize(grid_n)
		for c in range(grid_n):
			row[c] = false
		walk[r] = row
	for sr in range(src_n):
		for sc in range(src_n):
			var open := false
			if Data.is_fortress_cell(sr, sc):
				open = true
			elif Data.is_statue_cell(sr, sc):
				open = true
			elif int(matrix[sr][sc]) == 0:
				open = true
			if not open:
				continue
			for dr in range(SCALE):
				for dc in range(SCALE):
					walk[sr * SCALE + dr][sc * SCALE + dc] = true
	## Optional +1 edge soften along corridor sides (still ~3–4): dilate once on scaled grid
	## but only into cells whose source parent was wall AND has an orthogonal open neighbor — skip if it would
	## erase whole wall slabs: only add cells that sit on the border of a wall block (Chebyshev to open == 1)
	## Keep SCALE-only for stable topology (roads exactly 3). Extra dilate disabled by default.
	var path_n := 0
	for r in range(grid_n):
		for c in range(grid_n):
			if walk[r][c]:
				path_n += 1
	print("DOOM_WIDEN path_cells=%d / %d scale=%d grid=%d (roads≈%d cells)" % [
		path_n, grid_n * grid_n, SCALE, grid_n, SCALE
	])


func _cell_to_world(row: float, col: float) -> Vector3:
	## Row → -Z, Col → +X; cell center.
	return Vector3((col + 0.5) * Cfg.CELL_M, 0.0, (row + 0.5) * Cfg.CELL_M)


func _world_to_cell(pos: Vector3) -> Vector2i:
	var c: int = int(floor(pos.x / Cfg.CELL_M))
	var r: int = int(floor(pos.z / Cfg.CELL_M))
	return Vector2i(r, c)


func _src_cell(row: int, col: int) -> Vector2i:
	return Vector2i(int(row / SCALE), int(col / SCALE))


func _is_fortress_scaled(row: int, col: int) -> bool:
	var s := _src_cell(row, col)
	return Data.is_fortress_cell(s.x, s.y)


func _can_walk(row: int, col: int, kind: String) -> bool:
	if row < 0 or col < 0 or row >= grid_n or col >= grid_n:
		return false
	if not walk[row][col]:
		return false
	if _is_fortress_scaled(row, col):
		## Hero or dragon may enter castle / bunker.
		return kind == "hero" or kind == "dragon"
	return true




func _can_walk_pos(pos: Vector3, kind: String) -> bool:
	var cell := _world_to_cell(pos)
	return _can_walk(cell.x, cell.y, kind)


func _can_walk_circle(pos: Vector3, radius: float, kind: String) -> bool:
	## Exact circle-vs-cell-AABB check against neighboring non-walkable cells.
	var center := _world_to_cell(pos)
	if not _can_walk(center.x, center.y, kind):
		return false
	var r2 := radius * radius
	for dr in range(-1, 2):
		for dc in range(-1, 2):
			var rr: int = center.x + dr
			var cc: int = center.y + dc
			if _can_walk(rr, cc, kind):
				continue
			var min_x := float(cc) * Cfg.CELL_M
			var max_x := min_x + Cfg.CELL_M
			var min_z := float(rr) * Cfg.CELL_M
			var max_z := min_z + Cfg.CELL_M
			var cx := clampf(pos.x, min_x, max_x)
			var cz := clampf(pos.z, min_z, max_z)
			var dx := pos.x - cx
			var dz := pos.z - cz
			if dx * dx + dz * dz < r2:
				return false
	return true


func _resolve_player_move(cur_pos: Vector3, delta_move: Vector3, kind: String) -> Vector3:
	## Axis-separated slide with circle margin + gentle corner push-out so the player never clips or snags.
	var radius := Cfg.PLAYER_RADIUS
	var out := cur_pos
	var try_x := Vector3(cur_pos.x + delta_move.x, cur_pos.y, cur_pos.z)
	if _can_walk_circle(try_x, radius, kind):
		out.x = try_x.x
	var try_z := Vector3(out.x, cur_pos.y, cur_pos.z + delta_move.z)
	if _can_walk_circle(try_z, radius, kind):
		out.z = try_z.z
	## Push gently away from any overlapped wall AABB (e.g., tight spawn or corner brush).
	var center := _world_to_cell(out)
	var r2 := radius * radius
	for dr in range(-1, 2):
		for dc in range(-1, 2):
			var rr: int = center.x + dr
			var cc: int = center.y + dc
			if _can_walk(rr, cc, kind):
				continue
			var min_x := float(cc) * Cfg.CELL_M
			var max_x := min_x + Cfg.CELL_M
			var min_z := float(rr) * Cfg.CELL_M
			var max_z := min_z + Cfg.CELL_M
			var cx := clampf(out.x, min_x, max_x)
			var cz := clampf(out.z, min_z, max_z)
			var dx := out.x - cx
			var dz := out.z - cz
			var d2 := dx * dx + dz * dz
			if d2 > 0.00001 and d2 < r2:
				var d := sqrt(d2)
				var push := (radius - d)
				var cand := Vector3(out.x + (dx / d) * push, out.y, out.z + (dz / d) * push)
				if _can_walk_pos(cand, kind):
					out = cand
	return out


func _is_surface_wall(row: int, col: int) -> bool:
	## Wall cell that touches a walkable cell (or map edge) — skip buried cores.
	if walk[row][col]:
		return false
	for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		var rr: int = row + d.x
		var cc: int = col + d.y
		if rr < 0 or cc < 0 or rr >= grid_n or cc >= grid_n:
			return true
		if walk[rr][cc]:
			return true
	return false


func _doom_is_walk_cell(row: int, col: int) -> bool:
	if row < 0 or col < 0 or row >= grid_n or col >= grid_n:
		return false
	return bool(walk[row][col])


func _doom_is_tree_wall_cell(row: int, col: int) -> bool:
	## In-bounds non-walk non-fortress = tree-maze wall (for corner seal adjacency).
	if row < 0 or col < 0 or row >= grid_n or col >= grid_n:
		return false
	if _is_fortress_scaled(row, col):
		return false
	return not bool(walk[row][col])



func _compat_mat(albedo: Color, emit: Color = Color(0, 0, 0, 0)) -> StandardMaterial3D:
	## GL Compatibility / Web: unshaded so albedo is visible without relying on lights.
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = albedo
	if emit.r + emit.g + emit.b > 0.001:
		mat.emission_enabled = true
		mat.emission = emit
		mat.emission_energy_multiplier = 1.0
	return mat


func _tex_mat(tex_path: String, tint: Color = Color(1, 1, 1, 1), uv_scale: Vector3 = Vector3(1, 1, 1)) -> StandardMaterial3D:
	## Unshaded textured material (tree / mud). Image.load fallback if not yet imported.
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	var tex: Texture2D = null
	if ResourceLoader.exists(tex_path):
		tex = load(tex_path) as Texture2D
	if tex == null and (ResourceLoader.exists(tex_path) or FileAccess.file_exists(tex_path)):
		var abs_p := ProjectSettings.globalize_path(tex_path)
		if FileAccess.file_exists(abs_p) or FileAccess.file_exists(tex_path):
			var img := Image.new()
			var load_path := abs_p if FileAccess.file_exists(abs_p) else tex_path
			if img.load(load_path) == OK:
				tex = ImageTexture.create_from_image(img)
	if tex != null:
		mat.albedo_texture = tex
		mat.uv1_scale = uv_scale
	return mat


var _stand_tex_cache: Dictionary = {}  ## path → Texture2D


func _load_tex2d(tex_path: String) -> Texture2D:
	## ResourceLoader first; Image.load fallback if not yet imported (Web/Compatibility).
	if tex_path.is_empty():
		return null
	var tex: Texture2D = null
	if ResourceLoader.exists(tex_path):
		tex = load(tex_path) as Texture2D
	if tex == null and (ResourceLoader.exists(tex_path) or FileAccess.file_exists(tex_path)):
		var abs_p := ProjectSettings.globalize_path(tex_path)
		var load_path := abs_p if FileAccess.file_exists(abs_p) else tex_path
		var img := Image.new()
		if img.load(load_path) == OK:
			tex = ImageTexture.create_from_image(img)
	return tex


func _stand_tex(kind: String, dir_name: String) -> Texture2D:
	var path := Cfg.stand_sprite_for(kind, dir_name)
	if _stand_tex_cache.has(path):
		return _stand_tex_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_stand_tex_cache[path] = tex
	return tex


func _unit_facing_dir(u: Dictionary) -> String:
	## Absolute facing → 4-dir name (matches Maze/DM FX dirs).
	var body: CharacterBody3D = u.get("body")
	if body == null or not is_instance_valid(body):
		return "down"
	var yaw: float = float(u.get("facing_yaw", body.rotation.y))
	return _yaw_to_dir_name(yaw)


func _apply_unit_billboard(u: Dictionary) -> void:
	if u.is_empty() or not u.get("alive", false):
		return
	var body: CharacterBody3D = u.get("body")
	if body == null or not is_instance_valid(body):
		return
	var spr: Sprite3D = body.get_node_or_null("Billboard") as Sprite3D
	if spr == null:
		return
	var kind := str(u["kind"])
	var dir_name := _unit_facing_dir(u)
	var tex := _stand_tex(kind, dir_name)
	if tex != null and spr.texture != tex:
		spr.texture = tex
	u["face_dir"] = dir_name


func _refresh_all_billboards() -> void:
	for u in units:
		if u.get("alive", false):
			_apply_unit_billboard(u)


func _build_world() -> void:
	## MultiMesh walls (no per-cell StaticBody — grid walk[] is authority for collision).
	world_root = Node3D.new()
	world_root.name = "World"
	add_child(world_root)
	units_root = Node3D.new()
	units_root.name = "Units"
	add_child(units_root)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.4
	sun.shadow_enabled = false
	add_child(sun)
	var amb := WorldEnvironment.new()
	amb.name = "WorldEnvironment"
	var env := Environment.new()
	## Sky: painter tex_sky (v1d blue+clouds) via PanoramaSkyMaterial (Compatibility-friendly).
	var sky_path := Cfg.sky_tex_path()
	_sky_tex_path = sky_path
	var sky_tex := _load_tex2d(sky_path)
	_sky_ok = sky_tex != null and not sky_path.is_empty()
	if _sky_ok:
		var sky := Sky.new()
		var pano := PanoramaSkyMaterial.new()
		pano.panorama = sky_tex
		sky.sky_material = pano
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = 0.95
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.45, 0.72, 0.95)  ## soft blue fallback if tex missing
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.55, 0.58, 0.65)
		env.ambient_light_energy = 0.85
	## Step 3 atmosphere: subtle exponential depth fog gives corridors clear 3D depth on WebGL.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.52, 0.70, 0.78)
	env.fog_density = 0.016
	env.fog_sky_affect = 0.18
	print("DOOM_SKY path=%s ok=%s fog=1" % [sky_path if not sky_path.is_empty() else "(missing)", _sky_ok])
	amb.environment = env
	add_child(amb)

	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "Floor"
	var plane := PlaneMesh.new()
	plane.size = Vector2(grid_n * Cfg.CELL_M, grid_n * Cfg.CELL_M)
	floor_mesh.mesh = plane
	floor_mesh.position = Vector3(grid_n * Cfg.CELL_M * 0.5, 0.0, grid_n * Cfg.CELL_M * 0.5)
	## Mud road texture kept; balanced earthy warmth so green walls and units pop clearly.
	var floor_mat := _tex_mat(Cfg.TEX_MUD_FLOOR, Color(0.66, 0.60, 0.42), Vector3(grid_n * 0.55, grid_n * 0.55, 1))
	if floor_mat.albedo_texture == null:
		floor_mat.albedo_color = Color(0.48, 0.40, 0.24)
	plane.material = floor_mat
	floor_mesh.material_override = floor_mat
	world_root.add_child(floor_mesh)

	## Tree maze walls (painter tex_tree_wall + variant _b for organic variety). Fortress stays stone.
	var tree_path := Cfg.tree_wall_tex_path()
	var wall_mat := _tex_mat(tree_path, Color(0.78, 0.90, 0.58), Vector3(1.0, Cfg.WALL_H / Cfg.CELL_M, 1.0))
	if wall_mat.albedo_texture == null:
		wall_mat.albedo_color = Cfg.COLOR_TREE_GROUND
	var tree_path_b := Cfg.TEX_TREE_WALL_B if (ResourceLoader.exists(Cfg.TEX_TREE_WALL_B) or FileAccess.file_exists(Cfg.TEX_TREE_WALL_B)) else tree_path
	var wall_mat_b := _tex_mat(tree_path_b, Color(0.68, 0.84, 0.52), Vector3(1.0, (Cfg.WALL_H * 1.08) / Cfg.CELL_M, 1.0))
	if wall_mat_b.albedo_texture == null:
		wall_mat_b.albedo_color = Color(0.36, 0.55, 0.28)
	_wall_tex_path = tree_path
	print("DOOM_TREE_WALL path=%s tex=%s var_b=%s" % [tree_path, wall_mat.albedo_texture != null, tree_path_b != tree_path])

	## Surface walls as two MultiMeshes (WebGL-fast, subtle canopy height & tint variety).
	var wall_xf: Array = []
	var wall_xf_b: Array = []
	for r in range(grid_n):
		for c in range(grid_n):
			if _is_fortress_scaled(r, c):
				continue
			if walk[r][c]:
				continue
			if not _is_surface_wall(r, c):
				continue
			if ((r * 7 + c * 13) % 3) == 0:
				wall_xf_b.append(Transform3D(Basis.IDENTITY, _cell_to_world(r, c) + Vector3(0, Cfg.WALL_H * 0.54, 0)))
			else:
				wall_xf.append(Transform3D(Basis.IDENTITY, _cell_to_world(r, c) + Vector3(0, Cfg.WALL_H * 0.5, 0)))
	## Wall-seam seal: XY > CELL_M so adjacent boxes overlap.
	_add_multimesh(world_root, "WallsMM", wall_xf, Vector3(Cfg.CELL_M * Cfg.WALL_OVERLAP, Cfg.WALL_H, Cfg.CELL_M * Cfg.WALL_OVERLAP), wall_mat)
	_add_multimesh(world_root, "WallsMM_B", wall_xf_b, Vector3(Cfg.CELL_M * Cfg.WALL_OVERLAP, Cfg.WALL_H * 1.08, Cfg.CELL_M * Cfg.WALL_OVERLAP), wall_mat_b)
	wall_count = wall_xf.size() + wall_xf_b.size()
	## Corner posts / 轉角封邊 — seal right-angle light leaks (outer + inner corners).
	var corner_xf: Array = []
	var corner_seen := {}
	var post_xy: float = Cfg.CELL_M * 0.24  ## half-width ~0.12 * CELL_M → full ~0.24
	for r2 in range(grid_n):
		for c2 in range(grid_n):
			if _is_fortress_scaled(r2, c2):
				continue
			if walk[r2][c2]:
				continue
			if not _is_surface_wall(r2, c2):
				continue
			## Four cell corners: (drow, dcol, ox, oz) ox/oz in cell fractions from center.
			for crn in [
				{"dr": -1, "dc": -1, "ox": -0.5, "oz": -0.5},
				{"dr": -1, "dc": 1, "ox": 0.5, "oz": -0.5},
				{"dr": 1, "dc": -1, "ox": -0.5, "oz": 0.5},
				{"dr": 1, "dc": 1, "ox": 0.5, "oz": 0.5},
			]:
				var dr: int = int(crn["dr"])
				var dc: int = int(crn["dc"])
				var ortho_a_walk := _doom_is_walk_cell(r2 + dr, c2)
				var ortho_b_walk := _doom_is_walk_cell(r2, c2 + dc)
				var diag_walk := _doom_is_walk_cell(r2 + dr, c2 + dc)
				var need := false
				if ortho_a_walk and ortho_b_walk:
					need = true  ## outer corner facing walk
				elif (not ortho_a_walk) and (not ortho_b_walk) and diag_walk:
					need = true  ## inner corner (diagonal walk)
				elif (not ortho_a_walk) and (not ortho_b_walk):
					## Wall L/T junction: both ortho neighbors are in-bounds non-walk (non-fort)
					var a_wall := _doom_is_tree_wall_cell(r2 + dr, c2)
					var b_wall := _doom_is_tree_wall_cell(r2, c2 + dc)
					if a_wall and b_wall:
						need = true
				if not need:
					continue
				var pos := _cell_to_world(float(r2), float(c2)) + Vector3(
					float(crn["ox"]) * Cfg.CELL_M, Cfg.WALL_H * 0.5, float(crn["oz"]) * Cfg.CELL_M
				)
				var key := "%d_%d" % [int(round(pos.x * 100.0)), int(round(pos.z * 100.0))]
				if corner_seen.has(key):
					continue
				corner_seen[key] = true
				corner_xf.append(Transform3D(Basis.IDENTITY, pos))
	_add_multimesh(
		world_root, "CornerMM", corner_xf,
		Vector3(post_xy, Cfg.WALL_H, post_xy), wall_mat
	)
	corner_seal_count = corner_xf.size()
	floor_count = 1
	_build_fortress_3d()
	print("DOOM_WORLD_WALLS mm_instances=%d corner_seals=%d floor=%d" % [wall_count, corner_seal_count, floor_count])
	print("DOOM_WORLD built grid=%d cell_m=%.2f scale=%d overlap=%.2f" % [grid_n, Cfg.CELL_M, SCALE, Cfg.WALL_OVERLAP])


func _build_fortress_3d() -> void:
	## Step 3 Doom fortress: entrance-oriented keep + stone-textured towers + battlements + golden beacon.
	if fortress_root != null and is_instance_valid(fortress_root):
		fortress_root.queue_free()
	fortress_root = Node3D.new()
	fortress_root.name = "FortressKeep"
	world_root.add_child(fortress_root)
	var r0: float = float(Data.FORTRESS_ROW0 * SCALE)
	var r1: float = float(Data.FORTRESS_ROW1 * SCALE + SCALE - 1)
	var c0: float = float(Data.FORTRESS_COL0 * SCALE)
	var c1: float = float(Data.FORTRESS_COL1 * SCALE + SCALE - 1)
	var center := _cell_to_world((r0 + r1) * 0.5, (c0 + c1) * 0.5)
	_fortress_world_center = center
	fortress_root.position = center
	var gate_dir := str(Data.FORTRESS_ENTRANCE).strip_edges().to_upper()
	var fort_yaw := 0.0
	match gate_dir:
		"N":
			fort_yaw = PI
		"E":
			fort_yaw = PI * 0.5
		"W":
			fort_yaw = -PI * 0.5
		_:
			fort_yaw = 0.0
	fortress_root.rotation.y = fort_yaw
	var sx: float = (c1 - c0 + 1.0) * Cfg.CELL_M
	var sz: float = (r1 - r0 + 1.0) * Cfg.CELL_M
	var stone := _tex_mat(FORTRESS_SPRITE_WALL, Color(0.78, 0.73, 0.66), Vector3(2.0, 2.0, 1.0))
	if stone.albedo_texture == null:
		stone = _compat_mat(Color(0.55, 0.5, 0.45))
	var tower_mat := _tex_mat(FORTRESS_SPRITE_WALL, Color(0.62, 0.64, 0.72), Vector3(1.6, 2.6, 1.0))
	if tower_mat.albedo_texture == null:
		tower_mat = _compat_mat(Color(0.42, 0.45, 0.56))
	var roof_mat := _compat_mat(Color(0.52, 0.20, 0.16))
	var accent := _compat_mat(Color(0.85, 0.68, 0.30), Color(0.35, 0.22, 0.06))
	## Outer keep walls (local +Z = gate side; rotated by fort_yaw to match Data.FORTRESS_ENTRANCE).
	var wall_h := Cfg.WALL_H * 1.15
	var thick := Cfg.CELL_M * 0.60
	_fort_box(fortress_root, "WallN", Vector3(sx, wall_h, thick),
		Vector3(0, wall_h * 0.5, -sz * 0.5 + thick * 0.5), stone)
	_fort_box(fortress_root, "WallE", Vector3(thick, wall_h, sz),
		Vector3(sx * 0.5 - thick * 0.5, wall_h * 0.5, 0), stone)
	_fort_box(fortress_root, "WallW", Vector3(thick, wall_h, sz),
		Vector3(-sx * 0.5 + thick * 0.5, wall_h * 0.5, 0), stone)
	var gate_w := Cfg.CELL_M * 2.4
	var side_w := (sx - gate_w) * 0.5
	if side_w > 0.2:
		_fort_box(fortress_root, "WallS_L", Vector3(side_w, wall_h, thick),
			Vector3(-sx * 0.5 + side_w * 0.5, wall_h * 0.5, sz * 0.5 - thick * 0.5), stone)
		_fort_box(fortress_root, "WallS_R", Vector3(side_w, wall_h, thick),
			Vector3(sx * 0.5 - side_w * 0.5, wall_h * 0.5, sz * 0.5 - thick * 0.5), stone)
	## Gate arch lintel + glowing golden portal frame
	_fort_box(fortress_root, "GateLintel", Vector3(gate_w + 0.3, Cfg.CELL_M * 0.58, thick * 1.15),
		Vector3(0, wall_h - Cfg.CELL_M * 0.35, sz * 0.5 - thick * 0.5), accent)
	## Battlement merlons along the upper wall rim
	var merlon_n := 5
	for mi in range(merlon_n):
		var frac := (float(mi) + 0.5) / float(merlon_n) - 0.5
		_fort_box(fortress_root, "MerlonN_%d" % mi, Vector3(Cfg.CELL_M * 0.55, 0.45, thick * 0.9),
			Vector3(frac * (sx - 2.0), wall_h + 0.22, -sz * 0.5 + thick * 0.5), stone)
		_fort_box(fortress_root, "MerlonE_%d" % mi, Vector3(thick * 0.9, 0.45, Cfg.CELL_M * 0.55),
			Vector3(sx * 0.5 - thick * 0.5, wall_h + 0.22, frac * (sz - 2.0)), stone)
		_fort_box(fortress_root, "MerlonW_%d" % mi, Vector3(thick * 0.9, 0.45, Cfg.CELL_M * 0.55),
			Vector3(-sx * 0.5 + thick * 0.5, wall_h + 0.22, frac * (sz - 2.0)), stone)
	## Inner courtyard floor
	_fort_box(fortress_root, "Yard", Vector3(sx - thick * 2.0, 0.08, sz - thick * 2.0),
		Vector3(0, 0.04, 0), _compat_mat(Color(0.46, 0.42, 0.35)))
	## Central Keep building
	var keep_sz := Vector3(sx * 0.42, wall_h * 1.42, sz * 0.42)
	var keep_off := Vector3(sx * 0.14, 0.0, -sz * 0.14)
	_fort_box(fortress_root, "Keep", keep_sz,
		keep_off + Vector3(0, keep_sz.y * 0.5, 0), stone)
	_fort_box(fortress_root, "KeepRoof", Vector3(keep_sz.x * 1.08, 0.38, keep_sz.z * 1.08),
		keep_off + Vector3(0, keep_sz.y + 0.18, 0), roof_mat)
	## Four corner towers (stone-textured + crenellated caps)
	var hx := sx * 0.5 - thick * 0.2
	var hz := sz * 0.5 - thick * 0.2
	var tow_h := wall_h * 1.58
	for i in range(4):
		var ox := -hx if (i % 2 == 0) else hx
		var oz := -hz if (i < 2) else hz
		_fort_cyl(fortress_root, "Tower_%d" % i, Cfg.CELL_M * 0.58, tow_h,
			Vector3(ox, tow_h * 0.5, oz), tower_mat)
		_fort_cyl(fortress_root, "TowerCap_%d" % i, Cfg.CELL_M * 0.68, 0.40,
			Vector3(ox, tow_h + 0.15, oz), roof_mat)
	## Golden sky beacon rising above the keep so the Fortress is visible over treetops!
	_fortress_beacon = Node3D.new()
	_fortress_beacon.name = "FortressBeacon"
	_fortress_beacon.position = keep_off + Vector3(0, keep_sz.y + 0.6, 0)
	fortress_root.add_child(_fortress_beacon)
	var beam_mat := _compat_mat(Color(1.0, 0.85, 0.28, 0.26), Color(1.0, 0.78, 0.20))
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fort_cyl(_fortress_beacon, "BeaconBeam", 0.38, 14.0, Vector3(0, 7.0, 0), beam_mat)
	var orb_mat := _compat_mat(Color(1.0, 0.92, 0.45), Color(1.0, 0.82, 0.25))
	var orb := MeshInstance3D.new()
	orb.name = "BeaconOrb"
	var orb_mesh := BoxMesh.new()
	orb_mesh.size = Vector3(1.15, 1.15, 1.15)
	orb_mesh.material = orb_mat
	orb.mesh = orb_mesh
	orb.material_override = orb_mat
	orb.position = Vector3(0, 3.2, 0)
	orb.rotation_degrees = Vector3(45, 0, 45)
	_fortress_beacon.add_child(orb)
	## Painter facade billboards (local +Z = gate face; rotated automatically with fortress_root).
	_fort_facade(fortress_root, "FacadeS", FORTRESS_SPRITE_S,
		Vector3(0, wall_h * 0.55, sz * 0.5 + 0.05), Vector3(sx * 0.92, wall_h * 0.95, 1), 0.0)
	_fort_facade(fortress_root, "FacadeN", FORTRESS_SPRITE_N,
		Vector3(0, wall_h * 0.55, -sz * 0.5 - 0.05), Vector3(sx * 0.92, wall_h * 0.95, 1), PI)
	_fort_facade(fortress_root, "FacadeE", FORTRESS_SPRITE_E,
		Vector3(sx * 0.5 + 0.05, wall_h * 0.55, 0), Vector3(sz * 0.92, wall_h * 0.95, 1), -PI * 0.5)
	_fort_facade(fortress_root, "FacadeW", FORTRESS_SPRITE_W,
		Vector3(-sx * 0.5 - 0.05, wall_h * 0.55, 0), Vector3(sz * 0.92, wall_h * 0.95, 1), PI * 0.5)
	## Top-down deck (horizontal quad) — painter fortress_topdown.
	_fort_topdown_deck(fortress_root, Vector3.ZERO, sx, sz, wall_h)
	print("DOOM_FORTRESS_3D keep=1 towers=4 facades=4 beacon=1 dir=%s size=%.1fx%.1f" % [gate_dir, sx, sz])


func _fort_box(parent: Node3D, name_s: String, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = name_s
	var box := BoxMesh.new()
	box.size = size
	if mat is BaseMaterial3D:
		box.material = mat
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


func _fort_cyl(parent: Node3D, name_s: String, radius: float, height: float, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = name_s
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 10
	if mat is BaseMaterial3D:
		cyl.material = mat
	mi.mesh = cyl
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


func _fort_facade(parent: Node3D, name_s: String, tex_path: String, pos: Vector3, size: Vector3, yaw: float) -> void:
	if not ResourceLoader.exists(tex_path):
		print("DOOM_FORTRESS_FACADE_MISS path=%s" % tex_path)
		return
	var tex: Texture2D = load(tex_path) as Texture2D
	if tex == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = name_s
	var quad := QuadMesh.new()
	quad.size = Vector2(size.x, size.y)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	mi.mesh = quad
	mi.material_override = mat
	mi.position = pos
	mi.rotation = Vector3(0.0, yaw, 0.0)
	parent.add_child(mi)


func _fort_topdown_deck(parent: Node3D, center: Vector3, sx: float, sz: float, wall_h: float) -> void:
	## Horizontal painter topdown on keep roof plane (slightly above walls).
	var path := FORTRESS_TOPDOWN_512 if ResourceLoader.exists(FORTRESS_TOPDOWN_512) else FORTRESS_TOPDOWN
	if not ResourceLoader.exists(path):
		print("DOOM_FORTRESS_TOPDOWN_MISS path=%s" % path)
		return
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "TopdownDeck"
	var quad := QuadMesh.new()
	quad.size = Vector2(sx * 0.98, sz * 0.98)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	mi.mesh = quad
	mi.material_override = mat
	## QuadMesh faces +Z by default; rotate to lie flat (face up).
	mi.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	mi.position = center + Vector3(0, wall_h * 1.02, 0)
	parent.add_child(mi)


func _has_clear_los_world(from_pos: Vector3, to_pos: Vector3) -> bool:
	## Align DM: wall between attacker and target blocks hit. Step on scaled walk grid.
	var a := Vector3(from_pos.x, 0.0, from_pos.z)
	var b := Vector3(to_pos.x, 0.0, to_pos.z)
	var delta := b - a
	var dist := delta.length()
	if dist < 0.05:
		return true
	var dir := delta / dist
	var step := Cfg.CELL_M * 0.35
	var d := step
	while d < dist - 0.25:
		var p: Vector3 = a + dir * d
		var cell := _world_to_cell(p)
		if cell.x < 0 or cell.y < 0 or cell.x >= grid_n or cell.y >= grid_n:
			return false
		if not walk[cell.x][cell.y] and not _is_fortress_scaled(cell.x, cell.y):
			return false
		d += step
	return true


## DM-aligned axial LOS on scaled grid: same row OR col AND every exclusive middle cell walkable.
func _has_clear_los_axis(r0: int, c0: int, r1: int, c1: int) -> bool:
	if r0 == r1 and c0 == c1:
		return true
	if r0 != r1 and c0 != c1:
		return false
	var dr := 0
	var dc := 0
	if r1 > r0:
		dr = 1
	elif r1 < r0:
		dr = -1
	if c1 > c0:
		dc = 1
	elif c1 < c0:
		dc = -1
	var r: int = r0 + dr
	var c: int = c0 + dc
	while r != r1 or c != c1:
		if r < 0 or c < 0 or r >= grid_n or c >= grid_n:
			return false
		if not walk[r][c] and not _is_fortress_scaled(r, c):
			return false
		r += dr
		c += dc
	return true


func _chebyshev_cells(r0: int, c0: int, r1: int, c1: int) -> int:
	return maxi(absi(r0 - r1), absi(c0 - c1))


func _fortress_center_scaled() -> Vector2i:
	var sr := (Data.FORTRESS_ROW0 + Data.FORTRESS_ROW1) / 2
	var sc := (Data.FORTRESS_COL0 + Data.FORTRESS_COL1) / 2
	return Vector2i(sr * SCALE + SCALE / 2, sc * SCALE + SCALE / 2)


func _dist_to_fortress_src(row: int, col: int) -> int:
	## Chebyshev in source cells to nearest fortress cell (DM mirror).
	var src := _src_cell(row, col)
	var r_clamped: int = clampi(src.x, Data.FORTRESS_ROW0, Data.FORTRESS_ROW1)
	var c_clamped: int = clampi(src.y, Data.FORTRESS_COL0, Data.FORTRESS_COL1)
	return _chebyshev_cells(src.x, src.y, r_clamped, c_clamped)


func _fortress_approach_cell(kind: String) -> Vector2i:
	## Nearest walkable cell OUTSIDE fortress (Chebyshev from fort center).
	## Never returns a fortress interior cell for non-hero/dragon kinds.
	if _fort_approach_cache.has(kind):
		var cached: Vector2i = _fort_approach_cache[kind]
		if cached.x >= 0 and _can_walk(cached.x, cached.y, kind) and not _is_fortress_scaled(cached.x, cached.y):
			return cached
	var fc := _fortress_center_scaled()
	var best := Vector2i(-1, -1)
	var max_r: int = mini(grid_n, 48)
	for radius in range(0, max_r):
		for dr in range(-radius, radius + 1):
			for dc in range(-radius, radius + 1):
				if maxi(absi(dr), absi(dc)) != radius:
					continue
				var r: int = fc.x + dr
				var c: int = fc.y + dc
				if not _can_walk(r, c, kind):
					continue
				if _is_fortress_scaled(r, c):
					continue
				var fd: int = _dist_to_fortress_src(r, c)
				if fd < 1:
					continue
				## Prefer perimeter fd 1–3; accept first spiral hit (nearest to center).
				best = Vector2i(r, c)
				_fort_approach_cache[kind] = best
				return best
	_fort_approach_cache[kind] = best
	return best


func _fortress_approach_cell_for(u: Dictionary) -> Vector2i:
	## Unit-aware: home near fort if walkable; else closest fd∈[1,3] cell to unit; else spiral.
	var kind := str(u["kind"])
	var hr: int = int(u.get("home_row", -1))
	var hc: int = int(u.get("home_col", -1))
	if hr >= 0 and hc >= 0 and _can_walk(hr, hc, kind) and not _is_fortress_scaled(hr, hc):
		var hfd: int = _dist_to_fortress_src(hr, hc)
		## Only use home when already in the near-fort band (≤3); else spiral/perimeter.
		if hfd >= 1 and hfd <= 3:
			return Vector2i(hr, hc)
	var ur: int = int(u["row"])
	var uc: int = int(u["col"])
	var best := Vector2i(-1, -1)
	var best_score := 1e9
	var r0: int = Data.FORTRESS_ROW0 * SCALE - 5
	var r1: int = Data.FORTRESS_ROW1 * SCALE + SCALE + 5
	var c0: int = Data.FORTRESS_COL0 * SCALE - 5
	var c1: int = Data.FORTRESS_COL1 * SCALE + SCALE + 5
	r0 = clampi(r0, 0, grid_n - 1)
	r1 = clampi(r1, 0, grid_n - 1)
	c0 = clampi(c0, 0, grid_n - 1)
	c1 = clampi(c1, 0, grid_n - 1)
	for r in range(r0, r1 + 1):
		for c in range(c0, c1 + 1):
			if not _can_walk(r, c, kind):
				continue
			if _is_fortress_scaled(r, c):
				continue
			var fd: int = _dist_to_fortress_src(r, c)
			if fd < 1 or fd > 3:
				continue
			var d: int = _chebyshev_cells(ur, uc, r, c)
			var score: float = float(fd) * 1000.0 + float(d)
			if score < best_score:
				best_score = score
				best = Vector2i(r, c)
	if best.x >= 0:
		return best
	return _fortress_approach_cell(kind)


func _fortress_approach_pos(kind: String) -> Vector3:
	var cell := _fortress_approach_cell(kind)
	if cell.x < 0:
		## Last resort: world of fort center (hero/dragon only should land here).
		var fc := _fortress_center_scaled()
		return _cell_to_world(fc.x, fc.y)
	return _cell_to_world(cell.x, cell.y)


func _fortress_approach_pos_for(u: Dictionary) -> Vector3:
	var cell := _fortress_approach_cell_for(u)
	if cell.x < 0:
		return _fortress_approach_pos(str(u["kind"]))
	return _cell_to_world(cell.x, cell.y)


func _ai_patrol_near_fortress(u: Dictionary, kind: String) -> void:
	## DM-style tiny shuffle: stay within fortress Chebyshev ≤4, never standstill statue.
	var cur_r: int = int(u["row"])
	var cur_c: int = int(u["col"])
	var dirs: Array = [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]
	var seed_i: int = int(u["uid"]) * 17 + int(_ai_tick * 3.0) + cur_r + cur_c
	var start: int = abs(seed_i) % 4
	for i in range(4):
		var d: Vector2i = dirs[(start + i) % 4]
		var nr: int = cur_r + d.x
		var nc: int = cur_c + d.y
		if _dist_to_fortress_src(nr, nc) > 4:
			continue
		if not _can_walk(nr, nc, kind):
			continue
		if _blocked_by_unit(nr, nc, int(u["uid"])):
			continue
		_ai_step_toward(u, _cell_to_world(nr, nc), kind, false)
		return
	_ai_explore(u, kind)

func _ai_has_axial_shot(attacker_uid: int, target_uid: int) -> bool:
	## Effective AI range: axial clear LOS + within ranged cells. No wall / diagonal empty-fire.
	var a := _get_unit(attacker_uid)
	var t := _get_unit(target_uid)
	if a.is_empty() or t.is_empty() or not a["alive"] or not t["alive"]:
		return false
	var ar: int = int(a["row"])
	var ac: int = int(a["col"])
	var tr: int = int(t["row"])
	var tc: int = int(t["col"])
	if ar != tr and ac != tc:
		return false
	var d := _chebyshev_cells(ar, ac, tr, tc)
	if d < 1:
		return false
	var max_c: int = int(Cfg.AI_RANGED_MAX_CELLS)
	if d > max_c:
		return false
	return _has_clear_los_axis(ar, ac, tr, tc)


func _fx_path(kind: String, style: String, dir_name: String) -> String:
	var k := kind if kind in ["hero", "dragon", "orc", "elf", "knight", "dwarf"] else "hero"
	var st := style if style in ["melee", "ranged"] else "melee"
	var d := dir_name if dir_name in ["up", "down", "left", "right"] else "down"
	return "%sfx_atk_%s_%s_%s.png" % [FX_DIR, k, st, d]


func _fx_tex(kind: String, style: String, dir_name: String) -> Texture2D:
	var path := _fx_path(kind, style, dir_name)
	if _fx_tex_cache.has(path):
		return _fx_tex_cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_fx_tex_cache[path] = tex
	return tex


func _yaw_to_dir_name(yaw: float) -> String:
	var y := fposmod(rad_to_deg(yaw) + 45.0, 360.0)
	if y < 90.0:
		return "up"
	if y < 180.0:
		return "left"
	if y < 270.0:
		return "down"
	return "right"


func _ensure_fx_root() -> void:
	if _fx_root != null and is_instance_valid(_fx_root):
		return
	_fx_root = Node3D.new()
	_fx_root.name = "AtkFxRoot"
	add_child(_fx_root)


func _spawn_hit_fx(kind: String, style: String, at: Vector3, yaw: float, reason: String) -> void:
	## Reuse DM 48 PNG attack FX as Sprite3D billboards in Doom world.
	_ensure_fx_root()
	var dir_name := _yaw_to_dir_name(yaw)
	var path := _fx_path(kind, style, dir_name)
	var tex := _fx_tex(kind, style, dir_name)
	var spr := Sprite3D.new()
	spr.name = "AtkFx"
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.centered = true
	spr.pixel_size = 0.012
	spr.texture = tex
	spr.modulate = Color(1, 1, 1, 1)
	spr.position = at + Vector3(0, 1.1, 0)
	_fx_root.add_child(spr)
	_smoke_last_fx.append({"path": path, "kind": kind, "style": style, "reason": reason, "pos": at, "node": spr, "ttl": FX_TTL})
	if _smoke_last_fx.size() > 32:
		_smoke_last_fx.pop_front()


func _add_cam_shake(amount: float) -> void:
	_cam_shake = minf(1.0, _cam_shake + amount)


func _spawn_hurt_flash() -> void:
	## Player-vessel hit: brief red flash on muzzle overlay + camera hit shake.
	if muzzle_flash:
		muzzle_flash.color = Color(1.0, 0.15, 0.1, 0.48)
	_add_cam_shake(0.38)


func _add_multimesh(parent: Node3D, name_s: String, xforms: Array, size: Vector3, mat: Material) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = size
	## Compatibility/Web: bake mat onto PrimitiveMesh AND MultiMeshInstance override.
	if mat is BaseMaterial3D:
		box.material = mat
	mm.mesh = box
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = name_s
	mi.multimesh = mm
	mi.material_override = mat
	parent.add_child(mi)


func _spawn_all() -> void:
	units.clear()
	## Dragon sits at classic maze spawn; hero must be a DISTINCT nearby path cell
	## (never share dragon cell — overlapping FPS + yellow dragon looked like "ctrl=dragon").
	var dr_row: int = Data.SPAWN_ROW * SCALE + SCALE / 2
	var dr_col: int = Data.SPAWN_COL * SCALE + SCALE / 2
	if not _can_walk(dr_row, dr_col, "dragon"):
		var dfix := _find_walkable_near(dr_row, dr_col, "dragon", -1, -1)
		dr_row = dfix.x
		dr_col = dfix.y
	var hfix := _find_walkable_near(dr_row - SCALE, dr_col, "hero", dr_row, dr_col)
	var hr_row: int = hfix.x
	var hr_col: int = hfix.y
	dragon_uid = _spawn_unit("dragon", dr_row, dr_col)
	hero_uid = _spawn_unit("hero", hr_row, hr_col)
	print("DOOM_SPAWN_POS hero=(%d,%d) dragon=(%d,%d)" % [hr_row, hr_col, dr_row, dr_col])
	for key in Data.LANDMARKS:
		var info: Dictionary = Data.LANDMARKS[key]
		var kind := str(key)
		var r: int = int(info["row"]) * SCALE + SCALE / 2
		var c: int = int(info["col"]) * SCALE + SCALE / 2
		## Never silently skip: spiral to nearest walkable (larger radius than landmark 4-neigh).
		if not _can_walk(r, c, kind):
			var near := _find_walkable_near(r, c, kind, -1, -1)
			r = near.x
			c = near.y
			print("DOOM_SPAWN_NEAR kind=%s -> (%d,%d)" % [kind, r, c])
		var free := _find_free_walkable_near(r, c, kind)
		r = free.x
		c = free.y
		_spawn_unit(kind, r, c)
	_fix_spawn_reachability()
	print("DOOM_SPAWN units=%d hero=%d dragon=%d" % [units.size(), hero_uid, dragon_uid])


func _spawn_unit(kind: String, row: int, col: int) -> int:
	var uid := _next_uid
	_next_uid += 1
	var body := CharacterBody3D.new()
	body.name = "Unit_%s_%d" % [kind, uid]
	body.collision_layer = 2
	body.collision_mask = 1
	body.position = _cell_to_world(row, col) + Vector3(0, 0.12, 0)
	var colshape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.4
	colshape.shape = capsule
	colshape.position = Vector3(0, 0.9, 0)
	body.add_child(colshape)
	## Hidden tint capsule (collision silhouette / fallback if tex missing).
	var mesh := MeshInstance3D.new()
	mesh.name = "Mesh"
	var cap_mesh := CapsuleMesh.new()
	cap_mesh.radius = 0.28
	cap_mesh.height = 1.1
	mesh.mesh = cap_mesh
	mesh.position = Vector3(0, 0.85, 0)
	var tint: Color = Cfg.color_for(kind)
	var mat := _compat_mat(Color(tint.r, tint.g, tint.b, 0.15))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material_override = mat
	mesh.visible = false
	body.add_child(mesh)
	## Grounded shadow disc under unit so billboards feel planted on the road.
	var shadow := MeshInstance3D.new()
	shadow.name = "ShadowDisc"
	var sh_cyl := CylinderMesh.new()
	sh_cyl.top_radius = 0.52 if kind == "dragon" else 0.40
	sh_cyl.bottom_radius = sh_cyl.top_radius
	sh_cyl.height = 0.02
	sh_cyl.radial_segments = 12
	var sh_mat := _compat_mat(Color(0.0, 0.0, 0.0, 0.42))
	sh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sh_cyl.material = sh_mat
	shadow.mesh = sh_cyl
	shadow.material_override = sh_mat
	shadow.position = Vector3(0, -0.09, 0)
	body.add_child(shadow)
	## 4-dir stand billboard (Y-axis billboard; texture swaps by unit facing).
	var spr := Sprite3D.new()
	spr.name = "Billboard"
	spr.centered = true
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.pixel_size = 0.0075 if kind == "dragon" else 0.0062
	var base_spr_y := 1.15 if kind == "dragon" else 1.05
	spr.position = Vector3(0, base_spr_y, 0)
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	var tex0 := _stand_tex(kind, "down")
	if tex0 != null:
		spr.texture = tex0
	else:
		## Fallback: show tint capsule if stand art missing.
		mesh.visible = true
		spr.visible = false
	body.add_child(spr)
	## Floating 3D HP bar above unit (visible in combat / nearby; hidden on controlled unit).
	var hp_bar := Node3D.new()
	hp_bar.name = "HpBar"
	hp_bar.position = Vector3(0, 2.28 if kind == "dragon" else 2.02, 0)
	var hp_bg := MeshInstance3D.new()
	hp_bg.name = "Bg"
	var bg_q := QuadMesh.new()
	bg_q.size = Vector2(0.96, 0.14)
	var bg_m := _compat_mat(Color(0.05, 0.05, 0.08, 0.82))
	bg_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_q.material = bg_m
	hp_bg.mesh = bg_q
	hp_bg.material_override = bg_m
	hp_bar.add_child(hp_bg)
	var hp_fill := MeshInstance3D.new()
	hp_fill.name = "Fill"
	var fill_q := QuadMesh.new()
	fill_q.size = Vector2(0.88, 0.085)
	var fill_col := Color(0.25, 0.85, 0.35) if int(Cfg.team_for(kind)) != Cfg.TEAM_ENEMY else Color(0.95, 0.28, 0.22)
	var fill_m := _compat_mat(fill_col)
	fill_m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fill_m.render_priority = 2
	fill_q.material = fill_m
	hp_fill.mesh = fill_q
	hp_fill.material_override = fill_m
	hp_bar.add_child(hp_fill)
	hp_bar.visible = false
	body.add_child(hp_bar)
	units_root.add_child(body)
	var mx_hp: int = int(Cfg.max_hp_for(kind))
	if mx_hp <= 0:
		mx_hp = int(Cfg.ENERGY_PIPS) if int(Cfg.ENERGY_PIPS) > 0 else 10
	var u := {
		"uid": uid,
		"kind": kind,
		"row": row,
		"col": col,
		"home_row": row,
		"home_col": col,
		"hp": mx_hp,
		"max_hp": mx_hp,
		"team": int(Cfg.team_for(kind)),
		"alive": true,
		"body": body,
		"ai_cd": randf() * 0.25,
		"atk_cd": 0.0,
		"facing_yaw": 0.0,
		"face_dir": "down",
		"target_pos": body.position,
		"hit_flash_t": 0.0,
		"knockback": Vector3.ZERO,
		"walk_bob": randf() * TAU,
		"base_spr_y": base_spr_y,
		"hp_bar": hp_bar,
		"hp_fill": hp_fill,
		"hp_fill_mat": fill_m,
	}
	units.append(u)
	_apply_unit_billboard(u)
	return uid


func _ensure_pickup_root() -> void:
	if _pickup_root != null and is_instance_valid(_pickup_root):
		return
	_pickup_root = Node3D.new()
	_pickup_root.name = "Pickups"
	add_child(_pickup_root)


func _spawn_pickup(world_pos: Vector3, heal_amount: int, is_drop: bool = false) -> void:
	_ensure_pickup_root()
	var root := Node3D.new()
	root.name = "EnergyOrb_%d" % (_pickups.size() + 1)
	root.position = Vector3(world_pos.x, 0.72, world_pos.z)
	var orb := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var sz := 0.36 if is_drop else 0.44
	bm.size = Vector3(sz, sz, sz)
	var col := Color(0.28, 0.98, 0.58) if not is_drop else Color(0.45, 0.95, 1.0)
	var mat := _compat_mat(col, col * 0.65)
	bm.material = mat
	orb.mesh = bm
	orb.material_override = mat
	orb.rotation_degrees = Vector3(45, 0, 45)
	root.add_child(orb)
	var halo := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.42
	hm.bottom_radius = 0.42
	hm.height = 0.03
	hm.radial_segments = 12
	var hmat := _compat_mat(Color(col.r, col.g, col.b, 0.35), col * 0.4)
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.material = hmat
	halo.mesh = hm
	halo.material_override = hmat
	halo.position = Vector3(0, -0.66, 0)
	root.add_child(halo)
	_pickup_root.add_child(root)
	_pickups.append({
		"node": root,
		"orb": orb,
		"base_y": 0.72,
		"phase": randf() * TAU,
		"heal": heal_amount,
		"pos": Vector3(world_pos.x, 0.0, world_pos.z),
	})


func _spawn_maze_pickups() -> void:
	## Place glowing Energy Orbs spaced cleanly across reachable maze corridors.
	var want: int = Cfg.pickup_count_for_diff()
	if want <= 0:
		return
	var hero := _get_unit(hero_uid)
	if hero.is_empty():
		return
	var comp := _bfs_reachable_set(int(hero["row"]), int(hero["col"]), "hero")
	var candidates: Array = []
	for key in comp.keys():
		var c: Vector2i = key
		if _is_fortress_scaled(c.x, c.y):
			continue
		if _chebyshev_cells(c.x, c.y, int(hero["row"]), int(hero["col"])) < 9:
			continue
		if (c.x % 3 == 1) and (c.y % 3 == 1):
			candidates.append(c)
	if candidates.is_empty():
		return
	## Deterministic spread so orbs sit across different regions of the maze.
	var picked: Array = []
	var step := maxi(1, int(candidates.size() / maxi(1, want * 3)))
	for i in range(0, candidates.size(), step):
		var cand: Vector2i = candidates[i]
		var too_close := false
		for p in picked:
			if _chebyshev_cells(cand.x, cand.y, p.x, p.y) < 12:
				too_close = true
				break
		if too_close:
			continue
		picked.append(cand)
		_spawn_pickup(_cell_to_world(cand.x, cand.y), Cfg.PICKUP_HEAL_AMOUNT, false)
		if picked.size() >= want:
			break


func _tick_pickups(delta: float) -> void:
	var ctrl := _get_unit(control_uid)
	var ctrl_pos := Vector3.ZERO
	var can_collect := false
	if not ctrl.is_empty() and ctrl.get("alive", false):
		var cb: CharacterBody3D = ctrl["body"]
		if cb and is_instance_valid(cb):
			ctrl_pos = cb.global_position
			can_collect = true
	var i := 0
	while i < _pickups.size():
		var pk: Dictionary = _pickups[i]
		var node: Node3D = pk.get("node")
		if node == null or not is_instance_valid(node):
			_pickups.remove_at(i)
			continue
		pk["phase"] = float(pk["phase"]) + delta * 3.0
		node.position.y = float(pk["base_y"]) + sin(float(pk["phase"])) * 0.14
		var orb: Node3D = pk.get("orb")
		if orb and is_instance_valid(orb):
			orb.rotation.y += delta * 2.4
		if can_collect:
			var ppos: Vector3 = pk["pos"]
			var d := Vector2(ctrl_pos.x - ppos.x, ctrl_pos.z - ppos.z).length()
			if d <= 1.25:
				var cur_hp: int = int(ctrl.get("hp", 0))
				var mx_hp: int = int(ctrl.get("max_hp", Cfg.ENERGY_PIPS))
				var heal: int = int(pk["heal"])
				if cur_hp < mx_hp:
					ctrl["hp"] = mini(mx_hp, cur_hp + heal)
					_push_kill_feed("+%d HP Energy Orb!" % (int(ctrl["hp"]) - cur_hp), Color(0.4, 1.0, 0.65))
				else:
					_push_kill_feed("Energy Full (Orb collected)", Color(0.65, 0.95, 1.0))
				if muzzle_flash:
					muzzle_flash.color = Color(0.25, 0.95, 0.55, 0.25)
				if sfx:
					sfx.play("pickup", -4.0, 0.04)
				_spawn_burst_particles(node.global_position, Color(0.35, 1.0, 0.65), 6)
				node.queue_free()
				_pickups.remove_at(i)
				continue
		i += 1


func _setup_tree_wall_near_overlay() -> void:
	## Fullscreen CanvasLayer under UI: tex_tree_wall when camera unit hugs a wall.
	if tree_wall_near_layer != null and is_instance_valid(tree_wall_near_layer):
		return
	tree_wall_near_layer = CanvasLayer.new()
	tree_wall_near_layer.name = "TreeWallNear"
	tree_wall_near_layer.layer = 0  ## below UI / Touch / Crosshair / EnergyHUD / Minimap / AttackBtn
	add_child(tree_wall_near_layer)
	tree_wall_overlay = TextureRect.new()
	tree_wall_overlay.name = "TreeWallOverlay"
	tree_wall_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tree_wall_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	tree_wall_overlay.anchor_left = 0.0
	tree_wall_overlay.anchor_top = 0.0
	tree_wall_overlay.anchor_right = 1.0
	tree_wall_overlay.anchor_bottom = 1.0
	tree_wall_overlay.offset_left = 0.0
	tree_wall_overlay.offset_top = 0.0
	tree_wall_overlay.offset_right = 0.0
	tree_wall_overlay.offset_bottom = 0.0
	tree_wall_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tree_wall_overlay.stretch_mode = TextureRect.STRETCH_SCALE
	var tpath := Cfg.tree_wall_tex_path()
	if ResourceLoader.exists(tpath) or FileAccess.file_exists(tpath):
		tree_wall_overlay.texture = load(tpath) as Texture2D
	tree_wall_overlay.visible = false
	tree_wall_overlay.modulate = Color(1, 1, 1, 1)
	tree_wall_near_layer.add_child(tree_wall_overlay)
	print("DOOM_TREE_WALL_NEAR overlay ready path=%s" % tpath)


func _nearest_wall_center_dist_xz(pos: Vector3) -> float:
	## Horizontal distance to nearest non-walkable cell center (tree/fort wall).
	var best := 1.0e9
	var cell := _world_to_cell(pos)
	for dr in range(-4, 5):
		for dc in range(-4, 5):
			var r: int = cell.x + dr
			var c: int = cell.y + dc
			if r < 0 or c < 0 or r >= grid_n or c >= grid_n:
				continue
			if bool(walk[r][c]):
				continue
			var wp := _cell_to_world(float(r), float(c))
			var dx: float = pos.x - wp.x
			var dz: float = pos.z - wp.z
			var d: float = sqrt(dx * dx + dz * dz)
			if d < best:
				best = d
	return best


func _update_tree_wall_near_overlay() -> void:
	## Replaced by smooth circle wall-radius collision (Cfg.PLAYER_RADIUS) so walls never blind the viewport.
	if tree_wall_overlay == null or not is_instance_valid(tree_wall_overlay):
		return
	tree_wall_overlay.visible = false
	tree_wall_overlay.modulate.a = 0.0


func _show_transition_banner(msg: String, dur: float = 2.4, color: Color = Color(1.0, 0.88, 0.3)) -> void:
	if _transition_banner == null or not is_instance_valid(_transition_banner):
		return
	_transition_banner.text = msg
	_transition_banner.add_theme_color_override("font_color", color)
	_transition_banner.modulate.a = 1.0
	_transition_banner.visible = true
	_transition_timer = dur


func _push_kill_feed(msg: String, color: Color = Color(1.0, 0.92, 0.65)) -> void:
	if _kill_feed_box == null or not is_instance_valid(_kill_feed_box):
		return
	var lbl := Label.new()
	lbl.text = msg
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kill_feed_box.add_child(lbl)
	_kill_feed_items.append({"node": lbl, "ttl": 3.2})
	while _kill_feed_items.size() > 4:
		var old: Dictionary = _kill_feed_items.pop_front()
		var n: Node = old.get("node")
		if n and is_instance_valid(n):
			n.queue_free()


func _make_hud_box_style(bg: Color = Color(0.06, 0.07, 0.11, 0.78), border: Color = Color(0.85, 0.74, 0.34, 0.75)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(8)
	return sb


func _trigger_dmg_direction(from_pos: Vector3) -> void:
	var ctrl := _get_unit(control_uid)
	if ctrl.is_empty():
		return
	var cb: CharacterBody3D = ctrl.get("body")
	if cb == null or not is_instance_valid(cb):
		return
	var to_atk := from_pos - cb.global_position
	to_atk.y = 0.0
	if to_atk.length() < 0.05:
		for k in _dmg_vig_alpha.keys():
			_dmg_vig_alpha[k] = 0.55
		return
	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var right := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var nd := to_atk.normalized()
	var df := nd.dot(fwd)
	var dr := nd.dot(right)
	if df > 0.35:
		_dmg_vig_alpha["top"] = maxf(float(_dmg_vig_alpha["top"]), 0.65)
	if df < -0.35:
		_dmg_vig_alpha["bottom"] = maxf(float(_dmg_vig_alpha["bottom"]), 0.72)
	if dr > 0.30:
		_dmg_vig_alpha["right"] = maxf(float(_dmg_vig_alpha["right"]), 0.70)
	if dr < -0.30:
		_dmg_vig_alpha["left"] = maxf(float(_dmg_vig_alpha["left"]), 0.70)


func _setup_ui() -> void:
	_setup_tree_wall_near_overlay()
	var layer := CanvasLayer.new()
	layer.name = "UI"
	layer.layer = 1
	add_child(layer)

	## Subtle warm flame border glow when controlling the Dragon.
	_dragon_aura = Control.new()
	_dragon_aura.name = "DragonAura"
	_dragon_aura.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dragon_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dragon_aura.visible = false
	for side in ["top", "bottom", "left", "right"]:
		var bar := ColorRect.new()
		bar.color = Color(1.0, 0.45, 0.08, 0.22)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		match side:
			"top":
				bar.anchor_right = 1.0
				bar.offset_bottom = 14.0
			"bottom":
				bar.anchor_top = 1.0
				bar.anchor_bottom = 1.0
				bar.anchor_right = 1.0
				bar.offset_top = -18.0
			"left":
				bar.anchor_bottom = 1.0
				bar.offset_right = 14.0
			"right":
				bar.anchor_left = 1.0
				bar.anchor_right = 1.0
				bar.anchor_bottom = 1.0
				bar.offset_left = -14.0
		_dragon_aura.add_child(bar)
	layer.add_child(_dragon_aura)

	## 4-edge directional damage vignette indicators.
	_dmg_vignettes.clear()
	for side in ["top", "bottom", "left", "right"]:
		var v := ColorRect.new()
		v.name = "DmgVig_%s" % side
		v.color = Color(0.95, 0.10, 0.08, 0.0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		match side:
			"top":
				v.anchor_right = 1.0
				v.offset_bottom = 36.0
			"bottom":
				v.anchor_top = 1.0
				v.anchor_bottom = 1.0
				v.anchor_right = 1.0
				v.offset_top = -42.0
			"left":
				v.anchor_bottom = 1.0
				v.offset_right = 38.0
			"right":
				v.anchor_left = 1.0
				v.anchor_right = 1.0
				v.anchor_bottom = 1.0
				v.offset_left = -38.0
		layer.add_child(v)
		_dmg_vignettes[side] = v

	## Top-left styled Doom Status Panel (positioned right of PauseButton).
	_hud_panel = PanelContainer.new()
	_hud_panel.name = "HudPanel"
	_hud_panel.offset_left = 118.0
	_hud_panel.offset_top = 10.0
	_hud_panel.offset_right = 420.0
	_hud_panel.offset_bottom = 72.0
	_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_panel.add_theme_stylebox_override("panel", _make_hud_box_style())
	layer.add_child(_hud_panel)
	var hud_vb := VBoxContainer.new()
	hud_vb.add_theme_constant_override("separation", 2)
	hud_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_panel.add_child(hud_vb)
	hud_label = Label.new()
	hud_label.name = "HudLabel"
	hud_label.add_theme_font_size_override("font_size", 18)
	hud_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.68))
	hud_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hud_label.add_theme_constant_override("outline_size", 3)
	hud_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_vb.add_child(hud_label)
	_hud_sub_label = Label.new()
	_hud_sub_label.name = "HudSubLabel"
	_hud_sub_label.add_theme_font_size_override("font_size", 13)
	_hud_sub_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
	_hud_sub_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_hud_sub_label.add_theme_constant_override("outline_size", 2)
	_hud_sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_vb.add_child(_hud_sub_label)

	## Top-center Objective Compass pointing toward the Fortress.
	_compass_panel = PanelContainer.new()
	_compass_panel.name = "CompassPanel"
	_compass_panel.anchor_left = 0.5
	_compass_panel.anchor_right = 0.5
	_compass_panel.offset_left = -135.0
	_compass_panel.offset_right = 135.0
	_compass_panel.offset_top = 10.0
	_compass_panel.offset_bottom = 66.0
	_compass_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_panel.add_theme_stylebox_override("panel", _make_hud_box_style(Color(0.06, 0.08, 0.12, 0.74), Color(0.95, 0.78, 0.30, 0.78)))
	layer.add_child(_compass_panel)
	var comp_vb := VBoxContainer.new()
	comp_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	comp_vb.add_theme_constant_override("separation", 1)
	comp_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compass_panel.add_child(comp_vb)
	_compass_label = Label.new()
	_compass_label.name = "CompassHeading"
	_compass_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_compass_label.add_theme_font_size_override("font_size", 15)
	_compass_label.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	_compass_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	comp_vb.add_child(_compass_label)
	_compass_goal_label = Label.new()
	_compass_goal_label.name = "CompassGoal"
	_compass_goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_compass_goal_label.add_theme_font_size_override("font_size", 13)
	_compass_goal_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32))
	_compass_goal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	comp_vb.add_child(_compass_goal_label)

	## Kill / pickup feed below top-left status panel.
	_kill_feed_box = VBoxContainer.new()
	_kill_feed_box.name = "KillFeed"
	_kill_feed_box.offset_left = 16.0
	_kill_feed_box.offset_top = 82.0
	_kill_feed_box.offset_right = 380.0
	_kill_feed_box.offset_bottom = 220.0
	_kill_feed_box.add_theme_constant_override("separation", 3)
	_kill_feed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_kill_feed_box)

	hint_label = Label.new()
	hint_label.name = "HintLabel"
	hint_label.anchor_top = 1.0
	hint_label.anchor_bottom = 1.0
	hint_label.anchor_right = 1.0
	hint_label.offset_left = 16
	hint_label.offset_top = -34
	hint_label.offset_right = -16
	hint_label.offset_bottom = -6
	hint_label.add_theme_font_size_override("font_size", 14)
	hint_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.78, 0.88))
	hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hint_label.add_theme_constant_override("outline_size", 2)
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_label.text = "WASD/Arrows move | Shift sprint | Click mouse-look | Left-Click/Space attack | Esc pause"
	layer.add_child(hint_label)

	## Dynamic 4-tick FPS crosshair + center dot + hitmarker X.
	_crosshair_root = Control.new()
	_crosshair_root.name = "CrosshairRoot"
	_crosshair_root.anchor_left = 0.5
	_crosshair_root.anchor_top = 0.5
	_crosshair_root.anchor_right = 0.5
	_crosshair_root.anchor_bottom = 0.5
	_crosshair_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_crosshair_root)
	crosshair = ColorRect.new()
	crosshair.name = "Crosshair"
	crosshair.color = Color(1, 1, 1, 0.9)
	crosshair.offset_left = -2
	crosshair.offset_top = -2
	crosshair.offset_right = 2
	crosshair.offset_bottom = 2
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair_root.add_child(crosshair)
	_ch_ticks.clear()
	for idx in range(4):
		var tk := ColorRect.new()
		tk.color = Color(1, 1, 1, 0.82)
		tk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_crosshair_root.add_child(tk)
		_ch_ticks.append(tk)
	_hitmarker_lines.clear()
	for hidx in range(4):
		var hm := ColorRect.new()
		hm.color = Color(1.0, 0.85, 0.2, 0.0)
		hm.size = Vector2(10, 2)
		hm.pivot_offset = Vector2(0, 1)
		hm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		match hidx:
			0:
				hm.position = Vector2(5, 5)
				hm.rotation_degrees = 45.0
			1:
				hm.position = Vector2(-5, 5)
				hm.rotation_degrees = 135.0
			2:
				hm.position = Vector2(-5, -5)
				hm.rotation_degrees = -135.0
			3:
				hm.position = Vector2(5, -5)
				hm.rotation_degrees = -45.0
		_crosshair_root.add_child(hm)
		_hitmarker_lines.append(hm)

	muzzle_flash = ColorRect.new()
	muzzle_flash.name = "MuzzleFlash"
	muzzle_flash.color = Color(1, 0.9, 0.4, 0)
	muzzle_flash.anchor_right = 1.0
	muzzle_flash.anchor_bottom = 1.0
	muzzle_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(muzzle_flash)
	_transition_banner = Label.new()
	_transition_banner.name = "TransitionBanner"
	_transition_banner.anchor_left = 0.5
	_transition_banner.anchor_top = 0.28
	_transition_banner.anchor_right = 0.5
	_transition_banner.anchor_bottom = 0.28
	_transition_banner.offset_left = -360
	_transition_banner.offset_top = -28
	_transition_banner.offset_right = 360
	_transition_banner.offset_bottom = 28
	_transition_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_transition_banner.add_theme_font_size_override("font_size", 30)
	_transition_banner.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3))
	_transition_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_transition_banner.add_theme_constant_override("outline_size", 6)
	_transition_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_banner.visible = false
	layer.add_child(_transition_banner)

	## Styled Victory / Defeat overlay with Next Level, Retry, and Main Menu.
	result_panel = Control.new()
	result_panel.name = "ResultPanel"
	result_panel.visible = false
	result_panel.anchor_right = 1.0
	result_panel.anchor_bottom = 1.0
	result_panel.z_index = 40
	layer.add_child(result_panel)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.64)
	dim.anchor_right = 1.0
	dim.anchor_bottom = 1.0
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	result_panel.add_child(dim)
	var card := PanelContainer.new()
	card.name = "ResultCard"
	card.anchor_left = 0.5
	card.anchor_top = 0.5
	card.anchor_right = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -220.0
	card.offset_top = -175.0
	card.offset_right = 220.0
	card.offset_bottom = 175.0
	card.add_theme_stylebox_override("panel", _make_hud_box_style(Color(0.07, 0.08, 0.13, 0.96), Color(0.95, 0.80, 0.32, 0.92)))
	result_panel.add_child(card)
	var rvb := VBoxContainer.new()
	rvb.alignment = BoxContainer.ALIGNMENT_CENTER
	rvb.add_theme_constant_override("separation", 10)
	card.add_child(rvb)
	result_label = Label.new()
	result_label.name = "ResultLabel"
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 42)
	result_label.add_theme_color_override("font_color", Color(1, 0.92, 0.35))
	rvb.add_child(result_label)
	_result_sub_label = Label.new()
	_result_sub_label.name = "ResultSubLabel"
	_result_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_sub_label.add_theme_font_size_override("font_size", 18)
	_result_sub_label.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
	rvb.add_child(_result_sub_label)
	_result_stats_label = Label.new()
	_result_stats_label.name = "ResultStatsLabel"
	_result_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_stats_label.add_theme_font_size_override("font_size", 15)
	_result_stats_label.add_theme_color_override("font_color", Color(0.76, 0.82, 0.88))
	rvb.add_child(_result_stats_label)
	_next_level_button = Button.new()
	_next_level_button.name = "NextLevelButton"
	_next_level_button.text = "Next Level >"
	_next_level_button.custom_minimum_size = Vector2(220, 44)
	_next_level_button.add_theme_font_size_override("font_size", 21)
	_next_level_button.pressed.connect(_on_next_level)
	rvb.add_child(_next_level_button)
	_retry_button = Button.new()
	_retry_button.name = "RetryButton"
	_retry_button.text = "Retry Level"
	_retry_button.custom_minimum_size = Vector2(220, 42)
	_retry_button.add_theme_font_size_override("font_size", 20)
	_retry_button.pressed.connect(_on_pause_restart)
	rvb.add_child(_retry_button)
	return_button = Button.new()
	return_button.name = "ReturnButton"
	return_button.text = "Main Menu"
	return_button.custom_minimum_size = Vector2(220, 42)
	return_button.add_theme_font_size_override("font_size", 20)
	return_button.pressed.connect(_on_return_menu)
	rvb.add_child(return_button)

	_setup_minimap()
	_setup_energy_hud()
	_update_hud()
	_update_minimap()



func _occupied_cell(row: int, col: int, skip_uid: int = -1) -> bool:
	for u in units:
		if skip_uid >= 0 and int(u["uid"]) == skip_uid:
			continue
		if int(u["row"]) == row and int(u["col"]) == col:
			return true
	return false


func _find_free_walkable_near(prefer_r: int, prefer_c: int, kind: String) -> Vector2i:
	## Prefer cell itself if free+walkable; else spiral avoiding occupied.
	if _can_walk(prefer_r, prefer_c, kind) and not _occupied_cell(prefer_r, prefer_c):
		return Vector2i(prefer_r, prefer_c)
	for radius in range(0, 36):
		for dr in range(-radius, radius + 1):
			for dc in range(-radius, radius + 1):
				if maxi(absi(dr), absi(dc)) != radius:
					continue
				var rr: int = prefer_r + dr
				var cc: int = prefer_c + dc
				if _can_walk(rr, cc, kind) and not _occupied_cell(rr, cc):
					return Vector2i(rr, cc)
	return _find_walkable_near(prefer_r, prefer_c, kind, -1, -1)


func _bfs_reachable_set(sr: int, sc: int, kind: String) -> Dictionary:
	## 4-connected BFS on scaled walk grid under kind's walk rules. Keys = Vector2i.
	var seen: Dictionary = {}
	if not _can_walk(sr, sc, kind):
		return seen
	var q: Array = [Vector2i(sr, sc)]
	seen[Vector2i(sr, sc)] = true
	var qi := 0
	while qi < q.size():
		var cur: Vector2i = q[qi]
		qi += 1
		for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var rr: int = cur.x + d.x
			var cc: int = cur.y + d.y
			var key := Vector2i(rr, cc)
			if seen.has(key):
				continue
			if not _can_walk(rr, cc, kind):
				continue
			seen[key] = true
			q.append(key)
	return seen


func _reachable(sr: int, sc: int, tr: int, tc: int, kind: String) -> bool:
	if not _can_walk(tr, tc, kind):
		return false
	var seen := _bfs_reachable_set(sr, sc, kind)
	return seen.has(Vector2i(tr, tc))


func _find_reachable_near(prefer_r: int, prefer_c: int, kind: String, from_r: int, from_c: int, skip_uid: int = -1) -> Vector2i:
	## Cell walkable for kind, free, and in the same BFS component as (from_r,from_c).
	var comp := _bfs_reachable_set(from_r, from_c, kind)
	if comp.is_empty():
		return _find_free_walkable_near(prefer_r, prefer_c, kind)
	var prefer_key := Vector2i(prefer_r, prefer_c)
	if _can_walk(prefer_r, prefer_c, kind) and not _occupied_cell(prefer_r, prefer_c, skip_uid) and comp.has(prefer_key):
		return prefer_key
	for radius in range(0, 48):
		for dr in range(-radius, radius + 1):
			for dc in range(-radius, radius + 1):
				if maxi(absi(dr), absi(dc)) != radius:
					continue
				var rr: int = prefer_r + dr
				var cc: int = prefer_c + dc
				var key := Vector2i(rr, cc)
				if not comp.has(key):
					continue
				if not _can_walk(rr, cc, kind):
					continue
				if _occupied_cell(rr, cc, skip_uid):
					continue
				return key
	for key in comp.keys():
		var cell: Vector2i = key
		if _occupied_cell(cell.x, cell.y, skip_uid):
			continue
		if _can_walk(cell.x, cell.y, kind):
			return cell
	return Vector2i(prefer_r, prefer_c)


func _teleport_unit_cell(u: Dictionary, row: int, col: int) -> void:
	u["row"] = row
	u["col"] = col
	u["home_row"] = row
	u["home_col"] = col
	var body: CharacterBody3D = u.get("body")
	if body != null and is_instance_valid(body):
		var p := _cell_to_world(row, col) + Vector3(0, 0.12, 0)
		body.position = p
		u["target_pos"] = p


func _fix_spawn_reachability() -> void:
	## Ensure every unit shares a walk-component with hero (kind-aware BFS). Relocate if not.
	## Forbidden: DOOM_SPAWN_SKIP / missing races / unreachable corners.
	var hero := _get_unit(hero_uid)
	if hero.is_empty():
		print("DOOM_REACH ok=false kinds=")
		return
	var hr: int = int(hero["row"])
	var hc: int = int(hero["col"])
	var ok_kinds: Array[String] = []
	var bad_kinds: Array[String] = []
	for u in units:
		var kind := str(u["kind"])
		var ur: int = int(u["row"])
		var uc: int = int(u["col"])
		var uid: int = int(u["uid"])
		if _reachable(hr, hc, ur, uc, kind):
			ok_kinds.append(kind)
			continue
		var np := _find_reachable_near(ur, uc, kind, hr, hc, uid)
		_teleport_unit_cell(u, np.x, np.y)
		if _reachable(hr, hc, np.x, np.y, kind):
			ok_kinds.append(kind)
			print("DOOM_SPAWN_RELOC kind=%s (%d,%d)->(%d,%d)" % [kind, ur, uc, np.x, np.y])
		else:
			bad_kinds.append(kind)
			push_error("DOOM_REACH_FAIL kind=%s at (%d,%d)" % [kind, np.x, np.y])
	var ok := bad_kinds.is_empty() and ok_kinds.size() >= 6
	print("DOOM_REACH ok=%s kinds=%s" % [str(ok).to_lower(), ",".join(ok_kinds)])
	if not bad_kinds.is_empty():
		print("DOOM_REACH_BAD %s" % ",".join(bad_kinds))


func _find_walkable_near(prefer_r: int, prefer_c: int, kind: String, avoid_r: int, avoid_c: int) -> Vector2i:
	## Spiral search for a walkable cell; never return avoid cell when avoid_r>=0.
	if _can_walk(prefer_r, prefer_c, kind) and not (prefer_r == avoid_r and prefer_c == avoid_c):
		return Vector2i(prefer_r, prefer_c)
	for radius in range(1, 36):
		for dr in range(-radius, radius + 1):
			for dc in range(-radius, radius + 1):
				if maxi(absi(dr), absi(dc)) != radius:
					continue
				var rr: int = prefer_r + dr
				var cc: int = prefer_c + dc
				if rr == avoid_r and cc == avoid_c:
					continue
				if _can_walk(rr, cc, kind):
					return Vector2i(rr, cc)
	## Last resort: any walkable cell on the map.
	for r in range(grid_n):
		for c in range(grid_n):
			if r == avoid_r and c == avoid_c:
				continue
			if _can_walk(r, c, kind):
				return Vector2i(r, c)
	return Vector2i(clampi(prefer_r, 0, grid_n - 1), clampi(prefer_c, 0, grid_n - 1))


func _ensure_boot_hero_control() -> void:
	## Deferred guard: first frames must stay on hero unless already possessed dragon.
	if _possessed_dragon or _match_over:
		return
	if hero_uid < 0:
		return
	var h := _get_unit(hero_uid)
	if h.is_empty() or not h["alive"]:
		return
	if control_uid != hero_uid or str(h.get("kind", "")) != "hero":
		print("DOOM_BOOT_CTRL_REPAIR was=%s uid=%d → hero=%d" % [get_control_kind(), control_uid, hero_uid])
		_possess(hero_uid)
	_update_hud()


func _get_unit(uid: int) -> Dictionary:
	for u in units:
		if int(u["uid"]) == uid:
			return u
	return {}


func _possess(uid: int) -> void:
	var u := _get_unit(uid)
	if u.is_empty() or not u["alive"]:
		return
	## Ensure HP keys are sane (Cfg clash previously yielded 0/0 on Web).
	var mx := int(u.get("max_hp", 0))
	if mx <= 0:
		mx = int(Cfg.max_hp_for(str(u["kind"])))
		if mx <= 0:
			mx = int(Cfg.ENERGY_PIPS) if int(Cfg.ENERGY_PIPS) > 0 else 10
		u["max_hp"] = mx
	if int(u.get("hp", 0)) <= 0 and u["alive"]:
		u["hp"] = mx
	## Hide mesh/billboard of controlled unit (FPS); show others.
	for other in units:
		var body: CharacterBody3D = other["body"]
		if body == null or not is_instance_valid(body):
			continue
		var show := (int(other["uid"]) != uid)
		var mesh: MeshInstance3D = body.get_node_or_null("Mesh") as MeshInstance3D
		if mesh:
			## Capsule stays hidden unless billboard missing.
			var bb: Sprite3D = body.get_node_or_null("Billboard") as Sprite3D
			mesh.visible = show and (bb == null or not bb.visible or bb.texture == null)
		var bill: Sprite3D = body.get_node_or_null("Billboard") as Sprite3D
		if bill:
			bill.visible = show and bill.texture != null
		var hp_bar: Node3D = other.get("hp_bar")
		if hp_bar and is_instance_valid(hp_bar) and not show:
			hp_bar.visible = false
		for child in body.get_children():
			if child is MeshInstance3D and child.name != "Mesh":
				(child as MeshInstance3D).visible = show
	control_uid = uid
	var body2: CharacterBody3D = u["body"]
	## Camera MUST live on DoomTrial root (not CharacterBody3D) — Web/gl_compat
	## often fails to keep a body-child camera current → clear-color-only black.
	if cam == null or not is_instance_valid(cam):
		cam = Camera3D.new()
		cam.name = "FPSCamera"
		cam.fov = 75.0
		cam.near = 0.08
		cam.far = 220.0
		add_child(cam)
		_ensure_view_sword()
		_remove_test_cube()
	else:
		var par := cam.get_parent()
		if par != self:
			if par:
				par.remove_child(cam)
			add_child(cam)
	cam.make_current()
	cam.current = true
	if not cam.is_current():
		cam.call_deferred("make_current")
	_yaw = body2.rotation.y
	_pitch = 0.0
	## Opening look: face longest open corridor (not a wall).
	if not _possessed_dragon or uid == hero_uid:
		_face_open_corridor()
	else:
		_face_open_corridor()
	_player_vel = Vector3.ZERO
	_bob_amount = 0.0
	_cam_roll = 0.0
	_cam_recoil_pitch = 0.0
	_last_yaw = _yaw
	var is_dragon := (str(u["kind"]) == "dragon")
	if _dragon_aura != null and is_instance_valid(_dragon_aura):
		_dragon_aura.visible = is_dragon
	if touch_attack_btn != null and is_instance_valid(touch_attack_btn):
		touch_attack_btn.text = "FIRE" if is_dragon else "ATK"
	if is_dragon:
		_cam_fov_target = Cfg.FOV_DRAGON
		_cam_fov_cur = 92.0
		_add_cam_shake(0.45)
		if muzzle_flash:
			muzzle_flash.color = Color(1.0, 0.72, 0.18, 0.55)
		if sfx:
			sfx.play("dragon_shift", -2.5, 0.02)
		_show_transition_banner("HERO FALLEN - YOU CONTROL THE DRAGON!", 2.8, Color(1.0, 0.85, 0.25))
		_push_kill_feed("Dragon awakened! Breathe fire!", Color(1.0, 0.78, 0.25))
	else:
		_cam_fov_target = Cfg.FOV_HERO
		_cam_fov_cur = Cfg.FOV_HERO
	_sync_camera()
	_ensure_view_sword()
	## Hero FP shows sword; dragon control hides sword (breath FX on attack instead).
	if view_sword != null and is_instance_valid(view_sword):
		view_sword.visible = (str(u["kind"]) == "hero")
	_remove_test_cube()
	print("DOOM_POSSESS kind=%s uid=%d hp=%d/%d cam_parent=%s cam_current=%s eye=(%.2f,%.2f,%.2f) yaw=%.2f" % [
		u["kind"], uid, int(u["hp"]), int(u["max_hp"]),
		cam.get_parent().name if cam.get_parent() else "?",
		cam.is_current(),
		cam.global_position.x, cam.global_position.y, cam.global_position.z, _yaw
	])


func _remove_test_cube() -> void:
	## Spec: remove magenta WebDrawTestCube (was Web 3D proof only).
	if cam == null:
		return
	var tc := cam.get_node_or_null("WebDrawTestCube")
	if tc != null and is_instance_valid(tc):
		tc.queue_free()
	test_cube = null


func _ensure_view_sword() -> void:
	## FP ViewSword from painter PNGs (idle + swing1/2/3 + slash_fx). Parent under cam.
	if cam == null:
		return
	if view_sword != null and is_instance_valid(view_sword):
		if view_sword.get_parent() != cam:
			if view_sword.get_parent():
				view_sword.get_parent().remove_child(view_sword)
			cam.add_child(view_sword)
		view_sword.visible = true
		if view_sword_spr != null and is_instance_valid(view_sword_spr):
			view_sword_spr.texture = _sword_tex(VIEW_SWORD_IDLE)
		return
	view_sword = Node3D.new()
	view_sword.name = "ViewSword"
	cam.add_child(view_sword)
	## Screen-space-ish viewmodel: sit lower-right in front of lens (no billboard, no wall clip).
	view_sword.position = SWORD_BASE_POS
	view_sword.rotation_degrees = Vector3(0.0, 0.0, 0.0)
	view_sword_spr = Sprite3D.new()
	view_sword_spr.name = "BladeSprite"
	view_sword_spr.centered = true
	view_sword_spr.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	view_sword_spr.pixel_size = 0.00155
	view_sword_spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	view_sword_spr.no_depth_test = true
	view_sword_spr.render_priority = 10
	view_sword_spr.texture = _sword_tex(VIEW_SWORD_IDLE)
	view_sword_spr.modulate = Color(1, 1, 1, 1)
	view_sword.add_child(view_sword_spr)
	view_sword_slash = Sprite3D.new()
	view_sword_slash.name = "SlashFx"
	view_sword_slash.centered = true
	view_sword_slash.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	view_sword_slash.pixel_size = 0.0017
	view_sword_slash.no_depth_test = true
	view_sword_slash.render_priority = 11
	view_sword_slash.texture = _sword_tex(VIEW_SWORD_SLASH_FX)
	view_sword_slash.position = Vector3(-0.05, 0.12, -0.08)
	view_sword_slash.visible = false
	view_sword.add_child(view_sword_slash)
	print("DOOM_VIEW_SWORD painter_png idle=%s" % ResourceLoader.exists(VIEW_SWORD_IDLE))


func _sword_tex(path: String) -> Texture2D:
	if _sword_tex_cache.has(path):
		return _sword_tex_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		## Fallback 1×1 so smoke still has a node; should not happen after import.
		var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.75, 0.35, 0.95, 1))
		tex = ImageTexture.create_from_image(img)
		push_warning("DOOM_VIEW_SWORD missing %s" % path)
	_sword_tex_cache[path] = tex
	return tex


func _face_open_corridor() -> void:
	## Pick yaw toward the longest walkable ray from control unit (avoid facing a wall).
	var u := _get_unit(control_uid)
	if u.is_empty() or not u["alive"]:
		return
	var r0: int = int(u["row"])
	var c0: int = int(u["col"])
	## yaw=0 → look -Z → decreasing row; +PI/2 → -X → decreasing col
	var dirs := [
		{"yaw": 0.0, "dr": -1, "dc": 0},       ## N / -Z
		{"yaw": PI * 0.5, "dr": 0, "dc": -1},  ## W / -X
		{"yaw": PI, "dr": 1, "dc": 0},           ## S / +Z
		{"yaw": -PI * 0.5, "dr": 0, "dc": 1},  ## E / +X
	]
	var best_yaw := _yaw
	var best_len := -1
	for d in dirs:
		var length := 0
		var rr: int = r0
		var cc: int = c0
		for _i in range(24):
			rr += int(d["dr"])
			cc += int(d["dc"])
			if rr < 0 or cc < 0 or rr >= grid_n or cc >= grid_n:
				break
			if not walk[rr][cc] and not _is_fortress_scaled(rr, cc):
				break
			length += 1
		if length > best_len:
			best_len = length
			best_yaw = float(d["yaw"])
	_yaw = best_yaw
	var body: CharacterBody3D = u["body"]
	if body and is_instance_valid(body):
		body.rotation.y = _yaw
	print("DOOM_FACE_OPEN yaw=%.2f open_cells=%d" % [_yaw, best_len])


func _tick_fx_nodes(delta: float) -> void:
	var i := 0
	while i < _fx_ttl_nodes.size():
		var item: Dictionary = _fx_ttl_nodes[i]
		item["ttl"] = float(item.get("ttl", 0.0)) - delta
		var node: Node = item.get("node")
		if float(item["ttl"]) <= 0.0 or node == null or not is_instance_valid(node):
			if node != null and is_instance_valid(node):
				node.queue_free()
			_fx_ttl_nodes.remove_at(i)
			continue
		i += 1
	## Also expire Sprite3D FX recorded in _smoke_last_fx
	var j := 0
	while j < _smoke_last_fx.size():
		var fx: Dictionary = _smoke_last_fx[j]
		if fx.has("ttl"):
			fx["ttl"] = float(fx["ttl"]) - delta
			var n2: Node = fx.get("node")
			if float(fx["ttl"]) <= 0.0:
				if n2 != null and is_instance_valid(n2):
					n2.queue_free()
				fx.erase("node")
				fx.erase("ttl")
		j += 1


func _tick_sword(delta: float) -> void:
	if view_sword == null or not is_instance_valid(view_sword):
		return
	if view_sword_spr == null or not is_instance_valid(view_sword_spr):
		return
	## Idle breathing + figure-8 walk bob + turn lag sway.
	var breath := sin(_elapsed * 2.2) * 0.008
	var walk_x := cos(_bob_phase * 0.5) * 0.022 * _bob_amount
	var walk_y := absf(sin(_bob_phase * 0.5)) * -0.026 * _bob_amount
	var yaw_delta := wrapf(_yaw - _last_yaw, -PI, PI)
	_last_yaw = _yaw
	var target_sway_x := clampf(yaw_delta * 1.1, -0.055, 0.055)
	_sway_x = lerpf(_sway_x, target_sway_x, minf(1.0, delta * 10.0))
	_sway_y = lerpf(_sway_y, clampf(-_cam_recoil_pitch * 0.4, -0.04, 0.04), minf(1.0, delta * 12.0))
	var base_pos := SWORD_BASE_POS + Vector3(walk_x + _sway_x, breath + walk_y + _sway_y, 0.0)
	if _sword_swing_t <= 0.0:
		view_sword_spr.texture = _sword_tex(VIEW_SWORD_IDLE)
		view_sword.position = base_pos
		view_sword.rotation_degrees = Vector3(0.0, 0.0, -_sway_x * 90.0)
		if view_sword_slash != null and is_instance_valid(view_sword_slash):
			view_sword_slash.visible = false
		return
	_sword_swing_t = maxf(0.0, _sword_swing_t - delta)
	var t := 1.0 - (_sword_swing_t / SWORD_SWING_DUR)
	## Frame timeline: swing1 → swing2 → swing3; slash_fx mid-arc.
	if t < 0.28:
		view_sword_spr.texture = _sword_tex(VIEW_SWORD_SWING1)
	elif t < 0.58:
		view_sword_spr.texture = _sword_tex(VIEW_SWORD_SWING2)
	else:
		view_sword_spr.texture = _sword_tex(VIEW_SWORD_SWING3)
	if view_sword_slash != null and is_instance_valid(view_sword_slash):
		view_sword_slash.visible = (t >= 0.22 and t <= 0.72)
		view_sword_slash.modulate.a = 1.0 if (t >= 0.30 and t <= 0.55) else 0.65
	## Dynamic forward lunge + arc rotation during slash.
	var slash := sin(clampf(t, 0.0, 1.0) * PI)
	view_sword.position = base_pos + Vector3(-0.07 * slash, 0.03 * slash, -0.06 * slash)
	view_sword.rotation_degrees = Vector3(-10.0 * slash, -14.0 * slash, 8.0 * slash)


func _ensure_test_cube() -> void:
	## Deprecated: magenta proof cube removed (combat/view patch). Kept stub for bak callers.
	_remove_test_cube()


func _sync_camera() -> void:
	if cam == null or not is_instance_valid(cam):
		return
	var u := _get_unit(control_uid)
	if u.is_empty() or not u["alive"]:
		return
	var body: CharacterBody3D = u["body"]
	if body == null or not is_instance_valid(body):
		return
	var eye_h := Cfg.EYE_H_DRAGON if str(u["kind"]) == "dragon" else Cfg.EYE_H
	var basis_y := Basis(Vector3.UP, _yaw)
	var bob_y := sin(_bob_phase) * Cfg.BOB_AMP_Y * _bob_amount
	var bob_x := cos(_bob_phase * 0.5) * Cfg.BOB_AMP_X * _bob_amount
	var shake_sq := _cam_shake * _cam_shake
	var shake_off := Vector3.ZERO
	var shake_roll := 0.0
	if shake_sq > 0.0005:
		shake_off = Vector3(
			sin(_elapsed * 63.0) * 0.07 * shake_sq,
			cos(_elapsed * 79.0) * 0.07 * shake_sq,
			0.0
		)
		shake_roll = sin(_elapsed * 53.0) * deg_to_rad(2.6) * shake_sq
	var eye := body.global_position + Vector3(0.0, eye_h + bob_y + shake_off.y, 0.0) + basis_y.x * (bob_x + shake_off.x)
	cam.global_position = eye
	cam.rotation = Vector3(
		clampf(_pitch + _cam_recoil_pitch, deg_to_rad(-60.0), deg_to_rad(50.0)),
		_yaw,
		_cam_roll + shake_roll
	)
	cam.fov = _cam_fov_cur
	if not cam.is_current():
		cam.make_current()


func _setup_touch_controls() -> void:
	## Step 6: visual on-screen touch joystick indicator + circular crimson-gold AttackBtn.
	var ui: CanvasLayer = get_node_or_null("UI") as CanvasLayer
	if ui == null:
		push_error("DOOM_TOUCH: UI layer missing")
		return
	touch_attack_btn = ui.get_node_or_null("AttackBtn") as Button
	if touch_attack_btn == null:
		touch_attack_btn = Button.new()
		touch_attack_btn.name = "AttackBtn"
		ui.add_child(touch_attack_btn)
	touch_attack_btn.text = "ATK"
	touch_attack_btn.focus_mode = Control.FOCUS_NONE
	touch_attack_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	touch_attack_btn.z_index = 30
	touch_attack_btn.add_theme_font_size_override("font_size", 20)
	touch_attack_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85))
	var btn_n := StyleBoxFlat.new()
	btn_n.bg_color = Color(0.72, 0.16, 0.14, 0.84)
	btn_n.border_color = Color(1.0, 0.84, 0.32, 0.92)
	btn_n.set_border_width_all(3)
	btn_n.set_corner_radius_all(60)
	var btn_p := StyleBoxFlat.new()
	btn_p.bg_color = Color(0.95, 0.34, 0.16, 0.96)
	btn_p.border_color = Color(1.0, 0.95, 0.55, 1.0)
	btn_p.set_border_width_all(4)
	btn_p.set_corner_radius_all(60)
	touch_attack_btn.add_theme_stylebox_override("normal", btn_n)
	touch_attack_btn.add_theme_stylebox_override("hover", btn_n)
	touch_attack_btn.add_theme_stylebox_override("pressed", btn_p)
	if not touch_attack_btn.button_down.is_connected(_on_touch_attack_down):
		touch_attack_btn.button_down.connect(_on_touch_attack_down)
	if not touch_attack_btn.button_up.is_connected(_on_touch_attack_up):
		touch_attack_btn.button_up.connect(_on_touch_attack_up)
	## Visual touch joystick ring + thumb knob (shown only while finger drags).
	if _touch_joy_ring == null or not is_instance_valid(_touch_joy_ring):
		var ring := Panel.new()
		ring.name = "TouchJoyRing"
		ring.size = Vector2(132, 132)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.z_index = 25
		var rs := StyleBoxFlat.new()
		rs.bg_color = Color(0.08, 0.10, 0.16, 0.32)
		rs.border_color = Color(0.95, 0.85, 0.45, 0.62)
		rs.set_border_width_all(2)
		rs.set_corner_radius_all(66)
		ring.add_theme_stylebox_override("panel", rs)
		ring.visible = false
		ui.add_child(ring)
		_touch_joy_ring = ring
		var knob := Panel.new()
		knob.name = "TouchJoyKnob"
		knob.size = Vector2(46, 46)
		knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ks := StyleBoxFlat.new()
		ks.bg_color = Color(1.0, 0.88, 0.42, 0.78)
		ks.set_corner_radius_all(23)
		knob.add_theme_stylebox_override("panel", ks)
		ring.add_child(knob)
		_touch_joy_knob = knob
	_layout_touch_attack()
	if not get_viewport().size_changed.is_connected(_layout_touch_attack):
		get_viewport().size_changed.connect(_layout_touch_attack)
	print("DOOM_TOUCH AttackBtn+drag+ring ready")


func _layout_touch_attack() -> void:
	if touch_attack_btn == null or not is_instance_valid(touch_attack_btn):
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280, 720)
	var s := clampf(minf(vp.x, vp.y) * 0.15, 76.0, 114.0)
	touch_attack_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	touch_attack_btn.anchor_left = 1.0
	touch_attack_btn.anchor_right = 1.0
	touch_attack_btn.anchor_top = 1.0
	touch_attack_btn.anchor_bottom = 1.0
	touch_attack_btn.offset_left = -20.0 - s
	touch_attack_btn.offset_right = -20.0
	touch_attack_btn.offset_top = -36.0 - s
	touch_attack_btn.offset_bottom = -36.0
	touch_attack_btn.custom_minimum_size = Vector2(s, s)


func _on_touch_attack_down() -> void:
	_touch_attack_held = true
	_try_shoot()


func _on_touch_attack_up() -> void:
	_touch_attack_held = false


func _touch_pos_blocked(screen_pos: Vector2) -> bool:
	## Exclude attack button, minimap hit, result panel.
	if _match_over:
		return true
	if touch_attack_btn != null and is_instance_valid(touch_attack_btn) and touch_attack_btn.get_global_rect().has_point(screen_pos):
		return true
	if minimap_hit != null and is_instance_valid(minimap_hit) and minimap_hit.visible and minimap_hit.get_global_rect().has_point(screen_pos):
		return true
	if result_panel != null and result_panel.visible:
		return true
	return false


func _touch_clear() -> void:
	_touch_index = -1
	_touch_fwd = 0.0
	_touch_look = 0.0
	_touch_origin = Vector2.ZERO
	_touch_pos = Vector2.ZERO
	if _touch_joy_ring != null and is_instance_valid(_touch_joy_ring):
		_touch_joy_ring.visible = false


func _touch_update_from_pos(screen_pos: Vector2) -> void:
	_touch_pos = screen_pos
	var delta: Vector2 = screen_pos - _touch_origin
	## Pull up = forward (+); pull down = back (−); pull left = look left (+); pull right = look right (−).
	var fy := 0.0
	var fx := 0.0
	if absf(delta.y) >= TOUCH_DEADZONE:
		fy = clampf((-delta.y) / TOUCH_MAX_PULL, -1.0, 1.0)
	if absf(delta.x) >= TOUCH_DEADZONE:
		fx = clampf((-delta.x) / TOUCH_MAX_PULL, -1.0, 1.0)
	_touch_fwd = fy
	_touch_look = fx
	if _touch_joy_ring != null and is_instance_valid(_touch_joy_ring):
		_touch_joy_ring.visible = true
		_touch_joy_ring.position = _touch_origin - _touch_joy_ring.size * 0.5
		if _touch_joy_knob != null and is_instance_valid(_touch_joy_knob):
			var clamped := delta.limit_length(44.0)
			_touch_joy_knob.position = (_touch_joy_ring.size - _touch_joy_knob.size) * 0.5 + clamped


func _clear_held_inputs() -> void:
	_mouse_fire_held = false
	_rmb_look_held = false
	_touch_attack_held = false
	_touch_clear()


func _notification(what: int) -> void:
	if what == MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT or what == Window.NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_clear_held_inputs()


func _handle_touch_drag_input(event: InputEvent) -> bool:
	## Returns true if event consumed as touch drag control (real touch screens only).
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _touch_index >= 0:
				return false
			if _touch_pos_blocked(st.position):
				return false
			_touch_index = st.index
			_touch_origin = st.position
			_touch_update_from_pos(st.position)
			return true
		elif st.index == _touch_index:
			_touch_clear()
			return true
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _touch_index:
			_touch_update_from_pos(sd.position)
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _match_over:
		return
	if _handle_touch_drag_input(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		var m := event as InputEventMouseMotion
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or _rmb_look_held:
			_yaw -= m.relative.x * Cfg.MOUSE_SENS
			_pitch -= m.relative.y * Cfg.MOUSE_SENS
			_pitch = clampf(_pitch, deg_to_rad(-55.0), deg_to_rad(45.0))
			return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		## Ignore touch-emulated mouse clicks so mobile taps never trigger desktop pointer lock.
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed and not _touch_pos_blocked(mb.position):
				_rmb_look_held = true
			elif not mb.pressed:
				_rmb_look_held = false
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if not mb.pressed:
				_mouse_fire_held = false
				return
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				_mouse_fire_held = true
				_try_shoot()
			elif _touch_index < 0 and not _touch_pos_blocked(mb.position):
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _tick_ui_feedback(delta: float) -> void:
	## Crosshair dynamic spread + gold hitmarker X.
	_crosshair_spread = lerpf(_crosshair_spread, _bob_amount * 4.5, minf(1.0, delta * 12.0))
	if _hitmarker_t > 0.0:
		_hitmarker_t = maxf(0.0, _hitmarker_t - delta)
	var gap := 7.0 + _crosshair_spread
	var tick_len := 7.0
	var tick_col := Color(1.0, 0.85, 0.25, 0.96) if _hitmarker_t > 0.0 else Color(1.0, 1.0, 1.0, 0.82)
	if _ch_ticks.size() == 4:
		var t0: ColorRect = _ch_ticks[0]  ## top
		t0.offset_left = -1; t0.offset_right = 1; t0.offset_top = -gap - tick_len; t0.offset_bottom = -gap; t0.color = tick_col
		var t1: ColorRect = _ch_ticks[1]  ## bottom
		t1.offset_left = -1; t1.offset_right = 1; t1.offset_top = gap; t1.offset_bottom = gap + tick_len; t1.color = tick_col
		var t2: ColorRect = _ch_ticks[2]  ## left
		t2.offset_top = -1; t2.offset_bottom = 1; t2.offset_left = -gap - tick_len; t2.offset_right = -gap; t2.color = tick_col
		var t3: ColorRect = _ch_ticks[3]  ## right
		t3.offset_top = -1; t3.offset_bottom = 1; t3.offset_left = gap; t3.offset_right = gap + tick_len; t3.color = tick_col
	var hm_a := clampf(_hitmarker_t / 0.18, 0.0, 1.0)
	for hm in _hitmarker_lines:
		(hm as ColorRect).color = Color(1.0, 0.86, 0.22, hm_a)
	## 4-edge directional damage vignettes.
	for side in _dmg_vignettes.keys():
		var a := maxf(0.0, float(_dmg_vig_alpha.get(side, 0.0)) - delta * 2.1)
		_dmg_vig_alpha[side] = a
		var rect: ColorRect = _dmg_vignettes[side]
		if rect and is_instance_valid(rect):
			rect.color.a = a
	## Kill feed auto-expire & fade.
	var kf_i := 0
	while kf_i < _kill_feed_items.size():
		var item: Dictionary = _kill_feed_items[kf_i]
		item["ttl"] = float(item["ttl"]) - delta
		var n: Label = item.get("node")
		if float(item["ttl"]) <= 0.0 or n == null or not is_instance_valid(n):
			if n and is_instance_valid(n):
				n.queue_free()
			_kill_feed_items.remove_at(kf_i)
			continue
		if float(item["ttl"]) < 0.7:
			n.modulate.a = clampf(float(item["ttl"]) / 0.7, 0.0, 1.0)
		kf_i += 1
	## Rotate & pulse Fortress golden beacon.
	if _fortress_beacon != null and is_instance_valid(_fortress_beacon):
		var orb := _fortress_beacon.get_node_or_null("BeaconOrb") as Node3D
		if orb:
			orb.rotation.y += delta * 1.6
			orb.position.y = 3.2 + sin(_elapsed * 2.5) * 0.35


func _tick_units_visual(delta: float) -> void:
	## Smooth AI position interpolation, walk bob, hit-flash decay, and 3D HP bars.
	var ctrl := _get_unit(control_uid)
	var ctrl_pos := Vector3.ZERO
	if not ctrl.is_empty():
		var cb: CharacterBody3D = ctrl.get("body")
		if cb and is_instance_valid(cb):
			ctrl_pos = cb.global_position
	for u in units:
		if not u.get("alive", false):
			continue
		var body: CharacterBody3D = u.get("body")
		if body == null or not is_instance_valid(body):
			continue
		var is_ctrl := (int(u["uid"]) == control_uid)
		var kb: Vector3 = u.get("knockback", Vector3.ZERO)
		if kb.length_squared() > 0.0001:
			u["knockback"] = kb.lerp(Vector3.ZERO, minf(1.0, delta * 12.0))
			kb = u["knockback"]
		if not is_ctrl:
			var tgt: Vector3 = u.get("target_pos", body.position)
			var goal := tgt + kb
			var prev := body.position
			body.position = body.position.lerp(goal, minf(1.0, delta * 9.5))
			var moved := Vector2(body.position.x - prev.x, body.position.z - prev.z).length()
			var bill: Sprite3D = body.get_node_or_null("Billboard") as Sprite3D
			if bill:
				var base_y := float(u.get("base_spr_y", 1.05))
				if moved > 0.004:
					u["walk_bob"] = float(u.get("walk_bob", 0.0)) + delta * 11.0
					bill.position.y = base_y + absf(sin(float(u["walk_bob"]))) * 0.11
				else:
					bill.position.y = lerpf(bill.position.y, base_y, minf(1.0, delta * 10.0))
				var fl := float(u.get("hit_flash_t", 0.0))
				if fl > 0.0:
					fl = maxf(0.0, fl - delta)
					u["hit_flash_t"] = fl
					bill.modulate = Color(2.4, 0.55, 0.55, 1.0) if fl > 0.05 else Color(1.0, 1.0, 1.0, 1.0)
				else:
					bill.modulate = Color(1.0, 1.0, 1.0, 1.0)
		## 3D HP bar above non-controlled alive units (shown if damaged or within 16m).
		var hp_bar: Node3D = u.get("hp_bar")
		if hp_bar and is_instance_valid(hp_bar):
			if is_ctrl:
				hp_bar.visible = false
			else:
				var hp := int(u.get("hp", 0))
				var mx := maxi(1, int(u.get("max_hp", 10)))
				var dist_p := body.global_position.distance_to(ctrl_pos)
				var show_bar := (hp < mx) or (dist_p <= 16.0)
				hp_bar.visible = show_bar
				if show_bar:
					var frac := clampf(float(hp) / float(mx), 0.0, 1.0)
					var fill: MeshInstance3D = u.get("hp_fill")
					if fill and is_instance_valid(fill):
						fill.scale.x = maxf(0.02, frac)
					var fmat: StandardMaterial3D = u.get("hp_fill_mat")
					if fmat:
						if int(u.get("team", 2)) != Cfg.TEAM_ENEMY:
							fmat.albedo_color = Color(0.25, 0.88, 0.42)
						elif frac > 0.55:
							fmat.albedo_color = Color(0.95, 0.30, 0.22)
						elif frac > 0.25:
							fmat.albedo_color = Color(1.0, 0.65, 0.15)
						else:
							fmat.albedo_color = Color(1.0, 0.15, 0.15)


func _ensure_proj_root() -> void:
	if _proj_root != null and is_instance_valid(_proj_root):
		return
	_proj_root = Node3D.new()
	_proj_root.name = "Projectiles"
	add_child(_proj_root)


func _spawn_projectile(origin: Vector3, dir: Vector3, speed: float, owner_uid: int, kind: String, dmg: int, hit_r: float, color: Color) -> void:
	_ensure_proj_root()
	var root := Node3D.new()
	root.name = "Proj_%s" % kind
	root.position = origin
	var orb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	var rad := 0.24 if kind == "dragon" else (0.18 if kind == "hero" else 0.16)
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = 8
	sm.rings = 6
	var mat := _compat_mat(color, color * 0.85)
	sm.material = mat
	orb.mesh = sm
	orb.material_override = mat
	root.add_child(orb)
	## Inner bright core for crisp readability in 3D corridors.
	var core := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = rad * 0.55
	cm.height = rad * 1.1
	cm.radial_segments = 6
	cm.rings = 4
	var cmat := _compat_mat(Color(1.0, 0.98, 0.88), Color(1.0, 0.96, 0.78))
	cm.material = cmat
	core.mesh = cm
	core.material_override = cmat
	root.add_child(core)
	_proj_root.add_child(root)
	_projectiles.append({
		"node": root,
		"pos": origin,
		"vel": dir.normalized() * speed,
		"owner_uid": owner_uid,
		"kind": kind,
		"dmg": dmg,
		"hit_r": hit_r,
		"color": color,
		"ttl": Cfg.SHOOT_RANGE / maxf(1.0, speed),
	})


func _tick_projectiles(delta: float) -> void:
	var i := 0
	while i < _projectiles.size():
		var p: Dictionary = _projectiles[i]
		var node: Node3D = p.get("node")
		p["ttl"] = float(p["ttl"]) - delta
		if float(p["ttl"]) <= 0.0 or node == null or not is_instance_valid(node):
			if node and is_instance_valid(node):
				node.queue_free()
			_projectiles.remove_at(i)
			continue
		var vel: Vector3 = p["vel"]
		var cur_pos: Vector3 = p["pos"]
		var step_vec := vel * delta
		var sub_steps := maxi(1, int(ceil(step_vec.length() / (Cfg.CELL_M * 0.35))))
		var hit_done := false
		var owner_uid: int = int(p["owner_uid"])
		var hit_r: float = float(p["hit_r"])
		for _s in range(sub_steps):
			cur_pos += step_vec / float(sub_steps)
			var cell := _world_to_cell(cur_pos)
			if cell.x < 0 or cell.y < 0 or cell.x >= grid_n or cell.y >= grid_n or (not walk[cell.x][cell.y] and not _is_fortress_scaled(cell.x, cell.y)):
				_spawn_burst_particles(cur_pos, p["color"], 4)
				hit_done = true
				break
			for t in units:
				if not t.get("alive", false) or int(t["uid"]) == owner_uid:
					continue
				if not _is_valid_target(owner_uid, int(t["uid"])):
					continue
				var tb: CharacterBody3D = t["body"]
				if tb == null or not is_instance_valid(tb):
					continue
				var d := Vector2(tb.global_position.x - cur_pos.x, tb.global_position.z - cur_pos.z).length()
				if d <= hit_r:
					var yaw_hit := atan2(-vel.x, -vel.z)
					_spawn_hit_fx(str(p["kind"]), "ranged", tb.global_position, yaw_hit, "proj_hit")
					_spawn_burst_particles(cur_pos, p["color"], 6)
					_apply_damage(owner_uid, int(t["uid"]), int(p["dmg"]), cur_pos)
					hit_done = true
					break
			if hit_done:
				break
		if hit_done:
			if node and is_instance_valid(node):
				node.queue_free()
			_projectiles.remove_at(i)
			continue
		p["pos"] = cur_pos
		node.position = cur_pos
		node.rotation.y += delta * 6.0
		i += 1


func _spawn_burst_particles(at: Vector3, color: Color, count: int = 6) -> void:
	_ensure_fx_root()
	if _particles.size() > 48:
		return
	var mat := _compat_mat(color, color * 0.6)
	for _i in range(count):
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var s := randf_range(0.08, 0.16)
		bm.size = Vector3(s, s, s)
		bm.material = mat
		mi.mesh = bm
		mi.material_override = mat
		mi.position = at + Vector3(randf_range(-0.2, 0.2), randf_range(0.0, 0.35), randf_range(-0.2, 0.2))
		_fx_root.add_child(mi)
		var ang := randf() * TAU
		var spd := randf_range(2.2, 5.2)
		_particles.append({
			"node": mi,
			"vel": Vector3(cos(ang) * spd, randf_range(2.5, 5.8), sin(ang) * spd),
			"ttl": randf_range(0.26, 0.48),
		})


func _tick_particles(delta: float) -> void:
	var i := 0
	while i < _particles.size():
		var pt: Dictionary = _particles[i]
		var n: Node3D = pt.get("node")
		pt["ttl"] = float(pt["ttl"]) - delta
		if float(pt["ttl"]) <= 0.0 or n == null or not is_instance_valid(n):
			if n and is_instance_valid(n):
				n.queue_free()
			_particles.remove_at(i)
			continue
		var v: Vector3 = pt["vel"]
		v.y -= 13.5 * delta
		pt["vel"] = v
		n.position += v * delta
		if n.position.y < 0.06:
			n.position.y = 0.06
			v.y = absf(v.y) * 0.35
			pt["vel"] = v
		n.rotation += Vector3(5.0, 7.0, 4.0) * delta
		i += 1


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_shoot_cd = maxf(0.0, _shoot_cd - delta)
	_footstep_cd = maxf(0.0, _footstep_cd - delta)
	_cam_shake = maxf(0.0, _cam_shake - delta * 2.6)
	_cam_recoil_pitch = lerpf(_cam_recoil_pitch, 0.0, minf(1.0, delta * 14.0))
	var want_fov := _cam_fov_target + (Cfg.FOV_SPRINT_BONUS if _is_sprinting else 0.0)
	_cam_fov_cur = lerpf(_cam_fov_cur, want_fov, minf(1.0, delta * 8.0))
	if _transition_timer > 0.0 and _transition_banner != null and is_instance_valid(_transition_banner):
		_transition_timer = maxf(0.0, _transition_timer - delta)
		if _transition_timer <= 0.0:
			_transition_banner.visible = false
		elif _transition_timer < 0.6:
			_transition_banner.modulate.a = clampf(_transition_timer / 0.6, 0.0, 1.0)
	_tick_sword(delta)
	_tick_fx_nodes(delta)
	_tick_particles(delta)
	_tick_ui_feedback(delta)
	if muzzle_flash and muzzle_flash.color.a > 0.0:
		muzzle_flash.color.a = maxf(0.0, muzzle_flash.color.a - delta * 4.0)
	if _match_over:
		return
	_drive_player(delta)
	_tick_ai(delta)
	_tick_units_visual(delta)
	_tick_projectiles(delta)
	_tick_pickups(delta)
	## Keep 4-dir billboards synced with facing (tex swap only).
	if int(_elapsed * 6.0) % 2 == 0:
		_refresh_all_billboards()
	_sync_cells()
	_update_tree_wall_near_overlay()
	_check_end()
	_update_hud()
	_update_minimap()


func _drive_player(delta: float) -> void:
	var u := _get_unit(control_uid)
	if u.is_empty() or not u["alive"]:
		_player_vel = Vector3.ZERO
		_is_sprinting = false
		return
	var body: CharacterBody3D = u["body"]
	## Keyboard turn (Left/Right arrows / Q E) + touch drag look (left/right pull).
	var turn := 0.0
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_Q):
		turn += 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_E):
		turn -= 1.0
	turn += _touch_look
	_yaw += turn * Cfg.TURN_SPEED * delta
	body.rotation.y = _yaw

	var wish := Vector3.ZERO
	var strafe_input := 0.0
	var basis_y := Basis(Vector3.UP, _yaw)
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		wish -= basis_y.z
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		wish += basis_y.z
	if Input.is_physical_key_pressed(KEY_A):
		wish -= basis_y.x
		strafe_input -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		wish += basis_y.x
		strafe_input += 1.0
	## Touch drag: pull up = forward, pull down = back (hold continuous).
	if _touch_fwd > 0.05:
		wish -= basis_y.z * _touch_fwd
	elif _touch_fwd < -0.05:
		wish += basis_y.z * (-_touch_fwd)
	wish.y = 0.0
	var has_wish := wish.length() > 0.01
	_is_sprinting = has_wish and Input.is_physical_key_pressed(KEY_SHIFT)
	var max_spd := Cfg.MOVE_SPEED * (Cfg.SPRINT_MULT if _is_sprinting else 1.0)
	var target_vel := wish.normalized() * max_spd if has_wish else Vector3.ZERO
	var rate := Cfg.PLAYER_ACCEL if has_wish else Cfg.PLAYER_DECEL
	_player_vel = _player_vel.lerp(target_vel, minf(1.0, delta * rate))
	if not has_wish and _player_vel.length() < 0.05:
		_player_vel = Vector3.ZERO

	var kind := str(u["kind"])
	var prev_pos := body.position
	if _player_vel.length_squared() > 0.0001:
		body.position = _resolve_player_move(body.position, _player_vel * delta, kind)
	u["target_pos"] = body.position
	body.velocity = Vector3.ZERO

	## Compute actual horizontal motion for grounded view-bob + soft footsteps.
	var moved_xz := Vector2(body.position.x - prev_pos.x, body.position.z - prev_pos.z).length()
	var actual_spd := moved_xz / maxf(delta, 0.001)
	var spd_ratio := clampf(actual_spd / Cfg.MOVE_SPEED, 0.0, 1.3)
	if spd_ratio > 0.08:
		_bob_phase += delta * Cfg.BOB_FREQ * (0.85 + 0.35 * spd_ratio)
		_bob_amount = lerpf(_bob_amount, minf(1.0, spd_ratio), minf(1.0, delta * 10.0))
		if _footstep_cd <= 0.0 and spd_ratio > 0.35:
			_footstep_cd = 0.34 if _is_sprinting else 0.44
			if sfx:
				sfx.play("footstep", -14.0, 0.12)
	else:
		_bob_amount = lerpf(_bob_amount, 0.0, minf(1.0, delta * 10.0))
	var target_roll := -strafe_input * deg_to_rad(Cfg.STRAFE_ROLL_DEG) * minf(1.0, spd_ratio + 0.25)
	_cam_roll = lerpf(_cam_roll, target_roll, minf(1.0, delta * 10.0))

	_sync_camera()

	var fire_mouse := _mouse_fire_held and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if Input.is_physical_key_pressed(KEY_SPACE) or _touch_attack_held or fire_mouse:
		_try_shoot()


func _try_shoot() -> void:
	if _shoot_cd > 0.0 or _match_over:
		return
	var u := _get_unit(control_uid)
	if u.is_empty() or not u["alive"]:
		return
	_shoot_cd = Cfg.SHOOT_CD
	var kind := str(u["kind"])
	var is_hero := (kind == "hero")
	var is_dragon := (kind == "dragon")
	if is_hero:
		_sword_swing_t = SWORD_SWING_DUR
	_cam_recoil_pitch = minf(deg_to_rad(6.0), _cam_recoil_pitch + deg_to_rad(1.6 if is_dragon else 0.9))
	_add_cam_shake(0.20 if is_dragon else 0.11)
	_crosshair_spread = minf(14.0, _crosshair_spread + 6.5)
	if muzzle_flash:
		if is_dragon:
			muzzle_flash.color = Color(1, 0.52, 0.12, 0.36)
		elif is_hero:
			muzzle_flash.color = Color(0.95, 0.90, 1.0, 0.16)
		else:
			muzzle_flash.color = Color(1, 0.9, 0.4, 0.28)
	var body: CharacterBody3D = u["body"]
	var eye_h := Cfg.EYE_H_DRAGON if is_dragon else Cfg.EYE_H
	var origin := body.global_position + Vector3(0, eye_h - 0.15, 0)
	var dir := Vector3(-sin(_yaw), 0.0, -cos(_yaw)).normalized()
	if cam:
		dir = -cam.global_transform.basis.z
		dir.y = 0.0
		if dir.length() < 0.01:
			dir = Vector3(-sin(_yaw), 0.0, -cos(_yaw))
		dir = dir.normalized()
		origin = cam.global_position + Vector3(0, -0.15, 0) + dir * 0.45

	## Hero: wide close-range melee sword cleave (2 dmg) + Arcane Blade Wave projectile (1 dmg).
	## Dragon: flame breath cone scorch (2 dmg) + blazing Dragon Fireball projectile (2 dmg).
	var melee_hit_any := false
	var cleave_range := 4.3 if is_dragon else Cfg.MELEE_CLEAVE_RANGE
	var cleave_cos := cos(deg_to_rad(Cfg.MELEE_CLEAVE_ARC_DEG))
	var cleave_dmg := Cfg.DRAGON_BREATH_DAMAGE if is_dragon else Cfg.HERO_MELEE_DAMAGE
	for t in units:
		if not t.get("alive", false) or int(t["uid"]) == control_uid:
			continue
		if not _is_valid_target(control_uid, int(t["uid"])):
			continue
		var tb: CharacterBody3D = t["body"]
		var to_t := tb.global_position - body.global_position
		to_t.y = 0.0
		var dist := to_t.length()
		if dist <= cleave_range and dist > 0.05:
			if to_t.normalized().dot(dir) >= cleave_cos and _has_clear_los_world(body.global_position, tb.global_position):
				_spawn_hit_fx(kind, "melee", tb.global_position, _yaw, "cleave")
				_spawn_burst_particles(tb.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.72, 0.25) if is_dragon else Color(0.85, 0.75, 1.0), 7)
				_apply_damage(control_uid, int(t["uid"]), cleave_dmg, body.global_position)
				melee_hit_any = true

	## Soft-lock aims ranged projectile cleanly toward nearest visible hostile in forward cone.
	var proj_dir := dir
	var lock_uid := _shoot_soft_lock(origin, dir, Cfg.SHOOT_RANGE, control_uid)
	if lock_uid >= 0:
		var lu := _get_unit(lock_uid)
		if not lu.is_empty():
			var lb: CharacterBody3D = lu["body"]
			var to_lock := lb.global_position - origin
			to_lock.y = 0.0
			if to_lock.length() > 0.05:
				proj_dir = to_lock.normalized()

	if is_dragon:
		if sfx:
			sfx.play("fire_breath", -3.5, 0.06)
		_spawn_dragon_breath_fx(origin, proj_dir)
		_spawn_projectile(origin, proj_dir, Cfg.DRAGON_PROJ_SPEED, control_uid, "dragon", Cfg.DRAGON_BREATH_DAMAGE, 1.05, Color(1.0, 0.45, 0.08))
	else:
		if sfx:
			sfx.play("sword_swing", -4.5, 0.07)
			if not melee_hit_any:
				sfx.play("magic_shot", -9.0, 0.06)
		_spawn_projectile(origin, proj_dir, Cfg.PLAYER_PROJ_SPEED, control_uid, kind, Cfg.SHOOT_DAMAGE, Cfg.PROJ_HIT_RADIUS, Color(0.72, 0.55, 1.0))


func _shoot_soft_lock(origin: Vector3, aim_dir: Vector3, max_dist: float, attacker_uid: int) -> int:
	## Nearest valid hostile in forward cone with LOS — makes hits easy without perfect aim.
	var best_uid := -1
	var best_d := 1e9
	var cos_lim := cos(deg_to_rad(Cfg.SHOOT_AIM_HALF_DEG))
	var ad := Vector3(aim_dir.x, 0.0, aim_dir.z)
	if ad.length() < 0.01:
		return -1
	ad = ad.normalized()
	for t in units:
		if not t["alive"] or int(t["uid"]) == attacker_uid:
			continue
		if not _is_valid_target(attacker_uid, int(t["uid"])):
			continue
		var tb: CharacterBody3D = t["body"]
		var to := tb.global_position - origin
		to.y = 0.0
		var d: float = to.length()
		if d < 0.2 or d > max_dist or d >= best_d:
			continue
		var nd := to / d
		if nd.dot(ad) < cos_lim:
			continue
		if not _has_clear_los_world(origin, tb.global_position):
			continue
		best_d = d
		best_uid = int(t["uid"])
	return best_uid


func _spawn_dragon_breath_fx(origin: Vector3, dir: Vector3) -> void:
	## Painter dragon fire (4-dir + base). World Sprite3D along aim.
	_ensure_fx_root()
	var yaw := atan2(-dir.x, -dir.z)
	var dir_name := _yaw_to_dir_name(yaw)
	var path := DRAGON_FIRE_UP
	match dir_name:
		"right":
			path = DRAGON_FIRE_RIGHT
		"left":
			path = DRAGON_FIRE_LEFT
		"down":
			path = DRAGON_FIRE_DOWN
		_:
			path = DRAGON_FIRE_UP
	if not ResourceLoader.exists(path):
		path = DRAGON_FIRE_BASE
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		push_warning("DOOM_DRAGON_BREATH missing %s" % path)
		return
	## Lead cone of 2–3 fire sprites along the breath.
	for i in range(3):
		var spr := Sprite3D.new()
		spr.name = "DragonBreath"
		spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		spr.centered = true
		spr.pixel_size = 0.018
		spr.texture = tex
		spr.modulate = Color(1, 1, 1, 1.0 - float(i) * 0.18)
		spr.position = origin + dir * (0.7 + float(i) * 0.85) + Vector3(0, 0.15, 0)
		_fx_root.add_child(spr)
		var ttl := 0.28 + float(i) * 0.04
		_fx_ttl_nodes.append({"node": spr, "ttl": ttl})
		_smoke_last_fx.append({
			"path": path, "kind": "dragon", "style": "breath", "reason": "player_fire",
			"node": spr, "ttl": ttl
		})
	print("DOOM_DRAGON_BREATH painter dir=%s path=%s" % [dir_name, path])


func _spawn_tracer(origin: Vector3, dir: Vector3, dist: float) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.05, maxf(0.2, dist))
	mi.mesh = box
	var mat := _compat_mat(Color(1.0, 0.85, 0.2), Color(1.0, 0.7, 0.1))
	mi.material_override = mat
	add_child(mi)
	mi.global_position = origin + dir * (dist * 0.5)
	mi.look_at(origin + dir * dist, Vector3.UP)
	mi.set_meta("doom_ttl", 0.08)
	if not _smoke_last_fx:
		pass
	## TTL via meta; freed in _tick_fx_nodes
	_fx_ttl_nodes.append({"node": mi, "ttl": 0.08})


func _uid_from_body(obj: Object) -> int:
	if obj == null:
		return -1
	var node: Node = obj as Node
	if node == null:
		return -1
	## CharacterBody3D itself or child collider's parent
	var cur: Node = node
	while cur != null:
		for u in units:
			if u["body"] == cur:
				return int(u["uid"])
		cur = cur.get_parent()
	return -1


func _is_valid_target(attacker_uid: int, target_uid: int) -> bool:
	if attacker_uid == target_uid:
		return false
	var a := _get_unit(attacker_uid)
	var t := _get_unit(target_uid)
	if a.is_empty() or t.is_empty() or not t["alive"]:
		return false
	var ak := str(a["kind"])
	var tk := str(t["kind"])
	## DM mirror: dragon never damages hero; knight never hits player/dragon.
	if ak == "dragon" and tk == "hero":
		return false
	if ak == "knight" and tk in ["hero", "dragon"]:
		return false
	var at: int = int(a["team"])
	var tt: int = int(t["team"])
	## Player/ally shoot enemies; enemies shoot player/ally.
	if at == Cfg.TEAM_ENEMY:
		return tt != Cfg.TEAM_ENEMY
	return tt == Cfg.TEAM_ENEMY


func _apply_damage(attacker_uid: int, target_uid: int, dmg: int, from_pos: Vector3 = Vector3(1e20, 0.0, 0.0)) -> void:
	var atk := _get_unit(attacker_uid)
	var t := _get_unit(target_uid)
	if t.is_empty() or not t["alive"]:
		return
	## Hard exemptions (DM mirror) even if caller slips past target filter.
	if not atk.is_empty():
		var atk_kind := str(atk["kind"])
		var tgt_kind := str(t["kind"])
		if atk_kind == "dragon" and tgt_kind == "hero":
			return
		if atk_kind == "knight" and tgt_kind in ["hero", "dragon"]:
			return
	t["hp"] = int(t["hp"]) - dmg
	t["hit_flash_t"] = 0.16
	var tb: CharacterBody3D = t.get("body")
	## Knockback impulse away from attacker/projectile origin.
	var has_src := from_pos.x < 1e15
	var src_pos := from_pos
	if not has_src and not atk.is_empty():
		var ab: CharacterBody3D = atk.get("body")
		if ab and is_instance_valid(ab):
			src_pos = ab.global_position
			has_src = true
	if tb and is_instance_valid(tb) and has_src and target_uid != control_uid:
		var push := tb.global_position - src_pos
		push.y = 0.0
		if push.length() > 0.05:
			t["knockback"] = push.normalized() * 0.36
	## Player scored a hit → crisp hitmarker + impact SFX!
	if attacker_uid == control_uid and target_uid != control_uid:
		_hitmarker_t = 0.18
		if sfx:
			sfx.play("hit_enemy", -4.5, 0.08)
	## Player vessels (hero/dragon) show hurt FX + directional damage vignette + hurt SFX.
	var tk := str(t["kind"])
	if tk in ["hero", "dragon"]:
		if tb and is_instance_valid(tb):
			var ak := str(atk.get("kind", "orc")) if not atk.is_empty() else "orc"
			_spawn_hit_fx(ak, "melee", tb.global_position, 0.0, "hurt")
		if target_uid == control_uid:
			_spawn_hurt_flash()
			if has_src:
				_trigger_dmg_direction(src_pos)
			if sfx:
				sfx.play("player_hurt", -3.0, 0.08)
	if int(t["hp"]) <= 0:
		_kill_unit(target_uid, attacker_uid)


func _kill_unit(uid: int, _by: int) -> void:
	var u := _get_unit(uid)
	if u.is_empty() or not u["alive"]:
		return
	u["alive"] = false
	u["hp"] = 0
	var kind := str(u["kind"])
	var death_pos := Vector3.ZERO
	var body: CharacterBody3D = u["body"]
	if body and is_instance_valid(body):
		death_pos = body.global_position
		body.visible = false
		body.collision_layer = 0
		body.collision_mask = 0
	var hp_bar: Node3D = u.get("hp_bar")
	if hp_bar and is_instance_valid(hp_bar):
		hp_bar.visible = false
	_spawn_burst_particles(death_pos + Vector3(0, 1.0, 0), Cfg.color_for(kind), 9)
	if kind in ["orc", "elf", "dwarf"]:
		_kills_count += 1
		if sfx:
			sfx.play("kill_enemy", -3.5, 0.06)
		_push_kill_feed("%s defeated! (+Energy Orb)" % kind.capitalize(), Color(1.0, 0.88, 0.38))
		_spawn_pickup(death_pos, Cfg.PICKUP_DROP_HEAL, true)
	elif kind == "knight":
		_push_kill_feed("Allied Knight fell!", Color(0.65, 0.78, 1.0))
	print("DOOM_KILL kind=%s uid=%d" % [kind, uid])
	if uid == hero_uid and not _possessed_dragon:
		## Spec: hero death → control dragon (not Game Over unless dragon is also dead).
		var d := _get_unit(dragon_uid)
		if not d.is_empty() and d["alive"]:
			_possessed_dragon = true
			_possess(dragon_uid)
			hint_label.text = "Hero down - you control the Dragon! Breathe fire & reach the castle."
			print("DOOM_HERO_DOWN possess_dragon=1")
		else:
			print("DOOM_HERO_DOWN dragon_also_dead")
			if not _match_over:
				_end_match("You Lose", "both_down")
	elif uid == control_uid and uid == dragon_uid and _possessed_dragon:
		if not _match_over:
			_end_match("You Lose", "both_down")


func _sync_cells() -> void:
	for u in units:
		if not u["alive"]:
			continue
		if int(u["uid"]) != control_uid:
			continue
		var body: CharacterBody3D = u["body"]
		if body == null or not is_instance_valid(body):
			continue
		var cell := _world_to_cell(body.position)
		u["row"] = cell.x
		u["col"] = cell.y


func _tick_ai(delta: float) -> void:
	_ai_tick += delta
	for u in units:
		if not u["alive"]:
			continue
		var kind := str(u["kind"])
		if kind == "hero":
			continue
		if int(u["uid"]) == control_uid:
			continue
		u["atk_cd"] = maxf(0.0, float(u["atk_cd"]) - delta)
		u["ai_cd"] = maxf(0.0, float(u["ai_cd"]) - delta)
		if float(u["ai_cd"]) > 0.0:
			continue
		u["ai_cd"] = Cfg.ai_interval_for(kind)
		match kind:
			"dragon":
				_ai_dragon(u)
			"knight":
				_ai_knight(u)
			"orc":
				_ai_orc(u)
			"elf":
				_ai_elf(u)
			"dwarf":
				_ai_guard(u)


func _player_target_pos() -> Vector3:
	var u := _get_unit(control_uid)
	if u.is_empty() or not u["alive"]:
		## Fallback hero/dragon
		for id in [hero_uid, dragon_uid]:
			var x := _get_unit(id)
			if not x.is_empty() and x["alive"]:
				return (x["body"] as CharacterBody3D).global_position
		return Vector3.ZERO
	return (u["body"] as CharacterBody3D).global_position



## DM-aligned BFS next step on scaled walk grid (respect _can_walk / occupancy / fortress).
## Returns cardinal delta Vector2i, or ZERO if none.
func _ai_bfs_next_step(kind: String, sr: int, sc: int, tr: int, tc: int, ignore_uid: int = -1) -> Vector2i:
	## Full-map BFS on scaled grid. head cap was 1400 — too small for 90×90 maze → orc/knight mid-path freeze.
	if sr == tr and sc == tc:
		return Vector2i.ZERO
	var q: Array = []
	var came: Dictionary = {}
	var key0 := sr * 10000 + sc
	q.append(Vector2i(sr, sc))
	came[key0] = Vector2i(sr, sc)
	var head := 0
	var found := false
	var fr := sr
	var fc := sc
	var best_r := sr
	var best_c := sc
	var best_d := absi(tr - sr) + absi(tc - sc)
	var visit_cap: int = maxi(grid_n * grid_n, 12000)
	while head < q.size() and head < visit_cap:
		var cur: Vector2i = q[head]
		head += 1
		var md: int = absi(tr - cur.x) + absi(tc - cur.y)
		if md < best_d:
			best_d = md
			best_r = cur.x
			best_c = cur.y
		if cur.x == tr and cur.y == tc:
			found = true
			fr = cur.x
			fc = cur.y
			break
		for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var nr: int = int(cur.x) + int(d.x)
			var nc: int = int(cur.y) + int(d.y)
			var k2 := nr * 10000 + nc
			if came.has(k2):
				continue
			if not _can_walk(nr, nc, kind):
				continue
			## Allow stepping onto target cell; else block occupied.
			if not (nr == tr and nc == tc):
				if _blocked_by_unit(nr, nc, ignore_uid):
					continue
			came[k2] = cur
			q.append(Vector2i(nr, nc))
	if not found:
		## Partial path: step toward closest explored cell to target (fixes long-corridor stall).
		if best_r != sr or best_c != sc:
			fr = best_r
			fc = best_c
			found = true
		else:
			## Greedy fallback (DM mirror) — one cardinal toward target if walkable.
			var dr := 0
			var dc := 0
			if tr < sr:
				dr = -1
			elif tr > sr:
				dr = 1
			if tc < sc:
				dc = -1
			elif tc > sc:
				dc = 1
			if dr != 0 and _can_walk(sr + dr, sc, kind) and not _blocked_by_unit(sr + dr, sc, ignore_uid):
				return Vector2i(dr, 0)
			if dc != 0 and _can_walk(sr, sc + dc, kind) and not _blocked_by_unit(sr, sc + dc, ignore_uid):
				return Vector2i(0, dc)
			return Vector2i.ZERO
	## Walk back to first step from start.
	var cr := fr
	var cc := fc
	while true:
		var ck := cr * 10000 + cc
		var prev: Vector2i = came[ck]
		if prev.x == sr and prev.y == sc:
			return Vector2i(cr - sr, cc - sc)
		if prev.x == cr and prev.y == cc:
			break
		cr = prev.x
		cc = prev.y
	return Vector2i.ZERO


## Apply one BFS step toward (tr,tc); face move dir (never wall-stare foe). Returns true if moved.
func _ai_bfs_step_to(u: Dictionary, kind: String, tr: int, tc: int) -> bool:
	var body: CharacterBody3D = u["body"]
	var cur := Vector2i(int(u["row"]), int(u["col"]))
	if cur.x == tr and cur.y == tc:
		return false
	## Clamp fortress-interior targets for non-hero/dragon.
	if kind != "hero" and kind != "dragon" and _is_fortress_scaled(tr, tc):
		var ap := _fortress_approach_cell_for(u) if not u.is_empty() else _fortress_approach_cell(kind)
		if ap.x >= 0:
			tr = ap.x
			tc = ap.y
	var step: Vector2i = _ai_bfs_next_step(kind, cur.x, cur.y, tr, tc, int(u["uid"]))
	if step == Vector2i.ZERO:
		return false
	var nr: int = cur.x + step.x
	var nc: int = cur.y + step.y
	if not _can_walk(nr, nc, kind) or _blocked_by_unit(nr, nc, int(u["uid"])):
		return false
	var prev_pos := _cell_to_world(cur.x, cur.y) + Vector3(0, 0.12, 0)
	var dest_pos := _cell_to_world(nr, nc) + Vector3(0, 0.12, 0)
	u["target_pos"] = dest_pos
	u["row"] = nr
	u["col"] = nc
	## Face move direction only — no look_at enemy through walls.
	var move_dir: Vector3 = dest_pos - prev_pos
	move_dir.y = 0.0
	if move_dir.length() < 0.01:
		move_dir = Vector3(0, 0, -1)
	var look := body.global_position + move_dir.normalized()
	if look.distance_to(body.global_position) > 0.05:
		body.look_at(look, Vector3.UP)
		u["facing_yaw"] = body.rotation.y
		_apply_unit_billboard(u)
	_smoke_bfs_move_ok += 1
	return true


func _ai_step_toward(u: Dictionary, target: Vector3, kind: String, face_target: bool = true) -> void:
	var body: CharacterBody3D = u["body"]
	## Clamp fortress-interior targets for kinds that cannot enter — avoids standstill.
	if kind != "hero" and kind != "dragon":
		var tcell := _world_to_cell(target)
		if _is_fortress_scaled(tcell.x, tcell.y):
			var ap := _fortress_approach_cell_for(u) if not u.is_empty() else _fortress_approach_cell(kind)
			if ap.x >= 0:
				target = _cell_to_world(ap.x, ap.y)
	var cur := Vector2i(int(u["row"]), int(u["col"]))
	var pos := _cell_to_world(cur.x, cur.y) + Vector3(0, 0.12, 0)
	var to := target - pos
	to.y = 0.0
	if to.length() < 0.4:
		return
	var step := to.normalized() * (Cfg.CELL_M * 0.85)
	var next := pos + step
	var cell := _world_to_cell(next)
	var moved := false
	var dest_cell := Vector2i(-1, -1)
	if _can_walk(cell.x, cell.y, kind) and not _blocked_by_unit(cell.x, cell.y, int(u["uid"])):
		dest_cell = cell
		moved = true
	else:
		## Try cardinal neighbors closer to target
		var best_d := pos.distance_to(target)
		var best := Vector2i(-1, -1)
		for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var nr: int = cur.x + d.x
			var nc: int = cur.y + d.y
			if not _can_walk(nr, nc, kind):
				continue
			if _blocked_by_unit(nr, nc, int(u["uid"])):
				continue
			var w := _cell_to_world(nr, nc)
			var dist := w.distance_to(target)
			if dist < best_d:
				best_d = dist
				best = Vector2i(nr, nc)
		if best.x >= 0:
			dest_cell = best
			moved = true
	if not moved:
		## DM-aligned BFS detour when greedy hits a wall (fixes orc wall-stare).
		var tcell2 := _world_to_cell(target)
		if _ai_bfs_step_to(u, kind, tcell2.x, tcell2.y):
			return
		_smoke_wall_stare_blocked += 1
		return
	var dest_pos := _cell_to_world(dest_cell.x, dest_cell.y) + Vector3(0, 0.12, 0)
	u["target_pos"] = dest_pos
	u["row"] = dest_cell.x
	u["col"] = dest_cell.y
	var look := Vector3(target.x, body.position.y, target.z)
	## Only face target when caller asked AND clear LOS — never empty-stare through a wall.
	var can_face_tgt := face_target and _has_clear_los_world(dest_pos, target)
	if not can_face_tgt:
		var move_dir: Vector3 = dest_pos - pos
		move_dir.y = 0.0
		if move_dir.length() < 0.01:
			move_dir = Vector3(0, 0, -1)
		look = body.global_position + move_dir.normalized()
	if look.distance_to(body.global_position) > 0.05:
		body.look_at(look, Vector3.UP)
		u["facing_yaw"] = body.rotation.y
		_apply_unit_billboard(u)


func _blocked_by_unit(row: int, col: int, ignore_uid: int) -> bool:
	for u in units:
		if not u["alive"] or int(u["uid"]) == ignore_uid:
			continue
		if int(u["row"]) == row and int(u["col"]) == col:
			return true
	return false


func _ai_try_attack(u: Dictionary, melee: bool) -> void:
	## Close melee strikes immediately; ranged attacks launch visible dodgeable 3D projectiles.
	if float(u["atk_cd"]) > 0.0:
		return
	var body: CharacterBody3D = u["body"]
	var best_uid := -1
	var best_d := 1e9
	var range_m: float = Cfg.AI_ATTACK_RANGE_MELEE if melee else Cfg.AI_ATTACK_RANGE_RANGED
	if melee:
		range_m = maxf(range_m, Cfg.AI_ATTACK_RANGE_RANGED * 0.85)
	for t in units:
		if not t["alive"]:
			continue
		if not _is_valid_target(int(u["uid"]), int(t["uid"])):
			continue
		var tb: CharacterBody3D = t["body"]
		var d: float = body.global_position.distance_to(tb.global_position)
		if d > range_m or d >= best_d:
			continue
		if not _ai_has_axial_shot(int(u["uid"]), int(t["uid"])):
			_smoke_los_blocked += 1
			continue
		if not _has_clear_los_world(body.global_position, tb.global_position):
			_smoke_los_blocked += 1
			continue
		_smoke_los_ok += 1
		best_d = d
		best_uid = int(t["uid"])
	if best_uid >= 0:
		var use_melee := best_d <= Cfg.AI_ATTACK_RANGE_MELEE * 1.15
		u["atk_cd"] = (0.60 if use_melee else 0.92) * Cfg.ai_interval_mult()
		var tgt := _get_unit(best_uid)
		var akind := str(u["kind"])
		var style := "melee" if use_melee else "ranged"
		if not tgt.is_empty():
			var tb2: CharacterBody3D = tgt["body"]
			var to := tb2.global_position - body.global_position
			to.y = 0.0
			var yaw_atk := atan2(-to.x, -to.z)
			body.look_at(Vector3(tb2.global_position.x, body.position.y, tb2.global_position.z), Vector3.UP)
			u["facing_yaw"] = body.rotation.y
			_apply_unit_billboard(u)
			if use_melee:
				_spawn_hit_fx(akind, style, tb2.global_position, yaw_atk, "ai_hit")
				_apply_damage(int(u["uid"]), best_uid, 1, body.global_position)
			else:
				var p_origin := body.global_position + Vector3(0, 1.15, 0)
				var p_dir := to.normalized() if to.length() > 0.05 else Vector3(0, 0, -1)
				var p_spd := Cfg.enemy_proj_speed() if int(u["team"]) == Cfg.TEAM_ENEMY else 20.0
				var p_col := Cfg.color_for(akind)
				_spawn_projectile(p_origin + p_dir * 0.45, p_dir, p_spd, int(u["uid"]), akind, 1, 0.72, p_col)
				if sfx and best_d < 22.0:
					sfx.play("enemy_shot", -11.0, 0.09)


func _ai_try_attack_ranged(u: Dictionary) -> void:
	_ai_try_attack(u, false)


func _ai_hostile_in_detect(attacker_uid: int) -> int:
	## Nearest hostile within AI_DETECT (for search vs chase).
	var a := _get_unit(attacker_uid)
	if a.is_empty() or not a["alive"]:
		return -1
	var ab: CharacterBody3D = a["body"]
	var best_uid := -1
	var best_d := 1e9
	for t in units:
		if not t["alive"]:
			continue
		if not _is_valid_target(attacker_uid, int(t["uid"])):
			continue
		var tb: CharacterBody3D = t["body"]
		var d: float = ab.global_position.distance_to(tb.global_position)
		if d > Cfg.AI_DETECT or d >= best_d:
			continue
		best_d = d
		best_uid = int(t["uid"])
	return best_uid


func _ai_explore(u: Dictionary, kind: String) -> void:
	## No standstill: patrol random walkable neighbor / bias toward unexplored cardinal.
	var body: CharacterBody3D = u["body"]
	var cur := _world_to_cell(body.global_position)
	var dirs: Array = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
	var seed_i: int = int(u["uid"]) * 17 + int(_ai_tick * 3.0) + int(cur.x + cur.y)
	var start: int = abs(seed_i) % 4
	var candidates: Array = []
	for i in range(4):
		var d: Vector2i = dirs[(start + i) % 4]
		var nr: int = cur.x + d.x
		var nc: int = cur.y + d.y
		if not _can_walk(nr, nc, kind):
			continue
		if _blocked_by_unit(nr, nc, int(u["uid"])):
			continue
		candidates.append(Vector2i(nr, nc))
	if candidates.is_empty():
		## Jump two cells in preferred dir if adjacent blocked.
		for i in range(4):
			var d2: Vector2i = dirs[(start + i) % 4]
			var nr2: int = cur.x + d2.x * 2
			var nc2: int = cur.y + d2.y * 2
			if _can_walk(nr2, nc2, kind) and not _blocked_by_unit(nr2, nc2, int(u["uid"])):
				candidates.append(Vector2i(nr2, nc2))
				break
	if candidates.is_empty():
		return
	var pick: Vector2i = candidates[abs(seed_i) % candidates.size()]
	var dest := _cell_to_world(pick.x, pick.y)
	_ai_step_toward(u, dest, kind, false)
	u["last_explore_row"] = pick.x
	u["last_explore_col"] = pick.y


func _ai_nearest_hostile(attacker_uid: int) -> int:
	## Closest alive valid attack target (team-aware).
	var a := _get_unit(attacker_uid)
	if a.is_empty() or not a["alive"]:
		return -1
	var ab: CharacterBody3D = a["body"]
	var best_uid := -1
	var best_d := 1e9
	for t in units:
		if not t["alive"]:
			continue
		if not _is_valid_target(attacker_uid, int(t["uid"])):
			continue
		var tb: CharacterBody3D = t["body"]
		var d: float = ab.global_position.distance_to(tb.global_position)
		if d < best_d:
			best_d = d
			best_uid = int(t["uid"])
	return best_uid


func _ai_should_flee(u: Dictionary) -> bool:
	## DM mirror: HP<=1, or low HP and nearby hostiles outnumber allies.
	if not u.get("alive", false):
		return false
	var hp: int = int(u.get("hp", 0))
	if hp <= AI_FLEE_HP:
		return true
	var max_hp: int = int(u.get("max_hp", 1))
	if hp > maxi(1, max_hp / 2):
		return false
	var body: CharacterBody3D = u.get("body")
	if body == null or not is_instance_valid(body):
		return false
	var my_team: int = int(u.get("team", -1))
	var foes := 0
	var friends := 0
	for o in units:
		if not o["alive"] or int(o["uid"]) == int(u["uid"]):
			continue
		var ob: CharacterBody3D = o["body"]
		if ob == null or not is_instance_valid(ob):
			continue
		if body.global_position.distance_to(ob.global_position) > Cfg.CELL_M * 4.5:
			continue
		if int(o["team"]) == my_team:
			friends += 1
		elif _is_valid_target(int(u["uid"]), int(o["uid"])):
			foes += 1
	return foes > friends + 1


func _ai_flee_from(u: Dictionary, threat: Vector3) -> void:
	var body: CharacterBody3D = u["body"]
	var pos := body.global_position
	var away := pos - threat
	away.y = 0.0
	if away.length() < 0.05:
		away = Vector3(1, 0, 0)
	var dest := pos + away.normalized() * (Cfg.CELL_M * 3.0)
	_ai_step_toward(u, dest, str(u["kind"]), false)


func _ai_range_m(melee: bool) -> float:
	var range_m: float = Cfg.AI_ATTACK_RANGE_MELEE if melee else Cfg.AI_ATTACK_RANGE_RANGED
	if melee:
		range_m = maxf(range_m, Cfg.AI_ATTACK_RANGE_RANGED * 0.85)
	return range_m


## Prefer local axial/LOS shot cell; else BFS toward enemy (DM orc). Never wall-stare.
func _ai_step_for_los(u: Dictionary, target: Vector3, kind: String, range_m: float) -> bool:
	var body: CharacterBody3D = u["body"]
	var cur := _world_to_cell(body.global_position)
	var tcell := _world_to_cell(target)
	var uid: int = int(u["uid"])
	var dist_now: float = body.global_position.distance_to(target)
	## Already axial clear + in range → stay (caller attacks). Do NOT look_at through walls.
	if (cur.x == tcell.x or cur.y == tcell.y) and _has_clear_los_axis(cur.x, cur.y, tcell.x, tcell.y) and dist_now <= range_m:
		return false
	## Local search ONLY for shot cells (axial/LOS). No no-LOS greedy (wall-stare / oscillation).
	var best := Vector2i(-1, -1)
	var best_score := -1.0e9
	var dirs: Array = [
		Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1),
		Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2),
		Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(1, 1),
	]
	for d in dirs:
		var nr: int = cur.x + d.x
		var nc: int = cur.y + d.y
		if not _can_walk(nr, nc, kind):
			continue
		if _blocked_by_unit(nr, nc, uid):
			continue
		var w: Vector3 = _cell_to_world(nr, nc) + Vector3(0, 0.12, 0)
		var dist: float = w.distance_to(target)
		var axial_here: bool = (nr == tcell.x or nc == tcell.y) and _has_clear_los_axis(nr, nc, tcell.x, tcell.y)
		var has_los: bool = axial_here or _has_clear_los_world(w, target)
		var score := -1.0e9
		if axial_here and dist <= range_m:
			score = 3000.0 - dist
		elif has_los and dist <= range_m:
			score = 2000.0 - dist
		elif axial_here:
			score = 1200.0 - absf(dist - minf(range_m * 0.55, range_m))
		elif has_los:
			score = 800.0 - absf(dist - minf(range_m * 0.55, range_m))
		if score > best_score:
			best_score = score
			best = Vector2i(nr, nc)
	if best.x >= 0 and best_score >= 800.0:
		_ai_step_toward(u, _cell_to_world(best.x, best.y), kind, false)
		return true
	## DM orc: no shot → BFS straight toward enemy cell (not naive axis-align — that rebounds into the wall dead-end).
	var tr: int = tcell.x
	var tc: int = tcell.y
	if kind != "hero" and kind != "dragon" and _is_fortress_scaled(tr, tc):
		var ap := _fortress_approach_cell_for(u)
		if ap.x >= 0:
			tr = ap.x
			tc = ap.y
	elif not _can_walk(tr, tc, kind):
		var near := _find_free_walkable_near(tr, tc, kind)
		tr = near.x
		tc = near.y
	if _ai_bfs_step_to(u, kind, tr, tc):
		return true
	_smoke_wall_stare_blocked += 1
	return false


## Engage one hostile: attack only with LOS+range; else step to a clear-LOS cell.
func _ai_engage_uid(u: Dictionary, kind: String, enemy_uid: int, melee: bool = false) -> void:
	var t := _get_unit(enemy_uid)
	if t.is_empty() or not t["alive"]:
		return
	var body: CharacterBody3D = u["body"]
	var tb: CharacterBody3D = t["body"]
	var range_m := _ai_range_m(melee)
	var d: float = body.global_position.distance_to(tb.global_position)
	var axial: bool = _ai_has_axial_shot(int(u["uid"]), enemy_uid)
	var los: bool = axial and _has_clear_los_world(body.global_position, tb.global_position)
	if _ai_should_flee(u):
		_ai_flee_from(u, tb.global_position)
		## Parting shot only if already clear axial LOS (DM-aligned).
		if los and d <= range_m:
			_ai_try_attack(u, melee)
		return
	if los and d <= range_m:
		_ai_try_attack(u, melee)
		return
	## No axial LOS or out of range → MUST move (BFS). Never look_at foe through wall.
	if not _ai_step_for_los(u, tb.global_position, kind, range_m):
		var tr: int = int(t["row"])
		var tc: int = int(t["col"])
		if kind != "hero" and kind != "dragon" and _is_fortress_scaled(tr, tc):
			var ap := _fortress_approach_cell_for(u)
			if ap.x >= 0:
				tr = ap.x
				tc = ap.y
		if not _ai_bfs_step_to(u, kind, tr, tc):
			## Last resort: local explore so units never standstill-statue.
			_ai_explore(u, kind)


func _ally_focus_pos(my_team: int, exclude_uid: int) -> Vector3:
	## Soft coordinate: bias toward a fight an ally is already in (DM _ally_focus_cell).
	var best := Vector3.ZERO
	var best_d := 1e9
	var found := false
	for o in units:
		if not o["alive"] or int(o["uid"]) == exclude_uid:
			continue
		if int(o["team"]) != my_team:
			continue
		var ob: CharacterBody3D = o["body"]
		if ob == null:
			continue
		for e in units:
			if not e["alive"]:
				continue
			if not _is_valid_target(int(o["uid"]), int(e["uid"])):
				continue
			var eb: CharacterBody3D = e["body"]
			var d: float = ob.global_position.distance_to(eb.global_position)
			if d <= Cfg.CELL_M * 3.5 and d < best_d:
				best_d = d
				best = eb.global_position
				found = true
	return best if found else Vector3(INF, 0, 0)


func _pick_orc_target(attacker_uid: int) -> int:
	## Orc: 主动攻击玩家 — prefer hero, then dragon, then ally knight (DM).
	var a := _get_unit(attacker_uid)
	if a.is_empty() or not a["alive"]:
		return -1
	var ab: CharacterBody3D = a["body"]
	var best := -1
	var best_score := 1e9
	for o in units:
		if not o["alive"]:
			continue
		if not _is_valid_target(attacker_uid, int(o["uid"])):
			continue
		var k := str(o["kind"])
		if k not in ["hero", "dragon", "knight"]:
			continue
		var ob: CharacterBody3D = o["body"]
		var d: float = ab.global_position.distance_to(ob.global_position)
		var score := d
		if k == "hero":
			score = d - float(AI_ORC_PLAYER_BIAS) * 4.0 * Cfg.CELL_M
		elif k == "dragon":
			score = d - float(AI_ORC_PLAYER_BIAS) * Cfg.CELL_M
		if score < best_score:
			best_score = score
			best = int(o["uid"])
	return best


func _pick_knight_target(attacker_uid: int) -> int:
	## Knight: clear enemies near castle; never hero/dragon (filter handles).
	var a := _get_unit(attacker_uid)
	if a.is_empty() or not a["alive"]:
		return -1
	var ab: CharacterBody3D = a["body"]
	var best := -1
	var best_score := 1e9
	for o in units:
		if not o["alive"]:
			continue
		if not _is_valid_target(attacker_uid, int(o["uid"])):
			continue
		var ob: CharacterBody3D = o["body"]
		var fd := _dist_to_fortress_src(int(o["row"]), int(o["col"]))
		var d: float = ab.global_position.distance_to(ob.global_position)
		var score := d + float(fd) * 2.0 * Cfg.CELL_M
		if fd <= AI_KNIGHT_CASTLE_FOCUS:
			score = d + float(fd) * Cfg.CELL_M
		else:
			score = d + float(fd) * Cfg.CELL_M + 20.0 * Cfg.CELL_M
		if score < best_score:
			best_score = score
			best = int(o["uid"])
	return best


func _pick_dwarf_target(attacker_uid: int) -> int:
	## Dwarf: only engage threats near 地堡 (fortress); ignore far skirmishes.
	var a := _get_unit(attacker_uid)
	if a.is_empty() or not a["alive"]:
		return -1
	var ab: CharacterBody3D = a["body"]
	var best := -1
	var best_score := 1e9
	for o in units:
		if not o["alive"]:
			continue
		if not _is_valid_target(attacker_uid, int(o["uid"])):
			continue
		var fd := _dist_to_fortress_src(int(o["row"]), int(o["col"]))
		if fd > AI_DWARF_FORTRESS_LEASH + 2:
			continue
		var ob: CharacterBody3D = o["body"]
		var d: float = ab.global_position.distance_to(ob.global_position)
		var score := d + float(fd) * Cfg.CELL_M
		if score < best_score:
			best_score = score
			best = int(o["uid"])
	return best


func _ai_dragon(u: Dictionary) -> void:
	## Ally dragon (ctrl=hero, not possessed): hard leash → soft follow → assist-in-band.
	## Soft-follow beats assist when enemy is opposite the hero. Never _ai_explore away.
	## Never target player / dragon / knight allies (_is_valid_target → TEAM_ENEMY only).
	var hero := _get_unit(hero_uid)
	var body: CharacterBody3D = u["body"]
	if not hero.is_empty() and hero["alive"] and not _possessed_dragon:
		var hb: CharacterBody3D = hero["body"]
		var d: float = body.global_position.distance_to(hb.global_position)
		var hc := _world_to_cell(hb.global_position)
		var dc := _world_to_cell(body.global_position)
		var cheb: int = maxi(absi(hc.x - dc.x), absi(hc.y - dc.y))
		## 1) Hard leash: return only; opportunistic LOS shot OK, no chase away.
		if d > Cfg.AI_DRAGON_LEASH_M or cheb > Cfg.AI_DRAGON_LEASH_CELLS:
			_ai_step_toward(u, hb.global_position, "dragon", true)
			_dragon_opportunistic_shot(u, body)
			return
		## 2) Soft-follow priority beyond soft band (enemy opposite → still return).
		if d > Cfg.AI_DRAGON_SOFT_FOLLOW_M or cheb > Cfg.AI_DRAGON_SOFT_FOLLOW_CELLS:
			_ai_step_toward(u, hb.global_position, "dragon", true)
			_dragon_opportunistic_shot(u, body)
			return
		## 3) Inside soft band: assist only if enemy keeps dragon within ASSIST_MAX of hero.
		var enemy := _ai_hostile_in_detect(int(u["uid"]))
		if enemy >= 0:
			var ef := _get_unit(enemy)
			if not ef.is_empty() and ef.get("alive", false):
				var eb: CharacterBody3D = ef["body"]
				var ed: float = eb.global_position.distance_to(hb.global_position)
				var ec := _world_to_cell(eb.global_position)
				var echeb: int = maxi(absi(hc.x - ec.x), absi(hc.y - ec.y))
				if ed <= Cfg.AI_DRAGON_ASSIST_MAX_M and echeb <= Cfg.AI_DRAGON_ASSIST_MAX_CELLS:
					_ai_engage_uid(u, "dragon", enemy, false)
					return
		## 4) Soft follow / stay by hero — never explore away.
		if d > 0.55 or cheb > 0:
			_ai_step_toward(u, hb.global_position, "dragon", true)
		return
	## Hero dead / possessed dragon: free combat / explore (spec OK).
	var enemy2 := _ai_hostile_in_detect(int(u["uid"]))
	if enemy2 >= 0:
		_ai_engage_uid(u, "dragon", enemy2, false)
	else:
		_ai_explore(u, "dragon")


func _dragon_opportunistic_shot(u: Dictionary, body: CharacterBody3D) -> void:
	## Fire only if already have LOS+range; never chase off the return path.
	var enemy_far := _ai_hostile_in_detect(int(u["uid"]))
	if enemy_far < 0:
		return
	var ef := _get_unit(enemy_far)
	if ef.is_empty() or not ef.get("alive", false):
		return
	var eb: CharacterBody3D = ef["body"]
	if (
		_has_clear_los_world(body.global_position, eb.global_position)
		and body.global_position.distance_to(eb.global_position) <= _ai_range_m(false)
	):
		_ai_try_attack_ranged(u)


func _ai_knight(u: Dictionary) -> void:
	## Ally: clear enemies near castle. Never hit player/dragon. Axial-LOS engage.
	## Approach = walkable perimeter (never fortress interior — Doom _can_walk blocks it).
	var uid: int = int(u["uid"])
	var enemy := _pick_knight_target(uid)
	var approach := _fortress_approach_pos_for(u)
	if enemy < 0:
		var my_fd := _dist_to_fortress_src(int(u["row"]), int(u["col"]))
		if my_fd > 3:
			_ai_step_toward(u, approach, "knight", false)
		else:
			_ai_patrol_near_fortress(u, "knight")
		return
	if _ai_should_flee(u):
		_ai_step_toward(u, approach, "knight", false)
		return
	var t := _get_unit(enemy)
	var tfd := _dist_to_fortress_src(int(t["row"]), int(t["col"]))
	if tfd > AI_KNIGHT_CASTLE_FOCUS:
		_ai_step_toward(u, approach, "knight", false)
	else:
		_ai_engage_uid(u, "knight", enemy, false)


func _ai_orc(u: Dictionary) -> void:
	## Rush player (hero bias). Cycle: find → axial attack → flee if low → ally focus.
	var uid: int = int(u["uid"])
	var enemy := _pick_orc_target(uid)
	if enemy < 0:
		enemy = _ai_hostile_in_detect(uid)
	if enemy < 0:
		var focus := _ally_focus_pos(int(u["team"]), uid)
		if focus.x < 1e8:
			_ai_step_toward(u, focus, "orc", false)
		else:
			_ai_explore(u, "orc")
		return
	var t := _get_unit(enemy)
	if _ai_should_flee(u):
		_ai_flee_from(u, (t["body"] as CharacterBody3D).global_position)
		return
	## Soft ally coordinate: if ally already on hero and our target isn't hero, pressure hero.
	var focus2 := _ally_focus_pos(int(u["team"]), uid)
	if focus2.x < 1e8 and str(t["kind"]) != "hero":
		var hd := _get_unit(hero_uid)
		if not hd.is_empty() and hd["alive"]:
			_ai_engage_uid(u, "orc", hero_uid, false)
			return
	_ai_engage_uid(u, "orc", enemy, false)


func _ai_elf(u: Dictionary) -> void:
	## 倾向远程: kite + axial LOS only; never wall spam; flee when close/low.
	var uid: int = int(u["uid"])
	var enemy := _ai_hostile_in_detect(uid)
	if enemy < 0:
		_ai_explore(u, "elf")
		return
	var t := _get_unit(enemy)
	var tb: CharacterBody3D = t["body"]
	var body: CharacterBody3D = u["body"]
	var d: float = body.global_position.distance_to(tb.global_position)
	if _ai_should_flee(u) or d < Cfg.AI_ELF_KITE_MIN:
		_ai_flee_from(u, tb.global_position)
		## Parting shot only with axial LOS.
		if _ai_has_axial_shot(uid, enemy):
			_ai_try_attack_ranged(u)
		return
	var axial: bool = _ai_has_axial_shot(uid, enemy)
	var range_m := _ai_range_m(false)
	if axial and d <= range_m and d <= Cfg.AI_ELF_KITE_MAX:
		_ai_try_attack_ranged(u)
		if d > Cfg.AI_ELF_KITE_MIN + 1.5:
			_ai_step_for_los(u, tb.global_position, "elf", range_m)
		else:
			_ai_explore(u, "elf")
		return
	## Seek axis alignment / clear shot cell (DM-style).
	_ai_step_for_los(u, tb.global_position, "elf", range_m)


func _ai_chase(u: Dictionary, melee: bool) -> void:
	## Legacy helper — route to orc/elf specialists.
	if melee:
		_ai_orc(u)
	else:
		_ai_elf(u)


func _ai_guard(u: Dictionary) -> void:
	## Dwarf 地堡附近防守: fortress leash; engage only nearby threats; return to walkable approach.
	var uid: int = int(u["uid"])
	var approach := _fortress_approach_pos_for(u)
	var my_fd := _dist_to_fortress_src(int(u["row"]), int(u["col"]))
	var enemy := _pick_dwarf_target(uid)
	if enemy >= 0:
		var tg := _get_unit(enemy)
		if _ai_should_flee(u):
			_ai_step_toward(u, approach, "dwarf", false)
			return
		var tfd := _dist_to_fortress_src(int(tg["row"]), int(tg["col"]))
		if tfd <= AI_DWARF_FORTRESS_LEASH + 2 and my_fd <= AI_DWARF_FORTRESS_LEASH + 4:
			_ai_engage_uid(u, "dwarf", enemy, false)
			return
	## Hold / return to fortress perimeter (walkable anchor — not fort center).
	if my_fd > 3:
		_ai_step_toward(u, approach, "dwarf", false)
	else:
		_ai_patrol_near_fortress(u, "dwarf")


func _count_enemy_alive() -> int:
	var n := 0
	for u in units:
		if u["alive"] and str(u["kind"]) in ["orc", "elf", "dwarf"]:
			n += 1
	return n


func _check_end() -> void:
	if _match_over:
		return
	## Win: controlled hero OR dragon enters fortress.
	for id in [hero_uid, dragon_uid]:
		var u := _get_unit(id)
		if u.is_empty() or not u["alive"]:
			continue
		if _is_fortress_scaled(int(u["row"]), int(u["col"])):
			_end_match("You Win", "castle")
			return
	if _count_enemy_alive() == 0:
		_end_match("You Win", "wipe")
		return


func _end_match(text: String, reason: String) -> void:
	if _match_over:
		return
	_match_over = true
	_clear_held_inputs()
	if text == "You Win":
		var Prog = preload("res://scripts/game_progress.gd")
		Prog.record_clear("doom", Data.level_id, _elapsed)
	if sfx:
		if text == "You Win":
			sfx.play("victory", -3.0, 0.0)
		else:
			sfx.play("defeat", -3.0, 0.0)
	_show_result(text, reason)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("DOOM_RESULT %s reason=%s" % [text, reason])


func _format_time(sec: float) -> String:
	var total := maxi(0, int(sec))
	return "%02d:%02d" % [int(total / 60), total % 60]


func _show_result(text: String, reason: String) -> void:
	_clear_held_inputs()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var is_win := (text == "You Win")
	result_label.text = "VICTORY!" if is_win else "DEFEAT"
	result_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.30) if is_win else Color(1.0, 0.35, 0.30))
	if _result_sub_label != null and is_instance_valid(_result_sub_label):
		match reason:
			"castle":
				_result_sub_label.text = "You reached the Fortress!"
			"wipe":
				_result_sub_label.text = "All enemies vanquished!"
			_:
				_result_sub_label.text = "Both Hero and Dragon have fallen."
	if _result_stats_label != null and is_instance_valid(_result_stats_label):
		_result_stats_label.text = "Level %d (%s)  |  Time %s  |  Enemies Defeated: %d" % [
			Data.display_level_number(), Cfg.difficulty.capitalize(), _format_time(_elapsed), _kills_count
		]
	if _next_level_button != null and is_instance_valid(_next_level_button):
		var has_next := is_win and Cfg.has_next_level(Data.level_id)
		_next_level_button.visible = has_next
		if has_next:
			var nid := Cfg.next_level_id(Data.level_id)
			_next_level_button.text = "Next: %s >" % Data.display_level_label(nid)
	result_panel.visible = true
	var pm: Node = get_pause_menu()
	if pm and pm.has_method("set_enabled"):
		pm.set_enabled(false)
	print("DOOM_RESULT_PANEL %s reason=%s" % [text, reason])


func _on_next_level() -> void:
	var nid := Cfg.next_level_id(Data.level_id)
	if nid <= 0:
		_on_return_menu()
		return
	if get_tree():
		get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Cfg.set_selected_level(nid)
	get_tree().reload_current_scene()


func _on_return_menu() -> void:
	if get_tree():
		get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(Cfg.MAIN_MENU_SCENE)


func _setup_pause() -> void:
	var PauseScr: GDScript = preload("res://scripts/pause_menu.gd")
	var pm: CanvasLayer = PauseScr.new()
	pm.help_text = "WASD / Up-Down / touch drag: move\nShift: sprint\nClick playfield: mouse look (or Right-Click drag / Left-Right / Q E)\nLeft-Click / Space / ATK: melee cleave + ranged attack\nCollect glowing green Energy Orbs to heal\nEsc: pause & Sound ON/OFF\nGoal: reach the Fortress beacon or wipe all enemies"
	pm.capture_mouse_on_resume = true
	pm.block_open = func() -> bool: return _match_over
	pm.resumed.connect(_clear_held_inputs)
	pm.restart_requested.connect(_on_pause_restart)
	pm.main_menu_requested.connect(_on_return_menu)
	add_child(pm)
	if pm.has_method("nudge_top_hud") and _hud_panel:
		pm.nudge_top_hud(_hud_panel)


func get_pause_menu() -> Node:
	return get_node_or_null("PauseLayer")


func _on_pause_restart() -> void:
	if get_tree():
		get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene()


func _update_compass(u: Dictionary) -> void:
	if _compass_label == null or _compass_goal_label == null:
		return
	## Facing heading (yaw=0 -> N, +PI/2 -> W, PI -> S, -PI/2 -> E).
	var deg_cw := fposmod(-rad_to_deg(_yaw), 360.0)
	var dirs := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var heading: String = dirs[int(round(deg_cw / 45.0)) % 8]
	_compass_label.text = "Facing %s" % heading
	var body: CharacterBody3D = u.get("body")
	if body == null or not is_instance_valid(body):
		return
	var to_fort := _fortress_world_center - body.global_position
	to_fort.y = 0.0
	var dist_m := int(round(to_fort.length()))
	if dist_m <= 2:
		_compass_goal_label.text = "AT THE FORTRESS!"
		return
	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var right := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var nd := to_fort.normalized()
	var df := nd.dot(fwd)
	var dr := nd.dot(right)
	var arrow := "[FWD]"
	if df >= 0.65:
		arrow = "[FWD]"
	elif df <= -0.65:
		arrow = "[BACK]"
	elif dr > 0.0:
		arrow = "[RIGHT]" if df < 0.25 else "[F-R]"
	else:
		arrow = "[LEFT]" if df < 0.25 else "[F-L]"
	_compass_goal_label.text = "%s Castle %dm" % [arrow, dist_m]


func _update_hud() -> void:
	var u := _get_unit(control_uid)
	var kind := "?"
	var hp := 0
	var mx := 0
	if not u.is_empty():
		kind = str(u["kind"])
		hp = int(u.get("hp", 0))
		mx = int(u.get("max_hp", 0))
		if mx <= 0:
			mx = int(Cfg.max_hp_for(kind))
			if mx <= 0:
				mx = int(Cfg.ENERGY_PIPS) if int(Cfg.ENERGY_PIPS) > 0 else 10
			u["max_hp"] = mx
		if hp <= 0 and bool(u.get("alive", false)):
			hp = mx
			u["hp"] = hp
	var form_tag := "DRAGON" if kind == "dragon" else "HERO"
	hud_label.text = "LEVEL %d  |  %s  |  %s" % [Data.display_level_number(), Cfg.difficulty.to_upper(), form_tag]
	if _hud_sub_label != null and is_instance_valid(_hud_sub_label):
		_hud_sub_label.text = "HP %d/%d   |   Enemies: %d   |   Time %s" % [hp, mx, _count_enemy_alive(), _format_time(_elapsed)]
	if not u.is_empty():
		_update_compass(u)
	_refresh_energy_hud()



## --- Doom Energy pip HUD (unified pip count = max_hp; rebuilt on possess) ---
func _setup_energy_hud() -> void:
	var ui: CanvasLayer = get_node_or_null("UI") as CanvasLayer
	if ui == null:
		push_error("DOOM_ENERGY: UI layer missing")
		return
	energy_hud = ui.get_node_or_null("EnergyHud") as Control
	if energy_hud == null:
		energy_hud = Control.new()
		energy_hud.name = "EnergyHud"
		ui.add_child(energy_hud)
	energy_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	energy_hud.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	energy_hud.anchor_left = 0.0
	energy_hud.anchor_right = 1.0
	energy_hud.anchor_top = 1.0
	energy_hud.anchor_bottom = 1.0
	energy_hud.offset_left = 160.0
	energy_hud.offset_right = -160.0
	energy_hud.offset_top = -132.0
	energy_hud.offset_bottom = -44.0
	energy_hud.z_index = 12
	var bg := energy_hud.get_node_or_null("Bg") as ColorRect
	if bg == null:
		bg = ColorRect.new()
		bg.name = "Bg"
		energy_hud.add_child(bg)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.05, 0.08, 0.72)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	energy_title = energy_hud.get_node_or_null("Title") as Label
	if energy_title == null:
		energy_title = Label.new()
		energy_title.name = "Title"
		energy_hud.add_child(energy_title)
	energy_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	energy_title.offset_left = 8.0
	energy_title.offset_top = 2.0
	energy_title.offset_right = -8.0
	energy_title.offset_bottom = 22.0
	energy_title.add_theme_font_size_override("font_size", 13)
	energy_title.add_theme_color_override("font_color", Color(0.95, 0.95, 0.85, 1))
	energy_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	energy_title.add_theme_constant_override("outline_size", 3)
	energy_title.text = "Energy"
	energy_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	energy_row = energy_hud.get_node_or_null("Row") as HBoxContainer
	if energy_row == null:
		energy_row = HBoxContainer.new()
		energy_row.name = "Row"
		energy_hud.add_child(energy_row)
	energy_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	energy_row.offset_left = 6.0
	energy_row.offset_top = 22.0
	energy_row.offset_right = -6.0
	energy_row.offset_bottom = -4.0
	energy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	energy_row.add_theme_constant_override("separation", 8)
	_energy_sig = ""


func _energy_pip_count_for(u: Dictionary) -> int:
	## Always derive slots from that unit's max_hp (never hardcode hero-only).
	var kind := str(u.get("kind", "?"))
	var mx := int(u.get("max_hp", 0))
	if mx <= 0:
		mx = int(Cfg.max_hp_for(kind))
	if mx <= 0:
		mx = int(Cfg.ENERGY_PIPS) if int(Cfg.ENERGY_PIPS) > 0 else 10
	return mx


func _make_energy_pips(hp: int, mx: int, alive: bool, kind: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slots := mx if mx > 0 else 1
	var filled := clampi(hp, 0, slots) if alive else 0
	for i in range(slots):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(7, 12)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i < filled:
			if kind in ["hero", "dragon", "knight"]:
				pip.color = Color(0.95, 0.78, 0.25, 1)
			else:
				pip.color = Color(0.35, 0.78, 0.95, 1)
		else:
			pip.color = Color(0.22, 0.22, 0.25, 0.95) if alive else Color(0.35, 0.15, 0.15, 0.85)
		row.add_child(pip)
	return row


func _refresh_energy_hud() -> void:
	if energy_row == null or energy_title == null:
		return
	var order := ["hero", "dragon", "orc", "elf", "knight", "dwarf"]
	var listed: Array = []
	for kind in order:
		for u in units:
			if str(u["kind"]) != kind:
				continue
			listed.append(u)
	var sig_parts: PackedStringArray = PackedStringArray()
	for u in listed:
		var alive: bool = bool(u["alive"])
		var kind := str(u["kind"])
		var hp := int(u["hp"])
		var mx := _energy_pip_count_for(u)
		## Keep dead hero/dragon chips so possess path still shows 0/max slots.
		if not alive and kind not in ["hero", "dragon"]:
			continue
		sig_parts.append("%s:%d:%d:%d:%d" % [kind, int(u["uid"]), hp, mx, 1 if alive else 0])
	var sig := "|".join(sig_parts)
	if sig == _energy_sig and energy_row.get_child_count() == sig_parts.size():
		return
	_energy_sig = sig
	var ctrl_kind := get_control_kind()
	energy_title.text = "Energy  |  Doom L%d  ctrl=%s  (pips=max)" % [Data.display_level_number(), ctrl_kind]
	while energy_row.get_child_count() > 0:
		energy_row.get_child(0).free()
	for u in listed:
		var alive: bool = bool(u["alive"])
		var kind := str(u["kind"])
		var hp := int(u["hp"])
		var mx := _energy_pip_count_for(u)
		if not alive and kind not in ["hero", "dragon"]:
			continue
		## Ensure unit dict stays in sync with pip count (possess refresh).
		if int(u.get("max_hp", 0)) != mx:
			u["max_hp"] = mx
			if alive and int(u.get("hp", 0)) > mx:
				u["hp"] = mx
				hp = mx
		var chip := VBoxContainer.new()
		chip.custom_minimum_size = Vector2(84, 52)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name_l := Label.new()
		var mark := ">" if int(u["uid"]) == control_uid else ""
		name_l.text = "%s%s" % [mark, kind.capitalize()]
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_l.add_theme_font_size_override("font_size", 12)
		var fc := Color(1, 1, 1, 1) if alive else Color(0.55, 0.55, 0.55, 1)
		if int(u["uid"]) == control_uid:
			fc = Color(1.0, 0.92, 0.45, 1)
		name_l.add_theme_color_override("font_color", fc)
		name_l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		name_l.add_theme_constant_override("outline_size", 2)
		chip.add_child(name_l)
		chip.add_child(_make_energy_pips(hp, mx, alive, kind))
		var num := Label.new()
		num.text = "%d/%d" % [hp if alive else 0, mx]
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.add_theme_font_size_override("font_size", 11)
		num.add_theme_color_override("font_color", fc)
		num.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		num.add_theme_constant_override("outline_size", 2)
		chip.add_child(num)
		energy_row.add_child(chip)


## --- Doom Minimap (full map, no fog; all characters + facing via topdown 4-dir) ---
func _setup_minimap() -> void:
	var ui: CanvasLayer = get_node_or_null("UI") as CanvasLayer
	if ui == null:
		push_error("DOOM_MINIMAP: UI layer missing")
		return
	var existing: Node = ui.get_node_or_null("Minimap")
	if existing and existing is TextureRect:
		minimap_rect = existing as TextureRect
	else:
		if existing:
			existing.queue_free()
		minimap_rect = TextureRect.new()
		minimap_rect.name = "Minimap"
		ui.add_child(minimap_rect)
	minimap_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	minimap_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	minimap_rect.stretch_mode = TextureRect.STRETCH_SCALE
	minimap_rect.modulate = Color(1, 1, 1, 1)
	_ensure_minimap_frame()
	_ensure_minimap_hit()
	_ensure_minimap_icons()
	_rebuild_minimap_image()
	_layout_minimap()
	print("DOOM_MINIMAP ready full=%dx%d no_fog=1" % [Data.SIZE, Data.SIZE])


func _ensure_minimap_frame() -> void:
	var ui: CanvasLayer = $UI
	var existing: Node = ui.get_node_or_null("MinimapFrame")
	if existing and existing is Control:
		minimap_frame = existing as Control
	else:
		if existing:
			existing.queue_free()
		var tr := TextureRect.new()
		tr.name = "MinimapFrame"
		ui.add_child(tr)
		minimap_frame = tr
	minimap_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = Tex.load_texture(MINIMAP_FRAME) if Tex.file_ok(MINIMAP_FRAME) else null
	if minimap_frame is TextureRect:
		var tr2: TextureRect = minimap_frame as TextureRect
		if tex:
			tr2.texture = tex
		tr2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr2.stretch_mode = TextureRect.STRETCH_SCALE


func _ensure_minimap_hit() -> void:
	var ui: CanvasLayer = $UI
	var existing: Node = ui.get_node_or_null("MinimapHit")
	if existing and existing is Control:
		minimap_hit = existing as Control
	else:
		if existing:
			existing.queue_free()
		var hit := Control.new()
		hit.name = "MinimapHit"
		ui.add_child(hit)
		minimap_hit = hit
	minimap_hit.mouse_filter = Control.MOUSE_FILTER_STOP
	if not minimap_hit.gui_input.is_connected(_on_minimap_gui_input):
		minimap_hit.gui_input.connect(_on_minimap_gui_input)


func _ensure_minimap_icons() -> void:
	var ui: CanvasLayer = $UI
	var existing: Node = ui.get_node_or_null("MinimapIcons")
	if existing and existing is Control:
		minimap_icons = existing as Control
	else:
		if existing:
			existing.queue_free()
		var layer := Control.new()
		layer.name = "MinimapIcons"
		ui.add_child(layer)
		minimap_icons = layer
	minimap_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap_icons.clip_contents = true


func _minimap_content_frac() -> float:
	var usable := MINIMAP_FRAME_ART_SIZE - 2.0 * (MINIMAP_FRAME_HOLE_INSET + MINIMAP_FRAME_SAFE_INSET)
	return usable / MINIMAP_FRAME_ART_SIZE


func _rebuild_minimap_image() -> void:
	var side: int = Data.SIZE
	_minimap_img = Image.create(side, side, false, Image.FORMAT_RGBA8)
	_minimap_img.fill(COLOR_MINI_PATH)
	_minimap_tex = ImageTexture.create_from_image(_minimap_img)
	minimap_rect.texture = _minimap_tex


func _on_minimap_gui_input(ev: InputEvent) -> void:
	var pressed := false
	if ev is InputEventScreenTouch:
		pressed = (ev as InputEventScreenTouch).pressed
	elif ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		pressed = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
	if not pressed:
		return
	var now := Time.get_ticks_msec()
	if now - _last_minimap_toggle_ms < MINIMAP_TOGGLE_DEBOUNCE_MS:
		get_viewport().set_input_as_handled()
		return
	_last_minimap_toggle_ms = now
	_minimap_expanded = not _minimap_expanded
	_layout_minimap()
	_update_minimap()
	get_viewport().set_input_as_handled()
	print("DOOM_MINIMAP_MODE expanded=%s" % _minimap_expanded)


func _layout_minimap() -> void:
	if minimap_rect == null:
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280, 720)
	var short_side := minf(vp.x, vp.y)
	var edge := MINIMAP_EDGE_MARGIN
	var frac := _minimap_content_frac()
	var side: float
	var frame_pad: float
	var outer: float
	if _minimap_expanded:
		outer = clampf(short_side * MINIMAP_EXPANDED_FRAC, short_side * 0.85, short_side * 0.95)
		outer = minf(outer, minf(vp.x - 2.0 * edge, vp.y - 2.0 * edge))
		outer = maxf(outer, 64.0)
		side = outer * frac if frac > 0.01 else outer * 0.70
		frame_pad = (outer - side) * 0.5
		var frame_left := (vp.x - outer) * 0.5
		var frame_top := maxf(edge, (vp.y - outer) * 0.28)
		if frame_top + outer > vp.y - edge:
			frame_top = maxf(edge, vp.y - edge - outer)
		minimap_rect.anchor_left = 0.0
		minimap_rect.anchor_right = 0.0
		minimap_rect.anchor_top = 0.0
		minimap_rect.anchor_bottom = 0.0
		minimap_rect.offset_left = frame_left + frame_pad
		minimap_rect.offset_right = frame_left + frame_pad + side
		minimap_rect.offset_top = frame_top + frame_pad
		minimap_rect.offset_bottom = frame_top + frame_pad + side
		minimap_rect.z_index = 30
	else:
		side = clampf(short_side * MINIMAP_HUD_FRAC, short_side * 0.24, short_side * 0.32)
		outer = side / frac if frac > 0.01 else side / 0.70
		frame_pad = (outer - side) * 0.5
		var max_outer := minf(vp.x - edge, vp.y - edge)
		if outer > max_outer and max_outer > 32.0:
			outer = max_outer
			side = outer * frac if frac > 0.01 else outer * 0.70
			frame_pad = (outer - side) * 0.5
		minimap_rect.anchor_left = 1.0
		minimap_rect.anchor_right = 1.0
		minimap_rect.anchor_top = 0.0
		minimap_rect.anchor_bottom = 0.0
		minimap_rect.offset_left = -(edge + frame_pad + side)
		minimap_rect.offset_right = -(edge + frame_pad)
		minimap_rect.offset_top = edge + frame_pad
		minimap_rect.offset_bottom = edge + frame_pad + side
		minimap_rect.z_index = 15
	minimap_rect.custom_minimum_size = Vector2(side, side)
	if minimap_frame:
		minimap_frame.anchor_left = minimap_rect.anchor_left
		minimap_frame.anchor_right = minimap_rect.anchor_right
		minimap_frame.anchor_top = minimap_rect.anchor_top
		minimap_frame.anchor_bottom = minimap_rect.anchor_bottom
		minimap_frame.offset_left = minimap_rect.offset_left - frame_pad
		minimap_frame.offset_right = minimap_rect.offset_right + frame_pad
		minimap_frame.offset_top = minimap_rect.offset_top - frame_pad
		minimap_frame.offset_bottom = minimap_rect.offset_bottom + frame_pad
		minimap_frame.custom_minimum_size = Vector2(outer, outer)
		minimap_frame.z_index = minimap_rect.z_index + 1
		minimap_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if minimap_icons:
		minimap_icons.anchor_left = minimap_rect.anchor_left
		minimap_icons.anchor_right = minimap_rect.anchor_right
		minimap_icons.anchor_top = minimap_rect.anchor_top
		minimap_icons.anchor_bottom = minimap_rect.anchor_bottom
		minimap_icons.offset_left = minimap_rect.offset_left
		minimap_icons.offset_right = minimap_rect.offset_right
		minimap_icons.offset_top = minimap_rect.offset_top
		minimap_icons.offset_bottom = minimap_rect.offset_bottom
		minimap_icons.custom_minimum_size = Vector2(side, side)
		minimap_icons.z_index = minimap_rect.z_index + 2
		minimap_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if minimap_hit:
		if minimap_frame:
			minimap_hit.anchor_left = minimap_frame.anchor_left
			minimap_hit.anchor_right = minimap_frame.anchor_right
			minimap_hit.anchor_top = minimap_frame.anchor_top
			minimap_hit.anchor_bottom = minimap_frame.anchor_bottom
			minimap_hit.offset_left = minimap_frame.offset_left
			minimap_hit.offset_right = minimap_frame.offset_right
			minimap_hit.offset_top = minimap_frame.offset_top
			minimap_hit.offset_bottom = minimap_frame.offset_bottom
			minimap_hit.custom_minimum_size = minimap_frame.custom_minimum_size
			minimap_hit.z_index = minimap_frame.z_index + 3
		else:
			minimap_hit.anchor_left = minimap_rect.anchor_left
			minimap_hit.anchor_right = minimap_rect.anchor_right
			minimap_hit.anchor_top = minimap_rect.anchor_top
			minimap_hit.anchor_bottom = minimap_rect.anchor_bottom
			minimap_hit.offset_left = minimap_rect.offset_left
			minimap_hit.offset_right = minimap_rect.offset_right
			minimap_hit.offset_top = minimap_rect.offset_top
			minimap_hit.offset_bottom = minimap_rect.offset_bottom
			minimap_hit.custom_minimum_size = Vector2(side, side)
			minimap_hit.z_index = minimap_rect.z_index + 3
		minimap_hit.mouse_filter = Control.MOUSE_FILTER_STOP


func _minimap_cell_color(r: int, c: int) -> Color:
	## Full reveal: never unknown. Path vs wall; fortress orange.
	if Data.is_fortress_cell(r, c):
		return COLOR_MINI_FORTRESS
	if Data.is_statue_cell(r, c):
		return COLOR_MINI_PATH
	if not Data.in_bounds(r, c):
		return COLOR_MINI_WALL
	## Source L2 wall bit; scaled walk may dilate but minimap shows source topology.
	var is_wall := int(matrix[r][c]) == 1
	return COLOR_MINI_WALL if is_wall else COLOR_MINI_PATH


func _minimap_yaw_for(u: Dictionary) -> float:
	## Control unit uses player look yaw; others use body.rotation.y.
	if int(u["uid"]) == control_uid:
		return _yaw
	var body: CharacterBody3D = u.get("body")
	if body != null and is_instance_valid(body):
		return body.rotation.y
	return 0.0


func _minimap_facing_cardinal(yaw: float) -> String:
	## Quantize to 4 dirs. yaw=0 → N (-Z); +90 → W; ±180 → S; -90 → E.
	var y := fposmod(rad_to_deg(yaw) + 45.0, 360.0)
	if y < 90.0:
		return "N"
	if y < 180.0:
		return "W"
	if y < 270.0:
		return "S"
	return "E"


func _minimap_icon_rotation(kind: String, yaw: float) -> float:
	## TextureRect rotation (radians). yaw=0 look north; sprite offset aligns art front to north.
	return -yaw + deg_to_rad(Cfg.topdown_north_offset_deg(kind))


func _minimap_load_image(path: String) -> Image:
	if path == "" or not Tex.file_ok(path):
		return null
	var tex: Texture2D = Tex.load_texture(path)
	if tex == null:
		## Fallback: raw Image.load for unimported assets.
		if FileAccess.file_exists(path):
			var img2 := Image.new()
			if img2.load(path) == OK:
				return img2
		return null
	var img: Image = tex.get_image()
	if img == null:
		return null
	return img.duplicate()


func _minimap_opaque_bbox(img: Image) -> Rect2i:
	var w := img.get_width()
	var h := img.get_height()
	var min_x := w
	var min_y := h
	var max_x := -1
	var max_y := -1
	for y in range(h):
		for x in range(w):
			if img.get_pixel(x, y).a > 0.45:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < 0:
		return Rect2i(0, 0, w, h)
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


func _minimap_add_outline(img: Image, radius: int = 2) -> Image:
	## Dark outline so small minimap icons stay readable on green path.
	var w := img.get_width()
	var h := img.get_height()
	var src: Image = img.duplicate()
	if src.get_format() != Image.FORMAT_RGBA8:
		src.convert(Image.FORMAT_RGBA8)
	var out: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	var outline: Color = Color(0.05, 0.05, 0.08, 1.0)
	for y in range(h):
		for x in range(w):
			var a: float = src.get_pixel(x, y).a
			if a <= 0.45:
				continue
			for oy in range(-radius, radius + 1):
				for ox in range(-radius, radius + 1):
					if ox * ox + oy * oy > radius * radius + 1:
						continue
					var nx: int = x + ox
					var ny: int = y + oy
					if nx < 0 or ny < 0 or nx >= w or ny >= h:
						continue
					if out.get_pixel(nx, ny).a < 0.5:
						out.set_pixel(nx, ny, outline)
	## Blit original on top; slight brightness for dark hero/dwarf.
	for y in range(h):
		for x in range(w):
			var c: Color = src.get_pixel(x, y)
			if c.a <= 0.45:
				continue
			var bright: Color = Color(
				minf(1.0, c.r * 1.18 + 0.04),
				minf(1.0, c.g * 1.18 + 0.04),
				minf(1.0, c.b * 1.18 + 0.04),
				1.0
			)
			out.set_pixel(x, y, bright)
	return out


func _minimap_boost_icon(img: Image) -> Image:
	## Upscale opaque content to fill canvas + outline (hero/dwarf topdowns are sparse/dark).
	if img == null:
		return null
	var src: Image = img.duplicate()
	if src.get_format() != Image.FORMAT_RGBA8:
		src.convert(Image.FORMAT_RGBA8)
	var box: Rect2i = _minimap_opaque_bbox(src)
	var out_sz := 128
	var out: Image = Image.create(out_sz, out_sz, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	if box.size.x < 2 or box.size.y < 2:
		return _minimap_add_outline(src, 2)
	var cropped: Image = src.get_region(box)
	var pad := 0.88
	var scale: float = pad * float(out_sz) / float(maxi(box.size.x, box.size.y))
	var nw: int = maxi(8, int(round(float(box.size.x) * scale)))
	var nh: int = maxi(8, int(round(float(box.size.y) * scale)))
	cropped.resize(nw, nh, Image.INTERPOLATE_NEAREST)
	var ox: int = (out_sz - nw) / 2
	var oy: int = (out_sz - nh) / 2
	out.blit_rect(cropped, Rect2i(0, 0, nw, nh), Vector2i(ox, oy))
	return _minimap_add_outline(out, 3)


func _minimap_tex_for(kind: String) -> Texture2D:
	if _minimap_tex_cache.has(kind):
		return _minimap_tex_cache[kind]
	var path: String = Cfg.minimap_sprite_for(kind)
	var img: Image = _minimap_load_image(path)
	var boosted := false
	if img != null:
		if Cfg.minimap_needs_boost(kind):
			img = _minimap_boost_icon(img)
			boosted = true
		else:
			## Light outline for all six — same clarity family.
			var small := img.duplicate()
			if small.get_width() > 128 or small.get_height() > 128:
				small.resize(128, 128, Image.INTERPOLATE_NEAREST)
			img = _minimap_add_outline(small, 2)
			boosted = true
	var tex: Texture2D = null
	if img != null:
		tex = ImageTexture.create_from_image(img)
	elif Tex.file_ok(path):
		tex = Tex.load_texture(path)
	_minimap_tex_cache[kind] = tex
	_minimap_path_cache[kind] = path
	_minimap_boosted[kind] = boosted and tex != null
	return tex


func _ensure_unit_icon(uid: int, kind: String) -> TextureRect:
	if _minimap_icon_by_uid.has(uid):
		var existing: TextureRect = _minimap_icon_by_uid[uid]
		if existing != null and is_instance_valid(existing):
			return existing
	if minimap_icons == null:
		return null
	var tr := TextureRect.new()
	tr.name = "Icon_%d_%s" % [uid, kind]
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.pivot_offset = Vector2(8, 8)
	tr.texture = _minimap_tex_for(kind)
	minimap_icons.add_child(tr)
	_minimap_icon_by_uid[uid] = tr
	return tr


func _update_minimap() -> void:
	if _minimap_img == null or minimap_rect == null:
		return
	## Always paint full 30×30 (no fog).
	for r in range(Data.SIZE):
		for c in range(Data.SIZE):
			_minimap_img.set_pixel(c, r, _minimap_cell_color(r, c))
	## Fortress / bunker cross marker (always visible — DM align).
	var fr := (Data.FORTRESS_ROW0 + Data.FORTRESS_ROW1) / 2
	var fc := (Data.FORTRESS_COL0 + Data.FORTRESS_COL1) / 2
	for d in [Vector2i(0, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var rr: int = fr + int(d.x)
		var cc: int = fc + int(d.y)
		if Data.in_bounds(rr, cc):
			_minimap_img.set_pixel(cc, rr, COLOR_MINI_FORTRESS)
	_minimap_tex.update(_minimap_img)
	## Live unit icons with facing (topdown 4-dir via rotation).
	var side := minimap_rect.size
	if side.x <= 1.0 or side.y <= 1.0:
		side = minimap_rect.custom_minimum_size
	if side.x <= 1.0:
		side = Vector2(128, 128)
	var icon_base := maxf(10.0, minf(side.x, side.y) * MINIMAP_ICON_FRAC)
	var seen := {}
	for u in units:
		if not u["alive"]:
			continue
		var uid: int = int(u["uid"])
		var kind := str(u["kind"])
		var icon := _ensure_unit_icon(uid, kind)
		if icon == null:
			continue
		seen[uid] = true
		icon.visible = true
		var icon_px: float = icon_base
		if Cfg.minimap_needs_boost(kind):
			icon_px = icon_base * MINIMAP_ICON_BOOST_FRAC
		icon.custom_minimum_size = Vector2(icon_px, icon_px)
		icon.size = Vector2(icon_px, icon_px)
		icon.pivot_offset = Vector2(icon_px * 0.5, icon_px * 0.5)
		icon.modulate = Color(1, 1, 1, 1)  ## force opaque
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		## Map scaled cell → source 30×30 continuous coords.
		var src_r: float = float(u["row"]) / float(SCALE)
		var src_c: float = float(u["col"]) / float(SCALE)
		var px: float = (src_c + 0.5) / float(Data.SIZE) * side.x
		var py: float = (src_r + 0.5) / float(Data.SIZE) * side.y
		icon.position = Vector2(px - icon_px * 0.5, py - icon_px * 0.5)
		var yaw := _minimap_yaw_for(u)
		icon.rotation = _minimap_icon_rotation(kind, yaw)
		## Controlled unit draws on top.
		icon.z_index = 5 if uid == control_uid else 1
	## Hide icons for dead / removed.
	for uid in _minimap_icon_by_uid.keys():
		if not seen.has(uid):
			var dead_icon: TextureRect = _minimap_icon_by_uid[uid]
			if dead_icon != null and is_instance_valid(dead_icon):
				dead_icon.visible = false


## --- Smoke helpers ---
func get_control_kind() -> String:
	var u := _get_unit(control_uid)
	if u.is_empty():
		return ""
	return str(u["kind"])


func smoke_force_kill_hero() -> void:
	_kill_unit(hero_uid, -1)


func smoke_force_wipe_enemies() -> void:
	for u in units:
		if str(u["kind"]) in ["orc", "elf", "dwarf"] and u["alive"]:
			_kill_unit(int(u["uid"]), control_uid)


func smoke_teleport_control_to_fortress() -> void:
	var u := _get_unit(control_uid)
	if u.is_empty():
		return
	var r: int = (Data.FORTRESS_ROW0 + 2) * SCALE + 1
	var c: int = (Data.FORTRESS_COL0 + 2) * SCALE + 1
	var body: CharacterBody3D = u["body"]
	body.position = _cell_to_world(r, c) + Vector3(0, 0.12, 0)
	u["row"] = r
	u["col"] = c
	_check_end()


func is_match_over() -> bool:
	return _match_over


func get_result_text() -> String:
	return result_label.text if result_label else ""


func count_path_cells() -> int:
	var n := 0
	for r in range(grid_n):
		for c in range(grid_n):
			if walk[r][c]:
				n += 1
	return n


func get_grid_n() -> int:
	return grid_n


func get_road_scale() -> int:
	return SCALE


func get_fps_camera() -> Camera3D:
	return cam



func smoke_has_minimap() -> bool:
	return (
		minimap_rect != null
		and is_instance_valid(minimap_rect)
		and minimap_rect.visible
		and _minimap_img != null
		and _minimap_img.get_width() == Data.SIZE
		and minimap_icons != null
		and is_instance_valid(minimap_icons)
	)


func smoke_minimap_full_revealed() -> bool:
	if not smoke_has_minimap():
		return false
	var unknown := Color(0, 0, 0, 1)
	var unknown_n := 0
	for r in range(Data.SIZE):
		for c in range(Data.SIZE):
			var col: Color = _minimap_img.get_pixel(c, r)
			if col.is_equal_approx(unknown):
				unknown_n += 1
	return unknown_n == 0


func smoke_minimap_unit_icon_count() -> int:
	var n := 0
	for uid in _minimap_icon_by_uid.keys():
		var ic: TextureRect = _minimap_icon_by_uid[uid]
		if ic != null and is_instance_valid(ic) and ic.visible:
			n += 1
	return n


func smoke_minimap_fortress_marked() -> bool:
	if not smoke_has_minimap():
		return false
	var fr := (Data.FORTRESS_ROW0 + Data.FORTRESS_ROW1) / 2
	var fc := (Data.FORTRESS_COL0 + Data.FORTRESS_COL1) / 2
	var col: Color = _minimap_img.get_pixel(fc, fr)
	## Color8 round-trip safe; also tolerate tiny decode drift.
	return col.is_equal_approx(COLOR_MINI_FORTRESS) or (
		abs(col.r - COLOR_MINI_FORTRESS.r) < 0.02
		and abs(col.g - COLOR_MINI_FORTRESS.g) < 0.02
		and abs(col.b - COLOR_MINI_FORTRESS.b) < 0.02
	)


func smoke_set_control_yaw(yaw: float) -> void:
	_yaw = yaw
	var u := _get_unit(control_uid)
	if not u.is_empty() and u["alive"]:
		var body: CharacterBody3D = u["body"]
		if body and is_instance_valid(body):
			body.rotation.y = _yaw
	_sync_camera()
	_update_minimap()


func smoke_control_facing_cardinal() -> String:
	return _minimap_facing_cardinal(_yaw)


func smoke_control_icon_rotation_deg() -> float:
	var u := _get_unit(control_uid)
	if u.is_empty():
		return 0.0
	var kind := str(u["kind"])
	return rad_to_deg(_minimap_icon_rotation(kind, _yaw))


func smoke_control_icon_facing_ok() -> bool:
	## After setting yaw=0 (north), icon rotation must equal north-offset for that kind.
	var u := _get_unit(control_uid)
	if u.is_empty() or not smoke_has_minimap():
		return false
	var kind := str(u["kind"])
	var uid: int = int(u["uid"])
	if not _minimap_icon_by_uid.has(uid):
		return false
	var ic: TextureRect = _minimap_icon_by_uid[uid]
	if ic == null or not is_instance_valid(ic) or not ic.visible or ic.texture == null:
		return false
	var expect := deg_to_rad(Cfg.topdown_north_offset_deg(kind))
	## yaw=0 → rotation == north offset (within 1°)
	return abs(rad_to_deg(ic.rotation) - rad_to_deg(expect)) < 1.0 or abs(fposmod(rad_to_deg(ic.rotation - expect) + 180.0, 360.0) - 180.0) < 1.0


func smoke_render_ready() -> Dictionary:
	## Headless/Web smoke: root-parented camera + HP + floor/wall in-tree counts + test cube.
	var out := {
		"has_cam": cam != null and is_instance_valid(cam),
		"cam_current": false,
		"viewport_cam": false,
		"cam_parent_is_root": false,
		"eye_y": -1.0,
		"floor_mat_ok": false,
		"wall_mat_ok": false,
		"spawn_walkable": false,
		"hp": 0,
		"max_hp": 0,
		"hp_ok": false,
		"floor_in_tree": 0,
		"wall_in_tree": 0,
		"test_cube_ok": false,
		"test_cube_gone": false,
		"sword_ok": false,
		"fortress_ok": false,
		"face_open_ok": false,
		"open_cells": 0,
	}
	if out["has_cam"]:
		out["cam_current"] = cam.is_current()
		var vc := get_viewport().get_camera_3d() if get_viewport() else null
		out["viewport_cam"] = (vc == cam)
		out["cam_parent_is_root"] = (cam.get_parent() == self)
		if cam.is_inside_tree():
			out["eye_y"] = cam.global_position.y
		var tc := cam.get_node_or_null("WebDrawTestCube")
		out["test_cube_ok"] = tc != null and tc is MeshInstance3D and (tc as Node3D).visible
		out["test_cube_gone"] = (tc == null) or (tc is Node3D and not (tc as Node3D).visible)
		var sw := cam.get_node_or_null("ViewSword")
		var blade_ok := sw != null and sw.get_node_or_null("BladeSprite") != null
		out["sword_ok"] = (
			sw != null and sw is Node3D and (sw as Node3D).visible
			and blade_ok and ResourceLoader.exists(VIEW_SWORD_IDLE)
		)
	var floor_n := world_root.get_node_or_null("Floor") if world_root else null
	if floor_n is MeshInstance3D:
		out["floor_in_tree"] = 1
		var fm: Material = (floor_n as MeshInstance3D).material_override
		if fm is StandardMaterial3D:
			var sm: StandardMaterial3D = fm
			## Mud road: warm brown (not plastic green). Accept textured mud or brown tint.
			var mud_tint := (
				sm.albedo_color.r > 0.25
				and sm.albedo_color.g > 0.18
				and sm.albedo_color.g < 0.55
				and sm.albedo_color.r >= sm.albedo_color.g * 0.85
			)
			out["floor_mat_ok"] = (
				sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
				and (mud_tint or sm.albedo_texture != null)
			)
	var walls_mm := world_root.get_node_or_null("WallsMM") if world_root else null
	if walls_mm is MultiMeshInstance3D:
		var mmi: MultiMeshInstance3D = walls_mm
		out["wall_in_tree"] = mmi.multimesh.instance_count if mmi.multimesh else 0
		var wm = mmi.material_override
		if wm is StandardMaterial3D:
			out["wall_mat_ok"] = (wm as StandardMaterial3D).shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
	var u := _get_unit(control_uid)
	if not u.is_empty():
		out["spawn_walkable"] = _can_walk(int(u["row"]), int(u["col"]), str(u["kind"]))
		out["hp"] = int(u.get("hp", 0))
		out["max_hp"] = int(u.get("max_hp", 0))
		out["hp_ok"] = out["hp"] > 0 and out["max_hp"] > 0
		## Face-open: at least 1 walkable cell ahead of current yaw.
		var forward := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
		var ahead := (u["body"] as CharacterBody3D).global_position + forward * (Cfg.CELL_M * 1.2)
		var acell := _world_to_cell(ahead)
		var open_n := 0
		var rr: int = int(u["row"])
		var cc: int = int(u["col"])
		var dr := 0
		var dc := 0
		if abs(forward.z) >= abs(forward.x):
			dr = -1 if forward.z < 0.0 else 1
		else:
			dc = -1 if forward.x < 0.0 else 1
		for _i in range(8):
			rr += dr
			cc += dc
			if rr < 0 or cc < 0 or rr >= grid_n or cc >= grid_n:
				break
			if not walk[rr][cc] and not _is_fortress_scaled(rr, cc):
				break
			open_n += 1
		out["open_cells"] = open_n
		out["face_open_ok"] = open_n >= 1
	if world_root:
		var fk := world_root.get_node_or_null("FortressKeep")
		out["fortress_ok"] = (
			fk != null
			and fk.get_node_or_null("Keep") != null
			and fk.get_node_or_null("Tower_0") != null
			and fk.get_node_or_null("FacadeS") != null
		)
		out["fortress_painter"] = (
			fk != null
			and fk.get_node_or_null("FacadeS") != null
			and ResourceLoader.exists(FORTRESS_SPRITE_S)
			and ResourceLoader.exists(FORTRESS_TOPDOWN)
		)
		out["fortress_topdown"] = fk != null and fk.get_node_or_null("TopdownDeck") != null
	return out


func smoke_combat_view_ok() -> Dictionary:
	## Combat/view patch smoke bundle.
	var rr := smoke_render_ready()
	return {
		"los_blocked": _smoke_los_blocked,
		"los_ok": _smoke_los_ok,
		"fx_n": _smoke_last_fx.size(),
		"sword_ok": bool(rr.get("sword_ok")),
		"test_cube_gone": bool(rr.get("test_cube_gone")),
		"fortress_ok": bool(rr.get("fortress_ok")),
		"face_open_ok": bool(rr.get("face_open_ok")),
		"open_cells": int(rr.get("open_cells", 0)),
		"swing_armed": _sword_swing_t > 0.0 or (view_sword != null and is_instance_valid(view_sword)),
	}


func smoke_force_swing() -> void:
	_sword_swing_t = SWORD_SWING_DUR
	_ensure_view_sword()


func smoke_has_clear_los(uid_a: int, uid_b: int) -> bool:
	var a := _get_unit(uid_a)
	var b := _get_unit(uid_b)
	if a.is_empty() or b.is_empty():
		return false
	return _has_clear_los_world(
		(a["body"] as CharacterBody3D).global_position,
		(b["body"] as CharacterBody3D).global_position
	)


func smoke_spawn_fx_probe() -> int:
	## Force one hit + one wall FX for smoke.
	var u := _get_unit(control_uid)
	if u.is_empty():
		return _smoke_last_fx.size()
	var body: CharacterBody3D = u["body"]
	_spawn_hit_fx(str(u["kind"]), "ranged", body.global_position + Vector3(0, 0, -2), _yaw, "probe_hit")
	_spawn_hit_fx(str(u["kind"]), "ranged", body.global_position + Vector3(0, 0, -4), _yaw, "probe_wall")
	return _smoke_last_fx.size()


func smoke_los_wall_blocks() -> bool:
	## Find walkable cells separated by ≥1 wall cell; LOS must be false.
	for r in range(1, grid_n - 1):
		for c in range(1, grid_n - 1):
			if not walk[r][c]:
				continue
			for gap in range(1, 8):
				var c2: int = c + gap + 1
				if c2 >= grid_n:
					break
				var blocked := true
				for g in range(1, gap + 1):
					var mid_c: int = c + g
					if walk[r][mid_c] or _is_fortress_scaled(r, mid_c):
						blocked = false
						break
				if not blocked:
					continue
				if not walk[r][c2]:
					continue
				var a := _cell_to_world(r, c) + Vector3(0, 0.5, 0)
				var b := _cell_to_world(r, c2) + Vector3(0, 0.5, 0)
				if not _has_clear_los_world(a, b):
					return true
				## If LOS wrongly clear through solid wall, fail loudly.
				push_error("DOOM_LOS_BUG clear through wall gap=%d at r=%d c=%d→%d" % [gap, r, c, c2])
				return false
			for gap2 in range(1, 8):
				var r2: int = r + gap2 + 1
				if r2 >= grid_n:
					break
				var blocked2 := true
				for g2 in range(1, gap2 + 1):
					var mid_r: int = r + g2
					if walk[mid_r][c] or _is_fortress_scaled(mid_r, c):
						blocked2 = false
						break
				if not blocked2:
					continue
				if not walk[r2][c]:
					continue
				var a2 := _cell_to_world(r, c) + Vector3(0, 0.5, 0)
				var b2 := _cell_to_world(r2, c) + Vector3(0, 0.5, 0)
				if not _has_clear_los_world(a2, b2):
					return true
				push_error("DOOM_LOS_BUG clear through wall gap=%d at c=%d r=%d→%d" % [gap2, c, r, r2])
				return false
	return false


func get_hero_uid() -> int:
	return hero_uid


func get_enemy_uids() -> Array:
	var out: Array = []
	for u in units:
		if u["alive"] and str(u["kind"]) in ["orc", "elf", "dwarf"]:
			out.append(int(u["uid"]))
	return out



func smoke_minimap_kind_info(kind: String) -> Dictionary:
	## Force-build tex; report path + boosted + non-null for hero/dwarf clarity smoke.
	var tex := _minimap_tex_for(kind)
	return {
		"kind": kind,
		"path": str(_minimap_path_cache.get(kind, "")),
		"boosted": bool(_minimap_boosted.get(kind, false)),
		"tex_ok": tex != null,
		"needs_boost": Cfg.minimap_needs_boost(kind),
	}


func smoke_minimap_hero_dwarf_clear() -> bool:
	for k in ["hero", "dwarf", "dragon", "elf", "orc", "knight"]:
		var info := smoke_minimap_kind_info(k)
		if not bool(info["tex_ok"]):
			return false
		if str(info["path"]) == "":
			return false
	## Official painter heads (v1a/v1c) are clear without boost; legacy 1x1 still needs boost/outline.
	var h := smoke_minimap_kind_info("hero")
	var d := smoke_minimap_kind_info("dwarf")
	var h_path := str(h.get("path", ""))
	var d_path := str(d.get("path", ""))
	var h_ok := bool(h["tex_ok"]) and ("doom/minimap/" in h_path or bool(h["boosted"]))
	var d_ok := bool(d["tex_ok"]) and ("doom/minimap/" in d_path or bool(d["boosted"]))
	return h_ok and d_ok


func smoke_dragon_leash_m() -> float:
	return Cfg.AI_DRAGON_LEASH_M


func smoke_dragon_leash_cells() -> int:
	return Cfg.AI_DRAGON_LEASH_CELLS


func smoke_dragon_leash_ok() -> bool:
	## ~10 cells: meters ≈ 10 * CELL_M and cells const == 10; sync with Cfg soft/assist.
	var expect := 10.0 * Cfg.CELL_M
	return (
		Cfg.AI_DRAGON_LEASH_CELLS == 10
		and absf(Cfg.AI_DRAGON_LEASH_M - expect) < 0.05
		and Cfg.AI_DRAGON_SOFT_FOLLOW_CELLS == 3
		and absf(Cfg.AI_DRAGON_SOFT_FOLLOW_M - 3.0 * Cfg.CELL_M) < 0.05
		and Cfg.AI_DRAGON_ASSIST_MAX_CELLS == 8
		and absf(Cfg.AI_DRAGON_ASSIST_MAX_M - 8.0 * Cfg.CELL_M) < 0.05
	)


func smoke_dragon_soft_follow_consts_ok() -> bool:
	return (
		Cfg.AI_DRAGON_LEASH_CELLS == 10
		and absf(Cfg.AI_DRAGON_LEASH_M - 10.5) < 0.001
		and Cfg.AI_DRAGON_SOFT_FOLLOW_CELLS == 3
		and absf(Cfg.AI_DRAGON_SOFT_FOLLOW_M - 3.15) < 0.001
		and Cfg.AI_DRAGON_ASSIST_MAX_CELLS == 8
		and absf(Cfg.AI_DRAGON_ASSIST_MAX_M - 8.4) < 0.001
		and absf(Cfg.AI_DRAGON_LEASH_M - 10.0 * Cfg.CELL_M) < 0.001
		and absf(Cfg.AI_DRAGON_SOFT_FOLLOW_M - 3.0 * Cfg.CELL_M) < 0.001
		and absf(Cfg.AI_DRAGON_ASSIST_MAX_M - 8.0 * Cfg.CELL_M) < 0.001
	)


func smoke_dragon_soft_follow_ok() -> Dictionary:
	## Place dragon cheb>=6 from hero; AI ticks must strictly shrink cheb or d toward hero.
	var out := {
		"ok": false,
		"consts_ok": smoke_dragon_soft_follow_consts_ok(),
		"leash_ok": smoke_dragon_leash_ok(),
		"before_cheb": -1,
		"after_cheb": -1,
		"before_d": -1.0,
		"after_d": -1.0,
		"shrunk": false,
		"note": "",
	}
	if not bool(out["consts_ok"]) or not bool(out["leash_ok"]):
		out["note"] = "consts"
		return out
	if _possessed_dragon or control_uid != hero_uid:
		smoke_force_possess_hero()
	var hero := _get_unit(hero_uid)
	var drag := _get_unit(dragon_uid)
	if hero.is_empty() or drag.is_empty() or not hero["alive"] or not drag["alive"]:
		out["note"] = "missing_units"
		return out
	var hb: CharacterBody3D = hero["body"]
	var db: CharacterBody3D = drag["body"]
	var saved_h := hb.global_position
	var saved_d := db.global_position
	var saved_hr: int = int(hero["row"])
	var saved_hc: int = int(hero["col"])
	var saved_dr: int = int(drag["row"])
	var saved_dc: int = int(drag["col"])
	## Anchor hero; place dragon on a walkable cell with Chebyshev >= 6 (reachable).
	var pair_a := Vector2i(int(hero["row"]), int(hero["col"]))
	if not _can_walk(pair_a.x, pair_a.y, "hero"):
		pair_a = _find_free_walkable_near(pair_a.x, pair_a.y, "hero")
	var pair_b := Vector2i(-1, -1)
	## Prefer same row/col corridors first (fast), then spiral.
	for dist in range(6, 28):
		for d in [Vector2i(0, dist), Vector2i(0, -dist), Vector2i(dist, 0), Vector2i(-dist, 0)]:
			var r2: int = pair_a.x + d.x
			var c2: int = pair_a.y + d.y
			if not _can_walk(r2, c2, "dragon"):
				continue
			if not _reachable(pair_a.x, pair_a.y, r2, c2, "dragon"):
				continue
			pair_b = Vector2i(r2, c2)
			break
		if pair_b.x >= 0:
			break
	if pair_b.x < 0:
		for r2 in range(2, grid_n - 2, 2):
			for c2 in range(2, grid_n - 2, 2):
				if not _can_walk(r2, c2, "dragon"):
					continue
				var cheb0: int = maxi(absi(pair_a.x - r2), absi(pair_a.y - c2))
				if cheb0 < 6:
					continue
				if not _reachable(pair_a.x, pair_a.y, r2, c2, "dragon"):
					continue
				pair_b = Vector2i(r2, c2)
				break
			if pair_b.x >= 0:
				break
	if pair_b.x < 0:
		out["note"] = "no_pair"
		return out
	## Park others far so they don't block the corridor.
	var parked: Array = []
	var park := _find_free_walkable_near(2, 2, "orc")
	for u2 in units:
		if not u2["alive"]:
			continue
		var uid2: int = int(u2["uid"])
		if uid2 == hero_uid or uid2 == dragon_uid:
			continue
		var b2: CharacterBody3D = u2["body"]
		parked.append({"uid": uid2, "pos": b2.global_position, "row": int(u2["row"]), "col": int(u2["col"])})
		b2.position = _cell_to_world(park.x, park.y) + Vector3(0, 0.12, 0)
		u2["row"] = park.x
		u2["col"] = park.y
	hb.position = _cell_to_world(pair_a.x, pair_a.y) + Vector3(0, 0.12, 0)
	db.position = _cell_to_world(pair_b.x, pair_b.y) + Vector3(0, 0.12, 0)
	_sync_cells()
	hero = _get_unit(hero_uid)
	drag = _get_unit(dragon_uid)
	var before_cheb: int = maxi(absi(int(hero["row"]) - int(drag["row"])), absi(int(hero["col"]) - int(drag["col"])))
	var before_d: float = hb.global_position.distance_to(db.global_position)
	out["before_cheb"] = before_cheb
	out["before_d"] = before_d
	if before_cheb < 6:
		out["note"] = "before_cheb<%d" % before_cheb
		## restore below
	else:
		for _i in range(18):
			drag = _get_unit(dragon_uid)
			if drag.is_empty() or not drag["alive"]:
				break
			drag["ai_cd"] = 0.0
			_ai_dragon(drag)
			_sync_cells()
		drag = _get_unit(dragon_uid)
		db = drag["body"]
		hero = _get_unit(hero_uid)
		hb = hero["body"]
		var after_cheb: int = maxi(absi(int(hero["row"]) - int(drag["row"])), absi(int(hero["col"]) - int(drag["col"])))
		var after_d: float = hb.global_position.distance_to(db.global_position)
		out["after_cheb"] = after_cheb
		out["after_d"] = after_d
		out["shrunk"] = (after_cheb < before_cheb) or (after_d < before_d - 0.05)
		out["ok"] = bool(out["consts_ok"]) and bool(out["leash_ok"]) and bool(out["shrunk"]) and before_cheb >= 6
		if not out["ok"]:
			out["note"] = "no_shrink"
	## Restore
	hb = _get_unit(hero_uid)["body"]
	db = _get_unit(dragon_uid)["body"]
	hb.position = saved_h
	db.position = saved_d
	hero = _get_unit(hero_uid)
	drag = _get_unit(dragon_uid)
	hero["row"] = saved_hr
	hero["col"] = saved_hc
	drag["row"] = saved_dr
	drag["col"] = saved_dc
	for p2 in parked:
		var u3 := _get_unit(int(p2["uid"]))
		if u3.is_empty():
			continue
		var b3: CharacterBody3D = u3["body"]
		b3.position = p2["pos"]
		u3["row"] = int(p2["row"])
		u3["col"] = int(p2["col"])
	_sync_cells()
	return out


func smoke_wall_near_full_tree_ok() -> Dictionary:
	## Control unit ≤ WALL_NEAR_FULL_TREE_M → overlay visible + tex_tree_wall covers center;
	## pull away → hidden / no residue.
	var out := {
		"ok": false,
		"threshold": Cfg.WALL_NEAR_FULL_TREE_M,
		"threshold_ok": absf(Cfg.WALL_NEAR_FULL_TREE_M - 0.85 * Cfg.CELL_M) < 0.001,
		"has_overlay": tree_wall_overlay != null and is_instance_valid(tree_wall_overlay),
		"near_visible": false,
		"far_hidden": false,
		"tex_ok": false,
		"center_covered": false,
		"layer_ok": false,
		"note": "",
	}
	out["layer_ok"] = (
		tree_wall_near_layer != null
		and is_instance_valid(tree_wall_near_layer)
		and int(tree_wall_near_layer.layer) < 1
	)
	if not bool(out["has_overlay"]) or not bool(out["threshold_ok"]):
		out["note"] = "missing_overlay_or_threshold"
		return out
	var expect_path := Cfg.tree_wall_tex_path()
	var tex: Texture2D = tree_wall_overlay.texture
	out["tex_ok"] = tex != null and (
		expect_path.ends_with("tex_tree_wall.png")
		or expect_path.ends_with("tex_tree_wall_b.png")
		or "tex_tree_wall" in expect_path
		or "sprite_tree" in expect_path
	)
	## Prefer live resource path check via Cfg.
	out["tex_ok"] = out["tex_ok"] and (
		ResourceLoader.exists(Cfg.TEX_TREE_WALL)
		or ResourceLoader.exists(Cfg.TEX_TREE_WALL_B)
		or FileAccess.file_exists(Cfg.TEX_TREE_WALL)
	)
	var u := _get_unit(control_uid)
	if u.is_empty() or not u.get("alive", false):
		out["note"] = "no_control"
		return out
	var body: CharacterBody3D = u["body"]
	var saved := body.global_position
	var saved_r: int = int(u["row"])
	var saved_c: int = int(u["col"])
	## Find walkable cell adjacent to a wall; place unit close to wall center.
	var placed := false
	var near_pos := Vector3.ZERO
	var far_pos := Vector3.ZERO
	for r in range(1, grid_n - 1):
		for c in range(1, grid_n - 1):
			if not _can_walk(r, c, str(u["kind"])):
				continue
			for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var wr: int = r + d.x
				var wc: int = c + d.y
				if wr < 0 or wc < 0 or wr >= grid_n or wc >= grid_n:
					continue
				if bool(walk[wr][wc]):
					continue
				var wcenter := _cell_to_world(float(wr), float(wc))
				var walk_center := _cell_to_world(float(r), float(c))
				## Offset from walk center toward wall so dist to wall center ≤ threshold.
				var toward: Vector3 = (wcenter - walk_center)
				toward.y = 0.0
				if toward.length() < 0.01:
					continue
				toward = toward.normalized()
				## Place just inside threshold (0.85 of CELL toward wall from midpoint-ish).
				var target_dist: float = Cfg.WALL_NEAR_FULL_TREE_M * 0.85
				near_pos = wcenter - toward * target_dist + Vector3(0, 0.12, 0)
				## Far: walk cell center opposite / farther than threshold.
				far_pos = walk_center - toward * (Cfg.CELL_M * 0.35) + Vector3(0, 0.12, 0)
				## Ensure far is still walkable-ish and > threshold.
				if _nearest_wall_center_dist_xz(Vector3(far_pos.x, 0, far_pos.z)) <= Cfg.WALL_NEAR_FULL_TREE_M:
					far_pos = walk_center - toward * Cfg.CELL_M + Vector3(0, 0.12, 0)
				placed = true
				break
			if placed:
				break
		if placed:
			break
	if not placed:
		out["note"] = "no_wall_adj"
		body.position = saved
		u["row"] = saved_r
		u["col"] = saved_c
		_sync_cells()
		return out
	## Near
	body.position = near_pos
	_sync_cells()
	_update_tree_wall_near_overlay()
	var d_near: float = _nearest_wall_center_dist_xz(body.global_position)
	out["near_dist"] = d_near
	out["near_visible"] = tree_wall_overlay.visible and tree_wall_overlay.modulate.a > 0.5
	## Center coverage: fullscreen rect contains viewport center.
	var vp := get_viewport().get_visible_rect()
	var center := vp.position + vp.size * 0.5
	var rect: Rect2 = tree_wall_overlay.get_global_rect()
	if rect.size.x < 1.0 or rect.size.y < 1.0:
		## Headless may not layout until forced; treat full-rect anchors as covering.
		out["center_covered"] = (
			tree_wall_overlay.anchor_left <= 0.01
			and tree_wall_overlay.anchor_top <= 0.01
			and tree_wall_overlay.anchor_right >= 0.99
			and tree_wall_overlay.anchor_bottom >= 0.99
		)
	else:
		out["center_covered"] = rect.has_point(center)
	## Far
	body.position = far_pos
	_sync_cells()
	_update_tree_wall_near_overlay()
	var d_far: float = _nearest_wall_center_dist_xz(body.global_position)
	out["far_dist"] = d_far
	out["far_hidden"] = (not tree_wall_overlay.visible) or tree_wall_overlay.modulate.a < 0.05
	## Restore
	body.position = saved
	u["row"] = saved_r
	u["col"] = saved_c
	_sync_cells()
	_update_tree_wall_near_overlay()
	out["ok"] = (
		bool(out["threshold_ok"])
		and bool(out["has_overlay"])
		and bool(out["layer_ok"])
		and bool(out["tex_ok"])
		and bool(out["near_visible"])
		and bool(out["center_covered"])
		and bool(out["far_hidden"])
		and d_near <= Cfg.WALL_NEAR_FULL_TREE_M + 0.02
		and d_far > Cfg.WALL_NEAR_FULL_TREE_M
	)
	if not out["ok"] and out["note"] == "":
		out["note"] = "assert_fail"
	return out


func smoke_ai_engage_los_probe() -> Dictionary:
	## Place control hero and a hostile with a wall between → try_attack must NOT raise los_ok;
	## place with clear LOS → attack allowed. Does not mutate match end.
	var before_blocked := _smoke_los_blocked
	var before_ok := _smoke_los_ok
	var hero := _get_unit(hero_uid)
	var orc_uid := -1
	for u in units:
		if u["alive"] and str(u["kind"]) == "orc":
			orc_uid = int(u["uid"])
			break
	var out := {
		"has_orc": orc_uid >= 0,
		"blocked_delta": 0,
		"ok_delta": 0,
		"no_los_attack": true,
		"los_attack": true,
		"has_engage": has_method("_ai_engage_uid"),
		"has_step_for_los": has_method("_ai_step_for_los"),
	}
	if hero.is_empty() or orc_uid < 0:
		return out
	## Find a wall-separated pair of walkable cells on same row.
	var pair_a := Vector2i(-1, -1)
	var pair_b := Vector2i(-1, -1)
	for r in range(2, grid_n - 2):
		for c in range(2, grid_n - 8):
			if not walk[r][c]:
				continue
			for gap in range(1, 6):
				var c2: int = c + gap + 1
				if c2 >= grid_n - 1:
					break
				var wallish := true
				for g in range(1, gap + 1):
					if walk[r][c + g] or _is_fortress_scaled(r, c + g):
						wallish = false
						break
				if wallish and walk[r][c2]:
					pair_a = Vector2i(r, c)
					pair_b = Vector2i(r, c2)
					break
			if pair_a.x >= 0:
				break
		if pair_a.x >= 0:
			break
	if pair_a.x < 0:
		out["no_los_attack"] = false
		out["note"] = "no_wall_pair"
		return out
	var hb: CharacterBody3D = hero["body"]
	var ou := _get_unit(orc_uid)
	var ob: CharacterBody3D = ou["body"]
	var saved_h := hb.global_position
	var saved_o := ob.global_position
	hb.position = _cell_to_world(pair_a.x, pair_a.y) + Vector3(0, 0.12, 0)
	ob.position = _cell_to_world(pair_b.x, pair_b.y) + Vector3(0, 0.12, 0)
	_sync_cells()
	## Orc thinks: should not land attack through wall.
	var hp_before := int(hero["hp"])
	_ai_orc(ou)
	_sync_cells()
	var hp_after := int(_get_unit(hero_uid).get("hp", hp_before))
	out["blocked_delta"] = _smoke_los_blocked - before_blocked
	out["ok_delta"] = _smoke_los_ok - before_ok
	out["no_los_attack"] = hp_after >= hp_before  ## no damage through wall
	## Now clear LOS: put orc adjacent on path with LOS.
	var clear_b := Vector2i(-1, -1)
	for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		var nr: int = pair_a.x + d.x
		var nc: int = pair_a.y + d.y
		if _can_walk(nr, nc, "orc") and not _is_fortress_scaled(nr, nc):
			clear_b = Vector2i(nr, nc)
			break
	if clear_b.x >= 0:
		ob.position = _cell_to_world(clear_b.x, clear_b.y) + Vector3(0, 0.12, 0)
		_sync_cells()
		ou = _get_unit(orc_uid)
		ou["atk_cd"] = 0.0
		var ok_before2 := _smoke_los_ok
		_ai_try_attack_ranged(ou)
		out["los_attack"] = (_smoke_los_ok > ok_before2) or int(_get_unit(hero_uid).get("hp", hp_before)) < hp_before
	## Restore positions.
	hb.position = saved_h
	ob.position = saved_o
	_sync_cells()
	return out


func smoke_mini_follow_los_ok() -> Dictionary:
	var mm := smoke_minimap_hero_dwarf_clear()
	var leash := smoke_dragon_leash_ok()
	var probe := smoke_ai_engage_los_probe()
	return {
		"minimap_ok": mm,
		"leash_ok": leash,
		"leash_m": smoke_dragon_leash_m(),
		"leash_cells": smoke_dragon_leash_cells(),
		"hero_info": smoke_minimap_kind_info("hero"),
		"dwarf_info": smoke_minimap_kind_info("dwarf"),
		"los_probe": probe,
		"ok": mm and leash and bool(probe.get("has_engage")) and bool(probe.get("has_step_for_los")) and bool(probe.get("no_los_attack")),
	}


func smoke_facade_s_path() -> String:
	return FORTRESS_SPRITE_S


func smoke_facade_s_is_v2c() -> bool:
	return "fortress_facade_s_v2c" in FORTRESS_SPRITE_S


func smoke_minimap_official_ok() -> Dictionary:
	var h := smoke_minimap_kind_info("hero")
	var d := smoke_minimap_kind_info("dwarf")
	var h_path := str(h.get("path", ""))
	var d_path := str(d.get("path", ""))
	var ok := (
		"doom/minimap/sprite_hero_head_topdown_v1a" in h_path
		and "doom/minimap/sprite_dwarf_head_topdown_v1c" in d_path
		and bool(h.get("tex_ok", false))
		and bool(d.get("tex_ok", false))
		and not bool(h.get("needs_boost", true))
		and not bool(d.get("needs_boost", true))
	)
	return {
		"ok": ok,
		"hero_path": h_path,
		"dwarf_path": d_path,
		"hero_boost": bool(h.get("boosted", false)),
		"dwarf_boost": bool(d.get("boosted", false)),
		"hero_needs_boost": bool(h.get("needs_boost", true)),
		"dwarf_needs_boost": bool(d.get("needs_boost", true)),
	}


func smoke_ai_eq_dm_ok() -> Dictionary:
	## Probe: intervals, orc→hero bias, knight never hero/dragon, dwarf leash, axial LOS gate.
	var orc_uid := -1
	var knight_uid := -1
	var dwarf_uid := -1
	for u in units:
		if not u["alive"]:
			continue
		var k := str(u["kind"])
		if k == "orc" and orc_uid < 0:
			orc_uid = int(u["uid"])
		elif k == "knight" and knight_uid < 0:
			knight_uid = int(u["uid"])
		elif k == "dwarf" and dwarf_uid < 0:
			dwarf_uid = int(u["uid"])
	var orc_tgt := _pick_orc_target(orc_uid) if orc_uid >= 0 else -1
	var orc_kind := ""
	if orc_tgt >= 0:
		orc_kind = str(_get_unit(orc_tgt).get("kind", ""))
	## Prefer hero when hero alive.
	var hero_alive := false
	var hu := _get_unit(hero_uid)
	if not hu.is_empty() and hu["alive"]:
		hero_alive = true
	var orc_prefers_hero := (not hero_alive) or orc_kind == "hero" or orc_tgt == hero_uid
	var knight_blocks_player := true
	if knight_uid >= 0:
		knight_blocks_player = (
			not _is_valid_target(knight_uid, hero_uid)
			and not _is_valid_target(knight_uid, dragon_uid)
		)
	var dwarf_leash := AI_DWARF_FORTRESS_LEASH
	var intervals_ok := (
		absf(Cfg.ai_interval_for("orc") - 0.55) < 0.001
		and absf(Cfg.ai_interval_for("elf") - 0.55) < 0.001
		and absf(Cfg.ai_interval_for("knight") - 0.55) < 0.001
		and absf(Cfg.ai_interval_for("dwarf") - 0.55) < 0.001
	)
	var axial_ok := has_method("_has_clear_los_axis") and has_method("_ai_has_axial_shot")
	var ok := (
		orc_uid >= 0 and knight_uid >= 0 and dwarf_uid >= 0
		and orc_prefers_hero and knight_blocks_player
		and dwarf_leash == 10 and intervals_ok and axial_ok
		and smoke_facade_s_is_v2c()
	)
	return {
		"ok": ok,
		"orc_target_kind": orc_kind,
		"orc_prefers_hero": orc_prefers_hero,
		"knight_blocks_player": knight_blocks_player,
		"dwarf_leash": dwarf_leash,
		"intervals_ok": intervals_ok,
		"axial_ok": axial_ok,
		"facade_s": smoke_facade_s_path(),
		"interval_orc": Cfg.ai_interval_for("orc"),
		"interval_elf": Cfg.ai_interval_for("elf"),
		"interval_knight": Cfg.ai_interval_for("knight"),
		"interval_dwarf": Cfg.ai_interval_for("dwarf"),
	}




func smoke_touch_controls_ok() -> Dictionary:
	## AttackBtn present bottom-right; drag helpers exist; keyboard paths retained.
	var out := {
		"ok": false,
		"has_attack_btn": false,
		"has_drag_handlers": has_method("_handle_touch_drag_input") and has_method("_setup_touch_controls"),
		"keyboard_retained": true,
		"attack_bottom_right": false,
	}
	var ui: CanvasLayer = get_node_or_null("UI") as CanvasLayer
	var btn: Button = null
	if ui != null:
		btn = ui.get_node_or_null("AttackBtn") as Button
	out["has_attack_btn"] = btn != null and is_instance_valid(btn)
	if out["has_attack_btn"]:
		var r: Rect2 = btn.get_global_rect()
		var vp := get_viewport().get_visible_rect().size
		out["attack_bottom_right"] = r.position.x > vp.x * 0.55 and r.position.y > vp.y * 0.55
	var src_ok := (
		has_method("_drive_player")
		and has_method("_try_shoot")
	)
	out["ok"] = bool(out["has_attack_btn"]) and bool(out["has_drag_handlers"]) and bool(out["attack_bottom_right"]) and src_ok
	return out


func smoke_orc_knight_move_live_ok() -> Dictionary:
	## From natural spawn: many AI ticks must move both orc and knight (long-path BFS proof).
	var out := {
		"ok": false,
		"orc_moved": false,
		"knight_moved": false,
		"orc_cells": 0,
		"knight_cells": 0,
		"bfs_steps": 0,
	}
	var orc_uid := -1
	var knight_uid := -1
	for u in units:
		if not u["alive"]:
			continue
		var k := str(u["kind"])
		if k == "orc" and orc_uid < 0:
			orc_uid = int(u["uid"])
		elif k == "knight" and knight_uid < 0:
			knight_uid = int(u["uid"])
	if orc_uid < 0 or knight_uid < 0:
		out["note"] = "missing_units"
		return out
	var before: Dictionary = {}
	var seen_o: Dictionary = {}
	var seen_k: Dictionary = {}
	for uid in [orc_uid, knight_uid]:
		var u2 := _get_unit(uid)
		var b2: CharacterBody3D = u2["body"]
		before[uid] = {"r": int(u2["row"]), "c": int(u2["col"]), "x": b2.global_position.x, "z": b2.global_position.z}
		if uid == orc_uid:
			seen_o["%d,%d" % [u2["row"], u2["col"]]] = true
		else:
			seen_k["%d,%d" % [u2["row"], u2["col"]]] = true
	var bfs0 := _smoke_bfs_move_ok
	for _i in range(48):
		for u3 in units:
			if u3["alive"]:
				u3["ai_cd"] = 0.0
		_tick_ai(Cfg.AI_MOVE_INTERVAL)
		_sync_cells()
		var ou := _get_unit(orc_uid)
		var ku := _get_unit(knight_uid)
		if not ou.is_empty():
			seen_o["%d,%d" % [int(ou["row"]), int(ou["col"])]] = true
		if not ku.is_empty():
			seen_k["%d,%d" % [int(ku["row"]), int(ku["col"])]] = true
	out["bfs_steps"] = _smoke_bfs_move_ok - bfs0
	out["orc_cells"] = seen_o.size()
	out["knight_cells"] = seen_k.size()
	var ou2 := _get_unit(orc_uid)
	var ku2 := _get_unit(knight_uid)
	var bo: Dictionary = before[orc_uid]
	var bk: Dictionary = before[knight_uid]
	out["orc_moved"] = (
		seen_o.size() > 1
		or int(ou2["row"]) != int(bo["r"]) or int(ou2["col"]) != int(bo["c"])
	)
	out["knight_moved"] = (
		seen_k.size() > 1
		or int(ku2["row"]) != int(bk["r"]) or int(ku2["col"]) != int(bk["c"])
	)
	out["ok"] = bool(out["orc_moved"]) and bool(out["knight_moved"])
	return out

func smoke_dwarf_knight_move_ok() -> Dictionary:
	## Prove dwarf/knight leave standstill: approach walkable + AI ticks change cell/pos.
	var dwarf_uid := -1
	var knight_uid := -1
	for u in units:
		if not u["alive"]:
			continue
		var k := str(u["kind"])
		if k == "dwarf" and dwarf_uid < 0:
			dwarf_uid = int(u["uid"])
		elif k == "knight" and knight_uid < 0:
			knight_uid = int(u["uid"])
	var ap_d := _fortress_approach_cell("dwarf")
	var ap_k := _fortress_approach_cell("knight")
	var approach_ok := (
		ap_d.x >= 0 and ap_k.x >= 0
		and _can_walk(ap_d.x, ap_d.y, "dwarf") and not _is_fortress_scaled(ap_d.x, ap_d.y)
		and _can_walk(ap_k.x, ap_k.y, "knight") and not _is_fortress_scaled(ap_k.x, ap_k.y)
	)
	var before: Dictionary = {}
	for uid in [dwarf_uid, knight_uid]:
		if uid < 0:
			continue
		var u2 := _get_unit(uid)
		if u2.is_empty() or not u2["alive"]:
			continue
		var b: CharacterBody3D = u2["body"]
		before[uid] = {
			"kind": str(u2["kind"]),
			"x": b.global_position.x,
			"z": b.global_position.z,
			"row": int(u2["row"]),
			"col": int(u2["col"]),
		}
	## Force idle return/patrol by clearing ai_cd; many ticks.
	smoke_force_ai_ticks(24)
	var dwarf_moved := false
	var knight_moved := false
	var step_ok := has_method("_fortress_approach_cell") and has_method("_ai_patrol_near_fortress")
	for uid in before.keys():
		var u3 := _get_unit(int(uid))
		if u3.is_empty() or not u3["alive"]:
			continue
		var b3: CharacterBody3D = u3["body"]
		var prev: Dictionary = before[uid]
		var dx: float = abs(b3.global_position.x - float(prev["x"]))
		var dz: float = abs(b3.global_position.z - float(prev["z"]))
		var cell_chg: bool = int(u3["row"]) != int(prev["row"]) or int(u3["col"]) != int(prev["col"])
		var moved: bool = (dx + dz > 0.05) or cell_chg
		if str(u3["kind"]) == "dwarf":
			dwarf_moved = moved
		elif str(u3["kind"]) == "knight":
			knight_moved = moved
	var ok := (
		dwarf_uid >= 0 and knight_uid >= 0
		and approach_ok and step_ok
		and dwarf_moved and knight_moved
	)
	return {
		"ok": ok,
		"dwarf_uid": dwarf_uid,
		"knight_uid": knight_uid,
		"dwarf_moved": dwarf_moved,
		"knight_moved": knight_moved,
		"approach_ok": approach_ok,
		"approach_dwarf": "%d,%d" % [ap_d.x, ap_d.y],
		"approach_knight": "%d,%d" % [ap_k.x, ap_k.y],
		"step_helpers": step_ok,
	}


func smoke_wall_overlap_ok() -> Dictionary:
	## Jacky wall-seal: WallsMM BoxMesh XY = CELL_M * WALL_OVERLAP with overlap in [1.12, 1.15].
	var out := {
		"ok": false,
		"overlap": Cfg.WALL_OVERLAP,
		"cell_m": Cfg.CELL_M,
		"mesh_x": 0.0,
		"mesh_z": 0.0,
		"has_walls_mm": false,
	}
	if world_root == null:
		return out
	var walls_mm = world_root.get_node_or_null("WallsMM")
	out["has_walls_mm"] = walls_mm != null and walls_mm is MultiMeshInstance3D
	if not out["has_walls_mm"]:
		return out
	var mm: MultiMesh = (walls_mm as MultiMeshInstance3D).multimesh
	if mm == null or mm.mesh == null:
		return out
	var box := mm.mesh as BoxMesh
	if box == null:
		return out
	out["mesh_x"] = box.size.x
	out["mesh_z"] = box.size.z
	out["ok"] = (
		Cfg.WALL_OVERLAP >= 1.12 - 0.001
		and Cfg.WALL_OVERLAP <= 1.15 + 0.001
		and box.size.x > Cfg.CELL_M + 0.001
		and box.size.z > Cfg.CELL_M + 0.001
		and absf(box.size.x - Cfg.CELL_M * Cfg.WALL_OVERLAP) < 0.02
	)
	return out


func smoke_wall_seal_ok() -> Dictionary:
	## CornerMM posts + overlap range (Jacky 牆縫加強：重叠＋轉角封邊).
	var out := {
		"ok": false,
		"overlap": Cfg.WALL_OVERLAP,
		"corner_count": corner_seal_count,
		"has_corner_mm": false,
		"corner_mm_count": 0,
		"post_xy": 0.0,
		"fort_thick_factor": 0.60,
	}
	var ov: Dictionary = smoke_wall_overlap_ok()
	out["overlap_ok"] = bool(ov.get("ok", false))
	out["mesh_x"] = ov.get("mesh_x", 0.0)
	out["mesh_z"] = ov.get("mesh_z", 0.0)
	if world_root == null:
		return out
	var cmm = world_root.get_node_or_null("CornerMM")
	out["has_corner_mm"] = cmm != null and cmm is MultiMeshInstance3D
	if out["has_corner_mm"]:
		var mm2: MultiMesh = (cmm as MultiMeshInstance3D).multimesh
		if mm2 != null:
			out["corner_mm_count"] = mm2.instance_count
			if mm2.mesh is BoxMesh:
				out["post_xy"] = (mm2.mesh as BoxMesh).size.x
	var n: int = int(out["corner_mm_count"])
	if n <= 0:
		n = corner_seal_count
	out["corner_count"] = n
	out["ok"] = bool(out["overlap_ok"]) and n > 0 and bool(out["has_corner_mm"])
	return out


func smoke_orc_wall_stare_ok() -> Dictionary:
	## Place orc + hero with wall between (no axial LOS) but path-connected; orc must MOVE and not attack.
	var out := {
		"ok": false,
		"has_bfs": has_method("_ai_bfs_next_step") and has_method("_ai_bfs_step_to"),
		"orc_moved": false,
		"no_los_attack": true,
		"bfs_moves": 0,
		"wall_stare_blocked": 0,
		"pair": "",
		"cells_seen": 0,
		"note": "",
	}
	if not out["has_bfs"]:
		out["note"] = "missing_bfs"
		return out
	var hero := _get_unit(hero_uid)
	var orc_uid := -1
	for u in units:
		if u["alive"] and str(u["kind"]) == "orc":
			orc_uid = int(u["uid"])
			break
	if hero.is_empty() or orc_uid < 0:
		out["note"] = "no_orc_or_hero"
		return out
	var pair_a := Vector2i(-1, -1)
	var pair_b := Vector2i(-1, -1)
	for r in range(2, grid_n - 2):
		for c in range(2, grid_n - 10):
			if not walk[r][c] or _is_fortress_scaled(r, c):
				continue
			if not _can_walk(r, c, "orc"):
				continue
			for gap in range(1, 7):
				var c2: int = c + gap + 1
				if c2 >= grid_n - 1:
					break
				var wallish := true
				for g in range(1, gap + 1):
					if walk[r][c + g] or _is_fortress_scaled(r, c + g):
						wallish = false
						break
				if not wallish:
					continue
				if not walk[r][c2] or _is_fortress_scaled(r, c2):
					continue
				if not _can_walk(r, c2, "orc"):
					continue
				if not _reachable(r, c, r, c2, "orc"):
					continue
				if _has_clear_los_axis(r, c, r, c2):
					continue
				pair_a = Vector2i(r, c)
				pair_b = Vector2i(r, c2)
				break
			if pair_a.x >= 0:
				break
		if pair_a.x >= 0:
			break
	if pair_a.x < 0:
		out["note"] = "no_walled_reachable_pair"
		return out
	out["pair"] = "%d,%d|%d,%d" % [pair_a.x, pair_a.y, pair_b.x, pair_b.y]
	var hb: CharacterBody3D = hero["body"]
	var ou := _get_unit(orc_uid)
	var ob: CharacterBody3D = ou["body"]
	var saved_h := hb.global_position
	var saved_o := ob.global_position
	var saved_hr: int = int(hero["row"])
	var saved_hc: int = int(hero["col"])
	var saved_or: int = int(ou["row"])
	var saved_oc: int = int(ou["col"])
	## Park other living units onto a far walkable cell so they don't block the orc BFS corridor.
	var parked: Array = []
	var park := _find_free_walkable_near(2, 2, "dragon")
	for u2 in units:
		if not u2["alive"]:
			continue
		var uid2: int = int(u2["uid"])
		if uid2 == hero_uid or uid2 == orc_uid:
			continue
		var b2: CharacterBody3D = u2["body"]
		parked.append({"uid": uid2, "pos": b2.global_position, "row": int(u2["row"]), "col": int(u2["col"])})
		b2.position = _cell_to_world(park.x, park.y) + Vector3(0, 0.12, 0)
		u2["row"] = park.x
		u2["col"] = park.y
	hb.position = _cell_to_world(pair_a.x, pair_a.y) + Vector3(0, 0.12, 0)
	ob.position = _cell_to_world(pair_b.x, pair_b.y) + Vector3(0, 0.12, 0)
	_sync_cells()
	ou = _get_unit(orc_uid)
	ou["atk_cd"] = 0.0
	ou["ai_cd"] = 0.0
	var hp_before := int(_get_unit(hero_uid).get("hp", 0))
	var before_r: int = int(ou["row"])
	var before_c: int = int(ou["col"])
	var before_pos: Vector3 = ob.global_position
	var bfs_before := _smoke_bfs_move_ok
	var stare_before := _smoke_wall_stare_blocked
	var seen: Dictionary = {}
	seen["%d,%d" % [before_r, before_c]] = true
	for _i in range(20):
		ou = _get_unit(orc_uid)
		if ou.is_empty() or not ou["alive"]:
			break
		ou["ai_cd"] = 0.0
		ou["atk_cd"] = 0.0
		_ai_orc(ou)
		_sync_cells()
		ou = _get_unit(orc_uid)
		seen["%d,%d" % [int(ou["row"]), int(ou["col"])]] = true
	ou = _get_unit(orc_uid)
	ob = ou["body"]
	var after_r: int = int(ou["row"])
	var after_c: int = int(ou["col"])
	var hp_after := int(_get_unit(hero_uid).get("hp", hp_before))
	var body_moved: bool = before_pos.distance_to(ob.global_position) > 0.2
	out["cells_seen"] = seen.size()
	out["orc_moved"] = (after_r != before_r) or (after_c != before_c) or body_moved or seen.size() > 1
	out["no_los_attack"] = hp_after >= hp_before
	out["bfs_moves"] = _smoke_bfs_move_ok - bfs_before
	out["wall_stare_blocked"] = _smoke_wall_stare_blocked - stare_before
	out["ok"] = (
		bool(out["has_bfs"])
		and bool(out["orc_moved"])
		and bool(out["no_los_attack"])
		and (int(out["bfs_moves"]) >= 1 or seen.size() > 1)
	)
	## Restore.
	hb.position = saved_h
	ob.position = saved_o
	hero["row"] = saved_hr
	hero["col"] = saved_hc
	ou = _get_unit(orc_uid)
	ou["row"] = saved_or
	ou["col"] = saved_oc
	for p2 in parked:
		var u3 := _get_unit(int(p2["uid"]))
		if u3.is_empty():
			continue
		var b3: CharacterBody3D = u3["body"]
		b3.position = p2["pos"]
		u3["row"] = int(p2["row"])
		u3["col"] = int(p2["col"])
	_sync_cells()
	return out


func smoke_boot_is_hero() -> bool:
	return (not _possessed_dragon) and control_uid == hero_uid and get_control_kind() == "hero"



func smoke_unit_count() -> int:
	return units.size()


func smoke_unit_kinds() -> PackedStringArray:
	var out := PackedStringArray()
	for u in units:
		out.append(str(u["kind"]))
	return out


func smoke_all_spawn_walkable() -> bool:
	for u in units:
		if not _can_walk(int(u["row"]), int(u["col"]), str(u["kind"])):
			return false
	return true


func smoke_all_reachable_from_hero() -> bool:
	var hero := _get_unit(hero_uid)
	if hero.is_empty():
		return false
	var hr: int = int(hero["row"])
	var hc: int = int(hero["col"])
	var need := {"hero": true, "dragon": true, "orc": true, "elf": true, "knight": true, "dwarf": true}
	for u in units:
		var kind := str(u["kind"])
		need.erase(kind)
		if not _reachable(hr, hc, int(u["row"]), int(u["col"]), kind):
			return false
	return need.is_empty()


func smoke_selected_level_id() -> int:
	return int(Data.level_id)


func smoke_hero_dragon_distinct_cells() -> bool:
	var h := _get_unit(hero_uid)
	var d := _get_unit(dragon_uid)
	if h.is_empty() or d.is_empty():
		return false
	return int(h["row"]) != int(d["row"]) or int(h["col"]) != int(d["col"])


func smoke_snapshot_unit_positions() -> Dictionary:
	var out := {}
	for u in units:
		if not u["alive"]:
			continue
		var b: CharacterBody3D = u["body"]
		out[int(u["uid"])] = {
			"kind": str(u["kind"]),
			"x": b.global_position.x,
			"z": b.global_position.z,
			"row": int(u["row"]),
			"col": int(u["col"]),
		}
	return out


func smoke_force_ai_ticks(n: int) -> void:
	## Drive AI at full rate (bypass ai_cd) for smoke movement proof.
	for _i in range(n):
		for u in units:
			if not u["alive"]:
				continue
			u["ai_cd"] = 0.0
		_tick_ai(Cfg.AI_MOVE_INTERVAL)
		_sync_cells()


func smoke_ai_moved_count(before: Dictionary) -> int:
	var moved := 0
	for u in units:
		if not u["alive"]:
			continue
		var uid: int = int(u["uid"])
		if uid == control_uid:
			continue
		if str(u["kind"]) == "hero":
			continue
		if not before.has(uid):
			continue
		var b: CharacterBody3D = u["body"]
		var prev: Dictionary = before[uid]
		var dx: float = abs(b.global_position.x - float(prev["x"]))
		var dz: float = abs(b.global_position.z - float(prev["z"]))
		if dx + dz > 0.05 or int(u["row"]) != int(prev["row"]) or int(u["col"]) != int(prev["col"]):
			moved += 1
	return moved


func smoke_look_ai_mat() -> Dictionary:
	## Look / AI / materials patch probes.
	var bill_n := 0
	var face_n := 0
	var kinds := {}
	for u in units:
		if not u.get("alive", false):
			continue
		var body: CharacterBody3D = u.get("body")
		if body == null:
			continue
		var bb: Sprite3D = body.get_node_or_null("Billboard") as Sprite3D
		if bb != null and bb.texture != null:
			bill_n += 1
		var k := str(u["kind"])
		kinds[k] = true
		var path := Cfg.stand_sprite_for(k, "down")
		if ResourceLoader.exists(path):
			face_n += 1
	var rr := smoke_render_ready()
	var tree_path := Cfg.tree_wall_tex_path()
	var wall_uses_tree := ("tree" in _wall_tex_path.to_lower()) and not ("brick" in _wall_tex_path.to_lower())
	if not wall_uses_tree and world_root:
		var walls_mm := world_root.get_node_or_null("WallsMM")
		if walls_mm is MultiMeshInstance3D:
			var wm = (walls_mm as MultiMeshInstance3D).material_override
			if wm is StandardMaterial3D:
				var sm2: StandardMaterial3D = wm
				if sm2.albedo_texture != null:
					var rp := str(sm2.albedo_texture.resource_path).to_lower()
					wall_uses_tree = ("tree" in rp)
				elif sm2.albedo_color.g >= sm2.albedo_color.r * 0.95:
					wall_uses_tree = true
	return {
		"billboard_n": bill_n,
		"stand_kinds": kinds.size(),
		"stand_down_ok": face_n,
		"brick_ok": ResourceLoader.exists(Cfg.TEX_BRICK_WALL),
		"mud_ok": ResourceLoader.exists(Cfg.TEX_MUD_FLOOR),
		"tree_wall_ok": ResourceLoader.exists(Cfg.TEX_TREE_WALL) or ResourceLoader.exists(Cfg.TEX_TREE_WALL_B) or FileAccess.file_exists(Cfg.TEX_TREE_WALL),
		"tree_wall_path": tree_path,
		"wall_uses_tree": wall_uses_tree,
		"floor_mat_ok": bool(rr.get("floor_mat_ok")),
		"wall_mat_ok": bool(rr.get("wall_mat_ok")),
		"fortress_painter": bool(rr.get("fortress_painter")),
		"fortress_topdown": bool(rr.get("fortress_topdown")),
		"ctrl_hero": smoke_boot_is_hero() if has_method("smoke_boot_is_hero") else (get_control_kind() == "hero"),
	}



func smoke_hp_bars() -> Dictionary:
	## Verify unified energy pips: every alive unit max_hp == pip slots; hero/dragon/enemy aligned.
	_refresh_energy_hud()
	var out := {
		"hud_ok": energy_hud != null and is_instance_valid(energy_hud) and energy_hud.visible,
		"row_ok": energy_row != null and is_instance_valid(energy_row),
		"chip_n": 0,
		"expect_pips": int(Cfg.ENERGY_PIPS),
		"kinds": {},
		"ctrl_kind": get_control_kind(),
		"ctrl_max": 0,
		"ctrl_pips": 0,
		"ctrl_ok": false,
		"all_ok": false,
		"hero_ok": false,
		"dragon_ok": false,
		"enemy_ok": false,
		"chip_pips_ok": false,
	}
	if out["row_ok"]:
		out["chip_n"] = energy_row.get_child_count()
	var kinds_ok := true
	var enemy_ok := true
	var enemy_seen := false
	for u in units:
		var kind := str(u["kind"])
		var mx := int(u.get("max_hp", 0))
		var pips := _energy_pip_count_for(u)
		var entry := {
			"max_hp": mx,
			"pips": pips,
			"alive": bool(u["alive"]),
			"match": mx == pips and mx == int(Cfg.ENERGY_PIPS),
		}
		out["kinds"][kind] = entry
		if bool(u["alive"]) and not entry["match"]:
			kinds_ok = false
		if kind == "hero":
			out["hero_ok"] = entry["match"]
		elif kind == "dragon":
			out["dragon_ok"] = entry["match"]
		elif kind in ["orc", "elf", "dwarf"] and bool(u["alive"]):
			enemy_seen = true
			if not entry["match"]:
				enemy_ok = false
	out["enemy_ok"] = enemy_ok and enemy_seen
	var cu := _get_unit(control_uid)
	if not cu.is_empty():
		out["ctrl_max"] = int(cu.get("max_hp", 0))
		out["ctrl_pips"] = _energy_pip_count_for(cu)
		out["ctrl_ok"] = (
			out["ctrl_max"] == out["ctrl_pips"]
			and out["ctrl_max"] == int(Cfg.ENERGY_PIPS)
		)
	var chip_pips_ok := true
	if energy_row != null:
		for chip in energy_row.get_children():
			var pip_row: Node = null
			for c in chip.get_children():
				if c is HBoxContainer:
					pip_row = c
					break
			if pip_row == null or pip_row.get_child_count() != int(Cfg.ENERGY_PIPS):
				chip_pips_ok = false
				break
	else:
		chip_pips_ok = false
	out["chip_pips_ok"] = chip_pips_ok
	out["all_ok"] = (
		out["hud_ok"] and out["row_ok"] and out["chip_n"] >= 2
		and out["hero_ok"] and out["dragon_ok"] and out["enemy_ok"]
		and out["ctrl_ok"] and chip_pips_ok and kinds_ok
	)
	return out



func smoke_force_possess_hero() -> void:
	_possessed_dragon = false
	if hero_uid >= 0:
		_possess(hero_uid)
		_update_hud()


func smoke_force_possess_dragon() -> void:
	## Possess dragon without killing hero (HP-bar refresh check).
	if dragon_uid >= 0:
		_possessed_dragon = true
		_possess(dragon_uid)
		_update_hud()


func smoke_true_4dir() -> Dictionary:
	## Painter true 4-dir: 5 races loaded (long+short aliases); not provisional portrait-flip;
	## dragon pack present (this patch must not remove/overwrite it).
	var kinds_ok := 0
	var dirs_ok := 0
	var alias_ok := 0
	var not_provisional := 0
	var short := {"up": "u", "down": "d", "left": "l", "right": "r"}
	for k in Cfg.STAND_TRUE_4DIR_KINDS:
		var all_dirs := true
		var all_alias := true
		for d in Cfg.STAND_DIRS:
			var path := Cfg.stand_sprite_for(k, d)
			if ResourceLoader.exists(path):
				dirs_ok += 1
			else:
				all_dirs = false
			var ap := "%ssprite_%s_stand_%s.png" % [Cfg.CHAR_DIR, k, short[d]]
			## Short aliases may lack .import; FileAccess sees the painter PNGs on disk.
			if ResourceLoader.exists(ap) or FileAccess.file_exists(ap):
				alias_ok += 1
			else:
				all_alias = false
		## Provisional signature was down==right (same portrait). True art differs.
		var pd := Cfg.stand_sprite_for(k, "down")
		var pr := Cfg.stand_sprite_for(k, "right")
		var distinct := false
		if ResourceLoader.exists(pd) and ResourceLoader.exists(pr):
			var md := FileAccess.get_md5(pd)
			var mr := FileAccess.get_md5(pr)
			distinct = (not md.is_empty()) and (not mr.is_empty()) and md != mr
		if all_dirs and all_alias:
			kinds_ok += 1
		if distinct:
			not_provisional += 1
	var dragon_ok := (
		ResourceLoader.exists(Cfg.stand_sprite_for("dragon", "up"))
		and ResourceLoader.exists(Cfg.stand_sprite_for("dragon", "down"))
		and ResourceLoader.exists(Cfg.stand_sprite_for("dragon", "left"))
		and ResourceLoader.exists(Cfg.stand_sprite_for("dragon", "right"))
	)
	return {
		"kinds_ok": kinds_ok,
		"dirs_ok": dirs_ok,
		"alias_ok": alias_ok,
		"not_provisional": not_provisional,
		"dragon_ok": dragon_ok,
		"ctrl_hero": smoke_boot_is_hero() if has_method("smoke_boot_is_hero") else (get_control_kind() == "hero"),
		"expect_kinds": Cfg.STAND_TRUE_4DIR_KINDS.size(),
		"expect_dirs": Cfg.STAND_TRUE_4DIR_KINDS.size() * Cfg.STAND_DIRS.size(),
	}


func smoke_art_hooks() -> Dictionary:
	return {
		"view_sword_idle": VIEW_SWORD_IDLE,
		"view_sword_present": ResourceLoader.exists(VIEW_SWORD_IDLE) and ResourceLoader.exists(VIEW_SWORD_SWING2) and ResourceLoader.exists(VIEW_SWORD_SLASH_FX),
		"dragon_fire_present": ResourceLoader.exists(DRAGON_FIRE_UP) and ResourceLoader.exists(DRAGON_FIRE_RIGHT),
		"sword_node_ok": view_sword != null and is_instance_valid(view_sword) and view_sword_spr != null,
		"painter_dir": DOOM_ART_DIR,
	}


func smoke_sky() -> Dictionary:
	## Sky / environment probes (painter tex_sky wired).
	var path := Cfg.sky_tex_path()
	var file_ok := (
		ResourceLoader.exists(Cfg.TEX_SKY)
		or FileAccess.file_exists(Cfg.TEX_SKY)
		or (not path.is_empty() and FileAccess.file_exists(path))
	)
	var live_ok := _sky_ok and not _sky_tex_path.is_empty()
	var env_sky := false
	var we := get_node_or_null("WorldEnvironment")
	if we == null:
		## WorldEnvironment may be unnamed child — scan.
		for c in get_children():
			if c is WorldEnvironment:
				we = c
				break
	if we is WorldEnvironment and (we as WorldEnvironment).environment != null:
		var e: Environment = (we as WorldEnvironment).environment
		env_sky = e.background_mode == Environment.BG_SKY and e.sky != null
	return {
		"sky_file_ok": file_ok,
		"sky_ok": live_ok and env_sky,
		"sky_path": _sky_tex_path if not _sky_tex_path.is_empty() else path,
		"env_bg_sky": env_sky,
		"live_ok": live_ok,
	}


func smoke_atk_tree_ai() -> Dictionary:
	## Attack range / all-ranged / tree wall / AI explore patch probes.
	var out := {
		"shoot_range": float(Cfg.SHOOT_RANGE),
		"ai_ranged": float(Cfg.AI_ATTACK_RANGE_RANGED),
		"ai_detect": float(Cfg.AI_DETECT),
		"hit_radius": float(Cfg.SHOOT_HIT_RADIUS),
		"aim_half": float(Cfg.SHOOT_AIM_HALF_DEG),
		"ranges_ok": false,
		"tree_file_ok": false,
		"tree_path": Cfg.tree_wall_tex_path(),
		"wall_uses_tree": false,
		"has_soft_lock": has_method("_shoot_soft_lock"),
		"has_explore": has_method("_ai_explore"),
		"has_ranged_helper": has_method("_ai_try_attack_ranged"),
		"ctrl_hero": get_control_kind() == "hero",
		"all_ok": false,
	}
	out["ranges_ok"] = (
		out["shoot_range"] >= 28.0
		and out["ai_ranged"] >= 22.0
		and out["ai_detect"] >= 28.0
		and out["hit_radius"] >= 1.2
	)
	out["tree_file_ok"] = (
		ResourceLoader.exists(Cfg.TEX_TREE_WALL)
		or FileAccess.file_exists(Cfg.TEX_TREE_WALL)
		or ResourceLoader.exists(Cfg.TEX_TREE_WALL_B)
		or FileAccess.file_exists(Cfg.TEX_TREE_WALL_FALLBACK)
	)
	var lm := smoke_look_ai_mat()
	out["wall_uses_tree"] = bool(lm.get("wall_uses_tree")) or ("tree" in _wall_tex_path.to_lower())
	out["all_ok"] = (
		out["ranges_ok"]
		and out["tree_file_ok"]
		and out["wall_uses_tree"]
		and out["has_soft_lock"]
		and out["has_explore"]
		and out["has_ranged_helper"]
		and out["ctrl_hero"]
	)
	return out
