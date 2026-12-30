class_name GearInk
extends RefCounted
## Brushes the bench's gear pages share (Draft 88): a line of gear with its three
## grade pips, and a piece on its plate. Call them from a _draw.

const PLATES: Texture2D = preload("res://assets/art/ui/bench_tiles.png")
const TILE := Vector2(91, 76)
const STEP := Vector2(99, 84)
const PIP := 9.0
const PIP_STEP := 12.0
## From a line's first pip to its words.
const WORDS := 42.0


static func pips(on: CanvasItem, at: Vector2, grade: int, on_paper: bool = false) -> void:
	var lit: Color = UiStyle.INK if on_paper else UiStyle.PAPER
	var dark: Color = UiStyle.TAPE if on_paper else UiStyle.BUTTON_HOVER
	for k: int in GearRules.GRADES:
		var box := Rect2(at + Vector2(PIP_STEP * k, 0), Vector2(PIP, PIP))
		on.draw_rect(box, lit if k <= grade else dark)


## A line's words, or its short name and number when they are too long.
static func words_of(stat: String, amount: float, wide: float) -> String:
	var full: String = GearRules.stat_text(stat, amount)
	if Ink.wide(full) <= wide:
		return full
	var about: Array = ItemStats.GEAR[stat]
	return "%s %s" % [about[0], str(about[1]) % GearRules.shown(stat, amount)]


## One line in `box`: pips, words and, with `build`, the build it belongs to at
## the right end.
static func line(
	on: CanvasItem,
	stat: String,
	grade: int,
	tier: int,
	rules: GearRules,
	box: Rect2,
	build: bool = false,
	on_paper: bool = false,
) -> void:
	pips(on, Vector2(box.position.x, box.get_center().y - 4.0).round(), grade, on_paper)
	var end: float = 76.0 if build else 0.0
	var room := Rect2(box.position + Vector2(WORDS, 0), box.size - Vector2(WORDS + end, 0))
	var words: String = words_of(stat, rules.buff_amount(stat, tier, grade), room.size.x)
	Ink.say(on, words, room, &"Label", UiStyle.INK if on_paper else UiStyle.PAPER)
	if build:
		var tint: Color = UiStyle.PAPER_MUTE if on_paper else UiStyle.MUTE
		Ink.say(on, rules.build_of(stat), box, &"Label", tint, Ink.RIGHT)


## All of a piece's lines, 24 px apart.
static func lines(on: CanvasItem, piece: PodSlot, catalog: ItemCatalog, box: Rect2) -> void:
	var tier: int = catalog.item(piece.item_id).tier
	for k: int in piece.buffs.size():
		var row := Rect2(box.position + Vector2(0, 24.0 * k), Vector2(box.size.x, 20))
		line(on, piece.buffs[k], piece.grade_of(k), tier, catalog.gear, row)


## A piece on its plate: worn or a copy in words, a yellow edge when picked.
static func tile(
	it: FaceButton,
	piece: PodSlot,
	catalog: ItemCatalog,
	worn: bool,
	on: bool,
) -> void:
	var light: Color = Color(1.25, 1.25, 1.25) if on or it.is_hovered() else Color.WHITE
	it.draw_texture_rect_region(PLATES, it.area(), Rect2(Vector2.ZERO, TILE), light)
	var marked: bool = worn or piece.is_copy
	var at := Vector2(TILE.x * 0.5, 30.0 if marked else TILE.y * 0.5)
	var alpha: float = 0.35 if it.disabled else 1.0
	Ink.item(it, catalog.item(piece.item_id), catalog, at, 2.0 if marked else 3.0, alpha)
	var under := Rect2(6, 54, TILE.x - 12.0, 18)
	if worn:
		Ink.say(it, "worn", under, &"Label", UiStyle.MUTE)
	if piece.is_copy:
		Ink.say(it, "copy", under, &"Label", UiStyle.MUTE, Ink.RIGHT)
	if on:
		Ink.edge(it, it.area(), UiStyle.BRAND, 4.0)


## "Epic helmet", with "copy" after it for one.
static func type_line(piece: PodSlot, catalog: ItemCatalog) -> String:
	var words: String = ItemStats.type_line(catalog.item(piece.item_id))
	return words + (", copy" if piece.is_copy else "")
