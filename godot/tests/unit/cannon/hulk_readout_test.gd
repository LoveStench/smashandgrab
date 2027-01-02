extends GdUnitTestSuite
## HulkReadout (DESIGN §2, Drafts 43-44): the readout text, the quest marker
## and the clocks.

var _content: LevelContent


func before() -> void:
	_content = GameData.level_content()


func _named(id: String) -> DifficultyDef:
	for def: DifficultyDef in _content.difficulties:
		if def.id == id:
			return def
	return DifficultyDef.new()


func _hulk(biomes: Array, event: bool = false) -> HulkDef:
	var hulk: HulkDef = HulkDef.make(
		"Ninth Lantern",
		PackedStringArray(biomes),
		Vector2i(6, 5),
		_named("easy"),
		5,
	)
	hulk.is_event = event
	return hulk


func test_readout_clock_under_an_hour_is_minutes_and_seconds() -> void:
	assert_str(HulkReadout.clock(1421)).is_equal("23:41")


func test_readout_clock_over_an_hour_has_hours() -> void:
	assert_str(HulkReadout.clock(4325)).is_equal("1:12:05")


func test_readout_clock_zero_and_negative_read_zero() -> void:
	assert_array([HulkReadout.clock(0), HulkReadout.clock(-30)]).is_equal(["0:00", "0:00"])


func test_readout_says_the_best_loot() -> void:
	assert_str(HulkReadout.best_loot(_hulk(["flesh"]))).is_equal("Loot up to RARE")


func test_readout_lines_name_biomes_size_difficulty_and_loot() -> void:
	var lines: PackedStringArray = HulkReadout.lines(_hulk(["industrial", "flesh"]), _content, 0)
	assert_str(lines[0]).is_equal("Industrial, Flesh")
	assert_str(lines[1]).is_equal("6 x 5 rooms")
	assert_str(lines[2]).is_equal("Difficulty: Easy")
	assert_str(lines[3]).is_equal("Loot up to RARE")


func test_readout_event_hulk_says_when_it_leaves() -> void:
	var lines: PackedStringArray = HulkReadout.lines(_hulk(["flesh"], true), _content, 4325)
	assert_str(lines[1]).contains("EVENT, leaves in 1:12:05")


func test_readout_quest_marker_on_a_hulk_with_an_accepted_quests_biome() -> void:
	var quest: QuestDef = _content.quests.values()[0]
	_content.available_quests.clear()
	_content.done_quests.clear()
	assert_bool(HulkReadout.has_quest(_hulk([quest.biome]), _content)).is_true()


func test_readout_no_quest_marker_while_the_quest_is_only_available() -> void:
	var quest: QuestDef = _content.quests.values()[0]
	_content.available_quests[quest.id] = true
	assert_bool(HulkReadout.has_quest(_hulk([quest.biome]), _content)).is_false()
	_content.available_quests.clear()


func test_readout_no_quest_marker_without_the_biome() -> void:
	var asked: Array = _content.quests.values().map(
		func(quest: QuestDef) -> String:
			return quest.biome,
	)
	var others: Array = Array(_content.implemented_biomes()).filter(
		func(b: String) -> bool:
			return not asked.has(b),
	)
	assert_bool(HulkReadout.has_quest(_hulk(others), _content)).is_false()


## Stage 8: the lines the Spacers sell.
func test_readout_scan_lines_say_who_sells_them_until_bought() -> void:
	var numbers: ProgressionDef = GameData.progression().def
	var hulk: HulkDef = _hulk(["flesh"])
	for line: String in HulkReadout.scan_lines(hulk, _content, Upgrades.new(), numbers):
		assert_str(line).ends_with(HulkReadout.LOCKED)
	var upgrades := Upgrades.new()
	for effect: String in ["readout_enemies", "readout_elites", "readout_nests", "readout_loot"]:
		upgrades.add(TestProgress.node(effect, 1, effect, 1.0))
	var lines: PackedStringArray = HulkReadout.scan_lines(hulk, _content, upgrades, numbers)
	assert_str(lines[0]).contains("swarmers")
	assert_str(lines[1]).is_equal("Elites: none")
	var rooms: int = roundi(hulk.width_slots * hulk.height_slots * _content.gen.fill)
	assert_str(lines[2]).contains(str(_content.gen.nests_for(hulk.danger, rooms)))
	assert_str(lines[3]).contains("-")


func test_readout_loot_range_grows_with_the_hulk() -> void:
	var numbers := ProgressionDef.new()
	numbers.loot_per_room = 100.0
	numbers.loot_spread = 0.5
	var hulk: HulkDef = _hulk(["flesh"])
	var worth: float = 30 * _content.gen.fill * 100.0
	assert_str(HulkReadout.loot_range(hulk, _content, numbers)).is_equal(
		"%s-%s"
		% [
			MothershipScreen.group(roundi(worth * 0.05) * 10),
			MothershipScreen.group(roundi(worth * 0.15) * 10),
		]
	)


## Draft 57: nothing is prismatic, so the card must not promise it.
func test_best_loot_never_promises_a_rarity_no_item_has() -> void:
	var hulk: HulkDef = _hulk(["flesh"])
	hulk.difficulty = DifficultyDef.from_dict({ "top_rarity": "prismatic" })
	assert_str(HulkReadout.best_loot(hulk)).is_equal("Loot up to EPIC")


## Bug 2026-12-24: every hover read all the item files again, a 140 ms hitch.
func test_readout_uses_the_catalog_loaded_once() -> void:
	var first: ItemCatalog = Session.catalog()
	HulkReadout.best_loot(_hulk(["flesh"]))
	assert_object(Session.catalog()).is_same(first)
	var start: int = Time.get_ticks_usec()
	for k: int in 10:
		HulkReadout.best_loot(_hulk(["flesh"]))
	assert_int(Time.get_ticks_usec() - start).is_less(100_000)


## Bug 2026-12-24: a called hulk's extra line pushed its loot line off.
func test_readout_called_hulk_still_shows_its_loot() -> void:
	var hulk: HulkDef = _hulk(["flesh"])
	hulk.called_by = HulkSummon.MINOR
	var readout: CannonReadout = auto_free(CannonReadout.new())
	add_child(readout)
	var lines: PackedStringArray = HulkReadout.lines(hulk, Session.level_content(), 0)
	readout.show_hulk(hulk, lines, false)
	assert_array(Array(readout.row_texts())).contains([HulkReadout.best_loot(hulk)])


## Draft 68: what a hulk holds and what it is full of, before you fire.
func test_readout_names_the_prize_and_the_infestation() -> void:
	var hulk: HulkDef = _hulk(["flesh"])
	hulk.prize = PrizeDef.HEART
	hulk.infestation = "drifters"
	var lines: PackedStringArray = HulkReadout.lines(hulk, _content, 0)
	assert_str(lines[2]).is_equal("Difficulty: Easy, full of drifters")
	assert_str(lines[3]).is_equal("Prize: The Heart")


func test_readout_longest_hulk_fits_the_rows() -> void:
	var hulk: HulkDef = _hulk(["industrial", "flesh"])
	hulk.prize = PrizeDef.VAULT
	hulk.called_by = HulkSummon.MINOR
	assert_int(HulkReadout.lines(hulk, _content, 0).size()).is_less_equal(CannonReadout.ROWS)


## Draft 69: the launch bay only names hulks, so the readout explains them.
func test_readout_tips_say_what_the_prize_and_the_infestation_do() -> void:
	var hulk: HulkDef = _hulk(["flesh"])
	hulk.prize = PrizeDef.HEART
	hulk.infestation = "drifters"
	var tips: PackedStringArray = HulkReadout.tips(hulk, _content)
	assert_int(tips.size()).is_equal(CannonReadout.TIPS)
	assert_str(tips[0]).contains(_content.prizes.prizes[PrizeDef.HEART].tip)
	assert_str(tips[1]).contains(_content.infestations.kinds["drifters"].tip)
	hulk.infestation = ""
	assert_int(HulkReadout.tips(hulk, _content).size()).is_equal(1)


func test_readout_says_you_are_hunted_where_a_ritual_asked_for_it() -> void:
	var content: LevelContent = GameData.level_content()
	var summon: HulkSummon = HulkSummon.make(5, "extreme", ["flesh"], HulkSummon.HUNTED)
	var words: String = "\n".join(HulkReadout.lines(HulkSet.summoned(content, summon), content, 0))
	assert_str(words).contains("You are hunted here")
	assert_str(words).not_contains("Called by")
