class_name BitDoorView
extends Node2D
## Code-drawn bit door markers (in-house, see art bible fx_bit_door): shut =
## a dark violet slab with a lit diamond per tile and the price above it;
## open = violet posts at the ends of the doorway. The door in the player's
## reach shows an F prompt with the price.

const COLOR := Color("a66bff")
const SLAB := Color("2a1f3c")
const SLAB_EDGE := Color("4a3570")
const FONT_SIZE := 10

var doors: BitDoors
## Door in the player's reach (shows the prompt), or -1.
var highlight: int = -1


func sync(bit_doors: BitDoors, reachable: int) -> void:
	doors = bit_doors
	highlight = reachable
	queue_redraw()


func _draw() -> void:
	if doors == null:
		return
	for i: int in doors.count():
		for cell: Vector2i in doors.cells(i):
			var rect := Rect2(Vector2(cell) * RoomGrid.TILE, Vector2.ONE * RoomGrid.TILE)
			if doors.is_open(i):
				_draw_open(rect)
			else:
				_draw_shut(rect)
		if not doors.is_open(i) and i != highlight:
			_label(doors.bounds(i), "%d BITS" % doors.price, COLOR)
	if highlight >= 0:
		_label(doors.bounds(highlight).grow(12), "F  OPEN  %d BITS" % doors.price, Color.WHITE)


func _draw_shut(rect: Rect2) -> void:
	draw_rect(rect, SLAB_EDGE)
	draw_rect(rect.grow(-2), SLAB)
	var c: Vector2 = rect.get_center()
	var points := PackedVector2Array(
		[c + Vector2(0, -6), c + Vector2(6, 0), c + Vector2(0, 6), c + Vector2(-6, 0)]
	)
	draw_colored_polygon(points, COLOR)


func _draw_open(rect: Rect2) -> void:
	var c := COLOR * Color(1, 1, 1, 0.55)
	draw_rect(Rect2(rect.position, Vector2(4, 4)), c)
	draw_rect(Rect2(rect.end - Vector2(4, 4), Vector2(4, 4)), c)


func _label(box: Rect2, text: String, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
	var at := Vector2(box.get_center().x - size.x * 0.5, box.position.y - 4)
	draw_rect(Rect2(at + Vector2(-3, -size.y + 2), size + Vector2(6, 2)), Color(0, 0, 0, 0.7))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
