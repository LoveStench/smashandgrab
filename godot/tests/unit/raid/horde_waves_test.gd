extends GdUnitTestSuite

const VIEW := Rect2i(22, 15, 17, 11)

var _grid: RoomGrid
var _field: FlowField
var _swarm: SwarmSim


func before_test() -> void:
	_grid = TestDefs.open_grid(60, 40)
	_field = FlowField.new(_grid, false, Vector2i(60, 40))
	_field.build(Vector2i(30, 20))
	_swarm = SwarmSim.new(TestDefs.enemy(), 640, _grid.size_pixels())
	_swarm.gait = SwarmGait.new(640, 1)


func _run_at(threat: float) -> RaidRun:
	var pods: Array[Vector2] = [Vector2(-5000, -5000)]
	var run := RaidRun.new(RaidDef.new(), pods, 1)
	run.threat.add(threat)
	return run


func _waves() -> HordeWaves:
	return HordeWaves.new(GameData.waves(), 4)


## Runs for `seconds`, spawning what is due; returns how many came.
func _play(waves: HordeWaves, run: RaidRun, seconds: float) -> int:
	var came: int = 0
	for k: int in roundi(seconds * 10.0):
		waves.tick(0.1, run, _swarm, _grid, _field, VIEW)
		for at: Vector2 in waves.due:
			var i: int = _swarm.spawn(at if at != Vector2.INF else Vector2(64, 64))
			_swarm.gait.enlist(i, waves.shape)
			came += 1
	return came


func test_horde_waves_rank_c_leaves_the_stream_alone() -> void:
	var run: RaidRun = _run_at(20.0)
	assert_int(_play(_waves(), run, 20.0)).is_equal(0)
	assert_float(run.stream_share).is_equal(1.0)


func test_horde_waves_rank_b_warns_before_anyone_comes() -> void:
	var waves: HordeWaves = _waves()
	var run: RaidRun = _run_at(40.0)
	assert_int(_play(waves, run, 0.9)).is_equal(0)
	assert_int(waves.warned.size()).is_greater(0)
	assert_int(_play(waves, run, 6.0)).is_greater_equal(waves.def.smallest)
	assert_float(run.stream_share).is_less(1.0)


func test_horde_waves_breath_holds_threat() -> void:
	var waves: HordeWaves = _waves()
	var run: RaidRun = _run_at(100.0)
	_play(waves, run, 9.8)
	assert_bool(run.threat.held).is_true()
	run.threat.tick(60.0)
	assert_float(run.threat.value).is_equal(100.0)


func test_horde_waves_pod_ends_waves_and_breaths() -> void:
	var waves: HordeWaves = _waves()
	var run: RaidRun = _run_at(100.0)
	_play(waves, run, 9.8)
	run.start_pod(0)
	assert_int(_play(waves, run, 10.0)).is_equal(0)
	assert_bool(run.threat.held).is_false()


func test_horde_waves_full_screen_of_enemies_calls_no_wave() -> void:
	var run: RaidRun = _run_at(40.0)
	for k: int in 200:
		_swarm.spawn(Vector2(64, 64))
	var waves: HordeWaves = _waves()
	_play(waves, run, 5.0)
	assert_int(waves.clock.phase).is_equal(WaveClock.Phase.IDLE)


func test_horde_waves_dead_end_only_gets_shapes_that_fit() -> void:
	var waves: HordeWaves = _waves()
	for k: int in 40:
		assert_int(waves.roll_shape(1, true).needs_ways).is_equal(1)
	assert_object(waves.roll_shape(0, false)).is_null()


func test_horde_waves_flock_turns_small_kinds_and_keeps_tough_ones() -> void:
	var waves: HordeWaves = _waves()
	waves.shape = waves.def.shape("flock")
	assert_str(waves.kind_for(GameData.enemy("swarmer"))).is_equal("drifter")
	assert_str(waves.kind_for(GameData.enemy("brute"))).is_equal("brute")


func test_wave_def_cross_check_finds_bad_shapes() -> void:
	var data: Dictionary = {
		"size_low": 2.0,
		"size_high": 1.0,
		"shapes": { "ring": { "uses": "all_but_one", "needs_ways": 1, "small_kind": "ghost" } },
	}
	var problems: String = "\n".join(WaveDef.cross_check(data, ["swarmer"]))
	assert_str(problems).contains("size_high is below size_low")
	assert_str(problems).contains("needs_ways must be at least 3")
	assert_str(problems).contains("small_kind has no enemy file")


func test_horde_waves_rank_a_calls_up_shooters_off_screen() -> void:
	var waves: HordeWaves = _waves()
	waves.troop = ShooterTroop.new(GameData.patterns(), 2)
	var run: RaidRun = _run_at(80.0)
	_play(waves, run, 2.0)
	assert_bool(waves.troop.is_busy()).is_true()
	var spots: PackedVector2Array = waves.troop_spots(run, _grid, _field, VIEW)
	assert_int(spots.size()).is_equal(waves.troop.pattern.group)
	for at: Vector2 in spots:
		assert_bool(VIEW.has_point(RoomGrid.world_to_cell(at))).is_false()


func test_horde_waves_no_breath_while_the_shooters_are_busy() -> void:
	var waves: HordeWaves = _waves()
	waves.troop = ShooterTroop.new(GameData.patterns(), 2)
	_play(waves, _run_at(80.0), 30.0)
	assert_bool(waves.clock.breathing()).is_false()


func test_horde_waves_bodies_on_the_way_count_towards_the_awake_cap() -> void:
	var def: WaveDef = GameData.waves()
	def.breath_seconds = 0.0
	def.least_fight_seconds = 0.0
	def.calm_share = 1.0
	def.wave_seconds = 30.0
	var waves := HordeWaves.new(def, 4)
	var run: RaidRun = _run_at(100.0)
	var cap: int = run.stream_room(0)
	var most: int = 0
	for k: int in 400:
		_play(waves, run, 0.1)
		var due: int = run.spawns_due(0.1, _swarm.awake_count() + waves.coming())
		for each: int in due:
			_swarm.spawn(Vector2(64, 64))
		most = maxi(most, _swarm.awake_count() + waves.coming())
	assert_int(most).is_greater(cap / 2)
	assert_int(most).is_less_equal(cap)


func test_horde_waves_coming_counts_the_shooters_until_they_are_placed() -> void:
	var waves: HordeWaves = _waves()
	assert_int(waves.coming()).is_equal(0)
	waves.troop = ShooterTroop.new(GameData.patterns(), 2)
	var group: int = waves.troop.call_up(3, 4, 100)
	assert_int(group).is_greater(0)
	assert_int(waves.coming()).is_equal(group)
	waves.troop.placed(PackedInt32Array([1]))
	assert_int(waves.coming()).is_equal(0)


## Sends the called waves' bodies; returns how many came in `seconds`.
func _called(waves: HordeWaves, seconds: float) -> int:
	var came: int = 0
	for k: int in roundi(seconds * 10.0):
		waves.tick_called(0.1, _grid, VIEW)
		came += waves.called_due.size()
	return came


func test_horde_waves_called_wave_comes_at_rank_c_after_a_warning() -> void:
	var waves: HordeWaves = _waves()
	waves.call_extra(_run_at(0.0), _swarm, _grid, _field, VIEW)
	assert_int(waves.warned.size()).is_greater(0)
	assert_int(waves.coming()).is_greater_equal(waves.def.smallest)
	assert_int(_called(waves, 0.9)).is_equal(0)
	assert_int(_called(waves, 12.0)).is_greater_equal(waves.def.smallest)


func test_horde_waves_called_wave_leaves_the_beat_alone() -> void:
	var waves: HordeWaves = _waves()
	waves.call_extra(_run_at(0.0), _swarm, _grid, _field, VIEW)
	assert_int(waves.clock.phase).is_equal(WaveClock.Phase.IDLE)
	assert_object(waves.shape).is_null()


func test_horde_waves_called_wave_respects_the_awake_cap() -> void:
	var run: RaidRun = _run_at(0.0)
	var cap: int = run.stream_room(0)
	for k: int in cap - 3:
		_swarm.spawn(Vector2(64, 64))
	var waves: HordeWaves = _waves()
	waves.call_extra(run, _swarm, _grid, _field, VIEW)
	assert_int(waves.coming()).is_equal(3)
	waves.call_extra(run, _swarm, _grid, _field, VIEW)
	assert_int(waves.coming()).is_equal(3)


func test_horde_waves_shield_only_at_rank_s_on_hulks_with_brutes() -> void:
	var shield: WaveShape = GameData.waves().shape("shield")
	assert_bool(shield.fits(1, 3, 70)).is_true()
	assert_bool(shield.fits(1, 2, 100)).is_false()
	assert_bool(shield.fits(1, 3, 50)).is_false()


func test_horde_waves_shield_brutes_come_first_then_spitters() -> void:
	var waves: HordeWaves = _waves()
	var shield: WaveShape = waves.def.shape("shield")
	var came := PackedStringArray()
	for k: int in shield.front + shield.back + 1:
		came.append(waves.next_body(GameData.enemy("swarmer"), shield))
	assert_int(came.count("brute")).is_equal(shield.front)
	assert_int(came.count("spitter")).is_equal(shield.back)
	assert_str(came[0]).is_equal("brute")
	assert_str(came[came.size() - 1]).is_equal("swarmer")


func test_horde_waves_rank_s_throws_two_different_shapes() -> void:
	var waves: HordeWaves = _waves()
	waves.def.double_from_rank = 3
	var doubles: int = 0
	for k: int in 12:
		waves = HordeWaves.new(GameData.waves(), k)
		_play(waves, _run_at(100.0), 0.2)
		if waves.beside != null:
			doubles += 1
			assert_str(waves.beside.id).is_not_equal(waves.shape.id)
	assert_int(doubles).is_greater(6)


func test_horde_waves_rank_a_throws_one_shape_and_no_captain() -> void:
	var waves: HordeWaves = _waves()
	_play(waves, _run_at(70.0), 1.5)
	assert_object(waves.beside).is_null()
	assert_bool(waves.captain_due).is_false()


func test_horde_waves_rank_s_wants_a_captain() -> void:
	var waves: HordeWaves = _waves()
	_play(waves, _run_at(100.0), 1.5)
	assert_bool(waves.captain_due).is_true()


func test_horde_waves_two_shapes_leave_a_way_out() -> void:
	var ways: Array[WaveWay] = []
	for k: int in 3:
		ways.append(WaveWay.new())
	var pair: Array[WaveWay] = [ways[0], ways[1]]
	var other: Array[WaveWay] = [ways[2]]
	assert_array(HordeWaves._ways_beside(pair, other, 3)).is_equal(pair)
	assert_array(HordeWaves._ways_beside(pair, other, 4)).is_equal(other)


func test_horde_waves_rank_s_holds_bodies_back_for_the_bullets() -> void:
	var waves: HordeWaves = _waves()
	waves.troop = ShooterTroop.new(GameData.patterns(), 2)
	_play(waves, _run_at(100.0), 1.5)
	assert_int(waves._late).is_greater(0)
	waves.troop.phase = ShooterTroop.Phase.TELL
	_play(waves, _run_at(100.0), 0.1)
	assert_int(waves._late).is_equal(0)


func test_horde_waves_overlap_of_zero_holds_nobody_back() -> void:
	var waves: HordeWaves = _waves()
	waves.def.overlap_share = 0.0
	waves.troop = ShooterTroop.new(GameData.patterns(), 2)
	_play(waves, _run_at(100.0), 1.5)
	assert_int(waves._late).is_equal(0)


func test_wave_def_cross_check_wants_a_kind_for_a_front() -> void:
	var data: Dictionary = { "shapes": { "ram": { "front": 3, "back_kind": "ghost" } } }
	var problems: String = "\n".join(WaveDef.cross_check(data, ["swarmer"]))
	assert_str(problems).contains("needs both front and front_kind")
	assert_str(problems).contains("back_kind has no enemy file")


## Bug (Draft 98 perf run): the next wave was warned of while the second shape of
## the last one was still coming in, so its bodies had no shape and could not spawn.
func test_horde_waves_bodies_keep_their_shape_when_the_next_wave_is_warned_of() -> void:
	var waves: HordeWaves = _waves()
	var run: RaidRun = _run_at(100.0)
	for k: int in 600:
		if waves._beside.size() > 0 and waves._pour.size() > 0:
			break
		waves.tick(0.1, run, _swarm, _grid, _field, VIEW)
	assert_int(waves._beside.size()).is_greater(0)
	var nowhere: Array[WaveWay] = []
	waves._warn(run, nowhere, _field)
	assert_object(waves.beside).is_null()
	var came: int = 0
	for k: int in 60:
		waves.tick(0.1, run, _swarm, _grid, _field, VIEW)
		came += waves.due.size() + waves.beside_due.size()
		assert_bool(waves.due.is_empty() or waves.due_shape != null).is_true()
		assert_bool(waves.beside_due.is_empty() or waves.beside_due_shape != null).is_true()
	assert_int(came).is_greater(0)


func test_horde_waves_ways_in_are_searched_once_for_one_field_and_screen() -> void:
	var waves: HordeWaves = _waves()
	var run: RaidRun = _run_at(100.0)
	var first: Array[WaveWay] = waves._ways_in(run, _grid, _field, VIEW)
	assert_bool(is_same(waves._ways_in(run, _grid, _field, VIEW), first)).is_true()


func test_horde_waves_ways_in_are_searched_again_when_the_field_or_screen_moves() -> void:
	var waves: HordeWaves = _waves()
	var run: RaidRun = _run_at(100.0)
	var first: Array[WaveWay] = waves._ways_in(run, _grid, _field, VIEW)
	_field.build(Vector2i(31, 20))
	var second: Array[WaveWay] = waves._ways_in(run, _grid, _field, VIEW)
	assert_bool(is_same(second, first)).is_false()
	var moved := Rect2i(VIEW.position + Vector2i.RIGHT, VIEW.size)
	assert_bool(is_same(waves._ways_in(run, _grid, _field, moved), second)).is_false()
