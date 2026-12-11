class_name RunBuffs
extends RefCounted
## The buffs a run carries from the entry into the raid (D3-D5, Draft 34).
## `max_slots` kinds at once, each stacking up to `max_stacks`. A new kind
## when every slot is full replaces the oldest slot (D4). A hit with no
## defence pulses left takes away the newest stack gained (D5). Run power:
## held in the RunKit, never saved, gone when the raid ends.

enum Added {
	ADDED,
	STACKED,
	REPLACED,
	MAXED,
	UNKNOWN,
}

var max_slots: int = 3
var max_stacks: int = 3
## Buff kinds held, oldest slot first.
var slots: Array[String] = []
var stacks: Dictionary[String, int] = { }
## The kind replaced by the last add() that returned REPLACED.
var replaced: String = ""

var _defs: Dictionary[String, BuffDef] = { }
## Every stack gained, in order (the newest last), for lose_newest().
var _gains: Array[String] = []


func _init(defs: Array[BuffDef], slot_count: int = 3, stack_cap: int = 3) -> void:
	for def: BuffDef in defs:
		_defs[def.id] = def
	max_slots = maxi(slot_count, 1)
	max_stacks = maxi(stack_cap, 1)


func buff_def(id: String) -> BuffDef:
	return _defs.get(id)


func is_empty() -> bool:
	return slots.is_empty()


## Stacks held across every slot.
func stack_count() -> int:
	return _gains.size()


## Picks up one stack of `id`.
func add(id: String) -> Added:
	if not _defs.has(id):
		return Added.UNKNOWN
	if slots.has(id):
		if stacks[id] >= max_stacks:
			return Added.MAXED
		stacks[id] += 1
		_gains.append(id)
		return Added.STACKED
	var result: Added = Added.ADDED
	if slots.size() >= max_slots:
		replaced = slots[0]
		_drop(replaced)
		result = Added.REPLACED
	slots.append(id)
	stacks[id] = 1
	_gains.append(id)
	return result


## Takes away the newest stack gained; returns its kind, or "" if none.
func lose_newest() -> String:
	if _gains.is_empty():
		return ""
	var id: String = _gains.pop_back()
	stacks[id] -= 1
	if stacks[id] <= 0:
		_drop(id)
	return id


func clear() -> void:
	slots.clear()
	stacks.clear()
	_gains.clear()
	replaced = ""


## The summed bonus to `stat` (a BuffDef.STATS name).
func total(stat: String) -> float:
	var sum: float = 0.0
	for id: String in slots:
		var buff: BuffDef = _defs[id]
		if buff.stat == stat:
			sum += buff.amount * stacks[id]
	return sum


## One "DMG +20%" line per slot, oldest first.
func labels() -> PackedStringArray:
	var out := PackedStringArray()
	for id: String in slots:
		out.append(_defs[id].label(stacks[id]))
	return out


func _drop(id: String) -> void:
	slots.erase(id)
	stacks.erase(id)
	var kept: Array[String] = []
	for gained: String in _gains:
		if gained != id:
			kept.append(gained)
	_gains = kept
