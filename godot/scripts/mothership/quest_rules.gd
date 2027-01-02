class_name QuestRules
extends RefCounted
## Quests at the mothership (Stage 5 step 6, Draft 32): a quest's state in a
## save, the hand-in, and which story items are free of their quest. The
## hand-in is one change to the profile: one story item leaves the stash, the
## reward bits go to the pool, the reward items to the stash (or the claim
## queue when it is full) and the quest is done. The caller autosaves after.

## Offered by its giver, not yet accepted (owner feedback 2026-12-11): its room
## is not placed and it cannot be handed in until ACCEPT on CREW.
const AVAILABLE := "available"
## Accepted: its room is placed in hulk offers and it can be handed in.
const ACTIVE := "active"
const DONE := "done"


## The quest's state in this save: "available", "active", "done" or "inactive".
## A quest the save has no entry for takes its data status (dev sessions and
## saves from before offers treat a data-active quest as accepted); a new game
## stores every data-active quest as available. One that waits for another is
## never accepted for you.
static func state_of(profile: Profile, quest: QuestDef) -> String:
	var unheard_of: String = quest.status if quest.after.is_empty() else AVAILABLE
	return profile.quests.get(quest.id, unheard_of)


static func is_open(profile: Profile, quest: QuestDef) -> bool:
	return state_of(profile, quest) == ACTIVE


static func is_available(profile: Profile, quest: QuestDef) -> bool:
	return state_of(profile, quest) == AVAILABLE


## Accepts an available quest. False, and no change, unless it is available.
static func accept(profile: Profile, quest: QuestDef) -> bool:
	if not is_available(profile, quest):
		return false
	profile.quests[quest.id] = ACTIVE
	return true


## Open, and its story item is in the stash.
static func can_hand_in(profile: Profile, quest: QuestDef) -> bool:
	return is_open(profile, quest) and profile.stash.count_of(quest.item) > 0


## Hands the quest in. False, and no change, unless can_hand_in.
static func hand_in(profile: Profile, quest: QuestDef, catalog: ItemCatalog) -> bool:
	if not can_hand_in(profile, quest):
		return false
	profile.stash.take(quest.item, 1)
	profile.bit_pool.add(quest.reward_bits)
	give_items(profile, quest.reward_items, catalog)
	profile.quests[quest.id] = DONE
	return true


## Puts items (item id -> count) in the stash, onto stacks there first, or in the claim queue when it
## is full.
static func give_items(profile: Profile, items: Dictionary, catalog: ItemCatalog) -> void:
	for slot: PodSlot in slots_of(profile, items, catalog):
		if profile.stash.has_room_for(slot, catalog):
			var kept: Array[PodSlot] = [slot]
			profile.stash.store_joined(kept, catalog)
		else:
			profile.claims.append(slot)


## The reward items as stacks (each no larger than its stack size), with
## fresh uids from the profile.
static func reward_slots(profile: Profile, quest: QuestDef, catalog: ItemCatalog) -> Array[PodSlot]:
	return slots_of(profile, quest.reward_items, catalog)


static func slots_of(profile: Profile, items: Dictionary, catalog: ItemCatalog) -> Array[PodSlot]:
	var slots: Array[PodSlot] = []
	for item_id: String in items:
		var def: ItemDef = catalog.item(item_id)
		var stack: int = def.stack if def != null else 1
		var left: int = int(items[item_id])
		while left > 0:
			var amount: int = mini(stack, left)
			slots.append(PodSlot.make(profile.take_uid(), item_id, amount))
			left -= amount
	GearRolls.fill(slots, catalog, profile.offer_seed)
	return slots


## Ids of quests available but not accepted in this save, sorted.
static func available_ids(profile: Profile) -> PackedStringArray:
	return _ids_in(profile, AVAILABLE)


## Ids of quests done in this save, sorted.
static func done_ids(profile: Profile) -> PackedStringArray:
	return _ids_in(profile, DONE)


static func _ids_in(profile: Profile, state: String) -> PackedStringArray:
	var ids := PackedStringArray()
	for id: String in profile.quests:
		if profile.quests[id] == state:
			ids.append(id)
	ids.sort()
	return ids


## Story items whose every quest is done (Draft 32, D5): a spare copy is an
## ordinary item, recyclable for 0 bits. A story item with no quest at all
## stays locked.
static func freed_items(
	profile: Profile,
	quests: Dictionary[String, QuestDef],
) -> Dictionary[String, bool]:
	var freed: Dictionary[String, bool] = { }
	var locked: Dictionary[String, bool] = { }
	for quest: QuestDef in quests.values():
		if state_of(profile, quest) == DONE:
			freed[quest.item] = true
		else:
			locked[quest.item] = true
	for item_id: String in locked:
		freed.erase(item_id)
	return freed


## "250 bits + Rifle": what handing it in pays.
static func reward_words(quest: QuestDef, catalog: ItemCatalog) -> String:
	return pay_words(quest.reward_bits, quest.reward_items, catalog)


static func pay_words(bits: int, items: Dictionary, catalog: ItemCatalog) -> String:
	var parts := PackedStringArray()
	if bits > 0:
		parts.append("%d bits" % bits)
	for item_id: String in items:
		var count: int = int(items[item_id])
		var name: String = catalog.item(item_id).name
		parts.append(name if count == 1 else "%d %s" % [count, name])
	return " + ".join(parts) if not parts.is_empty() else "nothing"
