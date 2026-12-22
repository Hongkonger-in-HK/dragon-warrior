extends Node2D
## Dragon Warrior — 2D top-down maze v0 (virtual joystick + keyboard + Search) + Fog R=1 + Minimap toggle.
## Input: on-screen virtual joystick (kept) plus WASD / arrows; Space / E Search; M / Tab minimap.
## Grid step: logical cell updates immediately; sprite/camera lerp ~80ms. No overlapping steps.
## Win: dragon cell overlaps any fortress 5×5 cell (L1: cols 20–24; L2: cols 7–11; L3: cols 18–22).
## Zoom ~2×; minimap content always 30×30; click HUD↔near-fullscreen; trees=B only.
## Outside maze = Fog black (no ExteriorTrees). Fog mask padded so border tree canopies stay covered.
## Entrance south seal: 3 tree-B sprites at (30,12)/(30,13)/(30,14) — Fog must NOT cover these canopies.
## Minimap frame = ui_minimap_frame.png (metal medieval). Click toggle HUD↔expanded.

const Data = preload("res://scripts/maze_2d_data.gd")
const Tex = preload("res://scripts/maze_2d_tex.gd")
const Prog = preload("res://scripts/game_progress.gd")
const MazeSfxScr = preload("res://scripts/maze_sfx.gd")
const MazeFxScr = preload("res://scripts/maze_fx_layer.gd")

const RPG_ICON_MAZE := "res://assets/2d/rpg_icon_maze.png"
const QUEST_STAR_TEX := "res://assets/2d/quest_star.png"

## Classic RPG Palette (matching Front Page & Kingdom Quest Trail)
const COL_NAVY_DARK := Color(0.055, 0.115, 0.235, 0.94)
const COL_NAVY_MID := Color(0.085, 0.175, 0.345, 0.96)
const COL_NAVY_HOVER := Color(0.125, 0.245, 0.455, 0.98)
const COL_NAVY_PRESS := Color(0.045, 0.095, 0.195, 0.98)
const COL_GOLD := Color(0.87, 0.71, 0.30, 1.0)
const COL_GOLD_BRIGHT := Color(1.0, 0.88, 0.44, 1.0)
const COL_GOLD_SOFT := Color(0.98, 0.93, 0.74, 1.0)
const COL_IVORY := Color(0.95, 0.94, 0.88, 1.0)
const COL_EMERALD := Color(0.24, 0.82, 0.50, 1.0)

const STAGE_NAMES: Array[String] = [
	"Sunlit Hedge Gate", "Emerald Crossing", "Whispering Hedges", "Meadow Labyrinth", "Old Oak Hollow",
	"Brookside Trail", "Mossy Archway", "Ranger's Watch", "Briarstone Pass", "Stone Bridge Outpost",
	"Mist-Bound Causeway", "Silver River Bend", "Sunken Courtyard", "Fogbound Cloister", "Sentinel's Grove",
	"Twilight Hedgerow", "Ironwood Maze", "Watchtower Ruins", "Shadowed Ravine", "Outer Bastion Gate",
	"Highland Approach", "Knight's Gauntlet", "Stormwall Courtyard", "Cragspire Pass", "Royal Garden Vault",
	"Griffin Ramparts", "Sovereign's Keep", "Citadel Labyrinth", "Dragon's Spire", "Throne of the Fortress",
]

const BIOMES: Array = [
	{
		"name": "I. SUNLIT MEADOWS",
		"floor_mod": Color(1.0, 1.0, 1.0, 1.0),
		"tree_mod": Color(1.0, 1.0, 1.0, 1.0),
		"fort_mod": Color(1.0, 1.0, 1.0, 1.0),
		"badge_col": Color(0.32, 0.90, 0.56, 1.0),
	},
	{
		"name": "II. MISTY RIVERLANDS",
		"floor_mod": Color(0.84, 0.91, 0.87, 1.0),
		"tree_mod": Color(0.88, 0.78, 0.64, 1.0),
		"fort_mod": Color(0.92, 0.90, 0.85, 1.0),
		"badge_col": Color(0.56, 0.86, 0.98, 1.0),
	},
	{
		"name": "III. CASTLE HIGHLANDS",
		"floor_mod": Color(0.68, 0.74, 0.88, 1.0),
		"tree_mod": Color(0.60, 0.68, 0.84, 1.0),
		"fort_mod": Color(0.86, 0.84, 0.96, 1.0),
		"badge_col": Color(1.0, 0.72, 0.30, 1.0),
	},
]

const STATUE_SECTORS := {
	"elf": "NW",
	"orc": "NE",
	"dwarf": "SW",
	"knight": "SE",
}

const FOG_UNKNOWN := 0
const FOG_EXPLORED := 1
const FOG_VISIBLE := 2
const FOG_RADIUS := 1  # Chebyshev — dragon + 8 neighbors
## Extra fog pixels around maze so 1.15× tree canopies cannot poke past the mask.
const FOG_EDGE_PAD_PX := 16

const CAMERA_ZOOM := 2.0
const MINIMAP_FRAME_PAD := 10.0  # placeholder border thickness (px) when frame art missing
## Minimap content always full 30×30; medieval metal frame (hollow center).
## ui_minimap_frame.png is 512²; alpha hole is 72..439 (368 px) → border ≈14.06% of outer each side.
## Old pad side*0.12 left ~1–2 cells under the metal (row 0 clipped). Use measured hole + safe inset.
const MINIMAP_FRAME_ART_SIZE := 512.0
const MINIMAP_FRAME_HOLE_INSET := 72.0  # opaque border depth in art px (all sides)
const MINIMAP_FRAME_SAFE_INSET := 4.0  # extra inset inside hole so top/edge rows clear metal
const MINIMAP_FRAME := "res://assets/2d/ui_minimap_frame.png"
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
## Deprecated parchment paths — not used as formal frame/paper (kept for asset cleanup only).
const PARCHMENT_FULL := "res://assets/2d/ui_minimap_parchment_full.png"
const PARCHMENT_PAPER := "res://assets/2d/ui_minimap_parchment_paper.png"
const MINIMAP_HUD_FRAC := 0.31
const MINIMAP_EXPANDED_FRAC := 0.90
## Outer metal frame must stay fully on-screen (HUD + expanded). Content sits inset inside.
const MINIMAP_EDGE_MARGIN := 8.0

const COLOR_FOG_UNKNOWN := Color(0, 0, 0, 1)
const COLOR_FOG_EXPLORED := Color(0, 0, 0, 0.45)
const COLOR_FOG_CLEAR := Color(0, 0, 0, 0)
const COLOR_MINI_PATH := Color("90EE90")
const COLOR_MINI_WALL := Color("1B5E20")
const COLOR_MINI_UNKNOWN := Color(0, 0, 0, 1)  # solid black (Fog-style unknown)
const COLOR_MINI_DRAGON := Color(1.0, 0.85, 0.1, 1)
const COLOR_MINI_LANDMARK := Color(1.0, 0.4, 0.9, 1)
const COLOR_MINI_LANDMARK_SEARCHED := Color(0.32, 0.94, 0.78, 1)
const COLOR_MINI_FORTRESS := Color(0.95, 0.55, 0.15, 1)

var matrix: Array = []
var dragon_row: int = Data.SPAWN_ROW
var dragon_col: int = Data.SPAWN_COL
var won: bool = false
var _move_cooldown: float = 0.0
const MOVE_INTERVAL := 0.12
const MOVE_SPEED_HOLD := 0.08

## Facing = last successful move; spawn defaults north.
var facing_dr: int = -1
var facing_dc: int = 0

## On-screen virtual joystick (tablet / desktop / web) plus WASD / arrows.
## Stick vector quantized to nearest cardinal each frame; release → stop. Stick overrides keyboard while held.
var _pad_dr: int = 0
var _pad_dc: int = 0
## Extra frames after stick release so same-frame down+up (iPad/touch) still reaches _process.
var _pad_hold_frames: int = 0
const PAD_HOLD_BUFFER_FRAMES := 3
const STICK_DEADZONE := 0.25
## Visual follow after a logical step (seconds). Gate further steps until finished.
const STEP_TWEEN_SEC := 0.08
var _vis_from: Vector2 = Vector2.ZERO
var _vis_to: Vector2 = Vector2.ZERO
var _cam_from: Vector2 = Vector2.ZERO
var _cam_to: Vector2 = Vector2.ZERO
var _vis_t: float = 1.0
var pause_menu: CanvasLayer = null
const PAUSE_HELP := "WASD / arrows: move\nSpace / E: Search statue\nM / Tab: toggle minimap\nJoystick + Search button still work\nEsc / Pause: menu\nReach fortress to win"
var _focus_released: bool = false
## Root kept as "DPad" for smoke path UI/DPad; children = MoveStick + SearchButton.
var dpad_root: Control = null
var move_stick: Control = null
var _search_button: TextureButton = null

## fog[row][col] ∈ {UNKNOWN, EXPLORED, VISIBLE}
var fog: Array = []
var _fog_img: Image
var _fog_tex: ImageTexture
var _minimap_img: Image
var _minimap_tex: ImageTexture
var _explored_count: int = 0
## false = corner HUD (default); true = near-fullscreen. Content always 30×30.
var _minimap_expanded: bool = false
var minimap_frame: Control = null
var minimap_paper: Control = null  # optional; parchment paper underlay disabled
var minimap_hit: Control = null  # opaque hit target over map+frame (toggle)
var _last_minimap_toggle_ms: int = 0
const MINIMAP_TOGGLE_DEBOUNCE_MS := 220
## Visual-only seal south of entrance (not ExteriorTrees ring; not walkable).
const ENTRANCE_SEAL_CELLS := [
	Vector2i(30, 12),  # SW of spawn (29,13)
	Vector2i(30, 13),  # S
	Vector2i(30, 14),  # SE
]

## Upgraded Classic RPG Maze state (Steps 1-4: HUD, FX, SFX, Biomes)
var _sfx: Node = null
var _fx: Node2D = null
var _biome_id: int = 0
var _elapsed_sec: float = 0.0
var _steps_count: int = 0
var _anim_t: float = 0.0
var _bump_nudge: Vector2 = Vector2.ZERO
var _last_bump_ms: int = 0
var _last_hud_sec: int = -1
var _visited_cells: Dictionary = {}
var _visited_points: Array[Vector2] = []
var _searched_statues: Dictionary = {}
var _hinted_statues: Dictionary = {}
var _near_statue_key: String = ""
var _hud_panel: Panel = null
var _hud_title_lbl: Label = null
var _hud_stats_lbl: Label = null
var _statue_prompt_panel: Panel = null
var _statue_prompt_lbl: Label = null
var _toast_panel: Panel = null
var _toast_lbl: Label = null
var _toast_timer: float = 0.0
var _win_card: Panel = null
var _win_stars: Array[TextureRect] = []
var _win_best_lbl: Label = null
var _win_stats_lbl: Label = null
var _replay_button: Button = null

@onready var maze_layer: Node2D = $MazeLayer
@onready var landmarks_layer: Node2D = $LandmarksLayer
@onready var fortress_sprite: Sprite2D = $Fortress
@onready var fog_sprite: Sprite2D = $FogLayer/FogSprite
@onready var dragon: Sprite2D = $Dragon
@onready var camera: Camera2D = $Camera2D
@onready var win_panel: Control = $UI/WinPanel
@onready var win_label: Label = $UI/WinPanel/WinLabel
@onready var next_level_button: Button = $UI/WinPanel/NextLevelButton
@onready var return_button: Button = $UI/WinPanel/ReturnButton
@onready var hint_label: Label = $UI/HintLabel
@onready var minimap_rect: TextureRect = $UI/Minimap

const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"

const HINT_TEXT := "WASD / Joystick: Move  |  Space / E: Search Statue  |  M / Tap Map: Expand"
const WIN_TEXT := "STAGE CLEARED!"

## 0-based index matching menu LEVEL_SCENES; derived from Maze2DData.level_id.
var level_index: int = 0
var has_next_level: bool = false


func _ready() -> void:
	level_index = max(0, Data.level_id - 1)
	has_next_level = Data.has_next_level()
	var disp_num: int = Data.display_level_number()
	_biome_id = clampi(int((disp_num - 1) / 10), 0, BIOMES.size() - 1)
	matrix = Data.load_matrix()
	if matrix.is_empty():
		push_error("maze_2d: empty matrix")
		return
	facing_dr = -1
	facing_dc = 0
	_elapsed_sec = 0.0
	_steps_count = 0
	_visited_cells.clear()
	_visited_points.clear()
	_searched_statues.clear()
	_hinted_statues.clear()
	_near_statue_key = ""
	## Never show default gray outside the maze bitmap.
	RenderingServer.set_default_clear_color(COLOR_WORLD_CLEAR)
	_sfx = MazeSfxScr.new()
	add_child(_sfx)
	_fx = MazeFxScr.new()
	add_child(_fx)
	if _fx.has_method("set_biome"):
		_fx.call("set_biome", _biome_id)
	_init_fog()
	_build_maze_visual()
	_place_fortress()
	_place_landmarks()
	_setup_fog_visual()
	_setup_minimap()
	_place_dragon()
	_record_visited_cell(dragon_row, dragon_col)
	_setup_camera()
	_reveal_around_dragon()
	_update_fog_visual()
	_update_minimap()
	_sync_landmark_visibility()
	win_panel.visible = false
	_setup_rpg_win_panel()
	_setup_win_buttons()
	_harden_input_focus()
	_setup_dpad()
	_setup_rpg_hud()
	_setup_pause()
	_update_nearby_statue_prompt()
	_refresh_rpg_hud(true)
	if _fx.has_method("set_dragon_state"):
		_fx.call("set_dragon_state", dragon.position, 0.0)
	print("MAZE2D_READY level=%d display=%d biome=%d spawn=(%d,%d) size=%dx%d fog_r=%d fortress=cols%d-%d next=%s" % [
		Data.level_id, disp_num, _biome_id, dragon_row, dragon_col, Data.SIZE, Data.SIZE, FOG_RADIUS,
		Data.FORTRESS_COL0, Data.FORTRESS_COL1, has_next_level
	])


func _init_fog() -> void:
	fog.clear()
	_explored_count = 0
	for _r in range(Data.SIZE):
		var row: Array = []
		row.resize(Data.SIZE)
		for c in range(Data.SIZE):
			row[c] = FOG_UNKNOWN
		fog.append(row)


## Wall trees: only canopy B (no A/C rotation).
const TREE_SPRITE := "res://assets/2d/sprite_tree_1x1_b.png"
const TREE_SPRITES := [TREE_SPRITE]
## Path grass tiles (FF5-worldmap-feel, original). Variants (r+c)%n.
const GRASS_TILES := [
	"res://assets/2d/tile_grass_1x1.png",
	"res://assets/2d/tile_grass_1x1_b.png",
]
## Soft under-canopy ground (barely visible between dense trees).
const COLOR_TREE_GROUND := Color("6B9E4A")
## Fallback bright meadow if grass PNG missing.
const COLOR_GRASS_FALLBACK := Color("78C85A")
## ExteriorTrees / tree ring abolished — outside maze = Fog black.
const EXTERIOR_RING := 0
## Clear / outside maze — same black as Fog unknown (never gray / green / trees).
const COLOR_WORLD_CLEAR := Color(0, 0, 0, 1)


func _build_maze_visual() -> void:
	for c in maze_layer.get_children():
		c.queue_free()
	var px := Data.SIZE * Data.CELL_SIZE
	var img := Image.create(px, px, false, Image.FORMAT_RGBA8)
	var grass_imgs: Array = _load_grass_images()
	## Floor: path/statue/fortress = grass tile; tree cells = dark under-canopy (trees cover).
	for r in range(Data.SIZE):
		for c in range(Data.SIZE):
			var is_tree_cell := (
				int(matrix[r][c]) == 1
				and not Data.is_fortress_cell(r, c)
				and not Data.is_statue_cell(r, c)
			)
			if is_tree_cell:
				var col: Color = COLOR_TREE_GROUND
				if (r + c) % 2 == 0:
					col = col.darkened(0.08)
				for y in range(Data.CELL_SIZE):
					for x in range(Data.CELL_SIZE):
						img.set_pixel(c * Data.CELL_SIZE + x, r * Data.CELL_SIZE + y, col)
			else:
				_blit_grass_cell(img, r, c, grass_imgs)
	var spr := Sprite2D.new()
	spr.name = "MazeBitmap"
	spr.centered = false
	spr.texture = ImageTexture.create_from_image(img)
	spr.position = Vector2.ZERO
	spr.z_index = 0
	var biome: Dictionary = BIOMES[_biome_id]
	spr.modulate = biome["floor_mod"]
	maze_layer.add_child(spr)
	_place_tree_sprites()
	_clear_exterior_trees()
	_place_entrance_seal_trees()


func _load_grass_images() -> Array:
	var out: Array = []
	for p in GRASS_TILES:
		if Tex.file_ok(p):
			var abs_path := ProjectSettings.globalize_path(p)
			var g := Image.new()
			if g.load(abs_path) == OK:
				out.append(g)
	return out


func _blit_grass_cell(dest: Image, r: int, c: int, grass_imgs: Array) -> void:
	var cs := Data.CELL_SIZE
	if grass_imgs.is_empty():
		var col := COLOR_GRASS_FALLBACK
		if (r + c) % 2 == 0:
			col = col.darkened(0.05)
		## Light noise so it is not a flat slab.
		for y in range(cs):
			for x in range(cs):
				var pxc := col
				if ((x * 3 + y * 5 + r + c) % 7) == 0:
					pxc = pxc.lightened(0.08)
				dest.set_pixel(c * cs + x, r * cs + y, pxc)
		return
	var src: Image = grass_imgs[(r + c) % grass_imgs.size()]
	## Nearest-neighbor scale blit into cell.
	for y in range(cs):
		for x in range(cs):
			var u := int(float(x) / float(cs) * float(src.get_width()))
			var v := int(float(y) / float(cs) * float(src.get_height()))
			u = clampi(u, 0, src.get_width() - 1)
			v = clampi(v, 0, src.get_height() - 1)
			dest.set_pixel(c * cs + x, r * cs + y, src.get_pixel(u, v))


func _place_tree_sprites() -> void:
	## Remove prior trees if any (rebuild).
	var existing: Node = maze_layer.get_node_or_null("Trees")
	if existing:
		existing.queue_free()
	var trees := Node2D.new()
	trees.name = "Trees"
	trees.z_index = 1
	var biome: Dictionary = BIOMES[_biome_id]
	trees.modulate = biome["tree_mod"]
	maze_layer.add_child(trees)
	var variants: Array = []
	for p in TREE_SPRITES:
		## Prefer Maze2DTex so fresh PNGs work without .import.
		if Tex.file_ok(p):
			var t: Texture2D = Tex.load_texture(p)
			if t:
				variants.append(t)
	if variants.is_empty():
		push_warning("maze_2d: no tree textures; wall cells show grass only")
		return
	var n: int = variants.size()
	for r in range(Data.SIZE):
		for c in range(Data.SIZE):
			var is_tree_cell := (
				int(matrix[r][c]) == 1
				and not Data.is_fortress_cell(r, c)
				and not Data.is_statue_cell(r, c)
			)
			if not is_tree_cell:
				continue
			var ts := Sprite2D.new()
			ts.texture = variants[(r + c) % n]
			ts.centered = true
			ts.position = Data.cell_center_px(r, c)
			var tex: Texture2D = ts.texture
			if tex:
				## Slightly oversized so canopies overlap -> denser forest look.
				var target := float(Data.CELL_SIZE) * 1.15
				ts.scale = Vector2(target / float(tex.get_width()), target / float(tex.get_height()))
			trees.add_child(ts)


func count_tree_sprites() -> int:
	var trees: Node = maze_layer.get_node_or_null("Trees") if maze_layer else null
	if trees == null:
		return 0
	return trees.get_child_count()


## ExteriorTrees abolished — remove any leftover ring; outside maze = clear black.
func _clear_exterior_trees() -> void:
	var existing: Node = maze_layer.get_node_or_null("ExteriorTrees")
	if existing:
		existing.queue_free()


## Kept name for smoke compatibility; no longer places trees.
func _place_exterior_trees() -> void:
	_clear_exterior_trees()


func has_exterior_tree_ring() -> bool:
	## Spec: exterior tree ring abolished.
	return false


func exterior_ring_cells() -> int:
	return EXTERIOR_RING


func count_exterior_tree_sprites() -> int:
	var n: Node = maze_layer.get_node_or_null("ExteriorTrees") if maze_layer else null
	if n == null:
		return 0
	return n.get_child_count()


func exterior_uses_real_tree_sprites() -> bool:
	## Abolished — always false.
	return false


## Small south seal at entrance only (3 cells) — NOT the abolished exterior ring.
## Parent = scene root (not MazeLayer): FogLayer/FogSprite effective z≈10; seal z=11 so Fog never covers these canopies.
## Other border trees stay under MazeLayer and remain fully covered by FOG_EDGE_PAD.
func _place_entrance_seal_trees() -> void:
	for host in [maze_layer, self]:
		if host == null:
			continue
		var existing: Node = host.get_node_or_null("EntranceSeal")
		if existing:
			existing.queue_free()
	var seal := Node2D.new()
	seal.name = "EntranceSeal"
	## Absolute draw order above FogSprite (FogLayer z=5 + FogSprite z=5 -> 10); below UI CanvasLayer.
	seal.z_as_relative = false
	seal.z_index = 11
	var biome: Dictionary = BIOMES[_biome_id]
	seal.modulate = biome["tree_mod"]
	add_child(seal)
	var tex: Texture2D = null
	if Tex.file_ok(TREE_SPRITE):
		tex = Tex.load_texture(TREE_SPRITE)
	if tex == null:
		push_warning("maze_2d: entrance seal tree texture missing")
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


func _entrance_seal_node() -> Node:
	var n: Node = get_node_or_null("EntranceSeal")
	if n == null and maze_layer:
		n = maze_layer.get_node_or_null("EntranceSeal")
	return n


func count_entrance_seal_trees() -> int:
	var n: Node = _entrance_seal_node()
	if n == null:
		return 0
	return n.get_child_count()


func has_entrance_seal_trees() -> bool:
	return count_entrance_seal_trees() == ENTRANCE_SEAL_CELLS.size()


## True when EntranceSeal is drawn above Fog (not masked / no black seam on canopy).
func entrance_seal_unmasked_by_fog() -> bool:
	var n: Node = get_node_or_null("EntranceSeal")
	if n == null:
		return false
	## Must be a root sibling (not under MazeLayer) with z above FogSprite effective (~10).
	if n.get_parent() != self:
		return false
	return int(n.z_index) >= 11


func has_grass_tiles() -> bool:
	for p in GRASS_TILES:
		if Tex.file_ok(p):
			return true
	return false


func _place_fortress() -> void:
	var requested: String = Data.fortress_sprite_path()
	var path: String = Data.fortress_sprite_path_resolved()
	var tex: Texture2D = Tex.load_texture(path)
	fortress_sprite.texture = tex
	var top_left := Vector2(Data.FORTRESS_COL0 * Data.CELL_SIZE, Data.FORTRESS_ROW0 * Data.CELL_SIZE)
	var block := Vector2(5 * Data.CELL_SIZE, 5 * Data.CELL_SIZE)
	fortress_sprite.centered = false
	fortress_sprite.position = top_left
	if tex:
		fortress_sprite.scale = block / Vector2(tex.get_width(), tex.get_height())
	fortress_sprite.z_index = 2
	var biome: Dictionary = BIOMES[_biome_id]
	fortress_sprite.modulate = biome["fort_mod"]
	print("MAZE2D_FORTRESS_SPRITE entrance=%s requested=%s loaded=%s" % [
		Data.FORTRESS_ENTRANCE, requested, path
	])


func _place_landmarks() -> void:
	for c in landmarks_layer.get_children():
		c.queue_free()
	for key in Data.LANDMARKS:
		var info: Dictionary = Data.LANDMARKS[key]
		var spr := Sprite2D.new()
		spr.name = "LM_%s" % key
		var tex: Texture2D = Tex.load_texture(info["path"])
		spr.texture = tex
		spr.centered = true
		spr.position = Data.cell_center_px(int(info["row"]), int(info["col"]))
		if tex:
			var target := float(Data.CELL_SIZE) * 0.92
			spr.scale = Vector2(target / tex.get_width(), target / tex.get_height())
		spr.z_index = 3
		spr.set_meta("lm_row", int(info["row"]))
		spr.set_meta("lm_col", int(info["col"]))
		landmarks_layer.add_child(spr)


func _setup_fog_visual() -> void:
	var pad := FOG_EDGE_PAD_PX
	var px := Data.SIZE * Data.CELL_SIZE + pad * 2
	_fog_img = Image.create(px, px, false, Image.FORMAT_RGBA8)
	## Entire mask starts unknown-black, including the edge pad that covers canopy overflow.
	_fog_img.fill(COLOR_FOG_UNKNOWN)
	_fog_tex = ImageTexture.create_from_image(_fog_img)
	fog_sprite.centered = false
	fog_sprite.position = Vector2(-pad, -pad)
	fog_sprite.texture = _fog_tex
	fog_sprite.z_index = 5


func _setup_minimap() -> void:
	_ensure_minimap_frame()
	_ensure_minimap_hit()
	_disable_minimap_paper()
	_rebuild_minimap_image()
	minimap_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	## Visual only — clicks go through MinimapHit (avoids transparent-frame miss / double-fire).
	minimap_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	minimap_rect.stretch_mode = TextureRect.STRETCH_SCALE
	## Unknown = solid black; no parchment underlay.
	minimap_rect.modulate = Color(1, 1, 1, 1)
	if minimap_frame:
		minimap_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layout_minimap()


func _ensure_minimap_frame() -> void:
	var ui: CanvasLayer = $UI
	var existing: Node = ui.get_node_or_null("MinimapFrame")
	if existing:
		minimap_frame = existing as Control
	else:
		var tr := TextureRect.new()
		tr.name = "MinimapFrame"
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(tr)
		ui.move_child(tr, minimap_rect.get_index())
		minimap_frame = tr
	## Frame is visual; MinimapHit receives all clicks (frame + map area).
	minimap_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_minimap_frame()


func _ensure_minimap_hit() -> void:
	var ui: CanvasLayer = $UI
	var existing: Node = ui.get_node_or_null("MinimapHit")
	if existing:
		minimap_hit = existing as Control
	else:
		var hit := ColorRect.new()
		hit.name = "MinimapHit"
		## Fully transparent but still receives mouse/touch on the whole rect.
		hit.color = Color(0, 0, 0, 0)
		hit.mouse_filter = Control.MOUSE_FILTER_STOP
		ui.add_child(hit)
		minimap_hit = hit
	minimap_hit.mouse_filter = Control.MOUSE_FILTER_STOP
	if not minimap_hit.gui_input.is_connected(_on_minimap_gui_input):
		minimap_hit.gui_input.connect(_on_minimap_gui_input)


func _disable_minimap_paper() -> void:
	## Spec: no parchment paper underlay; stack = map (unknown=black) → frame.
	var ui: CanvasLayer = $UI
	var existing: Node = ui.get_node_or_null("MinimapPaper")
	if existing:
		existing.queue_free()
	minimap_paper = null


## Alias kept for older call sites / smoke; parchment paper abolished.
func _ensure_minimap_paper() -> void:
	_disable_minimap_paper()


func _frame_path_for_mode() -> String:
	return MINIMAP_FRAME


## Deprecated alias — smoke / older logs may still call this.
func _parchment_path_for_mode() -> String:
	return _frame_path_for_mode()


func _apply_minimap_frame() -> void:
	if minimap_frame == null:
		return
	var path := _frame_path_for_mode()
	var tex: Texture2D = null
	if Tex.file_ok(path):
		tex = Tex.load_texture(path)
	if tex == null:
		## Hollow gold-wood-ish placeholder if PNG missing.
		tex = _make_frame_placeholder()
	if minimap_frame is TextureRect:
		(minimap_frame as TextureRect).texture = tex
		(minimap_frame as TextureRect).expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		(minimap_frame as TextureRect).stretch_mode = TextureRect.STRETCH_SCALE
	else:
		## Migrate Panel placeholder → TextureRect if needed.
		var ui: CanvasLayer = $UI
		var tr := TextureRect.new()
		tr.name = "MinimapFrame"
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var idx := minimap_frame.get_index()
		minimap_frame.queue_free()
		ui.add_child(tr)
		ui.move_child(tr, idx)
		minimap_frame = tr


## Deprecated alias.
func _apply_parchment_frame() -> void:
	_apply_minimap_frame()


func _make_frame_placeholder() -> Texture2D:
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var wood := Color("8B6914")
	var edge := Color("5C3A0A")
	var hole := int(float(s) * 0.12)
	for y in range(s):
		for x in range(s):
			var in_outer := x >= 2 and y >= 2 and x < s - 2 and y < s - 2
			var in_hole := x >= hole and y >= hole and x < s - hole and y < s - hole
			if in_outer and not in_hole:
				var border := x < hole + 2 or y < hole + 2 or x >= s - hole - 2 or y >= s - hole - 2
				img.set_pixel(x, y, edge if border else wood)
	return ImageTexture.create_from_image(img)

func _rebuild_minimap_image() -> void:
	var side: int = Data.SIZE
	_minimap_img = Image.create(side, side, false, Image.FORMAT_RGBA8)
	_minimap_img.fill(COLOR_MINI_UNKNOWN)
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
	## Debounce: Web/iPad often emits ScreenTouch + emulated MouseButton for one tap.
	var now := Time.get_ticks_msec()
	if now - _last_minimap_toggle_ms < MINIMAP_TOGGLE_DEBOUNCE_MS:
		get_viewport().set_input_as_handled()
		return
	_last_minimap_toggle_ms = now
	toggle_minimap_mode()
	get_viewport().set_input_as_handled()


func toggle_minimap_mode() -> void:
	_minimap_expanded = not _minimap_expanded
	_apply_parchment_frame()
	_layout_minimap()
	_update_minimap()
	if _sfx and _sfx.has_method("play"):
		_sfx.call("play", "minimap", -7.5, 0.06)
	print("MAZE2D_MINIMAP_MODE expanded=%s frame=%s" % [_minimap_expanded, _frame_path_for_mode()])


func is_minimap_expanded() -> bool:
	return _minimap_expanded


## Alias: "full" = expanded size (content always 30×30).
func is_minimap_full() -> bool:
	return _minimap_expanded


func set_minimap_expanded(expanded: bool) -> void:
	if _minimap_expanded == expanded:
		return
	_minimap_expanded = expanded
	_apply_parchment_frame()
	_layout_minimap()
	_update_minimap()


func set_minimap_full(full: bool) -> void:
	set_minimap_expanded(full)


func minimap_image_side() -> int:
	return _minimap_img.get_width() if _minimap_img else 0


func uses_tree_b_only() -> bool:
	return TREE_SPRITES.size() == 1 and str(TREE_SPRITES[0]).ends_with("sprite_tree_1x1_b.png")


func _layout_minimap() -> void:
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280, 720)
	var short_side := minf(vp.x, vp.y)
	var pad := MINIMAP_FRAME_PAD
	var edge := MINIMAP_EDGE_MARGIN
	var side: float
	var frame_pad: float
	var outer: float
	if _minimap_expanded:
		## Near-fullscreen OUTER frame; content derived so metal border stays on-screen.
		outer = clampf(short_side * MINIMAP_EXPANDED_FRAC, short_side * 0.85, short_side * 0.95)
		outer = minf(outer, minf(vp.x - 2.0 * edge, vp.y - 2.0 * edge))
		outer = maxf(outer, 64.0)
		var frac_e := minimap_frame_content_frac()
		side = outer * frac_e if frac_e > 0.01 else outer * 0.70
		frame_pad = (outer - side) * 0.5
		## Centered horizontally; slightly high so D-pad (bottom-left) stays usable.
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
		## Corner HUD (top-right): keep content size, inset so OUTER frame clears screen edges.
		side = clampf(short_side * MINIMAP_HUD_FRAC, short_side * 0.28, short_side * 0.35)
		frame_pad = _minimap_frame_pad_for_content(side)
		if not (minimap_frame != null and minimap_frame is TextureRect):
			frame_pad = pad
		outer = side + frame_pad * 2.0
		## Cap outer so top-right placement with edge margin still fits.
		var max_outer := minf(vp.x - edge, vp.y - edge)
		if outer > max_outer and max_outer > 32.0:
			outer = max_outer
			var frac_h := minimap_frame_content_frac()
			side = outer * frac_h if frac_h > 0.01 else outer * 0.70
			frame_pad = (outer - side) * 0.5
		minimap_rect.anchor_left = 1.0
		minimap_rect.anchor_right = 1.0
		minimap_rect.anchor_top = 0.0
		minimap_rect.anchor_bottom = 0.0
		## Content inset from screen by edge + frame_pad → outer sits at `edge` from edges.
		minimap_rect.offset_left = -(edge + frame_pad + side)
		minimap_rect.offset_right = -(edge + frame_pad)
		minimap_rect.offset_top = edge + frame_pad
		minimap_rect.offset_bottom = edge + frame_pad + side
		minimap_rect.z_index = 15
	minimap_rect.custom_minimum_size = Vector2(side, side)
	if minimap_paper:
		minimap_paper.anchor_left = minimap_rect.anchor_left
		minimap_paper.anchor_right = minimap_rect.anchor_right
		minimap_paper.anchor_top = minimap_rect.anchor_top
		minimap_paper.anchor_bottom = minimap_rect.anchor_bottom
		minimap_paper.offset_left = minimap_rect.offset_left
		minimap_paper.offset_right = minimap_rect.offset_right
		minimap_paper.offset_top = minimap_rect.offset_top
		minimap_paper.offset_bottom = minimap_rect.offset_bottom
		minimap_paper.custom_minimum_size = Vector2(side, side)
		## Legacy paper (should be null); keep below map if somehow present.
		minimap_paper.z_index = minimap_rect.z_index - 1
	if minimap_frame:
		## Outer frame aligned to content + pad; must remain fully inside viewport.
		if not (minimap_frame is TextureRect):
			frame_pad = pad
			outer = side + frame_pad * 2.0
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
	## Hit target covers frame+map so expanded/HUD clicks always toggle (map area + frame).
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
	minimap_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Enforce child order: map → frame → hit (highest). Paper abolished.
	var ui_ord: CanvasLayer = $UI
	if minimap_frame:
		var nodes: Array = [minimap_rect, minimap_frame]
		if minimap_hit:
			nodes.append(minimap_hit)
		if minimap_paper and is_instance_valid(minimap_paper):
			nodes.insert(0, minimap_paper)
		var indices: Array = []
		for n in nodes:
			indices.append(n.get_index())
		indices.sort()
		for i in range(nodes.size()):
			ui_ord.move_child(nodes[i], indices[i])


func _place_dragon() -> void:
	dragon_row = Data.SPAWN_ROW
	dragon_col = Data.SPAWN_COL
	var tex: Texture2D = Tex.load_texture(Data.DRAGON_SPRITE)
	dragon.texture = tex
	dragon.centered = true
	if tex:
		var target := float(Data.CELL_SIZE) * 0.95
		dragon.scale = Vector2(target / tex.get_width(), target / tex.get_height())
	dragon.z_index = 10
	_sync_dragon_pos()


func _sync_dragon_pos() -> void:
	dragon.position = Data.cell_center_px(dragon_row, dragon_col)
	if camera:
		camera.position = dragon.position


func _setup_camera() -> void:
	camera.position = dragon.position
	camera.zoom = Vector2(CAMERA_ZOOM, CAMERA_ZOOM)
	## Manual 80ms step lerp drives the camera; smoothing would stack lag.
	camera.position_smoothing_enabled = false
	camera.make_current()


func _harden_input_focus() -> void:
	var vp := get_viewport()
	if vp:
		vp.gui_release_focus()
	_focus_released = true
	next_level_button.focus_mode = Control.FOCUS_NONE
	return_button.focus_mode = Control.FOCUS_NONE


func _setup_dpad() -> void:
	var ui: CanvasLayer = $UI
	var existing: Node = ui.get_node_or_null("DPad")
	if existing:
		dpad_root = existing as Control
		for c in dpad_root.get_children():
			c.queue_free()
	else:
		dpad_root = Control.new()
		dpad_root.name = "DPad"
		ui.add_child(dpad_root)
	dpad_root.visible = true
	dpad_root.mouse_filter = Control.MOUSE_FILTER_STOP
	dpad_root.z_index = 20
	_layout_dpad()
	_build_move_stick_and_search()


func _layout_dpad() -> void:
	if dpad_root == null:
		return
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280, 720)
	var stick := clampf(minf(vp.x, vp.y) * 0.22, 140.0, 180.0)
	var search_s := clampf(minf(vp.x, vp.y) * 0.09, 52.0, 72.0)
	var gap := 12.0
	var block_w := stick + gap + search_s
	var block_h := maxf(stick, search_s)
	dpad_root.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	dpad_root.anchor_left = 0.0
	dpad_root.anchor_right = 0.0
	dpad_root.anchor_top = 1.0
	dpad_root.anchor_bottom = 1.0
	dpad_root.offset_left = 16.0
	dpad_root.offset_top = -block_h - 16.0
	dpad_root.offset_right = 16.0 + block_w
	dpad_root.offset_bottom = -16.0
	dpad_root.custom_minimum_size = Vector2(block_w, block_h)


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


## Center/side Search: circular art, no "Search" label; function unchanged.
func _make_search_button() -> TextureButton:
	var b := TextureButton.new()
	b.name = "SearchButton"
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.custom_minimum_size = Vector2(56, 56)
	_apply_dpad_textures(b, DPAD_TEX_CENTER, DPAD_TEX_CENTER_P)
	b.pressed.connect(func() -> void: try_search())
	b.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventScreenTouch:
			var st := ev as InputEventScreenTouch
			if st.pressed:
				try_search()
				b.accept_event()
		elif ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var mb := ev as InputEventMouseButton
			if mb.pressed:
				try_search()
				b.accept_event()
	)
	return b


func _build_move_stick_and_search() -> void:
	while dpad_root.get_child_count() > 0:
		var _c: Node = dpad_root.get_child(0)
		dpad_root.remove_child(_c)
		_c.free()
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		vp = Vector2(1280, 720)
	var stick_s := clampf(minf(vp.x, vp.y) * 0.22, 140.0, 180.0)
	var search_s := clampf(minf(vp.x, vp.y) * 0.09, 52.0, 72.0)
	var gap := 12.0
	move_stick = Control.new()
	move_stick.name = "MoveStick"
	move_stick.focus_mode = Control.FOCUS_NONE
	move_stick.mouse_filter = Control.MOUSE_FILTER_STOP
	move_stick.set_script(load("res://scripts/virtual_joystick.gd"))
	move_stick.position = Vector2.ZERO
	move_stick.size = Vector2(stick_s, stick_s)
	move_stick.custom_minimum_size = Vector2(stick_s, stick_s)
	## Set exports before enter_tree/_ready so visuals use correct radii.
	move_stick.set("stick_radius", stick_s * 0.42)
	move_stick.set("knob_radius", stick_s * 0.18)
	move_stick.set("deadzone", STICK_DEADZONE)
	dpad_root.add_child(move_stick)
	if move_stick.has_signal("stick_changed"):
		move_stick.stick_changed.connect(_on_move_stick_changed)
	var sb := _make_search_button()
	sb.custom_minimum_size = Vector2(search_s, search_s)
	sb.size = Vector2(search_s, search_s)
	sb.position = Vector2(stick_s + gap, (stick_s - search_s) * 0.5)
	sb.pivot_offset = sb.size * 0.5
	_search_button = sb
	dpad_root.add_child(sb)


func _quantize_stick(v: Vector2) -> Vector2i:
	## Nearest cardinal grid step from stick; ZERO inside deadzone. (dc, dr) as Vector2i.x/y? -> return (dc, dr) via x=dc y=dr
	if v.length() < STICK_DEADZONE:
		return Vector2i.ZERO
	if absf(v.x) >= absf(v.y):
		var dc := 1 if v.x > 0.0 else -1
		return Vector2i(dc, 0)
	var dr := 1 if v.y > 0.0 else -1
	return Vector2i(0, dr)


func _on_move_stick_changed(v: Vector2) -> void:
	var q := _quantize_stick(v)
	if q == Vector2i.ZERO:
		if _pad_dr != 0 or _pad_dc != 0:
			_on_pad_up(_pad_dr, _pad_dc)
		return
	var dc := q.x
	var dr := q.y
	if dr != _pad_dr or dc != _pad_dc:
		_on_pad_down(dr, dc)
	else:
		_pad_hold_frames = PAD_HOLD_BUFFER_FRAMES


func _sync_pad_from_stick() -> void:
	## Poll stick each frame so hold keeps direction even if signal missed.
	if move_stick == null or not is_instance_valid(move_stick):
		return
	if not move_stick.has_method("get_value"):
		return
	var v: Vector2 = move_stick.get_value()
	var q := _quantize_stick(v)
	if q == Vector2i.ZERO:
		return
	var dc := q.x
	var dr := q.y
	_pad_dr = dr
	_pad_dc = dc
	_pad_hold_frames = PAD_HOLD_BUFFER_FRAMES


func _on_pad_down(dr: int, dc: int) -> void:
	if won or _is_game_paused():
		return
	_pad_dr = dr
	_pad_dc = dc
	_pad_hold_frames = PAD_HOLD_BUFFER_FRAMES
	if not _is_visual_moving():
		_try_step(dr, dc)


func _on_pad_up(dr: int, dc: int) -> void:
	if _pad_dr == dr and _pad_dc == dc:
		_pad_hold_frames = maxi(_pad_hold_frames, PAD_HOLD_BUFFER_FRAMES)


func _clear_pad_if_buffered() -> void:
	if _pad_hold_frames > 0:
		_pad_hold_frames -= 1
		if _pad_hold_frames <= 0 and not _pad_button_still_held():
			_pad_dr = 0
			_pad_dc = 0


func _pad_button_still_held() -> bool:
	if move_stick != null and is_instance_valid(move_stick) and move_stick.has_method("get_value"):
		var v: Vector2 = move_stick.get_value()
		if v.length() >= STICK_DEADZONE:
			return true
	return false


func _pad_move_dir() -> Vector2i:
	var dr := 0
	var dc := 0
	if _pad_dr != 0 or _pad_dc != 0 or _pad_hold_frames > 0:
		dr = _pad_dr
		dc = _pad_dc
	if dr != 0 and dc != 0:
		dc = 0
	return Vector2i(dc, dr)


func _process(delta: float) -> void:
	if _is_game_paused():
		return
	_anim_t += delta
	_advance_step_visual(delta)
	_update_toast(delta)
	_update_dragon_polish(delta)
	if won:
		return
	_elapsed_sec += delta
	_refresh_rpg_hud(false)
	_sync_pad_from_stick()
	_clear_pad_if_buffered()
	var md := _pad_move_dir()
	var from_stick: bool = md.x != 0 or md.y != 0
	if from_stick:
		_set_stick_visual_emphasis(true)
	else:
		md = _keyboard_move_dir()
		if md.x != 0 or md.y != 0:
			_set_stick_visual_emphasis(false)
	var dr := md.y
	var dc := md.x
	if (dr != 0 or dc != 0) and not _is_visual_moving():
		_try_step(dr, dc)
	if not _is_visual_moving() and camera:
		camera.position = dragon.position


func _update_dragon_polish(delta: float) -> void:
	## Lively flight bob, step jump arc, directional facing flip, subtle tilt, and Search button glow
	_bump_nudge = _bump_nudge.lerp(Vector2.ZERO, minf(1.0, delta * 18.0))
	var bob: float = sin(_anim_t * 4.2) * 2.1
	var step_arc: float = -sin(_vis_t * PI) * 4.2 if _is_visual_moving() else 0.0
	if dragon:
		if facing_dc < 0:
			dragon.flip_h = true
		elif facing_dc > 0:
			dragon.flip_h = false
		var target_rot: float = 0.0
		if _is_visual_moving():
			target_rot = 0.08 * float(facing_dc) if facing_dc != 0 else 0.04 * float(facing_dr)
		dragon.rotation = lerpf(dragon.rotation, target_rot, minf(1.0, delta * 16.0))
		var sx: float = maxf(0.01, absf(dragon.scale.x))
		var sy: float = maxf(0.01, absf(dragon.scale.y))
		dragon.offset = Vector2(_bump_nudge.x / sx, (bob + step_arc + _bump_nudge.y) / sy)
	if _fx and _fx.has_method("set_dragon_state"):
		_fx.call("set_dragon_state", dragon.position, bob + step_arc)
	if _search_button and is_instance_valid(_search_button):
		if _near_statue_key != "" and not won:
			var p: float = 0.5 + 0.5 * sin(_anim_t * 6.0)
			_search_button.modulate = Color(1.0 + p * 0.30, 0.96 + p * 0.22, 0.52 + p * 0.25, 1.0)
			var sc: float = 1.0 + p * 0.09
			_search_button.scale = Vector2(sc, sc)
		else:
			_search_button.modulate = Color(1, 1, 1, 1)
			_search_button.scale = Vector2.ONE


func _keyboard_move_dir() -> Vector2i:
	var dr := 0
	var dc := 0
	if Input.is_action_pressed("move_forward"):
		dr = -1
	elif Input.is_action_pressed("move_back"):
		dr = 1
	if Input.is_action_pressed("move_left"):
		dc = -1
	elif Input.is_action_pressed("move_right"):
		dc = 1
	## No diagonals: if both axes, keep vertical.
	if dr != 0 and dc != 0:
		dc = 0
	return Vector2i(dc, dr)


func _is_visual_moving() -> bool:
	return _vis_t < 1.0


func is_move_tweening() -> bool:
	return _is_visual_moving()


func move_tween_seconds() -> float:
	return STEP_TWEEN_SEC


func _finish_step_visual() -> void:
	_vis_t = 1.0
	_sync_dragon_pos()


func _start_step_visual() -> void:
	_vis_from = dragon.position
	_vis_to = Data.cell_center_px(dragon_row, dragon_col)
	_cam_from = camera.position if camera else _vis_from
	_cam_to = _vis_to
	_vis_t = 0.0
	if _vis_from.is_equal_approx(_vis_to):
		_finish_step_visual()


func _advance_step_visual(delta: float) -> void:
	if not _is_visual_moving():
		return
	_vis_t = minf(1.0, _vis_t + delta / STEP_TWEEN_SEC)
	var k: float = _vis_t
	dragon.position = _vis_from.lerp(_vis_to, k)
	if camera:
		camera.position = _cam_from.lerp(_cam_to, k)


func _set_stick_visual_emphasis(touch_active: bool) -> void:
	if dpad_root == null or not is_instance_valid(dpad_root):
		return
	dpad_root.modulate = Color(1, 1, 1, 1) if touch_active else Color(1, 1, 1, 0.55)
	dpad_root.mouse_filter = Control.MOUSE_FILTER_STOP


func _is_game_paused() -> bool:
	return get_tree() != null and get_tree().paused


func _unhandled_input(event: InputEvent) -> void:
	if won or _is_game_paused():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = int(event.keycode)
		var pk: int = int(event.physical_keycode)
		if k == KEY_SPACE or pk == KEY_SPACE or k == KEY_E or pk == KEY_E:
			try_search()
			get_viewport().set_input_as_handled()
			return
		if k == KEY_M or pk == KEY_M or k == KEY_TAB or pk == KEY_TAB:
			toggle_minimap_mode()
			get_viewport().set_input_as_handled()
			return


func _setup_pause() -> void:
	var PauseScr: GDScript = preload("res://scripts/pause_menu.gd")
	pause_menu = PauseScr.new()
	pause_menu.help_text = PAUSE_HELP
	pause_menu.capture_mouse_on_resume = false
	pause_menu.block_open = func() -> bool: return won
	pause_menu.restart_requested.connect(_on_pause_restart)
	pause_menu.main_menu_requested.connect(_on_return_to_menu)
	add_child(pause_menu)
	if pause_menu.has_method("nudge_top_hud") and _hud_panel:
		pause_menu.nudge_top_hud(_hud_panel)


func get_pause_menu() -> Node:
	return pause_menu


func _on_pause_restart() -> void:
	if get_tree():
		get_tree().paused = false
		get_tree().reload_current_scene()


## Public step API for smoke / input tests (same as internal grid step).
func try_input_step(dr: int, dc: int) -> bool:
	if won or _is_game_paused():
		return false
	return _try_step(dr, dc)


## Smoke / tests: set on-screen pad direction (0,0 clears).
func set_pad_dir(dr: int, dc: int) -> void:
	_pad_dr = dr
	_pad_dc = dc
	if dr == 0 and dc == 0:
		_pad_hold_frames = 0
	else:
		_pad_hold_frames = PAD_HOLD_BUFFER_FRAMES


func _trigger_wall_bump(dr: int, dc: int) -> void:
	facing_dr = dr
	facing_dc = dc
	var now: int = Time.get_ticks_msec()
	if now - _last_bump_ms >= 190:
		_last_bump_ms = now
		_bump_nudge = Vector2(float(dc) * 4.5, float(dr) * 4.5)
		if _sfx and _sfx.has_method("play"):
			_sfx.call("play", "bump", -11.0, 0.08)


func _record_visited_cell(r: int, c: int) -> void:
	var k: String = "%d,%d" % [r, c]
	if _visited_cells.has(k):
		return
	_visited_cells[k] = true
	_visited_points.append(Data.cell_center_px(r, c))
	if _fx and _fx.has_method("set_visited_points"):
		_fx.call("set_visited_points", _visited_points)


func _try_step(dr: int, dc: int) -> bool:
	if won or _is_game_paused() or _is_visual_moving():
		return false
	var nr := dragon_row + dr
	var nc := dragon_col + dc
	if not Data.can_walk(matrix, nr, nc):
		_trigger_wall_bump(dr, dc)
		return false
	var old_pos: Vector2 = Data.cell_center_px(dragon_row, dragon_col)
	dragon_row = nr
	dragon_col = nc
	facing_dr = dr
	facing_dc = dc
	_steps_count += 1
	_record_visited_cell(dragon_row, dragon_col)
	if _fx and _fx.has_method("spawn_step_puff"):
		_fx.call("spawn_step_puff", old_pos, Vector2(float(dc), float(dr)))
	if _sfx and _sfx.has_method("play"):
		_sfx.call("play", "step", -13.5, 0.12)
	_reveal_around_dragon()
	_update_fog_visual()
	_update_minimap()
	_update_nearby_statue_prompt()
	_sync_landmark_visibility()
	_refresh_rpg_hud(true)
	_check_win()
	_start_step_visual()
	return true


## Public Search API: if facing a statue (or orthogonally adjacent to an unsearched one),
## reveal its 13x13 brick as explored. Returns statue key on success, "" otherwise.
func try_search() -> String:
	if won:
		return ""
	var fr := dragon_row + facing_dr
	var fc := dragon_col + facing_dc
	var key := Data.statue_key_at(fr, fc)
	if key == "":
		## Quality-of-life fallback: check any orthogonal adjacent unsearched statue
		var dirs: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]
		for d in dirs:
			var cand: String = Data.statue_key_at(dragon_row + d.y, dragon_col + d.x)
			if cand != "" and not _searched_statues.has(cand):
				key = cand
				facing_dr = d.y
				facing_dc = d.x
				fr = dragon_row + d.y
				fc = dragon_col + d.x
				break
	if key == "":
		print("MAZE2D_SEARCH_MISS face=(%d,%d) cell=(%d,%d)" % [facing_dr, facing_dc, fr, fc])
		return ""
	var already: bool = _searched_statues.has(key)
	_searched_statues[key] = true
	_reveal_statue_brick(key)
	_update_fog_visual()
	_update_minimap()
	_update_nearby_statue_prompt()
	_sync_landmark_visibility()
	_refresh_rpg_hud(true)
	if _fx and _fx.has_method("spawn_statue_wave"):
		_fx.call("spawn_statue_wave", Data.cell_center_px(fr, fc), 235.0)
	if _sfx and _sfx.has_method("play"):
		_sfx.call("play", "statue_awake", -4.5 if not already else -9.0, 0.02)
	var sector: String = str(STATUE_SECTORS.get(key, "MAP"))
	if already:
		_show_toast("%s STATUE ALREADY AWAKENED (%s SECTOR)" % [key.to_upper(), sector], 1.8)
	else:
		_show_toast("%s STATUE AWAKENED - %s SECTOR REVEALED!" % [key.to_upper(), sector], 2.8)
	print("MAZE2D_SEARCH_OK statue=%s brick revealed" % key)
	return key


func _reveal_statue_brick(key: String) -> void:
	if not Data.STATUE_BRICKS.has(key):
		return
	var b: Dictionary = Data.STATUE_BRICKS[key]
	var r0: int = int(b["r0"])
	var r1: int = int(b["r1"])
	var c0: int = int(b["c0"])
	var c1: int = int(b["c1"])
	for r in range(r0, r1 + 1):
		for c in range(c0, c1 + 1):
			if not Data.in_bounds(r, c):
				continue
			var prev: int = int(fog[r][c])
			if prev == FOG_UNKNOWN:
				fog[r][c] = FOG_EXPLORED
				_explored_count += 1
			## VISIBLE stays VISIBLE; EXPLORED stays EXPLORED.


func _chebyshev(r0: int, c0: int, r1: int, c1: int) -> int:
	return maxi(absi(r0 - r1), absi(c0 - c1))


func count_visible() -> int:
	var n := 0
	for r in range(Data.SIZE):
		for c in range(Data.SIZE):
			if int(fog[r][c]) == FOG_VISIBLE:
				n += 1
	return n


func _reveal_around_dragon() -> void:
	for r in range(Data.SIZE):
		for c in range(Data.SIZE):
			if int(fog[r][c]) == FOG_VISIBLE:
				fog[r][c] = FOG_EXPLORED
	for r in range(dragon_row - FOG_RADIUS, dragon_row + FOG_RADIUS + 1):
		for c in range(dragon_col - FOG_RADIUS, dragon_col + FOG_RADIUS + 1):
			if not Data.in_bounds(r, c):
				continue
			if _chebyshev(dragon_row, dragon_col, r, c) > FOG_RADIUS:
				continue
			var prev: int = int(fog[r][c])
			fog[r][c] = FOG_VISIBLE
			if prev == FOG_UNKNOWN:
				_explored_count += 1


func _cell_fog_color(state: int) -> Color:
	match state:
		FOG_VISIBLE:
			return COLOR_FOG_CLEAR
		FOG_EXPLORED:
			return COLOR_FOG_EXPLORED
		_:
			return COLOR_FOG_UNKNOWN


func _update_fog_visual() -> void:
	if _fog_img == null:
		return
	var pad := FOG_EDGE_PAD_PX
	## Edge pad stays solid unknown-black (covers border tree overflow past maze rect).
	for r in range(Data.SIZE):
		for c in range(Data.SIZE):
			var col := _cell_fog_color(int(fog[r][c]))
			var ox := pad + c * Data.CELL_SIZE
			var oy := pad + r * Data.CELL_SIZE
			for y in range(Data.CELL_SIZE):
				for x in range(Data.CELL_SIZE):
					_fog_img.set_pixel(ox + x, oy + y, col)
	## EntranceSeal exception: clear fog over south-of-spawn seal canopies (no black seam).
	## Other borders keep pad coverage for 1.15× overflow.
	_clear_entrance_seal_fog_mask()
	_fog_tex.update(_fog_img)


## Punch clear holes in the south edge pad (and canopy overflow) for EntranceSeal cells only.
func _clear_entrance_seal_fog_mask() -> void:
	if _fog_img == null:
		return
	var pad := FOG_EDGE_PAD_PX
	var cell := Data.CELL_SIZE
	## Half of (1.15−1)×CELL overflow past each cell edge.
	var over := int(ceil(float(cell) * 0.075))
	var img_w := _fog_img.get_width()
	var img_h := _fog_img.get_height()
	## Maze south edge in fog-image coords (start of bottom pad).
	var maze_south := pad + Data.SIZE * cell
	for seal_cell in ENTRANCE_SEAL_CELLS:
		var c: int = int(seal_cell.y)
		var ox0 := clampi(pad + c * cell - over, 0, img_w)
		var ox1 := clampi(pad + (c + 1) * cell + over, 0, img_w)
		## Include slight north bleed into last maze row so canopy meets visible grass with no seam.
		var oy0 := clampi(maze_south - over, 0, img_h)
		var oy1 := img_h
		for y in range(oy0, oy1):
			for x in range(ox0, ox1):
				_fog_img.set_pixel(x, y, COLOR_FOG_CLEAR)


func fog_edge_pad_px() -> int:
	return FOG_EDGE_PAD_PX


func fog_mask_covers_tree_overflow() -> bool:
	## Pad must cover half of (1.15−1)×CELL ≈ 0.075×CELL on each side.
	return FOG_EDGE_PAD_PX * 2 >= int(ceil(float(Data.CELL_SIZE) * 0.15))


func _fortress_explored() -> bool:
	for r in range(Data.FORTRESS_ROW0, Data.FORTRESS_ROW1 + 1):
		for c in range(Data.FORTRESS_COL0, Data.FORTRESS_COL1 + 1):
			if int(fog[r][c]) != FOG_UNKNOWN:
				return true
	return false


func _sync_landmark_visibility() -> void:
	var fx_statues: Array = []
	for child in landmarks_layer.get_children():
		if not child.has_meta("lm_row"):
			continue
		var r: int = int(child.get_meta("lm_row"))
		var c: int = int(child.get_meta("lm_col"))
		var vis: bool = int(fog[r][c]) != FOG_UNKNOWN
		child.visible = vis
		var key: String = child.name.replace("LM_", "")
		var searched: bool = _searched_statues.has(key)
		if child is Sprite2D:
			(child as Sprite2D).modulate = Color(0.86, 1.0, 0.92, 1.0) if searched else Color(1.0, 1.0, 1.0, 1.0)
		fx_statues.append({
			"pos": Data.cell_center_px(r, c),
			"visible": vis,
			"searched": searched,
			"near": (key == _near_statue_key),
		})
	if _fx and _fx.has_method("set_statues"):
		_fx.call("set_statues", fx_statues)
	fortress_sprite.visible = _fortress_explored() or won


func _minimap_cell_color(r: int, c: int) -> Color:
	var state: int = int(fog[r][c])
	if state == FOG_UNKNOWN:
		return COLOR_MINI_UNKNOWN
	var is_wall := int(matrix[r][c]) == 1 and not Data.is_fortress_cell(r, c)
	## Statues show as path color on minimap (not wall), plus landmark mark later.
	if Data.is_statue_cell(r, c):
		is_wall = false
	return COLOR_MINI_WALL if is_wall else COLOR_MINI_PATH


## Floor fill is never solid COLOR_WALL. Statues/path = path green; trees = grass under sprite.
## Returns true only for legacy "would have been wall fill" — now always false for statues;
## tree cells also return false (grass, not solid wall block).
func cell_visual_is_wall_color(row: int, col: int) -> bool:
	if not Data.in_bounds(row, col):
		return false
	## Forest patch: no cell uses solid COLOR_WALL fill anymore.
	return false


func is_tree_cell(row: int, col: int) -> bool:
	if not Data.in_bounds(row, col):
		return false
	return (
		int(matrix[row][col]) == 1
		and not Data.is_fortress_cell(row, col)
		and not Data.is_statue_cell(row, col)
	)


func _update_minimap() -> void:
	if _minimap_img == null:
		return
	## Content always full 30x30 (explored / visible / unknown rules unchanged).
	for r in range(Data.SIZE):
		for c in range(Data.SIZE):
			_minimap_img.set_pixel(c, r, _minimap_cell_color(r, c))
	## Fortress marker if explored
	if _fortress_explored():
		var fr := (Data.FORTRESS_ROW0 + Data.FORTRESS_ROW1) / 2
		var fc := (Data.FORTRESS_COL0 + Data.FORTRESS_COL1) / 2
		_paint_minimap_world(fr, fc, COLOR_MINI_FORTRESS)
		_paint_minimap_world(fr, fc - 1, COLOR_MINI_FORTRESS)
		_paint_minimap_world(fr, fc + 1, COLOR_MINI_FORTRESS)
		_paint_minimap_world(fr - 1, fc, COLOR_MINI_FORTRESS)
		_paint_minimap_world(fr + 1, fc, COLOR_MINI_FORTRESS)
	for key in Data.LANDMARKS:
		var info: Dictionary = Data.LANDMARKS[key]
		var lr: int = int(info["row"])
		var lc: int = int(info["col"])
		if Data.in_bounds(lr, lc) and int(fog[lr][lc]) != FOG_UNKNOWN:
			var lcol: Color = COLOR_MINI_LANDMARK_SEARCHED if _searched_statues.has(str(key)) else COLOR_MINI_LANDMARK
			_paint_minimap_world(lr, lc, lcol)
	_paint_minimap_world(dragon_row, dragon_col, COLOR_MINI_DRAGON)
	_minimap_tex.update(_minimap_img)


func _paint_minimap_world(world_r: int, world_c: int, col: Color) -> void:
	if world_c < 0 or world_r < 0 or world_c >= Data.SIZE or world_r >= Data.SIZE:
		return
	_minimap_img.set_pixel(world_c, world_r, col)


func _check_win() -> void:
	if Data.is_fortress_cell(dragon_row, dragon_col):
		_trigger_win()


func _setup_win_buttons() -> void:
	if not return_button.pressed.is_connected(_on_return_to_menu):
		return_button.pressed.connect(_on_return_to_menu)
	if not next_level_button.pressed.is_connected(_on_next_level):
		next_level_button.pressed.connect(_on_next_level)
	if _replay_button and not _replay_button.pressed.is_connected(_on_replay_stage):
		_replay_button.pressed.connect(_on_replay_stage)
	if has_next_level:
		next_level_button.visible = true
		next_level_button.disabled = false
		if _replay_button:
			_replay_button.offset_left = 8.0
			_replay_button.offset_right = 200.0
	else:
		next_level_button.visible = false
		next_level_button.disabled = true
		if _replay_button:
			_replay_button.offset_left = -200.0
			_replay_button.offset_right = 200.0


func _on_return_to_menu() -> void:
	print("MAZE2D_RETURN_MAIN_MENU")
	if get_tree():
		get_tree().paused = false
	Data.select_level(1)  # reset default for next direct launch
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_next_level() -> void:
	if not has_next_level:
		return
	var nid: int = Data.next_level_id()
	print("MAZE2D_NEXT_LEVEL -> %d" % nid)
	Data.select_level(nid)
	get_tree().change_scene_to_file(Data.MAZE_SCENE)


func _on_replay_stage() -> void:
	if get_tree():
		get_tree().paused = false
		get_tree().reload_current_scene()


func _trigger_win() -> void:
	if won:
		return
	won = true
	_pad_dr = 0
	_pad_dc = 0
	_pad_hold_frames = 0
	if dpad_root:
		dpad_root.visible = false
	if _statue_prompt_panel:
		_statue_prompt_panel.visible = false
	if _toast_panel:
		_toast_panel.visible = false
	_finish_step_visual()
	if pause_menu and pause_menu.has_method("set_enabled"):
		pause_menu.set_enabled(false)

	## Snapshot exploration stats BEFORE revealing the full map for victory
	var explored_pct: int = clampi(int(round(float(count_explored_or_visible()) * 100.0 / float(Data.SIZE * Data.SIZE))), 1, 100)
	var statues_found: int = _searched_statues.size()
	var prev_best: float = Prog.get_best_time("maze", Data.level_id)
	var is_new_best: bool = (prev_best < 0.0 or _elapsed_sec < prev_best)
	Prog.record_clear("maze", Data.level_id, _elapsed_sec)
	var best_after: float = Prog.get_best_time("maze", Data.level_id)

	## Compute 1-3 Classic RPG Golden Stars
	var stars_earned: int = 1
	if _elapsed_sec <= 95.0 or statues_found >= 2 or explored_pct >= 45:
		stars_earned = 2
	if (_elapsed_sec <= 65.0 and statues_found >= 1) or (statues_found >= 3) or (_elapsed_sec <= 45.0):
		stars_earned = 3

	if _sfx and _sfx.has_method("play"):
		_sfx.call("play", "victory", -4.0, 0.0)

	var disp: int = Data.display_level_number()
	win_panel.visible = true
	win_label.visible = true
	win_label.text = "STAGE %02d CLEARED!" % disp
	for i in range(_win_stars.size()):
		var st_icon: TextureRect = _win_stars[i]
		if st_icon:
			st_icon.modulate = Color(1.0, 1.0, 1.0, 1.0) if i < stars_earned else Color(0.26, 0.28, 0.36, 0.42)
	if _win_best_lbl:
		if is_new_best:
			_win_best_lbl.text = "%s  |  NEW BEST TIME: %s!" % [_stage_title(disp).to_upper(), Prog.format_time(_elapsed_sec)]
			_win_best_lbl.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
		else:
			_win_best_lbl.text = "%s  |  Personal Best: %s" % [_stage_title(disp).to_upper(), Prog.format_time(best_after)]
			_win_best_lbl.add_theme_color_override("font_color", COL_GOLD_SOFT)
	if _win_stats_lbl:
		_win_stats_lbl.text = "TIME %s   |   STEPS %d   |   EXPLORED %d%%   |   STATUES %d / 4" % [
			Prog.format_time(_elapsed_sec), _steps_count, explored_pct, statues_found
		]
	_setup_win_buttons()
	next_level_button.focus_mode = Control.FOCUS_ALL
	return_button.focus_mode = Control.FOCUS_ALL
	_reveal_all()
	_update_fog_visual()
	_update_minimap()
	_sync_landmark_visibility()
	print("MAZE2D_WIN at (%d,%d) time=%.1fs steps=%d stars=%d" % [dragon_row, dragon_col, _elapsed_sec, _steps_count, stars_earned])


## --- Classic RPG Styling, Top HUD, Statue Prompt, Toast & Victory Card ---
func _stage_title(display_num: int) -> String:
	var idx: int = clampi(display_num - 1, 0, STAGE_NAMES.size() - 1)
	return STAGE_NAMES[idx]


func _make_rpg_style(bg: Color, border: Color, border_w: int = 2, radius: int = 10, pad_x: int = 12, pad_y: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(0, 0, 0, 0.42)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 2)
	return sb


func _style_rpg_button(btn: Button, bg: Color, hover: Color, border: Color, font_col: Color = COL_IVORY, radius: int = 10, border_w: int = 2) -> void:
	if btn == null:
		return
	btn.add_theme_stylebox_override("normal", _make_rpg_style(bg, border, border_w, radius, 12, 6))
	btn.add_theme_stylebox_override("hover", _make_rpg_style(hover, COL_GOLD_BRIGHT, border_w, radius, 12, 6))
	btn.add_theme_stylebox_override("pressed", _make_rpg_style(COL_NAVY_PRESS, COL_GOLD, border_w, radius, 12, 6))
	btn.add_theme_stylebox_override("focus", _make_rpg_style(hover, COL_GOLD_BRIGHT, border_w, radius, 12, 6))
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col if font_col.r < 0.2 else COL_GOLD_BRIGHT)
	btn.add_theme_color_override("font_pressed_color", font_col)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _add_inner_gold_hairline(parent: Control) -> void:
	var inner := Panel.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 4.0
	inner.offset_top = 4.0
	inner.offset_right = -4.0
	inner.offset_bottom = -4.0
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color(COL_GOLD_BRIGHT.r, COL_GOLD_BRIGHT.g, COL_GOLD_BRIGHT.b, 0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	inner.add_theme_stylebox_override("panel", sb)
	parent.add_child(inner)


func _setup_rpg_hud() -> void:
	var ui: CanvasLayer = $UI
	## Royal Navy & Gold Top HUD Plaque (cleanly right of Pause button, well left of Minimap)
	_hud_panel = Panel.new()
	_hud_panel.name = "RpgHudPanel"
	_hud_panel.anchor_left = 0.0
	_hud_panel.anchor_right = 0.0
	_hud_panel.anchor_top = 0.0
	_hud_panel.anchor_bottom = 0.0
	_hud_panel.offset_left = 116.0
	_hud_panel.offset_top = 10.0
	_hud_panel.offset_right = 566.0
	_hud_panel.offset_bottom = 66.0
	_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_panel.z_index = 14
	_hud_panel.add_theme_stylebox_override("panel", _make_rpg_style(COL_NAVY_DARK, COL_GOLD, 2, 10, 0, 0))
	ui.add_child(_hud_panel)
	_add_inner_gold_hairline(_hud_panel)

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 12.0
	hbox.offset_right = -12.0
	hbox.offset_top = 6.0
	hbox.offset_bottom = -6.0
	hbox.add_theme_constant_override("separation", 10)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_panel.add_child(hbox)

	var crest_tex: Texture2D = Tex.load_texture(RPG_ICON_MAZE) if Tex.file_ok(RPG_ICON_MAZE) else null
	if crest_tex:
		var cw := CenterContainer.new()
		cw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ci := TextureRect.new()
		ci.texture = crest_tex
		ci.custom_minimum_size = Vector2(30, 30)
		ci.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ci.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ci.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cw.add_child(ci)
		hbox.add_child(cw)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(vb)

	var disp: int = Data.display_level_number()
	var biome: Dictionary = BIOMES[_biome_id]
	_hud_title_lbl = Label.new()
	_hud_title_lbl.text = "STAGE %02d: %s  |  %s" % [disp, _stage_title(disp).to_upper(), str(biome["name"])]
	_hud_title_lbl.add_theme_font_size_override("font_size", 13)
	_hud_title_lbl.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	_hud_title_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.10))
	_hud_title_lbl.add_theme_constant_override("outline_size", 3)
	_hud_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_hud_title_lbl)

	_hud_stats_lbl = Label.new()
	_hud_stats_lbl.add_theme_font_size_override("font_size", 12)
	_hud_stats_lbl.add_theme_color_override("font_color", COL_IVORY)
	_hud_stats_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.10))
	_hud_stats_lbl.add_theme_constant_override("outline_size", 2)
	_hud_stats_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_hud_stats_lbl)

	## Reposition HintLabel neatly at bottom-right so it never clashes with Pause, HUD, or Joystick
	hint_label.anchor_left = 0.0
	hint_label.anchor_right = 1.0
	hint_label.anchor_top = 1.0
	hint_label.anchor_bottom = 1.0
	hint_label.offset_left = 250.0
	hint_label.offset_right = -18.0
	hint_label.offset_top = -30.0
	hint_label.offset_bottom = -8.0
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_label.add_theme_font_size_override("font_size", 13)
	hint_label.add_theme_color_override("font_color", Color(0.92, 0.90, 0.80, 0.88))
	hint_label.text = HINT_TEXT
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Floating Statue Proximity Prompt Pill (bottom-center, visible when next to unsearched statue)
	_statue_prompt_panel = Panel.new()
	_statue_prompt_panel.name = "StatuePromptPanel"
	_statue_prompt_panel.anchor_left = 0.5
	_statue_prompt_panel.anchor_right = 0.5
	_statue_prompt_panel.anchor_top = 1.0
	_statue_prompt_panel.anchor_bottom = 1.0
	_statue_prompt_panel.offset_left = -210.0
	_statue_prompt_panel.offset_right = 210.0
	_statue_prompt_panel.offset_top = -82.0
	_statue_prompt_panel.offset_bottom = -42.0
	_statue_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_statue_prompt_panel.z_index = 18
	_statue_prompt_panel.visible = false
	_statue_prompt_panel.add_theme_stylebox_override("panel", _make_rpg_style(Color(0.08, 0.16, 0.30, 0.95), COL_GOLD_BRIGHT, 2, 16, 0, 0))
	ui.add_child(_statue_prompt_panel)

	_statue_prompt_lbl = Label.new()
	_statue_prompt_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_statue_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_statue_prompt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_statue_prompt_lbl.add_theme_font_size_override("font_size", 14)
	_statue_prompt_lbl.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	_statue_prompt_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.10))
	_statue_prompt_lbl.add_theme_constant_override("outline_size", 3)
	_statue_prompt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_statue_prompt_panel.add_child(_statue_prompt_lbl)

	## Floating Toast Banner (top-center, for statue awakenings)
	_toast_panel = Panel.new()
	_toast_panel.name = "MazeToastPanel"
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 0.0
	_toast_panel.anchor_bottom = 0.0
	_toast_panel.offset_left = -240.0
	_toast_panel.offset_right = 240.0
	_toast_panel.offset_top = 76.0
	_toast_panel.offset_bottom = 116.0
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.z_index = 25
	_toast_panel.visible = false
	_toast_panel.add_theme_stylebox_override("panel", _make_rpg_style(COL_NAVY_DARK, COL_GOLD_BRIGHT, 2, 12, 0, 0))
	ui.add_child(_toast_panel)

	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 15)
	_toast_lbl.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	_toast_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.10))
	_toast_lbl.add_theme_constant_override("outline_size", 3)
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(_toast_lbl)


func _refresh_rpg_hud(force: bool) -> void:
	if _hud_stats_lbl == null:
		return
	var sec_i: int = int(_elapsed_sec)
	if not force and sec_i == _last_hud_sec:
		return
	_last_hud_sec = sec_i
	var pct: int = clampi(int(round(float(count_explored_or_visible()) * 100.0 / float(Data.SIZE * Data.SIZE))), 1, 100)
	_hud_stats_lbl.text = "TIME %s  |  STEPS %d  |  EXPLORED %d%%  |  STATUES %d/4" % [
		Prog.format_time(_elapsed_sec), _steps_count, pct, _searched_statues.size()
	]


func _update_nearby_statue_prompt() -> void:
	var found: String = ""
	if not won:
		var dirs: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]
		for d in dirs:
			var cand: String = Data.statue_key_at(dragon_row + d.y, dragon_col + d.x)
			if cand != "" and not _searched_statues.has(cand):
				found = cand
				break
	_near_statue_key = found
	if found != "" and not _hinted_statues.has(found):
		_hinted_statues[found] = true
		if _sfx and _sfx.has_method("play"):
			_sfx.call("play", "statue_hint", -7.5, 0.04)
	if _statue_prompt_panel and _statue_prompt_lbl:
		if found != "":
			_statue_prompt_lbl.text = "Press SPACE / Tap Search to awaken %s STATUE!" % found.to_upper()
			_statue_prompt_panel.visible = true
		else:
			_statue_prompt_panel.visible = false


func _show_toast(msg: String, duration: float = 2.4) -> void:
	if _toast_panel == null or _toast_lbl == null:
		return
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	_toast_timer = duration


func _update_toast(delta: float) -> void:
	if _toast_panel == null or not _toast_panel.visible:
		return
	_toast_timer -= delta
	if _toast_timer <= 0.0:
		_toast_panel.visible = false
	elif _toast_timer < 0.45:
		_toast_panel.modulate.a = clampf(_toast_timer / 0.45, 0.0, 1.0)


func _setup_rpg_win_panel() -> void:
	if win_panel == null or _win_card != null:
		return
	var dim: ColorRect = win_panel.get_node_or_null("Dim") as ColorRect
	if dim:
		dim.color = Color(0.02, 0.05, 0.12, 0.68)

	_win_card = Panel.new()
	_win_card.name = "WinCard"
	_win_card.anchor_left = 0.5
	_win_card.anchor_right = 0.5
	_win_card.anchor_top = 0.5
	_win_card.anchor_bottom = 0.5
	_win_card.offset_left = -256.0
	_win_card.offset_right = 256.0
	_win_card.offset_top = -182.0
	_win_card.offset_bottom = 182.0
	_win_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win_card.add_theme_stylebox_override("panel", _make_rpg_style(COL_NAVY_DARK, COL_GOLD, 3, 14, 0, 0))
	win_panel.add_child(_win_card)
	win_panel.move_child(_win_card, 1)
	_add_inner_gold_hairline(_win_card)

	## Position existing WinLabel cleanly at top of WinCard (preserves exact scene path UI/WinPanel/WinLabel)
	win_label.anchor_left = 0.5
	win_label.anchor_right = 0.5
	win_label.anchor_top = 0.5
	win_label.anchor_bottom = 0.5
	win_label.offset_left = -236.0
	win_label.offset_right = 236.0
	win_label.offset_top = -164.0
	win_label.offset_bottom = -114.0
	win_label.add_theme_font_size_override("font_size", 32)
	win_label.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	win_label.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.10))
	win_label.add_theme_constant_override("outline_size", 6)

	## 3 Sculpted Golden Star Icons inside WinCard
	var star_row := HBoxContainer.new()
	star_row.name = "StarsRow"
	star_row.anchor_left = 0.0
	star_row.anchor_right = 1.0
	star_row.anchor_top = 0.0
	star_row.anchor_bottom = 0.0
	star_row.offset_top = 74.0
	star_row.offset_bottom = 128.0
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 16)
	star_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win_card.add_child(star_row)
	_win_stars.clear()
	var star_tex: Texture2D = Tex.load_texture(QUEST_STAR_TEX) if Tex.file_ok(QUEST_STAR_TEX) else null
	for i in range(3):
		var st := TextureRect.new()
		st.texture = star_tex
		st.custom_minimum_size = Vector2(46, 46)
		st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star_row.add_child(st)
		_win_stars.append(st)

	_win_best_lbl = Label.new()
	_win_best_lbl.anchor_left = 0.0
	_win_best_lbl.anchor_right = 1.0
	_win_best_lbl.offset_left = 18.0
	_win_best_lbl.offset_right = -18.0
	_win_best_lbl.offset_top = 138.0
	_win_best_lbl.offset_bottom = 168.0
	_win_best_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_win_best_lbl.add_theme_font_size_override("font_size", 16)
	_win_best_lbl.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	_win_best_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win_card.add_child(_win_best_lbl)

	_win_stats_lbl = Label.new()
	_win_stats_lbl.anchor_left = 0.0
	_win_stats_lbl.anchor_right = 1.0
	_win_stats_lbl.offset_left = 18.0
	_win_stats_lbl.offset_right = -18.0
	_win_stats_lbl.offset_top = 172.0
	_win_stats_lbl.offset_bottom = 204.0
	_win_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_win_stats_lbl.add_theme_font_size_override("font_size", 14)
	_win_stats_lbl.add_theme_color_override("font_color", COL_IVORY)
	_win_stats_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_win_card.add_child(_win_stats_lbl)

	## Style existing NextLevelButton & ReturnButton + add ReplayButton
	next_level_button.text = "NEXT STAGE >"
	next_level_button.offset_left = -200.0
	next_level_button.offset_right = -8.0
	next_level_button.offset_top = 48.0
	next_level_button.offset_bottom = 96.0
	next_level_button.add_theme_font_size_override("font_size", 18)
	_style_rpg_button(next_level_button, Color(0.80, 0.58, 0.16, 1.0), Color(0.95, 0.72, 0.22, 1.0), COL_GOLD_BRIGHT, Color(0.06, 0.08, 0.12), 10, 3)

	_replay_button = Button.new()
	_replay_button.name = "ReplayButton"
	_replay_button.text = "REPLAY"
	_replay_button.anchor_left = 0.5
	_replay_button.anchor_right = 0.5
	_replay_button.anchor_top = 0.5
	_replay_button.anchor_bottom = 0.5
	_replay_button.offset_left = 8.0
	_replay_button.offset_right = 200.0
	_replay_button.offset_top = 48.0
	_replay_button.offset_bottom = 96.0
	_replay_button.focus_mode = Control.FOCUS_NONE
	_replay_button.add_theme_font_size_override("font_size", 18)
	_style_rpg_button(_replay_button, COL_NAVY_MID, COL_NAVY_HOVER, COL_GOLD, COL_GOLD_SOFT, 10, 2)
	win_panel.add_child(_replay_button)

	return_button.text = "MAIN MENU"
	return_button.offset_left = -200.0
	return_button.offset_right = 200.0
	return_button.offset_top = 108.0
	return_button.offset_bottom = 152.0
	return_button.add_theme_font_size_override("font_size", 17)
	_style_rpg_button(return_button, COL_NAVY_MID, COL_NAVY_HOVER, COL_GOLD, COL_IVORY, 10, 2)


func _reveal_all() -> void:
	for r in range(Data.SIZE):
		for c in range(Data.SIZE):
			if int(fog[r][c]) == FOG_UNKNOWN:
				_explored_count += 1
			fog[r][c] = FOG_VISIBLE


## API for smoke / external: teleport if walkable (or force for fortress tests)
func debug_set_cell(row: int, col: int, force: bool = false) -> bool:
	if force or Data.can_walk(matrix, row, col):
		dragon_row = row
		dragon_col = col
		_finish_step_visual()
		_reveal_around_dragon()
		_update_fog_visual()
		_update_minimap()
		_sync_landmark_visibility()
		_check_win()
		return true
	return false


## Smoke helper: set facing without moving.
func debug_set_facing(dr: int, dc: int) -> void:
	facing_dr = dr
	facing_dc = dc


func get_dragon_cell() -> Vector2i:
	return Vector2i(dragon_col, dragon_row)


func get_dragon_row_col() -> Array:
	return [dragon_row, dragon_col]


func get_fog_state(row: int, col: int) -> int:
	if not Data.in_bounds(row, col) or fog.is_empty():
		return FOG_UNKNOWN
	return int(fog[row][col])


func count_explored_or_visible() -> int:
	var n := 0
	for r in range(Data.SIZE):
		for c in range(Data.SIZE):
			if int(fog[r][c]) != FOG_UNKNOWN:
				n += 1
	return n


func get_explored_count() -> int:
	return count_explored_or_visible()


func focus_hardened() -> bool:
	return _focus_released and next_level_button.focus_mode == Control.FOCUS_NONE and return_button.focus_mode == Control.FOCUS_NONE


func has_dpad() -> bool:
	## Legacy name: move controls root (virtual joystick + Search).
	return dpad_root != null and is_instance_valid(dpad_root) and dpad_root.name == "DPad"


func has_move_stick() -> bool:
	if not has_dpad():
		return false
	var ms: Node = dpad_root.get_node_or_null("MoveStick")
	return ms != null and ms.has_method("get_value")


func dpad_uses_texture_buttons() -> bool:
	## V2: Search is TextureButton; move is virtual joystick (not 4 arrows).
	if not has_dpad() or not has_move_stick():
		return false
	var sb: Node = dpad_root.get_node_or_null("SearchButton")
	if sb == null or not (sb is TextureButton):
		return false
	return (sb as TextureButton).texture_normal != null


func dpad_has_no_text_labels() -> bool:
	## No U/D/L/R/Search text labels on any Button child.
	if not has_dpad():
		return false
	for c in dpad_root.get_children():
		if c is Button and not (c is TextureButton):
			var b := c as Button
			if b.text in ["U", "D", "L", "R", "Search"]:
				return false
			return false
		if c is Button and (c as Button).text in ["U", "D", "L", "R", "Search"]:
			return false
	return has_move_stick() and has_search_button()


func has_search_button() -> bool:
	if dpad_root == null:
		return false
	return dpad_root.get_node_or_null("SearchButton") != null


func minimap_frame_content_frac() -> float:
	## Fraction of outer frame that is usable map area (hole minus safe inset).
	var usable := MINIMAP_FRAME_ART_SIZE - 2.0 * (MINIMAP_FRAME_HOLE_INSET + MINIMAP_FRAME_SAFE_INSET)
	return usable / MINIMAP_FRAME_ART_SIZE


func _minimap_frame_pad_for_content(content_side: float) -> float:
	## Outer = content / content_frac; pad is half the border band in screen px.
	var frac := minimap_frame_content_frac()
	if frac <= 0.01:
		return content_side * 0.20
	var outer := content_side / frac
	return (outer - content_side) * 0.5


func minimap_content_side_px() -> float:
	return minimap_rect.custom_minimum_size.x if minimap_rect else 0.0


func minimap_frame_outer_side_px() -> float:
	if minimap_frame == null or not is_instance_valid(minimap_frame):
		return 0.0
	return minimap_frame.custom_minimum_size.x


func minimap_frame_pad_px() -> float:
	return _minimap_frame_pad_for_content(minimap_content_side_px())


## True when the 30×30 content rect sits fully inside the frame's hollow (+ safe inset), both modes.
func minimap_content_inside_frame_hole() -> bool:
	if minimap_rect == null or minimap_frame == null:
		return false
	if not is_instance_valid(minimap_rect) or not is_instance_valid(minimap_frame):
		return false
	var content_side := minimap_content_side_px()
	var outer := minimap_frame_outer_side_px()
	if content_side <= 0.0 or outer <= 0.0:
		return false
	## Hole (raw art) as fraction of outer; content must be ≤ usable (hole − safe).
	var hole_frac := (MINIMAP_FRAME_ART_SIZE - 2.0 * MINIMAP_FRAME_HOLE_INSET) / MINIMAP_FRAME_ART_SIZE
	var hole_side := outer * hole_frac
	var safe_band := outer * (MINIMAP_FRAME_SAFE_INSET / MINIMAP_FRAME_ART_SIZE)
	var usable := hole_side - 2.0 * safe_band
	## Content must fit in usable; allow 0.5px float slack.
	if content_side > usable + 0.5:
		return false
	## Pad must be large enough that content starts at/inside the safe hole edge.
	var pad := (outer - content_side) * 0.5
	var hole_inset_px := outer * (MINIMAP_FRAME_HOLE_INSET / MINIMAP_FRAME_ART_SIZE)
	## Content outer edge relative to frame: pad; must be >= hole_inset + safe.
	if pad + 0.5 < hole_inset_px + safe_band:
		return false
	## Top row (row 0) clearance: same as pad vs top metal — symmetric art, one check covers all sides.
	return true



## True when outer metal frame rect is fully inside the viewport (all four sides, esp. right).
func minimap_frame_fully_on_screen(slack: float = 0.5) -> bool:
	if minimap_frame == null or not is_instance_valid(minimap_frame):
		return false
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return false
	## Force layout sync for Control rects under CanvasLayer.
	var r: Rect2 = minimap_frame.get_global_rect()
	if r.size.x <= 1.0 or r.size.y <= 1.0:
		## Fallback from offsets when global rect not ready.
		var outer := minimap_frame_outer_side_px()
		if outer <= 0.0:
			return false
		if _minimap_expanded:
			var left := minimap_frame.offset_left
			var top := minimap_frame.offset_top
			r = Rect2(left, top, outer, outer)
		else:
			## Anchored top-right: offset_right is distance from right edge (negative = inset).
			var right_inset := -minimap_frame.offset_right
			var left2 := vp.x - right_inset - outer
			var top2 := minimap_frame.offset_top
			r = Rect2(left2, top2, outer, outer)
	if r.position.x < -slack:
		return false
	if r.position.y < -slack:
		return false
	if r.position.x + r.size.x > vp.x + slack:
		return false
	if r.position.y + r.size.y > vp.y + slack:
		return false
	return true


func has_minimap_frame() -> bool:
	return minimap_frame != null and is_instance_valid(minimap_frame)


func has_minimap_frame_art() -> bool:
	## True when ui_minimap_frame.png is on disk.
	return Tex.file_ok(_frame_path_for_mode())


func uses_frame_texture() -> bool:
	return has_minimap_frame() and (minimap_frame is TextureRect) and has_minimap_frame_art()


## Deprecated name — now means medieval frame TextureRect (not parchment).
func uses_parchment_frame() -> bool:
	return uses_frame_texture()


func get_camera_zoom() -> float:
	return camera.zoom.x if camera else 0.0


func minimap_unknown_color() -> Color:
	return COLOR_MINI_UNKNOWN


## Spec: unknown is solid black; parchment underlay abolished → always false.
func minimap_unknown_shows_parchment() -> bool:
	return false


func has_minimap_paper() -> bool:
	return minimap_paper != null and is_instance_valid(minimap_paper)


func uses_parchment_paper_texture() -> bool:
	## Abolished as formal underlay.
	return false


func world_clear_color() -> Color:
	return COLOR_WORLD_CLEAR


func has_minimap_hit() -> bool:
	return minimap_hit != null and is_instance_valid(minimap_hit)


## Smoke / tests: fire one press through the same gui_input path as a real click.
func simulate_minimap_click() -> void:
	var ev := InputEventMouseButton.new()
	ev.pressed = true
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = Vector2.ZERO
	_on_minimap_gui_input(ev)
