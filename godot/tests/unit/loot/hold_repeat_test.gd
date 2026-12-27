extends GdUnitTestSuite
## Hold to do it again (vending machines and the shops). Its timing is covered
## through Vending; here, starting over.


func test_hold_repeat_first_tick_acts_and_the_next_waits_for_the_delay() -> void:
	var repeat := HoldRepeat.new()
	assert_bool(repeat.step(true, 0.0, 0.4, 0.15)).is_true()
	assert_bool(repeat.step(true, 0.3, 0.4, 0.15)).is_false()
	assert_bool(repeat.step(true, 0.1, 0.4, 0.15)).is_true()


func test_hold_repeat_let_go_starts_over() -> void:
	var repeat := HoldRepeat.new()
	repeat.step(true, 0.0, 0.4, 0.15)
	assert_bool(repeat.step(false, 0.1, 0.4, 0.15)).is_false()
	assert_bool(repeat.step(true, 0.0, 0.4, 0.15)).is_true()
