extends GdUnitTestSuite
## The Biodome's tall plants (Draft 110), without a scene.

const CELL := Vector2i(5, 5)

var _def: PlantsDef
var _swarm: SwarmSim


func before_test() -> void:
	_def = GameData.plants()
	_swarm = SwarmSim.new(GameData.enemy("swarmer"), 20, Vector2(640, 640))


func _plants(cells: Array[Vector2i]) -> RaidPlants:
	return RaidPlants.new(_def, cells, 7)


func _at(cell: Vector2i) -> Vector2:
	return RoomGrid.cell_center(cell)


func test_plants_take_damage_before_they_are_cut() -> void:
	var plants: RaidPlants = _plants([CELL])
	assert_bool(plants.hurt(CELL, _def.health - 1.0)).is_false()
	assert_bool(plants.has(CELL)).is_true()
	assert_bool(plants.hurt(CELL, 1.0)).is_true()
	assert_bool(plants.has(CELL)).is_false()


func test_plants_cut_leave_a_stub_and_say_where() -> void:
	var plants: RaidPlants = _plants([CELL])
	plants.hurt(CELL, INF)
	assert_array(plants.stubs()).contains_exactly([CELL])
	assert_array(plants.cut).contains_exactly([CELL])
	assert_int(plants.burst_at.size()).is_equal(1)


func test_plants_hurt_where_none_stand_does_nothing() -> void:
	var plants: RaidPlants = _plants([CELL])
	assert_bool(plants.hurt(CELL + Vector2i.RIGHT, INF)).is_false()
	assert_int(plants.count()).is_equal(1)


func test_plants_circle_cuts_only_what_it_touches() -> void:
	var far: Vector2i = CELL + Vector2i(3, 0)
	var plants: RaidPlants = _plants([CELL, CELL + Vector2i.RIGHT, far])
	plants.cut_circle(_at(CELL), 20.0)
	assert_array(plants.cells()).contains_exactly([far])


func test_plants_slash_cuts_ahead_and_not_behind() -> void:
	var ahead: Vector2i = CELL + Vector2i.RIGHT
	var behind: Vector2i = CELL + Vector2i.LEFT
	var plants: RaidPlants = _plants([ahead, behind])
	plants.cut_arc(_at(CELL), Vector2.RIGHT, 40.0, 90.0)
	assert_array(plants.cells()).contains_exactly([behind])


func test_plants_a_waking_creature_bursts_the_ones_it_lay_in() -> void:
	var plants: RaidPlants = _plants([CELL, CELL + Vector2i(6, 0)])
	plants.wake(PackedVector2Array([_at(CELL)]))
	assert_bool(plants.has(CELL)).is_false()
	assert_int(plants.count()).is_equal(1)


func test_plants_a_creature_waking_beside_them_leaves_them() -> void:
	var plants: RaidPlants = _plants([CELL])
	plants.wake(PackedVector2Array([_at(CELL + Vector2i.RIGHT)]))
	assert_bool(plants.has(CELL)).is_true()


func test_plants_shake_over_a_sleeper_near_you() -> void:
	var plants: RaidPlants = _plants([CELL])
	_swarm.spawn(_at(CELL), 0, false)
	plants.step(_def.rustle_seconds, _swarm, _at(CELL))
	assert_int(plants.rustle_at.size()).is_equal(1)
	assert_bool(plants.shaking.has(CELL)).is_true()


func test_plants_do_not_shake_over_the_awake_or_the_far_away() -> void:
	var plants: RaidPlants = _plants([CELL])
	_swarm.spawn(_at(CELL), 0, true)
	plants.step(_def.rustle_seconds, _swarm, _at(CELL))
	assert_int(plants.rustle_at.size()).is_equal(0)
	_swarm.spawn(_at(CELL), 0, false)
	plants.step(_def.rustle_seconds * 2.0, _swarm, _at(CELL) + Vector2(_def.rustle_reach + 9, 0))
	assert_int(plants.rustle_at.size()).is_equal(0)


func test_plants_grow_back_over_a_stub_once() -> void:
	var plants: RaidPlants = _plants([CELL])
	plants.hurt(CELL, INF)
	assert_bool(plants.grow(CELL)).is_true()
	assert_bool(plants.grow(CELL)).is_false()
	assert_bool(plants.stubs().is_empty()).is_true()


func test_plants_looks_are_all_on_the_sheet() -> void:
	for x: int in 40:
		assert_int(RaidPlants.kind_of(Vector2i(x, x * 3))).is_between(0, RaidPlants.KINDS - 1)
