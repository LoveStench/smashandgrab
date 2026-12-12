class_name OxygenBar
extends Control
## HUD oxygen bar (Draft 37), under the health bar and the same size: the
## tank in cyan, red once low, with a notch at each callout (50%, 25%, 10%).
## The time is the Oxygen label to its right. Code-drawn placeholder (art
## bible hud_oxygen_bar).

var fraction: float = 1.0
var low: bool = false


func set_oxygen(share: float, is_low: bool) -> void:
	fraction = clampf(share, 0.0, 1.0)
	low = is_low
	queue_redraw()


func _draw() -> void:
	var bar: Vector2 = HealthBar.BAR
	var box := Rect2(Vector2(0, roundf((size.y - bar.y) * 0.5)), bar)
	draw_rect(box.grow(1.0), Color.BLACK)
	draw_rect(box, RaidPalette.HEALTH_BACK)
	var fill: Color = RaidPalette.VIGNETTE if low else RaidPalette.OXYGEN
	draw_rect(Rect2(box.position, Vector2(bar.x * fraction, bar.y)), fill)
	for percent: int in OxygenTank.CALLOUTS:
		var x: float = roundf(bar.x * percent / 100.0)
		draw_rect(Rect2(box.position + Vector2(x, 0), Vector2(1, bar.y)), Color.BLACK)
