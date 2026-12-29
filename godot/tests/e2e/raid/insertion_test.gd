extends GdUnitTestSuite
## The raid's opening after the entry (D8, Draft 34; owner playtest, Draft
## 35): the ship streaks in from beyond the dock wall and crashes (cue
## `insertion_crash`), lies there as the wreck, and the character, hidden
## until then, jumps out of it to the start (cue `insertion_land`).

const TICK := 1.0 / 60.0

var _cues: Array[StringName] = []
var _player: Node2D
var _intro: InsertionIntro


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)
	var grid: RoomGrid = TestDefs.open_grid(20, 12)
	_player = auto_free(Node2D.new())
	add_child(_player)
	_intro = auto_free(InsertionIntro.new())
	add_child(_intro)
	_intro.setup(_player, RoomGrid.cell_center(Vector2i(5, 2)), grid, 3)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _run_to(seconds: float) -> void:
	while _intro.time < seconds:
		_intro.advance(TICK)


func test_insertion_ship_starts_beyond_the_wall_off_screen() -> void:
	_run_to(InsertionIntro.FLY_START)
	var away: float = _intro.ship_position().distance_to(_intro.wreck_at)
	assert_float(away).is_greater(300.0)


func test_insertion_ship_reaches_the_wall_at_the_crash() -> void:
	_run_to(InsertionIntro.CRASH_AT)
	assert_vector(_intro.ship_position()).is_equal_approx(_intro.wreck_at, Vector2.ONE)
	assert_bool(_intro.crashed).is_true()


## Owner, 2026-12-29: the wreck lay with its nose back out at space.
func test_insertion_wreck_lies_nose_first_the_way_it_flew() -> void:
	var flew: Vector2 = (_intro.wreck_at - _intro.fly_from).normalized()
	assert_float(_intro.nose().dot(flew)).is_greater(0.9)
	assert_float(_intro.nose().dot((_intro.start - _intro.wreck_at).normalized())).is_greater(0.99)


func test_insertion_crash_plays_its_cue_once() -> void:
	_run_to(InsertionIntro.HOLD_SECONDS + 0.5)
	assert_int(_cues.count(&"insertion_crash")).is_equal(1)


func test_insertion_no_crash_before_the_ship_arrives() -> void:
	_run_to(InsertionIntro.CRASH_AT - 0.1)
	assert_bool(_intro.crashed).is_false()
	assert_array(_cues).not_contains([&"insertion_crash"])


func test_insertion_character_hidden_until_the_jump() -> void:
	_run_to(InsertionIntro.JUMP_START - 0.05)
	assert_float(_player.modulate.a).is_equal(0.0)
	assert_vector(_player.position).is_equal(_intro.wreck_at)


func test_insertion_character_jumps_out_after_the_crash() -> void:
	_run_to(InsertionIntro.JUMP_START + 0.1)
	assert_float(_player.modulate.a).is_equal(1.0)
	assert_bool(_intro.holding()).is_true()


func test_insertion_lands_at_the_start_with_its_cue() -> void:
	_run_to(InsertionIntro.HOLD_SECONDS)
	assert_bool(_intro.holding()).is_false()
	assert_vector(_player.position).is_equal(_intro.start)
	_run_to(InsertionIntro.HOLD_SECONDS + 0.5)
	assert_int(_cues.count(&"insertion_land")).is_equal(1)


func test_insertion_fade_clears_before_the_crash() -> void:
	_run_to(InsertionIntro.FADE_SECONDS)
	assert_float(_intro.fade_alpha()).is_equal(0.0)
	assert_bool(InsertionIntro.FADE_SECONDS < InsertionIntro.CRASH_AT).is_true()


## Owner playtest (Draft 36): the dock landing is over in well under a second.
func test_insertion_is_over_in_under_a_second() -> void:
	assert_float(InsertionIntro.HOLD_SECONDS).is_less(0.75)
	assert_float(InsertionIntro.CRASH_AT + InsertionIntro.DEBRIS_SECONDS).is_less_equal(
		InsertionIntro.HOLD_SECONDS
	)
