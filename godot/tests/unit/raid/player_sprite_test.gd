extends GdUnitTestSuite


func test_frame_at_standing_is_the_first_frame() -> void:
	assert_int(PlayerSprite.frame_at(false, false, 3.0)).is_equal(PlayerSprite.STAND)


func test_frame_at_running_loops_the_run() -> void:
	var seen: Dictionary = { }
	for k: int in 40:
		seen[PlayerSprite.frame_at(true, false, k * 0.05)] = true
	assert_array(seen.keys()).contains_exactly_in_any_order([1, 2, 3, 4])


func test_frame_at_boosters_burn_only_in_a_dash() -> void:
	for k: int in 40:
		assert_int(PlayerSprite.frame_at(true, true, k * 0.05)).is_greater_equal(
			PlayerSprite.DASH_FROM
		)
		assert_int(PlayerSprite.frame_at(true, false, k * 0.05)).is_less(PlayerSprite.DASH_FROM)


func test_sheet_has_every_frame() -> void:
	var sheet: Texture2D = load("res://assets/art/raid/player.png")
	var frames: int = PlayerSprite.DASH_FROM + PlayerSprite.DASH_FRAMES
	var rows: int = WeaponDef.HELD.size() + 1
	assert_vector(sheet.get_size()).is_equal(Vector2(frames, rows) * 64.0)


func _gun(held: String) -> WeaponDef:
	var gun := WeaponDef.new()
	gun.held = held
	return gun


func test_row_of_follows_the_gun_in_hand() -> void:
	for k: int in WeaponDef.HELD.size():
		assert_int(PlayerSprite.row_of([_gun(WeaponDef.HELD[k])] as Array[WeaponDef])).is_equal(k)


func test_row_of_a_pair_is_the_last_row() -> void:
	var pair: Array[WeaponDef] = [_gun("smg"), _gun("pistol")]
	assert_int(PlayerSprite.row_of(pair)).is_equal(WeaponDef.HELD.size())


func test_row_of_empty_hands_is_the_rifle() -> void:
	var none: Array[WeaponDef] = [null]
	assert_int(PlayerSprite.row_of(none)).is_equal(WeaponDef.HELD.find("rifle"))
	assert_int(PlayerSprite.row_of([] as Array[WeaponDef])).is_equal(WeaponDef.HELD.find("rifle"))


func test_every_gun_says_how_it_is_held() -> void:
	for file: String in DirAccess.get_files_at("res://data/weapons"):
		var data: Dictionary = GameData.read_json("res://data/weapons/" + file, PackedStringArray())
		assert_array(WeaponDef.HELD).override_failure_message(file).contains([data.get("held", "")])
