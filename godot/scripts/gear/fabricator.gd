class_name Fabricator
extends RefCounted
## The fabricator (Draft 88): a rack with a bay for each worn place. The piece in
## a bay is safe and never used up, and the machine makes exact copies of it for
## its parts and some bits, no blueprint needed. Copies are marked (GearTune).
## Pure: each deed is one change to the profile and the caller autosaves.


static func is_open(profile: Profile, catalog: ItemCatalog) -> bool:
	return profile.ritual_level >= catalog.gear.fabricator_from_level


## The same piece: the same item with the same lines.
static func matches(a: PodSlot, b: PodSlot) -> bool:
	if a.item_id != b.item_id or a.buffs != b.buffs:
		return false
	for k: int in a.buffs.size():
		if a.grade_of(k) != b.grade_of(k):
			return false
	return true


## The bay has a piece and you have none like it.
static func is_lost(profile: Profile, bay: int) -> bool:
	var kept: PodSlot = profile.rack[bay]
	if kept == null:
		return false
	for slots: Array[PodSlot] in [profile.gear, profile.stash.slots, profile.claims]:
		for piece: PodSlot in slots:
			if piece != null and matches(kept, piece):
				return false
	return true


## Every bay whose piece is lost.
static func missing(profile: Profile) -> Array[int]:
	var bays: Array[int] = []
	for bay: int in profile.rack.size():
		if is_lost(profile, bay):
			bays.append(bay)
	return bays


## Bits for one copy from each of `bays`; a piece from a set costs more.
static func bits_for(profile: Profile, bays: Array[int], catalog: ItemCatalog) -> int:
	var sum: int = 0
	for bay: int in bays:
		var item: ItemDef = catalog.item(profile.rack[bay].item_id)
		var scale: float = 1.0 if item.gear_set.is_empty() else catalog.gear.set_copy_scale
		sum += roundi(float(catalog.gear.copy_bits[item.tier]) * scale)
	return sum


## Parts for one copy from each of `bays`, less what only the first takes: item id -> count.
static func parts_for(profile: Profile, bays: Array[int], catalog: ItemCatalog) -> Dictionary:
	var sum: Dictionary = { }
	for bay: int in bays:
		var recipe: Dictionary = catalog.item(profile.rack[bay].item_id).recipe
		for part: String in recipe:
			if catalog.item(part) != null and catalog.item(part).first_only:
				continue
			sum[part] = int(sum.get(part, 0)) + int(recipe[part])
	return sum


## Every one of `bays` has a piece and you can pay for all of the copies.
static func can_make(profile: Profile, bays: Array[int], catalog: ItemCatalog) -> bool:
	if bays.is_empty() or not is_open(profile, catalog):
		return false
	for bay: int in bays:
		if profile.rack[bay] == null:
			return false
	return (
		profile.bit_pool.bits >= bits_for(profile, bays, catalog)
		and profile.stash.has_all(parts_for(profile, bays, catalog))
	)


## Makes a copy from each of `bays`, all or none. Each goes straight on if its
## place is empty (the first `places` worn places are open), else to the stash,
## else to the claim queue. False, and no change, if it cannot.
static func make(profile: Profile, bays: Array[int], catalog: ItemCatalog, places: int) -> bool:
	if not can_make(profile, bays, catalog):
		return false
	profile.bit_pool.bits -= bits_for(profile, bays, catalog)
	profile.stash.take_all(parts_for(profile, bays, catalog))
	for bay: int in bays:
		var made: PodSlot = profile.rack[bay].copy()
		made.uid = profile.take_uid()
		made.is_copy = true
		_hand_over(profile, made, catalog, places)
	return true


static func _hand_over(profile: Profile, made: PodSlot, catalog: ItemCatalog, places: int) -> void:
	var item: ItemDef = catalog.item(made.item_id)
	for place: int in places:
		if profile.gear[place] == null and Wardrobe.fits(profile, place, item, catalog):
			profile.gear[place] = made
			return
	if profile.stash.free_slots() > 0:
		profile.stash.slots.append(made)
	else:
		profile.claims.append(made)


## What you own that could stand in `bay`: the right slot, and never two implants
## of one kind.
static func fitting(profile: Profile, bay: int, catalog: ItemCatalog) -> Array[PodSlot]:
	return GearTune.owned(profile, catalog).filter(
		func(piece: PodSlot) -> bool:
			return _fits(profile, bay, catalog.item(piece.item_id), catalog),
	)


static func _fits(profile: Profile, bay: int, item: ItemDef, catalog: ItemCatalog) -> bool:
	if item.gear_slot != GearRules.slot_of(bay):
		return false
	if item.gear_slot != GearRules.IMPLANT:
		return true
	for other: int in range(GearRules.PIECES.size(), profile.rack.size()):
		var kept: PodSlot = profile.rack[other]
		if other != bay and kept != null:
			if catalog.item(kept.item_id).gear_type == item.gear_type:
				return false
	return true


## Puts the piece with `uid`, worn or from the stash, in an empty bay.
static func slot_in(profile: Profile, bay: int, uid: int, catalog: ItemCatalog) -> bool:
	if not is_open(profile, catalog) or profile.rack[bay] != null:
		return false
	for piece: PodSlot in fitting(profile, bay, catalog):
		if piece.uid == uid:
			profile.stash.slots.erase(piece)
			var worn: int = profile.gear.find(piece)
			if worn >= 0:
				profile.gear[worn] = null
			profile.rack[bay] = piece
			return true
	return false


## Takes a piece out, into the stash. False, and no change, if there is none or
## no room.
static func take_out(profile: Profile, bay: int) -> bool:
	if profile.rack[bay] == null or profile.stash.free_slots() <= 0:
		return false
	profile.stash.slots.append(profile.rack[bay])
	profile.rack[bay] = null
	return true
