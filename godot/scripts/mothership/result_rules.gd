class_name ResultRules
extends RefCounted
## The result write, S3 (DESIGN §10, Drafts 29 and 30), as one change to the
## profile; the caller saves right after. Extraction: your guns back in their
## loadout slots, or the freebie gun yours (first loadout slot, else the stash, else
## the claim queue), unused bought supplies refunded, counted. Death (or a
## quit): nothing comes back, counted. Either way the run flag goes off. The
## pod screen has already put the kept slots and bits into the profile.


## Applies an extraction. `left` is what remained of the kit: [stims,
## grenades]. Returns the refund in bits.
static func extracted(
	profile: Profile,
	kit: RunKit,
	left: PackedInt32Array,
	mothership: MothershipDef,
) -> int:
	if kit.freebie:
		_freebie_gun_home(profile, kit.weapon_ids[0])
	else:
		profile.guns = kit.guns.duplicate()
	var refund: int = refund_of(kit, left, mothership)
	profile.bit_pool.add(refund)
	profile.separate_uids()
	profile.extracted += 1
	_end_run(profile)
	return refund


## Applies a death or a quit: the guns and supplies stay lost.
static func died(profile: Profile) -> void:
	profile.died += 1
	_end_run(profile)


## The flag and the run section go off together.
static func _end_run(profile: Profile) -> void:
	profile.run_in_progress = false
	profile.run_guns.clear()
	profile.run_freebie = false


## Bits back for what is left of the bought supplies (Draft 30).
static func refund_of(kit: RunKit, left: PackedInt32Array, mothership: MothershipDef) -> int:
	if kit.freebie or left.size() < 2:
		return 0
	return (
		Quartermaster.refund(mothership, Quartermaster.Supply.STIM, kit.stims_bought, left[0])
		+ Quartermaster.refund(
			mothership,
			Quartermaster.Supply.GRENADE,
			kit.grenades_bought,
			left[1],
		)
	)


## Where the freebie gun lands: "loadout", "stash" or "claims".
static func _freebie_gun_home(profile: Profile, weapon_id: String) -> String:
	var gun: PodSlot = PodSlot.make(profile.take_uid(), weapon_id, 1)
	if profile.guns[0] == null:
		profile.guns[0] = gun
		return "loadout"
	if profile.stash.free_slots() > 0:
		var kept: Array[PodSlot] = [gun]
		profile.stash.store(kept)
		return "stash"
	profile.claims.append(gun)
	return "claims"


## Where the freebie gun would land now (for the pod screen's line).
static func freebie_destination(profile: Profile) -> String:
	if profile.guns[0] == null:
		return "loadout"
	return "stash" if profile.stash.free_slots() > 0 else "claims"
