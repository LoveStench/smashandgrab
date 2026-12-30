class_name BountyBoard
extends Room
## The board in the mess hall, close up (Drafts 70 and 94): one paper from each
## giver, with what to do, a line in their hand and what it brings. TAKE a new one
## here. One that is done has the giver's name on its button: you hand it in to
## them (MessHall). With nothing left to take, one more paper says what brings the
## next bounty. Rules: QuestNotice, ShipDeeds, Arrivals.

signal asked_for(npc: String)

const BOARD: Texture2D = preload("res://assets/art/ui/quests.png")
## A bounty on offer, then one you took; the paper starts at PAPER_AT in each.
const SHEETS: Texture2D = preload("res://assets/art/ui/papers.png")
const SHEET := Vector2(304, 240)
const PAPER_AT := Vector2(8, 10)
const SPOTS: Array[Vector2] = [
	Vector2(24, 64),
	Vector2(336, 64),
	Vector2(648, 64),
	Vector2(24, 304),
	Vector2(336, 304),
	Vector2(648, 304),
]
const PAPER := Vector2(288, 214)
const HAND_INK := Color("23335c")
const TEAL_LEDGE := Color("1b7a60")
const WIDE := 256.0
## A paper you just took says so for this long, where its button was.
const TAKEN_SECONDS := 1.4
const NEXT_TITLE := "NEXT BOUNTY"
const HAND_ONE_IN := "Hand one in and a new one goes up."
## What brings the next one -> [words, icon].
const NEXT := {
	Arrivals.Wait.HAUL: ["Bring something home first. Then somebody has work for you.", "launch"],
	Arrivals.Wait.JOB: ["Hand one of these in, and somebody new comes aboard.", "tick"],
	Arrivals.Wait.RUN: ["Go on a raid. Somebody new has work for you when you get back.", "launch"],
	Arrivals.Wait.PART: ["Bring home a monster part. Somebody will come for it.", "part_rust"],
}

var _notices: Array[QuestNotice] = []
var _buttons: Array[FaceButton] = []
## Whose paper you just took, and how long it still says so.
var _taken: String = ""
var _taken_left: float = 0.0


func build() -> void:
	for k: int in SPOTS.size():
		var box := Rect2(SPOTS[k] + Vector2(16, 172), Vector2(WIDE, 34))
		var made: FaceButton = FaceButton.make(self, box, press.bind(k), _draw_button.bind(k))
		_buttons.append(made)


func notices() -> Array[QuestNotice]:
	return _notices


## The paper of `npc`, or null; and its button (tests).
func notice_of(npc: String) -> QuestNotice:
	for found: QuestNotice in _notices:
		if found.npc == npc:
			return found
	return null


func button_of(npc: String) -> FaceButton:
	for k: int in _notices.size():
		if _notices[k].npc == npc:
			return _buttons[k]
	return null


## Where the paper of `npc` hangs on the screen; empty with none.
func paper_box(npc: String) -> Rect2:
	for k: int in _notices.size():
		if _notices[k].npc == npc:
			return Rect2(global_position + SPOTS[k], PAPER)
	return Rect2()


func refresh() -> void:
	_notices = QuestNotice.all(
		screen.deeds.news_of_deck(),
		screen.profile,
		screen.catalog,
		screen.content,
	)
	for k: int in _buttons.size():
		_buttons[k].visible = (k < _notices.size() and _notices[k].state != QuestNotice.State.OPEN)
	redraw_faces()


## [words, icon] of what brings the next bounty, or empty while there is one to take
## or none to come.
func next_note() -> Array:
	if screen.deeds.news_of_deck().has_offer("quests"):
		return []
	var wait: Arrivals.Wait = screen.deeds.news_of_deck().arrival_waits_for()
	if NEXT.has(wait):
		return NEXT[wait]
	return [] if _notices.is_empty() else [HAND_ONE_IN, "tick"]


## What the paper's button does now.
func press(k: int) -> void:
	var notice: QuestNotice = _notices[k]
	match notice.state:
		QuestNotice.State.OFFER:
			if screen.deeds.take_work(notice.npc):
				_taken = notice.npc
				_taken_left = TAKEN_SECONDS
				queue_redraw()
		QuestNotice.State.READY:
			asked_for.emit(notice.npc)


## Enter goes to the first person who waits for one. It never takes a bounty by
## accident.
func confirm() -> void:
	for k: int in _notices.size():
		if _notices[k].state == QuestNotice.State.READY:
			press(k)
			return


## `npc`'s paper says TAKEN now.
func is_just_taken(npc: String) -> bool:
	return _taken_left > 0.0 and _taken == npc


func _process(delta: float) -> void:
	if _taken_left > 0.0:
		_taken_left -= delta
		if _taken_left <= 0.0:
			queue_redraw()


func _draw() -> void:
	draw_texture(BOARD, Vector2.ZERO)
	for k: int in mini(SPOTS.size(), _notices.size()):
		_draw_paper(SPOTS[k], _notices[k])
	var note: Array = next_note()
	if not note.is_empty() and _notices.size() < SPOTS.size():
		_draw_next(SPOTS[_notices.size()], note)


## What to do for the next one, on a paper of its own.
func _draw_next(at: Vector2, note: Array) -> void:
	draw_texture_rect_region(SHEETS, Rect2(at - PAPER_AT, SHEET), Rect2(Vector2(SHEET.x, 0), SHEET))
	draw_rect(Rect2(at + Vector2(16, 18), Vector2(44, 44)), UiStyle.PLATE)
	Ink.icon(self, note[1], at + Vector2(38, 40))
	var beside := Rect2(at + Vector2(70, 30), Vector2(206, 20))
	Ink.say(self, NEXT_TITLE, beside, &"TitleS", UiStyle.INK)
	var words := Rect2(at + Vector2(16, 78), Vector2(WIDE, 100))
	Ink.wrap(self, note[0], words, &"LargeText", UiStyle.INK, Ink.LEFT, 4)


func _draw_paper(at: Vector2, notice: QuestNotice) -> void:
	var offer: bool = notice.state == QuestNotice.State.OFFER
	var sheet := Rect2(Vector2(0.0 if offer else SHEET.x, 0), SHEET)
	draw_texture_rect_region(SHEETS, Rect2(at - PAPER_AT, SHEET), sheet)
	draw_rect(Rect2(at + Vector2(16, 18), Vector2(44, 44)), UiStyle.PLATE)
	Ink.icon(self, notice.icon, at + Vector2(38, 40))
	var beside := Rect2(at + Vector2(70, 14), Vector2(206, 20))
	if notice.state == QuestNotice.State.READY:
		beside.position.y += 16.0
	Ink.say(self, notice.title.to_upper(), beside, &"TitleS", UiStyle.INK)
	if notice.state != QuestNotice.State.READY:
		var goal := Rect2(at + Vector2(70, 34), Vector2(206, 32))
		Ink.wrap(self, notice.goal, goal, &"Label", UiStyle.INK)
	var said := Rect2(at + Vector2(16, 72), Vector2(WIDE, 40))
	var tall: float = Ink.wrap(self, notice.line, said, &"TapeText", HAND_INK)
	var name_box := Rect2(said.position + Vector2(0, minf(tall, 44.0)), Vector2(WIDE, 20))
	var who: String = "- " + QuestNotice.signature(notice.npc)
	Ink.say(self, who, name_box, &"TapeText", HAND_INK, Ink.RIGHT)
	RewardChips.draw(self, at + Vector2(16, 138), notice, screen.catalog)
	if is_just_taken(notice.npc) and notice.state == QuestNotice.State.OPEN:
		var stamp := Rect2(at + Vector2(16, 172), Vector2(WIDE, 30))
		draw_rect(stamp, UiStyle.QUEST)
		Ink.say(self, "TAKEN", stamp, &"TitleS", UiStyle.INK, Ink.CENTRE)
	elif notice.state == QuestNotice.State.OPEN:
		_draw_far(at + Vector2(16, 173), notice)


func _draw_far(at: Vector2, notice: QuestNotice) -> void:
	var words: String = "%d/%d" % [notice.have, notice.need]
	var wide: float = Ink.wide(words, &"LargeText")
	var rail := Rect2(at + Vector2(0, 8), Vector2(WIDE - wide - 10.0, 12))
	Ink.bar(self, rail, float(notice.have) / notice.need, UiStyle.INK, UiStyle.TAPE)
	var box := Rect2(at + Vector2(WIDE - wide, 0), Vector2(wide, 28))
	Ink.say(self, words, box, &"LargeText", UiStyle.INK)


func _draw_button(it: FaceButton, k: int) -> void:
	if k >= _notices.size():
		return
	var notice: QuestNotice = _notices[k]
	var offer: bool = notice.state == QuestNotice.State.OFFER
	var face := Rect2(Vector2.ZERO, it.size - Vector2(0, 4))
	if offer:
		_draw_take(it, face)
		return
	it.draw_rect(it.area(), TEAL_LEDGE)
	it.draw_rect(face, UiStyle.QUEST.lightened(0.3) if it.is_hovered() else UiStyle.QUEST)
	var words: String = "SEE %s" % QuestNotice.signature(notice.npc).to_upper()
	Ink.say(it, words, face, &"TitleS", UiStyle.INK, Ink.CENTRE)


## Up to six of these hang here at once, so only the one you point at is yellow.
func _draw_take(it: FaceButton, face: Rect2) -> void:
	var on: bool = it.is_hovered()
	it.draw_rect(it.area(), UiStyle.BRAND_LEDGE if on else UiStyle.SHADOW)
	it.draw_rect(face, UiStyle.BRAND if on else UiStyle.BUTTON)
	Ink.say(it, "TAKE", face, &"TitleS", UiStyle.INK if on else UiStyle.PAPER, Ink.CENTRE)
