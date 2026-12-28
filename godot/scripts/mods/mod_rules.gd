class_name ModRules
extends RefCounted
## Fitting mods and pairing guns on the LAUNCH BAY (Draft 58). A gun carries its own
## mods, and a pair is a gun with a second one in its off hand, so both go
## wherever the gun goes: out, home, or lost. Each change here is one change to
## the profile, like Armory's; the caller autosaves after.


## The loose mods in the stash that `gun` can take in `slot`, best first.
static func choices(
	profile: Profile,
	gun: PodSlot,
	slot: int,
	catalog: ItemCatalog,
) -> Array[PodSlot]:
	var found: Array[PodSlot] = []
	for held: PodSlot in profile.stash.slots:
		if fits(gun, slot, held.item_id, catalog):
			found.append(held)
	found.sort_custom(
		func(a: PodSlot, b: PodSlot) -> bool:
			var tier_a: int = catalog.item(a.item_id).tier
			var tier_b: int = catalog.item(b.item_id).tier
			return a.uid < b.uid if tier_a == tier_b else tier_a > tier_b,
	)
	return found


static func fits(gun: PodSlot, slot: int, mod_id: String, catalog: ItemCatalog) -> bool:
	var mod: ModDef = catalog.mod(mod_id)
	var item: ItemDef = catalog.item(gun.item_id) if gun != null else null
	if mod == null or item == null or mod.slot_index() != slot:
		return false
	return mod.fits_gun(catalog.gun(item.weapon))


## Puts the mod with `uid` from the stash on `gun`. The one it replaces takes
## its place there. False, and no change, if it is not there or does not fit.
static func fit(profile: Profile, gun: PodSlot, slot: int, uid: int, catalog: ItemCatalog) -> bool:
	for k: int in profile.stash.slots.size():
		var held: PodSlot = profile.stash.slots[k]
		if held.uid != uid:
			continue
		if not fits(gun, slot, held.item_id, catalog):
			return false
		var old: String = gun.mod_in(slot)
		if old.is_empty():
			profile.stash.slots.remove_at(k)
		else:
			profile.stash.slots[k] = PodSlot.make(profile.take_uid(), old, 1)
		gun.set_mod(slot, held.item_id)
		return true
	return false


## Takes the mod in `slot` off, into the stash. False, and no change, if there
## is none or the stash is full.
static func remove(profile: Profile, gun: PodSlot, slot: int) -> bool:
	if gun == null or gun.mod_in(slot).is_empty() or profile.stash.free_slots() <= 0:
		return false
	profile.stash.slots.append(PodSlot.make(profile.take_uid(), gun.mod_in(slot), 1))
	gun.set_mod(slot, "")
	return true


## Moves a mod from one gun to another, swapping with what is there. False, and
## no change, if either would not fit where it is going.
static func swap(from: PodSlot, to: PodSlot, slot: int, catalog: ItemCatalog) -> bool:
	if from == null or to == null or from == to or from.mod_in(slot).is_empty():
		return false
	var back: String = to.mod_in(slot)
	if not fits(to, slot, from.mod_in(slot), catalog):
		return false
	if not back.is_empty() and not fits(from, slot, back, catalog):
		return false
	to.set_mod(slot, from.mod_in(slot))
	from.set_mod(slot, back)
	return true


## The stash's guns that make a pair with `gun`: the same one-handed gun.
static func partners(profile: Profile, gun: PodSlot, catalog: ItemCatalog) -> Array[PodSlot]:
	var found: Array[PodSlot] = []
	if not can_pair(gun, catalog):
		return found
	for held: PodSlot in profile.stash.slots:
		if held.item_id == gun.item_id:
			found.append(held)
	return found


static func can_pair(gun: PodSlot, catalog: ItemCatalog) -> bool:
	var item: ItemDef = catalog.item(gun.item_id) if gun != null else null
	var def: WeaponDef = catalog.gun(item.weapon) if item != null else null
	return def != null and def.one_handed


## Puts the matching gun with `uid` in the off hand. One already there goes to
## the stash in its place.
static func pair(profile: Profile, gun: PodSlot, uid: int, catalog: ItemCatalog) -> bool:
	if not can_pair(gun, catalog):
		return false
	for k: int in profile.stash.slots.size():
		var held: PodSlot = profile.stash.slots[k]
		if held.uid != uid:
			continue
		if held.item_id != gun.item_id:
			return false
		if gun.off_hand != null:
			profile.stash.slots[k] = gun.off_hand
		else:
			profile.stash.slots.remove_at(k)
		gun.off_hand = held
		return true
	return false


## The off-hand gun back in the stash. False, and no change, if there is none
## or the stash is full.
static func unpair(profile: Profile, gun: PodSlot) -> bool:
	if gun == null or gun.off_hand == null or profile.stash.free_slots() <= 0:
		return false
	profile.stash.slots.append(gun.off_hand)
	gun.off_hand = null
	return true


## Takes every mod off the guns with these uids before they are recycled.
## False, and no change, if the stash would not have room for them once the
## guns (`leaving` slots) are gone.
static func strip(profile: Profile, uids: Array[int], leaving: int) -> bool:
	var loose := PackedStringArray()
	for held: PodSlot in profile.stash.slots:
		if uids.has(held.uid):
			loose.append_array(held.fitted())
	if loose.is_empty():
		return true
	if profile.stash.free_slots() + leaving < loose.size():
		return false
	for held: PodSlot in profile.stash.slots:
		if uids.has(held.uid):
			held.mods.clear()
	for id: String in loose:
		profile.stash.slots.append(PodSlot.make(profile.take_uid(), id, 1))
	return true


## The gun in `held` as it shoots: its file with its mods worked in.
static func built(held: PodSlot, catalog: ItemCatalog) -> WeaponDef:
	var item: ItemDef = catalog.item(held.item_id) if held != null else null
	if item == null:
		return null
	var mods: Array[ModDef] = []
	for id: String in held.fitted():
		mods.append(catalog.mod(id))
	return WeaponMods.apply(GameData.weapon(item.weapon), mods)
