extends GdUnitTestSuite
## The flavour line under an item's name in the hover boxes.


func test_item_text_flavour_line_shows_the_flavour_muted() -> void:
	var def := ItemDef.new()
	def.flavour = "Still warm."
	var line: String = ItemText.flavour_line(def)
	assert_str(line).contains("Still warm.")
	assert_str(line).starts_with("[color=#%s]" % ItemText.FLAVOUR_COLOR.to_html(false))


func test_item_text_flavour_line_empty_without_flavour() -> void:
	assert_str(ItemText.flavour_line(ItemDef.new())).is_empty()
