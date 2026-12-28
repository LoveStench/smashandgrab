extends GdUnitTestSuite
## What goes where on LOADOUT (Draft 58), and the words beside it.

var _catalog: ItemCatalog
var _profile: Profile


func before_test() -> void:
	_catalog = GameData.catalog()
	_profile = Profile.new()
	_profile.guns[0] = PodSlot.make(_profile.take_uid(), "rifle", 1)
	_profile.guns[1] = PodSlot.make(_profile.take_uid(), "smg", 1)


func _worn(id: String) -> PodSlot:
	return PodSlot.make(_profile.take_uid(), id, 1)


func test_loadout_place_same_as_tells_hands_and_slots_apart() -> void:
	assert_bool(LoadoutPlace.mod(0, 1).same_as(LoadoutPlace.mod(0, 1))).is_true()
	assert_bool(LoadoutPlace.mod(0, 1).same_as(LoadoutPlace.mod(0, 2))).is_false()
	assert_bool(LoadoutPlace.mod(0, 1).same_as(LoadoutPlace.mod(0, 1, 1))).is_false()
	assert_bool(LoadoutPlace.mod(1, 2, 1).copy().same_as(LoadoutPlace.mod(1, 2, 1))).is_true()


func test_move_guns_swaps_the_two_slots_with_their_mods() -> void:
	_profile.guns[0].set_mod(0, "scorcher")
	assert_bool(LoadoutEdit.move(_profile, LoadoutPlace.gun(0), LoadoutPlace.gun(1), _catalog)).is_true()
	assert_str(_profile.guns[0].item_id).is_equal("smg")
	assert_str(_profile.guns[1].mod_in(0)).is_equal("scorcher")


func test_move_implant_to_an_empty_socket() -> void:
	_profile.gear[4] = _worn("heart_common")
	assert_bool(LoadoutEdit.move(_profile, LoadoutPlace.gear(4), LoadoutPlace.gear(5), _catalog)).is_true()
	assert_object(_profile.gear[4]).is_null()
	assert_str(_profile.gear[5].item_id).is_equal("heart_common")


func test_can_move_helmet_onto_boots_is_refused() -> void:
	_profile.gear[0] = _worn("helmet_rare")
	assert_bool(
		LoadoutEdit.can_move(_profile, LoadoutPlace.gear(0), LoadoutPlace.gear(3), _catalog)
	).is_false()


func test_held_mod_place_of_the_second_gun_reads_its_own_mods() -> void:
	_profile.guns[1].off_hand = _worn("smg")
	_profile.guns[1].off_hand.set_mod(0, "scorcher")
	assert_object(LoadoutEdit.held(_profile, LoadoutPlace.mod(1, 0))).is_null()
	assert_str(LoadoutEdit.held(_profile, LoadoutPlace.mod(1, 0, 1)).item_id).is_equal("scorcher")


func test_fit_text_better_is_green_and_worse_is_red() -> void:
	var text: String = FitText.about(_worn("helmet_epic"), _worn("helmet_common"), _catalog)
	assert_str(text).contains(FitText.BETTER)
	text = FitText.about(_worn("helmet_common"), _worn("helmet_epic"), _catalog)
	assert_str(text).contains(FitText.WORSE)


func test_fit_text_rate_counts_volley_pauses_and_charging() -> void:
	var volley: WeaponDef = TestDefs.weapon({ "fire_rate": 10.0, "volley": 4, "volley_pause": 0.6 })
	assert_float(FitText.rate(volley)).is_equal_approx(4.0, 0.001)
	var charged: WeaponDef = TestDefs.weapon({ "fire_rate": 5.0, "charge_seconds": 0.8 })
	assert_float(FitText.rate(charged)).is_equal_approx(1.0, 0.001)


func test_fit_text_every_gun_does_some_damage() -> void:
	for item: ItemDef in _catalog.items.values():
		if item.kind == "weapon":
			var text: String = FitText.about(_worn(item.id), null, _catalog)
			assert_bool(text.begins_with("0 damage")).override_failure_message(item.id).is_false()


func test_fit_text_totals_name_a_pair_and_its_mods() -> void:
	_profile.guns[1].off_hand = _worn("smg")
	_profile.guns[1].off_hand.set_mod(0, "scorcher")
	assert_array(Array(FitText.totals(_profile, _catalog))).contains(["SMG x2: Scorcher"])


func test_body_looks_every_piece_and_rarity_is_inside_the_atlas() -> void:
	var atlas: Texture2D = load(BodyLooks.ATLAS)
	var whole := Rect2(Vector2.ZERO, atlas.get_size())
	assert_bool(whole.encloses(BodyLooks.bare())).is_true()
	for piece: int in BodyLooks.LAYERS:
		for tier: int in GearRules.TIERS:
			assert_bool(whole.encloses(BodyLooks.region(piece, tier))).is_true()


## Draft 67: where a double-click puts a thing.
func test_place_for_takes_the_empty_place_then_the_first() -> void:
	var upgrades := Upgrades.new()
	assert_int(LoadoutEdit.place_for(_profile, "shotgun", _catalog, upgrades).index).is_equal(0)
	_profile.guns[1] = null
	assert_int(LoadoutEdit.place_for(_profile, "shotgun", _catalog, upgrades).index).is_equal(1)
	assert_object(LoadoutEdit.place_for(_profile, "scrap_plating", _catalog, upgrades)).is_null()
