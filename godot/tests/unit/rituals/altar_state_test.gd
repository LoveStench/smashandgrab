extends GdUnitTestSuite
## What lies on the altar before a ritual (Draft 59).

var _catalog: ItemCatalog = GameData.catalog()
var _progression: ProgressionContent = GameData.progression()
var _biomes: PackedStringArray = GameData.level_content().implemented_biomes()


func _state(items: Dictionary, level: int = 0, taught: int = 5) -> AltarState:
	var state := AltarState.new()
	state.def = GameData.rituals()
	state.catalog = _catalog
	state.progression = _progression
	state.biomes = _biomes
	state.profile = TestProgress.profile()
	for id: String in items:
		ProfileDebug.add_item(state.profile, id, int(items[id]), _catalog)
	state.profile.ritual_level = level
	for quest: SideQuestDef in state.progression.line_of(RitualDef.KEEPER).slice(0, taught):
		state.profile.quests[quest.id] = QuestRules.DONE
	return state


func test_fill_takes_the_cheapest_first_and_leaves_the_stash_alone() -> void:
	var state: AltarState = _state({ "rust_hand": 2, "glass_twins": 1, "meat_tongue": 2 })
	assert_int(state.fill()).is_equal(4)
	assert_array(Array(state.laid)).is_equal(
		["meat_tongue", "meat_tongue", "glass_twins", "rust_hand"]
	)
	assert_int(state.profile.stash.count_of("meat_tongue")).is_equal(2)
	assert_int(state.left_of("meat_tongue")).is_equal(0)


func test_lay_refuses_past_the_cost_and_past_what_is_held() -> void:
	var state: AltarState = _state({ "rust_finger": 1 })
	assert_bool(state.lay("rust_finger")).is_true()
	assert_bool(state.lay("rust_finger")).is_false()
	state = _state({ "rust_finger": 9 })
	state.fill()
	assert_bool(state.lay("rust_finger")).is_false()


func test_lift_gives_the_part_back() -> void:
	var state: AltarState = _state({ "rust_finger": 4 })
	state.fill()
	assert_bool(state.lift(0)).is_true()
	assert_bool(state.lift(9)).is_false()
	assert_int(state.left_of("rust_finger")).is_equal(1)
	assert_bool(state.perform()).is_false()


func test_burns_rare_warns_for_minor_only() -> void:
	var state: AltarState = _state({ "rust_hand": 4 }, 1)
	state.fill()
	assert_bool(state.burns_rare()).is_true()
	state.set_mode(AltarState.Mode.MAJOR)
	assert_int(state.fill()).is_equal(3)
	assert_bool(state.burns_rare()).is_false()


func test_burns_next_warns_of_what_the_next_major_takes() -> void:
	var state: AltarState = _state({ "rust_knuckle": 4 }, 0, 3)
	state.fill()
	assert_bool(state.burns_next()).is_true()
	assert_bool(state.burns_rare()).is_true()
	state = _state({ "rust_finger": 4 }, 0, 3)
	state.fill()
	assert_bool(state.burns_rare()).is_false()


## Before Umbra teaches Majors there is no next one to save for.
func test_burns_next_untaught_major_says_nothing() -> void:
	var state: AltarState = _state({ "rust_knuckle": 4 }, 0, 1)
	state.fill()
	assert_bool(state.burns_rare()).is_false()


func test_untaught_ritual_takes_nothing() -> void:
	var state: AltarState = _state({ "rust_knuckle": 5 }, 0, 1)
	assert_bool(state.is_taught(AltarState.Mode.MINOR)).is_true()
	state.set_mode(AltarState.Mode.MAJOR)
	assert_bool(state.is_taught(AltarState.Mode.MAJOR)).is_false()
	assert_bool(state.lay("rust_knuckle")).is_false()


func test_perform_minor_with_the_discount_costs_less() -> void:
	var state: AltarState = _state({ "rust_finger": 4 })
	state.discount = 2
	assert_int(state.fill()).is_equal(2)
	assert_bool(state.perform()).is_true()
	assert_int(state.profile.stash.count_of("rust_finger")).is_equal(2)
	assert_int(state.laid.size()).is_equal(0)


func test_deep_altar_takes_only_hearts_and_ends() -> void:
	var state: AltarState = _state({ "black_heart": 3, "rust_king": 5 }, 4)
	state.set_mode(AltarState.Mode.MAJOR)
	assert_bool(state.is_deep()).is_true()
	assert_bool(state.lay("rust_king")).is_false()
	state.fill()
	assert_bool(state.perform()).is_true()
	state.profile.ritual_level = state.def.max_level()
	assert_bool(state.is_finished()).is_true()
	assert_bool(state.is_full()).is_false()
	assert_int(state.fill()).is_equal(0)


func test_hunt_takes_hearts_only_and_asks_nothing_twice() -> void:
	var state: AltarState = _state({ "black_heart": 3, "rust_king": 4 }, 4)
	state.fill()
	state.set_lean(RitualRules.HUNTED)
	assert_array(Array(state.laid)).is_empty()
	assert_bool(state.lay("rust_king")).is_false()
	assert_int(state.fill()).is_equal(state.def.hunt_cost)
	assert_bool(state.burns_rare()).is_false()
	assert_array(state.odds().keys()).is_equal(["extreme", "good_luck"])
	assert_bool(state.perform()).is_true()
	assert_str(state.profile.summons[0].by).is_equal(HulkSummon.HUNTED)


func test_hunt_back_to_a_lean_gives_the_hearts_back() -> void:
	var state: AltarState = _state({ "black_heart": 2 }, 4)
	state.set_lean(RitualRules.HUNTED)
	state.fill()
	state.set_lean(RitualRules.CALMER)
	assert_int(state.left_of("black_heart")).is_equal(2)
