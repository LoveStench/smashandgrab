extends GdUnitTestSuite
## The deck's list of bounties (Draft 106).


func test_every_bounty_name_fits_its_row() -> void:
	for side: SideQuestDef in GameData.progression().side_quests:
		var most: int = side.objective.count
		var far: String = "%d/%d" % [maxi(most - 1, 0), most]
		assert_float(Ink.wide(side.name)).override_failure_message(side.name).is_less_equal(
			BountyList.room_for(far),
		)
