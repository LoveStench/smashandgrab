extends GdUnitTestSuite
## AVAILABLE HULKS on the launch bay (Draft 70): pips for the difficulty and a mark
## for a creature that has the run of it. The board on the screen is in the
## mothership flow test.

var _board: HulkBoard
var _screen: MothershipScreen
var _desk: LoadUp


func before_test() -> void:
	_screen = auto_free(MothershipScreen.new())
	_screen.content = GameData.level_content()
	_desk = auto_free(LoadUp.new())
	_desk.screen = _screen
	_board = auto_free(HulkBoard.new())
	_board.desk = _desk


func _hulk(difficulty: DifficultyDef) -> HulkDef:
	var hulk := HulkDef.new()
	hulk.name = "Long Vigil"
	hulk.difficulty = difficulty
	return hulk


func test_hulk_board_harder_hulks_have_more_pips() -> void:
	var order: Array[DifficultyDef] = _screen.content.difficulties.duplicate()
	order.sort_custom(
		func(a: DifficultyDef, b: DifficultyDef) -> bool:
			return a.danger < b.danger,
	)
	assert_int(_board.pips(_hulk(order[0]))).is_equal(1)
	assert_int(_board.pips(_hulk(order[-1]))).is_equal(HulkBoard.PIPS)


func test_hulk_board_marks_an_infested_hulk() -> void:
	var hulk: HulkDef = _hulk(_screen.content.difficulties[0])
	assert_bool(_board.is_full(hulk)).is_false()
	hulk.infestation = _screen.content.infestations.kinds.keys()[0]
	assert_bool(_board.is_full(hulk)).is_true()


func test_hulk_board_small_pictures_cover_every_look() -> void:
	var sheet := Rect2(Vector2.ZERO, TitleBackdrop.HULKS.get_size())
	var looks: int = _screen.content.looks.size()
	assert_int(int(sheet.size.x / TitleBackdrop.HULK.x)).is_equal(looks)
	assert_bool(sheet.encloses(TitleBackdrop.hulk_region(looks - 1))).is_true()


func test_hulk_board_tiles_stay_on_the_screen_and_apart() -> void:
	for k: int in HulkBoard.TILES.size():
		for other: int in range(k + 1, HulkBoard.TILES.size()):
			assert_bool(HulkBoard.TILES[k].intersects(HulkBoard.TILES[other])).is_false()


func test_hulk_board_a_long_name_takes_two_lines_that_fit() -> void:
	var font: Font = UiStyle.font(&"Label")
	for words: String in ["The Drowned Cathedral", "Ashen Cartographer"]:
		var lines: PackedStringArray = HulkBoard.name_lines(words, 115.0)
		assert_int(lines.size()).is_equal(2)
		for line: String in lines:
			var wide: float = font.get_string_size(line, 0, -1, Ink.size_of(&"Label")).x
			assert_float(wide).is_less_equal(115.0)


func test_hulk_board_a_short_name_stays_on_one_line() -> void:
	assert_array(Array(HulkBoard.name_lines("Long Vigil", 115.0))).is_equal(["Long Vigil"])
