class_name LaunchRules
extends RefCounted
## The launch write, S2 (DESIGN §10): in one change to the profile the guns
## leave their loadout slots, the supplies and run-start buffs are paid from the bit pool, the run
## flag goes on, the run is counted, and the supplies bought are remembered (LastKit). The caller saves the profile right
## after; nothing on disk has one of these without the others.


## The kit for this launch, after changing `profile`; null (and no change) if
## that costs more than the pool holds. Your own gear without a gun in
## the loadout falls back to the freebie.
static func launch(profile: Profile, loadout: Loadout, mothership: MothershipDef) -> RunKit:
	if not loadout.freebie and profile.guns[0] == null:
		loadout.set_freebie(true)
	var cart: Quartermaster = loadout.cart
	if loadout.cost() > profile.bit_pool.bits:
		return null
	if not loadout.freebie:
		profile.last_kit = LastKit.of(cart)
	var kit: RunKit = _freebie_kit(mothership) if loadout.freebie else _own_kit(profile, cart)
	if not loadout.freebie:
		profile.guns = [null, null]
		profile.gear = Profile.bare()
	kit.buff_bits = loadout.start_buffs.cost()
	profile.bit_pool.bits -= kit.paid + kit.buff_bits
	profile.run_in_progress = true
	profile.run_guns = kit.taken()
	profile.run_freebie = kit.freebie
	profile.run_gear = Wardrobe.worn_count(kit.gear)
	profile.runs += 1
	kit.ritual_level = profile.ritual_level
	kit.extracted = profile.extracted
	kit.part_misses = profile.part_misses
	return kit


static func _freebie_kit(mothership: MothershipDef) -> RunKit:
	var kit := RunKit.new()
	kit.freebie = true
	var guns: PackedStringArray = mothership.freebie_guns()
	for slot: int in guns.size():
		kit.weapon_ids[slot] = guns[slot]
	kit.stims = mothership.freebie_stims
	kit.grenades = mothership.freebie_grenades
	return kit


static func _own_kit(profile: Profile, cart: Quartermaster) -> RunKit:
	var kit := RunKit.new()
	kit.guns = profile.guns.duplicate()
	kit.gear = profile.gear.duplicate()
	for slot: int in kit.guns.size():
		if kit.guns[slot] != null:
			kit.weapon_ids[slot] = kit.guns[slot].item_id
			kit.pairs[slot] = kit.guns[slot].off_hand != null
	kit.stims = cart.total(Quartermaster.Supply.STIM)
	kit.grenades = cart.total(Quartermaster.Supply.GRENADE)
	kit.stims_bought = cart.stims
	kit.grenades_bought = cart.grenades
	kit.paid = cart.cost()
	return kit
