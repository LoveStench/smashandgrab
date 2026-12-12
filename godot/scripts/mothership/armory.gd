class_name Armory
extends RefCounted
## Choosing your two guns on the LOADOUT tab (Stage 5 step 5, Draft 32 D2;
## Draft 40: two slots): the guns in the stash, and the swaps that equip them.
## Each is one change to the profile: a gun from the stash leaves it and the
## gun it replaces takes the freed stash slot, so it always fits; a gun from
## the other slot changes places. The first slot is never left empty while the
## second holds a gun. The caller autosaves right after (S1).


## The stash's guns (items of kind "weapon"), in stash order.
static func guns_in(stash: Stash, catalog: ItemCatalog) -> Array[PodSlot]:
	var guns: Array[PodSlot] = []
	for slot: PodSlot in stash.slots:
		if is_gun(slot.item_id, catalog):
			guns.append(slot)
	return guns


static func is_gun(item_id: String, catalog: ItemCatalog) -> bool:
	var def: ItemDef = catalog.item(item_id)
	return def != null and def.kind == "weapon"


## Equips the gun with `uid` (in the stash or the other slot) in `slot`.
## False, and no change, if it is neither.
static func equip(profile: Profile, slot: int, uid: int, catalog: ItemCatalog) -> bool:
	var other: PodSlot = profile.guns[1 - slot]
	if other != null and other.uid == uid:
		profile.guns[1 - slot] = profile.guns[slot]
		profile.guns[slot] = other
		_close_gap(profile)
		return true
	var index: int = _index_of(profile.stash, uid)
	if index < 0 or not is_gun(profile.stash.slots[index].item_id, catalog):
		return false
	var chosen: PodSlot = profile.stash.slots[index]
	if profile.guns[slot] != null:
		profile.stash.slots[index] = profile.guns[slot]
	else:
		profile.stash.slots.remove_at(index)
	profile.guns[slot] = chosen
	_close_gap(profile)
	return true


## Puts the gun in `slot` back in the stash. False, and no change, if the slot
## is empty or the stash is full.
static func unequip(profile: Profile, slot: int) -> bool:
	if profile.guns[slot] == null or profile.stash.free_slots() <= 0:
		return false
	var back: Array[PodSlot] = [profile.guns[slot]]
	profile.stash.store(back)
	profile.guns[slot] = null
	_close_gap(profile)
	return true


static func _close_gap(profile: Profile) -> void:
	if profile.guns[0] == null:
		profile.guns[0] = profile.guns[1]
		profile.guns[1] = null


static func _index_of(stash: Stash, uid: int) -> int:
	for k: int in stash.slots.size():
		if stash.slots[k].uid == uid:
			return k
	return -1
