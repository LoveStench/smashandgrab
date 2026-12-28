class_name Deck
extends Room
## The deck, where you always start (Draft 70): the ship cut open, each machine a
## place, with how many things can be finished there on its name. The launch bay is
## the biggest, because that is how you play; SAME AGAIN is at its foot. Under the
## ship, the receipt of the run that just ended, your quests and what you track.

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
const FOOT := 446.0
const TALL := 84.0
const SLIP_WIDE := 372.0
const GAP := 12.0
const CARD := Vector2(68, 44)
const CARD_STEP := 78.0
const MORE_WIDE := 32.0
const MOST_HAUL := 6
## The sign, from the top left of the launch bay.
const SIGN := Rect2(4, 6, 180, 36)
const LAMPS := 10
const LAMP_SECONDS := 0.12
const AGAIN := Rect2(744, 348, 152, 40)

var report: RunReport
var _news: DeckNews
var _spots: Dictionary[String, FaceButton] = { }
var _cards: Array[FaceButton] = []
var _shown: Array[Tracking] = []
var _more: int = 0
var _again: FaceButton
var _slip := Rect2()
var _board := Rect2()
var _lamp: int = 0
var _lamp_left: float = 0.0


func build() -> void:
	report = screen.report
	for id: String in RoomList.IDS:
		_spots[id] = FaceButton.make(self, SPOTS[id], screen.go.bind(id), _draw_spot.bind(id))
	for k: int in _most_cards():
		_cards.append(
			FaceButton.make(self, Rect2(Vector2.ZERO, CARD), _open_card.bind(k), _draw_card.bind(k))
		)
	_again = FaceButton.make(self, AGAIN, go_again, _draw_again)


## The lights round the launch bay's sign run while you are here.
func _process(delta: float) -> void:
	if not is_visible_in_tree() or _spots.is_empty():
		return
	_lamp_left -= delta
	if _lamp_left <= 0.0:
		_lamp_left = LAMP_SECONDS
		_lamp = (_lamp + 1) % 4
		_spots["launch"].queue_redraw()


func _most_cards() -> int:
	return 6 if report != null else 11


## The receipt and the things followed stand side by side, in the middle.
func _lay_out() -> void:
	var wide: float = CARD_STEP * _shown.size() + 10.0 if not _shown.is_empty() else 0.0
	if _more > 0:
		wide += MORE_WIDE
	var slip: float = SLIP_WIDE if report != null else 0.0
	var gap: float = GAP if slip > 0.0 and wide > 0.0 else 0.0
	var left: float = roundf((size.x - slip - gap - wide) * 0.5)
	_slip = Rect2(left, FOOT, slip, TALL)
	_board = Rect2(left + slip + gap, FOOT, wide, TALL)
	for k: int in _cards.size():
		_cards[k].visible = k < _shown.size()
		_cards[k].position = _board.position + Vector2(10 + CARD_STEP * k, 9)


func spot(id: String) -> FaceButton:
	return _spots[id]


func count(id: String) -> int:
	return _news.count(id)


func again_button() -> Button:
	return _again


## Your quests and the tracked things shown, closest to done first.
func shown() -> Array[Tracking]:
	return _shown


func refresh() -> void:
	_news = screen.deeds.news_of_deck()
	var all: Array[Tracking] = screen.deeds.followed().closest(screen.profile)
	_shown = all.slice(0, _most_cards())
	_more = all.size() - _shown.size()
	_lay_out()
	_again.visible = report != null or screen.profile.last_hulk != 0
	redraw_faces()


## To where the tracked thing is finished.
func _open_card(k: int) -> void:
	var thing: Tracking = _shown[k]
	if thing.is_quest():
		screen.go("quests")
	elif thing.is_recipe():
		screen.go("bench")
		screen.bench().pick(thing.id)
	else:
		screen.go("upgrades")
		screen.upgrade_room().pick(thing.id)


func confirm() -> void:
	screen.go("launch")

# --- Straight back out ---


## The same kit as last time, straight to the cannon. After a death it is put on
## again from the stash; if something is missing you see it in the launch bay
## instead, and with no gun to put on you go with the freebie.
func go_again() -> void:
	if _is_bare() and _can_rebuild():
		if not screen.load_up().kit.rebuild_last().is_empty():
			screen.go("launch")
			return
	elif _is_bare():
		screen.loadout.set_freebie(true)
	if screen.why_not_launch().is_empty():
		screen.enter_cannon()
	else:
		screen.go("launch")


func _is_bare() -> bool:
	return screen.profile.guns[0] == null


func _can_rebuild() -> bool:
	var kit: LastKit = screen.profile.last_kit
	return kit != null and kit.has_gun(screen.profile)


func _again_words() -> String:
	return "FREEBIE" if _is_bare() and not _can_rebuild() else "SAME AGAIN"

# --- Drawing ---


func _draw() -> void:
	if screen == null:
		return
	draw_texture_rect(PICTURE, Rect2(0, 0, 960, 540), false)
	var bits: String = MothershipScreen.group(screen.profile.bit_pool.bits)
	Ink.bits(self, bits, Rect2(840, 2, 104, 32), true, UiStyle.BITS, Ink.RIGHT)
	if report != null:
		_draw_receipt()
	_draw_tracked()


func _draw_receipt() -> void:
	draw_rect(_slip, UiStyle.PAPER)
	var head: Rect2 = Rect2(_slip.position + Vector2(14, 3), Vector2(230, 32))
	var words: String = "EXTRACTED" if report.extracted else report.head()
	Ink.say(self, words, head, &"LargeText", UiStyle.INK)
	var sum: String = report.total_text()
	var right: float = _slip.end.x - 14.0
	var wide: float = Ink.wide(sum, &"LargeText")
	var ink: Color = UiStyle.INK if report.extracted else UiStyle.PAPER_WARN
	var box := Rect2(right - wide, _slip.position.y + 3, wide, 32)
	Ink.say(self, sum, box, &"LargeText", ink)
	Ink.icon(self, "bits", Vector2(right - wide - 22, _slip.position.y + 20), 2.0)
	var haul: Array[ItemDef] = report.best_items(screen.catalog)
	if haul.is_empty():
		return
	var most: int = mini(haul.size(), MOST_HAUL)
	var row := Rect2(_slip.position + Vector2(14, 36), Vector2(most * 46.0 + 6.0, 48))
	draw_rect(row, UiStyle.PLATE)
	for k: int in most:
		var at := row.position + Vector2(26 + 46.0 * k, 24)
		Ink.item(self, haul[k], screen.catalog, at)
	if haul.size() > most:
		var after := Rect2(row.end.x + 8, row.position.y, 60, 48)
		Ink.say(self, "+%d" % (haul.size() - most), after, &"LargeText", UiStyle.INK)


func _draw_tracked() -> void:
	if _shown.is_empty():
		return
	draw_rect(_board, UiStyle.PLATE)
	for k: int in _shown.size():
		var far: Vector2i = _shown[k].so_far(screen.profile)
		var ready: bool = _shown[k].is_ready(screen.profile, screen.catalog, screen.progression)
		var under := Rect2(_board.position + Vector2(CARD_STEP * k, 54), Vector2(CARD.x + 20, 28))
		if ready:
			Ink.icon(self, "tick", under.get_center(), 2.0)
			continue
		var words: String = "%s/%s" % [_short(far.x), _short(far.y)]
		var colour: Color = UiStyle.QUEST if far.x >= far.y else UiStyle.PAPER
		var fits: bool = Ink.wide(words, &"LargeText") <= CARD.x
		Ink.say(self, words, under, &"LargeText" if fits else &"Label", colour, Ink.CENTRE)
	if _more > 0:
		var last := Rect2(_board.end.x - 32, _board.position.y + 16, 28, 32)
		Ink.say(self, "+%d" % _more, last, &"LargeText", UiStyle.MUTE)


## 1400 -> "1.4k", so two of them fit under a picture.
static func _short(value: int) -> String:
	return str(value) if value < 1000 else "%sk" % String.num(value / 1000.0, 1).trim_suffix(".0")


func _draw_card(it: FaceButton, k: int) -> void:
	if k >= _shown.size():
		return
	it.draw_rect(it.area(), UiStyle.WELL if it.is_hovered() else UiStyle.SHADOW)
	draw_thing(it, _shown[k], it.size * 0.5)


## What a tracked thing looks like: a gun, an item, or the icon of an upgrade or
## a quest.
func draw_thing(on: CanvasItem, thing: Tracking, at: Vector2) -> void:
	if thing.item != null:
		if thing.item.kind != "weapon" or not Ink.gun(on, thing.item.weapon, at, 1.0):
			Ink.icon(on, thing.item.icon, at)
	elif thing.node != null:
		Ink.icon(on, UpgradeLook.icon_of(thing.node), at, 2.0)
	elif thing.side != null:
		Ink.icon(on, QuestNotice.icon_for(thing.side.objective, screen.catalog), at)
	else:
		Ink.icon(on, thing.story.item, at)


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
	var full: float = wide + (28.0 if ready > 0 or shut else 0.0)
	var plate := Rect2(roundf((it.size.x - full) * 0.5), -34, full, 26)
	it.draw_rect(plate, UiStyle.SHADOW)
	Ink.say(it, words, Rect2(plate.position + Vector2(8, 0), Vector2(wide, 26)), &"TitleS")
	if ready > 0:
		var badge := Rect2(plate.end.x - 24, plate.position.y + 3, 20, 20)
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


func _draw_again(it: FaceButton) -> void:
	it.draw_rect(it.area(), UiStyle.SHADOW)
	var face := Rect2(Vector2.ZERO, it.size - Vector2(0, 3))
	it.draw_rect(face, UiStyle.BUTTON_HOVER if it.is_hovered() else UiStyle.BUTTON)
	var full: bool = not screen.stash_warning().is_empty()
	var words := face.grow_side(SIDE_RIGHT, -52.0) if full else face
	Ink.say(it, _again_words(), words, &"TitleS", UiStyle.PAPER, Ink.CENTRE)
	if full:
		var stash: Stash = screen.profile.stash
		var tag := Rect2(face.end.x - 52, 0, 52, face.size.y)
		it.draw_rect(tag, UiStyle.DANGER)
		var used: String = "%d/%d" % [stash.used(), stash.capacity]
		Ink.say(it, used, tag, &"Label", Color.WHITE, Ink.CENTRE)
