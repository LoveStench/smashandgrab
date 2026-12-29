extends GdUnitTestSuite
## The tops of tall things, drawn over the creatures (PropTops, Draft 81).

var _tops: PropTops
var _texture := PlaceholderTexture2D.new()


func before_test() -> void:
	_tops = auto_free(PropTops.new())


## A 64 px tall picture on the tile at (0, 64).
func _put(id: StringName) -> void:
	_tops.put(id, _texture, Rect2(0, 32, 32, 64), Rect2(0, 0, 32, 64), 64.0)


func test_put_tall_picture_keeps_only_the_part_above_its_tile() -> void:
	_put(&"crate")
	var top: PropTops.Top = _tops._tops[&"crate"]
	assert_object(top.rect).is_equal(Rect2(0, 32, 32, 32))
	assert_object(top.region).is_equal(Rect2(0, 0, 32, 32))


func test_put_flat_picture_has_no_top() -> void:
	_tops.put(&"flat", _texture, Rect2(0, 64, 32, 32), Rect2(0, 0, 32, 32), 64.0)
	assert_int(_tops.count()).is_equal(0)


func test_drop_unknown_or_known_leaves_none() -> void:
	_put(&"crate")
	_tops.drop(&"nothing")
	assert_int(_tops.count()).is_equal(1)
	_tops.drop(&"crate")
	assert_int(_tops.count()).is_equal(0)


func test_sync_fades_only_while_the_player_is_behind() -> void:
	_put(&"crate")
	_tops.sync(Vector2(16, 50))
	assert_bool(_tops.is_faded(&"crate")).is_true()
	_tops.sync(Vector2(16, 110))
	assert_bool(_tops.is_faded(&"crate")).is_false()
