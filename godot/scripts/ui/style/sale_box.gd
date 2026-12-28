class_name SaleBox
extends Control
## "Sell your spares?" on the company's paper (Draft 67): every part that would
## go, what each brings, the total, and what stays. CANCEL is the safe one.

signal confirmed
signal refused

const PAPER := Rect2(270, 90, 420, 360)
const LINE := 18.0
const MOST := 9
const KEEPS := "Keeps enough for every recipe you know, every next upgrade and what you track."

var _rows: Array[PackedStringArray] = []
var _total: String = ""


func _ready() -> void:
	z_index = 10
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var no: Button = ScreenParts.button(self, "CANCEL", refused.emit)
	no.name = "No"
	no.position = Vector2(PAPER.position.x + 20, PAPER.end.y - 54)
	no.size = Vector2(182, 40)
	var yes: Button = ScreenParts.button(self, "SELL", confirmed.emit, &"PrimarySmall")
	yes.name = "Yes"
	yes.position = Vector2(PAPER.end.x - 202, PAPER.end.y - 54)
	yes.size = Vector2(182, 40)
	hide()


## `rows` are ["3 Gyro core", "60"].
func ask(rows: Array[PackedStringArray], total: String) -> void:
	_rows = rows
	_total = total
	show()
	queue_redraw()


func text() -> String:
	var words := PackedStringArray()
	for row: PackedStringArray in _rows:
		words.append(" ".join(row))
	words.append("TOTAL " + _total)
	return "\n".join(words)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(UiStyle.SHADOW, 0.75))
	draw_rect(Rect2(PAPER.position + Vector2(3, 3), PAPER.size), UiStyle.SHADOW)
	draw_rect(PAPER, UiStyle.PAPER)
	var title: Font = get_theme_font(&"font", &"TitleM")
	var words: Font = get_theme_font(&"font", &"Label")
	var left: float = PAPER.position.x + 20.0
	var right: float = PAPER.end.x - 20.0
	var y: float = PAPER.position.y + 38.0
	draw_string(title, Vector2(left, y), "SELL YOUR SPARES?", 0, -1, UiStyle.TITLE_M, UiStyle.INK)
	y += 28.0
	for k: int in mini(_rows.size(), MOST):
		var last: bool = k == MOST - 1 and _rows.size() > MOST
		var what: String = "and %d more" % (_rows.size() - k) if last else _rows[k][0]
		draw_string(words, Vector2(left, y), what, 0, -1, UiStyle.SMALL, UiStyle.INK)
		if not last:
			_right(words, _rows[k][1], Vector2(right, y), UiStyle.SMALL)
		y += LINE
	draw_rect(Rect2(left, y - 8.0, right - left, 2.0), UiStyle.INK)
	y += 18.0
	draw_string(title, Vector2(left, y), "TOTAL", 0, -1, UiStyle.TITLE_M, UiStyle.INK)
	_right(title, _total, Vector2(right, y), UiStyle.TITLE_M)
	var at := Vector2(left, y + 24.0)
	var room: float = right - left
	draw_multiline_string(words, at, KEEPS, 0, room, UiStyle.SMALL, 3, UiStyle.PAPER_MUTE)


func _right(font: Font, shown: String, at: Vector2, px: int) -> void:
	var wide: float = font.get_string_size(shown, 0, -1, px).x
	draw_string(font, at - Vector2(wide, 0), shown, 0, -1, px, UiStyle.INK)
