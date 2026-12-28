class_name RankBadge
extends Control
## HUD threat rank (Draft 40), under the threat meter: the rank letter, bigger
## with each rank and jumping when it goes up, and what it multiplies loot by.
## Once a life pod locks threat the letter is stamped down with LOCKED under
## it. Code-drawn (art bible hud_rank).

const POP_SECONDS := 0.35
const STAMP_SECONDS := 0.3
const LETTER_SIZES: Array[int] = [28, 28, 40, 40]
const POP_GROWTH := 0.5
const STAMP_GROWTH := 1.8
const LETTER_AT := Vector2(82, 24)

var rank: int = 0
var amount: float = 1.0
var locked: bool = false
var held: bool = false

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
	held = meter.held
	visible = true
	queue_redraw()


## "S x3", "S x3 HELD" in the breath between waves, or "S x3 LOCKED".
func text() -> String:
	var line: String = "%s x%s" % [ThreatMeter.RANKS[rank], amount_text()]
	if locked:
		return line + " LOCKED"
	return line + (" HELD" if held else "")


func _process(delta: float) -> void:
	_pop = maxf(_pop - delta, 0.0)
	_stamp = maxf(_stamp - delta, 0.0)


## The letter keeps its own font size and is only scaled while it jumps, so it
## rests on whole pixels.
func _draw() -> void:
	var colour: Color = RaidPalette.RANKS[rank]
	var grown: float = 1.0 + POP_GROWTH * _pop / POP_SECONDS + STAMP_GROWTH * _stamp / STAMP_SECONDS
	draw_set_transform(LETTER_AT, 0.0, Vector2.ONE * grown)
	var title: Font = get_theme_font(&"font", &"TitleM")
	var letter: String = ThreatMeter.RANKS[rank]
	var letter_size: int = LETTER_SIZES[rank]
	var wide: float = title.get_string_size(letter, 0, -1, letter_size).x
	_outlined(title, Vector2(roundf(-wide * 0.5), letter_size * 0.36), letter, letter_size, colour)
	draw_set_transform(Vector2.ZERO)
	var font: Font = get_theme_font(&"font", &"Label")
	_outlined(font, Vector2(14, 20), "LOOT", UiStyle.SMALL, UiStyle.PAPER)
	_outlined(font, Vector2(14, 38), "X%s" % amount_text(), UiStyle.SMALL, UiStyle.PAPER)
	if locked:
		_outlined(font, Vector2(54, 62), "LOCKED", UiStyle.SMALL, UiStyle.PAPER)
	elif held:
		_outlined(font, Vector2(66, 62), "HELD", UiStyle.SMALL, UiStyle.PAPER)


## "1.5", or "2" for a whole number.
func amount_text() -> String:
	return String.num(amount, 1).trim_suffix(".0")


func _outlined(font: Font, at: Vector2, line: String, font_size: int, colour: Color) -> void:
	draw_string_outline(font, at, line, 0, -1, font_size, 6, UiStyle.INK)
	draw_string(font, at, line, 0, -1, font_size, colour)
