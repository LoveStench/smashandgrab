extends GdUnitTestSuite
## The item ticket (Draft 70): about the item, and nothing about you.

var _catalog: ItemCatalog = GameData.catalog()


func _card(flat: bool = false) -> ItemCard:
	var card: ItemCard = auto_free(ItemCard.new())
	card.lies_flat = flat
	add_child(card)
	return card


func test_item_card_null_hides_it() -> void:
	var card: ItemCard = _card()
	card.show_item(PodSlot.make(1, "shotgun", 1), _catalog)
	assert_bool(card.visible).is_true()
	card.show_item(null, _catalog)
	assert_bool(card.visible).is_false()
	assert_str(card.text()).is_empty()


func test_item_card_says_nothing_of_need_have_or_flavour() -> void:
	var card: ItemCard = _card()
	for item: ItemDef in _catalog.items.values():
		if item.is_run_power():
			continue
		card.show_item(PodSlot.make(1, item.id, 1), _catalog)
		assert_str(card.text()).contains(item.name)
		# "Raw spare heart" is a name, not a word about you.
		var about: String = card.text().replace(item.name, "")
		for word: String in ["you have", "For the", "spare"]:
			assert_str(about).not_contains(word)
		if not item.flavour.is_empty():
			assert_str(card.text()).not_contains(item.flavour)


## Bug while building Draft 70: on the pod screen its name ran out of the box.
func test_item_card_keeps_the_width_its_scene_gives_it() -> void:
	var pod: PodScreen = auto_free(load("res://scenes/ui/pod_screen.tscn").instantiate())
	assert_float((pod.get_node("Ticket") as ItemCard).size.x).is_equal(496.0)
	assert_float(_card().size.x).is_equal(232.0)
