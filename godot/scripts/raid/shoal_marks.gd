class_name ShoalMarks
extends Node2D
## What you must read over the top of everything while She hunts you: the time before
## she bites, how near you are to being spat out, and that she is open. Code-drawn
## (art bible fx_shoal_marks).

const BITE := Color("e01e2b")

var shoal: Shoal
var player: RaidPlayer
var _clock: float = 0.0


func _process(delta: float) -> void:
	_clock += delta
	if visible or shoal.is_here():
		visible = shoal.is_here()
		queue_redraw()


func _draw() -> void:
	var her: ShoalHer = shoal.her
	if her == null:
		return
	if her.state == ShoalHer.State.OPEN:
		var beat: float = 0.5 + 0.5 * sin(_clock * 14.0)
		draw_arc(her.at, 56.0, 0.0, TAU, 48, Color(UiStyle.BRAND, beat), 4.0)
	elif her.state == ShoalHer.State.HAS:
		_draw_grip(her)


## Red runs out as the bite comes; yellow fills as you fire.
func _draw_grip(her: ShoalHer) -> void:
	var at: Vector2 = player.position
	var top: float = -PI * 0.5
	draw_arc(at, 40.0, 0.0, TAU, 40, Color(UiStyle.INK, 0.8), 9.0)
	draw_arc(at, 50.0, 0.0, TAU, 40, Color(UiStyle.INK, 0.8), 11.0)
	draw_arc(at, 40.0, top, top + TAU * clampf(her.left / her.full, 0.0, 1.0), 40, BITE, 5.0)
	draw_arc(at, 50.0, top, top + TAU * her.freed, 40, UiStyle.BRAND, 7.0)
