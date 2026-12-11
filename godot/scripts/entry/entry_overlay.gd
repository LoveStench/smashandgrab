class_name EntryOverlay
extends Node2D
## Over everything in the entry: the launch flash, then at the end the
## insertion (D8, Draft 34): "PREPARE FOR INSERTION" as the hulk's hull
## scrolls in, the hull wall rushing up to fill the screen with the ship
## growing into it, then the impact (a white flash, the breach and a shake).
## The raid then fades in from white (InsertionIntro). Drawn in code.

const FLASH := Color("fff6c8")
const WARN := Color("ffb04a")
const PLATE := Color("2a2e38")
const PLATE_SEAM := Color("20232b")
const PLATE_EDGE := Color("444a58")
const BREACH := Color("05060a")
const SHIP_TEXTURE := preload("res://assets/art/entry/ship.png")
const HULL_BAND := 90.0
const BLINK_MSEC := 250
const SHIP_GROW := 2.4

var level: EntryLevel
var _font: Font = ThemeDB.fallback_font


func setup(entry_level: EntryLevel) -> void:
	level = entry_level


func sync() -> void:
	queue_redraw()


## The words shown now ("" for none), for tests.
func banner() -> String:
	match level.sequence.phase:
		EntrySequence.Phase.WARNING:
			return "PREPARE FOR INSERTION"
		EntrySequence.Phase.IMPACT:
			return "IMPACT"
	return ""


func _draw() -> void:
	var seq: EntrySequence = level.sequence
	match seq.phase:
		EntrySequence.Phase.FLASH:
			_fill(FLASH, 1.0 - seq.progress())
		EntrySequence.Phase.WARNING:
			_draw_hull(level.field_origin.x, level.def.field_width, HULL_BAND * seq.progress())
			if (Time.get_ticks_msec() / BLINK_MSEC) % 2 == 0:
				_banner(banner(), 250.0, WARN)
		EntrySequence.Phase.RUSH:
			var t: float = seq.progress() * seq.progress()
			_draw_hull(0.0, 960.0, lerpf(HULL_BAND, 540.0, t))
			_draw_rushing_ship(t)
		EntrySequence.Phase.IMPACT:
			_draw_hull(0.0, 960.0, 540.0)
			_draw_breach()
			_fill(Color.WHITE, 0.9 * (1.0 - seq.progress()))
			_banner(banner(), 60.0, Color.WHITE)


func _fill(colour: Color, alpha: float) -> void:
	var c := colour
	c.a = clampf(alpha, 0.0, 1.0)
	draw_rect(Rect2(0, 0, 960, 540), c)


## Hull plating from the top of the screen down to `height`.
func _draw_hull(x: float, width: float, height: float) -> void:
	if height <= 0.0:
		return
	draw_rect(Rect2(x, 0, width, height), PLATE)
	var seam_x: float = x - fposmod(x, 32.0)
	while seam_x < x + width:
		draw_rect(Rect2(maxf(seam_x, x), 0, 1, height), PLATE_SEAM)
		seam_x += 32.0
	var seam_y: float = 32.0
	while seam_y < height:
		draw_rect(Rect2(x, seam_y, width, 1), PLATE_SEAM)
		seam_y += 32.0
	draw_rect(Rect2(x, height - 6.0, width, 6.0), PLATE_EDGE)


func _draw_rushing_ship(t: float) -> void:
	var ship: Vector2 = level.field_origin + level.run.ship.position
	var at := Vector2(lerpf(ship.x, 480.0, t), lerpf(ship.y, 280.0, t))
	var size: Vector2 = SHIP_TEXTURE.get_size() * lerpf(1.0, SHIP_GROW, t)
	draw_texture_rect(SHIP_TEXTURE, Rect2(at - size / 2.0, size), false)


func _draw_breach() -> void:
	var c := Vector2(480, 280)
	var points := PackedVector2Array(
		[
			c + Vector2(-70, -80),
			c + Vector2(60, -70),
			c + Vector2(95, 10),
			c + Vector2(40, 85),
			c + Vector2(-55, 70),
			c + Vector2(-95, -5),
		],
	)
	draw_colored_polygon(points, BREACH)


func _banner(text: String, y: float, colour: Color) -> void:
	if text.is_empty():
		return
	draw_string_outline(
		_font,
		Vector2(0, y),
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		960,
		32,
		6,
		Color.BLACK,
	)
	draw_string(_font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, 960, 32, colour)
