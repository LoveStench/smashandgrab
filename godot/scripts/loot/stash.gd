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
		slots.append(PodSlot.make(slot.uid, slot.item_id, slot.count))


func count_of(item_id: String) -> int:
	var total: int = 0
	for slot: PodSlot in slots:
		if slot.item_id == item_id:
			total += slot.count
	return total


func clear() -> void:
	slots.clear()
