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
## The two levels the machines stand on, and where the launch bay starts.
const UPPER := 126
const LOWER := 262
const BAY := 326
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
func _shade(x: int, wide: int, on: int) -> void:
	_fill(x, on + 1, wide, 3, "17191c")

# --- The room ---


func _room() -> void:
	for x: int in range(0, BAY, 40):
		_fill(x, 0, 40, TALL, "23272b" if (x / 40) % 2 == 1 else "25292d")
		_fill(x, 0, 1, TALL, "181b1e")
		_fill(x + 1, 0, 1, TALL, "30363b")
		for y: int in [20, 104, 146, 236]:
			_fill(x + 4, y, 2, 2, "3d4449")
			_fill(x + 34, y, 2, 2, "3d4449")
	_fill(0, 0, WIDE, 8, "17191c")
	_fill(0, 8, WIDE, 1, "3d4449")
	_fill(0, 3, WIDE, 3, "2f3539")
	for x: int in range(18, BAY, 60):
		_fill(x, 2, 3, 7, "3d4449")
	var lamps: Array[Array] = [
		[49, 70, YELLOW],
		[160, 70, "e08a2b"],
		[269, 70, CREAM],
		[46, 206, "6fd3ff"],
		[111, 200, RED],
	]
	for lamp: Array in lamps:
		_glow(lamp[0], lamp[1], 60, lamp[2], 0.3)
	_level(UPPER)
	_level(LOWER)
	_crates()
	_way()
	_ladder(140)


## The edge of a level: a lit lip over a beam.
func _level(y: int) -> void:
	_fill(0, y, WIDE, 8, "2c3035")
	_fill(0, y, WIDE, 1, "5b646c")
	_fill(0, y + 5, WIDE, 3, "17191c")
	for x: int in range(10, WIDE, 24):
		_fill(x, y + 2, 10, 1, "3d4449")


func _ladder(x: int) -> void:
	for y: int in range(UPPER + 11, LOWER, 7):
		_fill(x, y, 10, 2, "5b646c")
	_fill(x - 4, UPPER, 18, 8, "0a0d10")
	_fill(x - 1, UPPER, 2, LOWER - UPPER, STEEL)
	_fill(x + 9, UPPER, 2, LOWER - UPPER, STEEL)


## Cargo on the lower level, seen when nothing hangs on the wall over it.
func _crates() -> void:
	for at: Vector2i in [Vector2i(170, 206), Vector2i(208, 206), Vector2i(262, 206)]:
		_block(at.x, at.y, 34, 33, "6b4327", "8a5a34", "4a2c18")
		_fill(at.x + 4, at.y + 4, 26, 25, "7a4e29")
		_fill(at.x, at.y + 14, 34, 4, "4a2c18")
		_fill(at.x + 13, at.y + 11, 8, 10, CREAM)


## Painted arrows along the foot of the wall, pointing at the launch bay.
func _way() -> void:
	_fill(152, 241, BAY - 152, 20, INK)
	for x: int in range(156, BAY - 14, 21):
		for y: int in 14:
			var lean: int = y if y < 7 else 13 - y
			_fill(x + lean, 244 + y, 8, 1, YELLOW)

# --- The machines: three on the upper level, two on the lower ---


func _shop() -> void:
	_shade(12, 74, UPPER)
	_block(14, 28, 70, 99, "a3121c", RED, "5a1218")
	_block(20, 36, 44, 66, "101418")
	var shelves: Array[Array] = [
		["helmet_rare", "armour_rare"],
		["scrap_plating", "reagent_vial"],
		["stim", "grenade"],
	]
	for k: int in shelves.size():
		for n: int in 2:
			_item(shelves[k][n], 24 + n * 20, 38 + k * 22)
		_fill(20, 55 + k * 22, 44, 2, STEEL)
		for n: int in 2:
			_fill(28 + n * 20, 55 + k * 22, 6, 2, YELLOW)
	_block(68, 40, 12, 10, INK)
	_fill(70, 43, 8, 2, "c9a7ff")
	for row: int in 3:
		for column: int in 2:
			_fill(69 + column * 6, 56 + row * 6, 4, 4, CREAM)
	_fill(72, 78, 2, 8, INK)
	_block(22, 108, 40, 12, SHADOW)
	_fill(22, 30, 40, 3, YELLOW)


func _quest_board() -> void:
	_block(118, 28, 84, 86, "6b4327", "8a5a34", "4a2c18")
	_fill(122, 32, 76, 78, "9a6b41")
	for k: int in 160:
		_fill(_dice.randi_range(122, 197), _dice.randi_range(32, 109), 1, 1, "86592f")
	_note(125, 37, 22, 28)
	_note(151, 35, 20, 24)
	_note(174, 39, 21, 28)
	_note(127, 70, 20, 34, "cdbd92")
	_note(152, 65, 20, 28)
	_fill(154, 85, 16, 5, "35d6a9")
	_note(175, 73, 20, 30)


func _note(x: int, y: int, wide: int, tall: int, colour: String = CREAM) -> void:
	_fill(x + 1, y + 1, wide, tall, "5e3c20")
	_fill(x, y, wide, tall, colour)
	_fill(x + wide / 2 - 1, y - 1, 3, 3, RED)
	for line: int in range(y + 5, y + tall - 3, 3):
		_fill(x + 3, line, _dice.randi_range(wide / 2, wide - 6), 1, "a99f88")


func _bench() -> void:
	_shade(234, 70, UPPER)
	_block(236, 28, 66, 40, "2a2f33", "3d4449")
	for x: int in range(240, 300, 5):
		for y: int in range(32, 66, 5):
			_fill(x, y, 1, 1, INK)
	_item("shotgun", 240, 30)
	_item("rifle", 262, 34)
	_stamp(_deck, "bench", Vector2i(286, 32))
	_item("rail_lance", 244, 50)
	_item("long_barrel", 280, 50)
	_block(234, 88, 70, 6, "b87e46", "d79b5c", "7a4e29")
	_block(238, 95, 8, 31, "5b646c")
	_block(292, 95, 8, 31, "5b646c")
	_block(248, 100, 42, 14, "3a4045", "4a5258")
	_fill(266, 106, 6, 2, YELLOW)
	_block(238, 80, 18, 7, STEEL, "c0c6cc")
	_fill(243, 76, 8, 4, "5b646c")
	_item("gyro_core", 262, 73)
	_block(284, 78, 14, 9, "e08a2b", YELLOW)


## The upgrades: a console that takes cartridges, with one sticking out of it.
func _console() -> void:
	_shade(12, 68, LOWER)
	_block(26, 153, 40, 26, STEEL, "c0c6cc", "5b646c")
	for k: int in 5:
		_fill(30 + k * 7, 155, 3, 5, "5b646c")
	_block(31, 162, 30, 17, CREAM)
	_item("heart_common", 38, 162)
	_block(14, 177, 64, 86, "4a5258", STEEL, "2a2f33")
	_fill(20, 177, 52, 4, "0a0d10")
	_block(19, 185, 54, 14, INK)
	_fill(22, 188, 26, 3, "35d6a9")
	_fill(22, 193, 18, 2, "35d6a9")
	_fill(66, 188, 4, 4, RED)
	var labels: Array[String] = ["e2a59b", "6fd3ff", YELLOW]
	for row: int in labels.size():
		var y: int = 204 + row * 19
		_fill(19, y + 12, 54, 4, "0a0d10")
		for k: int in row + 2:
			_block(21 + k * 13, y + 2, 10, 11, STEEL, "c0c6cc")
			_fill(23 + k * 13, y + 5, 6, 6, labels[row])
		_fill(19, y + 14, 54, 2, "5b646c")


func _altar() -> void:
	_shade(88, 46, LOWER)
	_block(92, 233, 38, 30, "4a413c", "6b5e57", "221e1d")
	_block(88, 227, 46, 6, "6b5e57", "8a7a70")
	_fill(104, 239, 14, 14, "221e1d")
	_fill(106, 241, 10, 10, "5a1218")
	var candles: Array[Vector2i] = [
		Vector2i(91, 16),
		Vector2i(99, 9),
		Vector2i(119, 11),
		Vector2i(127, 18),
	]
	for candle: Vector2i in candles:
		_block(candle.x, 226 - candle.y, 4, candle.y, CREAM, "ffffff")
		_fill(candle.x + 1, 221 - candle.y, 2, 4, YELLOW)
		_glow(candle.x + 2, 221 - candle.y, 14, "ff9a3c", 0.45)
	_item("black_heart", 103, 207)
	_block(96, 153, 30, 42, "221e1d", "4a413c")
	_fill(99, 156, 24, 36, "5a1218")
	_item("part_rust", 103, 165)


## The way out, as tall as the ship: this is where you play. The sign and its
## lights are drawn by the screen (Deck).
func _launch_bay() -> void:
	_block(BAY + 2, 0, WIDE - BAY - 2, LOWER + 1, "3d4449", "5b646c")
	for x: int in range(BAY + 2, WIDE):
		for y: int in range(44, LOWER):
			if x < BAY + 10 or x >= WIDE - 8 or y < 52:
				_deck.set_pixel(x, y, Color(YELLOW if posmod(x + y, 16) < 8 else INK))
	_block(BAY + 11, 53, WIDE - BAY - 20, LOWER - 53, "0a0d14")
	_glow(403, 160, 110, "2b4a78", 0.5)
	var lights: Array[String] = [CREAM, "6fd3ff", STEEL]
	for k: int in 110:
		var light: String = lights[_dice.randi_range(0, 2)]
		_fill(_dice.randi_range(BAY + 12, WIDE - 11), _dice.randi_range(54, 232), 1, 1, light)
	_wreck()
	var ship: Image = _smooth(_smooth(_read(SHIP).get_region(Rect2i(0, 0, 32, 32))))
	_glow(403, 214, 46, "ff9a3c", 0.6)
	_deck.blend_rect(ship, Rect2i(0, 0, 128, 128), Vector2i(339, 96))
	_block(BAY + 11, 232, WIDE - BAY - 20, LOWER - 232, "5b646c", STEEL)
	for x: int in range(BAY + 15, WIDE - 16, 12):
		_fill(x, 236, 6, 22, YELLOW)


## A hulk far off, over the nose of the ship.
func _wreck() -> void:
	_block(348, 64, 58, 14, "30363b", "4a5258")
	_block(360, 58, 20, 6, "30363b", "4a5258")
	_block(400, 68, 34, 8, "2a2f33", "3d4449")
	_block(424, 62, 10, 6, "2a2f33", "3d4449")
	_fill(366, 78, 14, 5, "23272b")
	for x: int in range(352, 402, 7):
		_fill(x, 70, 2, 1, "ff9a3c")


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
