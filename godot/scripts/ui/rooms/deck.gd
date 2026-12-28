class_name Deck
extends Room
## The deck, where you always start (Draft 70): each machine is a place, with how
## many things can be finished there on its name. Under it, the receipt of the run
## that just ended, the tracked things closest to done, and the two ways out.

const PICTURE: Texture2D = preload("res://assets/art/ui/deck.png")
const FLOOR := 362.0
const STRIP := 424.0
## Room -> [left, top, width] of its machine.
const SPOTS := {
	"shop": [22, 104, 148],
	"quests": [194, 108, 176],
	"bench": [386, 112, 148],
	"upgrades": [546, 88, 132],
	"altar": [688, 108, 104],
	"launch": [804, 82, 150],
}
const SLIP := Rect2(16, 436, 372, 88)
const TRACKED := Rect2(400, 436, 280, 88)
const CARD := Vector2(68, 44)
const CARD_STEP := 78.0
const MOST_HAUL := 6
const GO := Rect2(692, 436, 252, 88)

var report: RunReport
var _news: DeckNews
var _spots: Dictionary[String, FaceButton] = { }
var _cards: Array[FaceButton] = []
var _shown: Array[Tracking] = []
var _more: int = 0
var _go: Button
var _again: FaceButton


func build() -> void:
	report = screen.report
	for id: String in RoomList.IDS:
		var at: Array = SPOTS[id]
		var box := Rect2(at[0], at[1], at[2], FLOOR - float(at[1]))
		_spots[id] = FaceButton.make(self, box, screen.go.bind(id), _draw_spot.bind(id))
	for k: int in _most_cards():
		var box := Rect2(_tracked_box().position + Vector2(10 + CARD_STEP * k, 9), CARD)
		_cards.append(FaceButton.make(self, box, _open_card.bind(k), _draw_card.bind(k)))
	_go = yellow("LAUNCH BAY", GO, screen.go.bind("launch"), 24)
	_again = FaceButton.make(self, Rect2(692, 494, 252, 30), go_again, _draw_again)


## Without a receipt the tracked things have the whole width.
func _tracked_box() -> Rect2:
	return TRACKED if report != null else Rect2(16, 436, 664, 88)


func _most_cards() -> int:
	return 3 if report != null else 7


func spot(id: String) -> FaceButton:
	return _spots[id]


func count(id: String) -> int:
	return _news.count(id)


func again_button() -> Button:
	return _again


func go_button() -> Button:
	return _go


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
	_go.size.y = 48.0 if _again.visible else GO.size.y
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
	draw_texture_rect(PICTURE, Rect2(0, 0, 960, STRIP), false)
	draw_rect(Rect2(0, STRIP, 960, 116), UiStyle.WELL)
	draw_rect(Rect2(836, 2, 116, 32), UiStyle.WELL)
	var bits: String = MothershipScreen.group(screen.profile.bit_pool.bits)
	Ink.bits(self, bits, Rect2(840, 2, 104, 32), true, UiStyle.BITS, Ink.RIGHT)
	if report != null:
		_draw_receipt()
	_draw_tracked()


func _draw_receipt() -> void:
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
	var box: Rect2 = _tracked_box()
	draw_rect(box, UiStyle.PLATE)
	for k: int in _shown.size():
		var far: Vector2i = _shown[k].so_far(screen.profile)
		var ready: bool = _shown[k].is_ready(screen.profile, screen.catalog, screen.progression)
		var under := Rect2(box.position + Vector2(CARD_STEP * k, 56), Vector2(CARD.x + 20, 28))
		var words: String = "%s/%s" % [_short(far.x), _short(far.y)]
		var colour: Color = UiStyle.QUEST if ready or far.x >= far.y else UiStyle.PAPER
		Ink.say(self, words, under, &"LargeText", colour, Ink.CENTRE)
	if _more > 0:
		var last := Rect2(box.end.x - 36, box.position.y + 28, 32, 32)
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
