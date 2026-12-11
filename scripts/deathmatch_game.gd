extends Node2D
## Deathmatch Trial — Independent of Maze fog/search. Own full-map minimap (no fog).
## Map: read-only via Maze2DData.select_level(DEMO_LEVEL_ID) + load_matrix.
## Statue cells walkable; statues removed after spawn. Castle = hero only.

const Data = preload("res://scripts/maze_2d_data.gd")
const Tex = preload("res://scripts/maze_2d_tex.gd")
const Cfg = preload("res://scripts/deathmatch_config.gd")

const TREE_SPRITE := "res://assets/2d/sprite_tree_1x1_b.png"
const GRASS_TILES := [
	"res://assets/2d/tile_grass_1x1.png",
	"res://assets/2d/tile_grass_1x1_b.png",
]
const COLOR_TREE_GROUND := Color("6B9E4A")
const DPAD_TEX_UP := "res://assets/2d/ui_dpad_up.png"
const DPAD_TEX_UP_P := "res://assets/2d/ui_dpad_up_pressed.png"
const DPAD_TEX_DOWN := "res://assets/2d/ui_dpad_down.png"
const DPAD_TEX_DOWN_P := "res://assets/2d/ui_dpad_down_pressed.png"
const DPAD_TEX_LEFT := "res://assets/2d/ui_dpad_left.png"
const DPAD_TEX_LEFT_P := "res://assets/2d/ui_dpad_left_pressed.png"
const DPAD_TEX_RIGHT := "res://assets/2d/ui_dpad_right.png"
const DPAD_TEX_RIGHT_P := "res://assets/2d/ui_dpad_right_pressed.png"
const DPAD_TEX_CENTER := "res://assets/2d/ui_dpad_center.png"
const DPAD_TEX_CENTER_P := "res://assets/2d/ui_dpad_center_pressed.png"

## South-of-entrance seal (same cells as Maze); not walkable decoration outside 30×30.
const ENTRANCE_SEAL_CELLS := [
	Vector2i(30, 12),
	Vector2i(30, 13),
	Vector2i(30, 14),
]

var matrix: Array = []
var units: Array = []  # Dictionaries
var _next_uid := 1
var _move_cd := 0.0
var _pad_dr := 0
var _pad_dc := 0
var _pad_from_keyboard := false
var _atk_pad_dr := 0
var _atk_pad_dc := 0
var _atk_melee_held := false
var _match_over := false
var _result_text := ""
var _elapsed := 0.0
var _spawn_origins: Dictionary = {}  # kind -> Array[Vector2i] of spawn cells
var _respawn_timers: Dictionary = {}  # kind -> float remaining

@onready var maze_layer: Node2D = $MazeLayer
@onready var fortress_sprite: Sprite2D = $Fortress
@onready var units_layer: Node2D = $UnitsLayer
@onready var camera: Camera2D = $Camera2D
@onready var hud_label: Label = $UI/HudLabel
@onready var hint_label: Label = $UI/HintLabel
@onready var result_panel: Control = $UI/ResultPanel
@onready var result_label: Label = $UI/ResultPanel/ResultLabel
@onready var return_button: Button = $UI/ResultPanel/ReturnButton

var dpad_move: Control = null  ## DPadMove 四向鍵 (Jacky 2026-11-08 revert from virtual joystick)
var dpad_atk: Control = null
var hero_uid := -1
var dragon_uid := -1
var spawn_hero_cell := Vector2i.ZERO
var spawn_dragon_cell := Vector2i.ZERO

## Attack VFX (painter PNG) + bottom energy HUD (presentation only).
var fx_layer: Node2D = null
var energy_hud: Control = null
var energy_row: HBoxContainer = null
var energy_title: Label = null
var _fx_ttl: Array = []  # {node: Node, ttl: float}
var _energy_sig := ""
var _fx_tex_cache: Dictionary = {}  # path -> Texture2D
var _smoke_last_fx: Array = []  # recent spawn records for smoke
const FX_PNG_TTL := 0.28
const FX_DIR := "res://assets/2d/fx/"
const FX_KINDS := ["hero", "dragon", "orc", "knight", "elf", "dwarf"]

## DM minimap (full map from start — no fog reveal).
const MINIMAP_FRAME := "res://assets/2d/ui_minimap_frame.png"
const MINIMAP_HUD_FRAC := 0.28
const MINIMAP_EXPANDED_FRAC := 0.88
const MINIMAP_EDGE_MARGIN := 8.0
const MINIMAP_FRAME_ART_SIZE := 512.0
const MINIMAP_FRAME_HOLE_INSET := 72.0
const MINIMAP_FRAME_SAFE_INSET := 4.0
const MINIMAP_TOGGLE_DEBOUNCE_MS := 220
const COLOR_MINI_PATH := Color("90EE90")
const COLOR_MINI_WALL := Color("1B5E20")
const COLOR_MINI_FORTRESS := Color(0.95, 0.55, 0.15, 1)
const COLOR_MINI_HERO := Color(0.75, 0.35, 0.95, 1)
const COLOR_MINI_DRAGON := Color(1.0, 0.85, 0.1, 1)
const COLOR_MINI_ORC := Color(0.9, 0.2, 0.2, 1)
const COLOR_MINI_ELF := Color(0.95, 0.9, 0.2, 1)
const COLOR_MINI_KNIGHT := Color(0.25, 0.45, 0.95, 1)
const COLOR_MINI_DWARF := Color(0.95, 0.55, 0.75, 1)
## AI behavior knobs (Jacky 2026-10-29).
const AI_FLEE_HP := 1
const AI_RANGED_MAX := 8
const AI_DWARF_FORTRESS_LEASH := 10
const AI_KNIGHT_CASTLE_FOCUS := 12
const AI_ORC_PLAYER_BIAS := 3  ## Chebyshev weight favoring hero

var minimap_rect: TextureRect = null
var minimap_frame: Control = null
var minimap_hit: Control = null
var _minimap_img: Image = null
var _minimap_tex: ImageTexture = null
var _minimap_expanded := false
var _last_minimap_toggle_ms := 0
var _minimap_sig := ""


func _ready() -> void:
	Data.select_level(Cfg.selected_level_id)
	matrix = Data.load_matrix()
	if matrix.is_empty():
		push_error("DM: failed to load matrix")
		return
	RenderingServer.set_default_clear_color(Color(0, 0, 0, 1))
	_build_maze_visual()
	_place_exterior_trees()
	_place_entrance_seal_trees()
	_place_fortress()
	_spawn_all()
	_setup_camera()
	_setup_dpads()
	_setup_result_ui()
	_ensure_fx_layer()
	_setup_energy_hud()
	_setup_minimap()
	_init_respawn()
	_setup_pause()
	_update_hud()
	_update_minimap()
	hint_label.text = "DPad L move · Melee center-R · Ranged dir-R · Reach castle or wipe orc/elf/dwarf"
	print("DM_READY level=%d display=%d difficulty=%s fortress=rows%d-%d cols%d-%d" % [
		Data.level_id, Data.display_level_number(), Cfg.difficulty,
		Data.FORTRESS_ROW0, Data.FORTRESS_ROW1, Data.FORTRESS_COL0, Data.FORTRESS_COL1
	])


func _setup_result_ui() -> void:
	result_panel.visible = false
	return_button.pressed.connect(_on_return_menu)
	return_button.focus_mode = Control.FOCUS_NONE


func _init_respawn() -> void:
	for kind in ["orc", "elf", "knight", "dwarf"]:
		_respawn_timers[kind] = Cfg.respawn_interval()


func _build_maze_visual() -> void:
	for c in maze_layer.get_children():
		c.queue_free()
	var grass_imgs: Array = []
	for p in GRASS_TILES:
		var img := Image.new()
		var abs_p := ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(abs_p) and img.load(abs_p) == OK:
			grass_imgs.append(img)
	var floor_img := Image.create(Data.SIZE * Data.CELL_SIZE, Data.SIZE * Data.CELL_SIZE, false, Image.FORMAT_RGBA8)
	floor_img.fill(COLOR_TREE_GROUND)
	for r in range(Data.SIZE):
		for c in range(Data.SIZE):
			var walk := _is_path_or_special(r, c)
			if walk and grass_imgs.size() > 0:
				var g: Image = grass_imgs[(r * 7 + c * 3) % grass_imgs.size()]
				var dest := Rect2i(c * Data.CELL_SIZE, r * Data.CELL_SIZE, Data.CELL_SIZE, Data.CELL_SIZE)
				var src := Rect2i(0, 0, mini(g.get_width(), Data.CELL_SIZE), mini(g.get_height(), Data.CELL_SIZE))
				floor_img.blit_rect(g, src, dest.position)
	var floor_tex := ImageTexture.create_from_image(floor_img)
	var floor_spr := Sprite2D.new()
	floor_spr.name = "Floor"
	floor_spr.texture = floor_tex
	floor_spr.centered = false
	floor_spr.position = Vector2.ZERO
	floor_spr.z_index = 0
	maze_layer.add_child(floor_spr)
	var tree_tex: Texture2D = Tex.load_texture(TREE_SPRITE)
	for r in range(Data.SIZE):
		for c in range(Data.SIZE):
			if _is_path_or_special(r, c):
				continue
			if tree_tex == null:
				continue
			var spr := Sprite2D.new()
			spr.texture = tree_tex
			spr.centered = true
			spr.position = Data.cell_center_px(r, c)
			var target := float(Data.CELL_SIZE) * 1.15
			spr.scale = Vector2(target / tree_tex.get_width(), target / tree_tex.get_height())
			spr.z_index = 1
			maze_layer.add_child(spr)


func _is_path_or_special(r: int, c: int) -> bool:
	## DM: path OR statue cell OR fortress — statues become walkable.
	if Data.is_fortress_cell(r, c):
		return true
	if Data.is_statue_cell(r, c):
		return true
	if not Data.in_bounds(r, c):
		return false
	return int(matrix[r][c]) == 0


func can_walk_dm(row: int, col: int, kind: String) -> bool:
	if not Data.in_bounds(row, col):
		return false
	if Data.is_fortress_cell(row, col):
		## Only hero may enter castle.
		return kind == "hero"
	if Data.is_statue_cell(row, col):
		return true
	return int(matrix[row][col]) == 0


func _place_fortress() -> void:
	var path: String = Data.fortress_sprite_path_resolved()
	var tex: Texture2D = Tex.load_texture(path)
	fortress_sprite.texture = tex
	fortress_sprite.centered = false
	var top_left := Vector2(Data.FORTRESS_COL0 * Data.CELL_SIZE, Data.FORTRESS_ROW0 * Data.CELL_SIZE)
	fortress_sprite.position = top_left
	if tex:
		var block := Vector2(
			float(Data.FORTRESS_COL1 - Data.FORTRESS_COL0 + 1) * Data.CELL_SIZE,
			float(Data.FORTRESS_ROW1 - Data.FORTRESS_ROW0 + 1) * Data.CELL_SIZE
		)
		fortress_sprite.scale = block / Vector2(tex.get_width(), tex.get_height())
	fortress_sprite.z_index = 2
	fortress_sprite.visible = true


## tree_b ring outside 30×30 (DM has no Fog — ring frames the maze like Maze exterior look).
func _place_exterior_trees() -> void:
	var existing: Node = maze_layer.get_node_or_null("ExteriorTrees")
	if existing:
		existing.queue_free()
	var root := Node2D.new()
	root.name = "ExteriorTrees"
	root.z_index = 1
	maze_layer.add_child(root)
	var tex: Texture2D = Tex.load_texture(TREE_SPRITE) if Tex.file_ok(TREE_SPRITE) else null
	if tex == null:
		push_warning("DM: exterior tree texture missing")
		return
	var target := float(Data.CELL_SIZE) * 1.15
	var sc := Vector2(target / float(tex.get_width()), target / float(tex.get_height()))
	## One-cell ring: rows/cols -1 and SIZE.
	for r in range(-1, Data.SIZE + 1):
		for c in range(-1, Data.SIZE + 1):
			var on_ring := (r < 0 or r >= Data.SIZE or c < 0 or c >= Data.SIZE)
			if not on_ring:
				continue
			## Skip pure entrance gap directly south of spawn corridor (seal handles those 3).
			if r == 30 and c >= 12 and c <= 14:
				continue
			var ts := Sprite2D.new()
			ts.texture = tex
			ts.centered = true
			ts.position = Data.cell_center_px(r, c)
			ts.scale = sc
			root.add_child(ts)
	print("DM_EXTERIOR_TREES n=%d" % root.get_child_count())


func _place_entrance_seal_trees() -> void:
	for host in [maze_layer, self]:
		if host == null:
			continue
		var existing: Node = host.get_node_or_null("EntranceSeal")
		if existing:
			existing.queue_free()
	var seal := Node2D.new()
	seal.name = "EntranceSeal"
	seal.z_as_relative = false
	seal.z_index = 11
	add_child(seal)
	var tex: Texture2D = Tex.load_texture(TREE_SPRITE) if Tex.file_ok(TREE_SPRITE) else null
	if tex == null:
		return
	var target := float(Data.CELL_SIZE) * 1.15
	var sc := Vector2(target / float(tex.get_width()), target / float(tex.get_height()))
	for cell in ENTRANCE_SEAL_CELLS:
		var r: int = int(cell.x)
		var c: int = int(cell.y)
		var ts := Sprite2D.new()
		ts.texture = tex
		ts.centered = true
		ts.position = Data.cell_center_px(r, c)
		ts.scale = sc
		seal.add_child(ts)
	print("DM_ENTRANCE_SEAL n=%d" % seal.get_child_count())


func count_exterior_tree_sprites() -> int:
	var n: Node = maze_layer.get_node_or_null("ExteriorTrees") if maze_layer else null
	if n == null:
		return 0
	return n.get_child_count()


func count_entrance_seal_trees() -> int:
	var n: Node = get_node_or_null("EntranceSeal")
	if n == null and maze_layer:
		n = maze_layer.get_node_or_null("EntranceSeal")
	if n == null:
		return 0
	return n.get_child_count()


func race_positions_snapshot() -> Dictionary:
	var out := {}
	for kind in ["orc", "elf", "knight", "dwarf"]:
		out[kind] = []
	for u in units:
		if not u["alive"]:
			continue
		var k := str(u["kind"])
		if out.has(k):
			(out[k] as Array).append(Vector2i(int(u["row"]), int(u["col"])))
	return out


func _spawn_all() -> void:
	units.clear()
	_spawn_origins.clear()
	## Dragon on entrance; hero ONE cell above (north / smaller row), same column — never blocked by dragon.
	var dr_row: int = Data.SPAWN_ROW
	var dr_col: int = Data.SPAWN_COL
	var hr_row: int = dr_row - 1
	var hr_col: int = dr_col
	if not can_walk_dm(hr_row, hr_col, "hero"):
		## Fallback: scan northward same col, then any free cell north of dragon.
		hr_row = -1
		for r in range(dr_row - 1, -1, -1):
			if can_walk_dm(r, dr_col, "hero"):
				hr_row = r
				hr_col = dr_col
				break
		if hr_row < 0:
			for d in [Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(-2, 0)]:
				var nr: int = dr_row + int(d.x)
				var nc: int = dr_col + int(d.y)
				if can_walk_dm(nr, nc, "hero"):
					hr_row = nr
					hr_col = nc
					break
		if hr_row < 0:
			hr_row = dr_row
			hr_col = dr_col
	## Place dragon first so hero cell free check is clean; then hero above.
	dragon_uid = _spawn_unit("dragon", dr_row, dr_col)
	if hr_row == dr_row and hr_col == dr_col:
		## Last resort: put hero north if dragon occupies entrance alone.
		hr_row = dr_row - 1
		hr_col = dr_col
	hero_uid = _spawn_unit("hero", hr_row, hr_col)
	## Four races at statue cells (no statue sprites left).
	for key in Data.LANDMARKS:
		var info: Dictionary = Data.LANDMARKS[key]
		var kind := str(key)
		var r: int = int(info["row"])
		var c: int = int(info["col"])
		_spawn_unit(kind, r, c)
		_spawn_origins[kind] = [Vector2i(r, c)]
	spawn_hero_cell = Vector2i(hr_row, hr_col)
	spawn_dragon_cell = Vector2i(dr_row, dr_col)
	print("DM_SPAWN units=%d hero=(%d,%d) dragon=(%d,%d)" % [
		units.size(), hr_row, hr_col, dr_row, dr_col
	])


func _spawn_unit(kind: String, row: int, col: int) -> int:
	var uid := _next_uid
	_next_uid += 1
	var spr := Sprite2D.new()
	spr.name = "Unit_%s_%d" % [kind, uid]
	var tex: Texture2D = Tex.load_texture(Cfg.sprite_for(kind))
	spr.texture = tex
	spr.centered = true
	if tex:
		var target := float(Data.CELL_SIZE) * 0.95
		spr.scale = Vector2(target / tex.get_width(), target / tex.get_height())
	spr.z_index = 10
	spr.position = Data.cell_center_px(row, col)
	units_layer.add_child(spr)
	var u := {
		"uid": uid,
		"kind": kind,
		"row": row,
		"col": col,
		"hp": Cfg.max_hp_for(kind),
		"max_hp": Cfg.max_hp_for(kind),
		"team": Cfg.team_for(kind),
		"atk_cd": 0.0,
		"move_cd": 0.0,
		"facing_dr": -1,
		"facing_dc": 0,
		"sprite": spr,
		"alive": true,
		"ai_style": _ai_style(kind),
	}
	units.append(u)
	return uid


func _ai_style(kind: String) -> String:
	match kind:
		"orc":
			return Cfg.AI_ORC
		"elf":
			return Cfg.AI_ELF
		"knight":
			return Cfg.AI_KNIGHT
		"dwarf":
			return Cfg.AI_DWARF
		"dragon":
			return Cfg.AI_DRAGON
		_:
			return ""


func _unit_index(uid: int) -> int:
	for i in units.size():
		if int(units[i]["uid"]) == uid:
			return i
	return -1


func _unit_at(row: int, col: int) -> int:
	for u in units:
		if not u["alive"]:
			continue
		if int(u["row"]) == row and int(u["col"]) == col:
			return int(u["uid"])
	return -1


## True if mover cannot enter (row,col) due to another unit.
## Exception: hero and dragon may stack on the same cell.
func _occupancy_blocks(mover_uid: int, row: int, col: int) -> bool:
	var mover := _get_unit(mover_uid)
	if mover.is_empty():
		return true
	var mk := str(mover["kind"])
	for u in units:
		if not u["alive"]:
			continue
		if int(u["uid"]) == mover_uid:
			continue
		if int(u["row"]) != row or int(u["col"]) != col:
			continue
		var ok := str(u["kind"])
		if (mk == "hero" and ok == "dragon") or (mk == "dragon" and ok == "hero"):
			continue
		return true
	return false


func _occupancy_blocks_for_kind(kind: String, row: int, col: int, ignore_uid: int = -1) -> bool:
	for u in units:
		if not u["alive"]:
			continue
		if ignore_uid >= 0 and int(u["uid"]) == ignore_uid:
			continue
		if int(u["row"]) != row or int(u["col"]) != col:
			continue
		var ok := str(u["kind"])
		if (kind == "hero" and ok == "dragon") or (kind == "dragon" and ok == "hero"):
			continue
		return true
	return false


func _get_unit(uid: int) -> Dictionary:
	var i := _unit_index(uid)
	if i < 0:
		return {}
	return units[i]


func _setup_camera() -> void:
	var h := _get_unit(hero_uid)
	if h.is_empty():
		return
	camera.position = (h["sprite"] as Sprite2D).position
	camera.zoom = Vector2(Cfg.CAMERA_ZOOM, Cfg.CAMERA_ZOOM)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.make_current()


func _setup_dpads() -> void:
	var ui: CanvasLayer = $UI
	dpad_move = _make_dpad_block(ui, "DPadMove", true)
	dpad_atk = _make_dpad_block(ui, "DPadAtk", false)
	_layout_dpads()


func _make_dpad_block(ui: CanvasLayer, name_s: String, is_move: bool) -> Control:
	## Move + attack pads: classic 3×3 DPad with ui_dpad_*.png (Jacky revert 2026-11-08).
	var root := Control.new()
	root.name = name_s
	ui.add_child(root)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.z_index = 20
	var dirs := [
		["up", -1, 0], ["down", 1, 0], ["left", 0, -1], ["right", 0, 1],
	]
	for d in dirs:
		var b := _make_pad_button(str(d[0]), int(d[1]), int(d[2]), is_move)
		root.add_child(b)
	var center := _make_center_button(is_move)
	root.add_child(center)
	return root


func _apply_dpad_textures(b: TextureButton, normal_path: String, pressed_path: String) -> void:
	var tex_n: Texture2D = Tex.load_texture(normal_path) if Tex.file_ok(normal_path) else null
	var tex_p: Texture2D = Tex.load_texture(pressed_path) if Tex.file_ok(pressed_path) else null
	if tex_n:
		b.texture_normal = tex_n
	if tex_p:
		b.texture_pressed = tex_p
		b.texture_hover = tex_p
	elif tex_n:
		b.texture_pressed = tex_n
		b.texture_hover = tex_n
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED


func _make_pad_button(dir_key: String, dr: int, dc: int, is_move: bool) -> TextureButton:
	var b := TextureButton.new()
	b.name = "Pad_%s" % dir_key
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.custom_minimum_size = Vector2(56, 56)
	var normals := {"up": DPAD_TEX_UP, "down": DPAD_TEX_DOWN, "left": DPAD_TEX_LEFT, "right": DPAD_TEX_RIGHT}
	var presseds := {"up": DPAD_TEX_UP_P, "down": DPAD_TEX_DOWN_P, "left": DPAD_TEX_LEFT_P, "right": DPAD_TEX_RIGHT_P}
	_apply_dpad_textures(b, str(normals.get(dir_key, "")), str(presseds.get(dir_key, "")))
	if is_move:
		b.button_down.connect(func() -> void: _pad_dr = dr; _pad_dc = dc)
		b.button_up.connect(func() -> void:
			if _pad_dr == dr and _pad_dc == dc:
				_pad_dr = 0
				_pad_dc = 0
		)
	else:
		b.button_down.connect(func() -> void: _atk_pad_dr = dr; _atk_pad_dc = dc; _try_hero_ranged(dr, dc))
		b.button_up.connect(func() -> void:
			if _atk_pad_dr == dr and _atk_pad_dc == dc:
				_atk_pad_dr = 0
				_atk_pad_dc = 0
		)
	return b


func _make_center_button(is_move: bool) -> TextureButton:
	var b := TextureButton.new()
	b.name = "Pad_center"
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.custom_minimum_size = Vector2(56, 56)
	_apply_dpad_textures(b, DPAD_TEX_CENTER, DPAD_TEX_CENTER_P)
	if is_move:
		## Left center unused (no Search in DM).
		pass
	else:
		b.button_down.connect(func() -> void: _atk_melee_held = true; _try_hero_melee())
		b.button_up.connect(func() -> void: _atk_melee_held = false)
	return b


func _layout_dpads() -> void:
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280, 720)
	var btn := clampf(minf(vp.x, vp.y) * 0.09, 52.0, 72.0)
	var gap := 6.0
	var block := btn * 3.0 + gap * 2.0
	_layout_one_dpad(dpad_move, true, vp, btn, gap, block)
	_layout_one_dpad(dpad_atk, false, vp, btn, gap, block)


func _layout_one_dpad(root: Control, left_side: bool, vp: Vector2, btn: float, gap: float, block: float) -> void:
	if root == null:
		return
	root.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if left_side else Control.PRESET_BOTTOM_RIGHT)
	if left_side:
		root.anchor_left = 0.0
		root.anchor_right = 0.0
		root.offset_left = 16.0
		root.offset_right = 16.0 + block
	else:
		root.anchor_left = 1.0
		root.anchor_right = 1.0
		root.offset_left = -16.0 - block
		root.offset_right = -16.0
	root.anchor_top = 1.0
	root.anchor_bottom = 1.0
	root.offset_top = -block - 16.0
	root.offset_bottom = -16.0
	root.custom_minimum_size = Vector2(block, block)
	## Place children in 3x3 grid.
	var positions := {
		"Pad_up": Vector2(btn + gap, 0),
		"Pad_left": Vector2(0, btn + gap),
		"Pad_center": Vector2(btn + gap, btn + gap),
		"Pad_right": Vector2(2.0 * (btn + gap), btn + gap),
		"Pad_down": Vector2(btn + gap, 2.0 * (btn + gap)),
	}
	for c in root.get_children():
		if c is TextureButton:
			var tb: TextureButton = c
			tb.custom_minimum_size = Vector2(btn, btn)
			tb.size = Vector2(btn, btn)
			if positions.has(tb.name):
				tb.position = positions[tb.name]


func _process(delta: float) -> void:
	_layout_dpads()
	if _match_over:
		return
	_elapsed += delta
	_move_cd = maxf(0.0, _move_cd - delta)
	## Keyboard WASD / arrows for move; Space melee; F ranged facing.
	## Screen move = DPadMove 四向鍵; attack pad unchanged.
	_poll_keyboard_move()
	if (_pad_dr != 0 or _pad_dc != 0) and _move_cd <= 0.0:
		_try_move_unit(hero_uid, _pad_dr, _pad_dc)
		_move_cd = Cfg.MOVE_INTERVAL
	if _atk_melee_held:
		_try_hero_melee()
	## Tick units.
	for i in units.size():
		var u: Dictionary = units[i]
		if not u["alive"]:
			continue
		u["atk_cd"] = maxf(0.0, float(u["atk_cd"]) - delta)
		u["move_cd"] = maxf(0.0, float(u["move_cd"]) - delta)
		units[i] = u
	_tick_ai(delta)
	_tick_respawn(delta)
	_follow_camera()
	_tick_fx(delta)
	_update_hud()
	_update_minimap()
	_check_end_conditions()


func _poll_keyboard_move() -> void:
	## Desktop WASD/arrows; touch pad button_up clears. Do not clear here (would fight touch).
	var dr := 0
	var dc := 0
	if Input.is_action_pressed("move_forward"):
		dr -= 1
	if Input.is_action_pressed("move_back"):
		dr += 1
	if Input.is_action_pressed("move_left"):
		dc -= 1
	if Input.is_action_pressed("move_right"):
		dc += 1
	if dr != 0 or dc != 0:
		_pad_dr = dr
		_pad_dc = dc
	elif not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		## Clear keyboard-only hold when no keys; leave touch-held pad alone if mouse still down.
		## If neither key nor mouse: still leave pad — button_up is authoritative for touch.
		var any_key := (
			Input.is_action_pressed("move_forward")
			or Input.is_action_pressed("move_back")
			or Input.is_action_pressed("move_left")
			or Input.is_action_pressed("move_right")
		)
		if not any_key and _pad_from_keyboard:
			_pad_dr = 0
			_pad_dc = 0
			_pad_from_keyboard = false
	if dr != 0 or dc != 0:
		_pad_from_keyboard = true
	if Input.is_key_pressed(KEY_SPACE):
		_try_hero_melee()
	if Input.is_key_pressed(KEY_F):
		var h := _get_unit(hero_uid)
		if not h.is_empty():
			_try_hero_ranged(int(h["facing_dr"]), int(h["facing_dc"]))


func _follow_camera() -> void:
	var h := _get_unit(hero_uid)
	if h.is_empty() or not h["alive"]:
		var d := _get_unit(dragon_uid)
		if not d.is_empty() and d["alive"]:
			camera.position = (d["sprite"] as Sprite2D).position
		return
	camera.position = (h["sprite"] as Sprite2D).position


func _try_move_unit(uid: int, dr: int, dc: int) -> bool:
	if dr == 0 and dc == 0:
		return false
	var i := _unit_index(uid)
	if i < 0:
		return false
	var u: Dictionary = units[i]
	if not u["alive"]:
		return false
	var nr: int = int(u["row"]) + dr
	var nc: int = int(u["col"]) + dc
	if not can_walk_dm(nr, nc, str(u["kind"])):
		return false
	## hero↔dragon may share a cell; everyone else still blocks.
	if _occupancy_blocks(uid, nr, nc):
		return false
	u["row"] = nr
	u["col"] = nc
	u["facing_dr"] = dr
	u["facing_dc"] = dc
	(u["sprite"] as Sprite2D).position = Data.cell_center_px(nr, nc)
	units[i] = u
	## Hero entering castle → win.
	if str(u["kind"]) == "hero" and Data.is_fortress_cell(nr, nc):
		_end_match("You Win", "castle")
	return true


func _try_hero_melee() -> void:
	var h := _get_unit(hero_uid)
	if h.is_empty() or not h["alive"]:
		return
	if float(h["atk_cd"]) > 0.0:
		return
	_do_melee(hero_uid)


func _try_hero_ranged(dr: int, dc: int) -> void:
	var h := _get_unit(hero_uid)
	if h.is_empty() or not h["alive"]:
		return
	if float(h["atk_cd"]) > 0.0:
		return
	if dr == 0 and dc == 0:
		dr = int(h["facing_dr"])
		dc = int(h["facing_dc"])
	if dr == 0 and dc == 0:
		dr = -1
	_do_ranged(hero_uid, dr, dc)


func _set_atk_cd(uid: int) -> void:
	var i := _unit_index(uid)
	if i < 0:
		return
	var u: Dictionary = units[i]
	u["atk_cd"] = Cfg.ATTACK_CD
	units[i] = u


func _do_melee(attacker_uid: int) -> void:
	var a := _get_unit(attacker_uid)
	if a.is_empty() or not a["alive"]:
		return
	_set_atk_cd(attacker_uid)
	var ar: int = int(a["row"])
	var ac: int = int(a["col"])
	var kind := str(a["kind"])
	## Four neighbors all hit (friendly fire allowed, except dragon never hits hero — filtered in _apply_damage).
	for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		var nr: int = ar + int(d.x)
		var nc: int = ac + int(d.y)
		var uid := _unit_at(nr, nc)
		var face := _fx_dir_name(int(d.x), int(d.y))
		if uid >= 0:
			## Hit: FX on target's attack-source side; dir = arrival side (from left → left).
			var from_dr: int = ar - nr
			var from_dc: int = ac - nc
			var dir_name := _fx_dir_name(from_dr, from_dc)
			var side := _fx_side_offset_px(from_dr, from_dc)
			_spawn_atk_fx(kind, "melee", dir_name, nr, nc, side, "hit")
			_apply_damage(attacker_uid, uid, Cfg.ATK_DAMAGE)
		elif not Data.in_bounds(nr, nc) or not _is_path_or_special(nr, nc):
			## Wall / OOB miss: FX on cell beside wall (attacker + half step toward wall); dir = attack facing.
			var toward := Vector2(float(d.y), float(d.x)) * float(Data.CELL_SIZE) * 0.45
			_spawn_atk_fx(kind, "melee", face, ar, ac, toward, "wall")
		else:
			## Empty swing: show slash on the neighbor cell (facing dir) so whoosh is visible.
			_spawn_atk_fx(kind, "melee", face, nr, nc, Vector2.ZERO, "swing")
	print("DM_ATK_MELEE from=%s" % kind)


func _do_ranged(attacker_uid: int, dr: int, dc: int) -> void:
	var a := _get_unit(attacker_uid)
	if a.is_empty() or not a["alive"]:
		return
	_set_atk_cd(attacker_uid)
	## Normalize to axis unit step.
	if absi(dr) > absi(dc):
		dc = 0
		dr = 1 if dr > 0 else -1
	elif absi(dc) > 0:
		dr = 0
		dc = 1 if dc > 0 else -1
	else:
		return
	var kind := str(a["kind"])
	var face := _fx_dir_name(dr, dc)
	var ar: int = int(a["row"])
	var ac: int = int(a["col"])
	var r: int = ar
	var c: int = ac
	var last_walk := Vector2i(ar, ac)
	var hit_uid := -1
	var hit_cell := Vector2i(ar, ac)
	var stopped_wall := false
	while true:
		r += dr
		c += dc
		if not Data.in_bounds(r, c):
			stopped_wall = true
			break
		## Wall (non-walkable): stop before entering wall cell.
		if not _is_path_or_special(r, c) and not Data.is_fortress_cell(r, c):
			stopped_wall = true
			break
		last_walk = Vector2i(r, c)
		if Data.is_fortress_cell(r, c) and kind != "hero":
			var uid_f := _unit_at(r, c)
			if uid_f >= 0:
				hit_uid = uid_f
				hit_cell = Vector2i(r, c)
			else:
				stopped_wall = true
			break
		var uid := _unit_at(r, c)
		if uid >= 0:
			hit_uid = uid
			hit_cell = Vector2i(r, c)
			break
	if hit_uid >= 0:
		## Hit: FX on target's attack-source side; dir = arrival (from left → left).
		var dir_name := _fx_dir_name(-dr, -dc)
		var side := _fx_side_offset_px(-dr, -dc)
		_spawn_atk_fx(kind, "ranged", dir_name, hit_cell.x, hit_cell.y, side, "hit")
		_apply_damage(attacker_uid, hit_uid, Cfg.ATK_DAMAGE)
	else:
		## Wall / OOB miss: FX on last walkable cell beside wall; dir = attack facing.
		var toward := Vector2(float(dc), float(dr)) * float(Data.CELL_SIZE) * 0.35
		_spawn_atk_fx(kind, "ranged", face, last_walk.x, last_walk.y, toward, "wall")
	print("DM_ATK_RANGED from=%s dir=(%d,%d)" % [kind, dr, dc])


func _apply_damage(attacker_uid: int, target_uid: int, dmg: int) -> void:
	var a := _get_unit(attacker_uid)
	var t := _get_unit(target_uid)
	if a.is_empty() or t.is_empty():
		return
	if not a["alive"] or not t["alive"]:
		return
	## Dragon never damages hero.
	if str(a["kind"]) == "dragon" and str(t["kind"]) == "hero":
		return
	## Knight ally: does not attack player/dragon.
	if str(a["kind"]) == "knight" and str(t["kind"]) in ["hero", "dragon"]:
		return
	var ti := _unit_index(target_uid)
	var u: Dictionary = units[ti]
	u["hp"] = int(u["hp"]) - dmg
	print("DM_HIT %s -> %s hp=%d" % [str(a["kind"]), str(u["kind"]), int(u["hp"])])
	if int(u["hp"]) <= 0:
		u["alive"] = false
		u["hp"] = 0
		var spr: Sprite2D = u["sprite"]
		if spr:
			spr.visible = false
		print("DM_DEAD %s uid=%d" % [str(u["kind"]), target_uid])
	units[ti] = u


func _chebyshev(r0: int, c0: int, r1: int, c1: int) -> int:
	return maxi(absi(r0 - r1), absi(c0 - c1))


func _tick_ai(_delta: float) -> void:
	for i in units.size():
		var u: Dictionary = units[i]
		if not u["alive"]:
			continue
		var kind := str(u["kind"])
		if kind == "hero":
			continue
		if float(u["move_cd"]) > 0.0:
			continue
		## String compare (avoid match+Cfg const miss).
		var style := str(u["ai_style"])
		if style == "follow_hero":
			_ai_dragon(i)
		elif style == "rush_melee":
			_ai_orc(i)
		elif style == "kite_ranged":
			_ai_elf(i)
		elif style == "ally_fight":
			_ai_knight(i)
		elif style == "guard":
			_ai_dwarf(i)
		else:
			_ai_set_move_cd(i)


func _ai_set_move_cd(i: int, cd: float = -1.0) -> void:
	var u: Dictionary = units[i]
	if cd < 0.0:
		cd = Cfg.AI_MOVE_INTERVAL_DRAGON if str(u["kind"]) == "dragon" else Cfg.AI_MOVE_INTERVAL
	u["move_cd"] = cd
	units[i] = u


## BFS next step toward (tr,tc); ignores other units as soft blockers on path except destination.
func _bfs_next_step(kind: String, sr: int, sc: int, tr: int, tc: int) -> Vector2i:
	if sr == tr and sc == tc:
		return Vector2i.ZERO
	var q: Array = []
	var came: Dictionary = {}
	var key0 := sr * 1000 + sc
	q.append(Vector2i(sr, sc))
	came[key0] = Vector2i(sr, sc)
	var head := 0
	var found := false
	var fr := sr
	var fc := sc
	while head < q.size() and head < 900:
		var cur: Vector2i = q[head]
		head += 1
		if cur.x == tr and cur.y == tc:
			found = true
			fr = cur.x
			fc = cur.y
			break
		for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			var nr: int = int(cur.x) + int(d.x)
			var nc: int = int(cur.y) + int(d.y)
			var k2 := nr * 1000 + nc
			if came.has(k2):
				continue
			if not can_walk_dm(nr, nc, kind):
				continue
			## Allow stepping onto target cell; hero↔dragon soft-stack; else block occupied.
			if not (nr == tr and nc == tc):
				if _occupancy_blocks_for_kind(kind, nr, nc):
					continue
			came[k2] = cur
			q.append(Vector2i(nr, nc))
	if not found:
		## Greedy fallback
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
		if dr != 0 and can_walk_dm(sr + dr, sc, kind) and not _occupancy_blocks_for_kind(kind, sr + dr, sc):
			return Vector2i(dr, 0)
		if dc != 0 and can_walk_dm(sr, sc + dc, kind) and not _occupancy_blocks_for_kind(kind, sr, sc + dc):
			return Vector2i(0, dc)
		return Vector2i.ZERO
	## Walk back to first step from start.
	var cr := fr
	var cc := fc
	while true:
		var ck := cr * 1000 + cc
		var prev: Vector2i = came[ck]
		if prev.x == sr and prev.y == sc:
			return Vector2i(cr - sr, cc - sc)
		if prev.x == cr and prev.y == cc:
			break
		cr = prev.x
		cc = prev.y
	return Vector2i.ZERO


func _step_toward(i: int, tr: int, tc: int) -> bool:
	var u: Dictionary = units[i]
	var r: int = int(u["row"])
	var c: int = int(u["col"])
	var step: Vector2i = _bfs_next_step(str(u["kind"]), r, c, tr, tc)
	if step != Vector2i.ZERO and _try_move_unit(int(u["uid"]), int(step.x), int(step.y)):
		_ai_set_move_cd(i)
		return true
	## Sideways scramble if BFS blocked by units.
	for t2 in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		if _try_move_unit(int(u["uid"]), t2.x, t2.y):
			_ai_set_move_cd(i)
			return true
	_ai_set_move_cd(i)
	return false


func _ai_dragon(i: int) -> void:
	var u: Dictionary = units[i]
	var h := _get_unit(hero_uid)
	if h.is_empty() or not h["alive"]:
		## Idle near last hero pos — still can attack enemies in range.
		_dragon_try_attack(i)
		_ai_set_move_cd(i)
		return
	var dist := _chebyshev(int(u["row"]), int(u["col"]), int(h["row"]), int(h["col"]))
	## May share hero cell; still step toward when apart.
	if dist > 0:
		_step_toward(i, int(h["row"]), int(h["col"]))
	else:
		_ai_set_move_cd(i)
	_dragon_try_attack(i)


func _hostile_teams_for_kind(kind: String) -> Array:
	match kind:
		"orc", "elf", "dwarf":
			return [Cfg.TEAM_PLAYER, Cfg.TEAM_ALLY]
		"dragon", "knight":
			return [Cfg.TEAM_ENEMY]
		_:
			return [Cfg.TEAM_ENEMY]


func _is_valid_attack_target(attacker_uid: int, target_uid: int) -> bool:
	if attacker_uid < 0 or target_uid < 0 or attacker_uid == target_uid:
		return false
	var a := _get_unit(attacker_uid)
	var t := _get_unit(target_uid)
	if a.is_empty() or t.is_empty():
		return false
	if not a["alive"] or not t["alive"]:
		return false
	var ak := str(a["kind"])
	var tk := str(t["kind"])
	## Mirror _apply_damage exemptions so AI never "fires" at immune allies.
	if ak == "dragon" and tk == "hero":
		return false
	if ak == "knight" and tk in ["hero", "dragon"]:
		return false
	var teams: Array = _hostile_teams_for_kind(ak)
	return int(t["team"]) in teams


func _fortress_center() -> Vector2i:
	return Vector2i(
		(Data.FORTRESS_ROW0 + Data.FORTRESS_ROW1) / 2,
		(Data.FORTRESS_COL0 + Data.FORTRESS_COL1) / 2
	)


func _dist_to_fortress(r: int, c: int) -> int:
	## Chebyshev distance to nearest fortress cell.
	var r_clamped: int = clampi(r, Data.FORTRESS_ROW0, Data.FORTRESS_ROW1)
	var c_clamped: int = clampi(c, Data.FORTRESS_COL0, Data.FORTRESS_COL1)
	return _chebyshev(r, c, r_clamped, c_clamped)


func _has_clear_los_axis(r0: int, c0: int, r1: int, c1: int) -> bool:
	## True iff same row or col AND every exclusive middle cell is walkable path/special.
	## Endpoints need not be checked (units stand there). Wall between → false.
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
		if not Data.in_bounds(r, c):
			return false
		## Middle must be road (path/statue/fortress tile) — wall blocks.
		if not _is_path_or_special(r, c) and not Data.is_fortress_cell(r, c):
			return false
		r += dr
		c += dc
	return true


func _cardinal_adjacent_hostiles(attacker_uid: int) -> Array:
	## List of {uid, dr, dc} for cardinal neighbors that are valid attack targets.
	var out: Array = []
	var a := _get_unit(attacker_uid)
	if a.is_empty() or not a["alive"]:
		return out
	var ar: int = int(a["row"])
	var ac: int = int(a["col"])
	for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		var nr: int = ar + int(d.x)
		var nc: int = ac + int(d.y)
		var uid := _unit_at(nr, nc)
		if uid >= 0 and _is_valid_attack_target(attacker_uid, uid):
			out.append({"uid": uid, "dr": int(d.x), "dc": int(d.y)})
	return out


func _normalize_axis(dr: int, dc: int) -> Vector2i:
	if absi(dr) > absi(dc):
		return Vector2i(1 if dr > 0 else -1, 0)
	if absi(dc) > 0:
		return Vector2i(0, 1 if dc > 0 else -1)
	return Vector2i.ZERO


func _ranged_first_hit_uid(attacker_uid: int, dr: int, dc: int) -> int:
	## Trace axis ray; return first unit uid or -1 if wall/OOB/empty path end.
	var a := _get_unit(attacker_uid)
	if a.is_empty() or not a["alive"]:
		return -1
	var step := _normalize_axis(dr, dc)
	if step == Vector2i.ZERO:
		return -1
	dr = int(step.x)
	dc = int(step.y)
	var kind := str(a["kind"])
	var r: int = int(a["row"])
	var c: int = int(a["col"])
	while true:
		r += dr
		c += dc
		if not Data.in_bounds(r, c):
			return -1
		if not _is_path_or_special(r, c) and not Data.is_fortress_cell(r, c):
			return -1
		if Data.is_fortress_cell(r, c) and kind != "hero":
			var uid_f := _unit_at(r, c)
			return uid_f if uid_f >= 0 else -1
		var uid := _unit_at(r, c)
		if uid >= 0:
			return uid
	return -1


func _ai_can_melee(attacker_uid: int) -> bool:
	return not _cardinal_adjacent_hostiles(attacker_uid).is_empty()


func _ai_can_ranged(attacker_uid: int, dr: int, dc: int) -> bool:
	## Gate: first ray cell must be a valid hostile (wall / empty / ally → no).
	var hit := _ranged_first_hit_uid(attacker_uid, dr, dc)
	return hit >= 0 and _is_valid_attack_target(attacker_uid, hit)


func _ai_can_ranged_at(attacker_uid: int, target_uid: int) -> bool:
	## True if target is on clear cardinal LOS and first ray hit is that target.
	if not _is_valid_attack_target(attacker_uid, target_uid):
		return false
	var a := _get_unit(attacker_uid)
	var t := _get_unit(target_uid)
	if a.is_empty() or t.is_empty():
		return false
	var ar: int = int(a["row"])
	var ac: int = int(a["col"])
	var tr: int = int(t["row"])
	var tc: int = int(t["col"])
	if ar != tr and ac != tc:
		return false
	var d := _chebyshev(ar, ac, tr, tc)
	if d < 2 or d > AI_RANGED_MAX:
		return false
	if not _has_clear_los_axis(ar, ac, tr, tc):
		return false
	var hit := _ranged_first_hit_uid(attacker_uid, tr - ar, tc - ac)
	return hit == target_uid


func _ai_predict_ranged_shot(attacker_uid: int) -> Dictionary:
	## Returns {} or {dr,dc,mode,pred_r,pred_c,target_uid}.
	## mode=hit: clear LOS to hostile now; mode=prefire: enemy about to step onto our clear axis.
	var a := _get_unit(attacker_uid)
	if a.is_empty() or not a["alive"]:
		return {}
	var ar: int = int(a["row"])
	var ac: int = int(a["col"])
	var best_d := 999
	var best: Dictionary = {}
	for o in units:
		if not o["alive"]:
			continue
		var tid: int = int(o["uid"])
		if not _is_valid_attack_target(attacker_uid, tid):
			continue
		var tr: int = int(o["row"])
		var tc: int = int(o["col"])
		if _ai_can_ranged_at(attacker_uid, tid):
			var d := _chebyshev(ar, ac, tr, tc)
			if d < best_d:
				best_d = d
				var step := _normalize_axis(tr - ar, tc - ac)
				best = {"dr": int(step.x), "dc": int(step.y), "mode": "hit", "pred_r": tr, "pred_c": tc, "target_uid": tid}
	if not best.is_empty():
		return best
	## Predictive: enemy one cardinal step from entering our axis; road to landing clear & empty.
	for o in units:
		if not o["alive"]:
			continue
		var tid2: int = int(o["uid"])
		if not _is_valid_attack_target(attacker_uid, tid2):
			continue
		var tr2: int = int(o["row"])
		var tc2: int = int(o["col"])
		if tr2 == ar or tc2 == ac:
			continue
		var cand: Array = []
		if absi(tr2 - ar) == 1:
			cand.append(Vector2i(ar, tc2))
		if absi(tc2 - ac) == 1:
			cand.append(Vector2i(tr2, ac))
		for cell in cand:
			var lr: int = int(cell.x)
			var lc: int = int(cell.y)
			if lr == ar and lc == ac:
				continue
			var dd := _chebyshev(ar, ac, lr, lc)
			if dd < 1 or dd > AI_RANGED_MAX:
				continue
			if not _has_clear_los_axis(ar, ac, lr, lc):
				continue
			var step2 := _normalize_axis(lr - ar, lc - ac)
			if step2 == Vector2i.ZERO:
				continue
			var hit := _ranged_first_hit_uid(attacker_uid, int(step2.x), int(step2.y))
			## Prefire only along empty clear road (no wall between; nobody currently on ray).
			if hit < 0:
				return {"dr": int(step2.x), "dc": int(step2.y), "mode": "prefire", "pred_r": lr, "pred_c": lc, "target_uid": tid2}
	return {}


func _ai_predict_ranged_dir(attacker_uid: int) -> Vector2i:
	var shot := _ai_predict_ranged_shot(attacker_uid)
	if shot.is_empty():
		return Vector2i.ZERO
	return Vector2i(int(shot["dr"]), int(shot["dc"]))


func _ai_do_melee(attacker_uid: int) -> bool:
	## Melee only against cardinal-adjacent hostiles — never wall/empty swings.
	var hits: Array = _cardinal_adjacent_hostiles(attacker_uid)
	if hits.is_empty():
		return false
	var a := _get_unit(attacker_uid)
	if a.is_empty() or not a["alive"]:
		return false
	if float(a["atk_cd"]) > 0.0:
		return false
	_set_atk_cd(attacker_uid)
	var kind := str(a["kind"])
	var ar: int = int(a["row"])
	var ac: int = int(a["col"])
	for h in hits:
		var uid: int = int(h["uid"])
		var t := _get_unit(uid)
		if t.is_empty() or not t["alive"]:
			continue
		var nr: int = int(t["row"])
		var nc: int = int(t["col"])
		var from_dr: int = ar - nr
		var from_dc: int = ac - nc
		var dir_name := _fx_dir_name(from_dr, from_dc)
		var side := _fx_side_offset_px(from_dr, from_dc)
		_spawn_atk_fx(kind, "melee", dir_name, nr, nc, side, "hit")
		_apply_damage(attacker_uid, uid, Cfg.ATK_DAMAGE)
	print("DM_ATK_MELEE_AI from=%s hits=%d" % [kind, hits.size()])
	return true


func _ai_do_ranged(attacker_uid: int, dr: int, dc: int) -> bool:
	## Ranged only when first cell on ray is a valid hostile — no wall/empty shots.
	if not _ai_can_ranged(attacker_uid, dr, dc):
		return false
	var a := _get_unit(attacker_uid)
	if a.is_empty() or not a["alive"]:
		return false
	if float(a["atk_cd"]) > 0.0:
		return false
	_do_ranged(attacker_uid, dr, dc)
	return true


func _ai_should_flee(u: Dictionary) -> bool:
	## Energy不足／打不過就逃：HP<=1, or HP low and nearby hostiles outnumber allies.
	if not u["alive"]:
		return false
	var hp: int = int(u["hp"])
	if hp <= AI_FLEE_HP:
		return true
	var max_hp: int = int(u["max_hp"])
	if hp > maxi(1, max_hp / 2):
		return false
	var r: int = int(u["row"])
	var c: int = int(u["col"])
	var my_team: int = int(u["team"])
	var foes := 0
	var friends := 0
	for o in units:
		if not o["alive"]:
			continue
		if int(o["uid"]) == int(u["uid"]):
			continue
		if _chebyshev(r, c, int(o["row"]), int(o["col"])) > 4:
			continue
		if int(o["team"]) == my_team:
			friends += 1
		elif _is_valid_attack_target(int(u["uid"]), int(o["uid"])):
			foes += 1
	return foes > friends + 1


func _ai_flee_from(i: int, tr: int, tc: int) -> bool:
	var u: Dictionary = units[i]
	var er: int = int(u["row"])
	var ec: int = int(u["col"])
	var away_r: int = clampi(er + (er - tr) * 3, 0, Data.SIZE - 1)
	var away_c: int = clampi(ec + (ec - tc) * 3, 0, Data.SIZE - 1)
	if _step_toward(i, away_r, away_c):
		return true
	var uid: int = int(u["uid"])
	for t2 in [Vector2i(-(1 if tr >= er else -1), 0), Vector2i(0, -(1 if tc >= ec else -1)), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if _try_move_unit(uid, t2.x, t2.y):
			_ai_set_move_cd(i)
			return true
	_ai_set_move_cd(i)
	return false


func _ai_do_ranged_prefire(attacker_uid: int, dr: int, dc: int, pred_r: int, pred_c: int) -> bool:
	## Jacky: 可预判提前攻击 — shoot toward predicted cell on clear empty road (not wall-spam).
	var a := _get_unit(attacker_uid)
	if a.is_empty() or not a["alive"]:
		return false
	if float(a["atk_cd"]) > 0.0:
		return false
	var step := _normalize_axis(dr, dc)
	if step == Vector2i.ZERO:
		return false
	var ar: int = int(a["row"])
	var ac: int = int(a["col"])
	if not _has_clear_los_axis(ar, ac, pred_r, pred_c):
		return false
	if _ranged_first_hit_uid(attacker_uid, int(step.x), int(step.y)) >= 0:
		return false
	_set_atk_cd(attacker_uid)
	var kind := str(a["kind"])
	var face := _fx_dir_name(int(step.x), int(step.y))
	## FX lands on predicted cell (where enemy is about to step).
	_spawn_atk_fx(kind, "ranged", face, pred_r, pred_c, Vector2.ZERO, "prefire")
	a = _get_unit(attacker_uid)
	if not a.is_empty():
		a["facing_dr"] = int(step.x)
		a["facing_dc"] = int(step.y)
		units[_unit_index(attacker_uid)] = a
	print("DM_ATK_RANGED_PREFIRE from=%s to=(%d,%d)" % [kind, pred_r, pred_c])
	return true


func _ai_try_attack_any(i: int, prefer_ranged: bool) -> bool:
	## Attack cycle: melee if adjacent; else clear-LOS / predictive ranged. Never wall spam.
	var u: Dictionary = units[i]
	var uid: int = int(u["uid"])
	if float(u["atk_cd"]) > 0.0:
		return false
	if prefer_ranged:
		var shot := _ai_predict_ranged_shot(uid)
		if not shot.is_empty():
			if str(shot.get("mode", "")) == "hit":
				if _ai_do_ranged(uid, int(shot["dr"]), int(shot["dc"])):
					return true
			elif str(shot.get("mode", "")) == "prefire":
				if _ai_do_ranged_prefire(uid, int(shot["dr"]), int(shot["dc"]), int(shot["pred_r"]), int(shot["pred_c"])):
					return true
		if _ai_can_melee(uid) and _ai_do_melee(uid):
			return true
		return false
	## Melee-first (orc/knight/dwarf/dragon).
	if _ai_can_melee(uid) and _ai_do_melee(uid):
		return true
	var shot2 := _ai_predict_ranged_shot(uid)
	if not shot2.is_empty():
		if str(shot2.get("mode", "")) == "hit":
			if _ai_do_ranged(uid, int(shot2["dr"]), int(shot2["dc"])):
				return true
		elif str(shot2.get("mode", "")) == "prefire":
			if _ai_do_ranged_prefire(uid, int(shot2["dr"]), int(shot2["dc"]), int(shot2["pred_r"]), int(shot2["pred_c"])):
				return true
	return false


func _ally_focus_cell(my_team: int, exclude_uid: int) -> Vector2i:
	## Soft coordinate: if an ally is already near a hostile, bias toward that fight.
	var best := Vector2i(-1, -1)
	var best_d := 999
	for o in units:
		if not o["alive"] or int(o["uid"]) == exclude_uid:
			continue
		if int(o["team"]) != my_team:
			continue
		## Find nearest hostile to this ally.
		for e in units:
			if not e["alive"]:
				continue
			if not _is_valid_attack_target(int(o["uid"]), int(e["uid"])):
				continue
			var d := _chebyshev(int(o["row"]), int(o["col"]), int(e["row"]), int(e["col"]))
			if d <= 3 and d < best_d:
				best_d = d
				best = Vector2i(int(e["row"]), int(e["col"]))
	return best


func _dragon_try_attack(i: int) -> void:
	var u: Dictionary = units[i]
	if float(u["atk_cd"]) > 0.0:
		return
	var best_uid := -1
	var best_d := 999
	for o in units:
		if not o["alive"]:
			continue
		if not _is_valid_attack_target(int(u["uid"]), int(o["uid"])):
			continue
		var d := _chebyshev(int(u["row"]), int(u["col"]), int(o["row"]), int(o["col"]))
		if d <= Cfg.DRAGON_ATTACK_RANGE and d < best_d:
			best_d = d
			best_uid = int(o["uid"])
	if best_uid < 0:
		return
	## Attack only with clear LOS / adjacency — never wall spam.
	_ai_try_attack_any(i, false)


func _nearest_enemy_for(i: int, enemy_teams: Array) -> int:
	var u: Dictionary = units[i]
	var best := -1
	var best_d := 999
	for o in units:
		if not o["alive"]:
			continue
		if int(o["uid"]) == int(u["uid"]):
			continue
		if not (int(o["team"]) in enemy_teams):
			continue
		if not _is_valid_attack_target(int(u["uid"]), int(o["uid"])):
			continue
		var d := _chebyshev(int(u["row"]), int(u["col"]), int(o["row"]), int(o["col"]))
		if d < best_d:
			best_d = d
			best = int(o["uid"])
	return best


func _pick_orc_target(i: int) -> int:
	## Orc: 主动攻击玩家 — strongly prefer hero, then dragon, then ally knight.
	var u: Dictionary = units[i]
	var best := -1
	var best_score := 99999
	for o in units:
		if not o["alive"]:
			continue
		if not _is_valid_attack_target(int(u["uid"]), int(o["uid"])):
			continue
		var d := _chebyshev(int(u["row"]), int(u["col"]), int(o["row"]), int(o["col"]))
		var score := d
		var k := str(o["kind"])
		if k == "hero":
			score = d - AI_ORC_PLAYER_BIAS * 4
		elif k == "dragon":
			score = d - AI_ORC_PLAYER_BIAS
		elif k == "knight":
			score = d
		else:
			continue
		if score < best_score:
			best_score = score
			best = int(o["uid"])
	return best


func _pick_knight_target(i: int) -> int:
	## Knight: 消灭城堡附近敌人 — prefer hostiles near fortress; never hero/dragon.
	var u: Dictionary = units[i]
	var best := -1
	var best_score := 99999
	for o in units:
		if not o["alive"]:
			continue
		if not _is_valid_attack_target(int(u["uid"]), int(o["uid"])):
			continue
		var er: int = int(o["row"])
		var ec: int = int(o["col"])
		var fd := _dist_to_fortress(er, ec)
		var d := _chebyshev(int(u["row"]), int(u["col"]), er, ec)
		## Weight fortress proximity heavily within focus radius.
		var score := d + fd * 2
		if fd <= AI_KNIGHT_CASTLE_FOCUS:
			score = d + fd  ## closer to castle wins
		else:
			score = d + fd + 20
		if score < best_score:
			best_score = score
			best = int(o["uid"])
	return best


func _pick_dwarf_target(i: int) -> int:
	## Dwarf: only engage threats near 地堡 (fortress); ignore far skirmishes.
	var u: Dictionary = units[i]
	var best := -1
	var best_score := 99999
	for o in units:
		if not o["alive"]:
			continue
		if not _is_valid_attack_target(int(u["uid"]), int(o["uid"])):
			continue
		var er: int = int(o["row"])
		var ec: int = int(o["col"])
		var fd := _dist_to_fortress(er, ec)
		if fd > AI_DWARF_FORTRESS_LEASH + 2:
			continue
		var d := _chebyshev(int(u["row"]), int(u["col"]), er, ec)
		var score := d + fd
		if score < best_score:
			best_score = score
			best = int(o["uid"])
	return best


func _ai_orc(i: int) -> void:
	## Rush player (hero bias). Cycle: find → attack (LOS only) → flee if low → ally focus.
	var u: Dictionary = units[i]
	var target := _pick_orc_target(i)
	if target < 0:
		target = _nearest_enemy_for(i, [Cfg.TEAM_PLAYER, Cfg.TEAM_ALLY])
	if target < 0:
		## Join ally fight if any.
		var focus := _ally_focus_cell(int(u["team"]), int(u["uid"]))
		if focus.x >= 0:
			_step_toward(i, focus.x, focus.y)
		else:
			_ai_set_move_cd(i)
		return
	var t := _get_unit(target)
	if _ai_should_flee(u):
		_ai_flee_from(i, int(t["row"]), int(t["col"]))
		return
	## Continuous attack when in range with clear LOS; else close in.
	if _ai_try_attack_any(i, false):
		_ai_set_move_cd(i)
		return
	## Soft ally coordinate: if ally already on hero, keep pressure there.
	var focus2 := _ally_focus_cell(int(u["team"]), int(u["uid"]))
	if focus2.x >= 0 and str(t["kind"]) != "hero":
		var hd := _get_unit(hero_uid)
		if not hd.is_empty() and hd["alive"]:
			_step_toward(i, int(hd["row"]), int(hd["col"]))
			return
	_step_toward(i, int(t["row"]), int(t["col"]))


func _ai_elf(i: int) -> void:
	## 倾向远程: kite + clear-LOS / predictive ranged; never wall spam; flee when close/low.
	var target := _nearest_enemy_for(i, [Cfg.TEAM_PLAYER, Cfg.TEAM_ALLY])
	var u: Dictionary = units[i]
	var uid: int = int(u["uid"])
	if target < 0:
		_step_toward(i, Data.SPAWN_ROW - 8, Data.SPAWN_COL)
		return
	var tg := _get_unit(target)
	var er: int = int(u["row"])
	var ec: int = int(u["col"])
	var tr: int = int(tg["row"])
	var tc: int = int(tg["col"])
	var d := _chebyshev(er, ec, tr, tc)
	if _ai_should_flee(u) or d <= 1:
		_ai_flee_from(i, tr, tc)
		## Still try a parting shot if LOS clear after flee attempt.
		_ai_try_attack_any(i, true)
		return
	## Prefer ranged when clear LOS / predictive — no empty/wall shots.
	_ai_try_attack_any(i, true)
	if d <= 5:
		if _elf_strafe(i, tr, tc):
			return
		if d < 3:
			var ar2: int = clampi(er + (1 if er >= tr else -1), 0, Data.SIZE - 1)
			var ac2: int = clampi(ec + (1 if ec >= tc else -1), 0, Data.SIZE - 1)
			_step_toward(i, ar2, ac2)
		else:
			## Seek axis alignment for ranged.
			if absi(er - tr) < absi(ec - tc):
				_step_toward(i, tr, ec)
			else:
				_step_toward(i, er, tc)
		return
	_step_toward(i, tr, tc)


func _elf_strafe(i: int, tr: int, tc: int) -> bool:
	var u: Dictionary = units[i]
	var uid: int = int(u["uid"])
	var er: int = int(u["row"])
	var ec: int = int(u["col"])
	var vr: int = tr - er
	var vc: int = tc - ec
	var tries: Array = []
	if absi(vr) >= absi(vc):
		tries = [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]
	else:
		tries = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for t2 in tries:
		var nr: int = er + t2.x
		var nc: int = ec + t2.y
		if _chebyshev(nr, nc, tr, tc) < 1:
			continue
		if _try_move_unit(uid, t2.x, t2.y):
			_ai_set_move_cd(i)
			return true
	return false


func _ai_knight(i: int) -> void:
	## Ally: clear enemies near castle. Still never hit player/dragon. LOS-gated attacks.
	var u: Dictionary = units[i]
	var target := _pick_knight_target(i)
	if target < 0:
		## Idle/patrol toward fortress perimeter.
		var fc := _fortress_center()
		var fd := _dist_to_fortress(int(u["row"]), int(u["col"]))
		if fd > 3:
			_step_toward(i, fc.x, fc.y)
		else:
			_ai_set_move_cd(i)
		return
	var t := _get_unit(target)
	if _ai_should_flee(u):
		## Ally rarely flees far — fall back toward castle then re-engage.
		var fc2 := _fortress_center()
		_step_toward(i, fc2.x, fc2.y)
		return
	if _ai_try_attack_any(i, false):
		_ai_set_move_cd(i)
		return
	## Prefer intercept near castle: if target far from castle, walk castle-side approach.
	var tfd := _dist_to_fortress(int(t["row"]), int(t["col"]))
	if tfd > AI_KNIGHT_CASTLE_FOCUS:
		var fc3 := _fortress_center()
		_step_toward(i, fc3.x, fc3.y)
	else:
		_step_toward(i, int(t["row"]), int(t["col"]))


func _ai_dwarf(i: int) -> void:
	## 地堡附近防守: leash to fortress; engage only nearby threats; return home otherwise.
	var u: Dictionary = units[i]
	var fc := _fortress_center()
	var my_fd := _dist_to_fortress(int(u["row"]), int(u["col"]))
	var target := _pick_dwarf_target(i)
	if target >= 0:
		var tg := _get_unit(target)
		if _ai_should_flee(u):
			## Retreat toward fortress, not spawn.
			_step_toward(i, fc.x, fc.y)
			return
		if _ai_try_attack_any(i, false):
			_ai_set_move_cd(i)
			return
		## Chase only while target still near fortress and we are not past leash.
		var tfd := _dist_to_fortress(int(tg["row"]), int(tg["col"]))
		if tfd <= AI_DWARF_FORTRESS_LEASH + 2 and my_fd <= AI_DWARF_FORTRESS_LEASH + 4:
			_step_toward(i, int(tg["row"]), int(tg["col"]))
			return
	## Hold / return to fortress perimeter (地堡附近).
	if my_fd > 3:
		_step_toward(i, fc.x, fc.y)
	else:
		## Tiny shuffle so not frozen statue.
		for t2 in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var nr: int = int(u["row"]) + t2.x
			var nc: int = int(u["col"]) + t2.y
			if _dist_to_fortress(nr, nc) <= 4 and _try_move_unit(int(u["uid"]), t2.x, t2.y):
				_ai_set_move_cd(i)
				return
		_ai_set_move_cd(i)


func _tick_respawn(delta: float) -> void:
	for kind in _respawn_timers.keys():
		## Count living of this kind.
		var alive_n := 0
		for u in units:
			if u["alive"] and str(u["kind"]) == kind:
				alive_n += 1
		## Always tick timer; when elapsed, spawn one extra companion at origin if cell free.
		_respawn_timers[kind] = float(_respawn_timers[kind]) - delta
		if float(_respawn_timers[kind]) > 0.0:
			continue
		_respawn_timers[kind] = Cfg.respawn_interval()
		if not _spawn_origins.has(kind):
			continue
		var origins: Array = _spawn_origins[kind]
		if origins.is_empty():
			continue
		var cell: Vector2i = origins[0]
		## Find free cell at/near spawn.
		var placed := false
		for d in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(1, 1)]:
			var nr: int = int(cell.x) + int(d.x)
			var nc: int = int(cell.y) + int(d.y)
			if can_walk_dm(nr, nc, kind) and _unit_at(nr, nc) < 0:
				_spawn_unit(kind, nr, nc)
				print("DM_RESPAWN kind=%s at=(%d,%d) alive_was=%d" % [kind, nr, nc, alive_n])
				placed = true
				break
		if not placed:
			print("DM_RESPAWN_BLOCKED kind=%s" % kind)


func _count_alive(kind: String) -> int:
	var n := 0
	for u in units:
		if u["alive"] and str(u["kind"]) == kind:
			n += 1
	return n


func _count_enemy_races_alive() -> int:
	return _count_alive("orc") + _count_alive("elf") + _count_alive("dwarf")


func _check_end_conditions() -> void:
	if _match_over:
		return
	var hero_alive := false
	var h := _get_unit(hero_uid)
	if not h.is_empty() and h["alive"]:
		hero_alive = true
		if Data.is_fortress_cell(int(h["row"]), int(h["col"])):
			_end_match("You Win", "castle")
			return
	if _count_enemy_races_alive() == 0:
		_end_match("You Win", "wipe")
		return
	## Player dead: match continues (dragon/knight may fight); show lose panel but allow return.
	## Spec: 玩家死後局續可回主選單；互斃 Draw
	if not hero_alive:
		## If all enemies also dead simultaneously → Draw handled above as wipe if enemies 0.
		## If enemies still up → You Lose overlay (non-blocking continue? Spec: 局續可回主選單)
		## Show lose once; keep simulation running until return.
		if result_panel.visible == false:
			_result_text = "You Lose"
			result_label.text = "You Lose"
			result_panel.visible = true
			print("DM_RESULT You Lose (hero dead; match continues)")
		## Mutual wipe: hero dead + enemies dead → Draw (wipe check already returned Win if enemies 0 while hero alive).
		## If hero dies and enemies already 0 in same frame — wipe wins first.
		## Draw: hero dies in same moment last enemy dies — check:
		if _count_enemy_races_alive() == 0:
			_end_match("Draw", "mutual")


func _end_match(text: String, reason: String) -> void:
	if _match_over and text != "Draw":
		return
	_match_over = true
	_result_text = text
	if text == "You Win":
		var Prog = preload("res://scripts/game_progress.gd")
		Prog.record_clear("dm", Data.level_id, _elapsed)
	result_label.text = text
	result_panel.visible = true
	var pm: Node = get_pause_menu()
	if pm and pm.has_method("set_enabled"):
		pm.set_enabled(false)
	print("DM_RESULT %s reason=%s" % [text, reason])


func _on_return_menu() -> void:
	if get_tree():
		get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(Cfg.MAIN_MENU_SCENE)


func _setup_pause() -> void:
	var PauseScr: GDScript = preload("res://scripts/pause_menu.gd")
	var pm: CanvasLayer = PauseScr.new()
	pm.help_text = "WASD / arrows: move\nSpace: melee · F: ranged\nOn-screen D-pad: move; right pad: attack\nEsc / Pause: menu\nReach castle or wipe enemies"
	pm.capture_mouse_on_resume = false
	pm.block_open = func() -> bool: return _match_over
	pm.restart_requested.connect(_on_pause_restart)
	pm.main_menu_requested.connect(_on_return_menu)
	add_child(pm)
	if pm.has_method("nudge_top_hud") and hud_label:
		pm.nudge_top_hud(hud_label)


func get_pause_menu() -> Node:
	return get_node_or_null("PauseLayer")


func _on_pause_restart() -> void:
	if get_tree():
		get_tree().paused = false
		get_tree().reload_current_scene()


func _update_hud() -> void:
	## Top: short title only (energy moved to bottom bar — avoid duplicate).
	hud_label.text = "DM L%d %s" % [Data.display_level_number(), Cfg.difficulty.to_upper()]
	_refresh_energy_hud()


func _ensure_fx_layer() -> void:
	fx_layer = get_node_or_null("FxLayer") as Node2D
	if fx_layer == null:
		fx_layer = Node2D.new()
		fx_layer.name = "FxLayer"
		fx_layer.z_index = 20
		add_child(fx_layer)
		## Keep under camera world — after UnitsLayer in tree is fine.
		move_child(fx_layer, units_layer.get_index() + 1)


func _fx_dir_name(dr: int, dc: int) -> String:
	if dr < 0:
		return "up"
	if dr > 0:
		return "down"
	if dc < 0:
		return "left"
	if dc > 0:
		return "right"
	return "down"


func _fx_side_offset_px(from_dr: int, from_dc: int) -> Vector2:
	## Offset from target center toward attack source (half-cell).
	var s := float(Data.CELL_SIZE) * 0.42
	return Vector2(float(from_dc) * s, float(from_dr) * s)


func _fx_path(kind: String, style: String, dir_name: String) -> String:
	var k := kind
	if k not in FX_KINDS:
		k = "hero"
	var st := style
	if st != "melee" and st != "ranged":
		st = "melee"
	var d := dir_name
	if d not in ["up", "down", "left", "right"]:
		d = "down"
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


func _spawn_atk_fx(kind: String, style: String, dir_name: String, row: int, col: int, offset_px: Vector2, reason: String) -> void:
	if fx_layer == null:
		_ensure_fx_layer()
	if fx_layer == null:
		return
	if not Data.in_bounds(row, col):
		## Clamp to nearest in-bounds for OOB wall stubs.
		row = clampi(row, 0, Data.SIZE - 1)
		col = clampi(col, 0, Data.SIZE - 1)
	var path := _fx_path(kind, style, dir_name)
	var tex := _fx_tex(kind, style, dir_name)
	var spr := Sprite2D.new()
	spr.name = "AtkFx"
	spr.centered = true
	spr.z_index = 18
	spr.texture = tex
	if tex != null:
		var tw := float(tex.get_width())
		var th := float(tex.get_height())
		var target := float(Data.CELL_SIZE) * 1.35
		if tw > 0.0 and th > 0.0:
			spr.scale = Vector2(target / tw, target / th)
	spr.position = Data.cell_center_px(row, col) + offset_px
	spr.modulate = Color(1, 1, 1, 1)
	fx_layer.add_child(spr)
	_fx_ttl.append({"node": spr, "ttl": FX_PNG_TTL, "ttl0": FX_PNG_TTL})
	_smoke_last_fx.append({
		"path": path,
		"kind": kind,
		"style": style,
		"dir": dir_name,
		"row": row,
		"col": col,
		"reason": reason,
	})
	if _smoke_last_fx.size() > 32:
		_smoke_last_fx.pop_front()


func _tick_fx(delta: float) -> void:
	var i := 0
	while i < _fx_ttl.size():
		var item: Dictionary = _fx_ttl[i]
		item["ttl"] = float(item["ttl"]) - delta
		var node: Node = item.get("node")
		if float(item["ttl"]) <= 0.0 or node == null or not is_instance_valid(node):
			if node != null and is_instance_valid(node):
				node.queue_free()
			_fx_ttl.remove_at(i)
			continue
		var ttl0 := float(item.get("ttl0", FX_PNG_TTL))
		var t := clampf(float(item["ttl"]) / maxf(ttl0, 0.001), 0.0, 1.0)
		if node is Sprite2D:
			var spr: Sprite2D = node
			var c := spr.modulate
			c.a = 0.2 + 0.8 * t
			spr.modulate = c
		elif node is Polygon2D:
			var p: Polygon2D = node
			var c2 := p.color
			c2.a = 0.15 + 0.75 * t
			p.color = c2
		elif node is Line2D:
			var ln: Line2D = node
			var c3 := ln.default_color
			c3.a = 0.2 + 0.75 * t
			ln.default_color = c3
		_fx_ttl[i] = item
		i += 1


func _setup_energy_hud() -> void:
	var ui: CanvasLayer = $UI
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
	## Sit above hint + leave corner room for D-pads.
	energy_hud.offset_left = 190.0
	energy_hud.offset_right = -190.0
	energy_hud.offset_top = -118.0
	energy_hud.offset_bottom = -42.0
	energy_hud.z_index = 12
	## Backdrop.
	var bg := energy_hud.get_node_or_null("Bg") as ColorRect
	if bg == null:
		bg = ColorRect.new()
		bg.name = "Bg"
		energy_hud.add_child(bg)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.offset_left = 0
	bg.offset_top = 0
	bg.offset_right = 0
	bg.offset_bottom = 0
	bg.color = Color(0, 0, 0, 0.45)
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
	energy_row.offset_left = 8.0
	energy_row.offset_top = 22.0
	energy_row.offset_right = -8.0
	energy_row.offset_bottom = -4.0
	energy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	energy_row.add_theme_constant_override("separation", 10)
	## Lift hint slightly so it sits under energy strip.
	if hint_label:
		hint_label.offset_top = -38.0
		hint_label.offset_bottom = -10.0


func _refresh_energy_hud() -> void:
	if energy_row == null or energy_title == null:
		return
	var sig_parts: PackedStringArray = PackedStringArray()
	var order := ["hero", "dragon", "orc", "elf", "knight", "dwarf"]
	var listed: Array = []
	for kind in order:
		for u in units:
			if str(u["kind"]) != kind:
				continue
			listed.append(u)
	for u in listed:
		var alive: bool = bool(u["alive"])
		var kind := str(u["kind"])
		var hp := int(u["hp"])
		var mx := int(u.get("max_hp", Cfg.max_hp_for(kind)))
		if not alive and kind not in ["hero", "dragon"]:
			continue
		sig_parts.append("%s:%d:%d:%d" % [kind, int(u["uid"]), hp, 1 if alive else 0])
	var sig := "|".join(sig_parts)
	if sig == _energy_sig and energy_row.get_child_count() == sig_parts.size():
		return
	_energy_sig = sig
	energy_title.text = "Energy  ·  DM L%d %s" % [Data.display_level_number(), Cfg.difficulty.to_upper()]
	while energy_row.get_child_count() > 0:
		energy_row.get_child(0).free()
	for u in listed:
		var alive: bool = bool(u["alive"])
		var kind := str(u["kind"])
		var hp := int(u["hp"])
		var mx := int(u.get("max_hp", Cfg.max_hp_for(kind)))
		if not alive and kind not in ["hero", "dragon"]:
			continue
		var chip := VBoxContainer.new()
		chip.custom_minimum_size = Vector2(72, 48)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name_l := Label.new()
		name_l.text = kind.capitalize()
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_l.add_theme_font_size_override("font_size", 12)
		var fc := Color(1, 1, 1, 1) if alive else Color(0.55, 0.55, 0.55, 1)
		name_l.add_theme_color_override("font_color", fc)
		name_l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		name_l.add_theme_constant_override("outline_size", 2)
		chip.add_child(name_l)
		var bar_wrap := Control.new()
		bar_wrap.custom_minimum_size = Vector2(68, 10)
		bar_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bar_bg := ColorRect.new()
		bar_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bar_bg.offset_left = 0
		bar_bg.offset_top = 0
		bar_bg.offset_right = 0
		bar_bg.offset_bottom = 0
		bar_bg.color = Color(0.15, 0.15, 0.15, 0.9)
		bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_wrap.add_child(bar_bg)
		var fill := ColorRect.new()
		fill.name = "Fill"
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ratio := 0.0 if mx <= 0 else clampf(float(hp) / float(mx), 0.0, 1.0)
		fill.anchor_left = 0.0
		fill.anchor_top = 0.0
		fill.anchor_bottom = 1.0
		fill.anchor_right = ratio
		fill.offset_left = 0
		fill.offset_top = 0
		fill.offset_right = 0
		fill.offset_bottom = 0
		if kind in ["hero", "dragon", "knight"]:
			fill.color = Color(0.95, 0.75, 0.25, 1) if alive else Color(0.4, 0.4, 0.4, 1)
		else:
			fill.color = Color(0.35, 0.75, 0.95, 1) if alive else Color(0.4, 0.4, 0.4, 1)
		bar_wrap.add_child(fill)
		chip.add_child(bar_wrap)
		var num := Label.new()
		num.text = "%d/%d" % [hp, mx]
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.add_theme_font_size_override("font_size", 11)
		num.add_theme_color_override("font_color", fc)
		num.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		num.add_theme_constant_override("outline_size", 2)
		chip.add_child(num)
		energy_row.add_child(chip)


## --- DM Minimap (full map from start, no fog) ---
func _setup_minimap() -> void:
	var ui: CanvasLayer = $UI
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
	_rebuild_minimap_image()
	_layout_minimap()
	print("DM_MINIMAP ready full=%dx%d" % [Data.SIZE, Data.SIZE])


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
	print("DM_MINIMAP_MODE expanded=%s" % _minimap_expanded)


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
			minimap_hit.z_index = minimap_frame.z_index + 1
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
			minimap_hit.z_index = minimap_rect.z_index + 1
		minimap_hit.mouse_filter = Control.MOUSE_FILTER_STOP


func _minimap_cell_color(r: int, c: int) -> Color:
	## Full reveal: never unknown. Path vs wall; fortress orange.
	if Data.is_fortress_cell(r, c):
		return COLOR_MINI_FORTRESS
	if Data.is_statue_cell(r, c):
		return COLOR_MINI_PATH
	if not Data.in_bounds(r, c):
		return COLOR_MINI_WALL
	var is_wall := int(matrix[r][c]) == 1
	return COLOR_MINI_WALL if is_wall else COLOR_MINI_PATH


func _minimap_unit_color(kind: String) -> Color:
	match kind:
		"hero":
			return COLOR_MINI_HERO
		"dragon":
			return COLOR_MINI_DRAGON
		"orc":
			return COLOR_MINI_ORC
		"elf":
			return COLOR_MINI_ELF
		"knight":
			return COLOR_MINI_KNIGHT
		"dwarf":
			return COLOR_MINI_DWARF
		_:
			return COLOR_MINI_PATH


func _update_minimap() -> void:
	if _minimap_img == null or minimap_rect == null:
		return
	## Always paint full 30×30 (no fog / no gradual reveal).
	for r in range(Data.SIZE):
		for c in range(Data.SIZE):
			_minimap_img.set_pixel(c, r, _minimap_cell_color(r, c))
	## Fortress cross marker (always visible).
	var fr := (Data.FORTRESS_ROW0 + Data.FORTRESS_ROW1) / 2
	var fc := (Data.FORTRESS_COL0 + Data.FORTRESS_COL1) / 2
	for d in [Vector2i(0, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var rr: int = fr + int(d.x)
		var cc: int = fc + int(d.y)
		if Data.in_bounds(rr, cc):
			_minimap_img.set_pixel(cc, rr, COLOR_MINI_FORTRESS)
	## Live units on top.
	for u in units:
		if not u["alive"]:
			continue
		var ur: int = int(u["row"])
		var uc: int = int(u["col"])
		if Data.in_bounds(ur, uc):
			_minimap_img.set_pixel(uc, ur, _minimap_unit_color(str(u["kind"])))
	_minimap_tex.update(_minimap_img)
	## Signature for smoke (counts non-black-ish path/wall cells = full paint).
	_minimap_sig = "full:%d" % (Data.SIZE * Data.SIZE)


## --- Smoke / test helpers ---
func get_hero() -> Dictionary:
	return _get_unit(hero_uid)


func get_dragon() -> Dictionary:
	return _get_unit(dragon_uid)


func force_hero_to(row: int, col: int) -> void:
	var i := _unit_index(hero_uid)
	if i < 0:
		return
	var u: Dictionary = units[i]
	u["row"] = row
	u["col"] = col
	(u["sprite"] as Sprite2D).position = Data.cell_center_px(row, col)
	units[i] = u
	if Data.is_fortress_cell(row, col):
		_end_match("You Win", "castle")




func smoke_ai_can_melee(uid: int) -> bool:
	return _ai_can_melee(uid)


func smoke_ai_can_ranged(uid: int, dr: int, dc: int) -> bool:
	return _ai_can_ranged(uid, dr, dc)


func smoke_ai_try_melee(uid: int) -> bool:
	_smoke_last_fx.clear()
	_set_atk_cd_zero(uid)
	return _ai_do_melee(uid)


func smoke_ai_try_ranged(uid: int, dr: int, dc: int) -> bool:
	_smoke_last_fx.clear()
	_set_atk_cd_zero(uid)
	return _ai_do_ranged(uid, dr, dc)


func smoke_first_alive_uid(kind: String) -> int:
	for u in units:
		if u["alive"] and str(u["kind"]) == kind:
			return int(u["uid"])
	return -1


func force_unit_to(uid: int, row: int, col: int) -> void:
	var i := _unit_index(uid)
	if i < 0:
		return
	var u: Dictionary = units[i]
	u["row"] = row
	u["col"] = col
	var spr: Sprite2D = u["sprite"]
	if spr:
		spr.position = Data.cell_center_px(row, col)
	units[i] = u


func smoke_try_melee() -> void:
	_smoke_last_fx.clear()
	if hero_uid >= 0:
		_set_atk_cd_zero(hero_uid)
	_try_hero_melee()


func smoke_try_ranged(dr: int, dc: int) -> void:
	if hero_uid >= 0:
		_set_atk_cd_zero(hero_uid)
	_try_hero_ranged(dr, dc)


func _set_atk_cd_zero(uid: int) -> void:
	var i := _unit_index(uid)
	if i < 0:
		return
	var u: Dictionary = units[i]
	u["atk_cd"] = 0.0
	units[i] = u


func smoke_fx_count() -> int:
	if fx_layer == null:
		return 0
	return fx_layer.get_child_count()


func smoke_fx_png_ok() -> bool:
	## All recent FX used directional painter PNG paths under assets/2d/fx/.
	if _smoke_last_fx.is_empty():
		return false
	for rec in _smoke_last_fx:
		var p: String = str(rec.get("path", ""))
		if not p.begins_with(FX_DIR):
			return false
		if not p.ends_with(".png"):
			return false
		if "fx_atk_" not in p:
			return false
		if not ResourceLoader.exists(p):
			return false
		var d: String = str(rec.get("dir", ""))
		if d not in ["up", "down", "left", "right"]:
			return false
		var st: String = str(rec.get("style", ""))
		if st not in ["melee", "ranged"]:
			return false
	return true


func smoke_last_fx_dirs() -> PackedStringArray:
	var out := PackedStringArray()
	for rec in _smoke_last_fx:
		out.append(str(rec.get("dir", "")))
	return out


func smoke_last_fx_styles() -> PackedStringArray:
	var out := PackedStringArray()
	for rec in _smoke_last_fx:
		out.append(str(rec.get("style", "")))
	return out


func smoke_energy_hud_bottom() -> bool:
	if energy_hud == null or not is_instance_valid(energy_hud):
		return false
	return energy_hud.anchor_top >= 0.99 and energy_hud.visible


func smoke_energy_chip_count() -> int:
	if energy_row == null:
		return 0
	return energy_row.get_child_count()


func smoke_try_step(dr: int, dc: int) -> bool:
	return _try_move_unit(hero_uid, dr, dc)


func is_match_over() -> bool:
	return _match_over


func result_text() -> String:
	return _result_text


func unit_count_alive(kind: String) -> int:
	return _count_alive(kind)


func castle_blocks_non_hero(kind: String) -> bool:
	## True if kind cannot walk onto a fortress cell.
	var r0 := Data.FORTRESS_ROW0
	var c0 := Data.FORTRESS_COL0
	return not can_walk_dm(r0, c0, kind)


func ai_move_interval() -> float:
	return Cfg.AI_MOVE_INTERVAL


func hero_dragon_can_stack() -> bool:
	## True if occupancy rules allow hero onto dragon cell.
	var h := _get_unit(hero_uid)
	var d := _get_unit(dragon_uid)
	if h.is_empty() or d.is_empty():
		return false
	return not _occupancy_blocks(hero_uid, int(d["row"]), int(d["col"]))


func get_spawn_hero_cell() -> Vector2i:
	return spawn_hero_cell


func get_spawn_dragon_cell() -> Vector2i:
	return spawn_dragon_cell

func smoke_has_minimap() -> bool:
	return (
		minimap_rect != null
		and is_instance_valid(minimap_rect)
		and minimap_rect.visible
		and _minimap_img != null
		and _minimap_img.get_width() == Data.SIZE
	)


func smoke_minimap_full_revealed() -> bool:
	## DM has no fog: every cell painted path/wall/fortress (never pure unknown black).
	if not smoke_has_minimap():
		return false
	var unknown := Color(0, 0, 0, 1)
	var unknown_n := 0
	for r in range(Data.SIZE):
		for c in range(Data.SIZE):
			var col: Color = _minimap_img.get_pixel(c, r)
			## Unknown would be solid black; our walls are dark green, paths light green.
			if col.is_equal_approx(unknown):
				unknown_n += 1
	return unknown_n == 0


func smoke_has_clear_los(uid_a: int, uid_b: int) -> bool:
	var a := _get_unit(uid_a)
	var b := _get_unit(uid_b)
	if a.is_empty() or b.is_empty():
		return false
	return _has_clear_los_axis(int(a["row"]), int(a["col"]), int(b["row"]), int(b["col"]))


func smoke_ai_can_ranged_at(uid: int, target_uid: int) -> bool:
	return _ai_can_ranged_at(uid, target_uid)


func smoke_ai_predict_dir(uid: int) -> Vector2i:
	return _ai_predict_ranged_dir(uid)


func smoke_pick_orc_target(uid: int) -> int:
	var i := _unit_index(uid)
	if i < 0:
		return -1
	return _pick_orc_target(i)


func smoke_pick_knight_target(uid: int) -> int:
	var i := _unit_index(uid)
	if i < 0:
		return -1
	return _pick_knight_target(i)


func smoke_pick_dwarf_target(uid: int) -> int:
	var i := _unit_index(uid)
	if i < 0:
		return -1
	return _pick_dwarf_target(i)


func smoke_dist_to_fortress(row: int, col: int) -> int:
	return _dist_to_fortress(row, col)


func smoke_dwarf_leash() -> int:
	return AI_DWARF_FORTRESS_LEASH

