extends GdUnitTestSuite
## What a shot, a slash and a blade do to everything that grows (Draft 110).

const ROW: Array[Vector2i] = [Vector2i(4, 5), Vector2i(5, 5), Vector2i(6, 5)]

var _green: Greenery
var _def: PlantsDef


func before_test() -> void:
	_def = GameData.plants()
	_green = Greenery.new()
	_green.plants = RaidPlants.new(_def, ROW, 3)


func _shoot(damage: float, burns: bool = false) -> bool:
	var from: Vector2 = RoomGrid.cell_center(Vector2i(2, 5))
	return _green.shot(from, RoomGrid.cell_center(Vector2i(8, 5)), damage, burns)


func test_greenery_a_shot_goes_through_plants_and_hurts_each_once() -> void:
	assert_bool(_shoot(_def.health * 0.6)).is_false()
	assert_int(_green.plants.count()).is_equal(3)
	assert_bool(_shoot(_def.health * 0.6)).is_false()
	assert_int(_green.plants.count()).is_equal(0)


func test_greenery_fire_cuts_plants_at_once() -> void:
	_shoot(0.1, true)
	assert_int(_green.plants.count()).is_equal(0)


func test_greenery_blades_mow_a_circle() -> void:
	_green.mow(RoomGrid.cell_center(ROW[0]), 8.0)
	assert_array(_green.plants.cells()).contains_exactly([ROW[1], ROW[2]])


func test_greenery_works_with_nothing_but_plants() -> void:
	_green.blast(RoomGrid.cell_center(ROW[1]), 200.0)
	assert_int(_green.plants.count()).is_equal(0)
	assert_int(_green.slash(Vector2.ZERO, Vector2.RIGHT, 30.0, 90.0)).is_equal(0)
