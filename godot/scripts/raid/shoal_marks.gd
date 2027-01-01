class_name ShoalMarks
extends Node2D
## What you must read over the top of everything in a fight with the Shoal:
## the time before she bites and how near you are to being spat out, that she is
## open, who is dazed, who is about to come at you, and a glint off a Tug's
## shell. Code-drawn (art bible fx_shoal_marks).

const BITE := Color("e01e2b")
const TELL_GROWS := 30.0

var shoal: Shoal
var player: RaidPlayer
var _clock: float = 0.0


func _process(delta: float) -> void:
	_clock += delta
	if visible or shoal.is_here():
		visible = shoal.is_here()
		queue_redraw()


func _draw() -> void:
	for body: ShoalBody in shoal.pack.bodies:
		if body.i >= 0 and body.i < shoal.swarm.count:
			_draw_body(body)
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


func _draw_body(body: ShoalBody) -> void:
	var at: Vector2 = shoal.swarm.positions[body.i]
	var reach: float = shoal.swarm.radius_of(body.i)
	if body.ping > 0.0:
		var facing: float = shoal.swarm.facings[body.i]
		draw_arc(at, reach + 4.0, facing - 0.9, facing + 0.9, 12, Color.WHITE, 3.0)
	if shoal.her == null:
		return
	if body.daze > 0.0:
		draw_arc(at, reach + 5.0, 0.0, TAU, 24, UiStyle.BRAND, 2.0)
	var tells: Array = [ShoalBody.State.WIND, ShoalBody.State.AIM, ShoalBody.State.GATHER]
	if body.state in tells:
		var closing: float = reach + 4.0 + maxf(body.left, 0.0) * TELL_GROWS
		draw_arc(at, closing, 0.0, TAU, 24, UiStyle.BRAND, 3.0)
