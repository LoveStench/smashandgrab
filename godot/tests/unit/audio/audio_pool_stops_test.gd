extends GdUnitTestSuite
## A cue that names another in `stops` cuts that cue's sound off (Stage 7a:
## letting go of the cannon, or firing it, ends the charge whine).

const POOL := preload("res://scripts/audio/audio_pool.gd")


func _pool() -> Node2D:
	var pool: Node2D = auto_free(POOL.new())
	add_child(pool)
	return pool


func _playing(pool: Node2D, id: String) -> int:
	return pool._active(id)


func test_audio_release_stops_the_charge() -> void:
	var pool: Node2D = _pool()
	CueBus.play(&"cannon_charge", Vector2.ZERO)
	await get_tree().process_frame
	assert_int(_playing(pool, "cannon_charge")).is_equal(1)
	CueBus.play(&"cannon_release", Vector2.ZERO)
	assert_int(_playing(pool, "cannon_charge")).is_equal(0)


func test_audio_fire_stops_the_charge() -> void:
	var pool: Node2D = _pool()
	CueBus.play(&"cannon_charge", Vector2.ZERO)
	await get_tree().process_frame
	CueBus.play(&"cannon_fire", Vector2.ZERO)
	assert_int(_playing(pool, "cannon_charge")).is_equal(0)


func test_audio_other_cues_leave_the_charge_playing() -> void:
	var pool: Node2D = _pool()
	CueBus.play(&"cannon_charge", Vector2.ZERO)
	await get_tree().process_frame
	CueBus.play(&"cannon_hover", Vector2.ZERO)
	assert_int(_playing(pool, "cannon_charge")).is_equal(1)


func test_cue_def_reads_stops() -> void:
	var cues: Dictionary[String, CueDef] = CueDef.load_all()
	assert_array(
		[cues["cannon_release"].stops, cues["cannon_fire"].stops, cues["cannon_hover"].stops]
	).is_equal(["cannon_charge", "cannon_charge", ""])
