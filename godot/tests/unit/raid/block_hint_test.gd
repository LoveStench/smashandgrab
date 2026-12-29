extends GdUnitTestSuite
## The side of a thing you push against lights up (BlockHint, Draft 81).

const CRATE := Rect2(64, 0, 32, 32)

var _hint: BlockHint


func before_test() -> void:
	_hint = auto_free(BlockHint.new())
	_hint.box_at = func(cell: Vector2i) -> Rect2:
		return CRATE if cell == Vector2i(2, 0) else Rect2()


func _push(at: Vector2, way: Vector2, seconds: float) -> void:
	for k: int in roundi(seconds * 60.0):
		_hint.sync(at, way, 9.0, 1.0 / 60.0)


func test_pushing_a_crate_lights_it_after_a_moment() -> void:
	_push(Vector2(54, 16), Vector2.RIGHT, 0.05)
	assert_bool(_hint.is_lit()).is_false()
	_push(Vector2(54, 16), Vector2.RIGHT, 0.3)
	assert_bool(_hint.is_lit()).is_true()


func test_pushing_a_plain_wall_stays_dark() -> void:
	_push(Vector2(10, 16), Vector2.LEFT, 1.0)
	assert_bool(_hint.is_lit()).is_false()


func test_letting_go_fades_out() -> void:
	_push(Vector2(54, 16), Vector2.RIGHT, 0.5)
	_push(Vector2(54, 16), Vector2.ZERO, 0.5)
	assert_bool(_hint.is_lit()).is_false()


func test_a_shoulder_on_the_crate_counts() -> void:
	_push(Vector2(54, 38), Vector2.RIGHT, 0.5)
	assert_bool(_hint.is_lit()).is_true()


func test_side_of_is_the_side_you_run_into() -> void:
	assert_object(BlockHint.side_of(CRATE, Vector2.RIGHT)).is_equal(Rect2(64, 0, 2, 32))
	assert_object(BlockHint.side_of(CRATE, Vector2.LEFT)).is_equal(Rect2(94, 0, 2, 32))
	assert_object(BlockHint.side_of(CRATE, Vector2.DOWN)).is_equal(Rect2(64, 0, 32, 2))
	assert_object(BlockHint.side_of(CRATE, Vector2.UP)).is_equal(Rect2(64, 30, 32, 2))
