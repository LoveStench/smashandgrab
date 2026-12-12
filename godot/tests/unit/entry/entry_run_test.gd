extends GdUnitTestSuite
## EntryRun (Stage 6, DESIGN §3, Draft 34): the shmup's rules end to end
## without a scene: waves arrive, shots and the laser kill, carriers drop
## power-ups that become buffs, defence pulses clear bullets, a hit with no
## pulses loses the newest buff, and the clock ends it.

const TICK := 1.0 / 60.0


func _foe(id: String, health: float, chance: float = 0.0) -> EntryFoeDef:
	var def := EntryFoeDef.new()
	def.id = id
	def.health = health
	def.radius = 12.0
	def.speed = 40.0
	def.power_up_chance = chance
	return def


func _buff(id: String, stat: String, amount: float) -> BuffDef:
	var def := BuffDef.new()
	def.id = id
	def.short = id.to_upper()
	def.stat = stat
	def.amount = amount
	return def


func _run(waves: Array, threat: int = 0, seed_value: int = 1) -> EntryRun:
	var def := EntryDef.new()
	def.shmup_seconds = 5.0
	var foes: Array[EntryFoeDef] = [_foe("weak", 6.0), _foe("tough", 10000.0)]
	var buffs: Array[BuffDef] = [_buff("dmg", "damage", 0.1)]
	return EntryRun.new(
		def,
		foes,
		EntryWaves.from_dict({ "waves": waves }),
		buffs,
		threat,
		seed_value,
	)


func _wave(foe: String, at: float, x: float = 0.5, carriers: int = 0) -> Dictionary:
	return { "at": at, "foe": foe, "count": 1, "x": x, "path": "dive", "carriers": carriers }


func _steps(run: EntryRun, n: int, spread: bool = false, laser: bool = false) -> Array[StringName]:
	var seen: Array[StringName] = []
	for k: int in n:
		run.step(TICK, Vector2.ZERO, spread, laser)
		seen.append_array(run.events)
	return seen


func test_entry_run_waves_arrive_on_time() -> void:
	var run: EntryRun = _run([_wave("weak", 0.5)])
	_steps(run, 20)
	assert_int(run.foes.count).is_equal(0)
	_steps(run, 15)
	assert_int(run.foes.count).is_equal(1)


func test_entry_run_spread_kills_a_foe_above_the_ship() -> void:
	var run: EntryRun = _run([_wave("weak", 0.0)])
	var seen: Array[StringName] = _steps(run, 120, true)
	assert_int(run.kills).is_equal(1)
	assert_array(seen).contains([&"entry_spread", &"entry_foe_pop"])


func test_entry_run_laser_damages_the_foe_above() -> void:
	var run: EntryRun = _run([_wave("tough", 0.0)])
	_steps(run, 30, false, true)
	assert_float(run.foes.health[0]).is_less(10000.0)
	assert_float(run.laser_end_y).is_equal(run.foes.positions[0].y)


func test_entry_run_laser_off_when_not_held() -> void:
	var run: EntryRun = _run([])
	_steps(run, 2, true)
	assert_float(run.laser_end_y).is_equal(-1.0)


func test_entry_run_carrier_drops_a_power_up_that_becomes_a_buff() -> void:
	var run: EntryRun = _run([_wave("weak", 0.0, 0.5, 1)])
	var seen: Array[StringName] = _steps(run, 240, true)
	assert_array(seen).contains([&"power_up"])
	assert_float(run.buffs.total("damage")).is_equal_approx(0.1, 0.0001)


func test_entry_run_non_carrier_with_no_chance_drops_nothing() -> void:
	var run: EntryRun = _run([_wave("weak", 0.0)])
	_steps(run, 240, true)
	assert_int(run.kills).is_equal(1)
	assert_bool(run.buffs.is_empty()).is_true()


func test_entry_run_bullet_on_the_core_sets_off_a_pulse_and_clears() -> void:
	var run: EntryRun = _run([])
	run.bullets.spawn(run.ship.position, Vector2.ZERO)
	run.bullets.spawn(Vector2(10, 10), Vector2.ZERO)
	var seen: Array[StringName] = _steps(run, 1)
	assert_array(seen).contains([&"defence_pulse"])
	assert_int(run.ship.pulses).is_equal(2)
	assert_int(run.bullets.count).is_equal(0)


func test_entry_run_hit_with_no_pulses_loses_the_newest_buff() -> void:
	var run: EntryRun = _run([])
	run.buffs.add("dmg")
	run.buffs.add("dmg")
	run.ship.pulses = 0
	run.bullets.spawn(run.ship.position, Vector2.ZERO)
	var seen: Array[StringName] = _steps(run, 1)
	assert_array(seen).contains([&"buff_lost"])
	assert_int(run.buffs.stack_count()).is_equal(1)


func test_entry_run_hit_with_nothing_left_still_flies_on() -> void:
	var run: EntryRun = _run([])
	run.ship.pulses = 0
	run.bullets.spawn(run.ship.position, Vector2.ZERO)
	var seen: Array[StringName] = _steps(run, 1)
	assert_array(seen).contains([&"ship_hit"])
	assert_bool(run.finished).is_false()


func test_entry_run_foe_body_on_the_ship_is_a_hit() -> void:
	var run: EntryRun = _run([_wave("tough", 0.0)])
	_steps(run, 1)
	run.foes.positions[0] = run.ship.position
	var seen: Array[StringName] = _steps(run, 1)
	assert_array(seen).contains([&"defence_pulse"])


func test_entry_run_ends_completed_when_the_clock_runs_out() -> void:
	var run: EntryRun = _run([])
	_steps(run, 5 * 60 + 2)
	assert_bool(run.finished).is_true()
	assert_bool(run.completed).is_true()


func test_entry_run_skip_ends_with_no_buffs() -> void:
	var run: EntryRun = _run([])
	run.buffs.add("dmg")
	run.skip()
	assert_bool(run.finished).is_true()
	assert_bool(run.completed).is_false()
	assert_bool(run.buffs.is_empty()).is_true()


func test_entry_run_stop_keeps_the_buffs() -> void:
	var run: EntryRun = _run([])
	run.buffs.add("dmg")
	run.stop()
	assert_bool(run.finished).is_true()
	assert_bool(run.completed).is_false()
	assert_int(run.buffs.stack_count()).is_equal(1)


func test_entry_run_finished_run_ignores_steps() -> void:
	var run: EntryRun = _run([_wave("weak", 0.0)])
	run.stop()
	_steps(run, 10)
	assert_int(run.foes.count).is_equal(0)


func test_entry_run_threat_adds_foes() -> void:
	var waves: Array = [{ "at": 0.0, "foe": "weak", "count": 4, "x": 0.5, "path": "dive" }]
	assert_int(_run(waves, 100).spawns_left()).is_equal(11)
	assert_int(_run(waves, 45).spawns_left()).is_equal(6)
	assert_int(_run(waves, 0).spawns_left()).is_equal(4)


func test_entry_run_same_seed_same_entry() -> void:
	var waves: Array = [
		{ "at": 0.0, "foe": "weak", "count": 6, "x": 0.5, "path": "sweep", "spacing": 0.2 }
	]
	var a: EntryRun = _run(waves, 30, 9)
	var b: EntryRun = _run(waves, 30, 9)
	_steps(a, 90, true)
	_steps(b, 90, true)
	assert_int(a.kills).is_equal(b.kills)
	assert_int(a.foes.count).is_equal(b.foes.count)
	for k: int in a.foes.count:
		assert_vector(a.foes.positions[k]).is_equal(b.foes.positions[k])


## Owner playtest (Draft 35): when the clock runs out, a closing blast
## bursts every foe still on screen, and they drop nothing.
func test_entry_run_end_bursts_the_foes_left_on_screen() -> void:
	var run: EntryRun = _run([_wave("tough", 4.0, 0.2), _wave("tough", 4.0, 0.8)])
	_steps(run, 5 * 60 + 2)
	assert_int(run.foes.count).is_equal(0)
	assert_int(run.cleared).is_equal(2)


func test_entry_run_end_blast_drops_no_power_ups() -> void:
	var run: EntryRun = _run([_wave("tough", 4.0, 0.5, 1)])
	_steps(run, 5 * 60 + 2)
	assert_int(run.power_ups.count()).is_equal(0)
	assert_int(run.kills).is_equal(0)


func test_entry_run_end_blast_plays_the_pulse_and_pops() -> void:
	var run: EntryRun = _run([_wave("tough", 4.0)])
	var seen: Array[StringName] = _steps(run, 5 * 60 + 2)
	assert_array(seen).contains([&"defence_pulse", &"entry_foe_pop"])


func test_entry_run_end_with_an_empty_screen_has_no_blast() -> void:
	var run: EntryRun = _run([])
	var seen: Array[StringName] = _steps(run, 5 * 60 + 2)
	assert_array(seen).not_contains([&"defence_pulse"])
	assert_int(run.cleared).is_equal(0)


func test_entry_run_end_blast_keeps_the_pulses() -> void:
	var run: EntryRun = _run([_wave("tough", 4.0)])
	_steps(run, 5 * 60 + 2)
	assert_int(run.ship.pulses).is_equal(run.def.pulses)
