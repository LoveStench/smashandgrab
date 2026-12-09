class_name SwarmMembers
extends RefCounted
## Swarm indices grouped by creature behaviour, so a behaviour script loops
## its own few members instead of the whole swarm. Plain chasers are not
## grouped (they are most of the swarm and nothing loops them by behaviour).
## Rebuilt in two passes over the swarm (count, then fill one flat array) only
## when it is stale: SwarmSim marks it stale on every spawn and removal, since
## swap-remove moves indices.

const UNTRACKED := 255

var stale: bool = true

## Behaviour name -> slot, and each type's slot (UNTRACKED for chasers).
var _slot_of: Dictionary[String, int] = { }
var _slot_of_type := PackedByteArray()
## Members of slot s are _flat[_start[s] .. _start[s + 1]).
var _flat := PackedInt32Array()
var _start := PackedInt32Array()


## Registers a creature type (call in type order, from SwarmSim.add_type).
func add_type(def: EnemyDef) -> void:
	var slot: int = UNTRACKED
	if def.behaviour != "chase":
		if not _slot_of.has(def.behaviour):
			_slot_of[def.behaviour] = _slot_of.size()
		slot = _slot_of[def.behaviour]
	_slot_of_type.append(slot)
	stale = true


## Indices of the members with `behaviour`, in index order. A copy: it stays
## valid (as a list of what existed) if the swarm spawns while you loop it.
func of(behaviour: String, types: PackedByteArray, count: int) -> PackedInt32Array:
	if not _slot_of.has(behaviour):
		return PackedInt32Array()
	if stale:
		_rebuild(types, count)
	var slot: int = _slot_of[behaviour]
	return _flat.slice(_start[slot], _start[slot + 1])


func _rebuild(types: PackedByteArray, count: int) -> void:
	var slots: int = _slot_of.size()
	_start.resize(slots + 1)
	_start.fill(0)
	for i: int in count:
		var slot: int = _slot_of_type[types[i]]
		if slot != UNTRACKED:
			_start[slot + 1] += 1
	for s: int in slots:
		_start[s + 1] += _start[s]
	_flat.resize(_start[slots])
	var cursor: PackedInt32Array = _start.slice(0, slots)
	for i: int in count:
		var slot: int = _slot_of_type[types[i]]
		if slot != UNTRACKED:
			_flat[cursor[slot]] = i
			cursor[slot] += 1
	stale = false
