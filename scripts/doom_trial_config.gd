extends RefCounted
## (no class_name — preload-only; avoids bak/ global clash)
## Doom (Trial) — FPS; 20 DM-reachable maps; independent of Maze / Deathmatch scenes.

const DOOM_SCENE := "res://scenes/doom/doom_trial.tscn"
const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"
## Same map as Deathmatch demo: display Level 2 = internal id 6.
const DEMO_LEVEL_ID := 6

## Doom Select Level — same 20 reachable maps as Deathmatch (Jacky 2026-11-06).
## DISPLAY L2/3/5/7/9/10/14/15/17–26/29/30 → internal ids below.
const DOOM_MENU_DISPLAY: Array[int] = [
	2, 3, 5, 7, 9, 10, 14, 15, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 29, 30,
]
const DOOM_MENU_ORDER: Array[int] = [
	6, 7, 9, 11, 13, 14, 18, 19, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 33, 34,
]
## Active Doom map (internal id) and difficulty. Set from Doom Select Level before loading scene.
static var selected_level_id: int = DEMO_LEVEL_ID
static var difficulty: String = "normal"


static func set_difficulty(diff: String) -> void:
	var k := diff.strip_edges().to_lower()
	if k not in ["easy", "normal", "hard"]:
		k = "normal"
	difficulty = k
	print("DOOM_CONFIG_DIFF %s" % difficulty)


static func set_selected_level(id: int) -> void:
	if id in DOOM_MENU_ORDER:
		selected_level_id = id
	else:
		selected_level_id = DEMO_LEVEL_ID
	print("DOOM_CONFIG_LEVEL id=%d" % selected_level_id)


static func next_level_id(cur_id: int) -> int:
	var idx := DOOM_MENU_ORDER.find(cur_id)
	if idx >= 0 and idx + 1 < DOOM_MENU_ORDER.size():
		return int(DOOM_MENU_ORDER[idx + 1])
	return 0


static func has_next_level(cur_id: int) -> bool:
	return next_level_id(cur_id) > 0


static func set_selected_level_by_display(display_num: int) -> void:
	for i in DOOM_MENU_DISPLAY.size():
		if int(DOOM_MENU_DISPLAY[i]) == display_num:
			set_selected_level(int(DOOM_MENU_ORDER[i]))
			return
	set_selected_level(DEMO_LEVEL_ID)


static func is_doom_menu_level(id: int) -> bool:
	return id in DOOM_MENU_ORDER


## World scale: 1 maze cell → CELL_M meters.
const CELL_M := 1.05
const WALL_H := 3.2
## Visual wall overlap (Jacky 2026-11-07 wall-seal): box XY = CELL_M * WALL_OVERLAP (>1 seals seams).
## Jacky 牆縫加強：1.06→1.12（重叠加大；可至 1.15）。Walk/collision still grid-cell based — visual only.
const WALL_OVERLAP := 1.12
const EYE_H := 1.55
const EYE_H_DRAGON := 1.75
const PLAYER_RADIUS := 0.34
const MOVE_SPEED := 7.0
const SPRINT_MULT := 1.28
const PLAYER_ACCEL := 18.0
const PLAYER_DECEL := 16.0
const TURN_SPEED := 2.4  ## rad/sec keyboard turn
const MOUSE_SENS := 0.0022
const FOV_HERO := 75.0
const FOV_DRAGON := 80.0
const FOV_SPRINT_BONUS := 4.0
const BOB_FREQ := 10.5
const BOB_AMP_Y := 0.055
const BOB_AMP_X := 0.025
const STRAFE_ROLL_DEG := 1.4
const SHOOT_CD := 0.34
const SHOOT_RANGE := 32.0
const SHOOT_DAMAGE := 1
const HERO_MELEE_DAMAGE := 2
const DRAGON_BREATH_DAMAGE := 2
const MELEE_CLEAVE_RANGE := 3.8
const MELEE_CLEAVE_ARC_DEG := 52.0
const BULLET_SPEED := 42.0
const PLAYER_PROJ_SPEED := 26.0
const DRAGON_PROJ_SPEED := 21.0
const PROJ_HIT_RADIUS := 0.85
const PICKUP_HEAL_AMOUNT := 3
const PICKUP_DROP_HEAL := 2
## Hitscan / soft-lock ease: fat hit radius + soft-lock cone (degrees half-angle).
const SHOOT_HIT_RADIUS := 1.55
const SHOOT_AIM_HALF_DEG := 28.0

## Corridor widen: Chebyshev dilate of path by this radius → ~3–4 cell roads.
const ROAD_DILATE := 1

## Unified energy pips (default Normal = 10; scales lightly with difficulty).
const ENERGY_PIPS := 10
const HP_HERO := ENERGY_PIPS
const HP_DRAGON := ENERGY_PIPS
const HP_ORC := ENERGY_PIPS
const HP_ELF := ENERGY_PIPS
const HP_KNIGHT := ENERGY_PIPS
const HP_DWARF := ENERGY_PIPS

const TEAM_PLAYER := 0
const TEAM_ALLY := 1
const TEAM_ENEMY := 2

const AI_MOVE_INTERVAL := 0.55  ## DM-aligned (was 0.42)
const AI_ATTACK_RANGE_MELEE := 2.6
const AI_ATTACK_RANGE_RANGED := 26.0
const AI_DETECT := 34.0


static func ai_interval_mult() -> float:
	match difficulty:
		"easy":
			return 1.30
		"hard":
			return 0.78
		_:
			return 1.0


static func enemy_proj_speed() -> float:
	match difficulty:
		"easy":
			return 13.0
		"hard":
			return 20.5
		_:
			return 16.5


static func pickup_count_for_diff() -> int:
	match difficulty:
		"easy":
			return 6
		"hard":
			return 2
		_:
			return 4


static func max_hp_for(kind: String) -> int:
	match kind:
		"hero", "dragon":
			return 12 if difficulty == "easy" else ENERGY_PIPS
		"knight":
			return ENERGY_PIPS
		"orc", "elf", "dwarf":
			if difficulty == "easy":
				return 8
			if difficulty == "hard":
				return 12
			return ENERGY_PIPS
		_:
			return ENERGY_PIPS


static func team_for(kind: String) -> int:
	match kind:
		"hero", "dragon":
			return TEAM_PLAYER
		"knight":
			return TEAM_ALLY
		_:
			return TEAM_ENEMY


static func color_for(kind: String) -> Color:
	match kind:
		"hero":
			return Color(0.75, 0.35, 0.95)
		"dragon":
			return Color(1.0, 0.85, 0.1)
		"orc":
			return Color(0.9, 0.2, 0.2)
		"elf":
			return Color(0.95, 0.9, 0.2)
		"knight":
			return Color(0.25, 0.45, 0.95)
		"dwarf":
			return Color(0.95, 0.55, 0.75)
		_:
			return Color(0.7, 0.7, 0.7)


## Minimap top-down heads. Hero/dwarf: Doom official painter pack (2026-11-07).
## Other races keep shared 1x1 topdowns (rotate for 4 facing).
const SPRITE_TOPDOWN_HERO := "res://assets/2d/doom/minimap/sprite_hero_head_topdown_v1a.png"
const SPRITE_TOPDOWN_DRAGON := "res://assets/2d/sprite_dragon_head_topdown_1x1.png"
const SPRITE_TOPDOWN_ORC := "res://assets/2d/sprite_orc_head_topdown_1x1.png"
const SPRITE_TOPDOWN_ELF := "res://assets/2d/sprite_elf_head_topdown_1x1.png"
const SPRITE_TOPDOWN_KNIGHT := "res://assets/2d/sprite_knight_head_topdown_1x1.png"
const SPRITE_TOPDOWN_DWARF := "res://assets/2d/doom/minimap/sprite_dwarf_head_topdown_v1c.png"


static func topdown_sprite_for(kind: String) -> String:
	match kind:
		"hero":
			return SPRITE_TOPDOWN_HERO
		"dragon":
			return SPRITE_TOPDOWN_DRAGON
		"orc":
			return SPRITE_TOPDOWN_ORC
		"elf":
			return SPRITE_TOPDOWN_ELF
		"knight":
			return SPRITE_TOPDOWN_KNIGHT
		"dwarf":
			return SPRITE_TOPDOWN_DWARF
		_:
			return SPRITE_TOPDOWN_HERO


## Degrees to rotate so sprite's native "front" points north (up on minimap) at yaw=0.
## Art check 2026-11-05: dragon/knight face up; hero/orc face down in source PNG.
## Official hero v1a / dwarf v1c (2026-11-07): keep 180 pending visual recheck (面向待複驗).
static func topdown_north_offset_deg(kind: String) -> float:
	match kind:
		"hero", "orc", "elf", "dwarf":
			return 180.0
		_:
			return 0.0


## Dragon follow while player controls hero (Jacky 2026-11-08 soft-follow).
## Hard leash / soft follow / assist-max — meters = cells * CELL_M (1.05).
const AI_DRAGON_LEASH_CELLS := 10
const AI_DRAGON_LEASH_M := 10.5
const AI_DRAGON_SOFT_FOLLOW_CELLS := 3
const AI_DRAGON_SOFT_FOLLOW_M := 3.15
const AI_DRAGON_ASSIST_MAX_CELLS := 8
const AI_DRAGON_ASSIST_MAX_M := 8.4
## Near-wall full-tree overlay threshold (0.85 * CELL_M).
const WALL_NEAR_FULL_TREE_M := 0.8925


## Clearer alternate heads (same painter pack) — used when topdown contrast is weak.
const SPRITE_HEAD_HERO := "res://assets/2d/sprite_hero_head_1x1.png"
const SPRITE_HEAD_DWARF := "res://assets/2d/sprite_dwarf_head_1x1.png"
const SPRITE_STAND_HERO_DOWN := "res://assets/2d/doom/char/sprite_hero_stand_down.png"
const SPRITE_STAND_DWARF_DOWN := "res://assets/2d/doom/char/sprite_dwarf_stand_down.png"


## Minimap icon source: keep topdown family for all six; hero/dwarf may enhance in-game.
static func minimap_sprite_for(kind: String) -> String:
	## Prefer topdown (style-align dragon/elf/orc). Hero/dwarf topdown is low-contrast;
	## game enhances (outline + opaque upscale). Fall back to head_1x1 / stand_down if missing.
	var top := topdown_sprite_for(kind)
	if ResourceLoader.exists(top):
		return top
	match kind:
		"hero":
			if ResourceLoader.exists(SPRITE_HEAD_HERO):
				return SPRITE_HEAD_HERO
			return SPRITE_STAND_HERO_DOWN
		"dwarf":
			if ResourceLoader.exists(SPRITE_HEAD_DWARF):
				return SPRITE_HEAD_DWARF
			return SPRITE_STAND_DWARF_DOWN
		_:
			return top


static func minimap_needs_boost(kind: String) -> bool:
	## Official Doom minimap hero/dwarf (v1a/v1c) are already clear — do not boost/wash.
	## Only boost if somehow still on legacy low-contrast 1x1 path.
	var path := topdown_sprite_for(kind)
	if "doom/minimap/" in path:
		return false
	return kind == "hero" or kind == "dwarf"


## Doom world materials under assets/2d/doom/.
## Tree maze walls (painter 2026-11-06): prefer tileable tex_tree_wall; fallback sprite_tree.
const TEX_TREE_WALL := "res://assets/2d/doom/tex_tree_wall.png"
const TEX_TREE_WALL_B := "res://assets/2d/doom/tex_tree_wall_b.png"
const TEX_TREE_WALL_FALLBACK := "res://assets/2d/sprite_tree_1x1_b.png"
const SPRITE_TREE_WALL_TOP := "res://assets/2d/doom/sprite_tree_wall_top_1x1.png"
## Legacy brick kept on disk; runtime walls use tree (not brick).
const TEX_BRICK_WALL := "res://assets/2d/doom/tex_brick_wall.png"
const TEX_MUD_FLOOR := "res://assets/2d/doom/tex_mud_floor.png"
## Painter sky (2026-11-06): blue sky + white clouds; replaces solid BG_COLOR.
const TEX_SKY := "res://assets/2d/doom/tex_sky.png"
## DM-aligned grass ground tint (floor still uses mud texture; tint leans green).
const COLOR_TREE_GROUND := Color("6B9E4A")


static func tree_wall_tex_path() -> String:
	## Prefer painter tileable a, then b, then DM sprite_tree fallback.
	if ResourceLoader.exists(TEX_TREE_WALL) or FileAccess.file_exists(TEX_TREE_WALL):
		return TEX_TREE_WALL
	if ResourceLoader.exists(TEX_TREE_WALL_B) or FileAccess.file_exists(TEX_TREE_WALL_B):
		return TEX_TREE_WALL_B
	return TEX_TREE_WALL_FALLBACK


static func tree_wall_top_path() -> String:
	if ResourceLoader.exists(SPRITE_TREE_WALL_TOP) or FileAccess.file_exists(SPRITE_TREE_WALL_TOP):
		return SPRITE_TREE_WALL_TOP
	return TEX_TREE_WALL_FALLBACK


static func sky_tex_path() -> String:
	## Prefer locked painter tex_sky.png (v1d copy); empty if missing.
	if ResourceLoader.exists(TEX_SKY) or FileAccess.file_exists(TEX_SKY):
		return TEX_SKY
	return ""

## 3D / billboard 4-dir stand sprites (Doom char pack).
## Dragon: real 4-dir from hd2d micro (copied earlier; do not overwrite).
## hero/orc/elf/knight/dwarf: painter true 4-dir (2026-11-05) — also aliased as _u/_d/_l/_r.
const CHAR_DIR := "res://assets/2d/doom/char/"
const STAND_TRUE_4DIR_KINDS := ["hero", "orc", "elf", "knight", "dwarf"]
const STAND_DIRS := ["up", "down", "left", "right"]


static func stand_sprite_for(kind: String, dir_name: String) -> String:
	var k := kind if kind in ["hero", "dragon", "orc", "elf", "knight", "dwarf"] else "hero"
	var d := dir_name if dir_name in STAND_DIRS else "down"
	return "%ssprite_%s_stand_%s.png" % [CHAR_DIR, k, d]


## True painter 4-dir present for kind (all 4 long-name faces). Dragon counted separately.
static func stand_true_4dir_ok(kind: String) -> bool:
	if kind == "dragon":
		for d in STAND_DIRS:
			if not ResourceLoader.exists(stand_sprite_for("dragon", d)):
				return false
		return true
	if kind not in STAND_TRUE_4DIR_KINDS:
		return false
	for d in STAND_DIRS:
		if not ResourceLoader.exists(stand_sprite_for(kind, d)):
			return false
	## Alias short names from painter delivery (optional but expected for 5 races).
	var short := {"up": "u", "down": "d", "left": "l", "right": "r"}
	for d in STAND_DIRS:
		var alias := "%ssprite_%s_stand_%s.png" % [CHAR_DIR, kind, short[d]]
		if not (ResourceLoader.exists(alias) or FileAccess.file_exists(alias)):
			return false
	return true


## DM-aligned AI pacing (Jacky 2026-11-07): four races share DM AI_MOVE_INTERVAL=0.55.
## Dragon stays 0.40 for hero-assist responsiveness (Doom leash follow).
const AI_INTERVAL_ORC := 0.55
const AI_INTERVAL_ELF := 0.55
const AI_INTERVAL_KNIGHT := 0.55
const AI_INTERVAL_DWARF := 0.55
const AI_INTERVAL_DRAGON := 0.40

## Personality / leash mirrors (source-cell Chebyshev, like DM).
const AI_ORC_PLAYER_BIAS := 3
const AI_KNIGHT_CASTLE_FOCUS := 12
const AI_DWARF_FORTRESS_LEASH := 10
const AI_RANGED_MAX_CELLS := 26  ## scaled-cell Chebyshev cap for axial AI shots


## Elf kite band (meters).
const AI_ELF_KITE_MIN := 3.2
const AI_ELF_KITE_MAX := 18.0
## Dwarf leash from home spawn; sortie chance when idle.
const AI_DWARF_LEASH_M := 10.0
const AI_DWARF_SORTIE_RANGE := 22.0


static func ai_interval_for(kind: String) -> float:
	var mult := ai_interval_mult()
	match kind:
		"orc":
			return AI_INTERVAL_ORC * mult
		"elf":
			return AI_INTERVAL_ELF * mult
		"knight":
			return AI_INTERVAL_KNIGHT
		"dwarf":
			return AI_INTERVAL_DWARF * mult
		"dragon":
			return AI_INTERVAL_DRAGON
		_:
			return AI_MOVE_INTERVAL * mult
