class_name RankBadge
extends Control
## What the horde's anger is worth (art bible hud_rank; Draft 98): LOOT and what
## it is multiplied by beside the skull, in the colour of its fire, and HELD or
## LOCKED under the bar. The rank's letter is on the bar (ThreatGauge).

## The right end of LOOT's baseline, and of the number under it.
const LOOT_AT := Vector2(80, 18)
const AMOUNT_AT := Vector2(80, 44)
const AMOUNT_SIZE := 32
## The middle of the word under the bar's own name.
const STATE_AT := Vector2(120, 384)

var rank: int = 0
var amount: float = 1.0
var locked: bool = false
var held: bool = false


func show_rank(meter: ThreatMeter) -> void:
	var before: Array = [rank, amount, locked, held]
	rank = meter.rank()
	amount = meter.amount()
	locked = meter.locked
	held = meter.held
	visible = true
	if before != [rank, amount, locked, held]:
		queue_redraw()


## "S x3", "S x3 HELD" in the breath between waves, or "S x3 LOCKED".
func text() -> String:
	return ("%s x%s %s" % [ThreatMeter.RANKS[rank], amount_text(), state_text()]).strip_edges()


## LOOT and its number, on the screen.
func area() -> Rect2:
	var wide: float = maxf(HudParts.wide("LOOT"), HudParts.wide("X" + amount_text(), AMOUNT_SIZE))
	var top: float = LOOT_AT.y - UiStyle.SMALL
	return Rect2(global_position + Vector2(LOOT_AT.x - wide, top), Vector2(wide, AMOUNT_AT.y - top))


func state_text() -> String:
	if locked:
		return "LOCKED"
	return "HELD" if held else ""


## "1.5", or "2" for a whole number.
func amount_text() -> String:
	return String.num(amount, 1).trim_suffix(".0")


func _draw() -> void:
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	HudParts.words(self, LOOT_AT, "LOOT", UiStyle.PAPER, UiStyle.SMALL, right)
	var colour: Color = RaidPalette.RANK_TEXT[rank]
	HudParts.words(self, AMOUNT_AT, "X" + amount_text(), colour, AMOUNT_SIZE, right)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	HudParts.words(self, STATE_AT, state_text(), UiStyle.PAPER, UiStyle.SMALL, middle)
