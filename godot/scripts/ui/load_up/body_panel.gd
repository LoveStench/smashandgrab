class_name BodyPanel
extends Panel
## The plate your kit stands on, down the left of the LAUNCH BAY (Drafts 58 and
## 70): your character in what is worn, the four pieces down one side and the
## implant sockets down the other, a lock on those not open yet. With the freebie
## kit the boxes go: your gear stays home. The body itself opens your totals.

const BODY := Rect2(72, 12, 128, 224)
const PIECE_X := 16.0
const SOCKET_X := 216.0
const FIRST := 16.0
const STEP := 54.0

var _tab: KitPanel
var _cells: Array[LoadoutCell] = []
var _worn: Array[PodSlot] = []
var _bare: bool = false
var _atlas: Texture2D = load(BodyLooks.ATLAS)
var _body: FaceButton


func setup(tab: KitPanel) -> void:
	_tab = tab
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body = FaceButton.make(self, BODY, _tab.desk.toggle_totals, _draw_body)
	_body.name = "Totals"
	var side := Vector2.ONE * LoadoutCell.CELL
	for index: int in GearRules.WORN_SLOTS:
		var socket: int = index - GearRules.PIECES.size()
		var at := Vector2(PIECE_X, FIRST + STEP * index)
		if socket >= 0:
			at = Vector2(SOCKET_X, FIRST + STEP * socket)
		var made: LoadoutCell = LoadoutCell.make(_tab, LoadoutPlace.gear(index), Rect2(at, side))
		_tab.watch(made)
		add_child(made)
		_cells.append(made)


func totals_button() -> Button:
	return _body


## The box of worn place `index`.
func cell(index: int) -> LoadoutCell:
	return _cells[index]


func cells() -> Array[LoadoutCell]:
	return _cells


func refresh() -> void:
	_worn = _tab.screen.profile.gear
	_bare = _tab.screen.loadout.freebie
	_body.disabled = _bare
	for box: LoadoutCell in _cells:
		box.visible = not _bare
		var piece: PodSlot = _worn[box.place.index]
		box.show_item(
			_tab.screen.catalog.item(piece.item_id) if piece != null else null,
			_tab.is_selected(box.place),
			not _tab.why_shut(box.place).is_empty(),
		)
	_body.queue_redraw()


func _draw_body(it: FaceButton) -> void:
	if _worn.is_empty():
		return
	it.draw_texture_rect_region(_atlas, it.area(), BodyLooks.bare())
	if _bare:
		return
	for piece: int in BodyLooks.LAYERS:
		if _worn[piece] != null:
			var tier: int = _tab.screen.catalog.item(_worn[piece].item_id).tier
			it.draw_texture_rect_region(_atlas, it.area(), BodyLooks.region(piece, tier))
	if it.is_hovered():
		Ink.edge(it, it.area(), UiStyle.SEAM)
