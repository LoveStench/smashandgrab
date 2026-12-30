extends GdUnitTestSuite
## The plate of the life pod you set off (Draft 98).


func _pods() -> PodSet:
	return PodSet.new([Vector2(100, 100)], RaidDef.new())


func _plate() -> PodPlate:
	var plate: PodPlate = auto_free(PodPlate.new())
	plate.size = Vector2(240, 42)
	plate.visible = false
	add_child(plate)
	return plate


func test_pod_plate_counting_names_the_seconds_and_fills() -> void:
	var pods: PodSet = _pods()
	pods.start(0)
	var half: float = pods.seconds_left() * 0.5
	pods.tick(half, Vector2.ZERO)
	var plate: PodPlate = _plate()
	plate.show_pod(pods)
	assert_bool(plate.visible).is_true()
	assert_str(plate.text).is_equal("LIFE POD READY IN %d" % ceili(half))
	assert_float(plate.share).is_equal_approx(0.5, 0.01)


func test_pod_plate_ready_is_full() -> void:
	var pods: PodSet = _pods()
	pods.start(0)
	pods.tick(pods.seconds_left() + 0.1, Vector2.ZERO)
	var plate: PodPlate = _plate()
	plate.show_pod(pods)
	assert_str(plate.text).is_equal("LIFE POD READY")
	assert_float(plate.share).is_equal(1.0)


func test_pod_plate_in_the_zone_says_boarding() -> void:
	var pods: PodSet = _pods()
	pods.start(0)
	pods.tick(pods.seconds_left() + 0.1, Vector2.ZERO)
	pods.tick(0.01, pods.zone_origin(0))
	var plate: PodPlate = _plate()
	plate.show_pod(pods)
	assert_str(plate.text).is_equal("BOARDING")
