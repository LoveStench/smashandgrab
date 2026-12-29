class_name RaidCallouts
extends Node2D
## The three things the company shouts about in a raid (docs/ui-style.md §7):
## a rank up and the life pod as a yellow burst at the top centre, and rare or
## better loot as a paper ticket on the right. One at a time, each under a
## second: the rest wait, and loot gives way to a burst. This is a node of the
## level, under the enemy fire, that keeps itself on the screen; the HUD, which
## is over everything, tells it what to show.

const BURST := Rect2(355, 62, 250, 104)
const TICKET := Rect2(680, 96, 212, 42)
const POINT := 8.0
const BURST_POINTS := 16
## More than this many tickets waiting and the oldest is dropped.
const MOST_WAITING := 3

var _burst: PriceBurst
var _ticket: LootTicket
var _bursts: Array[PackedStringArray] = []
var _loot: Array[Dictionary] = []
var _left: float = 0.0


func _ready() -> void:
	# After the camera has moved, or the callouts would trail a frame behind.
	process_priority = 100
	_burst = PriceBurst.new()
	_burst.points = BURST_POINTS
	_burst.size = BURST.size
	_burst.position = BURST.position
	add_child(_burst)
	_ticket = LootTicket.new()
	_ticket.size = TICKET.size
	_ticket.position = TICKET.position
	add_child(_ticket)
	_burst.hide()
	_ticket.hide()


## "RANK A" over "ALL LOOT X2".
func shout(big: String, small: String) -> void:
	_bursts.append(PackedStringArray([big, small]))
	if _ticket.visible:
		_ticket.hide()
		_left = 0.0


func show_loot(item_name: String, words: String, colour: Color, picture: Texture2D) -> void:
	_loot.append({ "name": item_name, "words": words, "colour": colour, "picture": picture })
	if _loot.size() > MOST_WAITING:
		_loot.pop_front()


## Nothing more to say: the run is over.
func clear() -> void:
	_bursts.clear()
	_loot.clear()
	_left = 0.0
	_burst.hide()
	_ticket.hide()


## The words on screen now, "" with nothing up.
func words() -> String:
	if _burst.visible:
		return "%s\n%s" % [_burst.big, _burst.small]
	return _ticket.title if _ticket.visible else ""


## Where a burst covers the screen now, or an empty Rect2.
func burst_area() -> Rect2:
	return BURST if _burst.visible else Rect2()


func _process(delta: float) -> void:
	global_transform = get_canvas_transform().affine_inverse()
	_left -= delta
	if _left > 0.0:
		return
	_burst.hide()
	_ticket.hide()
	if not _bursts.is_empty():
		_next_burst()
	elif not _loot.is_empty():
		_next_ticket()


func _next_burst() -> void:
	var next: PackedStringArray = _bursts.pop_front()
	_burst.big = next[0]
	_burst.small = next[1]
	_burst.show()
	_left = UiStyle.CALLOUT
	UiMotion.stamp(_burst)


func _next_ticket() -> void:
	var next: Dictionary = _loot.pop_front()
	_ticket.title = next["name"]
	_ticket.words = next["words"]
	_ticket.colour = next["colour"]
	_ticket.picture = next["picture"]
	_ticket.queue_redraw()
	_ticket.show()
	_left = UiStyle.CALLOUT
	UiMotion.slap(_ticket, TICKET.position)


## The paper ticket, pointing at the player.
class LootTicket:
	extends Control

	var title: String = ""
	var words: String = ""
	var colour: Color = UiStyle.PAPER
	var picture: Texture2D


	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE


	func _draw() -> void:
		var half: float = size.y * 0.5
		var sheet := PackedVector2Array(
			[Vector2(0, half), Vector2(POINT, 0), Vector2(size.x, 0), size, Vector2(POINT, size.y)]
		)
		draw_colored_polygon(sheet, UiStyle.PAPER)
		var well := Rect2(POINT + 4.0, 3.0, size.y - 6.0, size.y - 6.0)
		draw_rect(well, UiStyle.WELL)
		draw_rect(well.grow(-1.0), colour, false, 2.0)
		if picture != null:
			draw_texture_rect(picture, well.grow(-2.0), false)
		var x: float = well.end.x + 8.0
		var font: Font = get_theme_font(&"font", &"Label")
		var room: float = size.x - x - 6.0
		draw_string(font, Vector2(x, 18), title, 0, room, UiStyle.SMALL, UiStyle.INK)
		draw_string(font, Vector2(x, 34), words, 0, room, UiStyle.SMALL, UiStyle.PAPER_MUTE)
