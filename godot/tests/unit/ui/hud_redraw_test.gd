extends GdUnitTestSuite
## The HUD's plates and bars, the pods and the doors are drawn again only when they
## look different (performance pass, 2026-12-31): most frames nothing on them has changed.

var _drawn: int = 0


func _watch(item: CanvasItem) -> void:
	add_child(item)
	item.draw.connect(
		func() -> void:
			_drawn += 1,
	)
	await _frames()
	_drawn = 0


func _frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func test_hud_parts_filled_counts_whole_pixels() -> void:
	assert_int(HudParts.filled(102.0, 0.0)).is_equal(0)
	assert_int(HudParts.filled(102.0, 0.501)).is_equal(50)
	assert_int(HudParts.filled(102.0, 1.0)).is_equal(100)
	assert_int(HudParts.filled(102.0, 7.0)).is_equal(100)


func test_oxygen_bar_redraws_only_for_a_new_pixel_or_colour() -> void:
	var bar: OxygenBar = auto_free(OxygenBar.new())
	await _watch(bar)
	bar.set_oxygen(0.9999, false)
	await _frames()
	assert_int(_drawn).is_equal(0)
	bar.set_oxygen(0.5, false)
	await _frames()
	assert_int(_drawn).is_equal(1)
	bar.set_oxygen(0.5, true)
	await _frames()
	assert_int(_drawn).is_equal(2)


func test_health_bar_redraws_only_when_health_changes() -> void:
	var bar: HealthBar = auto_free(HealthBar.new())
	await _watch(bar)
	await _frames()
	assert_int(_drawn).is_equal(0)
	bar.health = 40
	await _frames()
	assert_int(_drawn).is_equal(1)


func test_rank_badge_redraws_only_when_the_meter_changes() -> void:
	var badge: RankBadge = auto_free(RankBadge.new())
	var meter: ThreatMeter = RaidRun.new(RaidDef.new(), [Vector2.ZERO], 1).threat
	badge.show_rank(meter)
	await _watch(badge)
	badge.show_rank(meter)
	await _frames()
	assert_int(_drawn).is_equal(0)
	meter.lock()
	badge.show_rank(meter)
	await _frames()
	assert_int(_drawn).is_equal(1)


func test_pod_plate_redraws_only_when_its_line_or_bar_moves() -> void:
	var pods := PodSet.new([Vector2(100, 100)], RaidDef.new())
	pods.start(0)
	var plate: PodPlate = auto_free(PodPlate.new())
	plate.show_pod(pods)
	await _watch(plate)
	plate.show_pod(pods)
	await _frames()
	assert_int(_drawn).is_equal(0)
	pods.tick(pods.seconds_left() * 0.5, Vector2.ZERO)
	plate.show_pod(pods)
	await _frames()
	assert_int(_drawn).is_equal(1)


func test_vignette_pulses_without_drawing_again() -> void:
	var vignette: AngeredVignette = auto_free(AngeredVignette.new())
	vignette.set_active(true)
	await _watch(vignette)
	var before: float = vignette.self_modulate.a
	vignette.set_active(true)
	vignette._process(0.2)
	await _frames()
	assert_int(_drawn).is_equal(0)
	assert_float(vignette.self_modulate.a).is_not_equal(before)


func test_pod_view_is_still_until_a_pod_is_called() -> void:
	var pods := PodSet.new([Vector2(100, 100)], RaidDef.new())
	var view: PodView = auto_free(PodView.new())
	view.sync(pods, 96.0, PodSet.NONE, 0.0)
	await _watch(view)
	view.sync(pods, 96.0, PodSet.NONE, 0.1)
	await _frames()
	assert_int(_drawn).is_equal(0)
	view.sync(pods, 96.0, 0, 0.1)
	await _frames()
	assert_int(_drawn).is_equal(1)
	pods.start(0)
	view.sync(pods, 96.0, 0, 0.1)
	await _frames()
	assert_int(_drawn).is_equal(2)


func test_bulkhead_view_draws_while_a_door_moves_or_is_hit_then_rests() -> void:
	var grid: RoomGrid = RoomGrid.from_rows(
		PackedStringArray(["#########", "#.......#", "#########"]),
	)
	var def := RaidDef.new()
	def.bulkhead_reach = 64.0
	var groups: Array[Array] = [[Vector2i(4, 1)]]
	var doors := Bulkheads.new(grid, def, groups)
	var view: BulkheadView = auto_free(BulkheadView.new())
	view.anim_seconds = 0.2
	view.sync(doors, -1, 0.0)
	await _watch(view)
	view.sync(doors, -1, 0.1)
	await _frames()
	assert_int(_drawn).is_equal(0)
	doors.toggle_nearest(RoomGrid.cell_center(Vector2i(3, 1)), null, Vector2(-999, -999), 9.0)
	for k: int in 6:
		view.sync(doors, -1, 0.1)
		await _frames()
	assert_int(_drawn).is_between(3, 5)
	_drawn = 0
	doors.hp[0] -= 1.0
	view.sync(doors, -1, 0.1)
	await _frames()
	assert_int(_drawn).is_equal(1)
