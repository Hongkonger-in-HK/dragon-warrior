extends Control
## Dragon Warrior - Classic 16-Bit RPG Front Page & Kingdom Quest Trail Level Selection.
## Cover art: res://assets/2d/cover_classic_rpg.png (Royal Navy, Burnished Gold & Emerald theme).
## Modes: Maze (30 levels) | Deathmatch (20 levels) | Doom 3D (20 levels).

const COVER_PATH := "res://assets/2d/cover_classic_rpg.png"
const COVER_FALLBACK := "res://assets/2d/cover_dragon_warrior.png"
const QUEST_BG_PATH := "res://assets/2d/quest_trail_bg.png"
const QUEST_NODE_TEX := "res://assets/2d/quest_node_medallion.png"
const QUEST_NODE_SEL_TEX := "res://assets/2d/quest_node_selected.png"
const QUEST_STAR_TEX := "res://assets/2d/quest_star.png"
const UI_BTN_MAZE := "res://assets/2d/ui_btn_maze.png"
const UI_BTN_MAZE_PRESSED := "res://assets/2d/ui_btn_maze_pressed.png"
const UI_BTN_DEATHMATCH := "res://assets/2d/ui_btn_deathmatch.png"
const UI_BTN_DEATHMATCH_PRESSED := "res://assets/2d/ui_btn_deathmatch_pressed.png"
const UI_BTN_DOOM := "res://assets/2d/ui_btn_doom.png"
const UI_BTN_DOOM_PRESSED := "res://assets/2d/ui_btn_doom_pressed.png"
const RPG_ICON_MAZE := "res://assets/2d/rpg_icon_maze.png"
const RPG_ICON_DM := "res://assets/2d/rpg_icon_dm.png"
const RPG_ICON_DOOM := "res://assets/2d/rpg_icon_doom.png"
const COVER_MAZE_LABEL := "Maze"
const COVER_DEATHMATCH_LABEL := "Deathmatch"
const COVER_DOOM_LABEL := "Doom 3D"
const MAZE_SCENE := "res://scenes/maze_2d/maze_2d.tscn"
const DM_SCENE := "res://scenes/deathmatch/deathmatch.tscn"
const DOOM_SCENE := "res://scenes/doom/doom_trial.tscn"
const Cfg = preload("res://scripts/deathmatch_config.gd")
const DoomCfg = preload("res://scripts/doom_trial_config.gd")
const Prog = preload("res://scripts/game_progress.gd")
const AmbientScr = preload("res://scripts/menu_ambient.gd")
const QuestTrailScr = preload("res://scripts/quest_trail_view.gd")

## Classic RPG Color Palette (Royal Navy, Burnished Gold, Sunlit Emerald)
const COL_NAVY_DARK := Color(0.055, 0.115, 0.235, 0.94)
const COL_NAVY_MID := Color(0.085, 0.175, 0.345, 0.95)
const COL_NAVY_HOVER := Color(0.125, 0.245, 0.455, 0.98)
const COL_NAVY_PRESS := Color(0.045, 0.095, 0.195, 0.98)
const COL_GOLD := Color(0.87, 0.71, 0.30, 1.0)
const COL_GOLD_BRIGHT := Color(1.0, 0.88, 0.44, 1.0)
const COL_GOLD_SOFT := Color(0.98, 0.93, 0.74, 1.0)
const COL_IVORY := Color(0.95, 0.94, 0.88, 1.0)
const COL_EMERALD := Color(0.24, 0.82, 0.50, 1.0)
const COL_CRIMSON := Color(0.88, 0.30, 0.26, 1.0)
const COL_AMBER := Color(1.0, 0.58, 0.16, 1.0)

## Winding Kingdom Quest Trail normalized node coordinates (10 stages per chapter)
const TRAIL_POINTS: Array[Vector2] = [
	Vector2(0.08, 0.76),
	Vector2(0.16, 0.52),
	Vector2(0.24, 0.73),
	Vector2(0.34, 0.48),
	Vector2(0.43, 0.69),
	Vector2(0.53, 0.56),
	Vector2(0.62, 0.36),
	Vector2(0.66, 0.65),
	Vector2(0.75, 0.77),
	Vector2(0.82, 0.48),
]

## Spoiler-free Classic RPG stage names (display numbers 1..30)
const STAGE_NAMES: Array[String] = [
	"Sunlit Hedge Gate", "Emerald Crossing", "Whispering Hedges", "Meadow Labyrinth", "Old Oak Hollow",
	"Brookside Trail", "Mossy Archway", "Ranger's Watch", "Briarstone Pass", "Stone Bridge Outpost",
	"Mist-Bound Causeway", "Silver River Bend", "Sunken Courtyard", "Fogbound Cloister", "Sentinel's Grove",
	"Twilight Hedgerow", "Ironwood Maze", "Watchtower Ruins", "Shadowed Ravine", "Outer Bastion Gate",
	"Highland Approach", "Knight's Gauntlet", "Stormwall Courtyard", "Cragspire Pass", "Royal Garden Vault",
	"Griffin Ramparts", "Sovereign's Keep", "Citadel Labyrinth", "Dragon's Spire", "Throne of the Fortress",
]

const MAZE_REGIONS: Array = [
	{"label": "I. Sunlit Meadows (01-10)", "start": 0, "count": 10, "tint": Color(1.0, 1.0, 1.0, 1.0)},
	{"label": "II. Misty Riverlands (11-20)", "start": 10, "count": 10, "tint": Color(0.96, 0.87, 0.78, 1.0)},
	{"label": "III. Castle Highlands (21-30)", "start": 20, "count": 10, "tint": Color(0.80, 0.86, 1.0, 1.0)},
]

const DM_REGIONS: Array = [
	{"label": "I. Outer Realm (01-10)", "start": 0, "count": 10, "tint": Color(1.0, 1.0, 1.0, 1.0)},
	{"label": "II. Inner Keep (11-20)", "start": 10, "count": 10, "tint": Color(0.88, 0.86, 0.98, 1.0)},
]

const LEVEL_SCENES: Array[String] = [
	"res://scenes/maze_2d/maze_2d.tscn", "res://scenes/maze_2d/maze_2d.tscn",
	"res://scenes/maze_2d/maze_2d.tscn", "res://scenes/maze_2d/maze_2d.tscn",
	"res://scenes/maze_2d/maze_2d.tscn", "res://scenes/maze_2d/maze_2d.tscn",
	"res://scenes/maze_2d/maze_2d.tscn", "res://scenes/maze_2d/maze_2d.tscn",
	"res://scenes/maze_2d/maze_2d.tscn", "res://scenes/maze_2d/maze_2d.tscn",
	"res://scenes/maze_2d/maze_2d.tscn", "res://scenes/maze_2d/maze_2d.tscn",
	"res://scenes/maze_2d/maze_2d.tscn", "res://scenes/maze_2d/maze_2d.tscn",
	"res://scenes/maze_2d/maze_2d.tscn", "res://scenes/maze_2d/maze_2d.tscn",
	"res://scenes/maze_2d/maze_2d.tscn", "res://scenes/maze_2d/maze_2d.tscn",
	"res://scenes/maze_2d/maze_2d.tscn", "res://scenes/maze_2d/maze_2d.tscn",
	"res://scenes/maze_2d/maze_2d.tscn", "res://scenes/maze_2d/maze_2d.tscn",
	"res://scenes/maze_2d/maze_2d.tscn", "res://scenes/maze_2d/maze_2d.tscn",
	"res://scenes/maze_2d/maze_2d.tscn", "res://scenes/maze_2d/maze_2d.tscn",
	"res://scenes/maze_2d/maze_2d.tscn", "res://scenes/maze_2d/maze_2d.tscn",
	"res://scenes/maze_2d/maze_2d.tscn", "res://scenes/maze_2d/maze_2d.tscn",
]

const SCROLL_PAGE := 220.0
const TOUCH_DRAG_THRESH := 10.0
const SCROLLBAR_W := 22.0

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

var _level_buttons: Dictionary = {}
var _dm_level_buttons: Dictionary = {}
var _dm_diff_selected: String = "normal"
var _select_mode: String = "dm"
var _selected_maze_id: int = 1
var _selected_dm_id: int = 6
var _maze_chapter: int = 0
var _dm_chapter: int = 0

var _touch_scroll_active := false
var _touch_dragging := false
var _touch_start_y := 0.0
var _touch_start_scroll := 0
var _mouse_scroll_active := false
var _mouse_dragging := false
var _mouse_start_y := 0.0
var _mouse_start_scroll := 0

var _cover_cards: Dictionary = {}
var _maze_ui: Dictionary = {}
var _dm_ui: Dictionary = {}
var _continue_btn: Button = null
var _sound_btn: Button = null
var _tex_node: Texture2D = null
var _tex_node_sel: Texture2D = null
var _tex_star: Texture2D = null


func _ready() -> void:
	_apply_cover_art()
	_build_cover_atmosphere()
	_build_cover_rpg_cards()
	_layout_cover_buttons()
	_setup_utility_bar()
	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_on_menu_resized):
		vp.size_changed.connect(_on_menu_resized)

	## Wire core signals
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

	## Build Classic RPG Split-View Level Select pages (Maze & DM/Doom)
	_setup_rpg_level_page(level_panel, "maze")
	_setup_rpg_level_page(dm_panel, "dm")
	_build_level_buttons()
	_build_dm_level_buttons()
	_refresh_dm_diff_buttons()
	_refresh_cover_progress()
	_show_cover()
	print("MAIN_MENU_READY classic_rpg=1 levels=%d dm=%d" % [Maze2DData.MENU_ORDER.size(), Cfg.DM_MENU_ORDER.size()])


## --- Classic RPG Styling Helpers ---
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
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	return sb


func _style_rpg_button(btn: Button, bg: Color, hover: Color, border: Color, font_col: Color = COL_IVORY, radius: int = 8, border_w: int = 2) -> void:
	if btn == null:
		return
	btn.add_theme_stylebox_override("normal", _make_rpg_style(bg, border, border_w, radius, 12, 6))
	btn.add_theme_stylebox_override("hover", _make_rpg_style(hover, COL_GOLD_BRIGHT, border_w, radius, 12, 6))
	btn.add_theme_stylebox_override("pressed", _make_rpg_style(COL_NAVY_PRESS, COL_GOLD, border_w, radius, 12, 6))
	btn.add_theme_stylebox_override("focus", _make_rpg_style(hover, COL_GOLD_BRIGHT, border_w, radius, 12, 6))
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", COL_GOLD_BRIGHT)
	btn.add_theme_color_override("font_pressed_color", COL_GOLD)


func _add_rpg_outer_frame(parent: Control) -> void:
	if parent.get_node_or_null("RpgOuterFrame"):
		return
	var frame := Panel.new()
	frame.name = "RpgOuterFrame"
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 8.0
	frame.offset_top = 8.0
	frame.offset_right = -8.0
	frame.offset_bottom = -8.0
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.72)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	frame.add_theme_stylebox_override("panel", sb)
	parent.add_child(frame)


## --- Front Page: Cover Art, Ambient Motes & Ornate RPG Mode Cards ---
func _apply_cover_art() -> void:
	var path := COVER_PATH
	var tex: Texture2D = Maze2DTex.load_texture(path)
	if tex == null:
		path = COVER_FALLBACK
		tex = Maze2DTex.load_texture(path)
	if tex:
		cover_image.texture = tex
		cover_image.visible = true
		cover_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cover_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		cover_bg.visible = false
		if has_node("CoverPanel/GradientTop"):
			$CoverPanel/GradientTop.visible = false
		title_label.visible = false
		print("MAIN_MENU_COVER loaded %s" % path)
		return
	cover_image.texture = null
	cover_image.visible = false
	cover_bg.visible = true
	title_label.visible = true


func _build_cover_atmosphere() -> void:
	## Soft bottom royal-navy scrim so the 3 mode plaques read effortlessly over sunlit grass.
	if cover_panel.get_node_or_null("BottomScrim") == null:
		var scrim := Control.new()
		scrim.name = "BottomScrim"
		scrim.anchor_left = 0.0
		scrim.anchor_right = 1.0
		scrim.anchor_top = 1.0
		scrim.anchor_bottom = 1.0
		scrim.offset_top = -195.0
		scrim.offset_bottom = 0.0
		scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bands := [
			{"top": 0.0, "h": 55.0, "a": 0.14},
			{"top": 55.0, "h": 55.0, "a": 0.34},
			{"top": 110.0, "h": 85.0, "a": 0.58},
		]
		for b in bands:
			var r := ColorRect.new()
			r.anchor_right = 1.0
			r.offset_top = float(b["top"])
			r.offset_bottom = float(b["top"]) + float(b["h"])
			r.color = Color(0.04, 0.09, 0.20, float(b["a"]))
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			scrim.add_child(r)
		cover_panel.add_child(scrim)
		cover_panel.move_child(scrim, cover_image.get_index() + 1)

	## Floating golden firefly / dust motes
	if cover_panel.get_node_or_null("AmbientMotes") == null:
		var motes: Control = AmbientScr.new()
		motes.name = "AmbientMotes"
		cover_panel.add_child(motes)
		cover_panel.move_child(motes, cover_image.get_index() + 2)

	_add_rpg_outer_frame(cover_panel)


func _make_cover_card_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := _make_rpg_style(bg, border, 3, 10, 14, 10)
	sb.content_margin_top = 26
	sb.content_margin_bottom = 10
	return sb


func _build_cover_rpg_cards() -> void:
	## Keep TextureButton textures bound for smoke compatibility, overlaid with Classic RPG plaques.
	var specs := [
		{
			"btn": start_button, "key": "maze", "icon_path": RPG_ICON_MAZE,
			"title": "MAZE", "sub": "30 Top-Down Fog Mazes",
			"accent": COL_EMERALD, "tex": UI_BTN_MAZE, "tex_p": UI_BTN_MAZE_PRESSED,
		},
		{
			"btn": deathmatch_button, "key": "dm", "icon_path": RPG_ICON_DM,
			"title": "DEATHMATCH", "sub": "20 Arena Battles",
			"accent": COL_GOLD_BRIGHT, "tex": UI_BTN_DEATHMATCH, "tex_p": UI_BTN_DEATHMATCH_PRESSED,
		},
		{
			"btn": doom_button, "key": "doom", "icon_path": RPG_ICON_DOOM,
			"title": "DOOM 3D", "sub": "20 First-Person Stages",
			"accent": COL_AMBER, "tex": UI_BTN_DOOM, "tex_p": UI_BTN_DOOM_PRESSED,
		},
	]
	var cap: Label = cover_panel.get_node_or_null("MazeCaption") as Label
	if cap:
		cap.visible = false
	for sp in specs:
		var btn: TextureButton = sp["btn"]
		if btn == null:
			continue
		## Keep texture references intact (transparent self_modulate so our crisp RPG plaque draws cleanly).
		var t_n := Maze2DTex.load_texture(str(sp["tex"]))
		var t_p := Maze2DTex.load_texture(str(sp["tex_p"]))
		if t_n:
			btn.texture_normal = t_n
			btn.texture_pressed = t_p if t_p else t_n
			btn.texture_hover = t_n
		btn.self_modulate = Color(1, 1, 1, 0.0)
		btn.clip_contents = false
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for ch in btn.get_children():
			ch.queue_free()

		var card := PanelContainer.new()
		card.name = "RpgCard"
		card.set_anchors_preset(Control.PRESET_FULL_RECT)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_theme_stylebox_override("panel", _make_cover_card_style(COL_NAVY_DARK, COL_GOLD))
		btn.add_child(card)

		## Classic RPG inner gold hairline border inset inside the plaque
		var inner_frame := Panel.new()
		inner_frame.name = "InnerGoldFrame"
		inner_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner_frame.offset_left = 6.0
		inner_frame.offset_top = 6.0
		inner_frame.offset_right = -6.0
		inner_frame.offset_bottom = -6.0
		inner_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var inner_sb := StyleBoxFlat.new()
		inner_sb.bg_color = Color(0, 0, 0, 0)
		inner_sb.border_color = Color(COL_GOLD_BRIGHT.r, COL_GOLD_BRIGHT.g, COL_GOLD_BRIGHT.b, 0.55)
		inner_sb.set_border_width_all(1)
		inner_sb.set_corner_radius_all(6)
		inner_frame.add_theme_stylebox_override("panel", inner_sb)
		btn.add_child(inner_frame)

		## Sculpted golden RPG crest medallion straddling the top border
		var icon_tex := Maze2DTex.load_texture(str(sp["icon_path"]))
		if icon_tex:
			var crest := TextureRect.new()
			crest.name = "CrestIcon"
			crest.texture = icon_tex
			crest.anchor_left = 0.5
			crest.anchor_right = 0.5
			crest.anchor_top = 0.0
			crest.anchor_bottom = 0.0
			crest.offset_left = -31.0
			crest.offset_right = 31.0
			crest.offset_top = -34.0
			crest.offset_bottom = 28.0
			crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(crest)

		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 2)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(vb)

		var title_row := Label.new()
		title_row.text = str(sp["title"])
		title_row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_row.add_theme_font_size_override("font_size", 24)
		title_row.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
		title_row.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.10))
		title_row.add_theme_constant_override("outline_size", 4)
		title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(title_row)

		var sub_lbl := Label.new()
		sub_lbl.text = str(sp["sub"])
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.add_theme_font_size_override("font_size", 14)
		sub_lbl.add_theme_color_override("font_color", COL_IVORY)
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(sub_lbl)

		var prog_lbl := Label.new()
		prog_lbl.name = "ProgLabel"
		prog_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		prog_lbl.add_theme_font_size_override("font_size", 12)
		prog_lbl.add_theme_color_override("font_color", sp["accent"])
		prog_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(prog_lbl)

		_cover_cards[str(sp["key"])] = {"card": card, "prog": prog_lbl, "accent": sp["accent"]}


func _refresh_cover_progress() -> void:
	var m_cl := Prog.count_cleared("maze", Maze2DData.MENU_ORDER)
	var dm_cl := Prog.count_cleared("dm", Cfg.DM_MENU_ORDER)
	var doom_cl := Prog.count_cleared("doom", DoomCfg.DOOM_MENU_ORDER)
	if _cover_cards.has("maze"):
		(_cover_cards["maze"]["prog"] as Label).text = "%d / %d Cleared" % [m_cl, Maze2DData.MENU_ORDER.size()]
	if _cover_cards.has("dm"):
		(_cover_cards["dm"]["prog"] as Label).text = "%d / %d Cleared" % [dm_cl, Cfg.DM_MENU_ORDER.size()]
	if _cover_cards.has("doom"):
		(_cover_cards["doom"]["prog"] as Label).text = "%d / %d Cleared" % [doom_cl, DoomCfg.DOOM_MENU_ORDER.size()]
	_refresh_continue_button()


func _layout_cover_buttons() -> void:
	var btns: Array = [start_button, deathmatch_button, doom_button]
	for b in btns:
		if b == null:
			return
	var vp := get_viewport_rect().size
	if vp.x <= 1.0:
		vp = Vector2(1280, 720)
	var bw := 320.0
	var bh := 116.0
	var gap := 24.0
	var total := bw * 3.0 + gap * 2.0
	var max_w: float = maxf(vp.x * 0.90, 340.0)
	if total > max_w:
		var sc: float = max_w / total
		bw *= sc
		bh = clampf(bh * sc, 86.0, 116.0)
		gap *= sc
		total = bw * 3.0 + gap * 2.0
	var x0 := -total * 0.5
	var bottom_margin := 26.0
	var top := -(bh + bottom_margin)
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
		_wire_cover_button_feedback(b)


## --- Top Utility Bar (Sound, Fullscreen, Quick Continue) ---
func _setup_utility_bar() -> void:
	## Sound ON/OFF button
	if _sound_btn == null:
		_sound_btn = Button.new()
		_sound_btn.name = "SoundButton"
		_sound_btn.focus_mode = Control.FOCUS_NONE
		_sound_btn.anchor_left = 1.0
		_sound_btn.anchor_right = 1.0
		_sound_btn.anchor_top = 0.0
		_sound_btn.anchor_bottom = 0.0
		_sound_btn.offset_left = -296.0
		_sound_btn.offset_top = 20.0
		_sound_btn.offset_right = -168.0
		_sound_btn.offset_bottom = 54.0
		_sound_btn.add_theme_font_size_override("font_size", 14)
		_sound_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_style_rpg_button(_sound_btn, COL_NAVY_DARK, COL_NAVY_HOVER, COL_GOLD, COL_GOLD_SOFT, 16, 2)
		_sound_btn.pressed.connect(_on_toggle_sound)
		add_child(_sound_btn)
	_refresh_sound_caption()

	## Fullscreen button
	var fs: Button = get_node_or_null("FullscreenButton") as Button
	if fs == null:
		fs = Button.new()
		fs.name = "FullscreenButton"
		fs.focus_mode = Control.FOCUS_NONE
		fs.anchor_left = 1.0
		fs.anchor_right = 1.0
		fs.anchor_top = 0.0
		fs.anchor_bottom = 0.0
		fs.offset_left = -156.0
		fs.offset_top = 20.0
		fs.offset_right = -22.0
		fs.offset_bottom = 54.0
		fs.add_theme_font_size_override("font_size", 14)
		fs.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_style_rpg_button(fs, COL_NAVY_DARK, COL_NAVY_HOVER, COL_GOLD, COL_GOLD_SOFT, 16, 2)
		fs.pressed.connect(_on_toggle_fullscreen)
		add_child(fs)
	_refresh_fullscreen_caption()

	## Quick Continue button (top-left of CoverPanel, shown when a previous session exists)
	if _continue_btn == null:
		_continue_btn = Button.new()
		_continue_btn.name = "ContinueButton"
		_continue_btn.focus_mode = Control.FOCUS_NONE
		_continue_btn.offset_left = 22.0
		_continue_btn.offset_top = 20.0
		_continue_btn.offset_right = 278.0
		_continue_btn.offset_bottom = 56.0
		_continue_btn.add_theme_font_size_override("font_size", 14)
		_continue_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_style_rpg_button(_continue_btn, Color(0.11, 0.25, 0.20, 0.94), Color(0.16, 0.36, 0.28, 0.98), COL_GOLD_BRIGHT, COL_GOLD_BRIGHT, 16, 2)
		_continue_btn.pressed.connect(_on_continue_last)
		cover_panel.add_child(_continue_btn)
	_refresh_continue_button()


func _refresh_sound_caption() -> void:
	if _sound_btn:
		_sound_btn.text = "Sound: OFF" if AudioServer.is_bus_mute(0) else "Sound: ON"


func _on_toggle_sound() -> void:
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	_refresh_sound_caption()


func _refresh_continue_button() -> void:
	if _continue_btn == null:
		return
	var last := Prog.get_last_played()
	if last.is_empty() or not last.has("mode") or not last.has("level_id"):
		_continue_btn.visible = false
		return
	var m := str(last.get("mode", ""))
	var lid := int(last.get("level_id", 1))
	var tag := "Doom 3D" if m == "doom" else ("Deathmatch" if m == "dm" else "Maze")
	_continue_btn.text = "Continue: %s %s" % [tag, Maze2DData.display_level_label(lid)]
	_continue_btn.visible = true


func _on_continue_last() -> void:
	var last := Prog.get_last_played()
	if last.is_empty():
		return
	var m := str(last.get("mode", "maze"))
	var lid := int(last.get("level_id", 1))
	var diff := str(last.get("difficulty", "normal"))
	if m == "doom":
		DoomCfg.set_difficulty(diff)
		DoomCfg.set_selected_level(lid)
		get_tree().change_scene_to_file(DOOM_SCENE)
	elif m == "dm":
		Cfg.set_difficulty(diff)
		Cfg.set_selected_level(lid)
		get_tree().change_scene_to_file(DM_SCENE)
	else:
		_load_level(lid)


## --- Option A: Kingdom Quest Trail Level Selection (Spoiler-Free!) ---
func _stage_title_for(display_num: int) -> String:
	var idx: int = clampi(display_num - 1, 0, STAGE_NAMES.size() - 1)
	return STAGE_NAMES[idx]


func _ensure_quest_textures() -> void:
	if _tex_node == null:
		_tex_node = Maze2DTex.load_texture(QUEST_NODE_TEX)
	if _tex_node_sel == null:
		_tex_node_sel = Maze2DTex.load_texture(QUEST_NODE_SEL_TEX)
	if _tex_star == null:
		_tex_star = Maze2DTex.load_texture(QUEST_STAR_TEX)


func _setup_rpg_level_page(panel: Control, page_key: String) -> void:
	_ensure_quest_textures()
	var bg: ColorRect = panel.get_node_or_null("Background") as ColorRect
	if bg:
		bg.color = Color(0.05, 0.10, 0.19, 1.0)

	## Full-bleed illustrated Kingdom Quest Overworld tapestry (no maze map spoilers!)
	var art: TextureRect = panel.get_node_or_null("BackdropArt") as TextureRect
	if art == null:
		var tex: Texture2D = Maze2DTex.load_texture(QUEST_BG_PATH)
		if tex == null:
			tex = Maze2DTex.load_texture(COVER_PATH)
		art = TextureRect.new()
		art.name = "BackdropArt"
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.texture = tex
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(art)
		panel.move_child(art, 1)

	## Floating golden fireflies / motes over the Kingdom landscape
	if panel.get_node_or_null("AmbientMotes") == null:
		var motes: Control = AmbientScr.new()
		motes.name = "AmbientMotes"
		panel.add_child(motes)
		panel.move_child(motes, art.get_index() + 1)

	## Hide legacy scroll container & Up/Down buttons (replaced by Kingdom Quest Trail)
	if page_key == "maze":
		if level_scroll:
			level_scroll.visible = false
		if scroll_up_button:
			scroll_up_button.visible = false
		if scroll_down_button:
			scroll_down_button.visible = false

	_add_rpg_outer_frame(panel)

	## Interactive Quest Trail Canvas (winding golden path + 10 medallion nodes + Hero Sword marker)
	var trail_canvas := Control.new()
	trail_canvas.name = "QuestTrailCanvas"
	trail_canvas.anchor_left = 0.0
	trail_canvas.anchor_right = 1.0
	trail_canvas.anchor_top = 0.0
	trail_canvas.anchor_bottom = 1.0
	trail_canvas.offset_left = 20.0
	trail_canvas.offset_right = -20.0
	trail_canvas.offset_top = 112.0
	trail_canvas.offset_bottom = -108.0
	trail_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(trail_canvas)

	var trail_view: Control = QuestTrailScr.new()
	trail_view.name = "QuestTrailView"
	trail_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	trail_canvas.add_child(trail_view)

	var nodes_layer := Control.new()
	nodes_layer.name = "NodesLayer"
	nodes_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	nodes_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trail_canvas.add_child(nodes_layer)

	## Top Royal Navy & Gold Header Bar
	var header := Panel.new()
	header.name = "RpgHeader"
	header.anchor_left = 0.0
	header.anchor_right = 1.0
	header.offset_left = 20.0
	header.offset_right = -20.0
	header.offset_top = 14.0
	header.offset_bottom = 68.0
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_stylebox_override("panel", _make_rpg_style(COL_NAVY_DARK, COL_GOLD, 3, 10, 14, 6))
	panel.add_child(header)

	var header_inner := Panel.new()
	header_inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	header_inner.offset_left = 5.0
	header_inner.offset_top = 5.0
	header_inner.offset_right = -5.0
	header_inner.offset_bottom = -5.0
	header_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hi_sb := StyleBoxFlat.new()
	hi_sb.bg_color = Color(0, 0, 0, 0)
	hi_sb.border_color = Color(COL_GOLD_BRIGHT.r, COL_GOLD_BRIGHT.g, COL_GOLD_BRIGHT.b, 0.45)
	hi_sb.set_border_width_all(1)
	hi_sb.set_corner_radius_all(6)
	header_inner.add_theme_stylebox_override("panel", hi_sb)
	header.add_child(header_inner)

	var header_icon := TextureRect.new()
	header_icon.name = "HeaderIcon"
	header_icon.anchor_left = 0.0
	header_icon.anchor_right = 0.0
	header_icon.anchor_top = 0.0
	header_icon.anchor_bottom = 0.0
	header_icon.offset_left = 152.0
	header_icon.offset_right = 188.0
	header_icon.offset_top = 23.0
	header_icon.offset_bottom = 59.0
	header_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	header_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_icon.texture = Maze2DTex.load_texture(RPG_ICON_MAZE if page_key == "maze" else RPG_ICON_DM)
	panel.add_child(header_icon)

	var title: Label = panel.get_node_or_null("TitleLabel") as Label
	if title:
		title.anchor_left = 0.0
		title.anchor_right = 1.0
		title.anchor_top = 0.0
		title.anchor_bottom = 0.0
		title.offset_left = 198.0
		title.offset_right = -475.0
		title.offset_top = 18.0
		title.offset_bottom = 64.0
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 24)
		title.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
		title.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.10))
		title.add_theme_constant_override("outline_size", 4)
		panel.move_child(title, panel.get_child_count() - 1)

	var hint_old: Label = panel.get_node_or_null("HintLabel") as Label
	if hint_old:
		hint_old.visible = false

	## Cleared Star Badge tucked neatly inside Header to the left of Sound/Fullscreen buttons
	var prog_box := HBoxContainer.new()
	prog_box.name = "ClearedBadge"
	prog_box.anchor_left = 1.0
	prog_box.anchor_right = 1.0
	prog_box.anchor_top = 0.0
	prog_box.anchor_bottom = 0.0
	prog_box.offset_left = -468.0
	prog_box.offset_right = -308.0
	prog_box.offset_top = 22.0
	prog_box.offset_bottom = 58.0
	prog_box.alignment = BoxContainer.ALIGNMENT_END
	prog_box.add_theme_constant_override("separation", 6)
	prog_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(prog_box)
	if _tex_star:
		var st_wrap := CenterContainer.new()
		st_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st_icon := TextureRect.new()
		st_icon.texture = _tex_star
		st_icon.custom_minimum_size = Vector2(22, 22)
		st_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		st_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		st_wrap.add_child(st_icon)
		prog_box.add_child(st_wrap)
	var prog_lbl := Label.new()
	prog_lbl.name = "ProgBadgeLabel"
	prog_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prog_lbl.add_theme_font_size_override("font_size", 15)
	prog_lbl.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	prog_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.10))
	prog_lbl.add_theme_constant_override("outline_size", 3)
	prog_box.add_child(prog_lbl)

	## Back Button inside Header Left
	var bk: Button = back_button if page_key == "maze" else dm_back_button
	if bk:
		bk.text = "< BACK"
		bk.anchor_left = 0.0
		bk.anchor_right = 0.0
		bk.anchor_top = 0.0
		bk.anchor_bottom = 0.0
		bk.offset_left = 30.0
		bk.offset_right = 138.0
		bk.offset_top = 22.0
		bk.offset_bottom = 60.0
		bk.add_theme_font_size_override("font_size", 15)
		bk.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_style_rpg_button(bk, COL_NAVY_MID, COL_NAVY_HOVER, COL_GOLD, COL_GOLD_SOFT, 8, 2)
		panel.move_child(bk, panel.get_child_count() - 1)

	## Region / Chapter Tabs Strip (right below Header)
	var reg_center := CenterContainer.new()
	reg_center.name = "RegionTabsBar"
	reg_center.anchor_left = 0.0
	reg_center.anchor_right = 1.0
	reg_center.anchor_top = 0.0
	reg_center.anchor_bottom = 0.0
	reg_center.offset_top = 74.0
	reg_center.offset_bottom = 110.0
	reg_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(reg_center)
	var reg_hbox := HBoxContainer.new()
	reg_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	reg_hbox.add_theme_constant_override("separation", 10)
	reg_center.add_child(reg_hbox)
	var regions: Array = MAZE_REGIONS if page_key == "maze" else DM_REGIONS
	var reg_btns: Array = []
	for r_idx in range(regions.size()):
		var reg: Dictionary = regions[r_idx]
		var rb := Button.new()
		rb.name = "RegionTab_%d" % r_idx
		rb.text = str(reg["label"])
		rb.custom_minimum_size = Vector2(215, 32)
		rb.add_theme_font_size_override("font_size", 13)
		rb.focus_mode = Control.FOCUS_NONE
		rb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		if page_key == "maze":
			rb.pressed.connect(_on_maze_chapter_tab.bind(r_idx))
		else:
			rb.pressed.connect(_on_dm_chapter_tab.bind(r_idx))
		reg_hbox.add_child(rb)
		reg_btns.append(rb)

	## Bottom Royal Navy & Gold Stage Briefing Bar
	var brief := Panel.new()
	brief.name = "BottomBriefingBar"
	brief.anchor_left = 0.0
	brief.anchor_right = 1.0
	brief.anchor_top = 1.0
	brief.anchor_bottom = 1.0
	brief.offset_left = 24.0
	brief.offset_right = -24.0
	brief.offset_top = -102.0
	brief.offset_bottom = -16.0
	brief.add_theme_stylebox_override("panel", _make_rpg_style(COL_NAVY_DARK, COL_GOLD, 3, 10, 0, 0))
	panel.add_child(brief)

	var brief_inner := Panel.new()
	brief_inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	brief_inner.offset_left = 5.0
	brief_inner.offset_top = 5.0
	brief_inner.offset_right = -5.0
	brief_inner.offset_bottom = -5.0
	brief_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brief_inner.add_theme_stylebox_override("panel", hi_sb)
	brief.add_child(brief_inner)

	var bhbox := HBoxContainer.new()
	bhbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	bhbox.offset_left = 22.0
	bhbox.offset_right = -22.0
	bhbox.offset_top = 10.0
	bhbox.offset_bottom = -10.0
	bhbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bhbox.add_theme_constant_override("separation", 18)
	brief.add_child(bhbox)

	## Left Column: Stage Title + Spoiler-Free Status ("Fog of War: Unexplored" or Best Time)
	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	info_vb.add_theme_constant_override("separation", 3)
	bhbox.add_child(info_vb)

	var pv_title := Label.new()
	pv_title.add_theme_font_size_override("font_size", 21)
	pv_title.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	pv_title.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.10))
	pv_title.add_theme_constant_override("outline_size", 4)
	info_vb.add_child(pv_title)

	var pv_status := Label.new()
	pv_status.add_theme_font_size_override("font_size", 13)
	pv_status.add_theme_color_override("font_color", COL_IVORY)
	info_vb.add_child(pv_status)

	## Center Column: Difficulty Pills (DM / Doom 3D) or Exploration Motto (Maze)
	var diff_desc := Label.new()
	diff_desc.add_theme_font_size_override("font_size", 12)
	diff_desc.add_theme_color_override("font_color", COL_GOLD_SOFT)
	diff_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if page_key == "dm":
		var diff_vb := VBoxContainer.new()
		diff_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		diff_vb.add_theme_constant_override("separation", 4)
		bhbox.add_child(diff_vb)
		var diff_row := HBoxContainer.new()
		diff_row.alignment = BoxContainer.ALIGNMENT_CENTER
		diff_row.add_theme_constant_override("separation", 8)
		diff_vb.add_child(diff_row)
		for b in [dm_easy_button, dm_normal_button, dm_hard_button]:
			if b:
				if b.get_parent():
					b.get_parent().remove_child(b)
				b.custom_minimum_size = Vector2(96, 36)
				b.add_theme_font_size_override("font_size", 14)
				b.focus_mode = Control.FOCUS_NONE
				b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				diff_row.add_child(b)
		diff_vb.add_child(diff_desc)
	else:
		diff_desc.text = "Tap a medallion to inspect, or tap again to embark"
		diff_desc.custom_minimum_size = Vector2(280, 0)
		diff_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bhbox.add_child(diff_desc)

	## Right Column: Prominent Burnished-Gold PLAY STAGE Button
	var play_btn := Button.new()
	play_btn.name = "PlayLevelButton"
	play_btn.text = "PLAY STAGE 01"
	play_btn.custom_minimum_size = Vector2(224, 52)
	play_btn.add_theme_font_size_override("font_size", 19)
	play_btn.focus_mode = Control.FOCUS_NONE
	play_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style_rpg_button(play_btn, Color(0.80, 0.58, 0.16, 1.0), Color(0.95, 0.72, 0.22, 1.0), COL_GOLD_BRIGHT, Color(0.06, 0.08, 0.12), 10, 3)
	if page_key == "maze":
		play_btn.pressed.connect(func() -> void: _load_level(_selected_maze_id))
	else:
		play_btn.pressed.connect(func() -> void: _launch_dm_or_doom(_selected_dm_id))
	var play_wrap := CenterContainer.new()
	play_wrap.add_child(play_btn)
	bhbox.add_child(play_wrap)

	var bundle := {
		"backdrop": art,
		"header_icon": header_icon,
		"prog_lbl": prog_lbl,
		"pv_title": pv_title,
		"pv_status": pv_status,
		"diff_desc": diff_desc,
		"play_btn": play_btn,
		"trail_canvas": trail_canvas,
		"trail_view": trail_view,
		"nodes_layer": nodes_layer,
		"reg_btns": reg_btns,
	}
	if page_key == "maze":
		_maze_ui = bundle
		trail_canvas.resized.connect(_layout_maze_trail)
	else:
		_dm_ui = bundle
		trail_canvas.resized.connect(_layout_dm_trail)


## --- Quest Trail Medallion Node Builders ---
func _make_quest_node(level_id: int, display_num: int, mode_key: String, order_idx: int) -> Button:
	_ensure_quest_textures()
	var btn := Button.new()
	btn.text = ""
	btn.flat = true
	btn.clip_contents = false
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty_sb := StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty_sb)
	btn.add_theme_stylebox_override("hover", empty_sb)
	btn.add_theme_stylebox_override("pressed", empty_sb)
	btn.add_theme_stylebox_override("focus", empty_sb)
	btn.set_meta("level_id", level_id)
	btn.set_meta("display_num", display_num)
	btn.set_meta("mode_key", mode_key)
	btn.set_meta("order_idx", order_idx)

	var icon := TextureRect.new()
	icon.name = "MedallionTex"
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.texture = _tex_node
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(icon)

	var num_lbl := Label.new()
	num_lbl.name = "NumLabel"
	num_lbl.text = "%02d" % display_num
	num_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num_lbl.add_theme_font_size_override("font_size", 22)
	num_lbl.add_theme_color_override("font_color", COL_GOLD_SOFT)
	num_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.02))
	num_lbl.add_theme_constant_override("outline_size", 5)
	num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(num_lbl)

	var star := TextureRect.new()
	star.name = "ClearStar"
	star.texture = _tex_star
	star.anchor_left = 1.0
	star.anchor_right = 1.0
	star.anchor_top = 1.0
	star.anchor_bottom = 1.0
	star.offset_left = -22.0
	star.offset_right = 4.0
	star.offset_top = -22.0
	star.offset_bottom = 4.0
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star.visible = false
	btn.add_child(star)

	btn.mouse_entered.connect(_on_quest_node_hover.bind(btn, true))
	btn.mouse_exited.connect(_on_quest_node_hover.bind(btn, false))
	return btn


func _on_quest_node_hover(btn: Button, entered: bool) -> void:
	if btn == null:
		return
	btn.pivot_offset = btn.size * 0.5
	var tw := btn.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	var target: float = 1.09 if entered else 1.0
	tw.tween_property(btn, "scale", Vector2(target, target), 0.08)


func _refresh_node_visual(btn: Button, selected: bool) -> void:
	if btn == null:
		return
	var lid: int = int(btn.get_meta("level_id", 1))
	var mkey: String = str(btn.get_meta("mode_key", "maze"))
	var cleared: bool = Prog.is_cleared(mkey, lid)
	var icon: TextureRect = btn.get_node_or_null("MedallionTex") as TextureRect
	var num_lbl: Label = btn.get_node_or_null("NumLabel") as Label
	var star: TextureRect = btn.get_node_or_null("ClearStar") as TextureRect
	if icon:
		icon.texture = _tex_node_sel if selected else _tex_node
	if num_lbl:
		num_lbl.add_theme_font_size_override("font_size", 26 if selected else 21)
		num_lbl.add_theme_color_override("font_color", Color(0.18, 0.10, 0.02) if selected else COL_GOLD_SOFT)
		num_lbl.add_theme_color_override("font_outline_color", Color(1.0, 0.96, 0.78) if selected else Color(0.05, 0.03, 0.02))
		num_lbl.add_theme_constant_override("outline_size", 4 if selected else 5)
	if star:
		star.visible = cleared
	btn.z_index = 12 if selected else 5


func _refresh_region_tabs(ui: Dictionary, active_ch: int) -> void:
	if ui.is_empty() or not ui.has("reg_btns"):
		return
	var btns: Array = ui["reg_btns"]
	for i in range(btns.size()):
		var b: Button = btns[i]
		if b == null:
			continue
		var on: bool = (i == active_ch)
		if on:
			_style_rpg_button(b, Color(0.18, 0.30, 0.52, 0.96), Color(0.22, 0.36, 0.60, 1.0), COL_GOLD_BRIGHT, COL_GOLD_BRIGHT, 14, 2)
		else:
			_style_rpg_button(b, COL_NAVY_DARK, COL_NAVY_HOVER, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.55), COL_IVORY, 14, 1)


func _layout_trail_for(ui: Dictionary, buttons_map: Dictionary, order_ids: Array, chapter: int, selected_id: int, mode_key: String, regions: Array) -> void:
	if ui.is_empty():
		return
	var trail_canvas: Control = ui["trail_canvas"]
	var trail_view: Control = ui["trail_view"]
	if trail_canvas == null or trail_view == null:
		return
	var reg: Dictionary = regions[clampi(chapter, 0, regions.size() - 1)]
	var start_i: int = int(reg["start"])
	var count: int = int(reg["count"])
	var bg_art: TextureRect = ui["backdrop"]
	if bg_art:
		bg_art.modulate = reg["tint"]

	var csize: Vector2 = trail_canvas.size
	if csize.x < 10.0 or csize.y < 10.0:
		var vp: Vector2 = get_viewport_rect().size
		if vp.x <= 1.0:
			vp = Vector2(1280, 720)
		csize = Vector2(maxf(vp.x - 40.0, 320.0), maxf(vp.y - 220.0, 260.0))

	var pts: Array[Vector2] = []
	var cleared_flags: Array[bool] = []
	var sel_local_idx: int = -1
	for i in range(order_ids.size()):
		var lid: int = int(order_ids[i])
		var btn: Button = buttons_map.get(lid, null)
		if btn == null:
			continue
		var in_ch: bool = (i >= start_i and i < start_i + count)
		btn.visible = in_ch
		if not in_ch:
			continue
		var local_i: int = i - start_i
		var np: Vector2 = TRAIL_POINTS[clampi(local_i, 0, TRAIL_POINTS.size() - 1)]
		var is_sel: bool = (lid == selected_id)
		if is_sel:
			sel_local_idx = local_i
		btn.set_meta("mode_key", mode_key)
		_refresh_node_visual(btn, is_sel)
		var dia: float = 80.0 if is_sel else 66.0
		var cx: float = np.x * csize.x
		var cy: float = np.y * csize.y
		btn.size = Vector2(dia, dia)
		btn.position = Vector2(cx - dia * 0.5, cy - dia * 0.5)
		btn.pivot_offset = btn.size * 0.5
		pts.append(np)
		cleared_flags.append(Prog.is_cleared(mode_key, lid))

	if trail_view.has_method("set_trail_state"):
		trail_view.call("set_trail_state", pts, sel_local_idx, cleared_flags)
	_refresh_region_tabs(ui, chapter)


func _build_level_buttons() -> void:
	if _maze_ui.is_empty():
		return
	var nodes_layer: Control = _maze_ui["nodes_layer"]
	for child in nodes_layer.get_children():
		child.queue_free()
	_level_buttons.clear()
	for i in range(Maze2DData.MENU_ORDER.size()):
		var id: int = int(Maze2DData.MENU_ORDER[i])
		var disp: int = Maze2DData.display_level_number(id)
		var btn := _make_quest_node(id, disp, "maze", i)
		btn.name = "LevelBtn_%d" % id
		btn.pressed.connect(_on_maze_tile_clicked.bind(id))
		nodes_layer.add_child(btn)
		_level_buttons[id] = btn
	_select_maze_level(_selected_maze_id)


func _layout_maze_trail() -> void:
	_layout_trail_for(_maze_ui, _level_buttons, Maze2DData.MENU_ORDER, _maze_chapter, _selected_maze_id, "maze", MAZE_REGIONS)


func _on_maze_chapter_tab(ch: int) -> void:
	_maze_chapter = clampi(ch, 0, MAZE_REGIONS.size() - 1)
	var reg: Dictionary = MAZE_REGIONS[_maze_chapter]
	var start_i: int = int(reg["start"])
	if start_i < Maze2DData.MENU_ORDER.size():
		_selected_maze_id = int(Maze2DData.MENU_ORDER[start_i])
	_select_maze_level(_selected_maze_id)


func _on_maze_tile_clicked(level_id: int) -> void:
	if _selected_maze_id == level_id:
		_load_level(level_id)
		return
	_select_maze_level(level_id)


func _select_maze_level(level_id: int) -> void:
	_selected_maze_id = level_id
	var ord_idx: int = Maze2DData.MENU_ORDER.find(level_id)
	if ord_idx >= 0:
		_maze_chapter = clampi(int(ord_idx / 10), 0, MAZE_REGIONS.size() - 1)
	var disp: int = Maze2DData.display_level_number(level_id)
	var cleared: bool = Prog.is_cleared("maze", level_id)
	var best_t: float = Prog.get_best_time("maze", level_id)
	if not _maze_ui.is_empty():
		(_maze_ui["prog_lbl"] as Label).text = "Cleared %d / %d" % [Prog.count_cleared("maze", Maze2DData.MENU_ORDER), Maze2DData.MENU_ORDER.size()]
		(_maze_ui["pv_title"] as Label).text = "STAGE %02d: %s" % [disp, _stage_title_for(disp).to_upper()]
		if cleared and best_t > 0.0:
			(_maze_ui["pv_status"] as Label).text = "Cleared  |  Best Time: %s" % Prog.format_time(best_t)
		elif cleared:
			(_maze_ui["pv_status"] as Label).text = "Stage Cleared  |  Ready to Replay"
		else:
			(_maze_ui["pv_status"] as Label).text = "Fog of War: Unexplored  |  Find the hidden Castle Fortress"
		(_maze_ui["play_btn"] as Button).text = "PLAY STAGE %02d" % disp
	_layout_maze_trail()


func _build_dm_level_buttons() -> void:
	if _dm_ui.is_empty():
		return
	var nodes_layer: Control = _dm_ui["nodes_layer"]
	for child in nodes_layer.get_children():
		child.queue_free()
	_dm_level_buttons.clear()
	for i in range(Cfg.DM_MENU_ORDER.size()):
		var id: int = int(Cfg.DM_MENU_ORDER[i])
		var disp: int = int(Cfg.DM_MENU_DISPLAY[i])
		var btn := _make_quest_node(id, disp, _select_mode, i)
		btn.name = "DmLevelBtn_%d" % id
		btn.pressed.connect(_on_dm_tile_clicked.bind(id))
		nodes_layer.add_child(btn)
		_dm_level_buttons[id] = btn
	_select_dm_level(_selected_dm_id)


func _layout_dm_trail() -> void:
	var order: Array = DoomCfg.DOOM_MENU_ORDER if _select_mode == "doom" else Cfg.DM_MENU_ORDER
	_layout_trail_for(_dm_ui, _dm_level_buttons, order, _dm_chapter, _selected_dm_id, _select_mode, DM_REGIONS)


func _on_dm_chapter_tab(ch: int) -> void:
	_dm_chapter = clampi(ch, 0, DM_REGIONS.size() - 1)
	var reg: Dictionary = DM_REGIONS[_dm_chapter]
	var start_i: int = int(reg["start"])
	var order: Array = DoomCfg.DOOM_MENU_ORDER if _select_mode == "doom" else Cfg.DM_MENU_ORDER
	if start_i < order.size():
		_selected_dm_id = int(order[start_i])
	_select_dm_level(_selected_dm_id)


func _on_dm_tile_clicked(level_id: int) -> void:
	if _selected_dm_id == level_id:
		_launch_dm_or_doom(level_id)
		return
	_select_dm_level(level_id)


func _select_dm_level(level_id: int) -> void:
	_selected_dm_id = level_id
	var order: Array = DoomCfg.DOOM_MENU_ORDER if _select_mode == "doom" else Cfg.DM_MENU_ORDER
	var ord_idx: int = order.find(level_id)
	if ord_idx >= 0:
		_dm_chapter = clampi(int(ord_idx / 10), 0, DM_REGIONS.size() - 1)
	var disp: int = Maze2DData.display_level_number(level_id)
	var cleared: bool = Prog.is_cleared(_select_mode, level_id)
	var best_t: float = Prog.get_best_time(_select_mode, level_id)
	if not _dm_ui.is_empty():
		(_dm_ui["prog_lbl"] as Label).text = "Cleared %d / %d" % [Prog.count_cleared(_select_mode, order), order.size()]
		(_dm_ui["pv_title"] as Label).text = "STAGE %02d: %s" % [disp, _stage_title_for(disp).to_upper()]
		if cleared and best_t > 0.0:
			(_dm_ui["pv_status"] as Label).text = "Cleared  |  Best Time: %s" % Prog.format_time(best_t)
		elif cleared:
			(_dm_ui["pv_status"] as Label).text = "Stage Cleared  |  Ready to Replay"
		else:
			(_dm_ui["pv_status"] as Label).text = "Fog of War: Unexplored  |  Defeat foes or reach the Castle"
		(_dm_ui["play_btn"] as Button).text = "PLAY STAGE %02d" % disp
	_layout_dm_trail()


func _refresh_dm_diff_buttons() -> void:
	var specs := {
		"easy": {"btn": dm_easy_button, "col": COL_EMERALD, "desc": "Easy: Extra HP, slower foes, more Orbs"},
		"normal": {"btn": dm_normal_button, "col": COL_GOLD_BRIGHT, "desc": "Normal: Balanced combat & AI pace"},
		"hard": {"btn": dm_hard_button, "col": COL_CRIMSON, "desc": "Hard: Tougher foes & fewer Orbs"},
	}
	for key in specs:
		var b: Button = specs[key]["btn"]
		if b == null:
			continue
		var on: bool = (key == _dm_diff_selected)
		var accent: Color = specs[key]["col"]
		b.text = str(key).to_upper()
		if on:
			_style_rpg_button(b, Color(accent.r * 0.34, accent.g * 0.34, accent.b * 0.34, 0.98), Color(accent.r * 0.44, accent.g * 0.44, accent.b * 0.44, 1.0), COL_GOLD_BRIGHT, COL_GOLD_BRIGHT, 14, 3)
		else:
			_style_rpg_button(b, COL_NAVY_MID, COL_NAVY_HOVER, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.45), COL_IVORY, 14, 1)
	if not _dm_ui.is_empty() and specs.has(_dm_diff_selected):
		(_dm_ui["diff_desc"] as Label).text = str(specs[_dm_diff_selected]["desc"])


func _apply_select_panel_mode() -> void:
	if dm_panel == null:
		return
	var title: Label = dm_panel.get_node_or_null("TitleLabel") as Label
	var doom_mode: bool = (_select_mode == "doom")
	if title:
		title.text = "DOOM 3D - SELECT STAGE" if doom_mode else "DEATHMATCH - SELECT STAGE"
		title.add_theme_color_override("font_color", COL_AMBER if doom_mode else COL_GOLD_BRIGHT)
	if not _dm_ui.is_empty() and _dm_ui.has("header_icon"):
		var hic: TextureRect = _dm_ui["header_icon"] as TextureRect
		if hic:
			hic.texture = Maze2DTex.load_texture(RPG_ICON_DOOM if doom_mode else RPG_ICON_DM)
	_select_dm_level(_selected_dm_id)
	_refresh_dm_diff_buttons()


## --- Smooth Panel Transitions ---
func _fade_in_panel(p: Control) -> void:
	if p == null:
		return
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.16)


func _show_cover() -> void:
	cover_panel.visible = true
	level_panel.visible = false
	if dm_panel:
		dm_panel.visible = false
	_refresh_cover_progress()
	_fade_in_panel(cover_panel)


func _show_level_select() -> void:
	cover_panel.visible = false
	level_panel.visible = true
	if dm_panel:
		dm_panel.visible = false
	var title: Label = level_panel.get_node_or_null("TitleLabel") as Label
	if title:
		title.text = "MAZE - SELECT STAGE"
		title.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	_select_maze_level(_selected_maze_id)
	call_deferred("_layout_maze_trail")
	_fade_in_panel(level_panel)


func _show_dm_select() -> void:
	cover_panel.visible = false
	level_panel.visible = false
	dm_panel.visible = true
	_apply_select_panel_mode()
	call_deferred("_layout_dm_trail")
	_fade_in_panel(dm_panel)


## --- Launchers & Navigation ---
func _launch_dm_or_doom(level_id: int) -> void:
	if _select_mode == "doom":
		Prog.set_last_played("doom", level_id, _dm_diff_selected)
		DoomCfg.set_difficulty(_dm_diff_selected)
		DoomCfg.set_selected_level(level_id)
		print("MAIN_MENU_DOOM_LOAD difficulty=%s level=%d display=%s %s" % [
			_dm_diff_selected, level_id, Maze2DData.display_level_label(level_id), DOOM_SCENE
		])
		get_tree().change_scene_to_file(DOOM_SCENE)
		return
	Prog.set_last_played("dm", level_id, _dm_diff_selected)
	Cfg.set_difficulty(_dm_diff_selected)
	Cfg.set_selected_level(level_id)
	print("MAIN_MENU_DM_LOAD difficulty=%s level=%d display=%s %s" % [
		_dm_diff_selected, level_id, Maze2DData.display_level_label(level_id), DM_SCENE
	])
	get_tree().change_scene_to_file(DM_SCENE)


func _on_dm_level_pressed(level_id: int) -> void:
	_launch_dm_or_doom(level_id)


func _on_start() -> void:
	_show_level_select()


func _on_back() -> void:
	_show_cover()


func _on_level_pressed(level_id: int) -> void:
	_load_level(level_id)


func _load_level(level_id: int) -> void:
	Prog.set_last_played("maze", level_id)
	Maze2DData.select_level(level_id)
	print("MAIN_MENU_LOAD_LEVEL%d display=%s %s" % [
		level_id, Maze2DData.display_level_label(level_id), MAZE_SCENE
	])
	get_tree().change_scene_to_file(MAZE_SCENE)


func _on_deathmatch() -> void:
	_select_mode = "dm"
	_show_dm_select()


func _on_doom() -> void:
	_select_mode = "doom"
	_show_dm_select()


func go_doom() -> void:
	_on_doom()


func _on_dm_back() -> void:
	_show_cover()


func _on_dm_difficulty(diff: String) -> void:
	var key := diff.strip_edges().to_lower()
	if key not in ["easy", "normal", "hard"]:
		key = "normal"
	_dm_diff_selected = key
	Cfg.set_difficulty(key)
	DoomCfg.set_difficulty(key)
	_refresh_dm_diff_buttons()


## --- Legacy Scroll Signal Stubs (Preserved for Scene Connections) ---
func _on_scroll_up() -> void:
	pass


func _on_scroll_down() -> void:
	pass


## --- Hover/Press Feedback & Fullscreen ---
func _on_menu_resized() -> void:
	_layout_cover_buttons()
	if level_panel and level_panel.visible:
		_layout_maze_trail()
	if dm_panel and dm_panel.visible:
		_layout_dm_trail()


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
	_tween_cover_scale(btn, 1.045 if entered else 1.0)
	var card := btn.get_node_or_null("RpgCard") as PanelContainer
	if card:
		card.add_theme_stylebox_override("panel", _make_cover_card_style(
			COL_NAVY_HOVER if entered else COL_NAVY_DARK,
			COL_GOLD_BRIGHT if entered else COL_GOLD
		))


func _on_cover_btn_press(btn: TextureButton, down: bool) -> void:
	if btn == null:
		return
	if down:
		_tween_cover_scale(btn, 0.97)
	else:
		_tween_cover_scale(btn, 1.045 if btn.is_hovered() else 1.0)


func _tween_cover_scale(btn: TextureButton, target: float) -> void:
	if btn == null:
		return
	btn.pivot_offset = btn.size * 0.5
	var tw := btn.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(btn, "scale", Vector2(target, target), 0.08)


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


## --- Smoke / External Helpers (Preserved) ---
func is_on_cover() -> bool:
	var dm_vis := dm_panel.visible if dm_panel else false
	return cover_panel.visible and not level_panel.visible and not dm_vis


func is_on_level_select() -> bool:
	return level_panel.visible and not cover_panel.visible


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
	get_tree().change_scene_to_file(DM_SCENE)


func go_dm_normal() -> void:
	_dm_diff_selected = "normal"
	Cfg.set_difficulty("normal")
	Cfg.set_selected_level(Cfg.DEMO_LEVEL_ID)
	get_tree().change_scene_to_file(DM_SCENE)


func go_dm_hard() -> void:
	_dm_diff_selected = "hard"
	Cfg.set_difficulty("hard")
	Cfg.set_selected_level(Cfg.DEMO_LEVEL_ID)
	get_tree().change_scene_to_file(DM_SCENE)


func get_dm_level_button_count() -> int:
	return _dm_level_buttons.size()


func get_dm_level_button(level_id: int) -> Button:
	return _dm_level_buttons.get(level_id, null)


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


func has_next_level(after_index: int = 0) -> bool:
	return LEVEL_SCENES.size() > after_index + 1


func get_level_button(level_id: int) -> Button:
	return _level_buttons.get(level_id, null)


func get_level_button_by_display(display_num: int) -> Button:
	for id in _level_buttons:
		if Maze2DData.display_level_number(int(id)) == display_num:
			return _level_buttons[id]
	return null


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


func cover_button_textures_ok() -> bool:
	if start_button == null or deathmatch_button == null or doom_button == null:
		return false
	if start_button.texture_normal == null or deathmatch_button.texture_normal == null or doom_button.texture_normal == null:
		return false
	return start_button.visible and deathmatch_button.visible and doom_button.visible


func cover_buttons_row_ok() -> bool:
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
	return abs(ym - yd) <= 8.0 and abs(yd - yo) <= 8.0


func cover_labels_ok() -> bool:
	return cover_button_textures_ok()


func cover_button_labels() -> PackedStringArray:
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
	_load_level(display_num + 4)


func scroll_to_bottom() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var vbar: VScrollBar = level_scroll.get_v_scroll_bar()
	if vbar:
		level_scroll.scroll_vertical = int(maxi(0, int(vbar.max_value - vbar.page)))


func can_scroll_levels() -> bool:
	var vbar: VScrollBar = level_scroll.get_v_scroll_bar()
	return vbar != null and vbar.max_value > 1.0


func can_scroll_dm_levels() -> bool:
	if dm_panel == null:
		return false
	var scroll: ScrollContainer = dm_panel.get_node_or_null("DmLevelScroll") as ScrollContainer
	if scroll == null:
		return false
	var vbar: VScrollBar = scroll.get_v_scroll_bar()
	return vbar != null and vbar.max_value > 1.0
