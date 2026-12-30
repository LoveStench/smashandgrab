extends GdUnitTestSuite
## Draft 88: rolling a line of gear again, and carrying one over from a piece
## that is used up.

var _catalog: ItemCatalog = GameData.catalog()


func _piece(id: String, uid: int, buffs: Array[String], grades: Array[int]) -> PodSlot:
	var slot: PodSlot = PodSlot.make(uid, id, 1)
	slot.buffs = PackedStringArray(buffs)
	slot.grades = PackedInt32Array(grades)
	return slot


func _profile(bits: int, stash: Array[PodSlot]) -> Profile:
	var profile: Profile = TestProgress.profile(bits)
	profile.stash.slots = stash
	return profile


func _rng(rng_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return rng


func test_reroll_keeps_the_sort_of_line_and_never_drops_the_grade() -> void:
	var piece: PodSlot = _piece("helmet_epic", 1, ["max_health", "light"], [1, 1])
	var profile: Profile = _profile(1000000, [piece])
	for rng_seed: int in 200:
		for line: int in 2:
			var made: GearTune.Line = GearTune.reroll(
				profile,
				piece,
				line,
				_catalog,
				_rng(rng_seed),
			)
			assert_int(made.grade).is_greater_equal(1)
			assert_bool(_catalog.gear.build_of(made.stat) != "").is_equal(line == 1)
			assert_str(made.stat).is_not_equal("oxygen")
			assert_bool(made.stat == piece.buffs[line] and made.grade == 1).is_false()


func test_reroll_never_repeats_another_line() -> void:
	var piece: PodSlot = _piece("helmet_epic", 1, ["max_health", "light", "hot"], [0, 0, 0])
	for made: GearTune.Line in GearTune.outcomes(piece, 1, _catalog):
		assert_str(made.stat).is_not_equal("hot")


func test_reroll_costs_bits_and_leaves_the_piece_until_the_line_is_taken() -> void:
	var piece: PodSlot = _piece("helmet_epic", 1, ["max_health", "light"], [0, 0])
	var price: int = GearTune.reroll_cost(piece, _catalog)
	var profile: Profile = _profile(price, [piece])
	var made: GearTune.Line = GearTune.reroll(profile, piece, 1, _catalog, _rng(3))
	assert_int(profile.bit_pool.bits).is_equal(0)
	assert_str(piece.buffs[1]).is_equal("light")
	GearTune.take_line(piece, 1, made)
	assert_str(piece.buffs[1]).is_equal(made.stat)
	assert_int(piece.grade_of(1)).is_equal(made.grade)
	assert_str(piece.buffs[0]).is_equal("max_health")


func test_reroll_short_of_bits_or_on_the_inherited_line_is_refused() -> void:
	var piece: PodSlot = _piece("helmet_epic", 1, ["max_health", "light", "hot"], [0, 0, 0])
	var price: int = GearTune.reroll_cost(piece, _catalog)
	var profile: Profile = _profile(price - 1, [piece])
	assert_object(GearTune.reroll(profile, piece, 1, _catalog, _rng(1))).is_null()
	assert_int(profile.bit_pool.bits).is_equal(price - 1)
	profile.bit_pool.bits = price
	assert_object(GearTune.reroll(profile, piece, 2, _catalog, _rng(1))).is_null()
	assert_int(profile.bit_pool.bits).is_equal(price)


func test_inherit_adds_a_third_line_and_uses_the_piece_up() -> void:
	var piece: PodSlot = _piece("helmet_epic", 1, ["max_health", "light"], [2, 2])
	var donor: PodSlot = _piece("boots_epic", 2, ["oxygen", "trail"], [0, 1])
	var profile: Profile = _profile(GearTune.inherit_cost(piece, _catalog), [piece, donor])
	assert_bool(GearTune.inherit(profile, piece, donor, 1, _catalog)).is_true()
	assert_array(Array(piece.buffs)).is_equal(["max_health", "light", "trail"])
	assert_int(piece.grade_of(2)).is_equal(1)
	assert_array(profile.stash.slots).is_equal([piece])
	assert_int(profile.bit_pool.bits).is_equal(0)


func test_inherit_replaces_the_third_line_and_can_use_up_worn_gear() -> void:
	var piece: PodSlot = _piece("helmet_epic", 1, ["max_health", "light", "hot"], [2, 2, 2])
	var donor: PodSlot = _piece("boots_epic", 2, ["oxygen", "trail"], [0, 1])
	var profile: Profile = _profile(1000, [piece])
	profile.gear[3] = donor
	assert_bool(GearTune.inherit(profile, piece, donor, 0, _catalog)).is_true()
	assert_array(Array(piece.buffs)).is_equal(["max_health", "light", "oxygen"])
	assert_object(profile.gear[3]).is_null()


func test_inherit_from_a_copy_or_a_plainer_piece_is_refused() -> void:
	var piece: PodSlot = _piece("helmet_epic", 1, ["max_health", "light"], [2, 2])
	var copy: PodSlot = _piece("boots_epic", 2, ["oxygen", "trail"], [0, 1])
	copy.is_copy = true
	var plain: PodSlot = _piece("boots_rare", 3, ["oxygen", "trail"], [0, 1])
	var profile: Profile = _profile(1000, [piece, copy, plain])
	for donor: PodSlot in [copy, plain, piece]:
		assert_bool(GearTune.inherit(profile, piece, donor, 0, _catalog)).is_false()
	assert_int(profile.bit_pool.bits).is_equal(1000)
	assert_int(profile.stash.used()).is_equal(3)


func test_inherit_an_inherited_line_is_refused() -> void:
	var piece: PodSlot = _piece("helmet_epic", 1, ["max_health", "light"], [2, 2])
	var donor: PodSlot = _piece("boots_epic", 2, ["oxygen", "trail", "hot"], [2, 2, 2])
	var profile: Profile = _profile(1000, [piece, donor])
	assert_bool(GearTune.inherit(profile, piece, donor, 2, _catalog)).is_false()
	assert_int(profile.bit_pool.bits).is_equal(1000)
	assert_int(profile.stash.used()).is_equal(2)
	assert_bool(GearTune.inherit(profile, piece, donor, 1, _catalog)).is_true()


func test_owned_gear_is_worn_and_stashed_but_not_racked() -> void:
	var profile: Profile = _profile(0, [TestGear.piece(1, "gauntlets_epic")])
	profile.gear[0] = TestGear.piece(3, "helmet_epic")
	profile.rack[1] = TestGear.piece(4, "armour_epic")
	var uids: Array = GearTune.owned(profile, _catalog).map(
		func(piece: PodSlot) -> int:
			return piece.uid,
	)
	assert_array(uids).is_equal([3, 1])


func test_taken_line_on_a_piece_without_grades_keeps_its_old_ones_at_the_top() -> void:
	var piece: PodSlot = TestGear.piece(1, "gauntlets_epic", ["damage", "light"], [])
	var line := GearTune.Line.new()
	line.stat = "pop"
	GearTune.take_line(piece, 2, line)
	assert_array(Array(piece.buffs)).is_equal(["damage", "light", "pop"])
	assert_array(Array(piece.grades)).is_equal([GearRules.GRADES - 1, GearRules.GRADES - 1, 0])


func test_inherit_from_itself_is_refused() -> void:
	var piece: PodSlot = TestGear.piece(1, "gauntlets_epic")
	assert_bool(GearTune.can_donate(piece, piece, _catalog)).is_false()


func test_inherit_a_line_the_donor_has_not_got_changes_nothing() -> void:
	var piece: PodSlot = TestGear.piece(1, "gauntlets_epic")
	var donor: PodSlot = TestGear.piece(2, "nerve_epic")
	var profile: Profile = _profile(1000, [piece, donor])
	assert_bool(GearTune.inherit(profile, piece, donor, 2, _catalog)).is_false()
	assert_bool(GearTune.inherit(profile, piece, donor, -1, _catalog)).is_false()
	assert_int(profile.bit_pool.bits).is_equal(1000)
	assert_int(profile.stash.slots.size()).is_equal(2)
