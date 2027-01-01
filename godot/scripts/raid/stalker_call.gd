class_name StalkerCall
extends RefCounted
## Whether the Scorpion is on this hulk, and when it first comes (Stage 16): a rare
## event, settled from the raid's seed so the same launch always answers the same. Pure.

var coming: bool = false
## Seconds into the raid, somewhere between the two in its data.
var at: float = 0.0
var came: bool = false


func _init(def: ScorpionDef, odds: float, rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rng_seed, "stalker"])
	coming = odds >= 1.0 or rng.randf() < odds
	at = rng.randf_range(def.comes_from, maxf(def.comes_from, def.comes_by))


## The chance of it on a hulk `called_by` a kind of ritual ("" for none), for someone who
## has got out alive `extracted` times. A ritual's hulk is a promise of its own, so it
## never turns up there by chance: only where the Sixth Deepening says it will.
static func odds_on(
	def: ScorpionDef,
	difficulty: DifficultyDef,
	called_by: String,
	extracted: int,
) -> float:
	if called_by == HulkSummon.MAJOR and difficulty.hunted_when_called:
		return 1.0
	if not called_by.is_empty() or extracted < def.after_escapes:
		return 0.0
	return difficulty.hunted


## Never for the first time once a pod is set off: that is a fight of its own.
func is_due(seconds: float, pod_set: bool) -> bool:
	return coming and not came and not pod_set and seconds >= at
