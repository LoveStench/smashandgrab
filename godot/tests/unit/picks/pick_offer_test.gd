extends GdUnitTestSuite

const CENTRE := Vector2(960, 640)

var _rules: PickRules
var _offer: PickOffer


func before_test() -> void:
	_rules = GameData.picks()
	_offer = PickOffer.new(_rules)


func _three() -> Array[PickDef]:
	return RunPicks.new(_rules, 1).offer()


func test_pick_offer_lands_apart_and_off_the_player() -> void:
	_offer.lay(_three(), CENTRE, TestDefs.open_grid(60, 40))
	for k: int in 3:
		var at: Vector2 = _offer.positions[k]
		assert_float(at.distance_to(CENTRE)).is_greater(_rules.take_radius * 2.0)
		for other: int in k:
			var gap: Vector2 = (at - _offer.positions[other]).abs()
			var clear: bool = gap.x >= PickOffer.APART.x or gap.y >= PickOffer.APART.y
			assert_bool(clear).is_true()


func test_pick_offer_in_a_corridor_stays_on_the_floor() -> void:
	var grid: RoomGrid = TestDefs.open_grid(60, 5)
	_offer.lay(_three(), Vector2(960, 80), grid)
	assert_int(_offer.positions.size()).is_equal(3)
	for at: Vector2 in _offer.positions:
		assert_bool(grid.is_clear(RoomGrid.world_to_cell(at))).is_true()


func test_pick_offer_step_on_one_takes_it_and_clears_the_rest() -> void:
	_offer.lay(_three(), CENTRE, TestDefs.open_grid(60, 40))
	var wanted: PickDef = _offer.picks[1]
	var at: Vector2 = _offer.positions[1]
	assert_object(_offer.step(_rules.grace_seconds + 0.1, at)).is_same(wanted)
	assert_bool(_offer.is_open()).is_false()


func test_pick_offer_cannot_be_taken_at_once() -> void:
	_offer.lay(_three(), CENTRE, TestDefs.open_grid(60, 40))
	assert_object(_offer.step(_rules.grace_seconds * 0.5, _offer.positions[0])).is_null()
	assert_bool(_offer.is_open()).is_true()


func test_pick_offer_waits_for_you() -> void:
	_offer.lay(_three(), CENTRE, TestDefs.open_grid(60, 40))
	assert_object(_offer.step(60.0, CENTRE)).is_null()
	assert_bool(_offer.is_open()).is_true()
