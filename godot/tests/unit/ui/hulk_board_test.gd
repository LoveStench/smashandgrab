extends GdUnitTestSuite
## The hulks on the launch bay: a line each with a name and a difficulty. The board
## on the screen is in the mothership flow test.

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


func test_hulk_board_small_pictures_cover_every_look() -> void:
	var sheet := Rect2(Vector2.ZERO, TitleBackdrop.HULKS.get_size())
	var looks: int = _screen.content.looks.size()
	assert_int(int(sheet.size.x / TitleBackdrop.HULK_SIZE.x)).is_equal(looks)
	assert_bool(sheet.encloses(TitleBackdrop.hulk_region(looks - 1))).is_true()


func test_hulk_board_lines_stay_on_the_board_and_apart() -> void:
	var board := Rect2(0, 0, 254, 142)
	for count: int in [1, 4, 5]:
		for k: int in count:
			var line: Rect2 = HulkBoard.row(k, count, board.size)
			assert_bool(board.encloses(line)).is_true()
			assert_float(line.size.y).is_greater_equal(20.0)
			if k > 0:
				assert_bool(line.intersects(HulkBoard.row(k - 1, count, board.size))).is_false()


func test_hulk_board_longest_name_leaves_room_for_its_difficulty() -> void:
	var hardest: float = 0.0
	for each: DifficultyDef in _screen.content.difficulties:
		hardest = maxf(hardest, Ink.wide(each.name))
	var room: float = 254.0 - HulkBoard.PAD * 2.0 - HulkBoard.ICON - 2.0 - hardest
	var offer := OfferDef.from_dict(GameData.load_checked("offer.json", OfferDef.SCHEMA))
	for words: String in Array(offer.event_names) + ["Ashen Cartographer"]:
		assert_float(Ink.wide(words)).is_less_equal(room)
