extends GdUnitTestSuite
## The way to walk to a thing (Draft 102).

## Two halls with a wall between them and one gap, far down.
const HALLS: Array[String] = [
	"###############",
	"#......#......#",
	"#......#......#",
	"#......#......#",
	"#......#......#",
	"#......#......#",
	"#......#......#",
	"#......#......#",
	"#......#......#",
	"#.............#",
	"###############",
]


func _guide(rows: Array[String]) -> RouteGuide:
	var layout: LevelLayout = LevelLayout.parse(PackedStringArray(rows))
	var map: LevelMap = LevelMap.of(layout, null)
	return RouteGuide.new(layout.grid, map.open, BitDoors.new(layout.grid, layout.bit_doors, 60))


func _at(x: int, y: int) -> Vector2:
	return RoomGrid.cell_center(Vector2i(x, y))


func test_route_leads_to_the_gap_and_not_through_the_wall() -> void:
	var way: RouteGuide.Way = _guide(HALLS).way(_at(5, 1), _at(9, 1))
	assert_float(way.ahead.y).is_greater(0.9)
	assert_float(way.walk).is_greater(_at(5, 1).distance_to(_at(9, 1)) * 2.0)
	assert_bool(way.is_plain).is_false()


func test_route_in_the_open_is_straight() -> void:
	var way: RouteGuide.Way = _guide(HALLS).way(_at(1, 1), _at(5, 3))
	assert_vector(way.ahead).is_equal_approx(_at(1, 1).direction_to(_at(5, 3)), Vector2.ONE * 0.01)
	assert_bool(way.is_plain).is_true()


func test_route_with_no_way_gives_none() -> void:
	var way: RouteGuide.Way = _guide(["#######", "#..#..#", "#######"]).way(_at(1, 1), _at(5, 1))
	assert_vector(way.ahead).is_equal(Vector2.ZERO)
	assert_float(way.walk).is_equal(INF)


func test_route_off_the_level_gives_none() -> void:
	var way: RouteGuide.Way = _guide(HALLS).way(_at(1, 1), Vector2(-500, -500))
	assert_vector(way.ahead).is_equal(Vector2.ZERO)


func test_route_never_uses_a_vent() -> void:
	var rows: Array[String] = HALLS.duplicate()
	rows[1] = "#......v......#"
	assert_float(_guide(rows).way(_at(5, 1), _at(9, 1)).ahead.y).is_greater(0.9)


func test_route_takes_a_closed_bulkhead() -> void:
	var rows: Array[String] = HALLS.duplicate()
	rows[1] = "#......D......#"
	var layout: LevelLayout = LevelLayout.parse(PackedStringArray(rows))
	var map: LevelMap = LevelMap.of(layout, null)
	layout.grid.set_door(Vector2i(7, 1), true, 20)
	var guide := RouteGuide.new(
		layout.grid,
		map.open,
		BitDoors.new(layout.grid, layout.bit_doors, 60),
	)
	assert_float(guide.way(_at(5, 1), _at(9, 1)).ahead.x).is_greater(0.9)


## A shut bit door is the last resort; once it is open it is the way.
func test_route_goes_round_a_bit_door_until_it_opens() -> void:
	var rows: Array[String] = HALLS.duplicate()
	rows[1] = "#......B......#"
	var layout: LevelLayout = LevelLayout.parse(PackedStringArray(rows))
	var map: LevelMap = LevelMap.of(layout, null)
	var doors := BitDoors.new(layout.grid, layout.bit_doors, 0)
	var guide := RouteGuide.new(layout.grid, map.open, doors)
	assert_float(guide.way(_at(5, 1), _at(9, 1)).ahead.y).is_greater(0.9)
	assert_bool(doors.try_open(0, RaidHaul.new())).is_true()
	guide.forget()
	guide.freshen()
	assert_float(guide.way(_at(5, 1), _at(9, 1)).ahead.x).is_greater(0.9)


## A prize stands on a tile of its own, which is solid.
func test_route_reaches_a_thing_that_is_solid() -> void:
	var layout: LevelLayout = LevelLayout.parse(PackedStringArray(HALLS))
	var map: LevelMap = LevelMap.of(layout, null)
	layout.grid.set_solid(Vector2i(9, 1), true)
	var guide := RouteGuide.new(
		layout.grid,
		map.open,
		BitDoors.new(layout.grid, layout.bit_doors, 0),
	)
	assert_float(guide.way(_at(5, 1), _at(9, 1)).walk).is_less(INF)


## Draft 104: the searches are done ahead, one a frame.
func test_route_prepared_ahead_is_not_searched_again() -> void:
	var guide: RouteGuide = _guide(HALLS)
	guide.prepare(_at(9, 1))
	guide.prepare(Vector2(-500, -500))
	assert_int(guide._fields.size()).is_equal(1)
	var walk: float = guide.way(_at(5, 1), _at(9, 1)).walk
	assert_int(guide._fields.size()).is_equal(1)
	assert_float(walk).is_equal(_guide(HALLS).way(_at(5, 1), _at(9, 1)).walk)


## Rooms of a slot each: two on top, two below, a doorway in each inner wall.
func _four_rooms() -> RouteGuide:
	var rows: Array[String] = []
	for y: int in 32:
		var row: String = ""
		for x: int in 32:
			var is_wall: bool = x % 16 in [0, 15] or y % 16 in [0, 15]
			var is_door: bool = (
				(x in [15, 16] and y % 16 in [6, 7, 8, 9])
				or (y in [15, 16] and x % 16 in [6, 7, 8, 9])
			)
			row += "#" if is_wall and not is_door else "."
		rows.append(row)
	var layout: LevelLayout = LevelLayout.parse(PackedStringArray(rows))
	var map: LevelMap = LevelMap.of(layout, null)
	var doors := BitDoors.new(layout.grid, layout.bit_doors, 60)
	return RouteGuide.new(layout.grid, map.open, doors, map)


## Draft 106: the exit, whichever way you have to walk to get to it.
func test_route_names_the_exit_and_not_the_way_you_face() -> void:
	var guide: RouteGuide = _four_rooms()
	for from: Vector2 in [_at(2, 2), _at(13, 2), _at(13, 13), _at(2, 13)]:
		var way: RouteGuide.Way = guide.way(from, _at(24, 8))
		assert_that(way.exit.side).is_equal(Vector2i.RIGHT)
		assert_float(way.exit.along).is_equal(0.0)


func test_route_in_the_same_room_has_no_exit() -> void:
	assert_object(_four_rooms().way(_at(2, 2), _at(12, 12)).exit).is_null()


## Two ways round are as good: a few steps do not swap the arrow over, another room does.
func test_route_keeps_its_exit_until_you_leave_the_room() -> void:
	var guide: RouteGuide = _four_rooms()
	var first: Vector2i = guide.way(_at(9, 7), _at(24, 24)).exit.side
	assert_that(guide.way(_at(7, 9), _at(24, 24)).exit.side).is_equal(first)
	assert_that(guide.way(_at(9, 7), _at(24, 24)).exit.side).is_equal(first)
	assert_that(guide.way(_at(24, 8), _at(24, 24)).exit.side).is_equal(Vector2i.DOWN)


func test_route_with_no_rooms_has_no_exit() -> void:
	assert_object(_guide(HALLS).way(_at(5, 1), _at(9, 1)).exit).is_null()
