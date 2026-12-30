extends GdUnitTestSuite
## Bounty items on the floor are marked like a prize (Draft 101).


func _loot() -> GroundLoot:
	var level: RaidLoot = RaidLoot.new(GameData.catalog(), GameData.loot_rules(), 1)
	return level.ground


func test_glow_finds_each_bounty_item_and_nothing_else() -> void:
	var loot: GroundLoot = _loot()
	loot.add_piece(Vector2(10, 10), "scrap_plating", 1)
	loot.add_piece(Vector2(200, 40), "flight_recorder", 1)
	assert_array(Array(QuestGlow.spots_of(loot))).is_equal([Vector2(200, 40)])


func test_glow_empty_floor_has_none() -> void:
	assert_int(QuestGlow.spots_of(_loot()).size()).is_equal(0)


func test_bounty_items_have_a_beam() -> void:
	assert_bool(Rarity.has_beam(Rarity.QUEST)).is_true()
