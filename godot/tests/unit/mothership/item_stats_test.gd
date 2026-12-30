extends GdUnitTestSuite
## An item in bars (Draft 70).

var _catalog: ItemCatalog = GameData.catalog()


func _slot(id: String) -> PodSlot:
	return PodSlot.make(1, id, 1)


func test_item_stats_gun_marks_what_it_would_replace() -> void:
	var rows: Array[ItemStats.Row] = ItemStats.rows(_slot("shotgun"), _slot("smg"), _catalog)
	assert_str(rows[0].name).is_equal("Damage")
	assert_float(rows[0].was).is_greater_equal(0.0)
	rows = ItemStats.rows(_slot("shotgun"), null, _catalog)
	assert_float(rows[0].was).is_less(0.0)


func test_item_stats_a_part_has_no_bars() -> void:
	assert_array(ItemStats.rows(_slot("scrap_plating"), null, _catalog)).is_empty()


func test_item_stats_a_mod_has_a_line_of_words() -> void:
	assert_array(ItemStats.rows(_slot("scorcher"), null, _catalog)).is_empty()
	assert_str(ItemStats.line(_slot("scorcher"), _catalog)).is_not_empty()


func test_item_stats_bars_stay_on_their_rail() -> void:
	for item: ItemDef in _catalog.items.values():
		for row: ItemStats.Row in ItemStats.rows(_slot(item.id), null, _catalog):
			assert_float(row.share).override_failure_message(item.id).is_between(0.0, 1.0)


func test_item_stats_every_gear_piece_shows_something() -> void:
	for item: ItemDef in _catalog.items.values():
		if item.kind == "gear":
			var rows: Array[ItemStats.Row] = ItemStats.rows(_slot(item.id), null, _catalog)
			assert_array(rows).override_failure_message(item.id).is_not_empty()


func test_item_stats_type_line_names_rarity_and_kind() -> void:
	assert_str(ItemStats.type_line(_catalog.item("shotgun"))).is_equal("Rare gun")
	assert_str(ItemStats.type_line(_catalog.item("flight_recorder"))).is_equal("Bounty Item")


func test_item_stats_worn_for_gear_is_the_same_slot() -> void:
	var profile: Profile = TestProgress.profile(0, { "helmet_rare": 1 })
	Wardrobe.wear(profile, 0, profile.stash.slots[0].uid, _catalog)
	var epic: ItemDef = _catalog.item("helmet_epic")
	assert_str(ItemStats.worn_for(profile, epic, _catalog).item_id).is_equal("helmet_rare")
	assert_object(ItemStats.worn_for(profile, _catalog.item("boots_common"), _catalog)).is_null()
	assert_object(ItemStats.worn_for(profile, _catalog.item("scrap_plating"), _catalog)).is_null()


func test_item_stats_every_gear_name_fits_its_column() -> void:
	for stat: String in ItemStats.GEAR:
		var about: Array = ItemStats.GEAR[stat]
		var wide: float = Ink.wide(str(about[0]))
		assert_float(wide).override_failure_message("%s is %d wide" % [about[0], wide]).is_less_equal(
			ItemCard.NAME_W
		)


func test_item_stats_a_piece_shows_only_what_it_gives() -> void:
	var piece: PodSlot = PodSlot.make(1, "nerve_epic", 1)
	piece.buffs = ["oxygen", "wind", "pop"]
	assert_int(ItemStats.rows(piece, null, _catalog).size()).is_equal(4)
	assert_str(FitText.about(piece, null, _catalog)).not_contains("Dashing through")
