extends GdUnitTestSuite


func _cue(id: String, max_voices: int, min_interval: float) -> CueDef:
	return CueDef.from_dict(
		id,
		{
			"stream": "res://x.wav",
			"volume_db": 0.0,
			"max_voices": max_voices,
			"min_interval": min_interval,
		},
	)


func test_allow_first_play_is_allowed() -> void:
	assert_bool(CueThrottle.new().allow(_cue("a", 2, 0.1), 1.0, 0)).is_true()


func test_allow_within_min_interval_is_blocked() -> void:
	var throttle := CueThrottle.new()
	throttle.allow(_cue("a", 2, 0.1), 1.0, 0)
	assert_bool(throttle.allow(_cue("a", 2, 0.1), 1.05, 0)).is_false()
	assert_bool(throttle.allow(_cue("a", 2, 0.1), 1.11, 0)).is_true()


func test_allow_at_max_voices_is_blocked() -> void:
	assert_bool(CueThrottle.new().allow(_cue("a", 2, 0.0), 1.0, 2)).is_false()


func test_allow_different_cues_do_not_block_each_other() -> void:
	var throttle := CueThrottle.new()
	throttle.allow(_cue("a", 2, 1.0), 1.0, 0)
	assert_bool(throttle.allow(_cue("b", 2, 1.0), 1.0, 0)).is_true()


func test_allow_stealing_cue_plays_with_every_voice_busy() -> void:
	var cue: CueDef = _cue("a", 2, 0.1)
	cue.steal = true
	var throttle := CueThrottle.new()
	assert_bool(throttle.allow(cue, 1.0, 2)).is_true()
	assert_bool(throttle.allow(cue, 1.05, 2)).is_false()
