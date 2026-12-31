class_name HealthBar
extends Control
## HUD health bar (Draft 29): the fill, the chunk just lost lingering in white
## above it (HurtFeedback.trail), and the health left to its right. Code-drawn
## (art bible hud_health_bar).

const BAR := Vector2(140, 14)
const TEXT_GAP := 8.0

var feedback: HurtFeedback
var health: int = 100
var max_health: int = 100
## What was last drawn: the number, the fill and the chunk just lost, in pixels.
var _shown := Vector3i(-1, -1, -1)


func _process(_delta: float) -> void:
	var fill: int = HudParts.filled(BAR.x, feedback.fraction) if feedback != null else -1
	var trail: int = HudParts.filled(BAR.x, feedback.trail) if feedback != null else -1
	var now := Vector3i(health, fill, trail)
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	var box := Rect2(Vector2(0, roundf((size.y - BAR.y) * 0.5)), BAR)
	var fill: float = feedback.fraction if feedback != null else 1.0
	var trail: float = feedback.trail if feedback != null else fill
	HudParts.bar(self, box, fill, RaidPalette.HEALTH, trail)
	var at := Vector2(BAR.x + TEXT_GAP, box.get_center().y + 5.0)
	HudParts.words(
		self,
		at,
		str(health),
		UiStyle.PAPER,
		UiStyle.SMALL,
		HORIZONTAL_ALIGNMENT_LEFT,
		0,
	)


func text() -> String:
	return "%d / %d" % [health, max_health]
