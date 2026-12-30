class_name RunPicks
extends RefCounted
## The power-ups picked this raid (DESIGN §4, Draft 68) and what the next pick
## offers. Pure; the same seed offers the same picks.

var rules: PickRules

var _held: Dictionary[String, int] = { }
var _rng := RandomNumberGenerator.new()


func _init(pick_rules: PickRules, rng_seed: int) -> void:
	rules = pick_rules
	_rng.seed = rng_seed


## Whether a pick comes after wave number `wave` (counted from 1).
func is_due(wave: int) -> bool:
	return wave > 0 and wave % rules.every_waves == 0


func held(pick_id: String) -> int:
	return _held.get(pick_id, 0)


## Takes one. False if it cannot get any stronger.
func add(pick_id: String) -> bool:
	if rules.pick(pick_id) == null or held(pick_id) >= PickDef.MOST:
		return false
	_held[pick_id] = held(pick_id) + 1
	return true


## The main number of a held power-up (0 without it).
func amount(pick_id: String) -> float:
	var count: int = held(pick_id)
	return rules.pick(pick_id).amount_at(count) if count > 0 else 0.0


## Different ones to choose from; fewer once most are at their strongest.
func offer() -> Array[PickDef]:
	var open: Array[PickDef] = []
	for each: PickDef in rules.picks:
		if held(each.id) < PickDef.MOST:
			open.append(each)
	var out: Array[PickDef] = []
	while out.size() < rules.choices and not open.is_empty():
		out.append(open.pop_at(_rng.randi_range(0, open.size() - 1)))
	return out


## The different ones held, in the order they were taken.
func taken() -> Array[PickDef]:
	var out: Array[PickDef] = []
	for pick_id: String in _held:
		out.append(rules.pick(pick_id))
	return out


## For the run log: "HOT HEELS", or "HOT HEELS +" for two.
func labels() -> PackedStringArray:
	var out := PackedStringArray()
	for pick_id: String in _held:
		out.append(rules.pick(pick_id).name + (" +" if _held[pick_id] > 1 else ""))
	return out
