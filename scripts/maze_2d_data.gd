extends RefCounted
class_name Maze2DData
## 30×30 Easy maze — display Levels 1–30 only (menu / Next).
## Internal ids: 1=L1; 6–9=Easy 2–5; 10–14=display 6–10; 15–19=display 11–15; 20–24=display 16–20;
## 25–34=display 21–30. Legacy Hard ids 2–5 (former display 32–35) data kept off-menu.
## 0 = path (light green, walkable), 1 = wall/tree (dark green, blocked).
## Four statue cells are walls (unwalkable); fortress 5×5 remains walkable.
## Call select_level(id) before loading maze_2d.tscn (menu / Next Level).

const CELL_SIZE := 32
const SIZE := 30
## Highest playable internal id (display 30 = id 34).
const LEVEL_COUNT := 34
const MAZE_SCENE := "res://scenes/maze_2d/maze_2d.tscn"

## Internal id → player-facing level number (menu / win copy).
const DISPLAY_NUMBERS := {
	1: 1,
	6: 2,
	7: 3,
	8: 4,
	9: 5,
	10: 6,
	11: 7,
	12: 8,
	13: 9,
	14: 10,
	15: 11,
	16: 12,
	17: 13,
	18: 14,
	19: 15,
	20: 16,
	21: 17,
	22: 18,
	23: 19,
	24: 20,
	25: 21,
	26: 22,
	27: 23,
	28: 24,
	29: 25,
	30: 26,
	31: 27,
	32: 28,
	33: 29,
	34: 30,
}

## Select Level button order (display 1–30 only).
const MENU_ORDER: Array[int] = [1, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34]

## Win Next chain. Missing / 0 = hide Next.
## Easy: 1→…→30 (ids 1→6→…→24→25→…→34); display 30 (id 34) hide Next.
const NEXT_LEVEL := {
	1: 6,
	6: 7,
	7: 8,
	8: 9,
	9: 10,
	10: 11,
	11: 12,
	12: 13,
	13: 14,
	14: 15,
	15: 16,
	16: 17,
	17: 18,
	18: 19,
	19: 20,
	20: 21,
	21: 22,
	22: 23,
	23: 24,
	24: 25,
	25: 26,
	26: 27,
	27: 28,
	28: 29,
	29: 30,
	30: 31,
	31: 32,
	32: 33,
	33: 34,
	34: 0,
}

const DRAGON_SPRITE := "res://assets/2d/sprite_dragon_head_1x1.png"
## South-gate fortress (fallback when oriented art missing).
const FORTRESS_SPRITE := "res://assets/2d/sprite_fortress_5x5.png"
const FORTRESS_SPRITE_S := "res://assets/2d/sprite_fortress_5x5.png"
const FORTRESS_SPRITE_E := "res://assets/2d/sprite_fortress_5x5_e.png"
const FORTRESS_SPRITE_W := "res://assets/2d/sprite_fortress_5x5_w.png"
const FORTRESS_SPRITE_N := "res://assets/2d/sprite_fortress_5x5_n.png"
const COLOR_PATH := Color("90EE90")
const COLOR_WALL := Color("1B5E20")

## Active internal level id. Default Level 1 for direct-scene / L1 smokes.
static var level_id: int = 1

static var MAP_PATH: String = "res://data/maze_30x30_jacky.json"
static var SPAWN_ROW: int = 29
static var SPAWN_COL: int = 13
static var FORTRESS_ROW0: int = 5
static var FORTRESS_ROW1: int = 9
static var FORTRESS_COL0: int = 20
static var FORTRESS_COL1: int = 24
## Gate facing relative to maze: S / E / W / N.
static var FORTRESS_ENTRANCE: String = "S"
static var LANDMARKS: Dictionary = {
	"elf": {"row": 13, "col": 13, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
	"orc": {"row": 3, "col": 16, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
	"knight": {"row": 26, "col": 16, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
	"dwarf": {"row": 26, "col": 3, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
}
static var STATUE_BRICKS: Dictionary = {
	"elf": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
	"orc": {"r0": 2, "r1": 14, "c0": 16, "c1": 28}, ## NE
	"dwarf": {"r0": 16, "r1": 28, "c0": 2, "c1": 14}, ## SW
	"knight": {"r0": 16, "r1": 28, "c0": 16, "c1": 28}, ## SE
}


static func is_valid_level_id(id: int) -> bool:
	return DISPLAY_NUMBERS.has(id)


static func display_level_number(id: int = -1) -> int:
	var cur: int = level_id if id < 0 else id
	if DISPLAY_NUMBERS.has(cur):
		return int(DISPLAY_NUMBERS[cur])
	return cur


static func display_level_label(id: int = -1) -> String:
	return "Level %d" % display_level_number(id)


static func select_level(id: int) -> void:
	if not is_valid_level_id(id):
		push_error("Maze2DData.select_level: invalid id %d" % id)
		id = 1
	level_id = id
	SPAWN_ROW = 29
	SPAWN_COL = 13
	FORTRESS_ROW0 = 5
	FORTRESS_ROW1 = 9
	if id == 34:
		## Display Level 30 — NW elf (3,3); NE knight (13,26); SW dwarf (16,13); SE orc (16,16)
		MAP_PATH = "res://data/maze_30x30_level30_jacky.json"
		LANDMARKS = {
			"elf": {"row": 3, "col": 3, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"knight": {"row": 13, "col": 26, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"dwarf": {"row": 16, "col": 13, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"orc": {"row": 16, "col": 16, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
		}
		STATUE_BRICKS = {
			"elf": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"knight": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"dwarf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"orc": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress rows 18–22 cols 20–24 — south gate
		FORTRESS_ROW0 = 18
		FORTRESS_ROW1 = 22
		FORTRESS_COL0 = 20
		FORTRESS_COL1 = 24
		FORTRESS_ENTRANCE = "S"
	elif id == 33:
		## Display Level 29 — NW knight (3,3); NE orc (3,26); SW dwarf (26,13); SE elf (26,26)
		MAP_PATH = "res://data/maze_30x30_level29_jacky.json"
		LANDMARKS = {
			"knight": {"row": 3, "col": 3, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"orc": {"row": 3, "col": 26, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"dwarf": {"row": 26, "col": 13, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"elf": {"row": 26, "col": 26, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
		}
		STATUE_BRICKS = {
			"knight": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"orc": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"dwarf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"elf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress rows 7–11 cols 20–24 — west gate
		FORTRESS_ROW0 = 7
		FORTRESS_ROW1 = 11
		FORTRESS_COL0 = 20
		FORTRESS_COL1 = 24
		FORTRESS_ENTRANCE = "W"
	elif id == 32:
		## Display Level 28 — NW knight (13,3); NE elf (3,16); SW dwarf (16,3); SE orc (16,26)
		MAP_PATH = "res://data/maze_30x30_level28_jacky.json"
		LANDMARKS = {
			"knight": {"row": 13, "col": 3, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"elf": {"row": 3, "col": 16, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"dwarf": {"row": 16, "col": 3, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"orc": {"row": 16, "col": 26, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
		}
		STATUE_BRICKS = {
			"knight": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"elf": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"dwarf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"orc": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress rows 20–24 cols 20–24 — west gate
		FORTRESS_ROW0 = 20
		FORTRESS_ROW1 = 24
		FORTRESS_COL0 = 20
		FORTRESS_COL1 = 24
		FORTRESS_ENTRANCE = "W"
	elif id == 31:
		## Display Level 27 — NW elf (3,13); NE orc (3,16); SW knight (16,3); SE dwarf (16,16)
		MAP_PATH = "res://data/maze_30x30_level27_jacky.json"
		LANDMARKS = {
			"elf": {"row": 3, "col": 13, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"orc": {"row": 3, "col": 16, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"knight": {"row": 16, "col": 3, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"dwarf": {"row": 16, "col": 16, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
		}
		STATUE_BRICKS = {
			"elf": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"orc": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"knight": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"dwarf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress rows 5–9 cols 20–24 — south gate
		FORTRESS_ROW0 = 5
		FORTRESS_ROW1 = 9
		FORTRESS_COL0 = 20
		FORTRESS_COL1 = 24
		FORTRESS_ENTRANCE = "S"
	elif id == 30:
		## Display Level 26 — NW knight (13,3); NE dwarf (3,16); SW orc (26,3); SE elf (16,16)
		MAP_PATH = "res://data/maze_30x30_level26_jacky.json"
		LANDMARKS = {
			"knight": {"row": 13, "col": 3, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"dwarf": {"row": 3, "col": 16, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"orc": {"row": 26, "col": 3, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"elf": {"row": 16, "col": 16, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
		}
		STATUE_BRICKS = {
			"knight": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"dwarf": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"orc": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"elf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress rows 18–22 cols 5–9 — east gate
		FORTRESS_ROW0 = 18
		FORTRESS_ROW1 = 22
		FORTRESS_COL0 = 5
		FORTRESS_COL1 = 9
		FORTRESS_ENTRANCE = "E"
	elif id == 29:
		## Display Level 25 — NW orc (3,3); NE knight (13,16); SW dwarf (16,3); SE elf (26,26)
		MAP_PATH = "res://data/maze_30x30_level25_jacky.json"
		LANDMARKS = {
			"orc": {"row": 3, "col": 3, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"knight": {"row": 13, "col": 16, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"dwarf": {"row": 16, "col": 3, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"elf": {"row": 26, "col": 26, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
		}
		STATUE_BRICKS = {
			"orc": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"knight": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"dwarf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"elf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress rows 5–9 cols 7–11 — south gate
		FORTRESS_ROW0 = 5
		FORTRESS_ROW1 = 9
		FORTRESS_COL0 = 7
		FORTRESS_COL1 = 11
		FORTRESS_ENTRANCE = "S"
	elif id == 28:
		## Display Level 24 — NW knight (13,13); NE orc (3,26); SW elf (16,3); SE dwarf (26,26)
		MAP_PATH = "res://data/maze_30x30_level24_jacky.json"
		LANDMARKS = {
			"knight": {"row": 13, "col": 13, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"orc": {"row": 3, "col": 26, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"elf": {"row": 16, "col": 3, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"dwarf": {"row": 26, "col": 26, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
		}
		STATUE_BRICKS = {
			"knight": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"orc": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"elf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"dwarf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress rows 7–11 cols 20–24 — west gate
		FORTRESS_ROW0 = 7
		FORTRESS_ROW1 = 11
		FORTRESS_COL0 = 20
		FORTRESS_COL1 = 24
		FORTRESS_ENTRANCE = "W"
	elif id == 27:
		## Display Level 23 — NW orc (3,13); NE knight (13,16); SW elf (16,3); SE dwarf (16,16)
		MAP_PATH = "res://data/maze_30x30_level23_jacky.json"
		LANDMARKS = {
			"orc": {"row": 3, "col": 13, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"knight": {"row": 13, "col": 16, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"elf": {"row": 16, "col": 3, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"dwarf": {"row": 16, "col": 16, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
		}
		STATUE_BRICKS = {
			"orc": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"knight": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"elf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"dwarf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress rows 7–11 cols 7–11 — west gate
		FORTRESS_ROW0 = 7
		FORTRESS_ROW1 = 11
		FORTRESS_COL0 = 7
		FORTRESS_COL1 = 11
		FORTRESS_ENTRANCE = "W"
	elif id == 26:
		## Display Level 22 — NW orc (13,3); NE elf (13,26); SW dwarf (16,13); SE knight (16,26)
		MAP_PATH = "res://data/maze_30x30_level22_jacky.json"
		LANDMARKS = {
			"orc": {"row": 13, "col": 3, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"elf": {"row": 13, "col": 26, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"dwarf": {"row": 16, "col": 13, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"knight": {"row": 16, "col": 26, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
		}
		STATUE_BRICKS = {
			"orc": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"elf": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"dwarf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"knight": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress rows 5–9 cols 5–9 — east gate
		FORTRESS_ROW0 = 5
		FORTRESS_ROW1 = 9
		FORTRESS_COL0 = 5
		FORTRESS_COL1 = 9
		FORTRESS_ENTRANCE = "E"
	elif id == 25:
		## Display Level 21 — NW dwarf (13,3); NE orc (3,16); SW elf (16,3); SE knight (16,26)
		MAP_PATH = "res://data/maze_30x30_level21_jacky.json"
		LANDMARKS = {
			"dwarf": {"row": 13, "col": 3, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"orc": {"row": 3, "col": 16, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"elf": {"row": 16, "col": 3, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"knight": {"row": 16, "col": 26, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
		}
		STATUE_BRICKS = {
			"dwarf": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"orc": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"elf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"knight": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress rows 5–9 cols 20–24 — south gate
		FORTRESS_ROW0 = 5
		FORTRESS_ROW1 = 9
		FORTRESS_COL0 = 20
		FORTRESS_COL1 = 24
		FORTRESS_ENTRANCE = "S"
	elif id == 24:
		## Display Level 20 — NW orc (13,13); NE knight (3,26); SW elf (16,13); SE dwarf (16,26)
		MAP_PATH = "res://data/maze_30x30_level20_jacky.json"
		LANDMARKS = {
			"orc": {"row": 13, "col": 13, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"knight": {"row": 3, "col": 26, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"elf": {"row": 16, "col": 13, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"dwarf": {"row": 16, "col": 26, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
		}
		STATUE_BRICKS = {
			"orc": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"knight": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"elf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"dwarf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress NW rows 7–11 cols 5–9 — north gate
		FORTRESS_ROW0 = 7
		FORTRESS_ROW1 = 11
		FORTRESS_COL0 = 5
		FORTRESS_COL1 = 9
		FORTRESS_ENTRANCE = "N"
	elif id == 23:
		## Display Level 19 — NW knight (13,3); NE elf (13,26); SW orc (26,13); SE dwarf (26,16)
		MAP_PATH = "res://data/maze_30x30_level19_jacky.json"
		LANDMARKS = {
			"knight": {"row": 13, "col": 3, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"elf": {"row": 13, "col": 26, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"orc": {"row": 26, "col": 13, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"dwarf": {"row": 26, "col": 16, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
		}
		STATUE_BRICKS = {
			"knight": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"elf": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"orc": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"dwarf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress SW rows 20–24 cols 5–9 — north gate
		FORTRESS_ROW0 = 20
		FORTRESS_ROW1 = 24
		FORTRESS_COL0 = 5
		FORTRESS_COL1 = 9
		FORTRESS_ENTRANCE = "N"
	elif id == 22:
		## Display Level 18 — NW dwarf (3,3); NE orc (13,16); SW knight (16,3); SE elf (26,16)
		MAP_PATH = "res://data/maze_30x30_level18_jacky.json"
		LANDMARKS = {
			"dwarf": {"row": 3, "col": 3, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"orc": {"row": 13, "col": 16, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"knight": {"row": 16, "col": 3, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"elf": {"row": 26, "col": 16, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
		}
		STATUE_BRICKS = {
			"dwarf": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"orc": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"knight": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"elf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress NE rows 5–9 cols 18–22 — east gate
		FORTRESS_ROW0 = 5
		FORTRESS_ROW1 = 9
		FORTRESS_COL0 = 18
		FORTRESS_COL1 = 22
		FORTRESS_ENTRANCE = "E"
	elif id == 21:
		## Display Level 17 — NW orc (13,3); NE knight (13,26); SW dwarf (26,13); SE elf (16,16)
		MAP_PATH = "res://data/maze_30x30_level17_jacky.json"
		LANDMARKS = {
			"orc": {"row": 13, "col": 3, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"knight": {"row": 13, "col": 26, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"dwarf": {"row": 26, "col": 13, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"elf": {"row": 16, "col": 16, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
		}
		STATUE_BRICKS = {
			"orc": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"knight": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"dwarf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"elf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress NW rows 5–9 cols 5–9 — east gate
		FORTRESS_ROW0 = 5
		FORTRESS_ROW1 = 9
		FORTRESS_COL0 = 5
		FORTRESS_COL1 = 9
		FORTRESS_ENTRANCE = "E"
	elif id == 20:
		## Display Level 16 — NW knight (13,13); NE elf (13,26); SW dwarf (26,13); SE orc (16,16)
		MAP_PATH = "res://data/maze_30x30_level16_jacky.json"
		LANDMARKS = {
			"knight": {"row": 13, "col": 13, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"elf": {"row": 13, "col": 26, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"dwarf": {"row": 26, "col": 13, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"orc": {"row": 16, "col": 16, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
		}
		STATUE_BRICKS = {
			"knight": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"elf": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"dwarf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"orc": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress SE rows 18–22 cols 20–24 — south gate
		FORTRESS_ROW0 = 18
		FORTRESS_ROW1 = 22
		FORTRESS_COL0 = 20
		FORTRESS_COL1 = 24
		FORTRESS_ENTRANCE = "S"
	elif id == 19:
		## Display Level 15 — NW orc (3,13); NE elf (13,16); SW knight (16,3); SE dwarf (26,26)
		MAP_PATH = "res://data/maze_30x30_level15_jacky.json"
		LANDMARKS = {
			"orc": {"row": 3, "col": 13, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"elf": {"row": 13, "col": 16, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"knight": {"row": 16, "col": 3, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"dwarf": {"row": 26, "col": 26, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
		}
		STATUE_BRICKS = {
			"orc": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"elf": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"knight": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"dwarf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress NW rows 7–11 cols 7–11 — west gate
		FORTRESS_ROW0 = 7
		FORTRESS_ROW1 = 11
		FORTRESS_COL0 = 7
		FORTRESS_COL1 = 11
		FORTRESS_ENTRANCE = "W"
	elif id == 18:
		## Display Level 14 — NW orc (3,3); NE elf (13,16); SW dwarf (26,13); SE knight (16,26)
		MAP_PATH = "res://data/maze_30x30_level14_jacky.json"
		LANDMARKS = {
			"orc": {"row": 3, "col": 3, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"elf": {"row": 13, "col": 16, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"dwarf": {"row": 26, "col": 13, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"knight": {"row": 16, "col": 26, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
		}
		STATUE_BRICKS = {
			"orc": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"elf": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"dwarf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"knight": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress NW rows 5–9 cols 7–11 — south gate
		FORTRESS_ROW0 = 5
		FORTRESS_ROW1 = 9
		FORTRESS_COL0 = 7
		FORTRESS_COL1 = 11
		FORTRESS_ENTRANCE = "S"
	elif id == 17:
		## Display Level 13 — NW orc (13,13); NE elf (3,16); SW knight (16,13); SE dwarf (16,16)
		MAP_PATH = "res://data/maze_30x30_level13_jacky.json"
		LANDMARKS = {
			"orc": {"row": 13, "col": 13, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"elf": {"row": 3, "col": 16, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"knight": {"row": 16, "col": 13, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"dwarf": {"row": 16, "col": 16, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
		}
		STATUE_BRICKS = {
			"orc": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"elf": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"knight": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"dwarf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress NW rows 7–11 cols 5–9 — north gate
		FORTRESS_ROW0 = 7
		FORTRESS_ROW1 = 11
		FORTRESS_COL0 = 5
		FORTRESS_COL1 = 9
		FORTRESS_ENTRANCE = "N"
	elif id == 16:
		## Display Level 12 — NW dwarf (3,3); NE elf (3,16); SW orc (16,3); SE knight (16,26)
		MAP_PATH = "res://data/maze_30x30_level12_jacky.json"
		LANDMARKS = {
			"dwarf": {"row": 3, "col": 3, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"elf": {"row": 3, "col": 16, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"orc": {"row": 16, "col": 3, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"knight": {"row": 16, "col": 26, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
		}
		STATUE_BRICKS = {
			"dwarf": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"elf": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"orc": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"knight": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress SW rows 18–22 cols 7–11 — south gate
		FORTRESS_ROW0 = 18
		FORTRESS_ROW1 = 22
		FORTRESS_COL0 = 7
		FORTRESS_COL1 = 11
		FORTRESS_ENTRANCE = "S"
	elif id == 15:
		## Display Level 11 — NW elf (3,13); NE orc (13,26); SW dwarf (26,13); SE knight (16,16)
		MAP_PATH = "res://data/maze_30x30_level11_jacky.json"
		LANDMARKS = {
			"elf": {"row": 3, "col": 13, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"orc": {"row": 13, "col": 26, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"dwarf": {"row": 26, "col": 13, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"knight": {"row": 16, "col": 16, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
		}
		STATUE_BRICKS = {
			"elf": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"orc": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"dwarf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"knight": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress NE rows 7–11 cols 18–22 — north gate
		FORTRESS_ROW0 = 7
		FORTRESS_ROW1 = 11
		FORTRESS_COL0 = 18
		FORTRESS_COL1 = 22
		FORTRESS_ENTRANCE = "N"
	elif id == 14:
		## Display Level 10 — NW orc (3,13); NE dwarf (3,16); SW knight (26,3); SE elf (26,26)
		MAP_PATH = "res://data/maze_30x30_level10_jacky.json"
		LANDMARKS = {
			"orc": {"row": 3, "col": 13, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"dwarf": {"row": 3, "col": 16, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"knight": {"row": 26, "col": 3, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"elf": {"row": 26, "col": 26, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
		}
		STATUE_BRICKS = {
			"orc": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"dwarf": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"knight": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"elf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress NW rows 7–11 cols 7–11 — west gate
		FORTRESS_ROW0 = 7
		FORTRESS_ROW1 = 11
		FORTRESS_COL0 = 7
		FORTRESS_COL1 = 11
		FORTRESS_ENTRANCE = "W"
	elif id == 13:
		## Display Level 9 — NW elf (3,13); NE knight (13,16); SW orc (16,3); SE dwarf (16,26)
		MAP_PATH = "res://data/maze_30x30_level9_jacky.json"
		LANDMARKS = {
			"elf": {"row": 3, "col": 13, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"knight": {"row": 13, "col": 16, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"orc": {"row": 16, "col": 3, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"dwarf": {"row": 16, "col": 26, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
		}
		STATUE_BRICKS = {
			"elf": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"knight": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"orc": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"dwarf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress SW rows 18–22 cols 7–11 — south gate
		FORTRESS_ROW0 = 18
		FORTRESS_ROW1 = 22
		FORTRESS_COL0 = 7
		FORTRESS_COL1 = 11
		FORTRESS_ENTRANCE = "S"
	elif id == 12:
		## Display Level 8 — NW dwarf (3,3); NE orc (13,26); SW elf (26,3); SE knight (26,16)
		MAP_PATH = "res://data/maze_30x30_level8_jacky.json"
		LANDMARKS = {
			"dwarf": {"row": 3, "col": 3, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"orc": {"row": 13, "col": 26, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"elf": {"row": 26, "col": 3, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"knight": {"row": 26, "col": 16, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
		}
		STATUE_BRICKS = {
			"dwarf": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"orc": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"elf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"knight": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress NE rows 7–11 cols 18–22 — north gate
		FORTRESS_ROW0 = 7
		FORTRESS_ROW1 = 11
		FORTRESS_COL0 = 18
		FORTRESS_COL1 = 22
		FORTRESS_ENTRANCE = "N"
	elif id == 11:
		## Display Level 7 — NW elf (13,3); NE dwarf (13,16); SW knight (26,3); SE orc (26,26)
		MAP_PATH = "res://data/maze_30x30_level7_jacky.json"
		LANDMARKS = {
			"elf": {"row": 13, "col": 3, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"dwarf": {"row": 13, "col": 16, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"knight": {"row": 26, "col": 3, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"orc": {"row": 26, "col": 26, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
		}
		STATUE_BRICKS = {
			"elf": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"dwarf": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"knight": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"orc": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress SE rows 20–24 cols 18–22 — north gate
		FORTRESS_ROW0 = 20
		FORTRESS_ROW1 = 24
		FORTRESS_COL0 = 18
		FORTRESS_COL1 = 22
		FORTRESS_ENTRANCE = "N"
	elif id == 10:
		## Display Level 6 — NW dwarf (3,3); NE knight (3,16); SW orc (16,3); SE elf (26,16)
		MAP_PATH = "res://data/maze_30x30_level6_jacky.json"
		LANDMARKS = {
			"dwarf": {"row": 3, "col": 3, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"knight": {"row": 3, "col": 16, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"orc": {"row": 16, "col": 3, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"elf": {"row": 26, "col": 16, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
		}
		STATUE_BRICKS = {
			"dwarf": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"knight": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"orc": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"elf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress SW rows 18–22 cols 7–11 — south gate
		FORTRESS_ROW0 = 18
		FORTRESS_ROW1 = 22
		FORTRESS_COL0 = 7
		FORTRESS_COL1 = 11
		FORTRESS_ENTRANCE = "S"
	elif id == 9:
		## Easy Level 5 — NW orc (13,13); NE knight (13,16); SW dwarf (16,13); SE elf (16,16)
		MAP_PATH = "res://data/maze_30x30_easy_level5_jacky.json"
		LANDMARKS = {
			"orc": {"row": 13, "col": 13, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"knight": {"row": 13, "col": 16, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"dwarf": {"row": 16, "col": 13, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"elf": {"row": 16, "col": 16, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
		}
		STATUE_BRICKS = {
			"orc": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"knight": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"dwarf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"elf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress NW rows 7–11 cols 5–9 — north gate
		FORTRESS_ROW0 = 7
		FORTRESS_ROW1 = 11
		FORTRESS_COL0 = 5
		FORTRESS_COL1 = 9
		FORTRESS_ENTRANCE = "N"
	elif id == 8:
		## Easy Level 4 — NW knight (13,3); NE elf (3,16); SW dwarf (26,3); SE orc (26,16)
		MAP_PATH = "res://data/maze_30x30_easy_level4_jacky.json"
		LANDMARKS = {
			"knight": {"row": 13, "col": 3, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"elf": {"row": 3, "col": 16, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"dwarf": {"row": 26, "col": 3, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"orc": {"row": 26, "col": 16, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
		}
		STATUE_BRICKS = {
			"knight": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"elf": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"dwarf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"orc": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress SE rows 18–22 cols 18–22 — east gate
		FORTRESS_ROW0 = 18
		FORTRESS_ROW1 = 22
		FORTRESS_COL0 = 18
		FORTRESS_COL1 = 22
		FORTRESS_ENTRANCE = "E"
	elif id == 7:
		## Easy Level 3 — NW orc (3,3); NE knight (3,16); SW dwarf (26,13); SE elf (16,26)
		MAP_PATH = "res://data/maze_30x30_easy_level3_jacky.json"
		LANDMARKS = {
			"orc": {"row": 3, "col": 3, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"knight": {"row": 3, "col": 16, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"dwarf": {"row": 26, "col": 13, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"elf": {"row": 16, "col": 26, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
		}
		STATUE_BRICKS = {
			"orc": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"knight": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"dwarf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"elf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress NW rows 5–9 cols 7–11 — south gate
		FORTRESS_ROW0 = 5
		FORTRESS_ROW1 = 9
		FORTRESS_COL0 = 7
		FORTRESS_COL1 = 11
		FORTRESS_ENTRANCE = "S"
	elif id == 6:
		## Easy Level 2 — NW knight (13,3); NE elf (13,16); SW dwarf (26,3); SE orc (16,26)
		MAP_PATH = "res://data/maze_30x30_easy_level2_jacky.json"
		LANDMARKS = {
			"knight": {"row": 13, "col": 3, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"elf": {"row": 13, "col": 16, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"dwarf": {"row": 26, "col": 3, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"orc": {"row": 16, "col": 26, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
		}
		STATUE_BRICKS = {
			"knight": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"elf": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"dwarf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"orc": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress SE rows 20–24 cols 20–24 — west gate
		FORTRESS_ROW0 = 20
		FORTRESS_ROW1 = 24
		FORTRESS_COL0 = 20
		FORTRESS_COL1 = 24
		FORTRESS_ENTRANCE = "W"
	elif id == 5:
		MAP_PATH = "res://data/maze_30x30_level5_jacky.json"
		## NW elf (3,13); NE knight (13,16); SW orc (26,3); SE dwarf (16,26)
		LANDMARKS = {
			"elf": {"row": 3, "col": 13, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"knight": {"row": 13, "col": 16, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"orc": {"row": 26, "col": 3, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"dwarf": {"row": 16, "col": 26, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
		}
		STATUE_BRICKS = {
			"elf": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"knight": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"orc": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"dwarf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress SW rows 18–22 cols 5–9 — east gate
		FORTRESS_ROW0 = 18
		FORTRESS_ROW1 = 22
		FORTRESS_COL0 = 5
		FORTRESS_COL1 = 9
		FORTRESS_ENTRANCE = "E"
	elif id == 4:
		MAP_PATH = "res://data/maze_30x30_level4_jacky.json"
		## NW dwarf (13,3); NE orc (3,26); SW elf (16,13); SE knight (26,26)
		LANDMARKS = {
			"dwarf": {"row": 13, "col": 3, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"orc": {"row": 3, "col": 26, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"elf": {"row": 16, "col": 13, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"knight": {"row": 26, "col": 26, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
		}
		STATUE_BRICKS = {
			"dwarf": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"orc": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"elf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"knight": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress NE rows 7–11 cols 20–24 — west gate
		FORTRESS_ROW0 = 7
		FORTRESS_ROW1 = 11
		FORTRESS_COL0 = 20
		FORTRESS_COL1 = 24
		FORTRESS_ENTRANCE = "W"
	elif id == 3:
		MAP_PATH = "res://data/maze_30x30_level3_jacky.json"
		## NW knight (3,13); NE orc (13,16); SW dwarf (26,3); SE elf (26,16)
		LANDMARKS = {
			"knight": {"row": 3, "col": 13, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"orc": {"row": 13, "col": 16, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"dwarf": {"row": 26, "col": 3, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"elf": {"row": 26, "col": 16, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
		}
		STATUE_BRICKS = {
			"knight": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"orc": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"dwarf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"elf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress NE rows 5–9 cols 18–22 — east gate
		FORTRESS_ROW0 = 5
		FORTRESS_ROW1 = 9
		FORTRESS_COL0 = 18
		FORTRESS_COL1 = 22
		FORTRESS_ENTRANCE = "E"
	elif id == 2:
		MAP_PATH = "res://data/maze_30x30_level2_jacky.json"
		## NW orc (3,3); NE knight (3,16); SW dwarf (26,13); SE elf (16,16)
		LANDMARKS = {
			"orc": {"row": 3, "col": 3, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"knight": {"row": 3, "col": 16, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"dwarf": {"row": 26, "col": 13, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
			"elf": {"row": 16, "col": 16, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
		}
		STATUE_BRICKS = {
			"orc": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"knight": {"r0": 2, "r1": 14, "c0": 15, "c1": 27}, ## NE
			"dwarf": {"r0": 15, "r1": 27, "c0": 2, "c1": 14}, ## SW
			"elf": {"r0": 15, "r1": 27, "c0": 15, "c1": 27}, ## SE
		}
		## Fortress NW rows 5–9 cols 7–11 (south gate)
		FORTRESS_ROW0 = 5
		FORTRESS_ROW1 = 9
		FORTRESS_COL0 = 7
		FORTRESS_COL1 = 11
		FORTRESS_ENTRANCE = "S"
	else:
		MAP_PATH = "res://data/maze_30x30_jacky.json"
		LANDMARKS = {
			"elf": {"row": 13, "col": 13, "path": "res://assets/2d/sprite_elf_head_1x1.png", "label": "elf"},
			"orc": {"row": 3, "col": 16, "path": "res://assets/2d/sprite_orc_head_1x1.png", "label": "orc"},
			"knight": {"row": 26, "col": 16, "path": "res://assets/2d/sprite_knight_head_1x1.png", "label": "knight"},
			"dwarf": {"row": 26, "col": 3, "path": "res://assets/2d/sprite_dwarf_head_1x1.png", "label": "dwarf"},
		}
		STATUE_BRICKS = {
			"elf": {"r0": 2, "r1": 14, "c0": 2, "c1": 14}, ## NW
			"orc": {"r0": 2, "r1": 14, "c0": 16, "c1": 28}, ## NE
			"dwarf": {"r0": 16, "r1": 28, "c0": 2, "c1": 14}, ## SW
			"knight": {"r0": 16, "r1": 28, "c0": 16, "c1": 28}, ## SE
		}
		FORTRESS_ROW0 = 5
		FORTRESS_ROW1 = 9
		FORTRESS_COL0 = 20
		FORTRESS_COL1 = 24
		FORTRESS_ENTRANCE = "S"
	print("MAZE2D_DATA_LEVEL %d display=%d map=%s fortress=rows%d-%d cols%d-%d entrance=%s" % [
		level_id, display_level_number(), MAP_PATH, FORTRESS_ROW0, FORTRESS_ROW1, FORTRESS_COL0, FORTRESS_COL1, FORTRESS_ENTRANCE
	])


## Requested fortress texture for current FORTRESS_ENTRANCE (may be missing on disk).
static func fortress_sprite_path() -> String:
	match FORTRESS_ENTRANCE:
		"E":
			return FORTRESS_SPRITE_E
		"W":
			return FORTRESS_SPRITE_W
		"N":
			return FORTRESS_SPRITE_N
		_:
			return FORTRESS_SPRITE_S


## Load path: requested art if present, else south-gate fallback.
static func fortress_sprite_path_resolved() -> String:
	var requested := fortress_sprite_path()
	var abs_path := ProjectSettings.globalize_path(requested)
	if FileAccess.file_exists(abs_path) or ResourceLoader.exists(requested):
		return requested
	if requested != FORTRESS_SPRITE_S:
		push_warning("Fortress sprite missing for entrance %s: %s — fallback south" % [
			FORTRESS_ENTRANCE, requested
		])
		print("FORTRESS_SPRITE_MISSING %s" % FORTRESS_ENTRANCE)
	return FORTRESS_SPRITE_S


static func has_next_level(after_id: int = -1) -> bool:
	var cur: int = level_id if after_id < 0 else after_id
	if not NEXT_LEVEL.has(cur):
		return false
	return int(NEXT_LEVEL[cur]) > 0


static func next_level_id() -> int:
	if not NEXT_LEVEL.has(level_id):
		return 0
	return int(NEXT_LEVEL[level_id])


static func load_matrix() -> Array:
	var f := FileAccess.open(MAP_PATH, FileAccess.READ)
	if f == null:
		push_error("Maze2DData: cannot open %s" % MAP_PATH)
		return []
	var data = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY or not data.has("matrix"):
		push_error("Maze2DData: bad JSON")
		return []
	return data["matrix"] as Array


static func cell_center_px(row: int, col: int) -> Vector2:
	return Vector2((col + 0.5) * CELL_SIZE, (row + 0.5) * CELL_SIZE)


static func in_bounds(row: int, col: int) -> bool:
	return row >= 0 and row < SIZE and col >= 0 and col < SIZE


static func is_fortress_cell(row: int, col: int) -> bool:
	return (
		row >= FORTRESS_ROW0 and row <= FORTRESS_ROW1
		and col >= FORTRESS_COL0 and col <= FORTRESS_COL1
	)


static func statue_key_at(row: int, col: int) -> String:
	for key in LANDMARKS:
		var info: Dictionary = LANDMARKS[key]
		if int(info["row"]) == row and int(info["col"]) == col:
			return str(key)
	return ""


static func is_statue_cell(row: int, col: int) -> bool:
	return statue_key_at(row, col) != ""


## Walkable: in bounds, not a statue, path (0) OR fortress occupancy.
static func can_walk(matrix: Array, row: int, col: int) -> bool:
	if not in_bounds(row, col):
		return false
	if is_statue_cell(row, col):
		return false
	if is_fortress_cell(row, col):
		return true
	return int(matrix[row][col]) == 0
