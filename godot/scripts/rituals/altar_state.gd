class_name AltarState
extends RefCounted
## What is on the altar right now (Draft 59): which kind of ritual, which hulk
## it replaces and how it leans, and the parts laid in the slots. Nothing leaves
## the stash until perform(). Scene-free, so the screen only shows it.

enum Mode {
	MINOR,
	MAJOR,
}

var profile: Profile
var def: RitualDef
var catalog: ItemCatalog
var progression: ProgressionContent
var biomes := PackedStringArray()
## Parts off a Minor ritual, from the Spacers.
var discount: int = 0
var mode: Mode = Mode.MINOR
## The small hulk a Minor ritual replaces (0-2).
var hulk: int = 0
var lean: int = RitualRules.ANY
## Item ids laid down, one a slot.
var laid := PackedStringArray()


func set_mode(to: Mode) -> void:
	mode = to
	laid.clear()


## Hearts and parts never mix, so going to or from the hunt clears the slots.
func set_lean(to: int) -> void:
	if (to == RitualRules.HUNTED) != (lean == RitualRules.HUNTED):
		laid.clear()
	lean = to


## The Minor ritual that asks for the Scorpion.
func is_hunt() -> bool:
	return mode == Mode.MINOR and lean == RitualRules.HUNTED


func can_hunt() -> bool:
	return RitualRules.can_hunt(profile, def)


## The level a Major ritual would reach.
func next_level() -> int:
	return profile.ritual_level + 1


## The next Major is a Deepening.
func is_deep() -> bool:
	return def.is_deep(next_level())


func is_finished() -> bool:
	return next_level() > def.max_level()


## Umbra has opened this kind of ritual.
func is_taught(of: Mode) -> bool:
	if of == Mode.MINOR:
		return RitualRules.can_do_minor(profile, def, progression)
	return is_finished() or RitualRules.can_do_major(profile, def, progression)


func cost() -> int:
	if is_hunt():
		return def.hunt_cost
	if mode == Mode.MINOR:
		return RitualRules.minor_cost(def, discount)
	return def.cost_at(next_level())


func fits(item: ItemDef) -> bool:
	if is_hunt():
		return item != null and item.id == def.heart
	if mode == Mode.MINOR:
		return RitualRules.fits_minor(item)
	return not is_finished() and RitualRules.fits_major(def, item, next_level())


## Parts and hearts in the stash, cheapest first.
func held() -> Array[ItemDef]:
	var found: Array[ItemDef] = []
	for item: ItemDef in catalog.items.values():
		if item.kind == "monster_part" and profile.stash.count_of(item.id) > 0:
			found.append(item)
	found.sort_custom(
		func(a: ItemDef, b: ItemDef) -> bool:
			return a.id < b.id if a.tier == b.tier else a.tier < b.tier,
	)
	return found


## How many of `item_id` the stash holds past what is laid down.
func left_of(item_id: String) -> int:
	return profile.stash.count_of(item_id) - laid.count(item_id)


func is_full() -> bool:
	return cost() > 0 and laid.size() >= cost()


func lay(item_id: String) -> bool:
	if is_full() or not is_taught(mode) or left_of(item_id) <= 0 or not fits(catalog.item(item_id)):
		return false
	laid.append(item_id)
	return true


func lift(slot: int) -> bool:
	if slot < 0 or slot >= laid.size():
		return false
	laid.remove_at(slot)
	return true


## Fills the empty slots with the cheapest parts that fit. Returns how many.
func fill() -> int:
	var before: int = laid.size()
	for item: ItemDef in held():
		while lay(item.id):
			pass
	return laid.size() - before


## A Minor ritual about to burn something a Major would want: a rare part, or any
## the next one takes once Umbra has taught it.
func burns_rare() -> bool:
	if mode != Mode.MINOR or is_hunt():
		return false
	for id: String in laid:
		if catalog.item(id).tier >= Rarity.RARE:
			return true
	return burns_next()


## A Minor ritual about to burn what the next Major takes.
func burns_next() -> bool:
	if mode != Mode.MINOR or is_finished() or not is_taught(Mode.MAJOR):
		return false
	for id: String in laid:
		if RitualRules.fits_major(def, catalog.item(id), next_level()):
			return true
	return false


func payment() -> Dictionary:
	var out: Dictionary = { }
	for id: String in laid:
		out[id] = int(out.get(id, 0)) + 1
	return out


## The odds this ritual would roll with.
func odds() -> Dictionary:
	if mode == Mode.MAJOR:
		return def.odds_at(next_level())
	if is_hunt():
		return RitualRules.hardest_two(def.odds_at(profile.ritual_level))
	return RitualRules.tilted(def.odds_at(profile.ritual_level), lean, def.minor_tilt)


## Does the ritual. False, and nothing changed, if it is not ready.
func perform() -> bool:
	if not is_full() or not is_taught(mode):
		return false
	var done: bool = false
	if is_hunt():
		done = RitualRules.hunt(profile, def, catalog, biomes, hulk, payment())
	elif mode == Mode.MINOR:
		done = RitualRules.minor(profile, def, catalog, biomes, hulk, lean, payment(), cost())
	else:
		done = RitualRules.major(profile, def, catalog, biomes, payment())
	if done:
		laid.clear()
		if not is_hunt():
			_hold_the_called()
	return done


## If Umbra asked for this ritual, its hulk waits for you: a Major's is the one it
## promised.
func _hold_the_called() -> void:
	if mode == Mode.MINOR:
		RitualMission.begin(profile, progression, HulkSummon.MINOR, hulk)
		return
	for k: int in profile.summons.size():
		if profile.summons[k].difficulty == def.guarantee_at(profile.ritual_level):
			RitualMission.begin(profile, progression, HulkSummon.MAJOR, k)
			return
