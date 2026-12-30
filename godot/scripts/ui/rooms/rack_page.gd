class_name RackPage
extends Room
## FABRICATOR on the bench (Draft 88): eight bays, one for each worn place, and
## the whole set under them. A bay shows what stands in it and a red mark when you
## have lost yours; the panel makes one copy, or everything lost at once. Rules:
## Fabricator.

const BAY := Rect2(24, 110, 142, 142)
const BAY_STEP := 150.0
const COLUMNS := 4
const SET := GearRules.WORN_SLOTS
const SET_BOX := Rect2(24, 410, 592, 110)
const PANEL := Rect2(638, 62, 298, 392)
const GO := Rect2(638, 466, 182, 56)
const GO_WIDE := Rect2(638, 466, 298, 56)
const OUT := Rect2(828, 466, 108, 56)
const CARDS := Rect2(654, 104, 274, 344)
const CARD := Vector2(262, 126)
const PLACES: Array[String] = [
	"Helmet",
	"Armour",
	"Gauntlets",
	"Boots",
	"Implant 1",
	"Implant 2",
	"Implant 3",
	"Implant 4",
]
## More kinds of part than this stand in three columns.
const TWO_COLUMNS := 10

var bay: int = 0
var _bays: Array[FaceButton] = []
var _set: FaceButton
var _go: Button
var _out: FaceButton
var _scroll: ScrollContainer
var _list: Control
var _cards: Array[FaceButton] = []
var _fitting: Array[PodSlot] = []


func build() -> void:
	for k: int in GearRules.WORN_SLOTS:
		var at := BAY.position + Vector2(k % COLUMNS, k / COLUMNS) * BAY_STEP
		_bays.append(FaceButton.make(self, Rect2(at, BAY.size), pick.bind(k), _draw_bay.bind(k)))
	_set = FaceButton.make(self, SET_BOX, pick.bind(SET), _draw_set)
	_go = yellow("FABRICATE", GO, act, 18)
	_out = grey_button("TAKE OUT", OUT, take_out)
	_scroll = ScrollContainer.new()
	_scroll.position = CARDS.position
	_scroll.size = CARDS.size
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_list = Control.new()
	_scroll.add_child(_list)


## The page opens: on the whole set when something of it is lost.
func open() -> void:
	if not Fabricator.missing(screen.profile).is_empty():
		bay = SET


func act_button() -> Button:
	return _go


func out_button() -> Button:
	return _out


func bay_button(k: int) -> Button:
	return _bays[k]


## The pieces that could go in the empty bay picked.
func cards() -> Array[PodSlot]:
	return _fitting


func pick(to: int) -> void:
	screen.play(&"ui_select")
	bay = to
	_scroll.scroll_vertical = 0
	refresh()


func kept() -> PodSlot:
	return screen.profile.rack[bay] if bay < SET else null


## The bays the yellow button copies from: the one picked, or every lost one.
func wanted() -> Array[int]:
	if bay == SET:
		return Fabricator.missing(screen.profile)
	var one: Array[int] = []
	if kept() != null:
		one.append(bay)
	return one


func act() -> void:
	screen.deeds.fabricate(wanted())


func take_out() -> void:
	screen.deeds.rack_out(bay)


func slot_in(uid: int) -> void:
	screen.deeds.rack_in(bay, uid)


func confirm() -> void:
	if _go.visible and not _go.disabled:
		act()


func refresh() -> void:
	var empty: bool = screen.profile.rack.count(null) == screen.profile.rack.size()
	if bay == SET and empty:
		bay = 0
	_set.disabled = empty
	_fitting = []
	if bay < SET and kept() == null:
		_fitting = Fabricator.fitting(screen.profile, bay, screen.catalog)
	_lay_cards()
	_refresh_buttons()
	redraw_faces()


func _refresh_buttons() -> void:
	var from: Array[int] = wanted()
	var box: Rect2 = GO_WIDE if bay == SET else GO
	_go.visible = bay == SET or kept() != null
	_go.position = box.position
	_go.size = box.size
	_go.disabled = not Fabricator.can_make(screen.profile, from, screen.catalog)
	_go.text = "FABRICATE"
	if bay == SET:
		_go.text = "NOTHING LOST" if from.is_empty() else "REBUILD %d" % from.size()
	_out.visible = kept() != null


func _lay_cards() -> void:
	while _cards.size() < _fitting.size():
		var k: int = _cards.size()
		var box := Rect2(Vector2(0, (CARD.y + 8.0) * k), CARD)
		_cards.append(FaceButton.make(_list, box, _on_card.bind(k), _draw_card.bind(k)))
	for k: int in _cards.size():
		_cards[k].visible = k < _fitting.size()
		_cards[k].queue_redraw()
	_scroll.visible = not _fitting.is_empty()
	_list.custom_minimum_size = Vector2(CARD.x, (CARD.y + 8.0) * _fitting.size())


func _on_card(k: int) -> void:
	slot_in(_fitting[k].uid)

# --- Drawing ---


func _plate(it: FaceButton, on: bool) -> void:
	var lit: bool = it.is_hovered() and not it.disabled
	it.draw_rect(it.area(), UiStyle.SEAM if on else UiStyle.PLATE_HOVER if lit else UiStyle.PLATE)
	if on:
		Ink.edge(it, it.area(), UiStyle.BRAND, 4.0)


func _draw_bay(it: FaceButton, k: int) -> void:
	_plate(it, bay == k)
	var held: PodSlot = screen.profile.rack[k]
	var under := Rect2(0, 114, it.size.x, 20)
	Ink.say(
		it,
		PLACES[k],
		under,
		&"Label",
		UiStyle.MUTE if held == null else UiStyle.PAPER,
		Ink.CENTRE,
	)
	if held == null:
		var hole := Rect2(39, 26, 64, 64)
		Ink.edge(it, hole, UiStyle.BUTTON_HOVER)
		Ink.say(it, "+", hole, &"LargeText", UiStyle.MUTE, Ink.CENTRE)
		return
	Ink.item(it, screen.catalog.item(held.item_id), screen.catalog, Vector2(71, 62), 4.0)
	if Fabricator.is_lost(screen.profile, k):
		var mark := Rect2(108, 8, 26, 26)
		it.draw_rect(mark, UiStyle.DANGER)
		Ink.say(it, "!", mark, &"TitleS", Color.WHITE, Ink.CENTRE)
	else:
		Ink.icon(it, "tick", Vector2(120, 20))


func _draw_set(it: FaceButton) -> void:
	_plate(it, bay == SET)
	var dim: float = 0.4 if it.disabled else 1.0
	Ink.say(it, "WHOLE SET", Rect2(20, 16, 240, 24), &"TitleM", Color(UiStyle.PAPER, dim))
	for k: int in GearRules.WORN_SLOTS:
		var at := Vector2(40 + 48 * k, 74)
		var held: PodSlot = screen.profile.rack[k]
		if held == null:
			it.draw_rect(Rect2(at - Vector2(12, 12), Vector2(24, 24)), UiStyle.HULL)
			continue
		var alpha: float = 1.0 if Fabricator.is_lost(screen.profile, k) else 0.35
		Ink.item(it, screen.catalog.item(held.item_id), screen.catalog, at, 2.0, alpha)
	if it.disabled:
		return
	var lost: int = Fabricator.missing(screen.profile).size()
	var words: String = "%d lost" % lost if lost > 0 else "complete"
	var tint: Color = UiStyle.WARN_TEXT if lost > 0 else UiStyle.MUTE
	Ink.say(it, words, Rect2(408, 42, 164, 32), &"LargeText", tint, Ink.RIGHT)


func _draw_card(it: FaceButton, k: int) -> void:
	if k >= _fitting.size():
		return
	_plate(it, false)
	var piece: PodSlot = _fitting[k]
	var item: ItemDef = screen.catalog.item(piece.item_id)
	Ink.item(it, item, screen.catalog, Vector2(28, 26), 2.0)
	var tint: Color = ItemCard.text_colour(item.tier)
	var worn: bool = screen.profile.gear.has(piece)
	Ink.say(it, item.name, Rect2(56, 6, 198, 20), &"Label", tint)
	var about: String = "worn" if worn else "copy" if piece.is_copy else ""
	Ink.say(it, about, Rect2(56, 26, 198, 20), &"Label", UiStyle.MUTE)
	GearInk.lines(it, piece, screen.catalog, Rect2(10, 52, 244, 72))


func _draw() -> void:
	draw_rect(PANEL, UiStyle.WELL)
	if bay == SET:
		_draw_whole()
	elif kept() != null:
		_draw_kept(kept())
	else:
		Ink.say(self, PLACES[bay], Rect2(654, 70, 266, 28), &"TitleM")
		if _fitting.is_empty():
			Ink.say(self, "None in your stash", Rect2(654, 104, 266, 20), &"Label", UiStyle.MUTE)


func _draw_kept(piece: PodSlot) -> void:
	var item: ItemDef = screen.catalog.item(piece.item_id)
	var well := Rect2(654, 72, 266, 92)
	draw_rect(well, UiStyle.SHADOW)
	Ink.item(self, item, screen.catalog, well.get_center(), 4.0)
	var large: bool = Ink.wide(item.name, &"TitleM") <= 266.0
	Ink.say(self, item.name, Rect2(654, 170, 266, 26), &"TitleM" if large else &"TitleS")
	var tint: Color = ItemCard.text_colour(item.tier)
	Ink.say(
		self,
		GearInk.type_line(piece, screen.catalog),
		Rect2(654, 196, 266, 20),
		&"Label",
		tint,
	)
	var does: String = GearInk.words_of(item.stat, item.amount, 266.0)
	Ink.say(self, does, Rect2(654, 218, 266, 20), &"Label", UiStyle.MUTE)
	GearInk.lines(self, piece, screen.catalog, Rect2(654, 244, 266, 72))
	draw_parts(item.recipe, 352.0)
	_draw_price(wanted())


## Everything lost, as one shopping list; or the set, when all of it is home.
func _draw_whole() -> void:
	Ink.say(self, "WHOLE SET", Rect2(654, 70, 266, 28), &"TitleM")
	var from: Array[int] = wanted()
	if from.is_empty():
		for k: int in GearRules.WORN_SLOTS:
			var held: PodSlot = screen.profile.rack[k]
			var at := Vector2(688 + 66 * (k % COLUMNS), 150 + 70 * (k / COLUMNS))
			if held != null:
				Ink.item(self, screen.catalog.item(held.item_id), screen.catalog, at, 3.0)
		Ink.icon(self, "tick", Vector2(787, 320), 4.0)
		return
	var parts: Dictionary = Fabricator.parts_for(screen.profile, from, screen.catalog)
	var columns: int = 2 if parts.size() <= TWO_COLUMNS else 3
	var step: float = 270.0 / columns
	var k: int = 0
	for part: String in parts:
		var at := Vector2(674 + step * (k % columns), 134 + 50 * (k / columns)).round()
		Ink.item(self, screen.catalog.item(part), screen.catalog, at, 2.0)
		var have: int = screen.profile.stash.count_of(part)
		var need: int = int(parts[part])
		var ink: Color = UiStyle.PAPER if have >= need else UiStyle.WARN_TEXT
		var words := Rect2(at + Vector2(24, -10), Vector2(step - 46.0, 20))
		Ink.say(self, "%d/%d" % [have, need], words, &"Label", ink)
		k += 1
	_draw_price(from)


func _draw_price(from: Array[int]) -> void:
	var price: int = Fabricator.bits_for(screen.profile, from, screen.catalog)
	var poor: bool = price > screen.profile.bit_pool.bits
	var ink: Color = UiStyle.WARN_TEXT if poor else UiStyle.BITS
	Ink.bits(self, MothershipScreen.group(price), Rect2(654, 422, 266, 28), true, ink)
