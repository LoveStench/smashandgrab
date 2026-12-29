class_name BodyPanel
extends Panel
## Your kit on its stand, down the left of the LAUNCH BAY (Drafts 58 and
## 70): your character in what is worn, the four pieces down one side and the
## implant sockets down the other, a lock on those not open yet. A line runs from
## each box to where it goes on the body, yellow while you point at the box. With the freebie
## kit the boxes go: your gear stays home. The body itself opens your totals.

const BODY := Rect2(72, 12, 128, 224)
const PIECE_X := 16.0
const SOCKET_X := 216.0
const FIRST := 6.0
const STEP := 60.0
const NAMES: Array[String] = ["Helmet", "Armour", "Gauntlets", "Boots", "Implants"]
## Where the line of each piece ends on the body, and the one of all the implants.
const ENDS: Array[Vector2] = [
	Vector2(124, 32),
	Vector2(118, 82),
	Vector2(104, 130),
	Vector2(122, 208),
]
const CHEST := Vector2(152, 86)
const TRUNK_X := 207.0
const LINE := 2.0

var _tab: KitPanel
var _cells: Array[LoadoutCell] = []
var _worn: Array[PodSlot] = []
var _bare: bool = false
var _atlas: Texture2D = load(BodyLooks.ATLAS)
var _body: FaceButton


func setup(tab: KitPanel) -> void:
	_tab = tab
	# The room behind is the plate (LoadUp draws it).
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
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
		made.mouse_entered.connect(_body.queue_redraw)
		made.mouse_exited.connect(_body.queue_redraw)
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
	it.draw_set_transform(-BODY.position)
	_draw_lines(it)
	it.draw_set_transform(Vector2.ZERO)


func _draw_lines(on: CanvasItem) -> void:
	var sockets: Array[LoadoutCell] = _cells.slice(ENDS.size())
	for k: int in ENDS.size():
		var from := Vector2(PIECE_X + LoadoutCell.CELL, ENDS[k].y)
		_line(on, from, ENDS[k], _line_ink([_cells[k]]))
		_dot(on, ENDS[k], _line_ink([_cells[k]]))
		_name(on, k, _cells[k])
	var ink: Color = _line_ink(sockets)
	var ends: Array[float] = []
	for box: LoadoutCell in sockets:
		var y: float = box.position.y + LoadoutCell.CELL * 0.5
		ends.append(y)
		_line(on, Vector2(TRUNK_X, y), Vector2(SOCKET_X, y), ink)
	_line(on, Vector2(TRUNK_X, ends[0]), Vector2(TRUNK_X, ends[-1]), ink)
	_line(on, CHEST, Vector2(TRUNK_X, CHEST.y), ink)
	_dot(on, CHEST, ink)
	_name(on, NAMES.size() - 1, sockets[-1])


## Yellow while one of `boxes` is pointed at or picked.
func _line_ink(boxes: Array[LoadoutCell]) -> Color:
	for box: LoadoutCell in boxes:
		if box.is_hovered() or _tab.is_selected(box.place):
			return UiStyle.BRAND
	return UiStyle.MUTE


static func _line(on: CanvasItem, from: Vector2, to: Vector2, ink: Color) -> void:
	var box := Rect2(from, to - from).abs()
	on.draw_rect(box.grow(LINE * 0.5), ink)


static func _dot(on: CanvasItem, at: Vector2, ink: Color) -> void:
	on.draw_rect(Rect2(at, Vector2.ZERO).grow(5.0), UiStyle.SHADOW)
	on.draw_rect(Rect2(at, Vector2.ZERO).grow(3.0), ink)


static func _name(on: CanvasItem, k: int, under: LoadoutCell) -> void:
	var middle: float = under.position.x + LoadoutCell.CELL * 0.5
	var box := Rect2(middle - 36.0, under.position.y + LoadoutCell.CELL + 1.0, 72, 16)
	Ink.say(on, NAMES[k], box, &"Label", UiStyle.PAPER, Ink.CENTRE)
