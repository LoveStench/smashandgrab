extends GdUnitTestSuite
## The style rank (DESIGN §5, Draft 37): chains, ranks and what they pay.

var _style: StyleMeter


func before_test() -> void:
	_style = StyleMeter.new(RaidDef.new())


func _kill(times: int) -> void:
	for k: int in times:
		_style.on_kill()


func test_style_starts_with_no_rank_and_no_bonus() -> void:
	assert_int(_style.rank()).is_equal(StyleMeter.NONE)
	assert_float(_style.scale()).is_equal(1.0)
	assert_float(_style.time_fraction()).is_equal(0.0)


@warning_ignore("unused_parameter")
func test_style_chain_length_sets_rank_and_scale(
	kills: int,
	letter: String,
	scale: float,
	test_parameters := [
		[2, "", 1.0],
		[3, "C", 1.0],
		[9, "C", 1.0],
		[10, "B", 1.5],
		[25, "A", 2.0],
		[49, "A", 2.0],
		[50, "S", 3.0],
		[500, "S", 3.0],
	],
) -> void:
	_kill(kills)
	assert_str(_style.letter_for(_style.kills)).is_equal(letter)
	assert_float(_style.scale()).is_equal(scale)


func test_style_chain_breaks_after_its_time_and_keeps_the_best() -> void:
	_kill(12)
	_style.tick(2.9)
	assert_int(_style.kills).is_equal(12)
	_style.tick(0.2)
	assert_int(_style.kills).is_equal(0)
	assert_float(_style.scale()).is_equal(1.0)
	assert_int(_style.best).is_equal(12)


func test_style_kill_refills_the_chain_time() -> void:
	_kill(1)
	_style.tick(2.0)
	_kill(1)
	assert_float(_style.time_fraction()).is_equal(1.0)
	_style.tick(2.0)
	assert_int(_style.kills).is_equal(2)


func test_style_flags_each_rank_up_once() -> void:
	_kill(9)
	assert_int(_style.just_reached).is_equal(StyleMeter.NONE)
	_kill(1)
	assert_int(_style.just_reached).is_equal(1)
	_style.just_reached = StyleMeter.NONE
	_kill(5)
	assert_int(_style.just_reached).is_equal(StyleMeter.NONE)


func test_style_threat_takes_half_the_bonus() -> void:
	assert_float(_style.threat_scale()).is_equal(1.0)
	_kill(50)
	assert_float(_style.scale()).is_equal(3.0)
	assert_float(_style.threat_scale()).is_equal(2.0)
