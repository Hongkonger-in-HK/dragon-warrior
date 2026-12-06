extends RefCounted
class_name DeathmatchConfig
## Deathmatch Trial constants — tune here; no Maze coupling beyond map load.

const DM_SCENE := "res://scenes/deathmatch/deathmatch.tscn"
const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"
## Demo map = display Level 2 = internal id 6 (easy_level2). Default if unset.
const DEMO_LEVEL_ID := 6

## Deathmatch Select Level — display numbers only (独立于 Maze 1–30 选单全文).
## L2/3/5/7/9/10/14/15/17–26/29/30 → 20 关；关名关号不改.
const DM_MENU_DISPLAY: Array[int] = [
	2, 3, 5, 7, 9, 10, 14, 15, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 29, 30,
]
## Internal Maze2DData ids matching DM_MENU_DISPLAY order.
const DM_MENU_ORDER: Array[int] = [
	6, 7, 9, 11, 13, 14, 18, 19, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 33, 34,
]

## Active DM map (internal id). Set from DM Select Level before loading DM scene.
static var selected_level_id: int = DEMO_LEVEL_ID

const CELL_SIZE := 32
const SIZE := 30
const CAMERA_ZOOM := 2.0
const MOVE_INTERVAL := 0.10
const ATTACK_CD := 0.5
## Race AI step interval (seconds). Was ~0.14 — slowed so player can keep up.
const AI_MOVE_INTERVAL := 0.55
const AI_MOVE_INTERVAL_DRAGON := 0.40

## HP (demo defaults).
const HP_HERO := 5
const HP_DRAGON := 5
const HP_ORC := 3
const HP_ELF := 2
const HP_KNIGHT := 3
const HP_DWARF := 4
const ATK_DAMAGE := 1

## Dragon AI: follow hero; attack if Chebyshev <= this; never hit hero.
const DRAGON_ATTACK_RANGE := 5
const DRAGON_FOLLOW_DIST := 1

## Difficulty → race respawn interval (seconds). Knight ally also respawns.
const RESPAWN_EASY := 90.0
const RESPAWN_NORMAL := 60.0
const RESPAWN_HARD := 30.0

const SPRITE_HERO := "res://assets/2d/sprite_hero_head_1x1.png"
const SPRITE_DRAGON := "res://assets/2d/sprite_dragon_head_1x1.png"
const SPRITE_ORC := "res://assets/2d/sprite_orc_head_1x1.png"
const SPRITE_ELF := "res://assets/2d/sprite_elf_head_1x1.png"
const SPRITE_KNIGHT := "res://assets/2d/sprite_knight_head_1x1.png"
const SPRITE_DWARF := "res://assets/2d/sprite_dwarf_head_1x1.png"

## Team: player side vs enemy races. Knight is ally.
const TEAM_PLAYER := 0
const TEAM_ALLY := 1
const TEAM_ENEMY := 2

## Attack kinds.
const ATK_MELEE := "melee"
const ATK_RANGED := "ranged"

## Race AI style.
const AI_ORC := "rush_melee"
const AI_ELF := "kite_ranged"
const AI_KNIGHT := "ally_fight"
const AI_DWARF := "guard"
const AI_DRAGON := "follow_hero"

## Selected difficulty before loading DM scene: "easy" | "normal" | "hard"
static var difficulty: String = "normal"


static func set_selected_level(id: int) -> void:
	if id in DM_MENU_ORDER:
		selected_level_id = id
	else:
		selected_level_id = DEMO_LEVEL_ID
	print("DM_CONFIG_LEVEL id=%d" % selected_level_id)


static func set_selected_level_by_display(display_num: int) -> void:
	for i in DM_MENU_DISPLAY.size():
		if int(DM_MENU_DISPLAY[i]) == display_num:
			set_selected_level(int(DM_MENU_ORDER[i]))
			return
	set_selected_level(DEMO_LEVEL_ID)


static func is_dm_menu_level(id: int) -> bool:
	return id in DM_MENU_ORDER


static func set_difficulty(d: String) -> void:
	var key := d.strip_edges().to_lower()
	if key in ["easy", "normal", "hard"]:
		difficulty = key
	else:
		difficulty = "normal"
	print("DM_CONFIG_DIFFICULTY %s" % difficulty)


static func respawn_interval() -> float:
	match difficulty:
		"easy":
			return RESPAWN_EASY
		"hard":
			return RESPAWN_HARD
		_:
			return RESPAWN_NORMAL


static func max_hp_for(kind: String) -> int:
	match kind:
		"hero":
			return HP_HERO
		"dragon":
			return HP_DRAGON
		"orc":
			return HP_ORC
		"elf":
			return HP_ELF
		"knight":
			return HP_KNIGHT
		"dwarf":
			return HP_DWARF
		_:
			return 3


static func team_for(kind: String) -> int:
	match kind:
		"hero", "dragon":
			return TEAM_PLAYER
		"knight":
			return TEAM_ALLY
		_:
			return TEAM_ENEMY


static func sprite_for(kind: String) -> String:
	match kind:
		"hero":
			return SPRITE_HERO
		"dragon":
			return SPRITE_DRAGON
		"orc":
			return SPRITE_ORC
		"elf":
			return SPRITE_ELF
		"knight":
			return SPRITE_KNIGHT
		"dwarf":
			return SPRITE_DWARF
		_:
			return SPRITE_ORC


static func is_enemy_race(kind: String) -> bool:
	return kind in ["orc", "elf", "dwarf"]


static func is_respawn_race(kind: String) -> bool:
	return kind in ["orc", "elf", "knight", "dwarf"]
