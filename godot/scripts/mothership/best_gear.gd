class_name BestGear
extends RefCounted
## BEST GEAR on the LAUNCH BAY (Draft 101): the rarest loose piece in every open
## place, and the two rarest guns. What you wear only gives way to something rarer,
## so a build you chose among equals stays. Mods and pairs are left alone. Pure; the
## caller autosaves.


## One thing to put on and where.
class Step:
	extends RefCounted
	var place: LoadoutPlace
	var uid: int = 0


	static func make(at: LoadoutPlace, thing: PodSlot) -> Step:
		var made := Step.new()
		made.place = at
		made.uid = thing.uid
		return made


## Puts everything better on. How many things went on.
static func put_on(profile: Profile, catalog: ItemCatalog, upgrades: Upgrades) -> int:
	var done: int = 0
	var step: Step = next(profile, catalog, upgrades)
	while step != null and LoadoutEdit.put(profile, step.place, step.uid, catalog):
		done += 1
		step = next(profile, catalog, upgrades)
	return done


## The next thing that is better than what is worn, or null. Every step makes one
## place rarer, so there is always a last one.
static func next(profile: Profile, catalog: ItemCatalog, upgrades: Upgrades) -> Step:
	var gun: Step = _next_gun(profile, catalog)
	if gun != null:
		return gun
	for index: int in LoadoutEdit.gear_places(catalog, upgrades):
		var loose: Array[PodSlot] = Wardrobe.choices(profile, index, catalog)
		if not loose.is_empty() and _is_rarer(loose[0], profile.gear[index], catalog):
			return Step.make(LoadoutPlace.gear(index), loose[0])
	return null


## The best loose gun goes in an empty hand, else in place of the plainer one.
static func _next_gun(profile: Profile, catalog: ItemCatalog) -> Step:
	var best: PodSlot = null
	for gun: PodSlot in Armory.guns_in(profile.stash, catalog):
		if best == null or _is_better_gun(gun, best, catalog):
			best = gun
	if best == null:
		return null
	var hand: int = 0
	for k: int in range(1, profile.guns.size()):
		if _tier(profile.guns[k], catalog) < _tier(profile.guns[hand], catalog):
			hand = k
	if not _is_rarer(best, profile.guns[hand], catalog):
		return null
	return Step.make(LoadoutPlace.gun(hand), best)


## Of two as rare, the one worth more: the Last Resort is bad on purpose.
static func _is_better_gun(a: PodSlot, b: PodSlot, catalog: ItemCatalog) -> bool:
	if _tier(a, catalog) != _tier(b, catalog):
		return _tier(a, catalog) > _tier(b, catalog)
	return catalog.item(a.item_id).recycle_bits > catalog.item(b.item_id).recycle_bits


static func _is_rarer(a: PodSlot, worn: PodSlot, catalog: ItemCatalog) -> bool:
	return _tier(a, catalog) > _tier(worn, catalog)


## -1 for an empty place, so anything beats it.
static func _tier(thing: PodSlot, catalog: ItemCatalog) -> int:
	return catalog.item(thing.item_id).tier if thing != null else -1
