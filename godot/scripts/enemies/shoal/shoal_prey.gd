class_name ShoalPrey
extends RefCounted
## The player as the Shoal sees them, and what it does to them this tick. The
## raid fills in the first half before a step and carries out the second after
## it, so the rules never touch the player's node.

const FASTEST := 160.0
const SETTLE := 9.0

var at := Vector2.ZERO
## Where they are walking, smoothed; being thrown does not count.
var velocity := Vector2.ZERO
var dashing: bool = false
var dash_way := Vector2.ZERO
## They dashed just now and have no dash left.
var spent: bool = false
var firing: bool = false
var health: float = 100.0
var max_health: float = 100.0

## Moved this far.
var push := Vector2.ZERO
## Thrown at this speed, if thrown.
var throw := Vector2.ZERO
var thrown: bool = false
var pain: float = 0.0
var dash_stopped: bool = false
var dash_back: bool = false
## In her mouth, and where that is.
var gripped: bool = false
var mouth := Vector2.ZERO
## The share of walking speed left by whatever holds on.
var drag: float = 1.0

var _last := Vector2.INF


## Notes where they are now; `carried` is how fast something else moves them.
func watch(now: Vector2, carried: Vector2, delta: float) -> void:
	var walked := Vector2.ZERO
	if _last != Vector2.INF and delta > 0.0:
		walked = ((now - _last - push) / delta - carried).limit_length(FASTEST)
	velocity = velocity.lerp(walked, minf(delta * SETTLE, 1.0))
	at = now
	_last = now


## Clears last tick's doings.
func settle() -> void:
	push = Vector2.ZERO
	thrown = false
	pain = 0.0
	dash_stopped = false
	dash_back = false
	drag = 1.0


func fling(speed: Vector2) -> void:
	throw = speed
	thrown = true


## Hurts them; unless `deadly`, it leaves them at least 1 health.
func hurt(amount: float, deadly: bool = false) -> void:
	pain += amount if deadly else clampf(amount, 0.0, maxf(health - pain - 1.0, 0.0))
