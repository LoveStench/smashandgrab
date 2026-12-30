class_name RaidCallouts
extends Node2D
## The two messages of a raid (docs/ui-style.md §7; Draft 91): how angry the
## horde is now, at the top centre, and rare or better loot, to the right of it.
## Both are on plain plates. One at a time, each under a second: the rest wait,
## and loot gives way to the horde. This is a node of the
## level, under the enemy fire, that keeps itself on the screen; the HUD, which
## is over everything, tells it what to show.

## As wide as the longest message.
const BURST := Rect2(320, 62, 320, 60)
const TICKET := Rect2(580, 62, 212, 42)
const BIG_SIZE := 32
## More than this many tickets waiting and the oldest is dropped.
const MOST_WAITING := 3

var _burst: Message
var _ticket: LootTicket
var _bursts: Array[Dictionary] = []
var _loot: Array[Dictionary] = []
var _left: float = 0.0


func _ready() -> void:
	# After the camera has moved, or the callouts would trail a frame behind.
	process_priority = 100
	_burst = Message.new()
	_burst.size = BURST.size
	_burst.position = BURST.position
	add_child(_burst)
	_ticket = LootTicket.new()
	_ticket.size = TICKET.size
	_ticket.position = TICKET.position
	add_child(_ticket)
	_burst.hide()
	_ticket.hide()


## "THE HORDE IS ANGRY" over "ALL LOOT X2", in the colours of `rank`.
func shout(big: String, small: String, rank: int = 0) -> void:
	_bursts.append({ "big": big, "small": small, "rank": rank })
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
	var next: Dictionary = _bursts.pop_front()
	_burst.big = next["big"]
	_burst.small = next["small"]
	_burst.rank = next["rank"]
	_burst.queue_redraw()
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


## A line in the fire's colour over what the loot is worth, on a plate as wide as
## its words, with a strip of the same fire along its foot.
class Message:
	extends Control

	const EDGE := 18.0
	const BIG_AT := 31.0
	const SMALL_AT := 50.0

	var big: String = ""
	var small: String = ""
	var rank: int = 0


	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE


	func _draw() -> void:
		var middle: float = size.x * 0.5
		var words: float = maxf(HudParts.wide(big, BIG_SIZE), HudParts.wide(small))
		var wide: float = roundf(words + EDGE * 2.0)
		var plate := Rect2(roundf(middle - wide * 0.5), 0, wide, size.y)
		HudParts.plate(self, plate)
		var strip := Rect2(plate.position.x + 2, size.y - 5, wide - 4, 3)
		draw_rect(strip, RaidPalette.RANKS[rank])
		var ink: Color = RaidPalette.RANK_TEXT[rank]
		var align := HORIZONTAL_ALIGNMENT_CENTER
		HudParts.words(self, Vector2(middle, BIG_AT), big, ink, BIG_SIZE, align, 0)
		var foot := Vector2(middle, SMALL_AT)
		HudParts.words(self, foot, small, UiStyle.PAPER, UiStyle.SMALL, align, 0)


## What you just picked up: its picture in a frame of its rarity, its name, and
## what it is.
class LootTicket:
	extends Control

	var title: String = ""
	var words: String = ""
	var colour: Color = UiStyle.PAPER
	var picture: Texture2D


	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE


	func _draw() -> void:
		HudParts.plate(self, Rect2(Vector2.ZERO, size))
		var well := Rect2(5, 5, 32, 32)
		draw_rect(well, colour)
		draw_rect(well.grow(-2.0), HudParts.BAR_BACK)
		if picture != null:
			draw_texture_rect(picture, well, false)
		var room: float = size.x - 50.0
		var left := HORIZONTAL_ALIGNMENT_LEFT
		var font: Font = UiStyle.font()
		draw_string(font, Vector2(44, 19), title, left, room, UiStyle.SMALL, UiStyle.PAPER)
		draw_string(font, Vector2(44, 34), words, left, room, UiStyle.SMALL, colour.lightened(0.25))
