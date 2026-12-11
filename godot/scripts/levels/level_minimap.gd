class_name LevelMinimap
extends RefCounted
## Paints a level (or a chunk) as a small image, one square per tile: walls
## and floors in the biome tint, gaps black, bulkheads teal, bit doors violet,
## vents grey, the dock white, pods cyan, nests red, sleepers dark red, packs
## orange, containers brown, vending yellow, quest items amber, horde spawn
## points magenta. Used by the hulk picker and tools/render_levels.gd.

const COLORS := {
	"~": Color("06070a"),
	"D": Color("35d6a9"),
	"B": Color("a66bff"),
	"v": Color("9aa0aa"),
	"P": Color("ffffff"),
	"O": Color("7fe0ff"),
	"N": Color("ff3050"),
	"K": Color("ff9030"),
	"k": Color("80501c"),
	"C": Color("8a6a40"),
	"L": Color("a07a48"),
	"A": Color("ffe060"),
	"H": Color("ffe060"),
	"G": Color("ffe060"),
	"S": Color("e040e0"),
	"e": Color("c06070"),
	"n": Color("ff3050"),
	"c": Color("8a6a40"),
	"m": Color("ffe060"),
	"s": Color("e040e0"),
	"Q": Rarity.QUEST_COLOR,
}
const WALL := Color("2a2d34")
const FLOOR := Color("6a707c")
const SLEEPER := Color("7a1c2c")
const SPACE := Color("07080b")


static func image(content: LevelContent, level: GeneratedLevel, px: int) -> Image:
	var out := Image.create(level.width * px, level.height * px, false, Image.FORMAT_RGBA8)
	out.fill(SPACE)
	for y: int in level.height:
		for x: int in level.width:
			var cell := Vector2i(x, y)
			if not level.graph.has(GeneratedLevel.slot_of(cell)):
				continue
			var ch: String = "Q" if level.quest_items.has(cell) else level.char_at(cell)
			plot(out, cell * px, px, ch, content.biomes.get(level.biome_at(cell)))
	return out


static func plot(out: Image, at: Vector2i, px: int, ch: String, biome: BiomeDef) -> void:
	out.fill_rect(Rect2i(at, Vector2i(px, px)), color_of(ch, biome))


static func color_of(ch: String, biome: BiomeDef) -> Color:
	if ch == "#":
		return WALL * (biome.wall_tint if biome != null else Color.WHITE)
	if COLORS.has(ch):
		return COLORS[ch]
	if LevelLayout.ENEMY_CHARS.has(ch):
		return SLEEPER
	return FLOOR * (biome.floor_tint if biome != null else Color.WHITE)
