extends GdUnitTestSuite
## One raid's rules (Draft 40): threat from kills and containers, the stream,
## the life pod's horde, and the outcome.

const POD := Vector2(500, 500)
const FAR := Vector2(-999, -999)


func _run(overrides: Dictionary = { }) -> RaidRun:
	var def := RaidDef.new()
	def.pod_seconds = 2.0
	def.threat_kill_scale = 1.0
	def.horde_spawn_rate = 8.0
	def.horde_max_rate = 30.0
	def.horde_max_awake = 300
	var pods: Array[Vector2] = [POD]
	return RaidRun.new(def, pods, 1, DifficultyDef.from_dict(overrides))


func _tick(run: RaidRun, seconds: float, at: Vector2 = FAR) -> void:
	for k: int in roundi(seconds * 60.0):
		run.tick(1.0 / 60.0, at)


func test_kill_adds_enemy_threat_weight_and_counts() -> void:
	var run: RaidRun = _run()
	run.on_kill(TestDefs.enemy({ "threat": 3.0 }))
	assert_float(run.threat.value).is_equal(3.0)
	assert_int(run.kills).is_equal(1)


func test_kill_threat_scaled_by_kill_scale() -> void:
	var run: RaidRun = _run()
	run.def.threat_kill_scale = 0.5
	run.on_kill(TestDefs.enemy({ "threat": 3.0 }))
	assert_float(run.threat.value).is_equal(1.5)


func test_kill_threat_zero_scale_adds_nothing() -> void:
	var run: RaidRun = _run()
	run.def.threat_kill_scale = 0.0
	run.on_kill(TestDefs.enemy({ "threat": 3.0 }))
	assert_float(run.threat.value).is_equal(0.0)
	assert_int(run.kills).is_equal(1)


func test_container_broken_adds_its_threat() -> void:
	var run: RaidRun = _run()
	run.on_container_broken()
	assert_float(run.threat.value).is_equal(run.def.threat_per_container)


func test_loot_quality_is_the_rank_plus_the_difficulty() -> void:
	var run: RaidRun = _run({ "loot_bonus": 10.0 })
	assert_float(run.loot_quality()).is_equal(10.0)
	run.threat.add(60.0)
	assert_float(run.loot_quality()).is_equal(60.0)


func test_loot_quality_never_passes_100() -> void:
	var run: RaidRun = _run({ "loot_bonus": 60.0 })
	run.threat.add(100.0)
	assert_float(run.loot_quality()).is_equal(100.0)


func test_stream_sends_more_enemies_at_high_threat() -> void:
	var calm: RaidRun = _run()
	var hot: RaidRun = _run()
	hot.threat.add(100.0)
	var counts := Vector2i.ZERO
	for k: int in 600:
		counts += Vector2i(calm.spawns_due(0.1, 0), hot.spawns_due(0.1, 0))
	assert_int(counts.x).is_between(34, 37)
	assert_int(counts.y).is_between(298, 301)


func test_stream_rate_is_scaled_by_the_difficulty() -> void:
	var run: RaidRun = _run({ "spawn_scale": 2.0 })
	run.threat.add(100.0)
	assert_int(run.spawns_due(10.0, 0)).is_equal(100)


func test_stream_holds_off_at_its_awake_cap() -> void:
	var run: RaidRun = _run()
	assert_int(run.spawns_due(60.0, 40)).is_equal(0)
	assert_int(run.spawns_due(60.0, 37)).is_equal(3)


func test_stream_holds_off_below_zero_room() -> void:
	assert_int(_run().spawns_due(60.0, 500)).is_equal(0)


func test_start_pod_locks_threat_and_brings_the_horde() -> void:
	var run: RaidRun = _run()
	run.threat.add(62.0)
	assert_bool(run.horde_out()).is_false()
	assert_bool(run.start_pod(0)).is_true()
	assert_bool(run.threat.locked).is_true()
	assert_bool(run.horde_out()).is_true()
	assert_int(run.spawns_due(1.0, 0)).is_greater_equal(8)


## CLAUDE.md loot test: setting off a life pod angers a horde that never stops.
func test_horde_keeps_coming_for_as_long_as_you_stay() -> void:
	var run: RaidRun = _run()
	run.start_pod(0)
	for minute: int in 5:
		_tick(run, 60.0)
		run.oxygen.seconds_left = 100.0
		assert_bool(run.horde_out()).is_true()
		assert_int(run.spawns_due(1.0, 0)).is_greater(0)
	for k: int in 500:
		run.on_kill(TestDefs.enemy({ }))
	assert_bool(run.horde_out()).is_true()
	assert_float(run.threat.value).is_equal(0.0)


func test_horde_fills_only_up_to_its_awake_cap() -> void:
	var run: RaidRun = _run()
	run.start_pod(0)
	assert_int(run.spawns_due(5.0, 300)).is_equal(0)
	assert_int(run.spawns_due(5.0, 297)).is_equal(3)


func test_horde_awake_cap_of_zero_means_no_cap() -> void:
	var run: RaidRun = _run()
	run.def.horde_max_awake = 0
	run.start_pod(0)
	assert_int(run.spawns_due(5.0, 600)).is_greater(3)


func test_start_pod_twice_or_after_the_end_is_refused() -> void:
	var run: RaidRun = _run()
	assert_bool(run.start_pod(0)).is_true()
	assert_bool(run.start_pod(0)).is_false()
	var over: RaidRun = _run()
	over.died("swarm")
	assert_bool(over.start_pod(0)).is_false()


func test_tough_share_is_the_difficultys_and_grows_with_the_horde() -> void:
	var run: RaidRun = _run({ "tough": 0.1 })
	run.def.horde_tough_per_minute = 0.2
	assert_float(run.tough_share()).is_equal_approx(0.1, 0.001)
	run.start_pod(0)
	run.spawns_due(60.0, 0)
	assert_float(run.tough_share()).is_equal_approx(0.3, 0.001)
	run.spawns_due(6000.0, 0)
	assert_float(run.tough_share()).is_equal(RaidRun.MAX_TOUGH)


func test_boarding_a_ready_pod_extracts() -> void:
	var run: RaidRun = _run()
	run.start_pod(0)
	_tick(run, 2.1)
	assert_str(run.outcome).is_empty()
	_tick(run, 1.1, POD)
	assert_str(run.outcome).is_equal("extracted")
	assert_int(run.spawns_due(10.0, 0)).is_equal(0)


func test_standing_by_a_pod_not_set_off_does_nothing() -> void:
	var run: RaidRun = _run()
	_tick(run, 5.0, POD)
	assert_str(run.outcome).is_empty()
	assert_bool(run.threat.locked).is_false()


func test_died_records_cause_once() -> void:
	var run: RaidRun = _run()
	run.died("oxygen")
	run.died("swarm")
	assert_str(run.outcome).is_equal("died")
	assert_str(run.cause).is_equal("oxygen")


func test_agro_scale_widens_while_alarm_sounds() -> void:
	var run: RaidRun = _run()
	assert_float(run.agro_scale()).is_equal(1.0)
	run.start_pod(0)
	assert_float(run.agro_scale()).is_equal(run.def.alarm_agro_scale)


func test_log_row_has_every_column() -> void:
	var row: Dictionary = _run().log_row()
	for column: String in RunLog.COLUMNS:
		assert_bool(row.has(column)).override_failure_message(column).is_true()


func test_tick_after_outcome_deals_no_oxygen_damage() -> void:
	var run: RaidRun = _run()
	run.oxygen.seconds_left = 0.0
	run.died("swarm")
	assert_float(run.tick(1.0, Vector2.ZERO)).is_equal(0.0)


func test_nest_kill_gives_oxygen_and_others_do_not() -> void:
	var run: RaidRun = _run()
	run.oxygen.seconds_left = 50.0
	assert_float(run.on_kill(TestDefs.enemy({ }))).is_equal(0.0)
	assert_float(run.on_kill(GameData.enemy("nest"))).is_equal(GameData.raid().oxygen_per_nest)
	assert_float(run.oxygen.seconds_left).is_equal(60.0)
	assert_int(run.nests).is_equal(1)


func test_oxygen_keeps_running_while_the_pod_gets_ready() -> void:
	var run: RaidRun = _run()
	var before: float = run.oxygen.seconds_left
	run.start_pod(0)
	_tick(run, 1.0)
	assert_float(run.oxygen.seconds_left).is_equal_approx(before - 1.0, 0.01)


func test_crowd_scales_the_stream_and_horde_awake_caps() -> void:
	var run: RaidRun = _run({ "crowd": 0.5 })
	run.threat.add(100.0)
	assert_int(run.spawns_due(600.0, 0)).is_equal(90)
	run.start_pod(0)
	assert_int(run.spawns_due(600.0, 0)).is_equal(150)


func test_crowd_never_passes_the_swarm_budget() -> void:
	var run: RaidRun = _run({ "crowd": 3.0 })
	run.threat.add(100.0)
	assert_int(run.spawns_due(600.0, 0)).is_equal(300)
	run.start_pod(0)
	assert_int(run.spawns_due(600.0, 0)).is_equal(300)


## Draft 45: the event hulk brings its own air.
func test_raid_run_hulk_air_sets_the_tank() -> void:
	var def := RaidDef.new()
	var pods: Array[Vector2] = [POD]
	var run := RaidRun.new(def, pods, 1, null, [], 360.0)
	assert_float(run.oxygen.capacity).is_equal(360.0)


func test_raid_run_no_hulk_air_uses_the_raid_oxygen() -> void:
	var def := RaidDef.new()
	var pods: Array[Vector2] = [POD]
	var run := RaidRun.new(def, pods, 1, null, [], 0.0)
	assert_float(run.oxygen.capacity).is_equal(def.oxygen_seconds)
