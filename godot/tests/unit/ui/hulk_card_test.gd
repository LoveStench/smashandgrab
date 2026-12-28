extends GdUnitTestSuite
## A hulk's card on LOAD UP names its prize and what it is full of (Draft 68).

var _card: HulkCard
var _content: LevelContent


func before_test() -> void:
	_content = GameData.level_content()
	_card = auto_free(HulkCard.new())
	add_child(_card)


func test_hulk_card_shows_prize_and_infestation() -> void:
	_card.show_prize(_content.prizes.prizes[PrizeDef.VAULT])
	_card.show_infestation(_content.infestations.kinds["spitters"])
	assert_str(_card.text_shown()).contains("Specimen vault")
	assert_str(_card.text_shown()).contains("Spitters")


func test_hulk_card_with_neither_says_nothing_of_them() -> void:
	_card.show_infestation(_content.infestations.kinds["spitters"])
	_card.show_prize(null)
	_card.show_infestation(null)
	assert_str(_card.text_shown()).not_contains("Prize")
	assert_str(_card.text_shown()).not_contains("Spitters")


func test_hulk_card_longest_prize_and_infestation_do_not_touch() -> void:
	for prize: PrizeDef in _content.prizes.prizes.values():
		for kind: InfestationDef in _content.infestations.kinds.values():
			_card.show_prize(prize)
			_card.show_infestation(kind)
			assert_bool(_card.words_apart()).is_true()
