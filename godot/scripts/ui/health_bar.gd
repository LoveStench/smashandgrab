class_name HealthBar
extends Control
## HUD health bar (Draft 29): the fill, the chunk just lost lingering in white
## above it (HurtFeedback.trail), and the numbers to its right. Code-drawn
## placeholder (art bible hud_health_bar).

const BAR := Vector2(96, 10)
const TEXT_GAP := 6.0

var feedback: HurtFeedback
var health: int = 100
var max_health: int = 100


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var top: float = roundf((size.y - BAR.y) * 0.5)
	var box := Rect2(Vector2(0, top), BAR)
	draw_rect(box.grow(1.0), Color.BLACK)
	draw_rect(box, RaidPalette.HEALTH_BACK)
	var fill: float = feedback.fraction if feedback != null else 1.0
	var trail: float = feedback.trail if feedback != null else fill
	if trail > fill:
		draw_rect(Rect2(box.position, Vector2(BAR.x * trail, BAR.y)), RaidPalette.HEALTH_LAG)
	draw_rect(Rect2(box.position, Vector2(BAR.x * fill, BAR.y)), RaidPalette.HEALTH)
	var font: Font = get_theme_default_font()
	var text: String = "%d / %d" % [health, max_health]
	var at := Vector2(BAR.x + TEXT_GAP, top + BAR.y * 0.5 + 6)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


func text() -> String:
	return "%d / %d" % [health, max_health]
