extends GdUnitTestSuite

# Room 9x6: crate at (2,2), locker at (5,1)-(5,2).
const ROWS := ["#########", "#....L..#", "#.C..L..#", "#.......#", "#.......#", "#########"]

var _layout: LevelLayout
var _grid: RoomGrid
var _boxes: Containers


func _defs() -> Dictionary:
	var crate := ContainerDef.from_dict(
		{ "id": "crate", "hp": 40.0, "width": 1, "height": 1, "loot": "crate", "debris": 4 }
	)
	var locker := ContainerDef.from_dict(
		{ "id": "locker", "hp": 120.0, "width": 1, "height": 2, "loot": "locker", "debris": 6 }
	)
	return { "crate": crate, "locker": locker }


func before_test() -> void:
	_layout = LevelLayout.parse(PackedStringArray(ROWS))
	_grid = _layout.grid
	_boxes = Containers.new(_grid, _layout.container_cells, _defs())


func _crate() -> int:
	return _boxes.index_at(Vector2i(2, 2))


func _locker() -> int:
	return _boxes.index_at(Vector2i(5, 1))


func test_containers_placed_one_per_footprint() -> void:
	assert_int(_boxes.count()).is_equal(2)
	assert_array(Array(_boxes.problems)).is_empty()


func test_containers_locker_owns_both_cells() -> void:
	assert_int(_boxes.index_at(Vector2i(5, 2))).is_equal(_locker())
	assert_that(_boxes.bounds(_locker())).is_equal(Rect2(160, 32, 32, 64))


func test_containers_intact_cells_are_solid() -> void:
	assert_bool(_grid.is_solid(Vector2i(2, 2))).is_true()
	assert_bool(_grid.is_solid(Vector2i(5, 1))).is_true()
	assert_bool(_grid.is_solid(Vector2i(5, 2))).is_true()
	assert_bool(_grid.blocks(Vector2i(2, 2), true)).is_true()
	assert_bool(_grid.blocks(Vector2i(2, 2), false)).is_true()


func test_containers_intact_cell_has_no_door_cost() -> void:
	assert_int(_grid.door_cost(Vector2i(2, 2))).is_equal(0)


func test_containers_damage_under_hp_reports_hit_not_break() -> void:
	assert_bool(_boxes.damage(_crate(), 39.0)).is_false()
	assert_bool(_boxes.is_broken(_crate())).is_false()
	assert_array(_boxes.event_ids).is_equal([&"container_hit"])
	assert_bool(_boxes.changed).is_false()


func test_containers_damage_to_zero_breaks_once() -> void:
	assert_bool(_boxes.damage(_crate(), 40.0, Vector2.RIGHT)).is_true()
	assert_bool(_boxes.damage(_crate(), 40.0)).is_false()
	assert_array(Array(_boxes.broken)).is_equal([_crate()])
	assert_array(_boxes.event_ids).is_equal([&"container_break"])
	assert_vector(_boxes.broken_directions[0]).is_equal(Vector2.RIGHT)


func test_containers_overkill_clamps_hp_to_zero() -> void:
	_boxes.damage(_crate(), 500.0)
	assert_float(_boxes.hp[_crate()]).is_equal(0.0)


func test_containers_zero_or_negative_damage_ignored() -> void:
	assert_bool(_boxes.damage(_crate(), 0.0)).is_false()
	assert_bool(_boxes.damage(_crate(), -5.0)).is_false()
	assert_float(_boxes.hp[_crate()]).is_equal(40.0)
	assert_array(_boxes.event_ids).is_empty()


func test_containers_bad_index_ignored() -> void:
	assert_bool(_boxes.damage(-1, 50.0)).is_false()
	assert_bool(_boxes.damage(99, 50.0)).is_false()


func test_containers_break_opens_cells_and_flags_change() -> void:
	_boxes.damage(_locker(), 120.0)
	assert_bool(_grid.is_solid(Vector2i(5, 1))).is_false()
	assert_bool(_grid.is_solid(Vector2i(5, 2))).is_false()
	assert_bool(_grid.blocks(Vector2i(5, 2), true)).is_false()
	assert_bool(_boxes.changed).is_true()
	assert_bool(_grid.is_solid(Vector2i(2, 2))).is_true()


func test_containers_damage_at_finds_cell_from_world() -> void:
	var hit: int = _boxes.damage_at(Vector2(180, 90), 10.0)
	assert_int(hit).is_equal(_locker())
	assert_float(_boxes.hp[_locker()]).is_equal(110.0)


func test_containers_damage_at_floor_or_broken_is_minus_one() -> void:
	assert_int(_boxes.damage_at(Vector2(40, 40), 10.0)).is_equal(-1)
	_boxes.damage(_crate(), 40.0)
	assert_int(_boxes.damage_at(_boxes.centre(_crate()), 10.0)).is_equal(-1)


func test_containers_arc_hits_container_in_front_within_reach() -> void:
	var origin := Vector2(_boxes.bounds(_crate()).position.x - 20.0, 80.0)
	assert_int(_boxes.damage_arc(origin, Vector2.RIGHT, 40.0, 110.0, 8.0)).is_equal(1)
	assert_float(_boxes.hp[_crate()]).is_equal(32.0)


func test_containers_arc_misses_container_behind() -> void:
	var origin := Vector2(_boxes.bounds(_crate()).position.x - 20.0, 80.0)
	assert_int(_boxes.damage_arc(origin, Vector2.LEFT, 40.0, 110.0, 8.0)).is_equal(0)


func test_containers_arc_misses_container_out_of_reach() -> void:
	var origin := Vector2(_boxes.bounds(_crate()).position.x - 60.0, 80.0)
	assert_int(_boxes.damage_arc(origin, Vector2.RIGHT, 40.0, 110.0, 8.0)).is_equal(0)


func test_containers_circle_hits_every_container_it_overlaps() -> void:
	var between := Vector2(128, 72)
	assert_int(_boxes.damage_circle(between, 72.0, 60.0)).is_equal(2)
	assert_bool(_boxes.is_broken(_crate())).is_true()
	assert_float(_boxes.hp[_locker()]).is_equal(60.0)


func test_containers_circle_skips_broken_and_far() -> void:
	_boxes.damage(_crate(), 40.0)
	assert_int(_boxes.damage_circle(Vector2(30, 160), 10.0, 60.0)).is_equal(0)
	assert_int(_boxes.damage_circle(_boxes.centre(_crate()), 30.0, 60.0)).is_equal(0)


func test_containers_clear_events_empties_queues() -> void:
	_boxes.damage(_crate(), 40.0)
	_boxes.clear_events()
	assert_array(_boxes.event_ids).is_empty()
	assert_int(_boxes.broken.size()).is_equal(0)


func test_containers_locker_with_one_cell_is_a_problem() -> void:
	var layout := LevelLayout.parse(PackedStringArray(["#####", "#.L.#", "#...#", "#####"]))
	var boxes := Containers.new(layout.grid, layout.container_cells, _defs())
	assert_int(boxes.count()).is_equal(0)
	assert_int(boxes.problems.size()).is_equal(1)
	assert_bool(layout.grid.is_solid(Vector2i(2, 1))).is_false()


func test_containers_unknown_kind_is_a_problem() -> void:
	var cells: Dictionary[Vector2i, String] = { Vector2i(1, 1): "barrel" }
	var boxes := Containers.new(TestDefs.open_grid(4, 4), cells, _defs())
	assert_int(boxes.count()).is_equal(0)
	assert_str(boxes.problems[0]).contains("barrel")


func test_containers_flow_field_routes_round_intact_and_through_broken() -> void:
	var rows := PackedStringArray(["#######", "#..#..#", "#..C..#", "#..#..#", "#######"])
	var layout := LevelLayout.parse(rows)
	var boxes := Containers.new(layout.grid, layout.container_cells, _defs())
	var field := FlowField.new(layout.grid)
	field.build(Vector2i(5, 2))
	assert_int(field.distance(Vector2i(1, 2))).is_equal(FlowField.UNREACHABLE)
	boxes.damage(0, 40.0)
	field.build(Vector2i(5, 2))
	assert_int(field.distance(Vector2i(1, 2))).is_less(FlowField.UNREACHABLE)


func _prop_def() -> ContainerDef:
	return ContainerDef.from_dict(
		{
			"id": "machine",
			"hp": 50.0,
			"width": 2,
			"height": 1,
			"loot": "machine",
			"debris": 4,
			"sprite": "res://assets/art/tiles/{biome}/scifi_objects.png",
			"biome_sprite": true,
			"sprite_region": [96, 0, 64, 32],
			"broken_regions": [[160, 0, 64, 32]],
			"solid_when_broken": true,
		},
	)


## Props (Draft 47) keep blocking once broken, so the fields never change.
func test_containers_prop_stays_solid_when_broken() -> void:
	var cells: Dictionary[Vector2i, String] = {
		Vector2i(1, 1): "machine",
		Vector2i(2, 1): "machine",
	}
	var grid: RoomGrid = TestDefs.open_grid(5, 4)
	var boxes := Containers.new(grid, cells, { "machine": _prop_def() })
	assert_bool(boxes.damage(0, 60.0)).is_true()
	assert_bool(boxes.is_broken(0)).is_true()
	assert_bool(grid.is_solid(Vector2i(1, 1))).is_true()
	assert_bool(grid.is_solid(Vector2i(2, 1))).is_true()
	assert_bool(boxes.changed).is_false()
	assert_array(boxes.event_ids).contains([&"container_break"])


func test_containers_origin_is_the_top_left_cell() -> void:
	assert_object(_boxes.origin(_locker())).is_equal(Vector2i(5, 1))


func test_container_def_biome_sprite_fills_the_biome() -> void:
	assert_str(_prop_def().sprite_for("science")).is_equal(
		"res://assets/art/tiles/science/scifi_objects.png"
	)
	assert_str(_defs()["crate"].sprite_for("science")).is_equal("")


func test_container_def_regions_intact_broken_and_whole() -> void:
	var def: ContainerDef = _prop_def()
	assert_object(def.region(false, 0, Vector2(224, 96))).is_equal(Rect2(96, 0, 64, 32))
	assert_object(def.region(true, 5, Vector2(224, 96))).is_equal(Rect2(160, 0, 64, 32))
	assert_object(_defs()["crate"].region(false, 0, Vector2(32, 32))).is_equal(Rect2(0, 0, 32, 32))
	assert_bool(def.shows_broken()).is_true()
	assert_bool(_defs()["crate"].shows_broken()).is_false()


func test_container_def_check_flags_bad_regions_and_missing_token() -> void:
	var def: ContainerDef = _prop_def()
	def.sprite_region = [0, 0, 32, 32]
	def.broken_regions = [[1, 2]]
	def.sprite = "res://x.png"
	var problems: String = " ".join(def.check())
	assert_str(problems).contains("not the footprint's size")
	assert_str(problems).contains("must be [x, y, w, h]")
	assert_str(problems).contains("{biome}")


func test_container_def_check_passes_a_good_prop() -> void:
	assert_array(Array(_prop_def().check())).is_empty()


func test_container_def_second_look_is_the_next_pair() -> void:
	var def: ContainerDef = _prop_def()
	def.looks = 2
	assert_object(def.region(false, 1, Vector2.ZERO)).is_equal(Rect2(224, 0, 64, 32))
	assert_object(def.region(true, 1, Vector2.ZERO)).is_equal(Rect2(288, 0, 64, 32))
	assert_object(def.region(false, 2, Vector2.ZERO)).is_equal(Rect2(96, 0, 64, 32))


func test_container_def_tall_picture_stands_on_its_footprint() -> void:
	var rect: Rect2 = ContainerDef.draw_rect(Rect2(64, 96, 32, 32), Vector2(64, 64))
	assert_object(rect).is_equal(Rect2(48, 64, 64, 64))


## Every kind of container has a picture, whole (and broken, if it stays), in
## every biome, and nothing of a picture hangs below its tile.
func test_container_pictures_exist_in_every_biome() -> void:
	for file: String in DirAccess.get_files_at("res://data/containers"):
		var def: ContainerDef = GameData.container(file.get_basename())
		for biome: String in ["industrial", "science", "flesh"]:
			var sheet: Image = (load(def.sprite_for(biome)) as Texture2D).get_image()
			for look: int in def.looks:
				for broken: bool in [false, true]:
					if broken and not def.shows_broken():
						continue
					var region := Rect2i(def.region(broken, look, sheet.get_size()))
					assert_bool(sheet.get_region(region).is_invisible()) \
							.override_failure_message("%s in %s is empty" % [def.id, biome]) \
							.is_false()
