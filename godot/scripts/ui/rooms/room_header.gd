class_name RoomHeader
extends Control
## The strip along the top of every room (Draft 70): back, the room's name on the
## company's yellow, "i", an icon for each other room with a teal dot when
## something can be finished there and a yellow one when a quest waits to be taken, and your bits. A short reason or result shows
## between them for a moment.

signal went(room: String)
signal went_back
signal asked

const TALL := 46.0
const SLANT := 11.0
const TITLE_X := 46.0
const TITLE_PX := 28
const STEP := 46.0
const FIRST := 574.0
const NEWS_SECONDS := 3.0

var room: String = ""
var _bits: String = ""
var _dots: Dictionary[String, bool] = { }
var _offers: Dictionary[String, bool] = { }
var _shut: Dictionary[String, bool] = { }
var _news: String = ""
var _left: float = 0.0
var _back: FaceButton
var _info: FaceButton
var _rooms: Dictionary[String, FaceButton] = { }


func _ready() -> void:
	size = Vector2(960, TALL)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back = FaceButton.make(self, Rect2(0, 0, 46, 46), went_back.emit, _draw_back)
	_info = FaceButton.make(self, Rect2(0, 9, 28, 28), asked.emit, _draw_info)
	for k: int in RoomList.IDS.size():
		var id: String = RoomList.IDS[k]
		var box := Rect2(FIRST + STEP * k, 0, 44, TALL)
		_rooms[id] = FaceButton.make(self, box, went.emit.bind(id), _draw_room.bind(id))


func show_room(id: String, bits: int, news: DeckNews, altar_open: bool) -> void:
	room = id
	_bits = MothershipScreen.group(bits)
	for each: String in RoomList.IDS:
		_dots[each] = news.count(each) > 0
		_offers[each] = news.has_offer(each)
	_shut = { "altar": not altar_open }
	_info.position.x = _title_end() + 12.0
	queue_redraw()
	for button: FaceButton in _rooms.values():
		button.queue_redraw()


func back_button() -> Button:
	return _back


func info_button() -> Button:
	return _info


func room_button(id: String) -> Button:
	return _rooms[id]


func has_dot(id: String) -> bool:
	return _dots.get(id, false)


func has_offer(id: String) -> bool:
	return _offers.get(id, false)


func bits_text() -> String:
	return _bits


func news_text() -> String:
	return _news if _left > 0.0 else ""


func say(words: String) -> void:
	_news = words
	_left = NEWS_SECONDS
	queue_redraw()


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			queue_redraw()


func _title_end() -> float:
	if room == "altar":
		return TITLE_X + 14.0 + Ink.wide("Altar", &"AltarTitle") + 24.0
	return TITLE_X + 14.0 + Ink.wide(RoomList.TITLES.get(room, ""), &"TitleL") + 34.0


func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, TALL), UiStyle.WELL)
	var end: float = _title_end()
	if room == "altar":
		var box := Rect2(TITLE_X + 14.0, 0, end, TALL)
		Ink.say(self, "Altar", box, &"AltarTitle", UiStyle.WAX)
	elif not room.is_empty():
		draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(TITLE_X, 0),
					Vector2(end, 0),
					Vector2(end - SLANT, TALL),
					Vector2(TITLE_X, TALL),
				]
			),
			UiStyle.BRAND,
		)
		var words := Rect2(TITLE_X + 14.0, 0, end, TALL)
		Ink.say(self, RoomList.TITLES[room], words, &"TitleL", UiStyle.INK)
	Ink.bits(self, _bits, Rect2(FIRST + 276.0, 0, 94, TALL), true, UiStyle.BITS, Ink.RIGHT)
	if _left > 0.0:
		var from: float = _info.position.x + 40.0
		_draw_news(Rect2(from, 0, FIRST - from - 8.0, TALL))


## On one line, or on two when it is too long.
func _draw_news(box: Rect2) -> void:
	if Ink.wide(_news) <= box.size.x:
		Ink.say(self, _news, box, &"Label", UiStyle.TAPE)
		return
	box.position.y = 4.0
	Ink.wrap(self, _news, box, &"Label", UiStyle.TAPE)


func _draw_back(it: FaceButton) -> void:
	it.draw_rect(it.area(), UiStyle.BUTTON_HOVER if it.is_hovered() else UiStyle.BUTTON)
	Ink.say(it, "<", it.area(), &"TitleM", UiStyle.PAPER, Ink.CENTRE)


func _draw_info(it: FaceButton) -> void:
	it.draw_rect(it.area(), UiStyle.BUTTON_HOVER if it.is_hovered() else UiStyle.BUTTON)
	Ink.say(it, "i", it.area(), &"LargeText", UiStyle.PAPER, Ink.CENTRE)


func _draw_room(it: FaceButton, id: String) -> void:
	if id == room:
		it.draw_rect(it.area(), UiStyle.SEAM)
	elif it.is_hovered():
		it.draw_rect(it.area(), UiStyle.PLATE)
	var tint := Color(1, 1, 1, 0.35 if _shut.get(id, false) else 1.0)
	Ink.icon(it, RoomList.ICONS[id], Vector2(22, 23), 2.0, tint)
	if has_dot(id):
		it.draw_rect(Rect2(31, 5, 8, 8), UiStyle.QUEST)
	if has_offer(id):
		it.draw_rect(Rect2(5, 5, 8, 8), UiStyle.BRAND)
