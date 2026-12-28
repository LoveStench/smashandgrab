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
