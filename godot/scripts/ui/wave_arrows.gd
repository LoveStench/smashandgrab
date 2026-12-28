class_name WaveArrows
extends Control
## The warning before a wave (Draft 66): three yellow chevrons at the screen's
## edge for each way it comes from, pointing in, blinking until it is here.
## They sit clear of the HUD and are never magenta, which is enemy fire.
## Code-drawn (art bible hud_wave_arrows).

const FRAME := Rect2(34, 96, 846, 348)
const CENTRE := Vector2(480, 270)
const BLINKS := 4.0
const GAP := 26.0

## A shout to stay clear of (screen), so neither hides the other.
var keep_clear := Rect2()

var _places := PackedVector2Array()
var _left: float = 0.0


## `places` (world) are where the wave will show itself.
func warn(places: PackedVector2Array, seconds: float) -> void:
	_places = places.duplicate()
	_left = seconds
	visible = not _places.is_empty() and seconds > 0.0
	queue_redraw()


## How many ways are being warned of.
func count() -> int:
	return _places.size() if visible else 0


func _process(delta: float) -> void:
	if not visible:
		return
	_left -= delta
	visible = _left > 0.0
	queue_redraw()


## Where on the frame the way to `offset` (from the screen's centre) is cut.
static func spot(offset: Vector2) -> Vector2:
	var reach: Vector2 = FRAME.size * 0.5
	var across: float = reach.x / maxf(absf(offset.x), 0.001)
	var down: float = reach.y / maxf(absf(offset.y), 0.001)
	return (FRAME.get_center() + offset * minf(across, down)).round()


## The same spot, but under `area` if the chevrons would land on it.
static func spot_clear_of(offset: Vector2, area: Rect2) -> Vector2:
	var at: Vector2 = spot(offset)
	if area.has_area() and area.grow_individual(GAP + 11.0, 9.0, GAP + 11.0, 9.0).has_point(at):
		at.y = area.end.y + 14.0
	return at


func _draw() -> void:
	if fmod(_left * BLINKS, 1.0) < 0.35:
		return
	var camera: Transform2D = get_viewport().get_canvas_transform()
	for place: Vector2 in _places:
		var offset: Vector2 = camera * place - CENTRE
		if offset == Vector2.ZERO:
			continue
		var inward: Vector2 = -_main_axis(offset)
		for k: int in [-1, 0, 1]:
			_chevron(spot_clear_of(offset, keep_clear) + inward.orthogonal() * GAP * k, inward)


## The edge of the screen it comes over: chevrons line up along that edge.
static func _main_axis(offset: Vector2) -> Vector2:
	var reach: Vector2 = FRAME.size * 0.5
	if absf(offset.x) / reach.x >= absf(offset.y) / reach.y:
		return Vector2(signf(offset.x), 0)
	return Vector2(0, signf(offset.y))


func _chevron(at: Vector2, ahead: Vector2) -> void:
	var side: Vector2 = ahead.orthogonal()
	var points := PackedVector2Array(
		[at - ahead * 8.0 + side * 11.0, at + ahead * 9.0, at - ahead * 8.0 - side * 11.0]
	)
	draw_colored_polygon(points, UiStyle.BRAND)
	draw_polyline(points + PackedVector2Array([points[0]]), UiStyle.INK, 2.0)
