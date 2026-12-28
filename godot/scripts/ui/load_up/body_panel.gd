class_name BodyPanel
extends Panel
## The plate your kit stands on, on the LAUNCH BAY (Drafts 58 and 67): your character
## with a box over each part that wears something, and the implant sockets you
## have open. What is worn shows on the body in its rarity's colour. With the
## freebie kit the boxes go: your gear stays home.

const BODY := Rect2(6, 8, 128, 224)
## Where each piece's boxes sit on the body, by GearRules place (the gauntlets
## have two).
const BOXES: Array[Array] = [
	[Rect2(37, 1, 54, 52)],
	[Rect2(36, 54, 56, 48)],
	[Rect2(18, 96, 30, 42), Rect2(78, 96, 30, 42)],
	[Rect2(36, 174, 56, 40)],
]
const SOCKET := Vector2(6, 270)
const SOCKET_SIZE := 40.0
const SOCKET_STEP := 44.0

var _tab: KitPanel
var _cells: Array[LoadoutCell] = []
var _worn: Array[PodSlot] = []
var _bare: bool = false
var _implants: Label
var _atlas: Texture2D = load(BodyLooks.ATLAS)


func setup(tab: KitPanel) -> void:
	_tab = tab
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_implants = ScreenParts.label(self, "IMPLANTS", UiStyle.MUTE)
	_implants.position = SOCKET - Vector2(0, 20)
	for index: int in GearRules.PIECES.size():
		for box: Rect2 in BOXES[index]:
			_add(index, Rect2(BODY.position + box.position, box.size))
	for socket: int in GearRules.MAX_IMPLANTS:
		var at: Vector2 = SOCKET + Vector2(SOCKET_STEP * socket, 0)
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
	_bare = _tab.screen.loadout.freebie
	_implants.visible = not _bare
	for box: LoadoutCell in _cells:
		_refresh_cell(box)
	queue_redraw()


func _refresh_cell(box: LoadoutCell) -> void:
	box.visible = not _bare and _tab.why_shut(box.place).is_empty()
	if not box.visible:
		return
	var piece: PodSlot = _worn[box.place.index]
	var item: ItemDef = _tab.screen.catalog.item(piece.item_id) if piece != null else null
	var edge: Color = Rarity.color(item.tier) if item != null else LoadoutCell.FAINT_EDGE
	var on_body: bool = box.place.index < GearRules.PIECES.size()
	var picture: Texture2D = null if on_body else GunLooks.picture(item)
	box.show_thing(picture, 2.0, edge, _tab.is_selected(box.place), false, on_body)


func _add(index: int, box: Rect2) -> void:
	var made: LoadoutCell = LoadoutCell.make(_tab, LoadoutPlace.gear(index), box)
	_tab.watch(made)
	add_child(made)
	_cells.append(made)


func _draw() -> void:
	if _worn.is_empty():
		return
	draw_texture_rect_region(_atlas, BODY, BodyLooks.bare())
	if _bare:
		return
	for piece: int in BodyLooks.LAYERS:
		if _worn[piece] != null:
			var tier: int = _tab.screen.catalog.item(_worn[piece].item_id).tier
			draw_texture_rect_region(_atlas, BODY, BodyLooks.region(piece, tier))
