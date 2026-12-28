extends GdUnitTestSuite
## Pick one of three in the raid level (Draft 68).

const LEVEL := preload("res://scenes/raid/raid_level.tscn")

var _cues: Array[StringName] = []
var _level: RaidLevel


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)
	_level = auto_free(LEVEL.instantiate())
	_level.invulnerable = true
	_level.write_run_log = false
	_level.arrivals = false
	_level.place_sleepers = false
	_level.restart_on_interact = false
	scene_runner(_level)
	await _ticks(2)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func test_picks_third_breath_lays_out_three() -> void:
	var picks: RaidPicks = _level.picks
	assert_bool(picks.on_breath(_level.player.position, _level.grid)).is_false()
	assert_bool(picks.on_breath(_level.player.position, _level.grid)).is_false()
	assert_bool(picks.on_breath(_level.player.position, _level.grid)).is_true()
	assert_int(picks.offer.picks.size()).is_equal(3)
	assert_array(_cues).contains([&"pick_offer"])


func test_picks_stepping_on_one_takes_it_and_shows_it() -> void:
	var picks: RaidPicks = _level.picks
	picks.lay(_level.player.position, _level.grid)
	var wanted: PickDef = picks.offer.picks[0]
	await _ticks(60)
	_level.player.position = picks.offer.positions[0]
	await _ticks(2)
	assert_int(picks.held.held(wanted.id)).is_equal(1)
	assert_bool(picks.offer.is_open()).is_false()
	assert_str(_level.hud().picks_text()).contains(wanted.name)
	assert_array(_cues).contains([&"pick_take"])


func test_picks_run_log_names_them() -> void:
	_level.picks.held.add("live_wire")
	_level.run.died("swarm")
	await _ticks(3)
	assert_str(_level.log_row_now()["picks"]).is_equal("LIVE WIRE")
