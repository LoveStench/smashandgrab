class_name Stash
extends RefCounted
## The stash at home: carried items only, counted in slots (never bits or
## unlocks). For Stage 3b it lives for the session and is not saved (plan D1);
## saves arrive with the mothership. Quest items always go home, so the stash
## can sit over its capacity until they are handed in (plan D6).

var capacity: int = 60
var slots: Array[PodSlot] = []


func used() -> int:
	return slots.size()


## Free slots (0 when full or over capacity).
func free_slots() -> int:
	return maxi(capacity - used(), 0)


func is_over_capacity() -> bool:
	return used() > capacity


## Stores the given slots as they are (no merging into existing stacks).
func store(kept: Array[PodSlot]) -> void:
	for slot: PodSlot in kept:
		slots.append(slot.copy())


func count_of(item_id: String) -> int:
	var total: int = 0
	for slot: PodSlot in slots:
		if slot.item_id == item_id:
			total += slot.count
	return total


## True if the stash holds every item of `wanted` (item id -> count).
func has_all(wanted: Dictionary) -> bool:
	for item_id: String in wanted:
		if count_of(item_id) < int(wanted[item_id]):
			return false
	return true


## Puts one more on a stack that has room (`stack` is the most it holds), so it
## takes no new slot. False, and no change, if there is none.
func top_up(item_id: String, stack: int) -> bool:
	for slot: PodSlot in slots:
		if slot.item_id == item_id and slot.count < stack:
			slot.count += 1
			return true
	return false


## Takes `amount` of an item out, smallest stacks first (so slots free up), and
## guns with no mods on them before ones with.
## False, and no change, if there is not enough.
func take(item_id: String, amount: int) -> bool:
	if amount <= 0 or count_of(item_id) < amount:
		return false
	var held: Array[PodSlot] = slots.filter(
		func(slot: PodSlot) -> bool:
			return slot.item_id == item_id,
	)
	held.sort_custom(
		func(a: PodSlot, b: PodSlot) -> bool:
			if a.count == b.count:
				return a.fitted().size() < b.fitted().size()
			return a.count < b.count,
	)
	var left: int = amount
	for slot: PodSlot in held:
		if left <= 0:
			break
		var gone: int = mini(slot.count, left)
		left -= gone
		if gone == slot.count:
			slots.erase(slot)
		else:
			slots[slots.find(slot)] = PodSlot.make(slot.uid, item_id, slot.count - gone)
	return true


## Takes every item of `wanted`, or nothing (false) if any is short.
func take_all(wanted: Dictionary) -> bool:
	if not has_all(wanted):
		return false
	for item_id: String in wanted:
		take(item_id, int(wanted[item_id]))
	return true


func clear() -> void:
	slots.clear()
