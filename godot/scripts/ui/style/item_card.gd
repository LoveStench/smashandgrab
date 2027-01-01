class_name ItemCard
extends Control
## An item's ticket on the mothership and the pod screen (Draft 70): a picture, a
## name, what it is, what it is worth, and what it does in bars. It is about the
## item and nothing else: not whether you need one or have one.

const PAD := 16.0
const WELL := 72.0
const ROW := 20.0
const NAME_W := 70.0
const BAR_X := 76.0

## Lying down, for a place that is wide and low (the pod screen).
@export var lies_flat: bool = false

var shown: PodSlot
var _item: ItemDef
var _worn: PodSlot
var _catalog: ItemCatalog
var _rows: Array[ItemStats.Row] = []
var _line: String = ""
## The set it is one of: its name, then its bonuses.
var _set: PackedStringArray = []
var _worth: int = 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# A scene sets its own size before this runs.
	if size.x == 0.0:
		size.x = 232.0
	hide()


## Null hides it. `worn` is what to mark on the bars; `worth` is what it brings
## here, or below 0 for the item's own value.
func show_item(thing: PodSlot, catalog: ItemCatalog, worn: PodSlot = null, worth: int = -1) -> void:
	visible = thing != null
	shown = thing
	if thing == null:
		return
	_catalog = catalog
	_worn = worn if worn != thing else null
	_item = catalog.item(thing.item_id)
	_rows = ItemStats.rows(thing, _worn, catalog)
	_line = ItemStats.line(thing, catalog)
	_set = catalog.gear.set_lines(_item)
	_worth = worth if worth >= 0 else _item.recycle_bits
	if not lies_flat:
		size.y = _tall()
	queue_redraw()


## Every word on it, for tests.
func text() -> String:
	if shown == null:
		return ""
	var words := PackedStringArray([_item.name, _type(), _line])
	for row: ItemStats.Row in _rows:
		words.append("%s %s" % [row.name, row.words])
	words.append_array(_set)
	return "\n".join(words)


func _type() -> String:
	return ItemStats.type_line(_item) + (", copy" if shown.is_copy else "")


func _tall() -> float:
	var tall: float = 14.0 + WELL + 8.0 + 28.0 + 18.0 + 14.0
	if not _rows.is_empty():
		tall += 8.0 + ROW * _rows.size()
	elif not _line.is_empty():
		tall += 8.0 + _line_tall()
	if not mods().is_empty():
		tall += ROW
	for k: int in _set.size():
		tall += 8.0 + ROW if k == 0 else _tall_of(_set[k]) + 2.0
	return tall


func mods() -> PackedStringArray:
	return ModText.names(shown, _catalog) if _item.kind == "weapon" else PackedStringArray()


func _line_tall() -> float:
	return _tall_of(_line)


func _tall_of(words: String) -> float:
	var font: Font = UiStyle.font()
	return font.get_multiline_string_size(words, 0, size.x - PAD * 2.0, UiStyle.SMALL).y


func _draw() -> void:
	if shown == null:
		return
	var tint: Color = text_colour(_item.tier)
	draw_rect(Rect2(Vector2.ZERO, size), UiStyle.SHADOW)
	Ink.edge(self, Rect2(Vector2.ZERO, size), tint)
	if lies_flat:
		_draw_flat(tint)
		return
	var wide: float = size.x - PAD * 2.0
	draw_rect(Rect2(PAD, 14, wide, WELL), UiStyle.WELL)
	draw_picture(self, _item, _catalog, Vector2(size.x * 0.5, 14.0 + WELL * 0.5), 3.0)
	var y: float = 14.0 + WELL + 8.0
	_draw_head(Rect2(PAD, y, wide, 46), tint)
	y += 54.0
	for row: ItemStats.Row in _rows:
		draw_row(self, row, Rect2(PAD, y, wide, ROW))
		y += ROW
	if _rows.is_empty() and not _line.is_empty():
		y += Ink.wrap(self, _line, Rect2(PAD, y, wide, 60), &"Label", UiStyle.PAPER, Ink.LEFT, 4)
	if not mods().is_empty():
		Ink.say(self, ", ".join(mods()), Rect2(PAD, y, wide, ROW), &"Label", UiStyle.MUTE)
	if not _set.is_empty():
		draw_set(self, _set, Rect2(PAD, y + 8.0, wide, ROW))


## The set's name over its bonuses. Returns how tall it came out.
static func draw_set(on: CanvasItem, words: PackedStringArray, box: Rect2) -> float:
	Ink.say(on, words[0], box, &"TitleS")
	var y: float = box.position.y + ROW
	for line: String in words.slice(1):
		var room := Rect2(box.position.x, y, box.size.x, 60)
		y += Ink.wrap(on, line, room, &"Label", UiStyle.TAPE, Ink.LEFT, 3) + 2.0
	return y - box.position.y


## The name, then what it is and what it is worth.
func _draw_head(box: Rect2, tint: Color) -> void:
	var title: String = _item.name + (" x2" if shown.off_hand != null else "")
	var large: bool = Ink.wide(title, &"LargeText") <= box.size.x
	var top := Rect2(box.position, Vector2(box.size.x, 28))
	Ink.say(self, title, top, &"LargeText" if large else &"TitleS")
	var under := Rect2(box.position + Vector2(0, 28), Vector2(box.size.x, 18))
	Ink.say(self, _type(), under, &"Label", tint)
	if _worth > 0:
		var words: String = MothershipScreen.group(_worth)
		Ink.bits(self, words, under, false, UiStyle.BITS, Ink.RIGHT)


## The picture, the name beside it, and the bars beside that.
func _draw_flat(tint: Color) -> void:
	var well := Rect2(8, 8, 124, size.y - 16)
	draw_rect(well, UiStyle.WELL)
	draw_picture(self, _item, _catalog, well.get_center(), 2.0)
	_draw_head(Rect2(144, 8, 150, 46), tint)
	if not mods().is_empty():
		Ink.wrap(self, ", ".join(mods()), Rect2(144, 58, 150, 36), &"Label", UiStyle.MUTE)
	var side := Rect2(308, 6, size.x - 320.0, ROW)
	if _rows.is_empty():
		Ink.wrap(self, _line, side, &"Label", UiStyle.PAPER, Ink.LEFT, 5)
	for row: ItemStats.Row in _rows.slice(0, 5):
		draw_row(self, row, side)
		side.position.y += ROW
	if not _set.is_empty() and _rows.size() < 5:
		Ink.say(self, "Set: " + _set[0], side, &"Label", UiStyle.TAPE)


## A rarity's colour, lifted where it is too dark for small words.
static func text_colour(tier: int) -> Color:
	return Color("8f9bff") if tier == Rarity.RARE else Rarity.color(tier)


## A gun's own picture, or an item in its frame.
static func draw_picture(
	on: CanvasItem,
	item: ItemDef,
	catalog: ItemCatalog,
	at: Vector2,
	zoom: float,
) -> void:
	if item.kind != "weapon" or not Ink.gun(on, item.weapon, at, zoom):
		Ink.item(on, item, catalog, at, 3.0)


static func draw_row(on: CanvasItem, row: ItemStats.Row, box: Rect2) -> void:
	var left := Rect2(box.position, Vector2(NAME_W, box.size.y))
	Ink.say(on, row.name, left, &"Label", UiStyle.MUTE)
	var long: float = minf(box.size.x - BAR_X - 48.0, 100.0)
	var rail := Rect2(box.position + Vector2(BAR_X, 6), Vector2(long, 8))
	Ink.bar(on, rail, row.share, UiStyle.PAPER, UiStyle.PLATE)
	if row.was >= 0.0:
		var x: float = rail.position.x + roundf((long - 2.0) * row.was)
		on.draw_rect(Rect2(x, rail.position.y - 2.0, 2, 12), Color.WHITE)
	Ink.say(on, row.words, box, &"Label", UiStyle.PAPER, Ink.RIGHT)
