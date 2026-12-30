class_name QuestRoom
extends Room
## The quest board (Draft 70): one paper from each giver, with what to do, a line
## in their hand, what it brings, and the one button it needs now: TAKE or HAND IN.
## A quest that was taken is followed by itself. Rules: QuestNotice, ShipDeeds.

const BOARD: Texture2D = preload("res://assets/art/ui/quests.png")
## A quest on offer, then one you took; the paper starts at PAPER_AT in each.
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
const HAND_INK := Color("23335c")
const TEAL_LEDGE := Color("1b7a60")
const WIDE := 256.0

var _notices: Array[QuestNotice] = []
var _buttons: Array[FaceButton] = []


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


## What the paper's button does now.
func press(k: int) -> void:
	var notice: QuestNotice = _notices[k]
	match notice.state:
		QuestNotice.State.OFFER:
			screen.deeds.take_work(notice.npc)
		QuestNotice.State.READY:
			screen.deeds.hand_in(notice.npc)


## Enter hands in the first one ready. It never takes a quest by accident.
func confirm() -> void:
	for k: int in _notices.size():
		if _notices[k].state == QuestNotice.State.READY:
			press(k)
			return


func _draw() -> void:
	draw_texture(BOARD, Vector2.ZERO)
	for k: int in mini(SPOTS.size(), _notices.size()):
		_draw_paper(SPOTS[k], _notices[k])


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
	_draw_chips(at + Vector2(16, 138), notice)
	if notice.state == QuestNotice.State.OPEN:
		_draw_far(at + Vector2(16, 173), notice)


## What it opens, then what it pays.
func _draw_chips(at: Vector2, notice: QuestNotice) -> void:
	if not notice.opens.is_empty():
		var wide: float = Ink.wide(notice.opens, &"TitleS") + 16.0
		var chip := Rect2(at, Vector2(wide, 26))
		draw_rect(chip, UiStyle.department(notice.npc))
		Ink.say(self, notice.opens, chip, &"TitleS", UiStyle.INK, Ink.CENTRE)
		at.x += wide + 8.0
	if notice.bits > 0:
		var words: String = MothershipScreen.group(notice.bits)
		var chip := Rect2(at, Vector2(Ink.bits_wide(words, false) + 16.0, 26))
		draw_rect(chip, UiStyle.PLATE)
		Ink.bits(self, words, chip, false, UiStyle.BITS, Ink.CENTRE)
		at.x += chip.size.x + 8.0
	for id: String in notice.items:
		at.x += _draw_reward(at, screen.catalog.item(id), int(notice.items[id])) + 8.0


func _draw_reward(at: Vector2, item: ItemDef, amount: int) -> float:
	var gun: bool = item.kind == "weapon"
	var many: String = str(amount) if amount > 1 else ""
	var chip := Rect2(at, Vector2(68.0 if gun else 30.0 + Ink.wide(many), 26))
	draw_rect(chip, UiStyle.PLATE)
	if gun and Ink.gun(self, item.weapon, chip.get_center(), 1.0):
		return chip.size.x
	Ink.icon(self, item.icon, at + Vector2(14, 13), 1.0)
	Ink.say(self, many, Rect2(at + Vector2(26, 0), Vector2(30, 26)))
	return chip.size.x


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
	Ink.say(it, "HAND IN", face, &"TitleS", UiStyle.INK, Ink.CENTRE)


## Up to six of these hang here at once, so only the one you point at is yellow.
func _draw_take(it: FaceButton, face: Rect2) -> void:
	var on: bool = it.is_hovered()
	it.draw_rect(it.area(), UiStyle.BRAND_LEDGE if on else UiStyle.SHADOW)
	it.draw_rect(face, UiStyle.BRAND if on else UiStyle.BUTTON)
	Ink.say(it, "TAKE", face, &"TitleS", UiStyle.INK if on else UiStyle.PAPER, Ink.CENTRE)
