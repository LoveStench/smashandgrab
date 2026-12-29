class_name Deck
extends Room
## The deck, where you always start (Draft 70): the ship cut open, each machine a
## place, with how many things can be finished there on its name. The launch bay is
## the biggest, because that is how you play, and it is open to the rift outside. A yellow "!" is a quest nobody has taken.

const PICTURE: Texture2D = preload("res://assets/art/ui/deck.png")
## The ship hangs this far down the screen.
const DOWN := 24.0
const RIFT_AT := Vector2(720, 286)
## Behind the launch bay's opening: only stars, so the ship in it stands out.
const OPENING := Rect2(730, 100, 190, 300)
## The altar's candle flames, on the picture.
const CANDLES: Array[Vector2] = [
	Vector2(626, 287),
	Vector2(640, 299),
	Vector2(688, 295),
	Vector2(705, 279),
	Vector2(676, 308),
]
const CANDLE_LIGHT := Color("ffae2a")
const MAST := Rect2(637, 16, 4, 4)
const MAST_ON := Color("ff4a3a")
const MAST_OFF := Color("5a1014")
## Room -> its machine in the picture.
const SPOTS: Dictionary[String, Rect2] = {
	"shop": Rect2(54, 178, 150, 246),
	"quests": Rect2(206, 182, 140, 242),
	"bench": Rect2(354, 186, 132, 238),
	"upgrades": Rect2(496, 162, 112, 262),
	"altar": Rect2(618, 186, 100, 238),
	"launch": Rect2(728, 110, 190, 316),
}
## The sign, from the top left of the launch bay.
const SIGN := Rect2(5, 2, 180, 36)
const LAMPS := 10
const LAMP_SECONDS := 0.12

var _news: DeckNews
var _spots: Dictionary[String, FaceButton] = { }
var _lamp: int = 0
var _lamp_left: float = 0.0
var _time: float = 0.0


func build() -> void:
	for id: String in RoomList.IDS:
		_spots[id] = FaceButton.make(self, SPOTS[id], screen.go.bind(id), _draw_spot.bind(id))


## The lights round the launch bay's sign run while you are here.
func _process(delta: float) -> void:
	if not is_visible_in_tree() or _spots.is_empty():
		return
	_time += delta
	queue_redraw()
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
	var drift := Vector2(_time * 4.0, 0.0)
	SpacePicture.draw_sky(self, drift)
	SpacePicture.draw_rift(self, RIFT_AT, 1.0, _time)
	SpacePicture.draw_sky(self, drift, OPENING)
	draw_texture(PICTURE, Vector2(0, DOWN))
	_draw_lights()
	var bits: String = MothershipScreen.group(screen.profile.bit_pool.bits)
	Ink.bits(self, bits, Rect2(840, 2, 104, 32), true, UiStyle.BITS, Ink.RIGHT)


## Candles that flicker, and the lamp on the mast.
func _draw_lights() -> void:
	for at: Vector2 in CANDLES:
		var glow: float = 0.1 + 0.05 * (1.0 + sin(_time * 9.0 + at.x) * sin(_time * 5.3 + at.y))
		var flame: Vector2 = at + Vector2(0, DOWN)
		draw_rect(Rect2(flame - Vector2(9, 12), Vector2(18, 20)), Color(CANDLE_LIGHT, glow))
		draw_rect(Rect2(flame - Vector2(5, 8), Vector2(10, 12)), Color(CANDLE_LIGHT, glow))
	var mast := Rect2(MAST.position + Vector2(0, DOWN), MAST.size)
	draw_rect(mast, MAST_ON if int(_time) % 2 == 0 else MAST_OFF)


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
