extends GdUnitTestSuite
## The swarm's view only hands the graphics card a look or a flash that changed
## (performance pass, 2026-12-31). An instance must never keep the look of whoever stood there before.

var _swarm: SwarmSim
var _view: SwarmTypeViews


func before_test() -> void:
	_swarm = SwarmSim.new(TestDefs.enemy(), 8, Vector2(640, 640))
	_view = auto_free(SwarmTypeViews.new())
	add_child(_view)
	var textures: Array[Texture2D] = [
		ImageTexture.create_from_image(Image.create(64, 16, false, Image.FORMAT_RGBA8))
	]
	_view.setup(_swarm, textures, 8)
	for k: int in 3:
		_swarm.spawn(Vector2(100 + 100 * k, 100))


func _expect_looks() -> void:
	for i: int in _swarm.count:
		assert_int(_view._look_of[i]).is_equal(_swarm.ids[i] * 2 + _swarm.awake[i])
		assert_int(_view._lit[i]).is_equal(1 if _swarm.flash[i] > 0.0 else 0)


func test_swarm_type_views_gives_every_enemy_its_look() -> void:
	_view.sync(_swarm)
	assert_int(_view.drawn(0)).is_equal(3)
	_expect_looks()


func test_swarm_type_views_follows_a_death_that_moves_another_into_its_place() -> void:
	_view.sync(_swarm)
	_swarm.health[0] = 0.0
	_swarm._remove_dead()
	_view.sync(_swarm)
	assert_int(_view.drawn(0)).is_equal(2)
	_expect_looks()


func test_swarm_type_views_follows_waking_and_flashing() -> void:
	_swarm.awake[1] = 0
	_view.sync(_swarm)
	_swarm.damage(1, 0.1)
	_view.sync(_swarm)
	_expect_looks()
	_swarm.flash[1] = 0.0
	_view.sync(_swarm)
	_expect_looks()
