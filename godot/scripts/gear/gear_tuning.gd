class_name GearTuning
extends RefCounted
## Work on the lines of a piece you own (Drafts 76 and 88): reroll one of the two
## it came with, or carry a line over from another piece, which is used up. Each
## is one change to the profile and the caller autosaves after.


## Every piece of gear you own, worn ones first. Not what is in the fabricator.
static func pieces(profile: Profile, catalog: ItemCatalog) -> Array[PodSlot]:
	var found: Array[PodSlot] = []
	for piece: PodSlot in profile.gear:
		if piece != null:
			found.append(piece)
	for slot: PodSlot in profile.stash.slots:
		if catalog.item(slot.item_id).kind == "gear":
			found.append(slot)
	return found


static func find(profile: Profile, uid: int, catalog: ItemCatalog) -> PodSlot:
	for piece: PodSlot in pieces(profile, catalog):
		if piece.uid == uid:
			return piece
	return null


## Takes the piece with `uid` off you or out of the stash. Null if it is not there.
static func pull(profile: Profile, uid: int, catalog: ItemCatalog) -> PodSlot:
	var piece: PodSlot = find(profile, uid, catalog)
	if piece == null:
		return null
	var place: int = profile.gear.find(piece)
	if place >= 0:
		profile.gear[place] = null
	else:
		profile.stash.slots.erase(piece)
	return piece


## What line `k` can turn into: a stat line stays a stat line and a build line a
## build line, never one the piece has already, and the grade never drops.
static func rolls(piece: PodSlot, k: int, catalog: ItemCatalog) -> Array[GearLine]:
	var found: Array[GearLine] = []
	var rules: GearRules = catalog.gear
	var now: GearLine = GearLine.of(piece, k)
	if now == null or k >= rules.buff_count:
		return found
	var build: bool = not rules.build_of(now.stat).is_empty()
	for stat: String in rules.buffs_for(catalog.item(piece.item_id), build):
		if stat != now.stat and piece.buffs.has(stat):
			continue
		for grade: int in range(now.grade, GearRules.GRADES):
			if stat != now.stat or grade > now.grade:
				found.append(GearLine.make(stat, grade))
	return found


static func can_reroll(
	profile: Profile,
	piece: PodSlot,
	k: int,
	catalog: ItemCatalog,
	def: BenchDef,
) -> bool:
	if piece == null or rolls(piece, k, catalog).is_empty():
		return false
	return profile.bit_pool.bits >= def.reroll_price(catalog.item(piece.item_id).tier)


## Pays, and returns the new line. The piece keeps the old one until put_line().
## Null, and no change, unless can_reroll.
static func reroll(
	profile: Profile,
	piece: PodSlot,
	k: int,
	catalog: ItemCatalog,
	def: BenchDef,
	rng: RandomNumberGenerator,
) -> GearLine:
	if not can_reroll(profile, piece, k, catalog, def):
		return null
	var able: Array[GearLine] = rolls(piece, k, catalog)
	var weights := PackedFloat32Array()
	for line: GearLine in able:
		weights.append(float(catalog.gear.grade_weights[line.grade]))
	profile.bit_pool.bits -= def.reroll_price(catalog.item(piece.item_id).tier)
	return able[maxi(rng.rand_weighted(weights), 0)]


static func put_line(piece: PodSlot, k: int, line: GearLine) -> void:
	# A piece without grades has them all at the top (PodSlot.grade_of).
	for each: int in range(piece.grades.size(), piece.buffs.size()):
		piece.grades.append(GearRules.GRADES - 1)
	if k < piece.buffs.size():
		piece.buffs[k] = line.stat
		piece.grades[k] = line.grade
	else:
		piece.buffs.append(line.stat)
		piece.grades.append(line.grade)


## True if `donor` can be used up for one of its lines: as rare as `piece` or
## rarer, and not a copy from the fabricator.
static func can_give(donor: PodSlot, piece: PodSlot, catalog: ItemCatalog) -> bool:
	if donor == null or piece == null or donor.uid == piece.uid or donor.is_copy:
		return false
	return catalog.item(donor.item_id).tier >= catalog.item(piece.item_id).tier


static func can_inherit(
	profile: Profile,
	piece: PodSlot,
	donor: PodSlot,
	line: int,
	catalog: ItemCatalog,
	def: BenchDef,
) -> bool:
	if not can_give(donor, piece, catalog) or GearLine.of(donor, line) == null:
		return false
	return profile.bit_pool.bits >= def.inherit_price(catalog.item(piece.item_id).tier)


## Uses `donor` up and puts its line `line` on `piece` as the inherited one, in
## place of any it had. False, and no change, unless can_inherit.
static func inherit(
	profile: Profile,
	piece: PodSlot,
	donor: PodSlot,
	line: int,
	catalog: ItemCatalog,
	def: BenchDef,
) -> bool:
	if not can_inherit(profile, piece, donor, line, catalog, def):
		return false
	var carried: GearLine = GearLine.of(donor, line)
	if pull(profile, donor.uid, catalog) == null:
		return false
	profile.bit_pool.bits -= def.inherit_price(catalog.item(piece.item_id).tier)
	put_line(piece, catalog.gear.buff_count, carried)
	return true
