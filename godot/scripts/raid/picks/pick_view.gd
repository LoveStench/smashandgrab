class_name PickView
extends Node2D
## Pick one of three on the floor (Draft 68, art bible art_raid_pick): paper
## price cards with a yellow edge, the name on an ink plate and what it does
## below. The nearest one says so by turning yellow. Over loot and creatures:
## it is a choice, and it must be read in a glance.

const TEXTURE := preload("res://assets/art/raid/picks.png")
const FRAME := 16
const CARD := 26.0
const EDGE := 3.0
const NAME_DROP := 34.0
const TEXT_DROP := 50.0
const POP_SECONDS := 0.18
const BOB := 2.0

var offer: PickOffer
var player: RaidPlayer

var _time: float = 0.0
var _shown: bool = false


func _process(delta: float) -> void:
	_time += delta
	if offer.is_open() or _shown:
		queue_redraw()
	_shown = offer.is_open()


## The one the player is closest to, or -1.
func nearest() -> int:
	var best: int = -1
	for k: int in offer.positions.size():
		var gap: float = offer.positions[k].distance_to(player.position)
		if best < 0 or gap < offer.positions[best].distance_to(player.position):
			best = k
	return best


func _draw() -> void:
	if offer == null or not offer.is_open():
		return
	var pop: float = clampf(offer.age / POP_SECONDS, 0.0, 1.0)
	var close: int = nearest()
	for k: int in offer.positions.size():
		_draw_card(offer.positions[k], offer.picks[k], pop, k == close)


func _draw_card(at: Vector2, pick: PickDef, pop: float, close: bool) -> void:
	var lift: float = roundf(sin(_time * 4.0) * BOB)
	var size: float = roundf(CARD * (1.4 - 0.4 * pop))
	var card := Rect2(
		(at - Vector2(size, size) * 0.5 + Vector2(0, lift)).round(),
		Vector2(size, size),
	)
	draw_rect(
		Rect2(at + Vector2(-CARD * 0.5, CARD * 0.5 + 3.0), Vector2(CARD, 3)),
		Color(UiStyle.INK, 0.5),
	)
	draw_rect(card.grow(EDGE + 1.0), UiStyle.INK)
	draw_rect(card.grow(EDGE), UiStyle.BRAND)
	draw_rect(card, UiStyle.PAPER)
	var icon := Rect2(card.get_center().round() - Vector2(8, 8), Vector2(FRAME, FRAME))
	draw_texture_rect_region(TEXTURE, icon, Rect2(pick.icon * FRAME, 0, FRAME, FRAME))
	if pop < 1.0:
		return
	WorldTag.draw(
		self,
		at + Vector2(0, NAME_DROP + 4.0),
		pick.name,
		UiStyle.BRAND if close else UiStyle.PAPER,
	)
	WorldTag.draw(
		self,
		at + Vector2(0, TEXT_DROP + 4.0),
		pick.text,
		UiStyle.PAPER if close else UiStyle.MUTE,
	)
