class_name LaunchRules
extends RefCounted
## The launch write, S2 (DESIGN §10): in one change to the profile the gun
## leaves its loadout slot, the supplies are paid from the bit pool, the run
## flag goes on and the run is counted. The caller saves the profile right
## after; nothing on disk has one of these without the others.


## The kit for this launch, after changing `profile`; null (and no change) if
## the cart costs more than the pool holds. Your own gun without one in the
## loadout slot falls back to the freebie.
static func launch(profile: Profile, loadout: Loadout, mothership: MothershipDef) -> RunKit:
	if not loadout.freebie and profile.loadout_primary == null:
		loadout.set_freebie(true)
	var cart: Quartermaster = loadout.cart
	if cart.cost() > profile.bit_pool.bits:
		return null
	var kit: RunKit = _freebie_kit(mothership) if loadout.freebie else _own_kit(profile, cart)
	if not loadout.freebie:
		profile.loadout_primary = null
	profile.bit_pool.bits -= kit.paid
	profile.run_in_progress = true
	profile.run_gun = kit.weapon_id
	profile.run_freebie = kit.freebie
	profile.runs += 1
	return kit


static func _freebie_kit(mothership: MothershipDef) -> RunKit:
	var kit := RunKit.new()
	kit.freebie = true
	kit.weapon_id = mothership.freebie_weapon
	kit.ammo = mothership.freebie_ammo
	kit.stims = mothership.freebie_stims
	kit.grenades = mothership.freebie_grenades
	return kit


static func _own_kit(profile: Profile, cart: Quartermaster) -> RunKit:
	var kit := RunKit.new()
	kit.gun = profile.loadout_primary
	kit.weapon_id = kit.gun.item_id
	kit.ammo = cart.ammo()
	kit.stims = cart.stims
	kit.grenades = cart.grenades
	kit.ammo_bought = cart.ammo_bought()
	kit.stims_bought = cart.stims
	kit.grenades_bought = cart.grenades
	kit.paid = cart.cost()
	return kit
