class_name SpaceBackdrop
extends Node2D
## Open space outside the hull (owner, Draft 55). The raid camera is never
## clamped to the map, so near the edge you see out: stars that drift slower
## than the hull does, behind a thin hull lip. Code-drawn, under everything,
## and only while some of the outside is on screen.

const SPACE := Color("05060a")
const STAR := Color("c9d6ea")
const LIP := Color("2b3038")
const LIP_WIDTH := 3.0
const VIEW := Vector2(960, 540)
## Drawn this far past the view, so camera shake never shows an edge.
const MARGIN := 32.0
const STARS := 160
## Share of the camera's movement the far and near stars follow.
const DRIFT_FAR := 0.08
const DRIFT_NEAR := 0.3

var hull := Rect2()
## Stars drawn last time; 0 while the view is all hull.
var stars_shown: int = 0

var _camera: Camera2D
var _view := Rect2()
var _spots := PackedVector2Array()
var _nearness := PackedFloat32Array()


## Puts a backdrop under everything in `level`, around `hull_rect`.
static func attach(level: Node2D, camera: Camera2D, hull_rect: Rect2) -> SpaceBackdrop:
	var backdrop := SpaceBackdrop.new()
	backdrop.name = "Space"
	backdrop.hull = hull_rect
	backdrop._camera = camera
	level.add_child(backdrop)
	level.move_child(backdrop, 0)
	return backdrop


## The parts of `view` outside `hull_rect`: up to four rects, none overlapping.
static func outside(view: Rect2, hull_rect: Rect2) -> Array[Rect2]:
	var parts: Array[Rect2] = []
	var inner: Rect2 = view.intersection(hull_rect)
	if not inner.has_area():
		parts.append(view)
		return parts
	var above := Rect2(view.position, Vector2(view.size.x, inner.position.y - view.position.y))
	var below := Rect2(view.position.x, inner.end.y, view.size.x, view.end.y - inner.end.y)
	var left := Rect2(
		view.position.x,
		inner.position.y,
		inner.position.x - view.position.x,
		inner.size.y,
	)
	var right := Rect2(inner.end.x, inner.position.y, view.end.x - inner.end.x, inner.size.y)
	for part: Rect2 in [above, below, left, right]:
		if part.has_area():
			parts.append(part)
	return parts


func _ready() -> void:
	# After the camera has moved this frame.
	process_priority = 10
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k: int in STARS:
		_spots.append(Vector2(rng.randf(), rng.randf()))
		_nearness.append(rng.randf() * rng.randf())


func _process(_delta: float) -> void:
	var size: Vector2 = VIEW + Vector2.ONE * MARGIN * 2.0
	var now := Rect2(_camera.get_screen_center_position() - size * 0.5, size)
	if now == _view:
		return
	var was_outside: bool = not hull.encloses(_view)
	_view = now
	if was_outside or not hull.encloses(_view):
		queue_redraw()


func _draw() -> void:
	stars_shown = 0
	if not _view.has_area() or hull.encloses(_view):
		return
	for part: Rect2 in outside(_view, hull):
		draw_rect(part, SPACE)
	for k: int in STARS:
		_draw_star(k)
	draw_rect(hull.grow(LIP_WIDTH * 0.5), LIP, false, LIP_WIDTH)


func _draw_star(k: int) -> void:
	var near: float = _nearness[k]
	var drift: float = lerpf(DRIFT_FAR, DRIFT_NEAR, near)
	var spot: Vector2 = _spots[k] * _view.size - _view.position * drift
	var at: Vector2 = (_view.position + spot.posmodv(_view.size)).round()
	if hull.has_point(at):
		return
	stars_shown += 1
	var width: float = 2.0 if near > 0.5 else 1.0
	draw_rect(Rect2(at, Vector2.ONE * width), Color(STAR, 0.25 + 0.5 * near))
