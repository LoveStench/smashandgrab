class_name ThreatMeter
extends RefCounted
## Threat (0-100; DESIGN §5, Draft 40): your pace. It starts empty, kills and
## broken containers raise it, and after a short grace with nothing added it
## falls slowly. Its bands are the ranks C, B, A and S, which set loot quality
## and amount. Setting off a life pod locks it for the rest of the raid.

const FULL := 100.0
const RANKS: Array[String] = ["C", "B", "A", "S"]
## What the horde is at each rank.
const MOODS: Array[String] = ["ASLEEP", "AWAKE", "ANGRY", "FURIOUS"]
const NONE := -1

var def: RaidDef
var value: float = 0.0
## The highest threat this raid (run log).
var peak: float = 0.0
var locked: bool = false
## The breath between two waves (Draft 66): it cannot fall, and the grace
## starts again when the breath is over.
var held: bool = false
## It never falls again this raid (the reactor core, Draft 68).
var steady: bool = false
## The rank just climbed to, until the caller clears it.
var just_reached: int = NONE
## True on the tick it locked (caller clears).
var just_locked: bool = false

var _quiet: float = 0.0


func _init(raid_def: RaidDef) -> void:
	def = raid_def


## Adds threat and restarts the grace (nothing once locked).
func add(points: float) -> void:
	if points <= 0.0 or locked:
		return
	_quiet = 0.0
	var before: int = rank()
	value = minf(value + points, FULL)
	peak = maxf(peak, value)
	if rank() > before:
		just_reached = rank()


## You are still in the fight (a bullet cut, a prize opened): restarts the
## grace without adding threat.
func stir() -> void:
	_quiet = 0.0


## Falls once the grace is over.
func tick(delta: float) -> void:
	if locked:
		return
	if held or steady:
		_quiet = 0.0
		return
	_quiet += delta
	if _quiet > def.threat_grace_seconds:
		value = maxf(value - def.threat_fall_per_second * delta, 0.0)


func lock() -> void:
	if not locked:
		locked = true
		just_locked = true


## The grace has run out and the meter is dropping.
func is_falling() -> bool:
	return (
		not locked and not held and not steady and value > 0.0 and _quiet > def.threat_grace_seconds
	)


func fraction() -> float:
	return value / FULL


## Index into RANKS.
func rank() -> int:
	return rank_at(value)


func rank_at(threat: float) -> int:
	if threat >= def.rank_s_at:
		return 3
	if threat >= def.rank_a_at:
		return 2
	return 1 if threat >= def.rank_b_at else 0


func letter() -> String:
	return RANKS[rank()]


## What the rank multiplies a drop's bits and item chance by.
func amount() -> float:
	match rank():
		3:
			return def.rank_s_amount
		2:
			return def.rank_a_amount
		1:
			return def.rank_b_amount
	return 1.0


## The rank's loot quality (0-100).
func quality() -> float:
	match rank():
		3:
			return def.rank_s_quality
		2:
			return def.rank_a_quality
		1:
			return def.rank_b_quality
	return 0.0


## Where each rank starts on the meter (0-1), C first.
func band_starts() -> PackedFloat32Array:
	return PackedFloat32Array(
		[0.0, def.rank_b_at / FULL, def.rank_a_at / FULL, def.rank_s_at / FULL]
	)
