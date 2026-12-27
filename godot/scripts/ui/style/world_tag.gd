class_name WorldTag
extends RefCounted
## A word pinned to something in the raid (a price, FULL, a life pod's state):
## the same small ink plate for all of them. A prompt puts its key on a paper
## block in front, so a key never looks like part of the words.

const PAD := 4.0
const TALL := 16.0
## From the plate's top to the text's baseline.
const BASE := 12.0
const BACK := Color(UiStyle.INK, 0.85)


## Draws on `canvas` with the plate's bottom edge centred on `foot`. `key` is
## the key to press ("" for a plain tag).
static func draw(
	canvas: CanvasItem,
	foot: Vector2,
	text: String,
	colour: Color = UiStyle.PAPER,
	key: String = "",
) -> void:
	var font: Font = UiStyle.font()
	var words: float = _wide(font, text)
	var block: float = 0.0 if key.is_empty() else _wide(font, key)
	var at := Vector2(foot.x - (words + block) * 0.5, foot.y - TALL).round()
	canvas.draw_rect(Rect2(at, Vector2(words + block, TALL)), BACK)
	if block > 0.0:
		canvas.draw_rect(Rect2(at, Vector2(block, TALL)), UiStyle.PAPER)
		_write(canvas, font, at, key, UiStyle.INK)
	if words > 0.0:
		_write(canvas, font, at + Vector2(block, 0), text, colour)


static func _wide(font: Font, text: String) -> float:
	if text.is_empty():
		return 0.0
	return font.get_string_size(text, 0, -1, UiStyle.SMALL).x + PAD * 2.0


static func _write(canvas: CanvasItem, font: Font, at: Vector2, text: String, ink: Color) -> void:
	canvas.draw_string(font, at + Vector2(PAD, BASE), text, 0, -1, UiStyle.SMALL, ink)
