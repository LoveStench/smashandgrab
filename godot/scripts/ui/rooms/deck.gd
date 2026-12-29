class_name Deck
extends Room
## The deck, where you always start (Draft 70): the ship cut open, each machine a
## place, with how many things can be finished there on its name. The launch bay is
## the biggest, because that is how you play. A yellow "!" is a quest nobody has taken.

const PICTURE: Texture2D = preload("res://assets/art/ui/deck.png")
## Room -> its machine in the picture.
const SPOTS: Dictionary[String, Rect2] = {
	"shop": Rect2(54, 154, 132, 246),
	"quests": Rect2(194, 158, 152, 242),
	"bench": Rect2(354, 162, 132, 238),
	"upgrades": Rect2(496, 138, 112, 262),
	"altar": Rect2(618, 162, 96, 238),
	"launch": Rect2(726, 100, 188, 300),
}
## The sign, from the top left of the launch bay.
const SIGN := Rect2(4, 6, 180, 36)
const LAMPS := 10
const LAMP_SECONDS := 0.12

var _news: DeckNews
var _spots: Dictionary[String, FaceButton] = { }
var _lamp: int = 0
var _lamp_left: float = 0.0


func build() -> void:
	for id: String in RoomList.IDS:
		_spots[id] = FaceButton.make(self, SPOTS[id], screen.go.bind(id), _draw_spot.bind(id))


## The lights round the launch bay's sign run while you are here.
func _process(delta: float) -> void:
	if not is_visible_in_tree() or _spots.is_empty():
		return
	_lamp_left -= delta
	if _lamp_left <= 0.0:
		_lamp_left = LAMP_SECONDS
		_lamp = (_lamp + 1) % 4
		_spots["launch"].queue_redraw()


func spot(id: String) -> FaceButton:
	return _spots[id]


func count(id: String) -> int:
	return _news.count(id)


## A quest is waiting to be taken in the room `id`.
func has_offer(id: String) -> bool:
	return _news.has_offer(id)


func refresh() -> void:
	_news = screen.deeds.news_of_deck()
	redraw_faces()


func confirm() -> void:
	screen.go("launch")

# --- Drawing ---


func _draw() -> void:
	if screen == null:
		return
	draw_texture_rect(PICTURE, Rect2(0, 0, 960, 540), false)
	var bits: String = MothershipScreen.group(screen.profile.bit_pool.bits)
	Ink.bits(self, bits, Rect2(840, 2, 104, 32), true, UiStyle.BITS, Ink.RIGHT)


func _draw_spot(it: FaceButton, id: String) -> void:
	if it.is_hovered():
		Ink.edge(it, it.area().grow(4.0), UiStyle.BRAND, 4.0)
	if id == "launch":
		_draw_sign(it)
		return
	var words: String = RoomList.TITLES[id]
	var ready: int = _news.count(id) if _news != null else 0
	var shut: bool = id == "altar" and not screen.altar_is_open()
	var wide: float = Ink.wide(words, &"TitleS") + 16.0
	var offer: bool = _news != null and _news.has_offer(id)
	var full: float = wide + (28.0 if ready > 0 or shut else 0.0) + (24.0 if offer else 0.0)
	var plate := Rect2(roundf((it.size.x - full) * 0.5), -34, full, 26)
	it.draw_rect(plate, UiStyle.SHADOW)
	Ink.say(it, words, Rect2(plate.position + Vector2(8, 0), Vector2(wide, 26)), &"TitleS")
	var badge := Rect2(plate.position + Vector2(wide + 4.0, 3), Vector2(20, 20))
	if offer:
		it.draw_rect(badge, UiStyle.BRAND)
		Ink.say(it, "!", badge, &"Label", UiStyle.INK, Ink.CENTRE)
		badge.position.x += 24.0
	if ready > 0:
		it.draw_rect(badge, UiStyle.QUEST)
		Ink.say(it, str(ready), badge, &"Label", UiStyle.INK, Ink.CENTRE)
	elif shut:
		Ink.icon(it, "lock", Vector2(plate.end.x - 16, -21), 1.0)


## The one big yellow thing on the deck, with lights running round it.
func _draw_sign(it: FaceButton) -> void:
	it.draw_rect(SIGN.grow(6.0), UiStyle.SHADOW)
	it.draw_rect(SIGN, UiStyle.BRAND)
	Ink.say(it, RoomList.TITLES["launch"], SIGN, &"TitleM", UiStyle.INK, Ink.CENTRE, 24)
	var step: float = SIGN.size.x / (LAMPS - 1)
	for k: int in LAMPS:
		var lit: bool = (k - _lamp + 4) % 4 == 0 or it.is_hovered()
		var colour: Color = UiStyle.PAPER if lit else UiStyle.TAPE.darkened(0.5)
		for y: float in [SIGN.position.y - 4.0, SIGN.end.y]:
			it.draw_rect(Rect2(roundf(SIGN.position.x + step * k) - 2.0, y, 4, 4), colour)
