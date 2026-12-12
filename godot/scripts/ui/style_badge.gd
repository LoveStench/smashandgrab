class_name StyleBadge
extends Control
## HUD style rank (Draft 37), under the threat thermometer: the rank letter
## (it jumps when the rank goes up), what it multiplies by, the chain's kills
## and a bar of the time left to keep it. Hidden below C. Code-drawn
## placeholder (art bible hud_style_rank).

const COLOURS: Array[Color] = [Color("d8dce6"), Color("8fe388"), Color("ffcc33"), Color("ff8a1e")]
const POP_SECONDS := 0.25
const LETTER_SIZE := 36
const BAR := Vector2(40, 4)

var rank: int = StyleMeter.NONE
var scale_by: float = 1.0
var kills: int = 0
var time_left: float = 0.0

var _pop: float = 0.0


func show_style(meter: StyleMeter) -> void:
	if meter.rank() > rank:
		_pop = POP_SECONDS
	rank = meter.rank()
	scale_by = meter.scale()
	kills = meter.kills
	time_left = meter.time_fraction()
	visible = rank != StyleMeter.NONE
	queue_redraw()


func text() -> String:
	return "%s x%s %d" % [StyleMeter.RANKS[rank], _scale_text(), kills] if visible else ""


func _process(delta: float) -> void:
	_pop = maxf(_pop - delta, 0.0)


func _draw() -> void:
	if rank == StyleMeter.NONE:
		return
	var colour: Color = COLOURS[rank]
	var big: int = LETTER_SIZE + roundi(16.0 * _pop / POP_SECONDS)
	_centred(StyleMeter.RANKS[rank], 32.0, big, colour)
	_centred("x" + _scale_text(), 50.0, 16, colour)
	var at := Vector2(roundf((size.x - BAR.x) * 0.5), 56)
	draw_rect(Rect2(at, BAR).grow(1.0), Color.BLACK)
	draw_rect(Rect2(at, Vector2(BAR.x * time_left, BAR.y)), colour)
	_centred("%d KILLS" % kills, 74.0, 10, Color.WHITE)


func _scale_text() -> String:
	return String.num(scale_by, 1).trim_suffix(".0")


func _centred(line: String, baseline: float, font_size: int, colour: Color) -> void:
	var font: Font = get_theme_default_font()
	var at := Vector2(0, baseline)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	draw_string_outline(font, at, line, middle, size.x, font_size, 4, Color.BLACK)
	draw_string(font, at, line, middle, size.x, font_size, colour)
