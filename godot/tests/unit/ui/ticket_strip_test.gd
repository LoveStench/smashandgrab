extends GdUnitTestSuite
## The strip along the foot of the LAUNCH BAY: its words stay clear of its
## buttons (owner report, 2026-12-28).

var _strip: TicketStrip


func before_test() -> void:
	_strip = auto_free(TicketStrip.new())
	_strip.size = Vector2(520, 62)
	add_child(_strip)


## The first pair of a label and a button that touch, or "".
func _touching() -> String:
	for label: Node in _strip.find_children("*", "Label", false, false):
		var words := label as Label
		if not words.visible or words.text.is_empty():
			continue
		var box: Rect2 = words.get_rect()
		if box.end.x > _strip.size.x:
			return "%s runs off" % words.text
		for button: Node in _strip.find_children("*", "Button", false, false):
			if (button as Button).visible and box.intersects((button as Button).get_rect()):
				return "%s under %s" % [words.text, (button as Button).text]
	return ""


func test_strip_item_words_stay_clear_of_the_buttons() -> void:
	for item: ItemDef in GameData.catalog().items.values():
		var lines := PackedStringArray([item.flavour + item.flavour, item.flavour])
		_strip.show_item(
			item.name + " x2",
			item.rarity,
			UiStyle.BRAND,
			"you have 1,250",
			lines,
			true,
			TicketStrip.TOSS,
		)
		assert_str(_touching()).is_empty()


func test_strip_long_news_stays_clear_of_its_button() -> void:
	_strip.show_plain("W".repeat(LoadUp.LOUD), PackedStringArray(), UiStyle.BRAND, "BUY 1250")
	assert_str(_touching()).is_empty()


func test_strip_short_name_is_shown_whole() -> void:
	_strip.show_item(
		"Scrap plating x2",
		"common",
		UiStyle.BRAND,
		"you have 10",
		PackedStringArray(["For the bench.", ""]),
		false,
		20,
	)
	var title: Label = _strip.find_children("*", "Label", false, false)[0]
	assert_str(title.text).is_equal("SCRAP PLATING X2")
	assert_float(title.size.x).is_greater(100.0)
