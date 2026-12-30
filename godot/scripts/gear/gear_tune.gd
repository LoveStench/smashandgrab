class_name GearTune
extends RefCounted
## Tuning gear at the bench (Draft 88): one of a piece's two rolled lines is
## rolled again for bits, and you keep either; its third line is carried over
## from another piece, which is used up. Pure: each is one change to the profile
## and the caller autosaves.


## A line on its own, before it is on a piece.
class Line:
	extends RefCounted
	var stat: String = ""
	var grade: int = 0


## Every piece you could work on: worn, then the stash's, rarest first.
static func owned(profile: Profile, catalog: ItemCatalog) -> Array[PodSlot]:
	var found: Array[PodSlot] = []
	for piece: PodSlot in profile.gear:
		if piece != null:
			found.append(piece)
	var loose: Array[PodSlot] = profile.stash.slots.filter(
		func(slot: PodSlot) -> bool:
			return catalog.item(slot.item_id).kind == "gear",
	)
	loose.sort_custom(
		func(a: PodSlot, b: PodSlot) -> bool:
			var tier_a: int = catalog.item(a.item_id).tier
			var tier_b: int = catalog.item(b.item_id).tier
			return a.uid < b.uid if tier_a == tier_b else tier_a > tier_b,
	)
	found.append_array(loose)
	return found


static func reroll_cost(piece: PodSlot, catalog: ItemCatalog) -> int:
	return int(catalog.gear.reroll_bits[catalog.item(piece.item_id).tier])


static func inherit_cost(piece: PodSlot, catalog: ItemCatalog) -> int:
	return int(catalog.gear.inherit_bits[catalog.item(piece.item_id).tier])


## What line `line` could become: the same sort of line (stat or build), never
## one the piece has already, and never a lower grade.
static func outcomes(piece: PodSlot, line: int, catalog: ItemCatalog) -> Array[Line]:
	var found: Array[Line] = []
	var now: String = piece.buffs[line]
	var others: PackedStringArray = piece.buffs.duplicate()
	others.remove_at(line)
	var build: bool = catalog.gear.build_of(now) != ""
	for stat: String in catalog.gear.buffs_for(catalog.item(piece.item_id), build):
		if others.has(stat):
			continue
		for grade: int in range(piece.grade_of(line), GearRules.GRADES):
			if stat == now and grade == piece.grade_of(line):
				continue
			var made := Line.new()
			made.stat = stat
			made.grade = grade
			found.append(made)
	return found


static func can_reroll(profile: Profile, piece: PodSlot, line: int, catalog: ItemCatalog) -> bool:
	return (
		line >= 0 and line < mini(catalog.gear.buff_count, piece.buffs.size())
		and profile.bit_pool.bits >= reroll_cost(piece, catalog)
		and not outcomes(piece, line, catalog).is_empty()
	)


## Pays for a new line and returns it; the piece keeps its old one until
## take_line. Null, and nothing paid, unless can_reroll.
static func reroll(
	profile: Profile,
	piece: PodSlot,
	line: int,
	catalog: ItemCatalog,
	rng: RandomNumberGenerator,
) -> Line:
	if not can_reroll(profile, piece, line, catalog):
		return null
	profile.bit_pool.bits -= reroll_cost(piece, catalog)
	var able: Array[Line] = outcomes(piece, line, catalog)
	var weights := PackedFloat32Array()
	for each: Line in able:
		weights.append(float(catalog.gear.grade_weights[each.grade]))
	return able[rng.rand_weighted(weights)]


## Puts `new` on the piece as line `line`, or after its last one.
static func take_line(piece: PodSlot, line: int, new: Line) -> void:
	var grades := PackedInt32Array()
	for k: int in piece.buffs.size():
		grades.append(piece.grade_of(k))
	if line < piece.buffs.size():
		piece.buffs[line] = new.stat
		grades[line] = new.grade
	else:
		piece.buffs.append(new.stat)
		grades.append(new.grade)
	piece.grades = grades


## `donor` can be used up for `piece`: as rare or rarer, and never a copy, or one
## good line could be copied on to everything.
static func can_donate(piece: PodSlot, donor: PodSlot, catalog: ItemCatalog) -> bool:
	return (
		donor.uid != piece.uid and not donor.is_copy and not donor.buffs.is_empty()
		and catalog.item(donor.item_id).tier >= catalog.item(piece.item_id).tier
	)


## Line `line` of a piece can be carried over: only a rolled one. An inherited line
## stays where it is, or copies could spread one line piece by piece.
static func can_carry(donor: PodSlot, line: int, catalog: ItemCatalog) -> bool:
	return line >= 0 and line < mini(catalog.gear.buff_count, donor.buffs.size())


## Carries line `line` of `donor` over as the piece's third, in place of the one
## there, and uses `donor` up. False, and no change, if it cannot.
static func inherit(
	profile: Profile,
	piece: PodSlot,
	donor: PodSlot,
	line: int,
	catalog: ItemCatalog,
) -> bool:
	var price: int = inherit_cost(piece, catalog)
	if not can_donate(piece, donor, catalog) or profile.bit_pool.bits < price:
		return false
	if not can_carry(donor, line, catalog) or not _remove(profile, donor):
		return false
	profile.bit_pool.bits -= price
	var carried := Line.new()
	carried.stat = donor.buffs[line]
	carried.grade = donor.grade_of(line)
	take_line(piece, catalog.gear.buff_count, carried)
	return true


static func _remove(profile: Profile, piece: PodSlot) -> bool:
	var worn: int = profile.gear.find(piece)
	if worn >= 0:
		profile.gear[worn] = null
		return true
	if not profile.stash.slots.has(piece):
		return false
	profile.stash.slots.erase(piece)
	return true
