class_name LoadoutEdit
extends RefCounted
## What can go where on the LAUNCH BAY, and putting it there (Draft 58),
## scene-free: one way in for gear (Wardrobe), guns (Armory), pairs and mods
## (ModRules). The caller autosaves after each change.

const Kind := LoadoutPlace.Kind


## Implant sockets open: the rules' plus the Doctor's.
static func gear_places(catalog: ItemCatalog, upgrades: Upgrades) -> int:
	var sockets: int = catalog.gear.implant_slots + upgrades.count("implant_slots")
	return GearRules.PIECES.size() + mini(sockets, GearRules.MAX_IMPLANTS)


## Mod slot `slot` is open on every gun: the first always, the others once their
## own upgrade is bought.
static func mod_open(upgrades: Upgrades, slot: int) -> bool:
	return slot == 0 or upgrades.has("mod_" + ModDef.SLOTS[slot])


## The gun a mod or off-hand place belongs to, or null.
static func gun_of(profile: Profile, place: LoadoutPlace) -> PodSlot:
	if place.kind == Kind.GEAR:
		return null
	var gun: PodSlot = profile.guns[place.index]
	return gun.off_hand if gun != null and place.hand == 1 else gun


## What is there now, or null.
static func held(profile: Profile, place: LoadoutPlace) -> PodSlot:
	if place.kind == Kind.GEAR:
		return profile.gear[place.index]
	var gun: PodSlot = gun_of(profile, place)
	if place.kind == Kind.GUN or gun == null:
		return gun
	if place.kind == Kind.OFF_HAND:
		return gun.off_hand
	var mod_id: String = gun.mod_in(place.slot)
	return PodSlot.make(0, mod_id, 1) if not mod_id.is_empty() else null


## Why nothing can go there, or "" if something can.
static func why_shut(
	profile: Profile,
	place: LoadoutPlace,
	catalog: ItemCatalog,
	upgrades: Upgrades,
) -> String:
	match place.kind:
		Kind.GEAR:
			if place.index >= gear_places(catalog, upgrades):
				return "An upgrade opens this socket"
		Kind.OFF_HAND:
			var gun: PodSlot = profile.guns[place.index]
			if gun == null:
				return "Choose a gun first"
			if not ModRules.can_pair(gun, catalog):
				return "That gun takes both hands"
			if not upgrades.has("dual_wield"):
				return "An upgrade lets you dual wield"
		Kind.MOD:
			if gun_of(profile, place) == null:
				return "Choose a gun first"
			if not mod_open(upgrades, place.slot):
				return "An upgrade opens this slot"
	return ""


## Where a double-click puts `item_id`: the first empty place it fits, else the
## first place it fits, else null.
static func place_for(
	profile: Profile,
	item_id: String,
	catalog: ItemCatalog,
	upgrades: Upgrades,
) -> LoadoutPlace:
	var thing: PodSlot = PodSlot.make(0, item_id, 1)
	var first: LoadoutPlace = null
	for place: LoadoutPlace in _open_places(profile, catalog, upgrades):
		if not accepts(profile, place, thing, catalog):
			continue
		if held(profile, place) == null:
			return place
		if first == null:
			first = place
	return first


## Every place that is not shut, bar the second gun of a pair.
static func _open_places(
	profile: Profile,
	catalog: ItemCatalog,
	upgrades: Upgrades,
) -> Array[LoadoutPlace]:
	var places: Array[LoadoutPlace] = []
	for gun: int in profile.guns.size():
		places.append(LoadoutPlace.gun(gun))
	for index: int in gear_places(catalog, upgrades):
		places.append(LoadoutPlace.gear(index))
	for gun: int in profile.guns.size():
		for hand: int in 2:
			for slot: int in ModDef.SLOTS.size():
				places.append(LoadoutPlace.mod(gun, slot, hand))
	return places.filter(
		func(place: LoadoutPlace) -> bool:
			return why_shut(profile, place, catalog, upgrades).is_empty(),
	)


## What could go there: loose things from the stash (and, for a gun, the other
## slot's).
static func choices(profile: Profile, place: LoadoutPlace, catalog: ItemCatalog) -> Array[PodSlot]:
	match place.kind:
		Kind.GEAR:
			return Wardrobe.choices(profile, place.index, catalog)
		Kind.OFF_HAND:
			return ModRules.partners(profile, profile.guns[place.index], catalog)
		Kind.MOD:
			return ModRules.choices(profile, gun_of(profile, place), place.slot, catalog)
	var found: Array[PodSlot] = []
	if profile.guns[place.index] != null and profile.guns[1 - place.index] != null:
		found.append(profile.guns[1 - place.index])
	found.append_array(Armory.guns_in(profile.stash, catalog))
	return found


## True if `thing` could go there.
static func accepts(
	profile: Profile,
	place: LoadoutPlace,
	thing: PodSlot,
	catalog: ItemCatalog,
) -> bool:
	match place.kind:
		Kind.GEAR:
			return Wardrobe.fits(profile, place.index, catalog.item(thing.item_id), catalog)
		Kind.GUN:
			return Armory.is_gun(thing.item_id, catalog)
		Kind.OFF_HAND:
			var gun: PodSlot = profile.guns[place.index]
			return ModRules.can_pair(gun, catalog) and thing.item_id == gun.item_id
	return ModRules.fits(gun_of(profile, place), place.slot, thing.item_id, catalog)


## Puts the thing with `uid` there; what it replaces goes to the stash. False,
## and no change, if it does not fit or there is no room.
static func put(profile: Profile, place: LoadoutPlace, uid: int, catalog: ItemCatalog) -> bool:
	match place.kind:
		Kind.GEAR:
			return Wardrobe.wear(profile, place.index, uid, catalog)
		Kind.GUN:
			return Armory.equip(profile, place.index, uid, catalog)
		Kind.OFF_HAND:
			return ModRules.pair(profile, profile.guns[place.index], uid, catalog)
	return ModRules.fit(profile, gun_of(profile, place), place.slot, uid, catalog)


## Puts what is there back in the stash. False if it is empty or there is no
## room.
static func take_off(profile: Profile, place: LoadoutPlace) -> bool:
	match place.kind:
		Kind.GEAR:
			return Wardrobe.take_off(profile, place.index)
		Kind.GUN:
			return Armory.unequip(profile, place.index)
		Kind.OFF_HAND:
			return ModRules.unpair(profile, profile.guns[place.index])
	return ModRules.remove(profile, gun_of(profile, place), place.slot)


## True if what is at `from` can be dragged to `to`.
static func can_move(
	profile: Profile,
	from: LoadoutPlace,
	to: LoadoutPlace,
	catalog: ItemCatalog,
) -> bool:
	if from.kind != to.kind or from.same_as(to) or held(profile, from) == null:
		return false
	match from.kind:
		Kind.GEAR:
			return GearRules.slot_of(from.index) == GearRules.slot_of(to.index)
		Kind.GUN:
			return true
		Kind.OFF_HAND:
			return false
	return (
		from.slot == to.slot
		and ModRules.fits(gun_of(profile, to), to.slot, held(profile, from).item_id, catalog)
	)


## Moves what is at `from` to `to`, swapping them over.
static func move(
	profile: Profile,
	from: LoadoutPlace,
	to: LoadoutPlace,
	catalog: ItemCatalog,
) -> bool:
	if not can_move(profile, from, to, catalog):
		return false
	match from.kind:
		Kind.GEAR:
			var piece: PodSlot = profile.gear[from.index]
			profile.gear[from.index] = profile.gear[to.index]
			profile.gear[to.index] = piece
			return true
		Kind.GUN:
			return Armory.equip(profile, to.index, profile.guns[from.index].uid, catalog)
	return ModRules.swap(gun_of(profile, from), gun_of(profile, to), from.slot, catalog)
