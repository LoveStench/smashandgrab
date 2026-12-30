extends GdUnitTestSuite

const READABLE := 4.5
const THEME: Theme = preload("res://resources/ui/brethren_theme.tres")


func test_ui_style_contrast_black_on_white_is_the_maximum() -> void:
	assert_float(UiStyle.contrast(Color.BLACK, Color.WHITE)).is_equal_approx(21.0, 0.05)


func test_ui_style_contrast_same_colour_is_one() -> void:
	assert_float(UiStyle.contrast(UiStyle.PLATE, UiStyle.PLATE)).is_equal_approx(1.0, 0.001)


func test_ui_style_text_pairs_are_readable() -> void:
	var pairs: Array[Array] = [
		[UiStyle.INK, UiStyle.BRAND],
		[UiStyle.INK, UiStyle.TAPE],
		[UiStyle.INK, UiStyle.BONE],
		[UiStyle.PAPER, UiStyle.STEEL],
		[UiStyle.PAPER, UiStyle.BUTTON],
		[UiStyle.INK, UiStyle.PAPER],
		[UiStyle.PAPER_MUTE, UiStyle.PAPER],
		[UiStyle.PAPER, UiStyle.PLATE_HOVER],
		[UiStyle.MUTE, UiStyle.PLATE],
		[UiStyle.WARN_TEXT, UiStyle.BLOCKED],
		[UiStyle.BITS, UiStyle.PLATE],
		[UiStyle.QUEST, UiStyle.PLATE],
	]
	for accent: Color in UiStyle.DEPARTMENTS.values():
		pairs.append([UiStyle.INK, accent])
	for pair: Array in pairs:
		assert_float(UiStyle.contrast(pair[0], pair[1])) \
				.override_failure_message("%s on %s" % [pair[0].to_html(), pair[1].to_html()]) \
				.is_greater_equal(READABLE)


## Draft 70: the altar's quests hang on the board with the others, so it has one too.
func test_ui_style_every_giver_has_an_accent() -> void:
	for npc: String in DeckNews.ORDER:
		assert_bool(UiStyle.DEPARTMENTS.has(npc)).override_failure_message(npc).is_true()
	assert_bool(UiStyle.department("nobody") == UiStyle.PLATE_HOVER).is_true()


func test_ui_theme_matches_ui_style() -> void:
	var face: StyleBoxFlat = THEME.get_stylebox(&"normal", &"PrimaryButton")
	assert_bool(face.bg_color.is_equal_approx(UiStyle.BRAND)).is_true()
	assert_int(THEME.default_font_size).is_equal(UiStyle.SMALL)
	assert_int(THEME.get_font_size(&"font_size", &"LargeText")).is_equal(UiStyle.LARGE)


func test_action_button_block_disables_and_keeps_the_reason() -> void:
	var button: ActionButton = auto_free(ActionButton.new())
	button.block("Recycle 2 more")
	assert_bool(button.disabled).is_true()
	assert_str(button.reason).is_equal("Recycle 2 more")
	assert_str(button.theme_type_variation).is_equal("BlockedButton")


func test_action_button_unblock_restores_it() -> void:
	var button: ActionButton = auto_free(ActionButton.new())
	button.block("Pod full")
	button.unblock()
	assert_bool(button.disabled).is_false()
	assert_str(button.reason).is_empty()
	assert_str(button.theme_type_variation).is_equal("PrimaryButton")


func test_price_burst_star_fills_its_box_and_stays_inside() -> void:
	var area := Vector2(100, 60)
	var made: PackedVector2Array = PriceBurst.star(area, 12, 0.8, 0.0)
	assert_int(made.size()).is_equal(24)
	for point: Vector2 in made:
		assert_bool(Rect2(Vector2.ZERO, area).grow(0.5).has_point(point)).is_true()


func test_tape_note_torn_stays_inside_its_box() -> void:
	var area := Vector2(80, 26)
	for point: Vector2 in TapeNote.torn(area):
		assert_bool(Rect2(Vector2.ZERO, area).grow(0.5).has_point(point)).is_true()


func test_company_sign_aisle_makes_it_wider() -> void:
	var sign_shown: CompanySign = auto_free(CompanySign.new())
	add_child(sign_shown) # a Control only recounts its size inside the tree
	sign_shown.title = "HARDWARE"
	var plain: float = sign_shown.get_combined_minimum_size().x
	sign_shown.aisle = 1
	assert_float(sign_shown.get_combined_minimum_size().x - plain).is_equal(CompanySign.TAB)
