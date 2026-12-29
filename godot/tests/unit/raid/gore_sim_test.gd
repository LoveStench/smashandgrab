extends GdUnitTestSuite

const TICK := 1.0 / 60.0

var _grid: RoomGrid


func before_test() -> void:
	_grid = TestDefs.open_grid(30, 20)


func _feel(overrides: Dictionary = { }) -> FeelDef:
	var def := FeelDef.new()
	def.gore_droplets = 10
	def.gore_speed = 200.0
	def.gore_cone_degrees = 30.0
	def.gore_back_fraction = 1.0
	def.gore_flight_time = 0.2
	def.gore_drag = 0.0
	def.gore_trail_spacing = 0.0
	def.gore_stain_size = 3.0
	def.gore_burst_size = 0.0
	for key: String in overrides:
		def.set(key, overrides[key])
	return def


func _run(gore: GoreSim, ticks: int) -> void:
	for i: int in ticks:
		gore.step(TICK, _grid)


func test_gore_burst_spawns_configured_droplets() -> void:
	var gore := GoreSim.new(_feel(), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT)
	assert_int(gore.droplet_count).is_equal(10)


func test_gore_burst_zero_droplets_spawns_none() -> void:
	var gore := GoreSim.new(_feel({ "gore_droplets": 0 }), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT)
	assert_int(gore.droplet_count).is_equal(0)


func test_gore_burst_droplet_pool_full_drops_extra() -> void:
	var gore := GoreSim.new(_feel(), 15, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT)
	gore.burst(Vector2(400, 300), Vector2.RIGHT)
	assert_int(gore.droplet_count).is_equal(15)


func test_gore_back_droplets_fly_along_hit_direction() -> void:
	var gore := GoreSim.new(_feel(), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT)
	_run(gore, 5)
	for i: int in gore.droplet_count:
		assert_float(gore.drop_positions[i].x).is_greater(400.0)


func test_gore_droplets_land_as_stains_after_flight_time() -> void:
	var gore := GoreSim.new(_feel(), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT)
	_run(gore, 20)
	assert_int(gore.droplet_count).is_equal(0)
	assert_int(gore.stain_count()).is_equal(10)


func test_gore_first_droplet_landing_is_reported_once_per_burst() -> void:
	var gore := GoreSim.new(_feel(), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT)
	_run(gore, 20)
	assert_int(gore.landings.size()).is_equal(1)


func _wall_burst() -> GoreSim:
	var gore := GoreSim.new(_feel({ "gore_flight_time": 2.0 }), 64, 256)
	gore.burst(Vector2(900, 300), Vector2.RIGHT) # Right wall starts at x = 928.
	_run(gore, 60)
	return gore


func test_gore_droplet_hitting_wall_coats_wall_and_floor() -> void:
	var gore: GoreSim = _wall_burst()
	var on_wall: int = 0
	var on_floor: int = 0
	for i: int in gore.stain_count():
		if _grid.is_solid_at(gore.stain_positions[i]):
			on_wall += 1
		else:
			on_floor += 1
	assert_int(gore.droplet_count).is_equal(0)
	assert_int(on_wall).is_greater(0)
	assert_int(on_floor).is_greater(0)


func test_gore_wall_coat_stays_near_wall_face() -> void:
	var gore: GoreSim = _wall_burst()
	for i: int in gore.stain_count():
		assert_float(gore.stain_positions[i].x).is_less(928.0 + GoreSim.WALL_DEPTH + 8.0) # 8 = one tick of droplet travel


func test_gore_wall_smears_run_along_wall_face() -> void:
	var gore: GoreSim = _wall_burst()
	var smears: int = 0
	for i: int in gore.stain_count():
		var start: Vector2 = gore.stain_positions[i]
		var end: Vector2 = gore.stain_ends[i]
		if _grid.is_solid_at(start) and end != start:
			smears += 1
			assert_float(end.x).is_equal_approx(start.x, 0.001)
	assert_int(smears).is_greater(0)


func test_gore_burst_size_adds_central_stains() -> void:
	var gore := GoreSim.new(_feel({ "gore_droplets": 0, "gore_burst_size": 12.0 }), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT)
	assert_int(gore.stain_count()).is_equal(4)
	assert_float(gore.stain_sizes[0]).is_equal(12.0)


func test_gore_trail_spacing_paints_streaks_in_flight() -> void:
	var gore := GoreSim.new(
		_feel({ "gore_droplets": 1, "gore_trail_spacing": 5.0, "gore_flight_time": 1.0 }),
		64,
		256,
	)
	gore.burst(Vector2(400, 300), Vector2.RIGHT)
	_run(gore, 6)
	assert_int(gore.stain_count()).is_greater(0)
	assert_int(gore.droplet_count).is_equal(1)
	assert_float(gore.stain_ends[0].distance_to(gore.stain_positions[0])).is_greater_equal(5.0)


func test_gore_landing_stain_is_a_blob() -> void:
	var gore := GoreSim.new(_feel({ "gore_droplets": 1 }), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT)
	_run(gore, 20)
	assert_vector(gore.stain_ends[0]).is_equal(gore.stain_positions[0])


func test_gore_stains_overwrite_oldest_when_full() -> void:
	var gore := GoreSim.new(_feel({ "gore_droplets": 0, "gore_burst_size": 12.0 }), 64, 6)
	gore.burst(Vector2(100, 100), Vector2.RIGHT)
	gore.burst(Vector2(500, 300), Vector2.RIGHT)
	assert_int(gore.stain_count()).is_equal(6)
	assert_int(gore.stains_written).is_equal(8)
	assert_vector(gore.stain_positions[4]).is_equal(Vector2(500, 300))
	assert_float(gore.stain_positions[0].distance_to(Vector2(500, 300))).is_less(30.0)


func test_gore_zero_direction_sprays_all_round() -> void:
	var gore := GoreSim.new(_feel({ "gore_droplets": 40 }), 64, 256, 5)
	gore.burst(Vector2(400, 300), Vector2.ZERO)
	_run(gore, 3)
	var left: int = 0
	for i: int in gore.droplet_count:
		if gore.drop_positions[i].x < 400.0:
			left += 1
	assert_int(left).is_greater(5)


func test_gore_same_seed_same_stains() -> void:
	var a := GoreSim.new(_feel(), 64, 256, 9)
	var b := GoreSim.new(_feel(), 64, 256, 9)
	a.burst(Vector2(400, 300), Vector2.RIGHT)
	b.burst(Vector2(400, 300), Vector2.RIGHT)
	_run(a, 20)
	_run(b, 20)
	assert_vector(a.stain_positions[3]).is_equal(b.stain_positions[3])


func test_gore_clear_removes_droplets_and_stains() -> void:
	var gore := GoreSim.new(_feel({ "gore_burst_size": 10.0 }), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT)
	gore.clear()
	assert_int(gore.droplet_count).is_equal(0)
	assert_int(gore.stain_count()).is_equal(0)


func test_gore_quad_droplet_stretches_along_velocity() -> void:
	var t: Transform2D = GoreQuad.droplet(Vector2(10.4, 20.6), Vector2(0, 300), 4.0)
	assert_float(t.get_rotation()).is_equal_approx(PI / 2.0, 0.001)
	assert_float(t.get_scale().x).is_greater(t.get_scale().y)
	assert_vector(t.origin).is_equal(Vector2(10, 21))


func test_gore_quad_droplet_still_is_round() -> void:
	var t: Transform2D = GoreQuad.droplet(Vector2(10, 10), Vector2.ZERO, 4.0)
	assert_float(t.get_scale().x).is_equal_approx(t.get_scale().y, 0.001)


func test_gore_quad_droplet_tiny_size_is_at_least_one_pixel() -> void:
	assert_float(GoreQuad.droplet(Vector2(10, 10), Vector2.ZERO, 0.2).get_scale().y).is_greater_equal(
		1.0
	)


func test_gore_droplet_hitting_wall_splashes_bigger_blob_on_wall() -> void:
	var gore: GoreSim = _wall_burst()
	for i: int in gore.stain_count():
		var start: Vector2 = gore.stain_positions[i]
		if _grid.is_solid_at(start) and gore.stain_ends[i] == start:
			assert_float(gore.stain_sizes[i]).is_greater_equal(GoreSim.WALL_SPLASH)


func test_gore_burst_throws_requested_gibs() -> void:
	var gore := GoreSim.new(_feel(), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT, 3, 1)
	assert_int(gore.gib_count).is_equal(3)
	assert_int(gore.gib_sources[0]).is_equal(1)


func test_gore_burst_zero_gibs_throws_none() -> void:
	var gore := GoreSim.new(_feel(), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT)
	assert_int(gore.gib_count).is_equal(0)


func test_gore_gib_pool_full_drops_extra() -> void:
	var gore := GoreSim.new(_feel(), 64, 256, 0, 4)
	gore.burst(Vector2(400, 300), Vector2.RIGHT, 3)
	gore.burst(Vector2(400, 300), Vector2.RIGHT, 3)
	assert_int(gore.gib_count).is_equal(4)


func test_gore_gibs_land_and_are_reported_for_the_canvas() -> void:
	var gore := GoreSim.new(_feel(), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT, 2)
	_run(gore, 40)
	assert_int(gore.gib_count).is_equal(0)
	assert_int(gore.gib_landed_positions.size()).is_equal(2)


func test_gore_gibs_fly_along_hit_direction() -> void:
	var gore := GoreSim.new(_feel(), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT, 4)
	_run(gore, 5)
	for i: int in gore.gib_count:
		assert_float(gore.gib_positions[i].x).is_greater(400.0)


func test_gore_gib_stops_at_wall() -> void:
	var gore := GoreSim.new(_feel({ "gore_flight_time": 2.0, "gore_speed": 900.0 }), 64, 256)
	gore.burst(Vector2(900, 300), Vector2.RIGHT, 1) # Right wall starts at x = 928.
	_run(gore, 60)
	assert_float(gore.gib_landed_positions[0].x).is_less(928.0)


func test_gore_gib_regions_stay_inside_the_sprite() -> void:
	var size := Vector2(32, 32)
	for region: int in GoreSim.GIB_REGIONS:
		assert_bool(Rect2(Vector2.ZERO, size).encloses(GoreSim.gib_region(size, region))).is_true()


func test_gore_droplet_share_lone_kill_gets_full_burst() -> void:
	var feel: FeelDef = _feel({ "gore_droplets": 36, "gore_tick_droplets": 180 })
	assert_int(GoreSim.droplet_share(feel, 1)).is_equal(36)


func test_gore_droplet_share_under_budget_gets_full_burst() -> void:
	var feel: FeelDef = _feel({ "gore_droplets": 36, "gore_tick_droplets": 180 })
	assert_int(GoreSim.droplet_share(feel, 5)).is_equal(36)


func test_gore_droplet_share_mass_kill_stays_within_budget() -> void:
	var feel: FeelDef = _feel({ "gore_droplets": 36, "gore_tick_droplets": 180 })
	assert_int(GoreSim.droplet_share(feel, 10) * 10).is_less_equal(180)
	assert_int(GoreSim.droplet_share(feel, 10)).is_equal(18)


func test_gore_droplet_share_never_below_minimum() -> void:
	var feel: FeelDef = _feel({ "gore_droplets": 36, "gore_tick_droplets": 180 })
	assert_int(GoreSim.droplet_share(feel, 100)).is_equal(GoreSim.MIN_SHARE)


func test_gore_droplet_share_minimum_capped_by_gore_droplets() -> void:
	var feel: FeelDef = _feel({ "gore_droplets": 3, "gore_tick_droplets": 10 })
	assert_int(GoreSim.droplet_share(feel, 100)).is_equal(3)


func test_gore_droplet_share_zero_budget_means_no_limit() -> void:
	var feel: FeelDef = _feel({ "gore_droplets": 36, "gore_tick_droplets": 0 })
	assert_int(GoreSim.droplet_share(feel, 50)).is_equal(36)


func test_gore_droplet_share_no_kills_is_full() -> void:
	var feel: FeelDef = _feel({ "gore_droplets": 36, "gore_tick_droplets": 180 })
	assert_int(GoreSim.droplet_share(feel, 0)).is_equal(36)


func test_gore_burst_with_droplet_count_throws_that_many() -> void:
	var gore := GoreSim.new(_feel(), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT, 0, 0, 4)
	assert_int(gore.droplet_count).is_equal(4)


func test_gore_burst_droplet_count_capped_at_gore_droplets() -> void:
	var gore := GoreSim.new(_feel(), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT, 0, 0, 50)
	assert_int(gore.droplet_count).is_equal(10)


func test_gore_shared_burst_still_reports_its_landing() -> void:
	var gore := GoreSim.new(_feel(), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT, 0, 0, 1)
	_run(gore, 20)
	assert_int(gore.landings.size()).is_equal(1)


func test_gore_debris_throws_chunks_without_blood() -> void:
	var gore := GoreSim.new(_feel(), 64, 256)
	gore.debris(Vector2(400, 300), Vector2.RIGHT, 6, 9)
	assert_int(gore.gib_count).is_equal(6)
	assert_int(gore.gib_sources[5]).is_equal(9)
	assert_int(gore.droplet_count).is_equal(0)
	assert_int(gore.stain_count()).is_equal(0)


func test_gore_debris_zero_chunks_throws_none() -> void:
	var gore := GoreSim.new(_feel(), 64, 256)
	gore.debris(Vector2(400, 300), Vector2.ZERO, 0, 9)
	assert_int(gore.gib_count).is_equal(0)


func test_gore_no_amount_leaves_no_splats() -> void:
	var gore := GoreSim.new(_feel(), 64, 256)
	gore.burst(Vector2(400, 300), Vector2.RIGHT)
	assert_int(gore.splats.positions.size()).is_equal(0)


func test_gore_more_amount_leaves_more_splats_and_pieces() -> void:
	var some := GoreSim.new(_feel({ "gore_amount": 1 }), 64, 256)
	var most := GoreSim.new(_feel({ "gore_amount": 3 }), 64, 256)
	some.burst(Vector2(400, 300), Vector2.RIGHT, 3)
	most.burst(Vector2(400, 300), Vector2.RIGHT, 3)
	assert_int(most.splats.positions.size()).is_greater(some.splats.positions.size())
	assert_int(most.gib_count).is_greater(some.gib_count)


func test_gore_milk_creature_spills_milk_and_others_only_blood() -> void:
	var gore := GoreSim.new(_feel({ "gore_amount": 2, "gore_droplets": 40 }), 64, 256)
	gore.source_milk = PackedByteArray([0, 1])
	gore.burst(Vector2(400, 300), Vector2.RIGHT, 0, 0)
	assert_int(gore.drop_milk.slice(0, gore.droplet_count).count(1)).is_equal(0)
	assert_bool(_has_milk(gore)).is_false()
	gore.clear()
	gore.burst(Vector2(400, 300), Vector2.RIGHT, 0, 1)
	assert_int(gore.drop_milk.slice(0, gore.droplet_count).count(1)).is_greater(0)
	assert_bool(_has_milk(gore)).is_true()


func _has_milk(gore: GoreSim) -> bool:
	return gore.splats.cells.any(
		func(cell: Vector2i) -> bool:
			return cell.x >= GoreSplats.LOOKS,
	)


func test_gore_splat_is_not_thrown_through_a_wall() -> void:
	var gore := GoreSim.new(_feel({ "gore_amount": 1 }), 64, 256)
	gore.grid = _grid
	gore.burst(Vector2(915, 300), Vector2.RIGHT) # Right wall starts at x = 928.
	assert_int(gore.splats.cells[0].y).is_equal(GoreSplats.Kind.POOL)
	assert_vector(gore.splats.positions[0]).is_equal(Vector2(915, 300))


func test_gore_mass_kill_still_gives_every_kill_a_splat() -> void:
	var gore := GoreSim.new(_feel({ "gore_amount": 3 }), 64, 256)
	for k: int in 100:
		gore.burst(Vector2(400, 300), Vector2.RIGHT)
	assert_int(gore.splats.positions.size()).is_between(100, 100 + GoreSplats.MOST_PER_TICK)


func test_gore_each_way_to_kill_has_a_plan_for_every_amount() -> void:
	for how: int in GoreSplats.How.values():
		assert_int(GoreSplats.PLANS[how].size()).is_equal(3)


func test_gore_pellet_gun_kill_counts_as_scatter() -> void:
	var gun := WeaponDef.new()
	gun.pellets = 6
	assert_int(GoreSplats.how_of(GoreSplats.How.SHOT, gun)).is_equal(GoreSplats.How.SCATTER)
	assert_int(GoreSplats.how_of(GoreSplats.How.BLAST, gun)).is_equal(GoreSplats.How.BLAST)
	assert_int(GoreSplats.how_of(GoreSplats.How.SHOT, null)).is_equal(GoreSplats.How.SHOT)
