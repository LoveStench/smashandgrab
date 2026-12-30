class_name Minimap
extends Control
## The minimap (Draft 102; art bible hud_minimap): a see-through line round where you
## can walk, over a faint floor, in the corner or laid over the fight, with you in the
## middle. Level geometry and nothing else. A bar is a shut door; a line that stops is
## a way on you have not seen. The map itself is LevelMap. It is drawn once per change
## and only slides from frame to frame.

enum View {
	CORNER,
	OVER,
	OFF,
}

const VIEWS := 3
## Where each view stands, and its pixels to a tile.
const BOXES: Array[Rect2] = [Rect2(740, 418, 160, 120), Rect2(0, 0, 960, 540), Rect2()]
const SCALES: Array[float] = [2.0, 5.0, 1.0]
const LINES: Array[float] = [1.0, 2.0, 1.0]
const LINE := Color(0.847, 0.925, 1.0, 0.7)
const EDGE := Color(0.0, 0.0, 0.0, 0.3)
const FLOOR := Color(0.624, 0.769, 0.91, 0.08)
const YOU := 5.0

var map: LevelMap
## The tiles of every shut door, a box each.
var shut: Array[Rect2] = []:
	set(value):
		shut = value
		_sheet.queue_redraw()
var view: View = View.CORNER

var _sheet := Control.new()
var _you := Control.new()
var _revision: int = -1


func _init() -> void:
	name = "Minimap"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	for part: Control in [_sheet, _you]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	_sheet.draw.connect(_draw_sheet)
	_you.draw.connect(_draw_you)
	show_view(View.CORNER)


func show_view(next: View) -> void:
	view = next
	position = BOXES[view].position
	size = BOXES[view].size
	_you.position = (size * 0.5).floor()
	_sheet.queue_redraw()


## Corner, over the fight, off, and round again.
func next_view() -> View:
	show_view(((view + 1) % VIEWS) as View)
	return view


## Where you are (world) and the way you aim. Hidden with `on` false.
func follow(at: Vector2, aim: Vector2, on: bool) -> void:
	visible = on and view != View.OFF and map != null
	if map == null:
		return
	map.enter(RoomGrid.world_to_cell(at))
	if map.revision != _revision:
		_revision = map.revision
		_sheet.queue_redraw()
	modulate.a = Settings.values.share("map")
	_sheet.position = (_you.position - at / RoomGrid.TILE * SCALES[view]).round()
	_you.rotation = aim.angle()


func _draw_sheet() -> void:
	if map == null or view == View.OFF:
		return
	var zoom: float = SCALES[view]
	var thick: float = LINES[view]
	for strip: Rect2 in map.floors:
		_sheet.draw_rect(Rect2(strip.position * zoom, strip.size * zoom), FLOOR)
	var scaled: Array[PackedVector2Array] = []
	for line: PackedVector2Array in map.lines:
		scaled.append(Transform2D.IDENTITY.scaled(Vector2.ONE * zoom) * line)
	for line: PackedVector2Array in scaled:
		_sheet.draw_polyline(line, EDGE, thick + 2.0)
	for line: PackedVector2Array in scaled:
		_sheet.draw_polyline(line, LINE, thick)
	for door: Rect2 in shut:
		if _is_door_seen(door):
			var bar := Rect2(door.position * zoom, door.size * zoom)
			_sheet.draw_rect(bar.grow(1.0), EDGE)
			_sheet.draw_rect(bar, LINE)


func _is_door_seen(door: Rect2) -> bool:
	return map.is_seen(Vector2i(door.position)) or map.is_seen(Vector2i(door.end) - Vector2i.ONE)


func _draw_you() -> void:
	for part: Array in [[YOU + 2.0, UiStyle.SHADOW], [YOU, Color.WHITE]]:
		var r: float = part[0]
		var shape := PackedVector2Array([Vector2(r + 1.0, 0), Vector2(-r, r), Vector2(-r, -r)])
		_you.draw_colored_polygon(shape, part[1])
