extends GdUnitTestSuite
## Guns in the audio pool: no shot goes silent, and held fire loops.

const POOL := preload("res://scripts/audio/audio_pool.gd")


func _pool() -> Node2D:
	var pool: Node2D = auto_free(POOL.new())
	add_child(pool)
	pool.set_process(false) # The test moves the clock.
	return pool


func _fire(pool: Node2D, id: StringName, shots: int, gap: float) -> void:
	for _k: int in shots:
		CueBus.play(id, Vector2.ZERO)
		pool._process(gap)


func test_audio_pool_minigun_held_plays_its_loop_then_its_tail() -> void:
	var pool: Node2D = _pool()
	var cue: CueDef = pool._cues["minigun_shot"]
	_fire(pool, &"minigun_shot", 4, 0.03)
	assert_bool(pool._held[cue.loop].playing).is_true()
	assert_bool(pool._held.has(cue.tail)).is_false()
	pool._process(0.2)
	assert_bool(pool._held[cue.loop].playing).is_false()
	assert_bool(pool._held[cue.tail].playing).is_true()


func test_audio_pool_every_shot_of_a_busy_gun_sounds() -> void:
	var pool: Node2D = _pool()
	var heard: Array[StringName] = []
	pool.sound_started.connect(
		func(id: StringName) -> void:
			heard.append(id),
	)
	_fire(pool, &"shotgun_shot", 20, 0.11)
	assert_int(heard.size()).is_equal(20)
	assert_int(pool._voices["shotgun_shot"].size()) \
			.is_less_equal(pool._cues["shotgun_shot"].max_voices)


func test_audio_pool_arc_coil_is_only_heard_close_by() -> void:
	var pool: Node2D = _pool()
	CueBus.play(&"coil_charge", Vector2.ZERO)
	assert_float(pool._voices["coil_charge"][0].max_distance).is_equal(260.0)
