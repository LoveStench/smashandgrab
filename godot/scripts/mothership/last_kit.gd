class_name LastKit
extends RefCounted
## What you last launched with, by item id: the guns with their mods and pairs,
## the gear, and the supplies bought. Remembered at the launch, so the LAUNCH BAY can
## put the same things back on after a death and fill the cart as it was. It
## holds no items: rebuilding only uses what is in the stash. Pure.


class Gun:
	extends RefCounted
	var id: String = ""
	var mods := PackedStringArray()
	var pair: bool = false
	var pair_mods := PackedStringArray()


const MAX_GUNS := 2

var guns: Array[Gun] = []
## Item ids by GearRules place, "" where bare.
var gear := PackedStringArray()
var stims: int = 0
var grenades: int = 0


## The kit `profile` is about to launch with.
static func of(profile: Profile, cart: Quartermaster) -> LastKit:
	var kit := LastKit.new()
	for held: PodSlot in profile.guns:
		if held == null:
			continue
		var gun := Gun.new()
		gun.id = held.item_id
		gun.mods = held.mods.duplicate()
		gun.pair = held.off_hand != null
		if gun.pair:
			gun.pair_mods = held.off_hand.mods.duplicate()
		kit.guns.append(gun)
	for piece: PodSlot in profile.gear:
		kit.gear.append(piece.item_id if piece != null else "")
	kit.stims = cart.stims
	kit.grenades = cart.grenades
	return kit


## Puts the kit back on from the stash; whatever it replaces goes there. Returns
## the ids of what could not be found or fitted.
func rebuild(profile: Profile, catalog: ItemCatalog, upgrades: Upgrades) -> PackedStringArray:
	var missing := PackedStringArray()
	var at: int = 0
	for gun: Gun in guns:
		if not _take_up(profile, at, gun, catalog):
			missing.append(gun.id)
			continue
		_pair_up(profile, at, gun, catalog, upgrades, missing)
		at += 1
	for place: int in gear.size():
		if not _wear(profile, place, catalog, upgrades):
			missing.append(gear[place])
	return missing


## The ids `rebuild` would not find: more wanted than there are, on you and in
## the stash together. Nothing changes.
func missing(profile: Profile) -> PackedStringArray:
	var have: Dictionary[String, int] = { }
	for thing: PodSlot in profile.stash.slots + profile.guns + profile.gear:
		_count(thing, have)
	var short := PackedStringArray()
	for id: String in _wanted():
		have[id] = have.get(id, 0) - 1
		if have[id] < 0:
			short.append(id)
	return short


## A thing, what is fitted to it and its pair.
static func _count(thing: PodSlot, have: Dictionary[String, int]) -> void:
	if thing == null:
		return
	have[thing.item_id] = have.get(thing.item_id, 0) + maxi(thing.count, 1)
	for mod: String in thing.fitted():
		have[mod] = have.get(mod, 0) + 1
	_count(thing.off_hand, have)


## Every id in the kit, guns first.
func _wanted() -> PackedStringArray:
	var ids := PackedStringArray()
	for gun: Gun in guns:
		ids.append(gun.id)
		if gun.pair:
			ids.append(gun.id)
		ids.append_array(gun.mods)
		ids.append_array(gun.pair_mods)
	ids.append_array(gear)
	return PackedStringArray(
		Array(ids).filter(
			func(id: String) -> bool:
				return not id.is_empty(),
		)
	)


## True if one of its guns is in the stash or on you.
func has_gun(profile: Profile) -> bool:
	var short: Array = Array(missing(profile))
	return guns.any(
		func(gun: Gun) -> bool:
			return short.count(gun.id) < (2 if gun.pair else 1),
	)


## True if there is anything `rebuild` would still change or miss.
func differs(profile: Profile) -> bool:
	for k: int in guns.size():
		if not _same_gun(profile.guns[k], guns[k]):
			return true
	for place: int in gear.size():
		if not gear[place].is_empty() and not _is_worn(profile, gear[place]):
			return true
	return false


func _same_gun(held: PodSlot, gun: Gun) -> bool:
	if held == null or held.item_id != gun.id or (gun.pair and held.off_hand == null):
		return false
	return _has_mods(held, gun.mods) and (not gun.pair or _has_mods(held.off_hand, gun.pair_mods))


static func _has_mods(held: PodSlot, mods: PackedStringArray) -> bool:
	for slot: int in mods.size():
		if not mods[slot].is_empty() and held.mod_in(slot) != mods[slot]:
			return false
	return true


func _take_up(profile: Profile, at: int, gun: Gun, catalog: ItemCatalog) -> bool:
	if profile.guns[at] != null and profile.guns[at].item_id == gun.id:
		return true
	if at == 0 and profile.guns[1] != null and profile.guns[1].item_id == gun.id:
		return Armory.equip(profile, 0, profile.guns[1].uid, catalog)
	var best: PodSlot = null
	for held: PodSlot in profile.stash.slots:
		if held.item_id != gun.id:
			continue
		if best == null or held.fitted().size() > best.fitted().size():
			best = held
	return best != null and Armory.equip(profile, at, best.uid, catalog)


## The off-hand gun and the mods of both.
func _pair_up(
	profile: Profile,
	at: int,
	gun: Gun,
	catalog: ItemCatalog,
	upgrades: Upgrades,
	missing: PackedStringArray,
) -> void:
	var held: PodSlot = profile.guns[at]
	if gun.pair and held.off_hand == null:
		var partners: Array[PodSlot] = ModRules.partners(profile, held, catalog)
		var open: bool = upgrades.has("dual_wield") and not partners.is_empty()
		if not open or not ModRules.pair(profile, held, partners[0].uid, catalog):
			missing.append(gun.id)
	_fit_mods(profile, held, gun.mods, catalog, upgrades, missing)
	if gun.pair and held.off_hand != null:
		_fit_mods(profile, held.off_hand, gun.pair_mods, catalog, upgrades, missing)


func _fit_mods(
	profile: Profile,
	held: PodSlot,
	mods: PackedStringArray,
	catalog: ItemCatalog,
	upgrades: Upgrades,
	missing: PackedStringArray,
) -> void:
	for slot: int in mods.size():
		if mods[slot].is_empty() or held.mod_in(slot) == mods[slot]:
			continue
		if not LoadoutEdit.mod_open(upgrades, slot):
			continue
		var uid: int = _in_stash(profile, mods[slot])
		if uid < 0 or not ModRules.fit(profile, held, slot, uid, catalog):
			missing.append(mods[slot])


func _wear(profile: Profile, place: int, catalog: ItemCatalog, upgrades: Upgrades) -> bool:
	if gear[place].is_empty() or _is_worn(profile, gear[place]):
		return true
	if place >= LoadoutEdit.gear_places(catalog, upgrades):
		return false
	var uid: int = _in_stash(profile, gear[place])
	return uid >= 0 and Wardrobe.wear(profile, place, uid, catalog)


## In any place: two implants can be the other way round.
static func _is_worn(profile: Profile, item_id: String) -> bool:
	return profile.gear.any(
		func(piece: PodSlot) -> bool:
			return piece != null and piece.item_id == item_id,
	)


static func _in_stash(profile: Profile, item_id: String) -> int:
	for held: PodSlot in profile.stash.slots:
		if held.item_id == item_id:
			return held.uid
	return -1


func to_dict() -> Dictionary:
	var out: Array = []
	for gun: Gun in guns:
		out.append(
			{
				"id": gun.id,
				"mods": Array(gun.mods),
				"pair": gun.pair,
				"pair_mods": Array(gun.pair_mods),
			}
		)
	return { "guns": out, "gear": Array(gear), "stims": stims, "grenades": grenades }


## Null if `data` is not a kit. It is only a memory, so ids the game no longer
## has are dropped and the save is never refused for it. Null catalog: no check.
static func from_dict(data: Variant, catalog: ItemCatalog) -> LastKit:
	if not data is Dictionary or not data.get("guns") is Array:
		return null
	var kit := LastKit.new()
	for entry: Variant in data["guns"]:
		var id: String = _known(entry.get("id", ""), catalog) if entry is Dictionary else ""
		if id.is_empty() or kit.guns.size() >= MAX_GUNS:
			continue
		var gun := Gun.new()
		gun.id = id
		gun.mods = _known_all(entry.get("mods"), ModDef.SLOTS.size(), catalog)
		gun.pair = bool(entry.get("pair", false))
		gun.pair_mods = _known_all(entry.get("pair_mods"), ModDef.SLOTS.size(), catalog)
		kit.guns.append(gun)
	if kit.guns.is_empty():
		return null
	kit.gear = _known_all(data.get("gear"), GearRules.WORN_SLOTS, catalog)
	kit.stims = maxi(int(data.get("stims", 0)), 0)
	kit.grenades = maxi(int(data.get("grenades", 0)), 0)
	return kit


static func _known(id: Variant, catalog: ItemCatalog) -> String:
	return str(id) if catalog == null or catalog.item(str(id)) != null else ""


## At most `most` ids, in place, with unknown ones blank.
static func _known_all(raw: Variant, most: int, catalog: ItemCatalog) -> PackedStringArray:
	var ids := PackedStringArray()
	if raw is Array:
		for id: Variant in (raw as Array).slice(0, most):
			ids.append(_known(id, catalog))
	return ids
