extends GdUnitTestSuite
## The receipt's lines: what is in the recycler by kind, and what it brings.


func _sort(ids: Array[String]) -> PodSort:
	var haul := RaidHaul.new()
	for id: String in ids:
		haul.add_item(id, 2)
	var sort := PodSort.new(haul, GameData.catalog(), GameData.pod(), 60)
	sort.move(sort.in_place(PodSort.POD), PodSort.RECYCLER)
	return sort


func test_sale_lines_empty_recycler_has_no_rows() -> void:
	assert_array(SaleLines.rows(_sort([]))).is_empty()


func test_sale_lines_same_kind_shares_a_row() -> void:
	var rows: Array[PackedStringArray] = SaleLines.rows(_sort(["scrap_plating", "gyro_core"]))
	assert_int(rows.size()).is_equal(1)
	assert_str(rows[0][0]).is_equal("Parts x4")


func test_sale_lines_rows_add_up_to_the_total() -> void:
	var sort: PodSort = _sort(["scrap_plating", "smg", "gyro_core"])
	var sum: int = 0
	for row: PackedStringArray in SaleLines.rows(sort):
		sum += int(row[1])
	assert_int(sum).is_equal(sort.recycle_value())
	assert_str(SaleLines.total(sort)).starts_with("+")


func test_sale_lines_every_filter_kind_has_a_name() -> void:
	for kind: String in KindFilter.KINDS.values():
		if not kind.is_empty():
			assert_bool(SaleLines.PLURALS.has(kind)).is_true()
			assert_str(KindFilter.name_of(kind)).is_not_empty()


func test_kind_filter_all_has_no_name() -> void:
	assert_str(KindFilter.name_of("")).is_empty()
