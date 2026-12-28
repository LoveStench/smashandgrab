class_name Receipt
extends Control
## The company's receipt: what the player is about to agree to, line by line,
## with the total. `show_sum` puts it up at once; `print_sum` prints it a line
## at a time and stamps the total. Printing never blocks input: the next call
## replaces it.

const HEAD := "BARGAIN BRETHREN"
const LINE := 17.0
const PAD := 12.0
const TOOTH := 4.0
## Room the big words take under the head.
const BIG := 50.0
const HEAD_TALL := 28.0

@export var words_when_empty: String = ""
## The company's name along the top.
@export var headed: bool = true

var rows: Array[PackedStringArray] = []
var total: String = ""
var foot: String = ""
## Big words under the head ("RANK A"), or "".
var big: String = ""

var _shown: int = 0
var _left: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Each row is [what, how much].
func show_sum(lines: Array[PackedStringArray], sum: String, last_words: String = "") -> void:
	rows = lines
	total = sum
	foot = last_words
	_shown = rows.size() + 1
	queue_redraw()


func print_sum(lines: Array[PackedStringArray], sum: String, last_words: String = "") -> void:
	show_sum(lines, sum, last_words)
	_shown = 0
	_left = UiStyle.RECEIPT_LINE


func is_printing() -> bool:
	return _shown <= rows.size()


func _process(delta: float) -> void:
	if not is_printing():
		return
	_left -= delta
	while _left <= 0.0 and is_printing():
		_shown += 1
		_left += UiStyle.RECEIPT_LINE
	queue_redraw()


## How long the paper is: as long as its lines need, and never past `size`.
func length() -> float:
	if rows.is_empty():
		return minf(96.0, size.y)
	var needed: float = _top() + mini(rows.size(), _room()) * LINE + _under()
	return minf(needed, size.y)


func _draw() -> void:
	draw_colored_polygon(_sheet(Vector2(3, 3)), UiStyle.SHADOW)
	draw_colored_polygon(_sheet(Vector2.ZERO), UiStyle.PAPER)
	var title: Font = get_theme_font(&"font", &"TitleM")
	if headed:
		_centred(title, HEAD, 21.0, UiStyle.TITLE_S)
		_rule(HEAD_TALL)
	if rows.is_empty():
		_draw_empty()
		return
	var fits: int = _room()
	if not big.is_empty():
		_draw_big(title)
	var y: float = _top()
	for k: int in mini(mini(_shown, rows.size()), fits):
		var last: bool = k == fits - 1 and rows.size() > fits
		_line(
			rows[k][0] if not last else "and %d more" % (rows.size() - k),
			"" if last else rows[k][1],
			y,
		)
		y += LINE
	if _shown <= rows.size():
		return
	_rule(y - 10.0)
	_draw_total(title, y + 14.0)
	if not foot.is_empty():
		_wrapped(foot, y + 34.0)


## How many rows fit over the total and the foot.
func _room() -> int:
	return maxi(floori((size.y - _top() - _under()) / LINE), 1)


func _top() -> float:
	return _lead() + 17.0 + (BIG if not big.is_empty() else 0.0)


func _lead() -> float:
	return HEAD_TALL if headed else 0.0


## As large as the paper allows.
func _draw_big(title: Font) -> void:
	var room: float = size.x - PAD * 2.0
	for px: int in [UiStyle.TITLE_XL, UiStyle.TITLE_L, UiStyle.TITLE_M]:
		if title.get_string_size(big, 0, -1, px).x <= room or px == UiStyle.TITLE_M:
			_centred(title, big, _lead() + 28.0 + px * 0.36, px)
			return


## The total, and under it the foot's lines.
func _under() -> float:
	if foot.is_empty():
		return 26.0
	var font: Font = get_theme_font(&"font", &"Label")
	var room: float = size.x - PAD * 2.0
	return 26.0 + font.get_multiline_string_size(foot, 0, room, UiStyle.SMALL).y


func _draw_total(title: Font, y: float) -> void:
	draw_string(title, Vector2(PAD, y), "TOTAL", 0, -1, UiStyle.TITLE_S, UiStyle.INK)
	var wide: float = title.get_string_size(total, 0, -1, UiStyle.TITLE_M).x
	var at := Vector2(size.x - PAD - wide, y + 2.0)
	draw_string(title, at, total, 0, -1, UiStyle.TITLE_M, UiStyle.INK)


func _draw_empty() -> void:
	_wrapped(words_when_empty, 48.0)


func _line(what: String, much: String, y: float) -> void:
	var font: Font = get_theme_font(&"font", &"Label")
	var wide: float = font.get_string_size(much, 0, -1, UiStyle.SMALL).x
	var room: float = size.x - PAD * 2.0 - wide - 6.0
	draw_string(font, Vector2(PAD, y), what, 0, room, UiStyle.SMALL, UiStyle.INK)
	var at := Vector2(size.x - PAD - wide, y)
	draw_string(font, at, much, 0, -1, UiStyle.SMALL, UiStyle.INK)


func _wrapped(words: String, y: float) -> void:
	var font: Font = get_theme_font(&"font", &"Label")
	var room: float = size.x - PAD * 2.0
	var colour: Color = UiStyle.PAPER_MUTE
	draw_multiline_string(font, Vector2(PAD, y), words, 0, room, UiStyle.SMALL, 4, colour)


func _centred(font: Font, words: String, y: float, font_size: int) -> void:
	var wide: float = font.get_string_size(words, 0, -1, font_size).x
	draw_string(
		font,
		Vector2(roundf((size.x - wide) * 0.5), y),
		words,
		0,
		-1,
		font_size,
		UiStyle.INK,
	)


func _rule(y: float) -> void:
	draw_rect(Rect2(PAD, y, size.x - PAD * 2.0, 1.0), UiStyle.INK)


## Straight down to a torn lower edge.
func _sheet(shift: Vector2) -> PackedVector2Array:
	var tall: float = length()
	var made := PackedVector2Array([Vector2.ZERO + shift, Vector2(size.x, 0) + shift])
	var teeth: int = floori(size.x / (TOOTH * 2.0))
	var step: float = size.x / teeth
	for k: int in range(teeth, 0, -1):
		made.append(Vector2(k * step, tall - TOOTH) + shift)
		made.append(Vector2((k - 0.5) * step, tall) + shift)
	made.append(Vector2(0, tall - TOOTH) + shift)
	return made
