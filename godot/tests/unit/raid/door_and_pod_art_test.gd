extends GdUnitTestSuite
## Which pictures bit doors and life pods show (Draft 81).


func test_piece_of_full_door_is_each_tile_in_turn() -> void:
	for k: int in 4:
		assert_int(BitDoorView.piece_of(k, 4)).is_equal(k)


func test_piece_of_short_door_keeps_both_ends() -> void:
	assert_int(BitDoorView.piece_of(0, 2)).is_equal(0)
	assert_int(BitDoorView.piece_of(1, 2)).is_equal(3)
	assert_int(BitDoorView.piece_of(0, 1)).is_equal(0)


func test_piece_of_long_door_stays_on_the_picture() -> void:
	for k: int in 7:
		assert_int(BitDoorView.piece_of(k, 7)).is_between(0, 3)


func test_bit_door_frames_shut_half_open() -> void:
	var grid := RoomGrid.from_rows(PackedStringArray(["###", ".B.", "###"]))
	var doors := BitDoors.new(grid, [[Vector2i(1, 1)]], 10)
	var view: BitDoorView = auto_free(BitDoorView.new())
	view.sync(doors, -1, 0.1)
	assert_int(view.frame_of(0)).is_equal(0)
	var haul := RaidHaul.new()
	haul.add_bits(10)
	doors.try_open(0, haul)
	view.sync(doors, -1, 0.05)
	assert_int(view.frame_of(0)).is_equal(1)
	view.sync(doors, -1, 1.0)
	assert_int(view.frame_of(0)).is_equal(2)


func test_pod_look_waiting_called_and_ready() -> void:
	assert_int(PodView.look_of(false, false, 0.0)).is_equal(0)
	assert_int(PodView.look_of(false, true, 0.0)).is_equal(0)
	assert_int(PodView.look_of(true, false, 0.0)).is_equal(1)
	assert_int(PodView.look_of(true, false, 0.3)).is_equal(2)
	assert_int(PodView.look_of(true, true, 0.3)).is_equal(3)


func test_pod_flat_look_has_one_called_picture() -> void:
	assert_array([0, 1, 2, 3].map(PodView.flat_look)).is_equal([0, 1, 1, 2])
