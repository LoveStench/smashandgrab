class_name BitDoorView
extends Node2D
## Bit doors (art bible fx_bit_door): shut, a heavy door with a violet lock
## and the price above it; paid for, it slides open. The door in the
## player's reach shows an F prompt with the price.

const ACROSS := preload("res://assets/art/doors/bit_doors.png")
const ALONG := preload("res://assets/art/doors/bit_doors_side.png")
## One picture of a door TILES long: in a wall that faces us (frames top to
## bottom) and in one that runs away from us (left to right). Shut, half, open.
const TILES := 4
const ACROSS_SIZE := Vector2(128, 48)
const ALONG_SIZE := Vector2(32, 160)
## How far above its first tile each is drawn.
const ACROSS_ABOVE := 8.0
const ALONG_ABOVE := 28.0
const HALF_OPEN_SECONDS := 0.15
const TILE := RoomGrid.TILE

var doors: BitDoors
## Door in the player's reach (shows the prompt), or -1.
var highlight: int = -1
## Seconds each door has been open.
var _since := PackedFloat32Array()


func sync(bit_doors: BitDoors, reachable: int, delta: float = 0.0) -> void:
	var changed: bool = doors != bit_doors or highlight != reachable
	doors = bit_doors
	highlight = reachable
	_since.resize(doors.count())
	for i: int in doors.count():
		if doors.is_open(i):
			changed = changed or _since[i] <= HALF_OPEN_SECONDS
			_since[i] += delta
	if changed:
		queue_redraw()


## Which picture door `i` shows: 0 shut, 1 half, 2 open.
func frame_of(i: int) -> int:
	if not doors.is_open(i):
		return 0
	return 1 if _since[i] < HALF_OPEN_SECONDS else 2


func _draw() -> void:
	if doors == null:
		return
	for i: int in doors.count():
		var cells: Array[Vector2i] = BulkheadFrames.sorted(doors.cells(i))
		var across: bool = BulkheadFrames.is_horizontal(cells)
		for k: int in cells.size():
			_draw_piece(cells[k], piece_of(k, cells.size()), across, frame_of(i))
		if not doors.is_open(i) and i != highlight:
			_label(doors.bounds(i), "%d BITS" % doors.price, UiStyle.BITS)
	if highlight >= 0:
		_label(
			doors.bounds(highlight).grow(12),
			"OPEN  %d BITS" % doors.price,
			UiStyle.PAPER,
			Settings.key("interact"),
		)


## The tile of the picture that tile `k` of a door `count` long shows: its
## first half from the start, the rest from the end.
static func piece_of(k: int, count: int) -> int:
	return clampi(k if k < ceili(count / 2.0) else TILES - count + k, 0, TILES - 1)


func _draw_piece(cell: Vector2i, piece: int, across: bool, frame: int) -> void:
	var at: Vector2 = Vector2(cell) * TILE
	if across:
		var size := Vector2(TILE, ACROSS_SIZE.y)
		var from := Vector2(piece * TILE, frame * ACROSS_SIZE.y)
		draw_texture_rect_region(
			ACROSS,
			Rect2(at - Vector2(0, ACROSS_ABOVE), size),
			Rect2(from, size),
		)
		return
	# The first piece carries what stands above the door, the last what is below.
	var top: float = 0.0 if piece == 0 else ALONG_ABOVE + piece * TILE
	var end: float = ALONG_SIZE.y if piece == TILES - 1 else ALONG_ABOVE + (piece + 1) * TILE
	var box := Vector2(TILE, end - top)
	var above := Vector2(0, ALONG_ABOVE if piece == 0 else 0.0)
	draw_texture_rect_region(
		ALONG,
		Rect2(at - above, box),
		Rect2(Vector2(frame * ALONG_SIZE.x, top), box),
	)


func _label(box: Rect2, text: String, color: Color, key: String = "") -> void:
	WorldTag.draw(self, Vector2(box.get_center().x, box.position.y - 2), text, color, key)
