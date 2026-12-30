extends GdUnitTestSuite
## Held fire: loops while the trigger is down, a tail once it is let go.


func _cue(loop: String, hold: float = 0.1) -> CueDef:
	var cue := CueDef.new()
	cue.id = "gun"
	cue.loop = loop
	cue.tail = "tail"
	cue.hold = hold
	return cue


func test_cue_sustain_without_hold_is_a_plain_shot() -> void:
	var sustain := CueSustain.new()
	var cue: CueDef = _cue("", 0.0)
	assert_bool(sustain.shot(cue, 1.0)).is_false()
	assert_array(sustain.ended(9.0)).is_empty()


func test_cue_sustain_second_quick_shot_starts_the_loop() -> void:
	var sustain := CueSustain.new()
	var cue: CueDef = _cue("loop")
	assert_bool(sustain.shot(cue, 1.0)).is_false()
	assert_bool(sustain.shot(cue, 1.03)).is_true()


func test_cue_sustain_slow_shots_do_not_loop_or_leave_a_tail() -> void:
	var sustain := CueSustain.new()
	var cue: CueDef = _cue("loop")
	sustain.shot(cue, 1.0)
	assert_array(sustain.ended(1.15)).is_empty()
	assert_bool(sustain.shot(cue, 1.17)).is_false()


func test_cue_sustain_letting_go_ends_the_burst_once() -> void:
	var sustain := CueSustain.new()
	var cue: CueDef = _cue("loop")
	sustain.shot(cue, 1.0)
	sustain.shot(cue, 1.03)
	assert_array(sustain.ended(1.1)).is_empty()
	assert_array(sustain.ended(1.2)).is_equal([cue])
	assert_array(sustain.ended(1.3)).is_empty()


func test_cue_sustain_single_shot_of_a_gun_with_no_loop_rings_out() -> void:
	var sustain := CueSustain.new()
	var cue: CueDef = _cue("")
	assert_bool(sustain.shot(cue, 1.0)).is_false()
	assert_array(sustain.ended(1.2)).is_equal([cue])
