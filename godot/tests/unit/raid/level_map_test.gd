extends GdUnitTestSuite
## The shape of the level on the minimap (Draft 102).


## Two rooms of a slot each, side by side, with a doorway at rows 6 to 9.
func _rows() -> Array[String]:
	var rows: Array[String] = []
	for y: int in 16:
		if y == 0 or y == 15:
			rows.append("#".repeat(32))
		elif y >= 6 and y <= 9:
			rows.append("#" + ".".repeat(30) + "#")
		else:
			rows.append(("#" + ".".repeat(14) + "#").repeat(2))
	return rows


func _put(rows: Array[String], at: Vector2i, what: String) -> void:
	rows[at.y] = rows[at.y].substr(0, at.x) + what + rows[at.y].substr(at.x + what.length())


func _map(rows: Array[String], origins: Dictionary[Vector2i, Vector2i] = { }) -> LevelMap:
	var layout: LevelLayout = LevelLayout.parse(PackedStringArray(rows))
	var doors: Array[Array] = layout.bulkheads + layout.bit_doors
	return LevelMap.new(layout.grid, doors, origins)


func _right_end(map: LevelMap) -> float:
	var end: float = 0.0
	for line: PackedVector2Array in map.lines:
		for point: Vector2 in line:
			end = maxf(end, point.x)
	return end


func test_level_map_starts_empty() -> void:
	var map: LevelMap = _map(_rows())
	assert_int(map.lines.size() + map.floors.size()).is_equal(0)
	assert_bool(map.is_seen(Vector2i(3, 3))).is_false()


func test_level_map_entered_room_is_drawn_and_the_next_is_not() -> void:
	var map: LevelMap = _map(_rows())
	assert_bool(map.enter(Vector2i(3, 3))).is_true()
	assert_bool(map.is_seen(Vector2i(20, 3))).is_false()
	assert_float(_right_end(map)).is_less(17.0)


func test_level_map_same_room_again_changes_nothing() -> void:
	var map: LevelMap = _map(_rows())
	map.enter(Vector2i(3, 3))
	var drawn: int = map.lines.size()
	assert_bool(map.enter(Vector2i(5, 5))).is_false()
	assert_array([map.lines.size(), map.revision]).is_equal([drawn, 1])


func test_level_map_second_room_joins_on() -> void:
	var map: LevelMap = _map(_rows())
	map.enter(Vector2i(3, 3))
	map.enter(Vector2i(20, 3))
	assert_float(_right_end(map)).is_equal(31.0)


func test_level_map_off_the_level_is_nothing() -> void:
	var map: LevelMap = _map(_rows())
	assert_bool(map.enter(Vector2i(-1, 3))).is_false()
	assert_bool(map.enter(Vector2i(3, 400))).is_false()


func test_level_map_pillar_is_left_out_but_still_in_the_way() -> void:
	var rows: Array[String] = _rows()
	_put(rows, Vector2i(5, 4), "##")
	var map: LevelMap = _map(rows)
	assert_bool(map.is_floor(Vector2i(5, 4))).is_true()
	assert_int(map.open[4 * 32 + 5]).is_equal(0)


## The wall between two rooms is never left out, however short a doorway leaves it.
func test_level_map_wall_between_rooms_stays() -> void:
	var rows: Array[String] = _rows()
	for y: int in range(1, 15):
		if y < 3 or y > 4:
			_put(rows, Vector2i(15, y), "..")
	var map: LevelMap = _map(rows)
	assert_bool(map.is_floor(Vector2i(15, 3))).is_false()


func test_level_map_door_counts_as_floor() -> void:
	var rows: Array[String] = _rows()
	for y: int in range(6, 10):
		_put(rows, Vector2i(15, y), "DB")
	var map: LevelMap = _map(rows)
	assert_bool(map.is_floor(Vector2i(15, 7))).is_true()
	assert_bool(map.is_floor(Vector2i(16, 7))).is_true()


func test_level_map_big_room_shows_all_at_once() -> void:
	var one: Dictionary[Vector2i, Vector2i] = {
		Vector2i(0, 0): Vector2i(0, 0),
		Vector2i(1, 0): Vector2i(0, 0),
	}
	var map: LevelMap = _map(_rows(), one)
	map.enter(Vector2i(20, 3))
	assert_bool(map.is_seen(Vector2i(3, 3))).is_true()


func test_level_map_straight_wall_is_two_points() -> void:
	var map: LevelMap = _map(["#####", "#...#", "#...#", "#...#", "#####"])
	map.enter(Vector2i(2, 2))
	assert_int(map.lines.size()).is_equal(1)
	assert_int(map.lines[0].size()).is_less_equal(10)
