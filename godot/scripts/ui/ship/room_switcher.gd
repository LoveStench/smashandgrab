class_name RoomSwitcher
extends Control
## The small way from room to room (Draft 69): a square with each one's initials
## beside BACK TO SHIP. A teal dot means something can be finished there; pointing
## at one says whose it is.

const SQUARE := Vector2(28, 24)
const STEP := 32.0
const DOT := Vector2(6, 6)

var _squares: Dictionary[String, Button] = { }
var _dots: Dictionary[String, ColorRect] = { }
var _whose: Label


func setup(ids: PackedStringArray, open: Callable) -> void:
	for id: String in ids:
		var full: String = GameData.npc(id).name
		var made: Button = ScreenParts.button(
			self,
			Crew.initials_of(full),
			open.bind(id),
			&"TabSmall",
		)
		made.position.x = STEP * _squares.size()
		made.size = SQUARE
		made.mouse_entered.connect(_say.bind(full))
		made.mouse_exited.connect(_say.bind(""))
		var dot := ColorRect.new()
		dot.color = UiStyle.QUEST
		dot.size = DOT
		dot.position = Vector2(SQUARE.x - DOT.x, 0)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		made.add_child(dot)
		_squares[id] = made
		_dots[id] = dot
	_whose = ScreenParts.label(self, "", UiStyle.MUTE)
	_whose.position = Vector2(0, 24)


func _say(whose: String) -> void:
	_whose.text = whose


func square(id: String) -> Button:
	return _squares.get(id)


func has_dot(id: String) -> bool:
	return _dots[id].visible


func whose() -> String:
	return _whose.text


func refresh(news: CrewNews, here: String) -> void:
	for id: String in _squares:
		_dots[id].visible = news.count(id) > 0
		var on: bool = id == here
		var accent: Color = UiStyle.WAX if id == RitualDef.KEEPER else UiStyle.department(id)
		for state: String in ["normal", "hover", "pressed"]:
			var box := StyleBoxFlat.new()
			box.anti_aliasing = false
			box.bg_color = UiStyle.PLATE if state == "normal" else UiStyle.PLATE_HOVER
			if on:
				box.bg_color = accent
			_squares[id].add_theme_stylebox_override(state, box)
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			_squares[id].add_theme_color_override(state, UiStyle.INK if on else UiStyle.MUTE)
