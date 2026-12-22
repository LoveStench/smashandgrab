class_name BodyPanel
extends Panel
## Your character on LOADOUT with a box over each part that wears something
## (Draft 58), and the implant sockets beside it. What is worn shows on the body
## in its rarity's colour. With the freebie kit your gear fades: it stays home.

const BODY := Rect2(58, 10, 192, 336)
## Where each piece's boxes sit, by GearRules place (the gauntlets have two).
const BOXES: Array[Array] = [
	[Rect2(114, 11, 80, 78)],
	[Rect2(112, 91, 84, 72)],
	[Rect2(86, 153, 44, 62), Rect2(176, 153, 44, 62)],
	[Rect2(112, 270, 84, 60)],
]
const LABELS: Array[Vector2] = [
	Vector2(202, 14),
	Vector2(224, 96),
	Vector2(214, 218),
	Vector2(202, 274),
]
const SOCKET := Vector2(8, 22)
const SOCKET_SIZE := 44.0
const SOCKET_STEP := 52.0

var _tab: LoadoutTab
var _cells: Array[LoadoutCell] = []
var _worn: Array[PodSlot] = []
var _faded: bool = false
var _atlas: Texture2D = load(BodyLooks.ATLAS)


func setup(tab: LoadoutTab) -> void:
	_tab = tab
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_label("IMPLANTS", Vector2(8, 5))
	for index: int in GearRules.PIECES.size():
		_label(GearRules.place_name(index), LABELS[index])
		for box: Rect2 in BOXES[index]:
			_add(index, box)
	for socket: int in GearRules.MAX_IMPLANTS:
		var at: Vector2 = SOCKET + Vector2(0, SOCKET_STEP * socket)
		_add(GearRules.PIECES.size() + socket, Rect2(at, Vector2.ONE * SOCKET_SIZE))


## The box of worn place `index` (the first, for the gauntlets).
func cell(index: int) -> LoadoutCell:
	for found: LoadoutCell in _cells:
		if found.place.index == index:
			return found
	return null


func cells() -> Array[LoadoutCell]:
	return _cells


func refresh() -> void:
	_worn = _tab.screen.profile.gear
	_faded = _tab.screen.loadout.freebie
	for box: LoadoutCell in _cells:
		_refresh_cell(box)
	queue_redraw()


func _refresh_cell(box: LoadoutCell) -> void:
	var catalog: ItemCatalog = _tab.screen.catalog
	var piece: PodSlot = _worn[box.place.index]
	var item: ItemDef = catalog.item(piece.item_id) if piece != null else null
	var shut: bool = not _tab.why_shut(box.place).is_empty()
	var edge: Color = Rarity.color(item.tier) if item != null else LoadoutCell.FAINT_EDGE
	var on_body: bool = box.place.index < GearRules.PIECES.size()
	var picture: Texture2D = null if on_body else GunLooks.picture(item)
	box.text = "SHUT" if shut else ""
	box.modulate.a = 0.45 if shut else 1.0
	box.show_thing(picture, 2.0, edge, _tab.is_selected(box.place), false, on_body)
	box.place_picture(Vector2.ZERO, _faded)


func _add(index: int, box: Rect2) -> void:
	var made: LoadoutCell = LoadoutCell.make(_tab, LoadoutPlace.gear(index), box)
	_tab.watch(made)
	add_child(made)
	_cells.append(made)


func _label(text: String, at: Vector2) -> void:
	ScreenParts.label(self, text, MothershipScreen.MUTE, 10).position = at


func _draw() -> void:
	if _worn.is_empty():
		return
	draw_texture_rect_region(_atlas, BODY, BodyLooks.bare())
	var tint: Color = Color(1, 1, 1, 0.35) if _faded else Color.WHITE
	for piece: int in BodyLooks.LAYERS:
		if _worn[piece] != null:
			var tier: int = _tab.screen.catalog.item(_worn[piece].item_id).tier
			draw_texture_rect_region(_atlas, BODY, BodyLooks.region(piece, tier), tint)
