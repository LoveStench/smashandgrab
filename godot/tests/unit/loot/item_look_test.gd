extends GdUnitTestSuite
## Draft 54: an item's shape says what it is.

var _catalog: ItemCatalog = GameData.catalog()


func test_shape_each_kind_has_its_own() -> void:
	var wanted := {
		"scrap_plating": ItemLook.Shape.PART,
		"rifle": ItemLook.Shape.WEAPON,
		"helmet_rare": ItemLook.Shape.GEAR,
		"heart_rare": ItemLook.Shape.IMPLANT,
		"maw_blueprint": ItemLook.Shape.BLUEPRINT,
		"flight_recorder": ItemLook.Shape.STORY,
	}
	for id: String in wanted:
		assert_int(ItemLook.shape(_catalog.item(id))).override_failure_message(id).is_equal(
			wanted[id]
		)


func test_category_stims_and_grenades_are_supplies() -> void:
	for item: ItemDef in _catalog.items.values():
		if item.kind in ["stim", "grenade"]:
			assert_str(ItemLook.category(item)).is_equal("supply")


func test_word_names_the_worn_slot_and_the_implant() -> void:
	assert_str(ItemLook.word(_catalog.item("boots_epic"))).is_equal("boots")
	assert_str(ItemLook.word(_catalog.item("lure_epic"))).is_equal("implant")
	assert_str(ItemLook.word(_catalog.item("scrap_plating"))).is_equal("crafting part")


func test_icon_frame_blueprint_shows_what_it_teaches() -> void:
	var blueprint: ItemDef = _catalog.item("maw_blueprint")
	assert_int(ItemLook.icon_frame(blueprint, _catalog)).is_equal(LootIcons.frame("maw"))


func test_atlas_has_a_frame_per_shape() -> void:
	var atlas: Texture2D = load(ItemLook.ATLAS)
	assert_int(SpriteBatch.frame_count(atlas)).is_equal(ItemLook.Shape.size())


func test_badge_all_filter_has_none() -> void:
	assert_object(ItemLook.badge("")).is_null()
	assert_object(ItemLook.badge("implant")).is_not_null()


func test_full_tags_show_only_refused_pieces_in_reach() -> void:
	var loot := GroundLoot.new(_catalog, GameData.loot_rules(), 1)
	loot.add_piece(Vector2(20, 0), "stim", 1)
	loot.add_piece(Vector2(400, 0), "stim", 1)
	loot.add_piece(Vector2(0, 20), "scrap_plating", 1)
	var tags: FullTags = auto_free(FullTags.new())
	tags.sync(loot, Vector2.ZERO)
	assert_int(tags.spots.size()).is_equal(0)
	loot.set_refused(["stim"])
	tags.sync(loot, Vector2.ZERO)
	assert_int(tags.spots.size()).is_equal(1)
	loot.set_refused([])
	tags.sync(loot, Vector2.ZERO)
	assert_int(tags.spots.size()).is_equal(0)


func test_set_refused_redraws_only_what_changed() -> void:
	var loot := GroundLoot.new(_catalog, GameData.loot_rules(), 1)
	loot.add_piece(Vector2(20, 0), "stim", 1)
	loot.add_piece(Vector2(0, 90), "scrap_plating", 1)
	loot.dirty.fill(0)
	loot.set_refused(["stim"])
	assert_int(loot.dirty[0]).is_equal(1)
	assert_int(loot.dirty[1]).is_equal(0)


func test_ground_shape_follows_a_piece_when_another_is_swapped() -> void:
	var loot := GroundLoot.new(_catalog, GameData.loot_rules(), 1)
	loot.add_piece(Vector2(20, 0), "rifle", 1)
	loot.add_piece(Vector2(0, 90), "stim", 1)
	loot._swap(0, 1)
	assert_int(loot.shapes[0]).is_equal(ItemLook.Shape.SUPPLY)
	assert_int(loot.shapes[1]).is_equal(ItemLook.Shape.WEAPON)


## Draft 84: every size of an icon has its own sheet, in the same order.
func test_loot_icons_every_sheet_holds_every_name() -> void:
	for step: int in LootIcons.SHEETS:
		var side: int = LootIcons.FRAME * step
		var wanted := Vector2(side * LootIcons.NAMES.size(), side)
		assert_vector(LootIcons.SHEETS[step].get_size()).is_equal(wanted)


func test_loot_icons_step_stays_among_the_sheets() -> void:
	assert_int(LootIcons.step(0.5)).is_equal(1)
	assert_int(LootIcons.step(3.0)).is_equal(3)
	assert_int(LootIcons.step(9.0)).is_equal(4)


func test_gun_looks_every_sheet_holds_every_name() -> void:
	for step: int in GunLooks.SHEETS:
		var side: Vector2 = Vector2(GunLooks.SIZE) * step
		var wanted := Vector2(side.x * GunLooks.NAMES.size(), side.y)
		assert_vector(GunLooks.SHEETS[step].get_size()).is_equal(wanted)
