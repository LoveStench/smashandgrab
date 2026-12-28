extends GdUnitTestSuite
## What the MOTHERSHIP offers to finish (Drafts 67 and 69).

const STORY := "recover_flight_recorder"

var _catalog: ItemCatalog = GameData.catalog()
var _content: ProgressionContent = GameData.progression()


func after_test() -> void:
	Session.reset()


func _todo(profile: Profile) -> HomeTodo:
	return HomeTodo.new(
		profile,
		_catalog,
		_content,
		Session.level_content().quests,
		GameData.shops(),
	)


func _kinds(todo: HomeTodo) -> Array:
	return todo.rows().map(
		func(row: HomeTodo.Row) -> HomeTodo.Kind:
			return row.kind,
	)


func test_todo_empty_profile_offers_nothing() -> void:
	assert_array(_todo(TestProgress.profile()).rows()).is_empty()


func test_todo_hand_in_comes_first_and_then_new_work() -> void:
	var profile: Profile = TestProgress.profile(0, { "flight_recorder": 1 })
	profile.quests[STORY] = QuestRules.ACTIVE
	var todo: HomeTodo = _todo(profile)
	assert_int(todo.rows()[0].kind).is_equal(HomeTodo.Kind.HAND_IN)
	profile.quests[STORY] = QuestRules.DONE
	todo.handed_to = CrewNews.GIDEON
	assert_int(todo.rows()[0].kind).is_equal(HomeTodo.Kind.TAKE)


func test_todo_tracked_craft_then_put_on() -> void:
	var profile: Profile = TestProgress.profile(0, _catalog.item("shotgun").recipe)
	profile.unlocks["gun_bench"] = 1
	profile.unlocks["learned:shotgun_blueprint"] = 1
	profile.tracked = "shotgun"
	var todo: HomeTodo = _todo(profile)
	assert_array(_kinds(todo)).contains([HomeTodo.Kind.CRAFT])
	profile.tracked = ""
	ProfileDebug.add_item(profile, "shotgun", 1, _catalog)
	todo.made = "shotgun"
	assert_array(_kinds(todo)).contains([HomeTodo.Kind.PUT_ON])


func test_todo_gap_is_only_offered_after_a_death() -> void:
	var profile: Profile = TestProgress.profile(0, _catalog.item("shotgun").recipe)
	profile.unlocks["gun_bench"] = 1
	profile.unlocks["learned:shotgun_blueprint"] = 1
	var todo: HomeTodo = _todo(profile)
	assert_array(_kinds(todo)).not_contains([HomeTodo.Kind.CRAFT])
	todo.died = true
	assert_array(_kinds(todo)).contains([HomeTodo.Kind.CRAFT])


func test_todo_spares_come_last_and_the_list_is_short() -> void:
	var profile: Profile = TestProgress.profile(0, { "scrap_plating": 900 })
	var rows: Array[HomeTodo.Row] = _todo(profile).rows()
	assert_int(rows[-1].kind).is_equal(HomeTodo.Kind.SELL)
	assert_int(rows.size()).is_less_equal(HomeTodo.MOST)


## Draft 69: only a new player is told where to begin.
func test_todo_first_job_shows_only_before_the_first_raid() -> void:
	var profile: Profile = TestProgress.profile()
	profile.quests[STORY] = QuestRules.AVAILABLE
	profile.runs = 0
	assert_array(_kinds(_todo(profile))).is_equal([HomeTodo.Kind.SEE])
	profile.runs = 1
	assert_array(_kinds(_todo(profile))).not_contains([HomeTodo.Kind.SEE])
