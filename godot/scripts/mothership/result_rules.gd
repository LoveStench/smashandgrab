class_name ResultRules
extends RefCounted
## The result write, S3 (DESIGN §10, Drafts 29 and 30), as one change to the
## profile; the caller saves right after. Extraction: your guns back in their
## loadout slots, or the freebie guns yours (their loadout slots, else the stash, else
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
		_freebie_guns_home(profile, kit.taken())
	else:
		profile.guns = kit.guns.duplicate()
		profile.gear = kit.gear.duplicate()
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
	profile.run_gear = 0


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


## The freebie guns become yours, each where freebie_destinations says.
static func _freebie_guns_home(profile: Profile, weapon_ids: PackedStringArray) -> void:
	var places: PackedStringArray = freebie_destinations(profile, weapon_ids.size())
	for k: int in weapon_ids.size():
		var gun: PodSlot = PodSlot.make(profile.take_uid(), weapon_ids[k], 1)
		match places[k]:
			"loadout":
				profile.guns[k] = gun
			"stash":
				var kept: Array[PodSlot] = [gun]
				profile.stash.store(kept)
			_:
				profile.claims.append(gun)


## Where each of `count` freebie guns would land now: "loadout" (its own slot,
## if empty), "stash", or "claims" when the stash is full.
static func freebie_destinations(profile: Profile, count: int) -> PackedStringArray:
	var places := PackedStringArray()
	var room: int = profile.stash.free_slots()
	for k: int in count:
		if profile.guns[k] == null:
			places.append("loadout")
		elif room > 0:
			places.append("stash")
			room -= 1
		else:
			places.append("claims")
	return places


## Where a lone freebie gun would land now (for the pod screen's line).
static func freebie_destination(profile: Profile) -> String:
	return freebie_destinations(profile, 1)[0]
