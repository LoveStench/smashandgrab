class_name OxygenBar
extends Control
## HUD oxygen bar (Draft 37), under the health bar and the same size: the
## tank in cyan, red once low, with a notch at each callout (50%, 25%, 10%).
## The time is the Oxygen label to its right. Code-drawn (art
## bible hud_oxygen_bar).

var fraction: float = 1.0
var low: bool = false


func set_oxygen(share: float, is_low: bool) -> void:
	var wide: float = HealthBar.BAR.x
	var changed: bool = (
		low != is_low or HudParts.filled(wide, share) != HudParts.filled(wide, fraction)
	)
	fraction = clampf(share, 0.0, 1.0)
	low = is_low
	if changed:
		queue_redraw()


func _draw() -> void:
	var bar: Vector2 = HealthBar.BAR
	var box := Rect2(Vector2(0, roundf((size.y - bar.y) * 0.5)), bar)
	HudParts.bar(self, box, fraction, RaidPalette.VIGNETTE if low else RaidPalette.OXYGEN)
	for percent: int in OxygenTank.CALLOUTS:
		var x: float = roundf(bar.x * percent / 100.0)
		draw_rect(Rect2(box.position + Vector2(x, 0), Vector2(1, bar.y)), Color.BLACK)
