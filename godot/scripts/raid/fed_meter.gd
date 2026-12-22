class_name FedMeter
extends RefCounted
## How full the flesh gun in hand is (Draft 53). Kills made by flesh guns feed
## it, big creatures more; it goes hungry again as time passes. Its fullness
## sets the gun's stage, 1 to 3 (WeaponDef.at_stage).

const FULL := 20.0
const BIG_MEAL := 6.0
const HUNGER_PER_SECOND := 2.0
const SECOND_STAGE_AT := 5.0
const THIRD_STAGE_AT := 13.0

var value: float = 0.0
## The stage went up since the caller last looked (it clears this).
var just_grew: bool = false


func stage() -> int:
	if value > THIRD_STAGE_AT:
		return 3
	return 2 if value > SECOND_STAGE_AT else 1


func feed(big: bool) -> void:
	var before: int = stage()
	value = minf(value + (BIG_MEAL if big else 1.0), FULL)
	just_grew = just_grew or stage() > before


func tick(delta: float) -> void:
	value = maxf(value - HUNGER_PER_SECOND * delta, 0.0)


func clear() -> void:
	value = 0.0
	just_grew = false
