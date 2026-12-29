extends GdUnitTestSuite
## A rank S wave's captain in the raid level (Draft 87).

const LEVEL := preload("res://scenes/raid/raid_level.tscn")

var _cues: Array[StringName] = []
var _level: RaidLevel


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)
	_level = auto_free(LEVEL.instantiate())
	_level.invulnerable = true
	_level.write_run_log = false
	_level.place_sleepers = false
	_level.restart_on_interact = false
	scene_runner(_level)
	await _ticks(2)
	_level.run.threat.value = 100.0
	_level.run.threat.lock()
	for k: int in 200:
		await _ticks(1)
		if _level.captain.is_alive():
			break


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func test_captain_comes_with_a_cue_and_a_ring() -> void:
	assert_bool(_level.captain.is_alive()).is_true()
	assert_array(_cues).contains([&"captain_comes"])
	await _ticks(2)
	assert_bool((_level.get_node("CaptainRing") as CanvasItem).visible).is_true()


func test_captain_death_turns_bullets_into_bits_and_lays_a_pick() -> void:
	_level.arrivals = false
	for k: int in 20:
		_level.shots.fire(_level.player.position + Vector2(0, -60), Vector2.LEFT, 1.0, 1.0)
	_level.swarm.damage(_level.swarm.index_of_id(_level.captain.id), 99999.0)
	await _ticks(3)
	assert_array(_cues).contains([&"captain_dies", &"pick_offer"])
	assert_int(_level.shots.count).is_equal(0)
	assert_bool(_level.picks.offer.is_open()).is_true()
	assert_int(_level.log_row_now()["captains"]).is_equal(1)
	await _ticks(60)
	assert_int(_level.loot.haul.bits).is_greater_equal(20 * _level.waves.def.captain_bits)
