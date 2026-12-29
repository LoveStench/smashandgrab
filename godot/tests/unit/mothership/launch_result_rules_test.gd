extends GdUnitTestSuite
## LaunchRules (S2) and ResultRules (S3), Stage 5 step 3 and Draft 30.

var _def: MothershipDef
var _player: PlayerDef


func before_test() -> void:
	_def = GameData.mothership()
	_player = GameData.player()


func _armed(bits: int) -> Profile:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 1)
	profile.guns[0] = PodSlot.make(profile.take_uid(), "rifle", 1)
	profile.bit_pool.bits = bits
	return profile


func _own(profile: Profile) -> Loadout:
	return Loadout.new(_def, _player, profile.bit_pool.bits, false)


func _left(stims: int, grenades: int) -> PackedInt32Array:
	return PackedInt32Array([stims, grenades])


func test_launch_takes_the_gun_out_and_pays_in_one_change() -> void:
	var profile: Profile = _armed(200)
	var loadout: Loadout = _own(profile)
	loadout.cart.buy(Quartermaster.Supply.STIM)
	var kit: RunKit = LaunchRules.launch(profile, loadout, _def)
	assert_object(profile.guns[0]).is_null()
	assert_int(profile.bit_pool.bits).is_equal(200 - 40)
	assert_bool(profile.run_in_progress).is_true()
	assert_int(profile.runs).is_equal(1)
	assert_str(kit.weapon_ids[0]).is_equal("rifle")
	# One of each is free (Draft 85).
	assert_array([kit.stims, kit.grenades, kit.paid]).is_equal([2, 1, 40])
	assert_array([kit.stims_bought, kit.grenades_bought]).is_equal([1, 0])


func test_launch_refused_when_the_cart_costs_more_than_the_pool() -> void:
	var profile: Profile = _armed(100)
	var loadout: Loadout = _own(profile)
	loadout.cart.buy(Quartermaster.Supply.STIM)
	profile.bit_pool.bits = 10
	assert_object(LaunchRules.launch(profile, loadout, _def)).is_null()
	assert_object(profile.guns[0]).is_not_null()
	assert_bool(profile.run_in_progress).is_false()
	assert_int(profile.runs).is_equal(0)


func test_launch_freebie_takes_nothing_from_the_save() -> void:
	var profile: Profile = _armed(300)
	var kit: RunKit = LaunchRules.launch(profile, Loadout.new(_def, _player, 300, true), _def)
	assert_bool(kit.freebie).is_true()
	assert_str(kit.weapon_ids[0]).is_equal("smg")
	assert_array([kit.stims, kit.grenades, kit.paid]).is_equal([1, 1, 0])
	assert_str(profile.guns[0].item_id).is_equal("rifle")
	assert_int(profile.bit_pool.bits).is_equal(300)
	assert_bool(profile.run_in_progress).is_true()


func test_launch_own_gun_with_an_empty_slot_falls_back_to_the_freebie() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 1)
	var kit: RunKit = LaunchRules.launch(profile, Loadout.new(_def, _player, 0, false), _def)
	assert_bool(kit.freebie).is_true()


func test_extract_returns_gun_to_slot() -> void:
	var profile: Profile = _armed(0)
	var gun: PodSlot = profile.guns[0]
	var kit: RunKit = LaunchRules.launch(profile, _own(profile), _def)
	ResultRules.extracted(profile, kit, _left(0, 0), _def)
	assert_object(profile.guns[0]).is_same(gun)
	assert_bool(profile.run_in_progress).is_false()
	assert_int(profile.extracted).is_equal(1)


func test_extract_refunds_only_bought_supplies() -> void:
	var profile: Profile = _armed(500)
	var loadout: Loadout = _own(profile)
	for k: int in 2:
		loadout.cart.buy(Quartermaster.Supply.STIM)
	var kit: RunKit = LaunchRules.launch(profile, loadout, _def)
	var before: int = profile.bit_pool.bits
	# 2 stims bought, 1 left; 3 grenades found, none bought.
	var refund: int = ResultRules.extracted(profile, kit, _left(1, 3), _def)
	assert_int(refund).is_equal(40)
	assert_int(profile.bit_pool.bits).is_equal(before + 40)


func test_launch_own_kit_with_nothing_bought_gets_one_free_of_each() -> void:
	var profile: Profile = _armed(0)
	var kit: RunKit = LaunchRules.launch(profile, _own(profile), _def)
	assert_array([kit.stims, kit.grenades, kit.paid]).is_equal([1, 1, 0])
	assert_array([kit.stims_bought, kit.grenades_bought]).is_equal([0, 0])


func test_extract_free_supplies_never_refund() -> void:
	var profile: Profile = _armed(0)
	var kit: RunKit = LaunchRules.launch(profile, _own(profile), _def)
	assert_int(ResultRules.extracted(profile, kit, _left(1, 1), _def)).is_equal(0)
	assert_int(profile.bit_pool.bits).is_equal(0)


func test_launch_free_supplies_are_not_in_the_last_kit() -> void:
	var profile: Profile = _armed(0)
	LaunchRules.launch(profile, _own(profile), _def)
	assert_array([profile.last_kit.stims, profile.last_kit.grenades]).is_equal([0, 0])


func test_death_loses_gun_and_supplies() -> void:
	var profile: Profile = _armed(500)
	var loadout: Loadout = _own(profile)
	loadout.cart.buy(Quartermaster.Supply.GRENADE)
	LaunchRules.launch(profile, loadout, _def)
	ResultRules.died(profile)
	assert_object(profile.guns[0]).is_null()
	assert_int(profile.bit_pool.bits).is_equal(460)
	assert_int(profile.died).is_equal(1)
	assert_bool(profile.run_in_progress).is_false()


func test_freebie_extract_gun_goes_home_to_an_empty_slot() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 1)
	var kit: RunKit = LaunchRules.launch(profile, Loadout.default_for(profile, _def, _player), _def)
	ResultRules.extracted(profile, kit, _left(1, 1), _def)
	assert_str(profile.guns[0].item_id).is_equal("smg")
	assert_int(profile.bit_pool.bits).is_equal(0)


func test_freebie_extract_gun_goes_to_the_stash_when_the_slot_is_taken() -> void:
	var profile: Profile = _armed(0)
	var kit: RunKit = LaunchRules.launch(profile, Loadout.new(_def, _player, 0, true), _def)
	ResultRules.extracted(profile, kit, _left(0, 0), _def)
	assert_str(profile.guns[0].item_id).is_equal("rifle")
	assert_int(profile.stash.count_of("smg")).is_equal(1)


func test_freebie_extract_gun_goes_to_the_claims_when_the_stash_is_full() -> void:
	var profile: Profile = _armed(0)
	profile.stash.capacity = 1
	var kept: Array[PodSlot] = [PodSlot.make(profile.take_uid(), "scrap_plating", 1)]
	profile.stash.store(kept)
	assert_str(ResultRules.freebie_destination(profile)).is_equal("claims")
	var kit: RunKit = LaunchRules.launch(profile, Loadout.new(_def, _player, 0, true), _def)
	ResultRules.extracted(profile, kit, _left(0, 0), _def)
	assert_int(profile.stash.count_of("smg")).is_equal(0)
	assert_str(profile.claims[0].item_id).is_equal("smg")


func test_freebie_death_costs_nothing() -> void:
	var profile: Profile = _armed(120)
	var kit: RunKit = LaunchRules.launch(profile, Loadout.new(_def, _player, 120, true), _def)
	ResultRules.died(profile)
	assert_str(profile.guns[0].item_id).is_equal("rifle")
	assert_int(profile.bit_pool.bits).is_equal(120)
	assert_bool(kit.freebie).is_true()


func test_freebie_supplies_never_refund() -> void:
	var kit := RunKit.new()
	kit.freebie = true
	assert_int(ResultRules.refund_of(kit, _left(1, 1), _def)).is_equal(0)


func test_result_freebie_gun_gets_a_fresh_uid() -> void:
	var profile: Profile = _armed(0)
	var used: int = profile.next_uid
	var kit: RunKit = LaunchRules.launch(profile, Loadout.new(_def, _player, 0, true), _def)
	ResultRules.extracted(profile, kit, _left(0, 0), _def)
	assert_int(profile.stash.slots[0].uid).is_equal(used)
	assert_int(profile.next_uid).is_equal(used + 1)


## Draft 31: the run section names the gun that went out, set with the flag.
func test_launch_sets_the_run_section() -> void:
	var profile: Profile = _armed(200)
	LaunchRules.launch(profile, _own(profile), _def)
	assert_array([Array(profile.run_guns), profile.run_freebie]).is_equal([["rifle"], false])


func test_launch_freebie_run_section_marks_the_freebie() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 1)
	LaunchRules.launch(profile, Loadout.new(_def, _player, 0, true), _def)
	assert_array([Array(profile.run_guns), profile.run_freebie]).is_equal(
		[[_def.freebie_weapon], true]
	)


func test_result_extracted_clears_the_run_section() -> void:
	var profile: Profile = _armed(200)
	var kit: RunKit = LaunchRules.launch(profile, _own(profile), _def)
	ResultRules.extracted(profile, kit, _left(0, 0), _def)
	assert_array([profile.run_in_progress, Array(profile.run_guns), profile.run_freebie]).is_equal(
		[false, [], false]
	)


func test_result_died_clears_the_run_section() -> void:
	var profile: Profile = _armed(200)
	LaunchRules.launch(profile, _own(profile), _def)
	ResultRules.died(profile)
	assert_array([profile.run_in_progress, Array(profile.run_guns)]).is_equal([false, []])


## Bug (owner, 2026-12-12): each raid's haul was numbered from 0 again, so
## picking one stash item also picked another, and recycling took both.
func test_extract_twice_leaves_every_item_its_own_uid() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 1)
	for raid: int in 2:
		var kit: RunKit = LaunchRules.launch(profile, Loadout.new(_def, _player, 0, true), _def)
		var haul := RaidHaul.new()
		haul.add_item("scrap_plating", 3)
		haul.add_item("shotgun", 1)
		var sort := PodSort.new(haul, GameData.catalog(), GameData.pod(), 60)
		assert_bool(sort.launch(profile.stash, profile.bit_pool)).is_true()
		ResultRules.extracted(profile, kit, _left(0, 0), _def)
	var seen: Dictionary[int, bool] = { profile.guns[0].uid: true }
	for slot: PodSlot in profile.stash.slots:
		assert_bool(seen.has(slot.uid)).override_failure_message(slot.item_id).is_false()
		seen[slot.uid] = true
	# The gun in hand, an SMG, two shotguns, and the scrap in one stack: parts
	# join stacks at home (Draft 64).
	assert_int(seen.size()).is_equal(5)
	assert_bool(seen.has(profile.take_uid())).is_false()


## Draft 40: both weapons go out, both are lost on death and both come home.
func _two_guns() -> Profile:
	var profile: Profile = _armed(0)
	profile.guns[1] = PodSlot.make(profile.take_uid(), "shotgun", 1)
	return profile


func test_launch_takes_both_guns() -> void:
	var profile: Profile = _two_guns()
	var kit: RunKit = LaunchRules.launch(profile, _own(profile), _def)
	assert_array(Array(kit.weapon_ids)).is_equal(["rifle", "shotgun"])
	assert_array(Array(profile.run_guns)).is_equal(["rifle", "shotgun"])
	assert_array(profile.guns).is_equal([null, null])


func test_extract_returns_both_guns_to_their_slots() -> void:
	var profile: Profile = _two_guns()
	var kit: RunKit = LaunchRules.launch(profile, _own(profile), _def)
	ResultRules.extracted(profile, kit, _left(0, 0), _def)
	assert_str(profile.guns[0].item_id).is_equal("rifle")
	assert_str(profile.guns[1].item_id).is_equal("shotgun")


func test_death_loses_both_guns() -> void:
	var profile: Profile = _two_guns()
	LaunchRules.launch(profile, _own(profile), _def)
	ResultRules.died(profile)
	assert_array(profile.guns).is_equal([null, null])
	assert_int(profile.stash.used()).is_equal(0)


func test_launch_freebie_has_one_weapon() -> void:
	var profile: Profile = Profile.new_game(1, PackedStringArray(), 1)
	var kit: RunKit = LaunchRules.launch(profile, Loadout.new(_def, _player, 0, true), _def)
	assert_array(Array(kit.weapon_ids)).is_equal(["smg", ""])
	assert_array(Array(kit.taken())).is_equal(["smg"])


func _geared() -> Profile:
	var profile := Profile.new()
	profile.guns[0] = PodSlot.make(profile.take_uid(), "rifle", 1)
	profile.gear[0] = PodSlot.make(profile.take_uid(), "helmet_rare", 1)
	profile.gear[0].buffs = ["bits", "stim"]
	return profile


func test_gear_leaves_at_launch_and_comes_home_with_its_buffs() -> void:
	var profile: Profile = _geared()
	var def: MothershipDef = GameData.mothership()
	var kit: RunKit = LaunchRules.launch(
		profile,
		Loadout.default_for(profile, def, GameData.player()),
		def,
	)
	assert_int(Wardrobe.worn_count(profile.gear)).is_equal(0)
	assert_int(profile.run_gear).is_equal(1)
	ResultRules.extracted(profile, kit, PackedInt32Array([0, 0]), def)
	assert_array(Array(profile.gear[0].buffs)).is_equal(["bits", "stim"])
	assert_int(profile.run_gear).is_equal(0)


func test_gear_is_lost_on_death() -> void:
	var profile: Profile = _geared()
	var def: MothershipDef = GameData.mothership()
	LaunchRules.launch(profile, Loadout.default_for(profile, def, GameData.player()), def)
	ResultRules.died(profile)
	assert_int(Wardrobe.worn_count(profile.gear)).is_equal(0)


func test_gear_stays_home_with_the_freebie_kit() -> void:
	var profile: Profile = _geared()
	var def: MothershipDef = GameData.mothership()
	var loadout: Loadout = Loadout.default_for(profile, def, GameData.player())
	loadout.set_freebie(true)
	var kit: RunKit = LaunchRules.launch(profile, loadout, def)
	assert_int(Wardrobe.worn_count(kit.gear)).is_equal(0)
	ResultRules.died(profile)
	assert_str(profile.gear[0].item_id).is_equal("helmet_rare")
