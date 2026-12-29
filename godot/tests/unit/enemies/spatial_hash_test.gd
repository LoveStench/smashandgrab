extends GdUnitTestSuite


func _hash(points: Array) -> SpatialHash:
	var hash_index := SpatialHash.new(Vector2(320, 320), 32.0)
	hash_index.rebuild(PackedVector2Array(points), points.size())
	return hash_index


func test_query_finds_point_in_same_bucket() -> void:
	var out := PackedInt32Array()
	_hash([Vector2(10, 10), Vector2(200, 200)]).query(Vector2(12, 12), 4.0, out)
	assert_array(Array(out)).contains_exactly([0])


func test_query_spanning_buckets_finds_both_sides() -> void:
	var out := PackedInt32Array()
	_hash([Vector2(30, 10), Vector2(34, 10)]).query(Vector2(32, 10), 4.0, out)
	assert_array(Array(out)).contains_exactly_in_any_order([0, 1])


func test_query_far_away_finds_nothing() -> void:
	var out := PackedInt32Array()
	_hash([Vector2(10, 10)]).query(Vector2(300, 300), 8.0, out)
	assert_array(Array(out)).is_empty()


func test_rebuild_points_outside_area_are_clamped_not_lost() -> void:
	var out := PackedInt32Array()
	_hash([Vector2(-50, -50)]).query(Vector2(0, 0), 4.0, out)
	assert_array(Array(out)).contains_exactly([0])


func test_rebuild_with_count_ignores_extra_points() -> void:
	var hash_index := SpatialHash.new(Vector2(320, 320), 32.0)
	hash_index.rebuild(PackedVector2Array([Vector2(10, 10), Vector2(12, 12)]), 1)
	var out := PackedInt32Array()
	hash_index.query(Vector2(10, 10), 8.0, out)
	assert_array(Array(out)).contains_exactly([0])


func test_rebuild_empty_query_finds_nothing() -> void:
	var out := PackedInt32Array()
	_hash([]).query(Vector2(10, 10), 64.0, out)
	assert_array(Array(out)).is_empty()


func test_query_huge_area_still_finds_points() -> void:
	var hash_index := SpatialHash.new(Vector2(6400, 6400), 16.0)
	hash_index.rebuild(PackedVector2Array([Vector2(6390, 6390), Vector2(5, 5)]), 2)
	var out := PackedInt32Array()
	hash_index.query(Vector2(6392, 6392), 8.0, out)
	assert_array(Array(out)).contains_exactly([0])


func test_query_row_span_includes_neighbouring_buckets_only() -> void:
	var out := PackedInt32Array()
	_hash([Vector2(40, 10), Vector2(70, 10), Vector2(100, 10)]).query(Vector2(55, 10), 16.0, out)
	assert_array(Array(out)).contains_exactly_in_any_order([0, 1])


func test_rebuild_some_finds_only_the_chosen_points_by_their_own_index() -> void:
	var hash_index := SpatialHash.new(Vector2(320, 320), 32.0)
	var points := PackedVector2Array([Vector2(10, 10), Vector2(12, 12), Vector2(14, 14)])
	hash_index.rebuild_some(points, PackedInt32Array([2]))
	var out := PackedInt32Array()
	hash_index.query(Vector2(10, 10), 8.0, out)
	assert_array(Array(out)).contains_exactly([2])
