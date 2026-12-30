extends GdUnitTestSuite
## Rerolling and inheriting lines at the bench (Drafts 76 and 88).

const TOP := GearRules.GRADES - 1

var _catalog: ItemCatalog = GameData.catalog()
var _def: BenchDef = TestGear.bench()


func _profile(bits: int = 100) -> Profile:
	var profile := Profile.new()
	profile.bit_pool.bits = bits
	profile.stash.slots.append(TestGear.piece(1, "gauntlets_epic"))
	profile.stash.slots.append(TestGear.piece(2, "nerve_epic", ["damage", "pop"], [1, 2]))
	profile.next_uid = 10
	return profile


func _is_build(stat: String) -> bool:
	return not _catalog.gear.build_of(stat).is_empty()


func _inherit(profile: Profile, line: int = 1) -> bool:
	var slots: Array[PodSlot] = profile.stash.slots
	return GearTuning.inherit(profile, slots[0], slots[1], line, _catalog, _def)


func test_tuning_pieces_are_worn_and_stashed_but_not_racked() -> void:
	var profile: Profile = _profile()
	profile.gear[0] = TestGear.piece(3, "helmet_epic")
	profile.rack[1] = TestGear.piece(4, "armour_epic")
	var uids: Array = GearTuning.pieces(profile, _catalog).map(
		func(piece: PodSlot) -> int:
			return piece.uid,
	)
	assert_array(uids).is_equal([3, 1, 2])


func test_tuning_rolls_keep_a_stat_line_a_stat_line_and_a_build_line_a_build() -> void:
	var piece: PodSlot = TestGear.piece(1, "gauntlets_epic")
	for k: int in 2:
		var able: Array[GearLine] = GearTuning.rolls(piece, k, _catalog)
		assert_int(able.size()).is_greater(1)
		for line: GearLine in able:
			assert_bool(_is_build(line.stat)).is_equal(k == 1)


func test_tuning_rolls_never_drop_the_grade_nor_give_the_same_line() -> void:
	var piece: PodSlot = TestGear.piece(1, "gauntlets_epic", ["damage", "light"], [1, 1])
	for line: GearLine in GearTuning.rolls(piece, 1, _catalog):
		assert_int(line.grade).is_greater_equal(1)
		assert_bool(line.stat == "light" and line.grade == 1).is_false()


func test_tuning_rolls_leave_out_a_line_the_piece_has_already() -> void:
	var piece: PodSlot = TestGear.piece(1, "gauntlets_epic", ["damage", "light", "hot"], [0, 0, 0])
	for line: GearLine in GearTuning.rolls(piece, 1, _catalog):
		assert_str(line.stat).is_not_equal("hot")


func test_tuning_the_inherited_line_cannot_be_rerolled() -> void:
	var piece: PodSlot = TestGear.piece(1, "gauntlets_epic", ["damage", "light", "hot"], [0, 0, 0])
	assert_int(GearTuning.rolls(piece, 2, _catalog).size()).is_equal(0)


func test_tuning_reroll_pays_and_leaves_the_piece_alone_until_you_choose() -> void:
	var profile: Profile = _profile()
	var piece: PodSlot = profile.stash.slots[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var line: GearLine = GearTuning.reroll(profile, piece, 1, _catalog, _def, rng)
	assert_object(line).is_not_null()
	assert_int(profile.bit_pool.bits).is_equal(90)
	assert_array(Array(piece.buffs)).is_equal(["max_health", "light"])
	GearTuning.put_line(piece, 1, line)
	assert_str(piece.buffs[1]).is_equal(line.stat)
	assert_int(piece.grade_of(1)).is_equal(line.grade)


func test_tuning_reroll_short_of_bits_changes_nothing() -> void:
	var profile: Profile = _profile(9)
	var rng := RandomNumberGenerator.new()
	var piece: PodSlot = profile.stash.slots[0]
	assert_object(GearTuning.reroll(profile, piece, 1, _catalog, _def, rng)).is_null()
	assert_int(profile.bit_pool.bits).is_equal(9)


func test_tuning_put_line_on_a_piece_without_grades_keeps_its_old_ones_at_the_top() -> void:
	var piece: PodSlot = TestGear.piece(1, "gauntlets_epic", ["damage", "light"], [])
	GearTuning.put_line(piece, 2, GearLine.make("pop", 0))
	assert_array(Array(piece.grades)).is_equal([TOP, TOP, 0])


func test_tuning_inherit_uses_the_donor_up_and_adds_its_line() -> void:
	var profile: Profile = _profile()
	assert_bool(_inherit(profile)).is_true()
	assert_int(profile.stash.slots.size()).is_equal(1)
	var piece: PodSlot = profile.stash.slots[0]
	assert_array(Array(piece.buffs)).is_equal(["max_health", "light", "pop"])
	assert_int(piece.grade_of(2)).is_equal(2)
	assert_int(profile.bit_pool.bits).is_equal(90)


func test_tuning_inherit_again_replaces_the_inherited_line() -> void:
	var profile: Profile = _profile()
	_inherit(profile)
	profile.stash.slots.append(TestGear.piece(3, "nerve_epic", ["oxygen", "hot"], [0, 0]))
	assert_bool(_inherit(profile, 0)).is_true()
	assert_array(Array(profile.stash.slots[0].buffs)).is_equal(["max_health", "light", "oxygen"])


func test_tuning_inherit_from_a_worn_piece_takes_it_off_you() -> void:
	var profile: Profile = _profile()
	profile.gear[0] = TestGear.piece(3, "helmet_epic")
	var piece: PodSlot = profile.stash.slots[0]
	var worn: PodSlot = profile.gear[0]
	assert_bool(GearTuning.inherit(profile, piece, worn, 1, _catalog, _def)).is_true()
	assert_object(profile.gear[0]).is_null()


func test_tuning_a_copy_cannot_be_used_up() -> void:
	var profile: Profile = _profile()
	profile.stash.slots[1].is_copy = true
	assert_bool(_inherit(profile)).is_false()
	assert_int(profile.stash.slots.size()).is_equal(2)
	assert_int(profile.bit_pool.bits).is_equal(100)


func test_tuning_a_less_rare_piece_cannot_be_used_up() -> void:
	var epic: PodSlot = TestGear.piece(1, "gauntlets_epic")
	var rare: PodSlot = TestGear.piece(2, "helmet_rare")
	assert_bool(GearTuning.can_give(rare, epic, _catalog)).is_false()
	assert_bool(GearTuning.can_give(epic, rare, _catalog)).is_true()


func test_tuning_a_piece_cannot_give_to_itself() -> void:
	var piece: PodSlot = TestGear.piece(1, "gauntlets_epic")
	assert_bool(GearTuning.can_give(piece, piece, _catalog)).is_false()


func test_tuning_inherit_a_line_the_donor_has_not_got_changes_nothing() -> void:
	var profile: Profile = _profile()
	assert_bool(_inherit(profile, 2)).is_false()
	assert_int(profile.stash.slots.size()).is_equal(2)
