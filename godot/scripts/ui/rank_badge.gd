class_name RankBadge
extends Control
## HUD threat rank (Draft 40), under the threat meter: the rank letter, bigger
## with each rank and jumping when it goes up, and what it multiplies loot by.
## Once a life pod locks threat the letter is stamped down with LOCKED under
## it. Code-drawn placeholder (art bible hud_rank).

const POP_SECONDS := 0.35
const STAMP_SECONDS := 0.3
const LETTER_SIZES: Array[int] = [28, 34, 42, 52]
const STAMP_GROWTH := 90.0

var rank: int = 0
var amount: float = 1.0
var locked: bool = false

var _pop: float = 0.0
var _stamp: float = 0.0


func show_rank(meter: ThreatMeter) -> void:
	if meter.rank() > rank:
		_pop = POP_SECONDS
	if meter.locked and not locked:
		_stamp = STAMP_SECONDS
	rank = meter.rank()
	amount = meter.amount()
	locked = meter.locked
	visible = true
	queue_redraw()


## "S x3", or "S x3 LOCKED".
func text() -> String:
	var line: String = "%s x%s" % [ThreatMeter.RANKS[rank], _amount_text()]
	return line + (" LOCKED" if locked else "")


func _process(delta: float) -> void:
	_pop = maxf(_pop - delta, 0.0)
	_stamp = maxf(_stamp - delta, 0.0)


func _draw() -> void:
	var colour: Color = RaidPalette.RANKS[rank]
	var big: float = LETTER_SIZES[rank] + 22.0 * _pop / POP_SECONDS
	big += STAMP_GROWTH * _stamp / STAMP_SECONDS
	_centred(ThreatMeter.RANKS[rank], 42.0, roundi(big), colour)
	_centred("x%s LOOT" % _amount_text(), 60.0, 12, colour)
	if locked:
		_centred("LOCKED", 76.0, 12, Color.WHITE)


func _amount_text() -> String:
	return String.num(amount, 1).trim_suffix(".0")


func _centred(line: String, baseline: float, font_size: int, colour: Color) -> void:
	var font: Font = get_theme_default_font()
	var wide: float = size.x + 120.0
	var at := Vector2(-60.0, baseline)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	draw_string_outline(font, at, line, middle, wide, font_size, 4, Color.BLACK)
	draw_string(font, at, line, middle, wide, font_size, colour)
