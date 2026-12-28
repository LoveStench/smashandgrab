extends GdUnitTestSuite
## A line of AVAILABLE HULKS (Draft 69): the name, the difficulty and two marks.

var _line: HulkBoard.Line
var _content: LevelContent


func before_test() -> void:
	_content = GameData.level_content()
	_line = auto_free(HulkBoard.Line.new())
	_line.size = Vector2(404, HulkBoard.STEP)
	add_child(_line)


func _hulk(called: String, difficulty: DifficultyDef) -> HulkDef:
	var hulk := HulkDef.new()
	hulk.name = called
	hulk.difficulty = difficulty
	return hulk


func test_hulk_line_shows_its_marks() -> void:
	var easy: DifficultyDef = _content.difficulties[0]
	_line.show_hulk(_hulk("Long Vigil", easy), true, "Spitters")
	for words: String in ["Long Vigil", easy.name, "Quest", "Spitters"]:
		assert_str(_line.text_shown()).contains(words)


func test_hulk_line_with_no_marks_says_nothing_of_them() -> void:
	_line.show_hulk(_hulk("Long Vigil", _content.difficulties[0]), true, "Spitters")
	_line.show_hulk(_hulk("Long Vigil", _content.difficulties[0]), false, "")
	assert_str(_line.text_shown()).not_contains("Quest")
	assert_str(_line.text_shown()).not_contains("Spitters")


func test_hulk_line_longest_words_do_not_touch() -> void:
	for difficulty: DifficultyDef in _content.difficulties:
		for kind: InfestationDef in _content.infestations.kinds.values():
			_line.show_hulk(_hulk("Ashen Cartographer", difficulty), true, kind.name)
			assert_bool(_line.words_apart()).is_true()
