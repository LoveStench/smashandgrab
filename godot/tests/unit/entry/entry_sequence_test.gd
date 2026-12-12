extends GdUnitTestSuite
## EntrySequence (Stage 6, D8): flash, flight, shmup, then the insertion.


func _sequence() -> EntrySequence:
	return EntrySequence.new(EntryDef.new())


func _run_until(sequence: EntrySequence, phase: EntrySequence.Phase, over: bool) -> void:
	for k: int in 600:
		if sequence.phase == phase:
			return
		sequence.advance(1.0 / 60.0, over)


func test_entry_sequence_starts_on_the_flash() -> void:
	assert_int(_sequence().phase).is_equal(EntrySequence.Phase.FLASH)


func test_entry_sequence_flash_then_flight_then_shmup() -> void:
	var sequence: EntrySequence = _sequence()
	sequence.advance(0.4, false)
	assert_int(sequence.phase).is_equal(EntrySequence.Phase.FLIGHT)
	sequence.advance(2.1, false)
	assert_int(sequence.phase).is_equal(EntrySequence.Phase.SHMUP)


func test_entry_sequence_shmup_waits_for_the_run() -> void:
	var sequence: EntrySequence = _sequence()
	_run_until(sequence, EntrySequence.Phase.SHMUP, false)
	sequence.advance(100.0, false)
	assert_int(sequence.phase).is_equal(EntrySequence.Phase.SHMUP)


func test_entry_sequence_insertion_follows_the_shmup() -> void:
	var sequence: EntrySequence = _sequence()
	_run_until(sequence, EntrySequence.Phase.SHMUP, false)
	sequence.advance(0.01, true)
	assert_int(sequence.phase).is_equal(EntrySequence.Phase.WARNING)
	_run_until(sequence, EntrySequence.Phase.DONE, true)
	assert_bool(sequence.is_done()).is_true()


func test_entry_sequence_insertion_takes_under_a_second() -> void:
	var sequence: EntrySequence = _sequence()
	_run_until(sequence, EntrySequence.Phase.SHMUP, false)
	sequence.advance(0.01, true)
	var ticks: int = 0
	while not sequence.is_done() and ticks < 1000:
		sequence.advance(1.0 / 60.0, true)
		ticks += 1
	assert_int(ticks).is_between(55, 60)


func test_entry_sequence_finish_jumps_to_done() -> void:
	var sequence: EntrySequence = _sequence()
	sequence.finish()
	assert_bool(sequence.is_done()).is_true()
	assert_bool(sequence.advance(1.0, true)).is_false()


func test_entry_sequence_progress_runs_zero_to_one() -> void:
	var sequence: EntrySequence = _sequence()
	sequence.advance(sequence.def.flash_seconds * 0.5, false)
	assert_float(sequence.progress()).is_equal_approx(0.5, 0.01)
