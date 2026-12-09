class_name BulkheadView
extends Node2D
## Code-drawn bulkhead state markers (in-house, see art bible fx_bulkhead):
## open = teal frame posts at each end, closed = steel slab with teal
## hazard stripes and an HP bar, broken = torn remains. The bulkhead the
## player can reach shows an F prompt.

const STEEL := Color("5a606e")
const STEEL_DARK := Color("2c3038")
const TORN := Color("1c1e24")
const HP_BACK := Color(0, 0, 0, 0.6)
const PROMPT_FONT_SIZE := 10

var bulkheads: Bulkheads
## Bulkhead in the player's reach (shows the prompt), or -1.
var highlight: int = -1


func sync(doors: Bulkheads, reachable: int) -> void:
	bulkheads = doors
	highlight = reachable
	queue_redraw()


func _draw() -> void:
	if bulkheads == null:
		return
	for i: int in bulkheads.count():
		for cell: Vector2i in bulkheads.cells(i):
			var rect := Rect2(Vector2(cell) * RoomGrid.TILE, Vector2.ONE * RoomGrid.TILE)
			match bulkheads.states[i]:
				Bulkheads.State.OPEN:
					_draw_open(rect)
				Bulkheads.State.CLOSED:
					_draw_closed(rect)
				Bulkheads.State.BROKEN:
					_draw_broken(rect)
		if bulkheads.states[i] == Bulkheads.State.CLOSED:
			_draw_hp(i)
	if highlight >= 0:
		_draw_prompt(bulkheads.bounds(highlight))


func _draw_open(rect: Rect2) -> void:
	var c := RaidPalette.BULKHEAD * Color(1, 1, 1, 0.55)
	draw_rect(Rect2(rect.position, Vector2(4, 4)), c)
	draw_rect(Rect2(rect.end - Vector2(4, 4), Vector2(4, 4)), c)


func _draw_closed(rect: Rect2) -> void:
	draw_rect(rect, STEEL_DARK)
	draw_rect(rect.grow(-2), STEEL)
	for k: int in 3:
		var y: float = rect.position.y + 6 + k * 9
		draw_line(
			Vector2(rect.position.x + 3, y + 4),
			Vector2(rect.end.x - 3, y),
			RaidPalette.BULKHEAD,
			2.0,
		)


func _draw_broken(rect: Rect2) -> void:
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 5)), TORN)
	draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 5), Vector2(rect.size.x, 5)), TORN)


func _draw_hp(i: int) -> void:
	var fraction: float = bulkheads.hp[i] / bulkheads.max_hp()
	var top: Rect2 = bulkheads.bounds(i)
	var at := Vector2(top.get_center().x - 16, top.position.y - 8)
	draw_rect(Rect2(at, Vector2(32, 4)), HP_BACK)
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(30 * fraction, 2)), RaidPalette.BULKHEAD)


## Drawn above the bulkhead (above its HP bar when closed).
func _draw_prompt(bounds: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font
	var spot := Vector2(bounds.get_center().x - 4, bounds.position.y - 14)
	draw_rect(Rect2(spot + Vector2(-3, -10), Vector2(14, 14)), HP_BACK)
	draw_string(font, spot, "F", HORIZONTAL_ALIGNMENT_LEFT, -1, PROMPT_FONT_SIZE, Color.WHITE)
