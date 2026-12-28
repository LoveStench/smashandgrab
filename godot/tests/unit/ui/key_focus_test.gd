extends GdUnitTestSuite
## The arrow keys' frame (Draft 67): it goes to the nearest thing that way,
## skips what cannot be pressed, presses it, and scrolls to it.

var _root: Control
var _focus: KeyFocus
var _pressed: Array[String] = []


func before_test() -> void:
	_pressed.clear()
	_root = auto_free(Control.new())
	_root.size = Vector2(400, 400)
	add_child(_root)
	_focus = KeyFocus.new()
	_focus.root = _root
	_root.add_child(_focus)


func _button(id: String, at: Vector2, parent: Node = _root) -> Button:
	var made := Button.new()
	made.name = id
	made.position = at
	made.custom_minimum_size = Vector2(40, 20)
	made.size = Vector2(40, 20)
	made.pressed.connect(
		func() -> void:
			_pressed.append(id),
	)
	parent.add_child(made)
	return made


func test_focus_first_arrow_shows_it_and_does_not_move() -> void:
	_button("A", Vector2.ZERO)
	_button("B", Vector2(100, 0))
	assert_bool(_focus.is_on()).is_false()
	_focus.step(Vector2.RIGHT)
	assert_vector(_focus.box().position).is_equal(Vector2.ZERO)


func test_focus_goes_straight_ahead_before_sideways() -> void:
	_button("A", Vector2.ZERO)
	_button("Aside", Vector2(60, 80))
	_button("Ahead", Vector2(150, 0))
	_focus.step(Vector2.RIGHT)
	_focus.step(Vector2.RIGHT)
	_focus.press()
	assert_array(_pressed).is_equal(["Ahead"])


func test_focus_skips_disabled_and_hidden() -> void:
	_button("A", Vector2.ZERO)
	_button("Off", Vector2(60, 0)).disabled = true
	_button("Hidden", Vector2(110, 0)).hide()
	_button("B", Vector2(160, 0))
	_focus.step(Vector2.RIGHT)
	_focus.step(Vector2.RIGHT)
	_focus.press()
	assert_array(_pressed).is_equal(["B"])


func test_focus_stops_at_the_edge() -> void:
	_button("A", Vector2.ZERO)
	_focus.step(Vector2.LEFT)
	assert_bool(_focus.step(Vector2.LEFT)).is_false()
	assert_bool(_focus.is_on()).is_true()


func test_focus_press_with_nothing_shown_does_nothing() -> void:
	_button("A", Vector2.ZERO)
	assert_bool(_focus.press()).is_false()
	assert_array(_pressed).is_empty()


## Moved from the old gun list, whose rows had arrow keys of their own.
func test_focus_scrolls_to_what_it_is_on() -> void:
	var scroll := ScrollContainer.new()
	scroll.size = Vector2(80, 100)
	_root.add_child(scroll)
	var list := VBoxContainer.new()
	scroll.add_child(list)
	for k: int in 14:
		_button("Row%d" % k, Vector2.ZERO, list)
	for k: int in 3:
		await get_tree().process_frame
	for k: int in 11:
		_focus.step(Vector2.DOWN)
		for i: int in 3:
			await get_tree().process_frame
	var view := Rect2(Vector2.ZERO, scroll.size)
	assert_int(scroll.scroll_vertical).is_greater(0)
	assert_bool(view.grow(1.0).encloses(_focus.box())).is_true()
