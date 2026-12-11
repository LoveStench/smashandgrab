class_name Armory
extends RefCounted
## Choosing your gun on the LOADOUT tab (Stage 5 step 5, Draft 32 D2): the
## guns in the stash, and the swap that equips one. The swap is one change to
## the profile: the chosen gun leaves the stash for the loadout slot and the
## gun it replaces takes the freed stash slot, so it always fits. The caller
## autosaves right after (S1).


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


## Equips the stash gun with `uid`, swapping out the loadout gun (if any) into
## its stash slot. False, and no change, if `uid` is not a gun in the stash.
static func equip(profile: Profile, uid: int, catalog: ItemCatalog) -> bool:
	var index: int = _index_of(profile.stash, uid)
	if index < 0 or not is_gun(profile.stash.slots[index].item_id, catalog):
		return false
	var chosen: PodSlot = profile.stash.slots[index]
	if profile.loadout_primary != null:
		profile.stash.slots[index] = profile.loadout_primary
	else:
		profile.stash.slots.remove_at(index)
	profile.loadout_primary = chosen
	return true


static func _index_of(stash: Stash, uid: int) -> int:
	for k: int in stash.slots.size():
		if stash.slots[k].uid == uid:
			return k
	return -1
