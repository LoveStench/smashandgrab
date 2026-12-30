class_name Wardrobe
extends RefCounted
## Wearing gear on the LAUNCH BAY (Draft 53). Places are GearRules' worn
## slots: helmet, armour, gauntlets, boots, then implants. Like Armory, each
## change is one change to the profile and the caller autosaves: a piece from
## the stash leaves it, and the one it replaces takes the freed stash slot.
## Two implants of one kind are never worn together.


## The stash's pieces that fit `place` now, best rarity first.
static func choices(profile: Profile, place: int, catalog: ItemCatalog) -> Array[PodSlot]:
	var found: Array[PodSlot] = []
	for slot: PodSlot in profile.stash.slots:
		if fits(profile, place, catalog.item(slot.item_id), catalog):
			found.append(slot)
	found.sort_custom(
		func(a: PodSlot, b: PodSlot) -> bool:
			var tier_a: int = catalog.item(a.item_id).tier
			var tier_b: int = catalog.item(b.item_id).tier
			return a.uid < b.uid if tier_a == tier_b else tier_a > tier_b,
	)
	return found


static func fits(profile: Profile, place: int, item: ItemDef, catalog: ItemCatalog) -> bool:
	return fits_among(profile.gear, place, item, catalog)


## The same for any set of worn places, such as the fabricator's bays.
static func fits_among(
	places: Array[PodSlot],
	place: int,
	item: ItemDef,
	catalog: ItemCatalog,
) -> bool:
	if item == null or item.kind != "gear" or item.gear_slot != GearRules.slot_of(place):
		return false
	if item.gear_slot != GearRules.IMPLANT:
		return true
	for other: int in range(GearRules.PIECES.size(), GearRules.WORN_SLOTS):
		var worn: PodSlot = places[other]
		if other == place or worn == null:
			continue
		if catalog.item(worn.item_id).gear_type == item.gear_type:
			return false
	return true


## Puts on the piece with `uid` from the stash. False, and no change, if it is
## not there or does not fit.
static func wear(profile: Profile, place: int, uid: int, catalog: ItemCatalog) -> bool:
	for k: int in profile.stash.slots.size():
		var piece: PodSlot = profile.stash.slots[k]
		if piece.uid != uid:
			continue
		if not fits(profile, place, catalog.item(piece.item_id), catalog):
			return false
		if profile.gear[place] != null:
			profile.stash.slots[k] = profile.gear[place]
		else:
			profile.stash.slots.remove_at(k)
		profile.gear[place] = piece
		return true
	return false


## Takes the piece at `place` off, into the stash. False, and no change, if
## there is none or the stash is full.
static func take_off(profile: Profile, place: int) -> bool:
	if profile.gear[place] == null or profile.stash.free_slots() <= 0:
		return false
	var back: Array[PodSlot] = [profile.gear[place]]
	profile.stash.store(back)
	profile.gear[place] = null
	return true


static func worn_count(gear: Array[PodSlot]) -> int:
	return gear.size() - gear.count(null)
