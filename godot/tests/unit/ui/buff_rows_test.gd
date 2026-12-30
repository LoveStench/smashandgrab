extends GdUnitTestSuite
## The buffs on the raid HUD (Draft 101): totals, pips, and a row that lights up.

var _rows: BuffRows
var _held: RunBuffs


func before_test() -> void:
	_rows = auto_free(BuffRows.new())
	_held = RunBuffs.new(GameData.buffs(), 3, 3)


func _found() -> Array:
	return _rows.rows(BuffRows.Group.FOUND)


func _show() -> void:
	_rows.show_rows(BuffRows.Group.FOUND, BuffRows.of_buffs(_held))


func test_rows_say_the_total_and_how_many_are_held() -> void:
	_held.add("damage_up")
	_held.add("damage_up")
	_show()
	var row: BuffRows.Row = _found()[0]
	assert_str(row.words).is_equal("DMG +20%")
	assert_array([row.count, row.most]).is_equal([2, 3])


func test_rows_one_that_stacks_lights_and_the_others_do_not() -> void:
	_held.add("damage_up")
	_held.add("oxygen_up")
	_show()
	_rows._process(BuffRows.LIT_SECONDS)
	_held.add("oxygen_up")
	_show()
	assert_float(_found()[0].lit).is_equal(0.0)
	assert_float(_found()[1].lit).is_equal(BuffRows.LIT_SECONDS)


func test_rows_none_held_is_empty() -> void:
	_show()
	assert_array(_found()).is_empty()


func test_rows_a_power_up_taken_twice_has_two_pips() -> void:
	var held := RunPicks.new(GameData.picks(), 1)
	held.add("live_wire")
	held.add("live_wire")
	var row: BuffRows.Row = BuffRows.of_picks(held)[0]
	assert_array([row.count, row.most]).is_equal([2, PickDef.MOST])
	assert_str(row.words).not_contains("+")
