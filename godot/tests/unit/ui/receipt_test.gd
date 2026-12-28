extends GdUnitTestSuite
## The receipt part: it prints line by line, and its paper fits its lines.


func _receipt() -> Receipt:
	var made: Receipt = auto_free(Receipt.new())
	made.size = Vector2(232, 230)
	add_child(made)
	made.set_process(false)
	return made


func _rows(count: int) -> Array[PackedStringArray]:
	var made: Array[PackedStringArray] = []
	for k: int in count:
		made.append(PackedStringArray(["Parts x%d" % k, "1"]))
	return made


func test_receipt_show_sum_is_up_at_once() -> void:
	var receipt: Receipt = _receipt()
	receipt.show_sum(_rows(3), "+3")
	assert_bool(receipt.is_printing()).is_false()


func test_receipt_print_sum_finishes_after_its_lines() -> void:
	var receipt: Receipt = _receipt()
	receipt.print_sum(_rows(3), "+3")
	assert_bool(receipt.is_printing()).is_true()
	receipt._process(UiStyle.RECEIPT_LINE * 5.0)
	assert_bool(receipt.is_printing()).is_false()


func test_receipt_paper_grows_with_its_lines_and_stops_at_its_size() -> void:
	var receipt: Receipt = _receipt()
	receipt.show_sum(_rows(1), "+1")
	var short: float = receipt.length()
	receipt.show_sum(_rows(4), "+4")
	assert_float(receipt.length()).is_greater(short)
	receipt.show_sum(_rows(60), "+60")
	assert_float(receipt.length()).is_less_equal(receipt.size.y)


func test_receipt_without_its_head_is_shorter() -> void:
	var receipt: Receipt = _receipt()
	receipt.show_sum(_rows(3), "+3")
	var tall: float = receipt.length()
	receipt.headed = false
	assert_float(receipt.length()).is_equal(tall - Receipt.HEAD_TALL)
