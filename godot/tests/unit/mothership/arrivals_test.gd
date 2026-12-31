extends GdUnitTestSuite
## Arrivals (Draft 95): one new person each time you come home, two first bounties
## open at most, Mother Umbra after Lee and a monster part, and the end of the round.

const GIDEON := "bay_boss_gideon"
const DOCTOR := "the_good_doctor"
const LEE := "chief_engineer_lee"
const MABEL := "mabel_brasswell"
const PART := "rust_finger"
const STORY := "recover_flight_recorder"

var _catalog: ItemCatalog = GameData.catalog()
var _content: ProgressionContent = GameData.progression()


func after_test() -> void:
	Session.reset()


func _profile() -> Profile:
	var profile: Profile = Profile.new_game(1, PackedStringArray([STORY]), 7)
	FirstRun.begin(profile, true)
	return profile


func _settle(profile: Profile) -> bool:
	return Arrivals.settle(profile, _catalog, _content, Session.level_content().quests)


## Comes home once and settles.
func _home(profile: Profile) -> void:
	profile.extracted += 1
	_settle(profile)


func _finish(profile: Profile, npc: String) -> void:
	var id: String = STORY if npc == GIDEON else _content.line_of(npc)[0].id
	profile.quests[id] = QuestRules.DONE


func _news(profile: Profile) -> DeckNews:
	return DeckNews.new(profile, _catalog, _content, Session.level_content().quests)


func test_settle_new_game_has_nobody() -> void:
	var profile: Profile = _profile()
	profile.died = 2
	assert_bool(_settle(profile)).is_false()
	assert_array(_news(profile).givers()).is_empty()


func test_settle_one_person_a_homecoming() -> void:
	var profile: Profile = _profile()
	_home(profile)
	assert_array(profile.crew).is_equal([GIDEON])
	assert_bool(_settle(profile)).is_false()
	_home(profile)
	assert_array(profile.crew).is_equal([GIDEON, DOCTOR])


func test_settle_a_death_counts_as_a_homecoming() -> void:
	var profile: Profile = _profile()
	_home(profile)
	profile.died += 1
	assert_bool(_settle(profile)).is_true()
	assert_array(profile.crew).is_equal([GIDEON, DOCTOR])


func test_settle_two_open_bounties_hold_the_next_one_back() -> void:
	var profile: Profile = _profile()
	for k: int in 4:
		_home(profile)
	assert_array(profile.crew).is_equal([GIDEON, DOCTOR])
	_finish(profile, DOCTOR)
	assert_bool(_settle(profile)).is_true()
	assert_array(profile.crew).is_equal([GIDEON, DOCTOR, LEE])


func test_settle_umbra_waits_for_lee_and_a_part() -> void:
	var profile: Profile = _profile()
	ProfileDebug.add_item(profile, PART, 1, _catalog)
	_home(profile)
	assert_bool(profile.umbra_here).is_false()
	profile.crew.assign([GIDEON, DOCTOR, LEE])
	_finish(profile, GIDEON)
	_finish(profile, DOCTOR)
	_home(profile)
	assert_bool(profile.umbra_here).is_true()
	assert_array(profile.crew).contains([RitualDef.KEEPER])


func test_settle_no_part_lets_mabel_come_first() -> void:
	var profile: Profile = _profile()
	profile.crew.assign([GIDEON, DOCTOR, LEE])
	_finish(profile, GIDEON)
	_finish(profile, DOCTOR)
	_home(profile)
	assert_str(profile.crew.back()).is_equal(MABEL)


func test_first_round_has_no_second_bounty_until_it_is_over() -> void:
	var profile: Profile = _profile()
	profile.crew.assign([GIDEON, DOCTOR, LEE, MABEL])
	_finish(profile, LEE)
	assert_object(_news(profile).side_of(LEE)).is_null()
	profile.crew.append(RitualDef.KEEPER)
	profile.umbra_here = true
	for npc: String in Arrivals.ORDER:
		_finish(profile, npc)
	assert_bool(_settle(profile)).is_true()
	assert_bool(profile.crew_round).is_false()
	assert_int(_news(profile).side_of(LEE).order).is_equal(2)


func test_first_round_rooms_stay_quiet_until_their_person_comes() -> void:
	var node: UpgradeNode = _content.tree_of(DOCTOR).nodes[0]
	var profile: Profile = TestProgress.profile(node.bits, node.parts)
	profile.crew_round = true
	assert_int(_news(profile).count("upgrades")).is_equal(0)
	profile.crew.append(DOCTOR)
	assert_int(_news(profile).count("upgrades")).is_greater_equal(1)


func test_skip_brings_everyone_but_umbra() -> void:
	var profile: Profile = _profile()
	FirstRun.skip(profile)
	assert_array(_news(profile).givers()).has_size(4).not_contains([RitualDef.KEEPER])
	ProfileDebug.add_item(profile, PART, 1, _catalog)
	assert_bool(_settle(profile)).is_true()
	assert_array(_news(profile).givers()).has_size(5)


func test_codec_first_round_survives_a_save() -> void:
	var profile: Profile = _profile()
	_home(profile)
	var back: Profile = SaveCodec.new(_catalog).decode(SaveCodec.encode(profile))
	assert_array(back.crew).is_equal([GIDEON])
	assert_array([back.crew_round, back.crew_home]).is_equal([true, 1])


func test_codec_save_without_a_round_has_everyone() -> void:
	var data: Dictionary = SaveCodec.encode(_profile())
	(data["first_run"] as Dictionary).erase("round")
	assert_bool(SaveCodec.new(_catalog).decode(data).crew_round).is_false()


## The altar's lesson ends in a ritual, not in "not enough".
func test_umbra_first_bounty_leaves_enough_for_a_minor_ritual() -> void:
	var first: SideQuestDef = _content.line_of(RitualDef.KEEPER)[0]
	var profile: Profile = TestProgress.profile()
	ProfileDebug.add_item(profile, PART, first.objective.count, _catalog)
	SideQuestRules.accept(profile, first)
	SideQuestRules.count_home(profile, _content, _catalog)
	assert_bool(SideQuestRules.hand_in(profile, first, _catalog)).is_true()
	var held: int = 0
	for slot: PodSlot in profile.stash.slots:
		held += slot.count if _catalog.item(slot.item_id).kind == "monster_part" else 0
	assert_int(held).is_greater_equal(GameData.rituals().minor_cost)

# --- Mabel's first bounty ---


func _first_piece() -> SideQuestDef:
	return _content.line_of(MABEL)[0]


func test_give_start_opens_the_bench_with_all_the_first_craft_takes() -> void:
	var profile: Profile = TestProgress.profile()
	SideQuestRules.accept(profile, _first_piece())
	SideQuestRules.give_start(profile, _first_piece(), _catalog)
	assert_bool(BenchRules.is_open(profile, _content)).is_true()
	var plan: String = BenchRules.learnable(profile, _catalog)[0]
	assert_bool(BenchRules.learn(profile, plan, _catalog)).is_true()
	var made: ItemDef = _catalog.item(_catalog.item(plan).unlocks)
	assert_bool(BenchRules.can_craft(profile, made, _catalog)).is_true()


func test_give_start_leaves_out_a_plan_you_know() -> void:
	var profile: Profile = TestProgress.profile()
	profile.unlocks["learned:long_barrel_blueprint"] = 1
	SideQuestRules.give_start(profile, _first_piece(), _catalog)
	assert_int(profile.stash.count_of("long_barrel_blueprint")).is_equal(0)


func test_count_craft_moves_only_a_bounty_you_took() -> void:
	var profile: Profile = TestProgress.profile()
	SideQuestRules.count_craft(profile, _content)
	assert_dict(profile.quest_progress).is_empty()
	SideQuestRules.accept(profile, _first_piece())
	SideQuestRules.count_craft(profile, _content)
	SideQuestRules.count_craft(profile, _content)
	assert_int(int(profile.quest_progress[_first_piece().id])).is_equal(1)
	assert_bool(SideQuestRules.is_ready(profile, _first_piece())).is_true()

# --- What the next one waits for ---


func _waits(profile: Profile) -> Arrivals.Wait:
	return Arrivals.waits_for(profile, _catalog, _content, Session.level_content().quests)


func test_waits_for_new_game_a_first_haul() -> void:
	assert_int(_waits(_profile())).is_equal(Arrivals.Wait.HAUL)


func test_waits_for_two_open_a_job() -> void:
	var profile: Profile = _profile()
	_home(profile)
	assert_int(_waits(profile)).is_equal(Arrivals.Wait.RUN)
	_home(profile)
	assert_int(_waits(profile)).is_equal(Arrivals.Wait.JOB)


func test_waits_for_only_umbra_left_a_monster_part() -> void:
	var profile: Profile = _profile()
	profile.extracted = 4
	profile.crew.assign([GIDEON, DOCTOR, LEE, MABEL])
	for npc: String in profile.crew:
		_finish(profile, npc)
	assert_int(_waits(profile)).is_equal(Arrivals.Wait.PART)
	ProfileDebug.add_item(profile, PART, 1, _catalog)
	assert_int(_waits(profile)).is_equal(Arrivals.Wait.RUN)


func test_waits_for_everybody_here_nothing() -> void:
	var profile: Profile = _profile()
	profile.crew_round = false
	profile.umbra_here = true
	assert_int(_waits(profile)).is_equal(Arrivals.Wait.NOTHING)

# --- The note with no name (Draft 106) ---


## Gideon, the Doctor and Lee aboard, and home again since.
func _with_lee() -> Profile:
	var profile: Profile = _profile()
	profile.extracted = 4
	profile.crew_home = 3
	profile.crew.assign([GIDEON, DOCTOR, LEE])
	return profile


func test_note_goes_up_with_lee_and_comes_down_with_umbra() -> void:
	var profile: Profile = _profile()
	assert_bool(Arrivals.is_note_up(profile)).is_false()
	profile = _with_lee()
	assert_bool(Arrivals.is_note_up(profile)).is_true()
	profile.umbra_here = true
	assert_bool(Arrivals.is_note_up(profile)).is_false()


func test_note_can_be_taken_but_not_handed_in() -> void:
	var profile: Profile = _with_lee()
	assert_bool(_news(profile).can_take(RitualDef.KEEPER)).is_true()
	var side: SideQuestDef = _news(profile).side_of(RitualDef.KEEPER)
	SideQuestRules.accept(profile, side)
	profile.quest_progress[side.id] = side.objective.count
	assert_bool(_news(profile).can_hand_in(RitualDef.KEEPER)).is_false()
	assert_bool(_news(profile).is_under_way(RitualDef.KEEPER)).is_true()


func test_note_taken_brings_umbra_past_two_open_bounties() -> void:
	var profile: Profile = _with_lee()
	ProfileDebug.add_item(profile, PART, 1, _catalog)
	assert_bool(_settle(profile)).is_false()
	SideQuestRules.accept(profile, _news(profile).side_of(RitualDef.KEEPER))
	assert_bool(_settle(profile)).is_true()
	assert_bool(profile.umbra_here).is_true()


func test_needs_part_only_until_the_first_is_home() -> void:
	var profile: Profile = _profile()
	assert_bool(Arrivals.needs_part(profile, _catalog)).is_true()
	ProfileDebug.add_item(profile, PART, 1, _catalog)
	assert_bool(Arrivals.needs_part(profile, _catalog)).is_false()
