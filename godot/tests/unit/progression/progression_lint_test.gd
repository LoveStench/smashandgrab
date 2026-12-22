extends GdUnitTestSuite
## The checks the data lint makes on trees, side quests and radiant templates.


func _node(overrides: Dictionary = { }) -> Dictionary:
	var node := {
		"id": "n",
		"name": "n",
		"tier": 1,
		"bits": 1,
		"parts": { "scrap_plating": 1 },
		"effect": "oxygen",
		"amount": 1,
		"big": true,
	}
	node.merge(overrides, true)
	return node


func _has(problems: PackedStringArray, words: String) -> bool:
	return "\n".join(problems).contains(words)


func test_tree_clean_has_no_problems() -> void:
	assert_array(Array(TreeDef.cross_check({ "nodes": [_node()] }))).is_empty()


func test_tree_reports_effect_parts_tier_order_and_big() -> void:
	var problems: PackedStringArray = TreeDef.cross_check(
		{
			"nodes": [
				_node({ "tier": 2, "big": false }),
				_node({ "effect": "luck", "parts": { "scrap_plating": 0 }, "big": false }),
			],
		}
	)
	for words: String in [
		"unknown effect 'luck'",
		"at least 1",
		"tier 1 comes after tier 2",
		"one big",
	]:
		assert_bool(_has(problems, words)).override_failure_message(words).is_true()


func test_objective_reports_a_condition_its_kind_never_reads() -> void:
	var problems: PackedStringArray = ObjectiveDef.cross_check(
		{ "kind": "extract", "count": 1, "weapon": "smg" }
	)
	assert_bool(_has(problems, "'weapon' does nothing")).is_true()


func test_radiant_reports_counts_without_bits() -> void:
	var problems: PackedStringArray = RadiantDef.cross_check(
		{
			"templates": [
				{
					"name": "x",
					"text": "x",
					"objective": { "kind": "kill" },
					"counts": [1, 2],
					"bits": [5],
					"parts": { },
				},
			],
		}
	)
	assert_bool(_has(problems, "one 'bits' for each")).is_true()


func test_content_reports_too_many_story_items() -> void:
	var content: ProgressionContent = TestProgress.content()
	content.side_quests = [
		TestProgress.quest({ "kind": "bring", "count": 4, "item": "flight_recorder" }),
	]
	var problems: PackedStringArray = content.check("res://data", GameData.catalog())
	assert_bool(_has(problems, "asks for 4 story items (at most 3)")).is_true()


func test_content_reports_unknown_parts_npc_and_missing_side_quest() -> void:
	var content: ProgressionContent = TestProgress.content()
	content.trees[0].nodes[0].parts = { "smg": 1 }
	content.side_quests.clear()
	var problems: PackedStringArray = content.check("res://data", GameData.catalog())
	for words: String in ["'smg' is not a component", "no npc file", "need side quests 1 to 1"]:
		assert_bool(_has(problems, words)).override_failure_message(words).is_true()


func test_progression_def_reports_unknown_and_repeated_buffs() -> void:
	var problems: PackedStringArray = ProgressionDef.cross_check(
		{ "max_story_items": 13, "start_buffs": [["a", "a"], ["b"]] },
		PackedStringArray(["a"]),
		12,
	)
	for words: String in ["'b' has no buff file", "lists 'a' twice", "does not fit"]:
		assert_bool(_has(problems, words)).override_failure_message(words).is_true()


## Every line a player can be asked for, rolled from the real templates.
func test_shipped_radiants_roll_whole_sentences() -> void:
	var content: ProgressionContent = GameData.progression()
	for radiant: RadiantDef in content.radiants:
		for number: int in 40:
			var quest: SideQuestDef = radiant.roll(number * 17, number, content.value_name)
			assert_bool(quest.text.contains("{") or quest.text.contains("_")).is_false()
			assert_int(quest.reward_bits).is_greater(0)
			assert_int(quest.objective.count).is_greater(0)
