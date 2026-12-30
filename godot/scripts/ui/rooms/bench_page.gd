class_name BenchPage
extends Room
## A page of the bench that works on gear (Draft 88): the plates pieces hang on,
## and a few brushes the pages share.

const PLATES: Texture2D = preload("res://assets/art/ui/bench_tiles.png")
const PANEL := Rect2(638, 62, 298, 392)
const TILE := Vector2(91, 76)
const STEP := Vector2(99, 84)
const EMPTY := Color("5a6066")


func item_of(piece: PodSlot) -> ItemDef:
	return screen.catalog.item(piece.item_id)


func bench_def() -> BenchDef:
	return screen.progression.bench


func is_worn(piece: PodSlot) -> bool:
	return screen.profile.gear.has(piece)


## A piece on its plate, with "worn" and "copy" under it.
func draw_piece(it: FaceButton, piece: PodSlot, picked: bool, dim: bool = false) -> void:
	var lit: bool = picked or (it.is_hovered() and not dim)
	var light: Color = Color(1.25, 1.25, 1.25) if lit else Color.WHITE
	it.draw_texture_rect_region(PLATES, it.area(), Rect2(Vector2.ZERO, TILE), light)
	var marked: bool = is_worn(piece) or piece.is_copy
	var at := Vector2(TILE.x * 0.5, 28.0 if marked else TILE.y * 0.5)
	var zoom: float = 2.0 if marked else 3.0
	Ink.item(it, item_of(piece), screen.catalog, at, zoom, 0.35 if dim else 1.0)
	var foot := Rect2(8, 54, TILE.x - 16.0, 18)
	if is_worn(piece):
		Ink.say(it, "worn", foot, &"Label", UiStyle.MUTE)
	if piece.is_copy:
		Ink.say(it, "copy", foot, &"Label", UiStyle.MUTE, Ink.RIGHT)
	if picked:
		Ink.edge(it, it.area(), UiStyle.BRAND, 4.0)


## A place with nothing in it.
func draw_empty(on: CanvasItem, box: Rect2) -> void:
	for edge: Array in [
		[box.position, Vector2(box.end.x, box.position.y)],
		[Vector2(box.position.x, box.end.y), box.end],
		[box.position, Vector2(box.position.x, box.end.y)],
		[Vector2(box.end.x, box.position.y), box.end],
	]:
		on.draw_dashed_line(edge[0], edge[1], EMPTY, 2.0, 6.0)


## The picture, name and kind of `piece` at the top of the panel, then its own
## effect. Returns where that ends.
func draw_head(piece: PodSlot) -> float:
	var item: ItemDef = item_of(piece)
	var well := Rect2(PANEL.position + Vector2(16, 10), Vector2(266, 80))
	draw_rect(well, UiStyle.SHADOW)
	Ink.item(self, item, screen.catalog, well.get_center(), 4.0)
	var large: bool = Ink.wide(item.name, &"LargeText") <= 266.0
	Ink.say(self, item.name, Rect2(654, 154, 266, 28), &"LargeText" if large else &"TitleS")
	var kind: String = ItemStats.type_line(item) + (" copy" if piece.is_copy else "")
	Ink.say(self, kind, Rect2(654, 180, 266, 18), &"Label", ItemCard.text_colour(item.tier))
	var own: String = GearRules.stat_text(item.stat, item.amount)
	return 200.0 + Ink.wrap(self, own, Rect2(654, 200, 266, 36), &"Label", UiStyle.MUTE)


func draw_price(bits: int, box: Rect2) -> void:
	var poor: bool = bits > screen.profile.bit_pool.bits
	var ink: Color = UiStyle.WARN_TEXT if poor else UiStyle.BITS
	Ink.bits(self, MothershipScreen.group(bits), box, true, ink)
