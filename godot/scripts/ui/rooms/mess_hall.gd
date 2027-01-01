class_name MessHall
extends Room
## The mess hall (Draft 94), in the place of the quest board: a full canteen seen
## from above. The five crew sit in the crowd, small; the one the mouse is on has a
## yellow line and their name, and a click talks to them, close up. You take a
## bounty from the board on the wall and hand it in to the person. One mark, one
## meaning: a yellow "!" is over the board while a bounty waits to be taken, and
## over a person while you can hand one in. The seat of anyone who has not come
## aboard yet is empty (Arrivals). Rules: QuestNotice, ShipDeeds.

const HALL: Texture2D = preload("res://assets/art/ui/mess.png")
## The same room with the five seats empty.
const EMPTY: Texture2D = preload("res://assets/art/ui/mess_empty.png")
const WHO: Texture2D = preload("res://assets/art/ui/mess_who.png")
const OUTLINE: Shader = preload("res://resources/shaders/pick_outline.gdshader")
const BOARD := Rect2(104, 68, 234, 88)
const MARK := Vector2(24, 28)
const BOB := 3.0

var _board: BountyBoard
var _talk: TalkBox
var _seats: Dictionary[String, FaceButton] = { }
var _board_button: FaceButton
var _line := Control.new()
var _marks := Control.new()
var _on: String = ""
var _time: float = 0.0


func build() -> void:
	_board_button = FaceButton.make(self, BOARD, open_board, _draw_board_edge)
	_line.material = ShaderMaterial.new()
	(_line.material as ShaderMaterial).shader = OUTLINE
	_line.draw.connect(
		func() -> void:
			_line.draw_texture(WHO, Vector2.ZERO),
	)
	for npc: String in CrewFaces.ORDER:
		var box: Rect2 = CrewFaces.SEATS[npc].grow(4.0)
		var made: FaceButton = FaceButton.make(self, box, talk_to.bind(npc), Callable())
		made.mouse_entered.connect(_point.bind(npc))
		made.mouse_exited.connect(_point.bind(""))
		_seats[npc] = made
	for over: Control in [_line, _marks]:
		over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		over.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(over)
	_marks.draw.connect(_draw_marks)
	_board = BountyBoard.new()
	add_child(_board)
	_board.setup(screen)
	_board.asked_for.connect(_from_board)
	_board.hide()
	_board.visibility_changed.connect(_show_seats)
	_talk = TalkBox.new()
	add_child(_talk)
	_talk.ended.connect(refresh)
	visibility_changed.connect(_on_shown)
	_point("")


func board() -> BountyBoard:
	return _board


func talk() -> TalkBox:
	return _talk


func seat(npc: String) -> FaceButton:
	return _seats[npc]


func board_button() -> FaceButton:
	return _board_button


## The papers on the board now, one giver's paper and its button.
func notices() -> Array[QuestNotice]:
	return _board.notices()


func notice_of(npc: String) -> QuestNotice:
	return _board.notice_of(npc)


func button_of(npc: String) -> FaceButton:
	return _board.button_of(npc)


func is_waiting(npc: String) -> bool:
	return screen.deeds.news_of_deck().can_hand_in(npc)


func has_new_papers() -> bool:
	return screen.deeds.news_of_deck().has_offer("quests")


func refresh() -> void:
	_board.refresh()
	_show_seats()
	queue_redraw()
	_marks.queue_redraw()
	redraw_faces()


## Nobody, and not the board on the wall, can be clicked or stepped to with the arrow
## keys behind the open board.
func _show_seats() -> void:
	_board_button.visible = not _board.visible
	for npc: String in _seats:
		_seats[npc].visible = not _board.visible and Arrivals.is_here(screen.profile, npc)


## Coming in: the murmur of the crowd. Going out: nothing stays open.
func _on_shown() -> void:
	if is_visible_in_tree():
		screen.play(&"mess_murmur")
		return
	_board.hide()
	_talk.close()
	_point("")


func open_board() -> void:
	screen.play(&"ui_select")
	_board.show()
	_board.refresh()
	_point("")
	screen.focus().clear()


func _from_board(npc: String) -> void:
	_board.hide()
	talk_to(npc)


## Somebody with something to collect asks for it; anyone else says one thing.
func talk_to(npc: String) -> void:
	var who: NpcDef = GameData.npc(npc)
	screen.play(&"ui_select")
	screen.focus().clear()
	_point("")
	if not is_waiting(npc):
		_talk.say(who, PackedStringArray([who.line_idle]), "LEAVE")
		return
	_talk.say(who, notice_of(npc).talk, "HAND IN", _hand_in.bind(who))


func _hand_in(who: NpcDef) -> void:
	var paid: QuestNotice = notice_of(who.id)
	if not screen.deeds.hand_in(who.id):
		return
	var more: bool = screen.deeds.news_of_deck().can_take(who.id) and not who.line_next.is_empty()
	var words: String = who.line_next if more else paid.line_done
	_talk.say(who, PackedStringArray([words]), "DONE")
	_talk.show_pay(paid, screen.catalog)


func is_modal_open() -> bool:
	return _talk.is_open()


func step_back() -> bool:
	if _talk.is_open():
		screen.play(&"ui_select")
		_talk.close()
	elif _board.visible:
		screen.play(&"ui_select")
		_board.hide()
		screen.focus().clear()
	else:
		return false
	return true


## Enter: goes on with the talk, or to somebody who waits for you.
func confirm() -> void:
	if _talk.is_open():
		_talk.go_on()
		return
	if _board.visible:
		_board.confirm()
		return
	for npc: String in _seats:
		if is_waiting(npc):
			talk_to(npc)
			return


func _point(npc: String) -> void:
	_on = npc
	_line.visible = not npc.is_empty()
	(_line.material as ShaderMaterial).set_shader_parameter("who", CrewFaces.shade(npc))
	_marks.queue_redraw()


func _process(delta: float) -> void:
	if is_visible_in_tree() and not _board.visible:
		_time += delta
		_marks.queue_redraw()

# --- Drawing ---


func _draw() -> void:
	draw_texture(EMPTY, Vector2.ZERO)
	for npc: String in CrewFaces.PLACES:
		if Arrivals.is_here(screen.profile, npc):
			var place: Rect2 = CrewFaces.PLACES[npc]
			draw_texture_rect_region(HALL, place, place)


func _draw_board_edge(it: FaceButton) -> void:
	if it.is_hovered():
		Ink.edge(it, it.area(), UiStyle.BRAND)


func _draw_marks() -> void:
	if has_new_papers():
		_draw_mark(Vector2(BOARD.get_center().x, BOARD.position.y + 18.0))
	for npc: String in _seats:
		if _seats[npc].visible and is_waiting(npc):
			var box: Rect2 = CrewFaces.SEATS[npc]
			_draw_mark(Vector2(box.get_center().x, box.position.y - 16.0))
	if _on.is_empty():
		return
	var words: String = QuestNotice.signature(_on).to_upper()
	var seat_box: Rect2 = CrewFaces.SEATS[_on]
	var wide: float = Ink.wide(words, &"TitleS") + 16.0
	var tag := Rect2(roundf(seat_box.get_center().x - wide * 0.5), seat_box.end.y + 4.0, wide, 24)
	tag.position.x = clampf(tag.position.x, 4.0, 956.0 - wide)
	_marks.draw_rect(tag, UiStyle.SHADOW)
	Ink.say(_marks, words, tag, &"TitleS", UiStyle.PAPER, Ink.CENTRE)


func _draw_mark(at: Vector2) -> void:
	var up: float = roundf(BOB * sin(_time * 5.0))
	var box := Rect2((at - MARK * 0.5).round() - Vector2(0, up), MARK)
	_marks.draw_rect(Rect2(box.position + Vector2(2, 3), box.size), UiStyle.SHADOW)
	_marks.draw_rect(box, UiStyle.BRAND)
	Ink.say(_marks, "!", box, &"TitleM", UiStyle.INK, Ink.CENTRE)
