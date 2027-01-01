class_name ScorpionFlung
extends RefCounted
## The swarm in the air: bodies its club knocked away, which fly low and hit what
## they meet, and the ones it throws, which come down on a marked spot.

const LOW := 14.0
const LOW_SECONDS := 0.45

var at := Vector2.ZERO
var from := Vector2.ZERO
var to := Vector2.ZERO
var gone: float = 0.0
var full: float = LOW_SECONDS
## The creature, for its picture.
var type: int = 0
var look: int = 0
## Where a thrown one lands and how wide; null for a low one.
var mark: ScorpionAttack
var damage: float = 0.0
var spent: bool = false


func is_lob() -> bool:
	return mark != null


func step(delta: float) -> void:
	gone = minf(gone + delta, full)
	at = from.lerp(to, gone / full)
	spent = spent or gone >= full


## 0 to 1 to 0 over a throw.
func height() -> float:
	return sin(PI * gone / full) if is_lob() else 0.0
