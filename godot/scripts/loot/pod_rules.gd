class_name PodRules
extends RefCounted
## The pod screen's limit rule (DESIGN §9; Stage 3b plan D2, D4, D6): a stack
## fills one slot up to its stack size; you keep at most the smaller of the
## pod's capacity and the stash's free space, but never fewer than the quest
## items you carry (they always go home). Slots past the limit show "Stash
## full" while inside the pod's capacity and "Pod full" past it.

enum SlotState {
	OK,
	STASH_FULL,
	POD_FULL,
}


## The take-home items of a haul as slots (run power and unknown ids skipped),
## numbered from `first_uid`.
static func slots_for(
	items: Dictionary,
	catalog: ItemCatalog,
	first_uid: int = 0,
) -> Array[PodSlot]:
	var slots: Array[PodSlot] = []
	var uid: int = first_uid
	for item_id: String in items:
		var def: ItemDef = catalog.item(item_id)
		if def == null or def.is_run_power():
			continue
		var left: int = int(items[item_id])
		while left > 0:
			var amount: int = mini(def.stack, left)
			slots.append(PodSlot.make(uid, item_id, amount))
			uid += 1
			left -= amount
	return slots


## Slots that can go home.
static func limit(pod_capacity: int, stash_free: int, quest_slots: int) -> int:
	return maxi(mini(pod_capacity, maxi(stash_free, 0)), quest_slots)


## What a player should know about their stash before a launch, or "" while a
## full pod would fit in it (Draft 69).
static func room_warning(used: int, capacity: int, pod_capacity: int) -> String:
	var free: int = capacity - used
	if free <= 0:
		return "Stash full, %d/%d: nothing new fits" % [used, capacity]
	if free < pod_capacity:
		return "Stash nearly full: room for %d" % free
	return ""


## What the slot at `index` of the take-home grid shows.
static func state_at(index: int, pod_capacity: int, slot_limit: int) -> SlotState:
	if index < slot_limit:
		return SlotState.OK
	if index >= pod_capacity:
		return SlotState.POD_FULL
	return SlotState.STASH_FULL
