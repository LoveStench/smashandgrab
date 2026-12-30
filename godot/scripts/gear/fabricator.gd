class_name Fabricator
extends RefCounted
## The fabricator (Draft 88): a rack of eight bays, one for each place gear is
## worn. A piece locked in a bay is what the machine copies: it is never worn or
## used up there, and a copy never changes with it. A copy costs the piece's full
## recipe and some bits, and needs no blueprint. It is marked, and cannot be used
## up to inherit (GearTuning). Each deed is one change; the caller autosaves.


class Cost:
	extends RefCounted
	var bits: int = 0
	var parts: Dictionary = { }


static func is_open(profile: Profile, def: BenchDef) -> bool:
	return profile.ritual_level >= def.fabricator_from_level


## True if the two are the same thing: item, lines and grades. (Not called
## is_same: that is a global function of the engine's, which would win.)
static func is_alike(a: PodSlot, b: PodSlot) -> bool:
	if a.item_id != b.item_id or a.buffs != b.buffs:
		return false
	for k: int in a.buffs.size():
		if a.grade_of(k) != b.grade_of(k):
			return false
	return true


## True if you own a piece just like the one in `bay`, worn or put away.
static func has_copy(profile: Profile, bay: int) -> bool:
	for held: Array[PodSlot] in [profile.gear, profile.stash.slots, profile.claims]:
		for piece: PodSlot in held:
			if piece != null and is_alike(piece, profile.rack[bay]):
				return true
	return false


## The bays whose piece you have no copy of.
static func missing(profile: Profile) -> Array[int]:
	var bays: Array[int] = []
	for bay: int in profile.rack.size():
		if profile.rack[bay] != null and not has_copy(profile, bay):
			bays.append(bay)
	return bays


## Two implants of one kind are never worn together, so never racked together.
static func fits(profile: Profile, bay: int, item: ItemDef, catalog: ItemCatalog) -> bool:
	return Wardrobe.fits_among(profile.rack, bay, item, catalog)


## The pieces you own that can go in `bay`, best rarity first.
static func choices(profile: Profile, bay: int, catalog: ItemCatalog) -> Array[PodSlot]:
	var found: Array[PodSlot] = []
	for piece: PodSlot in GearTuning.pieces(profile, catalog):
		if fits(profile, bay, catalog.item(piece.item_id), catalog):
			found.append(piece)
	found.sort_custom(
		func(a: PodSlot, b: PodSlot) -> bool:
			var tier_a: int = catalog.item(a.item_id).tier
			var tier_b: int = catalog.item(b.item_id).tier
			return a.uid < b.uid if tier_a == tier_b else tier_a > tier_b,
	)
	return found


## Locks the piece with `uid` in the empty `bay`. False, and no change, if the bay
## is taken or the piece is not yours or does not fit.
static func lock_in(profile: Profile, bay: int, uid: int, catalog: ItemCatalog) -> bool:
	var piece: PodSlot = GearTuning.find(profile, uid, catalog)
	if profile.rack[bay] != null or piece == null:
		return false
	if not fits(profile, bay, catalog.item(piece.item_id), catalog):
		return false
	profile.rack[bay] = GearTuning.pull(profile, uid, catalog)
	return true


## Puts the piece in `bay` back in the stash. False, and no change, if there is
## none or the stash is full.
static func take_out(profile: Profile, bay: int) -> bool:
	if profile.rack[bay] == null or profile.stash.free_slots() <= 0:
		return false
	profile.stash.slots.append(profile.rack[bay])
	profile.rack[bay] = null
	return true


## What one copy of each piece in `bays` costs together.
static func cost(profile: Profile, bays: Array[int], catalog: ItemCatalog, def: BenchDef) -> Cost:
	var total := Cost.new()
	for bay: int in bays:
		if profile.rack[bay] == null:
			continue
		var item: ItemDef = catalog.item(profile.rack[bay].item_id)
		total.bits += def.copy_price(item.tier)
		for part: String in item.recipe:
			total.parts[part] = int(total.parts.get(part, 0)) + int(item.recipe[part])
	return total


static func can_make(
	profile: Profile,
	bays: Array[int],
	catalog: ItemCatalog,
	def: BenchDef,
) -> bool:
	var racked: Callable = func(bay: int) -> bool:
		return profile.rack[bay] != null
	if bays.is_empty() or not bays.all(racked) or not is_open(profile, def):
		return false
	var price: Cost = cost(profile, bays, catalog, def)
	return profile.bit_pool.bits >= price.bits and profile.stash.has_all(price.parts)


## Copies the piece in each of `bays`, all or none. A copy goes on you if its place
## is bare and among the first `open_places`, else in the stash, else it waits with
## the claims. False, and no change, unless can_make.
static func make(
	profile: Profile,
	bays: Array[int],
	catalog: ItemCatalog,
	def: BenchDef,
	open_places: int = GearRules.WORN_SLOTS,
) -> bool:
	if not can_make(profile, bays, catalog, def):
		return false
	var price: Cost = cost(profile, bays, catalog, def)
	profile.bit_pool.bits -= price.bits
	profile.stash.take_all(price.parts)
	for bay: int in bays:
		var made: PodSlot = profile.rack[bay].copy()
		made.uid = profile.take_uid()
		made.is_copy = true
		_hand_over(profile, made, bay, catalog, open_places)
	return true


static func _hand_over(
	profile: Profile,
	made: PodSlot,
	bay: int,
	catalog: ItemCatalog,
	open_places: int,
) -> void:
	var item: ItemDef = catalog.item(made.item_id)
	for place: int in [bay] + range(open_places):
		if place >= open_places or profile.gear[place] != null:
			continue
		if Wardrobe.fits(profile, place, item, catalog):
			profile.gear[place] = made
			return
	if profile.stash.free_slots() > 0:
		profile.stash.slots.append(made)
	else:
		profile.claims.append(made)
