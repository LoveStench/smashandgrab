extends GdUnitTestSuite
## EntrySequence (Draft 50): clear of the barrel, flight, warning, rush, impact, done, all
## on the clock; the impact's freeze and the shake curve.

const TICK := 1.0 / 60.0


func _sequence() -> EntrySequence:
	return EntrySequence.new(EntryDef.new())


func _run_until(sequence: EntrySequence, phase: EntrySequence.Phase) -> int:
	for k: int in 1000:
		if sequence.phase == phase:
			return k
		sequence.advance(TICK)
	return -1


func test_entry_sequence_starts_clear_of_the_barrel() -> void:
	assert_int(_sequence().phase).is_equal(EntrySequence.Phase.CLEAR)


func test_entry_sequence_beats_come_in_order() -> void:
	var sequence: EntrySequence = _sequence()
	var seen: Array[int] = [sequence.phase]
	for k: int in 1000:
		if sequence.advance(TICK):
			seen.append(sequence.phase)
	assert_array(seen).is_equal([0, 1, 2, 3, 4, 5])


func test_entry_sequence_needs_no_input_to_finish() -> void:
	var sequence: EntrySequence = _sequence()
	var ticks: int = _run_until(sequence, EntrySequence.Phase.DONE)
	assert_int(ticks).is_greater(0)
	assert_float(ticks * TICK).is_less(EntryDef.new().total_seconds() + 0.2)


func test_entry_sequence_one_change_per_advance() -> void:
	var sequence: EntrySequence = _sequence()
	assert_bool(sequence.advance(100.0)).is_true()
	assert_int(sequence.phase).is_equal(EntrySequence.Phase.FLIGHT)


func test_entry_sequence_done_stays_done() -> void:
	var sequence: EntrySequence = _sequence()
	_run_until(sequence, EntrySequence.Phase.DONE)
	assert_bool(sequence.advance(1.0)).is_false()
	assert_bool(sequence.is_done()).is_true()


func test_entry_sequence_progress_runs_zero_to_one() -> void:
	var sequence: EntrySequence = _sequence()
	_run_until(sequence, EntrySequence.Phase.FLIGHT)
	assert_float(sequence.progress()).is_equal(0.0)
	sequence.advance(sequence.def.flight_seconds / 2.0)
	assert_float(sequence.progress()).is_equal_approx(0.5, 0.0001)


func test_entry_sequence_freezes_only_at_the_start_of_the_impact() -> void:
	var sequence: EntrySequence = _sequence()
	_run_until(sequence, EntrySequence.Phase.IMPACT)
	assert_bool(sequence.frozen()).is_true()
	assert_float(sequence.shake()).is_equal(0.0)
	sequence.advance(sequence.def.freeze_seconds + 0.01)
	assert_bool(sequence.frozen()).is_false()
	assert_float(sequence.shake()).is_greater(sequence.def.rush_shake)


func test_entry_sequence_shake_builds_through_the_flight() -> void:
	var sequence: EntrySequence = _sequence()
	_run_until(sequence, EntrySequence.Phase.FLIGHT)
	var early: float = sequence.shake()
	sequence.advance(sequence.def.flight_seconds * 0.9)
	assert_float(sequence.shake()).is_greater(early)


## Draft 90: one move from the cannon to the hull, with no jump between beats.
func test_entry_sequence_approach_never_jumps_or_stops() -> void:
	var sequence: EntrySequence = _sequence()
	_run_until(sequence, EntrySequence.Phase.FLIGHT)
	var last: float = sequence.approach()
	assert_float(last).is_equal(0.0)
	while sequence.phase < EntrySequence.Phase.IMPACT:
		var changed: bool = sequence.advance(TICK)
		var step: float = sequence.approach() - last
		assert_float(step).is_less(0.03)
		# The time left over at a change of beat is dropped, so that tick may stand.
		assert_float(step).is_greater(-0.0001 if changed else 0.0)
		last = sequence.approach()
	assert_float(last).is_equal(1.0)


func test_entry_sequence_approach_is_none_at_the_start() -> void:
	assert_float(_sequence().approach()).is_equal(0.0)


## Draft 91: the burn runs from the overdrive to the hull.
func test_entry_sequence_boost_starts_with_the_overdrive_and_ends_at_the_hit() -> void:
	var sequence: EntrySequence = _sequence()
	_run_until(sequence, EntrySequence.Phase.FLIGHT)
	sequence.advance(sequence.def.flight_seconds * 0.9)
	assert_float(sequence.boost()).is_equal(0.0)
	_run_until(sequence, EntrySequence.Phase.RUSH)
	assert_float(sequence.boost()).is_between(0.4, 0.9)
	_run_until(sequence, EntrySequence.Phase.IMPACT)
	assert_float(sequence.boost()).is_equal(1.0)


func test_entry_sequence_afterburners_kick_the_view() -> void:
	var sequence: EntrySequence = _sequence()
	_run_until(sequence, EntrySequence.Phase.WARNING)
	assert_float(sequence.shake()).is_equal_approx(sequence.def.burn_shake, 0.001)
	sequence.advance(EntrySequence.KICK_SECONDS + 0.01)
	assert_float(sequence.shake()).is_less(sequence.def.rush_shake)


func test_entry_sequence_no_shake_at_the_start() -> void:
	assert_float(_sequence().shake()).is_equal(0.0)
