extends SceneTree
## Generates the mothership's own art (Draft 70; status: placeholder in the
## manifest): the deck with a machine for each function (480x270, shown at 2x)
## and the small interface icons (12px frames, UiIcons.NAMES order). Made
## in-house so the interface stays consistent. Deterministic. It reads the loot
## icons and the ship, so run it after gen_loot_art.gd and gen_entry_art.gd:
##   & $env:GODOT_BIN --headless --path godot -s ..\tools\gen_deck_art.gd

const OUT := "res://assets/art/ui/"
const LOOT := "res://assets/art/loot/loot_icons.png"
const SHIP := "res://assets/art/entry/ship.png"
const WIDE := 480
const TALL := 270
## The floor the machines stand on, and the room inside the hull.
const FLOOR := 198
const ROOM := Rect2i(24, 46, 434, 162)
const HULL_TOP := 36
const HULL_FOOT := 217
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
	_space()
	_hull()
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

# --- The ship ---


func _space() -> void:
	_fill(0, 0, WIDE, TALL, "07090d")
	var lights: Array[String] = [CREAM, "6fd3ff", STEEL, "4a5258", "4a5258"]
	for k: int in 190:
		var light: String = lights[_dice.randi_range(0, lights.size() - 1)]
		_fill(_dice.randi_range(0, WIDE - 1), _dice.randi_range(0, TALL - 1), 1, 1, light)


## The mothership cut open: engines on the left, the nose on the right.
func _hull() -> void:
	for y: int in [58, 114, 170]:
		_glow(4, y + 13, 26, "ff9a3c", 0.7)
		_block(3, y, 14, 26, "30363b", "4a5258", "17191c")
		_fill(2, y + 3, 3, 20, "ff9a3c")
		_fill(2, y + 8, 2, 10, YELLOW)
	_block(150, HULL_TOP - 10, 150, 14, "3d4449", "5b646c")
	for x: int in range(160, 290, 13):
		_fill(x, HULL_TOP - 6, 8, 3, "6fd3ff" if x % 3 else "2b4a78")
	_fill(318, HULL_TOP - 22, 2, 24, "5b646c")
	_fill(312, HULL_TOP - 16, 14, 1, "5b646c")
	_fill(318, HULL_TOP - 24, 2, 2, RED)
	for y: int in range(HULL_TOP - 1, HULL_FOOT + 2):
		var cut: int = maxi(0, 7 - mini(y - HULL_TOP, HULL_FOOT - y))
		var nose: int = int(9.0 * (1.0 - absf(y - 126.5) / 90.5))
		_fill(13 + cut, y, 453 + nose - cut * 2, 1, SHADOW)
	for y: int in range(HULL_TOP, HULL_FOOT + 1):
		var cut: int = maxi(0, 7 - mini(y - HULL_TOP, HULL_FOOT - y))
		var nose: int = int(9.0 * (1.0 - absf(y - 126.5) / 90.5))
		var plate: String = "5b646c" if y == HULL_TOP else ("30363b" if y > 211 else "4a5258")
		_fill(14 + cut, y, 451 + nose - cut * 2, 1, plate)
	for x: int in range(54, 450, 44):
		for y: int in [HULL_TOP, ROOM.end.y]:
			_fill(x, y + 1, 1, 8, "30363b")
			_fill(x + 5, y + 4, 2, 2, STEEL)


func _room() -> void:
	_fill(ROOM.position.x - 1, ROOM.position.y - 1, ROOM.size.x + 2, ROOM.size.y + 2, SHADOW)
	for x: int in range(ROOM.position.x, ROOM.end.x, 40):
		var wide: int = mini(40, ROOM.end.x - x)
		_fill(x, ROOM.position.y, wide, ROOM.size.y, "23272b")
		_fill(x, ROOM.position.y, 1, ROOM.size.y, "1c2023")
	_fill(ROOM.position.x, ROOM.position.y, ROOM.size.x, 3, "17191c")
	_fill(ROOM.position.x, FLOOR - 21, ROOM.size.x, 21, "1f2326")
	_fill(ROOM.position.x, FLOOR, ROOM.size.x, 10, "2c3035")
	_fill(ROOM.position.x, FLOOR, ROOM.size.x, 1, "4a5258")
	var lamps: Array[Array] = [
		[60, YELLOW],
		[135, "e08a2b"],
		[210, CREAM],
		[276, "6fd3ff"],
		[333, RED],
	]
	for lamp: Array in lamps:
		_glow(lamp[0], 122, 50, lamp[1], 0.2)

# --- The machines, left to right ---


func _shop() -> void:
	_shade(26, 68)
	_block(28, 78, 64, 122, "a3121c", RED, "5a1218")
	_block(33, 86, 42, 88, "101418")
	var shelves: Array[Array] = [
		["helmet_rare", "armour_rare"],
		["scrap_plating", "reagent_vial"],
		["stim", "grenade"],
		["quick_feed", "adrenal_common"],
	]
	for k: int in shelves.size():
		for n: int in 2:
			_item(shelves[k][n], 36 + n * 20, 88 + k * 22)
		_fill(33, 105 + k * 22, 42, 2, STEEL)
		for n: int in 2:
			_fill(40 + n * 20, 105 + k * 22, 6, 2, YELLOW)
	_block(78, 90, 11, 10, INK)
	_fill(80, 93, 7, 2, "c9a7ff")
	for row: int in 3:
		for column: int in 2:
			_fill(79 + column * 5, 106 + row * 6, 4, 4, CREAM)
	_fill(82, 128, 2, 8, INK)
	_block(35, 180, 38, 12, SHADOW)
	_fill(35, 80, 38, 3, YELLOW)


func _quest_board() -> void:
	_block(98, 80, 74, 86, "6b4327", "8a5a34", "4a2c18")
	_fill(102, 84, 66, 78, "9a6b41")
	for k: int in 140:
		_fill(_dice.randi_range(102, 167), _dice.randi_range(84, 161), 1, 1, "86592f")
	_note(104, 89, 18, 28)
	_note(126, 87, 18, 24)
	_note(148, 91, 18, 28)
	_note(105, 122, 18, 34, "cdbd92")
	_note(127, 117, 18, 28)
	_fill(129, 137, 14, 5, "35d6a9")
	_note(148, 125, 18, 30)
	_fill(108, 166, 4, 32, "3d4449")
	_fill(158, 166, 4, 32, "3d4449")


func _note(x: int, y: int, wide: int, tall: int, colour: String = CREAM) -> void:
	_fill(x + 1, y + 1, wide, tall, "5e3c20")
	_fill(x, y, wide, tall, colour)
	_fill(x + wide / 2 - 1, y - 1, 3, 3, RED)
	for line: int in range(y + 5, y + tall - 3, 3):
		_fill(x + 3, line, _dice.randi_range(wide / 2, wide - 6), 1, "a99f88")


func _bench() -> void:
	_shade(178, 64)
	_block(180, 82, 60, 50, "2a2f33", "3d4449")
	for x: int in range(184, 238, 5):
		for y: int in range(86, 130, 5):
			_fill(x, y, 1, 1, INK)
	_item("shotgun", 183, 86)
	_item("rifle", 203, 94)
	_stamp(_deck, "bench", Vector2i(225, 88))
	_item("rail_lance", 186, 110)
	_item("long_barrel", 219, 110)
	_block(178, 154, 64, 6, "b87e46", "d79b5c", "7a4e29")
	_block(182, 161, 8, 38, "5b646c")
	_block(230, 161, 8, 38, "5b646c")
	_block(192, 166, 36, 14, "3a4045", "4a5258")
	_fill(207, 172, 6, 2, YELLOW)
	_block(181, 146, 18, 7, STEEL, "c0c6cc")
	_fill(186, 142, 8, 4, "5b646c")
	_item("gyro_core", 203, 139)
	_block(224, 144, 14, 9, "e08a2b", YELLOW)


## The upgrades: a console that takes cartridges, with one sticking out of it.
func _console() -> void:
	_shade(247, 58)
	_block(258, 70, 36, 26, STEEL, "c0c6cc", "5b646c")
	for k: int in 4:
		_fill(262 + k * 8, 72, 3, 5, "5b646c")
	_block(262, 79, 28, 17, CREAM)
	_item("heart_common", 268, 79)
	_block(249, 94, 54, 105, "4a5258", STEEL, "2a2f33")
	_fill(255, 94, 42, 4, "0a0d10")
	_block(254, 102, 44, 14, INK)
	_fill(257, 105, 22, 3, "35d6a9")
	_fill(257, 110, 15, 2, "35d6a9")
	_fill(291, 105, 4, 4, RED)
	var labels: Array[String] = ["", "e2a59b", "6fd3ff", YELLOW]
	for row: int in labels.size():
		var y: int = 121 + row * 19
		_fill(254, y + 12, 44, 4, "0a0d10")
		for k: int in row:
			_block(257 + k * 14, y + 2, 10, 11, STEEL, "c0c6cc")
			_fill(259 + k * 14, y + 5, 6, 6, labels[row])
		_fill(254, y + 14, 44, 2, "5b646c")


func _altar() -> void:
	_shade(310, 46)
	_block(314, 168, 38, 30, "4a413c", "6b5e57", "221e1d")
	_block(310, 162, 46, 6, "6b5e57", "8a7a70")
	_fill(326, 174, 14, 14, "221e1d")
	_fill(328, 176, 10, 10, "5a1218")
	var candles: Array[Vector2i] = [
		Vector2i(313, 16),
		Vector2i(321, 9),
		Vector2i(341, 11),
		Vector2i(349, 18),
	]
	for candle: Vector2i in candles:
		_block(candle.x, 161 - candle.y, 4, candle.y, CREAM, "ffffff")
		_fill(candle.x + 1, 156 - candle.y, 2, 4, YELLOW)
		_glow(candle.x + 2, 156 - candle.y, 14, "ff9a3c", 0.4)
	_item("black_heart", 325, 142)
	_block(318, 82, 30, 42, "221e1d", "4a413c")
	_fill(321, 85, 24, 36, "5a1218")
	_item("part_rust", 325, 94)


## The way out, the widest thing in the ship: this is where you play. The sign and
## its lights are drawn by the screen (Deck).
func _launch_bay() -> void:
	_block(364, 74, 92, FLOOR - 73, INK)
	for x: int in range(364, 456):
		for y: int in range(74, FLOOR + 1):
			if (x < 370 or x >= 450 or y < 80) and posmod(x + y, 14) < 7:
				_deck.set_pixel(x, y, Color(YELLOW))
	_block(371, 81, 78, FLOOR - 81, "0a0d14")
	var inside: Image = _deck.get_region(Rect2i(0, 0, WIDE, TALL))
	_glow(410, 128, 60, "2b4a78", 0.6)
	_glow(410, 160, 30, "ff9a3c", 0.6)
	inside.blit_rect(_deck, Rect2i(371, 81, 78, FLOOR - 81), Vector2i(371, 81))
	_deck = inside
	var lights: Array[String] = [CREAM, "6fd3ff", STEEL]
	for k: int in 46:
		var light: String = lights[_dice.randi_range(0, 2)]
		_fill(_dice.randi_range(372, 447), _dice.randi_range(82, 168), 1, 1, light)
	_block(380, 86, 26, 7, "30363b", "4a5258")
	_block(402, 88, 12, 4, "30363b")
	var ship: Image = _smooth(_read(SHIP).get_region(Rect2i(0, 0, 32, 32)))
	_deck.blend_rect(ship, Rect2i(0, 0, 64, 64), Vector2i(378, 98))
	_block(371, 171, 78, FLOOR - 171, "5b646c", STEEL)
	for x: int in range(375, 446, 8):
		_fill(x, 175, 4, 20, YELLOW)


## Twice the size with its corners rounded off (Scale2x), so that a big thing has
## pixels as small as the rest of the picture.
static func _smooth(from: Image) -> Image:
	var side: Vector2i = from.get_size()
	var big := Image.create_empty(side.x * 2, side.y * 2, false, Image.FORMAT_RGBA8)
	for y: int in side.y:
		for x: int in side.x:
			var here: Color = from.get_pixel(x, y)
			var up: Color = from.get_pixel(x, maxi(y - 1, 0))
			var down: Color = from.get_pixel(x, mini(y + 1, side.y - 1))
			var left: Color = from.get_pixel(maxi(x - 1, 0), y)
			var right: Color = from.get_pixel(mini(x + 1, side.x - 1), y)
			var plain: bool = up == down or left == right
			var at := Vector2i(x * 2, y * 2)
			big.set_pixelv(at, left if not plain and left == up else here)
			big.set_pixel(at.x + 1, at.y, right if not plain and up == right else here)
			big.set_pixel(at.x, at.y + 1, left if not plain and left == down else here)
			big.set_pixel(at.x + 1, at.y + 1, right if not plain and down == right else here)
	return big
