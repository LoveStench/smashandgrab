class_name Deck
extends Room
## The deck, where you always start (Draft 70): the ship cut open, each machine a
## place, with how many things can be finished there on its name. The launch bay is
## the biggest, because that is how you play, and the rift outside lights it. The mess
## hall is a door slid open on the crew at their soup. A yellow "!" is a quest nobody
## has taken.

const PICTURE: Texture2D = preload("res://assets/art/ui/deck.png")
## The ship hangs this far down the screen.
const DOWN := 24.0
## Behind the launch bay's opening.
const RIFT_AT := Vector2(832, 270)
## Candle flames, on the picture: the altar's, and those that have spread from it.
const CANDLES: Array[Vector2] = [
	Vector2(626, 287),
	Vector2(640, 299),
	Vector2(688, 295),
	Vector2(705, 279),
	Vector2(676, 308),
	Vector2(443, 349),
	Vector2(457, 367),
	Vector2(473, 337),
	Vector2(488, 375),
	Vector2(566, 379),
	Vector2(578, 365),
	Vector2(594, 343),
	Vector2(607, 359),
]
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
const SIGN_FILL := Color("2f2a3a")
const SIGN_FILL_ON := Color("463c5c")
## The rift's own light, along the foot of the sign.
const SIGN_LIGHT := Color("b78cff")

var _news: DeckNews
var _bounties: BountyList
var _spots: Dictionary[String, FaceButton] = { }
var _time: float = 0.0


func build() -> void:
	for id: String in RoomList.IDS:
		_spots[id] = FaceButton.make(self, SPOTS[id], screen.go.bind(id), _draw_spot.bind(id))
	_bounties = BountyList.new(self, _open_board)


## The rift moves and the candles flicker while you are here.
func _process(delta: float) -> void:
	if not is_visible_in_tree() or _spots.is_empty():
		return
	_time += delta
	queue_redraw()


func _open_board() -> void:
	screen.go("quests")
	screen.quests().open_board()


func bounties() -> BountyList:
	return _bounties


func spot(id: String) -> FaceButton:
	return _spots[id]


## The machine and its name together, on the screen (the first run lights it).
func lit_box(id: String) -> Rect2:
	var box: Rect2 = _spots[id].get_global_rect()
	if id == "launch":
		return box
	var plate: Rect2 = _plate(id)
	plate.position += box.position
	return box.merge(plate)


func count(id: String) -> int:
	return _news.count(id)


## A quest is waiting to be taken in the room `id`.
func has_offer(id: String) -> bool:
	return _news.has_offer(id)


func refresh() -> void:
	_news = screen.deeds.news_of_deck()
	_bounties.show_all(QuestNotice.all(_news, screen.profile, screen.catalog, screen.content))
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
	draw_texture(PICTURE, Vector2(0, DOWN))
	_draw_lights()
	var bits: String = MothershipScreen.group(screen.profile.bit_pool.bits)
	Ink.bits(self, bits, Rect2(840, 2, 104, 32), true, UiStyle.BITS, Ink.RIGHT)


## Candles that flicker, and the lamp on the mast.
func _draw_lights() -> void:
	for at: Vector2 in CANDLES:
		TitleBackdrop.flicker(self, at + Vector2(0, DOWN), _time)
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
	var wide: float = _name_wide(id)
	var offer: bool = _news != null and _news.has_offer(id)
	var plate: Rect2 = _plate(id)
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


func _name_wide(id: String) -> float:
	return Ink.wide(RoomList.TITLES[id], &"TitleS") + 16.0


## The plate over a machine, from the machine's own corner, with room for its marks.
func _plate(id: String) -> Rect2:
	var has_mark: bool = _news != null and _news.count(id) > 0
	has_mark = has_mark or (id == "altar" and not screen.altar_is_open())
	var offer: bool = _news != null and _news.has_offer(id)
	var full: float = _name_wide(id) + (28.0 if has_mark else 0.0) + (24.0 if offer else 0.0)
	return Rect2(roundf((SPOTS[id].size.x - full) * 0.5), -34, full, 26)


## The biggest name on the deck, lit from below by the rift.
func _draw_sign(it: FaceButton) -> void:
	it.draw_rect(SIGN.grow(3.0), UiStyle.SHADOW)
	it.draw_rect(SIGN, SIGN_FILL_ON if it.is_hovered() else SIGN_FILL)
	it.draw_rect(Rect2(SIGN.position.x, SIGN.end.y - 2.0, SIGN.size.x, 2), SIGN_LIGHT)
	Ink.say(it, RoomList.TITLES["launch"], SIGN, &"TitleM", UiStyle.PAPER, Ink.CENTRE, 24)
