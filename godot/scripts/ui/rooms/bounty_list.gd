class_name BountyList
extends RefCounted
## The bounties you have taken, in the sky over the deck (Draft 106; art bible
## ui_bounty_list): what each asks for, its name and how far it is, and HAND IN
## once somebody waits for it. A press opens the board. Nothing taken, nothing shown.

const AT := Vector2(12, 8)
const ROW := Vector2(244, 24)
## Where a name starts in its row, after the picture.
const NAME_X := 34.0
const GAP := Vector2(6, 3)
## Rows in a column, so it stays over the ship's roof.
const TALL := 3

var _button: FaceButton
var _taken: Array[QuestNotice] = []


func _init(parent: Node, does: Callable) -> void:
	_button = FaceButton.make(parent, Rect2(AT, ROW), does, _draw)


func button() -> FaceButton:
	return _button


func show_all(notices: Array[QuestNotice]) -> void:
	_taken = notices.filter(
		func(each: QuestNotice) -> bool:
			return each.state != QuestNotice.State.OFFER,
	)
	_button.visible = not _taken.is_empty()
	if _taken.is_empty():
		return
	var columns: int = ceili(_taken.size() / float(TALL))
	var rows: int = mini(_taken.size(), TALL)
	_button.size = Vector2(columns, rows) * (ROW + GAP) - GAP
	_button.queue_redraw()


## Each row's words, "Fresh samples 6/10" (tests).
func words() -> PackedStringArray:
	var found := PackedStringArray()
	for each: QuestNotice in _taken:
		found.append("%s %s" % [each.title, _far(each)])
	return found


## How wide `title` may be next to `far` before it is cut off.
static func room_for(far: String) -> float:
	return ROW.x - NAME_X - Ink.wide(far) - 14.0


static func _far(notice: QuestNotice) -> String:
	if notice.state == QuestNotice.State.READY:
		return "HAND IN"
	return "%d/%d" % [notice.have, notice.need]


func _draw(it: FaceButton) -> void:
	for k: int in _taken.size():
		var place := Vector2(floori(k / float(TALL)), k % TALL)
		_draw_row(it, Rect2(place * (ROW + GAP), ROW), _taken[k])


func _draw_row(it: FaceButton, box: Rect2, notice: QuestNotice) -> void:
	var is_ready: bool = notice.state == QuestNotice.State.READY
	it.draw_rect(box, UiStyle.SHADOW)
	it.draw_rect(Rect2(box.position, Vector2(3, box.size.y)), UiStyle.QUEST)
	if it.is_hovered():
		Ink.edge(it, box, UiStyle.BRAND)
	Ink.icon(it, notice.icon, box.position + Vector2(18, 12), 1.0)
	var far: String = _far(notice)
	var wide: float = Ink.wide(far)
	var end := Rect2(box.end.x - wide - 8.0, box.position.y, wide, box.size.y)
	Ink.say(it, far, end, &"Label", UiStyle.QUEST if is_ready else UiStyle.PAPER)
	var name_box := Rect2(box.position + Vector2(NAME_X, 0), Vector2(room_for(far), box.size.y))
	Ink.say(it, notice.title, name_box, &"Label", UiStyle.PAPER)
