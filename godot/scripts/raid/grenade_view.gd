class_name GrenadeView
extends Node2D
## Frag grenades in flight, code-drawn (art bible fx_grenade): a dark olive
## body that arcs up and down over its flight above a floor shadow, and a
## fuse light in the blast colour that blinks faster as the burst nears.

const SHADOW := Color(0, 0, 0, 0.35)
## Highest point of the throw arc, in pixels.
const PEAK := 18.0
const RADIUS := 6.0
## How far it tumbles over its flight.
const SPIN := TAU * 1.5
## Fuse blinks per second at the throw and just before the burst.
const BLINK_SLOW := 4.0
const BLINK_FAST := 16.0

var grenades: GrenadeSim

var _drawn: int = 0
var _clock: float = 0.0


func _process(delta: float) -> void:
	_clock += delta
	if grenades != null and (grenades.count() > 0 or _drawn > 0):
		queue_redraw()


## True if the fuse light is lit for a fuse at `progress` (0-1) at `clock`.
static func fuse_lit(progress: float, clock: float) -> bool:
	var rate: float = lerpf(BLINK_SLOW, BLINK_FAST, clampf(progress, 0.0, 1.0))
	return fmod(clock * rate, 1.0) < 0.5


func _draw() -> void:
	_drawn = grenades.count()
	for k: int in _drawn:
		var ground: Vector2 = grenades.positions[k]
		var body: Vector2 = ground - Vector2(0.0, grenades.height(k, PEAK))
		var part: int = GunView.Part.GRENADE
		if fuse_lit(grenades.fuse[k], _clock):
			part = GunView.Part.GRENADE_LIT
		draw_circle(ground + Vector2(0, 2), RADIUS - 1.0, SHADOW)
		draw_set_transform(body.round(), grenades.fuse[k] * SPIN)
		draw_texture_rect_region(
			GunView.GADGETS,
			Rect2(-GunView.PART_SIZE * 0.5, GunView.PART_SIZE),
			Rect2(Vector2(part * GunView.PART_SIZE.x, 0), GunView.PART_SIZE),
		)
		draw_set_transform(Vector2.ZERO)
