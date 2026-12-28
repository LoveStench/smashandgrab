class_name Deck
extends Room
## The deck, where you always start (Draft 70): each machine is a place, with how
## many things can be finished there on its name. The launch bay is the biggest
## thing on it, because that is how you play; SAME AGAIN is at its foot. On the
## wall, the receipt of the run that just ended and the tracked things.

const PICTURE: Texture2D = preload("res://assets/art/ui/deck.png")
## Room -> its machine in the picture.
const SPOTS: Dictionary[String, Rect2] = {
	"shop": Rect2(26, 54, 144, 200),
	"quests": Rect2(234, 54, 172, 176),
	"bench": Rect2(466, 54, 144, 200),
	"upgrades": Rect2(26, 304, 132, 222),
	"altar": Rect2(174, 304, 96, 222),
	"launch": Rect2(658, 40, 298, 486),
}
const SLIP := Rect2(304, 284, 340, 88)
const UNDER_SLIP := Vector2(304, 380)
const ROW := Vector2(340, 88)
## Behind two rows of things, down to the arrows on the wall.
const BOARD := Rect2(300, 280, 348, 202)
const CARDS_IN_ROW := 4
const CARD := Vector2(68, 44)
const CARD_STEP := 78.0
const MOST_HAUL := 6
const SIGN := Rect2(12, 4, 274, 42)
const LAMPS := 13
const LAMP_SECONDS := 0.12
const AGAIN := Rect2(680, 476, 254, 38)

var report: RunReport
var _news: DeckNews
var _spots: Dictionary[String, FaceButton] = { }
var _cards: Array[FaceButton] = []
var _shown: Array[Tracking] = []
var _more: int = 0
var _again: FaceButton
var _lamp: int = 0
var _lamp_left: float = 0.0


func build() -> void:
	report = screen.report
	for id: String in RoomList.IDS:
		_spots[id] = FaceButton.make(self, SPOTS[id], screen.go.bind(id), _draw_spot.bind(id))
	for k: int in _most_cards():
		var box := Rect2(_card_place(k) + Vector2(10, 9), CARD)
		_cards.append(FaceButton.make(self, box, _open_card.bind(k), _draw_card.bind(k)))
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


## Without a receipt the tracked things have its place too.
func _most_cards() -> int:
	return CARDS_IN_ROW if report != null else CARDS_IN_ROW * 2


## The top left of the k-th tracked thing.
func _card_place(k: int) -> Vector2:
	var from: Vector2 = SLIP.position if report == null else UNDER_SLIP
	return from + Vector2(CARD_STEP * (k % CARDS_IN_ROW), ROW.y * floorf(float(k) / CARDS_IN_ROW))


func spot(id: String) -> FaceButton:
	return _spots[id]


func count(id: String) -> int:
	return _news.count(id)


func again_button() -> Button:
	return _again


## The tracked things shown, closest to done first.
func shown() -> Array[Tracking]:
	return _shown


func refresh() -> void:
	_news = screen.deeds.news_of_deck()
	var all: Array[Tracking] = _followed()
	_shown = all.slice(0, _most_cards())
	_more = all.size() - _shown.size()
	for k: int in _cards.size():
		_cards[k].visible = k < _shown.size()
	_again.visible = report != null or screen.profile.last_hulk != 0
	redraw_faces()


## What you track, or with nothing tracked the quests you have taken.
func _followed() -> Array[Tracking]:
	var list: TrackList = screen.deeds.tracked()
	if list.is_empty():
		for id: String in screen.profile.quests:
			list.add(
				Tracking.about(
					id,
					screen.profile,
					screen.catalog,
					screen.progression,
					screen.content.quests,
				)
			)
	return list.closest(screen.profile)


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
	draw_rect(Rect2(836, 2, 116, 32), UiStyle.WELL)
	var bits: String = MothershipScreen.group(screen.profile.bit_pool.bits)
	Ink.bits(self, bits, Rect2(840, 2, 104, 32), true, UiStyle.BITS, Ink.RIGHT)
	if _shown.size() > (0 if report != null else CARDS_IN_ROW):
		draw_rect(BOARD, UiStyle.SHADOW)
	if report != null:
		_draw_receipt()
	_draw_tracked()


func _draw_receipt() -> void:
	draw_rect(Rect2(SLIP.position + Vector2(4, 4), SLIP.size), UiStyle.SHADOW)
	draw_rect(SLIP, UiStyle.PAPER)
	var head: Rect2 = Rect2(SLIP.position + Vector2(14, 5), Vector2(230, 32))
	var words: String = "EXTRACTED" if report.extracted else report.head()
	Ink.say(self, words, head, &"LargeText", UiStyle.INK)
	var sum: String = report.total_text()
	var right: float = SLIP.end.x - 14.0
	var wide: float = Ink.wide(sum, &"LargeText")
	var ink: Color = UiStyle.INK if report.extracted else UiStyle.PAPER_WARN
	var box := Rect2(right - wide, SLIP.position.y + 5, wide, 32)
	Ink.say(self, sum, box, &"LargeText", ink)
	Ink.icon(self, "bits", Vector2(right - wide - 22, SLIP.position.y + 22), 2.0)
	var haul: Array[ItemDef] = report.best_items(screen.catalog)
	if haul.is_empty():
		return
	var most: int = mini(haul.size(), MOST_HAUL)
	var row := Rect2(SLIP.position + Vector2(14, 40), Vector2(most * 46.0 + 6.0, 48))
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
	var rows: float = ceilf(float(_shown.size()) / CARDS_IN_ROW)
	var box := Rect2(_card_place(0), Vector2(ROW.x, ROW.y * rows))
	draw_rect(box.grow(2.0), UiStyle.SHADOW)
	draw_rect(box, UiStyle.PLATE)
	for k: int in _shown.size():
		var far: Vector2i = _shown[k].so_far(screen.profile)
		var ready: bool = _shown[k].is_ready(screen.profile, screen.catalog, screen.progression)
		var under := Rect2(_card_place(k) + Vector2(0, 56), Vector2(CARD.x + 20, 28))
		if ready:
			Ink.icon(self, "tick", under.get_center(), 2.0)
			continue
		var words: String = "%s/%s" % [_short(far.x), _short(far.y)]
		var colour: Color = UiStyle.QUEST if far.x >= far.y else UiStyle.PAPER
		var fits: bool = Ink.wide(words, &"LargeText") <= CARD.x
		Ink.say(self, words, under, &"LargeText" if fits else &"Label", colour, Ink.CENTRE)
	if _more > 0:
		var last := Rect2(box.end.x - 28, box.end.y - 60, 28, 32)
		Ink.say(self, "+%d" % _more, last, &"LargeText", UiStyle.MUTE)


## 1400 -> "1.4k", so two of them fit under a picture.
static func _short(value: int) -> String:
	return str(value) if value < 1000 else "%sk" % String.num(value / 1000.0, 1).trim_suffix(".0")


func _draw_card(it: FaceButton, k: int) -> void:
	if k >= _shown.size():
		return
	it.draw_rect(it.area(), UiStyle.WELL if it.is_hovered() else UiStyle.SHADOW)
	if screen.profile.tracked.has(_shown[k].id):
		Ink.corner(it, Vector2.ZERO)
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
	Ink.say(it, RoomList.TITLES["launch"], SIGN, &"TitleL", UiStyle.INK, Ink.CENTRE)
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
	Ink.say(it, _again_words(), face, &"TitleS", UiStyle.PAPER, Ink.CENTRE)
	if not screen.stash_warning().is_empty():
		var stash: Stash = screen.profile.stash
		var tag := Rect2(face.end.x - 62, 0, 62, face.size.y)
		it.draw_rect(tag, UiStyle.DANGER)
		var words: String = "%d/%d" % [stash.used(), stash.capacity]
		Ink.say(it, words, tag, &"Label", Color.WHITE, Ink.CENTRE)
