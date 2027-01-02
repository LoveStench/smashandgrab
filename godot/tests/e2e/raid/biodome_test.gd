extends GdUnitTestSuite
## The Biodome in the raid (Draft 110): plants, the boom, the Seeder and the vines.

const LEVEL := preload("res://scenes/raid/raid_level.tscn")
const ROWS: Array[String] = [
	"####################",
	"#..................#",
	"#..................#",
	"#..................#",
	"#.....P............#",
	"#..................#",
	"#..................#",
	"#..................#",
	"##########.#########",
	"#..................#",
	"#..................#",
	"####################",
]
## Out of your sight, so what sleeps there stays asleep.
const PLANT := Vector2i(16, 10)
const GATE := Vector2i(10, 8)

var _cues: Array[StringName] = []
var _level: RaidLevel


func before_test() -> void:
	_cues.clear()
	CueBus.cue.connect(_record_cue)


func after_test() -> void:
	CueBus.cue.disconnect(_record_cue)


func _record_cue(id: StringName, _at: Vector2, _direction: Vector2) -> void:
	_cues.append(id)


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _start(prepare: Callable = Callable()) -> void:
	_level = auto_free(LEVEL.instantiate())
	_level.rows_override = PackedStringArray(ROWS)
	_level.plants_override = [PLANT]
	_level.invulnerable = true
	_level.write_run_log = false
	_level.arrivals = false
	_level.restart_on_interact = false
	if prepare.is_valid():
		prepare.call()
	scene_runner(_level)
	await _ticks(2)


func test_plants_burst_when_what_sleeps_in_them_wakes() -> void:
	await _start()
	_level.spawn_enemy(RoomGrid.cell_center(PLANT), "swarmer", false)
	await _ticks(2)
	assert_bool(_level.greenery.plants.has(PLANT)).is_true()
	_level.swarm.wake_alone(0)
	await _ticks(3)
	assert_bool(_level.greenery.plants.has(PLANT)).is_false()
	assert_array(_cues).contains([&"plant_cut"])


func test_plants_rustle_over_a_sleeper() -> void:
	await _start()
	_level.spawn_enemy(RoomGrid.cell_center(PLANT), "swarmer", false)
	_level.greenery.plants._until_rustle = 0.0
	await _ticks(3)
	assert_array(_cues).contains([&"plant_rustle"])


func test_boom_swishes_past_you() -> void:
	await _start(
		func() -> void:
			_level.machine_override = [MachineSite.make(MachineDef.BOOM, Rect2i(9, 4, 1, 1))],
	)
	await _ticks(310)
	assert_array(_cues).contains([&"boom_pass"])


func test_seeder_swells_throws_and_its_seeds_hatch_with_cues() -> void:
	await _start()
	_level.spawn_enemy(RoomGrid.cell_center(Vector2i(14, 4)), "seeder", true)
	var seeds: SeedBehaviour = _level.greenery.seeds
	for k: int in 600:
		await _ticks(1)
		if _cues.has(&"seed_hatch"):
			break
		if seeds.count() > 1 and seeds.grown(0) > 0.1 and not _cues.has(&"seed_pop"):
			_level.greenery.blast(seeds.spots[0], 4.0)
	assert_array(_cues).contains([&"seeder_swell", &"seeder_throw", &"seed_pop", &"seed_hatch"])


func test_first_seed_shuts_the_doorway_and_a_blade_opens_it() -> void:
	await _start(
		func() -> void:
			_level.prize_override = PrizeDef.SEED
			_level.prize_cell_override = Vector2i(10, 4),
	)
	_level.prize.vines = RaidVines.new([GATE], 3, 40.0)
	_level.greenery.vines = _level.prize.vines
	(_level.find_child("Vines", true, false) as VinesView).vines = _level.prize.vines
	_level.player.position = _level.prize.at + Vector2(0, 36)
	assert_bool(_level.take_prize()).is_true()
	await _ticks(3)
	assert_bool(_level.grid.stops_player(GATE)).is_true()
	assert_array(_cues).contains([&"prize_seed"])
	for k: int in 3:
		_level.greenery.slash(RoomGrid.cell_center(GATE + Vector2i.UP), Vector2.DOWN, 40.0, 90.0)
	await _ticks(2)
	assert_bool(_level.grid.stops_player(GATE)).is_false()
	assert_array(_cues).contains([&"vine_cut", &"vine_open"])
