extends SceneTree
## Generates the mothership's own art (Draft 70; status: placeholder in the
## manifest): the deck with a machine for each function (480x212, shown at 2x)
## and the small interface icons (12px frames, UiIcons.NAMES order). Made
## in-house so the interface stays consistent. Deterministic. It reads the loot
## icons and the ship, so run it after gen_loot_art.gd and gen_entry_art.gd:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_deck_art.gd

const OUT := "res://assets/art/ui/"
const LOOT := "res://assets/art/loot/loot_icons.png"
const SHIP := "res://assets/art/entry/ship.png"
const WIDE := 480
const TALL := 212
const FLOOR := 176
const SHADOW := "0c0d0f"
const CREAM := "f1e8d2"
const YELLOW := "ffd60a"
const RED := "e01e2b"
const STEEL := "8d949c"
const INK := "14120f"
## The letters of the icons below.
const COLOURS := {
	"k": "14120f",
	"w": "f1e8d2",
	"g": "8d949c",
	"d": "4a5258",
	"y": "ffd60a",
	"o": "e08a2b",
	"r": "e01e2b",
	"b": "6fd3ff",
	"t": "35d6a9",
	"v": "c9a7ff",
	"n": "8a5a34",
	"p": "e2a59b",
}
const ICONS := {
	"shop": [
		"..........",
		"kkk.......",
		"kwwkkkkkkk",
		".kwkggggdk",
		"..kgwgwgdk",
		"..kggggggk",
		"..kgwgwgk.",
		"..kkkkkkk.",
		"..kwk.kwk.",
		"...k...k..",
	],
	"quest": [
		"....rr....",
		".kkkrrkkk.",
		".kwwwwwwk.",
		".kwkkkkwk.",
		".kwwwwwwk.",
		".kwkkkwwk.",
		".kwwwwwwk.",
		".kwttwwwk.",
		".kwwwwwwk.",
		".kkkkkkkk.",
	],
	"bench": [
		".kkkkkkk..",
		"kgggggwgk.",
		"kgdddddgkk",
		".kkknnkkgk",
		"...knnk.k.",
		"...knnk...",
		"...knnk...",
		"...knnk...",
		"...knnk...",
		"...kkkk...",
	],
	"up": [
		"kkkkkkkkkk",
		"kggggggggk",
		"kgkkyykkgk",
		"kgkyyyykgk",
		"kgyyyyyygk",
		"kgkkyykkgk",
		"kgkkyykkgk",
		"kggggggggk",
		"kkkkkkkkkk",
		".ky.kk.yk.",
	],
	"altar": [
		"....y.....",
		"...yoy....",
		"...yoy....",
		"....y.....",
		"...kwk....",
		"...kwk....",
		"...kwwk...",
		"...kwk....",
		".kkkwkkkk.",
		".kgggggdk.",
	],
	"launch": [
		"....kk....",
		"...kwwk...",
		"...kbbk...",
		"..kgwwgk..",
		"..kgwwgk..",
		".kggwwggk.",
		"kgdgwwgdgk",
		"kkkkggkkkk",
		"...yooy...",
		"....yy....",
	],
	"pod": [
		"kkkkkkkkkk",
		"kggkggkggk",
		"kggkggkggk",
		"kkkkkkkkkk",
		"kggkyykyyk",
		"kggkyykyyk",
		"kkkkkkkkkk",
		"kyykyykyyk",
		"kyykyykyyk",
		"kkkkkkkkkk",
	],
	"read": [
		"kkkkkkkkkk",
		"kggggggggk",
		"kgkkkkkkgk",
		"kgktkkkkgk",
		"kgkktktkgk",
		"kgkkktkkgk",
		"kggggggggk",
		"kkkkkkkkkk",
		"...kggk...",
		"..kkkkkk..",
	],
	"buff": [
		"....kk....",
		"...kyyk...",
		"..kyyyyk..",
		".kyyyyyyk.",
		".kkkyykkk.",
		"..kkyykk..",
		".kkyyyykk.",
		".kyykkyyk.",
		".kkk..kkk.",
		"..........",
	],
	"air": [
		"...kkkk...",
		"...kggk...",
		"..kkkkkk..",
		"..kbbwbk..",
		"..kbbwbk..",
		"..kbbbbk..",
		"..kwwwwk..",
		"..kbbbbk..",
		"..kbbbbk..",
		"..kkkkkk..",
	],
	"sock": [
		"..kkkkkk..",
		".kppppppk.",
		"kppkkkkppk",
		"kpkddddkpk",
		"kpkdyydkpk",
		"kpkdyydkpk",
		"kpkddddkpk",
		"kppkkkkppk",
		".kppppppk.",
		"..kkkkkk..",
	],
	"dual": [
		"kkkkkkkk..",
		"kgggggwk..",
		"kkkkggkk..",
		"...knnk...",
		"...kkkk...",
		"..kkkkkkkk",
		"..kwgggggk",
		"..kkggkkkk",
		"...knnk...",
		"...kkkk...",
	],
	"lock": [
		"...kkkk...",
		"..kggggk..",
		"..kgkkgk..",
		"..kgkkgk..",
		".kkkkkkkk.",
		".kyyyyyyk.",
		".kyykkyyk.",
		".kyykkyyk.",
		".kyyyyyyk.",
		".kkkkkkkk.",
	],
	"tick": [
		"..........",
		"........kk",
		".......ktk",
		"......kttk",
		"kk...kttk.",
		"ktk.kttk..",
		"kttkttk...",
		".kttttk...",
		"..kttk....",
		"...kk.....",
	],
}

var _deck: Image
var _loot: Image
var _dice := RandomNumberGenerator.new()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_loot = _read(LOOT)
	_dice.seed = 4
	_save(_icons(), "ui_icons.png")
	_deck = Image.create_empty(WIDE, TALL, false, Image.FORMAT_RGBA8)
	_room()
	_shop()
	_quest_board()
	_bench()
	_console()
	_altar()
	_launch_bay()
	_save(_deck, "deck.png")
	print("deck art written to ", OUT)
	quit()


static func _read(path: String) -> Image:
	var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	image.convert(Image.FORMAT_RGBA8)
	return image


static func _save(image: Image, file: String) -> void:
	image.save_png(ProjectSettings.globalize_path(OUT + file))


func _icons() -> Image:
	var side: int = UiIcons.FRAME
	var sheet := Image.create_empty(side * UiIcons.NAMES.size(), side, false, Image.FORMAT_RGBA8)
	for k: int in UiIcons.NAMES.size():
		_stamp(sheet, UiIcons.NAMES[k], Vector2i(k * side + 1, 1))
	return sheet


static func _stamp(on: Image, icon: String, at: Vector2i) -> void:
	var rows: Array = ICONS[icon]
	for y: int in rows.size():
		for x: int in (rows[y] as String).length():
			var letter: String = rows[y][x]
			if letter != ".":
				on.set_pixel(at.x + x, at.y + y, Color(COLOURS[letter]))

# --- Brushes ---


func _fill(x: int, y: int, wide: int, tall: int, colour: String) -> void:
	_deck.fill_rect(Rect2i(x, y, wide, tall), Color(colour))


## A block with a dark outline, a lit top left and a dark bottom right.
func _block(
	x: int,
	y: int,
	wide: int,
	tall: int,
	colour: String,
	lit: String = "",
	dark: String = "",
) -> void:
	_fill(x - 1, y - 1, wide + 2, tall + 2, SHADOW)
	_fill(x, y, wide, tall, colour)
	if not lit.is_empty():
		_fill(x, y, wide, 1, lit)
		_fill(x, y, 1, tall, lit)
	if not dark.is_empty():
		_fill(x, y + tall - 1, wide, 1, dark)
		_fill(x + wide - 1, y, 1, tall, dark)


func _item(id: String, x: int, y: int) -> void:
	var from := Rect2i(LootIcons.frame(id) * LootIcons.FRAME, 0, LootIcons.FRAME, LootIcons.FRAME)
	_deck.blend_rect(_loot, from, Vector2i(x, y))


## A stepped, dithered pool of light.
func _glow(cx: int, cy: int, reach: int, colour: String, strength: float) -> void:
	for y: int in range(maxi(0, cy - reach), mini(TALL, cy + reach)):
		for x: int in range(maxi(0, cx - reach), mini(WIDE, cx + reach)):
			var far: float = Vector2(x - cx, y - cy).length() / reach
			if far >= 1.0:
				continue
			var step: float = floorf((1.0 - far) * 5.0 + ((x + y) % 2) * 0.5) / 5.0
			_deck.set_pixel(x, y, _deck.get_pixel(x, y).lerp(Color(colour), strength * step))


## The dark a machine throws on the floor.
func _shade(x: int, wide: int) -> void:
	_fill(x, FLOOR + 1, wide, 3, "17191c")

# --- The room ---


func _room() -> void:
	for x: int in range(0, WIDE, 40):
		_fill(x, 0, 40, FLOOR, "23272b" if (x / 40) % 2 == 1 else "25292d")
		_fill(x, 0, 1, FLOOR, "181b1e")
		_fill(x + 1, 0, 1, FLOOR, "30363b")
		for y: int in [26, 150]:
			_fill(x + 4, y, 2, 2, "3d4449")
			_fill(x + 34, y, 2, 2, "3d4449")
	_fill(0, 0, WIDE, 12, "17191c")
	_fill(0, 12, WIDE, 1, "3d4449")
	_fill(0, 4, WIDE, 3, "2f3539")
	_fill(0, 9, WIDE, 2, "4a3428")
	for x: int in range(18, WIDE, 60):
		_fill(x, 3, 3, 9, "3d4449")
	_fill(0, FLOOR - 22, WIDE, 1, "181b1e")
	_fill(0, FLOOR - 21, WIDE, 21, "1f2326")
	_floor()
	var lamps: Array[Array] = [
		[46, YELLOW],
		[140, CREAM],
		[229, "e08a2b"],
		[306, "6fd3ff"],
		[369, RED],
		[440, YELLOW],
	]
	for lamp: Array in lamps:
		_glow(lamp[0], 96, 66, lamp[1], 0.3)


## Deck plates running away from you.
func _floor() -> void:
	_fill(0, FLOOR, WIDE, TALL - FLOOR, "2c3035")
	_fill(0, FLOOR, WIDE, 1, "4a5258")
	for k: int in range(-10, 50):
		for y: int in range(FLOOR + 2, TALL):
			var x: int = int(240 + (k * 16 - 224) * (1.0 + (y - FLOOR) / 60.0))
			if x >= 0 and x < WIDE:
				_deck.set_pixel(x, y, Color("23272b"))
	_fill(0, 184, WIDE, 1, "23272b")
	_fill(0, 196, WIDE, 1, "23272b")

# --- The machines, left to right ---


func _shop() -> void:
	_shade(10, 74)
	_block(12, 56, 70, 122, "a3121c", RED, "5a1218")
	_block(18, 64, 44, 88, "101418")
	var shelves: Array[Array] = [
		["helmet_rare", "armour_rare"],
		["scrap_plating", "reagent_vial"],
		["stim", "grenade"],
		["quick_feed", "adrenal_common"],
	]
	for k: int in shelves.size():
		for n: int in 2:
			_item(shelves[k][n], 22 + n * 20, 66 + k * 22)
		_fill(18, 83 + k * 22, 44, 2, STEEL)
		for n: int in 2:
			_fill(26 + n * 20, 83 + k * 22, 6, 2, YELLOW)
	_block(66, 68, 12, 10, INK)
	_fill(68, 71, 8, 2, "c9a7ff")
	for row: int in 3:
		for column: int in 2:
			_fill(67 + column * 6, 84 + row * 6, 4, 4, CREAM)
	_fill(70, 106, 2, 8, INK)
	_block(20, 158, 40, 12, SHADOW)
	_fill(20, 58, 40, 3, YELLOW)


func _quest_board() -> void:
	_block(98, 58, 84, 86, "6b4327", "8a5a34", "4a2c18")
	_fill(102, 62, 76, 78, "9a6b41")
	for k: int in 160:
		_fill(_dice.randi_range(102, 177), _dice.randi_range(62, 139), 1, 1, "86592f")
	_note(105, 67, 22, 28)
	_note(131, 65, 20, 24)
	_note(154, 69, 21, 28)
	_note(107, 100, 20, 34, "cdbd92")
	_note(132, 95, 20, 28)
	_fill(134, 115, 16, 5, "35d6a9")
	_note(155, 103, 20, 30)
	_fill(110, 144, 4, 32, "3d4449")
	_fill(166, 144, 4, 32, "3d4449")


func _note(x: int, y: int, wide: int, tall: int, colour: String = CREAM) -> void:
	_fill(x + 1, y + 1, wide, tall, "5e3c20")
	_fill(x, y, wide, tall, colour)
	_fill(x + wide / 2 - 1, y - 1, 3, 3, RED)
	for line: int in range(y + 5, y + tall - 3, 3):
		_fill(x + 3, line, _dice.randi_range(wide / 2, wide - 6), 1, "a99f88")


func _bench() -> void:
	_shade(194, 70)
	_block(196, 60, 66, 50, "2a2f33", "3d4449")
	for x: int in range(200, 260, 5):
		for y: int in range(64, 108, 5):
			_fill(x, y, 1, 1, INK)
	_item("shotgun", 200, 64)
	_item("rifle", 222, 72)
	_stamp(_deck, "bench", Vector2i(246, 66))
	_item("rail_lance", 204, 88)
	_item("long_barrel", 240, 88)
	_block(194, 132, 70, 6, "b87e46", "d79b5c", "7a4e29")
	_block(198, 139, 8, 38, "5b646c")
	_block(252, 139, 8, 38, "5b646c")
	_block(208, 144, 42, 14, "3a4045", "4a5258")
	_fill(226, 150, 6, 2, YELLOW)
	_block(198, 124, 18, 7, STEEL, "c0c6cc")
	_fill(203, 120, 8, 4, "5b646c")
	_item("gyro_core", 222, 117)
	_block(244, 122, 14, 9, "e08a2b", YELLOW)


## The upgrades: a console that takes cartridges, with one sticking out of it.
func _console() -> void:
	_shade(272, 68)
	_fill(300, 12, 4, 60, INK)
	_fill(308, 12, 3, 60, "8a5a34")
	_block(286, 48, 40, 26, STEEL, "c0c6cc", "5b646c")
	for k: int in 5:
		_fill(290 + k * 7, 50, 3, 5, "5b646c")
	_block(291, 57, 30, 17, CREAM)
	_item("heart_common", 298, 57)
	_block(274, 72, 64, 105, "4a5258", STEEL, "2a2f33")
	_fill(280, 72, 52, 4, "0a0d10")
	_block(279, 80, 54, 14, INK)
	_fill(282, 83, 26, 3, "35d6a9")
	_fill(282, 88, 18, 2, "35d6a9")
	_fill(326, 83, 4, 4, RED)
	var filled: Array[int] = [0, 2, 3, 4]
	var labels: Array[String] = ["", "e2a59b", "6fd3ff", YELLOW]
	for row: int in filled.size():
		var y: int = 99 + row * 19
		_fill(279, y + 12, 54, 4, "0a0d10")
		for k: int in filled[row]:
			_block(281 + k * 13, y + 2, 10, 11, STEEL, "c0c6cc")
			_fill(283 + k * 13, y + 5, 6, 6, labels[row])
		if row == 0:
			for k: int in 4:
				_fill(281 + k * 13, y + 12, 10, 3, "2a2f33")
		_fill(279, y + 14, 54, 2, "5b646c")


func _altar() -> void:
	_shade(346, 46)
	_block(350, 146, 38, 30, "4a413c", "6b5e57", "221e1d")
	_block(346, 140, 46, 6, "6b5e57", "8a7a70")
	_fill(362, 152, 14, 14, "221e1d")
	_fill(364, 154, 10, 10, "5a1218")
	var candles: Array[Vector2i] = [
		Vector2i(349, 16),
		Vector2i(357, 9),
		Vector2i(377, 11),
		Vector2i(385, 18),
	]
	for candle: Vector2i in candles:
		_block(candle.x, 139 - candle.y, 4, candle.y, CREAM, "ffffff")
		_fill(candle.x + 1, 134 - candle.y, 2, 4, YELLOW)
		_glow(candle.x + 2, 134 - candle.y, 14, "ff9a3c", 0.45)
	_item("black_heart", 361, 120)
	_block(354, 60, 30, 42, "221e1d", "4a413c")
	_fill(357, 63, 24, 36, "5a1218")
	_item("part_rust", 361, 72)


func _launch_bay() -> void:
	_block(404, 46, 72, 131, "3d4449", "5b646c")
	for x: int in range(404, 476):
		for y: int in range(46, 52):
			var lit: bool = posmod(x + y - 451, 12) < 6
			_deck.set_pixel(x, y, Color(YELLOW if lit else INK))
	_block(410, 56, 60, 121, "0a0d14")
	var lights: Array[String] = [CREAM, "6fd3ff", STEEL]
	for k: int in 46:
		var light: String = lights[_dice.randi_range(0, 2)]
		_fill(_dice.randi_range(411, 468), _dice.randi_range(57, 156), 1, 1, light)
	_block(414, 70, 22, 9, "30363b", "4a5258")
	_block(432, 74, 10, 5, "30363b")
	var ship: Image = _read(SHIP).get_region(Rect2i(0, 0, 32, 32))
	ship.resize(64, 64, Image.INTERPOLATE_NEAREST)
	_deck.blend_rect(ship, Rect2i(0, 0, 64, 64), Vector2i(408, 92))
	_block(414, 158, 52, 18, "5b646c", STEEL)
	for x: int in range(416, 464, 8):
		_fill(x, 161, 4, 12, YELLOW)
