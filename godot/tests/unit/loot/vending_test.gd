extends GdUnitTestSuite
## Vending machines (Draft 21): placement from the legend, solid cells,
## reach, and the hold-to-repeat timer.

# Room 10x6: ammo machine at (2,1), grenade machine at (7,1); one cell each
# (Draft 28).
const ROWS := ["##########", "#.A....G.#", "#........#", "#........#", "#........#", "##########"]
const TICK := 1.0 / 60.0

var _layout: LevelLayout
var _vending: Vending


func _defs() -> Dictionary:
	return {
		"ammo": VendingDef.from_dict({ "id": "ammo", "item": "ammo_box", "price": 20 }),
		"grenade": VendingDef.from_dict({ "id": "grenade", "item": "grenade", "price": 40 }),
	}


func before_test() -> void:
	_layout = LevelLayout.parse(PackedStringArray(ROWS))
	_vending = Vending.new(_layout.grid, _layout.vending_cells, _defs())


func test_vending_places_one_machine_per_cell() -> void:
	assert_int(_vending.count()).is_equal(2)
	assert_int(_vending.index_at(Vector2i(2, 1))).is_not_equal(-1)
	assert_int(_vending.index_at(Vector2i(2, 2))).is_equal(-1)
	assert_str(_vending.def_of(_vending.index_at(Vector2i(7, 1))).item).is_equal("grenade")
	assert_array(Array(_vending.problems)).is_empty()


func test_vending_cells_are_solid_for_walkers_and_flyers() -> void:
	assert_bool(_layout.grid.is_solid(Vector2i(2, 1))).is_true()
	assert_bool(_layout.grid.blocks(Vector2i(2, 1), false)).is_true()
	assert_bool(_layout.grid.is_solid(Vector2i(2, 2))).is_false()


func test_vending_machine_is_one_tile() -> void:
	assert_that(_vending.bounds(0).size).is_equal(Vector2(RoomGrid.TILE, RoomGrid.TILE))


func test_vending_stacked_cells_are_two_machines() -> void:
	var layout := LevelLayout.parse(PackedStringArray(["#####", "#.A.#", "#.A.#", "#####"]))
	var vending := Vending.new(layout.grid, layout.vending_cells, _defs())
	assert_int(vending.count()).is_equal(2)
	assert_array(Array(vending.problems)).is_empty()


func test_vending_unknown_kind_is_a_problem() -> void:
	var vending := Vending.new(_layout.grid, _layout.vending_cells, { })
	assert_int(vending.count()).is_equal(0)
	assert_str("\n".join(vending.problems)).contains("no vending machine kind")


func test_vending_in_reach_finds_the_machine_by_its_edge() -> void:
	var edge_right: float = 3.0 * RoomGrid.TILE
	var at := Vector2(edge_right + 30.0, 1.5 * RoomGrid.TILE)
	assert_int(_vending.in_reach(at, 40.0)).is_equal(_vending.index_at(Vector2i(2, 1)))


func test_vending_out_of_reach_is_minus_one() -> void:
	var at := Vector2(3.0 * RoomGrid.TILE + 50.0, 1.5 * RoomGrid.TILE)
	assert_int(_vending.in_reach(at, 40.0)).is_equal(-1)


func test_vending_in_reach_picks_the_nearest() -> void:
	var at := Vector2(6.5 * RoomGrid.TILE, 2.0 * RoomGrid.TILE)
	assert_int(_vending.in_reach(at, 400.0)).is_equal(_vending.index_at(Vector2i(7, 1)))


func test_vending_press_buys_at_once() -> void:
	assert_bool(_vending.want_buy(true, TICK, 0.4, 0.3)).is_true()


func test_vending_not_held_never_buys() -> void:
	for k: int in 60:
		assert_bool(_vending.want_buy(false, TICK, 0.4, 0.3)).is_false()


func _buys_over(seconds: float, delay: float, interval: float) -> int:
	var buys: int = 0
	for k: int in roundi(seconds * 60.0):
		if _vending.want_buy(true, TICK, delay, interval):
			buys += 1
	return buys


func test_vending_hold_waits_out_the_delay() -> void:
	assert_int(_buys_over(0.35, 0.4, 0.3)).is_equal(1)


func test_vending_hold_repeats_at_the_interval() -> void:
	# Press at 0, then 0.4, 0.7, 1.0, 1.3 s.
	assert_int(_buys_over(1.35, 0.4, 0.3)).is_equal(5)


func test_vending_release_resets_so_the_next_press_buys_at_once() -> void:
	_buys_over(0.2, 0.4, 0.3)
	_vending.want_buy(false, TICK, 0.4, 0.3)
	assert_bool(_vending.want_buy(true, TICK, 0.4, 0.3)).is_true()


func test_vending_real_data_prices() -> void:
	assert_int(GameData.vending("ammo").price).is_equal(20)
	assert_int(GameData.vending("stim").price).is_equal(40)
	assert_int(GameData.vending("grenade").price).is_equal(40)
	assert_str(GameData.vending("ammo").item).is_equal("ammo_box")


func test_vending_test_level_has_one_machine_of_each_kind() -> void:
	var layout := LevelLayout.parse(PackedStringArray(TestLevel.ROWS))
	var ids: Dictionary = { }
	for id: String in layout.used_vending_ids():
		ids[id] = true
	for id: String in ["ammo", "stim", "grenade"]:
		ids[id] = ids.get(id, false)
	assert_dict(ids).is_equal({ "ammo": true, "stim": true, "grenade": true })
	var vending := Vending.new(
		layout.grid,
		layout.vending_cells,
		{
			"ammo": GameData.vending("ammo"),
			"stim": GameData.vending("stim"),
			"grenade": GameData.vending("grenade"),
		},
	)
	assert_int(vending.count()).is_equal(3)
	assert_array(Array(vending.problems)).is_empty()
