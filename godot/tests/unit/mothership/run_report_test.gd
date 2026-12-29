extends GdUnitTestSuite
## The receipt on the deck (Draft 70).


func _report(extracted: bool) -> RunReport:
	var made := RunReport.new()
	made.extracted = extracted
	made.bits = 1200
	made.kills = 40
	return made


func test_report_total_adds_what_came_home() -> void:
	var report: RunReport = _report(true)
	report.recycled = 100
	report.refund = 50
	assert_str(report.total_text()).is_equal("+1,350")


func test_report_death_loses_the_bits_and_names_the_cause() -> void:
	var report: RunReport = _report(false)
	report.cause = "oxygen"
	assert_str(report.total_text()).is_equal("-1,200")
	assert_str(report.head()).is_equal("SUFFOCATED")


func test_report_unknown_cause_still_has_a_head() -> void:
	var report: RunReport = _report(false)
	report.cause = "a new way to die"
	assert_str(report.head()).is_equal("WRITTEN OFF")


func test_report_best_items_are_best_first_and_once_each() -> void:
	var catalog: ItemCatalog = GameData.catalog()
	var report: RunReport = _report(true)
	report.item_ids = ["scrap_plating", "shotgun", "scrap_plating", "helmet_epic", "no_such_thing"]
	var ids: Array = report.best_items(catalog).map(
		func(item: ItemDef) -> String:
			return item.id,
	)
	assert_array(ids).is_equal(["helmet_epic", "shotgun", "scrap_plating"])


func test_report_ids_of_kit_has_guns_and_mods_but_no_freebie() -> void:
	var kit := RunKit.new()
	var gun: PodSlot = PodSlot.make(1, "shotgun", 1)
	gun.mods = PackedStringArray(["scorcher"])
	kit.guns = [gun, null]
	assert_array(Array(RunReport.ids_of(kit))).is_equal(["shotgun", "scorcher"])
	kit.freebie = true
	assert_array(Array(RunReport.ids_of(kit))).is_empty()
	assert_array(Array(RunReport.ids_of(null))).is_empty()
