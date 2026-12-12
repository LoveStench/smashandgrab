class_name StyleMeter
extends RefCounted
## The style rank (DESIGN §5, Draft 37): the reward for fighting fast. Each
## kill keeps a chain alive for `style_seconds`; longer chains rank up from C
## through B and A to S. The rank's scale multiplies the bits and item
## chance of every kill, and its threat by a share of that. The chain breaks when its time runs out.

const RANKS: Array[String] = ["C", "B", "A", "S"]
const NONE := -1

var def: RaidDef
## Kills in the chain now, and the longest chain this raid.
var kills: int = 0
var best: int = 0
## The rank just reached (B or better) since the caller last cleared it.
var just_reached: int = NONE

var _left: float = 0.0


func _init(raid_def: RaidDef) -> void:
	def = raid_def


func on_kill() -> void:
	var before: int = rank()
	kills += 1
	best = maxi(best, kills)
	_left = def.style_seconds
	if rank() > maxi(before, 0):
		just_reached = rank()


func tick(delta: float) -> void:
	if kills == 0:
		return
	_left -= delta
	if _left <= 0.0:
		_left = 0.0
		kills = 0


## Index into RANKS for the chain now, or NONE.
func rank() -> int:
	return rank_for(kills)


func rank_for(chain: int) -> int:
	if chain >= def.style_s_kills:
		return 3
	if chain >= def.style_a_kills:
		return 2
	if chain >= def.style_b_kills:
		return 1
	return 0 if chain >= def.style_c_kills else NONE


## "S", "A", "B", "C", or "" below C.
func letter_for(chain: int) -> String:
	var found: int = rank_for(chain)
	return "" if found == NONE else RANKS[found]


## What the rank multiplies each kill's bits and item chance by.
func scale() -> float:
	match rank():
		3:
			return def.style_s_scale
		2:
			return def.style_a_scale
		1:
			return def.style_b_scale
	return 1.0


## What the rank multiplies each kill's threat by: part of the bonus.
func threat_scale() -> float:
	return 1.0 + (scale() - 1.0) * def.style_threat_share


## Share of the chain's time left (0-1).
func time_fraction() -> float:
	return clampf(_left / def.style_seconds, 0.0, 1.0) if def.style_seconds > 0.0 else 0.0
