class_name EntryBurner
extends Node2D
## The drop ship's afterburners (Draft 91), lit as it speeds up to ram the hulk: a
## flash and a ring as they catch, then two blue-white flames that grow all the
## way to the hull. Added to what is behind them, so they glow.

const EDGE := Color(0.12, 0.3, 1.0, 0.55)
const BODY := Color(0.3, 0.7, 1.0, 0.75)
const CORE := Color(1.0, 0.96, 0.88, 1.0)
const GLOW := Color(0.25, 0.5, 1.0, 0.4)
## The two nozzles from the middle of the ship's picture, at full size.
const NOZZLES: Array[Vector2] = [Vector2(-6.5, 8), Vector2(6.5, 8)]
## The flame's length: as it catches, and at the hull.
const LONG := Vector2(90, 260)
const CATCH_SECONDS := 0.07
const WIDE := 10.0
const FLICKER := 0.12
const FLICKER_FPS := 30.0
const DIAMONDS := 5
const RING_SECONDS := 0.28
const RING_REACH := 300.0
const FLASH_SECONDS := 0.16
## Of the round lights.
const SIDES := 24

var level: EntryLevel


func setup(entry_level: EntryLevel) -> void:
	level = entry_level
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = glow


func sync(_delta: float) -> void:
	visible = is_lit()
	queue_redraw()


func is_lit() -> bool:
	var seq: EntrySequence = level.sequence
	return seq.boost() > 0.0 and seq.phase < EntrySequence.Phase.IMPACT


## The flames' length now in pixels, without the flicker.
func length() -> float:
	if not is_lit():
		return 0.0
	var caught: float = minf(level.sequence.boost_seconds() / CATCH_SECONDS, 1.0)
	return caught * lerpf(LONG.x, LONG.y, level.sequence.boost())


func _draw() -> void:
	var seconds: float = level.sequence.boost_seconds()
	var ship: Vector2 = level.overlay().ship_at()
	var size: float = level.overlay().ship_size()
	_draw_catch(ship + Vector2(0, NOZZLES[0].y * size), seconds)
	for k: int in NOZZLES.size():
		var beat: int = int(seconds * FLICKER_FPS) + k
		var flicker: float = 1.0 + FLICKER * (1.0 if beat % 2 == 0 else -1.0)
		_draw_flame(ship + NOZZLES[k] * size, length() * flicker, WIDE * sqrt(size))


func _draw_flame(from: Vector2, long: float, wide: float) -> void:
	_draw_disc(from, wide * 5.0, GLOW)
	draw_colored_polygon(_flame(from, long, wide * 1.5), EDGE)
	draw_colored_polygon(_flame(from, long * 0.78, wide), BODY)
	draw_colored_polygon(_flame(from, long * 0.5, wide * 0.5), CORE)
	for k: int in DIAMONDS:
		var share: float = (k + 1.0) / (DIAMONDS + 1.0)
		var at: Vector2 = from + Vector2(0, long * 0.7 * share)
		var side: float = wide * 0.75 * (1.0 - share * 0.6)
		draw_colored_polygon(
			[
				at + Vector2(0, -side * 1.6),
				at + Vector2(side, 0),
				at + Vector2(0, side * 1.6),
				at + Vector2(-side, 0),
			],
			Color(CORE, 0.8 * (1.0 - share)),
		)


## A flame down from `from`: widest near the nozzle, then a long point.
static func _flame(from: Vector2, long: float, wide: float) -> PackedVector2Array:
	return [
		from + Vector2(-wide * 0.6, 0),
		from + Vector2(wide * 0.6, 0),
		from + Vector2(wide, long * 0.12),
		from + Vector2(wide * 0.55, long * 0.5),
		from + Vector2(0, maxf(long, 1.0)),
		from + Vector2(-wide * 0.55, long * 0.5),
		from + Vector2(-wide, long * 0.12),
	]


## The burst as they catch.
func _draw_catch(at: Vector2, seconds: float) -> void:
	var left: float = 1.0 - seconds / FLASH_SECONDS
	if left > 0.0:
		_draw_disc(at, 190.0, Color(0.7, 0.85, 1.0, left * Settings.flash()))
	var out: float = seconds / RING_SECONDS
	if out < 1.0:
		var reach: float = RING_REACH * (1.0 - (1.0 - out) * (1.0 - out))
		draw_set_transform(at, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, reach, 0.0, TAU, 48, Color(0.6, 0.85, 1.0, 1.0 - out), 5.0)
		draw_set_transform(Vector2.ZERO)


func _draw_disc(at: Vector2, reach: float, colour: Color) -> void:
	draw_disc(self, at, reach, colour)


## Light round `at`, gone at `reach`.
static func draw_disc(canvas: CanvasItem, at: Vector2, reach: float, colour: Color) -> void:
	var points := PackedVector2Array([at])
	var colours := PackedColorArray([colour])
	var faces := PackedInt32Array()
	for k: int in SIDES:
		points.append(at + Vector2.from_angle(k * TAU / SIDES) * reach)
		colours.append(Color(colour, 0.0))
		faces.append_array([0, 1 + k, 1 + (k + 1) % SIDES])
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), faces, points, colours)
