class_name Arrivals
extends RefCounted
## Who has come aboard (DESIGN §7, Drafts 93 and 94). Mother Umbra is not on the
## ship in a new game: the first monster part you bring home brings her, and with
## her come her seat in the mess hall, her bounties and the way to the altar. Pure.


## Lets her in if there is a part in the stash. True if she came just now.
static func settle(profile: Profile, catalog: ItemCatalog) -> bool:
	if profile.umbra_here:
		return false
	for slot: PodSlot in profile.stash.slots:
		var item: ItemDef = catalog.item(slot.item_id)
		if item != null and item.kind == "monster_part":
			profile.umbra_here = true
			return true
	return false
