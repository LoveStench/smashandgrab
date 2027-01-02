extends GdUnitTestSuite
## The Seeder and its seeds (Draft 110).

const TICK := 1.0 / 60.0
const AT := Vector2(400, 400)
const PLAYER := Vector2(400, 620)

var _def: EnemyDef
var _grid: RoomGrid
var _swarm: SwarmSim
var _seeds: SeedBehaviour
var _types: Dictionary[String, int] = { }


func before_test() -> void:
	_def = GameData.enemy("seeder")
	_grid = TestDefs.open_grid(26, 26)
	_swarm = SwarmSim.new(_def, 60, _grid.size_pixels())
	_types = { "seeder": 0, "swarmer": _swarm.add_type(GameData.enemy("swarmer")) }
	_seeds = SeedBehaviour.new()


func _run(seconds: float) -> void:
	for k: int in ceili(seconds / TICK):
		_seeds.step(_swarm, _grid, TICK, PLAYER, _types)


## Steps until it throws.
func _throw() -> void:
	for k: int in 1200:
		_seeds.step(_swarm, _grid, TICK, PLAYER, _types)
		if not _seeds.throws.is_empty():
			return


func test_seeder_swells_before_it_throws() -> void:
	_swarm.spawn(AT, 0, true)
	_throw()
	assert_int(_seeds.swells.size()).is_equal(1)
	assert_int(_seeds.throws.size()).is_equal(1)


func test_seeder_throws_twelve_in_a_ring_round_itself() -> void:
	_swarm.spawn(AT, 0, true)
	_throw()
	assert_int(_def.seeds).is_equal(12)
	assert_int(_seeds.count()).is_between(10, 12)
	for at: Vector2 in _seeds.spots:
		assert_float(at.distance_to(AT)).is_between(_def.seed_ring * 0.5, _def.seed_ring + 24.0)


func test_seeder_asleep_throws_nothing() -> void:
	_swarm.spawn(AT, 0, false)
	_run(3.0)
	assert_int(_seeds.count()).is_equal(0)


func test_seeder_with_no_room_for_more_creatures_waits() -> void:
	_seeds.room = _def.seeds - 1
	_swarm.spawn(AT, 0, true)
	_run(6.0)
	assert_int(_seeds.throws.size()).is_equal(0)


func test_seeds_open_into_awake_creatures_and_leave_plants() -> void:
	_seeds.plants = RaidPlants.new(GameData.plants(), [], 1)
	_swarm.spawn(AT, 0, true)
	_throw()
	var seeds: int = _seeds.count()
	_run(_def.seed_grow + 1.0)
	assert_int(_seeds.hatched.size()).is_equal(seeds)
	assert_int(_swarm.count).is_equal(1 + seeds)
	assert_int(_swarm.awake[1]).is_equal(1)
	assert_int(_seeds.plants.count()).is_equal(seeds)


func test_seeds_thrown_at_a_wall_do_not_go_through_it() -> void:
	_swarm.spawn(Vector2(48, 48), 0, true)
	_throw()
	for at: Vector2 in _seeds.spots:
		assert_bool(_grid.is_solid(RoomGrid.world_to_cell(at))).is_false()


func test_seed_in_the_air_cannot_be_hit() -> void:
	_swarm.spawn(AT, 0, true)
	_throw()
	var at: Vector2 = _seeds.spots[0]
	assert_bool(_seeds.hit(RoomGrid.world_to_cell(at), at, 999.0)).is_false()


func test_seed_on_the_floor_is_shot_before_it_opens() -> void:
	_swarm.spawn(AT, 0, true)
	_throw()
	_run(1.0)
	var seeds: int = _seeds.count()
	var at: Vector2 = _seeds.spots[0]
	assert_bool(_seeds.hit(RoomGrid.world_to_cell(at), at, _def.seed_health * 0.5)).is_true()
	assert_int(_seeds.count()).is_equal(seeds)
	_seeds.hit(RoomGrid.world_to_cell(at), at, _def.seed_health)
	assert_int(_seeds.count()).is_equal(seeds - 1)
	assert_int(_seeds.popped.size()).is_equal(1)


func test_seeds_a_blast_clears_the_ring() -> void:
	_swarm.spawn(AT, 0, true)
	_throw()
	_run(1.0)
	_seeds.crush(AT, 400.0)
	assert_int(_seeds.count()).is_equal(0)


func test_seeds_look_further_grown_as_they_near_opening() -> void:
	assert_int(SeedsView.stage_of(0.0)).is_equal(0)
	assert_int(SeedsView.stage_of(0.99)).is_equal(SeedsView.STAGES - 1)
