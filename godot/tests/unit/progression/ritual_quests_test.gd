extends GdUnitTestSuite
## Mother Umbra's line, the ritual objectives, and the quests that wait for a
## ritual (Draft 59).

var _content: ProgressionContent = GameData.progression()


func _facts(called_by: String, level: int, difficulties: Array) -> RunFacts:
	var facts := RunFacts.new()
	facts.called_by = called_by
	facts.ritual_level = level
	facts.difficulties = PackedStringArray(difficulties)
	return facts


func _objective(id: String) -> ObjectiveDef:
	for quest: SideQuestDef in _content.side_quests:
		if quest.id == id:
			return quest.objective
	return null


func test_umbra_is_listed_with_no_tree() -> void:
	assert_bool(_content.npcs().has(RitualDef.KEEPER)).is_true()
	assert_object(_content.tree_of(RitualDef.KEEPER)).is_null()


func test_ask_nicely_needs_the_hulk_a_minor_called() -> void:
	var goal: ObjectiveDef = _objective("umbra_ask_nicely")
	assert_bool(goal.counts_launch(_facts("minor", 0, ["easy"]))).is_true()
	assert_bool(goal.counts_launch(_facts("major", 1, ["easy"]))).is_false()
	assert_bool(goal.counts_launch(_facts("", 0, ["easy"]))).is_false()


## Any Hard hulk will do after a Major, so letting the called one expire never
## locks the line.
func test_mean_it_needs_a_major_done_and_any_hard_hulk() -> void:
	var goal: ObjectiveDef = _objective("umbra_mean_it")
	assert_bool(goal.counts_launch(_facts("", 1, ["easy", "hard"]))).is_true()
	assert_bool(goal.counts_launch(_facts("", 0, ["easy", "hard"]))).is_false()
	assert_bool(goal.counts_launch(_facts("major", 1, ["easy"]))).is_false()


## The first Major takes uncommon parts and no others, so she asks for just those: with
## better ones counted you could open it and have nothing to lay down.
func test_better_pieces_count_what_the_first_major_takes() -> void:
	var goal: ObjectiveDef = _objective("umbra_better_pieces")
	var catalog: ItemCatalog = GameData.catalog()
	assert_bool(goal.counts_item(catalog.item("rust_finger"))).is_false()
	assert_bool(goal.counts_item(catalog.item("rust_knuckle"))).is_true()
	assert_bool(goal.counts_item(catalog.item("scrap_plating"))).is_false()
	for item: ItemDef in catalog.items.values():
		assert_bool(goal.counts_item(item)).override_failure_message(item.id).is_equal(
			RitualRules.fits_major(GameData.rituals(), item, 1)
		)


## Owner: a quest may wait for a ritual, but never an early one.
func test_repeat_quests_that_need_hard_hulks_wait_for_rituals() -> void:
	for radiant: RadiantDef in _content.radiants:
		for number: int in 30:
			var early: SideQuestDef = radiant.roll(3, number, _content.value_name, 0)
			assert_str(early.objective.min_difficulty).is_not_equal("hard")
			assert_str(early.objective.enemy).is_not_equal("brute")


func test_accepted_radiant_does_not_change_when_a_ritual_opens_more() -> void:
	for seed_value: int in 30:
		var profile: Profile = TestProgress.profile()
		profile.offer_seed = seed_value
		for quest: SideQuestDef in _content.side_quests:
			profile.quests[quest.id] = QuestRules.DONE
		for npc: String in ["mabel_brasswell", "chief_engineer_lee"]:
			profile.ritual_level = 0
			var now: SideQuestDef = SideQuestRules.current(profile, _content, npc)
			assert_bool(now.is_radiant()).is_true()
			SideQuestRules.accept(profile, now)
			profile.ritual_level = 4
			assert_str(SideQuestRules.current(profile, _content, npc).text).is_equal(now.text)
