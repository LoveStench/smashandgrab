class_name LineFace
extends RefCounted
## How a line of gear is drawn at the bench (Draft 88): three pips for its grade,
## what it does, and the build it belongs to.

const PIP := 9.0
const PIP_STEP := 12.0
const WORDS_X := 50.0
const LOW := Color("4a5056")
const PAPER_LOW := Color("c9bfa6")


static func words(line: GearLine, tier: int, rules: GearRules) -> String:
	return GearRules.stat_text(line.stat, rules.buff_amount(line.stat, tier, line.grade))


static func pips(on: CanvasItem, grade: int, at: Vector2, on_paper: bool = false) -> void:
	var lit: Color = UiStyle.INK if on_paper else UiStyle.PAPER
	var dark: Color = PAPER_LOW if on_paper else LOW
	for k: int in GearRules.GRADES:
		var box := Rect2(at + Vector2(k * PIP_STEP, 0), Vector2(PIP, PIP))
		on.draw_rect(box, lit if k <= grade else dark)


## The line in `box`, in ink when it stands on paper.
static func draw(
	on: CanvasItem,
	line: GearLine,
	tier: int,
	rules: GearRules,
	box: Rect2,
	on_paper: bool = false,
) -> void:
	var ink: Color = UiStyle.INK if on_paper else UiStyle.PAPER
	var said: String = words(line, tier, rules)
	var build: String = rules.build_of(line.stat)
	var wide: float = box.size.x - WORDS_X - 6.0
	var font: Font = UiStyle.font()
	var tall: float = font.get_multiline_string_size(said, Ink.LEFT, wide, UiStyle.SMALL, 2).y
	var row: float = font.get_height(UiStyle.SMALL)
	var full: float = tall + (row if not build.is_empty() else 0.0)
	var y: float = box.position.y + roundf((box.size.y - full) * 0.5)
	pips(on, line.grade, Vector2(box.position.x + 9.0, y + roundf((row - PIP) * 0.5)), on_paper)
	var x: float = box.position.x + WORDS_X
	Ink.wrap(on, said, Rect2(x, y, wide, tall), &"Label", ink)
	if not build.is_empty():
		var quiet: Color = UiStyle.PAPER_MUTE if on_paper else UiStyle.MUTE
		Ink.wrap(on, build, Rect2(x, y + tall, wide, row), &"Label", quiet)


## How tall draw_list() is.
static func list_tall(piece: PodSlot, catalog: ItemCatalog, wide: float) -> float:
	var tier: int = catalog.item(piece.item_id).tier
	var tall: float = 0.0
	for k: int in piece.buffs.size():
		var said: String = words(GearLine.of(piece, k), tier, catalog.gear)
		var font: Font = UiStyle.font()
		tall += font.get_multiline_string_size(said, Ink.LEFT, wide - 40.0, UiStyle.SMALL, 2).y + 2.0
	return tall


## Every line of `piece` in a list, each on as many rows as it needs. Returns
## where the list ends.
static func draw_list(
	on: CanvasItem,
	piece: PodSlot,
	catalog: ItemCatalog,
	at: Vector2,
	wide: float,
) -> float:
	var y: float = at.y
	var tier: int = catalog.item(piece.item_id).tier
	var row: float = UiStyle.font().get_height(UiStyle.SMALL)
	for k: int in piece.buffs.size():
		var line: GearLine = GearLine.of(piece, k)
		pips(on, line.grade, Vector2(at.x, y + roundf((row - PIP) * 0.5)))
		var box := Rect2(at.x + 40.0, y, wide - 40.0, row * 2.0)
		y += Ink.wrap(on, words(line, tier, catalog.gear), box) + 2.0
	return y
