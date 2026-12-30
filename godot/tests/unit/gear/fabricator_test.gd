extends GdUnitTestSuite
## The rack of eight that copies your best gear (Draft 88).

var _catalog: ItemCatalog = GameData.catalog()
var _def: BenchDef


## A fresh bench for each test: one of them changes it.
func before_test() -> void:
	_def = TestGear.bench()


## A helmet in bay 0 and an armour in bay 1, and `sets` times their parts.
func _profile(sets: int = 1, bits: int = 100) -> Profile:
	var profile := Profile.new()
	profile.next_uid = 50
	profile.bit_pool.bits = bits
	profile.rack[0] = TestGear.piece(1, "helmet_epic")
	profile.rack[1] = TestGear.piece(2, "armour_epic")
	var price: Fabricator.Cost = Fabricator.cost(profile, [0, 1], _catalog, _def)
	for part: String in price.parts:
		ProfileDebug.add_item(profile, part, int(price.parts[part]) * sets, _catalog)
	return profile


func _make(profile: Profile, bays: Array[int], places: int = GearRules.WORN_SLOTS) -> bool:
	return Fabricator.make(profile, bays, _catalog, _def, places)


func test_fabricator_opens_at_its_ritual_level() -> void:
	var profile := Profile.new()
	_def.fabricator_from_level = 3
	profile.ritual_level = 2
	assert_bool(Fabricator.is_open(profile, _def)).is_false()
	profile.ritual_level = 3
	assert_bool(Fabricator.is_open(profile, _def)).is_true()


func test_fabricator_lock_in_takes_a_worn_piece_off_you() -> void:
	var profile := Profile.new()
	profile.gear[0] = TestGear.piece(7, "helmet_epic")
	assert_bool(Fabricator.lock_in(profile, 0, 7, _catalog)).is_true()
	assert_object(profile.gear[0]).is_null()
	assert_int(profile.rack[0].uid).is_equal(7)


func test_fabricator_lock_in_the_wrong_bay_changes_nothing() -> void:
	var profile := Profile.new()
	profile.stash.slots.append(TestGear.piece(7, "helmet_epic"))
	assert_bool(Fabricator.lock_in(profile, 1, 7, _catalog)).is_false()
	assert_int(profile.stash.slots.size()).is_equal(1)


func test_fabricator_lock_in_a_taken_bay_changes_nothing() -> void:
	var profile: Profile = _profile()
	profile.stash.slots.append(TestGear.piece(7, "helmet_epic"))
	assert_bool(Fabricator.lock_in(profile, 0, 7, _catalog)).is_false()
	assert_int(profile.rack[0].uid).is_equal(1)


func test_fabricator_two_implants_of_one_kind_do_not_both_fit() -> void:
	var profile := Profile.new()
	profile.rack[4] = TestGear.piece(1, "nerve_epic")
	var bay: int = 5
	assert_bool(Fabricator.fits(profile, bay, _catalog.item("nerve_epic"), _catalog)).is_false()
	assert_bool(Fabricator.fits(profile, bay, _catalog.item("heart_epic"), _catalog)).is_true()


func test_fabricator_choices_are_what_fits_best_rarity_first() -> void:
	var profile := Profile.new()
	profile.stash.slots.append(TestGear.piece(1, "helmet_rare"))
	profile.stash.slots.append(TestGear.piece(2, "armour_epic"))
	profile.stash.slots.append(TestGear.piece(3, "helmet_epic"))
	var found: Array[PodSlot] = Fabricator.choices(profile, 0, _catalog)
	assert_int(found.size()).is_equal(2)
	assert_array([found[0].uid, found[1].uid]).is_equal([3, 1])


func test_fabricator_take_out_puts_the_piece_in_the_stash() -> void:
	var profile: Profile = _profile(0)
	assert_bool(Fabricator.take_out(profile, 0)).is_true()
	assert_object(profile.rack[0]).is_null()
	assert_int(profile.stash.slots[-1].uid).is_equal(1)


func test_fabricator_take_out_with_a_full_stash_changes_nothing() -> void:
	var profile: Profile = _profile(0)
	while profile.stash.free_slots() > 0:
		profile.stash.slots.append(TestGear.piece(profile.take_uid(), "helmet_rare"))
	assert_bool(Fabricator.take_out(profile, 0)).is_false()
	assert_int(profile.rack[0].uid).is_equal(1)


func test_fabricator_take_out_of_an_empty_bay_does_nothing() -> void:
	assert_bool(Fabricator.take_out(Profile.new(), 0)).is_false()


func test_fabricator_cost_is_the_full_recipe_of_each_and_the_bits() -> void:
	var profile: Profile = _profile()
	var price: Fabricator.Cost = Fabricator.cost(profile, [0], _catalog, _def)
	assert_int(price.bits).is_equal(10)
	var recipe: Dictionary = _catalog.item("helmet_epic").recipe
	assert_array(price.parts.keys()).contains_exactly_in_any_order(recipe.keys())
	for part: String in recipe:
		assert_int(price.parts[part]).is_equal(int(recipe[part]))
	assert_int(Fabricator.cost(profile, [0, 1], _catalog, _def).bits).is_equal(20)


func test_fabricator_make_pays_and_puts_marked_copies_on_you() -> void:
	var profile: Profile = _profile()
	assert_bool(_make(profile, [0, 1])).is_true()
	assert_int(profile.bit_pool.bits).is_equal(80)
	assert_int(profile.stash.slots.size()).is_equal(0)
	for bay: int in 2:
		assert_bool(profile.gear[bay].is_copy).is_true()
		assert_int(profile.gear[bay].uid).is_greater_equal(50)
		assert_bool(profile.rack[bay].is_copy).is_false()


func test_fabricator_make_needs_no_blueprint() -> void:
	var profile: Profile = _profile()
	assert_bool(BenchRules.is_learned(profile, "helmet_epic_blueprint")).is_false()
	assert_bool(_make(profile, [0])).is_true()


func test_fabricator_make_leaves_what_you_wear_and_uses_the_stash() -> void:
	var profile: Profile = _profile()
	profile.gear[0] = TestGear.piece(9, "helmet_rare")
	assert_bool(_make(profile, [0])).is_true()
	assert_int(profile.gear[0].uid).is_equal(9)
	assert_bool(profile.stash.slots[-1].is_copy).is_true()


func test_fabricator_make_never_wears_a_copy_in_a_place_not_open_yet() -> void:
	var profile: Profile = _profile()
	assert_bool(_make(profile, [0], 0)).is_true()
	assert_object(profile.gear[0]).is_null()
	assert_bool(Fabricator.has_copy(profile, 0)).is_true()


func test_fabricator_make_with_a_full_stash_leaves_the_copy_with_the_claims() -> void:
	var profile: Profile = _profile(2)
	while profile.stash.free_slots() > 0:
		profile.stash.slots.append(TestGear.piece(profile.take_uid(), "helmet_rare"))
	assert_bool(_make(profile, [0], 0)).is_true()
	assert_int(profile.claims.size()).is_equal(1)


func test_fabricator_make_short_of_bits_or_parts_changes_nothing() -> void:
	var poor: Profile = _profile(1, 19)
	assert_bool(_make(poor, [0, 1])).is_false()
	assert_int(poor.bit_pool.bits).is_equal(19)
	var bare: Profile = _profile(0)
	assert_bool(_make(bare, [0])).is_false()
	assert_int(bare.bit_pool.bits).is_equal(100)


func test_fabricator_make_nothing_or_an_empty_bay_is_refused() -> void:
	var profile: Profile = _profile()
	assert_bool(_make(profile, [])).is_false()
	assert_bool(_make(profile, [0, 2])).is_false()


func test_fabricator_missing_is_each_piece_without_a_copy() -> void:
	var profile: Profile = _profile()
	assert_array(Fabricator.missing(profile)).is_equal([0, 1])
	_make(profile, [0])
	assert_array(Fabricator.missing(profile)).is_equal([1])


## A photocopy: work on the paper later and the copy stays as it was.
func test_fabricator_a_copy_never_changes_with_the_piece() -> void:
	var profile: Profile = _profile()
	_make(profile, [0])
	GearTuning.put_line(profile.rack[0], 1, GearLine.make("pop", 2))
	assert_str(profile.gear[0].buffs[1]).is_equal("light")
	assert_array(Fabricator.missing(profile)).contains([0])


func test_fabricator_alike_needs_the_same_item_lines_and_grades() -> void:
	var piece: PodSlot = TestGear.piece(1, "helmet_epic")
	assert_bool(Fabricator.is_alike(piece, TestGear.piece(2, "helmet_epic"))).is_true()
	assert_bool(Fabricator.is_alike(piece, TestGear.piece(2, "helmet_rare"))).is_false()
	var better: PodSlot = TestGear.piece(2, "helmet_epic", ["max_health", "light"], [0, 1])
	assert_bool(Fabricator.is_alike(piece, better)).is_false()
	var other: PodSlot = TestGear.piece(2, "helmet_epic", ["max_health", "pop"])
	assert_bool(Fabricator.is_alike(piece, other)).is_false()
